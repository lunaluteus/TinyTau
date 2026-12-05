---
name: Verification and CI Check Guide
description: Defines local Lean/Blueprint verification standards, the GitHub Actions CI workflow, and how to check CI status.
---

## Local Verification

Changes must satisfy the checks enforced by [TinyTau CI](/.github/workflows/ci.yml):

1. **Human File Integrity**: `python3 .tinytau/scripts/sync.py check` passes (no human-generated file under `Blueprint/` was modified).
2. **Warning-Free Build**: `lake build --wfail` succeeds with zero errors and zero warnings across both `<ProjectName>` and `Blueprint`.
3. **Standard Axioms Only**: All declarations depend only on `propext`, `Classical.choice`, and `Quot.sound` (`axiom-audit-allow: "propext,Classical.choice,Quot.sound"`). Do not leave `sorry` / `admit` (`sorryAx`), `native_decide` (`Lean.ofReduceBool`), or custom `axiom`s.
4. **Blueprint Site Check** (when `Blueprint/` or `@[blueprint]` attributes change): `lake exe vbp build && lake exe vbp check` succeeds cleanly.

## GitHub Actions CI

[TinyTau CI](/.github/workflows/ci.yml) is the **only blocking CI workflow**. It runs on pushes to `main`/`master` and on pull requests:

- **`compare-human`** runs `python3 .tinytau/scripts/sync.py check` to verify `Blueprint/` human-generated files against the AST release locked in [`.tinytau/sync.yml`](/.tinytau/sync.yml).
- **`lean`** (`needs: compare-human`) runs `lean-action` (`lake build --wfail` + `axiom-audit`). It completes independently of site generation so code verification reports immediately.
- **`blueprint`** (`needs: lean`, push only) runs `lake exe vbp build` and `lake exe vbp check`, then uploads `_out/site/html-multi`.
- **`pages`** (`needs: blueprint`) deploys the Blueprint site to GitHub Pages.
- **`add-tag`** (`needs: lean`, non-blocking) tags Lean toolchain updates.

## Checking CI Status

Query recent [TinyTau CI](/.github/workflows/ci.yml) runs on the current branch (`<branch>`):

```sh
gh run list --workflow ci.yml --branch <branch> --limit 10 --json databaseId,status,conclusion,createdAt,headSha,url
```

- **Failing (blocking)**: The latest run has `status: completed` and a failing `conclusion` (`failure`, `timed_out`, or `startup_failure`). This blocks new work and triggers `Fix` mode.
- **Active**: Any listed run has a `status` other than `completed`. Non-fix auto-pushes wait until no runs are active.
- **Inspecting logs**: Run `gh run view <run-id> --log-failed` to diagnose a failing run.
