-- Probe v4: shows the raw weather data sources, their decoding (or the rejection reason),
-- the computed age and the UTC time, every 15 s. Debug face, not the final design.

local lvgl = require("lvgl")
local weather = require("weather")
local dataman_ok, dataman = pcall(require, "dataman")

local REFRESH_MS = 15000
-- File left on the band by probe v1: removed once, this exact path only.
local LEFTOVER_TMP = "/data/glyco_probe.tmp"

local root = lvgl.Object(nil, {
  w = lvgl.HOR_RES(), h = lvgl.VER_RES(),
  bg_color = 0, bg_opa = lvgl.OPA(100), border_width = 0,
})
root:clear_flag(lvgl.FLAG.SCROLLABLE)
local label = lvgl.Label(root, {
  x = 4, y = 8, w = 328, text = "probe4...", text_color = "#F2F5F7",
  text_font = lvgl.Font("MiSans-Regular", 15),
})

local rm_line
do
  local ok, res, err = pcall(os.remove, LEFTOVER_TMP)
  if not ok then rm_line = "rm tmp: error"
  elseif res then rm_line = "rm tmp: removed"
  else rm_line = "rm tmp: " .. tostring(err):sub(1, 30) end
end

local raw = {}
if dataman_ok and type(dataman) == "table" then
  for key, name in pairs(weather.SOURCES) do
    pcall(dataman.subscribe, name, root, function(_, value) raw[key] = value end)
  end
end

-- Raw values of the health and battery sources, to check which one feeds which widget.
local extra = { steps = nil, sleep = nil, battery = nil }
local EXTRA_SOURCES = { steps = "healthStepCount", sleep = "healthSleepDuration", battery = "systemStatusBattery" }
if dataman_ok and type(dataman) == "table" then
  for key, name in pairs(EXTRA_SOURCES) do
    pcall(dataman.subscribe, name, root, function(_, value) extra[key] = value end)
  end
end

local function render()
  local ok, lines = pcall(function()
    local now = os.time()
    local l = weather.debug_lines(raw, now)
    for _, key in ipairs({ "steps", "sleep", "battery" }) do
      l[#l + 1] = key .. "=" .. tostring(extra[key]) .. " (" .. EXTRA_SOURCES[key] .. ")"
    end
    l[#l + 1] = rm_line
    l[#l + 1] = "dataman: " .. tostring(dataman_ok)
    return l
  end)
  if not ok then lines = { "render error: " .. tostring(lines) } end
  label:set { text = table.concat(lines, "\n") }
end

render()
local timer = lvgl.Timer { period = REFRESH_MS, cb = render }
pageOnPause = function() timer:pause() end
pageOnResume = function() render(); timer:resume() end
