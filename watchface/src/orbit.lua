-- Orbit watchface v1: LVGL layer. All logic lives in glyco.lua / layout.lua and
-- is tested with lua5.4; this file only creates widgets and feeds them from glyco.view().
-- Nothing here has run on a band yet: every LVGL call below is a hypothesis taken from
-- the MiBand9Pro / MiBand8Pro samples (docs/research/lua-watchface.md) and is wrapped
-- in pcall so a wrong guess degrades one widget, never the whole face.

local lvgl = require("lvgl")
local dataman = require("dataman")
local glyco = require("glyco")
local layout = require("layout")
local weather = require("weather")

-- Settings (edit here) -----------------------------------------------------
local USER = {
  low = 70, high = 180, very_high = 250,   -- mg/dL
  unit = "mgdl",                           -- "mgdl" or "mmol"
  stale_after_s = 600, hide_after_s = 1800,
  lang = "fr",                             -- "fr" or "en"
}
-- Where the reading comes from:
--   "weather": the phone publishes it as weather values (docs/research/weather-channel.md);
--   "file": JSON file written by the band app (DATA_PATHS below).
local SOURCE = "weather"
-- Path of the file written by the band app (SOURCE = "file"). To be fixed by the spike result.
local DATA_PATHS = {
  "/data/app/com.neruaka.glycoband/files/glyco.json",
}
if rawget(_G, "GLYCO_TEST_PATHS") then DATA_PATHS = GLYCO_TEST_PATHS; SOURCE = "file" end
local REFRESH_MS = 20000
-- true builds the always-on layout (time, value, arrow only) instead of the full face.
local AOD = false
-- Added to os.time() before comparing with the reading timestamp (epoch ms / 1000).
-- Hypothesis: os.time() on the band is UTC epoch. If the spike shows a constant gap, set it here.
local CLOCK_OFFSET_S = 0
-- Ring backend: "auto" tries lvgl.Arc, then the ImageBar widget, then nothing (marker only).
local ARC_BACKEND = "auto"
-- Unit of the healthSleepDuration data source: "minutes" or "seconds" (hypothesis, unverified).
local SLEEP_RAW_UNIT = "minutes"
local FONT_REGULAR = "MiSans-Regular"
local FONT_BOLD = "MiSans-Demibold"          -- hypothesis: only seen in comments of a sample

for k, v in pairs(USER) do glyco.SETTINGS[k] = v end

-- Helpers --------------------------------------------------------------------
local C = glyco.COLORS
local SP = SCRIPT_PATH or ""
local function img(name) return SP .. name .. ".png" end

local function try(fn, ...)
  local ok, a = pcall(fn, ...)
  if ok then return a end
  return nil
end

local font_cache = {}
local function font(size, bold)
  local key = size .. (bold and "b" or "r")
  if font_cache[key] then return font_cache[key] end
  local f
  if bold then f = try(lvgl.Font, FONT_BOLD, size) end
  f = f or try(lvgl.Font, FONT_REGULAR, size)
  font_cache[key] = f
  return f
end

local root = lvgl.Object(nil, {
  w = lvgl.HOR_RES(), h = lvgl.VER_RES(),
  bg_color = 0, bg_opa = lvgl.OPA(100), border_width = 0,
})
root:clear_flag(lvgl.FLAG.SCROLLABLE)
root:add_flag(lvgl.FLAG.EVENT_BUBBLE)

local function new_label(baseline, size, color, bold, x, w)
  return try(lvgl.Label, root, {
    x = x or 0, y = layout.label_top(baseline, size), w = w or 336,
    text = "", text_color = color, text_font = font(size, bold),
    text_align = lvgl.ALIGN.TOP_MID,
  })
end

local function new_image(name, x, y)
  return try(function() return root:Image { src = img(name), x = x, y = y } end)
end

-- Strict helpers: they raise on error, so refresh() lands in fallback_view() and the face
-- shows "---" instead of keeping an old glucose value on screen. A nil widget (creation
-- failed) is skipped.
local function set(w, props) if w then w:set(props) end end
local function hide(w, yes)
  if not w then return end
  if yes then w:add_flag(lvgl.FLAG.HIDDEN) else w:clear_flag(lvgl.FLAG.HIDDEN) end
end
-- Soft helpers for the last-resort path: never raise, report success.
local function soft_set(w, props)
  if not w then return true end
  return (pcall(w.set, w, props))
end
local function soft_hide(w)
  if not w then return end
  pcall(w.add_flag, w, lvgl.FLAG.HIDDEN)
end

-- Widgets (z-order = creation order) ---------------------------------------
local W = {}
if not AOD then
  -- Static layer: track, target band, ticks (228 x 196 at 54,148).
  W.ring_static = new_image("ring_static", layout.RING_STATIC.x, layout.RING_STATIC.y)
end

-- Value arc. Two backends, both unproven on the 9 Pro (hypotheses):
--   "arc": lvgl.Arc with start/end angles and arc_width/arc_color style keys.
--          No 9 Pro sample uses lvgl.Arc (docs/research/lua-watchface.md).
--   "imagebar": the built-in ImageBar widget (used by the 9 Pro ImageBarTest sample) draws
--          a full-screen image masked into an arc. It needs one solid 336 x 480 PNG per
--          state color, `ring_fill_<token>.png`, which design has to provide.
local widgets_ok, widgets = pcall(function() return debug.getregistry()["widgets"].__index end)
local arc_backend = "none"
local function make_arc()
  if ARC_BACKEND == "arc" or ARC_BACKEND == "auto" then
    local a = try(function()
      return lvgl.Arc(root, {
        x = layout.CENTER_X - layout.RADIUS - 5, y = layout.CENTER_Y - layout.RADIUS - 5,
        w = 2 * layout.RADIUS + 10, h = 2 * layout.RADIUS + 10,
        start_angle = 135, end_angle = 135, arc_width = layout.RING_STROKE,
        arc_rounded = true,
      })
    end)
    if a then arc_backend = "arc"; return a end
  end
  if (ARC_BACKEND == "imagebar" or ARC_BACKEND == "auto") and widgets_ok and widgets.ImageBar then
    local probe = io.open(img("ring_fill_in_range"), "rb")
    if probe then
      probe:close()
      local b = try(function()
        return widgets.ImageBar(root, {
          x = 0, y = 0, w = lvgl.HOR_RES(), h = lvgl.VER_RES(),
          src = img("ring_fill_in_range"),
          para = { center_x = layout.CENTER_X, center_y = layout.CENTER_Y,
                   radius = layout.RADIUS, width = layout.RING_STROKE,
                   start_angle = 135, end_angle = 135, linecap = 0 },
        })
      end)
      if b then arc_backend = "imagebar"; return b end
    end
  end
  return nil
end
if not AOD then W.arc = make_arc() end

if not AOD then
  W.marker = try(function()
    return root:Object {
      w = 2 * layout.MARKER_R, h = 2 * layout.MARKER_R, radius = lvgl.RADIUS_CIRCLE,
      bg_color = 0, bg_opa = lvgl.OPA(100), border_width = layout.MARKER_STROKE,
      border_color = C.in_range, pad_all = 0, x = 0, y = 0,
    }
  end)
end

W.time = new_label(layout.TIME.baseline, layout.TIME.size, C.ink, true)
if not AOD then W.date = new_label(layout.DATE.baseline, layout.DATE.size, C.muted, layout.DATE.bold) end
W.value = new_label(layout.VALUE.baseline, layout.VALUE.size, C.ink, true)
W.strike = try(function()
  return root:Object {
    w = layout.STRIKE_MIN, h = layout.STRIKE_H, x = 0, y = 252, radius = 0,
    bg_color = C.stale, bg_opa = lvgl.OPA(100), border_width = 0, pad_all = 0,
  }
end)
W.arrow = new_image("arrow_flat_muted", 146, 299)
if not AOD then
  W.delta = new_label(316, 17, C.muted, false, 0, 80)
  W.age = new_label(layout.AGE.baseline, layout.AGE.size, C.muted, layout.AGE.bold)
  local cols, st = layout.STAT.cols, layout.STAT
  W.icon_steps = new_image("icon_steps", layout.icon_x(cols[1], layout.ICON_STEP_W), layout.ICON_Y)
  W.icon_sleep = new_image("icon_sleep", layout.icon_x(cols[2], layout.ICON_STEP_W), layout.ICON_Y)
  W.icon_batt = new_image("icon_battery_100", layout.icon_x(cols[3], layout.ICON_BATT_W), layout.ICON_Y)
  W.steps = new_label(st.baseline, st.size, C.ink, true, cols[1] - math.floor(st.label_w / 2), st.label_w)
  W.sleep = new_label(st.baseline, st.size, C.ink, true, cols[2] - math.floor(st.label_w / 2), st.label_w)
  W.batt = new_label(st.baseline, st.size, C.ink, true, cols[3] - math.floor(st.label_w / 2), st.label_w)
end

-- Rendering ------------------------------------------------------------------
local last_arc_token

local function draw_ring_strict(v)
  if AOD then return end
  if not v.ring then
    hide(W.arc, true); hide(W.marker, true)
    return
  end
  hide(W.arc, false); hide(W.marker, false)
  local opa = v.state == "stale" and 90 or 230 -- 35 % when stale, 90 % otherwise (ADR-04)
  if W.arc and arc_backend == "arc" then
    local s, e = layout.arc_angles(v.ring)
    set(W.arc, { start_angle = s, end_angle = e, arc_color = v.color, arc_opa = opa })
  elseif W.arc and arc_backend == "imagebar" then
    local src = img("ring_fill_" .. v.color_token)
    if last_arc_token ~= v.color_token then
      set(W.arc, { src = src }); last_arc_token = v.color_token
    end
    set(W.arc, { end_angle = v.ring_angle, opa = opa })
  end
  -- The marker is placed even without an arc backend: it alone shows the position.
  local mx, my = layout.marker_xy(v.ring_angle)
  set(W.marker, { x = mx - layout.MARKER_R, y = my - layout.MARKER_R, border_color = v.color })
end

-- The ring is decorative but shows a position: on any error it is hidden, never left stale,
-- and the rest of the face keeps rendering.
local function draw_ring(v)
  if not pcall(draw_ring_strict, v) then
    soft_hide(W.arc); soft_hide(W.marker)
  end
end

local function draw_view(v)
  set(W.value, { text = v.text, text_color = v.color })
  local strike_w = layout.strike_width(layout.est_text_width(v.text, layout.VALUE.size))
  set(W.strike, { w = strike_w, x = layout.CENTER_X - math.floor(strike_w / 2), bg_color = v.color })
  hide(W.strike, not v.strike)
  if AOD then
    set(W.value, { text_color = C.muted })
    if v.aod.arrow then set(W.arrow, { src = img(v.aod.arrow), x = 157 }) end
    hide(W.arrow, v.aod.arrow == nil)
    return
  end
  local dw = layout.est_text_width(v.delta, 17)
  if v.arrow then
    local ax, dx = layout.arrow_delta_x(dw)
    set(W.arrow, { src = img(v.arrow), x = ax })
    set(W.delta, { text = v.delta, x = dx, text_align = lvgl.ALIGN.TOP_LEFT })
  else
    set(W.delta, { text = v.delta, x = layout.CENTER_X - math.floor(dw / 2),
                   text_align = lvgl.ALIGN.TOP_LEFT })
  end
  hide(W.arrow, v.arrow == nil)
  set(W.age, { text = v.age, text_color = v.age_color })
  draw_ring(v)
  set(W.steps, { text = v.stats.steps })
  set(W.sleep, { text = v.stats.sleep })
  set(W.batt, { text = v.stats.battery })
  set(W.icon_batt, { src = img(v.stats.battery_icon) })
end

local function fallback_view()
  -- Last resort: never keep an old value on screen after an error. If even the text cannot
  -- be changed, the value widget is hidden.
  if not soft_set(W.value, { text = glyco.HIDDEN_TEXT, text_color = C.stale }) then soft_hide(W.value) end
  soft_hide(W.strike); soft_hide(W.arrow); soft_hide(W.marker); soft_hide(W.arc)
  if not soft_set(W.delta, { text = "" }) then soft_hide(W.delta) end
  if not soft_set(W.age, { text = glyco.fmt_age(nil), text_color = C.muted }) then soft_hide(W.age) end
end

-- Data -----------------------------------------------------------------------
local sys = {}      -- latest raw values from data sources
local clock = {}    -- hour, minute, day, month, wday

local function now_s()
  local t = try(os.time)
  if type(t) == "number" then return t + CLOCK_OFFSET_S end
  return nil
end

-- The six weather fields arrive as six separate callbacks. While an update is in flight, a
-- mix of old and new fields passes the check value about 1 time in 41, so nothing is decoded
-- from `wraw` directly: the callbacks only mark it dirty, and a short timer copies it to
-- `stable` once no callback has arrived for SETTLE_TICKS seconds. refresh() decodes `stable`
-- only, and the tracker only ever sees settled readings. Limit: a field delivered more than
-- SETTLE_TICKS seconds after the others can still be decoded as a mix (1 in 41), until the
-- late callback makes the data dirty again and the next settle replaces it.
local SETTLE_MS = 1000
local SETTLE_TICKS = 2
local wraw = {}      -- latest raw weather data source values (may be mid-update)
local stable = {}    -- last settled copy of wraw
local dirty, quiet = false, 0
local tracker = weather.new_tracker()

local function read_reading()
  if SOURCE == "weather" then
    local reading = weather.decode(stable, now_s())
    return tracker:update(reading, now_s())  -- adds the delta (ADR-15)
  end
  for _, path in ipairs(DATA_PATHS) do
    local f = io.open(path, "r")
    if f then
      local text = f:read(4096)
      f:close()
      if text then return glyco.parse(text) end
    end
  end
  return nil
end

local function update_clock()
  local t = try(os.time)
  if type(t) == "number" then
    local d = try(os.date, "*t", t)
    if d then
      clock.hour, clock.minute, clock.day, clock.month, clock.wday = d.hour, d.min, d.day, d.month, d.wday
    end
  end
  set(W.time, { text = layout.fmt_time(clock.hour, clock.minute) })
  set(W.date, { text = layout.fmt_date(clock.wday, clock.day, clock.month, glyco.SETTINGS.lang) })
end

local function refresh()
  local ok = pcall(function()
    local reading = read_reading()
    local sdata = {
      steps = layout.steps_from_raw(sys.steps),
      sleep_min = layout.sleep_minutes_from_raw(sys.sleep, SLEEP_RAW_UNIT),
      battery = layout.battery_from_raw(sys.battery),
    }
    local v = glyco.view(reading, now_s(), sdata)
    v.stats.battery_icon = layout.battery_icon(sdata.battery)
    draw_view(v)
  end)
  if not ok then pcall(fallback_view) end
end

-- Data sources. Names come from MiBand8Pro/dataman_dataSrc_list.txt; whether each one fires
-- on the 9 Pro, and in which unit, is unverified (hypothesis).
local function sub(name, cb)
  try(dataman.subscribe, name, root, function(_, value) pcall(cb, value) end)
end
if SOURCE == "weather" then
  for key, name in pairs(weather.SOURCES) do
    sub(name, function(v) wraw[key] = v; dirty = true; quiet = 0 end)
  end
end
sub("timeHour", function(v) clock.hour = v; pcall(update_clock) end)
sub("timeMinute", function(v) clock.minute = v; pcall(update_clock) end)
sub("healthStepCount", function(v) sys.steps = v; refresh() end)
sub("healthSleepDuration", function(v) sys.sleep = v; refresh() end)
sub("systemStatusBattery", function(v) sys.battery = v; refresh() end)

pcall(update_clock)
refresh()
local timer = lvgl.Timer { period = REFRESH_MS, cb = function() pcall(update_clock); refresh() end }

-- Settle timer: after SETTLE_TICKS quiet seconds the fields are copied and rendered.
local settle_timer = lvgl.Timer { period = SETTLE_MS, cb = function()
  if not dirty then return end
  quiet = quiet + 1
  if quiet >= SETTLE_TICKS then
    dirty = false
    stable = {}
    for k, v in pairs(wraw) do stable[k] = v end
    refresh()
  end
end }

pageOnPause = function() try(timer.pause, timer); try(settle_timer.pause, settle_timer) end
pageOnResume = function()
  pcall(update_clock); refresh()
  try(timer.resume, timer); try(settle_timer.resume, settle_timer)
end
