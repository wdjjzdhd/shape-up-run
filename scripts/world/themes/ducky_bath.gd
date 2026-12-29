class_name ThemeDuckyBath
extends RefCounted

const OUTER_RECT := Rect2(180, 150, 2520, 1620)
const SPLIT_Y := 840.0
const NORTH := Rect2(180, 150, 2520, SPLIT_Y - 150)
const SOUTH := Rect2(180, SPLIT_Y, 2520, OUTER_RECT.end.y - SPLIT_Y)
const A := MapSchema.ZoneId.ZONE_A
const B := MapSchema.ZoneId.ZONE_B
const GATE_ID := "GATE_MID"


static func build_layout() -> Dictionary:
	# 木栈道下水后进入泡沫池，北侧热泉可沿横坡返回桑拿台。
	var surfaces: Array[Dictionary] = [
		MapSchema.make_surface(SOUTH, MapSchema.SurfaceKind.FLOOR, A, 0.0, 0.0, "y", false, "bath_wood"),
		MapSchema.make_surface(NORTH, MapSchema.SurfaceKind.FLOOR, B, 32.0, 32.0, "y", false, "bath_sauna"),
		MapSchema.make_surface(Rect2(180, SPLIT_Y, 2520, 240), MapSchema.SurfaceKind.FLOOR, A, 32.0, 32.0, "y", false, "bath_rim"),
		MapSchema.make_surface(Rect2(180, 1080, 2520, 420), MapSchema.SurfaceKind.FLOOR, A, 0.0, 0.0, "y", true, "bath_foam"),
		MapSchema.make_surface(Rect2(1140, 400, 600, 200), MapSchema.SurfaceKind.FLOOR, B, 0.0, 0.0, "y", true, "bath_spring"),
		MapSchema.make_surface(Rect2(940, 400, 200, 200), MapSchema.SurfaceKind.SLOPE, B, 32.0, 0.0, "x", false, "bath_ramp"),
		MapSchema.make_surface(Rect2(1740, 400, 200, 200), MapSchema.SurfaceKind.SLOPE, B, 0.0, 32.0, "x", false, "bath_ramp"),
	]
	var walls: Array[Dictionary] = [
		MapSchema.make_wall(Rect2(180, SPLIT_Y - 32, 1040, 64), MapSchema.WallKind.HIGH_WALL, 32.0, A, "bath_soap"),
		MapSchema.make_wall(Rect2(1660, SPLIT_Y - 32, 1040, 64), MapSchema.WallKind.HIGH_WALL, 32.0, A, "bath_soap"),
	]
	var gates: Array[Dictionary] = [
		MapSchema.make_gate(GATE_ID, Rect2(1220, SPLIT_Y - 32, 440, 64), A, B,
			Vector2(1440, 980), 46.0, 9.0, "SAUNA GATE"),
	]
	var springs: Array[Dictionary] = []
	var spikes: Array[Dictionary] = []
	for side in [-1, 1]:
		var ramp_x: int = 1440 + side * 1020
		surfaces.append(MapSchema.make_surface(Rect2(ramp_x - 160, 1080, 320, 240), MapSchema.SurfaceKind.SLOPE, A, 32.0, 0.0, "y", false, "bath_ramp"))
		surfaces.append(MapSchema.make_surface(Rect2(1350 + side * 720, 1160, 180, 240), MapSchema.SurfaceKind.PIT, A, -64.0, -64.0, "y", false, "bath_drain"))
		surfaces.append(MapSchema.make_surface(Rect2(1350 + side * 1050, 460, 180, 160), MapSchema.SurfaceKind.PIT, B, -64.0, -64.0, "y", false, "bath_drain"))
		walls.append(MapSchema.make_wall(Rect2(1350 + side * 560, 1510, 180, 56), MapSchema.WallKind.LOW_WALL, 0.0, A, "bath_soap"))
		walls.append(MapSchema.make_wall(Rect2(1380 + side * 780, 420, 120, 160), MapSchema.WallKind.HIGH_WALL, 32.0, B, "bath_soap"))
		springs.append({"pos": Vector2(1440 + side * 350, 1380), "radius": 34.0, "bounce": 0.0})
		spikes.append({"pos": Vector2(1440 + side * 840, 1490), "radius": 24.0})

	var special_pads: Array[Dictionary] = [{
		"id": "STEAM_JET", "rect": Rect2(1110, 1210, 140, 80),
		"dir": Vector2.UP, "z_vel": 720.0, "boost": 560.0,
		"sfx": "click", "label": "JET!", "style": "bath_steam",
	}]
	# 只有跨闸的两个端点依赖闸门，关闭时分区内部仍可寻路。
	var waypoints: Array[Dictionary] = [
		MapSchema.make_waypoint("START", Vector2(1440, 1650), 0.0, A, ["SW", "SE"]),
		MapSchema.make_waypoint("SW", Vector2(420, 1650), 0.0, A, ["START", "WEST"]),
		MapSchema.make_waypoint("SE", Vector2(2460, 1650), 0.0, A, ["START", "EAST"]),
		MapSchema.make_waypoint("WEST", Vector2(420, 980), 32.0, A, ["SW", "RIM"]),
		MapSchema.make_waypoint("EAST", Vector2(2460, 980), 32.0, A, ["SE", "RIM"]),
		MapSchema.make_waypoint("RIM", Vector2(1440, 980), 32.0, A, ["WEST", "EAST", "PASS"]),
		MapSchema.make_waypoint("PASS", Vector2(1440, 916), 32.0, A, ["RIM", "ENTRY"], GATE_ID),
		MapSchema.make_waypoint("ENTRY", Vector2(1440, 764), 32.0, B, ["PASS", "KEY"], GATE_ID),
		MapSchema.make_waypoint("KEY", Vector2(1440, 704), 32.0, B, ["ENTRY", "LEFT", "RIGHT"]),
		MapSchema.make_waypoint("LEFT", Vector2(850, 704), 32.0, B, ["KEY", "NW", "POOL"]),
		MapSchema.make_waypoint("RIGHT", Vector2(2030, 704), 32.0, B, ["KEY", "NE", "POOL"]),
		MapSchema.make_waypoint("POOL", Vector2(1440, 500), 0.0, B, ["LEFT_RAMP", "RIGHT_RAMP"]),
		MapSchema.make_waypoint("LEFT_RAMP", Vector2(850, 500), 32.0, B, ["LEFT", "POOL", "NW"]),
		MapSchema.make_waypoint("RIGHT_RAMP", Vector2(2030, 500), 32.0, B, ["RIGHT", "POOL", "NE"]),
		MapSchema.make_waypoint("NW", Vector2(850, 280), 32.0, B, ["LEFT", "LEFT_RAMP", "CENTER", "SHOWER"]),
		MapSchema.make_waypoint("NE", Vector2(2030, 280), 32.0, B, ["RIGHT", "RIGHT_RAMP", "CENTER", "DRAIN"]),
		MapSchema.make_waypoint("SHOWER", Vector2(420, 280), 32.0, B, ["NW"]),
		MapSchema.make_waypoint("CENTER", Vector2(1440, 280), 32.0, B, ["NW", "NE"]),
		MapSchema.make_waypoint("DRAIN", Vector2(2460, 280), 32.0, B, ["NE"]),
	]
	var door_slots: Array[Dictionary] = [
		{"pos": Vector2(420, 280), "z": 32.0, "zone": B, "badge": "SHOWER"},
		{"pos": Vector2(1440, 280), "z": 32.0, "zone": B, "badge": "FAUCET"},
		{"pos": Vector2(2460, 280), "z": 32.0, "zone": B, "badge": "DRAIN"},
	]
	var safe_a: Array[Vector2] = [Vector2(1440, 1650), Vector2(420, 1450), Vector2(2460, 1450), Vector2(1200, 980)]
	var safe_b: Array[Vector2] = [Vector2(850, 300), Vector2(2030, 300), Vector2(1440, 710)]
	var loot: Array[Vector2] = [Vector2(1150, 980), Vector2(850, 380), Vector2(2030, 380)]
	var ghosts_a: Array[Vector2] = [Vector2(420, 1450), Vector2(2460, 1450), Vector2(900, 980), Vector2(1980, 980)]
	var ghosts_b: Array[Vector2] = [Vector2(680, 300), Vector2(2200, 300), Vector2(820, 680), Vector2(2060, 680)]
	return {
		"id": "ducky_bath_v1",
		"theme_id": MapCatalog.ThemeId.BATHTUB,
		"name": "DUCKY BATHHOUSE",
		"act": "CROSS THE FOAM TO THE SAUNA",
		"tip": "DODGE THE DUCKS OR TAKE THE DRY RAMPS!",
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
		"lock_pos": Vector2(1440, 704),
		"lock_z": 32.0,
		"lock_zone": B,
		"loot_positions": loot,
		"door_slots": door_slots,
		"special_pads": special_pads,
		"player_spawn": Vector2(1440, 1650),
		"ghost_spawns_a": ghosts_a,
		"ghost_spawns_b": ghosts_b,
		"env_zones": [
			{"kind": "steam_lane", "rect": Rect2(840, 1100, 1200, 76), "dir": Vector2.RIGHT},
			{"kind": "steam_lane", "rect": Rect2(840, 1410, 1200, 76), "dir": Vector2.LEFT},
			{"kind": "duck", "pos": Vector2(1440, 1290), "radius": 96.0, "bounce_r": 136.0, "scale": 1.0, "orbit": false},
			{"kind": "duck", "pos": Vector2(960, 1290), "radius": 48.0, "bounce_r": 84.0, "scale": 0.52, "orbit": true},
			{"kind": "duck", "pos": Vector2(1920, 1290), "radius": 48.0, "bounce_r": 84.0, "scale": 0.52, "orbit": true},
		],
	}
