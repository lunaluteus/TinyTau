---
name: TinyTau Initialization (`tinytau doctor`)
description: Interactively diagnose local tooling, configuration, and upstream AST readiness, then walk the user step-by-step through initializing a TinyTau project.
---

## Interaction Style

Run the **Doctor Self-Check** first, then walk the user through **Steps 1–6 one step at a time** as an interactive checklist:

- Label each step clearly (`Step k/6`) and explain briefly why it matters.
- Wait for the user's answer or confirmation before editing files or advancing to the next step; never modify configuration, `ci.yml`, or Lean files silently.
- If a step is already satisfied, note that briefly and move straight to the next step that needs input.

## Doctor Self-Check

Before speaking to the user, read [`README.md`](/README.md), [`.tinytau/config.yml`](/.tinytau/config.yml), [`.tinytau/sync.yml`](/.tinytau/sync.yml), [`schema/pandoc.md`](/.tinytau/schema/pandoc.md), and [`guide/check.md`](/.tinytau/guide/check.md), and inspect:

### Repository & Upstream Access

- **Git & Checkout** *(Required)*: Run `git --version`, `git status`, `git branch --show-current`, and `git remote -v`. Check whether the current branch is listed under `on.push.branches` in [`.github/workflows/ci.yml`](/.github/workflows/ci.yml), and if `gh.auto-push` is `true`, check for an upstream tracking branch (`git rev-parse --abbrev-ref --symbolic-full-name @{u}`).
- **TinyTau Config** *(Required for `Sync`)*: Check whether [`.tinytau/config.yml`](/.tinytau/config.yml) still contains sample placeholders, and resolve the `<human-branch>` tip commit `<sha>` on `<human-repo>` (via `gh api repos/<human-repo>/commits/<human-branch> --jq .sha` if `gh` is authenticated, or `git ls-remote https://github.com/<human-repo>.git refs/heads/<human-branch>`).
- **Upstream AST Release** *(Required for `Sync`)*: Check against [`schema/pandoc.md`](/.tinytau/schema/pandoc.md) whether release tag `ast-<sha>` exists for the `<human-branch>` tip on `<human-repo>` and contains an `ast.tar.gz` asset (e.g., via `gh release view ast-<sha> -R <human-repo> --json tagName,assets` or the GitHub Releases API), and if missing, whether any older `ast-*` releases exist.
- **Upstream `TauCeti` Tags** *(Required when `bump: true`)*: Check `git ls-remote --tags --refs https://github.com/TauCetiProject/TauCeti.git "refs/tags/v*"`.

### Local Toolchain

- **Lean 4 & Lake** *(Required)*: Check `lean-toolchain`, `lakefile.toml`, and `lake --version`. Note if the project still uses the default `Library` name.
- **Pandoc 3.x & Python 3** *(Required for `Sync` and `compare-human`)*: Check `pandoc --version` (3.14 recommended) and `python3 --version`.
- **Search (`rg` / `grep`)** *(Recommended)*: Check `rg --version` or `grep --version`.
- **`lean-lsp-mcp`** *(Optional)*: Check whether `lean-lsp-mcp` is available for interactive Lean diagnostics.
- **GitHub CLI (`gh`)** *(Optional)*: Check `gh --version` and `gh auth status` (for `gh.*` automation and private `human-repo` access).

## Interactive Walkthrough

Guide the user through these steps in order:

### Step 1/6 — Doctor Report & Local Toolchain
- Present all Doctor results in a concise table (`Item | Status | Necessity | Purpose`), highlighting any placeholders or missing tools.
- If any required tool is missing (or the user wants to set up optional tools like `gh` or `lean-lsp-mcp`), provide OS-specific install/auth commands and re-check once done before advancing.

### Step 2/6 — Project Configuration (`.tinytau/config.yml`)
- Walk through the fields in [`.tinytau/config.yml`](/.tinytau/config.yml): `human-repo`, `human-branch`, `copyright-name`, and optional automation settings (`sync-min-interval`, `bump`, `gh.*`).
- Apply the user's choices to [`.tinytau/config.yml`](/.tinytau/config.yml).

### Step 3/6 — Upstream AST Release Check
- Re-check `<human-repo>` / `<human-branch>` after Step 2 and report the `ast-<sha>` / `ast.tar.gz` release status.
- If missing, explain what `Sync` expects and point the user to [`schema/pandoc.md`](/.tinytau/schema/pandoc.md) and the AST publishing guide in [`README.md`](/README.md); ask whether they want to pause to set it up or continue the remaining steps first.

### Step 4/6 — Branch, CI, & GitHub Pages
- If the current branch is not listed under `on.push.branches` in [`.github/workflows/ci.yml`](/.github/workflows/ci.yml), ask whether to add it.
- If `gh.auto-push` is `true` and no upstream tracking branch (`@{u}`) is set, remind or help configure it.
- Remind the user to enable GitHub Pages (**Settings → Pages → Source: GitHub Actions**). If deploying from a non-default branch, also note the `github-pages` environment's deployment branch policy so the `Pages` job is allowed to deploy that branch.

### Step 5/6 — Lean Library Identity *(Optional)*
- Ask whether to keep the default `Library` name or rename it to an UpperCamelCase `<ProjectName>`.
- If renaming: update `name`, `defaultTargets`, `weak.verso.blueprint.project`, and `[[lean_lib]] name` in `lakefile.toml`; rename `Library.lean` / `Library/` to `<ProjectName>.lean` / `<ProjectName>/` and update imports in `Blueprint.lean`. Keep at least one non-empty declaration in the library root so `lean-action`'s `axiom-audit` passes on the first push.

### Step 6/6 — First `Sync`, Verification, & Launch
- If an upstream `ast-<sha>` release is available, ask whether to run the first sync (`python3 .tinytau/scripts/sync.py sync`).
- Run `lake update` (or `lake build`) and verify the setup per [`guide/check.md`](/.tinytau/guide/check.md) (skipping `sync.py check` if no initial `Sync` has been run yet).
- Summarize the completed setup (plus any deferred manual items) and show the ready-to-use `/goal` command from [`README.md`](/README.md) to launch the worker.
