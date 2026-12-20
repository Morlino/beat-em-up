# Game Design: Beat 'Em Up Prototype

## Goal

Build a compact, playable 2D pixel-art urban brawler with responsive movement, readable combo combat, and small enemy groups. Keep the first stage focused and finishable.

## Visual direction

- Use bold outlines, high contrast, saturated urban colors, and clear combat silhouettes.
- Keep the dark-blue and purple base palette with bright cyan or magenta accents.
- Give characters compact, athletic proportions with slightly exaggerated shapes and expressive faces.
- Use energetic poses and readable hit reactions.
- Kai's signature features are her short purple bob, mechanical bunny ears, white cropped jacket, synthetic tail, and asymmetrical cybernetic right arm and left lower leg.
- Keep her augmentations practical, simple, and chunky enough to read in pixel art; she is not a full android.
- See `KAI_CHARACTER.md` for the full character description.
- Use River City Girls as a broad reference for arcade-brawler pacing and expressive presentation, not as a template for its specific art, characters, story, moves, UI, or stages.

## Core gameplay loop

1. Move through a compact street stage and line up with nearby enemies.
2. Start a quick attack and chain follow-up hits with deliberate timing.
3. Confirm hits with clear reactions, damage, and knockback.
4. Read enemy tells, manage spacing, and fight a small group without losing combat readability.
5. Clear the encounter and continue through the stage, or restart after defeat.

## Core mechanics

### Player movement

- Move left and right across the arena.
- Move up and down within a shallow fighting lane to line up with the enemy.
- Keep the player within the arena bounds and face them toward their horizontal movement.

### Combo attacks

- Start with a short, three-step light-attack chain on one button.
- Give each hit a clear windup, active window, and recovery; allow timed follow-ups.
- Only hit enemies that are close and aligned in the fighting lane.
- Make the final hit a stronger knockback, with readable feedback and no automatic juggling.

### Enemy

- Start with one basic enemy archetype, appearing in small groups.
- Enemies approach, telegraph close-range attacks, react to hits, and can be defeated.
- Keep group behavior simple and avoid overwhelming the player with simultaneous attacks.

### Stage flow

- Build one compact urban stage with a small number of connected encounters.
- Keep each encounter readable and provide a clear restart point.
- Defer shops, RPG progression, co-op, and multi-stage campaigns.

### Health and feedback

- The player and enemy have health.
- Display the player's health with a single HUD bar.
- Remove health when an attack connects; show a clear hit or defeat response.
- Allow the encounter to restart after a win or loss.

## Prototype scope

Include only:

1. One playable character.
2. One small, bounded urban arena.
3. One basic enemy archetype appearing in small groups.
4. Lane movement and facing direction.
5. A short combo with lane-aware hit detection, damage, and knockback.
6. Player and enemy health, a player health bar, and a restart flow.
7. Small groups of one basic enemy type across one compact stage.

## Out of scope

- Special moves and dodging.
- Interchangeable prosthetics or equipment that changes gameplay.
- Multiple enemy archetypes, large waves, and complex enemy AI.
- Energy meters, levels, experience, inventory, and progression.
- Multiple stages, shops, quests, dialogue, co-op, or an open world.

## Suggested implementation order

1. Keep the player inside the stage and make lane movement feel clear.
2. Add a timed combo and reliable lane-aware hit detection.
3. Add enemy health, hit reaction, and defeat.
4. Add simple enemy pursuit and telegraphed attacks.
5. Add small groups and tune attack pacing for readability.
6. Connect player health to the HUD and add restart handling.
7. Add only the pixel-art and sound feedback needed to make hits readable.

## Current prototype status

The prototype has player lane movement, facing, idle/walk/punch animations, a HUD, and a group of three Jackal Punks that approach Kai, avoid crowding, stagger their attacks, and signal when the area is clear. Enemy attacks are telegraphed and deal damage; one player attack can hit each overlapping enemy once. Ordinary hits cause hitstun, while the third light hit, heavy attack, and light-heavy finisher knock enemies down into a timed get-up state. Space performs a jump by lifting the visual while preserving the player's lane position; ground attacks are disabled while airborne, and aerial attacks are not implemented yet. Holding R plays a guard transition, then holds the guard pose while slowing movement, preventing attacks, and reducing incoming damage. The current sprite and animations still reflect the earlier design and do not yet match `KAI_CHARACTER.md`. Special attacks, aerial attacks, and stage flow remain to be built.
