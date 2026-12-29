extends SceneTree

## 核心双武器与街机 HUD 回归烟测（空场测试，不可替代地形与拟态专测）。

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

	# 1. 验证仅保留 2 把核心武器（BARRETT / PAN），且均可升至 Lv5
	for wt in [GameConfig.WeaponType.BARRETT, GameConfig.WeaponType.PAN]:
		for _i in range(5):
			main._player.grant_weapon(wt, true)
		assert(main._player.get_weapon_level(wt) == 5, "武器未能升到 Lv5")

	# 2. 平底锅 Lv3+ 挥拍应发射月牙震荡波
	main._projectiles.clear_all()
	main._player.switch_weapon(GameConfig.WeaponType.PAN)
	main._player.set_weapon_cooldown(GameConfig.WeaponType.PAN, 0.0)
	assert(main._player.trigger_weapon_fire(), "平底锅未能挥拍")
	assert(main._projectiles.waves.size() == 1, "Lv3+ 平底锅应发射月牙震荡波")

	# 3. 巴雷特 Lv5 三轨齐射 + Lv3 殉爆，且死亡鬼立刻隐藏并下帧释放
	main._clear_ghosts()
	main._player.global_position = Vector2(400, 500)
	main._player.aim_dir = Vector2.RIGHT
	var target_a := main._create_ghost_instance(Vector2(700, 500), GameConfig.GhostType.WRAITH, false, 0.0, 0.0)
	var target_b := main._create_ghost_instance(Vector2(735, 500), GameConfig.GhostType.BRUTE, false, 0.0, 0.0)
	target_a.hp = 10.0
	var b_hp0 := target_b.hp
	main._player.switch_weapon(GameConfig.WeaponType.BARRETT)
	main._player.set_weapon_cooldown(GameConfig.WeaponType.BARRETT, 0.0)
	assert(main._player.trigger_weapon_fire(), "巴雷特未能齐射")
	assert(target_a.is_dead and target_b.hp < b_hp0 - 150.0, "Lv5 巴雷特应击杀并殉爆重创盾鬼")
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

	# 5. HUD 双格武器栏与三格道具栏同步，且包含真实像素图标路径
	main._sync_hud_state()
	assert(main._hud.weapon_slots.size() == 2 and main._hud.item_slots.size() == 3, "HUD 武器2格/道具3格未同步")
	for slot in main._hud.weapon_slots:
		var ip := str(slot.get("icon_path", ""))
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
		main._hud.keep_summary = "BARRETT Lv5 · FRY PAN Lv5 · SPRING Lv2"
		main._hud.shape_summary = "BARRETT Lv5 · FRY PAN Lv5"
		main._hud.update_hud(0.016)
		await process_frame

	print("SMOKE_2_WEAPONS_AND_ARCADE_UI_OK weapons=2 pan_wave=1 wraith_combo=2 hud=2+3")
	quit(0)
