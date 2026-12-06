-- Spike watchface: debug screen that probes candidate paths of the file written
-- by the band app, then shows the reading parsed by glyco.lua.
-- Not the final design: see docs/design/watchface.md for the real face.

local lvgl = require("lvgl")
local glyco = require("glyco")
local probe = require("probe")

-- Settings ------------------------------------------------------------------
local REFRESH_MS = 15000
-- Candidate paths, tried in order (ranked by research; all hypotheses: the physical
-- folder of the band app files is not documented). Discovered paths are appended.
local CANDIDATE_PATHS = {
  -- CANDIDATES-BEGIN
  "/data/app/com.neruaka.glycoband/files/glyco.json",
  "/data/quickapp/app/com.neruaka.glycoband/files/glyco.json",
  "/data/app/com.neruaka.glycoband/glyco.json",
  "/data/quickapp/data/com.neruaka.glycoband/files/glyco.json",
  "/data/app/com.neruaka.glycoband/mass/glyco.json",
  "/data/app/com.neruaka.glycoband/cache/glyco.json",
  "/data/quickapp/app/com.neruaka.glycoband/cache/glyco.json",
  "/data/mass/com.neruaka.glycoband/glyco.json",
  "/data/app/com.neruaka.glycoband/files/glyco_marker.txt",
  "/data/quickapp/app/com.neruaka.glycoband/files/glyco_marker.txt",
  -- CANDIDATES-END
}

-- Discovery probe (runs once at startup). Needs os.execute; set to false to disable.
-- It only runs a read-only listing and writes its output to DISCOVERY_TMP,
-- which is deleted right after reading. Nothing else is executed or written.
local DISCOVERY_ENABLED = true
local DISCOVERY_CMD = "ls -R /data/app /data/quickapp"
local DISCOVERY_TMP = "/data/glyco_probe.tmp"
local DISCOVERY_MAX_BYTES = 131072
local DISCOVERY_NAMES = { ["glyco.json"] = true, ["glyco_marker.txt"] = true }

-- UI ------------------------------------------------------------------------
local root = lvgl.Object(nil, {
  w = lvgl.HOR_RES(), h = lvgl.VER_RES(),
  bg_color = 0, bg_opa = lvgl.OPA(100), border_width = 0,
})
root:clear_flag(lvgl.FLAG.SCROLLABLE)

local label = lvgl.Label(root, {
  x = 4, y = 8, w = 328,
  text = "probe...",
  text_color = "#F2F5F7",
  text_font = lvgl.Font("MiSans-Regular", 15),
})

-- Reading -------------------------------------------------------------------
local function try_open(path)
  local ok, f, err = pcall(io.open, path, "r")
  if not ok then return false, tostring(f) end
  if not f then return false, tostring(err) end
  local data = f:read("*a")
  f:close()
  return true, data
end

local function try_open_limited(path, max)
  local ok, f = pcall(io.open, path, "r")
  if not ok or not f then return false, nil end
  local data = f:read(max)
  f:close()
  return data ~= nil, data
end

local caps_line = string.format("os.execute:%s popen:%s time:%s",
  tostring(type(os.execute) == "function"), tostring(type(io.popen) == "function"),
  tostring(type(os.time) == "function"))

local discovery_lines = {}
local function run_discovery()
  if not DISCOVERY_ENABLED then
    discovery_lines[1] = "discovery: off"
    return
  end
  if type(os.execute) ~= "function" then
    discovery_lines[1] = "discovery: no os.execute"
    return
  end
  local ok, a, b, c = pcall(os.execute, DISCOVERY_CMD .. " > " .. DISCOVERY_TMP)
  if not ok then
    discovery_lines[1] = "exec err: " .. probe.short_path(tostring(a), 20)
    return
  end
  local rok, text = try_open_limited(DISCOVERY_TMP, DISCOVERY_MAX_BYTES)
  pcall(os.remove, DISCOVERY_TMP)
  if not rok then
    discovery_lines[1] = "exec " .. tostring(a) .. "/" .. tostring(c) .. " no out"
    return
  end
  local found = probe.find_paths(text, DISCOVERY_NAMES, 4)
  discovery_lines[1] = "found " .. #found .. " (" .. #text .. "b)"
  for _, p in ipairs(found) do
    discovery_lines[#discovery_lines + 1] = probe.short_path(p, 38)
    if p:find("%.json$") then probe.merge_unique(CANDIDATE_PATHS, { p }) end
  end
end

local function refresh()
  local lines = {}
  local has_time, now = pcall(os.time)
  if has_time and type(now) == "number" then
    local okd, hhmm = pcall(os.date, "%H:%M:%S", now)
    lines[#lines + 1] = "time " .. (okd and hhmm or "?") .. " t=" .. tostring(now)
  else
    now = nil
    lines[#lines + 1] = "time: os.time unavailable"
  end
  lines[#lines + 1] = "SCRIPT_PATH " .. probe.short_path(tostring(SCRIPT_PATH), 20)
  lines[#lines + 1] = caps_line
  for _, l in ipairs(discovery_lines) do lines[#lines + 1] = l end

  local results = {}
  for i, path in ipairs(CANDIDATE_PATHS) do
    local ok, text = try_open(path)
    results[i] = { ok = ok, text = text }
    lines[#lines + 1] = probe.line(i, ok, text)
  end

  local hit = probe.first_hit(results)
  if hit and now then
    local reading, why = glyco.parse(results[hit].text)
    local view = glyco.view(reading, now)
    lines[#lines + 1] = "file #" .. hit
    lines[#lines + 1] = probe.summary(view, reading)
    if not reading then lines[#lines + 1] = tostring(why) end
    if reading then lines[#lines + 1] = "ts " .. tostring(reading.ts) end
  elseif hit then
    lines[#lines + 1] = "file #" .. hit .. " (no clock)"
  else
    lines[#lines + 1] = "no file found"
  end
  label:set { text = table.concat(lines, "\n") }
end

pcall(run_discovery)
refresh()
local timer = lvgl.Timer { period = REFRESH_MS, cb = function() refresh() end }

pageOnPause = function() timer:pause() end
pageOnResume = function()
  refresh()
  timer:resume()
end
