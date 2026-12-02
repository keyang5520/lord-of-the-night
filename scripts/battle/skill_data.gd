class_name SkillData
extends Resource
## 스킬 하나. 기본 공격도 비용 없는 스킬로 표현한다.

@export var display_name: String = ""
@export_multiline var description: String = ""
@export var cost_type: BattleTypes.Cost = BattleTypes.Cost.NONE
@export var cost: int = 0
## 시전자가 서 있어야 하는 줄
@export var usable_row: BattleTypes.Row = BattleTypes.Row.ANY
@export var target: BattleTypes.Target = BattleTypes.Target.ENEMY_ONE
## MELEE면 적 앞줄만 노릴 수 있다
@export var reach: BattleTypes.Reach = BattleTypes.Reach.MELEE
@export var element: BattleTypes.Element = BattleTypes.Element.NONE
## 공격력 배율. 0이면 피해 없음
@export var power: float = 1.0
@export var heal: int = 0
@export var effect: BattleTypes.Effect = BattleTypes.Effect.NONE
## 흡혈: 맞힐 때마다 고정량 / 준 피해 비율 / 쓰러뜨린 적마다
@export var blood_gain_flat: int = 0
@export var blood_gain_ratio: float = 0.0
@export var blood_per_kill: int = 0
