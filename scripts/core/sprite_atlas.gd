class_name SpriteAtlas
extends RefCounted

## 统一像素风资产加载与切帧器（Nearest 锐利像素渲染，支持安全缓存与零报错回退）。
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
	var src := Rect2(fw * float(idx), 0.0, fw, fh)
	var dw := fw * pixel_scale
	var dh := fh * pixel_scale
	var dst := Rect2(dest_bottom_center.x - dw * 0.5, dest_bottom_center.y - dh, dw, dh)
	if flip_x:
		dst = Rect2(dest_bottom_center.x + dw * 0.5, dest_bottom_center.y - dh, -dw, dh)
	canvas.draw_texture_rect_region(tex, dst, src, modulate)
	return true


static func draw_centered_sprite(
	canvas: CanvasItem,
	path: String,
	center: Vector2,
	pixel_scale: float,
	rotation: float = 0.0,
	flip_y: bool = false,
	modulate: Color = Color.WHITE
) -> bool:
	var tex := get_texture(path)
	if tex == null:
		return false
	var sz := tex.get_size() * pixel_scale
	canvas.draw_set_transform(center, rotation, Vector2(1.0, -1.0 if flip_y else 1.0))
	canvas.draw_texture_rect(tex, Rect2(-sz * 0.5, sz), false, modulate)
	canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	return true
