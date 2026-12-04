# From Quarto to a Verso Blueprint

TinyTau turns published chapters into a Lean Blueprint. The author’s text and its order come first. Each example shows the author’s Quarto source, the published chapter as printed by `pandoc -f json -t native`, and the generated Verso source.

## A definition

The author writes a labeled block.

```markdown
::: {#def-zero}
Zero is the smallest natural number.
:::
```

**Pandoc native**

```haskell
Div
    ( "def-zero" , [ "theorem" , "definition" ] , [] )
    [ Para
        [ Span
            ( "" , [ "theorem-title" ] , [] )
            [ Strong [ Str "Definition" , Space , Str "1" ] ]
        , Space
        , Str "Zero"
        , Space
        , Str "is"
        , Space
        , Str "the"
        , Space
        , Str "smallest"
        , Space
        , Str "natural"
        , Space
        , Str "number."
        ]
    ]
```

**Verso**

```lean
:::definition "def-zero"
Zero is the smallest natural number.
:::
```

## Headings and links

**Section heading**

Quarto:

```markdown
# Addition {#sec-addition}
```

**Pandoc native**

```haskell
Header 1 ( "sec-addition" , [] , [] ) [ Str "Addition" ]
```

Verso:

```lean
# Addition
%%%
tag := "notes.json#sec-addition"
%%%
```

**Link to a lemma in another chapter**

Quarto: `[the right identity lemma](notes.qmd#lem-zero)`

**Pandoc native**

```haskell
Link
        ( "" , [] , [] )
        [ Str "the"
        , Space
        , Str "right"
        , Space
        , Str "identity"
        , Space
        , Str "lemma"
        ]
        ( "notes.qmd#lem-zero" , "" )
```

Verso: `{bpref "lem-zero"}[the right identity lemma]`

## An image and its references

**Image**

Quarto:

```markdown
![Two points](assets/points.svg){#fig-points width=60% fig-alt="Two black points connected by a horizontal line."}
```

**Pandoc native**

```haskell
Plain
    [ Image
        ( ""
        , []
        , [ ( "width" , "60%" )
          , ( "fig-alt"
            , "Two black points connected by a horizontal line."
            )
          , ( "alt" , "Two black points connected by a horizontal line." )
          ]
        )
        []
        ( "assets/points.svg" , "" )
    ]
```

Verso:

```markdown
![Two black points connected by a horizontal line.](/assets/points.svg)
```

“Two points” is the author's caption. The locked export omits that caption and the figure ID. It retains the alternative text and width; the converter emits the alternative text and drops the width.

**Figure and table references**

Quarto:

```markdown
See @fig-points and @tbl-points.
```

**Pandoc native**

```haskell
Para
    [ Str "See"
    , Space
    , Link
        ( "" , [ "quarto-xref" ] , [] )
        [ Str "Figure" , Str "\160" , Str "1" ]
        ( "#fig-points" , "" )
    , Space
    , Str "and"
    , Space
    , Link
        ( "" , [ "quarto-xref" ] , [] )
        [ Str "Table" , Str "\160" , Str "1" ]
        ( "#tbl-points" , "" )
    , Str "."
    ]
```

Verso:

```lean
See {ref "notes.json#fig-points" (domain := pandocAnchor)}[Figure 1] and {ref "notes.json#tbl-points" (domain := pandocAnchor)}[Table 1].
```

Quarto supplies the words “Figure 1” and “Table 1”. The published chapter omits both target IDs, so Verso reports unresolved references.

## Pandoc → Verso (draft)

Convert children in source order. Use ordinary Djot writer output for text, paragraphs, lists, emphasis, strong text, quotes, math and code. If conversion or reference resolution fails, surface the error.

| Pandoc input | Verso output |
| --- | --- |
| Document title; Header with ID | Chapter title; heading at its place in the hierarchy, with a section tag. |
| Div or Span with attributes | `:::div "aside" +remark` or `{span +remark}[text]`; carry the supplied ID, classes and named attributes. |
| Labeled definition, lemma, proposition, theorem or corollary Div | Corresponding Blueprint directive with the original label, e.g. `:::lemma_ "lem-zero"`. Keep authored title and body. |
| Proof Div inside or directly after a statement | `:::proof "thm-successor"` for that statement. Remarks and solutions keep their own classes. |
| Image | Ordinary image syntax with the asset path and alt text. Use the description when alt is absent. Image width follows site layout. |
| Figure or Table | Keep its ID, caption and children. Emit table rows and cells in order using `:::table`, with `+header` for a header row. |
| Note | Footnote at the original position, with its paragraphs and links. |
| Cite with publisher-rendered content | Emit its inline content, including links. A bare document reference such as `@fig-points` uses the reference mapping below and its supplied text. |
| Subscript, superscript, strikeout, underline or small caps | `{inlineFormat "Superscript"}[2]` for a superscript; use the corresponding kind for the others. |
| LineBreak or HorizontalRule | `{hardBreak}[]` or a `:::horizontalRule` block. |

### References

Keep the published link body, including formatting. Resolve relative paths from the referring chapter and leading `/` from the bundle root. A fragment alone refers to the current chapter. In the examples, `notes.json` is the chapter's path in the manifest.

| Destination supplied by the document | Verso output |
| --- | --- |
| Whole chapter | `{ref "notes.json#"}[the full chapter]` |
| Section (`sec-` or `sec:`) | `{ref "notes.json#sec-addition"}[the addition section]` |
| Statement (`def`, `lem`, `prp`, `thm`, `cor` followed by `-` or `:`) | `{bpref "lem-zero"}[the right identity lemma]` |
| Other document fragment | `{ref "notes.json#fig-points" (domain := pandocAnchor)}[Figure 1]`. The labeled element registers the same key. |
| External URL or asset | Ordinary link with its supplied text and destination. |

## Published bundle

The release tagged `ast-<human-commit-sha>` contains `ast.tar.gz`. Its manifest lists chapters and assets relative to the archive root.

The example release contains the chapters `notes.json` and `reading.json` and the image `assets/points.svg`.

## Run

From the bundle root, convert a chapter with Pandoc 3.10:

```sh
pandoc --from=json --to=djot --wrap=none --lua-filter=/path/to/TinyTau/.converter/verso.lua reading.json
```

From the TinyTau checkout, sync the published bundle or check the generated chapters against the lock:

```sh
python3 .tinytau/ast/sync.py sync
python3 .tinytau/ast/sync.py check
```

See the [README](../README.md) for build instructions and the [Blueprint source rules](../.tinytau/schema/roadmap.md) for chapter and companion ownership.
