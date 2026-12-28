class_name SidePathTable
extends Resource
## 밤마다 두 곳만 크게 보이는 옆길 (data/field/side_paths.tres). 하나는 늘 피, 하나는 피가 아닌 것, 서로 다른 영지.
## rows: {id, realm, name, why 한 줄, blood 실제로 받는 피 (0 = 피 아님), loot {자원: 수}, text 보상 글}. 규칙은 NightMapLogic.place_lanes

@export var from_day: int = 3
## 옆길을 이기면 파티 모두가 더 받는 경험 (이야기 길 말고도 들를 까닭 · 11일 레벨 7 ~ 8)
@export var exp_bonus: int = 90
## 성에서 이만큼의 칸 안에서, near에 가장 가까운 자리
@export var reach: int = 6
@export var near: int = 3
@export var blood: Array[Dictionary] = []
@export var goods: Array[Dictionary] = []


## 그 밤의 두 옆길. 날마다 차례로 바뀌어 낮에 미리 알 수 있음 ([] = 아직)
func tonight(day: int) -> Array[Dictionary]:
	if day < from_day or blood.is_empty() or goods.is_empty():
		return []
	var first: Dictionary = blood[day % blood.size()]
	for i in goods.size():
		var other: Dictionary = goods[(day + i) % goods.size()]
		if String(other.realm) != String(first.realm):
			return [first, other]
	return [first]
