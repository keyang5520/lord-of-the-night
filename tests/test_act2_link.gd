extends SceneTree
## 본편의 1막 끝 → 2막 (RunState.begin_act2, docs/changes/act2-start.md): 여러 모양의 판이 결전을 진짜로 이기고 (end_night_map) 2막으로 넘어가 저장 · 불러오기 · 사흘의 낮과 밤까지 이어짐.
## 실행: Godot 콘솔 exe --headless --path . --script res://tests/test_act2_link.gd

const FINALE: String = "e_t23"

var _failures: int = 0
var gs: GameStore
var _base: Dictionary = {}


func _initialize() -> void:
	create_timer(400.0).timeout.connect(func() -> void:
		print("FAIL 시간 초과")
		quit(2))
	_go.call_deferred()


func _check(cond: bool, label: String) -> void:
	print("  %s %s" % ["ok  " if cond else "FAIL", label])
	if not cond:
		_failures += 1


func _go() -> void:
	await process_frame
	gs = root.get_node("GameState")
	_base = TestPreset.read(gs.ACT2_START)
	_play("동료 다섯 · 자애 · 12일", {"party": 5, "day": 12, "scale": 57, "suspicion": 24})
	_play("동료 하나 · 공포 · 10일 · 의심 95", {"party": 1, "day": 10, "scale": -60, "suspicion": 95})
	_play("동료 없음 · 15일 · 레벨 5 · 거점 없음 · 마을이 등을 돌림", {"party": 0, "day": 15, "scale": 0, "suspicion": 50, "level": 5, "bare": true})
	_test_leftovers()
	_test_same_night_army()
	_test_ways()
	print("실패 %d개" % _failures if _failures > 0 else "모두 통과")
	quit(1 if _failures > 0 else 0)


## 결전 날 아침의 판 (시작값에서 1막 승리만 뺀 것)
func _eve(how: Dictionary) -> RunState:
	gs.start_new_run()
	var p: Dictionary = _base.duplicate(true)
	p.day = int(how.day)
	p.nights_done = int(how.day) - 1
	p.suspicion = int(how.suspicion)
	p.lord.level = int(how.get("level", 9))
	p.hunters = (p.hunters as Array).slice(0, int(how.party))
	var names: Array = (p.hunters as Array).map(func(h: Dictionary) -> String: return String(h.named))
	for key: String in ["rescued", "wins"]:
		for named: String in (p.story[key] as Dictionary).keys():
			if not names.has(named):
				(p.story[key] as Dictionary).erase(named)
	p.act1_end.finale = (p.act1_end.finale as Array).filter(func(named: String) -> bool: return names.has(named))
	p.act1_end.rule_scale = int(how.scale)
	TestPreset.apply(gs.run, p)
	var run: RunState = gs.run
	run.act_over = ""
	run.field_flags.erase(Flags.ACT_WON)
	run.field_flags.erase(Flags.FINALE_PARTY)
	if bool(how.get("bare", false)):
		for key: String in run.field_flags.keys():
			if key.begins_with(Flags.BASE_OPEN) or key == Flags.GATE_FIXED or key == Flags.SLAIN + "e_t5" or key == Flags.SLAIN + "w_t5":
				run.field_flags.erase(key)
		run.territory.gate_building()["broken"] = true
		for at: String in ["w_t7", "s_t7", "n_t7"]:
			run.field_flags[Flags.HOSTILE + run.day_map().village_id(at)] = true
	return run


## 그 밤 남작 성까지 가서 결전을 이김. way: "finale" 성벽부터 · "surrender" 항복을 권해 안뜰부터. real = 전투를 규칙으로 끝까지 돌림 (적은 아주 약하게)
func _win(run: RunState, way: String = "finale", real: bool = false) -> NightMapLogic:
	run.run_day()
	run.leave_territory()
	var night: NightMapLogic = run.make_night_map()
	night.site = "e_t22"
	night.visited.append("e_t22")
	night.flags[Flags.SEEN + "e_t22"] = true
	night.pins.erase("e_t22")  # 걸어오지 않고 세운 칸: 어쩌다 놓인 순찰대가 「먼저 고르세요」로 길을 막지 않게
	_check(night.can_move(FINALE), "남작 성으로 들어감 %s" % night.move_block_reason(FINALE))
	night.move_to(FINALE)
	if way == "surrender":
		night.baron = {"k": 8, "base": 8}
	night.site_work.act(way)
	_check(night.finale_fighting() and int(night.pin_here().index) == (1 if way == "surrender" else 0), "%s → 결전이 시작됨" % way)
	for i in 3:
		if night.returned:
			break
		if not night.is_waiting_battle():
			night.site_work.act("fight")
		if not real:
			night.fight.resolve_battle(BattleOutcome.Result.VICTORY)
			continue
		var encounter: EncounterData = run.night_encounter(night.fight.battle)
		encounter.enemy_hp_mult *= 0.1
		encounter.enemy_atk_mult *= 0.1
		var logic: DarkBattleLogic = run.instant_battle(encounter)
		_check(logic.get_result() == BattleOutcome.Result.VICTORY, "전투 %d을 끝까지 싸워 이김" % (i + 1))
		DarkBattleScene.settle_lines(logic, encounter, run, night)
	return night


func _copy(run: RunState) -> RunState:
	return RunState.from_dict(run.plan, JSON.parse_string(JSON.stringify(run.to_dict())))


func _stock(run: RunState) -> Array:
	return [run.territory.gold, run.territory.blood, run.territory.available("wood"), run.exp.duplicate(), run.levels.duplicate(), run.territory.items.duplicate()]


func _play(title: String, how: Dictionary) -> void:
	print("[%s]" % title)
	var run: RunState = _eve(how)
	var day: int = int(how.day)
	var night: NightMapLogic = _win(run)
	_check(night.finale_result == "won" and night.returned, "결전을 이김 (%d일 밤)" % night.day)
	night.loot["gold"] = int(night.loot.get("gold", 0)) + 40
	var gold: int = run.territory.gold
	run.end_night_map(night)
	_check(run.act_over == "won:east" and run.hunter_list.size() == int(how.party), "1막 끝 · 동료 %d" % run.hunter_list.size())
	_check(run.territory.gold >= gold + 40 and run.dawn_pending, "마지막 밤의 전리품이 들어오고 새벽 소식이 기다림")
	run = _copy(run)  # 엔딩에서 껐다 켬
	var before: Array = _stock(run)
	var days: Array[int] = [run.night_index, run.territory.day]
	var sus: int = run.territory.suspicion
	run.begin_act2()
	_check(run.in_act2() and run.act_over == "" and [run.night_index, run.territory.day] == days and run.territory.day == day + 1, "%d일 아침: 날이 안 건너뜀" % run.territory.day)
	_check(_stock(run) == before, "전리품 · 경험치가 사라지거나 두 번 들어오지 않음")
	_check(run.dawn_pending and int((run.last_night.gained as Dictionary).get("gold", 0)) >= 40, "어젯밤 얻은 것이 새벽 소식에 남음")
	_check(run.territory.suspicion == mini(sus, Act2Plan.START_SUSPICION), "의심 %d → %d" % [sus, run.territory.suspicion])
	_check(run.quests.threat().get("kind", "") in ["", "suspicion"] and not run.defense.hunters_due(), "남은 군대 없음")
	run.field_flags[Flags.ACT2_IDLE] = 1
	run.territory.gold += 7
	before = _stock(run)
	run.begin_act2()
	_check(_stock(run) == before and run.territory.day == day + 1 and int(run.field_flags[Flags.ACT2_IDLE]) == 1, "두 번 불러도 그대로")
	run.field_flags.erase(Flags.ACT2_IDLE)
	run = _copy(run)
	gs.run = run
	_check(gs.run_scene() == gs.TERRITORY_SCENE and run.dawn_pending, "저장하고 불러오면 영지의 아침")
	run.field_flags.erase(TestPreset.NO_CUTSCENES)
	_check(Act2Plan.scene_due(run) == "house" and Act2Plan.step(run) == "pick", "집들이 · 땅 고르기")
	Act2Plan.take_scene(run, "house")
	_three_days(run, day + 1)
	_fort(run)


## 첫날 서쪽 등 → 둘째 날 경비와 주인 → 셋째 날 쉼
func _three_days(run: RunState, first: int) -> void:
	_check(Act2Plan.pick(run, "west") != "" and run.deploy_site == "w_t7", "서쪽을 고르면 늑대 부락의 포탈에서 나감")
	var night: NightMapLogic = _out(run)
	_check(night.day == first and night.home_site == "w_t7", "%d일 밤: %s에서 시작" % [night.day, night.home_site])
	_walk(night, "w_t", 14)
	_check(night.is_waiting_battle() and not run.night_encounter(night.fight.battle).party.is_empty(), "14칸의 등 전투가 열림")
	night.fight.resolve_battle(BattleOutcome.Result.VICTORY)
	night.go_home()
	run.end_night_map(night)
	run.night_done = true
	run = _copy(run)
	_check(run.act_over == "" and Act2Plan.lamp_of(run.field_flags, "west") == "stolen" and Act2Plan.scene_due(run) == "west_stolen", "등을 훔친 다음 날")
	night = _out(run)
	_check(night.day == first + 1 and night.home_site == "w_t14", "둘째 밤: 숯쟁이 마을에서 시작")
	_walk(night, "w_t", 17)
	if String(run.field_flags.get(Flags.RULE_PATH, "")) == "fear":  # 공포의 길: 경비가 달아나고 길이 비어 있음
		_check(not night.is_waiting_battle() and Act2Plan.duel_stage(night.flags, "west") == "lord", "17칸은 비어 있어 지나감")
	else:
		_check(night.is_waiting_battle(), "17칸 경비전")
		night.fight.resolve_battle(BattleOutcome.Result.VICTORY)
	_check(run.field_flags.has(Flags.ACT2_MET + "west") or night.flags.has(Flags.ACT2_MET + "west"), "그레이를 만남")
	night.returned = true
	run.end_night_map(night)
	_check(run.act_over == "" and run.territory.day == first + 2, "셋째 날 아침")
	run.run_day()
	run.leave_territory()
	run.rest_night()
	_check(run.act_over == "" and run.territory.day == first + 3 and run.in_act2() and not run.defense.hunters_due(), "쉬어도 이어짐 (%d일)" % run.territory.day)


## 24일: 백야 요새까지 걸어갈 수 있음 (요새를 못 가면 2막이 안 끝남)
func _fort(run: RunState) -> void:
	for realm: String in Act2Plan.ORDER:
		run.field_flags[Flags.ACT2_ROAD + realm] = Act2Plan.ROAD
		run.field_flags[Flags.ACT2_DUEL + realm] = Act2Plan.FOLDED
	run.field_flags[Flags.ACT2_REVEAL] = "told"
	run.field_flags[Flags.ACT2_HELD] = 3
	run.field_flags[Flags.ACT2_NORTH] = true
	run.field_flags[Flags.ACT2_DAY19] = run.territory.day - 4
	run.run_day()
	run.leave_territory()
	run.rest_night()
	_check(Act2Plan.step(run) == "fort", "24일")
	var night: NightMapLogic = _out(run)
	_check(night.home_site == "e_t20", "큰길 20칸의 포탈에서 나감 (%s)" % night.home_site)
	_walk(night, "e_t", 23)
	_check(night.site == FINALE and night.is_waiting_battle(), "백야 요새의 첫 판이 열림 (%s)" % night.site)


func _out(run: RunState) -> NightMapLogic:
	run.run_day()
	run.leave_territory()
	return run.make_night_map()


## 줄기를 한 칸씩. 가는 길의 싸움은 이긴 것으로, 마지막 칸의 싸움은 남김
func _walk(night: NightMapLogic, road: String, last: int) -> void:
	for k in range(int(night.map.site(night.site).get("trunk_k", 0)) + 1, last + 1):
		var to: String = road + str(k)
		if not night.can_move(to):
			_check(false, "%s로 갈 수 있음 (%s)" % [to, night.move_block_reason(to)])
			return
		night.move_to(to)
		if k == last:
			if not night.is_waiting_battle():
				for o: Dictionary in night.site_work.pin_options():
					if bool(o.get("enabled", true)) and not String(o.id) in ["pass", "leave"] and not night.is_waiting_battle():
						night.site_work.act(String(o.id))
			return
		if night.pin_here().has("instant_ask"):
			night.site_work.act("fight")
		if night.is_waiting_battle():
			night.fight.resolve_battle(BattleOutcome.Result.VICTORY)
		if night.choice_asking():
			night.pins.erase(to)


## 1막에서 남은 위협이 모두 걸린 판
func _test_leftovers() -> void:
	print("[남은 위협]")
	var run: RunState = _eve({"party": 2, "day": 13, "scale": 0, "suspicion": 100})
	run.end_night_map(_win(run))
	run.defense.counter = {"day": 14, "realm": "east", "finale": true}
	run.defense.hunters = {"held_day": 14}
	run.baron_front.siege = {"day": 14, "site": "e_t14", "baron": true}
	run.baron_front.baron_flag = {"k": 1, "base": 8, "day": 8, "forced": true}
	run.territory.secret.crusade_day = 14
	run.territory.secret.hunters_tonight = true
	run.territory.reasons.blockade = "on"
	run.field_flags[Flags.BASE_CLOSED + "e_t14"] = 20
	run.portal_pick = "e_t14"
	run.begin_act2()
	_check(run.quests.threat().is_empty() and not run.defense.hunters_due() and run.baron_front.baron_text() == "", "반격 · 포위 · 깃발 · 교단이 모두 걷힘")
	_check(run.day_map().base_open("e_t14") and run.territory.reasons.road_todo() == "" and run.portal_pick == "", "닫힌 포탈과 큰길이 다시 열림")
	run = _copy(run)
	for i in 3:
		run.run_day()
		run.leave_territory()
		run.rest_night()
	_check(run.act_over == "" and run.territory.day == 17, "사흘을 쉬어도 1막 끝으로 안 튕김")


## 결전에서 진 뒤 반격이 오는 밤에 다시 나가 남작을 이김
func _test_same_night_army() -> void:
	print("[반격이 오는 밤에 이김]")
	var run: RunState = _eve({"party": 3, "day": 13, "scale": 0, "suspicion": 20})
	run.defense.counter = {"day": 13, "realm": "east", "finale": true}
	run.defense.skip_hunters()
	run.end_night_map(_win(run))
	_check(run.act_over == "won:east" and run.defense.counter.is_empty() and run.defense.hunters.is_empty(), "이긴 것이 남음 (%s)" % run.act_over)


## 결전을 이기는 길마다 2막으로: 성벽부터 싸움 · 항복을 권해 안뜰부터. 밤 지도에 남은 1막 할 일은 2막에 안 나옴
func _test_ways() -> void:
	for way: String in ["finale", "surrender"]:
		print("[이기는 길: %s]" % way)
		var run: RunState = _eve({"party": 3, "day": 12, "scale": 0, "suspicion": 30})
		run.field_flags.erase(Flags.PREP10 + "powder")  # 화약 · 옆길 · 부탁을 안 하고 바로 결전
		run.field_flags.erase(Flags.ROAD10_END)
		run.field_flags.erase(Flags.PREP10 + "bond")
		run.field_flags[Flags.PREP10_PICK] = "bond:h_brann"
		run.field_flags[Flags.ROAD10] = "wolf"
		run.field_flags[Flags.ROAD10_DAY] = 11
		run.end_night_map(_win(run, way, true))
		_check(run.act_over == "won:east" and gs.run_scene() == gs.ENDING_SCENE, "엔딩으로 (%s)" % run.act_over)
		run.begin_act2()
		gs.save_dawn()
		_check(gs.load_run() and gs.run.in_act2() and gs.run_scene() == gs.TERRITORY_SCENE and gs.run.territory.day == 13, "새벽 저장을 열면 13일 영지")
		run = gs.run
		_check(Act2Plan.pick(run, "west") != "", "땅을 고름")
		var night: NightMapLogic = _out(run)
		var q: QuestLog = run.quests
		_check(q.stage(night.flags) == 0 and q.main_leftovers(night.flags, true).is_empty() and q.main_site(night.flags) == "w_t14", "「오늘 밤 갈 곳」의 메인은 2막 하나 (%s)" % q.main_site(night.flags))
		var old: Array = night.pins.values().filter(func(p: Dictionary) -> bool: return p.has("prep") or String(p.get("kind", "")) in ["core", "trap_box", "siege", "baron"])
		_check(old.is_empty(), "결전 · 결전 준비 · 남작군 핀이 없음 %s" % [old.map(func(p: Dictionary) -> String: return String(p.get("title", p.get("kind", ""))))])
