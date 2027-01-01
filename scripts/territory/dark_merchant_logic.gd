class_name DarkMerchantLogic
extends ShopLogic
## 어둠의 상인 「검은 마차」 (C-099 9장): 8일부터 밤에 성을 나설 때 가끔 성 칸에 핀. 상점 화면을 다시 씀 (사기만, 어두운 색).
## 올 때마다 6칸을 새로 채움: 노예 1~2 · 사람 1 (관리인 ★2 · ★3 반반, C-277) · 장비 2 · 밤 재료 · 설계도 1 · 수상한 소모품 1
## (+ 15일부터 10% 명인 계약서, C-099 ⑧). 사람 · 노예를 사면 의심 +3. 웹으로 치면 같은 상점 컴포넌트에 다른 데이터 소스.

## 마지막으로 들른 밤 (그 뒤 2밤은 안 옴) · 칸을 채운 밤
var last_visit_day: int = -99
## 명인 계약서를 팔 수 있나 (C-123: 영입 쪽지 단계 3 = 문지기를 잡은 뒤, 런이 정함)
var contract_open: bool = false
var cart_day: int = -1


func _init(territory: TerritoryLogic) -> void:
	super(territory)


func built() -> bool:
	return true


func is_open() -> bool:
	return true


func festival_today() -> bool:
	return false


## 매일 채우는 상점과 달리, 마차가 온 밤에만 fill()로 채움
func restock() -> void:
	pass


## 이 밤 마차가 오나 (8일부터 · 성에서 출전 · 들른 뒤 2밤은 안 옴 · 30%)
func cart_due(day: int, from_castle: bool, roll: float) -> bool:
	var r: TerritoryRules = _rules()
	return day >= r.dark_from_day and from_castle and day - last_visit_day > r.dark_rest_nights and roll < r.dark_chance


## 6칸을 새로 채움
func fill(day: int, rng: RandomNumberGenerator) -> void:
	var t: TerritoryLogic = _terr()
	var r: TerritoryRules = _rules()
	cart_day = day
	stock.clear()
	for i in (1 if rng.randf() < 0.5 else 2):  # 노예 1~2
		var races: Array[String] = ["human"]
		if day >= r.dark_dwarf_day:
			races.append("dwarf")
		if day >= r.dark_were_day:
			races.append("werewolf")
		var race: String = races[rng.randi_range(0, races.size() - 1)]
		var p: Dictionary = t.book.make("slave", race)
		var skill: String = ResidentBook.SKILL_IDS[rng.randi_range(0, ResidentBook.SKILL_IDS.size() - 1)]
		p.skills = {skill: 2}
		var e: Dictionary = _entry("slave", "slave_%d" % i, 1, int(r.dark_slave_prices.get(race, 30)), 1, false)
		e.person = p
		e.confirm = true
		stock.append(e)
	var star: int = 3 if day >= r.dark_star3_day and rng.randf() < 0.5 else 2  # 사람 1
	rng.randf()  # 동료 · 관리인을 가르던 주사위: 뒤의 굴림 순서가 안 바뀌게 그대로 굴림
	var who: String = "sup"  # 동료는 밤에 구해서만 (C-277)
	var person: Dictionary = _entry("person", who, 1, r.dark_person_gold[star - 2], 1, false)
	person.star = star
	person.merge(SupNames.roll(t, star, rng))  # 맞는 건물 · 이름을 사기 전에 앎
	person.blood = r.dark_person_blood[star - 2]
	person.confirm = true
	stock.append(person)
	var gear: Array[EquipmentData] = _dark_gear()  # 장비 2 (정가 ×1.3)
	for k in mini(2, gear.size()):
		var data: EquipmentData = gear.pop_at(rng.randi_range(0, gear.size() - 1))
		var grade: int = data.grade if data.slot == EquipmentData.Slot.ACCESSORY else mini(data.grade + rng.randi_range(1, 2), BattleTypes.Grade.RARE)
		stock.append(_entry("gear", data.id, 1, roundi(rng.randi_range(r.market_gear_price.x, r.market_gear_price.y) * r.dark_markup), 1, false, grade))
	var magic: Array = r.resource_groups.get("magic", [])  # 밤 재료 1: 밤 재료 아이템 · 마법 재료 · 가공품 중 하나 (C-112)
	var pick: int = rng.randi_range(0, r.market_night_items.size() + magic.size() - 1)
	if pick < r.market_night_items.size():
		stock.append(_entry("item", r.market_night_items[pick], 1, roundi(50 * r.dark_markup), 1, false))
	else:
		var res: String = String(magic[pick - r.market_night_items.size()])
		stock.append(_entry("bundle", res, r.dark_magic_amount, roundi(r.shop_sell_prices.get(res, 60) * 2 * r.dark_magic_amount / float(r.shop_sell_bundle) * r.dark_markup), 1, false))
	var odd: Dictionary = r.dark_consumables[rng.randi_range(0, r.dark_consumables.size() - 1)]  # 수상한 소모품 1
	stock.append(_entry("item", String(odd.id), 1, int(odd.price), 1, false))
	if contract_open and rng.randf() < r.dark_contract_chance:  # 명인 계약서 (C-099 6장 · C-123): 문지기를 잡은 뒤 (런이 contract_open을 정함), 아직 없는 ★5 하나
		var owned: Array = _terr().companions.values().map(func(i: Dictionary) -> String: return String(i.get("master", "")))
		var left: Array = RescueData.all().filter(func(m: RescueData) -> bool: return m.source == "contract" and m.star == 5 and not owned.has(m.id) and not TerritoryLogic.build_hidden(m.fit))  # 숨긴 건물의 명인은 안 뽑힘 (C-305)
		if not left.is_empty():
			var m: RescueData = left[rng.randi_range(0, left.size() - 1)]
			var c: Dictionary = _entry("contract", m.id, 1, r.dark_contract_gold, 1, false)
			c.blood = r.dark_contract_blood
			c.confirm = true
			stock.append(c)


## 장비: 그 단계 대장간 무기 + 상자 장신구 (고급 · 희귀)
func _dark_gear() -> Array[EquipmentData]:
	var list: Array[EquipmentData] = []
	for file_name in DirAccess.get_files_at("res://data/equipment/"):
		var path: String = "res://data/equipment/" + file_name.trim_suffix(".remap")
		if not path.ends_with(".tres"):
			continue
		var data: EquipmentData = load(path)
		var weapon: bool = data.source == "smithy" and data.tier == _terr().stage and data.slot == EquipmentData.Slot.WEAPON
		var accessory: bool = data.slot == EquipmentData.Slot.ACCESSORY and data.source == "chest" and data.grade <= BattleTypes.Grade.RARE
		if weapon or accessory:
			list.append(data)
	list.sort_custom(func(a: EquipmentData, b: EquipmentData) -> bool: return a.id < b.id)
	return list


func buy_entries() -> Array[Dictionary]:
	return stock.duplicate()


## 값은 마차가 정한 값 그대로 (흥정 · 소문 없음)
func price_of(entry: Dictionary) -> int:
	return int(entry.price)


func price_reasons() -> Array[String]:
	return []


func buy_block(entry: Dictionary) -> String:
	var t: TerritoryLogic = _terr()
	if int(entry.left) <= 0:
		return "다 팔림"
	if t.gold < price_of(entry):
		return "금화가 모자랍니다"
	if t.blood < int(entry.get("blood", 0)):
		return "피가 모자랍니다 (피 %d)" % int(entry.blood)
	if String(entry.kind) == "person" and String(entry.id) == "hunter" and t.hunter_room_free <= 0:
		return "길드가 없습니다"
	return ""


func buy(entry: Dictionary) -> String:
	var t: TerritoryLogic = _terr()
	var r: TerritoryRules = _rules()
	var own: Dictionary = _find(entry)
	if own.is_empty():
		return "그런 물건은 없습니다."
	var block: String = buy_block(own)
	if block != "":
		return block + "."
	match String(own.kind):
		"slave":
			t.gold -= price_of(own)
			own.left = 0
			var p: Dictionary = t.book.add((own.person as Dictionary).duplicate(true))
			t.secret.add(r.dark_people_suspicion, "어둠의 상인")
			return _note("노예 %s%s 금화 %d에 샀습니다. (의심 +%d)" % [p.name, ConfirmBox.obj(String(p.name)), price_of(own), r.dark_people_suspicion])
		"contract":  # 명인 계약서: ★5 감독이 새벽에 성으로
			t.gold -= price_of(own)
			t.blood -= int(own.get("blood", 0))
			own.left = 0
			t.arrivals.append({"type": "master", "id": String(own.id), "why": "명인 계약서"})
			return _note("%s%s 샀습니다. 새벽에 성으로 옵니다." % [entry_name(own), ConfirmBox.obj(entry_name(own))])
		"person":
			t.gold -= price_of(own)
			t.blood -= int(own.get("blood", 0))
			own.left = 0
			t.arrivals.append({"type": String(own.id), "star": int(own.star), "name": String(own.get("name", "")), "fit": String(own.get("fit", "")), "why": "어둠의 상인"})
			if String(own.id) == "hunter":
				t.hunter_room_free -= 1
			t.secret.add(r.dark_people_suspicion, "어둠의 상인")
			return _note("%s%s 샀습니다. 새벽에 성으로 옵니다. (의심 +%d)" % [entry_name(own), ConfirmBox.obj(entry_name(own)), r.dark_people_suspicion])
	return super.buy(entry)


func _find(entry: Dictionary) -> Dictionary:
	for e: Dictionary in stock:
		if e.kind == entry.kind and e.id == entry.id and int(e.amount) == int(entry.amount):
			return e
	return {}


func entry_name(entry: Dictionary) -> String:
	match String(entry.kind):
		"slave":
			var p: Dictionary = entry.person
			var race: String = {"human": "인간", "dwarf": "드워프", "werewolf": "늑대인간"}.get(String(p.race), String(p.race))
			var skill: String = String((p.skills as Dictionary).keys()[0]) if not (p.skills as Dictionary).is_empty() else ""
			return "노예 %s (%s · %s ★★)" % [p.name, race, _terr().book.table.skills.get(skill, skill)]
		"contract":
			var m: RescueData = RescueData.of(String(entry.id))
			return "명인 계약서: %s ★★★★★ (%s)" % [m.display_name, TerritoryLogic.building_data(m.fit).display_name] if m != null else "명인 계약서"
		"person":
			var who: String = String(entry.get("name", ""))  # 옛 저장의 칸은 이름이 없음
			return "%s %s" % [who if who != "" else "관리인 후보", "★".repeat(int(entry.star))]
	return super.entry_name(entry)


func _note(text: String) -> String:
	_terr().castle.lines.append("어둠의 상인: " + text)
	return text


# ── 저장 ──────────────────────────────────────────────

func to_dict() -> Dictionary:
	return {"last_visit_day": last_visit_day, "cart_day": cart_day, "stock": stock.duplicate(true)}


func load_dict(d: Dictionary) -> void:
	last_visit_day = int(d.get("last_visit_day", -99))
	cart_day = int(d.get("cart_day", -1))
	stock.clear()
	for e: Dictionary in d.get("stock", []):
		var id: String = String(e.id)
		if String(e.kind) == "person" and id == "hunter":  # 옛 저장에 진열된 모험가 칸은 관리인으로 (C-277)
			id = "sup"
		var entry: Dictionary = _entry(String(e.kind), id, int(e.amount), int(e.price), int(e.count), false, int(e.get("grade", 0)))
		entry.left = int(e.get("left", e.count))
		for key: String in ["person", "star", "fit", "name", "blood", "confirm"]:
			if e.has(key):
				entry[key] = e[key]
		if entry.has("person"):
			var p: Dictionary = entry.person
			p.id = int(p.id)
		stock.append(entry)
