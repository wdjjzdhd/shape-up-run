class_name ThemeDuckyBath
extends RefCounted

## 蒸汽大澡堂 v2：「左下木岛 → 中央泡沫急流 → 东北桑拿高台（L 型对角切分！）」
## 彻底打破南北横切：玩家出生在左下干木岛，穿越打滑泡沫池与蒸汽喷泉，
## 经由东北角竖向温泉木格拉门杀入桑拿高台；3 扇门呈 L 型错落分布于右上两面！

const OUTER_RECT := Rect2(180.0, 150.0, 2520.0, 1620.0)
const SAUNA_RECT := Rect2(1740.0, 150.0, 960.0, 880.0) # 东北角独立桑拿区 ZONE_B！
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


static func build_layout() -> Dictionary:
	var surfaces: Array[Dictionary] = [
		# 大片倒 L 形打滑泡沫池底板 (ZONE_A, z=0, slippery=true)
		MapSchema.make_surface(OUTER_RECT, FLOOR, A, LOW, LOW, "y", true, "bath_foam", "FOAM POOL"),
		# 左下角干燥防滑起跳木岛 (z=0, slippery=false)
		MapSchema.make_surface(Rect2(180.0, 1280.0, 620.0, 490.0), FLOOR, A, LOW, LOW, "y", false, "bath_wood", "DRY DECK"),
		# 中央对角抬高木岛（z=32, 干燥防滑，上下左右接斜坡或橡皮鸭！）
		MapSchema.make_surface(Rect2(960.0, 860.0, 480.0, 320.0), FLOOR, A, HIGH, HIGH, "x", false, "bath_wood", "ISLAND"),
		MapSchema.make_surface(Rect2(740.0, 920.0, 220.0, 200.0), SLOPE, A, LOW, HIGH, "x", false, "bath_ramp"),
		MapSchema.make_surface(Rect2(1440.0, 920.0, 220.0, 200.0), SLOPE, A, HIGH, LOW, "x", false, "bath_ramp"),
		# 东北闸前干燥木栈道高台 (z=32) + 西侧缓坡无装备可达！
		MapSchema.make_surface(Rect2(1380.0, 300.0, 360.0, 380.0), FLOOR, A, HIGH, HIGH, "x", false, "bath_wood", "VALVE DECK"),
		MapSchema.make_surface(Rect2(1140.0, 360.0, 240.0, 260.0), SLOPE, A, LOW, HIGH, "x", false, "bath_ramp"),
		# 东北角独立桑拿防滑高台 (ZONE_B, z=32, slippery=false)
		MapSchema.make_surface(SAUNA_RECT, FLOOR, B, HIGH, HIGH, "y", false, "bath_sauna", "SAUNA"),
		# 桑拿内右下小打滑热泉池 (z=0) + 北侧斜坡
		MapSchema.make_surface(Rect2(1940.0, 560.0, 320.0, 240.0), FLOOR, B, LOW, LOW, "y", true, "bath_spring"),
		MapSchema.make_surface(Rect2(1940.0, 420.0, 320.0, 140.0), SLOPE, B, HIGH, LOW, "y", false, "bath_ramp"),
		# 4 口错落金属排水井 PIT（搭配蒸汽喷泉把追兵冲下去！）
		MapSchema.make_surface(Rect2(420.0, 620.0, 200.0, 200.0), PIT, A, -64.0, -64.0, "y", false, "bath_drain"),
		MapSchema.make_surface(Rect2(1580.0, 1340.0, 260.0, 200.0), PIT, A, -64.0, -64.0, "y", false, "bath_drain"),
		MapSchema.make_surface(Rect2(2280.0, 1300.0, 220.0, 220.0), PIT, A, -64.0, -64.0, "y", false, "bath_drain"),
		MapSchema.make_surface(Rect2(2260.0, 560.0, 140.0, 160.0), PIT, B, -64.0, -64.0, "y", false, "bath_drain"),
	]

	# 东北桑拿区西/南两面用粉红香皂高墙围死，只在西墙偏北开竖向温泉木格闸门！
	var gate_rect := Rect2(1708.0, 360.0, 64.0, 240.0)
	var gates: Array[Dictionary] = [
		MapSchema.make_gate(GATE_ID, gate_rect, A, B, Vector2(1560.0, 480.0), 46.0, 9.0, "SAUNA DOOR"),
	]
	var walls: Array[Dictionary] = [
		MapSchema.make_wall(Rect2(gate_rect.position.x, 150.0, 64.0, 210.0), HIGH_WALL, HIGH, B, "bath_soap"),
		MapSchema.make_wall(Rect2(gate_rect.position.x, 600.0, 64.0, 462.0), HIGH_WALL, HIGH, B, "bath_soap"),
		MapSchema.make_wall(Rect2(1708.0, 998.0, 992.0, 64.0), HIGH_WALL, HIGH, B, "bath_soap"),
		# 池中粉红香皂矮墙掩体（彩色 hue 彩虹融墙！）
		MapSchema.make_wall(Rect2(880.0, 1480.0, 220.0, 60.0), LOW_WALL, LOW, A, "bath_soap"),
		MapSchema.make_wall(Rect2(440.0, 320.0, 220.0, 60.0), LOW_WALL, LOW, A, "bath_soap"),
		MapSchema.make_wall(Rect2(1980.0, 1340.0, 180.0, 60.0), LOW_WALL, LOW, A, "bath_soap"),
	]

	var waypoints: Array[Dictionary] = [
		MapSchema.make_waypoint("START", Vector2(440.0, 1500.0), LOW, A, ["A_MID_W", "A_S_POOL"]),
		MapSchema.make_waypoint("A_MID_W", Vector2(300.0, 1020.0), LOW, A, ["START", "A_NW", "A_ISLAND"]),
		MapSchema.make_waypoint("A_NW", Vector2(300.0, 480.0), LOW, A, ["A_MID_W", "A_N_MID"]),
		MapSchema.make_waypoint("A_N_MID", Vector2(960.0, 480.0), LOW, A, ["A_NW", "A_PAD"]),
		MapSchema.make_waypoint("A_ISLAND", Vector2(1200.0, 1020.0), HIGH, A, ["A_MID_W", "A_ISLAND_E"]),
		MapSchema.make_waypoint("A_ISLAND_E", Vector2(1660.0, 1020.0), LOW, A, ["A_ISLAND", "A_ISLAND_SE"]),
		MapSchema.make_waypoint("A_ISLAND_SE", Vector2(1660.0, 1180.0), LOW, A, ["A_ISLAND_E", "A_E_SIDE"]),
		MapSchema.make_waypoint("A_S_POOL", Vector2(1200.0, 1620.0), LOW, A, ["START", "A_SE_POOL"]),
		MapSchema.make_waypoint("A_SE_POOL", Vector2(2040.0, 1620.0), LOW, A, ["A_S_POOL", "A_E_SIDE"]),
		MapSchema.make_waypoint("A_E_SIDE", Vector2(2040.0, 1180.0), LOW, A, ["A_SE_POOL", "A_ISLAND_SE"]),
		MapSchema.make_waypoint("A_PAD", Vector2(1560.0, 480.0), HIGH, A, ["A_N_MID", "B_ENTRY"], GATE_ID),
		MapSchema.make_waypoint("B_ENTRY", Vector2(1880.0, 480.0), HIGH, B, ["A_PAD", "B_N_MID", "B_DOOR_N"], GATE_ID),
		MapSchema.make_waypoint("B_DOOR_N", Vector2(1980.0, 290.0), HIGH, B, ["B_ENTRY", "B_N_MID"]),
		MapSchema.make_waypoint("B_N_MID", Vector2(2260.0, 320.0), HIGH, B, ["B_ENTRY", "B_DOOR_N", "B_DOOR_E"]),
		MapSchema.make_waypoint("B_DOOR_E", Vector2(2520.0, 320.0), HIGH, B, ["B_N_MID", "B_DOOR_S"]),
		MapSchema.make_waypoint("B_DOOR_S", Vector2(2520.0, 860.0), HIGH, B, ["B_DOOR_E"]),
	]

	# L 型右上错落 3 门（1 北 + 2 东！）
	var door_slots: Array[Dictionary] = [
		{"pos": Vector2(1980.0, 290.0), "z": HIGH, "zone": B, "badge": "SHOWER"},
		{"pos": Vector2(2520.0, 320.0), "z": HIGH, "zone": B, "badge": "FAUCET"},
		{"pos": Vector2(2520.0, 860.0), "z": HIGH, "zone": B, "badge": "STEAM"},
	]

	var special_pads: Array[Dictionary] = [{
		"id": "STEAM_JET",
		"rect": Rect2(1180.0, 1260.0, 160.0, 84.0),
		"dir": Vector2.UP,
		"z_vel": 680.0,
		"boost": 520.0,
		"sfx": "click",
		"label": "JET!",
		"style": "bath_steam",
	}]
	var springs: Array[Dictionary] = [
		{"pos": Vector2(660.0, 1420.0), "radius": 34.0, "bounce": 0.0},
		{"pos": Vector2(1200.0, 740.0), "radius": 34.0, "bounce": 0.0},
		{"pos": Vector2(2040.0, 880.0), "radius": 34.0, "bounce": 0.0},
	]
	var spikes: Array[Dictionary] = [
		{"pos": Vector2(820.0, 740.0), "radius": 24.0},
		{"pos": Vector2(1800.0, 1240.0), "radius": 24.0},
	]

	var spawn := Vector2(440.0, 1500.0)
	var safe_a: Array[Vector2] = [spawn, Vector2(300.0, 480.0), Vector2(1200.0, 1020.0), Vector2(1200.0, 1620.0), Vector2(1560.0, 480.0)]
	var safe_b: Array[Vector2] = [Vector2(1880.0, 480.0), Vector2(2260.0, 320.0), Vector2(2520.0, 860.0)]
	return {
		"id": "ducky_bath_v2",
		"theme_id": MapCatalog.ThemeId.BATHTUB,
		"name": "DUCKY BATHHOUSE",
		"act": "ISLAND HOP · SW TO NE SAUNA",
		"tip": "SURF THE FOAM POOL · RIDE DUCKS TO THE SAUNA!",
		"bounds_kind": "rect",
		"bounds_rect": OUTER_RECT,
		"zones": {
			A: {"rect": OUTER_RECT, "safe_points": safe_a},
			B: {"rect": SAUNA_RECT, "safe_points": safe_b},
		},
		"surfaces": surfaces,
		"walls": walls,
		"gates": gates,
		"waypoints": waypoints,
		"springs": springs,
		"spikes": spikes,
		"lock_pos": Vector2(2100.0, 680.0),
		"lock_z": LOW,
		"lock_zone": B,
		"loot_positions": [
			Vector2(1200.0, 1020.0),
			Vector2(2040.0, 1520.0),
			Vector2(2260.0, 320.0),
		],
		"door_slots": door_slots,
		"special_pads": special_pads,
		"player_spawn": spawn,
		"ghost_spawns_a": [
			Vector2(300.0, 480.0),
			Vector2(1200.0, 1020.0),
			Vector2(1560.0, 480.0),
			Vector2(2040.0, 1620.0),
		],
		"ghost_spawns_b": [
			Vector2(1880.0, 480.0),
			Vector2(2260.0, 320.0),
			Vector2(2520.0, 860.0),
			Vector2(2100.0, 680.0),
		],
		"env_zones": [
			{"kind": "steam_lane", "rect": Rect2(680.0, 660.0, 880.0, 76.0), "dir": Vector2.RIGHT},
			{"kind": "steam_lane", "rect": Rect2(1480.0, 1200.0, 1060.0, 76.0), "dir": Vector2.LEFT},
			{"kind": "duck", "pos": Vector2(900.0, 1260.0), "radius": 92.0, "bounce_r": 128.0, "scale": 1.0, "orbit": false},
			{"kind": "duck", "pos": Vector2(1820.0, 1140.0), "radius": 48.0, "bounce_r": 80.0, "scale": 0.52, "orbit": true},
			{"kind": "duck", "pos": Vector2(780.0, 400.0), "radius": 48.0, "bounce_r": 80.0, "scale": 0.52, "orbit": true},
		],
	}
