class_name AuditLogic
extends RefCounted
## 7일 제국 감찰 (day-play.md 12장, C-030). 세 겹: A 장부 (숫자) 40 · B 마을을 둘러봄 (영지 전체) 40 · C 7일 밤 20 → 8일 06:00 등급 S~C.
## 감찰관 취향 (새 게임 때 무작위)이 장부 점수의 한 칸을 ×2 (C-087).

const LEDGER: Array[String] = ["population", "housed", "fed_rest", "suspicion", "tax"]
const LEDGER_TEXT: Dictionary = {"population": "사람이 사는 영지", "housed": "집이 있는 영지", "fed_rest": "먹고 쉬는 영지", "suspicion": "수상하지 않은 영지", "tax": "제국 세금"}
const TASTES: Array[String] = ["clean", "plenty", "diligent", "tax"]
const TASTE_TEXT: Dictionary = {"clean": "깔끔함", "plenty": "풍요", "diligent": "근면", "tax": "세금"}

var _t: WeakRef
## 「장부에 오르기」 대화를 들었나 (C-150: 1일 첫 면접 창이 닫힌 뒤). 그 전엔 이름 칸 「…」 · 감찰 D-n 안 보임
var ledger_told: bool = false
## 감찰관 취향 (TASTES 중 하나)
var taste: String = ""
## 낸 세금 (금화). 세금은 7일 18:00 그때 영지민 수로 매겨서, 낸 뒤 사람이 늘면 모자란 만큼 더 냄 (C-035)
var tax_paid_gold: int = 0
## 세금을 다 냈나 (지금 영지민 수 기준)
var tax_paid: bool:
	get:
		return tax_paid_gold > 0 and tax_paid_gold >= tax_amount()
## 7일 18:00 판정: {ledger: {id: ok}, ledger_score, walk: {minus: {}, plus: {}}, walk_score, night: "" · "dine" · "rest" · "sneak", night_score, caught, total, grade, done}
var result: Dictionary = {}


func _init(territory: TerritoryLogic) -> void:
	_t = weakref(territory)


func _terr() -> TerritoryLogic:
	return _t.get_ref()


func _rules() -> TerritoryRules:
	return _terr().rules


## 새 게임: 취향 무작위
func pick_taste() -> void:
	taste = TASTES[_terr().rng.randi_range(0, TASTES.size() - (2 if _terr().realm_money else 1))]  # 새 이야기 (C-308)는 감찰 세금이 없어 「세금」 취향도 없음


## 화면에 보일 감찰 D-n (C-150): 「장부에 오르기」 대화 (1일 첫 면접 뒤) 전엔 -1
func shown_days_left() -> int:
	return days_left() if ledger_told else -1


## 감찰 날짜까지 남은 날 (계획 탭 「감찰 D-n」). 감찰이 끝났으면 -1
func days_left() -> int:
	var t: TerritoryLogic = _terr()
	if not t.first_days or not result.is_empty():
		return -1
	return _rules().audit_day - t.day


## 제국 세금 (C-035): 지금 영지민 수 × 2, 「세금」 취향이면 × 4. 7일 18:00 판정 때의 수로 매김 (감찰이 끝나면 그때 금액 그대로)
func tax_amount() -> int:
	var people: int = int(result.get("people", _terr().book.population())) if not result.is_empty() else _terr().book.population()
	return maxi(people, 0) * tax_rate()


## 영지민 한 명당 세금 (2, 「세금」 취향이면 4)
func tax_rate() -> int:
	return _rules().audit_tax_per_resident * (2 if taste == "tax" else 1)


## 아직 낼 금화 (사람이 늘었으면 모자란 만큼)
func tax_due() -> int:
	return maxi(tax_amount() - tax_paid_gold, 0)


## [납부]: 모자란 만큼 냄 (4일부터 · 7일 18:00 전까지). 결과 문장
func pay_tax() -> String:
	var t: TerritoryLogic = _terr()
	var due: int = tax_due()
	if due <= 0:
		return "이미 냈습니다."
	if t.gold < due:
		return "금화가 모자랍니다 (%d 필요)." % due
	t.gold -= due
	var more: bool = tax_paid_gold > 0
	tax_paid_gold += due
	if more:
		return "늘어난 영지민 몫 제국 세금 금화 %d를 더 냈습니다. (모두 %d)" % [due, tax_paid_gold]
	return "제국 세금 금화 %d를 냈습니다. 세바스: \"영수증은 액자에 넣어 두겠습니다.\"" % due


func due() -> bool:
	var t: TerritoryLogic = _terr()
	return t.first_days and t.day == _rules().audit_day and t.minute >= _rules().audit_minute and result.is_empty()


# ── A 장부 ────────────────────────────────────────────

## 장부 5칸 [{id, text, ok, value, mult}] — 4일부터 계획 탭에 보임
func ledger() -> Array[Dictionary]:
	var t: TerritoryLogic = _terr()
	var r: TerritoryRules = _rules()
	var book: ResidentBook = t.book
	var fatigue_max: int = r.audit_fatigue - (5 if taste == "diligent" else 0)
	var list: Array[Dictionary] = []
	for id: String in LEDGER:
		if id == "tax" and t.realm_money:  # 1~7일은 제국 세금 없음 (C-308)
			continue
		var ok: bool = false
		var value: String = ""
		var short: Array = []  # 할 일 상자 한 줄 [이름, 값] — 모자란 것만 (C-208)
		match id:
			"population":
				ok = book.population() >= r.audit_population
				value = "영지민 %d / %d명" % [book.population(), r.audit_population]
				short = [["영지민", "%d/%d" % [book.population(), r.audit_population]]]
			"housed":
				var total: int = maxi(book.population(), 1)
				var housed: int = t.secret.housed_count()
				ok = float(housed) / total >= r.audit_housed
				value = "집 있는 영지민 %d%% / %d%%" % [roundi(100.0 * housed / total), roundi(r.audit_housed * 100)]
				short = [["집", "%d/%d%%" % [roundi(100.0 * housed / total), roundi(r.audit_housed * 100)]]]
			"fed_rest":
				ok = book.average_satiety() >= r.audit_satiety and book.average_fatigue() <= fatigue_max
				value = "포만 %d / %d↑ · 피로 %d / %d↓" % [book.average_satiety(), r.audit_satiety, book.average_fatigue(), fatigue_max]
				if book.average_satiety() < r.audit_satiety:
					short.append(["포만", "%d/%d" % [book.average_satiety(), r.audit_satiety]])
				if book.average_fatigue() > fatigue_max:
					short.append(["피로", "%d → %d↓" % [book.average_fatigue(), fatigue_max]])
			"suspicion":
				var limit: int = t.secret.audit_suspicion_limit()  # 남작의 보고서 (C-161): 감찰 전에 갔으면 −10
				ok = t.suspicion <= limit
				value = "%s %d / %d↓%s" % [t.secret.gauge_name(), t.suspicion, limit, " (남작의 보고서)" if limit != r.audit_suspicion else ""]
				short = [["의심", "%d → %d↓" % [t.suspicion, limit]]]
			"tax":
				ok = tax_paid
				value = "영지민 %d × %d = 금화 %d · %s" % [tax_amount() / tax_rate(), tax_rate(), tax_amount(),
					"납부 ✔" if tax_paid else ("%d 더 내야 함" % tax_due() if tax_paid_gold > 0 else "미납")]
				short = [["세금", ""]]
		var mult: int = 2 if (taste == "plenty" and id == "fed_rest") or (taste == "tax" and id == "tax") else 1
		list.append({"id": id, "text": LEDGER_TEXT[id], "ok": ok, "value": value, "short": [] if ok else short, "mult": mult})
	return list


## 장부 점수 (0~40): 취향 ×2 항목이 있으면 비례로 다시 나눔. 취향 보너스 (풍요 음식 50인분↑ +4 · 근면 쉬는 중 0명 +8)
func ledger_score(list: Array[Dictionary]) -> int:
	var got: float = 0.0
	var full: float = 0.0
	for row in list:
		full += 8.0 * int(row.mult)
		if row.ok:
			got += 8.0 * int(row.mult)
	var score: int = roundi(40.0 * got / maxf(full, 1.0))
	var t: TerritoryLogic = _terr()
	if taste == "plenty" and t.food >= 50:
		score += 4
	if taste == "diligent" and not t.work_status().any(func(w: Dictionary) -> bool: return w.id == "idle"):
		score += 8
	return score


# ── B 마을을 둘러봄 (영지 전체, C-209) ─────────────────

## 영지 전체에서 눈에 띄는 것의 진짜 수. {minus: {종류: n}, plus: {종류: n}}
func village_seen() -> Dictionary:
	var t: TerritoryLogic = _terr()
	var minus: Dictionary = {}
	var plus: Dictionary = {}
	var bump := func(d: Dictionary, key: String) -> void:
		d[key] = int(d.get(key, 0)) + 1
	for p in t.book.people:
		if int(p.home) == 0:
			bump.call(minus, "노숙자")
		if p.get("down", false):
			bump.call(minus, "쓰러진 사람")
		if t.book.is_sick(p):
			bump.call(minus, "배탈 난 사람")
		if bool(p.get("wanted", false)) and not hidden_from_audit(p):  # 수색 명단 (C-137)
			bump.call(minus, "수색 명단")
	for r: Dictionary in t.map.ruins:
		if r.building != "" and not t.cleared_ruins.has(r.id) and int(r.x) >= 0:
			bump.call(minus, "무너진 폐허")
	for b in t.buildings:
		if b.days_left > 0:
			continue
		match String(b.id):
			"gallows":
				bump.call(minus, "교수대")
			"flowerbed":
				bump.call(plus, "화단")
			"well":
				bump.call(plus, "우물")
			"canteen":
				if t.kitchen.store_total(int(b.uid)) > 0:
					bump.call(plus, "식당에서 밥 먹는 사람들")
		if int(b.get("level", 1)) >= 2:
			bump.call(plus, "2레벨 이상 건물")
		if t.is_home(b) and t.book.living_in(b.uid) >= t.home_beds(b):
			bump.call(plus, "빈자리 없는 집")
	return {"minus": minus, "plus": plus}


## 둘러볼 때 카메라가 비출 곳 (종류마다 하나, 가점 먼저 · 모두 n곳까지): [{cell, text, good}]. 점수가 붙은 종류만
func village_spots(tally: Dictionary, most: int = 4) -> Array[Dictionary]:
	var t: TerritoryLogic = _terr()
	var found: Dictionary = {}
	for b in t.buildings:
		if b.days_left > 0:
			continue
		var at: Vector2 = t.center_of(b)
		var kinds: Array[String] = []
		match String(b.id):
			"gallows":
				kinds.append("교수대")
			"flowerbed":
				kinds.append("화단")
			"well":
				kinds.append("우물")
			"canteen":
				kinds.append("식당에서 밥 먹는 사람들")
		if int(b.get("level", 1)) >= 2:
			kinds.append("2레벨 이상 건물")
		if t.is_home(b) and t.book.living_in(b.uid) >= t.home_beds(b):
			kinds.append("빈자리 없는 집")
		for k in kinds:
			if not found.has(k):
				found[k] = at
	for r: Dictionary in t.map.ruins:
		if r.building != "" and not t.cleared_ruins.has(r.id) and int(r.x) >= 0 and not found.has("무너진 폐허"):
			found["무너진 폐허"] = Vector2(int(r.x) + 1.5, int(r.y) + 1.5)
	var good: Array[Dictionary] = []
	var bad: Array[Dictionary] = []
	var step: int = _rules().audit_walk_step
	for key: String in tally.plus:
		if found.has(key):
			good.append({"cell": found[key], "text": "%s  +%d" % [key, step * int(tally.plus[key]) * (2 if taste == "clean" else 1)], "good": true})
	for key: String in tally.minus:
		if found.has(key):
			bad.append({"cell": found[key], "text": "%s  −%d" % [key, step * int(tally.minus[key])], "good": false})
	var bad_n: int = mini(bad.size(), maxi(most / 2, most - good.size()))
	return good.slice(0, most - bad_n) + bad.slice(0, bad_n)


## 눈에 띈 수 → 감점 · 가점 단계 (종류마다 audit_view_per개에 한 단계, 최대 audit_view_max). 감점은 하나라도 있으면 1단계부터
func village_tally(seen: Dictionary = {}) -> Dictionary:
	if seen.is_empty():
		seen = village_seen()
	var r: TerritoryRules = _rules()
	var out: Dictionary = {"minus": {}, "plus": {}}
	for side: String in out:
		for key: String in seen[side]:
			var per: float = float(maxi(int(r.audit_view_per.get(key, 1)), 1))
			var steps: float = int(seen[side][key]) / per
			var n: int = mini(ceili(steps) if side == "minus" else floori(steps), r.audit_view_max)
			if n > 0:
				out[side][key] = n
	if trap == "missed":  # 6일 밤 못 치운 남작의 덫 (C-137): −8 = 4 × 2
		out.minus["수상한 상자"] = 2
	return out


## 마을 점수 (0~40): 기본 20 − 4 × 감점 단계 + 4 × 가점 단계 (취향 깔끔함이면 가점 ×2)
func village_score(tally: Dictionary) -> int:
	var r: TerritoryRules = _rules()
	var score: int = r.audit_walk_base
	for key: String in tally.minus:
		score -= r.audit_walk_step * int(tally.minus[key])
	for key: String in tally.plus:
		score += r.audit_walk_step * int(tally.plus[key]) * (2 if taste == "clean" else 1)
	return clampi(score, 0, 40)


# ── 판정 ──────────────────────────────────────────────

## 7일 18:00: 오토가 장부를 보고 마을을 둘러봄 (A · B 판정). 밤(C)은 choose_night 뒤
func start() -> Dictionary:
	var list: Array[Dictionary] = ledger()
	var seen: Dictionary = village_seen()
	var tally: Dictionary = village_tally(seen)
	var oks: Dictionary = {}
	for row in list:
		oks[row.id] = row.ok
	result = {"day": _terr().day, "people": _terr().book.population(), "ledger": oks, "ledger_score": ledger_score(list), "seen": seen, "walk": tally, "walk_score": village_score(tally),
		"night": "", "night_score": 0, "caught": false, "total": 0, "grade": "", "done": false, "dine": ""}
	if trap == "missed":  # 6일 밤 못 치운 남작의 덫 (C-137): 오토가 상자를 봄
		result["trap"] = true
		_terr().secret.add(_rules().audit_trap_suspicion, "수상한 상자")
	return result


## 저녁 식사 질문 3개: [{q, answer, ok}] (장부 항목이 ✔면 좋은 답)
func questions() -> Array[Dictionary]:
	var list: Array[Dictionary] = []
	for q: Dictionary in _terr().secret.table.questions:
		var check: String = {"population": "population", "housed": "housed", "satiety": "fed_rest", "fatigue": "fed_rest", "suspicion": "suspicion", "craft": "tax"}.get(String(q.check), "tax")
		var ok: bool = bool(result.get("ledger", {}).get(check, false))
		if list.is_empty() and sun_note:  # 햇빛 병 진단서 (C-137): 첫 질문은 저절로 좋은 답
			ok = true
		if list.size() == 2 and result.has("castle_slip"):  # 셋째 (붉은달 성)에 일부러 나쁜 답 (C-136)
			ok = false
		if list.size() == 2 and result.has("baron"):  # 새 이야기 (C-260): 셋째는 남작이 직접 물음. 답은 고르는 대로
			ok = String(result.baron) in ["", "safe"]
		list.append({"q": String(q.q), "answer": String(q.ok if ok else q.bad), "ok": ok})
	if result.has("baron"):  # 새 이야기: 첫 물음은 남작이 첫날 밤 핑계를 (LieThread), 마늘 수프는 세바스가 조용히 비움
		return [{"q": "", "answer": "", "ok": bool(result.get("alibi", true))}, list[0], list[2]] as Array[Dictionary]
	return list


## 7일 밤 선택: "dine" 저녁 식사 (사냥 안 감) · "rest" 사냥 쉼 · "sneak" 몰래 사냥. 결과 문장
func choose_night(choice: String) -> String:
	var t: TerritoryLogic = _terr()
	var r: TerritoryRules = _rules()
	result.night = choice
	match choice:
		"dine":
			var good: int = questions().filter(func(q: Dictionary) -> bool: return q.ok).size()
			result.night_score = mini(good * r.audit_dine_answer, 20)
			return "오토와 저녁을 함께했습니다. 좋은 답 %d개 (밤 %d점)" % [good, result.night_score]
		"rest":
			result.night_score = r.audit_rest_score
			return "오늘 밤 사냥은 쉽니다. 손님방은 세바스가 맡았습니다. (밤 %d점)" % result.night_score
		"cart":  # 새 이야기 (C-260): 남작의 마차를 뒤짐. 사냥은 안 감
			result.night_score = r.audit_rest_score
			return "모두 잠든 뒤, 미라벨이 뒷문으로 나갑니다. (밤 %d점)" % result.night_score
		_:
			if t.rng.randf() < r.audit_sneak_caught:
				result.caught = true
				result.night_score = 0
				t.secret.add(r.audit_sneak_suspicion, "감찰")
				return "몰래 나가다… 복도에서 오토와 마주쳤습니다. \"산책이십니까, 이 시간에?\" (밤 0점 · 의심 +%d)" % r.audit_sneak_suspicion
			result.night_score = r.audit_rest_score
			return "오토는 코를 골며 잤습니다. 아무도 모릅니다. (밤 %d점)" % result.night_score


## 8일 06:00: 등급 · 보상 (C는 「아침 식사에 모실까요?」를 남김). 보고 문장
func finish() -> Array[String]:
	var t: TerritoryLogic = _terr()
	var r: TerritoryRules = _rules()
	var lines: Array[String] = []
	if result.is_empty() or bool(result.done) or String(result.night) == "":
		return lines
	result.done = true
	result.total = clampi(int(result.ledger_score) + int(result.walk_score) + int(result.night_score), 0, 100)
	var grade: String = "C"
	for g: Array in [["S", r.audit_grade_s], ["A", r.audit_grade_a], ["B", r.audit_grade_b]]:
		if int(result.total) >= int(g[1]):
			grade = g[0]
			break
	result.grade = grade
	var gold: int = int(r.audit_grade_gold.get(grade, 0))
	t.gold += gold
	lines.append("제국 감찰 결과: %s등급 (%d점 = 장부 %d · 마을 %d · 밤 %d)%s" % [grade, result.total, result.ledger_score, result.walk_score, result.night_score,
		" · 금화 +%d" % gold if gold > 0 else ""])
	match grade:
		"S":
			lines.append("오토: \"평범하군요. 아주 평범해요. …그게 더 수상하지만.\" (제국 인장: 장터 −10%)")
			result.stamp = true
		"C":
			result.dine = "pending"
			lines.append("등록 보류 — 이 마을은 아직 장부에 「잿불 마을」로만 남습니다. (다음 감찰은 2막)")
			lines.append("오토가 고개를 젓습니다. 세바스: \"감찰관님을 아침 식사에 모실까요?\"")
	if grade in ["S", "A"]:  # C-136: 남작의 고발은 끝
		lines.append("오토 (떠나며): 「케일 남작에겐 내가 말해 두지. 법은 끝났다고.」")
	return lines


## C등급 뒤 「아침 식사에 모실까요?」: 예 = 감찰관 사라짐 · 피 +20 · 의심 +30 · 5일 동안 면접 −2 / 아니오 = 의심 +15 · 등록 보류
func breakfast(yes: bool) -> String:
	var t: TerritoryLogic = _terr()
	var r: TerritoryRules = _rules()
	if String(result.get("dine", "")) != "pending":
		return ""
	result.dine = "yes" if yes else "no"
	if yes:
		t.blood = mini(t.blood + r.dine_blood, t.blood_cap())
		t.secret.add(r.dine_suspicion, "감찰")
		t._day_report.append("감찰관 오토를 아침 식사에 모심 (피 +%d · 의심 +%d). 제국 장부에 「행방불명」이 한 줄 늘었습니다." % [r.dine_blood, r.dine_suspicion])
		return t.secret.table.dine_yes_line
	t.secret.add(r.refuse_suspicion, "감찰")
	t._day_report.append("감찰 C등급 → 영지 등록 보류 (의심 +%d)" % r.refuse_suspicion)
	return t.secret.table.dine_no_line


## 감찰 결과에 따른 면접 지원자 수 변화: S · A 7일 +2, 아침 식사 5일 −2
func applicant_change(day: int) -> int:
	if result.is_empty() or not bool(result.get("done", false)):
		return 0
	var r: TerritoryRules = _rules()
	var since: int = day - int(result.day)
	if since <= 0:
		return 0
	if String(result.grade) in ["S", "A"] and since <= r.gate_pass_days:
		return r.gate_pass_bonus
	if String(result.get("dine", "")) == "yes" and since <= r.gate_dine_days:
		return -r.gate_dine_penalty
	return 0



# ── 감찰 이야기 (C-136): 개간 신청 · 호칭 · 남작의 사자 · 에버른 가 공부 · 신분 확인 ──

## 에버른 가 공부 3장 (2~6일, 하루 한 번): 정답 · 보기 · 틀렸을 때 · 맞혔을 때 · 7일 신분 확인 질문
const STUDY: Dictionary = {
	"crest": {"title": "가문 문장", "q": "에버른 가의 문장은?", "answer": "은 백합과 물레방아", "options": ["은 백합과 물레방아", "붉은 달과 박쥐", "황금 사자"],
		"wrong": "세바스: 「…그건 아가씨 댁 문장입니다. 감찰관 앞에서 그러시면 둘 다 끝납니다.」", "right": "미라벨: 「흥, 물레방아라니. 시골 냄새가 나는군.」",
		"ask": "오토: 「에버른 가 문장이 무엇이었지요? 서류 봉인이 번져서 말입니다.」"},
	"mother": {"title": "어머니", "q": "어머니의 이름은? (자수를 좋아하셨음)", "answer": "엘레오노라 에버른", "options": ["엘레오노라 에버른", "이사벨라 에버른", "기억 안 남"],
		"wrong": "미라벨: 「인간 어머니 이름은 다 비슷하게 생겼어.」", "right": "미라벨: 「…자수라. 나도 한 번 해 볼까.」",
		"ask": "오토: 「어머님 성함이… 서류에 얼룩이 져서요.」"},
	"river": {"title": "고향 강", "q": "고향 마을 옆을 흐르던 강은?", "answer": "은여울 강", "options": ["은여울 강", "피의 강", "강이 있었나?"],
		"wrong": "세바스: 「강 이름에 피를 넣는 인간은 없습니다.」", "right": "미라벨의 일기: 「오늘 남의 고향을 외웠다. 내 고향보다 평화로워 보인다.」",
		"ask": "오토: 「남쪽 어느 강가 출신이시라고요?」"},
}
const STUDY_ORDER: Array[String] = ["crest", "mother", "river"]
## 외운 장 (STUDY 키) · 마지막으로 공부한 날 (하루 한 번)
var studied: Array[String] = []
var study_day: int = -1
## 4일 남작의 사자를 만났나 (밤 지도 동 영지 옆 태양 문장) · 고른 것 ("polite" · "bold")
var envoy_choice: String = ""


## 감찰을 통과해 제국 장부에 오른 「개간 영지」인가 (B 이상). 아니면 1~7일 · C등급 = 「잿불 마을」 · 「마을 주인」
func registered() -> bool:
	return bool(result.get("done", false)) and String(result.get("grade", "")) in ["S", "A", "B"]


## 영지 이름 칸: 등록 전 「잿불 마을」, 뒤 「잿불령」 (S · A · B 보상으로 정한 이름)
func place_name() -> String:
	if not registered():
		return "잿불 마을" if ledger_told else "…"  # C-150: 이름은 장부 대화 뒤에
	var name: String = _terr().secret.estate_name
	return name if name != "" else "잿불령"


## 영주를 부르는 말 (할 일 상자 · 세바스): 「마을 주인」 → 등록 뒤 「영주」
func lord_title() -> String:
	return "영주" if registered() else "마을 주인"


## [에버른 가 공부]를 못 하는 이유 ("" = 됨): 2~6일 · 하루 한 번 · 다 외움
func study_block(day: int) -> String:
	if studied.size() >= STUDY_ORDER.size():
		return "다 외움"
	if day < 2 or day > _rules().audit_day - 1:
		return "2~6일에만"
	if study_day == day:
		return "오늘은 공부함 (내일 다시)"
	return ""


## 오늘 공부할 장 (아직 안 외운 것 중 첫째)
func study_card() -> String:
	for key: String in STUDY_ORDER:
		if not studied.has(key):
			return key
	return ""


## 공부 답: 맞히면 외움 ✓. 대사 목록 (틀린 줄 · 맞힌 줄 · 다 외웠을 때 세바스)
func study(card: String, answer: String, day: int) -> Array[String]:
	var lines: Array[String] = []
	if not STUDY.has(card) or study_block(day) != "":
		return lines
	study_day = day
	var s: Dictionary = STUDY[card]
	if answer == String(s.answer):
		studied.append(card)
		lines.append("%s — 외움 ✓ (%d/3)" % [String(s.title), studied.size()])
		lines.append(String(s.right))
		if studied.size() >= STUDY_ORDER.size():
			lines.append("세바스: 「이제 아가씨보다 에버른 가를 잘 아는 사람은 죽은 사람들뿐입니다.」")
	else:
		lines.append(String(s.wrong))
		lines.append("(내일 다시 — %s)" % String(s.title))
	return lines


## 7일 신분 확인 (장부 단계 끝, 점수 없음): 셋 중 무작위 하나 (result.identity에 저장)
func identity_card() -> String:
	if String(result.get("identity", "")) == "":
		result["identity"] = STUDY_ORDER[_terr().rng.randi_range(0, STUDY_ORDER.size() - 1)]
	return String(result.identity)


## 신분 확인 답: 외웠으면 저절로 맞음. 틀리면 의심 +15 · 오토 · 세바스 (감찰은 계속). 대사 목록
func answer_identity(answer: String) -> Array[String]:
	var card: String = identity_card()
	var s: Dictionary = STUDY[card]
	var lines: Array[String] = []
	if result.has("identity_ok"):
		return lines
	var ok: bool = studied.has(card) or answer == String(s.answer)
	result["identity_ok"] = ok
	lines.append("미라벨: 「%s」" % String(s.answer if ok else answer))
	if ok:
		lines.append("오토가 고개를 끄덕이고 장부를 넘깁니다.")
	else:
		_terr().secret.add(_rules().audit_identity_suspicion, "감찰 (신분 확인)")
		lines.append("오토: 「…서류엔 그렇게 안 적혀 있군요.」 (의심 +%d)" % _rules().audit_identity_suspicion)
		lines.append("세바스: 「아가씨께서 열병 뒤로 기억이 흐려지셔서…」")
	return lines


## 7일 저녁 셋째 질문 (붉은달 성)에 일부러 나쁜 답: 0점 · 의심 +10 · 다음 날 일기
func castle_slip() -> String:
	if result.has("castle_slip"):
		return ""
	result["castle_slip"] = true
	if String(result.get("night", "")) == "dine":
		result.night_score = mini(questions().filter(func(q: Dictionary) -> bool: return q.ok).size() * _rules().audit_dine_answer, 20)
	_terr().secret.add(_rules().audit_castle_suspicion, "감찰 (붉은달 성)")
	_terr()._day_report.append("미라벨의 일기: 「오늘 처음으로 연기를 망쳤다. 그 이름을 들으니.」")
	return "미라벨: 「…그 이야기는 하지 마시죠.」 오토의 펜이 잠깐 멈춥니다. (의심 +%d)" % _rules().audit_castle_suspicion


## 7일 식탁에서 남작의 질문에 답함 (C-260): "safe" · "odd" 모르는 척 (의심) · "bold" 되물음 (의심). 밤 점수를 다시 매김
func answer_baron(answer: String, suspicion: int) -> void:
	result["baron"] = answer
	rescore_dine()
	if suspicion > 0:
		_terr().secret.add(suspicion, "남작의 질문")


## 식탁의 대답이 바뀔 때마다 밤 점수를 다시 셈
func rescore_dine() -> void:
	if String(result.get("night", "")) == "dine":
		result.night_score = mini(questions().filter(func(q: Dictionary) -> bool: return q.ok).size() * _rules().audit_dine_answer, 20)


## 4일 새벽 남작의 사자 (세바스 대화창): "polite" 정중히 돌려보냄 · "bold" 「병약한 영애」가 직접 나섬 (의심 +3 · 남작 일지). 대사 목록
func meet_envoy(choice: String) -> Array[String]:
	var lines: Array[String] = []
	if envoy_choice != "":
		return lines
	envoy_choice = choice
	if choice == "bold":
		_terr().secret.add(_rules().audit_envoy_bold_suspicion, "남작의 사자")
		lines.append("미라벨: 「콜록… 남작님께 전해 주세요. 도망 농노는 없고, 아픈 계집애 하나뿐이라고요. 그 계집애가 %d일에 감찰관님께 차를 대접할 거라고요.」" % _rules().audit_day)
		lines.append("사자가 얼굴을 붉히고 돌아갑니다. (의심 +%d) 케일 성읍 어딘가의 일지: 「계집이 맹랑하다.」" % _rules().audit_envoy_bold_suspicion)
	else:
		lines.append("세바스가 사자에게 물 한 잔을 내주고 정중히 돌려보냈습니다.")
	lines.append("세바스: 「남작은 버린 땅이 아까워진 모양입니다. 감찰만 넘기면 법은 우리 편입니다.」")
	return lines


# ── 감찰 선택 (C-137): 피난민 행렬 · 수색 명단 숨기기 · 햇빛 병 진단서 · 남작의 덫 ──

## 5일 피난민 행렬: 수인 가족 2 · 이단 사제 1 · 도망 농노 1 (special.role)
const REFUGEES: Array[Dictionary] = [
	{"role": "수인 가족", "race": "werewolf", "job": "gather"}, {"role": "수인 가족", "race": "werewolf", "job": "gather"},
	{"role": "이단 사제", "race": "human", "job": "food", "priest": true}, {"role": "도망 농노", "race": "human", "job": "build"},
]
## "" 아직 · "all" 모두 받음 · "no_priest" 사제만 빼고 · "away" 돌려보냄
var refugee_choice: String = ""
## 햇빛 병 진단서를 써 뒀나 (저녁 첫 질문이 저절로 좋은 답)
var sun_note: bool = false
## 6일 밤 「수상한 상자」: "" 없음 · "cleared" 치움 · "missed" 못 치움 (7일 마을 점수 −8 · 의심 +10)
var trap: String = ""


## 오늘 피난민 행렬이 오나 (5일, 아직 안 골랐으면)
func refugee_due(day: int) -> bool:
	return refugee_choice == "" and day == _rules().audit_refugee_day


## 피난민 행렬 고르기 → 문장 목록. 받은 사람은 영지민 「수색 명단」 (p.wanted)
func take_refugees(choice: String) -> Array[String]:
	var t: TerritoryLogic = _terr()
	var r: TerritoryRules = _rules()
	var lines: Array[String] = []
	if refugee_choice != "":
		return lines
	refugee_choice = choice
	if choice == "away":
		for p in t.book.people:
			t.book.add_memory_text(p, "refugees_away", "돌려보낸 피난민들", -r.refugee_mood, r.refugee_mood_days)
		t._day_report.append("일지: 「다음 날 남작의 사냥꾼들이 그들을 끌고 갔다.」")
		lines.append("피난민들을 돌려보냈습니다. 마을이 조용해졌습니다. (기분 −%d)" % r.refugee_mood)
		return lines
	var names: PackedStringArray = []
	for s: Dictionary in REFUGEES:
		if choice == "no_priest" and bool(s.get("priest", false)):
			continue
		var p: Dictionary = t.book.add(t.book.make("refugee", String(s.race), {"job": String(s.job)}))
		p["wanted"] = true
		p["refugee_role"] = String(s.role)
		names.append("%s (%s)" % [String(p.name), String(s.role)])
	t.secret.add(r.refugee_suspicion_all if choice == "all" else r.refugee_suspicion_some, "피난민 행렬")
	if choice == "all":
		for p in t.book.people:
			t.book.add_memory_text(p, "refugees_same", "같은 처지", r.refugee_mood, r.refugee_mood_days)
	lines.append("피난민 %d명을 받았습니다: %s. 모두 「수색 명단」에 올라 있습니다. (의심 +%d%s)" % [names.size(), ", ".join(names),
		r.refugee_suspicion_all if choice == "all" else r.refugee_suspicion_some, " · 마을 기분 +%d 「같은 처지」" % r.refugee_mood if choice == "all" else ""])
	return lines


## 7일 감찰관 눈에 안 띄는가: 밤 근무 · 채집 칸 · 지하 창고에 숨김 (그날)
func hidden_from_audit(p: Dictionary) -> bool:
	return String(p.get("shift", "")) == "night" or String(p.get("job", "")) == "gather" or int(p.get("hide_day", -1)) == _terr().day


## 정화령에 쫓기는 피난민 모두 (숨었든 아니든, C-308)
func wanted_people() -> Array[Dictionary]:
	return _terr().book.people.filter(func(p: Dictionary) -> bool: return bool(p.get("wanted", false)))


## 감찰관 눈에 띌 수색 명단 영지민 (영지 어디에 살든)
func wanted_seen() -> Array[Dictionary]:
	var list: Array[Dictionary] = []
	for p in _terr().book.people:
		if bool(p.get("wanted", false)) and not hidden_from_audit(p):
			list.append(p)
	return list


## [지하 창고에 숨긴다]: 오늘 (7일) 눈에 띌 수색 명단을 영주 집 지하로 (그날 안 보임). 문장
func hide_wanted() -> String:
	var list: Array[Dictionary] = wanted_seen()
	for p in list:
		p["hide_day"] = _terr().day
	return "수색 명단 %d명을 영주 집 지하 창고에 숨겼습니다. 감찰관이 떠날 때까지 나오지 않습니다." % list.size() if not list.is_empty() else ""


## [햇빛 병 진단서를 써 둔다]를 못 하는 이유 ("" = 됨): 관리인이 앉은 치료소 · 병원 · 금화 · 감찰 전 한 번
func note_block() -> String:
	var t: TerritoryLogic = _terr()
	if sun_note:
		return "이미 써 둠"
	if not result.is_empty():
		return "감찰이 끝남"
	var staffed: bool = false
	for b in t.buildings:
		if String(b.id) in ["herb_hut", "hospital"] and t.is_on(b) and not t.book.seated(b.uid).is_empty():
			staffed = true
	if not staffed:
		return "사람이 앉은 치료소 · 병원이 있어야 함"
	if t.gold < _rules().audit_note_gold:
		return "금화 %d 필요" % _rules().audit_note_gold
	return ""


func write_note() -> String:
	if note_block() != "":
		return ""
	_terr().gold -= _rules().audit_note_gold
	sun_note = true
	return "치료소 주인이 「햇빛 병 — 볕에 살이 짓무름, 어릴 때부터」 진단서를 써 주었습니다. (금화 −%d) 감찰관이 낮 이야기를 꺼내면 세바스가 내밀 겁니다." % _rules().audit_note_gold

func to_dict() -> Dictionary:
	return {"ledger_told": ledger_told, "taste": taste, "tax_paid_gold": tax_paid_gold, "result": result.duplicate(true), "studied": studied.duplicate(), "study_day": study_day, "envoy_choice": envoy_choice, "refugee_choice": refugee_choice, "sun_note": sun_note, "trap": trap}


func load_dict(d: Dictionary) -> void:
	ledger_told = bool(d.get("ledger_told", true))  # 옛 저장 (C-150 전)은 오프닝에서 이미 들음
	taste = String(d.get("taste", ""))
	result = (d.get("result", {}) as Dictionary).duplicate(true)
	tax_paid_gold = int(d.get("tax_paid_gold", 0))
	studied.clear()
	for key in d.get("studied", []):
		studied.append(String(key))
	study_day = int(d.get("study_day", -1))
	envoy_choice = String(d.get("envoy_choice", ""))
	refugee_choice = String(d.get("refugee_choice", ""))
	sun_note = bool(d.get("sun_note", false))
	trap = String(d.get("trap", ""))
	if bool(d.get("tax_paid", false)) and tax_paid_gold == 0:  # 옛 저장 (금화 50 정액 시절): 다 낸 것으로
		tax_paid_gold = tax_amount()
	if not result.is_empty():
		for key in ["day", "ledger_score", "walk_score", "night_score", "total"]:
			result[key] = int(result.get(key, 0))
