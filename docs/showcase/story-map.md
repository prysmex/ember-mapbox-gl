---
description: "A scrollytelling story map with no map code: the active chapter is tracked state, and the camera arguments fly the globe from volcano to volcano in 3D."
---

# A story map: volcanoes of the world

Scroll the panel. Each chapter is a camera, and the map flies to it over 3D terrain, from a globe to Mount Fuji, Popocatépetl, Etna, Kilimanjaro, Mount St. Helens and Teide. Click a chapter to go to it.

<EmberDemo name="story-map" height="600px" />

## How it works

- **The camera is a function of state.** `@center`, `@zoom`, `@pitch` and `@bearing` read the active chapter, and `@cameraTransition="fly"` turns each change into a `flyTo`. The component never calls the map.
- **Scrolling picks the chapter.** The panel's scroll handler finds the last chapter card that has crossed the upper third of the panel. If that's a different chapter, it sets `active`.
- **The map reacts too.** The volcano markers are a circle layer whose paint compares each feature's name with the active chapter's. The active one turns orange, and `source.layer` sends the new paint to the map.
- **It's a globe with terrain.** `@projection` is `{ type: 'globe' }`. `{{map.terrain}}` adds open elevation data, and a hillshade layer shades the slopes.

The pattern, and other ways to drive the camera from state: [Camera choreography](../guide/camera-choreography).

## Source

<<< @/demos/story-map.gts
