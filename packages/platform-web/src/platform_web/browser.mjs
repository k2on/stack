// The web's fact server (see platform/protocol): a headless Chrome showing a site, worked over HTTP as the Apple app
// is, for platform_web's driver. Facts go to the page as a stack:facts event, which the site's app applies
// (router_platform_web's start), so a page is shown as the app shows it, without loading another. A screenshot is
// of a view's box, found by its class, accessibilityIdentifier-<identifier>, or of the whole viewport, once the
// page's fonts and images have loaded. With ?pointer=<path>, the mouse is over the link to the path (its
// data-path), so it is drawn hovered, and an arrow is drawn where it is, as headless Chrome draws none. A page that
// draws its views itself (the terminal's, in xterm.js) finds them for it, by window.stackFind. It serves the site's
// folder itself.
//
//   node browser.mjs <chrome> <site folder> <port> <width> <height> [touch|cursor]
import { spawn } from 'node:child_process';
import { createServer } from 'node:http';
import { existsSync, mkdtempSync, readFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { extname, join, normalize } from 'node:path';

const [chrome, folder, port, width, height, input = 'cursor'] = process.argv.slice(2);
const mobile = input === 'touch';  // a phone's browser: its viewport, touch, and no pointer to hover
const sleep = ms => new Promise(r => setTimeout(r, ms));
const types = { '.html': 'text/html', '.js': 'text/javascript', '.css': 'text/css', '.png': 'image/png',
                '.svg': 'image/svg+xml', '.json': 'application/json' };

// the site
const site = createServer((req, res) => {
  const path = normalize(decodeURIComponent(new URL(req.url, 'http://x').pathname)).replace(/^(\.\.[/\\])+/, '');
  const file = join(folder, path.endsWith('/') ? path + 'index.html' : path);
  if (!existsSync(file)) { res.writeHead(404); res.end(); return; }
  res.writeHead(200, { 'Content-Type': types[extname(file)] ?? 'application/octet-stream' });
  res.end(readFileSync(file));
});
await new Promise(r => site.listen(0, '127.0.0.1', r));
const siteURL = `http://127.0.0.1:${site.address().port}/`;

// the browser, its DevTools port in its profile once it's up
const profile = mkdtempSync(join(tmpdir(), 'chrome-'));
const browser = spawn(chrome, ['--headless=new', '--remote-debugging-port=0', '--no-first-run',
  '--no-default-browser-check', '--hide-scrollbars', `--user-data-dir=${profile}`, 'about:blank'], { stdio: 'ignore' });
const stop = () => { browser.kill(); process.exit(0); };
process.on('SIGTERM', stop);
process.on('SIGINT', stop);
let socket;
for (let i = 0; i < 400 && !socket; i++) {
  try {
    const devtools = readFileSync(join(profile, 'DevToolsActivePort'), 'utf8').split('\n')[0];
    const tab = (await (await fetch(`http://127.0.0.1:${devtools}/json/list`)).json()).find(t => t.type === 'page');
    if (tab) socket = new WebSocket(tab.webSocketDebuggerUrl);
  } catch { await sleep(50); }
}
await new Promise((resolve, reject) => { socket.onopen = resolve; socket.onerror = reject; });
let last = 0;
const waiting = new Map();
socket.onmessage = ({ data }) => {
  const m = JSON.parse(data);
  // the page's errors, in the tool's output
  if (m.method === 'Runtime.exceptionThrown') console.error('the page:', m.params.exceptionDetails.exception?.description ?? m.params.exceptionDetails.text);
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
const settled = () => evaluate(`(async () => {
  for (let i = 0; i < 100 && document.readyState !== 'complete'; i++) await new Promise(r => setTimeout(r, 50));
  await document.fonts.ready;
  await Promise.all([...document.images].map(i => i.decode().catch(() => {})));
  await new Promise(r => requestAnimationFrame(() => requestAnimationFrame(r)));
  // transitions over, as a compact split view's slide (an endless one, at most 2s on)
  await Promise.race([Promise.all(document.getAnimations().map(a => a.finished.catch(() => {}))),
                      new Promise(r => setTimeout(r, 2000))]);
  await new Promise(r => requestAnimationFrame(() => requestAnimationFrame(r)));
})()`);

let scale = 2;
const metrics = () => send('Emulation.setDeviceMetricsOverride',
  { width: +width, height: +height, deviceScaleFactor: scale, mobile });
await send('Runtime.enable');
await metrics();
await send('Emulation.setEmulatedMedia', { features: [{ name: 'prefers-color-scheme', value: 'light' }] });
await send('Page.navigate', { url: siteURL + 'index.html' });
await settled();

// the facts, as the page's app takes them; the path shown
const apply = async body => {
  if (body.trim() !== '') {
    const json = JSON.parse(body);
    const facts = Array.isArray(json) ? json : [json];
    await evaluate(`dispatchEvent(new CustomEvent('stack:facts', { detail: ${JSON.stringify(JSON.stringify(facts))} }))`);
  }
  await settled();
  return await evaluate(`location.pathname`);
};

createServer(async (req, res) => {
  let body = '';
  for await (const chunk of req) body += chunk;
  const url = new URL(req.url, 'http://x');
  try {
    if (url.pathname.startsWith('/appearance/')) {
      const name = url.pathname.slice('/appearance/'.length);
      if (!['light', 'dark', 'system'].includes(name)) throw new Error('expected /appearance/dark, light or system');
      await send('Emulation.setEmulatedMedia',
        { features: [{ name: 'prefers-color-scheme', value: name === 'system' ? '' : name }] });
      res.end(await apply(''));
    } else if (url.pathname === '/screenshot' || url.pathname.startsWith('/screenshot/')) {
      const identifier = url.pathname.slice('/screenshot'.length).replace(/^\//, '');
      const asked = +(url.searchParams.get('scale') ?? 2);
      if (asked !== scale) { scale = asked; await metrics(); }
      await apply(body);
      // the page scrolled down, as a reader would: the scroll area most of the window shows
      const scroll = +(url.searchParams.get('scroll') ?? 0);
      if (scroll) {
        await evaluate(`(() => {
          const shown = e => { const r = e.getBoundingClientRect();
            return Math.max(0, Math.min(r.right, innerWidth) - Math.max(r.left, 0)) *
                   Math.max(0, Math.min(r.bottom, innerHeight) - Math.max(r.top, 0)); };
          const areas = [document.scrollingElement, ...[...document.querySelectorAll('*')].filter(e =>
            e.scrollHeight > e.clientHeight + 1 && ['auto', 'scroll'].includes(getComputedStyle(e).overflowY))];
          const page = areas.filter(e => e.scrollHeight > e.clientHeight + 1)
                            .sort((a, b) => (b === document.scrollingElement ? innerWidth * innerHeight : shown(b)) -
                                            (a === document.scrollingElement ? innerWidth * innerHeight : shown(a)))[0];
          if (page) page.scrollTop = ${scroll};
        })()`);
        await settled();
      }
      const pointer = mobile ? '' : url.searchParams.get('pointer') ?? '';  // nothing hovers on a phone
      // a page that draws its own (a terminal's) says where a link and a view are: window.stackFind
      const at = pointer === '' ? null : await evaluate(`(async () => {
        if (window.stackFind) {
          const r = await window.stackFind(${JSON.stringify(pointer)}, true);
          return r && { x: Math.round(r.x + Math.min(r.width / 3, 40)), y: Math.round(r.y + r.height / 2) };
        }
        const link = document.querySelector('a[data-path="' + CSS.escape(${JSON.stringify(pointer)}) + '"]');
        if (!link) return null;
        const r = link.getBoundingClientRect();
        return { x: Math.round(r.x + Math.min(r.width / 3, 40)), y: Math.round(r.y + r.height / 2) };
      })()`);
      if (at) {
        await send('Input.dispatchMouseEvent', { type: 'mouseMoved', ...at });
        await evaluate(`(() => {
          const arrow = document.createElement('div');
          arrow.id = 'stack-pointer';
          arrow.style.cssText = 'position: fixed; left: ${at.x}px; top: ${at.y}px; z-index: 2147483647; pointer-events: none';
          arrow.innerHTML = '<svg width="14" height="21" viewBox="0 0 14 21"><path d="M1 1 L1 16 L4.6 12.6 L7.2 18.8 L9.6 17.8 L7 11.8 L12 11.8 Z" fill="black" stroke="white" stroke-width="1.2" stroke-linejoin="round"/></svg>';
          document.body.append(arrow);
        })()`);
        await settled();
      }
      const box = await evaluate(`(async () => {
        if (${JSON.stringify(identifier)} === '') return { x: 0, y: 0, width: innerWidth, height: innerHeight };
        if (window.stackFind) return await window.stackFind(${JSON.stringify(identifier)}, false);
        const e = document.querySelector('.' + CSS.escape('accessibilityIdentifier-' + ${JSON.stringify(identifier)}));
        if (!e) return null;
        const r = e.getBoundingClientRect();
        return { x: r.x + scrollX, y: r.y + scrollY, width: r.width, height: r.height };
      })()`);
      if (!box || box.width === 0 || box.height === 0) {
        res.writeHead(404, { 'Content-Type': 'text/plain' });
        res.end(`no view ${identifier} on the page\n`);
        return;
      }
      const { data } = await send('Page.captureScreenshot',
        { format: 'png', clip: { ...box, scale: 1 }, captureBeyondViewport: true });
      if (at) {  // the pointer away again, off the page
        await evaluate(`document.getElementById('stack-pointer')?.remove()`);
        await send('Input.dispatchMouseEvent', { type: 'mouseMoved', x: 0, y: +height + 100 });
      }
      res.writeHead(200, { 'Content-Type': 'image/png', 'X-Scale': String(scale) });
      res.end(Buffer.from(data, 'base64'));
    } else {
      res.end((await apply(body)) + '\n');
    }
  } catch (e) {
    res.writeHead(400, { 'Content-Type': 'text/plain' });
    res.end(e.message + '\n');
  }
}).listen(+port, '127.0.0.1');
