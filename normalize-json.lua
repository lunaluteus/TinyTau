-- Reconstitute the figure and table payloads for the JSON interchange format.
local function json_float(kind)
  return function(float)
    return FORMAT == "json" and float.type == kind
  end
end

local function attributes(float)
  return pandoc.Attr(float.identifier, float.classes, float.attributes)
end

local function caption(float)
  return pandoc.Caption(quarto.utils.as_blocks(float.caption_long))
end

quarto._quarto.ast.add_renderer("FloatRefTarget", json_float("Figure"), function(float)
  return pandoc.Figure(quarto.utils.as_blocks(float.content), caption(float), attributes(float))
end)

quarto._quarto.ast.add_renderer("FloatRefTarget", json_float("Table"), function(float)
  local blocks = quarto.utils.as_blocks(float.content)
  assert(#blocks == 1 and blocks[1].t == "Table", "Expected a single Pandoc table")
  local result = blocks[1]
  result.attr = attributes(float)
  result.caption = caption(float)
  return result
end)

local statement_classes = {
  thm = "theorem",
  def = "definition",
  prp = "proposition",
  lem = "lemma",
  cor = "corollary",
}

local function statement_class(node)
  return statement_classes[node.identifier:match("^([a-z]+)-")]
end

quarto._quarto.ast.add_renderer("Theorem", function(node)
  return FORMAT == "json" and statement_class(node) ~= nil
end, function(node)
  local div = node.div
  if div.t ~= "Div" then
    div = pandoc.Div(quarto.utils.as_blocks(div))
  end
  div.identifier = node.identifier
  div.classes:insert("theorem")
  local cls = statement_class(node)
  if cls ~= "theorem" then
    div.classes:insert(cls)
  end

  local title = quarto.utils.as_inlines(node.name)
  if title and #title > 0 then
    local span = pandoc.Span(title, pandoc.Attr("", {"theorem-name"}))
    div.content:insert(1, pandoc.Para({span}))
  end
  return div
end)

return {}
