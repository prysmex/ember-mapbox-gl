# How To Contribute

## Installation

- `git clone https://github.com/prysmex/ember-mapbox-gl`
- `cd ember-mapbox-gl`
- `pnpm install`

## Mapbox access token (optional)

Every component test runs on maplibre-gl with an inline style: no token, no network. The same tests
run again on mapbox-gl when a Mapbox token is set; without one, those modules are skipped. Never
commit the token. Put it in `.env.development.local` (git-ignored):

```sh
VITE_MAPBOX_ACCESS_TOKEN=pk.your-token
```

or export `VITE_MAPBOX_ACCESS_TOKEN` in your shell. CI reads it from the optional
`MAPBOX_ACCESS_TOKEN` repository secret; when the secret is set, CI also sets
`VITE_REQUIRE_MAPBOX_TOKEN=true`, so a missing token fails instead of skipping.

The demo app (`pnpm start`) uses Mapbox styles and needs the token.

## Linting

- `pnpm lint`
- `pnpm lint:fix`

## Building the addon

- `pnpm build`

## Running tests

- `pnpm test` – Runs the test suite on the current Ember version
- `pnpm start`, then visit [http://localhost:5173/tests/](http://localhost:5173/tests/) – Runs the test suite in the browser in "watch mode"

## Docs site

The docs (`docs/`, VitePress) render every example live on MapLibre GL JS with OpenFreeMap's free
tiles: no token, and no Mapbox requests.

- `pnpm docs:dev` – builds the addon, then serves the docs with hot reload
- `pnpm docs:build` – builds the addon and the static site into `docs/.vitepress/dist`
- `pnpm docs:deploy` – builds the site and publishes it to https://ember-mapbox-gl.vercel.app (maintainers; see
  RELEASE.md)
- `pnpm docs:smoke` – loads every page of the build in headless Chromium and fails on console
  errors, failed requests, broken images, a missing title or description, or a demo whose map never
  loads. Set `PLAYWRIGHT_CHROMIUM_PATH` to use a system Chromium, or run
  `pnpm --filter docs-smoke exec playwright install chromium` once.
- `node tests/playwright/shoot.mjs <page> <out.png> [width=] [height=] [scheme=dark]` – a screenshot
  of a built page once its maps are idle. Look at the pages you changed (1440×900 light and dark,
  390×844) before committing.
- `node tests/playwright/make-images.mjs` – regenerates `docs/public/hero.webp` and `og.png` from the
  showcase demo.

Each example is a `.gts` file in `docs/demos/`, shown with `<EmberDemo name="…" />` and its source
with `<<< @/demos/….gts`. Add new examples to the parity table in `docs/examples/index.md`.

## Running the demo application

- `pnpm start`
- Visit the demo application at [http://localhost:5173](http://localhost:5173).
