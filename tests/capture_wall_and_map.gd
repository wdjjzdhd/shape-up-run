extends SceneTree

## 非平面地图（KB CHASM）与果冻融墙渲染核验抓图。
## 严格输出至当前 Worktree 的 res://.scratch/，保存失败返回非零退出码。

func _init() -> void:
	call_deferred("_capture")

func _capture() -> void:
	var scene: PackedScene = load("res://scenes/main.tscn")
	if scene == null:
		push_error("main.tscn 加载失败")
		quit(1)
		return
	var main: MainGame = scene.instantiate()
	root.add_child(main)
	await _wait_frames(3)

	main._start_new_run(false)
	var rv := main._room_view
	var p := main._player
	main._hud._intro_timer = 0.0
	main._clear_ghosts()

	# 1. 全部 5 主题立体地图全览
	main._camera.zoom = Vector2(0.45, 0.45)
	main._snap_camera(GameConfig.ROOM_RECT.get_center())
	main._sync_hud_state()
	await _wait_frames(4)
	if not await _save_shot("kb_chasm_overview.png"):
		quit(1)
		return

	var theme_shots := [
		[MapCatalog.ThemeId.MAZE, "theme_manor_overview.png"],
		[MapCatalog.ThemeId.TOILET, "theme_toilet_overview.png"],
		[MapCatalog.ThemeId.BATHTUB, "theme_bath_overview.png"],
		[MapCatalog.ThemeId.CLOCK, "theme_clock_overview.png"],
	]
	var door_types: Array[int] = [GameConfig.DoorType.BARRETT, GameConfig.DoorType.SPRING, GameConfig.DoorType.MYSTERY]
	for item in theme_shots:
		rv.load_theme_layout(int(item[0]), "normal", door_types)
		p.place_in_room(rv.get_player_spawn_pos())
		p.hp = GameConfig.PLAYER_MAX_HP
		main._fx.clear_all()
		main._snap_camera(GameConfig.ROOM_RECT.get_center())
		main._sync_hud_state()
		await _wait_frames(4)
		if not await _save_shot(str(item[1])):
			quit(1)
			return

	# 切回澡堂抓取粉红香皂墙彩虹 hue 滑轨融墙特写！
	rv.load_theme_layout(MapCatalog.ThemeId.BATHTUB, "normal", door_types)
	main._camera.zoom = Vector2(1.25, 1.25)
	p.global_position = Vector2(880.0, 1596.0)
	p.ground_z = 0.0
	p.z_height = 0.0
	p.z_velocity = 0.0
	p._knockback_vel = Vector2.ZERO
	p._was_airborne = false
	p._dash_dir = Vector2.UP
	p._dash_timer = 0.16
	p.update_player(0.03, rv.obstacles, rv.room_rect, rv)
	main._snap_camera(Vector2(880.0, 1538.0))
	main._sync_hud_state()
	await _wait_frames(4)
	if not await _save_shot("mimic_wall_soap_hue.png"):
		quit(1)
		return

	# 恢复首房 KB CHASM 继续抓实机图
	main._start_new_run(false)
	main._hud._intro_timer = 0.0
	main._clear_ghosts()
	rv = main._room_view
	p = main._player

	# 2. 开局干净实战视角
	main._camera.zoom = GameConfig.CAMERA_ZOOM
	main._snap_camera(p.global_position + Vector2(0.0, -80.0))
	main._sync_hud_state()
	await _wait_frames(4)
	if not await _save_shot("mimic_wall_clean_start.png"):
		quit(1)
		return

	# 3. 撞白轴矮墙灰阶调色态（核验 1280x720 调色牌与 KO 徽章不重叠）
	main._camera.zoom = Vector2(1.25, 1.25)
	p.global_position = Vector2(810.0, 1606.0)
	p.ground_z = 0.0
	p.z_height = 0.0
	p._dash_dir = Vector2.UP
	p._dash_timer = 0.16
	p.update_player(0.03, rv.obstacles, rv.room_rect, rv)
	p._set_mimic_val(0.24)
	var g := main._create_ghost_instance(Vector2(980.0, 1550.0), GameConfig.GhostType.WRAITH, false, 0.0, 0.0)
	main._snap_camera(Vector2(860.0, 1545.0))
	main._sync_hud_state()
	await _wait_frames(4)
	if not await _save_shot("mimic_wall_low_tuning.png"):
		quit(1)
		return

	# 4. 调准融进白墙 + 豆豆眼 + 鬼疑惑 ?
	var tv: float = float(p.get_mimic_ui_state()["target_hue"])
	p._set_mimic_val(tv)
	p._lock_mimic_color()
	p.mimic_tell_active = false
	g.update_ghost(0.05, p, rv.room_rect, rv.obstacles, 1, rv)
	g.update_ghost(0.05, p, rv.room_rect, rv.obstacles, 1, rv)
	main._sync_hud_state()
	await _wait_frames(4)
	if not await _save_shot("mimic_wall_low_hidden.png"):
		quit(1)
		return

	print("CAPTURE_WALL_AND_MAP_OK")
	quit(0)

func _wait_frames(n: int) -> void:
	for _i in range(n):
		await process_frame

func _save_shot(filename: String) -> bool:
	await RenderingServer.frame_post_draw
	var out_dir := ProjectSettings.globalize_path("res://.scratch")
	var mk_err := DirAccess.make_dir_recursive_absolute(out_dir)
	if mk_err != OK and mk_err != ERR_ALREADY_EXISTS:
		push_error("创建截图目录失败: %s (err=%d)" % [out_dir, mk_err])
		return false
	var img := root.get_texture().get_image()
	if img == null or img.is_empty():
		push_error("获取渲染帧失败: %s" % filename)
		return false
	var out_path := out_dir.path_join(filename)
	var save_err := img.save_png(out_path)
	if save_err != OK:
		push_error("保存截图失败: %s (err=%d)" % [out_path, save_err])
		return false
	return true
