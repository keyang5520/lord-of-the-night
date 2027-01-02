extends SceneTree
## 2막의 두 이웃 땅 (docs/changes/act2-start.md): 서쪽 결판 (경비전 → 그레이 → 아스트라) → 점령 · 동맹 → 남쪽 등 훔치기 ② → 로완 → 오도. 진 밤 · 공포의 길 · 지킴이 · 부탁 · 저장.
## 실행: Godot 콘솔 exe --headless --path . --script res://tests/test_act2_lands.gd   (-- fights = AI로 전투마다 12판 재기)

var _failures: int = 0
var gs: GameStore


func _initialize() -> void:
	create_timer(500.0).timeout.connect(func() -> void:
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
	if "fights" in OS.get_cmdline_user_args():
		_fights()
	else:
		_test_story()
		_test_lost()
		_test_fear()
		_test_gimmicks()
	print("실패 %d개" % _failures if _failures > 0 else "모두 통과")
	quit(1 if _failures > 0 else 0)


## 등을 훔친 다음 날 낮부터. realm = 결판할 땅
func _at_duel(realm: String, outcome: String = Act2Plan.ALLY) -> RunState:
	gs.start_act2_trial(false)
	var run: RunState = gs.run
	var notes: Array[String] = []
	Act2Plan.pick(run, "west")
	Act2Plan.stole(run.field_flags, "west")
	Act2Plan.dawn(run, notes)
	if realm == "south":
		run.field_flags[Flags.ACT2_DEMAND + "west"] = true
		run.field_flags[Flags.ACT2_MET + "west"] = true
		run.field_flags[Flags.GATE + "west"] = true
		Act2Plan.meet(run, "west")
		Act2Plan.choose(run.field_flags, "west", outcome)
		Act2Plan.pick(run, "south")
		Act2Plan.stole(run.field_flags, "south")
		run.field_flags[Flags.ACT2_MET + "south"] = true
		Act2Plan.meet(run, "south")
		Act2Plan.dawn(run, notes)
	return run


func _night(run: RunState) -> NightMapLogic:
	run.run_day()
	run.leave_territory()
	var night: NightMapLogic = run.make_night_map()
	night.recruited.connect(run.rescue_log.on_rescued)
	return night


## 줄기를 그 칸까지 걸어감. 가는 길에 싸움이 걸리면 false
func _walk(night: NightMapLogic, letter: String, last: int) -> bool:
	for k in range(int(night.map.site(night.site).trunk_k) + 1, last + 1):
		var to: String = "%s_t%d" % [letter, k]
		if not night.can_move(to):
			_check(false, "%s로 갈 수 있음 (%s)" % [to, night.move_block_reason(to)])
			return false
		night.move_to(to)
		if night.is_waiting_battle() and k != last:
			_check(false, "%s에 싸움이 없음" % to)
			return false
	return true


func _sunrise(run: RunState, night: NightMapLogic) -> void:
	if not night.returned:
		night.go_home()
	run.end_night_map(night)
	run.night_done = true
	run.spoils.picks_left = 0


func _test_story() -> void:
	print("[14일: 서쪽 결판]")
	var run: RunState = _at_duel("west")
	_check(Act2Plan.step(run) == "guard" and run.deploy_site == "w_t14", "할 일: %s · 숯쟁이 마을에서 나감" % run.quests.main_line())
	var cost: Dictionary = Act2Plan.demand_cost(run, "west")
	_check(int(cost.steel) == 3 and int(cost.gold) == 45, "자애의 길이면 요구가 절반 %s" % [cost])
	var gold: int = run.territory.gold
	_check(Act2Plan.card_act(run, "west", "demand") != "" and run.territory.gold == gold - 45 and Act2Plan.card_act(run, "west", "demand") == "", "요구를 한 번 들어줌")
	var night: NightMapLogic = _night(run)
	_check(night.home_site == "w_t14" and night.site_open("w_t23") and not night.site_open("w_t15x"), "맨 안쪽까지 길이 보임")
	_check(not night.can_move("w_t18") and String(night.pin_at("w_t17").kind) == "land_guard", "경비를 넘어야 18칸으로")
	if not _walk(night, "w", 17):
		return
	_check(night.is_waiting_battle() and String(night.fight.battle.hands_stage) == "west_wood_02", "17칸: 경비전 (%s)" % night.clock_text())
	run.night_encounter(night.fight.battle)
	night.fight.resolve_battle(BattleOutcome.Result.VICTORY)
	_check(run.has_named("h_grey") and run.tonight_party_ids().size() >= 4, "그레이를 구해 이 밤부터 함께 (파티 %d)" % run.tonight_party_ids().size())
	_check(run.training.lord_known().any(func(s: SkillData) -> bool: return s.id == "dh_tether"), "내던지기를 배움 (칸 바꾸기: %s)" % run.rescue_log.oath_swap)
	_check(Act2Plan.step(run, night.flags) == "lord" and night.party_heal_pct == 25, "할 일: %s · 사이 회복 25%%" % run.quests.main_line(night.flags, true))
	if not _walk(night, "w", 23):
		return
	_check(night.is_waiting_battle(), "23칸: 주인전 (%s)" % night.clock_text())
	var hands: Array = Array(night.fight.battle.get("hands", []))
	_check(hands.has("cloud") and hands.has("leash"), "등을 훔쳤으면 구름 하나 더 · 그림자 목줄을 씀 %s" % [hands])
	var logic: DarkBattleLogic = run.dark_battle(run.night_encounter(night.fight.battle), 5)
	_check(logic.gimmick is GimmickScent and logic.stage_units.any(func(u: DarkUnit) -> bool: return u.talent == "howl"), "냄새 장치 · 그레이의 울음")
	night.fight.resolve_battle(BattleOutcome.Result.VICTORY)
	_check(night.choice_asking() and night.site_work.pin_options().size() == 2, "이긴 자리에서 점령 · 동맹을 고름")
	_check(night.site_work.act("leave") == "", "안 고르고는 못 떠남")
	night.site_work.act("land:ally")
	_check(Act2Plan.outcome_of(night.flags, "west") == "ally" and not night.choice_asking(), "동맹을 맺음")
	_check(night.minutes < night.night_length, "밤 안에 끝남 (%s)" % night.clock_text())
	_sunrise(run, night)
	print("[15일: 얻은 땅]")
	_check(Act2Plan.scene_due(run) == "west_stolen" or Act2Plan.scene_due(run) == "house", "안 본 장면부터 차례로")
	for i in 6:
		if Act2Plan.scene_due(run) != "":
			Act2Plan.take_scene(run, Act2Plan.scene_due(run))
	_check(Act2Plan.branch_due(run) == "west", "그레이가 표식을 어떻게 할지 물음")
	Act2Plan.pick_branch(run, "west", "a")
	var grey: Dictionary = run.hunter_list.filter(func(h: Dictionary) -> bool: return String(h.named) == "h_grey")[0]
	_check(Act2Plan.branch_due(run) == "" and run.unit_view(String(grey.id)).talent_branch == "a", "갈래가 전투에 들어감")
	_check(Act2Plan.card_state(run, "west") == "ally" and Act2Plan.step(run) == "pick" and run.deploy_site == "castle", "다음 땅을 고를 차례: %s" % run.quests.main_line())
	run.territory.gain("grain", 9)  # 이 무렵 곡식이 떨어져 있을 수 있음
	_check(Act2Plan.card_act(run, "west", "ask") != "" and Act2Plan.helper(run.field_flags) == "west" and Act2Plan.card_act(run, "west", "ask") == "", "부탁은 하루에 하나")
	night = _night(run)
	night.pins["w_t15"] = night.pins_maker.make_pin("beast", "w_t15", [])
	night.site = "w_t15"
	night.fight.request_pin_battle(night.pins["w_t15"])
	_check((night.fight.battle.reserves as Array) == ["were_scout"], "그 밤 첫 싸움에 은갈기가 옴")
	night.fight.battle = {}
	night.fight.request_pin_battle(night.pins["w_t15"])
	_check((night.fight.battle.reserves as Array).is_empty(), "한 밤에 한 번")
	night.fight.battle = {}
	night.returned = true
	_sunrise(run, night)
	_check(Act2Plan.target(run.field_flags) == "" and Act2Plan.lamp_of(run.field_flags, "south") == "", "남쪽을 안 고르면 쉬는 밤 (잃는 것 없음)")
	print("[남쪽: 종소리]")
	Act2Plan.pick(run, "south")
	night = _night(run)
	_check(night.home_site == "s_t7", "망령 수도원에서 나감")
	if not _walk(night, "s", 14):
		return
	logic = run.dark_battle(run.night_encounter(night.fight.battle), 5)
	_check(logic.gimmick is GimmickBellLantern, "종소리 등 훔치기 (%s)" % night.clock_text())
	night.fight.resolve_battle(BattleOutcome.Result.VICTORY)
	_check(run.has_named("h_rowan") and Act2Plan.lamp_of(night.flags, "south") == "stolen", "등을 훔치고 종을 치던 로완을 만남")
	_sunrise(run, night)
	_check(Act2Plan.scene_due(run) == "meet_south", "다음 날 먼저 로완과의 첫 만남")
	Act2Plan.take_scene(run, "meet_south")
	_check(Act2Plan.step(run) == "guard" and Act2Plan.scene_due(run) == "south_stolen", "그다음 오도 · 진짜 미라벨")
	_check(JSON.stringify(Act2Plan.take_scene(run, "south_stolen").pages).contains("제 환자예요"), "엘린이 먼저 알아봄")
	var copy: RunState = RunState.from_dict(run.plan, JSON.parse_string(JSON.stringify(run.to_dict())))
	_check(copy.has_named("h_rowan") and Act2Plan.step(copy) == "guard" and Act2Plan.outcome_of(copy.field_flags, "west") == "ally", "저장하고 불러와도 그대로")
	night = _night(run)
	if not _walk(night, "s", 17):
		return
	night.fight.resolve_battle(BattleOutcome.Result.VICTORY)
	if not _walk(night, "s", 23):
		return
	logic = run.dark_battle(run.night_encounter(night.fight.battle), 5)
	_check(logic.gimmick is GimmickToll and logic.orders, "오도의 종소리 · 사냥 순서와 내던지기")
	night.fight.resolve_battle(BattleOutcome.Result.VICTORY)
	_check(night.site_work.act("land:ally") == "", "요구를 안 들어줬으면 동맹을 못 고름")
	night.site_work.act("land:occupy")
	_sunrise(run, night)
	_check(Act2Plan.step(run) == "letter" and Act2Plan.card_state(run, "south") == "occupy", "두 땅을 얻음: %s" % run.quests.main_line())
	print("[지킴이]")
	var mate: String = String(run.hunter_list[0].id)
	var slots: int = run.hunter_slots()
	var stone: int = run.territory.amount_of("stone")
	Act2Plan._harvest(run, [] as Array[String])
	var half: int = run.territory.amount_of("stone") - stone
	_check(Act2Plan.card_act(run, "south", "keep:" + mate) != "" and not run.can_go_out(mate) and not run.hunter_party_ids().has(mate), "지킴이는 사냥에 못 나감")
	_check(run.hunter_slots() == maxi(slots - 1, mini(slots, 2)), "데려갈 칸 %d → %d (둘 아래로는 안 줆)" % [slots, run.hunter_slots()])
	stone = run.territory.amount_of("stone")
	Act2Plan._harvest(run, [] as Array[String])
	_check(half == 6 and run.territory.amount_of("stone") - stone == 18, "지킴이가 있으면 재료가 세 배 (%d → %d)" % [half, run.territory.amount_of("stone") - stone])
	Act2Plan.card_act(run, "south", "call:" + mate)
	_check(run.can_go_out(mate) and run.hunter_slots() == slots, "불러들이면 돌아옴")


func _test_lost() -> void:
	print("[진 밤 · 접어 둔 땅]")
	var run: RunState = _at_duel("west")
	var night: NightMapLogic = _night(run)
	_walk(night, "w", 17)
	night.fight.resolve_battle(BattleOutcome.Result.VICTORY)
	_walk(night, "w", 23)
	night.fight.resolve_battle(BattleOutcome.Result.DEFEAT)
	_check(night.returned and not night.routed, "주인에게 지면 물러남 (쫓겨난 벌은 없음)")
	_sunrise(run, night)
	_check(Act2Plan.step(run) == "lord" and int(run.field_flags[Flags.ACT2_LOST + "west"]) == 1 and run.has_named("h_grey"), "경비를 넘은 것과 그레이는 그대로")
	night = _night(run)
	_check(night.pin_at("w_t17").is_empty() and String(night.pin_at("w_t23").kind) == "land_lord" and night.road_open(night.map.roads.filter(func(r: Dictionary) -> bool: return [String(r.a), String(r.b)].has("w_t17") and [String(r.a), String(r.b)].has("w_t18"))[0]), "다음 밤은 주인부터")
	night.returned = true
	_sunrise(run, night)
	night = _night(run)
	night.returned = true
	_sunrise(run, night)
	_check(Act2Plan.card_state(run, "west") == "folded" and Act2Plan.next_land(run.field_flags) == "south", "세 번 놓치면 접어 둔 땅, 다음은 남쪽")


func _test_fear() -> void:
	print("[공포의 길]")
	var run: RunState = _at_duel("west")
	run.field_flags[Flags.RULE_PATH] = "fear"
	var night: NightMapLogic = _night(run)
	night.flags[Flags.RULE_PATH] = "fear"
	night.pins_maker.place_lamp()
	_walk(night, "w", 17)
	_check(not night.is_waiting_battle() and String(night.pin_here().get("kind", "")) == "land_open", "경비가 달아나고 없음")
	night.site_work.act("land_wait")
	_check(run.has_named("h_grey") and Act2Plan.step(run, night.flags) == "lord" and night.can_move("w_t18"), "싸움 없이 그레이를 만나고 길이 열림")


func _still(logic: DarkBattleLogic) -> void:
	for unit: DarkUnit in logic.stage_units:
		unit.frozen = 600.0
		unit.pos = Vector2(200, 440) if unit.is_ally() else Vector2(820, 60)


func _battle(realm: String, kind: String, seed: int = 5) -> DarkBattleLogic:
	var run: RunState = _at_duel(realm)
	run.rng.seed = seed
	var land: Dictionary = Act2Plan.land(realm)
	if kind == "duel":
		run.field_flags[Flags.ACT2_DUEL + realm] = Act2Plan.GUARD
		run.field_flags[Flags.GATE + realm] = true
		if realm == "west":
			run.field_flags[Flags.ACT2_MET + realm] = true
			Act2Plan.meet(run, realm)
			run.rescue_log.place_oath_skill(0)
	var night: NightMapLogic = _night(run)
	if kind == "duel" and realm == "west":  # 그 밤에 구한 그레이는 칸과 상관없이 함께
		run.rescue_log.rescued_tonight.append(String(run.hunter_list[-1].id))
	night.site = String(land.lamp_site if kind == "lamp" else land[kind].site)
	if kind == "lamp":
		night.flags.erase(Flags.ACT2_LAMP + realm)
		night.pins_maker.place_lamp()
	night.arrive_pin()
	return run.dark_battle(run.night_encounter(night.fight.battle), seed)


func _test_gimmicks() -> void:
	print("[냄새]")
	var logic: DarkBattleLogic = _battle("west", "duel")
	logic.start()
	_still(logic)
	var scent: GimmickScent = logic.gimmick
	var boss: DarkUnit = scent.boss
	var foes: Array = logic.stage_units.filter(func(u: DarkUnit) -> bool: return not u.is_ally() and u != boss)
	boss.frozen = 0.0
	scent._wait = 0.0
	foes[0].pos = Vector2(400, 250)
	scent.snatched(foes[0], false)
	logic.run_for(0.2)
	_check(scent._sniff > 0.0, "손을 쓴 자리를 맡음")
	var hp: int = logic.get_lord().hp
	logic.carried_blood = 6
	logic.run_for(2.2)
	_check(logic.carried_blood == 2, "물리면 지닌 피를 빼앗김")
	_check(logic.get_lord().hp < hp and boss.pos.distance_to(Vector2(400, 250)) < 90.0, "2초 뒤 그 자리를 덮침 (영주 −%d)" % (hp - logic.get_lord().hp))
	scent._wait = 0.0
	scent.snatched(foes[0], false)
	boss.frozen = 0.0
	logic.run_for(0.2)
	foes[1].pos = Vector2(700, 400)
	scent.snatched(foes[1], false)
	hp = logic.get_lord().hp
	logic.run_for(2.0)
	_check(logic.get_lord().hp == hp and scent._open > 0.0 and scent.soften(boss, 100, {}) == 180, "냄새를 옮기면 헛치고 등을 보임 (피해 ×1.8)")
	boss.frozen = 0.0
	scent._open = 0.0
	scent._has = false
	scent.snatched(boss, false)
	_check(scent._has and scent.hits_back(boss), "아스트라를 낚아채도 냄새가 남고 되받아침")
	scent._sniff = 1.0
	scent._aim = Vector2(100, 100)
	var left_at: Vector2 = scent.scent()
	boss.pos = Vector2(500, 300)
	scent.snatched(boss, false)
	_check(scent.scent() == left_at, "맡는 동안 제 몸에 닿은 손으로는 못 속임")
	logic.freeze(boss, 1.0)
	logic.run_for(0.1)
	_check(scent._sniff == 0.0 and not scent._has, "맡는 동안 굳히면 냄새를 놓침")
	scent._on = foes[0]
	scent._has = true
	scent.fallen(foes[0])
	_check(not scent._has, "냄새가 묻은 적이 쓰러지면 냄새도 사라짐")
	scent._has = false
	for unit: DarkUnit in foes:
		unit.hp = 0
		logic.knock_out(unit)
	boss.frozen = 0.0
	scent._alone = 5.9
	logic.run_for(0.3)
	_check(scent.foes().size() == 2, "혼자 남으면 무리를 부름")
	print("[종소리]")
	logic = _battle("south", "duel")
	logic.start()
	_still(logic)
	var toll: GimmickToll = logic.gimmick
	toll.dark_left = 0.0
	toll.next_bell = 1.0
	var mob: DarkUnit = logic.stage_units.filter(func(u: DarkUnit) -> bool: return not u.is_ally() and u != toll.boss)[0]
	_check(logic.unit_lit(mob) and logic.snatch_block_reason(toll.boss) == "", "환할 때는 오도가 잡힘")
	logic.run_for(1.2)
	_check(toll.dark_left > 0.0 and not logic.unit_lit(mob) and logic.snatch_block_reason(toll.boss) != "", "종이 울리면 부하가 어둠 속 · 오도는 안 잡힘")
	logic.run_for(4.0)
	_check(toll.dark_left <= 0.0 and logic.unit_lit(mob), "3.5초 뒤 다시 환함")
	toll.boss.frozen = 0.0
	_check(toll._blink > 0.0 and not logic.attackers_for(toll.boss).has(toll.boss), "불이 막 돌아온 동안은 오도가 못 되받아침")
	toll._blink = 0.0
	_check(logic.attackers_for(toll.boss).has(toll.boss), "그 뒤로는 낚아챈 손을 되받아침")
	logic.snatch_cd = 0.0
	_check(not toll.touch(Vector2(700, 300)) and toll.touch(toll.BELL) and toll.dark_left > 0.0 and logic.snatch_cd > 2.0, "종을 누르면 바로 울리고 손이 늦게 돌아옴")
	logic = _battle("south", "lamp")
	logic.start()
	_still(logic)
	var walk: GimmickBellLantern = logic.gimmick
	walk.grip(true)
	logic.run_for(2.2)
	_check(walk.state == GimmickLantern.State.CARRIED, "2초 눌러 뗌")
	walk.grip(false)
	var x: float = walk.pos.x
	logic.run_for(1.0)
	_check(is_equal_approx(walk.pos.x, x), "떼면 멈춤")
	walk.dark_left = 2.0
	walk.grip(true)
	logic.run_for(1.0)
	_check(absf(x - walk.pos.x - 80.0) < 10.0, "꺼진 동안 빨리 걸음 (%d)" % roundi(x - walk.pos.x))


## AI로 재기: 이기는 비율 · 걸린 초 · 영주 HP · 쓰러진 동료
func _fights() -> void:
	var runs: int = _runs()
	for row: Array in [["west", "guard"], ["west", "duel"], ["south", "lamp"], ["south", "guard"], ["south", "duel"]]:
		if OS.get_cmdline_user_args().size() > 1 and not "%s_%s" % row in OS.get_cmdline_user_args():  # -- fights west_duel = 그 전투만
			continue
		var wins: int = 0
		var seconds: float = 0.0
		var hp: float = 0.0
		var fallen: int = 0
		for i in runs:
			var logic: DarkBattleLogic = _battle(row[0], row[1], 100 + i)
			logic.ai_policy = DarkTypes.Policy.CAREFUL
			for n in 9000:
				logic.step()
				if logic.is_over():
					break
			wins += 1 if logic.get_result() == BattleOutcome.Result.VICTORY else 0
			seconds += logic.time / runs
			hp += maxf(logic.get_lord().hp_ratio(), 0.0) / runs
			fallen += logic.get_injured_companions().size()
		print("  -- %s %s: 승 %d/%d · %.0f초 · 영주 HP %d%% · 쓰러진 동료 %d" % [row[0], row[1], wins, runs, seconds, roundi(hp * 100.0), fallen])


## -- fights … runs=6 이면 판 수를 바꿈 (값을 고치는 동안 빨리 볼 때. 적어 두는 값은 12판)
func _runs() -> int:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("runs="):
			return maxi(int(arg.trim_prefix("runs=")), 1)
	return 12
