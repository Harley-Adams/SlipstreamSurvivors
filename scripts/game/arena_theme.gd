class_name ArenaTheme
extends RefCounted

## ArenaTheme - Contains all visual/layout data for a single arena theme.
## Each arena is defined as static data returned by a class function.

# --- Ground & Grid ---
var ground_color: Color = Color(0.76, 0.65, 0.45, 1) # Sandy tan
var ground_color_alt: Color = Color(0.70, 0.58, 0.38, 1) # Darker sand patches
var track_color: Color = Color(0.28, 0.26, 0.24, 1) # Dark asphalt
var grid_color: Color = Color(0.68, 0.57, 0.38, 0.25) # Subtle sand grid

# --- Walls ---
var wall_color_a: Color = Color(0.2, 0.45, 0.85, 1) # Blue curb stripe
var wall_color_b: Color = Color(0.95, 0.95, 0.95, 1) # White curb stripe
var wall_stripe_width: float = 30.0

# --- Obstacles (physics objects) ---
# Each entry: { "type": String, "count": int, "size_min": float, "size_max": float, "color": Color }
var obstacles: Array[Dictionary] = []

# --- Decorations (visual only) ---
# Each entry: { "type": String, "count": int, "size_min": float, "size_max": float, "color": Color }
var decorations: Array[Dictionary] = []

# --- Track paths (dark strips on arena floor) ---
# Each entry: { "start": Vector2, "end": Vector2, "width": float }
var track_paths: Array[Dictionary] = []

# --- Arena name ---
var arena_name: String = "Desert Rally"


static func desert() -> ArenaTheme:
	var t: ArenaTheme = ArenaTheme.new()
	t.arena_name = "Desert Rally"

	# Ground colors
	t.ground_color = Color(0.82, 0.72, 0.50, 1) # Warm sand
	t.ground_color_alt = Color(0.74, 0.62, 0.40, 1) # Darker sand
	t.track_color = Color(0.30, 0.28, 0.25, 1) # Dark asphalt
	t.grid_color = Color(0.72, 0.62, 0.42, 0.2)

	# Blue/white curb walls
	t.wall_color_a = Color(0.15, 0.40, 0.85, 1)
	t.wall_color_b = Color(0.92, 0.92, 0.92, 1)
	t.wall_stripe_width = 30.0

	# Track paths - cross-shaped roads through the arena
	t.track_paths = [
		# Horizontal main road
		{"start": Vector2(-1500, 0), "end": Vector2(1500, 0), "width": 120.0},
		# Vertical main road
		{"start": Vector2(0, -1500), "end": Vector2(0, 1500), "width": 120.0},
		# Diagonal road NW-SE
		{"start": Vector2(-1400, -1400), "end": Vector2(1400, 1400), "width": 80.0},
		# Curved ring road - approximated with segments
		{"start": Vector2(-800, -600), "end": Vector2(-200, -800), "width": 70.0},
		{"start": Vector2(-200, -800), "end": Vector2(600, -700), "width": 70.0},
		{"start": Vector2(600, -700), "end": Vector2(800, -200), "width": 70.0},
		{"start": Vector2(800, -200), "end": Vector2(700, 500), "width": 70.0},
		{"start": Vector2(700, 500), "end": Vector2(200, 800), "width": 70.0},
		{"start": Vector2(200, 800), "end": Vector2(-500, 700), "width": 70.0},
		{"start": Vector2(-500, 700), "end": Vector2(-800, 200), "width": 70.0},
		{"start": Vector2(-800, 200), "end": Vector2(-800, -600), "width": 70.0},
	]

	# Obstacles that block the player
	t.obstacles = [
		# Cacti - tall with arms
		{"type": "cactus", "count": 25, "size_min": 18.0, "size_max": 35.0,
		 "color": Color(0.25, 0.55, 0.18, 1)},
		# Rock clusters
		{"type": "rock", "count": 18, "size_min": 20.0, "size_max": 45.0,
		 "color": Color(0.55, 0.45, 0.35, 1)},
		# Tire barriers (stacked tires)
		{"type": "tire_barrier", "count": 10, "size_min": 25.0, "size_max": 35.0,
		 "color": Color(0.15, 0.15, 0.15, 1)},
		# Concrete barriers
		{"type": "barrier", "count": 8, "size_min": 30.0, "size_max": 50.0,
		 "color": Color(0.65, 0.62, 0.58, 1)},
	]

	# Decorations (visual only)
	t.decorations = [
		# Road cones
		{"type": "cone", "count": 20, "size_min": 6.0, "size_max": 10.0,
		 "color": Color(1.0, 0.45, 0.0, 1)},
		# Small pebbles / debris
		{"type": "pebble", "count": 40, "size_min": 3.0, "size_max": 7.0,
		 "color": Color(0.60, 0.50, 0.38, 1)},
		# Billboards near edges
		{"type": "billboard", "count": 8, "size_min": 40.0, "size_max": 60.0,
		 "color": Color(0.9, 0.85, 0.7, 1)},
		# Spectator clusters near walls
		{"type": "spectators", "count": 12, "size_min": 30.0, "size_max": 50.0,
		 "color": Color(0.7, 0.5, 0.3, 1)},
		# Oil stains on track
		{"type": "oil_stain", "count": 15, "size_min": 15.0, "size_max": 30.0,
		 "color": Color(0.12, 0.10, 0.08, 0.4)},
	]

	return t
