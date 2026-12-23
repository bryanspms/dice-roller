# Dice Roller Architecture

## Runtime

- `project.godot` configures Godot 4.8, the Compatibility renderer, a 1600×1000 base viewport with expanding canvas-item stretch, the opening scene, and the `AudioManager` autoload.
- `scenes/opening.tscn` plays the opening video and transitions to the main scene or the touch wrapper.
- `scenes/main.tscn` instantiates `scripts/dice_roller.gd`, which builds the main 3D scene, interface, lighting, and collision resources programmatically.
- Interface icons, audio, and videos are loaded from `assets/icons/`, `audio/`, and `assets/video/`.
- Each roll supports at most 10 dice of seven types, for 70 dice total.

## Architecture Diagrams

### Runtime Components

```mermaid
flowchart LR
    Player([Player]) --> Opening["scenes/opening.tscn + scripts/opening.gd"]
    Opening -->|non-mobile without touchscreen| Scene["scenes/main.tscn"]
    Opening -->|mobile or touchscreen| Touch["scenes/touch_main.tscn + scripts/touch_view.gd"]
    Touch -->|embeds| Scene
    Scene --> Main["scripts/dice_roller.gd"]
    Main -->|creates and connects| UI["scripts/gui.gd"]
    Player --> UI
    UI -->|roll_requested| Main
    UI -->|background_video_changed| Main
    UI -->|loads and saves preferences| Config[("user://dice_counts.cfg")]
    Main -->|plays selected video behind 3D| Background["Background CanvasLayer + VideoStreamPlayer"]
    Background --> Videos["assets/video/*.ogv"]
    Main -->|builds| Tray["scripts/tower_builder.gd"]
    Main -->|creates and arranges| Dice["scripts/die.gd instances"]
    Dice -->|mesh, collision, face data| Factory["scripts/die_mesh_factory.gd"]
    Main -->|shake and result audio| Audio["AudioManager autoload"]
    UI -->|music selection, enabled state, and volume| Audio
    Dice -->|collision playback| Audio
    Main -->|set_result| UI
    Main --> Camera["Camera and lighting"]
```

### Roll Lifecycle

```mermaid
sequenceDiagram
    actor Player
    participant UI as gui.gd
    participant Main as dice_roller.gd
    participant Die as die.gd
    participant Factory as die_mesh_factory.gd
    participant Timer
    participant Audio as AudioManager

    Player->>UI: Set counts, colors, background, toggles, and audio preferences
    UI->>UI: Save selected counts
    UI-->>Main: roll_requested(counts, physics, sound, colors)
    Main->>Main: Restore roll view and clear previous dice
    opt Sound enabled
        Main->>Audio: play_dice_roll()
        Audio-->>Main: shake_finished
    end
    Main->>Main: Shuffle selected dice and tray spawn slots
    loop For each selected die
        Main->>Die: Configure and add to scene
        Die->>Factory: Create mesh, collision, and face markings
        alt Physics enabled
            Main->>Die: Queue or apply staggered batch impulse
        else Physics disabled
            Main->>Die: Freeze and reveal
        end
    end
    Main->>Timer: Start (10 seconds plus large-roll batch time, 0.2 without physics)
    opt Physics enabled
        Die->>Die: Repulse collisions and settle at low velocity
        Main->>Main: Re-drop fallen dice after three seconds
        Main->>Timer: Restart after each re-drop
    end
    Timer-->>Main: Timeout
    Note over Main: Wait for any pending fallen-die recovery
    Main->>Main: Group, sort, align, place, and frame results
    Main->>UI: set_result(dice)
    opt Sound enabled and dice exist
        Main->>Audio: play_win()
        Audio->>Audio: Duck music during win sound, then restore selected volume
    end
    opt Player selects Back
        UI-->>Main: back_requested
        Main->>Main: Clear dice and restore the roll view
    end
```

## Modules

- `scripts/opening.gd` advances from the opening video on completion, Skip, accept, or cancel, and selects the touch wrapper for mobile or touchscreen devices.
- `scripts/touch_view.gd` controls whole-view pinch zoom and panning, forwards touch and synthesized mouse input to the embedded viewport, and dismisses embedded popups on outside taps.
- `scripts/dice_roller.gd` owns the environment and background video player, camera-aware spawn heights, staggered four-die release batches, spreading impulses, fallen-die recovery, roll timing, type-grouped final layout, roll/result zoom, result-camera framing, result lighting, and exit sequencing.
- `scripts/die.gd` owns rigid-body physics, stronger collision repulsion, non-overlapping velocity-based settling, face orientation, configurable colors, result markings, hover callouts, and mesh footprint calculations.
- `scripts/die_mesh_factory.gd` owns geometry and collision shapes for d4, d6, d8, d10, d12, d20, and the 100-face d100. It also defines standard relative sizes and face-value mapping.
- `scripts/gui.gd` owns the collapsible, vertically scrollable menu; shape labels and aligned quantity controls; roll/reset/exit and results Back actions; audio and physics controls; color and transparency settings; background selection and registry; music selection and volume; zoom controls; totals; and persistent preferences in `user://dice_counts.cfg`.
- `scripts/tower_builder.gd` owns the 18×14 containment tray and raised perimeter lips. Its visible tray surface is slightly offset below the collision surface to avoid z-fighting with resting dice. Tray transparency changes mesh materials and shadows only; collision shapes and physics remain unchanged.
- `scripts/audio_manager.gd` owns the music track registry and looping playback, persisted selection/volume/enabled state integration, music ducking, full shake playback before drops, pooled collision sounds, result audio, and the exit fade/lose sequence.

## Scene Selection and Touch Input

The opening scene plays `assets/video/dice-roller-opening.ogv` over black. Its
completion, **Skip** button, or an accept/cancel action advances to
`scenes/main.tscn`, or to `scenes/touch_main.tscn` on mobile and touchscreen
devices. The touch scene embeds the same main scene in a `SubViewportContainer`
with embedded subwindows and 3D object picking.

The touch wrapper magnifies and pans the entire viewport, independently of the
main scene's camera zoom. It tracks fingers, delays single-finger UI taps so a
second finger can cancel them, forwards transformed touch/mouse events, and
closes embedded popups when tapped outside. Input mouse emulation is restored
when the wrapper exits.

## Animated Backgrounds

`scripts/gui.gd` defines `BACKGROUND_VIDEOS`, mapping stable IDs to display
labels and `.ogv` resource paths. **None**, **Clouds**, **Star field**,
**Mountain flight**, **Ocean shore**, and **Nebula** appear in the menu; None is the
first entry and uses an empty path.

`scripts/dice_roller.gd` creates a black `ColorRect` and a full-viewport
`VideoStreamPlayer` in `CanvasLayer` -1. The 3D environment uses `BG_CANVAS`
with that layer as its background, so the video is behind the tray and dice,
while the menu remains in front. Both background controls ignore mouse input.
When the GUI signals a selection, the main scene stops the previous video and
loads and plays the selected stream; `finished` restarts it. None hides and
clears the player, revealing black.

The Nebula video is an edited NASA/ESA Orion Nebula visualization. A separate
foreground credit panel remains visible with it, and is hidden for other
backgrounds; the video and GIF preview also carry the source credit. See the
README attribution for its license and source. In the app, the video's embedded
credit strip is cropped from view and replaced by the compact foreground credit.
During results, Nebula and its
credit are hidden over black; the saved selection is unchanged and the
animation returns on Back or the next roll. Selecting Nebula during results
also keeps it hidden until returning to the roll view, while other backgrounds
remain visible.

The runtime uses Ogg Theora videos; the corresponding GIFs are separate
previews. New videos are added through the registry as described in
[Adding animated backgrounds](README.md#adding-animated-backgrounds).

## Preferences and Exports

The GUI loads `user://dice_counts.cfg` at startup. Dice counts are saved on a
roll; dice and tray colors, tray transparency, the background ID, music track ID, music volume, and music enabled
state are saved when changed. The main scene applies the loaded colors and
background after creating the GUI. A missing or unknown background ID selects
None; unknown IDs also produce a warning. A missing or unknown music track ID
selects None; unknown IDs produce a warning. Music starts after the opening
only when enabled and a track is selected. Reset clears the controls' dice
counts and saves the default colors, but leaves transparency, background, and audio settings
unchanged. Counts are persisted on the next roll.

The Linux, Windows, and Android export presets include project resources,
including the `.ogv` background videos and `.mp3` music tracks. New exports and deployment archives
must be produced separately after assets change. `tests/test_background_video.gd`
checks selection, persistence, playback, looping, and graphical rendering;
`tests/test_touch_view.gd` covers the touch wrapper and background selection.

## Result Layout

Each result row contains dice of only one type, and dice of the same type are sorted by descending result; a type can occupy multiple rows when its group does not fit on one row. Rows are wrapped according to tray width and spaced using measured die footprints. Selected result faces point upward, and hover callouts provide readable values after presentation. The camera frames the result group using mesh bounds; result lighting is adjusted for display and restored before the next roll.

Dice settle individually after remaining below velocity thresholds for a sustained interval and no longer touching another die. Dice that fall below the tray are re-dropped after a three-second recovery delay with their original results. A re-drop restarts the physics timer, and pending recoveries postpone presentation. Without physics, the roll timer is 0.2 seconds.

Selected dice and tray spawn slots are shuffled independently. With physics enabled, each set of four dice is released every 0.35 seconds. Spawn height is calculated from the current camera view, and randomized orientations and outward impulses spread the dice across the tray. The roll timer includes the delayed batch-release window so the final batch has time to settle. The final presentation remains grouped by type. With physics disabled, dice are revealed immediately without falling.

## Deferred Work

An actual dice tower, with a reliable inlet, baffles, exit chute, and sequential release, is intentionally not part of the current runtime. The existing `tower_builder.gd` name is historical; today it builds only the tray and lips.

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