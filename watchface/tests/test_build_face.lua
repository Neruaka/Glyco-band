-- Tests of tools/build-face.sh with a fake compiler and wslpath: the compiler must run from a
-- copy without adb. Run from watchface/.
package.path = "./src/?.lua;./tests/?.lua;" .. package.path
local T = require("lib")
local eq, test = T.eq, T.test

local tmp = os.tmpname(); os.remove(tmp)
assert(os.execute("mkdir -p '" .. tmp .. "/ef' '" .. tmp .. "/proj' '" .. tmp .. "/bin'"))
local function write(path, text) local f = io.open(path, "w"); f:write(text); f:close() end
local function read(path)
  local f = io.open(path); if not f then return "" end
  local s = f:read("a"); f:close(); return s
end

write(tmp .. "/bin/wslpath", '#!/bin/sh\necho "$2"\n')
-- Behaves like the real one: uploads only when adb.exe sits next to it.
write(tmp .. "/ef/Compiler.exe", [[#!/bin/sh
here="$(dirname "$0")"
echo "$here" > "$3/ran-from"
ls "$here" > "$3/siblings"
echo x > "$3/$4"
echo "No Errors"
if [ -f "$here/adb.exe" ] || [ -n "$FAKE_UPLOAD" ]; then echo "Upload is complete"
else echo "adb util is missing, skipping to upload into emulator."; fi
]])
for _, n in ipairs({ "adb.exe", "AdbWinApi.dll", "AdbWinUsbApi.dll", "DeviceInfo.db", "setting.xml" }) do
  write(tmp .. "/ef/" .. n, "x")
end
write(tmp .. "/proj/P.fprj", "<FaceProject/>")
assert(os.execute("chmod +x '" .. tmp .. "/bin/wslpath' '" .. tmp .. "/ef/Compiler.exe'"))

local function build(extra)
  local ok = os.execute(extra .. " PATH='" .. tmp .. "/bin':\"$PATH\" EASYFACE_COMPILER='" .. tmp ..
    "/ef/Compiler.exe' tools/build-face.sh '" .. tmp .. "/proj' '" .. tmp .. "/out/a.face' >'" .. tmp .. "/log' 2>&1")
  return ok == true or ok == 0
end

test("compiles from a temporary copy without adb", function()
  eq(build(""), true, read(tmp .. "/log"))
  local siblings = read(tmp .. "/out/siblings"):lower()
  eq(siblings:find("adb", 1, true), nil)
  eq(siblings:find("deviceinfo.db", 1, true) ~= nil, true)
  local ran = read(tmp .. "/out/ran-from"):gsub("%s+$", "")
  eq(ran ~= tmp .. "/ef", true)
  eq(io.open(ran .. "/Compiler.exe"), nil, "copy removed")
  eq(read(tmp .. "/ef/adb.exe"), "x", "install untouched")
end)

test("fails if the compiler still uploads", function()
  eq(build("FAKE_UPLOAD=1"), false)
end)

os.execute("rm -rf '" .. tmp .. "'")
T.finish()
