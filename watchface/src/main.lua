-- Spike watchface: debug screen that probes candidate paths of the file written
-- by the band app, then shows the reading parsed by glyco.lua.
-- Not the final design: see docs/design/watchface.md for the real face.

local lvgl = require("lvgl")
local glyco = require("glyco")
local probe = require("probe")

-- Settings ------------------------------------------------------------------
local REFRESH_MS = 15000
-- Candidate paths, tried in order. Hypotheses: none is confirmed yet.
local CANDIDATE_PATHS = {
  -- CANDIDATES-BEGIN
  "/data/quickapp/files/com.neruaka.glycoband/files/glyco.json",
  "/data/quickapp/com.neruaka.glycoband/files/glyco.json",
  "/data/quickapp/app/com.neruaka.glycoband/files/glyco.json",
  "/data/quickapp/data/com.neruaka.glycoband/files/glyco.json",
  "/data/files/com.neruaka.glycoband/glyco.json",
  "/data/com.neruaka.glycoband/files/glyco.json",
  "/data/mass/com.neruaka.glycoband/glyco.json",
  "/data/mass/glyco.json",
  "/data/quickapp/mass/com.neruaka.glycoband/glyco.json",
  "/data/quickapp/cache/com.neruaka.glycoband/glyco.json",
  "/data/quickapp/tmp/com.neruaka.glycoband/glyco.json",
  "/data/tmp/com.neruaka.glycoband/glyco.json",
  "/data/quickapp/files/com.neruaka.glycoband/files/glyco_marker.txt",
  "/data/quickapp/app/com.neruaka.glycoband/glyco_marker.txt",
  -- CANDIDATES-END
}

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

refresh()
local timer = lvgl.Timer { period = REFRESH_MS, cb = function() refresh() end }

pageOnPause = function() timer:pause() end
pageOnResume = function()
  refresh()
  timer:resume()
end
