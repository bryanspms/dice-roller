# Dice Roller Architecture

## Runtime

- `project.godot` configures Godot 4.8, the Compatibility renderer, and a 1600×1000 resizable viewport.
- `scenes/main.tscn` instantiates `scripts/dice_roller.gd`.
- All 3D geometry, UI, lighting, and collision resources are created programmatically.
- Each roll supports at most 10 dice of seven types, for 70 dice total.

## Architecture Diagrams

### Runtime Components

```mermaid
flowchart LR
    Player([Player]) --> UI
    Scene["scenes/main.tscn"] --> Main["scripts/dice_roller.gd"]
    Main -->|creates and connects| UI["scripts/gui.gd"]
    UI -->|roll_requested| Main
    UI -->|loads and saves selections| Config[("user://dice_counts.cfg")]
    Main -->|builds| Tray["scripts/tower_builder.gd"]
    Main -->|creates and arranges| Dice["scripts/die.gd instances"]
    Dice -->|mesh, collision, face data| Factory["scripts/die_mesh_factory.gd"]
    Main -->|roll and win audio| Audio["AudioManager autoload"]
    Dice -->|collision playback| Audio
    Main -->|set_result| UI
    Main --> Camera["Camera and lighting"]
```

### Roll Lifecycle

```mermaid
sequenceDiagram
    actor Player
    participant UI as gui.gd
    participant Main as main.gd
    participant Die as die.gd
    participant Factory as die_mesh_factory.gd
    participant Timer
    participant Audio as AudioManager

    Player->>UI: Set counts and toggles, then roll
    UI->>UI: Save selected counts
    UI-->>Main: roll_requested(counts, physics, sound)
    Main->>Main: Restore roll view and clear previous dice
    opt Sound enabled
        Main->>Audio: play_dice_roll()
    end
    Main->>Main: Shuffle selected dice and tray spawn slots
    loop For each selected die
        Main->>Die: Configure and add to scene
        Die->>Factory: Create mesh, collision, and face markings
        alt Physics enabled
            Main->>Die: Apply initial impulses
        else Physics disabled
            Main->>Die: Freeze and reveal
        end
    end
    Main->>Timer: Start (10 seconds with physics, 0.2 without)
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
    end
```

## Modules

- `scripts/dice_roller.gd` owns the environment, camera-aware rain spawns over the tray, fallen-die recovery, roll-completion timer, type-grouped final layout, result-camera framing, and result lighting adjustments.
- `scripts/die.gd` owns rigid-body physics, collision repulsion, velocity-based settling, final face orientation, result markings, hover callouts, and mesh footprint calculations.
- `scripts/die_mesh_factory.gd` owns geometry and collision shapes for d4, d6, d8, d10, d12, d20, and the 100-face d100. It also defines standard relative sizes and face-value mapping.
- `scripts/gui.gd` owns the collapsible dice-count panel, roll/reset/exit actions, toggles, totals, and persistent dice-count storage in `user://dice_counts.cfg`.
- `scripts/tower_builder.gd` owns only the current large 18×14 containment tray and raised perimeter lips.
- `scripts/audio_manager.gd` loads the WAV files from `audio/`. Collision playback reuses the roll WAV. The win WAV is played at roll completion; the lose WAV is loaded but has no current caller.

## Result Layout

Each result row contains dice of only one type, and dice of the same type are sorted by descending result; a type can occupy multiple rows when its group does not fit on one row. Rows are wrapped according to tray width and spaced using measured die footprints. Selected result faces point upward, and hover callouts provide readable values after presentation. The camera frames the result group using mesh bounds; result lighting is adjusted for display and restored before the next roll.

Dice settle individually after remaining below the velocity thresholds for a sustained interval. Dice that fall below the tray continue falling for three seconds before being re-dropped from above the screen with their original results. Each re-drop restarts the 10-second physics roll timer, and pending recoveries postpone presentation. Without physics, the roll timer is 0.2 seconds.

Selected dice and the available tray spawn slots are shuffled independently, scattering die types across the tray even when fewer than 70 dice are selected. With physics enabled, spawn heights are calculated from the current camera view so dice enter from just above the screen, with randomized height variation, orientations, and impulses to vary their fall. The final result presentation remains grouped by type. With physics disabled, dice are revealed without falling.

## Deferred Work

An actual dice tower, with a reliable inlet, baffles, exit chute, and sequential release, is intentionally not part of the current runtime. The existing `tower_builder.gd` name is historical; today it builds only the tray and lips.

---

## <span>License</span>

Dice Roller is licensed under the [MIT License](LICENSE). Copyright (c) 2026 by Bryan Price. See the license file for the full terms.

## <span>Attribution</span>

If you build upon Dice Roller, attribution is appreciated:

> Based on dice-roller (github.com/bryanspms/dice-roller) by Bryan Price