# Release process

Only the root package, `@prysmex-engineering/ember-mapbox-gl`, is published. `docs` and
`tests/playwright` (`docs-smoke`) are private workspace packages.

## How to release

1. Bump `version` in `package.json` and push to `master`.
2. When CI passes on that commit, `.github/workflows/publish.yml` sees the version is not on npm yet,
   stages it on npm with provenance, and creates the `v<version>` tag and GitHub release (notes
   generated from the commits).
3. Approve the staged version: npmjs.com → Staged Packages → Approve, or from a terminal
   `npm stage list @prysmex-engineering/ember-mapbox-gl` then `npm stage approve <stage-id>` (asks
   for 2FA). Until then `latest` stays on the previous version. A push that reaches master before
   you approve fails the Publish job (that version is already staged); approve and it settles.

Pushes that don't change the version publish nothing. To retry a failed publish, run the Publish
workflow by hand (Actions → Publish → Run workflow).

## One-time setup (maintainer)

1. **npm trusted publisher.** npmjs.com → `@prysmex-engineering/ember-mapbox-gl` → Settings →
   Trusted publishing → GitHub Actions: organization `prysmex`, repository `ember-mapbox-gl`,
   workflow `publish.yml`, environment `release`, permission **stage publish**. Then, under
   Publishing access, require 2FA and disallow tokens, so the workflow is the only way in.
2. **GitHub environment.** Settings → Environments → New environment `release`. Optionally limit it
   to the `master` branch.
3. **Docs on Vercel.** Published by hand from a local checkout, not by CI: `pnpm docs:deploy`
   builds the site and deploys it to https://ember-mapbox-gl.vercel.app. The first run asks you to log in to
   Vercel and to create the project (name it `ember-mapbox-gl`); the link stays in `.vercel/`
   (git-ignored). Run it again after a release, or whenever the docs change. The docs need no Mapbox
   token: the demos run on MapLibre GL JS with OpenFreeMap tiles.
4. **Mapbox token for CI (optional).** Settings → Secrets and variables → Actions → New repository
   secret `MAPBOX_ACCESS_TOKEN`. With it, the test suite also runs every component test on
   mapbox-gl, and a missing token becomes an error (`VITE_REQUIRE_MAPBOX_TOKEN`). Without it, those
   modules are skipped and the suite runs on maplibre-gl only. A URL-restricted public token is not
   enough (tests run on `localhost`); use one restricted to the styles and tiles the tests load.

Until step 1 is done, a version bump on master makes the Publish job fail at "Stage on npm";
nothing else is affected.

## Checks

```sh
pnpm lint                                   # eslint, prettier, templates, types, build + publint + exports
pnpm test                                   # QUnit on the current Ember version
pnpm dlx @embroider/try apply ember-lts-5.8 # then: pnpm install --no-lockfile --filter @prysmex-engineering/ember-mapbox-gl && pnpm test
pnpm docs:build && pnpm docs:smoke          # the docs site, every page and demo loaded in Chromium
```

CI runs QUnit on every scenario in `.try.mjs` (Ember 5.8 and 5.12 LTS with the compat build, 6.4
LTS, latest, beta, alpha), with locked and with floating dependencies, plus the docs build and
smoke check.
