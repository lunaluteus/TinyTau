---
name: Sync
description: Import the latest human AST release into Blueprint/ via sync.py and realign Blueprint.lean and *AI.lean companions. Do not edit math library Lean files in a Sync commit.
---

## Import Human AST Release

1. Run the sync script for `<latest-sha>`:

   ```sh
   python3 .tinytau/scripts/sync.py sync --sha <latest-sha>
   ```

   This downloads and verifies `ast.tar.gz` from tag `ast-<latest-sha>`, converts each document in `manifest.json` using the locked `pandoc-verso` writer into `Blueprint/`, copies local assets into `Blueprint/Assets/`, and updates `.tinytau/sync.yml`.

2. Update root `Blueprint.lean` so it imports and `{include 0 ...}`s the current generated `Blueprint.<Mod>` modules in manifest order (alongside any corresponding `Blueprint.<Mod>AI` companion modules).

## Realign AI Companion Modules (`*AI.lean`)

- **Unchanged statement labels & meaning**: Leave existing `*AI.lean` modules untouched.
- **Added or modified statements**: Update `*AI.lean` notes or supplementary lemmas if needed. Do **not** edit `<ProjectName>/` Lean files in a `Sync` commit; record any formalization discrepancies as a brief note in the relevant `*AI.lean` (or commit message) for a follow-up `Refactor` or `Feat` commit.
- **Renamed or deleted human documents/labels**: Rename or prune obsolete `*AI.lean` references and note any orphaned `@[blueprint]` attributes in `<ProjectName>/` for a follow-up `Refactor` commit.

## Verify and Commit

1. Run `python3 .tinytau/scripts/sync.py check` and `lake build --wfail`.
2. Self-check against [`guide/rubrics.md`](/.tinytau/guide/rubrics.md) and commit per [`worker.md`](./worker.md#committing-work).
