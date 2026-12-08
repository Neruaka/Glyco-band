package.path = "./src/?.lua;./tests/?.lua;" .. package.path
local T = require("lib")
local L = require("layout")
local eq, test = T.eq, T.test

test("strike width", function()
  eq(L.strike_width(100), 140); eq(L.strike_width(124), 140); eq(L.strike_width(125), 141)
  eq(L.strike_width(200), 216)
end)
test("marker position", function()
  local x, y = L.marker_xy(135); eq(x, 168 - 74); eq(y, 262 + 74)   -- bottom-left
  x, y = L.marker_xy(270); eq(x, 168); eq(y, 262 - 104)             -- top
  x, y = L.marker_xy(405); eq(x, 168 + 74); eq(y, 262 + 74)         -- bottom-right
  x, y = L.marker_xy(360); eq(x, 272); eq(y, 262)                   -- right
end)
test("arc angles", function()
  local s, e = L.arc_angles(0); eq(s, 135); eq(e, 135)
  s, e = L.arc_angles(0.5); eq(e, 270)
  s, e = L.arc_angles(1); eq(e, 45)
  s, e = L.arc_angles(0.15); eq(e, 176)
end)
test("arrow and delta centered", function()
  local a, d = L.arrow_delta_x(30); eq(a, 168 - 29); eq(d, a + 28)
end)
test("battery icon", function()
  eq(L.battery_icon(0), "icon_battery_low"); eq(L.battery_icon(19), "icon_battery_low")
  eq(L.battery_icon(20), "icon_battery_20"); eq(L.battery_icon(39), "icon_battery_20")
  eq(L.battery_icon(40), "icon_battery_40"); eq(L.battery_icon(87), "icon_battery_80")
  eq(L.battery_icon(100), "icon_battery_100"); eq(L.battery_icon(150), "icon_battery_100")
  eq(L.battery_icon(nil), "icon_battery_low"); eq(L.battery_icon(0 / 0), "icon_battery_low")
  for _, p in ipairs({ 0, 20, 40, 60, 80, 100 }) do
    local f = io.open("assets/" .. L.battery_icon(p) .. ".png", "rb")
    eq(f ~= nil, true, "asset " .. p); if f then f:close() end
  end
end)
test("time and date", function()
  eq(L.fmt_time(7, 5), "07:05"); eq(L.fmt_time(nil, 1), "--:--")
  eq(L.fmt_date(2, 30, 11, "fr"), "lun. 30 nov."); eq(L.fmt_date(2, 30, 11, "en"), "Mon 30 Nov")
  eq(L.fmt_date(9, 1, 1, "fr"), ""); eq(L.fmt_date(1, nil, 1, "fr"), "")
end)
test("raw conversions", function()
  eq(L.battery_from_raw(25600), 100); eq(L.battery_from_raw(22272), 87); eq(L.battery_from_raw(87), 87)
  eq(L.battery_from_raw(nil), nil)
  eq(L.steps_from_raw(8412 * 256), 8412); eq(L.steps_from_raw(3840), 15); eq(L.steps_from_raw(-256), nil); eq(L.steps_from_raw(0 / 0), nil)
end)
test("sleep raw is hours * 256", function()
  eq(L.sleep_minutes_from_raw(math.floor(6.9 * 256)), 414)   -- raw 1766: 6 h 54
  eq(L.sleep_minutes_from_raw(7.2 * 256), 432); eq(L.sleep_minutes_from_raw(24 * 256), 1440)
  for _, bad in ipairs({ 0, 1, -256, 24 * 256 + 1, 432 * 256, 0 / 0, math.huge, -math.huge, "1766", true }) do
    eq(L.sleep_minutes_from_raw(bad), nil, tostring(bad))
  end
  eq(L.sleep_minutes_from_raw(nil), nil)
end)
test("label top and text width", function()
  eq(L.label_top(282, 78), 208)
  eq(L.est_text_width("142", 78) > 100, true)
  eq(L.est_text_width("", 78), 0)
end)
test("text size v2 constants and icon x", function()
  eq(L.DATE.baseline, 125); eq(L.DATE.size, 21); eq(L.DATE.bold, true)
  eq(L.AGE.baseline, 356); eq(L.AGE.size, 18); eq(L.AGE.bold, true)
  eq(L.STAT.baseline, 449); eq(L.STAT.size, 22); eq(L.STAT.label_w, 112)
  eq(L.STAT.cols[1], 56); eq(L.STAT.cols[2], 168); eq(L.STAT.cols[3], 280)
  eq(L.ICON_Y, 404)
  eq(L.icon_x(56, 22), 45); eq(L.icon_x(168, 22), 157); eq(L.icon_x(280, 27), 266)
end)
T.finish()
