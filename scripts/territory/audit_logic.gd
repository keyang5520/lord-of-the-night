class_name AuditLogic
extends RefCounted
## 7일 제국 감찰 (day-play.md 12장, C-030). 세 겹: A 장부 (숫자) 40 · B 감찰관이 걷는 길 40 · C 7일 밤 20 → 8일 06:00 등급 S~C.
## 감찰관 취향 (새 게임 때 무작위) · 3일 예비 점검의 주의 항목 (SecretLogic.inspection.watch)이 장부 점수를 ×2 · ×3.

const LEDGER: Array[String] = ["population", "housed", "fed_rest", "suspicion", "tax"]
const LEDGER_TEXT: Dictionary = {"population": "사람이 사는 영지", "housed": "집이 있는 영지", "fed_rest": "먹고 쉬는 영지", "suspicion": "수상하지 않은 영지", "tax": "제국 세금"}
const TASTES: Array[String] = ["clean", "plenty", "diligent", "tax"]
const TASTE_TEXT: Dictionary = {"clean": "깔끔함", "plenty": "풍요", "diligent": "근면", "tax": "세금"}
const TASTE_HINT: Dictionary = {"clean": "오토 선생님은 꽃을 좋아하세요… 길가가 깨끗한 걸요. 아, 이거 말하면 안 되는데.",
	"plenty": "오토 선생님은 배부른 마을을 좋아하세요… 식당에 음식이 쌓여 있으면요. 아, 이거 말하면 안 되는데.",
	"diligent": "오토 선생님은 노는 사람을 싫어하세요… 아, 이거 말하면 안 되는데.",
	"tax": "오토 선생님은 세금을 두 배로 받아 가시는 걸 좋아하세요… 아, 이거 말하면 안 되는데."}
## 예비 점검 항목 → 장부 항목 (주의 항목 ×2)
const WATCH_TO_LEDGER: Dictionary = {"housed": "housed", "satiety": "fed_rest", "fatigue": "fed_rest", "suspicion": "suspicion"}

var _t: WeakRef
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
	taste = TASTES[_terr().rng.randi_range(0, TASTES.size() - 1)]


func taste_hint() -> String:
	return String(TASTE_HINT.get(taste, ""))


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
	var watch: Array = t.secret.inspection.get("watch", [])
	var fatigue_max: int = r.audit_fatigue - (5 if taste == "diligent" else 0)
	var list: Array[Dictionary] = []
	for id: String in LEDGER:
		var ok: bool = false
		var value: String = ""
		match id:
			"population":
				ok = book.population() >= r.audit_population
				value = "영지민 %d / %d명" % [book.population(), r.audit_population]
			"housed":
				var total: int = maxi(book.population(), 1)
				var housed: int = t.secret.housed_count()
				ok = float(housed) / total >= r.audit_housed
				value = "집 있는 영지민 %d%% / %d%%" % [roundi(100.0 * housed / total), roundi(r.audit_housed * 100)]
			"fed_rest":
				ok = book.average_satiety() >= r.audit_satiety and book.average_fatigue() <= fatigue_max
				value = "포만 %d / %d↑ · 피로 %d / %d↓" % [book.average_satiety(), r.audit_satiety, book.average_fatigue(), fatigue_max]
			"suspicion":
				ok = not t.secret.open_secret and t.suspicion <= r.audit_suspicion
				value = "공공연한 비밀" if t.secret.open_secret else "의심 %d / %d↓" % [t.suspicion, r.audit_suspicion]
			"tax":
				ok = tax_paid
				value = "영지민 %d × %d = 금화 %d · %s" % [tax_amount() / tax_rate(), tax_rate(), tax_amount(),
					"납부 ✔" if tax_paid else ("%d 더 내야 함" % tax_due() if tax_paid_gold > 0 else "미납")]
		var mult: int = 1
		for w: String in watch:
			if String(WATCH_TO_LEDGER.get(w, "")) == id:
				mult = 2
		if (taste == "plenty" and id == "fed_rest") or (taste == "tax" and id == "tax"):
			mult += 1 if mult == 2 else 1
		list.append({"id": id, "text": LEDGER_TEXT[id], "ok": ok, "value": value, "mult": mult})
	return list


## 장부 점수 (0~40): ×2 · ×3 항목이 있으면 비례로 다시 나눔. 취향 보너스 (풍요 음식 50인분↑ +4 · 근면 쉬는 중 0명 +8)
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


# ── B 감찰관이 걷는 길 ─────────────────────────────────

## 길 칸 (영주 집 왼쪽 위 기준 점들을 잇는 선). 회차마다 같음
func path_cells() -> Array[Vector2i]:
	var t: TerritoryLogic = _terr()
	var base: Vector2i = t.map.castle_rect().position
	var cells: Array[Vector2i] = []
	var points: Array = _rules().audit_path
	for i in points.size() - 1:
		var a: Vector2i = base + Vector2i(points[i])
		var b: Vector2i = base + Vector2i(points[i + 1])
		var steps: int = maxi(absi(b.x - a.x), absi(b.y - a.y))
		for s in steps + 1:
			var c := Vector2i(roundi(lerpf(a.x, b.x, float(s) / maxi(steps, 1))), roundi(lerpf(a.y, b.y, float(s) / maxi(steps, 1))))
			if cells.is_empty() or cells[-1] != c:
				cells.append(c)
	return cells


## 길 양옆 sight칸 안인가
func near_path(cell: Vector2i, path: Array[Vector2i] = []) -> bool:
	if path.is_empty():
		path = path_cells()
	var sight: int = _rules().audit_sight
	for c in path:
		if absi(c.x - cell.x) <= sight and absi(c.y - cell.y) <= sight:
			return true
	return false


## 건물이 길에서 보이나 (건물 칸 하나라도 시야 안)
func _building_seen(b: Dictionary, path: Array[Vector2i]) -> bool:
	var size: Vector2i = TerritoryLogic.building_data(b.id).size
	for y in size.y:
		for x in size.x:
			if near_path(Vector2i(b.pos) + Vector2i(x, y), path):
				return true
	return false


## 길에서 보이는 것 → 감점 · 가점 개수 (종류마다 최대 3). {minus: {종류: n}, plus: {종류: n}}
func walk_tally() -> Dictionary:
	var t: TerritoryLogic = _terr()
	var path: Array[Vector2i] = path_cells()
	var minus: Dictionary = {}
	var plus: Dictionary = {}
	var bump := func(d: Dictionary, key: String) -> void:
		d[key] = mini(int(d.get(key, 0)) + 1, 3)
	var gate: Vector2i = t.logistics.door(Logistics.CASTLE)
	for p in t.book.people:
		var at: Vector2i = t.logistics.door(int(p.home)) if int(p.home) != 0 else gate
		if not near_path(at, path):
			continue
		if int(p.home) == 0:
			bump.call(minus, "노숙자")
		if p.get("down", false):
			bump.call(minus, "쓰러진 사람")
		if t.book.is_sick(p):
			bump.call(minus, "배탈 난 사람")
	for pile: Dictionary in t.logistics.piles:
		if t.rules.spoil_days.has(pile.res) and near_path(pile.pos, path):
			bump.call(minus, "상할 음식 더미")
	for r: Dictionary in t.map.ruins:
		if r.building != "" and not t.cleared_ruins.has(r.id) and int(r.x) >= 0 and near_path(Vector2i(int(r.x), int(r.y)), path):
			bump.call(minus, "무너진 폐허")
	for key: String in t.node_left:
		if near_path(TerritoryLogic.cell_of(key), path):
			bump.call(minus, "베다 만 숲")
	for b in t.buildings:
		if b.days_left > 0 or not _building_seen(b, path):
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
		if t.is_home(b) and t.book.residents_of(b.uid).size() >= TerritoryLogic.building_data(b.id).beds:
			bump.call(plus, "빈자리 없는 집")
	return {"minus": minus, "plus": plus}


## 길 점수 (0~40): 기본 20 − 4 × 감점 + 4 × 가점 (취향 깔끔함이면 가점 ×2)
func walk_score(tally: Dictionary) -> int:
	var r: TerritoryRules = _rules()
	var score: int = r.audit_walk_base
	for key: String in tally.minus:
		score -= r.audit_walk_step * int(tally.minus[key])
	for key: String in tally.plus:
		score += r.audit_walk_step * int(tally.plus[key]) * (2 if taste == "clean" else 1)
	return clampi(score, 0, 40)


# ── 판정 ──────────────────────────────────────────────

## 7일 18:00: 오토가 장부를 보고 길을 걸음 (A · B 판정). 밤(C)은 choose_night 뒤
func start() -> Dictionary:
	var list: Array[Dictionary] = ledger()
	var tally: Dictionary = walk_tally()
	var oks: Dictionary = {}
	for row in list:
		oks[row.id] = row.ok
	result = {"day": _terr().day, "people": _terr().book.population(), "ledger": oks, "ledger_score": ledger_score(list), "walk": tally, "walk_score": walk_score(tally),
		"night": "", "night_score": 0, "caught": false, "total": 0, "grade": "", "done": false, "dine": ""}
	return result


## 저녁 식사 질문 3개: [{q, answer, ok}] (장부 항목이 ✔면 좋은 답)
func questions() -> Array[Dictionary]:
	var list: Array[Dictionary] = []
	for q: Dictionary in _terr().secret.table.questions:
		var check: String = {"population": "population", "housed": "housed", "satiety": "fed_rest", "fatigue": "fed_rest", "suspicion": "suspicion", "craft": "tax"}.get(String(q.check), "tax")
		var ok: bool = bool(result.get("ledger", {}).get(check, false))
		list.append({"q": String(q.q), "answer": String(q.ok if ok else q.bad), "ok": ok})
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
		_:
			if t.rng.randf() < r.audit_sneak_caught:
				result.caught = true
				result.night_score = 0
				t.secret.add(r.audit_sneak_suspicion)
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
	lines.append("제국 감찰 결과: %s등급 (%d점 = 장부 %d · 길 %d · 밤 %d)%s" % [grade, result.total, result.ledger_score, result.walk_score, result.night_score,
		" · 금화 +%d" % gold if gold > 0 else ""])
	match grade:
		"S":
			lines.append("오토: \"평범하군요. 아주 평범해요. …그게 더 수상하지만.\" (제국 인장: 장터 −10%)")
			result.stamp = true
		"C":
			result.dine = "pending"
			lines.append("오토가 고개를 젓습니다. 세바스: \"감찰관님을 아침 식사에 모실까요?\"")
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
		t.secret.add(r.dine_suspicion)
		t._day_report.append("감찰관 오토를 아침 식사에 모심 (피 +%d · 의심 +%d). 제국 장부에 「행방불명」이 한 줄 늘었습니다." % [r.dine_blood, r.dine_suspicion])
		return t.secret.table.dine_yes_line
	t.secret.add(r.refuse_suspicion)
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


func to_dict() -> Dictionary:
	return {"taste": taste, "tax_paid_gold": tax_paid_gold, "result": result.duplicate(true)}


func load_dict(d: Dictionary) -> void:
	taste = String(d.get("taste", ""))
	result = (d.get("result", {}) as Dictionary).duplicate(true)
	tax_paid_gold = int(d.get("tax_paid_gold", 0))
	if bool(d.get("tax_paid", false)) and tax_paid_gold == 0:  # 옛 저장 (금화 50 정액 시절): 다 낸 것으로
		tax_paid_gold = tax_amount()
	if not result.is_empty():
		for key in ["day", "ledger_score", "walk_score", "night_score", "total"]:
			result[key] = int(result.get(key, 0))
