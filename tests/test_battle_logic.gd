extends SceneTree
## 화면 없이 전투 로직만 확인하는 테스트.
## 실행: Godot_v4.7.2-stable_win64_console.exe --headless --path . --script res://tests/test_battle_logic.gd

const P := BattleUnit.Team.PLAYER
const E := BattleUnit.Team.ENEMY

var _failures: int = 0
var _current_test: String = ""


func _init() -> void:
	_run("속도 순서", _test_speed_order)
	_run("근접은 앞줄만, 원거리는 뒷줄도", _test_melee_and_ranged_targets)
	_run("근접 공격은 앞줄에서만", _test_melee_needs_front_row)
	_run("앞줄 전멸 → 뒷줄 끌려 나옴", _test_pull_forward)
	_run("흡혈: 공격하면 피", _test_blood_gain)
	_run("약점 → 1.5배 + 비틀거림", _test_weakness_stagger)
	_run("방어 → 피해 절반", _test_defend)
	_run("영주 사망 = 패배, 동료는 부상", _test_lord_death_and_injury)
	_run("매혹의 눈", _test_charm)
	_run("박쥐로 변신", _test_bat_form)
	_run("수호", _test_protect)
	_run("자리 바꾸기", _test_swap)
	_run("피 비용과 피의 폭풍", _test_blood_cost_and_storm)
	_run("아이템", _test_items)
	_run("조사", _test_josa)
	_run("실제 데이터로 자동 전투", _test_auto_battle_with_real_data)
	print("\n결과: %s (실패 %d)" % ["통과" if _failures == 0 else "실패", _failures])
	quit(1 if _failures > 0 else 0)


# ── 도우미 ────────────────────────────────────────────

func _run(test_name: String, test: Callable) -> void:
	_current_test = test_name
	print("[%s]" % test_name)
	test.call()


func _check(cond: bool, label: String) -> void:
	if cond:
		print("  ok   ", label)
	else:
		_failures += 1
		print("  FAIL ", label)


func _skill(props: Dictionary = {}) -> SkillData:
	var s := SkillData.new()
	s.display_name = "공격"
	s.usable_row = BattleTypes.Row.FRONT
	for key: String in props:
		s.set(key, props[key])
	return s


func _data(unit_name: String, hp: int, atk: int, def: int, spd: int, props: Dictionary = {}) -> UnitData:
	var d := UnitData.new()
	d.display_name = unit_name
	d.max_hp = hp
	d.attack = atk
	d.defense = def
	d.speed = spd
	d.basic_attack = _skill()
	for key: String in props:
		d.set(key, props[key])
	return d


func _unit(team: BattleUnit.Team, slot: int, d: UnitData) -> BattleUnit:
	return BattleUnit.new(d, team, slot)


func _logic(list: Array[BattleUnit]) -> BattleLogic:
	var logic := BattleLogic.new(list)
	logic.rng.seed = 1
	return logic


# ── 테스트 ────────────────────────────────────────────

func _test_speed_order() -> void:
	var slow := _unit(P, 0, _data("느림", 10, 3, 0, 1))
	var fast := _unit(E, 0, _data("빠름", 10, 3, 0, 9))
	var logic := _logic([slow, fast])
	_check(logic.next_turn() == fast, "빠른 유닛 먼저")
	_check(logic.next_turn() == slow, "그다음 느린 유닛")
	_check(logic.next_turn() == fast and logic.round_number == 2, "2라운드로 넘어감")


func _test_melee_and_ranged_targets() -> void:
	var me := _unit(P, 0, _data("나", 10, 5, 0, 5))
	var front := _unit(E, 1, _data("앞", 10, 1, 0, 1))
	var back := _unit(E, 3, _data("뒤", 10, 1, 0, 1))
	var logic := _logic([me, front, back])
	var melee := _skill()
	var ranged := _skill({"reach": BattleTypes.Reach.RANGED, "usable_row": BattleTypes.Row.ANY})
	_check(logic.get_skill_targets(me, melee) == [front], "근접: 앞줄만")
	_check(logic.get_skill_targets(me, ranged).size() == 2, "원거리: 앞·뒷줄 모두")


func _test_melee_needs_front_row() -> void:
	var me := _unit(P, 3, _data("뒷줄", 10, 5, 0, 5))
	var buddy := _unit(P, 0, _data("앞줄", 10, 5, 0, 5))
	var foe := _unit(E, 0, _data("적", 10, 1, 0, 1))
	var logic := _logic([me, buddy, foe])
	_check(logic.skill_block_reason(me, me.data.basic_attack) == "앞줄에서만", "뒷줄에선 근접 불가")


func _test_pull_forward() -> void:
	var me := _unit(P, 0, _data("나", 10, 50, 0, 5))
	var front := _unit(E, 0, _data("앞", 5, 1, 0, 1))
	var back := _unit(E, 4, _data("뒤", 10, 1, 0, 1))
	var logic := _logic([me, front, back])
	logic.use_skill(me, me.data.basic_attack, front)
	_check(not front.is_alive(), "앞줄 적 쓰러짐")
	_check(back.is_front(), "뒷줄 적이 앞줄로 (칸 %d)" % back.slot)


func _test_blood_gain() -> void:
	var lord_data := _data("영주", 30, 10, 0, 5, {"is_lord": true})
	lord_data.basic_attack = _skill({"blood_gain_flat": 2})
	var lord := _unit(P, 0, lord_data)
	var foe := _unit(E, 0, _data("적", 100, 1, 0, 1))
	var logic := _logic([lord, foe])
	logic.use_skill(lord, lord.data.basic_attack, foe)
	_check(logic.blood == 2, "기본 공격 피 +2 (실제 %d)" % logic.blood)
	var slash := _skill({"power": 1.2, "blood_gain_ratio": 0.3})
	logic.use_skill(lord, slash, foe)
	_check(logic.blood == 2 + 3, "흡혈 베기: 12 피해의 30%% = 3 (실제 %d)" % (logic.blood - 2))
	_check(logic.blood_gained == 5, "전투 중 모은 피 기록")


func _test_weakness_stagger() -> void:
	var me := _unit(P, 0, _data("나", 10, 10, 0, 9))
	var weak_typed: Array[BattleTypes.Element] = [BattleTypes.Element.FIRE]
	var foe := _unit(E, 0, _data("구울", 50, 1, 0, 5, {"weaknesses": weak_typed}))
	var logic := _logic([me, foe])
	_check(logic.next_turn() == me, "내 차례")
	logic.use_skill(me, _skill({"element": BattleTypes.Element.FIRE}), foe)
	_check(foe.hp == 50 - 15, "10 × 1.5 = 15 피해 (실제 %d)" % (50 - foe.hp))
	_check(logic.next_turn() == me, "적은 비틀거려 차례를 놓치고 다시 내 차례")


func _test_defend() -> void:
	var me := _unit(P, 0, _data("나", 30, 1, 0, 5))
	var foe := _unit(E, 0, _data("적", 30, 10, 0, 1))
	var logic := _logic([me, foe])
	logic.defend(me)
	logic.use_skill(foe, foe.data.basic_attack, me)
	_check(me.hp == 25, "10 → 5 피해 (실제 %d)" % (30 - me.hp))
	me.begin_turn()
	_check(not me.defending, "내 차례가 오면 방어 풀림")


func _test_lord_death_and_injury() -> void:
	var lord := _unit(P, 0, _data("영주", 5, 1, 0, 5, {"is_lord": true}))
	var buddy := _unit(P, 1, _data("동료", 5, 1, 0, 5))
	var foe := _unit(E, 0, _data("적", 50, 10, 0, 1))
	var logic := _logic([lord, buddy, foe])
	logic.use_skill(foe, foe.data.basic_attack, buddy)
	_check(logic.get_result() == BattleLogic.Result.ONGOING, "동료가 쓰러져도 전투 계속")
	_check(logic.get_injured_companions() == [buddy], "동료는 부상 목록에")
	logic.use_skill(foe, foe.data.basic_attack, lord)
	_check(logic.get_result() == BattleLogic.Result.DEFEAT, "영주가 쓰러지면 패배")


func _test_charm() -> void:
	var lord := _unit(P, 3, _data("영주", 30, 5, 0, 9, {"is_lord": true}))
	var buddy := _unit(P, 0, _data("동료", 30, 5, 0, 5))
	var foe_a := _unit(E, 0, _data("적A", 30, 10, 0, 4))
	var foe_b := _unit(E, 1, _data("적B", 30, 10, 0, 3))
	var logic := _logic([lord, buddy, foe_a, foe_b])
	logic.blood = 20
	var gaze := _skill({"usable_row": BattleTypes.Row.BACK, "reach": BattleTypes.Reach.RANGED, "power": 0.0,
		"effect": BattleTypes.Effect.CHARM, "cost_type": BattleTypes.Cost.BLOOD, "cost": 20})
	_check(logic.can_use_skill(lord, gaze), "뒷줄 + 피 20 → 사용 가능")
	logic.use_skill(lord, gaze, foe_a)
	_check(foe_a.charmed and logic.blood == 0, "적A 매혹, 피 20 소모")
	logic.run_ai_turn(foe_a)
	_check(foe_b.hp == 20 and buddy.hp == 30 and lord.hp == 30, "적A가 적B를 공격")
	_check(not foe_a.charmed, "매혹은 1턴")


func _test_bat_form() -> void:
	var lord := _unit(P, 0, _data("영주", 30, 5, 0, 9, {"is_lord": true}))
	var buddy := _unit(P, 1, _data("동료", 30, 5, 0, 5))
	var foe := _unit(E, 0, _data("적", 30, 10, 0, 1))
	var logic := _logic([lord, buddy, foe])
	logic.blood = 10
	var bat := _skill({"usable_row": BattleTypes.Row.ANY, "target": BattleTypes.Target.SELF, "power": 0.0,
		"effect": BattleTypes.Effect.BAT_FORM, "cost_type": BattleTypes.Cost.BLOOD, "cost": 10})
	logic.next_turn()
	logic.use_skill(lord, bat)
	logic.use_skill(foe, foe.data.basic_attack, lord)
	_check(lord.hp == 30, "다음 차례까지 회피")
	lord.begin_turn()
	_check(not lord.evading and lord.free_swap, "차례가 오면 회피 끝, 자리 바꾸기 공짜")
	_check(logic.swap(lord, 3) == false, "공짜 자리 바꾸기는 행동을 안 씀")
	_check(logic.swap(lord, 0) == true, "두 번째부터는 행동을 씀")


func _test_protect() -> void:
	var guard := _unit(P, 0, _data("경비", 40, 5, 5, 5))
	var weak := _unit(P, 1, _data("약골", 10, 5, 0, 5))
	var foe := _unit(E, 0, _data("적", 30, 10, 0, 1))
	var logic := _logic([guard, weak, foe])
	var protect := _skill({"usable_row": BattleTypes.Row.ANY, "target": BattleTypes.Target.ALLY_ONE,
		"power": 0.0, "effect": BattleTypes.Effect.PROTECT})
	_check(not logic.get_skill_targets(guard, protect).has(guard), "자기 자신은 수호 불가")
	logic.use_skill(guard, protect, weak)
	logic.use_skill(foe, foe.data.basic_attack, weak)
	_check(weak.hp == 10 and guard.hp == 35, "경비가 대신 맞음 (10-5=5)")


func _test_swap() -> void:
	var a := _unit(P, 0, _data("A", 10, 1, 0, 1))
	var b := _unit(P, 3, _data("B", 10, 1, 0, 1))
	var foe := _unit(E, 0, _data("적", 10, 1, 0, 1))
	var logic := _logic([a, b, foe])
	_check(not logic.get_swap_slots(a).has(4), "혼자 앞줄인데 빈 뒷줄로는 못 감")
	_check(logic.get_swap_slots(a).has(3), "뒷줄 B와는 바꿀 수 있음")
	logic.swap(a, 3)
	_check(a.slot == 3 and b.slot == 0, "자리 교환됨")


func _test_blood_cost_and_storm() -> void:
	var lord := _unit(P, 0, _data("영주", 30, 10, 0, 9, {"is_lord": true}))
	var f1 := _unit(E, 0, _data("적1", 5, 1, 0, 1))
	var f2 := _unit(E, 3, _data("적2", 30, 1, 0, 1))
	var logic := _logic([lord, f1, f2])
	var storm := _skill({"usable_row": BattleTypes.Row.ANY, "target": BattleTypes.Target.ENEMY_ALL,
		"cost_type": BattleTypes.Cost.BLOOD, "cost": 50, "blood_per_kill": 10})
	logic.blood = 49
	_check(logic.skill_block_reason(lord, storm) == "피 부족", "피 49로는 못 씀")
	logic.blood = 50
	logic.use_skill(lord, storm)
	_check(not f1.is_alive() and f2.hp == 20, "적 전체 공격 (뒷줄 포함)")
	_check(logic.blood == 10, "1명 쓰러뜨려 피 +10 (실제 %d)" % logic.blood)


func _test_items() -> void:
	var me := _unit(P, 0, _data("나", 30, 1, 0, 1))
	var foe := _unit(E, 0, _data("적", 10, 1, 0, 1))
	var logic := _logic([me, foe])
	var potion := ItemData.new()
	potion.display_name = "물약"
	potion.heal = 20
	logic.add_item(potion, 1)
	me.take_damage(25)
	logic.use_item(me, potion, me)
	_check(me.hp == 25, "HP 20 회복")
	_check(not logic.has_item(potion), "개수 소모")


## 실제 data/ 조우로 양쪽 다 AI가 싸워서 끝나는지만 본다 (밸런스 감 잡기용)
func _test_auto_battle_with_real_data() -> void:
	var encounter: EncounterData = load("res://data/encounters/forest_ambush.tres")
	_check(encounter != null and encounter.party.size() == 3 and encounter.enemies.size() == 3, "조우 데이터 로드")
	var wins: int = 0
	var total_turns: int = 0
	var all_ended: bool = true
	for seed_value in 20:
		var logic := BattleLogic.from_encounter(encounter)
		logic.rng.seed = seed_value
		var turns: int = 0
		while turns < 200:
			var actor: BattleUnit = logic.next_turn()
			if actor == null:
				break
			turns += 1
			if actor.team == P:
				_auto_player_turn(logic, actor)
			else:
				logic.run_ai_turn(actor)
		all_ended = all_ended and logic.is_over()
		total_turns += turns
		if logic.get_result() == BattleLogic.Result.VICTORY:
			wins += 1
	_check(all_ended, "20판 모두 끝남")
	print("       (참고) 단순 AI 아군 승률 %d/20, 평균 %d턴" % [wins, total_turns / 20])


## 테스트용 단순 아군: 쓸 수 있는 첫 공격 스킬, 없으면 기본 공격, 그것도 안 되면 방어
func _auto_player_turn(logic: BattleLogic, actor: BattleUnit) -> void:
	var choices: Array[SkillData] = actor.data.skills.duplicate()
	choices.append(actor.data.basic_attack)
	for skill in choices:
		if skill.power > 0.0 and skill.target == BattleTypes.Target.ENEMY_ONE and logic.can_use_skill(actor, skill):
			logic.use_skill(actor, skill, logic.get_skill_targets(actor, skill)[0])
			return
	logic.defend(actor)


func _test_josa() -> void:
	_check(BattleTypes.josa("영주", "이", "가") == "영주가", "받침 없음 → 가")
	_check(BattleTypes.josa("경비대장", "이", "가") == "경비대장이", "받침 있음 → 이")
	_check(BattleTypes.josa("회복 물약", "을", "를") == "회복 물약을", "물약 → 을")
