# 3D Dice Roller (Godot 4)

A Godot 4 dice roller with procedural polyhedral dice, rigid-body physics, persistent selections, and an organized top-down result view.

![dice roller](dice-roller.jpeg)

---

## Features

- Up to 10 of each of `d4`, `d6`, `d8`, `d10`, `d12`, `d20`, and `d100`.
- Standard relative RPG dice sizing, with a faceted 100-sided d100.
- Randomized, mixed-type rain drops from above the screen into a centered containment tray, with collision repulsion, settle handling, and delayed re-drops for fallen dice.
- Type-grouped result rows sorted by value (a die type can wrap across multiple rows), upward-facing values, hover callouts, and totals.
- Collapsible selection panel; Physics and Sound toggles; Reset clears all die counts.
- Dice counts persist between sessions.
- WAV-based roll and win audio, with the roll sound reused for collisions. The lose track is loaded but not currently triggered.
- Godot 4 Compatibility renderer.

## Screenshots

Click an image to open its full-size capture.

### Dice selection

<a href="docs/screenshots/01-selection.png"><img src="docs/screenshots/01-selection.png" alt="Dice selection screen with the tray ready for a roll" width="720"></a>

### Active roll

<a href="docs/screenshots/02-rolling.png"><img src="docs/screenshots/02-rolling.png" alt="Polyhedral dice rolling inside the tray" width="720"></a>

### Results

<a href="docs/screenshots/03-results.png"><img src="docs/screenshots/03-results.png" alt="Dice arranged by type with roll totals" width="720"></a>

## Run

```bash
godot --editor --path /path/to/dice-roller
godot --path /path/to/dice-roller
```

Choose counts from 0–10 and select **Roll Dice**. The selections are saved after every roll.

## Structure

- `scenes/main.tscn`: Minimal startup scene.
- `scripts/dice_roller.gd`: Environment, drops, timed roll completion, result layout, camera, and lighting.
- `scripts/gui.gd`: Persisted controls and result totals.
- `scripts/die.gd`: Die physics and velocity-based settling, result-face alignment, markings, hover callouts, and mesh footprints.
- `scripts/die_mesh_factory.gd`: Geometry, face values, and collision shapes.
- `scripts/tower_builder.gd`: Large tray and perimeter lip.
- `scripts/audio_manager.gd`: Audio autoload; collision playback reuses the roll WAV, and the loaded lose WAV currently has no runtime trigger.
- `audio/`: Roll, win, and lose sounds.

## Verification

```bash
godot --headless --editor --path . --quit
godot --headless --path . --quit-after 3
godot --headless --path . --script tests/test_startup.gd
godot --headless --path . --script tests/test_d10_geometry.gd
godot --headless --path . --script tests/test_fallen_dice.gd
```

---

## <span>Help Me Help You</span>

Dice Roller is independently built and maintained, and developing it takes time—especially testing desktop integrations and keeping it reliable across Linux setups and Windows. Your support helps me continue improving the project, fixing issues, and keeping it free and local-first. If Dice Roller 
is useful to you, a contribution is greatly appreciated.


<a href="https://www.buymeacoffee.com/bryanspms" target="_blank">
  <img src= "BuyMeAcoffee-qrCode.png" alt="Buy Me A Coffee" width="180">
</a>
&nbsp;&nbsp;
<a href="https://www.buymeacoffee.com/bryanspms" target="_blank">
  <img src= "BuyMeAcoffee.gif" alt="Buy Me A Coffee" width="180">
</a>

---

## <span>License</span>

Dice Roller is licensed under the [MIT License](LICENSE). Copyright (c) 2026 by Bryan Price. See the license file for the full terms.

## <span>Attribution</span>

If you build upon Dice Roller, attribution is appreciated:

> Based on dice-roller (github.com/bryanspms/dice-roller) by Bryan Price
