class_name SpriteAtlas
extends RefCounted

## 统一像素风资产加载与切帧器（Nearest 锐利像素渲染，支持安全缓存与变换恢复）。
## 所有纹理路径收口此处，便于后续替换或扩充新帧。

static var _cache: Dictionary = {}


static func get_texture(path: String) -> Texture2D:
	if _cache.has(path):
		return _cache[path] as Texture2D
	if not ResourceLoader.exists(path):
		return null
	var tex := load(path) as Texture2D
	_cache[path] = tex
	return tex


static func draw_sheet_frame(
	canvas: CanvasItem,
	sheet_path: String,
	frame_index: int,
	frame_count: int,
	dest_bottom_center: Vector2,
	pixel_scale: float,
	flip_x: bool = false,
	modulate: Color = Color.WHITE
) -> bool:
	var tex := get_texture(sheet_path)
	if tex == null or frame_count <= 0:
		return false
	var fw := float(tex.get_width()) / float(frame_count)
	var fh := float(tex.get_height())
	var idx := clampi(frame_index, 0, frame_count - 1)
	# 使用正尺寸目标矩形 + 负宽源区域做镜像，避免 GL Compatibility 负宽目标矩形裁剪偏移
	var src := Rect2(fw * float(idx), 0.0, -fw if flip_x else fw, fh)
	var dw := fw * pixel_scale
	var dh := fh * pixel_scale
	var dst := Rect2(dest_bottom_center.x - dw * 0.5, dest_bottom_center.y - dh, dw, dh)
	canvas.draw_texture_rect_region(tex, dst, src, modulate)
	return true


static func draw_centered_sprite(
	canvas: CanvasItem,
	path: String,
	center: Vector2,
	pixel_scale: float,
	rotation: float = 0.0,
	flip_y: bool = false,
	modulate: Color = Color.WHITE,
	restore_pos: Vector2 = Vector2.ZERO,
	restore_scale: Vector2 = Vector2.ONE
) -> bool:
	var tex := get_texture(path)
	if tex == null:
		return false
	var sz := tex.get_size() * pixel_scale
	canvas.draw_set_transform(center, rotation, Vector2(1.0, -1.0 if flip_y else 1.0))
	canvas.draw_texture_rect(tex, Rect2(-sz * 0.5, sz), false, modulate)
	# 精确恢复调用前的外层变换，避免覆盖 Z 轴跳跃偏移与挤压缩放
	canvas.draw_set_transform(restore_pos, 0.0, restore_scale)
	return true
