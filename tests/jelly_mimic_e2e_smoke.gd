extends SceneTree

## 果冻真·融墙拟态（高墙/矮墙明暗滑轨、旧图彩色滑轨、破壳 2x 与抓包警报）端到端断言。

func _init() -> void:
	call_deferred("_run_checks")

func _run_checks() -> void:
	var scene: PackedScene = load("res://scenes/main.tscn")
	assert(scene != null, "main.tscn 加载失败")
	var main: MainGame = scene.instantiate()
	root.add_child(main)
	await process_frame

	main._start_new_run(false)
	var rv := main._room_view
	var p := main._player
	assert(not rv.current_layout.has("mimic_props"), "KB CHASM 不应再包含地面刻意 mimic_props")
	assert(main._hud.weapon_slots.size() == 1, "HUD 武器坞应为 1 格")

	# 1. 取消自动开门保底验证（进入 B 区跑满 15s 也不自动开门）
	rv.open_gate(ThemeKbChasm.GATE_ID)
	rv.zone_b_entered = true
	for _i in range(30):
		rv.update_room(0.5)
	assert(not rv.doors_unlocked, "取消自动保底后，未踩 KEY 或未清场不应自动开门")

	# 2. 真实冲刺撞上左侧白轴矮墙（LOW_WALL, Rect2(720, 1520, 180, 56)）
	p.global_position = Vector2(810.0, 1606.0)
	p.ground_z = 0.0
	p.z_height = 0.0
	p._dash_dir = Vector2.UP
	p._dash_timer = 0.16
	p.update_player(0.03, rv.obstacles, rv.room_rect, rv)
	assert(p.mimic_phase == PlayerEntity.MimicPhase.TUNING, "冲刺撞上白轴矮墙应进入 TUNING，实际=%d pos=%s" % [p.mimic_phase, str(p.global_position)])
	assert(str(p.get_mimic_ui_state().get("mode", "")) == "value", "低饱和白轴矮墙应自动切为 value 明暗滑轨")
	assert(p.global_position.y >= 1595.0, "融墙后逻辑位置必须稳居墙外，严禁卡墙 y=%.1f" % p.global_position.y)
	var target_v: float = float(p.get_mimic_ui_state()["target_hue"])
	assert(absf(p.mimic_hue - target_v) >= 0.30, "初始明暗值必须错开目标值，防止白给")

	# 3. 调准明暗度融进白墙 -> 鬼进入 SUSPICIOUS 且擦身过不扣血
	main._clear_ghosts()
	var g := main._create_ghost_instance(p.global_position + Vector2(60.0, 0.0), GameConfig.GhostType.WRAITH, false, 0.0, 0.0)
	p._set_mimic_val(target_v)
	p._lock_mimic_color()
	assert(p.mimic_phase == PlayerEntity.MimicPhase.HIDDEN and p.mimic_tier == 1, "调准明暗度应锁定为 PERFECT 伪装")
	p.mimic_tell_active = false
	var hp0 := p.hp
	for _i in range(6):
		g.update_ghost(0.05, p, rv.room_rect, rv.obstacles, 1, rv)
	assert(g.state == GhostEntity.GhostState.SUSPICIOUS, "完美融墙时鬼应进入 SUSPICIOUS 搜寻态，实际=%d" % g.state)
	assert(p.hp == hp0, "完美融墙时鬼擦身而过不应扣血")

	# 4. 主动破壳 POP-OUT 震退鬼 + 给 2.0x 单次强化倍率 + 弹离墙面法线
	g.global_position = p.global_position + Vector2(65.0, 0.0)
	var dist_before := g.global_position.distance_to(p.global_position)
	var y_before := p.global_position.y
	p.cancel_mimic("pop_out")
	assert(p._knockback_vel.y > 100.0, "南面破壳应获得向南弹离墙面的法线速度")
	p.update_player(0.03, rv.obstacles, rv.room_rect, rv)
	assert(p.global_position.y > y_before, "破壳后玩家应顺畅弹离墙外")
	g.update_ghost(0.08, p, rv.room_rect, rv.obstacles, 1, rv)
	var dist_after := g.global_position.distance_to(p.global_position)
	assert(dist_after > dist_before or g._knock_vel.length() > 10.0, "破壳 POP-OUT 应震退近距鬼")
	assert(is_equal_approx(p.consume_pop_bonus(), GameConfig.MIMIC_PERFECT_MULT), "完美破壳应给予 2.0x 单次强化")
	assert(is_equal_approx(p.consume_pop_bonus(), 1.0), "消费后暴击倍率应归 1.0")

	# 5. 严重调错明暗 BUSTED -> 全图鬼切回 CHASE 狂奔（先复位落地状态）
	p.global_position = Vector2(810.0, 1606.0)
	p.ground_z = 0.0
	p.z_height = 0.0
	p.z_velocity = 0.0
	p._knockback_vel = Vector2.ZERO
	p._was_airborne = false
	p._dash_dir = Vector2.UP
	p._dash_timer = 0.16
	p.update_player(0.03, rv.obstacles, rv.room_rect, rv)
	assert(p.mimic_phase == PlayerEntity.MimicPhase.TUNING, "再次冲刺撞矮墙应进入 TUNING")
	p._set_mimic_val(0.05)
	g.alert_to_position(p.global_position, false)
	assert(g.state == GhostEntity.GhostState.SUSPICIOUS, "alert(false) 应置疑惑态")
	p._lock_mimic_color()
	assert(p.mimic_phase == PlayerEntity.MimicPhase.BUSTED_STUN, "明暗严重不符应进入 BUSTED_STUN")
	assert(g.state == GhostEntity.GhostState.CHASE, "BUSTED 后全图鬼应立即恢复 CHASE 追杀")

	# 6. 冲刺撞上北侧深蓝高墙（HIGH_WALL, Rect2(120, 890, 1100, 62), base_z=32）
	p.mimic_phase = PlayerEntity.MimicPhase.NONE
	p.global_position = Vector2(600.0, 982.0)
	p.ground_z = 32.0
	p.z_height = 32.0
	p._dash_dir = Vector2.UP
	p._dash_timer = 0.16
	p.update_player(0.03, rv.obstacles, rv.room_rect, rv)
	assert(p.mimic_phase == PlayerEntity.MimicPhase.TUNING, "冲刺撞上北高墙应进入 TUNING")
	assert(str(p.get_mimic_ui_state().get("mode", "")) == "value", "深暗高墙应使用 value 明暗滑轨")
	assert(p.global_position.y >= 971.0, "撞高墙后逻辑位置必须稳居墙外")

	# 7. 非平面蒸汽大澡堂彩色粉红香皂墙验证 hue 彩虹滑轨
	p.cancel_mimic("timeout")
	rv.load_theme_layout(MapCatalog.ThemeId.BATHTUB, "normal", [GameConfig.DoorType.SPRING, GameConfig.DoorType.BARRETT, GameConfig.DoorType.MYSTERY])
	p.global_position = Vector2(880.0, 1596.0)
	p.ground_z = 0.0
	p.z_height = 0.0
	p.z_velocity = 0.0
	p._knockback_vel = Vector2.ZERO
	p._was_airborne = false
	p._dash_dir = Vector2.UP
	p._dash_timer = 0.16
	p.update_player(0.03, rv.obstacles, rv.room_rect, rv)
	assert(p.mimic_phase == PlayerEntity.MimicPhase.TUNING, "非平面澡堂冲刺撞粉红香皂矮墙应进入 TUNING")
	assert(str(p.get_mimic_ui_state().get("mode", "")) == "hue", "彩色粉红香皂墙应自动切回 hue 彩虹滑轨")

	print("SMOKE_WALL_MIMIC_E2E_OK no_fake_props=ok low_wall_value=ok high_wall_value=ok legacy_hue=ok pop_out_2x=ok busted_alert=ok")
	quit(0)
