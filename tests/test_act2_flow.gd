extends SceneTree
## 2막의 흐름과 셈 (docs/changes/act2-start.md): 할 일 줄이 단계마다 맞는지 · 막는 힘을 하루 먼저 · 지킨 북쪽과 빼앗긴 북쪽 · 쉰 밤과 실패한 밤 · 진 밤의 글 · 점령과 동맹의 몫 · 요새 준비 · 옛 저장.
## 실행: Godot 콘솔 exe --headless --path . --script res://tests/test_act2_flow.gd   (-- all = 밤을 여러 번 만드는 느린 것까지)

var _failures: int = 0
var gs: GameStore
var _first: Dictionary = {}


func _initialize() -> void:
	create_timer(600.0).timeout.connect(func() -> void:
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
	_test_lines()
	_test_share()
	_test_light()
	_test_mornings()
	_test_toll()
	_test_front()
	_test_gone()
	_test_chiefs()
	if"all" in OS.get_cmdline_user_args():  # 밤을 여러 번 만드는 느린 것 (-- all)
		_test_muster()
		_test_rested()
		_test_north()
		_test_lost()
		_test_prep()
		_test_old()
	print("실패 %d개" % _failures if _failures > 0 else "모두 통과")
	quit(1 if _failures > 0 else 0)


## 땅마다 상태를 두고 기획의 그날 낮으로. on = 0이면 공개 전 (편지는 아직)
func _day(on: int, lands: Dictionary, left: int = 4, again: bool = false) -> RunState:
	if not again or _first.is_empty():  # again = 새 판을 안 만들고 깃발만 처음으로 (줄만 볼 때)
		gs.start_act2_trial(false)
		_first = gs.run.field_flags.duplicate()
	var run: RunState = gs.run
	run.field_flags.clear()
	run.field_flags.merge(_first)
	var f: Dictionary = run.field_flags
	for realm: String in lands:
		f[Flags.ACT2_ROAD + realm] = Act2Plan.DARK
		f[Flags.ACT2_LAMP + realm] = Act2Plan.STOLEN
		f[Flags.BASE_OPEN + String(Act2Plan.land(realm).lamp_site)] = true
		f[Flags.ACT2_DUEL + realm] = Act2Plan.FOLDED if lands[realm] == "folded" else Act2Plan.WON
		if lands[realm] != "folded":
			f[Flags.ACT2_OUT + realm] = Act2Plan.OCCUPY if lands[realm] == "taken" else lands[realm]
		if lands[realm] == "taken":
			f[Flags.ACT2_TAKEN + realm] = true
	if on >= 19:
		f[Flags.ACT2_TALE] = run.territory.day - 2
		f[Flags.ACT2_REVEAL] = "told"
		f[Flags.ACT2_HELD] = 3
		f[Flags.ACT2_LEFT] = left
		f[Flags.ACT2_DAY19] = run.territory.day - (on - 19)
		if on >= 20:
			f[Flags.ACT2_NORTH] = true
	return run


func _todo(run: RunState) -> String:
	return " / ".join(PackedStringArray(Act2Plan.todos(run).filter(func(t: Dictionary) -> bool: return not t.has("open")).map(func(t: Dictionary) -> String: return "%s: %s" % [t.text, t.right])))


func _has(run: RunState, realm: String, id: String) -> bool:
	return Act2Plan.card_actions(run, realm).any(func(a: Dictionary) -> bool: return String(a.id).begins_with(id))


func _night(run: RunState) -> NightMapLogic:
	run.run_day()
	run.leave_territory()
	var night: NightMapLogic = run.make_night_map()
	night.recruited.connect(run.rescue_log.on_rescued)
	return night


func _rest(run: RunState) -> String:
	run.run_day()
	run.leave_territory()
	run.rest_night()
	run.spoils.picks_left = 0
	run.territory.day = run.territory_day()
	return "\n".join(PackedStringArray(run.last_night.get("notes", [])))


func _sunrise(run: RunState, night: NightMapLogic) -> String:
	if not night.returned:
		night.go_home()
	run.end_night_map(night)
	run.night_done = true
	run.spoils.picks_left = 0
	run.territory.day = run.territory_day()
	return "\n".join(PackedStringArray(run.last_night.get("notes", [])))


func _said(night: NightMapLogic) -> Array[String]:
	var out: Array[String] = []
	night.message.connect(func(text: String) -> void: out.append(text))
	return out


func _test_lines() -> void:
	print("[할 일 줄: 단계마다]")
	# [날짜, 땅들, 떠난 사람, 줄에 있을 글, 할 일에 있을 글 ("" = 할 일이 없음, "*" = 안 봄)]
	for row: Array in [
		[0, {"west": "occupy", "south": "folded"}, 0, "조용한 밤", "*"],
		[0, {"west": "folded", "south": "folded"}, 0, "조용한 밤", ""],
		[19, {"west": "occupy", "south": "ally"}, 4, "빈자리의 날", "내일 서쪽 행렬: 막는 힘 0/6"],
		[19, {"west": "occupy", "south": "ally"}, 0, "이름을 부르는 날", "*"],
		[19, {"west": "ally", "south": "ally"}, 0, "이름을 부르는 날", "내일 서쪽 행렬: 막는 힘 3/6"],
		[20, {"west": "occupy", "south": "ally", "north": "folded"}, 4, "은빛 행렬", "오늘 밤 서쪽 행렬: 막는 힘 0/6"],
		[20, {"west": "folded", "south": "ally", "north": "folded"}, 4, "조용한 밤", ""],
		[21, {"west": "occupy", "south": "ally", "north": "folded"}, 4, "조용한 밤", "내일 서쪽 행렬: 막는 힘 0/7"],
		[22, {"west": "folded", "south": "folded", "north": "ally"}, 4, "조용한 밤", ""],
		[22, {"west": "taken", "south": "folded", "north": "ally"}, 4, "조용한 밤", "서쪽 되찾기: 은빛 구름"],
		[22, {"west": "taken", "south": "ally", "north": "ally"}, 4, "은빛 행렬", "오늘 밤 남쪽 행렬: 막는 힘 3/8"],
		[23, {"west": "taken", "south": "ally", "north": "ally"}, 4, "이웃들과", "요새 준비: 0/2"],
		[23, {"west": "folded", "south": "folded", "north": "folded"}, 4, "요새 앞의 밤", ""],
		[24, {"west": "ally", "south": "folded", "north": "folded"}, 4, "백야 요새", "요새 준비: 0/1"],
		[24, {"west": "folded", "south": "folded", "north": "folded"}, 4, "백야 요새", ""]]:
		var run: RunState = _day(row[0], row[1], row[2], true)
		var todo: String = _todo(run)
		_check(run.quests.main_line().contains(row[3]) and not run.quests.main_line().contains("{") and (row[4] == "*" or (todo == "" if row[4] == "" else todo.contains(row[4]))),
			"%s일 %s → %s | %s" % [row[0], (row[1] as Dictionary).values(), run.quests.main_line(), todo])
		_check(Act2Plan.on_map(run) == (todo != ""), "할 일이 있으면 눌러서 지도")
	var run: RunState = _day(0, {"west": "occupy"})
	_check(run.quests.main_line().contains("둘째 이웃") and _todo(run).contains("정문으로도") and Act2Plan.on_map(run), "다음 땅을 고를 차례도 지도")
	_check(run.quests.main_goal().contains("거울이 먼저") and run.quests.main_goal().contains("의심 %d" % run.territory.suspicion), "공개 전부터 거울을 알림")
	Act2Plan.pick(run, "south")
	run.field_flags[Flags.ACT2_LAMP + "south"] = Act2Plan.STOLEN
	run.field_flags[Flags.ACT2_DUEL + "south"] = Act2Plan.OPEN
	_check(_todo(run).contains("남쪽 요구 들어주기: 동맹하려면") and run.quests.main_goal().contains("재료도 안 와요"), "결판의 날: 요구와 진 밤의 값 (%s)" % _todo(run))
	run = _day(19, {"west": "occupy", "south": "ally"})
	_check(not run.quests.main_goal().contains("거울이 먼저") and run.quests.main_goal().contains("내일 밤 행렬"), "공개 뒤에는 거울 대신 행렬을 가르침")
	run = _day(20, {"west": "ally", "south": "ally"})
	Act2Plan.pick(run, "north")
	_check(run.quests.main_line().contains("첫 화로 지키기"), "북쪽은 지키기: %s" % run.quests.main_line())
	var kept: Dictionary = run.field_flags.duplicate()
	Act2Plan.stole(kept, "north")
	_check(Act2Plan.step(run, kept) == "carried" and not run.quests.main_line(kept, true).contains("훔치기") and not run.quests.main_line(kept, true).contains("챙겼다"), "지킨 밤의 줄: %s" % run.quests.main_line(kept, true))


func _test_muster() -> void:
	print("[막는 힘은 하루 먼저 · 연회는 22일부터]")
	var run: RunState = _day(19, {"west": "occupy", "south": "ally"})
	_check(_has(run, "west", "keep:") and _has(run, "west", "soldiers") and not _has(run, "west", "go:") and not _has(run, "west", "feast"), "19일: 지킴이와 병사만")
	_check(not _has(run, "south", "soldiers") and not _has(run, "south", "keep:"), "안 닿는 땅에는 없음")
	run.territory.gain("steel", 20)
	run.territory.gain("gold", 200)
	run.hunter_list[0]["star"] = 4
	_check(Act2Plan.card_act(run, "west", "soldiers") != "" and Act2Plan.card_act(run, "west", "keep:" + String(run.hunter_list[0].id)) != "", "병사와 지킴이를 세움")
	_check(Act2Plan.march_line(run, "west").contains("내일 밤") and Act2Plan.march_line(run, "west").contains("7 / 6") and not run.quests.main_goal().contains("내일 밤 행렬"),"카드: %s" % Act2Plan.march_line(run, "west"))
	_rest(run)
	_check(Act2Plan.date(run) == 20 and Act2Plan.guard_state(run, "west", 20) == "held" and not _has(run, "west", "feast") and _has(run, "west", "go:west"), "20일에 그대로 서 있고 연회는 아직 없음")
	_rest(run)
	_check(Act2Plan.card_state(run, "west") == "occupy", "쉬었어도 막음")
	run = _day(22, {"west": "occupy", "south": "ally", "north": "folded"})
	_check(_has(run, "west", "feast") and _has(run, "south", "feast"), "22일부터 연회")
	run = _day(23, {"west": "ally", "south": "ally", "north": "ally"})
	run.field_flags[Flags.ACT2_KEEP + "west"] = String(run.hunter_list[0].id)
	_check(_has(run, "west", "call:") and not _has(run, "west", "keep:"), "행렬이 지나간 동맹의 지킴이는 불러들일 수 있음")


func _test_rested() -> void:
	print("[쉰 밤과 실패한 밤]")
	gs.start_act2_trial(false)
	var run: RunState = gs.run
	var notes: String = _rest(run)
	_check(run.field_flags.has(Flags.ACT2_RESTED + "west") and notes.contains("밤새 도둑을 기다렸다"), "쉬면 깃발과 새벽 소식")
	var said: String = JSON.stringify(Act2Plan.take_scene(run, "west_missed").pages)
	_check(said.contains("닦아 두었다") and said.contains("밤새 잔 사람") and not said.contains("훔치지도 못하는") and not said.contains("등도 못 훔친"), "쉰 판의 대사")
	_check(Act2Plan.choose(run.field_flags.duplicate(), "west", "ally").contains("오지도 않은"), "쉰 판의 동맹")
	gs.start_act2_trial(false)
	run = gs.run
	var night: NightMapLogic = _night(run)
	night.site = "w_t14"
	night.arrive_pin()
	night.fight.resolve_battle(BattleOutcome.Result.DEFEAT)
	_sunrise(run, night)
	said = JSON.stringify(Act2Plan.take_scene(run, "west_missed").pages)
	_check(Act2Plan.lamp_of(run.field_flags, "west") == "missed" and not run.field_flags.has(Flags.ACT2_RESTED + "west") and not run.field_flags.has(Flags.ACT2_TRIED), "가서 지면 쉰 깃발이 없음")
	_check(said.contains("훔치지도 못하는") and not said.contains("닦아 두었다"), "실패한 판의 대사는 그대로")


func _to_21(kept: bool) -> RunState:
	var run: RunState = _day(20, {"west": "ally", "south": "ally"})
	Act2Plan.pick(run, "north")
	run.field_flags[Flags.BASE_OPEN + "n_t14"] = true
	if kept:
		Act2Plan.stole(run.field_flags, "north")
	var notes: String = _rest(run)
	_check(notes.contains("경비는 물렸으니") == kept, "새벽 소식에 경비 이야기 (%s)" % ("지킴" if kept else "빼앗김"))
	return run


func _test_north() -> void:
	print("[북쪽: 지킨 길 · 빼앗긴 길]")
	var run: RunState = _to_21(true)
	_check(Act2Plan.step(run) == "lord" and run.deploy_site == "n_t14", "지킴: 바로 브론")
	var night: NightMapLogic = _night(run)
	_check(night.home_site == "n_t14" and night.site == "n_t20" and night.pin_at("n_t17").is_empty() and String(night.pin_at("n_t23").kind) == "land_lord", "진지 앞에서 시작, 경비가 없음")
	for to: String in ["n_t21", "n_t22", "n_t23"]:
		_check(night.can_move(to), "%s로 걸을 수 있음" % to)
		night.move_to(to)
	_check(night.is_waiting_battle(), "브론과 싸움")
	run = _to_21(false)
	_check(Act2Plan.step(run) == "guard", "빼앗김: 경비부터")
	night = _night(run)
	_check(night.site == "n_t14" and String(night.pin_at("n_t17").battles[0]).ends_with("hunter_knight|hunter_knight"), "기사 둘이 더 붙은 경비전")
	print("[남쪽 등의 밤 · 요새 길]")
	run = _day(0, {"west": "ally"})
	Act2Plan.pick(run, "south")
	night = _night(run)
	_check(night.home_site == "s_t7" and night.site == "s_t11" and night.home_from(night.site) > 0, "길목에서 시작 (돌아갈 포탈은 7칸)")
	for to: String in ["s_t12", "s_t13", "s_t14"]:
		night.move_to(to)
	_check(night.is_waiting_battle(), "종소리 등 훔치기 (%s)" % night.clock_text())
	run = _day(0, {"west": "ally"})
	Act2Plan.pick(run, "south")
	run.deploy_site = "castle"
	_check(_night(run).site == "castle", "포탈 지도에서 성을 고르면 성에서 걸음")
	var fights: int = 0
	for seed in 6:
		run = _day(24, {"west": "ally", "south": "ally", "north": "ally"})
		run.field_flags[Flags.BASE_OPEN + "e_t20"] = true
		run.deploy_site = "e_t20"
		run.rng.seed = seed
		night = _night(run)
		for to: String in ["e_t21", "e_t22"]:
			night.move_to(to)
			fights += 1 if night.is_waiting_battle() else 0
	_check(night.site == "e_t22" and fights == 0, "요새 가는 길에 기습이 없음 (6판)")


func _test_lost() -> void:
	print("[진 밤의 글]")
	# [땅 상태, 날짜, 깃발, 자리, 있을 글]
	for row: Array in [["guard", Act2Plan.OPEN, 0, "n_t17", "아직 닫혀"], ["lord", Act2Plan.GUARD, 0, "n_t23", "열린 그대로"], ["last", Act2Plan.GUARD, 2, "n_t23", "세 번이면"]]:
		var run: RunState = _day(21, {"west": "ally", "south": "ally"})
		Act2Plan.pick(run, "north")
		run.field_flags[Flags.ACT2_LAMP + "north"] = Act2Plan.MISSED
		run.field_flags[Flags.ACT2_DUEL + "north"] = row[1]
		run.field_flags[Flags.ACT2_LOST + "north"] = row[2]
		var night: NightMapLogic = _night(run)
		var said: Array[String] = _said(night)
		night.site = row[3]
		night.arrive_pin()
		night.fight.resolve_battle(BattleOutcome.Result.DEFEAT)
		_check("\n".join(said).contains(row[4]), "%s: %s" % [row[0], said[-1]])
		if row[0] == "lord":
			var wood: int = run.territory.amount_of("wood")
			var notes: String = _sunrise(run, night)
			_check(notes.contains("얻은 땅의 재료도 쉼") and run.territory.amount_of("wood") == wood, "새벽 결산에 재료가 쉰 것을 적음")
	for row: Array in [["raid", {"west": "occupy", "south": "ally"}, 20, "지킴이들 몫"], ["retake", {"west": "taken", "south": "ally"}, 21, "아직 그 아래"], ["fort", {"west": "ally", "south": "ally", "north": "ally"}, 24, "요새에서 밀려"]]:
		var run: RunState = _day(row[2], row[1])
		if row[0] != "fort":
			Act2Plan.card_act(run, "west", "go:west")
		var night: NightMapLogic = _night(run)
		var said: Array[String] = _said(night)
		night.site = "e_t23" if row[0] == "fort" else "w_t14"
		night.site_work.act("fight")
		if not night.is_waiting_battle():
			night.arrive_pin()
		night.fight.resolve_battle(BattleOutcome.Result.DEFEAT)
		_check("\n".join(said).contains(row[3]) and not "\n".join(said).contains("경비") and night.returned, "%s: %s" % [row[0], said[-1]])


func _test_share() -> void:
	print("[점령과 동맹의 몫]")
	var price: Dictionary = (load("res://scripts/territory/territory_rules.gd").new() as TerritoryRules).shop_sell_prices
	var worth: Callable = func(goods: Dictionary) -> float:
		var out: float = 0.0
		for key: String in goods:
			out += int(goods[key]) * (1.0 if key == "gold" else 1.2 if key == "meat" else float(price.get(key, 0)) / 10.0)
		return out
	for realm: String in Act2Plan.ORDER:
		var goods: Dictionary = Act2Plan.land(realm).goods
		var same: bool = true
		for key: String in goods.occupy:
			same = same and int(goods.occupy[key]) == int(goods.ally.get(key, 0)) * 3
		_check(same, "%s: 점령은 지킴이가 있으면 동맹의 세 배 (하루 금화 %.1f / 지킴이가 있으면 %.1f)" % [realm, worth.call(goods.ally), worth.call(goods.occupy)])
	var run: RunState = _day(0, {"west": "occupy", "south": "ally"})
	_check(Act2Plan.goods_line(run, "west").contains("나무 6") and Act2Plan.goods_line(run, "west").contains("세우면 나무 18"), "카드: %s" % Act2Plan.goods_line(run, "west").replace("\n", " / "))
	Act2Plan.card_act(run, "west", "keep:" + String(run.hunter_list[0].id))
	_check(Act2Plan.goods_line(run, "west").contains("나무 18") and not Act2Plan.goods_line(run, "west").contains("세우면"), "지킴이가 서면 다 들어오는 양만")
	run.territory.gain("grain", 20)
	_check(Act2Plan.card_act(run, "west", "polish") != "" and not _has(run, "west", "polish"), "점령한 땅의 등을 하루 한 번 닦음")
	run.run_day()
	run.leave_territory()
	_check(Act2Plan.stills(run) == (["west", "west"] as Array[String]), "그 밤은 붉은 갓 두 번 %s" % [Act2Plan.stills(run)])
	Act2Plan.use_still(run)
	_check(Act2Plan.stills(run).size() == 1, "하나 쓰면 하나 남음")
	Act2Plan.use_still(run)
	_check(Act2Plan.stills(run).is_empty(), "둘 다 씀")
	_check(not _has(_day(20, {"west": "occupy"}, 0, true), "west", "polish"), "행렬이 오는 날에는 못 닦음")
	run = _day(21, {"west": "ally", "south": "ally", "north": "ally"}, 0, true)
	for realm: String in Act2Plan.ORDER:
		run.field_flags[Flags.ACT2_ASK + realm] = (Act2Plan.land(realm).asks as Array).size()
	var came: Array[String] = []
	for i in 4:
		came.append(Act2Plan.helper(run.field_flags, 21))
		run.field_flags[Flags.ACT2_HELPED + ":" + came[-1]] = 21
	_check(came == (["west", "south", "north", ""] as Array[String]) and Act2Plan.helper(run.field_flags, 22) == "west", "이웃마다 밤에 한 번씩 도우러 옴 %s" % [came])
	_check(not String(Act2Plan.after_options(run.field_flags, "north")[1].label).contains("행렬"), "행렬이 안 오는 북쪽의 동맹 글에는 행렬이 없음")
	run = _day(0, {"west": "occupy", "south": "ally"}, 0, true)
	var gold: int = run.territory.gold
	_check(Act2Plan.card_act(run, "south", "ask") != "" and run.territory.gold == gold - 22, "부탁에는 작은 값")
	run.territory.stone = 0
	run.field_flags.erase(Flags.ACT2_ASK_DAY + "south")
	_check(Act2Plan.card_act(run, "south", "ask") == "", "모자라면 못 들어줌")


## 요새의 판 i를 여는 전투
func _fort(run: RunState, index: int) -> Dictionary:
	var night: NightMapLogic = _night(run)
	night.site = "e_t23"
	night.pins["e_t23"].index = index
	night.site_work.act("fight")
	return {"night": night, "logic": run.dark_battle(run.night_encounter(night.fight.battle), 5)}


func _test_prep() -> void:
	print("[요새 준비]")
	var run: RunState = _day(22, {"west": "ally", "south": "occupy", "north": "ally"})
	_check(not _has(run, "west", "prep"), "22일에는 아직 없음")
	run = _day(23, {"west": "ally", "south": "occupy", "north": "taken"})
	_check(_has(run, "west", "prep") and _has(run, "south", "prep") and not _has(run, "north", "prep"), "23일부터 얻은 땅마다 하나 (빼앗긴 땅은 없음)")
	run.field_flags[Flags.ACT2_DAY19] = run.territory.day - 5
	run.field_flags.erase(Flags.ACT2_TAKEN + "north")
	var plain: int = String(_fort(run, 0).night.pins["e_t23"].battles[0]).split("|").size()
	run = _day(24, {"west": "ally", "south": "occupy", "north": "ally"})
	var steps: int = (_fort(run, 2).logic.gimmick as GimmickWhiteLamp).steps
	run = _day(24, {"west": "ally", "south": "occupy", "north": "ally"})
	for key: String in ["wood", "stone", "steel", "brick"]:
		run.territory.set(key, 60)
	for key: String in ["beast_sinew", "faded_scripture", "soul_ash", "ore_husk"]:
		run.territory.gain(key, 10)
	var wood: int = run.territory.wood
	for realm: String in Act2Plan.ORDER:
		_check(Act2Plan.card_act(run, realm, "prep") != "" and not _has(run, realm, "prep"), "%s 준비를 한 번 삼 (%s)" % [realm, Act2Plan.goods_line(run, realm).get_slice("\n", Act2Plan.goods_line(run, realm).count("\n"))])
	_check(run.territory.wood == wood - 40 and _todo(run) == "" or not _todo(run).contains("요새 준비"), "그 땅의 재료를 냄 · 할 일에서 사라짐")
	var made: Dictionary = _fort(run, 0)
	_check(String(made.night.pins["e_t23"].battles[0]).split("|").size() == plain - 1 and not String(made.night.pins["e_t23"].battles[0]).is_empty(), "성문의 적 %d → %d" % [plain, plain - 1])
	made.night.fight.resolve_battle(BattleOutcome.Result.VICTORY)
	_check(made.night.party_heal_pct == 35, "사이 회복 35%%")
	made.night.site_work.act("fight")
	made.night.fight.resolve_battle(BattleOutcome.Result.DEFEAT)
	_sunrise(run, made.night)
	_check(Act2Plan.step(run) == "fort" and Act2Plan.ORDER.filter(func(realm: String) -> bool: return Act2Plan.prepped(run.field_flags, realm)).size() == 2, "지면 준비 하나만 부서짐")
	var copy: RunState = RunState.from_dict(run.plan, JSON.parse_string(JSON.stringify(run.to_dict())))
	_check(Act2Plan.prepped(copy.field_flags, "south"), "저장해도 그대로")
	made = _fort(run, 2)
	_check((made.logic.gimmick as GimmickWhiteLamp).steps == steps - 1, "백야등 %d → %d칸" % [steps, steps - 1])


## 새 깃발이 하나도 없는 옛 시험판 저장: 등을 지킨 채 경비를 아직 안 넘은 21일
func _test_old() -> void:
	print("[옛 저장]")
	var run: RunState = _day(21, {"west": "ally", "south": "occupy"})
	Act2Plan.pick(run, "north")
	Act2Plan.stole(run.field_flags, "north")
	run.field_flags[Flags.ACT2_DUEL + "north"] = Act2Plan.OPEN
	run.field_flags[Flags.BASE_OPEN + "n_t14"] = true
	run.deploy_site = "n_t14"
	var old: RunState = RunState.from_dict(run.plan, JSON.parse_string(JSON.stringify(run.to_dict())))
	_check(Act2Plan.step(old) == "guard" and not old.quests.main_line().contains("{") and not Act2Plan.todos(old).is_empty(), "줄과 할 일이 나옴: %s" % old.quests.main_line())
	run = old
	var night: NightMapLogic = _night(run)
	_check(night.site == "n_t14" and String(night.pin_at("n_t17").kind) == "land_guard", "하던 대로 경비부터")
	night.returned = true
	_sunrise(run, night)
	_check(Act2Plan.date(run) == 21 and run.act_over == "", "그대로 이어짐")


func _test_light() -> void:
	print("[요새의 빛 · 붉은 갓 · 되찾으러 간 밤]")
	var run: RunState = _day(21, {"west": "taken", "south": "occupy"})
	Act2Plan.pick(run, "north")
	var f: Dictionary = run.field_flags
	f[Flags.ACT2_LAMP + "north"] = Act2Plan.MISSED
	f[Flags.ACT2_DUEL + "north"] = Act2Plan.OPEN
	_check(Act2Plan.fort_light(f) == 3 and run.quests.main_goal().contains("요새의 빛 3/3"), "빼앗긴 땅과 못 지킨 등: 1 → 3")
	_check(Act2Plan.stills(run) == (["south"] as Array[String]), "빼앗긴 땅의 등은 못 씀")
	Act2Plan.card_act(run, "west", "go:west")
	_check(Act2Plan.state_text(run, "north") == "오늘 밤은 못 감", "북쪽 카드")
	f[Flags.ACT2_RAID + "west"] = true
	var notes: String = _rest(run)
	_check(Act2Plan.card_state(run, "west") == "occupy" and Act2Plan.fort_light(f) == 2 and notes.contains("3 → 2"), "되찾으면 −1")
	_check(int(f.get(Flags.ACT2_LOST + "north", 0)) == 0 and Act2Plan.date(run) == 21, "결판은 하루 밀리고 횟수는 그대로")
	run = _day(24, {"west": "taken", "south": "occupy", "north": "occupy"})
	run.field_flags[Flags.ACT2_BEATEN] = 1
	_check(Act2Plan.fort_light(run.field_flags) == 1 and Act2Plan.stills(run).size() == 2, "빼앗긴 땅 +1 · 직접 막음 −1 · 등 둘")
	Act2Plan.use_still(run)
	_check(Act2Plan.stills(run) == (["north"] as Array[String]), "땅 하나의 등을 씀")
	run.field_flags[Flags.ACT2_DONE] = true
	_rest(run)
	_check(not run.field_flags.has(Flags.ACT2_TAKEN + "west") and int(run.field_flags[Flags.ACT2_LIGHT]) == 1, "요새를 이기면 빼앗긴 땅이 돌아옴")
	run.field_flags[Flags.ACT2_SCENE + "after_fort"] = true
	var recap: Array[String] = Act2Plan.recap(run)
	_check(recap.size() >= 6 and recap[0].contains("서쪽 점령") and recap[1].contains("요새의 빛 1"), "이번 밤들: %s" % " / ".join(recap))


## 결판에서 진 밤과 쉰 밤 · 막는 힘의 셈
func _test_toll() -> void:
	print("[진 값 · 막는 힘]")
	var notes: Array[String] = []
	var run: RunState = _day(0, {"west": "ally"}, 0, true)
	var before: int = run.territory.suspicion
	Act2Plan._late(run, "south", notes, false)
	_check(run.territory.suspicion == before and Act2Plan.chances(run.field_flags, "south") == 2, "쉬면 기회만 하나 줆")
	run.field_flags[Flags.ACT2_FOUGHT] = true
	Act2Plan._late(run, "south", notes, false)
	_check(run.territory.suspicion > before and notes[-1].contains("의심 +") and not notes[-1].contains("눈이"), "공개 전에 지면 의심: %s" % notes[-1])
	run = _day(21, {"west": "occupy", "south": "ally"}, 0, true)
	run.field_flags[Flags.ACT2_FOUGHT] = true
	Act2Plan._late(run, "north", notes, true)
	_check(Act2Plan.fort_light(run.field_flags) == 2 and Act2Plan.need(run, "west", 22) == 8, "공개 뒤에 지면 요새의 빛 +1, 필요한 힘도 +1")
	_check(Act2Plan.power(run, "south") == 3 and Act2Plan.power(run, "west") == 0, "동맹은 셋을 보탬")
	run.field_flags[Flags.ACT2_KEEP + "west"] = String(run.hunter_list[0].id)
	_check(Act2Plan.power(run, "west") == int(run.hunter_list[0].star) + 1, "점령지는 지킴이가 서면 하나 더")
	run = _day(22, {"west": "occupy", "south": "ally"}, 0, true)
	var usual: int = Act2Plan.need(run, "south", 22)
	_check(String(Act2Plan.card_actions(run, "west").filter(func(a: Dictionary) -> bool: return String(a.id) == "go:west")[0].tip).contains("필요한 힘 +1"), "두 땅에 오는 밤: 단추가 미리 알림")
	Act2Plan.card_act(run, "west", "go:west")
	_check(Act2Plan.need(run, "south", 22) == usual + 1 and Act2Plan.need(run, "west", 22) == usual, "내가 간 사이 다른 땅은 하나 더 필요")
	run.field_flags[Flags.ACT2_RAID + "west"] = true
	run.field_flags[Flags.ACT2_KEEP + "south"] = String(run.hunter_list[0].id)
	run.hunter_list[0]["star"] = usual - 3  # 동맹 3을 보태면 꼭 그날의 값: 내가 안 갔으면 막았을 힘
	_rest(run)
	_check(Act2Plan.card_state(run, "south") == "taken" and Act2Plan.card_state(run, "west") == "occupy", "새벽의 셈도 같음: 서쪽은 지키고 남쪽은 빼앗김")
	run = _day(20, {"west": "occupy"}, 0, true)
	var first: int = Act2Plan.need(run, "west", 20)
	var later: int = Act2Plan.need(run, "west", 22)
	run.field_flags[Flags.ACT2_REVEAL] = "denied"
	_check(Act2Plan.need(run, "west", 20) == first - 2 and Act2Plan.need(run, "west", 22) == later, "부인한 판은 첫 행렬만 약함")
	run = _day(21, {"west": "occupy", "south": "ally"}, 0, true)
	run.field_flags[Flags.ACT2_EASED] = 1
	run.field_flags[Flags.ACT2_PREP + "west"] = true
	_check(Act2Plan.fort_light(run.field_flags) == 0, "요새에서 진 밤과 첫 준비는 빛을 하나씩 줄임")
	run = _day(23, {"west": "taken", "south": "taken"}, 0, true)
	run.field_flags[Flags.ACT2_SCARS] = 2
	Act2Plan.dawn(run, notes)
	run.field_flags[Flags.ACT2_EASED] = 1
	_check(Act2Plan.fort_light(run.field_flags) == 2, "많이 진 판도 3에서 하나 줄면 2")
	_check(Act2Plan._fits(run, "asker:some") and Act2Plan._fits(run, "home:요나스"), "시험판의 마을에 요나스가 삶")


## 남쪽부터 고르기 · 둘째 땅은 정문으로 · 요새에서 진 값 · ★3도 약속
func _test_front() -> void:
	print("[남쪽부터 · 정문으로 · 요새에서 진 값]")
	var run: RunState = _day(0, {}, 0, true)
	_check(Act2Plan.pick(run, "south") != "" and Act2Plan.target(run.field_flags) == "south" and not Act2Plan.can_pick(run, "west"), "남쪽부터 고를 수 있음")
	Act2Plan.depart(run)
	_check(Act2Plan.road_of(run.field_flags, "west") == "", "나가도 서쪽이 저절로 안 골라짐")
	run = _day(0, {"south": "ally"}, 0, true)
	_check(Act2Plan.next_land(run.field_flags) == "west" and Act2Plan.can_front(run, "west"), "남은 서쪽은 정문으로도 갈 수 있음")
	run = _day(0, {"west": "occupy"}, 0, true)
	for key: String in Act2Plan.demand_cost(run, "south"):
		run.territory.gain(key, 300)
	var gold: int = run.territory.gold
	_check(Act2Plan.card_act(run, "south", "front") != "" and run.territory.gold < gold, "정문: 요구를 낮에 들어줌")
	_check(Act2Plan.step(run) == "guard" and Act2Plan.line(run).contains("비켜") and run.deploy_site == "s_t14", "그 밤 바로 결판: %s" % Act2Plan.line(run))
	_check(Act2Plan.SCENES.has("south_asked") and Act2Plan.SCENES.has("west_asked"), "정문으로 간 낮의 장면")
	_check(JSON.stringify(Act2Plan.take_scene(run, "south_asked").pages).contains("배에서부터"), "진짜 미라벨은 이 길에서도 만남")
	var map: NightMapLogic = run.day_map()
	_check(String(map.pin_at("s_t17").get("kind", "")) == "land_open" and String(map.pin_at("s_t23").get("kind", "")) == "land_lord" and map.pin_at("s_t14").get("lamp", "") == "", "경비 없이 로완만, 등 훔치기도 없음")
	_check(Act2Plan.after_options(run.field_flags, "south").all(func(o: Dictionary) -> bool: return bool(o.enabled)) and Act2Plan.choose(run.field_flags, "south", "ally").contains("두드리고"), "이기면 동맹도 고름")
	run = _day(24, {"west": "ally", "south": "ally"}, 0, true)
	run.field_flags[Flags.ACT2_PREPPED] = true
	for realm: String in ["west", "south"]:
		run.field_flags[Flags.ACT2_PREP + realm] = true
	var light: int = Act2Plan.fort_light(run.field_flags)
	run.field_flags[Flags.ACT2_FELL] = true
	var notes: Array[String] = []
	var wood: int = run.territory.amount_of("wood")
	Act2Plan.dawn(run, notes)
	_check(not Act2Plan.prepped(run.field_flags, "south") and Act2Plan.prepped(run.field_flags, "west") and run.territory.amount_of("wood") == wood and not run.field_flags.has(Flags.ACT2_FELL), "요새에서 지면 준비 하나와 하루치 재료를 잃음")
	_check(Act2Plan.fort_light(run.field_flags) == light, "부서져도 첫 준비의 빛 −1은 남음")
	run = _day(23, {"west": "ally"}, 0, true)
	for h: Dictionary in run.hunter_list:
		h["star"] = 3
	_check(not Act2Plan.five_due(run).is_empty(), "사연을 마친 ★3도 약속을 돌려줌")
	for id: String in ["told", "denied", "mirror"]:
		_check(JSON.stringify(Act2Plan.take_scene(run, id).pages).contains("제 책상이라서요"), "%s: 해 지기를 기다리는 까닭" % id)


## 2막의 모든 강적 전투: 강적만 대장이고 대장 자리에 섬 (목록에서 몇째든) · 장치가 끈 불은 안 켜짐
func _test_chiefs() -> void:
	print("[강적은 대장]")
	var run: RunState = _day(0, {}, 0, true)
	var rows: Array = [[Act2Plan.FORT.battles[2], Act2Plan.FORT.stages[2]]]
	for realm: String in Act2Plan.ORDER:
		rows.append([Act2Plan.land(realm).duel.battles[0], Act2Plan.land(realm).duel.stage])
	for row: Array in rows:
		var logic: DarkBattleLogic = run.dark_battle(run.night_encounter({"enemies": Array(String(row[0]).split("|")), "enemy_level": 9,
				"initiative": EncounterData.Initiative.PLAYER_FIRST, "dark_kind": "strong", "hands": ["throw"], "hands_stage": String(row[1])}), 5)
		logic.start()
		var good: bool = true
		for unit: DarkUnit in logic.stage_units:
			if not unit.is_ally():
				good = good and (unit.role == DarkTypes.Role.BOSS) == unit.data.is_boss
				if unit.data.is_boss:
					good = good and unit.pos.distance_to(logic.stage.enemy_spots[0]) <= logic.dark.spawn_jitter * 1.5
		_check(good, "%s: 강적만 대장, 대장 자리" % row[0])
		if logic.gimmick is GimmickFurnace or logic.gimmick is GimmickWhiteLamp:
			for fire: Dictionary in logic.fires:
				fire.off_for = 99.0
			logic.run_for(0.2)
			_check(logic.fires.all(func(f: Dictionary) -> bool: return bool(f.off)), "장치가 끈 불은 아무도 못 켬")


func _test_mornings() -> void:
	print("[아침의 물음]")
	var run: RunState = _day(21, {"west": "ally", "south": "ally", "north": "folded"})
	Act2Plan.meet(run, "south")
	var opens: Array = Act2Plan.todos(run).map(func(t: Dictionary) -> String: return String(t.get("open", "")))
	_check(opens.has("branch") and opens.has("sorry") and Act2Plan.question_due(run) == "four", "갈래와 사과는 할 일 줄에서. 한 사람만 남아도 이름을 부름")
	run = _day(23, {"west": "ally", "south": "ally", "north": "ally"})
	run.hunter_list[0]["star"] = 4
	_check(Act2Plan.question_due(run) == "five", "★5는 23일")
	run = _day(19, {"west": "ally", "south": "ally"})
	run.stories.check_open()
	_check(Act2Plan.todos(run).any(func(t: Dictionary) -> bool: return String(t.get("open", "")) == "journal" and String(t.right) == String(Act2Plan.TODO.story_for)), "사연이 할 일에")


## 떠난 사람이 그 사람으로 돌아옴 · 안 고르고 쉰 이틀
func _test_gone() -> void:
	print("[떠난 사람 · 쉰 이틀]")
	gs.start_act2_trial(false, true)
	var run: RunState = gs.run
	var flags: Dictionary = run.field_flags
	flags[Flags.ACT2_REVEAL] = "denied"
	Act2Plan.finish_reveal(run, 3, {})
	var names: Callable = func() -> Array: return run.territory.book.people.map(func(p: Dictionary) -> String: return String(p.name))
	_check(not names.call().has("한나") and names.call().has("토빈") and int(flags[Flags.ACT2_LEFT]) >= 3, "거짓말하고 부인하면 한나가 먼저, 토빈은 남음 (%d명)" % int(flags[Flags.ACT2_LEFT]))
	var said: String = Act2Plan.say_sorry(run, "say")
	_check(names.call().has("한나") and said.contains("한나"), "그 사람으로 돌아옴: %s" % said)
	run = _day(0, {"west": "ally"})
	var notes: Array[String] = []
	Act2Plan.dawn(run, notes)
	_check(Act2Plan.current(run.field_flags) == "", "하루 쉬어도 그대로")
	Act2Plan.dawn(run, notes)
	_check(Act2Plan.current(run.field_flags) == "south", "이틀 쉬면 저절로 남쪽")
