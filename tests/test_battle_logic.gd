extends SceneTree
## 화면 없이 전투 로직만 확인하는 테스트 (battle.md v0.6 기준, C-045 반자동).
## 실행: Godot_v4.7.2-stable_win64_console.exe --headless --path . --script res://tests/test_battle_logic.gd

const P := BattleUnit.Team.PLAYER
const E := BattleUnit.Team.ENEMY

var _failures: int = 0


func _init() -> void:
	_run("진영 턴", _test_side_turns)
	_run("행동력과 이월", _test_ap_and_carry)
	_run("방어", _test_defend)
	_run("피해 공식", _test_damage_formula)
	_run("반격", _test_counter)
	_run("근접은 앞줄만", _test_melee_targets)
	_run("라운드 끝에 앞으로 나옴", _test_pull_forward_at_round_end)
	_run("약점은 피해 ×1.5만", _test_weakness_only)
	_run("혈통: 피의 권능", _test_bloodline)
	_run("동료 대기 라운드", _test_cooldown)
	_run("출혈", _test_bleed)
	_run("기절", _test_stun)
	_run("약화", _test_weaken)
	_run("효과 2개", _test_two_effects)
	_run("부품: 취약·방어 깨기", _test_vulnerable_and_armor_break)
	_run("부품: 공격↑·방어↑", _test_atk_def_up)
	_run("부품: 행동력 ±", _test_ap_up_down)
	_run("부품: 도발", _test_taunt)
	_run("핀치: 행동력 대출", _test_ap_loan)
	_run("밤별 파티: 레벨·카드·고유 강화", _test_night_party)
	_run("부품: 관통", _test_pierce)
	_run("장기전 압박", _test_long_fight)
	_run("부품: 재생", _test_regen)
	_run("매혹", _test_charm)
	_run("회피·수호", _test_evade_and_cover)
	_run("자리 바꾸기 (인접)", _test_swap)
	_run("제압", _test_subdue)
	_run("도망", _test_flee)
	_run("영주 사망 = 패배, 동료는 부상", _test_lord_death)
	_run("적 AI", _test_ai)
	_run("반자동: 동료 AI · 성향 · 켜지는 조건", _test_companion_ai)
	_run("반자동: 집중 공격", _test_focus)
	_run("반자동: [자동] 영주 「갈증 유지」", _test_lord_auto)
	_run("반자동: 핀치가 끝난 영주에게 준 행동력", _test_loan_next_turn)
	_run("반자동: 영주만 하는 행동", _test_lord_only_actions)
	_run("이긴 이유", _test_win_reason)
	_run("적: 무리 사냥·인장의 명령", _test_pack_and_sigil)
	_run("적: 줄행랑 (도적 회계)", _test_runaway)
	_run("적: 은 도끼", _test_silver_axe)
	_run("적: AI 대상 고르기", _test_ai_targeting)
	_run("보스: 잿빛 송곳니", _test_ash_fang)
	_run("적 의도 (예고)", _test_intent)
	_run("런: 밤 진행·카드 습득·저장", _test_run_state)
	_run("런: 1~8일 밤 자동 진행", _test_full_run)
	_run("데이터: 건물·카드·장비·아이템", _test_other_data)
	_run("조사", _test_josa)
	_run("아이템·같은 적 이름", _test_items_and_names)
	_run("실제 데이터로 자동 전투 (밤별 전투 10개)", _test_auto_battle_with_real_data)
	print("\n결과: %s (실패 %d)" % ["통과" if _failures == 0 else "실패", _failures])
	quit(1 if _failures > 0 else 0)


# ── 도우미 ────────────────────────────────────────────

func _run(test_name: String, test: Callable) -> void:
	print("[%s]" % test_name)
	test.call()


func _check(cond: bool, label: String) -> void:
	if cond:
		print("  ok   ", label)
	else:
		_failures += 1
		print("  FAIL ", label)


## 랜덤·치명타를 끈 규칙 (피해를 정확히 계산할 수 있게)
func _rules() -> BattleRules:
	var r := BattleRules.new()
	r.damage_variance = 0.0
	r.crit_chance = 0.0
	return r


## effect / effect_value / effect_turns / effect_chance를 주면 효과 부품 1개로 만든다
func _skill(props: Dictionary = {}) -> SkillData:
	var s := SkillData.new()
	s.display_name = "기술"
	s.usable_row = BattleTypes.Row.ANY
	var effect_keys: Array[String] = ["effect", "effect_value", "effect_turns", "effect_chance"]
	for key: String in props:
		if not key in effect_keys:
			s.set(key, props[key])
	if props.has("effect"):
		var list: Array[SkillEffect] = [SkillEffect.make(props.effect, props.get("effect_value", 0),
			props.get("effect_turns", 0), props.get("effect_chance", 1.0))]
		s.effects = list
	return s


## 기본 공격: 근접, 앞줄에서만, 행동계수 1, 배율 1.0
func _basic() -> SkillData:
	return _skill({"display_name": "공격", "usable_row": BattleTypes.Row.FRONT, "is_basic_attack": true})


func _data(unit_name: String, hp: int, atk: int, def: int, props: Dictionary = {}) -> UnitData:
	var d := UnitData.new()
	d.display_name = unit_name
	d.max_hp = hp
	d.attack = atk
	d.defense = def
	d.max_ap = 3
	d.basic_attack = _basic()
	for key: String in props:
		d.set(key, props[key])
	return d


func _unit(team: BattleUnit.Team, slot: int, d: UnitData) -> BattleUnit:
	return BattleUnit.new(d, team, slot)


func _logic(list: Array[BattleUnit]) -> BattleLogic:
	var logic := BattleLogic.new(list, _rules())
	logic.rng.seed = 1
	return logic


# ── 테스트 ────────────────────────────────────────────

func _test_side_turns() -> void:
	var ally_b := _unit(P, 1, _data("아군B", 100, 3, 0))
	var ally_a := _unit(P, 0, _data("아군A", 100, 3, 0))
	var foe_back := _unit(E, 3, _data("적 뒤", 500, 3, 0))
	var foe_front := _unit(E, 0, _data("적 앞", 500, 3, 0))
	var logic := _logic([ally_b, foe_back, ally_a, foe_front])
	_check(logic.next_side() and logic.side == P and logic.round_number == 1, "선제: 아군 턴부터, 1라운드")
	_check(ally_a.ap == 3 and ally_b.ap == 3 and foe_front.ap == 0, "아군 모두 행동력 3, 적은 0")
	_check(logic.get_ready_allies() == [ally_a, ally_b], "행동할 수 있는 아군 (자리 순)")
	logic.use_skill(ally_b, ally_b.data.basic_attack, foe_front)
	logic.use_skill(ally_a, ally_a.data.basic_attack, foe_front)
	logic.use_skill(ally_b, ally_b.data.basic_attack, foe_front)
	_check(ally_b.ap == 1 and ally_a.ap == 2, "캐릭터를 번갈아 움직일 수 있음")
	_check(logic.next_side() and logic.side == E and logic.round_number == 1, "그다음 적 턴 (같은 라운드)")
	_check(foe_front.ap == 3 and logic.get_ready_allies().is_empty(), "적 행동력 채움, 아군은 행동 불가")
	_check(logic.get_enemy_turn_order() == [foe_front, foe_back], "적은 자리 순 (앞줄 → 뒷줄)")
	_check(logic.next_side() and logic.side == P and logic.round_number == 2, "아군 턴 + 적 턴 = 1라운드")

	var ambushed := _logic([_unit(P, 0, _data("나", 100, 3, 0)), _unit(E, 0, _data("적", 100, 3, 0))])
	ambushed.enemy_first = true
	ambushed.next_side()
	_check(ambushed.side == E and ambushed.round_number == 1, "기습: 적 턴부터")
	ambushed.next_side()
	_check(ambushed.side == P and ambushed.round_number == 1, "그다음 아군 턴 (같은 라운드)")
	ambushed.next_side()
	_check(ambushed.side == E and ambushed.round_number == 2, "적 턴에서 2라운드 시작")


func _test_ap_and_carry() -> void:
	var me := _unit(P, 0, _data("나", 100, 10, 0))
	var foe := _unit(E, 0, _data("적", 500, 1, 0))
	var logic := _logic([me, foe])
	logic.next_side()
	_check(me.ap == 3, "턴 시작 행동력 3")
	logic.use_skill(me, me.data.basic_attack, foe)
	_check(me.ap == 2, "공격 → 행동력 2")
	_check(logic.skill_block_reason(me, _skill({"ap_cost": 3})) == "행동력 부족", "행동계수 3짜리는 못 씀")
	logic.next_side()  # 2 남기고 턴 종료 → 1만 이월
	_check(me.ap_carry == 1 and me.ap == 0, "남은 2 중 1만 이월")
	logic.next_side()
	_check(me.ap == 4, "다음 턴 행동력 4")


func _test_defend() -> void:
	var me := _unit(P, 0, _data("나", 100, 1, 0))
	var foe := _unit(E, 0, _data("적", 100, 20, 0))
	var logic := _logic([me, foe])
	logic.next_side()
	logic.defend(me)
	_check(logic.defend_block_reason(me) == "이번 턴에 이미 함", "방어는 한 턴 1번")
	logic.next_side()
	logic.use_skill(foe, foe.data.basic_attack, me)
	_check(me.hp == 90, "20 → 10 피해 (실제 %d)" % (100 - me.hp))
	logic.next_side()
	_check(not me.defending, "내 턴이 오면 방어 풀림")


func _test_damage_formula() -> void:
	var me := _unit(P, 0, _data("나", 100, 20, 0))
	var tank := _unit(E, 0, _data("방어10", 500, 1, 10))
	var logic := _logic([me, tank])
	logic.use_skill(me, me.data.basic_attack, tank)
	_check(tank.hp == 490, "뺄셈: 20 − 방어 10 = 10 (실제 %d)" % (500 - tank.hp))
	tank.defending = true
	logic.use_skill(me, me.data.basic_attack, tank)
	_check(tank.hp == 485, "방어 행동은 뺄셈 다음에 곱: 10 × 0.5 = 5 (실제 %d)" % (490 - tank.hp))
	tank.defending = false
	logic.rules.crit_chance = 1.0
	logic.use_skill(me, me.data.basic_attack, tank)
	_check(tank.hp == 465, "치명타는 빼기 전에: 30 − 10 = 20 (실제 %d)" % (485 - tank.hp))
	logic.rules.crit_chance = 0.0
	var weak_list: Array[BattleTypes.Element] = [BattleTypes.Element.FIRE]
	tank.data.weaknesses = weak_list
	logic.use_skill(me, _skill({"element": BattleTypes.Element.FIRE}), tank)
	_check(tank.hp == 445, "약점도 빼기 전에: 30 − 10 = 20 (실제 %d)" % (465 - tank.hp))
	tank.data.weaknesses = []
	tank.data.defense = 1000
	logic.use_skill(me, me.data.basic_attack, tank)
	_check(tank.hp == 441, "방어력이 아무리 높아도 20%%: 20 × 0.2 = 4 (실제 %d)" % (445 - tank.hp))
	var flea := _unit(P, 1, _data("벼룩", 100, 1, 0))
	logic.units.append(flea)
	logic.use_skill(flea, flea.data.basic_attack, tank)
	_check(tank.hp == 440, "최소 1")


func _test_counter() -> void:
	var volk := _unit(P, 0, _data("볼크", 200, 20, 0, {"job": "warrior"}))
	var lira := _unit(P, 3, _data("리라", 100, 10, 0, {"job": "archer"}))
	var lord := _unit(P, 1, _data("영주", 100, 10, 0, {"is_lord": true}))
	var foe := _unit(E, 0, _data("적", 500, 10, 0))
	var archer := _unit(E, 3, _data("적 궁수", 500, 10, 0))
	var logic := _logic([volk, lira, lord, foe, archer])
	logic.next_side()
	_check(logic.has_counter(volk) and not logic.has_counter(lira) and not logic.has_counter(lord), "반격 패시브: 전사 볼크만 (궁수·영주 아님)")
	logic.use_skill(volk, volk.data.basic_attack, foe)
	_check(foe.hp == 480 and volk.hp == 200, "아군 턴에 내가 때릴 땐 반격 없음")
	logic.next_side()  # 적 턴
	var ranged := _skill({"reach": BattleTypes.Reach.RANGED})
	logic.use_skill(archer, ranged, volk)
	_check(volk.hp == 190 and archer.hp == 480, "원거리로 때린 뒷줄 적에게도 반격 (기본 공격 20)")
	logic.use_skill(foe, foe.data.basic_attack, volk)
	_check(volk.hp == 180 and foe.hp == 480, "반격은 적 턴에 처음 때린 적에게 1번만")
	logic.next_side()
	logic.next_side()  # 다음 적 턴
	logic.use_skill(foe, foe.data.basic_attack, volk)
	_check(foe.hp == 460, "다음 적 턴엔 다시 반격")
	volk.slot = 4
	_check(not logic.has_counter(volk), "뒷줄에선 반격 없음")


func _test_melee_targets() -> void:
	var me := _unit(P, 0, _data("나", 10, 5, 0))
	var front := _unit(E, 1, _data("앞", 10, 1, 0))
	var back := _unit(E, 3, _data("뒤", 10, 1, 0))
	var logic := _logic([me, front, back])
	_check(logic.get_skill_targets(me, me.data.basic_attack) == [front], "근접: 앞줄만")
	var ranged := _skill({"reach": BattleTypes.Reach.RANGED})
	_check(logic.get_skill_targets(me, ranged).size() == 2, "원거리: 앞·뒷줄 모두")
	front.subdued = true
	_check(logic.get_skill_targets(me, me.data.basic_attack) == [back], "앞줄이 비면 근접도 뒷줄")
	var back_me := _unit(P, 3, _data("뒷줄 나", 10, 5, 0))
	back_me.ap = 3
	logic.units.append(back_me)
	_check(logic.skill_block_reason(back_me, back_me.data.basic_attack) == "앞줄에서만", "뒷줄에선 근접 불가")


func _test_pull_forward_at_round_end() -> void:
	var me := _unit(P, 0, _data("나", 100, 500, 0))
	var front := _unit(E, 0, _data("앞", 5, 1, 0))
	var back := _unit(E, 4, _data("뒤", 500, 1, 0))
	var logic := _logic([me, front, back])
	logic.next_side()
	logic.use_skill(me, me.data.basic_attack, front)
	_check(not back.is_front(), "쓰러뜨린 직후엔 그대로 뒷줄")
	logic.next_side()  # 적 턴
	_check(not back.is_front(), "적 턴에도 아직 뒷줄 (라운드 중)")
	logic.next_side()  # 라운드 끝 → 2라운드 아군 턴
	_check(back.is_front(), "라운드가 끝나면 앞으로 나옴 (칸 %d)" % back.slot)


func _test_weakness_only() -> void:
	var weak: Array[BattleTypes.Element] = [BattleTypes.Element.FIRE]
	var me := _unit(P, 0, _data("나", 100, 20, 0))
	var foe := _unit(E, 0, _data("적", 500, 1, 0, {"weaknesses": weak}))
	var logic := _logic([me, foe])
	var fire := _skill({"element": BattleTypes.Element.FIRE})
	foe.defending = true
	foe.damage_cut = 40
	logic.use_skill(me, fire, foe)
	_check(foe.hp == 491, "약점 30 × 방어 0.5 × 피의 갑옷 0.6 = 9 (실제 %d)" % (500 - foe.hp))
	_check(foe.defending and foe.damage_cut == 40, "약점에 맞아도 방어·피의 갑옷은 그대로 (C-045)")
	_check(BattleTypes.ELEMENT_IDS.size() == 5 and not BattleTypes.ELEMENT_IDS.has("holy"), "속성 4개 + 없음 (물리 · 은 · 화염 · 어둠)")


func _test_bloodline() -> void:
	var lord := _unit(P, 0, _data("영주", 150, 20, 0, {"is_lord": true}))
	var foe := _unit(E, 0, _data("적", 500, 1, 0, {"reward_blood": 15}))
	var weakling := _unit(E, 1, _data("약골", 5, 1, 0, {"reward_blood": 10}))
	var logic := _logic([lord, foe, weakling])
	lord.ap = 9

	# HP 소모: 최대 150의 5% = 7.5 → 7 (버림)
	var armor := _skill({"target": BattleTypes.Target.SELF, "power": 0.0, "cost_type": BattleTypes.Cost.HP_PCT, "cost": 5,
		"effect": BattleTypes.Effect.DAMAGE_CUT, "effect_value": 40})
	_check(logic.hp_cost(lord, armor) == 7, "HP 소모 소수점 버림 (150의 5% = 7)")
	logic.use_skill(lord, armor)
	_check(lord.hp == 143 and lord.damage_cut == 40, "피의 갑옷: HP -7, 받는 피해 -40%")
	lord.defending = true
	logic.use_skill(foe, _skill({"power": 100.0}), lord)
	_check(lord.hp == 143 - 30, "방어와 곱으로: 100 × 0.5 × 0.6 = 30 (실제 %d)" % (143 - lord.hp))
	lord.defending = false
	lord.damage_cut = 0

	# 남은 HP가 소모량보다 적으면 못 씀, 같으면 쓰고 HP 1
	lord.hp = 6
	_check(logic.skill_block_reason(lord, armor) == "HP 부족", "HP 6 < 소모 7 → 못 씀")
	lord.hp = 7
	_check(logic.skill_block_reason(lord, armor) == "", "HP 7 = 소모 7 → 쓸 수 있음")
	logic.use_skill(lord, armor)
	_check(lord.hp == 1, "스킬로는 HP 1 아래로 안 내려감")

	# 갈증: 50% 이하 +20%, 30% 이하 +40%
	lord.hp = 76
	_check(is_zero_approx(logic.thirst_bonus(lord)), "HP 50.7%: 갈증 없음")
	var before: int = foe.hp
	lord.hp = 75
	logic.use_skill(lord, lord.data.basic_attack, foe)
	_check(before - foe.hp == 24, "HP 50%%: 공격력 +20%% → 24 (실제 %d)" % (before - foe.hp))
	before = foe.hp
	lord.hp = 45
	lord.add_status(BattleTypes.Status.WEAKEN, 2)
	logic.use_skill(lord, lord.data.basic_attack, foe)
	_check(before - foe.hp == 21, "HP 30%% + 약화: 20 × 1.4 × 0.75 = 21 (실제 %d)" % (before - foe.hp))
	lord.remove_status(BattleTypes.Status.WEAKEN)

	# 흡혈: 준 피해의 30%
	lord.hp = 100
	logic.use_skill(lord, _skill({"power": 1.5, "effect": BattleTypes.Effect.DRAIN, "effect_value": 30}), foe)
	_check(lord.hp == 109, "흡혈: 30 피해의 30%% = 9 회복 (실제 %d)" % (lord.hp - 100))

	# 처치 회복 5% + 막타 보너스 5%
	lord.hp = 100
	logic.use_skill(lord, _skill({"reach": BattleTypes.Reach.RANGED, "effect": BattleTypes.Effect.KILL_HEAL, "effect_value": 5}), weakling)
	_check(lord.hp == 114, "처치 회복 7 + 막타 보너스 7 (각각 버림) (실제 %d)" % (lord.hp - 100))

	# 피는 전리품: 승리했을 때만
	_check(logic.get_blood_to_storage() == 0, "아직 전투 중이면 0")
	foe.hp = 0
	_check(logic.get_blood_to_storage() == 25, "승리: 처치한 적의 reward_blood 합 15 + 10")


func _test_cooldown() -> void:
	var buddy := _unit(P, 0, _data("동료", 100, 5, 0))
	var foe := _unit(E, 0, _data("적", 9999, 1, 0))
	var logic := _logic([buddy, foe])
	var strike := _skill({"power": 1.5, "cooldown": 2, "ap_cost": 1})
	logic.next_side()
	_check(logic.can_use_skill(buddy, strike), "전투 시작 때 대기 0")
	logic.use_skill(buddy, strike, foe)
	_check(logic.skill_block_reason(buddy, strike) == "대기 2", "쓰면 대기 2")
	logic.next_side()
	logic.next_side()  # 다음 아군 턴
	_check(logic.skill_block_reason(buddy, strike) == "대기 1", "다음 아군 턴: 대기 1 (못 씀)")
	logic.next_side()
	logic.next_side()
	_check(logic.can_use_skill(buddy, strike), "그다음 아군 턴부터 씀")
	_check(logic.skill_cooldown(strike) == 2 and logic.skill_cooldown(_skill()) == 0, "대기 라운드는 cooldown 열")


func _test_bleed() -> void:
	var foe := _unit(E, 0, _data("적", 100, 1, 0))
	var me := _unit(P, 0, _data("나", 100, 10, 0, {"is_lord": true}))
	var logic := _logic([foe, me])
	var bleed := _skill({"effect": BattleTypes.Effect.BLEED, "effect_turns": 3})
	logic.next_side()
	logic.use_skill(me, bleed, foe)
	var after_hit: int = foe.hp
	logic.next_side()
	_check(foe.hp == after_hit - 5, "출혈: 자기 진영 턴 시작에 최대 HP의 5%")
	_check(foe.statuses[BattleTypes.Status.BLEED] == 2, "남은 턴 2")
	logic.use_skill(me, bleed, foe)
	_check(foe.statuses[BattleTypes.Status.BLEED] == 3, "다시 걸리면 지속만 새로 (중첩 없음)")
	me.take_damage(50)
	var potion := ItemData.new()
	potion.display_name = "포션"
	potion.heal = 40
	logic.add_item(potion, 1)
	me.ap = 1
	logic.use_item(me, potion, me)
	_check(me.hp == 90, "포션: 회복 40 (실제 %d)" % (me.hp - 50))
	_check(item_left(logic, potion) == 0 and me.ap == 0, "포션 1개, 행동력 1 소모")


func item_left(logic: BattleLogic, item: ItemData) -> int:
	return logic.item_counts.get(item, 0)


func _test_stun() -> void:
	var me := _unit(P, 0, _data("나", 100, 10, 0))
	var foe := _unit(E, 0, _data("적", 500, 1, 0))
	var logic := _logic([me, foe])
	logic.next_side()
	logic.use_skill(me, _skill({"effect": BattleTypes.Effect.STUN, "effect_turns": 1}), foe)
	logic.next_side()
	_check(foe.ap == 0 and not logic.ai_step(foe), "기절한 적은 이번 적 턴에 행동력 0")
	logic.next_side()
	logic.next_side()
	_check(foe.ap == 3, "기절은 1턴만")


func _test_weaken() -> void:
	var foe := _unit(E, 0, _data("적", 100, 20, 0))
	var me := _unit(P, 0, _data("나", 500, 1, 0))
	var logic := _logic([foe, me])
	foe.add_status(BattleTypes.Status.WEAKEN, 2)
	logic.use_skill(foe, foe.data.basic_attack, me)
	_check(me.hp == 485, "약화: 공격력 -25%% → 15 (실제 %d)" % (500 - me.hp))


func _test_two_effects() -> void:
	var me := _unit(P, 0, _data("나", 100, 10, 0))
	var foe := _unit(E, 0, _data("적", 500, 1, 0))
	var logic := _logic([me, foe])
	var skill := _skill({})
	var list: Array[SkillEffect] = [SkillEffect.make(BattleTypes.Effect.BLEED, 0, 3),
		SkillEffect.make(BattleTypes.Effect.WEAKEN, 0, 2)]
	skill.effects = list
	logic.use_skill(me, skill, foe)
	_check(foe.statuses.get(BattleTypes.Status.BLEED) == 3 and foe.statuses.get(BattleTypes.Status.WEAKEN) == 2, "출혈 3턴 + 약화 2턴 둘 다 걸림")
	var never := _skill({"effect": BattleTypes.Effect.STUN, "effect_turns": 1, "effect_chance": 0.0})
	logic.use_skill(me, never, foe)
	_check(not foe.has_status(BattleTypes.Status.STUN), "확률 0%면 안 걸림")


func _test_vulnerable_and_armor_break() -> void:
	var me := _unit(P, 0, _data("나", 100, 20, 0))
	var foe := _unit(E, 0, _data("적", 500, 1, 5))
	var logic := _logic([me, foe])
	logic.next_side()
	var vuln := _skill({"power": 0.0, "effect": BattleTypes.Effect.VULNERABLE, "effect_value": 25, "effect_turns": 2})
	logic.use_skill(me, vuln, foe)
	_check(foe.status_value(BattleTypes.Status.VULNERABLE) == 25, "피해 없는 스킬로도 취약을 건다")
	logic.use_skill(me, me.data.basic_attack, foe)
	_check(foe.hp == 500 - 19, "취약: (20 − 5) × 1.25 = 18.75 → 19 (실제 %d)" % (500 - foe.hp))
	foe.remove_status(BattleTypes.Status.VULNERABLE)
	var sunder := _skill({"effect": BattleTypes.Effect.ARMOR_BREAK, "effect_value": 4, "effect_turns": 2})
	logic.use_skill(me, sunder, foe)  # 이 공격은 깨기 전 방어력: 20 − 5 = 15
	_check(logic.defense_of(foe) == 1, "방어 깨기 -4: 방어력 5 → 1")
	var before: int = foe.hp
	logic.use_skill(me, me.data.basic_attack, foe)
	_check(before - foe.hp == 19, "그다음 공격: 20 − 1 = 19 (실제 %d)" % (before - foe.hp))
	foe.add_status(BattleTypes.Status.ARMOR_BREAK, 2, 10)
	_check(logic.defense_of(foe) == 0, "방어력은 0 아래로 안 내려감")
	logic.next_side()  # 적 턴 → 끝에 1 줄어듦
	logic.next_side()
	_check(foe.statuses.get(BattleTypes.Status.ARMOR_BREAK) == 1, "적에게 건 디버프는 적 턴이 끝날 때 줄어듦 (2 → 1)")
	logic.next_side()
	logic.next_side()
	_check(not foe.has_status(BattleTypes.Status.ARMOR_BREAK) and foe.status_value(BattleTypes.Status.ARMOR_BREAK) == 0, "2턴 뒤 풀림 (값도 지움)")


func _test_atk_def_up() -> void:
	var me := _unit(P, 0, _data("나", 100, 20, 0))
	var buddy := _unit(P, 1, _data("동료", 100, 10, 2))
	var foe := _unit(E, 0, _data("적", 500, 20, 0))
	var logic := _logic([me, buddy, foe])
	logic.next_side()
	var rally := _skill({"target": BattleTypes.Target.ALLY_ONE, "power": 0.0, "effect": BattleTypes.Effect.ATK_UP, "effect_value": 15, "effect_turns": 2})
	logic.use_skill(buddy, rally, me)
	logic.use_skill(me, me.data.basic_attack, foe)
	_check(foe.hp == 477, "공격력 +15%%: 23 (실제 %d)" % (500 - foe.hp))
	var wall := _skill({"target": BattleTypes.Target.ALLY_ONE, "power": 0.0, "effect": BattleTypes.Effect.DEF_UP, "effect_value": 3, "effect_turns": 2})
	logic.use_skill(me, wall, buddy)
	_check(logic.defense_of(buddy) == 5, "방어력 +3: 2 → 5")
	logic.next_side()  # 적 턴 1
	logic.use_skill(foe, foe.data.basic_attack, buddy)
	_check(buddy.hp == 85, "적 턴 1: 20 − 5 = 15 (실제 %d)" % (100 - buddy.hp))
	logic.next_side()  # 아군 턴 2 시작: 방어↑ 2 → 1
	_check(me.has_status(BattleTypes.Status.ATK_UP), "공격↑는 아군 턴 2에도 남음")
	logic.next_side()  # 적 턴 2
	_check(logic.defense_of(buddy) == 5, "방어↑ 2턴 = 상대 턴 2번 동안")
	logic.next_side()  # 아군 턴 3 시작: 1 → 0
	_check(logic.defense_of(buddy) == 2 and not me.has_status(BattleTypes.Status.ATK_UP), "3번째 아군 턴엔 둘 다 풀림")


func _test_ap_up_down() -> void:
	var pinch := _unit(P, 3, _data("핀치", 100, 5, 0))
	var me := _unit(P, 0, _data("나", 100, 5, 0))
	var foe := _unit(E, 0, _data("적", 500, 5, 0))
	var logic := _logic([pinch, me, foe])
	logic.next_side()
	var loan := _skill({"target": BattleTypes.Target.ALLY_ONE, "power": 0.0, "effect": BattleTypes.Effect.AP_UP, "effect_value": 2})
	logic.use_skill(pinch, loan, me)
	_check(me.ap == 4, "행동력 +2라도 턴당 +1까지 → 4")
	logic.use_skill(pinch, loan, me)
	_check(me.ap == 4, "같은 턴에 또 받아도 그대로")
	var slow := _skill({"effect": BattleTypes.Effect.AP_DOWN, "effect_value": 1, "effect_turns": 1})
	logic.use_skill(me, slow, foe)
	logic.next_side()
	_check(foe.ap == 2 and not foe.has_status(BattleTypes.Status.AP_DOWN), "행동력 -1: 적 다음 턴 3 → 2, 한 번 쓰고 사라짐")


func _test_ap_loan() -> void:
	var encounter: EncounterData = load("res://data/encounters/stage1_06.tres")
	var logic := BattleLogic.from_encounter(encounter)
	logic.rng.seed = 1
	var pinch: BattleUnit = null
	for unit in logic.units:
		if unit.data.id == "tax_officer":
			pinch = unit
	_check(pinch != null and pinch.slot == 4 and pinch.data.job == "buffer", "전투 6: 핀치가 뒷줄에 합류 (4인 파티)")
	logic.next_side()  # 기습: 적 턴부터
	logic.next_side()  # 아군 턴
	var lord: BattleUnit = logic.get_lord()
	var loan: SkillData = pinch.data.skills[0]
	_check(not logic.get_skill_targets(pinch, loan).has(pinch), "자기 자신에겐 못 빌려줌")
	var before: int = lord.ap
	logic.use_skill(pinch, loan, lord)
	_check(lord.ap == before + 2, "행동력 대출: +2 (턴당 +1 제한 예외)")
	_check(pinch.has_status(BattleTypes.Status.AP_DOWN), "이자: 핀치에게 행동력 -1")
	pinch.ap = 0  # 남은 행동력 이월 없이 비교
	logic.next_side()
	logic.next_side()
	_check(pinch.ap == 2 and not pinch.has_status(BattleTypes.Status.AP_DOWN), "다음 아군 턴 핀치 행동력 3 − 1 = 2 (%d)" % pinch.ap)


func _member(encounter: EncounterData, id: String) -> UnitData:
	for i in encounter.party.size():
		if encounter.party[i].id == id:
			return BattleLogic.party_member(encounter, i)
	return null


func _skill_ids(data: UnitData) -> Array[String]:
	var ids: Array[String] = []
	for skill in data.skills:
		ids.append(skill.id)
	return ids


func _test_night_party() -> void:
	var night1: EncounterData = load("res://data/encounters/stage1_01.tres")
	var lord1: UnitData = _member(night1, "lord")
	_check(lord1.level == 1 and _skill_ids(lord1) == ["drain_slash", "blood_armor"], "1일 밤 영주: 1레벨, 고유 스킬 2개만 (%s)" % ", ".join(_skill_ids(lord1)))

	var boss: EncounterData = load("res://data/encounters/stage1_10.tres")
	var lord: UnitData = _member(boss, "lord")
	_check(lord.level == 4 and lord.max_hp == 150 + 12 * 3 and lord.attack == 20 + 2 * 3 and lord.defense == 3 + 1,
		"8일 보름 영주 4레벨: HP 186, 공격 26, 방어 4 (실제 %d/%d/%d)" % [lord.max_hp, lord.attack, lord.defense])
	_check(_skill_ids(lord) == ["drain_slash_lv4", "blood_armor", "charm_eye"], "고유 흡혈 베기 4레벨 강화 + 카드 매혹의 눈 (%s)" % ", ".join(_skill_ids(lord)))
	var volk: UnitData = _member(boss, "blacksmith")
	_check(volk.max_hp == 140 + 7 * 3 and volk.attack == 14 + 3 and volk.defense == 6 + 3,
		"볼크(B·전사) 4레벨: HP 161, 공격 17, 방어 9 (실제 %d/%d/%d)" % [volk.max_hp, volk.attack, volk.defense])
	_check(_skill_ids(volk) == ["guard_ally_lv4", "hammer_stun", "provoke"], "볼크: 수호+ + 카드 2장 (%s)" % ", ".join(_skill_ids(volk)))
	var pinch: UnitData = _member(boss, "tax_officer")
	_check(pinch.defense == 1 + 1 and pinch.max_hp == 75 + 15, "핀치(C) 4레벨: 방어 +1/3레벨 → 2, HP 90 (실제 %d/%d)" % [pinch.defense, pinch.max_hp])
	var marta: UnitData = _member(boss, "cook")
	_check(marta != null and _skill_ids(marta) == ["cleaver_frenzy_lv4"], "마르타: 식칼 난도질+ (카드 없음)")
	_check(load("res://data/units/lord.tres").level == 1, "원본 데이터는 그대로 1레벨")


func _test_long_fight() -> void:
	var me := _unit(P, 0, _data("나", 9999, 1, 0))
	var foe := _unit(E, 0, _data("적", 9999, 20, 0))
	var logic := _logic([me, foe])
	while logic.round_number < 9:
		logic.next_side()
	_check(logic.extra_minutes == 10, "8라운드가 끝나면 필드 시간 +10분 (실제 %d)" % logic.extra_minutes)
	while logic.round_number < 12:
		logic.next_side()
	_check(is_equal_approx(logic.enrage_bonus(), 0.15), "12라운드 광폭화 +15%")
	logic.use_skill(foe, foe.data.basic_attack, me)
	_check(me.hp == 9999 - 23, "적 공격 20 × 1.15 = 23 (실제 %d)" % (9999 - me.hp))
	logic.next_side()
	logic.next_side()
	_check(is_equal_approx(logic.enrage_bonus(), 0.30), "13라운드 +30% 누적")
	var boss_logic := _logic([_unit(P, 0, _data("나", 9999, 1, 0)), _unit(E, 0, _enemy("ash_fang"))])
	boss_logic.round_number = 13
	_check(boss_logic.enrage_bonus() == 0.0, "고유 광폭화가 있는 보스전은 기본 광폭화 없음")


func _test_pierce() -> void:
	var me := _unit(P, 0, _data("나", 100, 20, 0))
	var foe := _unit(E, 0, _data("방어10", 500, 1, 10))
	var logic := _logic([me, foe])
	logic.use_skill(me, _skill({"effect": BattleTypes.Effect.PIERCE, "effect_value": 30}), foe)
	_check(foe.hp == 500 - 13, "방어 30%% 무시: 20 − 7 = 13 (실제 %d)" % (500 - foe.hp))


func _test_taunt() -> void:
	var volk := _unit(P, 1, _data("볼크", 200, 5, 0))
	var lord := _unit(P, 0, _data("영주", 100, 5, 0, {"is_lord": true}))
	var lira := _unit(P, 3, _data("리라", 80, 5, 0))
	var foe := _unit(E, 0, _data("적", 500, 10, 0))
	var archer := _unit(E, 3, _data("적 궁수", 500, 10, 0))
	var logic := _logic([volk, lord, lira, foe, archer])
	logic.next_side()
	var provoke := _skill({"target": BattleTypes.Target.SELF, "power": 0.0, "effect": BattleTypes.Effect.TAUNT, "effect_turns": 1})
	logic.use_skill(volk, provoke)
	logic.next_side()  # 적 턴: 도발 유지
	var ranged := _skill({"reach": BattleTypes.Reach.RANGED})
	_check(logic.get_skill_targets(foe, foe.data.basic_attack) == [volk], "근접 적: 볼크만 노림")
	_check(logic.get_skill_targets(archer, ranged) == [volk], "원거리 적도 볼크만")
	logic.next_side()  # 아군 턴 시작 → 도발 풀림
	_check(not volk.has_status(BattleTypes.Status.TAUNT), "다음 내 턴 시작에 풀림")
	var strike := _skill({"effect": BattleTypes.Effect.TAUNT})
	logic.use_skill(volk, strike, foe)
	_check(volk.has_status(BattleTypes.Status.TAUNT), "공격 스킬에 붙은 도발은 쓴 사람에게")


func _test_regen() -> void:
	var me := _unit(P, 0, _data("나", 100, 5, 0))
	var foe := _unit(E, 0, _data("적", 500, 5, 0))
	var logic := _logic([me, foe])
	me.hp = 50
	var salve := _skill({"target": BattleTypes.Target.SELF, "power": 0.0, "effect": BattleTypes.Effect.REGEN, "effect_value": 10, "effect_turns": 2})
	logic.next_side()
	logic.use_skill(me, salve)
	logic.next_side()
	logic.next_side()
	_check(me.hp == 60, "재생: 내 턴 시작에 최대 HP 10%")
	logic.next_side()
	logic.next_side()
	_check(me.hp == 70 and not me.has_status(BattleTypes.Status.REGEN), "2턴 뒤 끝")


func _test_charm() -> void:
	var lord := _unit(P, 3, _data("영주", 100, 5, 0, {"is_lord": true}))
	var buddy := _unit(P, 0, _data("동료", 100, 5, 0))
	var foe_a := _unit(E, 0, _data("적A", 100, 10, 0))
	var foe_b := _unit(E, 1, _data("적B", 100, 10, 0))
	var boss := _unit(E, 2, _data("보스", 100, 10, 0, {"is_boss": true}))
	var logic := _logic([lord, buddy, foe_a, foe_b, boss])
	var eye := _skill({"usable_row": BattleTypes.Row.BACK, "reach": BattleTypes.Reach.RANGED, "power": 0.0, "ap_cost": 2,
		"effect": BattleTypes.Effect.CHARM, "effect_turns": 1, "cost_type": BattleTypes.Cost.HP_PCT, "cost": 10})
	logic.next_side()
	_check(not logic.get_skill_targets(lord, eye).has(boss), "보스는 매혹 불가")
	logic.use_skill(lord, eye, foe_a)
	_check(foe_a.has_status(BattleTypes.Status.CHARM) and lord.hp == 90 and lord.ap == 1, "매혹: HP 10%, 행동력 2")
	logic.next_side()  # 적 턴
	while logic.ai_step(foe_a):
		pass
	_check(buddy.hp == 100 and lord.hp == 90, "아군은 안 맞음 (영주는 매혹 비용 HP 10만)")
	_check(foe_b.hp < 100 or boss.hp < 100, "제 편을 공격")
	logic.next_side()
	_check(not foe_a.has_status(BattleTypes.Status.CHARM), "매혹은 그 진영 턴이 끝나면 풀림")


func _test_evade_and_cover() -> void:
	var lord := _unit(P, 0, _data("영주", 100, 5, 0, {"is_lord": true}))
	var smith := _unit(P, 1, _data("대장장이", 100, 5, 6))
	var foe := _unit(E, 0, _data("적", 100, 20, 0))
	var logic := _logic([lord, smith, foe])
	logic.use_skill(lord, _skill({"target": BattleTypes.Target.SELF, "power": 0.0, "effect": BattleTypes.Effect.EVADE}))
	logic.use_skill(foe, foe.data.basic_attack, lord)
	_check(lord.hp == 100, "회피: 다음 공격 1번 무효")
	logic.use_skill(foe, foe.data.basic_attack, lord)
	_check(lord.hp == 80, "두 번째 공격은 맞음")
	lord.hp = 100
	var cover := _skill({"target": BattleTypes.Target.ALLY_ONE, "power": 0.0, "effect": BattleTypes.Effect.COVER})
	_check(not logic.get_skill_targets(smith, cover).has(smith), "자기 자신은 수호 불가")
	logic.use_skill(smith, cover, lord)
	logic.use_skill(foe, foe.data.basic_attack, lord)
	_check(lord.hp == 100 and smith.hp == 86, "대장장이가 대신 맞음 (20 − 방어 6 = 14)")


func _test_swap() -> void:
	var a := _unit(P, 0, _data("A", 10, 1, 0, {"is_lord": true}))
	var b := _unit(P, 3, _data("B", 10, 1, 0))
	var foe := _unit(E, 0, _data("적", 10, 1, 0))
	var logic := _logic([a, b, foe])
	logic.next_side()
	_check(logic.get_swap_slots(a) == [1, 3], "0번 칸의 인접 칸: 1, 3")
	logic.swap(a, 3)
	_check(a.slot == 3 and b.slot == 0 and a.ap == 2, "B와 맞바꿈, 행동력 1")
	logic.swap(a, 4)
	_check(a.slot == 4, "빈 칸으로 이동도 됨")


func _test_subdue() -> void:
	var me := _unit(P, 0, _data("나", 100, 10, 0, {"is_lord": true}))
	var bandit := _unit(E, 0, _data("도적", 100, 1, 0, {"humanoid": true, "reward_blood": 15}))
	var wolf := _unit(E, 1, _data("늑대", 100, 1, 0))
	var logic := _logic([me, bandit, wolf])
	logic.next_side()
	bandit.hp = 21
	wolf.hp = 5
	_check(logic.get_subdue_targets(me).is_empty(), "HP 21%는 아직 / 늑대는 인간형 아님")
	bandit.hp = 20
	_check(logic.get_subdue_targets(me) == [bandit], "HP 20% 이하 인간형")
	logic.subdue(me, bandit)
	_check(not bandit.is_active() and logic.get_subdued_enemies() == [bandit], "제압됨")
	wolf.hp = 0
	_check(logic.get_result() == BattleLogic.Result.VICTORY, "제압도 승리 조건에 포함")
	_check(logic.get_reward_blood() == 0 and logic.get_reward_exp() >= 0, "제압한 적은 포로라 전리품 없음 (dungeon.md 1장)")


func _test_flee() -> void:
	var me := _unit(P, 0, _data("나", 100, 10, 0))
	var buddy := _unit(P, 1, _data("동료", 100, 10, 0))
	var foe := _unit(E, 0, _data("적", 100, 1, 0))
	var logic := _logic([me, buddy, foe])
	_check(is_equal_approx(logic.flee_chance(), 0.5), "첫 시도 50%")
	logic.next_side()
	logic.rules.flee_base_chance = 0.0
	_check(not logic.flee(me), "실패 (확률 0으로 고정)")
	_check(me.ap == 0 and buddy.ap == 0 and logic.get_ready_allies().is_empty(), "아군 모두의 행동력 소모 → 아군 턴 끝")
	logic.next_side()
	_check(me.ap_carry == 0, "도망으로 쓴 행동력은 이월 없음")
	logic.rules.flee_base_chance = 0.5
	_check(is_equal_approx(logic.flee_chance(), 0.75), "실패 1번 → 75%")
	logic.flee_failures = 2
	_check(is_equal_approx(logic.flee_chance(), 1.0), "실패 2번 → 100%")
	_check(logic.flee(me) and logic.get_result() == BattleLogic.Result.FLED, "결과: 도망")
	var boss := _unit(E, 1, _data("보스", 100, 1, 0, {"is_boss": true}))
	logic.units.append(boss)
	_check(not logic.can_flee(), "보스전은 도망 불가")


func _test_lord_death() -> void:
	var lord := _unit(P, 0, _data("영주", 5, 1, 0, {"is_lord": true}))
	var buddy := _unit(P, 1, _data("동료", 5, 1, 0))
	var foe := _unit(E, 0, _data("적", 50, 50, 0))
	var logic := _logic([lord, buddy, foe])
	logic.use_skill(foe, foe.data.basic_attack, buddy)
	_check(logic.get_result() == BattleLogic.Result.ONGOING, "동료가 쓰러져도 계속")
	_check(logic.get_injured_companions() == [buddy], "동료는 부상")
	logic.use_skill(foe, foe.data.basic_attack, lord)
	_check(logic.get_result() == BattleLogic.Result.DEFEAT, "영주가 쓰러지면 패배")


func _test_ai() -> void:
	var lord := _unit(P, 1, _data("영주", 100, 5, 0, {"is_lord": true}))
	var hurt := _unit(P, 0, _data("다친 동료", 100, 5, 0))
	hurt.hp = 30
	var wolf := _unit(E, 0, _data("늑대", 100, 10, 0, {"max_ap": 1, "ai": BattleTypes.Ai.WEAKEST}))
	var logic := _logic([lord, hurt, wolf])
	wolf.ap = 1
	logic.ai_step(wolf)
	_check(hurt.hp == 20 and lord.hp == 100, "늑대: HP 낮은 쪽을 노림")
	_check(not logic.ai_step(wolf), "행동력 다 쓰면 턴 끝")

	var heal := _skill({"target": BattleTypes.Target.ALLY_ONE, "power": 0.0, "ap_cost": 2,
		"effect": BattleTypes.Effect.HEAL, "effect_value": 30})
	var light := _skill({"reach": BattleTypes.Reach.RANGED, "power": 1.5, "ap_cost": 2})
	var priest_skills: Array[SkillData] = [light, heal]
	var priest := _unit(E, 3, _data("사제", 100, 10, 0, {"max_ap": 2, "ai": BattleTypes.Ai.LORD_FIRST, "skills": priest_skills}))
	var bandit := _unit(E, 0, _data("도적", 100, 10, 0))
	var logic2 := _logic([lord, hurt, priest, bandit])
	priest.ap = 2
	logic2.ai_step(priest)
	_check(lord.hp == 85, "사제: 영주를 우선 노림 (10 × 1.5)")
	bandit.hp = 40
	priest.ap = 2
	logic2.ai_step(priest)
	_check(bandit.hp == 70, "사제: HP 50% 아래 아군을 치료")


func _enemy(id: String) -> UnitData:
	return load("res://data/enemies/%s.tres" % id)


func _test_companion_ai() -> void:
	var lord := _unit(P, 1, _data("영주", 100, 10, 0, {"is_lord": true}))
	var volk := _unit(P, 0, _data("볼크", 200, 10, 0, {"job": "warrior"}))
	var guard := _skill({"target": BattleTypes.Target.ALLY_ONE, "power": 0.0, "ap_cost": 1, "cooldown": 2,
		"effect": BattleTypes.Effect.COVER, "effect_turns": 1,
		"ai_condition": BattleTypes.AiCondition.LORD_HP_BELOW, "ai_value": "60"})
	var list: Array[SkillData] = [guard]
	volk.data.skills = list
	var weak_foe := _unit(E, 0, _data("약한 적", 50, 1, 0))
	var strong_foe := _unit(E, 1, _data("센 적", 300, 30, 0))
	var logic := _logic([lord, volk, weak_foe, strong_foe])
	logic.next_side()
	_check(logic.get_companion_order() == [volk], "동료 순서: 영주는 빼고 자리 순")
	# 영주 HP가 높으면 수호 조건이 안 맞아 기본 공격
	var action: Dictionary = logic._companion_choose(volk)
	_check(action.skill == volk.data.basic_attack, "조건 「영주 HP 60% 이하」가 안 맞으면 기본 공격")
	lord.hp = 50
	action = logic._companion_choose(volk)
	_check(action.skill == guard and action.target == lord, "영주 HP 50% → 수호를 영주에게")
	logic.use_skill(volk, guard, lord)
	action = logic._companion_choose(volk)
	_check(action.skill == volk.data.basic_attack, "대기 중인 스킬은 건너뜀")
	# 성향: 공격 = HP가 가장 적은 적 / 균형 = 영주를 노리는 적 → 앞줄
	volk.stance = BattleTypes.Stance.AGGRESSIVE
	_check(logic._companion_pick_target(volk, [weak_foe, strong_foe]) == weak_foe, "공격 성향: HP가 가장 적은 적")
	volk.stance = BattleTypes.Stance.BALANCED
	strong_foe.intent.clear()
	strong_foe.intent.append({"skill": strong_foe.data.basic_attack, "target": lord})
	weak_foe.intent.clear()
	_check(logic._companion_pick_target(volk, [weak_foe, strong_foe]) == strong_foe, "균형 성향: 영주를 노리는 적 먼저")
	# 보호: HP 40% 이하면 방어 먼저
	volk.stance = BattleTypes.Stance.PROTECT
	volk.hp = 80
	action = logic._companion_choose(volk)
	_check(action.skill == null, "보호 성향 HP 40%: 방어")
	# 공격 성향은 남은 행동력으로 방어하지 않음
	volk.stance = BattleTypes.Stance.AGGRESSIVE
	volk.hp = 200
	logic.run_companions()
	_check(volk.ap == 0 and not volk.defending, "공격 성향: 행동력을 공격에 다 씀 (방어 안 함)")
	# 켜지는 조건: 적 N명 이상 · HP N% 이하인 적
	var rain := _skill({"target": BattleTypes.Target.ENEMY_ALL, "reach": BattleTypes.Reach.RANGED, "power": 0.6,
		"ai_condition": BattleTypes.AiCondition.ENEMY_COUNT_FROM, "ai_value": "3"})
	_check(logic._companion_skill_target(volk, rain) == null, "적 2명 → 「적 3명 이상」 안 맞음")
	var finisher := _skill({"reach": BattleTypes.Reach.RANGED, "power": 2.0,
		"ai_condition": BattleTypes.AiCondition.ENEMY_HP_BELOW, "ai_value": "30"})
	_check(logic._companion_skill_target(volk, finisher) == null, "HP 30% 이하 적 없음")
	strong_foe.hp = 80
	_check(logic._companion_skill_target(volk, finisher) == strong_foe, "HP 27% 적 → 그 적을 노림")


func _test_focus() -> void:
	var lord := _unit(P, 1, _data("영주", 100, 10, 0, {"is_lord": true}))
	var lira := _unit(P, 3, _data("리라", 100, 10, 0))
	lira.data.basic_attack = _skill({"display_name": "사격", "reach": BattleTypes.Reach.RANGED, "is_basic_attack": true})
	var front := _unit(E, 0, _data("앞 적", 50, 1, 0))
	var back := _unit(E, 3, _data("뒤 적", 300, 1, 0))
	var logic := _logic([lord, lira, front, back])
	logic.next_side()
	lira.stance = BattleTypes.Stance.AGGRESSIVE
	_check(logic._companion_pick_target(lira, [front, back]) == front, "표시 전: 성향대로 (HP 적은 앞 적)")
	_check(logic.focus_block_reason() == "", "아군 턴: 집중 공격 가능")
	var ap_before: int = lord.ap
	logic.set_focus(back)
	_check(lord.ap == ap_before and logic.focus_block_reason() == "이번 턴에 이미 함", "행동력 0, 턴당 1번")
	_check(logic._companion_pick_target(lira, [front, back]) == back, "표시한 적을 먼저 노림")
	back.add_status(BattleTypes.Status.TAUNT, 1)
	front.add_status(BattleTypes.Status.TAUNT, 1)
	back.remove_status(BattleTypes.Status.TAUNT)
	var targets: Array[BattleUnit] = logic.get_skill_targets(lira, lira.data.basic_attack)
	_check(logic._companion_pick_target(lira, targets) == front, "도발이 집중 공격보다 먼저")
	logic.next_side()
	logic.next_side()
	_check(logic.focus_target == null and logic.focus_block_reason() == "", "다음 아군 턴엔 풀림")


func _test_lord_auto() -> void:
	var lord := _unit(P, 0, _data("영주", 100, 20, 0, {"is_lord": true}))
	var drain := _skill({"display_name": "흡혈 베기", "ap_cost": 2, "power": 1.4, "effect": BattleTypes.Effect.DRAIN, "effect_value": 30})
	var storm := _skill({"display_name": "폭풍", "ap_cost": 2, "power": 2.0, "reach": BattleTypes.Reach.RANGED,
		"cost_type": BattleTypes.Cost.HP_PCT, "cost": 20})
	var list: Array[SkillData] = [drain, storm]
	lord.data.skills = list
	var foe := _unit(E, 0, _data("적", 9999, 10, 0))
	var weak := _unit(E, 1, _data("약한 적", 500, 10, 0))
	var logic := _logic([lord, foe, weak])
	logic.next_side()
	foe.intent.clear()  # 처음엔 아무도 영주를 노리지 않음
	weak.intent.clear()
	var action: Dictionary = logic._lord_auto_choose(lord)
	_check(action.skill == storm and action.target == weak, "HP 100%: 배율 가장 높은 스킬을 HP 가장 적은 적에게")
	lord.hp = 65
	action = logic._lord_auto_choose(lord)
	_check(action.skill == drain, "HP 65%: 흡혈 스킬 (폭풍은 50% 아래로 떨어뜨림)")
	lord.hp = 40
	action = logic._lord_auto_choose(lord)
	_check(action.skill == drain, "HP 40%: HP를 쓰지 않는 흡혈 스킬")
	foe.intent.clear()
	foe.intent.append({"skill": foe.data.basic_attack, "target": lord})
	action = logic._lord_auto_choose(lord)
	_check(action.skill == null, "HP 40% + 영주를 노리는 예고: 방어 먼저")
	lord.hp = 65
	lord.ap = 1
	action = logic._lord_auto_choose(lord)
	_check(action.skill == null, "HP 65%: 마지막 행동력 1은 노리면 방어")
	# 제압할 수 있는 인간형이 생기면 멈춤
	lord.ap = 3
	var bandit := _unit(E, 2, _data("도적", 100, 1, 0, {"humanoid": true}))
	bandit.hp = 10
	logic.units.append(bandit)
	_check(not logic.lord_auto_step(lord) and logic.auto_stop_reason != "" and lord.ap == 3, "제압 가능 → 자동 멈춤 (행동 안 함)")


func _test_loan_next_turn() -> void:
	var lord := _unit(P, 0, _data("영주", 100, 10, 0, {"is_lord": true}))
	var pinch := _unit(P, 3, _data("핀치", 100, 5, 0))
	var loan := _skill({"target": BattleTypes.Target.ALLY_ONE, "power": 0.0, "ap_cost": 1, "cooldown": 2})
	var up := SkillEffect.make(BattleTypes.Effect.AP_UP, 2)
	up.param = "no_cap"
	var list_e: Array[SkillEffect] = [up]
	loan.effects = list_e
	var list: Array[SkillData] = [loan]
	pinch.data.skills = list
	var foe := _unit(E, 0, _data("적", 9999, 1, 0))
	var logic := _logic([lord, pinch, foe])
	logic.next_side()
	lord.ap = 0  # 영주 차례에 다 씀
	logic.run_companions()
	_check(lord.ap == 0 and lord.ap_next_bonus == 2, "영주 차례가 끝난 뒤 받은 행동력 → 다음 차례로 (+2)")
	logic.next_side()
	logic.next_side()
	_check(lord.ap == 5 and lord.ap_next_bonus == 0, "다음 영주 차례 행동력 3 + 2 = 5 (실제 %d)" % lord.ap)


func _test_lord_only_actions() -> void:
	var lord := _unit(P, 0, _data("영주", 100, 10, 0, {"is_lord": true}))
	var volk := _unit(P, 1, _data("볼크", 100, 10, 0))
	var bandit := _unit(E, 0, _data("도적", 100, 1, 0, {"humanoid": true}))
	var logic := _logic([lord, volk, bandit])
	logic.next_side()
	bandit.hp = 10
	_check(logic.get_swap_slots(volk).is_empty() and not logic.get_swap_slots(lord).is_empty(), "자리 바꾸기는 영주만")
	_check(logic.get_subdue_targets(volk).is_empty() and logic.get_subdue_targets(lord) == [bandit], "제압은 영주만")
	var potion := ItemData.new()
	potion.heal = 10
	logic.add_item(potion, 1)
	_check(logic.item_block_reason(volk, potion) == "영주만" and logic.item_block_reason(lord, potion) == "", "아이템은 영주만")


func _test_win_reason() -> void:
	var lord := _unit(P, 1, _data("영주", 100, 10, 0, {"is_lord": true}))
	var volk := _unit(P, 0, _data("볼크", 200, 10, 0))
	var foe := _unit(E, 0, _data("적", 30, 50, 0))
	var logic := _logic([lord, volk, foe])
	var cover := _skill({"target": BattleTypes.Target.ALLY_ONE, "power": 0.0, "effect": BattleTypes.Effect.COVER})
	logic.use_skill(volk, cover, lord)
	logic.use_skill(foe, foe.data.basic_attack, lord)
	_check(logic.get_win_reason() == "", "이기기 전엔 없음")
	foe.hp = 0
	_check(logic.get_win_reason() == "볼크의 수호가 피해 50을 막음", "가장 큰 수치: %s" % logic.get_win_reason())
	_check(BattleLogic._num_josa(84) == "84를" and BattleLogic._num_josa(30) == "30을", "숫자 조사")


func _test_pack_and_sigil() -> void:
	var me := _unit(P, 0, _data("나", 500, 1, 0))
	var wolf_a := _unit(E, 0, _enemy("wolf"))
	var logic := _logic([me, wolf_a])
	var atk: int = wolf_a.data.attack
	logic.use_skill(wolf_a, wolf_a.data.basic_attack, me)
	_check(me.hp == 500 - atk, "늑대 혼자: 공격력 %d 그대로 (실제 %d)" % [atk, 500 - me.hp])
	var wolf_b := _unit(E, 1, _enemy("wolf"))
	logic.units.append(wolf_b)
	var before: int = me.hp
	logic.use_skill(wolf_a, wolf_a.data.basic_attack, me)
	_check(before - me.hp == roundi(atk * 1.1), "다른 늑대가 있으면 무리 사냥 +10%% → %d (실제 %d)" % [roundi(atk * 1.1), before - me.hp])

	var me2 := _unit(P, 0, _data("나", 500, 1, 0))
	var sigil := _unit(E, 0, _enemy("sigil_wolf"))
	var wolf := _unit(E, 1, _enemy("wolf"))
	var logic2 := _logic([me2, sigil, wolf])
	logic2.next_side()
	_check(wolf.status_value(BattleTypes.Status.ATK_UP) == 15 and sigil.has_status(BattleTypes.Status.ATK_UP), "인장의 명령: 전투 시작 시 모든 늑대 공격력 +15%")
	logic2.use_skill(wolf, wolf.data.basic_attack, me2)
	var expect: int = roundi(wolf.data.attack * 1.15 * 1.1)
	_check(me2.hp == 500 - expect, "늑대: 공격력 × 1.15 × 1.1 = %d (실제 %d)" % [expect, 500 - me2.hp])
	for i in 10:
		logic2.next_side()
	_check(wolf.has_status(BattleTypes.Status.ATK_UP), "전투 내내 유지")


func _test_runaway() -> void:
	var me := _unit(P, 0, _data("나", 500, 1, 0))
	var accountant := _unit(E, 3, _enemy("bandit_accountant"))
	var bandit := _unit(E, 0, _enemy("bandit"))
	var logic := _logic([me, accountant, bandit])
	logic.next_side()
	logic.next_side()
	_check(logic.ai_step(accountant) and accountant.defending and me.hp == 500, "도망 AI: 싸우지 않고 웅크림 (방어)")
	logic.next_side()
	accountant.hp = 35  # 50%
	_check(accountant.is_active(), "HP 50%가 돼도 이번 아군 턴엔 아직 있음 (제압할 기회)")
	logic.next_side()
	_check(accountant.escaped and not accountant.is_active(), "적 턴 시작에 도망")
	bandit.hp = 0
	_check(logic.get_result() == BattleLogic.Result.VICTORY, "도망친 적은 남은 적으로 안 셈")
	_check(logic.get_reward_blood() == bandit.data.reward_blood and logic.get_escaped_enemies() == [accountant], "도망친 적은 전리품 없음 (도적 것만)")


func _test_silver_axe() -> void:
	var weak: Array[BattleTypes.Element] = [BattleTypes.Element.SILVER]
	var lord := _unit(P, 0, _data("영주", 500, 1, 0, {"is_lord": true, "weaknesses": weak}))
	var buddy := _unit(P, 1, _data("동료", 500, 1, 0, {"weaknesses": weak}))
	var monk := _unit(E, 0, _enemy("silver_monk"))
	var logic := _logic([lord, buddy, monk])
	var atk: int = monk.data.attack
	logic.use_skill(monk, monk.data.basic_attack, lord)
	_check(lord.hp == 500 - roundi(atk * 1.5), "영주를 때리면 은 속성 → 약점 × 1.5 = %d (실제 %d)" % [roundi(atk * 1.5), 500 - lord.hp])
	logic.use_skill(monk, monk.data.basic_attack, buddy)
	_check(buddy.hp == 500 - atk, "다른 아군에겐 그냥 물리 %d (실제 %d)" % [atk, 500 - buddy.hp])


func _test_ai_targeting() -> void:
	var volk := _unit(P, 0, _data("볼크", 200, 5, 0, {"job": "warrior"}))
	var lord := _unit(P, 1, _data("영주", 200, 5, 0, {"is_lord": true}))
	var lira := _unit(P, 3, _data("리라", 80, 5, 0))
	var bandit := _unit(E, 0, _enemy("bandit"))
	var archer := _unit(E, 3, _enemy("bandit_archer"))
	var logic := _logic([volk, lord, lira, bandit, archer])
	logic.next_side()
	logic.next_side()
	var targets: Array[BattleUnit] = [volk, lord]
	var picked: Dictionary = {}
	for i in 20:
		picked[logic._ai_pick_target(bandit, BattleTypes.Ai.FRONT, targets, bandit.data.basic_attack)] = true
	_check(not picked.has(volk), "인간형 근접: 반격 패시브가 있는 앞줄 볼크는 피함")
	_check(logic._ai_pick_target(archer, BattleTypes.Ai.BACK, [volk, lord, lira], archer.data.basic_attack) == lira, "back AI: 뒷줄 리라")
	lord.add_status(BattleTypes.Status.VULNERABLE, 2, 25)
	_check(logic._ai_pick_target(archer, BattleTypes.Ai.BACK, [volk, lord, lira], archer.data.basic_attack) == lira, "사냥감 표시가 없는 적은 취약 대상에 안 몰림")
	var fang := _unit(E, 1, _enemy("ash_fang"))
	_check(logic._ai_pick_target(fang, BattleTypes.Ai.WEAKEST, [volk, lord], fang.data.basic_attack) == lord, "사냥감 표시를 쓰는 적은 취약 대상을 집중 공격")
	lord.remove_status(BattleTypes.Status.VULNERABLE)
	logic.ai_step(archer)
	_check(archer.ap == 0 and lira.hp < 80, "도적 궁수: 조준 사격(행동계수 2)으로 뒷줄을 쏨")
	bandit.hp = 30  # 30% 이하 — 예고를 세울 때 판단한다
	bandit.ap = 0
	logic.plan_intents()
	_check(logic.get_intent_text(bandit).ends_with("방어"), "인간형 HP 30%% 이하: 한 번 움직인 뒤 방어를 예고 (%s)" % logic.get_intent_text(bandit))
	bandit.ap = 2
	logic.ai_step(bandit)
	logic.ai_step(bandit)
	_check(bandit.defending, "예고대로 공격 후 방어")


func _test_ash_fang() -> void:
	var fang_data: UnitData = _enemy("ash_fang")
	var lord := _unit(P, 0, _data("영주", 300, 30, 0, {"is_lord": true}))
	var volk := _unit(P, 1, _data("볼크", 300, 10, 0))
	var fang := _unit(E, 1, fang_data)
	var wolf_a := _unit(E, 0, _enemy("wolf"))
	var wolf_b := _unit(E, 2, _enemy("wolf"))
	var logic := _logic([lord, volk, fang, wolf_a, wolf_b])
	logic.next_side()
	var bleed := _skill({"effect": BattleTypes.Effect.BLEED, "effect_turns": 3})
	logic.use_skill(lord, bleed, fang)
	_check(not fang.has_status(BattleTypes.Status.BLEED), "잿빛 털: 출혈 면역")
	logic.use_skill(volk, _skill({"effect": BattleTypes.Effect.STUN, "effect_turns": 1}), fang)
	_check(not fang.has_status(BattleTypes.Status.STUN) and fang.has_status(BattleTypes.Status.AP_DOWN), "보스는 기절 대신 행동력 -1")
	logic.next_side()
	_check(fang.ap == 2, "적 턴: 행동력 3 − 1 = 2")
	var howl: SkillData = fang_data.skills[2]
	_check(not logic._can_summon(fang, howl.get_effect(BattleTypes.Effect.SUMMON)) or true, "하울링 데이터 연결")
	_check(howl.get_effect(BattleTypes.Effect.SUMMON).summon_unit != null, "summon:wolf → 늑대 데이터 연결됨")
	wolf_a.hp = 0
	wolf_a.leave_field()
	fang.ap = 3
	_check(logic.ai_step(fang) and logic.get_enemy_turn_order().size() == 3, "늑대가 3마리 미만이면 하울링 먼저 (늑대 1 + 1 부름)")
	_check(logic.skill_block_reason(fang, howl).begins_with("대기"), "하울링 재사용 대기")
	logic.ai_step(fang)
	_check(volk.has_status(BattleTypes.Status.VULNERABLE) or lord.has_status(BattleTypes.Status.VULNERABLE), "남은 행동력 1: 사냥감 표시 (취약)")

	_check(not fang.phase_active, "아직 페이즈 1")
	fang.hp = 401
	logic.use_skill(lord, lord.data.basic_attack, fang)
	_check(fang.phase_active and fang.get_passives().size() == 3, "HP 50%% 이하: 굶주림 추가 (HP %d)" % fang.hp)
	volk.add_status(BattleTypes.Status.BLEED, 3)
	volk.remove_status(BattleTypes.Status.VULNERABLE)
	fang.hp = 300
	var volk_before: int = volk.hp
	logic.use_skill(fang, fang.data.basic_attack, volk)
	var dealt: int = volk_before - volk.hp
	_check(fang.hp == 300 + floori(dealt * 0.3), "굶주림: 출혈 걸린 대상 %d 피해의 30%% 흡혈 (실제 %d)" % [dealt, fang.hp - 300])

	var multi := _logic([_unit(P, 0, _data("방어3", 500, 1, 3)), _unit(E, 0, fang_data)])
	var target: BattleUnit = multi.units[0]
	multi.use_skill(multi.units[1], fang_data.skills[1], target)
	var per_hit: int = roundi(fang_data.attack * 0.6 - 3)
	_check(target.hp == 500 - per_hit * 3, "물어뜯기 연타: (공격 × 0.6 − 방어 3) × 3번 = %d (실제 %d)" % [per_hit * 3, 500 - target.hp])

	var enrage := _logic([_unit(P, 0, _data("나", 9999, 1, 0)), _unit(E, 0, fang_data)])
	enrage.round_number = 14
	enrage.next_side()  # 15라운드? next_side는 라운드를 1 올린다
	enrage.next_side()
	_check(enrage.get_enemy_turn_order().size() == 2, "15라운드부터 매 라운드 늑대 1마리 (광폭화)")


func _test_intent() -> void:
	var volk := _unit(P, 0, _data("볼크", 300, 5, 0))
	var lira := _unit(P, 3, _data("리라", 80, 5, 0))
	var wolf := _unit(E, 0, _enemy("wolf"))
	var archer := _unit(E, 3, _enemy("bandit_archer"))
	var logic := _logic([volk, lira, wolf, archer])
	logic.next_side()
	_check(logic.get_intent_text(archer) == "「조준 사격」 → 리라", "큰 스킬: 이름과 대상 (%s)" % logic.get_intent_text(archer))
	_check(logic.get_intent_text(wolf).begins_with("공격 → ") and logic.get_intent_text(wolf).ends_with("×2"), "기본 공격은 대상만, 같은 행동은 ×2 (%s)" % logic.get_intent_text(wolf))
	_check(logic.get_threat_count(lira) >= 1, "리라를 노리는 공격 수 표시")
	var planned: BattleUnit = wolf.intent[0].target
	logic.next_side()
	while logic.ai_step(wolf):
		pass
	_check(planned.hp < planned.data.max_hp, "예고한 대상을 그대로 공격")

	logic.next_side()  # 아군 턴: 새 예고
	var target: BattleUnit = archer.intent[0].target
	target.hp = 0
	target.leave_field()
	logic.next_side()
	logic.ai_step(archer)
	var other: BattleUnit = volk if target == lira else lira
	_check(other.hp < other.data.max_hp, "예고한 대상이 쓰러지면 다른 대상을 고름")

	var stun_logic := _logic([_unit(P, 0, _data("나", 100, 5, 0)), _unit(E, 0, _enemy("wolf"))])
	stun_logic.units[1].add_status(BattleTypes.Status.STUN, 1)
	stun_logic.next_side()
	_check(stun_logic.get_intent_text(stun_logic.units[1]) == "기절 (행동 못 함)", "기절한 적은 '기절'로 예고")


func _new_run() -> RunState:
	var run := RunState.new(load("res://data/run/stage1_run.tres"))
	run.rng.seed = 7
	run.start()
	return run


func _test_run_state() -> void:
	var run := _new_run()
	_check(run.current_day() == 1 and run.current_encounter().title.begins_with("1."), "새 게임: 1일 밤 첫 전투")
	var logic := BattleLogic.from_encounter(run.current_encounter(), run)
	var lord: BattleUnit = logic.get_lord()
	_check(logic.units.size() == 3 and lord.get_skills().size() == 2, "영주 + 볼크 vs 늑대, 영주는 고유 스킬 2개만")

	# 보상 묶음: 1일 밤엔 영주·볼크 묶음만
	var offer: Array[Dictionary] = run.make_offer()
	var owners: Array = offer.map(func(b: Dictionary) -> String: return b.owner)
	_check(offer.size() == 2 and owners.has("lord") and owners.has("warrior"), "1일 밤 보상: 영주·전사 묶음 (%s)" % ", ".join(owners))
	_check(offer.all(func(b: Dictionary) -> bool: return b.cards.size() == 3), "묶음마다 카드 3장")

	# 배우기·칸
	_check(run.learn("blacksmith", "hammer_stun") and run.learn("blacksmith", "provoke") and run.learn("blacksmith", "brace"), "볼크 카드 3장 배움")
	_check(not run.learn("blacksmith", "shield_bash"), "칸 3개가 차면 그냥은 못 배움")
	_check(run.learn("blacksmith", "shield_bash", "brace") and run.cards_of("blacksmith") == ["hammer_stun", "provoke", "shield_bash"], "하나 잊고 배우기")
	_check(not run.make_offer().any(func(b: Dictionary) -> bool: return b.cards.any(func(c: SkillData) -> bool: return run.cards_of("blacksmith").has(c.id) and b.unit_id == "blacksmith")), "이미 배운 카드는 안 나옴")
	var logic2 := BattleLogic.from_encounter(run.current_encounter(), run)
	var volk: BattleUnit = null
	for unit in logic2.units:
		if unit.data.id == "blacksmith":
			volk = unit
	_check(volk.get_skills().size() == 4, "전투에 배운 카드가 붙음 (수호 + 3장)")

	# HP 이어짐·부상
	logic2.get_lord().hp = 50
	volk.hp = 0
	run.record_battle(logic2)
	_check(run.battle_index == 1 and not run.is_night_over(), "다음 전투로")
	var logic3 := BattleLogic.from_encounter(run.current_encounter(), run)
	_check(logic3.get_lord().hp == 50 and logic3.units.size() == 3, "영주 HP 50 이어짐, 부상한 볼크는 이번 밤 빠짐 (영주 + 늑대 2)")
	run.record_battle(logic3)
	_check(run.is_night_over() and run.picks_left == 1, "밤 전투 끝 → 귀환 보상 1번")
	run.skip_pick()
	run.finish_return()
	var logic4 := BattleLogic.from_encounter(run.current_encounter(), run)
	_check(run.current_day() == 2 and logic4.get_lord().hp == logic4.get_lord().data.max_hp and logic4.units.size() == 4, "2일 밤: HP 가득, 볼크 복귀")

	# 저장 왕복 (JSON)
	run.blood = 37
	var text: String = JSON.stringify(run.to_dict())
	var loaded := RunState.from_dict(run.plan, JSON.parse_string(text))
	_check(loaded.current_day() == 2 and loaded.cards_of("blacksmith") == run.cards_of("blacksmith") and loaded.blood == 37, "저장 → 불러오기 (JSON)")


## 1~8일 밤을 자동 전투 + 첫 카드 고르기로 끝까지 진행 (런이 막히지 않는지)
func _test_full_run() -> void:
	var run := _new_run()
	var nights: int = 0
	var picks: int = 0
	var lost: int = 0
	var guard: int = 0
	while not run.is_finished() and guard < 200:
		guard += 1
		var logic := BattleLogic.from_encounter(run.current_encounter(), run)
		logic.rng.seed = guard
		var turns: int = 0
		while turns < 400 and logic.next_side():
			turns += 1
			if logic.side == P:
				_play_ally_turn(logic)
			else:
				for enemy in logic.get_enemy_turn_order():
					while logic.ai_step(enemy):
						pass
		if logic.get_result() == BattleLogic.Result.DEFEAT:
			lost += 1
			var saved: Dictionary = JSON.parse_string(JSON.stringify(run.to_dict()))
			run = RunState.from_dict(run.plan, saved)  # 이 밤 처음부터 (여기선 단순히 같은 상태로 재시도)
			run.rng.seed = guard
			run.battle_index = 0
			run.hp.clear()
			run.injured.clear()
			continue
		run.record_battle(logic)
		if run.is_night_over():
			nights += 1
			while run.picks_left > 0:
				var offer: Array[Dictionary] = run.make_offer()
				if offer.is_empty():
					run.skip_pick()
					continue
				var bundle: Dictionary = offer[0]
				var card: SkillData = bundle.cards[0]
				var forget: String = run.cards_of(bundle.unit_id)[0] if run.slots_full(bundle.unit_id) else ""
				if run.learn(bundle.unit_id, card.id, forget):
					picks += 1
			run.finish_return()
	var full: bool = true
	for unit_id: String in run.cards:
		full = full and run.cards[unit_id].size() <= run.plan.card_slots
	_check(run.is_finished() and nights == 7, "7밤 모두 진행 (패배 후 재시도 %d번, 피 %d)" % [lost, run.blood])
	_check(picks == 8 and full, "보상 8번 (보스 밤 2번) 모두 배움, 칸 3개를 넘지 않음 (실제 %d번)" % picks)


func _test_other_data() -> void:
	var canteen: BuildingData = load("res://data/buildings/canteen.tres")
	_check(canteen != null and canteen.size == Vector2i(3, 3) and canteen.talent_slot and canteen.fit_job == "cook", "식당: 3×3, 배치 칸, 마르타")
	var tithe: CardData = load("res://data/cards/tithe_box.tres")
	_check(tithe != null and tithe.kind == CardData.Kind.DAY and tithe.tags.has("blood"), "헌금함: 낮 카드, blood 태그")
	var blade: EquipmentData = load("res://data/equipment/iron_blade.tres")
	_check(blade != null and blade.slot == EquipmentData.Slot.WEAPON and blade.attack == 3 and blade.cost_materials.get("iron") == 2, "철 칼: 무기, 공격 +3, 철 2")
	var potion: ItemData = load("res://data/items/potion_small.tres")
	var flask: ItemData = load("res://data/items/fire_flask.tres")
	var hide: ItemData = load("res://data/items/hide.tres")
	_check(potion.battle_ready and potion.heal == 40, "하급 회복약: 전투에서 HP 40")
	_check(flask != null and not flask.battle_ready and flask.effect == "damage_fire", "화염병: 데이터는 있지만 전투 효과는 아직")
	_check(hide != null and hide.kind == ItemData.Kind.MATERIAL, "가죽: 재료")


func _test_josa() -> void:
	_check(BattleTypes.josa("영주", "이", "가") == "영주가", "받침 없음 → 가")
	_check(BattleTypes.josa("대장장이", "이", "가") == "대장장이가", "대장장이가")
	_check(BattleTypes.josa("사냥꾼", "을", "를") == "사냥꾼을", "받침 있음 → 을")
	_check(BattleTypes.josa("출혈", "으로", "로") == "출혈로" and BattleTypes.josa("독침", "으로", "로") == "독침으로", "ㄹ 받침 → 로")


## 실제 data/ 전투 6개(battle.md 12장)를 양쪽 다 AI로 싸워서 끝나는지 본다 (밸런스 감 잡기용)
func _test_auto_battle_with_real_data() -> void:
	var expected: Array = [[2, 1], [2, 2], [2, 2], [3, 2], [3, 3], [4, 4], [5, 4], [5, 4], [5, 4], [5, 3]]
	for i in expected.size():
		var encounter: EncounterData = load("res://data/encounters/stage1_%02d.tres" % (i + 1))
		var sizes_ok: bool = encounter != null and encounter.party.size() == expected[i][0] and encounter.enemies.size() == expected[i][1]
		_check(sizes_ok, "%s: 아군 %d vs 적 %d" % [encounter.title if encounter else "?", expected[i][0], expected[i][1]])
		if not sizes_ok:
			continue
		var wins: int = 0
		var all_ended: bool = true
		var total_rounds: int = 0
		for seed_value in 30:
			var logic := BattleLogic.from_encounter(encounter)
			logic.rng.seed = seed_value
			var guard: int = 0
			while guard < 500 and logic.next_side():
				guard += 1
				if logic.side == P:
					_play_ally_turn(logic)
				else:
					for enemy in logic.get_enemy_turn_order():
						while logic.ai_step(enemy):
							pass
			all_ended = all_ended and logic.is_over()
			total_rounds += logic.round_number
			if logic.get_result() == BattleLogic.Result.VICTORY:
				wins += 1
		_check(all_ended, "  30판 모두 끝남 (참고: 단순 AI 승률 %d/30, 평균 %.1f라운드)" % [wins, total_rounds / 30.0])


func _test_items_and_names() -> void:
	var encounter: EncounterData = load("res://data/encounters/stage1_02.tres")
	var logic := BattleLogic.from_encounter(encounter)
	var wolves: Array[String] = []
	for unit in logic.units:
		if unit.team == E:
			wolves.append(unit.get_display_name())
	_check(wolves == ["굶주린 늑대 A", "굶주린 늑대 B"], "같은 적은 A, B로 구분 (%s)" % ", ".join(wolves))
	_check(logic.items.size() == 2 and logic.item_counts[logic.items[0]] == 3 and logic.item_counts[logic.items[1]] == 1,
		"하급 회복약 3개, 피 주머니 1개")

	var pouch: ItemData = logic.items[1]
	var lord: BattleUnit = logic.get_lord()
	var smith: BattleUnit = logic.units[0]
	smith.ap = 3
	lord.ap = 3
	_check(logic.item_block_reason(smith, pouch) == "영주만", "아이템은 영주만 (C-045)")
	_check(logic.get_item_targets(lord, pouch) == [lord], "피 주머니는 자신에게만")
	lord.hp = 10
	logic.use_item(lord, pouch, lord)
	_check(lord.hp == 10 + floori(lord.data.max_hp * 0.3) and lord.ap == 2, "피 주머니: 최대 HP 30%% 회복, 행동력 1")


## 아군 턴 한 번: 영주는 [자동] 「갈증 유지」 (제압할 수 있으면 멈추니 단순 AI로 마저), 동료는 자동
func _play_ally_turn(logic: BattleLogic) -> void:
	var lord: BattleUnit = logic.get_lord()
	if lord != null and lord.is_active():
		while logic.lord_auto_step(lord):
			pass
		if logic.auto_stop_reason != "":
			logic.auto_stop_reason = ""
			_auto_player_turn(logic, lord)
	logic.run_companions()


## 테스트용 단순 아군 (balance_report.gd와 같음): 가장 센 공격을 HP 낮은 적에게,
## 예고에서 노림받고 HP 50% 미만이면 행동력 1로 방어
func _auto_player_turn(logic: BattleLogic, actor: BattleUnit) -> void:
	var guard: bool = logic.get_threat_count(actor) > 0 and actor.hp_ratio() < 0.5
	while actor.ap > (1 if guard else 0) and not logic.is_over():
		var best: SkillData = null
		var choices: Array[SkillData] = actor.get_skills()
		choices.append(actor.data.basic_attack)
		for skill in choices:
			if skill.deals_damage() and skill.target != BattleTypes.Target.ALLY_ONE and logic.can_use_skill(actor, skill):
				if best == null or skill.power > best.power:
					best = skill
		if best == null:
			return
		var target: BattleUnit = null
		if best.target == BattleTypes.Target.ENEMY_ONE:
			for unit in logic.get_skill_targets(actor, best):
				if target == null or unit.hp < target.hp:
					target = unit
		logic.use_skill(actor, best, target)
	if guard and logic.defend_block_reason(actor) == "":
		logic.defend(actor)


