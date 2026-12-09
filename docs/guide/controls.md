---
description: Add the library's controls, or your own, and remove them with their block.
---

# Controls

`map.control` adds a [control](https://docs.mapbox.com/mapbox-gl-js/api/markers/#icontrol) at a position, and removes it when it leaves the template.

```gjs
import { NavigationControl } from 'mapbox-gl'; // or 'maplibre-gl'

export default class extends Component {
  navigation = new NavigationControl();

  <template>
    <MapboxGl as |map|>
      {{map.control this.navigation "top-right"}}
    </MapboxGl>
  </template>
}
```

Positional arguments: the control, then the position (`top-left`, `top-right`, `bottom-left`, `bottom-right`). Passing a different control replaces the previous one.

Any object with `onAdd(map)`, returning its element, and `onRemove()` is a control. See [Add a custom control](../examples/custom-control).

## Cached maps

On a [cached map](./caching), give the control a name with `idName=`: when its block goes away, the control is hidden (class `hide`) instead of removed, and shown again when the map comes back.

```gjs
{{map.control this.navigation "top-right" idName="navigation"}}
```

## Overlays and tools as controls

Anything that implements the control interface goes through `map.control`, and leaves with its block: [deck.gl's `MapboxOverlay`](./deck-gl), or a drawing library like Mapbox GL Draw ([Drawing and editing](./drawing)).
