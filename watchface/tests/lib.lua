-- Minimal assertion framework.
local L = { passed = 0, failed = 0, current = "" }

function L.test(name, fn)
  L.current = name
  local ok, err = pcall(fn)
  if not ok then
    L.failed = L.failed + 1
    print("FAIL " .. name .. ": " .. tostring(err))
  end
end

function L.eq(actual, expected, msg)
  if actual == expected then
    L.passed = L.passed + 1
  else
    L.failed = L.failed + 1
    print(string.format("FAIL %s%s: expected %s, got %s", L.current,
      msg and (" (" .. msg .. ")") or "", tostring(expected), tostring(actual)))
  end
end

function L.near(actual, expected, eps, msg)
  if type(actual) == "number" and math.abs(actual - expected) <= (eps or 1e-9) then
    L.passed = L.passed + 1
  else
    L.failed = L.failed + 1
    print(string.format("FAIL %s%s: expected ~%s, got %s", L.current,
      msg and (" (" .. msg .. ")") or "", tostring(expected), tostring(actual)))
  end
end

function L.finish()
  print(string.format("%d assertions passed, %d failed", L.passed, L.failed))
  os.exit(L.failed == 0 and 0 or 1)
end

return L
