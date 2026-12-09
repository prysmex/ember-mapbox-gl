# ember-mapbox-gl: design

Docs site, tests and release setup for `@prysmex-engineering/ember-mapbox-gl`, with
[ember-flow](https://github.com/betocantu93/ember-flow) as the model. The public API is frozen: it
is used in production by Prysmex. Everything here keeps it, and every change in behaviour is listed
under [Adaptations](#adaptations). Improvements that would change the API are
[proposals](#proposals), not implemented.

## Audit (4.0.1, December 2026)

| | |
| --- | --- |
| Format | v2 addon (`@embroider/addon-dev`, rollup), `.gts` sources, Glint types (`ember-tsc`), `addon-main.cjs` for ember-cli apps. |
| Ember | 5.8 and up. `.try.mjs`: 5.8 and 5.12 LTS (compat build), 6.4 LTS, latest, beta, alpha. The test app is Vite + Embroider on Ember 6.12. |
| Exports | Root (`MapboxGl`, `MapboxGlLayer`/`Marker`/`Popup`/`Source`, the three helpers, both services), deep paths through `./*`, checked by `scripts/check-exports.mjs`. |
| Runtime deps | `@ember/render-modifiers`, `ember-resources`, `@embroider/addon-shim`, `decorator-transforms`. |
| Map library | `mapbox-gl` ^3.24 peer, loaded with `import('mapbox-gl')` when the first map renders. Its CSS is imported by the component. No MapLibre support. |
| Components | `MapboxGl` (yields `instance`, `cache`, `source`, `layer`, `marker`, `popup`, `on`, `control`, `terrain`), `source` → `layer`, `marker` → `popup`, `popup` → `on`. |
| Helpers | `mapbox-gl-on` (with `layerId`), `mapbox-gl-control` (with `idName` for cached maps), `mapbox-gl-terrain`. |
| Services | `mapbox-gl-config` (token and defaults, read from `config/environment.js` or `configure()`), `map-cache` (maps kept by `@cacheKey`). |
| Tests | QUnit integration tests for every component, all needing a real Mapbox token: without the `MAPBOX_ACCESS_TOKEN` secret (forks) the suite threw. Waits by `waitFor`/`waitUntil`, no sleeps. |
| CI | Lint, tests, floating deps, try matrix. No docs, no publish workflow (releases are manual version bumps). |
| Docs | Six markdown pages in classic curly syntax (`{{#mapbox-gl}}`), out of date since 4.0. No site. |
| Issues | One open PR (`fixes-leaks`), whose changes appear to be on master already (not checked line by line). |

## Scope

1. **Both libraries behind one API.** `<MapboxGl>` keeps loading mapbox-gl; a new
   `@prysmex-engineering/ember-mapbox-gl/maplibre` entry exports `<MaplibreGl>`, the same component
   loading maplibre-gl. Both share one implementation (`src/-private/map-component.gts`); the
   yielded components work with either library because they only use what both have (`Map`,
   `Marker`, `Popup`, sources, layers, events). Same approach as react-map-gl's `/mapbox` and
   `/maplibre` entries.
2. **Tests pinned on both.** Every component test runs on maplibre-gl with an inline style (no
   token, no network), and again on mapbox-gl when a token is present. A contract module pins the
   behaviour Prysmex depends on without any token.
3. **VitePress docs** with every example live, on MapLibre and OpenFreeMap: no Mapbox token and no
   Mapbox spend.
4. **CI and release** copied from ember-flow.

Not in scope: changing any argument, yield or service; Mapbox-only features in the docs.

## API mapping

| Mapbox GL JS | react-map-gl | ember-mapbox-gl |
| --- | --- | --- |
| `new Map(options)` | `<Map {...options}>` | `<MapboxGl @initOptions={{…}}>` (read once) |
| `map.on('load')` | `onLoad` | `@mapLoaded(map)`; the block renders after load |
| `map` | `useMap()`, `ref` | `map.instance` |
| `map.addSource(id, spec)` | `<Source id {...spec}>` | `<map.source @sourceId @options>` |
| `source.setData(data)` | new `data` prop | new `@options.data` |
| `map.addLayer(spec, before)` | `<Layer {...spec} beforeId>` | `<source.layer @layer @before>`, or `<map.layer>` for a style's source |
| `setPaintProperty`, `setLayoutProperty`, `setFilter`, `setLayerZoomRange` | new props | new `@layer` values |
| `new Marker().setLngLat().addTo(map)` | `<Marker longitude latitude>` | `<map.marker @lngLat>`, the block is the element |
| `new Popup().setLngLat().setDOMContent()` | `<Popup longitude latitude onClose>` | `<map.popup @lngLat @onClose>`, the block is the content |
| `marker.setPopup(popup)` | (manual) | `<marker.popup>` |
| `map.on(type, layerId, fn)` | `onClick` + `interactiveLayerIds` | `{{map.on type fn layerId=…}}` |
| `map.addControl(ctrl, pos)` | `<NavigationControl position>`, `useControl` | `{{map.control ctrl pos}}` |
| `map.setTerrain(spec)` + DEM source | `<Map terrain>` + `<Source type="raster-dem">` | `{{map.terrain sourceSpec terrainSpec}}` |
| `map.setFeatureState` | `map.setFeatureState` | `event.target.setFeatureState` from a `map.on` handler |
| `mapLib` option | `mapLib` prop | `@mapLib` (new, optional) |
| (no equivalent) | (no equivalent) | `@cacheKey`: keep the map, its sources and layers across renders |

## Example parity

The twelve examples the brief named, plus one, ported from Mapbox GL JS's examples. All 13 run live
on the docs site on MapLibre GL JS with OpenFreeMap tiles.

| Mapbox example | Page | Ported | Notes |
| --- | --- | --- | --- |
| Add a default marker | examples/add-a-marker | yes | The block is the marker element, so the demo draws its own pin (no default pin: by design of `map.marker`). |
| Display a popup on click | examples/popup-on-click | yes | |
| Add a GeoJSON line | examples/geojson-line | yes | |
| Add a GeoJSON polygon | examples/geojson-polygon | yes | |
| Create and style clusters | examples/cluster | yes | Same USGS earthquakes data, vendored. `getClusterExpansionZoom` is a promise in MapLibre 5. |
| Create a heatmap layer | examples/heatmap-layer | yes | Same data. |
| Display buildings in 3D | examples/3d-buildings | yes | OpenMapTiles `building` layer (`render_height`) instead of Mapbox Streets' `composite`. |
| Fly to a location | examples/flyto | yes | |
| Fit to the bounds of a LineString | examples/zoomto-linestring | yes | |
| Create a hover effect | examples/hover-styles | yes | US states GeoJSON vendored (81 KB). |
| Add a custom control | examples/custom-control | yes | Port of the IControl sample; toggling shows removal with the block. |
| Add 3D terrain to a map | examples/add-terrain | yes | AWS Terrain Tiles (Terrarium) instead of Mapbox DEM, with hillshade instead of satellite. |
| Animate a point | examples/animate-point-along-line | yes | Tracked state into `@options.data`: no map calls. |

13/13 ported, 2 with substitute free data (3D buildings, terrain). With `<MapboxGl>` and a Mapbox
style the template code is the same; only the import and the style change.

## Adaptations

Changes in behaviour. None changes an argument, a yield or a service; Prysmex's uses are pinned by
`tests/integration/components/library-contract-test.gjs` and the per-library tests.

1. **New optional `@mapLib`** on the map component, and the new `/maplibre` entry. Without
   `@mapLib`, `<MapboxGl>` loads mapbox-gl exactly as before.
2. **Peer dependencies.** `mapbox-gl` (^3.24) and `maplibre-gl` (>=4 <6) are both optional peers. An
   app that uses `<MapboxGl>` must still install mapbox-gl, as today; pnpm no longer warns when it
   is missing.
3. **CSS moved** from the shared implementation into each entry: `<MapboxGl>` imports mapbox-gl's
   CSS, `<MaplibreGl>` maplibre-gl's. Same result for existing apps.
4. **Loader**: the access token is set only when the library has `accessToken` (maplibre has
   none); `supported()` is called only when it exists (maplibre 2+ dropped it). mapbox-gl takes the
   same path as before.
5. **`map.terrain` merge order.** Before, the default `url` and `tileSize` overwrote the ones the
   caller passed, so a custom DEM was impossible. Now the caller's `url`, `tiles` and `tileSize`
   win, and `tiles` drops the default `url`. **A call without a source spec is unchanged** (Prysmex's
   call, `{{mapboxGlTerrain undefined undefined map=map sourceId="terrain"}}`, is pinned by a test).
   A caller that passed its own `url` and relied on it being ignored would now get its own URL.
6. **Sources are removed with their block.** Before, the "is a layer still using this source?"
   check ran in the source's `willDestroy`, before its layers' `willDestroy`, so a source with
   layers was never removed: it stayed on the map after the block was gone. Now the check runs
   after render, and also counts live source components (so a re-render that swaps a source under
   the same id keeps it) and any layer on the map that uses it (so a layer added outside the addon
   keeps it). Cached maps (`@cacheKey`) still keep their sources. Risk: code that relied on the
   leaked source still being on the map after its component left. That code would now need the
   source to stay rendered.
7. **`@onClose` no longer fires when a new `@lngLat` reopens a closed popup** (mapbox-gl only).
   Reopening called `popup.remove()` on the closed popup, and mapbox-gl fires `close` on every
   `remove()`; maplibre-gl doesn't. Found when the mapbox-gl half of the suite first ran in CI.
   Prysmex passes no `@onClose`, so it sees no difference.
8. **`sideEffects`** in package.json: `**/*.css`, plus the test and demo app (needed for the test
   build). Bundlers may drop unused modules of the addon.

## Added in 4.1: arguments that follow state

Additive only: every new argument is optional, a map without them makes no extra map calls, and
the existing tests run unchanged. `tests/integration/components/map-arguments-test.gjs` pins it
with call counts (`jumpTo`, `setStyle`, `moveLayer`, `addLayer`, `setPaintProperty`, …).

- **Camera:** `@center`, `@zoom`, `@bearing`, `@pitch` win over `@initOptions` at creation and move
  the map (`@cameraTransition`: jump, ease, fly) when they change. Skipped when the map already
  shows the value (state copied back on `moveend` doesn't loop). A map reused through `@cacheKey`
  is not moved on reattach.
- **Settings:** `@minZoom`, `@maxZoom`, `@maxBounds`, `@cursor`, `@projection`, `@light`, `@fog`
  (mapbox-gl), `@sky` (maplibre-gl). Methods called by name; a missing one warns once.
- **Style:** `@mapStyle` swaps the style with `setStyle(style, { diff: false })`. A per-map tracked
  epoch (`-private/style-state.ts`, a WeakMap keyed by the map) is bumped on the next
  `style.load`; sources, layers, images, terrain and the style settings read it and add
  themselves back. Not a curried argument: a change never re-creates the yielded components.
- **`@before`** moves the layer with `moveLayer` when it changes, never on the first run; a missing
  target is skipped. Prysmex's `getLayerAbove` value is computed once, so it never moves.
- **Sources:** `url` (image, vector, raster) and `tiles` (raster) are set again when their value
  changes. The 4.0 branches (`setData`, `setCoordinates`, vector `setTiles`) are untouched.
- **`map.image`:** `@imageId` with `@url` or `@image`, block rendered once added. Handles
  `loadImage` with a callback (mapbox-gl) or a promise (maplibre-gl 4+).
- **`@id`** registers the map on the new `mapbox-gl-maps` service (looked up only when used).
- **`setupMapLoadWaiting(hooks)`** (`/test-support`): opt-in test waiter for map loads. Opt-in
  because a map that never loads would hold every `settled()` of an app's suite. Adds
  `@ember/test-waiters` as a dependency (it is in every Ember app already).
- **Types:** `MapboxGlArgs`, `MapboxGlSignature`, `MapboxGlYield` take the map class, defaulting to
  mapbox-gl's; `/maplibre` exports `MaplibreGl*` with `maplibregl.Map`. Prysmex's
  `PrysmexMapYieldedMap extends MapboxGlYield` compiles unchanged (the yield only gains `image`).

Left out: cluster and hover-state helpers (the [cluster](docs/examples/cluster.md) and
[hover](docs/examples/hover-styles.md) examples show the pattern with `map.on` and
`map.instance`), and `@sourceId` changes (render under a new id instead).

## Tests

- `tests/helpers/libraries.js`: `forEachLibrary(name, cb)` runs a module on maplibre-gl always and
  on mapbox-gl when `VITE_MAPBOX_ACCESS_TOKEN` is set (otherwise a visible `skip`). Selectors use the
  library's class prefix; popup closing uses each library's event (`preclick` vs `click`).
- Per library: map options, `@initOptions`, `@mapLoaded` once, yields, `...attributes`, error to
  `else`, `@mapLib`, teardown removes the map, cache reuse with `@mapReloaded` and metadata,
  `map.on` subscribe/switch/unsubscribe and `layerId`, `map.control` add/replace/remove, source and
  layer removed with their block, source swap under the same id, marker follows `@lngLat`,
  `@classes`, popup `@lngLat`/`@onClose`/reopen, terrain.
- Contract (no token, fake libraries): tokenless `<MapboxGl>` reaches `else`; the token and options
  reach the library; a namespace without `default` works; `supported() === false` reaches `else`
  with the same message; Prysmex's terrain call.
- Results: Ember 6.12, 52 pass, 5 skipped (mapbox half, no token here), 0 fail. Ember 5.8 LTS with
  the compat build: 52 pass. **The mapbox-gl half has not run in this effort** (no token in the
  sandbox); CI runs it once the `MAPBOX_ACCESS_TOKEN` secret exists.

## Docs site

VitePress in `docs/` (private workspace package), built against the addon's `dist/`. Each example
is a `.gts` in `docs/demos/`, rendered with Ember's `renderComponent` into a Vue `<EmberDemo>`
(client only), and shown with its source. Lessons from ember-flow applied: `v-pre` on inline code,
`owner` from a booted `Application` with `modules`, base-prefixed data URLs. `docs-smoke.mjs` loads
every page in Chromium (SwiftShader) and fails on console errors, failed requests, broken images, a
missing title or description, an empty dist, or a demo whose map never reaches `idle`.

## Risks

| Risk | Mitigation |
| --- | --- |
| The source-removal fix (adaptation 6) changes what Prysmex sees after a source's block leaves. | Pinned by tests on both libraries; check Prysmex's map screens before releasing 4.1. |
| mapbox-gl half untested here. | CI with the secret; `VITE_REQUIRE_MAPBOX_TOKEN` makes a missing token fail. |
| Docs depend on OpenFreeMap and AWS tiles at build-check time. | Both free and keyless; the smoke check would flag an outage as failed requests. |
| Types are mapbox-gl's even for `<MaplibreGl>` (`map.instance` is typed `mapboxgl.Map`). | Documented; generic types are a proposal. |
| `sideEffects` lets bundlers drop modules. | Verified on the test app and docs builds; the only side effects are CSS imports. |
| Classic ember-cli apps get `<MapboxGl>` from the app tree, never `<MaplibreGl>`. | MapLibre is import-only (`.gjs`/`.gts`); documented. |

## Milestones

| | | |
| --- | --- | --- |
| M0 | Audit, this document | done |
| M1 | MapLibre support behind the frozen API (`/maplibre`, `@mapLib`), tests on both libraries, contract tests | done (mapbox half pending a token) |
| M2 | VitePress site: guides, API reference, 13 live examples, home, og card | done |
| M3 | Smoke check, screenshots, CI (lint, types, publint, try matrix, docs), docs deployed by hand to Vercel (`pnpm docs:deploy`), publish workflow, RELEASE.md | done; needs the maintainer's one-time setup |
| M4 | Release 4.1.0 (minor: new entry and argument) after checking Prysmex | maintainer |
| M5 | Proposals below, as a major | to decide |

## MapLibre 6

Not supported yet; the peer range stops at 5. maplibre-gl 6 loads its worker from a separate file
(`dist/maplibre-gl-worker.mjs`), located at run time next to the main module. A bundled app moves the
main module, so the worker 404s ("Worker failed to load") and no map loads. Verified on 6.21 in
this suite: 26 of 29 maplibre tests fail that way. With the worker's URL set before the first map
(`setWorkerUrl`), all of them pass but four, which failed on maplibre 5 as well (a test-setup
problem with Ember 7's test helpers, fixed since).

How an app sets it depends on its bundler. With Vite:

```js
import workerUrl from 'maplibre-gl/dist/maplibre-gl-worker.mjs?worker&url';

const loadMaplibre = () =>
  import('maplibre-gl').then((maplibre) => {
    maplibre.setWorkerUrl(workerUrl);
    return maplibre;
  });
// <MaplibreGl @mapLib={{loadMaplibre}}> or <MapboxGl @mapLib={{loadMaplibre}}>
```

To support 6 in the addon: a documented `setWorkerUrl` step per bundler (Vite, ember-auto-import's
webpack), or a config key (`mapboxGlConfig.configure({ maplibreWorkerUrl })`) the loader applies;
then raise the peer range and the docs to 6.

## Proposals

Not implemented unless marked: each changes or adds API. Ordered by value.

### Ember

1. **Modifiers instead of `@ember/render-modifiers`.** The map component uses `{{did-insert}}` to
   get its element. A function modifier (or `ember-modifier` class modifier) owns setup and
   teardown in one place and drops a dependency that the Ember team recommends against.
2. **Helpers with side effects → modifiers or resources.** `map.on`, `map.control` and
   `map.terrain` are class helpers that do work and return nothing. As modifiers
   (`<div {{map.on "click" this.clicked}}>`) or resources they would have a clear lifecycle; as
   plain functions with `registerDestructor` they would be lighter. Keep the helper forms as
   aliases for a major.
3. **Done in 4.1, opt-in** (`setupMapLoadWaiting`). **Test waiters.** Wrap the loader's promise in `@ember/test-waiters` (`waitForPromise`) so
   `await render()` and `settled()` wait for the map. Apps' tests could drop `waitFor` for the
   block.
4. **Partly done in 4.1:** `@id` + the `mapbox-gl-maps` service reach a map from outside its block,
   with no new dependency. **Provide/consume context** (`ember-provide-consume-context`) instead of threading `map=` through
   every yielded component. It would let `<MapLayer>` work anywhere inside a map without
   `source.layer` currying, and make standalone imports simpler.
5. **Plain functions as helpers** (Ember 4.5+) for anything stateless, and the Ember 7.1 built-in
   keywords (`on`, `fn`, `hash`, `array` without imports) in examples once the floor allows.
6. **Drop `ember-resources`** for a native `cached` getter or a small effect: one `@use` per
   component.
7. **Drop `template-registry.ts`** when loose mode is no longer a target.

### Library-agnostic API

8. **Done in 4.1.** **Generic types per library**: `MapboxGlSignature<TMap>` so `map.instance` is `maplibregl.Map`
   under `<MaplibreGl>`. Today it is typed as mapbox-gl's.
9. **CSS-free entries** (`/mapbox/no-css`, `/maplibre/no-css`) for apps that ship the stylesheet
   themselves.
10. **`exports` per library and no app tree for MapLibre**: let ember-cli apps opt in to
    `<MaplibreGl>` through the app tree, or document import-only.

### Fixes that change behaviour

11. **Loader errors keep their cause.** A tokenless `<MapboxGl>` reaches `else` with "An unknown
    error occurred": mapbox-gl throws synchronously and the loader replaces the error. Pass the
    original as `cause`.
12. **`@classes` with several classes.** It is passed to `classList.add` as one string, so
    `"a b"` throws. Split on whitespace.
13. **`minzoom: 0` is ignored on update** (`if (layer.minzoom || layer.maxzoom)`). Check for
    `!== undefined`.
14. **Not every pre-load error should be fatal.** The loader rejects on the first `error` event
    before `load`, so one failed tile or sprite request while the map loads sends the whole map to
    `else` (from reading the code; not reproduced). Reject only on style errors, log the rest.
15. **`map.control` reads private `_controls` and `_container`** to find and hide cached controls.
    Keep a map of controls in the helper instead.
16. **`@before` done in 4.1** (moves on change). **`@sourceId` is read once:** documented.
