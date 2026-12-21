# 3D Dice Roller (Godot 4)

A Godot 4 dice roller with procedural polyhedral dice, rigid-body physics, persistent selections, and an organized top-down result view.

![dice roller](dice-roller.jpeg)

---

## Features

- Up to 10 of each of `d4`, `d6`, `d8`, `d10`, `d12`, `d20`, and `d100`.
- Standard relative RPG dice sizing, with a faceted 100-sided d100.
- Randomized, mixed-type rain drops enter in small staggered batches into a centered containment tray, with collision-safe tray depth, extra settling time for large rolls, collision repulsion, settle handling, and delayed re-drops for fallen dice.
- Type-grouped result rows sorted by value (a die type can wrap across multiple rows), upward-facing values, hover callouts, and totals.
- Collapsible, vertically scrollable selection panel for smaller screens; Physics and Sound toggles; Reset restores zero counts and the default red/black dice colors.
- Persistent color pickers for die bodies and their pips or face lettering.
- Slow automatic zoom as dice fall, with manual zoom during rolls and results using on-screen controls, mouse wheel, or trackpad pinch.
- Dice counts, die colors, BG Music enabled state, and music volume persist between sessions.
- Continuous cinematic background music has a persistent **BG Music** switch and volume slider (50% by default). The Sound checkbox controls shake, collision, and result sounds independently. Music ducks during results and fades down on exit; exiting always plays `lose.wav` before closing.
- Godot 4 Compatibility renderer.

## Screenshots

Click an image to open its full-size capture.

### Dice selection

<a href="docs/screenshots/01-selection.png"><img src="docs/screenshots/01-selection.png" alt="Dice selection screen with the tray ready for a roll" width="720"></a>

### Active roll

<a href="docs/screenshots/02-rolling.png"><img src="docs/screenshots/02-rolling.png" alt="Polyhedral dice rolling inside the tray" width="720"></a>

### Results

<a href="docs/screenshots/03-results.png"><img src="docs/screenshots/03-results.png" alt="Dice arranged by type with roll totals" width="720"></a>

## Usage

1. Choose 0–10 dice of each available type.
2. Optionally disable Physics for an immediate arranged roll or disable Sound for shake, collision, and result effects.
3. Each die label includes its geometric shape name. Select the die body and pip/face-font colors.
4. Use **BG Music** to enable or disable background music. When enabled, its adjacent slider sets the volume from 0–100%; when disabled, the slider is inactive.
5. Select **Roll Dice**. With Sound enabled, the cup-shake clip plays in full first, then dice fall in staggered batches.
6. Review the sorted values and grand total after the dice settle.

Zoom with the on-screen magnifier buttons, mouse wheel, or trackpad pinch. Hover over a settled die to view its type and result. Reset clears all counts and restores red dice with black indicators.

## Installation

### Windows

For the prebuilt Windows package:

1. Download and extract the Windows release archive.
2. Keep `dice-roller_windows_x86.exe` and `dice-roller_windows_x86.pck` in the same folder.
3. Run `dice-roller_windows_x86.exe`.

The Windows export is a 64-bit x86-64 application. Windows may display a SmartScreen warning for an unsigned build; verify that you downloaded the archive from the project's release page before choosing to run it.

### Linux

For the prebuilt Linux package:

1. Download and extract the Linux release archive.
2. Keep `dice-roller_linux.x86_64` and `dice-roller_linux.pck` in the same directory.
3. Make the executable runnable and launch it:

```bash
chmod +x dice-roller_linux.x86_64
./dice-roller_linux.x86_64
```

The Linux export targets x86-64. A Vulkan/OpenGL-capable display and desktop audio service are recommended.

### Android

1. Download `dice-roller.apk`.
2. On the Android device, enable installation from the browser or file manager used to install the APK.
3. Open the APK and approve the installation, then launch **Dice Roller**.

The current APK targets 64-bit ARM (`arm64-v8a`) devices. It is a local APK installation and must be downloaded again when upgrading.

## Run from source

Install Godot 4.8, then run the project from the repository:

```bash
godot --editor --path /path/to/dice-roller
godot --path /path/to/dice-roller
```

The project uses the Compatibility renderer and has no package-manager dependencies. A working Godot installation, compatible graphics drivers, and an available audio device are required.

## Saved preferences

Dice counts are saved after each roll, while colors, music volume, and the BG Music enabled state are saved as soon as they change. Reset clears counts and persists the default red/black colors; it does not reset audio preferences. Godot stores preferences in the platform's user-data directory for **Dice Roller**, not in the application folder:

- Windows: `%APPDATA%\Godot\app_userdata\Dice Roller`
- Linux: `~/.local/share/godot/app_userdata/Dice Roller`
- Android: the app's private internal data directory

## Structure

- `scenes/main.tscn`: Minimal startup scene.
- `scripts/dice_roller.gd`: Environment, staggered drops, shake sequencing, timed roll completion, result layout, camera zoom, and lighting.
- `scripts/gui.gd`: Persistent selections/colors/volume, responsive scrolling controls, icons, zoom controls, and result totals.
- `scripts/die.gd`: Die physics, scattering, velocity-based settling, result-face alignment, configurable markings, hover callouts, and mesh footprints.
- `scripts/die_mesh_factory.gd`: Geometry, face values, and collision shapes.
- `scripts/tower_builder.gd`: Large tray and perimeter lip.
- `scripts/audio_manager.gd`: Persistent-volume background music, result/exit ducking, shake, win, exit, and pooled collision playback.
- `audio/`: Background music, shake, collision, win, and exit sounds.
- `assets/icons/`: SVG interface icons.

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
