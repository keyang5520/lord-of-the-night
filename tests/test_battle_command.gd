extends SceneTree
## 동료 지휘 (C-156): 표적 · 전체 명령 (몰아쳐라 · 지켜라 · 끊어라) · 끊기 성향 · 지명. 화면 없이 로직만.
## 실행: Godot_v4.7.2-stable_win64_console.exe --headless --path . --script res://tests/test_battle_command.gd

const P := BattleUnit.Team.PLAYER
const E := BattleUnit.Team.ENEMY
## 명령 없이 돌린 [자동] 전투 결과 (C-156 구현 전 코드로 잰 값): 전투 번호:시드:끝난 초:유닛 HP들.
## 지휘를 안 쓰면 동료 행동이 그대로인지 확인 (밸런스 리포트 대신)
const BEFORE: String = "1:0:9.0:128,150,0|1:1:9.0:128,150,0|1:2:9.0:127,150,0|2:0:18.3:100,150,0,0|2:1:18.4:100,150,0,0|2:2:16.8:100,150,0,0|3:0:21.1:129,93,56,0|3:1:21.1:140,121,52,0|3:2:25.0:134,73,39,0|4:0:18.3:140,99,80,51,0|4:1:15.1:126,130,80,40,0|4:2:15.0:119,128,80,46,0|5:0:22.4:147,121,88,47,44,78|5:1:25.0:147,147,88,50,48,62|5:2:24.8:147,144,88,50,46,66|6:0:30.0:134,76,88,80,0,41,0,6|6:1:30.0:110,72,88,80,0,45,0,41|6:2:30.1:115,80,88,80,0,22,0,42|7:0:47.0:0,69,102,88,80,0,0,0,0|7:1:48.7:0,47,102,88,80,0,0,0,0|7:2:46.4:0,22,102,88,80,0,0,0,0|8:0:39.2:71,84,95,15,24,102,87,78,43|8:1:28.1:89,0,54,50,44,385,402,332,418|8:2:24.1:100,0,69,75,44,243,459,258,418|9:0:24.0:94,0,0,73,38,265,615,0,517|9:1:60.0:17,77,0,0,0,95,124,0,102|9:2:60.0:2,84,0,0,0,113,121,0,102|10:0:33.0:87,186,116,104,90,0,0,0,0,0|10:1:32.7:54,186,116,104,90,0,0,0,0,0|10:2:32.4:84,186,116,104,90,0,0,0,0,0"

var _failures: int = 0


func _init() -> void:
	_run("명령 없이 = 전과 같은 결과 (같은 시드)", _test_no_command_same)
	_run("몰아쳐라 = 전원 공격 성향과 같은 결과 (같은 시드)", _test_charge_equals_aggressive)
	_run("전체 명령 · 풀기 · 개인 성향 따로", _test_command_toggle)
	_run("끊기: 예고 없으면 끊는 스킬을 아낌 · 예고가 뜨면 그 적에게", _test_interrupt)
	_run("지명: 다음 행동 고정 · 재사용 6초 · 기절 · 매혹 · 영주는 못 함", _test_appoint)
	_run("[자동]은 지명을 안 씀 · 표적 · 명령은 남음", _test_auto_keeps_command)
	print("")
	print("실패 %d개" % _failures if _failures > 0 else "모두 통과")
	quit(1 if _failures > 0 else 0)


func _run(test_name: String, test: Callable) -> void:
	print("[%s]" % test_name)
	test.call()


func _check(cond: bool, label: String) -> void:
	if cond:
		print("  ok   ", label)
	else:
		_failures += 1
		print("  FAIL ", label)


func _rules() -> BattleRules:
	var r := BattleRules.new()
	r.damage_variance = 0.0
	r.crit_chance = 0.0
	r.enemy_damage_mult = 1.0
	r.enemy_hp_mult = 1.0
	r.start_jitter = 0.0
	return r


func _skill(props: Dictionary = {}) -> SkillData:
	var s := SkillData.new()
	s.display_name = String(props.get("display_name", "기술"))
	s.id = String(props.get("id", s.display_name))
	s.usable_row = BattleTypes.Row.ANY
	for key: String in props:
		if not key in ["effect", "effect_seconds", "display_name", "id"]:
			s.set(key, props[key])
	if props.has("effect"):
		var e := SkillEffect.make(props.effect, 0, props.get("effect_seconds", 2.5))
		var list: Array[SkillEffect] = [e]
		s.effects = list
	return s


func _data(unit_name: String, hp: int, atk: int, props: Dictionary = {}) -> UnitData:
	var d := UnitData.new()
	d.display_name = unit_name
	d.id = unit_name
	d.max_hp = hp
	d.attack = atk
	d.beat = 2.0
	d.basic_attack = _skill({"display_name": "공격", "is_basic_attack": true, "usable_row": BattleTypes.Row.FRONT})
	for key: String in props:
		d.set(key, props[key])
	return d


func _logic(list: Array[BattleUnit]) -> BattleLogic:
	var logic := BattleLogic.new(list, _rules())
	logic.rng.seed = 1
	return logic


## [자동]으로 끝까지 (제압이 생기면 제압하고 다시 켬). 결과 한 줄: 끝난 초 · 유닛 HP들
func _fight(logic: BattleLogic) -> String:
	logic.auto_lord = true
	var guard: int = 0
	while not logic.is_over() and guard < 9000:
		guard += 1
		logic.step()
		if not logic.auto_lord:
			logic.auto_stop_reason = ""
			for t in logic.get_subdue_targets():
				logic.subdue(t)
			logic.auto_lord = true
	var hps: PackedStringArray = []
	for u in logic.units:
		hps.append(str(u.hp))
	return "%.1f:%s" % [logic.time, ",".join(hps)]


func _encounter(i: int) -> EncounterData:
	return load("res://data/encounters/stage1_%02d.tres" % i)


# ── 테스트 ────────────────────────────────────────────

func _test_no_command_same() -> void:
	var expected: Dictionary = {}
	for entry: String in BEFORE.split("|"):
		var parts: PackedStringArray = entry.split(":")
		expected["%s:%s" % [parts[0], parts[1]]] = "%s:%s" % [parts[2], parts[3]]
	var same: int = 0
	var diff: PackedStringArray = []
	for key: String in expected:
		var parts: PackedStringArray = key.split(":")
		var logic := BattleLogic.from_encounter(_encounter(int(parts[0])))
		logic.rng.seed = int(parts[1])
		var got: String = _fight(logic)
		if got == expected[key]:
			same += 1
		else:
			diff.append("%s → %s (전 %s)" % [key, got, expected[key]])
	_check(diff.is_empty(), "밤별 전투 10개 × 시드 3: %d / %d 같음 %s" % [same, expected.size(), " · ".join(diff)])


func _test_charge_equals_aggressive() -> void:
	var same: int = 0
	var total: int = 0
	var differs_from_balanced: bool = false
	for i in [5, 6, 7, 8, 9, 10]:
		for seed_value in 3:
			var commanded := BattleLogic.from_encounter(_encounter(i))
			commanded.rng.seed = seed_value
			var opened: bool = commanded.set_command(BattleTypes.Stance.AGGRESSIVE)
			if seed_value == 0:
				_check(opened, "전투 %d: 명령이 열려 있음" % i)
			var personal := BattleLogic.from_encounter(_encounter(i))
			personal.rng.seed = seed_value
			for u in personal.units:
				if u.team == P and not u.data.is_lord:
					u.stance = BattleTypes.Stance.AGGRESSIVE
			var plain := BattleLogic.from_encounter(_encounter(i))
			plain.rng.seed = seed_value
			var a: String = _fight(commanded)
			total += 1
			if a == _fight(personal):
				same += 1
			if a != _fight(plain):
				differs_from_balanced = true
	_check(same == total, "몰아쳐라 = 동료마다 공격 성향: %d / %d 같음" % [same, total])
	_check(differs_from_balanced, "명령이 실제로 행동을 바꿈 (균형과 결과가 다른 판이 있음)")


func _test_command_toggle() -> void:
	var lord := BattleUnit.new(_data("영주", 200, 10, {"is_lord": true}), P, 1)
	var volk := BattleUnit.new(_data("볼크", 200, 10), P, 0)
	var lira := BattleUnit.new(_data("리라", 100, 10), P, 3)
	lira.stance = BattleTypes.Stance.PROTECT
	var wolf := BattleUnit.new(_data("늑대", 300, 5), E, 0)
	var logic := _logic([lord, volk, lira, wolf])
	_check(logic.command == -1 and logic.effective_stance(volk) == BattleTypes.Stance.BALANCED, "명령 없음: 개인 성향 (볼크 균형)")
	logic.set_command(BattleTypes.Stance.INTERRUPT)
	_check(logic.effective_stance(volk) == BattleTypes.Stance.INTERRUPT and logic.effective_stance(lira) == BattleTypes.Stance.INTERRUPT, "끊어라: 전원 끊기")
	_check(logic.effective_stance(lord) == lord.stance and not logic.follows_command(lord), "영주는 명령과 상관없음")
	logic.set_unit_stance(lira, BattleTypes.Stance.AGGRESSIVE)
	_check(logic.effective_stance(lira) == BattleTypes.Stance.AGGRESSIVE and logic.effective_stance(volk) == BattleTypes.Stance.INTERRUPT, "명령 중 리라만 따로 바꿈 → 리라만 개인 성향")
	logic.set_command(BattleTypes.Stance.PROTECT)
	_check(logic.effective_stance(lira) == BattleTypes.Stance.PROTECT, "새 명령은 따로 바꾼 동료도 덮음")
	logic.set_command(BattleTypes.Stance.PROTECT)
	_check(logic.command == -1 and logic.effective_stance(volk) == BattleTypes.Stance.BALANCED and logic.effective_stance(lira) == BattleTypes.Stance.AGGRESSIVE, "같은 명령 다시 = 풀기 → 개인 성향 (볼크 균형 · 리라 공격)")
	logic.set_command(BattleTypes.Stance.AGGRESSIVE)
	logic.set_command(-1)
	_check(logic.command == -1, "[명령 풀기] (-1)")
	logic.set_command(BattleTypes.Stance.BALANCED)
	_check(logic.command == -1, "균형은 명령이 아님 (풀기)")
	logic.command_open = false
	_check(not logic.set_command(BattleTypes.Stance.AGGRESSIVE) and logic.command == -1, "명령이 안 열렸으면 못 씀")


func _test_interrupt() -> void:
	var lord := BattleUnit.new(_data("영주", 300, 10, {"is_lord": true}), P, 1)
	var bash := _skill({"display_name": "방패 밀치기", "reach": BattleTypes.Reach.RANGED, "power": 0.5, "cooldown_sec": 6.0, "effect": BattleTypes.Effect.STUN})
	var shot := _skill({"display_name": "쏘기", "reach": BattleTypes.Reach.RANGED, "power": 1.2, "cooldown_sec": 6.0})
	var volk_data := _data("볼크", 300, 10)
	volk_data.skills = [bash, shot] as Array[SkillData]
	var volk := BattleUnit.new(volk_data, P, 0)
	var wolf := BattleUnit.new(_data("늑대", 300, 5), E, 0)
	var archer := BattleUnit.new(_data("궁수", 300, 5), E, 3)
	var captain := BattleUnit.new(_data("대장", 300, 5), E, 4)
	var logic := _logic([lord, volk, wolf, archer, captain])
	_check(logic.is_interrupt_skill(bash) and not logic.is_interrupt_skill(shot), "끊는 스킬 = 기절 · 늦추기 · enemy_casting")
	_check(logic._companion_choose(volk).skill == bash, "명령 없음 (균형): 기절 스킬도 칸 순서대로 바로 씀")
	logic.set_command(BattleTypes.Stance.INTERRUPT)
	var action: Dictionary = logic._companion_choose(volk)
	_check(action.skill == shot, "끊어라 · 예고 없음: 기절 스킬은 아끼고 다음 스킬 (%s)" % (action.skill.display_name if action.skill else "웅크림"))
	logic.set_focus(captain)
	_check(logic._companion_choose(volk).target == captain, "예고가 없으면 표적 먼저")
	var big := _skill({"display_name": "큰 기술", "reach": BattleTypes.Reach.RANGED, "power": 3.0, "weight": 2})
	archer.cast_skill = big
	archer.cast_target = lord
	archer.cast_left = 1.5
	archer.cast_total = 2.0
	captain.cast_skill = big
	captain.cast_target = lord
	captain.cast_left = 0.8
	captain.cast_total = 2.0
	action = logic._companion_choose(volk)
	_check(action.skill == bash and action.target == captain, "예고가 뜨면 끊는 스킬 → 예고가 가장 빨리 끝나는 적 (대장 0.8초)")
	volk.cooldowns[bash] = 3.0
	action = logic._companion_choose(volk)
	_check(action.skill == shot and action.target == captain, "끊는 스킬이 대기 중이면 다른 스킬도 그 적에게 (표적보다 먼저)")
	logic.use_skill(volk, bash, captain)
	_check(not captain.is_casting(), "기절로 예고가 끊김")
	captain.remove_status(BattleTypes.Status.STUN)
	archer.cancel_cast()
	var runner := BattleUnit.new(_data("목격자", 300, 5), E, 1)
	logic.units.append(runner)
	runner.flee_left = 3.0
	runner.flee_total = 6.0
	volk.cooldowns.clear()
	action = logic._companion_choose(volk)
	_check(action.skill == bash and action.target == runner, "도망 바를 띄운 적도 끊기 대상 (C-127)")
	logic.set_command(-1)
	runner.flee_left = 0.0
	volk.cooldowns.clear()
	logic.set_focus(captain)
	_check(logic._companion_choose(volk).skill == bash, "명령을 풀면 다시 칸 순서 (균형)")


func _test_appoint() -> void:
	var lord := BattleUnit.new(_data("영주", 300, 10, {"is_lord": true}), P, 1)
	var bash := _skill({"display_name": "방패 밀치기", "reach": BattleTypes.Reach.RANGED, "power": 0.5, "cooldown_sec": 12.0, "effect": BattleTypes.Effect.STUN, "ai_condition": BattleTypes.AiCondition.ENEMY_CASTING})
	var volk_data := _data("볼크", 300, 10)
	volk_data.skills = [bash] as Array[SkillData]
	var volk := BattleUnit.new(volk_data, P, 0)
	var lira := BattleUnit.new(_data("리라", 300, 10), P, 3)
	var wolf := BattleUnit.new(_data("늑대", 900, 1), E, 0)
	var boss := BattleUnit.new(_data("검문소 대장", 900, 1), E, 3)
	var logic := _logic([lord, volk, lira, wolf, boss])
	logic.start()
	volk.cooldowns.clear()  # 시작 때 대기 절반 → 비움
	lira.cooldowns.clear()
	volk.beat_timer = 1.5
	_check(logic._companion_choose(volk).skill != bash, "평소엔 조건 (예고 중인 적)이 안 맞아 안 씀")
	var said: Array[String] = []
	logic.message.connect(func(text: String) -> void: said.append(text))
	var signalled: Array[String] = []
	logic.appointed.connect(func(_u: BattleUnit, id: String) -> void: signalled.append(id))
	_check(not logic.appoint(lord, bash, boss), "영주는 지명 못 함")
	_check(logic.appoint(volk, bash, boss), "볼크 지명: 방패 밀치기 → 검문소 대장 (조건 무시)")
	_check(volk.beat_timer == 0.0 and logic.appoint_left > 5.9, "박자 시계 0 · 재사용 6초")
	_check(said.has("지명: 볼크 — 방패 밀치기 → 검문소 대장") and signalled == ["방패 밀치기"], "전투 기록 · 신호")
	_check(not logic.appoint(lira, lira.data.basic_attack, wolf) and logic.appoint_block_reason(lira) != "", "6초 안에 두 번째 지명은 안 됨 (동료 전체)")
	logic.step()
	_check(volk.cooldowns.has(bash) and boss.has_status(BattleTypes.Status.STUN) and volk.forced.is_empty(), "다음 행동 = 그 스킬 · 그 대상 (기절)")
	logic.run_for(6.0)
	_check(logic.appoint_block_reason(lira) == "", "6초 뒤 다시 지명 가능")
	_check(logic.appoint_skill_block(volk, bash) != "", "대기 중인 스킬은 고를 수 없음")
	# 대상이 그새 쓰러지면 같은 스킬의 보통 대상
	var strike := _skill({"display_name": "찌르기", "reach": BattleTypes.Reach.RANGED, "power": 1.0, "cooldown_sec": 6.0})
	var lira2_data := lira.data
	lira2_data.skills = [strike] as Array[SkillData]
	_check(logic.appoint(lira, strike, boss), "리라 지명: 찌르기 → 대장")
	boss.hp = 0
	boss.leave_field()
	var hp_before: int = wolf.hp
	logic.step()
	_check(wolf.hp < hp_before and lira.cooldowns.has(strike), "대상이 쓰러졌으면 같은 스킬을 보통 대상 (늑대)에게")
	# 기절 · 매혹 동료는 못 고름
	logic.appoint_left = 0.0
	volk.add_status(BattleTypes.Status.STUN, 2.5)
	_check(not logic.appoint(volk, volk.data.basic_attack, wolf) and logic.appoint_block_reason(volk) == "기절", "기절한 동료 지명 false")
	volk.remove_status(BattleTypes.Status.STUN)
	volk.add_status(BattleTypes.Status.CHARM, 4.0)
	_check(logic.appoint_block_reason(volk) == "매혹", "매혹된 동료 지명 false")
	logic.appoint_open = false
	_check(logic.appoint_block_reason() == "잠김", "사냥 길드 2레벨 전엔 잠김")


func _test_auto_keeps_command() -> void:
	var logic := BattleLogic.from_encounter(_encounter(8))
	logic.rng.seed = 2
	logic.set_command(BattleTypes.Stance.PROTECT)
	var foe: BattleUnit = null
	for u in logic.units:
		if u.team == E:
			foe = u
			break
	logic.set_focus(foe)
	logic.auto_lord = true
	logic.run_for(5.0)
	var forced: bool = logic.units.any(func(u: BattleUnit) -> bool: return not u.forced.is_empty())
	_check(logic.appoint_left == 0.0 and not forced, "[자동] 5초: 지명 없음")
	_check(logic.command == BattleTypes.Stance.PROTECT and (logic.focus_target == foe or not foe.is_active()), "표적 · 명령은 그대로")
