class_name GateLogic
extends RefCounted
## 갈림길 면접 (residents.md 9장, screens.md ⑲, C-020): 매일 06:00 새벽 정산 다음 지원자가 한 명씩 → 받기 (노는 영지민으로, 집은 빈 침대가 있으면 저절로, C-241) / 돌려보내기.
## 사람은 늘 면접으로 들어와요 (예전 매일 이주민 +2를 없앰). TerritoryLogic이 들고 있고, 화면을 모른다.
## 지원자: {kind: normal · suspicious · companion, person: 영지민 사전 (아직 명단 밖, 동료는 {}), unit: 동료 유닛 id,
##   sus_id: 수상한 지원자 id (garlic · clerk), title, quote, whisper, tip, suspicion, until: 떠나는 때 (clock()과 같은 분, 0 = 안 떠남, C-296)}
## 부부로 온 둘은 카드가 따로 (couple_up): couple 같은 열쇠 · mate_name 짝 이름 · mate_id 먼저 받은 짝의 영지민 번호 (0 = 아직 카드) · split 짝을 돌려보냈거나 짝이 떠남

## 기다리다 떠난 사람의 사건 기록 끝말 (C-296)
const LEFT_TEXT: String = " 기다리다 떠났습니다."
const TABLE_PATH: String = "res://data/territory/gate.tres"
## 오늘 남은 지원자 (앞에서부터 한 명씩)
var applicants: Array[Dictionary] = []
## 면접을 연 날 (-1 = 아직). 그날 다시 열면 남은 지원자 그대로
var gate_day: int = -1
var total_today: int = 0
var accepted_today: int = 0
## C-076: 1일 떠돌이가 아직 갈림길에 오지 않음 (아침엔 비어 있고, 벌목장 · 첫 완공 · 10:00에 arrive_wanderers)
var wanderers_waiting: bool = false
## C-339 전 저장에만: 빈 침대가 없어 미뤄 둔 사람 수. 다음 아침에 한 번 더 오고 끝 (새로 쌓지 않음)
var turned_away: int = 0
## 면접으로 오는 동료 {유닛 id: 날} — 런이 정함 (RunPlan.interview_recruits). 화면이 들어올 때마다 넣어 줌, 저장 안 함
var offers: Dictionary = {}
## 이미 카드로 나온 동료 (다시 안 나옴)
var offered: Array[String] = []
## 돌려보낸 동료가 다시 오는 날 {유닛 id: 날} (companion-roster.md: 볼크는 4일 면접에 다시 옴)
var retry: Dictionary = {}
## 받은 동료 → 화면이 런에 넘김 (take_joined)
var joined: Array[String] = []
## 받은 모험가 지원자 (C-099): [{star, job, name}] — 화면이 런에 넘김 (take_hunters)
var joined_hunters: Array[Dictionary] = []
## 구인 공고 (C-186, 선술집): 붙인 날 · 사람이 올 분 (−1 = 다 옴) · 고른 솜씨 ("" = 안 고름)
var notice_day: int = -1
var notice_at: int = -1
var notice_skill: String = ""
## 그날 붙인 공고 수 (C-192: 선술집 3레벨은 하루 두 번)
var notice_count: int = 0
## 서장 동안엔 숙련 지원자가 안 옴 (화면이 넣어 줌, 저장 안 함)
var opening: bool = false
var table: GateTable
var _t: WeakRef


func _init(territory: TerritoryLogic) -> void:
	_t = weakref(territory)
	table = load(TABLE_PATH)


func _terr() -> TerritoryLogic:
	return _t.get_ref()


func _pick(list: Array) -> String:
	return String(list[_terr().rng.randi_range(0, list.size() - 1)]) if not list.is_empty() else ""


# ── 열기 ──────────────────────────────────────────────

## 지금 갈림길에서 기다리는 사람 수 (부부 카드는 2, 아직 안 온 1일 떠돌이는 0) — 면접 종 (C-220). 새로 열지 않음
func waiting() -> int:
	if wanderers_waiting:
		return 0
	return applicants.size()


## 갈림길에 면접 볼 사람이 있음 (오늘 아침 면접을 아직 안 열었으면 열어 봄 — 아무도 없는 날이 대부분)
func pending() -> bool:
	open_today()
	return not applicants.is_empty()


## 오늘 면접을 엶 (하루 한 번): 1일은 떠돌이를 기다리고, 다른 날은 올 날이 된 동료를 앞에. 보통 지원자는 morning_plan. 지원자 목록
func open_today() -> Array[Dictionary]:
	var t: TerritoryLogic = _terr()
	if gate_day == t.day:
		return applicants
	gate_day = t.day
	accepted_today = 0
	total_today = applicants.size()  # 어제 못 정한 사람은 떠날 때까지 기다림 (C-220 · C-296)
	if t.day == 1 and t.rules.start_wanderers > 0:  # 1일: 정해진 떠돌이 3명만 (2026-12-09). 아침엔 아직 안 옴 (C-076)
		wanderers_waiting = not t.book.wanderer_specials().is_empty()
		return applicants
	for unit_id: String in offers:
		if companion_due(unit_id):
			offered.append(unit_id)
			applicants.insert(2 if applicants.size() > 1 and is_couple(applicants[0]) and _mate_card(applicants[0]) == applicants[1] else mini(1, applicants.size()), _make_companion(unit_id))  # 부부 사이에는 안 끼움
	total_today = applicants.size()
	_stamp()
	return applicants


## C-076: 1일 떠돌이 3명이 갈림길에 옴 (TerritoryLogic.wanderers_ready가 정한 때). 왔으면 true
func arrive_wanderers() -> bool:
	var t: TerritoryLogic = _terr()
	open_today()
	if not wanderers_waiting:
		return false
	wanderers_waiting = false
	var specials: Array[Dictionary] = t.book.wanderer_specials()  # 첫 건축공(start) 빼고 (C-063)
	var list: Array[Dictionary] = []
	for i in mini(t.rules.start_wanderers, specials.size()):
		list.append(_make_wanderer(specials[i]))
	for i in list.size():
		applicants.insert(i, list[i])  # 먼저 와 있던 지원자가 있어도 떠돌이가 앞
	total_today += list.size()
	return not list.is_empty()


## 1일 첫 면접 (떠돌이)이 아직 안 끝남: 아직 안 왔거나, 와서 카드가 남아 있음 (C-076: 늦은 지원자는 그 뒤로)
func first_interview_pending() -> bool:
	return wanderers_waiting or applicants.any(func(a: Dictionary) -> bool: return a.kind == "wanderer")


## 새 이야기 (C-308): 새벽에 정해진 수가 갈림길에 옴 (rules.gate_plan). 집이 없어도 옴 (C-339, 받으면 노숙). 문장 ("" = 없음)
func morning_plan() -> String:
	var t: TerritoryLogic = _terr()
	var r: TerritoryRules = t.rules
	if t.day <= 1:
		return ""
	var plan: int = r.gate_plan[t.day - 1] if t.day <= r.gate_plan.size() else r.gate_plan_after
	if plan > 0:
		plan = maxi(plan + clampi(int(t.secret.scale_effect("applicants", 0)) + mini(int(t.secret.band_effect("applicants", 0)), 0), -1, 1), 0)
	plan = maxi(plan + t.secret.applicant_change(t.day), 0)  # 감찰 등급 (S · A면 이레 동안 더, C 아침 식사 다음 날은 덜)
	plan += turned_away
	turned_away = 0
	open_today()
	if plan == 0:
		return ""
	var fresh: Array[Dictionary] = []
	for i in plan:
		fresh.append(_make_skilled() if t.rng.randf() < r.skilled_applicant_chance else _make_normal(["m", "f"][i % 2]))
	if t.day == 3 and plan == 2 and fresh.all(func(a: Dictionary) -> bool: return a.kind == "normal"):  # 3일은 부부 한 쌍
		couple_up(fresh[0], fresh[1])
	applicants.append_array(fresh)
	if t.day >= r.suspicious_from_day and not table.suspicious.is_empty() and t.rng.randf() < r.suspicious_chance / 2.0:
		applicants.append(_make_suspicious(table.suspicious[t.rng.randi_range(0, table.suspicious.size() - 1)]))
	total_today = applicants.size()
	_stamp()
	return "갈림길에 %s 사람이 %d명 왔습니다." % [r.gate_plan_why.get(t.day, "일자리를 찾는"), plan]


# ── 부부로 온 둘 ──────────────────────────────────────

## 두 지원자를 부부로 묶음 (카드는 한 사람에 한 장)
static func couple_up(a: Dictionary, b: Dictionary) -> void:
	for pair: Array in [[a, b], [b, a]]:
		pair[0].couple = "pair_%d" % int(a.person.id)
		pair[0].mate_name = String(pair[1].person.name)
		pair[0].mate_id = 0
		pair[0].split = false


## 부부로 온 보통 지원자인가 (1일 떠돌이는 따로, accept_wanderers)
static func is_couple(a: Dictionary) -> bool:
	return a.kind == "normal" and String(a.get("couple", "")) != ""


## 아직 카드로 기다리는 짝 ({} = 없음)
func _mate_card(a: Dictionary) -> Dictionary:
	if is_couple(a):
		for o in applicants:
			if is_couple(o) and o.couple == a.couple and int(o.person.id) != int(a.person.id):
				return o
	return {}


## 먼저 받아서 지금 영지에 사는 짝 ({} = 없음)
func _mate_here(a: Dictionary) -> Dictionary:
	return _terr().book.by_id(int(a.mate_id)) if is_couple(a) and int(a.get("mate_id", 0)) != 0 else {}


## 카드의 짝 줄 ("" = 부부가 아님 · 받은 짝이 그 사이 영지를 떠남)
func couple_text(a: Dictionary) -> String:
	if not is_couple(a):
		return ""
	if bool(a.get("split", false)):
		return "짝과 헤어짐 · 받으면 %s" % _split_text()
	if _mate_card(a).is_empty() and _mate_here(a).is_empty():
		return ""
	return "♥ %s 부부" % BattleTypes.josa(String(a.mate_name), "과", "와")


## 돌려보내면 먼저 받은 짝이 치르는 값 「한스 기분 −30 (10일)」 ("" = 없음)
func reject_text(a: Dictionary) -> String:
	var mate: Dictionary = _mate_here(a)
	return "%s %s" % [mate.name, _split_text()] if not mate.is_empty() else ""


func _split_text() -> String:
	var r: TerritoryRules = _terr().rules
	return "기분 −%d (%d일)" % [absi(r.couple_split_mood), r.couple_split_days]


## 이 지원자를 안 받게 됨 (돌려보냄 · 기다리다 떠남, 명단에서 뺀 뒤에 부름): 받은 짝은 슬퍼하고, 기다리는 짝은 헤어진 카드가 됨
func _part(a: Dictionary) -> void:
	var card: Dictionary = _mate_card(a)
	if not card.is_empty():
		card.split = true
		return
	var mate: Dictionary = _mate_here(a)
	if not mate.is_empty():
		_terr().book.add_split(mate)


## 이 동료가 오늘 갈림길에 오나: 정한 날(돌려보냈으면 다시 오는 날)이 됐고, 필요한 건물이 있음 (마르타 = 식당을 지은 다음 날 면접)
func companion_due(unit_id: String) -> bool:
	var t: TerritoryLogic = _terr()
	if offered.has(unit_id) or not offers.has(unit_id):
		return false
	if t.day < int(retry.get(unit_id, offers[unit_id])):
		return false
	var needs: String = String(Dictionary(table.companions.get(unit_id, {})).get("needs", ""))
	return needs == "" or t.count_built(needs) > 0


func _make_normal(gender: String) -> Dictionary:
	var special: Dictionary = {"gender": gender} if gender != "" else {}
	var p: Dictionary = _terr().book.make("migrant", "human", special)
	return {"kind": "normal", "person": p, "unit": "", "sus_id": "", "title": "", "quote": _pick(table.quotes.get(top_skill(p), [])),
		"whisper": _pick(table.whispers.get(p.taste, [])), "tip": "", "suspicion": 0}


## 숙련 지원자 (C-186): ★3 솜씨 하나 · 특성 하나. 계약금을 내고 받으면 징세소가 없어도 일하는 날 품삯 (C-317). skill을 주면 그 솜씨
func _make_skilled(skill: String = "") -> Dictionary:
	var t: TerritoryLogic = _terr()
	var id: String = skill if skill != "" else ResidentBook.SKILL_IDS[t.rng.randi_range(0, ResidentBook.SKILL_IDS.size() - 1)]
	var a: Dictionary = _make_normal("")
	a.person.skills = {id: 3}
	a.person.grade = "skilled"
	while (a.person.traits as Array).size() > 1:
		(a.person.traits as Array).pop_back()
	if (a.person.traits as Array).is_empty():
		(a.person.traits as Array).append("diligent")
	a.quote = _pick(table.quotes.get(id, []))
	a.fee = t.rules.skilled_signing_fee
	return a


# ── 구인 공고 (C-186, 선술집) ─────────────────────────

## 주인장이 있는 선술집 가운데 가장 높은 레벨 (0 = 없음, C-192)
func notice_level() -> int:
	var t: TerritoryLogic = _terr()
	var best: int = 0
	for b in t.buildings:
		if b.id == "tavern" and t.is_on(b) and not t.book.seated(b.uid).is_empty():
			best = maxi(best, int(b.get("level", 1)))
	return best


## 오늘 이미 붙인 공고 수
func notices_today() -> int:
	return notice_count if notice_day == _terr().day else 0


## 하루에 붙일 수 있는 공고 수 (선술집 레벨)
func notice_limit() -> int:
	var table_n: PackedInt32Array = _terr().rules.notice_per_day
	return table_n[clampi(notice_level(), 1, table_n.size()) - 1]


## nth번째 공고 (0 = 첫 공고)의 지원자 수 [적게, 많게] · 두 번째부터는 덤 없음
func notice_people(nth: int) -> Array[int]:
	var r: TerritoryRules = _terr().rules
	var extra: int = r.notice_extra[clampi(notice_level(), 1, r.notice_extra.size()) - 1] if nth == 0 else 0
	return [r.hire_notice_min + extra, r.hire_notice_max + extra]


func notice_skilled() -> float:
	var r: TerritoryRules = _terr().rules
	return r.notice_skilled_chance[clampi(notice_level(), 1, r.notice_skilled_chance.size()) - 1]


func notice_cost(skill: String = "") -> int:
	var r: TerritoryRules = _terr().rules
	return r.hire_notice_cost + (r.hire_notice_skill_cost if skill != "" else 0) + (r.notice_again_cost if notices_today() > 0 else 0)


## 공고를 못 붙이는 이유 ("" = 됨)
func notice_block(skill: String = "") -> String:
	var t: TerritoryLogic = _terr()
	if t.count_on("tavern") == 0:
		return "선술집이 있어야 해요"
	if notice_level() == 0:
		return "선술집에 주인장이 있어야 해요"
	if notices_today() >= notice_limit():
		return "오늘은 이미 공고를 붙였어요 (하루 %s)" % ("한 번" if notice_limit() == 1 else "%d번" % notice_limit())
	if notices_today() > 0 and notice_at >= 0:
		return "앞 공고를 보고 올 사람을 기다리는 중이에요"
	if t.minute >= t.work_end() - 30:
		return "오늘은 늦었어요 (내일 아침에)"
	if t.gold < notice_cost(skill):
		return "금화가 모자랍니다"
	return ""


## 공고를 붙임: 3시간 안에 갈림길로 1~2명 (선술집 2레벨부터 첫 공고 +1). 결과 문장
func post_notice(skill: String = "") -> String:
	var t: TerritoryLogic = _terr()
	if notice_block(skill) != "":
		return ""
	t.wages.tag("spent", "구인 공고")
	t.gold -= notice_cost(skill)
	notice_count = notices_today() + 1
	notice_day = t.day
	notice_skill = skill
	notice_at = mini(t.minute + t.rng.randi_range(30, t.rules.hire_notice_hours * 60), t.work_end())
	return "선술집에 구인 공고를 붙였습니다.%s %d시간 안에 사람이 올 겁니다." % [" (%s)" % t.book.table.skills.get(skill, skill) if skill != "" else "", t.rules.hire_notice_hours]


## 10분마다: 공고를 보고 온 사람. 면접이 밀려 있어도 옴. 문장 ("" = 아직)
func notice_tick() -> String:
	var t: TerritoryLogic = _terr()
	if notice_at < 0 or notice_day != t.day or t.minute < notice_at:
		return ""
	notice_at = -1
	open_today()
	var people: Array[int] = notice_people(notice_count - 1)
	var n: int = t.rng.randi_range(people[0], people[1])
	var skilled: float = notice_skilled()
	for i in n:
		var want: String = notice_skill if i == 0 else ""
		var a: Dictionary = _make_skilled(want) if not opening and t.rng.randf() < skilled else _make_normal("")
		if want != "":
			var had: String = top_skill(a.person)  # 솜씨는 하나: 고른 솜씨로 바꿈 (★은 원래 ★과 ★2 가운데 높은 쪽)
			a.person.skills = {want: maxi(int((a.person.skills as Dictionary).get(had, 0)), 2)}
			if had != want:
				a.quote = _pick(table.quotes.get(want, []))
		a.notice = true
		applicants.append(a)
	total_today += n
	_stamp()
	return "구인 공고를 보고 %d명이 갈림길에 왔습니다." % n


## 1일 아침 떠돌이 (residents.tres special): 솜씨 · 특성 · 나이 · 피 맛이 늘 같음. 받으면 일 없음 · 기본 집 (빈 침대 없으면 노숙)
func _make_wanderer(special: Dictionary) -> Dictionary:
	var p: Dictionary = _terr().book.make(String(special.get("origin", "native")), "human", special)
	p.satiety = 70
	return {"kind": "wanderer", "person": p, "unit": "", "sus_id": "", "title": "", "quote": String(special.get("quote", "")),
		"whisper": _pick(table.whispers.get(p.taste, [])), "tip": "", "suspicion": 0, "couple": String(special.get("couple", ""))}


## 떠돌이를 모두 받음 (돌려보내기 없음). 같은 couple끼리는 가족 (한스 · 그레타 부부). 받은 문장들
func accept_wanderers() -> Array[String]:
	var t: TerritoryLogic = _terr()
	var lines: Array[String] = []
	var couples: Dictionary = {}
	var i: int = 0
	while i < applicants.size():
		var a: Dictionary = applicants[i]
		if a.kind != "wanderer":
			i += 1
			continue
		var p: Dictionary = a.person
		var home: int = AUTO_HOME
		for partner: Dictionary in couples.get(String(a.get("couple", "")), []):  # 부부는 먼저 들어간 짝의 집에 자리가 있으면 그 집
			if int(partner.home) != 0 and home_choices(a).any(func(c: Dictionary) -> bool: return int(c.uid) == int(partner.home)):
				home = int(partner.home)
		lines.append(accept(i, home))  # 그 밖엔 기본 집: 빈 침대가 있으면 바로 그 집, 없으면 노숙 (자동 대상)
		if String(a.get("couple", "")) != "":
			couples[a.couple] = couples.get(a.couple, []) + [p]
	for key: String in couples:
		var pair: Array = couples[key]
		for x: Dictionary in pair:
			for y: Dictionary in pair:
				if x != y and not (x.family as Array).has(y.id):
					(x.family as Array).append(y.id)
		if pair.size() == 2 and String(pair[0].gender) != String(pair[1].gender):  # 부부 (C-256)
			pair[0].spouse = int(pair[1].id)
			pair[1].spouse = int(pair[0].id)
	t.book.assign_homes()
	return lines


## 모험가 지원자를 받을 수 있나: 길드가 있으면 (자리가 차 있으면 한 명을 내보내고 받음, C-121)
func hunter_room_free() -> bool:
	return _terr().hunter_room_free > 0


## 받은 모험가 지원자 (한 번만)
func take_hunters() -> Array[Dictionary]:
	var list: Array[Dictionary] = joined_hunters.duplicate()
	joined_hunters.clear()
	return list


func _make_suspicious(data: Dictionary) -> Dictionary:
	var p: Dictionary = _terr().book.make("migrant")
	var trait_id: String = String(data.get("trait", ""))
	if trait_id != "" and not (p.traits as Array).has(trait_id):
		if (p.traits as Array).is_empty():
			(p.traits as Array).append(trait_id)
		else:
			p.traits[0] = trait_id
	var skill: String = top_skill(p)
	p.skills[skill] = maxi(int(p.skills[skill]), int(data.get("stars", 1)))
	return {"kind": "suspicious", "person": p, "unit": "", "sus_id": String(data.id), "title": String(data.get("title", "")), "quote": String(data.get("quote", "")),
		"whisper": String(data.get("whisper", "")), "tip": String(data.get("tip", "")), "suspicion": int(data.get("suspicion", 0))}


func _make_companion(unit_id: String) -> Dictionary:
	var data: Dictionary = table.companions.get(unit_id, {})
	var t: TerritoryLogic = _terr()
	if t.first_days:  # C-026 · C-064: 보통 지원자 모양 → 받으면 영지민, 받은 다음 날 18:00에 동료로 드러남
		var hidden: Dictionary = data.get("hidden", {})
		var p: Dictionary = t.book.make("migrant", "human", {"name": String(hidden.get("name", unit_id)), "gender": String(hidden.get("gender", "m")),
			"skills": hidden.get("skills", {"smith": 3}), "traits": hidden.get("traits", [])})
		p.companion_id = unit_id
		p.companion_since = t.day
		return {"kind": "hidden", "person": p, "unit": unit_id, "sus_id": "", "title": "", "quote": String(hidden.get("quote", "")),
			"whisper": String(hidden.get("whisper", "")), "tip": "", "suspicion": 0}
	var unit: UnitData = Units.of(unit_id)
	return {"kind": "companion", "person": {}, "unit": unit_id, "sus_id": "", "title": String(data.get("name", unit.display_name if unit != null else unit_id)),
		"quote": String(data.get("quote", "")), "whisper": String(data.get("whisper", "")), "tip": String(data.get("tip", "동료로 합류")), "suspicion": 0}


# ── 카드에 보이는 것 ──────────────────────────────────

## 가장 높은 솜씨 id (같으면 앞의 것)
static func top_skill(p: Dictionary) -> String:
	var best: String = ""
	for key: String in p.get("skills", {}):
		if best == "" or int(p.skills[key]) > int(p.skills[best]):
			best = key
	return best


## 들어갈 수 있는 집: [{uid, text, heart, sleep}] (잠 회복이 좋은 집 먼저, C-068). ♥ = 두 사람짜리 집에 반대 성별 영지민이 혼자 삶 (짝, C-062 · 글자만)
func home_choices(a: Dictionary) -> Array[Dictionary]:
	var t: TerritoryLogic = _terr()
	var list: Array[Dictionary] = []
	if a.kind == "companion":
		return list
	for b in t.buildings:
		if not t.is_home(b):
			continue
		var data: BuildingData = TerritoryLogic.building_data(b.id)
		var living: Array[Dictionary] = t.book.residents_of(b.uid)
		var beds: int = t.home_beds(b)
		if t.book.living_in(int(b.uid)) >= beds:
			continue
		var heart: bool = beds == 2 and data.rooms <= 1 and living.size() == 1 and String(living[0].gender) != String(a.person.gender)
		var text: String = "%s (%d/%d)" % [t.home_name(b), t.book.living_in(int(b.uid)), beds]
		if not living.is_empty():  # ♥는 서로 좋아하는 사이에만 (C-256): 글은 이름만
			text += " · " + ", ".join(living.map(func(o: Dictionary) -> String: return o.name))
		var sleep: int = t.home_sleep(b)
		list.append({"uid": b.uid, "text": text, "heart": heart, "sleep": sleep, "free": beds - t.book.living_in(int(b.uid))})
	list.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return int(x.sleep) > int(y.sleep) if int(x.sleep) != int(y.sleep) else int(x.uid) < int(y.uid))
	return list


## 기본으로 골라 둘 집: 잠 회복이 좋은 빈 침대 먼저, 없으면 0 (집 없이 = 노숙, C-068).
## 부부: 먼저 받은 짝의 집에 자리가 있으면 그 집 · 짝이 아직 기다리면 침대가 둘 빈 집 먼저
func default_home(a: Dictionary) -> int:
	var list: Array[Dictionary] = home_choices(a)
	var mate: Dictionary = _mate_here(a)
	var pair_waits: bool = not _mate_card(a).is_empty()
	for c: Dictionary in list:
		if (not mate.is_empty() and int(c.uid) == int(mate.home)) or (pair_waits and int(c.free) >= 2):
			return int(c.uid)
	return int(list[0].uid) if not list.is_empty() else 0


## 받으면 바닥에서 자게 되는 카드에 붙는 한 줄 (C-339, "" = 침대가 됨 · 영지민이 아님)
func rough_text(a: Dictionary) -> String:
	if a.kind in ["companion", "hunter"]:
		return ""
	if _terr().free_adult_beds() > 0:
		return ""
	return "빈 침대가 없어 바닥에서 잡니다 (기분 %d)" % _terr().rules.mood_values.slept_rough


# ── 기다리다 떠나기 (C-296) ───────────────────────────

## 지금 때: 날 × 1440 + 06:00부터 센 분
func clock() -> int:
	var t: TerritoryLogic = _terr()
	return t.day * 1440 + t.minute


## 떠나는 때가 없는 지원자에게 넣음 (이미 있으면 그대로). 1일 떠돌이는 0 = 안 떠남
func _stamp() -> void:
	for a in applicants:
		if not a.has("until"):
			a.until = 0 if a.kind == "wanderer" else clock() + _terr().rules.gate_wait_hours * 60


## 10분마다 · 새벽: 다 기다린 사람이 떠남 (벌 없음). 카드마다 문장
func leave_tick() -> Array[String]:
	_stamp()
	var lines: Array[String] = []
	var i: int = 0
	while i < applicants.size():
		var a: Dictionary = applicants[i]
		if int(a.until) <= 0 or int(a.until) > clock():
			i += 1
			continue
		if a.kind in ["companion", "hidden"]:
			reject(i)  # 옛 동료 카드는 이틀 뒤 다시 옴
		else:
			applicants.remove_at(i)
			_part(a)
		total_today = maxi(total_today - 1, 0)
		var who: String = String(a.title) if a.kind == "companion" else String(a.person.name)
		lines.append(BattleTypes.josa(who, "이", "가") + LEFT_TEXT)
	return lines


## 곧 떠난다고 알릴 때가 됐나: 떠나기 3시간 전, 18:00 뒤에 떠날 사람은 그날 15:00부터 (사냥 나가기 전에 보이게)
func leaving(a: Dictionary) -> bool:
	var until: int = int(a.get("until", 0))
	if until <= 0:
		return false
	var dusk: int = until - until % 1440 + _terr().rules.dusk_minute
	return clock() >= mini(until, dusk) - _terr().rules.gate_wait_warn_hours * 60


## 곧 떠날 사람: {people: 가장 먼저 떠나는 때에 떠날 사람 수, until: 그때}. 없으면 {}
func leaving_soon() -> Dictionary:
	var soon: Dictionary = {}
	for a in applicants:
		if not leaving(a):
			continue
		if soon.is_empty() or int(a.until) < int(soon.until):
			soon = {"people": 0, "until": int(a.until)}
		if int(a.until) == int(soon.until):
			soon.people += 1
	return soon


## 「내일 10:00까지 기다립니다」 ("" = 안 떠나는 사람). 06:00부터 세는 시계라 자정 = 1080분
func wait_text(a: Dictionary) -> String:
	var until: int = int(a.get("until", 0))
	if until <= 0:
		return ""
	return "%s %s까지 기다립니다" % ["오늘" if until < _terr().day * 1440 + 1080 else "내일", TerritoryLogic.clock_text(until % 1440)]


# ── 받기 · 돌려보내기 ─────────────────────────────────

## C-027: 1일 14:00 늦게 도착한 지원자 한 명. 성별은 지금 어른이 더 많은 쪽의 반대 (짝 맞출 기회), 솜씨는 채집 (나무)
func add_late() -> void:
	var t: TerritoryLogic = _terr()
	open_today()
	var men: int = t.book.people.filter(func(p: Dictionary) -> bool: return p.gender == "m").size()
	var gender: String = "f" if men * 2 > t.book.people.size() else "m"
	var a: Dictionary = _make_normal(gender)
	a.person.skills = {"wood": 1 if t.rng.randf() < 0.6 else 2}
	a.quote = "늦어서 죄송합니다. 길을 잘못 들어서… 나무라면 벨 줄 압니다."
	applicants.append(a)
	total_today += 1
	_stamp()


## accept()의 집: 기본 집 (default_home — 잠 회복이 좋은 빈 침대 먼저, 없으면 노숙 · 자동 대상)
const AUTO_HOME: int = -1


## index번째 지원자를 받음: 집 uid (AUTO_HOME = 기본 집, 0 = 플레이어가 고른 「집 없이」). 일은 주지 않음 = 노는 영지민 (C-241, 일은 영주가 정함). 결과 문장
func accept(index: int, home_uid: int = AUTO_HOME) -> String:
	var t: TerritoryLogic = _terr()
	if index < 0 or index >= applicants.size():
		return ""
	var a: Dictionary = applicants[index]
	var fee: int = int(a.get("fee", 0))
	if fee > 0:  # 숙련 지원자 (C-186): 계약금을 내면 시작 날 전에도 품삯
		if t.gold < fee:
			return ""
		t.wages.tag("spent", "계약금")
		t.gold -= fee
		a.person.paid = true
	applicants.remove_at(index)
	accepted_today += 1
	if a.kind == "companion":
		joined.append(String(a.unit))
		return "%s 동료로 합류했습니다." % BattleTypes.josa(String(a.title), "이", "가")
	if a.kind == "hunter":
		t.hunter_room_free -= 1
		joined_hunters.append({"star": int(a.star), "job": String(a.job), "name": String(a.person.name)})
		return "%s 동료로 받았습니다. (길드)" % BattleTypes.josa(String(a.person.name), "을", "를")
	var had_room: bool = not home_choices(a).is_empty()
	if home_uid == AUTO_HOME:
		home_uid = default_home(a)
		had_room = false  # 빈 침대가 없어 노숙이면 자동 대상으로 둠 (집이 생기면 들어감)
	var p: Dictionary = t.book.add(a.person)
	if home_uid != 0 or had_room:  # 빈자리가 있는데 플레이어가 「집 없이」를 골랐을 때만 그날 자동에서 빠짐 (C-078)
		t.book.set_home(p, home_uid)
	var line: String = "%s 받았습니다. (%s · %s)" % [BattleTypes.josa(String(p.name), "을", "를"), t.book.job_text(p),
		t.book.place_text_short(p)]
	if is_couple(a):
		var card: Dictionary = _mate_card(a)
		var mate: Dictionary = _mate_here(a)
		if bool(a.get("split", false)):  # 짝을 먼저 돌려보냄
			t.book.add_split(p)
		elif not card.is_empty():
			card.mate_id = int(p.id)
		elif not mate.is_empty():  # 둘 다 받음: 부부 (C-256)
			p.spouse = int(mate.id)
			mate.spouse = int(p.id)
	if fee > 0:
		line += " 계약금 금화 %d · 품삯 하루 %d" % [fee, t.wages.star_wage(p)]
	if int(a.suspicion) > 0:
		t.secret.add(int(a.suspicion), "수상한 지원자")
		line += " 의심 +%d" % int(a.suspicion)
	if a.sus_id == "clerk":
		line += " — " + t.secret.give_clerk_hint()
	return line


## index번째 지원자를 돌려보냄 (다시 안 옴). 동료는 이틀 뒤 면접에 다시 옴 (볼크 2일 → 4일)
func reject(index: int) -> String:
	if index < 0 or index >= applicants.size():
		return ""
	var a: Dictionary = applicants[index]
	applicants.remove_at(index)
	_part(a)
	if a.kind == "companion" or a.kind == "hidden":
		offered.erase(a.unit)
		retry[a.unit] = _terr().day + _terr().rules.gate_companion_retry_days
		if a.kind == "hidden":
			return "%s 돌려보냈습니다. (%d일 면접에 다시 온답니다)" % [BattleTypes.josa(String(a.person.name), "을", "를"), int(retry[a.unit])]
		return "%s 돌려보냈습니다. (%d일 면접에 다시 온답니다)" % [BattleTypes.josa(String(a.title), "을", "를"), int(retry[a.unit])]
	return "%s 돌려보냈습니다." % BattleTypes.josa(String(a.person.name), "을", "를")


## C-031 ④ 「모두 받기」 (C-241): 남은 보통 지원자를 노는 영지민 · 기본 집(잠 회복이 좋은 빈 침대 → 노숙)으로. 수상한 지원자 · 동료는 남김. 받은 사람 수
func accept_all() -> int:
	var n: int = 0
	var i: int = 0
	while i < applicants.size():
		var a: Dictionary = applicants[i]
		if a.kind != "normal" or int(a.get("fee", 0)) > 0:  # 계약금이 드는 사람은 따로 물어봄 (C-186)
			i += 1
			continue
		n += 1
		accept(i, AUTO_HOME)
	return n


## 남은 일반 지원자를 모두 돌려보냄 (동료는 남김)
func reject_rest() -> void:
	var gone: Array[Dictionary] = applicants.filter(func(a: Dictionary) -> bool: return not a.kind in ["companion", "hidden"])
	applicants = applicants.filter(func(a: Dictionary) -> bool: return a.kind in ["companion", "hidden"])
	for a in gone:
		_part(a)


## 받은 동료 id (한 번만)
func take_joined() -> Array[String]:
	var list: Array[String] = joined.duplicate()
	joined.clear()
	return list


# ── 저장 ──────────────────────────────────────────────

func to_dict() -> Dictionary:
	return {"applicants": applicants.duplicate(true), "gate_day": gate_day, "total_today": total_today, "accepted_today": accepted_today,
		"offered": offered.duplicate(), "joined": joined.duplicate(), "retry": retry.duplicate(), "wanderers_waiting": wanderers_waiting,
		"notice": [notice_day, notice_at, notice_skill, notice_count]}


func load_dict(d: Dictionary) -> void:
	var book: ResidentBook = _terr().book
	applicants.clear()
	var split_cards: int = 0
	for raw: Dictionary in d.get("applicants", []):
		var a: Dictionary = raw.duplicate(true)
		a.person = book.normalize_person(a.person) if not Dictionary(a.get("person", {})).is_empty() else {}
		a.suspicion = int(a.get("suspicion", 0))
		a.fee = int(a.get("fee", 0))
		a.notice = bool(a.get("notice", false))
		if a.has("until"):  # C-296 전 저장이면 없음 → 아래 _stamp가 불러온 때부터 셈
			a.until = int(a.until)
		for key in ["kind", "unit", "sus_id", "title", "quote", "whisper", "tip"]:
			a[key] = String(a.get(key, ""))
		if a.has("mate_name"):
			a.mate_id = int(a.get("mate_id", 0))
			a.split = bool(a.get("split", false))
		applicants.append(a)
		var family: Array = a.get("family", [])  # 옛 저장의 부부 카드 한 장 → 두 장 (떠나는 때는 같게)
		a.erase("family")
		if not family.is_empty():
			var q: Dictionary = book.normalize_person(family[0])
			var second: Dictionary = {"kind": "normal", "person": q, "unit": "", "sus_id": "", "title": "", "quote": _pick(table.quotes.get(top_skill(q), [])),
				"whisper": _pick(table.whispers.get(q.taste, [])), "tip": "", "suspicion": 0, "fee": 0, "notice": false}
			if a.has("until"):
				second.until = a.until
			couple_up(a, second)
			applicants.append(second)
			split_cards += 1
	var posted: Array = d.get("notice", [-1, -1, ""])
	notice_day = int(posted[0])
	notice_at = int(posted[1])
	notice_skill = String(posted[2])
	notice_count = int(posted[3]) if posted.size() > 3 else 1  # 옛 저장: 붙인 날이면 한 번
	gate_day = int(d.get("gate_day", -1))
	total_today = int(d.get("total_today", 0)) + split_cards
	accepted_today = int(d.get("accepted_today", 0))
	wanderers_waiting = bool(d.get("wanderers_waiting", false))
	turned_away = int(d.get("turned_away", 0))
	for id in d.get("offered", []):
		offered.append(String(id))
	for id in d.get("joined", []):
		joined.append(String(id))
	for key: String in d.get("retry", {}):
		retry[key] = int(d.retry[key])
	_stamp()
