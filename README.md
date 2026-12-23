# 3D Dice Roller (Godot 4)

A Godot 4 dice roller with procedural polyhedral dice, rigid-body physics, persistent selections, and an organized top-down result view.

![dice roller](dice-roller.jpeg)

---

## Features

- Up to 10 of each of `d4`, `d6`, `d8`, `d10`, `d12`, `d20`, and `d100`.
- Standard relative RPG dice sizing, with a faceted 100-sided d100.
- Randomized, mixed-type rain drops enter in small staggered batches into a centered containment tray, with collision-safe tray depth, extra settling time for large rolls, collision repulsion, settle handling, and delayed re-drops for fallen dice.
- Type-grouped result rows sorted by value (a die type can wrap across multiple rows), upward-facing values, hover callouts, and totals.
- Collapsible, vertically scrollable selection panel for smaller screens; Physics, Sound, and persistent Transparent tray toggles; Reset restores zero counts and the default dice and tray colors.
- Persistent color pickers for die bodies, their pips or face lettering, and the tray; color changes apply immediately, including in the results view.
- A persistent **BG Video** selector offers a black background, looping clouds, a forward-moving star field, a mountain flight, an aerial ocean shore, or a journey through the Orion Nebula.
- Slow automatic zoom as dice fall, with manual zoom during rolls and results using on-screen controls, mouse wheel, or trackpad pinch.
- On touchscreens, pinch to magnify the entire app and drag to pan; the selection panel remains scrollable.
- Dice counts, dice and tray colors, tray transparency, the selected background video and music track, BG Music enabled state, and music volume persist between sessions.
- An opening cinematic plays at startup; select **Skip** or press Escape to go directly to the dice roller.
- Choose a looping cinematic track or **None** (the default) below the persistent **BG Music** switch and volume slider (50% by default). The Sound checkbox controls shake, collision, and result sounds independently. Playing music ducks during results and fades down on exit; exiting always plays `lose.wav` at 67.5% volume before closing.
- Godot 4 Compatibility renderer.

## Screenshots

Click an image to open its full-size capture.

### Dice selection

<a href="docs/screenshots/01-selection.png"><img src="docs/screenshots/01-selection.png" alt="Dice selection screen with the tray ready for a roll" width="720"></a>

### Background music

<a href="docs/screenshots/04-music.png"><img src="docs/screenshots/04-music.png" alt="Background music dropdown showing the available tracks" width="720"></a>

### Active roll

<a href="docs/screenshots/02-rolling.png"><img src="docs/screenshots/02-rolling.png" alt="Polyhedral dice rolling inside the tray" width="720"></a>

### Results

<a href="docs/screenshots/03-results.png"><img src="docs/screenshots/03-results.png" alt="Dice arranged by type with roll totals" width="720"></a>

## Usage

1. Choose 0–10 dice of each available type.
2. Optionally disable Physics for an immediate arranged roll, disable Sound for shake, collision, and result effects, or enable **Transparent** to make the tray nearly transparent without changing collisions.
3. Each die label includes its geometric shape name. Select the die body, pip/face-font, and tray colors.
4. Choose a track or **None** from the **Music** dropdown below **BG Music**. Use **BG Music** to enable or disable playback; its adjacent slider sets the volume from 0–100% and is inactive while music is disabled. A selection made while disabled plays when music is enabled.
5. Choose **None** (the default black background), **Clouds**, **Star field**, **Mountain flight**, **Ocean shore**, or **Nebula** under **BG Video**. The animation loops behind the tray and menu. Nebula and its required credit are hidden over a black background during results and return when you select **Back** or roll again.
6. Select **Roll Dice**. With Sound enabled, the cup-shake clip plays in full first, then dice fall in staggered batches.
7. Review the sorted values and grand total after the dice settle. Select **Back** to return to the empty tray without changing your selections.

Zoom with the on-screen magnifier buttons, mouse wheel, or trackpad pinch. Hover over a settled die to view its type and result. Reset clears all counts and restores red dice with black indicators and a green tray.

On a touchscreen, pinch anywhere to zoom the entire app, including its controls.
Drag outside the selection panel to pan the magnified view, or move two fingers
together to pan from anywhere. Drag inside the panel to scroll its controls.
Tap outside an open color picker to close it.
The on-screen magnifier buttons still adjust the dice camera separately.

## Installation

### Download and extract the builds

The currently published deployment archives predate the music selector. Run
from source below to use it until refreshed builds are published.

1. Open the project's [`Deployment` folder on GitHub](https://github.com/bryanspms/dice-roller/tree/main/Deployment).
2. Download all ten archive parts into the same folder: `DiceRoller.z01`, `DiceRoller.z02`, `DiceRoller.z03`, `DiceRoller.z04`, `DiceRoller.z05`, `DiceRoller.z06`, `DiceRoller.z07`, `DiceRoller.z08`, `DiceRoller.z09`, and `DiceRoller.zip`. The `.zip` file alone is not the complete archive.
3. Install [7-Zip](https://www.7-zip.org/) on Windows, or install the `7z` command-line tool on Linux. On Android, use an archive app that supports split ZIP archives, or extract the archive on a computer and transfer the APK to your device.
4. Extract `DiceRoller.zip` to a folder named `DiceRoller`, keeping all ten parts together:
   - **Windows:** In 7-Zip, select `DiceRoller.zip` and choose **Extract to `DiceRoller\`**.
   - **Linux:** From the folder containing the ten parts, run `7z x DiceRoller.zip -oDiceRoller`.
   - **Android:** Open `DiceRoller.zip` in the archive app and extract it.

   The archive contains `linux/`, `windows/`, and `android/` folders.

### Windows

From the extracted `windows` folder:

1. Keep `dice-roller_windows_x86.exe` and `dice-roller_windows_x86.pck` together.
2. Run `dice-roller_windows_x86.exe`.

The Windows export is a 64-bit x86-64 application. Windows may display a SmartScreen warning for an unsigned build; verify that you downloaded the archive parts from the project's `Deployment` folder before choosing to run it.

### Linux

From the extracted `linux` folder:

1. Keep `dice-roller_linux_new.x86_64` and `dice-roller_linux_new.pck` together.
2. Make the executable runnable and launch it:

```bash
cd DiceRoller/linux
chmod +x dice-roller_linux_new.x86_64
./dice-roller_linux_new.x86_64
```

The Linux export targets x86-64. A Vulkan/OpenGL-capable display and desktop audio service are recommended.

To add an application-menu launcher, save the project's
[`assets/app_icon/dice-roller.png`](assets/app_icon/dice-roller.png) alongside the
executable, then create `~/.local/share/applications/dice-roller.desktop` with
the following contents. Replace both example paths with the actual absolute
paths to the executable and PNG:

```ini
[Desktop Entry]
Type=Application
Name=Dice Roller
Exec="/home/your-user/DiceRoller/linux/dice-roller_linux_new.x86_64"
Icon=/home/your-user/DiceRoller/linux/dice-roller.png
Terminal=false
Categories=Game;
```

For a desktop shortcut, copy that file to your desktop and mark it executable
or trusted if your desktop environment requires it.

### Android

1. From the extracted `android` folder, copy `dice-roller.apk` to your device. The `dice-roller.apk.idsig` file is not needed for a normal APK installation.
2. On the Android device, allow the file manager or browser you use to install unknown apps.
3. Open `dice-roller.apk`, approve the installation, then launch **Dice Roller**.

The current APK targets 64-bit ARM (`arm64-v8a`) devices. It is a local APK installation and must be downloaded again when upgrading.

## Run from source

Install Godot 4.8, then run the project from the repository:

```bash
godot --editor --path /path/to/dice-roller
godot --path /path/to/dice-roller
```

The project uses the Compatibility renderer and has no package-manager dependencies. A working Godot installation, compatible graphics drivers, and an available audio device are required.

The application icon assets are derived from `dice-roller.jpeg`. The Windows
and Android export presets use their platform-specific versions; Linux launchers
can use the PNG as described above. Changes to the icon require new exports;
the existing deployment archives are not updated automatically.

## Saved preferences

Dice counts are saved after each roll, while colors, tray transparency, the background video, selected music track, music volume, and the BG Music enabled state are saved as soon as they change. Existing preferences without a selected music track default to **None**. Reset clears counts and persists the default red/black dice and green tray colors; it does not reset transparency, the background video, or audio preferences. Godot stores preferences in the platform's user-data directory for **Dice Roller**, not in the application folder:

- Windows: `%APPDATA%\Godot\app_userdata\Dice Roller`
- Linux: `~/.local/share/godot/app_userdata/Dice Roller`
- Android: the app's private internal data directory

## Adding animated backgrounds

1. Prepare a seamless, silent Ogg Theora (`.ogv`) video and place it in
   [`assets/video/`](assets/video/). For example, with FFmpeg:

   ```bash
   ffmpeg -i input.mp4 -an -c:v libtheora -q:v 7 -pix_fmt yuv420p assets/video/aurora.ogv
   ```

   Replace `input.mp4` with the source video or GIF. FFmpeg is only needed to
   prepare assets, not to run the application. The existing GIFs are previews;
   the application plays the `.ogv` files.
2. Add an entry to `BACKGROUND_VIDEOS` in [`scripts/gui.gd`](scripts/gui.gd):

   ```gdscript
   "aurora": {"label": "Aurora", "path": "res://assets/video/aurora.ogv"},
   ```

   Use a unique, stable ID: it is saved in user preferences. Keep existing IDs
   unchanged when renaming or reordering options. Leave `none` as the first,
   empty-path entry for the default black background. An unknown saved ID
   falls back to **None** and logs a warning.
3. Open the project in Godot to import the asset. Select it under **BG Video**
   and check that it loops smoothly, remains behind the tray and menu, and is
   restored after restarting. The video fills the viewport, so also check its
   appearance on the intended screen shapes.
4. Add coverage for the new option in
   [`tests/test_background_video.gd`](tests/test_background_video.gd); if the
   dropdown order changes, update the touch tap in
   [`tests/test_touch_view.gd`](tests/test_touch_view.gd) as needed. Run the
   tests below, including graphical checks for rendering. Export new builds
   to distribute the asset; existing deployment archives are not updated
   automatically.

## Adding or removing background music

The **Music** dropdown is populated from `MUSIC_TRACKS` in
[`scripts/audio_manager.gd`](scripts/audio_manager.gd). Its order follows the
registry; `none` must remain the first entry.

### Add a track

1. Choose music licensed for inclusion and redistribution in the application.
   Place the MP3 file in [`audio/`](audio/). The current player expects MP3
   resources; it enables looping automatically.
2. Add an entry to `MUSIC_TRACKS`:

   ```gdscript
   "my_track": {"label": "My Track - Artist", "path": "res://audio/my-track.mp3"},
   ```

   Use a unique, stable ID: it is saved in user preferences. Keep existing IDs
   unchanged when renaming or reordering entries, and keep `none` as the first,
   empty-path entry. The dropdown uses the entry's `label`.
3. Open the project in Godot to import the file. Add the track's title, artist,
   source link, license, and any required attribution to the Attribution
   section below; update its licensing text if the track has different terms.
   Check any applicable Content ID restrictions.

### Remove a track

1. Remove its entry from `MUSIC_TRACKS`. Do not remove `none`. A saved ID that
   no longer exists falls back to **None** and logs a warning; selecting another
   option saves the new choice.
2. If the file is no longer used elsewhere, remove its MP3 and corresponding
   `.import` file from [`audio/`](audio/). Update its attribution below if the
   track is no longer distributed with the project.

### Verify and distribute

Update the expected dropdown count in
[`tests/test_music_selection.gd`](tests/test_music_selection.gd) and adjust
its selection assumptions if fewer than two tracks remain. Run the music and
touch tests listed below. With a graphical display, select an available track, check
playback, looping, volume, and restart persistence, and verify removal falls
back to **None** when applicable. Rebuild and publish the platform exports;
existing deployment archives do not update automatically.

## Structure

- `scenes/opening.tscn`: Startup cinematic and skip control.
- `scenes/main.tscn`: Main dice roller scene.
- `scenes/touch_main.tscn` and `scripts/touch_view.gd`: Whole-app touch magnification and panning.
- `assets/video/`: Godot-compatible opening cinematic and background animations, plus their GIFs.
- `scripts/dice_roller.gd`: Environment and background playback, staggered drops, shake sequencing, timed roll completion, result layout, camera zoom, and lighting.
- `scripts/gui.gd`: Persistent selections, colors, background and volume; responsive scrolling controls, icons, zoom controls, and result totals.
- `scripts/die.gd`: Die physics, scattering, velocity-based settling, result-face alignment, configurable markings, hover callouts, and mesh footprints.
- `scripts/die_mesh_factory.gd`: Geometry, face values, and collision shapes.
- `scripts/tower_builder.gd`: Large tray and perimeter lip.
- `scripts/audio_manager.gd`: Background music registry and playback, result/exit ducking, shake, win, exit, and pooled collision playback.
- `audio/`: Background music, shake, collision, win, and exit sounds.
- `assets/icons/`: SVG interface icons.
- `assets/app_icon/`: Platform application icons.

## Verification

```bash
godot --headless --editor --path . --quit
godot --headless --path . --quit-after 3
godot --headless --path . --script tests/test_startup.gd
godot --headless --path . --script tests/test_dice_colors.gd
godot --headless --path . --script tests/test_opening.gd
godot --headless --path . --script tests/test_music_selection.gd
godot --headless --path . --script tests/test_touch_view.gd
godot --headless --path . --script tests/test_background_video.gd
godot --headless --path . --script tests/test_d10_geometry.gd
godot --headless --path . --script tests/test_fallen_dice.gd
```

The headless background and touch tests check selection, persistence, and
playback, but skip rendered-pixel checks. With a graphical display, run
`godot --path . --script tests/test_background_video.gd` and
`godot --path . --script tests/test_touch_view.gd` to check rendering too.
Run `godot --path . --script tests/test_music_selection.gd` with a graphical
display to check actual music-player start, switch, and resume behavior.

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

The background music is from Pixabay, under the
[Pixabay Content License](https://pixabay.com/service/license-summary/).
The music is not covered by this project's MIT license. Some tracks are
registered with Content ID, which can affect recordings or streams of gameplay.

- [Battle Cinematic Heroic Orchestra](https://pixabay.com/music/orchestral-battle-cinematic-heroic-orchestra-586988/) — echoes_of_lumen
- [Epic Cinematic](https://pixabay.com/music/orchestral-epic-cinematic-636089/) — AtlasAudio
- [Cinematic - Cinematic Background](https://pixabay.com/music/adventure-cinematic-cinematic-background-617074/) — NastelBom
- [Cinematic Orchestral (635578)](https://pixabay.com/music/orchestral-cinematic-orchestral-635578/) — AtlasAudio
- [Cinematic Orchestral (639608)](https://pixabay.com/music/orchestral-cinematic-orchestral-639608/) — AtlasAudio
- [Suspense Cinematic](https://pixabay.com/music/suspense-suspense-cinematic-633037/) — Sub_Clair
- [Emotional Cinematic](https://pixabay.com/music/orchestral-emotional-cinematic-640145/) — AtlasAudio
- [Cinematic - Cinematic Theme](https://pixabay.com/music/build-up-scenes-cinematic-cinematic-theme-617072/) — NastelBom
- [Cinematic Motivational](https://pixabay.com/music/epic-classical-cinematic-motivational-645573/) — AtlasAudio
- [Inspired Cinematic](https://pixabay.com/music/orchestral-inspired-cinematic-646753/) — AtlasAudio
- [Cinematic - Cinematic Music](https://pixabay.com/music/orchestral-cinematic-cinematic-music-641098/) — ikoliks_aj
- [Inspiring Cinematic Music](https://pixabay.com/music/main-title-inspiring-cinematic-music-409347/) — Tunetank
- [Cinematic - Cinematic Music](https://pixabay.com/music/suspense-cinematic-cinematic-music-623748/) — NastelBom

The **Nebula** background and its GIF preview are adapted from
[Flight through Orion Nebula in visible light](https://esahubble.org/videos/hubblecast106b/),
a 3D visualization based on Hubble observations, not spacecraft footage.
Credit: NASA, ESA, and F. Summers, G. Bacon, Z. Levay, J. DePasquale,
L. Hustak, L. Frattare, M. Robberto (STScI), R. Hurt (Caltech/IPAC).
Acknowledgement: R. Gendler. The visualization is licensed under
[CC BY 4.0](https://creativecommons.org/licenses/by/4.0/); this version
is cropped in time, cross-faded for looping, resized, and has its audio removed.
The source's [usage conditions](https://esahubble.org/public/copyright/)
require visible attribution; the credit is displayed with this background.
NASA and ESA do not endorse this project.

If you build upon Dice Roller, attribution is appreciated:

> Based on dice-roller (github.com/bryanspms/dice-roller) by Bryan Price
