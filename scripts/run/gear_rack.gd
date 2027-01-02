class_name GearRack
extends RefCounted
## 장비 (equipment.md)와 동료 전용 아이템 (C-264): 가진 것 · 낀 것 · 강화 · 속성 · 만들기. RunState가 하나 들고 있음 (run.gear_rack).
## 가진 장비: [{uid, id, grade, plus, element, fails, label}] (equipment.md)
var gear: Array[Dictionary] = []
## 장착: 유닛 id → {weapon: uid, armor: uid, accessory: uid}
var equipped: Dictionary = {}
var next_gear_uid: int = 1
## 동료 전용 아이템 (C-264): 동료 (hunters.csv id) → "core" 핵심 재료를 가짐 · "order" 만드는 중 · "made" 만들어 끼움. 없으면 아직
var exclusives: Dictionary = {}

## 없앤 장신구 → 옛 저장에서 대신 갖는 것 (효과가 있는 여덟만 남김, 2026-12-28)
const GONE_TRINKETS: Dictionary = {"old_rosary": "broken_vial", "thief_gloves": "blood_ring", "tax_abacus": "bat_brooch", "empty_vial": "broken_vial", "powder_scarf": "dwarf_earplug", "gold_tooth": "skull_ring", "bron_seal": "dwarf_earplug", "powder_pouch": "wolf_tooth", "night_cloak": "skull_ring", "iron_ring": "dwarf_earplug"}

var _run: WeakRef


func _init(run: RunState) -> void:
	_run = weakref(run)


func _r() -> RunState:
	return _run.get_ref() as RunState


## 장비 비교 상자 (C-093): 이 장비를 끼면 (uid) · 이 칸을 비우면 (uid 0 + key) 능력치. 실제 장착은 바꾸지 않음
func preview_gear(unit_id: String, uid: int, key: String = "") -> UnitData:
	var run: RunState = _r()
	var saved: Dictionary = equipped.duplicate(true)
	if uid > 0:
		equip(unit_id, uid)
	elif key != "":
		unequip(unit_id, key)
	var data: UnitData = run.unit_view(unit_id)
	equipped = saved
	return data


## 이 장비를 끼고 있는 캐릭터 id ("" = 아무도)
func gear_wearer(uid: int) -> String:
	for unit_id: String in equipped:
		if Dictionary(equipped[unit_id]).values().has(uid):
			return unit_id
	return ""


## 장신구 얻기 (C-056, 밤에서만): 같은 것을 또 얻으면 「+」. 결과 문장
func add_trinket(id: String) -> String:
	for g in gear:
		if g.id == id:
			g.plus = int(g.plus) + 1
			return "장신구 「%s」 +%d" % [gear_data(g).display_name, int(g.plus)]
	var made: Dictionary = add_gear(id)
	return "장신구 %s 얻었다 (해 질 녘에 끼움)" % BattleTypes.josa("「%s」" % gear_data(made).display_name, "을", "를")


## 장신구 하나 무작위 (source: chest 보물 · boss 보스). 없으면 ""
func random_trinket(source: String = "") -> String:
	var run: RunState = _r()
	var list: Array[String] = []
	for file_name in DirAccess.get_files_at("res://data/equipment/"):
		var path: String = "res://data/equipment/" + file_name.trim_suffix(".remap")
		if path.ends_with(".tres"):
			var data: EquipmentData = load(path)
			if data.slot == EquipmentData.Slot.ACCESSORY and (source == "" or data.source == source):
				list.append(data.id)
	return list[run.rng.randi_range(0, list.size() - 1)] if not list.is_empty() else ""


func add_gear(id: String, grade: int = BattleTypes.Grade.COMMON, label: String = "") -> Dictionary:
	var g: Dictionary = {"uid": next_gear_uid, "id": id, "grade": grade, "plus": 0, "element": "", "fails": 0, "label": label}
	next_gear_uid += 1
	gear.append(g)
	return g


func gear_by_uid(uid: int) -> Dictionary:
	for g in gear:
		if g.uid == uid:
			return g
	return {}


static func gear_data(g: Dictionary) -> EquipmentData:
	return RunState.kept("res://data/equipment/%s.tres" % g.id)


static func slot_key(data: EquipmentData) -> String:
	return RunState.SLOT_KEYS[data.slot]


## 화면용 이름: "명품 철 칼 +3 (화염)"
func gear_name(g: Dictionary) -> String:
	var data: EquipmentData = gear_data(g)
	var text: String = ("%s " % g.label if g.label != "" else "") + data.display_name
	if g.plus > 0:
		text += " +%d" % g.plus
	if g.element != "":
		text += " (%s)" % BattleTypes.element_name(BattleTypes.ELEMENT_IDS[g.element])
	return text


## 이 캐릭터가 이 장비를 못 끼는 이유 ("" = 가능)
func equip_block_reason(unit_id: String, g: Dictionary) -> String:
	var unit: UnitData = Units.of(unit_id)
	var data: EquipmentData = gear_data(g)
	var job: String = "lord" if unit.is_lord else unit.job
	match data.slot:
		EquipmentData.Slot.WEAPON:
			var group: String = "melee" if unit.is_lord else RunState.WEAPON_GROUPS.get(job, "melee")
			if data.group != group:
				return "무기군이 다름"
			if unit.is_lord and String(g.element) == "silver":
				return "은 무기는 영주가 못 쥠"
		EquipmentData.Slot.ARMOR:
			return "갑옷 없음 (장비는 무기 1 + 장신구 1, C-056)"
		EquipmentData.Slot.ACCESSORY:
			pass
	return ""


func equip(unit_id: String, uid: int) -> bool:
	var g: Dictionary = gear_by_uid(uid)
	if g.is_empty() or equip_block_reason(unit_id, g) != "":
		return false
	for other: String in equipped:  # 다른 사람이 끼고 있었으면 벗김
		for key: String in (equipped[other] as Dictionary).keys():
			if equipped[other][key] == uid:
				(equipped[other] as Dictionary).erase(key)
	var slots: Dictionary = equipped.get(unit_id, {})
	slots[slot_key(gear_data(g))] = uid
	equipped[unit_id] = slots
	return true


func unequip(unit_id: String, key: String) -> void:
	if equipped.has(unit_id):
		(equipped[unit_id] as Dictionary).erase(key)


func equipped_gear(unit_id: String, key: String) -> Dictionary:
	return gear_by_uid((equipped.get(unit_id, {}) as Dictionary).get(key, 0))


## 낀 무기: {g, name, attack 더하는 공격, total 지금 공격 (레벨 · 특성까지)}. 없으면 {}
func weapon_info(unit_id: String) -> Dictionary:
	var g: Dictionary = equipped_gear(unit_id, "weapon")
	if g.is_empty():
		return {}
	return {"g": g, "name": gear_name(g), "attack": gear_data(g).attack + int(g.plus), "total": _r().unit_view(unit_id).attack}


## 장비 능력치를 전투 데이터에 (equipment.md 3·5장)
func apply_gear(data: UnitData) -> void:
	var weapon: Dictionary = equipped_gear(data.id, "weapon")
	if not weapon.is_empty():
		var w: EquipmentData = gear_data(weapon)
		data.attack += w.attack + weapon.plus
		var basic: SkillData = data.basic_attack.duplicate()
		if weapon.element != "":
			# 기본 공격·반격은 무기 속성을 따름
			basic.element = BattleTypes.ELEMENT_IDS[weapon.element]
			if weapon.element == "silver" and data.is_lord:
				data.self_damage_pct = 2  # 은 무기를 쥔 영주: 매 턴 최대 HP 2%
		if weapon.grade >= BattleTypes.Grade.UNCOMMON:
			var effects: Array[SkillEffect] = basic.effects.duplicate()
			effects.append(SkillEffect.make(BattleTypes.Effect.BLEED, 0, 3, 0.1))
			basic.effects = effects
		data.basic_attack = basic
	var armor: Dictionary = {}  # 갑옷 없음 (C-056): 옛 저장의 갑옷은 무시
	if not armor.is_empty():
		var a: EquipmentData = gear_data(armor)
		data.max_hp += a.hp + 5 * armor.plus
		data.defense += a.defense + (1 if armor.plus >= 2 else 0) + (1 if armor.plus >= 4 else 0)
		if armor.grade >= BattleTypes.Grade.UNCOMMON:
			data.max_hp = roundi(data.max_hp * 1.05)
	var accessory: Dictionary = equipped_gear(data.id, "accessory")
	if not accessory.is_empty():
		var option: String = gear_data(accessory).option
		var options: PackedStringArray = data.gear_options.duplicate()  # 동료 특성 (h_*)은 그대로 두고 장신구 효과를 더함
		options.append(option)
		data.gear_options = options
		data.max_hp = roundi(data.max_hp * (1.0 + 0.05 * int(accessory.plus)))  # 장신구 「+」: 최대 HP +5%씩 (C-056 임시)
		match option:  # 능력치 장신구 (C-056)
			"night_atk_10":
				data.attack = roundi(data.attack * 1.1)
			"basic_attack_bleed_50":
				var b2: SkillData = data.basic_attack.duplicate()
				var fx: Array[SkillEffect] = b2.effects.duplicate()
				fx.append(SkillEffect.make(BattleTypes.Effect.BLEED, 0, 15, 0.5))
				b2.effects = fx
				data.basic_attack = b2
	var own: ExclusiveData = exclusive_of(data.id)  # 동료 전용 아이템 (C-264): 전투가 id로 읽음
	if own != null:
		var with_own: PackedStringArray = data.gear_options.duplicate()
		with_own.append(own.id)
		data.gear_options = with_own


## 핵심 재료를 줌 (동료마다 한 번). named = hunters.csv id. 정해진 전투를 이겼을 때 · 놓친 동료가 찾아올 때 둘 다 불러도 됨. 새로 줬으면 true
func give_exclusive_core(named: String) -> bool:
	if exclusives.has(named) or ExclusiveData.of_owner(named) == null:
		return false
	exclusives[named] = "core"
	return true


## 대장간에서 만드는 중인가 (6시간)
func exclusive_ordered(named: String) -> bool:
	return String(exclusives.get(named, "")) == "order"


func exclusive_made(named: String) -> bool:
	return String(exclusives.get(named, "")) == "made"


## 이 캐릭터 (유닛 id)가 낀 전용 아이템. 없으면 null
func exclusive_of(unit_id: String) -> ExclusiveData:
	var run: RunState = _r()
	var named: String = String(run.hunter(unit_id).get("named", "")) if not exclusives.is_empty() else ""
	return ExclusiveData.of_owner(named) if named != "" and exclusive_made(named) else null


## 대장간에 보일 전용 아이템: 합류한 동료의 것 + 재료를 이미 가진 것
func exclusive_list() -> Array[ExclusiveData]:
	var run: RunState = _r()
	var list: Array[ExclusiveData] = []
	for item_id: String in ExclusiveData.ALL:
		var data: ExclusiveData = ExclusiveData.of(item_id)
		if data != null and (exclusives.has(data.owner) or run.has_named(data.owner)):
			list.append(data)
	return list


## 못 만드는 이유 ("" = 가능). 핵심 재료가 없으면 얻는 곳
func exclusive_block_reason(data: ExclusiveData) -> String:
	var run: RunState = _r()
	if exclusive_made(data.owner):
		return "만들었음"
	if exclusive_ordered(data.owner):
		return "만드는 중"
	if not exclusives.has(data.owner):
		return "%s 필요: %s" % [data.core, data.core_from]
	if not run.has_named(data.owner):
		return "%s 아직 합류하지 않음" % BattleTypes.josa(data.owner_name, "이", "가")
	var no_smith: String = SmithyWork.smithy_block(run.territory) if run.territory != null else "대장간이 필요"
	if no_smith != "":
		return no_smith
	if run.territory.orders.size() >= SmithyWork.max_orders(run.territory):
		return "한 번에 %d개까지" % SmithyWork.max_orders(run.territory)
	for key: String in data.cost:
		if run.territory.available(key) < int(data.cost[key]):
			return "%s 부족 (%d 필요)" % [Goods.title(key), int(data.cost[key])]
	return ""


## 대장간에 주문: 값은 바로 내고 6시간 뒤 완성 (finish_exclusive)
func craft_exclusive(data: ExclusiveData) -> bool:
	var run: RunState = _r()
	if exclusive_block_reason(data) != "":
		return false
	run.territory.pay(data.cost)
	exclusives[data.owner] = "order"
	SmithyWork.order_exclusive(run.territory, data)
	return true


## 주문한 전용 아이템이 다 됨: 그 동료에게 끼워짐. 전용 아이템이 아니면 false
func finish_exclusive(item_id: String) -> bool:
	var data: ExclusiveData = ExclusiveData.of(item_id)
	if data == null:
		return false
	exclusives[data.owner] = "made"
	return true


## 대장간에서 다 된 것을 받음 (낮에도 · 새벽 정산에도): 무기는 창고, 전용 아이템은 주인에게. 받은 것 [{id, grade, label}]
func take_finished() -> Array[Dictionary]:
	var run: RunState = _r()
	var made: Array[Dictionary] = run.territory.finished_gear.duplicate()
	run.territory.finished_gear.clear()
	for item: Dictionary in made:
		if not finish_exclusive(String(item.id)):
			add_gear(item.id, item.grade, item.label)
	return made


## 강화 성공 확률 (C-056: +1~+3 실패 없음)
func enhance_chance(g: Dictionary) -> float:
	var run: RunState = _r()
	return 0.0 if int(g.plus) >= run.territory_rules().enhance_max else 1.0


## 강화 금화: +n마다 20, 드워프식 용광로 (설계도, C-054)가 있으면 −30%
func enhance_gold(g: Dictionary) -> int:
	var run: RunState = _r()
	var cost: int = int(g.plus) * run.territory_rules().enhance_gold_per_plus
	if run.territory != null and run.territory.count_built("blast_furnace") > 0:
		cost = ceili(cost * (1.0 - run.territory_rules().furnace_enhance_cut - run.territory.level_bonus("blast_furnace", 0, "blast_enhance")))
	return cost


func enhance_block_reason(g: Dictionary) -> String:
	var run: RunState = _r()
	var rules: TerritoryRules = run.territory_rules()
	var no_smith: String = SmithyWork.smithy_block(run.territory) if run.territory != null else "대장간이 필요"
	if no_smith != "":
		return no_smith
	if gear_data(g).slot == EquipmentData.Slot.ACCESSORY:
		return "장신구는 강화 없음"
	if g.plus >= rules.enhance_max:
		return "최대 +%d" % rules.enhance_max
	if not run.territory.research.upgrade_open("smithy_enhance"):  # 연구 「장비 강화」 (C-280)
		return run.territory.research.need_text("smithy_enhance")
	if run.territory.items.get("temper_stone", 0) < 1:
		return "강화석 부족"
	if run.territory.gold < enhance_gold(g):
		return "금화 부족"
	return ""


## 강화 한 번 (강화석 1 + 금화 현재 강화 × 20). 실패해도 단계는 그대로. 결과 문장
func enhance(uid: int) -> String:
	var run: RunState = _r()
	var g: Dictionary = gear_by_uid(uid)
	var reason: String = enhance_block_reason(g)
	if reason != "":
		return reason
	var chance: float = enhance_chance(g)
	run.territory.items["temper_stone"] -= 1
	run.territory.gold -= enhance_gold(g)
	if run.rng.randf() < chance:
		g.plus += 1
		g.fails = 0
		if Foremen.special_on(run.territory, "smithy", "blacksmith") and run.territory.masterwork_day != run.territory.day and g.plus < run.territory_rules().enhance_max \
				and gear_data(g).slot == EquipmentData.Slot.WEAPON:  # 볼크 감독 걸작: 무기 강화 하루 1번 +1 더 (C-052)
			g.plus += 1
			run.territory.masterwork_day = run.territory.day
			return "강화 성공 + 볼크의 걸작! %s" % gear_name(g)
		return "강화 성공! %s" % gear_name(g)
	g.fails += 1
	return "강화 실패… (확률 %d%%, 다음엔 +%d%%p)" % [roundi(chance * 100), roundi(g.fails * run.territory_rules().enhance_fail_bonus * 100)]


func element_block_reason(g: Dictionary, element: String) -> String:
	var run: RunState = _r()
	var rules: TerritoryRules = run.territory_rules()
	var no_smith: String = SmithyWork.smithy_block(run.territory) if run.territory != null else "대장간이 필요"
	if no_smith != "":
		return no_smith
	if gear_data(g).slot != EquipmentData.Slot.WEAPON:
		return "무기만"
	if g.plus < rules.element_min_plus:
		return "+%d부터" % rules.element_min_plus
	if not run.territory.research.upgrade_open("weapon_element"):  # 연구 「속성 새김」 (C-280)
		return run.territory.research.need_text("weapon_element")
	var cost: String = rules.element_costs[element]
	var item: String = cost.get_slice(":", 0)
	var amount: int = int(cost.get_slice(":", 1))
	var have: int = run.territory.blood if item == "blood" else run.territory.items.get(item, 0)
	if have < amount:
		return "%s %d 필요" % [Goods.title(item), amount]
	return ""


## 속성 부여 (+3부터, 바꾸면 덮어씀)
func add_element(uid: int, element: String) -> bool:
	var run: RunState = _r()
	var g: Dictionary = gear_by_uid(uid)
	if element_block_reason(g, element) != "":
		return false
	var cost: String = run.territory_rules().element_costs[element]
	var item: String = cost.get_slice(":", 0)
	var amount: int = int(cost.get_slice(":", 1))
	if item == "blood":
		run.territory.blood -= amount
	else:
		run.territory.items[item] -= amount
	g.element = element
	return true


## 장터에서 산 장비를 바로 가방으로
func collect_bought_gear() -> void:
	var run: RunState = _r()
	if run.territory == null:
		return
	for bought: Dictionary in run.territory.castle.bought_gear:
		add_gear(bought.id, bought.grade)
	run.territory.castle.bought_gear.clear()


func to_dict() -> Dictionary:
	return {
		"exclusives": exclusives.duplicate(), "gear": gear.duplicate(true), "equipped": equipped.duplicate(true), "next_gear_uid": next_gear_uid,
	}


func load_dict(d: Dictionary) -> void:
	exclusives = (d.get("exclusives", {}) as Dictionary).duplicate()
	for g: Dictionary in d.get("gear", []):
		g.id = GONE_TRINKETS.get(String(g.id), g.id)
		if GearRack.gear_data(g) == null:  # 데이터에서 없어진 장비: 저장을 살리고 그 장비만 버림 (끼고 있던 칸은 빈 칸)
			continue
		gear.append({"uid": int(g.uid), "id": g.id, "grade": int(g.grade), "plus": int(g.plus), "element": g.element,
			"fails": int(g.fails), "label": g.get("label", "")})
	for unit_id: String in d.get("equipped", {}):
		var slots: Dictionary = {}
		for key: String in d.equipped[unit_id]:
			slots[key] = int(d.equipped[unit_id][key])
		equipped[unit_id] = slots
	next_gear_uid = int(d.get("next_gear_uid", 1))
