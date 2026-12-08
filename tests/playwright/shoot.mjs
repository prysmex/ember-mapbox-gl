// Screenshots of the built docs site, after every map on the page reached its first `idle` event.
// Used to look at the site before a commit, and to regenerate docs/public/hero.webp and og.png.
//
//   node shoot.mjs <page> <out.png> [width=1440] [height=900] [scheme=light|dark] [selector=…] [wait=ms]
//
//   node shoot.mjs / home-light.png
//   node shoot.mjs /examples/3d-buildings hero.png width=1500 height=1000 selector=.ember-demo
import { chromium } from '@playwright/test';
import { createServer } from 'node:http';
import { readFile } from 'node:fs/promises';
import { extname, join, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';

const dist = resolve(fileURLToPath(import.meta.url), '../../../docs/.vitepress/dist');
const [path = '/', out = 'shot.png', ...rest] = process.argv.slice(2);
const opt = Object.fromEntries(rest.map((a) => a.split(/=(.*)/s)));
const width = Number(opt.width ?? 1440);
const height = Number(opt.height ?? 900);
const types = { '.html': 'text/html', '.js': 'text/javascript', '.css': 'text/css', '.svg': 'image/svg+xml', '.webp': 'image/webp', '.png': 'image/png', '.geojson': 'application/json', '.json': 'application/json', '.woff2': 'font/woff2' };

const server = createServer(async (req, res) => {
  let file = join(dist, decodeURIComponent(new URL(req.url, 'http://x').pathname));
  if (file.endsWith('/')) file += 'index.html';
  let body;
  for (const candidate of [file, `${file}.html`]) {
    try {
      body = await readFile(candidate);
      file = candidate;
      break;
    } catch {}
  }
  if (!body) return res.writeHead(404).end();
  res.writeHead(200, { 'content-type': types[extname(file)] ?? 'application/octet-stream' }).end(body);
});
await new Promise((r) => server.listen(0, r));

const browser = await chromium.launch({
  ...(process.env.PLAYWRIGHT_CHROMIUM_PATH ? { executablePath: process.env.PLAYWRIGHT_CHROMIUM_PATH } : {}),
  args: ['--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist'],
});
const page = await browser.newPage({ viewport: { width, height }, colorScheme: opt.scheme ?? 'light', deviceScaleFactor: Number(opt.scale ?? 1) });
await page.goto(`http://localhost:${server.address().port}${path}`, { waitUntil: 'load' });
await page.waitForFunction(() => {
  const maps = [...document.querySelectorAll('.ember-demo')];
  return maps.every((demo) => demo.querySelector('[data-map-state="idle"], [data-map-state="error"]'));
}, null, { timeout: 60_000 });
await page.waitForTimeout(Number(opt.wait ?? 800));
if (opt.selector) await page.locator(opt.selector).first().screenshot({ path: out });
else await page.screenshot({ path: out, fullPage: opt.full === 'true' });
await browser.close();
server.close();
console.log(`wrote ${out}`);
