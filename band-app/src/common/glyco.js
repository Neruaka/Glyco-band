// Pure logic, no platform API: testable with node.

var SGV_MIN = 20
var SGV_MAX = 600
var MARKER_TEXT = 'GLYCO_MARKER_42'
var MARKER_NAME = 'glyco_marker.txt'
var DATA_NAME = 'glyco.json'
var TMP_NAME = 'glyco.tmp'
// First entry is the real target; the others are spike mirrors.
var SCHEMES = [
  { id: 'files', base: 'internal://files/' },
  { id: 'mass', base: 'internal://mass/' },
  { id: 'cache', base: 'internal://cache/' },
  { id: 'tmp', base: 'internal://tmp/' }
]

function parseMessage(raw) {
  var obj = raw
  if (typeof raw === 'string') {
    try {
      obj = JSON.parse(raw)
    } catch (e) {
      return { ok: false, reason: 'bad json' }
    }
  }
  if (obj === null || typeof obj !== 'object' || Array.isArray(obj)) {
    return { ok: false, reason: 'not an object' }
  }
  if (obj.v !== 1) return { ok: false, reason: 'bad v' }
  if (typeof obj.sgv !== 'number' || !isFinite(obj.sgv) || obj.sgv < SGV_MIN || obj.sgv > SGV_MAX) {
    return { ok: false, reason: 'bad sgv' }
  }
  if (typeof obj.ts !== 'number' || !isFinite(obj.ts) || obj.ts <= 0) {
    return { ok: false, reason: 'bad ts' }
  }
  return { ok: true, msg: obj, text: JSON.stringify(obj) }
}

function pad2(n) {
  return n < 10 ? '0' + n : '' + n
}

function formatClock(ms) {
  var d = new Date(ms)
  return pad2(d.getHours()) + ':' + pad2(d.getMinutes()) + ':' + pad2(d.getSeconds())
}

function pathOf(scheme, name) {
  return scheme.base + name
}

// results: [{id, ok, code}] -> "files:ok mass:ERR300"
function summarize(results) {
  var parts = []
  for (var i = 0; i < results.length; i++) {
    var r = results[i]
    parts.push(r.id + ':' + (r.ok ? 'ok' : 'ERR' + r.code))
  }
  return parts.join(' ')
}

module.exports = {
  SGV_MIN: SGV_MIN,
  SGV_MAX: SGV_MAX,
  MARKER_TEXT: MARKER_TEXT,
  MARKER_NAME: MARKER_NAME,
  DATA_NAME: DATA_NAME,
  TMP_NAME: TMP_NAME,
  SCHEMES: SCHEMES,
  parseMessage: parseMessage,
  formatClock: formatClock,
  pathOf: pathOf,
  summarize: summarize
}
