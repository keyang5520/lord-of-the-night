extends SceneTree
## 화면 없이 전투 로직만 확인하는 테스트 (battle.md, C-051 실시간).
## 실행: Godot_v4.7.2-stable_win64_console.exe --headless --path . --script res://tests/test_battle_logic.gd

const P := BattleUnit.Team.PLAYER
const E := BattleUnit.Team.ENEMY

var _failures: int = 0


func _init() -> void:
	DarkBattleLogic.kinds_override = PackedStringArray()  # 옛 전투 · 옛 성장 규칙 (영주 카드 · 방향 고르기 · 상한 8) 기준. 새 규칙은 test_dark_lord_skills (C-203 단계 3)
	NightMapLogic.abilities_override = true  # 지도 능력에 걸린 칙령 후보 검사는 스위치를 켠 채 (C-205)
	_run("연출 신호 (C-124): 치명 · 흡혈 · 예고 끊기 · 마지막 적", _test_fx_signals)
	_run("박자 · 선제 · 기습당함", _test_beats)
	_run("무게", _test_weight)
	_run("피해 공식 · 웅크림", _test_damage_formula)
	_run("반격 (4초)", _test_counter)
	_run("근접은 앞줄만", _test_melee_targets)
	_run("앞줄이 비면 1초 뒤 뒷줄이 나옴", _test_pull_forward)
	_run("약점은 피해 ×1.5만", _test_weakness_only)
	_run("혈통: 피의 권능", _test_bloodline)
	_run("영주 카드 4장 (재사용 · HP · 무게)", _test_cards)
	_run("동료 스킬 대기 (초)", _test_cooldown)
	_run("출혈 15초 · 3초마다", _test_bleed)
	_run("기절 2.5초 · 보스는 +2초", _test_stun)
	_run("부품: 약화 · 효과 2개", _test_weaken_and_two)
	_run("부품: 취약 · 방어 깨기 · 공격↑ · 방어↑", _test_buffs)
	_run("부품: 지연 · 즉시 행동 · 카드 재사용 줄이기 · 쉼", _test_delay_haste)
	_run("부품: 도발 · 재생 · 관통", _test_taunt_regen_pierce)
	_run("매혹 4초", _test_charm)
	_run("회피 · 수호 5초", _test_evade_and_cover)
	_run("장기전 압박 (초)", _test_long_fight)
	_run("적 레벨마다 경험치 +10% (C-144)", _test_enemy_exp_level)
	_run("제압 · 아이템 · 도망 없음", _test_subdue_items)
	_run("영주 사망 = 패배, 동료는 부상", _test_lord_death)
	_run("예고 바 · 끊기", _test_cast)
	_run("동료 AI · 성향 · 켜지는 조건", _test_companion_ai)
	_run("표적", _test_focus)
	_run("[자동] 영주 「갈증 유지」", _test_lord_auto)
	_run("이긴 이유", _test_win_reason)
	_run("적: 무리 사냥 · 인장의 명령", _test_pack_and_sigil)
	_run("적: 줄행랑 (도망칠 셈이다! 4초)", _test_runaway)
	_run("적: 은 도끼", _test_silver_axe)
	_run("적: AI 대상 · 웅크림", _test_ai_targeting)
	_run("보스: 잿빛 송곳니", _test_ash_fang)
	_run("교단의 진격: 웨이브 이어서", _test_waves)
	_run("밤별 파티: 레벨·카드·고유 강화", _test_night_party)
	_run("런: 밤 진행·카드 습득·저장", _test_run_state)
	_run("런: 1~8일 밤 자동 진행", _test_full_run)
	_run("칙령 카드 (C-047)", _test_edicts)
	_run("칙령 전투 칸 · 영지 칸 (C-297)", _test_edict_sides)
	_run("레벨업 스킬 (C-047)", _test_levelup_skills)
	_run("데이터: 건물·카드·장비·아이템 · 초 단위", _test_other_data)
	_run("동료 특성 (C-121): 흡혈 · 급소 · 피의 맹세 · 불사 · 겁쟁이 · 질풍 · 침착함", _test_companion_traits)
	_run("목격자 (C-127): 👁 · 본색 → 🔴 · 도망 바 6초 · 의심 · 보조 장치 · 아군 집중", _test_witness)
	_run("피의 기억 · 피의 도감 (C-126): 35% 흡혈 · 흡혈 막타 · 기억 칸 · 도감 · 감옥", _test_blood_memory)
	_run("꼭두각시 · 갈증 게이지 · 본모습 (C-128)", _test_puppet_true_form)
	_run("영주 카드 10장 (C-125): 근접 · 원거리 · 뒷줄 · 매혹 · 송곳니 · 폭풍 · 갑옷 · 사슬 · 첫 카드", _test_lord_cards_c125)
	_run("C-160: 통치 저울 밤 전투 (공포의 기운 기본 · 영지의 기도 · 칙령 후보 가중치)", _test_scale_battle)
	_run("조사", _test_josa)
	_run("아이템 · 같은 적 이름", _test_items_and_names)
	_run("아이템 아이콘 (C-095)", _test_item_icons)
	_run("실제 데이터로 자동 전투 (밤별 전투 10개)", _test_auto_battle_with_real_data)
	print("\n결과: %s (실패 %d)" % ["통과" if _failures == 0 else "실패", _failures])
	quit(1 if _failures > 0 else 0)


## data/items/ 아이템마다 assets/pixel/icons/<id>.png 그림이 있음 + 장신구 · 칙령 공통 그림
func _test_item_icons() -> void:
	var missing: PackedStringArray = []
	var count: int = 0
	for file: String in DirAccess.get_files_at("res://data/items"):
		if not file.ends_with(".tres"):
			continue
		count += 1
		if PixelArt.icon(file.get_basename()) == null:
			missing.append(file.get_basename())
	_check(count > 0 and missing.is_empty(), "아이템 %d개 모두 그림 있음%s" % [count, "" if missing.is_empty() else " (없음: %s)" % ", ".join(missing)])
	_check(PixelArt.icon(LootGrid.icon_id("ring_x", "accessory")) != null and PixelArt.icon(LootGrid.icon_id("x", "edict")) != null, "장신구 · 칙령 공통 그림")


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


## 랜덤·치명타를 끄고 적 피해 · HP 배율도 1 (피해를 정확히 계산할 수 있게)
func _rules() -> BattleRules:
	var r := BattleRules.new()
	r.damage_variance = 0.0
	r.crit_chance = 0.0
	r.enemy_damage_mult = 1.0
	r.enemy_hp_mult = 1.0
	r.start_jitter = 0.0
	return r


## effect / effect_value / effect_seconds / effect_chance를 주면 효과 부품 1개로 만든다
func _skill(props: Dictionary = {}) -> SkillData:
	var s := SkillData.new()
	s.display_name = "기술"
	s.usable_row = BattleTypes.Row.ANY
	var effect_keys: Array[String] = ["effect", "effect_value", "effect_seconds", "effect_chance", "effect_param"]
	for key: String in props:
		if not key in effect_keys:
			s.set(key, props[key])
	if props.has("effect"):
		var e := SkillEffect.make(props.effect, props.get("effect_value", 0), props.get("effect_seconds", 0.0), props.get("effect_chance", 1.0))
		e.param = props.get("effect_param", "")
		var list: Array[SkillEffect] = [e]
		s.effects = list
	return s


## 기본 공격: 근접, 앞줄에서만, 무게 1, 배율 1.0
func _basic() -> SkillData:
	return _skill({"display_name": "공격", "usable_row": BattleTypes.Row.FRONT, "is_basic_attack": true})


func _data(unit_name: String, hp: int, atk: int, def: int, props: Dictionary = {}) -> UnitData:
	var d := UnitData.new()
	d.display_name = unit_name
	d.max_hp = hp
	d.attack = atk
	d.defense = def
	d.beat = 2.0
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


func _enemy(id: String) -> UnitData:
	return load("res://data/enemies/%s.tres" % id)


## 한 유닛의 다음 행동까지 시간을 아주 길게 (테스트에서 가만히 세워 둘 때)
func _freeze(unit: BattleUnit) -> void:
	unit.beat_timer = 9999.0


func _near(a: float, b: float) -> bool:
	return absf(a - b) < 0.05


# ── 테스트 ────────────────────────────────────────────

func _test_beats() -> void:
	var me := _unit(P, 0, _data("나", 9999, 1, 0))
	var foe := _unit(E, 0, _data("적", 9999, 1, 0, {"beat": 3.0}))
	var logic := _logic([me, foe])
	var acted: Dictionary = {me: 0, foe: 0}
	logic.message.connect(func(t: String) -> void:
		if t.begins_with("나 →"):
			acted[me] += 1
		elif t.begins_with("적 →"):
			acted[foe] += 1)
	logic.run_for(12.0)
	_check(_near(logic.time, 12.0), "0.1초씩 120번 = 12초 (실제 %.1f)" % logic.time)
	_check(acted[me] == 7 and acted[foe] == 5, "시계 0에서 시작해 12초 동안 아군(박자 2초) 7번 · 적(박자 3초) 5번 (실제 %d · %d)" % [acted[me], acted[foe]])

	var a := _logic([_unit(P, 0, _data("나", 100, 1, 0)), _unit(E, 0, _data("적", 100, 1, 0, {"beat": 3.0}))])
	a.ambush = true
	a.start()
	_check(a.units[0].beat_timer == 0.0 and _near(a.units[1].beat_timer, 4.0), "선제: 아군 시계 0, 적은 처음 4초 행동 없음")
	var b := _logic([_unit(P, 0, _data("나", 100, 1, 0)), _unit(E, 0, _data("적", 100, 1, 0, {"beat": 3.0}))])
	b.enemy_first = true
	b.start()
	_check(b.units[1].beat_timer == 0.0 and _near(b.units[0].beat_timer, 2.0), "기습당함: 적 시계 0, 아군은 박자만큼")
	var c := BattleLogic.new([_unit(P, 0, _data("나", 100, 1, 0)), _unit(E, 0, _data("적", 100, 1, 0, {"beat": 3.0}))] as Array[BattleUnit])
	c.rng.seed = 5
	c.start()
	_check(c.units[0].beat_timer <= 1.0 and c.units[1].beat_timer <= 1.5, "그 밖엔 박자의 0~50% 무작위")

	# 같은 시드면 같은 결과
	var enc: EncounterData = load("res://data/encounters/stage1_03.tres")
	var hps: Array = []
	for i in 2:
		var l := BattleLogic.from_encounter(enc)
		l.rng.seed = 42
		l.auto_lord = true
		l.run_to_end()
		hps.append([l.time, l.units.map(func(u: BattleUnit) -> int: return u.hp)])
	_check(hps[0] == hps[1], "같은 시드 → 같은 결과 (%.1f초)" % hps[0][0])


func _test_weight() -> void:
	var me := _unit(P, 0, _data("나", 100, 1, 0))
	var heavy := _skill({"weight": 2, "cooldown_sec": 6.0})
	me.data.skills = [heavy] as Array[SkillData]
	var foe := _unit(E, 0, _data("적", 9999, 1, 0))
	var logic := _logic([me, foe])
	logic.ambush = true
	_freeze(foe)
	logic.start()
	logic.units[1].beat_timer = 9999.0
	me.cooldowns.clear()
	logic.step()
	_check(me.cooldowns.has(heavy) and _near(me.beat_timer, 3.9), "무게 2 스킬을 쓰면 다음 행동까지 박자 × 2 = 4초 (0.1초 넘겨 쓴 뒤 남은 %.1f)" % me.beat_timer)
	_check(_near(me.cooldowns[heavy], 6.0), "대기 6초 (남은 %.1f)" % me.cooldowns[heavy])


func _test_damage_formula() -> void:
	var me := _unit(P, 0, _data("나", 100, 20, 0))
	var tank := _unit(E, 0, _data("방어10", 500, 1, 10))
	var logic := _logic([me, tank])
	logic.use_skill(me, me.data.basic_attack, tank)
	_check(tank.hp == 490, "뺄셈: 20 − 방어 10 = 10 (실제 %d)" % (500 - tank.hp))
	tank.crouching = true
	logic.use_skill(me, me.data.basic_attack, tank)
	_check(tank.hp == 485, "웅크림은 뺄셈 다음에 곱: 10 × 0.5 = 5 (실제 %d)" % (490 - tank.hp))
	tank.crouching = false
	logic.rules.crit_chance = 1.0
	logic.use_skill(me, me.data.basic_attack, tank)
	_check(tank.hp == 465, "치명타는 빼기 전에: 30 − 10 = 20 (실제 %d)" % (485 - tank.hp))
	logic.rules.crit_chance = 0.0
	tank.data.defense = 1000
	logic.use_skill(me, me.data.basic_attack, tank)
	_check(tank.hp == 461, "방어력이 아무리 높아도 20%%: 20 × 0.2 = 4 (실제 %d)" % (465 - tank.hp))
	# 적 피해 배율 (C-051, 방어를 뺀 뒤 곱)
	var r := _rules()
	r.enemy_damage_mult = 0.5
	var mine := _unit(P, 0, _data("나", 100, 1, 2))
	var biter := _unit(E, 0, _data("적", 100, 22, 0))
	var half := BattleLogic.new([mine, biter] as Array[BattleUnit], r)
	half.use_skill(biter, biter.data.basic_attack, mine)
	_check(mine.hp == 90, "적이 주는 피해 ×0.5: (22 − 2) × 0.5 = 10 (실제 %d)" % (100 - mine.hp))
	# 웅크림은 다음 자기 행동까지
	var crouch_logic := _logic([_unit(P, 0, _data("나", 100, 1, 0)), _unit(E, 0, _data("적", 100, 1, 0))])
	var u: BattleUnit = crouch_logic.units[0]
	crouch_logic.crouch(u)
	_check(u.crouching, "웅크림")
	u.beat_timer = 0.05
	crouch_logic.units[1].beat_timer = 999.0
	crouch_logic.step()
	_check(not u.crouching, "다음 자기 행동에 풀림")


func _test_counter() -> void:
	var volk := _unit(P, 0, _data("볼크", 200, 20, 0, {"job": "warrior"}))
	var lira := _unit(P, 3, _data("리라", 100, 10, 0, {"job": "archer"}))
	var lord := _unit(P, 1, _data("영주", 100, 10, 0, {"is_lord": true}))
	var foe := _unit(E, 0, _data("적", 500, 10, 0))
	var archer := _unit(E, 3, _data("적 궁수", 500, 10, 0))
	var logic := _logic([volk, lira, lord, foe, archer])
	_check(logic.has_counter(volk) and not logic.has_counter(lira) and not logic.has_counter(lord), "반격 패시브: 전사 볼크만 (궁수·영주 아님)")
	logic.use_skill(volk, volk.data.basic_attack, foe)
	_check(foe.hp == 480 and volk.hp == 200, "내가 때릴 땐 반격 없음")
	logic.use_skill(archer, _skill({"reach": BattleTypes.Reach.RANGED}), volk)
	_check(volk.hp == 190 and archer.hp == 480, "원거리로 때린 뒷줄 적에게도 반격 (기본 공격 20)")
	logic.use_skill(foe, foe.data.basic_attack, volk)
	_check(volk.hp == 180 and foe.hp == 480, "반격 뒤 4초는 다시 반격 안 함")
	for unit in logic.units:
		_freeze(unit)
	logic._started = true
	logic.run_for(4.0)
	logic.use_skill(foe, foe.data.basic_attack, volk)
	_check(foe.hp == 460, "4초가 지나면 다시 반격")
	volk.add_status(BattleTypes.Status.STUN, 2.5)
	volk.counter_cd = 0.0
	logic.use_skill(foe, foe.data.basic_attack, volk)
	_check(foe.hp == 460, "기절 중엔 반격 안 함")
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
	logic.units.append(back_me)
	_check(logic.skill_block_reason(back_me, back_me.data.basic_attack) == "앞줄에서만", "뒷줄에선 근접 불가")


func _test_pull_forward() -> void:
	var me := _unit(P, 0, _data("나", 100, 500, 0))
	var front := _unit(E, 0, _data("앞", 5, 1, 0))
	var back := _unit(E, 4, _data("뒤", 500, 1, 0))
	var logic := _logic([me, front, back])
	logic.start()
	for unit in logic.units:
		_freeze(unit)
	logic.use_skill(me, me.data.basic_attack, front)
	logic.run_for(0.5)
	_check(not back.is_front(), "쓰러뜨린 직후엔 그대로 뒷줄")
	logic.run_for(0.6)
	_check(back.is_front(), "1초 뒤 앞으로 걸어 나옴 (칸 %d)" % back.slot)


func _test_weakness_only() -> void:
	var weak: Array[BattleTypes.Element] = [BattleTypes.Element.FIRE]
	var me := _unit(P, 0, _data("나", 100, 20, 0))
	var foe := _unit(E, 0, _data("적", 500, 1, 0, {"weaknesses": weak}))
	var logic := _logic([me, foe])
	var fire := _skill({"element": BattleTypes.Element.FIRE})
	foe.crouching = true
	foe.damage_cut = 40
	logic.use_skill(me, fire, foe)
	_check(foe.hp == 491, "약점 30 × 웅크림 0.5 × 피의 갑옷 0.6 = 9 (실제 %d)" % (500 - foe.hp))
	_check(BattleTypes.ELEMENT_IDS.size() == 5 and not BattleTypes.ELEMENT_IDS.has("holy"), "속성 4개 + 없음 (물리 · 은 · 화염 · 어둠)")


func _test_bloodline() -> void:
	var lord := _unit(P, 0, _data("영주", 150, 20, 0, {"is_lord": true}))
	var foe := _unit(E, 0, _data("적", 500, 1, 0, {"reward_blood": 15}))
	var weakling := _unit(E, 1, _data("약골", 5, 1, 0, {"reward_blood": 10}))
	var logic := _logic([lord, foe, weakling])
	var armor := _skill({"target": BattleTypes.Target.SELF, "power": 0.0, "cost_type": BattleTypes.Cost.HP_PCT, "cost": 5,
		"effect": BattleTypes.Effect.DAMAGE_CUT, "effect_value": 40, "effect_seconds": 5.0})
	_check(logic.hp_cost(lord, armor) == 7, "HP 소모 소수점 버림 (150의 5% = 7)")
	logic.use_skill(lord, armor)
	_check(lord.hp == 143 and lord.damage_cut == 40 and _near(lord.damage_cut_left, 5.0), "피의 갑옷: HP −7, 5초 동안 −40%")
	lord.hp = 5
	var big := _skill({"cost_type": BattleTypes.Cost.HP_PCT, "cost": 20, "reach": BattleTypes.Reach.RANGED})
	_check(logic.skill_block_reason(lord, big) == "HP 부족", "HP가 비용보다 적으면 못 씀")
	lord.hp = 30
	logic.use_skill(lord, big, foe)
	_check(lord.hp == 1, "스킬 비용으로는 HP 1 아래로 안 내려감")
	_check(is_equal_approx(logic.thirst_bonus(lord), 0.2), "HP 30% 이하 갈증 +20% (C-128: 반으로)")
	lord.hp = 70
	_check(is_equal_approx(logic.thirst_bonus(lord), 0.1), "HP 50% 이하 갈증 +10% (C-128)")
	lord.hp = 100
	logic.use_skill(lord, lord.data.basic_attack, weakling)
	_check(lord.hp == 107 and not weakling.is_active(), "처치 회복: 최대 HP 5%% (7)")


func _test_cards() -> void:
	var drain := _skill({"display_name": "흡혈 베기", "weight": 2, "cooldown_sec": 6.0, "power": 1.4, "usable_row": BattleTypes.Row.FRONT,
		"effect": BattleTypes.Effect.DRAIN, "effect_value": 30})
	var armor := _skill({"display_name": "피의 갑옷", "target": BattleTypes.Target.SELF, "power": 0.0, "weight": 1, "cooldown_sec": 8.0,
		"cost_type": BattleTypes.Cost.HP_PCT, "cost": 5, "effect": BattleTypes.Effect.DAMAGE_CUT, "effect_value": 40, "effect_seconds": 5.0})
	var frenzy := _skill({"display_name": "광란", "target": BattleTypes.Target.SELF, "power": 0.0, "weight": 0, "cooldown_sec": 30.0,
		"cost_type": BattleTypes.Cost.HP_PCT, "cost": 10, "effect": BattleTypes.Effect.CARD_CUT, "effect_param": "all"})
	var lord_data := _data("영주", 150, 20, 0, {"is_lord": true, "skills": [drain, armor, frenzy] as Array[SkillData]})
	var lord := _unit(P, 0, lord_data)
	var weak_foe := _unit(E, 0, _data("약한 적", 300, 1, 0))
	var strong_foe := _unit(E, 1, _data("센 적", 500, 1, 0))
	var logic := _logic([lord, weak_foe, strong_foe])
	logic.start()
	_check(logic.get_cards().size() == 3, "카드 = 장착한 스킬")
	_check(_near(lord.cooldowns[drain], 3.0) and _near(lord.cooldowns[armor], 4.0), "전투 시작 때 재사용 절반에서 시작")
	_check(logic.card_block_reason(drain).ends_with("초"), "재사용 중엔 못 누름 (%s)" % logic.card_block_reason(drain))
	_check(is_equal_approx(logic.card_ready_ratio(drain), 0.5), "재사용이 반 찼음")
	for unit in logic.units:
		_freeze(unit)
	logic.run_for(3.0)
	_check(logic.card_block_reason(drain) == "", "3초 뒤 흡혈 베기 준비")
	_check(logic.use_card(drain) and weak_foe.hp < 300 and strong_foe.hp == 500, "대상을 안 주면 HP가 가장 적은 적")
	_check(_near(lord.beat_timer, 4.0) and _near(lord.cooldowns[drain], 6.0), "카드를 쓰면 영주 박자 시계 = 2 × 무게 2, 재사용 6초")
	logic.set_focus(strong_foe)
	logic.run_for(6.0)
	logic.use_card(drain)
	_check(strong_foe.hp < 500, "표적이 있으면 그 적")
	lord.cooldowns.erase(frenzy)
	lord.cooldowns[armor] = 3.0
	logic.use_card(frenzy)
	_check(not lord.cooldowns.has(drain) and not lord.cooldowns.has(armor) and _near(lord.cooldowns[frenzy], 30.0), "광란: 다른 카드 재사용 0, 자기는 30초")
	# 「카드가 모두 차 있음」 (사냥막) · 재사용 −10%
	var ready := _logic([_unit(P, 0, _data("영주", 150, 20, 0, {"is_lord": true, "skills": [drain] as Array[SkillData]})), _unit(E, 0, _data("적", 100, 1, 0))])
	ready.bonuses = PackedStringArray(["cards_ready", "card_cd_10", "card_cd_10", "card_cd_10", "card_cd_10"])
	ready.start()
	_check(ready.card_block_reason(drain) == "" and is_equal_approx(ready.card_cooldown_cut(), 0.3), "사냥막: 시작부터 카드가 차 있음 · 재사용 감소는 최대 −30%")
	ready.use_card(drain)
	_check(_near(ready.get_lord().cooldowns[drain], 4.2), "재사용 6초 × 0.7 = 4.2초")
	var ambushed := _logic([_unit(P, 0, _data("영주", 150, 20, 0, {"is_lord": true, "skills": [drain] as Array[SkillData]})), _unit(E, 0, _data("적", 100, 1, 0))])
	ambushed.bonuses = PackedStringArray(["cards_ready"])
	ambushed.enemy_first = true
	ambushed.start()
	_check(ambushed.card_block_reason(drain) != "", "기습당한 전투엔 사냥막 보너스 없음")


func _test_cooldown() -> void:
	var skill := _skill({"cooldown_sec": 12.0, "reach": BattleTypes.Reach.RANGED})
	var buddy := _unit(P, 3, _data("리라", 100, 5, 0, {"skills": [skill] as Array[SkillData]}))
	var foe := _unit(E, 0, _data("적", 9999, 1, 0))
	var logic := _logic([buddy, foe])
	logic.start()
	_check(_near(buddy.cooldowns[skill], 6.0), "전투 시작 때 대기 절반 (12초 → 6초 남음)")
	var ready := _logic([_unit(P, 3, _data("리라", 100, 5, 0, {"skills": [skill] as Array[SkillData]})), _unit(E, 0, _data("적", 9999, 1, 0))])
	ready.bonuses = PackedStringArray(["companion_ready"])
	ready.start()
	_check(ready.units[0].cooldowns.is_empty(), "마력 발전소 밤 보너스: 대기 0으로 시작")
	_freeze(foe)
	logic.run_for(5.0)
	_check(logic.skill_block_reason(buddy, skill).ends_with("초"), "대기 중엔 기본 공격 (%s)" % logic.skill_block_reason(buddy, skill))
	logic.run_for(1.5)
	_check(buddy.cooldowns.has(skill) and buddy.cooldowns[skill] > 10.0, "대기가 끝나면 다음 박자에 바로 씀 → 다시 12초")


func _test_bleed() -> void:
	var me := _unit(P, 0, _data("나", 100, 1, 0))
	var foe := _unit(E, 0, _data("적", 200, 1, 0))
	var logic := _logic([me, foe])
	logic.start()
	for unit in logic.units:
		_freeze(unit)
	var bleed := _skill({"effect": BattleTypes.Effect.BLEED, "power": 0.5})
	logic.use_skill(me, bleed, foe)
	_check(foe.has_status(BattleTypes.Status.BLEED) and _near(foe.statuses[BattleTypes.Status.BLEED], 15.0), "출혈 기본 15초")
	var after_hit: int = foe.hp
	logic.run_for(3.0)
	_check(foe.hp == after_hit - 6, "3초마다 최대 HP 3%% (200 → 6, 방어 무시) (실제 %d)" % (after_hit - foe.hp))
	logic.run_for(12.0)
	_check(foe.hp == after_hit - 30 and not foe.has_status(BattleTypes.Status.BLEED), "15초 동안 5번 = 30 (실제 %d)" % (after_hit - foe.hp))


func _test_stun() -> void:
	var me := _unit(P, 0, _data("나", 100, 1, 0))
	var foe := _unit(E, 0, _data("적", 9999, 1, 0))
	var logic := _logic([me, foe])
	logic.start()
	_freeze(me)
	foe.beat_timer = 0.5
	logic.use_skill(me, _skill({"effect": BattleTypes.Effect.STUN}), foe)
	_check(_near(foe.statuses[BattleTypes.Status.STUN], 2.5), "기절 2.5초")
	logic.run_for(2.4)
	_check(me.hp == 100 and foe.has_status(BattleTypes.Status.STUN), "기절하는 동안 행동 없음 (박자 시계도 멈춤)")
	logic.run_for(0.8)
	_check(me.hp < 100, "풀리면 남은 박자대로 행동")
	var boss := _unit(E, 1, _data("보스", 9999, 1, 0, {"is_boss": true}))
	logic.units.append(boss)
	boss.beat_timer = 1.0
	logic.use_skill(me, _skill({"effect": BattleTypes.Effect.STUN}), boss)
	_check(not boss.has_status(BattleTypes.Status.STUN) and _near(boss.beat_timer, 3.0), "보스는 기절 대신 다음 행동 +2초")


func _test_weaken_and_two() -> void:
	var me := _unit(P, 0, _data("나", 100, 1, 0))
	var foe := _unit(E, 0, _data("적", 100, 20, 0))
	var logic := _logic([me, foe])
	logic.use_skill(me, _skill({"effect": BattleTypes.Effect.WEAKEN, "effect_seconds": 10.0}), foe)
	_check(_near(foe.statuses[BattleTypes.Status.WEAKEN], 10.0), "약화 10초 (옛 2턴 × 5)")
	logic.use_skill(foe, foe.data.basic_attack, me)
	_check(me.hp == 85, "약화: 공격력 × 0.75 → 15 (실제 %d)" % (100 - me.hp))
	var two := _skill({"power": 0.5})
	var effects: Array[SkillEffect] = [SkillEffect.make(BattleTypes.Effect.BLEED, 0, 15.0), SkillEffect.make(BattleTypes.Effect.WEAKEN, 0, 5.0)]
	two.effects = effects
	var foe2 := _unit(E, 1, _data("적2", 100, 1, 0))
	logic.units.append(foe2)
	logic.use_skill(me, two, foe2)
	_check(foe2.has_status(BattleTypes.Status.BLEED) and foe2.has_status(BattleTypes.Status.WEAKEN), "효과 2개 모두")


func _test_buffs() -> void:
	var me := _unit(P, 0, _data("나", 100, 20, 0))
	var foe := _unit(E, 0, _data("적", 500, 1, 5))
	var logic := _logic([me, foe])
	logic.use_skill(me, _skill({"power": 0.0, "effect": BattleTypes.Effect.VULNERABLE, "effect_value": 25, "effect_seconds": 10.0}), foe)
	logic.use_skill(me, me.data.basic_attack, foe)
	_check(foe.hp == 500 - roundi(15 * 1.25), "취약 +25%%: (20 − 5) × 1.25 (실제 %d)" % (500 - foe.hp))
	foe.remove_status(BattleTypes.Status.VULNERABLE)
	logic.use_skill(me, _skill({"power": 0.0, "effect": BattleTypes.Effect.ARMOR_BREAK, "effect_value": 4, "effect_seconds": 10.0}), foe)
	_check(logic.defense_of(foe) == 1, "방어 깨기 4: 방어 5 → 1")
	logic.use_skill(me, _skill({"target": BattleTypes.Target.SELF, "power": 0.0, "effect": BattleTypes.Effect.ATK_UP, "effect_value": 50, "effect_seconds": 10.0}))
	var before: int = foe.hp
	logic.use_skill(me, me.data.basic_attack, foe)
	_check(before - foe.hp == 29, "공격↑ 50%%: 30 − 1 = 29 (실제 %d)" % (before - foe.hp))
	logic.use_skill(me, _skill({"target": BattleTypes.Target.SELF, "power": 0.0, "effect": BattleTypes.Effect.DEF_UP, "effect_value": 3, "effect_seconds": 10.0}))
	_check(logic.defense_of(me) == 3 and _near(me.statuses[BattleTypes.Status.DEF_UP], 10.0), "방어↑ 3, 10초")
	for unit in logic.units:
		_freeze(unit)
	logic._started = true
	logic.run_for(10.0)
	_check(logic.defense_of(me) == 0 and not me.has_status(BattleTypes.Status.ATK_UP), "10초 뒤 풀림")


func _test_delay_haste() -> void:
	var lord := _unit(P, 1, _data("영주", 150, 10, 0, {"is_lord": true}))
	var pinch := _unit(P, 3, _data("핀치", 80, 5, 0))
	var lira := _unit(P, 4, _data("리라", 80, 5, 0))
	var foe := _unit(E, 0, _data("적", 500, 1, 0, {"beat": 3.0}))
	var logic := _logic([lord, pinch, lira, foe])
	logic.start()
	foe.beat_timer = 1.0
	logic.use_skill(lord, _skill({"reach": BattleTypes.Reach.RANGED, "effect": BattleTypes.Effect.DELAY, "effect_value": 1}), foe)
	_check(_near(foe.beat_timer, 4.0), "지연: 다음 행동 +1박자 (적 3초)")
	lira.beat_timer = 1.8
	var command := _skill({"target": BattleTypes.Target.ALLY_ONE, "power": 0.0, "effect": BattleTypes.Effect.HASTE})
	logic.use_skill(pinch, command, lira)
	_check(lira.beat_timer == 0.0 and _near(lira.haste_cd, 6.0), "작전 지시: 그 동료 박자 시계 즉시 0")
	lira.beat_timer = 1.8
	logic.use_skill(pinch, command, lira)
	_check(_near(lira.beat_timer, 1.8), "같은 동료는 6초에 한 번만")
	# 행동력 대출 (실제 데이터): 영주 카드 재사용 −4초, 핀치는 4초 쉼
	var loan: SkillData = load("res://data/skills/ap_loan.tres")
	var card := _skill({"cooldown_sec": 10.0})
	lord.cooldowns[card] = 7.0
	pinch.beat_timer = 0.0
	logic.use_skill(pinch, loan, lord)
	_check(_near(lord.cooldowns[card], 3.0), "행동력 대출: 영주 카드 재사용 −4초 (7 → 3)")
	_check(_near(pinch.beat_timer, 4.0), "핀치는 4초 동안 행동 안 함 (이자)")
	_check(logic.get_skill_targets(pinch, loan) == [lord, lira], "대출은 다른 아군에게만")


func _test_taunt_regen_pierce() -> void:
	var volk := _unit(P, 0, _data("볼크", 200, 5, 0))
	var lord := _unit(P, 1, _data("영주", 200, 5, 0, {"is_lord": true}))
	var foe := _unit(E, 0, _data("적", 100, 10, 10))
	var logic := _logic([volk, lord, foe])
	logic.use_skill(volk, _skill({"target": BattleTypes.Target.SELF, "power": 0.0, "effect": BattleTypes.Effect.TAUNT}), volk)
	_check(_near(volk.statuses[BattleTypes.Status.TAUNT], 5.0) and logic.get_skill_targets(foe, foe.data.basic_attack) == [volk], "도발 5초: 적은 볼크만")
	volk.hp = 100
	logic.use_skill(volk, _skill({"target": BattleTypes.Target.SELF, "power": 0.0, "effect": BattleTypes.Effect.REGEN, "effect_value": 5, "effect_seconds": 15.0}))
	for unit in logic.units:
		_freeze(unit)
	logic._started = true
	logic.run_for(3.0)
	_check(volk.hp == 110, "재생: 3초마다 최대 HP 5%% (실제 +%d)" % (volk.hp - 100))
	var pierce := _skill({"effect": BattleTypes.Effect.PIERCE, "effect_value": 50})
	lord.data.attack = 20
	logic.use_skill(lord, pierce, foe)
	_check(foe.hp == 85, "관통 50%%: 20 − 10 × 0.5 = 15 (실제 %d)" % (100 - foe.hp))


func _test_charm() -> void:
	var lord := _unit(P, 0, _data("영주", 200, 10, 0, {"is_lord": true}))
	var foe := _unit(E, 0, _data("적", 100, 10, 0))
	var foe2 := _unit(E, 1, _data("적2", 100, 10, 0))
	var boss := _unit(E, 2, _data("보스", 100, 10, 0, {"is_boss": true}))
	var logic := _logic([lord, foe, foe2, boss])
	var charm := _skill({"power": 0.0, "reach": BattleTypes.Reach.RANGED, "effect": BattleTypes.Effect.CHARM})
	_check(not logic.get_skill_targets(lord, charm).has(boss), "보스는 매혹 대상이 아님")
	logic.use_skill(lord, charm, foe)
	_check(_near(foe.statuses[BattleTypes.Status.CHARM], 4.0), "매혹 4초")
	logic.start()
	_freeze(lord)
	_freeze(foe2)
	_freeze(boss)
	foe.beat_timer = 0.05
	logic.step()
	_check(lord.hp == 200 and (foe2.hp < 100 or boss.hp < 100), "매혹된 적은 제 편을 기본 공격")


func _test_evade_and_cover() -> void:
	var volk := _unit(P, 0, _data("볼크", 200, 5, 0))
	var lord := _unit(P, 1, _data("영주", 200, 5, 0, {"is_lord": true}))
	var foe := _unit(E, 0, _data("적", 100, 30, 0))
	var logic := _logic([volk, lord, foe])
	logic.use_skill(lord, _skill({"target": BattleTypes.Target.SELF, "power": 0.0, "effect": BattleTypes.Effect.EVADE}))
	logic.use_skill(foe, foe.data.basic_attack, lord)
	_check(lord.hp == 200 and lord.evade_charges == 0, "회피: 다음 공격 1번 무효")
	logic.use_skill(volk, _skill({"target": BattleTypes.Target.ALLY_ONE, "power": 0.0, "effect": BattleTypes.Effect.COVER, "effect_seconds": 5.0}), lord)
	logic.use_skill(foe, foe.data.basic_attack, lord)
	_check(lord.hp == 200 and volk.hp == 170, "수호: 볼크가 대신 맞음")
	for unit in logic.units:
		_freeze(unit)
	logic._started = true
	logic.run_for(5.0)
	logic.use_skill(foe, foe.data.basic_attack, lord)
	_check(lord.hp == 170 and volk.covering == null, "5초 뒤 수호가 풀림")


func _test_long_fight() -> void:
	var me := _unit(P, 0, _data("나", 99999, 1, 0))
	var foe := _unit(E, 0, _data("적", 99999, 20, 0))
	var logic := _logic([me, foe])
	logic.run_for(44.9)
	_check(logic.extra_minutes == 0 and logic.enrage_bonus() == 0.0, "45초 전엔 압박 없음")
	logic.run_for(0.2)
	_check(logic.extra_minutes == 10 and logic.is_dawn(), "45초: 동이 터온다 (밤 +10분)")
	logic.run_for(15.0)
	_check(logic.extra_minutes == 20, "15초마다 +10분 (60초: +20분)")
	logic.run_for(10.0)
	_check(is_equal_approx(logic.enrage_bonus(), 0.15), "70초: 광폭화 +15%")
	logic.run_for(10.0)
	_check(is_equal_approx(logic.enrage_bonus(), 0.30), "80초: +30% (10초마다 누적)")
	var before: int = me.hp
	logic.use_skill(foe, foe.data.basic_attack, me)
	_check(before - me.hp == 26, "광폭화 적 공격 20 × 1.3 = 26 (실제 %d)" % (before - me.hp))
	foe.data.reward_exp = 100
	foe.hp = 0
	foe.leave_field()
	_check(logic.get_reward_exp() == 80, "70초 뒤 이기면 경험치 −20%")
	_check(logic.time_text() == "1:20", "전투 시간 표시 1:20 (%s)" % logic.time_text())


## 적 하나 경험치 = reward_exp × (1 + 0.1 × (레벨 − 1)), 반올림. 그 뒤 쓰러진 동료 절반 · 70초 뒤 −20%는 새 값에 곱함
func _test_enemy_exp_level() -> void:
	var real: BattleRules = load("res://data/battle/rules.tres")
	_check(is_equal_approx(real.enemy_exp_per_level, 0.1), "rules.tres enemy_exp_per_level = 0.1")
	var wolf: UnitData = _enemy("wolf")
	var got: Array[int] = []
	for lv: int in [1, 3, 5, 10]:
		got.append(BattleLogic.scale_enemy(wolf, lv, real).reward_exp)
	_check(got == [8, 10, 11, 15], "늑대 8 → Lv1 8 · Lv3 10 · Lv5 11 · Lv10 15 (%s)" % str(got))
	_check(BattleLogic.scale_enemy(_enemy("wolf_alpha"), 5, real).reward_exp == 28, "늑대 우두머리 20 → Lv5 28")
	var fight := func(seconds: float) -> BattleLogic:
		var me := _unit(P, 0, _data("나", 99999, 1, 0, {"is_lord": true}))
		var pal := _unit(P, 1, _data("동료", 100, 1, 0))
		var foe := _unit(E, 0, BattleLogic.scale_enemy(wolf, 5, _rules()))
		var logic := _logic([me, pal, foe])
		for unit: BattleUnit in [me, pal, foe]:  # 시간만 흐르게
			_freeze(unit)
		logic.run_for(seconds)
		pal.hp = 0
		foe.hp = 0
		foe.leave_field()
		return logic
	var quick: BattleLogic = fight.call(1.0)
	var pal_unit: BattleUnit = quick.units[1]
	_check(quick.get_reward_exp() == 11 and quick.exp_for(quick.units[0]) == 11, "Lv5 늑대 하나를 이기면 경험치 11 (%d)" % quick.get_reward_exp())
	_check(quick.exp_for(pal_unit) == 5, "쓰러진 동료는 절반 (11 → 5)")
	var slow: BattleLogic = fight.call(71.0)
	_check(slow.get_reward_exp() == 8, "70초 뒤 이기면 11 × 0.8 → 8 (%d)" % slow.get_reward_exp())
	var lv1 := _logic([_unit(P, 0, _data("나", 99999, 1, 0)), _unit(E, 0, BattleLogic.scale_enemy(wolf, 1, _rules()))])
	lv1.units[1].hp = 0
	lv1.units[1].leave_field()
	_check(lv1.get_reward_exp() == 8, "Lv1 늑대는 그대로 8")


func _test_subdue_items() -> void:
	var lord := _unit(P, 0, _data("영주", 200, 10, 0, {"is_lord": true}))
	var volk := _unit(P, 1, _data("볼크", 200, 10, 0))
	var bandit := _unit(E, 0, _data("도적", 100, 10, 0, {"humanoid": true}))
	var wolf := _unit(E, 1, _data("늑대", 100, 10, 0))
	var logic := _logic([lord, volk, bandit, wolf])
	_check(logic.get_subdue_targets().is_empty(), "HP가 많으면 제압 손 아이콘 없음")
	bandit.hp = 20
	wolf.hp = 10
	_check(logic.get_subdue_targets() == [bandit], "인간형 HP 20% 이하만 (늑대는 안 됨)")
	_check(logic.subdue(bandit) and bandit.subdued and not bandit.is_active(), "제압 (재사용 없음)")
	var potion: ItemData = load("res://data/items/potion_small.tres")
	logic.add_item(potion, 2)
	volk.hp = 100
	_check(logic.use_item(potion) and volk.hp == 140, "아이템: 대상을 안 주면 가장 다친 아군")
	_check(logic.item_block_reason(potion).ends_with("초") and not logic.use_item(potion), "아이템끼리 재사용 5초")
	logic.start()
	for unit in logic.units:
		_freeze(unit)
	logic.run_for(5.0)
	_check(logic.item_block_reason(potion) == "", "5초 뒤 다시")
	_check(not logic.has_method("flee") and not logic.has_method("can_flee"), "도망 없음 (C-051)")


func _test_lord_death() -> void:
	var lord := _unit(P, 0, _data("영주", 10, 1, 0, {"is_lord": true}))
	var volk := _unit(P, 1, _data("볼크", 10, 1, 0))
	var foe := _unit(E, 0, _data("적", 500, 50, 0))
	var logic := _logic([lord, volk, foe])
	logic.use_skill(foe, foe.data.basic_attack, volk)
	_check(logic.get_result() == BattleLogic.Result.ONGOING and logic.get_injured_companions() == [volk], "동료가 쓰러지면 부상 (전투 계속)")
	logic.use_skill(foe, foe.data.basic_attack, lord)
	_check(logic.get_result() == BattleLogic.Result.DEFEAT, "영주가 쓰러지면 즉시 패배")
	var coffin := _logic([_unit(P, 0, _data("영주", 10, 1, 0, {"is_lord": true})), _unit(E, 0, _data("적", 500, 50, 0))])
	coffin.edicts = {"undying_coffin": 30.0}
	coffin.use_skill(coffin.units[1], coffin.units[1].data.basic_attack, coffin.units[0])
	_check(coffin.units[0].hp == 3 and coffin.coffin_used, "불사의 관: 한 번 HP 30%%로 일어남 (HP %d)" % coffin.units[0].hp)


func _test_cast() -> void:
	var volk := _unit(P, 0, _data("볼크", 300, 5, 0, {"job": "warrior"}))
	var lord := _unit(P, 1, _data("영주", 300, 5, 0, {"is_lord": true}))
	var lira := _unit(P, 3, _data("리라", 80, 5, 0))
	var archer := _unit(E, 3, _enemy("bandit_archer"))
	var wall := _unit(E, 0, _data("앞줄 적", 9999, 1, 0))
	var logic := _logic([volk, lord, lira, archer, wall])
	logic.start()
	_freeze(volk)
	_freeze(lord)
	_freeze(lira)
	_freeze(wall)
	archer.beat_timer = 0.05
	logic.step()
	var shot: SkillData = archer.data.skills[0]
	_check(archer.cast_skill == shot and _near(archer.cast_left, 2.0) and archer.cast_target == lira, "도적 궁수: 조준 사격 예고 바 2초 → 리라 (%s)" % logic.cast_target_text(archer))
	_check(logic.get_threat_count(lira) == 1 and not logic.lord_targeted(), "리라를 노리는 예고 1 · 영주는 아님")
	logic.run_for(1.9)
	_check(lira.hp == 80, "예고 중엔 아직 안 맞음")
	logic.run_for(0.2)
	_check(lira.hp < 80 and not archer.is_casting(), "예고 바가 차면 쏨")
	_check(_near(archer.beat_timer, 3.0 * 2 - 2.0 - 0.1), "그 뒤 남은 시간 = 박자 3 × 무게 2 − 예고 2 (실제 %.1f)" % archer.beat_timer)
	# 대상이 쓰러지면 쏠 때 다시 고름
	archer.beat_timer = 0.05
	logic.step()
	var first: BattleUnit = archer.cast_target
	first.hp = 0
	first.leave_field()
	var others: Array = [volk, lord, lira].filter(func(u: BattleUnit) -> bool: return u != first)
	var hp_before: Array = others.map(func(u: BattleUnit) -> int: return u.hp)
	logic.run_for(2.1)
	_check(others.map(func(u: BattleUnit) -> int: return u.hp) != hp_before, "예고한 대상이 쓰러지면 다른 대상을 고름")
	# 끊기: 기절 → 스킬 취소, 대기만 감
	archer.beat_timer = 0.05
	logic.step()
	_check(archer.is_casting(), "다시 예고")
	logic.use_skill(volk, _skill({"reach": BattleTypes.Reach.RANGED, "power": 0.1, "effect": BattleTypes.Effect.STUN}), archer)
	_check(not archer.is_casting() and archer.has_status(BattleTypes.Status.STUN), "예고 중 기절 → 스킬 취소")
	# 보스: 끊기지 않고 예고 +2초
	var boss := _unit(E, 1, _data("보스", 9999, 10, 0, {"is_boss": true, "beat": 2.0}))
	boss.cast_skill = shot
	boss.cast_target = lord
	boss.cast_left = 1.0
	boss.cast_total = 2.5
	logic.units.append(boss)
	_check(logic.lord_targeted(), "예고 바가 영주를 노림 (영주 초상화 깜빡임)")
	logic.use_skill(volk, _skill({"reach": BattleTypes.Reach.RANGED, "power": 0.1, "effect": BattleTypes.Effect.STUN}), boss)
	_check(boss.is_casting() and _near(boss.cast_left, 3.0), "보스는 끊기지 않고 예고 바 +2초")
	# 실제 데이터: 예고는 무게 2 이상만
	var bandit := _unit(E, 0, _enemy("bandit"))
	var l2 := _logic([_unit(P, 0, _data("나", 300, 1, 0)), bandit])
	l2.start()
	_freeze(l2.units[0])
	bandit.beat_timer = 0.05
	l2.step()
	_check(not bandit.is_casting() and l2.units[0].hp < 300, "도적 「더러운 칼질」(무게 1)은 예고 없이 바로")


func _test_companion_ai() -> void:
	var volk_data := _data("볼크", 200, 10, 0, {"job": "warrior"})
	var stun: SkillData = load("res://data/skills/hammer_stun.tres")
	var guard: SkillData = load("res://data/skills/guard_ally.tres")
	volk_data.skills = [guard, stun] as Array[SkillData]
	var volk := _unit(P, 0, volk_data)
	var lord := _unit(P, 1, _data("영주", 200, 10, 0, {"is_lord": true}))
	var wolf := _unit(E, 0, _data("늑대", 300, 10, 0))
	var archer := _unit(E, 1, _data("궁수", 300, 10, 0))
	var logic := _logic([volk, lord, wolf, archer])
	var action: Dictionary = logic._companion_choose(volk)
	_check(action.skill == volk.data.basic_attack, "조건이 안 맞으면 기본 공격 (수호: 영주 HP 60%%↓ · 망치: 예고 중인 적)")
	archer.cast_skill = load("res://data/skills/bandit_aimed_shot.tres")
	archer.cast_target = lord
	archer.cast_left = 2.0
	action = logic._companion_choose(volk)
	_check(action.skill == stun and action.target == archer, "enemy_casting: 예고 바를 띄운 적을 망치로 끊으러 감")
	lord.hp = 100
	action = logic._companion_choose(volk)
	_check(action.skill == guard and action.target == lord, "lord_hp_below 60: 수호가 먼저 (칸 순서)")
	volk.cooldowns[guard] = 5.0
	volk.cooldowns[stun] = 5.0
	volk.stance = BattleTypes.Stance.PROTECT
	volk.hp = 70
	action = logic._companion_choose(volk)
	_check(action.skill == null, "보호 성향 HP 40% 이하: 웅크림")
	volk.crouched_last = true
	action = logic._companion_choose(volk)
	_check(action.skill == volk.data.basic_attack, "웅크림 다음엔 공격 (번갈아)")
	volk.stance = BattleTypes.Stance.AGGRESSIVE
	volk.crouched_last = false
	wolf.hp = 50
	_check(logic._companion_pick_target(volk, [wolf, archer] as Array[BattleUnit]) == wolf, "공격 성향: HP가 가장 적은 적")
	volk.stance = BattleTypes.Stance.BALANCED
	_check(logic._companion_pick_target(volk, [wolf, archer] as Array[BattleUnit]) == archer, "균형: 영주를 노리는 적 먼저")
	# lord_targeted 조건 (새 조건)
	var cover := _skill({"target": BattleTypes.Target.ALLY_ONE, "power": 0.0, "ai_condition": BattleTypes.AiCondition.LORD_TARGETED, "effect": BattleTypes.Effect.COVER})
	_check(logic._companion_skill_target(volk, cover) == lord, "lord_targeted: 예고 바가 영주를 노리면 영주를 지킴")
	archer.cancel_cast()
	_check(logic._companion_skill_target(volk, cover) == null, "예고가 없으면 안 씀")


func _test_focus() -> void:
	var lord := _unit(P, 0, _data("영주", 200, 10, 0, {"is_lord": true}))
	var volk := _unit(P, 1, _data("볼크", 200, 10, 0))
	var weak := _unit(E, 0, _data("약한 적", 50, 1, 0))
	var strong := _unit(E, 1, _data("센 적", 300, 1, 0))
	var logic := _logic([lord, volk, weak, strong])
	_check(logic._lord_pick_target([weak, strong] as Array[BattleUnit]) == weak, "표시가 없으면 HP가 가장 적은 적")
	logic.set_focus(strong)
	_check(logic.focus_target == strong and logic._lord_pick_target([weak, strong] as Array[BattleUnit]) == strong, "표적: 영주 기본 공격도 그 적")
	_check(logic._companion_pick_target(volk, [weak, strong] as Array[BattleUnit]) == strong, "동료도 그 적")
	logic.set_focus(strong)
	_check(logic.focus_target == null, "같은 적을 다시 고르면 끔")
	logic.set_focus(weak)
	logic.use_skill(lord, _skill({"power": 99.0}), weak)
	_check(logic.focus_target == null, "그 적이 쓰러지면 표시가 사라짐")


func _test_lord_auto() -> void:
	var drain: SkillData = load("res://data/skills/drain_slash.tres")
	var armor: SkillData = load("res://data/skills/blood_armor.tres")
	var storm: SkillData = load("res://data/skills/blood_storm.tres")
	var lord_data := _data("영주", 200, 20, 0, {"is_lord": true, "skills": [drain, armor, storm] as Array[SkillData]})
	var lord := _unit(P, 0, lord_data)
	var foe := _unit(E, 0, _data("적", 9999, 1, 0))
	var archer := _unit(E, 3, _data("궁수", 9999, 1, 0))
	var logic := _logic([lord, foe, archer])
	_check(logic.lord_auto_choice() == drain, "HP 70% 초과: 배율이 가장 높은 피해 카드 (흡혈 베기 1.4)")
	lord.cooldowns[drain] = 3.0
	_check(logic.lord_auto_choice() == storm, "흡혈 베기가 재사용 중이면 피의 폭풍 (0.9)")
	var costly := _skill({"power": 3.0, "cost_type": BattleTypes.Cost.HP_PCT, "cost": 30, "reach": BattleTypes.Reach.RANGED})
	lord.data.skills = [drain, armor, storm, costly] as Array[SkillData]
	lord.hp = 150
	_check(logic.lord_auto_choice() == storm, "쓴 뒤 HP 50% 아래로 떨어지는 카드는 안 씀 (배율 3.0, HP 30%)")
	lord.cooldowns.erase(drain)
	lord.hp = 120
	_check(logic.lord_auto_choice() == drain, "HP 50~70%: 흡혈 카드")
	lord.hp = 90
	_check(logic.lord_auto_choice() == drain, "HP 50% 미만: HP 안 쓰는 흡혈 카드만")
	archer.cast_skill = load("res://data/skills/bandit_aimed_shot.tres")
	archer.cast_target = lord
	archer.cast_left = 2.0
	_check(logic.lord_auto_choice() == armor, "50% 미만 + 영주를 노리는 예고 바 → 피의 갑옷")
	var bandit := _unit(E, 1, _data("도적", 100, 1, 0, {"humanoid": true}))
	logic.units.append(bandit)
	bandit.hp = 10
	logic.auto_lord = true
	logic.start()
	for unit in logic.units:
		_freeze(unit)
	logic.step()
	_check(not logic.auto_lord and logic.auto_stop_reason == "제압할 수 있습니다", "제압할 수 있는 적이 생기면 자동이 꺼짐")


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
	logic2.start()
	_check(wolf.status_value(BattleTypes.Status.ATK_UP) == 15 and sigil.has_status(BattleTypes.Status.ATK_UP), "인장의 명령: 전투 시작 시 모든 늑대 공격력 +15%")
	logic2.use_skill(wolf, wolf.data.basic_attack, me2)
	var expect: int = roundi(wolf.data.attack * 1.15 * 1.1)
	_check(me2.hp == 500 - expect, "늑대: 공격력 × 1.15 × 1.1 = %d (실제 %d)" % [expect, 500 - me2.hp])
	for unit in logic2.units:
		_freeze(unit)
	logic2.run_for(60.0)
	_check(wolf.has_status(BattleTypes.Status.ATK_UP), "전투 내내 유지")


func _test_runaway() -> void:
	var me := _unit(P, 0, _data("나", 500, 1, 0))
	var accountant := _unit(E, 3, _enemy("bandit_accountant"))
	var bandit := _unit(E, 0, _enemy("bandit"))
	var logic := _logic([me, accountant, bandit])
	logic.start()
	_freeze(me)
	_freeze(bandit)
	accountant.beat_timer = 0.05
	logic.step()
	_check(accountant.crouching and me.hp == 500, "도망 AI: 싸우지 않고 웅크림만")
	accountant.hp = accountant.data.max_hp / 2
	logic.step()
	_check(accountant.flee_left > 3.8 and accountant.is_active() and logic.will_flee(accountant), "HP 50%%: 「도망칠 셈이다!」 바 4초")
	logic.run_for(3.0)
	_check(accountant.is_active(), "바가 차기 전엔 아직 있음 (제압할 기회)")
	logic.run_for(1.1)
	_check(accountant.escaped and not accountant.is_active(), "4초 뒤 도망")
	bandit.hp = 0
	bandit.leave_field()
	_check(logic.get_result() == BattleLogic.Result.VICTORY, "도망친 적은 남은 적으로 안 셈")
	_check(logic.get_reward_blood() == bandit.data.reward_blood and logic.get_escaped_enemies() == [accountant], "도망친 적은 전리품 없음 (도적 것만)")
	# 바가 차는 사이에 제압
	var lord := _unit(P, 0, _data("영주", 500, 1, 0, {"is_lord": true}))
	var acc2 := _unit(E, 3, _enemy("bandit_accountant"))
	var l2 := _logic([lord, acc2])
	l2.start()
	_freeze(lord)
	acc2.hp = 15
	l2.step()
	_check(l2.subdue(acc2) and acc2.subdued and not acc2.escaped, "「도망칠 셈이다!」 바 동안 제압 → 붙잡음 (핀치 영입)")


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
	var picked: Dictionary = {}
	for i in 20:
		picked[logic._ai_pick_target(bandit, BattleTypes.Ai.FRONT, [volk, lord] as Array[BattleUnit], bandit.data.basic_attack)] = true
	_check(not picked.has(volk), "인간형 근접: 반격 패시브가 있는 앞줄 볼크는 피함")
	_check(logic._ai_pick_target(archer, BattleTypes.Ai.BACK, [volk, lord, lira] as Array[BattleUnit], archer.data.basic_attack) == lira, "back AI: 뒷줄 리라")
	lord.add_status(BattleTypes.Status.VULNERABLE, 10.0, 25)
	_check(logic._ai_pick_target(archer, BattleTypes.Ai.BACK, [volk, lord, lira] as Array[BattleUnit], archer.data.basic_attack) == lira, "사냥감 표시가 없는 적은 취약 대상에 안 몰림")
	var fang := _unit(E, 1, _enemy("ash_fang"))
	_check(logic._ai_pick_target(fang, BattleTypes.Ai.WEAKEST, [volk, lord] as Array[BattleUnit], fang.data.basic_attack) == lord, "사냥감 표시를 쓰는 적은 취약 대상을 먼저 노림")
	bandit.hp = roundi(bandit.data.max_hp * 0.3)
	var action: Dictionary = logic._ai_choose(bandit)
	_check(action.skill == null, "인간형 HP 30% 이하: 웅크림")
	bandit.crouched_last = true
	action = logic._ai_choose(bandit)
	_check(action.skill != null, "웅크림 다음엔 공격 (번갈아)")


func _test_ash_fang() -> void:
	var fang_data: UnitData = _enemy("ash_fang")
	var lord := _unit(P, 0, _data("영주", 300, 30, 0, {"is_lord": true}))
	var volk := _unit(P, 1, _data("볼크", 300, 10, 0))
	var fang := _unit(E, 1, fang_data)
	var wolf_a := _unit(E, 0, _enemy("wolf"))
	var wolf_b := _unit(E, 2, _enemy("wolf"))
	var logic := _logic([lord, volk, fang, wolf_a, wolf_b])
	logic.start()
	logic.use_skill(lord, _skill({"effect": BattleTypes.Effect.BLEED}), fang)
	_check(not fang.has_status(BattleTypes.Status.BLEED), "잿빛 털: 출혈 면역")
	_check(is_equal_approx(fang_data.beat, 2.0), "보스 박자 2초")
	var howl: SkillData = fang_data.skills[2]
	_check(howl.get_effect(BattleTypes.Effect.SUMMON).summon_unit != null and is_equal_approx(howl.cooldown_sec, 18.0), "하울링: 늑대 연결 · 18초마다")
	wolf_a.hp = 0
	wolf_a.leave_field()
	var action: Dictionary = logic._ai_choose(fang)
	_check(action.skill == howl, "늑대가 3마리 미만이면 하울링 먼저")
	_check(howl.weight >= 2, "하울링은 예고 (무게 2)")
	logic._perform(fang, howl, fang)
	var wolves: int = logic.units.filter(func(u: BattleUnit) -> bool: return u.is_active() and u.data.id == "wolf").size()
	_check(wolves == 2, "늑대 1 + 1 부름 (실제 %d)" % wolves)
	_check(not fang.phase_active, "아직 페이즈 1")
	fang.hp = fang.data.max_hp / 2 + 1
	logic.use_skill(lord, lord.data.basic_attack, fang)
	_check(fang.phase_active and fang.get_passives().size() == 3, "HP 50%% 이하: 굶주림 추가 (HP %d)" % fang.hp)
	volk.add_status(BattleTypes.Status.BLEED, 15.0)
	fang.hp = 100
	var volk_before: int = volk.hp
	logic.use_skill(fang, fang.data.basic_attack, volk)
	var dealt: int = volk_before - volk.hp
	_check(fang.hp == 100 + floori(dealt * 0.3), "굶주림: 출혈 걸린 대상 %d 피해의 30%% 흡혈 (실제 %d)" % [dealt, fang.hp - 100])
	var multi := _logic([_unit(P, 0, _data("방어3", 500, 1, 3)), _unit(E, 0, fang_data)])
	var target: BattleUnit = multi.units[0]
	multi.use_skill(multi.units[1], fang_data.skills[1], target)
	var per_hit: int = roundi(fang_data.attack * 0.6 - 3)
	_check(target.hp == 500 - per_hit * 3, "물어뜯기 연타: (공격 × 0.6 − 방어 3) × 3번 = %d (실제 %d)" % [per_hit * 3, 500 - target.hp])
	# 고유 광폭화: 150초부터 10초마다 늑대 1마리 (기본 광폭화 대신)
	var enrage := _logic([_unit(P, 0, _data("나", 99999, 1, 0)), _unit(E, 1, fang_data)])
	enrage.start()
	for unit in enrage.units:
		_freeze(unit)
	enrage.run_for(149.0)
	_check(enrage.units.size() == 2 and enrage.enrage_bonus() == 0.0, "150초 전엔 없음 · 기본 광폭화도 없음")
	enrage.run_for(1.1)
	_check(enrage.units.size() == 3, "150초: 늑대 1마리")
	enrage.run_for(10.0)
	_check(enrage.units.size() == 4, "160초: 또 1마리")


func _test_waves() -> void:
	var lord := _unit(P, 0, _data("영주", 500, 100, 0, {"is_lord": true}))
	var foe := _unit(E, 0, _data("1웨이브", 50, 1, 0))
	var logic := _logic([lord, foe])
	var second: Array[UnitData] = [_data("2웨이브 A", 50, 1, 0), _data("2웨이브 B", 50, 1, 0)]
	logic.add_wave(second, PackedInt32Array([0, 1]))
	logic.start()
	lord.hp = 300
	foe.hp = 0
	foe.leave_field()
	logic.step()
	_check(logic.get_result() == BattleLogic.Result.ONGOING and _near(logic.wave_break_left, 5.0), "웨이브를 다 쓰러뜨리면 숨 고르기 5초 (승리 아님)")
	logic.run_for(4.8)
	_check(logic.wave_index == 0 and lord.hp == 300, "숨 고르기 동안 적 없음, HP 그대로")
	logic.run_for(0.3)
	_check(logic.wave_index == 1 and logic.units.filter(func(u: BattleUnit) -> bool: return u.team == E and u.is_active()).size() == 2, "다음 웨이브가 걸어 들어옴")
	logic.run_to_end()
	_check(logic.get_result() == BattleLogic.Result.VICTORY and logic.get_defeated_enemies().size() == 3, "마지막 웨이브까지 쓰러뜨리면 승리 (적 3명 모두 셈)")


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
		"잿빛 송곳니전 영주 4레벨: HP 186, 공격 26, 방어 4 (실제 %d/%d/%d)" % [lord.max_hp, lord.attack, lord.defense])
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

	# 배우기·칸 (skill-cards.md 6장: 동료가 배운 스킬 칸 1)
	_check(run.learn("blacksmith", "hammer_stun"), "볼크 스킬 1개 배움")
	_check(not run.learn("blacksmith", "provoke"), "칸 1개가 차면 그냥은 못 배움")
	_check(run.learn("blacksmith", "provoke", "hammer_stun") and run.cards_of("blacksmith") == ["provoke"], "하나 잊고 배우기")
	var logic2 := BattleLogic.from_encounter(run.current_encounter(), run)
	var volk: BattleUnit = null
	for unit in logic2.units:
		if unit.data.id == "blacksmith":
			volk = unit
	_check(volk.get_skills().size() == 2, "전투에 배운 스킬이 붙음 (수호 + 1)")

	# HP 이어짐·부상
	logic2.get_lord().hp = 50
	volk.hp = 0
	run.record_battle(logic2)
	_check(run.battle_index == 1 and not run.is_night_over(), "다음 전투로")
	var logic3 := BattleLogic.from_encounter(run.current_encounter(), run)
	_check(logic3.get_lord().hp == 50 and logic3.units.size() == 3, "영주 HP 50 이어짐, 부상한 볼크는 이번 밤 빠짐 (영주 + 늑대 2)")
	run.night_wins = 1  # 전투를 실제로 돌리지 않아서 이긴 셈 치기 (이긴 전투가 없으면 보상 0)
	run.record_battle(logic3)
	_check(run.is_night_over() and run.picks_left == 1, "밤 전투 끝 → 귀환 보상 1번")
	var gold_before: int = run.gold
	run.skip_edict()
	_check(run.gold == gold_before + 20 and run.picks_left == 0, "건너뛰기: 금화 +20")
	run.finish_return()
	var logic4 := BattleLogic.from_encounter(run.current_encounter(), run)
	_check(run.current_day() == 2 and logic4.get_lord().hp == logic4.get_lord().data.max_hp and logic4.units.size() == 4, "2일 밤: HP 가득, 볼크 복귀")

	# 저장 왕복 (JSON)
	run.blood = 37
	var text: String = JSON.stringify(run.to_dict())
	var loaded := RunState.from_dict(run.plan, JSON.parse_string(text))
	_check(loaded.current_day() == 2 and loaded.cards_of("blacksmith") == run.cards_of("blacksmith") and loaded.blood == 37, "저장 → 불러오기 (JSON)")


## 1~8일 밤을 자동 전투 + 첫 칙령 고르기로 끝까지 진행 (런이 막히지 않는지)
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
		_auto_fight(logic)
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
				var offer: Array[Dictionary] = run.make_spoils_offer()
				if offer.is_empty():
					run.skip_edict()
					continue
				var entry: String = offer[0].entry
				var target: String = ""
				if run.spoil_needs_target(entry):
					target = run.refine_targets()[0] if offer[0].kind == "refine" else run.burn_targets(offer[0])[0]
				if run.pick_spoil(entry, target):
					picks += 1
				else:
					run.skip_edict()
			run.finish_return()
	_check(run.is_finished() and nights == 7, "7밤 모두 진행 (패배 후 재시도 %d번, 피 %d)" % [lost, run.blood])
	_check(picks == 8 and run.edicts.size() <= run.edict_slots() and run.edict_set.drawer.size() <= run.drawer_slots(), "전리품 8번 (보스 밤 2번) 모두 고름, 칸 · 서랍을 넘지 않음 (실제 %d번, 장착 %d · 서랍 %d)" % [picks, run.edicts.size(), run.edict_set.drawer.size()])


## 칙령 전투 칸 · 영지 칸 (C-297): 칸 수 · 쪽 · 「둘 다」 · 거울 · 옛 저장
func _test_edict_sides() -> void:
	var B := CardData.Slot.BATTLE
	var H := CardData.Slot.HOME
	var all: Array[CardData] = RunState.all_edicts()
	var count: Callable = func(side: CardData.Slot) -> int: return all.filter(func(c: CardData) -> bool: return c.side == side).size()
	_check(count.call(B) == 20 and count.call(H) == 15 and count.call(CardData.Slot.EITHER) == 5, "전투 20 · 영지 15 · 둘 다 5장")
	var run := _new_run()
	var got: Array = []
	for total: int in [3, 4, 5, 6]:
		run.plan = run.plan.duplicate()
		run.plan.edict_slots_base = total
		got.append([run.edict_slots_of(B), run.edict_slots_of(H)])
	_check(got == [[2, 1], [2, 2], [3, 2], [3, 3]], "총 3 ~ 6칸 → 전투 · 영지 (%s)" % [got])
	run.plan.edict_slots_base = 3
	# 얻기: 제 쪽 빈 칸 → 서랍. 「둘 다」는 전투 먼저
	for id: String in ["golden_ledger", "stone_roads", "mirror_edict", "busy_hands", "forge_ember"]:
		run.edict_offer = PackedStringArray(["edict:" + id])
		run.picks_left = 1
		run.pick_spoil("edict:" + id)
	_check(run.edict_set.battle == ["golden_ledger", "mirror_edict"] and run.edict_set.home == ["stone_roads"] and run.edict_set.drawer == ["busy_hands", "forge_ember"],
		"제 쪽 빈 칸 → 없으면 서랍 (전투 %s · 영지 %s · 서랍 %s)" % [run.edict_set.battle, run.edict_set.home, run.edict_set.drawer])
	_check(run.edict_count_text() == "전투 2/2 · 영지 1/1 · 서랍 2/4", "칸 수 한 줄 (%s)" % run.edict_count_text())
	_check(not run.equip_edict("busy_hands", "golden_ledger") and not run.equip_edict("busy_hands", "", B) and run.equip_edict("busy_hands", "stone_roads"), "같은 쪽 칙령과만 바뀜")
	# 거울은 그 쪽의 왼쪽만 · 「둘 다」는 놓은 쪽만
	_check(run.edict_set.copies("golden_ledger", B) == 2 and run.edict_set.copies("golden_ledger", H) == 0 and is_equal_approx(run.edict_set.value2_all("golden_ledger", B), 2.0), "전투 칸의 거울 → 황금 장부 공격력 두 번")
	run.edict_set.battle.assign(["sharp_fangs"])
	run.edict_set.home.assign(["busy_hands", "mirror_edict"])
	_check(run.edict_set.copies("busy_hands") == 2 and run.edict_set.copies("sharp_fangs") == 1 and run.edict_tag_level("prosperity") == 2, "영지 칸의 거울은 영지 칸의 왼쪽을 복사")
	run.edict_set.battle.assign(["sharp_fangs"])
	run.edict_set.home.assign(["mirror_edict"])
	_check(run.edict_set.effective() == ["sharp_fangs"], "그 쪽 맨 왼쪽 거울은 쉼 (다른 쪽을 복사하지 않음)")
	# 옛 저장: 한 묶음 6장 → 제 쪽 칸 → 서랍 → 넘치면 「+」 없는 낮은 등급부터 불태움
	run.edict_set.wear([])
	run.edict_set.drawer.assign(["decree:festival", "tithe_box", "cold_gaze"])
	run.edict_set.plus.assign(["tithe_box"])
	run.edict_set.growth = {"hunt_journal": 4}
	run.blood = 0
	var saved: Dictionary = JSON.parse_string(JSON.stringify(run.to_dict()))
	saved.edict_set.erase("battle")
	saved.edict_set.erase("home")
	saved.edict_set["equipped"] = ["hunt_journal", "sharp_fangs", "lord_of_thirst", "undying_coffin", "mirror_edict", "sebas_wit"]
	var old := RunState.from_dict(run.plan, saved)
	_check(old.edict_set.battle == ["hunt_journal", "sharp_fangs"] and old.edict_set.home == ["mirror_edict"], "옛 저장 → 순서대로 제 쪽 칸 (전투 %s · 영지 %s)" % [old.edict_set.battle, old.edict_set.home])
	_check(old.edict_set.drawer == ["decree:festival", "tithe_box", "lord_of_thirst", "undying_coffin"] and old.blood == 20 and is_equal_approx(old.edict_value("hunt_journal"), 8.0),
		"넘친 것은 서랍 → 서랍도 넘치면 낮은 등급 2장 불태움, 피 +20 · 「+」와 성장은 그대로 (%s, 피 %d)" % [old.edict_set.drawer, old.blood])
	var again := RunState.from_dict(run.plan, JSON.parse_string(JSON.stringify(old.to_dict())))
	_check(again.edict_set.battle == old.edict_set.battle and again.edict_set.home == old.edict_set.home and again.edict_set.drawer == old.edict_set.drawer and again.blood == old.blood, "새 저장은 그대로 왕복")


## 칙령 · 밤의 전리품 (cards.md · rewards.md, C-055): 40장 · 태그 4 · 전리품 3장 · 서랍 · 불태우기 · 「+」 · 성장 · 거울 · 포고 · 저장
func _test_edicts() -> void:
	var run := _new_run()
	var all: Array[CardData] = RunState.all_edicts()
	_check(all.size() == 40, "칙령 40장 (실제 %d)" % all.size())
	var per_tag: Dictionary = {}
	for card in all:
		per_tag[card.tags[0]] = int(per_tag.get(card.tags[0], 0)) + 1
	_check(per_tag == {"blood": 10, "prosperity": 10, "shadow": 10, "dominion": 10}, "태그 4 × 10장 (%s)" % str(per_tag))
	var specials: Array = all.filter(func(c: CardData) -> bool: return c.special != CardData.Special.NONE)
	_check(specials.size() == 8, "특별한 카드 8장: 성장 3 · 대가 4 · 복사 1 (실제 %d)" % specials.size())
	# 전리품 3장: 최소 1장은 칙령, 다시 열어도 같음
	run.picks_left = 1
	run.night_wins = 2
	var always_edict: bool = true
	for i in 40:
		run.edict_offer.clear()
		run.rng.seed = 500 + i
		var offer: Array[Dictionary] = run.make_spoils_offer()
		always_edict = always_edict and offer.size() == 3 and offer.any(func(o: Dictionary) -> bool: return o.kind == "edict")
	_check(always_edict, "전리품 3장, 최소 1장은 칙령 (40번)")
	var first: PackedStringArray = run.edict_offer.duplicate()
	run.make_spoils_offer()
	_check(run.edict_offer == first, "다시 열어도 같은 3장")
	run.blood = 25
	_check(run.reroll_edict() and run.blood == 5 and not run.reroll_edict(), "다시 뽑기 피 20, 모자라면 못 함")
	# 칸 → 서랍 → 불태우기
	run.edict_offer = PackedStringArray(["edict:sharp_fangs"])
	_check(run.pick_spoil("edict:sharp_fangs") and run.edicts == ["sharp_fangs"] and run.picks_left == 0, "칙령 1장 → 장착 칸으로")
	run.edict_set.wear(["lord_of_thirst", "iron_curfew", "dread_aura"])
	run.picks_left = 1
	run.edict_offer = PackedStringArray(["edict:bat_swarm"])
	_check(run.pick_spoil("edict:bat_swarm") and run.edict_set.drawer == ["bat_swarm"], "칸이 차면 서랍으로")
	run.edict_set.drawer.assign(["bat_swarm", "sebas_wit", "decree:festival", "tithe_box"])
	run.edict_offer = PackedStringArray(["edict:cold_gaze"])
	run.picks_left = 1
	_check(run.spoil_needs_target("edict:cold_gaze") and not run.pick_spoil("edict:cold_gaze"), "칸 · 서랍이 다 차면 불태울 것을 골라야 함")
	run.blood = 0
	_check(run.burn_targets(run.spoil_info("edict:cold_gaze")) == ["lord_of_thirst", "dread_aura", "bat_swarm", "sebas_wit", "decree:festival", "tithe_box"] and not run.pick_spoil("edict:cold_gaze", "iron_curfew") and run.edict_set.home == ["iron_curfew"],
		"불태울 것 = 같은 쪽 칸 + 서랍, 영지 칸 칙령은 없음 (C-297)")
	_check(run.pick_spoil("edict:cold_gaze", "lord_of_thirst") and run.edicts == ["cold_gaze", "dread_aura", "iron_curfew"] and run.blood == 10, "불태우기: 그 자리에 새 칙령, 피 +10")
	# 같은 카드 또 → 「+」 (효과 ×1.5)
	run.edict_offer = PackedStringArray(["edict:cold_gaze"])
	run.picks_left = 1
	_check(run.pick_spoil("edict:cold_gaze") and run.edict_set.is_plus("cold_gaze") and is_equal_approx(run.edict_value("cold_gaze"), 7.5), "같은 칙령 또 → 「+」 효과 ×1.5 (5 → 7.5초)")
	_check(not run.make_spoils_offer().any(func(o: Dictionary) -> bool: return o.entry == "edict:cold_gaze") or run.edict_offer.is_empty(), "「+」까지 끝난 칙령은 다시 안 나옴")
	# 칙령 다듬기
	run.edict_offer = PackedStringArray(["refine"])
	run.picks_left = 1
	_check(run.spoil_needs_target("refine") and run.pick_spoil("refine", "dread_aura") and run.edict_set.is_plus("dread_aura"), "칙령 다듬기: 장착 칙령 하나 「+」")
	# 포고: 서랍에 들어가고, 쓰면 사라짐
	run.edict_set.drawer.assign(["bat_swarm"])
	run.edict_offer = PackedStringArray(["decree:night_march"])
	run.picks_left = 1
	_check(run.pick_spoil("decree:night_march") and run.drawer_decrees() == ["night_march"], "포고는 서랍으로")
	_check(run.use_decree("night_march") != "" and run.decree_night_minutes == 120 and run.drawer_decrees().is_empty(), "야간 행군령: 오늘 밤 +2시간, 서랍에서 사라짐")
	# 장착 ↔ 서랍
	_check(not run.equip_edict("bat_swarm", "iron_curfew") and run.equip_edict("bat_swarm", "cold_gaze") and run.edicts[0] == "bat_swarm" and run.edict_set.drawer == ["cold_gaze"], "서랍 칙령과 장착 칙령 자리 바꾸기")
	_check(run.unequip_edict("dread_aura") and run.edicts.size() == 2 and run.edict_set.drawer.has("dread_aura"), "장착 칙령을 서랍으로")
	# 태그 2 · 4 · 6
	run.edict_set.wear(["sharp_fangs", "lord_of_thirst", "dread_aura"])
	_check(run.edict_tag_level("blood") == 2 and run.edict_tag_level("dominion") == 0, "피 2장 → 2장 보너스")
	run.edict_set.wear(["sharp_fangs", "lord_of_thirst", "undying_coffin", "dread_aura"])
	_check(run.edict_tag_level("blood") == 2, "피 3장은 아직 2장 보너스")
	run.edict_set.wear(["sharp_fangs", "lord_of_thirst", "undying_coffin", "hungry_night", "blood_cycle", "tithe_box"])
	_check(run.edict_tag_level("blood") == 6, "피 6장 → 칭호 「피의 군주」")
	# 거울 칙령: 바로 왼쪽 칸 복사 (태그도)
	run.edict_set.plus.clear()
	run.edict_set.wear(["sharp_fangs", "mirror_edict", "dread_aura"])
	_check(run.edict_set.battle.size() == 3 and is_equal_approx(run.edict_value("sharp_fangs"), 20.0) and run.edict_tag_level("blood") == 2, "거울 칙령: 송곳니 두 번 (흡혈 +20%) · 피 태그 2장")
	_check(run.move_edict("mirror_edict", 1) and is_equal_approx(run.edict_value("dread_aura"), 10.0) and is_equal_approx(run.edict_value("sharp_fangs"), 10.0), "자리를 옮기면 다른 칙령을 복사")
	run.edict_set.wear(["mirror_edict", "sharp_fangs"])
	_check(run.edict_set.effective() == ["sharp_fangs"], "맨 왼쪽 거울은 쉼")
	# 제단 칸 (C-113): 칙령끼리 자리 바꿈 · 빈 칸이면 맨 뒤로
	run.edict_set.wear(["sharp_fangs", "dread_aura", "mirror_edict"])
	_check(run.place_edict("mirror_edict", CardData.Slot.BATTLE, 0) and run.edicts == ["mirror_edict", "dread_aura", "sharp_fangs"], "제단: 다른 칙령 칸에 놓으면 자리 바꿈")
	_check(run.place_edict("mirror_edict", CardData.Slot.HOME, 0) and run.edict_set.battle == ["dread_aura", "sharp_fangs"] and run.edict_set.home == ["mirror_edict"], "「둘 다」 칙령은 다른 쪽 빈 칸으로 (C-297)")
	_check(not run.place_edict("dread_aura", CardData.Slot.HOME, 0) and not run.place_edict("mirror_edict", CardData.Slot.BATTLE, 0), "전투 칙령은 영지 칸에 못 놓고, 영지 칸의 거울과 자리도 못 바꿈 (C-297)")
	_check(not run.place_edict("dread_aura", CardData.Slot.BATTLE, 2), "제단: 안 열린 칸엔 못 놓음")
	# 성장: 사냥 일지 정예 · 보스마다 +2% (최대 20%)
	run.edict_set.wear(["hunt_journal"])
	run.edict_set.grow("hunt_journal", 3)
	_check(is_equal_approx(run.edict_value("hunt_journal"), 6.0), "사냥 일지 3번 → +6%")
	run.edict_set.grow("hunt_journal", 50)
	_check(is_equal_approx(run.edict_value("hunt_journal"), 20.0), "최대 20%")
	# 서재: 서랍 넓히기 피 100 → 150
	run.blood = 260
	_check(run.drawer_slots() == 4 and run.buy_drawer_slot() and run.buy_drawer_slot() and run.drawer_slots() == 6 and run.blood == 10 and not run.buy_drawer_slot(), "서랍 4 → 5 (피 100) → 6 (피 150)")
	# 금색 보장: 7승 밤은 희귀 이상 1장 (C-129)
	var all_gold: bool = true
	for i in 30:
		run.edict_set.wear([])
		run.edict_offer.clear()
		run.night_wins = 7
		run.rng.seed = 100 + i
		var spoils: Array[Dictionary] = run.make_spoils_offer()
		all_gold = all_gold and spoils.any(func(o: Dictionary) -> bool: return o.card != null and (o.card as CardData).grade >= BattleTypes.Grade.RARE)
	_check(all_gold, "7승 밤은 금색 칙령 1장 보장 (30번, C-129)")
	# C-059: 현상수배 처치 밤도 금색 보장, 칙령 약 절반 (없는 종류 몫은 칙령으로)
	for flag in ["bounty_tonight"]:
		var gold_ok: bool = true
		for i in 20:
			run.edict_set.wear([])
			run.edict_offer.clear()
			run.night_wins = 1
			run.set(flag, true)
			run.rng.seed = 300 + i
			gold_ok = gold_ok and run.make_spoils_offer().any(func(o: Dictionary) -> bool: return o.card != null and (o.card as CardData).grade >= BattleTypes.Grade.RARE)
			run.set(flag, false)
		_check(gold_ok, "%s → 금색 칙령 1장 보장 (C-059)" % flag)
	var kinds: Dictionary = {}
	for i in 2000:
		var k: String = run._pick_spoil_kind([] as Array[String])
		kinds[k] = int(kinds.get(k, 0)) + 1
	var edict_share: float = float(kinds.get("edict", 0)) / 2000.0
	_check(edict_share > 0.48 and edict_share < 0.63 and float(kinds.get("decree", 0)) / 2000.0 > 0.15 and kinds.has("trinket") and kinds.has("blueprint") and kinds.has("visitor"), "전리품 종류: 칙령 약 55%% (다듬기 대상이 없으면) · 포고 약 20%% · 장신구 · 설계도 · 찾아온 사람 모두 나옴 (%s)" % [kinds])
	# C-115: 표 값 = 등급 확률 (4승 밤 60 · 28 · 10 · 2%) — 카드 장수와 상관없음
	run.edict_set.wear([])
	run.night_wins = 4
	var grades: Dictionary = {}
	for i in 3000:
		for card_id: String in run._draw_edicts(1):
			var g: int = RunState.load_edict(card_id).grade
			grades[g] = int(grades.get(g, 0)) + 1
	var rare_share: float = float(grades.get(BattleTypes.Grade.RARE, 0)) / 3000.0
	var common_share: float = float(grades.get(BattleTypes.Grade.COMMON, 0)) / 3000.0
	_check(rare_share > 0.075 and rare_share < 0.125 and common_share > 0.56 and common_share < 0.64 and grades.has(BattleTypes.Grade.UNIQUE),
		"칙령 등급 확률: 희귀 약 10%% · 일반 약 60%% · 유니크도 나옴 (%s)" % [grades])
	run.night_wins = 0
	_check(run._picks_for_night(true) == 0 and run._picks_for_night(false) == 0, "이긴 전투 0 → 보상 없음")
	run.night_wins = 1
	_check(run._picks_for_night(true) == 2, "보스를 잡은 밤 → 2번")
	# 저장 왕복
	run.edict_set.wear(["bat_swarm", "sebas_wit", "mirror_edict"], 1)  # 전투 1칸: 거울은 영지 칸
	run.edict_set.drawer.assign(["decree:amnesty", "tithe_box"])
	run.edict_set.plus.assign(["bat_swarm"])
	run.edict_offer = PackedStringArray(["edict:dread_aura", "decree:levy", "refine"])
	var loaded := RunState.from_dict(run.plan, JSON.parse_string(JSON.stringify(run.to_dict())))
	_check(loaded.edicts == run.edicts and loaded.edict_set.drawer == run.edict_set.drawer and loaded.edict_set.is_plus("bat_swarm") and loaded.edict_set.drawer_bought == 2
		and loaded.edict_offer == run.edict_offer and loaded.edict_set.home == ["sebas_wit", "mirror_edict"] and loaded.edict_tag_level("shadow") == 2 and is_equal_approx(loaded.edict_value("sebas_wit"), 4.0), "칙령 · 서랍 · 「+」 저장 → 불러오기")


## 레벨업 스킬 (skill-cards.md 4 · 5 · 6장, C-047 · C-122): 동료 3 · 5 · 7레벨 방향 2개 중 1개 · 8레벨 특기, 영주 매 레벨, 장착 4, 4레벨 칸 +1
func _test_levelup_skills() -> void:
	var run := RunState.new(load("res://data/run/stage1_field.tres"))
	run.rng.seed = 11
	run.start()
	var hb: String = run.add_hunter(3, "warrior")  # C-099: 레벨업 스킬은 모험가 (전사 = 볼크 틀)
	run.prologue = false
	_check(run.next_skill_pick().is_empty(), "1레벨엔 고를 것 없음")
	run.levels[hb] = 2
	_check(run.next_skill_pick().is_empty() and run.skill_done.get(hb) == 2, "동료 2레벨: 고비가 아님")
	run.levels[hb] = 3
	var pick: Dictionary = run.next_skill_pick()
	var volk: UnitData = load("res://data/units/blacksmith.tres")
	_check(pick.unit_id == hb and pick.level == 3 and Array(pick.ids) == [volk.levelup_skills[0], volk.levelup_skills[3]], "동료 3레벨: 방향 ① vs ② 두 장 (C-056)")
	_check(run.next_skill_pick() == pick, "다시 열어도 같은 2개")
	_check(run.choose_skill(pick.ids[0]) and run.cards_of(hb) == [pick.ids[0]] and run.next_skill_pick().is_empty(), "1개 고르면 끝")
	# C-122 사다리: 4레벨 칸 +1 (자동) · 5 · 7레벨 방향 · 8레벨 특기 · 2 · 6레벨 고유 강화 (자동)
	run.levels[hb] = 4
	_check(run.next_skill_pick().is_empty() and run.card_slots(hb) == 2, "4레벨: 고르기 없이 스킬 칸 +1 (배운 것 2)")
	run.levels[hb] = 5
	pick = run.next_skill_pick()
	var first: String = run.cards_of(hb)[0]
	_check(pick.level == 5 and Array(pick.ids) == [volk.levelup_skills[1], volk.levelup_skills[4]], "5레벨: 방향 2단계 두 장 (특기가 아님)")
	_check(run.choose_skill(pick.ids[0]) and run.cards_of(hb).size() == 2, "빈 칸에 바로 배움")
	run.levels[hb] = 6
	_check(run.next_skill_pick().is_empty() and run.unique_stage(1) == 0 and run.unique_stage(2) == 1 and run.unique_stage(5) == 1 and run.unique_stage(6) == 2, "6레벨: 고르기 없음 · 고유 스킬 강화 2단계 (2 · 6레벨)")
	run.levels[hb] = 7
	pick = run.next_skill_pick()
	_check(pick.level == 7 and not Array(pick.ids).has(first), "7레벨: 방향 3단계, 배운 건 안 나옴")
	_check(not run.choose_skill(pick.ids[0]), "칸 2개가 차면 그냥은 못 배움")
	_check(run.choose_skill(pick.ids[0], first) and run.cards_of(hb).size() == 2 and not run.cards_of(hb).has(first), "하나 잊고 배우기")
	run.levels[hb] = 8
	pick = run.next_skill_pick()
	_check(pick.level == 8 and String(pick.ids[0]).begins_with("perk:") and Array(pick.ids).size() == 2, "8레벨: 특기 2장 중 1장")
	run.choose_skill(String(pick.ids[0]))
	_check(run.next_skill_pick().is_empty() and load("res://data/battle/rules.tres").max_level == 8, "8레벨이 1막 최대 — 그 뒤 고르기 없음")
	# 고유 스킬 강화: 배율 +0.1씩 (배율이 없으면 재사용 대기 −10%씩)
	var strike := SkillData.new()
	strike.id = "t_unique"
	strike.power = 1.2
	var t_guard_skill := SkillData.new()
	t_guard_skill.id = "t_guard"
	t_guard_skill.power = 0.0
	t_guard_skill.cooldown_sec = 10.0
	var fake := UnitData.new()
	fake.id = "t_unit"
	fake.skills = [strike, t_guard_skill]
	_check(is_equal_approx(run._unique_up(fake, strike, 2).power, 1.3) and is_equal_approx(run._unique_up(fake, strike, 6).power, 1.4) and is_equal_approx(run._unique_up(fake, strike, 1).power, 1.2), "고유 스킬 강화: 2레벨 배율 +0.1 · 6레벨 +0.2")
	_check(is_equal_approx(run._unique_up(fake, t_guard_skill, 6).cooldown_sec, 8.1) and is_equal_approx(run._unique_up(fake, load("res://data/skills/brace.tres"), 6).power, (load("res://data/skills/brace.tres") as SkillData).power), "배율 없는 고유 스킬은 재사용 대기 −10%씩 · 배운 스킬은 그대로")
	# 합류 레벨 = 영주 −2 · 지나간 고르기 · [사연대로 정하기]
	run.levels["lord"] = 2
	var low: String = run.add_hunter(2, "archer")
	_check(int(run.levels[low]) == 1 and run.join_level() == 1, "영주 2레벨: 새 동료는 1레벨 (최소 1)")
	run.levels["lord"] = 8
	var late: String = run.add_hunter(3, "warrior")
	_check(int(run.levels[late]) == 6 and int(run.exp.get(late, 0)) == 0 and run.pending_picks(late) == 2 and run.card_slots(late) == 2, "영주 8레벨: 새 동료는 6레벨로 합류 · 지나간 고르기 2개 (3 · 5레벨) · 칸 2")
	run.skill_done["lord"] = 8
	pick = run.next_skill_pick()
	_check(pick.unit_id == late and pick.level == 3, "귀환 정산에서 지나간 고르기가 차례로 (3레벨 몫부터)")
	var said: PackedStringArray = run.auto_pick_by_story(late)
	_check(said.size() == 2 and run.cards_of(late) == [volk.levelup_skills[0], volk.levelup_skills[1]] and run.pending_picks(late) == 0 and run.next_skill_pick().is_empty(), "[사연대로 정하기]: 남은 고르기를 어울리는 방향 (없으면 ①)으로 모두 (%s)" % [said])
	var story: String = run.add_hunter(3, "warrior")
	run.hunter(story)["path"] = 1
	run.auto_pick_by_story(story)
	_check(run.cards_of(story) == [volk.levelup_skills[3], volk.levelup_skills[4]], "path가 ②인 동료는 ② 방향으로")
	run.levels["lord"] = 1
	run.skill_done.erase("lord")
	run.skill_done[hb] = 4
	run.levels[hb] = 5
	run.cards[hb] = [volk.levelup_skills[0]]
	pick = run.next_skill_pick()
	var kept: Array = run.cards_of(hb).duplicate()
	run.discard_skill_pick()
	_check(pick.level == 5 and run.cards_of(hb) == kept and run.next_skill_pick().is_empty(), "새 스킬 버리기: 칸 그대로")
	run.levels[hb] = 9
	run.skill_done[hb] = 9
	# 영주: 매 레벨, 장착 4
	run.levels["lord"] = 3
	pick = run.next_skill_pick()
	_check(pick.unit_id == "lord" and pick.level == 2, "영주 2레벨부터 매 레벨")
	run.choose_skill(pick.ids[0])
	pick = run.next_skill_pick()
	run.choose_skill(pick.ids[0])
	_check(run.lord_equipped().size() == 4, "영주: 기본 2 + 배운 2 = 장착 4")
	run.levels["lord"] = 4
	pick = run.next_skill_pick()
	run.choose_skill(pick.ids[0])
	_check(run.lord_known().size() == 5 and run.lord_equipped().size() == 4, "배운 게 5개여도 장착은 4")
	var fifth: String = run.cards_of("lord")[2]
	_check(not run.lord_equipped().has(fifth) and not run.set_lord_equip(fifth, true), "칸이 차면 장착 못 함")
	_check(run.set_lord_equip("blood_armor", false) and run.set_lord_equip(fifth, true) and run.lord_equipped().has(fifth) and not run.lord_equipped().has("blood_armor"), "하나 빼고 장착")
	var encounter: EncounterData = run.make_field_encounter(["wolf"], 1, FieldLogic.Initiative.PLAYER_FIRST)
	var lord: BattleUnit = BattleLogic.from_encounter(encounter, run).get_lord()
	var ids: Array = lord.data.skills.map(func(s: SkillData) -> String: return s.id)
	_check(ids.size() == 4 and not ids.has("blood_armor"), "전투에는 장착한 4개만 (%s)" % ", ".join(ids))
	# 후보가 다 떨어지면 카드 다듬기 (C-056)
	var lord_data: UnitData = load("res://data/units/lord.tres")
	run.levels["lord"] = 20
	var guard: int = 0
	var refined: int = 0
	while not run.next_skill_pick().is_empty() and guard < 40:
		guard += 1
		if String(run.skill_offer.ids[0]).begins_with("refine_"):
			refined += 1
		run.choose_skill(run.skill_offer.ids[0])
	_check(run.cards_of("lord").size() == lord_data.levelup_skills.size(), "영주 후보를 다 배움 (마지막 1개는 바로)")
	_check(refined > 0 and not run.lord_refines.is_empty(), "다 배운 뒤 레벨업은 카드 다듬기 (%d번)" % refined)
	# 저장 왕복
	run.skill_done[hb] = 4
	run.levels[hb] = 5
	run.cards[hb] = []
	var open: Dictionary = run.next_skill_pick()
	var loaded := RunState.from_dict(run.plan, JSON.parse_string(JSON.stringify(run.to_dict())))
	_check(loaded.skill_offer.ids == open.ids and loaded.lord_equipped() == run.lord_equipped() and loaded.lord_refines == run.lord_refines and loaded.skill_done.get("lord") == 20 and not open.is_empty(), "레벨업 스킬 저장 → 불러오기")


func _test_other_data() -> void:
	var canteen: BuildingData = load("res://data/buildings/canteen.tres")
	_check(canteen != null and canteen.size == Vector2i(6, 6) and canteen.talent_slot and canteen.fit_job == "cook", "식당: 6×6 (C-178), 배치 칸, 마르타")
	var tithe: CardData = load("res://data/cards/tithe_box.tres")
	_check(tithe != null and tithe.when == CardData.When.DAY and tithe.tags.has("blood") and is_equal_approx(tithe.value, 20.0), "헌금함: ☀ 낮, blood 태그, 헌혈 +20")
	var blade: EquipmentData = load("res://data/equipment/iron_blade.tres")
	_check(blade != null and blade.slot == EquipmentData.Slot.WEAPON and blade.attack == 3 and blade.cost_materials.get("ore") == 2, "철 칼: 무기, 공격 +3, 철광석 2 (C-280)")
	var potion: ItemData = load("res://data/items/potion_small.tres")
	var flask: ItemData = load("res://data/items/fire_flask.tres")
	var hide: ItemData = load("res://data/items/hide.tres")
	_check(potion.battle_ready and potion.heal == 40, "하급 회복약: 전투에서 HP 40")
	_check(flask != null and not flask.battle_ready and flask.effect == "damage_fire", "화염병: 데이터는 있지만 전투 효과는 아직")
	_check(hide != null and hide.kind == ItemData.Kind.MATERIAL, "가죽: 재료")
	# 초 단위 데이터 (C-051)
	var drain: SkillData = load("res://data/skills/drain_slash.tres")
	_check(drain.weight == 2 and is_equal_approx(drain.cooldown_sec, 6.0), "흡혈 베기: 무게 2 · 재사용 6초")
	var hammer: SkillData = load("res://data/skills/hammer_stun.tres")
	_check(is_equal_approx(hammer.cooldown_sec, 18.0) and is_equal_approx(hammer.get_effect(BattleTypes.Effect.STUN).seconds, 2.5) and hammer.ai_condition == BattleTypes.AiCondition.ENEMY_CASTING, "망치 내려치기: 대기 18초 · 기절 2.5초 · 예고 중인 적")
	var loan: SkillData = load("res://data/skills/ap_loan.tres")
	_check(loan.get_effect(BattleTypes.Effect.CARD_CUT).value == 4 and loan.get_effect(BattleTypes.Effect.REST).value == 4, "행동력 대출: 카드 재사용 −4초 · 이자 4초")
	var wolf: UnitData = load("res://data/enemies/wolf.tres")
	var fang: UnitData = load("res://data/enemies/ash_fang.tres")
	var lord: UnitData = load("res://data/units/lord.tres")
	_check(is_equal_approx(wolf.beat, 3.0) and is_equal_approx(fang.beat, 2.0) and is_equal_approx(lord.beat, 2.0), "박자: 일반 적 3초 · 보스 2초 · 아군 2초")
	_check(lord.levelup_skills.has("blood_frenzy"), "영주 후보에 광란")
	var smoke: ItemData = load("res://data/items/smoke_bomb.tres")
	_check(not smoke.battle_ready, "연막탄: 도망이 없어져 전투에서 못 씀")


func _test_josa() -> void:
	_check(BattleTypes.josa("영주", "이", "가") == "영주가", "받침 없음 → 가")
	_check(BattleTypes.josa("대장장이", "이", "가") == "대장장이가", "대장장이가")
	_check(BattleTypes.josa("사냥꾼", "을", "를") == "사냥꾼을", "받침 있음 → 을")
	_check(BattleTypes.josa("출혈", "으로", "로") == "출혈로" and BattleTypes.josa("독침", "으로", "로") == "독침으로", "ㄹ 받침 → 로")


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
	_check(logic.get_item_targets(pouch) == [lord], "피 주머니는 자신에게만")
	lord.hp = 10
	logic.use_item(pouch)
	_check(lord.hp == 10 + floori(lord.data.max_hp * 0.3), "피 주머니: 최대 HP 30%% 회복")
	var wolf_data: UnitData = load("res://data/enemies/wolf.tres")
	var scaled: UnitData = logic.units.filter(func(u: BattleUnit) -> bool: return u.team == E)[0].data
	_check(scaled.max_hp == roundi(wolf_data.max_hp * logic.rules.enemy_hp_mult), "적 HP ×%s (rules.enemy_hp_mult)" % logic.rules.enemy_hp_mult)


## 실제 data/ 전투 10개를 [자동]으로 끝까지 (끝나는지 · 시간)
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
		var total: float = 0.0
		for seed_value in 20:
			var logic := BattleLogic.from_encounter(encounter)
			logic.rng.seed = seed_value
			_auto_fight(logic)
			all_ended = all_ended and logic.is_over()
			total += logic.time
			if logic.get_result() == BattleLogic.Result.VICTORY:
				wins += 1
		_check(all_ended, "  20판 모두 끝남 (참고: [자동] 승률 %d/20, 평균 %.0f초)" % [wins, total / 20.0])


## [자동]으로 끝까지. 제압 때문에 자동이 꺼지면 제압하고 다시 켬
func _auto_fight(logic: BattleLogic) -> void:
	logic.auto_lord = true
	var guard: int = 0
	while not logic.is_over() and guard < 9000:
		guard += 1
		logic.step()
		if not logic.auto_lord:
			logic.auto_stop_reason = ""
			for target in logic.get_subdue_targets():
				logic.subdue(target)
			logic.auto_lord = true


## C-121 동료 특성: UnitData.gear_options의 h_* (RunState가 동료 특성을 실음)
func _test_companion_traits() -> void:
	var dummy := _unit(E, 0, _data("허수아비", 5000, 1, 0))
	var vamp := _unit(P, 0, _data("흡혈", 100, 20, 0, {"gear_options": PackedStringArray(["h_vampiric"])}))
	vamp.hp = 50
	var logic := _logic([vamp, dummy])
	logic.use_skill(vamp, vamp.data.basic_attack, dummy)
	_check(dummy.hp == 4980 and vamp.hp == 52, "흡혈: 준 피해 20의 10%% 회복 (HP %d)" % vamp.hp)
	var vital := _unit(P, 0, _data("급소", 100, 20, 0, {"gear_options": PackedStringArray(["h_vital"])}))
	var plain := _unit(P, 1, _data("보통", 100, 20, 0))
	var logic2 := _logic([vital, plain, dummy])
	logic2.rules.trait_vital_crit = 1.0
	var before: int = dummy.hp
	logic2.use_skill(vital, vital.data.basic_attack, dummy)
	var crit_damage: int = before - dummy.hp
	before = dummy.hp
	logic2.use_skill(plain, plain.data.basic_attack, dummy)
	_check(crit_damage == 30 and before - dummy.hp == 20 and is_equal_approx(_rules().trait_vital_crit, 0.1), "급소: 치명타 확률 + (기본 +10%%) — 치명타 30 · 보통 20")
	var lord := _unit(P, 0, _data("영주", 100, 10, 0, {"is_lord": true}))
	var oath := _unit(P, 1, _data("맹세", 100, 20, 0, {"gear_options": PackedStringArray(["h_blood_oath"])}))
	var logic3 := _logic([lord, oath, dummy])
	before = dummy.hp
	logic3.use_skill(oath, oath.data.basic_attack, dummy)
	var normal: int = before - dummy.hp
	lord.hp = 50
	before = dummy.hp
	logic3.use_skill(oath, oath.data.basic_attack, dummy)
	_check(normal == 20 and before - dummy.hp == 26, "피의 맹세: 영주 HP 50%%↓면 공격 +30%% (20 → %d)" % (before - dummy.hp))
	var hitter := _unit(E, 0, _data("망치", 500, 300, 0))
	var undying := _unit(P, 0, _data("불사", 100, 10, 0, {"gear_options": PackedStringArray(["h_undying"])}))
	var logic4 := _logic([undying, hitter])
	logic4.use_skill(hitter, hitter.data.basic_attack, undying)
	_check(undying.hp == 1 and undying.is_active(), "불사: 전투마다 한 번 HP 1로 버팀")
	logic4.use_skill(hitter, hitter.data.basic_attack, undying)
	_check(undying.hp <= 0, "두 번째는 쓰러짐")
	var strike: SkillData = _skill({"display_name": "강타", "power": 1.5, "usable_row": BattleTypes.Row.FRONT})
	var coward_data: UnitData = _data("겁쟁이", 100, 10, 0, {"gear_options": PackedStringArray(["h_coward"])})
	var coward_skills: Array[SkillData] = [strike]
	coward_data.skills = coward_skills
	var coward := _unit(P, 0, coward_data)
	var logic5 := _logic([coward, dummy])
	coward.cooldowns.clear()
	_check(logic5._companion_choose(coward).skill == strike, "겁쟁이: HP가 넉넉하면 스킬을 씀")
	coward.hp = 30
	_check(logic5._companion_choose(coward).skill == null, "겁쟁이: HP 30%↓면 스킬 대신 웅크림")
	var gale_data: UnitData = _data("질풍", 100, 10, 0, {"gear_options": PackedStringArray(["h_gale"])})
	var gale_skills: Array[SkillData] = [_skill({"display_name": "강타", "power": 1.5, "usable_row": BattleTypes.Row.FRONT, "cooldown_sec": 12.0})]
	gale_data.skills = gale_skills
	var slow_data: UnitData = _data("보통", 100, 10, 0)
	var slow_skills: Array[SkillData] = [_skill({"display_name": "강타", "power": 1.5, "usable_row": BattleTypes.Row.FRONT, "cooldown_sec": 12.0})]
	slow_data.skills = slow_skills
	var gale := _unit(P, 0, gale_data)
	var slow := _unit(P, 1, slow_data)
	var logic6 := _logic([gale, slow, dummy])
	logic6._start_clock(gale)
	logic6._start_clock(slow)
	_check(gale.cooldowns.is_empty() and not slow.cooldowns.is_empty(), "질풍: 전투 시작 때 스킬 대기 0 (보통 동료는 대기가 있음)")
	var cut: SkillData = _skill({"display_name": "끊기", "power": 1.0, "usable_row": BattleTypes.Row.FRONT, "cooldown_sec": 12.0, "ai_condition": BattleTypes.AiCondition.ENEMY_CASTING})
	var calm_data: UnitData = _data("침착", 100, 10, 0, {"gear_options": PackedStringArray(["h_calm"])})
	var calm_skills: Array[SkillData] = [cut]
	calm_data.skills = calm_skills
	var calm := _unit(P, 0, calm_data)
	var caster := _unit(E, 0, _data("시전자", 500, 1, 0))
	var logic7 := _logic([calm, caster])
	caster.cast_skill = caster.data.basic_attack
	caster.cast_left = 2.0
	calm.cooldowns[cut] = 0.8
	_check(caster.is_casting() and logic7._companion_choose(calm).skill == cut, "침착함: 예고 바가 뜨면 대기가 1초 남은 끊기 스킬도 바로 씀")


## C-124: 화면 연출용 사건 신호. 값 · 순서는 안 바뀌고 신호만 나옴
func _test_fx_signals() -> void:
	var lord_data: UnitData = _data("영주", 200, 20, 0, {"is_lord": true})
	var lord: BattleUnit = _unit(BattleUnit.Team.PLAYER, 1, lord_data)
	var wolf: BattleUnit = _unit(BattleUnit.Team.ENEMY, 1, _data("늑대", 500, 10, 0))
	var logic: BattleLogic = _logic([lord, wolf])
	logic.start()
	_freeze(lord)
	_freeze(wolf)
	var hits: Array[Dictionary] = []
	logic.hit.connect(func(a: BattleUnit, v: BattleUnit, amount: int, info: Dictionary) -> void: hits.append({"a": a, "v": v, "amount": amount, "info": info}))
	var hp_before: int = wolf.hp
	logic.rules.crit_chance = 1.0
	logic._hit(lord, lord.data.basic_attack, wolf)
	logic.rules.crit_chance = 0.0
	_check(hits.size() == 1 and hits[0].v == wolf and int(hits[0].amount) == hp_before - wolf.hp and bool(hits[0].info.crit) and not bool(hits[0].info.is_card) and not bool(hits[0].info.counter), "hit: 맞은 쪽 · 피해 (실제 깎인 HP와 같음) · 치명")
	# 흡혈
	var drains: Array[int] = []
	logic.drained.connect(func(_u: BattleUnit, amount: int) -> void: drains.append(amount))
	var bite: SkillData = _skill({"display_name": "흡혈 베기", "usable_row": BattleTypes.Row.FRONT, "effect": BattleTypes.Effect.DRAIN, "effect_value": 50})
	lord.hp = 100
	logic._hit(lord, bite, wolf)
	_check(drains.size() == 1 and drains[0] == lord.hp - 100 and drains[0] > 0, "drained: 실제로 오른 HP만큼 (%s)" % [drains])
	# 출혈 · 상태
	var dots: Array[int] = []
	var statuses: Array[int] = []
	logic.dot.connect(func(_u: BattleUnit, amount: int, kind: String) -> void: dots.append(amount if kind == "bleed" else -1))
	logic.status_added.connect(func(_u: BattleUnit, id: int) -> void: statuses.append(id))
	logic._add_status(wolf, BattleTypes.Status.BLEED, SkillEffect.make(BattleTypes.Effect.BLEED, 0, 10.0))
	logic.run_for(logic.rules.bleed_interval + 0.1)
	_check(statuses == [BattleTypes.Status.BLEED] and dots.size() >= 1 and dots[0] > 0, "status_added · dot (출혈)")
	# 예고 바 시작 · 끊김
	var casts: Array[String] = []
	logic.cast_started.connect(func(_u: BattleUnit, id: String) -> void: casts.append("start:" + id))
	logic.cast_interrupted.connect(func(_u: BattleUnit, id: String) -> void: casts.append("cut:" + id))
	var big: SkillData = _skill({"id": "big_bite", "display_name": "큰 물기", "weight": 2, "usable_row": BattleTypes.Row.FRONT})
	logic._start_cast(wolf, big, lord)
	logic._add_status(wolf, BattleTypes.Status.STUN, SkillEffect.make(BattleTypes.Effect.STUN, 0, 2.0))
	_check(casts == ["start:big_bite", "cut:big_bite"] and not wolf.is_casting(), "cast_started · cast_interrupted (기절로 끊김)")
	# 마지막 적
	var downs: Array = []
	logic.knocked_out.connect(func(u: BattleUnit, last: bool) -> void: downs.append([u, last]))
	wolf.hp = 1
	wolf.statuses.clear()
	logic._hit(lord, lord.data.basic_attack, wolf)
	logic.run_for(0.2)
	_check(downs.size() == 1 and downs[0][0] == wolf and bool(downs[0][1]) and logic.get_result() == BattleLogic.Result.VICTORY, "knocked_out: 마지막 적이면 last_enemy = true")


func _card(id: String) -> SkillData:
	return load("res://data/skills/%s.tres" % id)


func _test_lord_cards_c125() -> void:
	# 카드 10장 = 시작 2 · 튜토리얼 1 (매혹) · 레벨업 7
	var lord_data: UnitData = load("res://data/units/lord.tres")
	var all: Array[String] = []
	for s in lord_data.skills:
		all.append(s.id)
	all.append_array(Array(lord_data.levelup_skills))
	var plan: RunPlan = load("res://data/run/stage1_field.tres")
	all.append(plan.first_card)
	var melee: Array = all.filter(func(id: String) -> bool: return _card(id).usable_row == BattleTypes.Row.FRONT)
	_check(all.size() == 10 and not Array(lord_data.levelup_skills).has("charm_eye") and lord_data.levelup_skills.has("blood_mist") and melee.size() == 5 and plan.first_card == "charm_eye",
		"영주 카드 10장 (근접 5: %s) · 레벨업 7에 매혹 없음 · 핏빛 안개 있음" % [melee])
	var mist: SkillData = _card("blood_mist")
	_check(mist.weight == 2 and mist.cooldown_sec == 10.0 and mist.cost_type == BattleTypes.Cost.NONE and mist.element == BattleTypes.Element.DARK and mist.get_effect(BattleTypes.Effect.DRAIN).value == 40 and mist.usable_row == BattleTypes.Row.ANY,
		"핏빛 안개: 무게 2 · 재사용 10초 · HP 비용 없음 · 어둠 · 흡혈 40% · 어느 줄")
	# 뒷줄 영주: 핏방울 · 근접 카드 잠김 · 앞줄이 다 쓰러지면 앞으로
	var ally := _unit(P, 1, _data("볼크", 100, 5, 0))
	var lord := _unit(P, 3, _data("영주", 200, 10, 0, {"is_lord": true}))
	var foe := _unit(E, 0, _data("적", 500, 5, 0))
	BattleLogic.set_lord_back(lord)
	var logic := _logic([ally, lord, foe])
	_check(lord.data.basic_attack.id == "basic_blood_drop" and lord.data.basic_attack.reach == BattleTypes.Reach.RANGED and is_equal_approx(lord.data.basic_attack.power, 0.8) and lord.data.basic_attack.element == BattleTypes.Element.DARK,
		"뒷줄 영주의 기본 공격 = 핏방울 (원거리 0.8 어둠)")
	_check(logic.skill_block_reason(lord, _card("drain_slash")) == "앞줄에서만" and logic.skill_block_reason(lord, _card("blood_armor")) == "앞줄에서만" and logic.skill_block_reason(lord, mist) == "",
		"뒷줄이면 근접 카드 잠김 · 원거리 카드는 됨")
	ally.hp = 0
	logic._knock_out(ally)
	_check(lord.is_front() and lord.data.basic_attack.id != "basic_blood_drop" and logic.skill_block_reason(lord, _card("drain_slash")) == "", "앞줄이 다 쓰러지면 영주가 앞으로 (기본 공격 · 근접 카드 돌아옴, 칸 %d)" % lord.slot)
	# 매혹: 정예 50% · 보스 면역 · 같은 적 15초 내성
	var charm: SkillData = _card("charm_eye")
	_check(charm.cooldown_sec == 20.0, "매혹의 눈 재사용 20초")
	var won: int = 0
	for i in 200:
		var me := _unit(P, 1, _data("영주", 200, 10, 0, {"is_lord": true}))
		var elite := _unit(E, 0, _data("정예", 100, 10, 0, {"tier": BattleTypes.Tier.ELITE}))
		var l := _logic([me, elite])
		l.rng.seed = i
		l.use_skill(me, charm, elite)
		if elite.has_status(BattleTypes.Status.CHARM):
			won += 1
	_check(won > 70 and won < 130, "정예 매혹 성공 약 50%% (%d/200)" % won)
	var me2 := _unit(P, 1, _data("영주", 200, 10, 0, {"is_lord": true}))
	var plain := _unit(E, 0, _data("적", 100, 10, 0))
	var boss := _unit(E, 1, _data("보스", 100, 10, 0, {"is_boss": true}))
	var l2 := _logic([me2, plain, boss])
	l2.use_skill(me2, charm, plain)
	plain.remove_status(BattleTypes.Status.CHARM)
	l2.use_skill(me2, charm, plain)
	_check(not l2.get_skill_targets(me2, charm).has(boss) and not plain.has_status(BattleTypes.Status.CHARM) and plain.charm_resist_until > l2.time, "보스 면역 · 같은 적은 내성 (매혹 4초 + 15초)")
	# 송곳니: 보통 적 HP 25%↓면 목을 문다 (정예는 아님)
	var biter := _unit(P, 1, _data("영주", 200, 10, 0, {"is_lord": true}))
	biter.hp = 100
	var weak := _unit(E, 0, _data("적", 100, 10, 0))
	weak.hp = 20
	var tough := _unit(E, 1, _data("정예", 100, 10, 0, {"tier": BattleTypes.Tier.ELITE}))
	tough.hp = 20
	var l3 := _logic([biter, weak, tough])
	l3.use_skill(biter, _card("fang_bite"), weak)
	_check(not weak.is_active() and biter.hp >= 100 + 20, "송곳니: HP 20%% 보통 적 → 목을 문다 (20 피해 · 흡혈 100%% = +20 이상, HP %d)" % biter.hp)
	l3.use_skill(biter, _card("fang_bite"), tough)
	_check(tough.is_active() and tough.hp == 12, "정예에겐 마무리 없음 (8 피해)")
	# 피의 폭풍: 남은 출혈을 한 번에
	var stormer := _unit(P, 1, _data("영주", 200, 10, 0, {"is_lord": true}))
	var bleeder := _unit(E, 0, _data("적", 1000, 10, 0))
	var l4 := _logic([stormer, bleeder])
	bleeder.add_status(BattleTypes.Status.BLEED, 15.0)
	var before: int = bleeder.hp
	l4.use_skill(stormer, _card("blood_storm"), null)
	var per_tick: int = maxi(roundi(1000 * l4.rules.bleed_hp_ratio), 1)
	var ticks: int = ceili(15.0 / l4.rules.bleed_interval)
	_check(not bleeder.has_status(BattleTypes.Status.BLEED) and before - bleeder.hp == 9 + per_tick * ticks, "피의 폭풍: 출혈 터뜨림 (9 + %d × %d)" % [per_tick, ticks])
	# 피의 갑옷: 막은 피해를 모아 다음 피해 카드 위력 + (최대 +50%)
	var tank := _unit(P, 1, _data("영주", 500, 100, 0, {"is_lord": true}))
	var smasher := _unit(E, 0, _data("적", 5000, 100, 0))
	var l5 := _logic([tank, smasher])
	l5.use_skill(tank, _card("blood_armor"))
	l5.use_skill(smasher, smasher.data.basic_attack, tank)
	_check(tank.armor_store_max == 50 and is_equal_approx(tank.armor_charge, 40.0), "갑옷: 100 피해 중 40 막음 → 다음 카드 +40%")
	l5.use_skill(smasher, smasher.data.basic_attack, tank)
	_check(is_equal_approx(tank.armor_charge, 50.0), "최대 +50%")
	var hp0: int = smasher.hp
	l5.use_card(_card("drain_slash"), smasher)
	_check(hp0 - smasher.hp == roundi(100 * 1.4 * 1.5) and is_equal_approx(tank.armor_charge, 0.0), "흡혈 베기 위력 ×1.5 (%d) · 쓰면 0" % (hp0 - smasher.hp))
	# 피의 사슬: 예고 바 +2초 (+ 다음 행동 +1박자)
	var chainer := _unit(P, 1, _data("영주", 200, 10, 0, {"is_lord": true}))
	var caster := _unit(E, 0, _data("적", 500, 10, 0))
	var l6 := _logic([chainer, caster])
	caster.cast_skill = _skill({"weight": 2})
	caster.cast_left = 2.0
	l6.use_skill(chainer, _card("blood_chain"), caster)
	_check(caster.cast_left >= 2.0 + 2.0 + 1.9, "피의 사슬: 예고 바 +2초 + 1박자 (%.1f)" % caster.cast_left)
	# 첫 스킬 카드 · 영주 자리 (런)
	var run := RunState.new(load("res://data/run/stage1_field.tres"))
	run.start()
	_check(run.grant_first_card() and run.cards_of("lord").has("charm_eye") and run.lord_equipped().find("charm_eye") == run.plan.first_card_slot and not run.grant_first_card(), "첫 스킬 카드: 매혹의 눈 → 3번 칸 (두 번은 안 줌, %s)" % [run.lord_equipped()])
	run.lord_row = "back"
	run.levels["lord"] = 5
	var enc5: EncounterData = run.make_field_encounter(["wolf"], 1, FieldLogic.Initiative.PLAYER_FIRST)
	run.levels["lord"] = 6
	var enc6: EncounterData = run.make_field_encounter(["wolf"], 1, FieldLogic.Initiative.PLAYER_FIRST)
	var lord_slot: Callable = func(enc: EncounterData) -> int:
		for i in enc.party.size():
			if enc.party[i].is_lord:
				return enc.party_slots[i]
		return -1
	_check(int(lord_slot.call(enc5)) < 3 and int(lord_slot.call(enc6)) >= 3 and not run.lord_back_open() == false, "영주 6레벨부터 뒷줄 (5레벨은 앞줄 그대로)")
	var copy := RunState.from_dict(run.plan, JSON.parse_string(JSON.stringify(run.to_dict())))
	_check(copy.lord_row == "back", "영주 자리 저장")


## C-126 피의 기억 · 피의 도감
func _test_blood_memory() -> void:
	var bite: SkillData = _skill({"display_name": "흡혈 베기", "effect": BattleTypes.Effect.DRAIN, "effect_value": 100, "power": 1.0})
	# 35% 흡혈 → 기억 (살아 있어도), 싸우는 동안 기억 칸을 바꿔 낌
	var lord: BattleUnit = _unit(BattleUnit.Team.PLAYER, 1, _data("영주", 400, 40, 0, {"is_lord": true}))
	var wolf_data: UnitData = _enemy("wolf").duplicate()
	wolf_data.max_hp = 100
	var wolf: BattleUnit = _unit(BattleUnit.Team.ENEMY, 1, wolf_data)
	var logic: BattleLogic = _logic([lord, wolf])
	logic.start()
	_freeze(lord)
	_freeze(wolf)
	var gained: Array[String] = []
	logic.memory_gained.connect(func(id: String) -> void: gained.append(id))
	lord.hp = 100
	logic._hit(lord, bite, wolf)
	_check(wolf.is_active() and gained == ["wolf"] and logic.memories_gained == ["wolf"] and logic.memory_slot() != null and logic.memory_slot().id == "mem_wolf", "최대 HP 35%%를 흡혈하면 그 적의 기억 (살아 있어도) · 기억 칸에 「무리 사냥」 (%s)" % [gained])
	wolf.hp = wolf.data.max_hp
	logic._hit(lord, bite, wolf)
	wolf.hp = wolf.data.max_hp
	_check(gained.size() == 1, "같은 종류는 한 번만")
	# 기억 칸: 한 번 · [자동]은 안 씀
	_check(logic.memory_block_reason() == "" and logic.use_memory(), "기억 칸 사용 (5번 키) (%s)" % logic.memory_block_reason())
	_check(logic.memory_used and logic.memory_block_reason() == "이번 전투엔 이미 씀" and not logic.use_memory(), "한 전투에 한 번")
	_check(not logic.get_cards().has(logic.memory_slot()), "기억은 영주 카드 목록에 없음 → [자동]이 안 씀")
	# 흡혈로 막타 (35% 아래여도)
	var lord2: BattleUnit = _unit(BattleUnit.Team.PLAYER, 1, _data("영주", 400, 40, 0, {"is_lord": true}))
	var bandit_data: UnitData = _enemy("bandit").duplicate()
	bandit_data.max_hp = 1000
	var bandit: BattleUnit = _unit(BattleUnit.Team.ENEMY, 1, bandit_data)
	var l2: BattleLogic = _logic([lord2, bandit])
	l2.start()
	_freeze(lord2)
	_freeze(bandit)
	bandit.hp = 5
	l2._hit(lord2, bite, bandit)
	_check(not bandit.is_active() and l2.memories_gained == ["bandit"], "흡혈로 막타 → 기억 (35%% 아래여도)")
	# 동료 막타 + 영주가 35% 흡혈
	var lord3: BattleUnit = _unit(BattleUnit.Team.PLAYER, 1, _data("영주", 400, 40, 0, {"is_lord": true}))
	var mate: BattleUnit = _unit(BattleUnit.Team.PLAYER, 0, _data("동료", 400, 200, 0))
	var spider_data: UnitData = _enemy("spider").duplicate()
	spider_data.max_hp = 100
	var spider: BattleUnit = _unit(BattleUnit.Team.ENEMY, 1, spider_data)
	var l3: BattleLogic = _logic([lord3, mate, spider])
	l3.start()
	_freeze(lord3)
	_freeze(mate)
	_freeze(spider)
	lord3.hp = 100
	l3._hit(lord3, bite, spider)
	l3._hit(mate, mate.data.basic_attack, spider)
	_check(not spider.is_active() and l3.memories_gained == ["spider"], "동료가 막타여도 영주가 35%% 흡혈했으면 기억")
	# 피가 없는 적 · 보스는 밤에 한 번
	var lord4: BattleUnit = _unit(BattleUnit.Team.PLAYER, 1, _data("영주", 400, 40, 0, {"is_lord": true}))
	var skel_data: UnitData = _enemy("ruin_skeleton").duplicate()
	skel_data.max_hp = 50
	var skel: BattleUnit = _unit(BattleUnit.Team.ENEMY, 1, skel_data)
	var fang_data: UnitData = _enemy("ash_fang").duplicate()
	fang_data.max_hp = 50
	var fang: BattleUnit = _unit(BattleUnit.Team.ENEMY, 2, fang_data)
	var l4: BattleLogic = _logic([lord4, skel, fang])
	l4.memory_boss_ok = false
	l4.start()
	_freeze(lord4)
	_freeze(skel)
	_freeze(fang)
	lord4.hp = 100
	l4._hit(lord4, bite, skel)
	l4._hit(lord4, bite, fang)
	_check(l4.memories_gained.is_empty(), "해골 (피 없음) · 이 밤 이미 보스 기억을 얻었으면 보스 기억 없음")
	# 런: 도감 · 들고 나가기 · 보스 밤 한 번 · 저장
	var run := RunState.new(load("res://data/run/stage1_field.tres"))
	run.start()
	run.prologue = false
	_check(run.book_state("wolf") == 0 and run.memory_options().is_empty() and run.memory_card_id() == "", "처음엔 도감이 비어 있음")
	run.record_battle(logic, run.make_field_encounter(["wolf"], 1, FieldLogic.Initiative.PLAYER_FIRST))
	_check(run.book_state("wolf") == 2 and run.memory_pick == "wolf" and run.memory_card_id() == "mem_wolf", "전투 뒤: 마심 · 처음 얻은 기억은 빈 칸에 바로")
	var enc: EncounterData = run.make_field_encounter(["bandit"], 1, FieldLogic.Initiative.PLAYER_FIRST)
	var from_enc: BattleLogic = BattleLogic.from_encounter(enc, run)
	_check(enc.memory_skill == "mem_wolf" and from_enc.memory_card != null and from_enc.memory_card.id == "mem_wolf" and from_enc.memory_boss_ok, "다음 전투에 기억을 들고 나감")
	run.record_battle(l2, enc)
	run.set_memory_pick("bandit")
	_check(run.memory_pick == "bandit" and run.memory_options().size() == 2, "출발 준비에서 기억 고르기 (마신 것만)")
	run.set_memory_pick("spider")
	_check(run.memory_pick == "", "안 마신 기억은 못 고름")
	var boss_logic: BattleLogic = _logic([_unit(BattleUnit.Team.PLAYER, 1, _data("영주", 400, 40, 0, {"is_lord": true}))])
	boss_logic.memories_gained = ["ash_fang"]
	run.record_battle(boss_logic, enc)
	_check(run.memory_boss_day == run.current_day() and not run.make_field_encounter(["wolf"], 1, FieldLogic.Initiative.PLAYER_FIRST).memory_boss_ok, "보스 기억은 밤마다 한 번")
	# 쪽 완성 보너스
	for data in RunState.book_entries("bandit"):
		if not data.is_boss:
			run.blood_book[data.id] = 2
	_check(run.book_page_done("bandit") and run.book_bonuses() == ["bandit"] and not run.book_page_done("beast"), "도적 쪽 (보통 · 정예) 다 마시면 완성")
	var lord_data: UnitData = run.roster().lord.at_level(1)
	run._apply_gear(lord_data)
	_check(lord_data.gear_options.has("book_bandit"), "완성 보너스가 영주에게 (도적: 금화 +20%%)")
	var copy := RunState.from_dict(run.plan, JSON.parse_string(JSON.stringify(run.to_dict())))
	_check(copy.book_state("wolf") == 2 and copy.memory_pick == run.memory_pick and copy.memory_boss_day == run.memory_boss_day and copy.book_page_done("bandit"), "저장: 도감 · 고른 기억 · 보스 날 (%s %s %d %s)" % [copy.book_state("wolf"), copy.memory_pick, copy.memory_boss_day, copy.book_page_done("bandit")])
	# 지하 감옥: 기억 마시기
	run.territory.castle.add_prisoner("bandit_archer")
	var pid: int = int(run.territory.castle.prisoners[-1].id)
	run.territory.castle.add_prisoner("ruin_skeleton")
	var sid: int = int(run.territory.castle.prisoners[-1].id)
	_check(run.territory.castle.prisoner_block_reason(sid, "memory") != "", "피 없는 포로 (해골)는 기억을 못 마심")
	run.territory.castle.prisoner_action(pid, "memory")
	_check(run.territory.castle.prisoner_by_id(pid).is_empty() and run.book_state("bandit_archer") == 2, "포로 기억 마시기: 포로가 사라지고 도감에 마심")


## C-127 목격자: 사람 적에게 👁 → 흡혈 · 원거리 · 기억 카드를 쓰면 🔴 → HP 50%↓면 도망 바 6초 → 놓치면 의심 +5
func _test_witness() -> void:
	var r: BattleRules = _rules()
	_check(r.witness_flee_seconds == 6.0 and r.witness_suspicion == 5 and is_equal_approx(r.witness_flee_damage, 1.5) and is_equal_approx(r.witness_subdue_hp, 0.3), "규칙 값: 도망 6초 · 의심 +5 · 피해 ×1.5 · 제압 30%")
	var lord := _unit(P, 1, _data("영주", 500, 20, 0, {"is_lord": true}))
	var b1 := _unit(E, 0, _enemy("bandit"))
	var b2 := _unit(E, 1, _enemy("bandit"))
	var wolf := _unit(E, 2, _enemy("wolf"))
	var logic := _logic([lord, b1, b2, wolf])
	logic.witness_count = 2
	logic.start()
	for u in [lord, b1, b2, wolf]:
		_freeze(u)
	_check(b1.witness == 1 and b2.witness == 1 and wolf.witness == 0, "목격자는 사람 적에게만 (👁 2명, 늑대 없음)")
	var seen: Array = []
	logic.witness_exposed.connect(func(list: Array) -> void: seen.append_array(list))
	var stab: SkillData = _card("blood_stab")
	var slash: SkillData = _card("drain_slash")
	var chain: SkillData = _card("blood_chain")
	_check(not logic.reveals(stab) and logic.reveals(slash) and logic.reveals(chain) and logic.reveals(_card("mem_bandit")) and logic.reveals(_card("blood_mist")),
		"본색 카드: 흡혈 (흡혈 베기) · 원거리 (피의 사슬 · 핏빛 안개) · 기억 — 근접 비흡혈 (핏빛 찌르기)은 아님")
	logic.use_card(stab, b1)
	_check(b1.witness == 1 and not logic.exposed, "핏빛 찌르기만으로는 안 들킴")
	logic.use_card(slash, b1)
	_check(b1.witness == 2 and b2.witness == 2 and logic.exposed and seen.size() == 2, "흡혈 베기 → 👁 둘 다 🔴 (들킨 순간 신호)")
	# 아군 집중: 동료 · [자동] 영주가 목격자 먼저
	var mate := _unit(P, 0, _data("동료", 300, 10, 0))
	var foe := _unit(E, 0, _enemy("bandit"))
	var eye := _unit(E, 3, _enemy("bandit_archer"))
	var l2 := _logic([mate, foe, eye])
	eye.witness = 2
	l2.exposed = true
	var basic_targets: Array[BattleUnit] = [foe, eye]
	_check(l2._companion_pick_target(mate, basic_targets) == eye, "들킨 뒤 동료는 목격자부터")
	# 도망 바 6초 · 의심
	var fled: Array = []
	logic.witness_fled.connect(func(u: BattleUnit) -> void: fled.append(u))
	b2.hp = int(b2.data.max_hp * 0.5)
	logic.step()
	_check(b2.flee_left > 5.8 and b2.witness_flee and is_equal_approx(b2.flee_total, 6.0), "🔴가 HP 50%%↓ → 도망 바 6초 (%.1f)" % b2.flee_left)
	# 피해 +50%
	var before: int = b2.hp
	logic._hit(lord, lord.data.basic_attack, b2)
	var fast_dmg: int = before - b2.hp
	var b3 := _unit(E, 2, _enemy("bandit"))
	var l3 := _logic([_unit(P, 1, _data("영주2", 500, 20, 0, {"is_lord": true})), b3])
	var lord3: BattleUnit = l3.get_lord()
	var before3: int = b3.hp
	l3._hit(lord3, lord3.data.basic_attack, b3)
	var plain_dmg: int = before3 - b3.hp
	_check(fast_dmg >= roundi(plain_dmg * 1.4), "달아나는 목격자는 받는 피해 +50%% (%d vs %d)" % [fast_dmg, plain_dmg])
	# 늦추기 +2초
	var left: float = b2.flee_left
	logic._apply_on_hit_status(chain, b2)
	_check(b2.flee_left > left + 1.9, "피의 사슬: 도망 바 +2초 (%.1f → %.1f)" % [left, b2.flee_left])
	# 30% 제압
	b2.hp = int(b2.data.max_hp * 0.28)
	_check(logic.get_subdue_targets().has(b2) and not logic._is_subduable(b1), "달아나는 목격자는 HP 30%%↓면 제압 가능 (보통 적은 20%%)")
	# 놓침 → 의심
	_freeze(lord)  # 카드를 쓰면 박자 시계가 다시 돎
	logic.run_for(b2.flee_left + 0.2)
	_check(b2.escaped and logic.witness_escaped == 1 and fled == [b2], "도망 바가 다 차면 빠져나감 (처치 아님) · 놓친 목격자 1")
	# 매혹하면 🔴 → 👁 · 도망 멈춤
	b1.hp = int(b1.data.max_hp * 0.4)
	logic.step()
	_check(b1.witness_flee, "다른 목격자도 HP 50%↓면 달아남")
	logic.rng.seed = 3
	logic._apply_effect(lord, _card("charm_eye").get_effect(BattleTypes.Effect.CHARM), b1)
	_check(b1.witness == 1 and not b1.witness_flee and b1.flee_left == 0.0 and b1.has_status(BattleTypes.Status.CHARM), "매혹하면 본 것을 잊음 (🔴 → 👁, 도망 멈춤)")
	# [자동] 영주: 목격자가 있으면 매혹을 먼저 · 목격자를 노림
	var auto_lord := _unit(P, 1, _data("영주", 500, 20, 0, {"is_lord": true}))
	var auto_cards: Array[SkillData] = [_card("charm_eye"), _card("drain_slash")]
	auto_lord.data.skills = auto_cards
	var t1 := _unit(E, 0, _enemy("bandit"))
	var t2 := _unit(E, 1, _enemy("bandit"))
	var l4 := _logic([auto_lord, t1, t2])
	l4.start()
	t2.witness = 2
	t2.hp = t1.hp + 5
	l4.auto_lord = true
	auto_lord.cooldowns.clear()
	var pair: Array[BattleUnit] = [t1, t2]
	_check(l4.lord_auto_choice() != null and l4.lord_auto_choice().id == "charm_eye" and l4._lord_pick_target(pair) == t2, "[자동] 영주: 목격자가 있으면 매혹 먼저 · 목격자를 노림")
	# 동료 조건 enemy_fleeing
	_check(BattleTypes.AI_CONDITION_IDS.get("enemy_fleeing", -1) == BattleTypes.AiCondition.ENEMY_FLEEING, "동료 조건 enemy_fleeing")
	# 밤 지도: 영지별 수 · 튜토리얼 · 강한 몹 없음 · 의심
	var night := NightMapLogic.new(load("res://data/field/maps/frontier.tres"), load("res://data/field/rules.tres"), 6)
	var east_sum: int = 0
	var west_sum: int = 0
	var north_sum: int = 0
	for i in 60:
		night.minutes = i * 7
		east_sum += night.witness_count("e_t3", {"kind": "bandit"})
		west_sum += night.witness_count("w_t3", {"kind": "beast"})
		north_sum += night.witness_count("n_t3", {"kind": "patrol"})
	_check(east_sum > 45 and west_sum < 15 and north_sum < 20, "목격자: 동 많음 (%d) · 서 (%d) · 북 (%d) 거의 없음 (60전투)" % [east_sum, west_sum, north_sum])
	_check(night.witness_count("e_t17", {"kind": "boss"}) == 0 and night.witness_count("e_t23", {"kind": "core"}) == 0, "강한 몹 · 결전엔 목격자 없음")
	var tut := NightMapLogic.new(load("res://data/field/maps/frontier.tres"), load("res://data/field/rules.tres"), 1)  # C-143: 서장 밤은 1밤만
	_check(tut.witness_count("e_t1", {"kind": "bandit"}) == 0, "튜토리얼 밤엔 목격자 없음")
	var won := _logic([_unit(P, 1, _data("영주", 500, 20, 0, {"is_lord": true})), _unit(E, 0, _enemy("bandit"))])
	won.units[1].hp = 0
	won.units[1].leave_field()
	won.witness_escaped = 2
	var night2 := NightMapLogic.new(load("res://data/field/maps/frontier.tres"), load("res://data/field/rules.tres"), 6)
	night2.add_battle_loot(won)
	_check(night2.suspicion == 10, "놓친 목격자 2명 → 내일 의심 +10 (%d)" % night2.suspicion)


## C-128: 예고 중 매혹 → 그 기술을 제 편에 (꼭두각시) · 갈증 게이지 (쓴 HP + 흡혈, 흡혈 베기 ×2 · 혈액 역류) · 본모습 8초 · 끝난 뒤 HP 비용 ×2
func _test_puppet_true_form() -> void:
	# 꼭두각시: 궁수가 조준 사격 예고 중 → 매혹 → 화살이 제 편으로
	var lord := _unit(P, 1, _data("영주", 300, 5, 0, {"is_lord": true}))
	var lira := _unit(P, 3, _data("리라", 80, 5, 0))
	var archer := _unit(E, 3, _enemy("bandit_archer"))
	var buddy := _unit(E, 0, _data("도적", 500, 1, 0))
	var logic := _logic([lord, lira, archer, buddy])
	var puppets: Array[String] = []
	logic.puppet_fired.connect(func(_u: BattleUnit, id: String) -> void: puppets.append(id))
	logic.start()
	_freeze(lord)
	_freeze(lira)
	_freeze(buddy)
	archer.beat_timer = 0.05
	logic.step()
	_check(archer.is_casting() and archer.cast_skill.id == "bandit_aimed_shot", "궁수가 조준 사격 예고 중")
	logic.use_skill(lord, _card("charm_eye"), archer)
	_check(puppets == ["bandit_aimed_shot"] and buddy.hp < 500 and lira.hp == 80 and not archer.is_casting(), "예고 중 매혹 → 꼭두각시: 조준 사격이 제 편 (도적)에 (도적 HP %d)" % buddy.hp)
	# 예고가 없으면 매혹 동안 기본 공격으로 제 편을 침 (C-051 그대로)
	var me := _unit(P, 1, _data("영주", 200, 10, 0, {"is_lord": true}))
	var a := _unit(E, 0, _data("적", 100, 10, 0))
	var b := _unit(E, 1, _data("적2", 100, 10, 0))
	var l2 := _logic([me, a, b])
	var p2: Array[String] = []
	l2.puppet_fired.connect(func(_u: BattleUnit, id: String) -> void: p2.append(id))
	l2.use_skill(me, _card("charm_eye"), a)
	var me_hp: int = me.hp
	l2.start()
	_freeze(me)
	_freeze(b)
	a.beat_timer = 0.05
	l2.step()
	_check(p2.is_empty() and b.hp < 100 and me.hp == me_hp, "예고가 없으면 꼭두각시는 아님 — 매혹 동안 기본 공격으로 제 편")
	# 보스 면역
	var boss := _unit(E, 2, _data("보스", 100, 10, 0, {"is_boss": true}))
	var l3 := _logic([me, boss])
	_check(not l3.get_skill_targets(me, _card("charm_eye")).has(boss), "보스는 매혹 (꼭두각시) 면역")
	# [자동]: 피해 예고 중인 적을 먼저 매혹
	var auto_lord := _unit(P, 1, _data("영주", 300, 5, 0, {"is_lord": true}))
	auto_lord.data.skills = [_card("charm_eye")]
	var archer2 := _unit(E, 3, _enemy("bandit_archer"))
	var wall := _unit(E, 0, _data("앞줄 적", 9999, 1, 0))
	var l4 := _logic([auto_lord, archer2, wall])
	l4.start()
	_freeze(auto_lord)
	_freeze(wall)
	archer2.beat_timer = 0.05
	l4.step()
	auto_lord.cooldowns.clear()  # 전투 시작 재사용은 비움
	var pick: SkillData = l4.lord_auto_choice()
	_check(pick != null and pick.id == "charm_eye" and l4._auto_target == archer2, "[자동]은 예고 중인 적에게 매혹을 먼저 (%s · %s · 예고 %s · 막힘 %s)" % [pick.id if pick != null else "없음", l4.get_cards().map(func(s: SkillData) -> String: return s.id), archer2.is_casting(), l4.card_block_reason(_card("charm_eye"))])
	# 갈증 게이지: 쓴 HP + 흡혈 (흡혈 베기 ×2) · 혈액 역류
	var g_lord := _unit(P, 1, _data("영주", 200, 20, 0, {"is_lord": true}))
	var dummy := _unit(E, 0, _data("허수", 9999, 1, 0))
	var g := _logic([g_lord, dummy])
	_check(is_equal_approx(g.thirst_max(), 200.0 * g.rules.thirst_gauge_ratio) and g.thirst_gauge == 0.0, "갈증 게이지 가득 = 최대 HP × %s" % g.rules.thirst_gauge_ratio)
	g.use_skill(g_lord, _card("charm_eye"), dummy)  # HP 10% = 20 씀
	_check(is_equal_approx(g.thirst_gauge, 20.0), "카드에 쓴 HP만큼 참 (%s)" % g.thirst_gauge)
	g_lord.hp = 100
	var before: float = g.thirst_gauge
	g.use_skill(g_lord, _card("blood_mist"), dummy)
	var mist_fill: float = g.thirst_gauge - before
	g_lord.hp = 100
	before = g.thirst_gauge
	g.use_skill(g_lord, _card("drain_slash"), dummy)
	var slash_heal: int = g_lord.hp - 100
	_check(mist_fill > 0.0 and is_equal_approx(g.thirst_gauge - before, slash_heal * 2.0), "흡혈 회복만큼 참 · 흡혈 베기는 ×2 (안개 +%s · 베기 회복 %d → +%s)" % [mist_fill, slash_heal, g.thirst_gauge - before])
	before = g.thirst_gauge
	g.use_card(_card("blood_surge"))
	_check(g.thirst_gauge - before >= g.thirst_max() * g.rules.thirst_surge_ratio - 0.01, "혈액 역류: 게이지도 채움 (+%s)" % (g.thirst_gauge - before))
	# 본모습
	g.thirst_gauge = g.thirst_max() - 1.0
	_check(g.true_form_block_reason() != "" and not g.use_true_form(), "가득이 아니면 본모습 못 씀")
	g.thirst_gauge = g.thirst_max()
	g.auto_lord = true
	g._lord_auto_tick()
	_check(g.true_form_left == 0.0, "[자동]은 본모습을 안 씀")
	g.auto_lord = false
	var normal: Array = g.get_cards().map(func(s: SkillData) -> String: return s.id)
	_check(g.use_true_form() and is_equal_approx(g.true_form_left, 8.0) and g.thirst_gauge == 0.0, "6번 키 → 본모습 8초 · 게이지 0")
	var tf: Array = g.get_cards().map(func(s: SkillData) -> String: return s.id)
	_check(tf == ["tf_rend", "tf_swarm", "tf_howl", "tf_feast"] and tf != normal, "본모습 동안 카드 4장이 본모습 카드로 (%s)" % [tf])
	_check(g.use_card(_card("tf_rend"), dummy), "본모습 카드를 씀")
	g.use_skill(g_lord, _card("charm_eye"), dummy)
	_check(g.thirst_gauge == 0.0, "본모습 동안은 게이지가 안 참")
	var cost_before: int = g.hp_cost(g_lord, _card("charm_eye"))
	g.run_for(8.1)
	_check(g.true_form_left == 0.0 and g.true_form_done and g.get_cards().map(func(s: SkillData) -> String: return s.id) == normal and g.hp_cost(g_lord, _card("charm_eye")) == cost_before * 2,
		"8초 뒤 원래 카드 · 그 전투 동안 HP 비용 ×2 (%d → %d)" % [cost_before, g.hp_cost(g_lord, _card("charm_eye"))])
	# 밤 동안 이어짐: 런이 받아 두고 다음 전투에 넘김, 밤이 시작하면 0
	var run := RunState.new(load("res://data/run/stage1_field.tres"))
	run.start()
	run.prologue = false
	var fight := _logic([_unit(P, 1, _data("영주", 200, 10, 0, {"is_lord": true})), _unit(E, 0, _data("적", 10, 1, 0))])
	fight.thirst_gauge = 55.0
	run.record_battle(fight, run.make_field_encounter(["wolf"], 1, FieldLogic.Initiative.PLAYER_FIRST))
	var enc: EncounterData = run.make_field_encounter(["wolf"], 1, FieldLogic.Initiative.PLAYER_FIRST)
	_check(run.thirst_gauge == 55.0 and enc.thirst == 55.0 and BattleLogic.from_encounter(enc, run).thirst_gauge == 55.0, "전투가 끝나도 게이지는 이 밤 동안 이어짐")
	var copy := RunState.from_dict(run.plan, JSON.parse_string(JSON.stringify(run.to_dict())))
	_check(copy.thirst_gauge == 55.0, "저장 (중단 저장)에도 남음")
	run.make_night_map()
	_check(run.thirst_gauge == 0.0, "새 밤이 시작하면 0")


## C-160: 저울 −50↓ 「공포의 기운」 기본 3초 (칙령 +3) · +50↑ 「영지의 기도」 보호막 · 칙령 후보 ×1.5
func _test_scale_battle() -> void:
	# 전투 시작 약화 (edicts.dread_aura 초)
	var foe1 := _unit(E, 0, _data("적1", 500, 5, 0))
	var foe2 := _unit(E, 1, _data("적2", 500, 5, 0))
	var logic := _logic([_unit(P, 0, _data("영주", 100, 5, 0, {"is_lord": true})), foe1, foe2])
	logic.edicts = {"dread_aura": 3.0}
	logic.start()
	_check(foe1.has_status(BattleTypes.Status.WEAKEN) and foe2.has_status(BattleTypes.Status.WEAKEN) and _near(float(foe1.statuses[BattleTypes.Status.WEAKEN]), 3.0), "공포의 기운 기본: 적 전원 약화 3초")
	# 영지의 기도: HP 30% 아래로 처음 떨어질 때 보호막 10%, 한 번만
	var lord := _unit(P, 0, _data("영주", 100, 5, 0, {"is_lord": true}))
	var foe := _unit(E, 0, _data("적", 9999, 20, 0))
	var pray := _logic([lord, foe])
	pray.edicts = {"land_prayer": 10}
	var hits: Array[int] = []
	pray.hit.connect(func(_a: BattleUnit, _v: BattleUnit, amount: int, _i: Dictionary) -> void: hits.append(amount))
	lord.hp = 60
	pray.use_skill(foe, foe.data.basic_attack, lord)
	_check(lord.shield == 0 and not pray.prayer_used, "HP 30%% 위에선 기도 없음 (HP %d)" % lord.hp)
	lord.hp = 45
	pray.use_skill(foe, foe.data.basic_attack, lord)
	_check(lord.hp < 30 and lord.shield == 10 and pray.prayer_used, "HP 30%% 아래로 떨어지면 보호막 = 최대 HP 10%% (HP %d · 보호막 %d)" % [lord.hp, lord.shield])
	var hp_before: int = lord.hp
	pray.use_skill(foe, foe.data.basic_attack, lord)
	_check(lord.shield == 0 and hp_before - lord.hp == hits[-1] - 10, "보호막이 피해를 HP보다 먼저 받음 (피해 %d → HP −%d)" % [hits[-1], hp_before - lord.hp])
	lord.hp = 50
	lord.hp = 20
	pray.step()
	_check(lord.shield == 0, "밤에 한 번 (전투 안에서도 두 번째는 없음)")
	var none := _logic([_unit(P, 0, _data("영주", 100, 5, 0, {"is_lord": true})), _unit(E, 0, _data("적", 9999, 20, 0))])
	none.units[0].hp = 20
	none.step()
	_check(none.units[0].shield == 0, "저울이 +50 아래면 (land_prayer 없음) 기도 없음")
	# 런: 저울 → 전투에 넘기는 값
	var run := RunState.new(load("res://data/run/stage1_field.tres"))
	run.rng.seed = 7
	run.start()
	var t: TerritoryLogic = run.territory
	t.rule_scale = 0
	_check(not run.edict_battle_values().has("dread_aura") and not run.edict_battle_values().has("land_prayer"), "저울 0: 기본 효과 없음")
	t.rule_scale = -60
	_check(is_equal_approx(float(run.edict_battle_values().get("dread_aura", 0.0)), 3.0), "저울 −60: 칙령 없이 공포의 기운 3초")
	run.edict_set.wear(["dread_aura"])
	_check(is_equal_approx(float(run.edict_battle_values().get("dread_aura", 0.0)), run.edict_value("dread_aura") + 3.0) and is_equal_approx(run.edict_value("dread_aura"), 5.0), "칙령이 있으면 5 → 8초")
	run.edict_set.wear([])
	t.rule_scale = 60
	_check(int(run.edict_battle_values().get("land_prayer", 0)) == 10, "저울 +60: 영지의 기도 (보호막 10%)")
	run.prayer_spent = true
	_check(not run.edict_battle_values().has("land_prayer"), "그 밤에 이미 받았으면 안 넘김")
	run._reset_night_edicts()
	_check(not run.prayer_spent, "밤마다 새로")
	# 칙령 후보 가중치 (같은 등급 안에서 ×1.5) · 구석 표시
	t.rule_scale = -60
	_check(run.edict_scale_mark("dread_aura") == "☠" and run.edict_scale_mark("benevolent_lord") == "" and run.edict_scale_mark("sharp_fangs") == "", "저울 −60: 공포 쪽 4장에 ☠")
	var fear_hits: int = _count_drawn(run, run.plan.edict_fear_cards)
	t.rule_scale = 0
	var plain_hits: int = _count_drawn(run, run.plan.edict_fear_cards)
	_check(fear_hits > plain_hits, "저울 −60: 공포 쪽 카드가 더 자주 나옴 (300번 × 3장: %d > %d)" % [fear_hits, plain_hits])
	t.rule_scale = 60
	_check(run.edict_scale_mark("oath_of_loyalty") == "♥" and run.edict_scale_mark("dread_aura") == "", "저울 +60: 자애 쪽 4장에 ♥")
	var kind_hits: int = _count_drawn(run, run.plan.edict_kind_cards)
	t.rule_scale = 0
	_check(kind_hits > _count_drawn(run, run.plan.edict_kind_cards), "저울 +60: 자애 쪽 카드가 더 자주 나옴")


func _count_drawn(run: RunState, ids: PackedStringArray) -> int:
	run.rng.seed = 4242
	var n: int = 0
	for i in 300:
		for id: String in run._draw_edicts(3):
			if ids.has(id):
				n += 1
	return n
