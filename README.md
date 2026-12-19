# 3D Dice Roller (Godot 4)

A Godot 4 dice roller with procedural polyhedral dice, rigid-body physics, persistent selections, and an organized top-down result view.

## Features

- Up to 10 of each of `d4`, `d6`, `d8`, `d10`, `d12`, `d20`, and `d100`.
- Standard relative RPG dice sizing, with a faceted 100-sided d100.
- Centered drops, collision repulsion, a large containment tray, and settle handling.
- Per-type rows sorted by result, aligned upward-facing values, hover callouts, and totals.
- Collapsible selection panel; Physics and Sound toggles.
- Dice counts persist between sessions.
- WAV roll, collision, and completion audio.
- Godot 4 Compatibility renderer.

## Run

```bash
godot --editor --path /path/to/dice-roller
godot --path /path/to/dice-roller
```

Choose counts from 0–10 and select **Roll Dice**. The selections are saved after every roll.

## Structure

- `scenes/main.tscn`: Minimal startup scene.
- `scripts/main.gd`: Environment, drops, rolling, grouping, camera, and results.
- `scripts/gui.gd`: Persisted controls and result totals.
- `scripts/die.gd`: Physics, markings, hover callouts, and settling.
- `scripts/die_mesh_factory.gd`: Geometry, face values, and collision shapes.
- `scripts/tower_builder.gd`: Large tray and perimeter lip.
- `scripts/audio_manager.gd`: Audio autoload.
- `audio/`: Roll, win, and lose sounds.

## Verification

```bash
godot --headless --editor --path . --quit
godot --headless --path . --quit-after 3
```

