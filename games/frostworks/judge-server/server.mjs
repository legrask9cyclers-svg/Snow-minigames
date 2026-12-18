import { createServer } from 'node:http';
import { pathToFileURL } from 'node:url';

const MAX_BODY = 32768;
const DESIGN_IDS = new Set(['eyes', 'nose', 'mouth', 'buttons', 'left_arm', 'right_arm', 'scarf', 'hat', 'pipe', 'broom', 'pinecone']);
const HEAD_IDS = new Set(['eyes', 'nose', 'mouth', 'scarf', 'hat', 'pipe']);
const OBJECTIVE_LIMITS = { size: 30, shape: 20, balance: 15, finish: 20 };

const schema = {
  type: 'object',
  additionalProperties: false,
  required: ['designs'],
  properties: {
    designs: {
      type: 'array',
      items: {
        type: 'object',
        additionalProperties: false,
        required: ['id', 'design', 'comment'],
        properties: {
          id: { type: 'integer' },
          design: { type: 'integer' },
          comment: { type: 'string' },
        },
      },
    },
  },
};

const instructions = `Judge only the Design category (0 to 15 points) of each snowman. You receive anonymous geometry and decoration facts, not images. Reward intentional novelty, clever accessory combinations, a cohesive colour/style choice and playful silhouettes that can be inferred from the build facts. Prioritize memorable concepts a person would remember after seeing a whole contest: a distinctive, thoughtful design may outscore a more conventional sculpture even when it uses fewer accessories. Identify the memorable idea in the comment whenever the facts support one. A very uniform, template-like sculpture with little expressive choice should receive less creativity credit than a deliberate, original design. Explain this as a very uniform or conventional design; never claim cheating, automation or AI generation from smoothness or regularity. A precise build can still be creative when its design choices are expressive. Palette 0 is red, 1 teal, 2 ochre, 3 purple. Optional arm_variants IDs identify selected stick shapes; the numbers are arbitrary identifiers and reveal no particular appearance. Do not repeat the objective Size, Shape, Balance or Finish scores, and do not change completion caps. Use the same rubric for every contestant; do not reward their entry order or ID. An empty build has zero design. Give exactly one decision for every input ID. Each friendly comment must be grounded in specific facts, contain no control characters, and be shorter than 180 characters. Do not invent decorations or claim to see an image.`;

const isObject = value => value !== null && typeof value === 'object' && !Array.isArray(value);
const bounded = (value, low, high) => typeof value === 'number' && Number.isFinite(value) && value >= low && value <= high;
const whole = (value, low, high) => Number.isInteger(value) && bounded(value, low, high);

function validBuild(build) {
  if (!isObject(build) || !Array.isArray(build.balls) || !Array.isArray(build.decorations)) return false;
  const buildFields = ['balls', 'decorations', 'palette', 'yaw', 'height'];
  if (!buildFields.every(field => Object.hasOwn(build, field))) return false;
  if (Object.hasOwn(build, 'arm_variants')) {
    const arms = build.arm_variants;
    if (Object.keys(build).length !== 6 || !isObject(arms) || Object.keys(arms).length !== 2 || !whole(arms.left, 0, 31) || !whole(arms.right, 0, 31)) return false;
  } else if (Object.keys(build).length !== 5) {
    return false;
  }
  if (build.balls.length > 3 || build.decorations.length > DESIGN_IDS.size || !whole(build.palette, 0, 3) || !bounded(build.yaw, 0, Math.PI * 2) || !bounded(build.height, 0, 16)) return false;
  let base = 0;
  let height = 0;
  for (const [index, row] of build.balls.entries()) {
    if (!isObject(row) || Object.keys(row).length !== 3 || !bounded(row.radius, .28, 1.62) || !bounded(row.squash, .76, 1.24)) return false;
    if (!Array.isArray(row.offset) || row.offset.length !== 2 || !row.offset.every(value => bounded(value, -.35, .35))) return false;
    const offset = Math.hypot(...row.offset);
    if (offset > 2.65 * .13 + .0001 || (index === 0 && offset > .00001)) return false;
    height = base + 2 * row.radius * row.squash;
    base = height - .12 * row.radius;
  }
  if (Math.abs(height - build.height) > .002) return false;
  if (new Set(build.decorations).size !== build.decorations.length) return false;
  return build.decorations.every(id => DESIGN_IDS.has(id) && build.balls.length >= (HEAD_IDS.has(id) ? 3 : 2));
}

export function validRequest(payload) {
  if (!isObject(payload) || Object.keys(payload).length !== 2 || payload.schema_version !== 1 || !Array.isArray(payload.contestants)) return false;
  const contestants = payload.contestants;
  if (contestants.length !== 4 && contestants.length !== 12) return false;
  const ids = new Set();
  for (const row of contestants) {
    if (!isObject(row) || Object.keys(row).length !== 4 || !whole(row.id, 1, contestants.length) || ids.has(row.id)) return false;
    if (!validBuild(row.build) || !whole(row.completion_cap, 0, 100) || !isObject(row.objective_scores)) return false;
    if (Object.keys(row.objective_scores).length !== 4 || !Object.entries(OBJECTIVE_LIMITS).every(([key, limit]) => whole(row.objective_scores[key], 0, limit))) return false;
    ids.add(row.id);
  }
  return true;
}

export function validDecisions(designs, contestants) {
  if (!Array.isArray(designs) || designs.length !== contestants.length) return false;
  const expected = new Map(contestants.map(entry => [entry.id, entry]));
  for (const row of designs) {
    if (!isObject(row) || Object.keys(row).length !== 3 || !expected.has(row.id) || !whole(row.design, 0, 15)) return false;
    if (typeof row.comment !== 'string' || !row.comment.trim() || row.comment.length > 180 || /[\u0000-\u001f\u007f]/u.test(row.comment)) return false;
    if (!expected.get(row.id).build.balls.length && row.design !== 0) return false;
    expected.delete(row.id);
  }
  return true;
}

async function assessWithOpenAI(payload, { apiKey, model, fetchImpl }) {
  const response = await fetchImpl('https://api.openai.com/v1/responses', {
    method: 'POST',
    headers: { 'Authorization': `Bearer ${apiKey}`, 'Content-Type': 'application/json' },
    body: JSON.stringify({
      model,
      instructions,
      input: JSON.stringify(payload),
      text: { format: { type: 'json_schema', name: 'snowman_design', strict: true, schema } },
      max_output_tokens: 2200,
      store: false,
    }),
    signal: AbortSignal.timeout(10000),
  });
  if (!response.ok) throw new Error('Provider request failed');
  const body = await response.json();
  if (body.status !== 'completed' || !Array.isArray(body.output)) throw new Error('Provider response incomplete');
  const content = body.output.filter(item => item.type === 'message').flatMap(item => item.content ?? []);
  if (content.some(item => item.type === 'refusal')) throw new Error('Provider declined response');
  const output = JSON.parse(content.filter(item => item.type === 'output_text').map(item => item.text).join(''));
  if (!validDecisions(output.designs, payload.contestants)) throw new Error('Provider design schema invalid');
  return output.designs;
}

function assessMock(payload) {
  return payload.contestants.map(({ id, build }) => ({
    id,
    design: Math.min(15, build.decorations.length),
    comment: `Mock test assessment: ${build.balls.length} pieces and ${build.decorations.length} accessories.`,
  }));
}

function sendJSON(response, status, value) {
  response.writeHead(status, { 'Content-Type': 'application/json; charset=utf-8', 'Cache-Control': 'no-store' });
  response.end(JSON.stringify(value));
}

export function createJudgeServer({ mode = 'openai', apiKey = '', model = '', fetchImpl = fetch } = {}) {
  return createServer(async (request, response) => {
    if (request.method !== 'POST' || request.url !== '/judge') {
      sendJSON(response, 404, { error: 'Use POST /judge' });
      return;
    }
    let bytes = 0;
    let payload;
    try {
      const chunks = [];
      for await (const chunk of request) {
        bytes += chunk.length;
        if (bytes > MAX_BODY) {
          sendJSON(response, 413, { error: 'Request too large' });
          return;
        }
        chunks.push(chunk);
      }
      payload = JSON.parse(Buffer.concat(chunks).toString('utf8'));
    } catch {
      sendJSON(response, 400, { error: 'Invalid JSON body' });
      return;
    }
    if (!validRequest(payload)) {
      sendJSON(response, 400, { error: 'Invalid build facts' });
      return;
    }
    if (mode !== 'mock' && (mode !== 'openai' || !apiKey || !model)) {
      sendJSON(response, 503, { error: 'AI judge is not configured' });
      return;
    }
    try {
      const designs = mode === 'mock' ? assessMock(payload) : await assessWithOpenAI(payload, { apiKey, model, fetchImpl });
      sendJSON(response, 200, { schema_version: 1, source: mode, designs });
    } catch {
      // Never log the API key, request payload, or provider error body.
      sendJSON(response, 502, { error: 'AI assessment unavailable' });
    }
  });
}

if (process.argv[1] && import.meta.url === pathToFileURL(process.argv[1]).href) {
  const port = Number(process.env.FROSTWORKS_JUDGE_PORT || 24572);
  if (!whole(port, 1, 65535)) throw new Error('Invalid FROSTWORKS_JUDGE_PORT');
  const server = createJudgeServer({
    mode: process.env.FROSTWORKS_JUDGE_MODE || 'openai',
    apiKey: process.env.OPENAI_API_KEY || '',
    model: process.env.FROSTWORKS_OPENAI_MODEL || '',
  });
  // Local host process only. LAN guests never connect to this service.
  server.listen(port, '127.0.0.1', () => console.log(`Frostworks judge listening on http://127.0.0.1:${port}/judge`));
}
