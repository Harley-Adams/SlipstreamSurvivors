# Technical Design Spec: Slipstream Survivors

> **Status:** Draft v1.0  
> **Date:** 2026-02-07

---

## 1. Game Concept Summary

**Slipstream Survivors** — a **2.5D top-down roguelike** where the player drives a vehicle through bounded arenas swarming with enemies. The camera is a tilted top-down perspective (similar to *Super Skidmarks*) with a colorful, retro-inspired art style. The player only controls the vehicle — steering, accelerating, braking. A gunner mounted on the back **auto-targets and fires at nearby enemies** (similar to the Warthog turret from *Halo*). Survival, upgrades, and escalating enemy waves follow the *Vampire Survivors* loop.

### Core Inspirations

| Inspiration | What We Take From It |
|---|---|
| **Vampire Survivors** | Roguelike loop: survive waves, collect XP, pick upgrades, escalating difficulty, run-based progression |
| **Super Skidmarks** | Top-down vehicle controls with momentum, drift, and arcade physics |
| **Halo Warthog** | Autonomous gunner turret that tracks and fires at enemies independently |

---

## 2. Technology Choice: Godot 4 (GDScript)

### Why Godot 4

| Criteria | Godot 4 |
|---|---|
| **Mac development** | First-class support, native editor |
| **2D/2.5D strength** | Purpose-built 2D engine with optional 3D — ideal for 2.5D top-down |
| **AI-assisted development** | GDScript is concise, Python-like — highly AI-friendly for code generation |
| **Mobile (future)** | Native export to iOS and Android |
| **Console (future)** | Console export available via [W4 Games](https://w4games.com/) and other licensed providers |
| **Cost** | 100% free, MIT license, no revenue share |
| **Performance** | Lightweight; more than sufficient for a 2D sprite-based roguelike with hundreds of enemies |
| **Community** | Large, active, well-documented |

### Alternatives Considered

- **Unity (C#):** Best console pipeline but has licensing costs/complexity. Heavier for a 2D game. Viable fallback.
- **Unreal Engine:** Overkill for a 2D roguelike. Poor 2D tooling.
- **Bevy (Rust):** Immature ecosystem, no console support yet.

### Language

- **GDScript** for gameplay logic (fast iteration, tight engine integration).
- **C# or GDExtension (C/C++)** only if specific systems need performance optimization later (e.g., mass enemy AI with 1000+ entities).

### Rendering Approach

Use Godot's **2D renderer** with layered sprites to achieve the 2.5D look:
- Ground/terrain as tiled 2D layers
- Entities (car, enemies, projectiles) as 2D sprites with slight scaling/shadow tricks for depth
- Optional: use Godot's 2D Y-sort or Z-index to layer sprites for a pseudo-3D feel
- Camera uses a fixed isometric-ish angle achieved purely through art style (pre-rendered or drawn at ~30–45° viewing angle)

This is how Vampire Survivors achieves its look — entirely 2D sprites drawn from a ¾ perspective.

---

## 3. Core Gameplay Loop

```
┌─────────────────────────────────────────────────┐
│                  RUN START                       │
│  Player spawns in arena with base vehicle        │
└──────────────────────┬──────────────────────────┘
                       │
                       ▼
┌─────────────────────────────────────────────────┐
│               SURVIVAL PHASE                     │
│  • Drive around arena                            │
│  • Gunner auto-shoots enemies                    │
│  • Enemies drop XP gems                          │
│  • Collect gems by driving over them             │
│  • Avoid enemy contact (damages vehicle)         │
└──────────────────────┬──────────────────────────┘
                       │
                       ▼ (XP threshold reached)
┌─────────────────────────────────────────────────┐
│                LEVEL UP                           │
│  • Choose 1 of 3 random upgrades                 │
│  • Upgrades affect: weapon, vehicle, gunner      │
│  • Brief pause, then resume                      │
└──────────────────────┬──────────────────────────┘
                       │
                       ▼ (loop continues, difficulty escalates)
┌─────────────────────────────────────────────────┐
│              WAVE ESCALATION                     │
│  • More enemies spawn over time                  │
│  • New enemy types introduced                    │
│  • Elite/boss enemies at milestones              │
└──────────────────────┬──────────────────────────┘
                       │
                       ▼ (vehicle destroyed OR time limit)
┌─────────────────────────────────────────────────┐
│                 RUN END                           │
│  • Show stats (time survived, kills, etc.)       │
│  • Award meta-currency for permanent unlocks     │
│  • Return to garage/menu                         │
└─────────────────────────────────────────────────┘
```

---

## 4. System Architecture

### 4.1 Project Structure

```
AiGame/
├── project.godot
├── docs/
│   └── TECHNICAL_DESIGN_SPEC.md
├── scenes/
│   ├── main_menu/
│   │   └── main_menu.tscn
│   ├── game/
│   │   ├── game.tscn              # Main game scene
│   │   ├── hud.tscn               # In-game UI overlay
│   │   └── arenas/                # Multiple arena maps
│   │       ├── arena_dirt.tscn
│   │       ├── arena_urban.tscn
│   │       └── ...                # Additional arenas
│   ├── player/
│   │   ├── vehicle.tscn           # Player vehicle scene
│   │   └── gunner.tscn            # Turret/gunner sub-scene
│   ├── enemies/
│   │   ├── base_enemy.tscn
│   │   └── enemy_types/           # Variant enemy scenes
│   ├── pickups/
│   │   ├── xp_gem.tscn
│   │   └── powerup.tscn
│   ├── projectiles/
│   │   └── bullet.tscn
│   └── ui/
│       ├── level_up_screen.tscn
│       ├── game_over_screen.tscn
│       └── upgrade_card.tscn
├── scripts/
│   ├── autoload/
│   │   ├── game_manager.gd        # Run state, wave timing, difficulty
│   │   ├── upgrade_manager.gd     # Upgrade pool, selection logic
│   │   ├── audio_manager.gd       # SFX/music bus control
│   │   └── meta_progression.gd    # Persistent unlocks, save/load
│   ├── player/
│   │   ├── vehicle_controller.gd  # Input → physics movement
│   │   ├── vehicle_stats.gd       # HP, speed, handling stats
│   │   └── gunner_ai.gd           # Target acquisition, firing
│   ├── enemies/
│   │   ├── enemy_base.gd          # Shared enemy behavior
│   │   ├── enemy_spawner.gd       # Wave logic, spawn patterns
│   │   └── enemy_types/           # Type-specific scripts
│   ├── pickups/
│   │   └── xp_gem.gd
│   ├── weapons/
│   │   ├── weapon_base.gd         # Base weapon class
│   │   └── weapon_types/          # Specific weapon implementations
│   ├── abilities/
│   │   ├── ability_base.gd        # Base ability class (optional slot)
│   │   └── ability_types/         # Boost, ram, shield, etc.
│   └── ui/
│       ├── hud.gd
│       └── level_up_ui.gd
├── resources/
│   ├── upgrades/                   # Upgrade definitions (.tres)
│   ├── enemies/                    # Enemy stat definitions (.tres)
│   ├── weapons/                    # Weapon stat definitions (.tres)
│   ├── vehicles/                   # Vehicle stat definitions (.tres)
│   ├── abilities/                  # Ability definitions (.tres)
│   ├── arenas/                     # Arena config (spawn points, bounds, tileset ref)
│   └── waves/                      # Wave composition data (.tres)
├── assets/
│   ├── sprites/
│   │   ├── player/
│   │   ├── enemies/
│   │   ├── projectiles/
│   │   ├── pickups/
│   │   └── environment/
│   ├── audio/
│   │   ├── sfx/
│   │   └── music/
│   ├── fonts/
│   └── shaders/
└── addons/                         # Third-party Godot plugins
```

### 4.2 Scene Tree (Runtime)

```
Game (Node2D)
├── Arena (Node2D)                  # Loaded from arenas/ — swappable per run
│   ├── TileMap                     # Ground tiles
│   └── Boundaries (StaticBody2D)   # Arena walls
├── YSortRoot (Node2D, y_sort)      # Everything that needs depth sorting
│   ├── Vehicle (CharacterBody2D)
│   │   ├── Sprite2D                # Vehicle sprite
│   │   ├── CollisionShape2D
│   │   ├── Gunner (Node2D)
│   │   │   ├── Sprite2D            # Turret sprite
│   │   │   ├── ShootTimer (Timer)
│   │   │   └── Muzzle (Marker2D)   # Bullet spawn point
│   │   ├── HitboxArea (Area2D)     # Detects enemy collision damage
│   │   ├── PickupArea (Area2D)     # Magnet radius for XP gems
│   │   └── AbilitySlot (Node)      # Optional — holds active ability if equipped
│   ├── Enemies (Node2D)            # Container for active enemies
│   └── Pickups (Node2D)            # Container for active pickups
├── Projectiles (Node2D)            # Bullets, separate from y-sort
├── HUD (CanvasLayer)
│   ├── HPBar
│   ├── XPBar
│   ├── Timer
│   └── KillCounter
└── UILayer (CanvasLayer)
    ├── LevelUpScreen
    └── GameOverScreen
```

---

## 5. Core Systems Design

### 5.1 Vehicle Controller

**Node type:** `CharacterBody2D`  
**Physics:** Godot's built-in `move_and_slide()`

The vehicle uses **arcade car physics** inspired by Super Skidmarks:

| Property | Description | Default |
|---|---|---|
| `max_speed` | Top forward speed (px/s) | 400 |
| `acceleration` | Forward acceleration | 600 |
| `brake_force` | Deceleration when braking | 800 |
| `friction` | Passive deceleration (no input) | 200 |
| `turn_speed` | Rotation speed (rad/s) | 3.0 |
| `drift_factor` | 0 = full grip, 1 = full drift | 0.15 |

**Movement model (simplified):**

```
Input:
  - Up/W or trigger: Accelerate
  - Down/S or trigger: Brake / Reverse
  - Left/Right or stick: Steer (rotates vehicle)

Each frame:
  1. Apply steering rotation (only when moving)
  2. Calculate forward vector from vehicle rotation
  3. Apply acceleration along forward vector
  4. Blend lateral velocity: lerp(lateral, 0, 1 - drift_factor)
     → drift_factor=0: instant lateral kill (grippy kart)
     → drift_factor=1: full ice physics (pure drift)
  5. Apply friction when no throttle input
  6. Clamp to max_speed
  7. move_and_slide()
```

**Controls (mapped in Input Map):**

| Action | Keyboard | Gamepad |
|---|---|---|
| Accelerate | W / Up | Right Trigger |
| Brake | S / Down | Left Trigger |
| Steer Left | A / Left | Left Stick X- |
| Steer Right | D / Right | Left Stick X+ |
| Activate Ability | Space / Shift | A / X Button |

### 5.2 Gunner AI System

The gunner is a child node of the vehicle. It operates **fully autonomously** — the player never controls it directly.

**Targeting algorithm:**

```
Every shoot_interval seconds:
  1. Query all enemies within gunner_range (Area2D circle)
  2. Sort by distance (nearest first) — or by "threat" later
  3. If target found:
     a. Rotate turret sprite toward target (smooth lerp)
     b. If angle_to_target < accuracy_threshold:
        - Spawn bullet at muzzle position
        - Bullet travels toward target position + small spread
  4. If no target: turret slowly rotates back to forward
```

| Property | Description | Default |
|---|---|---|
| `gunner_range` | Detection radius (px) | 300 |
| `shoot_interval` | Seconds between shots | 0.3 |
| `bullet_speed` | Projectile speed (px/s) | 800 |
| `bullet_damage` | Base damage per hit | 10 |
| `accuracy_threshold` | Radians of aim tolerance | 0.15 |
| `turret_rotation_speed` | How fast turret tracks (rad/s) | 5.0 |

### 5.3 Enemy System

**Base enemy behavior:** Move toward the player vehicle. Damage on contact.

| Enemy Type | Behavior | Speed | HP | Damage |
|---|---|---|---|---|
| **Shambler** | Walk straight at player | Slow | Low | Low |
| **Runner** | Fast, fragile | Fast | Very Low | Medium |
| **Tank** | Slow, absorbs damage | Very Slow | High | High |
| **Spitter** | Keeps distance, shoots projectiles | Medium | Medium | Medium |
| **Swarm** | Spawns in packs of 5-8, individually weak | Medium | Very Low | Low |

**Enemy Spawner:**

```
Wave system:
  - Time-based difficulty curve (every 30s = +1 difficulty tier, run_duration default 600s)
  - Spawn rate increases with difficulty
  - New enemy types unlocked at difficulty thresholds
  - Enemies spawn at arena edges, outside camera view
  - Max active enemies cap (performance): 500
  - Spatial optimization: enemies far from player use simplified movement
```

### 5.4 XP and Level-Up System

```
XP Gems:
  - Dropped by enemies on death
  - Float toward player when within magnet_radius
  - Gem sizes: Small (1 XP), Medium (5 XP), Large (25 XP)
  - Enemy XP value scales with enemy difficulty

Level-Up:
  - XP required per level: base * (1.2 ^ current_level)
  - On level up:
    1. Game pauses (process_mode freeze)
    2. Show 3 random upgrade cards (from available pool)
    3. Player picks one
    4. Apply upgrade, resume
```

### 5.5 Upgrade System

Upgrades are defined as **Godot Resources** (`.tres`) for easy data-driven design.

**Upgrade categories:**

| Category | Examples |
|---|---|
| **Weapon** | +damage, +fire rate, +bullet count, piercing, explosive rounds |
| **Vehicle** | +max speed, +handling, +HP, +armor, ramming damage |
| **Gunner** | +range, +accuracy, second turret, targeting priority |
| **Utility** | +XP magnet radius, +gem value, healing, temporary shield |

**Upgrade resource structure:**

```gdscript
class_name UpgradeData extends Resource

@export var id: String
@export var display_name: String
@export var description: String
@export var icon: Texture2D
@export var category: String          # "weapon", "vehicle", "gunner", "utility", "ability"
@export var max_level: int = 5
@export var stat_modifiers: Dictionary # e.g. {"bullet_damage": 5, "shoot_interval": -0.05}
@export var grants_ability: String    # If non-empty, unlocks this ability (e.g. "boost", "ram")
@export var prerequisites: Array[String]
@export var weight: float = 1.0       # Rarity weighting
```

### 5.6 Ability System

Abilities are **optional upgrades** — the core loop works without them. When a player picks an ability upgrade during a run, it fills their vehicle's `AbilitySlot`.

```gdscript
class_name AbilityData extends Resource

@export var id: String
@export var display_name: String
@export var description: String
@export var icon: Texture2D
@export var cooldown: float = 8.0      # Seconds between uses
@export var duration: float = 2.0      # Active duration (0 = instant)
@export var parameters: Dictionary     # Ability-specific tuning
```

**Planned abilities (implement post-prototype):**

| Ability | Effect | Cooldown |
|---|---|---|
| **Boost** | Burst of speed + invincibility frames | 8s |
| **Ram** | Reinforced bumper — deal heavy damage on contact for a short window | 10s |
| **Shield** | Temporary damage immunity bubble | 15s |
| **Magnet Pulse** | Pull all XP gems on screen toward vehicle | 12s |
| **Overdrive** | Gunner fires at 3x rate for a few seconds | 10s |

### 5.7 Arena / Map System

Arenas are self-contained scenes loaded into the `Game` scene at run start.

```gdscript
class_name ArenaData extends Resource

@export var id: String
@export var display_name: String
@export var scene_path: String         # Path to the arena .tscn
@export var arena_size: Vector2        # Bounds in pixels
@export var spawn_zones: Array[Rect2]  # Regions where enemies can spawn
@export var thumbnail: Texture2D       # For map select UI
@export var unlock_condition: String   # e.g. "complete_3_runs"
```

The `Game` scene loads the selected arena as a child node, reads its bounds for camera clamping and enemy spawn logic. Adding a new map = create a `.tscn` + a `.tres` config.

### 5.8 Vehicle Definitions

Vehicles are data-driven. The single scene (`vehicle.tscn`) reads from a `VehicleData` resource to set its stats and visuals.

```gdscript
class_name VehicleData extends Resource

@export var id: String
@export var display_name: String
@export var description: String
@export var sprite_frames: SpriteFrames
@export var max_speed: float = 400.0
@export var acceleration: float = 600.0
@export var brake_force: float = 800.0
@export var friction: float = 200.0
@export var turn_speed: float = 3.0
@export var drift_factor: float = 0.15
@export var max_hp: float = 100.0
@export var starting_weapon: String     # Weapon ID for the gunner
@export var starting_ability: String    # Ability ID (empty = none)
@export var unlock_condition: String
```

**Planned vehicles (v1 focuses on #1 only):**

| # | Name | Style | Traits |
|---|---|---|---|
| 1 | **Warthog Truck** | Chunky Super Skidmarks truck + rear turret | Balanced — good speed, handling, HP |
| 2 | **Dune Buggy** | Light, fast, low HP | High speed, high drift, fragile |
| 3 | **Armored Van** | Heavy, slow, tanky | High HP, low speed, ramming bonus |
| 4 | **Hot Rod** | Sleek, fast, poor handling | Highest speed, lowest turn_speed |
| 5 | **Monster Truck** | Big, bouncy, moderate stats | Can drive over small enemies (crush damage) |

### 5.9 Meta-Progression (Between Runs)

```
After each run:
  - Earn "Scrap" (meta-currency) based on run performance
  - Spend Scrap in a Garage menu:
    - Unlock new starting vehicles (different base stats)
    - Unlock new weapon types for the gunner
    - Permanent stat boosts (small, incremental)
  - Saved to local file (JSON or Godot .tres)
```

---

## 6. Technical Considerations

### 6.1 Performance (Mass Enemies)

The Vampire Survivors pattern requires handling **hundreds of enemies simultaneously**. Key optimizations:

| Technique | Purpose |
|---|---|
| **Object pooling** | Reuse enemy/bullet nodes instead of instantiate/free |
| **Simplified off-screen AI** | Enemies far from player skip pathfinding, just move toward player |
| **Area2D for grouping** | Batch collision detection |
| **MultiMeshInstance2D** | Render hundreds of identical sprites in one draw call |
| **GPU particles** | Death effects, impacts — offload to GPU |
| **Spatial hashing** | Fast nearest-enemy queries for gunner targeting |

**Target:** Sustain 500+ active enemies at 60 FPS on integrated Mac GPU.

### 6.2 Multiplayer-Aware Architecture

Multiplayer is **out of scope for v1** but the architecture should not preclude it. Key decisions:

| Area | Approach |
|---|---|
| **Input** | Route all input through an abstracted `PlayerInput` resource — not hardcoded to singleton. Each vehicle reads from its own input source. |
| **Player identity** | Vehicle, gunner, and HUD reference a `player_id` index (default `0` for single-player). |
| **Game state** | `GameManager` tracks per-player state in a dictionary keyed by `player_id`. |
| **Scene structure** | Vehicle is a standalone scene that can be instanced multiple times under `YSortRoot`. |
| **Camera** | Single camera follows player 0 for now; split-screen or dynamic zoom can be layered later. |

This costs almost nothing to implement upfront but makes local co-op (and potentially networked play) far easier to add later.

### 6.3 Camera System

```
Camera2D attached to Vehicle:
  - Smooth follow with lerp (drag factor ~0.1)
  - Look-ahead: offset camera slightly in vehicle's forward direction
  - Zoom dynamically based on vehicle speed (subtle)
  - Slight screen shake on impacts
```

### 6.4 Collision Layers

| Layer | Bit | Contents |
|---|---|---|
| Player Vehicle | 1 | Vehicle body |
| Enemies | 2 | Enemy bodies |
| Player Projectiles | 3 | Bullets from gunner |
| Enemy Projectiles | 4 | Bullets from spitter enemies |
| Pickups | 5 | XP gems, powerups |
| Arena Walls | 6 | Boundary colliders |

**Collision matrix:**

- Player Vehicle ↔ Enemies: damage to player
- Player Vehicle ↔ Pickups: collect
- Player Vehicle ↔ Arena Walls: block movement
- Player Projectiles ↔ Enemies: damage to enemy
- Enemy Projectiles ↔ Player Vehicle: damage to player
- Enemies ↔ Enemies: no collision (they stack, like Vampire Survivors)

### 6.5 Audio Architecture

```
Audio Buses:
  Master
  ├── Music     (looping background tracks)
  ├── SFX       (gunfire, explosions, pickups)
  │   ├── Gunner       (limit concurrent: 3)
  │   ├── Enemies      (limit concurrent: 5)
  │   └── UI
  └── Ambience  (engine hum, environmental)

AudioManager (autoload):
  - Manages bus volumes
  - Plays positional audio for SFX
  - Handles music crossfading between states
```

### 6.6 Save System

```
Save file: user://save_data.json

Contents:
{
  "meta_currency": 1250,
  "unlocked_vehicles": ["warthog_truck"],
  "unlocked_weapons": ["machinegun"],
  "unlocked_abilities": [],
  "unlocked_arenas": ["dirt"],
  "permanent_upgrades": {"max_hp": 2, "xp_bonus": 1},
  "stats": {
    "total_runs": 47,
    "best_time": 842,
    "total_kills": 12450
  },
  "settings": {
    "music_volume": 0.8,
    "sfx_volume": 1.0,
    "screen_shake": true
  }
}
```

---

## 7. Art Direction (Placeholder → Final)

### Phase 1: Prototyping
- Simple colored shapes (rectangles for cars, circles for enemies)
- Solid color fills with outlines
- Focus on getting gameplay feel right

### Phase 2: Placeholder Art
- Free sprite assets or AI-generated pixel art
- Consistent ¾ top-down perspective
- 16x16 or 32x32 base tile size, scaled up

### Phase 3: Final Art
- Commission or generate cohesive sprite sheets
- **Colorful, retro-arcade aesthetic** inspired by Super Skidmarks — bright environments, saturated enemy colors, fun over gritty
- Think: vivid green/brown dirt tracks, bold vehicle paint jobs, punchy neon XP gems
- Particle effects for explosions, tire tracks, dust clouds
- UI with playful, arcade-inspired styling

---

## 8. Development Phases

### Phase 1 — Core Prototype (Target: 1-2 weeks)
- [ ] Godot project setup, input mapping
- [ ] Vehicle movement with drift physics
- [ ] Basic arena (bounded rectangle)
- [ ] Gunner that rotates and shoots at enemies
- [ ] Simple enemy (moves toward player, dies when shot)
- [ ] Enemy spawner (timed waves)
- [ ] XP gems, collection, level-up trigger
- [ ] Basic HUD (HP bar, XP bar, kill count)
- [ ] Placeholder art (colored shapes)

### Phase 2 — Roguelike Loop (Target: 2-3 weeks)
- [ ] Upgrade system (data-driven, 10+ upgrades)
- [ ] Level-up UI (pick 1 of 3)
- [ ] Difficulty scaling over time
- [ ] Multiple enemy types (5 base types)
- [ ] Game over screen with stats
- [ ] Main menu
- [ ] Basic sound effects

### Phase 3 — Polish & Meta (Target: 2-3 weeks)
- [ ] Meta-progression (scrap, unlocks, garage)
- [ ] Object pooling and performance optimization
- [ ] Camera juice (screen shake, zoom, look-ahead)
- [ ] Particle effects
- [ ] Music and audio polish
- [ ] Save/load system
- [ ] Multiple vehicle options

### Phase 4 — Expansion (Ongoing)
- [ ] More enemy types, boss encounters
- [ ] Multiple arena themes/biomes
- [ ] Weapon variety (flamethrower, rockets, tesla coil)
- [ ] Special abilities / active skills
- [ ] Mobile export (touch controls)
- [ ] Controller support refinement
- [ ] Console export investigation

---

## 9. Risks & Mitigations

| Risk | Impact | Mitigation |
|---|---|---|
| Performance with 500+ enemies | Core gameplay broken | Object pooling, MultiMesh, spatial hashing from the start |
| Vehicle physics feel bad | Game isn't fun | Tune drift_factor and turn_speed iteratively; playtest early |
| Gunner feels disconnected | Player feels passive | Add visual/audio feedback; make upgrades feel impactful |
| Scope creep | Never ships | Strict phase gates; playable prototype before adding content |
| Console export complexity | Delayed platform expansion | Use W4 Games or partner for console porting later |

---

## 10. Resolved Design Decisions

| Question | Decision |
|---|---|
| **Arena style** | Bounded arena (not infinite scroll). Multiple arena layouts/maps supported from the start. |
| **Run duration** | Target **10 minutes** per run. Must be configurable via `GameManager` (e.g. `run_duration_seconds = 600`). |
| **Multiplayer** | Out of scope for v1. Architecture is multiplayer-aware (see §6.2) to ease future local co-op. |
| **Theme / art style** | Colorful, retro-arcade vibe inspired by Super Skidmarks. Fun and vibrant, not gritty. |
| **Game title** | **Slipstream Survivors** |
| **Map themes** | Dirt track, urban ruins, desert, snow, lava — 5 arenas matching the 5-vehicle roster. |
| **Vehicles** | 5 total planned. v1 focuses on a single starter vehicle: the **"Warthog Truck"** — a chunky Super Skidmarks-style truck with a rear-mounted turret. Other 4 unlocked via meta-progression later. |
| **Active abilities** | Supported but **optional** — core loop works with driving + passive gunner alone. Ability slot is part of vehicle data but can be empty. Abilities (boost, ram, shield, etc.) are unlockable upgrades, not required. Activated via single button press with a cooldown timer. |

## 11. Open Questions

_(No blocking questions remain — ready to build.)_

---

*This document will evolve as design decisions are made and prototyping reveals what's fun.*
