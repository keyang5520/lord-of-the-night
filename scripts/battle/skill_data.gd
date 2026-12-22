class_name SkillData
extends Resource
## 스킬 하나 = 틀(대상·무게·재사용·비용·배율·속성·줄) + 효과 최대 2개 (effects.md 1장).
## 기본 공격도 비용 없는 스킬로 표현한다.
## data/skills/*.tres는 tools/csv_to_tres.gd가 docs/data/skills.csv에서 만든다.

@export var id: String = ""
@export var display_name: String = ""
@export_multiline var description: String = ""

@export_group("카드 정보")
## 누구의 스킬인가: 직업 id(warrior, archer …) / lord / enemy
@export var owner: String = ""
@export var grade: BattleTypes.Grade = BattleTypes.Grade.NONE
@export var kind: BattleTypes.SkillKind = BattleTypes.SkillKind.ACTIVE
## 패시브 발동 조건 (effects.md 4장). 액티브는 NONE
@export var trigger: BattleTypes.Trigger = BattleTypes.Trigger.NONE
## 조건 값: hp_below "50", time_from "150"(초), target_has "bleed", party_has "beast"(세력), on_attack "lord"
@export var trigger_value: String = ""
@export var limit: BattleTypes.Limit = BattleTypes.Limit.NONE
## 고유 스킬 강화판 (skills.csv의 "<id>_lv4" 행). upgrade_level 이상이면 이걸로 바뀐다
@export var upgraded: SkillData
@export var upgrade_level: int = 0

@export_group("틀")
## 무게 (C-051): 이 행동이 박자 몇 개만큼 걸리나. 쓰고 나면 다음 행동까지 박자 × 무게 (0이면 바로 다음)
@export var weight: int = 1
@export var cost_type: BattleTypes.Cost = BattleTypes.Cost.NONE
@export var cost: int = 0
## 재사용 · 대기 (초, C-051): 영주 카드 재사용 · 동료 스킬 대기 · 적 「N초마다」. 0이면 없음
@export var cooldown_sec: float = 0.0
## 동료 AI가 이 스킬을 쓰는 조건 (battle.md 0장, effects.md 4장). 값: "60"(%), "3"(명), "bleed"(상태)
@export var ai_condition: BattleTypes.AiCondition = BattleTypes.AiCondition.ALWAYS
@export var ai_value: String = ""
## 시전자가 서 있어야 하는 줄
@export var usable_row: BattleTypes.Row = BattleTypes.Row.ANY
@export var target: BattleTypes.Target = BattleTypes.Target.ENEMY_ONE
## MELEE면 적 앞줄만 노릴 수 있다 (앞줄이 비면 뒷줄도)
@export var reach: BattleTypes.Reach = BattleTypes.Reach.MELEE
@export var element: BattleTypes.Element = BattleTypes.Element.PHYSICAL
## 공격력 배율. 0이면 피해 없음
@export var power: float = 1.0
## 기본 공격 (자기 박자마다 자동)
@export var is_basic_attack: bool = false

@export_group("효과")
## 효과 부품 (최대 2개)
@export var effects: Array[SkillEffect] = []


## 이 레벨에서 실제로 쓰는 판 (강화가 여러 단계면 이어서 따라간다)
func upgraded_for(lv: int) -> SkillData:
	if upgraded != null and lv >= upgrade_level:
		return upgraded.upgraded_for(lv)
	return self


func deals_damage() -> bool:
	return power > 0.0


## 이 종류의 효과 부품. 없으면 null
func get_effect(kind_of: BattleTypes.Effect) -> SkillEffect:
	for e in effects:
		if e.effect == kind_of:
			return e
	return null


func has_effect(kind_of: BattleTypes.Effect) -> bool:
	return get_effect(kind_of) != null


## 화면용 값 글자: 「HP 10%」 (옛 영주 카드) · 「지닌 피 2」 (새 전투 영주 스킬, 0이면 「지닌 피 0」) · 값이 없으면 ""
func cost_label() -> String:
	match cost_type:
		BattleTypes.Cost.HP_PCT:
			return "HP %d%%" % cost if cost > 0 else ""
		BattleTypes.Cost.CARRIED_BLOOD:
			return "지닌 피 %d" % cost
	return ""
