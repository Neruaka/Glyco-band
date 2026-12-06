-- Tests of tools/make-mwz.sh and tools/check-mwz.py. Run from watchface/.
package.path = "./src/?.lua;./tests/?.lua;" .. package.path
local T = require("lib")
local eq, test = T.eq, T.test

local tmp = os.tmpname(); os.remove(tmp); os.execute("mkdir -p '" .. tmp .. "'")
local function sh(cmd)
  local ok, how, code = os.execute(cmd .. " >'" .. tmp .. "/out.txt' 2>&1")
  local f = io.open(tmp .. "/out.txt"); local out = f:read("a"); f:close()
  return (ok == true or ok == 0), out
end
local function write(path, bytes) local f = io.open(path, "wb"); f:write(bytes); f:close() end

write(tmp .. "/Fake.face", "\x5A\xA5\x34\x12" .. string.rep("\0", 0x24) .. "123456789\0\0\0" .. string.rep("x", 200))
write(tmp .. "/bad.face", "not a face")
write(tmp .. "/p.png", "png")

test("make-mwz builds an archive that passes", function()
  local ok, out = sh("tools/make-mwz.sh '" .. tmp .. "/Fake.face' '" .. tmp .. "/out/Fake.zip'")
  eq(ok, true, out); eq(out:find("created:", 1, true) ~= nil, true); eq(out:find("PASS", 1, true) ~= nil, true)
  local ok2, out2 = sh("python3 -I tools/check-mwz.py '" .. tmp .. "/out/Fake.zip'")
  eq(ok2, true); eq(out2:find("PASS", 1, true) ~= nil, true)
end)
test("preview option is included", function()
  local ok = sh("tools/make-mwz.sh --preview '" .. tmp .. "/p.png' '" .. tmp .. "/Fake.face' '" .. tmp .. "/o2.zip'")
  eq(ok, true)
  local _, listing = sh("python3 -I -c \"import zipfile,sys;print(zipfile.ZipFile(sys.argv[1]).namelist())\" '" .. tmp .. "/o2.zip'")
  eq(listing:find("preview/preview.png", 1, true) ~= nil, true)
end)
test("zip with .face and .info at the root fails the check", function()
  sh("python3 -I -c \"import zipfile,sys;z=zipfile.ZipFile(sys.argv[1],'w');z.writestr('x.face',b'a');z.writestr('x.info',b'b')\" '" .. tmp .. "/bad.zip'")
  local ok, out = sh("python3 -I tools/check-mwz.py '" .. tmp .. "/bad.zip'")
  eq(ok, false); eq(out:find("FAIL", 1, true) ~= nil, true)
end)
test("zip without a .bin fails the check", function()
  sh("python3 -I -c \"import zipfile,sys;z=zipfile.ZipFile(sys.argv[1],'w');z.writestr('preview/',b'');z.writestr('resources/manifest.xml',b'<a/>');z.writestr('uidmap.map',b'')\" '" .. tmp .. "/nobin.zip'")
  local ok, out = sh("python3 -I tools/check-mwz.py '" .. tmp .. "/nobin.zip'")
  eq(ok, false); eq(out:find("FAIL", 1, true) ~= nil, true)
end)
test("non-zip and bad inputs are refused", function()
  local ok = sh("python3 -I tools/check-mwz.py '" .. tmp .. "/bad.face'"); eq(ok, false)
  ok = sh("tools/make-mwz.sh '" .. tmp .. "/bad.face' '" .. tmp .. "/b.zip'"); eq(ok, false)
  ok = sh("tools/make-mwz.sh '" .. tmp .. "/missing.face'"); eq(ok, false)
  ok = sh("tools/make-mwz.sh"); eq(ok, false)
end)

os.execute("rm -rf '" .. tmp .. "'")
T.finish()
