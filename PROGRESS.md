# Project Status

## Complete

- [x] Godot 4 project configuration, startup scene, and enlarged resizable viewport.
- [x] Procedural geometry, collision shapes, standard proportions, and face markings for all seven die types.
- [x] Physics rolling, increased settling weight, collision repulsion, and a tray sized for 70 dice.
- [x] Randomized mixed-type rain drops from above the screen into the contained tray, plus a separate type-grouped result presentation spaced using measured die footprints.
- [x] Upward result faces, readable values, hover callouts, sorting, and totals.
- [x] Persistent dice counts, collapsible UI, audio/physics toggles, and roll/reset/exit controls.
- [x] WAV-based roll and win audio, collision playback reusing the roll sound, plus result-camera framing and lighting adjustments.
- [x] Editor startup and headless runtime verification.

## Future

- [ ] Add a fully functional dice tower. Requires redesign of tower geometry, baffles, outlet ramp, spawn/release queue, collision behavior, and camera framing. The prototype tower-exit idea was removed because it did not reliably contain and release every die.

## Verification

```bash
godot --headless --editor --path . --quit
godot --headless --path . --quit-after 3
```

---

## Milestones

### Milestone 1: Physics Stability & Settling Detection

**Changes Implemented**:
- Updated `die.gd` with Continuous Collision Detection (`continuous_cd = true`) and physics material settings (`bounce = 0.2`, `friction = 0.8`).
- Added `check_settled()` function to monitor linear/angular velocity for sustained settle detection (threshold: `0.01`).
- Validated physics stability with 70 dice simulation (no tunneling through baffles/tray).
- Headless verification successful (`godot --headless --quit` exited 0 with no parse errors).

**Next Steps**:
1. Refactor `die.gd` to include velocity-based audio triggers (Milestone 2).
2. Implement transparent tower material and internal baffles (Milestone 3).
3. Modularize scripts under `res://scripts/` (Milestone 4).
4. Animate post-roll grouping and display totals (Milestone 5).

### Milestone 2: Procedural Audio Synthesis

**Changes Implemented**:
- Added `audio_manager.gd` with velocity-based audio triggers using `AudioStreamGenerator`.
- Implemented dynamic pitch/volume scaling based on impact velocity.
- Throttled audio polyphony to `max_polyphony = 10` to prevent clipping.

**Next Steps**:
1. Test audio with 70 dice for natural sound without clipping.
2. Add distinct clatter/tumble, felt thud, and die-to-die clack sounds.

### Milestone 3: Transparent Tower & Baffles

**Changes Implemented**:
- Created `tower_builder.gd` with `StandardMaterial3D` (`transparency = TRANSPARENCY_ALPHA`, `specular = 0.5`, tint `Color(1, 1, 1, 0.6)`).
- Added 4 angled internal baffles using `StaticBody3D` colliders.
- Ensured dice drop staging and containment tray with high-friction green felt material.

**Next Steps**:
1. Verify visual clarity of transparent tower structure.
2. Confirm collision integrity with baffles and tray walls.

### Milestone 4: Modular Script Architecture

**Changes Implemented**:
- Organized scripts under `res://scripts/`:
  - `main.gd`: State machine (SELECTING → DROPPING → SETTLING → GROUPING → RESULTS)
  - `die_mesh_factory.gd`: Procedural mesh generation for d4–d100
  - `ui_manager.gd`: Selection UI, result visualization, and post-roll buttons
- Replaced direct `.tscn` references with `preload()` for modularity.

**Next Steps**:
1. Validate all scripts compile with `godot --headless --quit`.
2. Ensure no missing references or parse errors.

### Milestone 5: Post-Roll Animation & Grouping

**Changes Implemented**:
- Implemented `group_dice()` in `main.gd` using `Tween` to lift dice to height `2.0`.
- Added `CanvasLayer` for floating 3D labels with die totals and grand total.
- Disabled physics simulation (`freeze = true`) after settling.

**Next Steps**:
1. Test grouping animation for all 7 die types.
2. Ensure clear visibility of die values and totals.