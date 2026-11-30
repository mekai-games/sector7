# Overgrown City (MEKAI GAMES)

Godot-ready subset of the Overgrown City kit: 169 models (towers, prefabs, streets, vehicles,
vegetation, interiors, survival props) with shared material maps, shaders, skies, decals and effects.

- `assets/` — glTF models. Texture URIs are relative to `runtime/material_maps/`: keep the two folders together.
- `runtime/` — shared maps, `moss_blend`, `leaf_wind`, mist and water shaders, HDR skies, decals, effect sprites.
- `city.tscn` — district demo (WASD, mouse, Space, Shift; F mist, 1–4 time of day, R rain).
- `architecture_review.tscn` — tower style review scene.

Run the demo from the editor with **F6** on `res://Overgrown/city.tscn`.

The demo was built for Forward+. The main project uses GL Compatibility, so fog, glass and moss read
differently there.

Grid: tower bay 4 m, floor 3.5 m, roads on a 12 m grid, rail on 8 m. Metres, Y up.

See `LICENSE.txt` for terms. The full kit (492 models, FBX, sources) stays outside this repository.
