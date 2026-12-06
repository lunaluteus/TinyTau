---
name: Lean Documentation Schema
description: Defines requirements for Lean documentation and Blueprint declaration attributes.
---

## Lean File Documentation

- Begin new `.lean` files under `<ProjectName>/` with the standard copyright and author header using `copyright-name` from [`.tinytau/config.yml`](/.tinytau/config.yml).
- Begin substantive new Lean files with a module docstring describing the mathematics covered and its purpose.
- Document public definitions, main theorems, non-obvious abbreviations, and exported instances whose purpose is unclear.

## Connecting Declarations to the Blueprint

- Attach Lean declarations (both `def`/`structure`/`class`/`inductive` and `theorem`) to Blueprint statements uniformly using `@[blueprint "label", nolint docBlame]` (where `"label"` matches the statement label in `Blueprint/`), and **omit** any `/-- ... -/` docstring on the attached declaration.
  - Because `VersoBlueprint` treats a declaration docstring on `@[blueprint "label"]` as an authored informal statement body, omitting `/-- ... -/` keeps the attachment a pure bodyless association that composes cleanly with `Blueprint/<Topic>.lean` without needing `import Blueprint.*` (only `import VersoBlueprint` is required; `nolint` is already transitively imported via `Mathlib`/`TauCeti`).
  - Keep normal `/-- ... -/` docstrings (and `docBlame`) on non-blueprint helper definitions.
- Rely on project-wide `verso.blueprint.autoDeps` to infer dependencies from compiled Lean terms; add explicit `uses := [...]` or `proofUses := [...]` only when an informal dependency is not yet reflected in Lean.
