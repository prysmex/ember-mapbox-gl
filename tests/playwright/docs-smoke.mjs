// Loads every page of the built docs site and fails on:
// - a page error, a console error or a failed request;
// - a page without a title or description;
// - a broken image (one that loaded no pixels);
// - a demo that shows an error, or whose map never reaches its first `idle` event.
// The docs build alone can't catch a demo that crashes at runtime.
//
//   pnpm docs:build                       (DOCS_BASE=/sub-path/ to serve it under a sub-path)
//   pnpm docs:smoke [base=/sub-path/]
//
// PLAYWRIGHT_CHROMIUM_PATH=/usr/bin/chromium uses an installed Chromium instead of Playwright's.
// WebGL in headless Chromium comes from SwiftShader, hence the flags below.
import { chromium } from '@playwright/test';
import { createServer } from 'node:http';
import { readFile, readdir } from 'node:fs/promises';
import { extname, join, relative, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';

const dist = resolve(fileURLToPath(import.meta.url), '../../../docs/.vitepress/dist');
const base = process.argv.find((a) => a.startsWith('base='))?.slice(5) ?? process.env.DOCS_BASE ?? '/';
const types = {
  '.html': 'text/html',
  '.js': 'text/javascript',
  '.css': 'text/css',
  '.svg': 'image/svg+xml',
  '.json': 'application/json',
  '.geojson': 'application/geo+json',
  '.woff2': 'font/woff2',
  '.webp': 'image/webp',
  '.png': 'image/png',
};

const server = createServer(async (req, res) => {
  const path = decodeURIComponent(new URL(req.url, 'http://x').pathname);
  if (!path.startsWith(base)) return res.writeHead(404).end();
  let file = join(dist, path.slice(base.length));
  if (file.endsWith('/')) file += 'index.html';
  let body;
  try {
    body = await readFile(file);
  } catch {
    try {
      // cleanUrls: /guide/map is guide/map.html
      body = await readFile(`${file}.html`);
      file += '.html';
    } catch {
      return res.writeHead(404).end();
    }
  }
  res.writeHead(200, { 'content-type': types[extname(file)] ?? 'application/octet-stream' }).end(body);
});
await new Promise((r) => server.listen(0, r));
const origin = `http://localhost:${server.address().port}`;

async function htmlPages(dir) {
  const out = [];
  for (const entry of await readdir(dir, { withFileTypes: true })) {
    const full = join(dir, entry.name);
    if (entry.isDirectory()) out.push(...(await htmlPages(full)));
    else if (entry.name.endsWith('.html') && entry.name !== '404.html') out.push(relative(dist, full));
  }
  return out;
}

const browser = await chromium.launch({
  ...(process.env.PLAYWRIGHT_CHROMIUM_PATH ? { executablePath: process.env.PLAYWRIGHT_CHROMIUM_PATH } : {}),
  args: ['--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist'],
});
const page = await browser.newPage({ viewport: { width: 1280, height: 900 } });
const problems = [];
let current = '';
page.on('pageerror', (e) => problems.push(`${current}: ${e.message}`));
page.on('console', (m) => m.type() === 'error' && problems.push(`${current}: console: ${m.text()}`));
page.on('response', (r) => r.status() >= 400 && problems.push(`${current}: ${r.status()} ${r.url()}`));
page.on('requestfailed', (r) => {
  const error = r.failure()?.errorText;
  // A map cancels the tile requests it no longer needs when the camera moves (and leaving a
  // page cancels the rest): that is normal, not a failure.
  if (error === 'net::ERR_ABORTED') return;
  problems.push(`${current}: request failed ${r.url()} (${error})`);
});

let demos = 0;
const pages = await htmlPages(dist);
if (pages.length === 0) problems.push(`no pages in ${dist}: build the docs first`);
for (const path of pages) {
  current = path;
  await page.goto(`${origin}${base}${path}`, { waitUntil: 'load' });

  const meta = await page.evaluate(() => ({
    title: document.title,
    description: document.querySelector('meta[name="description"]')?.getAttribute('content') ?? '',
  }));
  if (!meta.title.trim()) problems.push(`${path}: no <title>`);
  if (!meta.description.trim()) problems.push(`${path}: no meta description`);

  const count = await page.locator('.ember-demo').count();
  for (let i = 0; i < count; i++) {
    const demo = page.locator('.ember-demo').nth(i);
    await demo.scrollIntoViewIfNeeded();
    try {
      // 60 s: the showcase's terrain demos load many tiles, and SwiftShader renders on the CPU
      // (the terrain flyover takes about 35 s here).
      await demo.locator('[data-map-state="idle"], [data-map-state="error"], .ember-demo__error').first().waitFor({ timeout: 60_000 });
      const state = await demo.evaluate((el) => {
        const map = el.querySelector('[data-map-state]');
        return {
          error: el.querySelector('.ember-demo__error')?.textContent ?? map?.dataset.mapError,
          canvas: el.querySelector('canvas')?.width ?? 0,
        };
      });
      if (state.error) problems.push(`${path}: demo ${i + 1} failed: ${state.error}`);
      else if (!state.canvas) problems.push(`${path}: demo ${i + 1} has no map canvas`);
      else demos++;
    } catch {
      problems.push(`${path}: demo ${i + 1} never reached its first idle event`);
    }
  }

  // Images, after scrolling every demo into view (lazy images load too)
  await page.waitForLoadState('networkidle').catch(() => {});
  const broken = await page.evaluate(() =>
    [...document.images].filter((img) => img.complete && img.naturalWidth === 0).map((img) => img.src),
  );
  for (const src of broken) problems.push(`${path}: broken image ${src}`);
}
await browser.close();
server.close();

if (problems.length) {
  console.error(`docs smoke: ${problems.length} problem(s)\n${problems.join('\n')}`);
  process.exit(1);
}
console.log(`docs smoke: ${pages.length} pages, ${demos} demos rendered, no errors`);
