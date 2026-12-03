class_name EquipmentData
extends Resource
## 장비 하나 (equipment.md). data/equipment/*.tres는 tools/csv_to_tres.gd가 docs/data/equipment.csv에서 만든다.
## 옵션(option)은 id 문자열 그대로 — 장비 구현(통합 체크리스트 2-5) 때 효과 부품으로 연결한다.

enum Slot { WEAPON, ARMOR, ACCESSORY }

@export var id: String = ""
@export var display_name: String = ""
@export var slot: Slot = Slot.WEAPON
## 무기군 melee/ranged/magic, 갑옷 light/heavy, 장신구는 빈 값
@export var group: String = ""
## 재질 단계 1~3 (장신구 0)
@export var tier: int = 0
@export var grade: BattleTypes.Grade = BattleTypes.Grade.COMMON
@export var attack: int = 0
@export var hp: int = 0
@export var defense: int = 0
@export var mp: int = 0
## 특수 옵션 id (bleed_target_damage_10 …)
@export var option: String = ""
## 얻는 곳: smithy(제작) / chest / boss
@export var source: String = ""
@export var cost_gold: int = 0
## 제작 재료: 아이템 id → 개수
@export var cost_materials: Dictionary = {}
