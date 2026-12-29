class_name WorldPhysics
extends RefCounted

## 纯只读非平面世界物理查询层。
## 严禁在此文件内产生任何音效、粒子、灯光或房间状态副作用！

var layout: Dictionary = {}
var open_gates: Dictionary = {}


func bind_layout(p_layout: Dictionary, p_open_gates: Dictionary = {}) -> void:
	layout = p_layout
	open_gates = p_open_gates.duplicate()


func set_gate_open(gate_id: String, is_open: bool) -> void:
	open_gates[gate_id] = is_open


func is_gate_open(gate_id: String) -> bool:
	if gate_id.is_empty():
		return true
	return bool(open_gates.get(gate_id, false))


func is_configured() -> bool:
	return not layout.is_empty() and layout.has("surfaces")


func get_zone_at(pos: Vector2) -> int:
	if not is_configured():
		return MapSchema.ZoneId.ZONE_A
	var zones: Dictionary = layout.get("zones", {})
	if zones.has(MapSchema.ZoneId.ZONE_B):
		var zb: Dictionary = zones[MapSchema.ZoneId.ZONE_B]
		if (zb["rect"] as Rect2).has_point(pos):
			return MapSchema.ZoneId.ZONE_B
	return MapSchema.ZoneId.ZONE_A


func clamp_to_bounds(pos: Vector2, radius: float) -> Vector2:
	if not is_configured():
		return pos
	var br: Rect2 = layout.get("bounds_rect", GameConfig.ROOM_RECT)
	return Vector2(
		clampf(pos.x, br.position.x + radius, br.end.x - radius),
		clampf(pos.y, br.position.y + radius, br.end.y - radius)
	)


## 采样指定坐标处的支撑面、高度、深坑状态与所属分区。
## 返回字段：supported, is_pit, surface_z, zone, slippery, in_bounds
func sample(pos: Vector2, _foot_z: float = 0.0) -> Dictionary:
	if not is_configured():
		return {
			"supported": true,
			"is_pit": false,
			"surface_z": 0.0,
			"zone": MapSchema.ZoneId.ZONE_A,
			"slippery": false,
			"in_bounds": true,
		}
	var br: Rect2 = layout.get("bounds_rect", GameConfig.ROOM_RECT)
	var in_bounds := br.has_point(pos)
	var zone := get_zone_at(pos)
	var surfaces: Array = layout.get("surfaces", [])
	# 后添加的表面覆盖先添加的表面（支持在低层底板之上叠加高台、斜坡与深坑）
	for i in range(surfaces.size() - 1, -1, -1):
		var sf: Dictionary = surfaces[i]
		var sr: Rect2 = sf["rect"]
		if not sr.has_point(pos):
			continue
		var kind: int = int(sf["kind"])
		if kind == MapSchema.SurfaceKind.PIT:
			return {
				"supported": false,
				"is_pit": true,
				"surface_z": GameConfig.PIT_SURFACE_Z,
				"zone": int(sf.get("zone", zone)),
				"slippery": false,
				"in_bounds": in_bounds,
			}
		var sz: float = float(sf.get("z", 0.0))
		if kind == MapSchema.SurfaceKind.SLOPE:
			var axis := str(sf.get("slope_axis", "x"))
			var component := Vector2.AXIS_X if axis == "x" else Vector2.AXIS_Y
			var t := (pos[component] - sr.position[component]) / sr.size[component]
			sz = lerpf(float(sf.get("z_start", 0.0)), float(sf.get("z_end", 0.0)), t)
		return {
			"supported": true,
			"is_pit": false,
			"surface_z": sz,
			"zone": int(sf.get("zone", zone)),
			"slippery": bool(sf.get("slippery", false)),
			"in_bounds": in_bounds,
		}
	return {
		"supported": true,
		"is_pit": false,
		"surface_z": 0.0,
		"zone": zone,
		"slippery": false,
		"in_bounds": in_bounds,
	}


## 逐轴保留切向位移，记录首次接触。上坡逐步抬脚，下台阶交给实体积分。
func sweep(
	from_pos: Vector2,
	to_pos: Vector2,
	foot_z: float,
	radius: float,
	ignore_pit: bool = false,
	ignore_low_wall: bool = false
) -> Dictionary:
	if not is_configured():
		return {
			"pos": to_pos, "hit_kind": MapSchema.HitKind.NONE, "hit_normal": Vector2.ZERO,
			"hit_wall": {}, "fell_in_pit": false, "surface_z": 0.0, "zone": MapSchema.ZoneId.ZONE_A,
		}
	var pos := clamp_to_bounds(from_pos, radius)
	var step_size := clampf(radius * 0.5, GameConfig.SWEEP_STEP_MIN, GameConfig.SWEEP_STEP_MAX)
	# 短坡也要保证每步高差不超过可攀高度；从坡侧进入仍需校验台阶。
	for sf in layout.get("surfaces", []):
		if sf.kind != MapSchema.SurfaceKind.SLOPE:
			continue
		var rise := absf(sf.z_end - sf.z_start)
		var rect: Rect2 = sf.rect
		if rise > GameConfig.ELEVATION_STEP_MAX and _segment_intersects_rect(from_pos, to_pos, rect):
			var run := rect.size.x if sf.slope_axis == "x" else rect.size.y
			step_size = minf(step_size, run * GameConfig.ELEVATION_STEP_MAX / rise)
	var steps := maxi(1, ceili(pos.distance_to(to_pos) / step_size))
	var motion := (to_pos - pos) / steps
	var hit := MapSchema.HitKind.OUTER_BOUND if pos != from_pos else MapSchema.HitKind.NONE
	var normal := (pos - from_pos).normalized()
	var wall: Dictionary = {}
	var surface := sample(pos)
	var obstacles := _solids()
	var fell: bool = surface.is_pit and not ignore_pit and foot_z <= GameConfig.PIT_DROP_Z_THRESHOLD
	if fell:
		steps = 0
	for i in steps:
		for axis in 2:
			var target := pos
			target[axis] += motion[axis]
			var next := clamp_to_bounds(target, radius)
			var kind := MapSchema.HitKind.OUTER_BOUND if next != target else MapSchema.HitKind.NONE
			var blocker: Dictionary = {}
			for obstacle in obstacles:
				var low: bool = obstacle.get("kind") == MapSchema.WallKind.LOW_WALL
				if low and (ignore_low_wall or foot_z >= float(obstacle.base_z) + float(obstacle.height)):
					continue
				var rect := (obstacle.rect as Rect2).grow(radius)
				var other := 1 - axis
				if pos[other] <= rect.position[other] or pos[other] >= rect.end[other]:
					continue
				var lo := rect.position[axis]
				var hi := rect.end[axis]
				if pos[axis] <= lo and next[axis] > lo:
					next[axis] = lo
				elif pos[axis] >= hi and next[axis] < hi:
					next[axis] = hi
				elif pos[axis] > lo and pos[axis] < hi:
					var depths := (pos - rect.position).min(rect.end - pos)
					if depths[axis] > depths[other]:
						continue
					next[axis] = lo if pos[axis] < rect.get_center()[axis] else hi
				else:
					continue
				blocker = obstacle
				kind = MapSchema.HitKind.LOW_WALL if low else MapSchema.HitKind.HIGH_WALL
				if not obstacle.has("kind"):
					kind = MapSchema.HitKind.GATE_CLOSED

			var dest := surface if next == pos else sample(next)
			if next != pos and dest.supported and float(dest.surface_z) > foot_z + GameConfig.ELEVATION_STEP_MAX:
				next = pos
				dest = surface
				kind = MapSchema.HitKind.HIGH_WALL
			if kind != MapSchema.HitKind.NONE:
				if hit == MapSchema.HitKind.NONE:
					hit = kind
					wall = blocker
					normal[axis] = signf(next[axis] - target[axis])
				motion[axis] = 0.0
			pos = next
			surface = dest
			if surface.supported:
				foot_z = maxf(foot_z, surface.surface_z)
			elif not ignore_pit and foot_z <= GameConfig.PIT_DROP_Z_THRESHOLD:
				fell = true
				break
		if fell or motion == Vector2.ZERO:
			break
	return {
		"pos": pos,
		"hit_kind": MapSchema.HitKind.PIT if fell else hit,
		"hit_normal": normal,
		"hit_wall": wall,
		"fell_in_pit": fell,
		"surface_z": surface.surface_z,
		"zone": surface.zone,
	}


func _solids() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	result.assign(layout.get("walls", []))
	for gate in layout.get("gates", []):
		if not is_gate_open(gate.id):
			result.append(gate)
	return result


func is_line_blocked(from_pos: Vector2, to_pos: Vector2, radius: float = 0.0) -> bool:
	if not is_configured():
		return false
	for obstacle in _solids():
		if obstacle.get("kind") == MapSchema.WallKind.LOW_WALL:
			continue
		if _segment_intersects_rect(from_pos, to_pos, (obstacle.rect as Rect2).grow(radius)):
			return true
	return false


func _crosses_pit(a: Vector2, b: Vector2, radius: float) -> bool:
	for sf in layout.surfaces:
		if sf.kind == MapSchema.SurfaceKind.PIT:
			if _segment_intersects_rect(a, b, (sf.rect as Rect2).grow(radius)):
				return true
	return false


func _safe(pos: Vector2, zone: int, radius: float) -> bool:
	var surface := sample(pos)
	if not surface.supported or surface.zone != zone or clamp_to_bounds(pos, radius) != pos:
		return false
	for obstacle in _solids():
		if (obstacle.rect as Rect2).grow(radius).has_point(pos):
			return false
	return not _crosses_pit(pos, pos, radius)


func safe_point(pos: Vector2, zone: int, radius: float) -> Vector2:
	if not is_configured():
		return pos
	var region: Dictionary = layout.get("zones", {}).get(zone, {})
	var bounds: Rect2 = layout.get("bounds_rect", GameConfig.ROOM_RECT)
	var area := bounds.grow(-radius).intersection(region.get("rect", bounds))
	var best := Vector2.INF
	var best_d := INF
	for candidate: Vector2 in region.get("safe_points", []):
		var d := candidate.distance_squared_to(pos)
		if d < best_d and candidate == candidate.clamp(area.position, area.end) and _safe(candidate, zone, radius):
			best = candidate
			best_d = d
	if best.is_finite():
		return best
	var origin := pos.clamp(area.position, area.end)
	if _safe(origin, zone, radius):
		return origin
	var spacing := GameConfig.SAFE_GRID_STEP
	for y in range(ceili(area.size.y / spacing) + 1):
		for x in range(ceili(area.size.x / spacing) + 1):
			var point := (area.position + Vector2(x, y) * spacing).min(area.end)
			var d := point.distance_squared_to(pos)
			if d < best_d and _safe(point, zone, radius):
				best = point
				best_d = d
	if not best.is_finite():
		push_error("No safe point in zone %s" % zone)
	return best


func _walkable(a: Vector2, b: Vector2, radius: float) -> bool:
	# 与墙接触仍可沿切向行走。
	if is_line_blocked(a, b, maxf(0.0, radius - GameConfig.NAV_CONTACT_MARGIN)) or _crosses_pit(a, b, radius):
		return false
	var start_z: float = sample(a).surface_z
	for sf in layout.surfaces:
		if sf.kind == MapSchema.SurfaceKind.PIT:
			continue
		var peak := maxf(sf.z_start, sf.z_end) if sf.kind == MapSchema.SurfaceKind.SLOPE else float(sf.get("z", 0.0))
		if peak > start_z + GameConfig.ELEVATION_STEP_MAX and _segment_intersects_rect(a, b, sf.rect):
			return sweep(a, b, start_z, radius, true, true).hit_kind == MapSchema.HitKind.NONE
	return true


func next_waypoint(from_pos: Vector2, to_pos: Vector2, radius: float) -> Vector2:
	if not is_configured() or _walkable(from_pos, to_pos, radius):
		return to_pos
	var nodes := {}
	var start := ""
	var nearest := INF
	for node in layout.get("waypoints", []):
		if not is_gate_open(node.get("requires_gate", "")):
			continue
		nodes[node.id] = node
		var d := from_pos.distance_squared_to(node.pos)
		if d < nearest and _walkable(from_pos, node.pos, radius):
			nearest = d
			start = node.id
	if start.is_empty():
		return from_pos

	# BFS 记录每条路径的第一跳，取最先能直达目标的节点。
	var queue: Array[String] = [start]
	var first := {start: start}
	var cursor := 0
	while cursor < queue.size():
		var id := queue[cursor]
		cursor += 1
		var node: Dictionary = nodes[id]
		if _walkable(node.pos, to_pos, radius):
			var hop: Vector2 = nodes[first[id]].pos
			return hop if _walkable(from_pos, hop, radius) else nodes[start].pos
		for neighbor in node.neighbors:
			if first.has(neighbor) or not nodes.has(neighbor):
				continue
			if not _walkable(node.pos, nodes[neighbor].pos, radius):
				continue
			first[neighbor] = neighbor if id == start else first[id]
			queue.append(neighbor)
	return nodes[start].pos


func _segment_intersects_rect(a: Vector2, b: Vector2, rect: Rect2) -> bool:
	var enter := 0.0
	var leave := 1.0
	for axis in 2:
		var travel := b[axis] - a[axis]
		if travel == 0.0:
			if a[axis] < rect.position[axis] or a[axis] > rect.end[axis]:
				return false
			continue
		var t0 := (rect.position[axis] - a[axis]) / travel
		var t1 := (rect.end[axis] - a[axis]) / travel
		enter = maxf(enter, minf(t0, t1))
		leave = minf(leave, maxf(t0, t1))
		if enter > leave:
			return false
	return true
