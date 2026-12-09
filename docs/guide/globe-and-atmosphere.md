---
description: Show the map as a globe with an atmosphere, switch projections from state, and spin the globe until the user takes over.
---

# Globe and atmosphere

## The globe

`@projection` sets the map's projection, and changes it when the argument changes. The value is the library's own:

```gjs
{{! MapLibre GL JS 5 }}
<MaplibreGl @projection={{hash type="globe"}} as |map|>…</MaplibreGl>

{{! Mapbox GL JS }}
<MapboxGl @projection="globe" as |map|>…</MapboxGl>
```

Pass a constant, or a value from tracked state, to switch projections:

```js
const PROJECTIONS = { globe: { type: 'globe' }, mercator: { type: 'mercator' } };

get projection() {
  return PROJECTIONS[this.mode];
}
```

MapLibre's globe turns into a flat Mercator map as you zoom in, so the same map works for "the whole world" and "a street". Sources, layers, markers and terrain keep working on the globe. [Custom layers](./custom-layers) need shaders written for it (MapLibre passes `shaderData` for that); the Three.js recipe there assumes Mercator. Mapbox's Standard style uses the globe by default.

## Sky and atmosphere

The glow around the globe and the haze on the horizon come from `@sky` on MapLibre and `@fog` on Mapbox GL JS. Both are set again after a new `@mapStyle`, since a style brings its own.

```js
// MapLibre GL JS: @sky
const sky = {
  'sky-color': '#0b1a3d',
  'horizon-color': '#3a6ee8',
  'fog-color': '#0b1a3d',
  'horizon-fog-blend': 0.7,
  // the atmosphere glows at low zoom and fades out from zoom 5 to 7
  'atmosphere-blend': ['interpolate', ['linear'], ['zoom'], 0, 1, 5, 1, 7, 0],
};

// Mapbox GL JS: @fog
const fog = {
  color: 'rgb(186, 210, 235)',
  'high-color': 'rgb(36, 92, 223)',
  'horizon-blend': 0.02,
  'space-color': 'rgb(11, 11, 25)',
  'star-intensity': 0.6,
};
```

The space behind a MapLibre globe is transparent: what shows there is the map element's background. [A spinning globe](../showcase/globe-spin) sets a dark radial gradient on the map's element with a CSS class.

The same sky colours the horizon of a [tilted map over terrain](./3d-and-terrain), as in the [terrain flyover](../showcase/terrain-flyover).

## Spinning the globe

A spin is a chain of one-second eases with linear easing, each one started by the previous one's `moveend`. Listeners pause it while the user holds the map:

```gjs
export default class Spinning extends Component {
  interacting = false;

  spin = () => {
    if (this.interacting || !this.map || this.map.getZoom() > 5) return;
    const center = this.map.getCenter();
    center.lng -= 360 / 90; // one turn in 90 seconds
    this.map.easeTo({ center, duration: 1000, easing: (n) => n });
  };

  grab = () => (this.interacting = true);
  release = () => {
    this.interacting = false;
    this.spin();
  };

  mapLoaded = (map) => {
    this.map = map;
    map.once('idle', this.spin);
  };

  <template>
    <MaplibreGl @projection={{hash type="globe"}} @mapLoaded={{this.mapLoaded}} as |map|>
      {{map.on "moveend" this.spin}}
      {{map.on "mousedown" this.grab}}
      {{map.on "mouseup" this.release}}
    </MaplibreGl>
  </template>
}
```

A spin keeps the map moving, so the map never fires `idle` while it turns. Start it after the first `idle`, as above.

## Lines on a globe

A straight GeoJSON line between two far-apart points is drawn straight in Mercator, not along the shortest route on the globe. To draw great circles, interpolate points along the arc. Keep the longitudes continuous across ±180, or an arc across the Pacific is drawn the long way round. [Live flights](../showcase/live-flights) does both, with a few lines of math in `greatCircle()`.
