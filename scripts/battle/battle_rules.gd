class_name BattleRules
extends Resource
## 전투 규칙 수치 (docs/systems/battle.md, C-051 실시간). data/battle/rules.tres에서 조정한다.
## 시간 값은 전부 초 (1배속). 임시 값은 C-004.

@export_group("시간 (C-051 1장)")
## 계산 간격: 이 간격으로만 진행해서 같은 시드면 같은 결과
@export var tick: float = 0.1
## 적 HP 배율 (일반 전투 30~45초 · 보스 90~120초에 맞추는 손잡이)
@export var enemy_hp_mult: float = 2.0
## 적이 주는 피해 배율 (방어력을 뺀 뒤 곱). HP를 늘린 만큼 길어진 전투에서 같은 긴장도를 맞추는 손잡이 (C-004)
@export var enemy_damage_mult: float = 0.5

@export_group("영주 카드 (C-051 3장)")
## 아이템끼리 재사용
@export var item_cooldown: float = 5.0

@export_group("동료 (C-051 4장)")
## 반격 패시브 (볼크 · 가렛 · 루, 앞줄): 맞으면 바로 기본 공격 1번, 그 뒤 N초는 다시 반격 안 함
@export var counter_jobs: PackedStringArray = ["warrior", "berserker", "beast"]
@export var counter_cooldown: float = 4.0

@export_group("적 예고 바 (C-051 5장)")

@export_group("피해")
## 피해 = max(공격력 × 배율 × 랜덤(1 ± variance) × 약점·치명타 − 방어력, 그 값 × min_damage_ratio) × 웅크림·피해 감소
## (battle.md 2장, 뺄셈 방식). 최종 최소 1
@export var min_damage_ratio: float = 0.2
@export var damage_variance: float = 0.1
@export var crit_chance: float = 0.05
@export var crit_multiplier: float = 1.5
@export var weakness_multiplier: float = 1.5

@export_group("혈통: 피의 권능")
## 갈증 (bloodlines.md 2장): HP 비율이 이하이면 공격력 보너스. 더 낮은 단계가 우선 (C-128: 반으로 +10% · +20%)
@export var thirst_ratio_1: float = 0.5
@export var thirst_bonus_1: float = 0.1
@export var thirst_ratio_2: float = 0.3
@export var thirst_bonus_2: float = 0.2
## 갈증 게이지 · 본모습 (C-128, 임시): 가득 = 영주 최대 HP × n (쓴 HP + 흡혈 회복으로 참, 밤 동안 이어짐) ·
## 흡혈 베기의 흡혈은 × · 혈액 역류는 가득의 n만큼 채움 · 본모습 초 · 끝난 뒤 그 전투 HP 비용 × · 본모습 카드 4장
@export var true_form_seconds: float = 8.0

@export_group("상태이상 (C-051 6장)")
## 출혈: N초마다 최대 HP의 비율 (방어력 무시)
@export var bleed_hp_ratio: float = 0.03
@export var bleed_interval: float = 3.0
## 재생: N초마다
@export var weaken_attack_multiplier: float = 0.75

@export_group("장기전 압박 (C-051 6장)")
## N초부터 M초마다 밤 시간 +10분 (동이 터온다)
@export var dawn_from: float = 45.0

@export_group("경험치 (progression.md 1장)")
## 다음 레벨까지 필요 경험치 = 현재 레벨 × N
@export var exp_per_level: int = 150
@export var max_level: int = 8  # C-122: 1막 최대 레벨 (영주 · 동료)
## 쓰러진 동료가 받는 경험치 비율
@export var exp_downed_ratio: float = 0.5

@export_group("적 레벨")
## 적 레벨 1 위로 1마다 HP·공격력 +N (비율). 방어력은 그대로
@export var enemy_hp_per_level: float = 0.15
@export var enemy_atk_per_level: float = 0.10
## 적 레벨 1 위로 1마다 경험치 +N (비율, C-144). 적 데이터의 reward_exp는 Lv1 기준
@export var enemy_exp_per_level: float = 0.1

@export_group("피 보상 (C-050, resources.md 2-1)")
## 적 1명당 피 = 분류 × 영지 단계 (1 · 2 · 3). 분류: 적 faction → beast · human(도적 · 제국 · 사냥꾼) · church. undead는 0
@export var blood_by_kind: Dictionary = {"beast": [1, 1, 2], "human": [2, 3, 4], "church": [3, 4, 6]}
## 보스 (단계별) · 정예는 분류 값 × N (C-004 임시)
@export var blood_boss: PackedInt32Array = PackedInt32Array([30, 50, 60])
@export var blood_elite_mult: int = 3

@export_group("적 AI")

@export_group("자동 (C-051 3-3 · 4-2)")

@export_group("제압")

@export_group("교단의 진격 · 방어 시설 (C-057)")
## 나무 울타리: 웨이브마다 앞줄 적이 처음 이만큼(초) 못 다가옴 · 망루: 웨이브마다 적 하나 (뒷줄 먼저) 최대 HP의 % · 석궁 망대: 적 전원 % · 횃불 기둥: 우리 편 공격 +% (2개까지)
@export var fence_hold: float = 3.0
@export var tower_damage_pct: float = 0.35
@export var crossbow_damage_pct: float = 0.12
@export var torch_attack: float = 0.05
## 방어 시설 레벨마다 더 (C-191, 임시): 울타리 초 · 망루 % · 석궁 망대 % · 횃불 %
@export var fence_hold_lv: float = 1.0
## 경비 서는 모험가 한 명마다 방어 시설 효과 + (C-195)
@export var guard_defense: float = 0.15
@export var tower_damage_lv: float = 0.1
@export var crossbow_damage_lv: float = 0.03
@export var torch_attack_lv: float = 0.02
## 함정: 웨이브마다 앞줄 적 출혈 (값 · 초) · 예비 칸 · 민병이 빈자리에 들어오는 데 걸리는 초
@export var reserve_delay: float = 2.0
@export_group("교단의 진격 (C-051 10장)")
## 웨이브를 다 쓰러뜨리면 다음 웨이브까지 숨 고르기
@export_group("동료 특성 (C-121, 임시)")
## 겁쟁이: HP 이 비율 아래면 스킬 대신 웅크림 · 침착함: 예고 바를 끊는 스킬이 이만큼 (초) 일찍 준비됨 · 흡혈: 준 피해 % 회복 · 급소: 치명타 +
@export var trait_coward_hp: float = 0.3
@export var trait_vampiric_pct: int = 10
@export var trait_vital_crit: float = 0.1
## 피의 맹세: 영주 HP 이 비율 아래면 공격 +
@export var trait_oath_atk: float = 0.3
## 목격자 (C-127, 임시): 본색을 본 👁가 HP n% 이하면 도망 바 (초) · 도망 중 받는 피해 × · 늦추기 카드 도망 바 +초 · 도망 중 제압 HP · 놓치면 의심 +
@export var witness_suspicion: int = 5
## 「영지의 기도」 (C-160, 임시): 영주 HP가 이 비율 아래로 처음 떨어질 때 보호막 (양은 RunPlan.scale_prayer_shield)
@export var prayer_hp: float = 0.3
