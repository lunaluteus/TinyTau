---
name: Upstream Pandoc AST Release Contract
description: Defines the upstream Pandoc JSON AST release format, module path mapping, and sync lockfile verified by sync.py.
---

The human repository (`human-repo` in [`.tinytau/config.yml`](/.tinytau/config.yml)) owns its source format, macros, and build pipeline, and publishes standard Pandoc JSON AST releases for TinyTau to consume:

- **Release tag**: `ast-<human-commit-sha>`, pointing to that exact commit on `human-branch`.
- **Release asset**: a gzip-compressed tar archive named `ast.tar.gz` (no symlinks or `..` path escapes).
- **Archive layout**:
  - `manifest.json` at the archive root with a non-empty ordered list of Pandoc JSON AST paths:
    ```json
    {
      "documents": ["intro.json", "area1/topic.json"]
    }
    ```
  - Each listed `.json` file is a standard Pandoc JSON AST compatible with Pandoc 3.x and [`pandoc-verso`](https://github.com/sun123zxy/pandoc-verso).
  - Any other regular files in the archive are copied verbatim into `Blueprint/` at their relative archive path.

## Module Path Mapping

Each path in `manifest.json` maps deterministically to a read-only Lean module under `Blueprint/`:

- Path segments become UpperCamelCase Lean identifiers (splitting on non-alphanumeric characters); e.g. `area1/prime-gaps.json` → `Blueprint/Area1/PrimeGaps.lean` (`Blueprint.Area1.PrimeGaps`).
- Mapping to a stem ending in `AI` or colliding with another document in the same manifest is an error.

## Sync & Verification

`.tinytau/scripts/sync.py sync` converts each document using the `filters/verso-blueprint.lua` writer locked in `.lake/packages/PandocVerso/` and records `human-commit-sha` and `human-ast-checksum` in [`.tinytau/sync.yml`](/.tinytau/sync.yml). `.tinytau/scripts/sync.py check` verifies byte-for-byte equality of all synced human files under `Blueprint/`.
