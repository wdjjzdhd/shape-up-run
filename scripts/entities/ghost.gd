class_name GhostEntity
extends Node2D

## 2.5D 斜俯视差异化女鬼实体（4 种鬼种 + 独立血量 + 撞墙连环爆 + 逃跑态）：
## WRAITH（怨鬼）/ BLINKER（闪现鬼）/ BRUTE（重装盾鬼）/ SPLITTER（分裂小鬼）。

signal telegraph_started
signal player_caught(from_pos: Vector2)
signal wall_slammed(ghost: GhostEntity, pos: Vector2)
signal blink_performed(pos: Vector2)
signal blink_land_wave(pos: Vector2, radius: float)
signal mud_dropped(mud_rect: Rect2, life: float)
signal split_requested(pos: Vector2, level: int)
signal died(ghost: GhostEntity, pos: Vector2, reason: String)

enum GhostState {
	CHASE,
	TELEGRAPH,
	CHARGE,
	RECOVER,
	BLINK_WINDUP,
	FLEE,
	SUSPICIOUS, # 丢失伪装目标后围绕最后消失点疑惑巡逻
}

var ground_z: float = 0.0
var z_height: float = 0.0
var _fall_speed := 0.0
var _spawn_checked := false
var ghost_type: int = GameConfig.GhostType.WRAITH
var is_mini: bool = false # 分裂出来的迷你小鬼（不会二次分裂）

var shape_level: int = 1
var room_speed_bonus: float = 0.0
var is_enraged: bool = false

var max_hp: float = GameConfig.GHOST_BASE_HP
var hp: float = GameConfig.GHOST_BASE_HP
var is_dead: bool = false

var state: int = GhostState.CHASE
var _state_timer: float = 0.0
var _charge_cooldown: float = 2.6
var _charge_dir: Vector2 = Vector2.UP
var _charges_left: int = 1
var _blink_cooldown: float = 3.2
var _blink_target: Vector2 = Vector2.ZERO
var _mud_timer: float = 1.6
var _env_force: Vector2 = Vector2.ZERO
var _suspicious_pos: Vector2 = Vector2.ZERO
var _suspicious_timer: float = 0.0
var _stare_timer := 0.0
var _staring := false
var _tracking_hidden := false
var _alert_pending := false
var _floor_slippery: bool = false

var _freeze_timer: float = 0.0
var _spawn_delay: float = 0.0
var _spawn_delay_max: float = 1.0
var _hit_flash_timer: float = 0.0
var _knock_vel: Vector2 = Vector2.ZERO
var _slam_armed: bool = false
var _slam_damage_cooldown: float = 0.0

var _anim_time: float = 0.0
var _face_left: bool = false
var _trail: Array[Dictionary] = []
var _trail_timer: float = 0.0
var _active: bool = false


func _ready() -> void:
	z_index = 11
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func setup_ghost(
	start_pos: Vector2,
	level: int,
	enraged: bool,
	extra_speed: float,
	spawn_delay: float,
	gtype: int = GameConfig.GhostType.WRAITH,
	mini_spawn: bool = false,
	physics: WorldPhysics = null
) -> void:
	global_position = start_pos
	ghost_type = gtype
	is_mini = mini_spawn
	shape_level = maxi(1, level)
	_spawn_checked = false
	ground_z = 0.0
	z_height = 0.0
	_fall_speed = 0.0
	if physics != null and physics.is_configured():
		_place_safely(physics, start_pos)

	var base_hp := GameConfig.GHOST_BASE_HP + float(shape_level - 1) * GameConfig.GHOST_HP_PER_LEVEL
	match ghost_type:
		GameConfig.GhostType.BLINKER:
			base_hp *= 0.84
		GameConfig.GhostType.BRUTE:
			base_hp *= 2.25
		GameConfig.GhostType.SPLITTER:
			base_hp = (36.0 if mini_spawn else 56.0) + float(shape_level - 1) * 11.0

	if enraged:
		base_hp *= 1.15
	max_hp = base_hp
	hp = max_hp
	is_dead = false
	visible = true
	room_speed_bonus = extra_speed
	is_enraged = enraged
	state = GhostState.CHASE
	_state_timer = 0.0
	_charge_cooldown = maxf(1.8, GameConfig.GHOST_CHARGE_COOLDOWN - float(shape_level - 1) * 0.25)
	_blink_cooldown = randf_range(2.2, GameConfig.BLINKER_COOLDOWN)
	_mud_timer = randf_range(1.0, GameConfig.BRUTE_MUD_INTERVAL)
	_env_force = Vector2.ZERO
	_suspicious_timer = 0.0
	_suspicious_pos = Vector2.INF
	_stare_timer = 0.0
	_staring = false
	_tracking_hidden = false
	_alert_pending = false
	_floor_slippery = false
	_charges_left = 1
	_freeze_timer = 0.0
	_spawn_delay = spawn_delay
	_spawn_delay_max = maxf(spawn_delay, 0.01)
	_hit_flash_timer = 0.0
	_knock_vel = Vector2.ZERO
	_slam_armed = false
	_slam_damage_cooldown = 0.0
	_trail.clear()
	_active = true
	queue_redraw()


func set_active(active: bool) -> void:
	_active = active


func get_spawn_delay() -> float:
	return _spawn_delay


func is_spawning() -> bool:
	return _spawn_delay > 0.0


func alert_to_position(world_pos: Vector2, aggressive: bool = true) -> void:
	_suspicious_pos = world_pos
	_suspicious_timer = 0.0 if aggressive else GameConfig.MIMIC_SUSPICIOUS_TIME
	_stare_timer = 0.0
	_staring = false
	_tracking_hidden = false
	_alert_pending = aggressive
	_state_timer = 0.0
	state = GhostState.CHASE if aggressive else GhostState.SUSPICIOUS
	queue_redraw()


func is_frozen() -> bool:
	return _freeze_timer > 0.0


func is_charge_vulnerable() -> bool:
	return state == GhostState.TELEGRAPH or state == GhostState.CHARGE


func is_slam_armed() -> bool:
	return _slam_armed and _knock_vel.length() >= GameConfig.GHOST_SLAM_MIN_SPEED


func apply_freeze(duration: float) -> void:
	if is_dead:
		return
	_freeze_timer = maxf(_freeze_timer, duration)
	if state == GhostState.TELEGRAPH or state == GhostState.CHARGE or state == GhostState.BLINK_WINDUP:
		state = GhostState.CHASE
		_state_timer = 0.0
	queue_redraw()


func set_env_state(env_force: Vector2, slippery: bool) -> void:
	_env_force = env_force
	_floor_slippery = slippery


func apply_knockback(velocity: Vector2, arm_slam: bool = false) -> void:
	if is_dead:
		return
	var resist := 0.52 if ghost_type == GameConfig.GhostType.BRUTE else 1.0
	_knock_vel = velocity * resist
	_slam_armed = arm_slam
	_spawn_delay = 0.0
	if state == GhostState.TELEGRAPH or state == GhostState.CHARGE or state == GhostState.BLINK_WINDUP:
		state = GhostState.RECOVER
		_state_timer = 0.42


func take_damage(amount: float, reason: String = "KO!", prevent_split: bool = false) -> bool:
	if is_dead:
		return false
	hp = maxf(0.0, hp - amount)
	_hit_flash_timer = 0.14
	if hp <= 0.0:
		is_dead = true
		_active = false
		visible = false
		queue_redraw()
		if ghost_type == GameConfig.GhostType.SPLITTER and not is_mini and not prevent_split:
			split_requested.emit(global_position, shape_level)
		died.emit(self, global_position, reason)
		return true
	queue_redraw()
	return false


func get_radius() -> float:
	var base := GameConfig.GHOST_BASE_RADIUS + float(mini(shape_level - 1, 5)) * 2.0
	match ghost_type:
		GameConfig.GhostType.BRUTE:
			return base * 1.28
		GameConfig.GhostType.SPLITTER:
			return base * (0.64 if is_mini else 0.86)
		GameConfig.GhostType.BLINKER:
			return base * 0.94
		_:
			return base


func _pursuit_target(delta: float, player: PlayerEntity, physics: WorldPhysics) -> Vector2:
	var pos := player.global_position
	_staring = false
	if _alert_pending:
		if player.mimic_phase in [PlayerEntity.MimicPhase.TUNING, PlayerEntity.MimicPhase.HIDDEN]:
			_alert_pending = false
		elif global_position.distance_to(_suspicious_pos) <= get_radius():
			_alert_pending = false
		else:
			return _suspicious_pos

	if player.mimic_phase == PlayerEntity.MimicPhase.HIDDEN:
		if not _tracking_hidden:
			if not _suspicious_pos.is_finite():
				_suspicious_pos = pos
			alert_to_position(_suspicious_pos, false)
			_tracking_hidden = true
		var close := global_position.distance_to(pos) <= GameConfig.MIMIC_OK_DETECT_DIST
		if not close or (physics != null and physics.is_line_blocked(global_position, pos)):
			_stare_timer = 0.0
		elif player.mimic_tier == 2 or player.mimic_tell_active:
			# 单次破绽短于识破阈值，完美拟态在视线未断时跨破绽累计。
			_staring = true
			_stare_timer += delta
			if _stare_timer >= GameConfig.MIMIC_OK_STARE_TIME:
				alert_to_position(pos)
				player.cancel_mimic("caught")
			return pos
	elif _tracking_hidden or player.mimic_phase == PlayerEntity.MimicPhase.TUNING:
		if state == GhostState.SUSPICIOUS:
			state = GhostState.CHASE
		_tracking_hidden = false
		_stare_timer = 0.0
		_suspicious_timer = 0.0

	if state == GhostState.SUSPICIOUS:
		_suspicious_timer = maxf(0.0, _suspicious_timer - delta)
		if _suspicious_timer > 0.0:
			var angle := TAU * _suspicious_timer / GameConfig.MIMIC_SUSPICIOUS_TIME
			return _suspicious_pos + Vector2.from_angle(angle) * GameConfig.MIMIC_SEARCH_RADIUS
		if _tracking_hidden:
			return global_position
		state = GhostState.CHASE
	if physics == null or not physics.is_line_blocked(global_position, pos):
		_suspicious_pos = pos
	return pos


func update_ghost(delta: float, player: PlayerEntity, room_rect: Rect2, obstacles: Array[Rect2], room_number: int, room_view: RoomView = null) -> void:
	_anim_time += delta
	_hit_flash_timer = maxf(0.0, _hit_flash_timer - delta)
	_slam_damage_cooldown = maxf(0.0, _slam_damage_cooldown - delta)
	_update_trail(delta, state == GhostState.CHARGE or is_slam_armed())
	if is_dead:
		visible = false
		queue_redraw()
		return
	if not _active:
		queue_redraw()
		return

	var physics := room_view.physics if room_view != null else null
	if physics != null and physics.is_configured():
		if not _spawn_checked:
			_place_safely(physics, global_position)
	else:
		physics = null
		ground_z = 0.0
		z_height = 0.0
		_spawn_checked = false

	if _spawn_delay > 0.0:
		_spawn_delay = maxf(0.0, _spawn_delay - delta)
		queue_redraw()
		return

	# 被平底锅拍飞的高速击飞轨迹与撞墙爆（肥皂浴缸里大幅降低摩擦，滑得超远！）
	if _knock_vel.length() > 25.0:
		var prev_pos := global_position
		global_position += (_knock_vel + _env_force * 0.45) * delta
		var decel := 420.0 if _floor_slippery else 980.0
		_knock_vel = _knock_vel.move_toward(Vector2.ZERO, delta * decel)
		var slammed := false
		var r := get_radius() * 0.72
		if physics != null:
			slammed = _sweep_motion(physics, prev_pos, delta)
			if is_dead:
				return
		elif room_view != null:
			var clamped := room_view.clamp_entity_pos(global_position, r)
			if clamped.distance_to(global_position) > 0.5:
				global_position = clamped
				slammed = true
		else:
			if global_position.x <= room_rect.position.x + r or global_position.x >= room_rect.end.x - r:
				global_position.x = clampf(global_position.x, room_rect.position.x + r, room_rect.end.x - r)
				slammed = true
			if global_position.y <= room_rect.position.y + r or global_position.y >= room_rect.end.y - r:
				global_position.y = clampf(global_position.y, room_rect.position.y + r, room_rect.end.y - r)
				slammed = true
		if physics == null and not slammed:
			for obs in obstacles:
				if obs.grow(r * 0.7).has_point(global_position):
					global_position = prev_pos
					slammed = true
					break
		if slammed and _slam_armed and _slam_damage_cooldown <= 0.0:
			_slam_damage_cooldown = 0.25
			_slam_armed = false
			_knock_vel = Vector2.ZERO
			wall_slammed.emit(self, global_position)
			take_damage(GameConfig.WALL_SLAM_DAMAGE, "WALL SLAM!", true)
		queue_redraw()
		return
	else:
		_slam_armed = false

	if _freeze_timer > 0.0:
		_freeze_timer = maxf(0.0, _freeze_timer - delta)
		if physics != null:
			_sweep_motion(physics, global_position, delta)
		queue_redraw()
		return

	var target_pos := _pursuit_target(delta, player, physics)
	var prev_pos := global_position
	var r_bound := get_radius() * GameConfig.GHOST_COLLISION_SCALE
	if physics != null:
		target_pos = physics.next_waypoint(global_position, target_pos, r_bound)
	var to_target := target_pos - global_position
	var dist := global_position.distance_to(player.global_position)
	var dir_to_target := to_target.normalized()
	if physics == null and dist <= 1.0 and state == GhostState.CHASE and not _alert_pending:
		dir_to_target = Vector2.UP
	var facing_dir := _charge_dir if state == GhostState.CHARGE else dir_to_target
	if absf(facing_dir.x) > 0.14:
		_face_left = facing_dir.x < 0.0

	var base_speed := minf(
		GameConfig.GHOST_BASE_SPEED + float(room_number - 1) * GameConfig.GHOST_SPEED_PER_ROOM + float(shape_level - 1) * 14.0,
		GameConfig.GHOST_MAX_BASE_SPEED
	)
	match ghost_type:
		GameConfig.GhostType.BLINKER:
			base_speed *= 0.92
		GameConfig.GhostType.BRUTE:
			base_speed *= 0.78
		GameConfig.GhostType.SPLITTER:
			base_speed *= (1.32 if is_mini else 1.20)

	base_speed += room_speed_bonus
	if is_enraged:
		base_speed *= 1.18

	# 盾鬼周期在身后滴落临时减速泥沼
	if ghost_type == GameConfig.GhostType.BRUTE and state != GhostState.FLEE:
		_mud_timer -= delta
		if _mud_timer <= 0.0:
			_mud_timer = GameConfig.BRUTE_MUD_INTERVAL
			var msz := GameConfig.BRUTE_MUD_SIZE
			mud_dropped.emit(Rect2(global_position - msz * 0.5, msz), GameConfig.BRUTE_MUD_LIFE)

	if state == GhostState.FLEE:
		state = GhostState.CHASE
	var blinking := state == GhostState.BLINK_WINDUP
	var charging := state == GhostState.CHARGE
	if _alert_pending:
		global_position += to_target.limit_length(base_speed * GameConfig.MIMIC_ALERT_SPEED_SCALE * delta)
	elif state == GhostState.SUSPICIOUS:
		if not _staring:
			global_position += to_target.limit_length(base_speed * GameConfig.MIMIC_SEARCH_SPEED_SCALE * delta)
	else:
		_step_ai(delta, player, room_rect, base_speed, dist, dir_to_target, physics)
	if physics != null:
		if blinking:
			prev_pos = global_position
		elif not charging:
			global_position = prev_pos + (global_position - prev_pos).limit_length(to_target.length())

	if not _staring:
		global_position += _env_force * delta
	if physics != null:
		_sweep_motion(physics, prev_pos, delta)
		if is_dead:
			return
	elif room_view != null:
		global_position = room_view.clamp_entity_pos(global_position, r_bound)
	else:
		global_position.x = clampf(global_position.x, room_rect.position.x + r_bound, room_rect.end.x - r_bound)
		global_position.y = clampf(global_position.y, room_rect.position.y + r_bound, room_rect.end.y - r_bound)

	# 碰撞互动：抓捕玩家
	var touch_dist := get_radius() + GameConfig.PLAYER_RADIUS * 0.78
	var touching := global_position.distance_to(player.global_position) <= touch_dist
	if touching and physics != null:
		touching = not physics.is_line_blocked(global_position, player.global_position)
	if touching and not player.is_airborne() and player.mimic_phase in [PlayerEntity.MimicPhase.NONE, PlayerEntity.MimicPhase.BUSTED_STUN]:
		player_caught.emit(global_position)

	queue_redraw()


func _place_safely(physics: WorldPhysics, pos: Vector2) -> void:
	global_position = physics.safe_point(pos, physics.sample(pos).zone, get_radius() * GameConfig.GHOST_COLLISION_SCALE)
	ground_z = physics.sample(global_position).surface_z
	z_height = ground_z
	_fall_speed = 0.0
	_spawn_checked = true


func _sweep_motion(physics: WorldPhysics, origin: Vector2, delta: float) -> bool:
	var radius := get_radius() * GameConfig.GHOST_COLLISION_SCALE
	var result := physics.sweep(origin, global_position, z_height, radius)
	global_position = result.pos
	ground_z = result.surface_z
	_fall_speed += GameConfig.GRAVITY * delta
	z_height = maxf(ground_z, z_height - _fall_speed * delta)
	if z_height == ground_z:
		_fall_speed = 0.0
	if result.fell_in_pit or (z_height <= GameConfig.PIT_DROP_Z_THRESHOLD and physics.sample(global_position).is_pit):
		_slam_armed = false
		take_damage(GameConfig.PIT_KO_DAMAGE, "PIT KO!", true)
		return false
	return result.hit_kind != MapSchema.HitKind.NONE


func _step_ai(delta: float, player: PlayerEntity, room_rect: Rect2, base_speed: float, dist: float, dir_to_player: Vector2, physics: WorldPhysics) -> void:
	match state:
		GhostState.CHASE:
			var perp := Vector2(-dir_to_player.y, dir_to_player.x)
			var sway := perp * sin(_anim_time * 4.2 + float(get_instance_id() % 7)) * (0.28 if ghost_type == GameConfig.GhostType.SPLITTER else 0.20)
			global_position += (dir_to_player + sway).normalized() * base_speed * delta

			if ghost_type == GameConfig.GhostType.WRAITH:
				_charge_cooldown = maxf(0.0, _charge_cooldown - delta)
				if _charge_cooldown <= 0.0 and dist >= GameConfig.GHOST_CHARGE_MIN_DIST and dist <= GameConfig.GHOST_CHARGE_MAX_DIST:
					state = GhostState.TELEGRAPH
					_charge_dir = dir_to_player
					_charges_left = 2 if shape_level >= 3 else 1
					_state_timer = maxf(0.32, GameConfig.GHOST_CHARGE_TELEGRAPH - float(shape_level - 1) * 0.04)
					telegraph_started.emit()
			elif ghost_type == GameConfig.GhostType.BLINKER:
				_blink_cooldown = maxf(0.0, _blink_cooldown - delta)
				if _blink_cooldown <= 0.0 and dist >= 160.0:
					state = GhostState.BLINK_WINDUP
					_state_timer = GameConfig.BLINKER_TELEGRAPH
					var behind := -player.facing.normalized()
					if behind.length_squared() < 0.1:
						behind = Vector2.DOWN
					var offset := (behind.rotated(randf_range(-0.6, 0.6))) * 175.0
					_blink_target = player.global_position + offset
					_blink_target.x = clampf(_blink_target.x, room_rect.position.x + 48.0, room_rect.end.x - 48.0)
					_blink_target.y = clampf(_blink_target.y, room_rect.position.y + 48.0, room_rect.end.y - 48.0)
					if physics != null:
						_blink_target = physics.safe_point(_blink_target, physics.sample(_blink_target).zone, get_radius() * GameConfig.GHOST_COLLISION_SCALE)
					telegraph_started.emit()
		GhostState.TELEGRAPH:
			_state_timer -= delta
			if _state_timer > 0.20:
				_charge_dir = _charge_dir.lerp(dir_to_player, minf(delta * 5.2, 1.0)).normalized()
			if _state_timer <= 0.0:
				state = GhostState.CHARGE
				_state_timer = GameConfig.GHOST_CHARGE_DURATION
		GhostState.CHARGE:
			var charge_spd := GameConfig.GHOST_CHARGE_SPEED + float(shape_level - 1) * 28.0
			global_position += _charge_dir * charge_spd * delta
			_state_timer -= delta
			if _state_timer <= 0.0:
				_charges_left -= 1
				if _charges_left > 0:
					# 怨鬼进化 Lv3+ 二连扑击！
					state = GhostState.TELEGRAPH
					_charge_dir = dir_to_player
					_state_timer = 0.34
					telegraph_started.emit()
				else:
					state = GhostState.RECOVER
					_state_timer = 0.34
					_charge_cooldown = maxf(1.85, GameConfig.GHOST_CHARGE_COOLDOWN - float(shape_level - 1) * 0.24)
		GhostState.BLINK_WINDUP:
			_state_timer -= delta
			if _state_timer <= 0.0:
				if physics != null:
					_place_safely(physics, _blink_target)
				else:
					global_position = _blink_target
				blink_performed.emit(global_position)
				blink_land_wave.emit(global_position, GameConfig.BLINKER_LAND_WAVE_RADIUS)
				state = GhostState.RECOVER
				_state_timer = 0.30
				_blink_cooldown = maxf(2.3, GameConfig.BLINKER_COOLDOWN - float(shape_level - 1) * 0.22)
		GhostState.RECOVER:
			_state_timer -= delta
			if _state_timer <= 0.0:
				state = GhostState.CHASE


func _update_trail(delta: float, emit_new: bool) -> void:
	for i in range(_trail.size() - 1, -1, -1):
		_trail[i]["life"] -= delta * 4.2
		if _trail[i]["life"] <= 0.0:
			_trail.remove_at(i)
	if emit_new:
		_trail_timer -= delta
		if _trail_timer <= 0.0:
			_trail_timer = 0.03
			var col := GameConfig.get_ghost_type_color(ghost_type)
			_trail.append({
				"pos": global_position + Vector2.UP * z_height,
				"life": 1.0,
				"color": col,
			})


func _draw() -> void:
	if is_dead:
		return

	var base_col := GameConfig.get_ghost_type_color(ghost_type)

	# 闪现鬼瞬移落点预警紫圈
	if state == GhostState.BLINK_WINDUP:
		var rel_t := _blink_target - global_position
		var prog := 1.0 - clampf(_state_timer / GameConfig.BLINKER_TELEGRAPH, 0.0, 1.0)
		draw_line(Vector2.ZERO, rel_t, Color(base_col.r, base_col.g, base_col.b, 0.28), 2.0)
		draw_circle(rel_t, 36.0 * (1.2 - prog * 0.3), Color(base_col.r, base_col.g, base_col.b, 0.16 + prog * 0.2))
		draw_arc(rel_t, 34.0 * (1.2 - prog * 0.3), 0.0, TAU, 24, base_col, 3.0)

	# 怨鬼扑击预警射线
	if state == GhostState.TELEGRAPH:
		var line_len := 260.0
		var warn_col := GameConfig.COLOR_GHOST_TELEGRAPH
		warn_col.a = 0.45 + absf(sin(_anim_time * 28.0)) * 0.45
		draw_line(Vector2.ZERO, _charge_dir * line_len, warn_col, 6.0)
		draw_circle(_charge_dir * line_len, 10.0, warn_col)

	# 残影
	for t in _trail:
		var lp: Vector2 = t["pos"] - global_position + Vector2(0, -18)
		var a := float(t["life"]) * 0.34
		var c: Color = t["color"]
		draw_circle(lp, get_radius() * 0.9 * float(t["life"]), Color(c.r, c.g, c.b, a))

	var hover := sin(_anim_time * 5.0) * 6.0
	var r := get_radius()

	# 地面阴影（紧扣碰撞圆心）
	draw_set_transform(Vector2(0.0, 12.0 - ground_z), 0.0, Vector2(1.0, 0.50))
	draw_circle(Vector2.ZERO, r * 1.05, Color(0.08, 0.01, 0.06, 0.45))

	var scale_pulse := 1.0 + (0.12 if (state == GhostState.TELEGRAPH or state == GhostState.BLINK_WINDUP) else 0.0)
	var shake_x := sin(_anim_time * 48.0) * 3.5 if state == GhostState.FLEE else 0.0

	# 计算像素风调制颜色（受击闪白 / 现身淡入 / 冰冻染蓝 / 战车吓跑变紫蓝）
	var mod := Color.WHITE
	if _hit_flash_timer > 0.0:
		mod = Color(2.4, 2.4, 2.4, 1.0)
	elif is_frozen():
		mod = Color(0.55, 0.92, 1.0, 0.92)
	elif state == GhostState.FLEE:
		mod = Color(0.68, 0.78, 1.25, 0.95)
	elif _spawn_delay > 0.0:
		var prog := 1.0 - clampf(_spawn_delay / _spawn_delay_max, 0.0, 1.0)
		mod.a = 0.25 + prog * 0.50 + sin(_anim_time * 24.0) * 0.12
	elif is_enraged:
		mod = Color(1.16, 0.92, 0.96, 1.0)

	# 现身召唤法阵圈
	if _spawn_delay > 0.0:
		var progress := 1.0 - clampf(_spawn_delay / _spawn_delay_max, 0.0, 1.0)
		var ring_r := lerpf(r * 2.4, r * 1.1, progress)
		draw_set_transform(Vector2(0.0, 10.0 - ground_z), 0.0, Vector2(1.0, 0.56))
		draw_arc(Vector2.ZERO, ring_r, 0.0, TAU, 32, Color(base_col.r, base_col.g, base_col.b, 0.38 + progress * 0.55), 3.5)

	draw_set_transform(Vector2(shake_x, hover - z_height), 0.0, Vector2(scale_pulse, scale_pulse))

	# 升级像素 spritesheet 动画绘制（彻底告别几何塑料块！）
	var drew_sprite := false
	var evo_boost := 1.0 + float(mini(shape_level - 1, 5)) * 0.045
	match ghost_type:
		GameConfig.GhostType.BLINKER:
			var f_bl := int(_anim_time * 5.0) % 2
			drew_sprite = SpriteAtlas.draw_sheet_frame(self, "res://assets/sprites/blinker_sheet.png", f_bl, 2, Vector2(0, 12), 1.44 * evo_boost, _face_left, mod)
		GameConfig.GhostType.BRUTE:
			var f_br := int(_anim_time * 2.6) % 2
			drew_sprite = SpriteAtlas.draw_sheet_frame(self, "res://assets/sprites/brute_sheet.png", f_br, 2, Vector2(0, 14), 1.50 * evo_boost, _face_left, mod)
		GameConfig.GhostType.SPLITTER:
			var f_sp := int(_anim_time * 6.5) % 2
			var mini_sc := 0.72 if is_mini else 1.0
			drew_sprite = SpriteAtlas.draw_sheet_frame(self, "res://assets/sprites/splitter_sheet.png", f_sp, 2, Vector2(0, 10), 1.42 * mini_sc * evo_boost, _face_left, mod)
		_:
			var f_wr := 3 if (state == GhostState.TELEGRAPH or state == GhostState.CHARGE) else (int(_anim_time * 5.5) % 3)
			drew_sprite = SpriteAtlas.draw_sheet_frame(self, "res://assets/sprites/wraith_sheet.png", f_wr, 4, Vector2(0, 14), 1.48 * evo_boost, _face_left, mod)

	if not drew_sprite:
		var fallback_col := GameConfig.COLOR_GHOST_FROZEN if is_frozen() else (GameConfig.COLOR_GHOST_FLEE if state == GhostState.FLEE else base_col)
		draw_circle(Vector2(0, -24), r, fallback_col)

	# 进化光焰/符咒点（Lv2+ 轻量点缀强化 SHAPE UP 进化辨识度）
	if shape_level >= 2 and ghost_type != GameConfig.GhostType.SPLITTER:
		var orb_count := mini(shape_level - 1, 4)
		for i in range(orb_count):
			var ang := _anim_time * 2.6 + TAU * float(i) / float(orb_count)
			var op := Vector2(cos(ang) * (r + 18.0), -30.0 + sin(ang) * 14.0)
			draw_circle(op, 4.5, Color("#100e1c"))
			draw_circle(op, 2.8, base_col)

	if state == GhostState.FLEE:
		var fnt := ThemeDB.fallback_font
		if fnt != null:
			draw_string(fnt, Vector2(-4, -r * 2.6 - 14), "!", HORIZONTAL_ALIGNMENT_LEFT, -1, 20, GameConfig.COLOR_GOLD)

	if is_frozen():
		var ice_box := Rect2(-r - 8, -r * 2.4 - 10, (r + 8) * 2.0, r * 2.5)
		draw_rect(ice_box, Color(GameConfig.COLOR_FREEZE.r, GameConfig.COLOR_FREEZE.g, GameConfig.COLOR_FREEZE.b, 0.24))
		draw_rect(ice_box, GameConfig.COLOR_FREEZE, false, 2.4)

	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	if state == GhostState.SUSPICIOUS and (_staring or _suspicious_timer > 0.0):
		var font := ThemeDB.fallback_font
		var mark := "?!" if _staring else "?"
		var size := GameConfig.MIMIC_MARK_SIZE
		var color := GameConfig.COLOR_GOLD
		if _staring:
			color = GameConfig.COLOR_SPIKE.lightened(maxf(0.0, sin(_anim_time * GameConfig.MIMIC_FLASH_RATE)) * 0.5)
		var width := font.get_string_size(mark, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
		var origin := Vector2(-width * 0.5, hover - z_height - r * 2.7 - size).round()
		draw_string_outline(font, origin, mark, HORIZONTAL_ALIGNMENT_LEFT, -1, size, int(GameConfig.MIMIC_BORDER * 2), GameConfig.MIMIC_INK)
		draw_string(font, origin, mark, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)

	# 受伤后（或盾鬼常驻）在头顶显示清晰像素血条
	if hp < max_hp or ghost_type == GameConfig.GhostType.BRUTE:
		var bar_w := 60.0 if ghost_type == GameConfig.GhostType.BRUTE else 48.0
		var bar_y := -r * 2.7 - 20.0 + hover - z_height
		draw_rect(Rect2(-bar_w * 0.5 - 1, bar_y - 1, bar_w + 2, 8.0), Color("#100e1c"))
		draw_rect(Rect2(-bar_w * 0.5, bar_y, bar_w * clampf(hp / maxf(max_hp, 1.0), 0.0, 1.0), 6.0), base_col)
