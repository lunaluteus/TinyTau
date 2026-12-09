---
name: Verification and CI Check Guide
description: Defines local Lean/Blueprint verification standards, the GitHub Actions CI workflow, and how to check CI status.
---

## Local Verification

Changes must satisfy the checks enforced by [TinyTau CI](/.github/workflows/ci.yml):

1. **Human File Integrity**: `python3 .tinytau/scripts/sync.py check` passes (no human-generated file under `Blueprint/` was modified).
2. **Clean Library Build**: `lake build` succeeds with zero errors and zero non-`sorry` warnings across `<ProjectName>` (if the library currently has no `sorry`s, `lake build --wfail` should pass).
3. **No Custom Axioms or `native_decide`**: All declarations depend only on `propext`, `Classical.choice`, `Quot.sound`, and (when intentionally scaffolding statements) `sorryAx` (`axiom-audit-allow: "propext,Classical.choice,Quot.sound,sorryAx"`). Never introduce `native_decide` (`Lean.ofReduceBool`) or custom `axiom`s.
4. **Blueprint Site Check** (when `Blueprint/` changes): `lake exe vbp build && lake exe vbp check` succeeds cleanly; remaining `sorry`s are tracked transparently in `lake exe vbp query stats` and the Blueprint site.

### Resource & Memory Awareness

Each Lean process importing Mathlib (or building VersoBlueprint) can consume several GiB of RAM. Before running builds—especially when using subagents—check available memory and swap (e.g. `free -h`, `nproc`) and budget concurrency accordingly:

- Start conservatively while observing actual memory headroom (e.g. capping `LEAN_NUM_THREADS`, using targeted module builds during iteration, and avoiding overlapping heavy `lake build` / `vbp` runs on tight or zero-swap hosts), then scale concurrency up once stable—the goal is to maximize throughput without triggering OOM kills or host crashes.

## GitHub Actions CI

[TinyTau CI](/.github/workflows/ci.yml) is the **only blocking CI workflow**. It runs on pushes to the branches configured under `on.push.branches` and on pull requests:

- **`compare-human`** runs `python3 .tinytau/scripts/sync.py check` to verify `Blueprint/` human-generated files against the AST release locked in [`.tinytau/sync.yml`](/.tinytau/sync.yml).
- **`lean`** (`needs: compare-human`) runs `lean-action` (`lake build` + `axiom-audit`). It completes independently of site generation so code verification reports immediately.
- **`blueprint`** (`needs: lean`) runs `lake exe vbp build` and `lake exe vbp check`, and uploads `_out/site/html-multi` on pushes.
- **`pages`** (`needs: blueprint`, push only) deploys the Blueprint site to GitHub Pages.
- **`add-tag`** (`needs: lean`, push only, non-blocking) tags Lean toolchain updates.

## Checking CI Status

Query recent [TinyTau CI](/.github/workflows/ci.yml) runs on the current branch (`--branch` with `workflowName` filtering works even when `.github/workflows/ci.yml` only exists on a non-default branch):

```sh
gh run list --branch "$(git branch --show-current)" --limit 10 --json databaseId,workflowName,status,conclusion,createdAt,headSha,url --jq '[.[] | select(.workflowName == "TinyTau CI")]'
```

- **Failing (blocking)**: The latest run has `status: completed` and a failing `conclusion` (`failure`, `timed_out`, or `startup_failure`). This blocks new work and triggers `Fix` mode.
- **Active**: Any listed run has a `status` other than `completed`. Non-fix auto-pushes wait until no runs are active.
- **Inspecting logs**: Run `gh run view <run-id> --log-failed` to diagnose a failing run.
