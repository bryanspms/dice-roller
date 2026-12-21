# Project Status

## Current

- [x] Godot 4.8 project with the Compatibility renderer and responsive 1600×1000 startup viewport.
- [x] Procedural geometry and collision shapes for d4, d6, d8, d10, d12, d20, and d100.
- [x] Up to 70 dice per roll with staggered four-die release batches and extra settling time for large rolls.
- [x] Spreading impulses, collision repulsion, fallen-die recovery, and non-overlapping settle detection.
- [x] Sorted, type-grouped results with upward-facing values, hover callouts, and grand totals.
- [x] Scrollable, collapsible selection menu with geometric shape labels and aligned quantity controls.
- [x] Persistent counts, die/marking colors, background-music enabled state, and music volume.
- [x] Persistent red/black reset defaults for dice appearance and zeroed counts.
- [x] Manual wheel/button/pinch zoom plus slow automatic zoom during falling.
- [x] Background music with live volume control, result/exit ducking, and a persisted BG Music switch.
- [x] Full cup-shake clip before sound-enabled drops, collision sounds, result audio, and exit audio.
- [x] Windows, Linux, and Android export presets.
- [x] Headless startup, geometry, and fallen-dice regression tests.

## Rendering and Physics

The tray's visual surface is offset slightly below its collision plane to prevent depth flicker where a settled die meets the green tray. Dice do not settle while touching another die, and final result rows use measured footprints with spacing.

## Audio Lifecycle

- Startup: loop cinematic background music at the saved volume when BG Music is enabled.
- Roll: play `shake-dice.wav` completely before releasing dice.
- Results: fade background music down, play the win clip, then restore the selected music volume.
- Exit: fade background music down, play `lose.wav`, then quit.
- Collision: use a throttled pool of reused dice-roll audio players.

## Verification

```bash
godot --headless --editor --path . --quit
godot --headless --path . --quit-after 3
godot --headless --path . --script tests/test_startup.gd
godot --headless --path . --script tests/test_d10_geometry.gd
godot --headless --path . --script tests/test_fallen_dice.gd
```

## Deferred Work

- [ ] Add a fully functional dice tower with a reliable inlet, baffles, outlet ramp, sequential release, and dedicated camera framing. The historical prototype was removed because it did not reliably contain and release every die.
- [ ] Refresh screenshots and packaged exports after each user-visible or asset change.
