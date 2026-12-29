class_name WorldPhysics
extends RefCounted

## 纯只读非平面世界物理查询层（Phase 1 冻结接口契约，由 Codex 在 Phase 2 完善核心扫掠/寻路算法）。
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
				"surface_z": -64.0,
				"zone": int(sf.get("zone", zone)),
				"slippery": false,
				"in_bounds": in_bounds,
			}
		var sz: float = float(sf.get("z", 0.0))
		if kind == MapSchema.SurfaceKind.SLOPE:
			var axis := str(sf.get("slope_axis", "x"))
			var t := clampf((pos.x - sr.position.x) / maxf(sr.size.x, 1.0), 0.0, 1.0) if axis == "x" else clampf((pos.y - sr.position.y) / maxf(sr.size.y, 1.0), 0.0, 1.0)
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


## 按移动线段扫掠检测边界、高墙、矮障、关闭内闸与深坑首碰（Phase 2 由 Codex 完善亚步进与精确法线）。
## 返回字段：pos, hit_kind, hit_normal, hit_wall, fell_in_pit, surface_z, zone
func sweep(
	from_pos: Vector2,
	to_pos: Vector2,
	foot_z: float,
	radius: float,
	ignore_pit: bool = false,
	ignore_low_wall: bool = false
) -> Dictionary:
	var clamped := clamp_to_bounds(to_pos, radius)
	var sp := sample(clamped, foot_z)
	var hit_kind := MapSchema.HitKind.OUTER_BOUND if clamped != to_pos else MapSchema.HitKind.NONE
	var fell_in_pit := (not ignore_pit) and bool(sp["is_pit"]) and foot_z <= 1.0
	if fell_in_pit:
		hit_kind = MapSchema.HitKind.PIT
	if ignore_low_wall:
		pass
	return {
		"pos": clamped,
		"hit_kind": hit_kind,
		"hit_normal": Vector2.ZERO,
		"hit_wall": {},
		"fell_in_pit": fell_in_pit,
		"surface_z": float(sp["surface_z"]),
		"zone": int(sp["zone"]),
	}


## 射线遮挡检测（高墙全程遮挡巴雷特等直射武器）。
func is_line_blocked(from_pos: Vector2, to_pos: Vector2, _radius: float = 0.0) -> bool:
	if not is_configured():
		return false
	var walls: Array = layout.get("walls", [])
	for w in walls:
		var wd: Dictionary = w
		if int(wd.get("kind", MapSchema.WallKind.LOW_WALL)) != MapSchema.WallKind.HIGH_WALL:
			continue
		if _segment_intersects_rect(from_pos, to_pos, wd["rect"] as Rect2):
			return true
	return false


## 返回指定分区内距离 pos 最近的安全合法落脚点（避开高墙、深坑与关闭内闸）。
func safe_point(pos: Vector2, zone: int, radius: float) -> Vector2:
	if not is_configured():
		return pos
	var zones: Dictionary = layout.get("zones", {})
	var best := clamp_to_bounds(pos, radius)
	var best_d := 999999.0
	var candidates: Array = []
	if zones.has(zone):
		candidates = (zones[zone] as Dictionary).get("safe_points", [])
	for cp in candidates:
		var p: Vector2 = cp
		var d := p.distance_to(pos)
		if d < best_d:
			best_d = d
			best = p
	return best


## 静态路点导航（Phase 2 由 Codex 实现半径膨胀避障与连通图 BFS/A*）。
func next_waypoint(_from_pos: Vector2, to_pos: Vector2, _radius: float) -> Vector2:
	return to_pos


func _segment_intersects_rect(a: Vector2, b: Vector2, rect: Rect2) -> bool:
	var steps := maxi(1, int(ceil(a.distance_to(b) / 24.0)))
	for i in range(steps + 1):
		var p := a.lerp(b, float(i) / float(steps))
		if rect.has_point(p):
			return true
	return false
