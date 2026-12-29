class_name PlayerEntity
extends Node2D

## 2.5D 斜俯视玩家实体：平面位置由 position 控制，垂直高度由 z_height 控制。
## 双槽设计：Space 触发逃生道具，鼠标左键触发反击武器（巴雷特 / 平底锅 / 黄金战车）。

signal hp_changed(hp: int, max_hp: int)
signal item_changed(item_type: int, level: int)
signal weapon_changed(weapon_type: int, level: int)
signal freeze_wave_requested(world_pos: Vector2, radius: float, duration: float)
signal barrett_fired(origin: Vector2, dir: Vector2, damage: float, range_len: float, level: int)
signal pan_swung(origin: Vector2, dir: Vector2, radius: float, damage: float, crit_damage: float, knockback: float, level: int)
signal beads_fired(origin: Vector2, dir: Vector2, damage: float, count: int, bounces: int, apply_slow: bool)
signal decoy_thrown(origin: Vector2, dir: Vector2, level: int)
signal tank_activated(duration: float)
signal tank_ended(world_pos: Vector2, level: int)
signal land_impact(world_pos: Vector2, strength: float)
signal dash_burst(world_pos: Vector2, color: Color)
signal sound_requested(sound_id: String)
signal died

var hp: int = GameConfig.PLAYER_MAX_HP
var max_hp: int = GameConfig.PLAYER_MAX_HP
var speed_bonus: float = 0.0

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
	GameConfig.WeaponType.GOLDEN_TANK: 0,
	GameConfig.WeaponType.BEADS: 0,
	GameConfig.WeaponType.DECOY_BOMB: 0,
}
var weapon_cooldowns: Dictionary = {
	GameConfig.WeaponType.BARRETT: 0.0,
	GameConfig.WeaponType.PAN: 0.0,
	GameConfig.WeaponType.GOLDEN_TANK: 0.0,
	GameConfig.WeaponType.BEADS: 0.0,
	GameConfig.WeaponType.DECOY_BOMB: 0.0,
}
var weapon_cooldown_maxes: Dictionary = {
	GameConfig.WeaponType.BARRETT: GameConfig.BARRETT_COOLDOWN,
	GameConfig.WeaponType.PAN: GameConfig.PAN_COOLDOWN,
	GameConfig.WeaponType.GOLDEN_TANK: GameConfig.TANK_COOLDOWN,
	GameConfig.WeaponType.BEADS: GameConfig.BEADS_COOLDOWN,
	GameConfig.WeaponType.DECOY_BOMB: GameConfig.DECOY_COOLDOWN,
}
var _switch_lock_timer: float = 0.0
var tank_timer: float = 0.0
var _was_tank_active: bool = false
var _tank_duration_max: float = GameConfig.TANK_DURATION
var _pan_visual_timer: float = 0.0

const ITEM_ORDER: Array[int] = [
	GameConfig.ItemType.SPRING_BOOTS,
	GameConfig.ItemType.JETPACK,
	GameConfig.ItemType.FREEZE_BOMB,
]
const WEAPON_ORDER: Array[int] = [
	GameConfig.WeaponType.BARRETT,
	GameConfig.WeaponType.PAN,
	GameConfig.WeaponType.GOLDEN_TANK,
	GameConfig.WeaponType.BEADS,
	GameConfig.WeaponType.DECOY_BOMB,
]

var _jetpack_timer: float = 0.0
var _jetpack_dir: Vector2 = Vector2.UP
var _dash_timer: float = 0.0
var _dash_cooldown: float = 0.0
var _dash_dir: Vector2 = Vector2.UP
var _invuln_timer: float = 0.0
var _mud_slow_active: bool = false

var _squash: Vector2 = Vector2.ONE
var _anim_time: float = 0.0
var _trail: Array[Dictionary] = []
var _trail_timer: float = 0.0
var _controls_enabled: bool = false


func _ready() -> void:
	z_index = 10


func reset_for_run(start_pos: Vector2) -> void:
	global_position = start_pos
	hp = GameConfig.PLAYER_MAX_HP
	max_hp = GameConfig.PLAYER_MAX_HP
	speed_bonus = 0.0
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
		GameConfig.WeaponType.GOLDEN_TANK: 0,
		GameConfig.WeaponType.BEADS: 0,
		GameConfig.WeaponType.DECOY_BOMB: 0,
	}
	weapon_cooldowns = {
		GameConfig.WeaponType.BARRETT: 0.0,
		GameConfig.WeaponType.PAN: 0.0,
		GameConfig.WeaponType.GOLDEN_TANK: 0.0,
		GameConfig.WeaponType.BEADS: 0.0,
		GameConfig.WeaponType.DECOY_BOMB: 0.0,
	}
	weapon_cooldown_maxes = {
		GameConfig.WeaponType.BARRETT: GameConfig.BARRETT_COOLDOWN,
		GameConfig.WeaponType.PAN: GameConfig.PAN_COOLDOWN,
		GameConfig.WeaponType.GOLDEN_TANK: GameConfig.TANK_COOLDOWN,
		GameConfig.WeaponType.BEADS: GameConfig.BEADS_COOLDOWN,
		GameConfig.WeaponType.DECOY_BOMB: GameConfig.DECOY_COOLDOWN,
	}
	_switch_lock_timer = 0.25
	tank_timer = 0.0
	_was_tank_active = false
	_tank_duration_max = GameConfig.TANK_DURATION
	_pan_visual_timer = 0.0

	_jetpack_timer = 0.0
	_dash_timer = 0.0
	_dash_cooldown = 0.0
	_invuln_timer = 0.0
	_mud_slow_active = false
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
	global_position = start_pos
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


func is_airborne() -> bool:
	return z_height >= GameConfig.JUMP_CLEAR_Z


func is_tank_active() -> bool:
	return tank_timer > 0.0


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
	var tk := get_weapon_level(GameConfig.WeaponType.GOLDEN_TANK)
	var bd := get_weapon_level(GameConfig.WeaponType.BEADS)
	var dc := get_weapon_level(GameConfig.WeaponType.DECOY_BOMB)
	if sp > 0:
		parts.append("弹Lv%d" % sp)
	if jp > 0:
		parts.append("喷Lv%d" % jp)
	if fr > 0:
		parts.append("冰Lv%d" % fr)
	if br > 0:
		parts.append("狙Lv%d" % br)
	if pn > 0:
		parts.append("锅Lv%d" % pn)
	if tk > 0:
		parts.append("车Lv%d" % tk)
	if bd > 0:
		parts.append("珠Lv%d" % bd)
	if dc > 0:
		parts.append("偶Lv%d" % dc)
	if speed_bonus > 0.0:
		parts.append("速+%d" % int(round(speed_bonus)))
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
	# 杀鬼减 CD 仅作用于巴雷特和平底锅，避免黄金战车永动机超模
	for wt in WEAPON_ORDER:
		if wt == GameConfig.WeaponType.GOLDEN_TANK:
			continue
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
	if current_weapon == GameConfig.WeaponType.NONE:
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
		GameConfig.WeaponType.BEADS:
			var count := 2 if lvl == 1 else (3 if lvl <= 3 else (4 if lvl == 4 else 5))
			var bounces := 2 + int(lvl / 2)
			var dmg := GameConfig.BEADS_DAMAGE + float(lvl - 1) * 7.0
			var max_cd := _compute_weapon_cooldown(current_weapon)
			weapon_cooldown_maxes[current_weapon] = max_cd
			weapon_cooldowns[current_weapon] = max_cd
			_squash = Vector2(1.16, 0.88)
			sound_requested.emit("bead")
			beads_fired.emit(global_position, aim_dir, dmg, count, bounces, lvl >= 3)
			return true
		GameConfig.WeaponType.DECOY_BOMB:
			var max_cd := _compute_weapon_cooldown(current_weapon)
			weapon_cooldown_maxes[current_weapon] = max_cd
			weapon_cooldowns[current_weapon] = max_cd
			_squash = Vector2(0.86, 1.20)
			sound_requested.emit("decoy")
			decoy_thrown.emit(global_position, aim_dir, lvl)
			return true
		GameConfig.WeaponType.GOLDEN_TANK:
			if tank_timer > 0.0:
				return false
			var dur := GameConfig.TANK_DURATION + float(lvl - 1) * GameConfig.TANK_DURATION_STEP
			tank_timer = dur
			_was_tank_active = true
			_tank_duration_max = dur
			var max_cd := _compute_weapon_cooldown(current_weapon)
			weapon_cooldown_maxes[current_weapon] = max_cd
			weapon_cooldowns[current_weapon] = max_cd
			_squash = Vector2(1.34, 1.34)
			sound_requested.emit("tank")
			tank_activated.emit(dur)
			return true
		_:
			return false


func take_damage(amount: int, from_pos: Vector2) -> bool:
	if _invuln_timer > 0.0 or hp <= 0 or is_tank_active():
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


func update_player(delta: float, obstacles: Array[Rect2], room_rect: Rect2) -> void:
	_anim_time += delta
	_invuln_timer = maxf(0.0, _invuln_timer - delta)
	for it in ITEM_ORDER:
		item_cooldowns[it] = maxf(0.0, float(item_cooldowns.get(it, 0.0)) - delta)
	for wt in WEAPON_ORDER:
		# 黄金战车激活期间不恢复自身冷却，彻底避免无限无缝变车
		if wt == GameConfig.WeaponType.GOLDEN_TANK and tank_timer > 0.0:
			continue
		weapon_cooldowns[wt] = maxf(0.0, float(weapon_cooldowns.get(wt, 0.0)) - delta)
	_switch_lock_timer = maxf(0.0, _switch_lock_timer - delta)
	_dash_cooldown = maxf(0.0, _dash_cooldown - delta)
	tank_timer = maxf(0.0, tank_timer - delta)
	if _was_tank_active and tank_timer <= 0.0:
		_was_tank_active = false
		tank_ended.emit(global_position, maxi(1, get_weapon_level(GameConfig.WeaponType.GOLDEN_TANK)))
	_pan_visual_timer = maxf(0.0, _pan_visual_timer - delta)
	_squash = _squash.lerp(Vector2.ONE, minf(delta * 12.0, 1.0))

	if _controls_enabled:
		var mouse_world := get_global_mouse_position()
		var to_mouse := mouse_world - global_position
		if to_mouse.length_squared() > 9.0:
			aim_dir = to_mouse.normalized()
		_handle_input()

	var input_dir := _read_move_input() if _controls_enabled else Vector2.ZERO
	if input_dir.length_squared() > 0.01:
		facing = input_dir

	var move_speed := GameConfig.PLAYER_BASE_SPEED + speed_bonus
	if is_tank_active():
		move_speed += GameConfig.TANK_SPEED_BONUS
	elif _mud_slow_active and not is_airborne() and _jetpack_timer <= 0.0:
		move_speed *= GameConfig.MUD_SLOW_FACTOR

	if _jetpack_timer > 0.0:
		_jetpack_timer = maxf(0.0, _jetpack_timer - delta)
		if input_dir.length_squared() > 0.01:
			_jetpack_dir = _jetpack_dir.lerp(input_dir, minf(delta * 6.5, 1.0)).normalized()
		var jet_lvl := maxf(1.0, float(get_item_level(GameConfig.ItemType.JETPACK)))
		velocity_xy = _jetpack_dir * (GameConfig.JETPACK_SPEED + (jet_lvl - 1.0) * 45.0)
		var target_z := GameConfig.JETPACK_CRUISE_Z + (jet_lvl - 1.0) * 6.0
		z_height = lerpf(z_height, target_z, minf(delta * 14.0, 1.0))
		z_velocity = 0.0
	elif _dash_timer > 0.0:
		_dash_timer = maxf(0.0, _dash_timer - delta)
		velocity_xy = _dash_dir * GameConfig.PLAYER_DASH_SPEED
	else:
		velocity_xy = input_dir * move_speed + _spring_horiz_vel
		_spring_horiz_vel = _spring_horiz_vel.move_toward(Vector2.ZERO, delta * 680.0)
		z_velocity -= GameConfig.GRAVITY * delta
		z_height += z_velocity * delta
		if z_height <= 0.0:
			z_height = 0.0
			if _was_airborne and absf(z_velocity) > 160.0:
				_squash = Vector2(1.28, 0.74)
				land_impact.emit(global_position, clampf(absf(z_velocity) / 700.0, 0.35, 1.0))
			z_velocity = 0.0

	var total_vel := velocity_xy + _knockback_vel
	_knockback_vel = _knockback_vel.move_toward(Vector2.ZERO, delta * 1450.0)

	var next_pos := global_position
	# 黄金战车也不再无脑穿矮障，必须走位绕柱或借助弹簧/喷气！
	var skip_low_obstacles := is_airborne()
	next_pos.x += total_vel.x * delta
	next_pos = _resolve_room_bounds(next_pos, room_rect)
	if not skip_low_obstacles:
		next_pos = _resolve_obstacles(next_pos, obstacles, true)

	next_pos.y += total_vel.y * delta
	next_pos = _resolve_room_bounds(next_pos, room_rect)
	if not skip_low_obstacles:
		next_pos = _resolve_obstacles(next_pos, obstacles, false)

	global_position = next_pos
	_was_airborne = z_height > 4.0

	_update_trail(delta, _jetpack_timer > 0.0 or _dash_timer > 0.0 or is_tank_active() or _spring_horiz_vel.length() > 140.0)
	queue_redraw()


func _handle_input() -> void:
	if Input.is_action_just_pressed("dash") and _dash_cooldown <= 0.0 and _dash_timer <= 0.0:
		var dir := _read_move_input()
		_dash_dir = dir if dir.length_squared() > 0.01 else facing
		_dash_timer = GameConfig.PLAYER_DASH_DURATION
		_dash_cooldown = GameConfig.PLAYER_DASH_COOLDOWN
		_invuln_timer = maxf(_invuln_timer, GameConfig.PLAYER_DASH_DURATION * 0.85)
		_squash = Vector2(1.26, 0.78)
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
		GameConfig.WeaponType.GOLDEN_TANK:
			return maxf(GameConfig.TANK_COOLDOWN_MIN, GameConfig.TANK_COOLDOWN - float(lvl - 1) * GameConfig.TANK_COOLDOWN_STEP)
		GameConfig.WeaponType.BEADS:
			return maxf(0.45, GameConfig.BEADS_COOLDOWN - float(lvl - 1) * 0.11)
		GameConfig.WeaponType.DECOY_BOMB:
			return maxf(3.8, GameConfig.DECOY_COOLDOWN - float(lvl - 1) * 0.65)
		_:
			return 1.0


func _read_move_input() -> Vector2:
	var x := Input.get_axis("move_left", "move_right")
	var y := Input.get_axis("move_up", "move_down")
	var v := Vector2(x, y)
	return v.normalized() if v.length() > 1.0 else v


func _resolve_room_bounds(pos: Vector2, room_rect: Rect2) -> Vector2:
	var r := GameConfig.TANK_RADIUS if is_tank_active() else GameConfig.PLAYER_RADIUS
	pos.x = clampf(pos.x, room_rect.position.x + r, room_rect.end.x - r)
	pos.y = clampf(pos.y, room_rect.position.y + r, room_rect.end.y - r)
	return pos


func _resolve_obstacles(pos: Vector2, obstacles: Array[Rect2], resolve_x: bool) -> Vector2:
	var r := GameConfig.PLAYER_RADIUS * 0.85
	var p_rect := Rect2(pos.x - r, pos.y - r * 0.72, r * 2.0, r * 1.44)
	for obs in obstacles:
		if p_rect.intersects(obs):
			if resolve_x:
				if pos.x < obs.get_center().x:
					pos.x = obs.position.x - r
				else:
					pos.x = obs.end.x + r
			else:
				if pos.y < obs.get_center().y:
					pos.y = obs.position.y - r * 0.72
				else:
					pos.y = obs.end.y + r * 0.72
			p_rect = Rect2(pos.x - r, pos.y - r * 0.72, r * 2.0, r * 1.44)
	return pos


func _update_trail(delta: float, emit_new: bool) -> void:
	for i in range(_trail.size() - 1, -1, -1):
		_trail[i]["life"] -= delta * 5.2
		if _trail[i]["life"] <= 0.0:
			_trail.remove_at(i)
	if emit_new:
		_trail_timer -= delta
		if _trail_timer <= 0.0:
			_trail_timer = 0.032
			var col := GameConfig.COLOR_TANK if is_tank_active() else (GameConfig.get_item_color(current_item) if _jetpack_timer > 0.0 else GameConfig.COLOR_PLAYER_ACCENT)
			_trail.append({
				"pos": global_position,
				"z": z_height,
				"life": 1.0,
				"color": col,
			})


func _draw() -> void:
	# 巴雷特激光瞄准线（极强瞄准反馈！）
	if _controls_enabled and current_weapon == GameConfig.WeaponType.BARRETT and not is_tank_active():
		var ready := get_weapon_cooldown(current_weapon) <= 0.0 and _switch_lock_timer <= 0.0
		var laser_col := Color(GameConfig.COLOR_BARRETT.r, GameConfig.COLOR_BARRETT.g, GameConfig.COLOR_BARRETT.b, 0.55 if ready else 0.16)
		draw_line(Vector2(0.0, -14.0 - z_height), Vector2(0.0, -14.0 - z_height) + aim_dir * 680.0, laser_col, 2.2 if ready else 1.2)

	# 残影
	for t in _trail:
		var local_p: Vector2 = t["pos"] - global_position + Vector2(0.0, -float(t["z"]))
		var alpha := float(t["life"]) * 0.35
		var c: Color = t["color"]
		draw_circle(local_p + Vector2(0, -10), (22.0 if is_tank_active() else 14.0) * float(t["life"]), Color(c.r, c.g, c.b, alpha))

	# 地面阴影
	var shadow_scale := clampf(1.0 - z_height / 190.0, 0.36, 1.0)
	var shadow_alpha := GameConfig.COLOR_SHADOW.a * shadow_scale
	var base_r := GameConfig.TANK_RADIUS if is_tank_active() else GameConfig.PLAYER_RADIUS
	draw_set_transform(Vector2(0.0, 10.0), 0.0, Vector2(shadow_scale, shadow_scale * 0.56))
	draw_circle(Vector2.ZERO, base_r * 1.12, Color(0.03, 0.03, 0.08, shadow_alpha))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	# 角色反转形态：黄金战车（保留爽点，脚下增加剩余持续进度条）
	if is_tank_active():
		var blink_end := tank_timer < 0.85 and int(_anim_time * 16.0) % 2 == 0
		draw_set_transform(Vector2(0.0, -z_height), 0.0, _squash)
		var ring_r := 36.0 + sin(_anim_time * 18.0) * 3.0
		var tank_col := Color("#fff59d") if blink_end else GameConfig.COLOR_TANK
		draw_arc(Vector2(0, -12), ring_r, 0.0, TAU, 24, Color(tank_col.r, tank_col.g, tank_col.b, 0.65), 3.0)
		var chassis := Rect2(-24, -30, 48, 38)
		draw_rect(chassis, tank_col)
		draw_rect(Rect2(-24, -36, 48, 11), Color("#fff59d"))
		draw_rect(chassis, Color("#ff8f00"), false, 3.0)
		var spike_base := Vector2(0, -12)
		for i in range(6):
			var ang := _anim_time * 7.5 + TAU * float(i) / 6.0
			var p1 := spike_base + Vector2(cos(ang) * 28.0, sin(ang) * 22.0)
			var p2 := spike_base + Vector2(cos(ang) * 40.0, sin(ang) * 32.0)
			draw_line(p1, p2, Color("#fff59d"), 3.5)
		draw_rect(Rect2(-12, -25, 24, 9), Color("#15192e"))
		draw_circle(Vector2(-5, -20.5), 2.6, tank_col)
		draw_circle(Vector2(5, -20.5), 2.6, tank_col)
		# 脚下战车剩余时间条
		var pct := clampf(tank_timer / maxf(_tank_duration_max, 0.1), 0.0, 1.0)
		draw_rect(Rect2(-26, 16, 52, 6), Color("#1a1304"))
		draw_rect(Rect2(-26, 16, 52 * pct, 6), tank_col)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		return

	var blink := _invuln_timer > 0.0 and int(_anim_time * 18.0) % 2 == 0
	if blink:
		return
	var body_color := GameConfig.COLOR_PLAYER_HURT if _invuln_timer > 0.85 else GameConfig.COLOR_PLAYER
	draw_set_transform(Vector2(0.0, -z_height), 0.0, _squash)

	# 弹簧挂件
	if get_item_level(GameConfig.ItemType.SPRING_BOOTS) > 0:
		var coil_w := 14.0
		var coil_y := 6.0 if z_height > 4.0 else 4.0
		draw_line(Vector2(-coil_w, coil_y), Vector2(coil_w, coil_y + 3.0), GameConfig.COLOR_SPRING, 3.0)
		draw_line(Vector2(coil_w, coil_y + 3.0), Vector2(-coil_w, coil_y + 6.0), GameConfig.COLOR_SPRING, 3.0)

	# 喷气挂件
	if get_item_level(GameConfig.ItemType.JETPACK) > 0:
		draw_colored_polygon(PackedVector2Array([Vector2(-18, -14), Vector2(-11, -14), Vector2(-14, 3)]), GameConfig.COLOR_JETPACK)
		draw_colored_polygon(PackedVector2Array([Vector2(11, -14), Vector2(18, -14), Vector2(14, 3)]), GameConfig.COLOR_JETPACK)
		if _jetpack_timer > 0.0:
			var flame_h := 14.0 + sin(_anim_time * 55.0) * 5.0
			draw_colored_polygon(PackedVector2Array([Vector2(-17, 3), Vector2(-12, 3), Vector2(-14.5, 3 + flame_h)]), GameConfig.COLOR_SPRING)
			draw_colored_polygon(PackedVector2Array([Vector2(12, 3), Vector2(17, 3), Vector2(14.5, 3 + flame_h)]), GameConfig.COLOR_SPRING)

	# 躯干
	var torso := Rect2(-13.0, -24.0, 26.0, 26.0)
	draw_rect(torso, body_color)
	draw_rect(Rect2(-13.0, -27.0, 26.0, 10.0), body_color.lightened(0.08))
	draw_rect(torso, GameConfig.COLOR_PLAYER_ACCENT, false, 2.2)

	# 面罩
	var eye_offset := facing * 5.0
	var visor := Rect2(-9.0 + eye_offset.x * 0.55, -20.0 + eye_offset.y * 0.35, 18.0, 7.0)
	draw_rect(visor, Color("#15192e"))
	draw_circle(visor.position + Vector2(5.0, 3.5), 2.1, GameConfig.COLOR_PLAYER_ACCENT)
	draw_circle(visor.position + Vector2(13.0, 3.5), 2.1, GameConfig.COLOR_PLAYER_ACCENT)

	# 手持反击武器剪影
	if current_weapon == GameConfig.WeaponType.BARRETT:
		var gun_end := aim_dir * 34.0
		draw_line(Vector2(0, -14), Vector2(0, -14) + gun_end, Color("#242838"), 7.0)
		draw_line(Vector2(0, -14) + aim_dir * 26.0, Vector2(0, -14) + gun_end + aim_dir * 4.0, GameConfig.COLOR_BARRETT, 4.5)
	elif current_weapon == GameConfig.WeaponType.PAN:
		var pan_angle := aim_dir.angle() + (0.9 if _pan_visual_timer > 0.0 else 0.0)
		var pan_dir := Vector2.from_angle(pan_angle)
		draw_line(Vector2(0, -12), Vector2(0, -12) + pan_dir * 18.0, Color("#4a3728"), 4.5)
		draw_circle(Vector2(0, -12) + pan_dir * 24.0, 9.5, Color("#2d3242"))
		draw_arc(Vector2(0, -12) + pan_dir * 24.0, 9.5, 0.0, TAU, 14, GameConfig.COLOR_PAN, 2.2)
	elif current_weapon == GameConfig.WeaponType.BEADS:
		for i in range(3):
			var bp := Vector2(0, -14) + aim_dir.rotated((float(i) - 1.0) * 0.32) * 20.0
			draw_circle(bp, 4.2, GameConfig.COLOR_BEADS)
	elif current_weapon == GameConfig.WeaponType.DECOY_BOMB:
		var dp := Vector2(0, -14) + aim_dir * 18.0
		draw_rect(Rect2(dp.x - 6, dp.y - 7, 12, 14), GameConfig.COLOR_DECOY)

	# 环绕冰晶
	var freeze_lvl := get_item_level(GameConfig.ItemType.FREEZE_BOMB)
	if freeze_lvl > 0:
		var orb_count := mini(freeze_lvl, 3)
		for i in range(orb_count):
			var ang := _anim_time * 3.0 + TAU * float(i) / float(orb_count)
			var orb_p := Vector2(cos(ang) * 24.0, -14.0 + sin(ang) * 9.0)
			draw_colored_polygon(PackedVector2Array([
				orb_p + Vector2(0, -5), orb_p + Vector2(4, 0),
				orb_p + Vector2(0, 5), orb_p + Vector2(-4, 0)
			]), GameConfig.COLOR_FREEZE)

	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
