---
name: Worker Mode `Fix`
description: Diagnose and resolve the latest failed CI run on the current branch before taking on any other mode.
---

## Procedure

1. **Inspect Failed Run**: Inspect failure logs per [`guide/check.md`](/.tinytau/guide/check.md#checking-ci-status).
2. **Diagnose & Fix Root Cause**:
   - **`compare-human` failure**: Restore any accidentally modified human-generated file under `Blueprint/` using `python3 .tinytau/scripts/sync.py sync --sha <locked-sha>` (leaving `.tinytau/sync.yml` unchanged).
   - **`lean` failure**: Fix compilation errors, warnings (`--wfail`), or non-standard axioms (`axiom-audit`).
   - **`blueprint` or `pages` failure**: Identify the root cause:
     - Network/transient failure: ignore and continue to the next actionable mode.
     - Configuration issue (`lakefile.toml`, `.tinytau/config.yml`, `.github/workflows/ci.yml`, or GitHub's `github-pages` deployment branch policy): report to the human and do not modify config files without instruction.
     - Blueprint/Lean issue (broken `{bpref}` / `{ref}`, duplicate labels, invalid `*AI.lean` syntax): fix it cleanly.
3. **Verify & Commit**: Follow [`worker.md`](../worker.md#committing-work).
