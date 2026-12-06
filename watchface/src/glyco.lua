-- glyco.lua: pure logic of the glyco-band watchface (no LVGL, no I/O).
-- Plain Lua 5.x, no external dependency. The display layer (main.lua)
-- consumes view() as is.

local M = {}

-- Settings: mutable on purpose, tests and main.lua may override fields.
M.SETTINGS = {
  low = 70,              -- mg/dL, below = low
  high = 180,            -- mg/dL, above = high
  very_high = 250,       -- mg/dL, above = very high
  unit = "mgdl",         -- "mgdl" or "mmol"
  stale_after_s = 600,   -- older than this: struck through, grey
  hide_after_s = 1800,   -- older than this: value hidden ("---")
  lang = "fr",           -- "fr" or "en"
  -- Thousands separator for steps. Default is a plain space, which every
  -- font has. U+202F (thin no-break space, "\226\128\175") is nicer but
  -- MiSans may lack it: switch only after checking on the device.
  thousands_sep = " ",
  low_battery_pct = 20,
}

M.STRINGS = {
  fr = {
    just_now = "à l'instant",
    no_data = "pas de données",
    min_ago = "il y a %d min",
    hour_ago = "il y a %d h %02d",
  },
  en = {
    just_now = "just now",
    no_data = "no data",
    min_ago = "%d min ago",
    hour_ago = "%d h %02d ago",
  },
}

M.COLORS = {
  bg = "#000000", ink = "#F2F5F7", muted = "#8A96A3", track = "#1C2329",
  zone = "#173A31", in_range = "#5EE6B4", high = "#FFB547",
  very_high = "#FF7A45", low = "#FF5A6E", stale = "#6B7680",
}

M.HIDDEN_TEXT = "---"
M.MGDL_PER_MMOL = 18.0

local ARROWS = {
  DoubleUp = true, SingleUp = true, FortyFiveUp = true, Flat = true,
  FortyFiveDown = true, SingleDown = true, DoubleDown = true,
}

local function S() return M.SETTINGS end
local function T() return M.STRINGS[S().lang] or M.STRINGS.fr end

local function round(x)
  if x >= 0 then return math.floor(x + 0.5) end
  return -math.floor(-x + 0.5)
end

-- Parsing -------------------------------------------------------------------

-- Returns reading table or nil, reason.
-- reading = { sgv=number, trend=string|nil, delta=number|nil, ts=number(ms), unit=string|nil }
function M.parse(text)
  if type(text) ~= "string" or not text:find("^%s*{") then
    return nil, "not an object"
  end
  local function num(key)
    local s = text:match('"' .. key .. '"%s*:%s*(-?%d+%.?%d*)')
    return s and tonumber(s) or nil
  end
  local v = num("v")
  if v ~= 1 then return nil, "unsupported version" end
  local sgv = num("sgv")
  if not sgv then return nil, "missing sgv" end
  if sgv < 20 or sgv > 600 then return nil, "sgv out of range" end
  local ts = num("ts")
  if not ts or ts <= 0 then return nil, "missing ts" end
  return {
    sgv = sgv,
    trend = text:match('"trend"%s*:%s*"([^"]*)"'),
    delta = num("delta"),
    ts = ts,
    unit = text:match('"unit"%s*:%s*"([^"]*)"'),
  }
end

-- Age and state -------------------------------------------------------------

-- ts is in milliseconds, now_s in seconds. A timestamp in the future is age 0.
function M.age_s(reading, now_s)
  local age = now_s - math.floor(reading.ts / 1000)
  if age < 0 then return 0 end
  return age
end

function M.state(reading, now_s)
  if not reading then return "very_stale" end
  local age = M.age_s(reading, now_s)
  if age <= S().stale_after_s then return "fresh" end
  if age <= S().hide_after_s then return "stale" end
  return "very_stale"
end

-- Range, colors, ring -------------------------------------------------------

function M.range(sgv)
  local s = S()
  if sgv < s.low then return "low" end
  if sgv <= s.high then return "in_range" end
  if sgv <= s.very_high then return "high" end
  return "very_high"
end

-- Returns the color token for a range, or "stale" if the data is stale.
function M.color_token(sgv, state)
  if state ~= "fresh" then return "stale" end
  return M.range(sgv)
end

function M.color(token)
  return M.COLORS[token]
end

function M.ring_fraction(sgv)
  local s = S()
  local pts = {
    { 40, 0.0 }, { s.low, 0.15 }, { s.high, 0.65 },
    { s.very_high, 0.85 }, { 400, 1.0 },
  }
  if sgv <= pts[1][1] then return 0.0 end
  if sgv >= pts[#pts][1] then return 1.0 end
  for i = 2, #pts do
    local a, b = pts[i - 1], pts[i]
    if sgv <= b[1] then
      return a[2] + (b[2] - a[2]) * (sgv - a[1]) / (b[1] - a[1])
    end
  end
  return 1.0
end

-- Degrees, clockwise, 135 (bottom-left) to 405 (bottom-right).
function M.ring_angle(fraction)
  return 135 + 270 * fraction
end

function M.arrow(trend)
  if trend and ARROWS[trend] then return "arrow_" .. trend end
  return nil
end

-- Formatting ----------------------------------------------------------------

function M.fmt_value(sgv)
  if S().unit == "mmol" then
    return string.format("%.1f", sgv / M.MGDL_PER_MMOL)
  end
  return string.format("%d", round(sgv))
end

function M.fmt_delta(delta)
  if delta == nil then return "" end
  if S().unit == "mmol" then
    local d = round(delta / M.MGDL_PER_MMOL * 10) / 10
    if d > 0 then return string.format("+%.1f", d) end
    if d < 0 then return string.format("%.1f", d) end
    return "0.0"
  end
  local d = round(delta)
  if d > 0 then return string.format("+%d", d) end
  if d < 0 then return string.format("%d", d) end
  return "0"
end

function M.fmt_age(age_s)
  local t = T()
  if age_s == nil then return t.no_data end
  if age_s < 60 then return t.just_now end
  local minutes = math.floor(age_s / 60)
  if minutes < 60 then return string.format(t.min_ago, minutes) end
  return string.format(t.hour_ago, math.floor(minutes / 60), minutes % 60)
end

function M.fmt_steps(steps)
  if type(steps) ~= "number" or steps < 0 then return "--" end
  local s = string.format("%d", math.floor(steps))
  local sep = S().thousands_sep
  local out = s:reverse():gsub("(%d%d%d)", "%1" .. sep:reverse()):reverse()
  -- remove a leading separator produced by exact multiples of 3 digits
  if out:sub(1, #sep) == sep then out = out:sub(#sep + 1) end
  return out
end

function M.fmt_sleep(minutes)
  if type(minutes) ~= "number" or minutes <= 0 then return "--" end
  local m = math.floor(minutes)
  return string.format("%d h %02d", math.floor(m / 60), m % 60)
end

function M.fmt_battery(pct)
  if type(pct) ~= "number" then return "--" end
  return string.format("%d %%", round(pct))
end

function M.battery_low(pct)
  return type(pct) == "number" and pct < S().low_battery_pct
end

-- View model ----------------------------------------------------------------

-- reading: result of parse() or nil. now_s: seconds. sys: { steps, sleep_min, battery }.
function M.view(reading, now_s, sys)
  sys = sys or {}
  local state = M.state(reading, now_s)
  local v = {
    state = state,
    text = M.HIDDEN_TEXT,
    color_token = "stale",
    strike = false,
    arrow = nil,
    delta = "",
    age = M.fmt_age(nil),
    age_token = "ink",
    ring = nil,        -- fraction 0..1, nil = no value arc and no marker
    ring_angle = nil,  -- degrees 135..405
    aod = { text = M.HIDDEN_TEXT, arrow = nil, color_token = "muted" },
    stats = {
      steps = M.fmt_steps(sys.steps),
      sleep = M.fmt_sleep(sys.sleep_min),
      battery = M.fmt_battery(sys.battery),
      battery_token = M.battery_low(sys.battery) and "high" or "ink",
    },
  }
  if reading then v.age = M.fmt_age(M.age_s(reading, now_s)) end
  if reading and state ~= "very_stale" then
    v.text = M.fmt_value(reading.sgv)
    v.color_token = M.color_token(reading.sgv, state)
    v.strike = state == "stale"
    v.arrow = M.arrow(reading.trend)
    v.delta = M.fmt_delta(reading.delta)
    v.age_token = state == "stale" and "ink" or "muted"
    v.ring = M.ring_fraction(reading.sgv)
    v.ring_angle = M.ring_angle(v.ring)
    v.aod.text = v.text
    v.aod.arrow = v.arrow
  else
    v.age_token = "muted"
  end
  v.color = M.color(v.color_token)
  v.age_color = M.color(v.age_token)
  v.stats.battery_color = M.color(v.stats.battery_token)
  return v
end

return M
