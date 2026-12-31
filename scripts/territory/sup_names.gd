class_name SupNames
extends RefCounted
## ★1~3 관리인을 부르는 말: 「느낌 + 맞는 건물 + 자리」 (★1 견습 · ★2 일손 · ★3 고참, companion-roster.md 3장). 표는 TerritoryRules.sup_ranks.
## ★4부터는 사람 이름. 웹으로 치면 이름을 만들어 주는 순수 함수 모음 (상태 없음).

## 같은 이름이 또 오면 뒤에 붙임
const ORDER: Array[String] = ["둘째", "셋째", "넷째", "다섯째", "여섯째", "일곱째", "여덟째", "아홉째"]


## 그 건물 · 그 ★을 부르는 말 (표에 없으면 "")
static func title(r: TerritoryRules, star: int, fit: String) -> String:
	var row: Array = r.sup_ranks.get(fit, [])
	return String(row[star - 1]) if star >= 1 and star <= row.size() else ""


## 이미 쓰는 이름: 영지에 있는 관리인 + 새벽에 올 사람
static func taken(t: TerritoryLogic) -> Array[String]:
	var list: Array[String] = []
	for info: Dictionary in t.companions.values():
		list.append(String(info.get("name", "")))
	for a: Dictionary in t.arrivals:
		list.append(String(a.get("name", "")))
	return list


## 안 겹치는 이름: 「…고참」 → 「…고참 둘째」
static func unique(base: String, used: Array[String]) -> String:
	if not used.has(base):
		return base
	for word: String in ORDER:
		if not used.has("%s %s" % [base, word]):
			return "%s %s" % [base, word]
	return "%s %d째" % [base, used.size() + 1]


## 무작위 관리인의 맞는 건물 후보: 표에 있고, 이미 지었거나 (짓는 중 포함) 지금 지을 수 있는 건물. 1막에는 사냥막을 뺌
static func fits(t: TerritoryLogic) -> Array[String]:
	var list: Array[String] = []
	for id: String in t.rules.sup_ranks:
		if t.rules.act1_no_sup.has(id):
			continue
		var built: bool = t.buildings.any(func(b: Dictionary) -> bool: return String(b.id) == id)
		var data: BuildingData = TerritoryLogic.building_data(id)
		if built or (data != null and not TerritoryLogic.build_hidden(id) and data.unlock_stage <= t.stage and t.unlocks.is_open(id)):
			list.append(id)
	return list


## 무작위 관리인 한 명의 맞는 건물과 이름 {star, fit, name}. 아직 없는 조합부터. extra = 그 밖에 이미 쓰는 이름
static func roll(t: TerritoryLogic, star: int, rng: RandomNumberGenerator, extra: Array[String] = []) -> Dictionary:
	var used: Array[String] = taken(t)
	used.append_array(extra)
	var options: Array[String] = fits(t)
	var fresh: Array[String] = options.filter(func(id: String) -> bool: return not used.has(title(t.rules, star, id)))
	var pool: Array[String] = fresh if not fresh.is_empty() else options
	var fit: String = pool[rng.randi_range(0, pool.size() - 1)] if not pool.is_empty() else ""
	return {"star": star, "fit": fit, "name": unique(title(t.rules, star, fit), used)}


## 「간 못 맞추는 식당 견습 ★1이」: ★ 숫자에 맞는 조사까지
static func with_star(name: String, star: int) -> String:
	return "%s ★%d%s" % [name, star, "이" if star in [1, 3] else "가"]
