extends SceneTree
## 2막의 첫날 (docs/changes/act2-start.md): 집들이 → 땅 고르기 → 서쪽 큰길이 14칸까지 열림 → 밤에 걸어가 등 훔치기 → 훔쳤을 때 · 못 훔쳤을 때 · 쉬었을 때의 다음 날.
## 실행: Godot 콘솔 exe --headless --path . --script res://tests/test_act2_first_day.gd

const LAMP: String = "w_t14"

var _failures: int = 0
var gs: GameStore


func _initialize() -> void:
	create_timer(200.0).timeout.connect(func() -> void:
		print("FAIL 시간 초과")
		quit(2))
	_go.call_deferred()


func _check(cond: bool, label: String) -> void:
	print("  %s %s" % ["ok  " if cond else "FAIL", label])
	if not cond:
		_failures += 1


func _fresh() -> RunState:
	gs.start_act2_trial(false)
	return gs.run


func _night(run: RunState) -> NightMapLogic:
	run.run_day()
	run.leave_territory()
	return run.make_night_map()


## 줄기를 한 칸씩 걸어감. 싸움이 걸리면 그 칸 이름을 적고 이긴 것으로 넘김
func _walk(night: NightMapLogic, last: int) -> Array[String]:
	var fights: Array[String] = []
	for k in range(int(night.map.site(night.site).get("trunk_k", 0)) + 1, last + 1):
		var to: String = "w_t%d" % k
		if not night.can_move(to):
			_check(false, "%s로 갈 수 있음 (%s)" % [to, night.move_block_reason(to)])
			return fights
		night.move_to(to)
		if night.pin_here().has("instant_ask"):
			night.site_work.act("fight")
		if night.is_waiting_battle() and to != LAMP:
			fights.append(to)
			night.fight.resolve_battle(BattleOutcome.Result.VICTORY)
		if night.choice_asking():
			night.pins.erase(to)
	return fights


## 느려서 나눔: AI 전투는 test_act2_lamp_rush · test_act2_lamp_clear
func _checks() -> void:
	_test_morning()
	_test_steal()
	_test_miss()
	_test_suspicion()


func _go() -> void:
	await process_frame
	gs = root.get_node("GameState")
	_checks()
	print("실패 %d개" % _failures if _failures > 0 else "모두 통과")
	quit(1 if _failures > 0 else 0)


func _test_morning() -> void:
	print("[13일 아침]")
	var run: RunState = _fresh()
	_check(Act2Plan.scene_due(run) == "house", "집들이 장면이 기다림")
	var story: StoryScript = Act2Plan.take_scene(run, "house")
	var all: String = JSON.stringify(story.pages)
	_check(story.line_count() > 20 and all.contains("화약 수레 1대"), "대사 %d줄 · 화약 수레를 턴 판에는 청구서 한 줄 더" % story.line_count())
	_check(Act2Plan.scene_due(run) == "", "한 번만 나옴")
	run.field_flags.erase("prep10:powder")
	_check(not JSON.stringify(Act2Plan.take_scene(run, "house").pages).contains("화약 수레 1대"), "안 턴 판에는 없음")
	_check(run.quests.main_line().contains("이웃의 등") and Act2Plan.step(run) == "pick", "할 일: %s" % run.quests.main_line())
	_check(Act2Plan.card_state(run, "west") == "hostile" and Act2Plan.card_state(run, "north") == "later" and Act2Plan.card_state(run, "south") == "hostile" and not Act2Plan.can_front(run, "south"), "서쪽과 남쪽 가운데 고름, 첫 땅은 정문으로 못 감")
	_check(not run.day_map().site_open("w_t8"), "고르기 전에는 8칸이 막힘")
	_check(Act2Plan.pick(run, "north") == "" and Act2Plan.pick(run, "west") != "" and Act2Plan.pick(run, "west") == "", "서쪽을 한 번 고름")
	var map: NightMapLogic = run.day_map()
	_check(map.site_open("w_t8") and map.site_open(LAMP) and not map.site_open("w_t15") and not map.site_open("w_b2_1") and not map.site_open("n_t8"), "서쪽 줄기만 14칸까지 열림")
	_check(String(map.pin_at(LAMP).get("kind", "")) == "lamp" and map.site_visible(LAMP), "낮 지도에 등이 보임")
	var copy: RunState = RunState.from_dict(run.plan, JSON.parse_string(JSON.stringify(run.to_dict())))
	_check(Act2Plan.target(copy.field_flags) == "west" and copy.quests.main_site() == LAMP, "저장하고 불러와도 그대로")


func _test_steal() -> void:
	print("[밤: 걸어가서 훔침]")
	for seed in [1, 2, 3]:
		var run: RunState = _fresh()
		run.rng.seed = seed
		Act2Plan.take_scene(run, "house")
		Act2Plan.pick(run, "west")
		var night: NightMapLogic = _night(run)
		var fights: Array[String] = _walk(night, 14)
		_check(night.home_site == "w_t7" and fights.is_empty(), "늑대 부락에서 나가고 8 ~ 13칸에는 싸움이 없음 %s" % [fights])
		_check(night.is_waiting_battle() and Array(night.fight.battle.get("hands", [])) == ["lantern"], "14칸에 닿으면 등 훔치기 (%s)" % night.clock_text())
		if seed > 1 or not night.is_waiting_battle():
			continue
		var encounter: EncounterData = run.night_encounter(night.fight.battle)
		_check(encounter.stage == "west_wood_01" and not encounter.no_enrage and encounter.enemies.size() == 5 and encounter.witnesses == 0, "서쪽 숲 · 적 다섯 · 새벽빛이 있음")
		_check(run.dark_battle(encounter).gimmick is GimmickLantern, "등 장치가 붙음")
		_check(not night.can_instant(night.pin_here()) and night.fight.danger(night.pin_here()) >= 1, "싸우지 않고 이기기는 안 됨")
		night.fight.resolve_battle(BattleOutcome.Result.VICTORY)
		_check(Act2Plan.lamp_of(night.flags, "west") == "stolen" and night.base_open(LAMP), "등을 훔치고 숯쟁이 마을의 포탈이 이어짐")
		_check(night.site_open("w_b2_1") and not night.site_open("w_t15") and not night.site_open("w_b5_1"), "바깥의 옆 가지까지 어두워짐 (15칸부터는 그대로)")
		_check(Act2Plan.step(run, night.flags) == "carried", "할 일: %s" % run.quests.main_line(night.flags, true))
		var twin: NightMapLogic = NightMapLogic.from_dict(JSON.parse_string(JSON.stringify(night.to_dict())), night.rules)
		_check(twin != null and twin.site == LAMP and twin.site_open("w_b2_1"), "밤 도중 저장도 이어짐")
		night.go_home()
		_check(night.returned and not night.is_dawn(), "포탈로 바로 돌아옴 (%s)" % night.clock_text())
		run.end_night_map(night)
		_check(run.deploy_site == LAMP, "다음 밤은 숯쟁이 마을에서 나감")
		_check(Act2Plan.scene_due(run) == "west_stolen", "다음 날 아스트라가 찾아옴")
		_check(JSON.stringify(Act2Plan.take_scene(run, "west_stolen").pages).contains("목욕을 해"), "훔친 판의 대사")
		_check(Act2Plan.step(run) == "guard" and Act2Plan.scene_due(run) == "", "할 일: %s" % run.quests.main_line())
		var next: NightMapLogic = _night(run)
		_check(String(next.pin_at(LAMP).get("kind", "")) != "lamp" and next.home_targets().has(LAMP), "다음 밤: 등은 없고 거기서 나갈 수 있음")


func _test_miss() -> void:
	print("[못 훔침 · 쉼]")
	var run: RunState = _fresh()
	var night: NightMapLogic = _night(run)
	_check(Act2Plan.target(run.field_flags) == "west" and night.site_open(LAMP), "안 고르고 나가면 서쪽")
	_walk(night, 14)
	var day: int = run.current_day()
	night.fight.resolve_battle(BattleOutcome.Result.DEFEAT)
	_check(night.returned and Act2Plan.lamp_of(night.flags, "west") == "", "지면 그 밤은 끝")
	run.end_night_map(night)
	_check(run.act_over == "" and run.current_day() == day, "게임은 이어짐")
	_check(Act2Plan.lamp_of(run.field_flags, "west") == "missed" and run.field_flags.has(Flags.BASE_OPEN + LAMP), "주인이 길과 14칸 거점을 열어 줌")
	var map: NightMapLogic = run.day_map()
	_check(map.site_open(LAMP) and not map.site_open("w_b2_1"), "옆 가지는 아직 막힘")
	Act2Plan.take_scene(run, "house")
	_check(Act2Plan.scene_due(run) == "west_missed", "못 훔친 판의 장면")
	run = _fresh()
	run.run_day()
	run.leave_territory()
	run.rest_night()
	_check(Act2Plan.lamp_of(run.field_flags, "west") == "missed", "쉰 밤도 못 훔친 것")


func _test_suspicion() -> void:
	print("[의심]")
	var run: RunState = _fresh()
	run.territory.suspicion = 90
	run.territory.secret.embraced = true
	run.territory.secret.add(40)
	_check(run.territory.suspicion == 100 and not run.territory.secret.crusade_pending(), "100이어도 교단은 안 옴")
	gs.start_act2_trial(true)
	gs.run.territory.suspicion = 85
	gs.run.begin_act2()
	_check(gs.run.territory.suspicion == 60, "60보다 높으면 60에서 시작")


func _test_battle(ways: Array[bool]) -> void:
	print("[2막 첫날의 파티로 등 훔치기 (AI)]")
	for rush: bool in ways:
		var wins: int = 0
		var seconds: float = 0.0
		var hp: float = 0.0
		var fallen: int = 0
		for i in 6:
			var run: RunState = _fresh()
			run.rng.seed = i
			Act2Plan.pick(run, "west")
			var night: NightMapLogic = _night(run)
			night.site = LAMP
			night.arrive_pin()
			var logic: DarkBattleLogic = run.dark_battle(run.night_encounter(night.fight.battle), 100 + i)
			logic.ai_policy = DarkTypes.Policy.CAREFUL
			(logic.gimmick as GimmickLantern).ai_rush = rush
			for n in 6000:
				logic.step()
				if logic.is_over():
					break
			wins += 1 if logic.get_result() == BattleOutcome.Result.VICTORY else 0
			seconds += logic.time / 6.0
			hp += maxf(logic.get_lord().hp_ratio(), 0.0) / 6.0
			fallen += logic.get_injured_companions().size()
		var how: String = "빨리 나가기" if rush else "다 잡고 나가기"
		print("  -- %s: 승 %d/6 · %.0f초 · 영주 HP %d%% · 쓰러진 동료 %d" % [how, wins, seconds, roundi(hp * 100.0), fallen])
		_check(wins >= 4, "%s로도 이길 수 있음" % how)
