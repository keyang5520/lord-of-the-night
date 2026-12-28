extends SceneTree
## 성의 포탈 (C-335, 새 이야기): 처음부터 부서진 채 서 있음 · 고치기 · 첫 마을을 이으면 켜짐 · 귀환 / 출발 · 철거 안 됨 · 옛 저장 · 메인 단계
## 실행: Godot --headless --path . --script res://tests/test_old_gate.gd

var _failures: int = 0


func _init() -> void:
	_go()
	print("실패 %d개" % _failures if _failures > 0 else "모두 통과")
	quit(1 if _failures > 0 else 0)


func _check(cond: bool, label: String) -> void:
	print("  %s %s" % ["ok  " if cond else "FAIL", label])
	if not cond:
		_failures += 1


func _story(oath: bool = true) -> RunState:
	var run := RunState.new(load("res://data/run/stage1_field.tres"))
	run.rng.seed = 7
	run.oath_story = oath
	run.start()
	return run


func _gates(run: RunState) -> Array:
	return run.territory.buildings.filter(func(b: Dictionary) -> bool: return b.id == "portal")


func _go() -> void:
	var run: RunState = _story()
	var t: TerritoryLogic = run.territory
	_check(_gates(run).size() == 1 and int(_gates(run)[0].days_left) == 0 and not t.gate_lit and t.home_name(_gates(run)[0]) == "부서진 포탈" and bool(_gates(run)[0].broken) and run.portal_level() >= 0, "처음부터 부서진 포탈 한 채 %s" % _gates(run)[0].pos)
	_check((_gates(run)[0].pos as Vector2i) == t.map.castle_rect().position + t.rules.old_gate_at, "정한 자리가 비어 있음")
	_check(t.only_start_village(), "아직 아무것도 안 지은 것으로 침 (서장 안내)")
	var uid: int = int(_gates(run)[0].uid)
	_check(not t.demolish(uid) and _gates(run).size() == 1, "철거 안 됨")
	_check(t.upgrade_block_reason(uid) == "먼저 고쳐야 함", "부서져 있으면 못 올림")
	_check(run.deploy_options().size() == 1, "출발은 성에서만")
	_check(_gates(_story(false)).is_empty(), "옛 이야기엔 없음")

	run.opening.skip()
	run.prologue = false
	_repair(run, uid)
	run.night_index = 3
	var night: NightMapLogic = run.make_night_map()
	night.west_only = false
	_check(night.nearest_home("w_t9") == "castle", "이은 마을이 없으면 성까지 걸어서 (%d분)" % night.home_from("w_t9"))
	var said: Array[String] = []
	night.message.connect(func(text: String) -> void: said.append(text))
	night._open_base("w_t7")
	_check(night.nearest_home("w_t9") == "w_t7" and "".join(said).begins_with("성의 꺼진 포탈에 불이"), "이은 그 밤부터 그 마을로 귀환 (%s)" % "".join(said))
	said.clear()
	night._open_base("w_t14")
	_check(not "".join(said).contains("꺼진 포탈"), "둘째 마을부터는 짧은 글")
	night.site = "w_t7"
	night.go_home()
	run.end_night_map(night)
	_check(t.gate_lit and t.home_name(_gates(run)[0]) == "불안정한 포탈" and run.portal_level() == 1, "다음 날 켜져 있음")
	_check(run.deploy_options().any(func(o: Dictionary) -> bool: return o.id == "w_t7"), "다음 밤부터 그 마을에서 출발")
	_check(run.quests.sub_done("c1p"), "메인 단계 「꺼진 포탈 잇기」 끝")
	_check(not t.blueprints.has("portal"), "짓는 목록에 포탈 설계도가 안 생김")

	_link()

	var saved: Dictionary = JSON.parse_string(JSON.stringify(run.to_dict()))
	var back: RunState = RunState.from_dict(load("res://data/run/stage1_field.tres"), saved)
	_check(_gates(back).size() == 1 and back.territory.gate_lit and back.territory.old_gate, "저장 → 불러오기: 한 채, 켜진 채")
	for list: Array in [saved.territory.buildings]:
		for b: Dictionary in list.duplicate():
			if b.id == "portal":
				list.erase(b)
	var old: RunState = RunState.from_dict(load("res://data/run/stage1_field.tres"), saved)
	_check(_gates(old).size() == 1 and old.territory.gate_lit, "포탈이 없던 옛 저장: 세워지고, 연 마을이 있으니 켜짐")
	var full: Dictionary = JSON.parse_string(JSON.stringify(run.to_dict()))
	full.territory.buildings = full.territory.buildings.filter(func(b: Dictionary) -> bool: return b.id != "portal")
	full.territory.buildings.append({"uid": 9001, "id": "house", "x": 60, "y": 31, "days_left": 0, "assigned": "", "level": 1})
	var moved: RunState = RunState.from_dict(load("res://data/run/stage1_field.tres"), full)
	_check(_gates(moved).size() == 1 and not Rect2i(_gates(moved)[0].pos, Vector2i(6, 6)).intersects(Rect2i(60, 31, 4, 4)), "그 자리에 집이 있으면 옆 빈 자리로 %s" % _gates(moved)[0].pos)


## 부서진 채로는 못 이음 → 고치기 (돌 20 · 공사 줄) → 꺼진 포탈
func _repair(run: RunState, uid: int) -> void:
	var t: TerritoryLogic = run.territory
	run.night_index = 3
	var n: NightMapLogic = run.make_night_map()
	n.west_only = false
	n.site = "w_t7"
	n.pins["w_t7"] = n._make_pin("abduct", "w_t7", [])
	_check(not n.can_link("w_t7") and not n.link_base("w_t7") and n.gate_broken_here("w_t7") and not n.take_link_reminder("w_t7"), "부서져 있으면 마을에서 못 잇고, 나갈 때 알림도 없음")
	_check(n.pin_options().any(func(o: Dictionary) -> bool: return o.id == "base_info" and String(o.label).contains("성의 포탈부터")), "까닭을 알려 줌")
	n.site = "w_t14"
	n.pins["w_t14"] = n._make_pin("base", "w_t14", [])
	n._deed_base("w_t14")
	_check(not n.can_link("w_t14") and n.pin_options()[0].id == "base_info", "작은 마을 일을 먼저 풀어도 고칠 때까지 기다림")
	var saved: Dictionary = JSON.parse_string(JSON.stringify(run.to_dict()))
	var back: RunState = RunState.from_dict(load("res://data/run/stage1_field.tres"), saved)
	_check(bool(back.territory.gate_building().get("broken", false)) and not back.territory.gate_whole(), "부서진 채 저장 → 불러오기")
	t.gate.opening = true
	_check(not t.repair_gate(), "서장 동안엔 못 고침")
	t.gate.opening = false
	t.stone = 25
	_check(t.repair_gate() and t.stone == 5 and t.is_build_site(t.by_uid(uid)) and not t.gate_whole() and t.home_name(t.by_uid(uid)) == "꺼진 포탈", "고치기: 돌 20을 내고 공사 줄에 섬 (돌 %d)" % t.stone)
	_check(not t.repair_gate() and not t.demolish(uid), "고치는 중엔 또 못 누르고 취소도 안 됨")
	var mid: RunState = RunState.from_dict(load("res://data/run/stage1_field.tres"), JSON.parse_string(JSON.stringify(run.to_dict())))
	_check(mid.territory.is_build_site(mid.territory.gate_building()) and not mid.territory.gate_whole(), "고치는 중 저장 → 불러오기")
	mid.field_flags["base_open:e_t7"] = true
	mid.sync_portal()
	_check(mid.territory.gate_whole() and mid.territory.gate_lit, "이야기가 거점을 먼저 열면 (방앗간 마을) 다 고쳐진 것으로")
	t.add_build_work(t.by_uid(uid), 500.0)
	_check(t.gate_whole() and "".join(t.events).contains("성의 포탈을 다 고쳤습니다") and run.quests.sub_done("c1r"), "다 고침 · 메인 단계 「부서진 포탈 고치기」 끝")
	_check(t.upgrade_block_reason(uid) == "밤에 마을과 먼저 이어야 함", "꺼져 있으면 못 올림")


## 눌러야 이어짐: 종족 마을 (일 없이도) · 작은 마을 (일을 푼 뒤) · 적대 · 점령 · 세바스 한 번
func _link() -> void:
	var run: RunState = _story()
	run.opening.skip()
	run.prologue = false
	run.territory.gate_building().erase("broken")
	run.night_index = 3
	var n: NightMapLogic = run.make_night_map()
	n.west_only = false
	n.site = "w_t7"
	n.pins["w_t7"] = n._make_pin("abduct", "w_t7", [])
	var v := VillageLogic.new(n, n.village_data("w_t7"))
	_check(not n.base_open("w_t7") and n.can_link("w_t7") and v.gate_state() == "ready", "늑대 부락: 닿아도 저절로는 안 이어짐, 누를 수 있음")
	n.village_favor_add("wolf_village", 5, "선물", true)
	v.play_result({}, 5, true)
	_check(not n.base_open("w_t7"), "선물 · 놀이를 해도 저절로는 안 이어짐")
	_check(n.take_link_reminder("w_t7") and not n.take_link_reminder("w_t7"), "안 잇고 나가면 한 번만 알림")
	n.flags["hostile:wolf_village"] = true
	_check(not n.can_link("w_t7") and not n.link_base("w_t7"), "적대 마을은 못 이음")
	n.flags.erase("hostile:wolf_village")
	n.flags["occupied:wolf_village"] = true
	_check(not n.base_open("w_t7") and n.can_link("w_t7"), "점령해도 눌러야 이어짐")
	var before: float = n.minutes
	_check(n.link_base("w_t7") and n.base_open("w_t7") and v.gate_state() == "open" and n.minutes == before and not n.can_link("w_t7"), "누르면 바로 이어짐 (0분)")
	for at: String in ["w_t14", "w_t20", "p_sw"]:
		n.site = at
		n.pins[at] = n._make_pin("base", at, [])
		_check(not n.can_link(at) and not n.link_base(at), "%s: 마을 일 전엔 못 이음" % at)
		n._deed_base(at)
		var ids: Array = n.pin_options().map(func(o: Dictionary) -> String: return o.id)
		_check(not n.base_open(at) and ids == ["link_portal", "pass"], "%s: 마을 일 뒤엔 포탈만 남음 %s" % [at, ids])
		n.act("link_portal")
		_check(n.base_open(at) and not n.flags.has("base_ready:" + at), "%s: 누르면 이어짐" % at)
	n._deed_base("e_t14")
	n.site = "castle"
	run.end_night_map(n)
	_check(run.make_night_map().can_link("e_t14"), "빛나는 채 두고 온 포탈은 다음 밤에도 누를 수 있음")
	var saved: Dictionary = JSON.parse_string(JSON.stringify(run.to_dict()))
	saved.field_flags.erase("base_open:w_t7")
	saved.territory.erase("old_gate")
	var old: RunState = RunState.from_dict(load("res://data/run/stage1_field.tres"), saved)
	_check(old.field_flags.has("base_open:w_t7"), "옛 저장: 점령한 마을은 이어진 채")
	var classic: NightMapLogic = _story(false).make_night_map()
	classic._deed_base("w_t14")
	_check(classic.base_open("w_t14") and not classic.can_link("w_t7"), "옛 이야기: 마을 일을 풀면 바로 열림")
