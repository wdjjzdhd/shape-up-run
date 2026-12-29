class_name MapCatalog
extends RefCounted

enum Layout { COURT, MARSH, RUINS, RING, STREET, ISLANDS, TEA, HALL }

# 所有坐标相对大厅中心。柱基使用左上角，机关使用中心。
# 连跳间距按基础移速、弹簧水平衰减和落地前的触发高度取约 490px。
const PLANS := [
	{
		"stone": Color("#303440"), "accent": Color("#84704a"), "dust": Color("#df9054"),
		"blocks": [Rect2(-660, -400, 240, 88), Rect2(420, -400, 240, 88),
			Rect2(-660, 260, 240, 88), Rect2(420, 260, 240, 88)],
		"mud": [Rect2(-820, -98, 138, 196), Rect2(682, -98, 138, 196)],
		"pads": [Vector2(0, 480), Vector2.ZERO, Vector2(0, -480), Vector2(-490, 0), Vector2(490, 0)],
		"teeth": [Vector2(-228, 208), Vector2(228, 208), Vector2(-228, -160), Vector2(228, -160)],
		"lock": Vector2(700, -188),
		"loot": [Vector2(-490, 148), Vector2(312, 372), Vector2(-320, -382)],
	},
	{
		"stone": Color("#24363c"), "accent": Color("#518478"), "dust": Color("#b7e49b"),
		"blocks": [Rect2(-824, -372, 188, 76), Rect2(636, -372, 188, 76),
			Rect2(-412, 266, 178, 72), Rect2(234, 266, 178, 72)],
		"mud": [Rect2(-884, -108, 324, 216), Rect2(-420, -108, 350, 216),
			Rect2(70, -108, 350, 216), Rect2(560, -108, 324, 216)],
		"pads": [Vector2(-490, 440), Vector2(-490, -50), Vector2(0, 200),
			Vector2(490, 440), Vector2(490, -50), Vector2(0, -290)],
		"teeth": [Vector2(-490, 196), Vector2(490, 196), Vector2(0, 64), Vector2(0, -64)],
		"lock": Vector2(-318, -376),
		"loot": [Vector2(684, 276), Vector2(-726, -192), Vector2(310, -168)],
	},
	{
		"stone": Color("#342e47"), "accent": Color("#9174ad"), "dust": Color("#ded3af"),
		"blocks": [Rect2(-760, -184, 100, 88), Rect2(-464, -410, 108, 72),
			Rect2(-300, -146, 92, 76), Rect2(152, -438, 108, 94), Rect2(390, -152, 100, 72),
			Rect2(692, -362, 92, 86), Rect2(-694, 256, 96, 82), Rect2(-344, 142, 104, 76),
			Rect2(76, 254, 92, 100), Rect2(324, 90, 98, 72), Rect2(656, 278, 106, 76)],
		"mud": [Rect2(-156, 66, 152, 82), Rect2(486, 260, 112, 142)],
		"pads": [Vector2(-734, 8), Vector2(-244, 8), Vector2(246, 8), Vector2(736, 8),
			Vector2(-374, 414), Vector2(386, 384)],
		"teeth": [Vector2(-490, 8), Vector2.ZERO, Vector2(490, 8), Vector2(200, -138)],
		"lock": Vector2(612, -320),
		"loot": [Vector2(-534, 274), Vector2(224, 194), Vector2(-146, -346)],
	},
	{
		"stone": Color("#283343"), "accent": Color("#518793"), "dust": Color("#9fdef2"),
		"blocks": [Rect2(-370, -174, 244, 68), Rect2(126, -174, 244, 68),
			Rect2(-370, 106, 244, 68), Rect2(126, 106, 244, 68)],
		"mud": [Rect2(-102, -86, 204, 172)],
		"pads": [Vector2(-490, 0), Vector2(490, 0), Vector2(-490, 490), Vector2(490, 490),
			Vector2(-490, -490), Vector2(490, -490)],
		"teeth": [Vector2(-264, 0), Vector2(264, 0), Vector2(0, 158), Vector2(0, -158)],
		"lock": Vector2(-168, 0),
		"loot": [Vector2(168, 0), Vector2(728, -106), Vector2(0, 342)],
	},
	{
		"stone": Color("#3b2b39"), "accent": Color("#ab604d"), "dust": Color("#ffc16e"),
		"blocks": [Rect2(-770, -366, 168, 66), Rect2(602, -366, 168, 66),
			Rect2(-504, -132, 168, 76), Rect2(336, -132, 168, 76),
			Rect2(-268, 74, 122, 84), Rect2(146, 74, 122, 84),
			Rect2(-552, 278, 120, 76), Rect2(432, 278, 120, 76),
			Rect2(-96, 328, 192, 72), Rect2(-86, -172, 172, 72)],
		"mud": [Rect2(-826, 8, 132, 218), Rect2(694, 8, 132, 218)],
		"pads": [Vector2(-346, 346), Vector2.ZERO, Vector2(346, -346),
			Vector2(346, 346), Vector2(-346, -346)],
		"teeth": [Vector2(-166, -166), Vector2(166, -166), Vector2(-198, 198), Vector2(198, 198)],
		"lock": Vector2(528, -428),
		"loot": [Vector2(-602, 220), Vector2(564, 8), Vector2(-542, -410)],
	},
	{
		"stone": Color("#36313a"), "accent": Color("#9f784d"), "dust": Color("#ffb474"),
		"blocks": [Rect2(-716, -170, 116, 84), Rect2(600, -170, 116, 84),
			Rect2(-714, 186, 116, 84), Rect2(598, 186, 116, 84)],
		"mud": [Rect2(-560, -364, 112, 756), Rect2(-76, -364, 152, 756), Rect2(448, -364, 112, 756),
			Rect2(-448, -192, 372, 96), Rect2(76, -192, 372, 96),
			Rect2(-448, 138, 372, 96), Rect2(76, 138, 372, 96)],
		"pads": [Vector2(-735, 20), Vector2(-245, 20), Vector2(245, 20), Vector2(735, 20),
			Vector2(-245, 510), Vector2(245, 510), Vector2(-245, -470), Vector2(245, -470)],
		"teeth": [Vector2(-245, 282), Vector2(245, 282), Vector2(-245, -72), Vector2(245, -72),
			Vector2(-122, 20), Vector2(122, 20)],
		"lock": Vector2(738, -316),
		"loot": [Vector2(-774, 358), Vector2(366, 322), Vector2(-352, -356)],
	},
	{
		"stone": Color("#583b3b"), "accent": Color("#ba7960"), "dust": Color("#ffc2cd"),
		"blocks": [], "mud": [], "teeth": [],
		"pads": [Vector2(-490, 186), Vector2(0, 186), Vector2(490, 186)],
		"loot": [Vector2(-266, -156), Vector2(266, -156)],
	},
	{
		"stone": Color("#382331"), "accent": Color("#bb7749"), "dust": Color("#ff8251"),
		"blocks": [Rect2(-444, -448, 152, 94), Rect2(292, -448, 152, 94),
			Rect2(-444, -150, 152, 94), Rect2(292, -150, 152, 94),
			Rect2(-444, 128, 152, 94), Rect2(292, 128, 152, 94),
			Rect2(-444, 386, 152, 94), Rect2(292, 386, 152, 94)],
		"mud": [Rect2(-782, -82, 142, 266), Rect2(640, -82, 142, 266)],
		"pads": [Vector2(0, 490), Vector2.ZERO, Vector2(0, -490),
			Vector2(-626, 356), Vector2(626, 356), Vector2(-626, -134), Vector2(626, -134)],
		"teeth": [Vector2(-104, 262), Vector2(104, 262), Vector2(0, 206),
			Vector2(-104, -196), Vector2(104, -196), Vector2(0, -154)],
		"lock": Vector2(0, -376),
		"loot": [Vector2(-564, 18), Vector2(564, 18), Vector2(0, 342)],
	},
]

const EXTRA_SPIKES := [Vector2(-842, -472), Vector2(842, -472), Vector2(-766, 468),
	Vector2(766, 468), Vector2(148, -482)]
const PAD_RADIUS := GameConfig.SPRING_PAD_RADIUS + 4.0
const SPIKE_RADIUS := GameConfig.SPIKE_DAMAGE_RADIUS + 3.0
const LOCK_RADIUS := GameConfig.LOCK_PAD_RADIUS + 6.0
const WEAPON_CHANCE := 0.65
const ITEM_CUTOFFS := [0.34, 0.68]
const WEAPON_CUTOFFS := [0.24, 0.48, 0.66, 0.84]
const MAX_MUD := 18
const MIN_LIFE := 0.1
const BOUNCE_DECAY := 4.5
const BOB_RATE := 3.8
const TRIGGER_WIDTH := GameConfig.DOOR_WIDTH * 0.88
const TRIGGER_TOP := 10.0
const TRIGGER_HEIGHT := GameConfig.DOOR_TRIGGER_DEPTH + 12.0
const DOOR_SPAN := 0.56

const INK := Color("#100e1c")
const GOLD := Color("#dba458")
const COPPER := Color("#945032")
const IVORY := Color("#ffebac")
const RED := Color("#ba3042")
const IRON := Color("#505168")
const JADE := Color("#53816b")
const POOL := Color("#252039")
const RIPPLE := Color("#75548e")
const LACQUER := Color("#781f36")
const TIMBER := Color("#714236")
const PIXEL := 2
const STEP := Vector2.ONE * PIXEL
const BOB_HEIGHT := 5.0
const RISE := 12.0
const FLAME_RATE := 3.6
const HALO_SIZE := 202.0
const GLOW := Color("#ff741a70")
const DUST_COUNT := 66
const DRIFT := Vector2(24, 36)
const SWAY := 19.0
const GATE_FONT := 20
const SUB_FONT := 15
const GATE_LABEL := Vector2(0, -51)
const GATE_SUB := Vector2(0, -24)
const ENTER := Vector2(0, 22)
const SEAL_FONT := 16
const LABEL_COLOR := Color("#fff1da")
const PICKUP_OFFSET := Vector2(0, -12)
const PICKUP_TEXT := Vector2(0, 6)
const PICKUP_SIZE := 28.0
const PICKUP_GLOW := 92.0
const MUD_ALPHA := 0.76
const LIGHT_OFFSET := Vector2(0, -50)
const WALL_LIGHT := Vector2(0, -52)
const BRIDGES := [-490, 0, 490]
const PICKUP_COUNT := 2
const PICKUP_ROTATION := PI * 0.25
const PORTAL_ALPHA := 0.5
const PANEL_TINT := 0.16
const DUST_VARIATION := 0.5
const WALL_PAD := Vector2(48, 144)
const PILLAR_LIGHTS := [Layout.COURT, Layout.STREET, Layout.HALL]


static func choose(number: int, archetype: String, offset: int) -> int:
	if number == GameConfig.VICTORY_ROOM_COUNT:
		return Layout.HALL
	if archetype == "rest":
		return Layout.TEA
	return posmod(number - 1 + offset, Layout.TEA)


# 在半分辨率画布上烘焙地形。使用独立随机流，避免装饰扰动战斗随机数。
var _image: Image
var _rng := RandomNumberGenerator.new()
var _stone: Color
var _accent: Color
var _center: Vector2i


func bake(theme: int, number: int, safe: bool, gates: Array[Dictionary], room: Rect2) -> ImageTexture:
	var plan: Dictionary = PLANS[theme]
	_rng.seed = hash(Vector2i(theme, number))
	_stone = plan.stone
	_accent = plan.accent
	_center = Vector2i((room.size * 0.5 + WALL_PAD) / PIXEL)
	_image = Image.create_empty(_center.x * 2, _center.y * 2, false, Image.FORMAT_RGBA8)
	var floor_area := Rect2i(Vector2i(WALL_PAD / PIXEL), Vector2i(room.size / PIXEL))
	_tiles(floor_area, _stone, theme == Layout.TEA)
	_inlay(theme, floor_area)
	_walls(floor_area)
	for gate in gates:
		_frame(Vector2i(int((gate.center_x - room.position.x) / PIXEL) + floor_area.position.x, floor_area.position.y))
	if not safe:
		for pool: Rect2 in plan.mud:
			_water(_local(pool))
		if theme == Layout.MARSH:
			for x in BRIDGES:
				_bridge(_center + Vector2i(x / PIXEL, 0))
		for base: Rect2 in plan.blocks:
			_altar(_local(base), theme)
	var texture := ImageTexture.create_from_image(_image)
	_image = null
	return texture


func _local(area: Rect2) -> Rect2i:
	return Rect2i(_center + Vector2i(area.position / PIXEL), Vector2i(area.size / PIXEL))


func _box(p: Vector2i, w: int, h: int, color: Color) -> void:
	_image.fill_rect(Rect2i(p, Vector2i(w, h)), color)


func _tiles(area: Rect2i, tone: Color, wood := false) -> void:
	var pitch := Vector2i(96, 12) if wood else Vector2i(48, 32)
	_image.fill_rect(area, tone.darkened(0.42))
	for y in range(area.position.y, area.end.y, pitch.y):
		var shift := (y / pitch.y % 2) * pitch.x / 2
		for x in range(area.position.x - shift, area.end.x, pitch.x):
			var tile := Rect2i(Vector2i(x, y), pitch).intersection(area)
			if tile.size.x < 5 or tile.size.y < 4:
				continue
			var c := tone.lerp(INK, _rng.randf_range(0.0, 0.23))
			var p := tile.position
			_image.fill_rect(tile.grow(-1), c)
			_box(p + Vector2i.ONE, tile.size.x - 3, 1, c.lightened(0.09))
			_box(p + Vector2i(1, 2), 1, tile.size.y - 4, c.lightened(0.035))
			for i in range(6):
				var q := p + Vector2i(_rng.randi_range(2, tile.size.x-3), _rng.randi_range(2, tile.size.y-2))
				var width := _rng.randi_range(6, 36) if wood else _rng.randi_range(1, 5)
				_box(q, mini(width, tile.end.x-q.x), 1, c.lightened(0.046) if i % 2 else c.darkened(0.15))
			if wood or tile.size.x < 20 or tile.size.y < 16:
				continue
			match _rng.randi_range(0, 9):
				0, 1:
					_crack(p + Vector2i(tile.size.x / 2, 0), 6, c.darkened(0.46))
				2:
					for i in range(10):
						_box(p + Vector2i(_rng.randi_range(1, 14), _rng.randi_range(1, 5)), 3, 2, c.lerp(JADE, _rng.randf_range(0.16, 0.42)))
				3:
					_box(p + Vector2i(6, 10), 13, 4, c.darkened(0.25))
					_box(p + Vector2i(4, 12), 11, 3, c.darkened(0.25))
					_box(p + Vector2i(6, 13), 5, 1, c.lightened(0.14))


func _crack(p: Vector2i, steps: int, color: Color) -> void:
	var direction := -1 if _rng.randf() < 0.5 else 1
	for i in steps:
		var dx := _rng.randi_range(-1, 2) * direction
		_box(p, 2, 2, color)
		if i == steps / 2:
			for j in range(4):
				_box(p + Vector2i(-direction * j, j), 1, 2, color)
		p += Vector2i(dx, 2)


func _diamond(p: Vector2i, radius: int, color: Color) -> void:
	for x in range(-radius, radius+1):
		var dy := radius - absi(x)
		for sign_y in [-1, 1]:
			_box(p + Vector2i(x, dy*sign_y), 2, 2, color)


func _inlay(theme: int, area: Rect2i) -> void:
	var trim := _stone.lerp(_accent, 0.56)
	match theme:
		Layout.COURT:
			for side in [-1, 1]:
				_box(_center + Vector2i(72*side, -336), 2, 672, trim)
				_box(_center + Vector2i(-512, 60*side), 1024, 2, trim)
			for i in range(160):
				var leaf := _center + Vector2i(_rng.randi_range(-496, 496), _rng.randi_range(-312, 312))
				_box(leaf, 4, 2, COPPER)
				_box(leaf+Vector2i(2, -1), 3, 1, _accent)
		Layout.MARSH:
			for x in BRIDGES:
				for y in range(-304, 320, 32):
					_box(_center+Vector2i(x/PIXEL-20, y), 40, 1, trim)
		Layout.TEA:
			_tea_house()
		Layout.RUINS:
			for radius in [72, 78, 126]:
				_diamond(_center, radius, trim)
			for i in range(16):
				var ray := Vector2.RIGHT.rotated(i*TAU/16)
				var p := _center + Vector2i(ray*104)
				_diamond(p, 8, _accent)
				_box(p-Vector2i(1, 5), 3, 11, trim)
		Layout.RING:
			for radius in [214, 220, 296, 302]:
				for deg in range(1800):
					var ray := Vector2.RIGHT.rotated(deg*TAU/1800)
					_box(_center + Vector2i(ray*Vector2(1.48, 1)*radius), 2, 2, trim)
		Layout.STREET:
			for x in range(-278, 279, 4):
				for side in [-1, 1]:
					for offset in [-48, 48]:
						_box(_center+Vector2i(x, x*side+offset), 4, 4, trim)
		Layout.ISLANDS:
			for pad: Vector2 in PLANS[theme].pads:
				for radius in [40, 44]:
					_diamond(_center+Vector2i(pad/PIXEL), radius, trim)
		Layout.HALL:
			_tiles(Rect2i(_center.x-92, area.position.y, 184, area.size.y), LACQUER.darkened(0.2), true)
			for side in [-1, 1]:
				for x in [76, 82, 88]:
					_box(_center+Vector2i(x*side, -336), 2, 672, _accent)
				for y in range(-320, 330, 32):
					_diamond(_center+Vector2i(64*side, y), 6, GOLD)
			for y in range(-288, 300, 96):
				_diamond(_center+Vector2i(0, y), 44, RED)
				_diamond(_center+Vector2i(0, y), 36, _accent)


func _tea_house() -> void:
	# 茶席、杯盏和门边伸入的樱枝均为地面装饰。
	for spot: Vector2 in TEA_LAMPS:
		var p := _center + Vector2i(spot / PIXEL)
		_box(p + Vector2i(-44, 16), 88, 44, LACQUER.darkened(0.25))
		_box(p + Vector2i(-42, 18), 84, 40, _accent)
		_box(p + Vector2i(-41, 19), 82, 38, TIMBER.darkened(0.22))
		for x in [-32, 22]:
			var cup := p + Vector2i(x, 32)
			_box(cup, 12, 7, INK)
			_box(cup + Vector2i(2, -2), 8, 8, IVORY)
			_box(cup + Vector2i(3, -1), 6, 3, JADE)
		_box(p + Vector2i(-3, 10), 6, 24, INK)
		_box(p + Vector2i(-10, 31), 20, 5, INK)
		_box(p + Vector2i(-8, 31), 16, 2, GOLD)
	for side in [-1, 1]:
		for end in [-1, 1]:
			var branch := _center + Vector2i(side * 510, end * 246)
			for i in range(52):
				_box(branch, 6, 7 if i < 20 else 4, INK)
				if i % 9 == 0:
					var twig := branch
					for j in range(14):
						twig += Vector2i(-side, end * (2 if i % 2 else -2))
						_box(twig, 2, 3, INK)
					for j in range(22):
						var petal := twig + Vector2i(_rng.randi_range(-14, 14), _rng.randi_range(-10, 10))
						_box(petal, 5, 4, RED.lerp(PLANS[Layout.TEA].dust, _rng.randf_range(0.2, 0.8)))
				branch += Vector2i(-3 * side, _rng.randi_range(-2, 2))


func _walls(area: Rect2i) -> void:
	var wall := int(GameConfig.WALL_THICKNESS / PIXEL)
	var face := int(GameConfig.WALL_FACE_HEIGHT / PIXEL)
	var outer := area.grow(wall)
	outer.position.y -= face
	outer.size.y += face
	_tiles(Rect2i(outer.position, Vector2i(outer.size.x, wall+face)), IRON.darkened(0.33))
	_tiles(Rect2i(outer.position+Vector2i(0, wall), Vector2i(outer.size.x, face)), _stone.darkened(0.24))
	for x in WALL_LAMPS:
		var hook := Vector2i(_center.x + x / PIXEL, area.position.y - face)
		_box(hook - Vector2i(2, 0), 4, 18, INK)
		_box(hook - Vector2i(1, 0), 2, 18, GOLD)
	_box(outer.position+Vector2i(0, wall-3), outer.size.x, 4, INK)
	_box(outer.position+Vector2i(0, wall-4), outer.size.x, 1, _accent)
	for x in [outer.position.x, area.end.x]:
		_tiles(Rect2i(x, area.position.y, wall, area.size.y), IRON.darkened(0.3))
	_tiles(Rect2i(outer.position.x, area.end.y, outer.size.x, wall), IRON.darkened(0.3))
	for i in range(10):
		var c := INK.lerp(_stone, i*0.086)
		var edge := area.grow(-i)
		_box(edge.position, edge.size.x, 1, c)
		_box(edge.position, 1, edge.size.y, c)
		_box(Vector2i(edge.end.x-1, edge.position.y), 1, edge.size.y, c)
		_box(Vector2i(edge.position.x, edge.end.y-1), edge.size.x, 1, c)


func _frame(p: Vector2i) -> void:
	var half := int(GameConfig.DOOR_WIDTH / PIXEL / 2)
	var h := int(GameConfig.DOOR_HEIGHT / PIXEL)
	_box(p+Vector2i(-half, -h), half*2, h, INK)
	for side in [-1, 1]:
		var post := p+Vector2i((half+6)*side, -h-9)
		_box(post-Vector2i(8, 0), 16, h+11, INK)
		_box(post-Vector2i(6, 0), 12, h+9, IRON)
		_box(post-Vector2i(5, 0), 3, h+8, IRON.lightened(0.23))
		for y in [7, h-2, h+6]:
			_box(post+Vector2i(-10, y), 20, 5, INK)
			_box(post+Vector2i(-9, y), 18, 2, GOLD if y==7 else IRON)
		_box(post+Vector2i(10*side-6, -10), 12, 5, INK)
	_box(p+Vector2i(-half-22, -h-16), 2*half+44, 9, INK)
	_box(p+Vector2i(-half-19, -h-14), 2*half+38, 3, RED)
	_box(p+Vector2i(-half-15, -h-7), 2*half+30, 4, LACQUER)
	_diamond(p+Vector2i(0, -h-9), 7, GOLD)


func _water(area: Rect2i) -> void:
	_image.fill_rect(area, INK)
	_image.fill_rect(area.grow(-2), RIPPLE.darkened(0.32))
	_image.fill_rect(area.grow(-4), POOL)
	for i in range(area.get_area()/95):
		var p := Vector2i(_rng.randi_range(area.position.x+2, area.end.x-13), _rng.randi_range(area.position.y+2, area.end.y-4))
		_box(p, _rng.randi_range(3, 11), 2, POOL.lerp(RIPPLE, _rng.randf_range(0.14, 0.68)))
		if i%7 == 0:
			_box(p+Vector2i(2, -1), 4, 1, RIPPLE.lightened(0.15))


func _bridge(p: Vector2i) -> void:
	_box(p-Vector2i(35, 68), 70, 136, INK)
	for y in range(-66, 66, 11):
		var q := p+Vector2i(-34, y)
		_box(q, 68, 10, TIMBER.lightened(_rng.randf_range(0, 0.1)))
		_box(q+Vector2i(4, 1), 58, 1, COPPER.lightened(0.18))
		_box(q+Vector2i(_rng.randi_range(6, 33), 5), 24, 1, TIMBER.darkened(0.33))
		for x in [2, 62]:
			_box(q+Vector2i(x, 3), 3, 3, IRON)


func _altar(base: Rect2i, theme: int) -> void:
	var height := int(GameConfig.OBSTACLE_HEIGHT/PIXEL)
	var crown := base
	crown.position.y -= height
	var side := LACQUER if theme in [Layout.HALL, Layout.STREET] else IRON.darkened(0.26)
	for i in range(12, 0, -1):
		var shade := base
		shade.position += Vector2i(i, i)
		_image.fill_rect(shade, INK.lerp(_stone, i * 0.052))
	_image.fill_rect(base.grow(2), INK)
	_image.fill_rect(base.grow(-1), side)
	for x in range(base.position.x+4, base.end.x-4, 9):
		_box(Vector2i(x, base.end.y-height), 3, height-2, side.lightened(0.12))
	_box(Vector2i(base.position.x, base.end.y-4), base.size.x, 2, _accent)
	_image.fill_rect(crown.grow(2), INK)
	_tiles(crown, IRON)
	_image.fill_rect(crown.grow(-4), _accent)
	_image.fill_rect(crown.grow(-5), side)
	_diamond(crown.get_center(), 10, GOLD if theme==Layout.HALL else _accent)
	if theme == Layout.RUINS:
		_crack(crown.position + Vector2i(crown.size.x / 2, 0), 14, INK)
		for i in range(8):
			var chip := Vector2i(_rng.randi_range(-8, base.size.x), _rng.randi_range(2, 12))
			_box(Vector2i(base.position.x, base.end.y) + chip, 4, 3, IRON)


# 小型像素图复用同一色板。点号留空，星号为随机关状态变色的亮面。
const PALETTE := {
	"#": INK, "g": GOLD, "b": COPPER, "w": IVORY, "r": RED, "s": IRON,
	"a": LACQUER, "t": TIMBER, "p": GameConfig.COLOR_SPIKE, "i": Color("#b9bbc9"),
}
const LANTERN := [
	".....###.....",
	"...##ggg##...",
	"..#########..",
	".#arrrrrrra#.",
	"#arpgwwwgpra#",
	"#rpgwwwwwgpr#",
	"#arpgwwwgpra#",
	"#rrrrgggrrrr#",
	"#arpgwwwgpra#",
	".#arrrrrrra#.",
	"..#########..",
	"....#ggg#....",
	".....#r#.....",
	".....#g#.....",
	"......r......",
]
const STONE_LAMP := [
	"......#......",
	".....#i#.....",
	"....#sss#....",
	".###ssiss###.",
	"#isssssssssi#",
	"#############",
	"..#sgggggs#..",
	"..#sgwwwgs#..",
	"..#sgwwwgs#..",
	"..#sgggggs#..",
	".###########.",
	"..#sisssss#..",
	"...##sss##...",
	"..#issssss#..",
	".###########.",
]
const SPRING := [
	".....#######.....",
	"...##ggwwwgg##...",
	"..#gwbtttttbwg#..",
	".#gwbtbbgbbbtwg#.",
	".#gbttt#w#tttbg#.",
	"#gbttt#www#tttbg#",
	"#gbtt#wwwww#ttbg#",
	"#gbt#ww#w#ww#tbg#",
	"#gbtt##www##ttbg#",
	".#gbtt#www#ttbg#.",
	".#bgwbt###tbwgb#.",
	"..#bbggwwwggbb#..",
	"...##bbbbbbb##...",
	".....#######.....",
]
const COIL := [
	"..###########..",
	"..#ggbbbbbbb#..",
	"..###########..",
	".#sssssssssss#.",
	"#isgsssssssgsi#",
	"###############",
]
const SPIKES := [
	"......#......",
	"..#..#w#..#..",
	".#w#.#w#.#w#.",
	".#wp##wp##wp#",
	"#iwp#iwpp#wp#",
	"#ipp##ppp#pp#",
	"#ss##s#s##ss#",
	"#g#wp#w#wp#g#",
	"##iwp#wp#pp##",
	"#sipp#wpp#ps#",
	"#rrr#####rrr#",
	".###########.",
]
const SEAL := [
	".....#########.....",
	"....#ggggggggg#....",
	"...#gb##***##bg#...",
	"..#gb#b#*#*#b#bg#..",
	".#gb*bgggggggb*bg#.",
	"#gb#*g#######g*#bg#",
	"#g#bg#########gb#g#",
	"#g##g#########g##g#",
	"#g**g#########g**g#",
	"#g##g#########g##g#",
	"#g**g#########g**g#",
	"#g##g#########g##g#",
	"#g#bg#########gb#g#",
	"#gb#*g#######g*#bg#",
	".#gb*bgggggggb*bg#.",
	"..#gb#b#*#*#b#bg#..",
	"...#gb##***##bg#...",
	"....#ggggggggg#....",
	".....#########.....",
]
const SPRITE_SCALE := 4
const COIL_BASE := Vector2(0, 16)
const WEAPON_TAGS := ["", "狙", "锅", "车", "珠", "偶"]
const PAD_TOP := Vector2(0, -6)
const SPIKE_TIP := Vector2(0, -6)
const GATE_INSET := 6
const GATE_LINE := 2
const PORTAL_SPREAD := 1.55
const LIGHT_DIM := 0.76
const LIGHT_FLICKER := 0.14
const MUD_STRIDE := 14
const MUD_FLECK := Vector2(12, 4)
const MUD_PHASE := 0.7
const DUST_SIZE := Vector2(6, 4)
const DUST_ALPHA := 0.68
const DUST_PERIOD := Vector2(353, 197)
const WALL_LAMPS := [-900, -290, 290, 900]
const TEA_LAMPS := [Vector2(-552, -310), Vector2(552, -310), Vector2(-552, 360), Vector2(552, 360)]
const PICKUP_EDGE := 2.0
const PICKUP_SHADOW := Vector2(0, 10)


static func sprite(rows: Array, highlight := IVORY) -> ImageTexture:
	var image := Image.create_empty(rows[0].length(), rows.size(), false, Image.FORMAT_RGBA8)
	for y in rows.size():
		for x in rows[y].length():
			var key: String = rows[y][x]
			if key != ".":
				image.set_pixel(x, y, highlight if key == "*" else PALETTE[key])
	return ImageTexture.create_from_image(image)


static func halo() -> ImageTexture:
	var image := Image.create_empty(64, 64, false, Image.FORMAT_RGBA8)
	for y in image.get_height():
		for x in image.get_width():
			var d := Vector2(x, y).distance_to(Vector2(31.5, 31.5))/32.0
			image.set_pixel(x, y, Color(Color.WHITE, pow(maxf(0.0, 1.0-d), 2)))
	return ImageTexture.create_from_image(image)
