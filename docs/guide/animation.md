---
description: Animate data, paint, the camera and images on the map from Ember state, at 60 frames a second, and clean up after yourself.
---

# Animation and real-time data

Most map animation in Ember is state that changes on every frame, read by components that update the map. Moving points, a line that fills in, a camera that follows something: each comes down to one of a few patterns, and each one has a showcase that pushes it.

| Pattern | What changes each frame | Showcase |
| --- | --- | --- |
| Data | A source's `data` | [Live flights](../showcase/live-flights) |
| Paint | A layer's `paint` or `layout` | [Terrain flyover](../showcase/terrain-flyover) |
| Camera | `@center` or the map's camera | [Terrain flyover](../showcase/terrain-flyover), [Globe](../showcase/globe-spin) |
| Images | An animated image's pixels | [Live flights](../showcase/live-flights) (airports) |
| WebGL | A custom layer's scene | [Three.js drones](../showcase/threejs-drones) |

## The animation loop

A component starts a `requestAnimationFrame` loop, and cancels it when it's destroyed:

```js
import { registerDestructor } from '@ember/destroyable';

export default class Animated extends Component {
  @tracked t = 0;
  frame = 0;

  constructor(owner, args) {
    super(owner, args);
    registerDestructor(this, () => cancelAnimationFrame(this.frame));
  }

  mapLoaded = (map) => {
    // Start once the map has drawn its first full frame.
    map.once('idle', () => (this.frame = requestAnimationFrame(this.tick)));
  };

  tick = (now) => {
    this.t = now / 1000;
    this.frame = requestAnimationFrame(this.tick);
  };
}
```

- **Start after `idle`.** The map fires `idle` once its tiles are loaded and nothing moves. Starting there keeps the first load fast, and gives tests and screenshots a stable first frame.
- **Use the frame's timestamp, not a counter.** Frames don't come at a fixed rate (and stop in background tabs). Move things by elapsed time, and cap a long gap so a returning tab doesn't jump.
- **Cancel on destroy.** `registerDestructor` stops the loop when the component goes away, before the map does.

## Data

Give a source data that comes from tracked state, and replace that state each frame. The source sees new `data` and calls `setData`:

```gjs
get planes() {
  return {
    type: 'geojson',
    data: { type: 'FeatureCollection', features: this.flights.map(toFeature) },
  };
}

<template>
  <map.source @options={{this.planes}} as |source|>
    <source.layer @layer={{planeLayer}} />
  </map.source>
</template>
```

`setData` sends the GeoJSON to a web worker to be cut into tiles, so its cost grows with the data:

- **Split what moves from what doesn't.** [Live flights](../showcase/live-flights) sends 70 points and 70 trails every frame. The 70 full routes only change when a plane lands, so they're in their own tracked field and their own source.
- **A few thousand moving features are fine.** For tens of thousands, move them in a [custom layer](./custom-layers) or with [deck.gl](./deck-gl), which update GPU buffers instead of re-tiling.
- **Highlights belong in feature state.** To restyle a feature without moving it (hover, selection), use [feature state](./feature-state), or a paint expression that reads one value. Neither needs new data.

## Paint and layout

A layer whose `@layer` is a getter over tracked state gets its `paint` and `layout` set again when that state changes. [Terrain flyover](../showcase/terrain-flyover) colours the walked part of a route from one number:

```js
get routeLine() {
  return {
    type: 'line',
    paint: { 'line-gradient': ['step', ['line-progress'], '#e04e39', this.progress, '#3a6ee8'] },
  };
}
```

(`line-progress` needs `lineMetrics: true` on the GeoJSON source.) Each change sets every paint and layout property of the layer, which is cheap: no data is sent.

## Camera

- **Follow something:** bind `@center` (and `@zoom`, `@bearing`, `@pitch`) to the moving thing's position. With the default `@cameraTransition` (`'jump'`), the camera keeps up frame by frame. [Live flights](../showcase/live-flights) follows the plane you click.
- **Place the camera yourself:** for cinematic shots, compute the camera each frame and call `jumpTo`. `map.calculateCameraOptionsFromTo(from, altitude, to, targetAltitude)` turns "the camera is here, looking at that" into a center, zoom, pitch and bearing. See [Camera choreography](./camera-choreography).
- **A continuous motion** like a spinning globe can be a chain of `easeTo` calls with linear easing, each one started from the previous one's `moveend`. See [Globe and atmosphere](./globe-and-atmosphere).

Whichever you use, hand the camera back when the user grabs the map: `{{map.on "dragstart" this.stopFollowing}}`.

## Animated images

`map.image` takes an animated image, which is any object with `width`, `height`, `data` and a `render()` method. The map calls `render()` before each frame: draw the next frame into `data` and return `true`.

```js
function pulsingDot(size = 120) {
  let ctx, map;
  return {
    width: size,
    height: size,
    data: new Uint8ClampedArray(size * size * 4),
    onAdd(m) {
      map = m;
      ctx = document.createElement('canvas').getContext('2d');
      ctx.canvas.width = ctx.canvas.height = size;
    },
    render() {
      const t = (performance.now() % 1500) / 1500;
      ctx.clearRect(0, 0, size, size);
      // … draw the frame for t …
      this.data = ctx.getImageData(0, 0, size, size).data;
      map.triggerRepaint();
      return true;
    },
  };
}
```

```gjs
<map.image @imageId="pulsing-dot" @image={{this.dot}} @options={{hash pixelRatio=2}}>
  <map.source @options={{this.places}} as |source|>
    <source.layer @layer={{hash type="symbol" layout=(hash icon-image="pulsing-dot")}} />
  </map.source>
</map.image>
```

Static pictures can be drawn the same way, once: [Live flights](../showcase/live-flights) draws its plane on a canvas and passes the `ImageData`.

## Tests

The addon's test waiters cover loading (images, and maps when you opt in: see [Testing](./testing)), not your animation loops: `await settled()` doesn't wait for a `requestAnimationFrame` loop, and a loop doesn't keep it waiting. In tests, give the component an argument that turns the animation off, or advance its state by hand and assert on that.
