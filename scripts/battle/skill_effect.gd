class_name SkillEffect
extends Resource
## 스킬에 붙는 효과 부품 하나 (effects.md 3장). 스킬 하나에 최대 2개.
## skills.csv의 effect1/value1/chance1/sec1, effect2/… 한 묶음이 이것 하나가 된다.

@export var effect: BattleTypes.Effect = BattleTypes.Effect.NONE
## 효과의 크기: drain 30 → 준 피해의 30%, heal 30 → 최대 HP의 30%, damage_cut 40 → -40%
@export var value: int = 0
## 걸릴 확률 (0~1)
@export var chance: float = 1.0
## 지속 시간 (초, 상태이상·버프 · C-051)
@export var seconds: float = 0.0
## 부품의 대상 id: immune:bleed → "bleed", element:silver → "silver", summon:wolf → "wolf"
@export var param: String = ""
## summon이 부르는 적 (변환기가 param으로 찾아 넣는다)
@export var summon_unit: UnitData


static func make(p_effect: BattleTypes.Effect, p_value: int = 0, p_seconds: float = 0.0, p_chance: float = 1.0) -> SkillEffect:
	var e := SkillEffect.new()
	e.effect = p_effect
	e.value = p_value
	e.seconds = p_seconds
	e.chance = p_chance
	return e
