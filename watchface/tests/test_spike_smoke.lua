-- Runs the spike face (main.lua) against a fake lvgl, fake dataman and fake io.popen.
package.path = "./src/?.lua;./tests/?.lua;" .. package.path
local T = require("lib")
local eq, test = T.eq, T.test

local canned = {
  ["ls /bin"] = "sh\nls\nps\n",
  ["uname -a"] = "NuttX 12.0 fake\n",
  ["ps"] = "PID  NAME\n1 init\n",
  ["help"] = "help ls cat\n",
  ["ls -R /data/app"] = "/data/app:\nWatchDripXiaomi\n\n/data/app/WatchDripXiaomi:\nmanifest.json\n",
  ["ls -R /data/quickapp"] = "",
  ["ls /"] = "data\nbin\n", ["ls /data"] = "app\n",
  ["ls -l /data/app/WatchDripXiaomi"] = "-rw-r--r-- 12 manifest.json\n",
}
local real_popen = io.popen
local real_open = io.open
local ran = {}
local removed = {}
local real_remove = os.remove
os.remove = function(p) removed[#removed + 1] = p; return true end
io.popen = function(cmd)
  ran[#ran + 1] = cmd
  local out = canned[cmd]
  if out == nil then return nil, "no such command" end
  local pos = 1
  return { read = function(_, n) local r = out:sub(pos, pos + n - 1); pos = pos + #r; return r end,
           close = function() return true, "exit", 0 end }
end
io.open = function(path, mode)
  if path == "/data/app/WatchDripXiaomi/manifest.json" then
    return { read = function() return '{"package":"x","minPlatformVersion":1200}' end, close = function() end }
  end
  return real_open(path, mode)
end

local label
local timers = {}
local function obj(props)
  local o = { props = props or {} }
  return setmetatable(o, { __index = function(t, k)
    if k == "set" then return function(self, p) for kk, v in pairs(p) do self.props[kk] = v end end end
    return function() end
  end })
end
package.loaded.lvgl = {
  Object = function(_, p) return obj(p) end,
  Label = function(_, p) label = obj(p); return label end,
  Timer = function(p) local t = obj(p); timers[#timers + 1] = t; return t end,
  Font = function() return {} end, HOR_RES = function() return 336 end, VER_RES = function() return 480 end,
  OPA = function(x) return x end, FLAG = {}, ALIGN = {},
}
local subs = {}
package.loaded.dataman = { subscribe = function(name, _, cb) subs[name] = cb end }
_G.SCRIPT_PATH = "/fake/path/"

test("spike face builds and shows three pages", function()
  dofile("src/main.lua")
  local t1 = label.props.text
  eq(t1:find("p1/3", 1, true) ~= nil, true)
  timers[1].props.cb()
  local t2 = label.props.text
  eq(t2:find("p2/3", 1, true) ~= nil, true)
  eq(t2:find("NuttX", 1, true) ~= nil, true); eq(t2:find("minPlatformVersion", 1, true) ~= nil, true)
  eq(t2:find("WatchDripXiaomi", 1, true) ~= nil, true)
  subs.weatherCurrentTemperature(nil, 21)
  timers[1].props.cb()
  local t3 = label.props.text
  eq(t3:find("p3/3", 1, true) ~= nil, true)
  eq(t3:find("Temperature=21", 1, true) ~= nil, true); eq(t3:find("Humidity=nil", 1, true) ~= nil, true)
  timers[1].props.cb()
  eq(label.props.text:find("p1/3", 1, true) ~= nil, true)
  pageOnPause(); pageOnResume()
end)
test("only the leftover file is removed, and tmp status is shown", function()
  eq(#removed, 1); eq(removed[1], "/data/glyco_probe.tmp")
  timers = {}
  dofile("src/main.lua")
  eq(label.props.text:find("tmp: was present", 1, true) ~= nil, true)
end)

test("a hostile directory name never reaches a shell command", function()
  canned["ls -R /data/app"] = "/data/app:\nwatchdrip;touch_x\n"
  ran = {}
  dofile("src/main.lua")
  for _, c in ipairs(ran) do eq(c:find(";", 1, true), nil, c) end
  eq(label.props.text ~= nil, true)
  local ls_l = false
  for _, c in ipairs(ran) do if c:find("^ls %-l") then ls_l = true end end
  eq(ls_l, false)
end)

io.popen, io.open, os.remove = real_popen, real_open, real_remove
T.finish()
