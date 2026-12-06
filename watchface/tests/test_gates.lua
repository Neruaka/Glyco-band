-- Gate tests G6 (real weather must not pass the decoder) and G9 (local time zone must not
-- matter). Run from watchface/.
package.path = "./src/?.lua;./tests/?.lua;" .. package.path
local T = require("lib")
local W = require("weather")
local glyco = require("glyco")
local eq, test = T.eq, T.test

local NOW = W.days_from_civil(2026, 12, 6) * 86400 + 14 * 3600 + 41 * 60 + 56

test("G6: exact false-accept bound for plausible real weather", function()
  -- Plausible ranges of a real update: temperature -10..40 C, humidity 0..100 %, today max
  -- -10..45 C, today min -20..30 C. The reading time comes from (temperature, humidity, max):
  -- hour, minute, day. Only a triple that falls in the last 30 minutes is shown as a value
  -- (fresh or stale); for such a triple a check match needs min == the one valid check value.
  local total, visible, in_range = 0, 0, 0
  for temp = -10, 40 do
    for hum = 0, 100 do
      for mx = -10, 45 do
        total = total + 1
        if temp >= 0 and temp <= 23 and hum <= 59 and mx >= 1 and mx <= 31 then
          in_range = in_range + 1
          local raw = { aqi = 100 * 256, uv = 3 * 256, temp = temp * 256, hum = hum * 256, max = mx * 256,
                        min = W.check_value(100, 3, temp, hum, mx) * 256 }
          local r = W.decode(raw, NOW)
          if r and NOW - r.ts / 1000 <= 1800 then visible = visible + 1 end
        end
      end
    end
  end
  -- P(false value on screen) <= visible/total * P(min == check) ; min spans 51 values.
  local p = visible / total / 51
  print(string.format("G6: %d of %d plausible (temp,hum,max) triples would be visible; " ..
    "false visible value probability per weather update <= %.2e (about 1 in %d)", visible, total, p, math.floor(1 / p)))
  eq(visible > 0, true, "the sweep exercises visible triples")
  eq(p < 1e-5, true, "bound " .. p)
end)

test("G6: random plausible weather never shows a value (seeded)", function()
  math.randomseed(20261206)
  local accepted, visible, n = 0, 0, 200000
  for _ = 1, n do
    local raw = {
      aqi = math.random(0, 200) * 256, uv = math.random(0, 11) * 256,
      temp = math.random(-10, 40) * 256, hum = math.random(0, 100) * 256,
      max = math.random(-10, 45) * 256, min = math.random(-20, 30) * 256,
    }
    local r = W.decode(raw, NOW)
    if r then
      accepted = accepted + 1
      if NOW - r.ts / 1000 <= 1800 then visible = visible + 1 end
    end
  end
  print(string.format("G6: %d of %d random weathers decoded (any age), %d visible (<= 30 min)", accepted, n, visible))
  eq(visible, 0, "no random weather may show a value")
  eq(accepted / n < 0.002, true, "decoded fraction " .. accepted / n)
end)

test("G6: decimals and non-multiples of 256 never decode", function()
  for _, delta in ipairs({ 1, 5, 64, 100, 128, 200, 255 }) do
    local raw = { aqi = 100 * 256, uv = 3 * 256, temp = 10 * 256, hum = 20 * 256, max = 6 * 256, min = 0 }
    raw.min = W.check_value(100, 3, 10, 20, 6) * 256
    raw.temp = raw.temp + delta
    eq(W.decode(raw, NOW), nil, "temp + " .. delta)
  end
end)

test("G9: UTC fields do not depend on the local time zone", function()
  for _, t in ipairs({ 0, 1796568116, NOW, NOW + 3600 * 5, 2000000000 }) do
    local u = os.date("!*t", t)
    local f = W.utc_fields(t)
    eq(f.year, u.year); eq(f.month, u.month); eq(f.day, u.day); eq(f.hour, u.hour); eq(f.min, u.min); eq(f.sec, u.sec)
  end
end)

local function run_with_tz(tz, file)
  local ok = os.execute("TZ='" .. tz .. "' lua5.4 " .. file .. " >/dev/null 2>&1")
  return ok == true or ok == 0
end

test("G9: the other test files pass under non-UTC time zones", function()
  for _, tz in ipairs({ "Asia/Tokyo", "America/Los_Angeles", "Pacific/Chatham", "Europe/Paris" }) do
    for _, file in ipairs({ "tests/test_weather.lua", "tests/test_weather_vectors.lua", "tests/test_orbit_smoke.lua",
                            "tests/test_glyco.lua" }) do
      eq(run_with_tz(tz, file), true, tz .. " " .. file)
    end
  end
end)

test("G9: reading age is right when the local zone is far from UTC", function()
  -- The face compares os.time() (UTC epoch) with the decoded UTC time: no local zone involved.
  local base = W.days_from_civil(2026, 7, 1) * 86400 + 23 * 3600 + 30 * 60   -- summer time in Europe
  local u = W.utc_fields(base)
  local raw = { aqi = 120 * 256, uv = 4 * 256, temp = u.hour * 256, hum = u.min * 256, max = u.day * 256,
                min = W.check_value(120, 4, u.hour, u.min, u.day) * 256 }
  local r = W.decode(raw, base + 300)
  eq(glyco.age_s(r, base + 300), 300)
  eq(glyco.state(r, base + 300), "fresh"); eq(glyco.state(r, base + 700), "stale")
end)

T.finish()
