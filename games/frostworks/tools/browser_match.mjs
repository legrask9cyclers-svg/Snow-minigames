// Run a real, uninstrumented Godot Web build against native seat fixtures.
// Requires Playwright plus Chromium or the CHROME executable. See NETWORK_TRANSPORTS.md.
import { strict as assert } from 'node:assert';
import { spawn } from 'node:child_process';
import { once } from 'node:events';
import { mkdir, mkdtemp, readFile } from 'node:fs/promises';
import { createHash } from 'node:crypto';
import { createRequire } from 'node:module';
import { join, resolve } from 'node:path';
import { createInterface } from 'node:readline';
import { setTimeout as delay } from 'node:timers/promises';
import { fileURLToPath } from 'node:url';
import { webServer } from './serve_web.mjs';

const { chromium } = createRequire(import.meta.url)('playwright');
const root = fileURLToPath(new URL('../', import.meta.url));
const web = resolve(process.argv[2] || join(root, 'web-release'));
const capacities = process.argv[3] ? [Number(process.argv[3])] : [4, 12];
assert(capacities.every(count => count === 4 || count === 12), 'Expected 4 or 12 seats');
const scratch = join(root, 'tools', '.scratch');
await mkdir(scratch, { recursive: true });
const profile = await mkdtemp(join(scratch, 'snowman-browser-godot-appdata-'));
console.log('Captures:', profile);
console.log('Web PCK SHA-256:', createHash('sha256').update(await readFile(join(web, 'index.pck'))).digest('hex'));

// Read the actual user:// export in the fresh browser context. This confirms
// reception and ranking through the game UI without a test hook in the game.
async function getResults() {
  const request = (req) => new Promise((accept, reject) => {
    req.onsuccess = () => accept(req.result);
    req.onerror = () => reject(req.error);
  });
  for (const { name } of await indexedDB.databases()) {
    if (!name?.includes('userfs')) continue;
    const db = await request(indexedDB.open(name));
    try {
      if (!db.objectStoreNames.contains('FILE_DATA')) continue;
      const files = () => db.transaction('FILE_DATA').objectStore('FILE_DATA');
      const key = (await request(files().getAllKeys())).find(k => String(k).endsWith('/last_match_results.json'));
      if (key) return JSON.parse(new TextDecoder().decode((await request(files().get(key))).contents));
    } finally {
      db.close();
    }
  }
  return null;
}

async function round(browser, url, capacity) {
  const touch = capacity === 12;
  const viewport = touch ? { width: 844, height: 390 } : { width: 1280, height: 720 };
  const context = await browser.newContext({ viewport, hasTouch: touch, isMobile: touch });
  const page = await context.newPage();
  const errors = [];
  page.on('pageerror', error => errors.push(error.message));
  page.on('console', message => {
    if (message.type() === 'error') errors.push(message.text());
  });
  const capture = label => page.screenshot({ path: join(profile, capacity + '-' + label + '.png') });
  const host = spawn(process.env.GODOT || 'godot', ['--headless', '--audio-driver', 'Dummy',
    '--script', 'res://tests/browser_host.gd'], {
    cwd: root, windowsHide: true, stdio: ['ignore', 'pipe', 'inherit'],
    env: { ...process.env, APPDATA: profile, XDG_DATA_HOME: profile, HOME: profile,
      FROSTWORKS_QA_CAPACITY: String(capacity), FROSTWORKS_JUDGE_URL: '' },
  });
  const lines = [];
  const completed = once(host, 'close');
  createInterface({ input: host.stdout }).on('line', line => {
    lines.push(line);
    if (line.startsWith('WEB_ROOM')) console.log(capacity, line.split(' ')[0]);
  });
  async function marker(prefix, timeout = 15000) {
    const end = Date.now() + timeout;
    while (Date.now() < end) {
      const line = lines.find(value => value.startsWith(prefix));
      if (line) return line.slice(prefix.length);
      if (host.exitCode !== null) break;
      await delay(100);
    }
    throw new Error('Expected ' + prefix + ', received ' + lines.join('\n'));
  }
  try {
    await marker('WEB_ROOM_READY');
    await page.goto(url);
    await page.locator('#status').waitFor({ state: 'detached', timeout: 75000 });
    await page.waitForTimeout(1500);
    if (touch) await page.touchscreen.tap(719, 29);
    else await page.mouse.click(97, 133);
    await page.waitForTimeout(750);
    await capture('lobby');
    if (touch) await page.touchscreen.tap(422, 154);
    else await page.mouse.click(635, 290);
    await marker('WEB_ROOM_STARTED');
    await page.waitForTimeout(800);
    if (touch) await page.touchscreen.tap(703, 352);
    else await page.keyboard.press('KeyC');
    await capture('build');
    const expected = JSON.parse(await marker('WEB_ROOM_RESULTS ', 25000));
    const output = await page.waitForFunction(getResults, undefined, { timeout: 20000, polling: 350 });
    const report = await output.jsonValue();
    await capture('finale');
    assert.equal(report.schema_version, 1);
    assert.equal(expected.length, capacity);
    assert.deepEqual(report.contestants.map(({ name, total, rank, scores, source }) =>
      ({ name, total, rank, scores, source })), expected);
    assert.equal((await completed)[0], 0);
    assert.deepEqual(errors, []);
    console.log('PASS', capacity, 'seats:', touch ? 'touch' : 'keyboard', 'input, host validation, identical exported standings');
  } catch (error) {
    await capture('failure').catch(() => {});
    console.error(errors);
    throw error;
  } finally {
    if (host.exitCode === null) host.kill();
    await context.close();
  }
}

const server = webServer(web);
server.listen(0, '127.0.0.1');
await once(server, 'listening');
let browser;
try {
  browser = await chromium.launch({ executablePath: process.env.CHROME || undefined, headless: true, chromiumSandbox: true });
  console.log('Browser:', browser.version());
  const url = 'http://127.0.0.1:' + server.address().port + '/';
  for (const capacity of capacities) await round(browser, url, capacity);
} finally {
  await browser?.close();
  server.close();
}
