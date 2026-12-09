class_name EncounterData
extends Resource
## 전투 한 판의 구성: 아군·적 배치, 가져간 아이템.
## *_slots는 같은 순서의 유닛이 설 칸 (0~2 앞줄, 3~4 뒷줄).

@export var title: String = ""
## 이 전투에서 새로 배우는 것 (battle.md 12장)
@export var lesson: String = ""
## 적 레벨: 파티 레벨에 맞춰 적이 세진다 (enemies.md 2장). 레벨당 성장은 BattleRules
@export var enemy_level: int = 1
## 영지 건물의 밤 보너스 id (day-play.md 3장): drain_plus_10, first_turn_ap_1, weaken_one …
@export var bonuses: PackedStringArray = []
## true면 기습 성공: 적은 첫 턴에 행동하지 못함 (field-play.md 3-2)
@export var ambush: bool = false
## true면 기습당해 적 턴부터 시작 (battle.md 3장 선제)
@export var enemy_first: bool = false
## 도망 못 함 (사냥꾼의 밤, C-050)
@export var no_flee: bool = false
@export var party: Array[UnitData] = []
@export var party_slots: PackedInt32Array = []
## 파티원 레벨 (같은 순서, 비우면 1). 밤에 맞춘 추정 레벨
@export var party_levels: PackedInt32Array = []
## 파티원이 그 밤까지 얻어 장착한 스킬 카드 id ("hammer_stun|provoke"), 같은 순서. 고유 스킬은 UnitData에 이미 있음
@export var party_cards: PackedStringArray = []
@export var enemies: Array[UnitData] = []
@export var enemy_slots: PackedInt32Array = []
@export var items: Array[ItemData] = []
@export var item_counts: PackedInt32Array = []
@export var rules: BattleRules
