class_name ThemeToiletDrain
extends RefCounted

## 巨无霸抽水马桶 v2：「北 → 南 逆流倒冲！」
## 彻底打破南往北：玩家出生在东北水箱顶高台，绕向偏西闸门冲入南侧巨型瓷盆环，
## 偏右超大深海蓝旋涡 PIT 吸力拉满，3 扇门分散在西/南/东三向！

const OUTER_RECT := Rect2(140.0, 120.0, 2600.0, 1680.0)
const SPLIT_Y := 680.0
const TANK_RECT := Rect2(140.0, 120.0, 2600.0, SPLIT_Y - 120.0)
const BOWL_RECT := Rect2(140.0, SPLIT_Y, 2600.0, OUTER_RECT.end.y - SPLIT_Y)
const DRAIN := Rect2(1140.0, 1040.0, 860.0, 340.0) # 偏右超大排水旋涡 PIT！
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


static func build_layout() -> Dictionary:
	var surfaces: Array[Dictionary] = [
		# 北侧高台水箱区 (ZONE_A, z=32)
		MapSchema.make_surface(TANK_RECT, FLOOR, A, HIGH, HIGH, "y", false, "toilet_porcelain", "WATER TANK"),
		# 南侧巨型马桶盆环 (ZONE_B, z=0)
		MapSchema.make_surface(BOWL_RECT, FLOOR, B, LOW, LOW, "y", false, "toilet_porcelain", "BOWL RIM"),
		# 南侧闸门落脚北沿高台 (ZONE_B, z=32，承接从水箱冲下的水闸，然后走西坡下盆！)
		MapSchema.make_surface(Rect2(140.0, SPLIT_Y, 920.0, 240.0), FLOOR, B, HIGH, HIGH, "y", false, "toilet_porcelain", "WEST SHELF"),
		# 从西高台向南滑下盆环的卷纸大宽坡
		MapSchema.make_surface(Rect2(440.0, 920.0, 360.0, 240.0), SLOPE, B, HIGH, LOW, "y", false, "toilet_roll", "ROLL RAMP"),
		# 东侧悬赏高台岛（z=32 + 北向斜坡，上面放着手动 FLUSH! 双键与钥匙锁！）
		MapSchema.make_surface(Rect2(2140.0, 990.0, 460.0, 440.0), FLOOR, B, HIGH, HIGH, "y", false, "toilet_porcelain", "FLUSH DECK"),
		MapSchema.make_surface(Rect2(2240.0, 770.0, 260.0, 220.0), SLOPE, B, LOW, HIGH, "y", false, "toilet_roll"),
		# 偏右超大排水旋涡深坑 PIT！
		MapSchema.make_surface(DRAIN, PIT, B, -64.0, -64.0, "y", false, "toilet_drain"),
		# 水箱内北侧小溢流坑 PIT（放 y=270..400 留足北通道）
		MapSchema.make_surface(Rect2(1240.0, 270.0, 320.0, 130.0), PIT, A, -64.0, -64.0, "y", false, "toilet_drain"),
	]

	# 分界线 y=680 全程封严，闸门故意放在偏西侧 x=440..840（不居中！）
	var gate_rect := Rect2(440.0, SPLIT_Y - 32.0, 400.0, 64.0)
	var gates: Array[Dictionary] = [
		MapSchema.make_gate(GATE_ID, gate_rect, A, B, Vector2(640.0, 520.0), 46.0, 9.0, "TANK VALVE"),
	]

	var walls: Array[Dictionary] = [
		MapSchema.make_wall(Rect2(140.0, gate_rect.position.y, 300.0, 64.0), HIGH_WALL, HIGH, A, PORCELAIN),
		MapSchema.make_wall(Rect2(840.0, gate_rect.position.y, 1900.0, 64.0), HIGH_WALL, HIGH, A, PORCELAIN),
		# 水箱内卫生纸卷挡板（引导从东北向西绕去开闸）
		MapSchema.make_wall(Rect2(1580.0, 320.0, 180.0, 68.0), LOW_WALL, HIGH, A, "toilet_roll"),
		MapSchema.make_wall(Rect2(960.0, 420.0, 180.0, 68.0), LOW_WALL, HIGH, A, "toilet_roll"),
		# 盆环卫生纸卷掩体
		MapSchema.make_wall(Rect2(880.0, 1340.0, 170.0, 68.0), LOW_WALL, LOW, B, "toilet_roll"),
		MapSchema.make_wall(Rect2(1420.0, 1490.0, 220.0, 68.0), LOW_WALL, LOW, B, "toilet_roll"),
		MapSchema.make_wall(Rect2(1140.0, 820.0, 180.0, 68.0), HIGH_WALL, LOW, B, PORCELAIN),
	]

	var waypoints: Array[Dictionary] = [
		MapSchema.make_waypoint("START", Vector2(2360.0, 380.0), HIGH, A, ["A_MID_S", "A_NE_TOP"]),
		MapSchema.make_waypoint("A_NE_TOP", Vector2(2040.0, 190.0), HIGH, A, ["START", "A_NW"]),
		MapSchema.make_waypoint("A_MID_S", Vector2(1440.0, 520.0), HIGH, A, ["START", "A_PAD"]),
		MapSchema.make_waypoint("A_NW", Vector2(640.0, 190.0), HIGH, A, ["A_NE_TOP", "A_PAD"]),
		MapSchema.make_waypoint("A_PAD", Vector2(640.0, 520.0), HIGH, A, ["A_MID_S", "A_NW", "B_SHELF"], GATE_ID),
		MapSchema.make_waypoint("B_SHELF", Vector2(640.0, 820.0), HIGH, B, ["A_PAD", "B_RAMP_LO"], GATE_ID),
		MapSchema.make_waypoint("B_RAMP_LO", Vector2(620.0, 1280.0), LOW, B, ["B_SHELF", "B_DOOR_W", "B_SW"]),
		MapSchema.make_waypoint("B_DOOR_W", Vector2(320.0, 1340.0), LOW, B, ["B_RAMP_LO", "B_SW"]),
		MapSchema.make_waypoint("B_SW", Vector2(620.0, 1660.0), LOW, B, ["B_RAMP_LO", "B_DOOR_W", "B_DOOR_S"]),
		MapSchema.make_waypoint("B_DOOR_S", Vector2(1440.0, 1660.0), LOW, B, ["B_SW", "B_SE"]),
		MapSchema.make_waypoint("B_SE", Vector2(2360.0, 1660.0), LOW, B, ["B_DOOR_S", "B_DOOR_E"]),
		MapSchema.make_waypoint("B_DOOR_E", Vector2(2620.0, 1480.0), LOW, B, ["B_SE", "B_EAST_N"]),
		MapSchema.make_waypoint("B_EAST_N", Vector2(2640.0, 756.0), LOW, B, ["B_DOOR_E", "B_RAMP_E"]),
		MapSchema.make_waypoint("B_RAMP_E", Vector2(2370.0, 756.0), LOW, B, ["B_EAST_N", "B_TOP_DECK"]),
		MapSchema.make_waypoint("B_TOP_DECK", Vector2(2370.0, 1180.0), HIGH, B, ["B_RAMP_E"]),
	]

	# 3 扇门分散在西/南/东三向（全部在 z=0 盆环边沿，彻底告别北墙横排！）
	var door_slots: Array[Dictionary] = [
		{"pos": Vector2(320.0, 1340.0), "z": LOW, "zone": B, "badge": "LEFT ROLL"},
		{"pos": Vector2(1440.0, 1660.0), "z": LOW, "zone": B, "badge": "FRONT RIM"},
		{"pos": Vector2(2620.0, 1480.0), "z": LOW, "zone": B, "badge": "RIGHT ROLL"},
	]

	# 东高台上的 FLUSH! 手动双键大冲水按阀 + 偏右大旋涡吸力
	var env_zones: Array[Dictionary] = [{
		"kind": "vortex",
		"center": DRAIN.get_center(),
		"pull_r": 780.0,
		"hole_r": 340.0,
		"btn_pos": Vector2(2370.0, 1180.0),
		"btn_r": 64.0,
	}]
	var springs: Array[Dictionary] = [
		{"pos": Vector2(1880.0, 500.0), "radius": 34.0, "bounce": 0.0},
		{"pos": Vector2(960.0, 1180.0), "radius": 34.0, "bounce": 0.0},
		{"pos": Vector2(1560.0, 880.0), "radius": 34.0, "bounce": 0.0},
		{"pos": Vector2(2040.0, 1580.0), "radius": 34.0, "bounce": 0.0},
	]
	var spawn := Vector2(2360.0, 380.0)
	var safe_a: Array[Vector2] = [spawn, Vector2(1440.0, 520.0), Vector2(640.0, 520.0), Vector2(640.0, 240.0)]
	var safe_b: Array[Vector2] = [Vector2(640.0, 820.0), Vector2(620.0, 1280.0), Vector2(620.0, 1660.0), Vector2(2360.0, 1660.0), Vector2(2370.0, 1180.0)]
	return {
		"id": "toilet_drain_v2",
		"theme_id": MapCatalog.ThemeId.TOILET,
		"name": "GIANT TOILET",
		"act": "TOP TO BOTTOM · REVERSE FLUSH",
		"tip": "BREACH WEST VALVE · HIT FLUSH ON EAST DECK!",
		"bounds_kind": "rect",
		"bounds_rect": OUTER_RECT,
		"zones": {
			A: {"rect": TANK_RECT, "safe_points": safe_a},
			B: {"rect": BOWL_RECT, "safe_points": safe_b},
		},
		"surfaces": surfaces,
		"walls": walls,
		"gates": gates,
		"waypoints": waypoints,
		"springs": springs,
		"spikes": [],
		"env_zones": env_zones,
		"special_pads": [],
		"lock_pos": Vector2(1560.0, 880.0),
		"lock_z": LOW,
		"lock_zone": B,
		"loot_positions": [
			Vector2(1020.0, 280.0),
			Vector2(2370.0, 1020.0),
			Vector2(980.0, 1620.0),
		],
		"door_slots": door_slots,
		"player_spawn": spawn,
		"ghost_spawns_a": [
			Vector2(640.0, 240.0),
			Vector2(640.0, 520.0),
			Vector2(1020.0, 260.0),
			Vector2(1440.0, 520.0),
		],
		"ghost_spawns_b": [
			Vector2(620.0, 1280.0),
			Vector2(1560.0, 880.0),
			Vector2(2360.0, 1660.0),
			Vector2(2620.0, 960.0),
		],
	}
