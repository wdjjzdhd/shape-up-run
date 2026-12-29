extends SceneTree

## 单武器（BARRETT）低伤高难度与街机 HUD 回归烟测（空场测试，不可替代地形与拟态专测）。

func _init() -> void:
	call_deferred("_run_checks")

func _run_checks() -> void:
	var scene: PackedScene = load("res://scenes/main.tscn")
	assert(scene != null, "main.tscn 加载失败")
	var main: MainGame = scene.instantiate()
	root.add_child(main)
	await process_frame

	main._start_new_run(false)
	main._room_view.obstacles.clear()
	main._room_view.physics.bind_layout({}, {})

	# 1. 验证仅保留 1 把核心武器（BARRETT），且可升至 Lv5
	assert(main._player.WEAPON_ORDER.size() == 1 and main._player.WEAPON_ORDER[0] == GameConfig.WeaponType.BARRETT, "仅应保留 BARRETT 一把枪")
	for _i in range(5):
		main._player.grant_weapon(GameConfig.WeaponType.BARRETT, true)
	assert(main._player.get_weapon_level(GameConfig.WeaponType.BARRETT) == 5, "巴雷特未能升到 Lv5")

	# 2. 低伤高难度验证：Lv1 巴雷特不能一枪秒杀 Lv1 怨鬼（需 2~3 枪或配合破壳 2x / 地形杀）
	main._clear_ghosts()
	main._player.global_position = Vector2(400, 500)
	main._player.aim_dir = Vector2.RIGHT
	main._player.weapon_levels[GameConfig.WeaponType.BARRETT] = 1
	main._player.set_weapon_cooldown(GameConfig.WeaponType.BARRETT, 0.0)
	var tough_wraith := main._create_ghost_instance(Vector2(700, 500), GameConfig.GhostType.WRAITH, false, 0.0, 0.0)
	var hp0 := tough_wraith.hp
	assert(main._player.trigger_weapon_fire(), "Lv1 巴雷特未能开火")
	assert(not tough_wraith.is_dead, "降伤提难后 Lv1 巴雷特不应一枪秒杀 Lv1 怨鬼")
	assert(is_equal_approx(hp0 - tough_wraith.hp, GameConfig.BARRETT_DAMAGE), "Lv1 伤害应匹配配置 %.1f，实际扣 %.1f" % [GameConfig.BARRETT_DAMAGE, hp0 - tough_wraith.hp])
	assert(GameConfig.BARRETT_DAMAGE < GameConfig.GHOST_BASE_HP * 0.5, "基础单发伤害应低于普通鬼半血")

	# 3. Lv5 巴雷特三轨齐射 + Lv3 殉爆，且死亡鬼立刻隐藏并下帧释放
	for _i in range(5):
		main._player.grant_weapon(GameConfig.WeaponType.BARRETT, true)
	main._clear_ghosts()
	var target_a := main._create_ghost_instance(Vector2(700, 500), GameConfig.GhostType.WRAITH, false, 0.0, 0.0)
	var target_b := main._create_ghost_instance(Vector2(735, 500), GameConfig.GhostType.BRUTE, false, 0.0, 0.0)
	target_a.hp = 10.0
	var b_hp0 := target_b.hp
	main._player.set_weapon_cooldown(GameConfig.WeaponType.BARRETT, 0.0)
	assert(main._player.trigger_weapon_fire(), "Lv5 巴雷特未能齐射")
	assert(target_a.is_dead and target_b.hp < b_hp0, "Lv5 巴雷特应击杀并殉爆伤及盾鬼")
	assert(not target_a.visible, "死亡女鬼应立即隐藏避免残留血条")
	await process_frame
	assert(not is_instance_valid(target_a), "死亡女鬼节点应在下一帧被释放")

	# 4. 强化怨鬼 Lv3+ 应具备二连扑击
	main._clear_ghosts()
	main._ghost_level = 3
	var wraith := main._create_ghost_instance(Vector2(700, 500), GameConfig.GhostType.WRAITH, false, 0.0, 0.0)
	wraith._charge_cooldown = 0.0
	main._player.global_position = Vector2(420, 500)
	wraith.update_ghost(0.016, main._player, GameConfig.ROOM_RECT, main._room_view.obstacles, 5)
	assert(wraith._charges_left == 2, "Lv3+ 怨鬼蓄力时应为二连扑击")

	# 5. HUD 单格武器栏与三格道具栏同步，且包含真实像素图标路径
	main._sync_hud_state()
	assert(main._hud.weapon_slots.size() == 1 and main._hud.item_slots.size() == 3, "HUD 武器1格/道具3格未同步")
	var ip := str(main._hud.weapon_slots[0].get("icon_path", ""))
	assert(not ip.is_empty() and ResourceLoader.exists(ip), "武器图标资源缺失: " + ip)

	# 6. 验证 Title / Playing / Victory / GameOver 四种界面模式重绘无报错
	for m in [
		HudOverlay.ScreenMode.TITLE,
		HudOverlay.ScreenMode.PLAYING,
		HudOverlay.ScreenMode.VICTORY,
		HudOverlay.ScreenMode.GAMEOVER,
	]:
		main._hud.mode = m
		main._hud.can_keep_loadout = true
		main._hud.keep_summary = "BARRETT Lv5 · SPRING Lv2"
		main._hud.shape_summary = "BARRETT Lv5"
		main._hud.update_hud(0.016)
		await process_frame

	print("SMOKE_SINGLE_GUN_AND_ARCADE_UI_OK weapons=1 dmg=%.0f ghost_hp=%.0f wraith_combo=2 hud=1+3" % [GameConfig.BARRETT_DAMAGE, GameConfig.GHOST_BASE_HP])
	quit(0)
