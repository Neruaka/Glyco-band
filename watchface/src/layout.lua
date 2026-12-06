-- layout.lua: pure geometry and formatting helpers of the Orbit face (no LVGL).
-- Numbers come from docs/design/watchface.md and docs/design/assets.md.

local L = {}

L.SCREEN_W, L.SCREEN_H = 336, 480
L.CENTER_X, L.CENTER_Y, L.RADIUS = 168, 262, 104
L.RING_STROKE = 10
L.MARKER_R, L.MARKER_STROKE = 11, 4
L.STRIKE_H, L.STRIKE_PAD, L.STRIKE_MIN = 4, 16, 140
L.ARROW_W, L.ARROW_GAP = 22, 6

-- Top of a label so that its text baseline lands on `baseline`.
-- Hypothesis: the ascent of MiSans is about 0.95 * font size. Tune on the band.
L.ASCENT_RATIO = 0.95
function L.label_top(baseline, size)
  return math.floor(baseline - size * L.ASCENT_RATIO + 0.5)
end

-- Rough text width, used where the real label width cannot be measured.
-- Hypothesis: 0.58 * size per character on average (digits are wider, "-" narrower).
function L.est_text_width(text, size)
  local w = 0
  for ch in tostring(text):gmatch(".") do
    if ch:find("%d") then w = w + 0.60 * size
    elseif ch == "-" or ch == " " or ch == "." or ch == "+" then w = w + 0.35 * size
    else w = w + 0.58 * size end
  end
  return math.floor(w + 0.5)
end

-- Width of the stale strike-through: text width + 16 px, at least 140 px.
function L.strike_width(text_w)
  local w = text_w + L.STRIKE_PAD
  if w < L.STRIKE_MIN then w = L.STRIKE_MIN end
  return w
end

-- Center of the marker for a ring angle in degrees (LVGL convention: 0 = 3 o'clock,
-- clockwise, y pointing down). Returns integers.
function L.marker_xy(angle_deg)
  local a = math.rad(angle_deg)
  return math.floor(L.CENTER_X + L.RADIUS * math.cos(a) + 0.5),
         math.floor(L.CENTER_Y + L.RADIUS * math.sin(a) + 0.5)
end

-- Start and end angles of the value arc, both in 0..359 as LVGL arcs expect.
function L.arc_angles(fraction)
  local e = (135 + 270 * fraction) % 360
  return 135, math.floor(e + 0.5) % 360
end

-- x of the arrow and of the delta text so that "arrow + gap + delta" is centered.
function L.arrow_delta_x(delta_w)
  local total = L.ARROW_W + L.ARROW_GAP + delta_w
  local x0 = math.floor(L.CENTER_X - total / 2 + 0.5)
  return x0, x0 + L.ARROW_W + L.ARROW_GAP
end

-- Battery icon file stem (assets.md): < 20 low, else 20/40/60/80/100.
function L.battery_icon(pct)
  if type(pct) ~= "number" or pct ~= pct or pct < 0 then return "icon_battery_low" end
  if pct < 20 then return "icon_battery_low" end
  local step = math.floor(pct / 20) * 20
  if step > 100 then step = 100 end
  return "icon_battery_" .. step
end

function L.fmt_time(hour, minute)
  if type(hour) ~= "number" or type(minute) ~= "number" then return "--:--" end
  return string.format("%02d:%02d", math.floor(hour) % 24, math.floor(minute) % 60)
end

local DAYS = {
  fr = { "dim.", "lun.", "mar.", "mer.", "jeu.", "ven.", "sam." },
  en = { "Sun", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat" },
}
local MONTHS = {
  fr = { "janv.", "févr.", "mars", "avr.", "mai", "juin", "juil.", "août", "sept.", "oct.", "nov.", "déc." },
  en = { "Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec" },
}

-- wday: 1 = Sunday (os.date("*t").wday). fr: "lun. 30 nov.", en: "Mon 30 Nov".
function L.fmt_date(wday, day, month, lang)
  local d = DAYS[lang] or DAYS.fr
  local m = MONTHS[lang] or MONTHS.fr
  if not (d[wday] and m[month] and type(day) == "number") then return "" end
  return string.format("%s %d %s", d[wday], day, m[month])
end

-- The scale of the raw data source values is unproven (hypotheses, see orbit.lua).
-- Battery: the 8 Pro sample divides the raw value by 256 (raw 100 % = 25600).
function L.battery_from_raw(v)
  if type(v) ~= "number" or v ~= v then return nil end
  if v > 100 then return math.floor(v / 256) end
  return v
end

function L.steps_from_raw(v)
  if type(v) ~= "number" or v ~= v or v < 0 then return nil end
  return math.floor(v)
end

-- mode "minutes": raw is minutes; "seconds": raw is seconds.
function L.sleep_minutes_from_raw(v, mode)
  if type(v) ~= "number" or v ~= v or v <= 0 then return nil end
  if mode == "seconds" then return math.floor(v / 60) end
  return math.floor(v)
end

return L
