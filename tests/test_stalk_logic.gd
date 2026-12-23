extends SceneTree
## 사냥 접근 (C-165): 그림자 차례 (StalkLogic) · 몰래 물기 정산 (BattleLogic.apply_bite) · 밤 지도가 접근을 넘기는 조건. 화면 없이 로직만.
## 실행: Godot_v4.7.2-stable_win64_console.exe --headless --path . --script res://tests/test_stalk_logic.gd

const P := BattleUnit.Team.PLAYER
const E := BattleUnit.Team.ENEMY

var _failures: int = 0


func _init() -> void:
	NightMapLogic.abilities_override = true  # 그림자 걸음 등 옛 지도 능력 검사는 스위치를 켠 채 (C-205)
	DarkBattleLogic.kinds_override = PackedStringArray()  # 사냥 접근은 옛 전투의 것 (새 전투로 넘긴 밤 지도 전투에는 안 뜸: tests/test_dark_night.gd, C-203 단계 2)
	_run("다가가기: 3번이면 거리 0 · 오름이 범위 안 (1,000번) · 목격자면 +10", _test_approach)
	_run("숨기: −15 · 연속 2번까지 (3번째 false) · 다른 행동 뒤 다시", _test_hide)
	_run("돌 던지기: 한 번 · 그 뒤 오름 절반", _test_stone)
	_run("4번째 차례부터 차례마다 +10 · 100%면 들킴", _test_linger_exposed)
	_run("그림자 걸음: 들킴 바가 오르지 않음", _test_shadow)
	_run("덮친다 · 물기 → 결과 · 정예는 못 묾", _test_results)
	_run("물기 정산: 흡혈 = 처치 · 제압 = 포로 · 목격자 −1 · 적 1명 = HP 50% + 기절", _test_apply_bite)
	_run("밤 지도: 보통 전투 핀만 접근 · 정예 30 · 목격자 놓친 영지 +20 · 그림자 걸음", _test_night_map)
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


func _skill(display_name: String) -> SkillData:
	var s := SkillData.new()
	s.display_name = display_name
	s.id = display_name
	s.is_basic_attack = true
	s.usable_row = BattleTypes.Row.ANY
	return s


func _data(unit_name: String, hp: int, props: Dictionary = {}) -> UnitData:
	var d := UnitData.new()
	d.display_name = unit_name
	d.id = unit_name
	d.max_hp = hp
	d.attack = 10
	d.beat = 2.0
	d.basic_attack = _skill("공격")
	for key: String in props:
		d.set(key, props[key])
	return d


## 영주 (HP 200, 반쯤 다침) + 적들. enemies = [UnitData, ...]
func _battle(enemies: Array) -> BattleLogic:
	var list: Array[BattleUnit] = []
	var lord := BattleUnit.new(_data("미라벨", 200, {"is_lord": true}), P, 1)
	lord.hp = 100
	list.append(lord)
	for i in enemies.size():
		list.append(BattleUnit.new(enemies[i], E, i))
	return BattleLogic.new(list, BattleRules.new())


func _foes(logic: BattleLogic) -> Array[BattleUnit]:
	var list: Array[BattleUnit] = []
	for u in logic.units:
		if u.team == E and u.is_active():
			list.append(u)
	return list


func _wolf() -> UnitData:
	return _data("늑대", 100, {"reward_blood": 3, "reward_gold": 5, "reward_exp": 10, "reward_items": PackedStringArray(["가죽 1"])})


func _bandit() -> UnitData:
	return _data("도적", 100, {"humanoid": true, "reward_blood": 4, "reward_gold": 8, "reward_exp": 12})


func _stalk(witnesses: int = 0, start: float = 0.0, shadow: bool = false, seed: int = 1) -> StalkLogic:
	var logic := _battle([_wolf(), _wolf()])
	return StalkLogic.new(BattleRules.new(), _foes(logic), witnesses, start, shadow, seed)


# ── 테스트 ────────────────────────────────────────────

func _test_approach() -> void:
	var s := _stalk()
	s.approach()
	s.approach()
	s.approach()
	_check(s.distance == 0 and not s.approach(), "다가가기 3번 → 거리 0, 4번째는 false")
	var bad: int = 0
	var bad_w: int = 0
	for i in 1000:
		var one := _stalk(0, 0.0, false, i)
		one.approach()
		if one.alert < 15.0 or one.alert > 35.0:
			bad += 1
		var w := _stalk(1, 0.0, false, i)
		w.approach()
		if w.alert < 25.0 or w.alert > 45.0:
			bad_w += 1
	_check(bad == 0, "보통: 첫 다가가기 오름 15 ~ 35 (1,000번 중 벗어남 %d)" % bad)
	_check(bad_w == 0, "👁 목격자: 25 ~ 45 (1,000번 중 벗어남 %d)" % bad_w)
	var a := _stalk(0, 0.0, false, 7)
	var b := _stalk(0, 0.0, false, 7)
	a.approach()
	b.approach()
	_check(is_equal_approx(a.alert, b.alert), "같은 시드 = 같은 굴림 (이어하기)")


func _test_hide() -> void:
	var s := _stalk(0, 50.0)
	_check(s.hide() and is_equal_approx(s.alert, 35.0), "숨기: 50 → 35")
	_check(s.hide() and is_equal_approx(s.alert, 20.0), "두 번째: 20")
	_check(not s.hide() and is_equal_approx(s.alert, 20.0) and s.block_reason("hide") != "", "세 번째는 false (연속 2번까지)")
	var z := _stalk(0, 5.0)
	z.hide()
	_check(z.alert == 0.0, "0 아래로는 안 감")
	var again := _stalk(0, 60.0)
	again.hide()
	again.hide()
	again.stone()
	_check(again.hide(), "다른 행동 뒤엔 다시 숨을 수 있음")


func _test_stone() -> void:
	var s := _stalk(0, 0.0, false, 3)
	_check(s.stone() and s.stone_used and not s.stone() and s.distance == 3, "돌: 한 번만 · 거리 그대로")
	var plain := _stalk(0, 0.0, false, 11)
	plain.approach()
	var halved := _stalk(0, 0.0, false, 11)
	halved.stone_used = true
	halved.approach()
	_check(is_equal_approx(halved.alert, plain.alert * 0.5), "돌 뒤 다가가기 오름 절반 (%.1f → %.1f)" % [plain.alert, halved.alert])


func _test_linger_exposed() -> void:
	var s := _stalk(0, 0.0)
	s.stone()  # 차례 1 → 2
	s.stone_used = false
	s.hide()  # 차례 2 → 3 (0 그대로)
	_check(s.turn == 3 and s.alert == 0.0, "3번째 차례까지는 그대로")
	s.stone()  # 차례 3 → 4: 돌을 썼으니 +10의 절반
	_check(s.turn == 4 and is_equal_approx(s.alert, 5.0), "4번째 차례 시작: +10 (돌 뒤라 +5) → %.1f" % s.alert)
	var t := _stalk(0, 0.0)
	t.hide()
	t.hide()
	t.stone()
	_check(t.turn == 4 and is_equal_approx(t.alert, 5.0), "숨기 · 숨기 · 돌 → 4번째 차례 +5 (돌 절반)")
	var exposed_count: Array[int] = [0]
	var hot := _stalk(0, 95.0, false, 5)
	hot.exposed.connect(func() -> void: exposed_count[0] += 1)
	hot.approach()
	_check(hot.over and hot.result == "exposed" and exposed_count[0] == 1 and hot.alert == 100.0, "100%면 들킴 (\"exposed\" · 신호 한 번)")
	_check(not hot.approach() and not hot.pounce(), "들킨 뒤엔 아무것도 못 함")


func _test_shadow() -> void:
	var s := _stalk(1, 0.0, true)
	for i in 3:
		s.approach()
	s.hide()
	s.stone()
	_check(s.alert == 0.0 and s.distance == 0 and not s.over, "그림자 걸음: 다가가기 3번 · 5번째 차례까지 들킴 0 유지")
	_check(s.rise_range() == Vector2i(0, 0), "툴팁 오름 범위도 0")


func _test_results() -> void:
	var far := _stalk()
	far.approach()
	far.pounce()
	_check(far.over and far.result == "first", "거리 1 ~ 3에서 덮친다 = 먼저 공격")
	var near := _stalk(0, 0.0, true)
	for i in 3:
		near.approach()
	near.pounce()
	_check(near.result == "ambush", "거리 0에서 덮친다 = 선제")
	var logic := _battle([_wolf(), _data("우두머리", 300, {"tier": BattleTypes.Tier.ELITE})])
	var foes := _foes(logic)
	var s := StalkLogic.new(BattleRules.new(), foes, 0, 0.0, true, 1)
	_check(not s.can_bite(foes[0]), "거리 3에선 못 묾")
	for i in 3:
		s.approach()
	_check(s.can_bite(foes[0]) and not s.can_bite(foes[1]), "정예는 can_bite false (보통만)")
	_check(not s.bite(foes[1]) and not s.over, "정예 물기 = 실패")
	_check(s.bite(foes[0], "subdue") and s.result == "ambush" and s.bitten == foes[0] and s.bite_mode == "drain", "짐승은 제압을 골라도 흡혈 · 결과 선제")


func _test_apply_bite() -> void:
	# 흡혈: 쓰러뜨림 (전리품 · 피 · 경험치) + 영주 최대 HP 10% + 처치 5%
	var logic := _battle([_wolf(), _wolf()])
	var foes := _foes(logic)
	var lord: BattleUnit = logic.get_lord()
	_check(logic.apply_bite(foes[0], "drain"), "흡혈 물기")
	logic.ambush = true
	logic.start()
	_check(not foes[0].is_active() and not foes[0].subdued and _foes(logic).size() == 1, "그 적은 전투에서 빠짐 (2 → 1)")
	_check(lord.hp == 100 + 20 + 10, "영주 HP: 최대 10%% + 처치 5%% (100 → %d)" % lord.hp)
	_check(logic.get_looted_enemies().has(foes[0]) and logic.get_reward_blood() == 3, "전리품 · 피는 보통 처치와 같음")
	_check(logic.thirst_gauge > 0.0, "갈증 게이지가 회복량만큼 참 (%.1f)" % logic.thirst_gauge)
	# 제압: 포로 +1, 전리품 없음
	var take := _battle([_bandit(), _bandit()])
	var men := _foes(take)
	take.apply_bite(men[0], "subdue")
	_check(take.get_subdued_enemies().size() == 1 and take.get_looted_enemies().is_empty() and take.get_lord().hp == 100, "제압 물기 = 포로 +1 · 전리품 없음 · 회복 없음")
	# 목격자: 물면 −1
	var seen := _battle([_bandit(), _bandit()])
	seen.witness_count = 2
	seen.place_witnesses()
	var eye := _foes(seen).filter(func(u: BattleUnit) -> bool: return u.witness > 0)
	_check(eye.size() == 2, "👁 2명을 전투 전에 붙임")
	seen.apply_bite(eye[0], "drain")
	seen.start()
	_check(seen.witness_count == 1 and _foes(seen).filter(func(u: BattleUnit) -> bool: return u.witness > 0).size() == 1, "목격자를 물면 목격자 수 −1 (start가 다시 안 붙임)")
	# 피의 기억: 마신 양 = 그 적 최대 HP
	var mem := _battle([_data("박쥐", 80, {"memory_skill": ""}), _wolf()])
	mem.apply_bite(_foes(mem)[0], "drain")
	_check(mem.memories_gained.has("박쥐"), "피의 기억: 물기 흡혈로 그 적 기억을 얻음")
	# 들킴: 목격자 도망 바가 절반 찬 채
	var caught := _battle([_bandit(), _bandit()])
	caught.witness_count = 1
	caught.enemy_first = true
	caught.flee_head_start = caught.rules.stalk_exposed_flee
	caught.start()
	var w: BattleUnit = _foes(caught).filter(func(u: BattleUnit) -> bool: return u.witness > 0)[0]
	w.witness = 2
	w.hp = 40
	caught.step()
	_check(w.witness_flee and is_equal_approx(w.flee_total, caught.rules.witness_flee_seconds) and w.flee_left <= caught.rules.witness_flee_seconds * 0.5 + 0.01, "들킨 접근: 목격자 도망 바가 절반 찬 채 (%.1f / %.1f초)" % [w.flee_left, w.flee_total])
	# 적 1명: 빠지지 않고 HP 50% + 기절
	var solo := _battle([_wolf()])
	var only: BattleUnit = _foes(solo)[0]
	solo.apply_bite(only, "drain")
	_check(only.is_active() and only.hp == 50 and only.has_status(BattleTypes.Status.STUN) and solo.get_lord().hp == 100, "적 1명: 빠지지 않고 HP 50% + 기절 (전투가 사라지지 않음)")


func _night(day: int) -> NightMapLogic:
	var night := NightMapLogic.new(load("res://data/field/maps/frontier.tres"), load("res://data/field/rules.tres"), day)
	night.rules = night.rules.duplicate() as FieldRules
	night.rules.small_chance = ""
	night.rng.seed = 42
	night.party_ids = ["lord"]
	night.party_level = 1.0
	night.blood_pool = 100
	return night


func _pin(kind: String, at: String, battles: Array) -> Dictionary:
	return {"kind": kind, "site": at, "battles": battles, "level": 1, "enemy_first": [], "index": 0, "event": "", "done": false}


## 그 핀으로 가서 받은 전투 요청 하나
func _arrive(night: NightMapLogic, pin: Dictionary) -> Dictionary:
	var got: Array[Dictionary] = []
	night.battle_requested.connect(func(r: Dictionary) -> void: got.append(r))
	night.pins[String(pin.site)] = pin
	night.move_to(String(pin.site))
	return got[0] if not got.is_empty() else {}


func _test_night_map() -> void:
	var night := _night(10)
	var beast := _pin("beast", "w_t1", ["wolf"])
	_check(night.stalk_ok(beast), "보통 무리 핀 = 접근")
	_check(not night.stalk_ok(beast, 2), "안내 전투 = 안 나옴")
	for kind: String in ["boss", "core", "wanted", "ambush"]:
		_check(not night.stalk_ok(_pin(kind, "w_t1", ["wolf"])), "%s = 안 나옴" % kind)
	var wagon := _pin("event", "w_t1", ["wolf"])
	wagon.event_battle = true
	_check(not night.stalk_ok(wagon), "글 이벤트에서 벌어진 전투 (매복) = 안 나옴")
	var guest := _pin("beast", "w_t1", ["wolf"])
	guest.guest = "bram"
	_check(not night.stalk_ok(guest), "손님 전투 (서장 브람) = 안 나옴")
	var caravan := _pin("caravan", "w_t1", ["wolf", "wolf"])
	caravan.ahead = true
	_check(not night.stalk_ok(caravan), "상단을 앞질러 기다림 첫 전투 = 안 나옴 (이미 기습)")
	caravan.index = 1
	_check(night.stalk_ok(caravan), "그 핀 두 번째 전투 = 접근")
	var first := _night(1)
	first.west_only = true
	_check(not first.stalk_ok(beast), "서장 = 안 나옴")

	var r := _arrive(_night(10), _pin("beast", "w_t1", ["wolf|wolf"]))
	_check(bool(r.get("stalk", false)) and float(r.stalk_alert) == 0.0 and not bool(r.get("shadow", false)) and r.initiative == FieldLogic.Initiative.PLAYER_FIRST, "보통 무리: 접근 · 들킴 0 · 먼저 공격 (건너뛸 때 시작)")
	var same := _arrive(_night(10), _pin("beast", "w_t1", ["wolf|wolf"]))
	_check(int(r.stalk_seed) == int(same.stalk_seed), "같은 자리 · 같은 밤 = 같은 시드 (이어하기)")
	var e := _arrive(_night(10), _pin("beast", "w_t1", ["wolf|wolf_alpha"]))
	_check(bool(e.stalk) and is_equal_approx(float(e.stalk_alert), 30.0) and e.initiative == FieldLogic.Initiative.ENEMY_FIRST, "정예가 섞인 무리: 들킴 30% 시작 (건너뛰면 기습당함)")
	var lost := _night(10)
	lost.witness_lost[lost.site_realm("w_t1")] = true
	var l := _arrive(lost, _pin("beast", "w_t1", ["wolf|wolf_alpha"]))
	_check(is_equal_approx(float(l.stalk_alert), 50.0), "이 밤 그 영지에서 목격자를 놓침: +20 (정예 30 + 20 = %.0f)" % float(l.stalk_alert))
	var copy := NightMapLogic.from_dict(lost.to_dict(), lost.rules)
	_check(copy.witness_lost.has(lost.site_realm("w_t1")), "중단 저장: 목격자 놓친 영지")
	var sh := _night(10)
	sh.use_shadow()
	var s := _arrive(sh, _pin("beast", "w_t1", ["wolf"]))
	_check(bool(s.stalk) and bool(s.shadow) and s.initiative == FieldLogic.Initiative.PLAYER_FIRST and not sh.shadow_ready, "그림자 걸음: 미리 선제로 바꾸지 않고 shadow로 넘김 (한 번 쓰면 꺼짐)")
	var boss := _night(10)
	boss.use_shadow()
	var b := _arrive(boss, _pin("wanted", "w_t1", ["wolf"]))
	_check(not bool(b.get("stalk", false)) and b.initiative == FieldLogic.Initiative.AMBUSH, "접근 없는 전투 + 그림자 걸음 = 지금처럼 선제")
	var run := RunState.new(load("res://data/run/stage1_field.tres"))
	run.start()
	var enc: EncounterData = run.night_encounter(s)
	_check(enc.stalk and enc.shadow and enc.stalk_seed == int(s.stalk_seed), "EncounterData에 stalk · shadow · 시드")
