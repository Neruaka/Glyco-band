-- Run from watchface/: lua5.4 tests/test_glyco.lua
package.path = "./src/?.lua;./tests/?.lua;" .. package.path
local L = require("lib")
local g = require("glyco")
local eq, near, test = L.eq, L.near, L.test

local DEFAULTS = {}
for k, v in pairs(g.SETTINGS) do DEFAULTS[k] = v end
local function reset() for k, v in pairs(DEFAULTS) do g.SETTINGS[k] = v end end

local NOW = 1764512345  -- fake clock, seconds
local function reading(sgv, age, trend, delta)
  return { sgv = sgv, ts = (NOW - age) * 1000, trend = trend or "Flat", delta = delta or 0 }
end

test("parse valid", function()
  local r = g.parse('{"v":1,"sgv":142,"trend":"Flat","delta":-3,"ts":1764512345000,"unit":"mgdl"}')
  eq(r.sgv, 142); eq(r.trend, "Flat"); eq(r.delta, -3); eq(r.ts, 1764512345000); eq(r.unit, "mgdl")
end)
test("parse whitespace and key order", function()
  local r = g.parse('  {\n "ts" : 1764512345000 ,\n "trend" : "NOT COMPUTABLE", "delta": 2.5,\n "sgv" : 99, "v" : 1 }')
  eq(r.sgv, 99); eq(r.trend, "NOT COMPUTABLE"); eq(r.delta, 2.5)
end)
test("parse optional fields", function()
  local r = g.parse('{"v":1,"sgv":100,"ts":1764512345000}')
  eq(r.trend, nil); eq(r.delta, nil)
  r = g.parse('{"v":1,"sgv":100,"delta":null,"ts":1764512345000}')
  eq(r.delta, nil)
end)
test("parse invalid", function()
  local bad = {
    "", "garbage", "[1,2]", "{", "{}",
    '{"v":2,"sgv":100,"ts":1764512345000}',
    '{"sgv":100,"ts":1764512345000}',
    '{"v":1,"ts":1764512345000}',
    '{"v":1,"sgv":100}',
    '{"v":1,"sgv":19,"ts":1764512345000}',
    '{"v":1,"sgv":601,"ts":1764512345000}',
    '{"v":1,"sgv":"abc","ts":1764512345000}',
  }
  for i, s in ipairs(bad) do
    local r, why = g.parse(s)
    eq(r, nil, "case " .. i); eq(type(why), "string", "reason " .. i)
  end
  local r = g.parse(nil); eq(r, nil)
  eq(g.parse('{"v":1,"sgv":20,"ts":1}').sgv, 20)
  eq(g.parse('{"v":1,"sgv":600,"ts":1}').sgv, 600)
end)

test("age and state boundaries", function()
  reset()
  eq(g.age_s(reading(100, 0), NOW), 0)
  eq(g.age_s(reading(100, -50), NOW), 0, "small skew")
  eq(g.age_s(reading(100, -120), NOW), 0, "skew limit")
  eq(g.age_s(reading(100, -121), NOW), nil, "too far in future")
  eq(g.state(reading(100, -121), NOW), "very_stale")
  eq(g.state(reading(100, 600), NOW), "fresh")
  eq(g.state(reading(100, 601), NOW), "stale")
  eq(g.state(reading(100, 1800), NOW), "stale")
  eq(g.state(reading(100, 1801), NOW), "very_stale")
  eq(g.state(nil, NOW), "very_stale")
  g.SETTINGS.stale_after_s = 300
  eq(g.state(reading(100, 301), NOW), "stale")
  reset()
end)

test("range thresholds", function()
  reset()
  eq(g.range(39), "low"); eq(g.range(69), "low"); eq(g.range(70), "in_range")
  eq(g.range(180), "in_range"); eq(g.range(181), "high"); eq(g.range(250), "high")
  eq(g.range(251), "very_high"); eq(g.range(401), "very_high")
  g.SETTINGS.low = 80; g.SETTINGS.high = 160
  eq(g.range(75), "low"); eq(g.range(161), "high")
  reset()
end)

test("colors", function()
  reset()
  eq(g.color("in_range"), "#5EE6B4"); eq(g.color("low"), "#FF5A6E")
  eq(g.color("stale"), "#6B7680")
  eq(g.color_token(100, "fresh"), "in_range")
  eq(g.color_token(300, "stale"), "stale")
end)

test("ring fraction", function()
  reset()
  eq(g.ring_fraction(39), 0); eq(g.ring_fraction(40), 0)
  near(g.ring_fraction(70), 0.15); near(g.ring_fraction(180), 0.65)
  near(g.ring_fraction(250), 0.85); near(g.ring_fraction(400), 1); eq(g.ring_fraction(401), 1)
  near(g.ring_fraction(55), 0.075); near(g.ring_fraction(125), 0.4)
  near(g.ring_fraction(325), 0.925)
  g.SETTINGS.low = 80
  near(g.ring_fraction(80), 0.15)
  reset()
  near(g.ring_angle(0), 135); near(g.ring_angle(1), 405); near(g.ring_angle(0.5), 270)
end)

test("arrows", function()
  local names = { DoubleUp = "double_up", SingleUp = "single_up", FortyFiveUp = "forty_five_up", Flat = "flat",
    FortyFiveDown = "forty_five_down", SingleDown = "single_down", DoubleDown = "double_down" }
  for trend, snake in pairs(names) do
    eq(g.arrow(trend, "in_range"), "arrow_" .. snake .. "_in_range")
    eq(g.arrow(trend, "stale"), "arrow_" .. snake .. "_stale")
    eq(g.arrow(trend, "muted"), "arrow_" .. snake .. "_muted")
    -- the asset must exist
    local f = io.open("assets/" .. g.arrow(trend, "high") .. ".png", "rb")
    eq(f ~= nil, true, "asset " .. snake); if f then f:close() end
  end
  eq(g.arrow("NOT COMPUTABLE"), nil); eq(g.arrow("RATE OUT OF RANGE"), nil)
  eq(g.arrow(nil), nil); eq(g.arrow("Bogus"), nil)
end)

test("format mgdl", function()
  reset()
  eq(g.fmt_value(142), "142"); eq(g.fmt_value(41), "41"); eq(g.fmt_value(399), "399")
  eq(g.fmt_value(40), "LOW"); eq(g.fmt_value(39), "LOW"); eq(g.fmt_value(400), "HIGH"); eq(g.fmt_value(401), "HIGH")
  eq(g.fmt_delta(5), "+5"); eq(g.fmt_delta(-12), "-12"); eq(g.fmt_delta(0), "0")
  eq(g.fmt_delta(2.6), "+3"); eq(g.fmt_delta(nil), "")
end)
test("format mmol", function()
  reset(); g.SETTINGS.unit = "mmol"
  eq(g.fmt_value(180), "10.0"); eq(g.fmt_value(100), "5.6")
  eq(g.fmt_delta(18), "+1.0"); eq(g.fmt_delta(-9), "-0.5"); eq(g.fmt_delta(0), "0.0")
  eq(g.range(100), "in_range")
  reset()
end)
test("format age fr/en", function()
  reset()
  eq(g.fmt_age(0), "à l'instant"); eq(g.fmt_age(59), "à l'instant")
  eq(g.fmt_age(60), "il y a 1 min"); eq(g.fmt_age(125), "il y a 2 min")
  eq(g.fmt_age(3599), "il y a 59 min"); eq(g.fmt_age(3900), "il y a 1 h 05")
  eq(g.fmt_age(nil), "pas de données")
  g.SETTINGS.lang = "en"
  eq(g.fmt_age(0), "just now"); eq(g.fmt_age(125), "2 min ago")
  eq(g.fmt_age(3900), "1 h 05 ago"); eq(g.fmt_age(nil), "no data")
  reset()
end)
test("format stats", function()
  reset()
  eq(g.fmt_steps(0), "0"); eq(g.fmt_steps(999), "999"); eq(g.fmt_steps(1000), "1 000")
  eq(g.fmt_steps(8412), "8 412"); eq(g.fmt_steps(123456), "123 456"); eq(g.fmt_steps(1234567), "1 234 567")
  eq(g.fmt_steps(nil), "--")
  g.SETTINGS.thousands_sep = "\226\128\175"
  eq(g.fmt_steps(8412), "8\226\128\175412"); eq(g.fmt_steps(123456), "123\226\128\175456")
  reset()
  eq(g.fmt_sleep(432), "7 h 12"); eq(g.fmt_sleep(65), "1 h 05"); eq(g.fmt_sleep(nil), "--"); eq(g.fmt_sleep(0), "--")
  eq(g.fmt_battery(87), "87 %"); eq(g.fmt_battery(nil), "--")
  eq(g.battery_low(19), true); eq(g.battery_low(20), false); eq(g.battery_low(nil), false)
end)

local SYS = { steps = 8412, sleep_min = 432, battery = 87 }

test("view fresh", function()
  reset()
  local v = g.view(reading(142, 120, "Flat", -3), NOW, SYS)
  eq(v.state, "fresh"); eq(v.text, "142"); eq(v.color, "#5EE6B4"); eq(v.strike, false)
  eq(v.arrow, "arrow_flat_in_range"); eq(v.aod.arrow, "arrow_flat_muted"); eq(v.delta, "-3"); eq(v.age, "il y a 2 min"); eq(v.age_token, "muted")
  near(v.ring, 0.15 + 0.5 * (142 - 70) / 110); near(v.ring_angle, 135 + 270 * v.ring)
  eq(v.stats.steps, "8 412"); eq(v.stats.sleep, "7 h 12"); eq(v.stats.battery, "87 %")
  eq(v.stats.battery_token, "ink"); eq(v.aod.text, "142"); eq(v.aod.color_token, "muted")
end)
test("view each range color", function()
  reset()
  eq(g.view(reading(60, 0), NOW).color, "#FF5A6E")
  eq(g.view(reading(200, 0), NOW).color, "#FFB547")
  eq(g.view(reading(300, 0), NOW).color, "#FF7A45")
end)
test("view stale", function()
  reset()
  local v = g.view(reading(250, 601, "SingleUp", 4), NOW, SYS)
  eq(v.state, "stale"); eq(v.text, "250"); eq(v.color, "#6B7680"); eq(v.strike, true)
  eq(v.age_token, "ink"); eq(v.age, "il y a 10 min"); eq(v.arrow, "arrow_single_up_stale")
  near(v.ring, 0.85)
end)
test("view very stale", function()
  reset()
  local v = g.view(reading(142, 1801), NOW, SYS)
  eq(v.state, "very_stale"); eq(v.text, "---"); eq(v.strike, false); eq(v.arrow, nil)
  eq(v.ring, nil); eq(v.delta, ""); eq(v.age, "il y a 30 min"); eq(v.aod.text, "---")
  v = g.view(reading(142, 7500), NOW, SYS)
  eq(v.age, "il y a 2 h 05")
end)
test("view no data / invalid", function()
  reset()
  local v = g.view(nil, NOW, SYS)
  eq(v.text, "---"); eq(v.age, "pas de données"); eq(v.ring, nil); eq(v.arrow, nil)
  eq(v.stats.steps, "8 412")
  v = g.view(g.parse("garbage"), NOW, SYS)
  eq(v.text, "---")
end)
test("view extremes", function()
  reset()
  eq(g.view(reading(39, 0), NOW).ring, 0)
  eq(g.view(reading(40, 0), NOW).ring, 0)
  eq(g.view(reading(400, 0), NOW).ring, 1)
  eq(g.view(reading(401, 0), NOW).ring, 1)
  eq(g.view(reading(401, 0), NOW).color, "#FF7A45")
  eq(g.view(reading(39, 0), NOW).color, "#FF5A6E")
end)
test("view LOW and HIGH", function()
  reset()
  local v = g.view(reading(40, 0), NOW); eq(v.text, "LOW"); eq(v.color, "#FF5A6E"); eq(v.ring, 0)
  v = g.view(reading(400, 0), NOW); eq(v.text, "HIGH"); eq(v.color, "#FF7A45"); eq(v.ring, 1)
  v = g.view(reading(300, 700), NOW); eq(v.text, "300")
  g.SETTINGS.unit = "mmol"; eq(g.view(reading(40, 0), NOW).text, "LOW"); reset()
end)

test("view stats edge cases", function()
  reset()
  local v = g.view(reading(100, 0), NOW, { steps = 12, battery = 19 })
  eq(v.stats.sleep, "--"); eq(v.stats.battery_token, "high"); eq(v.stats.battery_color, "#FFB547")
  v = g.view(reading(100, 0), NOW)
  eq(v.stats.steps, "--"); eq(v.stats.battery, "--")
end)
test("view trend without arrow", function()
  reset()
  eq(g.view(reading(100, 0, "NOT COMPUTABLE"), NOW).arrow, nil)
end)
test("view mmol and en", function()
  reset(); g.SETTINGS.unit = "mmol"; g.SETTINGS.lang = "en"
  local v = g.view(reading(180, 120, "Flat", 18), NOW)
  eq(v.text, "10.0"); eq(v.delta, "+1.0"); eq(v.age, "2 min ago")
  reset()
end)

test("future timestamp is invalid in view", function()
  reset()
  local v = g.view(reading(142, -3600), NOW, SYS)
  eq(v.state, "very_stale"); eq(v.text, "---"); eq(v.ring, nil); eq(v.age, "pas de données")
  eq(g.view(reading(142, -100), NOW, SYS).state, "fresh")
end)

test("every strict prefix of a valid payload is rejected", function()
  local payload = '{"v":1,"sgv":250,"trend":"Flat","delta":-3,"ts":1764512345000,"unit":"mgdl"}'
  eq(g.parse(payload).sgv, 250)
  for n = 0, #payload - 1 do
    eq(g.parse(payload:sub(1, n)), nil, "prefix " .. n)
  end
  -- and a value cut in the middle of an otherwise closed object
  eq(g.parse('{"v":1,"sgv":25,"ts":1764512345000'), nil)
  eq(g.parse('{"v":1,"sgv":250,"ts":1764512345000}trailing'), nil)
end)

test("bad numbers never raise", function()
  reset()
  local nan, inf = 0 / 0, math.huge
  for _, bad in ipairs({ nan, inf, -inf, 1e300, "x", {} }) do
    local v = g.view(reading(100, 0), NOW, { steps = bad, sleep_min = bad, battery = bad })
    eq(v.stats.steps, "--"); eq(v.stats.sleep, "--"); eq(v.stats.battery, "--")
    eq(v.stats.battery_token, "ink")
  end
  eq(g.fmt_battery(101), "--"); eq(g.fmt_battery(-1), "--")
  eq(g.fmt_delta(nan), ""); eq(g.fmt_delta(inf), "")
  for _, now in ipairs({ nan, inf, "x" }) do
    local v = g.view(reading(100, 0), now, SYS)
    eq(v.state, "very_stale"); eq(v.text, "---")
  end
  eq(g.view(reading(100, 0), nil, SYS).text, "---")
  eq(g.view({ sgv = nan, ts = 1000 }, NOW, SYS).text, "---")
  eq(g.view({ sgv = 100, ts = nan }, NOW, SYS).text, "---")
  eq(g.view({ sgv = 100 }, NOW, SYS).text, "---")
end)

L.finish()
