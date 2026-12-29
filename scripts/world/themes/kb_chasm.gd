class_name ThemeKbChasm
extends RefCounted

## 垂直标杆样板地图：「键盘断谷 (KB_CHASM)」
## 结构：起（南沿 SPACEBAR 起跳台）→ 承（180px 主板断谷 + 左右无装备宽坡 + 中央 RGB 奖台）
##      → 转（单向永久内闸 GATE_MID + Zone B 高台机械轴战场与侧翼深坑）→ 合（北岸 3 扇同层 z=32 传送门）
## 所有坐标均为世界坐标，严禁与实体或渲染硬编码脱节。

const OUTER_RECT := Rect2(120.0, 190.0, 2640.0, 1540.0)
const CHASM_Y_TOP := 1250.0
const CHASM_Y_BOT := 1430.0
const GATE_ID := "GATE_MID"


static func build_layout() -> Dictionary:
	var surfaces: Array[Dictionary] = []
	var walls: Array[Dictionary] = []
	var gates: Array[Dictionary] = []
	var waypoints: Array[Dictionary] = []
	var springs: Array[Dictionary] = []
	var spikes: Array[Dictionary] = []
	var door_slots: Array[Dictionary] = []
	var special_pads: Array[Dictionary] = []
	var mimic_props: Array[Dictionary] = []

	# 1. 基础底板：Zone A 南低层 (z=0) 与 Zone B 北高台 (z=32)
	surfaces.append(MapSchema.make_surface(
		Rect2(120.0, 940.0, 2640.0, 790.0),
		MapSchema.SurfaceKind.FLOOR,
		MapSchema.ZoneId.ZONE_A,
		MapSchema.ELEV_LOW,
		MapSchema.ELEV_LOW,
		"y",
		false,
		"pcb_deck",
		"START VALLEY"
	))
	surfaces.append(MapSchema.make_surface(
		Rect2(120.0, 190.0, 2640.0, 750.0),
		MapSchema.SurfaceKind.FLOOR,
		MapSchema.ZoneId.ZONE_B,
		MapSchema.ELEV_HIGH,
		MapSchema.ELEV_HIGH,
		"y",
		false,
		"high_deck",
		"UPPER DECK"
	))

	# 2. 北岸前坪高台 (Zone A 北侧 z=32，衔接 GATE_MID，形成清晰双层悬崖)
	surfaces.append(MapSchema.make_surface(
		Rect2(120.0, 940.0, 2640.0, 310.0),
		MapSchema.SurfaceKind.FLOOR,
		MapSchema.ZoneId.ZONE_A,
		MapSchema.ELEV_HIGH,
		MapSchema.ELEV_HIGH,
		"y",
		false,
		"high_deck",
		"RGB RIDGE"
	))

	# 3. 主板断谷深渊（PIT：横贯中间，左右各留 260px 宽斜坡常通！）
	surfaces.append(MapSchema.make_surface(
		Rect2(420.0, CHASM_Y_TOP, 2040.0, CHASM_Y_BOT - CHASM_Y_TOP),
		MapSchema.SurfaceKind.PIT,
		MapSchema.ZoneId.ZONE_A,
		-64.0,
		-64.0,
		"y",
		false,
		"pcb_chasm",
		"CHASM"
	))

	# 4. 两侧无装备常通线性斜坡（从南低层 z=0 顺滑升至北岸 z=32！）
	surfaces.append(MapSchema.make_surface(
		Rect2(140.0, CHASM_Y_TOP, 280.0, 230.0),
		MapSchema.SurfaceKind.SLOPE,
		MapSchema.ZoneId.ZONE_A,
		MapSchema.ELEV_HIGH,
		MapSchema.ELEV_LOW,
		"y",
		false,
		"key_ramp",
		"WEST RAMP"
	))
	surfaces.append(MapSchema.make_surface(
		Rect2(2460.0, CHASM_Y_TOP, 280.0, 230.0),
		MapSchema.SurfaceKind.SLOPE,
		MapSchema.ZoneId.ZONE_A,
		MapSchema.ELEV_HIGH,
		MapSchema.ELEV_LOW,
		"y",
		false,
		"key_ramp",
		"EAST RAMP"
	))

	# 5. Zone B 凹陷键帽盆地（两处 z=0 下沉槽 + 左右宽斜坡，制造立体高低差拉扯！）
	surfaces.append(MapSchema.make_surface(
		Rect2(520.0, 480.0, 560.0, 280.0),
		MapSchema.SurfaceKind.FLOOR,
		MapSchema.ZoneId.ZONE_B,
		MapSchema.ELEV_LOW,
		MapSchema.ELEV_LOW,
		"x",
		false,
		"well_deck",
		""
	))
	surfaces.append(MapSchema.make_surface(
		Rect2(400.0, 520.0, 120.0, 200.0),
		MapSchema.SurfaceKind.SLOPE,
		MapSchema.ZoneId.ZONE_B,
		MapSchema.ELEV_HIGH,
		MapSchema.ELEV_LOW,
		"x",
		false,
		"key_ramp",
		""
	))
	surfaces.append(MapSchema.make_surface(
		Rect2(1080.0, 520.0, 120.0, 200.0),
		MapSchema.SurfaceKind.SLOPE,
		MapSchema.ZoneId.ZONE_B,
		MapSchema.ELEV_LOW,
		MapSchema.ELEV_HIGH,
		"x",
		false,
		"key_ramp",
		""
	))
	surfaces.append(MapSchema.make_surface(
		Rect2(1800.0, 520.0, 560.0, 240.0),
		MapSchema.SurfaceKind.FLOOR,
		MapSchema.ZoneId.ZONE_B,
		MapSchema.ELEV_LOW,
		MapSchema.ELEV_LOW,
		"x",
		false,
		"well_deck",
		""
	))
	surfaces.append(MapSchema.make_surface(
		Rect2(1680.0, 540.0, 120.0, 180.0),
		MapSchema.SurfaceKind.SLOPE,
		MapSchema.ZoneId.ZONE_B,
		MapSchema.ELEV_HIGH,
		MapSchema.ELEV_LOW,
		"x",
		false,
		"key_ramp",
		""
	))
	surfaces.append(MapSchema.make_surface(
		Rect2(2360.0, 540.0, 120.0, 180.0),
		MapSchema.SurfaceKind.SLOPE,
		MapSchema.ZoneId.ZONE_B,
		MapSchema.ELEV_LOW,
		MapSchema.ELEV_HIGH,
		"x",
		false,
		"key_ramp",
		""
	))

	# Zone B 两侧小型杀鬼深坑（平底锅可把追兵直接拍下去 PIT KO！）
	surfaces.append(MapSchema.make_surface(
		Rect2(720.0, 310.0, 220.0, 120.0),
		MapSchema.SurfaceKind.PIT,
		MapSchema.ZoneId.ZONE_B,
		-64.0,
		-64.0,
		"x",
		false,
		"pcb_chasm",
		"PIT"
	))
	surfaces.append(MapSchema.make_surface(
		Rect2(1940.0, 310.0, 220.0, 120.0),
		MapSchema.SurfaceKind.PIT,
		MapSchema.ZoneId.ZONE_B,
		-64.0,
		-64.0,
		"x",
		false,
		"pcb_chasm",
		"PIT"
	))

	# 6. 高墙（HIGH_WALL：全程挡死人鬼与巴雷特射线）分隔 Zone A 与 Zone B
	walls.append(MapSchema.make_wall(Rect2(120.0, 890.0, 1100.0, 62.0), MapSchema.WallKind.HIGH_WALL, MapSchema.ELEV_HIGH, MapSchema.ZoneId.ZONE_A, "kb_frame"))
	walls.append(MapSchema.make_wall(Rect2(1660.0, 890.0, 1100.0, 62.0), MapSchema.WallKind.HIGH_WALL, MapSchema.ELEV_HIGH, MapSchema.ZoneId.ZONE_A, "kb_frame"))
	# Zone B 中部两根高墙掩体柱（挡巴雷特射线，制造绕柱拉扯！）
	walls.append(MapSchema.make_wall(Rect2(1210.0, 470.0, 74.0, 160.0), MapSchema.WallKind.HIGH_WALL, MapSchema.ELEV_HIGH, MapSchema.ZoneId.ZONE_B, "kb_frame"))
	walls.append(MapSchema.make_wall(Rect2(1596.0, 470.0, 74.0, 160.0), MapSchema.WallKind.HIGH_WALL, MapSchema.ELEV_HIGH, MapSchema.ZoneId.ZONE_B, "kb_frame"))

	# 7. 矮障（LOW_WALL：height=18px，起跳可越过秀走位！）
	walls.append(MapSchema.make_wall(Rect2(720.0, 1520.0, 180.0, 56.0), MapSchema.WallKind.LOW_WALL, MapSchema.ELEV_LOW, MapSchema.ZoneId.ZONE_A, "switch_cap"))
	walls.append(MapSchema.make_wall(Rect2(1980.0, 1520.0, 180.0, 56.0), MapSchema.WallKind.LOW_WALL, MapSchema.ELEV_LOW, MapSchema.ZoneId.ZONE_A, "switch_cap"))
	walls.append(MapSchema.make_wall(Rect2(700.0, 1060.0, 160.0, 54.0), MapSchema.WallKind.LOW_WALL, MapSchema.ELEV_HIGH, MapSchema.ZoneId.ZONE_A, "switch_cap"))
	walls.append(MapSchema.make_wall(Rect2(2020.0, 1060.0, 160.0, 54.0), MapSchema.WallKind.LOW_WALL, MapSchema.ELEV_HIGH, MapSchema.ZoneId.ZONE_A, "switch_cap"))
	walls.append(MapSchema.make_wall(Rect2(720.0, 590.0, 160.0, 56.0), MapSchema.WallKind.LOW_WALL, MapSchema.ELEV_LOW, MapSchema.ZoneId.ZONE_B, "switch_cap"))
	walls.append(MapSchema.make_wall(Rect2(2000.0, 590.0, 160.0, 56.0), MapSchema.WallKind.LOW_WALL, MapSchema.ELEV_LOW, MapSchema.ZoneId.ZONE_B, "switch_cap"))

	# 8. 单向永久内闸 GATE_MID（宽 440px，踩下北岸 RGB 踏板或 9s 超时永久开启！）
	gates.append(MapSchema.make_gate(
		GATE_ID,
		Rect2(1220.0, 890.0, 440.0, 62.0),
		MapSchema.ZoneId.ZONE_A,
		MapSchema.ZoneId.ZONE_B,
		Vector2(1440.0, 1100.0),
		46.0,
		9.0,
		"SPACE GATE"
	))

	# 9. 专属巧思踏板：SPACEBAR 超长定向飞越窄坑弹簧巨键！
	special_pads.append({
		"id": "SPACE_CHASM",
		"rect": Rect2(1040.0, 1465.0, 800.0, 112.0),
		"dir": Vector2.UP,
		"z_vel": 720.0,
		"boost": 560.0,
		"sfx": "click",
		"label": "SPACE!",
		"style": "spacebar",
	})
	# 左右两侧辅助返回跳板（方便从北高台也能潇洒跳回，但无装备走坡也通）
	springs.append({"pos": Vector2(1440.0, 1210.0), "radius": 34.0, "bounce": 0.0})
	springs.append({"pos": Vector2(560.0, 1120.0), "radius": 34.0, "bounce": 0.0})
	springs.append({"pos": Vector2(2320.0, 1120.0), "radius": 34.0, "bounce": 0.0})
	springs.append({"pos": Vector2(1440.0, 740.0), "radius": 34.0, "bounce": 0.0})

	spikes.append({"pos": Vector2(600.0, 1620.0), "radius": 24.0})
	spikes.append({"pos": Vector2(2280.0, 1620.0), "radius": 24.0})
	spikes.append({"pos": Vector2(1440.0, 620.0), "radius": 24.0})

	# 10. 静态路点图（绕开深坑与高墙，走东西斜坡，A→B 跨闸边标注 requires_gate）
	waypoints.append(MapSchema.make_waypoint("A_S_MID", Vector2(1440.0, 1620.0), 0.0, 0, ["A_S_W", "A_S_E"]))
	waypoints.append(MapSchema.make_waypoint("A_S_W", Vector2(280.0, 1580.0), 0.0, 0, ["A_S_MID", "A_RAMP_W"]))
	waypoints.append(MapSchema.make_waypoint("A_S_E", Vector2(2600.0, 1580.0), 0.0, 0, ["A_S_MID", "A_RAMP_E"]))
	waypoints.append(MapSchema.make_waypoint("A_RAMP_W", Vector2(280.0, 1120.0), 32.0, 0, ["A_S_W", "A_N_MID"]))
	waypoints.append(MapSchema.make_waypoint("A_RAMP_E", Vector2(2600.0, 1120.0), 32.0, 0, ["A_S_E", "A_N_MID"]))
	waypoints.append(MapSchema.make_waypoint("A_N_MID", Vector2(1440.0, 1080.0), 32.0, 0, ["A_RAMP_W", "A_RAMP_E", "B_GATE"], GATE_ID))
	waypoints.append(MapSchema.make_waypoint("B_GATE", Vector2(1440.0, 780.0), 32.0, 1, ["A_N_MID", "B_W_TOP", "B_E_TOP", "B_MID"], GATE_ID))
	waypoints.append(MapSchema.make_waypoint("B_MID", Vector2(1440.0, 460.0), 32.0, 1, ["B_GATE", "B_W_TOP", "B_E_TOP"]))
	waypoints.append(MapSchema.make_waypoint("B_W_TOP", Vector2(300.0, 490.0), 32.0, 1, ["B_GATE", "B_MID"]))
	waypoints.append(MapSchema.make_waypoint("B_E_TOP", Vector2(2580.0, 490.0), 32.0, 1, ["B_GATE", "B_MID"]))

	# 11. 出口门位（全部位于 Zone B 同层 z=32 高台，落地同层才触发！）
	door_slots.append({"pos": Vector2(300.0, 310.0), "z": MapSchema.ELEV_HIGH, "zone": MapSchema.ZoneId.ZONE_B, "badge": "ESC"})
	door_slots.append({"pos": Vector2(1440.0, 280.0), "z": MapSchema.ELEV_HIGH, "zone": MapSchema.ZoneId.ZONE_B, "badge": "F-ROW"})
	door_slots.append({"pos": Vector2(2580.0, 310.0), "z": MapSchema.ELEV_HIGH, "zone": MapSchema.ZoneId.ZONE_B, "badge": "ENTER"})

	# 12. 可冲刺附着并调色融体的主题道具（拉近出生点，一眼看见并轻松右键/SHIFT 吸附！）
	mimic_props.append(MapSchema.make_mimic_prop("KEY_ESC_A", Vector2(1245.0, 1625.0), MapSchema.ELEV_LOW, MapSchema.ZoneId.ZONE_A, Vector2(68.0, 56.0), "keycap", Color("#ff5b6e"), "BLEND"))
	mimic_props.append(MapSchema.make_mimic_prop("KEY_WASD_A", Vector2(1635.0, 1625.0), MapSchema.ELEV_LOW, MapSchema.ZoneId.ZONE_A, Vector2(68.0, 56.0), "keycap", Color("#4be3ff"), "BLEND"))
	mimic_props.append(MapSchema.make_mimic_prop("KEY_RGB_L", Vector2(980.0, 1140.0), MapSchema.ELEV_HIGH, MapSchema.ZoneId.ZONE_A, Vector2(64.0, 52.0), "keycap", Color("#ff9e3d"), "BLEND"))
	mimic_props.append(MapSchema.make_mimic_prop("KEY_RGB_R", Vector2(1900.0, 1140.0), MapSchema.ELEV_HIGH, MapSchema.ZoneId.ZONE_A, Vector2(60.0, 52.0), "switch", Color("#55f0b6"), "BLEND"))
	mimic_props.append(MapSchema.make_mimic_prop("KEY_VIO_B", Vector2(1040.0, 390.0), MapSchema.ELEV_HIGH, MapSchema.ZoneId.ZONE_B, Vector2(64.0, 52.0), "keycap", Color("#b56bff"), "BLEND"))
	mimic_props.append(MapSchema.make_mimic_prop("KEY_GLD_B", Vector2(1840.0, 390.0), MapSchema.ELEV_HIGH, MapSchema.ZoneId.ZONE_B, Vector2(60.0, 52.0), "switch", Color("#ffd859"), "BLEND"))

	return {
		"id": "kb_chasm_v1",
		"theme_id": MapCatalog.ThemeId.KEYBOARD,
		"name": "KB CHASM",
		"act": "DASH INTO KEYCAPS TO BLEND · NO AUTO-OPEN!",
		"tip": "HIT KEY OR KO ALL GHOSTS TO UNLOCK!",
		"bounds_kind": "rect",
		"bounds_rect": OUTER_RECT,
		"zones": {
			MapSchema.ZoneId.ZONE_A: {
				"rect": Rect2(120.0, 940.0, 2640.0, 790.0),
				"safe_points": [
					Vector2(1440.0, 1650.0),
					Vector2(280.0, 1580.0),
					Vector2(2600.0, 1580.0),
					Vector2(1440.0, 1140.0),
					Vector2(980.0, 1100.0),
					Vector2(1900.0, 1100.0),
				],
			},
			MapSchema.ZoneId.ZONE_B: {
				"rect": Rect2(120.0, 190.0, 2640.0, 750.0),
				"safe_points": [
					Vector2(1440.0, 760.0),
					Vector2(300.0, 560.0),
					Vector2(2580.0, 560.0),
					Vector2(1440.0, 440.0),
					Vector2(800.0, 640.0),
					Vector2(2080.0, 640.0),
				],
			},
		},
		"surfaces": surfaces,
		"walls": walls,
		"gates": gates,
		"waypoints": waypoints,
		"springs": springs,
		"spikes": spikes,
		"lock_pos": Vector2(1440.0, 450.0),
		"lock_z": MapSchema.ELEV_HIGH,
		"lock_zone": MapSchema.ZoneId.ZONE_B,
		"loot_positions": [
			Vector2(1260.0, 1110.0), # 对岸 RGB 悬赏武器球，避开踏板与电路连线！
			Vector2(620.0, 620.0),
			Vector2(2260.0, 620.0),
		],
		"door_slots": door_slots,
		"special_pads": special_pads,
		"mimic_props": mimic_props,
		"player_spawn": Vector2(1440.0, 1650.0),
		"ghost_spawns_a": [
			Vector2(280.0, 1120.0),
			Vector2(2600.0, 1120.0),
			Vector2(960.0, 1040.0),
			Vector2(1920.0, 1040.0),
		],
		"ghost_spawns_b": [
			Vector2(300.0, 460.0),
			Vector2(2580.0, 460.0),
			Vector2(1440.0, 390.0),
			Vector2(1020.0, 460.0),
		],
	}
