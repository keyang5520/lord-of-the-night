class_name Foremen
extends RefCounted
## 관리인: 감독 칸 · ★ · 특성


## 감독 칸이 있는 건물 (C-052): 일꾼 칸이 있는 건물 전부 + 따로 정한 건물 (talent_slot)
static func can_supervise(data: BuildingData) -> bool:
	return data != null and (data.talent_slot or data.slot_kind() != "")


## 동료 배치 못 하는 이유 ("" = 가능)
static func assign_block_reason(t: TerritoryLogic, unit_id: String, uid: int) -> String:
	var b: Dictionary = t.by_uid(uid)
	if b.is_empty():
		return "건물이 없음"
	if not can_supervise(TerritoryLogic.building_data(b.id)):
		return "감독 칸이 없는 건물"
	var info: Dictionary = t.companions.get(unit_id, {})
	if info.is_empty():
		return "동료가 아님"
	if info.get("injured", false):
		return "부상"
	if info.get("fatigue", 0) >= t.rules.fatigue_no_work:
		return "쓰러지기 직전 (피로 %d)" % info.fatigue
	if sup_star(t, unit_id) >= 5 and not sup_fits(t, unit_id, String(b.id)):  # ★5는 그 건물 전용 (C-099 2장)
		return "★5 감독은 맞는 건물만"
	return ""


## 이 건물을 맞는 동료가 감독하는 중인가 (C-052 특수 효과): 완공 · 관리인 = 그 건물의 맞는 동료 · 피로 80 아래
static func special(t: TerritoryLogic, b: Dictionary, unit_id: String) -> bool:
	if b.is_empty() or b.days_left > 0 or String(b.get("assigned", "")) != unit_id or TerritoryLogic.building_data(b.id).fit_job != unit_id:
		return false
	return sup_working(t, unit_id)


## 이 종류 건물 중 하나라도 맞는 동료가 감독 중인가
static func special_on(t: TerritoryLogic, id: String, unit_id: String) -> bool:
	return t.buildings.any(func(b: Dictionary) -> bool: return b.id == id and special(t, b, unit_id))


static func assign(t: TerritoryLogic, unit_id: String, uid: int) -> bool:
	if assign_block_reason(t, unit_id, uid) != "":
		return false
	unassign(t, unit_id)
	var b: Dictionary = t.by_uid(uid)
	b.assigned = unit_id
	return true


static func unassign(t: TerritoryLogic, unit_id: String) -> void:
	for b in t.buildings:
		if b.assigned == unit_id:
			b.assigned = ""


static func assigned_building(t: TerritoryLogic, unit_id: String) -> Dictionary:
	for b in t.buildings:
		if b.assigned == unit_id:
			return b
	return {}


## 감독이 더해 주는 효율 (C-099 2장): ★ 표 (맞는 건물 ◎ · 다른 건물) + 레벨당 2% + 특성, × 피로
static func sup_bonus(t: TerritoryLogic, unit_id: String, b: Dictionary) -> float:
	var info: Dictionary = t.companions.get(unit_id, {})
	var star: int = clampi(sup_star(t, unit_id), 1, 5)
	var bonus: float = t.rules.sup_fit_bonus[star - 1] if sup_fits(t, unit_id, String(b.id)) else t.rules.sup_other_bonus[star - 1]
	bonus += t.rules.eff_per_level * (int(info.get("level", 1)) - 1)
	if String(info.get("effect_kind", "")) == "eff" and sup_fits(t, unit_id, String(b.id)):  # ★5 효과 (C-099 6장)
		bonus += float(info.get("effect_value", 0.0))
	if sup_traits(t, unit_id).has("workaholic"):
		bonus += t.rules.sup_workaholic
	if sup_traits(t, unit_id).has("legend_hand"):
		bonus *= 2.0
	var tired_mult: float = t.rules.fatigue_supervise_mult[mini(t.rules.fatigue_stage(int(info.get("fatigue", 0))), 2)]  # 감독 ×1 · 0.7 · 0.4 (C-052)
	bonus *= 1.0 + t.edict_value("oath_of_loyalty") / 100.0  # 칙령 「충성의 맹세」
	return bonus * tired_mult  # 피로는 감독이 더해 준 몫에만 (주민만으로도 100%는 돌아감)


## 「두 건물」 특성 감독이 맞닿은 건물에 감독 보너스 절반 (감독이 없는 건물만)
static func two_buildings_bonus(t: TerritoryLogic, b: Dictionary) -> float:
	if String(b.assigned) != "":
		return 0.0
	var area: Rect2i = Rect2i(b.pos, TerritoryLogic.building_data(b.id).size).grow(1)
	for other: Dictionary in t.buildings:
		var who: String = String(other.get("assigned", ""))
		if who == "" or other.uid == b.uid or not sup_traits(t, who).has("two_buildings") or not sup_working(t, who) or int(other.days_left) > 0:
			continue
		if area.intersects(Rect2i(other.pos, TerritoryLogic.building_data(other.id).size)):
			return sup_bonus(t, who, b) * 0.5
	return 0.0


static func sup_star(t: TerritoryLogic, unit_id: String) -> int:
	return int((t.companions.get(unit_id, {}) as Dictionary).get("star", 1))


## ★5 효과 글 (C-099 6장, 없으면 "")
static func sup_effect_text(t: TerritoryLogic, unit_id: String) -> String:
	var master: String = String((t.companions.get(unit_id, {}) as Dictionary).get("master", ""))
	var r: RescueData = RescueData.of(master) if master != "" else null
	return r.effect_text if r != null else ""


static func sup_traits(t: TerritoryLogic, unit_id: String) -> Array:
	return (t.companions.get(unit_id, {}) as Dictionary).get("traits", [])


## 관리인의 잠자리 (C-328): 쉬는 사람부터 숙소 침대 (한 채 4), 없으면 맞는 건물 → 식당 → {} (영주 집)
## {id: {"building": 건물 또는 {}, "bed": 숙소 침대인가}}. 다 지은 건물만 · 그 건물의 칸은 차지하지 않음
static func sleep_places(t: TerritoryLogic) -> Dictionary:
	var places: Dictionary = {}
	var ready: Array = t.buildings.filter(func(b: Dictionary) -> bool: return int(b.days_left) == 0)
	var lodges: Array = ready.filter(func(b: Dictionary) -> bool: return b.id == "barracks_rest")
	var canteens: Array = ready.filter(func(b: Dictionary) -> bool: return b.id == "canteen")
	var order: Array = t.companions.keys().filter(func(id: String) -> bool: return assigned_building(t, id).is_empty())
	order.append_array(t.companions.keys().filter(func(id: String) -> bool: return not assigned_building(t, id).is_empty()))
	var beds: int = 0
	for unit_id: String in order:
		if beds < lodges.size() * t.rules.lodging_capacity:
			places[unit_id] = {"building": lodges[beds / t.rules.lodging_capacity], "bed": true}
			beds += 1
			continue
		var fits: Array = ready.filter(func(b: Dictionary) -> bool: return sup_fits(t, unit_id, String(b.id))) + canteens
		places[unit_id] = {"building": fits[0] if not fits.is_empty() else {}, "bed": false}
	return places


## 그 관리인이 자는 건물 ({} = 영주 집)
static func sleep_building(t: TerritoryLogic, unit_id: String) -> Dictionary:
	return (sleep_places(t).get(unit_id, {}) as Dictionary).get("building", {})


## 잠자리 이름 (관리인 상세 · 합류 글): 「관리인 숙소」 / 「식당」 / 「영주 집」
static func sleep_name(t: TerritoryLogic, unit_id: String) -> String:
	var at: Dictionary = sleep_building(t, unit_id)
	return t.home_name(at) if not at.is_empty() else "영주 집"


static func sleep_bed(t: TerritoryLogic, unit_id: String) -> bool:
	return bool((sleep_places(t).get(unit_id, {}) as Dictionary).get("bed", false))


## 관리인 상세의 잠자리 한 줄 · 툴팁
static func sleep_line(t: TerritoryLogic, unit_id: String) -> String:
	return "잠자리: %s%s" % [sleep_name(t, unit_id), "" if sleep_bed(t, unit_id) else " · 쉴 때 피로가 절반만 풀림"]


const SLEEP_TIP: String = "관리인 숙소를 지으면 피로가 다 풀려요 (연구 「객실」)"


## 맞는 건물 (◎): 건물 데이터의 맞는 동료 · 감독마다 정해진 건물 (★1~3 무작위, C-099)
static func sup_fits(t: TerritoryLogic, unit_id: String, building_id: String) -> bool:
	return TerritoryLogic.building_data(building_id).fit_job == unit_id or Array((t.companions.get(unit_id, {}) as Dictionary).get("fit", [])).has(building_id)


## 지금 감독하고 있나: 피로 80 아래 · 겁쟁이는 의심 60↑이면 안 함
static func sup_working(t: TerritoryLogic, unit_id: String) -> bool:
	var info: Dictionary = t.companions.get(unit_id, {})
	if int(info.get("fatigue", 0)) >= t.rules.fatigue_no_work:
		return false
	return not (sup_traits(t, unit_id).has("coward") and t.suspicion >= t.rules.sup_coward_suspicion)


## 이 건물 감독이 이 특성으로 일하고 있나
static func sup_trait_on(t: TerritoryLogic, b: Dictionary, trait_id: String) -> bool:
	var who: String = String(b.get("assigned", ""))
	return who != "" and int(b.days_left) == 0 and sup_traits(t, who).has(trait_id) and sup_working(t, who)


## 특성 이름 줄 (「일벌레 · 스승」)
static func sup_trait_names(t: TerritoryLogic, unit_id: String) -> String:
	var names: Array[String] = []
	for id: String in sup_traits(t, unit_id):
		names.append(String(((t.rules.sup_traits as Dictionary).get(id, {}) as Dictionary).get("name", id)))
	return " · ".join(names)


## ★별 특성 뽑기 (얻을 때 한 번, 바뀌지 않음)
static func roll_sup_traits(r: TerritoryRules, star: int, roll: RandomNumberGenerator) -> Array[String]:
	var list: Array[String] = []
	var slots: Array = r.sup_trait_slots[clampi(star, 1, 5) - 1]
	for tier_name: String in slots:
		var tier: String = tier_name
		if star == 1 and roll.randf() < r.sup_bad_chance:
			tier = "bad"
		var pool: Array[String] = []
		for id: String in r.sup_traits:
			if String(r.sup_traits[id].tier) == tier and not list.has(id):
				pool.append(id)
		if not pool.is_empty():
			list.append(pool[roll.randi_range(0, pool.size() - 1)])
	return list


## 감독 칸 「+」 목록 (C-065): 동료 id (display = id → 화면 이름, 이름순용). 능률순 = 맞는 건물 먼저 → 피로 낮은 순 → 이름순 (피로 · 이름 정렬은 ResidentBook.pick_list와 같게)
static func supervise_list(t: TerritoryLogic, b: Dictionary, sort: String = "power", display: Dictionary = {}) -> Array[String]:
	var ids: Array[String] = []
	for unit_id: String in t.companions:
		if unit_id != String(b.get("assigned", "")):
			ids.append(unit_id)
	var names: Dictionary = {}
	var fits: Dictionary = {}
	for unit_id in ids:
		names[unit_id] = String(display.get(unit_id, unit_id))
		fits[unit_id] = sup_fits(t, unit_id, String(b.id))
	ids.sort_custom(func(a: String, c: String) -> bool:
		var fa: int = int((t.companions[a] as Dictionary).get("fatigue", 0))
		var fc: int = int((t.companions[c] as Dictionary).get("fatigue", 0))
		var by_name: bool = String(names[a]) < String(names[c]) if names[a] != names[c] else a < c
		match sort:
			"name":
				return by_name
			"fatigue":
				if fa != fc:
					return fa < fc
		if bool(fits[a]) != bool(fits[c]):
			return fits[a]
		if fa != fc:
			return fa < fc
		return by_name)
	return ids


## 이 동료가 지금 감독하는 건물 ({} = 없음)
static func supervising(t: TerritoryLogic, unit_id: String) -> Dictionary:
	for b in t.buildings:
		if String(b.get("assigned", "")) == unit_id:
			return b
	return {}


## 동료 · 감독 이름 (데이터가 없으면 id)
static func companion_name(t: TerritoryLogic, unit_id: String) -> String:
	var custom: String = String((t.companions.get(unit_id, {}) as Dictionary).get("name", ""))
	if custom != "":
		return custom
	return Units.of(unit_id).display_name if Units.exists(unit_id) else unit_id
