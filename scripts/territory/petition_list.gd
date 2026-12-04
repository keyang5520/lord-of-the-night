class_name PetitionList
extends Resource
## 알현 청원 (audience.md 2장). data/territory/petitions.tres. 대사는 writer가 다듬을 것 (지금은 문서의 예시 그대로).
## [{id, cond, text, a, a_tip, b, b_tip}] — cond·효과는 CastleLogic이 id로 처리한다.
## 목록 순서 = 우선순위 (구체적인 조건이 먼저).

@export var petitions: Array[Dictionary] = []
