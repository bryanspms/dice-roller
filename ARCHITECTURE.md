# Dice Roller Architecture

## Runtime

- `project.godot` configures Godot 4.8, the Compatibility renderer, and a 1600×1000 resizable viewport.
- `scenes/main.tscn` instantiates `scripts/dice_roller.gd`.
- All 3D geometry, UI, lighting, and collision resources are created programmatically.
- Interface icons and audio are loaded from the tracked `assets/icons/` and `audio/` resources.
- Each roll supports at most 10 dice of seven types, for 70 dice total.

## Architecture Diagrams

### Runtime Components

```mermaid
flowchart LR
    Player([Player]) --> UI
    Scene["scenes/main.tscn"] --> Main["scripts/dice_roller.gd"]
    Main -->|creates and connects| UI["scripts/gui.gd"]
    UI -->|roll_requested| Main
    UI -->|loads and saves preferences| Config[("user://dice_counts.cfg")]
    Main -->|builds| Tray["scripts/tower_builder.gd"]
    Main -->|creates and arranges| Dice["scripts/die.gd instances"]
    Dice -->|mesh, collision, face data| Factory["scripts/die_mesh_factory.gd"]
    Main -->|shake and result audio| Audio["AudioManager autoload"]
    UI -->|music enabled and volume| Audio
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

    Player->>UI: Set counts, colors, toggles, and audio preferences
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
```

## Modules

- `scripts/dice_roller.gd` owns the environment, camera-aware spawn heights, staggered four-die release batches, spreading impulses, fallen-die recovery, roll timing, type-grouped final layout, roll/result zoom, result-camera framing, result lighting, and exit sequencing.
- `scripts/die.gd` owns rigid-body physics, stronger collision repulsion, non-overlapping velocity-based settling, face orientation, configurable colors, result markings, hover callouts, and mesh footprint calculations.
- `scripts/die_mesh_factory.gd` owns geometry and collision shapes for d4, d6, d8, d10, d12, d20, and the 100-face d100. It also defines standard relative sizes and face-value mapping.
- `scripts/gui.gd` owns the collapsible, vertically scrollable menu; shape labels and aligned quantity controls; roll/reset/exit actions; audio and physics controls; color pickers; music volume; zoom controls; totals; and persistent preferences in `user://dice_counts.cfg`.
- `scripts/tower_builder.gd` owns the 18×14 containment tray and raised perimeter lips. Its visible tray surface is slightly offset below the collision surface to avoid z-fighting with resting dice.
- `scripts/audio_manager.gd` owns looping cinematic background music, persisted volume/enabled state integration, music ducking, full shake playback before drops, pooled collision sounds, result audio, and the exit fade/lose sequence.

## Result Layout

Each result row contains dice of only one type, and dice of the same type are sorted by descending result; a type can occupy multiple rows when its group does not fit on one row. Rows are wrapped according to tray width and spaced using measured die footprints. Selected result faces point upward, and hover callouts provide readable values after presentation. The camera frames the result group using mesh bounds; result lighting is adjusted for display and restored before the next roll.

Dice settle individually after remaining below velocity thresholds for a sustained interval and no longer touching another die. Dice that fall below the tray are re-dropped after a three-second recovery delay with their original results. A re-drop restarts the physics timer, and pending recoveries postpone presentation. Without physics, the roll timer is 0.2 seconds.

Selected dice and tray spawn slots are shuffled independently. With physics enabled, each set of four dice is released every 0.35 seconds. Spawn height is calculated from the current camera view, and randomized orientations and outward impulses spread the dice across the tray. The roll timer includes the delayed batch-release window so the final batch has time to settle. The final presentation remains grouped by type. With physics disabled, dice are revealed immediately without falling.

## Deferred Work

An actual dice tower, with a reliable inlet, baffles, exit chute, and sequential release, is intentionally not part of the current runtime. The existing `tower_builder.gd` name is historical; today it builds only the tray and lips.

---

## <span>License</span>

Dice Roller is licensed under the [MIT License](LICENSE). Copyright (c) 2026 by Bryan Price. See the license file for the full terms.

## <span>Attribution</span>

If you build upon Dice Roller, attribution is appreciated:

> Based on dice-roller (github.com/bryanspms/dice-roller) by Bryan Price