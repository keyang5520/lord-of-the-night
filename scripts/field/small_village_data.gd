## 작은 거점 마을 여덟 (C-322 ⑥ · ⑦): 14칸 마을 넷 · 갈림 마을 넷의 글 · 여는 법 · 열린 뒤 하나. 숫자는 FieldRules (town_*)
class_name SmallVillageData
extends Resource

const PATH: String = "res://data/field/small_villages.tres"

## 자리 id → {text 마을 글, open 여는 일 이름 (살펴보기), ask 의뢰 글,
##   ways: [{id, label, kind: fight 그 자리 전투 / work 시간 / pay 금화 / quest 근처 의뢰 / quiet 바로 열림, group 적, alarm: "none" · "loud" (경보가 0일 때만 · 아닐 때만), said 끝난 글}],
##   perk: 열린 뒤 하룻밤 한 번 {id, label, said}, scene: 핀 창 그림 (SmallVillageView)}
@export var towns: Dictionary = {}


static func of(site_id: String) -> Dictionary:
	return (load(PATH) as SmallVillageData).towns.get(site_id, {})
