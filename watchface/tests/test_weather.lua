package.path = "./src/?.lua;./tests/?.lua;" .. package.path
local T = require("lib")
local W = require("weather")
local glyco = require("glyco")
local eq, test = T.eq, T.test

local function utc(y, mo, d, h, mi, s)
  return W.days_from_civil(y, mo, d) * 86400 + h * 3600 + mi * 60 + (s or 0)
end
-- Builds raw data source values for a reading time (UTC) and a glucose/trend.
local function raw_for(g, t, y, mo, d, h, mi)
  local c = W.check_value(g, t, h, mi, d)
  local k = 256
  return { aqi = g * k, uv = t * k, temp = h * k, hum = mi * k, max = d * k, min = c * k }
end
local NOW = utc(2026, 12, 6, 14, 41, 56)

test("calendar helpers", function()
  eq(W.days_from_civil(1970, 1, 1), 0); eq(W.days_from_civil(2026, 12, 6), 20793)
  local y, m, d = W.civil_from_days(20793); eq(y, 2026); eq(m, 12); eq(d, 6)
  eq(W.days_in_month(2024, 2), 29); eq(W.days_in_month(2026, 2), 28); eq(W.days_in_month(2026, 12), 31)
  eq(W.days_in_month(2026, 4), 30)
  local u = W.utc_fields(NOW); eq(u.year, 2026); eq(u.month, 12); eq(u.day, 6); eq(u.hour, 14); eq(u.min, 41); eq(u.sec, 56)
  eq(W.utc_fields(1796568116).hour, 14) -- value seen on the band (14:41:56 UTC)
  for z = -800, 800, 37 do local y2, m2, d2 = W.civil_from_days(z); eq(W.days_from_civil(y2, m2, d2), z) end
end)

test("valid reading", function()
  local r = W.decode(raw_for(123, 4, 2026, 12, 6, 14, 36), NOW)
  eq(r.sgv, 123); eq(r.trend, "Flat"); eq(r.unit, "mgdl"); eq(r.delta, nil)
  eq(r.ts, utc(2026, 12, 6, 14, 36, 0) * 1000)
  -- usable by glyco.view()
  local v = glyco.view(r, NOW)
  eq(v.text, "123"); eq(v.state, "fresh"); eq(v.arrow, "arrow_flat_in_range")
end)

test("example of the research note", function()
  -- glucose 123, trend Flat (4), hour 14, minute 20, day 6 -> check 14
  eq(W.check_value(123, 4, 14, 20, 6), 14)
end)

test("all trend codes", function()
  local names = { [0] = nil, "DoubleDown", "SingleDown", "FortyFiveDown", "Flat", "FortyFiveUp", "SingleUp", "DoubleUp" }
  for t = 0, 7 do
    local r = W.decode(raw_for(100, t, 2026, 12, 6, 14, 40), NOW)
    eq(r.trend, names[t], "trend " .. t)
  end
end)

test("glucose range", function()
  eq(W.decode(raw_for(40, 4, 2026, 12, 6, 14, 40), NOW).sgv, 40)
  eq(W.decode(raw_for(400, 4, 2026, 12, 6, 14, 40), NOW).sgv, 400)
  local r, why = W.decode(raw_for(39, 4, 2026, 12, 6, 14, 40), NOW); eq(r, nil); eq(why, "glucose out of range")
  r, why = W.decode(raw_for(401, 4, 2026, 12, 6, 14, 40), NOW); eq(r, nil)
  r, why = W.decode(raw_for(0, 4, 2026, 12, 6, 14, 40), NOW); eq(r, nil); eq(why, "no reading")
end)

test("age boundaries 9, 11, 29, 31 minutes", function()
  local exp = { [9] = "fresh", [11] = "stale", [29] = "stale", [31] = "very_stale" }
  for mins, state in pairs(exp) do
    local u = W.utc_fields(NOW - mins * 60)
    local r = W.decode(raw_for(142, 4, u.year, u.month, u.day, u.hour, u.min), NOW)
    local age = glyco.age_s(r, NOW)
    eq(glyco.state(r, NOW), state, mins .. " min (age " .. age .. ")")
  end
end)

test("wrong check is rejected", function()
  local raw = raw_for(123, 4, 2026, 12, 6, 14, 30)
  raw.min = ((raw.min / 256 + 1) % 41) * 256
  local r, why = W.decode(raw, NOW); eq(r, nil); eq(why, "check mismatch")
  for _, k in ipairs({ "aqi", "uv", "temp", "hum", "max" }) do
    local bad = raw_for(123, 4, 2026, 12, 6, 14, 30)
    bad[k] = bad[k] + 256
    eq(W.decode(bad, NOW), nil, "altered " .. k)
  end
end)

test("real weather is rejected", function()
  -- 3 C, humidity 80 %, AQI 66, UV 2, today max 8 C / min 1 C (raw = value * 256)
  local weather = { aqi = 66 * 256, uv = 2 * 256, temp = 3 * 256, hum = 80 * 256, max = 8 * 256, min = 1 * 256 }
  eq(W.decode(weather, NOW), nil)
  -- plausible ranges but wrong check
  local w2 = { aqi = 66 * 256, uv = 2 * 256, temp = 3 * 256, hum = 55 * 256, max = 8 * 256, min = 1 * 256 }
  local r, why = W.decode(w2, NOW); eq(r, nil); eq(why, "check mismatch")
  -- decimals (2.7 C) are not integers
  local w3 = { aqi = 66 * 256, uv = 2 * 256, temp = 691, hum = 55 * 256, max = 8 * 256, min = 1 * 256 }
  r, why = W.decode(w3, NOW); eq(r, nil); eq(why, "not an integer: temp")
  -- the sweep: no real-looking weather combination slips through unless the check matches
  local accepted = 0
  for aqi = 0, 100 do for hum = 0, 100, 7 do
    local w = { aqi = aqi * 256, uv = 3 * 256, temp = 5 * 256, hum = hum * 256, max = 9 * 256, min = 2 * 256 }
    local rr = W.decode(w, NOW)
    if rr then accepted = accepted + 1; eq(rr.sgv >= 40, true) end
  end end
  eq(accepted < 20, true, "accepted " .. accepted)
end)

test("missing and bad inputs never raise", function()
  eq(W.decode(nil, NOW), nil); eq(W.decode({}, NOW), nil)
  local raw = raw_for(123, 4, 2026, 12, 6, 14, 30)
  raw.uv = nil; local r, why = W.decode(raw, NOW); eq(r, nil); eq(why, "missing uv")
  for _, bad in ipairs({ 0 / 0, math.huge, -math.huge, "x", {} }) do
    local rw = raw_for(123, 4, 2026, 12, 6, 14, 30); rw.aqi = bad
    eq(W.decode(rw, NOW), nil)
  end
  eq(W.decode(raw_for(123, 4, 2026, 12, 6, 14, 30), nil), nil)
  eq(W.decode(raw_for(123, 4, 2026, 12, 6, 14, 30), 0 / 0), nil)
  W.debug_lines(nil, nil); W.debug_lines({}, NOW)
end)

test("future timestamps", function()
  -- reading 1 minute ahead (clock skew): accepted, age 0
  local u = W.utc_fields(NOW + 60)
  local r = W.decode(raw_for(100, 4, u.year, u.month, u.day, u.hour, u.min), NOW)
  eq(glyco.age_s(r, NOW), 0)
  -- 10 minutes ahead: invalid
  u = W.utc_fields(NOW + 600)
  r = W.decode(raw_for(100, 4, u.year, u.month, u.day, u.hour, u.min), NOW)
  eq(r, nil)
  -- a later day this month, no valid previous-month reading within two days: invalid
  local rr, why = W.decode(raw_for(100, 4, 2026, 12, 20, 14, 30), NOW); eq(rr, nil); eq(why, "timestamp in the future")
end)

test("midnight UTC", function()
  local now = utc(2026, 12, 7, 0, 3, 0)
  local r = W.decode(raw_for(150, 4, 2026, 12, 6, 23, 58), now)       -- 5 min old, previous day
  eq(glyco.age_s(r, now), 300); eq(glyco.state(r, now), "fresh")
  r = W.decode(raw_for(150, 4, 2026, 12, 7, 0, 0), now)               -- 3 min old, same day
  eq(glyco.age_s(r, now), 180)
  -- reading stamped 23:59 of the previous day while now is 00:00: still the previous day
  local n2 = utc(2026, 12, 7, 0, 0, 30)
  eq(glyco.age_s(W.decode(raw_for(150, 4, 2026, 12, 6, 23, 59), n2), n2), 90)
end)

test("month and year change", function()
  local now = utc(2026, 3, 1, 0, 2, 0)
  local r = W.decode(raw_for(150, 4, 2026, 2, 28, 23, 58), now)
  eq(glyco.age_s(r, now), 240)
  now = utc(2026, 12, 31, 23, 59, 0)
  eq(glyco.age_s(W.decode(raw_for(150, 4, 2026, 12, 31, 23, 50), now), now), 540)
  now = utc(2027, 1, 1, 0, 1, 0)
  eq(glyco.age_s(W.decode(raw_for(150, 4, 2026, 12, 31, 23, 58), now), now), 180)
  -- day 31 asked in a 30-day month: previous month with 31 days is used
  now = utc(2026, 5, 1, 0, 1, 0)
  eq(glyco.age_s(W.decode(raw_for(150, 4, 2026, 4, 30, 23, 59), now), now), 120)
  -- reading of the 31st when "now" is 1 June: May has 31 days, so it is yesterday
  now = utc(2026, 6, 1, 0, 5, 0)
  eq(glyco.age_s(W.decode(raw_for(150, 4, 2026, 5, 31, 23, 58), now), now), 420)
  -- leap day
  now = utc(2028, 3, 1, 0, 1, 0)
  eq(glyco.age_s(W.decode(raw_for(150, 4, 2028, 2, 29, 23, 59), now), now), 120)
  -- 29 February does not exist in 2026: that reading cannot be placed
  now = utc(2026, 3, 1, 0, 1, 0)
  local rr = W.decode(raw_for(150, 4, 2026, 2, 29, 23, 59), now); eq(rr, nil)
end)

test("old data and settings", function()
  local u = W.utc_fields(NOW - 86400 * 3)
  local r, why = W.decode(raw_for(100, 4, u.year, u.month, u.day, u.hour, u.min), NOW); eq(r, nil); eq(why, "too old")
  W.SETTINGS.raw_scale = 1
  r = W.decode({ aqi = 123, uv = 4, temp = 14, hum = 30, max = 6, min = W.check_value(123, 4, 14, 30, 6) }, NOW)
  eq(r.sgv, 123)
  W.SETTINGS.raw_scale = 256
end)

test("debug lines", function()
  local l = W.debug_lines(raw_for(123, 4, 2026, 12, 6, 14, 30), NOW)
  eq(l[1], "utc 2026-12-06 14:41:56"); eq(l[#l]:find("sgv 123 Flat age 716s", 1, true) ~= nil, true)
  l = W.debug_lines({ aqi = 5 }, NOW)
  eq(l[#l]:find("no reading:", 1, true) ~= nil, true)
end)
test("delta from the previous reading", function()
  local function rd(g, ts_s) return { sgv = g, trend = "Flat", ts = ts_s * 1000 } end
  local now = utc(2026, 12, 6, 14, 10, 0)
  eq(W.delta(rd(100, now - 600), rd(112, now - 300), now), 12)
  eq(W.delta(rd(120, now - 600), rd(112, now - 300), now), -8)
  eq(W.delta(rd(100, now - 600), rd(112, now - 0), now), 12, "gap exactly 600 s")
  eq(W.delta(rd(100, now - 601), rd(112, now), now), nil, "gap 601 s")
  eq(W.delta(rd(100, now - 300), rd(112, now - 601), now), nil, "gap negative")
  eq(W.delta(rd(100, now - 1500), rd(112, now - 700), now), nil, "current reading is stale")
  eq(W.delta(rd(40, now - 300), rd(60, now), now), nil, "clamped LOW")
  eq(W.delta(rd(390, now - 300), rd(400, now), now), nil, "clamped HIGH")
  eq(W.delta(nil, rd(100, now), now), nil); eq(W.delta(rd(100, now), nil, now), nil)
  eq(W.delta(rd(100, now - 300), rd(110, now), nil), nil)
end)

test("tracker", function()
  local function rd(g, ts_s) return { sgv = g, trend = "Flat", ts = ts_s * 1000 } end
  local t = W.new_tracker()
  local base = utc(2026, 12, 6, 14, 0, 0)
  eq(t:update(nil, base), nil)
  local r1 = t:update(rd(100, base), base + 30); eq(r1.delta, nil, "first reading has no delta")
  local r1b = t:update(rd(100, base), base + 60); eq(r1b.delta, nil, "same reading again")
  local r2 = t:update(rd(108, base + 300), base + 330); eq(r2.delta, 8)
  local r2b = t:update(rd(108, base + 300), base + 400); eq(r2b.delta, 8, "stable on refresh")
  local r3 = t:update(rd(95, base + 1200), base + 1230); eq(r3.delta, nil, "gap of 15 min")
  local r4 = t:update(rd(100, base + 1500), base + 1530); eq(r4.delta, 5)
  local old = t:update(rd(100, base), base + 1600); eq(old.delta, nil, "older reading arriving late")
  eq(r1.sgv, 100); eq(r2.trend, "Flat")
  -- result works with glyco.view
  local v = glyco.view(r2, base + 330); eq(v.delta, "+8")
end)

T.finish()
