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

**Section heading.** Pandoc input in `notes.json`:

```json
{"t":"Header","c":[1,["sec-addition",[],[]],[{"t":"Str","c":"Addition"}]]}
```

Verso output:

```lean
# Addition
%%%
tag := "notes.json#sec-addition"
%%%
```

**Image.** Pandoc input in the same chapter:

```json
{"t":"Image","c":[
  ["",[],[["width","60%"],["fig-alt","Two black points connected by a horizontal line."],["alt","Two black points connected by a horizontal line."]]],
  [],
  ["assets/points.svg",""]
]}
```

Verso output:

```markdown
![Two black points connected by a horizontal line.](/assets/points.svg)
```

The bracketed text comes from `alt`. The image has no ID. The output leaves its width to the site.

**Reference to the figure.** A separate Pandoc node in that chapter supplies the displayed words and the destination:

```json
{"t":"Link","c":[
  ["",["quarto-xref"],[]],
  [{"t":"Str","c":"Figure"},{"t":"Str","c":"\u00a0"},{"t":"Str","c":"1"}],
  ["#fig-points",""]
]}
```

Verso output:

```lean
{ref "notes.json#fig-points" (domain := pandocAnchor)}[Figure 1]
```

The published link body supplies both `Figure` and `1`, including the nonbreaking space between them. The release contains no target named `fig-points`, so Verso reports an unresolved reference when building the book.

**Reference to a lemma from another chapter.** Pandoc input in `reading.json`:

```json
{"t":"Link","c":[
  ["",[],[]],
  [{"t":"Str","c":"the"},{"t":"Space"},{"t":"Str","c":"right"},{"t":"Space"},{"t":"Str","c":"identity"},{"t":"Space"},{"t":"Str","c":"lemma"}],
  ["notes.qmd#lem-zero",""]
]}
```

Verso output:

```lean
{bpref "lem-zero"}[the right identity lemma]
```

The statement label supplies the Blueprint key. The words in the brackets come directly from the link body.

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
