class_name RoomView
extends Node2D

## 恶搞街机像素风 2.5D 分室地图渲染与机关物理层。
## 支持：鬼影宅邸 4 室闯关 + 节奏地刺 / 巨型马桶大漩涡与手动冲水键 / 机械键盘踩键 RGB 背光 /
## 蒸汽大澡堂干燥木栈道 + 3 只漂浮鸭 + 蒸汽喷泉 / 齿轮钟表塔整点震荡波 / 2.5D 立体铁闸传送门。

signal map_sfx_requested(sound_id: String)
signal map_event_banner(text: String, color: Color)
signal clock_chime_pulse(center: Vector2)
signal gate_opened(gate_id: String, pos: Vector2)

var room_rect: Rect2 = GameConfig.ROOM_RECT
var room_number: int = 1
var room_archetype: String = "normal"
var theme_id: int = MapCatalog.ThemeId.TOILET
var physics: WorldPhysics = WorldPhysics.new()
var current_layout: Dictionary = {}
var open_gates: Dictionary = {}
var gate_timers: Dictionary = {}
var zone_b_entered: bool = false
var _special_pad_cds: Dictionary = {}
var doors_unlocked: bool = false
var unlock_timer: float = 0.0
var _anim_time: float = 0.0
var _door_open_anim: float = 0.0 # 0=闭闸 1=完全打开
var _font: Font
var _theme_queue: Array[int] = []

# 动态机关状态
var flush_cycle_timer: float = 0.0
var flush_state: int = 0 # 0=平静 1=警报 2=大冲水
var _flush_btn_cd: float = 0.0
var clock_hour_angle: float = -PI * 0.5
var clock_min_angle: float = 0.0
var _last_chime_turn: int = 0
var _chime_ring_timer: float = 0.0
var duck_squash: float = 0.0
var _duck_cd: float = 0.0
var _mini_duck_phase: float = 0.0
var steam_timer: float = 0.0
var steam_state: int = 0 # 0=停 1=预警 2=喷射
var _maze_spike_timer: float = 0.0
var _pressed_keys: Dictionary = {} # key_id -> remaining_glow_time
var _kb_esc_cd: float = 0.0
var _kb_enter_cd: float = 0.0
var _kb_key_rects: Array[Dictionary] = []

var obstacles: Array[Rect2] = []
var springs: Array[Dictionary] = []
var spikes: Array[Dictionary] = []
var muds: Array[Rect2] = []
var temp_muds: Array[Dictionary] = []
var pickups: Array[Dictionary] = []
var lock_pads: Array[Dictionary] = []
var doors: Array[Dictionary] = []
var mimic_props: Array[Dictionary] = []


func _ready() -> void:
	z_index = 0
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_font = ThemeDB.fallback_font
	_build_keyboard_layout()


func _build_keyboard_layout() -> void:
	_kb_key_rects.clear()
	var r := MapCatalog.KB_RECT
	var rows := [
		["ESC", "F1", "F2", "F3", "F4", "F5", "F6", "F7", "F8", "F9", "F10", "F11", "F12", "DEL"],
		["~", "1", "2", "3", "4", "5", "6", "7", "8", "9", "0", "-", "=", "BKSP"],
		["TAB", "Q", "W", "E", "R", "T", "Y", "U", "I", "O", "P", "[", "]", "\\"],
		["CAPS", "A", "S", "D", "F", "G", "H", "J", "K", "L", ";", "'", "ENTER"],
		["SHIFT", "Z", "X", "C", "V", "B", "N", "M", ",", ".", "/", "SHIFT", "UP"],
	]
	var row_weights := [
		[1.1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1.3],
		[0.9, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1.7],
		[1.4, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1.2],
		[1.7, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 2.0],
		[2.1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1.7, 1.1],
	]
	var inner_left := r.position.x + 36.0
	var inner_w := r.size.x - 72.0
	var top_y := r.position.y + 72.0
	var row_h := 186.0
	var gap := 12.0
	for ri in range(rows.size()):
		var keys: Array = rows[ri]
		var weights: Array = row_weights[ri]
		var w_sum := 0.0
		for wt in weights:
			w_sum += float(wt)
		var avail_w := inner_w - gap * float(keys.size() - 1)
		var kx := inner_left
		var ky := top_y + float(ri) * (row_h + gap)
		for ki in range(keys.size()):
			var label: String = str(keys[ki])
			var kw := avail_w * (float(weights[ki]) / w_sum)
			_kb_key_rects.append({
				"id": "%d_%d" % [ri, ki],
				"label": label,
				"rect": Rect2(kx, ky, kw, row_h),
			})
			kx += kw + gap


func generate_room(number: int, archetype: String, next_door_types: Array[int], include_extra_danger: bool) -> void:
	room_number = number
	room_archetype = archetype
	doors_unlocked = (archetype == "rest")
	_door_open_anim = 1.0 if doors_unlocked else 0.0
	unlock_timer = GameConfig.ROOM_UNLOCK_FALLBACK_TIME
	obstacles.clear()
	springs.clear()
	spikes.clear()
	muds.clear()
	temp_muds.clear()
	pickups.clear()
	lock_pads.clear()
	doors.clear()
	_pressed_keys.clear()
	flush_cycle_timer = 0.0
	flush_state = 0
	_flush_btn_cd = 0.0
	duck_squash = 0.0
	_duck_cd = 0.0
	_mini_duck_phase = 0.0
	steam_timer = 0.0
	steam_state = 0
	_maze_spike_timer = 0.0
	_kb_esc_cd = 0.0
	_kb_enter_cd = 0.0
	_chime_ring_timer = 0.0
	clock_hour_angle = -PI * 0.5
	clock_min_angle = -PI * 0.18
	_last_chime_turn = 0
	current_layout = {}
	open_gates.clear()
	gate_timers.clear()
	_special_pad_cds.clear()
	zone_b_entered = false
	physics.bind_layout({}, {})

	var safe := (archetype == "rest")
	# 首房优先加载非平面垂直标杆样板「键盘断谷 (KB_CHASM)」供体验立体断崖、高墙/矮障与双区闸门！
	if number == 1:
		current_layout = MapCatalog.build_kb_chasm_layout()
		theme_id = int(current_layout["theme_id"])
		room_rect = current_layout.get("bounds_rect", GameConfig.ROOM_RECT)
		for gt in current_layout.get("gates", []):
			var gd: Dictionary = gt
			var gid := str(gd["id"])
			open_gates[gid] = safe
			gate_timers[gid] = float(gd.get("auto_open_time", 9.0))
		zone_b_entered = safe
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
				"badge": str(ds["badge"]),
			})
		for sp in current_layout.get("springs", []):
			springs.append((sp as Dictionary).duplicate())
		if not safe:
			for spk in current_layout.get("spikes", []):
				spikes.append((spk as Dictionary).duplicate())
			lock_pads.append({
				"pos": current_layout["lock_pos"],
				"radius": MapCatalog.LOCK_RADIUS,
				"activated": false,
			})
		var lpos_list: Array = current_layout.get("loot_positions", [])
		for i in range(lpos_list.size()):
			var lp: Vector2 = lpos_list[i]
			if i == 0:
				# 对岸高台固定放置武器球（直接诱惑玩家踩 SPACEBAR 飞越断谷！）
				pickups.append({"pos": lp, "kind": "weapon", "weapon": GameConfig.WeaponType.PAN, "taken": false, "phase": randf() * TAU})
			else:
				pickups.append({"pos": lp, "kind": "item", "item": _random_item_type(), "taken": false, "phase": randf() * TAU})
		queue_redraw()
		return

	room_rect = GameConfig.ROOM_RECT
	if _theme_queue.is_empty():
		_theme_queue = MapCatalog.get_all_themes()
		_theme_queue.shuffle()
	theme_id = _theme_queue.pop_front()
	var info := MapCatalog.get_theme_info(theme_id)
	var center := room_rect.get_center()

	# 1. 动态门位
	var slots: Array = info["door_slots"]
	var count := clampi(next_door_types.size(), GameConfig.MIN_DOORS_PER_ROOM, mini(GameConfig.MAX_DOORS_PER_ROOM, slots.size()))
	for i in range(count):
		var slot: Dictionary = slots[i]
		var dpos := center + (slot["offset"] as Vector2)
		doors.append({
			"type": next_door_types[i] if i < next_door_types.size() else GameConfig.DoorType.MYSTERY,
			"pos": dpos,
			"center_x": dpos.x,
			"badge": str(slot["badge"]),
		})

	# 2. 弹簧垫 / 皮搋子反弹垫
	for pt in info["springs"]:
		springs.append({"pos": center + (pt as Vector2), "radius": MapCatalog.PAD_RADIUS, "bounce": 0.0})

	# 3. 障碍物 / 尖刺 / 门锁能量板
	if not safe:
		for base_r in info["obstacles"]:
			var br: Rect2 = base_r
			obstacles.append(Rect2(center + br.position, br.size))
		for sp_pt in info["spikes"]:
			spikes.append({"pos": center + (sp_pt as Vector2), "radius": MapCatalog.SPIKE_RADIUS})
		if archetype == "treasure" or include_extra_danger:
			spikes.append({"pos": center + Vector2(-280.0, 20.0), "radius": MapCatalog.SPIKE_RADIUS})
			spikes.append({"pos": center + Vector2(280.0, 20.0), "radius": MapCatalog.SPIKE_RADIUS})
		lock_pads.append({
			"pos": center + (info["lock_offset"] as Vector2),
			"radius": MapCatalog.LOCK_RADIUS,
			"activated": false,
		})

	# 4. 可捡道具 / 武器
	var loot_list: Array = info["loot_offsets"]
	var loot_n := loot_list.size() if archetype == "treasure" else mini(2, loot_list.size())
	for i in range(loot_n):
		var lpos := center + (loot_list[i] as Vector2)
		if not safe and i == 0 and randf() < 0.72:
			pickups.append({"pos": lpos, "kind": "weapon", "weapon": _random_weapon_type(), "taken": false, "phase": randf() * TAU})
		else:
			pickups.append({"pos": lpos, "kind": "item", "item": _random_item_type(), "taken": false, "phase": randf() * TAU})

	queue_redraw()


func is_using_nonplanar() -> bool:
	return physics.is_configured()


func find_mimic_prop_near(pos: Vector2, z: float, radius: float = GameConfig.MIMIC_ATTACH_RADIUS) -> Dictionary:
	for mp in mimic_props:
		var pd: Dictionary = mp
		if absf(float(pd.get("z", 0.0)) - z) > 18.0:
			continue
		if pos.distance_to(pd["pos"] as Vector2) <= radius + maxf((pd.get("size", Vector2(40, 40)) as Vector2).x, (pd.get("size", Vector2(40, 40)) as Vector2).y) * 0.35:
			return pd
	return {}


func get_map_name() -> String:
	if is_using_nonplanar():
		return str(current_layout.get("name", "KB CHASM"))
	return str(MapCatalog.get_theme_info(theme_id)["name"])


func get_map_act_label() -> String:
	if is_using_nonplanar():
		return str(current_layout.get("act", ""))
	return str(MapCatalog.get_theme_info(theme_id).get("act", ""))


func get_map_tip() -> String:
	if is_using_nonplanar():
		return str(current_layout.get("tip", ""))
	return str(MapCatalog.get_theme_info(theme_id)["tip"])


func is_floor_slippery() -> bool:
	if is_using_nonplanar():
		return false
	return bool(MapCatalog.get_theme_info(theme_id)["slippery"])


func is_point_slippery(pos: Vector2) -> bool:
	if is_using_nonplanar():
		return bool(physics.sample(pos)["slippery"])
	if theme_id != MapCatalog.ThemeId.BATHTUB:
		return false
	# 蒸汽大澡堂：南侧木栈道与北侧桑拿高台干燥防滑，中庭浴池才打滑！
	if MapCatalog.TUB_DECK_RECT.has_point(pos) or MapCatalog.TUB_SAUNA_RECT.has_point(pos):
		return false
	return true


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
	if theme_id != MapCatalog.ThemeId.MAZE:
		return true
	# 鬼影宅邸节奏地刺：0~2.4s 安全收起，2.4~3.2s 红闪预警，3.2~4.4s 弹出伤人
	return _maze_spike_timer >= 3.2


func is_spike_warning() -> bool:
	return theme_id == MapCatalog.ThemeId.MAZE and _maze_spike_timer >= 2.4 and _maze_spike_timer < 3.2


func get_player_spawn_pos() -> Vector2:
	if is_using_nonplanar():
		return current_layout.get("player_spawn", room_rect.get_center())
	var info := MapCatalog.get_theme_info(theme_id)
	return room_rect.get_center() + (info["player_spawn"] as Vector2)


func get_ghost_spawn_candidates() -> Array[Vector2]:
	if is_using_nonplanar():
		var out_np: Array[Vector2] = []
		for pt in current_layout.get("ghost_spawns_a", []):
			out_np.append(pt as Vector2)
		for pt in current_layout.get("ghost_spawns_b", []):
			out_np.append(pt as Vector2)
		return out_np
	var info := MapCatalog.get_theme_info(theme_id)
	var center := room_rect.get_center()
	var out: Array[Vector2] = []
	for pt in info["ghost_spawns"]:
		out.append(center + (pt as Vector2))
	return out


func clamp_entity_pos(pt: Vector2, radius: float) -> Vector2:
	if is_using_nonplanar():
		return physics.clamp_to_bounds(pt, radius)
	var c := room_rect.get_center()
	match theme_id:
		MapCatalog.ThemeId.MAZE:
			var mr := MapCatalog.MAZE_RECT
			return Vector2(
				clampf(pt.x, mr.position.x + radius, mr.end.x - radius),
				clampf(pt.y, mr.position.y + radius, mr.end.y - radius)
			)
		MapCatalog.ThemeId.TOILET:
			return _clamp_ellipse(pt, c, MapCatalog.TOILET_RX - radius, MapCatalog.TOILET_RY - radius)
		MapCatalog.ThemeId.BATHTUB:
			var tr := MapCatalog.TUB_RECT
			return Vector2(
				clampf(pt.x, tr.position.x + radius, tr.end.x - radius),
				clampf(pt.y, tr.position.y + radius, tr.end.y - radius)
			)
		MapCatalog.ThemeId.CLOCK:
			var rel := pt - c
			var max_r := MapCatalog.CLOCK_R - radius
			if rel.length() > max_r:
				return c + rel.normalized() * max_r
			return pt
		_:
			var r := MapCatalog.KB_RECT
			return Vector2(
				clampf(pt.x, r.position.x + radius, r.end.x - radius),
				clampf(pt.y, r.position.y + radius, r.end.y - radius)
			)


func _clamp_ellipse(pt: Vector2, center: Vector2, rx: float, ry: float) -> Vector2:
	var rel := pt - center
	var nx := rel.x / maxf(rx, 1.0)
	var ny := rel.y / maxf(ry, 1.0)
	var mag := sqrt(nx * nx + ny * ny)
	if mag > 1.0:
		return center + Vector2(rel.x / mag, rel.y / mag)
	return pt


func _get_mini_duck_positions() -> Array[Vector2]:
	var c := room_rect.get_center()
	return [
		c + Vector2(-580.0 + sin(_mini_duck_phase) * 140.0, 20.0 + cos(_mini_duck_phase * 1.4) * 120.0),
		c + Vector2(580.0 + cos(_mini_duck_phase * 0.9) * 140.0, -40.0 + sin(_mini_duck_phase * 1.3) * 130.0),
	]


func _get_steam_lanes() -> Array[Dictionary]:
	var r := MapCatalog.TUB_RECT
	return [
		{"rect": Rect2(r.position.x, r.position.y + 490.0, r.size.x * 0.62, 118.0), "dir": Vector2.RIGHT},
		{"rect": Rect2(r.end.x - r.size.x * 0.62, r.position.y + 920.0, r.size.x * 0.62, 118.0), "dir": Vector2.LEFT},
	]


func sample_env_force(pos: Vector2, is_player: bool) -> Vector2:
	if is_using_nonplanar():
		return Vector2.ZERO
	var c := room_rect.get_center()
	var force := Vector2.ZERO
	match theme_id:
		MapCatalog.ThemeId.MAZE:
			# 东西翼双向滑步通道，加快绕后跑酷节奏！
			if MapCatalog.MAZE_BELT_LEFT.has_point(pos):
				force += Vector2(0.0, -240.0)
			elif MapCatalog.MAZE_BELT_RIGHT.has_point(pos):
				force += Vector2(0.0, -240.0)
		MapCatalog.ThemeId.TOILET:
			var rel := pos - c
			var dist := rel.length()
			if dist > 4.0 and dist < MapCatalog.TOILET_PULL_R:
				var strength := 1.0 - dist / MapCatalog.TOILET_PULL_R
				var pull_mult := 2.7 if flush_state == 2 else (1.05 if flush_state == 1 else 0.72)
				var inward := -rel.normalized() * (210.0 * strength * pull_mult)
				var swirl := Vector2(-rel.y, rel.x).normalized() * (135.0 * strength * (2.0 if flush_state == 2 else 0.85))
				force += inward + swirl
		MapCatalog.ThemeId.KEYBOARD:
			if MapCatalog.KB_BOOST_LEFT.has_point(pos):
				force += Vector2(-310.0, 0.0)
			elif MapCatalog.KB_BOOST_RIGHT.has_point(pos):
				force += Vector2(310.0, 0.0)
			# 记录踩下的键帽并点亮 RGB 背光！
			for k in _kb_key_rects:
				if (k["rect"] as Rect2).has_point(pos):
					_pressed_keys[str(k["id"])] = 0.42
					break
		MapCatalog.ThemeId.BATHTUB:
			if steam_state == 2:
				for lane in _get_steam_lanes():
					if (lane["rect"] as Rect2).has_point(pos):
						force += (lane["dir"] as Vector2) * (410.0 if is_player else 500.0)
		MapCatalog.ThemeId.CLOCK:
			# 内圈发条顺时针微旋加速感！
			var rel := pos - c
			if rel.length() > 18.0 and rel.length() < MapCatalog.CLOCK_CORE_R:
				force += Vector2(-rel.y, rel.x).normalized() * 210.0
			force += _hand_push_vector(pos, c, clock_hour_angle, MapCatalog.CLOCK_HOUR_LEN, MapCatalog.CLOCK_HOUR_SPEED, 1.0 if is_player else 1.15)
			force += _hand_push_vector(pos, c, clock_min_angle, MapCatalog.CLOCK_MIN_LEN, MapCatalog.CLOCK_MIN_SPEED, 1.0 if is_player else 1.15)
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
	if is_using_nonplanar():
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
					"label": str(pd.get("label", "SPACE!")),
				}
		return {"triggered": false}
	var c := room_rect.get_center()
	if theme_id == MapCatalog.ThemeId.KEYBOARD:
		if MapCatalog.KB_SPACE_RECT.has_point(pos):
			return {"triggered": true, "dir": Vector2.UP, "z_vel": 720.0, "boost": 580.0, "sfx": "click", "label": "SPACE!"}
		if is_player and _kb_esc_cd <= 0.0 and MapCatalog.KB_ESC_RECT.has_point(pos):
			_kb_esc_cd = 3.2
			return {"triggered": true, "dir": Vector2(0.85, 0.55).normalized(), "z_vel": 480.0, "boost": 740.0, "sfx": "click", "label": "ESC!"}
		if is_player and _kb_enter_cd <= 0.0 and MapCatalog.KB_ENTER_RECT.has_point(pos):
			_kb_enter_cd = 2.6
			return {"triggered": true, "dir": Vector2(-0.92, -0.35).normalized(), "z_vel": 360.0, "boost": 780.0, "sfx": "click", "label": "ENTER!"}
	elif theme_id == MapCatalog.ThemeId.TOILET:
		# 踩下水箱台手动冲水大按钮：立刻启动 MEGA FLUSH！
		if is_player and _flush_btn_cd <= 0.0 and pos.distance_to(c + MapCatalog.TOILET_BTN_OFFSET) <= MapCatalog.TOILET_BTN_RADIUS:
			_flush_btn_cd = MapCatalog.TOILET_BTN_COOLDOWN
			flush_cycle_timer = MapCatalog.TOILET_FLUSH_PERIOD - MapCatalog.TOILET_FLUSH_ACTIVE
			flush_state = 2
			map_sfx_requested.emit("flush")
			map_event_banner.emit("MANUAL MEGA FLUSH!!", Color("#80eeff"))
			return {"triggered": false, "manual_flush": true}
	elif theme_id == MapCatalog.ThemeId.BATHTUB:
		if pos.distance_to(c) <= MapCatalog.DUCK_BOUNCE_RADIUS and (not is_player or _duck_cd <= 0.0):
			if is_player:
				_duck_cd = 0.65
			duck_squash = 1.0
			var out_dir := (pos - c).normalized()
			if out_dir.length_squared() < 0.01:
				out_dir = Vector2.DOWN
			return {"triggered": true, "dir": out_dir, "z_vel": 420.0, "boost": MapCatalog.DUCK_BOUNCE_FORCE, "sfx": "quack", "label": "QUACK!"}
		for md in _get_mini_duck_positions():
			if pos.distance_to(md) <= MapCatalog.DUCK_MINI_BOUNCE and (not is_player or _duck_cd <= 0.0):
				if is_player:
					_duck_cd = 0.55
				duck_squash = 0.85
				var out_d := (pos - md).normalized()
				if out_d.length_squared() < 0.01:
					out_d = Vector2.UP
				return {"triggered": true, "dir": out_d, "z_vel": 360.0, "boost": 680.0, "sfx": "quack", "label": "PEEP!"}
	return {"triggered": false}


func is_in_toilet_kill_hole(pos: Vector2) -> bool:
	if theme_id != MapCatalog.ThemeId.TOILET:
		return false
	return pos.distance_to(room_rect.get_center()) <= MapCatalog.TOILET_KILL_R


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
	_kb_esc_cd = maxf(0.0, _kb_esc_cd - delta)
	_kb_enter_cd = maxf(0.0, _kb_enter_cd - delta)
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
	var expired_keys: Array[String] = []
	for kid in _pressed_keys.keys():
		var left := float(_pressed_keys[kid]) - delta
		if left <= 0.0:
			expired_keys.append(str(kid))
		else:
			_pressed_keys[kid] = left
	for kid in expired_keys:
		_pressed_keys.erase(kid)
	for pid in _special_pad_cds.keys():
		_special_pad_cds[pid] = maxf(0.0, float(_special_pad_cds[pid]) - delta)

	if is_using_nonplanar():
		for gid in gate_timers.keys():
			if bool(open_gates.get(gid, false)):
				continue
			gate_timers[gid] = maxf(0.0, float(gate_timers[gid]) - delta)
			if float(gate_timers[gid]) <= 0.0:
				open_gate(str(gid))
		# 双区单向节奏：仅在玩家进入 Zone B 后才启动出口门倒计时！
		var np_unlocked := false
		if zone_b_entered and not doors_unlocked:
			unlock_timer = maxf(0.0, unlock_timer - delta)
			if unlock_timer <= 0.0:
				np_unlocked = unlock_all_doors()
		queue_redraw()
		return np_unlocked

	if theme_id == MapCatalog.ThemeId.MAZE:
		_maze_spike_timer = fmod(_maze_spike_timer + delta, MapCatalog.MAZE_SPIKE_PERIOD)
	elif theme_id == MapCatalog.ThemeId.TOILET:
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
	elif theme_id == MapCatalog.ThemeId.CLOCK:
		clock_hour_angle += MapCatalog.CLOCK_HOUR_SPEED * delta
		clock_min_angle += MapCatalog.CLOCK_MIN_SPEED * delta
		var turn := int(floor((clock_min_angle + PI * 0.5) / TAU))
		if turn > _last_chime_turn:
			_last_chime_turn = turn
			_chime_ring_timer = 0.75
			map_sfx_requested.emit("chime")
			clock_chime_pulse.emit(room_rect.get_center())

	var auto_unlocked := false
	if not doors_unlocked:
		unlock_timer = maxf(0.0, unlock_timer - delta)
		if unlock_timer <= 0.0:
			auto_unlocked = unlock_all_doors()

	queue_redraw()
	return auto_unlocked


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


func _random_weapon_type() -> int:
	return GameConfig.WeaponType.BARRETT if randf() < 0.52 else GameConfig.WeaponType.PAN


func _draw() -> void:
	if is_using_nonplanar():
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
			unlock_timer,
			springs,
			spikes,
			lock_pads,
			pickups
		)
		for tm in temp_muds:
			var r_tm: Rect2 = tm["rect"]
			var a := clampf(float(tm["life"]) / float(tm["max_life"]), 0.0, 1.0)
			draw_rect(r_tm, Color(0.18, 0.56, 0.34, 0.58 * a))
			draw_rect(r_tm, Color(0.45, 0.96, 0.65, 0.65 * a), false, 2.5)
		return

	var info := MapCatalog.get_theme_info(theme_id)
	var bg_area := room_rect.grow(GameConfig.WORLD_BG_MARGIN)
	draw_rect(bg_area, info["bg_b"])

	var tile := 96.0
	var cols := int(ceil(room_rect.size.x / tile)) + 4
	var rows := int(ceil(room_rect.size.y / tile)) + 4
	for r in range(-2, rows):
		for col in range(-2, cols):
			if (r + col) % 2 == 0:
				draw_rect(Rect2(room_rect.position.x + col * tile, room_rect.position.y + r * tile, tile, tile), info["bg_a"])

	match theme_id:
		MapCatalog.ThemeId.MAZE:
			_draw_maze_map()
		MapCatalog.ThemeId.TOILET:
			_draw_toilet_map()
		MapCatalog.ThemeId.KEYBOARD:
			_draw_keyboard_map()
		MapCatalog.ThemeId.CLOCK:
			_draw_clock_map()
		_:
			_draw_bathtub_map()

	for tm in temp_muds:
		var r_tm: Rect2 = tm["rect"]
		var a := clampf(float(tm["life"]) / float(tm["max_life"]), 0.0, 1.0)
		draw_rect(r_tm, Color(0.18, 0.56, 0.34, 0.58 * a))
		draw_rect(r_tm, Color(0.45, 0.96, 0.65, 0.65 * a), false, 2.5)

	_draw_themed_obstacles()
	_draw_traps_and_pickups()
	_draw_doors()


func _draw_ellipse_filled(center: Vector2, rx: float, ry: float, col: Color, outline: Color = Color.TRANSPARENT, width: float = 0.0) -> void:
	draw_set_transform(center, 0.0, Vector2(1.0, ry / maxf(rx, 1.0)))
	draw_circle(Vector2.ZERO, rx, col)
	if width > 0.0:
		draw_arc(Vector2.ZERO, rx, 0.0, TAU, 56, outline, width)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


# ------------------------------------------------------------------------------
# 1. 鬼影宅邸：4 室不同色调分区 + 双向加速带 + 节奏地刺 + 壁灯
# ------------------------------------------------------------------------------
func _draw_maze_map() -> void:
	var r := MapCatalog.MAZE_RECT
	var c := r.get_center()
	draw_rect(r.grow(36.0), MapCatalog.INK)
	draw_rect(r.grow(18.0), Color("#465380"))
	draw_rect(r, Color("#2f3859"))

	# 四室分区色带（起/承/转/合一目了然！）
	draw_rect(Rect2(r.position.x, c.y + 340.0, r.size.x, r.end.y - (c.y + 340.0)), Color("#3e3547")) # 南厅暖木 FOYER
	draw_rect(Rect2(r.position.x, r.position.y, r.size.x, 520.0), Color("#2c3e5e"))                  # 北廊门厅 GALLERY
	draw_rect(Rect2(r.position.x, c.y - 340.0, 840.0, 680.0), Color("#284244"))                      # 西翼暗翠书房
	draw_rect(Rect2(c.x + 480.0, c.y - 340.0, 840.0, 680.0), Color("#3c334a"))                       # 东翼紫灰兵器廊
	draw_rect(Rect2(c.x - 480.0, c.y - 340.0, 960.0, 680.0), Color("#4a2538"))                       # 中央绛红祭坛 SANCTUM

	# 十字石砖线条
	var tile := 120.0
	for col in range(1, int(ceil(r.size.x / tile))):
		var x := r.position.x + float(col) * tile
		draw_line(Vector2(x, r.position.y), Vector2(x, r.end.y), Color(1, 1, 1, 0.05), 2.0)
	for row in range(1, int(ceil(r.size.y / tile))):
		var y := r.position.y + float(row) * tile
		draw_line(Vector2(r.position.x, y), Vector2(r.end.x, y), Color(1, 1, 1, 0.05), 2.0)

	# 红地毯引路动线（起 -> 转 -> 合）
	draw_rect(Rect2(c.x - 90.0, r.position.y + 180.0, 180.0, r.size.y - 320.0), Color(0.85, 0.25, 0.35, 0.16))
	draw_rect(Rect2(c.x - 160.0, c.y - 120.0, 320.0, 240.0), Color("#ffbf4a", 0.22), false, 4.0)

	# 分室铭文
	_draw_centered_text(Vector2(c.x, c.y + 580.0), "I · FOYER", 22, Color("#ffd89a", 0.65))
	_draw_centered_text(Vector2(c.x - 855.0, c.y - 205.0), "II · LIBRARY", 20, Color("#88ffe0", 0.60))
	_draw_centered_text(Vector2(c.x + 855.0, c.y - 205.0), "II · ARMORY", 20, Color("#d4b3ff", 0.60))
	_draw_centered_text(Vector2(c.x, c.y - 195.0), "III · SANCTUM", 22, Color("#ff99b8", 0.65))
	_draw_centered_text(Vector2(c.x, c.y - 590.0), "IV · GALLERY", 22, Color("#8cd6ff", 0.60))

	# 东西翼向上高速滑步传送带！
	var belts: Array[Rect2] = [MapCatalog.MAZE_BELT_LEFT, MapCatalog.MAZE_BELT_RIGHT]
	for br in belts:
		draw_rect(br, MapCatalog.INK)
		draw_rect(br.grow(-6.0), Color("#1e4454"))
		var step: float = fmod(_anim_time * 90.0, 44.0)
		var y: float = br.end.y - 24.0 - step
		while y > br.position.y + 16.0:
			draw_colored_polygon(PackedVector2Array([
				Vector2(br.get_center().x, y - 16.0),
				Vector2(br.get_center().x - 36.0, y + 6.0),
				Vector2(br.get_center().x + 36.0, y + 6.0),
			]), Color("#4ef29b", 0.65))
			y -= 44.0

	# 四角暖黄壁灯光晕
	var corners: Array[Vector2] = [
		Vector2(r.position.x + 120, r.position.y + 120),
		Vector2(r.end.x - 120, r.position.y + 120),
		Vector2(r.position.x + 120, r.end.y - 120),
		Vector2(r.end.x - 120, r.end.y - 120),
	]
	for lp in corners:
		var glow_r := 118.0 + sin(_anim_time * 4.0 + lp.x) * 10.0
		draw_circle(lp, glow_r, Color(1.0, 0.78, 0.34, 0.14))
		draw_circle(lp, 16.0, MapCatalog.INK)
		draw_circle(lp, 10.0, Color("#ffd15c"))


# ------------------------------------------------------------------------------
# 2. 巨无霸抽水马桶：加大中央冲水区 + 水箱手动冲水踏板
# ------------------------------------------------------------------------------
func _draw_toilet_map() -> void:
	var c := room_rect.get_center()
	var tank := Rect2(c.x - 620.0, c.y - 860.0, 1240.0, 270.0)
	draw_rect(tank.grow(12.0), MapCatalog.INK)
	draw_rect(tank, Color("#f2f6ff"))
	draw_rect(Rect2(tank.position.x + 24, tank.position.y + 24, tank.size.x - 48, tank.size.y - 48), Color("#dbe6f5"))
	_draw_centered_text(c + Vector2(0, -610), "CISTERN", 18, Color("#567494", 0.65))

	# 外围大瓷座
	_draw_ellipse_filled(c + Vector2(0, 28), MapCatalog.TOILET_RX + 54, MapCatalog.TOILET_RY + 48, Color(0.05, 0.08, 0.14, 0.45))
	_draw_ellipse_filled(c, MapCatalog.TOILET_RX + 42, MapCatalog.TOILET_RY + 38, MapCatalog.INK)
	_draw_ellipse_filled(c, MapCatalog.TOILET_RX + 24, MapCatalog.TOILET_RY + 22, Color("#f8fbff"))
	_draw_ellipse_filled(c, MapCatalog.TOILET_RX - 36, MapCatalog.TOILET_RY - 32, Color("#d4e7f7"))
	_draw_ellipse_filled(c, MapCatalog.TOILET_RX - 96, MapCatalog.TOILET_RY - 84, Color("#eef6ff"))

	# 大幅加大的中央冲水漩涡水池！
	var water_col := Color("#1668b0") if flush_state == 2 else (Color("#2384cc") if flush_state == 1 else Color("#2ca2e0"))
	_draw_ellipse_filled(c, MapCatalog.TOILET_HOLE_R + 220, MapCatalog.TOILET_HOLE_R + 150, Color("#73d2ff", 0.34 if flush_state != 2 else 0.56))
	_draw_ellipse_filled(c, MapCatalog.TOILET_HOLE_R + 40, MapCatalog.TOILET_HOLE_R + 28, water_col, MapCatalog.INK, 6.0)
	_draw_ellipse_filled(c, MapCatalog.TOILET_KILL_R + 20, MapCatalog.TOILET_KILL_R * 0.92, Color("#0f3460"))
	_draw_ellipse_filled(c, MapCatalog.TOILET_KILL_R, MapCatalog.TOILET_KILL_R * 0.85, Color("#081930"))

	# 滚滚多层旋转水纹与泡沫
	var spin := _anim_time * (9.5 if flush_state == 2 else (4.5 if flush_state == 1 else 2.4))
	for ring in range(3):
		var rr := MapCatalog.TOILET_KILL_R + 36.0 + float(ring) * 86.0
		for i in range(6):
			var a := spin * (1.2 - float(ring) * 0.25) + TAU * float(i) / 6.0 + float(ring) * 0.4
			draw_arc(c, rr, a, a + 0.78, 12, Color("#dff9ff", 0.88 if flush_state == 2 else 0.45), 8.0 if flush_state == 2 else 4.0)

	if flush_state > 0:
		_draw_centered_text(c + Vector2(0, 10), "MEGA FLUSH!" if flush_state == 2 else "SURGE!", 32, Color("#fff7a8"))
	else:
		_draw_centered_text(c + Vector2(0, 8), "BIG DRAIN", 24, Color("#99dfff"))

	# 水箱台可踩手动冲水按钮！
	var btn_p := c + MapCatalog.TOILET_BTN_OFFSET
	var b_ready := _flush_btn_cd <= 0.0
	draw_circle(btn_p, MapCatalog.TOILET_BTN_RADIUS + 8.0, MapCatalog.INK)
	draw_circle(btn_p, MapCatalog.TOILET_BTN_RADIUS, Color("#49e6ff") if b_ready else Color("#5e6c80"))
	if not b_ready:
		var pct := 1.0 - _flush_btn_cd / MapCatalog.TOILET_BTN_COOLDOWN
		draw_arc(btn_p, MapCatalog.TOILET_BTN_RADIUS - 8.0, -PI * 0.5, -PI * 0.5 + TAU * pct, 24, Color("#ffd859"), 7.0)
	_draw_centered_text(btn_p + Vector2(0, 6), "FLUSH!" if b_ready else "%.1fs" % _flush_btn_cd, 19, MapCatalog.INK)


# ------------------------------------------------------------------------------
# 3. 巨无霸机械键盘：实时踩键下沉 + RGB 霓虹背光 + ESC/ENTER/SPACE 巧思
# ------------------------------------------------------------------------------
func _draw_keyboard_map() -> void:
	var r := MapCatalog.KB_RECT
	var cord_pts := PackedVector2Array([
		Vector2(r.get_center().x, r.position.y - 16.0),
		Vector2(r.get_center().x - 36.0, r.position.y - 72.0),
		Vector2(r.get_center().x + 44.0, r.position.y - 128.0),
		Vector2(r.get_center().x - 18.0, r.position.y - 196.0),
		Vector2(r.get_center().x, r.position.y - 260.0),
	])
	draw_polyline(cord_pts, MapCatalog.INK, 26.0, true)
	draw_polyline(cord_pts, Color("#495270"), 14.0, true)
	draw_rect(Rect2(r.get_center().x - 38.0, r.position.y - 34.0, 76.0, 26.0), MapCatalog.INK)

	draw_rect(r.grow(36.0), Color(0.05, 0.06, 0.12, 0.54))
	draw_rect(r.grow(24.0), MapCatalog.INK)
	draw_rect(r.grow(12.0), Color("#c2c7d4"))
	draw_rect(r, Color("#2b3042"))
	_draw_centered_text(Vector2(r.position.x + 170, r.position.y + 42), "SHAPE-UP 87 MECH", 18, Color("#8f9cb8"))

	var led_labels := ["NUM", "CAPS", "SCR"]
	for i in range(3):
		var lx := r.end.x - 290.0 + float(i) * 86.0
		var ly := r.position.y + 34.0
		var lit := (i == 0) or (i == 1 and int(_anim_time * 2.0) % 2 == 0)
		draw_circle(Vector2(lx, ly), 9.0, MapCatalog.INK)
		draw_circle(Vector2(lx, ly), 6.0, Color("#4dff88") if lit else Color("#233b2e"))
		_draw_centered_text(Vector2(lx + 36.0, ly + 5.0), led_labels[i], 13, Color("#9ba6bf"))

	# 绘制带实时踩键下沉 + RGB 背光的机械键帽
	for k in _kb_key_rects:
		var kid: String = str(k["id"])
		var label: String = str(k["label"])
		var kr: Rect2 = k["rect"]
		var glow := clampf(float(_pressed_keys.get(kid, 0.0)) / 0.42, 0.0, 1.0)
		var press_y := glow * 8.0
		var cap_col := Color("#dce1ec")
		var side_col := Color("#919cb2")
		var txt_col := MapCatalog.INK
		var rgb := Color("#4be3ff")
		if label == "ESC":
			cap_col = Color("#ff5b6e") if _kb_esc_cd <= 0.0 else Color("#9e4a58")
			side_col = Color("#a82c3e")
			txt_col = Color.WHITE
			rgb = Color("#ff4769")
		elif label == "ENTER":
			cap_col = Color("#ff9438") if _kb_enter_cd <= 0.0 else Color("#9e6b3f")
			side_col = Color("#b35a14")
			txt_col = Color.WHITE
			rgb = Color("#ffd859")
		elif label in ["W", "A", "S", "D"]:
			cap_col = Color("#5ce1ff")
			side_col = Color("#248ca8")
		elif label in ["TAB", "CAPS", "SHIFT", "BKSP", "DEL", "UP"] or label.begins_with("F"):
			cap_col = Color("#8f9ab2")
			side_col = Color("#59637a")
		if glow > 0.05:
			draw_rect(kr.grow(5.0), Color(rgb.r, rgb.g, rgb.b, 0.65 * glow))
		draw_rect(kr, MapCatalog.INK)
		draw_rect(kr.grow(-3.0), side_col)
		var face := Rect2(kr.position.x + 12, kr.position.y + 8 + press_y, kr.size.x - 24, kr.size.y - 34)
		draw_rect(face, cap_col.lightened(glow * 0.28))
		draw_rect(face, rgb if glow > 0.05 else Color(1, 1, 1, 0.35), false, 3.0 if glow > 0.05 else 2.0)
		var f_sz := 32 if label.length() <= 2 else 22
		_draw_centered_text(face.get_center() + Vector2(0, 10), label, f_sz, txt_col)

	var inner_left := r.position.x + 36.0
	var bot_y := MapCatalog.KB_SPACE_RECT.position.y
	var bot_h := MapCatalog.KB_SPACE_RECT.size.y
	for kinfo in [
		[Rect2(inner_left, bot_y, 184, bot_h), "CTRL"],
		[Rect2(inner_left + 200, bot_y, 180, bot_h), "WIN"],
		[Rect2(inner_left + 396, bot_y, 184, bot_h), "ALT"],
		[Rect2(MapCatalog.KB_SPACE_RECT.end.x + 28, bot_y, 184, bot_h), "ALT"],
		[Rect2(MapCatalog.KB_SPACE_RECT.end.x + 228, bot_y, 180, bot_h), "FN"],
		[Rect2(MapCatalog.KB_SPACE_RECT.end.x + 424, bot_y, 192, bot_h), "CTRL"],
	]:
		var kr: Rect2 = kinfo[0]
		draw_rect(kr, MapCatalog.INK)
		draw_rect(kr.grow(-3.0), Color("#59637a"))
		var face := Rect2(kr.position.x + 10, kr.position.y + 6, kr.size.x - 20, kr.size.y - 26)
		draw_rect(face, Color("#8f9ab2"))
		_draw_centered_text(face.get_center() + Vector2(0, 8), str(kinfo[1]), 22, MapCatalog.INK)

	for rect_info in [[MapCatalog.KB_BOOST_LEFT, "<< LEFT"], [MapCatalog.KB_BOOST_RIGHT, "RIGHT >>"]]:
		var br: Rect2 = rect_info[0]
		var pulse := 0.72 + absf(sin(_anim_time * 9.0)) * 0.28
		draw_rect(br, MapCatalog.INK)
		draw_rect(br.grow(-6.0), Color(0.98, 0.62, 0.22, 0.88 * pulse))
		_draw_centered_text(br.get_center() + Vector2(0, 10), str(rect_info[1]), 30, MapCatalog.INK)

	var sp := MapCatalog.KB_SPACE_RECT
	var lift := sin(_anim_time * 5.0) * 4.0
	draw_rect(sp.grow(8.0), MapCatalog.INK)
	draw_rect(Rect2(sp.position.x, sp.position.y + 12, sp.size.x, sp.size.y), Color("#b56718"))
	draw_rect(Rect2(sp.position.x, sp.position.y - lift, sp.size.x, sp.size.y), Color("#ffbf3f"))
	draw_rect(Rect2(sp.position.x + 18, sp.position.y + 10 - lift, sp.size.x - 36, sp.size.y - 34), Color("#ffd866"))
	draw_rect(Rect2(sp.position.x, sp.position.y - lift, sp.size.x, sp.size.y), MapCatalog.INK, false, 4.0)
	_draw_centered_text(sp.get_center() + Vector2(0, 8 - lift), "S P A C E B A R  [JUMP PAD]", 32, MapCatalog.INK)


# ------------------------------------------------------------------------------
# 4. 蒸汽大澡堂：干燥木栈道 + 泡沫中庭 + 蒸汽喷泉 + 3 只橡皮鸭编队
# ------------------------------------------------------------------------------
func _draw_bathtub_map() -> void:
	var r := MapCatalog.TUB_RECT
	var c := r.get_center()
	draw_rect(r.grow(44.0), Color(0.04, 0.09, 0.12, 0.42))
	draw_rect(r.grow(36.0), MapCatalog.INK)
	draw_rect(r.grow(18.0), Color("#f7fbff"))
	draw_rect(r, Color("#72d8ee"))
	draw_rect(r.grow(-82.0), Color("#8fe8f7"))

	# 池底防滑格
	var tile := 140.0
	for row in range(int(ceil(r.size.y / tile))):
		for col in range(int(ceil(r.size.x / tile))):
			if (row + col) % 2 == 0:
				var tx := r.position.x + float(col) * tile
				var ty := r.position.y + float(row) * tile
				draw_rect(Rect2(tx, ty, minf(tile, r.end.x - tx), minf(tile, r.end.y - ty)), Color(1.0, 1.0, 1.0, 0.10))

	# 南侧干燥木质栈道 [起 · DECK]（不打滑！）
	var dk := MapCatalog.TUB_DECK_RECT
	draw_rect(dk, Color("#9e6b43"))
	for i in range(6):
		var py := dk.position.y + float(i) * 62.0
		draw_line(Vector2(dk.position.x, py), Vector2(dk.end.x, py), Color("#6b4426"), 3.0)
	draw_rect(Rect2(dk.position.x, dk.position.y, dk.size.x, 12.0), MapCatalog.INK)
	_draw_centered_text(dk.get_center() + Vector2(0, 8), "DRY DECK · NO SLIP", 22, Color("#fff2cc", 0.72))

	# 北侧桑拿防滑高台 [合 · SAUNA]
	var sn := MapCatalog.TUB_SAUNA_RECT
	draw_rect(sn, Color("#b87b4b"))
	draw_rect(Rect2(sn.position.x, sn.end.y - 12.0, sn.size.x, 12.0), MapCatalog.INK)
	_draw_centered_text(Vector2(c.x, sn.position.y + 84.0), "SAUNA TERRACE", 20, Color("#fff2cc", 0.65))

	# 顶部大水龙头
	draw_rect(Rect2(c.x - 56, r.position.y - 68, 112, 82), MapCatalog.INK)
	draw_rect(Rect2(c.x - 44, r.position.y - 56, 88, 60), Color("#c6d6e6"))

	# 周期喷射的横向蒸汽喷泉带！
	if steam_state > 0:
		for lane in _get_steam_lanes():
			var lr: Rect2 = lane["rect"]
			if steam_state == 1:
				draw_rect(lr, Color(1.0, 0.94, 0.55, 0.16 + absf(sin(_anim_time * 16.0)) * 0.14))
				draw_rect(lr, Color(1.0, 0.85, 0.35, 0.72), false, 3.0)
				_draw_centered_text(lr.get_center() + Vector2(0, 8), "STEAM!", 24, Color("#fff0a8"))
			else:
				draw_rect(lr, Color(0.95, 0.99, 1.0, 0.42))
				var d: Vector2 = lane["dir"]
				for k in range(10):
					var off := fmod(_anim_time * 520.0 + float(k) * 160.0, lr.size.x - 40.0)
					var sx := (lr.position.x + off) if d.x > 0.0 else (lr.end.x - off)
					draw_circle(Vector2(sx, lr.get_center().y + sin(_anim_time * 8.0 + float(k)) * 22.0), 34.0, Color(1.0, 1.0, 1.0, 0.52))

	# 飘动肥皂泡
	for i in range(18):
		var a := float(i) * 2.3999 + _anim_time * 0.25
		var bp := c + Vector2(cos(a) * (360.0 + fmod(float(i) * 197.0, 700.0)), sin(a) * (120.0 + fmod(float(i) * 131.0, 260.0)))
		draw_circle(bp, 14.0 + float(i % 3) * 8.0, Color(1.0, 1.0, 1.0, 0.46))

	# 两只游动小橡皮鸭 + 中央巨型大黄鸭
	for md in _get_mini_duck_positions():
		_draw_rubber_duck(md, 0.52, 0.0)
	_draw_rubber_duck(c, 1.0, duck_squash)
	if duck_squash > 0.1:
		_draw_centered_text(c + Vector2(0, -138), "QUACK!", 34, Color("#fff7a8"))


func _draw_rubber_duck(pos: Vector2, sc: float, sq_amt: float) -> void:
	# 先在世界坐标系绘制椭圆阴影，避免 _draw_ellipse_filled 重置鸭子本体的 transform！
	_draw_ellipse_filled(pos + Vector2(0.0, 22.0 * sc), (MapCatalog.DUCK_RADIUS + 8.0) * sc, MapCatalog.DUCK_RADIUS * 0.62 * sc, Color(0.05, 0.22, 0.30, 0.36))
	var sq := 1.0 + sq_amt * 0.26
	draw_set_transform(pos, 0.0, Vector2(sq * sc, (2.0 - sq) * sc))
	draw_circle(Vector2(0, -10), MapCatalog.DUCK_RADIUS * 0.88, MapCatalog.INK)
	draw_circle(Vector2(0, -10), MapCatalog.DUCK_RADIUS * 0.80, Color("#ffdf38"))
	draw_circle(Vector2(28, -56), 54.0, MapCatalog.INK)
	draw_circle(Vector2(28, -56), 44.0, Color("#ffe85c"))
	draw_rect(Rect2(60, -60, 42, 24), MapCatalog.INK)
	draw_rect(Rect2(65, -55, 32, 14), Color("#ff6f28"))
	draw_circle(Vector2(38, -68), 8.0, MapCatalog.INK)
	draw_circle(Vector2(40, -70), 3.0, Color.WHITE)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


# ------------------------------------------------------------------------------
# 5. 齿轮钟表塔：同心三环 + 外凸钟楼门龛 + 整点铜钟震荡环
# ------------------------------------------------------------------------------
func _draw_clock_map() -> void:
	var c := room_rect.get_center()
	# 3 座外凸独立钟楼门龛（XII / IV / VIII）
	for slot in MapCatalog.get_theme_info(MapCatalog.ThemeId.CLOCK)["door_slots"]:
		var ap := c + (slot["offset"] as Vector2)
		draw_circle(ap, 128.0, MapCatalog.INK)
		draw_circle(ap, 114.0, Color("#b8892c"))
		draw_circle(ap, 96.0, Color("#403159"))

	# 外表壳
	draw_rect(Rect2(c.x - 58, c.y - MapCatalog.CLOCK_R - 92, 116, 78), MapCatalog.INK)
	draw_rect(Rect2(c.x - 46, c.y - MapCatalog.CLOCK_R - 80, 92, 54), Color("#e8b948"))
	draw_circle(c + Vector2(0, 18), MapCatalog.CLOCK_R + 42, Color(0.05, 0.04, 0.12, 0.45))
	draw_circle(c, MapCatalog.CLOCK_R + 36, MapCatalog.INK)
	draw_circle(c, MapCatalog.CLOCK_R + 24, Color("#d49e35"))
	draw_circle(c, MapCatalog.CLOCK_R, Color("#f2ebd9"))
	draw_arc(c, MapCatalog.CLOCK_R - 18, 0.0, TAU, 64, Color("#403425"), 4.0)

	# 中圈暗纹齿轮轨道 + 内圈发条核心旋转加速盘
	draw_arc(c, 520.0, 0.0, TAU, 56, Color("#998462", 0.35), 4.0)
	_draw_gear(c, MapCatalog.CLOCK_CORE_R, 16, _anim_time * 0.55, Color("#c99738"), Color("#87601c"))
	_draw_centered_text(c + Vector2(0, 66), "MAINSPRING", 18, Color("#fff2b3", 0.72))

	var labels := {0: "III", 3: "VI", 6: "IX", 9: "XII"}
	for i in range(12):
		var a := float(i) * TAU / 12.0
		var p1 := c + Vector2.from_angle(a) * (MapCatalog.CLOCK_R - 52)
		var p2 := c + Vector2.from_angle(a) * (MapCatalog.CLOCK_R - 22)
		draw_line(p1, p2, MapCatalog.INK, 8.0 if i % 3 == 0 else 4.0)
		if labels.has(i):
			_draw_centered_text(c + Vector2.from_angle(a) * (MapCatalog.CLOCK_R - 88) + Vector2(0, 9), str(labels[i]), 28, Color("#332619"))

	# 整点钟声扩散震荡环
	if _chime_ring_timer > 0.0:
		var prog := 1.0 - _chime_ring_timer / 0.75
		draw_arc(c, lerpf(100.0, MapCatalog.CLOCK_R, prog), 0.0, TAU, 56, Color(1.0, 0.85, 0.3, 1.0 - prog), 18.0 * (1.0 - prog) + 4.0)

	var h_end := c + Vector2.from_angle(clock_hour_angle) * MapCatalog.CLOCK_HOUR_LEN
	var m_end := c + Vector2.from_angle(clock_min_angle) * MapCatalog.CLOCK_MIN_LEN
	draw_line(c + Vector2(0, 8), h_end + Vector2(0, 8), Color(0, 0, 0, 0.25), 24.0)
	draw_line(c, h_end, MapCatalog.INK, 24.0)
	draw_line(c, h_end, Color("#d48a28"), 14.0)
	draw_line(c + Vector2(0, 6), m_end + Vector2(0, 6), Color(0, 0, 0, 0.25), 14.0)
	draw_line(c, m_end, MapCatalog.INK, 14.0)
	draw_line(c, m_end, Color("#d93848"), 7.0)
	draw_circle(c, 28.0, MapCatalog.INK)
	draw_circle(c, 18.0, Color("#ffd859"))


func _draw_gear(center: Vector2, rad: float, teeth: int, angle: float, fill: Color, hole: Color) -> void:
	for i in range(teeth):
		var a := angle + TAU * float(i) / float(teeth)
		var p := center + Vector2.from_angle(a) * (rad + 4.0)
		draw_set_transform(p, a, Vector2.ONE)
		draw_rect(Rect2(-12, -11, 26, 22), MapCatalog.INK)
		draw_rect(Rect2(-9, -8, 20, 16), fill)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	draw_circle(center, rad + 4.0, MapCatalog.INK)
	draw_circle(center, rad - 2.0, fill)
	draw_circle(center, rad * 0.42, MapCatalog.INK)
	draw_circle(center, rad * 0.34, hole)


func _draw_themed_obstacles() -> void:
	for idx in range(obstacles.size()):
		var obs: Rect2 = obstacles[idx]
		if theme_id == MapCatalog.ThemeId.CLOCK:
			var spin := _anim_time * (1.2 if idx % 2 == 0 else -1.2)
			_draw_gear(obs.get_center(), minf(obs.size.x, obs.size.y) * 0.48, 8, spin, Color("#e0ae42"), Color("#423018"))
			continue
		draw_rect(Rect2(obs.position.x + 8, obs.position.y + 12, obs.size.x, obs.size.y), Color(0, 0, 0, 0.32))
		var top_col := Color("#e05252")
		var side_col := Color("#992836")
		match theme_id:
			MapCatalog.ThemeId.MAZE:
				top_col = Color("#6376ad")
				side_col = Color("#343f66")
			MapCatalog.ThemeId.TOILET:
				top_col = Color("#f4f6fc")
				side_col = Color("#b8c2d6")
			MapCatalog.ThemeId.KEYBOARD:
				top_col = Color("#d8dde8")
				side_col = Color("#8f98b0")
			MapCatalog.ThemeId.BATHTUB:
				top_col = Color("#ffb6c9")
				side_col = Color("#cc7691")
		draw_rect(obs, side_col)
		var top_r := Rect2(obs.position.x, obs.position.y - GameConfig.OBSTACLE_HEIGHT, obs.size.x, obs.size.y)
		draw_rect(top_r, top_col)
		draw_rect(top_r, MapCatalog.INK, false, 3.0)
		if theme_id == MapCatalog.ThemeId.TOILET:
			# 卫生纸卷芯纹路！
			draw_rect(Rect2(top_r.position.x + 12, top_r.position.y + 16, top_r.size.x - 24, top_r.size.y - 32), Color("#e1e8f5"))
			draw_circle(Vector2(top_r.position.x + 16, top_r.get_center().y), 18.0, Color("#8a6845"))
		elif theme_id == MapCatalog.ThemeId.KEYBOARD:
			# 机械键盘凸起轴体柱（红/青/茶轴十字顶帽，浑然一体！）
			var stem_col := Color("#4be3ff") if idx % 2 == 0 else Color("#ff5b6e")
			var sc := top_r.get_center()
			draw_rect(Rect2(sc.x - 16, sc.y - 44, 32, 10), MapCatalog.INK)
			draw_rect(Rect2(sc.x - 12, sc.y - 42, 24, 6), stem_col)
			draw_rect(Rect2(sc.x - 6, sc.y - 52, 12, 26), MapCatalog.INK)
			draw_rect(Rect2(sc.x - 4, sc.y - 50, 8, 22), stem_col)
		elif theme_id == MapCatalog.ThemeId.MAZE:
			# 城墙顶面砖缝
			draw_line(Vector2(top_r.position.x + 4, top_r.position.y + 6), Vector2(top_r.end.x - 4, top_r.position.y + 6), Color("#8d9fd1"), 3.0)


func _draw_traps_and_pickups() -> void:
	var spk_active := is_spike_active()
	var spk_warn := is_spike_warning()
	for spk in spikes:
		var p: Vector2 = spk["pos"]
		var rad: float = float(spk["radius"])
		draw_circle(p, rad * 0.96, Color(0.08, 0.04, 0.08, 0.56))
		if spk_warn:
			draw_circle(p, rad * (0.85 + absf(sin(_anim_time * 22.0)) * 0.25), Color(1.0, 0.72, 0.2, 0.52))
		for i in range(4):
			var off := Vector2(cos(float(i) * PI * 0.5 + 0.78), sin(float(i) * PI * 0.5 + 0.78)) * (rad * 0.45)
			var h := -18.0 if spk_active else (-6.0 if spk_warn else -2.0)
			var sc := GameConfig.COLOR_SPIKE if spk_active else (Color("#ffbf40") if spk_warn else Color("#5e6480"))
			draw_colored_polygon(PackedVector2Array([p + off + Vector2(0, h), p + off + Vector2(7, 4), p + off + Vector2(-7, 4)]), sc)

	for sp in springs:
		var p: Vector2 = sp["pos"]
		var rad: float = float(sp["radius"])
		var lift := float(sp["bounce"]) * 14.0
		draw_circle(p + Vector2(0, 6), rad, Color(0.04, 0.03, 0.08, 0.42))
		if theme_id == MapCatalog.ThemeId.TOILET:
			# 红白皮搋子反弹垫！
			draw_circle(p - Vector2(0, lift), rad * 0.90, MapCatalog.INK)
			draw_circle(p - Vector2(0, lift + 4.0), rad * 0.78, Color("#e84a5f"))
			draw_circle(p - Vector2(0, lift + 6.0), rad * 0.25, Color("#d49e5d"))
		else:
			draw_circle(p - Vector2(0, lift), rad * 0.90, MapCatalog.INK)
			draw_circle(p - Vector2(0, lift + 4.0), rad * 0.78, GameConfig.COLOR_SPRING)
			_draw_centered_text(p - Vector2(0, lift - 3), "↑", 24, MapCatalog.INK)

	for pad in lock_pads:
		var p: Vector2 = pad["pos"]
		var active: bool = bool(pad["activated"])
		var rad: float = float(pad["radius"])
		var col := GameConfig.COLOR_LOCK_ACTIVE if active else GameConfig.COLOR_LOCK_IDLE
		var pulse := 1.0 + sin(_anim_time * 7.0) * 0.09
		draw_circle(p, rad * pulse * 1.18, Color(col.r, col.g, col.b, 0.25))
		draw_circle(p, rad * 0.85, MapCatalog.INK)
		draw_circle(p, rad * 0.72, col)
		_draw_centered_text(p + Vector2(0, 6), "OPEN" if active else "KEY", 14, MapCatalog.INK)

	for pk in pickups:
		if bool(pk["taken"]):
			continue
		var p: Vector2 = pk["pos"]
		var bob := sin(float(pk["phase"])) * 5.0
		var is_w: bool = str(pk.get("kind", "item")) == "weapon"
		var col := GameConfig.get_weapon_color(int(pk["weapon"])) if is_w else GameConfig.get_item_color(int(pk["item"]))
		var tag := str(MapCatalog.WEAPON_TAGS.get(int(pk["weapon"]), "?")) if is_w else GameConfig.get_item_name(int(pk["item"])).left(1)
		draw_circle(p + Vector2(0, 10), 16.0, Color(0.03, 0.02, 0.06, 0.40))
		draw_circle(p + Vector2(0, -12 + bob), 24.0, Color(col.r, col.g, col.b, 0.28))
		draw_rect(Rect2(p.x - 15, p.y - 27 + bob, 30, 30), MapCatalog.INK)
		draw_rect(Rect2(p.x - 12, p.y - 24 + bob, 24, 24), col)
		_draw_centered_text(p + Vector2(0, -5 + bob), tag, 17, MapCatalog.INK)


# ------------------------------------------------------------------------------
# 2.5D 立体铁闸传送门（告别地板便利贴方块！带开闸动画 + 传送漩涡 + 类型徽章）
# ------------------------------------------------------------------------------
func _draw_doors() -> void:
	for gate in doors:
		var pos: Vector2 = gate["pos"]
		var dtype: int = int(gate["type"])
		var meta := GameConfig.get_door_meta(dtype)
		var col: Color = meta["color"]
		var badge: String = str(gate.get("badge", ""))
		var w := 148.0
		var h := 102.0
		var frame := Rect2(pos.x - w * 0.5, pos.y - h * 0.62, w, h)

		# 门前地毯光晕垫
		var mat_r := Rect2(pos.x - 62.0, pos.y + h * 0.34, 124.0, 26.0)
		draw_rect(mat_r, Color(col.r, col.g, col.b, 0.32 if doors_unlocked else 0.10))
		if doors_unlocked:
			var arrow_y := mat_r.get_center().y - absf(sin(_anim_time * 6.0)) * 5.0
			draw_colored_polygon(PackedVector2Array([
				Vector2(pos.x, arrow_y - 8.0),
				Vector2(pos.x - 14.0, arrow_y + 6.0),
				Vector2(pos.x + 14.0, arrow_y + 6.0),
			]), col)

		# 立体门柱阴影 + 外框（按主题换金属/石材/青铜材质）
		var pillar_col := Color("#5f6b94")
		var trim_col := Color("#9fb0e0")
		if theme_id == MapCatalog.ThemeId.CLOCK:
			pillar_col = Color("#b8892c")
			trim_col = Color("#f0c969")
		elif theme_id == MapCatalog.ThemeId.TOILET:
			pillar_col = Color("#9fb4c7")
			trim_col = Color("#e3f0fa")
		elif theme_id == MapCatalog.ThemeId.BATHTUB:
			pillar_col = Color("#a86f44")
			trim_col = Color("#d9a273")
		draw_rect(Rect2(frame.position + Vector2(6, 10), frame.size), Color(0, 0, 0, 0.42))
		draw_rect(frame.grow(4.0), MapCatalog.INK)
		draw_rect(frame, pillar_col)
		# 左右立体门柱
		draw_rect(Rect2(frame.position.x, frame.position.y, 18.0, frame.size.y), trim_col.darkened(0.18))
		draw_rect(Rect2(frame.end.x - 18.0, frame.position.y, 18.0, frame.size.y), trim_col.darkened(0.32))
		# 顶部厚门楣
		draw_rect(Rect2(frame.position.x - 6.0, frame.position.y - 16.0, frame.size.x + 12.0, 26.0), MapCatalog.INK)
		draw_rect(Rect2(frame.position.x - 2.0, frame.position.y - 12.0, frame.size.x + 4.0, 18.0), col if doors_unlocked else Color("#4a5170"))
		_draw_centered_text(Vector2(pos.x, frame.position.y + 1.0), str(meta["label"]), 13, MapCatalog.INK if doors_unlocked else Color("#e6ecff"))

		# 深邃门洞内部：锁定铁闸 vs 解锁传送光涡！
		var hole := Rect2(frame.position.x + 18.0, frame.position.y + 14.0, frame.size.x - 36.0, frame.size.y - 16.0)
		draw_rect(hole, Color("#0a0c16"))
		if _door_open_anim > 0.08:
			# 传送光涡多层缩放矩形（复古街机硬边穿梭感！）
			var pulse := 0.72 + absf(sin(_anim_time * 5.0 + pos.x * 0.01)) * 0.28
			draw_rect(hole.grow(-4.0), Color(col.r * 0.35, col.g * 0.35, col.b * 0.35, _door_open_anim))
			draw_rect(hole.grow(-16.0), Color(col.r, col.g, col.b, 0.55 * _door_open_anim * pulse))
			draw_rect(hole.grow(-28.0), Color(1.0, 1.0, 1.0, 0.55 * _door_open_anim))

		# 铁闸门（随解锁向上滑起！）
		var bars_h := hole.size.y * (1.0 - _door_open_anim)
		if bars_h > 4.0:
			var grate := Rect2(hole.position.x, hole.position.y, hole.size.x, bars_h)
			draw_rect(grate, Color("#2a2f47"))
			for i in range(4):
				var bx := grate.position.x + 16.0 + float(i) * 26.0
				draw_rect(Rect2(bx, grate.position.y, 8.0, grate.size.y), Color("#596285"))
			draw_rect(Rect2(grate.position.x, grate.end.y - 8.0, grate.size.x, 8.0), Color("#737fa8"))
			_draw_centered_text(grate.get_center() + Vector2(0, 5.0), "OPEN!" if doors_unlocked else ("%.1fs" % unlock_timer), 14, Color("#4ef29b") if doors_unlocked else Color("#ffe380"))
		else:
			_draw_centered_text(hole.get_center() + Vector2(0, 5.0), str(meta["sub"]), 12, MapCatalog.INK)

		# 底部极简区域角牌（无大字轰炸）
		_draw_centered_text(Vector2(pos.x, frame.end.y + 14.0), badge, 10, Color("#dbe2ff", 0.72))


func _draw_centered_text(center: Vector2, text: String, size: int, color: Color) -> void:
	if _font == null:
		return
	var text_size := _font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size)
	draw_string(_font, center - Vector2(text_size.x * 0.5, 0.0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)
