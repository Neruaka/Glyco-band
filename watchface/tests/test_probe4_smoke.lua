package.path = "./src/?.lua;./tests/?.lua;" .. package.path
local T = require("lib")
local eq, test = T.eq, T.test
local label, timers, subs, removed = nil, {}, {}, {}
local real_remove = os.remove
os.remove = function(p) removed[#removed + 1] = p; return nil, "No such file" end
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
test("probe4 renders raw values, decoding and removes only the leftover file", function()
  dofile("src/probe4.lua")
  eq(#removed, 1); eq(removed[1], "/data/glyco_probe.tmp")
  eq(label.props.text:find("reject: missing aqi", 1, true) ~= nil, true)
  subs.weatherCurrentAirQualityIndex(nil, 66 * 256)
  timers[1].props.cb()
  eq(label.props.text:find("aqi=16896", 1, true) ~= nil, true)
  eq(label.props.text:find("rm tmp:", 1, true) ~= nil, true)
  pageOnPause(); pageOnResume()
end)
os.remove = real_remove
T.finish()
