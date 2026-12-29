class_name HudOverlay
extends CanvasLayer

## 复古街机像素风 HUD 与状态覆盖层（对齐 Stitch DESIGN.md）。
## 采用 0px 硬边、#100e1c 粗墨外框、三层斜角 bevel、四角铆钉与硬偏移阴影，彻底告别塑料感。

signal start_requested
signal restart_requested(keep_weapons: bool)
signal endless_continue_requested

enum ScreenMode {
	TITLE,
	PLAYING,
	VICTORY,
	GAMEOVER,
}

# 点阵像素图标定义（零外链依赖，100% 锐利硬边）
const ICON_HEART: PackedStringArray = [
	".KKK..KKK.",
	"KHHHKKHHRK",
	"KHHRRHRRRK",
	"KRRRRRRRRK",
	"KRRRRRRRRK",
	".KRRRRRRK.",
	"..KDRRDK..",
	"...KDDK...",
	"....KK....",
]
const ICON_HEART_EMPTY: PackedStringArray = [
	".EEE..EEE.",
	"E...EE...E",
	"E..E..E..E",
	"E........E",
	"E........E",
	".E......E.",
	"..E....E..",
	"...E..E...",
	"....EE....",
]
const ICON_GHOST: PackedStringArray = [
	"..WWWWW..",
	".WWWWWWW.",
	".WKEWKEW.",
	".WWWWWWW.",
	".WWWWWWW.",
	".WWWWWWW.",
	".WW.WW.W.",
	".W..W..W.",
]
const ICON_LOCK_CLOSED: PackedStringArray = [
	"..GGGG..",
	".G....G.",
	".G....G.",
	"GGGGGGGG",
	"GGKGGKGG",
	"GGGKKGGG",
	"GGGKKGGG",
	"GGGGGGGG",
]
const ICON_LOCK_OPEN: PackedStringArray = [
	"..OOOO..",
	".O....O.",
	".O......",
	"OOOOOOOO",
	"OOKOOKOO",
	"OOOKKOOO",
	"OOOKKOOO",
	"OOOOOOOO",
]
const ICON_SPRING: PackedStringArray = [
	"..CCCCCC..",
	".CLLLLLLC.",
	"..CCCCCC..",
	"...WWWW...",
	"..CCCCCC..",
	"...WWWW...",
	".SSSSSSSS.",
	"KKKKKKKKKK",
]
const ICON_JETPACK: PackedStringArray = [
	".GGG..GGG.",
	".GWG..GWG.",
	".GGGSSGGG.",
	".GGGSSGGG.",
	".GGG..GGG.",
	".FOO..OOF.",
	"..FF..FF..",
	"..YY..YY..",
]
const ICON_FREEZE: PackedStringArray = [
	"....WW....",
	".W..CC..W.",
	"..WCCCCW..",
	"WWCCCCCCWW",
	"..WCCCCW..",
	".W..CC..W.",
	"....WW....",
	"..........",
]
const ICON_PLAY: PackedStringArray = [
	"KK......",
	"KKK.....",
	"KKKKK...",
	"KKKKKK..",
	"KKKKK...",
	"KKK.....",
	"KK......",
]

var mode: int = ScreenMode.TITLE
var room_number: int = 1
var map_name: String = ""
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
var dash_cd_ratio: float = 0.0

var shape_summary: String = ""
var danger_ratio: float = 0.0
var flash_color: Color = Color.TRANSPARENT
var flash_alpha: float = 0.0
var banner_text: String = ""
var banner_color: Color = GameConfig.COLOR_TEXT_MAIN
var banner_timer: float = 0.0
var _intro_timer: float = 0.0
var _intro_duration: float = 2.0
var _intro_title: String = ""
var _intro_sub: String = ""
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
var nav_layout: Dictionary = {}
var nav_open_gates: Dictionary = {}
var mimic_state: Dictionary = {}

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


func _get_title_play_rect() -> Rect2:
	var vp := GameConfig.VIEWPORT_SIZE
	return Rect2(vp.x * 0.5 - 170.0, 444.0, 340.0, 66.0)


func _get_gameover_keep_rect() -> Rect2:
	var vp := GameConfig.VIEWPORT_SIZE
	return Rect2(vp.x * 0.5 - 356.0, 294.0, 340.0, 232.0)


func _get_gameover_reset_rect() -> Rect2:
	var vp := GameConfig.VIEWPORT_SIZE
	return Rect2(vp.x * 0.5 + 16.0, 294.0, 340.0, 232.0)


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
		var mpos: Vector2 = _draw_node.get_local_mouse_position() if _draw_node != null else (event as InputEventMouseButton).position
		if mode == ScreenMode.TITLE:
			start_requested.emit()
		elif mode == ScreenMode.VICTORY and _panel_lock_timer <= 0.0:
			if _get_gameover_keep_rect().has_point(mpos):
				endless_continue_requested.emit()
			elif _get_gameover_reset_rect().has_point(mpos):
				restart_requested.emit(false)
		elif mode == ScreenMode.GAMEOVER and _panel_lock_timer <= 0.0:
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


func start_stage_intro(room_num: int, title: String, act_sub: String) -> void:
	_intro_duration = 2.0
	_intro_timer = _intro_duration
	_intro_title = "STAGE %02d · %s" % [room_num, title]
	_intro_sub = act_sub


func update_hud(delta: float) -> void:
	flash_alpha = maxf(0.0, flash_alpha - delta * 2.1)
	banner_timer = maxf(0.0, banner_timer - delta)
	_intro_timer = maxf(0.0, _intro_timer - delta)
	_panel_lock_timer = maxf(0.0, _panel_lock_timer - delta)
	if _draw_node != null:
		_draw_node.queue_redraw()


func _render_overlay(c: Control, font: Font) -> void:
	var vp := GameConfig.VIEWPORT_SIZE
	var mouse_pos := c.get_local_mouse_position()

	# 0. 危险脉冲硬边警告框（保留干净中央视野，不加模糊遮罩）
	if mode == ScreenMode.PLAYING and danger_ratio > 0.01:
		var pulse := 0.65 + absf(sin(Time.get_ticks_msec() * 0.014)) * 0.35
		var a := danger_ratio * GameConfig.COLOR_DANGER_VIGNETTE.a * pulse
		var dcol := Color(GameConfig.COLOR_UI_CRIMSON.r, GameConfig.COLOR_UI_CRIMSON.g, GameConfig.COLOR_UI_CRIMSON.b, a)
		var border := 10.0 + danger_ratio * 16.0
		c.draw_rect(Rect2(0, 0, vp.x, border), dcol)
		c.draw_rect(Rect2(0, vp.y - border, vp.x, border), dcol)
		c.draw_rect(Rect2(0, 0, border, vp.y), dcol)
		c.draw_rect(Rect2(vp.x - border, 0, border, vp.y), dcol)

	# 1. 战斗态紧凑街机 HUD（底栏仅高 68px，彻底解放战斗视野；已移除多余准星/边缘指引箭头）
	if mode == ScreenMode.PLAYING or mode == ScreenMode.VICTORY or mode == ScreenMode.GAMEOVER:
		_draw_top_left_cluster(c, font)
		_draw_weapon_dock(c, font, mouse_pos)
		_draw_escape_dock(c, font)
		_draw_minimap_panel(c, font, vp)

	# 2. 起承转合：切房硬边幕帘拉开 + 简洁章节卡
	if mode == ScreenMode.PLAYING and _intro_timer > 0.0:
		_draw_stage_intro(c, font, vp)

	# 2.5 调色/明暗拟态提示牌（固定于右上空闲区，绝不遮挡左上 KO/HP 或中央调色视野！）
	if mode == ScreenMode.PLAYING and int(mimic_state.get("phase", 0)) == PlayerEntity.MimicPhase.TUNING:
		var tbar := Rect2(vp.x - 436.0, 16.0, 420.0, 36.0)
		var is_val_mode := str(mimic_state.get("mode", "hue")) == "value"
		var tune_prompt := "MATCH SHADE [A/D · MOUSE]  ->  [SPACE / LMB]" if is_val_mode else "MATCH COLOR [A/D · MOUSE]  ->  [SPACE / LMB]"
		_draw_arcade_panel(c, tbar, GameConfig.COLOR_UI_SURFACE, GameConfig.COLOR_UI_GOLD, GameConfig.COLOR_UI_GOLD_BOT, 3.0, 2.0, GameConfig.COLOR_UI_GOLD, true)
		_centered_text_shadow(c, font, Vector2(tbar.get_center().x, tbar.position.y + 23.0), tune_prompt, 12, GameConfig.COLOR_UI_GOLD, GameConfig.COLOR_UI_INK)

	# 3. 顶部紧凑短提示横幅
	if mode == ScreenMode.PLAYING and banner_timer > 0.0 and not banner_text.is_empty():
		var bw := clampf(float(banner_text.length()) * 9.0 + 36.0, 190.0, 420.0)
		var panel := Rect2(vp.x - bw - 14.0, 12.0, bw, 32.0)
		_draw_arcade_panel(c, panel, GameConfig.COLOR_UI_SURFACE, banner_color, GameConfig.COLOR_UI_BEVEL_BOT, 3.0, 2.0, banner_color, false)
		c.draw_rect(Rect2(panel.position.x + 5.0, panel.position.y + 7.0, 5.0, panel.size.y - 14.0), banner_color)
		_centered_text_shadow(c, font, Vector2(panel.get_center().x + 3.0, panel.position.y + 21.0), banner_text, 12, banner_color, GameConfig.COLOR_UI_INK)

	# 4. 撞门/受伤/开枪闪光
	if flash_alpha > 0.01:
		c.draw_rect(Rect2(Vector2.ZERO, vp), Color(flash_color.r, flash_color.g, flash_color.b, flash_alpha))

	# 5. 标题 / 胜利 / 死亡 覆盖界面
	if mode == ScreenMode.TITLE:
		_draw_title_screen(c, font, vp, mouse_pos)
	elif mode == ScreenMode.VICTORY:
		_draw_outcome_modal(c, font, vp, mouse_pos, true)
	elif mode == ScreenMode.GAMEOVER:
		_draw_outcome_modal(c, font, vp, mouse_pos, false)


# ------------------------------------------------------------------------------
# 左上角 HUD 集群：R1/15 徽章 + 像素红心 HP + 鬼数牌 + KO/MODE 牌 + 8 段门锁进度条
# ------------------------------------------------------------------------------
func _draw_top_left_cluster(c: Control, font: Font) -> void:
	# 房间号金铜牌
	var room_rect := Rect2(20.0, 16.0, 114.0, 42.0)
	var room_is_final := room_number == GameConfig.VICTORY_ROOM_COUNT and not is_endless_run
	var r_bg := GameConfig.COLOR_UI_GOLD if not is_endless_run else GameConfig.COLOR_GHOST_BLINKER
	var r_top := GameConfig.COLOR_UI_GOLD_TOP if not is_endless_run else GameConfig.COLOR_TEXT_MAIN
	var r_bot := GameConfig.COLOR_UI_GOLD_BOT if not is_endless_run else GameConfig.COLOR_UI_BEVEL_BOT
	_draw_arcade_panel(c, room_rect, r_bg, r_top, r_bot, 4.0, 3.0, GameConfig.COLOR_UI_INK, false)
	var room_txt := ("INF R%d" % room_number) if is_endless_run else ("R%d/%d" % [room_number, GameConfig.VICTORY_ROOM_COUNT])
	var r_txt_col := GameConfig.COLOR_UI_INK
	if room_is_final and int(Time.get_ticks_msec() / 220) % 2 == 0:
		r_txt_col = GameConfig.COLOR_UI_CRIMSON_BOT
	_centered_text(c, font, Vector2(room_rect.get_center().x, room_rect.position.y + 27.0), room_txt, 17, r_txt_col)

	# 像素红心 HP 面板
	var shown_max := clampi(max_hp, 1, 8)
	var heart_step := 23.0
	var hp_w := 24.0 + float(shown_max) * heart_step + 44.0
	var hp_rect := Rect2(144.0, 16.0, hp_w, 42.0)
	_draw_arcade_panel(c, hp_rect, GameConfig.COLOR_UI_SURFACE, GameConfig.COLOR_UI_BEVEL_TOP, GameConfig.COLOR_UI_BEVEL_BOT, 4.0, 3.0, GameConfig.COLOR_UI_BEVEL_TOP, true)
	for i in range(shown_max):
		var filled := i < hp
		var hpos := Vector2(hp_rect.position.x + 12.0 + float(i) * heart_step, hp_rect.position.y + 12.0)
		_draw_pixel_heart(c, hpos, filled, false)
	_text_shadow(c, font, Vector2(hp_rect.end.x - 42.0, hp_rect.position.y + 26.0), "%d/%d" % [hp, max_hp], 13, GameConfig.COLOR_TEXT_MAIN, GameConfig.COLOR_UI_INK)

	# 鬼数绯红警报徽章
	var g_x := hp_rect.end.x + 10.0
	var g_rect := Rect2(g_x, 16.0, 114.0, 42.0)
	_draw_arcade_panel(c, g_rect, GameConfig.COLOR_UI_CRIMSON, GameConfig.COLOR_UI_CRIMSON_TOP, GameConfig.COLOR_UI_CRIMSON_BOT, 4.0, 3.0, GameConfig.COLOR_UI_INK, false)
	var ghost_pal := {
		"K": GameConfig.COLOR_UI_INK,
		"W": GameConfig.COLOR_TEXT_MAIN,
		"E": GameConfig.COLOR_UI_INK,
	}
	_draw_pixel_sprite(c, Vector2(g_rect.position.x + 10.0, g_rect.position.y + 12.0), 2.3, ICON_GHOST, ghost_pal)
	_text(c, font, Vector2(g_rect.position.x + 34.0, g_rect.position.y + 26.0), "G×%d L%d" % [ghost_alive_count, ghost_level], 13, GameConfig.COLOR_UI_INK)

	# KO & 模式小徽章
	var ko_rect := Rect2(g_rect.end.x + 10.0, 16.0, 118.0, 42.0)
	var m_col := GameConfig.COLOR_UI_GOLD if is_inherit_run else GameConfig.COLOR_UI_CYAN
	_draw_arcade_panel(c, ko_rect, GameConfig.COLOR_UI_SURFACE, m_col, GameConfig.COLOR_UI_BEVEL_BOT, 4.0, 3.0, m_col, false)
	_centered_text_shadow(c, font, Vector2(ko_rect.get_center().x, ko_rect.position.y + 19.0), "KO %d" % kills_total, 13, GameConfig.COLOR_TEXT_MAIN, GameConfig.COLOR_UI_INK)
	var mode_lbl := "ENDLESS" if is_endless_run else ("KEEP" if is_inherit_run else "PURE")
	_centered_text(c, font, Vector2(ko_rect.get_center().x, ko_rect.position.y + 34.0), mode_lbl, 10, m_col)

	# 第二行：紧凑门锁进度条（取消 11s 划水保底，改显 KEY / KO 硬核目标！）
	var door_rect := Rect2(20.0, 66.0, 356.0, 28.0)
	var d_top := GameConfig.COLOR_UI_READY if doors_unlocked else GameConfig.COLOR_UI_BEVEL_TOP
	_draw_arcade_panel(c, door_rect, GameConfig.COLOR_UI_SURFACE, d_top, GameConfig.COLOR_UI_BEVEL_BOT, 3.0, 3.0, d_top, false)
	var lock_pal := {
		"G": GameConfig.COLOR_UI_GOLD,
		"O": GameConfig.COLOR_UI_READY,
		"K": GameConfig.COLOR_UI_INK,
	}
	_draw_pixel_sprite(c, Vector2(door_rect.position.x + 10.0, door_rect.position.y + 6.0), 2.0, ICON_LOCK_OPEN if doors_unlocked else ICON_LOCK_CLOSED, lock_pal)
	_text(c, font, Vector2(door_rect.position.x + 32.0, door_rect.position.y + 19.0), "DOOR", 11, GameConfig.COLOR_TEXT_SUB)
	var prog := 1.0 if doors_unlocked else clampf(float(kills_total) / maxf(float(kills_total + ghost_alive_count), 1.0), 0.0, 0.92)
	var bar_rect := Rect2(door_rect.position.x + 76.0, door_rect.position.y + 6.0, 186.0, 16.0)
	_draw_segmented_bar(c, bar_rect, 8, prog, GameConfig.COLOR_UI_READY if doors_unlocked else GameConfig.COLOR_UI_CRIMSON, GameConfig.COLOR_UI_GOLD)
	var status_txt := "OPEN!" if doors_unlocked else "KEY / KO"
	var status_col := GameConfig.COLOR_UI_READY if doors_unlocked else GameConfig.COLOR_UI_GOLD
	if doors_unlocked and int(Time.get_ticks_msec() / 220) % 2 == 0:
		status_col = GameConfig.COLOR_TEXT_MAIN
	_text_shadow(c, font, Vector2(bar_rect.end.x + 8.0, door_rect.position.y + 19.0), status_txt, 11, status_col, GameConfig.COLOR_UI_INK)


# ------------------------------------------------------------------------------
# 底部左下：超紧凑 2 格武器条（高仅 68px，精简为 BARRETT + FRY PAN）
# ------------------------------------------------------------------------------
func _draw_weapon_dock(c: Control, font: Font, mouse_pos: Vector2) -> void:
	var dock := Rect2(14.0, 640.0, 190.0, 68.0)
	_draw_arcade_panel(c, dock, GameConfig.COLOR_UI_SURFACE, GameConfig.COLOR_UI_BEVEL_TOP, GameConfig.COLOR_UI_BEVEL_BOT, 3.0, 2.0, GameConfig.COLOR_UI_BEVEL_TOP, false)

	var slot_w := 86.0
	var slot_h := 56.0
	var gap := 6.0
	var start_x := dock.position.x + 6.0
	var start_y := dock.position.y + 6.0

	for i in range(weapon_slots.size()):
		var slot: Dictionary = weapon_slots[i]
		var srect := Rect2(start_x + float(i) * (slot_w + gap), start_y, slot_w, slot_h)
		_draw_weapon_slot_card(c, font, srect, slot, i + 1, srect.has_point(mouse_pos))


func _draw_weapon_slot_card(c: Control, font: Font, base_rect: Rect2, slot: Dictionary, idx: int, hovered: bool) -> void:
	var level: int = int(slot.get("level", 0))
	var active: bool = bool(slot.get("active", false))
	var cd_ratio: float = clampf(float(slot.get("cd_ratio", 0.0)), 0.0, 1.0)
	var cd_left: float = float(slot.get("cd_left", 0.0))
	var col: Color = slot.get("color", GameConfig.COLOR_TEXT_SUB)
	var bot_col: Color = slot.get("bevel_bot", GameConfig.COLOR_UI_BEVEL_BOT)
	var icon_path: String = str(slot.get("icon_path", ""))
	var mini_scale := 1.05 if idx == 1 else 1.2

	if level <= 0:
		_draw_well(c, base_rect, GameConfig.COLOR_UI_WELL)
		_text(c, font, Vector2(base_rect.position.x + 5.0, base_rect.position.y + 13.0), "[%d]" % idx, 9, GameConfig.COLOR_TEXT_SUB)
		if not icon_path.is_empty():
			SpriteAtlas.draw_centered_sprite(c, icon_path, base_rect.get_center() + Vector2(0, 2.0), mini_scale, 0.0, false, Color(0.28, 0.30, 0.45, 0.35))
		return

	var lift := Vector2(0.0, -2.0) if active else (Vector2(0.0, -1.0) if hovered else Vector2.ZERO)
	var r := Rect2(base_rect.position + lift, base_rect.size)
	var bg := GameConfig.COLOR_UI_SURFACE_ALT if active else GameConfig.COLOR_UI_SURFACE
	var top_b := col if active else Color(col.r * 0.72, col.g * 0.72, col.b * 0.72, 1.0)
	_draw_arcade_panel(c, r, bg, top_b, bot_col, 2.0, 2.0, col, false)

	var key_r := Rect2(r.position.x + 4.0, r.position.y + 4.0, 18.0, 13.0)
	c.draw_rect(key_r, col)
	c.draw_rect(key_r, GameConfig.COLOR_UI_INK, false, 1.5)
	_centered_text(c, font, Vector2(key_r.get_center().x, key_r.position.y + 10.0), str(idx), 9, GameConfig.COLOR_UI_INK)

	var evo := "*" if level >= 5 else ("+" if level >= 3 else "")
	_right_text(c, font, Vector2(r.end.x - 5.0, r.position.y + 14.0), "L%d%s" % [level, evo], 9, GameConfig.COLOR_UI_GOLD if level >= 3 else GameConfig.COLOR_TEXT_MAIN)

	var icon_mod := Color.WHITE if (active or cd_ratio <= 0.01) else Color(0.62, 0.65, 0.78, 0.90)
	if not icon_path.is_empty():
		SpriteAtlas.draw_centered_sprite(c, icon_path, Vector2(r.position.x + 30.0, r.position.y + 34.0), mini_scale, 0.0, false, icon_mod)

	if cd_ratio > 0.01:
		_draw_diagonal_cooldown_mask(c, Rect2(r.position.x + 2.0, r.position.y + 18.0, r.size.x - 4.0, r.size.y - 24.0), cd_ratio)
	var state_txt := ("%.1f" % cd_left) if cd_ratio > 0.01 else "RDY"
	var state_col := GameConfig.COLOR_UI_CRIMSON if cd_ratio > 0.01 else GameConfig.COLOR_UI_READY
	_right_text(c, font, Vector2(r.end.x - 5.0, r.end.y - 9.0), state_txt, 9, state_col)

	var bar_bg := Rect2(r.position.x + 4.0, r.end.y - 6.0, r.size.x - 8.0, 3.0)
	c.draw_rect(bar_bg, GameConfig.COLOR_UI_WELL)
	c.draw_rect(Rect2(bar_bg.position, Vector2(bar_bg.size.x * (1.0 - cd_ratio), bar_bg.size.y)), col)


# ------------------------------------------------------------------------------
# 底部中左：超紧凑 3 格逃生道具条 + DASH 细槽（高仅 68px）
# ------------------------------------------------------------------------------
func _draw_escape_dock(c: Control, font: Font) -> void:
	var dock := Rect2(216.0, 640.0, 260.0, 68.0)
	_draw_arcade_panel(c, dock, GameConfig.COLOR_UI_SURFACE, GameConfig.COLOR_UI_BEVEL_TOP, GameConfig.COLOR_UI_BEVEL_BOT, 3.0, 2.0, GameConfig.COLOR_UI_BEVEL_TOP, false)

	var slot_w := 78.0
	var slot_h := 40.0
	var gap := 7.0
	var sx := dock.position.x + 6.0
	var sy := dock.position.y + 6.0
	for i in range(item_slots.size()):
		var slot: Dictionary = item_slots[i]
		var r := Rect2(sx + float(i) * (slot_w + gap), sy, slot_w, slot_h)
		_draw_item_slot_card(c, font, r, slot)

	# 底部超薄 DASH [SHIFT] / MELD 能量条
	var m_phase := int(mimic_state.get("phase", 0))
	var m_active := m_phase == PlayerEntity.MimicPhase.TUNING or m_phase == PlayerEntity.MimicPhase.HIDDEN
	var dy := dock.end.y - 17.0
	if m_active:
		var t_left := float(mimic_state.get("time_left", 0.0))
		var t_max := maxf(float(mimic_state.get("time_max", 1.0)), 0.1)
		var m_ratio := clampf(t_left / t_max, 0.0, 1.0)
		var warn := m_ratio < 0.28 and int(Time.get_ticks_msec() / 120) % 2 == 0
		_text(c, font, Vector2(dock.position.x + 7.0, dy + 10.0), "TUNE" if m_phase == PlayerEntity.MimicPhase.TUNING else "MELD", 9, GameConfig.COLOR_UI_CRIMSON if warn else GameConfig.COLOR_UI_READY)
		var meld_bar := Rect2(dock.position.x + 42.0, dy, 166.0, 12.0)
		_draw_segmented_bar(c, meld_bar, 5, m_ratio, GameConfig.COLOR_UI_CRIMSON if warn else GameConfig.COLOR_UI_READY, GameConfig.COLOR_UI_GOLD)
		_right_text(c, font, Vector2(dock.end.x - 7.0, dy + 10.0), "%.1fs" % t_left, 9, GameConfig.COLOR_UI_CRIMSON if warn else GameConfig.COLOR_TEXT_MAIN)
	else:
		_text(c, font, Vector2(dock.position.x + 7.0, dy + 10.0), "DASH", 9, GameConfig.COLOR_GOLD)
		var dash_bar := Rect2(dock.position.x + 42.0, dy, 134.0, 12.0)
		_draw_segmented_bar(c, dash_bar, 5, 1.0 - dash_cd_ratio, GameConfig.COLOR_UI_CYAN, GameConfig.COLOR_UI_READY)
		_right_text(c, font, Vector2(dock.end.x - 6.0, dy + 10.0), "RMB/SHIFT/F", 8, GameConfig.COLOR_TEXT_SUB)


func _draw_item_slot_card(c: Control, font: Font, r: Rect2, slot: Dictionary) -> void:
	var level: int = int(slot.get("level", 0))
	var active: bool = bool(slot.get("active", false))
	var cd_ratio: float = clampf(float(slot.get("cd_ratio", 0.0)), 0.0, 1.0)
	var cd_left: float = float(slot.get("cd_left", 0.0))
	var col: Color = slot.get("color", GameConfig.COLOR_TEXT_SUB)
	var bot_col: Color = slot.get("bevel_bot", GameConfig.COLOR_UI_BEVEL_BOT)
	var code: String = str(slot.get("label", "SPR"))

	if level <= 0:
		_draw_well(c, r, GameConfig.COLOR_UI_WELL)
		_centered_text(c, font, Vector2(r.get_center().x, r.get_center().y + 3.0), code, 9, Color(GameConfig.COLOR_TEXT_SUB.r, GameConfig.COLOR_TEXT_SUB.g, GameConfig.COLOR_TEXT_SUB.b, 0.45))
		return

	_draw_arcade_panel(c, r, GameConfig.COLOR_UI_SURFACE_ALT if active else GameConfig.COLOR_UI_SURFACE, col if active else GameConfig.COLOR_UI_BEVEL_TOP, bot_col, 2.0, 2.0, col, false)

	# 左侧点阵像素小图标（2px 方点）
	var ipos := Vector2(r.position.x + 8.0, r.position.y + 11.0)
	match code:
		"SPR":
			_draw_pixel_sprite(c, ipos, 2.0, ICON_SPRING, {
				"C": GameConfig.COLOR_UI_CYAN,
				"L": GameConfig.COLOR_UI_CYAN_TOP,
				"W": GameConfig.COLOR_TEXT_MAIN,
				"S": GameConfig.COLOR_UI_BEVEL_TOP,
				"K": GameConfig.COLOR_UI_INK,
			})
		"JET":
			_draw_pixel_sprite(c, ipos, 2.0, ICON_JETPACK, {
				"G": GameConfig.COLOR_UI_GOLD,
				"W": GameConfig.COLOR_UI_GOLD_TOP,
				"S": GameConfig.COLOR_UI_BEVEL_TOP,
				"F": GameConfig.COLOR_BARRETT,
				"O": GameConfig.COLOR_UI_CRIMSON,
				"Y": GameConfig.COLOR_UI_GOLD,
			})
		"ICE":
			_draw_pixel_sprite(c, ipos, 2.0, ICON_FREEZE, {
				"W": GameConfig.COLOR_TEXT_MAIN,
				"C": GameConfig.COLOR_UI_CYAN,
			})

	_right_text(c, font, Vector2(r.end.x - 5.0, r.position.y + 14.0), "L%d" % level, 9, GameConfig.COLOR_UI_GOLD if active else GameConfig.COLOR_TEXT_SUB)
	if cd_ratio > 0.01:
		_draw_diagonal_cooldown_mask(c, Rect2(r.position.x + 2.0, r.position.y + 2.0, r.size.x - 4.0, r.size.y - 4.0), cd_ratio)
	_right_text(c, font, Vector2(r.end.x - 5.0, r.end.y - 7.0), ("%.1f" % cd_left) if cd_ratio > 0.01 else code, 9, GameConfig.COLOR_UI_CRIMSON if cd_ratio > 0.01 else (col if active else GameConfig.COLOR_TEXT_MAIN))


# ------------------------------------------------------------------------------
# 底部右下：迷你铆钉雷达（面积缩小 >55%，解放右下方战斗空间）
# ------------------------------------------------------------------------------
func _draw_minimap_panel(c: Control, font: Font, vp: Vector2) -> void:
	var mw := 158.0
	var mh := 82.0
	var outer := Rect2(vp.x - mw - 28.0, vp.y - mh - 36.0, mw + 14.0, mh + 26.0)
	_draw_arcade_panel(c, outer, GameConfig.COLOR_UI_SURFACE, GameConfig.COLOR_UI_BEVEL_TOP, GameConfig.COLOR_UI_BEVEL_BOT, 3.0, 2.0, GameConfig.COLOR_UI_CYAN, false)

	_text(c, font, Vector2(outer.position.x + 7.0, outer.position.y + 14.0), "RADAR", 9, GameConfig.COLOR_UI_CYAN)
	var m_lbl := map_name if map_name.length() <= 14 else map_name.substr(0, 13) + "."
	_right_text(c, font, Vector2(outer.end.x - 7.0, outer.position.y + 14.0), m_lbl, 8, GameConfig.COLOR_UI_GOLD)

	var well := Rect2(outer.position.x + 7.0, outer.position.y + 19.0, mw, mh)
	_draw_well(c, well, GameConfig.COLOR_UI_WELL)

	var room := (nav_layout.get("bounds_rect", GameConfig.ROOM_RECT) as Rect2) if not nav_layout.is_empty() else GameConfig.ROOM_RECT
	var scale_v := Vector2(mw / room.size.x, mh / room.size.y)

	# 非平面地图同步渲染高台 / 深坑 / 斜坡 / 高墙 / 内闸状态！
	if not nav_layout.is_empty():
		for sf in nav_layout.get("surfaces", []):
			var sd: Dictionary = sf
			var sr: Rect2 = sd["rect"]
			var sx := well.position.x + (sr.position.x - room.position.x) * scale_v.x
			var sy := well.position.y + (sr.position.y - room.position.y) * scale_v.y
			var kind: int = int(sd["kind"])
			var scol := GameConfig.COLOR_UI_SURFACE_ALT
			if kind == MapSchema.SurfaceKind.PIT:
				scol = Color("#05040c")
			elif kind == MapSchema.SurfaceKind.SLOPE:
				scol = GameConfig.COLOR_UI_CYAN_BOT
			elif float(sd.get("z", 0.0)) > 1.0:
				scol = Color("#46527d")
			c.draw_rect(Rect2(sx, sy, maxf(sr.size.x * scale_v.x, 2.0), maxf(sr.size.y * scale_v.y, 2.0)), scol)
		for wd in nav_layout.get("walls", []):
			var wr: Rect2 = wd["rect"]
			var wx := well.position.x + (wr.position.x - room.position.x) * scale_v.x
			var wy := well.position.y + (wr.position.y - room.position.y) * scale_v.y
			var is_hi := int(wd.get("kind", 0)) == MapSchema.WallKind.HIGH_WALL
			c.draw_rect(Rect2(wx, wy, maxf(wr.size.x * scale_v.x, 2.0), maxf(wr.size.y * scale_v.y, 2.0)), GameConfig.COLOR_UI_INK if is_hi else GameConfig.COLOR_UI_BEVEL_TOP)
		for gt in nav_layout.get("gates", []):
			var gd: Dictionary = gt
			var gr: Rect2 = gd["rect"]
			var gx := well.position.x + (gr.position.x - room.position.x) * scale_v.x
			var gy := well.position.y + (gr.position.y - room.position.y) * scale_v.y
			var g_open := bool(nav_open_gates.get(str(gd["id"]), false))
			c.draw_rect(Rect2(gx, gy, maxf(gr.size.x * scale_v.x, 3.0), maxf(gr.size.y * scale_v.y, 3.0)), GameConfig.COLOR_UI_READY if g_open else GameConfig.COLOR_UI_CRIMSON)

	for obs in nav_obstacles:
		var ox := well.position.x + (obs.position.x - room.position.x) * scale_v.x
		var oy := well.position.y + (obs.position.y - room.position.y) * scale_v.y
		c.draw_rect(Rect2(ox, oy, maxf(obs.size.x * scale_v.x, 2.0), maxf(obs.size.y * scale_v.y, 2.0)), GameConfig.COLOR_UI_BEVEL_TOP)

	for sp in nav_springs:
		var p: Vector2 = sp["pos"]
		var mp := well.position + (p - room.position) * scale_v
		c.draw_rect(Rect2(mp - Vector2(1.5, 1.5), Vector2(3, 3)), GameConfig.COLOR_SPRING)

	for pk in nav_pickups:
		if bool(pk["taken"]):
			continue
		var p: Vector2 = pk["pos"]
		var mp := well.position + (p - room.position) * scale_v
		var is_w: bool = str(pk.get("kind", "item")) == "weapon"
		var col := GameConfig.get_weapon_color(int(pk["weapon"])) if is_w else GameConfig.get_item_color(int(pk["item"]))
		c.draw_rect(Rect2(mp - Vector2(2, 2), Vector2(4, 4)), col)

	for door in nav_doors:
		var dp: Vector2 = door.get("pos", Vector2(float(door.get("center_x", room.get_center().x)), room.position.y))
		var mp := well.position + (dp - room.position) * scale_v
		var meta := GameConfig.get_door_meta(int(door["type"]))
		var dc: Color = meta["color"] if doors_unlocked else GameConfig.COLOR_DOOR_LOCKED
		c.draw_rect(Rect2(mp.x - 4.0, mp.y - 3.0, 8.0, 6.0), dc)

	if not doors_unlocked and nav_lock_pos.x >= 0.0:
		var lp := well.position + (nav_lock_pos - room.position) * scale_v
		c.draw_rect(Rect2(lp - Vector2(3, 3), Vector2(6, 6)), GameConfig.COLOR_UI_GOLD)

	for g in nav_ghosts:
		var gp := well.position + ((g["pos"] as Vector2) - room.position) * scale_v
		var gtype: int = int(g.get("type", GameConfig.GhostType.WRAITH))
		var g_col := GameConfig.COLOR_GHOST_FLEE if bool(g["flee"]) else GameConfig.get_ghost_type_color(gtype)
		if bool(g["spawning"]):
			g_col.a = 0.45 + absf(sin(Time.get_ticks_msec() * 0.015)) * 0.5
		var s := 6.0 if gtype == GameConfig.GhostType.BRUTE else 5.0
		c.draw_rect(Rect2(gp - Vector2(s * 0.5, s * 0.5), Vector2(s, s)), g_col)

	var pp := well.position + (nav_player_pos - room.position) * scale_v
	c.draw_rect(Rect2(pp - Vector2(3, 3), Vector2(6, 6)), GameConfig.COLOR_UI_CYAN)


# ------------------------------------------------------------------------------
# 起承转合：切房硬边街机幕帘拉开 + 简洁章节标题牌（2.0s 自动收起）
# ------------------------------------------------------------------------------
func _draw_stage_intro(c: Control, font: Font, vp: Vector2) -> void:
	var elapsed := _intro_duration - _intro_timer
	# 前 0.48s 左右硬边像素幕帘向两侧拉开
	if elapsed < 0.48:
		var open_t := clampf(elapsed / 0.48, 0.0, 1.0)
		var curtain_w := vp.x * 0.5 * (1.0 - open_t * open_t)
		if curtain_w > 2.0:
			c.draw_rect(Rect2(0.0, 0.0, curtain_w, vp.y), GameConfig.COLOR_UI_INK)
			c.draw_rect(Rect2(vp.x - curtain_w, 0.0, curtain_w, vp.y), GameConfig.COLOR_UI_INK)
			c.draw_rect(Rect2(curtain_w - 4.0, 0.0, 4.0, vp.y), GameConfig.COLOR_UI_GOLD)
			c.draw_rect(Rect2(vp.x - curtain_w, 0.0, 4.0, vp.y), GameConfig.COLOR_UI_GOLD)

	# 顶部居中简洁章节牌（0.2s 弹出，1.6s 后上收）
	var card_alpha := clampf(minf(elapsed * 4.0, _intro_timer * 2.5), 0.0, 1.0)
	if card_alpha > 0.05:
		var cw := clampf(float(_intro_title.length()) * 13.0 + 48.0, 340.0, 560.0)
		var slide_y := lerpf(-44.0, 82.0, card_alpha)
		var card := Rect2(vp.x * 0.5 - cw * 0.5, slide_y, cw, 54.0)
		_draw_arcade_panel(c, card, GameConfig.COLOR_UI_SURFACE, GameConfig.COLOR_UI_GOLD, GameConfig.COLOR_UI_GOLD_BOT, 4.0, 3.0, GameConfig.COLOR_UI_GOLD, true)
		_centered_text_shadow(c, font, Vector2(card.get_center().x, card.position.y + 24.0), _intro_title, 18, GameConfig.COLOR_UI_GOLD, GameConfig.COLOR_UI_INK)
		_centered_text(c, font, Vector2(card.get_center().x, card.position.y + 42.0), _intro_sub, 10, GameConfig.COLOR_TEXT_SUB)


# ------------------------------------------------------------------------------
# 街机标题画面 TITLE（重金属大匾额 + PLAY NOW 大按钮 + 立体键帽图例）
# ------------------------------------------------------------------------------
func _draw_title_screen(c: Control, font: Font, vp: Vector2, mouse_pos: Vector2) -> void:
	# 适度透出实时像素迷宫背景，营造复古街机待机演示画面感
	c.draw_rect(Rect2(Vector2.ZERO, vp), Color(GameConfig.COLOR_UI_SURFACE.r, GameConfig.COLOR_UI_SURFACE.g, GameConfig.COLOR_UI_SURFACE.b, 0.72))
	var step := 64.0
	var gx := 0.0
	while gx < vp.x:
		c.draw_line(Vector2(gx, 0), Vector2(gx, vp.y), Color(GameConfig.COLOR_UI_GRID.r, GameConfig.COLOR_UI_GRID.g, GameConfig.COLOR_UI_GRID.b, 0.45), 1.0)
		gx += step
	var gy := 0.0
	while gy < vp.y:
		c.draw_line(Vector2(0, gy), Vector2(vp.x, gy), Color(GameConfig.COLOR_UI_GRID.r, GameConfig.COLOR_UI_GRID.g, GameConfig.COLOR_UI_GRID.b, 0.45), 1.0)
		gy += step

	# 顶部机台遥测条
	var fps_bar := Rect2(24.0, 20.0, 210.0, 34.0)
	_draw_arcade_panel(c, fps_bar, GameConfig.COLOR_UI_SURFACE_ALT, GameConfig.COLOR_UI_BEVEL_TOP, GameConfig.COLOR_UI_BEVEL_BOT, 3.0, 3.0, GameConfig.COLOR_UI_BEVEL_TOP, false)
	c.draw_rect(Rect2(fps_bar.position.x + 12.0, fps_bar.position.y + 12.0, 10.0, 10.0), GameConfig.COLOR_UI_READY)
	c.draw_rect(Rect2(fps_bar.position.x + 12.0, fps_bar.position.y + 12.0, 10.0, 10.0), GameConfig.COLOR_UI_INK, false, 1.5)
	_text(c, font, Vector2(fps_bar.position.x + 30.0, fps_bar.position.y + 22.0), "1280x720 · 60FPS", 12, GameConfig.COLOR_TEXT_MAIN)

	var hi_bar := Rect2(vp.x - 364.0, 20.0, 340.0, 34.0)
	_draw_arcade_panel(c, hi_bar, GameConfig.COLOR_UI_SURFACE_ALT, GameConfig.COLOR_UI_BEVEL_TOP, GameConfig.COLOR_UI_BEVEL_BOT, 3.0, 3.0, GameConfig.COLOR_UI_BEVEL_TOP, false)
	_centered_text(c, font, Vector2(hi_bar.get_center().x, hi_bar.position.y + 22.0), "BEST PURE R%d  |  KEEP R%d  |  CREDIT 01" % [best_room_pure, best_room_inherit], 11, GameConfig.COLOR_UI_GOLD)

	# 中央重金属大匾额
	var plaque := Rect2(vp.x * 0.5 - 430.0, 140.0, 860.0, 250.0)
	_draw_arcade_panel(c, plaque, GameConfig.COLOR_UI_SURFACE, GameConfig.COLOR_UI_BEVEL_TOP, GameConfig.COLOR_UI_BEVEL_BOT, 8.0, 4.0, GameConfig.COLOR_UI_GOLD, true)

	# 顶徽章行：像素鬼 + 青色招牌 + 巴雷特剪影
	var tag_r := Rect2(plaque.get_center().x - 165.0, plaque.position.y + 28.0, 330.0, 30.0)
	_draw_arcade_panel(c, tag_r, GameConfig.COLOR_UI_CYAN, GameConfig.COLOR_UI_CYAN_TOP, GameConfig.COLOR_UI_CYAN_BOT, 3.0, 3.0, GameConfig.COLOR_UI_INK, false)
	_centered_text(c, font, Vector2(tag_r.get_center().x, tag_r.position.y + 20.0), "ROGUELITE CHASE & COUNTER", 12, GameConfig.COLOR_UI_INK)
	_draw_pixel_sprite(c, Vector2(tag_r.position.x - 48.0, tag_r.position.y + 2.0), 3.4, ICON_GHOST, {
		"K": GameConfig.COLOR_UI_INK,
		"W": GameConfig.COLOR_UI_CYAN,
		"E": GameConfig.COLOR_UI_INK,
	})
	SpriteAtlas.draw_centered_sprite(c, "res://assets/sprites/weapon_barrett.png", Vector2(tag_r.end.x + 56.0, tag_r.get_center().y), 1.6)

	# 多层像素硬阴影主标题
	var t_pos := Vector2(plaque.get_center().x, plaque.position.y + 138.0)
	_centered_text(c, font, t_pos + Vector2(6.0, 6.0), "SHAPE UP: GHOST RUN", 54, GameConfig.COLOR_UI_CRIMSON_BOT)
	_centered_text(c, font, t_pos + Vector2(3.0, 3.0), "SHAPE UP: GHOST RUN", 54, GameConfig.COLOR_UI_INK)
	_centered_text(c, font, t_pos, "SHAPE UP: GHOST RUN", 54, GameConfig.COLOR_UI_GOLD)

	_centered_text(c, font, Vector2(plaque.get_center().x, plaque.position.y + 186.0), "CHROMA MIMIC · 2 SKILL WEAPONS · 5 GIANT MAPS", 15, GameConfig.COLOR_TEXT_MAIN)
	_centered_text(c, font, Vector2(plaque.get_center().x, plaque.position.y + 216.0), "GHOST MAZE · GIANT TOILET · MECH KEYBOARD · BATHHOUSE · POCKET WATCH", 12, GameConfig.COLOR_TEXT_SUB)

	# 主按钮 PLAY NOW
	var btn := _get_title_play_rect()
	var hovered := btn.has_point(mouse_pos)
	var b_draw := Rect2(btn.position + (Vector2(-1.0, -2.0) if hovered else Vector2.ZERO), btn.size)
	var b_top := GameConfig.COLOR_TEXT_MAIN if hovered else GameConfig.COLOR_UI_GOLD_TOP
	_draw_arcade_panel(c, b_draw, GameConfig.COLOR_UI_GOLD, b_top, GameConfig.COLOR_UI_GOLD_BOT, 7.0 if hovered else 6.0, 4.0, GameConfig.COLOR_UI_INK, false)
	_draw_pixel_sprite(c, Vector2(b_draw.position.x + 68.0, b_draw.position.y + 19.0), 4.0, ICON_PLAY, {"K": GameConfig.COLOR_UI_INK})
	_centered_text(c, font, Vector2(b_draw.get_center().x + 18.0, b_draw.position.y + 42.0), "PLAY NOW", 28, GameConfig.COLOR_UI_INK)

	var pulse := 0.72 + absf(sin(Time.get_ticks_msec() * 0.005)) * 0.28
	_centered_text(c, font, Vector2(vp.x * 0.5, btn.end.y + 34.0), "PRESS [SPACE / ENTER] OR CLICK TO RUN", 13, Color(GameConfig.COLOR_UI_CYAN.r, GameConfig.COLOR_UI_CYAN.g, GameConfig.COLOR_UI_CYAN.b, pulse))

	# 底部 6 枚立体像素键帽图例条
	var legend := Rect2(vp.x * 0.5 - 510.0, 618.0, 1020.0, 64.0)
	_draw_arcade_panel(c, legend, GameConfig.COLOR_UI_SURFACE, GameConfig.COLOR_UI_BEVEL_TOP, GameConfig.COLOR_UI_BEVEL_BOT, 5.0, 3.0, GameConfig.COLOR_UI_BEVEL_TOP, true)
	var keys: Array[Dictionary] = [
		{"k": "WASD", "v": "MOVE", "c": GameConfig.COLOR_UI_GOLD},
		{"k": "LMB", "v": "FIRE", "c": GameConfig.COLOR_UI_CRIMSON},
		{"k": "1-2", "v": "WEAPONS", "c": GameConfig.COLOR_BARRETT},
		{"k": "SPACE", "v": "ESCAPE", "c": GameConfig.COLOR_UI_CYAN},
		{"k": "Q/E", "v": "CYCLE", "c": GameConfig.COLOR_UI_GOLD},
		{"k": "RMB", "v": "DASH/BLEND", "c": GameConfig.COLOR_UI_CYAN},
	]
	var kw := legend.size.x / float(keys.size())
	for i in range(keys.size()):
		var kd: Dictionary = keys[i]
		var cx := legend.position.x + kw * (float(i) + 0.5)
		var kr := Rect2(cx - 72.0, legend.position.y + 16.0, 64.0, 32.0)
		_draw_arcade_panel(c, kr, GameConfig.COLOR_UI_SURFACE_ALT, GameConfig.COLOR_UI_BEVEL_TOP, GameConfig.COLOR_UI_BEVEL_BOT, 3.0, 2.0, GameConfig.COLOR_UI_INK, false)
		_centered_text(c, font, Vector2(kr.get_center().x, kr.position.y + 21.0), str(kd["k"]), 12, kd["c"] as Color)
		_text(c, font, Vector2(kr.end.x + 8.0, kr.position.y + 21.0), str(kd["v"]), 12, GameConfig.COLOR_TEXT_MAIN)


# ------------------------------------------------------------------------------
# 通关胜利 & 死亡结算双卡街机弹窗
# ------------------------------------------------------------------------------
func _draw_outcome_modal(c: Control, font: Font, vp: Vector2, mouse_pos: Vector2, is_victory: bool) -> void:
	var dim := Color(0.05, 0.06, 0.12, 0.88) if is_victory else Color(0.08, 0.02, 0.05, 0.90)
	c.draw_rect(Rect2(Vector2.ZERO, vp), dim)

	var modal := Rect2(vp.x * 0.5 - 392.0, 148.0, 784.0, 428.0)
	var accent := GameConfig.COLOR_UI_GOLD if is_victory else GameConfig.COLOR_UI_CRIMSON
	var accent_top := GameConfig.COLOR_UI_GOLD_TOP if is_victory else GameConfig.COLOR_UI_CRIMSON_TOP
	var accent_bot := GameConfig.COLOR_UI_GOLD_BOT if is_victory else GameConfig.COLOR_UI_CRIMSON_BOT
	_draw_arcade_panel(c, modal, GameConfig.COLOR_UI_SURFACE, accent_top, accent_bot, 8.0, 4.0, accent, true)

	# 顶部状态徽章 + 主标题
	var badge := Rect2(modal.position.x + 28.0, modal.position.y + 24.0, 128.0, 30.0)
	_draw_arcade_panel(c, badge, accent, accent_top, accent_bot, 3.0, 3.0, GameConfig.COLOR_UI_INK, false)
	_centered_text(c, font, Vector2(badge.get_center().x, badge.position.y + 20.0), "VICTORY" if is_victory else "GAME OVER", 12, GameConfig.COLOR_UI_INK)

	var title_txt := ("RUN COMPLETE · R%d/%d" % [room_number, GameConfig.VICTORY_ROOM_COUNT]) if is_victory else ("CAUGHT · ROOM %d" % room_number)
	_text_shadow(c, font, Vector2(badge.end.x + 18.0, modal.position.y + 50.0), title_txt, 30, accent, GameConfig.COLOR_UI_INK)

	# 全局纪录暗井条
	var rec := Rect2(modal.position.x + 28.0, modal.position.y + 76.0, modal.size.x - 56.0, 40.0)
	_draw_well(c, rec, GameConfig.COLOR_UI_WELL)
	_text(c, font, Vector2(rec.position.x + 16.0, rec.position.y + 25.0), "BEST KEEP: R%d" % best_room_inherit, 13, GameConfig.COLOR_UI_GOLD)
	_text(c, font, Vector2(rec.position.x + 196.0, rec.position.y + 25.0), "BEST PURE: R%d" % best_room_pure, 13, GameConfig.COLOR_UI_CYAN)
	var mtag := "ENDLESS" if is_endless_run else ("KEEP" if is_inherit_run else "PURE")
	_right_text(c, font, Vector2(rec.end.x - 16.0, rec.position.y + 25.0), "MODE %s  ·  %d KOs" % [mtag, kills_total], 13, GameConfig.COLOR_TEXT_MAIN)

	# 左右双选卡片（命中矩形完全对齐 _get_gameover_keep_rect / _get_gameover_reset_rect）
	var keep_r := _get_gameover_keep_rect()
	var reset_r := _get_gameover_reset_rect()
	var can_left := is_victory or can_keep_loadout
	var hover_left := keep_r.has_point(mouse_pos) and can_left
	var hover_right := reset_r.has_point(mouse_pos)

	var l_title := "ENDLESS MODE" if is_victory else "KEEP WEAPONS"
	var l_sub := "KEEP ALL GEAR · ROOM 16+" if is_victory else ("CARRY OVER WEAPON & ITEM LEVELS" if can_keep_loadout else "NO EXTRA GEAR UNLOCKED YET")
	var l_btn := "ENDLESS MODE [E]" if is_victory else ("KEEP WEAPONS [E]" if can_keep_loadout else "LOCKED [NO GEAR]")
	var l_chips := shape_summary if is_victory else keep_summary
	_draw_choice_card(c, font, keep_r, l_title, l_sub, "[E]", "BEST KEEP: R%d" % best_room_inherit, l_chips, GameConfig.COLOR_UI_GOLD, GameConfig.COLOR_UI_GOLD_TOP, GameConfig.COLOR_UI_GOLD_BOT, l_btn, hover_left, not can_left)

	var r_chips := "PURE RANKED · BARRETT/PAN RESET · SPRING Lv1"
	_draw_choice_card(c, font, reset_r, "PURE RESTART", "FRESH RUN · NO CARRYOVER", "[R]", "BEST PURE: R%d" % best_room_pure, r_chips, GameConfig.COLOR_UI_CYAN, GameConfig.COLOR_UI_CYAN_TOP, GameConfig.COLOR_UI_CYAN_BOT, "PURE RESTART [R]", hover_right, false)

	var guard_txt := ("SELECT MODE (%.2fs GUARD)" % _panel_lock_timer) if _panel_lock_timer > 0.0 else "CLICK A CARD OR PRESS [E / R / ENTER]"
	_centered_text(c, font, Vector2(modal.get_center().x, modal.end.y - 22.0), guard_txt, 12, GameConfig.COLOR_TEXT_SUB)


func _draw_choice_card(
	c: Control,
	font: Font,
	base_rect: Rect2,
	title: String,
	subtitle: String,
	key_tag: String,
	stat_line: String,
	chips_src: String,
	accent: Color,
	accent_top: Color,
	accent_bot: Color,
	btn_label: String,
	hovered: bool,
	disabled: bool
) -> void:
	var r := Rect2(base_rect.position + (Vector2(-1.0, -2.0) if hovered else Vector2.ZERO), base_rect.size)
	if disabled:
		_draw_arcade_panel(c, r, GameConfig.COLOR_UI_SURFACE, GameConfig.COLOR_UI_EMPTY, GameConfig.COLOR_UI_WELL, 4.0, 4.0, GameConfig.COLOR_UI_EMPTY, true)
	else:
		_draw_arcade_panel(c, r, GameConfig.COLOR_UI_SURFACE_ALT, accent_top if hovered else accent, accent_bot, 7.0 if hovered else 6.0, 4.0, accent, true)

	var use_col := GameConfig.COLOR_TEXT_SUB if disabled else accent
	_text_shadow(c, font, Vector2(r.position.x + 18.0, r.position.y + 34.0), title, 18, use_col, GameConfig.COLOR_UI_INK)
	_text(c, font, Vector2(r.position.x + 18.0, r.position.y + 52.0), subtitle, 10, GameConfig.COLOR_TEXT_SUB)

	var key_r := Rect2(r.end.x - 56.0, r.position.y + 16.0, 38.0, 28.0)
	c.draw_rect(key_r, GameConfig.COLOR_UI_EMPTY if disabled else accent)
	c.draw_rect(key_r, GameConfig.COLOR_UI_INK, false, 2.5)
	_centered_text(c, font, Vector2(key_r.get_center().x, key_r.position.y + 19.0), key_tag, 12, GameConfig.COLOR_UI_INK)

	# 纪录条
	var sr := Rect2(r.position.x + 18.0, r.position.y + 66.0, r.size.x - 36.0, 30.0)
	_draw_well(c, sr, GameConfig.COLOR_UI_WELL)
	_text(c, font, Vector2(sr.position.x + 12.0, sr.position.y + 20.0), stat_line, 12, use_col)

	# 装备芯片标签（自动按 "·" / "|" 切分换行，永不溢框）
	var cx := r.position.x + 18.0
	var cy := r.position.y + 110.0
	var clean := chips_src.replace("|", "·")
	var parts := clean.split("·", false)
	var shown := 0
	for raw in parts:
		var chip := raw.strip_edges()
		if chip.is_empty():
			continue
		if shown >= 6:
			break
		var cw := clampf(float(chip.length()) * 7.2 + 16.0, 56.0, r.size.x - 36.0)
		if cx + cw > r.end.x - 18.0:
			cx = r.position.x + 18.0
			cy += 24.0
		if cy > r.end.y - 78.0:
			break
		var cr := Rect2(cx, cy, cw, 20.0)
		c.draw_rect(cr, GameConfig.COLOR_UI_SURFACE)
		c.draw_rect(cr, GameConfig.COLOR_UI_INK, false, 2.0)
		_centered_text(c, font, Vector2(cr.get_center().x, cr.position.y + 14.0), chip, 9, GameConfig.COLOR_TEXT_MAIN if not disabled else GameConfig.COLOR_TEXT_SUB)
		cx += cw + 6.0
		shown += 1

	# 底部立体大按钮
	var btn := Rect2(r.position.x + 18.0, r.end.y - 52.0, r.size.x - 36.0, 36.0)
	if disabled:
		_draw_arcade_panel(c, btn, GameConfig.COLOR_UI_EMPTY, GameConfig.COLOR_UI_BEVEL_TOP, GameConfig.COLOR_UI_WELL, 2.0, 3.0, GameConfig.COLOR_UI_INK, false)
		_centered_text(c, font, Vector2(btn.get_center().x, btn.position.y + 23.0), btn_label, 12, GameConfig.COLOR_TEXT_SUB)
	else:
		_draw_arcade_panel(c, btn, accent, accent_top if hovered else accent, accent_bot, 4.0 if hovered else 3.0, 3.0, GameConfig.COLOR_UI_INK, false)
		_centered_text(c, font, Vector2(btn.get_center().x, btn.position.y + 23.0), btn_label, 13, GameConfig.COLOR_UI_INK)


# ------------------------------------------------------------------------------
# 街机像素风复用绘图原语（0px 硬边 + 多层斜角 bevel + 四角铆钉 + 硬偏移阴影）
# ------------------------------------------------------------------------------
func _draw_arcade_panel(
	c: Control,
	rect: Rect2,
	bg: Color,
	bevel_top: Color,
	bevel_bot: Color,
	shadow_off: float,
	border_w: float,
	rivet_col: Color,
	draw_rivets: bool
) -> void:
	if shadow_off > 0.0:
		c.draw_rect(Rect2(rect.position + Vector2(shadow_off, shadow_off), rect.size), GameConfig.COLOR_UI_INK)
	c.draw_rect(rect, GameConfig.COLOR_UI_INK)

	var inner := rect.grow(-border_w)
	if inner.size.x <= 2.0 or inner.size.y <= 2.0:
		return
	c.draw_rect(inner, bg)

	var bw := minf(border_w, 3.0)
	# 顶/左亮斜角
	c.draw_rect(Rect2(inner.position.x, inner.position.y, inner.size.x, bw), bevel_top)
	c.draw_rect(Rect2(inner.position.x, inner.position.y, bw, inner.size.y), bevel_top)
	# 底/右暗斜角
	c.draw_rect(Rect2(inner.position.x, inner.end.y - bw, inner.size.x, bw), bevel_bot)
	c.draw_rect(Rect2(inner.end.x - bw, inner.position.y, bw, inner.size.y), bevel_bot)

	if draw_rivets and inner.size.x > 26.0 and inner.size.y > 26.0:
		var rs := 4.0 if rect.size.x < 300.0 else 5.0
		var pad := bw + 2.0
		var corners: Array[Vector2] = [
			Vector2(inner.position.x + pad, inner.position.y + pad),
			Vector2(inner.end.x - pad - rs, inner.position.y + pad),
			Vector2(inner.position.x + pad, inner.end.y - pad - rs),
			Vector2(inner.end.x - pad - rs, inner.end.y - pad - rs),
		]
		for cp in corners:
			c.draw_rect(Rect2(cp - Vector2(1, 1), Vector2(rs + 2.0, rs + 2.0)), GameConfig.COLOR_UI_INK)
			c.draw_rect(Rect2(cp, Vector2(rs, rs)), rivet_col)


func _draw_well(c: Control, rect: Rect2, bg: Color) -> void:
	c.draw_rect(rect, GameConfig.COLOR_UI_INK)
	var inner := rect.grow(-2.0)
	if inner.size.x <= 2.0 or inner.size.y <= 2.0:
		return
	c.draw_rect(inner, bg)
	c.draw_rect(Rect2(inner.position.x, inner.position.y, inner.size.x, 2.0), GameConfig.COLOR_UI_INK)
	c.draw_rect(Rect2(inner.position.x, inner.position.y, 2.0, inner.size.y), GameConfig.COLOR_UI_INK)
	c.draw_rect(Rect2(inner.position.x, inner.end.y - 2.0, inner.size.x, 2.0), GameConfig.COLOR_UI_EMPTY)
	c.draw_rect(Rect2(inner.end.x - 2.0, inner.position.y, 2.0, inner.size.y), GameConfig.COLOR_UI_EMPTY)


func _draw_segmented_bar(c: Control, rect: Rect2, segments: int, fill_ratio: float, active_col: Color, peak_col: Color) -> void:
	_draw_well(c, rect, GameConfig.COLOR_UI_WELL)
	var inner := rect.grow(-4.0)
	var gap := 2.0
	var seg_w := (inner.size.x - gap * float(segments - 1)) / float(segments)
	var lit := int(round(clampf(fill_ratio, 0.0, 1.0) * float(segments)))
	for i in range(segments):
		var sr := Rect2(inner.position.x + float(i) * (seg_w + gap), inner.position.y, seg_w, inner.size.y)
		if i < lit:
			var sc := peak_col if (i == lit - 1 and lit < segments) else active_col
			c.draw_rect(sr, sc)
			c.draw_rect(Rect2(sr.position.x, sr.position.y, sr.size.x, 2.0), GameConfig.COLOR_TEXT_MAIN)
		else:
			c.draw_rect(sr, GameConfig.COLOR_UI_EMPTY)


func _draw_diagonal_cooldown_mask(c: Control, rect: Rect2, ratio: float) -> void:
	var cov_h := rect.size.y * clampf(ratio, 0.0, 1.0)
	var top_r := Rect2(rect.position, Vector2(rect.size.x, cov_h))
	c.draw_rect(top_r, Color(GameConfig.COLOR_UI_INK.r, GameConfig.COLOR_UI_INK.g, GameConfig.COLOR_UI_INK.b, 0.72))
	var stripe_col := Color(GameConfig.COLOR_UI_SURFACE_ALT.r, GameConfig.COLOR_UI_SURFACE_ALT.g, GameConfig.COLOR_UI_SURFACE_ALT.b, 0.85)
	var y := top_r.position.y + 4.0
	while y < top_r.end.y - 2.0:
		c.draw_rect(Rect2(top_r.position.x + 2.0, y, top_r.size.x - 4.0, 3.0), stripe_col)
		y += 8.0
	c.draw_rect(Rect2(top_r.position.x, top_r.end.y - 2.0, top_r.size.x, 2.0), GameConfig.COLOR_UI_CRIMSON)


func _draw_pixel_heart(c: Control, pos: Vector2, filled: bool, gold_mode: bool) -> void:
	if not filled:
		_draw_pixel_sprite(c, pos, 2.0, ICON_HEART_EMPTY, {"E": GameConfig.COLOR_UI_EMPTY})
		return
	var pal := {
		"K": GameConfig.COLOR_UI_INK,
		"R": GameConfig.COLOR_UI_GOLD if gold_mode else GameConfig.COLOR_UI_CRIMSON,
		"H": GameConfig.COLOR_UI_GOLD_TOP if gold_mode else GameConfig.COLOR_UI_CRIMSON_TOP,
		"D": GameConfig.COLOR_UI_GOLD_BOT if gold_mode else GameConfig.COLOR_UI_CRIMSON_BOT,
	}
	_draw_pixel_sprite(c, pos, 2.0, ICON_HEART, pal)


func _draw_pixel_sprite(c: Control, origin: Vector2, px: float, rows: PackedStringArray, palette: Dictionary) -> void:
	for r_idx in range(rows.size()):
		var row := rows[r_idx]
		for c_idx in range(row.length()):
			var ch := row[c_idx]
			if ch == "." or not palette.has(ch):
				continue
			c.draw_rect(Rect2(origin.x + float(c_idx) * px, origin.y + float(r_idx) * px, px, px), palette[ch] as Color)


func _text(c: Control, font: Font, pos: Vector2, text: String, size: int, color: Color) -> void:
	if font != null:
		c.draw_string(font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)


func _text_shadow(c: Control, font: Font, pos: Vector2, text: String, size: int, color: Color, shadow_col: Color) -> void:
	if font == null:
		return
	c.draw_string(font, pos + Vector2(2.0, 2.0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, shadow_col)
	c.draw_string(font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)


func _right_text(c: Control, font: Font, right_baseline: Vector2, text: String, size: int, color: Color) -> void:
	if font == null:
		return
	var sz := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size)
	c.draw_string(font, Vector2(right_baseline.x - sz.x, right_baseline.y), text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)


func _centered_text(c: Control, font: Font, center: Vector2, text: String, size: int, color: Color) -> void:
	if font == null:
		return
	var sz := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size)
	c.draw_string(font, center - Vector2(sz.x * 0.5, 0.0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)


func _centered_text_shadow(c: Control, font: Font, center: Vector2, text: String, size: int, color: Color, shadow_col: Color) -> void:
	if font == null:
		return
	var sz := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size)
	var p := center - Vector2(sz.x * 0.5, 0.0)
	c.draw_string(font, p + Vector2(2.0, 2.0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, shadow_col)
	c.draw_string(font, p, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)
