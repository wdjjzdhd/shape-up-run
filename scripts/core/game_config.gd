class_name GameConfig
extends RefCounted

## 统一配置中心：收口所有调色板、2.5D 房间尺寸、物理数值、道具与门类型。
## 后续替换美术资产（Gemini 生图 / itch.io 素材）时，保持逻辑契约不变即可。

# 视口与 2.5D 斜俯视超开放世界大厅（扩大为 2880x1920，容得下大迷宫与巨型奇葩场景）
const VIEWPORT_SIZE := Vector2(1280.0, 720.0)
const ROOM_RECT := Rect2(0.0, 0.0, 2880.0, 1920.0)
const WORLD_BG_MARGIN := 1000.0
const WALL_FACE_HEIGHT := 92.0   # 北墙立面高度（营造 3/4 斜俯视纵深感）
const WALL_THICKNESS := 42.0     # 墙顶厚度
const GRID_TILE_SIZE := 96.0
const JUMP_CLEAR_Z := 18.0       # Z 轴超过该高度即可越过矮障、地刺与泥沼
const CAMERA_LERP_SPEED := 7.5
const CAMERA_LOOK_AHEAD := 62.0
const CAMERA_ZOOM := Vector2(0.95, 0.95)

# 物理与角色基础参数
const ELEVATION_STEP_MAX := 10.0
const AIRBORNE_CLEARANCE := 4.0
const PIT_SURFACE_Z := -64.0
const PIT_DROP_Z_THRESHOLD := 1.0
const PIT_FALL_INVULN := 1.1
const PIT_DAMAGE := 1
const PIT_KO_DAMAGE := 9999.0
const PIT_SHADOW_FADE_SPEED := 8.0
const SWEEP_STEP_MIN := 4.0
const SWEEP_STEP_MAX := 12.0
const NAV_CONTACT_MARGIN := 0.001
const SAFE_GRID_STEP := 12.0
const GHOST_COLLISION_SCALE := 0.7
const GRAVITY := 1550.0
const PLAYER_RADIUS := 20.0
const PLAYER_BASE_SPEED := 290.0
const PLAYER_MAX_HP := 3
const PLAYER_INVULN_TIME := 1.15
const PLAYER_DASH_SPEED := 740.0
const PLAYER_DASH_DURATION := 0.19
const PLAYER_DASH_COOLDOWN := 0.90
const PLAYER_HIT_KNOCKBACK := 420.0

# 主动逃生道具类型常量（Space）
enum ItemType {
	NONE,
	SPRING_BOOTS,
	JETPACK,
	FREEZE_BOMB,
}

# 主动反击武器类型常量（鼠标左键，精简为双核心技巧武器：巴雷特 + 平底锅）
enum WeaponType {
	NONE,
	BARRETT,
	PAN,
}

# 门类型常量（边跑边撞选房）
enum DoorType {
	SPRING,
	JETPACK,
	FREEZE,
	BARRETT,
	PAN,
	TREASURE,
	MYSTERY,
	REST,
}

# 反击武器数值与质变参数（Lv3 / Lv5 触发机制质变！）
const WEAPON_SWITCH_DELAY := 0.16 # 切换武器时的极短防误连硬直
const BARRETT_COOLDOWN := 2.45
const BARRETT_DAMAGE := 120.0
const BARRETT_ARMOR_PIERCE_MULT := 1.45 # 对重装盾鬼破甲暴击倍率
const BARRETT_RECOIL := 640.0
const BARRETT_RANGE := 3400.0
const BARRETT_BEAM_HALF_WIDTH := 20.0
const BARRETT_LV3_BLAST_RADIUS := 115.0
const BARRETT_LV3_BLAST_DAMAGE := 58.0

const PAN_COOLDOWN := 0.85
const PAN_DAMAGE := 44.0
const PAN_CRIT_DAMAGE := 80.0 # 拍中扑击/蓄力鬼暴击
const PAN_RANGE := 134.0
const PAN_ARC_COS := 0.15 # 约 162° 大扇形拍面
const PAN_KNOCKBACK := 940.0
const PAN_SLAM_DAMAGE := 72.0 # 撞墙或撞其他鬼的连环爆炸伤害
const PAN_LV5_SLAM_AOE := 125.0

# 变色果冻拟态附着与调色参数（Phase 1 冻结契约）
const MIMIC_HUE_OFFSET_MIN := 0.28
const MIMIC_HUE_OFFSET_MAX := 0.55
const MIMIC_HUE_SPEED := 0.78
const MIMIC_MOUSE_THRESHOLD := 2.0
const MIMIC_MATCH_FALLOFF := 2.8
const MIMIC_OK_DURATION_SCALE := 0.78
const MIMIC_POP_COOLDOWN_SCALE := 0.55
const MIMIC_POP_LIFT := 190.0
const MIMIC_SEARCH_RADIUS := 58.0
const MIMIC_SEARCH_SPEED_SCALE := 0.62
const MIMIC_ALERT_SPEED_SCALE := 1.3
const MIMIC_DEFAULT_SIZE := Vector2(40, 40)
const MIMIC_RAIL_SIZE := Vector2(84, 12)
const MIMIC_RAIL_GAP := 14.0
const MIMIC_INK := Color("#100e1c")
const MIMIC_BORDER := 3.0
const MIMIC_PIXEL := 2.0
const MIMIC_SHAKE := 1.5
const MIMIC_FLASH_RATE := 22.0
const MIMIC_MARK_SIZE := 28
const MIMIC_RING_RADIUS := 34.0
const MIMIC_ATTACH_RADIUS := 116.0
const MIMIC_TUNING_MAX_TIME := 3.2
const MIMIC_HIDDEN_DURATION := 5.5
const MIMIC_TUNE_TIME_SCALE := 0.20 # 解谜心跳子弹时间：鬼减速至 20%
const MIMIC_PERFECT_MATCH := 0.90
const MIMIC_OK_MATCH := 0.70
const MIMIC_PERFECT_MULT := 2.0
const MIMIC_OK_MULT := 1.35
const MIMIC_POP_BONUS_TIME := 1.6
const MIMIC_TELL_INTERVAL := 2.4
const MIMIC_TELL_DURATION := 0.45
const MIMIC_SUSPICIOUS_TIME := 3.2
const MIMIC_BUST_STUN_TIME := 0.45
const MIMIC_OK_DETECT_DIST := 165.0
const MIMIC_OK_STARE_TIME := 0.65
const MIMIC_POP_WAVE_RADIUS := 115.0
const MIMIC_POP_WAVE_FORCE := 580.0

# 差异化女鬼类型
enum GhostType {
	WRAITH,   # 绯红怨鬼：追猎 + 预警扑击
	BLINKER,  # 幽紫闪现鬼：落点预警瞬移突袭
	BRUTE,    # 暗绿重装盾鬼：高血减伤留泥沼（巴雷特/撞墙破甲）
	SPLITTER, # 柠檬分裂小鬼：移速快血薄，常规击杀分裂成 2 只迷你鬼
}

# 多女鬼基础参数（整体略微强化压迫感）
const GHOST_BASE_HP := 104.0
const GHOST_HP_PER_LEVEL := 26.0
const GHOST_MAX_COUNT := 6
const GHOST_FLEE_SPEED_MULT := 0.90
const GHOST_SLAM_MIN_SPEED := 360.0

const BLINKER_COOLDOWN := 3.55
const BLINKER_TELEGRAPH := 0.68
const BLINKER_LAND_WAVE_RADIUS := 92.0
const BRUTE_MUD_INTERVAL := 2.05
const BRUTE_MUD_SIZE := Vector2(126.0, 82.0)
const BRUTE_MUD_LIFE := 6.0
const BRUTE_PAN_RESIST := 0.55

# 主动道具数值
const SPRING_COOLDOWN := 2.4
const SPRING_Z_VELOCITY := 640.0
const SPRING_HORIZ_SPEED := 520.0
const SPRING_PAD_Z_VELOCITY := 700.0
const SPRING_PAD_HORIZ_BOOST := 560.0
const SPRING_PAD_RADIUS := 30.0

const JETPACK_COOLDOWN := 3.2
const JETPACK_DURATION := 0.58
const JETPACK_SPEED := 610.0
const JETPACK_CRUISE_Z := 46.0

const FREEZE_COOLDOWN := 4.4
const FREEZE_RADIUS := 220.0
const FREEZE_DURATION := 2.4

# 地面机关与障碍
const OBSTACLE_HEIGHT := 26.0
const SPIKE_DAMAGE_RADIUS := 22.0
const MUD_SLOW_FACTOR := 0.48
const LOCK_PAD_RADIUS := 30.0
const PICKUP_RADIUS := 20.0
const DOOR_WIDTH := 196.0
const DOOR_HEIGHT := 84.0
const DOOR_TRIGGER_DEPTH := 56.0

# 女鬼追逐与进化参数（小幅上调压迫感，配合 5 把武器与质变成长）
const GHOST_BASE_RADIUS := 24.0
const GHOST_BASE_SPEED := 166.0
const GHOST_SPEED_PER_ROOM := 13.5
const GHOST_MAX_BASE_SPEED := 348.0
const GHOST_CHARGE_MIN_DIST := 190.0
const GHOST_CHARGE_MAX_DIST := 560.0
const GHOST_CHARGE_COOLDOWN := 3.35
const GHOST_CHARGE_TELEGRAPH := 0.56
const GHOST_CHARGE_DURATION := 0.45
const GHOST_CHARGE_SPEED := 535.0
const GHOST_DANGER_DIST := 300.0
const GHOST_SPAWN_MIN_DIST := 460.0   # 出生时与玩家的最短安全距离（严禁贴脸秒杀）
const GHOST_SPAWN_DELAY_FIRST := 1.40 # 首房开局女鬼现身延迟
const GHOST_SPAWN_DELAY_ROOM := 1.05  # 切房后女鬼破门现身延迟

# 通关与房间流程节奏
const VICTORY_ROOM_COUNT := 15
const ROOM_UNLOCK_FALLBACK_TIME := 11.0 # 大地图坚持 11 秒也会自动开启选房门
const ROOM_TRANSITION_FLASH := 0.28
const MAX_DOORS_PER_ROOM := 3
const MIN_DOORS_PER_ROOM := 2
const MINIMAP_SIZE := Vector2(216.0, 144.0)

# 统一语义色板（偏恶搞街机像素风：保持高对比与统一 #100e1c 暗墨描边）
const COLOR_BG := Color("#1f2238")
const COLOR_FLOOR_A := Color("#303657")
const COLOR_FLOOR_B := Color("#394066")
const COLOR_FLOOR_BORDER := Color("#556091")
const COLOR_WALL_TOP := Color("#232742")
const COLOR_WALL_FACE := Color("#424b7a")
const COLOR_WALL_TRIM := Color("#6c78b0")
const COLOR_SHADOW := Color(0.05, 0.04, 0.11, 0.42)

const COLOR_PLAYER := Color("#eef7ff")
const COLOR_PLAYER_ACCENT := Color("#4be3ff")
const COLOR_PLAYER_HURT := Color("#ff5b77")

const COLOR_GHOST := Color("#ff2e7a")
const COLOR_GHOST_CORE := Color("#ffe0ee")
const COLOR_GHOST_BLINKER := Color("#b56bff")
const COLOR_GHOST_BRUTE := Color("#2ecc71")
const COLOR_GHOST_SPLITTER := Color("#d8f34f")
const COLOR_GHOST_FROZEN := Color("#7ee4ff")
const COLOR_GHOST_TELEGRAPH := Color("#ffcf40")

const COLOR_SPRING := Color("#ffaa2b")
const COLOR_JETPACK := Color("#28e5ff")
const COLOR_FREEZE := Color("#7ce8ff")
const COLOR_BARRETT := Color("#ff6b35")
const COLOR_PAN := Color("#f4a261")
const COLOR_GOLD := Color("#ffe033")
const COLOR_GHOST_FLEE := Color("#6b8cff")
const COLOR_OBSTACLE_TOP := Color("#545b86")
const COLOR_OBSTACLE_SIDE := Color("#2e3352")
const COLOR_SPIKE := Color("#ff4769")
const COLOR_MUD := Color("#3b2854")
const COLOR_LOCK_IDLE := Color("#f5c842")
const COLOR_LOCK_ACTIVE := Color("#4ef29b")

const COLOR_DOOR_LOCKED := Color("#393e5c")
const COLOR_DOOR_TREASURE := Color("#ffd23f")
const COLOR_DOOR_MYSTERY := Color("#b76eff")
const COLOR_DOOR_REST := Color("#42e695")
const COLOR_DANGER_VIGNETTE := Color(1.0, 0.12, 0.34, 0.55)
const COLOR_TEXT_MAIN := Color("#f1efff")
const COLOR_TEXT_SUB := Color("#c4c4e0")
const COLOR_HUD_PANEL := Color(0.08, 0.09, 0.18, 0.80)

# 复古街机像素风 UI 色板（对齐 Stitch DESIGN.md，0px 硬边 + 多层斜角 + 铆钉）
const COLOR_UI_INK := Color("#100e1c")
const COLOR_UI_SURFACE := Color("#16182c")
const COLOR_UI_SURFACE_ALT := Color("#22263f")
const COLOR_UI_WELL := Color("#0d0f1d")
const COLOR_UI_EMPTY := Color("#2d2f44")
const COLOR_UI_BEVEL_TOP := Color("#68739e")
const COLOR_UI_BEVEL_BOT := Color("#22263f")
const COLOR_UI_GRID := Color("#20243d")

const COLOR_UI_GOLD := Color("#ffd859")
const COLOR_UI_GOLD_TOP := Color("#fff0ca")
const COLOR_UI_GOLD_BOT := Color("#907400")
const COLOR_UI_CYAN := Color("#4be3ff")
const COLOR_UI_CYAN_TOP := Color("#d5f7ff")
const COLOR_UI_CYAN_BOT := Color("#006877")
const COLOR_UI_CRIMSON := Color("#ff3b6b")
const COLOR_UI_CRIMSON_TOP := Color("#ffb2bb")
const COLOR_UI_CRIMSON_BOT := Color("#910032")

const COLOR_UI_BARRETT_BOT := Color("#832600")
const COLOR_UI_PAN_BOT := Color("#6f3800")
const COLOR_UI_SPRING_BOT := Color("#8b5300")
const COLOR_UI_JET_BOT := Color("#006d80")
const COLOR_UI_FREEZE_BOT := Color("#1a6d8a")
const COLOR_UI_READY := Color("#4ef29b")


static func get_item_name(item: int) -> String:
	match item:
		ItemType.SPRING_BOOTS:
			return "SPRING"
		ItemType.JETPACK:
			return "JETPACK"
		ItemType.FREEZE_BOMB:
			return "FREEZE"
		_:
			return "NONE"


static func get_item_color(item: int) -> Color:
	match item:
		ItemType.SPRING_BOOTS:
			return COLOR_SPRING
		ItemType.JETPACK:
			return COLOR_JETPACK
		ItemType.FREEZE_BOMB:
			return COLOR_FREEZE
		_:
			return COLOR_TEXT_SUB


static func get_weapon_name(weapon: int) -> String:
	match weapon:
		WeaponType.BARRETT:
			return "BARRETT"
		WeaponType.PAN:
			return "FRY PAN"
		_:
			return "EMPTY"


static func get_weapon_color(weapon: int) -> Color:
	match weapon:
		WeaponType.BARRETT:
			return COLOR_BARRETT
		WeaponType.PAN:
			return COLOR_PAN
		_:
			return COLOR_TEXT_SUB


static func get_weapon_evo_label(weapon: int, level: int) -> String:
	if level == 3:
		match weapon:
			WeaponType.BARRETT:
				return "EVO: BLAST PIERCE!"
			WeaponType.PAN:
				return "EVO: SHOCKWAVE PAN!"
	elif level == 5:
		match weapon:
			WeaponType.BARRETT:
				return "MAX: TRIPLE RAIL!"
			WeaponType.PAN:
				return "MAX: HOMERUN NUKE!"
	return ""


static func get_ghost_type_color(gtype: int) -> Color:
	match gtype:
		GhostType.BLINKER:
			return COLOR_GHOST_BLINKER
		GhostType.BRUTE:
			return COLOR_GHOST_BRUTE
		GhostType.SPLITTER:
			return COLOR_GHOST_SPLITTER
		_:
			return COLOR_GHOST


static func get_ghost_type_name(gtype: int) -> String:
	match gtype:
		GhostType.BLINKER:
			return "BLINKER"
		GhostType.BRUTE:
			return "BRUTE"
		GhostType.SPLITTER:
			return "SPLITTER"
		_:
			return "WRAITH"


static func get_door_meta(door_type: int) -> Dictionary:
	match door_type:
		DoorType.SPRING:
			return {
				"label": "SPRING",
				"sub": "JUMP +1",
				"icon": "SPRING",
				"color": COLOR_SPRING,
			}
		DoorType.JETPACK:
			return {
				"label": "JETPACK",
				"sub": "FLY +1",
				"icon": "JET",
				"color": COLOR_JETPACK,
			}
		DoorType.FREEZE:
			return {
				"label": "FREEZE",
				"sub": "CRYO +1",
				"icon": "ICE",
				"color": COLOR_FREEZE,
			}
		DoorType.BARRETT:
			return {
				"label": "BARRETT",
				"sub": "SNIPER +1",
				"icon": "SNIPER",
				"color": COLOR_BARRETT,
			}
		DoorType.PAN:
			return {
				"label": "FRY PAN",
				"sub": "SLAM +1",
				"icon": "PAN",
				"color": COLOR_PAN,
			}
		DoorType.TREASURE:
			return {
				"label": "TREASURE",
				"sub": "RISK · BUFF",
				"icon": "GEM",
				"color": COLOR_DOOR_TREASURE,
			}
		DoorType.MYSTERY:
			return {
				"label": "MYSTERY",
				"sub": "RANDOM ?",
				"icon": "?",
				"color": COLOR_DOOR_MYSTERY,
			}
		DoorType.REST:
			return {
				"label": "REST",
				"sub": "HEAL · +EVO",
				"icon": "+",
				"color": COLOR_DOOR_REST,
			}
		_:
			return {
				"label": "UNKNOWN",
				"sub": "",
				"icon": "?",
				"color": COLOR_TEXT_SUB,
			}
