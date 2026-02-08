# Slipstream Survivors — Architecture & Code Guide

> **Last updated:** 2026-02-07  
> **Engine:** Godot 4.6 (GDScript)  
> **Project path:** `AiGame/`

---

## Table of Contents

1. [Project File Map](#1-project-file-map)
2. [Runtime Scene Tree](#2-runtime-scene-tree)
3. [Autoload Singletons](#3-autoload-singletons)
4. [Physics / Collision Layers](#4-physics--collision-layers)
5. [Player Systems](#5-player-systems)
6. [Enemy Systems](#6-enemy-systems)
7. [Upgrade System](#7-upgrade-system)
8. [Arena / Map System](#8-arena--map-system)
9. [Visual Effects Pipeline](#9-visual-effects-pipeline)
10. [Audio System](#10-audio-system)
11. [UI Layer](#11-ui-layer)
12. [Data Flow Diagram](#12-data-flow-diagram)
13. [Design Patterns Used](#13-design-patterns-used)
14. [Conventions & Godot 4.6 Notes](#14-conventions--godot-46-notes)
15. [What's Built vs. What's Planned](#15-whats-built-vs-whats-planned)

---

## 1. Project File Map

```
AiGame/
├── project.godot                          # Engine config, autoloads, input map, physics layers
├── docs/
│   ├── TECHNICAL_DESIGN_SPEC.md           # Game design document
│   └── ARCHITECTURE.md                    # ← You are here
│
├── scenes/                                # .tscn scene files (node composition)
│   ├── game/
│   │   ├── game.tscn                      # Main game scene — arena + vehicle + UI
│   │   └── hud.tscn                       # HP/XP bars, kill counter, timer
│   ├── player/
│   │   └── vehicle.tscn                   # CharacterBody2D with gunner, hitbox, pickup magnet
│   ├── enemies/
│   │   ├── base_enemy.tscn                # Shambler (default enemy)
│   │   ├── runner_enemy.tscn              # Fast, fragile
│   │   ├── tank_enemy.tscn                # Slow, high HP
│   │   ├── spitter_enemy.tscn             # Ranged, keeps distance
│   │   └── swarm_enemy.tscn              # Small, spawns in packs
│   ├── projectiles/
│   │   ├── bullet.tscn                    # Player gunner bullets
│   │   └── enemy_bullet.tscn             # Spitter enemy bullets
│   ├── pickups/
│   │   └── xp_gem.tscn                   # XP drop from enemies
│   └── ui/
│       ├── main_menu.tscn                 # Title screen (entry point)
│       ├── level_up_screen.tscn           # Card selection overlay
│       └── game_over_screen.tscn          # End-of-run stats
│
├── scripts/                               # .gd logic files
│   ├── autoload/                          # Singletons (registered in project.godot)
│   │   ├── game_manager.gd               # Run lifecycle, HP, XP, difficulty
│   │   ├── upgrade_manager.gd            # 17 upgrades, weighted selection
│   │   ├── sfx_manager.gd                # Procedural sound effects
│   │   └── vfx_manager.gd                # Centralized VFX spawning
│   ├── player/
│   │   ├── vehicle_controller.gd          # Arcade drift physics, input, damage
│   │   ├── gunner_ai.gd                  # Auto-targeting turret
│   │   ├── pickup_magnet.gd              # XP gem attraction
│   │   ├── screen_shake_camera.gd        # Trauma-based camera shake
│   │   └── (via vehicle.tscn)             # TireTrack is attached to a child node
│   ├── enemies/
│   │   ├── enemy_base.gd                 # All 5 enemy types in one script (EnemyType enum)
│   │   └── enemy_spawner.gd              # Difficulty-gated wave spawning
│   ├── effects/
│   │   ├── death_effect.gd               # Burst particles on enemy death
│   │   ├── damage_number.gd              # Floating damage text
│   │   ├── tire_track.gd                 # Drift skid marks
│   │   └── xp_pop.gd                     # "+N XP" floating text
│   ├── game/
│   │   ├── game.gd                        # Main scene controller — loads theme, starts run
│   │   ├── arena_theme.gd                 # Data class defining arena visuals (ArenaTheme)
│   │   ├── arena_decorator.gd             # Builds themed arena: ground, tracks, obstacles, curbs
│   │   ├── arena_obstacle.gd              # StaticBody2D — blocks player, drawn procedurally
│   │   ├── arena_grid.gd                  # Subtle movement-feedback grid on floor
│   │   ├── draw_patch.gd                  # Irregular sand patches (ground variety)
│   │   ├── draw_tracks.gd                # Dark asphalt roads with dashed center lines
│   │   ├── draw_decoration.gd            # Visual-only: cones, pebbles, billboards, spectators
│   │   └── draw_curbs.gd                 # Blue/white striped curb walls
│   ├── pickups/
│   │   └── xp_gem.gd                     # Gem behavior, magnet attraction
│   ├── projectiles/
│   │   ├── bullet.gd                      # Player bullet with pierce
│   │   └── enemy_bullet.gd               # Spitter bullet
│   └── ui/
│       ├── main_menu.gd                   # Play/Quit buttons
│       ├── hud.gd                         # Live HP/XP/timer display
│       ├── level_up_ui.gd                # Upgrade card presentation
│       └── game_over_screen.gd           # Stats display, restart/menu
```

---

## 2. Runtime Scene Tree

When a run is active, the scene tree looks like this:

```
Game (Node2D)                              ← game.gd — loads theme, starts run
├── Background (ColorRect)                 ← Full arena-sized rect, theme ground color
├── ArenaGrid (Node2D)                     ← arena_grid.gd — subtle grid lines
├── ArenaDecorator (Node2D)                ← arena_decorator.gd — builds everything below:
│   ├── GroundPatches (Node2D)             ← 30 irregular sand patch shapes (z_index: -10)
│   ├── TrackPaths (Node2D)                ← Dark road strips + dashed lines (z_index: -9)
│   ├── Decorations (Node2D)               ← Visual-only objects (z_index: -5)
│   │   ├── Cone ×20                       ← Orange traffic cones
│   │   ├── Pebble ×40                     ← Small ground clutter
│   │   ├── Billboard ×8                   ← "COLD COLA", "ROUTE 66" etc.
│   │   ├── Spectators ×12                ← Crowd clusters near edges
│   │   └── OilStain ×15                  ← Dark splotches on track
│   ├── Obstacles (Node2D)                 ← Physics objects (z_index: -2)
│   │   ├── Cactus ×25 (StaticBody2D)     ← Green cacti with arms
│   │   ├── Rock ×18 (StaticBody2D)        ← Irregular rock shapes
│   │   ├── TireBarrier ×10 (StaticBody2D) ← Stacked tire clusters
│   │   └── Barrier ×8 (StaticBody2D)      ← Concrete jersey barriers
│   └── WallCurbs (Node2D)                ← Blue/white striped border (z_index: -1)
├── Arena (Node2D)
│   └── Walls (StaticBody2D)              ← Invisible collision walls (layer 32)
│       ├── WallTop (CollisionShape2D)
│       ├── WallBottom (CollisionShape2D)
│       ├── WallLeft (CollisionShape2D)
│       └── WallRight (CollisionShape2D)
├── YSortRoot (Node2D, y_sort=true)        ← Depth sorting for all game entities
│   ├── Vehicle (CharacterBody2D)          ← vehicle_controller.gd
│   │   ├── Sprite (Polygon2D)             ← Blue vehicle body
│   │   ├── FrontIndicator (Polygon2D)     ← Darker triangle at nose
│   │   ├── CollisionShape (Rectangle)
│   │   ├── Gunner (Node2D)               ← gunner_ai.gd
│   │   │   ├── TurretSprite (Polygon2D)   ← Yellow turret base
│   │   │   │   ├── BarrelSprite (Polygon2D) ← Gun barrel
│   │   │   │   └── Muzzle (Marker2D)     ← Bullet spawn point
│   │   │   └── DetectionArea (Area2D)     ← 300px enemy detection radius
│   │   ├── HitboxArea (Area2D)            ← Enemy contact detection
│   │   ├── PickupArea (Area2D)            ← XP gem magnet zone
│   │   ├── TireTrack (Node2D)             ← tire_track.gd — drift skid marks
│   │   └── Camera2D                       ← screen_shake_camera.gd
│   ├── Enemies (Node2D)                   ← Group: "enemies_container"
│   └── Pickups (Node2D)                   ← Group: "pickups_container"
├── Projectiles (Node2D)                   ← Group: "projectiles_container"
├── EnemySpawner (Node2D)                  ← enemy_spawner.gd
├── HUD (CanvasLayer)
├── LevelUpUI (CanvasLayer)
└── GameOverScreen (CanvasLayer)
```

---

## 3. Autoload Singletons

Four singletons registered in `project.godot`, accessible globally:

### GameManager (`scripts/autoload/game_manager.gd`)

**Purpose:** Run lifecycle, player state, difficulty scaling.

| Signal                             | Emitted When                           |
| ---------------------------------- | -------------------------------------- |
| `run_started`                      | `start_run()` called                   |
| `run_ended(stats)`                 | HP reaches 0 or timer expires          |
| `difficulty_changed(difficulty)`   | Every 30s, difficulty increments       |
| `enemy_killed(position, xp_value)` | Enemy dies → kill count, XP drops      |
| `xp_collected(amount)`             | Player picks up XP gem                 |
| `level_up(new_level)`              | XP threshold hit → triggers upgrade UI |
| `player_died`                      | HP ≤ 0                                 |

| Key State              | Type  | Default | Notes                                    |
| ---------------------- | ----- | ------- | ---------------------------------------- |
| `is_running`           | bool  | false   | Gates all gameplay `_process` calls      |
| `difficulty`           | float | 1.0     | Increments every 30s, drives spawn rates |
| `player_hp`            | float | 100.0   | Current health                           |
| `current_level`        | int   | 1       | XP level, drives `level_up` signal       |
| `kill_count`           | int   | 0       | Total enemies killed this run            |
| `run_duration_seconds` | float | 600.0   | 10-minute run target                     |

**Special mechanics:**

- `take_damage(amount)` applies UpgradeManager's `damage_reduction` (capped at 80%)
- `_process()` applies `hp_regen` from upgrades each frame
- XP per level formula: `base_xp_per_level * (xp_growth_rate ^ current_level)` → 20 × 1.2^level

### UpgradeManager (`scripts/autoload/upgrade_manager.gd`)

**Purpose:** 17 upgrades across 4 color-coded categories, weighted random selection.

| Category        | Color                  | Examples                                                                                              |
| --------------- | ---------------------- | ----------------------------------------------------------------------------------------------------- |
| Weapon (red)    | `Color(0.9, 0.3, 0.3)` | bullet_damage, fire_rate, bullet_count, piercing_rounds, explosive_rounds, bullet_speed, bullet_scale |
| Gunner (yellow) | `Color(0.9, 0.8, 0.2)` | gunner_range, turret_speed, accuracy                                                                  |
| Vehicle (blue)  | `Color(0.3, 0.5, 0.9)` | max_speed, turn_speed, max_hp, armor                                                                  |
| Utility (green) | `Color(0.3, 0.8, 0.3)` | magnet_radius, xp_bonus, hp_regen                                                                     |

**Key methods:**

- `get_random_choices(3)` → weighted selection without replacement for level-up cards
- `apply_upgrade(id)` → increments level, applies stat bonuses
- `get_stat_bonus(stat)` → returns summed bonus for a stat across all upgrades
- `reset_for_run()` → clears all upgrades at run start

### SFXManager (`scripts/autoload/sfx_manager.gd`)

**Purpose:** Procedurally generated sound effects at 22050 Hz / 8-bit.

| Sound         | Trigger                                     |
| ------------- | ------------------------------------------- |
| `shoot`       | Gunner fires bullet                         |
| `enemy_death` | Enemy killed (via `enemy_killed` signal)    |
| `xp_pickup`   | Gem collected (via `xp_collected` signal)   |
| `level_up`    | Level threshold hit (via `level_up` signal) |
| `player_hit`  | Vehicle takes contact damage                |

No external audio files needed — all sounds are synthesized at startup via `_make_tone()`.

### VFXManager (`scripts/autoload/vfx_manager.gd`)

**Purpose:** Centralized spawning for visual effects.

| Method                                        | Effect                                           |
| --------------------------------------------- | ------------------------------------------------ |
| `spawn_death_effect(pos, color, size)`        | Burst of colored square particles                |
| `spawn_damage_number(value, pos, color, big)` | Floating damage text with gravity                |
| `spawn_xp_pop(amount, pos)`                   | Cyan "+N" text floating up                       |
| `screen_shake(amount)`                        | Delegates to all nodes in `"screen_shake"` group |

All effects are `Node2D.new()` + `set_script()` — lightweight, no scene loading.

---

## 4. Physics / Collision Layers

| Layer Name           | Bit Value  | Used By                                 |
| -------------------- | ---------- | --------------------------------------- |
| `player_vehicle`     | 1          | Vehicle CharacterBody2D                 |
| `enemies`            | 2          | All enemy CharacterBody2Ds              |
| `player_projectiles` | 3 (bit 4)  | Player bullets                          |
| `enemy_projectiles`  | 4 (bit 8)  | Spitter bullets                         |
| `pickups`            | 5 (bit 16) | XP gems                                 |
| `arena_walls`        | 6 (bit 32) | Wall colliders + obstacle StaticBody2Ds |

### Collision Matrix

| Entity            | `collision_layer` | `collision_mask` | Collides With                              |
| ----------------- | ----------------- | ---------------- | ------------------------------------------ |
| Vehicle           | 1                 | 38 (2+4+32)      | Enemies, enemy bullets, walls/obstacles    |
| Enemies           | 2                 | 6 (2+4)          | Other enemies, player bullets              |
| Player Bullets    | 4                 | 2                | Enemies                                    |
| Enemy Bullets     | 8                 | 1                | Player vehicle                             |
| XP Gems           | 16                | 0                | Nothing (detected by PickupArea)           |
| Walls / Obstacles | 32                | 0                | Nothing (static, detected by vehicle mask) |

**Key design decision:** Enemies do NOT collide with arena obstacles (no mask for layer 6). This is intentional — enemies walk through rocks/cacti, preventing them from getting stuck. Only the player has to navigate around obstacles, creating tactical driving decisions.

---

## 5. Player Systems

### Vehicle Controller (`vehicle_controller.gd`)

Arcade drift physics inspired by Super Skidmarks:

```
Per frame:
  1. Read input: throttle, brake, steer
  2. Rotate vehicle (only when speed > 10)
     → effective_turn_speed = base + UpgradeManager bonus
  3. Calculate forward vector from rotation
  4. Apply acceleration/brake/friction to current_speed
  5. Clamp speed to effective_max_speed (base + upgrade bonus)
  6. Blend velocity with drift_factor lerp (0.15 = slightly drifty)
  7. move_and_slide()
```

| Stat            | Base  | Modified By Upgrades     |
| --------------- | ----- | ------------------------ |
| `max_speed`     | 400   | ✅ `max_speed` bonus     |
| `turn_speed`    | 3.0   | ✅ `turn_speed` bonus    |
| `drift_factor`  | 0.15  | ❌ fixed                 |
| `max_hp`        | 100.0 | ✅ `max_hp` bonus        |
| `magnet_radius` | 80px  | ✅ `magnet_radius` bonus |

**Damage handling:**

- Enemy contact → `GameManager.take_damage()` with damage_reduction
- Red flash tween (2x red → white over 0.2s)
- 150px knockback away from enemy
- Screen shake (0.4 intensity)
- Floating damage number in red

### Gunner AI (`gunner_ai.gd`)

Autonomous turret mounted on vehicle:

```
Per frame:
  1. Query DetectionArea for enemy bodies
  2. Find nearest enemy within range
  3. Rotate turret toward target (smooth lerp at turret_rotation_speed)
  4. If angle error < accuracy_threshold and shoot_timer ready:
     → Spawn bullet from Muzzle marker
     → Play "shoot" SFX
  5. If no target: slowly return turret to forward
```

Turret rotation uses `+PI/2` offset (vehicle faces -Y in Godot 2D, turret sprite faces right).

### Camera (`screen_shake_camera.gd`)

Trauma-based screen shake system:

- `shake(amount)` adds to trauma (capped at 1.0)
- Shake intensity = trauma² (quadratic falloff)
- Pseudo-noise offset using `sin(time * frequency)`
- Decays naturally each frame
- In `"screen_shake"` group for VFXManager access

---

## 6. Enemy Systems

### Enemy Base (`enemy_base.gd`)

Single script handles all 5 types via `EnemyType` enum:

| Type     | Speed | HP  | Contact Dmg | XP  | Behavior                               |
| -------- | ----- | --- | ----------- | --- | -------------------------------------- |
| SHAMBLER | 80    | 20  | 10          | 3   | Walk at player                         |
| RUNNER   | 160   | 10  | 15          | 5   | Fast walk at player                    |
| TANK     | 40    | 80  | 25          | 10  | Slow walk at player                    |
| SPITTER  | 70    | 30  | 8           | 8   | Strafe + ranged attack                 |
| SWARM    | 100   | 8   | 5           | 1   | Walk at player (spawn in packs of 4-7) |

**Spitter special behavior:**

- Maintains `preferred_distance` (250px) — retreats if too close, strafes when at range
- Fires `enemy_bullet.tscn` with configurable speed/damage
- Has separate `shoot_timer` and `shoot_interval`

**On hit:**

- White flash (modulate → 10,10,10,1 → back to white over 0.12s)
- Squash effect (scale 1.2×0.8 → 1.0×1.0 elastic tween)
- Knockback away from player
- Floating damage number (yellow)

**On death:**

- Death burst particles (color-coded, size scaled by type)
- Screen shake (scaled: 0.15 base × size_mult)
- XP gems spawned (1-3 gems depending on XP value, color-coded by worth)

### Enemy Spawner (`enemy_spawner.gd`)

Difficulty-gated spawning with weighted random selection:

| Difficulty | Types Available |
| ---------- | --------------- |
| 1+         | Shambler        |
| 2+         | + Runner        |
| 3+         | + Swarm         |
| 4+         | + Spitter       |
| 5+         | + Tank          |

- Spawn rate: `base_spawn_interval / difficulty` (min 0.2s)
- Enemies per spawn: `ceil(difficulty / 2)` (max 10)
- Stats scale with difficulty: `base_hp + (difficulty - 1) × hp_scale`
- Swarm packs: 4-7 enemies clustered within 40px scatter
- All spawns clamped to `arena_rect` bounds (20px margin)
- Max 500 active enemies

---

## 7. Upgrade System

17 upgrades defined as dictionaries in `upgrade_manager.gd`:

Each upgrade has:

- `id`, `name`, `description`, `category`, `color`
- `max_level` (most are 5)
- `stat_bonuses`: Dictionary mapping stat names to per-level bonus values
- `weight`: Rarity weighting for random selection (higher = more common)

**Selection flow:**

1. `level_up` signal fires → LevelUpUI pauses game
2. `get_random_choices(3)` → weighted pick without replacement (skips maxed upgrades)
3. Player picks one → `apply_upgrade(id)` → `active_upgrades[id]` increments
4. Any script calls `get_stat_bonus("stat_name")` to read cumulative bonus value

**Stat modifier pipeline:**

```
Vehicle reads:  max_speed + UpgradeManager.get_stat_bonus("max_speed")
Gunner reads:   shoot_interval - UpgradeManager.get_stat_bonus("fire_rate")
Bullet reads:   base_damage + UpgradeManager.get_stat_bonus("bullet_damage")
GameManager:    damage_taken *= (1.0 - min(damage_reduction, 0.8))
```

---

## 8. Arena / Map System

The arena system is data-driven and theme-able. Currently one theme (Desert Rally) is implemented.

### Architecture

```
ArenaTheme (RefCounted)          ← Pure data: colors, obstacle configs, track paths
     │
     ▼
ArenaDecorator (Node2D)          ← Builder: reads theme, creates child nodes
     │
     ├── GroundPatches           ← draw_patch.gd × 30
     ├── TrackPaths              ← draw_tracks.gd (draws all road segments)
     ├── Decorations             ← draw_decoration.gd × many
     ├── Obstacles               ← arena_obstacle.gd × many (StaticBody2D)
     └── WallCurbs               ← draw_curbs.gd (striped border)
```

### ArenaTheme (`arena_theme.gd`)

A `RefCounted` class with static factory methods. Each arena's visual identity:

| Property           | Desert Rally Value                          | Purpose                  |
| ------------------ | ------------------------------------------- | ------------------------ |
| `ground_color`     | Warm sand (0.82, 0.72, 0.50)                | Background fill          |
| `ground_color_alt` | Darker sand (0.74, 0.62, 0.40)              | Irregular ground patches |
| `track_color`      | Dark asphalt (0.30, 0.28, 0.25)             | Road surface             |
| `grid_color`       | Subtle sand (0.72, 0.62, 0.42, 0.2)         | Movement feedback grid   |
| `wall_color_a`     | Blue (0.15, 0.40, 0.85)                     | Alternating curb stripe  |
| `wall_color_b`     | White (0.92, 0.92, 0.92)                    | Alternating curb stripe  |
| `obstacles[]`      | Cacti, rocks, tires, barriers               | Physics objects          |
| `decorations[]`    | Cones, pebbles, billboards, spectators, oil | Visual-only objects      |
| `track_paths[]`    | Cross roads + ring road                     | Dark road strips         |

**Adding a new arena:** Create a new static method (e.g., `ArenaTheme.snow()`) returning a themed instance. The `game.gd` line `ArenaTheme.desert()` is the only thing to change.

### ArenaDecorator (`arena_decorator.gd`)

Builder pattern — called once at game start:

1. Clears any previous children
2. Builds layers back-to-front by z_index:
   - **z -10:** Ground patches (irregular sand blobs)
   - **z -9:** Track paths (asphalt roads + dashed center lines)
   - **z -5:** Decorations (visual-only objects)
   - **z -2:** Obstacles (StaticBody2D with collision)
   - **z -1:** Wall curbs (striped border pattern)

All drawing uses `_draw()` overrides — no textures or sprites needed.

### Arena Obstacles (`arena_obstacle.gd`)

StaticBody2D on collision layer 32 (arena_walls). The vehicle mask includes layer 32, so the player bounces off obstacles. Enemies have no mask for layer 32 and walk through.

4 obstacle types with procedural drawing:

- **Cactus:** Green trunk + arms + shadow ellipse
- **Rock:** Seeded random polygon with highlight edge
- **Tire Barrier:** 3 circles (tires) with rim highlights
- **Concrete Barrier:** Jersey barrier shape with red/white warning stripes

Obstacles are kept 200px+ from center (player spawn safe zone).

### Decoration Drawing Scripts

Lightweight `Node2D` scripts using metadata and `_draw()`:

| Script               | Draws                                       | Notes                                 |
| -------------------- | ------------------------------------------- | ------------------------------------- |
| `draw_patch.gd`      | Seeded irregular polygon                    | Ground variety                        |
| `draw_tracks.gd`     | Road lines + dashed center                  | Multi-segment paths                   |
| `draw_decoration.gd` | Cones, pebbles, billboards, spectators, oil | Billboard has pixel-art text renderer |
| `draw_curbs.gd`      | Alternating color stripes                   | All 4 walls + corners                 |

**Billboard pixel text:** Since `_draw()` can't render fonts, billboards use a 3×5 pixel bitmap font rendered as tiny rectangles. Full A-Z + 0-1-6 character set encoded as 3-bit rows.

---

## 9. Visual Effects Pipeline

All VFX are script-only Node2Ds (no scene files). Spawned by VFXManager:

| Effect        | File                           | Trigger                             | Behavior                                                                             |
| ------------- | ------------------------------ | ----------------------------------- | ------------------------------------------------------------------------------------ |
| Death Burst   | `death_effect.gd`              | Enemy death                         | 12 colored square particles, size scaled by type, gravity + fade, 0.8s lifetime      |
| Damage Number | `damage_number.gd`             | Any `take_damage()`                 | Float up with gravity arc, scale pop, shadow, color-coded (yellow=enemy, red=player) |
| XP Pop        | `xp_pop.gd`                    | XP gem collected                    | Cyan "+N" text, floats up, fades out                                                 |
| Tire Tracks   | `tire_track.gd`                | Vehicle drifting                    | Skid marks at rear wheel positions, fade over 2s                                     |
| Screen Shake  | `screen_shake_camera.gd`       | Bullet hit, enemy death, player hit | Trauma-based, quadratic falloff, tunable intensity                                   |
| Hit Flash     | `enemy_base.gd` inline         | Enemy hit                           | White flash + squash/stretch elastic tween                                           |
| Vehicle Flash | `vehicle_controller.gd` inline | Player hit                          | Red flash tween (0.2s)                                                               |

---

## 10. Audio System

`SFXManager` generates all sounds procedurally at startup — **zero external audio files**.

Generated at 22050 Hz / 8-bit mono using `_make_tone()`:

| Sound       | Waveform             | Duration    |
| ----------- | -------------------- | ----------- |
| shoot       | ~600 Hz sine + decay | Short burst |
| enemy_death | Low freq + noise     | Short       |
| xp_pickup   | High-pitched chirp   | Short       |
| level_up    | Ascending tones      | Longer      |
| player_hit  | Low thud + noise     | Short       |

Auto-connected to GameManager signals for `enemy_death`, `xp_pickup`, `level_up`. Manual calls for `shoot` and `player_hit`.

---

## 11. UI Layer

All UI uses CanvasLayer (always on top of game world):

| Screen        | File                  | Behavior                                                                                                     |
| ------------- | --------------------- | ------------------------------------------------------------------------------------------------------------ |
| **Main Menu** | `main_menu.gd`        | "SLIPSTREAM SURVIVORS" title, Play/Quit buttons. Transitions to game scene.                                  |
| **HUD**       | `hud.gd`              | HP bar (red), XP bar (cyan), level display, kill counter, timer. Updates every frame from GameManager state. |
| **Level Up**  | `level_up_ui.gd`      | Pauses game, shows 3 styled upgrade cards with category colors. Click to apply.                              |
| **Game Over** | `game_over_screen.gd` | Shows time survived, kills, level reached. Restart or return to menu.                                        |

Level-up cards are styled with:

- Category-colored left border
- Title, description, current level indicator
- Hover highlight effect
- Connected to `UpgradeManager.apply_upgrade()`

---

## 12. Data Flow Diagram

```
                    ┌──────────────┐
                    │  Input Map   │  (W/A/S/D, Gamepad)
                    └──────┬───────┘
                           │
                           ▼
                  ┌─────────────────┐
                  │    Vehicle      │
                  │  Controller     │  Reads input → move_and_slide()
                  └───────┬─────────┘
                          │ position
                          ▼
              ┌───────────────────────┐
              │     Gunner AI         │  Finds nearest enemy in Area2D
              │  (child of Vehicle)   │  Fires bullets at target
              └───────────┬───────────┘
                          │ spawn bullet
                          ▼
              ┌───────────────────────┐
              │       Bullet          │  Moves in direction, checks pierce
              │  (player_projectile)  │  On hit → enemy.take_damage()
              └───────────┬───────────┘
                          │ damage
                          ▼
              ┌───────────────────────┐
              │     Enemy Base        │  HP tracking, death → XP gems
              │  (CharacterBody2D)    │  Contact → vehicle.take_damage()
              └───────┬───────────────┘
                      │ die()
                      ▼
    ┌─────────────────────────────────────┐
    │           GameManager               │
    │  enemy_killed → kill_count++        │
    │  xp_collected → check level up      │
    │  level_up → UpgradeManager.offer()  │
    │  take_damage → check player_died    │
    └─────────────────────────────────────┘
              │                    │
              ▼                    ▼
    ┌──────────────┐     ┌────────────────┐
    │ VFX Manager  │     │  SFX Manager   │
    │ (particles,  │     │ (procedural    │
    │  shake, etc) │     │  audio)        │
    └──────────────┘     └────────────────┘
```

---

## 13. Design Patterns Used

| Pattern                          | Where                                                      | Why                                      |
| -------------------------------- | ---------------------------------------------------------- | ---------------------------------------- |
| **Singleton (Autoload)**         | GameManager, UpgradeManager, SFXManager, VFXManager        | Global access to game state and services |
| **Observer (Signals)**           | GameManager signals → SFX, VFX, UI                         | Decoupled communication between systems  |
| **Builder**                      | ArenaDecorator.build()                                     | Constructs complex arena from theme data |
| **Data Object**                  | ArenaTheme, upgrade dictionaries                           | Separate data from behavior              |
| **Factory Method**               | ArenaTheme.desert()                                        | Named constructors for each theme        |
| **Component (Node composition)** | Vehicle scene — gunner, hitbox, pickup, camera, tire track | Modular player entity                    |
| **Strategy (enum + match)**      | EnemyBase.enemy_type → behavior switch                     | Multiple behaviors in one script         |
| **Group-based messaging**        | "screen_shake", "enemies_container", etc.                  | Find nodes without tight coupling        |

---

## 14. Conventions & Godot 4.6 Notes

### Naming Conventions

- **Scripts:** `snake_case.gd` (e.g., `vehicle_controller.gd`)
- **Scenes:** `snake_case.tscn` (e.g., `base_enemy.tscn`)
- **Classes:** `PascalCase` (e.g., `ArenaTheme`)
- **Signals:** `snake_case` past tense (e.g., `enemy_killed`, `run_ended`)
- **Private methods/vars:** Prefixed with `_` (e.g., `_spawn_timer`, `_try_spawn()`)
- **Constants:** `SCREAMING_SNAKE_CASE` (e.g., `BILLBOARD_TEXTS`)

### Godot 4.6 Strict Type Inference

Godot 4.6 enforces strict type inference — the `:=` operator no longer auto-infers types from complex expressions. **All variables must have explicit type annotations:**

```gdscript
# ✅ Correct in 4.6
var speed: float = 400.0
var enemies: Array[Dictionary] = []
var player: Node2D = get_tree().get_first_node_in_group("player_vehicle")

# ❌ Fails in 4.6 (was ok in 4.3)
var speed := 400.0        # Can't infer from literal in some contexts
var player := get_tree()  # Complex expression, can't infer
```

### Method Name Conflicts

Godot 4.6 added built-in `draw_ellipse()` to CanvasItem. Custom drawing helpers must avoid this name. We use `_draw_oval()` instead.

### Physics Layer Mapping

Layer numbers in code use **bit values**, not layer indices:

- Layer 1 = bit 1, Layer 2 = bit 2, Layer 3 = bit 4, Layer 6 = bit 32
- `collision_layer = 32` means "on layer 6"
- `collision_mask = 38` means "detects layers 2 + 3 + 6" (2 + 4 + 32)

---

## 15. What's Built vs. What's Planned

### ✅ Complete

| System                                                                    | Status                                                      |
| ------------------------------------------------------------------------- | ----------------------------------------------------------- |
| Vehicle with drift physics                                                | Working — all upgrade stats integrated                      |
| Auto-targeting gunner turret                                              | Working — fixed aiming bugs (+PI/2 correction)              |
| 5 enemy types (Shambler/Runner/Tank/Spitter/Swarm)                        | Working — difficulty-gated spawning                         |
| 17 upgrades across 4 categories                                           | Working — weighted selection, level-up cards                |
| XP gems + level-up loop                                                   | Working — magnet, scaling XP curve                          |
| HUD (HP, XP, kills, timer)                                                | Working                                                     |
| Main menu                                                                 | Working                                                     |
| Game over screen with stats                                               | Working                                                     |
| Procedural SFX (5 sounds)                                                 | Working — no external audio files                           |
| VFX (death particles, damage numbers, tire tracks, screen shake, XP pops) | Working                                                     |
| Desert Rally arena theme                                                  | Working — ground, roads, obstacles, decorations, curb walls |
| F5 debugging (VS Code + Godot Tools)                                      | Configured                                                  |

### 🔲 Not Yet Built

| System                                                         | Notes                                                          |
| -------------------------------------------------------------- | -------------------------------------------------------------- |
| Additional arena themes (urban, snow, lava, dirt)              | ArenaTheme architecture ready — add new static factory methods |
| Active abilities (boost, ram, shield, magnet pulse, overdrive) | Ability slot designed but not implemented                      |
| Boss enemies                                                   | Not started                                                    |
| Meta-progression (scrap, unlocks, garage)                      | Not started                                                    |
| Multiple vehicles (buggy, van, hot rod, monster truck)         | Only Warthog Truck exists                                      |
| Music / ambient audio                                          | SFX only currently                                             |
| Object pooling                                                 | Not needed yet — performance is fine under 500 enemies         |
| Save/load system                                               | Not started                                                    |
| Mobile/console export                                          | Not started                                                    |
| Minimap                                                        | Not started                                                    |

---

_This document reflects the codebase as of 2026-02-07. Update it when major systems change._
