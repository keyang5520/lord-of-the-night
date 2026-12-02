class_name ItemData
extends Resource
## 전투 중에 쓰는 소모품. data/items/*.tres는 tools/csv_to_tres.gd가 docs/data/items.csv에서 만든다.

@export var id: String = ""
@export var display_name: String = ""
@export_multiline var description: String = ""
@export var heal: int = 0
## 최대 HP의 N% 회복 (피 주머니)
@export var heal_hp_pct: int = 0
@export var mp_restore: int = 0
@export var blood_restore: int = 0
## 쓰는 사람 자신에게만 (피 주머니 등)
@export var self_only: bool = false
## 영주만 쓸 수 있음
@export var lord_only: bool = false
