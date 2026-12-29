class_name MapCatalog
extends RefCounted

## 五张带「分室结构 + 起承转合 + 主题巧思」的恶搞街机像素地图。
## 世界尺寸基于 GameConfig.ROOM_RECT (2880 x 1920)，所有地图通道净宽 >= 200px，严禁卡死。

enum ThemeId {
	MAZE,     # 鬼影宅邸：南厅[起]→东西书房/兵器廊[承]→周期地刺祭坛[转]→北门廊[合]
	TOILET,   # 巨无霸马桶：加大旋涡冲水区 + 水箱手动冲水踏板 + 皮搋子反弹垫
	KEYBOARD, # 巨无霸机械键盘：实时踩键下沉RGB背光 + SPACE弹射 + ESC/ENTER巧思键
	BATHTUB,  # 蒸汽大澡堂：干燥木栈道[起]→3只漂浮鸭&蒸汽喷泉[承]→桑拿门廊[合]
	CLOCK,    # 齿轮钟表塔：内圈发条加速 + 旋转铜齿轮柱 + 整点钟声震荡波 + 3座钟楼门龛
}

const INK := Color("#100e1c")
const PAD_RADIUS := 36.0
const SPIKE_RADIUS := 25.0
const LOCK_RADIUS := 38.0
const DOOR_SIZE := Vector2(156.0, 96.0)
const DOOR_TRIGGER_HALF := Vector2(82.0, 62.0)
const MAX_TEMP_MUD := 18

# 1. 鬼影宅邸 (2640 x 1720 ≈ 454 万 px²)
const MAZE_RECT := Rect2(120.0, 100.0, 2640.0, 1720.0)
const MAZE_SPIKE_PERIOD := 4.4 # 安全 -> 预警 -> 弹出 三态周期
const MAZE_BELT_LEFT := Rect2(260.0, 960.0, 150.0, 280.0)
const MAZE_BELT_RIGHT := Rect2(2470.0, 960.0, 150.0, 280.0)

# 2. 巨无霸抽水马桶（按玩家反馈大幅加大中央冲水区！）
const TOILET_RX := 1140.0
const TOILET_RY := 800.0
const TOILET_HOLE_R := 300.0      # 原 180 → 加大到 300！
const TOILET_KILL_R := 152.0      # 原 96  → 加大到 152！
const TOILET_PULL_R := 760.0      # 原 560 → 加大到 760！
const TOILET_FLUSH_PERIOD := 8.5
const TOILET_FLUSH_WARN := 1.15
const TOILET_FLUSH_ACTIVE := 2.4
const TOILET_BTN_OFFSET := Vector2(-320.0, -560.0) # 水箱台可踩手动冲水按钮！
const TOILET_BTN_RADIUS := 64.0
const TOILET_BTN_COOLDOWN := 6.5

# 3. 巨无霸机械键盘 (2640 x 1540 ≈ 407 万 px²)
const KB_RECT := Rect2(120.0, 190.0, 2640.0, 1540.0)
const KB_SPACE_RECT := Rect2(780.0, 1460.0, 1320.0, 158.0)
const KB_BOOST_LEFT := Rect2(160.0, 1268.0, 460.0, 162.0)
const KB_BOOST_RIGHT := Rect2(2260.0, 1268.0, 460.0, 162.0)
const KB_ESC_RECT := Rect2(168.0, 262.0, 200.0, 186.0)
const KB_ENTER_RECT := Rect2(2360.0, 856.0, 356.0, 186.0)

# 4. 蒸汽大澡堂（分室：南干燥木栈道 + 中庭泡沫池 + 北桑拿高台）
const TUB_RECT := Rect2(180.0, 150.0, 2520.0, 1620.0)
const TUB_DECK_RECT := Rect2(180.0, 1400.0, 2520.0, 370.0) # 南侧干燥防滑木栈道！
const TUB_SAUNA_RECT := Rect2(180.0, 150.0, 2520.0, 300.0) # 北侧桑拿防滑台！
const DUCK_RADIUS := 104.0
const DUCK_BOUNCE_RADIUS := 156.0
const DUCK_MINI_RADIUS := 54.0
const DUCK_MINI_BOUNCE := 96.0
const DUCK_BOUNCE_FORCE := 820.0
const STEAM_PERIOD := 6.0
const STEAM_WARN := 1.0
const STEAM_ACTIVE := 1.65

# 5. 齿轮钟表塔（同心三环 + 3 座外凸钟楼门龛 + 整点钟声震荡波）
const CLOCK_R := 860.0
const CLOCK_CORE_R := 220.0 # 内圈发条增速区
const CLOCK_HOUR_LEN := 420.0
const CLOCK_MIN_LEN := 660.0
const CLOCK_HOUR_SPEED := 0.24
const CLOCK_MIN_SPEED := 0.68
const CLOCK_HAND_THICKNESS := 38.0
const CLOCK_PUSH_FORCE := 380.0

const WEAPON_TAGS := {
	GameConfig.WeaponType.BARRETT: "SNP",
	GameConfig.WeaponType.PAN: "PAN",
	GameConfig.WeaponType.GOLDEN_TANK: "TNK",
}


static func get_theme_info(theme: int) -> Dictionary:
	match theme:
		ThemeId.MAZE:
			return {
				"name": "MANOR MAZE",
				"act": "4-ROOM MANOR · FOYER TO GALLERY",
				"tip": "SPRING OVER WALLS · BEAT THE SPIKE RHYTHM!",
				"bg_a": Color("#2d3659"),
				"bg_b": Color("#232944"),
				"accent": Color("#55f0b6"),
				"slippery": false,
				"door_slots": [
					{"offset": Vector2(-980.0, -650.0), "badge": "NW WING"},
					{"offset": Vector2(980.0, -650.0), "badge": "NE WING"},
					{"offset": Vector2(1060.0, 560.0), "badge": "EAST HALL"},
				],
				# 分室隔断墙：南厅[起] / 东西书房兵器廊[承] / 中央红毯祭坛[转] / 北三门廊[合]
				"obstacles": [
					# 南厅入口双墙（中门宽 800px，两侧留弹簧翻墙捷径）
					Rect2(-1040.0, 340.0, 620.0, 68.0),
					Rect2(420.0, 340.0, 620.0, 68.0),
					# 中央祭坛密室西/东壁（上下各留 160px 门洞）
					Rect2(-480.0, -280.0, 68.0, 200.0),
					Rect2(-480.0, 100.0, 68.0, 200.0),
					Rect2(412.0, -280.0, 68.0, 200.0),
					Rect2(412.0, 100.0, 68.0, 200.0),
					# 祭坛北墙（留 360px 宽拱门通向门廊）
					Rect2(-480.0, -340.0, 300.0, 64.0),
					Rect2(180.0, -340.0, 300.0, 64.0),
					# 东西翼矮书架/兵器架（弹簧可飞跃！）
					Rect2(-1020.0, -140.0, 330.0, 64.0),
					Rect2(-1020.0, 120.0, 330.0, 64.0),
					Rect2(690.0, -140.0, 330.0, 64.0),
					Rect2(690.0, 120.0, 330.0, 64.0),
					# 北廊门龛侧柱
					Rect2(-640.0, -760.0, 64.0, 230.0),
					Rect2(576.0, -760.0, 64.0, 230.0),
				],
				"springs": [
					Vector2(-730.0, 260.0),
					Vector2(730.0, 260.0),
					Vector2(-680.0, -300.0),
					Vector2(680.0, -300.0),
					Vector2(-240.0, 500.0),
					Vector2(240.0, 500.0),
					Vector2(0.0, -470.0),
				],
				# 祭坛节奏地刺阵（仅弹出态伤人，预警清晰！）
				"spikes": [
					Vector2(-240.0, -120.0),
					Vector2(240.0, -120.0),
					Vector2(-240.0, 120.0),
					Vector2(240.0, 120.0),
					Vector2(-860.0, 0.0),
					Vector2(860.0, 0.0),
				],
				"lock_offset": Vector2(0.0, -20.0),
				"loot_offsets": [
					Vector2(-860.0, -340.0),
					Vector2(860.0, -340.0),
					Vector2(-1020.0, 640.0),
				],
				"player_spawn": Vector2(0.0, 680.0),
				"ghost_spawns": [
					Vector2(-1080.0, -260.0),
					Vector2(1080.0, -260.0),
					Vector2(-320.0, -680.0),
					Vector2(320.0, -680.0),
					Vector2(0.0, -220.0),
					Vector2(720.0, 600.0),
				],
			}
		ThemeId.TOILET:
			return {
				"name": "GIANT TOILET",
				"act": "MEGA VORTEX · HIT THE FLUSH BUTTON!",
				"tip": "HUGE DRAIN! STEP ON TANK BUTTON TO MEGA FLUSH!",
				"bg_a": Color("#385d70"),
				"bg_b": Color("#2c4c5e"),
				"accent": Color("#55d6ff"),
				"slippery": false,
				"door_slots": [
					{"offset": Vector2(0.0, -680.0), "badge": "TANK LID"},
					{"offset": Vector2(-950.0, -20.0), "badge": "LEFT ROLL"},
					{"offset": Vector2(950.0, -20.0), "badge": "RIGHT ROLL"},
				],
				# 卫生纸卷弧形挡板 + 红白皮搋子障碍，把盆环切成水箱/主旋涡/左右卷纸廊
				"obstacles": [
					Rect2(-680.0, -400.0, 180.0, 78.0),
					Rect2(500.0, -400.0, 180.0, 78.0),
					Rect2(-680.0, 340.0, 180.0, 78.0),
					Rect2(500.0, 340.0, 180.0, 78.0),
				],
				# 皮搋子弹簧垫（踩上去直飞逃离大旋涡！）
				"springs": [
					Vector2(-460.0, 0.0),
					Vector2(460.0, 0.0),
					Vector2(0.0, -450.0),
					Vector2(-820.0, 140.0),
					Vector2(820.0, 140.0),
					Vector2(0.0, 440.0),
				],
				"spikes": [
					Vector2(-390.0, -420.0),
					Vector2(390.0, -420.0),
					Vector2(-390.0, 430.0),
					Vector2(390.0, 430.0),
				],
				"lock_offset": Vector2(320.0, -560.0),
				"loot_offsets": [
					Vector2(-620.0, -40.0),
					Vector2(620.0, -40.0),
					Vector2(-320.0, 540.0),
				],
				"player_spawn": Vector2(0.0, 650.0),
				"ghost_spawns": [
					Vector2(-820.0, -280.0),
					Vector2(820.0, -280.0),
					Vector2(-760.0, 420.0),
					Vector2(760.0, 420.0),
					Vector2(-520.0, -540.0),
					Vector2(520.0, -540.0),
				],
			}
		ThemeId.KEYBOARD:
			return {
				"name": "MECH KEYBOARD",
				"act": "RGB 87 MECH · SPACE, ESC & ENTER!",
				"tip": "KEYS LIGHT UP! HIT SPACE, ESC OR ENTER TO LAUNCH!",
				"bg_a": Color("#2a314d"),
				"bg_b": Color("#222840"),
				"accent": Color("#ff9e3d"),
				"slippery": false,
				"door_slots": [
					{"offset": Vector2(-1120.0, -610.0), "badge": "ESC"},
					{"offset": Vector2(1120.0, -10.0), "badge": "ENTER"},
					{"offset": Vector2(-1060.0, 560.0), "badge": "CTRL"},
				],
				"obstacles": [
					Rect2(-780.0, -480.0, 210.0, 118.0),
					Rect2(-240.0, -480.0, 210.0, 118.0),
					Rect2(300.0, -480.0, 210.0, 118.0),
					Rect2(760.0, -480.0, 210.0, 118.0),
					Rect2(-460.0, -100.0, 220.0, 116.0),
					Rect2(240.0, -100.0, 220.0, 116.0),
				],
				"springs": [
					Vector2(-480.0, 440.0),
					Vector2(0.0, 440.0),
					Vector2(480.0, 440.0),
					Vector2(-920.0, -240.0),
					Vector2(880.0, -220.0),
					Vector2(0.0, -240.0),
				],
				"spikes": [
					Vector2(-680.0, -40.0),
					Vector2(680.0, -40.0),
					Vector2(-240.0, 220.0),
					Vector2(240.0, 220.0),
				],
				"lock_offset": Vector2(880.0, -600.0),
				"loot_offsets": [
					Vector2(-820.0, 220.0),
					Vector2(820.0, 320.0),
					Vector2(-100.0, -640.0),
				],
				"player_spawn": Vector2(0.0, 620.0),
				"ghost_spawns": [
					Vector2(-1080.0, -180.0),
					Vector2(1080.0, -420.0),
					Vector2(-520.0, -640.0),
					Vector2(520.0, 200.0),
					Vector2(1040.0, 440.0),
					Vector2(-940.0, 220.0),
				],
			}
		ThemeId.BATHTUB:
			return {
				"name": "DUCKY BATHHOUSE",
				"act": "DECK · DUCK FLEET & STEAM JETS",
				"tip": "DRY DECK SOUTH! DUCKS QUACK & STEAM BLASTS!",
				"bg_a": Color("#2c6e73"),
				"bg_b": Color("#23585e"),
				"accent": Color("#ffe24a"),
				"slippery": true,
				"door_slots": [
					{"offset": Vector2(0.0, -670.0), "badge": "FAUCET"},
					{"offset": Vector2(-1020.0, -60.0), "badge": "SHOWER"},
					{"offset": Vector2(1040.0, 560.0), "badge": "DRAIN"},
				],
				# 香皂挡板分隔出北桑拿门廊与左右滑道
				"obstacles": [
					Rect2(-760.0, -440.0, 240.0, 74.0),
					Rect2(520.0, -440.0, 240.0, 74.0),
					Rect2(-820.0, 320.0, 220.0, 74.0),
					Rect2(600.0, 320.0, 220.0, 74.0),
				],
				"springs": [
					Vector2(-520.0, -40.0),
					Vector2(520.0, -40.0),
					Vector2(0.0, -390.0),
					Vector2(-940.0, 200.0),
					Vector2(940.0, 200.0),
				],
				"spikes": [
					Vector2(-360.0, -280.0),
					Vector2(360.0, -280.0),
					Vector2(-360.0, 250.0),
					Vector2(360.0, 250.0),
				],
				"lock_offset": Vector2(0.0, -540.0),
				"loot_offsets": [
					Vector2(-680.0, 120.0),
					Vector2(680.0, 120.0),
					Vector2(-420.0, -560.0),
				],
				"player_spawn": Vector2(0.0, 640.0),
				"ghost_spawns": [
					Vector2(-980.0, -240.0),
					Vector2(980.0, -240.0),
					Vector2(-880.0, 520.0),
					Vector2(880.0, 520.0),
					Vector2(-420.0, -580.0),
					Vector2(420.0, -580.0),
				],
			}
		_:
			return {
				"name": "CLOCKWORK TOWER",
				"act": "MAINSPRING · GEARS & CHIME PULSE",
				"tip": "SPINNING GEARS & HANDS! JUMP THE CHIME RING!",
				"bg_a": Color("#3b2f66"),
				"bg_b": Color("#2b214f"),
				"accent": Color("#ffd859"),
				"slippery": false,
				"door_slots": [
					{"offset": Vector2(0.0, -720.0), "badge": "XII"},
					{"offset": Vector2(624.0, 360.0), "badge": "IV"},
					{"offset": Vector2(-624.0, 360.0), "badge": "VIII"},
				],
				# 4 座旋转黄铜齿轮柱（绘制层动画自转！）
				"obstacles": [
					Rect2(-460.0, -370.0, 132.0, 132.0),
					Rect2(328.0, -370.0, 132.0, 132.0),
					Rect2(-460.0, 180.0, 132.0, 132.0),
					Rect2(328.0, 180.0, 132.0, 132.0),
				],
				"springs": [
					Vector2(-580.0, -40.0),
					Vector2(580.0, -40.0),
					Vector2(0.0, -460.0),
					Vector2(-290.0, 420.0),
					Vector2(290.0, 420.0),
				],
				"spikes": [
					Vector2(-210.0, -230.0),
					Vector2(210.0, -230.0),
					Vector2(-210.0, 230.0),
					Vector2(210.0, 230.0),
				],
				"lock_offset": Vector2(0.0, -300.0),
				"loot_offsets": [
					Vector2(-420.0, -90.0),
					Vector2(420.0, -90.0),
					Vector2(0.0, 330.0),
				],
				"player_spawn": Vector2(0.0, 640.0),
				"ghost_spawns": [
					Vector2(-600.0, -260.0),
					Vector2(600.0, -260.0),
					Vector2(-280.0, -560.0),
					Vector2(280.0, -560.0),
					Vector2(-620.0, 120.0),
					Vector2(620.0, 120.0),
				],
			}


static func get_all_themes() -> Array[int]:
	return [ThemeId.MAZE, ThemeId.TOILET, ThemeId.KEYBOARD, ThemeId.BATHTUB, ThemeId.CLOCK]


static func build_kb_chasm_layout() -> Dictionary:
	return ThemeKbChasm.build_layout()

