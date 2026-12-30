class_name ThemeClockTower
extends RefCounted

## 齿轮钟表塔 v2：「外环表盘 A → 西侧竖向发条闸 → 中央高台内岛 B → 三角分布三门（XII / IV / VIII）」
## 彻底打破南北横切模板：玩家出生在西南外环，绕怀表外圈兜圈拉扯，经西侧竖闸杀入中央发条堡垒决战。

const OUTER_RECT := Rect2(160.0, 100.0, 2560.0, 1720.0)
const ISLAND_RECT := Rect2(820.0, 460.0, 1240.0, 1000.0)
const CENTER := Vector2(1440.0, 960.0)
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
	# 1. 基础底板：外环低层表盘 (z=0) + 西侧竖闸前高台 (z=32) + 中央发条堡垒内岛 (z=32)
	var surfaces: Array[Dictionary] = [
		MapSchema.make_surface(OUTER_RECT, FLOOR, A, LOW, LOW, "y", false, "clock_dial", "OUTER RING"),
		# 西侧竖闸前高台（承接南北两条外环斜坡，平滑接入中央内岛！）
		MapSchema.make_surface(Rect2(360.0, 760.0, 460.0, 400.0), FLOOR, A, HIGH, HIGH, "y", false, "clock_brass", "GATE DECK"),
		# 东南翼跳岛高台（踩 WIND UP! 可直飞跳过钟摆深坑抢武器球！）
		MapSchema.make_surface(Rect2(2160.0, 780.0, 340.0, 360.0), FLOOR, A, HIGH, HIGH, "x", false, "clock_brass", "EAST DECK"),
		# 中央发条内岛（Zone B，四面被外环包围！）
		MapSchema.make_surface(ISLAND_RECT, FLOOR, B, HIGH, HIGH, "y", false, "clock_island", "CORE SANCTUM"),
	]

	# 2. 外环斜坡（南北不对称接入西闸高台；东高台也可走缓坡往返）
	surfaces.append(MapSchema.make_surface(Rect2(400.0, 1160.0, 260.0, 200.0), SLOPE, A, HIGH, LOW, "y", false, "clock_ramp", "SW RAMP"))
	surfaces.append(MapSchema.make_surface(Rect2(400.0, 560.0, 260.0, 200.0), SLOPE, A, LOW, HIGH, "y", false, "clock_ramp", "NW RAMP"))
	surfaces.append(MapSchema.make_surface(Rect2(2220.0, 1140.0, 220.0, 200.0), SLOPE, A, HIGH, LOW, "y", false, "clock_ramp"))

	# 3. 四角弧形表盘深坑 PIT + 东/北/南钟摆深坑（塑造圆表盘剪影与绕环坠坑杀鬼爽点）
	surfaces.append(MapSchema.make_surface(Rect2(160.0, 100.0, 280.0, 260.0), PIT, A, -64.0, -64.0, "y", false, "clock_pit"))
	surfaces.append(MapSchema.make_surface(Rect2(2440.0, 100.0, 280.0, 260.0), PIT, A, -64.0, -64.0, "y", false, "clock_pit"))
	surfaces.append(MapSchema.make_surface(Rect2(160.0, 1560.0, 280.0, 260.0), PIT, A, -64.0, -64.0, "y", false, "clock_pit"))
	surfaces.append(MapSchema.make_surface(Rect2(2440.0, 1560.0, 280.0, 260.0), PIT, A, -64.0, -64.0, "y", false, "clock_pit"))
	# 南环与北环两处狭长钟摆深坑
	surfaces.append(MapSchema.make_surface(Rect2(1280.0, 1560.0, 320.0, 150.0), PIT, A, -64.0, -64.0, "y", false, "clock_pit"))
	surfaces.append(MapSchema.make_surface(Rect2(1280.0, 210.0, 320.0, 150.0), PIT, A, -64.0, -64.0, "y", false, "clock_pit"))
	# 内岛内部两处小齿轮井 PIT（整点钟波可把内岛鬼直接震进去 PIT KO！）
	surfaces.append(MapSchema.make_surface(Rect2(1020.0, 660.0, 150.0, 150.0), PIT, B, -64.0, -64.0, "y", false, "clock_pit"))
	surfaces.append(MapSchema.make_surface(Rect2(1710.0, 660.0, 150.0, 150.0), PIT, B, -64.0, -64.0, "y", false, "clock_pit"))

	# 4. 围死中央内岛的黄铜堡垒高墙（只在西侧 y=840..1080 留竖向闸口！）
	var gate_rect := Rect2(788.0, 840.0, 64.0, 240.0)
	var gates: Array[Dictionary] = [
		MapSchema.make_gate(GATE_ID, gate_rect, A, B, Vector2(640.0, 960.0), 46.0, 9.0, "CORE GATE"),
	]
	var walls: Array[Dictionary] = [
		# 北墙 & 南墙 & 东墙（全程密封严防绕闸）
		MapSchema.make_wall(Rect2(788.0, 428.0, 1304.0, 64.0), HIGH_WALL, HIGH, B, "clock_brass"),
		MapSchema.make_wall(Rect2(788.0, 1428.0, 1304.0, 64.0), HIGH_WALL, HIGH, B, "clock_brass"),
		MapSchema.make_wall(Rect2(2028.0, 428.0, 64.0, 1064.0), HIGH_WALL, HIGH, B, "clock_brass"),
		# 西墙上下两段（中间留 240px 挂竖向 GATE_MID！）
		MapSchema.make_wall(Rect2(788.0, 492.0, 64.0, 348.0), HIGH_WALL, HIGH, A, "clock_brass"),
		MapSchema.make_wall(Rect2(788.0, 1080.0, 64.0, 348.0), HIGH_WALL, HIGH, A, "clock_brass"),
		# 外环 4 座旋转黄铜齿轮掩体柱（彩色 hue 彩虹融墙！）
		MapSchema.make_wall(Rect2(960.0, 1580.0, 132.0, 132.0), LOW_WALL, LOW, A, "clock_gear"),
		MapSchema.make_wall(Rect2(1788.0, 1580.0, 132.0, 132.0), LOW_WALL, LOW, A, "clock_gear"),
		MapSchema.make_wall(Rect2(960.0, 220.0, 132.0, 132.0), LOW_WALL, LOW, A, "clock_gear"),
		MapSchema.make_wall(Rect2(1788.0, 220.0, 132.0, 132.0), LOW_WALL, LOW, A, "clock_gear"),
		# 内岛 2 座黄铜齿轮高墙柱（挡巴雷特射线 + 内岛融墙伏击！）
		MapSchema.make_wall(Rect2(1150.0, 1080.0, 132.0, 132.0), HIGH_WALL, HIGH, B, "clock_gear"),
		MapSchema.make_wall(Rect2(1598.0, 1080.0, 132.0, 132.0), HIGH_WALL, HIGH, B, "clock_gear"),
	]

	# 5. 外环 + 竖闸 + 内岛全连通静态路点图
	var waypoints: Array[Dictionary] = [
		MapSchema.make_waypoint("OUT_SW", Vector2(530.0, 1480.0), LOW, A, ["RAMP_S_LO", "OUT_S_W"]),
		MapSchema.make_waypoint("RAMP_S_LO", Vector2(530.0, 1380.0), LOW, A, ["OUT_SW", "GATE_DECK"]),
		MapSchema.make_waypoint("RAMP_N_LO", Vector2(530.0, 520.0), LOW, A, ["OUT_NW", "GATE_DECK"]),
		MapSchema.make_waypoint("OUT_NW", Vector2(530.0, 380.0), LOW, A, ["RAMP_N_LO", "OUT_N_W"]),
		MapSchema.make_waypoint("OUT_N_W", Vector2(820.0, 160.0), LOW, A, ["OUT_NW", "OUT_N_MID"]),
		MapSchema.make_waypoint("OUT_N_MID", Vector2(1440.0, 160.0), LOW, A, ["OUT_N_W", "OUT_N_E"]),
		MapSchema.make_waypoint("OUT_N_E", Vector2(2060.0, 160.0), LOW, A, ["OUT_N_MID", "OUT_NE"]),
		MapSchema.make_waypoint("OUT_NE", Vector2(2320.0, 420.0), LOW, A, ["OUT_N_E", "OUT_E_N"]),
		MapSchema.make_waypoint("OUT_E_N", Vector2(2580.0, 480.0), LOW, A, ["OUT_NE", "OUT_E_S"]),
		MapSchema.make_waypoint("OUT_E_S", Vector2(2580.0, 1440.0), LOW, A, ["OUT_E_N", "OUT_SE"]),
		MapSchema.make_waypoint("OUT_SE", Vector2(2320.0, 1500.0), LOW, A, ["OUT_E_S", "OUT_S_E"]),
		MapSchema.make_waypoint("OUT_S_E", Vector2(2060.0, 1760.0), LOW, A, ["OUT_SE", "OUT_S_MID"]),
		MapSchema.make_waypoint("OUT_S_MID", Vector2(1440.0, 1760.0), LOW, A, ["OUT_S_E", "OUT_S_W"]),
		MapSchema.make_waypoint("OUT_S_W", Vector2(820.0, 1760.0), LOW, A, ["OUT_S_MID", "OUT_SW"]),
		MapSchema.make_waypoint("GATE_DECK", Vector2(640.0, 960.0), HIGH, A, ["RAMP_S_LO", "RAMP_N_LO", "IN_GATE"]),
		MapSchema.make_waypoint("IN_GATE", Vector2(960.0, 960.0), HIGH, B, ["GATE_DECK", "IN_CORE", "IN_VIII"], GATE_ID),
		MapSchema.make_waypoint("IN_CORE", Vector2(1440.0, 960.0), HIGH, B, ["IN_GATE", "IN_XII", "IN_S_MID"]),
		MapSchema.make_waypoint("IN_S_MID", Vector2(1440.0, 1290.0), HIGH, B, ["IN_CORE", "IN_VIII", "IN_IV"]),
		MapSchema.make_waypoint("IN_XII", Vector2(1440.0, 620.0), HIGH, B, ["IN_CORE"]),
		MapSchema.make_waypoint("IN_VIII", Vector2(980.0, 1290.0), HIGH, B, ["IN_GATE", "IN_S_MID"]),
		MapSchema.make_waypoint("IN_IV", Vector2(1900.0, 1290.0), HIGH, B, ["IN_S_MID"]),
	]

	# 6. 三角形三向分散出口门（XII 正北 / VIII 左下 / IV 右下，彻底告别北沿横排！）
	var door_slots: Array[Dictionary] = [
		{"pos": Vector2(1440.0, 620.0), "z": HIGH, "zone": B, "badge": "XII"},
		{"pos": Vector2(980.0, 1290.0), "z": HIGH, "zone": B, "badge": "VIII"},
		{"pos": Vector2(1900.0, 1290.0), "z": HIGH, "zone": B, "badge": "IV"},
	]

	# 7. 专属跳板：外环西南→西闸捷径 + 东南→东台抢宝跳板
	var special_pads: Array[Dictionary] = [
		{
			"id": "WIND_EAST",
			"rect": Rect2(2220.0, 1380.0, 220.0, 92.0),
			"dir": Vector2.UP,
			"z_vel": 680.0,
			"boost": 520.0,
			"sfx": "click",
			"label": "WIND UP!",
			"style": "clock_gear",
		},
	]
	var springs: Array[Dictionary] = [
		{"pos": Vector2(260.0, 960.0), "radius": 34.0, "bounce": 0.0},
		{"pos": Vector2(1440.0, 1460.0 + 300.0), "radius": 34.0, "bounce": 0.0},
		{"pos": Vector2(1440.0, 160.0), "radius": 34.0, "bounce": 0.0},
		{"pos": Vector2(1440.0, 1260.0), "radius": 34.0, "bounce": 0.0},
	]
	var spikes: Array[Dictionary] = [
		{"pos": Vector2(820.0, 1460.0), "radius": 24.0},
		{"pos": Vector2(2060.0, 460.0), "radius": 24.0},
		{"pos": Vector2(1440.0, 820.0), "radius": 24.0},
	]

	# 玩家出生在东南外环（补齐五图东南/西南/西北/东北/正南五个完全不同出发方位！）
	var spawn := Vector2(2320.0, 1500.0)
	var safe_a: Array[Vector2] = [
		spawn,
		Vector2(640.0, 960.0),
		Vector2(530.0, 400.0),
		Vector2(2320.0, 420.0),
		Vector2(2580.0, 960.0),
		Vector2(530.0, 1480.0),
	]
	var safe_b: Array[Vector2] = [
		Vector2(960.0, 960.0),
		Vector2(1440.0, 960.0),
		Vector2(1440.0, 740.0),
		Vector2(980.0, 1260.0),
		Vector2(1900.0, 1260.0),
	]
	return {
		"id": "clock_tower_v2",
		"theme_id": MapCatalog.ThemeId.CLOCK,
		"name": "CLOCKWORK TOWER",
		"act": "CIRCLE THE DIAL · BREACH THE WEST GATE",
		"tip": "RIDE THE OUTER RING · CHIME KNOCKS GHOSTS INTO PITS!",
		"bounds_kind": "rect",
		"bounds_rect": OUTER_RECT,
		"zones": {
			A: {"rect": OUTER_RECT, "safe_points": safe_a},
			B: {"rect": ISLAND_RECT, "safe_points": safe_b},
		},
		"surfaces": surfaces,
		"walls": walls,
		"gates": gates,
		"waypoints": waypoints,
		"springs": springs,
		"spikes": spikes,
		"lock_pos": Vector2(1440.0, 960.0),
		"lock_z": HIGH,
		"lock_zone": B,
		"loot_positions": [
			Vector2(2330.0, 960.0), # 东高台悬赏武器球！
			Vector2(1440.0, 760.0),
			Vector2(1440.0, 1180.0),
		],
		"door_slots": door_slots,
		"special_pads": special_pads,
		"player_spawn": spawn,
		"ghost_spawns_a": [
			Vector2(2320.0, 420.0),
			Vector2(530.0, 1480.0),
			Vector2(1440.0, 160.0),
			Vector2(530.0, 400.0),
		],
		"ghost_spawns_b": [
			Vector2(1440.0, 660.0),
			Vector2(1880.0, 960.0),
			Vector2(1020.0, 1260.0),
			Vector2(1860.0, 1260.0),
		],
		"clock_chime": true,
		"env_zones": [{
			"kind": "clock_core",
			"center": CENTER,
			"radius": 240.0,
			"hour_len": 520.0,
			"min_len": 820.0,
		}],
	}
