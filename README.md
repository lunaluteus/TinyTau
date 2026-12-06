# TinyTau

TinyTau is a lightweight, out-of-the-box continuous Lean 4 formalization workflow for individual researchers to **progressively** formalize their mathematical research with minimal human intervention.

## Philosophy

Inspired by the [Tau Ceti](https://github.com/TauCetiProject/TauCeti) project's roadmap design, TinyTau takes a blueprint-driven approach:

- **Progressive human-first writing.** Author your papers and notes in whatever toolchain you prefer (LaTeX, Quarto, Markdown, …) and publish standard Pandoc JSON AST releases. TinyTau mechanically converts them into [VersoBlueprint](https://github.com/leanprover/verso-blueprint) via [pandoc-verso](https://github.com/sun123zxy/pandoc-verso), while your AI agent formalizes the mathematics in Lean 4 and maintains supplementary `*AI.lean` notes.
- **Stay "tiny".** Instead of heavy orchestration or hand-maintained dependency YAML, we let `VersoBlueprint` (`blueprint_attach` + `verso.blueprint.autoDeps`) infer the dependency graph and formalization status directly from Lean 4, and trust a single strong coding agent to work autonomously.

## Repository Structure

```sh
.tinytau/                      # Config, lockfile, sync script, schemas, guides, and prompts
.github/workflows/ci.yml       # Continuous verification and Blueprint deployment
Blueprint/                     # VersoBlueprint documents
  Topic.lean                   # Human-authored document (read-only for AI)
  TopicAI.lean                 # AI-maintained document
  Area1/
    Subtopic.lean              # Human-authored document (read-only for AI)
    SubtopicAI.lean            # AI-maintained document
  Foundations/
    ExtraAI.lean               # Standalone AI-maintained document
  Assets/                      # Local assets synced from upstream (read-only for AI)
Blueprint.lean                 # Top-level Blueprint index
BlueprintMain.lean             # Blueprint site generator entry point
Library/                       # AI-maintained Lean 4 library
Library.lean                   # Lean 4 library root
AGENTS.md                      # Entry point for your AI agent
lakefile.toml                  # Lean 4 project configuration
lake-manifest.json             # Locked dependency revisions
lean-toolchain                 # Lean 4 version pin
```

## Install

Create your repository from this template, clone it locally, start your coding agent at the root directory, and ask it to guide you through `.tinytau/prompt/init.md` (or follow `AGENTS.md` directly).

To let your agent work autonomously:

```
/goal Loop as a TinyTau worker. Read `.tinytau/prompt/worker.md` again and follow the instructions. Autonomously formalize the entire blueprint until no actionable tasks are available.
```

## Update

To pull updates from the TinyTau template into your repository (starting from a clean working tree):

```sh
git remote add tinytau https://github.com/sun123zxy/TinyTau.git # one-time setup
git pull tinytau master --allow-unrelated-histories --no-commit
```
