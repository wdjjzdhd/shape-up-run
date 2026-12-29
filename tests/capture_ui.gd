extends SceneTree

## 街机 UI 渲染抓图核验（Title / Playing 双武器态 / GameOver）。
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
	await _wait_frames(4)

	# 1. Title 画面
	if not await _save_shot("ui_title.png"):
		quit(1)
		return

	# 2. Playing 画面（满配双武器与三逃生道具 + 冷却斜纹核验）
	main._start_new_run(false)
	main._hud._intro_timer = 0.0
	for _i in range(3):
		main._player.grant_weapon(GameConfig.WeaponType.BARRETT, true) # Lv3+
	for _i in range(5):
		main._player.grant_weapon(GameConfig.WeaponType.PAN, true) # Lv5*
	main._player.grant_item(GameConfig.ItemType.JETPACK, true)
	main._player.grant_item(GameConfig.ItemType.FREEZE_BOMB, true)
	main._player.switch_weapon(GameConfig.WeaponType.BARRETT)
	main._player.set_weapon_cooldown(GameConfig.WeaponType.PAN, 0.5)
	main._player.hp = 2
	main._sync_hud_state()
	main._hud.update_hud(0.016)
	await _wait_frames(4)
	if not await _save_shot("ui_playing.png"):
		quit(1)
		return

	# 3. GameOver 弹窗
	main._player.hp = 0
	main._saved_loadout = main._player.export_loadout()
	main._hud.can_keep_loadout = true
	main._hud.keep_summary = main._player.get_shape_summary()
	main._hud.enter_gameover()
	main._hud._panel_lock_timer = 0.0
	main._sync_hud_state()
	main._hud.update_hud(0.016)
	await _wait_frames(4)
	if not await _save_shot("ui_gameover.png"):
		quit(1)
		return

	print("CAPTURE_UI_OK")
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
