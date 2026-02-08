# Godot 4.6 Learnings & Gotchas

> Lessons learned building **Slipstream Survivors** in Godot 4.6.  
> Updated: 2026-02-07

---

## Table of Contents

1. [Godot 4.6 Strict Type Inference](#1-godot-46-strict-type-inference)
2. [Built-in Method Name Collisions](#2-built-in-method-name-collisions)
3. [Z-Index Layering Pitfalls](#3-z-index-layering-pitfalls)
4. [Physics Layers: Bits vs. Numbers](#4-physics-layers-bits-vs-numbers)
5. [Collision Design for Survival Games](#5-collision-design-for-survival-games)
6. [2D Rotation & Angle Conventions](#6-2d-rotation--angle-conventions)
7. [Procedural Drawing with `_draw()`](#7-procedural-drawing-with-_draw)
8. [Lightweight Nodes with `set_script()` + Metadata](#8-lightweight-nodes-with-set_script--metadata)
9. [Autoload Singletons](#9-autoload-singletons)
10. [Groups for Loose Coupling](#10-groups-for-loose-coupling)
11. [Signal-Driven Architecture](#11-signal-driven-architecture)
12. [CharacterBody2D & move_and_slide()](#12-characterbody2d--move_and_slide)
13. [Headless Build Validation](#13-headless-build-validation)
14. [Procedural Audio (No Asset Files)](#14-procedural-audio-no-asset-files)
15. [Scene Tree Design Tips](#15-scene-tree-design-tips)
16. [VS Code + Godot Development Setup](#16-vs-code--godot-development-setup)
17. [Performance Considerations](#17-performance-considerations)
18. [Faking 2.5D / Isometric View in 2D](#18-faking-25d--isometric-view-in-2d)
19. [Entity Shadows for Depth](#19-entity-shadows-for-depth)

---

## 1. Godot 4.6 Strict Type Inference

Godot 4.6 tightened up type inference. The `:=` shorthand no longer infers types from complex expressions, and many cases that worked in 4.3-4.5 now fail.

**Rule of thumb:** Always use explicit type annotations.

```gdscript
# ✅ Works in 4.6
var speed: float = 400.0
var enemies: Array[Dictionary] = []
var player: Node2D = get_tree().get_first_node_in_group("player")
var cfg: Dictionary = {}
var count: int = int(ceil(difficulty / 2.0))

# ❌ Fails in 4.6
var speed := 400.0              # Might fail depending on context
var player := get_tree().get_first_node_in_group("player")  # Can't infer
var count := ceil(difficulty)   # Returns float, type ambiguous
```

**Cast when needed:**
```gdscript
var scene: PackedScene = _enemy_scenes.get(type_name) as PackedScene
var enemy: CharacterBody2D = scene.instantiate() as CharacterBody2D
var damage: float = body.get_contact_damage()  # Explicit, not inferred
```

**Typed arrays are stricter too:**
```gdscript
var available: Array[Dictionary] = []   # Must specify element type
var points: PackedVector2Array = PackedVector2Array()  # Use packed types
```

---

## 2. Built-in Method Name Collisions

Godot 4.6 added new built-in methods to base classes. If your script defines a method with the same name, you'll get a **parse error** about signature mismatch with the parent class.

**Example we hit:** `draw_ellipse()` was added to `CanvasItem` in 4.6:
```
Parse Error: The function signature doesn't match the parent.
Parent signature is "draw_ellipse(Vector2, float, float, Color, bool, float, bool) -> void"
```

**Fix:** Rename your method to avoid the collision:
```gdscript
# ❌ Conflicts with CanvasItem.draw_ellipse() in 4.6
func draw_ellipse(center: Vector2, radii: Vector2, color: Color) -> void:

# ✅ Renamed to avoid conflict
func _draw_oval(center: Vector2, radii: Vector2, color: Color) -> void:
```

**Prevention:** Prefix custom draw helpers with `_` (private convention) to reduce collision risk. Check the [CanvasItem docs](https://docs.godotengine.org/en/stable/classes/class_canvasitem.html) for new built-in draw methods when upgrading Godot versions.

---

## 3. Z-Index Layering Pitfalls

`z_index` on Node2D controls draw order. **Higher z_index draws on top.** Default is 0.

**The trap we fell into:** We created procedural arena elements (tracks, obstacles, decorations) as children of `ArenaDecorator` with negative z_index values (-10 to -1), expecting them to draw behind gameplay entities. But the `Background` ColorRect was at default z_index 0 — so it drew **on top** of everything with negative z_index, hiding all our arena art.

**Fix:** Make sure the background has the lowest z_index:
```
Background     z_index = -100   (furthest back)
ArenaGrid      z_index = -50    (subtle grid)
GroundPatches  z_index = -10    (sand patches)
TrackPaths     z_index = -9     (roads)
Decorations    z_index = -5     (visual clutter)
Obstacles      z_index = -2     (physics objects)
WallCurbs      z_index = -1     (border)
Game entities  z_index = 0      (vehicle, enemies, projectiles)
UI             CanvasLayer      (always on top)
```

**Key rules:**
- `z_index` is relative to the parent by default
- Set `z_as_relative = false` if you want absolute z ordering
- `CanvasLayer` nodes (used for UI) always render above all Node2D content regardless of z_index
- Children inherit parent z_index as a base — a child at z_index 0 under a parent at z_index -10 renders at effective -10

---

## 4. Physics Layers: Bits vs. Numbers

Godot's collision system uses **bitmasks**. The layer/mask properties in the inspector show layer *numbers* (1-32), but in code you set **bit values**.

| Layer Number | Bit Value | How to set in code |
|---|---|---|
| 1 | 1 | `collision_layer = 1` |
| 2 | 2 | `collision_layer = 2` |
| 3 | 4 | `collision_layer = 4` |
| 4 | 8 | `collision_layer = 8` |
| 5 | 16 | `collision_layer = 16` |
| 6 | 32 | `collision_layer = 32` |

**Formula:** Bit value = `2 ^ (layer_number - 1)` or `1 << (layer_number - 1)`

**Combining layers in a mask:**
```gdscript
# Vehicle detects enemies (2) + enemy projectiles (4) + arena walls (32)
collision_mask = 2 + 4 + 32  # = 38
# Or with bit shifts:
collision_mask = (1 << 1) | (1 << 2) | (1 << 5)  # layers 2, 3, 6
```

**Tip:** Name your physics layers in Project Settings → General → Layer Names → 2D Physics. Then you can read them in the inspector instead of guessing bit values.

---

## 5. Collision Design for Survival Games

In a Vampire Survivors-style game, careful collision design prevents gameplay problems:

**Enemies don't collide with each other:** Set enemy `collision_mask` to NOT include the enemy layer. This lets them stack and swarm naturally. If enemies blocked each other, you'd get traffic jams.

**Enemies don't collide with obstacles:** Only the player has obstacle collision in their mask. This prevents enemies from getting permanently stuck behind rocks. The player must navigate around obstacles, creating tactical driving decisions.

**Separate "hitbox" from "body":** The vehicle has:
- `CharacterBody2D` collision (for wall/obstacle physics)
- `HitboxArea` (Area2D) for detecting enemy contact damage
- `PickupArea` (Area2D) for detecting XP gems

This lets you tune each radius independently — the physical body is smaller than the damage hitbox, which is smaller than the pickup magnet.

```
Vehicle (CharacterBody2D)  layer=1, mask=38(enemies+projectiles+walls)
├── HitboxArea (Area2D)    layer=0, mask=2(enemies)
└── PickupArea (Area2D)    layer=0, mask=16(pickups)
```

---

## 6. 2D Rotation & Angle Conventions

Godot 2D has specific conventions that trip people up:

**Default facing direction is RIGHT (+X, angle 0).** But vehicles/characters typically face UP (-Y). This means sprites drawn pointing up need a **+PI/2 rotation offset** when calculating aim angles.

```gdscript
# Turret sprite faces UP (-Y) in its local space
# To rotate toward a target:
var target_angle: float = (target_pos - global_position).angle() + PI / 2.0
turret_sprite.global_rotation = lerp_angle(turret_sprite.global_rotation, target_angle, speed * delta)
```

**Common bug we fixed:** Using `-PI/2` instead of `+PI/2` made the turret aim in the opposite direction. The sign matters!

**Angle check gotcha:** When checking if the turret is aimed close enough to fire, you must use the same offset:
```gdscript
# Check if turret is pointing close enough to target
var desired_angle: float = direction_to_target.angle() + PI / 2.0
var angle_diff: float = abs(angle_difference(turret_sprite.global_rotation, desired_angle))
if angle_diff < accuracy_threshold:
    fire()
```

**Double-rotation bug:** Don't add parent rotation on top of `global_rotation`. If you read a child's `global_rotation`, it already includes all parent rotations:
```gdscript
# ❌ Double-rotated
var fire_dir: Vector2 = Vector2.UP.rotated(turret_sprite.global_rotation + get_parent().global_rotation)

# ✅ Correct — global_rotation already includes parent
var fire_dir: Vector2 = Vector2.UP.rotated(turret_sprite.global_rotation)
```

---

## 7. Procedural Drawing with `_draw()`

Every `CanvasItem` (Node2D, Control) has a `_draw()` method for custom rendering. This is powerful for prototyping without sprite assets.

**Key draw methods:**
```gdscript
func _draw() -> void:
    draw_rect(Rect2(-10, -10, 20, 20), Color.RED)              # Filled rect
    draw_rect(Rect2(-10, -10, 20, 20), Color.RED, false, 2.0)  # Outline rect
    draw_circle(Vector2.ZERO, 15.0, Color.BLUE)                 # Filled circle
    draw_line(Vector2(0, 0), Vector2(100, 0), Color.WHITE, 2.0) # Line
    draw_colored_polygon(points, Color.GREEN)                    # Filled polygon
    draw_polyline(points, Color.YELLOW, 2.0)                     # Polyline
    draw_arc(center, radius, start_angle, end_angle, segments, color, width)
```

**Important rules:**
- `_draw()` is called automatically once, and again whenever you call `queue_redraw()`
- Draw coordinates are in **local space** — (0,0) is the node's position
- Draw calls execute in order — later calls draw on top of earlier ones
- You **cannot draw text** without a Font resource — we used a pixel bitmap font as tiny rectangles instead
- `_draw()` is efficient — Godot batches draw calls within a single node

**When to use `_draw()` vs sprites:**
- Prototyping / placeholder art → `_draw()` (no assets needed)
- Procedural shapes (irregular rocks, track lines) → `_draw()`
- Final production art → Sprite2D with textures
- Many identical objects → MultiMeshInstance2D

---

## 8. Lightweight Nodes with `set_script()` + Metadata

For spawning many small visual objects at runtime (decorations, particles, effects), avoid heavy scene instantiation. Instead:

```gdscript
# Create a bare Node2D, attach a script, pass data via metadata
var effect: Node2D = Node2D.new()
effect.set_script(preload("res://scripts/effects/death_effect.gd"))
effect.set_meta("color", Color.RED)
effect.set_meta("size", 1.5)
effect.global_position = pos
container.add_child(effect)
```

The script reads data in `_draw()` or `_ready()`:
```gdscript
func _draw() -> void:
    var color: Color = get_meta("color", Color.WHITE) as Color
    var size: float = get_meta("size", 1.0) as float
    draw_circle(Vector2.ZERO, size * 10, color)
```

**Why this pattern:**
- No `.tscn` file needed for simple visual nodes
- No preload of PackedScene
- Faster than `instantiate()` for throwaway objects
- Metadata is flexible — no need for exported vars for one-off data

**Caveat:** `set_script()` must be called before `add_child()` if the script has a `_ready()` function that needs to run. For `_draw()` only scripts, order doesn't matter since `_draw()` runs on the next frame.

---

## 9. Autoload Singletons

Autoloads are scripts or scenes automatically loaded as children of the root node, accessible from any script by name.

**Registering:** Project Settings → Autoload → Add script/scene with a name.

```
# project.godot
[autoload]
GameManager="*res://scripts/autoload/game_manager.gd"
UpgradeManager="*res://scripts/autoload/upgrade_manager.gd"
SFXManager="*res://scripts/autoload/sfx_manager.gd"
VFXManager="*res://scripts/autoload/vfx_manager.gd"
```

**Accessing:** Just use the name directly — no `get_node()` needed:
```gdscript
GameManager.start_run()
UpgradeManager.get_stat_bonus("bullet_damage")
VFXManager.screen_shake(0.3)
```

**Gotcha with `--check-only`:** When running `godot --check-only -s script.gd` for validation, autoloads aren't loaded. You'll get `Identifier not found: GameManager` errors. This is expected — full validation requires `--import` instead.

**Best practices:**
- Keep autoloads focused — one responsibility each
- Avoid putting game logic in autoloads that should be in scene scripts
- Use signals on autoloads for decoupled communication
- Autoloads persist across scene changes — reset state explicitly (e.g., `reset_for_run()`)

---

## 10. Groups for Loose Coupling

Groups let nodes find each other without hard-coded paths. Any node can be in any number of groups.

**Adding to groups:**
```gdscript
# In code:
add_to_group("enemies")
add_to_group("screen_shake")

# In .tscn:
[node name="Enemies" type="Node2D" parent="YSortRoot" groups=["enemies_container"]]
```

**Finding grouped nodes:**
```gdscript
# Find first node in group (returns null if none)
var player: Node = get_tree().get_first_node_in_group("player_vehicle")

# Find all nodes in group
var cameras: Array[Node] = get_tree().get_nodes_in_group("screen_shake")

# Call method on all nodes in group
get_tree().call_group("screen_shake", "shake", 0.5)
```

**Our usage pattern:**
| Group | Purpose | Used By |
|---|---|---|
| `"player_vehicle"` | Find player for enemy targeting | enemy_base.gd, enemy_spawner.gd |
| `"enemies_container"` | Container to add spawned enemies | enemy_spawner.gd |
| `"pickups_container"` | Container for XP gems | enemy_base.gd (on death) |
| `"projectiles_container"` | Container for bullets + VFX | gunner_ai.gd, vfx_manager.gd |
| `"screen_shake"` | Cameras that respond to shake | vfx_manager.gd |
| `"enemies"` | All active enemies for counting | (future use) |

---

## 11. Signal-Driven Architecture

Signals decouple systems so they don't need direct references to each other.

**Defining signals:**
```gdscript
signal enemy_killed(enemy_position: Vector2, xp_value: int)
signal level_up(new_level: int)
signal player_died
```

**Emitting:**
```gdscript
enemy_killed.emit(global_position, xp_value)
```

**Connecting:**
```gdscript
# In code (e.g., SFXManager._ready()):
GameManager.enemy_killed.connect(_on_enemy_killed)
GameManager.xp_collected.connect(_on_xp_collected)

# Handler:
func _on_enemy_killed(_pos: Vector2, _xp: int) -> void:
    play("enemy_death")
```

**Our signal flow:**
```
GameManager.enemy_killed  →  SFXManager plays death sound
                          →  (future: VFX, stats tracking)

GameManager.xp_collected  →  SFXManager plays pickup chirp

GameManager.level_up      →  SFXManager plays level-up fanfare
                          →  LevelUpUI shows upgrade cards

GameManager.player_died   →  GameOverScreen appears
```

**Tip:** Signals are great for cross-system events. For same-system calls (e.g., vehicle calling gunner), direct method calls are simpler and more readable.

---

## 12. CharacterBody2D & move_and_slide()

`CharacterBody2D` is Godot's go-to for entities that move and collide — players, enemies, anything physics-driven.

**Basic pattern:**
```gdscript
extends CharacterBody2D

func _physics_process(delta: float) -> void:
    # Set velocity
    velocity = direction * speed
    # Move and handle collisions
    move_and_slide()
```

**Key behaviors:**
- `move_and_slide()` moves the body along `velocity`, sliding along surfaces it contacts
- It handles wall collisions automatically — no need to manually check/respond
- `velocity` is modified after the call to reflect any sliding
- Use `collision_layer` and `collision_mask` to control what it interacts with

**Drift physics trick (Super Skidmarks style):**
```gdscript
# Blend between desired direction and current velocity for drift
var desired_velocity: Vector2 = forward * current_speed
velocity = velocity.lerp(desired_velocity, 1.0 - drift_factor)
# drift_factor=0 → instant snap (grippy)
# drift_factor=0.15 → slight drift
# drift_factor=1 → pure ice
move_and_slide()
```

**Knockback pattern:**
```gdscript
# On hit: add knockback to velocity
var knockback_dir: Vector2 = (global_position - enemy.global_position).normalized()
velocity += knockback_dir * 150.0
# move_and_slide() on next frame will apply it
```

---

## 13. Headless Build Validation

Run Godot in headless mode to validate scripts compile without opening the editor:

```bash
# Full project import (validates all scripts + resources)
godot --headless --import

# Check for errors in output
godot --headless --import 2>&1 | grep -i "error\|warning\|fail" || echo "BUILD CLEAN"

# Check a single script (limited — autoloads not available)
godot --headless --check-only -s scripts/game/arena_obstacle.gd
```

**`--import` vs `--check-only`:**
- `--import` loads the full project including autoloads → catches most errors
- `--check-only -s` checks one script in isolation → autoload references fail, but custom script errors show
- Use `--import` as the primary validation, `--check-only` for quick single-file checks

**Errors to watch for:**
- `Parse Error: ...` — syntax or type errors in GDScript
- `SCRIPT ERROR: ...` — runtime-level issues (method collisions, missing methods)
- `Failed to load script` — compilation failed, check the line above for cause

---

## 14. Procedural Audio (No Asset Files)

You can generate sound effects entirely in GDScript using `AudioStreamWAV`:

```gdscript
func _make_tone(duration: float, freq: float, volume: float) -> AudioStreamWAV:
    var sample_rate: int = 22050
    var num_samples: int = int(duration * sample_rate)
    var data: PackedByteArray = PackedByteArray()

    for i in range(num_samples):
        var t: float = float(i) / float(sample_rate)
        var sample: float = sin(t * freq * TAU) * volume
        # Decay envelope
        var envelope: float = 1.0 - (t / duration)
        sample *= envelope
        # Convert to 8-bit unsigned
        data.append(int((sample + 1.0) * 0.5 * 255.0))

    var wav: AudioStreamWAV = AudioStreamWAV.new()
    wav.format = AudioStreamWAV.FORMAT_8_BITS
    wav.mix_rate = sample_rate
    wav.data = data
    return wav
```

**Playing it:**
```gdscript
var player: AudioStreamPlayer = AudioStreamPlayer.new()
player.stream = _make_tone(0.1, 600.0, 0.8)
add_child(player)
player.play()
```

**Why procedural audio:**
- Zero asset files to manage
- Instant iteration — tweak frequency/duration in code
- Tiny memory footprint
- Great for prototyping (replace with real sounds later)

---

## 15. Scene Tree Design Tips

**Y-Sort for depth:** Enable `y_sort_enabled` on a parent Node2D to auto-sort children by Y position. Entities lower on screen draw on top, creating a natural top-down depth effect:
```
[node name="YSortRoot" type="Node2D" parent="."]
y_sort_enabled = true
```

**Separate containers by purpose:** Don't throw everything under one node. Having dedicated containers makes it easy to count, clear, or iterate:
```
YSortRoot/Enemies     ← enemies go here
YSortRoot/Pickups     ← XP gems go here
Projectiles           ← bullets outside y-sort (they don't need depth sorting)
```

**CanvasLayer for UI:** UI elements on a `CanvasLayer` render in screen space, unaffected by camera position/zoom/rotation. Always use this for HUD, menus, overlays.

**Scene composition over inheritance:** Godot strongly favors composition. The Vehicle is a single `CharacterBody2D` with child nodes for gunner, hitbox, pickup magnet, camera, and tire tracks — each with their own focused script.

---

## 16. VS Code + Godot Development Setup

**Extension:** Install `geequlim.godot-tools` (Godot Tools) for GDScript syntax highlighting, completions, and F5 debugging.

**Settings (`.vscode/settings.json`):**
```json
{
    "godotTools.editorPath.godot4": "/opt/homebrew/bin/godot"
}
```

**Launch config (`.vscode/launch.json`):**
```json
{
    "version": "0.2.0",
    "configurations": [
        {
            "name": "Play in Editor",
            "type": "godot",
            "request": "launch",
            "project": "${workspaceFolder}",
            "port": 6007,
            "debugServer": 6007
        }
    ]
}
```

**F5 workflow:** Press F5 in VS Code → game launches → breakpoints and variable inspection work in the editor.

**Headless validation from terminal:** Use `godot --headless --import` after batch edits to catch errors without opening the GUI editor.

---

## 17. Performance Considerations

Things to keep in mind as the game scales:

**Hundreds of enemies:** Vampire Survivors-style games can have 500+ active enemies. Key strategies:
- Enemies far from the camera don't need complex AI — just move toward player
- `CharacterBody2D.move_and_slide()` is reasonably fast but becomes the bottleneck at high counts
- Consider switching off-screen enemies to `KinematicBody2D` with simpler movement
- Object pooling (reuse nodes instead of instantiate/queue_free) helps if GC becomes noticeable

**Procedural `_draw()` performance:**
- `_draw()` is called once and cached until `queue_redraw()` — **don't call queue_redraw() every frame** unless the shape actually changes
- Static arena decorations draw once and never redraw — very efficient
- For animated particles, `_process()` + `queue_redraw()` every frame works for small counts but use `GPUParticles2D` for hundreds

**Node count:** Each Node in Godot has overhead. For mass-spawning (hundreds of bullets, particles), consider:
- `MultiMeshInstance2D` — one draw call for thousands of identical sprites
- Manual pooling via arrays instead of scene tree nodes
- `GPUParticles2D` for fire-and-forget visual effects

**Current state:** Performance is fine with our current entity counts. These optimizations are documented for when we need them.

---

## 18. Faking 2.5D / Isometric View in 2D

Super Skidmarks and classic racing games use a tilted camera view that makes the ground appear to recede into the distance. In Godot's 2D renderer, you can fake this with a **Y-axis compression** on a world container node.

**The approach:**
1. Wrap all game-world nodes in a `WorldContainer` (Node2D)
2. Apply `scale = Vector2(1.0, 0.6)` to compress the Y-axis
3. Keep UI scenes (CanvasLayers) **outside** the container — they render in screen space, unaffected
4. Camera2D stays **inside** as a child of the vehicle — it operates in the compressed space naturally

```
Game (root, no transform)
├── WorldContainer (Node2D, scale Y=0.6)  ← ALL game content here
│   ├── Background
│   ├── ArenaGrid
│   ├── ArenaDecorator
│   ├── Arena/Walls
│   ├── YSortRoot (Vehicle, Enemies, Pickups)
│   ├── Projectiles
│   └── EnemySpawner
├── HUD (CanvasLayer)           ← OUTSIDE, not affected
├── LevelUpUI (CanvasLayer)
└── GameOverScreen (CanvasLayer)
```

**Why this works:**
- The `WorldContainer.transform` is applied to all children's `global_transform`
- Camera2D, being inside the container, tracks the vehicle in compressed space
- The viewport renders all children with the Y-compression because it's baked into their transforms
- Physics still works in local coordinates — all collision positions, velocities, etc. are unchanged
- Y-sorting still works correctly because sorting uses local Y positions

**The script:**
```gdscript
extends Node2D

@export_range(0.4, 1.0, 0.05) var y_compression: float = 0.6

func _ready() -> void:
    transform = Transform2D.IDENTITY.scaled(Vector2(1.0, y_compression))
```

**Background gotcha:** With Y-compression, the camera effectively sees more of the world vertically (720px viewport / 0.6 = 1200 world units visible). Make sure the Background ColorRect is tall enough:
```
# Old: ±1540 → 3080 total (fine for uncompressed)
# New: ±2400 → 4800 total (covers the expanded vertical view)
offset_top = -2400.0
offset_bottom = 2400.0
```

**Tuning the compression:**
- `0.5` — very steep angle, dramatic 3D feel, objects look quite flat
- `0.6` — sweet spot for racing games, ground clearly tilted
- `0.7` — subtle tilt, close to top-down but with depth
- `1.0` — flat top-down (no effect)

**Optional tilt:** Add a slight rotation (1-3°) for a "looking from behind the car" feel. But this can be disorienting with steering, so test carefully.

---

## 19. Entity Shadows for Depth

Drop shadows sell the 2.5D illusion by showing that objects are "above" the ground plane. A simple dark ellipse drawn below each entity works great.

**Key design points:**
- Shadow node is a child of the entity, with `show_behind_parent = true` and `z_index = -1`
- Shadow must **counter-rotate** against its parent so the oval stays flat on the ground as the entity rotates
- Shadow offset slightly down-right suggests a sun direction
- Shadow size scales proportionally to the entity (bigger entity → bigger shadow)

```gdscript
extends Node2D

@export var shadow_width: float = 30.0
@export var shadow_height: float = 12.0
@export var shadow_color: Color = Color(0, 0, 0, 0.22)
@export var shadow_offset: Vector2 = Vector2(2, 6)

func _ready() -> void:
    z_index = -1
    show_behind_parent = true

func _draw() -> void:
    # Counter-rotate to keep shadow flat
    var parent_rot: float = (get_parent() as Node2D).rotation
    var points: PackedVector2Array = PackedVector2Array()
    for i in range(17):
        var angle: float = (float(i) / 16.0) * TAU
        var p: Vector2 = Vector2(cos(angle) * shadow_width * 0.5,
                                 sin(angle) * shadow_height * 0.5)
        points.append(p.rotated(-parent_rot) + shadow_offset)
    draw_colored_polygon(points, shadow_color)

func _process(_delta: float) -> void:
    queue_redraw()  # Parent rotates, shadow must follow
```

**Performance note:** The shadow calls `queue_redraw()` every frame because the parent rotates. For hundreds of enemies, this is still fast because `_draw()` with a single polygon is very cheap. If it becomes a bottleneck, switch to a shared MultiMeshInstance2D for all shadows.

**Shadow sizes we used:**
| Entity | Width | Height | Why |
|---|---|---|---|
| Vehicle | 38 | 16 | Largest — car body footprint |
| Tank enemy | 44 | 16 | Big heavy enemy |
| Spitter | 30 | 12 | Medium ranged enemy |
| Shambler | 28 | 10 | Standard melee |
| Runner | 20 | 8 | Small fast enemy |
| Swarm | 16 | 6 | Tiny zerg unit |

---

*Add new learnings to this file as the project evolves.*
