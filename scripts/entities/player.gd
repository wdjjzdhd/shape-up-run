class_name PlayerEntity
extends Node2D

## 2.5D 斜俯视百变果冻主角实体：平面位置由 position 控制，垂直高度由 z_height 控制。
## 核心机制：Space 逃生道具，左键反击双武器（巴雷特 / 平底锅），Shift 冲刺附着调色拟态。

enum MimicPhase {
	NONE,
	TUNING,
	HIDDEN,
	BUSTED_STUN,
}

signal hp_changed(hp: int, max_hp: int)
signal item_changed(item_type: int, level: int)
signal weapon_changed(weapon_type: int, level: int)
signal freeze_wave_requested(world_pos: Vector2, radius: float, duration: float)
signal barrett_fired(origin: Vector2, dir: Vector2, damage: float, range_len: float, level: int)
signal pan_swung(origin: Vector2, dir: Vector2, radius: float, damage: float, crit_damage: float, knockback: float, level: int)
signal mimic_tuning_started(prop: Dictionary)
signal mimic_locked(tier: int, match_ratio: float, prop: Dictionary)
signal mimic_exited(reason: String, pos: Vector2, z: float, tier: int)
signal land_impact(world_pos: Vector2, strength: float)
signal dash_burst(world_pos: Vector2, color: Color)
signal sound_requested(sound_id: String)
signal fell_in_pit(zone: int, old_pos: Vector2)
signal died

var hp: int = GameConfig.PLAYER_MAX_HP
var max_hp: int = GameConfig.PLAYER_MAX_HP
var speed_bonus: float = 0.0

var ground_z: float = 0.0
var _shadow_visibility := 1.0
var z_height: float = 0.0
var z_velocity: float = 0.0
var _was_airborne: bool = false

var facing: Vector2 = Vector2.UP
var aim_dir: Vector2 = Vector2.RIGHT
var velocity_xy: Vector2 = Vector2.ZERO
var _knockback_vel: Vector2 = Vector2.ZERO
var _spring_horiz_vel: Vector2 = Vector2.ZERO

var current_item: int = GameConfig.ItemType.SPRING_BOOTS
var item_levels: Dictionary = {
	GameConfig.ItemType.SPRING_BOOTS: 1,
	GameConfig.ItemType.JETPACK: 0,
	GameConfig.ItemType.FREEZE_BOMB: 0,
}
var item_cooldowns: Dictionary = {
	GameConfig.ItemType.SPRING_BOOTS: 0.0,
	GameConfig.ItemType.JETPACK: 0.0,
	GameConfig.ItemType.FREEZE_BOMB: 0.0,
}
var item_cooldown_maxes: Dictionary = {
	GameConfig.ItemType.SPRING_BOOTS: GameConfig.SPRING_COOLDOWN,
	GameConfig.ItemType.JETPACK: GameConfig.JETPACK_COOLDOWN,
	GameConfig.ItemType.FREEZE_BOMB: GameConfig.FREEZE_COOLDOWN,
}

var current_weapon: int = GameConfig.WeaponType.NONE
var weapon_levels: Dictionary = {
	GameConfig.WeaponType.BARRETT: 0,
	GameConfig.WeaponType.PAN: 0,
}
var weapon_cooldowns: Dictionary = {
	GameConfig.WeaponType.BARRETT: 0.0,
	GameConfig.WeaponType.PAN: 0.0,
}
var weapon_cooldown_maxes: Dictionary = {
	GameConfig.WeaponType.BARRETT: GameConfig.BARRETT_COOLDOWN,
	GameConfig.WeaponType.PAN: GameConfig.PAN_COOLDOWN,
}
var _switch_lock_timer: float = 0.0
var _pan_visual_timer: float = 0.0

var _tune_mouse_x := 0.0
var _mimic_click := false
var _mimic_tile := StyleBoxFlat.new()
var _mimic_use_value: bool = false
var _mimic_target_val: float = 0.0
var _mimic_wall_normal: Vector2 = Vector2.ZERO
var _mimic_visual_offset: Vector2 = Vector2.ZERO
var mimic_phase: int = MimicPhase.NONE
var mimic_prop: Dictionary = {}
var mimic_hue: float = 0.0
var mimic_match: float = 0.0
var mimic_tier: int = 0
var mimic_timer: float = 0.0
var mimic_duration_max: float = 1.0
var mimic_tell_active: bool = false
var pop_bonus_timer: float = 0.0
var pop_bonus_mult: float = 1.0

const ITEM_ORDER: Array[int] = [
	GameConfig.ItemType.SPRING_BOOTS,
	GameConfig.ItemType.JETPACK,
	GameConfig.ItemType.FREEZE_BOMB,
]
const WEAPON_ORDER: Array[int] = [
	GameConfig.WeaponType.BARRETT,
	GameConfig.WeaponType.PAN,
]

var _jetpack_timer: float = 0.0
var _jetpack_dir: Vector2 = Vector2.UP
var _dash_timer: float = 0.0
var _dash_cooldown: float = 0.0
var _dash_dir: Vector2 = Vector2.UP
var _rmb_was_down: bool = false
var _f_was_down: bool = false
var _invuln_timer: float = 0.0
var _mud_slow_active: bool = false
var _env_force: Vector2 = Vector2.ZERO
var _floor_slippery: bool = false
var _slip_vel: Vector2 = Vector2.ZERO

var _squash: Vector2 = Vector2.ONE
var _anim_time: float = 0.0
var _recoil_kick: float = 0.0
var _face_left: bool = false
var _trail: Array[Dictionary] = []
var _trail_timer: float = 0.0
var _controls_enabled: bool = false


func _ready() -> void:
	z_index = 10
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func reset_for_run(start_pos: Vector2) -> void:
	global_position = start_pos
	hp = GameConfig.PLAYER_MAX_HP
	max_hp = GameConfig.PLAYER_MAX_HP
	speed_bonus = 0.0
	ground_z = 0.0
	_shadow_visibility = 1.0
	z_height = 0.0
	z_velocity = 0.0
	_was_airborne = false
	facing = Vector2.UP
	aim_dir = Vector2.UP
	velocity_xy = Vector2.ZERO
	_knockback_vel = Vector2.ZERO
	_spring_horiz_vel = Vector2.ZERO
	current_item = GameConfig.ItemType.SPRING_BOOTS
	item_levels = {
		GameConfig.ItemType.SPRING_BOOTS: 1,
		GameConfig.ItemType.JETPACK: 0,
		GameConfig.ItemType.FREEZE_BOMB: 0,
	}
	item_cooldowns = {
		GameConfig.ItemType.SPRING_BOOTS: 0.0,
		GameConfig.ItemType.JETPACK: 0.0,
		GameConfig.ItemType.FREEZE_BOMB: 0.0,
	}
	item_cooldown_maxes = {
		GameConfig.ItemType.SPRING_BOOTS: GameConfig.SPRING_COOLDOWN,
		GameConfig.ItemType.JETPACK: GameConfig.JETPACK_COOLDOWN,
		GameConfig.ItemType.FREEZE_BOMB: GameConfig.FREEZE_COOLDOWN,
	}

	current_weapon = GameConfig.WeaponType.NONE
	weapon_levels = {
		GameConfig.WeaponType.BARRETT: 0,
		GameConfig.WeaponType.PAN: 0,
	}
	weapon_cooldowns = {
		GameConfig.WeaponType.BARRETT: 0.0,
		GameConfig.WeaponType.PAN: 0.0,
	}
	weapon_cooldown_maxes = {
		GameConfig.WeaponType.BARRETT: GameConfig.BARRETT_COOLDOWN,
		GameConfig.WeaponType.PAN: GameConfig.PAN_COOLDOWN,
	}
	_switch_lock_timer = 0.25
	_pan_visual_timer = 0.0
	_reset_mimic()

	_jetpack_timer = 0.0
	_dash_timer = 0.0
	_dash_cooldown = 0.0
	_invuln_timer = 0.0
	_mud_slow_active = false
	_env_force = Vector2.ZERO
	_floor_slippery = false
	_slip_vel = Vector2.ZERO
	_squash = Vector2.ONE
	_trail.clear()
	_controls_enabled = true
	hp_changed.emit(hp, max_hp)
	item_changed.emit(current_item, get_item_level(current_item))
	weapon_changed.emit(current_weapon, get_weapon_level(current_weapon))
	queue_redraw()


func export_loadout() -> Dictionary:
	return {
		"item_levels": item_levels.duplicate(true),
		"weapon_levels": weapon_levels.duplicate(true),
		"current_item": current_item,
		"current_weapon": current_weapon,
	}


func apply_loadout(loadout: Dictionary) -> void:
	if loadout.is_empty():
		return
	var saved_items: Dictionary = loadout.get("item_levels", {})
	var saved_weapons: Dictionary = loadout.get("weapon_levels", {})
	for it in ITEM_ORDER:
		item_levels[it] = clampi(int(saved_items.get(it, 1 if it == GameConfig.ItemType.SPRING_BOOTS else 0)), 0, 5)
		item_cooldown_maxes[it] = _compute_item_cooldown(it)
		item_cooldowns[it] = 0.0
	for wt in WEAPON_ORDER:
		weapon_levels[wt] = clampi(int(saved_weapons.get(wt, 0)), 0, 5)
		weapon_cooldown_maxes[wt] = _compute_weapon_cooldown(wt)
		weapon_cooldowns[wt] = 0.0

	var target_item: int = int(loadout.get("current_item", GameConfig.ItemType.SPRING_BOOTS))
	current_item = target_item if get_item_level(target_item) > 0 else GameConfig.ItemType.SPRING_BOOTS

	var target_weapon: int = int(loadout.get("current_weapon", GameConfig.WeaponType.NONE))
	if target_weapon != GameConfig.WeaponType.NONE and get_weapon_level(target_weapon) > 0:
		current_weapon = target_weapon
	else:
		current_weapon = GameConfig.WeaponType.NONE
		for wt in WEAPON_ORDER:
			if get_weapon_level(wt) > 0:
				current_weapon = wt
				break

	_switch_lock_timer = 0.25
	item_changed.emit(current_item, get_item_level(current_item))
	weapon_changed.emit(current_weapon, get_weapon_level(current_weapon))
	queue_redraw()


func has_extra_loadout() -> bool:
	for wt in WEAPON_ORDER:
		if get_weapon_level(wt) > 0:
			return true
	if get_item_level(GameConfig.ItemType.SPRING_BOOTS) > 1:
		return true
	if get_item_level(GameConfig.ItemType.JETPACK) > 0:
		return true
	if get_item_level(GameConfig.ItemType.FREEZE_BOMB) > 0:
		return true
	return false


func set_controls_enabled(enabled: bool) -> void:
	_controls_enabled = enabled


func place_in_room(start_pos: Vector2) -> void:
	_reset_mimic()
	global_position = start_pos
	ground_z = 0.0
	_shadow_visibility = 1.0
	z_height = 0.0
	z_velocity = 0.0
	_knockback_vel = Vector2.ZERO
	_spring_horiz_vel = Vector2.ZERO
	_jetpack_timer = 0.0
	_dash_timer = 0.0
	_trail.clear()
	facing = Vector2.UP
	queue_redraw()


func set_in_mud(in_mud: bool) -> void:
	_mud_slow_active = in_mud


func set_env_state(env_force: Vector2, slippery: bool) -> void:
	_env_force = env_force
	_floor_slippery = slippery


func is_airborne() -> bool:
	return z_height - ground_z > GameConfig.AIRBORNE_CLEARANCE or _jetpack_timer > 0.0


func _reset_mimic() -> void:
	mimic_phase = MimicPhase.NONE
	mimic_prop = {}
	mimic_hue = 0.0
	mimic_match = 0.0
	mimic_tier = 0
	mimic_timer = 0.0
	mimic_tell_active = false
	pop_bonus_timer = 0.0
	pop_bonus_mult = 1.0
	mimic_duration_max = 1.0
	_mimic_click = false
	_tune_mouse_x = 0.0
	_mimic_use_value = false
	_mimic_target_val = 0.0
	_mimic_wall_normal = Vector2.ZERO
	_mimic_visual_offset = Vector2.ZERO


## 冲刺撞上任意真实墙体（高墙/矮障/闭合闸门/旧图障碍）时自然融进墙面调色或明暗伪装。
## 逻辑坐标保持停在墙外合法 attach_pos，严禁卡墙或穿透未开内闸！
func try_attach_wall(wall: Dictionary, hit_normal: Vector2, attach_pos: Vector2, wall_color: Color) -> bool:
	if wall.is_empty() or hp <= 0 or mimic_phase != MimicPhase.NONE or is_airborne():
		return false
	if not wall.get("rect") is Rect2:
		return false
	var wr: Rect2 = wall["rect"]
	var base_z := float(wall.get("base_z", ground_z))
	var is_legacy := bool(wall.get("legacy", false))
	var is_high := (not is_legacy) and ((not wall.has("kind")) or int(wall.get("kind", MapSchema.WallKind.LOW_WALL)) == MapSchema.WallKind.HIGH_WALL)
	var wall_h := GameConfig.OBSTACLE_HEIGHT if is_legacy else (58.0 if is_high else 18.0)

	# 根据撞击法线贴合果冻视觉偏移与扁平尺寸（保证始终画在墙面内侧，不悬空！）
	var n := hit_normal.normalized() if hit_normal.length_squared() > 0.01 else Vector2.DOWN
	var draw_size := Vector2(54.0, 32.0)
	var vis_world := attach_pos - Vector2(0.0, base_z + wall_h * 0.5)
	if n.y > 0.5:
		vis_world.x = clampf(attach_pos.x, wr.position.x + 28.0, wr.end.x - 28.0)
		if is_high:
			draw_size = Vector2(54.0, 34.0)
			vis_world.y = wr.end.y - base_z - wall_h * 0.48
		else:
			draw_size = Vector2(56.0, 30.0)
			vis_world.y = wr.get_center().y - base_z - wall_h
	elif n.y < -0.5:
		vis_world.x = clampf(attach_pos.x, wr.position.x + 28.0, wr.end.x - 28.0)
		draw_size = Vector2(54.0, 28.0)
		vis_world.y = wr.position.y - base_z - wall_h + 18.0
	else:
		vis_world.y = clampf(attach_pos.y, wr.position.y + 22.0, wr.end.y - 22.0) - base_z - wall_h * (0.55 if is_high else 1.0)
		draw_size = Vector2(28.0, 48.0)
		vis_world.x = (wr.position.x + 16.0) if n.x < 0.0 else (wr.end.x - 16.0)

	global_position = attach_pos
	ground_z = base_z
	z_height = base_z
	z_velocity = 0.0
	_was_airborne = false
	_dash_timer = 0.0
	_spring_horiz_vel = Vector2.ZERO
	_knockback_vel = Vector2.ZERO
	_slip_vel = Vector2.ZERO
	velocity_xy = Vector2.ZERO
	_trail.clear()
	_reset_mimic()

	_mimic_wall_normal = n
	_mimic_visual_offset = vis_world - attach_pos
	# 低饱和灰白墙或暗色墙自动切为明暗度 V 灰阶滑轨，彩色墙沿用色相 H 彩虹滑轨！
	_mimic_use_value = wall_color.s < 0.22 or wall_color.v < 0.46
	_mimic_target_val = wall_color.v if _mimic_use_value else wall_color.h

	mimic_prop = {
		"id": "WALL_MELD",
		"pos": attach_pos,
		"z": base_z,
		"size": draw_size,
		"shape": "wall",
		"color": wall_color,
		"hue": wall_color.h,
		"mode": "value" if _mimic_use_value else "hue",
		"label": "WALL",
	}
	_mimic_tile.border_color = GameConfig.MIMIC_INK
	_mimic_tile.set_border_width_all(int(GameConfig.MIMIC_BORDER))
	_mimic_tile.set_corner_radius_all(8)
	mimic_phase = MimicPhase.TUNING
	mimic_duration_max = GameConfig.MIMIC_TUNING_MAX_TIME
	mimic_timer = mimic_duration_max
	_tune_mouse_x = get_viewport().get_mouse_position().x

	var start_val: float
	if _mimic_use_value:
		if _mimic_target_val >= 0.5:
			start_val = clampf(_mimic_target_val - randf_range(0.45, 0.68), 0.08, 0.42)
		else:
			start_val = clampf(_mimic_target_val + randf_range(0.42, 0.60), 0.72, 0.96)
	else:
		start_val = fposmod(_mimic_target_val + randf_range(GameConfig.MIMIC_HUE_OFFSET_MIN, GameConfig.MIMIC_HUE_OFFSET_MAX), 1.0)
	_set_mimic_val(start_val)
	mimic_tuning_started.emit(mimic_prop)
	sound_requested.emit("switch")
	queue_redraw()
	return true


func _set_mimic_val(val: float) -> void:
	if _mimic_use_value:
		mimic_hue = clampf(val, 0.0, 1.0)
		mimic_match = clampf(1.0 - absf(mimic_hue - _mimic_target_val) * 2.2, 0.0, 1.0)
	else:
		mimic_hue = fposmod(val, 1.0)
		var diff := absf(mimic_hue - _mimic_target_val)
		mimic_match = clampf(1.0 - minf(diff, 1.0 - diff) * GameConfig.MIMIC_MATCH_FALLOFF, 0.0, 1.0)


func _input(event: InputEvent) -> void:
	if _controls_enabled and mimic_phase in [MimicPhase.TUNING, MimicPhase.HIDDEN]:
		if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
			_mimic_click = true


func _update_mimic(delta: float) -> void:
	mimic_timer = maxf(0.0, mimic_timer - delta)
	var confirm := _controls_enabled and (_mimic_click or Input.is_action_just_pressed("use_item"))
	_mimic_click = false
	match mimic_phase:
		MimicPhase.TUNING:
			if _controls_enabled:
				var mouse_x := get_viewport().get_mouse_position().x
				if absf(mouse_x - _tune_mouse_x) > GameConfig.MIMIC_MOUSE_THRESHOLD:
					_tune_mouse_x = mouse_x
					_set_mimic_val(mouse_x / get_viewport_rect().size.x)
				else:
					var axis := Input.get_axis("move_left", "move_right")
					_set_mimic_val(mimic_hue + axis * GameConfig.MIMIC_HUE_SPEED * delta)
			if confirm or mimic_timer <= 0.0:
				_lock_mimic_color()
		MimicPhase.HIDDEN:
			var elapsed := mimic_duration_max - mimic_timer
			mimic_tell_active = elapsed >= GameConfig.MIMIC_TELL_INTERVAL and fposmod(elapsed, GameConfig.MIMIC_TELL_INTERVAL) < GameConfig.MIMIC_TELL_DURATION
			if mimic_timer <= 0.0:
				cancel_mimic("timeout")
			elif confirm or (_controls_enabled and _pop_pressed()):
				cancel_mimic("pop_out")
		MimicPhase.BUSTED_STUN:
			if mimic_timer <= 0.0:
				_reset_mimic()


func _is_dash_just_pressed() -> bool:
	var rmb := Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT)
	var f_key := Input.is_physical_key_pressed(KEY_F)
	var rmb_just := rmb and not _rmb_was_down
	var f_just := f_key and not _f_was_down
	_rmb_was_down = rmb
	_f_was_down = f_key
	return Input.is_action_just_pressed("dash") or rmb_just or f_just


func _pop_pressed() -> bool:
	for action in ["move_left", "move_right", "move_up", "move_down"]:
		if Input.is_action_just_pressed(action):
			return true
	return _is_dash_just_pressed()


func _lock_mimic_color() -> void:
	_set_mimic_val(mimic_hue)
	if mimic_match < GameConfig.MIMIC_OK_MATCH:
		mimic_tier = 3
		cancel_mimic("busted")
		return
	mimic_tier = 1 if mimic_match >= GameConfig.MIMIC_PERFECT_MATCH else 2
	mimic_phase = MimicPhase.HIDDEN
	mimic_duration_max = GameConfig.MIMIC_HIDDEN_DURATION
	if mimic_tier == 2:
		mimic_duration_max *= GameConfig.MIMIC_OK_DURATION_SCALE
	mimic_timer = mimic_duration_max
	mimic_locked.emit(mimic_tier, mimic_match, mimic_prop)


func consume_pop_bonus() -> float:
	if pop_bonus_timer <= 0.0:
		return 1.0
	var mult := pop_bonus_mult
	pop_bonus_timer = 0.0
	pop_bonus_mult = 1.0
	return mult


func cancel_mimic(reason: String = "pop_out") -> void:
	if mimic_phase not in [MimicPhase.TUNING, MimicPhase.HIDDEN]:
		return
	var prev_tier := mimic_tier
	var hidden := mimic_phase == MimicPhase.HIDDEN
	var prev_prop := mimic_prop
	var prev_match := mimic_match
	var out_normal := _mimic_wall_normal
	_reset_mimic()
	if reason == "pop_out" and hidden:
		pop_bonus_timer = GameConfig.MIMIC_POP_BONUS_TIME
		pop_bonus_mult = GameConfig.MIMIC_PERFECT_MULT if prev_tier == 1 else GameConfig.MIMIC_OK_MULT
		_dash_cooldown = GameConfig.PLAYER_DASH_COOLDOWN * GameConfig.MIMIC_POP_COOLDOWN_SCALE
		z_velocity = GameConfig.MIMIC_POP_LIFT
		if out_normal.length_squared() > 0.01:
			_knockback_vel = out_normal * 220.0
	elif reason in ["caught", "busted"]:
		mimic_phase = MimicPhase.BUSTED_STUN
		mimic_tier = 3
		mimic_duration_max = GameConfig.MIMIC_BUST_STUN_TIME
		mimic_timer = mimic_duration_max
	if reason == "busted":
		mimic_locked.emit(mimic_tier, prev_match, prev_prop)
	mimic_exited.emit(reason, global_position, ground_z, prev_tier)
	queue_redraw()


func get_mimic_ui_state() -> Dictionary:
	return {
		"phase": mimic_phase,
		"hue": mimic_hue,
		"target_hue": _mimic_target_val,
		"mode": "value" if _mimic_use_value else "hue",
		"match": mimic_match,
		"tier": mimic_tier,
		"time_left": mimic_timer,
		"time_max": mimic_duration_max,
		"tell": mimic_tell_active,
		"pop_bonus": pop_bonus_timer,
		"label": str(mimic_prop.get("label", "")),
	}


func get_item_level(item_type: int) -> int:
	return int(item_levels.get(item_type, 0))


func get_weapon_level(weapon_type: int) -> int:
	return int(weapon_levels.get(weapon_type, 0))


func get_item_cooldown_ratio(item_type: int = -1) -> float:
	var key := current_item if item_type < 0 else item_type
	var max_cd := float(item_cooldown_maxes.get(key, 1.0))
	if max_cd <= 0.0:
		return 0.0
	return clampf(float(item_cooldowns.get(key, 0.0)) / max_cd, 0.0, 1.0)


func get_weapon_cooldown_ratio(weapon_type: int = -1) -> float:
	var key := current_weapon if weapon_type < 0 else weapon_type
	var max_cd := float(weapon_cooldown_maxes.get(key, 1.0))
	if max_cd <= 0.0:
		return 0.0
	return clampf(float(weapon_cooldowns.get(key, 0.0)) / max_cd, 0.0, 1.0)


func get_weapon_cooldown(weapon_type: int = -1) -> float:
	var key := current_weapon if weapon_type < 0 else weapon_type
	return float(weapon_cooldowns.get(key, 0.0))


func set_weapon_cooldown(weapon_type: int, value: float) -> void:
	weapon_cooldowns[weapon_type] = maxf(0.0, value)
	if weapon_type == current_weapon and value <= 0.0:
		_switch_lock_timer = 0.0


func get_item_cooldown(item_type: int = -1) -> float:
	var key := current_item if item_type < 0 else item_type
	return float(item_cooldowns.get(key, 0.0))


func switch_weapon(weapon_type: int) -> bool:
	if weapon_type == current_weapon or get_weapon_level(weapon_type) <= 0:
		return false
	current_weapon = weapon_type
	weapon_cooldown_maxes[weapon_type] = _compute_weapon_cooldown(weapon_type)
	_switch_lock_timer = GameConfig.WEAPON_SWITCH_DELAY
	sound_requested.emit("switch")
	_squash = Vector2(1.12, 0.90)
	weapon_changed.emit(current_weapon, get_weapon_level(current_weapon))
	queue_redraw()
	return true


func cycle_weapon(step: int) -> bool:
	var unlocked: Array[int] = []
	for wt in WEAPON_ORDER:
		if get_weapon_level(wt) > 0:
			unlocked.append(wt)
	if unlocked.size() <= 1:
		return false
	var idx := unlocked.find(current_weapon)
	if idx < 0:
		return switch_weapon(unlocked[0])
	var next_idx := (idx + step + unlocked.size()) % unlocked.size()
	return switch_weapon(unlocked[next_idx])


func switch_item(item_type: int) -> bool:
	if item_type == current_item or get_item_level(item_type) <= 0:
		return false
	current_item = item_type
	item_cooldown_maxes[item_type] = _compute_item_cooldown(item_type)
	sound_requested.emit("switch")
	_squash = Vector2(1.10, 0.92)
	item_changed.emit(current_item, get_item_level(current_item))
	queue_redraw()
	return true


func cycle_item(step: int) -> bool:
	var unlocked: Array[int] = []
	for it in ITEM_ORDER:
		if get_item_level(it) > 0:
			unlocked.append(it)
	if unlocked.size() <= 1:
		return false
	var idx := unlocked.find(current_item)
	if idx < 0:
		return switch_item(unlocked[0])
	var next_idx := (idx + step + unlocked.size()) % unlocked.size()
	return switch_item(unlocked[next_idx])


func get_dash_cooldown_ratio() -> float:
	return clampf(_dash_cooldown / GameConfig.PLAYER_DASH_COOLDOWN, 0.0, 1.0)


func get_shape_summary() -> String:
	var parts: Array[String] = []
	var sp := get_item_level(GameConfig.ItemType.SPRING_BOOTS)
	var jp := get_item_level(GameConfig.ItemType.JETPACK)
	var fr := get_item_level(GameConfig.ItemType.FREEZE_BOMB)
	var br := get_weapon_level(GameConfig.WeaponType.BARRETT)
	var pn := get_weapon_level(GameConfig.WeaponType.PAN)
	if sp > 0:
		parts.append("SPR Lv%d" % sp)
	if jp > 0:
		parts.append("JET Lv%d" % jp)
	if fr > 0:
		parts.append("ICE Lv%d" % fr)
	if br > 0:
		parts.append("SNP Lv%d" % br)
	if pn > 0:
		parts.append("PAN Lv%d" % pn)
	if speed_bonus > 0.0:
		parts.append("SPD+%d" % int(round(speed_bonus)))
	return " · ".join(parts)


func grant_item(item_type: int, switch_to: bool = true) -> void:
	if item_type == GameConfig.ItemType.NONE:
		return
	var cur := get_item_level(item_type)
	item_levels[item_type] = mini(cur + 1, 5)
	item_cooldown_maxes[item_type] = _compute_item_cooldown(item_type)
	item_cooldowns[item_type] = minf(get_item_cooldown(item_type), float(item_cooldown_maxes[item_type]))
	if switch_to:
		current_item = item_type
	sound_requested.emit("pickup")
	_squash = Vector2(1.24, 0.80)
	item_changed.emit(current_item, get_item_level(current_item))


func grant_weapon(weapon_type: int, switch_to: bool = true) -> void:
	if weapon_type == GameConfig.WeaponType.NONE:
		return
	var cur := get_weapon_level(weapon_type)
	weapon_levels[weapon_type] = mini(cur + 1, 5)
	weapon_cooldown_maxes[weapon_type] = _compute_weapon_cooldown(weapon_type)
	weapon_cooldowns[weapon_type] = minf(get_weapon_cooldown(weapon_type), float(weapon_cooldown_maxes[weapon_type]))
	if switch_to:
		current_weapon = weapon_type
		weapon_cooldowns[weapon_type] = minf(get_weapon_cooldown(weapon_type), 0.18)
		_switch_lock_timer = 0.0
	sound_requested.emit("pickup")
	_squash = Vector2(1.28, 0.76)
	weapon_changed.emit(current_weapon, get_weapon_level(current_weapon))


func reduce_weapon_cooldown(amount: float) -> void:
	for wt in WEAPON_ORDER:
		weapon_cooldowns[wt] = maxf(0.0, float(weapon_cooldowns.get(wt, 0.0)) - amount)


func reset_cooldowns() -> void:
	for it in ITEM_ORDER:
		item_cooldowns[it] = 0.0
	for wt in WEAPON_ORDER:
		weapon_cooldowns[wt] = 0.0
	_switch_lock_timer = 0.0
	_dash_cooldown = 0.0


func heal(amount: int) -> void:
	hp = mini(hp + amount, max_hp)
	hp_changed.emit(hp, max_hp)


func gain_max_hp(amount: int) -> void:
	max_hp += amount
	hp = mini(hp + amount, max_hp)
	hp_changed.emit(hp, max_hp)


func apply_recoil(dir: Vector2, force: float) -> void:
	_knockback_vel += dir.normalized() * force


func launch_spring(dir: Vector2, z_vel: float, horiz_boost: float) -> void:
	var use_dir := dir.normalized() if dir.length_squared() > 0.01 else facing
	facing = use_dir
	z_velocity = maxf(z_velocity, z_vel)
	_spring_horiz_vel = use_dir * horiz_boost
	_jetpack_timer = 0.0
	_squash = Vector2(0.76, 1.30)
	sound_requested.emit("spring")
	dash_burst.emit(global_position, GameConfig.COLOR_SPRING)


func trigger_weapon_fire() -> bool:
	if mimic_phase != MimicPhase.NONE or current_weapon == GameConfig.WeaponType.NONE:
		return false
	if get_weapon_cooldown(current_weapon) > 0.0 or _switch_lock_timer > 0.0:
		return false
	var lvl := maxi(1, get_weapon_level(current_weapon))
	match current_weapon:
		GameConfig.WeaponType.BARRETT:
			var dmg := GameConfig.BARRETT_DAMAGE + float(lvl - 1) * 35.0
			var max_cd := _compute_weapon_cooldown(current_weapon)
			weapon_cooldown_maxes[current_weapon] = max_cd
			weapon_cooldowns[current_weapon] = max_cd
			apply_recoil(-aim_dir, GameConfig.BARRETT_RECOIL + float(lvl - 1) * 45.0)
			_recoil_kick = 11.0
			_squash = Vector2(1.30, 0.72)
			sound_requested.emit("sniper")
			barrett_fired.emit(global_position + Vector2(0, -14.0), aim_dir, dmg, GameConfig.BARRETT_RANGE, lvl)
			return true
		GameConfig.WeaponType.PAN:
			var dmg := GameConfig.PAN_DAMAGE + float(lvl - 1) * 14.0
			var crit := GameConfig.PAN_CRIT_DAMAGE + float(lvl - 1) * 20.0
			var rad := GameConfig.PAN_RANGE + float(lvl - 1) * 14.0
			var kb := GameConfig.PAN_KNOCKBACK + float(lvl - 1) * 110.0
			var max_cd := _compute_weapon_cooldown(current_weapon)
			weapon_cooldown_maxes[current_weapon] = max_cd
			weapon_cooldowns[current_weapon] = max_cd
			_pan_visual_timer = 0.16
			_squash = Vector2(1.24, 0.80)
			sound_requested.emit("pan")
			pan_swung.emit(global_position, aim_dir, rad, dmg, crit, kb, lvl)
			return true
		_:
			return false


func take_damage(amount: int, from_pos: Vector2) -> bool:
	if _invuln_timer > 0.0 or hp <= 0:
		return false
	hp = maxi(hp - amount, 0)
	_invuln_timer = GameConfig.PLAYER_INVULN_TIME
	var push := (global_position - from_pos)
	if push.length_squared() < 1.0:
		push = Vector2.DOWN
	_knockback_vel = push.normalized() * GameConfig.PLAYER_HIT_KNOCKBACK
	_squash = Vector2(1.36, 0.68)
	sound_requested.emit("hit")
	hp_changed.emit(hp, max_hp)
	if hp <= 0:
		_controls_enabled = false
		died.emit()
	return true


var _bound_room: RoomView = null


func update_player(delta: float, obstacles: Array[Rect2], room_rect: Rect2, room_view: RoomView = null) -> void:
	_bound_room = room_view
	_anim_time += delta
	_invuln_timer = maxf(0.0, _invuln_timer - delta)
	for it in ITEM_ORDER:
		item_cooldowns[it] = maxf(0.0, float(item_cooldowns.get(it, 0.0)) - delta)
	for wt in WEAPON_ORDER:
		weapon_cooldowns[wt] = maxf(0.0, float(weapon_cooldowns.get(wt, 0.0)) - delta)
	_switch_lock_timer = maxf(0.0, _switch_lock_timer - delta)
	_dash_cooldown = maxf(0.0, _dash_cooldown - delta)
	_pan_visual_timer = maxf(0.0, _pan_visual_timer - delta)
	_squash = _squash.lerp(Vector2.ONE, minf(delta * 12.0, 1.0))
	_recoil_kick = maxf(0.0, _recoil_kick - delta * 46.0)

	pop_bonus_timer = maxf(0.0, pop_bonus_timer - delta)
	if pop_bonus_timer <= 0.0:
		pop_bonus_mult = 1.0
	if mimic_phase != MimicPhase.NONE:
		_update_mimic(delta)
		queue_redraw()
		return

	var physics := room_view.physics if room_view != null else null
	var supported := true
	if physics != null and physics.is_configured():
		var origin := physics.sample(global_position)
		supported = origin.supported
		if supported:
			ground_z = origin.surface_z
			z_height = maxf(z_height, ground_z)
	else:
		physics = null
		ground_z = 0.0
		_shadow_visibility = 1.0
	if _controls_enabled:
		var mouse_world := get_global_mouse_position()
		var to_mouse := mouse_world - global_position
		if to_mouse.length_squared() > 9.0:
			aim_dir = to_mouse.normalized()
		if absf(aim_dir.x) > 0.12:
			_face_left = aim_dir.x < 0.0
		_handle_input()
		if mimic_phase == MimicPhase.TUNING:
			return

	var input_dir := _read_move_input() if _controls_enabled else Vector2.ZERO
	if input_dir.length_squared() > 0.01:
		facing = input_dir

	var move_speed := GameConfig.PLAYER_BASE_SPEED + speed_bonus
	if _mud_slow_active and not is_airborne() and _jetpack_timer <= 0.0:
		move_speed *= GameConfig.MUD_SLOW_FACTOR

	var jetting := _jetpack_timer > 0.0
	var dashing := _dash_timer > 0.0
	if jetting:
		_jetpack_timer = maxf(0.0, _jetpack_timer - delta)
		if input_dir.length_squared() > 0.01:
			_jetpack_dir = _jetpack_dir.lerp(input_dir, minf(delta * 6.5, 1.0)).normalized()
		var jet_lvl := maxf(1.0, float(get_item_level(GameConfig.ItemType.JETPACK)))
		velocity_xy = _jetpack_dir * (GameConfig.JETPACK_SPEED + (jet_lvl - 1.0) * 45.0)
		var target_z := ground_z + GameConfig.JETPACK_CRUISE_Z + (jet_lvl - 1.0) * 6.0
		z_height = lerpf(z_height, target_z, minf(delta * 14.0, 1.0))
		z_velocity = 0.0
	elif _dash_timer > 0.0:
		velocity_xy = _dash_dir * GameConfig.PLAYER_DASH_SPEED
	else:
		var desired_vel := input_dir * move_speed
		if _floor_slippery and not is_airborne():
			# 浴缸肥皂超级打滑：低摩擦惯性漂移，又搞笑又可控！
			var accel := 3.6 if input_dir.length_squared() > 0.01 else 1.55
			_slip_vel = _slip_vel.lerp(desired_vel, minf(delta * accel, 1.0))
			velocity_xy = _slip_vel + _spring_horiz_vel
		else:
			_slip_vel = desired_vel
			velocity_xy = desired_vel + _spring_horiz_vel
		_spring_horiz_vel = _spring_horiz_vel.move_toward(Vector2.ZERO, delta * 680.0)

	if not jetting and (physics != null or not dashing):
		z_velocity -= GameConfig.GRAVITY * delta
		z_height += z_velocity * delta
		if supported:
			_land_on_ground()
		else:
			z_height = maxf(0.0, z_height)

	var total_vel := velocity_xy + _knockback_vel + _env_force
	_knockback_vel = _knockback_vel.move_toward(Vector2.ZERO, delta * 1450.0)

	if physics != null:
		_move_on_terrain(physics, total_vel * delta, delta, jetting, dashing)
		if mimic_phase == MimicPhase.TUNING:
			return
	else:
		var next_pos := global_position
		var skip_low_obstacles := z_height >= GameConfig.JUMP_CLEAR_Z
		var hit_wall_rect := Rect2()
		var hit_wall_normal := Vector2.ZERO
		var hit_legacy := false
		next_pos.x += total_vel.x * delta
		next_pos = _resolve_room_bounds(next_pos, room_rect)
		if not skip_low_obstacles:
			var res_x := _resolve_obstacles_hit(next_pos, obstacles, true)
			next_pos = res_x["pos"]
			if bool(res_x["hit"]):
				hit_legacy = true
				hit_wall_rect = res_x["rect"]
				hit_wall_normal = res_x["normal"]

		next_pos.y += total_vel.y * delta
		next_pos = _resolve_room_bounds(next_pos, room_rect)
		if not skip_low_obstacles:
			var res_y := _resolve_obstacles_hit(next_pos, obstacles, false)
			next_pos = res_y["pos"]
			if bool(res_y["hit"]) and not hit_legacy:
				hit_legacy = true
				hit_wall_rect = res_y["rect"]
				hit_wall_normal = res_y["normal"]

		global_position = next_pos
		if dashing and hit_legacy and not is_airborne() and _bound_room != null:
			var wall_d := {"rect": hit_wall_rect, "base_z": 0.0, "legacy": true}
			var wall_col := _bound_room.get_wall_meld_color(wall_d, hit_wall_normal)
			if try_attach_wall(wall_d, hit_wall_normal, next_pos, wall_col):
				return
	_was_airborne = is_airborne()
	if _dash_timer > 0.0:
		_dash_timer = maxf(0.0, _dash_timer - delta)

	_update_trail(delta, _jetpack_timer > 0.0 or _dash_timer > 0.0 or _spring_horiz_vel.length() > 140.0)
	queue_redraw()


func _land_on_ground() -> void:
	if z_height <= ground_z:
		z_height = ground_z
		if _was_airborne and absf(z_velocity) > 160.0:
			_squash = Vector2(1.28, 0.74)
			land_impact.emit(global_position, clampf(absf(z_velocity) / 700.0, 0.35, 1.0))
		z_velocity = 0.0


func _move_on_terrain(physics: WorldPhysics, movement: Vector2, delta: float, jetting: bool, dashing: bool) -> void:
	var ignore_pit: bool = jetting or z_velocity > 0.0
	var result := physics.sweep(
		global_position, global_position + movement, z_height, GameConfig.PLAYER_RADIUS, ignore_pit
	)
	global_position = result.pos
	var over_pit: bool = physics.sample(global_position).is_pit
	_shadow_visibility = move_toward(_shadow_visibility, 0.0 if over_pit else 1.0, delta * GameConfig.PIT_SHADOW_FADE_SPEED)
	if result.fell_in_pit and hp > 0:
		_recover_from_pit(physics, result.zone)
		return
	if not over_pit:
		ground_z = result.surface_z
		_land_on_ground()
	else:
		# 坑内没有支撑，重力持续积分到坠落阈值。
		ground_z = 0.0
	# 冲刺撞上任意实体墙（高墙/矮障/闭闸）即自然融墙调色隐匿！
	if dashing and not is_airborne() and not result.hit_wall.is_empty():
		if result.hit_kind in [MapSchema.HitKind.HIGH_WALL, MapSchema.HitKind.LOW_WALL, MapSchema.HitKind.GATE_CLOSED]:
			var meld_col := _bound_room.get_wall_meld_color(result.hit_wall, result.hit_normal) if _bound_room != null else RoomRenderer.get_wall_meld_color(result.hit_wall, result.hit_normal)
			try_attach_wall(result.hit_wall, result.hit_normal, result.pos, meld_col)


func _recover_from_pit(physics: WorldPhysics, zone: int) -> void:
	var old_pos := global_position
	global_position = physics.safe_point(old_pos, zone, GameConfig.PLAYER_RADIUS)
	ground_z = physics.sample(global_position).surface_z
	z_height = ground_z
	z_velocity = 0.0
	velocity_xy = Vector2.ZERO
	_knockback_vel = Vector2.ZERO
	_spring_horiz_vel = Vector2.ZERO
	_slip_vel = Vector2.ZERO
	_dash_timer = 0.0
	_shadow_visibility = 1.0
	_invuln_timer = GameConfig.PIT_FALL_INVULN
	hp = maxi(0, hp - GameConfig.PIT_DAMAGE)
	hp_changed.emit(hp, max_hp)
	fell_in_pit.emit(zone, old_pos)
	if hp == 0:
		_controls_enabled = false
		died.emit()


func _handle_input() -> void:
	# 同时支持 SHIFT / K / F / 鼠标右键（防止 Windows 中文输入法吞左 Shift！）
	if _is_dash_just_pressed() and _dash_cooldown <= 0.0 and _dash_timer <= 0.0:
		var dir := _read_move_input()
		_dash_dir = dir if dir.length_squared() > 0.01 else facing
		_dash_timer = GameConfig.PLAYER_DASH_DURATION
		_dash_cooldown = GameConfig.PLAYER_DASH_COOLDOWN
		_invuln_timer = maxf(_invuln_timer, GameConfig.PLAYER_DASH_DURATION * 0.85)
		_squash = Vector2(1.42, 0.66)
		sound_requested.emit("dash")
		dash_burst.emit(global_position, GameConfig.COLOR_PLAYER_ACCENT)

	if Input.is_action_just_pressed("use_item") and get_item_cooldown(current_item) <= 0.0:
		_activate_item()

	if Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) and get_weapon_cooldown(current_weapon) <= 0.0 and _switch_lock_timer <= 0.0:
		trigger_weapon_fire()


func _activate_item() -> void:
	var lvl := maxi(1, get_item_level(current_item))
	var max_cd := _compute_item_cooldown(current_item)
	match current_item:
		GameConfig.ItemType.SPRING_BOOTS:
			var dir := _read_move_input()
			var z_vel := GameConfig.SPRING_Z_VELOCITY + float(lvl - 1) * 48.0
			var horiz := GameConfig.SPRING_HORIZ_SPEED + float(lvl - 1) * 58.0
			launch_spring(dir, z_vel, horiz)
			item_cooldown_maxes[current_item] = max_cd
			item_cooldowns[current_item] = max_cd
		GameConfig.ItemType.JETPACK:
			var dir := _read_move_input()
			_jetpack_dir = dir if dir.length_squared() > 0.01 else facing
			_jetpack_timer = GameConfig.JETPACK_DURATION + float(lvl - 1) * 0.12
			_spring_horiz_vel = Vector2.ZERO
			_squash = Vector2(0.84, 1.22)
			sound_requested.emit("jetpack")
			dash_burst.emit(global_position, GameConfig.COLOR_JETPACK)
			item_cooldown_maxes[current_item] = max_cd
			item_cooldowns[current_item] = max_cd
		GameConfig.ItemType.FREEZE_BOMB:
			var radius := GameConfig.FREEZE_RADIUS + float(lvl - 1) * 38.0
			var duration := GameConfig.FREEZE_DURATION + float(lvl - 1) * 0.45
			freeze_wave_requested.emit(global_position, radius, duration)
			_squash = Vector2(1.25, 0.80)
			sound_requested.emit("freeze")
			item_cooldown_maxes[current_item] = max_cd
			item_cooldowns[current_item] = max_cd


func _compute_item_cooldown(item_type: int) -> float:
	var lvl := maxi(1, get_item_level(item_type))
	var reduction := float(lvl - 1) * 0.22
	match item_type:
		GameConfig.ItemType.SPRING_BOOTS:
			return maxf(1.15, GameConfig.SPRING_COOLDOWN - reduction)
		GameConfig.ItemType.JETPACK:
			return maxf(1.65, GameConfig.JETPACK_COOLDOWN - reduction)
		GameConfig.ItemType.FREEZE_BOMB:
			return maxf(2.2, GameConfig.FREEZE_COOLDOWN - reduction)
		_:
			return 2.0


func _compute_weapon_cooldown(weapon_type: int) -> float:
	var lvl := maxi(1, get_weapon_level(weapon_type))
	match weapon_type:
		GameConfig.WeaponType.BARRETT:
			return maxf(1.15, GameConfig.BARRETT_COOLDOWN - float(lvl - 1) * 0.28)
		GameConfig.WeaponType.PAN:
			return maxf(0.45, GameConfig.PAN_COOLDOWN - float(lvl - 1) * 0.08)
		_:
			return 1.0


func _read_move_input() -> Vector2:
	var x := Input.get_axis("move_left", "move_right")
	var y := Input.get_axis("move_up", "move_down")
	var v := Vector2(x, y)
	return v.normalized() if v.length() > 1.0 else v


func _resolve_room_bounds(pos: Vector2, room_rect: Rect2) -> Vector2:
	var r := GameConfig.PLAYER_RADIUS
	if _bound_room != null:
		return _bound_room.clamp_entity_pos(pos, r)
	pos.x = clampf(pos.x, room_rect.position.x + r, room_rect.end.x - r)
	pos.y = clampf(pos.y, room_rect.position.y + r, room_rect.end.y - r)
	return pos


func _resolve_obstacles_hit(pos: Vector2, obstacles: Array[Rect2], resolve_x: bool) -> Dictionary:
	var r := GameConfig.PLAYER_RADIUS * 0.85
	var p_rect := Rect2(pos.x - r, pos.y - r * 0.72, r * 2.0, r * 1.44)
	var hit := false
	var hit_rect := Rect2()
	var normal := Vector2.ZERO
	for obs in obstacles:
		if p_rect.intersects(obs):
			if not hit:
				hit = true
				hit_rect = obs
			if resolve_x:
				if pos.x < obs.get_center().x:
					pos.x = obs.position.x - r
					if normal == Vector2.ZERO:
						normal = Vector2.LEFT
				else:
					pos.x = obs.end.x + r
					if normal == Vector2.ZERO:
						normal = Vector2.RIGHT
			else:
				if pos.y < obs.get_center().y:
					pos.y = obs.position.y - r * 0.72
					if normal == Vector2.ZERO:
						normal = Vector2.UP
				else:
					pos.y = obs.end.y + r * 0.72
					if normal == Vector2.ZERO:
						normal = Vector2.DOWN
			p_rect = Rect2(pos.x - r, pos.y - r * 0.72, r * 2.0, r * 1.44)
	return {"pos": pos, "hit": hit, "rect": hit_rect, "normal": normal}


func _update_trail(delta: float, emit_new: bool) -> void:
	for i in range(_trail.size() - 1, -1, -1):
		_trail[i]["life"] -= delta * 5.2
		if _trail[i]["life"] <= 0.0:
			_trail.remove_at(i)
	if emit_new:
		_trail_timer -= delta
		if _trail_timer <= 0.0:
			_trail_timer = 0.032
			var col := GameConfig.get_item_color(current_item) if _jetpack_timer > 0.0 else GameConfig.COLOR_PLAYER_ACCENT
			_trail.append({
				"pos": global_position,
				"z": z_height,
				"life": 1.0,
				"color": col,
			})


func _draw_mimic() -> void:
	var pulse := sin(_anim_time * GameConfig.MIMIC_FLASH_RATE)
	var shake := pulse * GameConfig.MIMIC_SHAKE if mimic_tell_active else 0.0
	draw_set_transform(_mimic_visual_offset + Vector2(shake, 0.0))
	var target: Color = mimic_prop.color
	var tint := target
	if mimic_phase == MimicPhase.TUNING:
		tint = Color.from_hsv(target.h, target.s, mimic_hue) if _mimic_use_value else Color.from_hsv(mimic_hue, target.s, target.v)
	var size: Vector2 = mimic_prop.get("size", GameConfig.MIMIC_DEFAULT_SIZE)
	var box := Rect2(-size * 0.5, size)
	var ink := GameConfig.MIMIC_INK
	var border := GameConfig.MIMIC_BORDER
	var px := GameConfig.MIMIC_PIXEL

	if mimic_phase == MimicPhase.TUNING:
		# 调色时加清晰黑框方便果冻显形对比背后墙色！
		_mimic_tile.bg_color = tint
		_mimic_tile.border_color = ink
		_mimic_tile.set_border_width_all(int(border))
		draw_style_box(_mimic_tile, box.grow(border * 0.5))
		_draw_hue_rail(box.position.y - GameConfig.MIMIC_RAIL_GAP, pulse, target)
	else:
		# 锁定融墙态：撤掉突兀厚黑框，与真实墙色无缝融合，仅留 1px 淡虚线 + 豆豆眼偷瞄！
		_mimic_tile.bg_color = tint
		_mimic_tile.set_border_width_all(0)
		draw_style_box(_mimic_tile, box)
		var edge := box.grow(px)
		var corners := [edge.position, Vector2(edge.end.x, edge.position.y), edge.end, Vector2(edge.position.x, edge.end.y)]
		var dash_col := Color(ink if target.v > 0.65 else Color.WHITE, 0.24)
		for i in range(corners.size()):
			draw_dashed_line(corners[i], corners[(i + 1) % corners.size()], dash_col, 1.0, border)
		var blink := mimic_tell_active and pulse > 0.0
		var eye_size := Vector2(px * 2, 1.0 if blink else px * 3)
		var glance := roundf(sin(_anim_time * 3.0) * px)
		for side in [-1, 1]:
			var eye := Vector2(side * size.x * 0.16 + glance, 0.0)
			draw_rect(Rect2(eye - eye_size * 0.5, eye_size), ink)
		if mimic_tell_active:
			var drop := Vector2(size.x * 0.34, box.position.y - border * 2)
			draw_circle(drop, border + px, ink)
			draw_circle(drop, border, GameConfig.COLOR_JETPACK)
			draw_rect(Rect2(drop - Vector2(px, border * 2), Vector2(px, border * 2)), GameConfig.COLOR_JETPACK)
	draw_set_transform(Vector2.ZERO)


func _draw_hue_rail(bottom: float, pulse: float, target: Color) -> void:
	var size := GameConfig.MIMIC_RAIL_SIZE
	var rail := Rect2(Vector2(-size.x * 0.5, bottom - size.y), size)
	var px := GameConfig.MIMIC_PIXEL
	draw_rect(rail.grow(GameConfig.MIMIC_BORDER), GameConfig.MIMIC_INK)
	for x in range(int(size.x)):
		var t := x / size.x
		var band := Rect2(rail.position + Vector2.RIGHT * x, Vector2(1, size.y))
		var band_col := Color.from_hsv(target.h, target.s, t) if _mimic_use_value else Color.from_hsv(t, 1.0, 1.0)
		draw_rect(band, band_col)
	var needle := Rect2(roundf(rail.position.x + mimic_hue * size.x) - px * 0.5, rail.position.y - px, px, size.y + px * 2)
	draw_rect(needle.grow(px), GameConfig.MIMIC_INK)
	if mimic_match >= GameConfig.MIMIC_PERFECT_MATCH:
		draw_rect(needle.grow(px * 2), GameConfig.COLOR_GOLD.lightened(maxf(0.0, pulse)), false, px)
	draw_rect(needle, Color.WHITE)


func _draw() -> void:
	if mimic_phase in [MimicPhase.TUNING, MimicPhase.HIDDEN]:
		_draw_mimic()
		return
	# 残影（已移除长激光瞄准线，保持清爽无多余光标指引）
	for t in _trail:
		var local_p: Vector2 = t["pos"] - global_position + Vector2(0.0, -float(t["z"]))
		var alpha := float(t["life"]) * 0.35
		var c: Color = t["color"]
		draw_circle(local_p + Vector2(0, -10), 14.0 * float(t["life"]), Color(c.r, c.g, c.b, alpha))

	# 地面阴影（严格居中对齐碰撞圆心 y=10.0）
	var shadow_scale := clampf(1.0 - (z_height - ground_z) / 190.0, 0.36, 1.0)
	var shadow_alpha := GameConfig.COLOR_SHADOW.a * shadow_scale * _shadow_visibility
	var base_r := GameConfig.PLAYER_RADIUS
	draw_set_transform(Vector2(0.0, 10.0 - ground_z), 0.0, Vector2(shadow_scale, shadow_scale * 0.56))
	draw_circle(Vector2.ZERO, base_r * 1.12, Color(0.03, 0.03, 0.08, shadow_alpha))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	var blink := _invuln_timer > 0.0 and int(_anim_time * 18.0) % 2 == 0
	if blink:
		return
	var hurt_tint := Color(1.0, 0.52, 0.58) if _invuln_timer > 0.85 else Color.WHITE
	var body_origin := Vector2(0.0, -z_height)
	draw_set_transform(body_origin, 0.0, _squash)

	if pop_bonus_timer > 0.0:
		var glow := GameConfig.COLOR_GOLD if pop_bonus_mult == GameConfig.MIMIC_PERFECT_MULT else GameConfig.COLOR_PLAYER_ACCENT
		glow.a = 0.65 + 0.35 * sin(_anim_time * GameConfig.MIMIC_FLASH_RATE)
		draw_circle(Vector2.UP * base_r, GameConfig.MIMIC_RING_RADIUS, glow, false, GameConfig.MIMIC_BORDER)

	# 弹簧挂件（严格居中在角色脚底 y=7.0..12.0，跟随跳跃）
	if get_item_level(GameConfig.ItemType.SPRING_BOOTS) > 0:
		var coil_w := 12.0
		var coil_y := 6.0 if is_airborne() else 5.0
		draw_line(Vector2(-coil_w, coil_y), Vector2(coil_w, coil_y + 3.0), GameConfig.COLOR_SPRING, 3.0)
		draw_line(Vector2(coil_w, coil_y + 3.0), Vector2(-coil_w, coil_y + 6.0), GameConfig.COLOR_SPRING, 3.0)

	# 喷气推进火焰（持有喷气背包）
	if get_item_level(GameConfig.ItemType.JETPACK) > 0 and _jetpack_timer > 0.0:
		var flame_h := 16.0 + sin(_anim_time * 55.0) * 6.0
		draw_colored_polygon(PackedVector2Array([Vector2(-15, 2), Vector2(-8, 2), Vector2(-11.5, 2 + flame_h)]), GameConfig.COLOR_SPRING)
		draw_colored_polygon(PackedVector2Array([Vector2(8, 2), Vector2(15, 2), Vector2(11.5, 2 + flame_h)]), GameConfig.COLOR_JETPACK)

	# 像素主角 4 帧动画（静止呼吸 0/1，奔跑跨步 2/3；补偿 1px 留白偏心保证翻转居中）
	var is_moving := velocity_xy.length() > 35.0
	var hero_frame := (2 + (int(_anim_time * 10.0) % 2)) if is_moving else (int(_anim_time * 3.0) % 2)
	var foot_x := -1.4 if _face_left else 1.4
	if not SpriteAtlas.draw_sheet_frame(self, "res://assets/sprites/hero_sheet.png", hero_frame, 4, Vector2(foot_x, 10), 1.42, _face_left, hurt_tint):
		draw_rect(Rect2(-13.0, -24.0, 26.0, 26.0), GameConfig.COLOR_PLAYER)

	# 像素手持反击武器（严格叠加 body_origin + _squash，绘制后精确恢复变换！）
	var hand_pos := Vector2(0.0, -18.0)
	if current_weapon == GameConfig.WeaponType.BARRETT:
		var gun_local := (hand_pos + aim_dir * (20.0 - _recoil_kick)) * _squash
		if not SpriteAtlas.draw_centered_sprite(self, "res://assets/sprites/weapon_barrett.png", body_origin + gun_local, 1.05, aim_dir.angle(), aim_dir.x < 0.0, Color.WHITE, body_origin, _squash):
			draw_line(hand_pos, hand_pos + aim_dir * 34.0, Color("#242838"), 7.0)
	elif current_weapon == GameConfig.WeaponType.PAN:
		var swing_add := 1.05 if _pan_visual_timer > 0.0 else 0.0
		var pan_angle := aim_dir.angle() + (swing_add if not _face_left else -swing_add)
		var pan_dir := Vector2.from_angle(pan_angle)
		var pan_local := (hand_pos + pan_dir * 20.0) * _squash
		if not SpriteAtlas.draw_centered_sprite(self, "res://assets/sprites/weapon_pan.png", body_origin + pan_local, 1.25, pan_angle, pan_dir.x < 0.0, Color.WHITE, body_origin, _squash):
			draw_circle(hand_pos + pan_dir * 24.0, 9.5, Color("#2d3242"))

	# 环绕冰晶（因上一步已恢复变换，跳跃时不再偏移到地面！）
	var freeze_lvl := get_item_level(GameConfig.ItemType.FREEZE_BOMB)
	if freeze_lvl > 0:
		var orb_count := mini(freeze_lvl, 3)
		for i in range(orb_count):
			var ang := _anim_time * 3.0 + TAU * float(i) / float(orb_count)
			var orb_p := Vector2(cos(ang) * 28.0, -18.0 + sin(ang) * 10.0)
			draw_colored_polygon(PackedVector2Array([
				orb_p + Vector2(0, -6), orb_p + Vector2(5, 0),
				orb_p + Vector2(0, 6), orb_p + Vector2(-5, 0)
			]), Color("#100e1c"))
			draw_colored_polygon(PackedVector2Array([
				orb_p + Vector2(0, -4), orb_p + Vector2(3.5, 0),
				orb_p + Vector2(0, 4), orb_p + Vector2(-3.5, 0)
			]), GameConfig.COLOR_FREEZE)

	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
