class_name TestPreset
extends RefCounted
## 테스트 영지 (C-145, 개발용): data/run/test_*.json 한 파일 = 시작 메뉴 한 줄 = 「며칠 놀아야 나오는 상태」로 바로 들어가는 런.
## 웹으로 치면 seed 스크립트: 새 런을 만든 뒤 게임에 원래 있는 함수 (건물 place · 완공 · 영지민 add · 동료 add_hunter · 레벨업 고르기 · 장비 · 칙령)로 채움.
## 저장 JSON을 손으로 만들지 않음 (SAVE_VERSION이 바뀌어도 안 깨지게). 함수가 없어 필드를 직접 넣는 곳은 이 파일에만.

const DIR: String = "res://data/run/"
## 건물끼리 띄우는 칸 (영지민이 다닐 길이 막히지 않게)
const GAP: int = 1
## 영주 집에서 건물 자리를 찾는 가장 먼 거리 (칸)
const SEARCH: int = 60
## 런 표시 (field_flags, 저장에 남음): 오프닝 컷씬 · 떠돌이 도착 한 마디 · 지하실 「관과 책상」 연출을 안 보임
const NO_CUTSCENES: String = "no_cutscenes"


## data/run/test_*.json 목록 (파일 이름 순). 하나 = {path, title, info: [두 줄], ...}
static func list() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var dir := DirAccess.open(DIR)
	if dir == null:
		return out
	var names: Array[String] = []
	for file: String in dir.get_files():
		if file.begins_with("test_") and file.ends_with(".json"):
			names.append(file)
	names.sort()
	for file: String in names:
		var data: Dictionary = read(DIR + file)
		if not data.is_empty():
			data["path"] = DIR + file
			out.append(data)
	return out


static func read(path: String) -> Dictionary:
	var text: String = FileAccess.get_file_as_string(path)
	var parsed: Variant = JSON.parse_string(text)
	if not parsed is Dictionary:
		push_error("테스트 영지: JSON을 못 읽음 %s" % path)
		return {}
	return parsed


## 새 런 (start 직후)에 프리셋을 채움. 못 넣은 값은 경고 문장 목록으로 돌려줌 (테스트가 봄)
static func apply(run: RunState, p: Dictionary) -> Array[String]:
	var warn: Array[String] = []
	var t: TerritoryLogic = run.territory
	if t == null:
		return ["영지가 없는 런"]
	if String(p.get("start", "")) == "solo":
		_solo_start(run, t)
		return warn
	_skip_opening(run, t)
	t.stage = maxi(int(p.get("stage", 1)), 1)  # 승급한 영지 (넓은 땅에 짓게 건물보다 먼저)
	t.unlocks.open_all()  # 6일 아침 영지 (C-145): 열림 사슬 건물은 다 연 채로 (C-148, 승급 것은 단계가 따로 막음)
	if int(p.get("day", 1)) < t.wages.realm_day():  # 장부소는 8일에 (C-308, 의뢰 게시판은 그날 영주 집에 붙음 · C-336)
		for id: String in BuildUnlocks.REALM_BUILDINGS:
			t.unlocks.opened.erase(id)
	_clear_ruins(t, int(p.get("ruins_cleared", 0)))
	run.levels["lord"] = int((p.lord as Dictionary).get("level", 1))  # 동료 · 관리인 합류 레벨 (영주 −2)이 이 값을 봄
	run.exp["lord"] = 0
	for entry: Dictionary in p.get("buildings", []):
		_build(t, entry, warn)
	_open_site(t, p.get("site", {}), warn)
	_add_people(t, p.get("residents", {}))
	_add_hunters(run, p.get("hunters", []), int(p.get("hunter_fatigue", 0)))
	for named: String in p.get("exclusive_cores", []):  # 전용 아이템 핵심 재료 (C-264): 새 이야기가 아니어도 바로 만들어 볼 수 있게
		run.gear_rack.exclusives[named] = "core"
	for named: String in p.get("exclusives_made", []):  # 이미 만들어 찬 전용 아이템 (C-289)
		run.gear_rack.exclusives[named] = "made"
	_settle_picks(run, warn)
	_add_supervisors(run, t, p.get("supervisors", []), warn)
	_gear(run, p.lord, warn)
	_edicts(run, p.get("edicts", {}), warn)
	_night(run, p.get("night", {}), warn)
	_audit(t, p.get("audit", {}))
	_research(t, p.get("research", {}), warn)
	t.suspicion = int(p.get("suspicion", 0))
	_set_day(run, t, int(p.get("day", 1)), int(p.get("nights_done", 0)))
	_story(run, t, p.get("story", {}), warn)
	_act1_end(run, t, p.get("act1_end", {}), warn)
	_resources(t, p.get("resources", {}), warn)
	for item_id: String in p.get("items", {}):
		t.items[item_id] = int(p.items[item_id])
	_canteen(t, p.get("canteen", {}), warn)
	_ledger(t, p.get("ledger", {}))
	run.sync_portal()  # 성의 포탈 (C-335)
	run.sync_companions_to_territory()
	t.book.assign_homes()
	t.book.assign_jobs()
	t.events.clear()  # 세운 동안 쌓인 완공 · 입주 문장은 버림 (첫 화면 기록 · 하루 보고에 안 나오게)
	t.day_report.clear()
	t.move_in_text = ""
	t.just_completed = 0
	for line in warn:
		push_warning("테스트 영지: " + line)
	return warn


# ── 단계 ──────────────────────────────────────────────

## 1일차 · 혼자 하기: 새 게임 상태 그대로 (서장 퀘스트 · 처음 3일 잠금도), 안내 끔 · 오프닝과 「장부에 오르기」 대화는 본 것으로
static func _solo_start(run: RunState, t: TerritoryLogic) -> void:
	t.guide_on = false
	run.field_flags[NO_CUTSCENES] = true
	t.audit.ledger_told = true


## 지하 연구실 (C-154): {open, level, done: [연구 id]}. 열려 있으면 연출 · 첫 말풍선은 본 것으로
static func _research(t: TerritoryLogic, r: Dictionary, warn: Array[String]) -> void:
	if r.is_empty():
		return
	if bool(r.get("open", false)):
		t.research.open_cellar(t)
		t.research.visited = true
	t.research.level = int(r.get("level", 1))
	for id in r.get("done", []):
		if ResearchLogic.data(String(id)) == null:
			warn.append("없는 연구 %s" % id)
			continue
		t.research.done[String(id)] = true
	t.research.settle_opened(t)

## 서장 끝 (24/24, 보상은 받은 것으로) · 안내 끔 · 처음 3일 잠금 · 1일 첫 장면 표시 끔
static func _skip_opening(run: RunState, t: TerritoryLogic) -> void:
	run.prologue = false
	var ids: Array[String] = []
	for s: Dictionary in OpeningQuest.steps():
		ids.append(String(s.id))
	run.opening.done = ids
	run.opening.bram = "joined"
	run.opening.end_shown = true
	run.opening.reveal_pending = false
	run.opening.chapter_shown = 99
	t.first_days = false
	t.guide_on = false
	t.roof_wish = -1
	t.late_done = true
	t.first_clear_done = true
	t.speed_hint_done = true
	t.companions_revealed = true


## 잔해: 영주 집에서 가까운 것부터 n곳 치움 (철거 도구와 같은 함수). 헐린 집터 (C-343)는 수에 안 넣고 모두 치운 것으로
static func _clear_ruins(t: TerritoryLogic, n: int) -> void:
	var home: Vector2 = Rect2(t.map.castle_rect()).get_center()
	for r: Dictionary in t.map.ruins:
		if r.get("plot", false):
			t.cleared_ruins[r.id] = true
	t.logistics.dirty = true
	var near: Array = t.map.ruins.filter(func(r: Dictionary) -> bool: return String(r.building) != "" and not r.get("plot", false))
	near.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return Vector2(a.x, a.y).distance_to(home) < Vector2(b.x, b.y).distance_to(home))
	for i in mini(n, near.size()):
		t.demolish_cell(Vector2i(int(near[i].x), int(near[i].y)))


## 건물 id를 count채가 되게 지음 (있는 시작 마을 건물도 셈) → 바로 완공 → 레벨
static func _build(t: TerritoryLogic, entry: Dictionary, warn: Array[String]) -> void:
	var id: String = String(entry.id)
	if id == "shop":  # 상인은 이미 다녀간 것으로 (C-189)
		t.shop.state = "unlocked"
	var want: int = int(entry.get("count", 1))
	var have: Array[Dictionary] = t.buildings.filter(func(b: Dictionary) -> bool: return String(b.id) == id)
	for i in range(have.size(), want):
		var b: Dictionary = _place(t, id, warn)
		if b.is_empty():
			return
		if not t.add_build_work(b, t.build_minutes(b)):
			warn.append("%s 완공 못 함" % id)
		have.append(b)
	var level: int = int(entry.get("level", 1))
	for b: Dictionary in have:
		if level > 1:
			b.level = level  # 업그레이드 재료 (가죽 등)를 모으지 않고 레벨만 (C-004)
	t.logistics.dirty = true


## 짓는 중 현장 하나 (진행 비율)
static func _open_site(t: TerritoryLogic, site: Dictionary, warn: Array[String]) -> void:
	if site.is_empty():
		return
	var b: Dictionary = _place(t, String(site.id), warn)
	if b.is_empty():
		return
	t.add_build_work(b, t.build_minutes(b) * clampf(float(site.get("progress", 0.0)), 0.0, 0.99))


## 영주 집에서 가까운 빈 땅 (다른 건물과 GAP칸 띄움). 없으면 나무 · 돌 칸을 치우고. 비용은 먼저 채워 둠 (마지막에 자원을 다시 맞춤)
static func _place(t: TerritoryLogic, id: String, warn: Array[String]) -> Dictionary:
	var data: BuildingData = TerritoryLogic.building_data(id)
	if data == null:
		warn.append("없는 건물 %s" % id)
		return {}
	var cost: Dictionary = t.build_cost(id)
	for key: String in cost:
		var short: int = int(cost[key]) - t.available(key)
		if short > 0:
			t.gain(key, short)
	var home: Rect2i = t.map.castle_rect()
	var center: Vector2i = home.position + Vector2i(home.size.x >> 1, home.size.y >> 1)
	for pass_no in 3:  # 빈 땅 → 나무 · 돌을 치우고 → 그래도 없으면 건물끼리 붙여서 (1단계 땅은 좁음, C-210)
		var clear_trees: bool = pass_no > 0
		var gap: int = GAP if pass_no < 2 else 0
		for r in range(1, SEARCH):
			for y in range(center.y - r, center.y + r + 1):
				for x in range(center.x - r, center.x + r + 1):
					if maxi(absi(x - center.x), absi(y - center.y)) != r:
						continue
					var pos := Vector2i(x, y)
					if not _fits(t, pos, data.size, clear_trees, gap):
						continue
					if clear_trees:
						for dy in data.size.y:
							for dx in data.size.x:
								if t.ground(pos + Vector2i(dx, dy)) in ["F", "R"]:
									t.demolish_cell(pos + Vector2i(dx, dy))
					var reason: String = t.place_block_reason(id, pos)
					if reason != "":
						if reason.begins_with("빈 땅") or reason == TerritoryLogic.BELL_SPOT:  # 다음 자리를 찾음
							continue
						warn.append("%s: %s" % [data.display_name, reason])
						return {}
					t.place(id, pos)
					var b: Dictionary = t.buildings[-1]
					if t.is_pending_site(b):
						warn.append("%s: 비용이 모자라 예비 현장" % data.display_name)
					return b
	warn.append("%s: 자리가 없음" % data.display_name)
	return {}


## 건물 칸 + 둘레 gap칸에 다른 건물 · 성 · 포탈이 없고, 건물 칸은 빈 땅 (clear_trees면 나무 · 돌도 됨), 도로 아님
static func _fits(t: TerritoryLogic, pos: Vector2i, size: Vector2i, clear_trees: bool, gap: int) -> bool:
	for y in range(-gap, size.y + gap):
		for x in range(-gap, size.x + gap):
			var c: Vector2i = pos + Vector2i(x, y)
			var inside: bool = x >= 0 and y >= 0 and x < size.x and y < size.y
			var g: String = t.ground(c)
			if g in ["B", "C", "P"]:
				return false
			if inside and (ClearWork.is_road(t, c) or not (g == "." or (clear_trees and g in ["F", "R"]))):
				return false
	return true


## 영지민: 떠돌이 n명 (정해진 사람) + 무작위로 total까지. 상태값 한꺼번에
static func _add_people(t: TerritoryLogic, d: Dictionary) -> void:
	if d.is_empty():
		return
	var specials: Array[Dictionary] = t.book.wanderer_specials()
	for i in mini(int(d.get("wanderers", 0)), specials.size()):
		t.book.add(t.book.make(String(specials[i].get("origin", "native")), "human", specials[i]))
	var more: int = int(d.get("total", 0)) - t.book.people.size()
	if more > 0:
		t.book.add_new(more, "migrant")
	for p: Dictionary in t.book.people:
		p.satiety = int(d.get("satiety", p.satiety))
		p.fatigue = int(d.get("fatigue", p.fatigue))
		p.blood_vol = int(d.get("blood_vol", p.blood_vol))
	t.book.assign_homes()
	t.book.assign_jobs()


## 금화 장부 (C-186): {paid: ★3 숙련공으로 만들 영지민 수, yesterday: {tax, sale, other, spent}} — 06:00에 어제 칸으로 넘어감
static func _ledger(t: TerritoryLogic, d: Dictionary) -> void:
	t.wages.reset_flow()  # 자원을 채운 것은 장부에 안 적음
	for key: String in d.get("yesterday", {}):
		t.wages.today[key] = int(d.yesterday[key])
	var left: int = int(d.get("paid", 0))
	for p: Dictionary in t.book.people:
		if left <= 0:
			break
		if String(p.get("grade", "")) != "" or (p.skills as Dictionary).is_empty():
			continue
		p.skills[GateLogic.top_skill(p)] = 3
		p.grade = "skilled"
		p.paid = true
		left -= 1
	for b: Dictionary in t.buildings:  # 징세소 서기 (내일 장부에 세금 줄이 보이게) · 대장장이 (바로 만들어 볼 수 있게, C-281) 한 명씩은 앉혀 둠
		if String(b.id) in ["tax_office", "smithy"]:
			t.book.seat_best(b)


## 모험가 (C-099): ★ · 직업 · 이름 · 레벨 · 피로
static func _add_hunters(run: RunState, entries: Array, fatigue: int) -> void:
	for h: Dictionary in entries:
		var id: String = run.add_hunter(int(h.get("star", 1)), String(h.get("job", "")), String(h.get("name", "")), String(h.get("named", "")), h.get("traits", []))
		run.levels[id] = int(h.get("level", run.join_level()))
		run.exp[id] = 0
		run.fatigue[id] = fatigue
	run.sync_companions_to_territory()


## 레벨업 고르기를 다 함 (보기 첫 번째)
static func _settle_picks(run: RunState, warn: Array[String]) -> void:
	for i in 200:
		var pick: Dictionary = run.training.next_skill_pick()
		if pick.is_empty():
			break
		var unit_id: String = String(pick.unit_id)
		var choice: String = String((pick.ids as Array)[0])
		if not run.training.choose_skill(choice):
			warn.append("레벨업 고르기 못 함: %s %s" % [unit_id, choice])
			break


## 관리인 ★ → 그 종류 건물 첫 채에 감독
static func _add_supervisors(run: RunState, t: TerritoryLogic, entries: Array, warn: Array[String]) -> void:
	for s: Dictionary in entries:
		var building: String = String(s.get("building", ""))
		var sid: String = run.add_supervisor(int(s.get("star", 1)), "", building)
		run.sync_companions_to_territory()
		for b: Dictionary in t.buildings:
			if String(b.id) == building and int(b.days_left) == 0 and String(b.assigned) == "":
				if not Foremen.assign(t, sid, int(b.uid)):
					warn.append("감독 못 함: %s → %s (%s)" % [sid, building, Foremen.assign_block_reason(t, sid, int(b.uid))])
				break


## 영주 장비: 무기 (+n) · 장신구
static func _gear(run: RunState, lord: Dictionary, warn: Array[String]) -> void:
	var weapon: Dictionary = lord.get("weapon", {})
	if not weapon.is_empty():
		var g: Dictionary = run.gear_rack.add_gear(String(weapon.id))
		g.plus = int(weapon.get("plus", 0))  # 강화는 대장간 · 확률이라 값만 (C-004)
		if not run.gear_rack.equip("lord", int(g.uid)):
			warn.append("무기 장착 못 함: %s (%s)" % [weapon.id, run.gear_rack.equip_block_reason("lord", g)])
	var trinket: String = String(lord.get("accessory", ""))
	if trinket != "":
		var a: Dictionary = run.gear_rack.add_gear(trinket)
		if not run.gear_rack.equip("lord", int(a.uid)):
			warn.append("장신구 장착 못 함: %s" % trinket)


## 칙령: 장착 칸 · 서랍 (영지와 같은 EdictSet)
static func _edicts(run: RunState, d: Dictionary, warn: Array[String]) -> void:
	for card_id: String in run.spoils.edict_set.wear(d.get("equipped", []), run.spoils.edict_slots()):
		warn.append(("없는 칙령 %s" if EdictSet.load_card(card_id) == null else "칙령 장착 못 함: %s") % card_id)
	for card_id: String in d.get("drawer", []):
		run.spoils.edict_set.drawer.append(card_id)


## 밤의 땅: 밝힌 자리 (줄기 1~n칸 + 그 가지) · 1막 동안 남는 표시 · 영지 분노
static func _night(run: RunState, d: Dictionary, warn: Array[String]) -> void:
	var map: NightMapData = load(run.night_map_path())
	for flag: String in d.get("flags", []):
		run.field_flags[flag] = true
	for r: Dictionary in d.get("reveal", []):
		var realm: String = String(r.realm)
		var open: Array[String] = []
		for s: Dictionary in map.sites:
			if String(s.get("realm", "")) == realm and String(s.get("kind", "")) == "trunk" and int(s.get("trunk_k", 0)) <= int(r.trunk_to):
				open.append(String(s.id))
		if open.is_empty():
			warn.append("밝힐 줄기가 없음: %s" % realm)
		if bool(r.get("branches", false)):  # 그 줄기 칸에서 길로 이어진 가지 (잔가지 빼고)
			var i: int = 0
			while i < open.size():
				for road: Dictionary in map.roads:
					var other: String = String(road.b) if String(road.a) == open[i] else (String(road.a) if String(road.b) == open[i] else "")
					if other != "" and not open.has(other) and String(map.site(other).get("kind", "")) == "branch" and String(map.site(other).get("realm", "")) == realm:
						open.append(other)
				i += 1
		for site_id: String in open:
			run.field_flags[Flags.SEEN + site_id] = true


## 감찰 이야기 (C-136): 에버른 가 공부 · 남작의 사자
static func _audit(t: TerritoryLogic, d: Dictionary) -> void:
	for card: String in d.get("studied", []):
		if not t.audit.studied.has(card):
			t.audit.studied.append(card)
	t.audit.study_day = int(d.get("study_day", -1))
	var envoy: String = String(d.get("envoy", ""))
	if envoy != "":
		t.audit.meet_envoy()


## N일 06:00 = N−1일 밤에서 돌아온 다음 날 (새벽 소식 · 컷씬 없음)
static func _set_day(run: RunState, t: TerritoryLogic, day: int, nights_done: int) -> void:
	run.night_index = maxi(nights_done - 1, 0)
	run.night_done = true
	run.departed = true
	run.spoils.picks_left = 0
	run.dawn_pending = false
	run.deploy_site = "castle"
	run.last_night = {"rested": false, "gained": {}, "dawn_loss": false}
	run.hp.clear()
	run.thirst_gauge = 0.0
	t.day = day
	t.hour = 0
	t.minute = 0
	t.day_started = false


## 자원 (상한을 넘으면 상한까지): 금화 · 피는 그대로, 창고 자원은 개수로
static func _resources(t: TerritoryLogic, d: Dictionary, warn: Array[String]) -> void:
	for key: String in d:
		var value: int = int(d[key])
		match key:
			"gold":
				t.gold = value
			"blood":
				t.blood = mini(value, t.blood_cap())
			_:
				if not Logistics.STORED.has(key):
					warn.append("모르는 자원 %s" % key)
					continue
				var cap: int = t.logistics.capacity(key)
				t.logistics.set_total(key, mini(value, cap) if cap >= 0 else value)
	for key: String in Logistics.STORED:  # 짓느라 채운 나머지 (적지 않은 자원)는 0으로
		if not d.has(key) and t.logistics.stock(key) > 0:
			t.logistics.set_total(key, 0)


## 식당: 요리 n인분 · 목표량
static func _canteen(t: TerritoryLogic, d: Dictionary, warn: Array[String]) -> void:
	if d.is_empty():
		return
	for b: Dictionary in t.buildings:
		if String(b.id) == "canteen" and int(b.days_left) == 0:
			t.kitchen.add_dish(int(b.uid), String(d.get("dish", "porridge")), int(d.get("servings", 0)))
			if d.has("target"):  # 안 적으면 새 식당처럼 「1일치」
				t.kitchen.set_target(b, int(d.target))
			return
	warn.append("식당이 없음")


## 새 이야기의 며칠 뒤 (C-289): 구출 · 7일 감찰 · 8일 선발대를 겪은 것으로. 이미 본 장면 · 알림은 비움.
## {estate_name, rescued: {named: 날}, wins: {named: 이긴 수}, taste, refugees, trap, audit_night, vanguard, cough}
static func _story(run: RunState, t: TerritoryLogic, d: Dictionary, warn: Array[String]) -> void:
	run.field_flags[NO_CUTSCENES] = true
	run.rescue_log.oath_told = true
	run.party_bram_set = true
	run.rescue_log.oath_scenes.clear()  # 동료를 넣을 때 쌓인 서약 장면 · 띠 (구출한 밤에 이미 봄)
	run.rescue_log.oath_swap = ""
	run.party_notes.clear()
	for named: String in d.get("rescued", {}):
		if not run.rescue_log.oath_done.has(named):
			warn.append("구한 사람인데 동료가 아님: %s" % named)
		run.rescue_log.rescue_done.append(named)
		run.rescue_log.rescue_days[named] = int(d.rescued[named])
	for named: String in d.get("wins", {}):
		run.stories.wins[named] = int(d.wins[named])
	for h: Dictionary in run.hunter_list:  # 특기 안내는 본 것으로
		run.field_flags["talent_told:" + String(h.id)] = true
	if t.stage >= 2:
		t.reasons.on_stage(2)  # 승급 유품: 받은 것으로 (장면은 비움)
		t.reasons.relic_queue.clear()
		t.research.level = 2
	t.reasons.cough = String(d.get("cough", ""))
	t.audit.ledger_told = true
	t.audit.taste = String(d.get("taste", ""))
	t.audit.refugee_choice = String(d.get("refugees", ""))
	t.audit.trap = String(d.get("trap", ""))
	var night: String = String(d.get("audit_night", ""))
	if night != "":  # 7일 감찰: 이 영지로 실제 점수를 냄 (보상 금화는 뒤에서 프리셋 자원으로 맞춤)
		var keep: Array[int] = [t.day, t.suspicion]
		t.day = t.rules.audit_day
		t.audit.start()
		t.audit.choose_night(night)
		t.audit.finish()
		t.day = keep[0]
		t.suspicion = keep[1]
		t.secret.set_estate_name(String(d.get("estate_name", "")))
	var vanguard: String = String(d.get("vanguard", ""))
	if vanguard != "":  # 8일 남작 선발대
		var rules: BaronRules = BaronRules.kept()
		run.field_flags[Flags.VANGUARD] = vanguard
		t.reasons.vanguard = vanguard
		t.reasons.baron_seen = true
		t.reasons.defense_advice = "done"
		run.defense.counter = {}
		var field: FieldRules = load("res://data/field/rules.tres")
		run.baron_front.baron_flag = {"k": field.baron_start_k, "base": field.baron_start_k, "day": field.baron_appear_day}  # 큰길에 선 깃발 (본대는 아직 기다림)
		if vanguard == "held":  # 물러난 길목이 거점으로
			run.field_flags[Flags.BASE_OPEN + rules.vanguard_base] = true
	var quiet: Array[String] = []  # 퀘스트 단계만 맞춤 (알림 줄은 버림)
	for i in 2:  # 첫 번째 = 지난 단계를 끝낸 것으로, 두 번째 = 「새 목표」 줄까지
		run.quests.update(quiet)
	run.quests.take_chapter()  # 장 제목은 본 것으로 (C-321)


## 1막 결전을 막 이긴 밤 (2막 시험판): 엔딩 화면부터 열림. {finale: 같이 간 동료 [named], hearts: 마신 심장, rule_scale, flags: 1막에서 남은 표시와 값}
static func _act1_end(run: RunState, t: TerritoryLogic, d: Dictionary, warn: Array[String]) -> void:
	if d.is_empty():
		return
	for key: String in d.get("flags", {}):
		var value: Variant = d.flags[key]
		run.field_flags[key] = int(value) if value is float else value  # JSON의 수는 모두 소수로 읽힘
	for at: String in d.get("hearts", {}):
		run.training.hearts[at] = String(d.hearts[at])
	t.rule_scale = int(d.get("rule_scale", t.rule_scale))
	var party: Array[String] = ["lord"]
	for named: String in d.get("finale", []):
		var found: Array = run.hunter_list.filter(func(h: Dictionary) -> bool: return String(h.get("named", "")) == named)
		if found.is_empty():
			warn.append("결전에 같이 간 동료가 없음: %s" % named)
		else:
			party.append(String(found[0].id))
	run.field_flags[Flags.FINALE_PARTY] = ",".join(PackedStringArray(party))
	run.field_flags[Flags.ACT_WON] = "east"
	run.field_flags.erase(NO_CUTSCENES)
	_edicts(run, d.get("edicts", {}), warn)  # 칸이 날짜와 문지기로 열려서 여기서 끼움
	run.defense.counter = {}
	run.baron_front.baron_flag = {"gone": true}
	var quiet: Array[String] = []  # 끝낸 퀘스트의 보상은 이미 받은 것으로 (자원은 뒤에서 맞춤)
	for i in 3:
		run.quests.update(quiet)
	run.quests.take_chapter()
	run.quests.spoils.clear()
	run.quests.recruits.clear()
	run.quests.scenes.clear()
	run.act_over = "won:east"


## 1일 낮을 끝내고 막 출발한 상태로 (밤을 보는 테스트가 씀)
static func to_first_night(run: RunState) -> void:
	for s: Dictionary in OpeningQuest.steps():  # 1장 (낮)만 끝낸 것으로. 보상은 안 줌
		if int(s.chapter) == 1:
			run.opening.done.append(String(s.id))
	run.opening.chapter_shown = 1
	run.territory.guide_on = true
	run.field_flags[NO_CUTSCENES] = true
	run.leave_territory()
