<p align="center"><img src="docs/sector7.png" alt="Sector 7" width="520"></p>

# Sector 7

*March 17, 05:31. Lucius kisses his wife and daughter goodbye and leaves for a test at Sector 7.*
*The Pendulum was supposed to hold time still. It tore it in two.*

A first-person survival horror game about one place that exists twice: **BEFORE**, the morning of the test,
and **AFTER**, the overgrown ruin it became. The E-07 on your wrist **shifts** you between them. What is
collapsed in one era stands in the other; what is sealed in one has rotted open in the other.

Made by **Mekai Games** for **GitHub Game Off 2026** (theme: **SHIFT**).
Play it on itch.io: https://mekai-games.itch.io/sector-7

## Run from source

1. Install [Godot 4.5.1](https://godotengine.org/download) (standard build).
2. Open `project.godot`. The first import takes a few minutes.
3. Press **F5**. The game starts from the title screen.

To build: **Project → Export** has macOS and Windows presets that write to `build/`.

## Controls

| Key | Action |
|---|---|
| WASD, mouse | Move, look |
| Shift / Space / Ctrl, C | Run / jump / crouch (hold, toggle) |
| **Tab** | **Shift era (BEFORE ↔ AFTER)** |
| Q (hold) | Look into the other era through the lens |
| E | Use |
| F | Flashlight |
| Left / right click | Shoot / aim |
| R / V / G / X | Reload / strike / throw / switch weapon |
| H / B / J | Medkit / workbench / objectives |
| Esc | Pause, settings, key bindings |

## Chapters

1. **The tower**: the morning of the test, and the moment it went wrong.
2. **North Transfer**: a depot of trucks, conveyors and locked stores.
3. **Calder Square**: the city above, at dawn and decades later.
4. **Halden Cross**: Line 2 runs right under the square, down to Line S.
5. **Lab A-07**: the Pendulum, and the choice at the end of the line.

## Project layout

| Folder | Contents |
|---|---|
| `Game/` | Chapters, player, weapons, creatures, UI, audio, cinematics (GDScript) |
| `Game/Nucleo/` | Shared level base: checkpoints, saves, the two eras, health, voice lines |
| `Catalogo/`, `Overgrown/`, `Demo/` | Models and kits built for the game |
| `ThirdParty/` | CC0 and other third-party assets, with credits |

## License

The source code is under the MIT License (`LICENSE`). Art, models, music and sound are **not**: see `ASSETS.md`.
Mekai Games assets are all rights reserved and may not be reused outside this game.
