const test = require('node:test')
const assert = require('node:assert')
const g = require('../src/common/glyco.js')

const good = { v: 1, sgv: 142, trend: 'Flat', delta: -3, ts: 1764512345000, unit: 'mgdl' }

test('accepts a valid v1 message (string)', () => {
  const r = g.parseMessage(JSON.stringify(good))
  assert.strictEqual(r.ok, true)
  assert.strictEqual(r.msg.sgv, 142)
  assert.deepStrictEqual(JSON.parse(r.text), good)
})

test('accepts a valid v1 message (object)', () => {
  assert.strictEqual(g.parseMessage(good).ok, true)
})

test('accepts bounds 20 and 600', () => {
  assert.strictEqual(g.parseMessage({ ...good, sgv: 20 }).ok, true)
  assert.strictEqual(g.parseMessage({ ...good, sgv: 600 }).ok, true)
})

test('rejects out of range sgv', () => {
  assert.strictEqual(g.parseMessage({ ...good, sgv: 19 }).ok, false)
  assert.strictEqual(g.parseMessage({ ...good, sgv: 601 }).ok, false)
})

test('rejects non numeric or non finite sgv', () => {
  assert.strictEqual(g.parseMessage({ ...good, sgv: '142' }).ok, false)
  assert.strictEqual(g.parseMessage({ ...good, sgv: null }).ok, false)
  assert.strictEqual(g.parseMessage({ ...good, sgv: NaN }).ok, false)
  assert.strictEqual(g.parseMessage('{"v":1,"sgv":1e999,"ts":5}').ok, false)
})

test('rejects wrong or missing v', () => {
  assert.strictEqual(g.parseMessage({ ...good, v: 2 }).ok, false)
  const { v, ...nov } = good
  assert.strictEqual(g.parseMessage(nov).ok, false)
})

test('rejects missing or invalid ts', () => {
  const { ts, ...nots } = good
  assert.strictEqual(g.parseMessage(nots).ok, false)
  assert.strictEqual(g.parseMessage({ ...good, ts: 0 }).ok, false)
  assert.strictEqual(g.parseMessage({ ...good, ts: 'x' }).ok, false)
})

test('rejects garbage', () => {
  for (const x of ['', 'not json', '[]', 'null', '42', undefined, null, 7, []]) {
    assert.strictEqual(g.parseMessage(x).ok, false, String(x))
  }
})

test('paths and summary', () => {
  assert.strictEqual(g.pathOf(g.SCHEMES[0], g.DATA_NAME), 'internal://files/glyco.json')
  assert.strictEqual(
    g.summarize([{ id: 'files', ok: true }, { id: 'tmp', ok: false, code: 300 }]),
    'files:ok tmp:ERR300'
  )
})

test('clock format', () => {
  assert.match(g.formatClock(0), /^\d\d:\d\d:\d\d$/)
})
