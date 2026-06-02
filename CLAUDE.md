# Crashbeat — Project Context for Claude

## Overview
Rhythm-based top-down action game built in **Godot 4.6** (Forward Plus renderer, Jolt Physics). Players attack enemies in sync with the beat of music. Currently a single playable scene with a player, 4 enemy types, and a beat-detection attack system.

## Engine & Tech
- Godot 4.6, GDScript
- All game files live in `crashbeat/` (the Godot project root)
- Scenes and scripts co-located in `crashbeat/objects/`
- Art in `crashbeat/art/`, music in `crashbeat/music/`

## Key Architecture

### Autoloads (global singletons)
- **`Signals`** (`signals.gd`) — global signal bus. All cross-system communication goes through here. Signals defined:
  - `Beat_Pass()` — emitted every beat
  - `Attack_Success(attack_key: String)` — attack landed on beat
  - `Attack_Failure(attack_key: String)` — attack missed beat
  - `Clear_Feedback()` — clear on-screen hit/miss text
- **`AudioConductor`** (`audio_conductor.gd`) — tracks BPM, fires `Signals.Beat_Pass` every beat interval using `_process` + frame time accumulation. Drives `MusicPlayer` and `MetronomePlayer` child nodes.

### Scene Structure (`main_scene.tscn`)
```
MainScene (Node2D)                  ← main_scene.gd
├── Background (Node2D)             ← 4 background sprites + Bridge
├── CanvasLayer                     ← HUD layer
│   ├── ParallaxBackground
│   └── FeedbackTextAnchor (Control) ← anchor for hit/miss text positioning
├── YsortObjects (Node2D, y_sort)   ← player + all static obstacles
│   └── Player (CharacterBody2D)    ← player.gd
├── AttackInputHandler (Node)       ← attack_input_handler.gd
├── NavigationRegion2D              ← walkable area for enemy pathfinding
└── [14 enemies]                    ← direct children of MainScene (not YsortObjects)
```

### World Bounds
Taken from `NavigationPolygon` in `main_scene.tscn`:
- Min: `(-35, -23)`, Max: `(3506, 1746)` — approximately 3541×1769 units

### Beat / Attack Flow
1. `AudioConductor._process` accumulates delta time → calls `beat_passed()` every `60/BPM` seconds
2. `beat_passed()` emits `Signals.Beat_Pass` and plays metronome tick
3. `AttackInputHandler` listens to `Beat_Pass`; tracks key press timestamps using `Time.get_ticks_msec()`
4. Hit window = ±100ms around the beat → emits `Attack_Success` or `Attack_Failure`
5. `Player` and `MainScene` both connect to those signals to spawn slash attacks and show feedback text

### Player (`player.gd`)
- `CharacterBody2D`, speed 600, WASD movement
- In group `"player"` — use this to find it: `get_tree().get_nodes_in_group("player")`
- On `Attack_Success("left_click")` → spawns `sword_slash.tscn` as child with damage 10.0
- On `Attack_Failure("left_click")` → spawns slash with damage 5.0
- `Camera2D` (zoom 0.65) is a child of the Player

### Enemy Types
All enemies are `CharacterBody2D`, in group `"enemies"`, use `NavigationAgent2D` for pathfinding.

| Type | Script | States | Speed | Detection |
|------|--------|--------|-------|-----------|
| Wander | `wander_enemy.gd` | WANDER, PAUSE, CHASE | 90 / 180 chase | 450 |
| Sniper | `sniper_enemy.gd` | WANDER, PAUSE, WINDUP, SHOOTING | 60 | 1000 |
| Shotgun | `shotgun_enemy.gd` | WANDER, PAUSE, WINDUP, SHOOTING | 60 | 600 |
| Charger | `charger_enemy.gd` | WANDER, PAUSE, WINDUP, CHARGING, RECOVERING | 60 / 750 charge | 600 |

### UI / HUD
- Lives on `CanvasLayer` in `main_scene.tscn`
- `FeedbackTextAnchor` (Control node, `unique_name_in_owner = true`) is used as a position anchor — feedback text instances are placed at its `.position`
- `main_scene.gd` references the CanvasLayer and anchor with `%CanvasLayer` / `%FeedbackTextAnchor`
- New HUD elements should be added as children of `CanvasLayer`

## Workflow — REQUIRED for Big Build Tasks

Big build tasks **must** run the `/pipeline` command before writing any code.

**What counts as a big build task (run pipeline):** adding a feature, creating a new scene/script, multi-file work, wiring up nodes across systems, implementing anything described in Current State as "not yet implemented" or "in progress."

**What does NOT need the pipeline (just edit directly):** answering questions, explaining code, small edits, tweaks (one-line fixes, geometry adjustments, color changes, condition flips, renames), or fixing a single typo. Use judgment — if the diff is obvious and the context is fresh, edit directly and explain.

The pipeline steps are:
1. **Context** — Explore agent gathers all relevant files and constraints
2. **Plan** — Plan agent produces a file-by-file implementation plan
3. **[PAUSE]** — Present plan to user and wait for explicit approval before writing any code
4. **Implement** — General-purpose agent executes the approved plan
5. **Verify** — Explore agent checks the implementation for correctness and completeness

## Conventions
- Groups are the standard way to find dynamic objects: `"player"`, `"enemies"`
- Signals autoload (`Signals`) is used for all cross-system events — don't use direct node references for communication between unrelated systems
- Attack keys are string names matching Godot InputMap actions: `"q"`, `"e"`, `"r"`, `"left_click"`
- Enemy sprites are scaled to 0.375x in their scenes
- `unique_name_in_owner = true` + `%NodeName` syntax used for important scene-wide node references

## Current State (as of May 2026)
- Slash attack (left click) fully implemented with hit/miss beat detection
- Q, E, R attack keys implemented as combo finishers (`spawn_e_combo`, `spawn_r_combo`, `spawn_q_combo` in `player.gd`); combos triggered via `Combo_Initiated` signal
- Right click and dash inputs wired
- Player health / damage / death system implemented (`take_damage`, `heal`, `is_dead`, `Player_Damaged`, `Player_Died` signals)
- Enemy health / death system implemented for all enemy types + bosses (each has `take_damage()`, emits `Enemy_Killed`)
- Style meter system (`systems/style_meter.gd`) tracks kills and dodges
- Minimap implemented (`objects/minimap.gd`) and instantiated in `main_scene.tscn` CanvasLayer
- Procedural dungeon generation active — `dungeon_generator.gd` runs on `main_scene.gd` startup; 14 regular rooms (a–n) + 4 unique rooms (tent_camp, mountain_cave, ice_cliff, ruined_town) + start/boss/empty rooms
- Empty rooms now have collision (StaticBody2D, layer 2) so the player can't walk through unreachable cells
- Loading screens wired: `screens/loading_scene.tscn` (threaded scene load from main menu) and `ui/loading_screen.tscn` (in-scene progress via `Dungeon_Gen_Progress` signal)
- Pause menu (ESC) with Resume / Settings / Quit; settings menu has SFX/Music volume sliders and an intentional "crash" button that sets fried audio
- Bosses: `king_boss.gd`, `knight_boss.gd`, `basic_boss.gd`, plus summons (`summon_knight.gd`, `summon_crossbow.gd`)
- Additional enemy types beyond the original 4: ballista, catapult, lowknight/medknight/highknight
