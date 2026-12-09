import { setWaitForMapLoads } from './-private/mapbox-loader.ts';

interface Hooks {
  beforeEach(callback: () => void): void;
  afterEach(callback: () => void): void;
}

/**
 * Makes `await render()`, `await settled()` and the other test helpers wait until the maps rendered
 * in the test have loaded (or failed), so a test needs no `waitFor()` for them:
 *
 * ```js
 * import { setupMapLoadWaiting } from '@prysmex-engineering/ember-mapbox-gl/test-support';
 *
 * module('Integration | my map', function (hooks) {
 *   setupRenderingTest(hooks);
 *   setupMapLoadWaiting(hooks);
 *
 *   test('it renders', async function (assert) {
 *     await render(<template><MapboxGl as |map|>…</MapboxGl></template>);
 *     // the map has loaded here
 *   });
 * });
 * ```
 *
 * Only for tests whose maps do load: one that never fires `load` or `error` (a style URL that
 * never answers) holds the test until it times out.
 */
export function setupMapLoadWaiting(hooks: Hooks): void {
  hooks.beforeEach(() => setWaitForMapLoads(true));
  hooks.afterEach(() => setWaitForMapLoads(false));
}
