# Project Status

Copyright (c) 2026-2027 Bryan Price. Licensed under the [MIT License](./LICENSE).

## Complete

- [x] Godot 4 project configuration, startup scene, and enlarged resizable viewport.
- [x] Procedural geometry, collision shapes, standard proportions, and face markings for all seven die types.
- [x] Physics rolling, increased settling weight, collision repulsion, and a tray sized for 70 dice.
- [x] Centered contained drops and a separate type-grouped result presentation spaced using measured die footprints.
- [x] Upward result faces, readable values, hover callouts, sorting, and totals.
- [x] Persistent dice counts, collapsible UI, audio/physics toggles, and roll/exit controls.
- [x] WAV-based roll and win audio, collision playback reusing the roll sound, plus result-camera framing and lighting adjustments.
- [x] Editor startup and headless runtime verification.

## Future

- [ ] Add a fully functional dice tower. Requires redesign of tower geometry, baffles, outlet ramp, spawn/release queue, collision behavior, and camera framing. The prototype tower-exit idea was removed because it did not reliably contain and release every die.

## Verification

```bash
godot --headless --editor --path . --quit
godot --headless --path . --quit-after 3
```
