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

return {}
