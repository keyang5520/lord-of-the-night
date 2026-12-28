extends SceneTree
## 옛 저장 불러오기 (C-203 8-8): 옛 규칙으로 만든 저장을 새 규칙 (스위치 night · prologue)에서 불러도 안 죽고 값이 옮겨지는지.
## 옛 영주 카드 id → 새 스킬 · 무작위 동료 · 옛 ★4 동료 · 없는 키 · 모르는 키 · 밤 중단 저장의 지도 능력 값.
## 실행: Godot_v4.7.2-stable_win64_console.exe --headless --path . --script res://tests/test_save_migrate.gd

var _failures: int = 0


func _init() -> void:
	RunState.default_story = false  # 옛 이야기의 규칙을 검사함 (새 이야기로 옮기면 이 줄을 지움)
	_run("옛 규칙으로 만든 저장 → 새 규칙에서 불러옴", _test_old_run)
	_run("없는 키 · 모르는 키 · 없는 카드 id", _test_keys)
	_run("옛 저장의 동료: 무작위 · 옛 ★4 · 기다리던 사람 · 도착 예정", _test_hunters)
	_run("밤 중단 저장: 지도 능력 값 · 새 값이 없는 저장", _test_night)
	_run("새 저장 왕복 (새 규칙끼리)", _test_round_trip)
	_run("밤 지도 진행: 장면 · 마을 깃발이 있어도 남음, 옛 지도만 비움", _test_map_flags)
	_run("진짜 옛 저장 파일 (tests/fixtures/saves)", _test_files)
	_run("불러올 때 없는 장비 · 오늘 식사 집계 · 서장 밤 번호", _test_small_values)
	_run("밤에 들킨 일이 다음 낮으로 (NightMemo)", _test_memo)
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


func _ids(list: Array) -> Array:
	return list.map(func(s: SkillData) -> String: return s.id)


## 옛 규칙 (스위치를 끈 채)으로 며칠 굴린 런의 저장 값
func _old_save(mutate: Callable = Callable()) -> Dictionary:
	var run := RunState.new(load("res://data/run/stage1_field.tres"))
	run.rng.seed = 21
	run.start()
	run.opening.skip()
	run.prologue = false
	run.night_index = 4
	run.territory.buildings.append({"id": "hunters_guild", "days_left": 0, "level": 3, "uid": 9001, "pos": Vector2i(0, 0), "assigned": ""})
	run.levels["lord"] = 5
	run.cards["lord"] = ["charm_eye", "blood_stab", "fang_bite"]
	run.lord_loadout = ["drain_slash", "blood_armor", "charm_eye", "blood_stab"] as Array[String]
	run.lord_refines = {"blood_stab": {"cd": 1, "pow": 0}}
	if mutate.is_valid():
		mutate.call(run)
	var d: Dictionary = run.to_dict()
	return d


func _test_old_run() -> void:
	var d: Dictionary = _old_save()
	_check((d.cards.lord as Array).has("charm_eye") and (d.lord_loadout as Array).has("drain_slash"), "옛 저장: 영주 카드가 옛 id (매혹의 눈 · 흡혈 베기 …)")
	var run: RunState = RunState.from_dict(load("res://data/run/stage1_field.tres"), d)
	_check(run != null, "새 규칙에서 불러옴 (안 죽음)")
	_check(_ids(run.lord_known()) == ["dh_veil", "dh_whisper", "dh_bless", "dh_dread", "dh_fang"], "배운 카드 → 새 스킬 (%s)" % ", ".join(PackedStringArray(_ids(run.lord_known()))))
	_check(run.lord_equipped() == (["dh_fang", "dh_bless", "dh_whisper", "dh_dread"] as Array[String]), "장착 4칸도 옮김 (%s)" % ", ".join(PackedStringArray(run.lord_equipped())))
	_check(run.lord_refines.has("dh_dread") and not run.lord_refines.has("blood_stab"), "카드 다듬기도 옮김")
	_check(int(run.levels["lord"]) == 5 and run.level_cap() == 12, "레벨은 그대로 · 상한은 12")
	_check(run.stories != null and run.stories.wins.is_empty() and run.carried_blood == 0 and not run.carried_tonight, "새 값 (사연 · 지닌 피)은 빈 채로 시작")
	var night: NightMapLogic = run.make_night_map()
	_check(night != null and not night.pins.is_empty(), "불러온 런으로 밤 지도를 만들 수 있음")
	var enc: EncounterData = run.make_field_encounter(["wolf"], 1, EncounterData.Initiative.PLAYER_FIRST)
	enc.dark_kind = "night"
	var logic: DarkBattleLogic = run.instant_battle(enc, 5) as DarkBattleLogic
	_check(logic.is_over() and logic.lord_skills.size() == 4 and logic.lord_skills[0].id == "dh_fang", "새 전투를 끝까지 돌릴 수 있음 (%s)" % logic.result_title())
	var again: RunState = RunState.from_dict(run.plan, run.to_dict())
	_check(again.lord_equipped() == run.lord_equipped() and _ids(again.lord_known()) == _ids(run.lord_known()), "옮긴 뒤 다시 저장 → 불러와도 같음 (두 번 옮겨지지 않음)")


func _test_keys() -> void:
	var d: Dictionary = _old_save()
	for key: String in ["stories", "injury_eased", "carried_blood", "carry_pick", "carried_tonight", "thirst_gauge"]:
		d.erase(key)
	d["stances"] = {"h0": 2}
	d["lord_row"] = "back"
	d["memory_pick"] = "wolf_howl"
	d["memory_boss_day"] = 3
	d["blood_book"] = {"wolf": 3}
	d["아주_옛날_키"] = [1, 2, 3]
	d["cards"]["lord"] = ["옛날_카드", "blood_surge"]
	d["lord_loadout"] = ["옛날_카드"]
	var run: RunState = RunState.from_dict(load("res://data/run/stage1_field.tres"), d)
	_check(run != null, "새 키가 없고 모르는 키가 섞인 저장도 불러옴 (안 죽음)")
	_check(_ids(run.lord_known()).has("dh_stroke") and not _ids(run.lord_known()).has("옛날_카드"), "없는 카드 id는 버림 · 아는 것은 옮김 (혈액 역류 → 한 획)")
	_check(run.lord_equipped().size() >= 2 and run.lord_equipped().has("dh_veil") and run.lord_equipped().has("dh_bless"), "장착이 다 사라지면 시작 스킬로 (%s)" % ", ".join(PackedStringArray(run.lord_equipped())))
	_check(is_equal_approx(run.thirst_gauge, 0.0) and run.carry_pick >= 0, "없는 값은 기본값")
	var d2: Dictionary = run.to_dict()
	_check(d2.has("stories") and RunState.from_dict(run.plan, d2) != null, "다시 저장하면 새 키가 들어감")


func _test_hunters() -> void:
	var d: Dictionary = _old_save(func(run: RunState) -> void:
		run.add_hunter(2, "warrior", "옛 동료")
		run.add_hunter(4, "archer", "세라", "h_sera")
		run.add_hunter(4, "buffer", "오도", "h_odo")
		run.hunter_waiting.append({"star": 2, "job": "archer", "name": "기다리던 사람", "named": "", "why": "성문 면접", "traits": []})
		run.territory.arrivals.append({"type": "hunter", "star": 2, "why": "길 잃은 사람"}))
	var run: RunState = RunState.from_dict(load("res://data/run/stage1_field.tres"), d)
	_check(run != null and run.hunter_list.size() == 3, "동료 셋이 그대로 불러와짐")
	var by_name: Dictionary = {}
	for h: Dictionary in run.hunter_list:
		by_name[String(h.name)] = h
	_check(int(by_name["옛 동료"].star) == 2 and Units.exists(String(by_name["옛 동료"].id)) and Units.of(String(by_name["옛 동료"].id)).talent == "pull", "무작위 동료: 그대로 남아 싸움 (직업의 재주 · 사연 없음)")
	_check(int(by_name["세라"].star) == 2 and Units.of(String(by_name["세라"].id)).star == 2, "옛 ★4 세라 → 합류 ★2 (승급 단계로. 사연은 처음부터)")
	_check(int(by_name["오도"].star) == 4, "뒤 막 동료 (오도)는 그대로 둠")
	var notes: Array[String] = []
	run._story_dawn(notes)
	_check(run.hunter_waiting.is_empty(), "길드가 차서 기다리던 무작위 동료는 돌려보냄")
	var sup_before: int = run.sup_list.size()
	var report: Array[String] = []
	run._take_arrivals(report)
	_check(run.sup_list.size() == sup_before + 1 and run.hunter_list.size() == 3, "도착 예정이던 모험가는 관리인으로 들어옴")
	run.stories.note_victory(run.hunter_list.map(func(h: Dictionary) -> String: return String(h.id)))
	_check(run.stories.wins_of("h_sera") == 1 and not run.stories.wins.has(""), "함께 이긴 횟수는 이름 있는 동료만 셈")
	var enc: EncounterData = run.make_field_encounter(["wolf"], 1, EncounterData.Initiative.PLAYER_FIRST)
	enc.dark_kind = "night"
	var logic: DarkBattleLogic = run.instant_battle(enc, 2) as DarkBattleLogic
	_check(logic.is_over(), "그 동료들로 새 전투가 끝까지 돎 (%s)" % logic.result_title())


func _test_night() -> void:
	NightMapLogic.abilities_override = true
	var run := RunState.new(load("res://data/run/stage1_field.tres"))
	run.rng.seed = 4
	run.start()
	run.opening.skip()
	run.prologue = false
	run.night_index = 3
	var night: NightMapLogic = run.make_night_map()
	night.blood_pool = 50
	night.use_shadow()
	night.chain = 2
	night.chain_hot = true
	var saved: Dictionary = night.to_dict()
	var rules: FieldRules = night.rules
	NightMapLogic.abilities_override = null
	_check(bool(saved.shadow_ready) and int(saved.chain) == 2, "옛 밤 중단 저장: 그림자 걸음을 켠 채 · 연쇄 2")
	saved.erase("story_pins")
	var loaded: NightMapLogic = NightMapLogic.from_dict(saved, rules)
	_check(loaded != null and not loaded.shadow_ready and loaded.chain == 0 and not loaded.chain_hot, "불러오면 지도 능력 값은 무시 (꺼 둠, C-205)")
	_check(loaded.site == night.site and loaded.pins.size() == night.pins.size() and loaded.minutes == night.minutes, "자리 · 핀 · 시계는 그대로")
	_check(loaded.use_scout() == "" and loaded.story_pins.is_empty(), "능력은 안 걸림 · 사연 자리 값은 빈 채")
	_check(not loaded.returned, "값이 없는 옛 저장 · 안 끝난 밤: 돌아온 표시 없음")
	# 쫓겨 돌아온 밤 (영주 HP 0)을 저장하고 불러와도 끝난 밤으로 남음
	night._rout()
	var routed_night: NightMapLogic = NightMapLogic.from_dict(night.to_dict(), rules)
	_check(night.returned and routed_night.returned and routed_night.routed and routed_night.site == night.site, "쫓겨 돌아온 밤: 저장 → 불러오기 뒤에도 돌아온 채 (성 · 쫓김)")
	_check(routed_night.movable_neighbors().is_empty(), "불러온 뒤 더 움직일 수 없음 (이 밤은 여기까지)")


func _test_round_trip() -> void:
	var run := RunState.new(load("res://data/run/stage1_field.tres"))
	run.rng.seed = 8
	run.start()
	run.leave_territory()
	run.depart()
	run.grant_first_card()
	run.thirst_gauge = 12.0
	run.stories.wins["h_bram"] = 3
	run.coffin_spent = true
	run.prayer_spent = true
	run.battles_tonight = 2
	run.decree_night_minutes = 60
	var loaded: RunState = RunState.from_dict(run.plan, run.to_dict())
	_check(loaded.carried_blood == run.carried_blood and loaded.carried_tonight and loaded.carried_blood == DarkBattleLogic.load_rules().prologue_carry, "지닌 피 · 지난 밤 챙긴 표시 (서장 밤 3)")
	_check(is_equal_approx(loaded.thirst_gauge, 12.0) and loaded.stories.wins_of("h_bram") == 3, "갈증 게이지 · 함께 이긴 횟수")
	_check(loaded.lord_equipped() == run.lord_equipped() and loaded.lord_equipped().has("dh_whisper"), "영주 스킬 장착 (%s)" % ", ".join(PackedStringArray(loaded.lord_equipped())))
	_check(loaded.opening.active() == run.opening.active(), "서장 진행")
	_check(loaded.coffin_spent and loaded.prayer_spent and loaded.battles_tonight == 2 and loaded.decree_night_minutes == 60, "밤에 한 번 쓴 표시 (불사의 관 · 영지의 기도) · 오늘 밤 전투 수 · 야간 행군령 분")
	var old: Dictionary = run.to_dict()
	for key: String in ["coffin_spent", "prayer_spent", "battles_tonight", "decree_night_minutes"]:
		old.erase(key)
	var old_run: RunState = RunState.from_dict(run.plan, old)
	_check(not old_run.coffin_spent and not old_run.prayer_spent and old_run.battles_tonight == 0 and old_run.decree_night_minutes == 0, "값이 없는 옛 저장은 안 쓴 것으로")


## 울음소리 장면 · 종족 마을 첫 방문 깃발은 자리 이름이 아니라, 불러올 때 옛 지도로 잘못 보고 진행을 모두 지웠음
func _test_map_flags() -> void:
	for extra: String in ["seen:p_howl", "seen:village:wolf_village"]:
		var run := RunState.new(load("res://data/run/stage1_field.tres"))
		run.start()
		run.field_flags = {"seen:e_t4": true, "slain:e_t5": true, "clue:east:1": true, "base_open:e_t7": true, extra: true}
		run.deploy_site = "e_t7"
		var loaded: RunState = RunState.from_dict(run.plan, run.to_dict())
		_check(loaded.field_flags == run.field_flags and loaded.deploy_site == "e_t7", "%s: 거점 · 흔적 · 출전 위치 그대로" % extra)
	var old := RunState.new(load("res://data/run/stage1_field.tres"))
	old.start()
	old.field_flags = {"seen:castle": true, "seen:bandit_camp": true, "outpost:bandit_fort": true}
	old.deploy_site = "bandit_fort"
	var cleared: RunState = RunState.from_dict(old.plan, old.to_dict())
	_check(cleared.field_flags.is_empty() and cleared.deploy_site == "castle", "옛 지도 (C-117 전) 저장: 깃발 · 출전 위치를 비움")


## 2026-12-28 개편 직전의 게임이 실제로 쓴 저장. 손으로 고치거나 다시 만들지 말 것 (그러면 옛 저장이 아니게 됨)
func _test_files() -> void:
	var want: Dictionary = {"new_day1": [1, true, false], "new_night1": [1, true, true], "new_day9": [9, true, false], "new_night9": [10, true, true], "old_story_day6": [6, false, false]}
	for id: String in want:
		var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/saves/%s.json" % id))
		var run: RunState = RunState.from_dict(load(String(d.plan)), d)
		_check(run.territory.day == int(want[id][0]) and run.oath_story == bool(want[id][1]) and d.has("night_map") == bool(want[id][2]), "%s: %d일 · %s 이야기" % [id, run.territory.day, "새" if run.oath_story else "옛"])
		var again: RunState = RunState.from_dict(run.plan, JSON.parse_string(JSON.stringify(run.to_dict())))
		_check(JSON.stringify(again.to_dict()) == JSON.stringify(run.to_dict()), "%s: 다시 저장해도 같음" % id)
		if d.has("night_map"):
			var night: NightMapLogic = NightMapLogic.from_dict(d.night_map, load("res://data/field/rules.tres"))
			_check(night.site == String(d.night_map.site) and not night.pins.is_empty(), "%s: 밤 지도의 자리 · 핀" % id)
		else:
			_check(run.make_night_map() != null, "%s: 다음 밤 지도를 만듦" % id)


func _test_small_values() -> void:
	var run := RunState.new(load("res://data/run/stage1_field.tres"))
	run.start()
	var g: Dictionary = run.add_gear("iron_blade")
	run.equipped["lord"] = {"weapon": int(g.uid)}
	var k: Kitchen = run.territory.kitchen
	k.eaten = 4
	k.made["bread"] = 2
	k.missed_meal({"id": 7})
	var d: Dictionary = JSON.parse_string(JSON.stringify(run.to_dict()))
	(d.gear as Array)[0].id = "없어진_칼"
	var back: RunState = RunState.from_dict(run.plan, d)
	_check(back.gear.is_empty() and back.unit_view("lord").attack == RunState.new(run.plan).unit_view("lord").attack, "데이터에서 없어진 장비: 버리고 맨손으로")
	var kb: Kitchen = back.territory.kitchen
	kb.missed_meal({"id": 7})
	_check(kb.eaten == 4 and int(kb.made.bread) == 2 and kb.missed == 1, "낮에 저장해도 그날 식사 집계가 이어짐 (같은 사람은 한 번만)")
	var night: NightMapLogic = run.make_night_map()
	night.tutorial_step = 3
	_check(NightMapLogic.from_dict(JSON.parse_string(JSON.stringify(night.to_dict())), night.rules).tutorial_step == 3, "밤 중단 저장: 서장 밤 번호")


## 밤이 적은 「무엇을 들켰나」 (NightMemo): 밤 지도 → 새벽에 합침 → 저장 → 다음 낮. 이틀째 밤에 첫 밤의 것이 되살아나지 않게
func _test_memo() -> void:
	var run := RunState.new(load("res://data/run/stage1_field.tres"))
	run.start()
	run.opening.skip()
	run.prologue = false
	run.night_index = 4
	for expect: int in [1, 3]:
		run.depart()
		var night: NightMapLogic = run.make_night_map()
		NightMemo.add(night.flags, night.day, NightMemo.WITNESS, expect)
		NightMemo.add(night.flags, night.day, NightMemo.DRANK)
		var day: int = night.day
		night = NightMapLogic.from_dict(JSON.parse_string(JSON.stringify(night.to_dict())), night.rules)
		run.end_night_map(night)
		run = RunState.from_dict(run.plan, JSON.parse_string(JSON.stringify(run.to_dict())))
		_check(NightMemo.count(run.field_flags, day, NightMemo.WITNESS) == expect and NightMemo.worst(run.field_flags, day) == "witness" and NightMemo.worst(run.field_flags, day + 1) == "", "%d일 밤: 놓친 목격자 %d · 다음 날에만 읽힘" % [day, expect])
		run.night_index += 1
