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

function Pandoc(doc)
  assert(FORMAT == "djot", "Use this filter with --to=djot")
  local context = pandoc.json.decode(pandoc.utils.stringify(doc.meta["tinytau-context"]))
  doc.meta["tinytau-context"] = nil
  local quote = pandoc.json.encode
  local function tag(element)
    local target = context.targets[element.identifier]
    return target and target.key or ""
  end
  local function attrs(element, omit)
    local values = {}
    if element.identifier ~= "" then values[#values + 1] = {"id", element.identifier} end
    local classes = element.classes:filter(function(class) return class ~= "quarto-xref" end)
    if #classes > 0 then values[#values + 1] = {"class", table.concat(classes, " ")} end
    for name, value in pairs(element.attributes) do
      if name ~= omit then values[#values + 1] = {name, value} end
    end
    table.sort(values, function(a, b) return a[1] < b[1] end)
    return quote(tag(element)) .. " " .. quote(#values > 0 and quote(values) or "[]")
  end
  local function role(name, content)
    return pandoc.RawInline("djot", "{" .. name .. "}[" .. content .. "]")
  end
  local function span(element, content)
    local plain = pandoc.utils.stringify(element.content)
    local leading = plain:match("^([ \t]+)") or ""
    local trailing = plain:match("([ \t]+)$") or ""
    local item = role("span " .. attrs(element), content)
    item.text = leading .. item.text .. trailing
    return item
  end

  local function inline_format(element)
    return role("inlineFormat " .. quote(element.t), inline(element.content))
  end

  local notes = {}
  -- Apply inline conversions before any enclosing block is written to Djot.
  doc.blocks = doc.blocks:walk({
    Note = function(note)
      notes[#notes + 1] = note
      return pandoc.RawInline("djot", ("[^%d]"):format(#notes))
    end,
    Link = function(link)
      link.target = context.assets[link.target] or link.target
      local target = context.links[link.target]
      local shown = inline(link.content)
      local ref
      if not target then
        if link.title == "" and link.identifier == "" and #link.attributes == 0 and #link.classes == 0 then
          return link
        end
        ref = pandoc.RawInline("djot", inline({pandoc.Link(link.content, link.target)}))
      elseif target.kind == "statement" then
        ref = role("bpref " .. quote(target.key), has(link, "quarto-xref") and "" or shown)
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
        return role("span " .. attrs(code), inline({pandoc.Code(code.text)}))
      end
    end,
    Subscript = inline_format,
    Superscript = inline_format,
    Strikeout = inline_format,
    Underline = inline_format,
    SmallCaps = inline_format,
    LineBreak = function() return role("hardBreak", "") end,
    RawInline = function() return role("astInlineComment", "") end,
    Image = function(image)
      local url = context.assets[image.src] or image.src
      local alt = image.attributes.alt or pandoc.utils.stringify(image.caption)
      return role("astImage " .. quote(url) .. " " .. quote(alt) .. " " .. quote(image.title)
        .. " " .. attrs(image, "alt"), "")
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
  blocks = blocks:walk({
    Header = function(heading)
      return pandoc.Para({span(heading, inline({pandoc.Strong(heading_content(heading))}))})
    end,
    Div = function(block)
      local statement = context.statements[block.identifier]
      local proof = block.attributes["data-proves"]
      if statement then
        return directive(statement .. " " .. quote(block.identifier), djot(block.content))
      elseif proof and has(block, "proof") then
        return directive("proof " .. quote(proof), djot(block.content))
      end
      return directive("div " .. attrs(block), djot(block.content))
    end,
    CodeBlock = function(block)
      if attributed(block) then
        return directive("div " .. attrs(block), djot({pandoc.CodeBlock(block.text)}))
      end
    end,
    Figure = function(figure)
      local text = djot(figure.content)
      if #figure.caption.long > 0 then
        text = text .. "\n\n" .. directive("astFigureCaption", djot(figure.caption.long)).text
      end
      return directive("astFigure " .. attrs(figure), text)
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
      if tbl.identifier ~= "" then return directive("div " .. attrs(tbl), body) end
      return pandoc.RawBlock("djot", body)
    end,
    RawBlock = function(block)
      if block.format == "html" then return directive("astComment", "") end
    end,
    HorizontalRule = function() return directive("horizontalRule", "") end,
  })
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
