import { tracked } from '@glimmer/tracking';

/**
 * Per-map state of `@mapStyle` changes. `map.setStyle()` drops every source, layer, image and
 * terrain the components added; they read `epoch` (autotracked) and add themselves again once the
 * new style has loaded. A map whose style never changes keeps `epoch` at 0, so reading it costs
 * nothing and re-runs nothing.
 */
class StyleState {
  /** Bumped when a style set through `@mapStyle` has loaded. */
  @tracked epoch = 0;
  /** Between `setStyle()` and its `style.load`: the map can't take sources or layers yet. */
  loading = false;
  listening = false;
}

const states = new WeakMap<object, StyleState>();

export function styleState(map: object): StyleState {
  let state = states.get(map);
  if (!state) states.set(map, (state = new StyleState()));
  return state;
}

/** Reads the map's style epoch, so the caller re-runs after a new `@mapStyle` loads. */
export function consumeStyleEpoch(map: object): number {
  return styleState(map).epoch;
}

interface StyleSwappable {
  setStyle(style: unknown, options?: { diff?: boolean }): unknown;
  on(type: 'style.load', listener: () => void): unknown;
  getTerrain?(): unknown;
  setTerrain?(terrain: null): unknown;
}

/** Sets a new style; the components add their sources, layers and images back once it loads. */
export function swapStyle(map: StyleSwappable, style: unknown): void {
  const state = styleState(map);

  if (!state.listening) {
    state.listening = true;
    // One listener per map, never removed: it lives as long as the map.
    map.on('style.load', () => {
      if (!state.loading) return;
      state.loading = false;
      state.epoch++;
    });
  }

  state.loading = true;
  // maplibre-gl 5 keeps drawing the terrain while the new style loads, without a projection, and
  // throws ("reading 'shaderPreludeCode'"). The terrain helper sets it again after `style.load`.
  if (map.getTerrain?.()) map.setTerrain?.(null);
  // No diff: a diff against the current style would remove the components' sources and layers
  // anyway (they aren't in the new style), and a full load ends in one predictable `style.load`.
  map.setStyle(style, { diff: false });
}
