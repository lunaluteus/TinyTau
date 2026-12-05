---
name: Lean Documentation Schema
description: Defines requirements for Lean documentation and Blueprint declaration attributes.
---

## Lean File Documentation

- Begin new `.lean` files under `<ProjectName>/` with the standard copyright and author header using `copyright-name` from [`.tinytau/config.yml`](/.tinytau/config.yml).
- Begin substantive new Lean files with a module docstring describing the mathematics covered and its purpose.
- Document public definitions, main theorems, non-obvious abbreviations, and exported instances whose purpose is unclear.

## Connecting Declarations to the Blueprint

- Attach Lean declarations to Blueprint statements using `@[blueprint "label"]` (where `"label"` matches the statement label in `Blueprint/`).
- Only `import VersoBlueprint` is needed for `@[blueprint]`; do not import `Blueprint/*` or `PandocVerso` from `<ProjectName>/`.
- Rely on project-wide `verso.blueprint.autoDeps` to infer dependencies from compiled Lean terms; add explicit `uses := [...]` or `proofUses := [...]` only when an informal dependency is not yet reflected in Lean.
