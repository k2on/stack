// Pictures of the docs' examples as the web draws them, for the Apple app to show for their HTML: each example's
// view, found by its accessibility identifier's class, on its page, at 2 pixels to a point. One headless Chrome,
// driven over the DevTools protocol, one tab, each page in turn.
//
//   node shots.mjs <chrome> <site URL> <examples.txt> <folder>
//
// examples.txt has a line for each example, its page and its id, as the docs build writes it (docs/src/main.nim),
// and "window" after them for an example that is a window's whole view, whose picture is the whole viewport, 2:1.
import { spawn } from 'node:child_process';
import { mkdirSync, mkdtempSync, readFileSync, writeFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join } from 'node:path';

const [chrome, site, list, folder] = process.argv.slice(2);
const port = 9333;
const browser = spawn(chrome, ['--headless=new', `--remote-debugging-port=${port}`, '--no-first-run',
  '--no-default-browser-check', '--hide-scrollbars', `--user-data-dir=${mkdtempSync(join(tmpdir(), 'chrome-'))}`, 'about:blank'],
  { stdio: 'ignore' });
const sleep = ms => new Promise(r => setTimeout(r, ms));

let socket;
for (let i = 0; i < 200 && !socket; i++) {
  try {
    const tab = (await (await fetch(`http://127.0.0.1:${port}/json/list`)).json()).find(t => t.type === 'page');
    if (tab) socket = new WebSocket(tab.webSocketDebuggerUrl);
  } catch { await sleep(50); }
}
await new Promise((resolve, reject) => { socket.onopen = resolve; socket.onerror = reject; });
let last = 0;
const waiting = new Map();
socket.onmessage = ({ data }) => {
  const m = JSON.parse(data);
  if (waiting.has(m.id)) {
    const { resolve, reject } = waiting.get(m.id);
    waiting.delete(m.id);
    m.error ? reject(new Error(m.error.message)) : resolve(m.result);
  }
};
const send = (method, params = {}) => new Promise((resolve, reject) => {
  waiting.set(++last, { resolve, reject });
  socket.send(JSON.stringify({ id: last, method, params }));
});
const evaluate = async expression =>
  (await send('Runtime.evaluate', { expression, awaitPromise: true, returnByValue: true })).result.value;

await send('Emulation.setDeviceMetricsOverride', { width: 1000, height: 800, deviceScaleFactor: 2, mobile: false });
await send('Emulation.setEmulatedMedia', { features: [{ name: 'prefers-color-scheme', value: 'light' }] });
mkdirSync(folder, { recursive: true });
let failed = 0;
for (const line of readFileSync(list, 'utf8').split('\n').filter(Boolean)) {
  const [page, id, kind] = line.split(' ');
  const window = kind === 'window';
  await send('Emulation.setDeviceMetricsOverride', { width: 1000, height: window ? 500 : 800, deviceScaleFactor: 2, mobile: false });
  await send('Page.navigate', { url: new URL(page.slice(1) + '.html', site).href });
  // loaded, its images and fonts too, and the example's box, from the top of the page
  const box = await evaluate(`(async () => {
    for (let i = 0; i < 100 && document.readyState !== 'complete'; i++) await new Promise(r => setTimeout(r, 50));
    await document.fonts.ready;
    await Promise.all([...document.images].map(i => i.decode().catch(() => {})));
    if (${window}) return { x: 0, y: 0, width: innerWidth, height: innerHeight };
    const e = document.querySelector('.' + CSS.escape('accessibilityIdentifier-example-${id}'));
    if (!e) return null;
    const r = e.getBoundingClientRect();
    return { x: r.x + scrollX, y: r.y + scrollY, width: r.width, height: r.height };
  })()`);
  if (!box || box.width === 0 || box.height === 0) {
    console.log(`${id}: not on ${page}`);
    failed++;
    continue;
  }
  const { data } = await send('Page.captureScreenshot', { format: 'png', clip: { ...box, scale: 1 }, captureBeyondViewport: true });
  writeFileSync(`${folder}/${id}@2x.png`, Buffer.from(data, 'base64'));
  console.log(`${id}: ${Math.round(box.width)}x${Math.round(box.height)}`);
}
socket.close();
browser.kill();
process.exit(failed ? 1 : 0);
