---
name: Sync
description: Import the latest human AST release into Blueprint/ via sync.py and realign Blueprint.lean and *AI.lean companions. Do not edit math library Lean files in a Sync commit.
---

## Import Human AST Release

1. Run the sync script for `<latest-sha>`:

   ```sh
   python3 .tinytau/scripts/sync.py sync --sha <latest-sha>
   ```

   This downloads and verifies `ast.tar.gz` from tag `ast-<latest-sha>`, converts each document in `manifest.json` using the locked `pandoc-verso` writer into `Blueprint/`, and updates `.tinytau/sync.yml`.

2. Update root `Blueprint.lean` so it imports and `{include 0 ...}`s the current generated `Blueprint.<Mod>` modules in manifest order (alongside any `*AI.lean` modules under `Blueprint/`).

## Realign AI Companion Modules (`*AI.lean`)

Inspect `git diff Blueprint/` for all changed human statements and labels:

- **Unchanged statement labels & meaning** (including purely editorial/formatting edits): Leave existing `*AI.lean` attachments untouched.
- **Modified statements whose mathematical meaning changed**: Do **not** edit `<ProjectName>/` Lean files in a `Sync` commit. Instead, **comment out** the stale `blueprint_attach` line in `*AI.lean` and write a concise inline comment right above it explaining *why* it was detached and *what follow-up is needed* (so `vbp` immediately demotes the node back to `prose-only` and queues it deterministically for the next `Feat` turn).
- **Added statements**: Leave unattached for a follow-up `Feat` turn (or add brief notes/stepping-stone lemmas in `*AI.lean` if needed).
- **Renamed or deleted human documents/labels**: Rename or prune obsolete `*AI.lean` references and `blueprint_attach` bindings directly in `*AI.lean` (no edits to `<ProjectName>/` needed; leave a brief note if obsolete declarations in `<ProjectName>/` should be cleaned up in a follow-up `Refactor`).

## Verify and Commit

Follow [`worker.md`](../worker.md#committing-work).
