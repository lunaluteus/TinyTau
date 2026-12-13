#!/usr/bin/env python3
"""Sync and verify human-authored Pandoc JSON AST releases under Blueprint/.

Subcommands
-----------
sync [--sha <40-hex>] [--tarball <path>] [--writer <path>]
    1. Resolves the target upstream commit SHA (from --sha, or the tip of
       `human-branch` on `human-repo` in `.tinytau/config.yml`).
    2. Downloads `ast.tar.gz` from GitHub release tag `ast-<sha>` (verifying
       that the git tag, after dereferencing annotated tags, points to `<sha>`)
       and computes its `sha256:` digest. Authentication uses `GITHUB_TOKEN`,
       `GH_TOKEN`, or `gh auth token` if available (optional for public repos).
    3. Safely extracts the archive (rejecting symlinks and path traversal),
       reads `manifest.json` (`documents` list), and converts each `.json` AST
       to a Lean module under `Blueprint/` using `pandoc --from=json` and the
       `verso-blueprint.lua` writer locked in `.lake/packages/PandocVerso/`
       (or fetched from `lake-manifest.json` if `.lake/` is absent). Path
       segments are UpperCamelCased; `*AI.lean` stems are reserved for AI.
    4. Copies non-document assets from the archive verbatim under `Blueprint/`
       (rejecting collisions with generated `.lean` modules or `*AI.lean`).
    5. Replaces all human-generated files under `Blueprint/` while preserving
       every `*AI.lean` file at any depth, prunes empty directories, and writes
       `human-commit-sha` and `human-ast-checksum` to `.tinytau/sync.yml`.

check [--tarball <path>] [--writer <path>]
    Re-downloads and re-renders the release locked in `.tinytau/sync.yml`,
    verifies the `ast.tar.gz` sha256 digest, and checks byte-for-byte equality
    against all non-`*AI.lean` files currently under `Blueprint/` (failing on
    any missing, extra, or modified human-generated file).
"""

import argparse
from functools import lru_cache
import hashlib
import json
import os
import re
import shutil
import subprocess
import sys
import tarfile
import tempfile
import urllib.error
import urllib.request
from pathlib import Path, PurePosixPath

ROOT = Path(__file__).resolve().parents[2]
CONFIG_PATH = ROOT / ".tinytau/config.yml"
SYNC_PATH = ROOT / ".tinytau/sync.yml"
BLUEPRINT_DIR = ROOT / "Blueprint"
DEFAULT_WRITER = ROOT / ".lake/packages/PandocVerso/filters/verso-blueprint.lua"
SHA_RE = re.compile(r"^[0-9a-f]{40}$")
IDENT_RE = re.compile(r"^[A-Za-z][A-Za-z0-9]*$")
HTTP_TIMEOUT = 30


class SyncError(RuntimeError):
    pass


def read_simple_yaml(path: Path) -> dict[str, str | None]:
    data: dict[str, str | None] = {}
    for raw in path.read_text(encoding="utf-8").splitlines():
        line = raw.split("#", 1)[0].strip()
        if not line or ":" not in line or raw[:1].isspace():
            continue
        key, val = line.split(":", 1)
        val = val.strip().strip("\"'")
        data[key.strip()] = None if val in ("", "null", "~") else val
    return data


@lru_cache(maxsize=1)
def github_token() -> str | None:
    token = os.environ.get("GITHUB_TOKEN") or os.environ.get("GH_TOKEN")
    if not token and shutil.which("gh"):
        r = subprocess.run(["gh", "auth", "token"], text=True, stdout=subprocess.PIPE, stderr=subprocess.DEVNULL)
        if r.returncode == 0 and r.stdout.strip():
            token = r.stdout.strip()
    return token or None


def github_headers(accept: str = "application/vnd.github+json") -> dict[str, str]:
    headers = {"Accept": accept, "User-Agent": "tinytau-sync"}
    token = github_token()
    if token:
        headers["Authorization"] = f"Bearer {token}"
    return headers


def github_json(url: str) -> dict:
    req = urllib.request.Request(url, headers=github_headers())
    try:
        with urllib.request.urlopen(req, timeout=HTTP_TIMEOUT) as resp:
            return json.loads(resp.read().decode("utf-8"))
    except urllib.error.HTTPError as e:
        raise SyncError(f"GitHub API {e.code} for {url}: {e.read().decode('utf-8', 'replace')[:200]}") from e
    except urllib.error.URLError as e:
        raise SyncError(f"network error for {url}: {e.reason}") from e


def resolve_branch_sha(repo: str, branch: str) -> str:
    data = github_json(f"https://api.github.com/repos/{repo}/commits/{branch}")
    sha = data.get("sha", "")
    if not SHA_RE.match(sha):
        raise SyncError(f"unexpected commit SHA {sha!r} for {repo}@{branch}")
    return sha


def download_release_tarball(repo: str, sha: str, dest: Path) -> str:
    tag = f"ast-{sha}"
    ref = github_json(f"https://api.github.com/repos/{repo}/git/ref/tags/{tag}")
    obj = ref["object"]
    target_sha = obj["sha"]
    if obj["type"] == "tag":
        tag_obj = github_json(obj["url"])
        target_sha = tag_obj["object"]["sha"]
    if target_sha != sha:
        raise SyncError(f"tag {tag} points to {target_sha}, expected {sha}")

    release = github_json(f"https://api.github.com/repos/{repo}/releases/tags/{tag}")
    assets = [a for a in release.get("assets", []) if a.get("name") == "ast.tar.gz"]
    if not assets:
        raise SyncError(f"release {tag} on {repo} has no ast.tar.gz asset")

    req = urllib.request.Request(assets[0]["url"], headers=github_headers("application/octet-stream"))
    try:
        with urllib.request.urlopen(req, timeout=HTTP_TIMEOUT) as resp:
            raw = resp.read()
    except urllib.error.HTTPError as e:
        raise SyncError(f"GitHub asset download {e.code} for {tag}: {e.read().decode('utf-8', 'replace')[:200]}") from e
    except urllib.error.URLError as e:
        raise SyncError(f"network error downloading ast.tar.gz for {tag}: {e.reason}") from e
    dest.write_bytes(raw)
    return "sha256:" + hashlib.sha256(raw).hexdigest()


def parse_bool(raw: str | None, default: bool, key: str) -> bool:
    if raw is None:
        return default
    low = raw.lower()
    if low == "true":
        return True
    if low == "false":
        return False
    raise SyncError(f"invalid boolean value {raw!r} for {key!r} in .tinytau/config.yml: expected true or false")


def doc_to_id_prefix(doc_path: str) -> str:
    p = PurePosixPath(doc_path)
    segs = [re.sub(r"[^a-z0-9]+", "-", seg.lower()).strip("-") for seg in (*p.parts[:-1], p.stem)]
    slug = "-".join(s for s in segs if s)
    if not slug:
        raise SyncError(f"cannot derive --id-prefix from document path {doc_path!r}")
    return slug + "-"


def is_ai_file(rel: PurePosixPath) -> bool:
    return rel.suffix == ".lean" and rel.stem.endswith("AI")


def doc_to_module_rel(doc_path: str) -> PurePosixPath:
    p = PurePosixPath(doc_path)
    if p.is_absolute() or ".." in p.parts or p.suffix != ".json":
        raise SyncError(f"invalid document path in manifest.json: {doc_path!r}")
    parts = []
    for seg in (*p.parts[:-1], p.stem):
        camel = "".join(w[:1].upper() + w[1:] for w in re.split(r"[^A-Za-z0-9]+", seg) if w)
        if not IDENT_RE.match(camel):
            raise SyncError(f"cannot map path segment {seg!r} in {doc_path!r} to a Lean identifier")
        parts.append(camel)
    if parts[-1].endswith("AI"):
        raise SyncError(f"human document {doc_path!r} maps to reserved AI suffix {parts[-1]!r}")
    return PurePosixPath(*parts[:-1], parts[-1] + ".lean")


def safe_extract(tarball: Path, work: Path) -> None:
    with tarfile.open(tarball, "r:gz") as tf:
        for member in tf.getmembers():
            if member.issym() or member.islnk():
                raise SyncError(f"archive contains unsupported symlink: {member.name!r}")
            target = (work / member.name).resolve()
            if not target.is_relative_to(work.resolve()):
                raise SyncError(f"archive path escapes extraction directory: {member.name!r}")
        if hasattr(tarfile, "data_filter"):
            tf.extractall(work, filter="data")
        else:
            tf.extractall(work)


def resolve_writer(explicit: str | None, work: Path) -> Path:
    if explicit:
        p = Path(explicit)
        if not p.is_file():
            raise SyncError(f"writer not found: {p}")
        return p
    if DEFAULT_WRITER.is_file():
        return DEFAULT_WRITER
    manifest_path = ROOT / "lake-manifest.json"
    if not manifest_path.is_file():
        raise SyncError(f"writer not found at {DEFAULT_WRITER} and lake-manifest.json is missing")
    manifest = json.loads(manifest_path.read_text(encoding="utf-8"))
    pkg = next((p for p in manifest.get("packages", []) if p.get("name") == "PandocVerso"), None)
    if not pkg or not pkg.get("url") or not pkg.get("rev"):
        raise SyncError("PandocVerso package entry not found in lake-manifest.json")
    repo_dir = work / "pandoc-verso"
    repo_dir.mkdir()
    for cmd in (
        ["git", "init", "-q"],
        ["git", "fetch", "-q", "--depth", "1", pkg["url"], pkg["rev"]],
        ["git", "checkout", "-q", "FETCH_HEAD"],
    ):
        r = subprocess.run(cmd, cwd=repo_dir, text=True, stdout=subprocess.PIPE, stderr=subprocess.PIPE)
        if r.returncode != 0:
            raise SyncError(f"failed to fetch PandocVerso@{pkg['rev'][:12]}: {r.stderr.strip()}")
    writer = repo_dir / "filters" / "verso-blueprint.lua"
    if not writer.is_file():
        raise SyncError(f"filters/verso-blueprint.lua not found in PandocVerso@{pkg['rev'][:12]}")
    return writer


def render_tarball(tarball: Path, explicit_writer: str | None, out_dir: Path, id_prefix: bool = True) -> list[str]:
    with tempfile.TemporaryDirectory() as tmp:
        work = Path(tmp)
        writer = resolve_writer(explicit_writer, work)
        extract_dir = work / "ast"
        extract_dir.mkdir()
        safe_extract(tarball, extract_dir)
        manifest_path = extract_dir / "manifest.json"
        if not manifest_path.is_file():
            raise SyncError("ast.tar.gz is missing manifest.json")
        manifest = json.loads(manifest_path.read_text(encoding="utf-8"))
        docs = manifest.get("documents")
        if not isinstance(docs, list) or not docs or not all(isinstance(d, str) for d in docs):
            raise SyncError("manifest.json must contain a non-empty string list 'documents'")

        doc_set = {PurePosixPath(d) for d in docs}
        seen_mods: dict[PurePosixPath, str] = {}
        seen_prefixes: dict[str, str] = {}
        modules: list[str] = []
        for doc in docs:
            src = extract_dir / doc
            if not src.is_file():
                raise SyncError(f"manifest document not found in archive: {doc!r}")
            mod_rel = doc_to_module_rel(doc)
            if mod_rel in seen_mods:
                raise SyncError(f"module name collision: {seen_mods[mod_rel]!r} and {doc!r} both map to {mod_rel}")
            seen_mods[mod_rel] = doc
            cmd = ["pandoc", "--from=json", f"--to={writer}", "--standalone"]
            if id_prefix:
                prefix = doc_to_id_prefix(doc)
                if prefix in seen_prefixes:
                    raise SyncError(f"id-prefix collision: {seen_prefixes[prefix]!r} and {doc!r} both map to {prefix!r}")
                seen_prefixes[prefix] = doc
                cmd.append(f"--id-prefix={prefix}")
            cmd.append(str(src))
            proc = subprocess.run(
                cmd,
                text=True,
                stdout=subprocess.PIPE,
                stderr=subprocess.PIPE,
            )
            if proc.returncode != 0:
                raise SyncError(f"pandoc failed on {doc}: {proc.stderr.strip()}")
            dest = out_dir / mod_rel
            dest.parent.mkdir(parents=True, exist_ok=True)
            dest.write_text(proc.stdout, encoding="utf-8")
            modules.append("Blueprint." + ".".join((*mod_rel.parts[:-1], mod_rel.stem)))

        # Copy non-document local assets (excluding manifest.json) directly into Blueprint/
        for path in sorted(extract_dir.rglob("*")):
            if not path.is_file():
                continue
            rel = PurePosixPath(path.relative_to(extract_dir).as_posix())
            if rel == PurePosixPath("manifest.json") or rel in doc_set:
                continue
            if is_ai_file(rel):
                raise SyncError(f"archive asset {rel.as_posix()!r} collides with reserved *AI.lean suffix")
            if rel in seen_mods:
                raise SyncError(f"archive asset {rel.as_posix()!r} collides with generated module from {seen_mods[rel]!r}")
            dest = out_dir / rel
            dest.parent.mkdir(parents=True, exist_ok=True)
            dest.write_bytes(path.read_bytes())
        return modules


def collect_human_files(root: Path) -> dict[str, bytes]:
    if not root.exists():
        return {}
    files: dict[str, bytes] = {}
    for p in sorted(root.rglob("*")):
        if not p.is_file():
            continue
        rel = PurePosixPath(p.relative_to(root).as_posix())
        if is_ai_file(rel):
            continue
        files[rel.as_posix()] = p.read_bytes()
    return files


def cmd_check(args: argparse.Namespace) -> None:
    cfg = read_simple_yaml(CONFIG_PATH)
    sync = read_simple_yaml(SYNC_PATH)
    human_sha = sync.get("human-commit-sha")
    ast_sha = sync.get("human-ast-checksum")

    actual = collect_human_files(BLUEPRINT_DIR)
    if human_sha is None:
        if ast_sha is not None:
            raise SyncError("sync.yml has human-ast-checksum set while human-commit-sha is null")
        if actual:
            raise SyncError("human-commit-sha is null, but human-generated files exist under Blueprint/: " + ", ".join(actual))
        print("PASS: human-commit-sha is null and Blueprint/ has no human-generated files.")
        return

    if not SHA_RE.match(human_sha) or not ast_sha:
        raise SyncError(f"invalid lock in sync.yml: human-commit-sha={human_sha!r}, human-ast-checksum={ast_sha!r}")

    with tempfile.TemporaryDirectory() as tmp:
        tmp_dir = Path(tmp)
        tarball = tmp_dir / "ast.tar.gz"
        if args.tarball:
            tarball.write_bytes(Path(args.tarball).read_bytes())
            got_sha = "sha256:" + hashlib.sha256(tarball.read_bytes()).hexdigest()
        else:
            repo = cfg.get("human-repo")
            if not repo:
                raise SyncError("human-repo is not configured in .tinytau/config.yml")
            got_sha = download_release_tarball(repo, human_sha, tarball)
        if got_sha != ast_sha:
            raise SyncError(f"ast.tar.gz digest mismatch: got {got_sha}, locked {ast_sha}")

        expected_dir = tmp_dir / "expected"
        expected_dir.mkdir()
        id_prefix = parse_bool(cfg.get("id-prefix"), True, "id-prefix")
        render_tarball(tarball, args.writer, expected_dir, id_prefix=id_prefix)
        expected = collect_human_files(expected_dir)

    missing = sorted(set(expected) - set(actual))
    extra = sorted(set(actual) - set(expected))
    changed = sorted(k for k in set(expected) & set(actual) if expected[k] != actual[k])
    if missing or extra or changed:
        lines = ["FAIL: Blueprint/ human-generated files do not match locked AST release:"]
        lines += [f"  missing:  Blueprint/{k}" for k in missing]
        lines += [f"  extra:    Blueprint/{k}" for k in extra]
        lines += [f"  modified: Blueprint/{k}" for k in changed]
        raise SyncError("\n".join(lines))
    print(f"PASS: {len(expected)} human-generated files under Blueprint/ match {human_sha[:12]} ({ast_sha[:19]}...).")


def cmd_sync(args: argparse.Namespace) -> None:
    if args.sha and not SHA_RE.match(args.sha):
        raise SyncError(f"invalid --sha {args.sha!r}: expected 40 lowercase hex characters")
    cfg = read_simple_yaml(CONFIG_PATH)
    with tempfile.TemporaryDirectory() as tmp:
        tmp_dir = Path(tmp)
        tarball = tmp_dir / "ast.tar.gz"
        if args.tarball:
            sha = args.sha or "0" * 40
            raw = Path(args.tarball).read_bytes()
            tarball.write_bytes(raw)
            ast_sha = "sha256:" + hashlib.sha256(raw).hexdigest()
        else:
            repo = cfg.get("human-repo")
            branch = cfg.get("human-branch")
            if not repo:
                raise SyncError("human-repo is not configured in .tinytau/config.yml")
            if not branch and not args.sha:
                raise SyncError("human-branch is not configured in .tinytau/config.yml")
            sha = args.sha or resolve_branch_sha(repo, branch)
            ast_sha = download_release_tarball(repo, sha, tarball)

        staged = tmp_dir / "staged"
        staged.mkdir()
        id_prefix = parse_bool(cfg.get("id-prefix"), True, "id-prefix")
        modules = render_tarball(tarball, args.writer, staged, id_prefix=id_prefix)

        # Replace only human-generated files under Blueprint/, preserving *AI.lean
        for old_rel in collect_human_files(BLUEPRINT_DIR):
            (BLUEPRINT_DIR / old_rel).unlink()
        for rel, data in collect_human_files(staged).items():
            dest = BLUEPRINT_DIR / rel
            dest.parent.mkdir(parents=True, exist_ok=True)
            dest.write_bytes(data)
        # Prune empty directories under Blueprint/
        if BLUEPRINT_DIR.exists():
            for d in sorted(BLUEPRINT_DIR.rglob("*"), reverse=True):
                if d.is_dir() and not any(d.iterdir()):
                    d.rmdir()

    SYNC_PATH.write_text(
        "# Human commit and AST release archive currently imported into Blueprint/.\n"
        "# Sync updates both fields in the same commit as the generated files.\n"
        "# null means no human AST release has been imported yet.\n"
        f'human-commit-sha: "{sha}"\n'
        f'human-ast-checksum: "{ast_sha}"\n',
        encoding="utf-8",
    )
    print(f"Synced {len(modules)} module(s) from {sha[:12]} ({ast_sha[:19]}...):")
    for mod in modules:
        print(f"  - {mod}")


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    sub = parser.add_subparsers(dest="cmd", required=True)
    for name in ("sync", "check"):
        p = sub.add_parser(name)
        p.add_argument("--writer", help="Explicit path to verso-blueprint.lua")
        p.add_argument("--tarball", help="Local ast.tar.gz path (for offline testing)")
        if name == "sync":
            p.add_argument("--sha", help="Explicit 40-char upstream commit SHA")
    args = parser.parse_args()
    try:
        (cmd_sync if args.cmd == "sync" else cmd_check)(args)
    except SyncError as e:
        print(e, file=sys.stderr)
        sys.exit(1)


if __name__ == "__main__":
    main()
