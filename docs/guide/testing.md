---
description: Test components that render maps, with or without a Mapbox token.
---

# Testing

Maps need WebGL. Headless Chrome has it through SwiftShader; add these flags to your `testem.js`:

```js
browser_args: {
  Chrome: {
    ci: ['--headless=new', '--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--no-sandbox'],
  },
},
```

## Wait for the map

The map's block renders once the map has loaded, which takes a moment and happens outside Ember's test waiters. Wait for something inside the block:

```gjs
await render(<template>
  <MapboxGl as |map|>
    <div data-test-map-loaded></div>
  </MapboxGl>
</template>);

await waitFor('[data-test-map-loaded]', { timeout: 10_000 });
```

or capture the map with `@mapLoaded` and `waitUntil(() => this.map)`.

## Without a token

Mapbox GL JS draws nothing without a token. To test your map code in CI without one, render it with MapLibre and an inline style: no token and no network.

```js
const style = {
  version: 8,
  sources: {},
  layers: [{ id: 'background', type: 'background', paint: { 'background-color': '#fff' } }],
};
this.owner.lookup('service:mapbox-gl-config').configure({ map: { style } });
```

This addon's own suite does this: every component test runs on maplibre-gl with an inline style, and again on mapbox-gl when `VITE_MAPBOX_ACCESS_TOKEN` is set.
