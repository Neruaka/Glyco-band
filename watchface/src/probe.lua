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

-- Parses the output of `ls -R` (possibly truncated) and returns the full paths of
-- entries whose name is in `names` (a set: { ["glyco.json"] = true }), at most `max`.
-- Directory headers look like "/data/app/x:"; entries follow, one per line.
function P.find_paths(listing, names, max)
  max = max or 8
  local found, dir = {}, ""
  for line in (listing or ""):gmatch("[^\r\n]+") do
    local header = line:match("^(/.-):%s*$")
    if header then
      dir = header
    else
      local name = line:match("^%s*(.-)%s*$")
      if names[name] and #found < max then
        found[#found + 1] = (dir == "/" and "" or dir) .. "/" .. name
      end
    end
  end
  return found
end

-- Appends to `list` the paths not already in it (returns the new list size).
function P.merge_unique(list, extra)
  local seen = {}
  for _, v in ipairs(list) do seen[v] = true end
  for _, v in ipairs(extra) do
    if not seen[v] then list[#list + 1] = v; seen[v] = true end
  end
  return #list
end

-- Paths from `ls -R` output (possibly truncated) whose entry name, or directory header,
-- contains one of `patterns` (plain, case-insensitive). At most `max` results.
function P.find_matches(listing, patterns, max)
  max = max or 6
  local out, dir = {}, ""
  local function hit(s)
    local low = s:lower()
    for _, pat in ipairs(patterns) do
      if low:find(pat:lower(), 1, true) then return true end
    end
    return false
  end
  for line in (listing or ""):gmatch("[^\r\n]+") do
    local header = line:match("^(/.-):%s*$")
    if header then
      dir = header
      if hit(header) and #out < max then out[#out + 1] = header .. "/" end
    else
      local name = line:match("^%s*(.-)%s*$")
      if name ~= "" and hit(name) and #out < max then
        out[#out + 1] = (dir == "/" and "" or dir) .. "/" .. name
      end
    end
  end
  return out
end

-- Splits `text` into at most `max_lines` lines of `width` characters.
function P.wrap(text, width, max_lines)
  local lines = {}
  text = tostring(text)
  local i = 1
  while i <= #text and #lines < max_lines do
    lines[#lines + 1] = text:sub(i, i + width - 1)
    i = i + width
  end
  return lines
end

-- Names of a plain `ls` output on one line, separated by spaces.
function P.join_names(listing)
  local names = {}
  for line in (listing or ""):gmatch("[^\r\n]+") do
    names[#names + 1] = line:match("^%s*(.-)%s*$")
  end
  return table.concat(names, " ")
end

-- Directory (up to the path component that matches) of the first path matching a pattern.
-- "/data/app/WatchDripXiaomi/files/x" with "watchdrip" -> "/data/app/WatchDripXiaomi".
function P.matching_dir(paths, pattern)
  local pat = pattern:lower()
  for _, p in ipairs(paths) do
    local pos = 0
    for comp in p:gmatch("[^/]+") do
      pos = p:find(comp, pos + 1, true) + #comp - 1
      if comp:lower():find(pat, 1, true) then return p:sub(1, pos) end
    end
  end
  return nil
end

-- Squeezes whitespace runs (JSON dumps, ps tables) so more fits on the screen.
function P.squeeze(text)
  return (tostring(text or ""):gsub("%s+", " "))
end

-- "name=value" line; nil values print as "nil". Prefix is stripped from the name.
function P.kv(name, value, prefix)
  if prefix and name:sub(1, #prefix) == prefix then name = name:sub(#prefix + 1) end
  return name .. "=" .. tostring(value)
end

-- Whitelist check for a path that will be put in a shell command: absolute, only
-- letters, digits and _ . - /, no "..". Returns the path or nil.
function P.safe_path(path)
  if type(path) ~= "string" or #path > 120 then return nil end
  if not path:match("^/[%w_%.%-/]+$") then return nil end
  if path:find("..", 1, true) then return nil end
  return path
end

-- Probe v5 line: "<short> <raw> <raw/scale> exp=<expected>" (raw nil -> "nil").
function P.field_line(short, raw, expected, scale)
  scale = scale or 256
  local r, v = "nil", ""
  if type(raw) == "number" and raw == raw and raw ~= math.huge and raw ~= -math.huge then
    r = string.format("%d", math.floor(raw))
    local x = string.format("%.2f", raw / scale):gsub("0+$", ""):gsub("%.$", "")
    v = " " .. x
  end
  local line = short .. " " .. r .. v
  if expected ~= nil then line = line .. " exp=" .. tostring(expected) end
  return line
end

return P
