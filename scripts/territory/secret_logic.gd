class_name SecretLogic
extends RefCounted
## 정체와 의심 · 제국 감찰 (residents.md 10장, day-events.md 8장, day-play.md 12장, C-020). TerritoryLogic이 들고 있고, 화면을 모른다.
## 의심 값은 TerritoryLogic.suspicion (영지 하나 0~100). 100이 되면 (C-050):
##   8일 전엔 처음 한 번 「공공연한 비밀」 영지민 회의 → 60, 게이지 이름이 「소문」. 그 뒤 8일 전엔 99에서 멈춤
##   8일부터는 그날 밤이 **사냥꾼의 밤** (hunters_tonight). 진 뒤 3일은 99에서 멈춤

const TABLE_PATH: String = "res://data/territory/secret.tres"

## 공공연한 비밀 회의를 했음 → 게이지 이름 「소문」 (게이지는 계속)
var open_secret: bool = false
## 오늘 밤 사냥꾼이 옴 (의심 100, 8일부터) · 이 날까지는 안 옴 (진 뒤 쉬는 날) · 지금까지 온 횟수 · 예고를 한 날
var hunters_tonight: bool = false
var hunters_rest_until: int = 0
var hunters_count: int = 0
var hunters_warned_day: int = -1
## 우물을 처음 지음 (의심 −5 한 번)
var well_done: bool = false
## 영주의 동상 의심 −10을 받았나 (C-044, 한 번만)
var statue_done: bool = false
## 의심을 이미 올린 건물 uid (🦇 뱀파이어 건물 · 교수대)
var counted: Dictionary = {}
## 오늘 의심 사건 {id, minute, person: 영지민 id (0 = 없음), done}. 없으면 {}
var event: Dictionary = {}
var event_day: int = -1
var last_event: String = ""
## 제국 서기 출신이 알려 준 질문 ("" = 없음)
var clerk_hint: String = ""
## 감찰 결과 {day, results: {체크 id: bool}, score, passed, perfect, dine: "" · "pending" · "yes" · "no"}. 아직이면 {}
var inspection: Dictionary = {}
## 감찰 통과 뒤 정한 영지 이름
var estate_name: String = ""
## 3일 아침 30명 칭찬을 받았나
var crowd_paid: bool = false
var table: SecretTable
var _t: WeakRef


func _init(territory: TerritoryLogic) -> void:
	_t = weakref(territory)
	table = load(TABLE_PATH)


func _terr() -> TerritoryLogic:
	return _t.get_ref()


## 보고 · 화면 사건 기록에 한 줄
func _say(line: String) -> void:
	var t: TerritoryLogic = _terr()
	t._day_report.append(line)
	t.events.append(line)


# ── 의심 ──────────────────────────────────────────────

## 의심 더하기 (빼기는 음수). 100에 닿으면 (C-050): 8일 전 처음이면 공공연한 비밀 → 60, 8일부터는 사냥꾼의 밤 예약,
## 그 밖 (8일 전 두 번째 · 진 뒤 쉬는 날)은 99에서 멈춤. 사냥꾼이 오기로 한 밤엔 100 그대로
func add(amount: int) -> void:
	var t: TerritoryLogic = _terr()
	if amount == 0:
		return
	if amount > 0 and t.edict_tag_level("shadow") >= 2:
		amount = maxi(roundi(amount * 0.8), 1)  # 칙령 그림자 태그 2장: 의심 오르는 양 −20% (C-047)
	t.suspicion = clampi(t.suspicion + amount, 0, 100)
	if t.suspicion < 100 or hunters_tonight:
		return
	if t.day >= t.rules.hunters_from_day and t.day > hunters_rest_until:
		hunters_tonight = true
		_say("세바스: 주인님, 성문 밖에 횃불이 보입니다. 오늘 밤 손님이 많겠습니다. (사냥꾼의 밤)")
	elif not open_secret and t.day < t.rules.hunters_from_day:
		_become_open()
	else:
		t.suspicion = 99


func _become_open() -> void:
	open_secret = true
	event = {}
	for line in table.open_secret_lines:
		_say(line)
	var book: ResidentBook = _terr().book
	for p in book.people:
		book.add_log(p, table.open_secret_log)
	_terr().suspicion = _terr().rules.open_secret_reset


## 게이지 이름: 공공연한 비밀 회의 전 「의심」, 뒤 「소문」 (C-050)
func gauge_name() -> String:
	return "소문" if open_secret else "의심"


## 사냥꾼의 밤이 끝남 (HuntersLogic.apply_result): 의심 · 쉬는 날 · 횟수
func hunters_done(held_all: bool, suspicion_after: int) -> void:
	var t: TerritoryLogic = _terr()
	hunters_tonight = false
	hunters_count += 1
	t.suspicion = suspicion_after
	if not held_all:
		hunters_rest_until = t.day + t.rules.hunters_rest_days


## 의심 단계: 0 = 0~29 · 1 = 30~59 · 2 = 60~99
func stage() -> int:
	var v: int = _terr().suspicion
	return 0 if v < 30 else (1 if v < 60 else 2)


## 성 반경 안의 집에 사는 영지민 수 (노숙은 뺌 — 성문 앞에서 자도 이웃은 아님)
func near_castle_count() -> int:
	var t: TerritoryLogic = _terr()
	var n: int = 0
	for p in t.book.people:
		if int(p.home) != 0 and t.book.home_center(p).distance_to(t.castle_center()) <= t.rules.castle_radius:
			n += 1
	return n


## 지금 의심 단계의 소문 한 줄 (모닥불 대화, C-031). 없으면 ""
func rumor_line() -> String:
	var lines: PackedStringArray = table.rumors[stage()] if stage() < table.rumors.size() else PackedStringArray()
	return lines[_terr().rng.randi_range(0, lines.size() - 1)] if not lines.is_empty() else ""


## 하루 끝 (advance_day): 성 가까이 사는 영지민 +1씩, 자연 감소 −5 → 영지민 한 명의 일지에 단계별 소문 줄
func daily(report: Array[String]) -> void:
	var t: TerritoryLogic = _terr()
	var r: TerritoryRules = t.rules
	var near: int = near_castle_count()
	var before: int = t.suspicion
	add(near * r.suspicion_near_castle - r.suspicion_decay)
	report.append("%s %d (%+d: 성 가까이 사는 영지민 %d명 · 하루가 지나 −%d)" % [gauge_name(), t.suspicion, t.suspicion - before, near, r.suspicion_decay])
	var lines: PackedStringArray = table.rumors[stage()] if stage() < table.rumors.size() else PackedStringArray()
	if not lines.is_empty() and not t.book.people.is_empty():
		var line: String = lines[t.rng.randi_range(0, lines.size() - 1)]
		t.book.add_log(t.book.people[t.rng.randi_range(0, t.book.people.size() - 1)], line)
		report.append("영지민들 사이 소문: 「%s」" % line)


## 건물이 다 지어짐 (_on_completed): 우물 처음 −5 · 🦇 뱀파이어 건물 +5 · 교수대 +5 (한 채마다 한 번)
func on_built(b: Dictionary, report: Array[String]) -> void:
	var t: TerritoryLogic = _terr()
	var r: TerritoryRules = t.rules
	var data: BuildingData = TerritoryLogic.building_data(b.id)
	if b.id == "well" and not well_done:
		well_done = true
		add(-r.suspicion_well)
		report.append("평범한 동네 우물이 생겼습니다. 아주 평범한. (의심 −%d)" % r.suspicion_well)
	elif b.id == "lord_statue" and not statue_done:
		statue_done = true
		add(-r.suspicion_lord_statue)
		report.append("광장에 영주님의 동상이 섰습니다. 「이렇게 인자한 얼굴이 뱀파이어일 리가.」 (의심 −%d)" % r.suspicion_lord_statue)
	elif counted.has(b.uid):
		return
	elif data.upkeep_blood > 0 or data.upkeep_kin > 0:
		counted[b.uid] = true
		add(r.suspicion_vampire_building)
		report.append("영지민들이 %s 쪽을 힐끔거립니다. (의심 +%d)" % [data.display_name, r.suspicion_vampire_building])
	elif b.id == "gallows":
		counted[b.uid] = true
		add(r.suspicion_gallows)
		report.append("평범한 영지에도 교수대는 있습니다. 대개는. (의심 +%d)" % r.suspicion_gallows)


# ── 의심 사건 (day-events.md 8장) ─────────────────────

## 오늘 나올 수 있는 사건 id
func possible_events() -> Array[String]:
	var t: TerritoryLogic = _terr()
	var list: Array[String] = ["window"]
	if near_castle_count() > 0:
		list.append("noise")
	if t.day >= 3:
		list.append("wine")
	if t.count_built("canteen") > 0 and not _pious().is_empty():
		list.append("garlic_soup")
	if t.book.population() >= t.rules.secret_mirror_population:
		list.append("mirror")
	return list


func _pious() -> Array[Dictionary]:
	var book: ResidentBook = _terr().book
	return book.people.filter(func(p: Dictionary) -> bool: return book.has_trait(p, "pious"))


## 새벽 (start_day): 3일 아침 30명 칭찬 · 오늘 의심 사건 정하기 (창문의 그림자는 2일 고정, 그 뒤 하루 50%)
func morning(lines: Array[String]) -> void:
	var t: TerritoryLogic = _terr()
	var r: TerritoryRules = t.rules
	if t.first_days and t.day == r.inspection_day and not crowd_paid and t.book.population() >= r.crowd_population:
		crowd_paid = true
		t.gold += r.crowd_gold
		lines.append(table.crowd_line)
	event = {}
	event_day = t.day
	# 사냥꾼 예고 (C-050): 80 이상이고 사냥꾼이 올 수 있는 날이면 하루 한 번
	if t.suspicion >= r.hunters_warn and t.day >= r.hunters_from_day - 1 and hunters_warned_day != t.day and not hunters_tonight:
		hunters_warned_day = t.day
		lines.append("세바스: 국경 너머 교회에서 주인님 이야기를 한다더군요. (%s %d — 100이 되면 그날 밤 사냥꾼이 옵니다)" % [gauge_name(), t.suspicion])
	var id: String = ""
	if t.first_days and t.day == r.secret_window_day:
		id = "window"
	elif t.day > r.secret_window_day and t.rng.randf() < r.secret_event_chance:
		var list: Array[String] = possible_events()
		if list.size() > 1:
			list.erase(last_event)
		id = list[t.rng.randi_range(0, list.size() - 1)]
	if id == "":
		return
	var person: int = 0
	match id:
		"wine":
			var owners: Array = t.book.people.filter(func(p: Dictionary) -> bool: return p.job in ResidentBook.OWNER_JOBS)
			var pool: Array = owners if not owners.is_empty() else t.book.people
			if not pool.is_empty():
				person = int(pool[t.rng.randi_range(0, pool.size() - 1)].id)
		"garlic_soup":
			var pious: Array[Dictionary] = _pious()
			person = int(pious[0].id) if not pious.is_empty() else 0
	event = {"id": id, "minute": t.rng.randi_range(r.secret_event_from, r.secret_event_to), "person": person, "done": false}


## 지금 띄울 사건 (시각이 지났고 아직 안 고름): 표 한 줄 + {person_name}. 없으면 {}
func due_event() -> Dictionary:
	var t: TerritoryLogic = _terr()
	if event.is_empty() or bool(event.done) or event_day != t.day or t.minute < int(event.minute) or open_secret:
		return {}
	var data: Dictionary = event_data(String(event.id)).duplicate()
	var p: Dictionary = t.book.by_id(int(event.person))
	data.person_name = String(p.name) if not p.is_empty() else ""
	return data


func event_data(id: String) -> Dictionary:
	for e: Dictionary in table.events:
		if e.id == id:
			return e
	return {}


## 고를 수 없는 이유 ("" = 고를 수 있음): 거울 사기는 금화 20
func choice_block_reason(choice: String) -> String:
	var t: TerritoryLogic = _terr()
	if String(event.get("id", "")) == "mirror" and choice == "b" and t.gold < t.rules.secret_mirror_gold:
		return "금화가 모자랍니다 (%d)" % t.rules.secret_mirror_gold
	return ""


## 의심 사건 선택지의 의심 변화. 칙령 「세바스의 입담」이면 핑계 효과 2배: 오르는 양 절반 · 내리는 양 두 배 (C-047)
func _event_add(amount: int) -> void:
	if _terr().has_edict("sebas_wit"):
		amount = floori(amount / 2.0) if amount > 0 else amount * 2
	add(amount)


## 사건에 답함 (a · b). 결과 문장
func answer_event(choice: String) -> String:
	var t: TerritoryLogic = _terr()
	if event.is_empty() or bool(event.done) or choice_block_reason(choice) != "":
		return ""
	var id: String = String(event.id)
	var book: ResidentBook = t.book
	var p: Dictionary = book.by_id(int(event.person))
	var before: int = t.suspicion
	match id:
		"window":
			_event_add(5 if choice == "a" else 10)
		"noise":
			if choice == "a":
				_event_add(3)
				for o in book.people:
					if int(o.home) != 0 and book.home_center(o).distance_to(t.castle_center()) <= t.rules.castle_radius:
						book.add_memory(o, "big_rat", -2, 2)
			else:
				_event_add(5)
				book.add_memory_all("organ", 2, 2)
		"wine":
			if choice == "a":
				_event_add(5)
				if not p.is_empty():
					book.add_memory(p, "noble_taste", 3, 2)
			else:
				_event_add(2)
				if not p.is_empty():
					book.set_job(p, "")
		"garlic_soup":
			if choice == "a":
				_event_add(5)
			else:
				_event_add(3)
				if not p.is_empty():
					book.add_memory(p, "garlic_gone", -3, 2)
		"mirror":
			if choice == "a":
				_event_add(3)
			else:
				t.gold -= t.rules.secret_mirror_gold
				_event_add(-5)
	event.done = true
	last_event = id
	var data: Dictionary = event_data(id)
	var line: String = "%s → %s (의심 %+d)" % [data.get("text", ""), data.get(choice, ""), t.suspicion - before]
	t._day_report.append(line)
	return line


# ── 감찰 (day-play.md 12장) ──────────────────────────

## 체크리스트 6칸: [{id, text, ok, value}] — value = "18 / 20명" 같은 지금 값
func checklist() -> Array[Dictionary]:
	var t: TerritoryLogic = _terr()
	var r: TerritoryRules = t.rules
	var book: ResidentBook = t.book
	var list: Array[Dictionary] = []
	for row: Dictionary in table.checklist:
		if String(row.id) == "population":  # C-030: 예비 점검엔 영지민 수 항목 없음 (7일 장부에)
			continue
		var ok: bool = false
		var value: String = ""
		match String(row.id):
			"population":
				ok = book.population() >= r.inspection_population
				value = "영지민 %d / %d명" % [book.population(), r.inspection_population]
			"housed":
				var housed: int = housed_count()
				var total: int = book.population()
				ok = total > 0 and float(housed) / total >= r.inspection_housed
				value = "집 있는 영지민 %d / %d명 (%d%%, %d%% 필요)" % [housed, total, roundi(100.0 * housed / maxi(total, 1)), roundi(r.inspection_housed * 100)]
			"craft":  # 가공 시작 (C-021: 성문 수리 대신)
				ok = t.plank >= r.inspection_plank and t.brick >= r.inspection_brick
				value = "판자 %d / %d · 벽돌 %d / %d" % [t.plank, r.inspection_plank, t.brick, r.inspection_brick]
			"suspicion":
				ok = t.suspicion <= r.inspection_suspicion
				value = "%s %d / %d 이하" % [gauge_name(), t.suspicion, r.inspection_suspicion]
			"fatigue":
				ok = book.average_fatigue() < r.inspection_fatigue
				value = "피로도 평균 %d / %d 미만 (아이 뺌)" % [book.average_fatigue(), r.inspection_fatigue]
			"satiety":
				ok = book.average_satiety() >= r.inspection_satiety
				value = "포만감 평균 %d / %d 이상 (아이 포함)" % [book.average_satiety(), r.inspection_satiety]
		list.append({"id": String(row.id), "text": String(row.text), "ok": ok, "value": value})
	return list


## 집이 있는 영지민 (어른은 자기 집, 아이는 부모 집)
func housed_count() -> int:
	var book: ResidentBook = _terr().book
	var n: int = book.people.filter(func(p: Dictionary) -> bool: return int(p.home) != 0).size()
	for c: Dictionary in book.children:
		if book.child_home(c) != 0:
			n += 1
	return n


## 체크리스트를 보여 줄 때 (처음 3일, 감찰 전)
func checklist_shown() -> bool:
	var t: TerritoryLogic = _terr()
	return t.first_days and t.day <= t.rules.inspection_day and inspection.is_empty()


## 견습 서기 루카가 올 때 (3일 16:00, 아직 안 함, C-030)
func inspection_due() -> bool:
	var t: TerritoryLogic = _terr()
	return t.first_days and t.day == t.rules.inspection_day and t.minute >= t.rules.review_minute and inspection.is_empty()


## 예비 점검 (C-030): 5칸을 보고 ✔면 바로 보상, ✖는 「주의 항목」 (7일 장부에서 ×2). 5칸 다면 감찰관 취향 힌트.
## 결과 {day, results, score, perfect, watch, rewards: {id: 글}}
func inspect() -> Dictionary:
	var t: TerritoryLogic = _terr()
	var r: TerritoryRules = t.rules
	var results: Dictionary = {}
	var rewards: Dictionary = {}
	var watch: Array = []
	var score: int = 0
	for row: Dictionary in checklist():
		results[row.id] = row.ok
		if not row.ok:
			watch.append(row.id)
			continue
		score += 1
		var gift: Dictionary = r.review_rewards.get(row.id, {})
		var parts: Array[String] = []
		for key: String in gift:
			t.gain(key, int(gift[key]))
			parts.append("%s +%d%s" % [TerritoryLogic.resource_name(key) if key != "food" else "빵", int(gift[key]), "인분" if key == "food" else ""])
		if row.id == "fatigue":
			parts.append("내일 면접 지원자 +%d" % r.review_rest_applicants)
		rewards[row.id] = ", ".join(parts)
	var perfect: bool = watch.is_empty()
	inspection = {"day": t.day, "results": results, "score": score, "perfect": perfect, "watch": watch, "rewards": rewards, "passed": true, "dine": ""}
	t._day_report.append("견습 서기 루카의 예비 점검: %d/%d칸%s" % [score, results.size(), " — 모범 영지!" if perfect else " — 주의 항목 %d개 (7일 감찰에서 ×2)" % watch.size()])
	return inspection


## 질문 3개와 고를 수 있는 답: [{q, answer, ok}] (체크리스트 ✔면 좋은 답, ✖면 궁색한 답)
func questions() -> Array[Dictionary]:
	var list: Array[Dictionary] = []
	var results: Dictionary = inspection.get("results", {})
	for q: Dictionary in table.questions:
		var ok: bool = bool(results.get(q.check, false))
		list.append({"q": String(q.q), "answer": String(q.ok if ok else q.bad), "ok": ok})
	return list


## 실패 뒤 「저녁 식사에 모실까요?」: 예 = 피 +20 · 의심 +30 · 5일 동안 면접 −2 / 아니오 = 의심 +15. 결과 문장
func dine(yes: bool) -> String:
	var t: TerritoryLogic = _terr()
	var r: TerritoryRules = t.rules
	if String(inspection.get("dine", "")) != "pending":
		return ""
	inspection.dine = "yes" if yes else "no"
	if yes:
		t.blood = mini(t.blood + r.dine_blood, t.blood_cap())
		add(r.dine_suspicion)
		t._day_report.append("제국 감찰 실패 → 감찰관을 저녁 식사에 모심 (피 +%d · 의심 +%d)" % [r.dine_blood, r.dine_suspicion])
		return table.dine_yes_line
	add(r.refuse_suspicion)
	t._day_report.append("제국 감찰 실패 → 영지 등록 보류 (의심 +%d)" % r.refuse_suspicion)
	return table.dine_no_line


func set_estate_name(text: String) -> void:
	estate_name = text.strip_edges().left(16)


## 면접 지원자 수 변화: 예비 점검 「쉬는 영지」 ✔면 다음 날 +1 (C-030) + 7일 감찰 결과 (AuditLogic)
func applicant_change(day: int) -> int:
	var t: TerritoryLogic = _terr()
	var n: int = t.audit.applicant_change(day)
	if not inspection.is_empty() and day == int(inspection.day) + 1 and bool(inspection.get("results", {}).get("fatigue", false)):
		n += t.rules.review_rest_applicants
	return n


## 제국 서기 출신을 받음: 질문 하나를 미리 알려 줌. 문장
func give_clerk_hint() -> String:
	var t: TerritoryLogic = _terr()
	if table.questions.is_empty():
		return ""
	clerk_hint = String(table.questions[t.rng.randi_range(0, table.questions.size() - 1)].q)
	return "서기 출신이 귀띔합니다: 감찰관 오토는 %s (취향: %s)" % ["꼭 「%s」 하고 묻는답니다" % clerk_hint, AuditLogic.TASTE_TEXT.get(t.audit.taste, "?")]


# ── 저장 ──────────────────────────────────────────────

func to_dict() -> Dictionary:
	return {"open_secret": open_secret, "hunters_tonight": hunters_tonight, "hunters_rest_until": hunters_rest_until, "hunters_count": hunters_count, "hunters_warned_day": hunters_warned_day, "well_done": well_done, "statue_done": statue_done, "counted": counted.keys(), "event": event.duplicate(), "event_day": event_day,
		"last_event": last_event, "clerk_hint": clerk_hint, "inspection": inspection.duplicate(true), "estate_name": estate_name, "crowd_paid": crowd_paid}


func load_dict(d: Dictionary) -> void:
	open_secret = bool(d.get("open_secret", false))
	hunters_tonight = bool(d.get("hunters_tonight", false))
	hunters_rest_until = int(d.get("hunters_rest_until", 0))
	hunters_count = int(d.get("hunters_count", 0))
	hunters_warned_day = int(d.get("hunters_warned_day", -1))
	well_done = bool(d.get("well_done", false))
	statue_done = bool(d.get("statue_done", false))
	for key in d.get("counted", []):
		counted[int(key)] = true
	var e: Dictionary = d.get("event", {})
	event = {} if e.is_empty() else {"id": String(e.id), "minute": int(e.minute), "person": int(e.get("person", 0)), "done": bool(e.get("done", false))}
	event_day = int(d.get("event_day", -1))
	last_event = String(d.get("last_event", ""))
	clerk_hint = String(d.get("clerk_hint", ""))
	var i: Dictionary = d.get("inspection", {})
	if not i.is_empty():
		var results: Dictionary = {}
		for key: String in i.get("results", {}):
			results[key] = bool(i.results[key])
		inspection = {"day": int(i.day), "results": results, "score": int(i.score), "passed": bool(i.get("passed", true)), "perfect": bool(i.get("perfect", false)),
			"dine": String(i.get("dine", "")), "watch": Array(i.get("watch", [])).map(func(x: Variant) -> String: return String(x)), "rewards": (i.get("rewards", {}) as Dictionary).duplicate()}
	estate_name = String(d.get("estate_name", ""))
	crowd_paid = bool(d.get("crowd_paid", false))
