---
name: Blueprint Structure and AST Release Contract
description: Defines the upstream Pandoc JSON AST release format, Blueprint/ file ownership, and Lean declaration attachment rules.
---

## Upstream AST Release Contract

The human repository (`human-repo` in [`.tinytau/config.yml`](/.tinytau/config.yml)) owns its source format, macros, and build pipeline, and publishes standard Pandoc JSON AST releases for TinyTau to consume:

- **Release tag**: `ast-<full-40-char-commit-sha>`, pointing to that exact commit on `human-branch`.
- **Release asset**: a gzip-compressed tar archive named `ast.tar.gz` (no symlinks or `..` path escapes).
- **Archive layout**:
  - `manifest.json` at the archive root with a non-empty ordered list of Pandoc JSON AST paths:
    ```json
    {
      "documents": ["intro.json", "area1/topic.json"]
    }
    ```
  - Each listed `.json` file is a standard Pandoc JSON AST compatible with Pandoc 3.x and [`pandoc-verso`](https://github.com/sun123zxy/pandoc-verso).
  - Any other regular files in the archive (figures, diagrams, etc.) are treated as local assets and copied verbatim under `Blueprint/Assets/`.

## Ownership Rule under `Blueprint/`

- **Human-generated files (strictly read-only for AI)**:
  - Every `.lean` file under `Blueprint/` whose stem does **not** end with `AI` (e.g., `Blueprint/Topic.lean`, `Blueprint/Area1/Topic.lean`).
  - Everything under `Blueprint/Assets/`.
  - These files are generated mechanically by `.tinytau/scripts/sync.py sync` using the `verso-blueprint.lua` writer locked in `.lake/packages/PandocVerso/` and verified byte-for-byte by `sync.py check`.
- **AI-maintained files**:
  - Companion and supplementary Verso modules under `Blueprint/` whose stem ends with `AI` (e.g., `Blueprint/TopicAI.lean`, `Blueprint/Foundations/ExtraAI.lean`).
  - Root `Blueprint.lean` (includes human modules, AI companion modules, `{blueprint_graph}`, and `{blueprint_summary}`).

## Module Path Mapping

Each path in `manifest.json` maps deterministically to a Lean module under `Blueprint/`:

- Path segments are converted to UpperCamelCase Lean identifiers (splitting on non-alphanumeric characters); e.g., `area1/prime-gaps.json` → `Blueprint/Area1/PrimeGaps.lean` (`Blueprint.Area1.PrimeGaps`).
- Mapping to a stem ending in `AI` or colliding with another document in the same manifest is an error.

## Connecting Formalizations to the Blueprint

- Formalizations live in `<ProjectName>/` and attach to human statement labels via `@[blueprint "label"]` (requiring only `import VersoBlueprint`—never import `Blueprint/*` or `PandocVerso` from the math library).
- Project-wide `weak.verso.blueprint.autoDeps = true` in `lakefile.toml` infers statement and proof dependencies automatically from compiled Lean declarations.
- Use `Blueprint/<Topic>AI.lean` when you need informal supplementary lemmas (`:::lemma_ "lem-aux"`) or missing proofs (`:::proof "thm-main"`) that cannot be expressed solely by attaching Lean code to existing human statements.
