class_name RoomView
extends Node2D

## 全非平面双区立体地图运行时与机关物理层（5 主题统一走 MapSchema + WorldPhysics + RoomRenderer）。
## 支持：鬼影宅邸传送滑带与节奏地刺 / 巨型马桶旋涡 PIT 与手动冲水键 / 机械键盘断谷与 SPACE 巨键 /
## 蒸汽大澡堂干木栈道、泡沫打滑池、蒸汽喷泉与 3 只橡皮鸭 / 齿轮钟表塔指针与整点震荡波。

signal map_sfx_requested(sound_id: String)
signal map_event_banner(text: String, color: Color)
signal clock_chime_pulse(center: Vector2)
signal gate_opened(gate_id: String, pos: Vector2)

var room_rect: Rect2 = GameConfig.ROOM_RECT
var room_number: int = 1
var room_archetype: String = "normal"
var theme_id: int = MapCatalog.ThemeId.KEYBOARD
var physics: WorldPhysics = WorldPhysics.new()
var current_layout: Dictionary = {}
var open_gates: Dictionary = {}
var gate_timers: Dictionary = {}
var zone_b_entered: bool = false
var _special_pad_cds: Dictionary = {}
var _run_plan: RunPlan = RunPlan.new()
var doors_unlocked: bool = false
var _anim_time: float = 0.0
var _door_open_anim: float = 0.0
var _font: Font

# 动态机关状态
var flush_cycle_timer: float = 0.0
var flush_state: int = 0 # 0=平静 1=警报 2=大冲水
var _flush_btn_cd: float = 0.0
var clock_hour_angle: float = -PI * 0.5
var clock_min_angle: float = -PI * 0.18
var _last_chime_turn: int = 0
var _chime_ring_timer: float = 0.0
var duck_squash: float = 0.0
var _duck_cd: float = 0.0
var _mini_duck_phase: float = 0.0
var steam_timer: float = 0.0
var steam_state: int = 0 # 0=停 1=预警 2=喷射
var _maze_spike_timer: float = 0.0

var obstacles: Array[Rect2] = []
var springs: Array[Dictionary] = []
var spikes: Array[Dictionary] = []
var muds: Array[Rect2] = []
var temp_muds: Array[Dictionary] = []
var pickups: Array[Dictionary] = []
var lock_pads: Array[Dictionary] = []
var doors: Array[Dictionary] = []


func _ready() -> void:
	z_index = 0
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_font = ThemeDB.fallback_font


func generate_room(number: int, archetype: String, next_door_types: Array[int], include_extra_danger: bool) -> void:
	room_number = number
	room_archetype = archetype
	var safe := (archetype == "rest")
	doors_unlocked = safe
	_door_open_anim = 1.0 if safe else 0.0
	obstacles.clear()
	springs.clear()
	spikes.clear()
	muds.clear()
	temp_muds.clear()
	pickups.clear()
	lock_pads.clear()
	doors.clear()
	flush_cycle_timer = 0.0
	flush_state = 0
	_flush_btn_cd = 0.0
	duck_squash = 0.0
	_duck_cd = 0.0
	_mini_duck_phase = 0.0
	steam_timer = 0.0
	steam_state = 0
	_maze_spike_timer = 0.0
	_chime_ring_timer = 0.0
	clock_hour_angle = -PI * 0.5
	clock_min_angle = -PI * 0.18
	_last_chime_turn = 0
	open_gates.clear()
	gate_timers.clear()
	_special_pad_cds.clear()
	zone_b_entered = safe

	if number <= 1:
		_run_plan.reset()
	theme_id = _run_plan.get_theme_for_room(number)
	load_theme_layout(theme_id, archetype, next_door_types, include_extra_danger)


## 直接加载指定主题的非平面双区布局（供主流程与专测脚本复用）。
func load_theme_layout(p_theme_id: int, archetype: String, next_door_types: Array[int], _include_extra_danger: bool = false) -> void:
	var safe := (archetype == "rest")
	room_archetype = archetype
	doors_unlocked = safe
	_door_open_anim = 1.0 if safe else 0.0
	springs.clear()
	spikes.clear()
	pickups.clear()
	lock_pads.clear()
	doors.clear()
	temp_muds.clear()
	open_gates.clear()
	gate_timers.clear()
	_special_pad_cds.clear()
	zone_b_entered = safe

	current_layout = MapCatalog.build_layout_for_theme(p_theme_id)
	theme_id = int(current_layout.get("theme_id", p_theme_id))
	room_rect = current_layout.get("bounds_rect", GameConfig.ROOM_RECT)
	for gt in current_layout.get("gates", []):
		var gd: Dictionary = gt
		var gid := str(gd["id"])
		open_gates[gid] = safe
		gate_timers[gid] = float(gd.get("auto_open_time", 9.0))
	physics.bind_layout(current_layout, open_gates)

	var dslots: Array = current_layout.get("door_slots", [])
	var dcount := clampi(next_door_types.size(), GameConfig.MIN_DOORS_PER_ROOM, mini(GameConfig.MAX_DOORS_PER_ROOM, dslots.size()))
	for i in range(dcount):
		var ds: Dictionary = dslots[i]
		doors.append({
			"type": next_door_types[i] if i < next_door_types.size() else GameConfig.DoorType.MYSTERY,
			"pos": ds["pos"],
			"center_x": (ds["pos"] as Vector2).x,
			"z": float(ds.get("z", MapSchema.ELEV_HIGH)),
			"zone": int(ds.get("zone", MapSchema.ZoneId.ZONE_B)),
			"badge": str(ds.get("badge", "")),
		})

	for sp in current_layout.get("springs", []):
		springs.append((sp as Dictionary).duplicate())
	# 休息房保留完整立体结构，仅关闭尖刺与门锁
	if not safe:
		for spk in current_layout.get("spikes", []):
			spikes.append((spk as Dictionary).duplicate())
		lock_pads.append({
			"pos": current_layout["lock_pos"],
			"radius": MapCatalog.LOCK_RADIUS,
			"activated": false,
		})

	var lpos_list: Array = current_layout.get("loot_positions", [])
	var loot_n := lpos_list.size() if (archetype == "treasure" or room_number == 1) else mini(2, lpos_list.size())
	for i in range(loot_n):
		var lp: Vector2 = lpos_list[i]
		if not safe and i == 0 and (room_number == 1 or randf() < 0.72):
			pickups.append({"pos": lp, "kind": "weapon", "weapon": GameConfig.WeaponType.BARRETT, "taken": false, "phase": randf() * TAU})
		else:
			pickups.append({"pos": lp, "kind": "item", "item": _random_item_type(), "taken": false, "phase": randf() * TAU})
	queue_redraw()


func is_using_nonplanar() -> bool:
	return physics.is_configured()


func get_wall_meld_color(wall: Dictionary, hit_normal: Vector2 = Vector2.DOWN) -> Color:
	return RoomRenderer.get_wall_meld_color(wall, hit_normal, theme_id)


func get_map_name() -> String:
	return str(current_layout.get("name", "KB CHASM"))


func get_map_act_label() -> String:
	return str(current_layout.get("act", ""))


func get_map_tip() -> String:
	return str(current_layout.get("tip", ""))


func get_planned_theme_sequence() -> Array[int]:
	return _run_plan.get_planned_sequence()


func is_floor_slippery() -> bool:
	return false


func is_point_slippery(pos: Vector2) -> bool:
	if is_using_nonplanar():
		return bool(physics.sample(pos)["slippery"])
	return false


func open_gate(gate_id: String) -> bool:
	if bool(open_gates.get(gate_id, false)):
		return false
	open_gates[gate_id] = true
	physics.set_gate_open(gate_id, true)
	var gp := Vector2.ZERO
	for gt in current_layout.get("gates", []):
		if str(gt["id"]) == gate_id:
			gp = (gt["rect"] as Rect2).get_center()
			break
	gate_opened.emit(gate_id, gp)
	map_sfx_requested.emit("unlock")
	queue_redraw()
	return true


func unlock_zone_a_gate() -> bool:
	var opened_any := false
	for gt in current_layout.get("gates", []):
		if int(gt.get("from_zone", 0)) == MapSchema.ZoneId.ZONE_A:
			if open_gate(str(gt["id"])):
				opened_any = true
	return opened_any


func check_zone_and_gate_triggers(player_pos: Vector2) -> void:
	if not is_using_nonplanar():
		return
	for gt in current_layout.get("gates", []):
		var gd: Dictionary = gt
		var gid := str(gd["id"])
		if bool(open_gates.get(gid, false)):
			continue
		if player_pos.distance_to(gd["pad_pos"] as Vector2) <= float(gd.get("pad_radius", 42.0)) + 16.0:
			open_gate(gid)
			map_event_banner.emit("GATE OPEN! PUSH TO UPPER DECK!", Color("#4ef29b"))
	if not zone_b_entered and physics.get_zone_at(player_pos) == MapSchema.ZoneId.ZONE_B:
		zone_b_entered = true
		map_event_banner.emit("ZONE B! UNLOCK THE EXIT!", Color("#ffd859"))


func is_spike_active() -> bool:
	if not bool(current_layout.get("spike_rhythm", false)):
		return true
	# 鬼影宅邸节奏地刺：0~2.4s 安全收起，2.4~3.2s 红闪预警，3.2~4.4s 弹出伤人
	return _maze_spike_timer >= 3.2


func is_spike_warning() -> bool:
	return bool(current_layout.get("spike_rhythm", false)) and _maze_spike_timer >= 2.4 and _maze_spike_timer < 3.2


func get_player_spawn_pos() -> Vector2:
	return current_layout.get("player_spawn", room_rect.get_center())


func get_ghost_spawn_candidates() -> Array[Vector2]:
	var out: Array[Vector2] = []
	for pt in current_layout.get("ghost_spawns_a", []):
		out.append(pt as Vector2)
	for pt in current_layout.get("ghost_spawns_b", []):
		out.append(pt as Vector2)
	return out


func clamp_entity_pos(pt: Vector2, radius: float) -> Vector2:
	if is_using_nonplanar():
		return physics.clamp_to_bounds(pt, radius)
	return Vector2(
		clampf(pt.x, room_rect.position.x + radius, room_rect.end.x - radius),
		clampf(pt.y, room_rect.position.y + radius, room_rect.end.y - radius)
	)


func get_vortex_info() -> Dictionary:
	for ez in current_layout.get("env_zones", []):
		var d: Dictionary = ez
		if str(d.get("kind", "")) == "vortex":
			return d
	return {}


func _get_duck_world_pos(d: Dictionary) -> Vector2:
	var dp: Vector2 = d["pos"]
	if bool(d.get("orbit", false)):
		dp += Vector2(sin(_mini_duck_phase + dp.x * 0.01) * 48.0, cos(_mini_duck_phase * 1.2 + dp.y * 0.01) * 32.0)
	return dp


func sample_env_force(pos: Vector2, is_player: bool) -> Vector2:
	if room_archetype == "rest":
		return Vector2.ZERO
	var force := Vector2.ZERO
	for ez in current_layout.get("env_zones", []):
		var d: Dictionary = ez
		var kind := str(d.get("kind", ""))
		if kind == "conveyor":
			if (d["rect"] as Rect2).has_point(pos):
				force += d.get("force", Vector2.ZERO) as Vector2
		elif kind == "vortex":
			var vc: Vector2 = d["center"]
			var pull_r := float(d.get("pull_r", 760.0))
			var rel := pos - vc
			var dist := rel.length()
			if dist > 4.0 and dist < pull_r:
				var strength := 1.0 - dist / pull_r
				var pull_mult := 2.7 if flush_state == 2 else (1.05 if flush_state == 1 else 0.72)
				var inward := -rel.normalized() * (210.0 * strength * pull_mult)
				var swirl := Vector2(-rel.y, rel.x).normalized() * (135.0 * strength * (2.0 if flush_state == 2 else 0.85))
				force += inward + swirl
		elif kind == "steam_lane":
			if steam_state == 2 and (d["rect"] as Rect2).has_point(pos):
				force += (d.get("dir", Vector2.RIGHT) as Vector2) * (410.0 if is_player else 500.0)
		elif kind == "clock_core":
			var cc: Vector2 = d["center"]
			var core_r := float(d.get("radius", 220.0))
			var h_len := float(d.get("hour_len", 420.0))
			var m_len := float(d.get("min_len", 640.0))
			var rel := pos - cc
			if rel.length() > 18.0 and rel.length() < core_r:
				force += Vector2(-rel.y, rel.x).normalized() * 200.0
			force += _hand_push_vector(pos, cc, clock_hour_angle, h_len, MapCatalog.CLOCK_HOUR_SPEED, 1.0 if is_player else 1.15)
			force += _hand_push_vector(pos, cc, clock_min_angle, m_len, MapCatalog.CLOCK_MIN_SPEED, 1.0 if is_player else 1.15)
	return force


func _hand_push_vector(pos: Vector2, center: Vector2, angle: float, length: float, speed: float, mult: float) -> Vector2:
	var end_p := center + Vector2.from_angle(angle) * length
	var ab := end_p - center
	var t := clampf((pos - center).dot(ab) / maxf(ab.length_squared(), 1.0), 0.10, 1.0)
	var closest := center + ab * t
	if pos.distance_to(closest) <= MapCatalog.CLOCK_HAND_THICKNESS:
		var tangent := Vector2(-sin(angle), cos(angle)) * signf(speed)
		return tangent * (MapCatalog.CLOCK_PUSH_FORCE * mult)
	return Vector2.ZERO


func check_special_pad_launch(pos: Vector2, is_player: bool) -> Dictionary:
	# 1. 静态定向跳板（SPACEBAR / ALTAR LEAP / WIND UP / STEAM JET）
	for pad in current_layout.get("special_pads", []):
		var pd: Dictionary = pad
		var pid := str(pd.get("id", "pad"))
		if is_player and float(_special_pad_cds.get(pid, 0.0)) > 0.0:
			continue
		if (pd["rect"] as Rect2).has_point(pos):
			if is_player:
				_special_pad_cds[pid] = 0.55
			return {
				"triggered": true,
				"dir": pd.get("dir", Vector2.UP),
				"z_vel": float(pd.get("z_vel", 720.0)),
				"boost": float(pd.get("boost", 560.0)),
				"sfx": str(pd.get("sfx", "click")),
				"label": str(pd.get("label", "JUMP!")),
			}

	# 2. 动态主题机关触发（马桶手动冲水按钮 + 澡堂 3 只橡皮鸭弹飞）
	for ez in current_layout.get("env_zones", []):
		var d: Dictionary = ez
		var kind := str(d.get("kind", ""))
		if kind == "vortex" and is_player and _flush_btn_cd <= 0.0:
			var bp: Vector2 = d["btn_pos"]
			if pos.distance_to(bp) <= float(d.get("btn_r", 64.0)):
				_flush_btn_cd = MapCatalog.TOILET_BTN_COOLDOWN
				flush_cycle_timer = MapCatalog.TOILET_FLUSH_PERIOD - MapCatalog.TOILET_FLUSH_ACTIVE
				flush_state = 2
				map_sfx_requested.emit("flush")
				map_event_banner.emit("MANUAL MEGA FLUSH!!", Color("#80eeff"))
				return {"triggered": false, "manual_flush": true}
		elif kind == "duck":
			var dp := _get_duck_world_pos(d)
			var br := float(d.get("bounce_r", 84.0))
			if pos.distance_to(dp) <= br and (not is_player or _duck_cd <= 0.0):
				var is_big := float(d.get("scale", 1.0)) >= 0.9
				if is_player:
					_duck_cd = 0.65 if is_big else 0.55
				duck_squash = 1.0 if is_big else 0.85
				var out_d := (pos - dp).normalized()
				if out_d.length_squared() < 0.01:
					out_d = Vector2.DOWN
				return {
					"triggered": true,
					"dir": out_d,
					"z_vel": 420.0 if is_big else 360.0,
					"boost": MapCatalog.DUCK_BOUNCE_FORCE if is_big else 680.0,
					"sfx": "quack",
					"label": "QUACK!" if is_big else "PEEP!",
				}
	return {"triggered": false}


func get_lock_pad_position() -> Vector2:
	for pad in lock_pads:
		if not bool(pad["activated"]):
			return pad["pos"] as Vector2
	return Vector2(-1.0, -1.0)


func unlock_all_doors() -> bool:
	if doors_unlocked:
		return false
	doors_unlocked = true
	for pad in lock_pads:
		pad["activated"] = true
	queue_redraw()
	return true


func add_temp_mud(rect: Rect2, life: float) -> void:
	if temp_muds.size() >= MapCatalog.MAX_TEMP_MUD:
		temp_muds.remove_at(0)
	temp_muds.append({"rect": rect, "life": life, "max_life": maxf(life, 0.1)})


func is_point_in_any_mud(pt: Vector2) -> bool:
	for mud in muds:
		if mud.has_point(pt):
			return true
	for tm in temp_muds:
		if (tm["rect"] as Rect2).has_point(pt):
			return true
	return false


func update_room(delta: float) -> bool:
	_anim_time += delta
	_door_open_anim = lerpf(_door_open_anim, 1.0 if doors_unlocked else 0.0, minf(delta * 6.5, 1.0))
	_duck_cd = maxf(0.0, _duck_cd - delta)
	_flush_btn_cd = maxf(0.0, _flush_btn_cd - delta)
	_chime_ring_timer = maxf(0.0, _chime_ring_timer - delta)
	duck_squash = maxf(0.0, duck_squash - delta * 3.8)
	_mini_duck_phase += delta * 0.85

	for sp in springs:
		sp["bounce"] = maxf(0.0, float(sp["bounce"]) - delta * 4.5)
	for pk in pickups:
		pk["phase"] = float(pk["phase"]) + delta * 3.8
	for i in range(temp_muds.size() - 1, -1, -1):
		var tm: Dictionary = temp_muds[i]
		tm["life"] = float(tm["life"]) - delta
		if float(tm["life"]) <= 0.0:
			temp_muds.remove_at(i)
	for pid in _special_pad_cds.keys():
		_special_pad_cds[pid] = maxf(0.0, float(_special_pad_cds[pid]) - delta)

	# 内闸倒计时自动开启（仅 Zone A → Zone B 单向内闸，出口门绝不自动保底！）
	for gid in gate_timers.keys():
		if bool(open_gates.get(gid, false)):
			continue
		gate_timers[gid] = maxf(0.0, float(gate_timers[gid]) - delta)
		if float(gate_timers[gid]) <= 0.0:
			open_gate(str(gid))

	# 主题动态机关周期更新
	if room_archetype != "rest":
		if bool(current_layout.get("spike_rhythm", false)):
			_maze_spike_timer = fmod(_maze_spike_timer + delta, MapCatalog.MAZE_SPIKE_PERIOD)
		if theme_id == MapCatalog.ThemeId.TOILET:
			flush_cycle_timer = fmod(flush_cycle_timer + delta, MapCatalog.TOILET_FLUSH_PERIOD)
			var prev_s := flush_state
			if flush_cycle_timer > MapCatalog.TOILET_FLUSH_PERIOD - MapCatalog.TOILET_FLUSH_ACTIVE:
				flush_state = 2
			elif flush_cycle_timer > MapCatalog.TOILET_FLUSH_PERIOD - MapCatalog.TOILET_FLUSH_ACTIVE - MapCatalog.TOILET_FLUSH_WARN:
				flush_state = 1
			else:
				flush_state = 0
			if flush_state != prev_s:
				if flush_state == 1:
					map_event_banner.emit("VORTEX RISING!", Color("#55d6ff"))
				elif flush_state == 2:
					map_sfx_requested.emit("flush")
					map_event_banner.emit("MEGA FLUSH!!", Color("#80eeff"))
		elif theme_id == MapCatalog.ThemeId.BATHTUB:
			steam_timer = fmod(steam_timer + delta, MapCatalog.STEAM_PERIOD)
			if steam_timer > MapCatalog.STEAM_PERIOD - MapCatalog.STEAM_ACTIVE:
				steam_state = 2
			elif steam_timer > MapCatalog.STEAM_PERIOD - MapCatalog.STEAM_ACTIVE - MapCatalog.STEAM_WARN:
				steam_state = 1
			else:
				steam_state = 0
		if bool(current_layout.get("clock_chime", false)):
			clock_hour_angle += MapCatalog.CLOCK_HOUR_SPEED * delta
			clock_min_angle += MapCatalog.CLOCK_MIN_SPEED * delta
			var turn := int(floor((clock_min_angle + PI * 0.5) / TAU))
			if turn > _last_chime_turn:
				_last_chime_turn = turn
				_chime_ring_timer = 0.75
				var chime_center := room_rect.get_center()
				for ez in current_layout.get("env_zones", []):
					var d: Dictionary = ez
					if str(d.get("kind", "")) == "clock_core":
						chime_center = d["center"] as Vector2
						break
				map_sfx_requested.emit("chime")
				clock_chime_pulse.emit(chime_center)

	queue_redraw()
	return false


func get_door_trigger_rect(door: Dictionary) -> Rect2:
	var dp: Vector2 = door.get("pos", Vector2(float(door.get("center_x", room_rect.get_center().x)), room_rect.position.y))
	return Rect2(dp - MapCatalog.DOOR_TRIGGER_HALF, MapCatalog.DOOR_TRIGGER_HALF * 2.0)


func _random_item_type() -> int:
	var roll := randf()
	if roll < 0.34:
		return GameConfig.ItemType.SPRING_BOOTS
	elif roll < 0.68:
		return GameConfig.ItemType.JETPACK
	return GameConfig.ItemType.FREEZE_BOMB


func _draw() -> void:
	if not is_using_nonplanar():
		return
	var env_state := {
		"flush_state": flush_state,
		"flush_btn_cd": _flush_btn_cd,
		"steam_state": steam_state,
		"duck_squash": duck_squash,
		"duck_phase": _mini_duck_phase,
		"clock_hour_angle": clock_hour_angle,
		"clock_min_angle": clock_min_angle,
		"chime_ring_timer": _chime_ring_timer,
		"spike_active": is_spike_active(),
		"spike_warn": is_spike_warning(),
	}
	RoomRenderer.draw_layout(
		self,
		_font,
		current_layout,
		open_gates,
		gate_timers,
		_anim_time,
		doors,
		doors_unlocked,
		_door_open_anim,
		springs,
		spikes,
		lock_pads,
		pickups,
		env_state
	)
	for tm in temp_muds:
		var r_tm: Rect2 = tm["rect"]
		var a := clampf(float(tm["life"]) / float(tm["max_life"]), 0.0, 1.0)
		draw_rect(r_tm, Color(0.18, 0.56, 0.34, 0.58 * a))
		draw_rect(r_tm, Color(0.45, 0.96, 0.65, 0.65 * a), false, 2.5)
