extends SceneTree
## 낮의 흐름: 세바스의 심부름 (둘 중 하나) · 3일 / 4일 서장 나눔 · 남작군 깃발이 걸어온 칸 · 승급 2단계까지 · 숨긴 연구 · 넘기기가 멈출 새 일.

var _fails: int = 0


func _init() -> void:
	_choice()
	_dawns()
	_walk()
	_stage.call_deferred()
	_end.call_deferred()


func _end() -> void:
	print("모두 통과" if _fails == 0 else "실패 %d" % _fails)
	quit(1 if _fails > 0 else 0)


func _check(ok: bool, what: String) -> void:
	print(("  ✔ " if ok else "  ✘ ") + what)
	_fails += int(not ok)


func _run_on(day: int) -> RunState:
	var run := RunState.new(load("res://data/run/stage1_field.tres"))
	run.start()
	run.prologue = false
	run.opening.skip()
	run.night_index = day - 2
	run.territory.day = day
	run.territory.minute = 330
	return run


func _choice() -> void:
	print("[둘 중 하나]")
	for day: int in [2, 3, 4, 5, 6, 8, 9, 10, 11, 12, 13]:
		var run: RunState = _run_on(day)
		var row: Dictionary = SebasErrand.open_row(run)
		_check(not row.is_empty() and String(row.a.say) != "" and String(row.b.title) != "", "%d일: %s / %s" % [day, row.get("a", {}).get("title", "?"), row.get("b", {}).get("title", "?")])
	_check(SebasErrand.open_row(_run_on(7)).is_empty() and SebasErrand.open_row(_run_on(1)).is_empty(), "1 · 7일은 없음")
	var d9: RunState = _run_on(9)
	var before: float = SebasErrand.soften(d9.field_flags, "s_t4")
	_check(not SebasErrand.pick(d9, "b").is_empty() and SebasErrand.open_row(d9).is_empty() and SebasErrand.pick(d9, "a").is_empty(), "하나를 시키면 끝")
	_check(before == 1.0 and SebasErrand.soften(d9.field_flags, "s_t4") < 1.0, "묘지 적 HP가 줆")
	_check(SebasErrand.site_note(d9.field_flags, "s_t4").contains("묘지 문지기") and SebasErrand.site_note(d9.field_flags, "w_t1") == "", "밤 지도의 그 핀에 한 줄 (%s)" % SebasErrand.site_note(d9.field_flags, "s_t4"))
	var quiet: RunState = _run_on(4)
	_check(SebasErrand.dusk(quiet).size() == 1 and SebasErrand.picked(quiet.field_flags, "d4") == "a" and SebasErrand.dusk(quiet).is_empty(), "말이 없으면 숨기는 쪽")
	var copy := RunState.from_dict(d9.plan, JSON.parse_string(JSON.stringify(d9.to_dict())))
	_check(SebasErrand.open_row(copy).is_empty(), "저장해도 그대로")


func _dawns() -> void:
	print("[다음 새벽]")
	var d4: RunState = _run_on(4)
	SebasErrand.pick(d4, "b")
	var sus: int = d4.territory.suspicion
	var said: Array[String] = SebasErrand.dawn(d4, 5)
	_check(d4.territory.suspicion > sus and said.size() == 2 and SebasErrand.dawn(d4, 5).is_empty(), "안 숨긴 것: 의심 %d → %d (한 번만)" % [sus, d4.territory.suspicion])
	var d5: RunState = _run_on(5)
	d5.territory.audit.take_refugees("all")
	SebasErrand.pick(d5, "b")
	var people: int = d5.territory.book.people.size()
	var gold: int = d5.territory.gold
	said = SebasErrand.dawn(d5, 6)
	_check(d5.territory.book.people.size() == people - 1 and d5.territory.gold == gold + 40 and not said[-1].contains("%s"), "수레를 털면 금화 40 · 피난민 하나가 끌려감 (%s)" % said[-1])
	var safe: RunState = _run_on(5)
	safe.territory.audit.take_refugees("all")
	SebasErrand.pick(safe, "a")
	people = safe.territory.book.people.size()
	SebasErrand.dawn(safe, 6)
	_check(safe.territory.book.people.size() == people, "발자국을 지우면 아무도 안 잃음")
	var d10: RunState = _run_on(10)
	d10.baron_front.baron_flag = {"k": 7, "base": 8, "day": 8}
	d10.field_flags["vanguard"] = "held"
	SebasErrand.pick(d10, "a")
	d10.baron_front._baron_dawn(11, false, [] as Array[String])
	_check(int(d10.baron_front.baron_flag.k) == 7, "다리 판자를 빼면 깃발이 멈춤 (%d)" % int(d10.baron_front.baron_flag.k))
	_check(SebasErrand.tomorrow(_run_on(6)).contains("감찰관") and SebasErrand.tomorrow(_run_on(11)) == "", "「내일」 한 줄 · 바르그 전엔 저녁 예고 없음")


func _walk() -> void:
	print("[깃발과 결전]")
	var foes: Callable = func(walk: int) -> int:
		return Array(BaronPlan.finale_battles({BaronPlan.WALK_KEY: walk})).reduce(func(n: int, line: Variant) -> int: return n + String(line).split("|").size(), 0)
	_check(foes.call(0) == 7 and foes.call(1) == 8 and foes.call(2) == 9 and foes.call(4) == 10, "걸어온 칸 0 · 1 · 2 · 4 → 결전 적 7 · 8 · 9 · 10")
	_check(Array(BaronPlan.finale_battles({})).size() == 3 and String(BaronPlan.finale_battles({})[0]).split("|").size() == 3, "옛 저장은 그대로")


func _stage() -> void:
	print("[승급 · 서장]")
	var run: RunState = _run_on(8)
	_check(int(run.territory.stage_up_cost().residents) == 12 and run.territory.lord_meal() == 3, "2단계 = 영지민 12")
	run.territory.stage = 2
	_check(run.territory.stage_up_cost().is_empty() and run.territory.lord_meal() == 4, "3단계는 없음 · 식사 4")
	run.last_night = {"gained": {}}
	_check(_card().loot_use(run).is_empty(), "빈손이면 짐 줄 없음")
	run.territory.research.open = true
	var key: String = ""
	var cost: Dictionary = {}
	for id: String in ResearchLogic.order():
		if run.territory.research.available(id):
			for k: String in ResearchLogic.data(id).cost:
				if not k in ["wood", "stone", "gold"]:
					key = k
					cost = ResearchLogic.data(id).cost
	if key == "":
		run.territory.research.done["woodwork"] = true
		for id: String in ResearchLogic.order():
			if run.territory.research.available(id):
				for k: String in ResearchLogic.data(id).cost:
					if not k in ["wood", "stone", "gold"]:
						key = k
						cost = ResearchLogic.data(id).cost
	for k: String in cost:
		run.territory.gain(k, 60)
	run.last_night = {"gained": {key: 3}}
	_check(_card().loot_use(run).get("kind", "") == "research", "밤에 얻은 %s → 낮 할 일 (%s)" % [key, _card().loot_use(run)])
	var seen: Dictionary = {"wait": 1, "bet": 1}
	var card_script: GDScript = load("res://scripts/territory/todo_card.gd")  # 전역 상태를 쓰는 화면 스크립트라 실행 중에 읽음
	_check(card_script.new_thing(seen, {"wait": 2}) and card_script.new_thing(seen, {"bread": 1}) and not card_script.new_thing(seen, {"wait": 0}), "넘기기는 새 일에서만 멈춤")


## 전역 상태를 쓰는 화면 스크립트라 실행 중에 읽음 (이름으로 부르면 테스트가 먼저 컴파일되다 멈춤)
func _card() -> GDScript:
	return load("res://scripts/territory/todo_card.gd")
