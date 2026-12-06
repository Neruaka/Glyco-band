package.path = "./src/?.lua;./tests/?.lua;" .. package.path
local T = require("lib")
local eq, test = T.eq, T.test
local label, timers, subs = nil, {}, {}
local function obj(props)
  return setmetatable({ props = props or {} }, { __index = function(t, k)
    if k == "set" then return function(self, p) for kk, v in pairs(p) do self.props[kk] = v end end end
    return function() end end })
end
package.loaded.lvgl = {
  Object = function(_, p) return obj(p) end, Label = function(_, p) label = obj(p); return label end,
  Timer = function(p) local t = obj(p); timers[#timers + 1] = t; return t end,
  Font = function() return {} end, HOR_RES = function() return 336 end, VER_RES = function() return 480 end,
  OPA = function(x) return x end, FLAG = {}, ALIGN = {},
}
package.loaded.dataman = { subscribe = function(name, _, cb) subs[name] = cb end }
test("probe5 shows raw, scaled and expected values on two pages", function()
  dofile("src/probe5.lua")
  eq(label.props.text:find("Temp nil exp=7", 1, true) ~= nil, true)
  subs.weatherCurrentTemperature(nil, 7 * 256)
  subs.weatherCurrentPressure(nil, 265728)
  subs.healthStepCount(nil, 3840)
  timers[1].props.cb(); eq(label.props.text:find("page 2/2", 1, true) ~= nil, true)
  eq(label.props.text:find("STEPS 3840 15", 1, true) ~= nil, true)
  eq(label.props.text:find("SLEEP nil", 1, true) ~= nil, true)
  timers[1].props.cb()
  eq(label.props.text:find("Temp 1792 7 exp=7", 1, true) ~= nil, true)
  eq(label.props.text:find("Press 265728 1038 exp=1013|101300", 1, true) ~= nil, true)
  pageOnPause(); pageOnResume()
end)
T.finish()
