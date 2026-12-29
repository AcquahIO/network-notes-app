import { Miniflare, Response, convertV4MiniflareOptions } from 'miniflare'
import { readFileSync } from 'node:fs'
import { execFile } from 'node:child_process'
import { promisify } from 'node:util'
import assert from 'node:assert/strict'

const config = JSON.parse(readFileSync('wrangler.jsonc'))
let calls = 0
const mf = new Miniflare(convertV4MiniflareOptions({
  cf: false,
  host: '127.0.0.1',
  workers: [{
    name: 'notes',
    modules: true,
    scriptPath: config.main,
    compatibilityDate: config.compatibility_date,
    bindings: { ...config.vars, OPENAI_API_KEY: 'test-only', ACCESS_TOKEN: 'x'.repeat(40) },
    ratelimits: { AI_LIMIT: config.ratelimits[0] },
    outboundService: async request => {
      calls++
      assert.equal(request.headers.get('Authorization'), 'Bearer test-only')
      if (request.url.endsWith('/audio/transcriptions')) {
        const form = await request.formData()
        assert.ok(form.get('file').size > 100)
        return Response.json({ text: 'Test meeting' })
      }
      const data = await request.json()
      assert.equal(data.store, false)
      assert.ok(!data.input.includes('private title'))
      const value = data.text.format.name === 'summary'
        ? { short_summary: 'A meeting', detailed_summary: 'Test meeting', key_points_json: [], highlights_json: [], action_items_json: [] }
        : { answer: 'A meeting', sources: [1, 99, 1] }
      return Response.json({ status: 'completed', output: [{ content: [{ type: 'output_text', text: JSON.stringify(value) }] }] })
    }
  }]
}))
try {
  const url = await mf.ready
  const { stdout } = await promisify(execFile)(process.argv[2], [url.href])
  assert.equal(calls, 4)
  console.log(stdout.trim())
} finally { await mf.dispose() }
