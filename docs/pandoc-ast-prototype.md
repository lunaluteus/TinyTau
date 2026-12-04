# TinyTau Pandoc AST prototype

The human project publishes Pandoc JSON. TinyTau generates Verso chapters in manifest order, preserving the author's words, reading order, inline markup, labels, captions and link text. Verso handles automatic numbering and HTML IDs.

## Published bundle

The release tagged `ast-<human-commit-sha>` contains `ast.tar.gz`. Its manifest lists chapters and assets relative to the archive root.

```json
{"version": 1, "documents": ["notes.json", "reading.json"], "assets": ["assets/points.svg"]}
```

## Pandoc → Verso (draft)

The table abbreviates Pandoc constructors. Convert children in source order. Use ordinary Djot writer output for text, paragraphs, lists, emphasis, strong text, quotes, math and code. If conversion or reference resolution fails, surface the error.

| Pandoc input | Verso output |
| --- | --- |
| Document title; Header with ID | Chapter title; heading at its place in the hierarchy, with a section tag (example below). |
| Div or Span with attributes | `:::div "aside" +remark` or `{span +remark}[text]`; carry the supplied ID, classes and named attributes. |
| Labeled definition, lemma, proposition, theorem or corollary Div | Corresponding Blueprint directive with the original label, e.g. `:::lemma_ "lem-zero"`. Keep authored title and body. |
| Proof Div inside or directly after a statement | `:::proof "thm-successor"` for that statement. Remarks and solutions keep their own classes. |
| Image | Ordinary image syntax with the asset path and alt text (example below). Use the description when alt is absent. Image width follows site layout. |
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

### Examples from the locked release

The header `Header(1, id="sec-addition", [Str("Addition")])` becomes:

```lean
# Addition
%%%
tag := "notes.json#sec-addition"
%%%
```

The Image supplies `assets/points.svg` and the same sentence in `alt` and `fig-alt`. It becomes:

```markdown
![Two black points connected by a horizontal line.](/assets/points.svg)
```

The chapter also supplies a Link to `#fig-points` with body `Figure 1`. The converter emits the reference shown above. The published chapter contains no such target, so the build reports the unresolved reference.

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
