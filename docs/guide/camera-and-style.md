---
description: Drive the camera, the style and the map settings from arguments that follow your state.
---

# Camera, style and settings

`@initOptions` is read once. These arguments are read when the map is created **and again when they change**, so the map follows your state. They are new in 4.1, and all optional: a map without them behaves exactly as before.

<EmberDemo name="camera-and-style" />

<<< @/demos/camera-and-style.gts

## Camera

| Argument | |
| --- | --- |
| `@center` | `[lng, lat]` or `{ lng, lat }`. |
| `@zoom`, `@bearing`, `@pitch` | Numbers. |
| `@cameraTransition` | How a change moves the map: `'jump'` (the default, instant), `'ease'` or `'fly'`. |

When the map is created, each one given wins over the same key of `@initOptions`. After that, a change moves the map, with only the values that changed.

They follow your state, not the other way around: when the user pans or zooms, the arguments don't change by themselves. To keep your state in step, copy the camera back on `moveend`. The map doesn't move again for a value it already shows, so this doesn't loop:

```gjs
class Viewer extends Component {
  @tracked zoom = 3;

  moved = (event) => (this.zoom = event.target.getZoom());

  <template>
    <MapboxGl @zoom={{this.zoom}} as |map|>
      {{map.on "moveend" this.moved}}
    </MapboxGl>
  </template>
}
```

On a [cached map](./caching) shown again, the camera arguments don't move it: it comes back as it was left. A later change moves it.

## Style

`@mapStyle` takes a style URL or a style object. Changing it swaps the style; the sources, layers, images and terrain your components added come back once the new style has loaded, with their current options. Markers, popups, controls and `map.on` listeners are not part of the style and stay where they are.

```gjs
<MapboxGl @mapStyle={{if this.dark DARK_STYLE LIGHT_STYLE}} as |map|>
  <map.source @options={{this.points}} as |source|>
    <source.layer @layer={{this.circles}} />
  </map.source>
</MapboxGl>
```

- Pass stable values: a URL, or a style object kept in a constant. The style changes when the value does, so an object built anew on every render would reload the style each time.
- A layer is added back at its `@before` if that layer is on the new style, otherwise on top.
- Feature state is part of the source, so it is lost with the style: set it again if you need it.

## Settings

| Argument | | |
| --- | --- | --- |
| `@minZoom`, `@maxZoom` | Zoom limits. | Left out: no limit. |
| `@maxBounds` | `[[west, south], [east, north]]`. | Left out: no bounds. |
| `@cursor` | CSS cursor of the map canvas, e.g. `'pointer'`. | Left out: the default. |
| `@projection` | The library's own value: `'globe'` in mapbox-gl, `{ type: 'globe' }` in maplibre-gl 5. | |
| `@light` | `map.setLight()`. | |
| `@fog` | mapbox-gl only (`map.setFog()`). | |
| `@sky` | maplibre-gl only (`map.setSky()`). | |

`@projection`, `@light`, `@fog` and `@sky` are set again after a new `@mapStyle`. Once given, leaving them out keeps the last value. An argument the library has no method for (`@fog` on MapLibre, `@sky` on Mapbox) logs a warning once and does nothing.

## Performance

Each group is checked in its own template helper that runs only when one of its arguments changes, and compares the new values with the last ones it applied. A map that passes none of them makes no extra calls; a camera change makes one `jumpTo` (or `easeTo`, `flyTo`) and touches no source or layer. The addon's tests pin both.
