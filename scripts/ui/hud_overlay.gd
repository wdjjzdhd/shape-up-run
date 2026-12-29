class_name HudOverlay
extends CanvasLayer

## 轻量化 HUD 与状态覆盖层（开始/结算/危险暗角/双槽冷却/多鬼雷达/瞄准准星）。
## 若 res://assets/fonts/ui_font.ttf 存在则自动加载，保障 Web 导出字体一致。

signal start_requested
signal restart_requested(keep_weapons: bool)
signal endless_continue_requested

enum ScreenMode {
	TITLE,
	PLAYING,
	VICTORY,
	GAMEOVER,
}

var mode: int = ScreenMode.TITLE
var room_number: int = 1
var best_room_pure: int = 1
var best_room_inherit: int = 1
var is_inherit_run: bool = false
var is_endless_run: bool = false
var can_keep_loadout: bool = false
var keep_summary: String = ""
var _panel_lock_timer: float = 0.0
var kills_total: int = 0
var hp: int = 3
var max_hp: int = 3
var ghost_level: int = 1
var ghost_alive_count: int = 1

var item_type: int = GameConfig.ItemType.SPRING_BOOTS
var item_level: int = 1
var item_cd_ratio: float = 0.0
var item_slots: Array[Dictionary] = []
var weapon_type: int = GameConfig.WeaponType.NONE
var weapon_level: int = 0
var weapon_cd_ratio: float = 0.0
var weapon_slots: Array[Dictionary] = []
var tank_active: bool = false
var dash_cd_ratio: float = 0.0

var shape_summary: String = ""
var danger_ratio: float = 0.0
var flash_color: Color = Color.TRANSPARENT
var flash_alpha: float = 0.0
var banner_text: String = ""
var banner_color: Color = GameConfig.COLOR_TEXT_MAIN
var banner_timer: float = 0.0
var doors_unlocked: bool = false
var unlock_timer: float = 0.0

# 大地图导航与多鬼小雷达数据
var nav_camera_center: Vector2 = Vector2.ZERO
var nav_player_pos: Vector2 = Vector2.ZERO
var nav_ghosts: Array[Dictionary] = []
var nav_lock_pos: Vector2 = Vector2(-1.0, -1.0)
var nav_doors: Array[Dictionary] = []
var nav_springs: Array[Dictionary] = []
var nav_pickups: Array[Dictionary] = []
var nav_obstacles: Array[Rect2] = []

var _draw_node: Control


class DrawSurface extends Control:
	var owner_hud: HudOverlay
	var font: Font

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		set_anchors_preset(Control.PRESET_FULL_RECT)
		var custom_path := "res://assets/fonts/ui_font.ttf"
		if ResourceLoader.exists(custom_path):
			font = load(custom_path) as Font
		else:
			font = ThemeDB.fallback_font

	func _draw() -> void:
		if owner_hud == null:
			return
		owner_hud._render_overlay(self, font)


func _ready() -> void:
	layer = 10
	_draw_node = DrawSurface.new()
	_draw_node.owner_hud = self
	add_child(_draw_node)


func _get_gameover_keep_rect() -> Rect2:
	var vp := GameConfig.VIEWPORT_SIZE
	return Rect2(vp.x * 0.5 - 290.0, 408.0, 276.0, 74.0)


func _get_gameover_reset_rect() -> Rect2:
	var vp := GameConfig.VIEWPORT_SIZE
	return Rect2(vp.x * 0.5 + 14.0, 408.0, 276.0, 74.0)


func enter_gameover() -> void:
	mode = ScreenMode.GAMEOVER
	_panel_lock_timer = 0.45


func enter_victory() -> void:
	mode = ScreenMode.VICTORY
	_panel_lock_timer = 0.45


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if mode == ScreenMode.TITLE and (event.keycode == KEY_SPACE or event.keycode == KEY_ENTER):
			start_requested.emit()
		elif mode == ScreenMode.VICTORY and _panel_lock_timer <= 0.0:
			if event.keycode == KEY_E or event.keycode == KEY_ENTER:
				endless_continue_requested.emit()
			elif event.keycode == KEY_R:
				restart_requested.emit(false)
		elif mode == ScreenMode.GAMEOVER and _panel_lock_timer <= 0.0:
			if event.keycode == KEY_R:
				restart_requested.emit(false)
			elif (event.keycode == KEY_E or event.keycode == KEY_ENTER) and can_keep_loadout:
				restart_requested.emit(true)
			elif event.keycode == KEY_ENTER and not can_keep_loadout:
				restart_requested.emit(false)
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if mode == ScreenMode.TITLE:
			start_requested.emit()
		elif mode == ScreenMode.VICTORY and _panel_lock_timer <= 0.0:
			var mv: Vector2 = _draw_node.get_local_mouse_position() if _draw_node != null else (event as InputEventMouseButton).position
			if _get_gameover_keep_rect().has_point(mv):
				endless_continue_requested.emit()
			elif _get_gameover_reset_rect().has_point(mv):
				restart_requested.emit(false)
		elif mode == ScreenMode.GAMEOVER and _panel_lock_timer <= 0.0:
			var mpos: Vector2 = _draw_node.get_local_mouse_position() if _draw_node != null else (event as InputEventMouseButton).position
			if _get_gameover_keep_rect().has_point(mpos) and can_keep_loadout:
				restart_requested.emit(true)
			elif _get_gameover_reset_rect().has_point(mpos):
				restart_requested.emit(false)


func trigger_flash(color: Color, alpha: float = 0.55) -> void:
	flash_color = color
	flash_alpha = alpha


func show_banner(text: String, color: Color, duration: float = 1.9) -> void:
	banner_text = text
	banner_color = color
	banner_timer = duration


func update_hud(delta: float) -> void:
	flash_alpha = maxf(0.0, flash_alpha - delta * 2.1)
	banner_timer = maxf(0.0, banner_timer - delta)
	_panel_lock_timer = maxf(0.0, _panel_lock_timer - delta)
	if _draw_node != null:
		_draw_node.queue_redraw()


func _render_overlay(c: Control, font: Font) -> void:
	var vp := GameConfig.VIEWPORT_SIZE

	# 0. 轻度复古影院暗角（衬托像素精灵质感，零开销 Web 友好）
	var vig := Color(0.03, 0.02, 0.06, 0.24)
	c.draw_rect(Rect2(0, 0, vp.x, 40), vig)
	c.draw_rect(Rect2(0, vp.y - 46, vp.x, 46), vig)
	c.draw_rect(Rect2(0, 40, 42, vp.y - 86), vig)
	c.draw_rect(Rect2(vp.x - 42, 40, 42, vp.y - 86), vig)

	# 1. 女鬼逼近危险边缘脉冲红晕
	if mode == ScreenMode.PLAYING and danger_ratio > 0.01 and not tank_active:
		var pulse := 0.72 + absf(sin(Time.get_ticks_msec() * 0.012)) * 0.28
		var a := danger_ratio * GameConfig.COLOR_DANGER_VIGNETTE.a * pulse
		var col := Color(GameConfig.COLOR_DANGER_VIGNETTE.r, GameConfig.COLOR_DANGER_VIGNETTE.g, GameConfig.COLOR_DANGER_VIGNETTE.b, a)
		var border := 22.0 + danger_ratio * 24.0
		c.draw_rect(Rect2(0, 0, vp.x, border), col)
		c.draw_rect(Rect2(0, vp.y - border, vp.x, border), col)
		c.draw_rect(Rect2(0, 0, border, vp.y), col)
		c.draw_rect(Rect2(vp.x - border, 0, border, vp.y), col)

	# 2. 顶部双槽 HUD 栏（含已解锁武器/道具独立冷却三格组）
	if mode == ScreenMode.PLAYING or mode == ScreenMode.VICTORY or mode == ScreenMode.GAMEOVER:
		c.draw_rect(Rect2(16, 10, vp.x - 32, 56), GameConfig.COLOR_HUD_PANEL)
		c.draw_rect(Rect2(16, 10, vp.x - 32, 56), GameConfig.COLOR_FLOOR_BORDER, false, 1.5)

		var room_txt := ("∞ R%d" % room_number) if is_endless_run else ("R%d/%d" % [room_number, GameConfig.VICTORY_ROOM_COUNT])
		_text(c, font, Vector2(26, 34), room_txt, 17, GameConfig.COLOR_TANK if (room_number == GameConfig.VICTORY_ROOM_COUNT and not is_endless_run) else GameConfig.COLOR_TEXT_MAIN)
		var sub_txt := "杀%d·继承" % kills_total if is_inherit_run else "杀%d·纯净" % kills_total
		var sub_col := GameConfig.COLOR_TANK if is_inherit_run else GameConfig.COLOR_BARRETT
		_text(c, font, Vector2(26, 54), sub_txt, 11, sub_col)
		_text(c, font, Vector2(108, 44), "鬼×%d Lv%d" % [ghost_alive_count, ghost_level], 14, GameConfig.COLOR_GHOST)

		# 生命值格（最多 7 格紧凑显示）
		var hp_start_x := 196.0
		var hp_step := 19.0 if max_hp <= 6 else 14.0
		for i in range(max_hp):
			var filled := i < hp
			var box := Rect2(hp_start_x + float(i) * hp_step, 30, 14, 15)
			c.draw_rect(box, GameConfig.COLOR_TANK if (filled and tank_active) else (GameConfig.COLOR_GHOST if filled else Color("#2b2e44")))
			c.draw_rect(box, GameConfig.COLOR_TEXT_MAIN if filled else GameConfig.COLOR_FLOOR_BORDER, false, 1.3)

		# 中央门状态
		var door_msg := "门已开▲撞门!" if doors_unlocked else "%.1fs·锁·灭" % unlock_timer
		var door_col := GameConfig.COLOR_LOCK_ACTIVE if doors_unlocked else GameConfig.COLOR_LOCK_IDLE
		_centered_text(c, font, Vector2(414, 44), door_msg, 13, door_col)

		# 武器五格组 [1-5 / 滚轮]
		_text(c, font, Vector2(500, 25), "武器 [左键 · 1-5 / 滚轮 · Lv3/5质变]", 11, GameConfig.COLOR_TEXT_SUB)
		for i in range(weapon_slots.size()):
			var slot: Dictionary = weapon_slots[i]
			var s_rect := Rect2(500.0 + float(i) * 69.0, 29.0, 64.0, 30.0)
			_draw_slot_box(c, font, s_rect, slot)

		# 逃生道具三格组 [Q/E]
		_text(c, font, Vector2(860, 25), "道具 [Space · Q/E]", 11, GameConfig.COLOR_TEXT_SUB)
		for i in range(item_slots.size()):
			var slot: Dictionary = item_slots[i]
			var s_rect := Rect2(860.0 + float(i) * 69.0, 29.0, 64.0, 30.0)
			_draw_slot_box(c, font, s_rect, slot)

		# 闪避槽 [Shift]
		_text(c, font, Vector2(1080, 34), "闪避 [Shift]", 13, GameConfig.COLOR_PLAYER_ACCENT)
		var dash_bg := Rect2(1080, 44, 162, 12)
		c.draw_rect(dash_bg, Color("#1f2235"))
		c.draw_rect(Rect2(dash_bg.position, Vector2(dash_bg.size.x * (1.0 - dash_cd_ratio), dash_bg.size.y)), GameConfig.COLOR_PLAYER_ACCENT)
		c.draw_rect(dash_bg, GameConfig.COLOR_FLOOR_BORDER, false, 1.0)

		# 底部当前 Shape Up 塑形标签
		if not shape_summary.is_empty():
			_centered_text(c, font, Vector2(vp.x * 0.5, vp.y - 24), "SHAPE UP: " + shape_summary, 15, GameConfig.COLOR_TEXT_SUB)

	# 2.5 大地图边缘箭头（最近女鬼 / 锁板 / 北墙门）+ 右下角多鬼小雷达 + 鼠标准星
	if mode == ScreenMode.PLAYING:
		var nearest := _find_nearest_ghost()
		if not nearest.is_empty():
			var is_sp: bool = bool(nearest["spawning"])
			_draw_edge_indicator(c, font, nearest["pos"] as Vector2, GameConfig.COLOR_GHOST, "醒" if is_sp else "鬼", vp)
		if not doors_unlocked and nav_lock_pos.x >= 0.0:
			_draw_edge_indicator(c, font, nav_lock_pos, GameConfig.COLOR_LOCK_IDLE, "锁", vp)
		elif doors_unlocked and not nav_doors.is_empty():
			var door_center := Vector2(GameConfig.ROOM_RECT.get_center().x, GameConfig.ROOM_RECT.position.y)
			_draw_edge_indicator(c, font, door_center, GameConfig.COLOR_LOCK_ACTIVE, "门", vp)
		_draw_minimap(c, vp)
		if weapon_type != GameConfig.WeaponType.NONE:
			_draw_crosshair(c, c.get_local_mouse_position())

	# 3. 顶部横幅短提示
	if mode == ScreenMode.PLAYING and banner_timer > 0.0 and not banner_text.is_empty():
		var alpha := minf(banner_timer * 2.0, 1.0)
		var panel := Rect2(vp.x * 0.5 - 255, 74, 510, 38)
		c.draw_rect(panel, Color(0.06, 0.07, 0.14, 0.88 * alpha))
		c.draw_rect(panel, Color(banner_color.r, banner_color.g, banner_color.b, alpha), false, 2.0)
		_centered_text(c, font, Vector2(vp.x * 0.5, 99), banner_text, 18, Color(banner_color.r, banner_color.g, banner_color.b, alpha))

	# 4. 撞门/受伤/开枪全屏闪光
	if flash_alpha > 0.01:
		c.draw_rect(Rect2(Vector2.ZERO, vp), Color(flash_color.r, flash_color.g, flash_color.b, flash_alpha))

	# 5. 开始界面
	if mode == ScreenMode.TITLE:
		c.draw_rect(Rect2(Vector2.ZERO, vp), Color(0.05, 0.06, 0.12, 0.72))
		_centered_text(c, font, Vector2(vp.x * 0.5, 212), "SHAPE UP: 逃形", 52, GameConfig.COLOR_PLAYER_ACCENT)
		_centered_text(c, font, Vector2(vp.x * 0.5, 260), "2.5D 斜俯视轻肉鸽逃生反杀 · AI Browser Game Jam 6", 19, GameConfig.COLOR_TEXT_SUB)

		var box := Rect2(vp.x * 0.5 - 310, 302, 620, 166)
		c.draw_rect(box, GameConfig.COLOR_HUD_PANEL)
		c.draw_rect(box, GameConfig.COLOR_FLOOR_BORDER, false, 2.0)
		_centered_text(c, font, Vector2(vp.x * 0.5, 338), "WASD：移动   Shift：闪避   Space：道具   Q/E：切道具", 17, GameConfig.COLOR_TEXT_MAIN)
		_centered_text(c, font, Vector2(vp.x * 0.5, 372), "鼠标左键：开火   1-5 或滚轮：切五把武器（Lv3/Lv5 质变！）", 17, GameConfig.COLOR_BARRETT)
		_centered_text(c, font, Vector2(vp.x * 0.5, 406), "踩亮锁板 / 全灭鬼群 / 撑过 11 秒开门 · 突破 15 房通关并开放无尽！", 17, GameConfig.COLOR_LOCK_ACTIVE)
		_centered_text(c, font, Vector2(vp.x * 0.5, 440), "武器：巴雷特 · 平底锅 · 黄金战车 · 弹跳佛珠炮 · 嘲讽纸人弹", 15, GameConfig.COLOR_TANK)

		var pulse := 0.75 + absf(sin(Time.get_ticks_msec() * 0.005)) * 0.25
		_centered_text(c, font, Vector2(vp.x * 0.5, 526), "点击屏幕或按 [Space / Enter] 立刻开逃", 24, Color(GameConfig.COLOR_TEXT_MAIN.r, GameConfig.COLOR_TEXT_MAIN.g, GameConfig.COLOR_TEXT_MAIN.b, pulse))

	# 5.5 15 房通关胜利覆盖层（继续无尽 vs 纯净重开）
	if mode == ScreenMode.VICTORY:
		c.draw_rect(Rect2(Vector2.ZERO, vp), Color(0.06, 0.08, 0.04, 0.80))
		_centered_text(c, font, Vector2(vp.x * 0.5, 224), "通关达成！突破 15 房！", 48, GameConfig.COLOR_TANK)
		_centered_text(c, font, Vector2(vp.x * 0.5, 282), "已击杀 %d 只女鬼 · 四种鬼潮全部攻破！" % kills_total, 21, GameConfig.COLOR_TEXT_MAIN)
		_centered_text(c, font, Vector2(vp.x * 0.5, 316), "最高纪录：纯净 ROOM %d  |  继承 ROOM %d" % [best_room_pure, best_room_inherit], 16, GameConfig.COLOR_TEXT_SUB)
		if not shape_summary.is_empty():
			_centered_text(c, font, Vector2(vp.x * 0.5, 354), "当前成型：" + shape_summary, 17, GameConfig.COLOR_LOCK_ACTIVE)

		var mouse_v := c.get_local_mouse_position()
		var end_r := _get_gameover_keep_rect()
		var rst_r := _get_gameover_reset_rect()
		var hv_end := end_r.has_point(mouse_v)
		var hv_rst := rst_r.has_point(mouse_v)

		c.draw_rect(end_r, Color(0.24, 0.21, 0.06, 0.94) if hv_end else Color(0.15, 0.13, 0.05, 0.88))
		c.draw_rect(end_r, GameConfig.COLOR_TANK, false, 3.0 if hv_end else 2.0)
		_centered_text(c, font, Vector2(end_r.get_center().x, end_r.position.y + 32.0), "继续无尽模式 [E / Enter]", 17, GameConfig.COLOR_TANK)
		_centered_text(c, font, Vector2(end_r.get_center().x, end_r.position.y + 56.0), "保留当前全部装备与血量冲向 ROOM 16+", 12, GameConfig.COLOR_TEXT_SUB)

		c.draw_rect(rst_r, Color(0.08, 0.20, 0.26, 0.94) if hv_rst else Color(0.08, 0.12, 0.18, 0.88))
		c.draw_rect(rst_r, GameConfig.COLOR_PLAYER_ACCENT, false, 3.0 if hv_rst else 2.0)
		_centered_text(c, font, Vector2(rst_r.get_center().x, rst_r.position.y + 32.0), "纯净重开 [R]", 17, GameConfig.COLOR_PLAYER_ACCENT)
		_centered_text(c, font, Vector2(rst_r.get_center().x, rst_r.position.y + 56.0), "从 ROOM 1 重新挑战", 12, GameConfig.COLOR_TEXT_SUB)

	# 6. 结算界面（保留武器再战 vs 纯净重开）
	if mode == ScreenMode.GAMEOVER:
		c.draw_rect(Rect2(Vector2.ZERO, vp), Color(0.08, 0.02, 0.06, 0.78))
		_centered_text(c, font, Vector2(vp.x * 0.5, 224), "被女鬼追上了！", 48, GameConfig.COLOR_GHOST)
		var mode_tag := "无尽" if is_endless_run else ("继承" if is_inherit_run else "纯净")
		_centered_text(c, font, Vector2(vp.x * 0.5, 282), "[%s] 本局 ROOM %d · 击杀 %d 只女鬼" % [mode_tag, room_number, kills_total], 21, GameConfig.COLOR_TEXT_MAIN)
		_centered_text(c, font, Vector2(vp.x * 0.5, 314), "最高纪录：纯净 ROOM %d  |  继承 ROOM %d" % [best_room_pure, best_room_inherit], 16, GameConfig.COLOR_TEXT_SUB)
		if not keep_summary.is_empty():
			_centered_text(c, font, Vector2(vp.x * 0.5, 354), "本局装备：" + keep_summary, 17, GameConfig.COLOR_PLAYER_ACCENT)
		_centered_text(c, font, Vector2(vp.x * 0.5, 386), "选择下一局方式（0.45s 防误触保护）：" if _panel_lock_timer > 0.0 else "选择下一局重新出发方式：", 14, GameConfig.COLOR_TEXT_SUB)

		var mouse_p := c.get_local_mouse_position()
		var keep_r := _get_gameover_keep_rect()
		var reset_r := _get_gameover_reset_rect()
		var hover_keep := keep_r.has_point(mouse_p) and can_keep_loadout
		var hover_reset := reset_r.has_point(mouse_p)

		# 左按钮：保留武器再战
		var keep_col := GameConfig.COLOR_TANK if can_keep_loadout else Color("#4a4f66")
		var keep_bg := Color(0.26, 0.22, 0.07, 0.94) if hover_keep else Color(0.16, 0.14, 0.06, 0.88)
		if not can_keep_loadout:
			keep_bg = Color(0.10, 0.11, 0.16, 0.72)
		c.draw_rect(keep_r, keep_bg)
		c.draw_rect(keep_r, keep_col, false, 3.0 if hover_keep else 2.0)
		_centered_text(c, font, Vector2(keep_r.get_center().x, keep_r.position.y + 32.0), "保留武器再战 [E / Enter]" if can_keep_loadout else "保留武器再战（无额外装备）", 17, keep_col)
		_centered_text(c, font, Vector2(keep_r.get_center().x, keep_r.position.y + 56.0), "从 ROOM 1 带全部武器与道具等级出发" if can_keep_loadout else "本局尚未获得新武器或升级", 12, GameConfig.COLOR_TEXT_SUB)

		# 右按钮：纯净重开
		var reset_col := GameConfig.COLOR_PLAYER_ACCENT
		var reset_bg := Color(0.08, 0.20, 0.26, 0.94) if hover_reset else Color(0.08, 0.12, 0.18, 0.88)
		c.draw_rect(reset_r, reset_bg)
		c.draw_rect(reset_r, reset_col, false, 3.0 if hover_reset else 2.0)
		_centered_text(c, font, Vector2(reset_r.get_center().x, reset_r.position.y + 32.0), "不保留 · 纯净重开 [R]", 17, reset_col)
		_centered_text(c, font, Vector2(reset_r.get_center().x, reset_r.position.y + 56.0), "清空武器，仅保留弹簧鞋 Lv1 硬核重开", 12, GameConfig.COLOR_TEXT_SUB)


func _draw_slot_box(c: Control, font: Font, rect: Rect2, slot: Dictionary) -> void:
	var level: int = int(slot["level"])
	var active: bool = bool(slot["active"])
	var cd_ratio: float = clampf(float(slot["cd_ratio"]), 0.0, 1.0)
	var col: Color = slot["color"]
	var label: String = str(slot["label"])

	if level <= 0:
		c.draw_rect(rect, Color(0.10, 0.11, 0.18, 0.65))
		c.draw_rect(rect, Color(0.28, 0.30, 0.44, 0.55), false, 1.0)
		_centered_text(c, font, rect.get_center() + Vector2(0, 4.5), label, 12, Color(0.45, 0.48, 0.62, 0.7))
		return

	var bg := Color(col.r * 0.24, col.g * 0.24, col.b * 0.24, 0.92) if active else Color("#181b2c")
	c.draw_rect(rect, bg)

	# 独立冷却进度遮罩（从右向左消退，剩余冷却越暗）
	if cd_ratio > 0.01:
		c.draw_rect(Rect2(rect.position, Vector2(rect.size.x * cd_ratio, rect.size.y)), Color(0.03, 0.03, 0.07, 0.64))
	# 底部就绪能量条
	c.draw_rect(Rect2(rect.position.x, rect.end.y - 3.5, rect.size.x * (1.0 - cd_ratio), 3.5), col)

	c.draw_rect(rect, col if active else Color(col.r, col.g, col.b, 0.48), false, 2.4 if active else 1.2)
	var evo_mark := "★" if level >= 5 else ("+" if level >= 3 else "")
	var txt_col := GameConfig.COLOR_TANK if (level >= 3 and active) else (GameConfig.COLOR_TEXT_MAIN if (active or cd_ratio <= 0.01) else GameConfig.COLOR_TEXT_SUB)
	_centered_text(c, font, rect.get_center() + Vector2(0, 2.0), "%s%s Lv%d" % [label, evo_mark, level], 10, txt_col)


func _find_nearest_ghost() -> Dictionary:
	var best: Dictionary = {}
	var best_d := 999999.0
	for g in nav_ghosts:
		var d := nav_player_pos.distance_to(g["pos"] as Vector2)
		if d < best_d:
			best_d = d
			best = g
	return best


func _draw_crosshair(c: Control, pos: Vector2) -> void:
	var col := GameConfig.get_weapon_color(weapon_type)
	var ready := weapon_cd_ratio <= 0.01
	col.a = 0.92 if ready else 0.42
	var r := 12.0 if ready else 16.0
	c.draw_arc(pos, r, 0.0, TAU, 20, col, 2.0)
	c.draw_line(pos + Vector2(-r - 5, 0), pos + Vector2(-4, 0), col, 2.0)
	c.draw_line(pos + Vector2(4, 0), pos + Vector2(r + 5, 0), col, 2.0)
	c.draw_line(pos + Vector2(0, -r - 5), pos + Vector2(0, -4), col, 2.0)
	c.draw_line(pos + Vector2(0, 4), pos + Vector2(0, r + 5), col, 2.0)


func _draw_edge_indicator(c: Control, font: Font, target_world: Vector2, color: Color, label: String, vp: Vector2) -> void:
	var half_view := vp * 0.5 / GameConfig.CAMERA_ZOOM
	var rel := target_world - nav_camera_center
	if absf(rel.x) < half_view.x - 44.0 and absf(rel.y) < half_view.y - 76.0:
		return
	var dir := rel.normalized()
	var margin_x := vp.x * 0.5 - 46.0
	var margin_y := vp.y * 0.5 - 88.0
	var tx := margin_x / maxf(absf(dir.x), 0.001)
	var ty := margin_y / maxf(absf(dir.y), 0.001)
	var t := minf(tx, ty)
	var screen_p := Vector2(vp.x * 0.5, vp.y * 0.5 + 14.0) + dir * t
	screen_p.x = clampf(screen_p.x, 42.0, vp.x - 42.0)
	screen_p.y = clampf(screen_p.y, 82.0, vp.y - 42.0)

	var perp := Vector2(-dir.y, dir.x)
	c.draw_colored_polygon(PackedVector2Array([
		screen_p + dir * 18.0,
		screen_p - dir * 8.0 + perp * 11.0,
		screen_p - dir * 8.0 - perp * 11.0,
	]), color)
	c.draw_circle(screen_p - dir * 12.0, 11.0, Color(0.06, 0.07, 0.14, 0.88))
	_centered_text(c, font, screen_p - dir * 12.0 + Vector2(0, 4.5), label, 12, color)


func _draw_minimap(c: Control, vp: Vector2) -> void:
	var ms := GameConfig.MINIMAP_SIZE
	var rect := Rect2(vp.x - ms.x - 20.0, vp.y - ms.y - 20.0, ms.x, ms.y)
	var room := GameConfig.ROOM_RECT
	var scale_v := Vector2(ms.x / room.size.x, ms.y / room.size.y)

	c.draw_rect(rect, Color(0.06, 0.07, 0.14, 0.82))
	c.draw_rect(rect, GameConfig.COLOR_FLOOR_BORDER, false, 1.5)

	for obs in nav_obstacles:
		var ox := rect.position.x + (obs.position.x - room.position.x) * scale_v.x
		var oy := rect.position.y + (obs.position.y - room.position.y) * scale_v.y
		c.draw_rect(Rect2(ox, oy, obs.size.x * scale_v.x, obs.size.y * scale_v.y), Color(0.35, 0.39, 0.58, 0.72))

	for sp in nav_springs:
		var p: Vector2 = sp["pos"]
		c.draw_circle(rect.position + (p - room.position) * scale_v, 2.2, GameConfig.COLOR_SPRING)

	for pk in nav_pickups:
		if bool(pk["taken"]):
			continue
		var p: Vector2 = pk["pos"]
		var is_w: bool = str(pk.get("kind", "item")) == "weapon"
		var col := GameConfig.get_weapon_color(int(pk["weapon"])) if is_w else GameConfig.get_item_color(int(pk["item"]))
		c.draw_circle(rect.position + (p - room.position) * scale_v, 3.2 if is_w else 2.5, col)

	for door in nav_doors:
		var dx := rect.position.x + (float(door["center_x"]) - room.position.x) * scale_v.x
		var meta := GameConfig.get_door_meta(int(door["type"]))
		var dc: Color = meta["color"] if doors_unlocked else GameConfig.COLOR_DOOR_LOCKED
		c.draw_rect(Rect2(dx - 7.0, rect.position.y - 1.5, 14.0, 5.0), dc)

	if not doors_unlocked and nav_lock_pos.x >= 0.0:
		c.draw_circle(rect.position + (nav_lock_pos - room.position) * scale_v, 4.0, GameConfig.COLOR_LOCK_IDLE)

	for g in nav_ghosts:
		var gp := rect.position + ((g["pos"] as Vector2) - room.position) * scale_v
		var gtype: int = int(g.get("type", GameConfig.GhostType.WRAITH))
		var g_col := GameConfig.COLOR_GHOST_FLEE if bool(g["flee"]) else GameConfig.get_ghost_type_color(gtype)
		if bool(g["spawning"]):
			g_col.a = 0.45 + absf(sin(Time.get_ticks_msec() * 0.015)) * 0.5
		var rad := 5.4 if gtype == GameConfig.GhostType.BRUTE else (3.3 if gtype == GameConfig.GhostType.SPLITTER else 4.3)
		c.draw_circle(gp, rad, g_col)

	var pp := rect.position + (nav_player_pos - room.position) * scale_v
	c.draw_circle(pp, 4.2, GameConfig.COLOR_TANK if tank_active else GameConfig.COLOR_PLAYER_ACCENT)


func _text(c: Control, font: Font, pos: Vector2, text: String, size: int, color: Color) -> void:
	if font != null:
		c.draw_string(font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)


func _centered_text(c: Control, font: Font, center: Vector2, text: String, size: int, color: Color) -> void:
	if font == null:
		return
	var sz := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size)
	c.draw_string(font, center - Vector2(sz.x * 0.5, 0.0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)
