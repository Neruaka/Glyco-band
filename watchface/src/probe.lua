-- probe.lua: pure formatting helpers for the spike debug screen (no LVGL, no I/O).

local P = {}

P.PREVIEW_CHARS = 20

-- One probe line: "<n> ok <first 20 chars>" or "<n> -- <error>".
-- Control characters are replaced so the line stays on one row.
function P.line(index, ok, text)
  local t = tostring(text == nil and "" or text)
  t = t:gsub("[%c]", " ")
  if ok then
    return string.format("%d ok %s", index, t:sub(1, P.PREVIEW_CHARS))
  end
  return string.format("%d -- %s", index, t:sub(1, P.PREVIEW_CHARS))
end

-- Short path label so a line fits on the screen: keeps the tail.
function P.short_path(path, max)
  max = max or 22
  if #path <= max then return path end
  return ".." .. path:sub(-(max - 2))
end

-- results: array of { ok = bool, text = string|nil }. Returns first index with data or nil.
function P.first_hit(results)
  for i, r in ipairs(results) do
    if r.ok and r.text and #r.text > 0 then return i end
  end
  return nil
end

-- Summary line for the parsed reading, from a glyco view table.
function P.summary(view, reading)
  if not reading then return "parse: invalid" end
  return string.format("sgv %s %s %s", view.text, view.state, view.age)
end

return P
