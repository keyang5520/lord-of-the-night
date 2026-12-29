extends "res://tests/support/nightmap_test.gd"
## 1막 밤 지도의 원 (far_land): 드워프 마을까지 · 동쪽 큰길 · 바깥에 아무것도 안 놓음 · 옛 저장


func _tests() -> void:
	_rules_keep.act1_off = (TerritoryRules.new() as TerritoryRules).act1_off
	_run("원 안의 자리 75 + 옆길 5 · 네 방향 7칸까지", _test_ring)
	_run("동쪽 큰길: 바르그가 내려오면 17칸 · 이기면 23칸", _test_road)
	_run("바깥을 누른 글: 땅마다 처음 한 번 · 그 뒤 짧은 줄 · 옆길", _test_lamp_lines)
	_run("원 끝 마을에 처음 닿은 대화는 한 판에 한 번", _test_ring_end)
	_run("바르그가 내려온 새벽: 등을 들여놓았다는 줄 · 큰길 열림", _test_varg_dawn)
	_run("안 보이는 바깥 · 남작군 깃발만 보임", _test_sight)
	_run("밤마다 바깥에 핀 · 소문 · 퀘스트가 없음", _test_pins)
	_run("10일 준비 「늑대와 거래」 · 영입 싸움은 원 안", _test_moved)
	_run("바깥에 있던 옛 저장", _test_old_save)


func _open(night: NightMapLogic) -> Array:
	return night.map.sites.map(func(s: Dictionary) -> String: return String(s.id)).filter(func(id: String) -> bool: return night.site_open(id))


## 앞 칸까지 가 본 것으로 하고 줄기 k칸에 세움
func _walk(night: NightMapLogic, realm: String, k: int) -> void:
	for i in range(1, k + 1):
		night.flags["seen:%s_t%d" % [realm.left(1), i]] = true
	night.site = "%s_t%d" % [realm.left(1), k]


func _test_ring() -> void:
	var night: NightMapLogic = _night(3)
	_check(night.ringed and _open(night).size() == 80, "갈 수 있는 자리 75 + 전용 재료 옆길 5 (%d)" % _open(night).size())
	_check(not night.site_open("h_goblin_den"), "고블린 비밀 굴은 바깥")
	for realm: String in REALMS:
		night = _night(3)
		var p: String = realm.left(1)
		_walk(night, realm, 6)
		_check(night.can_move(p + "_t7"), "%s 7칸 마을까지 감" % realm)
		_walk(night, realm, 7)
		_check(not night.can_move(p + "_t8") and night.move_block_reason(p + "_t8") == NightMapLogic.RING_LINE, "%s 8칸은 막힘: %s" % [realm, night.move_block_reason(p + "_t8")])
		_check(int(night.auto_route(p + "_t8").minutes) < 0 and night.travel_minutes(p + "_t8") < 0 and night.home_from(p + "_t7") > 0, "%s 자동 이동 · 길 찾기도 막힘, 돌아갈 길은 있음" % realm)
		night.wagon = true
		_check(night.wagon_targets().all(func(id: String) -> bool: return night.site_open(id)), "%s 마차 두 칸도 원 안만" % realm)
	_rules_keep.act1_off = PackedStringArray()
	_check(_open(_night(3)).size() == 345, "스위치를 끄면 (2막) 345 모두")
	_rules_keep.act1_off = (TerritoryRules.new() as TerritoryRules).act1_off


func _test_road() -> void:
	var night: NightMapLogic = _night(11)
	night.flags[Flags.VARG_ROAD] = true
	night.flags["base_open:e_t14"] = true
	_check(_open(night).size() == 90 and night.site_open("e_t17") and not night.site_open("e_t18"), "8~17칸 열 칸이 열림 (%d)" % _open(night).size())
	_check(night.home_targets().has("e_t14"), "방앗간 마을에서 출발")
	night.home_site = "e_t14"
	night.site = "e_t14"
	_check(night.travel_minutes("e_t17") > 0 and night.strong_lock_reason("e_t17") == "", "바르그에게 갈 수 있음")
	_check(not night.site_open("e_b2_2") and not night.site_open("w_t8") and not night.site_open("s_t8") and not night.site_open("n_t8"), "옆 가지와 다른 세 방향은 막힘")
	night.clear_gate("east")
	_check(_open(night).size() == 96 and night.travel_minutes("e_t23") > 0, "바르그 뒤 23칸까지 (%d)" % _open(night).size())
	_check(not _open(night).any(func(id: String) -> bool: return night.band_of(id) > 1 and (night.site_realm(id) != "east" or night.site_kind(id) != "trunk")), "큰길 줄기만")


func _test_lamp_lines() -> void:
	var night: NightMapLogic = _night(3)
	var said: Array[String] = []
	for realm: String in REALMS:
		var at: String = realm.left(1) + "_t9"
		var first: String = night.press_ring(at)
		_check(first == String(NightMapLogic.LAMP_FIRST[realm]) and first.begins_with("세바스:") and not said.has(first), "%s 처음: %s" % [realm, first])
		said.append(first)
		_check(night.press_ring(at) == NightMapLogic.RING_LINE, "%s 두 번째는 짧은 줄" % realm)
	_check(REALMS.all(func(realm: String) -> bool: return _reload(night).press_ring(realm.left(1) + "_t9") == NightMapLogic.RING_LINE), "저장하고 이어도 다시 안 말함")
	var words: String = "".join(said) + NightMapLogic.RING_LINE + NightMapLogic.RING_END_LINES
	_check(not ["붉은달", "에버른", "달등", "성촛대", "첫 화로"].any(func(word: String) -> bool: return words.contains(word)), "남작의 등이 누구 것인지 · 2막 이름은 안 말함")
	night = _night(11)
	night.flags[Flags.VARG_ROAD] = true
	_check(night.press_ring("e_b2_2") == NightMapLogic.ROAD_SIDE_LINE and night.move_block_reason("e_b2_2") == NightMapLogic.ROAD_SIDE_LINE, "큰길이 열린 뒤 옆길: %s" % night.press_ring("e_b2_2"))
	_check(night.press_ring("w_t9") == String(NightMapLogic.LAMP_FIRST["west"]) and night.press_ring("e_t18") == NightMapLogic.RING_LINE, "다른 땅은 그대로")


func _test_ring_end() -> void:
	var night: NightMapLogic = _night(3)
	var heard: Array[String] = []
	night.message.connect(func(text: String) -> void: heard.append(text))
	var told: Callable = func() -> int: return heard.count(NightMapLogic.RING_END_LINES)
	night.arrive("n_t6", 0, "")
	_check(told.call() == 0, "6칸에서는 아직")
	night.arrive("n_t7", 0, "")
	_check(told.call() == 1 and NightMapLogic.RING_END_LINES.split("\n").size() == 3, "드워프 마을에 처음: 세 줄")
	night.arrive("n_t7", 0, "")
	night.arrive("w_t7", 0, "")
	_check(told.call() == 1, "다시 가도 · 다른 마을에서도 안 나옴")
	var again: NightMapLogic = _reload(night)
	again.message.connect(func(text: String) -> void: heard.append(text))
	again.arrive("s_t7", 0, "")
	_check(told.call() == 1, "저장하고 이어도 안 나옴")


func _test_varg_dawn() -> void:
	var run := _story_run(12)
	run.field_flags[Flags.VANGUARD] = "held"
	var notes: Array[String] = []
	run.baron_front._varg_dawn(12, notes)
	var at: int = notes.find_custom(func(text: String) -> bool: return text.contains("등을 성안으로 들여놓았답니다"))
	_check(at > 0 and notes[at - 1].contains("바르그가 제 성을 비우고"), "바르그 소식 바로 뒤 한 줄 %s" % [notes])
	_check(run.make_night_map().site_open("e_t17"), "동쪽 큰길이 열림")


func _test_sight() -> void:
	var night: NightMapLogic = _night(5)
	night.no_fog = true
	night.flags["seen:n_t9"] = true
	_check(not night.site_visible("n_t9") and not night.site_visible("n_t8") and night.site_visible("n_t7"), "가 본 바깥도 · 「그림자 군주」로도 안 보임")
	_check(["n_t14", "n_t17", "n_t23", "e_t17", "e_t23", "p_ne"].all(func(id: String) -> bool: return not night.site_marked(id)) and night.site_marked("n_t7") and night.site_marked("e_t5"), "바깥 거점 · 문지기 · 핵심부 아이콘 없음")
	night.baron = {"k": 8, "base": 8, "day": 8}
	_walk(night, "east", 7)
	_check(night.site_visible("e_t8") and not night.can_move("e_t8"), "남작군 깃발 (8칸)은 보이지만 못 감")
	night.baron.k = 7
	_check(not night.site_visible("e_t8") and night.site_open(night.baron_site()), "7칸으로 들어오면 싸울 수 있음")
	night.flags[Flags.VARG_ROAD] = true
	_check(night.site_marked("e_t17") and night.site_marked("e_t14") and not night.site_marked("e_t23"), "큰길이 열리면 바르그 · 방앗간 마을이 보임")


func _test_pins() -> void:
	var bad: Array[String] = []
	for day in range(3, 13):
		for seed_value in 4:
			var night: NightMapLogic = _night(day)
			night.rng.seed = seed_value * 100 + day
			night.baron = {"k": 8, "base": 8, "day": 8} if day >= 8 else {}
			night.pins_maker.place_pins()
			night.pins_maker.place_lanes()
			for at: String in night.pins:
				if (not night.site_open(at) and String(night.pins[at].kind) != "baron") or String(night.pins[at].kind) == "clue":
					bad.append("%d일 %s %s" % [day, at, night.pins[at].kind])
	_check(bad.is_empty(), "바깥 핀 · 흔적 핀 없음 %s" % [bad.slice(0, 5)])
	var one: NightMapLogic = _night(5)
	_check(one.footprint_sites().is_empty() and one.hidden_unknown().is_empty() and not one.reveal_hidden("goblin_den") and one.reveal_hidden_clue() == "", "발자국 · 숨은 자리 단서 없음")
	for vid: String in NightMapLogic.VILLAGES:
		var data: VillageData = load(NightMapLogic.VILLAGES[vid])
		_check(data.near_rumors.size() >= 2, "%s 1막 소문 %d" % [vid, data.near_rumors.size()])
	var counts: Dictionary = NightMapLogic.held_counts(one.map, {})
	_check(REALMS.all(func(r: String) -> bool: return int(counts[r][1]) < 20), "확보한 길도 원 안만 셈 %s" % [counts])
	var run := _story_run(9)
	for realm: String in ["south", "north", "west"]:
		run.field_flags["arrived:" + realm] = true
	var lines: Array[String] = []
	run.quests.update(lines)
	_check(not ["sq_west", "sq_south", "sq_north"].any(func(id: String) -> bool: return run.quests.sides.has(id)), "서 · 남 · 북 서브 퀘스트 없음")
	run.quests.sides["sq_south"] = {"status": "active", "step": 1, "day": 5, "pinned": true}
	var again := RunState.from_dict(run.plan, JSON.parse_string(JSON.stringify(run.to_dict())))
	_check(not again.quests.sides.has("sq_south"), "진행 중이던 옛 저장에서는 내려감")


func _story_run(day: int) -> RunState:
	var run := RunState.new(load("res://data/run/stage1_field.tres"))
	run.rng.seed = 7
	run.start()
	TestPreset._skip_opening(run, run.territory)
	run.prologue = false
	run.night_index = day - 1
	run.territory.day = day
	return run


func _test_moved() -> void:
	var run := _story_run(10)
	run.field_flags["prep10_pick"] = "wolf"
	var all_spent: bool = false
	for round_no in 2:
		var night: NightMapLogic = run.make_night_map()
		var at: String = ""
		for id: String in night.pins:
			if String((night.pins[id] as Dictionary).get("prep", "")) == "wolf":
				at = id
		_check(at != "" and night.site_open(at) and night.site_realm(at) == "west" and not night.spent_site(at), "늑대와 거래: %s%s" % [at, " (서쪽을 다 이긴 뒤에도)" if all_spent else ""])
		all_spent = true
		for s: Dictionary in night.map.sites:
			if String(s.realm) == "west" and String(s.role) == "":
				run.field_flags["used:" + String(s.id)] = true
	var board: QuestBoard = run.territory.quest_board
	for note: String in ["rc_cook", "rc_tax_officer", "rc_alchemist", "rc_m_training", "rc_m_lodge"]:
		board.recruit_active = {"id": note, "name": "", "path": "hard", "ready": false}
		var fight: Dictionary = run.rescue_log.recruit_fight()
		var land: NightMapLogic = _night(5)
		_check(not fight.is_empty() and land.site_open(String(fight.site)) and land.site_kind(String(fight.site)) == "branch", "%s 싸움 자리 %s" % [note, fight.get("site", "")])
	board.recruit_active = {}
	run.field_flags = {"slain:w_t5": true}
	_check(run.rescue_log.recruit_stage() == 1, "송곳니만: 영입 단계 1")
	run.field_flags["slain:n_t5"] = true
	_check(run.rescue_log.recruit_stage() == 2, "다른 강적 하나: 영입 단계 2")


func _test_old_save() -> void:
	var night: NightMapLogic = _night(8)
	night.flags["base_open:n_t14"] = true
	night.flags["base_open:n_t7"] = true
	night.home_site = "n_t14"
	night.site = "n_t15"
	night.minutes = 120
	night.pins = {"n_t15": _pin("beast", "n_t15", ["wolf"]), "n_t6": _pin("beast", "n_t6", ["wolf"])}
	var quest: Dictionary = _pin("base_quest", "n_t16", ["wolf"])
	quest.base = "n_t14"
	night.pins["n_t16"] = quest
	var again: NightMapLogic = _reload(night)
	_check(again.site == "castle" and again.home_site == "castle" and not again.pins.has("n_t15") and again.pins.has("n_t6"), "바깥에서 저장한 밤: 성에서 이어 감, 바깥 핀은 치움")
	_check(again.pins.keys().all(func(at: String) -> bool: return again.site_open(at)), "거점 의뢰도 안쪽으로 %s" % [again.pins.keys()])
	_check(again.home_targets() == (["castle", "n_t7"] as Array[String]), "출발 자리에서 바깥 거점이 빠짐 %s" % [again.home_targets()])
	again.go_home()
	_check(again.returned, "성으로 돌아옴")
	var run := _story_run(8)
	run.field_flags["base_open:n_t14"] = true
	run.deploy_site = "n_t14"
	run.baron_front.siege = {"day": 8, "site": "n_t14"}
	var loaded := RunState.from_dict(run.plan, JSON.parse_string(JSON.stringify(run.to_dict())))
	_check(loaded.deploy_site == "castle" and loaded.baron_front.siege.is_empty(), "출전 위치는 성 · 바깥 거점의 포위 예고는 지움")
	_check(loaded.make_night_map().site == "castle" and not loaded.day_map().site_visible("n_t14"), "낮에 보는 지도도 같음")
