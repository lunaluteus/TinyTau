import VersoBlueprint

open Lean Verso Doc Elab ArgParse
open Verso.Genre Manual

namespace TinyTauBlueprint

abbrev Attributes := Array (String × String)

structure ContainerArgs where
  key : String
  attrs : Attributes

private meta def legacyAttributes {m} [Monad m] [MonadError m] : ArgParse.ValDesc m Attributes where
  description := "encoded attributes"
  signature := .String
  get v := do
    let source ← ArgParse.ValDesc.string.get v
    match Json.parse source >>= fromJson? with
    | .ok attrs => pure attrs
    | .error e => throwError "Invalid Pandoc attributes: {e}"

meta instance {m} [Monad m] [MonadError m] : FromArgs ContainerArgs m where
  fromArgs :=
    (ContainerArgs.mk <$> .positional `key .string <*> .positional `attributes legacyAttributes) <|>
    (make <$> .many (.positional `cssClass .ident) <*> (.positional `key .string <|> pure "")
      <*> .many (.anyNamed `attribute .string))
  where
    make classes key attrs :=
      let names := classes.map fun (c : Ident) => c.getId.toString (escape := false)
      let attrs := attrs.toArray.map fun (k, v) => (k.getId.toString (escape := false), v)
      ⟨key, if names.isEmpty then attrs else attrs.push ("class", String.intercalate " " names)⟩

private def withId (attributes : Attributes) (generatedId : Option String) : Attributes :=
  match generatedId with
  | none => attributes
  | some htmlId => (attributes.filter (·.1 != "id")).push ("id", htmlId)

block_extension Block.pandocContainer (tag key : String) (attributes : Attributes) where
  data := toJson (tag, key, attributes)
  traverse id data _ := do
    let .ok ((_, key, _) : String × String × Attributes) := fromJson? data
      | return none
    unless key.isEmpty do
      let path := (← read).path
      let _ ← externalTag id path key
      modify (·.saveDomainObject `pandocAnchor key id)
    return none
  toHtml :=
    open Verso.Doc.Html in
    some <| fun _ go id data contents => do
      let .ok ((tag, _, attrs) : String × String × Attributes) := fromJson? data
        | return .empty
      let externalId := (← HtmlT.state).externalTags[id]?.map (·.htmlId.toString)
      return .element tag (withId attrs externalId) (.seq (← contents.mapM go))
  toTeX := some <| fun _ go _ _ contents => return .seq (← contents.mapM go)

inline_extension Inline.pandocSpan (key : String) (attributes : Attributes) where
  data := toJson (key, attributes)
  traverse id data _ := do
    let .ok ((key, _) : String × Attributes) := fromJson? data
      | return none
    unless key.isEmpty do
      let path := (← read).path
      let _ ← externalTag id path key
      modify (·.saveDomainObject `pandocAnchor key id)
    return none
  toHtml :=
    open Verso.Doc.Html in
    some <| fun go id data contents => do
      let .ok ((_, attrs) : String × Attributes) := fromJson? data
        | return .empty
      let externalId := (← HtmlT.state).externalTags[id]?.map (·.htmlId.toString)
      return .element "span" (withId attrs externalId) (.seq (← contents.mapM go))
  toTeX := some <| fun go _ _ contents => return .seq (← contents.mapM go)

private def inlineFormatHtml (kind : String) : Option (String × Attributes) :=
  match kind with
  | "Subscript" => some ("sub", #[])
  | "Superscript" => some ("sup", #[])
  | "Strikeout" => some ("del", #[])
  | "Underline" => some ("u", #[])
  | "SmallCaps" => some ("span", #[("style", "font-variant: small-caps")])
  | _ => none

inline_extension Inline.pandocInlineFormat (kind : String) where
  data := toJson kind
  traverse _ _ _ := pure none
  toHtml := some <| fun go _ data contents => do
    let body := .seq (← contents.mapM go)
    let .ok (kind : String) := fromJson? data | return body
    let some (tag, attrs) := inlineFormatHtml kind | return body
    return .element tag attrs body
  toTeX := some <| fun go _ _ contents => return .seq (← contents.mapM go)

structure InlineFormatArgs where
  kind : String

meta instance {m} [Monad m] [MonadError m] : FromArgs InlineFormatArgs m where
  fromArgs := InlineFormatArgs.mk <$> .positional `kind .string

@[role]
meta def inlineFormat : RoleExpanderOf InlineFormatArgs
  | cfg, contents => do
    unless (inlineFormatHtml cfg.kind).isSome do
      throwError "Unknown Pandoc inline format {cfg.kind}"
    let inlines ← contents.mapM elabInline
    ``(Verso.Doc.Inline.other (Inline.pandocInlineFormat $(quote cfg.kind)) #[$inlines,*])

inline_extension Inline.pandocHardBreak where
  traverse _ _ _ := pure none
  toHtml := some <| fun _ _ _ _ => pure (.element "br" #[] .empty)
  toTeX := none

@[role]
meta def hardBreak : RoleExpanderOf Unit
  | (), contents => do
    unless contents.isEmpty do
      throwError "hardBreak expects an empty body"
    ``(Verso.Doc.Inline.other Inline.pandocHardBreak #[])

structure SectionNumberArgs where
  key : String

meta instance {m} [Monad m] [MonadError m] : FromArgs SectionNumberArgs m where
  fromArgs := SectionNumberArgs.mk <$> .positional `key .string

inline_extension Inline.pandocSectionNumber (key : String) where
  data := toJson key
  traverse _ data _ := do
    let .ok (key : String) := fromJson? data | return none
    let some target := (← get).getDomainObject? sectionDomain key | return none
    let .ok (number : String) := target.data.getObjValAs? String "sectionNum" | return none
    if number.isEmpty then
      return none
    return some (.text (number.dropEnd 1).toString)
  toHtml := some <| fun go _ _ contents => return .seq (← contents.mapM go)
  toTeX := some <| fun go _ _ contents => return .seq (← contents.mapM go)

@[role]
meta def astSectionNumber : RoleExpanderOf SectionNumberArgs
  | cfg, contents => do
    let inlines ← contents.mapM elabInline
    ``(Verso.Doc.Inline.other (Inline.pandocSectionNumber $(quote cfg.key)) #[$inlines,*])

structure FootnoteArgs where
  label : String

meta instance {m} [Monad m] [MonadError m] : FromArgs FootnoteArgs m where
  fromArgs := FootnoteArgs.mk <$> .positional `label .string

@[role]
meta def astFootnote : RoleExpanderOf FootnoteArgs
  | cfg, contents => do
    let inlines ← contents.mapM elabInline
    ``(Verso.Doc.Inline.footnote $(quote cfg.label) #[$inlines,*])

inline_extension Inline.pandocFootnoteParagraph where
  traverse _ _ _ := pure none
  toHtml := some <| fun go _ _ contents => do
    return .element "p" #[] (.seq (← contents.mapM go))
  toTeX := some <| fun go _ _ contents => do
    return .seq ((← contents.mapM go).push (.raw "\n\n"))

@[role]
meta def astFootnoteParagraph : RoleExpanderOf Unit
  | (), contents => do
    let inlines ← contents.mapM elabInline
    ``(Verso.Doc.Inline.other Inline.pandocFootnoteParagraph #[$inlines,*])

inline_extension Inline.pandocImage (src alt title key : String) (attributes : Attributes) where
  data := toJson (src, alt, title, key, attributes)
  traverse id data _ := do
    let .ok ((_, _, _, key, _) : String × String × String × String × Attributes) := fromJson? data
      | return none
    unless key.isEmpty do
      let path := (← read).path
      let _ ← externalTag id path key
      modify (·.saveDomainObject `pandocAnchor key id)
    return none
  toHtml :=
    open Verso.Doc.Html in
    some <| fun _ id data _ => do
      let .ok ((src, alt, title, _, attrs) : String × String × String × String × Attributes) := fromJson? data
        | return .empty
      let externalId := (← HtmlT.state).externalTags[id]?.map (·.htmlId.toString)
      let attrs := (withId attrs externalId).filter (fun pair => pair.1 != "src" && pair.1 != "alt" && pair.1 != "title")
      return .element "img" (attrs ++ #[("src", src), ("alt", alt), ("title", title)]) .empty
  toTeX := none

block_extension Block.pandocHorizontalRule where
  traverse _ _ _ := pure none
  toHtml := some <| fun _ _ _ _ _ => pure (.element "hr" #[] .empty)
  toTeX := none

@[directive]
meta def horizontalRule : DirectiveExpanderOf Unit
  | (), contents => do
    unless contents.isEmpty do
      throwError "horizontalRule expects an empty body"
    ``(Verso.Doc.Block.other Block.pandocHorizontalRule #[])

@[directive]
meta def astComment : DirectiveExpanderOf Unit
  | (), contents => do
    unless contents.isEmpty do
      throwError "astComment expects an empty body"
    ``(Verso.Doc.Block.concat #[])

@[role]
meta def astInlineComment : RoleExpanderOf Unit
  | (), contents => do
    unless contents.isEmpty do
      throwError "astInlineComment expects an empty body"
    ``(Verso.Doc.Inline.concat #[])

@[directive]
meta def blockquote : DirectiveExpanderOf Unit
  | (), contents => do
    let blocks ← contents.mapM elabBlock
    ``(Verso.Doc.Block.blockquote #[$blocks,*])

structure DefinitionListPartArgs where
  tag : String

meta instance {m} [Monad m] [MonadError m] : FromArgs DefinitionListPartArgs m where
  fromArgs := DefinitionListPartArgs.mk <$> .positional `tag .string

block_extension Block.pandocDefinitionListPart (tag : String) where
  data := toJson tag
  traverse _ _ _ := pure none
  toHtml := some <| fun _ go _ data contents => do
    let .ok (tag : String) := fromJson? data | return .empty
    return .element tag #[] (.seq (← contents.mapM go))
  toTeX := some <| fun _ go _ _ contents => return .seq (← contents.mapM go)

@[directive]
meta def astDefinitionListPart : DirectiveExpanderOf DefinitionListPartArgs
  | cfg, contents => do
    unless #["dl", "dt", "dd"].contains cfg.tag do
      throwError "Invalid definition list element {cfg.tag}"
    let blocks ← contents.mapM elabBlock
    ``(Verso.Doc.Block.other (Block.pandocDefinitionListPart $(quote cfg.tag)) #[$blocks,*])

structure OrderedListStyleArgs where
  htmlType : String
  parentheses : String

meta instance {m} [Monad m] [MonadError m] : FromArgs OrderedListStyleArgs m where
  fromArgs := OrderedListStyleArgs.mk <$> .positional `htmlType .string <*>
    .namedD `parentheses .string ""

block_extension Block.pandocOrderedListStyle (htmlType : String) (parentheses : String) where
  data := toJson (htmlType, parentheses)
  traverse _ _ _ := pure none
  toHtml := some <| fun _ go _ data contents => do
    let rendered ← contents.mapM go
    let .ok ((htmlType, parentheses) : String × String) := fromJson? data | return .seq rendered
    return .seq <| rendered.map fun
      | .element "ol" attrs items =>
        let attrs := attrs.push ("type", htmlType)
        let attrs := if parentheses.isEmpty then attrs else
          let counter := match htmlType with
            | "a" => "lower-alpha"
            | "A" => "upper-alpha"
            | "i" => "lower-roman"
            | "I" => "upper-roman"
            | _ => "decimal"
          attrs.push ("data-pandoc-list-parentheses", parentheses) |>.push ("style", s!"--pandoc-list-counter: {counter}")
        .element "ol" attrs items
      | other => other
  toTeX := some <| fun _ go _ _ contents => return .seq (← contents.mapM go)
  extraCss := [r#"
ol[data-pandoc-list-parentheses="one"] > li::marker {
  content: counter(list-item, var(--pandoc-list-counter)) ") ";
}
ol[data-pandoc-list-parentheses="two"] > li::marker {
  content: "(" counter(list-item, var(--pandoc-list-counter)) ") ";
}
"#]

@[directive]
meta def astOrderedListStyle : DirectiveExpanderOf OrderedListStyleArgs
  | cfg, contents => do
    unless #["1", "a", "A", "i", "I"].contains cfg.htmlType do
      throwError "Invalid ordered list type {cfg.htmlType}"
    unless #["", "one", "two"].contains cfg.parentheses do
      throwError "Invalid ordered list parentheses {cfg.parentheses}"
    let blocks ← contents.mapM elabBlock
    ``(Verso.Doc.Block.other
      (Block.pandocOrderedListStyle $(quote cfg.htmlType) $(quote cfg.parentheses)) #[$blocks,*])

structure TableFormatArgs where
  columns : String
  widths : String
  tableWidth : Option Nat
  rowAlignments : String

meta instance {m} [Monad m] [MonadError m] : FromArgs TableFormatArgs m where
  fromArgs := TableFormatArgs.mk <$> .positional `columns .string <*>
    .namedD `widths .string "" <*> .named `tableWidth .nat true <*>
    .namedD `rowAlignments .string ""

private partial def alignTableCells (columns : Array Char) : Html → StateM Nat Html
  | .seq children => .seq <$> children.mapM (alignTableCells columns)
  | .element tag attrs children => do
    if tag == "th" || tag == "td" then
      let column ← get
      modify (· + 1)
      let alignment := match columns[column]?.getD '-' with
        | 'l' => "left"
        | 'r' => "right"
        | 'c' => "center"
        | _ => ""
      let attrs := if alignment.isEmpty then attrs else attrs.push ("style", "text-align: " ++ alignment)
      return .element tag attrs children
    return .element tag attrs (← alignTableCells columns children)
  | other => pure other

private partial def alignTableRows (alignment : Nat → Array Char) : Html → StateM Nat Html
  | .seq children => .seq <$> children.mapM (alignTableRows alignment)
  | .element "tr" attrs children => do
    let row ← get
    modify (· + 1)
    return .element "tr" attrs ((alignTableCells (alignment row) children).run' 0)
  | .element tag attrs children => .element tag attrs <$> alignTableRows alignment children
  | other => pure other

private partial def formatTableHtml
    (alignment : Nat → Array Char) (widths : Array String) (tableWidth : Option Nat)
    (caption : Array Html) : Html → StateM Bool Html
  | .seq children => .seq <$> children.mapM (formatTableHtml alignment widths tableWidth caption)
  | .element "table" attrs rows => do
    set true
    let mut contents := #[]
    unless caption.isEmpty do
      contents := contents.push (.element "caption" #[] (.seq caption))
    unless widths.isEmpty do
      let cols := widths.map fun width =>
        let attrs := if width.isEmpty then #[] else #[("style", s!"width: {width}%")]
        Html.element "col" attrs .empty
      contents := contents.push (.element "colgroup" #[] (.seq cols))
    let rows := (alignTableRows alignment rows).run' 0
    let attrs := tableWidth.map (fun width => attrs.push ("style", s!"width: {width}%")) |>.getD attrs
    return .element "table" attrs (.seq (contents.push rows))
  | .element tag attrs children => do
    return .element tag attrs (← formatTableHtml alignment widths tableWidth caption children)
  | other => pure other

block_extension Block.pandocTableFormat
    (columns : String) (widths : Array String) (tableWidth : Option Nat) (rowAlignments : Array String) where
  data := toJson (columns, widths, tableWidth, rowAlignments)
  traverse _ _ _ := pure none
  toHtml := some <| fun _ go _ data contents => do
    let rendered ← contents.mapM go
    let .ok ((columns, widths, tableWidth, rowAlignments) : String × Array String × Option Nat × Array String) :=
      fromJson? data | return .seq rendered
    let some table := rendered.back? | return .seq rendered
    let alignment := fun row => (rowAlignments[row]?.getD columns).toList.toArray
    let (formatted, found) := (formatTableHtml alignment widths tableWidth rendered.pop table).run false
    return if found then formatted else .seq rendered
  toTeX := some <| fun _ go _ _ contents => return .seq (← contents.mapM go)

@[directive]
meta def astTableFormat : DirectiveExpanderOf TableFormatArgs
  | cfg, contents => do
    let validAlignment (value : String) := value.toList.all (fun c => ['l', 'r', 'c', '-'].contains c)
    unless validAlignment cfg.columns do
      throwError "Invalid table column alignment {cfg.columns}"
    let rowAlignments := if cfg.rowAlignments.isEmpty then #[] else (cfg.rowAlignments.splitOn ",").toArray
    unless rowAlignments.all (fun row => row.length == cfg.columns.length && validAlignment row) do
      throwError "Invalid table row alignments {cfg.rowAlignments}"
    let widths := if cfg.widths.isEmpty then #[] else (cfg.widths.splitOn ",").toArray
    let validWidth (width : String) :=
      let digits := width.splitOn "."
      width.isEmpty || (digits.length ≤ 2 && digits.all fun s => !s.isEmpty && s.toList.all Char.isDigit)
    unless widths.isEmpty || (widths.size == cfg.columns.length && widths.all validWidth) do
      throwError "Invalid table column widths {cfg.widths}"
    let blocks ← contents.mapM elabBlock
    ``(Verso.Doc.Block.other
        (Block.pandocTableFormat
          $(quote cfg.columns) $(quote widths) $(quote cfg.tableWidth) $(quote rowAlignments)) #[$blocks,*])

private meta def elabPandocContainer (tag : String) : DirectiveExpanderOf ContainerArgs
  | cfg, contents => do
    let blocks ← contents.mapM elabBlock
    ``(Verso.Doc.Block.other (Block.pandocContainer $(quote tag) $(quote cfg.key) $(quote cfg.attrs)) #[$blocks,*])

@[directive]
meta def div : DirectiveExpanderOf ContainerArgs := elabPandocContainer "div"

@[directive]
meta def astFigure : DirectiveExpanderOf ContainerArgs := elabPandocContainer "figure"

@[directive]
meta def astFigureCaption : DirectiveExpanderOf Unit
  | (), contents => do
    let blocks ← contents.mapM elabBlock
    ``(Verso.Doc.Block.other (Block.pandocContainer "figcaption" "" #[]) #[$blocks,*])

@[role]
meta def span : RoleExpanderOf ContainerArgs
  | cfg, contents => do
    let inlines ← contents.mapM elabInline
    ``(Verso.Doc.Inline.other (Inline.pandocSpan $(quote cfg.key) $(quote cfg.attrs)) #[$inlines,*])

structure ImageArgs where
  src : String
  alt : String
  title : String
  container : ContainerArgs

meta instance {m} [Monad m] [MonadError m] : FromArgs ImageArgs m where
  fromArgs := ImageArgs.mk <$>
    .positional `src .string <*> .positional `alt .string <*> .positional `title .string <*> fromArgs

@[role]
meta def astImage : RoleExpanderOf ImageArgs
  | cfg, _ => do
    ``(Verso.Doc.Inline.other
      (Inline.pandocImage $(quote cfg.src) $(quote cfg.alt) $(quote cfg.title) $(quote cfg.container.key) $(quote cfg.container.attrs)) #[])

end TinyTauBlueprint
