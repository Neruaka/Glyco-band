-- Probe v5: raw and raw/256 values of the weather and system data sources, with the value
-- expected from the test broadcast of docs/research/weather-coexistence.md. A field probe
-- only: no glucose decoding. Debug face, not the final design.

local lvgl = require("lvgl")
local probe = require("probe")
local dataman_ok, dataman = pcall(require, "dataman")

local PAGE_MS = 8000
-- Expected values (/256) of the test broadcast (temperature 280 K -> 7, today 284/276 K ->
-- 11/3, tomorrow 288/279 K -> 15/6, humidity 42, UV 4, AQI 123, pressure 1013 hPa, wind 222).
-- A nil expectation prints no "exp=". Edit here if the phone sends other test values.
local FIELDS = {
  { "weatherCurrentTemperature", "Temp", 7 },
  { "weatherCurrentWeather", "Cond", "?" },
  { "weatherCurrentHumidity", "Hum", 42 },
  { "weatherCurrentAirQualityIndex", "AQI", 123 },
  { "weatherCurrentUVIndex", "UV", 4 },
  { "weatherCurrentPressure", "Press", "1013|101300" },
  { "weatherCurrentWindDirection", "WindDir", "?" },
  { "weatherCurrentWindAngle", "WindAng", 222 },
  { "weatherCurrentWindSpeed", "WindSpd", "?" },
  { "weatherCurrentWindLevel", "WindLvl", "?" },
  { "weatherTodayTemperatureMax", "TodMax", 11 },
  { "weatherTodayTemperatureMin", "TodMin", 3 },
  { "weatherTomorrowTemperatureMax", "TomMax", 15 },
  { "weatherTomorrowTemperatureMin", "TomMin", 6 },
  { "weatherTemperatureUnit", "Unit", 0 },
  { "weatherCurrentSunRiseHour", "SunRiseH", "?" },
  { "weatherCurrentSunRiseMinute", "SunRiseM", "?" },
  { "weatherCurrentSunSetHour", "SunSetH", "?" },
  { "weatherCurrentSunSetMinute", "SunSetM", "?" },
  { "weatherCurrentTemperatureFeel", "Feel", "nil" },
  { "weatherCurrentChanceOfRain", "Rain", "nil" },
  -- system sources (steps check)
  { "healthStepCount", "STEPS", nil },
  { "healthSleepDuration", "SLEEP", nil },
  { "systemStatusBattery", "BATT", nil },
}
local PAGE_SPLIT = 14   -- fields 1..14 on page 1, the rest on page 2

local root = lvgl.Object(nil, {
  w = lvgl.HOR_RES(), h = lvgl.VER_RES(),
  bg_color = 0, bg_opa = lvgl.OPA(100), border_width = 0,
})
root:clear_flag(lvgl.FLAG.SCROLLABLE)
local label = lvgl.Label(root, {
  x = 4, y = 8, w = 328, text = "probe5...", text_color = "#F2F5F7",
  text_font = lvgl.Font("MiSans-Regular", 15),
})

local values = {}
if dataman_ok and type(dataman) == "table" then
  for _, f in ipairs(FIELDS) do
    local name = f[1]
    pcall(dataman.subscribe, name, root, function(_, value) values[name] = value end)
  end
end

local page = 1
local function render()
  local ok, lines = pcall(function()
    local l = { "probe5 page " .. page .. "/2  raw /256 exp" }
    local from, to = 1, PAGE_SPLIT
    if page == 2 then from, to = PAGE_SPLIT + 1, #FIELDS end
    for i = from, to do
      local f = FIELDS[i]
      l[#l + 1] = probe.field_line(f[2], values[f[1]], f[3])
    end
    return l
  end)
  if not ok then lines = { "render error: " .. tostring(lines) } end
  label:set { text = table.concat(lines, "\n") }
end

render()
local timer = lvgl.Timer { period = PAGE_MS, cb = function() page = page % 2 + 1; render() end }
pageOnPause = function() timer:pause() end
pageOnResume = function() render(); timer:resume() end
