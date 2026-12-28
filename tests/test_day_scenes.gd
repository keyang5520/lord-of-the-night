extends SceneTree
## 낮 사건 셋 (C-309): 일 내기 · 밤마다 줄어드는 빵 · 동료의 낮 · 저장 · 무작위 사건 창이 새 이야기에서 안 뜸.
##   Godot --headless --path . --script res://tests/test_day_scenes.gd

var _fails: int = 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	_bet()
	_bread()
	_mate()
	_windows()
	print("FAIL %d" % _fails if _fails > 0 else "ALL OK")
	quit(1 if _fails > 0 else 0)


func _check(ok: bool, text: String) -> void:
	print(("  ok   " if ok else "  FAIL ") + text)
	if not ok:
		_fails += 1


## 6일 아침 테스트 영지를 새 이야기 살림으로
func _land(day: int) -> RunState:
	var gs: Node = root.get_node("GameState")
	gs.start_test_run("res://data/run/test_mid_day6.json")
	var run: RunState = gs.run
	var t: TerritoryLogic = run.territory
	t.realm_money = true
	t.day = day
	t.rng.seed = 5
	t.day_scenes.rng.seed = 5
	t.kitchen.add_dish(0, "bread", 30)
	_saved = {}
	return run


## 테스트 런 없이 영지만: 처음 한 번 만든 것을 저장본으로 다시 만듦 (빠르게)
var _saved: Dictionary = {}


func _copy(day: int) -> TerritoryLogic:
	if _saved.is_empty():
		var first: TerritoryLogic = _land(day).territory
		_map = first.map
		_rules = first.rules
		_saved = JSON.parse_string(JSON.stringify(first.to_dict()))
	var t: TerritoryLogic = TerritoryLogic.from_dict(_map, _rules, _saved)
	t.day = day
	t.rng.seed = 5
	t.day_scenes.rng.seed = 5
	return t


var _map: TerritoryMapData
var _rules: TerritoryRules


func _two_workers(t: TerritoryLogic) -> Dictionary:
	for b: Dictionary in t.buildings:
		if b.id == "lumber_yard" and int(b.days_left) == 0:
			for p: Dictionary in t.book.people:
				if t.book.free_seats(b) > 0 and int(p.get("work_pref", 0)) != int(b.uid):
					t.book.seat_by_hand(p, int(b.uid))
			t.book.assign_jobs()
			return b
	return {}


func _bet() -> void:
	print("[일 내기]")
	var t: TerritoryLogic = _land(6).territory
	var d: DayScenes = t.day_scenes
	_two_workers(t)
	t.work_until(119)
	_check(d.bet.is_empty(), "08:00 전에는 없음")
	t.work_until(130)
	_check(d.bet_running(), "08:00에 두 사람이 겨루기 시작")
	if not d.bet_running():
		return
	var a: int = int(d.bet.a)
	_check(d.snack_block(a) != "", "걸기 전에는 새참을 못 줌")
	_check(d.pick(a) != "" and int(d.bet.pick) == a and d.pick_block(int(d.bet.b)) != "", "한 사람에게만 걸 수 있음")
	var food: int = t.kitchen.total()
	var before: float = d.pace(a, int(d.bet.uid))
	d.snack(a)
	_check(d.pace(a, int(d.bet.uid)) > before and (food < 1 or t.kitchen.total() == food - 1), "새참: 음식 1, 더 빨라짐 (%d → %d)" % [food, t.kitchen.total()])
	t.work_until(300)
	var copy: TerritoryLogic = _reload(t)
	_check(absf(float(copy.day_scenes.bet.sa) - float(d.bet.sa)) < 0.001 and int(copy.day_scenes.bet.pick) == a and copy.day_scenes.bet.size() == d.bet.size(), "저장해도 그대로")
	d.bet.sa = float(d.bet.sb) + 50.0  # 건 쪽이 이긴 것으로
	var p: Dictionary = t.book.by_id(a)
	var skill: String = ResidentBook.SKILL_FOR[String(t.by_uid(int(d.bet.uid)).id)]
	var star: int = maxi(int(p.skills.get(skill, 0)), 1)
	print("  점수 %.2f · %.2f" % [d.bet.sa - 50.0, d.bet.sb])
	_check(float(d.bet.sb) > 0.5, "일한 만큼 점수가 쌓임")
	t.work_until(605)
	_check(bool(d.bet.done) and int(d.bet.won) == a and p.friends.has(int(d.bet.b)), "16:00에 끝나고 둘은 친구")
	_check(int(p.skills.get(skill, 0)) == (star if p.skills.has(skill) else 0) and p.memories.any(func(m: Dictionary) -> bool: return String(m.key) == "bet_won" and int(m.value) == t.rules.bet_mood * 2 and int(m.days) == 3), "이긴 사람: ★은 그대로 (★%d) · 기분 「영주님이 나를 믿어 주셨다」 (C-330)" % star)


func _reload(t: TerritoryLogic) -> TerritoryLogic:
	var json: Dictionary = JSON.parse_string(JSON.stringify(t.to_dict()))
	return TerritoryLogic.from_dict(t.map, t.rules, json)


func _bread() -> void:
	print("[줄어드는 빵]")
	for guarded: bool in [false, true]:
		var t: TerritoryLogic = _copy(5)
		var d: DayScenes = t.day_scenes
		var food: int = t.kitchen.total()
		var lines: Array[String] = []
		d._bread_morning(lines)
		_check(not d.bread.is_empty(), "식당 앞에 발자국 (음식 %d → %d) %s" % [food, t.kitchen.total(), lines])
		if d.bread.is_empty():
			return
		_check(food - t.kitchen.total() in [2, 3], "음식이 두셋 없어짐")
		_check(_reload(t).day_scenes.bread == d.bread, "저장해도 발자국이 그대로")
		var people: int = t.book.people.size()
		if guarded:
			d.set_guard()
			var p: Dictionary = t.book.by_id(int(d.bread.guard))
			var tired: int = int(p.fatigue)
			d._bread_morning(lines)
			_check(bool(d.bread.found) and int(p.fatigue) == mini(tired + 25, 100), "밤에 지키면 새벽에 꼭 잡고 그 사람은 지침")
			var sus: int = t.suspicion
			d.answer(false)
			_check(t.suspicion <= sus and t.book.people.size() == people and d.bread.is_empty() and d.bread_done == 1, "빵을 쥐여 보냄: 의심 %d → %d" % [sus, t.suspicion])
		else:
			var first: int = d.trail_cells().size()
			d.follow()
			_check(d.trail_cells().size() > first, "끝을 살펴보면 더 이어짐 (%d칸 → %d칸)" % [first, d.trail_cells().size()])
			d.follow()
			d.follow()
			_check(bool(d.bread.found) and t.logistics.walkable(d.hider_cell()), "세 번 만에 찾음")
			d.answer(true)
			_check(t.book.people.size() == people + 1 and t.book.people[-1].name == "레니", "받아 주면 영지민 +1")
	var t2: TerritoryLogic = _copy(5)
	var lines2: Array[String] = []
	for i in 4:
		t2.day_scenes._bread_morning(lines2)
	_check(t2.day_scenes.bread.is_empty() and t2.day_scenes.bread_done == 1, "사흘 밤 두면 스스로 떠남")


func _mate() -> void:
	print("[동료의 낮]")
	var run: RunState = _land(6)
	var t: TerritoryLogic = run.territory
	var d: DayScenes = t.day_scenes
	run.sync_duties()
	for h: Dictionary in run.hunter_list:
		d.note_fought([h.id])
	d._mate_morning()
	_check(not d.mate.is_empty(), "어젯밤 싸운 동료 하나 %s" % [d.mate])
	if d.mate.is_empty():
		return
	_check(t.logistics.hunter_spot(run.hunter(String(d.mate.id))) == t.logistics.door(int(d.mate.uid)), "그 건물로 감")
	_check(d.encore_id() == "", "아직 안 고르면 밤에 아무것도 없음")
	var p: Dictionary = d.helpers()[0]
	var b: Dictionary = t.by_uid(int(d.mate.uid))
	var eff: float = t.efficiency(b)
	d.join(int(p.id))
	_check(t.is_build_site(b) or absf(t.efficiency(b) - eff - 0.25) < 0.001 or eff == 0.0, "그 건물 +25%% (%.2f → %.2f)" % [eff, t.efficiency(b)])
	_check(d.encore_id() == String(d.mate.id) and _reload(t).day_scenes.mate == d.mate, "오늘 밤 재주 한 번 더 · 저장")
	var enc := EncounterData.new()  # 밤 전투: 재주를 처음 쓴 뒤 한 번 더
	enc.dark_kind = "night"
	enc.party = [UnitData.new()] as Array[UnitData]
	enc.enemies = [load("res://data/units/alchemist.tres")] as Array[UnitData]
	var logic: DarkBattleLogic = DarkBattleLogic.from_encounter(enc)
	var ally: DarkUnit = logic.stage_units.filter(func(u: DarkUnit) -> bool: return u.is_ally())[0]
	ally.encore = true
	ally.talent = "trap"
	ally.traps_left = 0
	ally.talent_cd = 9.0
	logic._encore(ally)
	_check(ally.talent_cd == 0.0 and ally.traps_left == 1 and not ally.encore, "재주를 쓴 직후 한 번만 대기 없음")
	ally.talent_cd = 9.0
	logic._encore(ally)
	_check(ally.talent_cd == 9.0, "두 번은 아님")


func _windows() -> void:
	print("[무작위 사건 창]")
	var hits: Array[int] = [0, 0]
	for k in 2:
		var t: TerritoryLogic = _copy(6)
		t.realm_money = k == 0
		t.suspicion = 60
		for i in 30:
			t.secret.event = {}
			t.band_events.event = {}
			t.band_events.last_day.clear()
			t.secret.morning([] as Array[String])
			if not t.secret.event.is_empty() or not t.band_events.event.is_empty():
				hits[k] += 1
	_check(hits[0] == 0 and hits[1] > 0, "새 이야기 %d번 · 옛 규칙 %d번 (30일)" % hits)
