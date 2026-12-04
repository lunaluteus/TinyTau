#!/usr/bin/env python3
"""Synchronize generated Blueprint modules with a pinned human AST archive."""

import argparse
from fcntl import LOCK_EX, LOCK_SH, flock
from hashlib import file_digest, sha256
import json
import os
from pathlib import Path, PurePosixPath
import re
import subprocess
import shutil
import tarfile
import tempfile

ROOT = Path(__file__).resolve().parents[2]
FILTER = ROOT / ".converter/verso.lua"
TEMPLATE = ROOT / ".converter/chapter.djot"
ENCODED_TAG_PREFIX = "pandoc-utf8-"


class ConversionError(ValueError):
    pass


def read_json(path):
    def unique_fields(pairs):
        values = {}
        for key, value in pairs:
            if key in values:
                raise ConversionError(f"{path}: duplicate JSON field {key!r}")
            values[key] = value
        return values

    return json.loads(path.read_text(encoding="utf-8"), object_pairs_hook=unique_fields)


LOCK = ROOT / ".tinytau/sync.json"
CONFIG = ROOT / ".tinytau/config.json"
CHAPTERS = ROOT / "TinyTauBlueprint/Chapters"
BUNDLE_MODULE = "_Bundle.lean"
ASSET_DIRECTORY = "static"
ASSET_DIRECTORIES = {ASSET_DIRECTORY, "human-assets"}  # Retire the previous location on sync.
SHA = re.compile(r"[a-f0-9]{40}")
DIGEST = re.compile(r"sha256:[a-f0-9]{64}")
ASSET_TYPES = {".png", ".jpg", ".jpeg", ".gif", ".webp", ".svg"}
MAX_BUNDLE_BYTES = 128 * 1024 * 1024
MAX_FILENAME_BYTES = 255
# Leave room for Lake artifact suffixes and the optional -ai companion.
MAX_LEAN_MODULE_NAME_BYTES = MAX_FILENAME_BYTES - 32


def gh(*args):
    return subprocess.run(["gh", *args], check=True, stdout=subprocess.PIPE, text=True).stdout


def upstream():
    config = read_json(CONFIG)["upstream"]
    repo = config["repository"]
    if not re.fullmatch(r"[\w.-]+/[\w.-]+", repo):
        raise ConversionError("invalid upstream GitHub repository")
    return repo, config["ref"]


def commit_sha(value):
    if not isinstance(value, str) or not SHA.fullmatch(value):
        raise ConversionError("expected a full lowercase upstream commit SHA")
    return value


def fetch_archive(repo, commit, dest):
    tag = f"ast-{commit}"
    obj = json.loads(gh("api", f"repos/{repo}/git/ref/tags/{tag}"))["object"]
    for _ in range(8):
        if obj["type"] != "tag":
            break
        obj = json.loads(gh("api", f"repos/{repo}/git/tags/{obj['sha']}"))["object"]
    if obj["type"] != "commit" or obj["sha"] != commit:
        raise ConversionError(f"{tag} does not point to locked commit {commit}")
    gh("release", "download", tag, "--repo", repo, "--pattern", "ast.tar.gz", "--output", str(dest))


def path_name(name):
    path = PurePosixPath(name)
    if not name or str(path) != name or path.is_absolute() or ".." in path.parts or "\\" in name:
        raise ConversionError(f"noncanonical archive path {name!r}")
    if any(ord(char) < 32 for char in name):
        raise ConversionError(f"control character in archive path {name!r}")
    return path


def unzip(archive, output):
    files = set()
    members = set()
    total = 0
    with tarfile.open(archive, "r:gz") as bundle:
        for entry in bundle:
            path = path_name(entry.name)
            if path in members:
                raise ConversionError(f"duplicate archive member {entry.name!r}")
            members.add(path)
            if entry.isdir():
                continue
            if not entry.isfile():
                raise ConversionError(f"nonregular archive member {entry.name!r}")
            size = entry.size
            total += size
            if total > MAX_BUNDLE_BYTES:
                raise ConversionError("archive exceeds the prototype's unpacked size limit")
            target = output / path
            target.parent.mkdir(parents=True, exist_ok=True)
            with bundle.extractfile(entry) as source, target.open("xb") as dest:
                while chunk := source.read(1024 * 1024):
                    dest.write(chunk)
            files.add(path)
    return files


def hashed_module_name(path):
    # Ordinary module names only use single underscores between components.
    return "Document__" + sha256(path.as_posix().encode("utf-8")).hexdigest()


def module_name(path):
    components = []
    for part in path.with_suffix("").parts:
        pieces = re.findall(r"[^\W_]+", part)
        if not pieces:
            return hashed_module_name(path)
        components.append("".join(p[0].upper() + p[1:] for p in pieces))
    name = "_".join(components)
    if len(name.encode("utf-8")) > MAX_LEAN_MODULE_NAME_BYTES:
        return hashed_module_name(path)
    return name


def lean_module_ref(namespace, name):
    identifier = name if re.fullmatch(r"[A-Za-z][A-Za-z0-9_]*", name) else f"«{name}»"
    return f"{namespace}.{identifier}"


def manifest_paths(manifest, field):
    values = manifest.get(field)
    if not isinstance(values, list):
        raise ConversionError(f"manifest.json: {field!r} must be an array of paths")
    paths = []
    for index, value in enumerate(values):
        if not isinstance(value, str):
            raise ConversionError(f"manifest.json: {field}[{index}] must be a path string")
        paths.append(path_name(value))
    return paths


def load_bundle(archive, work):
    payload = unzip(archive, work)
    package_manifest = work / "manifest.json"
    manifest = read_json(package_manifest)
    if not isinstance(manifest, dict):
        raise ConversionError("manifest.json: expected a JSON object")
    version = manifest.get("version")
    if type(version) is not int or version != 1:
        raise ConversionError(f"manifest.json: unsupported manifest version {version!r}, expected integer 1")
    docs = manifest_paths(manifest, "documents")
    assets = manifest_paths(manifest, "assets")
    if not docs:
        raise ConversionError("manifest.json: 'documents' must include at least one AST path")
    expected = {PurePosixPath("manifest.json"), *docs, *assets}
    if len(expected) != 1 + len(docs) + len(assets):
        raise ConversionError("manifest and archive file list do not match")
    if expected != payload:
        differences = [f"missing {path}" for path in sorted(expected - payload)]
        differences += [f"unlisted {path}" for path in sorted(payload - expected)]
        raise ConversionError("manifest and archive file list do not match:\n  " + "\n  ".join(differences))
    if any(p.suffix != ".json" for p in docs):
        raise ConversionError("all AST files must end in .json")
    if any(p.suffix.lower() not in ASSET_TYPES for p in assets):
        raise ConversionError("unsupported packaged asset type")
    if any(p.parts[0] == "-verso-data" for p in assets):
        raise ConversionError("packaged assets cannot use Verso's -verso-data directory")
    return [str(path) for path in docs], assets


def module_names(documents):
    readable_names = {path: module_name(PurePosixPath(path)) for path in documents}
    paths_by_module = {}
    for path, name in readable_names.items():
        paths_by_module.setdefault(name.casefold(), []).append(path)

    names = {}
    for path, name in readable_names.items():
        peers = paths_by_module[name.casefold()]
        companion = f"{name}-ai.lean"
        has_companion = (CHAPTERS / companion).is_file()
        if len(peers) > 1 and has_companion:
            destinations = ", ".join(
                f"{peer!r} uses {hashed_module_name(PurePosixPath(peer))}-ai.lean" for peer in peers
            )
            raise ConversionError(f"ambiguous AI companion {companion!r}; {destinations}")
        hashed = hashed_module_name(PurePosixPath(path))
        hashed_companion = f"{hashed}-ai.lean"
        # Keep the attachment if a previously colliding peer is removed.
        use_hashed = len(peers) > 1 or (CHAPTERS / hashed_companion).is_file()
        if use_hashed and has_companion and name != hashed:
            raise ConversionError(f"{path!r} has two AI companions: {companion!r} and {hashed_companion!r}")
        names[path] = hashed if use_hashed else name
    return names


def write_modules(archive, work, output, source_url):
    documents, assets = load_bundle(archive, work)
    names = module_names(documents)
    output.mkdir()
    pandoc = ["pandoc"] if shutil.which("pandoc") else ["quarto", "pandoc"]
    prefix = "TinyTauBlueprint.Chapters"
    qualified = {path: lean_module_ref(prefix, name) for path, name in names.items()}
    index_imports = []
    index_parts = []
    used_filenames = set()
    for path in documents:
        module = names[path]
        rendered = subprocess.run(
            [*pandoc, "--from=json", "--to=djot", "--wrap=none", "--lua-filter", str(FILTER),
             "--template", str(TEMPLATE), "--", path],
            cwd=work, check=True, text=True, stdout=subprocess.PIPE,
        ).stdout
        header, body = rendered.split("\n", 1)
        title, tag = json.loads(header)
        body = body.rstrip()
        filename = title.replace(" ", "-")
        filename_key = filename.lower()
        file_metadata = ""
        if (
            len(filename) > MAX_FILENAME_BYTES
            or not re.fullmatch(r"[A-Za-z0-9_-]+", filename)
            or filename_key.startswith(ENCODED_TAG_PREFIX)
            or filename_key in used_filenames
        ):
            filename = ENCODED_TAG_PREFIX + path.encode("utf-8").hex()
            if len(filename) > MAX_FILENAME_BYTES:
                digest = sha256(path.encode("utf-8")).hexdigest()
                filename = ENCODED_TAG_PREFIX + "sha256-" + digest
            file_metadata = f"\nfile := {json.dumps(filename, ensure_ascii=False)}"
        used_filenames.add(filename.lower())
        source = (
            "import TinyTauBlueprint.Markup\n\n"
            "open Verso.Genre Verso.Genre.Manual Informal TinyTauBlueprint\n\n"
            f"set_option tinytau.anchorPrefix {json.dumps(tag)}\n\n"
            f"#doc (Manual) {json.dumps(title, ensure_ascii=False)} =>\n%%%\ntag := {json.dumps(tag, ensure_ascii=False)}{file_metadata}\n%%%\n\n{body}\n"
        )
        (output / f"{module}.lean").write_text(source, encoding="utf-8")
        index_imports.append(f"import {qualified[path]}")
        index_parts.append(f"{{include 0 {qualified[path]}}}")
        if (CHAPTERS / f"{module}-ai.lean").is_file():
            ai = lean_module_ref(prefix, f"{module}-ai")
            index_imports.append(f"import {ai}")
            index_parts.append(f"{{include 0 {ai}}}")
    imports = "\n".join(index_imports)
    parts = "\n\n".join(index_parts)
    (output / BUNDLE_MODULE).write_text(
        f'{imports}\n\nopen Verso.Genre\n\n'
        '#doc (Manual) "Human documents and AI contributions" =>\n\n'
        f'[Source documents]({source_url})\n\n{parts}\n',
        encoding="utf-8",
    )
    for path in assets:
        dest = output / ASSET_DIRECTORY / path
        dest.parent.mkdir(parents=True, exist_ok=True)
        dest.write_bytes((work / path).read_bytes())


def managed_entries(root):
    entries = sorted(path for path in root.glob("*.lean") if not path.name.endswith("-ai.lean"))
    for name in sorted(ASSET_DIRECTORIES):
        assets = root / name
        if assets.exists() or assets.is_symlink():
            entries.append(assets)
    for path in entries:
        is_directory = path.name in ASSET_DIRECTORIES
        if path.is_symlink() or not (path.is_dir() if is_directory else path.is_file()):
            raise ConversionError(f"unexpected synchronized path: {path}")
    return entries


def all_files(root):
    files = {}
    for entry in managed_entries(root):
        paths = entry.rglob("*") if entry.is_dir() else (entry,)
        for path in paths:
            if path.is_symlink():
                raise ConversionError(f"unexpected symlink in synchronized files: {path}")
            if path.is_file():
                files[path.relative_to(root)] = path
    return files


def compare(expected, actual):
    expected_files = all_files(expected)
    actual_files = all_files(actual)
    changes = [f"missing {p}" for p in sorted(expected_files.keys() - actual_files.keys())]
    changes += [f"extra {p}" for p in sorted(actual_files.keys() - expected_files.keys())]
    changes += [
        f"changed {p}" for p in sorted(expected_files.keys() & actual_files.keys())
        if expected_files[p].read_bytes() != actual_files[p].read_bytes()
    ]
    if changes:
        raise ConversionError("generated files differ from the locked AST:\n  " + "\n  ".join(changes))


def install(documents, lock, stage):
    # Replace only synchronized entries. Move old copies aside until the lock
    # is installed so an I/O error leaves the prior version available.
    new_lock = stage / LOCK.name
    new_lock.write_text(json.dumps(lock, indent=2) + "\n", encoding="utf-8")
    backup = stage / "previous"
    backup.mkdir()
    previous = managed_entries(CHAPTERS)
    next_entries = managed_entries(documents)
    moved = []
    installed = []
    try:
        for path in previous:
            path.rename(backup / path.name)
            moved.append(path)
        for path in next_entries:
            path.rename(CHAPTERS / path.name)
            installed.append(path)
        os.replace(new_lock, LOCK)
    except OSError:
        for path in reversed(installed):
            (CHAPTERS / path.name).rename(path)
        for path in reversed(moved):
            (backup / path.name).rename(path)
        raise


def run(args):
    repo, ref = upstream()
    if args.command == "check":
        if args.commit:
            raise ConversionError("check reads the commit from the lock")
        lock = json.loads(LOCK.read_text(encoding="utf-8"))
        commit = commit_sha(lock["human-commit-sha"])
        expected_digest = lock["human-ast-sha"]
        if not isinstance(expected_digest, str) or not DIGEST.fullmatch(expected_digest):
            raise ConversionError("invalid human-ast-sha in lock")
    else:
        if args.archive and not args.commit:
            raise ConversionError("sync with a local archive requires an explicit commit")
        commit = commit_sha(args.commit or gh("api", f"repos/{repo}/commits/{ref}", "--jq", ".sha").strip())
        expected_digest = None
    with tempfile.TemporaryDirectory(prefix=".ast-stage-", dir=ROOT) as directory:
        stage = Path(directory)
        archive = args.archive
        if archive is None:
            archive = stage / "ast.tar.gz"
            fetch_archive(repo, commit, archive)
        with archive.open("rb") as stream:
            actual_digest = "sha256:" + file_digest(stream, "sha256").hexdigest()
        if expected_digest and expected_digest != actual_digest:
            raise ConversionError(f"archive SHA-256 mismatch for {commit}")
        expected = stage / "documents"
        source_url = f"https://github.com/{repo}/tree/{commit}"
        write_modules(archive, stage / "bundle", expected, source_url)
        if args.command == "check":
            compare(expected, CHAPTERS)
            print(f"Verified {commit} and all generated files")
        else:
            install(expected, {"human-commit-sha": commit, "human-ast-sha": actual_digest}, stage)
            print(f"Synchronized chapters and assets for {commit}; commit the lock and synchronized files together")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("command", choices=("sync", "check"))
    parser.add_argument("--commit", help="Override the configured upstream revision for sync")
    parser.add_argument("--archive", type=Path, help="Use an already downloaded archive for local tests")
    args = parser.parse_args()
    try:
        # Serialize updates and keep the lock and synchronized files consistent for readers.
        with LOCK.with_name("ast-sync.lock").open("a") as handle:
            flock(handle, LOCK_EX if args.command == "sync" else LOCK_SH)
            run(args)
    except (OSError, ValueError, KeyError, TypeError, IndexError, subprocess.CalledProcessError, tarfile.TarError) as error:
        parser.exit(1, f"ast {args.command}: {error}\n")


if __name__ == "__main__":
    main()
