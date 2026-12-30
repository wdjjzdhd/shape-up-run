extends SceneTree

## 全 5 主题非平面立体地图、15 房防连撞编排、特色机关与融墙色分流端到端回归测试。

func _init() -> void:
	call_deferred("_run_checks")

func _run_checks() -> void:
	var scene: PackedScene = load("res://scenes/main.tscn")
	assert(scene != null, "main.tscn 加载失败")
	var main: MainGame = scene.instantiate()
	root.add_child(main)
	await process_frame

	# 1. RunPlan 15 房 + 无尽模式防连撞编排验证
	var rp := RunPlan.new()
	for s in range(10):
		rp.reset(1000 + s)
		assert(rp.get_theme_for_room(1) == MapCatalog.ThemeId.KEYBOARD, "第 1 房必须固定 KEYBOARD")
		var seq: Array[int] = []
		for r in range(1, 21):
			seq.append(rp.get_theme_for_room(r))
		for i in range(1, seq.size()):
			assert(seq[i] != seq[i - 1], "相邻两房(%d→%d)不应重复主题=%d (seed=%d)" % [i, i + 1, seq[i], 1000 + s])
		for act_idx in range(3):
			var seen := {}
			for offset in range(5):
				var t := seq[act_idx * 5 + offset]
				seen[t] = true
			assert(seen.size() == 5, "第 %d 幕必须完整覆盖 5 个主题" % (act_idx + 1))

	# 2. 遍历全部 5 个主题做物理、门锁、休息房、融墙色分流与特色机关检查
	var rv := main._room_view
	var ph := rv.physics
	var door_types: Array[int] = [GameConfig.DoorType.BARRETT, GameConfig.DoorType.SPRING, GameConfig.DoorType.MYSTERY]
	var hue_themes := 0
	var val_themes := 0

	var spawns: Array[Vector2] = []
	var door_centroids: Array[Vector2] = []
	for tid in MapCatalog.get_all_themes():
		rv.load_theme_layout(tid, "normal", door_types)
		assert(rv.is_using_nonplanar(), "主题 %d 应启用非平面物理" % tid)
		var p_spawn := rv.get_player_spawn_pos()
		spawns.append(p_spawn)
		var c := Vector2.ZERO
		for dr in rv.doors:
			c += dr["pos"] as Vector2
		door_centroids.append(c / float(rv.doors.size()))
		var ps := ph.sample(p_spawn)
		assert(bool(ps["supported"]) and not bool(ps["is_pit"]), "主题 %d 出生点必须安全" % tid)
		for gs in rv.current_layout.get("ghost_spawns_a", []):
			assert(p_spawn.distance_to(gs as Vector2) >= GameConfig.GHOST_SPAWN_MIN_DIST, "主题 %d Zone A 鬼出生点离玩家过近" % tid)
		assert(not bool(rv.open_gates.get("GATE_MID", true)), "主题 %d 开局 GATE_MID 应关闭" % tid)
		assert(not rv.doors_unlocked, "主题 %d 开局出口门应锁定" % tid)
		assert(rv.doors.size() == 3, "主题 %d 应有 3 扇出口门" % tid)

		# 验证融墙色分流（彩色主题至少 1 面墙走 hue，灰白/深暗主题走 value）
		var found_hue := false
		var found_val := false
		for wd in rv.current_layout.get("walls", []):
			var col := rv.get_wall_meld_color(wd as Dictionary, Vector2.DOWN)
			if col.s >= 0.22 and col.v >= 0.46:
				found_hue = true
			else:
				found_val = true
		if tid in [MapCatalog.ThemeId.MAZE, MapCatalog.ThemeId.BATHTUB, MapCatalog.ThemeId.CLOCK]:
			assert(found_hue, "彩色主题 %d 应至少包含可触发 hue 彩虹滑轨的高饱和墙" % tid)
			hue_themes += 1
		else:
			assert(found_val, "灰白/深暗主题 %d 应包含可触发 value 明暗滑轨的墙" % tid)
			val_themes += 1

		# 验证休息房保留结构但关闭危险
		rv.load_theme_layout(tid, "rest", door_types)
		assert(rv.spikes.is_empty(), "主题 %d 休息房不应有尖刺" % tid)
		assert(rv.doors_unlocked, "主题 %d 休息房出口门应直接开启" % tid)
		assert(bool(rv.open_gates.get("GATE_MID", false)), "主题 %d 休息房内闸应预开" % tid)
		assert((rv.current_layout.get("walls", []) as Array).size() > 0, "主题 %d 休息房应保留非平面结构" % tid)

	# 防换皮结构断言：5 张图的出生点互不重合（>=300px）且出口门重心各不相同（>=280px）
	for i in range(spawns.size()):
		for j in range(i + 1, spawns.size()):
			assert(spawns[i].distance_to(spawns[j]) >= 300.0, "主题 %d 和 %d 出生点过于雷同！" % [i, j])
			assert(door_centroids[i].distance_to(door_centroids[j]) >= 280.0, "主题 %d 和 %d 出口门布局过于雷同！" % [i, j])

	# 3. 特色机关实测
	# 3a. 宅邸节奏地刺 + 传送滑带推力
	rv.load_theme_layout(MapCatalog.ThemeId.MAZE, "normal", door_types)
	assert(not rv.is_spike_active(), "宅邸地刺开局应为安全收起态")
	rv.update_room(2.6)
	assert(rv.is_spike_warning(), "宅邸地刺 2.6s 应进入预警态")
	rv.update_room(0.9)
	assert(rv.is_spike_active(), "宅邸地刺 3.5s 应进入弹出伤人态")
	var conv_f := rv.sample_env_force(Vector2(660, 1340), true)
	assert(conv_f.x > 100.0, "宅邸横向传送带应施加向东加速推力，实际=%s" % str(conv_f))

	# 3b. 马桶手动冲水按钮触发 MEGA FLUSH + 旋涡吸力
	rv.load_theme_layout(MapCatalog.ThemeId.TOILET, "normal", door_types)
	var vi := rv.get_vortex_info()
	var btn_res := rv.check_special_pad_launch(vi["btn_pos"] as Vector2, true)
	assert(bool(btn_res.get("manual_flush", false)), "踩马桶冲水键应触发 manual_flush")
	assert(rv.flush_state == 2, "手动冲水后 flush_state 应为 2")
	assert(rv.sample_env_force(Vector2(1570, 1520), true).length() > 10.0, "马桶旋涡区应有持续吸力")

	# 3c. 澡堂打滑泡沫池 vs 干燥木栈道 + 橡皮鸭弹飞
	rv.load_theme_layout(MapCatalog.ThemeId.BATHTUB, "normal", door_types)
	assert(not rv.is_point_slippery(Vector2(440, 1500)), "澡堂左下干木岛应不打滑")
	assert(rv.is_point_slippery(Vector2(1200, 1500)), "澡堂泡沫池应打滑")
	var duck_res := rv.check_special_pad_launch(Vector2(900, 1320), true)
	assert(bool(duck_res.get("triggered", false)) and str(duck_res.get("label", "")) == "QUACK!", "撞大黄鸭应触发 QUACK! 弹飞")

	# 3d. 钟塔整点钟声震荡波信号
	rv.load_theme_layout(MapCatalog.ThemeId.CLOCK, "normal", door_types)
	var chime_hits := [0]
	rv.clock_chime_pulse.connect(func(_c: Vector2) -> void: chime_hits[0] += 1)
	for _i in range(40):
		rv.update_room(0.3)
	assert(chime_hits[0] >= 1, "钟塔分针绕过整点应发出 clock_chime_pulse")

	print("SMOKE_ALL_5_THEMES_OK themes=5 run_plan_seeds=10 hue=%d val=%d mechanics=ok" % [hue_themes, val_themes])
	quit(0)
