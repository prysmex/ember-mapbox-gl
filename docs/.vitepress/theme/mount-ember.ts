/**
 * The bridge between VitePress (Vue) and Ember. Everything that touches Ember at runtime lives here
 * and in `docs/demos/`, and is only ever loaded in the browser (see EmberMount.vue).
 *
 * `renderComponent` renders a component into an element with no router or resolver. Its default
 * owner is a plain `{}`, which has no `lookup()`, and ember-mapbox-gl's components inject two
 * services (`map-cache` and `mapbox-gl-config`). So the demos get a real owner: one application
 * instance with both services registered (what an app on the strict resolver does in its
 * `modules`), shared by every demo on the page.
 *
 * The demos run on MapLibre GL JS with OpenFreeMap's free tiles: no token, no Mapbox bill.
 * `<MapboxGl>` takes the same arguments; see the getting started guide.
 */
import Application from '@ember/application';
import { renderComponent } from '@ember/renderer';

import MapCacheService from '@prysmex-engineering/ember-mapbox-gl/services/map-cache';
import MapboxGlConfigService from '@prysmex-engineering/ember-mapbox-gl/services/mapbox-gl-config';
import MapboxGlMapsService from '@prysmex-engineering/ember-mapbox-gl/services/mapbox-gl-maps';

import type ApplicationInstance from '@ember/application/instance';

let ownerPromise: Promise<ApplicationInstance> | undefined;

async function createOwner(): Promise<ApplicationInstance> {
  await instrumentMaps();

  // Ember 7 applications use the strict resolver: everything they look up is in `modules`.
  const app = Application.create({
    autoboot: false,
    rootElement: document.createElement('div'),
    modules: {
      './services/map-cache': MapCacheService,
      './services/mapbox-gl-config': MapboxGlConfigService,
      './services/mapbox-gl-maps': MapboxGlMapsService,
    },
  });
  await app.boot();

  const instance = app.buildInstance();
  await instance.boot();

  // The default style of every demo map; a demo can still pass its own in @initOptions.
  (instance.lookup('service:mapbox-gl-config') as MapboxGlConfigService).configure({
    map: { style: 'https://tiles.openfreemap.org/styles/liberty' },
  });

  return instance;
}

/**
 * Docs-only instrumentation: mark every map container with `data-map-state` ("loading", then
 * "idle" on the map's first `idle` event, or "error"). The docs smoke check and the screenshot
 * script wait on it, so they never assert on a half-drawn map. The demos stay plain
 * ember-mapbox-gl code you can copy.
 */
async function instrumentMaps() {
  const mod = (await import('maplibre-gl')) as { default?: typeof import('maplibre-gl') };
  const maplibregl = (mod.default ?? mod) as typeof import('maplibre-gl');
  const Base = maplibregl.Map;
  if ((Base as unknown as { docsInstrumented?: boolean }).docsInstrumented) return;

  class InstrumentedMap extends Base {
    static docsInstrumented = true;
    constructor(...args: ConstructorParameters<typeof Base>) {
      super(...args);
      const container = this.getContainer();
      container.dataset.mapState = 'loading';
      this.once('idle', () => (container.dataset.mapState = 'idle'));
      this.on('error', (e) => {
        container.dataset.mapState = 'error';
        container.dataset.mapError = String(e.error?.message ?? e);
      });
    }
  }
  (maplibregl as { Map: typeof Base }).Map = InstrumentedMap;
}

export async function mount(component: object, into: Element): Promise<{ destroy(): void }> {
  ownerPromise ??= createOwner();
  const owner = await ownerPromise;
  return renderComponent(component, { into, owner });
}
