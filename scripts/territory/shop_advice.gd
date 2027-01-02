class_name ShopAdvice
extends RefCounted
## 상점이 곁들여 알려 주는 것 (merchant.md 5장, 읽기만 · 아무것도 안 바꿈): 이 재료가 어디에 몇 개 드는지 · 팔 때 남겨 둘 수 · 이 무기를 쥐면 누가 얼마나 세지는지.
## 화면 없이 테스트할 수 있음


## 이 재료가 지금 드는 곳 [{why, want}]: 받은 의뢰 (상인 · 영지민) → 재료를 기다리는 공사. 모두 함께 필요한 것
static func promised(t: TerritoryLogic, id: String) -> Array[Dictionary]:
	var list: Array[Dictionary] = []
	var m: MarketLogic = t.shop.market
	if m.on() and m.accepted() and String(m.contract.item) == id:
		list.append({"why": "상인의 의뢰", "want": int(m.contract.qty)})
	for q: Dictionary in t.quest_board.active:
		var qd: QuestData = QuestBoard.data(String(q.get("id", "")))
		if qd != null and qd.kind == "fetch" and int(qd.need.get(id, 0)) > 0:
			list.append({"why": "의뢰 「%s」" % qd.title, "want": int(qd.need[id])})
	var building: int = t.pending_need_total(id)
	if building > 0:
		list.append({"why": "기다리는 공사", "want": building})
	return list


## 지금 할 수 있는 연구 가운데 이 재료가 드는 것 [{why, want}]
static func studies(t: TerritoryLogic, id: String) -> Array[Dictionary]:
	var list: Array[Dictionary] = []
	for study: String in ResearchLogic.order():
		if t.research.available(study):
			var data: ResearchData = ResearchLogic.data(study)
			if int(data.cost.get(id, 0)) > 0:
				list.append({"why": "연구 「%s」" % data.display_name, "want": int(data.cost[id])})
	return list


static func _sum(list: Array[Dictionary]) -> int:
	var n: int = 0
	for row in list:
		n += int(row.want)
	return n


## 모자란 곳 하나 {why, short}. 없으면 {}. 약속한 것 (의뢰 · 공사) 먼저, 그다음 가장 조금 모자란 연구
static func short_of(t: TerritoryLogic, id: String) -> Dictionary:
	var firm: Array[Dictionary] = promised(t, id)
	var have: int = t.shop.have_of(id)
	var used: int = 0
	for row in firm:
		used += int(row.want)
		if used > have:
			return {"why": row.why, "short": used - have}
	var best: Dictionary = {}
	for row in studies(t, id):
		var short: int = used + int(row.want) - have
		if short > 0 and (best.is_empty() or short < int(best.short)):
			best = {"why": row.why, "short": short}
	return best


## 팔 때 남겨 둘 것 {want, why}: 약속한 것 모두 + 가장 많이 드는 연구 하나. 드는 곳이 없으면 {}
static func keep(t: TerritoryLogic, id: String) -> Dictionary:
	var rows: Array[Dictionary] = promised(t, id)
	var study: Dictionary = {}
	for row in studies(t, id):
		if study.is_empty() or int(row.want) > int(study.want):
			study = row
	if not study.is_empty():
		rows.append(study)
	if rows.is_empty():
		return {}
	return {"want": _sum(rows), "why": " · ".join(PackedStringArray(rows.map(func(r: Dictionary) -> String: return String(r.why))))}


## 이 무기를 쥘 수 있는 사람 [{id, name, now, next}] (무기가 더하는 공격: 지금 → 쥐면). 많이 세지는 사람 먼저
static func wielders(run: RunState, entry: Dictionary) -> Array[Dictionary]:
	var list: Array[Dictionary] = []
	if run == null or String(entry.get("kind", "")) != "gear":
		return list
	var g: Dictionary = {"id": String(entry.id), "grade": int(entry.get("grade", 0)), "element": ""}
	var data: EquipmentData = GearRack.gear_data(g)
	if data.slot != EquipmentData.Slot.WEAPON:
		return list
	for id: String in run.roster():
		if run.gear_rack.equip_block_reason(id, g) != "":
			continue
		var worn: Dictionary = run.gear_rack.equipped_gear(id, "weapon")
		var now: int = GearRack.gear_data(worn).attack + int(worn.plus) if not worn.is_empty() else 0
		list.append({"id": id, "name": "미라벨" if id == "lord" else String(run.hunter(id).get("name", Units.of(id).display_name)), "now": now, "next": data.attack})
	list.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a.next) - int(a.now) > int(b.next) - int(b.now))
	return list


static func face(run: RunState, id: String) -> Texture2D:
	if id == "lord":
		return Portraits.texture(Portraits.face_of("mirabel"))
	var h: Dictionary = run.hunter(id)
	return PortraitArt.hunter(id, String(h.get("named", "")), String(h.get("job", "")))


## 다음 장날 (상점에서 알 수 있는 정기 장날, 큰길이 막힌 날은 뺌). 없으면 -1
static func next_fair(t: TerritoryLogic) -> int:
	for day: int in t.reasons.market_days():
		if day > t.day and not t.reasons.market_blocked(day):
			return day
	return -1
