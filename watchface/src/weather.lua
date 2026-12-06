-- weather.lua: decodes a glucose reading carried by the band's weather data sources
-- (docs/research/weather-channel.md, UTC per ADR-13). Pure logic: no LVGL, no os.date.
--
-- Field mapping (raw data source values, each = value * raw_scale):
--   aqi  = glucose mg/dL (0 = no reading)      uv  = trend code 0..7
--   temp = UTC hour 0..23                      hum = UTC minute 0..59
--   max  = UTC day of month 1..31              min = check (g + 7t + 3h + m + d) mod 41
-- Anything inconsistent returns nil + reason: a real weather update must never show as glucose.

local W = {}

W.SETTINGS = {
  raw_scale = 256,          -- raw = value * 256 (probe v3, hypothesis for other fields)
  future_tolerance_s = 120, -- clock skew allowed between phone and band
  max_age_s = 172800,       -- older than 2 days: no data (view hides > 30 min anyway)
  int_tolerance = 0.002,    -- raw must be an exact multiple of raw_scale (raw values are integers)
}

-- dataman names (8 Pro list; unverified on the 9 Pro except through probe v3).
W.SOURCES = {
  aqi = "weatherCurrentAirQualityIndex",
  uv = "weatherCurrentUVIndex",
  temp = "weatherCurrentTemperature",
  hum = "weatherCurrentHumidity",
  max = "weatherTodayTemperatureMax",
  min = "weatherTodayTemperatureMin",
}

W.TRENDS = { [1] = "DoubleDown", [2] = "SingleDown", [3] = "FortyFiveDown", [4] = "Flat",
  [5] = "FortyFiveUp", [6] = "SingleUp", [7] = "DoubleUp" }

local function finite(x) return type(x) == "number" and x == x and x ~= math.huge and x ~= -math.huge end

-- Calendar helpers (proleptic Gregorian, days since 1970-01-01). ---------------
function W.days_from_civil(y, m, d)
  if m <= 2 then y = y - 1 end
  local era = math.floor(y / 400)
  local yoe = y - era * 400
  local mp = (m > 2) and (m - 3) or (m + 9)
  local doy = math.floor((153 * mp + 2) / 5) + d - 1
  local doe = yoe * 365 + math.floor(yoe / 4) - math.floor(yoe / 100) + doy
  return era * 146097 + doe - 719468
end

function W.civil_from_days(z)
  z = z + 719468
  local era = math.floor(z / 146097)
  local doe = z - era * 146097
  local yoe = math.floor((doe - math.floor(doe / 1460) + math.floor(doe / 36524) - math.floor(doe / 146096)) / 365)
  local y = yoe + era * 400
  local doy = doe - (365 * yoe + math.floor(yoe / 4) - math.floor(yoe / 100))
  local mp = math.floor((5 * doy + 2) / 153)
  local d = doy - math.floor((153 * mp + 2) / 5) + 1
  local m = (mp < 10) and (mp + 3) or (mp - 9)
  if m <= 2 then y = y + 1 end
  return y, m, d
end

function W.days_in_month(y, m)
  local nxt_y, nxt_m = y, m + 1
  if nxt_m == 13 then nxt_y, nxt_m = y + 1, 1 end
  return W.days_from_civil(nxt_y, nxt_m, 1) - W.days_from_civil(y, m, 1)
end

-- UTC fields of an epoch second count.
function W.utc_fields(t)
  local days = math.floor(t / 86400)
  local rem = t - days * 86400
  local y, m, d = W.civil_from_days(days)
  return { year = y, month = m, day = d, hour = math.floor(rem / 3600),
           min = math.floor((rem % 3600) / 60), sec = rem % 60 }
end

-- Decoding ----------------------------------------------------------------------
-- Raw value to integer, or nil if not (close to) a multiple of raw_scale.
function W.field(raw)
  if not finite(raw) then return nil end
  local x = raw / W.SETTINGS.raw_scale
  local r = (x >= 0) and math.floor(x + 0.5) or -math.floor(-x + 0.5)
  if math.abs(x - r) > W.SETTINGS.int_tolerance then return nil end
  return r
end

function W.check_value(g, t, h, m, d)
  return (g + 7 * t + 3 * h + m + d) % 41
end

-- Decodes the six fields. Returns { g, t, h, m, d, c } or nil, reason.
function W.fields(raw)
  if type(raw) ~= "table" then return nil, "no data" end
  local v = {}
  for _, k in ipairs({ "aqi", "uv", "temp", "hum", "max", "min" }) do
    if raw[k] == nil then return nil, "missing " .. k end
    v[k] = W.field(raw[k])
    if v[k] == nil then return nil, "not an integer: " .. k end
  end
  local g, t, h, m, d, c = v.aqi, v.uv, v.temp, v.hum, v.max, v.min
  if not (g == 0 or (g >= 40 and g <= 400)) then return nil, "glucose out of range" end
  if t < 0 or t > 7 then return nil, "trend out of range" end
  if h < 0 or h > 23 then return nil, "hour out of range" end
  if m < 0 or m > 59 then return nil, "minute out of range" end
  if d < 1 or d > 31 then return nil, "day out of range" end
  if c < 0 or c > 40 then return nil, "check out of range" end
  if W.check_value(g, t, h, m, d) ~= c then return nil, "check mismatch" end
  return { g = g, t = t, h = h, m = m, d = d, c = c }
end

-- Epoch second of the reading: day d at h:m UTC, in the current month, or in the previous
-- one when d is later than today (month change). Returns ts or nil, reason.
function W.reading_ts(f, now_s)
  local s = W.SETTINGS
  local n = W.utc_fields(now_s)
  local y, mo = n.year, n.month
  for step = 0, 2 do
    if step > 0 then
      mo = mo - 1
      if mo == 0 then mo = 12; y = y - 1 end
    end
    if f.d <= W.days_in_month(y, mo) then
      local ts = W.days_from_civil(y, mo, f.d) * 86400 + f.h * 3600 + f.m * 60
      if ts - now_s <= s.future_tolerance_s then
        if now_s - ts <= s.max_age_s then return ts end
        -- older than max_age: for the current month it is plain old data; for a previous
        -- month it means the day was really in the future.
        if step == 0 then return nil, "too old" end
        return nil, "timestamp in the future"
      end
      -- in the future: only a previous-month reading can explain it (checked in the next loop)
    end
  end
  return nil, "timestamp in the future"
end

-- raw = { aqi=, uv=, temp=, hum=, max=, min= } (data source values). now_s = os.time().
-- Returns a reading { sgv, trend, delta, ts (ms), unit } or nil, reason.
function W.decode(raw, now_s)
  if not finite(now_s) then return nil, "no clock" end
  local f, why = W.fields(raw)
  if not f then return nil, why end
  if f.g == 0 then return nil, "no reading" end
  local ts, why2 = W.reading_ts(f, now_s)
  if not ts then return nil, why2 end
  return { sgv = f.g, trend = W.TRENDS[f.t], delta = nil, ts = ts * 1000, unit = "mgdl" }
end

-- Delta (ADR-15) -------------------------------------------------------------------
-- The phone sends no delta: the face computes it from the previous decoded reading when
-- both readings are at most max_gap_s apart (and the current one is fresh), else no delta.
-- A clamped value (40 = LOW, 400 = HIGH) is not a real measurement, so no delta either.
W.SETTINGS.delta_max_gap_s = 600
W.SETTINGS.fresh_s = 600
W.SETTINGS.clamp_low, W.SETTINGS.clamp_high = 40, 400

function W.delta(prev, cur, now_s)
  local s = W.SETTINGS
  if type(prev) ~= "table" or type(cur) ~= "table" or not finite(now_s) then return nil end
  if not (finite(prev.ts) and finite(cur.ts) and finite(prev.sgv) and finite(cur.sgv)) then return nil end
  local gap = (cur.ts - prev.ts) / 1000
  if gap <= 0 or gap > s.delta_max_gap_s then return nil end
  local age = now_s - cur.ts / 1000
  if age < -s.future_tolerance_s or age > s.fresh_s then return nil end
  for _, r in ipairs({ prev, cur }) do
    if r.sgv <= s.clamp_low or r.sgv >= s.clamp_high then return nil end
  end
  return cur.sgv - prev.sgv
end

-- Remembers the previous distinct reading. update() returns the reading with `delta` set
-- (nil when not computable). The first reading after a restart has no delta.
function W.new_tracker()
  local t = { prev = nil, cur = nil }
  function t:update(reading, now_s)
    if not reading then return nil end
    if not self.cur or reading.ts ~= self.cur.ts then
      if self.cur and reading.ts > self.cur.ts then self.prev = self.cur end
      if not self.cur or reading.ts > self.cur.ts then self.cur = reading end
    end
    local out = {}
    for k, v in pairs(reading) do out[k] = v end
    out.delta = (self.prev and reading.ts == self.cur.ts) and W.delta(self.prev, reading, now_s) or nil
    return out
  end
  return t
end

-- Debug lines for the probe face.
function W.debug_lines(raw, now_s)
  local lines = {}
  if finite(now_s) then
    local u = W.utc_fields(now_s)
    lines[#lines + 1] = string.format("utc %04d-%02d-%02d %02d:%02d:%02d", u.year, u.month, u.day, u.hour, u.min, u.sec)
  else
    lines[#lines + 1] = "utc: no clock"
  end
  for _, k in ipairs({ "aqi", "uv", "temp", "hum", "max", "min" }) do
    lines[#lines + 1] = string.format("%s=%s (%s)", k, tostring(raw and raw[k]), (W.SOURCES[k]:gsub("^weather", "")))
  end
  local f, why = W.fields(raw)
  if f then
    lines[#lines + 1] = string.format("dec g=%d t=%d h=%d m=%d d=%d c=%d ok", f.g, f.t, f.h, f.m, f.d, f.c)
  else
    lines[#lines + 1] = "reject: " .. tostring(why)
  end
  local r, why2 = W.decode(raw, now_s)
  if r then
    lines[#lines + 1] = string.format("sgv %d %s age %ds", r.sgv, tostring(r.trend), now_s - math.floor(r.ts / 1000))
  else
    lines[#lines + 1] = "no reading: " .. tostring(why2)
  end
  return lines
end

return W
