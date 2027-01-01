class_name HuntersLogic
extends RefCounted
## 교단의 진격 (C-050, crusade.md): 의심(소문)이 100이 되면 교회 · 제국 사냥꾼 기사단이 영주 집 앞으로 옴.
## 화면 없는 규칙만: 웨이브 구성 · 결과 (의심 · 건물 반파/전소 · 떠나는 영지민 · 보상). 전투 진행은 RunState가.

## 건물 피해에서 빼는 것 (영주 집 · 포탈은 지도에 붙은 자리라 건물 목록에 없음)
const SPARED: Array[String] = ["well", "portal"]


## 웨이브 3개 [{enemies: Array[String], level}]. C-119: 늘 가장 센 판 (심판관 최대 · 레벨 hunters_level)
## prep: {barrier: 1웨이브 −1명, gate: 갈림길 레벨 = 1 · 2 · 3웨이브까지 −1명씩 (C-191), informant: 1웨이브 +1명, donation: 2웨이브 사제 없음}
static func waves(r: TerritoryRules, _stage: int, _count: int, prep: Dictionary) -> Array[Dictionary]:
	var level: int = r.hunters_level  # C-119: 핵심부 레벨 +2 — 거의 못 이김
	var w1: Array[String] = ["vigilante", "vigilante", "vigilante"]
	if bool(prep.get("barrier", false)):
		w1.pop_back()
	if bool(prep.get("gate", false)) and w1.size() > 1:  # 바리케이드 (C-057): 1웨이브 적 −1
		w1.pop_back()
	if bool(prep.get("informant", false)):  # 공포의 길 밀고자 (C-057): 1웨이브 적 +1
		w1.append("vigilante")
	if bool(prep.get("lodge_master", false)) and w1.size() > 1:  # 늑대인간 어부 명품 (C-054): 1웨이브 적 −1
		w1.pop_back()
	var w2: Array[String] = ["silver_monk", "silver_monk"]
	if not bool(prep.get("donation", false)):
		w2.append("priest")
	if int(prep.get("gate", 0)) >= 2 and w2.size() > 1:
		w2.pop_back()
	var knights: int = r.hunters_knight_max
	var w3: Array[String] = []
	for i in knights:
		w3.append("hunter_knight")
	w3.append_array(["crossbowman", "crossbowman"] as Array[String])
	if int(prep.get("gate", 0)) >= 3 and w3.size() > 1:
		w3.pop_back()
	return [{"enemies": w1, "level": level}, {"enemies": w2, "level": level}, {"enemies": w3, "level": level}]


## 결과 (막은 웨이브 0~3, crusade.md 결과 표). 건물 · 영지민 · 의심 · 보상을 영지에 바로 적용.
## {lines: 새벽 소식 문장, lord_hp_penalty: 다음 밤 영주 최대 HP −%, blood}
static func apply_result(t: TerritoryLogic, held: int, prep: Dictionary) -> Dictionary:
	var r: TerritoryRules = t.rules
	held = clampi(held, 0, 3)
	var lines: Array[String] = []
	var result: Dictionary = {"lines": lines, "lord_hp_penalty": 0, "blood": 0}
	if held >= 3:
		var blood: int = r.hunters_win_blood[clampi(t.stage - 1, 0, r.hunters_win_blood.size() - 1)]
		t.gain("blood", blood)
		t.items["silver_shard"] = int(t.items.get("silver_shard", 0)) + r.hunters_win_silver
		for p in t.book.people:
			t.book.add_memory_text(p, "hunters_won", "영주님이 도적떼를 막아 주셨다", r.hunters_win_mood, r.hunters_win_mood_days)
		result.blood = blood
		lines.append("교단 심판관들을 모두 물리쳤습니다. 영지민들은 「영주님이 도적떼를 막아 주셨다」고 믿기로 했습니다. (피 +%d · 은 조각 +%d · 영지민 기분 +%d)" % [blood, r.hunters_win_silver, r.hunters_win_mood])
	else:
		lines.append("사냥꾼을 %d웨이브까지 막았습니다. 나머지는… 불이 대신 말해 줍니다." % held)
	lines.append_array(apply_damage(t, held, prep))
	t.secret.hunters_done(held >= 3, r.hunters_suspicion_after[held])
	lines.append("%s %d." % [t.secret.gauge_name(), t.suspicion])
	if held == 0:
		result.lord_hp_penalty = r.hunters_zero_lord_hp_pct
		lines.append("세바스: 아가씨도 그을리셨습니다. 다음 밤 최대 HP −%d%%." % r.hunters_zero_lord_hp_pct)
	return result


## 못 막은 웨이브의 피해 (교단의 진격 · 반격 방어전 C-119가 같이 씀): 시설 · 건물 · 떠나는 영지민 · 공포. 보고 문장
static func apply_damage(t: TerritoryLogic, held: int, prep: Dictionary) -> Array[String]:
	var r: TerritoryRules = t.rules
	held = clampi(held, 0, 3)
	var lines: Array[String] = []
	# 못 막은 웨이브마다 (C-057): 방어선 안 시설이 먼저 하나 부서짐 → 시설이 없으면 영주 집과 가장 가까운 건물 (0웨이브면 전소, 아니면 반파)
	for i in 3 - held:
		var facility: Dictionary = intact_facility(t)
		if not facility.is_empty():
			lines.append(_half(t, facility, true))
			continue
		var targets: Array[Dictionary] = pick_targets(t, 1)
		if targets.is_empty():
			break
		lines.append(_burn(t, targets[0]) if held == 0 else _half(t, targets[0]))
	var broken: int = t.buildings.filter(func(b: Dictionary) -> bool: return String(b.get("damaged", "")) != "").size()
	if broken > 0:
		lines.append("정비가 필요한 건물 %d (고칠 때까지 일 멈춤)" % broken)
	var leave: int = leave_count(t.book.people.size(), held, r, bool(prep.get("hide", false)))
	if leave > 0:
		lines.append_array(_leave(t, leave))
	if r.hunters_scale[held] > 0:  # 진격 패배: 통치 저울 − (C-157)
		t.add_scale(-r.hunters_scale[held], "진격 패배")
		lines.append(FearText.gauge(-r.hunters_scale[held]) + ".")
	return lines


## 떠날 영지민 수: 2웨이브 = 2명, 1 = 5% (최소 3), 0 = 10%. 「영지민을 숨긴다」면 절반 (내림, 최소 1)
static func leave_count(population: int, held: int, r: TerritoryRules, hidden: bool) -> int:
	if population <= 0 or held >= 3:
		return 0
	var n: int = maxi(ceili(population * r.hunters_leave_pct[held] - 0.0001), r.hunters_leave_min[held])
	if hidden:
		n = maxi(n / 2, 1)
	return mini(n, population)


## 방어선 안 멀쩡한 방어 시설 하나 (가까운 것부터, 없으면 {})
static func intact_facility(t: TerritoryLogic) -> Dictionary:
	var list: Array = t.buildings.filter(func(b: Dictionary) -> bool:
		return TerritoryLogic.DEFENSE_IDS.has(b.id) and int(b.days_left) == 0 and String(b.get("damaged", "")) == "" and t.in_defense_line(b))
	list.sort_custom(func(a: Dictionary, c: Dictionary) -> bool: return _center(a).distance_to(t.castle_center()) < _center(c).distance_to(t.castle_center()))
	return list[0] if not list.is_empty() else {}


## 불탈 · 부서질 건물 n채 (C-057): 방어 시설 · 이미 부서진 것을 빼고 영주 집과 가장 가까운 것부터
static func pick_targets(t: TerritoryLogic, n: int) -> Array[Dictionary]:
	var picked: Array[Dictionary] = []
	if n <= 0:
		return picked
	var all: Array[Dictionary] = []
	for b in t.buildings:
		if int(b.days_left) != 0 or SPARED.has(String(b.id)) or TerritoryLogic.DEFENSE_IDS.has(b.id) or String(b.get("damaged", "")) != "":
			continue
		all.append(b)
	all.sort_custom(func(a: Dictionary, c: Dictionary) -> bool: return _center(a).distance_to(t.castle_center()) < _center(c).distance_to(t.castle_center()))
	for b in all:
		if picked.size() >= n:
			break
		picked.append(b)
	return picked


static func _center(b: Dictionary) -> Vector2:
	var data: BuildingData = TerritoryLogic.building_data(String(b.id))
	return Vector2(b.pos) + Vector2(data.size) / 2.0


## 정비 공사에 드는 것 = 원래 재료의 30% (금화 · 피 빼고, 저마다 1 이상)
static func repair_cost(t: TerritoryLogic, data: BuildingData) -> Dictionary:
	var need: Dictionary = {}
	var cost: Dictionary = data.cost()
	for key: String in cost:
		if not Logistics.IMMEDIATE.has(key) and int(cost[key]) > 0:
			need[key] = maxi(ceili(int(cost[key]) * t.rules.hunters_repair_ratio), 1)
	return need


## 건물 하나 반파 · 영지민 n명이 떠남 (2막 성 앞 방어전이 씀)
static func damage_one(t: TerritoryLogic, b: Dictionary) -> String:
	return _half(t, b)


## stay = 안 떠나는 사람 · first = 먼저 떠나는 사람 (이름) · gone을 주면 떠난 사람의 기록을 담아 줌 (2막: 그 사람으로 돌아오게)
static func send_off(t: TerritoryLogic, n: int, stay: Array[String] = [], first: Array[String] = [], gone: Array = []) -> Array[String]:
	return _leave(t, n, stay, first, gone)


## 반파 · 시설 부서짐 (C-057): 정비 공사 = 원래 재료의 30% (그동안 일 멈춤). 레벨은 그대로
static func _half(t: TerritoryLogic, b: Dictionary, facility: bool = false) -> String:
	var data: BuildingData = TerritoryLogic.building_data(String(b.id))
	var need: Dictionary = repair_cost(t, data)
	b.days_left = 1
	b.upgrading = false
	b.build_min = float(data.build_seconds)
	b.work_min = 0.0
	b.damaged = "broken" if facility else "half"
	t.open_site(b, need)
	return "%s %s: 정비 공사 (재료 %d%%)까지 일이 멈춥니다." % [data.display_name, "부서짐" if facility else "반파", roundi(t.rules.hunters_repair_ratio * 100)]


## 전소: 「불탄 잔해」 = 원래 비용의 50%로 다시 짓는 공사 (1레벨부터, 가진 만큼 바로 냄 · C-059). 창고면 그 창고 몫 자원의 30% 잃음
static func _burn(t: TerritoryLogic, b: Dictionary) -> String:
	var data: BuildingData = TerritoryLogic.building_data(String(b.id))
	var text: String = "%s 전소: 불탄 잔해가 되었습니다 (다시 지으면 재료 %d%%)." % [data.display_name, roundi(t.rules.hunters_rebuild_ratio * 100)]
	var lost: int = 0
	for res: String in data.storage:
		if not Logistics.STORED.has(res):
			continue
		var cut: int = floori(mini(t.logistics.stock(res), data.storage_cap(res, int(b.get("level", 1)))) * t.rules.hunters_store_loss)
		t.logistics.remove(res, cut)
		lost += cut
	if lost > 0:
		text += " 안에 있던 것 %d을 잃었습니다." % lost
	var half: Dictionary = {}
	var cost: Dictionary = data.cost()
	for key: String in cost:
		if not Logistics.IMMEDIATE.has(key):
			half[key] = mini(ceili(int(cost[key]) * t.rules.hunters_rebuild_ratio), t.available(key))
	b.days_left = 1
	b.level = 1
	b.upgrading = false
	b.build_min = float(data.build_seconds)
	b.damaged = "burned"
	t.open_site(b, half)
	return text


## 떠나는 영지민: 기분이 가장 낮은 사람부터, 같은 집 가족은 함께. 보고 문장
static func _leave(t: TerritoryLogic, n: int, stay: Array[String] = [], first: Array[String] = [], gone: Array = []) -> Array[String]:
	var book: ResidentBook = t.book
	var sorted: Array[Dictionary] = book.people.duplicate()
	sorted.sort_custom(func(a: Dictionary, c: Dictionary) -> bool: return book.mood(a) < book.mood(c))
	if not stay.is_empty():
		sorted = sorted.filter(func(p: Dictionary) -> bool: return not stay.has(String(p.name)))
	if not first.is_empty():
		sorted = sorted.filter(func(p: Dictionary) -> bool: return first.has(String(p.name))) + sorted.filter(func(p: Dictionary) -> bool: return not first.has(String(p.name)))
	var going: Array[Dictionary] = []
	for p in sorted:
		if going.size() >= n:
			break
		if going.has(p):
			continue
		going.append(p)
		for id: int in p.get("family", []):
			var other: Dictionary = book.by_id(id)
			if not other.is_empty() and not going.has(other) and not stay.has(String(other.name)) and int(other.get("home", 0)) == int(p.get("home", 0)):
				going.append(other)
	var names: PackedStringArray = []
	gone.append_array(going.duplicate(true))  # 관계가 지워지기 전의 기록
	for p in going:
		names.append(String(p.name))
		book.remove(p)
	var lines: Array[String] = ["영지민 %d명이 짐을 쌌습니다: %s." % [going.size(), ", ".join(names)]]
	if not going.is_empty():
		if first.has(String(going[0].name)):  # 2막: 거짓말을 들은 한나
			lines.append("세바스: %s 먼저 떠났습니다. 아무 말도 안 하셨습니다. 식탁에 밥 한 그릇이 덮여 있더군요." % BattleTypes.josa(String(going[0].name), "이", "가"))
		else:
			lines.append("세바스: %s 가족이 떠나면서 '영주님은 좋은 분이었어요, 아마도'라고 하더군요." % String(going[0].name))
	return lines
