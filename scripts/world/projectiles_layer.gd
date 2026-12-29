class_name ProjectilesLayer
extends Node2D

## 独立投射物与战术道具层：
## 1. 功德佛珠（支持墙壁/矮障反弹 + 鬼间弹射 + Lv3 雷火减速）
## 2. 平底锅 Lv3 月牙震荡波
## 3. 嘲讽弹簧纸人（蹦跳聚怪 + 倒计时爆炸 + Lv3 冰火冻结）

signal bead_hit_ghost(ghost: GhostEntity, pos: Vector2, damage: float, slow: bool)
signal wave_hit_ghost(ghost: GhostEntity, pos: Vector2, dir: Vector2, damage: float)
signal decoy_exploded(pos: Vector2, radius: float, damage: float, freeze_duration: float)

var beads: Array[Dictionary] = []
var waves: Array[Dictionary] = []
var decoys: Array[Dictionary] = []
var _anim_time: float = 0.0
var _font: Font


func _ready() -> void:
	z_index = 16
	_font = ThemeDB.fallback_font


func clear_all() -> void:
	beads.clear()
	waves.clear()
	decoys.clear()
	queue_redraw()


func spawn_bead(pos: Vector2, dir: Vector2, damage: float, bounces: int, apply_slow: bool) -> void:
	beads.append({
		"pos": pos,
		"vel": dir.normalized() * GameConfig.BEADS_SPEED,
		"damage": damage,
		"bounces": bounces,
		"slow": apply_slow,
		"life": GameConfig.BEADS_LIFE,
		"hit_cd": {},
	})


func spawn_wave(pos: Vector2, dir: Vector2, damage: float) -> void:
	waves.append({
		"pos": pos,
		"dir": dir.normalized(),
		"vel": dir.normalized() * 640.0,
		"damage": damage,
		"life": 0.48,
		"hit_ids": {},
	})


func spawn_decoy(pos: Vector2, fuse: float, taunt_radius: float, blast_radius: float, blast_damage: float, freeze_dur: float) -> void:
	decoys.append({
		"pos": pos,
		"fuse": fuse,
		"max_fuse": maxf(fuse, 0.1),
		"taunt_r": taunt_radius,
		"blast_r": blast_radius,
		"blast_dmg": blast_damage,
		"freeze_dur": freeze_dur,
	})


func get_taunt_position_for(ghost_pos: Vector2) -> Dictionary:
	var best_pos := Vector2.ZERO
	var best_d := 999999.0
	var found := false
	for d in decoys:
		var dp: Vector2 = d["pos"]
		var dist := ghost_pos.distance_to(dp)
		if dist <= float(d["taunt_r"]) and dist < best_d:
			best_d = dist
			best_pos = dp
			found = true
	return {"found": found, "pos": best_pos}


func update_projectiles(delta: float, room_rect: Rect2, obstacles: Array[Rect2], ghosts: Array[GhostEntity]) -> void:
	_anim_time += delta

	# 1. 更新弹跳佛珠
	for i in range(beads.size() - 1, -1, -1):
		var b: Dictionary = beads[i]
		b["life"] = float(b["life"]) - delta
		if float(b["life"]) <= 0.0:
			beads.remove_at(i)
			continue

		var hit_cd: Dictionary = b["hit_cd"]
		for k in hit_cd.keys():
			hit_cd[k] = float(hit_cd[k]) - delta
			if float(hit_cd[k]) <= 0.0:
				hit_cd.erase(k)

		var pos: Vector2 = b["pos"]
		var vel: Vector2 = b["vel"]
		var next := pos + vel * delta
		var bounced := false

		if next.x <= room_rect.position.x + GameConfig.BEADS_RADIUS or next.x >= room_rect.end.x - GameConfig.BEADS_RADIUS:
			vel.x = -vel.x
			next.x = clampf(next.x, room_rect.position.x + GameConfig.BEADS_RADIUS, room_rect.end.x - GameConfig.BEADS_RADIUS)
			bounced = true
		if next.y <= room_rect.position.y + GameConfig.BEADS_RADIUS or next.y >= room_rect.end.y - GameConfig.BEADS_RADIUS:
			vel.y = -vel.y
			next.y = clampf(next.y, room_rect.position.y + GameConfig.BEADS_RADIUS, room_rect.end.y - GameConfig.BEADS_RADIUS)
			bounced = true
		if not bounced:
			for obs in obstacles:
				if obs.grow(GameConfig.BEADS_RADIUS).has_point(next):
					if absf(pos.x - obs.get_center().x) / maxf(obs.size.x, 1.0) > absf(pos.y - obs.get_center().y) / maxf(obs.size.y, 1.0):
						vel.x = -vel.x
					else:
						vel.y = -vel.y
					next = pos + vel * delta
					bounced = true
					break

		if bounced:
			b["bounces"] = int(b["bounces"]) - 1
			if int(b["bounces"]) < 0:
				beads.remove_at(i)
				continue

		b["pos"] = next
		b["vel"] = vel

		# 命中女鬼并在鬼群间弹射！
		var removed := false
		for g in ghosts:
			if not is_instance_valid(g) or g.is_dead:
				continue
			var gid := g.get_instance_id()
			if hit_cd.has(gid):
				continue
			if next.distance_to(g.global_position) <= g.get_radius() + GameConfig.BEADS_RADIUS + 4.0:
				hit_cd[gid] = 0.20
				bead_hit_ghost.emit(g, next, float(b["damage"]), bool(b["slow"]))
				b["bounces"] = int(b["bounces"]) - 1
				if int(b["bounces"]) < 0:
					beads.remove_at(i)
					removed = true
					break
				# 优先自动朝最近另一只活鬼弹射，弹珠连环感超爽！
				var next_dir := _find_ricochet_dir(next, gid, ghosts)
				if next_dir.length_squared() > 0.01:
					b["vel"] = next_dir * GameConfig.BEADS_SPEED
				else:
					b["vel"] = (-vel).rotated(randf_range(-0.45, 0.45))
				break
		if removed:
			continue

	# 2. 更新平底锅 Lv3 月牙震荡波
	for i in range(waves.size() - 1, -1, -1):
		var w: Dictionary = waves[i]
		w["life"] = float(w["life"]) - delta
		if float(w["life"]) <= 0.0:
			waves.remove_at(i)
			continue
		var wp: Vector2 = (w["pos"] as Vector2) + (w["vel"] as Vector2) * delta
		w["pos"] = wp
		var hit_ids: Dictionary = w["hit_ids"]
		for g in ghosts:
			if not is_instance_valid(g) or g.is_dead:
				continue
			var gid := g.get_instance_id()
			if hit_ids.has(gid):
				continue
			if wp.distance_to(g.global_position) <= g.get_radius() + 34.0:
				hit_ids[gid] = true
				wave_hit_ghost.emit(g, wp, w["dir"] as Vector2, float(w["damage"]))

	# 3. 更新嘲讽弹簧纸人
	for i in range(decoys.size() - 1, -1, -1):
		var d: Dictionary = decoys[i]
		d["fuse"] = float(d["fuse"]) - delta
		if float(d["fuse"]) <= 0.0:
			var pos: Vector2 = d["pos"]
			var br: float = float(d["blast_r"])
			var dmg: float = float(d["blast_dmg"])
			var frz: float = float(d["freeze_dur"])
			decoys.remove_at(i)
			decoy_exploded.emit(pos, br, dmg, frz)

	queue_redraw()


func _find_ricochet_dir(from_pos: Vector2, ignore_id: int, ghosts: Array[GhostEntity]) -> Vector2:
	var best_pos := Vector2.ZERO
	var best_d := 520.0
	var found := false
	for g in ghosts:
		if not is_instance_valid(g) or g.is_dead or g.get_instance_id() == ignore_id:
			continue
		var d := from_pos.distance_to(g.global_position)
		if d < best_d:
			best_d = d
			best_pos = g.global_position
			found = true
	return (best_pos - from_pos).normalized() if found else Vector2.ZERO


func _draw() -> void:
	# 佛珠绘制
	for b in beads:
		var p: Vector2 = b["pos"]
		var is_slow: bool = bool(b["slow"])
		var col := GameConfig.COLOR_FREEZE if is_slow else GameConfig.COLOR_BEADS
		draw_circle(p + Vector2(0, 6), 8.0, Color(0.02, 0.02, 0.06, 0.35))
		draw_circle(p - Vector2(0, 10), GameConfig.BEADS_RADIUS + 4.0, Color(col.r, col.g, col.b, 0.28))
		draw_circle(p - Vector2(0, 10), GameConfig.BEADS_RADIUS, col)
		draw_circle(p - Vector2(3, 13), 3.2, Color.WHITE)

	# 月牙震荡波绘制
	for w in waves:
		var p: Vector2 = w["pos"]
		var ang := (w["dir"] as Vector2).angle()
		var life := clampf(float(w["life"]) / 0.48, 0.0, 1.0)
		var col := Color(GameConfig.COLOR_TANK.r, GameConfig.COLOR_TANK.g, GameConfig.COLOR_TANK.b, life * 0.9)
		draw_arc(p - Vector2(0, 10), 34.0, ang - 1.1, ang + 1.1, 16, col, 8.0 * life + 2.0)

	# 嘲讽弹簧纸人绘制
	for d in decoys:
		var p: Vector2 = d["pos"]
		var fuse: float = float(d["fuse"])
		var max_fuse: float = float(d["max_fuse"])
		var prog := 1.0 - clampf(fuse / max_fuse, 0.0, 1.0)
		var bob := absf(sin(_anim_time * 12.0)) * 18.0
		var warn_col := GameConfig.COLOR_GHOST if (fuse < 0.65 and int(_anim_time * 18.0) % 2 == 0) else GameConfig.COLOR_DECOY
		# 吸引光圈与爆炸预告圈
		draw_arc(p, float(d["taunt_r"]), 0.0, TAU, 36, Color(GameConfig.COLOR_DECOY.r, GameConfig.COLOR_DECOY.g, GameConfig.COLOR_DECOY.b, 0.16), 1.6)
		draw_arc(p, float(d["blast_r"]) * (0.35 + prog * 0.65), 0.0, TAU, 28, Color(warn_col.r, warn_col.g, warn_col.b, 0.45), 2.5)
		# 阴影与像素符咒纸人本体
		draw_circle(p + Vector2(0, 8), 14.0, Color(0.02, 0.02, 0.06, 0.42))
		var d_tint := Color(1.3, 0.65, 0.72) if (fuse < 0.65 and int(_anim_time * 18.0) % 2 == 0) else Color.WHITE
		if not SpriteAtlas.draw_sheet_frame(self, "res://assets/sprites/prop_decoy.png", 0, 1, p + Vector2(0, 6 - bob), 1.48, false, d_tint):
			draw_rect(Rect2(p.x - 12, p.y - 28 - bob, 24, 28), warn_col)
		if _font != null:
			var t := "%.1f" % fuse
			var sz := _font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 13)
			draw_string(_font, p + Vector2(-sz.x * 0.5, -42 - bob), t, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, warn_col)
