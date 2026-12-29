class_name MapSchema
extends RefCounted

## 非平面地图统一数据契约（Phase 1 冻结版本）。
## 所有坐标统一为世界坐标（基于 GameConfig.ROOM_RECT），供物理、渲染、AI 路点与小地图共用同一真相源。

const ELEV_LOW := 0.0
const ELEV_HIGH := 32.0
const LOW_WALL_HEIGHT := 18.0
const HIGH_WALL_HEIGHT := 999.0

enum SurfaceKind {
	FLOOR,
	SLOPE,
	PIT,
}

enum WallKind {
	LOW_WALL,  # 矮障：脚底相对支撑面净空 >= height（18px）即可跳越
	HIGH_WALL, # 高墙：全程阻挡玩家、鬼与直射射线，严禁跳越
}

enum HitKind {
	NONE,
	OUTER_BOUND,
	HIGH_WALL,
	LOW_WALL,
	PIT,
	GATE_CLOSED,
}

enum ZoneId {
	ZONE_A = 0,
	ZONE_B = 1,
}


static func make_surface(
	rect: Rect2,
	kind: int,
	zone: int,
	z_val: float = 0.0,
	z_end: float = 0.0,
	slope_axis: String = "x",
	slippery: bool = false,
	style: String = "key_deck",
	label: String = ""
) -> Dictionary:
	return {
		"rect": rect,
		"kind": kind,
		"zone": zone,
		"z": z_val,
		"z_start": z_val,
		"z_end": z_end if kind == SurfaceKind.SLOPE else z_val,
		"slope_axis": slope_axis,
		"slippery": slippery,
		"style": style,
		"label": label,
	}


static func make_wall(
	rect: Rect2,
	kind: int,
	base_z: float,
	zone: int,
	style: String = "key_pillar"
) -> Dictionary:
	return {
		"rect": rect,
		"kind": kind,
		"base_z": base_z,
		"height": HIGH_WALL_HEIGHT if kind == WallKind.HIGH_WALL else LOW_WALL_HEIGHT,
		"zone": zone,
		"style": style,
	}


static func make_gate(
	id: String,
	rect: Rect2,
	from_zone: int,
	to_zone: int,
	pad_pos: Vector2,
	pad_radius: float = 42.0,
	auto_open_time: float = 9.0,
	label: String = "GATE"
) -> Dictionary:
	return {
		"id": id,
		"rect": rect,
		"from_zone": from_zone,
		"to_zone": to_zone,
		"pad_pos": pad_pos,
		"pad_radius": pad_radius,
		"auto_open_time": auto_open_time,
		"label": label,
	}


static func make_waypoint(
	id: String,
	pos: Vector2,
	z_val: float,
	zone: int,
	neighbors: Array[String],
	requires_gate: String = ""
) -> Dictionary:
	return {
		"id": id,
		"pos": pos,
		"z": z_val,
		"zone": zone,
		"neighbors": neighbors,
		"requires_gate": requires_gate,
	}


## 构造可冲刺附着并调色融体的场景物体（SHAPE UP 核心拟态契约）。
static func make_mimic_prop(
	id: String,
	pos: Vector2,
	z_val: float,
	zone: int,
	size: Vector2,
	shape: String,
	color: Color,
	label: String = ""
) -> Dictionary:
	return {
		"id": id,
		"pos": pos,
		"z": z_val,
		"zone": zone,
		"size": size,
		"shape": shape, # "keycap" | "switch" | "duck" | "roll" | "gear" | "vase"
		"color": color,
		"hue": color.h,
		"label": label,
	}

