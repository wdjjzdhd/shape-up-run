class_name FxLayer
extends Node2D

## 轻量程序特效层：扩散波纹、巴雷特穿透弹道、平底锅挥拍弧光、爆发粒子与浮动短提示。

var _rings: Array[Dictionary] = []
var _beams: Array[Dictionary] = []
var _arcs: Array[Dictionary] = []
var _particles: Array[Dictionary] = []
var _float_texts: Array[Dictionary] = []
var _font: Font


func _ready() -> void:
	z_index = 25
	_font = ThemeDB.fallback_font


func spawn_ring(pos: Vector2, max_radius: float, color: Color, duration: float = 0.42) -> void:
	_rings.append({
		"pos": pos,
		"max_r": max_radius,
		"color": color,
		"life": 1.0,
		"dur": duration,
	})


func spawn_beam(start_pos: Vector2, end_pos: Vector2, width: float, color: Color, duration: float = 0.28) -> void:
	_beams.append({
		"start": start_pos,
		"end": end_pos,
		"width": width,
		"color": color,
		"life": 1.0,
		"dur": duration,
	})


func spawn_arc_slash(pos: Vector2, dir: Vector2, radius: float, color: Color, duration: float = 0.20) -> void:
	_arcs.append({
		"pos": pos,
		"angle": dir.angle(),
		"radius": radius,
		"color": color,
		"life": 1.0,
		"dur": duration,
	})


func spawn_burst(pos: Vector2, color: Color, count: int = 12, speed: float = 210.0) -> void:
	for i in range(count):
		var ang := randf() * TAU
		var spd := randf_range(speed * 0.4, speed * 1.15)
		_particles.append({
			"pos": pos,
			"vel": Vector2(cos(ang), sin(ang)) * spd,
			"size": randf_range(3.5, 7.5),
			"color": color,
			"life": 1.0,
		})


func spawn_text(pos: Vector2, text: String, color: Color, duration: float = 1.15) -> void:
	_float_texts.append({
		"pos": pos,
		"text": text,
		"color": color,
		"life": 1.0,
		"dur": duration,
	})


func clear_all() -> void:
	_rings.clear()
	_beams.clear()
	_arcs.clear()
	_particles.clear()
	_float_texts.clear()
	queue_redraw()


func update_fx(delta: float) -> void:
	for i in range(_rings.size() - 1, -1, -1):
		var r: Dictionary = _rings[i]
		r["life"] = float(r["life"]) - delta / float(r["dur"])
		if float(r["life"]) <= 0.0:
			_rings.remove_at(i)

	for i in range(_beams.size() - 1, -1, -1):
		var b: Dictionary = _beams[i]
		b["life"] = float(b["life"]) - delta / float(b["dur"])
		if float(b["life"]) <= 0.0:
			_beams.remove_at(i)

	for i in range(_arcs.size() - 1, -1, -1):
		var a: Dictionary = _arcs[i]
		a["life"] = float(a["life"]) - delta / float(a["dur"])
		if float(a["life"]) <= 0.0:
			_arcs.remove_at(i)

	for i in range(_particles.size() - 1, -1, -1):
		var p: Dictionary = _particles[i]
		p["pos"] = (p["pos"] as Vector2) + (p["vel"] as Vector2) * delta
		p["vel"] = (p["vel"] as Vector2) * maxf(0.0, 1.0 - delta * 3.8)
		p["life"] = float(p["life"]) - delta * 2.1
		if float(p["life"]) <= 0.0:
			_particles.remove_at(i)

	for i in range(_float_texts.size() - 1, -1, -1):
		var ft: Dictionary = _float_texts[i]
		ft["pos"] = (ft["pos"] as Vector2) + Vector2(0.0, -44.0 * delta)
		ft["life"] = float(ft["life"]) - delta / float(ft["dur"])
		if float(ft["life"]) <= 0.0:
			_float_texts.remove_at(i)

	queue_redraw()


func _draw() -> void:
	for r in _rings:
		var life: float = float(r["life"])
		var t := 1.0 - life
		var rad := lerpf(12.0, float(r["max_r"]), t)
		var col: Color = r["color"]
		col.a = life * 0.85
		draw_arc(r["pos"] as Vector2, rad, 0.0, TAU, 36, col, 4.5 * life + 1.0)

	for b in _beams:
		var life: float = float(b["life"])
		var col: Color = b["color"]
		col.a = life * 0.88
		draw_line(b["start"] as Vector2, b["end"] as Vector2, col, float(b["width"]) * life)
		draw_line(b["start"] as Vector2, b["end"] as Vector2, Color(1, 1, 1, life), float(b["width"]) * 0.42 * life)

	for a in _arcs:
		var life: float = float(a["life"])
		var ang: float = float(a["angle"])
		var col: Color = a["color"]
		col.a = life * 0.90
		draw_arc(a["pos"] as Vector2, float(a["radius"]) * (0.9 + (1.0 - life) * 0.16), ang - 1.35, ang + 1.35, 22, col, 14.0 * life + 2.0)

	for p in _particles:
		var life: float = float(p["life"])
		var col: Color = p["color"]
		col.a = life
		draw_circle(p["pos"] as Vector2, float(p["size"]) * life, col)

	if _font != null:
		for ft in _float_texts:
			var life: float = float(ft["life"])
			var col: Color = ft["color"]
			col.a = minf(life * 1.4, 1.0)
			var text: String = str(ft["text"])
			var sz := _font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 19)
			var pos: Vector2 = ft["pos"] as Vector2
			draw_string(_font, pos - Vector2(sz.x * 0.5 - 1.0, -1.0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 19, Color(0, 0, 0, col.a * 0.65))
			draw_string(_font, pos - Vector2(sz.x * 0.5, 0.0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 19, col)
