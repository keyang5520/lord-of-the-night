class_name EncounterData
extends Resource
## 전투 한 판의 구성: 아군·적 배치, 가져간 아이템, 시작 피.
## *_slots는 같은 순서의 유닛이 설 칸 (0~2 앞줄, 3~4 뒷줄).

@export var title: String = ""
## 이 전투에서 새로 배우는 것 (battle.md 12장)
@export var lesson: String = ""
@export var party: Array[UnitData] = []
@export var party_slots: PackedInt32Array = []
@export var enemies: Array[UnitData] = []
@export var enemy_slots: PackedInt32Array = []
@export var items: Array[ItemData] = []
@export var item_counts: PackedInt32Array = []
@export var start_blood: int = 20
@export var max_blood: int = 100
@export var rules: BattleRules
