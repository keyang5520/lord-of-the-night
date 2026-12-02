class_name ItemData
extends Resource
## 전투 중에 쓰는 소모품. 지금은 아군 1명에게 쓰는 회복 계열만.

@export var display_name: String = ""
@export_multiline var description: String = ""
@export var heal: int = 0
@export var mp_restore: int = 0
