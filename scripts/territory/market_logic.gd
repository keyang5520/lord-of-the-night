class_name MarketLogic
extends RefCounted
## 상인 시세 · 납품 계약 · 단골 (C-187, merchant.md 3-4장): 3일마다 06:00에 찾는 것 2 · 넘쳐 나는 것 1을 뽑고 계약 1개를 제안. 장날엔 그날만 찾는 것 하나 더.
## ShopLogic이 들고 있고 (shop.market) 화면을 모른다. 상점이 있을 때만 돌아감.
## 웹으로 치면 상품 원가표 위에 얹는 프로모션 스토어.

## 가공품 → 만드는 건물 (찾는 것 ① · 계약은 이 건물이 있는 것만)
const MAKERS: Dictionary = {"plank": "sawmill", "brick": "brick_kiln", "steel": "smelter", "flour": "mill", "bread": "bakery"}
## 원료 (넘쳐 나는 것)
const RAWS: Array[String] = ["wood", "stone", "ore", "grain", "fish", "fruit"]
const DAY_WORDS: Array[String] = ["오늘 안에", "내일까지", "사흘 안에"]

## 이번 시세 기간의 첫날 (-1 = 아직 없음)
var start_day: int = -1
## 찾는 것 [{id, mult}] (①이 앞) · 넘쳐 나는 것 {id, mult}
var wanted: Array[Dictionary] = []
var glut: Dictionary = {}
## 장날 하루만 찾는 것 {id, mult, day}
var fair_extra: Dictionary = {}
## 오늘 판 묶음 수 {자원: 묶음} (sold_day가 오늘일 때만)
var sold_today: Dictionary = {}
var sold_day: int = -1
## 납품 계약 {item, qty, reward, deadline_day, state: offered · accepted} (없으면 빈 사전)
var contract: Dictionary = {}
## 이어서 지킨 계약 수 · 단골인가
var streak: int = 0
var regular: bool = false
var _t: WeakRef


func _init(territory: TerritoryLogic) -> void:
	_t = weakref(territory)


func _terr() -> TerritoryLogic:
	return _t.get_ref()


func _rules() -> TerritoryRules:
	return _terr().rules


# ── 시세 (3-4장 ①) ────────────────────────────────────

## 시세가 돌고 있나 (상점이 있고 첫 기간이 시작됨)
func on() -> bool:
	return start_day >= 0 and _terr().shop.built()


## 이 기간이 끝나기까지 남은 날 (마지막 날 = 0)
func days_left() -> int:
	return maxi(start_day + _rules().market_period_days - 1 - _terr().day, 0)


## 06:00: 기한이 지난 계약 정리 → 새 기간 (시세 · 계약 제안) → 장날 ③. 사건 기록 문장
func morning() -> Array[String]:
	var t: TerritoryLogic = _terr()
	var lines: Array[String] = []
	lapse(lines)
	sold_today.clear()
	sold_day = t.day
	if not t.shop.built():
		return lines
	if start_day < 0 or t.day - start_day >= _rules().market_period_days:
		start_day = t.day
		_draw_period()
		contract = {}  # 받은 계약은 위에서 이미 끝남 (기한 = 기간 마지막 날)
		_offer()
	fair_extra = {}
	if t.shop.festival_today():
		var left: Array[String] = _all().filter(func(id: String) -> bool: return not _is_wanted(id) and id != String(glut.get("id", "")))
		fair_extra = {"id": _pick(left), "mult": _rules().market_fair_want_mult, "day": t.day}
	if news() != "":
		lines.append(news())
	return lines


func _all() -> Array[String]:
	var list: Array[String] = []
	list.assign(MAKERS.keys())
	list.append_array(RAWS)
	return list


## 영지에 만드는 건물이 있는 가공품
func makeable() -> Array[String]:
	var list: Array[String] = []
	for id: String in MAKERS:
		if _terr().count_built(MAKERS[id]) > 0:
			list.append(id)
	return list


func _pick(list: Array[String]) -> String:
	return list[_terr().rng.randi_range(0, list.size() - 1)]


func _is_wanted(id: String) -> bool:
	return wanted.any(func(w: Dictionary) -> bool: return w.id == id)


func _draw_period() -> void:
	var before: Array = _combo()
	_draw()
	if _combo() == before:  # 바로 앞 기간과 같으면 한 번만 다시
		_draw()


func _combo() -> Array:
	return wanted.map(func(w: Dictionary) -> String: return String(w.id)) + [String(glut.get("id", ""))]


func _draw() -> void:
	var r: TerritoryRules = _rules()
	var made: Array[String] = makeable()
	var main: String = _pick(made if not made.is_empty() else RAWS)
	var second: String = _pick(_all().filter(func(id: String) -> bool: return id != main))
	wanted.assign([{"id": main, "mult": r.market_want_main_mult}, {"id": second, "mult": r.market_want_mult}])
	glut = {"id": _pick(RAWS.filter(func(id: String) -> bool: return not _is_wanted(id))), "mult": r.market_glut_mult}


## 오늘 찾는 것 전부 (장날 ③은 fair = true)
func wanted_now() -> Array[Dictionary]:
	var list: Array[Dictionary] = []
	if not on():
		return list
	for w: Dictionary in wanted:
		list.append({"id": w.id, "mult": w.mult, "fair": false})
	if int(fair_extra.get("day", -1)) == _terr().day:
		list.append({"id": fair_extra.id, "mult": fair_extra.mult, "fair": true})
	return list


## 이 자원의 시세 배율 (보통 1)
func mult_of(id: String) -> float:
	for w: Dictionary in wanted_now():
		if w.id == id:
			return float(w.mult)
	return float(glut.mult) if on() and glut.get("id", "") == id else 1.0


## 다음 묶음이 「오늘 많이 팖」인가 (같은 날 같은 물건 3번째 묶음부터). more = 여기에 더 팔고 난 뒤라면
func bulk(id: String, more: int = 0) -> bool:
	var sold: int = int(sold_today.get(id, 0)) if sold_day == _terr().day else 0
	return sold + more >= _rules().market_bulk_from - 1


## 한 묶음 값 = 기본 × 시세 × 오늘 많이 팖 (올림, 최소 1)
func price(id: String, base: int, more: int = 0) -> int:
	var value: float = base * mult_of(id) * (_rules().market_bulk_mult if bulk(id, more) else 1.0)
	return maxi(ceili(value - 0.0001), 1)


func note_sold(id: String) -> void:
	if sold_day != _terr().day:
		sold_day = _terr().day
		sold_today.clear()
	sold_today[id] = int(sold_today.get(id, 0)) + 1


## 값 옆 작은 글씨
func reasons(id: String) -> Array[String]:
	var list: Array[String] = []
	var m: float = mult_of(id)
	if m > 1.0:
		list.append("상인이 찾음 " + mult_text(m))
	elif m < 1.0:
		list.append("넘쳐 남 " + mult_text(m))
	if bulk(id):
		list.append("오늘 많이 팖 " + mult_text(_rules().market_bulk_mult))
	return list


static func mult_text(m: float) -> String:
	return "×" + String.num(m, 2)


## 팔기 목록 순서: 찾는 것 0 · 보통 1 · 넘쳐 나는 것 2
func rank(id: String) -> int:
	var m: float = mult_of(id)
	return 0 if m > 1.0 else (2 if m < 1.0 else 1)


## 새벽 결산 창 · 사건 기록 한 줄 (기간이 바뀐 날 · 장날에만, 아니면 "")
func news() -> String:
	if not on():
		return ""
	var parts: PackedStringArray = []
	if start_day == _terr().day:
		parts.append("이번엔 %s %s 찾습니다. %s 넘쳐 나고요." % [BattleTypes.josa(_name(wanted[0].id), "과", "와"), BattleTypes.josa(_name(wanted[1].id), "을", "를"), BattleTypes.josa(_name(glut.id), "은", "는")])
	if int(fair_extra.get("day", -1)) == _terr().day:
		parts.append("장날이라 오늘은 %s도 찾습니다." % _name(fair_extra.id))
	if parts.is_empty():
		return ""
	if String(contract.get("state", "")) == "offered":
		parts.append("계약 제안이 있습니다 (상점).")
	return "상인: " + " ".join(parts)


static func _name(id: String) -> String:
	return Goods.title(id)


# ── 납품 계약 (3-4장 ②) ───────────────────────────────

## 이 가공품의 하루 생산량 (낮 칸에 앉은 사람 기준 계산값)
func daily_output(id: String) -> float:
	var t: TerritoryLogic = _terr()
	var total: float = 0.0
	for b: Dictionary in t.buildings:
		if b.id != MAKERS.get(id, "") or int(b.days_left) > 0:
			continue
		if id != "bread":
			total += float(t.daily_yield(b).get(id, 0.0))
			continue
		var rec: Dictionary = t.kitchen.dish("bread")  # 빵집은 생산 건물이 아니라 레시피 (C-130)
		for p: Dictionary in t.book.seated(int(b.uid), "day"):
			total += t.work_end() / maxf(float(rec.minutes), 1.0) * t.efficiency(b) * t.book.efficiency(p) * int(rec.out)
	return total


func _offer() -> void:
	if TerritoryRules.act_off("contract"):
		return
	var r: TerritoryRules = _rules()
	var made: Array[String] = makeable()
	if made.is_empty():
		return
	var others: Array[String] = made.filter(func(id: String) -> bool: return id != String(wanted[0].id))
	var item: String = _pick(others if not others.is_empty() else made)
	var qty: int = clampi(ceili(daily_output(item) * r.contract_days_of_output / r.contract_round - 0.0001) * r.contract_round, r.contract_min, r.contract_max)
	var pay: float = qty / float(r.shop_sell_bundle) * int(r.shop_sell_prices[item]) * r.contract_reward_mult * (r.regular_reward_mult if regular else 1.0)
	contract = {"item": item, "qty": qty, "reward": ceili(pay / r.contract_round - 0.0001) * r.contract_round, "deadline_day": start_day + r.market_period_days - 1, "state": "offered"}


## 기한 (그날 22:00)이 지났나
func _late() -> bool:
	var t: TerritoryLogic = _terr()
	return t.day > int(contract.deadline_day) or (t.day == int(contract.deadline_day) and t.minute >= _rules().shop_close_minute)


## 기한이 지난 계약을 정리함 (22:00 · 06:00). 받은 것이면 어김, 제안이면 그냥 사라짐
func lapse(lines: Array[String]) -> void:
	if contract.is_empty() or not _late():
		return
	if contract.state == "accepted":
		lines.append(_break("기한을 넘겼습니다"))
	contract = {}


func _break(why: String) -> String:
	var text: String = "상인 계약: %s %d, %s." % [_name(contract.item), int(contract.qty), why]
	if regular:
		text += " 상인이 더는 단골로 여기지 않습니다."
	streak = 0
	regular = false
	contract = {}
	return text


func offered() -> bool:
	return String(contract.get("state", "")) == "offered"


func accepted() -> bool:
	return String(contract.get("state", "")) == "accepted"


func contract_days_left() -> int:
	return maxi(int(contract.get("deadline_day", 0)) - _terr().day, 0)


func contract_text() -> String:
	if contract.is_empty():
		return ""
	var days: int = contract_days_left()
	return "%s %s %d → 금화 %d" % [DAY_WORDS[days] if days < DAY_WORDS.size() else "%d일 안에" % (days + 1), _name(contract.item), int(contract.qty), int(contract.reward)]


## 할 일 상자 한 줄 ("" = 없음)
func todo_text() -> String:
	if not on() or contract.is_empty():
		return ""
	if offered():
		return "상인의 계약 제안 (상점)"
	var days: int = contract_days_left()
	return "상인 계약: %s %d / %d · %s" % [_name(contract.item), mini(_terr().shop.have_of(contract.item), int(contract.qty)), int(contract.qty), "%d일 남음" % days if days > 0 else "오늘 22:00까지"]


## 할 일 상자 한 줄 [왼쪽 글, 오른쪽 값] (C-208)
func todo_parts() -> Array:
	if offered():
		return ["상인의 계약 제안", "보기 ›"]
	var days: int = contract_days_left()
	return ["상인 계약 · %s" % _name(contract.item), "%d/%d · %s" % [mini(_terr().shop.have_of(contract.item), int(contract.qty)), int(contract.qty), "%d일" % days if days > 0 else "오늘"]]


func accept() -> String:
	if not offered() or not _terr().shop.is_open():
		return ""
	contract.state = "accepted"
	return "상인과 계약했습니다: " + contract_text()


func decline() -> void:
	if offered():
		contract = {}


## 못 넘기는 이유 ("" = 넘길 수 있음)
func deliver_block() -> String:
	if not accepted():
		return "받은 계약이 없습니다"
	if not _terr().shop.is_open():
		return "문이 닫혔습니다"
	var short: int = int(contract.qty) - _terr().shop.have_of(contract.item)
	return "%s %d개가 모자랍니다" % [_name(contract.item), short] if short > 0 else ""


## 한 번에 다 넘기고 금화를 받음. 세 번 이어서 지키면 단골. 사건 기록 문장들 (못 넘기면 빈 배열)
func deliver() -> Array[String]:
	var t: TerritoryLogic = _terr()
	var lines: Array[String] = []
	if deliver_block() != "":
		return lines
	var item: String = contract.item
	t.shop.take(item, int(contract.qty))
	t.wages.tag("contract", "%s %d" % [_name(item), int(contract.qty)])
	t.gold += int(contract.reward)
	lines.append("상인 계약: %s %d개를 넘기고 금화 %d를 받았습니다." % [_name(item), int(contract.qty), int(contract.reward)])
	contract = {}
	streak += 1
	if not regular and streak >= _rules().regular_streak:
		regular = true
		lines.append("상인이 이제 우리 영지를 단골로 여깁니다. (무기 칸 %d · 계약 보상 +%d%%)" % [_rules().regular_weapon_slots, roundi((_rules().regular_reward_mult - 1.0) * 100)])
	return lines


## 받은 계약을 포기 (확인 창 다음). 문장
func abandon() -> String:
	return _break("포기했습니다") if accepted() else ""


## 상점 기본 칸의 무기 수
func weapon_slots() -> int:
	return _rules().regular_weapon_slots if regular else 1


# ── 저장 ──────────────────────────────────────────────

func to_dict() -> Dictionary:
	return {"period_start_day": start_day, "wanted": wanted.duplicate(true), "glut": glut.duplicate(), "fair_extra": fair_extra.duplicate(), "sold_today": sold_today.duplicate(), "sold_day": sold_day,
		"contract": contract.duplicate(), "streak": streak, "regular": regular}


## 옛 저장 (빈 사전): 다음 06:00에 첫 기간이 시작됨
func load_dict(d: Dictionary) -> void:
	start_day = int(d.get("period_start_day", -1))
	wanted.clear()
	for w: Dictionary in d.get("wanted", []):
		wanted.append({"id": String(w.id), "mult": float(w.mult)})
	glut = {}
	if not (d.get("glut", {}) as Dictionary).is_empty():
		glut = {"id": String(d.glut.id), "mult": float(d.glut.mult)}
	fair_extra = {}
	if not (d.get("fair_extra", {}) as Dictionary).is_empty():
		fair_extra = {"id": String(d.fair_extra.id), "mult": float(d.fair_extra.mult), "day": int(d.fair_extra.day)}
	sold_day = int(d.get("sold_day", -1))
	sold_today = {}
	for id: String in d.get("sold_today", {}):
		sold_today[id] = int(d.sold_today[id])
	contract = {}
	var c: Dictionary = d.get("contract", {})
	if not c.is_empty():
		contract = {"item": String(c.item), "qty": int(c.qty), "reward": int(c.reward), "deadline_day": int(c.deadline_day), "state": String(c.state)}
	streak = int(d.get("streak", 0))
	regular = bool(d.get("regular", false))
