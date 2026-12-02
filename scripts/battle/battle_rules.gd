class_name BattleRules
extends Resource
## 전투 규칙 수치 (docs/systems/battle.md v0.2). data/battle/rules.tres에서 조정한다.

@export_group("행동력")
## 턴 종료 시 다음 턴으로 넘길 수 있는 행동력 상한
@export var ap_carry_max: int = 1
@export var ap_attack: int = 1
@export var ap_defend: int = 1
@export var ap_item: int = 1
@export var ap_swap: int = 1
@export var ap_subdue: int = 1

@export_group("피해")
## 피해 = 공격력 × 배율 × (def_constant / (def_constant + 방어력)) × 랜덤(1 ± variance)
@export var def_constant: float = 100.0
@export var damage_variance: float = 0.1
@export var crit_chance: float = 0.05
@export var crit_multiplier: float = 1.5
@export var weakness_multiplier: float = 1.5
@export var defend_multiplier: float = 0.5

@export_group("자원")
@export var mp_regen_per_turn: int = 5
@export var blood_on_basic_attack: int = 5
## 영주가 적을 쓰러뜨리면 얻는 피
@export var blood_per_kill: int = 10
## 전투 후 남은 피 중 혈창고로 가져가는 비율
@export var blood_carry_ratio: float = 0.5

@export_group("상태이상")
@export var bleed_hp_ratio: float = 0.05
@export var burn_hp_ratio: float = 0.04
@export var burn_heal_multiplier: float = 0.5
@export var weaken_attack_multiplier: float = 0.75

@export_group("제압·도망")
@export var subdue_hp_ratio: float = 0.2
@export var flee_base_chance: float = 0.5
@export var flee_chance_per_speed: float = 0.02
