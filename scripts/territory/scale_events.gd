class_name ScaleEvents
extends RefCounted
## 저울 사건 (C-159, day-events.md 9장): 통치 저울이 기울면 마을에 생기는 낮 사건 6개.
## 표는 TerritoryRules.scale_events. 4일부터, 하루 최대 1개, 같은 사건은 5일에 한 번. TerritoryLogic이 들고 있고, 화면을 모른다.
## 창은 영지 화면이 due()를 보고 띄움 (떠 있는 동안 시계가 멈춤). 「감싸 주기」는 선택 없이 아침에 처리.

## 오늘 사건 {id, minute, person: 영지민 id (0 = 없음), done}. 없으면 {}
var event: Dictionary = {}
var event_day: int = -1
## 사건 id → 마지막으로 나온 날
var last_day: Dictionary = {}
## 오늘 이 사건을 조건 없이 (C-162 탈출 행렬 → 저울 −50↓이면 「야반도주」). "" = 없음. morning이 쓰고 비움
var forced: String = ""
var _t: WeakRef


func _init(territory: TerritoryLogic) -> void:
	_t = weakref(territory)


func _terr() -> TerritoryLogic:
	return _t.get_ref() as TerritoryLogic


func data(id: String) -> Dictionary:
	for e: Dictionary in _terr().rules.scale_events:
		if String(e.id) == id:
			return e
	return {}


## 조건 (저울 · 태도 수 · 5일 간격 · 4일부터). 날짜 · 간격을 빼고 조건만 보려면 any_day
func condition_met(e: Dictionary, any_day: bool = false) -> bool:
	var t: TerritoryLogic = _terr()
	if not any_day:
		if t.day < t.rules.scale_event_from_day:
			return false
		if last_day.has(String(e.id)) and t.day - int(last_day[String(e.id)]) < t.rules.scale_event_gap:
			return false
	if e.has("scale_at_most") and t.rule_scale > int(e.scale_at_most):
		return false
	if e.has("scale_at_least") and t.rule_scale < int(e.scale_at_least):
		return false
	var counts: Dictionary = e.get("attitude_count", {})
	for att: String in counts:
		if t.book.with_attitude(att).size() < int(counts[att]):
			return false
	if String(e.get("who", "")) != "" and _pick_person(e).is_empty():
		return false
	if String(e.id) == "shield" and not _secret_today():
		return false  # 감싸 주기: 오늘 없앨 의심 사건이 있어야
	return true


## 오늘 나올 수 있는 사건 id (표 순서 = 저울 끝 쪽 먼저)
func possible() -> Array[String]:
	var list: Array[String] = []
	for e: Dictionary in _terr().rules.scale_events:
		if condition_met(e):
			list.append(String(e.id))
	return list


func _secret_today() -> bool:
	var sec: SecretLogic = _terr().secret
	if _terr().band_events.pending_today():  # 의심 구간 사건 (C-162)도 같은 자리
		return true
	return not sec.event.is_empty() and not bool(sec.event.get("done", false)) and sec.event_day == _terr().day


## 사건에 낄 사람: grudge = 「원망」 중 아무나 · leaving = 「떠날 마음」 → 「원망」 → 기분 가장 낮은 사람
func _pick_person(e: Dictionary) -> Dictionary:
	var t: TerritoryLogic = _terr()
	var book: ResidentBook = t.book
	if book.people.is_empty():
		return {}
	match String(e.get("who", "")):
		"grudge":
			var pool: Array[Dictionary] = book.with_attitude("grudge")
			return pool[0] if not pool.is_empty() else {}
		"leaving":
			for att: String in ["leaving", "grudge"]:
				var pool: Array[Dictionary] = book.with_attitude(att)
				if not pool.is_empty():
					return pool[0]
			var sorted: Array[Dictionary] = book.people.duplicate()
			sorted.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return book.mood(a) < book.mood(b))
			return sorted[0]
	return {}


## 그 사람 + 가족 (야반도주는 가족째)
func family_of(p: Dictionary) -> Array[Dictionary]:
	var book: ResidentBook = _terr().book
	var out: Array[Dictionary] = []
	if p.is_empty():
		return out
	out.append(p)
	for id: int in p.get("family", []):
		var other: Dictionary = book.by_id(id)
		if not other.is_empty() and not out.has(other):
			out.append(other)
	return out


## 새벽 (start_day, 의심 사건을 정한 뒤): 오늘 저울 사건 정하기. 「감싸 주기」는 바로 처리하고 보고 한 줄
func morning(lines: Array[String]) -> void:
	var t: TerritoryLogic = _terr()
	var r: TerritoryRules = t.rules
	event = {}
	event_day = t.day
	if forced != "":  # 탈출 행렬 대신 야반도주 (C-162): 저울 조건 · 간격 없이
		var fid: String = forced
		forced = ""
		var fe: Dictionary = data(fid)
		var fp: Dictionary = _pick_person(fe)
		if not fe.is_empty() and (String(fe.get("who", "")) == "" or not fp.is_empty()):
			last_day[fid] = t.day
			event = {"id": fid, "minute": t.rng.randi_range(r.scale_event_from, r.scale_event_to), "person": int(fp.get("id", 0)), "done": false}
			return
	var list: Array[String] = possible()
	if t.realm_money and not r.random_day_windows:  # 새 이야기: 창이 뜨는 것은 뺌 (C-309)
		list = list.filter(func(e_id: String) -> bool: return bool(data(e_id).get("auto", false)))
	if list.is_empty() or t.rng.randf() >= r.scale_event_chance:
		return
	var id: String = list[0]  # 저울 끝 쪽 사건 먼저 (표 순서)
	var e: Dictionary = data(id)
	last_day[id] = t.day
	if bool(e.get("auto", false)):
		lines.append(_auto(e))
		return
	var p: Dictionary = _pick_person(e) if String(e.get("who", "")) != "" else {}
	event = {"id": id, "minute": t.rng.randi_range(r.scale_event_from, r.scale_event_to), "person": int(p.get("id", 0)), "done": false}


## 감싸 주기: 오늘 의심 사건 하나가 없어짐
func _auto(e: Dictionary) -> String:
	var sec: SecretLogic = _terr().secret
	var band_ev: BandEvents = _terr().band_events
	var gone: String = ""
	if band_ev.pending_today():  # 의심 구간 사건 (C-162)도 없앰
		gone = String(band_ev.data(String(band_ev.event.id)).get("name", ""))
		band_ev.event = {}
	else:
		gone = String(sec.event_data(String(sec.event.get("id", ""))).get("text", ""))
		sec.event = {}
	return "%s — %s (오늘 의심 사건 하나가 없어짐%s)" % [e.name, e.text, ": 「%s」" % gone if gone != "" else ""]


## 지금 띄울 사건 (시각이 지났고 아직 안 고름): 표 한 줄 + {text: 이름을 넣은 글, people: 낀 사람 이름}. 없으면 {}
func due() -> Dictionary:
	var t: TerritoryLogic = _terr()
	if event.is_empty() or bool(event.done) or event_day != t.day or t.minute < int(event.minute):
		return {}
	var e: Dictionary = data(String(event.id)).duplicate(true)
	if e.is_empty():
		return {}
	var p: Dictionary = t.book.by_id(int(event.person))
	if String(e.get("who", "")) != "" and p.is_empty():
		event.done = true  # 낀 사람이 그새 떠남: 사건 없음
		return {}
	var text: String = String(e.text)
	if text.contains("%s"):
		text = text % String(p.get("name", ""))
	e.text = text
	return e


## 고를 수 없는 이유 ("" = 고를 수 있음): 금화 · 식량 모자람
func choice_block_reason(choice: Dictionary) -> String:
	var t: TerritoryLogic = _terr()
	if int(choice.get("gold", 0)) < 0 and t.gold < -int(choice.gold):
		return "금화 %d 필요" % -int(choice.gold)
	if int(choice.get("food", 0)) < 0 and t.food < -int(choice.food):
		return "식량 %d 필요" % -int(choice.food)
	return ""


## 버튼에 붙일 효과 미리보기: "저울 +3 · 금화 −20"
static func effect_text(choice: Dictionary) -> String:
	var parts: PackedStringArray = []
	if bool(choice.get("leave", false)):
		parts.append("그 가족 떠남")
	for pair: Array in [["scale", "저울"], ["suspicion", "의심"], ["gold", "금화"], ["food", "식량"]]:
		if int(choice.get(pair[0], 0)) != 0:
			parts.append("%s %+d" % [pair[1], int(choice[pair[0]])])
	if int(choice.get("mood", 0)) != 0:
		var who: String = {"person": "그 사람", "family": "그 가족", "all": "모두"}.get(String(choice.get("mood_who", "all")), "")
		parts.append("%s 기분 %+d (%d일)" % [who, int(choice.mood), int(choice.get("mood_days", 1))])
	return " · ".join(parts) if not parts.is_empty() else "아무 일 없음"


## 사건에 답함 (choice = 선택 id). 결과 문장 (못 고르면 "")
func answer(choice_id: String) -> String:
	var t: TerritoryLogic = _terr()
	if event.is_empty() or bool(event.done):
		return ""
	var e: Dictionary = data(String(event.id))
	var choice: Dictionary = {}
	for c: Dictionary in e.get("choices", []):
		if String(c.id) == choice_id:
			choice = c
	if choice.is_empty() or choice_block_reason(choice) != "":
		return ""
	var name: String = String(e.name)
	var p: Dictionary = t.book.by_id(int(event.person))
	var family: Array[Dictionary] = family_of(p)
	var sus_moved: int = 0
	if int(choice.get("gold", 0)) != 0:
		t.gold += int(choice.gold)
	if int(choice.get("food", 0)) != 0:
		t.food = maxi(t.food + int(choice.food), 0)
	if int(choice.get("mood", 0)) != 0:
		var who: Array[Dictionary] = []
		match String(choice.get("mood_who", "all")):
			"person":
				if not p.is_empty():
					who.append(p)
			"family":
				who = family
			_:
				who.assign(t.book.people)
		for q in who:
			t.book.add_memory_text(q, "scale_" + String(event.id), name, int(choice.mood), int(choice.get("mood_days", 1)))
	if int(choice.get("scale", 0)) != 0:
		t.add_scale(int(choice.scale), name)
	if int(choice.get("suspicion", 0)) != 0:
		var before: int = t.suspicion
		t.secret.add(int(choice.suspicion), name)
		sus_moved = t.suspicion - before
	var gone: String = ""
	if bool(choice.get("leave", false)) and not family.is_empty():
		for q in family:
			t.book.remove(q)
		gone = " %s네 %d명이 영지를 떠났습니다." % [p.name, family.size()]
	event.done = true
	var shown: Dictionary = choice.duplicate()
	if shown.has("suspicion"):
		shown.suspicion = sus_moved  # 저울 단계 · 칙령이 줄인 실제 값
	var line: String = "%s → %s (%s)%s" % [name, choice.label, effect_text(shown), gone]
	if String(choice.get("say", "")) != "":
		line += " " + String(choice.say)
	t._day_report.append(line)
	return line


func to_dict() -> Dictionary:
	return {"event": event.duplicate(), "event_day": event_day, "last_day": last_day.duplicate()}


func load_dict(d: Dictionary) -> void:
	var e: Dictionary = d.get("event", {})
	event = {} if e.is_empty() else {"id": String(e.id), "minute": int(e.minute), "person": int(e.get("person", 0)), "done": bool(e.get("done", false))}
	event_day = int(d.get("event_day", -1))
	last_day.clear()
	var ld: Dictionary = d.get("last_day", {})
	for key: String in ld:
		last_day[key] = int(ld[key])
