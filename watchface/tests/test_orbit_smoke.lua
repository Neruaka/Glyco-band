-- Runs orbit.lua against a fake lvgl to check it builds and renders without errors.
package.path = "./src/?.lua;./tests/?.lua;" .. package.path
local T = require("lib")
local eq, test = T.eq, T.test

local LAST
-- Lets the weather settle timer (second Timer, 1 s period) fire twice, as after 2 quiet seconds.
local function settle()
  local n = 0
  for _, wd in ipairs(LAST) do
    if wd.kind == "Timer" then
      n = n + 1
      if n == 2 then wd.props.cb(); wd.props.cb() end
    end
  end
end

local function run(opts)
  local widgets = {}
  local function newobj(kind, props)
    local o = { kind = kind, props = {}, flags = {} }
    for k, v in pairs(props or {}) do o.props[k] = v end
    widgets[#widgets + 1] = o
    local mt = {}
    mt.__index = function(_, name)
      if name == "set" then
        return function(self, p)
          if opts.fail and opts.fail(o, p) then error("set failed") end
          for k, v in pairs(p) do self.props[k] = v end
        end
      end
      if name == "add_flag" then return function(self, f) self.flags[f] = true end end
      if name == "clear_flag" then return function(self, f) self.flags[f] = nil end end
      if name == "pause" or name == "resume" then return function() end end
      if name == "Image" or name == "Object" then
        return function(self, p) return newobj(name, p) end
      end
      return rawget(o, name)
    end
    return setmetatable({}, { __index = function(_, k) return mt.__index(o, k) end, __newindex = function() end,
      __raw = o })
  end
  local lvgl = {
    Object = function(_, p) return newobj("Object", p) end,
    Label = function(_, p) return newobj("Label", p) end,
    Timer = function(p) return newobj("Timer", p) end,
    Font = function(name, size) return { name, size } end,
    HOR_RES = function() return 336 end, VER_RES = function() return 480 end,
    OPA = function(x) return x end,
    FLAG = { SCROLLABLE = 1, EVENT_BUBBLE = 2, HIDDEN = 3 },
    ALIGN = { TOP_MID = 1, TOP_LEFT = 2 }, RADIUS_CIRCLE = 9999,
  }
  if opts.arc then lvgl.Arc = function(_, p) return newobj("Arc", p) end end
  local subs = {}
  package.loaded.lvgl = lvgl
  package.loaded.dataman = { subscribe = function(name, _, cb) subs[name] = cb end }
  package.loaded.glyco, package.loaded.layout = nil, nil
  _G.SCRIPT_PATH = "./assets/"
  _G.GLYCO_TEST_PATHS = opts.path and { opts.path } or nil
  _G.pageOnPause, _G.pageOnResume = nil, nil
  dofile("src/orbit.lua")
  LAST = widgets
  return widgets, subs
end

local function texts(widgets)
  local t = {}
  for _, w in ipairs(widgets) do if w.kind == "Label" then t[#t + 1] = w.props.text end end
  return t
end
local function has(list, x) for _, v in ipairs(list) do if v == x then return true end end return false end

test("builds and shows --- without a data file", function()
  local w = run({ path = "/nonexistent/glyco.json", arc = true })
  eq(has(texts(w), "---"), true)
  eq(type(pageOnPause), "function"); eq(type(pageOnResume), "function")
  pageOnPause(); pageOnResume()
end)

test("shows a fresh reading and data source values", function()
  local path = os.tmpname()
  local f = io.open(path, "w")
  f:write(string.format('{"v":1,"sgv":142,"trend":"Flat","delta":-3,"ts":%d000}', os.time()))
  f:close()
  local w, subs = run({ path = path, arc = true })
  os.remove(path)
  local t = texts(w)
  eq(has(t, "142"), true); eq(has(t, "-3"), true); eq(has(t, "il y a 0 min") or has(t, "à l'instant"), true)
  subs.healthStepCount(nil, 8412 * 256); subs.systemStatusBattery(nil, 22272); subs.healthSleepDuration(nil, 7.2 * 256)
  t = texts(w)
  eq(has(t, "8 412"), true); eq(has(t, "87 %"), true); eq(has(t, "7 h 12"), true)
end)

test("sleep data source in hours, with guards", function()
  local w, subs = run({ path = "/nonexistent/glyco.json", arc = true })
  subs.healthSleepDuration(nil, math.floor(6.9 * 256))
  eq(has(texts(w), "6 h 54"), true, "6.9 h")
  for _, bad in ipairs({ 0, 25 * 256, "x" }) do
    subs.healthSleepDuration(nil, 1766)
    subs.healthSleepDuration(nil, bad)
    eq(has(texts(w), "6 h 54"), false, "cleared by " .. tostring(bad))
  end
  subs.healthSleepDuration(nil, nil)
  eq(has(texts(w), "6 h 54"), false)
end)

test("builds without lvgl.Arc", function()
  local w = run({ path = "/nonexistent/glyco.json", arc = false })
  eq(has(texts(w), "---"), true)
end)
test("weather source decodes and shows a reading", function()
  local W = require("weather")
  local now = os.time()
  local u = W.utc_fields(now - 120)
  local g, t = 142, 4
  local c = W.check_value(g, t, u.hour, u.min, u.day)
  local w, subs = run({ arc = true })
  subs.weatherCurrentAirQualityIndex(nil, g * 256); subs.weatherCurrentUVIndex(nil, t * 256)
  subs.weatherCurrentTemperature(nil, u.hour * 256); subs.weatherCurrentHumidity(nil, u.min * 256)
  subs.weatherTodayTemperatureMax(nil, u.day * 256); subs.weatherTodayTemperatureMin(nil, c * 256)
  settle()
  eq(has(texts(w), "142"), true)
  eq(has(texts(w), "+3"), false, "no delta on the first reading")
  subs.weatherTodayTemperatureMin(nil, ((c + 1) % 41) * 256)   -- bad check: back to no data
  settle()
  eq(has(texts(w), "---"), true)
end)
test("weather source: LOW, HIGH and delta between two readings", function()
  local W = require("weather")
  local now = os.time()
  local function push(subs, g, ago)
    local u = W.utc_fields(now - ago)
    local c = W.check_value(g, 4, u.hour, u.min, u.day)
    subs.weatherCurrentAirQualityIndex(nil, g * 256); subs.weatherCurrentUVIndex(nil, 4 * 256)
    subs.weatherCurrentTemperature(nil, u.hour * 256); subs.weatherCurrentHumidity(nil, u.min * 256)
    subs.weatherTodayTemperatureMax(nil, u.day * 256); subs.weatherTodayTemperatureMin(nil, c * 256)
  settle()
  end
  local w, subs = run({ arc = true })
  push(subs, 100, 300); eq(has(texts(w), "100"), true)
  push(subs, 103, 0); eq(has(texts(w), "103"), true); eq(has(texts(w), "+3"), true)
  push(subs, 40, 0); eq(has(texts(w), "LOW"), true)
  push(subs, 400, 0); eq(has(texts(w), "HIGH"), true)
end)
-- Fake clock and a data file with a reading of "age" seconds at clock time `at`.
local function with_clock(at, fn)
  local real = os.time
  local clock = { now = at }
  os.time = function(t) if t then return real(t) end return clock.now end
  local ok, err = pcall(fn, clock)
  os.time = real
  if not ok then error(err, 0) end
end
local function write_reading(ts_s)
  local path = os.tmpname()
  local f = io.open(path, "w")
  f:write(string.format('{"v":1,"sgv":142,"trend":"Flat","delta":-3,"ts":%d000}', ts_s))
  f:close()
  return path
end
local function find(widgets, pred) for _, w in ipairs(widgets) do if pred(w) then return w end end end

test("a render error never leaves a value on screen for 30+ minutes", function()
  with_clock(1800000000, function(clock)
    local path = write_reading(clock.now - 60)
    local failing = false
    local w = run({ path = path, arc = true, fail = function() return failing end })
    local value = find(w, function(x) return x.kind == "Label" and x.props.text == "142" end)
    eq(value ~= nil, true, "value shown at first")
    local timer = find(w, function(x) return x.kind == "Timer" end)
    failing = true                      -- every set() now raises
    clock.now = clock.now + 31 * 60     -- the reading is 32 minutes old
    timer.props.cb()
    eq(value.props.text ~= "142" or value.flags[3] == true, true, "old value must be gone or hidden")
    failing = false
    timer.props.cb()                    -- rendering works again: the view says very stale
    eq(value.props.text, "---")
    os.remove(path)
  end)
end)

test("a read error shows ---", function()
  with_clock(1800000000, function(clock)
    local path = write_reading(clock.now - 60)
    local w = run({ path = path, arc = true })
    local value = find(w, function(x) return x.kind == "Label" and x.props.text == "142" end)
    local timer = find(w, function(x) return x.kind == "Timer" end)
    os.remove(path)                     -- the file disappears
    clock.now = clock.now + 31 * 60
    timer.props.cb()
    eq(value.props.text, "---")
  end)
end)

test("a ring error hides the ring but keeps the value", function()
  with_clock(1800000000, function(clock)
    local path = write_reading(clock.now - 60)
    local w = run({ path = path, arc = true,
      fail = function(_, p) return p.arc_color ~= nil or p.border_color ~= nil end })
    local value = find(w, function(x) return x.kind == "Label" and x.props.text == "142" end)
    eq(value ~= nil, true)
    local marker = find(w, function(x) return x.kind == "Object" and x.props.w == 22 end)
    eq(marker.flags[3], true)
    os.remove(path)
  end)
end)

test("marker is positioned without an arc backend", function()
  with_clock(1800000000, function(clock)
    local path = write_reading(clock.now - 60)
    local w = run({ path = path, arc = false })
    local marker = find(w, function(x) return x.kind == "Object" and x.props.w == 22 end)
    eq(marker.props.x ~= 0 and marker.props.y ~= 0, true)
    eq(marker.flags[3], nil)
    os.remove(path)
  end)
end)
test("each widget reads its own data source", function()
  local W = require("weather")
  local now = os.time()
  local u = W.utc_fields(now - 120)
  local w, subs = run({ arc = true })
  -- distinct values per source; the weather temperature raw is 3840 (hour 15) in the field report
  local c = W.check_value(142, 4, 15, u.min, u.day)
  subs.weatherCurrentAirQualityIndex(nil, 142 * 256); subs.weatherCurrentUVIndex(nil, 4 * 256)
  subs.weatherCurrentTemperature(nil, 15 * 256); subs.weatherCurrentHumidity(nil, u.min * 256)
  subs.weatherTodayTemperatureMax(nil, u.day * 256); subs.weatherTodayTemperatureMin(nil, c * 256)
  settle()
  subs.healthStepCount(nil, 5231 * 256)
  subs.healthSleepDuration(nil, math.floor(6.6 * 256))
  subs.systemStatusBattery(nil, 71 * 256)
  subs.timeHour(nil, 9); subs.timeMinute(nil, 7)
  local t = texts(w)
  eq(has(t, "5 231"), true, "steps"); eq(has(t, "3 840"), false, "steps never show the temperature raw")
  eq(has(t, "6 h 36"), true, "sleep"); eq(has(t, "71 %"), true, "battery")
  -- a weather field changing must not move the other widgets
  subs.weatherCurrentTemperature(nil, 3 * 256)
  settle()
  t = texts(w)
  eq(has(t, "5 231"), true); eq(has(t, "71 %"), true); eq(has(t, "6 h 36"), true)
  -- and a step update must not alter the weather decoding (still bad check -> ---)
  subs.healthStepCount(nil, 9000 * 256)
  settle()
  eq(has(texts(w), "9 000"), true); eq(has(texts(w), "---"), true)
end)
-- Weather mode helpers (G4, G5): the clock is fake and aligned on a minute.
local function push_weather(subs, g, trend_code, ts_s, check_delta)
  local W = require("weather")
  local u = W.utc_fields(ts_s)
  local c = (W.check_value(g, trend_code, u.hour, u.min, u.day) + (check_delta or 0)) % 41
  subs.weatherCurrentAirQualityIndex(nil, g * 256); subs.weatherCurrentUVIndex(nil, trend_code * 256)
  subs.weatherCurrentTemperature(nil, u.hour * 256); subs.weatherCurrentHumidity(nil, u.min * 256)
  subs.weatherTodayTemperatureMax(nil, u.day * 256); subs.weatherTodayTemperatureMin(nil, c * 256)
  settle()
end
local function is_hidden(w) return w.flags[3] == true end
local function arrow_widget(widgets)
  return find(widgets, function(x) return x.kind == "Image" and tostring(x.props.src):find("arrow_", 1, true) end)
end

test("G4: a weather reading older than 30 min shows --- with no ring and no arrow", function()
  with_clock(1800000000, function(clock)
    local w, subs = run({ arc = true })
    push_weather(subs, 142, 4, clock.now - 120)
    local value = find(w, function(x) return x.kind == "Label" and x.props.text == "142" end)
    eq(value ~= nil, true, "fresh reading shown")
    local marker = find(w, function(x) return x.kind == "Object" and x.props.w == 22 end)
    eq(is_hidden(marker), false)
    -- same fields, 31 minutes later: no new data
    clock.now = clock.now + 31 * 60
    find(w, function(x) return x.kind == "Timer" end).props.cb()
    eq(value.props.text, "---"); eq(is_hidden(marker), true, "marker hidden")
    eq(is_hidden(find(w, function(x) return x.kind == "Arc" end)), true, "arc hidden")
    eq(is_hidden(arrow_widget(w)), true, "arrow hidden")
  end)
end)

test("G4: an invalid check shows --- with no ring and no arrow", function()
  with_clock(1800000000, function(clock)
    local w, subs = run({ arc = true })
    push_weather(subs, 142, 4, clock.now - 120)
    local value = find(w, function(x) return x.kind == "Label" and x.props.text == "142" end)
    push_weather(subs, 142, 4, clock.now - 60, 1)   -- check off by one
    eq(value.props.text, "---")
    eq(is_hidden(find(w, function(x) return x.kind == "Object" and x.props.w == 22 end)), true)
    eq(is_hidden(arrow_widget(w)), true)
    eq(is_hidden(find(w, function(x) return x.kind == "Arc" end)), true)
  end)
end)

test("G5: without new data the value goes stale at 10 min, hidden at 30 min, age follows", function()
  with_clock(1800000000, function(clock)
    local w, subs = run({ arc = true })
    local ts = clock.now - 120                       -- minute aligned reading, age 120 s
    push_weather(subs, 142, 4, ts)
    local value = find(w, function(x) return x.kind == "Label" and x.props.text == "142" end)
    local age = find(w, function(x) return x.kind == "Label" and (x.props.text or ""):find("^il y a") or x.props.text == "à l\'instant" end)
    local strike = find(w, function(x) return x.kind == "Object" and x.props.h == 4 end)
    local timer = find(w, function(x) return x.kind == "Timer" end)
    local seen_stale, seen_hidden = nil, nil
    for step = 1, 100 do
      clock.now = clock.now + 20                     -- one refresh tick
      timer.props.cb()
      local a = clock.now - ts
      if a <= 600 then
        eq(value.props.text, "142", "fresh at " .. a); eq(is_hidden(strike), true, "no strike at " .. a)
      elseif a <= 1800 then
        eq(value.props.text, "142", "stale at " .. a); eq(is_hidden(strike), false, "strike at " .. a)
        seen_stale = seen_stale or a
      else
        eq(value.props.text, "---", "hidden at " .. a); eq(is_hidden(strike), true)
        seen_hidden = seen_hidden or a
      end
      if a == 660 then eq(age.props.text, "il y a 11 min") end
      if a == 1200 then eq(age.props.text, "il y a 20 min") end
    end
    eq(seen_stale, 620, "first stale tick"); eq(seen_hidden, 1820, "first hidden tick")
  end)
end)
-- All arrival orders of the six fields between two real readings: no mixed snapshot is
-- ever decoded, so no mixed value and no wrong delta can appear.
local function permutations(list)
  local out = {}
  local function go(arr, k)
    if k > #arr then out[#out + 1] = { table.unpack(arr) }; return end
    for i = k, #arr do
      arr[k], arr[i] = arr[i], arr[k]
      go(arr, k + 1)
      arr[k], arr[i] = arr[i], arr[k]
    end
  end
  go({ table.unpack(list) }, 1)
  return out
end

test("every arrival order of the 6 fields never decodes a mixed snapshot", function()
  local W = require("weather")
  local KEYS = { "aqi", "uv", "temp", "hum", "max", "min" }
  local function fields(g, t, ts_s)
    local u = W.utc_fields(ts_s)
    return { aqi = g * 256, uv = t * 256, temp = u.hour * 256, hum = u.min * 256, max = u.day * 256,
             min = W.check_value(g, t, u.hour, u.min, u.day) * 256 }
  end
  local base = 1800000000                       -- minute aligned
  local a_ts, b_ts = base - 600, base - 300      -- readings 5 minutes apart
  local A = fields(100, 4, a_ts)
  -- pick a B for which at least one mixed snapshot (old and new fields) passes the check
  local B, mixed_valid
  for g = 90, 130 do
    for tcode = 0, 7 do
      local cand = fields(g, tcode, b_ts)
      local count = 0
      for mask = 1, 62 do
        local mix = {}
        for i, k in ipairs(KEYS) do mix[k] = (mask >> (i - 1)) & 1 == 1 and cand[k] or A[k] end
        local same_a, same_b = true, true
        for _, k in ipairs(KEYS) do
          if mix[k] ~= A[k] then same_a = false end
          if mix[k] ~= cand[k] then same_b = false end
        end
        if not same_a and not same_b and W.fields(mix) then count = count + 1 end
      end
      if count > 0 and not B then B, mixed_valid = cand, count end
    end
  end
  eq(B ~= nil, true, "a test pair with a valid mixed snapshot exists")
  local function same(raw, ref)
    for _, k in ipairs(KEYS) do if raw[k] ~= ref[k] then return false end end
    return true
  end
  local orders = permutations(KEYS)
  eq(#orders, 720)
  local SRC = W.SOURCES
  local real_decode = W.decode
  local bad = 0
  for _, order in ipairs(orders) do
    with_clock(a_ts + 60, function(clock)
      local seen = {}
      W.decode = function(raw, now) seen[#seen + 1] = { table.unpack({}) }; local c = {}
        for k, v in pairs(raw) do c[k] = v end; seen[#seen] = c; return real_decode(raw, now) end
      local w, subs = run({ arc = true })
      for _, k in ipairs(KEYS) do subs[SRC[k]](nil, A[k]) end
      settle()
      local value = find(w, function(x) return x.kind == "Label" and x.props.text == "100" end)
      eq(value ~= nil, true, "A shown")
      local timers = {}
      for _, wd in ipairs(w) do if wd.kind == "Timer" then timers[#timers + 1] = wd end end
      clock.now = b_ts + 60
      for i, k in ipairs(order) do
        subs[SRC[k]](nil, B[k])
        timers[1].props.cb()                  -- the 20 s refresh may fire at any point
        if i < 6 then timers[2].props.cb() end -- one settle tick: still below the settle delay
      end
      settle()
      for _, raw in ipairs(seen) do
        if next(raw) ~= nil and not (same(raw, A) or same(raw, B)) then bad = bad + 1 end
      end
      -- final state: B shown with the delta between the two real readings
      local texts_now = texts(w)
      local gb = B.aqi // 256
      eq(has(texts_now, tostring(gb)), true, "B shown (" .. gb .. ")")
      eq(has(texts_now, gb == 100 and "0" or string.format("%+d", gb - 100)), true, "delta of the two real readings")
      W.decode = real_decode
    end)
  end
  W.decode = real_decode
  eq(bad, 0, "mixed snapshots decoded")
end)

T.finish()
