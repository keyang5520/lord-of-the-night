class_name BandEvents
extends RefCounted
## 의심 구간 사건 (C-162, day-events.md 8-1): 의심 10구간 (C-161)마다 이웃 영지 · 영지민이 움직이는 낮 사건 15개 (+ 남작의 보고서는 새벽 한 줄).
## 표는 TerritoryRules.band_events. 의심 사건 (8장)과 같은 「하루 0~1개」 자리를 나눠 씀 — SecretLogic.morning이 forced() · pick()을 부름.
## 4일부터, 같은 사건은 5일에 한 번. 창은 영지 화면이 due()를 보고 띄움 (떠 있는 동안 시계가 멈춤). TerritoryLogic이 들고 있고, 화면을 모른다.
## 밤에 걸리는 것 (순례자 늦은 출발 · 은 십자가 길 막힘 · 유인 핀 · 영지 분노)은 런(RunState)이 밤 시작 때 가져감.

## 오늘 사건 {id, minute, person: 영지민 id (0 = 없음), done}. 없으면 {}
var event: Dictionary = {}
var event_day: int = -1
## 사건 id → 마지막으로 나온 날
var last_day: Dictionary = {}
## 순회 수사가 오는 날 (전날 새벽 예고, -1 = 없음)
var friar_day: int = -1
## 순례자를 재운 날 (그 밤 늦게 나감 · 다음 날 갈림길 신앙심 지원자)
var pilgrim_day: int = -1
## 헌금 약속: 이 날까지 다음 헌금 반값, 안 내면 그날 새벽 의심 + (-1 = 없음)
var promise_until: int = -1
## 뱀파이어 건물을 쉬게 한 날
var rest_day: int = -1
## 은 십자가를 그대로 둔 날 (그 밤 출발 칸 옆 길 하나 막힘)
var cross_day: int = -1
## 현상금 사냥꾼을 유인한 날 (그 밤 유인 핀, 밤이 끝나면 정산 · -1 = 없음)
var lure_day: int = -1
## 수도원 밀정 {person, from: 시작한 날, guessed: 마지막으로 지목한 날}. 없으면 {}
var spy: Dictionary = {}
## 이웃 영지 분노 변화 {영지: n} — 런이 밤 시작 때 가져감
var rage: Dictionary = {}
var _t: WeakRef


func _init(territory: TerritoryLogic) -> void:
	_t = weakref(territory)


func _terr() -> TerritoryLogic:
	return _t.get_ref() as TerritoryLogic


func data(id: String) -> Dictionary:
	for e: Dictionary in _terr().rules.band_events:
		if String(e.id) == id:
			return e
	return {}


# ── 후보 ──────────────────────────────────────────────

## 조건 (구간 · 5일 간격 · 4일부터 · 낄 사람 · 사건마다 따로). 날짜 · 간격을 빼고 보려면 any_day. 그날 확률 (chance)은 pick()에서
func condition_met(e: Dictionary, any_day: bool = false) -> bool:
	var t: TerritoryLogic = _terr()
	var id: String = String(e.id)
	if not any_day:
		if t.day < t.rules.band_event_from_day:
			return false
		if last_day.has(id) and t.day - int(last_day[id]) < t.rules.band_event_gap:
			return false
	var b: int = t.secret.band()
	if e.has("band_at_least") and b < int(e.band_at_least):
		return false
	if e.has("band_at_most") and b > int(e.band_at_most):
		return false
	if String(e.get("who", "")) != "" and _pick_person(e, true).is_empty():
		return false
	match id:
		"friar":
			return friar_day < t.day
		"letter":
			return promise_until < 0
		"tithe_demand":
			return not t.secret.crusade_pending()
		"monastery_spy":
			return spy.is_empty()
		"wolf_offer":
			return not t.secret.wolf_offered
		"informant":
			return t.secret.scale_stage() > -2  # 저울 −50↓이면 이 사건 대신 「원망」 밀고 (C-158)
		"bounty_inquiry":
			return lure_day < 0
	return true


## 오늘 나올 수 있는 사건 id (표 순서)
func possible() -> Array[String]:
	var list: Array[String] = []
	for e: Dictionary in _terr().rules.band_events:
		if condition_met(e):
			list.append(String(e.id))
	return list


## 의심 사건에 안 끼는 사람 (C-158): 「숭배」 · 「경애」
func _calm(p: Dictionary) -> bool:
	return not _terr().book.attitude(p) in ["worship", "adore"]


## 사건에 낄 사람. peek = 조건만 볼 때 (무작위 없이 첫 사람)
func _pick_person(e: Dictionary, peek: bool = false) -> Dictionary:
	var t: TerritoryLogic = _terr()
	var book: ResidentBook = t.book
	var pool: Array[Dictionary] = []
	match String(e.get("who", "")):
		"any":
			pool.assign(book.people.filter(_calm))
		"grudge":
			pool = book.with_attitude("grudge")
		"low_mood":
			pool.assign(book.people.filter(func(p: Dictionary) -> bool: return book.mood(p) <= t.rules.band_leave_mood and _calm(p)))
		"pious":
			pool.assign(book.people.filter(func(p: Dictionary) -> bool: return book.has_trait(p, "pious") and _calm(p)))
		"recent":
			pool.assign(recent_people().filter(_calm))
		"low_family":
			pool.assign(book.people.filter(_calm))
			if pool.is_empty():
				return {}
			pool.sort_custom(func(a: Dictionary, c: Dictionary) -> bool: return book.mood(a) < book.mood(c))
			return pool[0]
	if pool.is_empty():
		return {}
	return pool[0] if peek else pool[t.rng.randi_range(0, pool.size() - 1)]


## 최근 (band_recent_days 안에) 들어온 영지민 — 들어온 날은 ResidentBook.add가 「arrived」로 적음
func recent_people() -> Array[Dictionary]:
	var t: TerritoryLogic = _terr()
	var out: Array[Dictionary] = []
	for p in t.book.people:
		if p.has("arrived") and t.day - int(p.arrived) <= t.rules.band_recent_days:
			out.append(p)
	return out


## 그 사람 + 가족
func family_of(p: Dictionary) -> Array[Dictionary]:
	return _terr().scale_events.family_of(p)


# ── 하루 자리 (SecretLogic.morning이 부름) ─────────────

## 새벽: 오늘 사건을 비움
func begin_day() -> void:
	event = {}
	event_day = _terr().day


## 예고된 순회 수사 (전날 새벽 예고): 오늘 의심 사건 자리를 씀. 썼으면 true
func forced(lines: Array[String]) -> bool:
	var t: TerritoryLogic = _terr()
	if friar_day != t.day:
		return false
	friar_day = -1
	_start("friar", {})
	lines.append("세바스: 순회 수사가 마을에 왔습니다. 오늘 낮에 한 바퀴 돈답니다. — 가안")
	return true


## 의심 사건 확률이 맞은 날 (SecretLogic.morning): 구간 사건 후보 중 하나. 자리를 썼으면 true (후보가 없으면 옛 의심 사건)
## 순회 수사는 오늘 예고만 (내일 forced) → 자리를 안 씀. 탈출 행렬은 저울 −50↓이면 저울 사건 「야반도주」로 바뀜 (그날 저울 사건 자리)
func pick(lines: Array[String]) -> bool:
	var t: TerritoryLogic = _terr()
	var list: Array[String] = []
	for id: String in possible():
		if t.rng.randf() < float(data(id).get("chance", 1.0)):
			list.append(id)
	if list.is_empty():
		return false
	var id: String = list[t.rng.randi_range(0, list.size() - 1)]
	var e: Dictionary = data(id)
	match id:
		"friar":
			friar_day = t.day + 1
			lines.append("세바스: 내일 수도원 수사가 마을을 한 바퀴 돈답니다. (순회 수사 방문 예고) — 가안")
			return false
		"exodus":
			if t.secret.scale_stage() <= -2:
				last_day[id] = t.day
				t.scale_events.forced = "night_flight"
				return true
	_start(id, _pick_person(e) if String(e.get("who", "")) != "" else {})
	return true


func _start(id: String, p: Dictionary) -> void:
	var t: TerritoryLogic = _terr()
	var r: TerritoryRules = t.rules
	var e: Dictionary = data(id)
	last_day[id] = t.day
	event = {"id": id, "minute": t.rng.randi_range(int(e.get("from", r.band_event_from)), int(e.get("to", r.band_event_to))), "person": int(p.get("id", 0)), "done": false}
	event_day = t.day


## 오늘 아직 안 고른 사건이 있나 (저울 사건 「감싸 주기」가 없앰)
func pending_today() -> bool:
	return not event.is_empty() and not bool(event.get("done", false)) and event_day == _terr().day


## 지금 띄울 사건 (시각이 지났고 아직 안 고름): 표 한 줄 + {text: 이름을 넣은 글}. 없으면 {}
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
		text = BattleTypes.fill_name(text, String(p.get("name", "")))
	e.text = text
	return e


# ── 고르기 ────────────────────────────────────────────

## 헌금 요구 [낸다]: 지금 헌금 값 × tithe_mult
func _gold_of(choice: Dictionary) -> int:
	if choice.has("tithe_mult"):
		return -roundi(_terr().secret.tithe_cost() * float(choice.tithe_mult))
	return int(choice.get("gold", 0))


## 고를 수 없는 이유 ("" = 고를 수 있음): 금화 모자람
func choice_block_reason(choice: Dictionary) -> String:
	var gold: int = _gold_of(choice)
	if gold < 0 and _terr().gold < -gold:
		return "금화 %d 필요" % -gold
	return ""


## 버튼에 붙일 효과 미리보기: "의심 −5 · 오늘 밤 30분 늦게 나감 …"
func effect_text(choice: Dictionary) -> String:
	var t: TerritoryLogic = _terr()
	var parts: PackedStringArray = []
	match String(choice.get("leave", "")):
		"person":
			parts.append("그 사람 떠남")
		"family":
			parts.append("그 가족 떠남")
	var gold: int = _gold_of(choice)
	if gold != 0:
		parts.append("금화 %+d" % gold)
	for pair: Array in [["suspicion", "의심"], ["scale", "저울"]]:
		if int(choice.get(pair[0], 0)) != 0:
			parts.append("%s %+d" % [pair[1], int(choice[pair[0]])])
	if bool(choice.get("scale_let_go", false)):
		parts.append("저울 %+d" % t.rules.scale_let_go)
	if int(choice.get("mood", 0)) != 0:
		var who: String = {"person": "그 사람", "family": "그 가족", "all": "모두"}.get(String(choice.get("mood_who", "all")), "")
		parts.append("%s 기분 %+d (%d일)" % [who, int(choice.mood), int(choice.get("mood_days", 1))])
	var rg: Dictionary = choice.get("rage", {})
	for realm: String in rg:
		parts.append("%s 분노 %+d" % [String(REALM_SHORT.get(realm, realm)), int(rg[realm])])
	var risk: Dictionary = choice.get("risk", {})
	if not risk.is_empty():
		parts.append("%d%% 의심 %+d" % [roundi(float(risk.chance) * 100), int(risk.suspicion)])
	if choice.has("excuse"):
		parts.append("세바스가 둘러댐: 성공 %d%% → 의심 −%d / 실패 +%d" % [roundi(t.secret.excuse_chance() * 100), t.rules.excuse_success_value, roundi(int(choice.excuse) * t.rules.excuse_fail_mult)])
	if String(choice.get("note", "")) != "":
		parts.append(String(choice.note))
	return " · ".join(parts) if not parts.is_empty() else "아무 일 없음"


const REALM_SHORT: Dictionary = {"west": "서 부족령", "east": "남작령", "south": "수도원령", "north": "드워프"}


## 사건에 답함 (choice = 선택 id). 결과 문장 (못 고르면 "")
func answer(choice_id: String) -> String:
	var t: TerritoryLogic = _terr()
	var r: TerritoryRules = t.rules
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
	var before: int = t.suspicion
	var extra: PackedStringArray = []
	t.gold += _gold_of(choice)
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
			t.book.add_memory_text(q, "band_" + String(event.id), name, int(choice.mood), int(choice.get("mood_days", 1)))
	if int(choice.get("scale", 0)) != 0:
		t.add_scale(int(choice.scale), name)
	if bool(choice.get("scale_let_go", false)):
		t.add_scale(r.scale_let_go, "보내 줌")
	if int(choice.get("suspicion", 0)) != 0:
		t.secret.add(int(choice.suspicion), name)
	var risk: Dictionary = choice.get("risk", {})
	if not risk.is_empty():
		if t.rng.randf() < float(risk.chance):
			t.secret.add(int(risk.suspicion), name)
			extra.append("소문이 났습니다")
		else:
			extra.append("다행히 조용히 지나갔습니다")
	if choice.has("excuse"):
		if t.rng.randf() < t.secret.excuse_chance():
			t.secret.add(-r.excuse_success_value, "핑계")
			t.secret.accomplice_day = t.day
			extra.append("세바스가 그럴듯하게 둘러댔습니다")
		else:
			t.secret.add(roundi(int(choice.excuse) * r.excuse_fail_mult), name)
			extra.append("둘러댄 말이 오히려 의심을 샀습니다")
	var rg: Dictionary = choice.get("rage", {})
	for realm: String in rg:
		rage[realm] = int(rage.get(realm, 0)) + int(rg[realm])
	match String(choice.get("leave", "")):
		"person":
			if not p.is_empty():
				t.book.remove(p)
				extra.append("%s 영지를 떠났습니다" % BattleTypes.josa(String(p.name), "이", "가"))
		"family":
			if not family.is_empty():
				for q in family:
					t.book.remove(q)
				extra.append("%s네 %d명이 영지를 떠났습니다" % [p.name, family.size()])
	var said: String = _do(String(choice.get("do", "")), p)
	if said != "":
		extra.append(said)
	event.done = true
	var line: String = "%s → %s (의심 %+d)" % [name, choice.label, t.suspicion - before]
	if not extra.is_empty():
		line += " " + ". ".join(extra) + "."
	if String(choice.get("say", "")) != "":
		line += " " + String(choice.say)
	t._day_report.append(line)
	return line


## 특별 처리 (표 do). 결과 한 마디 ("" = 없음)
func _do(what: String, p: Dictionary) -> String:
	var t: TerritoryLogic = _terr()
	var r: TerritoryRules = t.rules
	match what:
		"pilgrim":
			pilgrim_day = t.day
			return "오늘 밤은 %d분 늦게 나갑니다" % r.band_pilgrim_minutes
		"promise":
			promise_until = t.day + r.band_promise_days
			return "%d일까지 헌금 값이 반으로 줍니다" % promise_until
		"rest":
			rest_day = t.day
			return "뱀파이어 건물 %d채가 오늘 쉽니다" % t.buildings.filter(func(b: Dictionary) -> bool: return is_vampire(String(b.id))).size()
		"cross":
			cross_day = t.day
			return "오늘 밤 성 옆 길 하나는 못 지나갑니다"
		"tithe":
			t.secret.tithe_day = t.day
			promise_until = -1
		"spy":
			spy = {"person": int(p.get("id", 0)), "from": t.day, "guessed": -1}
			_clue(0)
			return "영지민 일지를 살펴보세요 (영주 집 → 서재에서 지목)"
		"wolf":
			t.secret.wolf_offered = true
			return "서재에 늑대 거래가 열렸습니다"
		"off_day":
			if not p.is_empty():
				p.off_day = t.day
		"lure":
			lure_day = t.day
			return "오늘 밤 성 가까이에 현상금 사냥꾼이 기다립니다"
		"confess":
			return _confess()
		"exodus_go":
			var going: Array[Dictionary] = exodus_people()
			for q in going:
				t.book.remove(q)
			return "%d명이 마을을 떠났습니다" % going.size()
		"exodus_close":
			for q in exodus_people():
				q.eff_cut = r.band_exodus_eff
				q.eff_cut_until = t.day + r.band_exodus_days - 1
			return "짐을 풀지 못한 가족들이 일손을 놓습니다"
	return ""


## 최후의 고해 [세바스가 따라간다]: 50% 의심 − / 50% 예고된 진격이 오늘 밤 (예고 없으면 의심 +)
func _confess() -> String:
	var t: TerritoryLogic = _terr()
	var r: TerritoryRules = t.rules
	var sec: SecretLogic = t.secret
	if t.rng.randf() < r.band_confess_chance:
		sec.add(-r.band_confess_win, "최후의 고해")
		return "세바스가 고해 신부와 오래 이야기했습니다"
	if sec.crusade_pending():
		sec.crusade_day = t.day
		sec.hunters_tonight = true
		return "고해가 새어 나갔습니다. 교단이 오늘 밤 옵니다!"
	sec.add(r.band_confess_miss, "최후의 고해")
	return "고해가 새어 나갔습니다"


## 탈출 행렬에 선 사람들: 기분 낮은 순으로 가족째, 영지민 band_exodus_ratio가 찰 때까지 (「경애」 · 「숭배」 빼고)
func exodus_people() -> Array[Dictionary]:
	var t: TerritoryLogic = _terr()
	var book: ResidentBook = t.book
	var want: int = ceili(book.people.size() * t.rules.band_exodus_ratio)
	var pool: Array[Dictionary] = []
	pool.assign(book.people.filter(_calm))
	pool.sort_custom(func(a: Dictionary, c: Dictionary) -> bool: return book.mood(a) < book.mood(c))
	var out: Array[Dictionary] = []
	for p in pool:
		if out.size() >= want:
			break
		for q in family_of(p):
			if not out.has(q):
				out.append(q)
	return out


## 🦇 뱀파이어 건물 (피 · 혈족 유지비가 있는 건물)
static func is_vampire(building_id: String) -> bool:
	var d: BuildingData = TerritoryLogic.building_data(building_id)
	return d != null and (d.upkeep_blood > 0 or d.upkeep_kin > 0)


## 순회 수사 [쉬게 한다]: 오늘 멈춘 건물인가
func resting(b: Dictionary) -> bool:
	return rest_day == _terr().day and is_vampire(String(b.id))


# ── 수도원 밀정 ───────────────────────────────────────

func _clue(i: int) -> void:
	var t: TerritoryLogic = _terr()
	var p: Dictionary = t.book.by_id(int(spy.get("person", 0)))
	var clues: PackedStringArray = t.rules.band_spy_clues
	if p.is_empty() or i < 0 or i >= clues.size():
		return
	t.book.add_log(p, clues[i])


## 지목할 수 있나 ("" = 됨)
func accuse_block() -> String:
	if spy.is_empty():
		return "밀정 소식이 없음"
	if int(spy.get("guessed", -1)) == _terr().day:
		return "오늘은 이미 지목함"
	return ""


## 지목 후보: 가장 최근에 들어온 영지민 band_spy_pick명 (밀정은 늘 낌)
func accuse_candidates() -> Array[Dictionary]:
	var t: TerritoryLogic = _terr()
	var list: Array[Dictionary] = []
	list.assign(t.book.people.duplicate())
	list.sort_custom(func(a: Dictionary, c: Dictionary) -> bool: return int(a.get("arrived", 0)) > int(c.get("arrived", 0)) or (int(a.get("arrived", 0)) == int(c.get("arrived", 0)) and int(a.id) > int(c.id)))
	list = list.slice(0, t.rules.band_spy_pick)
	var real: Dictionary = t.book.by_id(int(spy.get("person", 0)))
	if not real.is_empty() and not list.has(real):
		list[-1] = real
	list.sort_custom(func(a: Dictionary, c: Dictionary) -> bool: return int(a.id) < int(c.id))
	return list


## 밀정 지목 (서재): 맞히면 의심 − · 남 분노 − · 그 사람 떠남 / 틀리면 그 사람 기분 − · 저울 −. 결과 문장
func accuse(person_id: int) -> String:
	var t: TerritoryLogic = _terr()
	var r: TerritoryRules = t.rules
	var p: Dictionary = t.book.by_id(person_id)
	if accuse_block() != "" or p.is_empty():
		return ""
	if person_id == int(spy.person):
		spy = {}
		var before: int = t.suspicion
		t.secret.add(-r.band_spy_right, "밀정")
		rage["south"] = int(rage.get("south", 0)) - r.band_spy_rage
		t.book.remove(p)
		var line: String = "수도원 밀정은 %s. 묵주와 수첩을 두고 밤길로 떠났습니다. (의심 %+d · 수도원령 분노 −%d) — 가안" % [BattleTypes.josa(String(p.name), "이었습니다", "였습니다"), t.suspicion - before, r.band_spy_rage]
		t._day_report.append(line)
		return line
	spy.guessed = t.day
	t.book.add_memory_text(p, "band_spy_wrong", "밀정으로 몰림", -r.band_spy_wrong_mood, r.band_spy_wrong_days)
	t.add_scale(-r.band_spy_wrong_scale, "밀정 지목")
	var wrong: String = "%s 밀정이 아니었습니다. 억울한 눈으로 영주 집을 봅니다. (그 사람 기분 −%d · 저울 −%d) — 가안" % [BattleTypes.josa(String(p.name), "은", "는"), r.band_spy_wrong_mood, r.band_spy_wrong_scale]
	t._day_report.append(wrong)
	return wrong


# ── 새벽 · 밤 ─────────────────────────────────────────

## 하루 끝 (SecretLogic.daily, 의심 내역 줄 전에): 헌금 약속 기한 · 밀정 단서 / 기한 · 유인했는데 밤이 없었음
func daily(report: Array[String]) -> void:
	var t: TerritoryLogic = _terr()
	var r: TerritoryRules = t.rules
	var sec: SecretLogic = t.secret
	if promise_until >= 0 and t.day >= promise_until:
		promise_until = -1
		sec.add(r.band_promise_miss, "헌금 약속")
		report.append("수도원에 약속한 헌금을 내지 않았습니다. 다음 편지는 오지 않을 겁니다. (의심 +%d) — 가안" % r.band_promise_miss)
	if not spy.is_empty():
		var k: int = t.day - int(spy.from)
		if t.book.by_id(int(spy.person)).is_empty():
			spy = {}
		elif k >= r.band_spy_days - 1:
			spy = {}
			sec.add(r.band_spy_miss, "밀정")
			report.append("수도원 밀정을 끝내 찾지 못했습니다. 수도원에 편지가 갔답니다. (의심 +%d) — 가안" % r.band_spy_miss)
		else:
			_clue(k + 1)
	if lure_day >= 0:  # 유인했는데 밤에 나가지 않음
		lure_day = -1
		sec.add(r.band_lure_miss, "현상금 사냥꾼")
		report.append("유인한 현상금 사냥꾼을 만나지 않았습니다. 그가 마을에 소문을 퍼뜨렸습니다. (의심 +%d) — 가안" % r.band_lure_miss)


## 오늘 밤에 걸리는 것 (런이 밤 시작 때): 늦게 나가는 분 · 은 십자가 · 유인 핀
func tonight_late() -> int:
	return _terr().rules.band_pilgrim_minutes if pilgrim_day == _terr().day else 0


func tonight_cross() -> bool:
	return cross_day == _terr().day


func tonight_lure() -> bool:
	return lure_day == _terr().day


## 밤 끝 (RunState.end_night_map): 유인 핀 정산. 이기면 의심 − · 수배서 조각 +1 / 아니면 의심 +
func night_lure(won: bool, notes: Array[String]) -> void:
	var t: TerritoryLogic = _terr()
	var r: TerritoryRules = t.rules
	if lure_day < 0:
		return
	lure_day = -1
	var before: int = t.suspicion
	if won:
		t.secret.add(-r.band_lure_win, "현상금 사냥꾼")
		t.secret.bounty_scraps += 1
		notes.append("유인한 현상금 사냥꾼을 쓰러뜨렸습니다. 품에서 수배서 조각이 나왔습니다. (의심 %+d · 조각 %d/%d) — 가안" % [t.suspicion - before, t.secret.bounty_scraps, r.bounty_scraps_burn])
	else:
		t.secret.add(r.band_lure_miss, "현상금 사냥꾼")
		notes.append("유인한 현상금 사냥꾼을 놓쳤습니다. (의심 %+d) — 가안" % (t.suspicion - before))


## 이웃 영지 분노 변화를 가져감 (런)
func take_rage() -> Dictionary:
	var out: Dictionary = rage.duplicate()
	rage.clear()
	return out


# ── 저장 ──────────────────────────────────────────────

func to_dict() -> Dictionary:
	return {"event": event.duplicate(), "event_day": event_day, "last_day": last_day.duplicate(), "friar_day": friar_day, "pilgrim_day": pilgrim_day,
		"promise_until": promise_until, "rest_day": rest_day, "cross_day": cross_day, "lure_day": lure_day, "spy": spy.duplicate(), "rage": rage.duplicate()}


func load_dict(d: Dictionary) -> void:
	var e: Dictionary = d.get("event", {})
	event = {} if e.is_empty() else {"id": String(e.id), "minute": int(e.minute), "person": int(e.get("person", 0)), "done": bool(e.get("done", false))}
	event_day = int(d.get("event_day", -1))
	last_day.clear()
	var ld: Dictionary = d.get("last_day", {})
	for key: String in ld:
		last_day[key] = int(ld[key])
	friar_day = int(d.get("friar_day", -1))
	pilgrim_day = int(d.get("pilgrim_day", -1))
	promise_until = int(d.get("promise_until", -1))
	rest_day = int(d.get("rest_day", -1))
	cross_day = int(d.get("cross_day", -1))
	lure_day = int(d.get("lure_day", -1))
	var s: Dictionary = d.get("spy", {})
	spy = {} if s.is_empty() else {"person": int(s.person), "from": int(s.from), "guessed": int(s.get("guessed", -1))}
	rage.clear()
	var rg: Dictionary = d.get("rage", {})
	for key: String in rg:
		rage[key] = int(rg[key])
