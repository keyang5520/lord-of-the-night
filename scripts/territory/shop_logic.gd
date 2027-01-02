class_name ShopLogic
extends RefCounted
## 상점 (merchant.md, C-086): 상인이 찾아와 여는 가게. 지하 연구 「장사」로 열림 (C-189) → 상인 방문 (부탁 한마디) → 지으면 매일 06:00~22:00 사고팜.
## 기본 칸 (아침마다 다시 채움) + 장날(4 · 11 · 18 · 25일) 금색 칸. 팔기 = 귀중품 · 재료 1개씩 + 자원 10개 묶음.
## TerritoryLogic이 들고 있고 화면을 모른다 (상점 화면은 ShopScreen). 산 장비는 castle.bought_gear로 (런이 가방에 넣음)

## 상인 방문: "none" 아직 · "later" 나중에 (visit_day에 다시 옴) · "unlocked" 만남 끝 (짓는 것은 연구만 봄, 지었는지는 built())
var state: String = "none"
var visit_day: int = -1
## 첫 1채는 상인이 재료 절반을 냄 (다시 지으면 정가)
var discount_used: bool = false
## 오늘 놓인 물건: [{kind: gear · bundle · item, id, amount, price, grade, left, count, festival}]
var stock: Array[Dictionary] = []
var stock_day: int = -1
## 시세 · 납품 계약 · 단골 (C-187)
var market: MarketLogic
var _t: WeakRef


func _init(territory: TerritoryLogic) -> void:
	_t = weakref(territory)
	market = MarketLogic.new(territory)


func _terr() -> TerritoryLogic:
	return _t.get_ref()


func _rules() -> TerritoryRules:
	return _terr().rules


# ── 상인 방문 (1장) ───────────────────────────────────

## 상인이 오나: 연구 「장사」가 끝났고 (상점이 열림) 아직 상점을 안 놓았을 때 (C-189). 「나중에」면 그 날 다시
func visit_due() -> bool:
	var t: TerritoryLogic = _terr()
	if state == "unlocked" or not t.research.done.has("trade") or t.buildings.any(func(b: Dictionary) -> bool: return b.id == "shop"):
		return false
	match state:
		"none":
			return true
		"later":
			return t.day >= visit_day
	return false


## [좋다]: 짓기 목록에서 다시 짚어 줌 (상점은 연구로 이미 열려 있음)
func accept_visit() -> String:
	state = "unlocked"
	_terr().unlocks.fresh["shop"] = true  # 새로 열린 건물 기록 (C-177, 카드에는 이름만 나옴)
	return "상인이 상점 재료 절반을 대기로 했습니다. (짓기 목록 「마을」 · 첫 1채)"


## [나중에]: 상인이 떠나고 며칠 뒤 다시 옴
func postpone_visit() -> String:
	state = "later"
	visit_day = _terr().day + _rules().shop_revisit_days
	return "상인이 짐을 다시 꾸렸습니다. %d일 뒤에 다시 들르겠답니다." % _rules().shop_revisit_days


# ── 가게 ──────────────────────────────────────────────

func built() -> bool:
	return _terr().count_built("shop") > 0


## 문 연 시간 (06:00 ~ 22:00)
func is_open() -> bool:
	return built() and _terr().minute < _rules().shop_close_minute


## 오늘이 장날인가 (상점이 있을 때만 장날이 있음)
func festival_today() -> bool:
	var t: TerritoryLogic = _terr()
	if not built():
		return false
	if t.reasons.temp_market_day == t.day:  # 임시 장날 (C-138)
		return true
	return t.reasons.market_days().has(t.day) and not t.reasons.market_blocked(t.day)  # ⚑ 뒤 첫 장날은 큰길 봉쇄 (C-138)


## 아침마다 다시 채움 (남은 수는 다음 날로 안 쌓임). 장날이면 금색 칸을 앞에
func restock() -> void:
	var t: TerritoryLogic = _terr()
	if not built() or stock_day == t.day:
		return
	stock_day = t.day
	stock.clear()
	var r: TerritoryRules = _rules()
	var rng: RandomNumberGenerator = t.rng
	if festival_today():
		var gear: Array[EquipmentData] = _gear_pool(true)
		for k in mini(2 + int(t.secret.band_effect("market_items", 0)), gear.size()):  # 의심 0~19: 남작령 상인 → 장날 물건 +1 (C-161)
			var data: EquipmentData = gear.pop_at(rng.randi_range(0, gear.size() - 1))
			var grade: int = data.grade if data.slot == EquipmentData.Slot.ACCESSORY else mini(data.grade + 1, BattleTypes.Grade.RARE)
			stock.append(_entry("gear", data.id, 1, rng.randi_range(r.market_gear_price.x, r.market_gear_price.y), 1, true, grade))
		var night_item: String = _night_items()[rng.randi_range(0, _night_items().size() - 1)]
		stock.append(_entry("item", night_item, 1, rng.randi_range(40, 60), 2, true))
		for bundle: Dictionary in r.shop_festival_bundles:
			if ActGoods.mat(String(bundle.key)) != String(bundle.key):
				continue  # 2막 재료
			stock.append(_entry("bundle", String(bundle.key), int(bundle.amount), int(bundle.price), int(bundle.get("count", 1)), true))
	var weapons: Array[EquipmentData] = _gear_pool(false)
	for k in mini(market.weapon_slots(), weapons.size()):  # 단골이면 2 (C-187)
		var w: EquipmentData = weapons.pop_at(rng.randi_range(0, weapons.size() - 1))
		stock.append(_entry("gear", w.id, 1, rng.randi_range(r.market_gear_price.x, r.market_gear_price.y), 1, false, w.grade))
	if t.day >= r.deal_from_day:
		for id: String in r.shop_deals:
			if _deal_open(id):
				stock.append(_entry("deal", id, 1, deal_price(id), 1, false))
	for s: Dictionary in r.shop_stock:
		stock.append(_entry(String(s.kind), ActGoods.mat(String(s.id)), int(s.amount), int(s.price), int(s.count) + roundi(t.level_bonus("shop")), false))  # 상점 레벨마다 수량 +1 (C-191)


## 장날에 놓는 밤 재료 (2막 재료는 뺌)
func _night_items() -> Array:
	return Array(_rules().market_night_items).filter(func(id: String) -> bool: return ActGoods.mat(id) == id)


## 장날 = 그 단계 대장간 무기 (+1등급) · 상자 출처 고급 · 희귀 장신구, 기본 = 그 단계 대장간 무기 (등급 그대로)
func _gear_pool(festival: bool) -> Array[EquipmentData]:
	var list: Array[EquipmentData] = []
	for file_name in DirAccess.get_files_at("res://data/equipment/"):
		var path: String = "res://data/equipment/" + file_name.trim_suffix(".remap")
		if not path.ends_with(".tres"):
			continue
		var data: EquipmentData = load(path)
		var weapon: bool = data.source == "smithy" and data.tier == _terr().stage and data.slot == EquipmentData.Slot.WEAPON
		var accessory: bool = festival and data.slot == EquipmentData.Slot.ACCESSORY and data.source == "chest" and data.grade <= BattleTypes.Grade.RARE
		if weapon or accessory:
			list.append(data)
	list.sort_custom(func(a: EquipmentData, b: EquipmentData) -> bool: return a.id < b.id)
	return list


# ── 되풀이해 사는 것 셋: 피 한 통 · 하룻밤 용병 · 깃발 하루 늦추기 ─

const DEAL_TEXT: Dictionary = {
	"deal_blood": ["피 한 통", "피 +%d", "장의사가 뒷문에 놓고 갑니다. 이름표는 떼었습니다."],
	"deal_hired": ["하룻밤 용병", "오늘 밤 싸움마다 한 사람 더", "이름은 묻지 말랍니다. 새벽이면 값만큼 싸우고 갑니다."],
	"deal_flag": ["깃발 하루 늦추기", "남작군이 내일 새벽 움직이지 않음", "큰길의 여관 주인이 술통을 아주 많이 들였습니다. 외상은 아닙니다."],
}
## 산 수 (값이 오름) · 깃발을 산 날
var deals: Dictionary = {}
var flag_day: int = -9
## 런이 알려 주는 것 (link): 조용한 날인가 · 남작군이 걸어오나 · 오늘 밤 용병을 부름
var _quiet_day: Callable
var _marching: Callable
var _hire: Callable


func link(quiet_day: Callable, marching: Callable, hire: Callable) -> void:
	_quiet_day = quiet_day
	_marching = marching
	_hire = hire


## 다음에 또 사면 (값이 deal마다 오름)
func deal_next_price(id: String) -> int:
	return deal_price(id) + int(_rules().shop_deals[id].step)


func deal_price(id: String) -> int:
	var row: Dictionary = _rules().shop_deals[id]
	return int(row.price) + int(row.step) * int(deals.get(id, 0))


## 지금 팔 까닭이 있나: 깃발은 남작군이 걸어오는 동안만 · 이틀 이어서는 안 됨
func _deal_open(id: String) -> bool:
	if id == "deal_blood":
		return true
	if not _hire.is_valid():
		return false
	if id == "deal_hired":
		return not bool(_quiet_day.call())
	return bool(_marching.call()) and _terr().day - flag_day > 1


func _deal_done(id: String) -> String:
	var t: TerritoryLogic = _terr()
	deals[id] = int(deals.get(id, 0)) + 1
	match id:
		"deal_blood":
			t.gain("blood", _rules().deal_blood)
		"deal_hired":
			_hire.call()
		"deal_flag":
			flag_day = t.day
	return _note("%s — %s" % [String(DEAL_TEXT[id][0]), deal_effect(id)])


func deal_effect(id: String) -> String:
	var text: String = String(DEAL_TEXT[id][1])
	return text % _rules().deal_blood if text.contains("%d") else text


## 결전에서 짐: 다시 설 수 있게 첫 값으로
func reset_deals() -> void:
	deals.clear()
	stock_day = -1


func _entry(kind: String, id: String, amount: int, price: int, count: int, festival: bool, grade: int = 0) -> Dictionary:
	return {"kind": kind, "id": id, "amount": amount, "price": price, "grade": grade, "count": count, "left": count, "festival": festival}


## 사기 탭 순서: 장날 칸 → 무기 → 소모품 → 자원 묶음
func buy_entries() -> Array[Dictionary]:
	restock()
	var order: Dictionary = {"deal": -1, "gear": 0, "item": 1, "bundle": 2}
	var list: Array[Dictionary] = stock.duplicate()
	list.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if bool(a.festival) != bool(b.festival):
			return bool(a.festival)
		if a.kind == b.kind:
			return stock.find(a) < stock.find(b)
		return int(order.get(a.kind, 3)) < int(order.get(b.kind, 3)))
	return list


## 사는 값 (흥정 · 소문 배율, castle.price_mult)
func price_of(entry: Dictionary) -> int:
	return _terr().castle.price_of(entry)


## 값 옆 작은 글씨: 왜 값이 바뀌었나
func price_reasons() -> Array[String]:
	var t: TerritoryLogic = _terr()
	var r: TerritoryRules = _rules()
	var list: Array[String] = []
	if Foremen.special_on(t, "tax_office", "tax_officer"):
		list.append("핀치의 흥정 −%d%%" % roundi(r.haggle_finch * 100))
	var haggle: float = float(t.secret.scale_effect("haggle", 0.0))
	if haggle > 0.0:  # 통치 저울 공포의 길 이하 (C-157)
		list.append("겁먹은 상인 −%d%%" % roundi(haggle * 100))
	if t.secret.stage() >= 1:
		list.append("소문 +%d%%" % roundi(r.market_rumor_markup * 100))
	return list


## 못 사는 이유 ("" = 살 수 있음)
func buy_block(entry: Dictionary) -> String:
	if not is_open():
		return "문이 닫혔습니다"
	if int(entry.left) <= 0:
		return "다 팔림"
	if _terr().gold < price_of(entry):
		return "금화가 모자랍니다"
	return ""


## 사기 (바로). entry는 buy_entries()에서 받은 것 (같은 칸을 찾아 줄임). 결과 문장
func buy(entry: Dictionary) -> String:
	var t: TerritoryLogic = _terr()
	var own: Dictionary = _find(entry)
	if own.is_empty():
		return "그런 물건은 없습니다."
	var block: String = buy_block(own)
	if block != "":
		return block + "."
	var price: int = price_of(own)
	t.wages.tag("spent", "상점에서 산 것")
	t.gold -= price
	own.left = int(own.left) - 1
	match String(own.kind):
		"deal":
			return _deal_done(String(own.id))
		"gear":
			t.castle.bought_gear.append({"id": own.id, "grade": own.grade})
			return _note("%s%s 금화 %d에 샀습니다." % [entry_name(own), ConfirmBox.obj(entry_name(own)), price])
		_:
			t.gain(String(own.id), int(own.amount))
			return _note("%s%s 금화 %d에 샀습니다." % [entry_name(own), ConfirmBox.obj(entry_name(own)), price])


## 한 번에 살 수 있는 수 (남은 수 · 가진 금화까지). 못 사면 0
func most_buy(entry: Dictionary) -> int:
	if buy_block(entry) != "":
		return 0
	return mini(int(entry.left), floori(_terr().gold / float(maxi(price_of(entry), 1))))


func _find(entry: Dictionary) -> Dictionary:
	for e: Dictionary in stock:
		if e.kind == entry.kind and e.id == entry.id and bool(e.festival) == bool(entry.festival) and int(e.amount) == int(entry.amount):
			return e
	return {}


func entry_name(entry: Dictionary) -> String:
	match String(entry.kind):
		"deal":
			return String(DEAL_TEXT[String(entry.id)][0])
		"gear":
			var data: EquipmentData = load("res://data/equipment/%s.tres" % entry.id)
			return data.display_name if data != null else String(entry.id)
		"bundle":
			return "%s %d" % [Goods.title(String(entry.id)), int(entry.amount)]
	var path: String = "res://data/items/%s.tres" % entry.id
	return (load(path) as ItemData).display_name if ResourceLoader.exists(path) else String(entry.id)


# ── 팔기 (4장) ────────────────────────────────────────

## 팔 수 있는 것: 귀중품 (정가 ×1.2) · 재료 (×0.5, 최소 1) 1개씩 → 자원 10개 묶음 (값 = 기본 × 시세 × 오늘 많이 팖, 찾는 것 먼저 · 넘쳐 나는 것 끝, C-187).
## [{kind: valuable · material · resource, id, have, amount, price, reasons, enabled}]. 10개가 안 되는 자원도 흐리게 보임
func sell_entries() -> Array[Dictionary]:
	var t: TerritoryLogic = _terr()
	var r: TerritoryRules = _rules()
	var valuables: Array[Dictionary] = []
	var materials: Array[Dictionary] = []
	var keys: Array = t.items.keys()
	keys.sort()
	for key: String in keys:
		var path: String = "res://data/items/%s.tres" % key
		if int(t.items[key]) <= 0 or not ResourceLoader.exists(path):
			continue
		var item: ItemData = load(path)
		if item.price <= 0:
			continue
		if item.kind == ItemData.Kind.VALUABLE:
			valuables.append({"kind": "valuable", "id": key, "have": int(t.items[key]), "amount": 1, "price": ceili(item.price * r.valuable_sell_mult), "enabled": true})
		elif item.kind == ItemData.Kind.MATERIAL:
			materials.append({"kind": "material", "id": key, "have": int(t.items[key]), "amount": 1, "price": maxi(floori(item.price * r.material_sell_mult), 1), "enabled": true})
	var list: Array[Dictionary] = valuables + materials
	var goods: Array[Array] = [[], [], []]
	for res: String in r.shop_sell_prices:
		var have: int = have_of(res)
		goods[market.rank(res)].append({"kind": "resource", "id": res, "have": have, "amount": r.shop_sell_bundle, "price": market.price(res, int(r.shop_sell_prices[res])),
			"reasons": market.reasons(res), "enabled": have >= r.shop_sell_bundle})
	for group: Array in goods:
		list.append_array(group)
	return list


## 팔 수 있는 양: 빵은 빵집에 있는 음식 (식당 요리는 못 팖, C-186), 나머지는 자원
func have_of(res: String) -> int:
	var t: TerritoryLogic = _terr()
	return t.kitchen.total_kind("bread") if res == "bread" else t.amount_of(res)


## 자원을 꺼냄 (팔기 · 납품 계약)
func take(res: String, n: int) -> void:
	if res == "bread":
		_terr().kitchen.take_bread(n)
	else:
		_terr().pay({res: n})


func sell_name(entry: Dictionary) -> String:
	if String(entry.kind) == "resource":
		return "%s %d개" % [Goods.title(String(entry.id)), int(entry.amount)]
	var path: String = "res://data/items/%s.tres" % entry.id
	return (load(path) as ItemData).display_name if ResourceLoader.exists(path) else String(entry.id)


## 한 번에 팔 수 있는 묶음 수
func most_sell(entry: Dictionary) -> int:
	return floori(int(entry.have) / float(maxi(int(entry.amount), 1)))


## n묶음을 이어서 팔면 받을 금화 (세 번째 묶음부터 싸지는 것까지 셈, 팔지는 않음)
func sell_total(entry: Dictionary, n: int) -> int:
	if String(entry.kind) != "resource":
		return int(entry.price) * n
	var total: int = 0
	for k in n:
		total += market.price(String(entry.id), int(_rules().shop_sell_prices[String(entry.id)]), k)
	return total


## 팔기 (확인 창 다음). 결과 문장
func sell(kind: String, id: String) -> String:
	var t: TerritoryLogic = _terr()
	for e: Dictionary in sell_entries():
		if e.kind != kind or e.id != id:
			continue
		if not bool(e.enabled):
			return "%d개부터 팔 수 있습니다." % int(e.amount)
		if kind == "resource":
			take(id, int(e.amount))
			market.note_sold(id)
		else:
			t.items[id] = int(t.items[id]) - 1
			if int(t.items[id]) <= 0:
				t.items.erase(id)
		t.wages.tag("sale", sell_name(e))
		t.gold += int(e.price)
		return _note("%s%s 금화 %d에 팔았습니다." % [sell_name(e), ConfirmBox.obj(sell_name(e)), int(e.price)])
	return "팔 수 없습니다."


func _note(text: String) -> String:
	_terr().castle.lines.append("상점: " + text)
	return text


# ── 저장 ──────────────────────────────────────────────

func to_dict() -> Dictionary:
	return {"state": state, "visit_day": visit_day, "discount_used": discount_used, "deals": deals.duplicate(), "flag_day": flag_day, "stock": stock.duplicate(true), "stock_day": stock_day, "market": market.to_dict()}


func load_dict(d: Dictionary) -> void:
	state = String(d.get("state", "none"))
	visit_day = int(d.get("visit_day", -1))
	discount_used = bool(d.get("discount_used", false))
	deals = (d.get("deals", {}) as Dictionary).duplicate()
	flag_day = int(d.get("flag_day", -9))
	stock_day = int(d.get("stock_day", -1))
	market.load_dict(d.get("market", {}))
	stock.clear()
	for e: Dictionary in d.get("stock", []):
		stock.append(_entry(String(e.kind), String(e.id), int(e.amount), int(e.price), int(e.count), bool(e.festival), int(e.get("grade", 0))))
		stock[-1].left = int(e.get("left", e.count))
