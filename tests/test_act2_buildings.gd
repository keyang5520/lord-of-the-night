extends SceneTree
## 2막의 건물 (Act2Plan.open_buildings): 땅을 얻으면 열림 → 지으면 변경 카드의 병사 · 연회 단추가 열림 · 저장.
## 실행: Godot 콘솔 exe --headless --path . --script res://tests/test_act2_buildings.gd

var _failures: int = 0


func _initialize() -> void:
	_go.call_deferred()


func _check(cond: bool, label: String) -> void:
	print("  %s %s" % ["ok  " if cond else "FAIL", label])
	if not cond:
		_failures += 1


func _act(run: RunState, realm: String, id: String) -> Dictionary:
	for a: Dictionary in Act2Plan.card_actions(run, realm):
		if String(a.id).begins_with(id):
			return a
	return {}


func _put(t: TerritoryLogic, id: String) -> void:
	t.buildings.append({"uid": t.next_uid, "id": id, "pos": Vector2i(0, 0), "days_left": 0, "assigned": "", "level": 1, "upgrading": false, "build_min": 0.0, "work_min": 0.0, "cost": {}})
	t.next_uid += 1


func _go() -> void:
	await process_frame
	var gs: GameStore = root.get_node("GameState")
	gs.start_act2_trial(false)
	var run: RunState = gs.run
	var t: TerritoryLogic = run.territory
	run.sync_unlocks()
	_check(not t.hides("military") and t.stage_ok(TerritoryLogic.building_data("military")) and t.build_lock("military") == "" and t.hides("stable") and t.hides("lord_hall"), "첫날은 군사시설만")
	for realm: String in ["west", "south"]:
		run.field_flags[Flags.ACT2_ROAD + realm] = Act2Plan.DARK
		run.field_flags[Flags.ACT2_LAMP + realm] = Act2Plan.STOLEN
		Act2Plan.choose(run.field_flags, realm, Act2Plan.OCCUPY)
	run.sync_unlocks()
	_check(not t.hides("stable") and t.build_lock("stable") == "" and not t.hides("lord_hall") and t.build_lock("lord_hall") == "" and t.hides("blast_furnace"), "서쪽 = 마구간 · 남쪽 = 연회장 · 북쪽은 아직")
	_check(t.amount_of("votive_wax") >= 3, "연회장의 봉헌 촛농도 같이 옴")
	var back: RunState = RunState.from_dict(run.plan, JSON.parse_string(JSON.stringify(run.to_dict())))
	_check(not back.territory.hides("stable") and back.sync_unlocks().is_empty(), "저장해도 열려 있고 두 번 안 열림")
	run.field_flags[Flags.ACT2_REVEAL] = "told"
	run.field_flags[Flags.ACT2_HELD] = 3
	run.field_flags[Flags.ACT2_TALE] = t.day - 2
	run.field_flags[Flags.ACT2_DAY19] = t.day - 3
	t.gain("gold", 300)
	_check(not bool(_act(run, "west", "soldiers").enabled) and not bool(_act(run, "west", "feast").enabled) and bool(_act(run, "west", "go:west").enabled), "건물이 없으면 병사 · 연회는 잠기고 직접 가기는 됨")
	_put(t, "military")
	_put(t, "lord_hall")
	_check(Act2Plan.card_act(run, "west", "post:west") != "" and Act2Plan.power(run, "west") == 2, "군사시설 → 병사를 보냄")
	_check(Act2Plan.card_act(run, "south", "feast") != "" and not bool(_act(run, "west", "go:west").enabled), "연회장 → 연회, 그 밤은 직접 못 감")
	print("실패 %d개" % _failures if _failures > 0 else "모두 통과")
	quit(1 if _failures > 0 else 0)
