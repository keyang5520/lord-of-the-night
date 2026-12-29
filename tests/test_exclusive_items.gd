extends SceneTree
## 동료 전용 아이템 (C-264): 데이터 다섯 · 핵심 재료 한 번 · 대장간 제작 · 저장 · 전투 효과 다섯 · 주인이 쓰러지면 없음 · 옛 이야기는 그대로.
## 실행: Godot_v4.7.2-stable_win64_console.exe --headless --path . --script res://tests/test_exclusive_items.gd

const FIVE: Dictionary = {"h_bram": "ex_bram", "h_brann": "ex_brann", "h_kas": "ex_kas", "h_sera": "ex_sera", "h_elin": "ex_elin"}
var _failures: int = 0


func _init() -> void:
	_items()
	_steps()
	_preset()
	_battle()
	print("")
	print("실패 %d개" % _failures if _failures > 0 else "모두 통과")
	quit(1 if _failures > 0 else 0)


func _check(cond: bool, label: String) -> void:
	if cond:
		print("  ok   ", label)
	else:
		_failures += 1
		print("  FAIL ", label)


func _new_run(oath: bool = true) -> RunState:
	var run := RunState.new(load("res://data/run/stage1_field.tres"))
	run.rng.seed = 3
	run.start()
	if oath:
		TestPreset.to_first_night(run)
	return run


func _join(run: RunState, named: String) -> String:
	var data: RescueData = RescueData.of(named)
	return run.add_hunter(data.join_star, data.job, data.display_name, named)


func _smithy(run: RunState) -> void:
	run.territory.buildings.append({"uid": 9901, "id": "smithy", "pos": Vector2i(0, 0), "days_left": 0, "level": 1, "assigned": "", "build_min": 0})
	var book: ResidentBook = run.territory.book
	if book.people.is_empty():
		book.add_new(1, "migrant")
	book.seat(book.people[0], 9901)  # 주인이 있어야 만듦 (C-281)


func _reload(run: RunState) -> RunState:
	return RunState.from_dict(run.plan, JSON.parse_string(JSON.stringify(run.to_dict())))


func _items() -> void:
	print("[재료 → 제작]")
	for named: String in FIVE:
		var data: ExclusiveData = ExclusiveData.of_owner(named)
		_check(data != null and data.id == FIVE[named] and data.value > 0.0 and data.icon() != null and data.core_icon() != null, "%s: 「%s」 · 그림 둘" % [named, data.display_name])
	var run: RunState = _new_run()
	var bram: ExclusiveData = ExclusiveData.of("ex_bram")
	_check(run.gear_rack.exclusive_list().is_empty(), "합류 전엔 대장간 목록에 없음")
	var id: String = _join(run, "h_bram")
	_check(run.gear_rack.exclusive_block_reason(bram).contains("잿빛 송곳니"), "재료가 없으면 얻는 곳: 「%s」" % run.gear_rack.exclusive_block_reason(bram))
	_check(run.gear_rack.give_exclusive_core("h_bram") and not run.gear_rack.give_exclusive_core("h_bram") and not run.gear_rack.give_exclusive_core("h_odo"), "핵심 재료는 한 번만 · 1막 다섯이 아니면 없음")
	_check(run.gear_rack.exclusive_block_reason(bram) == "대장간이 필요" and not run.gear_rack.craft_exclusive(bram), "대장간이 없으면 못 만듦")
	_smithy(run)
	run.territory.logistics.remove("wood", run.territory.available("wood"))
	_check(run.gear_rack.exclusive_block_reason(bram).contains("부족"), "흔한 재료 부족: 「%s」" % run.gear_rack.exclusive_block_reason(bram))
	run.territory.gain("wood", 12)
	run.territory.book.unseat(run.territory.book.seated(9901)[0])
	run.territory.orders.append({"id": "tool", "grade": 0, "at": 0})
	_check(run.gear_rack.exclusive_block_reason(bram).begins_with("오늘 주문은 1개"), "하루 주문 수를 무기 · 도구와 같이 씀")
	run.territory.orders.clear()
	var wood: int = run.territory.available("wood")
	_check(run.gear_rack.exclusive_of(id) == null and run.gear_rack.craft_exclusive(bram) and run.territory.available("wood") == wood - 10, "빈 대장간에서도 주문됨 · 나무 10만 빠짐")
	_check(run.gear_rack.exclusive_of(id) == null and run.gear_rack.exclusive_ordered("h_bram") and run.gear_rack.exclusive_block_reason(bram) == "만드는 중", "아직 끼지 않음: 만드는 중")
	run = _reload(run)
	_check(run.gear_rack.exclusive_ordered("h_bram") and String(run.territory.orders[0].id) == "ex_bram", "만드는 중에 저장하고 불러와도 그대로")
	var had: int = run.gear_rack.gear.size()
	run.run_day()
	_check(run.territory.orders.is_empty() and run.gear_rack.gear.size() == had and run.last_report.any(func(l: String) -> bool: return l.contains("송곳니 목걸이") and l.contains("완성")), "새벽에 완성 · 보고 한 줄")
	_check(run.gear_rack.exclusive_of(id) == bram and run.unit_view(id).gear_options.has("ex_bram") and not run.unit_view("lord").gear_options.has("ex_bram"), "하겐에게 바로 끼워짐 (영주는 아님)")
	_check(not run.gear_rack.craft_exclusive(bram), "두 번 못 만듦")
	var back: RunState = _reload(run)
	_check(back.gear_rack.exclusive_of(id) == bram and not back.gear_rack.give_exclusive_core("h_bram"), "저장하고 불러와도 그대로")
	var early: RunState = _new_run()
	early.gear_rack.give_exclusive_core("h_kas")
	_smithy(early)
	_check(early.gear_rack.exclusive_block_reason(ExclusiveData.of("ex_kas")).contains("합류"), "재료가 먼저 와도 합류한 뒤에 만듦")


func _steps() -> void:
	print("[2일 밤 → 3일 낮]")
	var run: RunState = _new_run()
	var bram: String = _join(run, "h_bram")
	var ids: Array = OpeningQuest.steps().map(func(s: Dictionary) -> String: return String(s.id))
	_check(ids.size() == 22 and not ids.has("p_supper") and not ids.has("p_equip"), "저녁 식사 · 장신구 끼우기 단계 없음 (%d단계)" % ids.size())
	_check(ids.find("p_smithy") == ids.find("p_edict") + 1 and ids.find("p_field") == ids.find("p_necklace") + 1 and ids.find("p_guild") == ids.find("p_field") + 1, "칙령 → 대장간 → 목걸이 (3일) → 농장 → 길드 (4일)")
	var saved := OpeningQuest.new(run)
	saved.load_dict({"done": ids.filter(func(id: String) -> bool: return id != "p_field")})
	_check(not saved.active(), "서장을 끝낸 옛 저장은 다시 서장이 안 됨")
	saved.load_dict({"done": ids.slice(0, ids.find("p_field"))})
	run.territory.day = 3
	run.field_flags["slain:" + OpeningQuest.FANG_SITE] = true
	_check(saved.current(false).is_empty() and saved.resting(), "3일 오후: 농장 · 길드는 아직 (4일부터)")
	run.field_flags.erase("slain:" + OpeningQuest.FANG_SITE)
	run.territory.day = 4
	_check(String(saved.current(false).id) == "p_field" and BuildUnlocks.STEP_BUILDINGS["p_field"] == ["farm"], "칙령까지 끝낸 저장은 농장부터")
	_check(int(OpeningQuest.step_of("p_edict").reward.get("wood", 0)) == 20, "칙령 보상에 나무 20 (농장 값)")
	_check(ids.find("p_spoils") < ids.find("p_smithy") and ids.find("p_smithy") < ids.find("p_necklace"), "전리품 → 대장간 → 목걸이")
	run.opening.done.assign(ids.slice(0, ids.find("p_storage")))
	run.territory.buildings.append({"uid": 9902, "id": "storehouse", "pos": Vector2i(0, 0), "days_left": 1, "level": 1, "assigned": "", "build_min": 10})
	run.opening.tick()
	_check(run.opening.is_done("p_storage") and run.field_flags.has(NightMapLogic.READY_FLAG), "창고를 놓으면 송곳니 굴이 열림")
	var night: NightMapLogic = run.make_night_map()
	_check(not night.fang_too_early(), "2일 밤 지도에서 굴이 안 잠김")
	night.specials.append({"type": "exclusive", "id": "h_bram"})
	var notes: Array[String] = []
	run._night_specials(night, notes)
	_check(run.gear_rack.exclusives.get("h_bram", "") == "core" and notes[-1].contains("송곳니 목걸이"), "귀환 정산: 「%s」" % notes[-1])
	run.opening.done.assign(ids.slice(0, ids.find("p_smithy")))
	run.sync_unlocks()
	_check(run.territory.unlocks.is_open("smithy"), "3일 낮에 대장간이 열림 (연구 없이)")
	_smithy(run)
	run.opening.tick()
	run.spoils.edict_set.wear(["busy_hands"])
	run.opening.tick()
	_check(run.opening.is_done("p_smithy") and String(run.opening.current(false).id) == "p_necklace", "대장간을 놓으면 다음은 목걸이")
	run.territory.gain("wood", 20)
	run.gear_rack.craft_exclusive(ExclusiveData.of("ex_bram"))
	run.opening.tick()
	_check(run.opening.is_done("p_necklace") and run.gear_rack.exclusive_of(bram) == null, "주문하면 단계 끝 (완성은 새벽)")


func _preset() -> void:
	print("[테스트 영지]")
	var run := RunState.new(load("res://data/run/stage1_field.tres"))
	run.start()
	var warn: Array[String] = TestPreset.apply(run, TestPreset.read("res://data/run/test_mid_day6_exclusive.json"))
	_check(warn.is_empty(), "경고 없음 %s" % [warn])
	_check(run.gear_rack.exclusive_list().size() == 5 and not SmithyWork.smithy(run.territory).is_empty(), "다섯 · 대장간")
	for data in run.gear_rack.exclusive_list():
		run.territory.orders.clear()  # 하루 주문 수는 빼고 봄
		_check(run.gear_rack.craft_exclusive(data), "%s 만듦 %s" % [data.display_name, run.gear_rack.exclusive_block_reason(data)])


## 5인 전투를 전용 아이템 켬 / 끔으로
func _fight(on: bool, mates: Array[String]) -> DarkBattleLogic:
	DarkTestPlan.cheats = {"exclusive": on}
	DarkTestPlan.mates = mates
	var logic := DarkBattleLogic.from_encounter(DarkTestPlan.build(), null)
	logic.rng.seed = 5
	logic.start()
	return logic


func _mate(logic: DarkBattleLogic, talent: String) -> DarkUnit:
	for unit in logic.stage_units:
		if unit.is_ally() and unit.talent == talent:
			return unit
	return null


## 어둠 속에 선 튼튼한 적 하나
func _prey(logic: DarkBattleLogic) -> DarkUnit:
	for unit in logic.stage_units:
		if unit.team == BattleUnit.Team.ENEMY and unit.on_stage() and unit.tag == "":
			unit.data = unit.data.duplicate()
			unit.data.max_hp = 9000
			unit.hp = 9000
			return unit
	for unit in logic.stage_units:
		if unit.team == BattleUnit.Team.ENEMY and unit.on_stage():
			unit.data = unit.data.duplicate()
			unit.data.max_hp = 9000
			unit.hp = 9000
			return unit
	return null


func _battle() -> void:
	print("[전투 효과]")
	var four: Array[String] = ["bram", "bran", "kas", "elin"]
	for on: bool in [false, true]:
		var word: String = "켬" if on else "끔"
		var logic: DarkBattleLogic = _fight(on, four)
		var says: Array[String] = []
		logic.exclusive_used.connect(func(_u: DarkUnit, text: String) -> void: says.append(text))
		var foe: DarkUnit = _prey(logic)
		var plain: int = logic.snatch_damage(foe)
		foe.rooted = 3.0
		_check(absf(float(logic.snatch_damage(foe)) / plain - (1.5 if on else 1.0)) < 0.03, "%s · 하겐: 덫에 걸린 적 피해 %d → %d" % [word, plain, logic.snatch_damage(foe)])
		var bram: DarkUnit = _mate(logic, "trap")
		var hp: int = bram.hp
		bram.hp = 0
		_check(logic.snatch_damage(foe) == plain, "%s · 하겐이 쓰러지면 효과 없음" % word)
		bram.hp = hp
		foe.rooted = 0.0
		var brann: DarkUnit = _mate(logic, "pull")
		foe.taunt_by = brann
		foe.taunt_left = 3.0
		foe.pulled = true
		brann.hp = 10
		logic.snatch_cd = 0.0
		logic.dazzle = 0.0
		logic.snatch(foe)
		_check((brann.hp > 10) == on and logic.snatch_cd > 0.0, "%s · 브란: HP 10 → %d" % [word, brann.hp])
		var after: int = brann.hp
		logic.snatch_cd = 0.0
		logic.snatch(foe)
		_check(brann.hp == after, "%s · 끌어낸 적 하나에 한 번" % word)
		foe.seized = 1.0
		logic.snatch_cd = 0.0
		logic.snatch(foe)
		_check((logic.snatch_cd == 0.0) == on, "%s · 카스: 낚아채기 재사용 %.1f초" % [word, logic.snatch_cd])
		if on:
			logic.snatch(foe)
		_check(logic.snatch_cd > 0.0, "%s · 두 번째부터는 보통 재사용" % word)
		logic.add_dark_zone(foe.pos)
		for unit in logic.stage_units:
			if unit.is_ally():
				unit.hp = 20
		logic.snatch_cd = 0.0
		logic.snatch(foe)
		_check(_mate(logic, "aid").hp == 20, "%s · 엘린의 연기가 아닌 어둠은 회복 없음" % word)
		logic.dark_zones[-1]["incense"] = true
		logic.snatch_cd = 0.0
		logic.snatch(foe)
		_check(logic.stage_units.all(func(u: DarkUnit) -> bool: return not u.is_ally() or (u.hp > 20) == on), "%s · 엘린: 동료 모두 회복" % word)
		_check(says.size() == (3 if on else 0), "%s · 화면에 띄운 글 %s" % [word, says])
		var sera_mates: Array[String] = ["sera", "bran"]
		var other: DarkBattleLogic = _fight(on, sera_mates)
		var torch: DarkUnit = _prey(other)
		torch.torch_radius = 60.0
		torch.torch_off = 0.0
		other.carried_blood = 2
		other._torch_shot(_mate(other, "torch_shot"))
		_check(other.carried_blood == (3 if on else 2), "%s · 세라: 지닌 피 2 → %d" % [word, other.carried_blood])
	for i in 2:  # 끝까지 돌려도 멈추지 않음
		var full: DarkBattleLogic = _fight(i == 1, four)
		full.ai_policy = DarkTypes.Policy.CAREFUL
		full.run_to_end(600.0)
		_check(full.is_over(), "끝까지 %s: %.0f초 · 결과 %d" % ["켬" if i == 1 else "끔", full.time, full.get_result()])
	DarkTestPlan.cheats = {}
