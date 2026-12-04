"""Convert Pandoc JSON into a Verso Markdown body."""

import argparse
from dataclasses import dataclass, field
import json
from pathlib import Path, PurePosixPath
import posixpath
import re
import shutil
import subprocess
from urllib.parse import quote, unquote, urlsplit, urlunsplit


class ConversionError(ValueError):
    """An input node has no supported, faithful representation."""


STATEMENTS = {
    "definition": "definition",
    "proposition": "proposition",
    "lemma": "lemma_",
    "corollary": "corollary",
    "theorem": "theorem",
}
EMPTY_ATTR = ["", [], []]


def read_json(path, *, source=None, format_name="JSON"):
    source = path if source is None else source

    def read_object(pairs):
        result = {}
        for key, value in pairs:
            if key in result:
                raise ConversionError(f"{source}: duplicate field {key!r}")
            result[key] = value
        return result

    try:
        return json.loads(Path(path).read_text(encoding="utf-8"), object_pairs_hook=read_object)
    except (UnicodeDecodeError, json.JSONDecodeError) as error:
        raise ConversionError(f"{source}: invalid {format_name}: {error}") from error


def read_document(path):
    doc = read_json(path, format_name="Pandoc JSON")
    if not isinstance(doc, dict):
        raise ConversionError(f"{path}: expected a Pandoc JSON object")
    version = doc.get("pandoc-api-version")
    if (
        not isinstance(version, list)
        or version[:2] != [1, 23]
        or any(type(part) is not int or part < 0 for part in version)
    ):
        raise ConversionError(f"{path}: unsupported Pandoc API version {version!r}")
    blocks = doc.get("blocks")
    if not isinstance(blocks, list):
        raise ConversionError(f"{path}: 'blocks' must be an array")
    for index, block in enumerate(blocks):
        if not isinstance(block, dict) or not isinstance(block.get("t"), str):
            raise ConversionError(f"{path}: blocks[{index}] must be a Pandoc block")
    if not isinstance(doc.get("meta", {}), dict):
        raise ConversionError(f"{path}: 'meta' must be an object")
    return doc


def lean_string(value):
    if any(ord(c) < 32 and c not in "\t\n\r" for c in value):
        raise ConversionError("control character in Verso argument")
    return json.dumps(value, ensure_ascii=False)


def is_html_comment(node):
    if node["t"] not in {"RawBlock", "RawInline"}:
        return False
    format_name, value = node["c"]
    value = value.strip()
    return (
        format_name == "html"
        and value.startswith("<!--")
        and value.find("-->", 4) == len(value) - 3
    )


def plain(nodes):
    chunks = []
    for node in nodes:
        kind, content = node["t"], node.get("c")
        if kind == "Str":
            chunks.append(content)
        elif kind in {"Space", "SoftBreak", "LineBreak"}:
            chunks.append(" ")
        elif kind in {"Code", "Math"}:
            chunks.append(content[1])
        elif kind in {"Span", "Link", "Image", "Cite", "Quoted"}:
            chunks.append(plain(content[1]))
        elif is_html_comment(node):
            continue
        elif isinstance(content, list):
            chunks.append(plain(content))
        else:
            raise ConversionError(f"unsupported title inline {kind}")
    return "".join(chunks)


def document_title(doc, path):
    title = doc.get("meta", {}).get("title")
    if title is None:
        return Path(path).stem
    if title["t"] == "MetaString":
        return title["c"]
    if title["t"] == "MetaInlines":
        return plain(title["c"])
    raise ConversionError(f"{path}: title must be text or inlines")


def document_relative_path(document, path):
    return posixpath.normpath(posixpath.join(posixpath.dirname(document), unquote(path))).lstrip("/")


def attr_for(node):
    kind = node["t"]
    if kind == "Header":
        return node["c"][1]
    if kind in {"Div", "Span", "Image", "Figure", "Table", "Code", "CodeBlock", "Link"}:
        return node["c"][0]
    return EMPTY_ATTR


def statement_kind(node):
    if node["t"] == "Div":
        ident, classes, _ = node["c"][0]
        if ident:
            return next((form for klass, form in STATEMENTS.items() if klass in classes), None)
    return None


def proof_node(node):
    if node["t"] != "Div":
        return False
    _, classes, _ = node["c"][0]
    return "proof" in classes and not {"remark", "solution"}.intersection(classes)


def walk(value):
    if isinstance(value, list):
        for entry in value:
            yield from walk(entry)
    elif isinstance(value, dict) and "t" in value:
        yield value
        yield from walk(value.get("c"))


ENCODED_TAG_PREFIX = "pandoc-utf8-"


def document_tag(document, label="", *, encode=False):
    # Verso sluggifies provided tags. Preserve the readable form when the
    # document stem cannot contain the slug's separator and the label is safe.
    if (
        not encode
        and re.fullmatch(r"[A-Za-z0-9_-]+\.json", document)
        and "___" not in document
        and not document.startswith(ENCODED_TAG_PREFIX)
        and re.fullmatch(r"[A-Za-z0-9_-]*", label)
    ):
        return f"{document}#{label}"
    # Encode the fields separately so a '#' in a path or label stays unambiguous.
    path_hex = document.encode("utf-8").hex()
    label_hex = label.encode("utf-8").hex()
    return f"{ENCODED_TAG_PREFIX}{path_hex}-{label_hex}".removesuffix("-")


@dataclass(frozen=True)
class Target:
    document: str
    label: str
    kind: str

    @property
    def key(self):
        return document_tag(self.document, self.label)


@dataclass
class Project:
    documents: dict
    targets: dict = field(init=False, default_factory=dict)
    statements: dict = field(init=False, default_factory=dict)
    proofs: set = field(init=False, default_factory=set)

    def __post_init__(self):
        for path, doc in self.documents.items():
            section_nodes = {id(node) for node in doc["blocks"] if node["t"] == "Header"}
            for node in walk(doc["blocks"]):
                ident = attr_for(node)[0]
                if not ident:
                    continue
                form = statement_kind(node)
                kind = form or ("section" if id(node) in section_nodes else "anchor")
                target = Target(path, ident, kind)
                key = (path, ident)
                if key in self.targets:
                    raise ConversionError(f"duplicate Pandoc ID {path}#{ident}")
                self.targets[key] = target
                if form:
                    if ident in self.statements:
                        raise ConversionError(f"duplicate Blueprint label {ident!r}")
                    self.statements[ident] = target

    def resolve(self, path, url):
        parts = urlsplit(url)
        if parts.scheme or parts.netloc or parts.query or not (parts.path or parts.fragment):
            return None
        target_path = path
        if parts.path:
            target_path = document_relative_path(path, parts.path)
            if parts.path.endswith("/"):
                index = str(PurePosixPath(target_path) / "index.json")
                if index in self.documents:
                    target_path = index
            if target_path not in self.documents:
                candidate = PurePosixPath(target_path)
                extension = candidate.suffix.lower()
                source_extensions = {".qmd", ".md", ".markdown", ".tex", ".json"}
                if extension not in source_extensions | {".html", ".htm"}:
                    if extension or candidate.name in {"", ".."}:
                        return None
                target_path = str(candidate.with_suffix(".json"))
                if target_path not in self.documents and extension not in source_extensions:
                    return None
        if not parts.fragment and target_path in self.documents:
            return Target(target_path, "", "section")
        label = unquote(parts.fragment)
        if (target := self.targets.get((target_path, label))) is not None:
            return target
        raise ConversionError(f"{path}: unresolved local reference {url!r}")


def without_generated_title(blocks, css):
    if not blocks or blocks[0]["t"] not in {"Para", "Plain"}:
        return blocks
    nodes = blocks[0]["c"]
    if not nodes or nodes[0]["t"] != "Span" or css not in nodes[0]["c"][0][1]:
        return blocks
    value = plain(nodes[0]["c"][1]).strip()
    # Quarto flattens authored titles into the same span. Keep any title
    # that is not the recognizable generated title, including inline markup.
    generated = re.fullmatch(
        r"(?:(?:Definition|Proposition|Lemma|Theorem|Corollary)\s+\d+(?:[.]\d+)*[.]?|Proof[.]?)",
        value,
    )
    if not generated:
        return blocks
    rest = nodes[1:]
    if rest and rest[0]["t"] == "Space":
        rest = rest[1:]
    return ([{**blocks[0], "c": rest}] if rest else []) + blocks[1:]


def prepare_blocks(project, path, blocks):
    dependencies = set()
    emitted = set()
    result = []

    def proof(node, label):
        target = project.statements.get(label)
        if target is None or target.document == path and label not in emitted:
            raise ConversionError(f"{path}: proof has no preceding statement for {label!r}")
        if label in project.proofs:
            raise ConversionError(f"{path}: duplicate proof for {label!r}")
        project.proofs.add(label)
        if target.document != path:
            dependencies.add(target.document)
        ident, classes, pairs = attr_for(node)
        attributes = dict(pairs)
        if attributes.get("data-proves", label) != label:
            raise ConversionError(f"{path}: nested proof target disagrees with {label!r}")
        attributes["data-proves"] = label
        return {**node, "c": [[ident, classes, list(attributes.items())],
                              without_generated_title(node["c"][1], "proof-title")]}

    for block in blocks:
        if form := statement_kind(block):
            attr, body = block["c"]
            label = attr[0]
            emitted.add(label)
            final = next((i for i in range(len(body) - 1, -1, -1) if not is_html_comment(body[i])), -1)
            nested = None
            if final >= 0 and proof_node(body[final]) and sum(map(proof_node, body)) == 1:
                nested = body[final]
                body = body[:final] + body[final + 1:]
            result.append({**block, "c": [attr, without_generated_title(body, "theorem-title")]})
            if nested:
                result.append(proof(nested, label))
        elif proof_node(block) and (label := dict(attr_for(block)[2]).get("data-proves")):
            result.append(proof(block, label))
        else:
            result.append(block)
    return result, dependencies


def render_document(project, path, assets):
    document = project.documents[path]
    blocks, dependencies = prepare_blocks(project, path, document["blocks"])
    targets = {label: {"key": target.key} for (owner, label), target in project.targets.items() if owner == path}
    statements = {label: target.kind for label, target in project.statements.items() if target.document == path}
    links, asset_urls = {}, {}
    for node in walk(blocks):
        kind = node["t"]
        if any(name.lower().startswith("on") for name, _ in attr_for(node)[2]):
            raise ConversionError(f"{path}: event handler attribute is unsupported")
        if kind in {"RawBlock", "RawInline"} and not is_html_comment(node):
            raise ConversionError(f"{path}: unsupported raw markup")
        if kind not in {"Link", "Image"}:
            continue
        url = node["c"][2][0]
        parts = urlsplit(url)
        if not parts.scheme and not parts.netloc and parts.path:
            dest = document_relative_path(path, parts.path)
            if dest in assets:
                asset_urls[url] = urlunsplit(("", "", "/" + quote(dest), parts.query, parts.fragment))
                continue
        if kind == "Image":
            if parts.scheme not in {"http", "https"} and not parts.netloc:
                raise ConversionError(f"{path}: missing packaged image {url!r}")
            continue
        # Quarto's JSON writer can omit float anchors while retaining the
        # formatted reference. Keep that text when there is no local target.
        label = unquote(parts.fragment)
        if (url.startswith("#") and label.startswith(("fig-", "tbl-"))
                and "quarto-xref" in attr_for(node)[1] and (path, label) not in project.targets):
            attr, content, _ = node["c"]
            node.update(t="Span", c=[attr, content])
            continue
        if target := project.resolve(path, url):
            links[url] = {
                "key": target.label if target.kind in STATEMENTS.values() else target.key,
                "kind": "statement" if target.kind in STATEMENTS.values() else target.kind,
            }

    context = {"targets": targets, "statements": statements, "links": links, "assets": asset_urls}
    metadata = {**document.get("meta", {}), "tinytau-context": {"t": "MetaString", "c": json.dumps(context)}}
    pandoc = ["pandoc"] if shutil.which("pandoc") else ["quarto", "pandoc"]
    result = subprocess.run(
        [*pandoc, "--from=json", "--to=djot", "--wrap=none", "--lua-filter", str(Path(__file__).with_name("verso.lua"))],
        input=json.dumps({**document, "blocks": blocks, "meta": metadata}),
        text=True,
        capture_output=True,
    )
    if result.returncode:
        raise ConversionError(f"{path}: {result.stderr.strip()}")
    return result.stdout.rstrip(), dependencies


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("document", type=Path)
    parser.add_argument("--bundle-root", type=Path, help="Root for bundle paths, defaulting to the current directory")
    parser.add_argument("--asset", action="append", default=[], help="Declare a bundle-relative asset path")
    parser.add_argument(
        "--reference", type=Path, action="append", default=[], metavar="AST",
        help="Index another Pandoc JSON document for references. Repeat to add more documents.",
    )
    args = parser.parse_args()
    try:
        root = (args.bundle_root or Path.cwd()).resolve()
        documents = {}
        for source in [args.document, *args.reference]:
            document = source.resolve()
            if document.is_relative_to(root):
                name = document.relative_to(root).as_posix()
            elif args.bundle_root is not None:
                raise ConversionError(f"{source}: document is outside bundle root {args.bundle_root}")
            else:
                name = source.name
            if name in documents:
                raise ConversionError(f"{source}: repeated document path {name!r}")
            documents[name] = read_document(document)

        name, doc = next(iter(documents.items()))
        project = Project(documents)
        print(render_document(project, name, set(args.asset))[0])
    except (ConversionError, OSError, KeyError, TypeError, IndexError, ValueError) as error:
        parser.exit(1, f"convert: {error}\n")


if __name__ == "__main__":
    main()
