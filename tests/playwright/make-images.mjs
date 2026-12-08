// Regenerates docs/public/hero.webp and docs/public/og.png from the built site's showcase demo
// (Manhattan at dusk on free OpenFreeMap tiles: no Mapbox token, no Mapbox requests).
//
//   pnpm docs:build && node tests/playwright/make-images.mjs
import { chromium } from '@playwright/test';
import { createServer } from 'node:http';
import { readFile, writeFile } from 'node:fs/promises';
import { extname, join, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';

const docs = resolve(fileURLToPath(import.meta.url), '../../../docs');
const dist = join(docs, '.vitepress/dist');
const types = { '.html': 'text/html', '.js': 'text/javascript', '.css': 'text/css', '.svg': 'image/svg+xml', '.json': 'application/json', '.geojson': 'application/json', '.woff2': 'font/woff2' };

const server = createServer(async (req, res) => {
  let file = join(dist, decodeURIComponent(new URL(req.url, 'http://x').pathname));
  if (file.endsWith('/')) file += 'index.html';
  let body;
  try {
    body = await readFile(file);
  } catch {
    return res.writeHead(404).end();
  }
  res.writeHead(200, { 'content-type': types[extname(file)] ?? 'application/octet-stream' }).end(body);
});
await new Promise((r) => server.listen(0, r));

const browser = await chromium.launch({
  ...(process.env.PLAYWRIGHT_CHROMIUM_PATH ? { executablePath: process.env.PLAYWRIGHT_CHROMIUM_PATH } : {}),
  args: ['--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist'],
});

// 1. Render the showcase full-window at the hero's size.
const [W, H] = [1500, 1125];
const page = await browser.newPage({ viewport: { width: W, height: H } });
await page.goto(`http://localhost:${server.address().port}/`, { waitUntil: 'load' });
await page.locator('.ember-demo [data-map-state="idle"]').first().waitFor({ timeout: 60_000 });
await page.evaluate(([w, h]) => {
  const demo = document.querySelector('.ember-demo');
  demo.style.cssText = `position:fixed;inset:0;width:${w}px;height:${h}px;z-index:9999;margin:0;border-radius:0;border:0`;
  for (const ctrl of demo.querySelectorAll('.maplibregl-ctrl-bottom-right, .maplibregl-ctrl-top-right')) ctrl.style.display = 'none';
}, [W, H]);
await page.waitForLoadState('networkidle');
await page.waitForTimeout(4000);
const png = await page.screenshot({ clip: { x: 0, y: 0, width: W, height: H } });

// 2. Encode WebP and compose the 1200x630 card in the browser.
const canvasPage = await browser.newPage({ viewport: { width: 1200, height: 630 } });
const src = `data:image/png;base64,${png.toString('base64')}`;
const webp = await canvasPage.evaluate(async (src) => {
  const img = new Image();
  img.src = src;
  await img.decode();
  const canvas = Object.assign(document.createElement('canvas'), { width: img.width, height: img.height });
  canvas.getContext('2d').drawImage(img, 0, 0);
  for (const q of [0.82, 0.75, 0.68, 0.6, 0.5]) {
    const url = canvas.toDataURL('image/webp', q);
    if (url.length * 0.75 < 195_000) return url;
  }
  return canvas.toDataURL('image/webp', 0.45);
}, src);
await writeFile(join(docs, 'public/hero.webp'), Buffer.from(webp.split(',')[1], 'base64'));

const logo = await readFile(join(docs, 'public/favicon.svg'), 'utf8');
await canvasPage.setContent(`<!doctype html><html><body style="margin:0">
  <div style="position:relative;width:1200px;height:630px;overflow:hidden;font-family:Inter,ui-sans-serif,system-ui,sans-serif;color:#fff;background:#0e1117">
    <img src="${src}" style="position:absolute;right:-120px;top:-60px;width:900px;height:675px;object-fit:cover">
    <div style="position:absolute;inset:0;background:linear-gradient(90deg,#0e1117 38%,rgb(14 17 23 / 70%) 60%,rgb(14 17 23 / 0%) 85%)"></div>
    <div style="position:absolute;left:72px;top:150px;width:620px">
      <div style="width:84px;height:84px">${logo.replace('<svg', '<svg width="84" height="84"')}</div>
      <div style="margin-top:28px;font-size:64px;font-weight:800;letter-spacing:-1.5px;line-height:1.05">ember-mapbox-gl</div>
      <div style="margin-top:20px;font-size:28px;line-height:1.35;color:#c9d1e1">Ember components for Mapbox GL JS and MapLibre GL JS</div>
    </div>
  </div></body></html>`);
await canvasPage.waitForTimeout(300);
await canvasPage.screenshot({ path: join(docs, 'public/og.png'), clip: { x: 0, y: 0, width: 1200, height: 630 } });

await browser.close();
server.close();
console.log('wrote docs/public/hero.webp and docs/public/og.png');
