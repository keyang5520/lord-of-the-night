extends SceneTree
## 낮의 흐름: 세바스의 심부름 (둘 중 하나) · 3일 / 4일 서장 나눔 · 남작군 깃발이 걸어온 칸 · 승급 2단계까지 · 숨긴 연구 · 넘기기가 멈출 새 일.

var _fails: int = 0
var _kept: ErrandTable


func _init() -> void:
	_choice()
	_dawns()
	_walk()
	_later_act.call_deferred()
	_fear.call_deferred()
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
	_check([5, 6, 8, 9, 10].all(func(day: int) -> bool: return SebasErrand.open_row(_run_on(day)).is_empty()), "문 앞에 사람이 오는 날 (5 · 6 · 8 · 9 · 10일)은 심부름을 쉼")
	_kept = ErrandEffects.table()
	_kept.off = PackedStringArray()  # 쉬는 심부름의 규칙도 그대로 봄 (2막)
	for day: int in [2, 3, 4, 5, 6, 8, 9, 10, 11, 12, 13]:
		var run: RunState = _run_on(day)
		var row: Dictionary = SebasErrand.open_row(run)
		_check(not row.is_empty() and String(row.a.say) != "" and String(row.b.title) != "", "%d일: %s / %s" % [day, row.get("a", {}).get("title", "?"), row.get("b", {}).get("title", "?")])
	_check(SebasErrand.open_row(_run_on(7)).is_empty() and SebasErrand.open_row(_run_on(1)).is_empty(), "1 · 7일은 없음")
	var d9: RunState = _run_on(9)
	var before: int = ErrandEffects.drops(d9.field_flags, "s_t4")
	_check(not SebasErrand.pick(d9, "b").is_empty() and SebasErrand.open_row(d9).is_empty() and SebasErrand.pick(d9, "a").is_empty(), "하나를 시키면 끝")
	_check(before == 0 and ErrandEffects.drops(d9.field_flags, "s_t4") == 1 and ErrandEffects.drop_from(["baron", "crossbowman"] as Array[String], 2) == (["baron"] as Array[String]), "묘지에서 적 하나가 빠짐 · 두목은 안 빠짐")
	_check(ErrandEffects.site_note(d9.field_flags, "s_t4").contains("묘지 문지기") and ErrandEffects.site_note(d9.field_flags, "w_t1") == "", "밤 지도의 그 핀에 한 줄 (%s)" % ErrandEffects.site_note(d9.field_flags, "s_t4"))
	var quiet: RunState = _run_on(4)
	_check(SebasErrand.dusk(quiet).size() == 1 and ErrandEffects.picked(quiet.field_flags, "d4") == "a" and SebasErrand.dusk(quiet).is_empty(), "말이 없으면 숨기는 쪽")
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
	d10.baron_front.baron_dawn(11, false, [] as Array[String])
	_check(int(d10.baron_front.baron_flag.k) == 7, "다리 판자를 빼면 깃발이 멈춤 (%d)" % int(d10.baron_front.baron_flag.k))
	_check(SebasErrand.tomorrow(_run_on(6)).contains("감찰관") and SebasErrand.tomorrow(_run_on(11)) == "", "「내일」 한 줄 · 바르그 전엔 저녁 예고 없음")


func _village() -> void:
	print("[마을]")
	var run: RunState = _run_on(9)
	var t: TerritoryLogic = run.territory
	for v: int in [10, 40, 70, 95]:
		t.suspicion = v
		_check(int(t.secret.band_effect("shut", 0)) == {10: 1, 40: 1, 70: 3, 95: 3}[v], "의심 %d → 하루 %d명 겁에 질림" % [v, t.secret.band_effect("shut", 0)])
	t.book.people.clear()
	t.day = 10
	var lines: Array[String] = []
	t._refill_village(lines)
	_check(t.book.people.size() == 2 and lines.size() == 1, "마을이 비면 세바스가 둘을 데려옴")
	t.gold = 500
	var blood: int = t.blood
	_check(BaronPlan.open_vault(run, "blood") != "" and t.blood == blood + 40 and t.gold == 100 and BaronPlan.open_vault(run, "bribe") == "", "금고: 금화 400 → 피 40 (하나만)")


## 2막으로 미룬 연구와 건물: 1막 화면에 안 보이고, 그 재료 대신 쓸 곳이 있는 것이 나옴. 이미 끝낸 저장은 그대로
func _later_act() -> void:
	print("[2막으로 미룬 연구 · 건물]")
	var run: RunState = _run_on(8)
	root.get_node("GameState").run = run  # 숨김은 하고 있는 판이 있을 때만
	var t: TerritoryLogic = run.territory
	t.stage = 2
	var seen: Array = ResearchLogic.order().filter(func(id: String) -> bool: return not ResearchLogic.put_off(id))
	var hours: int = seen.reduce(func(n: int, id: String) -> int: return n + ResearchLogic.data(id).hours, 0)
	_check(seen.size() == 38 and hours == 289, "1막 연구 %d칸 · %d시간" % [seen.size(), hours])
	var swap: Dictionary = t.rules.act1_swap
	_check(seen.all(func(id: String) -> bool: return not ResearchLogic.data(id).cost.keys().any(func(k: String) -> bool: return swap.has(k))), "남은 연구는 미룬 재료를 안 씀")
	_check(seen.all(func(id: String) -> bool: return ResearchLogic.data(id).parents.is_empty() or Array(ResearchLogic.data(id).parents).any(func(p: String) -> bool: return seen.has(p))), "앞 연구가 끊긴 칸 없음")
	_check(not TerritoryLogic.buildable_list(3).any(func(d: BuildingData) -> bool: return t.rules.act1_hidden_buildings.has(d.id)), "미룬 건물은 짓기 목록에 없음")
	_check(BuildingLevels.top_level(t, {"id": "house", "level": 1}) == 2 and BuildingLevels.top_level(t, {"id": "hovel", "level": 1}) == 3, "오두막은 1막에 2단계 · 움막은 3단계까지")
	t.research.done["fine_home"] = true
	_check(BuildingLevels.top_level(t, {"id": "house", "level": 1}) == 3 and t.research.shown("fine_home"), "이미 연구한 저장은 그대로 3단계")
	t.research.done["smelting"] = true
	_check(t.research.upgrade_open("steel_weapons") and not t.research.done.has("steel_forge"), "강철 무기는 제련이 엶")
	root.get_node("GameState").run = null
	_check(ActGoods.deep({"moon_herb": 3, "beast_sinew": 1}) == {"beast_sinew": 4} and ActGoods.text("west:moon_herb:2") == "west:beast_sinew:2", "미룬 재료는 쓸 곳이 있는 재료로")


## 공포: 이득도 대가도 영지민에게서 · 의심과 함께 커짐. 상점의 되풀이 상품
func _fear() -> void:
	print("[공포 · 상점]")
	var run: RunState = _run_on(8)
	root.get_node("GameState").run = run
	var t: TerritoryLogic = run.territory
	t.book.people.clear()
	for i in 10:
		var p: Dictionary = t.book.add(t.book.make("migrant"))
		p.work = 1
	t.rule_scale = -20
	t.suspicion = 0
	_check(RulePath.of(t) == "fear" and is_equal_approx(RulePath.eff(t), 0.15) and t.works_late(), "저울 −20부터 공포: 효율 +15% · 늦게까지")
	_check(int(BuildingLevels.stage_up_cost(t).residents) == 8 and int(BuildingLevels.stage_up_cost(t).blood) == 24 + 12, "사람이 10명이면 모자란 둘만큼 피를 더 냄")
	t.blood = 0
	RulePath.dawn(run.territory, run.field_flags)
	_check(t.blood == 6 and t.suspicion == 2, "새벽마다 피 %d · 의심 %d" % [t.blood, t.suspicion])
	t.suspicion = 45
	_check(is_equal_approx(RulePath.eff(t), 0.25) and int(t.rules.fear_blood[RulePath.band(t)]) == 7, "의심 40부터 더 크게")
	t.rule_scale = 40
	_check(RulePath.eff(t) == 0.0 and RulePath.line(t).begins_with("자애"), "자애는 그대로")
	run.awakening = 1
	t.stage = 2
	_check(t.lord_meal() == 7 and RunState.awaken_top(run) == 2, "각성하면 더 마심 (하루 %d) · 1막 각성은 둘까지" % t.lord_meal())
	t.buildings.append({"uid": 9950, "id": "shop", "pos": Vector2i(0, 0), "days_left": 0, "level": 1, "assigned": ""})
	t.gold = 1000
	var deal := func(id: String) -> Dictionary:
		for e: Dictionary in t.shop.buy_entries():
			if String(e.id) == id:
				return e
		return {}
	t.shop.buy(deal.call("deal_blood"))
	t.shop.buy(deal.call("deal_hired"))
	_check(t.shop.deal_price("deal_blood") == 150 and run.has_hired() and t.shop.buy_block(deal.call("deal_blood")) != "", "피 한 통은 하루 하나 · 다음 값 150 · 용병은 오늘 밤")
	t.shop.reset_deals()
	_check(t.shop.deal_price("deal_blood") == 100, "결전에서 지면 첫 값으로")
	root.get_node("GameState").run = null


func _walk() -> void:
	print("[깃발과 결전]")
	var foes: Callable = func(walk: int) -> int:
		return Array(FinalePlan.finale_battles({FinalePlan.WALK_KEY: walk})).reduce(func(n: int, line: Variant) -> int: return n + String(line).split("|").size(), 0)
	_check(foes.call(0) == 20 and foes.call(1) == 21 and foes.call(2) == 22 and foes.call(6) == 23, "걸어온 칸 0 · 1 · 2 · 6 → 결전 적 20 · 21 · 22 · 23")
	_check(Array(FinalePlan.finale_battles({})).size() == 3 and String(FinalePlan.finale_battles({})[0]).split("|").size() == 8, "옛 저장은 그대로")


func _stage() -> void:
	print("[승급 · 서장]")
	var run: RunState = _run_on(8)
	_check(int(BuildingLevels.stage_up_cost(run.territory).residents) == 12 and run.territory.lord_meal() == 3, "2단계 = 영지민 12")
	run.territory.stage = 2
	_check(BuildingLevels.stage_up_cost(run.territory).is_empty() and run.territory.lord_meal() == 5, "3단계는 없음 · 식사 5")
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
