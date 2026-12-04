-- This filter emits Verso syntax only where the Djot writer differs.
local function djot(blocks)
  return (pandoc.write(pandoc.Pandoc(blocks), "djot", {wrap_text = "wrap-none"}):gsub("\n+$", ""))
end

local function inline(inlines)
  return djot({pandoc.Plain(inlines)})
end

local function directive(name, body)
  local length = 3
  for existing in ("\n" .. body):gmatch("\n[ \t]*(:+)") do
    length = math.max(length, #existing + 1)
  end
  local fence = string.rep(":", length)
  return pandoc.RawBlock("djot", fence .. name .. "\n" .. body .. "\n" .. fence)
end

local function has(element, class)
  return element.classes:includes(class)
end

local function attributed(element)
  return element.identifier ~= "" or #element.classes > 0 or #element.attributes > 0
end

local alignment = {AlignDefault = "-", AlignLeft = "l", AlignRight = "r", AlignCenter = "c"}

local function table_body(tbl, columns)
  assert(#tbl.bodies == 1 and #tbl.head.rows <= 1 and #tbl.foot.rows == 0
    and #tbl.bodies[1].head == 0 and tbl.bodies[1].row_head_columns == 0,
    "Unsupported table layout")
  local rows, row_alignments = {}, {}
  local function append(source)
    for _, row in ipairs(source) do
      assert(#row.cells == #tbl.colspecs, "Nonrectangular table")
      rows[#rows + 1] = "*"
      local row_alignment = {}
      for i, cell in ipairs(row.cells) do
        assert(cell.row_span == 1 and cell.col_span == 1, "Spanning table cell")
        row_alignment[i] = cell.alignment == "AlignDefault" and columns[i] or alignment[cell.alignment]
        local body = djot(cell.contents)
        if body:find("\n", 1, true) then
          rows[#rows + 1] = "  *\n    " .. body:gsub("\n([^\n])", "\n    %1")
        else
          rows[#rows + 1] = "  * " .. body
        end
      end
      row_alignments[#row_alignments + 1] = table.concat(row_alignment)
    end
  end
  append(tbl.head.rows)
  append(tbl.bodies[1].body)
  assert(#rows > 0, "Empty table")
  return directive(#tbl.head.rows == 1 and "table +header" or "table", table.concat(rows, "\n")).text, row_alignments
end

local statements = {def = "definition", lem = "lemma_", prp = "proposition", thm = "theorem", cor = "corollary"}
local function prefix(label)
  return label:match("^([a-z]+)[:-].+")
end

local function statement_kind(block)
  local kind = statements[prefix(block.identifier)]
  if kind then return kind end
  for _, name in ipairs({"definition", "lemma", "proposition", "corollary", "theorem"}) do
    if has(block, name) then return name == "lemma" and "lemma_" or name end
  end
end

local function is_proof(block)
  return block.t == "Div" and has(block, "proof") and not has(block, "remark") and not has(block, "solution")
end

local function document_tag(path, label)
  if path:match("^[%w_%-]+%.json$") and not path:find("___", 1, true)
      and not path:match("^pandoc%-utf8%-") and label:match("^[%w_%-]*$") then
    return path .. "#" .. label
  end
  local function hex(s) return (s:gsub(".", function(c) return ("%02x"):format(c:byte()) end)) end
  return "pandoc-utf8-" .. hex(path) .. (label == "" and "" or "-" .. hex(label))
end

local function unescape(s)
  return (s:gsub("%%(%x%x)", function(h) return string.char(tonumber(h, 16)) end))
end

function Pandoc(doc)
  assert(FORMAT == "djot", "Use this filter with --to=djot")
  local document = assert(PANDOC_STATE.input_files[1], "expected a chapter JSON file")
  local quote = pandoc.json.encode
  local title = doc.meta.title and pandoc.utils.stringify(doc.meta.title)
      or pandoc.path.split_extension(pandoc.path.filename(document))
  doc.meta["chapter-info"] = pandoc.MetaInlines({pandoc.RawInline("djot", quote({title, document_tag(document, "")}))})
  local function tag(element)
    return element.identifier ~= "" and document_tag(document, element.identifier) or ""
  end
  -- Resolve bundle-relative paths lexically, including references to other chapters.
  local function resolve(path)
    local parts = {}
    local joined = path:sub(1, 1) == "/" and path or pandoc.path.directory(document) .. "/" .. path
    for part in joined:gmatch("[^/]+") do
      if part == ".." then
        assert(#parts > 0, document .. ": path escapes bundle: " .. path)
        table.remove(parts)
      elseif part ~= "." then parts[#parts + 1] = part end
    end
    return table.concat(parts, "/")
  end
  local function local_url(url)
    return not url:match("^[%a][%w.+%-]*:") and url:sub(1, 2) ~= "//"
  end
  local function asset_url(url)
    if not local_url(url) then return url end
    local path, suffix = url:match("^([^?#]*)(.*)$")
    if path == "" then return url end
    return "/" .. resolve(path) .. suffix
  end
  local function reference(url)
    if not local_url(url) or url:find("?", 1, true) then return end
    local path, label = url:match("^([^#]*)#?(.*)$")
    local dest = document
    if path ~= "" then
      dest = resolve(unescape(path))
      if path:sub(-1) == "/" then dest = pandoc.path.join({dest, "index.json"}) end
      local stem, ext = pandoc.path.split_extension(dest)
      if ext == "" or ext == ".html" or ext == ".htm" then
        if not pandoc.path.exists(stem .. ".json") then return end
      elseif not ({[".qmd"]=true, [".md"]=true, [".markdown"]=true, [".tex"]=true, [".json"]=true})[ext] then
        return
      end
      dest = stem .. ".json"
    end
    label = unescape(label)
    local kind = prefix(label)
    if statements[kind] then return {kind = "statement", key = label} end
    return {kind = (label == "" or kind == "sec") and "section" or "anchor", key = document_tag(dest, label)}
  end
  local function ident(name)
    if name:match("^[%a_][%w_]*$") then return name end
    assert(not name:find("»", 1, true), document .. ": cannot quote Verso identifier " .. name)
    return "«" .. name .. "»"
  end
  local function attrs(element, omit)
    local args, named = {}, {}
    for _, class in ipairs(element.classes) do
      if class ~= "quarto-xref" then args[#args + 1] = ident(class) end
    end
    if element.identifier ~= "" then
      args[#args + 1] = quote(tag(element))
      named[#named + 1] = "(id := " .. quote(element.identifier) .. ")"
    end
    for name, value in pairs(element.attributes) do
      assert(not name:lower():match("^on"), document .. ": unsupported event handler attribute")
      if name ~= omit then named[#named + 1] = "(" .. ident(name) .. " := " .. quote(value) .. ")" end
    end
    table.sort(named)
    for _, arg in ipairs(named) do args[#args + 1] = arg end
    return #args > 0 and " " .. table.concat(args, " ") or ""
  end
  local function role(name, content)
    return pandoc.RawInline("djot", "{" .. name .. "}[" .. content .. "]")
  end
  local function span(element, content)
    local plain = pandoc.utils.stringify(element.content)
    local leading = plain:match("^([ \t]+)") or ""
    local trailing = plain:match("([ \t]+)$") or ""
    local item = role("span" .. attrs(element), content)
    item.text = leading .. item.text .. trailing
    return item
  end

  local function inline_format(element)
    return role("inlineFormat " .. quote(element.t), inline(element.content))
  end

  local notes = {}
  -- Pandoc's LaTeX reader places a theorem's \\label in a leading empty Span.
  doc.blocks = doc.blocks:walk({RawBlock = function(block)
    assert(block.format == "html" and block.text:match("^%s*<!%-%-.-%-%->%s*$"), document .. ": unsupported raw block")
  end, Div = function(block)
    local para = block.content[1]
    if not para or (para.t ~= "Para" and para.t ~= "Plain") then return end
    local first = para.content[1]
    if not first then return end
    if block.identifier == "" and first.t == "Span" and #first.content == 0
        and first.attributes.label == first.identifier and statements[prefix(first.identifier)] then
      local kind = statements[prefix(first.identifier)]
      if has(block, kind == "lemma_" and "lemma" or kind) or has(block, "theorem") then
        block.identifier = first.identifier
        para.content:remove(1)
        block.content[1] = para
        return block
      end
    end
    -- Blueprint supplies these headings. Preserve Quarto spans with an authored title.
    if first.t == "Span" then
      local title = pandoc.utils.stringify(first):match("^%s*(.-)%s*$")
      local name, number = title:match("^(%a+) ([%d.]+)$")
      local generated = ({Definition=true, Lemma=true, Theorem=true, Proposition=true, Corollary=true})[name]
      if (statements[prefix(block.identifier)] and has(first, "theorem-title") and generated and number)
          or (is_proof(block) and has(first, "proof-title") and (title == "Proof" or title == "Proof.")) then
        para.content:remove(1)
        if para.content[1] and para.content[1].t == "Space" then para.content:remove(1) end
        if #para.content == 0 then block.content:remove(1) else block.content[1] = para end
        return block
      end
    end
  end})
  -- Apply inline conversions before any enclosing block is written to Djot.
  doc.blocks = doc.blocks:walk({
    Note = function(note)
      notes[#notes + 1] = note
      return pandoc.RawInline("djot", ("[^%d]"):format(#notes))
    end,
    Link = function(link)
      local fragment = link.target:match("^#(.+)")
      if fragment and has(link, "quarto-xref") and (prefix(fragment) == "fig" or prefix(fragment) == "tbl") then
        return link.content
      end
      local target = reference(link.target)
      if not target and local_url(link.target) then
        local file = link.target:match("^([^?#]+)")
        if file and pandoc.path.exists(resolve(unescape(file))) then link.target = asset_url(link.target) end
      end
      local shown = inline(link.content)
      local ref
      if not target then
        if link.title == "" and link.identifier == "" and #link.attributes == 0 and #link.classes == 0 then
          return link
        end
        ref = pandoc.RawInline("djot", inline({pandoc.Link(link.content, link.target)}))
      elseif target.kind == "statement" then
        local auto = has(link, "quarto-xref") or link.attributes["reference-type"] == "ref"
        ref = role("bpref " .. quote(target.key), auto and "" or shown)
      else
        if target.kind == "section" and has(link, "quarto-xref") then
          local prefix, number, suffix = shown:match("^(%D*)(%d[%d.]*)(%D*)$")
          if number then
            shown = prefix .. role("astSectionNumber " .. quote(target.key), number).text .. suffix
          end
        end
        local domain = target.kind == "section" and "" or " (domain := pandocAnchor)"
        ref = role("ref " .. quote(target.key) .. domain, shown)
      end
      if link.title ~= "" then link.attributes.title = link.title end
      if link.identifier ~= "" or #link.attributes > 0 or #link.classes > (has(link, "quarto-xref") and 1 or 0) then
        return span(link, ref.text)
      end
      return ref
    end,
    Span = function(element)
      if attributed(element) then
        return span(element, inline(element.content))
      end
    end,
    Code = function(code)
      if attributed(code) then
        return role("span" .. attrs(code), inline({pandoc.Code(code.text)}))
      end
    end,
    Subscript = inline_format,
    Superscript = inline_format,
    Strikeout = inline_format,
    Underline = inline_format,
    SmallCaps = inline_format,
    LineBreak = function() return role("hardBreak", "") end,
    RawInline = function(raw)
      assert(raw.format == "html" and raw.text:match("^%s*<!%-%-.-%-%->%s*$"), document .. ": unsupported raw inline")
      return role("astInlineComment", "")
    end,
    Image = function(image)
      if local_url(image.src) then
        local file = image.src:match("^([^?#]+)")
        assert(file and pandoc.path.exists(resolve(unescape(file))), document .. ": missing image " .. image.src)
      else
        assert(image.src:match("^https?://") or image.src:match("^//"), document .. ": unsupported image URL " .. image.src)
      end
      local url = asset_url(image.src)
      local alt = image.attributes.alt or pandoc.utils.stringify(image.caption)
      return role("astImage " .. quote(url) .. " " .. quote(alt) .. " " .. quote(image.title)
        .. attrs(image, "alt"), "")
    end,
  })

  local function heading_content(heading)
    local content = heading.content
    local number = heading.attributes.number
    local start, separator = content[1], content[2]
    if number and start and start.t == "Str" and start.text == number and separator
      and (separator.t == "Space" or (separator.t == "Str" and separator.text == ". ")) then
      content:remove(1)
      content:remove(1)
    end
    return content
  end

  local levels, blocks = {}, doc.blocks
  for i, heading in ipairs(blocks) do
    if heading.t == "Header" then
      while #levels > 0 and levels[#levels] >= heading.level do table.remove(levels) end
      levels[#levels + 1] = heading.level
      local parts = {}
      if heading.identifier ~= "" then parts[#parts + 1] = "tag := " .. quote(tag(heading)) end
      if has(heading, "unnumbered") then parts[#parts + 1] = "number := false" end
      local text = djot({pandoc.Header(#levels, heading_content(heading))})
      if #parts > 0 then text = text .. "\n%%%\n" .. table.concat(parts, "\n") .. "\n%%%" end
      blocks[i] = pandoc.RawBlock("djot", text)
    end
  end
  local previous_statement
  local renderer = {traverse = "topdown"}
  local handlers = {
    Header = function(heading)
      return pandoc.Para({span(heading, inline({pandoc.Strong(heading_content(heading))}))})
    end,
    CodeBlock = function(block)
      if attributed(block) then
        return directive("div" .. attrs(block), djot({pandoc.CodeBlock(block.text)}))
      end
    end,
    Figure = function(figure)
      local text = djot(figure.content)
      if #figure.caption.long > 0 then
        text = text .. "\n\n" .. directive("astFigureCaption", djot(figure.caption.long)).text
      end
      return directive("astFigure" .. attrs(figure), text)
    end,
    Table = function(tbl)
      local columns, widths, total = {}, {}, 0
      for i, col in ipairs(tbl.colspecs) do
        columns[i] = alignment[col[1]]
        local fraction = col[2]
        assert(not fraction or (fraction >= 0 and fraction < math.huge), "Invalid column width")
        local width = fraction and fraction * 100
        widths[i] = width and (string.format("%.12f", width):gsub("0+$", ""):gsub("%.$", "")) or ""
        total = total + (width or 0)
      end
      local caption = djot(tbl.caption.long)
      local body, rows = table_body(tbl, columns)
      local codes = table.concat(columns)
      local format = "astTableFormat " .. quote(codes)
      if table.concat(widths) ~= "" then
        format = format .. " (widths := " .. quote(table.concat(widths, ",")) .. ")"
      end
      if total > 0 and total < 100 then
        format = format .. " (tableWidth := " .. math.floor(total + 0.5) .. ")"
      end
      for _, row in ipairs(rows) do
        if row ~= codes then
          format = format .. " (rowAlignments := " .. quote(table.concat(rows, ",")) .. ")"
          break
        end
      end
      body = directive(format, (caption == "" and "" or caption .. "\n\n") .. body).text
      if tbl.identifier ~= "" then return directive("div" .. attrs(tbl), body) end
      return pandoc.RawBlock("djot", body)
    end,
    RawBlock = function(block)
      if block.format == "html" then return directive("astComment", "") end
    end,
    HorizontalRule = function() return directive("horizontalRule", "") end,
  }
  for kind, render in pairs(handlers) do
    renderer[kind] = function(block)
      local children = block:walk(renderer)
      return render(children) or children, false
    end
  end
  renderer.Div = function(block)
    local command = "div" .. attrs(block)
    local statement = statement_kind(block)
    if statement then
      assert(block.identifier ~= "", document .. ": unlabeled " .. statement .. " environment")
      previous_statement = block.identifier
      -- Blueprint elaborates a proof after its statement has been declared.
      local body, proofs = pandoc.Blocks{}, pandoc.Blocks{}
      for _, child in ipairs(block.content) do
        local rendered = pandoc.Blocks{child}:walk(renderer)
        local destination = is_proof(child) and proofs or body
        destination:extend(rendered)
      end
      local result = pandoc.Blocks{directive(statement .. " " .. quote(block.identifier), djot(body))}
      result:extend(proofs)
      return result, false
    end
    if is_proof(block) then
      assert(previous_statement, document .. ": proof has no preceding theorem-like environment")
      command = "proof " .. quote(previous_statement)
    end
    return directive(command, djot(block.content:walk(renderer))), false
  end
  blocks = blocks:walk(renderer)
  if #notes > 0 then
    -- Let one Djot writer number and format all definitions together.
    -- Verso footnotes contain inlines. Keep each paragraph in the note with line breaks.
    local paragraph_break = {role("hardBreak", ""), role("hardBreak", "")}
    for _, note in ipairs(notes) do
      local content = pandoc.utils.blocks_to_inlines(note.content, paragraph_break)
      note.content = pandoc.Blocks({pandoc.Plain(content)})
    end
    local rendered = djot({pandoc.Plain(notes)})
    local definitions = assert(rendered:match("^[^\n]+\n\n(.+)$"), "Missing Djot footnote definitions")
    blocks:insert(pandoc.RawBlock("djot", definitions))
  end
  doc.blocks = blocks
  return doc
end
