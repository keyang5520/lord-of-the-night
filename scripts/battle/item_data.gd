class_name ItemData
extends Resource
## 아이템 하나 (items.md): 소모품·재료·강화 재료·귀중품. data/items/*.tres는 tools/csv_to_tres.gd가 docs/data/items.csv에서 만든다.
## 전투에서 쓸 수 있는 건 battle_ready인 소모품뿐 (heal/heal_hp_pct). 나머지 효과는 필드·영지 구현 때.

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
## 쓰는 사람 자신에게만 (피 주머니 등)
@export var self_only: bool = false
## 영주만 쓸 수 있음
@export var lord_only: bool = false
## 그 전투 동안 교회 세력(수도사·사제)에게 받는 피해 −N% (은 해독약, C-016)
@export var silver_guard_pct: int = 0

@export_group("새 전투 「어둠 속의 손」 (C-203 2-12)")
## 새 전투에서의 효과 id · 값 (items.csv dark_effect · dark_value). 비면 effect · value 그대로.
## carried_blood 지닌 피 + · smoke 찍은 자리 어둠 구역 · damage_fire 찍은 자리 피해 + 불길 …  (DarkBattleLogic.ITEM_TARGETS)
@export var dark_effect: String = ""
@export var dark_value: int = 0


static var _name_to_id: Dictionary = {}


## 아이템 이름 → id, 없으면 "" (enemies.csv의 reward_items가 이름으로 적혀 있어서). "포션"은 하급 회복약
static func id_by_name(item_name: String) -> String:
	if _name_to_id.is_empty():
		_name_to_id["포션"] = "potion_small"
		for file_name in DirAccess.get_files_at("res://data/items/"):
			var path: String = "res://data/items/" + file_name.trim_suffix(".remap")
			if path.ends_with(".tres"):
				var item: ItemData = load(path)
				_name_to_id[item.display_name] = item.id
	return _name_to_id.get(item_name, "")
