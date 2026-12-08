-- Tests of tools/stage-face.sh (staged on a copy, so dist/ is not touched). Run from watchface/.
package.path = "./src/?.lua;./tests/?.lua;" .. package.path
local T = require("lib")
local eq, test = T.eq, T.test

local tmp = os.tmpname(); os.remove(tmp)
assert(os.execute("mkdir -p '" .. tmp .. "/watchface' && cp -r src assets tools '" .. tmp .. "/watchface/'"))

local function read(path)
  local f = io.open(path, "rb")
  if not f then return nil end
  local s = f:read("a"); f:close()
  return s
end
local function stage(face, name)
  assert(os.execute("'" .. tmp .. "/watchface/tools/stage-face.sh' --face=" .. face .. " " ..
    (face == "spike" and "'" .. tmp .. "/x.rpk' p 1 1" or "") .. " >/dev/null"))
  local dir = tmp .. "/dist/watchface-" .. face .. "/" .. name
  return dir, read(dir .. "/" .. name .. ".fprj")
end

test("orbit has a sleep tap zone above the Lua widget", function()
  local dir, fprj = stage("orbit", "GlycoOrbit")
  local lua_at = fprj:find('Shape="34"', 1, true)
  local btn_at = fprj:find('<Widget Shape="30" Name="btn_[sleep]_RGBA" X="120" Y="398" Width="96" Height="72" ' ..
    'Alpha="255" Visible_Src="0" Bitmap="btn_sleep.png" />', 1, true)
  eq(lua_at ~= nil and btn_at ~= nil and btn_at > lua_at, true)
  local png = read(dir .. "/images/btn_sleep.png")
  eq(png ~= nil, true)
  local w, h, depth, color = string.unpack(">I4I4BB", png, 17)
  eq(w, 96); eq(h, 72); eq(depth, 8); eq(color, 6, "RGBA")
end)

test("the image is fully transparent", function()
  local ok = os.execute([[python3 -I -c '
import sys, zlib, struct
d = open(sys.argv[1], "rb").read(); i = 8; idat = b""
while i < len(d):
    n = struct.unpack(">I", d[i:i+4])[0]
    if d[i+4:i+8] == b"IDAT": idat += d[i+8:i+8+n]
    i += n + 12
raw = zlib.decompress(idat)
sys.exit(0 if raw == bytes(72 * (1 + 96 * 4)) else 1)
' tools/btn_sleep.png]])
  eq(ok == true or ok == 0, true)
end)

test("other faces have no tap zone", function()
  io.open(tmp .. "/x.rpk", "w"):close()
  for face, name in pairs({ spike = "GlycoSpike", probe4 = "GlycoProbe4", probe5 = "GlycoProbe5" }) do
    local dir, fprj = stage(face, name)
    eq(fprj:find("btn_", 1, true), nil, face)
    eq(read(dir .. "/images/btn_sleep.png"), nil, face)
  end
end)

os.execute("rm -rf '" .. tmp .. "'")
T.finish()
