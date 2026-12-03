# Beat Em Up Template

A 2D side-scrolling beat 'em up prototype set in an anime-inspired cyberpunk city. The project is focused on modular combat, interchangeable cybernetic prosthetics, and a small playable urban encounter.

## Requirements

- Godot 4.7 or a compatible Godot 4.x release
- GDScript

The exact engine features configured in this project are recorded in `project.godot`.

## Project structure

- `project.godot` - Godot project configuration and main scene
- `main.tscn` - project entry scene
- `scenes/` - reusable scenes and level files
  - `player.tscn` - movable `CharacterBody2D` player
  - `test_level.tscn` - small movement test environment
  - `hud.tscn` - top-left player portrait, level, HP, and energy display
- `scripts/` - gameplay and utility scripts
  - `main.gd` - entry-scene wiring validation
  - `player.gd` - lane movement, normalization, facing, and jump handling
  - `hud.gd` - top-left level, HP, and energy display values
- `resources/` - reusable resource definitions and configuration
- `assets/` - art, audio, fonts, and other game assets
- `GAME_DESIGN.md` - gameplay scope and design direction
- `AGENTS.md` - development guidelines
- `icon.svg` - temporary player visual and project icon

## Open and run

1. Open Godot 4.
2. Choose **Import** from the Project Manager.
3. Select `project.godot` in the project root.
4. Open the project, then press **F5** or use **Run Project**.

## Initial controls

- Arrow keys: move horizontally and vertically in the fighting lane
- Enter or Space: jump
- Q: punch combo; tap or press repeatedly for hits 1, 2, and 3
- WASD custom actions can be configured in Godot's Input Map for WASD controls

## Current milestone

Prototype foundation: main scene, test level, player scene, normalized lane movement, facing direction tracking, and a separate visual jump prototype.
