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
  - `Player_Damaged(current_health, max_health)` — emitted when player takes damage
  - `Player_Died()` — emitted when player HP reaches 0
- **`AudioConductor`** (`audio_conductor.gd`) — tracks BPM, fires `Signals.Beat_Pass` every beat interval using `_process` + frame time accumulation. Drives `MusicPlayer` and `MetronomePlayer` child nodes.
- **`CutsceneManager`** (`systems/cutscene_manager.gd`) — handles boss intro cutscene: pans camera to boss, plays `boss_intro_ui.tscn` card, then pans back and calls `boss.start_fighting()`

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
- **Attacks** use `weapon_slash.tscn` (renamed from `sword_slash.tscn`) with a `slash_type` param:
  - `Attack_Success("left_click")` → `slash_type = "short"`, damage 15.0
  - `Attack_Failure("left_click")` → `slash_type = "short"`, damage 5.0
  - `Attack_Success("right_click")` → `slash_type = "long"` (spear), damage 20.0
  - `Attack_Failure("right_click")` → `slash_type = "long"`, damage 5.0
- **Dash** (`attack_key = "dash"`): on-beat dash grants invincibility frames (yellow tint); off-beat dash has no iframes
- `Camera2D` (zoom 0.65) is a child of the Player — `CutsceneManager` temporarily reparents it during boss cutscene
- Has `MeleeDetector` Area2D — takes damage from enemies with `melee_damage` property (1s cooldown)

### Enemy Types
All enemies are `CharacterBody2D`, in group `"enemies"`, use `NavigationAgent2D` for pathfinding.

| Type | Script | States | Speed | Detection |
|------|--------|--------|-------|-----------|
| Wander | `wander_enemy.gd` | WANDER, PAUSE, CHASE | 90 / 180 chase | 450 |
| Sniper | `sniper_enemy.gd` | WANDER, PAUSE, WINDUP, SHOOTING | 60 | 1000 |
| Shotgun | `shotgun_enemy.gd` | WANDER, PAUSE, WINDUP, SHOOTING | 60 | 600 |
| Charger | `charger_enemy.gd` | WANDER, PAUSE, WINDUP, CHARGING, RECOVERING | 60 / 750 charge | 600 |
| **Boss** | `basic_boss.gd` | IDLE, ATTACKING, COOLDOWN | stationary | 600 (triggers cutscene) |

**Boss** (`basic_boss.gd/tscn`): 300 HP, 4 attack patterns (ring, shotgun, barrage, scatter). Activates once when player enters detection radius — triggers `CutsceneManager.trigger_boss_cutscene()`. Needs a `ui` reference set by `CutsceneManager` to update its healthbar. Call `take_damage(amount)` to damage it.

### UI / HUD
- Lives on `CanvasLayer` in `main_scene.tscn`
- `FeedbackTextAnchor` (Control node, `unique_name_in_owner = true`) is used as a position anchor — feedback text instances are placed at its `.position`
- `main_scene.gd` references the CanvasLayer and anchor with `%CanvasLayer` / `%FeedbackTextAnchor`
- New HUD elements should be added as children of `CanvasLayer`
- **`boss_intro_ui.tscn`** (`ui/boss_intro_ui.gd`) — boss cutscene card + persistent healthbar; managed by `CutsceneManager`. Has `play()` (async, shows intro card), `show_healthbar(name)`, `update_health(current, max)`, and `hide_healthbar()`
- **`rhythm_bar.tscn`** (`objects/ui/`) — rhythm/beat UI element (in progress)

## Workflow — REQUIRED for Build Tasks

Any task that involves creating files, modifying scenes/scripts, or adding features **must** automatically run the `/pipeline` command. Do not write any code before doing this.

**What counts as a build task:** adding a feature, creating a new scene/script, modifying existing scripts, wiring up nodes, implementing anything described in Current State as "not yet implemented" or "in progress."

**What does NOT need the pipeline:** answering questions, explaining code, fixing a single typo, renaming a variable.

The pipeline steps are:
1. **Context** — Explore agent gathers all relevant files and constraints
2. **Plan** — Plan agent produces a file-by-file implementation plan
3. **[PAUSE]** — Present plan to user and wait for explicit approval before writing any code
4. **Implement** — General-purpose agent executes the approved plan
5. **Verify** — Explore agent checks the implementation for correctness and completeness

## Conventions
- Groups are the standard way to find dynamic objects: `"player"`, `"enemies"`
- Signals autoload (`Signals`) is used for all cross-system events — don't use direct node references for communication between unrelated systems
- Attack keys are string names matching Godot InputMap actions: `"q"`, `"e"`, `"r"`, `"left_click"`, `"right_click"`, `"dash"`
- Enemy sprites are scaled to 0.375x in their scenes
- `unique_name_in_owner = true` + `%NodeName` syntax used for important scene-wide node references
- Weapon scenes use `weapon_slash.tscn` with `slash_type` property (`"short"` = sword, `"long"` = spear)
- Fonts available in `crashbeat/fonts/`: Asimovian, Audiowide, Gugi, ZenDots

## Current State (as of March 2026)
- Slash attack (left click) fully implemented with hit/miss beat detection
- Spear attack (right click) implemented — uses `weapon_slash.tscn` with `slash_type = "long"`
- Dash mechanic implemented — on-beat dash grants invincibility frames
- Player health system implemented (`take_damage`, `Player_Damaged`/`Player_Died` signals)
- 4 enemy types placed in world, AI working
- Boss (`basic_boss`) implemented with cutscene intro and 4 attack patterns
- `CutsceneManager` autoload implemented
- Minimap: not yet implemented (in progress)
- Rhythm bar (`rhythm_bar.tscn`): in progress
- Q, E, R attack keys recognized but have no attack behavior yet
