# TinyTau

TinyTau incrementally formalizes mathematical writing in Lean 4. It takes a published Pandoc JSON bundle as input and builds a Verso Blueprint with the original exposition, formalization notes, and checked Lean declarations.

## Preview the Blueprint

Open the [most recent successful build](https://github.com/lunaluteus/TinyTau/actions/workflows/ci.yml?query=branch%3Amaster+is%3Asuccess) and download the site artifact named `tinytau-blueprint`. Extract it, run this command from the directory containing `index.html`, and open [the local site](http://127.0.0.1:8000/).

```sh
python3 -m http.server --bind 127.0.0.1 8000
```

Open **Arithmetic** for the definition and lemma, **Addition formalization** for the Lean companion, and **Reading notes** for cross-chapter links and a bibliography.

## Verify and build locally

Use Python 3.11 or newer on Linux or macOS. Install the tools below and make them available on your `PATH`.

- [Pandoc 3.10](https://github.com/jgm/pandoc/releases/tag/3.10), the version used in CI. Check it with `pandoc --version`. If standalone Pandoc is absent, TinyTau uses Quarto's bundled Pandoc. Check that version with `quarto pandoc --version`.
- [GitHub CLI](https://cli.github.com/) with access to the publisher repository. Check with `gh auth status --hostname github.com` and run `gh auth login` if needed.
- [Elan](https://lean-lang.org/install/manual/) for Lean and Lake. Elan reads [the pinned Lean version](lean-toolchain) when you run Lake in the checkout.
- A system C compiler available as `cc`, with the standard C headers. MD4Lean needs it when building from a clean checkout. Check with `cc --version`.

```sh
git clone --branch master https://github.com/lunaluteus/TinyTau.git
cd TinyTau
lake --version
python3 .tinytau/ast/sync.py check
lake exe Blueprint --output _out
python3 -m http.server --bind 127.0.0.1 --directory _out/html-multi 8000
```

After syncing a revision that removes or renames a chapter or asset, build into a fresh output directory and serve its `html-multi` subdirectory. Verso keeps files from previous builds in a reused directory.

Pandoc converts each chapter with the [Verso Lua filter](.converter/verso.lua). The [prototype specification](docs/pandoc-ast-prototype.md) documents the bundle format, upstream configuration, sync command, and conversion rules.

The [roadmap branch](https://github.com/lunaluteus/TinyTau/tree/roadmap) builds the demo bundle from Quarto. To try this with your own documents, follow [initialization](.tinytau/prompt/init.md). The [worker workflow](.tinytau/prompt/worker.md) covers syncing and formalizing.
