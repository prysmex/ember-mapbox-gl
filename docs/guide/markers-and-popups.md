---
description: Markers and popups whose content is a template, and that follow their arguments.
---

# Markers and popups

## Markers

`map.marker` puts its block on the map at `@lngLat`. The block **is** the marker: style it as you like.

```gjs
<map.marker @lngLat={{this.position}} @initOptions={{hash anchor="bottom"}} as |marker|>
  <img src="/pin.svg" alt="" />
  <marker.popup>Our office</marker.popup>
</map.marker>
```

| Argument | |
| --- | --- |
| `@lngLat` | Where the marker goes. Required. The marker moves when it changes. |
| `@initOptions` | [Marker options](https://docs.mapbox.com/mapbox-gl-js/api/markers/#marker-parameters) (`anchor`, `offset`, `draggable`, …), over the config service's `marker` defaults. Read once. |
| `@classes` | A class name for the marker element. |

`marker.popup` is a popup attached to the marker: it opens when the marker is clicked.

Since the block is the marker element, the library's default pin is not drawn: put your own pin in the block (see [Add a marker](../examples/add-a-marker)).

## Popups

`map.popup` opens a popup at `@lngLat`; its block is the content.

```gjs
{{#if this.selected}}
  <map.popup @lngLat={{this.selected.lngLat}} @onClose={{this.unselect}}>
    {{this.selected.name}}
  </map.popup>
{{/if}}
```

| Argument | |
| --- | --- |
| `@lngLat` | Where the popup opens. Changing it moves the popup, and reopens it if it was closed. |
| `@initOptions` | [Popup options](https://docs.mapbox.com/mapbox-gl-js/api/markers/#popup-parameters) (`closeButton`, `closeOnClick`, `maxWidth`, …), over the config service's `popup` defaults. Read once. |
| `@onClose` | Called when the popup closes (close button, or a click on the map). |

The block gets `popup.on`, to listen to the popup's own events: `{{popup.on "open" this.opened}}`.

The usual pattern is a popup rendered while something is selected, cleared in `@onClose`: see [Display a popup on click](../examples/popup-on-click).
