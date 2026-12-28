class_name WageLedger
extends RefCounted
## 금화 장부 (C-186, residents.md 7장 · 9장): 세율 · 하루 들어온 돈 / 쓴 돈 · 06:00 급료와 큰 건물 유지비 · 외상 (빚) · 태업. 품삯은 일하는 영지민 모두에게 ★마다 (C-317).
## TerritoryLogic이 들고 있고 화면을 모른다. 새벽 결산 창 · 태업 창은 LedgerUi.
## 웹으로 치면 가계부 스토어: gold 세터가 움직인 돈을 여기에 알리고 (note), 06:00에 하루치를 닫음 (start_day).

const RATE_NAMES: Dictionary = {"light": "가볍게", "normal": "보통", "heavy": "무겁게"}
## 새 이야기 (C-308): 세금이 아니라 만든 물건을 얼마나 내다 파나
const SELL_NAMES: Dictionary = {"light": "조금 판다", "normal": "보통", "heavy": "많이 판다"}
const PAY_NAMES: Dictionary = {"cut": "줄인다 70%", "normal": "정액", "bonus": "웃돈 150%"}
## 금고 창에 보여 줄 날 수 (오늘까지)
const HISTORY_DAYS: int = 7

## 세율 (징세소 창): light · normal · heavy, 가볍게가 이어진 날
var rate: String = "normal"
var light_days: int = 0
## 품삯 지침 (C-205): cut · normal · bonus. 한 번 정하면 이어짐. 웃돈이 이어진 날
var pay_rule: String = "normal"
var bonus_days: int = 0
## 이 날 06:00부터 일하는 영지민 모두에게 품삯 (C-317, 첫 징세소 완공 다음 날. −1 = 아직)
var wage_from_day: int = -1
## 지난날들의 수지 [{day, net}] (오래된 순, 오늘 빼고 6일). net = 그날 들어온 돈 − 다음 06:00의 품삯 · 유지비 (건설 · 구입 · 밀린 품삯은 빼고)
var history: Array[Dictionary] = []
## 오늘 · 어제 움직인 돈: {tax, sale, contract (상인 계약, C-187), other (들어온 돈), spent (급료 말고 쓴 돈), detail: {줄: {이유: 금화}}}
var today: Dictionary = _empty_flow()
var yesterday: Dictionary = _empty_flow()
## 오늘 급료를 아직 안 냄 (결산 창이 뜰 차례)
var pending: bool = false
## 관리인 밀린 품삯 {동료 id: {"n": 금화, "since": 생긴 날}} (영지민은 영지민 데이터의 debt · debt_since)
var sup_debt: Dictionary = {}
## 밀린 제국 세금 · 밀리기 시작한 날 (C-308)
var empire_debt: int = 0
var empire_since: int = -1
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


# ── 새 이야기의 영지 살림 (C-308) ─────────────────────

## 장부소 · 의뢰 게시판이 열리는 날 (감찰 다음 날)
func realm_day() -> int:
	return _terr().rules.audit_day + 1


## 이날 새벽에 어제치 급료 · 제국 세금이 나가나 (이름을 올린 다음 날부터)
func realm_pays(day: int) -> bool:
	return _terr().realm_money and day > realm_day()


## 하루 제국 세금 (영지민 한 명당)
func empire_tax(day: int) -> int:
	return _terr().book.people.size() * _terr().rules.empire_tax_per_resident if realm_pays(day) else 0


## 영지 이름을 올리는 값: 영지민 수대로, 가진 금화의 절반까지
func found_fee() -> int:
	var t: TerritoryLogic = _terr()
	if not t.realm_money:
		return 0
	return mini(t.book.population() * t.rules.found_fee_per_resident, floori(maxi(t.gold, 0) * t.rules.found_fee_share))


func pay_found_fee() -> int:
	var fee: int = found_fee()
	if fee > 0:
		tag("spent", "영지 이름을 올린 값")
		_terr().gold -= fee
	return fee


## 세율 칩 이름 (새 이야기는 파는 양)
func rate_names() -> Dictionary:
	return SELL_NAMES if _terr().realm_money else RATE_NAMES


## 금화 1을 물건 몇 개로 쳐서 창고에서 거둬 감 (많이 쌓인 것부터, 먹을 것은 안 건드림). 가져간 것 한 줄
func _seize() -> String:
	var t: TerritoryLogic = _terr()
	var left: int = empire_debt * t.rules.empire_seize_per_gold
	var took: PackedStringArray = []
	var list: Array = Array(t.rules.empire_seize_res)
	list.sort_custom(func(a: String, b: String) -> bool: return t.amount_of(a) > t.amount_of(b))
	for res: String in list:
		var n: int = mini(left, t.amount_of(res))
		if n > 0:
			t.logistics.remove(res, n)
			took.append("%s %d" % [TerritoryLogic.resource_name(res), n])
			left -= n
	empire_debt = 0
	empire_since = -1
	return " · ".join(took)


## 오늘 치 + 밀린 제국 세금을 있는 만큼 냄. 모자라면 첫날은 의심만, 이틀째에도 남으면 창고에서 거둬 감
func _pay_empire(lines: Array[String]) -> void:
	var t: TerritoryLogic = _terr()
	var due: int = empire_tax(t.day) + empire_debt
	if due <= 0:
		return
	empire_debt = _pay_some(due)
	if empire_debt == 0:
		empire_since = -1
		return
	if empire_since < 0:
		empire_since = t.day
	t.secret.add(t.rules.empire_short_suspicion, "밀린 제국 세금")
	if t.day - empire_since < t.rules.empire_seize_after_days:
		lines.append("제국 세금 금화 %d가 밀렸습니다. 내일 새벽에도 남아 있으면 세리가 창고에서 물건으로 가져갑니다. (의심 +%d)" % [empire_debt, t.rules.empire_short_suspicion])
		return
	var owed: int = empire_debt
	var took: String = _seize()
	lines.append("세리가 밀린 세금 금화 %d 대신 창고에서 %s 가져갔습니다. 밀린 세금은 지워졌습니다. (의심 +%d)" % [owed,
		BattleTypes.josa(took, "을", "를") if took != "" else "빗자루 한 자루를", t.rules.empire_short_suspicion])


# ── 세율 (징세소) ─────────────────────────────────────

func rate_mult() -> float:
	var r: TerritoryRules = _terr().rules
	return {"light": r.tax_rate_light, "heavy": r.tax_rate_heavy}.get(rate, r.tax_rate_normal)


## 「세금이 무거움」이 걸려 있나 (징세소가 있을 때만)
func heavy_on() -> bool:
	return rate == "heavy" and _terr().count_built("tax_office") > 0


## 하루 끝 저울: 무겁게 = 매일 −1, 가볍게 = 3일 이어지면 +1 (사혈 「가볍게」와 같은 셈)
func daily_scale() -> void:
	var t: TerritoryLogic = _terr()
	if heavy_on():
		t.add_scale(t.rules.tax_heavy_scale, "세금 무겁게" if not t.realm_money else "많이 내다 팖")
	if rate == "light" and t.count_built("tax_office") > 0:
		light_days += 1
		if light_days >= t.rules.tax_light_days:
			light_days = 0
			t.add_scale(t.rules.tax_light_scale, "세금 가볍게" if not t.realm_money else "영지에 남겨 둠")
	else:
		light_days = 0


# ── 급료 · 유지비 ─────────────────────────────────────

## 첫 징세소가 완공됨 (낮 · 밤 공사 모두, C-317): dawn = 다음에 오는 06:00의 날. 한 번 정하면 징세소를 부숴도 그대로
func open_wages(dawn: int) -> void:
	if wage_from_day < 0:
		wage_from_day = dawn


## 이 날 06:00에 모두에게 품삯을 주나 (-1 = 오늘). 새 이야기 (C-308)는 영지 이름을 올린 다음 날부터
func started(on_day: int = -1) -> bool:
	var day: int = on_day if on_day >= 0 else _terr().day
	if _terr().realm_money:
		return realm_pays(day)
	return wage_from_day >= 0 and day >= wage_from_day


## ★마다 다른 일당 (솜씨가 없으면 ★1). 일터가 있는지는 안 봄
func star_wage(p: Dictionary) -> int:
	return _terr().rules.wage_by_star[_star(p) - 1]


static func _star(p: Dictionary) -> int:
	return clampi(ResidentBook.top_star(p), 1, 5)


## 높은 품삯 (wage_master, 새 이야기): 장인 또는 ★4 이상
static func _top_wage(p: Dictionary) -> bool:
	return String(p.get("grade", "")) == "artisan" or ResidentBook.top_star(p) >= 4


## 이 영지민이 on_day 06:00에 받을 일당 (-1 = 오늘). 정체를 숨긴 동료 · 일터 없음 0 · 시작 날 전엔 계약한 사람 (paid)만.
## 일터 = 앉은 칸 (work_pref): 아프거나 쓰러져 못 나간 날 (work 0)도 받음
## 새 이야기 (C-308): 숙련공 wage_skilled · 달인 · 장인 wage_master는 전처럼, 보통 영지민은 급료가 시작되면 ★마다 star_wage (C-334, -1 = 내일 새벽 기준)
func wage_of(p: Dictionary, on_day: int = -1) -> int:
	if _terr().realm_money:
		if bool(p.get("paid", false)):
			return _terr().rules.wage_master if _top_wage(p) else _terr().rules.wage_skilled
		return star_wage(p) if realm_pays(on_day if on_day >= 0 else _terr().day + 1) else 0  # ★마다 (C-317 · C-334)
	if String(p.get("companion_id", "")) != "" or int(p.get("work_pref", 0)) == 0:
		return 0
	if not started(on_day) and not bool(p.get("paid", false)):
		return 0
	return star_wage(p)


## 상태창 이름 옆: 「품삯 4」 · 「품삯 없음」 (시작 날 뒤 일터가 없음) · "" (아직)
func wage_text(p: Dictionary) -> String:
	if wage_of(p) > 0:
		return "품삯 %d" % wage_of(p)
	return "품삯 없음" if started() and String(p.get("companion_id", "")) == "" else ""


## 처음 모두에게 품삯이 나가는 날의 사건 기록 한 줄 (아니면 "", 대사는 임시)
func first_pay_line() -> String:
	if _terr().realm_money or _terr().day != wage_from_day or paid_people().is_empty():
		return ""
	return "오늘부터 일하는 사람에게 품삯을 줍니다. (영지민 %d명 · 금화 %d)" % [paid_people().size(), int(dues().wages)]


## 지침대로 실제로 줄 일당 (줄인다 = 한 사람씩 반올림). 웃돈은 여기 말고 bonus_cost로 따로
func _due(n: int, rule: String = pay_rule) -> int:
	return roundi(n * _terr().rules.wage_cut_mult) if rule == "cut" else n


## 한 사람 몫. 새 이야기 (C-308)의 보통 영지민은 급료가 시작된 뒤부터, 「줄인다」면 날마다 돌아가며 열에 일곱만
func _due_of(p: Dictionary, day: int, rule: String = pay_rule) -> int:
	if not _terr().realm_money or bool(p.get("paid", false)):
		return _due(wage_of(p, day), rule)
	if not realm_pays(day):
		return 0
	var r: TerritoryRules = _terr().rules
	return star_wage(p) if rule != "cut" or (int(p.id) * 3 + day) % 10 < r.wage_common_cut_of_ten else 0


## on_day 06:00에 품삯을 받는 영지민 (-1 = 오늘). 새 이야기는 숙련공부터, 9일 새벽부터 모두 (C-308)
func paid_people(on_day: int = -1) -> Array[Dictionary]:
	if _terr().realm_money:
		var all: bool = realm_pays(on_day if on_day >= 0 else _terr().day)
		return _terr().book.people.filter(func(p: Dictionary) -> bool: return all or bool(p.get("paid", false)))
	return _terr().book.people.filter(func(p: Dictionary) -> bool: return wage_of(p, on_day) > 0)


## 품삯이 밀린 영지민 (지금 일터가 없어도)
func debtors() -> Array[Dictionary]:
	return _terr().book.people.filter(func(p: Dictionary) -> bool: return int(p.get("debt", 0)) > 0)


## 품삯을 받는 관리인 (감독 칸에 앉았든 아니든, 혈족 빼고)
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


## 오늘 (또는 on_day 06:00에) 나갈 돈: {wages, sups, upkeep, debt, empire, empire_debt, total, wage_count (품삯 받는 사람 수), 그리고 줄마다 내역 list: [[이름, 금화]]}
## wage_list는 사람 이름 대신 ★별 묶음 [[이름, 금화, 툴팁 글 「★1 9명 × 1 = 9」]]. 새 이야기 (C-308)는 숙련공 이름 + 「보통 영지민 n명」 한 줄
func dues(on_day: int = -1) -> Dictionary:
	var t: TerritoryLogic = _terr()
	var day: int = on_day if on_day >= 0 else t.day
	var d: Dictionary = {"empire": empire_tax(day), "empire_debt": empire_debt, "wages": 0, "sups": 0, "upkeep": 0, "debt": 0, "total": 0, "wage_count": 0, "wage_list": [], "sup_list": [], "upkeep_list": [], "debt_list": []}
	if t.realm_money:
		var common: Array[int] = [0, 0]  # 보통 영지민은 한 줄로 [사람, 금화]
		for p in paid_people(day):
			var pay: int = _due_of(p, day)
			d.wages += pay
			d.wage_count += 1
			if bool(p.get("paid", false)):
				d.wage_list.append([String(p.name), pay])
			else:
				common[0] += 1
				common[1] += pay
		if common[0] > 0:
			d.wage_list.append(["보통 영지민 %d명" % common[0], common[1]])
	else:
		var by_star: PackedInt32Array = [0, 0, 0, 0, 0]
		for p in paid_people(on_day):
			by_star[_star(p) - 1] += 1
		for i in by_star.size():
			if by_star[i] > 0:
				var each: int = _due(t.rules.wage_by_star[i])
				d.wages += each * by_star[i]
				d.wage_count += by_star[i]
				d.wage_list.append(["★%d" % (i + 1), each * by_star[i], "★%d %d명 × %d = %d" % [i + 1, by_star[i], each, each * by_star[i]]])
	for p in debtors():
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
	d.total = d.wages + d.sups + d.upkeep + d.debt + d.empire + d.empire_debt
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
func pay_total(rule: String, on_day: int = -1) -> int:
	var n: int = 0
	var day: int = on_day
	if day < 0 and _terr().realm_money:  # 새 이야기: 결산 전이면 오늘, 냈으면 내일 치
		day = _terr().day + (0 if pending else 1)
	for p in paid_people(day):
		n += _due_of(p, day if day >= 0 else _terr().day, rule)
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
	var d: Dictionary = dues(t.day + 1)
	var extra: int = extra_of(d, t.gold + tax_left)
	var out: int = int(d.total) + extra
	return {"tax_left": tax_left, "dues": d, "extra": extra, "out": out, "tomorrow": t.gold + tax_left - out,
		"net": income(today) + tax_left - (out - int(d.debt) - int(d.empire_debt))}


## 06:00 (start_day): 어제 장부를 닫고 오늘 낼 것을 봄. 2일부터. 낼 것도 어제 변화도 없으면 창 없음
func start_day() -> void:
	var t: TerritoryLogic = _terr()
	yesterday = today
	if t.day >= 2:
		history.append({"day": t.day - 1, "net": income(yesterday)})  # 품삯 · 유지비는 settle이 뺌
		while history.size() > HISTORY_DAYS - 1:
			history.pop_front()
	today = _empty_flow()
	for id: String in sup_debt.keys():  # 떠난 관리인의 빚은 사라짐
		if not t.companions.has(id):
			sup_debt.erase(id)
	pending = false
	if t.day < 2:
		return
	if dues().total == 0 and income(yesterday) == 0 and int(yesterday.spent) == 0:
		return
	pending = true


## 오늘 급료를 정산함. 품삯은 지침 (pay_rule)대로. choice: pay (다 냄) · debt (외상, 급료 먼저) · empire (제국 세금 먼저, C-308) · squeeze (피의 압박). 결과 문장들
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
	if choice in ["empire", "squeeze"]:
		_pay_empire(lines)
	var cost: int = before - t.gold + (int(d.empire) if choice in ["pay", "debt"] else 0) + (0 if choice == "squeeze" else int(d.wages) + int(d.sups) + extra)
	if not history.is_empty():
		history[-1].net = int(history[-1].net) - cost
	if extra <= 0:
		bonus_days = 0
	if choice == "squeeze":
		_squeeze(lines)
	else:
		_pay_people()
		if choice in ["pay", "debt"]:
			_pay_empire(lines)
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
			lines.append("웃돈을 얹어 주었습니다. (품삯 받는 영지민 기분 +%d%s)" % [r.wage_bonus_mood, " · 저울 %+d" % r.wage_bonus_scale if third else ""])
		elif pay_rule == "cut" and int(d.wages) + int(d.sups) > 0:
			for p in paid_people():
				if t.realm_money or _due(wage_of(p)) < wage_of(p):  # 실제로 줄어든 사람만 (★1은 그대로, C-317)
					t.book.add_memory_text(p, "wage_rule", "품삯이 깎임", r.wage_cut_mood, 3)
			_loyalty(paid_sups(), r.wage_cut_mood)
			lines.append("품삯을 줄여 주었습니다. (품삯이 줄어든 영지민 기분 %d)" % r.wage_cut_mood)
		var left: int = total_debt()
		if left > 0:
			t.secret.add(r.wage_unpaid_suspicion, "밀린 품삯")
			_loyalty(sup_debt.keys(), -5)
			lines.append("품삯 금화 %d가 밀렸습니다. (못 받은 사람 기분 %d · 의심 +%d)" % [left, r.wage_unpaid_mood, r.wage_unpaid_suspicion])
	if before != t.gold:
		lines.push_front("장부: 급료 · 유지비%s로 금화 −%d (남은 금화 %d)" % [" · 제국 세금" if int(d.empire) + int(d.empire_debt) > 0 else "", before - t.gold, t.gold])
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
		var short: int = _pay_some(_due_of(p, t.day))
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
	for p in debtors():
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
	for p in debtors():
		n += int(p.debt)
	for id: String in sup_debt:
		n += int(sup_debt[id].n)
	return n


## 피의 압박: 오늘 급료와 빚을 없앰
func _squeeze(lines: Array[String]) -> void:
	var t: TerritoryLogic = _terr()
	var r: TerritoryRules = t.rules
	for p in t.book.people:
		if int(p.get("debt", 0)) <= 0 and wage_of(p) <= 0:
			continue
		p.debt = 0
		t.book.add_memory_text(p, "wage_squeeze", "품삯 얘기를 꺼냈다가", r.wage_squeeze_mood, 3)
	sup_debt.clear()
	_loyalty(paid_sups(), r.wage_squeeze_mood)
	t.add_scale(r.wage_squeeze_scale, "피의 압박")
	lines.append("세바스: …품삯 얘기를 꺼낸 자는 영주님 침실로 오라 하셨습니다. (오늘 품삯 없음 · 저울 %d)" % r.wage_squeeze_scale)


## 관리인은 기분이 없어 충성으로 (0~100)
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
	var angry: Array[Dictionary] = debtors().filter(func(p: Dictionary) -> bool:
		return t.day - int(p.get("debt_since", t.day)) >= t.rules.strike_after_days and not bool(p.get("down", false)))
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


# ── 저장 ──────────────────────────────────────────────

func to_dict() -> Dictionary:
	return {"rate": rate, "light_days": light_days, "empire_debt": empire_debt, "empire_since": empire_since, "pay_rule": pay_rule, "bonus_days": bonus_days, "wage_from_day": wage_from_day, "history": history.duplicate(true), "today": today.duplicate(true), "yesterday": yesterday.duplicate(true), "pending": pending,
		"sup_debt": sup_debt.duplicate(true), "off_uids": off_uids.duplicate(), "off_day": off_day, "strike": strike.duplicate(true)}


func load_dict(d: Dictionary) -> void:
	reset_flow()  # 불러오며 금고를 채운 것은 장부에 안 적음
	_tag = []
	rate = String(d.get("rate", "normal"))
	light_days = int(d.get("light_days", 0))
	pay_rule = String(d.get("pay_rule", "normal"))
	empire_debt = int(d.get("empire_debt", 0))
	empire_since = int(d.get("empire_since", -1))
	bonus_days = int(d.get("bonus_days", 0))
	# 옛 저장 (C-317 전): 징세소가 이미 있으면 다음 날부터. 품삯을 받던 사람 (paid)은 그대로 이어짐
	wage_from_day = int(d.get("wage_from_day", _terr().day + 1 if _terr().count_built("tax_office") > 0 else -1))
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
