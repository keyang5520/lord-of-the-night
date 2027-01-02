class_name TerritorySave
extends RefCounted
## 영지 저장 · 불러오기. TerritoryLogic의 공개 값만 읽고 씀 (저장 버전이 다른 파일은 GameStore가 안 엶)


static func write(t: TerritoryLogic) -> Dictionary:
	var list: Array = []
	for b in t.buildings:
		list.append({"uid": b.uid, "id": b.id, "x": b.pos.x, "y": b.pos.y, "days_left": b.days_left, "assigned": b.assigned,
			"level": b.get("level", 1), "upgrading": b.get("upgrading", false), "ruin": b.get("ruin", ""), "work_min": float(b.get("work_min", 0.0)),
			"cost": (b.get("cost", {}) as Dictionary).duplicate(), "order": int(b.get("order", 0)),
			"start": b.get("start", false), "off_day": int(b.get("off_day", -1))})
		if bool(b.get("broken", false)):  # 부서진 포탈 (C-335)
			list[-1]["broken"] = true
		if b.has("cooking"):
			list[-1]["cooking"] = (b.cooking as Dictionary).duplicate()
		if b.has("craft"):  # 가공 주문 (C-077)
			list[-1]["craft"] = (b.craft as Dictionary).duplicate()
		if b.has("target"):  # 식당 · 빵집 목표량 · 끈 메뉴 (C-130)
			list[-1]["target"] = b.target if b.target is String else int(b.target)  # 목표 단추 (C-307)는 글 그대로
		if float(b.get("hunt_left", 0.0)) > 0.0:  # 사냥막 진행 (C-242)
			list[-1]["hunt_left"] = float(b.hunt_left)
		if not (b.get("menu_off", []) as Array).is_empty():
			list[-1]["menu_off"] = (b.menu_off as Array).duplicate()
		if t.is_pending_site(b):  # 예비 현장: 아직 모자란 것 (C-081)
			list[-1]["need"] = (b.need as Dictionary).duplicate()
		if b.days_left > 0 or b.get("upgrading", false):
			list[-1]["build_min"] = t.build_minutes(b)
	return {
		"day": t.day, "stage": t.stage, "gold": t.gold, "food": t.food, "blood": t.blood, 
		"logistics": t.logistics.to_dict(), "minute": t.minute, "site_seq": t.site_seq, "evening_day": t.evening_day,
		"book": t.book.to_dict(), "castle": t.castle.to_dict(), "shop": t.shop.to_dict(), "dark_merchant": t.dark_merchant.to_dict(), "arrivals": t.arrivals.duplicate(true), "secret": t.secret.to_dict(), "gate": t.gate.to_dict(), "items": t.items.duplicate(),
		"map_id": t.map.id, "open_sides": t.map.open_sides.duplicate(), "forest_news": t.forest_news.duplicate(), "buildings": list, "cleared": t.cleared.keys(), "roads": t.roads.keys(), "road_kinds": ClearWork.road_kinds_saved(t), "fear_applied": t.fear_applied.keys(), "rule_scale": t.rule_scale, "scale_ledger": t.scale_ledger.duplicate(), "scale_from": t.scale_from, "curfew_scaled": t.curfew_scaled, "slept_day": t.slept_day, "bed_minute": t.bed_minute, "late_crew": t.late_crew.duplicate(), "night_sites": t.night_sites.duplicate(), "work_hours": t.work_hours, "sleep_now": [t.sleep_now_day, t.sleep_now_minute], "meal_line": t.meal_line, "holiday_day": t.holiday_day, "strong_kills": t.strong_kills, "gate_kills": t.gate_kills,
		"kitchen": t.kitchen.to_dict(), "suspicion": t.suspicion, "first_days": t.first_days, "companions_revealed": t.companions_revealed, "pick_sort": t.pick_sort, "guide": {"on": t.guide_on, "done": t.guide_done.duplicate()}, "lord_hunger_days": t.lord_hunger_days, "dusk_day": t.dusk_day, "checkups": {"today": t.checkups_today, "total": t.checkups_total, "light": t.checkups_light}, "hunger_event": t.hunger_event.duplicate(), "audit": t.audit.to_dict(), "reasons": t.reasons.to_dict(), "wages": t.wages.to_dict(), "life": t.life.to_dict(), "day_scenes": t.day_scenes.to_dict(), "first_day": {"roof": t.roof_wish, "late": t.late_done, "clear": t.first_clear_done, "speed": t.speed_hint_done}, "bush_ripe_day": t.bush_ripe_day.duplicate(), "blueprints": t.blueprints.duplicate(), "blueprint_mats": t.blueprint_mats.duplicate(), "masterwork_day": t.masterwork_day,
		"hunger_days": t.hunger_days, "next_uid": t.next_uid, "unlocks": t.unlocks.to_dict(), "research": t.research.to_dict(),
		"orders": t.orders.duplicate(true),
		"directive": t.directive, "directive_day": t.directive_day, "clears_today": t.clears_today, "clear_jobs": t.clear_jobs.map(func(j: Dictionary) -> Dictionary:
			return {"key": j.key, "cell": [j.cell.x, j.cell.y], "ruin": j.ruin, "kind": j.kind, "order": j.order, "min": j.min, "work_min": j.work_min}),
		"clear_tally": t.clear_tally.duplicate(),
		"plots": true, "one_clinic": true, "cleared_ruins": t.cleared_ruins.keys(), "ruin_searches": t.ruin_searches.duplicate(),
		"prev_amounts": t.prev_amounts.duplicate(), "day_delta": t.day_delta.duplicate(), "pinned": t.pinned.duplicate(), "hour": t.hour,
		"day_started": t.day_started, "today_snaps": t.today_snaps.duplicate(true), "yesterday_snaps": t.yesterday_snaps.duplicate(true),
		"day_report": t.day_report.duplicate(), "acc": t.day_acc.duplicate(), "got": t.day_got.duplicate(), 
		
		"veil_freebie_used": t.veil_freebie_used,
		"quests": t.quest_board.to_dict(),
	}


static func read(p_map: TerritoryMapData, p_rules: TerritoryRules, d: Dictionary) -> TerritoryLogic:
	var t := TerritoryLogic.new(p_map, p_rules)
	t.settling = true  # 불러오는 동안은 예비 현장 정산을 미룸 (C-116), 끝에 한 번
	if String(d.get("map_id", p_map.id)) != p_map.id:
		return t  # 다른 지도의 저장: 좌표가 안 맞아 영지는 새로 시작
	t.buildings.clear()  # _init이 놓은 시작 마을(C-021)은 버리고 저장된 건물로
	t.logistics.stock_of.clear()
	for key in ["day", "stage", "gold", "blood", "hunger_days", "next_uid", "hour", "site_seq"]:
		t.set(key, int(d.get(key, t.get(key))))
	ClearWork.open_sides(t, d.get("open_sides", []))  # 건물보다 먼저. 없는 옛 저장은 RunState가 채움 (HomeForest)
	t.forest_news.assign(d.get("forest_news", []))
	t.minute = int(d.get("minute", t.hour * 60))
	t.evening_day = int(d.get("evening_day", -1))  # 퇴근을 부른 날 (C-242): 저녁에 불러와도 퇴근길 손님이 집으로 돌아서지 않게
	t.book.load_dict(d.book)
	if not d.has("one_clinic") and not (d.get("buildings", []) as Array).any(func(b: Dictionary) -> bool: return String(b.id) == "hospital"):
		t.book.policy = "light"  # 병원이 없던 옛 저장: 방침은 처음 값부터
	t.castle.load_dict(d.get("castle", {}))
	t.shop.load_dict(d.get("shop", {}))
	t.dark_merchant.load_dict(d.get("dark_merchant", {}))
	for a in d.get("arrivals", []):
		t.arrivals.append(a)
	t.secret.load_dict(d.get("secret", {}))
	t.quest_board.load_dict(d.get("quests", {}))
	t.gate.load_dict(d.get("gate", {}))
	var deleted: Array[Dictionary] = []
	var clinic_back: Dictionary = {}
	for raw: Dictionary in d.get("buildings", []):
		var b: Dictionary = _old_hospital(raw, clinic_back) if String(raw.id) == "hospital" else raw
		if p_rules.deleted_buildings.has(String(b.id)):  # 데이터까지 지운 건물: 재료는 맨 끝에 돌려줌
			deleted.append(b)
			continue
		if TerritoryLogic.building_data(String(b.id)) == null:  # 없앤 건물은 빼고 읽음
			continue
		var cost: Dictionary = {}
		for res: String in _int_dict(b.get("cost", {})):
			cost[res] = int(b.cost[res])
		t.buildings.append({"uid": int(b.uid), "id": b.id, "pos": Vector2i(int(b.x), int(b.y)), "days_left": mini(int(b.days_left), 1), "assigned": b.assigned,
			"level": int(b.get("level", 1)), "upgrading": bool(b.get("upgrading", false)), "ruin": String(b.get("ruin", "")),
			"work_min": float(b.get("work_min", 0.0)),
			"cost": cost, "order": int(b.get("order", b.uid)), "start": bool(b.get("start", false)),
			"off_day": int(b.get("off_day", -1))})
		if b.has("build_min"):
			t.buildings[-1]["build_min"] = float(b.build_min)
		if bool(b.get("broken", false)):  # 부서진 포탈 (C-335)
			t.buildings[-1]["broken"] = true
		if b.has("cooking"):  # 식당 조리 중 (C-024)
			t.buildings[-1]["cooking"] = {"dish": String(b.cooking.dish), "left": float(b.cooking.left)}
		if b.has("target"):  # 식당 · 빵집 목표량 (C-130)
			t.buildings[-1]["target"] = b.target if b.target is String else int(b.target)
		if b.has("hunt_left"):  # 사냥막 진행 (C-242)
			t.buildings[-1]["hunt_left"] = float(b.hunt_left)
		if b.has("menu_off"):
			t.buildings[-1]["menu_off"] = Array(b.menu_off).map(func(x: Variant) -> String: return String(x))
		if b.has("craft") and t.rules.craft_order.has(String(b.id)) and not t.rules.keep_default.has(String(t.rules.produce_res.get(b.id, ""))):  # 가공 주문 (C-077)
			t.buildings[-1]["craft"] = {"mode": "loop" if String((b.craft as Dictionary).get("mode", "loop")) == "loop" else "count", "goal": int((b.craft as Dictionary).get("goal", 0)),
				"done": int((b.craft as Dictionary).get("done", 0)), "told": bool((b.craft as Dictionary).get("told", true))}
		if b.has("need"):  # 예비 현장 (C-081)
			var need: Dictionary = {}
			for res: String in _int_dict(b.need):
				if int(b.need[res]) > 0:
					need[res] = int(b.need[res])
			if not need.is_empty():
				t.buildings[-1]["need"] = need
	for key in d.get("cleared", []):
		t.cleared[String(key)] = true
	for key in d.get("roads", []):
		t.roads[String(key)] = "dirt"
	for key: String in d.get("road_kinds", {}):  # 나무길 · 돌길 (C-083), 없으면 흙길
		if t.roads.has(key):
			t.roads[key] = String(d.road_kinds[key])
	t.items.clear()
	for key: String in d.get("items", {}):
		t.items[key] = int(d.items[key])
	t.logistics.load_dict(d.logistics)
	for order: Dictionary in d.get("orders", []):
		t.orders.append({"id": order.id, "grade": int(order.grade), "at": int(order.get("at", 0)),
			"worked": int(order.get("worked", 0)), "eff": float(order.get("eff", 0.0)), "volk": int(order.get("volk", 0))})
	for key in d.get("fear_applied", []):
		t.fear_applied[int(key)] = true
	_read_rules(d, t)
	t.kitchen.load_dict(d.get("kitchen", {}))
	_read_story(d, t)
	_read_today(d, t)
	t.unlocks.load_dict(d.get("unlocks", {}))
	t.unlocks.baseline(t)
	t.research.load_dict(d.get("research", {}))
	t.research.settle_loaded(t, d.get("research", {}))
	t.castle.settle_loaded()  # 옛 저장의 장인 포로 → 영지민
	t.wages.load_dict(d.get("wages", {}))  # 금화 장부 (C-186)
	_settle_old_plots(d, t)
	_take_away_removed(t)
	for b in deleted:
		var back: Dictionary = _spent_on(b, p_rules.deleted_buildings[String(b.id)])
		for res: String in back:
			t.gain(res, int(back[res]))
	for res: String in clinic_back:
		t.gain(res, int(clinic_back[res]))
	t.settling = false
	t.settle_pending_sites(true)
	t.logistics.restore_agents(["p:"] as Array[String])  # 영지민 자리 · 하던 일 (C-242). 동료 · 관리인은 런이 목록을 채운 뒤
	return t


## 병원이 따로 있던 때의 저장: 병원 1레벨 → 치료소 2레벨 (= 병원), 2 · 3레벨 → 3레벨. 같은 자리 · 같은 uid라 앉은 사람도 그대로.
## 3레벨로 올리던 중이면 이미 3레벨이니 공사를 거두고 낸 재료를 back에 돌려줌
static func _old_hospital(raw: Dictionary, back: Dictionary) -> Dictionary:
	var b: Dictionary = raw.duplicate(true)
	b.id = "herb_hut"
	b.level = mini(int(raw.get("level", 1)) + 1, 3)
	if int(b.level) == 3 and bool(raw.get("upgrading", false)):
		var need: Dictionary = _int_dict(raw.get("need", {}))
		var cost: Dictionary = _int_dict(raw.get("cost", {}))
		for res: String in cost:
			back[res] = int(back.get(res, 0)) + maxi(int(cost[res]) - int(need.get(res, 0)), 0)
		b.upgrading = false
		b.work_min = 0.0
		b.cost = {}
		b.erase("need")
		b.erase("build_min")
	return b


## 헐린 집터가 장식이던 때의 저장 (C-343, "plots" 표시가 없음): 이미 사라진 집터 · 무엇을 지은 집터는 치운 것으로 (보상 없음).
## 숫자 = 장식이 저절로 사라지던 날. plot_4는 옛 게임에서 안 보여서 늘 치운 것으로
const OLD_PLOT_GONE: Dictionary = {"plot_1": 6, "plot_2": 5, "plot_3": 8, "plot_4": 0}

static func _settle_old_plots(d: Dictionary, t: TerritoryLogic) -> void:
	if d.has("plots"):
		return
	for r: Dictionary in t.map.ruins:
		if not r.get("plot", false):
			continue
		var gone: bool = t.day >= int(OLD_PLOT_GONE.get(r.id, 0))
		var rect: Rect2i = ClearWork.ruin_rect(t, r)
		for y in range(rect.position.y, rect.end.y):
			for x in range(rect.position.x, rect.end.x):
				gone = gone or not t.building_at(Vector2i(x, y)).is_empty() or ClearWork.is_road(t, Vector2i(x, y))
		if gone:
			t.cleared_ruins[r.id] = true
	t.ruin_cells.clear()
	t.logistics.dirty = true


## 없앤 건물 (C-330 장인의 공방 · C-336 의뢰 게시판)을 거두고 낸 것을 돌려줌
static func _take_away_removed(t: TerritoryLogic) -> void:
	for b: Dictionary in t.buildings.duplicate():
		if not t.rules.removed_buildings.has(String(b.id)):
			continue
		if String(b.id) == QuestBoard.BUILDING and int(b.days_left) == 0:  # 이미 지어 쓰던 게시판 → 영주 집에 붙은 것으로
			t.quest_board.built_before = true
		t.demolish(int(b.uid))


## 지운 건물 하나에 들어간 재료 전부. steps = 레벨마다 들던 재료 (rules.deleted_buildings), b = 저장된 그대로의 건물.
## 다 지은 것 = 지은 값 + 올린 값 (올리는 중이면 이미 낸 몫도) · 짓는 중 = 이미 낸 몫 · 부서져 고치는 중 = 지은 값 + 올린 값 + 고치는 데 낸 몫
static func _spent_on(b: Dictionary, steps: Array) -> Dictionary:
	var parts: Array[Dictionary] = []
	var level: int = int(b.get("level", 1))
	var cost: Dictionary = _int_dict(b.get("cost", {}))
	var new_site: bool = int(b.days_left) > 0 and level == 1 and _same_cost(cost, steps[0])
	if not new_site:
		for i in mini(level, steps.size()):
			parts.append(steps[i])
	if int(b.days_left) > 0 or bool(b.get("upgrading", false)):
		var need: Dictionary = _int_dict(b.get("need", {}))
		var paid: Dictionary = {}
		for res: String in cost:
			paid[res] = maxi(int(cost[res]) - int(need.get(res, 0)), 0)
		parts.append(paid)
	var back: Dictionary = {}
	for part in parts:
		for res: String in part:
			if int(part[res]) > 0:
				back[res] = int(back.get(res, 0)) + int(part[res])
	return back


## 저장된 비용이 이 재료 그대로인가 (0인 칸은 없는 것으로)
static func _same_cost(cost: Dictionary, want: Dictionary) -> bool:
	for res: String in cost:
		if int(cost[res]) != int(want.get(res, 0)):
			return false
	return want.keys().all(func(res: String) -> bool: return cost.has(res))


## 다스리는 값: 저울 · 근무 시간 · 식사 기준 · 야근
static func _read_rules(d: Dictionary, t: TerritoryLogic) -> void:
	t.rule_scale = clampi(int(d.get("rule_scale", 0)), -100, 100)
	for key: String in d.get("scale_ledger", {}):
		t.scale_ledger[key] = int(d.scale_ledger[key])
	t.scale_from = int(d.get("scale_from", t.rule_scale))
	t.curfew_scaled = bool(d.get("curfew_scaled", false))
	t.slept_day = int(d.get("slept_day", t.day))
	t.work_hours = clampi(int(d.get("work_hours", t.work_hours)), t.rules.work_hours_min, t.rules.work_hours_max)
	var slept: Array = d.get("sleep_now", [-1, 0])
	t.sleep_now_day = int(slept[0]) if slept.size() == 2 else -1
	t.sleep_now_minute = int(slept[1]) if slept.size() == 2 else 0
	t.meal_line = clampi(int(d.get("meal_line", t.rules.eat_below)), t.rules.meal_line_min, t.rules.meal_line_max)
	t.holiday_day = int(d.get("holiday_day", -1))
	t.strong_kills = int(d.get("strong_kills", 0))
	t.gate_kills = int(d.get("gate_kills", 0))
	t.bed_minute = int(d.get("bed_minute", t.work_end()))
	for v: Variant in d.get("late_crew", []):
		t.late_crew.append(float(v))
	for v: Variant in d.get("night_sites", []):
		if not t.by_uid(int(v)).is_empty():
			t.night_sites.append(int(v))


## 사람과 이야기: 의심 · 감찰 · 검진 · 안내 · 첫날 · 설계도 · 치울 곳
static func _read_story(d: Dictionary, t: TerritoryLogic) -> void:
	t.suspicion = int(d.get("suspicion", 0))
	t.first_days = bool(d.get("first_days", false))
	t.companions_revealed = bool(d.get("companions_revealed", false))
	t.pick_sort = String(d.get("pick_sort", "power"))
	t.audit.load_dict(d.get("audit", {}))
	t.reasons.load_dict(d.get("reasons", {}))
	t.lord_hunger_days = int(d.get("lord_hunger_days", 0))
	t.dusk_day = int(d.get("dusk_day", -1))
	var checkups: Dictionary = d.get("checkups", {})
	t.checkups_today = int(checkups.get("today", 0))
	t.checkups_total = int(checkups.get("total", 0))
	t.checkups_light = int(checkups.get("light", t.checkups_total))
	var he: Dictionary = d.get("hunger_event", {})
	t.hunger_event = {} if he.is_empty() else {"day": int(he.day), "person": int(he.person), "choice": String(he.get("choice", ""))}
	if d.has("life"):
		t.life.load_dict(d.life)
	t.day_scenes.load_dict(d.get("day_scenes", {}))
	var guide: Dictionary = d.get("guide", {})
	t.guide_on = bool(guide.get("on", false))
	for id in guide.get("done", []):
		t.guide_done.append(String(id))
	var fd: Dictionary = d.get("first_day", {})
	t.roof_wish = int(fd.get("roof", 0))
	t.late_done = bool(fd.get("late", t.day > 1))
	t.first_clear_done = bool(fd.get("clear", t.day > 1))
	t.speed_hint_done = bool(fd.get("speed", t.day > 1))
	for key: String in d.get("bush_ripe_day", {}):
		t.bush_ripe_day[key] = int(d.bush_ripe_day[key])

	t.masterwork_day = int(d.get("masterwork_day", -1))
	for id in d.get("blueprints", []):
		if TerritoryLogic.building_data(String(id)) != null:  # 지운 건물의 설계도는 버림
			t.blueprints.append(String(id))
	for id in d.get("blueprint_mats", []):
		if TerritoryLogic.building_data(String(id)) != null:
			t.blueprint_mats.append(String(id))
	t.directive = String(d.get("directive", ""))
	t.directive_day = int(d.get("directive_day", -1))
	t.clears_today = int(d.get("clears_today", 0))
	for j: Dictionary in d.get("clear_jobs", []):  # 치울 곳 (C-153)
		var cell: Array = j.get("cell", [0, 0])
		t.clear_jobs.append({"key": String(j.key), "cell": Vector2i(int(cell[0]), int(cell[1])), "ruin": String(j.get("ruin", "")), "kind": String(j.kind),
			"order": int(j.order), "min": float(j.min), "work_min": float(j.get("work_min", 0.0)), "blocked": false})
	for key: String in d.get("clear_tally", {}):
		t.clear_tally[key] = int(d.clear_tally[key])
	t.veil_freebie_used = bool(d.get("veil_freebie_used", false))
	for key in d.get("cleared_ruins", []):
		t.cleared_ruins[String(key)] = true
	for key: String in d.get("ruin_searches", {}):
		t.ruin_searches[key] = int(d.ruin_searches[key])
	for key: String in d.get("prev_amounts", {}):
		t.prev_amounts[key] = int(d.prev_amounts[key])
	for key: String in d.get("day_delta", {}):
		t.day_delta[key] = int(d.day_delta[key])
	var pins: Array = d.get("pinned", [])
	for i in mini(pins.size(), t.pinned.size()):
		t.pinned[i] = String(pins[i])


## 낮 도중 상태 (낮에 저장해도 남은 시간의 채집 · 생산 · 보고가 이어지게)
static func _read_today(d: Dictionary, t: TerritoryLogic) -> void:
	# 낮 도중 상태 (낮 도중 저장해도 남은 시간 채집·생산·보고가 이어지게)
	t.day_started = bool(d.get("day_started", t.hour > 0))
	for key: String in ["today_snaps", "yesterday_snaps"]:
		var list: Array = t.get(key)
		for snap: Dictionary in d.get(key, []):
			var clean: Dictionary = {}
			for res: String in snap:
				clean[res] = int(snap[res])
			list.append(clean)
	for line in d.get("day_report", []):
		t.day_report.append(String(line))
	for key: String in d.get("acc", {}):
		t.day_acc[key] = float(d.acc[key])
	for key: String in d.get("got", {}):
		t.day_got[key] = int(d.got[key])


## JSON에서 읽은 {키: 수} (수가 float로 옴)
static func _int_dict(d: Dictionary) -> Dictionary:
	var out: Dictionary = {}
	for key: String in d:
		out[key] = int(d[key])
	return out
