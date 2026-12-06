-- Checks weather.lua against the vectors shared with the phone-side encoder
-- (android/app/src/test/resources/weather_vectors.json, dummy values, read only).
-- Run from watchface/. Any divergence is reported as a failure, never "fixed" here.
package.path = "./src/?.lua;./tests/?.lua;" .. package.path
local T = require("lib")
local W = require("weather")
local eq, test = T.eq, T.test

local PATH = "../android/app/src/test/resources/weather_vectors.json"

-- Minimal JSON parser: objects, arrays, strings (basic escapes), numbers, true/false/null.
local function parse_json(text)
  local pos = 1
  local function ws() pos = text:find("[^ \t\r\n]", pos) or #text + 1 end
  local value
  local function str()
    local out, i = {}, pos + 1
    while true do
      local c = text:sub(i, i)
      if c == "" then error("unterminated string") end
      if c == '"' then pos = i + 1; return table.concat(out) end
      if c == "\\" then
        local n = text:sub(i + 1, i + 1)
        local map = { n = "\n", t = "\t", r = "\r", ["\\"] = "\\", ['"'] = '"', ["/"] = "/" }
        out[#out + 1] = map[n] or n
        i = i + 2
      else out[#out + 1] = c; i = i + 1 end
    end
  end
  function value()
    ws()
    local c = text:sub(pos, pos)
    if c == "{" then
      local obj = {}
      pos = pos + 1; ws()
      if text:sub(pos, pos) == "}" then pos = pos + 1; return obj end
      while true do
        ws(); local k = str(); ws()
        assert(text:sub(pos, pos) == ":", "expected ':' at " .. pos); pos = pos + 1
        obj[k] = value(); ws()
        local d = text:sub(pos, pos); pos = pos + 1
        if d == "}" then return obj end
        assert(d == ",", "expected ',' at " .. pos)
      end
    elseif c == "[" then
      local arr = {}
      pos = pos + 1; ws()
      if text:sub(pos, pos) == "]" then pos = pos + 1; return arr end
      while true do
        arr[#arr + 1] = value(); ws()
        local d = text:sub(pos, pos); pos = pos + 1
        if d == "]" then return arr end
        assert(d == ",", "expected ',' at " .. pos)
      end
    elseif c == '"' then return str()
    elseif text:sub(pos, pos + 3) == "true" then pos = pos + 4; return true
    elseif text:sub(pos, pos + 4) == "false" then pos = pos + 5; return false
    elseif text:sub(pos, pos + 3) == "null" then pos = pos + 4; return nil
    else
      local num = text:match("^-?%d+%.?%d*[eE]?[+-]?%d*", pos)
      assert(num and #num > 0, "bad json at " .. pos)
      pos = pos + #num
      return tonumber(num)
    end
  end
  local v = value(); ws()
  assert(pos > #text, "trailing data")
  return v
end

local f = assert(io.open(PATH, "rb"), "cannot open " .. PATH)
local data = parse_json(f:read("a")); f:close()

test("vector file has the expected shape", function()
  eq(type(data.vectors), "table"); eq(#data.vectors >= 23, true)
end)

local KNOWN = { DoubleDown = 1, SingleDown = 1, FortyFiveDown = 1, Flat = 1, FortyFiveUp = 1, SingleUp = 1, DoubleUp = 1 }

for _, v in ipairs(data.vectors) do
  test("vector: " .. v.name, function()
    -- the raw values on the band are value * 256 (both sides must agree)
    local raw = {}
    for key, source in pairs(W.SOURCES) do
      eq(v.expected_raw_on_band[source], v.band_values[source] * 256, "raw " .. source)
      raw[key] = v.expected_raw_on_band[source]
    end
    -- the band keeps the reading to the minute, glucose clamped to 40..400
    local ts_min_ms = math.floor(v.ts_ms / 60000) * 60000
    local now = math.floor(ts_min_ms / 1000) + 120
    local r, why = W.decode(raw, now)
    if v.no_data then
      -- special xDrip+ codes are sent as AQI 0: the band must show no data
      eq(r, nil, "no data vector must not decode"); eq(why, "no reading")
      eq(raw.aqi, 0)
      return
    end
    eq(r ~= nil, true, "decoded (" .. tostring(why) .. ")")
    if r then
      eq(r.sgv, math.max(40, math.min(400, v.sgv)), "sgv")
      eq(r.trend, KNOWN[v.trend] and v.trend or nil, "trend")
      eq(r.ts, ts_min_ms, "ts")
    end
  end)
end

T.finish()
