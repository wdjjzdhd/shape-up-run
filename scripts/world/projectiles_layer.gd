class_name ProjectilesLayer
extends Node2D

## 轻量投射物层：当前仅保留平底锅 Lv3 质变发射的「月牙震荡波」。

signal wave_hit_ghost(ghost: GhostEntity, pos: Vector2, dir: Vector2, damage: float)

var waves: Array[Dictionary] = []


func _ready() -> void:
	z_index = 16


func clear_all() -> void:
	waves.clear()
	queue_redraw()


func spawn_wave(pos: Vector2, dir: Vector2, damage: float) -> void:
	waves.append({
		"pos": pos,
		"dir": dir.normalized(),
		"vel": dir.normalized() * 640.0,
		"damage": damage,
		"life": 0.48,
		"hit_ids": {},
	})


func update_projectiles(delta: float, _room_rect: Rect2, _obstacles: Array[Rect2], ghosts: Array[GhostEntity], physics: WorldPhysics = null) -> void:
	for i in range(waves.size() - 1, -1, -1):
		var w: Dictionary = waves[i]
		w["life"] = float(w["life"]) - delta
		if float(w["life"]) <= 0.0:
			waves.remove_at(i)
			continue
		var prev_pos: Vector2 = w["pos"]
		var wp: Vector2 = prev_pos + (w["vel"] as Vector2) * delta
		if physics != null and physics.is_line_blocked(prev_pos, wp):
			waves.remove_at(i)
			continue
		w["pos"] = wp
		var hit_ids: Dictionary = w["hit_ids"]
		for g in ghosts:
			if not is_instance_valid(g) or g.is_dead:
				continue
			var gid := g.get_instance_id()
			if hit_ids.has(gid):
				continue
			if wp.distance_to(g.global_position) <= g.get_radius() + 34.0:
				if physics != null and physics.is_line_blocked(wp, g.global_position):
					continue
				hit_ids[gid] = true
				wave_hit_ghost.emit(g, wp, w["dir"] as Vector2, float(w["damage"]))
	queue_redraw()


func _draw() -> void:
	for w in waves:
		var p: Vector2 = w["pos"]
		var ang := (w["dir"] as Vector2).angle()
		var life := clampf(float(w["life"]) / 0.48, 0.0, 1.0)
		var col := Color(GameConfig.COLOR_GOLD.r, GameConfig.COLOR_GOLD.g, GameConfig.COLOR_GOLD.b, life * 0.92)
		draw_arc(p - Vector2(0, 10), 34.0, ang - 1.1, ang + 1.1, 16, col, 8.0 * life + 2.0)
