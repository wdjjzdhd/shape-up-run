class_name RoomView
extends Node2D

const Maps = preload("res://scripts/world/map_catalog.gd")

var _theme: int
var _rotation := randi_range(0, Maps.Layout.TEA - 1)
var _backdrop: ImageTexture
var _lamps: Array[Vector2] = []
var _halo := Maps.halo()
var _lantern := Maps.sprite(Maps.LANTERN)
var _stone_lamp := Maps.sprite(Maps.STONE_LAMP)
var _spring := Maps.sprite(Maps.SPRING)
var _coil := Maps.sprite(Maps.COIL)
var _teeth := Maps.sprite(Maps.SPIKES)
var _locked := Maps.sprite(Maps.SEAL, GameConfig.COLOR_LOCK_IDLE)
var _open := Maps.sprite(Maps.SEAL, GameConfig.COLOR_LOCK_ACTIVE)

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
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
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

	if number == 1:
		_rotation = randi_range(0, Maps.Layout.TEA - 1)
	_theme = Maps.choose(number, archetype, _rotation)
	var plan: Dictionary = Maps.PLANS[_theme]
	var center := room_rect.get_center()
	var safe := archetype == "rest"
	for point: Vector2 in plan.pads:
		_add_spring(center + point)
	if not safe:
		for base: Rect2 in plan.blocks:
			obstacles.append(Rect2(center + base.position, base.size))
		for pool: Rect2 in plan.mud:
			muds.append(Rect2(center + pool.position, pool.size))
		for point: Vector2 in plan.teeth:
			_add_spike(center + point)
		if archetype == "treasure" or include_extra_danger:
			for point: Vector2 in Maps.EXTRA_SPIKES:
				_add_spike(center + point)
		lock_pads.append({"pos": center + plan.lock, "radius": Maps.LOCK_RADIUS, "activated": false})

	var loot: Array = plan.loot
	for i in (loot.size() if archetype == "treasure" else Maps.PICKUP_COUNT):
		var spot: Vector2 = center + loot[i]
		if not safe and i == 0 and randf() < Maps.WEAPON_CHANCE:
			_add_weapon_pickup(spot, _random_weapon_type())
		else:
			_add_pickup(spot, _random_item_type())

	_lamps.clear()
	if _theme in Maps.PILLAR_LIGHTS:
		for base: Rect2 in plan.blocks:
			_lamps.append(center + base.get_center() + Maps.LIGHT_OFFSET)
	elif _theme == Maps.Layout.TEA:
		for point: Vector2 in Maps.TEA_LAMPS:
			_lamps.append(center + point)
	_backdrop = Maps.new().bake(_theme, number, safe, doors, room_rect)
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
	if temp_muds.size() >= Maps.MAX_MUD:
		temp_muds.remove_at(0)
	temp_muds.append({
		"rect": rect,
		"life": life,
		"max_life": maxf(life, Maps.MIN_LIFE),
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
		sp["bounce"] = maxf(0.0, float(sp["bounce"]) - delta * Maps.BOUNCE_DECAY)
	for pk in pickups:
		pk["phase"] = float(pk["phase"]) + delta * Maps.BOB_RATE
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
	var w := Maps.TRIGGER_WIDTH
	return Rect2(
		center_x - w * 0.5,
		room_rect.position.y - Maps.TRIGGER_TOP,
		w,
		Maps.TRIGGER_HEIGHT
	)


func _build_doors(door_types: Array[int]) -> void:
	var count := clampi(door_types.size(), GameConfig.MIN_DOORS_PER_ROOM, GameConfig.MAX_DOORS_PER_ROOM)
	var span := room_rect.size.x * Maps.DOOR_SPAN
	for i in range(count):
		var t := 0.5 if count == 1 else float(i) / float(count - 1)
		var cx := room_rect.get_center().x - span * 0.5 + span * t
		doors.append({
			"type": door_types[i] if i < door_types.size() else GameConfig.DoorType.MYSTERY,
			"center_x": cx,
		})


func _add_spring(pos: Vector2) -> void:
	springs.append({
		"pos": pos,
		"radius": Maps.PAD_RADIUS,
		"bounce": 0.0,
	})


func _add_spike(pos: Vector2) -> void:
	spikes.append({
		"pos": pos,
		"radius": Maps.SPIKE_RADIUS,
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
	if roll < Maps.ITEM_CUTOFFS[0]:
		return GameConfig.ItemType.SPRING_BOOTS
	elif roll < Maps.ITEM_CUTOFFS[1]:
		return GameConfig.ItemType.JETPACK
	return GameConfig.ItemType.FREEZE_BOMB


func _random_weapon_type() -> int:
	var roll := randf()
	if roll < Maps.WEAPON_CUTOFFS[0]:
		return GameConfig.WeaponType.BARRETT
	elif roll < Maps.WEAPON_CUTOFFS[1]:
		return GameConfig.WeaponType.PAN
	elif roll < Maps.WEAPON_CUTOFFS[2]:
		return GameConfig.WeaponType.GOLDEN_TANK
	elif roll < Maps.WEAPON_CUTOFFS[3]:
		return GameConfig.WeaponType.BEADS
	return GameConfig.WeaponType.DECOY_BOMB


func _draw_centered_text(center: Vector2, text: String, size: int, color: Color) -> void:
	if _font == null:
		return
	var text_size := _font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size)
	draw_string(_font, center - Vector2(text_size.x * 0.5, 0.0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)


func _draw() -> void:
	draw_rect(room_rect.grow(GameConfig.WORLD_BG_MARGIN), GameConfig.COLOR_BG)
	if _backdrop == null:
		return
	draw_texture_rect(_backdrop, room_rect.grow_individual(
		Maps.WALL_PAD.x, Maps.WALL_PAD.y, Maps.WALL_PAD.x, Maps.WALL_PAD.y), false)
	_draw_doors()
	for x in Maps.WALL_LAMPS:
		_draw_lamp(Vector2(room_rect.get_center().x + x, room_rect.position.y) + Maps.WALL_LIGHT, _lantern)
	for lamp in _lamps:
		_draw_lamp(lamp, _stone_lamp if _theme == Maps.Layout.COURT else _lantern)
	for mud in temp_muds:
		_draw_slime(mud)
	for trap in spikes:
		_stamp(_teeth, trap.pos + Maps.SPIKE_TIP)
	for pad in springs:
		var lift := Vector2.UP * snappedf(pad.bounce * Maps.RISE, Maps.PIXEL)
		_stamp(_coil, pad.pos + Maps.COIL_BASE)
		if lift.y < 0:
			_stamp(_coil, pad.pos + Maps.COIL_BASE + lift)
		_stamp(_spring, pad.pos + Maps.PAD_TOP + lift)
	for seal in lock_pads:
		var col := GameConfig.COLOR_LOCK_ACTIVE if seal.activated else GameConfig.COLOR_LOCK_IDLE
		_glow(seal.pos, Maps.HALO_SIZE, Color(col, _pulse(seal.pos)))
		_stamp(_open if seal.activated else _locked, seal.pos)
		_draw_centered_text(seal.pos + Maps.PICKUP_TEXT, "开" if seal.activated else "锁", Maps.SEAL_FONT, col)
	for pk in pickups:
		if not pk.taken:
			_draw_pickup(pk)
	_draw_dust()


func _stamp(texture: Texture2D, center: Vector2) -> void:
	var size := texture.get_size() * Maps.SPRITE_SCALE
	draw_texture_rect(texture, Rect2(center - size * 0.5, size), false)


func _pulse(point: Vector2) -> float:
	return Maps.LIGHT_DIM + Maps.LIGHT_FLICKER * sin(_anim_time * Maps.FLAME_RATE + point.x + point.y)


func _glow(center: Vector2, diameter: float, color: Color) -> void:
	var size := Vector2.ONE * diameter
	draw_texture_rect(_halo, Rect2(center - size * 0.5, size), false, color)


func _draw_lamp(point: Vector2, sprite: Texture2D) -> void:
	_stamp(sprite, point)
	_glow(point, Maps.HALO_SIZE, Color(Maps.GLOW, Maps.GLOW.a * _pulse(point)))


func _draw_slime(mud: Dictionary) -> void:
	var area: Rect2 = mud.rect
	var fade := clampf(mud.life / mud.max_life, 0.0, 1.0)
	draw_rect(area, Color(Maps.POOL, Maps.MUD_ALPHA * fade))
	draw_rect(area, Color(Maps.JADE, fade), false, Maps.PIXEL)
	for y in range(Maps.MUD_STRIDE, int(area.size.y), Maps.MUD_STRIDE):
		var t := absf(sin(y + _anim_time * Maps.MUD_PHASE))
		var offset := Vector2((area.size.x - Maps.MUD_FLECK.x) * t, y).snapped(Maps.STEP)
		draw_rect(Rect2(area.position + offset, Maps.MUD_FLECK), Color(Maps.JADE, fade))


func _draw_doors() -> void:
	var size := Vector2(GameConfig.DOOR_WIDTH, GameConfig.DOOR_HEIGHT)
	for gate in doors:
		var foot := Vector2(gate.center_x, room_rect.position.y)
		var meta := GameConfig.get_door_meta(gate.type)
		var col: Color = meta.color if doors_unlocked else GameConfig.COLOR_DOOR_LOCKED
		var panel := Rect2(foot - size * Vector2(0.5, 1), size).grow(-Maps.GATE_INSET)
		draw_rect(panel, Maps.INK.lerp(col, Maps.PANEL_TINT))
		draw_rect(panel, col, false, Maps.GATE_LINE)
		if doors_unlocked:
			_glow(foot, size.x * Maps.PORTAL_SPREAD, Color(col, _pulse(foot) * Maps.PORTAL_ALPHA))
			_draw_centered_text(foot + Maps.ENTER, "▲ 撞入 ▲", Maps.SUB_FONT, col)
		var hint: String = meta.sub if doors_unlocked else "%.1fs / 踩锁" % unlock_timer
		_draw_centered_text(foot + Maps.GATE_LABEL, meta.label, Maps.GATE_FONT, Maps.LABEL_COLOR)
		_draw_centered_text(foot + Maps.GATE_SUB, hint, Maps.SUB_FONT, col if doors_unlocked else GameConfig.COLOR_LOCK_IDLE)


func _draw_pickup(pk: Dictionary) -> void:
	var weapon: bool = pk.kind == "weapon"
	var col := GameConfig.get_weapon_color(pk.weapon) if weapon else GameConfig.get_item_color(pk.item)
	var tag: String = Maps.WEAPON_TAGS[pk.weapon] if weapon else GameConfig.get_item_name(pk.item).left(1)
	var bob := snappedf(sin(pk.phase) * Maps.BOB_HEIGHT, Maps.PIXEL)
	var center: Vector2 = pk.pos + Maps.PICKUP_OFFSET + Vector2.DOWN * bob
	var size := Vector2.ONE * Maps.PICKUP_SIZE
	draw_rect(Rect2(pk.pos + Maps.PICKUP_SHADOW - size * 0.5, size), GameConfig.COLOR_SHADOW)
	_glow(center, Maps.PICKUP_GLOW, col)
	draw_set_transform(center, 0.0 if weapon else Maps.PICKUP_ROTATION)
	var face := Rect2(-size * 0.5, size)
	draw_rect(face.grow(Maps.PICKUP_EDGE), Maps.INK)
	draw_rect(face, col)
	draw_rect(face, Maps.LABEL_COLOR, false, Maps.PICKUP_EDGE)
	draw_set_transform(Vector2.ZERO)
	_draw_centered_text(center + Maps.PICKUP_TEXT, tag, Maps.SEAL_FONT, Maps.INK)


func _draw_dust() -> void:
	var color: Color = Maps.PLANS[_theme].dust
	for i in Maps.DUST_COUNT:
		var phase := _anim_time + i
		var drift := Maps.DRIFT * (_anim_time * (1.0 + sin(i) * Maps.DUST_VARIATION))
		var offset := Maps.DUST_PERIOD * i + drift + Vector2.RIGHT * sin(phase) * Maps.SWAY
		var p := room_rect.position + offset.posmodv(room_rect.size).snapped(Maps.STEP)
		var tint := Color(color, Maps.DUST_ALPHA * absf(sin(phase)))
		draw_rect(Rect2(p, Maps.DUST_SIZE), tint)
		draw_rect(Rect2(p + Maps.STEP, Maps.STEP), tint)
