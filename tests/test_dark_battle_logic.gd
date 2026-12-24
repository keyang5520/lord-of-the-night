extends SceneTree
## 새 전투 「어둠 속의 손」 (C-203 단계 1) 규칙: 빛 판정 · 낚아채기 · 목격 · 추적자 · 스킬 3 · 적 역할 · 상태 · 끝 3가지 · 보상 · 씨앗. 화면 없이 로직만.
## 실행: Godot_v4.7.2-stable_win64_console.exe --headless --path . --script res://tests/test_dark_battle_logic.gd

const P := BattleUnit.Team.PLAYER
const E := BattleUnit.Team.ENEMY
const FIRE := Vector2(640, 250)  # DarkStageData.fallback()의 모닥불 (반지름 150)
const DARK_SPOT := Vector2(200, 250)

var _failures: int = 0


func _init() -> void:
	_run("빛 판정: 모닥불 · 든 횃불 · 꽂힌 횃불 · 어둠 구역 · 새벽빛 겹침 순서 (2-2)", _test_light)
	_run("낚아채기: 피해 (방어 무시) · 재사용 3초 · 지닌 피 +1 / +2 · 상한 · 갈증 보너스 (2-3)", _test_snatch)
	_run("참았다 낚아채기: 참은 만큼 세짐 (3초에 최대 ×2) · 쓰면 0부터 · 끄면 그대로", _test_snatch_wait)
	_run("불빛 안 낚아채기: 드러남 → 그 빛 안의 적에게 맞음 · 영주 HP 0 = 쫓겨 돌아옴 (C-204)", _test_snatch_lit)
	_run("드러남 (C-204): 불빛 안 낚아채기 → 그 빛 안의 적이 영주를 침 · 어둠 속은 안 맞음 · HP 0 = 쫓겨 돌아옴", _test_exposed)
	_run("목격: 같은 빛 안의 사람 적만 · 굳음 0.7초 · 달아남 · 빠져나가면 의심 (2-6)", _test_witness)
	_run("추적자: 8초에 들어옴 · 낚아챈 자리에 횃불 · 재사용 4초 (2-5)", _test_tracker)
	_run("스킬 3: 박쥐 장막 · 속삭임 · 피의 가호 (3-1)", _test_skills)
	_run("적 역할: 싸움꾼 · 빛잡이 · 불지기 · 대장 · 처음 5초 (2-5 · 2-8)", _test_roles)
	_run("동료 기본 행동 · 걷기 · 서로 밀어내기 (2-4)", _test_allies)
	_run("피해 공식 (옛 전투와 같은 함수) · 상태: 출혈 · 기절 · 약화 · 굳음 (2-7)", _test_damage_status)
	_run("끝 3가지: 승리 · 패배 · 빛에 밀려남 · 새벽빛 (2-9 · 2-10)", _test_endings)
	_run("보상: 옛 전투와 같은 값 · 뒤탈 없는 사냥 +20% (2-9)", _test_rewards)
	_run("단계 2 · 동료 재주 5 (4-2): 덫 · 끌어내기 · 횃불 쏘기 · 붙잡기 · 응급 처치 · 향", _test_talents)
	_run("단계 2 · 태도 2 · 표적 · 되받아침 · 특성 (2-4 · 4-1)", _test_orders)
	_run("단계 2 · 아이템 · 제압 (2-12 · 2-3)", _test_items_subdue)
	_run("단계 2 · 시작 셋 · 도망꾼 · 화약 · 달빛 · 왼쪽 어둠 (2-8 · 5-1 · 5-2 · 8-1)", _test_starts_roles)
	_run("지는 조건 = 영주 HP 0 하나 · 동료 전멸 뒤 적이 영주에게 덤빔 · 마지막 사람 적 (C-204 덧붙임)", _test_lord_alone)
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
	d.attack_start_jitter = 0.0
	d.lord_hit_mult = 1.0
	d.lord_exposed_sec = 1.5
	d.ai_bless_one_ratio = 0.0
	d.ai_spare_blood = 0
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
	torch.pos = Vector2(100, 480)  # 횃불을 든 채 다가온 빛잡이 (C-263)는 치워 둠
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
	_check(is_equal_approx(logic.snatch_cd, 1.5) and not logic.snatch(foe) and foe.hp == 160, "재사용 1.5초 동안은 못 씀")
	logic.run_for(1.4)
	_check(logic.snatch_block_reason(foe) != "", "1.4초 뒤에도 아직")
	logic.run_for(0.1)
	_check(logic.snatch(bone) and bone.hp == 160 and logic.carried_blood == 6, "1.5초 뒤 다시 · 피 없는 적 (망자)은 지닌 피 +0")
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
	thirsty.run_for(1.5)
	thirsty.snatch(_foe(thirsty, 0))
	_check(_foe(thirsty, 0).hp == 1000 - 44 - 48, "지닌 피 1 이하: +20% (48)")
	_check(thirsty.snatches == 2 and thirsty.lit_snatches == 0, "낚아챈 횟수를 셈")


func _test_snatch_wait() -> void:
	var logic := _logic([_dummy()], [_man("도적", 2000, 10, {"speed": 0.001})], 5)
	var foe: DarkUnit = _foe(logic, 0)
	foe.pos = DARK_SPOT
	var usual: DarkRules = logic.dark
	logic.dark = usual.duplicate()
	logic.dark.snatch_wait_max = 1.0
	logic.dark.snatch_wait_seconds = 3.0
	_check(logic.snatch(foe) and foe.hp == 1960, "참지 않으면 그대로 (40)")
	logic.run_for(1.5)
	_check(is_equal_approx(logic.snatch_wait_mult(), 1.0) and logic.snatch_block_reason(foe) == "", "재사용이 막 끝났을 때는 ×1")
	logic.run_for(1.5)
	_check(absf(logic.snatch_wait_mult() - 1.5) < 0.01, "1.5초 참으면 ×1.5 (×%.2f)" % logic.snatch_wait_mult())
	logic.run_for(4.0)
	_check(is_equal_approx(logic.snatch_wait_mult(), 2.0), "아무리 참아도 ×2까지")
	logic.carried_blood = 5
	var before: int = foe.hp
	_check(logic.snatch(foe) and before - foe.hp == 80, "다 참은 낚아채기 피해 80")
	_check(is_equal_approx(logic.snatch_wait_mult(), 1.0) and logic.snatch_wait <= 0.0, "쓰면 0부터 다시")
	logic.dark.snatch_wait_max = 0.0
	logic.run_for(8.0)
	_check(is_equal_approx(logic.snatch_wait_mult(), 1.0), "최대 배율 0이면 규칙이 꺼짐")


func _test_snatch_lit() -> void:
	var logic := _logic([_dummy()], [_man("도적", 1000, 10, {"speed": 0.001})], 4)
	var foe: DarkUnit = _foe(logic, 0)
	foe.pos = FIRE + Vector2(50, 0)
	_check(logic.is_lit(foe.pos) and logic.snatch(foe), "불빛 안의 적도 낚아챌 수 있음 (지닌 피 4)")
	_check(logic.carried_blood == 4 and foe.hp == 960 and logic.lit_snatches == 1, "지닌 피 값 없음 (C-204) · 피해는 그대로 · 피는 안 참")
	logic.carried_blood = 1
	logic.run_for(3.0)
	_check(logic.snatch_block_reason(foe) == "" and is_equal_approx(logic.lord_exposed, 0.0), "지닌 피가 적어도 불빛 안을 낚아챌 수 있음 · 드러남은 1.5초 뒤 끝남")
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
	logic.dark.lord_exposed_sec = 0.0  # 여기선 달아나는 걸음만 봄 (드러난 영주를 먼저 치는 것은 _test_exposed)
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
	logic.snatch_wait = 0.0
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
	_check(dawn.carried_blood == 10 and not _foe(dawn, 1).fleeing and dawn.get_lord().hp == 150, "새벽빛만 있는 곳: 목격자도 · 영주를 때릴 적도 없음")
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
	var heard := _logic([_data("전사", 5000, 5, {"speed": 0.001})], [_man("맞는 놈"), _man("옆 놈"), _man("먼 놈")])
	_foe(heard, 0).pos = Vector2(500, 250)
	_foe(heard, 1).pos = Vector2(560, 250)
	_foe(heard, 2).pos = Vector2(800, 250)
	heard.attack_with(_ally(heard, 0), _ally(heard, 0).data.basic_attack, _foe(heard, 0))
	_check(_foe(heard, 0).noticed and _foe(heard, 1).noticed and not _foe(heard, 2).noticed, "제 편이 동료에게 맞으면 옆 (120 안)의 적도 바로 알아챔 (C-263)")
	logic.run_for(6.0)
	_check(not logic.is_lit(a.pos) or a.pos.x < 480.0, "싸움꾼은 가까운 동료를 쫓아 어둠까지 나옴 (x %.0f)" % a.pos.x)
	_check(keeper.pos.distance_to(FIRE) > 150.0 - 40.0 and logic._keeper_leaves(keeper, logic._nearest_foe(keeper)), "근접 불지기는 불가에서 바라만 보지 않고 나옴 (C-263, 불에서 %.0f)" % keeper.pos.distance_to(FIRE))
	_check(boss.pos.distance_to(spots[5]) < 30.0, "대장: 부하가 남아 있으면 불 곁")
	logic.run_for(4.0)
	var leader: DarkUnit = a if torch.pos.distance_to(a.pos) < torch.pos.distance_to(_foe(logic, 1).pos) else _foe(logic, 1)
	_check(torch.pos.distance_to(leader.pos) < 70.0 and torch.pos.x > leader.pos.x - 5.0, "빛잡이는 가장 가까운 싸움꾼 뒤를 따라다님 (거리 %.0f)" % torch.pos.distance_to(leader.pos))
	_check(logic.is_lit(leader.pos), "그래서 그 싸움꾼은 불빛 안")
	a.hp = 0
	_foe(logic, 1).hp = 0
	logic.run_for(8.0)
	_check(torch.pos.distance_to(logic._nearest_foe(torch).pos) <= torch.attack_range + 5.0 and torch.acted_at > logic.time - 5.0, "싸움꾼이 없으면 빛잡이도 횃불을 든 채 덤빔 (C-263)")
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
	var enc: EncounterData = load("res://tests/fixtures/dark_east_camp.tres")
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
	_check(lose.get_result() == BattleOutcome.Result.DEFEAT and lose.lord_down and lose.get_injured_companions().size() == 1, "동료가 다 쓰러진 뒤 적이 영주에게 덤벼 영주 HP 0 = 패배 (%s)" % lose.time_text())
	_check(lose.get_reward_gold() == 0 and lose.get_blood_to_storage() == 0 and lose.get_reward_exp() == 0, "패배는 보상 없음")
	_check(lose.get_lord() != null and lose.get_lord().hp == 0, "지는 조건은 영주 HP 0 하나")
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
	var logic := DarkBattleLogic.from_encounter(load("res://tests/fixtures/dark_east_camp.tres"))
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
	_check(rules.dark_kinds == PackedStringArray(["test", "night", "prologue", "strong", "finale", "crusade", "counter", "day_event"]), "스위치 dark_kinds = 여덟 종류 모두 (단계 5)")
	_check(DarkBattleLogic.switched("test") and DarkBattleLogic.switched("night") and DarkBattleLogic.switched("prologue") and DarkBattleLogic.switched("strong") and DarkBattleLogic.switched("finale") and DarkBattleLogic.switched("crusade") and DarkBattleLogic.switched("counter") and DarkBattleLogic.switched("day_event") and not DarkBattleLogic.switched("없는_종류"), "모든 전투 종류가 새 전투 (옛 전투는 스위치를 끈 옛 테스트만)")
	DarkBattleLogic.kinds_override = PackedStringArray()
	_check(not DarkBattleLogic.switched("night"), "테스트가 스위치를 고정할 수 있음 (옛 전투를 보는 옛 테스트용)")
	DarkBattleLogic.kinds_override = null
	var enc: EncounterData = load("res://tests/fixtures/dark_east_camp.tres")
	var logic: BattleOutcome = DarkBattleLogic.from_encounter(enc)
	_check(logic is BattleOutcome and BattleLogic.from_encounter(load("res://data/encounters/stage1_01.tres")) is BattleOutcome, "옛 · 새 전투 둘 다 BattleOutcome (밖이 읽는 결과 틀)")


func _exposed_logic() -> DarkBattleLogic:
	var d: DarkRules = _dark()
	d.unnoticed_seconds = 999.0
	var enemies: Array = [_man("표적", 1000, 10, {"speed": 0.001}), _man("두목", 500, 30, {"light_role": "boss", "ranged": true, "speed": 0.001}),
		_data("곁의 늑대", 300, 20, {"faction": "beast", "speed": 0.001}), _data("먼 늑대", 300, 20, {"faction": "beast", "speed": 0.001}),
		_data("어둠 속 늑대", 300, 20, {"faction": "beast", "speed": 0.001}), _man("본 도적", 300, 40, {"ranged": true, "speed": 0.001})]
	var logic := _logic([_dummy()], enemies, 4, d)
	_ally(logic, 0).pos = Vector2(40, 480)
	_foe(logic, 0).pos = FIRE
	_foe(logic, 1).pos = FIRE + Vector2(100, 0)
	_foe(logic, 2).pos = FIRE + Vector2(0, 26)
	_foe(logic, 3).pos = FIRE + Vector2(-100, 60)
	_foe(logic, 4).pos = Vector2(200, 100)
	_foe(logic, 5).pos = FIRE + Vector2(60, -80)
	return logic


func _test_exposed() -> void:
	var logic := _exposed_logic()
	var lord: BattleUnit = logic.get_lord()
	var target: DarkUnit = _foe(logic, 0)
	_check(lord != null and lord.hp == 150 and not logic.stage_units.has(lord), "영주 HP가 있음 (150) · 무대 위 유닛은 아님")
	var hitters: Array[DarkUnit] = logic.attackers_for(target)
	_check(hitters.size() == 4 and hitters.has(_foe(logic, 1)) and hitters.has(_foe(logic, 2)) and hitters.has(_foe(logic, 3)) and hitters.has(_foe(logic, 5)),
			"미리보기: 때릴 적 4명 (같은 빛 안의 대장 · 짐승 · 사람 적 — 누구나 침. 대상 · 빛 밖은 아님)")
	_check(logic.witnesses_for(target).size() == 1, "볼 사람 1명 (사람 적)")
	_check(logic.snatch(target) and logic.carried_blood == 4, "불빛 안 낚아채기: 지닌 피 값 없음")
	_check(is_equal_approx(logic.lord_exposed, 1.5) and logic.lord_spot == target.pos, "그 자리에 1.5초 드러남")
	_check(not _foe(logic, 5).fleeing and _foe(logic, 5).strike_first, "사람 적도 달아나기 전에 먼저 영주를 침")
	logic.run_for(0.1)
	_check(_foe(logic, 5).fleeing and not _foe(logic, 5).strike_first, "사람 적 (원거리 40)은 한 대 치고 → 굳어 달아남 (목격 · 의심은 그대로)")
	_check(lord.hp == 150 - 40 - 30 - 23 and logic.lord_hits == 3, "원거리 (대장 30)는 바로 · 근접은 사거리 안의 늑대만 (울음 +15%% → 23): 영주 HP %d" % lord.hp)
	logic.run_for(1.0)
	_check(lord.hp == 57, "한 번 드러날 때 한 번씩만 맞음")
	logic.run_for(0.5)
	_check(is_equal_approx(logic.lord_exposed, 0.0), "1.5초 뒤 다시 어둠 속")
	logic.run_for(3.0)
	_foe(logic, 4).hp = 1000
	logic.snatch(_foe(logic, 4))
	logic.run_for(1.0)
	_check(lord.hp == 57 and is_equal_approx(logic.lord_exposed, 0.0), "어둠 속 적을 낚아채면 안 드러나고 안 맞음")
	_check(logic.get_result() == BattleOutcome.Result.ONGOING, "전투는 계속")
	# 영주 방어력 · HP 0
	var armored := _exposed_logic()
	armored.get_lord().data.defense = 10
	armored.snatch(_foe(armored, 0))
	armored.run_for(0.1)
	_check(armored.get_lord().hp == 150 - 30 - 20 - 13, "동료와 같은 피해 공식: 영주 방어력 10을 뺌 (40 → 30 · 30 → 20 · 23 → 13)")
	var weak := _exposed_logic()
	weak.get_lord().hp = 25
	weak.snatch(_foe(weak, 0))
	weak.run_for(0.1)
	_check(weak.get_lord().hp == 0 and weak.lord_down and weak.get_result() == BattleOutcome.Result.DEFEAT and weak.is_routed(), "영주 HP 0 = 쫓겨 돌아옴 (동료 전멸과 같은 결과)")
	_check(weak.result_title() == "영주가 쓰러졌다" and weak.get_injured_companions().is_empty(), "결과 창 제목 · 동료는 안 다침")
	var flare := _exposed_logic()
	_foe(flare, 4).pos = Vector2(200, 100)
	_foe(flare, 3).pos = Vector2(215, 110)
	flare.add_flare(Vector2(200, 100), Vector2(800, 100), 0.0)
	flare.snatch(_foe(flare, 4))
	flare.run_for(0.1)
	_check(flare.lit_snatches == 1 and flare.get_lord().hp == 150 - 23, "꽂힌 횃불 빛도 불빛: 그 빛 안의 적에게 맞음")


# ── 단계 2 ────────────────────────────────────────────

## 전투 데이터를 손봐서 만드는 판 (선제 · 기습당함 · 칙령 …)
func _logic2(allies: Array, enemies: Array, mod: Dictionary = {}, d: DarkRules = null) -> DarkBattleLogic:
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
	enc.carried_blood = 5
	for key: String in mod:
		enc.set(key, mod[key])
	var logic := DarkBattleLogic.from_encounter(enc, null, d if d != null else _quiet())
	logic.rng.seed = 1
	logic.start()
	return logic


## 적이 안 움직이고 재주 대기가 0인 규칙
func _quiet() -> DarkRules:
	var d: DarkRules = _dark()
	d.unnoticed_seconds = 999.0
	d.talent_start_ratio = 0.0
	return d


func _still(unit_name: String, hp: int = 1000, props: Dictionary = {}) -> UnitData:
	var base: Dictionary = {"speed": 0.001}
	base.merge(props, true)
	return _man(unit_name, hp, 10, base)


func _item(effect: String, value: int, target: String = "ally") -> ItemData:
	var item := ItemData.new()
	item.id = effect
	item.display_name = effect
	item.use_in = PackedStringArray(["battle"])
	item.effect = effect
	item.value = value
	item.self_only = target == "self"
	return item


func _test_talents() -> void:
	# 덫 놓기 (궁수 · 브람)
	var trap := _logic2([_data("브람", 300, 10, {"job": "archer", "ranged": true, "speed": 0.001})], [_still("도적")])
	var bram: DarkUnit = _ally(trap, 0)
	var foe: DarkUnit = _foe(trap, 0)
	bram.pos = Vector2(200, 250)
	foe.pos = FIRE
	_check(bram.talent == "trap" and bram.traps_left == 2 and bram.talent_star == 1, "궁수 = 덫 놓기 ★1: 전투에 2개")
	trap.run_for(0.1)
	_check(trap.traps.size() == 1 and bram.traps_left == 1 and (trap.traps[0].pos as Vector2).distance_to(Vector2(280, 250)) < 1.0 and is_equal_approx(bram.talent_cd, 10.0), "자기 앞 (적 쪽) 어둠 80 지점에 덫 · 대기 10초")
	foe.pos = trap.traps[0].pos
	foe.speed = 80.0
	foe.noticed = true
	trap.run_for(0.1)
	var held_at: Vector2 = foe.pos
	_check(trap.traps.is_empty() and foe.rooted > 2.8, "밟으면 발 묶임 3초")
	_check(foe.hp <= foe.data.max_hp - 15 and foe.has_status(BattleTypes.Status.STUN), "… + 피해 (공격력 10 × 1.5) · 1.5초 기절 (C-263, HP %d / %d)" % [foe.hp, foe.data.max_hp])
	var close := _logic2([_data("브람", 300, 10, {"job": "archer", "ranged": true, "speed": 0.001})], [_still("도적")])
	_ally(close, 0).pos = Vector2(200, 250)
	_foe(close, 0).pos = Vector2(250, 250)
	close.run_for(0.2)
	_check(_foe(close, 0).rooted > 0.0, "적이 벌써 가까워도 그 앞에 놓음 (C-263)")
	bram.pos = Vector2(100, 480)
	trap.run_for(2.0)
	_check(foe.pos.distance_to(held_at) < 13.0, "발 묶인 동안 못 움직임 (%.1f)" % foe.pos.distance_to(held_at))
	trap.run_for(2.0)
	_check(foe.pos.distance_to(held_at) > 20.0, "3초 뒤 풀림")
	var trap2 := _logic2([_data("브람", 300, 10, {"job": "archer", "ranged": true, "star": 2})], [_still("도적")])
	_check(_ally(trap2, 0).traps_left == 3 and is_equal_approx(DarkRules.by_star_f(trap2.dark.trap_root, 2), 4.0), "★2: 덫 3개 · 발 묶임 4초")
	# 끌어내기 (전사 · 브란)
	var pull := _logic2([_data("브란", 500, 10, {"job": "warrior"})], [_still("도적 하나"), _still("도적 둘"), _still("도적 셋"), _still("어둠 속 도적")])
	var bran: DarkUnit = _ally(pull, 0)
	bran.pos = Vector2(430, 250)
	_foe(pull, 0).pos = FIRE + Vector2(-100, 0)
	_foe(pull, 1).pos = FIRE + Vector2(-80, 40)
	_foe(pull, 2).pos = FIRE + Vector2(100, 0)
	_foe(pull, 3).pos = Vector2(300, 100)
	pull.run_for(0.1)
	_check(_foe(pull, 0).taunt_by == bran and _foe(pull, 1).taunt_by == bran and _foe(pull, 2).taunt_left <= 0.0 and _foe(pull, 3).taunt_left <= 0.0, "가장 가까운 불빛 안의 적 2명 도발 (어둠 속 적 · 셋째는 아님)")
	_check(bran.pulling > 5.8 and is_equal_approx(bran.pull_cut, 0.3) and is_equal_approx(bran.talent_cd, 14.0), "6초 · 받는 피해 −30% · 대기 14초")
	var hp0: int = bran.hp
	pull.attack_with(_foe(pull, 0), _foe(pull, 0).data.basic_attack, bran)
	_check(hp0 - bran.hp == 7, "끌어내는 동안 받는 피해 10 → 7")
	_foe(pull, 0).speed = 80.0
	var from_x: float = _foe(pull, 0).pos.x
	bran.pos = Vector2(520, 250)
	pull.run_for(3.0)
	_check(not pull.is_lit(bran.pos) and bran.pos.x < 500.0 and _foe(pull, 0).pos.x < from_x - 10.0, "어둠으로 물러나고, 도발된 적이 쫓아 나옴 (%.0f → %.0f)" % [from_x, _foe(pull, 0).pos.x])
	# 횃불 쏘기 (세라)
	var shot := _logic2([_data("세라", 300, 10, {"talent": "torch_shot", "ranged": true, "speed": 0.001})], [_still("자경단", 1000, {"light_role": "torch"}), _still("정찰병", 1000, {"light_role": "tracker"})])
	_ally(shot, 0).pos = Vector2(60, 470)
	_foe(shot, 0).pos = Vector2(300, 100)
	_check(shot.is_lit(Vector2(300, 150)), "든 횃불이 켜져 있음")
	shot.run_for(0.1)
	_check(not shot.is_lit(Vector2(300, 150)) and _foe(shot, 0).torch_off > 7.8 and is_equal_approx(_ally(shot, 0).talent_cd, 9.0), "횃불 쏘기: 든 횃불 8초 꺼짐 · 대기 9초")
	shot.run_for(8.0)
	var thrown: int = 0
	for i in 40:
		shot.flare_cd = 0.0
		shot.flares.clear()
		shot._tracker_throw(Vector2(200, 300))
		thrown += shot.flares.size()
	_check(thrown > 8 and thrown < 32, "날아오는 추적자의 횃불을 50%%쯤 떨굼 (40번 중 %d번 꽂힘)" % thrown)
	# 붙잡기 (암살자 · 카스)
	var grab := _logic2([_data("카스", 300, 10, {"job": "assassin"})], [_still("달아나는 자", 1000, {"speed": 40.0}), _still("과녁")])
	var kas: DarkUnit = _ally(grab, 0)
	kas.pos = Vector2(200, 250)
	var runner: DarkUnit = _foe(grab, 0)
	runner.pos = Vector2(420, 250)
	runner.fleeing = true
	_foe(grab, 1).pos = Vector2(200, 60)
	grab.run_for(0.1)
	_check(kas.grab_target == runner, "달아나는 적이 있으면 붙잡으러 감 (가까운 다른 적보다 먼저)")
	var x0: float = kas.pos.x
	grab.run_for(1.0)
	_check(kas.pos.x - x0 > 100.0, "걸음 ×2 (1초에 %.0f)" % (kas.pos.x - x0))
	grab.run_for(2.0)
	_check(runner.has_status(BattleTypes.Status.STUN) or runner.hp < 1000, "붙으면 기절 1.5초")
	kas.pos = Vector2(100, 100)
	_foe(grab, 1).pos = Vector2(120, 100)
	var mark_hp: int = _foe(grab, 1).hp
	grab.attack_with(kas, kas.data.basic_attack, _foe(grab, 1))
	_check(mark_hp - _foe(grab, 1).hp == 13, "어둠 속 공격 +30% (10 → 13)")
	# 응급 처치 · 향 피우기 (힐러 · 엘린)
	var aid := _logic2([_data("엘린", 200, 5, {"job": "healer", "ranged": true, "speed": 0.001}), _data("다친 동료", 300, 5, {"speed": 0.001})], [_still("도적 하나"), _still("도적 둘")])
	_ally(aid, 0).pos = Vector2(200, 250)
	_ally(aid, 1).pos = Vector2(180, 300)
	_ally(aid, 1).hp = 100
	_foe(aid, 0).pos = FIRE
	_foe(aid, 1).pos = FIRE + Vector2(30, 30)
	aid.run_for(0.1)
	_check(_ally(aid, 1).hp == 150 and is_equal_approx(_ally(aid, 0).talent_cd, 8.0), "응급 처치: HP가 가장 낮은 동료 +50 · 대기 8초")
	_check(aid.dark_zones.size() == 1 and is_equal_approx((aid.dark_zones[0].pos as Vector2).distance_to(FIRE), 150.0) and (aid.dark_zones[0].pos as Vector2).x < FIRE.x and is_equal_approx(_ally(aid, 0).incense_cd, 18.0),
			"향 피우기: 적이 가장 많은 빛의 (동료 쪽) 가장자리에 어둠 구역 · 대기 18초")
	_check(not aid.is_lit(FIRE + Vector2(-120, 0)) and aid.is_lit(FIRE), "연기 안은 어둠, 불 한가운데는 그대로 불빛")
	_check(aid.use_role(_ally(aid, 1)) == false and aid.use_role(_ally(aid, 0), true), "재주 없는 동료는 못 씀 · 밖에서 시키면 (forced) 대기와 상관없이 씀")
	var roles: DarkRules = DarkBattleLogic.load_rules()
	_check(String(roles.role_by_named.get("h_sera", "")) == "torch_shot" and String(roles.role_by_job.get("warrior", "")) == "pull" and not roles.role_by_job.has("buffer"), "재주 표: 이름 있는 동료 먼저 · 없으면 직업 (버퍼 · 수인은 재주 없음)")


func _test_orders() -> void:
	# 태도
	var d: DarkRules = _quiet()
	var stay := _logic2([_data("전사", 500, 10)], [_still("도적")], {}, d)
	var ally: DarkUnit = _ally(stay, 0)
	_foe(stay, 0).pos = FIRE
	_check(stay.set_hold(true) and stay.hold, "태도 「기다려라」")
	stay.run_for(10.0)
	_check(not stay.is_lit(ally.pos) and ally.pos.distance_to(FIRE) < 190.0 and ally.pos.distance_to(FIRE) >= 150.0, "기다려라: 불빛 가장자리에서 멈춤 (불에서 %.0f)" % ally.pos.distance_to(FIRE))
	stay.set_hold(false)
	stay.run_for(4.0)
	_check(stay.is_lit(ally.pos), "들어가라 (기본): 불빛 안까지 쫓음")
	stay.set_hold(true)
	stay.run_for(3.0)
	_check(not stay.is_lit(ally.pos), "불빛 안에서 「기다려라」 → 어둠으로 물러남")
	stay.hold_open = false
	stay.hold = false
	_check(not stay.set_hold(true) and not stay.hold, "「기다려라」가 안 열렸으면 (사냥 길드 1레벨) 못 켬")
	# 표적
	var aim := _logic2([_data("전사", 500, 10)], [_still("가까운 적"), _still("먼 적")], {}, d)
	_ally(aim, 0).pos = Vector2(300, 250)
	_foe(aim, 0).pos = Vector2(400, 250)
	_foe(aim, 1).pos = Vector2(300, 450)
	aim.set_focus(_foe(aim, 1))
	aim.run_for(2.0)
	_check(aim.focus_target == _foe(aim, 1) and _ally(aim, 0).pos.y > 330.0, "표적: 가까운 적을 두고 표적부터")
	aim.set_focus(_foe(aim, 1))
	_check(aim.focus_target == null, "같은 적을 다시 고르면 끔")
	aim.set_focus(_foe(aim, 1))
	_foe(aim, 1).hp = 0
	aim.run_for(0.2)
	_check(aim.focus_target == null, "표적이 쓰러지면 풀림")
	# 되받아침
	var back := _logic2([_data("전사", 500, 10, {"job": "warrior", "talent": "none"})], [_still("도적", 1000, {"defense": 0})], {}, d)
	_ally(back, 0).pos = Vector2(300, 250)
	_foe(back, 0).pos = Vector2(320, 250)
	var foe_hp: int = _foe(back, 0).hp
	back.attack_with(_foe(back, 0), _foe(back, 0).data.basic_attack, _ally(back, 0))
	_check(foe_hp - _foe(back, 0).hp == 10 and is_equal_approx(_ally(back, 0).counter_wait, 4.0), "전사: 맞으면 바로 되받아침 (10) · 4초 쉼")
	back.attack_with(_foe(back, 0), _foe(back, 0).data.basic_attack, _ally(back, 0))
	_check(foe_hp - _foe(back, 0).hp == 10, "쉬는 동안은 다시 안 함")
	var plain := _logic2([_data("궁수", 500, 10, {"job": "archer", "talent": "none"})], [_still("도적")], {}, d)
	_ally(plain, 0).pos = Vector2(300, 250)
	_foe(plain, 0).pos = Vector2(320, 250)
	plain.attack_with(_foe(plain, 0), _foe(plain, 0).data.basic_attack, _ally(plain, 0))
	_check(_foe(plain, 0).hp == 1000, "궁수는 되받아침이 없음")
	# 특성
	var traits := _logic2([_data("겁쟁이", 100, 10, {"gear_options": PackedStringArray(["h_coward"])}), _data("불사", 100, 10, {"gear_options": PackedStringArray(["h_undying", "h_blood_oath"]), "speed": 0.001})], [_still("도적")], {}, d)
	var coward: DarkUnit = _ally(traits, 0)
	coward.pos = FIRE + Vector2(-60, 0)
	coward.hp = 20
	_foe(traits, 0).pos = FIRE + Vector2(100, 0)
	traits.run_for(3.0)
	_check(not traits.is_lit(coward.pos), "겁쟁이: HP 30% 아래면 어둠으로 물러남")
	var tough: DarkUnit = _ally(traits, 1)
	traits._damage(tough, 500, null, {})
	_check(tough.hp == 1 and tough.is_active(), "불사: 전투에 한 번 HP 1로 버팀")
	traits._damage(tough, 500, null, {})
	_check(tough.hp == 0, "두 번째는 쓰러짐")
	tough.hp = 50
	traits.carried_blood = 3
	tough.pos = Vector2(100, 100)
	_foe(traits, 0).pos = Vector2(120, 100)
	var h0: int = _foe(traits, 0).hp
	traits.attack_with(tough, tough.data.basic_attack, _foe(traits, 0))
	_check(h0 - _foe(traits, 0).hp == 13, "피의 맹세: 지닌 피 3 이하면 공격 +30% (10 → 13)")


func _test_items_subdue() -> void:
	var d: DarkRules = _quiet()
	var logic := _logic2([_data("전사", 300, 10, {"speed": 0.001}), _data("궁수", 200, 10, {"speed": 0.001})], [_still("도적 하나", 1000, {"weaknesses": [BattleTypes.Element.FIRE] as Array[BattleTypes.Element]}), _still("도적 둘")], {}, d)
	_ally(logic, 0).pos = Vector2(60, 470)
	_ally(logic, 1).pos = Vector2(100, 470)
	_foe(logic, 0).pos = Vector2(300, 150)
	_foe(logic, 1).pos = Vector2(340, 170)
	var potion: ItemData = _item("heal_hp", 40)
	var smoke: ItemData = _item("escape_100", 0, "self")
	smoke.dark_effect = "smoke"
	smoke.dark_value = 8
	var flask: ItemData = _item("damage_fire", 30, "enemy_all")
	var holy: ItemData = _item("damage_silver", 45, "enemy_single")
	var incense: ItemData = _item("revive", 30)
	var pouch: ItemData = _item("heal_hp_pct", 30, "self")
	var odd: ItemData = _item("gather_bonus", 1)
	for item: ItemData in [potion, smoke, flask, holy, incense, pouch, odd]:
		logic.add_item(item, 2)
	_check(DarkBattleLogic.item_usable(smoke) and DarkBattleLogic.item_usable(flask) and not DarkBattleLogic.item_usable(odd), "새 전투에서 쓸 수 있는 아이템: 연막탄 · 화염병 … (모르는 효과는 못 씀)")
	_check(logic.item_target_kind(potion) == "ally" and logic.item_target_kind(smoke) == "spot" and logic.item_target_kind(holy) == "enemy", "대상 종류: 동료 · 자리 · 적")
	_ally(logic, 1).hp = 100
	_check(logic.use_item(potion) and _ally(logic, 1).hp == 140 and int(logic.item_counts[potion]) == 1, "회복약: 안 고르면 가장 다친 동료 +40")
	_check(is_equal_approx(logic.item_cd, 5.0) and not logic.use_item(potion) and logic.item_block_reason(smoke) != "", "아이템끼리 재사용 5초")
	logic.run_for(5.0)
	_check(logic.is_lit(FIRE) and logic.use_item(smoke, null, FIRE) and not logic.is_lit(FIRE), "연막탄: 찍은 자리가 8초 어둠 (모닥불 한가운데도)")
	logic.run_for(5.0)
	_check(logic.use_item(flask, null, Vector2(310, 160)) and _foe(logic, 0).hp == 1000 - 45 and _foe(logic, 1).hp == 970, "화염병: 찍은 자리 반지름 110 피해 (약점 ×1.5)")
	_check(logic.is_lit(Vector2(310, 160)), "… + 불길 (빛) = 양날")
	logic.run_for(4.1)
	_check(not logic.is_lit(Vector2(310, 160)), "불길은 4초 뒤 꺼짐")
	logic.run_for(1.0)
	_check(not logic.use_item(holy) and logic.use_item(holy, _foe(logic, 1)) and _foe(logic, 1).hp == 970 - 45 and logic.carried_blood == 4, "성수: 적을 찍어야 · 은 피해 45 · 지닌 피 −1")
	logic.run_for(5.0)
	_ally(logic, 0).hp = 0
	_check(logic.use_item(incense) and _ally(logic, 0).hp == 90 and _ally(logic, 0).on_stage(), "되살림 향: 쓰러진 동료를 HP 30%로")
	logic.run_for(5.0)
	_ally(logic, 0).hp = 0
	_check(logic.item_block_reason(incense) != "", "전투에 한 번")
	# 회복약을 영주에게 (C-263)
	logic.item_cd = 0.0
	_ally(logic, 0).hp = 300
	_ally(logic, 1).hp = 200
	_check(not logic.use_item_on_lord(potion) and int(logic.item_counts[potion]) == 1, "영주 HP가 가득이면 회복약을 안 씀")
	logic.get_lord().hp = 20
	_check(not logic.item_fits_lord(incense) and logic.use_item_on_lord(potion) and logic.get_lord().hp == 60 and int(logic.item_counts[potion]) == 0, "회복약을 영주에게 +40 (되살림 향은 안 됨)")
	logic.add_item(potion, 2)
	logic.item_cd = 0.0
	_ally(logic, 1).hp = 150
	_check(logic.use_item(potion) and logic.get_lord().hp == 100 and _ally(logic, 1).hp == 150, "대상을 안 고르면 영주까지 쳐서 가장 다친 사람")
	logic.item_cd = 0.0
	var solo := _logic2([], [_still("도적")], {}, d)
	solo.add_item(potion, 1)
	solo.get_lord().hp = 30
	_check(solo.use_item(potion) and solo.get_lord().hp == 70, "영주 혼자인 전투에서도 회복약을 씀")
	logic.get_lord().hp = 50
	_check(logic.use_item(pouch) and logic.get_lord().hp == 95, "피 주머니: 영주 HP 30% 회복 (C-204, 그대로)")
	# 제압
	var cap := _logic2([_dummy()], [_still("도적", 30, {"reward_blood": 3}), _data("늑대", 30, 10, {"faction": "beast", "speed": 0.001})], {}, d)
	_foe(cap, 0).pos = DARK_SPOT
	_foe(cap, 1).pos = DARK_SPOT + Vector2(0, 80)
	cap.set_subdue(true)
	_check(cap.can_subdue(_foe(cap, 0)) and not cap.can_subdue(_foe(cap, 1)), "제압할 수 있는 것은 사람 적")
	cap.snatch(_foe(cap, 0))
	_check(_foe(cap, 0).subdued and _foe(cap, 0).hp == 1 and not _foe(cap, 0).on_stage() and cap.carried_blood == 5, "「제압」을 켠 채 낚아채 쓰러뜨리면 포로 (지닌 피 없음)")
	cap.snatch_cd = 0.0
	cap.snatch(_foe(cap, 1))
	_check(cap.get_result() == BattleOutcome.Result.VICTORY and cap.get_subdued_enemies().size() == 1 and cap.get_looted_enemies().size() == 1 and cap.get_reward_blood() == roundi(0 * 1.2), "승리 · 포로 1 · 전리품은 쓰러뜨린 늑대만 (포로는 피 · 금화 없음)")


func _test_starts_roles() -> void:
	var d: DarkRules = _dark()
	d.talent_start_ratio = 0.0
	# 선제
	var amb := _logic2([_dummy()], [_still("도적", 1000, {"speed": 80.0})], {"ambush": true, "edicts": {"shadow_back": 25.0}}, d)
	_foe(amb, 0).pos = DARK_SPOT
	_check(is_equal_approx(amb.unnoticed_seconds(), 12.0), "선제: 12초 동안 못 알아챔")
	_check(amb.snatch(_foe(amb, 0)) and _foe(amb, 0).hp == 1000 - 50, "칙령 「등 뒤의 그림자」: 선제 전투 낚아채기 피해 +25% (40 → 50)")
	_check(is_equal_approx(amb.snatch_cd, 0.0) and amb.snatch(_foe(amb, 0)) and is_equal_approx(amb.snatch_cd, 1.5), "첫 낚아채기는 재사용 없음 · 둘째부터 1.5초")
	var first := _logic2([_dummy()], [_still("도적")], {}, d)
	_check(is_equal_approx(first.unnoticed_seconds(), 5.0), "먼저 공격: 5초")
	# 기습당함
	var sur := _logic2([_data("전사", 500, 10), _data("궁수", 300, 10, {"ranged": true})], [_man("도적 하나", 300), _man("도적 둘", 300), _man("자경단", 300, 10, {"light_role": "torch"}), _man("정찰병", 300, 10, {"light_role": "tracker"})], {"enemy_first": true}, d)
	var center: Vector2 = (_ally(sur, 0).pos + _ally(sur, 1).pos) / 2.0
	var near: bool = true
	for i in 3:
		near = near and _foe(sur, i).pos.distance_to(center) < 130.0 and _foe(sur, i).noticed
	_check(near and is_equal_approx(sur.unnoticed_seconds(), 0.0), "기습당함: 적 (빛잡이도)이 이미 동료를 둘러싸고 시작")
	_check(_foe(sur, 3).entered and _foe(sur, 3).pos == _foe(sur, 3).post, "추적자는 처음부터 나와 있음")
	# 도망꾼
	d.unnoticed_seconds = 1.0
	var run := _logic2([_dummy()], [_man("bandit_accountant", 300, 10, {"light_role": "coward", "reward_gold": 9}), _still("도적", 30, {"reward_gold": 5})], {}, d)
	_ally(run, 0).pos = Vector2(40, 480)
	_foe(run, 1).pos = DARK_SPOT
	run.run_for(1.2)
	_check(_foe(run, 0).fleeing and _foe(run, 0).coward_run, "도망꾼: 싸움이 시작되면 (알아채면) 바로 달아남")
	run.run_for(12.0)
	_check(_foe(run, 0).escaped and run.runners_escaped.size() == 1 and run.witness_escaped == 0 and run.get_suspicion() == 0, "빠져나가도 목격자는 아님 (의심 없음)")
	run.snatch(_foe(run, 1))
	_check(run.get_result() == BattleOutcome.Result.VICTORY and run.get_reward_gold() == 0 and not run.is_clean(), "회계를 놓치면 그 전투 금화 보상 없음 · 뒤탈 없는 사냥 아님")
	var spy := _logic2([_dummy()], [_man("baron_spy", 300, 10, {"light_role": "coward"})], {}, d)
	spy.run_for(15.0)
	_check(spy.spies_escaped() == 1 and spy.get_suspicion() == 5, "끄나풀을 놓치면 의심 +5")
	# 화약
	d.unnoticed_seconds = 0.0
	var pow := _logic2([_data("과녁", 5000, 0, {"speed": 0.001})], [_man("화약 도적", 300, 10, {"light_role": "powder", "ranged": true, "speed": 0.001}), _still("도적")], {}, d)
	_ally(pow, 0).pos = Vector2(200, 250)
	_foe(pow, 0).pos = Vector2(380, 250)
	_foe(pow, 1).pos = Vector2(100, 60)
	pow.run_for(5.2)
	_check(pow.is_lit(Vector2(200, 250)) and pow.dazzle > 0.0 and pow.snatch_block_reason(_foe(pow, 1)) != "", "화약: 섬광 (빛) + 영주 눈부심 — 그동안 낚아채기를 못 씀")
	pow.run_for(2.2)
	_check(not pow.is_lit(Vector2(200, 250)) and pow.in_dark_zone(Vector2(200, 250)) and pow.snatch_block_reason(_foe(pow, 1)) == "", "2초 뒤 연기 = 어둠 · 눈부심 풀림")
	# 달빛 + 구름 그림자 · 왼쪽 어둠
	var west: EncounterData = EncounterData.new()
	var wparty: Array[UnitData] = [_lord(), _dummy()]
	west.party = wparty
	var wfoes: Array[UnitData] = [_data("늑대", 300, 10, {"faction": "beast", "speed": 0.001}), _still("도적"), _still("그림자 속 도적")]
	west.enemies = wfoes
	west.stage = "west_wood_01"
	west.carried_blood = 5
	var moon := DarkBattleLogic.from_encounter(west, null, _quiet())
	moon.rng.seed = 1
	moon.start()
	_check(moon.moon and moon.clouds.size() == 3 and moon.has_fixed_light(), "서쪽 무대: 달빛 + 구름 그림자 3")
	var cloud_x: float = float(moon.clouds[0].x)
	_check(moon.is_lit(Vector2(760, 200)) != moon.is_lit(Vector2(cloud_x, 200)) and not moon.is_lit(Vector2(cloud_x, 200)), "달빛 아래는 불빛, 구름 그림자 아래만 어둠")
	_check(moon.skill_block_reason(DarkLordAi.skill_of(moon, "dh_veil")) != "", "끌 불이 없음: 박쥐 장막이 안 통함")
	moon.run_for(2.0)
	_check(is_equal_approx(float(moon.clouds[0].x), cloud_x + 50.0), "구름 그림자는 초당 25로 흘러감")
	_foe(moon, 0).pos = Vector2(700, 200)
	_foe(moon, 1).pos = Vector2(860, 400)
	_foe(moon, 2).pos = Vector2(float(moon.clouds[0].x), 300)
	_check(moon.witnesses_for(_foe(moon, 0)) == ([_foe(moon, 1)] as Array[DarkUnit]), "달빛 아래에서 낚아채면 같은 달 아래의 사람 적이 봄 (그림자 속은 못 봄)")
	moon.left_dark = 150.0
	_check(not moon.is_lit(Vector2(100, 200)) or moon.moon_lit(Vector2(100, 200)) == false, "불 꺼진 땅 옆: 무대 왼쪽 150은 못 밝히는 어둠")
	moon.clouds.clear()
	_check(not moon.is_lit(Vector2(100, 200)) and moon.is_lit(Vector2(200, 200)), "… 달빛도 못 밝힘 (그 밖은 달빛)")
	# 칙령 · 불사의 관
	var ed := _logic2([_data("전사", 100, 0, {"speed": 0.001})], [_still("도적", 1000)], {"edicts": {"undying_coffin": 30.0, "blood_cycle": 10.0, "blood_pact": 30.0, "cold_gaze": 5.0, "benevolent_lord": 10.0}}, _quiet())
	_check(_foe(ed, 0).has_status(BattleTypes.Status.WEAKEN), "칙령 「차가운 눈빛」: 가장 강한 적 약화")
	ed.use_skill(DarkLordAi.skill_of(ed, "dh_veil"))
	_check(is_equal_approx(float(ed.skill_cd["dh_veil"]), 8.0 * 0.7) and is_equal_approx(ed.cycle_pending, 20.0), "「핏빛 계약」 스킬 재사용 −30% · 「피의 순환」 쓴 지닌 피 2 → 다음 낚아채기 +20%")
	_foe(ed, 0).pos = DARK_SPOT
	ed.snatch(_foe(ed, 0))
	_check(_foe(ed, 0).hp == 1000 - 53 and is_equal_approx(ed.cycle_pending, 0.0), "… 낚아채기 44 (갈증) × 1.2 = 53 · 한 번 쓰면 사라짐")
	# 밤의 행군 · 통치 저울 기본 효과 (공포의 기운 · 영지의 기도)
	var slow_rules: DarkRules = _quiet()
	slow_rules.skill_start_ratio = 0.5
	var cold := _logic2([_dummy()], [_still("도적")], {"ambush": true}, slow_rules)
	var march := _logic2([_dummy()], [_still("도적")], {"ambush": true, "edicts": {"night_march": 1.0}}, slow_rules)
	var march_first := _logic2([_dummy()], [_still("도적")], {"edicts": {"night_march": 1.0}}, slow_rules)
	_check(is_equal_approx(float(cold.skill_cd["dh_veil"]), 4.0) and is_equal_approx(float(march.skill_cd["dh_veil"]), 0.0) and is_equal_approx(float(march.skill_cd["dh_bless"]), 0.0),
			"칙령 「밤의 행군」: 선제 전투에서 스킬 칸이 모두 찬 채 시작 (스킬이 덜 찬 채 시작하는 규칙 값일 때)")
	_check(is_equal_approx(float(march_first.skill_cd["dh_veil"]), 4.0), "… 선제가 아니면 안 걸림")
	_check(is_equal_approx(DarkBattleLogic.load_rules().skill_start_ratio, 0.0) and is_equal_approx(float(_logic2([_dummy()], [_still("도적")]).skill_cd["dh_veil"]), 0.0), "지금 규칙 값은 0: 스킬은 늘 찬 채 시작")
	var dread := _logic2([_dummy()], [_still("도적 하나"), _still("도적 둘")], {"edicts": {"dread_aura": 3.0}}, _quiet())
	_check(_foe(dread, 0).has_status(BattleTypes.Status.WEAKEN) and _foe(dread, 1).has_status(BattleTypes.Status.WEAKEN), "통치 저울 「공포의 기운」 (저울 −50↓ · 칙령): 시작 때 적 전원 약화")
	dread.run_for(3.2)
	_check(not _foe(dread, 0).has_status(BattleTypes.Status.WEAKEN), "3초 뒤 풀림")
	var pray := _exposed_logic()
	pray.edicts = {"land_prayer": 20.0}
	pray.get_lord().hp = 70
	pray.snatch(_foe(pray, 0))
	pray.run_for(0.1)
	_check(pray.prayer_used and pray.get_lord().hp > 0, "통치 저울 「영지의 기도」 (저울 +50↑): 영주 HP가 30%% 아래로 떨어지면 밤에 한 번 보호막 (HP %d)" % pray.get_lord().hp)
	_ally(ed, 0).hp = 0
	ed.run_for(0.1)
	_check(ed.get_result() == BattleOutcome.Result.ONGOING and _ally(ed, 0).hp == 0 and not ed.coffin_used, "동료가 다 쓰러져도 전투는 안 끝남 · 「불사의 관」은 그때 안 터짐")
	ed.get_lord().hp = 1
	ed._hit_lord(_foe(ed, 0), ed.get_lord(), 1.0)
	_check(ed.get_lord().hp == 45 and ed.coffin_used and not ed.lord_down and ed.get_result() == BattleOutcome.Result.ONGOING, "「불사의 관」: 영주 HP 0에 한 번 HP 30%로 일어남 (45)")
	ed.get_lord().hp = 1
	ed._hit_lord(_foe(ed, 0), ed.get_lord(), 1.0)
	ed.run_for(0.1)
	_check(ed.get_result() == BattleOutcome.Result.DEFEAT and ed.lord_down, "두 번째는 패배")


func _test_lord_alone() -> void:
	var d: DarkRules = _dark()
	d.unnoticed_seconds = 0.0
	# 동료 전멸 뒤 영주 혼자 이김
	var solo := _logic([_data("전사", 20, 1, {"speed": 0.001})], [_man("도적", 100, 5, {"speed": 80.0})], 4, d)
	var foe: DarkUnit = _foe(solo, 0)
	foe.pos = Vector2(400, 250)
	_check(not solo.lord_hunted(), "동료가 서 있으면 적은 영주를 안 쫓음")
	solo._damage(_ally(solo, 0), 99999, null, {})
	solo.run_for(0.1)
	_check(solo.get_result() == BattleOutcome.Result.ONGOING and solo.lord_hunted() and not solo.is_routed(), "동료가 다 쓰러져도 전투는 안 끝남")
	var place: Vector2 = solo.lord_place()
	_check(not solo.is_lit(place) and place.x < 100.0, "영주 자리: 아직 안 낚아챘으면 무대 왼쪽 어둠 가장자리")
	solo.run_for(8.0)
	_check(foe.pos.distance_to(place) <= foe.attack_range + 1.0 and solo.get_lord().hp < 150 and solo.lord_hits >= 1, "남은 적이 어둠 속 영주 자리로 걸어와 침 (영주 HP %d)" % solo.get_lord().hp)
	var hp1: int = solo.get_lord().hp
	solo.run_for(4.1)
	_check(solo.get_lord().hp < hp1, "제 박자마다 계속 침 (%d → %d)" % [hp1, solo.get_lord().hp])
	foe.pos = Vector2(300, 400)
	solo.snatch_cd = 0.0
	solo.snatch(foe)
	_check(solo.lord_place() == Vector2(300, 400), "낚아채면 영주 자리가 그 자리로 옮겨짐")
	for i in 3:
		solo.snatch_cd = 0.0
		solo.snatch(foe)
	_check(solo.get_result() == BattleOutcome.Result.VICTORY and not solo.is_routed() and solo.get_injured_companions().size() == 1, "영주 혼자 적을 다 쓰러뜨리면 승리 (쓰러진 동료는 부상 그대로)")
	_check(solo.get_reward_gold() > 0 and not solo.is_clean(), "보상은 받음 · 뒤탈 없는 사냥은 아님")
	# 영주 HP 0 = 패배 (AI 「조심스러운 손」도 끝까지 싸움)
	var ai := _logic([_data("전사", 20, 1, {"speed": 0.001})], [_man("도적 하나", 120, 5, {"speed": 80.0}), _man("도적 둘", 120, 5, {"speed": 80.0})], 4, d)
	ai.ai_policy = DarkTypes.Policy.CAREFUL
	ai._damage(_ally(ai, 0), 99999, null, {})
	ai.run_to_end()
	_check(ai.get_result() == BattleOutcome.Result.VICTORY and ai.snatches >= 6, "영주 AI: 동료가 없어도 계속 낚아채 이김 (낚아채기 %d번 · 영주 HP %d)" % [ai.snatches, ai.get_lord().hp])
	# 마지막으로 혼자 남은 사람 적
	var last := _logic([_dummy()], [_man("약한 도적", 30, 5, {"speed": 0.001}), _man("남은 도적", 500, 5, {"speed": 80.0})], 4, _dark())
	_foe(last, 0).pos = FIRE + Vector2(-20, 0)
	_foe(last, 1).pos = FIRE + Vector2(40, 0)
	_check(last.witnesses_for(_foe(last, 0)).size() == 1, "같은 빛 안의 사람 적 하나")
	last.snatch(_foe(last, 0))
	var left: DarkUnit = _foe(last, 1)
	last.run_for(3.2)
	_check(not _foe(last, 0).is_active() and left.hunting and not left.fleeing, "마지막으로 혼자 남은 사람 적은 달아나지 않음")
	var hp2: int = last.get_lord().hp
	last.run_for(6.0)
	_check(left.on_stage() and left.pos.distance_to(last.lord_place()) <= left.attack_range + 1.0 and last.get_lord().hp < hp2, "… 영주에게 덤빔 (동료가 있어도 · 영주 HP %d → %d)" % [hp2, last.get_lord().hp])
	_check(last.witness_escaped == 0 and last.get_suspicion() == 0, "그 적으로는 의심이 안 오름")
	var three := _logic([_dummy()], [_man("표적", 500, 5, {"speed": 0.001}), _man("곁 하나", 500, 5, {"speed": 0.001}), _man("곁 둘", 500, 5, {"speed": 0.001})], 4, _dark())
	for i in 3:
		_foe(three, i).pos = FIRE + Vector2(-30 + 30 * i, 0)
	three.snatch(_foe(three, 0))
	three.run_for(3.2)
	_check(_foe(three, 1).fleeing and _foe(three, 2).fleeing and not _foe(three, 1).hunting, "혼자가 아니면 그대로 달아남 (의심 그대로)")
	var beast := _logic([_dummy()], [_man("약한 도적", 30, 5, {"speed": 0.001}), _data("늑대", 500, 5, {"faction": "beast", "speed": 0.001})], 4, _dark())
	_foe(beast, 0).pos = FIRE + Vector2(-20, 0)
	_foe(beast, 1).pos = FIRE + Vector2(40, 0)
	beast.snatch(_foe(beast, 0))
	_check(not _foe(beast, 1).hunting and not _foe(beast, 1).fleeing, "짐승은 그대로 (목격자 아님)")
