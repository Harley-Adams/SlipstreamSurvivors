extends Node2D

## ArenaDecorator - Builds the entire themed arena: ground patches, track paths,
## obstacles, decorations, and curb-striped walls. All drawn procedurally.

var theme: ArenaTheme = null
var arena_extent: float = 1500.0

# References set after building
var _obstacles_container: Node2D = null
var _decorations_container: Node2D = null

# Billboard texts inspired by retro racing
const BILLBOARD_TEXTS: Array = [
	"COLD COLA", "SUPER FUEL", "ROUTE 66", "TURBO OIL",
	"NITRO TIRES", "FAST FOOD", "REV COLA", "PIT STOP",
]

# Obstacle script preload
var _obstacle_script: GDScript = preload("res://scripts/game/arena_obstacle.gd")


func build(arena_theme: ArenaTheme, extent: float) -> void:
	theme = arena_theme
	arena_extent = extent

	# Clear any existing children
	for child in get_children():
		child.queue_free()

	# Build layers back to front (z_index)
	_build_ground_patches()
	_build_track_paths()
	_build_decorations()
	_build_obstacles()
	_build_wall_curbs()


## --- GROUND PATCHES ---
## Scattered darker sand patches for visual variety
func _build_ground_patches() -> void:
	var patches_node: Node2D = Node2D.new()
	patches_node.name = "GroundPatches"
	patches_node.z_index = -10
	add_child(patches_node)

	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 42 # Deterministic

	for i in range(30):
		var patch: Node2D = Node2D.new()
		var px: float = rng.randf_range(-arena_extent + 100, arena_extent - 100)
		var py: float = rng.randf_range(-arena_extent + 100, arena_extent - 100)
		patch.position = Vector2(px, py)
		patch.set_meta("patch_size", rng.randf_range(80.0, 250.0))
		patch.set_meta("patch_color", theme.ground_color_alt)
		patch.set_meta("patch_seed", rng.randi())
		patch.set_script(_PatchDrawer)
		patches_node.add_child(patch)


## --- TRACK PATHS ---
## Dark road strips across the arena
func _build_track_paths() -> void:
	var tracks_node: Node2D = Node2D.new()
	tracks_node.name = "TrackPaths"
	tracks_node.z_index = -9
	tracks_node.set_meta("paths", theme.track_paths)
	tracks_node.set_meta("track_color", theme.track_color)
	tracks_node.set_script(_TrackDrawer)
	add_child(tracks_node)


## --- DECORATIONS ---
## Visual-only objects: cones, pebbles, billboards, spectators, oil stains
func _build_decorations() -> void:
	_decorations_container = Node2D.new()
	_decorations_container.name = "Decorations"
	_decorations_container.z_index = -5
	add_child(_decorations_container)

	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 123

	for deco_cfg in theme.decorations:
		var deco_type: String = deco_cfg["type"] as String
		var count: int = deco_cfg["count"] as int
		var size_min: float = deco_cfg["size_min"] as float
		var size_max: float = deco_cfg["size_max"] as float
		var color: Color = deco_cfg["color"] as Color

		for i in range(count):
			var pos: Vector2 = _random_arena_pos(rng, deco_type)
			var size: float = rng.randf_range(size_min, size_max)
			var deco: Node2D = Node2D.new()
			deco.position = pos
			deco.set_meta("deco_type", deco_type)
			deco.set_meta("deco_size", size)
			deco.set_meta("deco_color", color)
			deco.set_meta("deco_seed", rng.randi())
			if deco_type == "billboard":
				deco.set_meta("billboard_text", BILLBOARD_TEXTS[i % BILLBOARD_TEXTS.size()])
			deco.set_script(_DecorationDrawer)
			_decorations_container.add_child(deco)


## --- OBSTACLES ---
## Physics objects that block the player
func _build_obstacles() -> void:
	_obstacles_container = Node2D.new()
	_obstacles_container.name = "Obstacles"
	_obstacles_container.z_index = -2
	add_child(_obstacles_container)

	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 456

	for obs_cfg in theme.obstacles:
		var obs_type: String = obs_cfg["type"] as String
		var count: int = obs_cfg["count"] as int
		var size_min: float = obs_cfg["size_min"] as float
		var size_max: float = obs_cfg["size_max"] as float
		var color: Color = obs_cfg["color"] as Color

		for i in range(count):
			var pos: Vector2 = _random_arena_pos(rng, obs_type)
			# Keep obstacles away from center (player spawn)
			if pos.length() < 200.0:
				pos = pos.normalized() * rng.randf_range(200.0, 400.0)

			var size: float = rng.randf_range(size_min, size_max)
			var obstacle: StaticBody2D = StaticBody2D.new()
			obstacle.set_script(_obstacle_script)
			_obstacles_container.add_child(obstacle)
			obstacle.setup(obs_type, size, color, pos)

			# Random rotation for barriers
			if obs_type == "barrier" or obs_type == "tire_barrier":
				obstacle.rotation = rng.randf_range(0, TAU)


## --- WALL CURBS ---
## Blue/white striped curb pattern around arena edges
func _build_wall_curbs() -> void:
	var curbs_node: Node2D = Node2D.new()
	curbs_node.name = "WallCurbs"
	curbs_node.z_index = -1
	curbs_node.set_meta("extent", arena_extent)
	curbs_node.set_meta("wall_color_a", theme.wall_color_a)
	curbs_node.set_meta("wall_color_b", theme.wall_color_b)
	curbs_node.set_meta("stripe_width", theme.wall_stripe_width)
	curbs_node.set_script(_CurbDrawer)
	add_child(curbs_node)


## --- POSITION HELPERS ---
func _random_arena_pos(rng: RandomNumberGenerator, type: String) -> Vector2:
	var margin: float = 100.0

	# Spectators and billboards go near edges
	if type == "spectators":
		margin = 50.0
		var side: int = rng.randi_range(0, 3)
		match side:
			0: return Vector2(rng.randf_range(-arena_extent + margin, arena_extent - margin), -arena_extent + rng.randf_range(30, 120))
			1: return Vector2(rng.randf_range(-arena_extent + margin, arena_extent - margin), arena_extent - rng.randf_range(30, 120))
			2: return Vector2(-arena_extent + rng.randf_range(30, 120), rng.randf_range(-arena_extent + margin, arena_extent - margin))
			_: return Vector2(arena_extent - rng.randf_range(30, 120), rng.randf_range(-arena_extent + margin, arena_extent - margin))

	if type == "billboard":
		margin = 80.0
		var side: int = rng.randi_range(0, 3)
		match side:
			0: return Vector2(rng.randf_range(-arena_extent + margin, arena_extent - margin), -arena_extent + rng.randf_range(60, 200))
			1: return Vector2(rng.randf_range(-arena_extent + margin, arena_extent - margin), arena_extent - rng.randf_range(60, 200))
			2: return Vector2(-arena_extent + rng.randf_range(60, 200), rng.randf_range(-arena_extent + margin, arena_extent - margin))
			_: return Vector2(arena_extent - rng.randf_range(60, 200), rng.randf_range(-arena_extent + margin, arena_extent - margin))

	# Regular items spread across the arena
	return Vector2(
		rng.randf_range(-arena_extent + margin, arena_extent - margin),
		rng.randf_range(-arena_extent + margin, arena_extent - margin)
	)


# ========================================================================
# Inner drawing scripts stored as class constants (GDScript inner classes
# can't be used as set_script targets, so we use separate draw approaches)
# ========================================================================

# We use MetaData + _draw() pattern for lightweight visual nodes.
# Each "type" of draw node below is a preloaded script.
static var _PatchDrawer: GDScript = preload("res://scripts/game/draw_patch.gd")
static var _TrackDrawer: GDScript = preload("res://scripts/game/draw_tracks.gd")
static var _DecorationDrawer: GDScript = preload("res://scripts/game/draw_decoration.gd")
static var _CurbDrawer: GDScript = preload("res://scripts/game/draw_curbs.gd")
