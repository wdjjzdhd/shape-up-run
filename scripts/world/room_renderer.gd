class_name RoomRenderer
extends RefCounted

## 非平面地图统一 3/4 斜俯视像素风渲染器（5 主题专属色板 + 特色地貌机关 + 同源融墙色）。
## 严格读取 MapSchema 布局、env_zones 与实时闸门状态，保证视觉与 WorldPhysics / HUD 100% 同源对齐。

const INK := Color("#100e1c")
const GATE_RED := Color("#ff4769")
const GATE_GREEN := Color("#4ef29b")
const GATE_BODY := Color("#2b3047")
const CAUTION_YELLOW := Color("#ffd859")
const SPACE_TOP := Color("#ffbf3f")
const SPACE_HI := Color("#ffe066")
const SPACE_SIDE := Color("#b56718")

# 各主题基础地貌配色表（低层、高层、断崖、斜坡、深坑、默认高/矮墙、边框）
const THEME_PALETTES := {
	MapCatalog.ThemeId.KEYBOARD: {
		"bg_void": Color("#171a2b"),
		"frame": Color("#b5bdd1"),
		"low_a": Color("#2c3452"),
		"low_b": Color("#252c46"),
		"high_a": Color("#455078"),
		"high_b": Color("#3b4569"),
		"cliff": Color("#1e2338"),
		"trim": Color("#6b79a8"),
		"pit": Color("#080712"),
		"pit_fx": Color("#1c3a40"),
		"pit_label": "CHASM · PIT KO!",
		"ramp_base": Color("#55628f"),
		"ramp_step": Color("#7d8dc4"),
		"hw_top": Color("#3a4361"),
		"hw_side": Color("#1d2236"),
		"lw_top": Color("#dce1ec"),
		"lw_side": Color("#8894ad"),
		"door_pillar": Color("#5f6b94"),
		"door_trim": Color("#9fb0e0"),
	},
	MapCatalog.ThemeId.MAZE: {
		"bg_void": Color("#161524"),
		"frame": Color("#5a6799"),
		"low_a": Color("#3b3145"),
		"low_b": Color("#32293b"),
		"high_a": Color("#304366"),
		"high_b": Color("#273754"),
		"cliff": Color("#1c1c30"),
		"trim": Color("#6f84c2"),
		"pit": Color("#0d0814"),
		"pit_fx": Color("#472038"),
		"pit_label": "CRYPT · PIT KO!",
		"ramp_base": Color("#5a3245"),
		"ramp_step": Color("#8c4a63"),
		"hw_top": Color("#6376ad"),   # 高饱和蓝紫石墙 → 彩虹 hue 融墙！
		"hw_side": Color("#3d4e85"),
		"lw_top": Color("#7589cc"),
		"lw_side": Color("#44538a"),
		"door_pillar": Color("#5a6799"),
		"door_trim": Color("#96a9e0"),
	},
	MapCatalog.ThemeId.TOILET: {
		"bg_void": Color("#162630"),
		"frame": Color("#f4f8ff"),
		"low_a": Color("#e4effa"),
		"low_b": Color("#d5e5f5"),
		"high_a": Color("#f5f9ff"),
		"high_b": Color("#e6f0fc"),
		"cliff": Color("#8aa4bf"),
		"trim": Color("#6ec2f0"),
		"pit": Color("#0c2440"),
		"pit_fx": Color("#2ca2e0"),
		"pit_label": "DRAIN · FLUSH KO!",
		"ramp_base": Color("#c8d7eb"),
		"ramp_step": Color("#edf4ff"),
		"hw_top": Color("#eef4fc"),   # 瓷白高墙 → 明暗 value 融墙！
		"hw_side": Color("#b6c6db"),
		"lw_top": Color("#f7f9ff"),
		"lw_side": Color("#c7d2e6"),
		"door_pillar": Color("#9fb4c7"),
		"door_trim": Color("#e3f0fa"),
	},
	MapCatalog.ThemeId.BATHTUB: {
		"bg_void": Color("#142f36"),
		"frame": Color("#f7fbff"),
		"low_a": Color("#6ed4e8"),
		"low_b": Color("#5bc3d9"),
		"high_a": Color("#ba7e4e"),
		"high_b": Color("#a36b3f"),
		"cliff": Color("#6e4424"),
		"trim": Color("#f2c17e"),
		"pit": Color("#0f2c3d"),
		"pit_fx": Color("#3896ad"),
		"pit_label": "DRAIN · PIT KO!",
		"ramp_base": Color("#b37846"),
		"ramp_step": Color("#db9e67"),
		"hw_top": Color("#ff9cb8"),   # 高饱和粉红香皂墙 → 彩虹 hue 融墙！
		"hw_side": Color("#db6e8f"),
		"lw_top": Color("#ffb3c9"),
		"lw_side": Color("#d47492"),
		"door_pillar": Color("#a86f44"),
		"door_trim": Color("#d9a273"),
	},
	MapCatalog.ThemeId.CLOCK: {
		"bg_void": Color("#1b142e"),
		"frame": Color("#d49e35"),
		"low_a": Color("#e8dfcc"),
		"low_b": Color("#d9ceb6"),
		"high_a": Color("#f5edd8"),
		"high_b": Color("#ebe0c5"),
		"cliff": Color("#75521d"),
		"trim": Color("#ffd859"),
		"pit": Color("#140d21"),
		"pit_fx": Color("#523a1d"),
		"pit_label": "SHAFT · PIT KO!",
		"ramp_base": Color("#ba8d36"),
		"ramp_step": Color("#e6b953"),
		"hw_top": Color("#e8b43c"),   # 高饱和黄铜齿轮墙 → 彩虹 hue 融墙！
		"hw_side": Color("#bd8822"),
		"lw_top": Color("#f2c652"),
		"lw_side": Color("#b8861f"),
		"door_pillar": Color("#b8892c"),
		"door_trim": Color("#f0c969"),
	},
}


static func get_palette(theme_id: int) -> Dictionary:
	return THEME_PALETTES.get(theme_id, THEME_PALETTES[MapCatalog.ThemeId.KEYBOARD])


## 返回与墙体渲染 100% 同源的融墙目标色（彩色主题墙走 hue 滑轨，灰白/深暗墙走 value 滑轨）。
static func get_wall_meld_color(wd: Dictionary, hit_normal: Vector2 = Vector2.DOWN, theme_id: int = MapCatalog.ThemeId.KEYBOARD) -> Color:
	if not wd.has("kind"):
		return GATE_BODY
	var style := str(wd.get("style", ""))
	var is_high := int(wd.get("kind", MapSchema.WallKind.LOW_WALL)) == MapSchema.WallKind.HIGH_WALL
	match style:
		"manor_stone":
			return Color("#3d4e85") if (is_high and hit_normal.y > 0.5) else (Color("#6376ad") if is_high else Color("#7589cc"))
		"toilet_porcelain":
			return Color("#b6c6db") if hit_normal.y > 0.5 else Color("#eef4fc")
		"toilet_roll":
			return Color("#f7f9ff")
		"bath_soap":
			return Color("#db6e8f") if (is_high and hit_normal.y > 0.5) else (Color("#ff9cb8") if is_high else Color("#ffb3c9"))
		"bath_wood":
			return Color("#8f5a30") if hit_normal.y > 0.5 else Color("#c98850")
		"clock_gear":
			return Color("#bd8822") if (is_high and hit_normal.y > 0.5) else (Color("#e8b43c") if is_high else Color("#f2c652"))
		"clock_brass":
			return Color("#996e1c") if hit_normal.y > 0.5 else Color("#d9a234")
	var pal := get_palette(theme_id)
	if is_high:
		return (pal["hw_side"] if hit_normal.y > 0.5 else pal["hw_top"]) as Color
	return pal["lw_top"] as Color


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
	springs: Array[Dictionary],
	spikes: Array[Dictionary],
	lock_pads: Array[Dictionary],
	pickups: Array[Dictionary],
	env_state: Dictionary = {}
) -> void:
	var theme_id: int = int(layout.get("theme_id", MapCatalog.ThemeId.KEYBOARD))
	var pal := get_palette(theme_id)
	var br: Rect2 = layout.get("bounds_rect", GameConfig.ROOM_RECT)
	var bg_area := br.grow(GameConfig.WORLD_BG_MARGIN)
	canvas.draw_rect(bg_area, pal["bg_void"] as Color)

	_draw_outer_shell(canvas, font, theme_id, pal, br, anim_time)

	# 1. 绘制地板层、传送带（在斜坡之下避免压边）、高台断崖立体厚度、深渊 PIT 与线性斜坡 SLOPE
	var surfaces: Array = layout.get("surfaces", [])
	for sf in surfaces:
		var sd: Dictionary = sf
		if int(sd["kind"]) == MapSchema.SurfaceKind.FLOOR:
			_draw_floor_surface(canvas, font, theme_id, pal, sd, sd["rect"] as Rect2, anim_time)
	_draw_theme_env_zones(canvas, font, layout, surfaces, anim_time, env_state, true)
	for sf in surfaces:
		var sd: Dictionary = sf
		var kind: int = int(sd["kind"])
		var sr: Rect2 = sd["rect"]
		if kind == MapSchema.SurfaceKind.PIT:
			_draw_pit_surface(canvas, font, theme_id, pal, sr, anim_time, env_state)
		elif kind == MapSchema.SurfaceKind.SLOPE:
			_draw_slope_surface(canvas, pal, sd, sr, anim_time)

	# 1.5 主题专属动态机关层（旋涡水纹、冲水键、蒸汽喷泉、橡皮鸭、表盘指针）
	_draw_theme_env_zones(canvas, font, layout, surfaces, anim_time, env_state, false)

	# 2. 专属踏板（SPACEBAR 等）
	var pads: Array = layout.get("special_pads", [])
	for pad in pads:
		_draw_special_pad(canvas, font, pad as Dictionary, surfaces, anim_time)

	# 3. 双区单向内闸导引电路导管 + 5 主题专属开闸机关
	var gates: Array = layout.get("gates", [])
	for gt in gates:
		var gd: Dictionary = gt
		var gid := str(gd["id"])
		var is_open := bool(open_gates.get(gid, false))
		var g_rect: Rect2 = gd["rect"]
		var pp: Vector2 = gd["pad_pos"]
		var pad_z := _sample_z_quick(surfaces, pp)
		var pv := pp - Vector2(0.0, pad_z)
		var g_center := g_rect.get_center() - Vector2(0.0, MapSchema.ELEV_HIGH)
		var pr: float = float(gd.get("pad_radius", 42.0))
		var max_t: float = maxf(0.1, float(gd.get("auto_open_time", 9.0)))
		var left_t: float = maxf(0.0, float(gate_timers.get(gid, 0.0)))
		_draw_themed_conduit(canvas, theme_id, pv, g_center, is_open, anim_time)
		_draw_themed_gate_switch(canvas, font, theme_id, pv, pr, is_open, left_t, max_t, anim_time)

	# 4. 弹簧、地刺、锁板与奖励球（抬高至各自所在平面高度）
	_draw_props(canvas, font, theme_id, layout, anim_time, springs, spikes, lock_pads, pickups, env_state)

	# 5. 高墙与矮障（按主题/style 渲染）
	var walls: Array = layout.get("walls", [])
	for wd in walls:
		_draw_wall(canvas, theme_id, pal, wd as Dictionary, anim_time)

	# 6. 内闸立体闸门本体（5 主题专属材质与灯带进度条，告别统一铁栅栏和 STEP PAD 丑字！）
	for gt in gates:
		var gd: Dictionary = gt
		var gid := str(gd["id"])
		var max_t := maxf(0.1, float(gd.get("auto_open_time", 9.0)))
		var left_t := maxf(0.0, float(gate_timers.get(gid, 0.0)))
		_draw_gate(canvas, font, theme_id, gd, bool(open_gates.get(gid, false)), left_t, max_t, anim_time)

	# 7. Zone B 出口 2.5D 立体铁闸传送门
	_draw_doors(canvas, font, pal, doors, doors_unlocked, door_open_anim, anim_time)


static func _draw_outer_shell(canvas: CanvasItem, font: Font, theme_id: int, pal: Dictionary, br: Rect2, anim_time: float) -> void:
	canvas.draw_rect(br.grow(30.0), Color(0.03, 0.04, 0.08, 0.55))
	canvas.draw_rect(br.grow(20.0), INK)
	canvas.draw_rect(br.grow(10.0), pal["frame"] as Color)
	canvas.draw_rect(br, pal["low_b"] as Color)

	match theme_id:
		MapCatalog.ThemeId.KEYBOARD:
			var cord_pts := PackedVector2Array([
				Vector2(br.get_center().x, br.position.y - 16.0),
				Vector2(br.get_center().x - 36.0, br.position.y - 72.0),
				Vector2(br.get_center().x + 44.0, br.position.y - 128.0),
				Vector2(br.get_center().x - 18.0, br.position.y - 196.0),
			])
			canvas.draw_polyline(cord_pts, INK, 24.0, true)
			canvas.draw_polyline(cord_pts, Color("#495270"), 12.0, true)
		MapCatalog.ThemeId.MAZE:
			# 宅邸四角暖黄壁灯
			for lp in [
				Vector2(br.position.x + 76, br.position.y + 76),
				Vector2(br.end.x - 76, br.position.y + 76),
				Vector2(br.position.x + 76, br.end.y - 76),
				Vector2(br.end.x - 76, br.end.y - 76),
			]:
				var gr := 96.0 + sin(anim_time * 4.0 + lp.x) * 8.0
				canvas.draw_circle(lp, gr, Color(1.0, 0.78, 0.34, 0.14))
				canvas.draw_circle(lp, 14.0, INK)
				canvas.draw_circle(lp, 8.0, Color("#ffd15c"))
		MapCatalog.ThemeId.TOILET:
			# 北部巨型瓷水箱背框
			var cx := br.get_center().x
			canvas.draw_rect(Rect2(cx - 420.0, br.position.y - 52.0, 840.0, 56.0), INK)
			canvas.draw_rect(Rect2(cx - 410.0, br.position.y - 44.0, 820.0, 42.0), Color("#eef5ff"))
			_centered_text(canvas, font, Vector2(cx, br.position.y - 18.0), "CISTERN", 16, Color("#567494", 0.75))
		MapCatalog.ThemeId.BATHTUB:
			# 顶部镀铬大水龙头
			var cx := br.get_center().x
			canvas.draw_rect(Rect2(cx - 56.0, br.position.y - 62.0, 112.0, 68.0), INK)
			canvas.draw_rect(Rect2(cx - 44.0, br.position.y - 50.0, 88.0, 48.0), Color("#c6d6e6"))
		MapCatalog.ThemeId.CLOCK:
			# 大圆形怀表表圈 + 罗马数字刻度 + 顶部黄铜表冠（r=820 完整收纳于表盘框内）
			var cc := br.get_center()
			canvas.draw_rect(Rect2(cc.x - 64.0, br.position.y - 76.0, 128.0, 74.0), INK)
			canvas.draw_rect(Rect2(cc.x - 50.0, br.position.y - 62.0, 100.0, 50.0), Color("#e8b948"))
			canvas.draw_arc(cc, 820.0, 0.0, TAU, 72, INK, 24.0)
			canvas.draw_arc(cc, 820.0, 0.0, TAU, 72, Color("#d49e35"), 14.0)
			canvas.draw_arc(cc, 756.0, 0.0, TAU, 72, Color("#8a6829", 0.55), 5.0)
			var labels := {0: "III", 3: "VI", 6: "IX", 9: "XII"}
			for i in range(12):
				var a := float(i) * TAU / 12.0
				var p1 := cc + Vector2.from_angle(a) * 704.0
				var p2 := cc + Vector2.from_angle(a) * 752.0
				canvas.draw_line(p1, p2, Color("#332619", 0.65), 10.0 if i % 3 == 0 else 5.0)
				if labels.has(i):
					_centered_text(canvas, font, cc + Vector2.from_angle(a) * 668.0 + Vector2(0, 8), str(labels[i]), 28, Color("#332619", 0.76))


static func _draw_floor_surface(canvas: CanvasItem, font: Font, theme_id: int, pal: Dictionary, sd: Dictionary, sr: Rect2, anim_time: float) -> void:
	var z_val := float(sd.get("z", 0.0))
	var lift := z_val
	var top_r := Rect2(sr.position.x, sr.position.y - lift, sr.size.x, sr.size.y)
	var style := str(sd.get("style", ""))
	var slippery := bool(sd.get("slippery", false))

	if z_val > 1.0:
		canvas.draw_rect(Rect2(sr.position.x, sr.end.y, sr.size.x, 14.0), Color(0, 0, 0, 0.42))
		canvas.draw_rect(Rect2(sr.position.x, sr.end.y - lift, sr.size.x, lift), pal["cliff"] as Color)
		canvas.draw_rect(Rect2(sr.position.x, sr.end.y - 4.0, sr.size.x, 4.0), INK)

	var col_b := (pal["high_b"] if z_val > 1.0 else pal["low_b"]) as Color
	var col_a := (pal["high_a"] if z_val > 1.0 else pal["low_a"]) as Color
	if theme_id == MapCatalog.ThemeId.BATHTUB:
		if slippery:
			col_b = Color("#58c6dc")
			col_a = Color("#74dcf0")
		else:
			col_b = Color("#9e6b43") if z_val < 1.0 else Color("#b87b4b")
			col_a = Color("#b0784c") if z_val < 1.0 else Color("#c98956")
	elif style == "carpet" or style == "sanctum":
		col_b = Color("#4a2538")
		col_a = Color("#5c2e46")

	canvas.draw_rect(top_r, col_b)
	var tile := 96.0
	var cols := int(ceil(top_r.size.x / tile))
	var rows := int(ceil(top_r.size.y / tile))
	if theme_id == MapCatalog.ThemeId.BATHTUB and not slippery:
		# 木栈道横板缝
		var py := top_r.position.y + 42.0
		while py < top_r.end.y:
			canvas.draw_line(Vector2(top_r.position.x, py), Vector2(top_r.end.x, py), Color("#6b4426", 0.6), 3.0)
			py += 54.0
	else:
		for row in range(rows):
			for col in range(cols):
				if (row + col) % 2 == 0:
					var tx := top_r.position.x + float(col) * tile
					var ty := top_r.position.y + float(row) * tile
					canvas.draw_rect(Rect2(tx, ty, minf(tile, top_r.end.x - tx), minf(tile, top_r.end.y - ty)), col_a)

	if theme_id == MapCatalog.ThemeId.BATHTUB and slippery:
		# 飘动肥皂泡光泽提示“打滑水面”
		for i in range(6):
			var px := top_r.position.x + fmod(float(i) * 347.0 + anim_time * 18.0, maxf(top_r.size.x - 40.0, 40.0)) + 20.0
			var py := top_r.position.y + fmod(float(i) * 193.0, maxf(top_r.size.y - 40.0, 40.0)) + 20.0
			canvas.draw_circle(Vector2(px, py), 14.0 + float(i % 3) * 6.0, Color(1.0, 1.0, 1.0, 0.34))

	if theme_id == MapCatalog.ThemeId.MAZE and z_val < 1.0:
		# 宅邸南厅引路暖红地毯中线
		var cx := top_r.get_center().x
		canvas.draw_rect(Rect2(cx - 88.0, top_r.position.y, 176.0, top_r.size.y), Color(0.82, 0.24, 0.36, 0.20))

	if z_val > 1.0:
		canvas.draw_rect(top_r, pal["trim"] as Color, false, 3.0)
	var lbl := str(sd.get("label", ""))
	if not lbl.is_empty():
		var txt_col := Color("#1f2a44", 0.36) if theme_id in [MapCatalog.ThemeId.TOILET, MapCatalog.ThemeId.CLOCK] else Color("#c7d6ff", 0.34 if z_val > 1.0 else 0.28)
		_centered_text(canvas, font, top_r.get_center() + Vector2(0.0, top_r.size.y * 0.28), lbl, 18, txt_col)


static func _draw_pit_surface(canvas: CanvasItem, font: Font, theme_id: int, pal: Dictionary, sr: Rect2, anim_time: float, env_state: Dictionary) -> void:
	# 1. 外缘厚实切面边框 + 3/4 凹陷内壁（彻底告别廉价黄黑胶带矩形框和常驻大字！）
	var rim_col := Color("#5b6582")
	var wall_col := Color("#1f2538")
	match theme_id:
		MapCatalog.ThemeId.MAZE:
			rim_col = Color("#6b627d")
			wall_col = Color("#282136")
		MapCatalog.ThemeId.TOILET:
			rim_col = Color("#dbe9f7")
			wall_col = Color("#2a5d8a")
		MapCatalog.ThemeId.BATHTUB:
			rim_col = Color("#cbe4eb")
			wall_col = Color("#1e5b6e")
		MapCatalog.ThemeId.CLOCK:
			rim_col = Color("#b8892c")
			wall_col = Color("#3b2814")

	canvas.draw_rect(sr.grow(3.0), INK)
	canvas.draw_rect(sr, rim_col)
	var inner := sr.grow(-5.0)
	if inner.size.x < 8.0 or inner.size.y < 8.0:
		canvas.draw_rect(sr, pal["pit"] as Color)
		return
	canvas.draw_rect(inner, pal["pit"] as Color)

	# 2. 北侧凹陷断崖内壁厚度 + 左右暗化投影（建立真“掉下去很深”的 2.5D 纵深感）
	var wall_h := clampf(inner.size.y * 0.22, 16.0, 28.0)
	canvas.draw_rect(Rect2(inner.position.x, inner.position.y, inner.size.x, wall_h), wall_col)
	canvas.draw_rect(Rect2(inner.position.x, inner.position.y + wall_h - 3.0, inner.size.x, 3.0), INK)
	canvas.draw_rect(Rect2(inner.position.x, inner.position.y + wall_h, inner.size.x, 10.0), Color(0, 0, 0, 0.42))
	canvas.draw_rect(Rect2(inner.position.x, inner.position.y, 10.0, inner.size.y), Color(0, 0, 0, 0.28))
	canvas.draw_rect(Rect2(inner.end.x - 10.0, inner.position.y, 10.0, inner.size.y), Color(0, 0, 0, 0.28))

	# 3. 主题专属井底像素细节
	var well := Rect2(inner.position.x, inner.position.y + wall_h, inner.size.x, inner.size.y - wall_h)
	match theme_id:
		MapCatalog.ThemeId.KEYBOARD:
			# 凹陷 PCB 暗翠电路主板 + 金色焊盘过孔 + 金属插槽齿
			canvas.draw_rect(well, Color("#0a191c"))
			canvas.draw_rect(well.grow(-6.0), Color("#071114"))
			var x := well.position.x + 28.0
			var idx := 0
			while x < well.end.x - 20.0:
				canvas.draw_line(Vector2(x, inner.position.y + 4.0), Vector2(x, inner.position.y + wall_h - 6.0), Color("#7a8aa8", 0.55), 4.0)
				var bend_y := well.position.y + well.size.y * (0.34 if idx % 2 == 0 else 0.66)
				canvas.draw_line(Vector2(x, well.position.y + 4.0), Vector2(x, bend_y), Color("#1e5954", 0.85), 3.0)
				if x + 28.0 < well.end.x - 12.0:
					canvas.draw_line(Vector2(x, bend_y), Vector2(x + 28.0, bend_y), Color("#1e5954", 0.72), 3.0)
				canvas.draw_circle(Vector2(x, bend_y), 5.0, INK)
				canvas.draw_circle(Vector2(x, bend_y), 3.2, Color("#d4a448", 0.88))
				x += 64.0
				idx += 1
		MapCatalog.ThemeId.MAZE:
			# 砌石墓井：砖缝 + 暗紫石阶递减 + 幽绿/幽蓝微弱鬼火
			var bx := inner.position.x + 28.0
			while bx < inner.end.x - 10.0:
				canvas.draw_line(Vector2(bx, inner.position.y), Vector2(bx, inner.position.y + wall_h), Color("#14101f", 0.7), 2.0)
				bx += 36.0
			canvas.draw_rect(well.grow(-10.0), Color("#08050d"))
			var wisp_count := maxi(1, int(well.size.x / 180.0))
			for i in range(wisp_count):
				var wx := well.position.x + (float(i) + 0.5) * (well.size.x / float(wisp_count))
				var wy := well.get_center().y + sin(anim_time * 2.2 + float(i) * 1.9) * minf(12.0, well.size.y * 0.18)
				var alpha := 0.22 + absf(sin(anim_time * 2.8 + float(i))) * 0.16
				canvas.draw_circle(Vector2(wx, wy), 16.0, Color("#62d9b6", alpha * 0.45))
				canvas.draw_circle(Vector2(wx, wy), 5.0, Color("#9effe4", alpha))
		MapCatalog.ThemeId.TOILET:
			# 深海蓝多层旋涡排水池 + 流畅旋转白沫水弧
			canvas.draw_rect(well, Color("#103b66"))
			canvas.draw_rect(well.grow(-14.0), Color("#0a284a"))
			var flush_state := int(env_state.get("flush_state", 0))
			var spin := anim_time * (9.0 if flush_state == 2 else (4.2 if flush_state == 1 else 2.4))
			var pc := well.get_center()
			var base_r := minf(well.size.x, well.size.y) * 0.44
			for ring in range(3):
				var rr := maxf(20.0, base_r - float(ring) * maxf(18.0, base_r * 0.28))
				for i in range(6):
					var a := spin * (1.2 - float(ring) * 0.25) + TAU * float(i) / 6.0 + float(ring) * 0.4
					canvas.draw_arc(pc, rr, a, a + 0.85, 10, Color("#dff9ff", 0.88 if flush_state == 2 else 0.52), 6.0 if flush_state == 2 else 3.5)
			if flush_state == 2 and sr.size.x >= 400.0:
				_centered_text(canvas, font, pc + Vector2(0, 6.0), "FLUSH!", 22, Color("#fff7a8", 0.82))
		MapCatalog.ThemeId.BATHTUB:
			# 浴缸排水槽：暗青深水 + 金属滤网竖格栅
			canvas.draw_rect(well, Color("#0e3345"))
			var gx := well.position.x + 18.0
			while gx < well.end.x - 10.0:
				canvas.draw_rect(Rect2(gx, well.position.y + 6.0, 6.0, maxf(well.size.y - 12.0, 6.0)), Color("#6d9cb0", 0.42))
				gx += 26.0
			canvas.draw_circle(well.get_center() + Vector2(sin(anim_time * 1.4) * 14.0, 0), minf(12.0, well.size.y * 0.14), Color(1, 1, 1, 0.28))
		MapCatalog.ThemeId.CLOCK:
			# 铆钉黄铜竖井：四角小铆钉 + 井底暗金缓转咬合齿轮！
			canvas.draw_rect(well, Color("#170f0c"))
			canvas.draw_rect(well.grow(-10.0), Color("#0e090a"))
			var gear_r := clampf(minf(well.size.x, well.size.y) * 0.34, 24.0, 56.0)
			_draw_gear(canvas, well.get_center(), gear_r, 8, anim_time * 0.65, Color("#6b4f20"), Color("#291b0c"))
			if well.size.x >= 240.0:
				_draw_gear(canvas, well.get_center() + Vector2(gear_r * 1.45, 8.0), gear_r * 0.68, 6, -anim_time * 0.95, Color("#57401a"), Color("#21160a"))
			for rv in [
				sr.position + Vector2(3, 3),
				Vector2(sr.end.x - 3, sr.position.y + 3),
				Vector2(sr.position.x + 3, sr.end.y - 3),
				sr.end - Vector2(3, 3),
			]:
				canvas.draw_circle(rv, 2.5, INK)
		_:
			canvas.draw_rect(well.grow(-8.0), Color("#080712"))
	canvas.draw_rect(inner, INK, false, 2.0)


static func _draw_slope_surface(canvas: CanvasItem, pal: Dictionary, sd: Dictionary, sr: Rect2, anim_time: float) -> void:
	var axis := str(sd.get("slope_axis", "y"))
	var z0 := float(sd.get("z_start", 0.0))
	var z1 := float(sd.get("z_end", 0.0))
	var r_base := pal["ramp_base"] as Color
	var r_step := pal["ramp_step"] as Color
	canvas.draw_rect(sr, r_base)
	canvas.draw_rect(sr, INK, false, 3.0)
	var steps := 6
	if axis == "y":
		var sh := sr.size.y / float(steps)
		for i in range(steps):
			var t := float(i) / float(steps)
			var elev := lerpf(z0, z1, t)
			var sy := sr.position.y + float(i) * sh - elev * 0.45
			canvas.draw_rect(Rect2(sr.position.x + 6.0, sy, sr.size.x - 12.0, sh - 4.0), r_step.darkened(t * 0.28))
		var up := z0 > z1
		var arrow_y := lerpf(sr.end.y - 24.0, sr.position.y + 24.0, fmod(anim_time * 0.9, 1.0)) if up else lerpf(sr.position.y + 24.0, sr.end.y - 24.0, fmod(anim_time * 0.9, 1.0))
		var tip := -16.0 if up else 16.0
		canvas.draw_colored_polygon(PackedVector2Array([
			Vector2(sr.get_center().x, arrow_y + tip),
			Vector2(sr.get_center().x - 24.0, arrow_y - tip * 0.6),
			Vector2(sr.get_center().x + 24.0, arrow_y - tip * 0.6),
		]), Color("#4be3ff", 0.85))
	else:
		var sw := sr.size.x / float(steps)
		for i in range(steps):
			var t := float(i) / float(steps)
			var c_mod := (1.0 - t) * 0.28 if z1 > z0 else t * 0.28
			canvas.draw_rect(Rect2(sr.position.x + float(i) * sw + 2.0, sr.position.y + 4.0, sw - 4.0, sr.size.y - 8.0), r_step.darkened(c_mod))


static func _draw_theme_env_zones(canvas: CanvasItem, font: Font, layout: Dictionary, surfaces: Array, anim_time: float, env_state: Dictionary, under_slopes_only: bool) -> void:
	var zones: Array = layout.get("env_zones", [])
	for ez in zones:
		var d: Dictionary = ez
		var kind := str(d.get("kind", ""))
		if under_slopes_only:
			if kind != "conveyor":
				continue
		elif kind == "conveyor":
			continue
		if kind == "conveyor":
			var br: Rect2 = d["rect"]
			var f: Vector2 = d.get("force", Vector2(0, -240))
			canvas.draw_rect(br, INK)
			canvas.draw_rect(br.grow(-5.0), Color("#1e4454"))
			var horiz := absf(f.x) > absf(f.y)
			var step := fmod(anim_time * 90.0, 44.0)
			if horiz:
				var dir_r := f.x >= 0.0
				var x := (br.position.x + 24.0 + step) if dir_r else (br.end.x - 24.0 - step)
				while (x < br.end.x - 16.0) if dir_r else (x > br.position.x + 16.0):
					var tip := 14.0 if dir_r else -14.0
					canvas.draw_colored_polygon(PackedVector2Array([
						Vector2(x + tip, br.get_center().y),
						Vector2(x - tip * 0.5, br.get_center().y - 32.0),
						Vector2(x - tip * 0.5, br.get_center().y + 32.0),
					]), Color("#4ef29b", 0.72))
					x += 44.0 if dir_r else -44.0
			else:
				var dir_up := f.y <= 0.0
				var y := (br.end.y - 24.0 - step) if dir_up else (br.position.y + 24.0 + step)
				while (y > br.position.y + 16.0) if dir_up else (y < br.end.y - 16.0):
					var tip := -14.0 if dir_up else 14.0
					canvas.draw_colored_polygon(PackedVector2Array([
						Vector2(br.get_center().x, y + tip),
						Vector2(br.get_center().x - 32.0, y - tip * 0.5),
						Vector2(br.get_center().x + 32.0, y - tip * 0.5),
					]), Color("#4ef29b", 0.72))
					y += -44.0 if dir_up else 44.0
		elif kind == "vortex":
			var vc: Vector2 = d["center"]
			var pull_r := float(d.get("pull_r", 760.0))
			var flush_state := int(env_state.get("flush_state", 0))
			canvas.draw_arc(vc, pull_r * 0.72, 0.0, TAU, 48, Color("#73d2ff", 0.42 if flush_state == 2 else 0.18), 5.0)
			canvas.draw_arc(vc, pull_r, 0.0, TAU, 56, Color("#55d6ff", 0.25 if flush_state == 2 else 0.10), 4.0)
			# 立体双键马桶冲水按阀（半月大水/小水双色按键 + 镀铬圆环底座！）
			var bp: Vector2 = d["btn_pos"]
			var bp_z := _sample_z_quick(surfaces, bp)
			var bv := bp - Vector2(0.0, bp_z)
			var br_r := float(d.get("btn_r", 64.0))
			var btn_cd := float(env_state.get("flush_btn_cd", 0.0))
			var ready := btn_cd <= 0.0
			var press := 0.0 if ready else 6.0
			canvas.draw_circle(bv + Vector2(0, 9), br_r + 6.0, Color(0, 0, 0, 0.34))
			canvas.draw_circle(bv + Vector2(0, 4), br_r + 8.0, INK)
			canvas.draw_circle(bv + Vector2(0, 4), br_r + 4.0, Color("#8fa2b8"))
			canvas.draw_circle(bv, br_r + 2.0, Color("#dbe7f5"))
			canvas.draw_circle(bv, br_r - 6.0, INK)
			# 左右分体双水键（用真半圆多边形严丝合缝嵌在镀铬圆框内！）
			var l_col := Color("#edf6ff") if ready else Color("#8f9ead")
			var r_col := Color("#45d8ff") if ready else Color("#567085")
			var b_off := Vector2(0.0, press - 3.0)
			var inner_r := br_r - 10.0
			var c_btn := bv + b_off
			canvas.draw_circle(c_btn, inner_r, l_col)
			var semi_pts := PackedVector2Array()
			for i in range(17):
				var a := -PI * 0.5 + PI * (float(i) / 16.0)
				semi_pts.append(c_btn + Vector2(cos(a), sin(a)) * inner_r)
			canvas.draw_colored_polygon(semi_pts, r_col)
			canvas.draw_arc(c_btn, inner_r, 0.0, TAU, 28, INK, 3.0)
			canvas.draw_line(c_btn + Vector2(0, -inner_r), c_btn + Vector2(0, inner_r), INK, 4.0)
			if not ready:
				var pct := 1.0 - clampf(btn_cd / MapCatalog.TOILET_BTN_COOLDOWN, 0.0, 1.0)
				canvas.draw_arc(bv, br_r - 2.0, -PI * 0.5, -PI * 0.5 + TAU * pct, 24, CAUTION_YELLOW, 6.0)
			_centered_text(canvas, font, c_btn + Vector2(0, 6), "FLUSH!" if ready else ("%.0fs" % ceilf(btn_cd)), 16, INK)
		elif kind == "steam_lane":
			var steam_state := int(env_state.get("steam_state", 0))
			var lr: Rect2 = d["rect"]
			var dir: Vector2 = d.get("dir", Vector2.RIGHT)
			# 左右两侧常驻金属蒸汽喷口提示，闲置时也能预判喷泉轨道
			var nozzle_x := lr.position.x if dir.x >= 0.0 else (lr.end.x - 16.0)
			canvas.draw_rect(Rect2(nozzle_x, lr.position.y + 8.0, 16.0, lr.size.y - 16.0), INK)
			canvas.draw_rect(Rect2(nozzle_x + 3.0, lr.position.y + 12.0, 10.0, lr.size.y - 24.0), Color("#c6d6e6"))
			if steam_state <= 0:
				canvas.draw_rect(lr, Color(1.0, 1.0, 1.0, 0.14), false, 2.0)
				continue
			if steam_state == 1:
				canvas.draw_rect(lr, Color(1.0, 0.94, 0.55, 0.18 + absf(sin(anim_time * 16.0)) * 0.14))
				canvas.draw_rect(lr, Color(1.0, 0.85, 0.35, 0.78), false, 3.0)
				_centered_text(canvas, font, lr.get_center() + Vector2(0, 8), "STEAM!", 22, Color("#fff0a8"))
			else:
				canvas.draw_rect(lr, Color(0.95, 0.99, 1.0, 0.44))
				for k in range(8):
					var off := fmod(anim_time * 520.0 + float(k) * 180.0, maxf(lr.size.x - 40.0, 40.0))
					var sx := (lr.position.x + off) if dir.x >= 0.0 else (lr.end.x - off)
					canvas.draw_circle(Vector2(sx, lr.get_center().y + sin(anim_time * 8.0 + float(k)) * 18.0), 30.0, Color(1.0, 1.0, 1.0, 0.55))
		elif kind == "duck":
			var dp: Vector2 = d["pos"]
			var sc := float(d.get("scale", 1.0))
			var sq_amt := float(env_state.get("duck_squash", 0.0)) if sc >= 0.9 else 0.0
			if bool(d.get("orbit", false)):
				var ph := float(env_state.get("duck_phase", anim_time * 0.85))
				dp += Vector2(sin(ph + dp.x * 0.01) * 48.0, cos(ph * 1.2 + dp.y * 0.01) * 32.0)
			_draw_rubber_duck(canvas, dp, sc, sq_amt)
		elif kind == "clock_core":
			var cc: Vector2 = d["center"]
			var core_r := float(d.get("radius", 220.0))
			var h_len := float(d.get("hour_len", 420.0))
			var m_len := float(d.get("min_len", 640.0))
			var h_ang := float(env_state.get("clock_hour_angle", -PI * 0.5))
			var m_ang := float(env_state.get("clock_min_angle", 0.0))
			var chime_t := float(env_state.get("chime_ring_timer", 0.0))
			canvas.draw_arc(cc, 520.0, 0.0, TAU, 56, Color("#998462", 0.28), 4.0)
			_draw_gear(canvas, cc, core_r * 0.72, 16, anim_time * 0.55, Color("#c99738"), Color("#87601c"))
			_centered_text(canvas, font, cc + Vector2(0, 62), "MAINSPRING", 15, Color("#fff2b3", 0.72))
			if chime_t > 0.0:
				var prog := 1.0 - chime_t / 0.75
				canvas.draw_arc(cc, lerpf(90.0, 860.0, prog), 0.0, TAU, 56, Color(1.0, 0.85, 0.3, 1.0 - prog), 18.0 * (1.0 - prog) + 4.0)
			var h_end := cc + Vector2.from_angle(h_ang) * h_len
			var m_end := cc + Vector2.from_angle(m_ang) * m_len
			canvas.draw_line(cc, h_end, INK, 22.0)
			canvas.draw_line(cc, h_end, Color("#d48a28"), 12.0)
			canvas.draw_line(cc, m_end, INK, 14.0)
			canvas.draw_line(cc, m_end, Color("#d93848"), 7.0)
			canvas.draw_circle(cc, 24.0, INK)
			canvas.draw_circle(cc, 15.0, CAUTION_YELLOW)


static func _draw_rubber_duck(canvas: CanvasItem, pos: Vector2, sc: float, sq_amt: float) -> void:
	canvas.draw_set_transform(pos + Vector2(0.0, 20.0 * sc), 0.0, Vector2(1.0, 0.62))
	canvas.draw_circle(Vector2.ZERO, 102.0 * sc, Color(0.05, 0.22, 0.30, 0.34))
	var sq := 1.0 + sq_amt * 0.24
	canvas.draw_set_transform(pos, 0.0, Vector2(sq * sc, (2.0 - sq) * sc))
	canvas.draw_circle(Vector2(0, -10), 90.0, INK)
	canvas.draw_circle(Vector2(0, -10), 82.0, Color("#ffdf38"))
	canvas.draw_circle(Vector2(26, -54), 50.0, INK)
	canvas.draw_circle(Vector2(26, -54), 41.0, Color("#ffe85c"))
	canvas.draw_rect(Rect2(56, -58, 40, 22), INK)
	canvas.draw_rect(Rect2(61, -53, 30, 12), Color("#ff6f28"))
	canvas.draw_circle(Vector2(36, -65), 8.0, INK)
	canvas.draw_circle(Vector2(38, -67), 3.0, Color.WHITE)
	canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


static func _draw_gear(canvas: CanvasItem, center: Vector2, rad: float, teeth: int, angle: float, fill: Color, hole: Color) -> void:
	for i in range(teeth):
		var a := angle + TAU * float(i) / float(teeth)
		var p := center + Vector2.from_angle(a) * (rad + 4.0)
		canvas.draw_set_transform(p, a, Vector2.ONE)
		canvas.draw_rect(Rect2(-11, -10, 24, 20), INK)
		canvas.draw_rect(Rect2(-8, -7, 18, 14), fill)
	canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	canvas.draw_circle(center, rad + 4.0, INK)
	canvas.draw_circle(center, rad - 2.0, fill)
	canvas.draw_circle(center, rad * 0.42, INK)
	canvas.draw_circle(center, rad * 0.34, hole)


static func _draw_special_pad(canvas: CanvasItem, font: Font, pad: Dictionary, surfaces: Array, anim_time: float) -> void:
	var pr: Rect2 = pad["rect"]
	var pz := _sample_z_quick(surfaces, pr.get_center())
	var base_r := Rect2(pr.position.x, pr.position.y - pz, pr.size.x, pr.size.y)
	var lift := sin(anim_time * 5.0) * 4.0
	var lbl := str(pad.get("label", "JUMP!"))
	if str(pad.get("style", "")) == "spacebar":
		lbl = "S P A C E  [LEAP CHASM]"
	canvas.draw_rect(base_r.grow(6.0), INK)
	canvas.draw_rect(Rect2(base_r.position.x, base_r.position.y + 10.0, base_r.size.x, base_r.size.y), SPACE_SIDE)
	canvas.draw_rect(Rect2(base_r.position.x, base_r.position.y - lift, base_r.size.x, base_r.size.y), SPACE_TOP)
	canvas.draw_rect(Rect2(base_r.position.x + 14.0, base_r.position.y + 8.0 - lift, base_r.size.x - 28.0, base_r.size.y - 24.0), SPACE_HI)
	canvas.draw_rect(Rect2(base_r.position.x, base_r.position.y - lift, base_r.size.x, base_r.size.y), INK, false, 4.0)
	_centered_text(canvas, font, base_r.get_center() + Vector2(0, 8.0 - lift), lbl, 24 if base_r.size.x >= 400.0 else 18, INK)


static func _draw_wall(canvas: CanvasItem, theme_id: int, pal: Dictionary, wd: Dictionary, anim_time: float) -> void:
	var wr: Rect2 = wd["rect"]
	var base_z := float(wd.get("base_z", 0.0))
	var is_high := int(wd.get("kind", MapSchema.WallKind.LOW_WALL)) == MapSchema.WallKind.HIGH_WALL
	var style := str(wd.get("style", ""))
	var h := 58.0 if is_high else 18.0
	var base_r := Rect2(wr.position.x, wr.position.y - base_z, wr.size.x, wr.size.y)
	var top_r := Rect2(base_r.position.x, base_r.position.y - h, base_r.size.x, base_r.size.y)

	if style == "clock_gear" and absf(wr.size.x - wr.size.y) <= 32.0:
		var spin := anim_time * (1.2 if int(wr.position.x) % 2 == 0 else -1.2)
		_draw_gear(canvas, base_r.get_center() - Vector2(0, h * 0.45), minf(wr.size.x, wr.size.y) * 0.48, 8, spin, Color("#e8b43c"), Color("#523a12"))
		return

	var top_col := get_wall_meld_color(wd, Vector2.UP, theme_id)
	var side_col := get_wall_meld_color(wd, Vector2.DOWN, theme_id)
	if not is_high:
		side_col = (pal["lw_side"]) as Color
		if style == "bath_wood":
			side_col = Color("#8f5a30")
		elif style == "clock_brass":
			side_col = Color("#996e1c")

	canvas.draw_rect(Rect2(base_r.position + Vector2(6, 10), base_r.size), Color(0, 0, 0, 0.36))
	canvas.draw_rect(base_r, side_col)
	canvas.draw_rect(Rect2(base_r.position.x, top_r.end.y, base_r.size.x, h), side_col)
	canvas.draw_rect(top_r, top_col)
	canvas.draw_rect(top_r, INK, false, 3.0)

	if style == "toilet_roll":
		# 卫生纸卷芯纹路
		canvas.draw_rect(Rect2(top_r.position.x + 12.0, top_r.position.y + 10.0, maxf(top_r.size.x - 24.0, 8.0), maxf(top_r.size.y - 20.0, 8.0)), Color("#e1e8f5"))
		canvas.draw_circle(Vector2(top_r.position.x + 16.0, top_r.get_center().y), minf(14.0, top_r.size.y * 0.32), Color("#8a6845"))
	elif style == "manor_stone":
		canvas.draw_line(Vector2(top_r.position.x + 6.0, top_r.position.y + 6.0), Vector2(top_r.end.x - 6.0, top_r.position.y + 6.0), Color("#9fb2ed"), 3.0)
	elif style == "bath_soap":
		canvas.draw_rect(Rect2(top_r.position.x + 10.0, top_r.position.y + 8.0, maxf(top_r.size.x - 20.0, 8.0), 8.0), Color("#ffd6e4"))
	elif is_high:
		canvas.draw_rect(Rect2(top_r.position.x + 8.0, top_r.position.y + 8.0, maxf(top_r.size.x - 16.0, 4.0), 6.0), top_col.lightened(0.28))
	elif theme_id == MapCatalog.ThemeId.KEYBOARD:
		var sc := top_r.get_center()
		canvas.draw_rect(Rect2(sc.x - 14.0, sc.y - 4.0, 28.0, 8.0), Color("#4be3ff"))
		canvas.draw_rect(Rect2(sc.x - 4.0, sc.y - 12.0, 8.0, 24.0), Color("#4be3ff"))


static func _draw_gate(canvas: CanvasItem, font: Font, theme_id: int, gd: Dictionary, is_open: bool, timer_left: float, max_time: float, anim_time: float) -> void:
	var gr: Rect2 = gd["rect"]
	var top_r := Rect2(gr.position.x, gr.position.y - MapSchema.ELEV_HIGH, gr.size.x, gr.size.y)
	var vertical := gr.size.y > gr.size.x
	var ratio := 0.0 if is_open else clampf(timer_left / max_time, 0.0, 1.0)
	var frame_col := Color("#464f6e")
	var bar_col := Color("#5c688f")
	var body_col := Color("#23283d")
	var strip_col := GATE_GREEN if is_open else GATE_RED
	match theme_id:
		MapCatalog.ThemeId.MAZE:
			# 哥特黑铁矛尖铁门 + 暗金铆钉封条
			frame_col = Color("#3a324a")
			bar_col = Color("#615a78")
			body_col = Color("#1b1526")
			strip_col = Color("#4ef29b") if is_open else Color("#ff477e")
		MapCatalog.ThemeId.TOILET:
			# 卫生间蓝白百叶水闸门
			frame_col = Color("#cde0f2")
			bar_col = Color("#87c4eb")
			body_col = Color("#1f4d78")
			strip_col = Color("#4ef29b") if is_open else Color("#47d1ff")
		MapCatalog.ThemeId.BATHTUB:
			# 温泉暖木格栅推拉门
			frame_col = Color("#8f5932")
			bar_col = Color("#c79361")
			body_col = Color("#4a2d18")
			strip_col = Color("#4ef29b") if is_open else Color("#ff7e6e")
		MapCatalog.ThemeId.CLOCK:
			# 黄铜齿轮联锁闸门
			frame_col = Color("#b8892c")
			bar_col = Color("#e8b43c")
			body_col = Color("#332312")
			strip_col = Color("#4ef29b") if is_open else Color("#ff5b4d")
		MapCatalog.ThemeId.KEYBOARD:
			# 铝合金 RGB 总线光栅门
			frame_col = Color("#6f7a99")
			bar_col = Color("#4be3ff")
			body_col = Color("#191e30")
			strip_col = Color("#4ef29b") if is_open else Color("#ff4769")

	if vertical:
		canvas.draw_rect(Rect2(top_r.position.x - 6.0, top_r.position.y - 16.0, top_r.size.x + 12.0, 22.0), INK)
		canvas.draw_rect(Rect2(top_r.position.x - 6.0, top_r.end.y - 6.0, top_r.size.x + 12.0, 22.0), INK)
		if is_open:
			canvas.draw_rect(top_r, Color(0.30, 0.95, 0.60, 0.20))
			canvas.draw_rect(Rect2(top_r.position.x, top_r.position.y, 12.0, top_r.size.y), GATE_GREEN)
			return
		var vbody := Rect2(top_r.position.x, top_r.position.y - 24.0, top_r.size.x, top_r.size.y + 24.0)
		canvas.draw_rect(vbody, INK)
		canvas.draw_rect(vbody.grow(-4.0), body_col)
		if theme_id == MapCatalog.ThemeId.CLOCK:
			var gy := vbody.position.y + 38.0
			while gy < vbody.end.y - 24.0:
				_draw_gear(canvas, Vector2(vbody.get_center().x, gy), 18.0, 6, anim_time * 1.4, bar_col, Color("#24170a"))
				gy += 54.0
		elif theme_id == MapCatalog.ThemeId.MAZE:
			# 哥特黑铁竖闸 + 金矛尖朝左 + 中央血红封锁徽章
			var by := vbody.position.y + 26.0
			while by < vbody.end.y - 18.0:
				canvas.draw_rect(Rect2(vbody.position.x + 18.0, by, vbody.size.x - 24.0, 10.0), bar_col)
				canvas.draw_colored_polygon(PackedVector2Array([
					Vector2(vbody.position.x + 10.0, by + 5.0),
					Vector2(vbody.position.x + 22.0, by - 3.0),
					Vector2(vbody.position.x + 22.0, by + 13.0),
				]), Color("#c9b88a"))
				by += 32.0
			var mc := vbody.get_center() + Vector2(6.0, 0.0)
			canvas.draw_circle(mc, 14.0, INK)
			canvas.draw_circle(mc, 9.5, Color("#8f324d"))
			canvas.draw_circle(mc, 4.0, CAUTION_YELLOW)
		elif theme_id == MapCatalog.ThemeId.BATHTUB:
			# 日式温泉竖向木格和纸推拉门
			var inner_v := vbody.grow(-8.0)
			canvas.draw_rect(inner_v, Color("#f2e4c9"))
			var sy := inner_v.position.y + 24.0
			while sy < inner_v.end.y - 12.0:
				canvas.draw_rect(Rect2(inner_v.position.x, sy, inner_v.size.x, 6.0), frame_col)
				sy += 34.0
			canvas.draw_line(Vector2(inner_v.get_center().x, inner_v.position.y), Vector2(inner_v.get_center().x, inner_v.end.y), frame_col, 5.0)
			canvas.draw_rect(inner_v, frame_col, false, 4.0)
		else:
			var by := vbody.position.y + 22.0
			while by < vbody.end.y - 18.0:
				canvas.draw_rect(Rect2(vbody.position.x + 6.0, by, vbody.size.x - 12.0, 10.0), bar_col)
				by += 30.0
		# 竖向灯带进度条（无丑字！）
		var track := Rect2(vbody.position.x + 4.0, vbody.position.y + 4.0, 10.0, vbody.size.y - 8.0)
		canvas.draw_rect(track, Color(0, 0, 0, 0.55))
		canvas.draw_rect(Rect2(track.position.x, track.end.y - track.size.y * ratio, track.size.x, track.size.y * ratio), strip_col)
		return

	# 横向闸门外框柱
	canvas.draw_rect(Rect2(top_r.position.x - 14.0, top_r.position.y - 26.0, 22.0, top_r.size.y + 26.0), INK)
	canvas.draw_rect(Rect2(top_r.position.x - 10.0, top_r.position.y - 22.0, 14.0, top_r.size.y + 18.0), frame_col)
	canvas.draw_rect(Rect2(top_r.end.x - 8.0, top_r.position.y - 26.0, 22.0, top_r.size.y + 26.0), INK)
	canvas.draw_rect(Rect2(top_r.end.x - 4.0, top_r.position.y - 22.0, 14.0, top_r.size.y + 18.0), frame_col)
	if is_open:
		canvas.draw_rect(top_r, Color(0.30, 0.95, 0.60, 0.18))
		canvas.draw_rect(Rect2(top_r.position.x, top_r.position.y - 18.0, top_r.size.x, 14.0), INK)
		canvas.draw_rect(Rect2(top_r.position.x + 4.0, top_r.position.y - 15.0, top_r.size.x - 8.0, 8.0), GATE_GREEN)
		return

	var gate_body := Rect2(top_r.position.x, top_r.position.y - 34.0, top_r.size.x, top_r.size.y + 34.0)
	canvas.draw_rect(gate_body, INK)
	canvas.draw_rect(gate_body.grow(-4.0), body_col)
	match theme_id:
		MapCatalog.ThemeId.MAZE:
			# 哥特黑铁矛尖栅栏 + 居中金锁徽记
			var bx := gate_body.position.x + 24.0
			while bx < gate_body.end.x - 16.0:
				canvas.draw_rect(Rect2(bx, gate_body.position.y + 20.0, 10.0, gate_body.size.y - 24.0), bar_col)
				canvas.draw_colored_polygon(PackedVector2Array([
					Vector2(bx + 5.0, gate_body.position.y + 10.0),
					Vector2(bx - 3.0, gate_body.position.y + 24.0),
					Vector2(bx + 13.0, gate_body.position.y + 24.0),
				]), Color("#c9b88a"))
				bx += 36.0
			var mc := gate_body.get_center() + Vector2(0, 6.0)
			canvas.draw_circle(mc, 18.0, INK)
			canvas.draw_circle(mc, 13.0, Color("#8f324d"))
			canvas.draw_circle(mc, 5.0, CAUTION_YELLOW)
		MapCatalog.ThemeId.TOILET:
			# 蓝白波浪百叶水帘
			var wy := gate_body.position.y + 24.0
			while wy < gate_body.end.y - 8.0:
				canvas.draw_rect(Rect2(gate_body.position.x + 8.0, wy, gate_body.size.x - 16.0, 10.0), bar_col)
				canvas.draw_rect(Rect2(gate_body.position.x + 8.0, wy, gate_body.size.x - 16.0, 3.0), Color("#dff5ff"))
				wy += 22.0
			var rx := gate_body.position.x + 26.0
			while rx < gate_body.end.x - 20.0:
				canvas.draw_circle(Vector2(rx, gate_body.position.y + 18.0), 5.0, Color("#e8f2fc"))
				rx += 44.0
		MapCatalog.ThemeId.BATHTUB:
			# 日式温泉暖木格栅门 + 左右双和纸门扇
			var mid_x := gate_body.get_center().x
			var half_w := gate_body.size.x * 0.5 - 8.0
			for hi in range(2):
				var half := Rect2(gate_body.position.x + 6.0 if hi == 0 else mid_x + 2.0, gate_body.position.y + 18.0, half_w, gate_body.size.y - 24.0)
				canvas.draw_rect(half, Color("#f2e4c9"))
				var sx := half.position.x + 22.0
				while sx < half.end.x - 10.0:
					canvas.draw_rect(Rect2(sx, half.position.y, 6.0, half.size.y), frame_col)
					sx += 30.0
				canvas.draw_line(Vector2(half.position.x, half.get_center().y), Vector2(half.end.x, half.get_center().y), frame_col, 6.0)
				canvas.draw_rect(half, frame_col, false, 4.0)
		MapCatalog.ThemeId.KEYBOARD:
			# 机械键盘 RGB 数据总线光栅屏障
			var lx := gate_body.position.x + 18.0
			while lx < gate_body.end.x - 14.0:
				var glow := 0.48 + absf(sin(anim_time * 6.0 + lx * 0.03)) * 0.42
				canvas.draw_rect(Rect2(lx, gate_body.position.y + 20.0, 12.0, gate_body.size.y - 26.0), Color(bar_col.r, bar_col.g, bar_col.b, glow))
				canvas.draw_rect(Rect2(lx + 4.0, gate_body.position.y + 20.0, 4.0, gate_body.size.y - 26.0), Color(1, 1, 1, glow * 0.7))
				lx += 28.0
		_:
			var bx := gate_body.position.x + 22.0
			while bx < gate_body.end.x - 18.0:
				canvas.draw_rect(Rect2(bx, gate_body.position.y + 20.0, 12.0, gate_body.size.y - 24.0), bar_col)
				bx += 38.0

	# 顶部无字发光灯带进度条（直观传达倒计时剩余，告别丑字 STEP PAD · 8.9s！）
	var strip_bg := Rect2(gate_body.position.x + 6.0, gate_body.position.y + 4.0, gate_body.size.x - 12.0, 12.0)
	canvas.draw_rect(strip_bg, Color(0, 0, 0, 0.65))
	var fill_w := strip_bg.size.x * ratio
	canvas.draw_rect(Rect2(strip_bg.position.x + (strip_bg.size.x - fill_w) * 0.5, strip_bg.position.y, fill_w, strip_bg.size.y), strip_col)
	_centered_text(canvas, font, Vector2(gate_body.get_center().x, gate_body.position.y - 4.0), "", 12, INK)


static func _draw_props(
	canvas: CanvasItem,
	font: Font,
	theme_id: int,
	layout: Dictionary,
	anim_time: float,
	springs: Array[Dictionary],
	spikes: Array[Dictionary],
	lock_pads: Array[Dictionary],
	pickups: Array[Dictionary],
	env_state: Dictionary
) -> void:
	var surfaces: Array = layout.get("surfaces", [])
	var spk_active := bool(env_state.get("spike_active", true))
	var spk_warn := bool(env_state.get("spike_warn", false))
	for spk in spikes:
		var raw_p: Vector2 = spk["pos"]
		var p := raw_p - Vector2(0.0, _sample_z_quick(surfaces, raw_p))
		var rad: float = float(spk["radius"])
		canvas.draw_circle(p, rad * 0.96, Color(0.08, 0.04, 0.08, 0.56))
		if spk_warn:
			canvas.draw_circle(p, rad * (0.85 + absf(sin(anim_time * 22.0)) * 0.25), Color(1.0, 0.72, 0.2, 0.52))
		for i in range(4):
			var off := Vector2(cos(float(i) * PI * 0.5 + 0.78), sin(float(i) * PI * 0.5 + 0.78)) * (rad * 0.45)
			var h := -18.0 if spk_active else (-6.0 if spk_warn else -2.0)
			var sc := GameConfig.COLOR_SPIKE if spk_active else (Color("#ffbf40") if spk_warn else Color("#5e6480"))
			canvas.draw_colored_polygon(PackedVector2Array([p + off + Vector2(0, h), p + off + Vector2(7, 4), p + off + Vector2(-7, 4)]), sc)

	for sp in springs:
		var raw_p: Vector2 = sp["pos"]
		var p := raw_p - Vector2(0.0, _sample_z_quick(surfaces, raw_p))
		var rad: float = float(sp["radius"])
		var bounce := float(sp["bounce"])
		_draw_spring_coil(canvas, font, p, rad, bounce, theme_id == MapCatalog.ThemeId.TOILET, anim_time)

	for pad in lock_pads:
		var raw_p: Vector2 = pad["pos"]
		var p := raw_p - Vector2(0.0, _sample_z_quick(surfaces, raw_p))
		var active: bool = bool(pad["activated"])
		var rad: float = float(pad["radius"])
		var col := GameConfig.COLOR_LOCK_ACTIVE if active else GameConfig.COLOR_LOCK_IDLE
		var pulse := 1.0 + sin(anim_time * 6.0) * 0.08
		canvas.draw_circle(p, rad * pulse * 1.18, Color(col.r, col.g, col.b, 0.20))
		# 2.5D 徽章锁台（带暗铜底座 + 钥匙孔图标，告别光秃秃黄圆饼）
		canvas.draw_set_transform(p + Vector2(0, 6.0), 0.0, Vector2(1.0, 0.72))
		canvas.draw_circle(Vector2.ZERO, rad * 0.96, INK)
		canvas.draw_circle(Vector2.ZERO, rad * 0.86, Color("#4a3b22"))
		canvas.draw_set_transform(p - Vector2(0, 1.0 if active else 5.0), 0.0, Vector2(1.0, 0.76))
		canvas.draw_circle(Vector2.ZERO, rad * 0.84, INK)
		canvas.draw_circle(Vector2.ZERO, rad * 0.74, col)
		canvas.draw_arc(Vector2.ZERO, rad * 0.56, 0.0, TAU, 16, col.lightened(0.35), 2.5)
		canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		if active:
			_centered_text(canvas, font, p + Vector2(0, 4), "OK", 13, INK)
		else:
			# 像素钥匙孔图案
			canvas.draw_circle(p + Vector2(0, -8), 5.5, INK)
			canvas.draw_colored_polygon(PackedVector2Array([
				p + Vector2(-3.0, -5.0),
				p + Vector2(3.0, -5.0),
				p + Vector2(5.0, 5.0),
				p + Vector2(-5.0, 5.0),
			]), INK)

	for pk in pickups:
		if bool(pk["taken"]):
			continue
		var raw_p: Vector2 = pk["pos"]
		var p := raw_p - Vector2(0.0, _sample_z_quick(surfaces, raw_p))
		var bob := sin(float(pk["phase"])) * 5.0
		var is_w: bool = str(pk.get("kind", "item")) == "weapon"
		var col := GameConfig.get_weapon_color(int(pk["weapon"])) if is_w else GameConfig.get_item_color(int(pk["item"]))
		var tag := str(MapCatalog.WEAPON_TAGS.get(int(pk["weapon"]), "?")) if is_w else GameConfig.get_item_name(int(pk["item"])).left(1)
		canvas.draw_circle(p + Vector2(0, 10), 18.0, Color(0.03, 0.02, 0.06, 0.40))
		canvas.draw_circle(p + Vector2(0, -12 + bob), 26.0, Color(col.r, col.g, col.b, 0.28))
		var box_hw := 21.0 if tag.length() >= 3 else 15.0
		canvas.draw_rect(Rect2(p.x - box_hw, p.y - 27 + bob, box_hw * 2.0, 30.0), INK)
		canvas.draw_rect(Rect2(p.x - (box_hw - 3.0), p.y - 24 + bob, (box_hw - 3.0) * 2.0, 24.0), col)
		_centered_text(canvas, font, p + Vector2(0, -6 + bob), tag, 14 if tag.length() >= 3 else 17, INK)


static func _draw_doors(
	canvas: CanvasItem,
	font: Font,
	pal: Dictionary,
	doors: Array[Dictionary],
	doors_unlocked: bool,
	door_open_anim: float,
	anim_time: float
) -> void:
	var pillar_col := pal["door_pillar"] as Color
	var trim_col := pal["door_trim"] as Color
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
		canvas.draw_rect(frame, pillar_col)
		canvas.draw_rect(Rect2(frame.position.x, frame.position.y, 18.0, frame.size.y), trim_col.darkened(0.18))
		canvas.draw_rect(Rect2(frame.end.x - 18.0, frame.position.y, 18.0, frame.size.y), trim_col.darkened(0.32))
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


static func _draw_themed_conduit(canvas: CanvasItem, theme_id: int, pv: Vector2, g_center: Vector2, is_open: bool, anim_time: float) -> void:
	var pipe_col := GATE_GREEN if is_open else Color("#4b4559")
	var pulse_col := CAUTION_YELLOW
	match theme_id:
		MapCatalog.ThemeId.KEYBOARD:
			pipe_col = GATE_GREEN if is_open else Color("#285566")
			pulse_col = Color("#4be3ff")
		MapCatalog.ThemeId.MAZE:
			pipe_col = GATE_GREEN if is_open else Color("#4f2c3f")
			pulse_col = Color("#ff5b8f")
		MapCatalog.ThemeId.TOILET:
			pipe_col = GATE_GREEN if is_open else Color("#5e8eb5")
			pulse_col = Color("#6ce3ff")
		MapCatalog.ThemeId.BATHTUB:
			pipe_col = GATE_GREEN if is_open else Color("#7d5636")
			pulse_col = Color("#ff8f70")
		MapCatalog.ThemeId.CLOCK:
			pipe_col = GATE_GREEN if is_open else Color("#6e5420")
			pulse_col = Color("#ffd859")
	canvas.draw_line(pv, g_center, INK, 12.0)
	canvas.draw_line(pv, g_center, pipe_col, 6.0)
	if not is_open:
		var flow := fmod(anim_time * 1.1, 1.0)
		var pp := pv.lerp(g_center, flow)
		canvas.draw_circle(pp, 6.0, INK)
		canvas.draw_circle(pp, 3.8, pulse_col)


static func _draw_themed_gate_switch(
	canvas: CanvasItem,
	font: Font,
	theme_id: int,
	pos: Vector2,
	rad: float,
	is_open: bool,
	timer_left: float,
	max_time: float,
	anim_time: float
) -> void:
	var ratio := 0.0 if is_open else clampf(timer_left / max_time, 0.0, 1.0)
	var bob := 0.0 if is_open else sin(anim_time * 4.6) * 2.0
	match theme_id:
		MapCatalog.ThemeId.KEYBOARD:
			# 机械键盘专属：超大发光红/绿轴 F12 机械按键（立体斜顶键帽 + 侧灯带！）
			var kw := rad * 2.1
			var kh := rad * 1.65
			var base_r := Rect2(pos.x - kw * 0.5, pos.y - kh * 0.5 + 6.0, kw, kh)
			canvas.draw_rect(base_r.grow(5.0), Color(0, 0, 0, 0.36))
			canvas.draw_rect(base_r.grow(3.0), INK)
			canvas.draw_rect(base_r, Color("#1f2638"))
			var lift := 2.0 if is_open else (9.0 + bob)
			var cap_r := Rect2(pos.x - kw * 0.44, pos.y - kh * 0.44 - lift, kw * 0.88, kh * 0.82)
			var cap_col := GATE_GREEN if is_open else Color("#ff5270")
			var side_col := Color("#1e7d4b") if is_open else Color("#9e2238")
			canvas.draw_rect(Rect2(cap_r.position.x, cap_r.end.y, cap_r.size.x, lift), side_col)
			canvas.draw_rect(cap_r.grow(2.0), INK)
			canvas.draw_rect(cap_r, cap_col)
			canvas.draw_rect(cap_r.grow(-5.0), cap_col.lightened(0.22))
			# 底部倒计时灯条
			var bar := Rect2(cap_r.position.x + 6.0, cap_r.end.y - 9.0, cap_r.size.x - 12.0, 5.0)
			canvas.draw_rect(bar, INK)
			canvas.draw_rect(Rect2(bar.position.x, bar.position.y, bar.size.x * (1.0 if is_open else ratio), bar.size.y), Color("#4be3ff") if not is_open else Color("#e6fff2"))
			_centered_text(canvas, font, cap_r.get_center() + Vector2(0, 2.0), "ON" if is_open else "ENTER", 14, INK)
		MapCatalog.ThemeId.MAZE:
			# 鬼影宅邸专属：八角血色封印石板 + 幽火符文阵 + 倒计时石环！
			var outer := rad * 1.08
			var oct_b := PackedVector2Array()
			var oct_t := PackedVector2Array()
			for i in range(8):
				var a := float(i) * TAU / 8.0 + PI / 8.0
				oct_b.append(pos + Vector2(cos(a) * outer, 6.0 + sin(a) * outer * 0.78))
				oct_t.append(pos + Vector2(cos(a) * (outer * 0.86), (-1.0 if is_open else (-5.0 + bob)) + sin(a) * (outer * 0.66)))
			canvas.draw_colored_polygon(oct_b, INK)
			canvas.draw_colored_polygon(oct_t, Color("#3a314a"))
			var rune_col := GATE_GREEN if is_open else Color("#ff477e")
			canvas.draw_polyline(oct_t + PackedVector2Array([oct_t[0]]), INK, 3.0)
			var c_top := pos + Vector2(0, -1.0 if is_open else (-5.0 + bob))
			# 十字菱形血色符文
			canvas.draw_colored_polygon(PackedVector2Array([
				c_top + Vector2(0, -18),
				c_top + Vector2(18, 0),
				c_top + Vector2(0, 18),
				c_top + Vector2(-18, 0),
			]), rune_col)
			canvas.draw_circle(c_top, 7.0, INK)
			canvas.draw_circle(c_top, 4.0, Color("#fff2b3") if is_open else Color("#ff99b8"))
			if not is_open:
				canvas.draw_set_transform(c_top, 0.0, Vector2(1.0, 0.76))
				canvas.draw_arc(Vector2.ZERO, outer * 0.76, -PI * 0.5, -PI * 0.5 + TAU * ratio, 24, rune_col, 4.0)
				canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		MapCatalog.ThemeId.TOILET:
			# 巨无霸马桶专属：镀铬水箱银色拉杆/压阀座（方底 + 金属拨柄 + 蓝色水滴灯！）
			var bw := rad * 1.9
			var bh := rad * 1.4
			var br := Rect2(pos.x - bw * 0.5, pos.y - bh * 0.5, bw, bh)
			canvas.draw_rect(Rect2(br.position + Vector2(0, 6), br.size), Color(0, 0, 0, 0.32))
			canvas.draw_rect(br.grow(3.0), INK)
			canvas.draw_rect(br, Color("#99aec4"))
			canvas.draw_rect(br.grow(-6.0), Color("#eef5fc"))
			# 中央蓝色水阀按扭 / 镀铬冲水拨柄
			var lever_y := pos.y + (4.0 if is_open else -4.0 + bob)
			var btn_col := GATE_GREEN if is_open else Color("#3dcfff")
			canvas.draw_rect(Rect2(pos.x - 22.0, lever_y - 12.0, 44.0, 24.0), INK)
			canvas.draw_rect(Rect2(pos.x - 18.0, lever_y - 8.0, 36.0, 16.0), btn_col)
			canvas.draw_line(Vector2(pos.x + 14.0, lever_y), Vector2(pos.x + 34.0, lever_y - (0.0 if is_open else 14.0)), INK, 8.0)
			canvas.draw_line(Vector2(pos.x + 14.0, lever_y), Vector2(pos.x + 34.0, lever_y - (0.0 if is_open else 14.0)), Color("#dbe7f5"), 4.0)
			if not is_open:
				canvas.draw_rect(Rect2(br.position.x + 8.0, br.end.y - 10.0, (br.size.x - 16.0) * ratio, 5.0), btn_col)
		MapCatalog.ThemeId.BATHTUB:
			# 蒸汽大澡堂专属：红/绿十字老式热水阀门手轮！
			var lift := 2.0 if is_open else (6.0 + bob)
			canvas.draw_set_transform(pos + Vector2(0, 7), 0.0, Vector2(1.0, 0.72))
			canvas.draw_circle(Vector2.ZERO, rad * 0.88, Color(0, 0, 0, 0.35))
			canvas.draw_circle(Vector2.ZERO, rad * 0.80, INK)
			canvas.draw_circle(Vector2.ZERO, rad * 0.70, Color("#a3b5c9"))
			canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			var vc := pos - Vector2(0, lift)
			var wheel_col := GATE_GREEN if is_open else Color("#ff5b5b")
			var spin := 0.0 if is_open else sin(anim_time * 3.0) * 0.25
			for i in range(4):
				var a := spin + float(i) * PI * 0.5 + PI * 0.25
				var p2 := vc + Vector2(cos(a), sin(a) * 0.75) * (rad * 0.72)
				canvas.draw_line(vc, p2, INK, 11.0)
				canvas.draw_line(vc, p2, wheel_col, 6.0)
			canvas.draw_set_transform(vc, 0.0, Vector2(1.0, 0.75))
			canvas.draw_arc(Vector2.ZERO, rad * 0.74, 0.0, TAU, 24, INK, 11.0)
			canvas.draw_arc(Vector2.ZERO, rad * 0.74, 0.0, TAU, 24, wheel_col, 6.0)
			if not is_open:
				canvas.draw_arc(Vector2.ZERO, rad * 0.94, -PI * 0.5, -PI * 0.5 + TAU * ratio, 24, CAUTION_YELLOW, 4.0)
			canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			canvas.draw_circle(vc, 10.0, INK)
			canvas.draw_circle(vc, 6.0, Color("#dbe7f5"))
		MapCatalog.ThemeId.CLOCK:
			# 钟表塔专属：黄铜棘轮擒纵机关（慢转齿轮 + 红宝石指针中心！）
			var spin := anim_time * (2.6 if is_open else 0.9)
			var gear_col := GATE_GREEN if is_open else Color("#e8b43c")
			_draw_gear(canvas, pos + Vector2(0, 5.0), rad * 0.86, 8, spin, Color("#4a3619"), INK)
			_draw_gear(canvas, pos - Vector2(0, 3.0), rad * 0.76, 8, spin, gear_col, Color("#33220f"))
			if not is_open:
				canvas.draw_arc(pos - Vector2(0, 3.0), rad * 0.96, -PI * 0.5, -PI * 0.5 + TAU * ratio, 24, Color("#ff5b4d"), 4.5)
			canvas.draw_circle(pos - Vector2(0, 3.0), 10.0, INK)
			canvas.draw_circle(pos - Vector2(0, 3.0), 6.5, Color("#e8fff4") if is_open else Color("#ff4d6d"))
		_:
			# 默认黄铜棘轮擒纵机关（兜底）
			var spin := anim_time * (2.6 if is_open else 0.9)
			var gear_col := GATE_GREEN if is_open else Color("#e8b43c")
			_draw_gear(canvas, pos + Vector2(0, 5.0), rad * 0.86, 8, spin, Color("#4a3619"), INK)
			_draw_gear(canvas, pos - Vector2(0, 3.0), rad * 0.76, 8, spin, gear_col, Color("#33220f"))
			if not is_open:
				canvas.draw_arc(pos - Vector2(0, 3.0), rad * 0.96, -PI * 0.5, -PI * 0.5 + TAU * ratio, 24, Color("#ff5b4d"), 4.5)
			canvas.draw_circle(pos - Vector2(0, 3.0), 10.0, INK)
			canvas.draw_circle(pos - Vector2(0, 3.0), 6.5, Color("#e8fff4") if is_open else Color("#ff4d6d"))


static func _draw_spring_coil(
	canvas: CanvasItem,
	font: Font,
	pos: Vector2,
	rad: float,
	bounce: float,
	is_plunger: bool,
	anim_time: float
) -> void:
	# 2.5D 立体弹簧垫 / 皮搋子反弹垫
	var idle_bob := sin(anim_time * 4.5 + pos.x * 0.02) * 1.5
	var lift := 9.0 + idle_bob + bounce * 18.0
	if is_plunger:
		canvas.draw_set_transform(pos + Vector2(0.0, 6.0), 0.0, Vector2(1.0, 0.74))
		canvas.draw_circle(Vector2.ZERO, rad * 0.94, Color(0.04, 0.03, 0.08, 0.42))
		canvas.draw_circle(Vector2.ZERO, rad * 0.88, INK)
		canvas.draw_circle(Vector2.ZERO, rad * 0.78, Color("#c73248"))
		canvas.draw_set_transform(pos - Vector2(0.0, bounce * 12.0), 0.0, Vector2(1.0, 0.74))
		canvas.draw_circle(Vector2.ZERO, rad * 0.74, INK)
		canvas.draw_circle(Vector2.ZERO, rad * 0.64, Color("#f0546a"))
		canvas.draw_arc(Vector2.ZERO, rad * 0.46, PI * 1.15, PI * 1.75, 10, Color("#ffb3bd"), 3.0)
		canvas.draw_circle(Vector2.ZERO, rad * 0.24, INK)
		canvas.draw_circle(Vector2.ZERO, rad * 0.17, Color("#d49e5d"))
		canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		return
	# 金属底盘
	canvas.draw_set_transform(pos + Vector2(0.0, 6.0), 0.0, Vector2(1.0, 0.70))
	canvas.draw_circle(Vector2.ZERO, rad * 0.92, Color(0.04, 0.03, 0.08, 0.42))
	canvas.draw_circle(Vector2.ZERO, rad * 0.86, INK)
	canvas.draw_circle(Vector2.ZERO, rad * 0.76, Color("#3a425c"))
	canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	# 2 层伸缩银金属线圈
	for i in range(2):
		var cy := pos.y + 4.0 - lift * (0.36 + float(i) * 0.32)
		canvas.draw_set_transform(Vector2(pos.x, cy), 0.0, Vector2(1.0, 0.56))
		canvas.draw_arc(Vector2.ZERO, rad * 0.58, 0.0, TAU, 20, INK, 6.5)
		canvas.draw_arc(Vector2.ZERO, rad * 0.58, 0.0, TAU, 20, Color("#bcc7e0"), 3.0)
		canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	# 亮橙黄弹垫顶帽
	var cap_c := pos - Vector2(0.0, lift)
	canvas.draw_set_transform(cap_c + Vector2(0.0, 4.0), 0.0, Vector2(1.0, 0.72))
	canvas.draw_circle(Vector2.ZERO, rad * 0.78, INK)
	canvas.draw_circle(Vector2.ZERO, rad * 0.70, Color("#bd6a13"))
	canvas.draw_set_transform(cap_c, 0.0, Vector2(1.0, 0.72))
	canvas.draw_circle(Vector2.ZERO, rad * 0.78, INK)
	canvas.draw_circle(Vector2.ZERO, rad * 0.70, GameConfig.COLOR_SPRING)
	canvas.draw_arc(Vector2.ZERO, rad * 0.50, PI * 1.15, PI * 1.75, 10, Color("#ffe99c"), 3.0)
	canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	_centered_text(canvas, font, cap_c + Vector2(0.0, 5.0), "↑", 19, INK)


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
