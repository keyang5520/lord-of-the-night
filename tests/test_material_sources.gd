extends "res://tests/support/nightmap_test.gd"
## 재료의 공급처 (resources.md 2-4): 비용에 나오는 모든 재료에 얻는 곳이 있고, 밤에 얻는다고 적은 것은 지도에도 자리가 있음


func _tests() -> void:
	_run("비용에 쓰는 재료마다 공급처가 있음", _test_every_cost)
	_run("밤 재료는 다 밝힌 지도에 얻는 칸이 있음", _test_night_places)
	_run("건물이 있는지 · 없는지를 같이 알림", _test_building_state)


## {재료: 어디에 쓰는지 하나}. later = 2막으로 미룬 것까지
func _costs(later: bool) -> Dictionary:
	var r: TerritoryRules = load("res://data/territory/rules.tres")
	var used: Dictionary = {}
	var add: Callable = func(cost: Dictionary, why: String) -> void:
		for key: String in cost:
			if int(cost[key]) > 0:
				used.get_or_add(key, why)
	for d: ResearchData in _all("research"):
		if later or not (d.act > 1 or ResearchLogic.put_off(d.id)):
			add.call(d.cost, "연구 " + d.display_name)
	for d: BuildingData in _all("buildings"):
		if not later and TerritoryLogic.build_hidden(d.id):
			continue
		add.call(d.cost(), "건물 " + d.display_name)
		for i in d.upgrade_items.size():
			add.call(d.upgrade_items[i], "%s %d레벨" % [d.display_name, i + 2])
	for d: EquipmentData in _all("equipment"):
		if d.source == "smithy" and (later or d.tier <= 2):  # 드워프강 (3)은 드워프식 용광로 · 명품 장인이 있어야 (2막)
			add.call(d.cost_materials, "장비 " + d.display_name)
	for d: ExclusiveData in _all("exclusives"):
		add.call(d.cost, "전용 " + d.display_name)
	for q: QuestData in _all("quests"):
		if q.kind == "fetch":
			add.call(q.need, "의뢰 " + q.title)
		for road: String in [q.easy, q.hard]:
			if road.begins_with("fetch:"):
				add.call({road.get_slice(":", 1): 1}, "영입 " + q.title)
	for id: String in r.upgrade_costs:
		for cost: Dictionary in r.upgrade_costs[id]:
			add.call(cost, "업그레이드 " + id)
	for i in r.stage_up.size():
		if later or i + 2 <= r.act1_last_stage:
			add.call(r.stage_up[i], "승급")
	for id: String in r.produce_input:
		if later or not TerritoryLogic.build_hidden(id):
			add.call(r.produce_input[id], "가공 " + id)
	for recipe: Dictionary in r.recipes:
		add.call(recipe.input, "요리 " + String(recipe.name))
	add.call(r.gate_repair_cost, "포탈")
	add.call({"temper_stone": 1, "gold": 1}, "강화")
	if later:
		add.call(TerritoryLogic.LANTERN_COST, "마석 등불")
		for id: String in r.element_costs:
			add.call({String(r.element_costs[id]).get_slice(":", 0): 1}, "속성 " + id)
	return used


func _all(dir: String) -> Array:
	return Array(DirAccess.get_files_at("res://data/%s/" % dir)).filter(func(f: String) -> bool: return f.trim_suffix(".remap").ends_with(".tres")).map(
		func(f: String) -> Resource: return load("res://data/%s/%s" % [dir, f.trim_suffix(".remap")]))


func _test_every_cost() -> void:
	var all: Dictionary = _costs(true)
	var none: Array = all.keys().filter(func(key: String) -> bool: return MaterialSources.of(key).is_empty())
	_check(all.size() >= 25 and none.is_empty(), "2막까지 재료 %d가지에 모두 공급처 %s" % [all.size(), none.map(func(k: String) -> String: return "%s ← %s" % [k, all[k]])])
	# 1막: 2막으로 미룬 재료 · 건물 말고 정말 얻는 길이 하나는 있어야
	ActGoods.off = false
	var t := TerritoryLogic.new(load("res://data/territory/home_walled.tres"), load("res://data/territory/rules.tres"))
	var now: Dictionary = _costs(false)
	var stuck: Array = now.keys().filter(func(key: String) -> bool: return MaterialSources.later_act(key) or MaterialSources.lines(t, key).is_empty())
	_check(stuck.is_empty(), "1막 재료 %d가지를 1막에서 얻을 수 있음 %s" % [now.size(), stuck.map(func(k: String) -> String: return "%s ← %s" % [k, now[k]])])


func _test_night_places() -> void:
	ActGoods.off = false
	var night: NightMapLogic = _night(20)
	night.no_fog = true
	for realm: String in ["west", "east", "south", "north"]:
		for i in 3:
			night.flags["clue:%s:%d" % [realm, i + 1]] = true
	night.pins_maker.place_known_pins()
	var used: Dictionary = _costs(false)
	var empty: Array = used.keys().filter(func(key: String) -> bool:
		return MaterialSources.from_night(key) and not MaterialSources.OTHER_TITLES.has(key) and not ["wood", "stone", "plank", "gold", "blood", "temper_stone", "steel"].has(key) and night.material_sites(key).is_empty())
	_check(empty.is_empty(), "지도에 자리가 없는 밤 재료: %s" % [empty])


func _test_building_state() -> void:
	ActGoods.off = false
	var t := TerritoryLogic.new(load("res://data/territory/home_walled.tres"), load("res://data/territory/rules.tres"))
	var text: String = str(MaterialSources.lines(t, "plank"))
	_check(text.contains("제재소") and text.contains("\"밤\""), "판자: 제재소 · 밤 (%s)" % text)
	t.buildings.append({"uid": 9001, "id": "sawmill", "pos": Vector2i(4, 4), "days_left": 0, "level": 1, "upgrading": false, "assigned": ""})
	_check(MaterialSources.lines(t, "plank")[0] == ["낮", "제재소: 나무 2로 하나를 만듦", true], "지었으면 까닭 없이 (%s)" % [MaterialSources.lines(t, "plank")[0]])
	_check(MaterialSources.lines(t, "moon_herb") == [["", "지금은 구할 수 없는 재료예요", false]], "2막 재료")
