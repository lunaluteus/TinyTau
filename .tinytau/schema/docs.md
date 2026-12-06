---
name: Lean Documentation Schema
description: Defines requirements for Lean documentation and Blueprint declaration attributes.
---

## Lean File Documentation

- Begin new `.lean` files under `<ProjectName>/` with the standard copyright and author header using `copyright-name` from [`.tinytau/config.yml`](/.tinytau/config.yml).
- Begin substantive new Lean files with a module docstring describing the mathematics covered and its purpose.
- Document public definitions, main theorems, non-obvious abbreviations, and exported instances whose purpose is unclear.

## Connecting Declarations to the Blueprint

- Keep `<ProjectName>/` pure Lean 4 (`module` files with normal `/-- ... -/` docstrings and **no** `VersoBlueprint` or `Blueprint.*` imports).
- Attach compiled Lean declarations and/or informal dependency edges to Blueprint statements from `Blueprint/*AI.lean` using `blueprint_attach` (from `import PandocVerso`):
  ```lean
  blueprint_attach "def-even" (lean := Library.IsEven)
  blueprint_attach "thm-even-add" (lean := [Library.isEven_add]) (uses := ["def-even"])
  blueprint_attach "thm-future" (uses := ["thm-even-add"])
  ```
- Rely on project-wide `verso.blueprint.autoDeps` to infer dependencies from attached Lean declarations; add explicit `uses := [...]` or `proofUses := [...]` for unformalized nodes or informal dependencies not yet reflected in Lean.
