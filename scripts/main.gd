class_name MainGame
extends Node2D

## 主游戏循环控制器：协调开放大地图 Camera2D、多女鬼群、双槽反击武器、撞墙连环爆与边跑边撞选房。

enum RunState {
	TITLE,
	PLAYING,
	VICTORY,
	GAMEOVER,
}

var _state: int = RunState.TITLE
var _room_number: int = 1
var _best_room_pure: int = 1
var _best_room_inherit: int = 1
var _is_inherit_run: bool = false
var _is_endless_run: bool = false
var _victory_reached: bool = false
var _pending_door_type: int = GameConfig.DoorType.MYSTERY
var _saved_loadout: Dictionary = {}
var _kills_total: int = 0
var _ghost_level: int = 1
var _hitstop_timer: float = 0.0
var _shake_strength: float = 0.0
var _spike_cooldown: float = 0.0

var _room_view: RoomView
var _player: PlayerEntity
var _ghosts: Array[GhostEntity] = []
var _projectiles: ProjectilesLayer
var _fx: FxLayer
var _hud: HudOverlay
var _sfx: SfxSynth
var _camera: Camera2D


func _ready() -> void:
	randomize()
	_build_scene_nodes()
	_setup_title_preview()


func _build_scene_nodes() -> void:
	_sfx = SfxSynth.new()
	add_child(_sfx)

	_room_view = RoomView.new()
	add_child(_room_view)

	_player = PlayerEntity.new()
	add_child(_player)

	_projectiles = ProjectilesLayer.new()
	add_child(_projectiles)

	_fx = FxLayer.new()
	add_child(_fx)

	_camera = Camera2D.new()
	_camera.zoom = GameConfig.CAMERA_ZOOM
	_camera.limit_left = int(GameConfig.ROOM_RECT.position.x - GameConfig.WALL_THICKNESS - 24.0)
	_camera.limit_right = int(GameConfig.ROOM_RECT.end.x + GameConfig.WALL_THICKNESS + 24.0)
	_camera.limit_top = int(GameConfig.ROOM_RECT.position.y - GameConfig.WALL_FACE_HEIGHT - GameConfig.WALL_THICKNESS - 70.0)
	_camera.limit_bottom = int(GameConfig.ROOM_RECT.end.y + GameConfig.WALL_THICKNESS + 32.0)
	_camera.enabled = true
	add_child(_camera)

	_hud = HudOverlay.new()
	add_child(_hud)

	_player.hp_changed.connect(_on_player_hp_changed)
	_player.item_changed.connect(_on_player_item_changed)
	_player.weapon_changed.connect(_on_player_weapon_changed)
	_player.freeze_wave_requested.connect(_on_freeze_wave_requested)
	_player.barrett_fired.connect(_on_barrett_fired)
	_player.pan_swung.connect(_on_pan_swung)
	_player.beads_fired.connect(_on_beads_fired)
	_player.decoy_thrown.connect(_on_decoy_thrown)
	_player.tank_activated.connect(_on_tank_activated)
	_player.tank_ended.connect(_on_tank_ended)
	_player.land_impact.connect(_on_player_land_impact)
	_player.dash_burst.connect(_on_dash_burst)
	_player.sound_requested.connect(_on_sound_requested)
	_player.died.connect(_on_player_died)

	_projectiles.bead_hit_ghost.connect(_on_bead_hit_ghost)
	_projectiles.wave_hit_ghost.connect(_on_wave_hit_ghost)
	_projectiles.decoy_exploded.connect(_on_decoy_exploded)

	_hud.start_requested.connect(_on_start_requested)
	_hud.restart_requested.connect(_on_restart_requested)
	_hud.endless_continue_requested.connect(_on_endless_continue_requested)


func _unhandled_input(event: InputEvent) -> void:
	if _state != RunState.PLAYING:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_1:
				if _player.switch_weapon(GameConfig.WeaponType.BARRETT):
					_show_switch_feedback(GameConfig.get_weapon_name(GameConfig.WeaponType.BARRETT), GameConfig.COLOR_BARRETT)
			KEY_2:
				if _player.switch_weapon(GameConfig.WeaponType.PAN):
					_show_switch_feedback(GameConfig.get_weapon_name(GameConfig.WeaponType.PAN), GameConfig.COLOR_PAN)
			KEY_3:
				if _player.switch_weapon(GameConfig.WeaponType.GOLDEN_TANK):
					_show_switch_feedback(GameConfig.get_weapon_name(GameConfig.WeaponType.GOLDEN_TANK), GameConfig.COLOR_TANK)
			KEY_4:
				if _player.switch_weapon(GameConfig.WeaponType.BEADS):
					_show_switch_feedback(GameConfig.get_weapon_name(GameConfig.WeaponType.BEADS), GameConfig.COLOR_BEADS)
			KEY_5:
				if _player.switch_weapon(GameConfig.WeaponType.DECOY_BOMB):
					_show_switch_feedback(GameConfig.get_weapon_name(GameConfig.WeaponType.DECOY_BOMB), GameConfig.COLOR_DECOY)
			KEY_Q:
				if _player.cycle_item(-1):
					_show_switch_feedback(GameConfig.get_item_name(_player.current_item), GameConfig.get_item_color(_player.current_item))
			KEY_E, KEY_TAB:
				if _player.cycle_item(1):
					_show_switch_feedback(GameConfig.get_item_name(_player.current_item), GameConfig.get_item_color(_player.current_item))
	elif event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			if _player.cycle_weapon(-1):
				_show_switch_feedback(GameConfig.get_weapon_name(_player.current_weapon), GameConfig.get_weapon_color(_player.current_weapon))
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			if _player.cycle_weapon(1):
				_show_switch_feedback(GameConfig.get_weapon_name(_player.current_weapon), GameConfig.get_weapon_color(_player.current_weapon))


func _show_switch_feedback(label: String, color: Color) -> void:
	_fx.spawn_text(_player.global_position + Vector2(0, -40), "⇄ " + label, color, 0.72)
	_sync_hud_state()


func _clear_ghosts() -> void:
	for g in _ghosts:
		if is_instance_valid(g):
			g.queue_free()
	_ghosts.clear()


func _create_ghost_instance(pos: Vector2, gtype: int, enraged: bool, extra_speed: float, spawn_delay: float, mini_spawn: bool = false) -> GhostEntity:
	var g := GhostEntity.new()
	add_child(g)
	g.setup_ghost(pos, _ghost_level, enraged, extra_speed, spawn_delay, gtype, mini_spawn)
	g.telegraph_started.connect(_on_ghost_telegraph)
	g.player_caught.connect(_on_ghost_caught_player)
	g.wall_slammed.connect(_on_ghost_wall_slammed)
	g.blink_performed.connect(_on_ghost_blink_performed)
	g.blink_land_wave.connect(_on_ghost_blink_land_wave)
	g.mud_dropped.connect(_on_ghost_mud_dropped)
	g.tank_struck.connect(_on_ghost_tank_struck)
	g.split_requested.connect(_on_ghost_split_requested)
	g.died.connect(_on_ghost_died)
	_ghosts.append(g)
	return g


func _spawn_ghosts_for_room(player_pos: Vector2, roster: Array[int], enraged: bool, extra_speed: float, spawn_delay: float) -> void:
	_clear_ghosts()
	var n := clampi(roster.size(), 1, GameConfig.GHOST_MAX_COUNT)
	var spots := _get_safe_ghost_spawn_positions(player_pos, n)
	for i in range(n):
		_create_ghost_instance(spots[i], roster[i], enraged, extra_speed, spawn_delay + float(i) * 0.25)


func _build_room_ghost_roster(room_num: int, archetype: String, extra_danger: bool) -> Array[int]:
	if archetype == "rest":
		return [GameConfig.GhostType.WRAITH]
	if room_num == 1:
		return [GameConfig.GhostType.WRAITH]
	if room_num == 2:
		return [GameConfig.GhostType.WRAITH, GameConfig.GhostType.SPLITTER]
	if room_num == GameConfig.VICTORY_ROOM_COUNT:
		# 终局 15 房：四种差异化女鬼齐登场！
		return [
			GameConfig.GhostType.WRAITH,
			GameConfig.GhostType.BLINKER,
			GameConfig.GhostType.BRUTE,
			GameConfig.GhostType.SPLITTER,
		]

	var target := 2
	if room_num >= 16:
		target = 4 if room_num < 20 else 5
	elif room_num >= 10:
		target = 4
	elif room_num >= 5:
		target = 3
	if extra_danger:
		target += 1
	target = clampi(target, 2, GameConfig.GHOST_MAX_COUNT)

	var pool: Array[int] = [
		GameConfig.GhostType.WRAITH,
		GameConfig.GhostType.BLINKER,
		GameConfig.GhostType.BRUTE,
		GameConfig.GhostType.SPLITTER,
	]
	pool.shuffle()
	var roster: Array[int] = [pool[0]]
	for i in range(1, target):
		if i < pool.size():
			roster.append(pool[i])
		else:
			# 防止满屋都是重装盾鬼拖节奏
			roster.append(GameConfig.GhostType.SPLITTER if i % 2 == 0 else GameConfig.GhostType.WRAITH)
	return roster


func _setup_title_preview() -> void:
	_state = RunState.TITLE
	_room_number = 1
	_ghost_level = 1
	_kills_total = 0
	var first_doors: Array[int] = [
		GameConfig.DoorType.BARRETT,
		GameConfig.DoorType.PAN,
		GameConfig.DoorType.TANK,
	]
	_room_view.generate_room(1, "normal", first_doors, false)
	var center := GameConfig.ROOM_RECT.get_center()
	_player.reset_for_run(center + Vector2(0.0, 120.0))
	_player.set_controls_enabled(false)
	_spawn_ghosts_for_room(center + Vector2(0.0, 120.0), [GameConfig.GhostType.WRAITH, GameConfig.GhostType.BLINKER], false, 0.0, 0.0)
	for g in _ghosts:
		g.set_active(false)
	_snap_camera(center)
	_hud.mode = HudOverlay.ScreenMode.TITLE
	_sync_hud_state()


func _on_start_requested() -> void:
	_start_new_run(false)


func _on_restart_requested(keep_weapons: bool) -> void:
	_start_new_run(keep_weapons)


func _on_endless_continue_requested() -> void:
	_is_endless_run = true
	_state = RunState.PLAYING
	_hud.mode = HudOverlay.ScreenMode.PLAYING
	_apply_door_transition(_pending_door_type)


func _start_new_run(keep_weapons: bool = false) -> void:
	_state = RunState.PLAYING
	_room_number = 1
	_ghost_level = 1
	_kills_total = 0
	_hitstop_timer = 0.0
	_shake_strength = 0.0
	_spike_cooldown = 0.0
	_is_endless_run = false
	_victory_reached = false
	_is_inherit_run = keep_weapons and not _saved_loadout.is_empty()
	_fx.clear_all()
	_projectiles.clear_all()

	var doors := _roll_door_choices(1)
	_room_view.generate_room(1, "normal", doors, false)
	var p_spawn := _get_player_spawn_pos()
	_player.reset_for_run(p_spawn)
	if _is_inherit_run:
		_player.apply_loadout(_saved_loadout)
	else:
		_saved_loadout.clear()
	_spawn_ghosts_for_room(p_spawn, _build_room_ghost_roster(1, "normal", false), false, 0.0, GameConfig.GHOST_SPAWN_DELAY_FIRST)
	_snap_camera(p_spawn + Vector2(0.0, -80.0))
	_hud.mode = HudOverlay.ScreenMode.PLAYING
	if _is_inherit_run:
		_hud.show_banner("继承再战！保留全部武器与道具等级出击！", GameConfig.COLOR_TANK, 2.5)
	else:
		_hud.show_banner("目标：突破 15 房！开局安全 %.1fs！" % GameConfig.GHOST_SPAWN_DELAY_FIRST, GameConfig.COLOR_PLAYER_ACCENT, 2.5)
	_sfx.play("unlock")
	_sync_hud_state()


func _get_player_spawn_pos() -> Vector2:
	return Vector2(GameConfig.ROOM_RECT.get_center().x, GameConfig.ROOM_RECT.end.y - 120.0)


func _get_safe_ghost_spawn_positions(player_pos: Vector2, count: int) -> Array[Vector2]:
	var r := GameConfig.ROOM_RECT
	var cx := r.get_center().x
	var cy := r.get_center().y
	var pool: Array[Vector2] = [
		Vector2(cx - 560.0, cy + 120.0),
		Vector2(cx + 560.0, cy + 120.0),
		Vector2(cx - 520.0, cy - 220.0),
		Vector2(cx + 520.0, cy - 220.0),
		Vector2(cx, cy - 260.0),
		Vector2(cx - 260.0, cy - 280.0),
	]
	pool.shuffle()
	var out: Array[Vector2] = []
	for cand in pool:
		if cand.distance_to(player_pos) >= GameConfig.GHOST_SPAWN_MIN_DIST:
			out.append(cand)
			if out.size() >= count:
				return out
	while out.size() < count:
		out.append(Vector2(cx + randf_range(-400.0, 400.0), cy - 260.0))
	return out


func _snap_camera(world_pos: Vector2) -> void:
	_camera.global_position = world_pos
	_camera.offset = Vector2.ZERO
	_camera.reset_smoothing()


func _update_camera(delta: float) -> void:
	var target := _player.global_position + _player.facing * GameConfig.CAMERA_LOOK_AHEAD
	_camera.global_position = _camera.global_position.lerp(target, minf(delta * GameConfig.CAMERA_LERP_SPEED, 1.0))

	if _shake_strength > 0.1:
		_camera.offset = Vector2(randf_range(-_shake_strength, _shake_strength), randf_range(-_shake_strength, _shake_strength))
		_shake_strength = lerpf(_shake_strength, 0.0, minf(delta * 14.0, 1.0))
	else:
		_camera.offset = Vector2.ZERO
		_shake_strength = 0.0


func _process(delta: float) -> void:
	var dt := minf(delta, 0.05)

	_hud.update_hud(dt)
	_fx.update_fx(dt)

	if _state != RunState.PLAYING:
		return

	_update_camera(dt)

	if _hitstop_timer > 0.0:
		_hitstop_timer = maxf(0.0, _hitstop_timer - dt)
		return

	_spike_cooldown = maxf(0.0, _spike_cooldown - dt)

	var auto_unlocked := _room_view.update_room(dt)
	if auto_unlocked:
		_sfx.play("unlock")
		_hud.show_banner("门已开启！冲向北墙撞门选房！", GameConfig.COLOR_LOCK_ACTIVE, 1.9)

	_player.update_player(dt, _room_view.obstacles, _room_view.room_rect)
	_projectiles.update_projectiles(dt, _room_view.room_rect, _room_view.obstacles, _ghosts)
	for g in _ghosts:
		if is_instance_valid(g) and not g.is_dead:
			var taunt := _projectiles.get_taunt_position_for(g.global_position)
			g.set_taunt_target(bool(taunt["found"]), taunt["pos"] as Vector2)
			g.update_ghost(dt, _player, _room_view.room_rect, _room_view.obstacles, _room_number)

	_check_ghost_vs_ghost_slam()
	_check_world_interactions()
	_sync_hud_state()


func _check_ghost_vs_ghost_slam() -> void:
	# 被平底锅拍飞的女鬼撞到另一只女鬼 → 双倍连环爆炸！
	for i in range(_ghosts.size()):
		var a := _ghosts[i]
		if not is_instance_valid(a) or a.is_dead or not a.is_slam_armed():
			continue
		for j in range(_ghosts.size()):
			if i == j:
				continue
			var b := _ghosts[j]
			if not is_instance_valid(b) or b.is_dead:
				continue
			if a.global_position.distance_to(b.global_position) <= a.get_radius() + b.get_radius():
				var hit_p := (a.global_position + b.global_position) * 0.5
				a.apply_knockback(Vector2.ZERO, false)
				b.apply_knockback((b.global_position - a.global_position).normalized() * 520.0, false)
				_sfx.play("wall_slam")
				_fx.spawn_ring(hit_p, 110.0, GameConfig.COLOR_PAN, 0.36)
				_fx.spawn_burst(hit_p, GameConfig.COLOR_TANK, 18, 280.0)
				_fx.spawn_text(hit_p + Vector2(0, -34), "连环爆!", GameConfig.COLOR_TANK)
				_shake_strength = maxf(_shake_strength, 14.0)
				_hitstop_timer = 0.06
				a.take_damage(GameConfig.PAN_SLAM_DAMAGE, "连环爆!")
				b.take_damage(GameConfig.PAN_SLAM_DAMAGE, "连环爆!")
				break


func _check_world_interactions() -> void:
	var p_pos := _player.global_position
	var airborne := _player.is_airborne()

	# 1. 泥沼减速（含盾鬼临时泥沼，起跳/喷气/战车无视）
	_player.set_in_mud(_room_view.is_point_in_any_mud(p_pos))

	# 2. 地面弹簧垫
	if _player.z_height < 22.0 and _player.z_velocity <= 90.0:
		for sp in _room_view.springs:
			if p_pos.distance_to(sp["pos"] as Vector2) <= float(sp["radius"]) + 10.0:
				sp["bounce"] = 1.0
				var dir := Input.get_vector("move_left", "move_right", "move_up", "move_down")
				_player.launch_spring(dir, GameConfig.SPRING_PAD_Z_VELOCITY, GameConfig.SPRING_PAD_HORIZ_BOOST)
				_fx.spawn_ring(sp["pos"] as Vector2, 66.0, GameConfig.COLOR_SPRING, 0.34)
				_shake_strength = maxf(_shake_strength, 4.5)
				break

	# 3. 尖刺伤害
	if not airborne and _spike_cooldown <= 0.0:
		for spk in _room_view.spikes:
			if p_pos.distance_to(spk["pos"] as Vector2) <= float(spk["radius"]) + 6.0:
				if _player.take_damage(1, spk["pos"] as Vector2):
					_spike_cooldown = 0.45
					_trigger_damage_juice(GameConfig.COLOR_SPIKE)
				break

	# 4. 门锁能量板
	for pad in _room_view.lock_pads:
		if not bool(pad["activated"]) and p_pos.distance_to(pad["pos"] as Vector2) <= float(pad["radius"]) + 12.0:
			pad["activated"] = true
			if _room_view.unlock_all_doors():
				_sfx.play("unlock")
				_fx.spawn_ring(pad["pos"] as Vector2, 110.0, GameConfig.COLOR_LOCK_ACTIVE, 0.46)
				_fx.spawn_text(pad["pos"] as Vector2 + Vector2(0, -24), "门已开启!", GameConfig.COLOR_LOCK_ACTIVE)
				_hud.show_banner("能量板已激活！冲向北墙撞门选房！", GameConfig.COLOR_LOCK_ACTIVE, 1.9)
				_shake_strength = maxf(_shake_strength, 5.0)

	# 5. 可捡道具球 & 反击武器球
	for pk in _room_view.pickups:
		if bool(pk["taken"]):
			continue
		if p_pos.distance_to(pk["pos"] as Vector2) <= GameConfig.PICKUP_RADIUS + GameConfig.PLAYER_RADIUS + 4.0:
			pk["taken"] = true
			var is_weapon: bool = str(pk.get("kind", "item")) == "weapon"
			if is_weapon:
				var wt: int = int(pk["weapon"])
				_player.grant_weapon(wt, true)
				var wlv := _player.get_weapon_level(wt)
				var wcol := GameConfig.get_weapon_color(wt)
				var evo := GameConfig.get_weapon_evo_label(wt, wlv)
				_fx.spawn_burst(pk["pos"] as Vector2, wcol, 16, 220.0)
				_fx.spawn_text(pk["pos"] as Vector2 + Vector2(0, -28), evo if not evo.is_empty() else "获得 %s!" % GameConfig.get_weapon_name(wt), GameConfig.COLOR_TANK if not evo.is_empty() else wcol)
				_hud.show_banner(("%s %s Lv%d!" % [evo, GameConfig.get_weapon_name(wt), wlv]) if not evo.is_empty() else ("左键反击已就绪：%s Lv%d!" % [GameConfig.get_weapon_name(wt), wlv]), GameConfig.COLOR_TANK if not evo.is_empty() else wcol, 2.2)
			else:
				var item_t: int = int(pk["item"])
				_player.grant_item(item_t, true)
				_fx.spawn_burst(pk["pos"] as Vector2, GameConfig.get_item_color(item_t), 12, 190.0)
				_fx.spawn_text(pk["pos"] as Vector2 + Vector2(0, -24), "+%s" % GameConfig.get_item_name(item_t), GameConfig.get_item_color(item_t))

	# 6. 北墙边跑边撞选房门
	if _room_view.doors_unlocked:
		for door in _room_view.doors:
			var trig := _room_view.get_door_trigger_rect(door)
			if trig.has_point(p_pos):
				_enter_door(int(door["type"]))
				break


func _enter_door(door_type: int) -> void:
	# 突破第 15 房：弹出通关胜利面板，玩家可选择继续无尽模式或重开！
	if _room_number >= GameConfig.VICTORY_ROOM_COUNT and not _victory_reached and not _is_endless_run:
		_victory_reached = true
		_pending_door_type = door_type
		_state = RunState.VICTORY
		if _is_inherit_run:
			_best_room_inherit = maxi(_best_room_inherit, _room_number)
		else:
			_best_room_pure = maxi(_best_room_pure, _room_number)
		_sfx.play("victory")
		_hud.trigger_flash(GameConfig.COLOR_TANK, 0.55)
		_hud.enter_victory()
		_sync_hud_state()
		return
	_apply_door_transition(door_type)


func _apply_door_transition(door_type: int) -> void:
	_room_number += 1
	if _is_inherit_run:
		_best_room_inherit = maxi(_best_room_inherit, _room_number)
	else:
		_best_room_pure = maxi(_best_room_pure, _room_number)
	var meta := GameConfig.get_door_meta(door_type)
	var archetype := "normal"
	var extra_danger := false
	var enraged := false
	var extra_ghost_speed := 0.0
	var banner := ""
	var banner_col: Color = meta["color"]

	match door_type:
		GameConfig.DoorType.SPRING:
			_player.grant_item(GameConfig.ItemType.SPRING_BOOTS, true)
			banner = "SHAPE UP! 弹簧鞋 Lv%d" % _player.get_item_level(GameConfig.ItemType.SPRING_BOOTS)
		GameConfig.DoorType.JETPACK:
			_player.grant_item(GameConfig.ItemType.JETPACK, true)
			banner = "SHAPE UP! 喷气背包 Lv%d" % _player.get_item_level(GameConfig.ItemType.JETPACK)
		GameConfig.DoorType.FREEZE:
			_player.grant_item(GameConfig.ItemType.FREEZE_BOMB, true)
			banner = "SHAPE UP! 冰霜烟雾 Lv%d" % _player.get_item_level(GameConfig.ItemType.FREEZE_BOMB)
		GameConfig.DoorType.BARRETT:
			banner = _grant_weapon_door(GameConfig.WeaponType.BARRETT)
		GameConfig.DoorType.PAN:
			banner = _grant_weapon_door(GameConfig.WeaponType.PAN)
		GameConfig.DoorType.TANK:
			banner = _grant_weapon_door(GameConfig.WeaponType.GOLDEN_TANK)
		GameConfig.DoorType.BEADS:
			banner = _grant_weapon_door(GameConfig.WeaponType.BEADS)
		GameConfig.DoorType.DECOY:
			banner = _grant_weapon_door(GameConfig.WeaponType.DECOY_BOMB)
		GameConfig.DoorType.TREASURE:
			archetype = "treasure"
			extra_danger = true
			enraged = true
			extra_ghost_speed = 24.0
			_player.speed_bonus += 20.0
			_player.gain_max_hp(1)
			banner = "高危宝箱房! 移速+20 上限+1 · 鬼群狂暴!"
		GameConfig.DoorType.REST:
			archetype = "rest"
			_player.heal(1)
			_player.reset_cooldowns()
			_ghost_level += 1
			banner = "修整房! 回复1HP · 但鬼群进化至 Lv%d!" % _ghost_level
		GameConfig.DoorType.MYSTERY:
			var roll := randf()
			if roll < 0.35:
				_player.grant_weapon(GameConfig.WeaponType.BARRETT, true)
				_player.grant_item(GameConfig.ItemType.JETPACK, true)
				banner = "未知惊喜! 巴雷特 + 喷气 双重空投!"
			elif roll < 0.65:
				_player.heal(2)
				_player.speed_bonus += 14.0
				banner = "未知祝福! 回复生命 & 移速+14!"
			else:
				extra_danger = true
				enraged = true
				extra_ghost_speed = 32.0
				_player.grant_weapon(GameConfig.WeaponType.GOLDEN_TANK, true)
				_ghost_level += 1
				banner = "未知灾厄! 鬼群进化+增援 · 获赠黄金战车!"

	if _room_number % 2 == 0:
		_ghost_level += 1
		banner += " (鬼进化Lv%d)" % _ghost_level
	if _room_number == GameConfig.VICTORY_ROOM_COUNT and not _is_endless_run:
		enraged = true
		banner = "终局 ROOM 15！四鬼齐袭，突破即通关！"
		banner_col = GameConfig.COLOR_TANK
	elif _room_number == GameConfig.VICTORY_ROOM_COUNT + 1 and _is_endless_run:
		banner = "无尽模式开启！极限生存！"
		banner_col = GameConfig.COLOR_GHOST_BLINKER

	_projectiles.clear_all()
	var next_doors := _roll_door_choices(_room_number)
	_room_view.generate_room(_room_number, archetype, next_doors, extra_danger)

	var p_spawn := _get_player_spawn_pos()
	_player.place_in_room(p_spawn)
	var roster := _build_room_ghost_roster(_room_number, archetype, extra_danger)
	_spawn_ghosts_for_room(p_spawn, roster, enraged, extra_ghost_speed, GameConfig.GHOST_SPAWN_DELAY_ROOM)
	_snap_camera(p_spawn + Vector2(0.0, -80.0))

	_sfx.play("door")
	_hud.trigger_flash(banner_col, 0.42)
	_hud.show_banner(banner, banner_col, 2.5)
	_fx.spawn_ring(_player.global_position, 96.0, banner_col, 0.38)
	_shake_strength = 8.0
	_hitstop_timer = 0.055


func _grant_weapon_door(weapon_type: int) -> String:
	_player.grant_weapon(weapon_type, true)
	var lv := _player.get_weapon_level(weapon_type)
	var evo := GameConfig.get_weapon_evo_label(weapon_type, lv)
	if not evo.is_empty():
		return "%s %s Lv%d!" % [evo, GameConfig.get_weapon_name(weapon_type), lv]
	return "武器升级! %s Lv%d [左键]" % [GameConfig.get_weapon_name(weapon_type), lv]


func _roll_door_choices(current_room: int) -> Array[int]:
	var weapon_pool: Array[int] = [
		GameConfig.DoorType.BARRETT,
		GameConfig.DoorType.PAN,
		GameConfig.DoorType.TANK,
		GameConfig.DoorType.BEADS,
		GameConfig.DoorType.DECOY,
	]
	weapon_pool.shuffle()

	var other_pool: Array[int] = [
		GameConfig.DoorType.SPRING,
		GameConfig.DoorType.JETPACK,
		GameConfig.DoorType.FREEZE,
		GameConfig.DoorType.MYSTERY,
		GameConfig.DoorType.TREASURE,
	]
	if current_room >= 2:
		other_pool.append(GameConfig.DoorType.REST)
	other_pool.shuffle()

	# 保底至少 1 扇反击武器门，并允许同时刷出第 2 扇武器门提升 Build 成长速度
	var out: Array[int] = [weapon_pool[0]]
	if randf() < 0.45:
		out.append(weapon_pool[1])
	var target_count := 3
	for d in other_pool:
		if out.size() >= target_count:
			break
		out.append(d)
	out.shuffle()
	return out


func _get_alive_ghost_count() -> int:
	var n := 0
	for g in _ghosts:
		if is_instance_valid(g) and not g.is_dead:
			n += 1
	return n


func _sync_hud_state() -> void:
	_hud.room_number = _room_number
	_hud.best_room_pure = _best_room_pure
	_hud.best_room_inherit = _best_room_inherit
	_hud.is_inherit_run = _is_inherit_run
	_hud.is_endless_run = _is_endless_run
	_hud.kills_total = _kills_total
	_hud.hp = _player.hp
	_hud.max_hp = _player.max_hp
	_hud.ghost_level = _ghost_level
	_hud.ghost_alive_count = _get_alive_ghost_count()
	_hud.item_type = _player.current_item
	_hud.item_level = _player.get_item_level(_player.current_item)
	_hud.item_cd_ratio = _player.get_item_cooldown_ratio()
	_hud.weapon_type = _player.current_weapon
	_hud.weapon_level = _player.get_weapon_level(_player.current_weapon)
	_hud.weapon_cd_ratio = _player.get_weapon_cooldown_ratio()
	_hud.tank_active = _player.is_tank_active()
	_hud.dash_cd_ratio = _player.get_dash_cooldown_ratio()
	_hud.weapon_slots = [
		{
			"label": "1狙",
			"level": _player.get_weapon_level(GameConfig.WeaponType.BARRETT),
			"active": _player.current_weapon == GameConfig.WeaponType.BARRETT,
			"cd_ratio": _player.get_weapon_cooldown_ratio(GameConfig.WeaponType.BARRETT),
			"color": GameConfig.COLOR_BARRETT,
		},
		{
			"label": "2锅",
			"level": _player.get_weapon_level(GameConfig.WeaponType.PAN),
			"active": _player.current_weapon == GameConfig.WeaponType.PAN,
			"cd_ratio": _player.get_weapon_cooldown_ratio(GameConfig.WeaponType.PAN),
			"color": GameConfig.COLOR_PAN,
		},
		{
			"label": "3车",
			"level": _player.get_weapon_level(GameConfig.WeaponType.GOLDEN_TANK),
			"active": _player.current_weapon == GameConfig.WeaponType.GOLDEN_TANK,
			"cd_ratio": _player.get_weapon_cooldown_ratio(GameConfig.WeaponType.GOLDEN_TANK),
			"color": GameConfig.COLOR_TANK,
		},
		{
			"label": "4珠",
			"level": _player.get_weapon_level(GameConfig.WeaponType.BEADS),
			"active": _player.current_weapon == GameConfig.WeaponType.BEADS,
			"cd_ratio": _player.get_weapon_cooldown_ratio(GameConfig.WeaponType.BEADS),
			"color": GameConfig.COLOR_BEADS,
		},
		{
			"label": "5偶",
			"level": _player.get_weapon_level(GameConfig.WeaponType.DECOY_BOMB),
			"active": _player.current_weapon == GameConfig.WeaponType.DECOY_BOMB,
			"cd_ratio": _player.get_weapon_cooldown_ratio(GameConfig.WeaponType.DECOY_BOMB),
			"color": GameConfig.COLOR_DECOY,
		},
	]
	_hud.item_slots = [
		{
			"label": "弹",
			"level": _player.get_item_level(GameConfig.ItemType.SPRING_BOOTS),
			"active": _player.current_item == GameConfig.ItemType.SPRING_BOOTS,
			"cd_ratio": _player.get_item_cooldown_ratio(GameConfig.ItemType.SPRING_BOOTS),
			"color": GameConfig.COLOR_SPRING,
		},
		{
			"label": "喷",
			"level": _player.get_item_level(GameConfig.ItemType.JETPACK),
			"active": _player.current_item == GameConfig.ItemType.JETPACK,
			"cd_ratio": _player.get_item_cooldown_ratio(GameConfig.ItemType.JETPACK),
			"color": GameConfig.COLOR_JETPACK,
		},
		{
			"label": "冰",
			"level": _player.get_item_level(GameConfig.ItemType.FREEZE_BOMB),
			"active": _player.current_item == GameConfig.ItemType.FREEZE_BOMB,
			"cd_ratio": _player.get_item_cooldown_ratio(GameConfig.ItemType.FREEZE_BOMB),
			"color": GameConfig.COLOR_FREEZE,
		},
	]
	_hud.shape_summary = _player.get_shape_summary()
	_hud.doors_unlocked = _room_view.doors_unlocked
	_hud.unlock_timer = _room_view.unlock_timer

	var nav_list: Array[Dictionary] = []
	var min_dist := 999999.0
	for g in _ghosts:
		if not is_instance_valid(g) or g.is_dead:
			continue
		nav_list.append({
			"pos": g.global_position,
			"spawning": g.is_spawning(),
			"flee": g.state == GhostEntity.GhostState.FLEE,
			"type": g.ghost_type,
		})
		if not g.is_spawning():
			min_dist = minf(min_dist, g.global_position.distance_to(_player.global_position))

	_hud.danger_ratio = 0.0 if min_dist > GameConfig.GHOST_DANGER_DIST else clampf(1.0 - min_dist / GameConfig.GHOST_DANGER_DIST, 0.0, 1.0)
	_hud.nav_camera_center = _camera.get_screen_center_position()
	_hud.nav_player_pos = _player.global_position
	_hud.nav_ghosts = nav_list
	_hud.nav_lock_pos = _room_view.get_lock_pad_position()
	_hud.nav_doors = _room_view.doors
	_hud.nav_springs = _room_view.springs
	_hud.nav_pickups = _room_view.pickups
	_hud.nav_obstacles = _room_view.obstacles


func _distance_point_to_segment(pt: Vector2, a: Vector2, b: Vector2) -> float:
	var ab := b - a
	var len_sq := ab.length_squared()
	if len_sq < 0.001:
		return pt.distance_to(a)
	var t := clampf((pt - a).dot(ab) / len_sq, 0.0, 1.0)
	return pt.distance_to(a + ab * t)


func _on_barrett_fired(origin: Vector2, dir: Vector2, damage: float, range_len: float, level: int) -> void:
	# Lv5 质变：三轨毁灭扇形齐射！
	var angles: Array[float] = [0.0]
	if level >= 5:
		angles = [-0.14, 0.0, 0.14]
	var total_hits := 0
	for ang in angles:
		var shot_dir := dir.normalized().rotated(ang)
		var end_pos := origin + shot_dir * range_len
		var width := 24.0 if ang == 0.0 else 14.0
		var beam_dmg := damage if ang == 0.0 else damage * 0.65
		_fx.spawn_beam(origin, end_pos, width, GameConfig.COLOR_TANK if level >= 5 else GameConfig.COLOR_BARRETT, 0.30)

		for g in _ghosts:
			if not is_instance_valid(g) or g.is_dead:
				continue
			var d := _distance_point_to_segment(g.global_position, origin, end_pos)
			if d <= g.get_radius() + GameConfig.BARRETT_BEAM_HALF_WIDTH:
				total_hits += 1
				var is_brute := g.ghost_type == GameConfig.GhostType.BRUTE
				var shot_dmg := beam_dmg * GameConfig.BARRETT_ARMOR_PIERCE_MULT if is_brute else beam_dmg
				var kill_label := ("破甲狙杀!" if is_brute else ("狙杀!" if total_hits == 1 else "一穿%d!" % total_hits))
				_fx.spawn_burst(g.global_position, GameConfig.COLOR_BARRETT, 12, 240.0)
				if is_brute:
					_fx.spawn_text(g.global_position + Vector2(0, -40), "破甲!", GameConfig.COLOR_TANK, 0.85)
				var g_pos := g.global_position
				g.apply_knockback(shot_dir * 440.0, false)
				var killed := g.take_damage(shot_dmg, kill_label, true)
				# Lv3 质变：爆裂穿甲弹（击杀触发殉爆）
				if killed and level >= 3:
					_trigger_aoe_blast(g_pos, GameConfig.BARRETT_LV3_BLAST_RADIUS, GameConfig.BARRETT_LV3_BLAST_DAMAGE, GameConfig.COLOR_BARRETT, "殉爆!")

	_fx.spawn_burst(origin + dir.normalized() * 26.0, GameConfig.COLOR_TANK, 14, 240.0)
	_hud.trigger_flash(GameConfig.COLOR_BARRETT, 0.24)
	_shake_strength = maxf(_shake_strength, 15.0)
	_hitstop_timer = 0.045
	if total_hits >= 2:
		_hud.show_banner("神枪手！巴雷特一穿 %d 鬼！" % total_hits, GameConfig.COLOR_TANK, 2.1)


func _on_pan_swung(origin: Vector2, dir: Vector2, radius: float, damage: float, crit_damage: float, knockback: float, level: int) -> void:
	_fx.spawn_arc_slash(origin, dir, radius, GameConfig.COLOR_PAN, 0.22)
	# Lv3 质变：月牙震荡锅（挥拍发射中程冲击波）
	if level >= 3:
		_projectiles.spawn_wave(origin + dir.normalized() * 24.0, dir, damage * 0.82)

	var hit_any := false
	for g in _ghosts:
		if not is_instance_valid(g) or g.is_dead:
			continue
		var to_g := g.global_position - origin
		var dist := to_g.length()
		if dist > radius + g.get_radius():
			continue
		var g_dir := to_g.normalized() if dist > 0.1 else dir
		if g_dir.dot(dir.normalized()) < GameConfig.PAN_ARC_COS:
			continue
		hit_any = true
		var is_crit := g.is_charge_vulnerable()
		var is_brute := g.ghost_type == GameConfig.GhostType.BRUTE
		var dmg := crit_damage if is_crit else damage
		if is_brute:
			dmg *= GameConfig.BRUTE_PAN_RESIST
		g.apply_knockback(g_dir * knockback, true)
		_fx.spawn_burst(g.global_position, GameConfig.COLOR_TANK if is_crit else GameConfig.COLOR_PAN, 14, 240.0)
		var label := "护盾减伤!" if is_brute else ("暴击反拍!" if is_crit else "拍飞!")
		_fx.spawn_text(g.global_position + Vector2(0, -34), label, GameConfig.COLOR_TANK if is_crit else GameConfig.COLOR_PAN)
		g.take_damage(dmg, "拍爆!", false)
	if hit_any:
		_shake_strength = maxf(_shake_strength, 10.0)
		_hitstop_timer = 0.04


func _on_beads_fired(origin: Vector2, dir: Vector2, damage: float, count: int, bounces: int, apply_slow: bool) -> void:
	var spread := 0.18
	for i in range(count):
		var offset := (float(i) - float(count - 1) * 0.5) * spread
		_projectiles.spawn_bead(origin + dir.normalized() * 18.0, dir.rotated(offset), damage, bounces, apply_slow)
	_shake_strength = maxf(_shake_strength, 3.5)


func _on_decoy_thrown(origin: Vector2, dir: Vector2, level: int) -> void:
	var offsets: Array[float] = [0.0]
	if level >= 5:
		offsets = [-0.26, 0.26] # Lv5 双生纸人！
	var blast_r := GameConfig.DECOY_BLAST_RADIUS + float(level - 1) * 20.0
	var blast_d := GameConfig.DECOY_BLAST_DAMAGE + float(level - 1) * 26.0
	var freeze_d := GameConfig.DECOY_LV3_FREEZE if level >= 3 else 0.0
	var r_room := GameConfig.ROOM_RECT
	for ang in offsets:
		var target := origin + dir.normalized().rotated(ang) * GameConfig.DECOY_THROW_DIST
		target.x = clampf(target.x, r_room.position.x + 56.0, r_room.end.x - 56.0)
		target.y = clampf(target.y, r_room.position.y + 56.0, r_room.end.y - 56.0)
		_projectiles.spawn_decoy(target, GameConfig.DECOY_FUSE_TIME, GameConfig.DECOY_TAUNT_RADIUS, blast_r, blast_d, freeze_d)


func _on_bead_hit_ghost(ghost: GhostEntity, pos: Vector2, damage: float, apply_slow: bool) -> void:
	if not is_instance_valid(ghost) or ghost.is_dead:
		return
	if apply_slow:
		ghost.apply_slow(1.4)
	_fx.spawn_burst(pos, GameConfig.COLOR_FREEZE if apply_slow else GameConfig.COLOR_BEADS, 6, 150.0)
	ghost.take_damage(damage, "佛珠超度!", false)


func _on_wave_hit_ghost(ghost: GhostEntity, pos: Vector2, dir: Vector2, damage: float) -> void:
	if not is_instance_valid(ghost) or ghost.is_dead:
		return
	ghost.apply_knockback(dir.normalized() * 480.0, true)
	_fx.spawn_burst(pos, GameConfig.COLOR_TANK, 8, 170.0)
	ghost.take_damage(damage, "震荡碎!", false)


func _on_decoy_exploded(pos: Vector2, radius: float, damage: float, freeze_duration: float) -> void:
	_sfx.play("boom")
	_trigger_aoe_blast(pos, radius, damage, GameConfig.COLOR_DECOY, "纸人爆!")
	if freeze_duration > 0.0:
		for g in _ghosts:
			if is_instance_valid(g) and not g.is_dead and g.global_position.distance_to(pos) <= radius + g.get_radius():
				g.apply_freeze(freeze_duration)
				_fx.spawn_text(g.global_position + Vector2(0, -48), "冰封!", GameConfig.COLOR_FREEZE, 0.9)


func _trigger_aoe_blast(pos: Vector2, radius: float, damage: float, color: Color, kill_reason: String) -> void:
	_fx.spawn_ring(pos, radius, color, 0.42)
	_fx.spawn_burst(pos, color, 18, 280.0)
	_shake_strength = maxf(_shake_strength, 11.0)
	for g in _ghosts:
		if not is_instance_valid(g) or g.is_dead:
			continue
		if g.global_position.distance_to(pos) <= radius + g.get_radius():
			var push := (g.global_position - pos).normalized()
			if push.length_squared() < 0.01:
				push = Vector2.UP
			g.apply_knockback(push * 520.0, false)
			g.take_damage(damage, kill_reason, true)


func _on_tank_activated(duration: float) -> void:
	_hud.trigger_flash(GameConfig.COLOR_TANK, 0.42)
	_hud.show_banner("SHAPE UP 反转！黄金战车无敌碾压 %.1fs！" % duration, GameConfig.COLOR_TANK, 2.4)
	_fx.spawn_ring(_player.global_position, 160.0, GameConfig.COLOR_TANK, 0.48)
	_shake_strength = maxf(_shake_strength, 12.0)


func _on_ghost_tank_struck(pos: Vector2) -> void:
	# 黄金战车 Lv3 质变：磁吸电弧波及周围近距离女鬼
	if _player.get_weapon_level(GameConfig.WeaponType.GOLDEN_TANK) < 3:
		return
	_fx.spawn_ring(pos, GameConfig.TANK_LV3_ZAP_RADIUS, GameConfig.COLOR_TANK, 0.28)
	for g in _ghosts:
		if not is_instance_valid(g) or g.is_dead:
			continue
		if g.global_position.distance_to(pos) > 4.0 and g.global_position.distance_to(pos) <= GameConfig.TANK_LV3_ZAP_RADIUS + g.get_radius():
			_fx.spawn_beam(pos, g.global_position, 6.0, GameConfig.COLOR_TANK, 0.18)
			g.take_damage(GameConfig.TANK_LV3_ZAP_DAMAGE, "电弧!", true)


func _on_tank_ended(world_pos: Vector2, level: int) -> void:
	# Lv5 质变：退变释放黄金震波推开周围鬼群
	if level >= 5:
		_sfx.play("boom")
		_trigger_aoe_blast(world_pos, GameConfig.TANK_LV5_END_BLAST, 86.0, GameConfig.COLOR_TANK, "金波!")


func _on_ghost_wall_slammed(_ghost: GhostEntity, pos: Vector2) -> void:
	_sfx.play("wall_slam")
	_fx.spawn_ring(pos, 92.0, GameConfig.COLOR_PAN, 0.34)
	_fx.spawn_burst(pos, GameConfig.COLOR_TANK, 14, 250.0)
	_fx.spawn_text(pos + Vector2(0, -30), "撞墙爆!", GameConfig.COLOR_TANK)
	_shake_strength = maxf(_shake_strength, 10.5)
	# 平底锅 Lv5 质变：撞墙引发全垒打连锁核爆波！
	if _player.get_weapon_level(GameConfig.WeaponType.PAN) >= 5:
		_trigger_aoe_blast(pos, GameConfig.PAN_LV5_SLAM_AOE, 56.0, GameConfig.COLOR_TANK, "全垒爆!")


func _on_ghost_blink_performed(pos: Vector2) -> void:
	_sfx.play("blink")
	_fx.spawn_ring(pos, 58.0, GameConfig.COLOR_GHOST_BLINKER, 0.30)
	_fx.spawn_burst(pos, GameConfig.COLOR_GHOST_BLINKER, 10, 170.0)


func _on_ghost_blink_land_wave(pos: Vector2, radius: float) -> void:
	# 闪现鬼强化：落地短程冲击波逼走原地站桩玩家
	_fx.spawn_ring(pos, radius, GameConfig.COLOR_GHOST_BLINKER, 0.36)
	if not _player.is_airborne() and _player.global_position.distance_to(pos) <= radius + GameConfig.PLAYER_RADIUS * 0.5:
		if _player.take_damage(1, pos):
			_trigger_damage_juice(GameConfig.COLOR_GHOST_BLINKER)
			_fx.spawn_text(_player.global_position + Vector2(0, -36), "瞬移震!", GameConfig.COLOR_GHOST_BLINKER)


func _on_ghost_mud_dropped(mud_rect: Rect2, life: float) -> void:
	_room_view.add_temp_mud(mud_rect, life)


func _on_ghost_split_requested(pos: Vector2, _level: int) -> void:
	if _get_alive_ghost_count() >= GameConfig.GHOST_MAX_COUNT:
		return
	_sfx.play("split")
	_fx.spawn_text(pos + Vector2(0, -24), "分裂!", GameConfig.COLOR_GHOST_SPLITTER, 0.9)
	for side in [-1.0, 1.0]:
		var child_pos := pos + Vector2(side * 34.0, randf_range(-16.0, 16.0))
		var mini_g := _create_ghost_instance(child_pos, GameConfig.GhostType.SPLITTER, false, 18.0, 0.15, true)
		mini_g.apply_knockback(Vector2(side * 220.0, randf_range(-80.0, 80.0)), false)


func _on_ghost_died(_ghost: GhostEntity, pos: Vector2, reason: String) -> void:
	_kills_total += 1
	_sfx.play("ghost_kill")
	_fx.spawn_ring(pos, 118.0, GameConfig.COLOR_GHOST, 0.42)
	_fx.spawn_burst(pos, GameConfig.COLOR_GHOST_CORE, 20, 300.0)
	_fx.spawn_text(pos + Vector2(0, -36), reason, GameConfig.COLOR_TANK, 1.35)
	_player.reduce_weapon_cooldown(0.45)

	if _get_alive_ghost_count() == 0:
		if _room_view.unlock_all_doors():
			_sfx.play("unlock")
			_hud.show_banner("全灭清场！北墙选房门已提前开启！", GameConfig.COLOR_LOCK_ACTIVE, 2.3)
		else:
			_hud.show_banner("女鬼全灭！快冲北墙选房！", GameConfig.COLOR_LOCK_ACTIVE, 2.0)


func _trigger_damage_juice(color: Color) -> void:
	_hud.trigger_flash(color, 0.45)
	_shake_strength = 12.0
	_hitstop_timer = 0.065
	_fx.spawn_burst(_player.global_position, color, 14, 240.0)


func _on_player_hp_changed(hp: int, max_hp: int) -> void:
	_hud.hp = hp
	_hud.max_hp = max_hp


func _on_player_item_changed(item_type: int, level: int) -> void:
	_hud.item_type = item_type
	_hud.item_level = level


func _on_player_weapon_changed(weapon_type: int, level: int) -> void:
	_hud.weapon_type = weapon_type
	_hud.weapon_level = level


func _on_freeze_wave_requested(world_pos: Vector2, radius: float, duration: float) -> void:
	_fx.spawn_ring(world_pos, radius, GameConfig.COLOR_FREEZE, 0.45)
	_fx.spawn_burst(world_pos, GameConfig.COLOR_FREEZE, 16, 220.0)
	_shake_strength = maxf(_shake_strength, 5.5)
	var froze_count := 0
	for g in _ghosts:
		if is_instance_valid(g) and not g.is_dead and g.global_position.distance_to(world_pos) <= radius + g.get_radius():
			g.apply_freeze(duration)
			froze_count += 1
			_fx.spawn_text(g.global_position + Vector2(0, -48), "冻结!", GameConfig.COLOR_FREEZE)
	if froze_count >= 2:
		_hud.show_banner("冰封 %d 只女鬼！掏枪串糖葫芦！" % froze_count, GameConfig.COLOR_FREEZE, 1.8)


func _on_player_land_impact(world_pos: Vector2, strength: float) -> void:
	_fx.spawn_ring(world_pos + Vector2(0, 6), 34.0 + strength * 24.0, Color("#b9c4e6"), 0.25)
	_shake_strength = maxf(_shake_strength, strength * 4.5)


func _on_dash_burst(world_pos: Vector2, color: Color) -> void:
	_fx.spawn_burst(world_pos, color, 10, 170.0)


func _on_sound_requested(sound_id: String) -> void:
	_sfx.play(sound_id)


func _on_ghost_telegraph() -> void:
	_sfx.play("telegraph", 0.05, -7.0)


func _on_ghost_caught_player(from_pos: Vector2) -> void:
	if _player.take_damage(1, from_pos):
		_trigger_damage_juice(GameConfig.COLOR_GHOST)
		_fx.spawn_text(_player.global_position + Vector2(0, -34), "-1 HP", GameConfig.COLOR_GHOST)


func _on_player_died() -> void:
	_state = RunState.GAMEOVER
	if _is_inherit_run:
		_best_room_inherit = maxi(_best_room_inherit, _room_number)
	else:
		_best_room_pure = maxi(_best_room_pure, _room_number)
	_saved_loadout = _player.export_loadout()
	_hud.can_keep_loadout = _player.has_extra_loadout()
	_hud.keep_summary = _player.get_shape_summary()
	for g in _ghosts:
		if is_instance_valid(g):
			g.set_active(false)
	_hud.enter_gameover()
	_sfx.play("gameover")
	_trigger_damage_juice(GameConfig.COLOR_GHOST)
	_sync_hud_state()
