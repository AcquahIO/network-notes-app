import test from 'node:test'
import assert from 'node:assert/strict'
import { handle } from './index.js'

const env = {
  OPENAI_API_KEY: 'test-only', ACCESS_TOKEN: 'x'.repeat(40),
  TEXT_MODEL: 'text-model', TRANSCRIPTION_MODEL: 'audio-model',
  AI_LIMIT: { limit: async () => ({ success: true }) }
}
const text = { language: 'en', excerpts: ['A planning meeting.'], question: 'What was this?' }
function request(path, data = text, headers = {}) {
  const audio = Buffer.isBuffer(data)
  const body = audio ? data : JSON.stringify(data)
  return new Request('https://example.test/' + path, { method: 'POST', body, headers: {
    Authorization: 'Bearer ' + env.ACCESS_TOKEN,
    'Content-Type': audio ? 'audio/mp4' : 'application/json',
    'Content-Length': String(Buffer.byteLength(body)), ...headers
  } })
}

test('health is local and every AI route fails closed before any upstream call', async () => {
  let calls = 0
  const send = () => { calls++ }
  const health = await handle(new Request('https://example.test/health'), env, send)
  assert.equal(health.status, 200)
  for (const route of ['transcribe', 'summary', 'chat']) {
    assert.equal((await handle(request(route), {}, send)).status, 503)
    assert.equal((await handle(request(route, text, { Authorization: 'Bearer bad' }), env, send)).status, 401)
  }
  assert.equal((await handle(request('chat', { ...text, question: '' }), env, send)).status, 400)
  assert.equal((await handle(request('summary', { excerpts: [] }), env, send)).status, 400)
  assert.equal((await handle(request('transcribe', Buffer.from('bad')), env, send)).status, 400)
  assert.equal((await handle(request('chat', text, { 'Content-Length': '320001' }), env, send)).status, 413)
  assert.equal((await handle(request('summary'), { ...env, AI_LIMIT: { limit: () => ({ success: false }) } }, send)).status, 429)
  assert.equal(calls, 0)
})

test('audio forwards only clip and server-selected model, returning text', async () => {
  const bytes = Buffer.from('0000ftypExample')
  const response = await handle(request('transcribe', bytes), env, async (url, options) => {
    assert.equal(url, 'https://api.openai.com/v1/audio/transcriptions')
    assert.equal(options.headers.Authorization, 'Bearer test-only')
    assert.deepEqual([...options.body.keys()], ['file', 'model'])
    assert.equal(options.body.get('model'), env.TRANSCRIPTION_MODEL)
    assert.deepEqual(Buffer.from(await options.body.get('file').arrayBuffer()), bytes)
    return Response.json({ text: 'hello', internal: 'hidden' })
  })
  assert.deepEqual(await response.json(), { text: 'hello' })
  assert.match(response.headers.get('cache-control'), /no-store/)
})

for (const route of ['chat', 'summary']) {
  test(route + ' uses strict structured output, strips extra inputs and disables storage', async () => {
    const result = route === 'chat' ? { answer: 'A meeting', sources: [0] } :
      { short_summary: 'A meeting', detailed_summary: 'A planning meeting', highlights_json: [], key_points_json: [], action_items_json: [] }
    const response = await handle(request(route, { ...text, model: 'ignored', photo: 'hidden', userId: 'hidden' }), env,
      async (url, options) => {
        assert.equal(url, 'https://api.openai.com/v1/responses')
        const body = JSON.parse(options.body)
        assert.equal(body.store, false)
        assert.equal(body.model, env.TEXT_MODEL)
        assert.equal(body.text.format.strict, true)
        assert.ok(!body.input.includes('hidden'))
        assert.equal(JSON.parse(body.input).question, route === 'chat' ? text.question : undefined)
        return Response.json({ status: 'completed', output: [{ content: [{ type: 'output_text', text: JSON.stringify(result) }] }] })
      })
    assert.deepEqual(await response.json(), result)
  })
}

test('upstream errors and incomplete responses never become fake notes or expose secrets', async () => {
  for (const upstream of [new Response('secret', { status: 500 }), Response.json({ status: 'incomplete' })]) {
    const response = await handle(request('summary'), env, async () => upstream)
    assert.equal(response.status, 502)
    assert.ok(!(await response.text()).includes('secret'))
  }
})
