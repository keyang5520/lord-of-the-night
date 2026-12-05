class_name ItemData
extends Resource
## 아이템 하나 (items.md): 소모품·재료·강화 재료·귀중품. data/items/*.tres는 tools/csv_to_tres.gd가 docs/data/items.csv에서 만든다.
## 전투에서 쓸 수 있는 건 battle_ready인 소모품뿐 (heal/heal_hp_pct/mp_restore). 나머지 효과는 필드·영지 구현 때.

enum Kind { CONSUMABLE, MATERIAL, UPGRADE, VALUABLE }

@export var id: String = ""
@export var display_name: String = ""
@export_multiline var description: String = ""
@export var kind: Kind = Kind.CONSUMABLE
## 쓰는 곳: battle / field / territory / smithy / shop
@export var use_in: PackedStringArray = []
## items.csv의 effect id와 값 그대로 (heal_hp 40, damage_fire 35 …)
@export var effect: String = ""
@export var value: int = 0
@export var price: int = 0
## 프로토타입에 들어가는가
@export var proto: bool = false
## 지금 전투 코드가 처리할 수 있는 소모품인가
@export var battle_ready: bool = false

@export_group("전투 효과")
@export var heal: int = 0
## 최대 HP의 N% 회복 (피 주머니)
@export var heal_hp_pct: int = 0
@export var mp_restore: int = 0
## 쓰는 사람 자신에게만 (피 주머니 등)
@export var self_only: bool = false
## 영주만 쓸 수 있음
@export var lord_only: bool = false
## 쓰면 바로 도망 (연막탄, 보스전 불가)
@export var escape: bool = false
## 그 전투 동안 교회 세력(수도사·사제)에게 받는 피해 −N% (은 해독약, C-016)
@export var silver_guard_pct: int = 0
