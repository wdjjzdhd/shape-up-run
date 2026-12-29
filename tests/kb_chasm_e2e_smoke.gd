extends SceneTree

## 非平面垂直样板地图（KB_CHASM）物理、闸门、断谷、终局与门机制端到端断言。

func _init() -> void:
	call_deferred("_run_checks")

func _run_checks() -> void:
	var scene: PackedScene = load("res://scenes/main.tscn")
	assert(scene != null, "main.tscn 加载失败")
	var main: MainGame = scene.instantiate()
	root.add_child(main)
	await process_frame

	# 1. 首房为 KB_CHASM 且物理已绑定
	main._start_new_run(false)
	var rv := main._room_view
	var ph := rv.physics
	assert(rv.is_using_nonplanar(), "首房应启用 WorldPhysics 非平面布局")
	assert(str(rv.current_layout.get("id", "")) == "kb_chasm_v1", "首房布局应为 kb_chasm_v1")
	assert(not bool(rv.open_gates.get(ThemeKbChasm.GATE_ID, true)), "开局内闸 GATE_MID 应关闭")
	assert(not rv.zone_b_entered, "开局尚未进入 Zone B")

	# 2. 出生点安全 & 西侧宽斜坡无装备可达 z=32
	var sp := ph.sample(main._player.global_position, main._player.z_height)
	assert(bool(sp["supported"]) and not bool(sp["is_pit"]), "出生点应安全支撑")
	var p := Vector2(280.0, 1480.0)
	var pz := 0.0
	for _step in range(18):
		var nxt := p + Vector2(0.0, -18.0)
		var sw := ph.sweep(p, nxt, pz, GameConfig.PLAYER_RADIUS)
		p = sw["pos"] as Vector2
		pz = float(sw["surface_z"])
	assert(p.y < 1210.0 and is_equal_approx(pz, MapSchema.ELEV_HIGH), "无装备应可经西斜坡顺滑走上 z=32，实际 p=%s pz=%s" % [str(p), str(pz)])

	# 3. 高墙挡死巴雷特射线 & 关闭内闸阻挡
	assert(ph.is_line_blocked(Vector2(600.0, 1020.0), Vector2(600.0, 760.0)), "高墙应阻挡巴雷特直线")
	assert(ph.is_line_blocked(Vector2(1440.0, 1020.0), Vector2(1440.0, 760.0)), "关闭的 GATE_MID 应阻挡直线")
	var sw_gate := ph.sweep(Vector2(1440.0, 1000.0), Vector2(1440.0, 820.0), 32.0, GameConfig.PLAYER_RADIUS)
	assert(int(sw_gate["hit_kind"]) == MapSchema.HitKind.GATE_CLOSED, "关闭的内闸应阻挡扫掠移动")

	# 4. 玩家掉坑扣 1 HP 回本区安全点并清速度
	main._player.hp = 3
	main._player._invuln_timer = 0.0
	main._player.global_position = Vector2(1440.0, 1445.0)
	main._player.z_height = 0.0
	main._player.ground_z = 0.0
	main._player._spring_horiz_vel = Vector2(0.0, -520.0)
	main._player.update_player(0.05, rv.obstacles, rv.room_rect, rv)
	assert(main._player.hp == 2, "玩家掉进断谷应扣 1 HP，实际 hp=%d" % main._player.hp)
	assert(not bool(ph.sample(main._player.global_position, main._player.z_height)["is_pit"]), "落坑后应被安全送回非深坑处")

	# 5. A 区鬼拍入断谷：PIT KO 且禁分裂、只死一次
	main._clear_ghosts()
	var g_split := main._create_ghost_instance(Vector2(1440.0, 1220.0), GameConfig.GhostType.SPLITTER, false, 0.0, 0.0)
	g_split.z_height = 32.0
	g_split.ground_z = 32.0
	var kills_before := main._kills_total
	g_split.apply_knockback(Vector2(0.0, 760.0), true)
	for _i in range(25):
		if g_split.is_dead:
			break
		g_split.update_ghost(0.02, main._player, rv.room_rect, rv.obstacles, 1, rv)
	assert(g_split.is_dead, "分裂小鬼被拍进断谷应立即死亡")
	assert(main._kills_total == kills_before + 1, "坠坑应只计 1 次击杀且禁分裂，实际增加 %d" % (main._kills_total - kills_before))
	assert(main._get_alive_ghost_count() == 0, "坠坑击杀的分裂小鬼严禁分裂出新鬼")

	# 6. A 区清场只开内闸不开出口门；超时仍锁，达标才开
	assert(bool(rv.open_gates.get(ThemeKbChasm.GATE_ID, false)), "A 区清场应自动打开 GATE_MID")
	assert(not rv.doors_unlocked, "进入 Zone B 前不应直接解锁出口门")
	assert(not ph.is_line_blocked(Vector2(1440.0, 1020.0), Vector2(1440.0, 760.0)), "开闸后 GATE_MID 不应阻挡直线")
	rv.check_zone_and_gate_triggers(Vector2(1440.0, 780.0))
	assert(rv.zone_b_entered, "进入 Zone B 应标记 zone_b_entered")
	rv.update_room(15.0)
	assert(not rv.doors_unlocked, "取消自动保底后超时也不应自动解锁出口")
	assert(rv.unlock_all_doors(), "踩 KEY 锁板或清场应能解锁出口门")

	# 7. 鬼在 A 区通过路点绕过断谷
	var wp := ph.next_waypoint(Vector2(1440.0, 1620.0), Vector2(1440.0, 1080.0), GameConfig.GHOST_BASE_RADIUS)
	assert(wp.x < 600.0 or wp.x > 2280.0, "鬼在断谷南侧应通过东西斜坡路点绕行，实际 wp=%s" % str(wp))

	# 8. 终局 Bug 回归：第 14 房无 REST，第 15 房满编 4 鬼
	for _t in range(40):
		var choices := main._roll_door_choices(14)
		assert(not choices.has(GameConfig.DoorType.REST), "第 14 房严禁出现 REST 门")
	var boss_roster := main._build_room_ghost_roster(GameConfig.VICTORY_ROOM_COUNT, "rest", false)
	assert(boss_roster.size() == 4, "终局第 15 房应完整刷出 4 鬼，实际 %d" % boss_roster.size())

	# 9. 空中掠过出口门不触发切房
	rv.unlock_all_doors()
	var door0: Dictionary = rv.doors[0]
	main._player.global_position = door0["pos"] as Vector2
	main._player.ground_z = float(door0.get("z", 32.0))
	main._player.z_height = float(door0.get("z", 32.0)) + 28.0
	main._check_world_interactions()
	assert(main._room_number == 1, "空中擦过出口门不应触发切房")

	print("SMOKE_KB_CHASM_E2E_OK ramp=32 gate_mid=ok pit_ko_no_split=1 waypoint_detour=ok boss_4_ghosts=ok air_no_door=ok")
	quit(0)
