import assert from 'node:assert/strict';
import { test } from 'node:test';
import { once } from 'node:events';
import { createJudgeServer } from './server.mjs';

const build = { balls: [{ radius: 1, squash: 1, offset: [0, 0] }], decorations: [], palette: 0, yaw: 0, height: 2 };
const input = {
  schema_version: 1,
  contestants: Array.from({ length: 4 }, (_, index) => ({
    id: index + 1,
    build,
    objective_scores: { size: 3, shape: 3, balance: 5, finish: 5 },
    completion_cap: 32,
  })),
};

async function post(options, payload = input) {
  const server = createJudgeServer(options);
  server.listen(0, '127.0.0.1');
  await once(server, 'listening');
  try {
    const response = await fetch(`http://127.0.0.1:${server.address().port}/judge`, {
      method: 'POST', headers: { 'Content-Type': 'application/json' }, body: JSON.stringify(payload),
    });
    return { status: response.status, body: await response.json() };
  } finally {
    server.close();
    await once(server, 'close');
  }
}

test('local mock returns a complete labeled batch', async () => {
  const result = await post({ mode: 'mock' });
  assert.equal(result.status, 200);
  assert.equal(result.body.source, 'mock');
  assert.equal(result.body.designs.length, 4);
});

test('missing configuration cannot make a paid call', async () => {
  const result = await post({ mode: 'openai', fetchImpl: () => { throw new Error('must not be called'); } });
  assert.equal(result.status, 503);
});

test('bad geometry and outside score are rejected locally', async () => {
  const bad = structuredClone(input);
  bad.contestants[0].build.balls[0].radius = 900;
  assert.equal((await post({ mode: 'mock' }, bad)).status, 400);
  const added = structuredClone(input);
  added.contestants[0].score = 100;
  assert.equal((await post({ mode: 'mock' }, added)).status, 400);
});

test('optional selected stick IDs are accepted only within the defined range', async () => {
  const updated = structuredClone(input);
  updated.contestants[0].build.arm_variants = { left: 0, right: 31 };
  assert.equal((await post({ mode: 'mock' }, updated)).status, 200);
  updated.contestants[0].build.arm_variants.right = 32;
  assert.equal((await post({ mode: 'mock' }, updated)).status, 400);
});

test('Responses request and schema use a stub, never the real API', async () => {
  const decisions = input.contestants.map(({ id }) => ({ id, design: 2, comment: 'Simple snowman base.' }));
  const result = await post({
    mode: 'openai', apiKey: 'fake-test-key', model: 'mock-model',
    fetchImpl: async (url, options) => {
      assert.equal(url, 'https://api.openai.com/v1/responses');
      assert.equal(options.headers.Authorization, 'Bearer fake-test-key');
      const request = JSON.parse(options.body);
      assert.equal(request.store, false);
      assert.equal(request.model, 'mock-model');
      assert.equal(request.text.format.type, 'json_schema');
      assert.equal(request.text.format.strict, true);
      return new Response(JSON.stringify({ status: 'completed', output: [{ type: 'message', content: [{ type: 'output_text', text: JSON.stringify({ designs: decisions }) }] }] }));
    },
  });
  assert.equal(result.status, 200);
  assert.equal(result.body.source, 'openai');
  assert.deepEqual(result.body.designs, decisions);
});

test('malformed provider output fails the whole batch', async () => {
  const result = await post({
    mode: 'openai', apiKey: 'fake-test-key', model: 'mock-model',
    fetchImpl: async () => new Response(JSON.stringify({ status: 'completed', output: [{ type: 'message', content: [{ type: 'output_text', text: '{"designs":[]}' }] }] })),
  });
  assert.equal(result.status, 502);
});
