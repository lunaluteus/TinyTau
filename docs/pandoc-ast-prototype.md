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

The [example publisher](../README.md#verify-and-build-locally) uses Quarto. Its workflow renders two documents and publishes a real Release. In a book with custom Quarto features, the publisher's filters must preserve the relevant information in standard Pandoc nodes. For example, Quarto's default JSON output may omit a numbered figure or table's label and caption. The sample publisher registers JSON-specific Quarto renderers to preserve those labels and captions in standard `Figure` and `Table` nodes.

## Independent converter

Pandoc's Djot writer renders ordinary document content. The [Lua filter](../.converter/verso.lua) adapts heading tags, attributed spans and blocks, figures, rectangular tables, and Blueprint statements, proofs and references. The [Python entry point](../.converter/convert.py) indexes the bundle's labels and links before calling Pandoc. Ordinary prose, lists, math and footnote bodies go through Pandoc's writer. Footnote labels are unique within each chapter, including in headings and nested blocks. Footnote bodies use Verso’s inline format, with line breaks between paragraphs. Rectangular tables retain captions, column widths and alignment, including a cell's explicit alignment. Verso numbers top-level headings. A heading inside a block remains in that block and keeps its reference target. Inline code and code blocks retain their attributes and reference targets. Subscripts, superscripts, strikethrough, underlining, small caps and hard line breaks use Verso roles.

Run from the bundle root with Pandoc 3.10:

```sh
python3 .converter/convert.py reading.json --reference notes.json --asset assets/points.svg
```

Use the converter's path from your checkout if it lives outside the bundle. Repeat `--reference` and `--asset` for additional documents and assets.

A Div with an ID and a supported statement class (`definition`, `lemma`, `proposition`, `theorem` or `corollary`) becomes a Blueprint statement. The ID is its label. A `proof` Div can use `data-proves` to select a statement. A final proof nested directly in a statement is placed immediately after it. Cross-chapter references use the bundle index to choose Verso's section reference or Blueprint's statement reference.

## Sync and CI

[The downstream config](../.tinytau/config.json) chooses a human repository and a branch or tag. The lock stores `human-commit-sha` and `human-ast-sha`, the latter in `sha256:<hex>` form over the exact downloaded archive bytes. The Blueprint’s **Source documents** link opens the repository at the locked commit.

```sh
python3 .tinytau/ast/sync.py sync
python3 .tinytau/ast/sync.py check
```

`sync` resolves the configured branch or tag to a commit, checks that its Release tag points to that commit, downloads the archive, and stages generation before installing the new chapters and lock. Missing releases or a failed conversion leave the current version in place. The sync commands use a POSIX file lock per working tree. An update has exclusive access while consistency checks can run together, so a check sees the version lock and the corresponding chapters. Commit the lock and the synchronized files together. `sync --commit <sha>` selects an older published version. For local tests, both commands accept an already downloaded `--archive`, and `sync` also requires an explicit `--commit` in that case.

File ownership and contribution rules are in the [Blueprint source rules](../.tinytau/schema/roadmap.md). A document named `index.json` gets its own `Index.lean`. Document paths can include Unicode letters or start with digits, and generated Lean imports quote the module names when required. TinyTau uses a SHA-256 digest of the document path when a module name would exceed Lake's filename limit, when a path component contains no letters or digits, or when multiple paths normalize to the same name after case folding. Module imports use the same name as the generated file. A collision with an existing readable `-ai` companion reports the new filename for each candidate so the author can identify its document. A hashed companion keeps its corresponding module name even if its colliding peer is later removed. Companion modules import their associated generated module. They can attach `@[blueprint "…"]` to a checked declaration or supply a missing proof body. If the human project later supplies the same proof body, the Blueprint build reports the collision. The project sets `verso.blueprint.autoDeps` once in its Lake configuration. Explicit `uses` is available for authored dependencies, and `bpref` is a navigation link.

The [CI workflow](../.github/workflows/ci.yml) verifies the pinned bundle, builds the Blueprint, and uploads the site.
