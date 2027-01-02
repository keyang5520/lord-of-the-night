extends SceneTree
## 변형한 영주 스킬 15: 같은 자리에서 보통 스킬과 변형 스킬을 써서 실제 효과가 달라지는지. 화면 없이 로직만.
## 실행: python tests/run_tests.py test_skill_forms

const E := BattleUnit.Team.ENEMY
const FIRE := Vector2(640, 250)

var _failures: int = 0


func _init() -> void:
	for formed: bool in [false, true]:
		print("[%s]" % ("변형" if formed else "보통"))
		_strokes(formed)
		_veils(formed)
		_lures(formed)
		_rules(formed)
	print("\n%s" % ("모두 통과" if _failures == 0 else "실패 %d" % _failures))
	quit(0 if _failures == 0 else 1)


func _check(got: Variant, want: Variant, label: String) -> void:
	print("  %s %s: %s" % ["ok  " if got == want else "FAIL (%s)" % want, label, got])
	if got != want:
		_failures += 1


func _data(unit_name: String, hp: int, props: Dictionary) -> UnitData:
	var d := UnitData.new()
	d.display_name = unit_name
	d.id = unit_name
	d.max_hp = hp
	d.attack = 10
	d.beat = 2.0
	var basic := SkillData.new()
	basic.is_basic_attack = true
	d.basic_attack = basic
	for key: String in props:
		d.set(key, props[key])
	return d


## 영주 + 동료 둘 vs 도적 (spots마다 하나). 스킬 id를 변형하거나 그대로 듦
func _logic(id: String, formed: bool, spots: Array, foe: Dictionary = {}) -> DarkBattleLogic:
	var rules: DarkRules = DarkRules.kept().duplicate()
	for zero: String in ["damage_variance", "crit_chance", "spawn_jitter", "attack_start_jitter"]:
		rules.set(zero, 0.0)
	rules.enemy_hp_mult = 1.0
	rules.unnoticed_seconds = 999.0
	var enc := EncounterData.new()
	enc.party = [_data("영주", 150, {"is_lord": true}), _data("가", 200, {"speed": 0.001}), _data("나", 200, {"speed": 0.001})] as Array[UnitData]
	enc.party_cards = PackedStringArray([id])
	var foes: Array[UnitData] = []
	for i in spots.size():
		var props: Dictionary = {"humanoid": true, "faction": "bandit", "speed": 0.001}
		props.merge(foe, true)
		foes.append(_data("도적%d" % i, 1000, props))
	enc.enemies = foes
	enc.carried_blood = 5
	var logic := DarkBattleLogic.from_encounter(enc, null, rules)
	logic.rng.seed = 1
	logic.start()
	if formed:
		logic.lord_skills[0] = LordTraining.evolved_form(logic.lord_skills[0])
	for i in spots.size():
		_foes(logic)[i].pos = spots[i]
	for i in 2:
		_mates(logic)[i].pos = Vector2(40 + 40 * i, 475)
	return logic


func _foes(logic: DarkBattleLogic) -> Array:
	return logic.stage_units.filter(func(u: DarkUnit) -> bool: return u.team == E)


func _mates(logic: DarkBattleLogic) -> Array:
	return logic.stage_units.filter(func(u: DarkUnit) -> bool: return u.is_ally())


func _count(logic: DarkBattleLogic, is_so: Callable) -> int:
	return _foes(logic).filter(is_so).size()


var _lost_by: Dictionary = {}


func _strokes(formed: bool) -> void:
	# 가로 선 위 둘 (하나는 한가운데) · 세로로만 닿는 하나
	var logic := _logic("dh_stroke", formed, [Vector2(150, 250), Vector2(250, 250), Vector2(250, 310)])
	var view: Dictionary = logic.stroke_preview(Vector2(100, 250), Vector2(400, 250))
	_check((view.hits as Array).size(), 2, "한 획: 미리보기의 벨 적")
	_check((view.cuts as Array).size(), 2 if formed else 1, "한 획: 긋는 수 (둘째는 되짚어 긋기)")
	logic.use_skill(logic.lord_skills[0], null, Vector2(100, 250), Vector2(400, 250))
	var lost: Array = _foes(logic).map(func(u: DarkUnit) -> int: return 1000 - u.hp)
	_check(lost[0], lost[1], "선 위의 둘이 똑같이 베임")
	_check(lost[2], 0, "선에서 먼 적은 안 베임")
	_lost_by[formed] = lost[0]
	if _lost_by.size() == 2:
		_check(roundi(float(_lost_by[true]) / _lost_by[false]), 2, "되짚은 획까지 두 번 베임")
	logic = _logic("dh_mark", formed, [Vector2(100, 200), Vector2(200, 200), Vector2(300, 200), Vector2(100, 400), Vector2(300, 400)])
	logic.use_skill(logic.lord_skills[0], _foes(logic)[0])
	_check(_count(logic, func(u: DarkUnit) -> bool: return u.marked > 0.0), 5 if formed else 3, "피의 표식: 표식")
	logic = _logic("dh_trail", formed, [FIRE, FIRE + Vector2(40, 0), Vector2(100, 200)])
	logic.use_skill(logic.lord_skills[0])
	_check(logic.dark_zones.size(), 2 if formed else 0, "붉은 자국: 바로 생긴 어둠")
	logic = _logic("dh_fang", formed, [Vector2(150, 250), Vector2(220, 250)])
	logic.use_skill(logic.lord_skills[0], _foes(logic)[0])
	_check(_count(logic, func(u: DarkUnit) -> bool: return u.hp < 1000), 2 if formed else 1, "남김없이: 물린 적")


func _veils(formed: bool) -> void:
	var logic := _logic("dh_veil", formed, [FIRE + Vector2(20, 0), Vector2(100, 200)])
	logic.use_skill(logic.lord_skills[0])
	_check(_count(logic, func(u: DarkUnit) -> bool: return u.marked > 0.0), 1 if formed else 0, "박쥐 장막: 표식")
	logic = _logic("dh_eclipse", formed, [FIRE + Vector2(20, 0), Vector2(100, 200)])
	logic.use_skill(logic.lord_skills[0], null, FIRE)
	_check(_count(logic, func(u: DarkUnit) -> bool: return u.marked > 0.0), 1 if formed else 0, "달 가리기: 표식")
	logic = _logic("dh_mist", formed, [FIRE + Vector2(20, 0), Vector2(100, 200)])
	logic.use_skill(logic.lord_skills[0], null, FIRE)
	_check(_count(logic, func(u: DarkUnit) -> bool: return u.frozen > 0.0), 1 if formed else 0, "피안개: 굳은 적")
	logic = _logic("dh_snuff", formed, [Vector2(150, 200), Vector2(250, 200), Vector2(150, 450)], {"light_role": "torch"})
	logic.use_skill(logic.lord_skills[0], _foes(logic)[0])
	_check(_count(logic, func(u: DarkUnit) -> bool: return u.torch_off > 0.0), 2 if formed else 1, "불씨 삼키기: 꺼진 횃불")
	_check(logic.carried_blood, 7 if formed else 6, "불씨 삼키기: 지닌 피")


func _lures(formed: bool) -> void:
	for id: String in ["dh_whisper", "dh_puppet"]:
		var logic := _logic(id, formed, [Vector2(300, 200), Vector2(360, 200), Vector2(800, 400)])
		logic.use_skill(logic.lord_skills[0], _foes(logic)[0])
		_check(_count(logic, func(u: DarkUnit) -> bool: return u.lured > 0.0 or u.puppet > 0.0), 2 if formed else 1, "%s: 걸린 적" % id)
	var rope := _logic("dh_tether", formed, [FIRE + Vector2(-80, 0), FIRE + Vector2(0, -80)])
	var before: Array = _foes(rope).map(func(u: DarkUnit) -> Vector2: return u.pos)
	rope.use_skill(rope.lord_skills[0], _foes(rope)[0], _foes(rope)[0].pos + Vector2(0, -150))
	rope.run_for(0.6)
	var moved: int = 0
	for i in 2:
		moved += 1 if _foes(rope)[i].pos.distance_to(before[i]) > 60.0 else 0
	_check(moved, 2 if formed else 1, "내던지기: 날아간 적")


func _rules(formed: bool) -> void:
	var logic := _logic("dh_bless", formed, [Vector2(700, 400)])
	_mates(logic)[0].hp = 190
	logic.use_skill(logic.lord_skills[0])
	_check(_mates(logic)[0].hp, 200, "피의 가호: 회복")
	_check(_mates(logic)[0].shield, 35 if formed else 0, "피의 가호: 넘친 회복 → 방패")
	_check(_mates(logic)[1].shield, 40 if formed else 0, "피의 가호: 방패는 최대 HP의 20%까지")
	logic = _logic("dh_dread", formed, [FIRE, Vector2(100, 200)])
	_check(logic.use_skill(logic.lord_skills[0]), formed, "돌아보지 마: 달아나는 적이 없어도 씀")
	_check(_count(logic, func(u: DarkUnit) -> bool: return u.frozen > 0.0 and not logic.unit_lit(u)), 1 if formed else 0, "돌아보지 마: 불빛 안에서 굳은 적")
	logic = _logic("dh_frenzy", formed, [Vector2(150, 200), Vector2(700, 400)])
	logic.use_skill(logic.lord_skills[0])
	var left: float = logic.frenzy_left
	logic.damage(_foes(logic)[0], 9999, null, {})
	_check(logic.frenzy_left > left, formed, "붉은 밤: 쓰러지면 길어짐")
	logic = _logic("dh_oath", formed, [Vector2(700, 400)])
	_check(logic.skill_target_kind(logic.lord_skills[0]), "none" if formed else "ally", "서약의 잔: 고르기")
	logic.use_skill(logic.lord_skills[0])
	_check(_mates(logic).map(func(u: DarkUnit) -> int: return u.hp), [180, 180] if formed else [140, 200], "서약의 잔: 낸 HP")
	_check(logic.carried_blood, 8, "서약의 잔: 지닌 피는 같음")
