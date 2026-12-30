class_name ThemeManorMaze
extends RefCounted

## 鬼影宅邸 v2：「西 → 东 横向 S 型迷宫」
## 彻底打破南北横切：玩家出生在左上角西门厅，折返穿过书房/兵器廊三段隔墙走廊，
## 经偏南竖向哥特铁闸杀入东侧祭坛翼；3 扇出口门纵排分布于东墙（NE / EAST / CRYPT）。

const OUTER_RECT := Rect2(120.0, 100.0, 2640.0, 1720.0)
const SPLIT_X := 1440.0
const WEST_RECT := Rect2(120.0, 100.0, SPLIT_X - 120.0, 1720.0)
const EAST_RECT := Rect2(SPLIT_X, 100.0, OUTER_RECT.end.x - SPLIT_X, 1720.0)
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
	var surfaces: Array[Dictionary] = [
		# 西半低层迷宫大厅 (z=0) + 东半高台祭坛翼 (z=32)
		MapSchema.make_surface(WEST_RECT, FLOOR, A, LOW, LOW, "x", false, "manor_wood", "WEST FOYER"),
		MapSchema.make_surface(EAST_RECT, FLOOR, B, HIGH, HIGH, "x", false, "manor_stone", "EAST SANCTUM"),
		# 西南角高台闸前平台（承接横向宽坡，平滑衔接东侧竖向铁闸！）
		MapSchema.make_surface(Rect2(1060.0, 1140.0, 380.0, 440.0), FLOOR, A, HIGH, HIGH, "x", false, "manor_stone", "ALTAR STEP"),
		# 从西低层向东升上闸前高台的宽斜坡（axis="x", x=840 为 z=0, x=1060 为 z=32）
		MapSchema.make_surface(Rect2(840.0, 1180.0, 220.0, 360.0), SLOPE, A, LOW, HIGH, "x", false, STONE, "RAMP"),
		# 西翼书房北侧小凹陷墓穴井 PIT（避开 y=360 主通道，可拍鬼瞬杀！）
		MapSchema.make_surface(Rect2(620.0, 120.0, 190.0, 140.0), PIT, A, -64.0, -64.0, "y", false, "manor_pit"),
		# 西南转角墓穴井 PIT
		MapSchema.make_surface(Rect2(240.0, 1380.0, 220.0, 200.0), PIT, A, -64.0, -64.0, "y", false, "manor_pit"),
		# 东翼两处下沉 z=0 侧室槽 + 向东/北斜坡
		MapSchema.make_surface(Rect2(1740.0, 260.0, 380.0, 240.0), FLOOR, B, LOW, LOW, "x", false, "manor_wood"),
		MapSchema.make_surface(Rect2(2120.0, 280.0, 160.0, 200.0), SLOPE, B, LOW, HIGH, "x", false, STONE),
		# 东翼中央祭坛双深坑 PIT（围绕 KEY 锁板，适合融墙伏击拍鬼！）
		MapSchema.make_surface(Rect2(1780.0, 740.0, 200.0, 160.0), PIT, B, -64.0, -64.0, "y", false, "manor_pit"),
		MapSchema.make_surface(Rect2(1780.0, 1080.0, 200.0, 160.0), PIT, B, -64.0, -64.0, "y", false, "manor_pit"),
	]

	# 分界线 x=1440 全程高墙密封，只在偏南 y=1200..1460 开一扇竖向哥特铁闸！
	var gate_rect := Rect2(SPLIT_X - 32.0, 1200.0, 64.0, 260.0)
	var gates: Array[Dictionary] = [
		MapSchema.make_gate(GATE_ID, gate_rect, A, B, Vector2(1260.0, 1330.0), 46.0, 9.0, "CRYPT GATE"),
	]

	var walls: Array[Dictionary] = [
		# 竖向分界高墙上下两段（严防绕闸）
		MapSchema.make_wall(Rect2(gate_rect.position.x, 100.0, 64.0, 1100.0), HIGH_WALL, HIGH, A, STONE),
		MapSchema.make_wall(Rect2(gate_rect.position.x, 1460.0, 64.0, 360.0), HIGH_WALL, HIGH, A, STONE),
		# 西翼 S 型折返迷宫隔墙（打造真实绕室动线：西北→右上→折回西南→向东冲闸！）
		MapSchema.make_wall(Rect2(120.0, 620.0, 960.0, 64.0), HIGH_WALL, LOW, A, STONE),
		MapSchema.make_wall(Rect2(500.0, 1040.0, 908.0, 64.0), HIGH_WALL, LOW, A, STONE),
		# 西翼矮石书架/兵器架（可起跳翻越或蓝紫 hue 融墙）
		MapSchema.make_wall(Rect2(980.0, 280.0, 80.0, 190.0), LOW_WALL, LOW, A, STONE),
		MapSchema.make_wall(Rect2(720.0, 780.0, 220.0, 64.0), LOW_WALL, LOW, A, STONE),
		# 东翼高墙石柱（挡巴雷特射线，形成纵排三门护卫走廊）
		MapSchema.make_wall(Rect2(2160.0, 620.0, 80.0, 220.0), HIGH_WALL, HIGH, B, STONE),
		MapSchema.make_wall(Rect2(2160.0, 1140.0, 80.0, 220.0), HIGH_WALL, HIGH, B, STONE),
	]

	var waypoints: Array[Dictionary] = [
		# 西翼 S 型折返主干
		MapSchema.make_waypoint("START", Vector2(320.0, 360.0), LOW, A, ["A_N_MID"]),
		MapSchema.make_waypoint("A_N_MID", Vector2(1220.0, 360.0), LOW, A, ["START", "A_NE_TURN"]),
		MapSchema.make_waypoint("A_NE_TURN", Vector2(1220.0, 860.0), LOW, A, ["A_N_MID", "A_MID_W"]),
		MapSchema.make_waypoint("A_MID_W", Vector2(300.0, 860.0), LOW, A, ["A_NE_TURN", "A_SW_CORN"]),
		MapSchema.make_waypoint("A_SW_CORN", Vector2(300.0, 1250.0), LOW, A, ["A_MID_W", "A_RAMP_LO"]),
		MapSchema.make_waypoint("A_RAMP_LO", Vector2(720.0, 1360.0), LOW, A, ["A_SW_CORN", "A_PAD"]),
		MapSchema.make_waypoint("A_PAD", Vector2(1260.0, 1330.0), HIGH, A, ["A_RAMP_LO", "B_GATE"], GATE_ID),
		# 东翼三岔纵廊
		MapSchema.make_waypoint("B_GATE", Vector2(1600.0, 1330.0), HIGH, B, ["A_PAD", "B_S_CORN", "B_LOCK"], GATE_ID),
		MapSchema.make_waypoint("B_S_CORN", Vector2(1600.0, 1580.0), HIGH, B, ["B_GATE", "B_DOOR_S"]),
		MapSchema.make_waypoint("B_LOCK", Vector2(1600.0, 990.0), HIGH, B, ["B_GATE", "B_N_HALL"]),
		MapSchema.make_waypoint("B_N_HALL", Vector2(1600.0, 560.0), HIGH, B, ["B_LOCK", "B_N_TURN"]),
		MapSchema.make_waypoint("B_N_TURN", Vector2(2380.0, 560.0), HIGH, B, ["B_N_HALL", "B_DOOR_N", "B_DOOR_M"]),
		MapSchema.make_waypoint("B_DOOR_N", Vector2(2560.0, 360.0), HIGH, B, ["B_N_TURN"]),
		MapSchema.make_waypoint("B_DOOR_M", Vector2(2560.0, 990.0), HIGH, B, ["B_N_TURN", "B_DOOR_S"]),
		MapSchema.make_waypoint("B_DOOR_S", Vector2(2560.0, 1580.0), HIGH, B, ["B_S_CORN", "B_DOOR_M"]),
	]

	# 东墙纵排三门（彻底告别北沿横排！）
	var door_slots: Array[Dictionary] = [
		{"pos": Vector2(2560.0, 360.0), "z": HIGH, "zone": B, "badge": "NE STUDY"},
		{"pos": Vector2(2560.0, 990.0), "z": HIGH, "zone": B, "badge": "EAST HALL"},
		{"pos": Vector2(2560.0, 1580.0), "z": HIGH, "zone": B, "badge": "CRYPT EXIT"},
	]

	var special_pads: Array[Dictionary] = [{
		"id": "FOYER_LEAP",
		"rect": Rect2(440.0, 440.0, 180.0, 82.0),
		"dir": Vector2.DOWN,
		"z_vel": 620.0,
		"boost": 460.0,
		"sfx": "spring",
		"label": "DROP!",
		"style": "manor_stone",
	}]
	# 西翼 S 廊两侧加速传送带（一条向上、一条向南引导折返！）
	var env_zones: Array[Dictionary] = [
		{"kind": "conveyor", "rect": Rect2(1130.0, 560.0, 180.0, 260.0), "force": Vector2(0.0, 240.0)},
		{"kind": "conveyor", "rect": Rect2(560.0, 1240.0, 220.0, 220.0), "force": Vector2(240.0, 0.0)},
	]
	var springs: Array[Dictionary] = [
		{"pos": Vector2(1240.0, 210.0), "radius": 34.0, "bounce": 0.0},
		{"pos": Vector2(240.0, 960.0), "radius": 34.0, "bounce": 0.0},
		{"pos": Vector2(2040.0, 990.0), "radius": 34.0, "bounce": 0.0},
	]
	var spikes: Array[Dictionary] = [
		{"pos": Vector2(880.0, 360.0), "radius": 24.0},
		{"pos": Vector2(620.0, 880.0), "radius": 24.0},
		{"pos": Vector2(1660.0, 820.0), "radius": 24.0},
		{"pos": Vector2(2360.0, 990.0), "radius": 24.0},
		{"pos": Vector2(1860.0, 1580.0), "radius": 24.0},
	]

	var spawn := Vector2(320.0, 360.0)
	var safe_a: Array[Vector2] = [spawn, Vector2(1220.0, 360.0), Vector2(1220.0, 860.0), Vector2(300.0, 860.0), Vector2(300.0, 1250.0), Vector2(1180.0, 1330.0)]
	var safe_b: Array[Vector2] = [Vector2(1600.0, 1330.0), Vector2(1600.0, 990.0), Vector2(1600.0, 560.0), Vector2(2380.0, 560.0), Vector2(2380.0, 1580.0)]
	return {
		"id": "manor_maze_v2",
		"theme_id": MapCatalog.ThemeId.MAZE,
		"name": "MANOR MAZE",
		"act": "WEST TO EAST · S-CURVE MANOR",
		"tip": "SNAKE THROUGH THE WING TO REACH THE EAST GATE!",
		"bounds_kind": "rect",
		"bounds_rect": OUTER_RECT,
		"zones": {
			A: {"rect": WEST_RECT, "safe_points": safe_a},
			B: {"rect": EAST_RECT, "safe_points": safe_b},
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
		"lock_pos": Vector2(2040.0, 990.0),
		"lock_z": HIGH,
		"lock_zone": B,
		"loot_positions": [
			Vector2(1220.0, 940.0),
			Vector2(1920.0, 380.0),
			Vector2(2040.0, 1580.0),
		],
		"door_slots": door_slots,
		"player_spawn": spawn,
		"ghost_spawns_a": [
			Vector2(1220.0, 360.0),
			Vector2(1220.0, 860.0),
			Vector2(300.0, 860.0),
			Vector2(720.0, 1360.0),
		],
		"ghost_spawns_b": [
			Vector2(1600.0, 560.0),
			Vector2(2380.0, 560.0),
			Vector2(1600.0, 1580.0),
			Vector2(2380.0, 1580.0),
		],
	}
