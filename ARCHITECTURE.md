# ARCHITECTURE.md — 3D Dice Roller (Godot 4)

## 1. Core Constraints
- **Project Path:** `/home/bryan-price/dice-roller`
- **Engine & Renderer:** Godot 4 (GDScript), OpenGL3 / Compatibility renderer (safe fallback on Linux).
- **Scene Strategy:** Minimal `main.tscn` root scene with a single root node attached to `res://scripts/main.gd`. Do NOT hand-edit complex `.tscn` UIDs or node trees; generate all 3D geometry, colliders, materials, audio streams, and UI programmatically in GDScript.
- **Limits:** 7 die types (`d4`, `d6`, `d8`, `d10`, `d12`, `d20`, `d100`), max 10 of each type (up to 70 total dice simultaneously).

## 2. File Tree & Module Responsibilities
- `project.godot` — Godot 4 configuration, input/window settings, default main scene (`res://main.tscn`).
- `main.tscn` — Minimal root scene loading `res://scripts/main.gd`.
- `README.md` — Concise instructions on how to run and test the project.
- `res://scripts/main.gd` — App state machine (`SELECTING -> DROPPING -> SETTLING -> GROUPING -> RESULTS`), camera framing, lighting, die spawning in a staggered grid, lift/group `Tween` orchestration, and post-roll reset.
- `res://scripts/die_mesh_factory.gd` — Procedural polyhedral mesh generation for all 7 dice (`d4` tetrahedron, `d6` cube, `d8` octahedron, `d10` pentagonal trapezohedron, `d12` dodecahedron, `d20` icosahedron, `d100` 100-sided faceted sphere/zocchihedron), accurate face normals, readable numbered textures/labels, and dot-product face-value lookup (`Vector3.UP`; opposite bottom face/top vertex for `d4`).
- `res://scripts/die.gd` — `RigidBody3D` controller with `continuous_cd = true`, high-friction/low-bounce `PhysicsMaterial`, collision contact monitoring for audio triggers, and settle detection (`linear_velocity.length() < 0.01` and `angular_velocity.length() < 0.1` sustained for `1.0s`, plus `10.0s` safety timeout).
- `res://scripts/tower_builder.gd` — Elaborate multi-tiered transparent acrylic/glass tower (`StandardMaterial3D` with `TRANSPARENCY_ALPHA`, specular reflection, frame rails/pillars), 3–4 staggered internal baffles, wide green-felt containment tray sized for 70 dice, and tall enclosed `StaticBody3D` containment walls so dice cannot escape.
- `res://scripts/audio_manager.gd` — Procedural synthesis via `AudioStreamGenerator` (no external `.wav` dependencies): acrylic baffle clicks, felt tray thuds, and die-to-die clacking. Scales volume/pitch by `linear_velocity.length()` and throttles polyphony to prevent clipping with 70 dice.
- `res://scripts/ui_manager.gd` — `CanvasLayer` UI with:
  - Selection overlay (`VBoxContainer` with 7 `SpinBox` controls `0–10`, total count summary, `Roll Dice` button disabled when total == 0, `Exit` button).
  - Screen-projected labels under each grouped die cluster showing die type, individual roll values, and type subtotal, plus an overall Grand Total readout.
  - Post-roll buttons: `Roll Same Dice Again`, `Select New Dice` (retaining previous counts), and `Exit` (`get_tree().quit()`).

## 3. Verification Command (Must Exit 0)
Run after every milestone via the terminal:

    /mnt/f9b12936-eaad-4e0c-9526-d7604f290474/Godot_v4.8-stable_linux.x86_64 -p --rendering-driver vulkan --gpu-index 0 --log --quit

## 4. Build Workflow
- Track milestone status in `PROGRESS.md`.
- Complete only the single milestone requested in the current session, run the verification command above, mark it `[x]` in `PROGRESS.md`, and stop.

## 5. GUI Architecture
- `res://scenes/MainGUI.tscn` — Main UI scene with:
  - `OptionButton` for die type selection (`d4`, `d6`, `d8`, `d10`, `d12`, `d20`, `d100`)
  - `Button` to trigger die roll
  - `Label` to display roll results
  - `CheckBox` to enable/disable audio and physics
  - `HBoxContainer` with buttons to preview individual audio clips (`Dice Roll`, `Win`, `Lose`)

## 6. Audio System Details
- `res://audio/materials/die_material.tres` — Audio material for collision sounds
- `res://audio/sounds/dice_roll.wav`, `res://audio/sounds/win.wav`, `res://audio/sounds/lose.wav` — Preloaded audio files for roll, win, and lose events
- `res://scripts/gui.gd` — GUI logic handling die selection, audio/physics toggles, and result display