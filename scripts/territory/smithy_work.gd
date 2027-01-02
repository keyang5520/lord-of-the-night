class_name SmithyWork
extends RefCounted
## 대장간: 무기 · 도구 · 등불 주문


## 완공된 대장간 (없으면 {})
static func smithy(t: TerritoryLogic) -> Dictionary:
	for b in t.buildings:
		if b.id == "smithy" and b.days_left == 0:
			return b
	return {}


## 대장간에서 지금 아무것도 못 만드는 까닭 ("" = 됨): 다 지은 대장간만 있으면 됨. 주인 칸은 비어도 되고 (세바스가 두드림), 앉히면 효율만큼 덤 (재료 −10% · 함께 2개 · 대성공)
static func smithy_block(t: TerritoryLogic) -> String:
	return "대장간이 필요" if smithy(t).is_empty() else ""


## 무기 · 전용 아이템 하나를 벼리는 시간 (분, 임시). 도구는 새벽까지
const FORGE_MINUTES: int = 360


## 주문 하나가 끝나는 시각 (06:00부터 분): 6시간 뒤, 늦게 시켰으면 하루가 닫힐 때 (end)
static func order_due(order: Dictionary, end: int = TerritoryLogic.NIGHT_END) -> int:
	return end if String(order.id) == "tool" else mini(int(order.get("at", 0)) + FORGE_MINUTES, end)


## 영지 시계 1분마다: 만드는 동안 대장간에 누가 있었는지 셈 (주인 · 볼크를 잠깐 앉혔다 빼도 이득이 없게) → 다 된 것은 완성
static func tick(t: TerritoryLogic) -> Array[String]:
	var lines: Array[String] = []
	var eff: float = smithy_efficiency(t)
	var volk: bool = String(smithy(t).get("assigned", "")) == "blacksmith"
	for order: Dictionary in t.orders:
		order.worked = int(order.get("worked", 0)) + 1
		order.eff = float(order.get("eff", 0.0)) + eff
		order.volk = int(order.get("volk", 0)) + (1 if volk else 0)
	if t.orders.any(func(o: Dictionary) -> bool: return t.minute >= order_due(o)):
		t.finish_orders(lines, false)
	return lines


## 만드는 동안의 평균 효율 (대성공 확률). 1분도 안 지났으면 지금 효율
static func order_efficiency(t: TerritoryLogic, order: Dictionary) -> float:
	var worked: int = int(order.get("worked", 0))
	return float(order.eff) / float(worked) if worked > 0 else smithy_efficiency(t)


## 완성 등급: 볼크가 만드는 시간의 절반 넘게 있었어야 고급 · 희귀
static func order_grade(t: TerritoryLogic, order: Dictionary) -> int:
	var worked: int = int(order.get("worked", 0))
	if worked <= 0:
		return int(order.grade)
	return _volk_grade(t) if int(order.get("volk", 0)) * 2 >= worked else BattleTypes.Grade.COMMON


static func smithy_efficiency(t: TerritoryLogic) -> float:
	var b: Dictionary = smithy(t)
	return t.efficiency(b) if not b.is_empty() else 0.0


## 지금 만들 수 있는 장비 (대장간 제작, 재질 단계 ≤ 영지 단계)
## 무기 재질 (C-056): 1 철 · 2 강철 = 제련소 + 연구 「강철 무기 만들기」 (C-280) · 3 드워프강 = 화덕장이 명품 또는 드워프식 용광로
static func material_open(t: TerritoryLogic, tier: int) -> bool:
	match tier:
		1:
			return true
		2:
			return t.count_built("smelter") > 0 and t.research.upgrade_open("steel_weapons")
		3:
			return t.masterwork_of("smelter") >= 1.0 or t.count_built("blast_furnace") > 0
	return false


static func lantern_block(t: TerritoryLogic) -> String:
	if t.count_built("alchemy_lab") <= 0:
		return "연금 공방이 있어야"
	for key: String in TerritoryLogic.LANTERN_COST:
		if t.available(key) < int(TerritoryLogic.LANTERN_COST[key]):
			return "%s %d 필요" % [Goods.title(key), int(TerritoryLogic.LANTERN_COST[key])]
	return ""


static func craft_lantern(t: TerritoryLogic) -> bool:
	if lantern_block(t) != "":
		return false
	for key: String in TerritoryLogic.LANTERN_COST:
		t.logistics.remove(key, int(TerritoryLogic.LANTERN_COST[key]))
	t.items["mana_lantern"] = int(t.items.get("mana_lantern", 0)) + 1
	t.events.append("연금 공방: 마석 등불 하나가 푸르게 켜졌습니다.")
	return true


## 재질이 안 열린 까닭 ("" = 열림, C-280). 강철은 연구가 먼저
static func craft_lock_reason(t: TerritoryLogic, data: EquipmentData) -> String:
	if material_open(t, data.tier):
		return ""
	if data.tier == 2:
		return t.research.need_text("steel_weapons") if not t.research.upgrade_open("steel_weapons") else "제련소가 필요"
	return "아직 벼릴 수 없는 재질"


## 대장간 창 목록: 만들 수 있는 무기 + 잠긴 강철 (다음 목표가 보이게, C-280). 드워프강은 열렸을 때만
static func craft_list(t: TerritoryLogic) -> Array[EquipmentData]:
	return _smithy_weapons(t, func(data: EquipmentData) -> bool: return data.tier == 2 or material_open(t, data.tier))


static func _smithy_weapons(t: TerritoryLogic, shown: Callable) -> Array[EquipmentData]:
	var list: Array[EquipmentData] = []
	for file_name in DirAccess.get_files_at("res://data/equipment/"):
		var path: String = "res://data/equipment/" + file_name.trim_suffix(".remap")
		if path.ends_with(".tres"):
			var data: EquipmentData = load(path)
			if data.source == "smithy" and data.slot == EquipmentData.Slot.WEAPON and shown.call(data):  # 무기만 (갑옷 없음, C-056)
				list.append(data)
	list.sort_custom(func(a: EquipmentData, b: EquipmentData) -> bool: return a.tier < b.tier or (a.tier == b.tier and a.id < b.id))
	return list


## 제작 등급: 볼크(대장장이)가 대장간에 있으면 고급, 8레벨↑이면 희귀 (equipment.md 4장)
static func craft_grade(t: TerritoryLogic) -> BattleTypes.Grade:
	var b: Dictionary = smithy(t)
	if b.is_empty() or b.assigned != "blacksmith":
		return BattleTypes.Grade.COMMON
	return _volk_grade(t)


static func _volk_grade(t: TerritoryLogic) -> BattleTypes.Grade:
	return BattleTypes.Grade.RARE if (t.companions.get("blacksmith", {}) as Dictionary).get("level", 1) >= t.rules.smithy_rare_level else BattleTypes.Grade.UNCOMMON


## 제작비: {gold, steel·재료 id: 수} (대장간 효율 150%↑ 재료 -10%)
static func craft_cost(t: TerritoryLogic, data: EquipmentData) -> Dictionary:
	var discount: float = 0.9 if smithy_efficiency(t) >= t.rules.smithy_bonus_eff[1] else 1.0
	var cost: Dictionary = {"gold": data.cost_gold}
	for item: String in data.cost_materials:
		cost[item] = ceili(data.cost_materials[item] * discount)
	return cost


static func max_orders(t: TerritoryLogic) -> int:
	return 2 if smithy_efficiency(t) >= t.rules.smithy_bonus_eff[1] else 1


static func craft_block_reason(t: TerritoryLogic, data: EquipmentData) -> String:
	if smithy_block(t) != "":
		return smithy_block(t)
	if craft_lock_reason(t, data) != "":  # 연구 · 제련소 까닭이 주문 수 · 재료보다 먼저 (C-280)
		return craft_lock_reason(t, data)
	if t.orders.size() >= max_orders(t):
		return "한 번에 %d개까지" % max_orders(t)
	var cost: Dictionary = craft_cost(t, data)
	for key: String in cost:
		if t.available(key) < int(cost[key]):
			return "%s 부족" % Goods.title(key)
	return ""


## 제작 주문: 금화 · 강철 · 재료를 바로 냄 (C-059). 6시간 뒤 완성 (order_due)
static func order_craft(t: TerritoryLogic, data: EquipmentData) -> bool:
	if craft_block_reason(t, data) != "":
		return false
	t.pay(craft_cost(t, data))
	t.orders.append({"id": data.id, "grade": craft_grade(t), "at": t.minute})
	return true


## 동료 전용 아이템 주문 (C-264): 값은 GearRack이 냄. 무기 · 도구와 같은 자리를 쓰고, 무기처럼 6시간 뒤 완성
static func order_exclusive(t: TerritoryLogic, data: ExclusiveData) -> void:
	t.orders.append({"id": data.id, "grade": 0, "at": t.minute})


## 대장간 주문의 진행 (0 ~ 1, C-273): 주문한 시각 → 끝나는 시각 (order_due). 주문이 둘이면 먼저 넣은 것 기준. 주문 없으면 -1
static func order_progress(t: TerritoryLogic, end: int = TerritoryLogic.NIGHT_END) -> float:
	if t.orders.is_empty():
		return -1.0
	var from: int = int(t.orders[0].get("at", 0))
	return clampf(float(t.minute - from) / float(maxi(order_due(t.orders[0], end) - from, 1)), 0.0, 1.0)


## 도구 (C-052 생산 사슬 ③): 대장간에서 강철 · 판자로 주문 → 새벽에 items["tool"] +1.
## 채집 칸(벌목장 · 채석장 · 광산 · 채집꾼 · 가공)에 앉은 사람 중 앞에서부터 도구 수만큼 채집 +50%
static func tool_cost(t: TerritoryLogic) -> Dictionary:
	return t.rules.tool_cost.duplicate()


static func tool_block_reason(t: TerritoryLogic) -> String:
	if smithy_block(t) != "":
		return smithy_block(t)
	if t.orders.size() >= max_orders(t):
		return "한 번에 %d개까지" % max_orders(t)
	for key: String in t.rules.tool_cost:
		if t.available(key) < int(t.rules.tool_cost[key]):
			return "%s 부족" % Goods.title(key)
	return ""


static func order_tool(t: TerritoryLogic) -> bool:
	if tool_block_reason(t) != "":
		return false
	t.pay(tool_cost(t))  # 재료는 바로 냄 (C-059)
	t.orders.append({"id": "tool", "grade": 0, "at": t.minute})
	return true


## 도구를 쓰는 영지민 (C-341): 재료 칸 (slots_gather)에 앉은 낮 일꾼을 id 순으로 앞에서 도구 수만큼. 효과 · 얼굴의 망치 · 대장간 창이 모두 씀
static func tool_users(t: TerritoryLogic) -> Array[Dictionary]:
	var line: Array[Dictionary] = []
	var n: int = int(t.items.get("tool", 0))
	if n <= 0:
		return line
	for b in t.buildings:
		if int(b.days_left) == 0 and TerritoryLogic.building_data(String(b.id)).slots_gather > 0:
			line.append_array(t.book.seated(b.uid, "day"))
	line.sort_custom(func(a: Dictionary, c: Dictionary) -> bool: return int(a.id) < int(c.id))
	return line.slice(0, n)


## 이 영지민이 도구를 들고 채집하나
static func has_tool(t: TerritoryLogic, p: Dictionary) -> bool:
	return tool_users(t).any(func(q: Dictionary) -> bool: return int(q.id) == int(p.id))
