extends SceneTree
## 새 전투 「어둠 속의 손」과 밤 지도 · 런의 연결 (C-203 단계 2 · C-204): 스위치 night · 무대 고르기 · 지닌 피 챙기기 · 즉결 ·
## 쫓겨 돌아옴 · 빛에 밀려남 · 영주 HP가 밤 내내 이어짐. 화면 없이 로직만.
## 실행: Godot_v4.7.2-stable_win64_console.exe --headless --path . --script res://tests/test_dark_night.gd

var _failures: int = 0


func _init() -> void:
	_run("전투 요청: 스위치 종류 · 무대 · 밤 시계 · 불 꺼진 땅 옆", _test_request)
	_run("지닌 피 챙기기: 출정 때 창고에서 · 밤 동안 이어짐 · 귀환하면 돌아옴 · 저장", _test_carry)
	_run("즉결 · 정산: 영주 AI 「조심스러운 손」 · 같은 씨앗 = 같은 결과 · 영주 HP · 재주", _test_instant)
	_run("동료 카드: 재주 · 갈래 · 함께 이긴 전투를 한 줄씩 · 카드 글은 띄어쓰기에서만 줄이 바뀜 (C-245)", _test_card_lines)
	_run("쫓겨 돌아옴 · 빛에 밀려남 (2-9 · C-204)", _test_rout_retreat)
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


func _new_run() -> RunState:
	var run := RunState.new(load("res://data/run/stage1_field.tres"))
	run.rng.seed = 5
	run.start()
	run.opening.skip()
	run.prologue = false
	run.night_index = 5
	return run


## 사냥 길드 없이도 그 동료들이 전투에 나가게 (파티 칸은 영지 건물 몫이라 여기서는 전투 데이터에 바로)
func _join(enc: EncounterData, run: RunState, ids: Array) -> EncounterData:
	var party: Array[UnitData] = enc.party.duplicate()
	var levels: PackedInt32Array = enc.party_levels.duplicate()
	for id: String in ids:
		if not party.any(func(u: UnitData) -> bool: return u.id == id):
			party.append(Units.of(id))
			levels.append(int(run.levels.get(id, 1)))
	enc.party = party
	enc.party_levels = levels
	return enc


func _pin(kind: String, at: String, battles: Array) -> Dictionary:
	return {"kind": kind, "site": at, "battles": battles, "level": 1, "enemy_first": [], "index": 0, "event": "", "done": false}


## 서 1칸에 서서 서 2칸 전투를 요청하게 한 밤
func _night_with(run: RunState, pins: Dictionary) -> NightMapLogic:
	var night: NightMapLogic = run.make_night_map()
	night.night_length = 99999
	night.rules = night.rules.duplicate() as FieldRules
	night.rules.small_chance = ""
	night.no_fog = true
	night.pins = pins
	night.site = "w_t1"
	return night


func _test_request() -> void:
	var run: RunState = _new_run()
	var night: NightMapLogic = _night_with(run, {"w_t2": _pin("beast", "w_t2", ["wolf|wolf"]), "e_t1": _pin("bandit", "e_t1", ["bandit|bandit_archer"])})
	var asks: Array[Dictionary] = []
	night.battle_requested.connect(func(r: Dictionary) -> void: asks.append(r))
	_check(night.dark_kind(night.pins.w_t2) == "night" and night.dark_kind(night._make_pin("boss", "w_t17", [])) == "strong" and night.dark_kind({"kind": "core"}) == "finale", "스위치 종류: 보통 전투 night · 강한 몹 strong · 결전 finale")
	night.shadow_ready = true
	night.move_to("w_t2")
	if asks.is_empty():
		night.act("fight")
	_check(asks.size() == 1 and String(asks[0].get("dark_kind", "")) == "night", "밤 지도 보통 전투 → 새 전투 (dark_kind night)")
	if asks.is_empty():
		return
	_check(int(asks[0].initiative) == EncounterData.Initiative.AMBUSH, "그림자 걸음 = 선제")
	var enc: EncounterData = run.night_encounter(asks[0])
	var stage: DarkStageData = DarkStageData.find(enc.stage)
	_check(enc.dark_kind == "night" and stage != null and stage.region == "west" and stage.moon and enc.ambush, "서쪽 자리 → 달빛 무대 (%s) · 선제" % enc.stage)
	_check(enc.stage == run.night_encounter(asks[0]).stage, "같은 자리 = 같은 무대")
	_check(enc.night_hour >= 18.0 and is_equal_approx(enc.night_hour, night.night_hour()), "밤 시계를 전투에 넘김 (%.1f시)" % enc.night_hour)
	_check(is_equal_approx(enc.left_dark, 0.0), "불 꺼진 땅 옆이 아니면 왼쪽 어둠 없음")
	night.resolve_battle(BattleOutcome.Result.VICTORY)
	_check(night.flags.has("held:w_t2"), "이긴 자리 = 불 꺼진 땅 (확보한 길과 같은 표시)")
	# 불 꺼진 땅과 이웃한 자리
	night.pins["w_t3"] = _pin("beast", "w_t3", ["wolf"])
	night.move_to("w_t3")
	if asks.size() < 2:
		night.act("fight")
	var near: EncounterData = run.night_encounter(asks[-1])
	_check(night.next_to_held("w_t3") and is_equal_approx(near.left_dark, 150.0), "불 꺼진 땅과 이웃한 자리: 무대 왼쪽 150이 못 밝히는 어둠")
	var logic := DarkBattleLogic.from_encounter(near, run)
	logic.rng.seed = 1
	logic.start()
	_check(is_equal_approx(logic.left_dark, 150.0) and not logic.is_lit(Vector2(100, 250)), "… 전투에 들어감")
	night.resolve_battle(BattleOutcome.Result.VICTORY)
	# 동쪽 · 옛 전투로 남은 종류
	night.site = "castle"
	night.move_to("e_t1")
	if asks.size() < 3:
		night.act("fight")
	var east: EncounterData = run.night_encounter(asks[-1])
	_check(DarkStageData.find(east.stage).region == "east" and not DarkStageData.find(east.stage).moon, "동쪽 자리 → 모닥불 무대 (%s)" % east.stage)
	night.resolve_battle(BattleOutcome.Result.VICTORY)
	DarkBattleLogic.kinds_override = PackedStringArray(["test"])
	night.pins["w_t4"] = _pin("beast", "w_t4", ["wolf"])
	night.site = "w_t3"
	night.move_to("w_t4")
	if String(asks[-1].get("site", "")) != "w_t4":
		night.act("fight")
	_check(String(asks[-1].get("dark_kind", "")) == "" and run.night_encounter(asks[-1]).dark_kind == "", "스위치에서 night을 빼면 옛 전투로 돌아감")
	DarkBattleLogic.kinds_override = null
	# 전투력 (C-265)
	var plain: NightMapLogic = _night_with(run, {})
	plain.party_power = 1000.0
	var scout_pin: Dictionary = _pin("bandit", "e_t1", ["bandit|empire_scout"])
	var bandit_pin: Dictionary = _pin("bandit", "e_t1", ["bandit|bandit"])
	_check(plain.power_ratio(scout_pin) > 0.0 and plain.power_ratio(bandit_pin) > 0.0, "추적자가 섞인 무리는 ×1.1 (추적자 한 명마다)")


func _test_carry() -> void:
	var run: RunState = _new_run()
	_check(run.uses_carry(), "새 전투로 넘긴 밤: 지닌 피를 챙김")
	if run.territory != null:
		run.territory.blood = 30
	else:
		run.blood = 30
	var stored := func() -> int: return run.territory.blood if run.territory != null else run.blood
	_check(run.carry_cap() == 10, "챙길 수 있는 최대 10")
	run.set_carry_pick(14)
	_check(run.carry_pick == 10, "0 ~ 10만 고를 수 있음")
	run.set_carry_pick(6)
	run._take_carry()
	_check(run.carried_blood == 6 and stored.call() == 24 and run.carried_tonight, "출정: 창고 피 30 → 24, 지닌 피 6")
	run._take_carry()
	_check(run.carried_blood == 6 and stored.call() == 24, "밤에 한 번만 (다시 못 챙김)")
	var saved: Dictionary = run.to_dict()
	var loaded: RunState = RunState.from_dict(run.plan, saved)
	_check(loaded.carried_blood == 6 and loaded.carry_pick == 6 and loaded.carried_tonight, "밤 중단 저장에 들어감 (지닌 피 · 고른 수)")
	var night: NightMapLogic = _night_with(run, {"w_t2": _pin("beast", "w_t2", ["wolf"])})
	var asks: Array[Dictionary] = []
	night.battle_requested.connect(func(r: Dictionary) -> void: asks.append(r))
	night.move_to("w_t2")
	if asks.is_empty():
		night.act("fight")
	var enc: EncounterData = run.night_encounter(asks[0])
	_check(enc.carried_blood == 6, "전투가 지닌 피 6으로 시작")
	var logic: DarkBattleLogic = run.instant_battle(enc, -1, 3) as DarkBattleLogic
	run.battle_done_lines(logic, enc)
	_check(run.carried_blood == logic.carried_blood, "전투가 끝나면 남은 지닌 피가 런으로 (밤 동안 이어짐: %d)" % run.carried_blood)
	RunState.settle_night_battle(logic, night)
	var left: int = run.carried_blood
	var before: int = stored.call()
	var back: int = run._return_carry(false)
	_check(back == mini(left, 6) + roundi(maxi(left - 6, 0) / 3.0) and stored.call() == before + back and run.carried_blood == 0 and not run.carried_tonight, "귀환: 남은 지닌 피 %d → 챙겨 간 6까지는 그대로, 더 찬 몫은 1/3 (%d, C-321)" % [left, back])
	run.carry_pick = 3
	run._take_carry()
	run.carried_blood = 10  # 낚아채서 더 참
	var again: RunState = RunState.from_dict(run.plan, JSON.parse_string(JSON.stringify(run.to_dict())))
	_check(again.carried_taken == 3 and again._return_carry(false) == 5, "챙겨 간 양이 저장에 들어감: 3 챙겨 10 남으면 3 + 2 = 5")
	var old_save: Dictionary = run.to_dict()
	old_save.erase("carried_taken")
	_check(RunState.from_dict(run.plan, old_save)._return_carry(false) == 10, "옛 밤 중단 저장: 지닌 만큼 다 돌아옴")
	run.carried_blood = 1  # 스킬에 씀
	_check(run._return_carry(false) == 1, "쓰고 남은 것이 적으면 남은 만큼만")
	run.carry_pick = 6
	run._take_carry()
	var held: int = stored.call()
	_check(run._return_carry(true) == 0 and stored.call() == held, "쫓겨 돌아오면 지닌 피를 전부 잃음")
	if run.territory != null:
		run.territory.blood = 3
	else:
		run.blood = 3
	run._take_carry()
	_check(run.carried_blood == 3 and stored.call() == 0, "창고가 모자라면 있는 만큼만")
	DarkBattleLogic.kinds_override = PackedStringArray(["test"])
	_check(not run.uses_carry(), "스위치에 night이 없으면 지닌 피를 안 챙김 (옛 전투)")
	DarkBattleLogic.kinds_override = null


func _test_instant() -> void:
	var run: RunState = _new_run()
	var bram: String = run.add_hunter(2, "archer", "브람", "h_bram")
	var brann: String = run.add_hunter(1, "warrior", "브란", "h_brann")
	run.sync_party()
	_check(Units.of(bram).talent == "trap" and Units.of(brann).talent == "pull", "동료 재주: 브람 = 덫 놓기 · 브란 = 끌어내기 (이름 있는 동료 표)")
	var sera: String = run.add_hunter(2, "archer", "세라", "h_sera")
	_check(Units.of(sera).talent == "torch_shot", "세라 = 횃불 쏘기 (같은 궁수여도 이름으로)")
	run.carried_blood = 5
	run.carried_tonight = true
	var night: NightMapLogic = _night_with(run, {"w_t2": _pin("beast", "w_t2", ["wolf|wolf"])})
	var asks: Array[Dictionary] = []
	night.battle_requested.connect(func(r: Dictionary) -> void: asks.append(r))
	night.move_to("w_t2")
	if asks.is_empty():
		night.act("fight")
	var enc: EncounterData = _join(run.night_encounter(asks[0]), run, [bram, brann])
	var a: BattleOutcome = run.instant_battle(enc, -1, 11)
	var b: BattleOutcome = run.instant_battle(_join(run.night_encounter(asks[0]), run, [bram, brann]), -1, 11)
	_check(a is DarkBattleLogic and (a as DarkBattleLogic).ai_policy == DarkTypes.Policy.CAREFUL, "즉결 = 새 전투를 「조심스러운 손」으로 끝까지")
	_check(a.get_result() == b.get_result() and is_equal_approx(a.time, b.time) and a.get_lord().hp == b.get_lord().hp and (a as DarkBattleLogic).carried_blood == (b as DarkBattleLogic).carried_blood,
			"같은 씨앗 = 같은 결과 (%s · %s)" % [(a as DarkBattleLogic).result_title(), a.time_text()])
	_check(a.get_result() == BattleOutcome.Result.VICTORY and (a as DarkBattleLogic).lit_snatches == 0, "늑대 둘: 이김 · 불빛 안은 안 건드림")
	var dark_logic: DarkBattleLogic = a as DarkBattleLogic
	var allies: Array = dark_logic.stage_units.filter(func(u: DarkUnit) -> bool: return u.is_ally())
	_check(allies.size() >= 2 and dark_logic.get_lord() != null and not allies.any(func(u: DarkUnit) -> bool: return u.data.is_lord), "파티의 동료가 무대에 · 영주는 무대 밖 (HP는 있음)")
	_check(dark_logic.lord_skills.size() == 3 and dark_logic.lord_skills[1].id == "dh_whisper", "서장을 끝낸 (건너뛴) 영주: 박쥐 장막 · 속삭임 · 피의 가호")
	# 공격력 계열 칙령 (8-3 「그대로」): 영주 공격력에 걸려 낚아채기 피해가 됨 · 동료 공격력
	var plain_atk: int = DarkBattleLogic.from_encounter(_join(run.night_encounter(asks[0]), run, [bram]), run).get_lord().data.attack
	var plain_ally: int = 0
	for u in DarkBattleLogic.from_encounter(_join(run.night_encounter(asks[0]), run, [bram]), run).stage_units:
		if u.data.id == bram:
			plain_ally = u.data.attack
	run.edict_set.drawer.append("hungry_night")
	run.equip_edict("hungry_night")
	run.edict_set.drawer.append("blood_oath")
	run.equip_edict("blood_oath")
	run.battles_tonight = 0
	var buffed: DarkBattleLogic = DarkBattleLogic.from_encounter(_join(run.night_encounter(asks[0]), run, [bram]), run)
	var buffed_ally: int = 0
	for u in buffed.stage_units:
		if u.data.id == bram:
			buffed_ally = u.data.attack
	_check(run.has_edict("hungry_night") and buffed.get_lord().data.attack == roundi(plain_atk * 1.2), "칙령 「굶주린 밤」: 그 밤 첫 전투 영주 공격력 +20%% (%d → %d)" % [plain_atk, buffed.get_lord().data.attack])
	buffed.rng.seed = 1
	buffed.start()
	_check(buffed.snatch_damage() > DarkRules.new().snatch_power * plain_atk, "… 그대로 낚아채기 피해가 됨 (%d)" % buffed.snatch_damage())
	_check(run.has_edict("blood_oath") and buffed_ally > plain_ally, "칙령 「피의 서약」: 동료 공격력 + (%d → %d)" % [plain_ally, buffed_ally])
	run.battles_tonight = 1
	_check(DarkBattleLogic.from_encounter(run.night_encounter(asks[0]), run).get_lord().data.attack == plain_atk, "둘째 전투부터는 「굶주린 밤」이 안 걸림")
	run.unequip_edict("hungry_night")
	run.unequip_edict("blood_oath")
	# 영주 HP가 밤 내내 이어짐
	run.hp["lord"] = 77
	var carried: DarkBattleLogic = DarkBattleLogic.from_encounter(_join(run.night_encounter(asks[0]), run, [bram, brann]), run)
	_check(carried.get_lord().hp == 77, "영주 HP를 런에서 받음 (77)")
	carried.get_lord().hp = 60
	carried.rng.seed = 2
	carried.ai_policy = DarkTypes.Policy.CAREFUL
	carried.run_to_end()
	run.battle_done_lines(carried, enc)
	_check(int(run.hp["lord"]) == 60, "전투가 끝나면 영주 HP를 런에 돌려줌 (60)")
	RunState.settle_night_battle(carried, night)
	_check(night.wins == 1 and night.flags.has("held:w_t2") and int(night.loot.get("blood", 0)) == carried.get_blood_to_storage(), "정산: 승리 수 · 불 꺼진 땅 · 전리품 피 %d" % carried.get_blood_to_storage())


func _test_rout_retreat() -> void:
	var run: RunState = _new_run()
	var bram: String = run.add_hunter(2, "archer", "브람", "h_bram")
	run.sync_party()
	run.carried_blood = 4
	run.carried_tonight = true
	var night: NightMapLogic = _night_with(run, {"w_t2": _pin("beast", "w_t2", ["wolf|wolf|wolf"])})
	night.loot = {"gold": 41, "blood": 10, "hide": 3}
	var asks: Array[Dictionary] = []
	night.battle_requested.connect(func(r: Dictionary) -> void: asks.append(r))
	night.move_to("w_t2")
	if asks.is_empty():
		night.act("fight")
	var enc: EncounterData = _join(run.night_encounter(asks[0]), run, [bram])
	# 빛에 밀려남
	var slow: DarkBattleLogic = DarkBattleLogic.from_encounter(enc, run)
	slow.rng.seed = 1
	slow.start()
	for u in slow.stage_units:
		u.speed = 0.001
		u.data = u.data.duplicate()
		u.data.attack = 0
		if not u.is_ally():
			u.pos = Vector2(860, 60)
		else:
			u.pos = Vector2(40, 480)
	slow.run_to_end()
	_check(slow.get_result() == BattleOutcome.Result.RETREAT and slow.extra_minutes == 60, "새벽빛이 다 덮으면 빛에 밀려남 (철수 +60분)")
	var minutes: int = night.minutes
	run.battle_done_lines(slow, enc)
	RunState.settle_night_battle(slow, night)
	_check(night.minutes == minutes + night.rules.minutes_battle + 60 and not night.returned and not night.routed, "밤 시간 = 전투 30분 + 철수 60분 · 밤은 계속")
	_check(run.battles_tonight == 1 and int(run.fatigue.get(bram, 0)) > 0 and not run.injured.has(bram) and night.wins == 0, "빛에 밀려남도 정산됨: 전투 수 · 동료 피로 (부상 · 승리 수는 아님)")
	_check(not night.pin_at("w_t2").is_empty() and int(night.pins["w_t2"].index) == 0 and not night.flags.has("held:w_t2") and not night.is_waiting_battle(), "자리는 못 얻음 (핀 그대로 — 다시 올 수 있음)")
	# 쫓겨 돌아옴: 동료가 다 쓰러진 뒤 영주 HP 0
	night.act("fight")
	var lost: DarkBattleLogic = DarkBattleLogic.from_encounter(_join(run.night_encounter(asks[-1]), run, [bram]), run)
	lost.rng.seed = 1
	lost.start()
	for u in lost.stage_units:
		if u.is_ally():
			lost._damage(u, 99999, null, {})
	lost.run_for(0.1)
	_check(lost.get_result() == BattleOutcome.Result.ONGOING and not lost.is_routed() and lost.lord_hunted(), "동료가 다 쓰러져도 안 끝남 (남은 적이 영주에게 덤빔)")
	lost.get_lord().hp = 1
	lost.run_to_end()
	_check(lost.get_result() == BattleOutcome.Result.DEFEAT and lost.is_routed() and lost.lord_down, "영주 HP 0 = 쫓겨 돌아옴")
	run.battle_done_lines(lost, enc)
	RunState.settle_night_battle(lost, night)
	_check(night.routed and night.returned and night.site == night._castle(), "강제 귀환 (게임 오버 아님)")
	_check(int(night.loot.get("gold", 0)) == 20 and int(night.loot.get("blood", 0)) == 5 and int(night.loot.get("hide", 0)) == 1, "그 밤 전리품 절반 (금화 41 → 20 · 피 10 → 5 · 가죽 3 → 1)")
	_check(night.suspicion == 5, "의심 +5")
	_check(run.injured.has(bram), "참가 동료 부상")
	var before: int = run.territory.blood if run.territory != null else run.blood
	run.end_night_map(night)
	_check(run.carried_blood == 0 and not run.carried_tonight, "지닌 피를 전부 잃음")
	_check((run.territory.blood if run.territory != null else run.blood) <= before + 5 + 1, "잃은 지닌 피는 창고로 안 돌아옴 (들어온 것은 전리품 피뿐)")
	# 쫓겨 돌아옴: 영주 HP 0
	var run2: RunState = _new_run()
	var bram2: String = run2.add_hunter(2, "archer", "브람", "h_bram")
	run2.carried_blood = 4
	run2.carried_tonight = true
	var night2: NightMapLogic = _night_with(run2, {"e_t1": _pin("bandit", "e_t1", ["bandit|bandit_archer"])})
	night2.site = "castle"
	var asks2: Array[Dictionary] = []
	night2.battle_requested.connect(func(r: Dictionary) -> void: asks2.append(r))
	night2.move_to("e_t1")
	if asks2.is_empty():
		night2.act("fight")
	var enc2: EncounterData = run2.night_encounter(asks2[0])
	var down: DarkBattleLogic = DarkBattleLogic.from_encounter(enc2, run2)
	down.rng.seed = 1
	down.start()
	down.get_lord().hp = 1
	var archer: DarkUnit = null
	var target: DarkUnit = null
	for u in down.stage_units:
		if not u.is_ally() and u.ranged:
			archer = u
		elif not u.is_ally():
			target = u
	_check(archer != null and target != null and down.is_lit(target.pos), "동쪽 무대: 적은 모닥불 불빛 안")
	archer.data = archer.data.duplicate()
	archer.data.humanoid = false  # 보고 달아나지 않고 쏘게
	down.snatch(target)
	down.run_for(0.2)
	_check(down.lord_down and down.is_routed() and down.get_injured_companions().is_empty(), "불빛 안에서 낚아채다 영주 HP 0 = 쫓겨 돌아옴 (동료는 안 다침)")
	run2.battle_done_lines(down, enc2)
	RunState.settle_night_battle(down, night2)
	_check(night2.routed and night2.returned, "강제 귀환")
	run2.end_night_map(night2)
	_check(int(run2.hp.get("lord", 0)) == 1, "돌아온 영주 HP는 1")


func _test_card_lines() -> void:
	DarkBattleLogic.kinds_override = PackedStringArray(["night"])
	var run: RunState = _new_run()
	var bram: String = run.add_hunter(2, "archer", "브람", "h_bram")
	run.stories.wins["h_bram"] = 1
	var rules: TerritoryRules = load("res://data/territory/rules.tres")
	var effect: Array = CompanionCards.info_hunter(run, rules, bram).effect
	_check(effect.has("함께 이긴 전투 1") and effect.any(func(l: String) -> bool: return l.begins_with("재주: ") and not l.contains("함께")) and not effect.any(func(l: String) -> bool: return l.begins_with("갈래: ")),
		"브람: 「재주: …」 · 「함께 이긴 전투 1」이 따로 한 줄 · 갈래가 없으면 그 줄 없음 (%s)" % [effect])
	run.hunter(bram).branch = "a"
	effect = CompanionCards.info_hunter(run, rules, bram).effect
	_check(effect.has("갈래: 길들인 이빨") and effect.has("함께 이긴 전투 1"), "갈래를 고르면 「갈래: 길들인 이빨」 한 줄 (%s)" % [effect])
	var nameless: String = run.add_hunter(1, "warrior")
	_check(not CompanionCards.info_hunter(run, rules, nameless).effect.any(func(l: String) -> bool: return l.begins_with("함께 이긴 전투")), "이름 없는 동료는 「함께 이긴 전투」 없음")
	DarkBattleLogic.kinds_override = null
	var font: Font = ThemeDB.fallback_font
	var wrapped: String = CardTile.wrap_words("재주: 덫 놓기 (★2) · 함께 이긴 전투 1", font, 11, 90.0)
	var words_ok: bool = wrapped.replace("\n", " ") == "재주: 덫 놓기 (★2) · 함께 이긴 전투 1"
	_check(wrapped.contains("\n") and words_ok and Array(wrapped.split("\n")).all(func(l: String) -> bool: return font.get_string_size(l, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x <= 90.0 or not l.contains(" ")),
		"wrap_words: 띄어쓰기 자리에서만 줄이 바뀌고 줄마다 폭 안 (%s)" % wrapped.replace("\n", " / "))
	_check(CardTile.wrap_words("짧은 글", font, 11, 200.0) == "짧은 글" and CardTile.wrap_words("가\n나", font, 11, 200.0) == "가\n나", "짧으면 그대로 · 있던 줄바꿈 그대로")
