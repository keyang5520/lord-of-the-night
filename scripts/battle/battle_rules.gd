class_name BattleRules
extends Resource
## 전투 규칙 수치 (docs/systems/battle.md, C-051 실시간). data/battle/rules.tres에서 조정한다.
## 시간 값은 전부 초 (1배속). 임시 값은 C-004.

@export_group("전투 교체 (C-203)")
## 새 전투 「어둠 속의 손」으로 넘긴 전투 종류 (10-3 임시 스위치): test · night · prologue · strong · finale · crusade · counter · day_event.
## 들어 있으면 새 전투, 아니면 옛 전투. 단계 6에서 스위치째 지움
@export var dark_kinds: PackedStringArray = []

@export_group("시간 (C-051 1장)")
## 계산 간격: 이 간격으로만 진행해서 같은 시드면 같은 결과
@export var tick: float = 0.1
## 적 HP 배율 (일반 전투 30~45초 · 보스 90~120초에 맞추는 손잡이)
@export var enemy_hp_mult: float = 2.0
## 적이 주는 피해 배율 (방어력을 뺀 뒤 곱). HP를 늘린 만큼 길어진 전투에서 같은 긴장도를 맞추는 손잡이 (C-004)
@export var enemy_damage_mult: float = 0.5
## 전투 시작 때 박자 시계: 박자의 0 ~ N 무작위 (선제 · 기습당함이 아닐 때)
@export var start_jitter: float = 0.5
## 선제 (기습 성공 · 그림자 걸음): 적은 처음 N초 행동 없음
@export var ambush_enemy_wait: float = 4.0
## 앞줄이 다 쓰러지면 N초 뒤 뒷줄이 걸어 나옴
@export var pull_forward_delay: float = 1.0

@export_group("영주 카드 (C-051 3장)")
## 전투 시작 때 카드 재사용은 이 비율만큼 남은 채 (0.5 = 절반). 「카드가 모두 차 있음」 보너스면 0
@export var card_start_ratio: float = 0.5
## 대상이 필요한 카드: 이 시간 안에 적을 안 고르면 표적 → HP가 가장 적은 적 (화면, 실시간 설정일 때만. 영주 차례 멈춤이면 시간 제한 없음)
@export var card_target_window: float = 0.5
## 아이템끼리 재사용
@export var item_cooldown: float = 5.0
## 영주 차례 멈춤 (C-164) 「기다리기」: 다음 차례가 박자 × N 뒤 · 그때까지 받는 피해 −N (임시 C-004)
@export var wait_beat_ratio: float = 0.5
@export var wait_damage_cut: float = 0.2

@export_group("동료 (C-051 4장)")
## 동료 스킬 대기는 전투 시작 때 이 비율만큼 남은 채 (0.5 = 절반). 마력 발전소 밤 보너스면 대기 0
@export var companion_start_ratio: float = 0.5
## 반격 패시브 (볼크 · 가렛 · 루, 앞줄): 맞으면 바로 기본 공격 1번, 그 뒤 N초는 다시 반격 안 함
@export var counter_jobs: PackedStringArray = ["warrior", "berserker", "beast"]
@export var counter_cooldown: float = 4.0
## 웅크림: 다음 자기 행동까지 받는 피해 ×N
@export var crouch_multiplier: float = 0.5
## 「즉시 행동」(작전 지시)은 같은 동료에게 N초에 한 번만
@export var haste_cooldown: float = 6.0
## 지명 (C-156): 동료 하나의 다음 행동을 고름. 동료 전체가 같이 쓰는 재사용 (초, 임시 C-004)
@export var appoint_cooldown: float = 6.0

@export_group("적 예고 바 (C-051 5장)")
## 무게 2 이상 스킬은 쏘기 전에 예고 바 (보스는 더 김)
@export var cast_min_weight: int = 2
@export var cast_seconds: float = 2.0
@export var cast_seconds_boss: float = 2.5
## 보스는 예고가 끊기지 않고 대신 예고 바 +N초
@export var boss_cast_interrupt_extra: float = 2.0
## 「도망칠 셈이다!」 바 (도적 회계 줄행랑)
@export var flee_bar_seconds: float = 4.0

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
@export var thirst_gauge_ratio: float = 2.2
@export var thirst_drain_slash_mult: float = 2.0
@export var thirst_surge_ratio: float = 0.2
@export var true_form_seconds: float = 8.0
@export var true_form_cost_mult: int = 2
@export var true_form_cards: PackedStringArray = PackedStringArray(["tf_rend", "tf_swarm", "tf_howl", "tf_feast"])
## 영주가 어떤 공격으로든 적을 쓰러뜨리면 최대 HP의 N% 회복 (소수점 버림)
@export var lord_kill_heal_pct: int = 5
## 영주 카드 재사용 감소 상한 (브로치 · 밤의 귀족 · 12레벨 −10%씩, C-051 6장)
@export var card_cooldown_cut_max: float = 0.3
## 칙령 (C-055, C-004 임시): 칙령 재사용 감소 상한 (장비 상한과 따로 곱함) · 피 태그 6장 재사용 −25% · 갈증 +10%p
@export var edict_cooldown_cut_max: float = 0.5
@export var edict_blood6_cooldown_cut: float = 0.25
@export var edict_blood6_thirst: float = 0.1

@export_group("상태이상 (C-051 6장)")
## 출혈: N초마다 최대 HP의 비율 (방어력 무시)
@export var bleed_hp_ratio: float = 0.03
@export var bleed_interval: float = 3.0
## 재생: N초마다
@export var regen_interval: float = 3.0
@export var weaken_attack_multiplier: float = 0.75
## 보스는 기절 대신 다음 행동 +N초
@export var boss_stun_delay: float = 2.0
## 회피는 최대 N초 남음
@export var evade_seconds: float = 10.0
## 은 무기 든 영주 등 「6초마다」 효과
@export var periodic_seconds: float = 6.0

@export_group("장기전 압박 (C-051 6장)")
## N초부터 M초마다 밤 시간 +10분 (동이 터온다)
@export var dawn_from: float = 45.0
@export var dawn_interval: float = 15.0
@export var dawn_minutes: int = 10
## N초부터 M초마다 적 공격력 +15% 누적 (광폭화). 고유 광폭화가 있는 전투(보스)는 대신 그걸 쓴다
@export var enrage_from: float = 70.0
@export var enrage_interval: float = 10.0
@export var enrage_atk_step: float = 0.15

@export_group("경험치 (progression.md 1장)")
## 다음 레벨까지 필요 경험치 = 현재 레벨 × N
@export var exp_per_level: int = 150
@export var max_level: int = 8  # C-122: 1막 최대 레벨 (영주 · 동료)
## 쓰러진 동료가 받는 경험치 비율
@export var exp_downed_ratio: float = 0.5
## 광폭화 시간 이후에 이기면 경험치 감소
@export var exp_long_fight_ratio: float = 0.8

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
## 인간형 적은 HP가 이 비율 이하면 한 번씩 웅크림
@export var ai_defend_hp_ratio: float = 0.3
## 회복 스킬은 HP가 이 비율 미만인 아군이 있을 때만
@export var ai_heal_hp_ratio: float = 0.5

@export_group("자동 (C-051 3-3 · 4-2)")
## 성향 「보호」 동료는 HP가 이 비율 이하면 한 번씩 웅크림
@export var protect_defend_hp_ratio: float = 0.4
## [자동] 영주 「갈증 유지」: 이 위면 센 카드, 사이면 흡혈, 아래면 HP 카드 안 씀
@export var lord_auto_high_ratio: float = 0.7
@export var lord_auto_low_ratio: float = 0.5

@export_group("제압")
@export var subdue_hp_ratio: float = 0.2

@export_group("교단의 진격 · 방어 시설 (C-057)")
## 나무 울타리: 웨이브마다 앞줄 적이 처음 이만큼(초) 못 다가옴 · 망루: 웨이브마다 적 하나 (뒷줄 먼저) 최대 HP의 % · 석궁 망대: 적 전원 % · 횃불 기둥: 우리 편 공격 +% (2개까지)
@export var fence_hold: float = 3.0
@export var tower_damage_pct: float = 0.35
@export var crossbow_damage_pct: float = 0.12
@export var torch_attack: float = 0.05
@export var torch_max: int = 2
## 방어 시설 레벨마다 더 (C-191, 임시): 울타리 초 · 망루 % · 석궁 망대 % · 횃불 %
@export var fence_hold_lv: float = 1.0
## 경비 서는 모험가 한 명마다 방어 시설 효과 + (C-195)
@export var guard_defense: float = 0.15
@export var tower_damage_lv: float = 0.1
@export var crossbow_damage_lv: float = 0.03
@export var torch_attack_lv: float = 0.02
## 함정: 웨이브마다 앞줄 적 출혈 (값 · 초) · 예비 칸 · 민병이 빈자리에 들어오는 데 걸리는 초
@export var trap_bleed: int = 6
@export var trap_seconds: float = 10.0
@export var reserve_delay: float = 2.0
@export_group("교단의 진격 (C-051 10장)")
## 웨이브를 다 쓰러뜨리면 다음 웨이브까지 숨 고르기
@export var wave_break: float = 5.0
@export_group("동료 특성 (C-121, 임시)")
## 겁쟁이: HP 이 비율 아래면 스킬 대신 웅크림 · 침착함: 예고 바를 끊는 스킬이 이만큼 (초) 일찍 준비됨 · 흡혈: 준 피해 % 회복 · 급소: 치명타 +
@export var trait_coward_hp: float = 0.3
@export var trait_calm_sec: float = 1.0
@export var trait_vampiric_pct: int = 10
@export var trait_vital_crit: float = 0.1
## 피의 맹세: 영주 HP 이 비율 아래면 공격 +
@export var trait_oath_hp: float = 0.5
@export var trait_oath_atk: float = 0.3
## 영주 카드 (C-125, 임시): 매혹 정예 성공 확률 · 같은 적 매혹 내성 (초) · 송곳니 「목을 문다」 흡혈 + (%p)
@export var charm_elite_chance: float = 0.5
@export var charm_resist_seconds: float = 15.0
@export var execute_drain_bonus: int = 50
## 목격자 (C-127, 임시): 본색을 본 👁가 HP n% 이하면 도망 바 (초) · 도망 중 받는 피해 × · 늦추기 카드 도망 바 +초 · 도망 중 제압 HP · 놓치면 의심 +
@export var witness_flee_hp: float = 0.5
@export var witness_flee_seconds: float = 6.0
@export var witness_flee_damage: float = 1.5
@export var witness_slow_seconds: float = 2.0
@export var witness_subdue_hp: float = 0.3
@export var witness_suspicion: int = 5
## 「영지의 기도」 (C-160, 임시): 영주 HP가 이 비율 아래로 처음 떨어질 때 보호막 (양은 RunPlan.scale_prayer_shield)
@export var prayer_hp: float = 0.3
@export_group("사냥 접근 (C-165, 임시)")
## 거리 (0이면 몰래 물기 · 선제) · 다가가기 들킴 바 오름 (% 무작위) · 👁 목격자 전투면 오름 + · 숨기 − · 숨기 연속 최대
@export var stalk_distance: int = 3
@export var stalk_rise_min: int = 15
@export var stalk_rise_max: int = 35
@export var stalk_witness_rise: int = 10
@export var stalk_hide: int = 15
@export var stalk_hide_streak: int = 2
## N번째 차례부터 차례가 시작될 때마다 들킴 바 + (오래 서성이면 들킴)
@export var stalk_linger_from: int = 4
@export var stalk_linger: int = 10
## 들킴 바 시작: 정예가 섞인 무리 · 이 밤 그 영지에서 목격자를 놓친 적이 있으면 +
@export var stalk_elite_start: int = 30
@export var stalk_escaped_start: int = 20
## 몰래 물기 흡혈: 영주 최대 HP 회복 비율 · 적이 1명뿐이면 그 적 HP 비율 + 기절 초 · 들켰을 때 목격자 도망 바가 찬 비율
@export var stalk_bite_heal: float = 0.1
@export var stalk_single_hp: float = 0.5
@export var stalk_single_stun: float = 2.5
@export var stalk_exposed_flee: float = 0.5
