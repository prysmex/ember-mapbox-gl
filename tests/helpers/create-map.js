import QUnit from 'qunit';

import { ACCESS_TOKEN } from './config.ts';

const ALLOWED_ERRORS = ['The operation was aborted', 'Failed to fetch'];

/**
 * Creates a bare map (no component) for the tests of the yielded components and helpers:
 * `this.map` is the map, `this.MapboxGl` the library module (mapbox-gl or maplibre-gl).
 */
export default function setupMap(hooks, lib) {
  hooks.beforeEach(async function () {
    const module = await lib.load();
    this.MapboxGl = module.default ?? module;

    if (lib.name === 'mapbox-gl') {
      this.MapboxGl.accessToken = ACCESS_TOKEN;
    }

    // The map lives in the test root, so markers and popups are found by `assert.dom` and
    // `click`. On Ember 6.12.1+, `render()` uses `renderComponent`, which empties the root
    // first: put the map's container back whenever that happens.
    const root = document.querySelector('#ember-testing');
    const container = root.appendChild(document.createElement('div'));
    this.keepMapInRoot = new MutationObserver(() => {
      if (!container.isConnected) root.appendChild(container);
    });
    this.keepMapInRoot.observe(root, { childList: true });

    await new Promise((resolve) => {
      this.map = new this.MapboxGl.Map({ container, style: lib.style });

      this.map.style.once('data', () => resolve());

      const onErr = (ev) => {
        const err = {
          message: ev.error?.message || 'unknown map error',
          event: ev,
          stack: ev.error?.stack,
        };

        if (ALLOWED_ERRORS.includes(err.message)) {
          console.error(err.message, ev.error);
        } else {
          QUnit.onUncaughtException(err);
        }
      };

      this.map.style.on('error', onErr);
      this.map.on('error', onErr);
    });
  });

  hooks.afterEach(function () {
    this.keepMapInRoot.disconnect();
    this.map.remove();
    document
      .querySelector('#ember-testing')
      .querySelectorAll('.mapboxgl-map, .maplibregl-map')
      .forEach((el) => el.remove());
  });
}
