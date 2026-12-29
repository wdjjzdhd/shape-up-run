class_name ThemeToiletDrain
extends RefCounted

const OUTER_RECT := Rect2(140, 120, 2600, 1680)
const SPLIT_Y := 840.0
const GATE_ID := "GATE_MID"
const A := MapSchema.ZoneId.ZONE_A
const B := MapSchema.ZoneId.ZONE_B
const LOW := MapSchema.ELEV_LOW
const HIGH := MapSchema.ELEV_HIGH
const FLOOR := MapSchema.SurfaceKind.FLOOR
const SLOPE := MapSchema.SurfaceKind.SLOPE
const PIT := MapSchema.SurfaceKind.PIT
const HIGH_WALL := MapSchema.WallKind.HIGH_WALL
const LOW_WALL := MapSchema.WallKind.LOW_WALL
const PORCELAIN := "toilet_porcelain"
const DRAIN := Rect2(1040, 1160, 800, 300)


static func build_layout() -> Dictionary:
	var south := Rect2(140, SPLIT_Y, 2600, OUTER_RECT.end.y - SPLIT_Y)
	var north := Rect2(OUTER_RECT.position, Vector2(2600, SPLIT_Y - 120))
	var terrace := Rect2(south.position, Vector2(2600, 1160 - SPLIT_Y))
	var surfaces: Array[Dictionary] = [
		MapSchema.make_surface(south, FLOOR, A, LOW, LOW, "y", false, "toilet_porcelain", "BOWL RIM"),
		MapSchema.make_surface(north, FLOOR, B, HIGH, HIGH, "y", false, "toilet_porcelain", "WATER TANK"),
		MapSchema.make_surface(terrace, FLOOR, A, HIGH, HIGH, "y", false, "toilet_porcelain", "FLUSH DECK"),
		MapSchema.make_surface(DRAIN, PIT, A, -64, -64, "y", false, "toilet_drain"),
		MapSchema.make_surface(Rect2(620, 1160, 360, 300), SLOPE, A, HIGH, LOW, "y", false, "toilet_roll", "LEFT ROLL"),
		MapSchema.make_surface(Rect2(1900, 1160, 360, 300), SLOPE, A, HIGH, LOW, "y", false, "toilet_roll", "RIGHT ROLL"),
	]
	for pit_x in [480, 2140]:
		surfaces.append(MapSchema.make_surface(Rect2(pit_x, 400, 260, 160), PIT, B, -64, -64, "y", false, "toilet_drain"))

	# 两段隔墙与闸门共用同一条横截面。
	var gate_rect := Rect2(1240, SPLIT_Y - 30, 400, 60)
	var gates: Array[Dictionary] = [
		MapSchema.make_gate(GATE_ID, gate_rect, A, B, Vector2(1440, 1000), 46.0, 9.0, "TANK GATE"),
	]
	var walls: Array[Dictionary] = [
		MapSchema.make_wall(Rect2(140, gate_rect.position.y, 1100, 60), HIGH_WALL, HIGH, A, PORCELAIN),
		MapSchema.make_wall(Rect2(1640, gate_rect.position.y, 1100, 60), HIGH_WALL, HIGH, A, PORCELAIN),
		MapSchema.make_wall(Rect2(320, 1380, 200, 68), LOW_WALL, LOW, A, "toilet_roll"),
		MapSchema.make_wall(Rect2(2360, 1380, 200, 68), LOW_WALL, LOW, A, "toilet_roll"),
		MapSchema.make_wall(Rect2(960, 1520, 150, 60), LOW_WALL, LOW, A, "toilet_roll"),
		MapSchema.make_wall(Rect2(1770, 1520, 150, 60), LOW_WALL, LOW, A, "toilet_roll"),
		MapSchema.make_wall(Rect2(1120, 380, 100, 180), HIGH_WALL, HIGH, B, PORCELAIN),
		MapSchema.make_wall(Rect2(1660, 380, 100, 180), HIGH_WALL, HIGH, B, PORCELAIN),
	]

	var waypoints: Array[Dictionary] = [
		MapSchema.make_waypoint("START", Vector2(1440, 1670), LOW, A, ["WEST", "EAST"]),
		MapSchema.make_waypoint("WEST", Vector2(800, 1670), LOW, A, ["START", "TOP_WEST"]),
		MapSchema.make_waypoint("TOP_WEST", Vector2(800, 1000), HIGH, A, ["WEST", "PAD", "TOP_EAST"]),
		MapSchema.make_waypoint("EAST", Vector2(2080, 1670), LOW, A, ["START", "TOP_EAST"]),
		MapSchema.make_waypoint("TOP_EAST", Vector2(2080, 1000), HIGH, A, ["EAST", "PAD", "TOP_WEST"]),
		MapSchema.make_waypoint("PAD", Vector2(1440, 1000), HIGH, A, ["TOP_WEST", "TOP_EAST", "GATE"], GATE_ID),
		MapSchema.make_waypoint("GATE", Vector2(1440, 690), HIGH, B, ["PAD", "LOCK", "NW", "NE"], GATE_ID),
		MapSchema.make_waypoint("LOCK", Vector2(1440, 460), HIGH, B, ["GATE", "NORTH"]),
		MapSchema.make_waypoint("NORTH", Vector2(1440, 260), HIGH, B, ["LOCK", "NW_HALL", "NE_HALL"]),
		MapSchema.make_waypoint("NW", Vector2(960, 690), HIGH, B, ["GATE", "NW_HALL"]),
		MapSchema.make_waypoint("NW_HALL", Vector2(960, 260), HIGH, B, ["NW", "NORTH", "NW_DOOR"]),
		MapSchema.make_waypoint("NW_DOOR", Vector2(460, 260), HIGH, B, ["NW_HALL"]),
		MapSchema.make_waypoint("NE", Vector2(1920, 690), HIGH, B, ["GATE", "NE_HALL"]),
		MapSchema.make_waypoint("NE_HALL", Vector2(1920, 260), HIGH, B, ["NE", "NORTH", "NE_DOOR"]),
		MapSchema.make_waypoint("NE_DOOR", Vector2(2420, 260), HIGH, B, ["NE_HALL"]),
	]
	var door_slots: Array[Dictionary] = [
		{"pos": Vector2(460, 260), "z": HIGH, "zone": B, "badge": "LEFT ROLL"},
		{"pos": Vector2(1440, 260), "z": HIGH, "zone": B, "badge": "TANK LID"},
		{"pos": Vector2(2420, 260), "z": HIGH, "zone": B, "badge": "RIGHT ROLL"},
	]
	var special_pads: Array[Dictionary] = []
	var env_zones: Array[Dictionary] = [{
		"kind": "vortex", "center": DRAIN.get_center(), "pull_r": 760.0, "hole_r": 320.0,
		"btn_pos": Vector2(1100, 1000), "btn_r": 64.0,
	}]
	var springs: Array[Dictionary] = [
		{"pos": Vector2(440, 1610), "radius": 34.0, "bounce": 0.0},
		{"pos": Vector2(2440, 1610), "radius": 34.0, "bounce": 0.0},
		{"pos": Vector2(460, 1000), "radius": 34.0, "bounce": 0.0},
		{"pos": Vector2(2420, 1000), "radius": 34.0, "bounce": 0.0},
	]
	var spikes: Array[Dictionary] = []
	var spawn := Vector2(1440, 1670)
	var safe_a: Array[Vector2] = [spawn, Vector2(800, 1670), Vector2(2080, 1670), Vector2(900, 1000), Vector2(1980, 1000)]
	var safe_b: Array[Vector2] = [Vector2(960, 690), Vector2(1920, 690), Vector2(1440, 690), Vector2(960, 260), Vector2(1920, 260)]
	var loot: Array[Vector2] = [Vector2(1740, 1000), Vector2(340, 470), Vector2(2540, 470)]
	return {
		"id": "toilet_drain_v1",
		"theme_id": MapCatalog.ThemeId.TOILET,
		"name": "GIANT TOILET",
		"act": "CLIMB THE TWIN ROLLS",
		"tip": "STEP ON FLUSH TO PULL GHOSTS INTO THE DRAIN!",
		"bounds_kind": "rect",
		"bounds_rect": OUTER_RECT,
		"zones": {
			A: {"rect": south, "safe_points": safe_a},
			B: {"rect": north, "safe_points": safe_b},
		},
		"surfaces": surfaces,
		"walls": walls,
		"gates": gates,
		"waypoints": waypoints,
		"springs": springs,
		"spikes": spikes,
		"env_zones": env_zones,
		"special_pads": special_pads,
		"lock_pos": Vector2(1440, 460),
		"lock_z": HIGH,
		"lock_zone": B,
		"loot_positions": loot,
		"door_slots": door_slots,
		"player_spawn": spawn,
		"ghost_spawns_a": [Vector2(350, 1280), Vector2(2530, 1280), Vector2(800, 1000), Vector2(2080, 1000)],
		"ghost_spawns_b": [Vector2(960, 690), Vector2(1920, 690), Vector2(960, 340), Vector2(1920, 340)],
	}
