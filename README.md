# TinyTau

TinyTau is a lightweight, out-of-the-box continuous Lean 4 formalization workflow for individual researchers to **progressively** formalize their mathematical research with minimal human intervention.

## Philosophy

Inspired by the [Tau Ceti](https://github.com/TauCetiProject/TauCeti) project, TinyTau also takes a blueprint-driven approach. The difference is:

- **We allow you to write and update your blueprint progressively.** Write and revise your papers, lecture notes, and research drafts at your own pace in whatever Pandoc-compatible toolchain you prefer (LaTeX, Quarto, Markdown, …). Let your AI agent continuously sync and maintain a **superset** of your work, progressively formalizing your mathematics in Lean 4 as your writings evolve. Human attention is not a bottleneck of the process.

  If you are formalizing a fixed, static paper rather than a living draft, linking Lean declarations directly to PDF regions via tools like [literature-links](https://github.com/mathlib-initiative/literature-links) is simpler. TinyTau's Pandoc AST–to–VersoBlueprint pipeline is specifically designed for manuscripts that keep evolving alongside the formalization—while letting you author in any Pandoc-compatible format (LaTeX, Quarto, Markdown, Typst, …) without tying your writing workflow to Lean or Verso.

- **We choose to be "tiny".** Instead of building heavy orchestration and multi-agent PR review pipelines, we trust your coding agent's ability to autonomously formalize your blueprint. A Sol-level AI agent should be able to handle this task.

## What we provide

In a nutshell, TinyTau provides:

- **A flexible, human-first blueprint pipeline** bridging informal mathematical writings and formal Lean 4 blueprints.

  You keep writing in your preferred format without learning Verso or annotating Lean code inside your manuscripts. TinyTau mechanically syncs your upstream Pandoc AST releases into [VersoBlueprint](https://github.com/leanprover/verso-blueprint) via [pandoc-verso](https://github.com/sun123zxy/pandoc-verso), while your AI agent maintains a **superset** in `*AI.lean` files—resolving ambiguities, filling in skipped prerequisites, and attaching Lean declarations and dependencies via `blueprint_attach` (with `VersoBlueprint` inferring the proof DAG and formalization status directly from Lean 4).

- **Minimal prompt engineering** for a single powerful AI coding agent to autonomously formalize the blueprint progressively with minimal human intervention.

  Including syncing with updated human-authored writings, writing pure Lean 4 `module` code, self-checking against quality rubrics, and bumping upstreams like Mathlib and Tau Ceti. Our prompts are minimal, so you can easily customize them to your own needs.

## A Glimpse of the File Structure

The following shows a typical TinyTau repository structure. Indeed, this repository is itself a TinyTau template for your own project.

```sh
.tinytau/                      # TinyTau config, lockfile, sync script, schemas, guides, and prompts
.github/workflows/ci.yml       # Continuous verification and VersoBlueprint deployment
Blueprint/                     # Superset of human-authored blueprint files (VersoBlueprint)
  Topic.lean                   # Human-authored document, synced from upstream AST (read-only for AI)
  TopicAI.lean                 # AI-maintained, blueprint_attach bindings & formalization notes for `Topic.lean`
  Area1/
    Subtopic.lean              # Human-authored document (read-only for AI)
    SubtopicAI.lean            # AI-maintained bindings & notes for `Subtopic.lean`
  Foundations/                 # AI may freely create new directories
    ExtraAI.lean               # Standalone AI-maintained supplementary theory
Blueprint.lean                 # Top-level VersoBlueprint index
BlueprintMain.lean             # VersoBlueprint generator entry point (used by `lake exe vbp build`)
Library/                       # AI-maintained pure Lean 4 library
  ForTauCeti/                  # General, upstreamable infrastructure (Mathlib / Tau Ceti style)
  ...                          # Paper-specific Lean 4 modules
Library.lean                   # Lean 4 entrypoint for your library
AGENTS.md                      # Entry point for your AI agent
lakefile.toml                  # Lean 4 config file (dependency versions, build targets, etc.)
lake-manifest.json             # Lean 4 dependency lockfile
lean-toolchain                 # Lean 4 version pinning
```

## Install

### Publish AST releases from your human repository

TinyTau consumes pre-built Pandoc JSON AST releases rather than rendering your manuscript inside the Lean repository. This decouples your writing toolchain (LaTeX, Quarto, Markdown, custom macros, bibliographies, …) from the Lean CI environment, and pins each sync to an immutable commit (`ast-<sha>`) and archive checksum for reproducible checks.

To set up publishing in your human repository:

- Follow the release contract in [`.tinytau/schema/pandoc.md`](.tinytau/schema/pandoc.md).
- Refer to the minimal working GitHub Actions example on the [`human-blueprint`](https://github.com/sun123zxy/TinyTau/tree/human-blueprint) branch ([`.github/workflows/publish-human-ast.yml`](https://github.com/sun123zxy/TinyTau/blob/human-blueprint/.github/workflows/publish-human-ast.yml)).
- **Shortcut:** hand `.tinytau/schema/pandoc.md` and that example workflow to your coding agent in your manuscript repository and ask it to write the CI workflow for your build setup.

### Initialize your TinyTau repository

Create your own repository from this template, then clone it locally. Start your agent at the root directory, and ask it to guide you through `.tinytau/prompt/init.md` (or start manually from `AGENTS.md`).

To let your agent work autonomously, you can use a `/goal` like:

```
/goal Loop as a TinyTau worker. Read `.tinytau/prompt/worker.md` again and follow the instructions. Autonomously formalize the entire blueprint until no actionable tasks are available.
```

For more robustness, a supervisor agent can be used to monitor progress and intervene when necessary (see `.tinytau/prompt/supervisor.md`). For example:

```
/goal Supervise a TinyTau worker agent (use codex GPT 6.2 Sol Ultra) following `.tinytau/prompt/supervisor.md`.
```

## Update

To pull updates from the TinyTau template into your repository (starting from a clean working tree):

```sh
git remote add tinytau https://github.com/sun123zxy/TinyTau.git # one-time setup
git pull tinytau master --allow-unrelated-histories --no-commit
```

Then ask your agent to finish the merge:

- Resolve any merge conflicts while keeping your project's specific settings.
- Remember to remove any re-introduced template placeholder files.
