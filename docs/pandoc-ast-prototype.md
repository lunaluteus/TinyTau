# TinyTau Pandoc AST prototype

The human project owns source parsing, its compiler and filters, and the meaning of its document structure. It publishes Pandoc JSON. TinyTau consumes that JSON and generates Verso Manual Markdown with Blueprint blocks. The AI companion modules attach prose and checked Lean declarations by label.

For preview and local build instructions, see the [TinyTau README](../README.md).

## Published bundle

The publisher builds from the exact human commit. Its GitHub Release is tagged `ast-<full-commit-sha>` and contains `ast.tar.gz`. The tag resolves to that commit and the publisher keeps the uploaded archive unchanged. The example workflow normalizes archive order, timestamps, ownership and permissions. A rerun compares the rebuilt archive byte for byte with the uploaded asset and fails if they differ.

The archive contains `manifest.json` and the regular files listed in it. Every archive member, including directory entries, must have a unique path. Version 1 of the manifest is an ordered list of Pandoc JSON documents and a list of assets. Manifest fields must have unique names. Archive paths are relative to the archive root. Paths in links and images can be relative to the referring document or start with `/` to refer to the archive root. Published assets keep their archive paths relative to the site root. Verso reserves `-verso-data/` for its generated files. A chapter link such as `notes.qmd` must resolve to a document in the bundle. A link to a directory ending in `/` selects its `index.json` when present, including `/` for the archive root. Each document carries the Pandoc API version. The prototype reads the 1.23 JSON layout.

```json
{
  "version": 1,
  "documents": ["notes.json", "reading.json"],
  "assets": ["assets/points.svg"]
}
```

The [example publisher](../README.md#verify-and-build-locally) uses Quarto. Its workflow renders two documents and publishes a real Release. The sample uses Quarto’s native JSON export. Authors can use their existing project configuration. TinyTau uses the structure and text present in the export. Quarto 1.11.9 can omit a numbered figure or table’s label and caption. Figure and table references retain both the destination and the publisher's display text. A missing target is reported by the Blueprint build.

## Independent converter

Pandoc's Djot writer renders ordinary document content. The [Lua filter](../.converter/verso.lua) adapts heading tags, attributed spans and blocks, figures, rectangular tables, and Blueprint statements and references. Each invocation reads one chapter. Ordinary prose, lists, math and footnote bodies go through Pandoc's writer. Footnote labels are unique within each chapter, including in headings and nested blocks. Footnote bodies use Verso’s inline format, with line breaks between paragraphs. Figures and rectangular tables keep caption text when the export supplies it. Tables use Verso's `table` directive. Conversion stops on unsupported column widths or cell alignment. Images use ordinary image syntax with their supplied alternate text. Image layout uses the site's default styling. Section links retain their source display text. A heading inside a block remains in that block and keeps its reference target. Inline code and code blocks retain their attributes and reference targets. Subscripts, superscripts, strikethrough, underlining, small caps and hard line breaks use Verso roles.

Run from the bundle root with Pandoc 3.10:

```sh
pandoc --from=json --to=djot --wrap=none --lua-filter=/path/to/TinyTau/.converter/verso.lua reading.json
```

The filter recognizes `def`, `lem`, `prp`, `thm`, and `cor` with either a dash or a colon. A reference to `thm:identity` becomes a Blueprint reference to that exact label. A `sec` reference becomes a Verso section reference. The book build resolves these references. For a native LaTeX theorem, Pandoc can put its label in a leading empty span inside the statement.

Within each chapter, a proof belongs to the most recent theorem-like environment. A proof inside a statement is emitted after the statement so Blueprint can attach it. A proof before the first statement stops conversion with a chapter-specific error. Remarks and solutions retain their own class.

## Sync and CI

[The downstream config](../.tinytau/config.json) chooses a human repository and a branch or tag. The lock stores `human-commit-sha` and `human-ast-sha`, the latter in `sha256:<hex>` form over the exact downloaded archive bytes. The Blueprint’s **Source documents** link opens the repository at the locked commit.

```sh
python3 .tinytau/ast/sync.py sync
python3 .tinytau/ast/sync.py check
```

`sync` resolves the configured branch or tag to a commit, checks that its Release tag points to that commit, downloads the archive, and stages generation before installing the new chapters and lock. Missing releases or a failed conversion leave the current version in place. The sync commands use a POSIX file lock per working tree. An update has exclusive access while consistency checks can run together, so a check sees the version lock and the corresponding chapters. Commit the lock and the synchronized files together. `sync --commit <sha>` selects an older published version. For local tests, both commands accept an already downloaded `--archive`, and `sync` also requires an explicit `--commit` in that case.

File ownership and contribution rules are in the [Blueprint source rules](../.tinytau/schema/roadmap.md). A document named `index.json` gets its own `Index.lean`. Document paths can include Unicode letters or start with digits, and generated Lean imports quote the module names when required. TinyTau uses a SHA-256 digest of the document path when a module name would exceed Lake's filename limit, when a path component contains no letters or digits, or when multiple paths normalize to the same name after case folding. Module imports use the same name as the generated file. A collision with an existing readable `-ai` companion reports the new filename for each candidate so the author can identify its document. A hashed companion keeps its corresponding module name even if its colliding peer is later removed. Companion modules import their associated generated module. They can attach `@[blueprint "…"]` to a checked declaration or supply a missing proof body. The project sets `verso.blueprint.autoDeps` once in its Lake configuration. Explicit `uses` is available for authored dependencies, and `bpref` is a navigation link.

The [CI workflow](../.github/workflows/ci.yml) verifies the pinned bundle, builds the Blueprint, and uploads the site.
