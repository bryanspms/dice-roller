# Dice Roller Architecture

## Runtime

- `project.godot` configures Godot 4.8, the Compatibility renderer, and a 1600×1000 resizable viewport.
- `scenes/main.tscn` instantiates `scripts/main.gd`.
- All 3D geometry, UI, lighting, and collision resources are created programmatically.
- Each roll supports at most 10 dice of seven types, for 70 dice total.

## Modules

- `scripts/main.gd` owns the environment, centered spawn grid, roll timer, collision-driven settling, type-grouped final layout, adaptive camera framing, and lighting transitions.
- `scripts/die.gd` owns rigid-body physics, collision repulsion, final face orientation, result markings, hover callouts, and mesh footprint calculations.
- `scripts/die_mesh_factory.gd` owns geometry and collision shapes for d4, d6, d8, d10, d12, d20, and the 100-face d100. It also defines standard relative sizes and face-value mapping.
- `scripts/gui.gd` owns the collapsible dice-count panel, roll/exit actions, toggles, totals, and persistent dice-count storage in `user://dice_counts.cfg`.
- `scripts/tower_builder.gd` owns only the current large 18×14 containment tray and raised perimeter lips.
- `scripts/audio_manager.gd` loads the WAV files from `audio/` and plays roll, collision, and completion sounds.

## Result Layout

Dice are grouped by type, with each type restricted to its own row and values descending within the row. Rows are wrapped according to tray width, use measured die footprints, and are dynamically framed without clipping. Selected result faces point upward; hover callouts provide redundant readable values.

## Deferred Work

An actual dice tower, with a reliable inlet, baffles, exit chute, and sequential release, is intentionally not part of the current runtime. The existing `tower_builder.gd` name is historical; today it builds only the tray and lips.

