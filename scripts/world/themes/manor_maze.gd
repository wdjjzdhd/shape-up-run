class_name ThemeManorMaze
extends RefCounted

const OUTER_RECT := Rect2(120, 100, 2640, 1720)
const SPLIT_Y := 940.0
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
const STONE := "manor_stone"


static func build_layout() -> Dictionary:
	var south := Rect2(120, SPLIT_Y, 2640, OUTER_RECT.end.y - SPLIT_Y)
	var north := Rect2(OUTER_RECT.position, Vector2(2640, SPLIT_Y - 100))
	var terrace := Rect2(south.position, Vector2(2640, 1210 - SPLIT_Y))
	var surfaces: Array[Dictionary] = [
		MapSchema.make_surface(south, FLOOR, A, LOW, LOW, "y", false, "manor_wood", "GREAT HALL"),
		MapSchema.make_surface(north, FLOOR, B, HIGH, HIGH, "y", false, "manor_stone", "NORTH GALLERY"),
		MapSchema.make_surface(terrace, FLOOR, A, HIGH, HIGH, "y", false, "manor_stone", "ALTAR"),
		MapSchema.make_surface(Rect2(1120, 1210, 640, 160), PIT, A, -64, -64, "y", false, "manor_pit"),
		MapSchema.make_surface(Rect2(500, 1210, 280, 240), SLOPE, A, HIGH, LOW, "y", false, STONE, "LIBRARY"),
		MapSchema.make_surface(Rect2(2100, 1210, 280, 240), SLOPE, A, HIGH, LOW, "y", false, STONE, "ARMORY"),
	]
	# 北廊两翼从门前向南下沉，沿原坡可返回门廊。
	for well_x in [300, 2260]:
		surfaces.append(MapSchema.make_surface(Rect2(well_x, 450, 320, 220), FLOOR, B, LOW, LOW, "y", false, "manor_wood"))
		surfaces.append(MapSchema.make_surface(Rect2(well_x, 270, 320, 180), SLOPE, B, HIGH, LOW, "y", false, STONE))
	for pit_x in [820, 1900]:
		surfaces.append(MapSchema.make_surface(Rect2(pit_x, 460, 160, 160), PIT, B, -64, -64, "y", false, "manor_pit"))

	# 两段隔墙与闸门共用同一条横截面。
	var gate_rect := Rect2(1240, SPLIT_Y - 30, 400, 60)
	var gates: Array[Dictionary] = [
		MapSchema.make_gate(GATE_ID, gate_rect, A, B, Vector2(1440, 1080), 46.0, 9.0, "ALTAR GATE"),
	]
	var walls: Array[Dictionary] = [
		MapSchema.make_wall(Rect2(120, gate_rect.position.y, 1120, 60), HIGH_WALL, HIGH, A, STONE),
		MapSchema.make_wall(Rect2(1640, gate_rect.position.y, 1120, 60), HIGH_WALL, HIGH, A, STONE),
		MapSchema.make_wall(Rect2(840, 1210, 80, 340), HIGH_WALL, LOW, A, STONE),
		MapSchema.make_wall(Rect2(1960, 1210, 80, 340), HIGH_WALL, LOW, A, STONE),
		MapSchema.make_wall(Rect2(300, 1450, 180, 60), LOW_WALL, LOW, A, STONE),
		MapSchema.make_wall(Rect2(2400, 1450, 180, 60), LOW_WALL, LOW, A, STONE),
		MapSchema.make_wall(Rect2(1180, 420, 80, 200), HIGH_WALL, HIGH, B, STONE),
		MapSchema.make_wall(Rect2(1620, 420, 80, 200), HIGH_WALL, HIGH, B, STONE),
	]

	var waypoints: Array[Dictionary] = [
		MapSchema.make_waypoint("START", Vector2(1440, 1680), LOW, A, ["WEST", "EAST"]),
		MapSchema.make_waypoint("WEST", Vector2(640, 1680), LOW, A, ["START", "TOP_WEST"]),
		MapSchema.make_waypoint("TOP_WEST", Vector2(640, 1080), HIGH, A, ["WEST", "PAD", "TOP_EAST"]),
		MapSchema.make_waypoint("EAST", Vector2(2240, 1680), LOW, A, ["START", "TOP_EAST"]),
		MapSchema.make_waypoint("TOP_EAST", Vector2(2240, 1080), HIGH, A, ["EAST", "PAD", "TOP_WEST"]),
		MapSchema.make_waypoint("PAD", Vector2(1440, 1080), HIGH, A, ["TOP_WEST", "TOP_EAST", "GATE"], GATE_ID),
		MapSchema.make_waypoint("GATE", Vector2(1440, 780), HIGH, B, ["PAD", "LOCK", "NW", "NE"], GATE_ID),
		MapSchema.make_waypoint("LOCK", Vector2(1440, 480), HIGH, B, ["GATE", "NORTH"]),
		MapSchema.make_waypoint("NORTH", Vector2(1440, 230), HIGH, B, ["LOCK", "NW_HALL", "NE_HALL"]),
		MapSchema.make_waypoint("NW", Vector2(720, 780), HIGH, B, ["GATE", "NW_HALL"]),
		MapSchema.make_waypoint("NW_HALL", Vector2(720, 230), HIGH, B, ["NW", "NORTH", "NW_DOOR"]),
		MapSchema.make_waypoint("NW_DOOR", Vector2(460, 230), HIGH, B, ["NW_HALL", "NW_WELL"]),
		MapSchema.make_waypoint("NW_WELL", Vector2(460, 560), LOW, B, ["NW_DOOR"]),
		MapSchema.make_waypoint("NE", Vector2(2160, 780), HIGH, B, ["GATE", "NE_HALL"]),
		MapSchema.make_waypoint("NE_HALL", Vector2(2160, 230), HIGH, B, ["NE", "NORTH", "NE_DOOR"]),
		MapSchema.make_waypoint("NE_DOOR", Vector2(2420, 230), HIGH, B, ["NE_HALL", "NE_WELL"]),
		MapSchema.make_waypoint("NE_WELL", Vector2(2420, 560), LOW, B, ["NE_DOOR"]),
	]
	var door_slots: Array[Dictionary] = [
		{"pos": Vector2(460, 230), "z": HIGH, "zone": B, "badge": "NW WING"},
		{"pos": Vector2(1440, 230), "z": HIGH, "zone": B, "badge": "NORTH HALL"},
		{"pos": Vector2(2420, 230), "z": HIGH, "zone": B, "badge": "NE WING"},
	]
	var special_pads: Array[Dictionary] = [{
		"id": "ALTAR_LEAP", "rect": Rect2(1300, 1410, 280, 90), "dir": Vector2.UP,
		"z_vel": 680.0, "boost": 460.0, "sfx": "spring", "label": "LEAP!", "style": "manor_stone",
	}]
	var env_zones: Array[Dictionary] = [
		{"kind": "conveyor", "rect": Rect2(550, 1400, 180, 220), "force": Vector2(0, -240)},
		{"kind": "conveyor", "rect": Rect2(2150, 1400, 180, 220), "force": Vector2(0, -240)},
	]
	var springs: Array[Dictionary] = [
		{"pos": Vector2(360, 1090), "radius": 34.0, "bounce": 0.0},
		{"pos": Vector2(2520, 1090), "radius": 34.0, "bounce": 0.0},
	]
	var spikes: Array[Dictionary] = [
		{"pos": Vector2(1040, 1440), "radius": 24.0},
		{"pos": Vector2(1840, 1440), "radius": 24.0},
		{"pos": Vector2(1140, 740), "radius": 24.0},
		{"pos": Vector2(1740, 740), "radius": 24.0},
		{"pos": Vector2(1440, 640), "radius": 24.0},
	]
	var spawn := Vector2(1440, 1680)
	var safe_a: Array[Vector2] = [spawn, Vector2(640, 1680), Vector2(2240, 1680), Vector2(900, 1080), Vector2(1980, 1080)]
	var safe_b: Array[Vector2] = [Vector2(720, 780), Vector2(2160, 780), Vector2(1440, 780), Vector2(720, 230), Vector2(2160, 230)]
	var loot: Array[Vector2] = [Vector2(1230, 1090), Vector2(460, 560), Vector2(2420, 560)]
	return {
		"id": "manor_maze_v1",
		"theme_id": MapCatalog.ThemeId.MAZE,
		"name": "MANOR MAZE",
		"act": "RAID THE HAUNTED HALLS",
		"tip": "RIDE THE BELTS AND TIME THE SPIKES!",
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
		"spike_rhythm": true,
		"env_zones": env_zones,
		"special_pads": special_pads,
		"lock_pos": Vector2(1440, 480),
		"lock_z": HIGH,
		"lock_zone": B,
		"loot_positions": loot,
		"door_slots": door_slots,
		"player_spawn": spawn,
		"ghost_spawns_a": [Vector2(350, 1280), Vector2(2530, 1280), Vector2(640, 1080), Vector2(2240, 1080)],
		"ghost_spawns_b": [Vector2(720, 780), Vector2(2160, 780), Vector2(720, 340), Vector2(2160, 340)],
	}
