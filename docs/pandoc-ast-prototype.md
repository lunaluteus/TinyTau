# Pandoc AST to Verso Blueprint Specification

TinyTau converts a published bundle of Pandoc JSON AST documents into a Lean Verso Blueprint. The converter takes Pandoc AST directly as its input contract—it does not depend on any upstream authoring tool—and preserves the author's text, numbering, and source order.

## Design principles

1. **Minimal Verso surface**: Target native Verso, `VersoManual`, and `VersoBlueprint` syntax. The only custom Verso extensions are one symmetric container pair—`:::div` (block) and `{span}` (inline)—used to preserve `id`, `classes`, and named attributes on blocks and inlines.
2. **Two-layer conversion**:
   - **Layer 1 (General Pandoc AST)**: Convert every standard Pandoc `Block`, `Inline`, `Link`, and `Meta` node into Verso, wrapping attributed nodes with `:::div` / `{span}`.
   - **Layer 2 (Blueprint specialization)**: Promote theorem-like `Div`s and `proof` `Div`s into `VersoBlueprint` directives and map statement references to `{bpref}`.
3. **Transparent content**: Do not strip or rewrite authored/upstream numbering or title spans (such as `theorem-title` or `proof-title`).
4. **Strict references**: Always emit Verso references for document-internal links. If a target anchor is missing from the published AST, let Verso fail the build rather than silently degrading to plain text.

## Document metadata and anchor keys

Each chapter in the bundle has a root-relative path with its `.json` extension removed and a leading `/` (for example, `notes.json` → `/notes`, `ch1/notes.json` → `/ch1/notes`).

- **Chapter title**: Plain-text stringification of `Meta.title`, falling back to the filename stem.
- **Chapter tag**: `"/<doc>#"` (e.g. `"/notes#"`).
- **Anchor prefix**: Each generated chapter sets `set_option tinytau.anchorPrefix "/<doc>#"` so that any `:::div` or `{span}` with an `id` registers `"/<doc>#<id>"` in the `pandocAnchor` domain.

## Container syntax (`:::div` and `{span}`)

An element is *attributed* if its `id` is non-empty, it has at least one class, or it has at least one key-value attribute.

- `id` → positional string argument `"id"`
- each class → flag `+cls` (quoting non-identifier names with guillemets, e.g. `+«csl-entry»`)
- each attribute `(k, v)` → named argument `(k := "v")` (sorted by key)

Example:

```haskell
Div ("rem-reading", ["proof", "remark"], []) [...]
```

```lean
:::div "rem-reading" +proof +remark
...
:::
```

## Layer 1: Standard Pandoc AST → Verso

Convert all children in source order.

### Blocks

| Pandoc `Block` | Verso output |
| --- | --- |
| `Plain`, `Para` | Ordinary paragraph. |
| `BlockQuote` | Native blockquote (`> ...`). |
| `BulletList` | Native unordered list (`- ...`). |
| `OrderedList` | Native ordered list (`1. ...`), preserving the starting number; list style and delimiter use Verso defaults. |
| `DefinitionList` | Native Verso definition list (`: term`). |
| `CodeBlock` | Fenced code block. If attributed, wrap in `:::div`. |
| `RawBlock` | Fenced code block containing the raw text. |
| `Header` (top-level) | Native `#` heading, flattening skipped levels to satisfy Verso's hierarchy rule. Emit `tag := "/<doc>#<id>"` when `id` is non-empty, and `number := false` when class `unnumbered` is present. |
| `Header` (nested inside a block) | Bold paragraph (`*...*`), since Verso disallows nested headings. If attributed, wrap in `{span}`. |
| `Div` | If attributed, `:::div` with its attributes; otherwise unwrap its child blocks. |
| `Figure` | Emit child blocks followed by caption blocks. If attributed, wrap in `:::div`. |
| `Table` | `VersoManual` `:::table` (with `+header` when a header row is present), emitting rows and cells in order, alongside caption blocks. If attributed, wrap in `:::div`. Column alignments and widths are ignored. Spanning cells, multiple bodies, footers, or empty tables raise a conversion error. |
| `LineBlock` | One paragraph per line. |
| `HorizontalRule` | Omitted (Verso has no native `<hr>`). |

### Inlines

| Pandoc `Inline` | Verso output |
| --- | --- |
| `Str`, `Space`, `SoftBreak` | Ordinary text, space, and soft line break. |
| `Emph`, `Strong` | Native emphasis (`_..._`) and bold (`*...*`). |
| `Code` | Native inline code. If attributed, wrap in `{span}`. |
| `RawInline` | Native inline code containing the raw text. |
| `Math` (`InlineMath`, `DisplayMath`) | Native Verso inline/display math. |
| `Quoted` | Ordinary quoted text. |
| `Cite` | Unwrap and convert its rendered inline content (including any inner links). |
| `Image` | Native `![alt](url)`, using `alt` attribute if present, else stringified caption; local asset URLs resolve to `/<asset-path>`. If attributed, wrap in `{span}`. |
| `Note` | Native Verso footnote (`[^n]` with definition at chapter end). Multi-paragraph note content is flattened to inlines. |
| `Span` | If attributed, `{span}` with its attributes; otherwise unwrap its child inlines. |
| `LineBreak` | Degraded to a soft break / space (Verso has no native `<br>`). |
| `Superscript`, `Subscript`, `Strikeout`, `Underline`, `SmallCaps` | Unwrap child inlines (formatting dropped). |
| `Link` | See [Links and cross-references](#links-and-cross-references) below. If attributed (beyond the destination), wrap in `{span}`. |

### Links and cross-references

Preserve the link's inline content and formatting. Resolve relative paths against the referring chapter and leading `/` against the bundle root; a bare `#fragment` refers to the current chapter. Document paths with extensions `.json`, `.qmd`, `.md`, `.markdown`, `.tex`, `.html`, or `.htm` normalize to the root-relative path without extension (`/<doc>`).

| Destination | Verso output |
| --- | --- |
| Whole chapter (`/<doc>`) | `{ref "/<doc>#"}[text]` |
| Section (`sec-` or `sec:` fragment) | `{ref "/<doc>#<id>"}[text]` |
| Statement (`def`, `lem`, `prp`, `thm`, or `cor` followed by `-` or `:`) | `{bpref "<id>"}[text]` |
| Any other document fragment | `{ref "/<doc>#<id>" (domain := pandocAnchor)}[text]` |
| External URL or bundle asset | Ordinary link `[text](url)` (local asset normalized to `/<asset-path>`). |

All document references are emitted unconditionally (**strict mode**): missing targets fail the Verso build.

## Layer 2: Blueprint specialization

On top of Layer 1, specific `Div`s are promoted to `VersoBlueprint` directives:

### Statements

A `Div` is recognized as a Blueprint statement if:
- its `id` prefix (before `-` or `:`) is `def`, `lem`, `prp`, `thm`, or `cor`, or
- its `classes` contain `definition`, `lemma`, `proposition`, `corollary`, or `theorem` (checking specific subclasses before the general `theorem` class).

| Kind | Verso Blueprint directive |
| --- | --- |
| Definition (`def` / `definition`) | `:::definition "<id>"` |
| Proposition (`prp` / `proposition`) | `:::proposition "<id>"` |
| Lemma (`lem` / `lemma`) | `:::lemma_ "<id>"` |
| Theorem (`thm` / `theorem`) | `:::theorem "<id>"` |
| Corollary (`cor` / `corollary`) | `:::corollary "<id>"` |

- A statement `Div` with an empty `id` raises a conversion error.
- Child blocks are converted transparently via Layer 1 (keeping any title or numbering spans intact).

### Proofs

A `Div` is recognized as a Blueprint proof if its `classes` contain `proof` and do **not** contain `remark` or `solution` (so e.g. `["proof", "remark"]` remains a Layer 1 `:::div`).

- A proof binds to the most recent statement `Div` in the current chapter and is emitted as `:::proof "<statement-id>"`.
- If a proof `Div` is nested inside a statement `Div`, it is emitted immediately after that statement block.
- A proof with no preceding statement in the chapter raises a conversion error.
- Child blocks are converted transparently via Layer 1.

## Example

**Pandoc native**

```haskell
[ Header 1 ("sec-addition", [], []) [Str "Addition"]
, Div ("lem-zero", ["theorem", "lemma"], [])
    [ Para [ Span ("", ["theorem-title"], [])
               [Strong [Str "Lemma", Space, Str "1", Space, Str "(Right", Space, Str "identity)"]]
           , Space, Str "For", Space, Str "all", Space, Math InlineMath "n", Str "." ]
    , Div ("", ["proof"], [])
        [ Para [ Span ("", ["proof-title"], []) [Emph [Str "Proof"], Str ". "]
               , Str "By", Space, Str "definition." ] ]
    ]
, Div ("rem-reading", ["proof", "remark"], [])
    [ Para [ Span ("", ["proof-title"], []) [Emph [Str "Remark", Space, Str "1"], Str ". "]
           , Str "See", Space, Link ("", [], []) [Str "Lemma 1"] ("#lem-zero", "")
           , Space, Str "and", Space, Link ("", [], []) [Str "Section 1"] ("#sec-addition", "")
           , Str "." ] ]
]
```

**Verso** (for `notes.json`)

```lean
# Addition
%%%
tag := "/notes#sec-addition"
%%%

:::lemma_ "lem-zero"
{span +«theorem-title»}[*Lemma 1 (Right identity)*] For all $`n`.
:::

:::proof "lem-zero"
{span +«proof-title»}[_Proof_. ]By definition.
:::

:::div "rem-reading" +proof +remark
{span +«proof-title»}[_Remark 1_. ]See {bpref "lem-zero"}[Lemma 1] and {ref "/notes#sec-addition"}[Section 1].
:::
```

## Published bundle and commands

The upstream release tagged `ast-<human-commit-sha>` contains `ast.tar.gz`, whose `manifest.json` lists chapters (`documents`) and static files (`assets`) relative to the archive root.

From the bundle root, convert a chapter with Pandoc 3.10:

```sh
pandoc --from=json --to=djot --wrap=none --lua-filter=/path/to/TinyTau/.converter/verso.lua notes.json
```

From the TinyTau checkout, synchronize or verify against the pinned lock:

```sh
python3 .tinytau/ast/sync.py sync
python3 .tinytau/ast/sync.py check
```
