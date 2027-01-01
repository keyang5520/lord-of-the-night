extends SceneTree
## 옛 저장 불러오기 (C-203 8-8): 옛 규칙으로 만든 저장을 새 규칙 (스위치 night · prologue)에서 불러도 안 죽고 값이 옮겨지는지.
## 옛 영주 카드 id → 새 스킬 · 무작위 동료 · 옛 ★4 동료 · 없는 키 · 모르는 키 · 밤 중단 저장의 지도 능력 값.
## 실행: Godot_v4.7.2-stable_win64_console.exe --headless --path . --script res://tests/test_save_migrate.gd

var _failures: int = 0


func _init() -> void:
	_run("밤 중단 저장: 지도 능력 값 · 새 값이 없는 저장", _test_night)
	_run("새 저장 왕복 (새 규칙끼리)", _test_round_trip)
	_run("밤 지도 진행: 장면 · 마을 깃발이 있어도 남음, 옛 지도만 비움", _test_map_flags)
	_run("진짜 옛 저장 파일 (tests/fixtures/saves)", _test_files)
	_run("없앤 건물 다섯 (망루 · 빗물통 · 울타리 · 석궁 망대 · 관리인 숙소): 재료를 전부, 한 번만", _test_deleted_buildings)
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


func _test_night() -> void:
	var run := RunState.new(load("res://data/run/stage1_field.tres"))
	run.rng.seed = 4
	run.start()
	run.opening.skip()
	run.prologue = false
	run.night_index = 3
	var night: NightMapLogic = run.make_night_map()
	night.blood_pool = 50
	var saved: Dictionary = night.to_dict()
	var rules: FieldRules = night.rules
	saved.erase("story_pins")
	var loaded: NightMapLogic = NightMapLogic.from_dict(saved, rules)
	_check(loaded != null and loaded.blood_pool == 50, "불러와짐 · 영지 피 그대로")
	_check(loaded.site == night.site and loaded.pins.size() == night.pins.size() and loaded.minutes == night.minutes, "자리 · 핀 · 시계는 그대로")
	_check(loaded.story_pins.is_empty(), "사연 자리 값은 빈 채")
	_check(not loaded.returned, "값이 없는 옛 저장 · 안 끝난 밤: 돌아온 표시 없음")
	# 쫓겨 돌아온 밤 (영주 HP 0)을 저장하고 불러와도 끝난 밤으로 남음
	night.fight._end._routed()
	var routed_night: NightMapLogic = NightMapLogic.from_dict(night.to_dict(), rules)
	_check(night.returned and routed_night.returned and routed_night.routed and routed_night.site == night.site, "쫓겨 돌아온 밤: 저장 → 불러오기 뒤에도 돌아온 채 (성 · 쫓김)")
	_check(routed_night.movable_neighbors().is_empty(), "불러온 뒤 더 움직일 수 없음 (이 밤은 여기까지)")


func _test_round_trip() -> void:
	var run := RunState.new(load("res://data/run/stage1_field.tres"))
	run.rng.seed = 8
	run.start()
	run.leave_territory()
	run.depart()
	run.thirst_gauge = 12.0
	run.stories.wins["h_bram"] = 3
	run.coffin_spent = true
	run.prayer_spent = true
	run.battles_tonight = 2
	run.decree_night_minutes = 60
	var loaded: RunState = RunState.from_dict(run.plan, run.to_dict())
	_check(loaded.carried_blood == run.carried_blood and loaded.carried_tonight and loaded.carried_blood == DarkRules.kept().prologue_carry, "지닌 피 · 지난 밤 챙긴 표시 (서장 밤 3)")
	_check(is_equal_approx(loaded.thirst_gauge, 12.0) and loaded.stories.wins_of("h_bram") == 3, "갈증 게이지 · 함께 이긴 횟수")
	_check(loaded.training.lord_equipped() == run.training.lord_equipped(), "영주 스킬 장착 (%s)" % ", ".join(PackedStringArray(loaded.training.lord_equipped())))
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


## 2026-12-28 개편 직전의 게임이 실제로 쓴 저장. 손으로 고치거나 다시 만들지 말 것 (그러면 옛 저장이 아니게 됨)
func _test_files() -> void:
	var want: Dictionary = {"new_day1": [1, true, false], "new_night1": [1, true, true], "new_day9": [9, true, false], "new_night9": [10, true, true]}
	for id: String in want:
		var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/saves/%s.json" % id))
		var run: RunState = RunState.from_dict(load(String(d.plan)), d)
		_check(run.territory.day == int(want[id][0]) and d.has("night_map") == bool(want[id][2]), "%s: %d일" % [id, run.territory.day])
		var again: RunState = RunState.from_dict(run.plan, JSON.parse_string(JSON.stringify(run.to_dict())))
		_check(JSON.stringify(again.to_dict()) == JSON.stringify(run.to_dict()), "%s: 다시 저장해도 같음" % id)
		if d.has("night_map"):
			var night: NightMapLogic = NightMapLogic.from_dict(d.night_map, load("res://data/field/rules.tres"))
			_check(night.site == String(d.night_map.site) and not night.pins.is_empty(), "%s: 밤 지도의 자리 · 핀" % id)
		else:
			_check(run.make_night_map() != null, "%s: 다음 밤 지도를 만듦" % id)


## 다섯을 거두고 든 재료를 전부 돌려줌: 다 지은 것 · 올린 것 · 짓는 중 · 재료를 기다리는 중 · 올리는 중 · 고치는 중
func _test_deleted_buildings() -> void:
	var clean: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/saves/new_day9.json"))
	var plan: RunPlan = load(String(clean.plan))
	clean.territory.buildings = (clean.territory.buildings as Array).filter(func(b: Dictionary) -> bool: return not b.id in ["watchtower", "barracks_rest"])
	var bare: TerritoryLogic = RunState.from_dict(plan, clean).territory
	# [건물, 저장 값, 돌아올 재료]
	var cases: Array[Array] = [
		["fence", {}, {"wood": 4}],
		["watchtower", {}, {"wood": 6, "stone": 9}],
		["torch_pillar", {"level": 2}, {"wood": 3, "stone": 1, "plank": 3, "brick": 1}],
		["crossbow_tower", {"level": 3}, {"wood": 8, "stone": 4, "plank": 15, "brick": 8, "steel": 20}],
		["watchtower", {"days_left": 1, "cost": {"wood": 6, "stone": 9, "gold": 0}}, {"wood": 6, "stone": 9}],
		["watchtower", {"days_left": 1, "cost": {"wood": 6, "stone": 9}, "need": {"wood": 6, "stone": 9}}, {}],
		["fence", {"upgrading": true, "cost": {"plank": 3}}, {"wood": 4, "plank": 3}],
		["fence", {"upgrading": true, "cost": {"plank": 3}, "need": {"plank": 3}}, {"wood": 4}],
		["watchtower", {"days_left": 1, "cost": {"wood": 2, "stone": 3}, "need": {"wood": 2, "stone": 3}}, {"wood": 6, "stone": 9}],
		["barracks_rest", {}, {"gold": 25, "wood": 12, "stone": 13, "plank": 8, "brick": 9}],
		["barracks_rest", {"days_left": 1, "cost": {"gold": 25, "wood": 12, "stone": 13, "plank": 8, "brick": 9}}, {"gold": 25, "wood": 12, "stone": 13, "plank": 8, "brick": 9}],
		["barracks_rest", {"level": 2}, {"gold": 69, "wood": 52, "stone": 53, "plank": 23, "brick": 24, "hide": 2, "steel": 2}],
		["barracks_rest", {"upgrading": true, "cost": {"gold": 44, "wood": 40}, "need": {"wood": 40}}, {"gold": 69, "wood": 12, "stone": 13, "plank": 8, "brick": 9}],
	]
	var kinds: Array[String] = ["gold", "wood", "stone", "plank", "brick", "steel", "hide"]
	for row: Array in cases:
		var d: Dictionary = clean.duplicate(true)
		var b: Dictionary = {"uid": 9500, "id": row[0], "x": 28, "y": 44, "days_left": 0, "assigned": "", "level": 1, "upgrading": false, "cost": {}}
		b.merge(row[1], true)
		(d.territory.buildings as Array).append(b)
		var run: RunState = RunState.from_dict(plan, d)
		var t: TerritoryLogic = run.territory
		var back: Dictionary = {}
		for res: String in kinds:
			var more: int = t.amount_of(res) - bare.amount_of(res)
			if more != 0:
				back[res] = more
		var again: TerritoryLogic = RunState.from_dict(plan, JSON.parse_string(JSON.stringify(run.to_dict()))).territory
		var once: bool = kinds.all(func(res: String) -> bool: return again.amount_of(res) == t.amount_of(res))
		_check(t.by_uid(9500).is_empty() and back == row[2] and once, "%s %s → %s · 다시 열어도 그대로" % [row[0], row[1], back])
	# 없앤 연구 「객실」: 하던 중이면 멈추고 돌려줌 · 끝냈으면 기록만 사라짐 · 그 덕에 하던 뒤 연구는 그대로
	for state: String in ["doing", "done", "next"]:
		var d: Dictionary = clean.duplicate(true)
		var r: Dictionary = d.territory.research
		r.done = (r.done as Array).filter(func(id: Variant) -> bool: return not String(id) in ["guestroom", "care", "healing_prayer"])
		r.current = ""
		var before: TerritoryLogic = RunState.from_dict(plan, d.duplicate(true)).territory
		if state != "doing":
			(r.done as Array).append("guestroom")
		r.current = {"doing": "guestroom", "done": "", "next": "healing_prayer"}[state]
		r.left_min = 100.0
		var now: TerritoryLogic = RunState.from_dict(plan, d).territory
		var got: Array = ["gold", "wood", "stone", "plank", "ledger_scrap"].map(func(res: String) -> int: return now.amount_of(res) - before.amount_of(res))
		_check(got == ([45, 30, 30, 15, 8] if state == "doing" else [0, 0, 0, 0, 0]) and now.research.current == ("healing_prayer" if state == "next" else "") and not now.research.done.has("guestroom"), "객실 (%s): 돌아온 것 %s · 연구 중 「%s」" % [state, got, now.research.current])
	# 석궁 망대 설계도: 가진 것 · 재료 받은 기록 · 열림 · 알림 · 고르던 전리품에서 사라짐
	var plans: Dictionary = clean.duplicate(true)
	for key: String in ["blueprints", "blueprint_mats"]:
		plans.territory[key] = ["crossbow_tower", "donor_fountain"]
	for key: String in ["opened", "fresh"]:
		(plans.territory.unlocks[key] as Array).append_array(["crossbow_tower", "fence", "torch_pillar"])
	plans.territory.unlocks["blueprint_news"] = ["crossbow_tower"]
	plans["edict_offer"] = ["blueprint:crossbow_tower"]
	var kept: RunState = RunState.from_dict(plan, plans)
	var u: BuildUnlocks = kept.territory.unlocks
	_check(kept.territory.blueprints == ["donor_fountain"] and kept.territory.blueprint_mats == ["donor_fountain"], "석궁 망대 설계도만 사라짐 (피의 분수는 그대로)")
	_check(not ["crossbow_tower", "fence", "torch_pillar"].any(func(id: String) -> bool: return u.opened.has(id) or u.fresh.has(id)) and not u.announce.any(func(a: Dictionary) -> bool: return (a.ids as Array).has("crossbow_tower")) and kept.spoils.edict_offer.is_empty(), "열림 기록 · 알림 · 고르던 카드에 빈 칸이 없음")
	# 밤에 가져오던 중이면 귀환할 때 다른 설계도나 금화 50
	var gold: int = kept.territory.gold
	var night: NightMapLogic = kept.make_night_map()
	night.specials.append({"type": "blueprint", "id": "crossbow_tower"})
	var had: int = kept.territory.blueprints.size()
	kept.end_night_map(night)
	_check(not kept.territory.blueprints.has("crossbow_tower") and (kept.territory.blueprints.size() == had + 1 or kept.territory.gold >= gold + 50), "가져오던 석궁 망대 설계도 → 다른 설계도나 금화 50")


func _test_small_values() -> void:
	var run := RunState.new(load("res://data/run/stage1_field.tres"))
	run.start()
	var g: Dictionary = run.gear_rack.add_gear("iron_blade")
	run.gear_rack.equipped["lord"] = {"weapon": int(g.uid)}
	var k: Kitchen = run.territory.kitchen
	k.eaten = 4
	k.made["bread"] = 2
	k.missed_meal({"id": 7})
	var d: Dictionary = JSON.parse_string(JSON.stringify(run.to_dict()))
	(d.gear_rack.gear as Array)[0].id = "없어진_칼"
	var back: RunState = RunState.from_dict(run.plan, d)
	_check(back.gear_rack.gear.is_empty() and back.unit_view("lord").attack == RunState.new(run.plan).unit_view("lord").attack, "데이터에서 없어진 장비: 버리고 맨손으로")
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
