class_name RoomRenderer
extends RefCounted

## 非平面地图统一 3/4 斜俯视像素风渲染器。
## 严格读取 MapSchema 布局与实时闸门状态，保证视觉与 WorldPhysics / HUD 100% 同源对齐。

const INK := Color("#100e1c")
const DECK_LOW_A := Color("#2c3452")
const DECK_LOW_B := Color("#252c46")
const DECK_HIGH_A := Color("#455078")
const DECK_HIGH_B := Color("#3b4569")
const CLIFF_SIDE := Color("#1e2338")
const CLIFF_TRIM := Color("#6b79a8")
const PIT_VOID := Color("#080712")
const PIT_TRACE := Color("#1c3a40")
const RAMP_BASE := Color("#55628f")
const RAMP_STEP := Color("#7d8dc4")
const HIGH_WALL_TOP := Color("#3a4361")
const HIGH_WALL_SIDE := Color("#1d2236")
const LOW_WALL_TOP := Color("#dce1ec")
const LOW_WALL_SIDE := Color("#8894ad")
const GATE_RED := Color("#ff4769")
const GATE_GREEN := Color("#4ef29b")
const CAUTION_YELLOW := Color("#ffd859")
const SPACE_TOP := Color("#ffbf3f")
const SPACE_HI := Color("#ffe066")
const SPACE_SIDE := Color("#b56718")


static func draw_layout(
	canvas: CanvasItem,
	font: Font,
	layout: Dictionary,
	open_gates: Dictionary,
	gate_timers: Dictionary,
	anim_time: float,
	doors: Array[Dictionary],
	doors_unlocked: bool,
	door_open_anim: float,
	unlock_timer: float,
	springs: Array[Dictionary],
	spikes: Array[Dictionary],
	lock_pads: Array[Dictionary],
	pickups: Array[Dictionary],
	mimic_props: Array[Dictionary] = [],
	player_pos: Vector2 = Vector2(-9999.0, -9999.0)
) -> void:
	var br: Rect2 = layout.get("bounds_rect", GameConfig.ROOM_RECT)
	var bg_area := br.grow(GameConfig.WORLD_BG_MARGIN)
	canvas.draw_rect(bg_area, Color("#171a2b"))

	# 外壳键盘金属大底座 + USB 线视觉锚点
	var cord_pts := PackedVector2Array([
		Vector2(br.get_center().x, br.position.y - 16.0),
		Vector2(br.get_center().x - 36.0, br.position.y - 72.0),
		Vector2(br.get_center().x + 44.0, br.position.y - 128.0),
		Vector2(br.get_center().x - 18.0, br.position.y - 196.0),
	])
	canvas.draw_polyline(cord_pts, INK, 24.0, true)
	canvas.draw_polyline(cord_pts, Color("#495270"), 12.0, true)
	canvas.draw_rect(br.grow(30.0), Color(0.03, 0.04, 0.08, 0.55))
	canvas.draw_rect(br.grow(20.0), INK)
	canvas.draw_rect(br.grow(10.0), Color("#b5bdd1"))
	canvas.draw_rect(br, DECK_LOW_B)

	# 1. 绘制地板层、高台断崖立体厚度、深渊 PIT 与线性斜坡 SLOPE
	var surfaces: Array = layout.get("surfaces", [])
	for sf in surfaces:
		var sd: Dictionary = sf
		var kind: int = int(sd["kind"])
		var sr: Rect2 = sd["rect"]
		if kind == MapSchema.SurfaceKind.FLOOR:
			_draw_floor_surface(canvas, font, sd, sr)
		elif kind == MapSchema.SurfaceKind.PIT:
			_draw_pit_surface(canvas, font, sr, anim_time)
		elif kind == MapSchema.SurfaceKind.SLOPE:
			_draw_slope_surface(canvas, sd, sr, anim_time)

	# 2. 专属踏板（SPACEBAR 超长定向飞越巨键）
	var pads: Array = layout.get("special_pads", [])
	for pad in pads:
		_draw_special_pad(canvas, font, pad as Dictionary, anim_time)

	# 3. 双区单向内闸导引电路线 + 踩踏板
	var gates: Array = layout.get("gates", [])
	for gt in gates:
		var gd: Dictionary = gt
		var gid := str(gd["id"])
		var is_open := bool(open_gates.get(gid, false))
		var g_rect: Rect2 = gd["rect"]
		var pp: Vector2 = gd["pad_pos"]
		# 电路连线（无须文字也能 1 秒看懂踩亮踏板开闸！）
		var line_col := GATE_GREEN if is_open else CAUTION_YELLOW
		canvas.draw_line(pp, g_rect.get_center(), INK, 10.0)
		canvas.draw_line(pp, g_rect.get_center(), line_col, 4.0)
		# 踏板本体（严格按北高台 z=32 抬高绘制）
		var pv := pp - Vector2(0.0, MapSchema.ELEV_HIGH)
		var pr: float = float(gd.get("pad_radius", 42.0))
		canvas.draw_circle(pv + Vector2(0, 6), pr, Color(0, 0, 0, 0.35))
		canvas.draw_circle(pv, pr + 4.0, INK)
		canvas.draw_circle(pv, pr, GATE_GREEN if is_open else Color("#ff9e3d"))
		var p_txt := "OPEN" if is_open else ("%.1fs" % maxf(0.0, float(gate_timers.get(gid, 0.0))))
		_centered_text(canvas, font, pv + Vector2(0, 5.0), p_txt, 14, INK)

	# 4. 弹簧、地刺、锁板、可附着变色道具与奖励球（抬高至各自所在平面高度）
	_draw_mimic_props(canvas, font, mimic_props, anim_time, player_pos)
	_draw_props(canvas, font, layout, anim_time, springs, spikes, lock_pads, pickups)

	# 5. 高墙（高 56px 全程挡人鬼射线）与矮障（18px 可跳机械轴）
	var walls: Array = layout.get("walls", [])
	for wd in walls:
		_draw_wall(canvas, wd as Dictionary)

	# 6. 内闸立体卷帘闸门本体
	for gt in gates:
		var gd: Dictionary = gt
		var gid := str(gd["id"])
		_draw_gate(canvas, font, gd, bool(open_gates.get(gid, false)), maxf(0.0, float(gate_timers.get(gid, 0.0))))

	# 7. Zone B 出口 2.5D 立体铁闸传送门（全部严格抬高到 z=32）
	_draw_doors(canvas, font, doors, doors_unlocked, door_open_anim, unlock_timer, anim_time)


static func _draw_floor_surface(canvas: CanvasItem, font: Font, sd: Dictionary, sr: Rect2) -> void:
	var z_val := float(sd.get("z", 0.0))
	var lift := z_val
	var top_r := Rect2(sr.position.x, sr.position.y - lift, sr.size.x, sr.size.y)
	if z_val > 1.0:
		# 南沿断崖 32px 立体立面厚度与投射阴影
		canvas.draw_rect(Rect2(sr.position.x, sr.end.y, sr.size.x, 14.0), Color(0, 0, 0, 0.42))
		canvas.draw_rect(Rect2(sr.position.x, sr.end.y - lift, sr.size.x, lift), CLIFF_SIDE)
		canvas.draw_rect(Rect2(sr.position.x, sr.end.y - 4.0, sr.size.x, 4.0), INK)
	canvas.draw_rect(top_r, DECK_HIGH_B if z_val > 1.0 else DECK_LOW_B)
	# 键帽棋盘格纹理（低层暗沉，高层明亮清晰，一眼区分高低层！）
	var tile := 96.0
	var cols := int(ceil(top_r.size.x / tile))
	var rows := int(ceil(top_r.size.y / tile))
	var col_a := DECK_HIGH_A if z_val > 1.0 else DECK_LOW_A
	for row in range(rows):
		for col in range(cols):
			if (row + col) % 2 == 0:
				var tx := top_r.position.x + float(col) * tile
				var ty := top_r.position.y + float(row) * tile
				var tw := minf(tile, top_r.end.x - tx)
				var th := minf(tile, top_r.end.y - ty)
				canvas.draw_rect(Rect2(tx, ty, tw, th), col_a)
	if z_val > 1.0:
		canvas.draw_rect(top_r, CLIFF_TRIM, false, 3.0)
	var lbl := str(sd.get("label", ""))
	if not lbl.is_empty():
		_centered_text(canvas, font, top_r.get_center() + Vector2(0.0, top_r.size.y * 0.28), lbl, 18, Color("#c7d6ff", 0.36 if z_val > 1.0 else 0.28))


static func _draw_pit_surface(canvas: CanvasItem, font: Font, sr: Rect2, anim_time: float) -> void:
	canvas.draw_rect(sr, PIT_VOID)
	# 主板暗绿色 PCB 铜箔走线，强化主题与“悬崖深渊”反差！
	var step := 64.0
	var x := sr.position.x + 24.0
	while x < sr.end.x - 16.0:
		canvas.draw_line(Vector2(x, sr.position.y + 8.0), Vector2(x, sr.end.y - 8.0), PIT_TRACE, 3.0)
		canvas.draw_circle(Vector2(x, sr.get_center().y), 4.0, Color("#2f6f68", 0.65))
		x += step
	# 顶部深渊北壁悬崖阴影
	canvas.draw_rect(Rect2(sr.position.x, sr.position.y, sr.size.x, 30.0), Color("#171b2e"))
	# 警示黄黑斜边（提示掉坑扣血、拍鬼瞬杀！）
	var stripe_w := 28.0
	var sx := sr.position.x
	while sx < sr.end.x:
		var w := minf(stripe_w, sr.end.x - sx)
		var is_y := int((sx - sr.position.x) / stripe_w) % 2 == 0
		canvas.draw_rect(Rect2(sx, sr.end.y - 8.0, w, 8.0), CAUTION_YELLOW if is_y else INK)
		canvas.draw_rect(Rect2(sx, sr.position.y, w, 6.0), CAUTION_YELLOW if is_y else INK)
		sx += stripe_w
	canvas.draw_rect(sr, INK, false, 4.0)
	var pulse := 0.35 + absf(sin(anim_time * 3.0)) * 0.22
	_centered_text(canvas, font, sr.get_center() + Vector2(0, 6.0), "CHASM · PIT KO!", 22, Color("#ff6e88", pulse))


static func _draw_slope_surface(canvas: CanvasItem, sd: Dictionary, sr: Rect2, anim_time: float) -> void:
	var axis := str(sd.get("slope_axis", "y"))
	var z0 := float(sd.get("z_start", 0.0))
	var z1 := float(sd.get("z_end", 0.0))
	canvas.draw_rect(sr, RAMP_BASE)
	canvas.draw_rect(sr, INK, false, 3.0)
	var steps := 6
	if axis == "y":
		var sh := sr.size.y / float(steps)
		for i in range(steps):
			var t := float(i) / float(steps)
			var elev := lerpf(z0, z1, t)
			var sy := sr.position.y + float(i) * sh - elev * 0.45
			canvas.draw_rect(Rect2(sr.position.x + 6.0, sy, sr.size.x - 12.0, sh - 4.0), RAMP_STEP.darkened(t * 0.35))
		var arrow_y := lerpf(sr.end.y - 24.0, sr.position.y + 24.0, fmod(anim_time * 0.9, 1.0))
		canvas.draw_colored_polygon(PackedVector2Array([
			Vector2(sr.get_center().x, arrow_y - 16.0),
			Vector2(sr.get_center().x - 24.0, arrow_y + 10.0),
			Vector2(sr.get_center().x + 24.0, arrow_y + 10.0),
		]), Color("#4be3ff", 0.85))
	else:
		var sw := sr.size.x / float(steps)
		for i in range(steps):
			var t := float(i) / float(steps)
			var c_mod := (1.0 - t) * 0.35 if z1 > z0 else t * 0.35
			canvas.draw_rect(Rect2(sr.position.x + float(i) * sw + 2.0, sr.position.y + 4.0, sw - 4.0, sr.size.y - 8.0), RAMP_STEP.darkened(c_mod))


static func _draw_special_pad(canvas: CanvasItem, font: Font, pad: Dictionary, anim_time: float) -> void:
	var pr: Rect2 = pad["rect"]
	var lift := sin(anim_time * 5.0) * 4.0
	canvas.draw_rect(pr.grow(6.0), INK)
	canvas.draw_rect(Rect2(pr.position.x, pr.position.y + 10.0, pr.size.x, pr.size.y), SPACE_SIDE)
	canvas.draw_rect(Rect2(pr.position.x, pr.position.y - lift, pr.size.x, pr.size.y), SPACE_TOP)
	canvas.draw_rect(Rect2(pr.position.x + 14.0, pr.position.y + 8.0 - lift, pr.size.x - 28.0, pr.size.y - 28.0), SPACE_HI)
	canvas.draw_rect(Rect2(pr.position.x, pr.position.y - lift, pr.size.x, pr.size.y), INK, false, 4.0)
	_centered_text(canvas, font, pr.get_center() + Vector2(0, 8.0 - lift), "S P A C E  [LEAP CHASM]", 26, INK)


static func _draw_wall(canvas: CanvasItem, wd: Dictionary) -> void:
	var wr: Rect2 = wd["rect"]
	var base_z := float(wd.get("base_z", 0.0))
	var is_high := int(wd.get("kind", MapSchema.WallKind.LOW_WALL)) == MapSchema.WallKind.HIGH_WALL
	var h := 58.0 if is_high else 18.0
	var base_r := Rect2(wr.position.x, wr.position.y - base_z, wr.size.x, wr.size.y)
	var top_r := Rect2(base_r.position.x, base_r.position.y - h, base_r.size.x, base_r.size.y)

	canvas.draw_rect(Rect2(base_r.position + Vector2(6, 10), base_r.size), Color(0, 0, 0, 0.36))
	canvas.draw_rect(base_r, HIGH_WALL_SIDE if is_high else LOW_WALL_SIDE)
	canvas.draw_rect(Rect2(base_r.position.x, top_r.end.y, base_r.size.x, h), HIGH_WALL_SIDE if is_high else LOW_WALL_SIDE)
	canvas.draw_rect(top_r, HIGH_WALL_TOP if is_high else LOW_WALL_TOP)
	canvas.draw_rect(top_r, INK, false, 3.0)
	if is_high:
		canvas.draw_rect(Rect2(top_r.position.x + 8.0, top_r.position.y + 8.0, top_r.size.x - 16.0, 6.0), Color("#6f7eb0"))
	else:
		# 矮障顶部十字机械轴帽（一眼识别“可起跳翻越！”）
		var sc := top_r.get_center()
		canvas.draw_rect(Rect2(sc.x - 14.0, sc.y - 4.0, 28.0, 8.0), Color("#4be3ff"))
		canvas.draw_rect(Rect2(sc.x - 4.0, sc.y - 12.0, 8.0, 24.0), Color("#4be3ff"))


static func _draw_gate(canvas: CanvasItem, font: Font, gd: Dictionary, is_open: bool, timer_left: float) -> void:
	var gr: Rect2 = gd["rect"]
	var top_r := Rect2(gr.position.x, gr.position.y - MapSchema.ELEV_HIGH, gr.size.x, gr.size.y)
	# 门柱
	canvas.draw_rect(Rect2(top_r.position.x - 14.0, top_r.position.y - 26.0, 20.0, top_r.size.y + 26.0), INK)
	canvas.draw_rect(Rect2(top_r.end.x - 6.0, top_r.position.y - 26.0, 20.0, top_r.size.y + 26.0), INK)
	if is_open:
		canvas.draw_rect(top_r, Color(0.30, 0.95, 0.60, 0.22))
		canvas.draw_rect(Rect2(top_r.position.x, top_r.position.y - 22.0, top_r.size.x, 20.0), GATE_GREEN)
		_centered_text(canvas, font, Vector2(top_r.get_center().x, top_r.position.y - 8.0), "GATE OPEN", 12, INK)
		return
	var gate_body := Rect2(top_r.position.x, top_r.position.y - 36.0, top_r.size.x, top_r.size.y + 36.0)
	canvas.draw_rect(gate_body, INK)
	canvas.draw_rect(gate_body.grow(-4.0), Color("#2b3047"))
	var bx := gate_body.position.x + 22.0
	while bx < gate_body.end.x - 18.0:
		canvas.draw_rect(Rect2(bx, gate_body.position.y + 6.0, 12.0, gate_body.size.y - 12.0), Color("#596285"))
		bx += 38.0
	canvas.draw_rect(Rect2(gate_body.position.x, gate_body.position.y, gate_body.size.x, 18.0), GATE_RED)
	_centered_text(canvas, font, gate_body.get_center() + Vector2(0, 8.0), "STEP PAD · %.1fs" % timer_left, 18, CAUTION_YELLOW)


static func _draw_props(
	canvas: CanvasItem,
	font: Font,
	layout: Dictionary,
	anim_time: float,
	springs: Array[Dictionary],
	spikes: Array[Dictionary],
	lock_pads: Array[Dictionary],
	pickups: Array[Dictionary],
	mimic_props: Array[Dictionary] = [],
	player_pos: Vector2 = Vector2(-9999.0, -9999.0)
) -> void:
	var surfaces: Array = layout.get("surfaces", [])
	for spk in spikes:
		var raw_p: Vector2 = spk["pos"]
		var p := raw_p - Vector2(0.0, _sample_z_quick(surfaces, raw_p))
		var rad: float = float(spk["radius"])
		canvas.draw_circle(p, rad * 0.96, Color(0.08, 0.04, 0.08, 0.56))
		for i in range(4):
			var off := Vector2(cos(float(i) * PI * 0.5 + 0.78), sin(float(i) * PI * 0.5 + 0.78)) * (rad * 0.45)
			canvas.draw_colored_polygon(PackedVector2Array([p + off + Vector2(0, -18), p + off + Vector2(7, 4), p + off + Vector2(-7, 4)]), GameConfig.COLOR_SPIKE)

	for sp in springs:
		var raw_p: Vector2 = sp["pos"]
		var p := raw_p - Vector2(0.0, _sample_z_quick(surfaces, raw_p))
		var rad: float = float(sp["radius"])
		var lift := float(sp["bounce"]) * 14.0
		canvas.draw_circle(p + Vector2(0, 6), rad, Color(0.04, 0.03, 0.08, 0.42))
		canvas.draw_circle(p - Vector2(0, lift), rad * 0.90, INK)
		canvas.draw_circle(p - Vector2(0, lift + 4.0), rad * 0.78, GameConfig.COLOR_SPRING)
		_centered_text(canvas, font, p - Vector2(0, lift - 3), "↑", 24, INK)

	for pad in lock_pads:
		var raw_p: Vector2 = pad["pos"]
		var p := raw_p - Vector2(0.0, _sample_z_quick(surfaces, raw_p))
		var active: bool = bool(pad["activated"])
		var rad: float = float(pad["radius"])
		var col := GameConfig.COLOR_LOCK_ACTIVE if active else GameConfig.COLOR_LOCK_IDLE
		var pulse := 1.0 + sin(anim_time * 7.0) * 0.09
		canvas.draw_circle(p, rad * pulse * 1.18, Color(col.r, col.g, col.b, 0.25))
		canvas.draw_circle(p, rad * 0.85, INK)
		canvas.draw_circle(p, rad * 0.72, col)
		_centered_text(canvas, font, p + Vector2(0, 6), "OPEN" if active else "KEY", 14, INK)

	for pk in pickups:
		if bool(pk["taken"]):
			continue
		var raw_p: Vector2 = pk["pos"]
		var p := raw_p - Vector2(0.0, _sample_z_quick(surfaces, raw_p))
		var bob := sin(float(pk["phase"])) * 5.0
		var is_w: bool = str(pk.get("kind", "item")) == "weapon"
		var col := GameConfig.get_weapon_color(int(pk["weapon"])) if is_w else GameConfig.get_item_color(int(pk["item"]))
		var tag := str(MapCatalog.WEAPON_TAGS.get(int(pk["weapon"]), "?")) if is_w else GameConfig.get_item_name(int(pk["item"])).left(1)
		canvas.draw_circle(p + Vector2(0, 10), 16.0, Color(0.03, 0.02, 0.06, 0.40))
		canvas.draw_circle(p + Vector2(0, -12 + bob), 24.0, Color(col.r, col.g, col.b, 0.28))
		canvas.draw_rect(Rect2(p.x - 15, p.y - 27 + bob, 30, 30), INK)
		canvas.draw_rect(Rect2(p.x - 12, p.y - 24 + bob, 24, 24), col)
		_centered_text(canvas, font, p + Vector2(0, -5 + bob), tag, 17, INK)


static func _draw_doors(
	canvas: CanvasItem,
	font: Font,
	doors: Array[Dictionary],
	doors_unlocked: bool,
	door_open_anim: float,
	unlock_timer: float,
	anim_time: float
) -> void:
	for gate in doors:
		var raw_p: Vector2 = gate["pos"]
		var z_val := float(gate.get("z", MapSchema.ELEV_HIGH))
		var pos := raw_p - Vector2(0.0, z_val)
		var meta := GameConfig.get_door_meta(int(gate["type"]))
		var col: Color = meta["color"]
		var badge: String = str(gate.get("badge", ""))
		var w := 148.0
		var h := 102.0
		var frame := Rect2(pos.x - w * 0.5, pos.y - h * 0.62, w, h)

		var mat_r := Rect2(pos.x - 62.0, pos.y + h * 0.34, 124.0, 26.0)
		canvas.draw_rect(mat_r, Color(col.r, col.g, col.b, 0.34 if doors_unlocked else 0.12))
		if doors_unlocked:
			var arrow_y := mat_r.get_center().y - absf(sin(anim_time * 6.0)) * 5.0
			canvas.draw_colored_polygon(PackedVector2Array([
				Vector2(pos.x, arrow_y - 8.0),
				Vector2(pos.x - 14.0, arrow_y + 6.0),
				Vector2(pos.x + 14.0, arrow_y + 6.0),
			]), col)

		canvas.draw_rect(Rect2(frame.position + Vector2(6, 10), frame.size), Color(0, 0, 0, 0.42))
		canvas.draw_rect(frame.grow(4.0), INK)
		canvas.draw_rect(frame, Color("#5f6b94"))
		canvas.draw_rect(Rect2(frame.position.x, frame.position.y, 18.0, frame.size.y), Color("#9fb0e0").darkened(0.18))
		canvas.draw_rect(Rect2(frame.end.x - 18.0, frame.position.y, 18.0, frame.size.y), Color("#9fb0e0").darkened(0.32))
		canvas.draw_rect(Rect2(frame.position.x - 6.0, frame.position.y - 16.0, frame.size.x + 12.0, 26.0), INK)
		canvas.draw_rect(Rect2(frame.position.x - 2.0, frame.position.y - 12.0, frame.size.x + 4.0, 18.0), col if doors_unlocked else Color("#4a5170"))
		_centered_text(canvas, font, Vector2(pos.x, frame.position.y + 1.0), str(meta["label"]), 13, INK if doors_unlocked else Color("#e6ecff"))

		var hole := Rect2(frame.position.x + 18.0, frame.position.y + 14.0, frame.size.x - 36.0, frame.size.y - 16.0)
		canvas.draw_rect(hole, Color("#0a0c16"))
		if door_open_anim > 0.08:
			var pulse := 0.72 + absf(sin(anim_time * 5.0 + pos.x * 0.01)) * 0.28
			canvas.draw_rect(hole.grow(-4.0), Color(col.r * 0.35, col.g * 0.35, col.b * 0.35, door_open_anim))
			canvas.draw_rect(hole.grow(-16.0), Color(col.r, col.g, col.b, 0.55 * door_open_anim * pulse))
			canvas.draw_rect(hole.grow(-28.0), Color(1.0, 1.0, 1.0, 0.55 * door_open_anim))

		var bars_h := hole.size.y * (1.0 - door_open_anim)
		if bars_h > 4.0:
			var grate := Rect2(hole.position.x, hole.position.y, hole.size.x, bars_h)
			canvas.draw_rect(grate, Color("#2a2f47"))
			for i in range(4):
				var bx := grate.position.x + 16.0 + float(i) * 26.0
				canvas.draw_rect(Rect2(bx, grate.position.y, 8.0, grate.size.y), Color("#596285"))
			canvas.draw_rect(Rect2(grate.position.x, grate.end.y - 8.0, grate.size.x, 8.0), Color("#737fa8"))
			_centered_text(canvas, font, grate.get_center() + Vector2(0, 5.0), "OPEN!" if doors_unlocked else "LOCKED", 14, GATE_GREEN if doors_unlocked else Color("#ffe380"))
		else:
			_centered_text(canvas, font, hole.get_center() + Vector2(0, 5.0), str(meta["sub"]), 12, INK)

		_centered_text(canvas, font, Vector2(pos.x, frame.end.y + 14.0), badge, 10, Color("#dbe2ff", 0.72))


static func _draw_mimic_props(canvas: CanvasItem, font: Font, props: Array[Dictionary], anim_time: float, player_pos: Vector2) -> void:
	var pulse := 0.55 + absf(sin(anim_time * 4.5)) * 0.45
	for mp in props:
		var pd: Dictionary = mp
		var raw_p: Vector2 = pd["pos"]
		var z_val := float(pd.get("z", 0.0))
		var p := raw_p - Vector2(0.0, z_val)
		var sz: Vector2 = pd.get("size", Vector2(60.0, 52.0))
		var col: Color = pd.get("color", Color("#ff9e3d"))
		var shape := str(pd.get("shape", "keycap"))
		var r := Rect2(p - sz * 0.5, sz)
		var near := player_pos.distance_to(raw_p) <= GameConfig.MIMIC_ATTACH_RADIUS + 85.0
		# 柔和脉冲描边，靠近时变亮白金提示按 RMB / SHIFT / F 立刻附着伪装！
		var rim_col := Color("#ffd859") if near else col
		canvas.draw_rect(r.grow(7.0 if near else 5.0), Color(rim_col.r, rim_col.g, rim_col.b, 0.90 if near else 0.35 * pulse), false, 3.0 if near else 2.0)
		canvas.draw_rect(Rect2(r.position + Vector2(4, 8), r.size), Color(0, 0, 0, 0.38))
		canvas.draw_rect(r.grow(2.0), INK)
		canvas.draw_rect(r, col.darkened(0.32))
		var face := Rect2(r.position.x + 6.0, r.position.y + 4.0, r.size.x - 12.0, r.size.y - 16.0)
		canvas.draw_rect(face, col)
		canvas.draw_rect(face, Color(1, 1, 1, 0.35), false, 2.0)
		if shape == "switch":
			var sc := face.get_center()
			canvas.draw_rect(Rect2(sc.x - 12.0, sc.y - 4.0, 24.0, 8.0), INK)
			canvas.draw_rect(Rect2(sc.x - 4.0, sc.y - 10.0, 8.0, 20.0), INK)
			canvas.draw_rect(Rect2(sc.x - 10.0, sc.y - 2.0, 20.0, 4.0), Color.WHITE)
			canvas.draw_rect(Rect2(sc.x - 2.0, sc.y - 8.0, 4.0, 16.0), Color.WHITE)
		else:
			var sc := face.get_center()
			canvas.draw_rect(Rect2(sc.x - 8.0, sc.y - 6.0, 16.0, 12.0), Color(1, 1, 1, 0.28))
			canvas.draw_rect(Rect2(sc.x - 8.0, sc.y - 6.0, 16.0, 12.0), INK, false, 1.5)
			canvas.draw_rect(Rect2(sc.x - 3.0, sc.y - 2.0, 2.0, 4.0), INK)
			canvas.draw_rect(Rect2(sc.x + 1.0, sc.y - 2.0, 2.0, 4.0), INK)
		# 头顶紧凑交互气泡（让玩家 1 秒看懂“冲刺/右键撞我就能变色伪装！”）
		var tip_y := r.position.y - 18.0 - (sin(anim_time * 6.0) * 2.5 if near else 0.0)
		var tag := "[RMB/SHIFT] BLEND" if near else "RMB / SHIFT"
		var tw := 116.0 if near else 80.0
		var badge := Rect2(p.x - tw * 0.5, tip_y - 11.0, tw, 19.0)
		canvas.draw_rect(badge, INK)
		canvas.draw_rect(badge.grow(-1.5), Color("#ffd859") if near else Color("#22263f"))
		_centered_text(canvas, font, Vector2(p.x, tip_y + 2.0), tag, 9, INK if near else Color("#dce6ff"))


static func _sample_z_quick(surfaces: Array, pos: Vector2) -> float:
	for i in range(surfaces.size() - 1, -1, -1):
		var sd: Dictionary = surfaces[i]
		if (sd["rect"] as Rect2).has_point(pos):
			return maxf(0.0, float(sd.get("z", 0.0)))
	return 0.0


static func _centered_text(canvas: CanvasItem, font: Font, center: Vector2, text: String, size: int, color: Color) -> void:
	if font == null:
		return
	var text_size := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size)
	canvas.draw_string(font, center - Vector2(text_size.x * 0.5, 0.0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)
