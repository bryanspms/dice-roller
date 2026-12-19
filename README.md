# 3D Dice Roller (Godot 4)

A Godot 4 dice roller with procedural 3D meshes, rigid-body physics, and audio feedback. It supports up to 10 each of `d4`, `d6`, `d8`, `d10`, `d12`, `d20`, and `d100`.

## Features

- Procedural display and collision meshes for all seven die types.
- Physics rolling, collision handling, and settle detection.
- Roll, collision, and completion audio from the WAV files in `audio/`.
- Per-type counts, roll and reroll controls, totals, and audio/physics toggles.
- Godot 4.8 Compatibility renderer configuration.

## Run

Open the project in Godot:

```bash
godot --editor --path /path/to/dice-roller
```

Or run it directly:

```bash
godot --path /path/to/dice-roller
```

Select counts for each die type and click **Roll Dice**. **Roll Again** repeats the most recent selection.

## Structure

- `main.tscn`: Minimal startup scene.
- `scripts/main.gd`: Runtime setup, spawning, settling, and results.
- `scripts/gui.gd`: Selection and result UI.
- `scripts/die.gd`: Rigid-body dice behavior.
- `scripts/die_mesh_factory.gd`: Procedural geometry and collision shapes.
- `scripts/tower_builder.gd`: Tray, walls, and baffles.
- `scripts/audio_manager.gd`: Audio autoload.
- `audio/`: Roll, win, and lose sounds.

## Verification

```bash
godot --headless --editor --path . --quit
godot --headless --path . --quit-after 3
```
# dice-roller
