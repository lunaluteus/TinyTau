---
name: TinyTau Initialization (`tinytau doctor`)
description: Run a diagnostic self-check of configuration, upstream access, and local tooling, explain each tool's role and necessity, and help initialize the project.
---

## Doctor Self-Check

First read [`README.md`](/README.md), [`.tinytau/config.yml`](/.tinytau/config.yml), [`.tinytau/sync.yml`](/.tinytau/sync.yml), [`schema/pandoc.md`](/.tinytau/schema/pandoc.md), and [`guide/check.md`](/.tinytau/guide/check.md), then inspect the local environment:

### Repository & Upstream Access

- **Git & Checkout** *(Required)*: Run `git --version`, `git status`, `git branch --show-current`, and `git remote -v`. Check whether the current branch is listed under `on.push.branches` in [`.github/workflows/ci.yml`](/.github/workflows/ci.yml), and if `gh.auto-push` is `true`, check for an upstream tracking branch (`git rev-parse --abbrev-ref --symbolic-full-name @{u}`).
- **TinyTau Config** *(Required for `Sync`)*: Check whether [`.tinytau/config.yml`](/.tinytau/config.yml) still contains sample placeholders, and resolve the `<human-branch>` tip commit `<sha>` on `<human-repo>` (via `gh api repos/<human-repo>/commits/<human-branch> --jq .sha` if `gh` is authenticated, or `git ls-remote https://github.com/<human-repo>.git refs/heads/<human-branch>`).
- **Upstream AST Release** *(Required for `Sync`)*: Report the AST release status on `<human-repo>` against [`schema/pandoc.md`](/.tinytau/schema/pandoc.md) — check whether release tag `ast-<sha>` exists for the `<human-branch>` tip and contains an `ast.tar.gz` asset (e.g., via `gh release view ast-<sha> -R <human-repo> --json tagName,assets` or the GitHub Releases API), and if missing, whether any older `ast-*` releases exist on `<human-repo>`.
- **Upstream `TauCeti` Tags** *(Required when `bump: true`)*: Check `git ls-remote --tags --refs https://github.com/TauCetiProject/TauCeti.git "refs/tags/v*"`.

### Local Toolchain

- **Lean 4 & Lake** *(Required)*: Check `lean-toolchain`, `lakefile.toml`, and `lake --version`. Note if the project still uses the default `Library` name (optional to rename).
- **Pandoc 3.x & Python 3** *(Required for `Sync` and `compare-human`)*: Check `pandoc --version` (3.14 recommended) and `python3 --version`.
- **Search (`rg` / `grep`)** *(Recommended)*: Check `rg --version` or `grep --version`.
- **`lean-lsp-mcp`** *(Optional)*: Check whether `lean-lsp-mcp` is available for interactive Lean diagnostics.
- **GitHub CLI (`gh`)** *(Optional)*: Check `gh --version` and `gh auth status` (for `gh.*` automation and private `human-repo` access).

## Report Format

Present the doctor results in a concise table (`Item | Status | Necessity | Purpose`), summarizing any placeholders or missing tools.

## Guided Setup

Offer to help with:

1. **Install or Fix Missing Tools** (OS-specific instructions).
2. **Configure `.tinytau/config.yml`, CI, & GitHub Pages**:
   - Fill in [`.tinytau/config.yml`](/.tinytau/config.yml) placeholders.
   - If the current working branch is not listed under `on.push.branches` in [`.github/workflows/ci.yml`](/.github/workflows/ci.yml), ask the user whether to update `on.push.branches` to include it (do not modify `ci.yml` silently).
   - Remind the user to enable GitHub Pages (**Settings → Pages → Source: GitHub Actions**). If deploying from a non-default branch, also check the `github-pages` environment's deployment branch policy so the `Pages` CI job is allowed to deploy that branch.
3. **Set Up Upstream AST Publishing** *(re-check after updating `config.yml`; if `ast-<sha>` / `ast.tar.gz` is missing on `human-repo`)*:
   - Point the user to [`schema/pandoc.md`](/.tinytau/schema/pandoc.md) and the AST publishing guide in [`README.md`](/README.md).
   - If `human-repo` is the **same repository** as the current checkout, offer to set up the AST publishing CI workflow on `human-branch` (ask the user first — do not set it up or modify `human-branch` silently).
4. **Initialize the Lean Library** *(optional if keeping `Library`)*:
   - Ask for UpperCamelCase `<ProjectName>`.
   - Update `name`, `defaultTargets`, `weak.verso.blueprint.project`, and `[[lean_lib]] name` in `lakefile.toml`.
   - Rename `Library.lean` / `Library/` to `<ProjectName>.lean` / `<ProjectName>/` and update imports in `Blueprint.lean`. Keep at least one non-empty declaration in the library root (do not leave it completely empty) so `lean-action`'s `axiom-audit` passes on the first push.
   - Run `lake update` (or `lake build`) and verify per [`guide/check.md`](/.tinytau/guide/check.md).
5. **Offer to Run the First `Sync`** via `python3 .tinytau/scripts/sync.py sync` once an AST release exists on `human-repo`.
