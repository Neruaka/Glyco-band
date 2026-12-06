-- Freezes the geometry of the time, the glucose value and the ring (design spec, validated
-- on the band). Change these numbers only on an explicit design decision.
package.path = "./src/?.lua;./tests/?.lua;" .. package.path
local T = require("lib")
local L = require("layout")
local g = require("glyco")
local eq, test = T.eq, T.test

test("ring geometry is frozen", function()
  eq(L.CENTER_X, 168); eq(L.CENTER_Y, 262); eq(L.RADIUS, 104); eq(L.RING_STROKE, 10)
  eq(L.MARKER_R, 11); eq(L.MARKER_STROKE, 4)
  eq(L.RING_STATIC.x, 54); eq(L.RING_STATIC.y, 148)
  local expected = { [135] = { 94, 336 }, [180] = { 64, 262 }, [270] = { 168, 158 }, [360] = { 272, 262 }, [405] = { 242, 336 } }
  for a, xy in pairs(expected) do
    local x, y = L.marker_xy(a); eq(x, xy[1], "x@" .. a); eq(y, xy[2], "y@" .. a)
  end
  local s, e = L.arc_angles(0); eq(s, 135); eq(e, 135)
  s, e = L.arc_angles(0.5); eq(e, 270); s, e = L.arc_angles(1); eq(e, 45)
  eq(g.ring_angle(0), 135); eq(g.ring_angle(1), 405)
  eq(g.ring_fraction(70), 0.15); eq(math.abs(g.ring_fraction(180) - 0.65) < 1e-9, true)
  eq(math.abs(g.ring_fraction(250) - 0.85) < 1e-9, true)
end)

test("time and value placement are frozen", function()
  eq(L.TIME.baseline, 92); eq(L.TIME.size, 64)
  eq(L.VALUE.baseline, 282); eq(L.VALUE.size, 78)
  eq(L.label_top(92, 64), 31); eq(L.label_top(282, 78), 208)
  eq(L.STRIKE_H, 4); eq(L.STRIKE_PAD, 16); eq(L.STRIKE_MIN, 140)
  eq(L.strike_width(100), 140); eq(L.strike_width(200), 216)
  eq(L.ARROW_W, 22); eq(L.ARROW_GAP, 6)
  eq(L.fmt_time(7, 5), "07:05")
end)

test("value colors and ring thresholds are frozen", function()
  eq(g.COLORS.in_range, "#5EE6B4"); eq(g.COLORS.high, "#FFB547"); eq(g.COLORS.very_high, "#FF7A45")
  eq(g.COLORS.low, "#FF5A6E"); eq(g.COLORS.stale, "#6B7680"); eq(g.COLORS.ink, "#F2F5F7")
  eq(g.SETTINGS.low, 70); eq(g.SETTINGS.high, 180); eq(g.SETTINGS.very_high, 250)
end)

T.finish()
