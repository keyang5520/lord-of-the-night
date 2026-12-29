class_name MaterialSources
extends Resource
## 재료의 공급처 표 (docs/data/material_sources.csv → data/territory/material_sources.tres, resources.md 2-4).
## 비용이 나오는 모든 화면이 이 표 하나를 봄. 창은 scripts/ui/material_link.gd

const PATH: String = "res://data/territory/material_sources.tres"
## 언제 얻나 → 화면에 보이는 말
const WHEN_TEXT: Dictionary = {"night": "밤", "day": "낮", "shop": "낮"}
## 재고가 아닌 승급 조건의 이름 (BuildingLevels.stage_up_needs의 key)
const OTHER_TITLES: Dictionary = {"residents": "영지민", "strong": "강적", "gate": "문지기"}

## [{material, when (night · day · shop), building (만드는 · 파는 건물 id, 없으면 ""), text}]
@export var rows: Array[Dictionary] = []


static func table() -> MaterialSources:
	return load(PATH) as MaterialSources


## 그 재료의 공급처 줄 모두 (표에 적은 순서)
static func of(material: String) -> Array[Dictionary]:
	return table().rows.filter(func(r: Dictionary) -> bool: return String(r.material) == material)


## 밤에 얻는 길이 있나 (밤 지도에 보일 것이 있나)
static func from_night(material: String) -> bool:
	return of(material).any(func(r: Dictionary) -> bool: return r.when == "night")


## 밤에 얻는 길 한 줄 (지도 창 아래)
static func night_text(material: String) -> String:
	return " · ".join(of(material).filter(func(r: Dictionary) -> bool: return r.when == "night").map(func(r: Dictionary) -> String: return String(r.text)))


## 이번 막에서는 안 나오는 재료인가 (2막 재료: ActGoods가 다른 것으로 바꿔 줌)
static func later_act(material: String) -> bool:
	return ActGoods.mat(material) != material


static func title(material: String) -> String:
	return String(OTHER_TITLES.get(material, Goods.title(material)))


## 창에 보일 줄: [언제 (낮 · 밤), 「벌목장: 나무를 베어 만듦 (아직 안 지음)」, 지금 쓸 수 있나]
static func lines(t: TerritoryLogic, material: String) -> Array[Array]:
	var out: Array[Array] = []
	if later_act(material):
		out.append(["", "지금은 구할 수 없는 재료예요", false])
		return out
	for r: Dictionary in of(material):
		var id: String = String(r.building)
		if id == "":
			out.append([String(WHEN_TEXT[r.when]), String(r.text), true])
			continue
		var state: String = _building_state(t, id)
		if state == "숨김":
			continue
		var place: String = TerritoryLogic.building_data(id).display_name
		out.append([String(WHEN_TEXT[r.when]), "%s: %s%s" % [place, r.text, " (%s)" % state if state != "" else ""], state == ""])
	return out


## "" = 지어서 쓰는 중 · 「짓는 중」 · 잠긴 까닭 · 「아직 안 지음」 · 「숨김」 = 이번 막엔 없는 건물
static func _building_state(t: TerritoryLogic, id: String) -> String:
	if t.count_built(id) > 0:
		return ""
	if t.buildings.any(func(b: Dictionary) -> bool: return b.id == id):
		return "짓는 중"
	if TerritoryLogic.build_hidden(id):
		return "숨김"
	var lock: String = t.build_lock(id)
	return lock if lock != "" else "아직 안 지음"
