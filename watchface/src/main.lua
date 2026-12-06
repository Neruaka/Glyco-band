-- Spike watchface: debug screen that probes candidate paths of the file written
-- by the band app, then shows the reading parsed by glyco.lua.
-- Not the final design: see docs/design/watchface.md for the real face.

local lvgl = require("lvgl")
local glyco = require("glyco")
local probe = require("probe")
local dataman_ok, dataman = pcall(require, "dataman")

-- Settings ------------------------------------------------------------------
-- (page flip period: PAGE_MS below)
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

-- Discovery probe v2 (runs once at startup). Needs io.popen or os.execute; set to false to disable.
-- Only the read-only listings below are run, in this order. Output is read through io.popen
-- (bounded to DISCOVERY_MAX_BYTES); os.execute with a temporary file is the fallback
-- (the file is deleted right after reading). Nothing else is executed or written.
local DISCOVERY_ENABLED = true
local DISCOVERY_CMDS = { "ls /", "ls /data", "ls -R /data/app", "ls -R /data/quickapp" }
local DISCOVERY_TMP = "/data/glyco_probe.tmp"
local DISCOVERY_MAX_BYTES = 131072
local DISCOVERY_PATTERNS = { "glyco", "watchdrip" }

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

-- Runs one command. Returns text (or nil) and a short status string.
local function run_cmd(cmd)
  if type(io.popen) == "function" then
    local ok, h = pcall(io.popen, cmd, "r")
    if ok and h then
      local rok, text = pcall(h.read, h, DISCOVERY_MAX_BYTES)
      local cok, a, b, c = pcall(h.close, h)
      if rok then
        return text or "", "popen ok" .. (cok and (" " .. tostring(c)) or "")
      end
      return nil, "popen read err"
    end
    if type(os.execute) ~= "function" then return nil, "popen err " .. tostring(h) end
  end
  if type(os.execute) ~= "function" then return nil, "no popen/execute" end
  local ok, a, b, c = pcall(os.execute, cmd .. " > " .. DISCOVERY_TMP)
  if not ok then return nil, "exec err " .. tostring(a) end
  local rok, text = try_open_limited(DISCOVERY_TMP, DISCOVERY_MAX_BYTES)
  pcall(os.remove, DISCOVERY_TMP)
  if not rok then return nil, "exec " .. tostring(a) .. "/" .. tostring(c) .. " no out" end
  return text, "exec " .. tostring(c)
end

local function run_discovery()
  if not DISCOVERY_ENABLED then
    discovery_lines[1] = "discovery: off"
    return
  end
  for _, cmd in ipairs(DISCOVERY_CMDS) do
    local text, status = run_cmd(cmd)
    discovery_lines[#discovery_lines + 1] =
      probe.short_path(cmd, 20) .. ": " .. (text and (#text .. "b ") or "") .. probe.short_path(status, 20)
    if text and not cmd:find("-R", 1, true) then
      for _, l in ipairs(probe.wrap(probe.join_names(text), 40, 2)) do
        discovery_lines[#discovery_lines + 1] = "  " .. l
      end
    elseif text then
      for _, p in ipairs(probe.find_matches(text, DISCOVERY_PATTERNS, 3)) do
        discovery_lines[#discovery_lines + 1] = probe.short_path(p, 40)
        if p:find("%.json$") then probe.merge_unique(CANDIDATE_PATHS, { p }) end
      end
    end
  end
end

local function page_main()
  local lines = {}
  local has_time, now = pcall(os.time)
  if has_time and type(now) == "number" then
    local okd, hhmm = pcall(os.date, "%H:%M:%S", now)
    lines[#lines + 1] = "time " .. (okd and hhmm or "?") .. " t=" .. tostring(now)
  else
    now = nil
    lines[#lines + 1] = "time: os.time unavailable"
  end
  for i, l in ipairs(probe.wrap("SP " .. tostring(SCRIPT_PATH), 40, 2)) do lines[#lines + 1] = l end
  lines[#lines + 1] = caps_line
  for _, l in ipairs(discovery_lines) do lines[#lines + 1] = l end

  local results = {}
  for i, path in ipairs(CANDIDATE_PATHS) do
    local ok, text = try_open(path)
    results[i] = { ok = ok, text = text }
    if ok then lines[#lines + 1] = probe.line(i, ok, text) end
  end
  -- Compact status of the failed candidates (their index is the position in CANDIDATE_PATHS).
  local failed = {}
  for i, r in ipairs(results) do if not r.ok then failed[#failed + 1] = i end end
  if #failed > 0 then
    lines[#lines + 1] = "no file at #" .. table.concat(failed, ",") .. " ; " .. tostring(results[failed[1]].text)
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
  return lines
end

-- Page 2: system probe v3 (read-only, bounded). Run once at startup.
local SYS_CMDS = { "ls /bin", "uname -a", "ps", "help" }
local MANIFEST_MAX_BYTES = 4096
local sys_lines = {}

local function run_system_probe()
  for _, cmd in ipairs(SYS_CMDS) do
    local text, status = run_cmd(cmd)
    sys_lines[#sys_lines + 1] = cmd .. ": " .. (text and (#text .. "b ") or "") .. probe.short_path(status, 18)
    if text then
      local flat = probe.squeeze(text)
      local rows = (cmd == "uname -a") and 2 or 3
      for _, l in ipairs(probe.wrap(flat, 40, rows)) do sys_lines[#sys_lines + 1] = " " .. l end
    end
  end
  -- Folder of the third-party app found by the discovery listing: ls -l + bounded manifest.json.
  local dir
  for _, cmd in ipairs({ "ls -R /data/app", "ls -R /data/quickapp" }) do
    local text = run_cmd(cmd)
    if text then
      dir = probe.matching_dir(probe.find_matches(text, { "watchdrip" }, 3), "watchdrip")
      if dir then break end
    end
  end
  if not dir then
    sys_lines[#sys_lines + 1] = "watchdrip dir: not found"
    return
  end
  sys_lines[#sys_lines + 1] = probe.short_path(dir, 40)
  local ls, st = run_cmd("ls -l " .. dir)
  for _, l in ipairs(probe.wrap(probe.squeeze(ls or st), 40, 4)) do sys_lines[#sys_lines + 1] = " " .. l end
  local okm, mtext = try_open_limited(dir .. "/manifest.json", MANIFEST_MAX_BYTES)
  if okm then
    sys_lines[#sys_lines + 1] = "manifest.json " .. #mtext .. "b"
    for _, l in ipairs(probe.wrap(probe.squeeze(mtext), 40, 8)) do sys_lines[#sys_lines + 1] = " " .. l end
  else
    sys_lines[#sys_lines + 1] = "manifest.json: not readable"
  end
end

-- Page 3: weather data sources of the 8 Pro list (names to validate on the 9 Pro).
local WEATHER_PREFIX = "weatherCurrent"
local WEATHER_SOURCES = {
  "weatherCurrentTemperature", "weatherCurrentTemperatureFeel", "weatherCurrentHumidity",
  "weatherCurrentWeather", "weatherCurrentAirQualityIndex", "weatherCurrentAirQualityLevel",
  "weatherCurrentUVIndex", "weatherCurrentPressure", "weatherCurrentWindSpeed",
  "weatherCurrentChanceOfRain", "weatherTemperatureUnit", "weatherTodayTemperatureMax",
  "weatherTodayTemperatureMin",
}
local weather_values = {}
local function subscribe_weather()
  if not dataman_ok or type(dataman) ~= "table" then return end
  for _, name in ipairs(WEATHER_SOURCES) do
    pcall(dataman.subscribe, name, root, function(_, value) weather_values[name] = value end)
  end
end
local function page_weather()
  local lines = { "weather data sources (raw)" }
  for _, name in ipairs(WEATHER_SOURCES) do
    lines[#lines + 1] = probe.kv(name, weather_values[name], WEATHER_PREFIX)
  end
  if not dataman_ok then lines[#lines + 1] = "dataman: unavailable" end
  return lines
end

-- Pages alternate every PAGE_MS.
local PAGE_MS = 10000
local page = 1
local function render()
  local ok, lines
  if page == 1 then ok, lines = pcall(page_main)
  elseif page == 2 then ok, lines = true, sys_lines
  else ok, lines = pcall(page_weather) end
  if not ok then lines = { "page error: " .. tostring(lines) } end
  label:set { text = "p" .. page .. "/3\n" .. table.concat(lines, "\n") }
end

pcall(run_discovery)
pcall(run_system_probe)
pcall(subscribe_weather)
render()
local timer = lvgl.Timer { period = PAGE_MS, cb = function()
  page = page % 3 + 1
  render()
end }

pageOnPause = function() timer:pause() end
pageOnResume = function()
  render()
  timer:resume()
end
