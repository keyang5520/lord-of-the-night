extends SceneTree
## 새 전투 「어둠 속의 손」 (C-186 단계 1) 규칙: 빛 판정 · 낚아채기 · 목격 · 추적자 · 스킬 3 · 적 역할 · 상태 · 끝 3가지 · 보상 · 씨앗. 화면 없이 로직만.
## 실행: Godot_v4.7.2-stable_win64_console.exe --headless --path . --script res://tests/test_dark_battle_logic.gd

const P := BattleUnit.Team.PLAYER
const E := BattleUnit.Team.ENEMY
const FIRE := Vector2(640, 250)  # DarkStageData.fallback()의 모닥불 (반지름 150)
const DARK_SPOT := Vector2(200, 250)

var _failures: int = 0


func _init() -> void:
	_run("빛 판정: 모닥불 · 든 횃불 · 꽂힌 횃불 · 어둠 구역 · 새벽빛 겹침 순서 (2-2)", _test_light)
	_run("낚아채기: 피해 (방어 무시) · 재사용 3초 · 지닌 피 +1 / +2 · 상한 · 갈증 보너스 (2-3)", _test_snatch)
	_run("불빛 안 낚아채기: 지닌 피 −2 · 모자라면 못 씀 (2-3)", _test_snatch_lit)
	_run("목격: 같은 빛 안의 사람 적만 · 굳음 0.7초 · 달아남 · 빠져나가면 의심 (2-6)", _test_witness)
	_run("추적자: 8초에 들어옴 · 낚아챈 자리에 횃불 · 재사용 4초 (2-5)", _test_tracker)
	_run("스킬 3: 박쥐 장막 · 속삭임 · 피의 가호 (3-1)", _test_skills)
	_run("적 역할: 싸움꾼 · 빛잡이 · 불지기 · 대장 · 처음 5초 (2-5 · 2-8)", _test_roles)
	_run("동료 기본 행동 · 걷기 · 서로 밀어내기 (2-4)", _test_allies)
	_run("피해 공식 (옛 전투와 같은 함수) · 상태: 출혈 · 기절 · 약화 · 굳음 (2-7)", _test_damage_status)
	_run("끝 3가지: 승리 · 패배 · 빛에 밀려남 · 새벽빛 (2-9 · 2-10)", _test_endings)
	_run("보상: 옛 전투와 같은 값 · 뒤탈 없는 사냥 +20% (2-9)", _test_rewards)
	_run("씨앗이 같으면 결과가 같음 · 스위치 (10-3)", _test_seed_switch)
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


# ── 도우미 ────────────────────────────────────────────

## 계산하기 쉬운 규칙: 편차 · 치명타 없음, 적 HP 배율 1, 자리 흔들림 없음. 나머지는 data/battle/dark_rules.tres 그대로
func _dark() -> DarkRules:
	var d: DarkRules = DarkBattleLogic.load_rules().duplicate()
	d.damage_variance = 0.0
	d.crit_chance = 0.0
	d.enemy_hp_mult = 1.0
	d.enemy_damage_mult = 1.0
	d.spawn_jitter = 0.0
	return d


func _basic(ranged: bool = false) -> SkillData:
	var s := SkillData.new()
	s.id = "basic"
	s.display_name = "공격"
	s.is_basic_attack = true
	s.reach = BattleTypes.Reach.RANGED if ranged else BattleTypes.Reach.MELEE
	return s


func _data(unit_name: String, hp: int, atk: int, props: Dictionary = {}) -> UnitData:
	var d := UnitData.new()
	d.display_name = unit_name
	d.id = unit_name
	d.max_hp = hp
	d.attack = atk
	d.beat = 2.0
	d.basic_attack = _basic(bool(props.get("ranged", false)))
	for key: String in props:
		if key != "ranged":
			d.set(key, props[key])
	return d


func _lord(atk: int = 20) -> UnitData:
	return _data("영주", 150, atk, {"is_lord": true})


## 사람 적 (피가 있는 도적)
func _man(unit_name: String, hp: int = 200, atk: int = 10, props: Dictionary = {}) -> UnitData:
	var base: Dictionary = {"humanoid": true, "faction": "bandit", "reward_blood": 3, "reward_gold": 3, "reward_exp": 12}
	base.merge(props, true)
	return _data(unit_name, hp, atk, base)


## 전투 하나: 영주 + 동료들 vs 적들. 시작까지 해서 돌려줌 (자리는 받은 뒤 pos로 옮김)
func _logic(allies: Array, enemies: Array, blood: int = 4, d: DarkRules = null, seed_value: int = 1) -> DarkBattleLogic:
	var enc := EncounterData.new()
	var party: Array[UnitData] = [_lord()]
	for a: UnitData in allies:
		party.append(a)
	enc.party = party
	enc.party_cards = PackedStringArray(["dh_veil|dh_whisper|dh_bless"])
	var foes: Array[UnitData] = []
	for e: UnitData in enemies:
		foes.append(e)
	enc.enemies = foes
	enc.carried_blood = blood
	var logic := DarkBattleLogic.from_encounter(enc, null, d if d != null else _dark())
	logic.rng.seed = seed_value
	logic.start()
	return logic


func _foe(logic: DarkBattleLogic, i: int) -> DarkUnit:
	var n: int = 0
	for u in logic.stage_units:
		if u.team == E:
			if n == i:
				return u
			n += 1
	return null


func _ally(logic: DarkBattleLogic, i: int) -> DarkUnit:
	var n: int = 0
	for u in logic.stage_units:
		if u.team == P:
			if n == i:
				return u
			n += 1
	return null


func _skill(logic: DarkBattleLogic, id: String) -> SkillData:
	return DarkLordAi.skill_of(logic, id)


## 멀리 떨어져 서로 안 닿는 허수아비 동료 (전투가 안 끝나게)
func _dummy() -> UnitData:
	return _data("허수아비", 9999, 0, {"speed": 0.001})


# ── 테스트 ────────────────────────────────────────────

func _test_light() -> void:
	var logic := _logic([_dummy()], [_man("도적"), _man("자경단", 200, 10, {"light_role": "torch"})])
	var torch: DarkUnit = _foe(logic, 1)
	torch.pos = Vector2(200, 400)
	_check(logic.is_lit(FIRE + Vector2(100, 0)) and not logic.is_lit(FIRE + Vector2(-160, 0)), "모닥불 반지름 150 안은 불빛, 밖은 어둠")
	_check(logic.is_lit(Vector2(200, 480)) and not logic.is_lit(Vector2(200, 290)), "든 횃불 반지름 95: 든 사람 둘레가 불빛")
	torch.pos = Vector2(100, 100)
	_check(logic.is_lit(Vector2(100, 150)) and not logic.is_lit(Vector2(200, 480)), "든 횃불은 든 사람을 따라감")
	logic.add_flare(Vector2(300, 100), Vector2(800, 100))
	_check(not logic.is_lit(Vector2(300, 100)), "던진 횃불은 떨어지기 전 (0.7초)엔 빛이 아님")
	logic.run_for(0.8)
	_check(logic.is_lit(Vector2(300, 100)) and logic.is_lit(Vector2(300, 170)) and not logic.is_lit(Vector2(300, 180)), "꽂힌 횃불 반지름 75")
	logic.run_for(10.0)
	_check(not logic.is_lit(Vector2(300, 100)), "꽂힌 횃불은 10초 뒤 꺼짐")
	logic.add_dark_zone(FIRE + Vector2(100, 0))
	_check(not logic.is_lit(FIRE + Vector2(100, 0)) and logic.is_lit(FIRE + Vector2(-100, 0)), "연기 · 밤안개 > 빛: 모닥불 안이라도 어둠 구역 안은 어둠")
	logic.run_for(8.1)
	_check(logic.is_lit(FIRE + Vector2(100, 0)), "어둠 구역은 8초 뒤 걷힘")
	torch.hp = 0
	_check(not logic.is_lit(Vector2(100, 150)), "든 사람이 쓰러지면 횃불도 꺼짐")
	# 새벽빛: 45초부터 오른쪽 끝에서 초당 12
	var dawn := _logic([_dummy()], [_man("도적")])
	dawn.time = 55.0
	_check(is_equal_approx(dawn.dawn_cover(), 120.0) and dawn.is_lit(Vector2(800, 60)) and not dawn.is_lit(Vector2(700, 60)), "새벽빛: 55초에 오른쪽 120까지 불빛")
	dawn.add_dark_zone(Vector2(850, 60))
	_check(dawn.is_lit(Vector2(850, 60)), "새벽빛은 연기도 이김")
	var r: DarkRules = dawn.dark
	_check(is_equal_approx(r.dawn_from_at(-1.0), 45.0) and is_equal_approx(r.dawn_from_at(23.5), 45.0) and is_equal_approx(r.dawn_from_at(3.9), 45.0)
			and is_equal_approx(r.dawn_from_at(4.0), 30.0) and is_equal_approx(r.dawn_from_at(5.5), 15.0), "밤 시계가 새벽에 가까우면 일찍: 04:00 뒤 30초 · 05:00 뒤 15초")
	var late_enc := EncounterData.new()
	var late_party: Array[UnitData] = [_lord(), _dummy()]
	late_enc.party = late_party
	var late_foes: Array[UnitData] = [_man("도적")]
	late_enc.enemies = late_foes
	late_enc.night_hour = 4.5
	_check(is_equal_approx(DarkBattleLogic.from_encounter(late_enc, null, _dark()).dawn_from, 30.0), "전투 데이터의 밤 시계 (04:30)로 새벽빛 시작이 정해짐")
	dawn.no_dawn = true
	_check(not dawn.is_lit(Vector2(850, 60)) and dawn.dawn_seconds_left() < 0.0, "새벽빛 없는 전투 (no_enrage)")


func _test_snatch() -> void:
	var logic := _logic([_dummy()], [_man("도적", 200, 10, {"defense": 30}), _man("해골", 200, 10, {"faction": "undead", "humanoid": false})])
	var foe: DarkUnit = _foe(logic, 0)
	var bone: DarkUnit = _foe(logic, 1)
	foe.pos = DARK_SPOT
	bone.pos = DARK_SPOT + Vector2(0, 100)
	logic.carried_blood = 5
	_check(not logic.is_lit(foe.pos) and logic.snatch_block_reason(foe) == "", "어둠 속의 적은 낚아챌 수 있음")
	_check(logic.snatch(foe) and foe.hp == 160, "피해 = 영주 공격력 20 × 2.0 = 40 (방어 30 무시)")
	_check(logic.carried_blood == 6, "맞히면 지닌 피 +1")
	_check(is_equal_approx(logic.snatch_cd, 3.0) and not logic.snatch(foe) and foe.hp == 160, "재사용 3초 동안은 못 씀")
	logic.run_for(2.9)
	_check(logic.snatch_block_reason(foe) != "", "2.9초 뒤에도 아직")
	logic.run_for(0.1)
	_check(logic.snatch(bone) and bone.hp == 160 and logic.carried_blood == 6, "3초 뒤 다시 · 피 없는 적 (망자)은 지닌 피 +0")
	logic.run_for(3.0)
	foe.hp = 30
	_check(logic.snatch(foe) and not foe.is_active() and logic.carried_blood == 8, "그 타격으로 쓰러뜨리면 +2 (합쳐서)")
	# 상한 10
	var cap := _logic([_dummy()], [_man("도적")], 10)
	_foe(cap, 0).pos = DARK_SPOT
	cap.snatch(_foe(cap, 0))
	_check(cap.carried_blood == 10, "상한 10을 넘는 몫은 버려짐")
	# 갈증 보너스
	var thirsty := _logic([_dummy()], [_man("도적", 1000, 10, {"speed": 0.001})], 3)  # 맞으면 알아채고 쫓아오니 제자리에 세워 둠
	_foe(thirsty, 0).pos = DARK_SPOT
	thirsty.snatch(_foe(thirsty, 0))
	_check(_foe(thirsty, 0).hp == 1000 - 44, "지닌 피 3 이하: 낚아채기 피해 +10% (44)")
	thirsty.carried_blood = 1
	thirsty.run_for(3.0)
	thirsty.snatch(_foe(thirsty, 0))
	_check(_foe(thirsty, 0).hp == 1000 - 44 - 48, "지닌 피 1 이하: +20% (48)")
	_check(thirsty.snatches == 2 and thirsty.lit_snatches == 0, "낚아챈 횟수를 셈")


func _test_snatch_lit() -> void:
	var logic := _logic([_dummy()], [_man("도적", 1000, 10, {"speed": 0.001})], 4)
	var foe: DarkUnit = _foe(logic, 0)
	foe.pos = FIRE + Vector2(50, 0)
	_check(logic.is_lit(foe.pos) and logic.snatch(foe), "불빛 안의 적도 낚아챌 수 있음 (지닌 피 4)")
	_check(logic.carried_blood == 2 and foe.hp == 960 and logic.lit_snatches == 1, "지닌 피 −2 · 피해는 그대로 · 피는 안 참")
	logic.carried_blood = 1
	logic.run_for(3.0)
	_check(logic.snatch_block_reason(foe) != "" and not logic.snatch(foe) and logic.carried_blood == 1, "지닌 피가 2보다 적으면 불빛 안은 못 낚아챔")
	foe.pos = DARK_SPOT
	_check(logic.snatch(foe), "같은 적이 어둠으로 나오면 낚아챌 수 있음")


func _test_witness() -> void:
	var enemies: Array = [
		_man("표적", 1000), _man("곁의 도적", 300), _man("멀리 선 도적", 300),
		_data("늑대", 300, 10, {"faction": "beast"}), _man("두목", 300, 10, {"light_role": "boss"}),
		_man("정찰병", 300, 10, {"light_role": "tracker"}),
	]
	var d: DarkRules = _dark()
	d.unnoticed_seconds = 999.0  # 적이 안 움직이게
	d.tracker_enter_time = 0.0
	var logic := _logic([_dummy()], enemies, 10, d)
	_ally(logic, 0).pos = Vector2(50, 480)
	var target: DarkUnit = _foe(logic, 0)
	var near: DarkUnit = _foe(logic, 1)
	var far: DarkUnit = _foe(logic, 2)
	var wolf: DarkUnit = _foe(logic, 3)
	var boss: DarkUnit = _foe(logic, 4)
	var tracker: DarkUnit = _foe(logic, 5)
	target.pos = FIRE + Vector2(-60, 0)
	near.pos = FIRE + Vector2(0, 90)
	far.pos = Vector2(150, 250)
	wolf.pos = FIRE + Vector2(40, -40)
	boss.pos = FIRE + Vector2(80, 30)
	logic.run_for(0.1)
	tracker.pos = FIRE + Vector2(60, -80)
	tracker.post = tracker.pos
	_check(logic.witnesses_for(target) == ([near] as Array[DarkUnit]), "미리보기: 볼 사람 1명 (같은 빛 안의 사람 적만. 짐승 · 대장 · 추적자 · 빛 밖은 아님)")
	logic.snatch(target)
	_check(near.fleeing and near.frozen > 0.6, "같은 빛 안의 사람 적 = 목격자: 굳음 0.7초")
	_check(not target.fleeing and not far.fleeing and not wolf.fleeing and not boss.fleeing and not tracker.fleeing, "대상 · 빛 밖 · 짐승 · 대장 · 추적자는 목격자가 안 됨")
	var before: Vector2 = near.pos
	logic.run_for(0.6)
	_check(near.pos == before, "굳은 동안은 제자리")
	logic.run_for(1.0)
	_check(near.pos.y > before.y and is_equal_approx(near.pos.x, before.x), "굳음이 풀리면 가장 가까운 무대 끝 (아래)으로 달아남")
	var walked: float = near.pos.y - before.y
	_check(walked > 0.0 and walked <= near.speed * 0.8 * 1.0 + 0.01, "걸음 × 0.8로 (%.1f)" % walked)
	# 달아나는 중: 받는 피해 +50%
	var hp_before: int = near.hp
	logic.snatch_cd = 0.0
	near.pos = Vector2(640, 460)
	_check(not logic.is_lit(near.pos) and logic.snatch(near) and hp_before - near.hp == 60, "어둠에 들어선 목격자는 낚아챌 수 있음 · 받는 피해 +50% (60)")
	logic.run_for(2.0)
	_check(near.escaped and not near.is_active() and logic.witness_escaped == 1 and logic.get_suspicion() == 5, "무대 끝에 닿으면 빠져나감 (처치 아님) · 의심 +5")
	_check(not logic.get_defeated_enemies().has(near) and logic.get_escaped_enemies().has(near), "빠져나간 적은 쓰러뜨린 적이 아님 (전리품 없음)")
	logic.witness_escaped = 5
	_check(logic.get_suspicion() == 15, "한 전투 최대 +15")
	# 기절하면 멈춤 · 새벽빛만 있는 곳은 목격 판정 없음
	var stop := _logic([_dummy()], [_man("표적", 1000), _man("곁", 300)], 10, d)
	_foe(stop, 0).pos = FIRE
	_foe(stop, 1).pos = FIRE + Vector2(0, 100)
	stop.snatch(_foe(stop, 0))
	stop.run_for(1.0)
	stop.add_status(_foe(stop, 1), BattleTypes.Status.STUN, 2.0)
	var held: Vector2 = _foe(stop, 1).pos
	stop.run_for(1.5)
	_check(_foe(stop, 1).pos == held, "달아나는 목격자는 기절로 멈춤")
	var dawn := _logic([_dummy()], [_man("표적", 1000), _man("곁", 300)], 10, d)
	dawn.time = 60.0
	_foe(dawn, 0).pos = Vector2(860, 80)
	_foe(dawn, 1).pos = Vector2(870, 100)
	_check(dawn.is_lit(_foe(dawn, 0).pos) and dawn.witnesses_for(_foe(dawn, 0)).is_empty(), "새벽빛만 있는 곳: 불빛이지만 볼 사람 0")
	dawn.snatch(_foe(dawn, 0))
	_check(dawn.carried_blood == 8 and not _foe(dawn, 1).fleeing, "새벽빛 안에서 낚아채면 지닌 피 −2, 목격자는 없음")
	# 짐승은 목격 대신 울음
	var wolves: Array = [_data("늑대 하나", 1000, 10, {"faction": "beast", "speed": 0.001}), _data("늑대 둘", 300, 10, {"faction": "beast", "speed": 0.001}),
		_data("먼 늑대", 300, 10, {"faction": "beast", "speed": 0.001}), _man("도적", 300, 10, {"speed": 0.001})]
	var pack := _logic([_dummy()], wolves, 10, d)
	_foe(pack, 0).pos = FIRE
	_foe(pack, 1).pos = FIRE + Vector2(0, 100)
	_foe(pack, 2).pos = Vector2(100, 100)
	_foe(pack, 3).pos = Vector2(100, 400)
	pack.snatch(_foe(pack, 0))
	_check(not _foe(pack, 1).fleeing and _foe(pack, 1).status_value(BattleTypes.Status.ATK_UP) == 15 and _foe(pack, 2).status_value(BattleTypes.Status.ATK_UP) == 15,
			"불빛 안에서 낚아챈 자리 120 안에 짐승이 있으면 울음: 짐승 무리 공격 +15% (달아나지는 않음)")
	_check(_foe(pack, 3).status_value(BattleTypes.Status.ATK_UP) == 0, "사람 적은 울음 보너스를 안 받음")
	pack.run_for(6.1)
	_check(_foe(pack, 1).status_value(BattleTypes.Status.ATK_UP) == 0, "6초 뒤 끝남")
	pack.snatch_cd = 0.0
	_foe(pack, 0).pos = Vector2(200, 250)
	_foe(pack, 1).pos = Vector2(200, 300)
	pack.snatch(_foe(pack, 0))
	_check(_foe(pack, 1).status_value(BattleTypes.Status.ATK_UP) == 0, "어둠 속에서 낚아채면 울지 않음")


func _test_tracker() -> void:
	var d: DarkRules = _dark()
	d.unnoticed_seconds = 999.0
	var logic := _logic([_dummy()], [_man("도적", 5000), _man("정찰병", 300, 10, {"light_role": "tracker"})], 10, d)
	_ally(logic, 0).pos = Vector2(50, 480)
	var foe: DarkUnit = _foe(logic, 0)
	var tracker: DarkUnit = _foe(logic, 1)
	foe.pos = DARK_SPOT
	_check(not tracker.entered and not tracker.on_stage(), "추적자는 처음엔 무대에 없음")
	logic.snatch(foe)
	_check(logic.flares.is_empty(), "추적자가 오기 전엔 횃불이 안 날아옴")
	logic.run_for(7.9)
	_check(not tracker.entered, "7.9초: 아직")
	logic.run_for(0.1)
	_check(tracker.entered and tracker.on_stage(), "8초에 무대 위쪽으로 들어옴")
	logic.run_for(4.0)
	_check(tracker.pos.distance_to(tracker.post) < 7.0, "제자리 (%s)로 가서 섬" % tracker.post)
	logic.snatch(foe)
	_check(logic.flares.size() == 1 and logic.flares[0].pos == foe.pos and not logic.is_lit(foe.pos), "낚아챈 자리에 횃불을 던짐 (어둠 속 낚아채기에도) · 떨어지기 전엔 어둠")
	logic.run_for(0.8)
	_check(logic.is_lit(foe.pos), "0.7초 뒤 떨어져 반지름 75 불빛")
	logic.run_for(2.2)
	logic.snatch(foe)
	_check(logic.flares.size() == 1, "던지기 재사용 4초: 3초 뒤 낚아채기엔 안 던짐")
	logic.run_for(3.0)
	foe.pos = Vector2(200, 420)
	logic.snatch(foe)
	_check(logic.flares.size() == 2, "재사용이 차면 다시 던짐")
	_check(not tracker.can_be_lured() and logic.skill_block_reason(_skill(logic, "dh_whisper"), tracker) != "", "속삭임이 안 통함")
	var hp: int = _ally(logic, 0).hp
	_ally(logic, 0).pos = tracker.pos + Vector2(10, 0)
	logic.run_for(3.0)
	_check(_ally(logic, 0).hp == hp, "싸우지 않음 (곁의 동료를 안 때림)")
	logic.run_for(1.0)
	logic.use_skill(_skill(logic, "dh_veil"))
	_check(logic.flares.is_empty(), "박쥐 장막이 꽂힌 횃불을 없앰")


func _test_skills() -> void:
	var d: DarkRules = _dark()
	d.unnoticed_seconds = 999.0
	var enemies: Array = [_man("도적", 500), _man("자경단", 300, 10, {"light_role": "torch"}),
		_man("궁수", 300, 10, {"light_role": "keeper", "ranged": true}), _man("두목", 500, 10, {"light_role": "boss"})]
	var logic := _logic([_data("전사", 200, 10), _data("궁수", 100, 10, {"ranged": true})], enemies, 10, d)
	var veil: SkillData = _skill(logic, "dh_veil")
	var whisper: SkillData = _skill(logic, "dh_whisper")
	var bless: SkillData = _skill(logic, "dh_bless")
	_check(logic.lord_skills.size() == 3 and veil != null and whisper != null and bless != null, "스킬 칸: 박쥐 장막 · 속삭임 · 피의 가호")
	_check(veil.cost == 2 and is_equal_approx(veil.cooldown_sec, 8.0) and whisper.cost == 3 and is_equal_approx(whisper.cooldown_sec, 10.0)
			and bless.cost == 3 and is_equal_approx(bless.cooldown_sec, 9.0), "지닌 피 · 재사용 (skills.csv): 2 · 8초 / 3 · 10초 / 3 · 9초")
	for u in logic.stage_units:  # 전부 제자리에 세워 둠
		u.speed = 0.001
	var foe: DarkUnit = _foe(logic, 0)
	var torch: DarkUnit = _foe(logic, 1)
	var keeper: DarkUnit = _foe(logic, 2)
	var boss: DarkUnit = _foe(logic, 3)
	torch.pos = Vector2(200, 100)
	# 박쥐 장막
	_check(logic.is_lit(FIRE) and logic.is_lit(torch.pos), "처음엔 모닥불 · 든 횃불이 켜져 있음")
	_check(logic.use_skill(veil) and logic.carried_blood == 8, "박쥐 장막: 지닌 피 −2")
	_check(not logic.is_lit(FIRE) and not logic.is_lit(torch.pos), "모든 모닥불 · 든 횃불이 꺼짐")
	_check(logic.skill_block_reason(veil) != "" and not logic.use_skill(veil), "재사용 8초 동안은 못 씀")
	logic.run_for(5.9)
	_check(not logic.is_lit(torch.pos), "든 횃불: 5.9초엔 아직 꺼져 있음")
	logic.run_for(0.2)
	_check(logic.is_lit(torch.pos) and not logic.is_lit(FIRE), "든 횃불은 6초 뒤 다시 켜짐 · 모닥불은 아직")
	logic.run_for(2.0)
	_check(logic.is_lit(FIRE), "불지기가 8초 뒤 모닥불을 다시 지핌")
	keeper.hp = 0
	logic.use_skill(veil)
	logic.run_for(20.0)
	_check(not logic.is_lit(FIRE), "불지기가 없으면 꺼진 모닥불은 다시 안 켜짐")
	_check(logic.skill_block_reason(veil) == "", "든 횃불이 켜져 있으면 박쥐 장막을 쓸 수 있음")
	torch.hp = 0
	_check(logic.skill_block_reason(veil) != "", "끌 불이 없으면 못 씀")
	# 속삭임
	logic.carried_blood = 10
	logic.fires[0].off = false
	foe.speed = 80.0
	foe.pos = FIRE + Vector2(-30, 10)
	_check(logic.needs_target(whisper) and not logic.use_skill(whisper), "속삭임은 대상을 찍어야 함")
	_check(logic.skill_block_reason(whisper, boss) != "" and not logic.use_skill(whisper, boss), "대장은 안 넘어감")
	_check(logic.use_skill(whisper, foe) and logic.carried_blood == 7 and is_equal_approx(foe.lured, 4.0), "속삭임: 지닌 피 −3 · 4초")
	var from: Vector2 = foe.pos
	logic.run_for(4.0)
	_check(foe.pos.x < from.x - 200.0 and not logic.is_lit(foe.pos), "4초 동안 불에서 멀어져 어둠으로 걸어 나옴 (%.0f → %.0f)" % [from.x, foe.pos.x])
	_check(foe.lured <= 0.0, "4초 뒤 풀림")
	# 피의 가호
	var a: DarkUnit = _ally(logic, 0)
	var b: DarkUnit = _ally(logic, 1)
	a.hp = 100
	b.hp = 70
	logic.carried_blood = 3
	_check(logic.use_skill(bless) and a.hp == 160 and b.hp == 100 and logic.carried_blood == 0, "피의 가호: 동료 전원 HP +60 (최대 HP까지) · 지닌 피 −3")
	_check(is_equal_approx(a.haste, 5.0) and is_equal_approx(b.haste, 5.0), "5초 동안 공격이 빨라짐")
	a.attack_cd = 2.0
	logic.run_for(1.4)
	_check(a.attack_cd <= 0.0001, "공격 간격 −30%: 2초 간격이 1.4초에 참")
	logic.run_for(9.0)
	_check(logic.skill_block_reason(bless) != "" and not logic.use_skill(bless), "지닌 피가 모자라면 못 씀")
	# 안 낀 채 들어오면 시작 2
	var enc := EncounterData.new()
	var party: Array[UnitData] = [_lord(), _dummy()]
	enc.party = party
	var foes: Array[UnitData] = [_man("도적")]
	enc.enemies = foes
	var plain := DarkBattleLogic.from_encounter(enc, null, _dark())
	_check(plain.lord_skills.size() == 2 and plain.lord_skills[0].id == "dh_veil" and plain.lord_skills[1].id == "dh_bless", "스킬을 안 낀 영주: 시작 2 (박쥐 장막 · 피의 가호)")
	_check(plain.carried_blood == 0, "지닌 피 시작 값은 전투 데이터에서 (안 주면 0)")


func _test_roles() -> void:
	var enemies: Array = [_man("도적 하나", 300), _man("도적 둘", 300), _man("자경단", 300, 10, {"light_role": "torch"}),
		_man("궁수", 300, 10, {"light_role": "keeper", "ranged": true}), _man("두목", 500, 10, {"light_role": "boss"})]
	var logic := _logic([_data("전사", 5000, 0, {"speed": 0.001})], enemies, 0)
	var ally: DarkUnit = _ally(logic, 0)
	ally.pos = Vector2(60, 250)
	var a: DarkUnit = _foe(logic, 0)
	var torch: DarkUnit = _foe(logic, 2)
	var keeper: DarkUnit = _foe(logic, 3)
	var boss: DarkUnit = _foe(logic, 4)
	var spots: Array[Vector2] = []
	for u in logic.stage_units:
		spots.append(u.pos)
	_check(a.role == DarkTypes.Role.FIGHTER and torch.role == DarkTypes.Role.TORCH and keeper.role == DarkTypes.Role.KEEPER and boss.role == DarkTypes.Role.BOSS, "역할은 적 데이터의 light_role에서 (비면 싸움꾼)")
	_check(is_equal_approx(torch.torch_radius, 95.0) and keeper.home_fire == 0, "빛잡이는 횃불 (반지름 95) · 불지기는 가장 가까운 고정 빛")
	logic.run_for(4.9)
	var still: bool = true
	for i in logic.stage_units.size():
		if logic.stage_units[i].team == E and logic.stage_units[i].pos != spots[i]:
			still = false
	_check(still, "먼저 공격: 적은 처음 5초 동안 동료를 못 알아챔 (제 불 곁)")
	logic.run_for(6.0)
	_check(not logic.is_lit(a.pos) or a.pos.x < 480.0, "싸움꾼은 가까운 동료를 쫓아 어둠까지 나옴 (x %.0f)" % a.pos.x)
	_check(keeper.pos.distance_to(FIRE) < 150.0 - 40.0 + 1.0, "불지기는 제 빛 안에서만 움직임 (불에서 %.0f)" % keeper.pos.distance_to(FIRE))
	_check(boss.pos.distance_to(spots[5]) < 30.0, "대장: 부하가 남아 있으면 불 곁")
	logic.run_for(4.0)
	var leader: DarkUnit = a if torch.pos.distance_to(a.pos) < torch.pos.distance_to(_foe(logic, 1).pos) else _foe(logic, 1)
	_check(torch.pos.distance_to(leader.pos) < 70.0 and torch.pos.x > leader.pos.x - 5.0, "빛잡이는 가장 가까운 싸움꾼 뒤를 따라다님 (거리 %.0f)" % torch.pos.distance_to(leader.pos))
	_check(logic.is_lit(leader.pos), "그래서 그 싸움꾼은 불빛 안")
	a.hp = 0
	_foe(logic, 1).hp = 0
	logic.run_for(8.0)
	_check(torch.pos.distance_to(FIRE) <= 45.0, "싸움꾼이 없으면 빛잡이는 불 곁으로 (불에서 %.0f)" % torch.pos.distance_to(FIRE))
	_check(boss.pos.distance_to(spots[5]) < 30.0, "대장: 부하 (빛잡이 · 불지기)가 둘 남으면 아직 불 곁")
	torch.hp = 0
	logic.run_for(6.0)
	_check(boss.pos.x < spots[5].x - 100.0, "부하가 하나만 남으면 대장이 나옴 (x %.0f)" % boss.pos.x)
	# 대장은 맞으면 나옴 · 무대가 역할을 덮어씀
	var hurt := _logic([_data("전사", 5000, 0, {"speed": 0.001})], enemies, 0)
	_ally(hurt, 0).pos = Vector2(60, 250)
	var b2: DarkUnit = _foe(hurt, 4)
	var b2_from: Vector2 = b2.pos
	b2.hp -= 10
	hurt.run_for(8.0)
	_check(b2.pos.x < b2_from.x - 100.0, "대장은 맞으면 나옴")
	var enc: EncounterData = load("res://data/encounters/dark/test_east_camp.tres")
	var real := DarkBattleLogic.from_encounter(enc)
	real.rng.seed = 1
	real.start()
	var roles: PackedStringArray = []
	for u in real.stage_units:
		if u.team == E:
			roles.append(DarkTypes.ROLE_NAMES[u.role])
	_check(roles == PackedStringArray(["싸움꾼", "싸움꾼", "빛잡이", "불지기", "대장", "추적자"]), "시안 구성: 칼잡이 2 · 빛잡이 1 · 궁수 (불지기) 1 · 두목 (무대가 대장으로) 1 · 추적자 1 %s" % ", ".join(roles))
	_check(real.stage_units.filter(func(u: DarkUnit) -> bool: return u.team == P).size() == 3 and real.get_lord() != null and not real.stage_units.any(func(u: DarkUnit) -> bool: return u.data.is_lord),
			"동료 3 · 영주는 무대에 없음 (units에만)")
	_check(real.carried_blood == 4 and real.lord_skills.size() == 3, "지닌 피 4 · 스킬 3으로 시작")
	_check(_foe(real, 0).data.max_hp == roundi(140 * real.dark.enemy_hp_mult), "적 HP 배율은 dark_rules.tres (도적 140 × %.1f)" % real.dark.enemy_hp_mult)


func _test_allies() -> void:
	var logic := _logic([_data("전사", 500, 10), _data("궁수", 300, 10, {"ranged": true}), _data("수인", 300, 10, {"speed": 80.0})],
			[_data("과녁", 100000, 0, {"speed": 0.001})], 0)
	var melee: DarkUnit = _ally(logic, 0)
	var archer: DarkUnit = _ally(logic, 1)
	var beast: DarkUnit = _ally(logic, 2)
	var mark: DarkUnit = _foe(logic, 0)
	_check(is_equal_approx(melee.speed, 60.0) and is_equal_approx(archer.speed, 50.0) and is_equal_approx(beast.speed, 80.0), "걸음: 근접 60 · 원거리 50 · 수인 80 (데이터가 주면 그 값)")
	_check(is_equal_approx(melee.attack_range, 30.0) and is_equal_approx(archer.attack_range, 220.0), "사거리: 근접 30 · 원거리 220")
	_check(melee.pos.x < 400.0 and not logic.is_lit(melee.pos), "동료는 무대 왼쪽 어둠에서 시작")
	var from: Vector2 = melee.pos
	logic.run_for(1.0)
	_check(is_equal_approx(melee.pos.distance_to(from), 60.0), "1초에 걸음만큼 다가감 (%.1f)" % melee.pos.distance_to(from))
	logic.run_for(12.0)
	_check(melee.pos.distance_to(mark.pos) <= 31.0 and mark.hp < mark.data.max_hp, "근접은 붙어서 공격")
	_check(archer.pos.distance_to(mark.pos) > 150.0 and archer.pos.distance_to(mark.pos) <= 221.0, "원거리는 사거리 끝에서 쏨 (거리 %.0f)" % archer.pos.distance_to(mark.pos))
	_check(logic.is_lit(melee.pos), "기본 태도: 불빛 안까지 쫓음")
	var hp0: int = mark.hp
	logic.run_for(4.0)
	_check(hp0 - mark.hp == 60, "공격 간격 = 박자 2초: 4초에 세 명이 2번씩 (피해 %d)" % (hp0 - mark.hp))
	var min_gap: float = INF
	for i in logic.stage_units.size():
		for k in range(i + 1, logic.stage_units.size()):
			min_gap = minf(min_gap, logic.stage_units[i].pos.distance_to(logic.stage_units[k].pos))
	_check(min_gap >= 23.0, "서로 밀어내기: 겹치지 않음 (가장 가까운 사이 %.1f)" % min_gap)
	var inside: bool = logic.stage_units.all(func(u: DarkUnit) -> bool: return u.pos.x >= 16.0 and u.pos.x <= 884.0 and u.pos.y >= 16.0 and u.pos.y <= 500.0)
	_check(inside, "무대 밖으로 안 나감")
	melee.hp = 0
	logic.run_for(1.0)
	_check(logic.get_injured_companions().has(melee) and logic.get_result() == BattleOutcome.Result.ONGOING, "쓰러진 동료는 부상 목록에 · 남은 동료가 있으면 전투는 계속")


func _test_damage_status() -> void:
	_check(is_equal_approx(BattleOutcome.hit_damage(20.0, 1.0, 1.0, 1.0, 5.0, 0.2), 15.0), "공용 식: 20 − 방어 5 = 15")
	_check(is_equal_approx(BattleOutcome.hit_damage(20.0, 1.0, 1.0, 1.0, 50.0, 0.2), 4.0), "방어가 높아도 최소 20% (4)")
	_check(is_equal_approx(BattleOutcome.hit_damage(20.0, 1.1, 1.5, 1.5, 5.0, 0.2), 20.0 * 1.1 * 1.5 * 1.5 - 5.0), "무작위 × 약점 1.5 × 치명타 1.5 뒤에 방어를 뺌")
	var d: DarkRules = _dark()
	d.unnoticed_seconds = 0.0
	var logic := _logic([_data("전사", 1000, 20, {"defense": 4})], [_man("도적", 1000, 12, {"defense": 5, "weaknesses": [BattleTypes.Element.FIRE] as Array[BattleTypes.Element]})], 0, d)
	var ally: DarkUnit = _ally(logic, 0)
	var foe: DarkUnit = _foe(logic, 0)
	logic.attack_with(ally, ally.data.basic_attack, foe)
	_check(foe.hp == 985, "동료 → 적: 공격 20 − 방어 5 = 15")
	logic.attack_with(foe, foe.data.basic_attack, ally)
	_check(ally.hp == 992, "적 → 동료: 공격 12 − 방어 4 = 8")
	var fire := SkillData.new()
	fire.element = BattleTypes.Element.FIRE
	logic.attack_with(ally, fire, foe)
	_check(foe.hp == 985 - 25, "약점 속성 ×1.5: 30 − 5 = 25")
	# 약화
	logic.add_status(ally, BattleTypes.Status.WEAKEN, 5.0)
	logic.attack_with(ally, ally.data.basic_attack, foe)
	_check(foe.hp == 960 - 10, "약화: 공격력 ×0.75 → 15 − 5 = 10")
	ally.remove_status(BattleTypes.Status.WEAKEN)
	# 스킬의 효과 부품으로 상태가 걸림
	var stun := SkillData.new()
	var list: Array[SkillEffect] = [SkillEffect.make(BattleTypes.Effect.STUN, 0, 2.0)]
	stun.effects = list
	foe.pos = Vector2(400, 250)
	ally.pos = Vector2(380, 250)
	logic.attack_with(ally, stun, foe)
	_check(foe.has_status(BattleTypes.Status.STUN) and foe.is_held(), "기절: 스킬의 효과 부품으로 걸림")
	var ally_hp: int = ally.hp
	var foe_pos: Vector2 = foe.pos
	logic.run_for(1.9)
	_check(ally.hp == ally_hp and foe.pos.distance_to(foe_pos) < 13.0, "기절한 동안은 못 때리고 못 움직임")
	logic.run_for(2.5)
	_check(not foe.has_status(BattleTypes.Status.STUN) and ally.hp < ally_hp, "2초 뒤 풀려서 다시 때림")
	# 출혈
	var bleed := _logic([_dummy()], [_data("과녁", 1000, 0, {"speed": 0.001})], 0)
	var mark: DarkUnit = _foe(bleed, 0)
	bleed.add_status(mark, BattleTypes.Status.BLEED, 9.0)
	bleed.run_for(2.9)
	_check(mark.hp == 1000, "출혈: 3초가 되기 전엔 피해 없음")
	bleed.run_for(6.2)
	_check(mark.hp == 1000 - 30 * 3, "3초마다 최대 HP의 3% (방어 무시), 9초에 3번")
	bleed.run_for(6.0)
	_check(mark.hp == 910 and not mark.has_status(BattleTypes.Status.BLEED), "출혈이 끝나면 멈춤")
	# 굳음
	var cold := _logic([_data("전사", 1000, 10)], [_man("도적", 1000, 10)], 0, d)
	var frozen: DarkUnit = _foe(cold, 0)
	var at: Vector2 = frozen.pos
	cold.freeze(frozen, 0.7)
	cold.run_for(0.6)
	_check(frozen.pos == at and frozen.is_held(), "굳음: 0.7초 동안 제자리")
	cold.run_for(0.5)
	_check(frozen.pos != at and not frozen.is_held(), "풀리면 다시 움직임")


func _test_endings() -> void:
	var win := _logic([_dummy()], [_man("도적", 30)], 4)
	_foe(win, 0).pos = DARK_SPOT
	_check(win.get_result() == BattleOutcome.Result.ONGOING and not win.is_over(), "처음엔 진행 중")
	win.snatch(_foe(win, 0))
	_check(win.get_result() == BattleOutcome.Result.VICTORY and win.is_over() and win.extra_minutes == 0, "적이 모두 쓰러지면 승리")
	_check(win.is_clean() and win.result_title() == "뒤탈 없는 사냥", "빠져나간 적 0 · 쓰러진 동료 0 = 뒤탈 없는 사냥")
	var t: float = win.time
	win.run_for(5.0)
	_check(is_equal_approx(win.time, t) and not win.snatch(_foe(win, 0)), "끝난 뒤엔 시간이 안 흐르고 손도 못 씀")
	# 패배
	var d: DarkRules = _dark()
	d.unnoticed_seconds = 0.0
	var lose := _logic([_data("전사", 20, 1)], [_man("도적", 5000, 50)], 4, d)
	lose.run_to_end()
	_check(lose.get_result() == BattleOutcome.Result.DEFEAT and lose.get_injured_companions().size() == 1, "동료 전멸 = 패배 (%s)" % lose.time_text())
	_check(lose.get_reward_gold() == 0 and lose.get_blood_to_storage() == 0 and lose.get_reward_exp() == 0, "패배는 보상 없음")
	_check(lose.get_lord() != null and lose.get_lord().hp == 150, "영주는 무대에 없어 HP가 그대로")
	# 빛에 밀려남: 45초 + 900 ÷ 12 = 120초
	var slow := _logic([_dummy()], [_man("도적 하나", 30), _data("과녁", 100000, 0, {"speed": 0.001})], 4)
	_ally(slow, 0).pos = Vector2(40, 480)
	_foe(slow, 0).pos = DARK_SPOT
	_foe(slow, 1).pos = Vector2(880, 480)
	slow.snatch(_foe(slow, 0))
	_check(is_equal_approx(slow.dawn_seconds_left(), 120.0 - slow.time), "새벽빛이 다 덮기까지 120초")
	slow.run_for(119.5)
	_check(slow.get_result() == BattleOutcome.Result.ONGOING, "119.5초: 아직")
	slow.run_to_end()
	_check(slow.get_result() == BattleOutcome.Result.RETREAT and is_equal_approx(slow.time, 120.0), "새벽빛이 무대를 다 덮으면 빛에 밀려남 (%.1f초)" % slow.time)
	_check(slow.extra_minutes == 60, "철수: 밤 시간 +60분")
	_check(slow.get_blood_to_storage() == 3 and slow.get_reward_gold() == 3 and slow.get_reward_exp() == 12, "그때까지 쓰러뜨린 적의 보상만")
	_check(not slow.is_clean(), "철수는 뒤탈 없는 사냥이 아님")
	# 새벽빛 없음 · 동료 없는 전투
	var enc := EncounterData.new()
	var party: Array[UnitData] = [_lord()]
	enc.party = party
	var foes: Array[UnitData] = [_data("과녁", 100000, 0, {"speed": 0.001})]
	enc.enemies = foes
	enc.no_enrage = true
	var alone := DarkBattleLogic.from_encounter(enc, null, _dark())
	alone.run_for(200.0)
	_check(alone.get_result() == BattleOutcome.Result.ONGOING, "새벽빛 없는 전투 (no_enrage) · 동료 없는 전투는 패배 · 철수 없이 계속")


func _test_rewards() -> void:
	var foes: Array = [_man("도적", 30, 10, {"reward_items": PackedStringArray(["가죽 1"])}), _man("궁수", 30, 10, {"reward_blood": 4, "reward_gold": 6, "reward_exp": 16, "reward_items": PackedStringArray(["가죽 1", "고기 2"])}),
		_man("놓친 자", 300, 10, {"reward_blood": 9, "reward_gold": 9, "reward_exp": 9})]
	var logic := _logic([_data("전사", 500, 0, {"speed": 0.001}), _data("쓰러질 동료", 50, 0, {"speed": 0.001})], foes, 10)
	for i in 2:
		_foe(logic, i).pos = DARK_SPOT + Vector2(0, i * 60)
		logic.snatch_cd = 0.0
		logic.snatch(_foe(logic, i))
	_ally(logic, 1).hp = 0
	var lost: DarkUnit = _foe(logic, 2)
	lost.escaped = true
	logic.witness_escaped = 1
	logic.run_for(0.1)
	_check(logic.get_result() == BattleOutcome.Result.VICTORY, "남은 적이 빠져나가도 승리")
	# 같은 결과의 옛 전투
	var old_units: Array[BattleUnit] = []
	for u in logic.units:
		var copy := BattleUnit.new(u.data, u.team, 0 if u.team == P else 1)
		copy.hp = u.hp
		copy.escaped = u.escaped
		old_units.append(copy)
	var old := BattleLogic.new(old_units, logic.rules)
	_check(old.get_result() == BattleOutcome.Result.VICTORY, "같은 판을 옛 전투로 (승리)")
	_check(logic.get_reward_blood() == old.get_reward_blood() and logic.get_reward_blood() == 7, "피: 쓰러뜨린 적의 reward_blood 합 (옛 %d = 새 %d, 빠져나간 적은 없음)" % [old.get_reward_blood(), logic.get_reward_blood()])
	_check(logic.get_blood_to_storage() == old.get_blood_to_storage(), "영지로 가는 피가 같음")
	_check(logic.get_reward_gold() == old.get_reward_gold() and logic.get_reward_gold() == 9, "금화가 같음 (%d)" % logic.get_reward_gold())
	_check(logic.get_reward_exp() == old.get_reward_exp() and logic.get_reward_exp() == 28, "경험치가 같음 (%d)" % logic.get_reward_exp())
	_check(logic.get_reward_items() == old.get_reward_items() and logic.get_reward_items() == PackedStringArray(["가죽 2", "고기 2"]), "아이템이 같음 %s" % ", ".join(logic.get_reward_items()))
	_check(logic.exp_for(_ally(logic, 1)) == old.exp_for(old_units[2]) and logic.exp_for(_ally(logic, 1)) == 14, "쓰러진 동료는 경험치 절반")
	logic.gold_mult = 1.5
	logic.blood_mult = 1.5
	old.gold_mult = 1.5
	old.blood_mult = 1.5
	_check(logic.get_reward_gold() == old.get_reward_gold() and logic.get_reward_blood() == old.get_reward_blood(), "방향 배율 (금화 · 피 ×1.5)도 같음")
	_check(logic.get_escaped_enemies().size() == 1 and logic.get_looted_enemies().size() == 2 and logic.get_injured_companions().size() == 1, "밖이 읽는 목록: 빠져나감 1 · 전리품 2 · 부상 1")
	# 영지 단계 표 (C-050)도 같은 함수
	logic.blood_stage = 2
	old.blood_stage = 2
	logic.blood_mult = 1.0
	old.blood_mult = 1.0
	_check(logic.get_reward_blood() == old.get_reward_blood() and logic.get_reward_blood() == 6, "영지 단계 2: 사람 3 × 2명 = 6 (옛 식 그대로)")
	# 뒤탈 없는 사냥 +20%
	var clean := _logic([_dummy()], [_man("도적", 30, 10, {"reward_blood": 10})], 4)
	_foe(clean, 0).pos = DARK_SPOT
	clean.snatch(_foe(clean, 0))
	_check(clean.is_clean() and clean.get_reward_blood() == 12 and clean.get_blood_to_storage() == 12, "뒤탈 없는 사냥: 그 전투 피 보상 +20% (10 → 12)")
	_check(clean.carried_blood == 6, "지닌 피는 영지로 가는 피와 따로 셈 (4 + 2)")


func _fight(seed_value: int, policy: DarkTypes.Policy) -> String:
	var logic := DarkBattleLogic.from_encounter(load("res://data/encounters/dark/test_east_camp.tres"))
	logic.rng.seed = seed_value
	logic.ai_policy = policy
	logic.run_to_end()
	var parts: PackedStringArray = ["%d" % logic.get_result(), "%.1f" % logic.time, "b%d" % logic.carried_blood]
	for u in logic.stage_units:
		parts.append("%d@%.2f,%.2f" % [u.hp, u.pos.x, u.pos.y])
	return ":".join(parts)


func _test_seed_switch() -> void:
	var same: int = 0
	var seen: Dictionary = {}
	for seed_value in range(1, 6):
		var a: String = _fight(seed_value, DarkTypes.Policy.CAREFUL)
		if a == _fight(seed_value, DarkTypes.Policy.CAREFUL):
			same += 1
		seen[a] = true
	_check(same == 5, "같은 씨앗 = 같은 결과 (HP · 자리 · 시간 · 지닌 피까지, 5 / 5)")
	_check(seen.size() >= 4, "씨앗이 다르면 판이 달라짐 (%d가지)" % seen.size())
	_check(_fight(3, DarkTypes.Policy.NONE) == _fight(3, DarkTypes.Policy.NONE), "손 안 씀도 같은 씨앗 = 같은 결과")
	var rules: BattleRules = load("res://data/battle/rules.tres")
	_check(rules.dark_kinds == PackedStringArray(["test"]), "스위치 dark_kinds = [\"test\"] (단계 1)")
	_check(DarkBattleLogic.switched("test") and not DarkBattleLogic.switched("night") and not DarkBattleLogic.switched("crusade"), "test만 새 전투, 나머지 종류는 옛 전투")
	var enc: EncounterData = load("res://data/encounters/dark/test_east_camp.tres")
	var logic: BattleOutcome = DarkBattleLogic.from_encounter(enc)
	_check(logic is BattleOutcome and BattleLogic.from_encounter(load("res://data/encounters/stage1_01.tres")) is BattleOutcome, "옛 · 새 전투 둘 다 BattleOutcome (밖이 읽는 결과 틀)")
