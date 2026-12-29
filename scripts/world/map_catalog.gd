class_name MapCatalog
extends RefCounted

## 五张带「双区立体结构 + 起承转合 + 主题巧思」的非平面恶搞街机像素地图注册表。
## 世界尺寸基于 GameConfig.ROOM_RECT (2880 x 1920)，全部分支统一走 WorldPhysics 与 RoomRenderer。

enum ThemeId {
	MAZE,     # 鬼影宅邸：双院分室 + 传送滑带 + 节奏地刺
	TOILET,   # 巨无霸马桶：加大旋涡排水 PIT + 双卷纸宽坡 + 水箱手动冲水键
	KEYBOARD, # 机械键盘断谷：180px 主板断谷 + SPACE 定向飞越 + 机械轴掩体
	BATHTUB,  # 蒸汽大澡堂：干燥木栈道 + 打滑泡沫池 + 蒸汽喷泉 + 3 只橡皮鸭
	CLOCK,    # 齿轮钟表塔：双层表盘 + 钟摆深坑 + 旋转铜齿轮 + 整点钟声震荡波
}

const INK := Color("#100e1c")
const LOCK_RADIUS := 38.0
const DOOR_TRIGGER_HALF := Vector2(82.0, 62.0)
const MAX_TEMP_MUD := 18

# 主题动态机关节奏常量（供 RoomView / RoomRenderer 共用）
const MAZE_SPIKE_PERIOD := 4.4 # 安全(0~2.4) -> 预警(2.4~3.2) -> 弹出(3.2~4.4)
const TOILET_FLUSH_PERIOD := 8.5
const TOILET_FLUSH_WARN := 1.15
const TOILET_FLUSH_ACTIVE := 2.4
const TOILET_BTN_COOLDOWN := 6.5
const DUCK_BOUNCE_FORCE := 820.0
const STEAM_PERIOD := 6.0
const STEAM_WARN := 1.0
const STEAM_ACTIVE := 1.65
const CLOCK_R := 860.0
const CLOCK_HOUR_SPEED := 0.24
const CLOCK_MIN_SPEED := 0.68
const CLOCK_HAND_THICKNESS := 38.0
const CLOCK_PUSH_FORCE := 380.0

const WEAPON_TAGS := {
	GameConfig.WeaponType.BARRETT: "SNP",
}


static func get_all_themes() -> Array[int]:
	return [ThemeId.MAZE, ThemeId.TOILET, ThemeId.KEYBOARD, ThemeId.BATHTUB, ThemeId.CLOCK]


static func build_layout_for_theme(theme: int) -> Dictionary:
	match theme:
		ThemeId.MAZE:
			return ThemeManorMaze.build_layout()
		ThemeId.TOILET:
			return ThemeToiletDrain.build_layout()
		ThemeId.BATHTUB:
			return ThemeDuckyBath.build_layout()
		ThemeId.CLOCK:
			return ThemeClockTower.build_layout()
		_:
			return ThemeKbChasm.build_layout()


static func build_kb_chasm_layout() -> Dictionary:
	return ThemeKbChasm.build_layout()
