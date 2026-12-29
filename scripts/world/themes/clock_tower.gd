class_name ThemeClockTower
extends RefCounted

const OUTER_RECT := Rect2(160, 140, 2560, 1640)
const SPLIT_Y := 880.0
const NORTH := Rect2(160, 140, 2560, SPLIT_Y - 140)
const SOUTH := Rect2(160, SPLIT_Y, 2560, OUTER_RECT.end.y - SPLIT_Y)
const A := MapSchema.ZoneId.ZONE_A
const B := MapSchema.ZoneId.ZONE_B
const GATE_ID := "GATE_MID"


static func build_layout() -> Dictionary:
	# 外圈低台沿两侧升入内圈，钟摆坑在坡道两边交错分布。
	var surfaces: Array[Dictionary] = [
		MapSchema.make_surface(SOUTH, MapSchema.SurfaceKind.FLOOR, A, 0.0, 0.0, "y", false, "clock_dial"),
		MapSchema.make_surface(NORTH, MapSchema.SurfaceKind.FLOOR, B, 32.0, 32.0, "y", false, "clock_brass"),
		MapSchema.make_surface(Rect2(160, SPLIT_Y, 2560, 240), MapSchema.SurfaceKind.FLOOR, A, 32.0, 32.0, "y", false, "clock_brass"),
	]
	var walls: Array[Dictionary] = [
		MapSchema.make_wall(Rect2(160, SPLIT_Y - 32, 1060, 64), MapSchema.WallKind.HIGH_WALL, 32.0, A, "clock_brass"),
		MapSchema.make_wall(Rect2(1660, SPLIT_Y - 32, 1060, 64), MapSchema.WallKind.HIGH_WALL, 32.0, A, "clock_brass"),
	]
	var gates: Array[Dictionary] = [
		MapSchema.make_gate(GATE_ID, Rect2(1220, SPLIT_Y - 32, 440, 64), A, B,
			Vector2(1440, 1020), 46.0, 9.0, "CHIME GATE"),
	]
	var springs: Array[Dictionary] = []
	var spikes: Array[Dictionary] = []
	for side in [-1, 1]:
		var ramp_x: int = 1440 + side * 760
		surfaces.append(MapSchema.make_surface(Rect2(ramp_x - 160, 1120, 320, 240), MapSchema.SurfaceKind.SLOPE, A, 32.0, 0.0, "y", false, "clock_ramp"))
		surfaces.append(MapSchema.make_surface(Rect2(1330 + side * 420, 1160, 220, 220), MapSchema.SurfaceKind.PIT, A, -64.0, -64.0, "y", false, "clock_pit"))
		surfaces.append(MapSchema.make_surface(Rect2(1340 + side * 1080, 1320, 200, 240), MapSchema.SurfaceKind.PIT, A, -64.0, -64.0, "y", false, "clock_pit"))
		surfaces.append(MapSchema.make_surface(Rect2(1320 + side * 940, 480, 240, 200), MapSchema.SurfaceKind.PIT, B, -64.0, -64.0, "y", false, "clock_pit"))
		walls.append(MapSchema.make_wall(Rect2(1370 + side * 420, 1440, 140, 120), MapSchema.WallKind.LOW_WALL, 0.0, A, "clock_gear"))
		walls.append(MapSchema.make_wall(Rect2(1360 + side * 1080, 936, 160, 160), MapSchema.WallKind.HIGH_WALL, 32.0, A, "clock_gear"))
		walls.append(MapSchema.make_wall(Rect2(1360 + side * 420, 560, 160, 160), MapSchema.WallKind.HIGH_WALL, 32.0, B, "clock_gear"))
		springs.append({"pos": Vector2(1440 + side * 240, 1460), "radius": 34.0, "bounce": 0.0})
		spikes.append({"pos": Vector2(1440 + side * 1000, 1660), "radius": 24.0})

	var special_pads: Array[Dictionary] = [{
		"id": "WIND_UP", "rect": Rect2(1320, 1380, 240, 80),
		"dir": Vector2.UP, "z_vel": 720.0, "boost": 560.0,
		"sfx": "click", "label": "WIND UP!", "style": "clock_gear",
	}]
	# 只有跨闸的两个端点依赖闸门，关闭时分区内部仍可寻路。
	var waypoints: Array[Dictionary] = [
		MapSchema.make_waypoint("START", Vector2(1440, 1650), 0.0, A, ["SW", "SE"]),
		MapSchema.make_waypoint("SW", Vector2(680, 1650), 0.0, A, ["START", "WEST"]),
		MapSchema.make_waypoint("SE", Vector2(2200, 1650), 0.0, A, ["START", "EAST"]),
		MapSchema.make_waypoint("WEST", Vector2(680, 1020), 32.0, A, ["SW", "RIM"]),
		MapSchema.make_waypoint("EAST", Vector2(2200, 1020), 32.0, A, ["SE", "RIM"]),
		MapSchema.make_waypoint("RIM", Vector2(1440, 1020), 32.0, A, ["WEST", "EAST", "PASS"]),
		MapSchema.make_waypoint("PASS", Vector2(1440, 956), 32.0, A, ["RIM", "ENTRY"], GATE_ID),
		MapSchema.make_waypoint("ENTRY", Vector2(1440, 804), 32.0, B, ["PASS", "KEY"], GATE_ID),
		MapSchema.make_waypoint("KEY", Vector2(1440, 480), 32.0, B, ["ENTRY", "CENTER", "LEFT", "RIGHT"]),
		MapSchema.make_waypoint("LEFT", Vector2(980, 480), 32.0, B, ["KEY", "IX"]),
		MapSchema.make_waypoint("RIGHT", Vector2(1900, 480), 32.0, B, ["KEY", "III"]),
		MapSchema.make_waypoint("IX", Vector2(420, 280), 32.0, B, ["LEFT", "CENTER"]),
		MapSchema.make_waypoint("CENTER", Vector2(1440, 280), 32.0, B, ["IX", "KEY", "III"]),
		MapSchema.make_waypoint("III", Vector2(2460, 280), 32.0, B, ["RIGHT", "CENTER"]),
	]
	var door_slots: Array[Dictionary] = [
		{"pos": Vector2(420, 280), "z": 32.0, "zone": B, "badge": "IX"},
		{"pos": Vector2(1440, 280), "z": 32.0, "zone": B, "badge": "XII"},
		{"pos": Vector2(2460, 280), "z": 32.0, "zone": B, "badge": "III"},
	]
	var safe_a: Array[Vector2] = [Vector2(1440, 1650), Vector2(680, 1450), Vector2(2200, 1450), Vector2(1200, 1020)]
	var safe_b: Array[Vector2] = [Vector2(850, 300), Vector2(2030, 300), Vector2(1440, 750)]
	var loot: Array[Vector2] = [Vector2(1150, 1020), Vector2(850, 380), Vector2(2030, 380)]
	var ghosts_a: Array[Vector2] = [Vector2(680, 1450), Vector2(2200, 1450), Vector2(900, 1020), Vector2(1980, 1020)]
	var ghosts_b: Array[Vector2] = [Vector2(680, 300), Vector2(2200, 300), Vector2(820, 680), Vector2(2060, 680)]
	return {
		"id": "clock_tower_v1",
		"theme_id": MapCatalog.ThemeId.CLOCK,
		"name": "CLOCKWORK TOWER",
		"act": "CLIMB THE OUTER DIAL",
		"tip": "LET THE CHIME KNOCK GHOSTS INTO PITS!",
		"bounds_kind": "rect",
		"bounds_rect": OUTER_RECT,
		"zones": {
			A: {"rect": SOUTH, "safe_points": safe_a},
			B: {"rect": NORTH, "safe_points": safe_b},
		},
		"surfaces": surfaces,
		"walls": walls,
		"gates": gates,
		"waypoints": waypoints,
		"springs": springs,
		"spikes": spikes,
		"lock_pos": Vector2(1440, 480),
		"lock_z": 32.0,
		"lock_zone": B,
		"loot_positions": loot,
		"door_slots": door_slots,
		"special_pads": special_pads,
		"player_spawn": Vector2(1440, 1650),
		"ghost_spawns_a": ghosts_a,
		"ghost_spawns_b": ghosts_b,
		"clock_chime": true,
		"env_zones": [{
			"kind": "clock_core", "center": Vector2(1440, 960),
			"radius": 220.0, "hour_len": 420.0, "min_len": 640.0,
		}],
	}
