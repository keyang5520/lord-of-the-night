extends SceneTree
## 화면 없이 밤 지도 로직만 (field-play.md · field.md). test_nightmap_*.gd가 이어받는 바탕: 검사 함수 · 자주 쓰는 준비

const MAP: String = "res://data/field/maps/frontier.tres"
const REALMS: Array[String] = ["west", "east", "south", "north"]
const DWARF: String = "n_t7"
const WOLF: String = "w_t7"
const GOBLIN: String = "e_t7"
const ABBEY: String = "s_t7"
var _failures: int = 0
## 밤의 땅 전체를 보는 검사라 1막 원 (far_land)을 끔. 원은 test_act1_ring이 봄
var _rules_keep: TerritoryRules = load("res://data/territory/rules.tres")


func _init() -> void:
	_rules_keep.act1_off = PackedStringArray(Array(_rules_keep.act1_off).filter(func(id: String) -> bool: return id != "far_land"))
	NightMapLogic.blood_override = 1.0  # 아래 옛 피 검사는 다 받는 비율로 그대로
	_tests()
	print("\n결과: %s (실패 %d)" % ["통과" if _failures == 0 else "실패", _failures])
	quit(1 if _failures > 0 else 0)


## 파일마다 자기 검사 목록
func _tests() -> void:
	pass


func _run(test_name: String, test: Callable) -> void:
	print("[%s]" % test_name)
	test.call()


func _check(cond: bool, label: String) -> void:
	if cond:
		print("  ok   ", label)
	else:
		_failures += 1
		print("  FAIL ", label)


func _night(day: int, party: Array[String] = ["lord"], start: int = -1) -> NightMapLogic:
	var night := NightMapLogic.new(load(MAP), load("res://data/field/rules.tres"), day, start)
	night.rules = night.rules.duplicate() as FieldRules  # 테스트마다 규칙을 바꿔도 다른 테스트에 안 번짐
	night.rules.small_chance = ""  # 빈 칸 작은 일은 _test_small_events에서만 (C-110)
	night.rng.seed = 42
	night.party_ids = party
	night.party_level = 1.0
	night.blood_pool = 100
	return night


func _pin(kind: String, at: String, battles: Array = [], level: int = 1, event: String = "") -> Dictionary:
	return {"kind": kind, "site": at, "battles": battles, "level": level, "enemy_first": [], "index": 0, "event": event, "done": false}


## 그 자리에 서 있게 함 (걸어가지 않고)
func _stand(night: NightMapLogic, at: String) -> void:
	night.site = at
	night.flags["seen:" + at] = true


## 튜토리얼 밤의 고정 핀만 남김 (C-110: 나머지 칸은 채워짐 → 길을 정해 걷는 테스트용)
func _fixed_only(night: NightMapLogic) -> void:
	var step: int = night.tutorial_step if night.tutorial_step > 0 else night.day
	var fixed: Array = (night.map.tutorial.get(step, []) as Array).map(func(e: Dictionary) -> String: return String(e.site))
	for at: String in night.pins.keys():
		if not fixed.has(at):
			night.pins.erase(at)


## 보통 자리 (역할 없음 · 잔가지 끝 아님)에 핀이 다 있나. 드워프 장소처럼 채울 종류가 없는 칸은 비어도 됨
func _all_filled(night: NightMapLogic) -> bool:
	for s in night.map.sites:
		var at: String = String(s.id)
		if String(s.get("role", "")) != "" or bool(s.get("twig_end", false)) or night.pins.has(at) or night.site_reserved(at):  # 비워 둔 칸 (C-332)
			continue
		for cat: String in ["battle", "gather"]:
			for kind: String in NightMapLogic.FILL_KINDS[cat]:
				if night.map.pin_kinds(at).has(kind):
					return false
	return true


## C-310: 교회 순찰대는 [지나간다]가 없고, 하나를 고를 때까지 못 떠남
func _test_must_choose() -> void:
	var night: NightMapLogic = _night(6)
	night.pins = {"w_t1": _pin("event", "w_t1", [], 1, "church_patrol")}
	night.move_to("w_t1")
	var options: Array = night.site_work.pin_options()
	_check(options.size() == 3 and not options.any(func(o: Dictionary) -> bool: return o.id == "pass" or o.id == "leave"), "C-310 순찰대 창: 선택지 셋뿐 · [지나간다] 없음 (%s)" % [options.map(func(o: Dictionary) -> String: return o.label)])
	night.blood_pool = 0
	_check(night.site_work.pin_options().filter(func(o: Dictionary) -> bool: return o.enabled).size() == 2, "피 0에서도 고를 수 있는 것이 둘 (숨는다 · 싸운다)")
	var m: int = night.minutes
	_check(night.site_work.act("pass") == "" and night.minutes == m and not night.pin_here().is_empty(), "act(pass): 시간도 핀도 그대로")
	_check(night.choice_asking() and night.movable_neighbors().is_empty() and night.move_block_reason("castle") == NightMapLogic.CHOICE_ASK_LINE, "고르기 전: 옆 칸으로 못 감 + 안내 한 줄")
	_check(night.go_home() == "" and not night.returned and night.site == "w_t1", "고르기 전: 귀환 못 함")
	_check(night.auto_stop_before("castle", true) == NightMapLogic.CHOICE_ASK_LINE, "고르기 전: [계속 가기]도 멈춤")
	night.site_work.act("choice:0")
	_check(night.minutes == m + 60 and night.pin_here().is_empty() and not night.choice_asking() and not night.movable_neighbors().is_empty() and not night.flags.has("used:w_t1"), "숨는다 → 60분 · 핀 끝 · 다시 이동됨 · 끝난 칸은 아님")
	# 새벽 직전: 숨었다 돌아가면 해가 뜬다고 미리 알림
	var late: NightMapLogic = _night(6)
	late.pins = {"w_t1": _pin("event", "w_t1", [], 1, "church_patrol")}
	late.move_to("w_t1")
	_check(String(late.site_work.pin_options()[0].get("note", "")) == "", "밤이 넉넉하면 알림 없음")
	late.minutes = late.night_length - 60
	_check(String(late.site_work.pin_options()[0].get("note", "")) == NightMapLogic.CHOICE_DAWN_NOTE and String(late.site_work.pin_options()[1].get("note", "")) == "", "새벽 직전 「숨는다」 아래 알림 (싸운다엔 없음)")
	# 자동 이동: 가운데 칸이 순찰대면 그 칸에서 멈춤
	var auto: NightMapLogic = _night(6)
	auto.pins = {"w_t1": _pin("event", "w_t1", [], 1, "church_patrol")}
	_check(auto.auto_stop_before("w_t1", false) == "", "자동 이동: 가 보기 전엔 안 멈춤 (어떤 글 이벤트인지 모름)")
	var stop: String = auto.auto_step("w_t1", false)
	_check(auto.site == "w_t1" and stop == "교회 순찰대와 마주쳤다" and auto.choice_asking(), "자동 이동 가운데 칸이 순찰대 → 그 칸에서 멈춤 (%s)" % stop)
	# 다른 이벤트는 그대로
	for other: String in ["traveler", "grave_robber"]:
		var free: NightMapLogic = _night(6)
		free.pins = {"w_t1": _pin("traveler" if other == "traveler" else "event", "w_t1", [], 1, other)}
		free.move_to("w_t1")
		_check(free.site_work.pin_options().any(func(o: Dictionary) -> bool: return o.id == "pass" or String(o.label).contains("지나간다")) and not free.choice_asking() and not free.movable_neighbors().is_empty(), "%s: [지나간다]가 있고 안 고르고도 떠날 수 있음" % other)


func _wolf_night(loot: Dictionary) -> NightMapLogic:
	var night: NightMapLogic = _night(16)
	night.site = WOLF
	night.loot = loot
	night.pins[WOLF] = night.pins_maker.make_pin("abduct", WOLF, [])
	return night


func _in_village(at: String, loot: Dictionary, favor: int = 30) -> VillageLogic:
	var night: NightMapLogic = _night(16)
	night.site = at
	night.loot = loot
	night.pins[at] = night.pins_maker.make_pin("abduct", at, [])
	night.battle_requested.connect(func(_r: Dictionary) -> void: pass)
	var v := VillageLogic.new(night, night.village_data(at))
	if at == DWARF:
		night.dwarf_favor = favor
		night.favor_quest_open = true
	else:
		night.flags["favor:" + v.data.id] = favor
	return v


func _ids(list: Array) -> Array:
	return list.map(func(o: Dictionary) -> String: return String(o.id))


func _reload(n: NightMapLogic) -> NightMapLogic:
	return NightMapLogic.from_dict(JSON.parse_string(JSON.stringify(n.to_dict())), n.rules)


## 부탁을 받아 그 자리에 서고, 전투가 있으면 이김
func _take_quest(v: VillageLogic, room: String, start: String) -> NightMapLogic:
	v.act(room, "quest")
	v.night.site = String(v.data.quest.site)
	if start != "":
		v.night.site_work.act(start)
		v.night.fight.resolve_battle(BattleOutcome.Result.VICTORY)
	return v.night


func _baron_run(grade: String = "") -> RunState:
	var run := RunState.new(load("res://data/run/stage1_field.tres"))
	run.start()
	run.opening.skip()  # 서장 (C-139)을 건너뛰고 중간부터
	run.prologue = false
	run.night_index = 7
	if grade != "":
		run.territory.audit.result = {"done": true, "grade": grade}
	return run


## ⚑는 살아 있는 검문소 대장 칸 (5칸)을 건너뜀: 대장이 사라져 길이 열리면 안 됨
func _test_baron_skips_boss() -> void:
	var run: RunState = _baron_run()
	var notes: Array[String] = []
	run.baron_front.baron_flag = {"k": 6, "base": 8, "day": 8}
	run.baron_front.baron_dawn(11, false, notes)
	_check(int(run.baron_front.baron_flag.k) == 4 and notes[-1].contains("6칸 → 4칸") and notes[-1].contains("5칸을 건너뜀"), "⚑가 대장 칸을 건너뜀 (%s)" % notes[-1])
	var night: NightMapLogic = run.make_night_map()
	_check(String(night.pins.get("e_t5", {}).get("kind", "")) == "boss" and String(night.pins.get("e_t4", {}).get("kind", "")) == "baron", "대장 핀과 남작군 핀이 둘 다 있음")
	run.baron_front.baron_step_back(1)
	_check(int(run.baron_front.baron_flag.k) == 6, "뒤로 물러날 때도 대장 칸엔 안 섬")
	run.baron_front.baron_flag.k = 5
	_check(String(run.make_night_map().pins.get("e_t5", {}).get("kind", "")) == "boss", "⚑가 5칸이어도 대장 핀은 안 덮음")
	var copy := RunState.from_dict(run.plan, JSON.parse_string(JSON.stringify(run.to_dict())))
	_check(int(copy.baron_front.baron_flag.k) == 6, "옛 저장의 5칸 ⚑는 6칸으로")
	run.field_flags["slain:e_t5"] = true
	run.baron_front.baron_flag.k = 6
	run.baron_front.baron_dawn(12, false, notes)
	_check(int(run.baron_front.baron_flag.k) == 5, "대장을 잡은 뒤엔 5칸에도 섬")


## 영지 realm에서 kind (branch · twig) 자리 중 붙은 줄기 칸이 from ~ to인 첫 자리
func _side_site(night: NightMapLogic, realm: String, from: int, to: int) -> String:
	for s in night.map.sites:
		if String(s.get("realm", "")) == realm and String(s.get("kind", "")) in ["branch", "twig"] and int(s.get("near_k", 0)) >= from and int(s.get("near_k", 0)) <= to:
			return String(s.id)
	return ""


## C-161: 의심 10구간이 밤 지도에 거는 것
func _realm_site(night: NightMapLogic, realm: String) -> String:
	for sd: Dictionary in night.map.sites:
		if String(sd.get("realm", "")) == realm and String(sd.get("role", "")) == "" and int(sd.get("near_k", 0)) < 8:
			return String(sd.id)
	return ""


## 옮겨 가서 싸움. 약한 무리라 [싸운다] · [즉결]을 물으면 싸운다
func _enter(night: NightMapLogic, to: String) -> void:
	night.move_to(to)
	if night.instant_asking():
		night.site_work.act("fight")
