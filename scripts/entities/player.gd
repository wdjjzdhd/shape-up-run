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
signal tank_activated(duration: float)
signal tank_ended(world_pos: Vector2, level: int)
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
	GameConfig.WeaponType.GOLDEN_TANK: 0,
}
var weapon_cooldowns: Dictionary = {
	GameConfig.WeaponType.BARRETT: 0.0,
	GameConfig.WeaponType.PAN: 0.0,
	GameConfig.WeaponType.GOLDEN_TANK: 0.0,
}
var weapon_cooldown_maxes: Dictionary = {
	GameConfig.WeaponType.BARRETT: GameConfig.BARRETT_COOLDOWN,
	GameConfig.WeaponType.PAN: GameConfig.PAN_COOLDOWN,
	GameConfig.WeaponType.GOLDEN_TANK: GameConfig.TANK_COOLDOWN,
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
]

var _jetpack_timer: float = 0.0
var _jetpack_dir: Vector2 = Vector2.UP
var _dash_timer: float = 0.0
var _dash_cooldown: float = 0.0
var _dash_dir: Vector2 = Vector2.UP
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
		GameConfig.WeaponType.GOLDEN_TANK: 0,
	}
	weapon_cooldowns = {
		GameConfig.WeaponType.BARRETT: 0.0,
		GameConfig.WeaponType.PAN: 0.0,
		GameConfig.WeaponType.GOLDEN_TANK: 0.0,
	}
	weapon_cooldown_maxes = {
		GameConfig.WeaponType.BARRETT: GameConfig.BARRETT_COOLDOWN,
		GameConfig.WeaponType.PAN: GameConfig.PAN_COOLDOWN,
		GameConfig.WeaponType.GOLDEN_TANK: GameConfig.TANK_COOLDOWN,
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
	if tk > 0:
		parts.append("TNK Lv%d" % tk)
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


var _bound_room: RoomView = null


func update_player(delta: float, obstacles: Array[Rect2], room_rect: Rect2, room_view: RoomView = null) -> void:
	_bound_room = room_view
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
	_recoil_kick = maxf(0.0, _recoil_kick - delta * 46.0)

	if _controls_enabled:
		var mouse_world := get_global_mouse_position()
		var to_mouse := mouse_world - global_position
		if to_mouse.length_squared() > 9.0:
			aim_dir = to_mouse.normalized()
		if absf(aim_dir.x) > 0.12:
			_face_left = aim_dir.x < 0.0
		_handle_input()

	var input_dir := _read_move_input() if _controls_enabled else Vector2.ZERO
	if input_dir.length_squared() > 0.01:
		facing = input_dir

	var move_speed := GameConfig.PLAYER_BASE_SPEED + speed_bonus
	if is_tank_active():
		move_speed += GameConfig.TANK_SPEED_BONUS
	elif _mud_slow_active and not is_airborne() and _jetpack_timer <= 0.0:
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
		_dash_timer = maxf(0.0, _dash_timer - delta)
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
		_move_on_terrain(physics, total_vel * delta, delta, jetting)
	else:
		var next_pos := global_position
		# 黄金战车也不再无脑穿矮障，必须走位绕柱或借助弹簧/喷气！
		var skip_low_obstacles := z_height >= GameConfig.JUMP_CLEAR_Z
		next_pos.x += total_vel.x * delta
		next_pos = _resolve_room_bounds(next_pos, room_rect)
		if not skip_low_obstacles:
			next_pos = _resolve_obstacles(next_pos, obstacles, true)

		next_pos.y += total_vel.y * delta
		next_pos = _resolve_room_bounds(next_pos, room_rect)
		if not skip_low_obstacles:
			next_pos = _resolve_obstacles(next_pos, obstacles, false)

		global_position = next_pos
	_was_airborne = is_airborne()

	_update_trail(delta, _jetpack_timer > 0.0 or _dash_timer > 0.0 or is_tank_active() or _spring_horiz_vel.length() > 140.0)
	queue_redraw()


func _land_on_ground() -> void:
	if z_height <= ground_z:
		z_height = ground_z
		if _was_airborne and absf(z_velocity) > 160.0:
			_squash = Vector2(1.28, 0.74)
			land_impact.emit(global_position, clampf(absf(z_velocity) / 700.0, 0.35, 1.0))
		z_velocity = 0.0


func _move_on_terrain(physics: WorldPhysics, movement: Vector2, delta: float, jetting: bool) -> void:
	var ignore_pit := jetting or is_tank_active() or z_velocity > 0.0
	var result := physics.sweep(
		global_position, global_position + movement, z_height, GameConfig.PLAYER_RADIUS, ignore_pit
	)
	global_position = result.pos
	var over_pit: bool = physics.sample(global_position).is_pit
	_shadow_visibility = move_toward(_shadow_visibility, 0.0 if over_pit else 1.0, delta * GameConfig.PIT_SHADOW_FADE_SPEED)
	if result.fell_in_pit and hp > 0:
		_recover_from_pit(physics, result.zone)
	elif not over_pit:
		ground_z = result.surface_z
		_land_on_ground()
	else:
		# 坑内没有支撑，重力持续积分到坠落阈值。
		ground_z = 0.0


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
		_:
			return 1.0


func _read_move_input() -> Vector2:
	var x := Input.get_axis("move_left", "move_right")
	var y := Input.get_axis("move_up", "move_down")
	var v := Vector2(x, y)
	return v.normalized() if v.length() > 1.0 else v


func _resolve_room_bounds(pos: Vector2, room_rect: Rect2) -> Vector2:
	var r := GameConfig.TANK_RADIUS if is_tank_active() else GameConfig.PLAYER_RADIUS
	if _bound_room != null:
		return _bound_room.clamp_entity_pos(pos, r)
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
	# 残影（已移除长激光瞄准线，保持清爽无多余光标指引）
	for t in _trail:
		var local_p: Vector2 = t["pos"] - global_position + Vector2(0.0, -float(t["z"]))
		var alpha := float(t["life"]) * 0.35
		var c: Color = t["color"]
		draw_circle(local_p + Vector2(0, -10), (22.0 if is_tank_active() else 14.0) * float(t["life"]), Color(c.r, c.g, c.b, alpha))

	# 地面阴影（严格居中对齐碰撞圆心 y=10.0）
	var shadow_scale := clampf(1.0 - (z_height - ground_z) / 190.0, 0.36, 1.0)
	var shadow_alpha := GameConfig.COLOR_SHADOW.a * shadow_scale * _shadow_visibility
	var base_r := GameConfig.TANK_RADIUS if is_tank_active() else GameConfig.PLAYER_RADIUS
	draw_set_transform(Vector2(0.0, 10.0 - ground_z), 0.0, Vector2(shadow_scale, shadow_scale * 0.56))
	draw_circle(Vector2.ZERO, base_r * 1.12, Color(0.03, 0.03, 0.08, shadow_alpha))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	# 角色反转形态：像素黄金驱魔战车（阴影、光环、剩余时间条统一锚定 y=10.0）
	if is_tank_active():
		var blink_end := tank_timer < 0.85 and int(_anim_time * 16.0) % 2 == 0
		var tank_origin := Vector2(0.0, -z_height)
		draw_set_transform(tank_origin, 0.0, _squash)
		var ring_r := 40.0 + sin(_anim_time * 18.0) * 3.0
		var tank_col := Color("#fff59d") if blink_end else GameConfig.COLOR_TANK
		draw_arc(Vector2(0, -18), ring_r, 0.0, TAU, 24, Color(tank_col.r, tank_col.g, tank_col.b, 0.60), 3.0)
		var tint := Color(1.15, 1.15, 0.95) if blink_end else Color.WHITE
		if not SpriteAtlas.draw_sheet_frame(self, "res://assets/sprites/hero_tank.png", 0, 1, Vector2(0, 10), 1.48, _face_left, tint):
			draw_rect(Rect2(-24, -30, 48, 38), tank_col)
		var pct := clampf(tank_timer / maxf(_tank_duration_max, 0.1), 0.0, 1.0)
		draw_rect(Rect2(-28, 16, 56, 6), Color("#100e1c"))
		draw_rect(Rect2(-27, 17, 54 * pct, 4), tank_col)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		return

	var blink := _invuln_timer > 0.0 and int(_anim_time * 18.0) % 2 == 0
	if blink:
		return
	var hurt_tint := Color(1.0, 0.52, 0.58) if _invuln_timer > 0.85 else Color.WHITE
	var body_origin := Vector2(0.0, -z_height)
	draw_set_transform(body_origin, 0.0, _squash)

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
