---
name: TinyTau Initialization (`tinytau doctor`)
description: Run a read-only diagnostic check of configuration, upstream access, and local tooling, guide ordered setup, and verify the Lean build and manifest.
---

## Rules

- **Doctor First, Edit Later**: Complete the read-only Doctor self-check and report it to the user before editing any files or running `lake update`. Never fabricate repository, author, or library names.
- **Stay Within Setup Scope**: Only edit setup files ([`.tinytau/config.yml`](/.tinytau/config.yml), `lakefile.toml` or `lakefile.lean`, `lake-manifest.json`, and template `.lean` files). Do not modify `.tinytau/prompt/`, `.tinytau/guide/`, `.tinytau/schema/`, `.tinytau/scripts/`, `.github/workflows/`, [`AGENTS.md`](/AGENTS.md), `lean-toolchain`, or `[[require]]` dependencies unless the user explicitly asks.
- **Stop After Initialization**: Do not enter [`worker.md`](./worker.md) (`Feat`, `Refactor`, or `Bump`) during initialization, and only run the first [`Sync`](./sync.md) if the user confirms.

## Doctor Self-Check

First read [`README.md`](/README.md), [`.tinytau/config.yml`](/.tinytau/config.yml), [`.tinytau/sync.yml`](/.tinytau/sync.yml), and [`guide/check.md`](/.tinytau/guide/check.md), then inspect the local environment without modifying files:

### Repository & Upstream Access

- **Git & Checkout** *(Required)*: Run `git --version`, `git status`, and `git remote -v` to confirm Git works and inspect the working tree. If `gh.auto-push` is `true` in [`.tinytau/config.yml`](/.tinytau/config.yml), also check whether the current branch tracks a remote branch (`git rev-parse --abbrev-ref --symbolic-full-name @{u}`).
- **TinyTau Config** *(Required for `Sync`)*: Check [`.tinytau/config.yml`](/.tinytau/config.yml) for sample placeholders (`example-org/research-roadmap`, `Your Name`). Once `human-repo` is configured, test upstream read access:

  ```sh
  git ls-remote https://github.com/<human-repo>.git <human-branch>
  ```

- **Upstream `TauCeti` Tags** *(Required when `bump: true`; Optional otherwise)*: If `bump` is `true` in [`.tinytau/config.yml`](/.tinytau/config.yml), check tag access:

  ```sh
  git ls-remote --tags --refs https://github.com/TauCetiProject/TauCeti.git "refs/tags/v*"
  ```

### Local Toolchain

- **Lean 4 & Lake** *(Required for `Fix`, `Bump`, `Refactor`, and `Feat`)*: Check `lean-toolchain`, `lakefile.toml` (or `lakefile.lean`), and `lake --version`. Note whether the project still uses the template library name `ExampleLibrary`.
- **Lake Manifest** *(Required for GitHub Actions)*: Check whether `lake-manifest.json` exists and is tracked by Git (`git ls-files --error-unmatch lake-manifest.json`). The template omits it by design, so it must be generated and committed before the first push.
- **Search (`rg` / `grep`)** *(Recommended)*: Check `rg --version` or `grep --version` for fast searching across `roadmap/`, Mathlib, and Tau Ceti sources.
- **`lean-lsp-mcp`** *(Optional)*: Check whether `lean-lsp-mcp` is available for interactive Lean diagnostics and goal inspection.
- **GitHub CLI (`gh`)** *(Optional)*: Check `gh --version` and `gh auth status`. Inform the user that `gh` enables the `gh.*` features in [`.tinytau/config.yml`](/.tinytau/config.yml) (`gh.fix-ci`, `gh.auto-push`, and `gh.push-min-interval`).
- **Local Roadmap Tools (`yq` / `quarto`)** *(Optional)*: Check `yq --version` and `quarto --version`. CI handles them automatically; locally they are only needed to run [`.tinytau/scripts/compare-human.sh`](/.tinytau/scripts/compare-human.sh) or preview `roadmap/`.

## Report Format

Present the doctor results to the user in a concise summary table with columns:

| Item | Status | Necessity | Purpose |
| :--- | :--- | :--- | :--- |

Include a short note flagging any placeholder configuration, missing `lake-manifest.json`, or missing tools, and clearly distinguish required tools from optional ones.

## Guided Setup (In Order)

After reporting the doctor summary, ask the user for any missing choices and work through these steps in order:

1. **Install or Fix Missing Tools**: Give concise OS-specific setup instructions for missing required tools and any optional tools the user wants to enable. Offer to re-run the affected check.
2. **Configure `.tinytau/config.yml`**: Replace `human-repo` (`OWNER/REPO`), `human-branch`, `human-directory`, and `copyright-name` in [`.tinytau/config.yml`](/.tinytau/config.yml), and update matching `Your Name` headers in existing `.lean` files. Confirm optional `sync-min-interval`, `bump`, `gh.*`, and `quarto-profile` (pass only a profile name such as `website`, not a CLI flag like `--website`), then verify `git ls-remote` succeeds. Note that a private `human-repo` also requires CI read credentials for [`.tinytau/scripts/compare-human.sh`](/.tinytau/scripts/compare-human.sh).
3. **Rename the Lean Library (Optional)**: Ask for the desired UpperCamelCase library name `<ProjectName>`, or confirm keeping `ExampleLibrary`. When renaming:
   - Update `name`, `defaultTargets`, and `[[lean_lib]] name` in `lakefile.toml` (or `lakefile.lean`) without altering `[[require]]` or `lean-toolchain`.
   - Rename `ExampleLibrary.lean` and `ExampleLibrary/` to `<ProjectName>.lean` and `<ProjectName>/`, updating all `import` paths and copyright headers so no `ExampleLibrary` files remain.
4. **Generate `lake-manifest.json` & Verify Build**: Run `lake update` whenever `lake-manifest.json` is missing or the library was renamed—even when keeping `ExampleLibrary`—then verify the build per [`guide/check.md`](/.tinytau/guide/check.md) (`lake build --wfail`). If `yq` v4 is installed locally, also run `bash .tinytau/scripts/compare-human.sh`.
5. **Commit Setup & Enable GitHub Pages**: Verify `git status` shows `lake-manifest.json` and only the intended setup files (no unintended edits under `.tinytau/` or `.github/`), commit the setup locally (do not push without user confirmation), and remind the user to set **Settings → Pages → Build and deployment → Source: GitHub Actions**.
6. **Offer to Run the First `Sync`**: Once setup is committed, offer to run the first [`Sync`](./sync.md) to initialize `roadmap/`, and stop unless the user asks to continue.
