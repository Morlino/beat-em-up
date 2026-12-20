# Beat 'Em Up Prototype

A small 2D pixel-art urban brawler prototype. The direction is responsive lane movement, a short attack combo, small enemy groups, and clear hit feedback.

## Requirements

- Godot 4.x
- GDScript

The exact engine features configured in this project are recorded in `project.godot`.

## Project structure

- `project.godot` - Godot project configuration and main scene
- `main.tscn` - project entry scene
- `scenes/` - reusable scenes and level files
  - `player.tscn` - player character
  - `test_level.tscn` - small movement test environment
  - `hud.tscn` - prototype health, energy, and level display
- `scripts/` - gameplay and utility scripts
  - `main.gd` - entry-scene wiring validation
  - `player.gd` - lane movement, facing, and grounded attack combos
  - `hud.gd` - prototype HP, energy, and level display values
- `resources/` - reusable resources, added when needed by the small prototype
- `assets/` - art and other source assets
- `GAME_DESIGN.md` - focused MVP scope and implementation order
- `KAI_CHARACTER.md` - protagonist character and visual design
- `AGENTS.md` - development guidelines
- `icon.svg` - project icon

## Open and run

1. Open Godot 4.
2. Choose **Import** from the Project Manager.
3. Select `project.godot` in the project root.
4. Open the project, then press **F5** or use **Run Project**.

## Current prototype controls

- Arrow keys: move horizontally and vertically in the fighting lane
- Q: light attack; press up to three times within the combo window to chain
- W: heavy attack; press after the first Q in its combo window for a finisher
- Space: jump

R: hold to guard; attacks are suppressed, movement slows, and incoming damage is reduced while blocking.

E (special) is planned. Dash will later use a double-tap of a movement direction; there is no dedicated dash key. Aerial attacks are not implemented yet.

## Planned MVP

One compact urban stage, one playable character, lane movement, a short combo with hit detection, small groups of one basic enemy type, health, and a simple restart flow. Special moves, alternate loadouts, multiple stages, co-op, shops, and RPG progression are out of scope.
