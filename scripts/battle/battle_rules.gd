class_name BattleRules
extends Resource
## 전투 규칙 수치 (docs/systems/battle.md v0.4). data/battle/rules.tres에서 조정한다.

@export_group("행동력")
## 턴 종료 시 다음 턴으로 넘길 수 있는 행동력 상한
@export var ap_carry_max: int = 1
@export var ap_attack: int = 1
@export var ap_defend: int = 1
@export var ap_item: int = 1
@export var ap_swap: int = 1
@export var ap_subdue: int = 1
@export var ap_counter: int = 1
## 반격 자세를 잡을 수 있는 직업 (battle.md 4장: 전사·버서커·수인)
@export var counter_jobs: PackedStringArray = ["warrior", "berserker", "beast"]

@export_group("피해")
## 피해 = max(공격력 × 배율 × 랜덤(1 ± variance) × 약점·치명타 − 방어력, 그 값 × min_damage_ratio) × 방어·피해 감소
## (battle.md 2장, 2026-12-03 뺄셈 방식). 최종 최소 1
@export var min_damage_ratio: float = 0.2
@export var damage_variance: float = 0.1
@export var crit_chance: float = 0.05
@export var crit_multiplier: float = 1.5
@export var weakness_multiplier: float = 1.5
@export var defend_multiplier: float = 0.5

@export_group("자원")
## 동료 MP (battle.md 1장): 전투 시작 시 최대 MP의 50%, 자기 진영 턴마다 10% 회복 (소수점 버림, 최대치까지)
@export var mp_battle_start_ratio: float = 0.5
@export var mp_turn_regen_ratio: float = 0.1

@export_group("혈통: 피의 권능")
## 갈증 (bloodlines.md 2장): HP 비율이 이하이면 공격력 보너스. 더 낮은 단계가 우선
@export var thirst_ratio_1: float = 0.5
@export var thirst_bonus_1: float = 0.2
@export var thirst_ratio_2: float = 0.3
@export var thirst_bonus_2: float = 0.4
## 영주가 어떤 공격으로든 적을 쓰러뜨리면 최대 HP의 N% 회복 (소수점 버림)
@export var lord_kill_heal_pct: int = 5

@export_group("상태이상")
@export var bleed_hp_ratio: float = 0.05
@export var burn_hp_ratio: float = 0.04
@export var burn_heal_multiplier: float = 0.5
@export var weaken_attack_multiplier: float = 0.75
## 행동력 + 효과는 한 캐릭터당 한 턴에 이만큼까지 (skill-cards.md 3장)
@export var ap_up_per_turn_max: int = 1

@export_group("장기전 압박 (battle.md 11장)")
## 이 라운드부터 라운드가 끝날 때마다 필드 시간 추가 소모 (동이 터온다)
@export var dawn_round: int = 8
@export var dawn_minutes_per_round: int = 10
## 이 라운드부터 적 공격력이 라운드마다 누적으로 오른다 (광폭화). 고유 광폭화가 있는 전투(보스)는 대신 그걸 쓴다
@export var enrage_round: int = 12
@export var enrage_atk_per_round: float = 0.15

@export_group("경험치 (progression.md 1장)")
## 다음 레벨까지 필요 경험치 = 현재 레벨 × N
@export var exp_per_level: int = 150
@export var max_level: int = 15
## 쓰러진 동료가 받는 경험치 비율
@export var exp_downed_ratio: float = 0.5
## 광폭화 라운드 이후에 이기면 경험치 감소
@export var exp_long_fight_ratio: float = 0.8

@export_group("적 레벨")
## 적 레벨 1 위로 1마다 HP·공격력 +N (비율). 방어력은 그대로
@export var enemy_hp_per_level: float = 0.15
@export var enemy_atk_per_level: float = 0.10

@export_group("적 AI")
## 인간형 적은 HP가 이 비율 이하면 남은 행동력으로 방어
@export var ai_defend_hp_ratio: float = 0.3
## 회복 스킬은 HP가 이 비율 미만인 아군이 있을 때만
@export var ai_heal_hp_ratio: float = 0.5

@export_group("제압·도망")
@export var subdue_hp_ratio: float = 0.2
## 도망: 첫 시도 50%, 실패할 때마다 +25%
@export var flee_base_chance: float = 0.5
@export var flee_chance_per_failure: float = 0.25
