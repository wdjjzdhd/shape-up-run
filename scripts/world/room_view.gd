class_name RoomView
extends Node2D

## 2.5D 斜俯视开放大厅渲染与机关数据容器。
## 负责绘制立体墙体、大地图地面网格、矮障掩体岛、弹簧垫、陷阱、能量锁板与北墙选房门。

var room_rect: Rect2 = GameConfig.ROOM_RECT
var room_number: int = 1
var room_archetype: String = "normal"
var doors_unlocked: bool = false
var unlock_timer: float = 0.0
var _anim_time: float = 0.0
var _font: Font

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
	_font = ThemeDB.fallback_font


func generate_room(number: int, archetype: String, next_door_types: Array[int], include_extra_danger: bool) -> void:
	room_number = number
	room_archetype = archetype
	doors_unlocked = (archetype == "rest")
	unlock_timer = GameConfig.ROOM_UNLOCK_FALLBACK_TIME
	obstacles.clear()
	springs.clear()
	spikes.clear()
	muds.clear()
	temp_muds.clear()
	pickups.clear()
	lock_pads.clear()
	doors.clear()

	_build_doors(next_door_types)

	var cx := room_rect.get_center().x
	var cy := room_rect.get_center().y
	var rx := room_rect.position.x
	var ry := room_rect.position.y
	var rw := room_rect.size.x
	var rh := room_rect.size.y

	if archetype == "rest":
		# 宽敞修整大厅：安全开阔，带弹簧连跳娱乐线与补给道具
		_add_spring(Vector2(cx - 320.0, cy + 160.0))
		_add_spring(Vector2(cx, cy + 100.0))
		_add_spring(Vector2(cx + 320.0, cy + 160.0))
		_add_pickup(Vector2(cx - 260.0, cy - 120.0), _random_item_type())
		_add_pickup(Vector2(cx + 260.0, cy - 120.0), _random_item_type())
		queue_redraw()
		return

	# 4 套开放大地图布局（掩体分散、通道宽阔、鼓励绕柱拉扯与弹簧/喷气长途飞跃）
	var pattern := (number + randi_range(0, 3)) % 4

	match pattern:
		0:
			# 开放竞技场：四角掩体岛 + 宽广十字高速跑道 + 5 个弹簧垫
			obstacles.append(Rect2(cx - 560, cy - 260, 220, 68))
			obstacles.append(Rect2(cx + 340, cy - 260, 220, 68))
			obstacles.append(Rect2(cx - 560, cy + 180, 220, 68))
			obstacles.append(Rect2(cx + 340, cy + 180, 220, 68))
			obstacles.append(Rect2(cx - 120, cy - 34, 240, 68))

			_add_spring(Vector2(cx, cy + 280))
			_add_spring(Vector2(cx - 450, cy + 10))
			_add_spring(Vector2(cx + 450, cy + 10))
			_add_spring(Vector2(cx - 300, cy - 340))
			_add_spring(Vector2(cx + 300, cy - 340))

			_add_spike(Vector2(cx - 240, cy + 140))
			_add_spike(Vector2(cx + 240, cy + 140))
			_add_spike(Vector2(cx - 240, cy - 150))
			_add_spike(Vector2(cx + 240, cy - 150))
			muds.append(Rect2(cx - 720, cy - 110, 170, 220))
			muds.append(Rect2(cx + 550, cy - 110, 170, 220))
		1:
			# 泥沼峡谷：三条横向开阔跳跃带 + 两侧高速绕行走廊
			muds.append(Rect2(rx + 280, cy - 80, rw - 560, 150))
			obstacles.append(Rect2(cx - 640, cy - 260, 260, 64))
			obstacles.append(Rect2(cx + 380, cy - 260, 260, 64))
			obstacles.append(Rect2(cx - 130, cy - 310, 260, 64))
			obstacles.append(Rect2(cx - 440, cy + 210, 200, 64))
			obstacles.append(Rect2(cx + 240, cy + 210, 200, 64))

			_add_spring(Vector2(cx, cy + 170))
			_add_spring(Vector2(cx - 520, cy + 140))
			_add_spring(Vector2(cx + 520, cy + 140))
			_add_spring(Vector2(rx + 150, cy))
			_add_spring(Vector2(room_rect.end.x - 150, cy))

			_add_spike(Vector2(cx - 180, cy - 140))
			_add_spike(Vector2(cx + 180, cy - 140))
			_add_spike(Vector2(cx - 600, cy + 310))
			_add_spike(Vector2(cx + 600, cy + 310))
		2:
			# 柱阵迷廊：双排斜错立柱，极适合绕柱溜鬼 + 喷气直穿
			for col in range(3):
				var ox := rx + 360.0 + float(col) * 520.0
				obstacles.append(Rect2(ox - 90.0, cy - 250.0, 180.0, 66.0))
				obstacles.append(Rect2(ox - 90.0, cy + 160.0, 180.0, 66.0))
			_add_spring(Vector2(cx - 260, cy))
			_add_spring(Vector2(cx + 260, cy))
			_add_spring(Vector2(cx - 720, cy + 220))
			_add_spring(Vector2(cx + 720, cy + 220))
			_add_spring(Vector2(cx, cy + 340))

			_add_spike(Vector2(cx, cy - 120))
			_add_spike(Vector2(cx - 520, cy))
			_add_spike(Vector2(cx + 520, cy))
			muds.append(Rect2(cx - 150, cy - 30, 300, 130))
		_:
			# 环形跑道：大中庭障碍群 + 外圈超大机动空间
			obstacles.append(Rect2(cx - 320, cy - 180, 220, 68))
			obstacles.append(Rect2(cx + 100, cy - 180, 220, 68))
			obstacles.append(Rect2(cx - 320, cy + 110, 220, 68))
			obstacles.append(Rect2(cx + 100, cy + 110, 220, 68))
			muds.append(Rect2(cx - 110, cy - 90, 220, 180))

			_add_spring(Vector2(cx, cy + 310))
			_add_spring(Vector2(rx + 220, cy + 180))
			_add_spring(Vector2(room_rect.end.x - 220, cy + 180))
			_add_spring(Vector2(rx + 260, cy - 260))
			_add_spring(Vector2(room_rect.end.x - 260, cy - 260))

			_add_spike(Vector2(cx - 560, cy))
			_add_spike(Vector2(cx + 560, cy))
			_add_spike(Vector2(cx, cy - 300))

	# 高危宝箱房或盲盒负面房：追加外围尖刺提升压迫
	if archetype == "treasure" or include_extra_danger:
		_add_spike(Vector2(cx - 640, cy - 360))
		_add_spike(Vector2(cx + 640, cy - 360))
		_add_spike(Vector2(cx - 420, ry + 260))
		_add_spike(Vector2(cx + 420, ry + 260))
		_add_spike(Vector2(cx, ry + 250))

	# 门锁能量板放在中北侧左/右开放区（引导玩家在逃跑中做绕路还是硬撑的抉择）
	var pad_side := -1.0 if randf() < 0.5 else 1.0
	var pad_pos := Vector2(cx + pad_side * randf_range(380.0, 660.0), ry + randf_range(260.0, 440.0))
	lock_pads.append({
		"pos": pad_pos,
		"radius": GameConfig.LOCK_PAD_RADIUS + 6.0,
		"activated": false,
	})

	# 大地图刷新 2 个可捡球（高危房 3 个，包含逃生道具与反击武器试用/升级！）
	var pickup_count := 3 if archetype == "treasure" else 2
	var pickup_spots := [
		Vector2(cx - pad_side * 460.0, cy + 80.0),
		Vector2(cx + pad_side * 220.0, cy + 280.0),
		Vector2(cx - pad_side * 260.0, ry + 290.0),
	]
	for i in range(pickup_count):
		if i == 0 and (number >= 1 and randf() < 0.65):
			_add_weapon_pickup(pickup_spots[i], _random_weapon_type())
		else:
			_add_pickup(pickup_spots[i], _random_item_type())

	queue_redraw()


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
	if temp_muds.size() >= 18:
		temp_muds.remove_at(0)
	temp_muds.append({
		"rect": rect,
		"life": life,
		"max_life": maxf(life, 0.1),
	})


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
	for sp in springs:
		sp["bounce"] = maxf(0.0, float(sp["bounce"]) - delta * 4.5)
	for pk in pickups:
		pk["phase"] = float(pk["phase"]) + delta * 3.8
	for i in range(temp_muds.size() - 1, -1, -1):
		var tm: Dictionary = temp_muds[i]
		tm["life"] = float(tm["life"]) - delta
		if float(tm["life"]) <= 0.0:
			temp_muds.remove_at(i)

	var auto_unlocked := false
	if not doors_unlocked:
		unlock_timer = maxf(0.0, unlock_timer - delta)
		if unlock_timer <= 0.0:
			auto_unlocked = unlock_all_doors()

	queue_redraw()
	return auto_unlocked


func get_door_trigger_rect(door: Dictionary) -> Rect2:
	var center_x: float = float(door["center_x"])
	var w := GameConfig.DOOR_WIDTH * 0.88
	return Rect2(
		center_x - w * 0.5,
		room_rect.position.y - 10.0,
		w,
		GameConfig.DOOR_TRIGGER_DEPTH + 12.0
	)


func _build_doors(door_types: Array[int]) -> void:
	var count := clampi(door_types.size(), GameConfig.MIN_DOORS_PER_ROOM, GameConfig.MAX_DOORS_PER_ROOM)
	var span := room_rect.size.x * 0.56
	for i in range(count):
		var t := 0.5 if count == 1 else float(i) / float(count - 1)
		var cx := room_rect.get_center().x - span * 0.5 + span * t
		doors.append({
			"type": door_types[i],
			"center_x": cx,
		})


func _add_spring(pos: Vector2) -> void:
	springs.append({
		"pos": pos,
		"radius": GameConfig.SPRING_PAD_RADIUS + 4.0,
		"bounce": 0.0,
	})


func _add_spike(pos: Vector2) -> void:
	spikes.append({
		"pos": pos,
		"radius": GameConfig.SPIKE_DAMAGE_RADIUS + 3.0,
	})


func _add_pickup(pos: Vector2, item_type: int) -> void:
	pickups.append({
		"pos": pos,
		"kind": "item",
		"item": item_type,
		"taken": false,
		"phase": randf() * TAU,
	})


func _add_weapon_pickup(pos: Vector2, weapon_type: int) -> void:
	pickups.append({
		"pos": pos,
		"kind": "weapon",
		"weapon": weapon_type,
		"taken": false,
		"phase": randf() * TAU,
	})


func _random_item_type() -> int:
	var roll := randf()
	if roll < 0.34:
		return GameConfig.ItemType.SPRING_BOOTS
	elif roll < 0.68:
		return GameConfig.ItemType.JETPACK
	return GameConfig.ItemType.FREEZE_BOMB


func _random_weapon_type() -> int:
	var roll := randf()
	if roll < 0.24:
		return GameConfig.WeaponType.BARRETT
	elif roll < 0.48:
		return GameConfig.WeaponType.PAN
	elif roll < 0.66:
		return GameConfig.WeaponType.GOLDEN_TANK
	elif roll < 0.84:
		return GameConfig.WeaponType.BEADS
	return GameConfig.WeaponType.DECOY_BOMB


func _draw() -> void:
	var r := room_rect
	var wt := GameConfig.WALL_THICKNESS
	var wf := GameConfig.WALL_FACE_HEIGHT
	var m := GameConfig.WORLD_BG_MARGIN

	# 1. 大范围世界深色背景（确保相机边缘不露白）
	draw_rect(Rect2(r.position.x - m, r.position.y - m, r.size.x + m * 2.0, r.size.y + m * 2.0), GameConfig.COLOR_BG)

	# 2. 外围立体墙顶（营造 2.5D 大厅盒感）
	var outer := Rect2(r.position.x - wt, r.position.y - wf - wt, r.size.x + wt * 2.0, r.size.y + wf + wt * 2.0)
	draw_rect(outer, GameConfig.COLOR_WALL_TOP)

	# 3. 北墙立体墙面
	var north_face := Rect2(r.position.x, r.position.y - wf, r.size.x, wf)
	draw_rect(north_face, GameConfig.COLOR_WALL_FACE)
	draw_line(Vector2(r.position.x, r.position.y - wf), Vector2(r.end.x, r.position.y - wf), GameConfig.COLOR_WALL_TRIM, 4.0)
	draw_line(Vector2(r.position.x, r.position.y), Vector2(r.end.x, r.position.y), GameConfig.COLOR_FLOOR_BORDER, 4.0)

	# 4. 地板大尺度棋盘格（帮助玩家感知高速移动与跳跃距离）
	var tile := GameConfig.GRID_TILE_SIZE
	var cols := int(ceil(r.size.x / tile))
	var rows := int(ceil(r.size.y / tile))
	for row in range(rows):
		for col in range(cols):
			var tx := r.position.x + float(col) * tile
			var ty := r.position.y + float(row) * tile
			var tw := minf(tile, r.end.x - tx)
			var th := minf(tile, r.end.y - ty)
			var c := GameConfig.COLOR_FLOOR_A if (row + col) % 2 == 0 else GameConfig.COLOR_FLOOR_B
			draw_rect(Rect2(tx, ty, tw, th), c)

	# 地面中央引导虚线与南门入口地毯标记（增强开放空间方位感）
	var cx := r.get_center().x
	draw_line(Vector2(cx, r.position.y + 40), Vector2(cx, r.end.y - 40), Color(0.32, 0.36, 0.56, 0.32), 4.0)
	draw_rect(Rect2(cx - 88, r.end.y - 26, 176, 26), Color(0.24, 0.72, 0.88, 0.16))
	draw_rect(Rect2(cx - 88, r.end.y - 26, 176, 26), Color(0.29, 0.89, 1.0, 0.38), false, 2.0)

	# 地板墙根投射阴影（增强 2.5D 纵深层次）
	draw_rect(Rect2(r.position.x, r.position.y, r.size.x, 22.0), Color(0.02, 0.02, 0.06, 0.36))
	draw_rect(Rect2(r.position.x, r.position.y, 18.0, r.size.y), Color(0.02, 0.02, 0.06, 0.22))
	draw_rect(r, GameConfig.COLOR_FLOOR_BORDER, false, 4.0)

	# 5. 北墙选房门
	_draw_doors()

	# 6. 地面泥沼区（含盾鬼临时滴落的黏液泥沼）
	for mud in muds:
		draw_rect(mud, GameConfig.COLOR_MUD)
		draw_rect(mud, GameConfig.COLOR_MUD.lightened(0.26), false, 2.5)
	for tm in temp_muds:
		var r_tm: Rect2 = tm["rect"]
		var a := clampf(float(tm["life"]) / float(tm["max_life"]), 0.0, 1.0)
		var mc := Color(0.18, 0.42, 0.28, 0.56 * a)
		draw_rect(r_tm, mc)
		draw_rect(r_tm, Color(0.22, 0.80, 0.48, 0.45 * a), false, 1.8)

	# 7. 门锁能量板
	for pad in lock_pads:
		var p: Vector2 = pad["pos"]
		var active: bool = bool(pad["activated"])
		var rad: float = float(pad["radius"])
		var pulse := 1.0 + sin(_anim_time * 7.0) * 0.08
		var col := GameConfig.COLOR_LOCK_ACTIVE if active else GameConfig.COLOR_LOCK_IDLE
		draw_circle(p, rad * pulse * 1.15, Color(col.r, col.g, col.b, 0.20))
		draw_circle(p, rad * 0.74, col)
		draw_arc(p, rad * pulse, 0.0, TAU, 24, col.lightened(0.2), 3.5)
		_draw_centered_text(p + Vector2(0, 6), "开" if active else "锁", 18, Color("#121320"))

	# 8. 地面尖刺陷阱
	for spk in spikes:
		var p: Vector2 = spk["pos"]
		var rad: float = float(spk["radius"])
		draw_circle(p, rad * 0.98, Color(0.06, 0.02, 0.05, 0.58))
		for i in range(4):
			var ang := float(i) * PI * 0.5 + PI * 0.25
			var off := Vector2(cos(ang), sin(ang)) * (rad * 0.45)
			draw_colored_polygon(PackedVector2Array([
				p + off + Vector2(0, -16),
				p + off + Vector2(7, 4),
				p + off + Vector2(-7, 4),
			]), GameConfig.COLOR_SPIKE)

	# 9. 地面弹簧垫
	for sp in springs:
		var p: Vector2 = sp["pos"]
		var rad: float = float(sp["radius"])
		var lift := float(sp["bounce"]) * 12.0
		draw_circle(p + Vector2(0, 5), rad * 0.98, Color(0.04, 0.03, 0.08, 0.45))
		draw_circle(p - Vector2(0, lift), rad * 0.88, GameConfig.COLOR_SPRING.darkened(0.2))
		draw_circle(p - Vector2(0, lift + 5.0), rad * 0.74, GameConfig.COLOR_SPRING)
		draw_arc(p - Vector2(0, lift + 5.0), rad * 0.52, 0.0, TAU, 16, Color("#fff3cf"), 2.6)
		_draw_centered_text(p - Vector2(0, lift), "↑", 22, Color("#241504"))

	# 10. 2.5D 立体矮障（可被弹簧/喷气飞跃）
	for obs in obstacles:
		var h := GameConfig.OBSTACLE_HEIGHT
		draw_rect(Rect2(obs.position.x + 8, obs.position.y + 10, obs.size.x, obs.size.y), Color(0.02, 0.02, 0.06, 0.38))
		draw_rect(obs, GameConfig.COLOR_OBSTACLE_SIDE)
		var top_r := Rect2(obs.position.x, obs.position.y - h, obs.size.x, obs.size.y)
		draw_rect(top_r, GameConfig.COLOR_OBSTACLE_TOP)
		draw_rect(top_r, GameConfig.COLOR_WALL_TRIM, false, 2.2)

	# 11. 可拾取道具 / 反击武器球
	for pk in pickups:
		if bool(pk["taken"]):
			continue
		var p: Vector2 = pk["pos"]
		var bob := sin(float(pk["phase"])) * 5.0
		var is_weapon: bool = str(pk.get("kind", "item")) == "weapon"
		if is_weapon:
			var wtype: int = int(pk["weapon"])
			var wcol := GameConfig.get_weapon_color(wtype)
			draw_circle(p + Vector2(0, 10), 17.0, Color(0.02, 0.02, 0.06, 0.45))
			draw_circle(p + Vector2(0, -12.0 + bob), 24.0, Color(wcol.r, wcol.g, wcol.b, 0.30))
			draw_rect(Rect2(p.x - 14, p.y - 26 + bob, 28, 28), wcol)
			draw_rect(Rect2(p.x - 14, p.y - 26 + bob, 28, 28), Color.WHITE, false, 2.0)
			var wtag := "狙"
			match wtype:
				GameConfig.WeaponType.PAN:
					wtag = "锅"
				GameConfig.WeaponType.GOLDEN_TANK:
					wtag = "车"
				GameConfig.WeaponType.BEADS:
					wtag = "珠"
				GameConfig.WeaponType.DECOY_BOMB:
					wtag = "偶"
			_draw_centered_text(p + Vector2(0, -6 + bob), wtag, 16, Color("#111322"))
		else:
			var item_t: int = int(pk["item"])
			var col := GameConfig.get_item_color(item_t)
			draw_circle(p + Vector2(0, 10), 15.0, Color(0.02, 0.02, 0.06, 0.4))
			draw_circle(p + Vector2(0, -10.0 + bob), 20.0, Color(col.r, col.g, col.b, 0.25))
			draw_colored_polygon(PackedVector2Array([
				p + Vector2(0, -26 + bob),
				p + Vector2(16, -10 + bob),
				p + Vector2(0, 6 + bob),
				p + Vector2(-16, -10 + bob),
			]), col)
			var tag := "弹" if item_t == GameConfig.ItemType.SPRING_BOOTS else ("喷" if item_t == GameConfig.ItemType.JETPACK else "冰")
			_draw_centered_text(p + Vector2(0, -4 + bob), tag, 15, Color("#111322"))


func _draw_doors() -> void:
	var r := room_rect
	var dw := GameConfig.DOOR_WIDTH
	var dh := GameConfig.DOOR_HEIGHT
	for door in doors:
		var cx: float = float(door["center_x"])
		var meta := GameConfig.get_door_meta(int(door["type"]))
		var door_rect := Rect2(cx - dw * 0.5, r.position.y - dh, dw, dh)
		var col: Color = meta["color"] if doors_unlocked else GameConfig.COLOR_DOOR_LOCKED

		if doors_unlocked:
			var glow_a := 0.24 + absf(sin(_anim_time * 5.5)) * 0.20
			draw_rect(door_rect.grow(9.0), Color(col.r, col.g, col.b, glow_a))
			var floor_glow := Rect2(cx - dw * 0.46, r.position.y + 2.0, dw * 0.92, 28.0)
			draw_rect(floor_glow, Color(col.r, col.g, col.b, glow_a * 0.95))
			_draw_centered_text(Vector2(cx, r.position.y + 22.0), "▲ 撞入 ▲", 15, col.lightened(0.25))

		draw_rect(door_rect, col.darkened(0.45))
		draw_rect(door_rect.grow(-5.0), col)
		draw_rect(door_rect, GameConfig.COLOR_TEXT_MAIN if doors_unlocked else GameConfig.COLOR_WALL_TRIM, false, 3.0)

		if doors_unlocked:
			_draw_centered_text(Vector2(cx, door_rect.position.y + 34.0), str(meta["label"]), 22, Color("#121320"))
			_draw_centered_text(Vector2(cx, door_rect.position.y + 60.0), str(meta["sub"]), 15, Color("#1d2033"))
		else:
			_draw_centered_text(Vector2(cx, door_rect.position.y + 34.0), str(meta["label"]), 19, GameConfig.COLOR_TEXT_SUB)
			_draw_centered_text(Vector2(cx, door_rect.position.y + 60.0), "%.1fs / 踩锁" % unlock_timer, 14, GameConfig.COLOR_LOCK_IDLE)


func _draw_centered_text(center: Vector2, text: String, size: int, color: Color) -> void:
	if _font == null:
		return
	var text_size := _font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size)
	draw_string(_font, center - Vector2(text_size.x * 0.5, 0.0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)
