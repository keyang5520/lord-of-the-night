class_name SkillData
extends Resource
## 스킬 하나. 기본 공격도 비용 없는 스킬로 표현한다.
## data/skills/*.tres는 tools/csv_to_tres.gd가 docs/data/skills.csv에서 만든다.

@export var id: String = ""
@export var display_name: String = ""
@export_multiline var description: String = ""
## 행동계수: 쓰는 데 드는 행동력
@export var ap_cost: int = 1
@export var cost_type: BattleTypes.Cost = BattleTypes.Cost.NONE
@export var cost: int = 0
## 시전자가 서 있어야 하는 줄
@export var usable_row: BattleTypes.Row = BattleTypes.Row.ANY
@export var target: BattleTypes.Target = BattleTypes.Target.ENEMY_ONE
## MELEE면 적 앞줄만 노릴 수 있다 (앞줄이 비면 뒷줄도)
@export var reach: BattleTypes.Reach = BattleTypes.Reach.MELEE
@export var element: BattleTypes.Element = BattleTypes.Element.PHYSICAL
## 공격력 배율. 0이면 피해 없음
@export var power: float = 1.0
@export var effect: BattleTypes.Effect = BattleTypes.Effect.NONE
## drain_30 → 30 (%), damage_cut_40 → 40, heal_30 → 30
@export var effect_value: int = 0
@export var effect_turns: int = 0
## 효과가 걸릴 확률 (0~1)
@export var effect_chance: float = 1.0
## 기본 공격 (메뉴의 "공격" 버튼)
@export var is_basic_attack: bool = false


func deals_damage() -> bool:
	return power > 0.0
