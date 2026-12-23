class_name WageLedger
extends RefCounted
## 금화 장부 (C-186, residents.md 7장 · 9장): 세율 · 하루 들어온 돈 / 쓴 돈 · 06:00 급료와 큰 건물 유지비 · 외상 (빚) · 태업 · 품삯 요청.
## TerritoryLogic이 들고 있고 화면을 모른다. 새벽 결산 창 · 태업 창은 LedgerUi.
## 웹으로 치면 가계부 스토어: gold 세터가 움직인 돈을 여기에 알리고 (note), 06:00에 하루치를 닫음 (start_day).

const RATE_NAMES: Dictionary = {"light": "가볍게", "normal": "보통", "heavy": "무겁게"}
const PAY_NAMES: Dictionary = {"cut": "줄인다 70%", "normal": "정액", "bonus": "웃돈 150%"}
## 금고 창에 보여 줄 날 수 (오늘까지)
const HISTORY_DAYS: int = 7

## 세율 (징세소 창): light · normal · heavy, 가볍게가 이어진 날
var rate: String = "normal"
var light_days: int = 0
## 품삯 지침 (C-205): cut · normal · bonus. 한 번 정하면 이어짐. 웃돈이 이어진 날
var pay_rule: String = "normal"
var bonus_days: int = 0
## 지난날들의 수지 [{day, net}] (오래된 순, 오늘 빼고 6일). net = 그날 들어온 돈 − 다음 06:00의 품삯 · 유지비 (건설 · 구입 · 밀린 품삯은 빼고)
var history: Array[Dictionary] = []
## 오늘 · 어제 움직인 돈: {tax, sale, contract (상인 계약, C-187), other (들어온 돈), spent (급료 말고 쓴 돈), detail: {줄: {이유: 금화}}}
var today: Dictionary = _empty_flow()
var yesterday: Dictionary = _empty_flow()
## 오늘 급료를 아직 안 냄 (결산 창이 뜰 차례)
var pending: bool = false
## 감독관 밀린 품삯 {동료 id: {"n": 금화, "since": 생긴 날}} (영지민은 영지민 데이터의 debt · debt_since)
var sup_debt: Dictionary = {}
## 유지비가 밀려 오늘 멈춘 건물 uid
var off_uids: Array[int] = []
var off_day: int = -1
## 태업: {day, leader, ids, choice ("" 아직 · pay · rest · show)}
var strike: Dictionary = {}
## 다음에 움직일 돈의 이름표 (한 번 쓰면 지워짐): [줄, 이유]
var _tag: Array = []
var _t: WeakRef


func _init(territory: TerritoryLogic) -> void:
	_t = weakref(territory)


func _terr() -> TerritoryLogic:
	return _t.get_ref()


static func _empty_flow() -> Dictionary:
	return {"tax": 0, "sale": 0, "contract": 0, "other": 0, "spent": 0, "detail": {}}


# ── 들어온 돈 · 쓴 돈 ─────────────────────────────────

## 바로 다음에 움직일 금화의 이름표. line = tax · sale · contract · other · spent · wage (급료, 「그 밖에 쓴 돈」에 안 셈)
func tag(line: String, why: String = "") -> void:
	_tag = [line, why]


## 금화가 안 움직였을 수도 있는 비용 뒤에 이름표를 뗌
func tag_clear() -> void:
	_tag = []


## 금화가 움직임 (TerritoryLogic.gold 세터가 부름)
func note(delta: int) -> void:
	var line: String = String(_tag[0]) if not _tag.is_empty() else ("other" if delta > 0 else "spent")
	var why: String = String(_tag[1]) if not _tag.is_empty() else ""
	_tag = []
	if delta == 0 or line == "wage":
		return
	today[line] = int(today[line]) + (-delta if line == "spent" else delta)
	if not today.detail.has(line):
		today.detail[line] = {}
	var key: String = why if why != "" else "그 밖에"
	today.detail[line][key] = int(today.detail[line].get(key, 0)) + absi(delta)


## 장부를 비움 (새 게임 · 테스트 영지를 채운 뒤)
func reset_flow() -> void:
	today = _empty_flow()
	yesterday = _empty_flow()
	history.clear()


static func income(flow: Dictionary) -> int:
	return int(flow.tax) + int(flow.sale) + int(flow.contract) + int(flow.other)


# ── 세율 (징세소) ─────────────────────────────────────

func rate_mult() -> float:
	var r: TerritoryRules = _terr().rules
	return {"light": r.tax_rate_light, "heavy": r.tax_rate_heavy}.get(rate, r.tax_rate_normal)


## 「세금이 무거움」이 걸려 있나 (징세소가 있을 때만)
func heavy_on() -> bool:
	return rate == "heavy" and _terr().count_built("tax_office") > 0


## 하루 끝 저울: 무겁게 = 매일 −1, 가볍게 = 3일 이어지면 +1 (헌혈 「가볍게」와 같은 셈)
func daily_scale() -> void:
	var t: TerritoryLogic = _terr()
	if heavy_on():
		t.add_scale(t.rules.tax_heavy_scale, "세금 무겁게")
	if rate == "light" and t.count_built("tax_office") > 0:
		light_days += 1
		if light_days >= t.rules.tax_light_days:
			light_days = 0
			t.add_scale(t.rules.tax_light_scale, "세금 가볍게")
	else:
		light_days = 0


# ── 급료 · 유지비 ─────────────────────────────────────

## 이 영지민의 일당 (무급 0 · 숙련 2 · 장인 ★4부터 3)
func wage_of(p: Dictionary) -> int:
	if not bool(p.get("paid", false)):
		return 0
	return _terr().rules.wage_master if _is_master(p) else _terr().rules.wage_skilled


static func _top_star(p: Dictionary) -> int:
	var top: int = 0
	for key: String in p.get("skills", {}):
		top = maxi(top, int(p.skills[key]))
	return top


static func _is_master(p: Dictionary) -> bool:
	return String(p.get("grade", "")) == "artisan" or _top_star(p) >= 4


## 지침대로 실제로 줄 일당 (줄인다 = 한 사람씩 반올림). 웃돈은 여기 말고 bonus_cost로 따로
func _due(n: int, rule: String = pay_rule) -> int:
	return roundi(n * _terr().rules.wage_cut_mult) if rule == "cut" else n


func paid_people() -> Array[Dictionary]:
	return _terr().book.people.filter(func(p: Dictionary) -> bool: return bool(p.get("paid", false)))


## 품삯을 받는 감독관 (감독 칸에 앉았든 아니든, 혈족 빼고)
func paid_sups() -> Array[String]:
	var t: TerritoryLogic = _terr()
	var list: Array[String] = []
	for id: String in t.companions:
		if id != "lord" and not bool(t.companions[id].get("kin", false)):
			list.append(id)
	return list


## 이 건물의 하루 유지비 금화 (짓는 중이면 0)
func upkeep_of(b: Dictionary) -> int:
	if int(b.days_left) > 0:
		return 0
	var tier: Dictionary = _terr().home_tier(b)  # 집은 단계마다 (C-188)
	if not tier.is_empty():
		return int(tier.upkeep)
	return TerritoryLogic.building_data(b.id).upkeep_gold


## 오늘 나갈 돈: {wages, sups, upkeep, debt, total, 그리고 줄마다 내역 list: [[이름, 금화]]}
func dues() -> Dictionary:
	var t: TerritoryLogic = _terr()
	var d: Dictionary = {"wages": 0, "sups": 0, "upkeep": 0, "debt": 0, "total": 0, "wage_list": [], "sup_list": [], "upkeep_list": [], "debt_list": []}
	for p in paid_people():
		d.wages += _due(wage_of(p))
		d.wage_list.append([String(p.name), _due(wage_of(p))])
		if int(p.get("debt", 0)) > 0:
			d.debt += int(p.debt)
			d.debt_list.append([String(p.name), int(p.debt)])
	for id in paid_sups():
		var n: int = _due(_sup_wage(id))
		d.sups += n
		d.sup_list.append(["%s ★%d" % [t.companion_name(id), int(t.companions[id].get("star", 1))], n])
		if sup_debt.has(id):
			d.debt += int(sup_debt[id].n)
			d.debt_list.append([t.companion_name(id), int(sup_debt[id].n)])
	for b in t.buildings:
		if upkeep_of(b) > 0:
			d.upkeep += upkeep_of(b)
			d.upkeep_list.append([t.home_name(b), upkeep_of(b)])
	d.total = d.wages + d.sups + d.upkeep + d.debt
	return d


func _sup_wage(id: String) -> int:
	return int(_terr().companions[id].get("star", 1)) * _terr().rules.wage_supervisor_per_star


## 웃돈: 오늘 급료 (유지비 · 빚 빼고)에 더 얹을 금화
func bonus_cost(d: Dictionary) -> int:
	return ceili((int(d.wages) + int(d.sups)) * (_terr().rules.wage_bonus_mult - 1.0))


## 지침이 웃돈일 때 오늘 얹어 줄 금화. 금고가 모자라면 0 (정액만)
func extra_of(d: Dictionary, have: int) -> int:
	var extra: int = bonus_cost(d) if pay_rule == "bonus" else 0
	return extra if have >= int(d.total) + extra else 0


## 이 지침이면 하루 품삯이 모두 얼마 (금고 창 칩)
func pay_total(rule: String) -> int:
	var n: int = 0
	for p in paid_people():
		n += _due(wage_of(p), rule)
	for id in paid_sups():
		n += _due(_sup_wage(id), rule)
	return ceili(n * _terr().rules.wage_bonus_mult) if rule == "bonus" else n


## 이 세율이면 하루 세금이 얼마 (징세소가 없으면 0)
func tax_per_day(for_rate: String = rate) -> float:
	var t: TerritoryLogic = _terr()
	var keep: String = rate
	rate = for_rate
	var n: float = 0.0
	for b in t.buildings:
		if b.id == "tax_office" and int(b.days_left) == 0:
			n += float(t.daily_yield(b).get("gold", 0.0)) * t.edict_production_mult()
	rate = keep
	return n


## 금고 창 (C-205): 오늘 더 들어올 세금 · 내일 06:00에 나갈 돈 · 내일 아침 금고 · 오늘 수지
func forecast() -> Dictionary:
	var t: TerritoryLogic = _terr()
	var hours: int = maxi(ceili((t.work_end() - t.minute) / 60.0), 0)  # 세금은 한 시간이 찰 때마다
	var tax_left: int = roundi(tax_per_day() * hours * 60.0 / t.rules.work_end_minute)
	var d: Dictionary = dues()
	var extra: int = extra_of(d, t.gold + tax_left)
	var out: int = int(d.total) + extra
	return {"tax_left": tax_left, "dues": d, "extra": extra, "out": out, "tomorrow": t.gold + tax_left - out,
		"net": income(today) + tax_left - (out - int(d.debt))}


## 06:00 (start_day): 어제 장부를 닫고 오늘 낼 것을 봄. 2일부터. 낼 것도 어제 변화도 없으면 창 없음
func start_day() -> void:
	var t: TerritoryLogic = _terr()
	yesterday = today
	if t.day >= 2:
		history.append({"day": t.day - 1, "net": income(yesterday)})  # 품삯 · 유지비는 settle이 뺌
		while history.size() > HISTORY_DAYS - 1:
			history.pop_front()
	today = _empty_flow()
	for id: String in sup_debt.keys():  # 떠난 감독관의 빚은 사라짐
		if not t.companions.has(id):
			sup_debt.erase(id)
	pending = false
	if t.day < 2:
		return
	if dues().total == 0 and income(yesterday) == 0 and int(yesterday.spent) == 0:
		return
	pending = true


## 오늘 급료를 정산함. 품삯은 지침 (pay_rule)대로. choice: pay (다 냄) · debt (외상) · squeeze (피의 압박). 결과 문장들
func settle(choice: String) -> Array[String]:
	var t: TerritoryLogic = _terr()
	var r: TerritoryRules = t.rules
	var lines: Array[String] = []
	if not pending:
		return lines
	var d: Dictionary = dues()
	if choice == "pay" and t.gold < int(d.total):
		return lines
	pending = false
	var before: int = t.gold
	var extra: int = extra_of(d, t.gold) if choice == "pay" else 0
	_pay_upkeep(lines)
	var cost: int = before - t.gold + (0 if choice == "squeeze" else int(d.wages) + int(d.sups) + extra)
	if not history.is_empty():
		history[-1].net = int(history[-1].net) - cost
	if extra <= 0:
		bonus_days = 0
	if choice == "squeeze":
		_squeeze(lines)
	else:
		_pay_people()
		if extra > 0:
			_spend(extra)
			for p in paid_people():
				t.book.add_memory_text(p, "wage_rule", "웃돈", r.wage_bonus_mood, 3)
			_loyalty(paid_sups(), r.wage_bonus_mood)
			bonus_days += 1
			var third: bool = bonus_days >= r.wage_bonus_days
			if third:
				bonus_days = 0
				t.add_scale(r.wage_bonus_scale, "웃돈")
			lines.append("웃돈을 얹어 주었습니다. (유급 영지민 기분 +%d%s)" % [r.wage_bonus_mood, " · 저울 %+d" % r.wage_bonus_scale if third else ""])
		elif pay_rule == "cut" and int(d.wages) + int(d.sups) > 0:
			for p in paid_people():
				t.book.add_memory_text(p, "wage_rule", "품삯이 깎임", r.wage_cut_mood, 3)
			_loyalty(paid_sups(), r.wage_cut_mood)
			lines.append("품삯을 줄여 주었습니다. (유급 영지민 기분 %d)" % r.wage_cut_mood)
		var left: int = total_debt()
		if left > 0:
			t.secret.add(r.wage_unpaid_suspicion, "밀린 품삯")
			_loyalty(sup_debt.keys(), -5)
			lines.append("품삯 금화 %d가 밀렸습니다. (못 받은 사람 기분 %d · 의심 +%d)" % [left, r.wage_unpaid_mood, r.wage_unpaid_suspicion])
	if before != t.gold:
		lines.push_front("장부: 급료 · 유지비로 금화 −%d (남은 금화 %d)" % [before - t.gold, t.gold])
	return lines


## 결산 창 없이 시계가 가면 (화면 없는 진행): 낼 수 있으면 내고 모자라면 외상
func auto_settle() -> Array[String]:
	return settle("pay" if _terr().gold >= int(dues().total) else "debt")


func _spend(n: int) -> void:
	if n > 0:
		tag("wage")
		_terr().gold -= n


## 유지비 먼저. 모자란 건물은 오늘 멈춤
func _pay_upkeep(lines: Array[String]) -> void:
	var t: TerritoryLogic = _terr()
	off_uids.clear()
	off_day = t.day
	var names: PackedStringArray = []
	var homes: PackedStringArray = []
	for b in t.buildings:
		var cost: int = upkeep_of(b)
		if cost <= 0:
			continue
		if t.gold >= cost:
			_spend(cost)
		else:
			off_uids.append(int(b.uid))
			if t.is_home(b):  # 집은 안 멈춤 (C-188): 오늘 + 집 기분만 없음 (− 는 그대로, C-257)
				if int(t.home_tier(b).get("mood", 0)) > 0:
					homes.append(t.home_name(b))
				continue
			b.off_day = t.day
			names.append(TerritoryLogic.building_data(b.id).display_name)
	if not names.is_empty():
		lines.append("유지비가 밀려 오늘 멈췄습니다: %s" % ", ".join(names))
	if not homes.is_empty():
		lines.append("집 유지비가 밀려 오늘은 집 기분 보너스가 없습니다: %s" % ", ".join(homes))


## 이 건물이 유지비가 밀려 멈췄나 (건물 창 이유)
func upkeep_short(b: Dictionary) -> bool:
	return off_day == _terr().day and off_uids.has(int(b.uid))


## 빚 먼저, 그다음 오늘 품삯. 못 준 만큼 빚으로
func _pay_people() -> void:
	var t: TerritoryLogic = _terr()
	_pay_debts()
	for p in paid_people():
		var short: int = _pay_some(_due(wage_of(p)))
		if short > 0:
			if int(p.get("debt", 0)) <= 0:
				p.debt_since = t.day
			p.debt = int(p.get("debt", 0)) + short
	for id in paid_sups():
		var short: int = _pay_some(_due(_sup_wage(id)))
		if short > 0:
			var owed: Dictionary = sup_debt.get(id, {"n": 0, "since": t.day})
			owed.n = int(owed.n) + short
			sup_debt[id] = owed


func _pay_debts() -> void:
	for p in paid_people():
		p.debt = _pay_some(int(p.get("debt", 0)))
	for id: String in sup_debt.keys():
		sup_debt[id].n = _pay_some(int(sup_debt[id].n))
		if int(sup_debt[id].n) <= 0:
			sup_debt.erase(id)


## 있는 만큼 내고 모자란 금화를 돌려줌
func _pay_some(n: int) -> int:
	var give: int = clampi(_terr().gold, 0, maxi(n, 0))
	_spend(give)
	return maxi(n, 0) - give


func total_debt() -> int:
	var n: int = 0
	for p in paid_people():
		n += int(p.get("debt", 0))
	for id: String in sup_debt:
		n += int(sup_debt[id].n)
	return n


## 피의 압박: 오늘 급료와 빚을 없앰
func _squeeze(lines: Array[String]) -> void:
	var t: TerritoryLogic = _terr()
	var r: TerritoryRules = t.rules
	for p in paid_people():
		p.debt = 0
		t.book.add_memory_text(p, "wage_squeeze", "품삯 얘기를 꺼냈다가", r.wage_squeeze_mood, 3)
	sup_debt.clear()
	_loyalty(paid_sups(), r.wage_squeeze_mood)
	t.add_scale(r.wage_squeeze_scale, "피의 압박")
	lines.append("세바스: …품삯 얘기를 꺼낸 자는 영주님 침실로 오라 하셨습니다. (오늘 품삯 없음 · 저울 %d)" % r.wage_squeeze_scale)


## 감독관은 기분이 없어 충성으로 (0~100)
func _loyalty(ids: Array, amount: int) -> void:
	for id: String in ids:
		var info: Dictionary = _terr().companions.get(id, {})
		if not info.is_empty():
			info.loyalty = clampi(int(info.get("loyalty", 50)) + amount, 0, 100)


# ── 태업 ──────────────────────────────────────────────

## 07:00: 빚이 생긴 지 2일째에도 남아 있으면 태업. 하루 한 번. 문장 ("" = 없음)
func strike_check() -> String:
	var t: TerritoryLogic = _terr()
	if int(strike.get("day", -1)) == t.day:
		return ""
	var angry: Array[Dictionary] = paid_people().filter(func(p: Dictionary) -> bool:
		return int(p.get("debt", 0)) > 0 and t.day - int(p.get("debt_since", t.day)) >= t.rules.strike_after_days and not bool(p.get("down", false)))
	if angry.is_empty():
		return ""
	var leader: Dictionary = angry[0]
	for p in angry:
		if t.book.mood(p) < t.book.mood(leader):
			leader = p
	var place: Vector2 = _work_place(leader)
	var pool: Array[Dictionary] = t.book.people.filter(func(p: Dictionary) -> bool:
		return p != leader and int(p.get("work", 0)) != 0 and String(p.get("job", "idle")) != "idle" and t.book.works_in(p, "day"))
	pool.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var same_a: bool = int(a.work) == int(leader.get("work", 0))
		var same_b: bool = int(b.work) == int(leader.get("work", 0))
		if same_a != same_b:
			return same_a
		var da: float = _work_place(a).distance_squared_to(place)
		var db: float = _work_place(b).distance_squared_to(place)
		return da < db if not is_equal_approx(da, db) else int(a.id) < int(b.id))
	var ids: Array[int] = [int(leader.id)]
	for p in pool.slice(0, maxi(t.rules.strike_max_people - 1, 0)):
		ids.append(int(p.id))
	strike = {"day": t.day, "leader": int(leader.id), "ids": ids, "choice": ""}
	t.logistics.dirty = true
	return "✊ %s 앞장서 %d명이 일을 멈췄습니다. 품삯이 밀렸다고 합니다." % [BattleTypes.josa(String(leader.name), "이", "가"), ids.size()]


func _work_place(p: Dictionary) -> Vector2:
	var b: Dictionary = _terr().by_uid(int(p.get("work", 0)))
	return _terr().center_of(b) if not b.is_empty() else _terr().book.home_center(p)


## 태업 창이 뜰 차례
func strike_due() -> bool:
	return int(strike.get("day", -1)) == _terr().day and String(strike.get("choice", "")) == ""


## 오늘 일을 멈추고 모여 있는 사람인가
func striking(p: Dictionary) -> bool:
	return not strike.is_empty() and int(strike.day) == _terr().day and String(strike.choice) in ["", "rest"] and (strike.ids as Array).has(int(p.get("id", 0)))


func strikers() -> Array[Dictionary]:
	var list: Array[Dictionary] = []
	for id: int in strike.get("ids", []):
		var p: Dictionary = _terr().book.by_id(id)
		if not p.is_empty():
			list.append(p)
	return list


## 태업에 답함: pay (밀린 품삯을 다 줌) · rest (하루 쉼) · show (교수대 구경, 없으면 꾸짖음). 결과 문장
func answer_strike(choice: String) -> String:
	var t: TerritoryLogic = _terr()
	var r: TerritoryRules = t.rules
	if not strike_due():
		return ""
	match choice:
		"pay":
			if t.gold < total_debt():
				return ""
			var paid: int = total_debt()
			_pay_debts()
			for p in strikers():
				t.book.add_memory_text(p, "strike", "밀린 품삯을 받음", r.strike_pay_mood, 3)
			strike.choice = choice
			t.logistics.dirty = true
			return "밀린 품삯 금화 %d를 다 주었습니다. 모두 일터로 돌아갑니다." % paid
		"rest":
			t.add_scale(r.strike_rest_scale, "태업을 봐줌")
			strike.choice = choice
			return "오늘 하루는 쉬게 했습니다. 빚은 그대로입니다. (저울 +%d)" % r.strike_rest_scale
		"show":
			var gallows: bool = t.count_built("gallows") > 0
			var scale: int = r.strike_gallows_scale if gallows else r.strike_scold_scale
			t.add_scale(scale, "태업을 누름")
			for p in strikers():
				t.book.add_memory_text(p, "strike", "교수대를 구경함" if gallows else "본보기로 혼남", r.strike_gallows_mood, 5)
			var leader: Dictionary = t.book.by_id(int(strike.leader))
			if not leader.is_empty():
				leader.leave_day = t.day  # 그날은 태도 「떠날 마음」
			strike.choice = choice
			t.logistics.dirty = true
			return "%s 모두 말없이 일터로 돌아갔습니다. (저울 %d)" % ["교수대를 한 바퀴 돌고 나니" if gallows else "본보기로 꾸짖고 나니", scale]
	return ""


# ── 품삯 요청 (숙련이 되면) ───────────────────────────

## 이 무급 숙련 영지민이 청원하러 올 날 (-1 = 안 옴)
func raise_day_of(p: Dictionary) -> int:
	if bool(p.get("paid", false)) or p.has("companion_id") or int(p.get("raise_no", 0)) >= 2:
		return -1
	if _top_star(p) < 3 and String(p.get("grade", "")) == "":
		return -1
	if int(p.get("raise_day", -1)) >= 0:
		return int(p.raise_day)
	return int(p.get("arrived", 0)) + _terr().rules.raise_request_delay_days


## 오늘 품삯을 달라고 올 사람들 (오래 기다린 순)
func raise_people() -> Array[Dictionary]:
	var t: TerritoryLogic = _terr()
	var list: Array[Dictionary] = t.book.people.filter(func(p: Dictionary) -> bool:
		return raise_day_of(p) >= 0 and raise_day_of(p) <= t.day and t.book.attitude(p) != "scared")
	list.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return raise_day_of(a) < raise_day_of(b) if raise_day_of(a) != raise_day_of(b) else int(a.id) < int(b.id))
	return list


func answer_raise(p: Dictionary, yes: bool) -> String:
	var t: TerritoryLogic = _terr()
	var r: TerritoryRules = t.rules
	if yes:
		p.paid = true
		t.book.add_memory_text(p, "raise", "품삯을 받게 됨", r.raise_accept_mood, 5)
		return "%s 이제 품삯을 받습니다. (하루 금화 %d · 기분 +%d)" % [BattleTypes.josa(String(p.name), "은", "는"), wage_of(p), r.raise_accept_mood]
	p.raise_no = int(p.get("raise_no", 0)) + 1
	p.raise_day = t.day + r.raise_retry_days
	var last: bool = int(p.raise_no) >= 2
	t.book.add_memory_text(p, "raise", "품삯을 거절당함", r.raise_refuse2_mood if last else r.raise_refuse_mood, 7 if last else 5)
	return "%s의 청을 거절했습니다. %s" % [p.name, "다시는 말을 꺼내지 않을 눈치입니다." if last else "빈손을 한 번 내려다보고 나갔습니다."]


# ── 저장 ──────────────────────────────────────────────

func to_dict() -> Dictionary:
	return {"rate": rate, "light_days": light_days, "pay_rule": pay_rule, "bonus_days": bonus_days, "history": history.duplicate(true), "today": today.duplicate(true), "yesterday": yesterday.duplicate(true), "pending": pending,
		"sup_debt": sup_debt.duplicate(true), "off_uids": off_uids.duplicate(), "off_day": off_day, "strike": strike.duplicate(true)}


func load_dict(d: Dictionary) -> void:
	reset_flow()  # 불러오며 금고를 채운 것은 장부에 안 적음
	_tag = []
	rate = String(d.get("rate", "normal"))
	light_days = int(d.get("light_days", 0))
	pay_rule = String(d.get("pay_rule", "normal"))
	bonus_days = int(d.get("bonus_days", 0))
	for h: Dictionary in d.get("history", []):
		history.append({"day": int(h.day), "net": int(h.net)})
	today = _load_flow(d.get("today", {}))
	yesterday = _load_flow(d.get("yesterday", {}))
	pending = bool(d.get("pending", false))
	off_day = int(d.get("off_day", -1))
	off_uids.clear()
	for uid in d.get("off_uids", []):
		off_uids.append(int(uid))
	sup_debt.clear()
	for id: String in d.get("sup_debt", {}):
		sup_debt[id] = {"n": int(d.sup_debt[id].n), "since": int(d.sup_debt[id].since)}
	strike = {}
	var s: Dictionary = d.get("strike", {})
	if not s.is_empty():
		strike = {"day": int(s.day), "leader": int(s.leader), "ids": Array(s.ids).map(func(x: Variant) -> int: return int(x)), "choice": String(s.choice)}


static func _load_flow(raw: Dictionary) -> Dictionary:
	var flow: Dictionary = _empty_flow()
	for key: String in ["tax", "sale", "contract", "other", "spent"]:
		flow[key] = int(raw.get(key, 0))
	for line: String in raw.get("detail", {}):
		flow.detail[line] = {}
		for why: String in raw.detail[line]:
			flow.detail[line][why] = int(raw.detail[line][why])
	return flow
