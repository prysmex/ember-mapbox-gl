---
description: Story maps, flyovers, synchronised maps and follow cams, built from camera arguments that follow your state.
---

# Camera choreography

The camera arguments (`@center`, `@zoom`, `@bearing`, `@pitch`) make the camera a function of your state. Most camera work becomes: decide what the state is, and let the map follow. This page goes from the simplest case, a camera that reads state, to one placed by hand on every frame.

## Story maps

A story map is a list of camera positions and a way to choose one. [The volcano story map](../showcase/story-map) chooses by scroll position:

```gjs
const CHAPTERS = [
  { title: 'Mount Fuji', center: [138.7274, 35.3606], zoom: 10.6, pitch: 64, bearing: -20 },
  { title: 'Etna', center: [14.9934, 37.751], zoom: 10.5, pitch: 60, bearing: 160 },
];

export default class Story extends Component {
  @tracked active = 0;

  get chapter() {
    return CHAPTERS[this.active];
  }

  <template>
    <MaplibreGl
      @center={{this.chapter.center}}
      @zoom={{this.chapter.zoom}}
      @pitch={{this.chapter.pitch}}
      @bearing={{this.chapter.bearing}}
      @cameraTransition="fly"
    >
      {{! chapters that set this.active on scroll or click }}
    </MaplibreGl>
  </template>
}
```

`@cameraTransition="fly"` turns each change into a `flyTo`; `"ease"` gives a gentler `easeTo` for nearby chapters. The same state can drive the rest of the map: in the showcase, the active volcano's marker turns orange through a paint expression that reads the chapter.

Over terrain, mind the zoom: at high zoom on a tall mountain, the camera ends up close to the slope. Lower the zoom (or the terrain's `exaggeration`) for high peaks.

## Following something that moves

Bind `@center` to its position. With the default `'jump'` transition, the camera stays with it on every frame:

```gjs
<MaplibreGl @center={{this.followCenter}} as |map|>
  {{map.on "dragstart" this.stopFollowing}}
</MaplibreGl>
```

```js
get followCenter() {
  return this.selected ? positionOf(this.selected) : undefined;
}
```

When the getter returns `undefined`, the map stops following and stays where it is. The `dragstart` listener clears the selection, so the user takes over as soon as they drag. [Live flights](../showcase/live-flights) follows a plane this way.

## Synchronised maps

Two maps that read the same tracked camera show the same view. To make that two-way, each map writes its camera back on `move`:

```js
moved = (side, event) => {
  if (side !== this.active) return; // the other map catching up
  const map = event.target;
  this.center = map.getCenter().toArray();
  this.zoom = map.getZoom();
  this.bearing = map.getBearing();
  this.pitch = map.getPitch();
};
```

This doesn't loop: a map already showing the camera it's given doesn't move again. Writing back only from the map under the pointer also keeps rounding differences from echoing between the two. [Swipe between two maps](../showcase/swipe-compare) puts one map on top of the other and clips the top one. Side-by-side maps work the same way.

## Flyovers

For a cinematic shot, place the camera yourself on every frame. Decide where the camera is and what it looks at, and let the map work out the rest:

```js
const target = pointAlongRoute(progress);
const ground = map.queryTerrainElevation(target) ?? 0;
const camera = destination(target, 5500, heading + 180); // 5.5 km behind
const below = map.queryTerrainElevation(camera) ?? ground; // a ridge behind the target?

map.jumpTo(map.calculateCameraOptionsFromTo(camera, Math.max(ground, below) + 3200, target, ground));
```

- `calculateCameraOptionsFromTo(from, altitude, to, targetAltitude)` (MapLibre) returns the center, zoom, pitch and bearing that put the camera at `from`, at `altitude` meters, looking at `to`. On Mapbox GL JS, use the [free camera API](https://docs.mapbox.com/mapbox-gl-js/example/free-camera-path/) (`getFreeCameraOptions` and `setFreeCameraOptions`).
- `queryTerrainElevation` gives the ground's height under a point (including the terrain's exaggeration), so the camera keeps its height above the ground, not above sea level. Check under the camera too: a ridge between the camera and its target would otherwise swallow it.
- **Smooth the heading.** Aim at the route's direction a little ahead, and ease toward it each frame (`easeAngle` in the [geo helpers](../showcase/terrain-flyover#source)). A camera that turns with every bend makes you seasick.
- **Give the camera back.** Pause the flight on `dragstart` and `wheel`.

[Terrain flyover](../showcase/terrain-flyover) combines this with a route that fills in and a marker, all driven by one `progress` value.
