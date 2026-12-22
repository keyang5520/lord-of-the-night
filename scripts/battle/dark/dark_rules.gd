class_name DarkRules
extends Resource
## 새 전투 「어둠 속의 손」 규칙 값 (C-186 2장). data/battle/dark_rules.tres에서 조정한다.
## 전부 임시 값 (docs/changes/C-004). 거리는 무대 단위 (900 × 500), 시간은 초.
## 피해 공식 · 적 레벨 · 상태 값은 옛 BattleRules에서 옮겨 온 것 (단계 6에서 BattleRules를 지움).

@export_group("무대와 시간 (2-1)")
@export var stage_width: float = 900.0
@export var stage_height: float = 500.0
## 계산 간격: 이 간격으로만 진행해서 같은 씨앗이면 같은 결과
@export var tick: float = 0.1
## 스킬 대상을 고르는 동안 시간이 흐르는 비율 (화면)
@export var aim_time_scale: float = 0.3
## 걸어 다닐 수 있는 안쪽 여백: 좌우 · 위 · 아래
@export var margin_side: float = 16.0
@export var margin_top: float = 40.0
@export var margin_bottom: float = 16.0
## 시작 자리 흔들림 (± 절반)
@export var spawn_jitter: float = 30.0
## 서로 밀어내는 거리 (두 사람 사이가 이보다 가까우면 밀려남)
@export var body_gap: float = 24.0

@export_group("빛과 어둠 (2-2)")
@export var campfire_radius: float = 150.0
@export var torch_radius: float = 95.0
## 꽂힌 횃불 (추적자가 던짐): 반지름 · 남는 초 · 떨어지는 데 걸리는 초 · 던지기 재사용
@export var flare_radius: float = 75.0
@export var flare_seconds: float = 10.0
@export var flare_delay: float = 0.7
@export var flare_cooldown: float = 4.0
## 연기 · 밤안개 (어둠 구역, 빛을 이김): 반지름 · 초
@export var smoke_radius: float = 90.0
@export var smoke_seconds: float = 8.0
## 불지기가 꺼진 모닥불을 다시 지피는 데 걸리는 초 (불지기가 없으면 다시 안 켜짐)
@export var keeper_relight_seconds: float = 8.0

@export_group("영주: 지닌 피 · 낚아채기 (2-3)")
@export var blood_max: int = 10
@export var snatch_cooldown: float = 3.0
## 낚아채기 피해 = 영주 공격력 × N (방어 무시)
@export var snatch_power: float = 2.0
## 클릭 반지름 (화면이 이 안의 가장 가까운 적을 고름)
@export var snatch_click_radius: float = 26.0
## 어둠 속에서 맞히면 + · 그 타격으로 쓰러뜨리면 (합쳐서) +
@export var snatch_gain: int = 1
@export var snatch_kill_gain: int = 2
## 불빛 안에서 낚아채는 값 (모자라면 못 씀)
@export var lit_cost: int = 2
## 갈증 보너스: 지닌 피가 이하이면 낚아채기 피해 +. 더 낮은 단계가 우선
@export var thirst_blood_1: int = 3
@export var thirst_bonus_1: float = 0.1
@export var thirst_blood_2: int = 1
@export var thirst_bonus_2: float = 0.2
## 스킬을 안 낀 채 들어왔을 때의 시작 스킬 (3-1 「시작 2」)
@export var start_skills: PackedStringArray = PackedStringArray(["dh_veil", "dh_bless"])

@export_group("영주 스킬 효과 (3-1. 지닌 피 값 · 재사용은 skills.csv)")
## 박쥐 장막: 든 횃불이 꺼져 있는 초 (모닥불은 불지기 규칙)
@export var veil_seconds: float = 6.0
## 속삭임: 걸어 나오는 초 · 걸음 배율
@export var whisper_seconds: float = 4.0
@export var whisper_speed_mult: float = 1.2
## 피의 가호: 동료 전원 HP + · 초 · 그동안 공격 간격 −비율
@export var bless_heal: int = 60
@export var bless_seconds: float = 5.0
@export var bless_interval_cut: float = 0.3

@export_group("동료 · 적의 걸음과 사거리 (2-4. 유닛 데이터의 speed · range가 0일 때)")
@export var ally_speed_melee: float = 60.0
@export var ally_speed_ranged: float = 50.0
@export var enemy_speed_melee: float = 80.0
@export var enemy_speed_ranged: float = 60.0
@export var range_melee: float = 30.0
@export var range_ranged: float = 220.0

@export_group("적 역할 (2-5)")
## 시작 (먼저 공격, 2-8): 적이 이 초 동안 동료를 못 알아챔 (맞으면 그 적은 바로 알아챔)
@export var unnoticed_seconds: float = 5.0
## 빛잡이: 따라다니는 싸움꾼 뒤 거리
@export var torch_follow_distance: float = 40.0
## 불지기: 제 빛의 가장자리에서 이만큼 안쪽까지만 움직임
@export var keeper_margin: float = 40.0
## 대장: 싸울 부하가 이 수 이하로 남거나 · 동료가 이 거리 안에 오거나 · 맞으면 나옴
@export var boss_minions_left: int = 1
@export var boss_engage_distance: float = 150.0
## 추적자: 들어오는 시각 · 걸음
@export var tracker_enter_time: float = 8.0
@export var tracker_speed: float = 70.0

@export_group("목격자 (2-6)")
## 굳음 초 → 걸음 배율로 달아남 · 달아나는 중 받는 피해 × · 빠져나가면 의심 + (한 전투 최대)
@export var witness_freeze: float = 0.7
@export var flee_speed_mult: float = 0.8
@export var flee_damage_mult: float = 1.5
@export var witness_suspicion: int = 5
@export var witness_suspicion_max: int = 15
## 짐승은 목격 대신 울음: 불빛 안에서 낚아챈 자리의 이 거리 안에 짐승이 있으면 짐승 무리 공격 +% · 초
@export var howl_radius: float = 120.0
@export var howl_attack: int = 15
@export var howl_seconds: float = 6.0

@export_group("피해와 상태 (2-7, 옛 BattleRules에서)")
@export var min_damage_ratio: float = 0.2
@export var damage_variance: float = 0.1
@export var crit_chance: float = 0.05
@export var crit_multiplier: float = 1.5
@export var weakness_multiplier: float = 1.5
## 적 배율 (9장: 새 전투에서 다시 맞춤. HP ×1.2 · 피해 ×1.0에서 시작)
@export var enemy_hp_mult: float = 1.2
@export var enemy_damage_mult: float = 1.0
@export var enemy_hp_per_level: float = 0.15
@export var enemy_atk_per_level: float = 0.10
@export var enemy_exp_per_level: float = 0.1
## 출혈: N초마다 최대 HP의 비율 (방어력 무시) · 약화: 공격력 ×
@export var bleed_hp_ratio: float = 0.03
@export var bleed_interval: float = 3.0
@export var weaken_attack_multiplier: float = 0.75

@export_group("끝 · 새벽빛 (2-9 · 2-10)")
## 전투 N초부터 초당 M으로 번짐. 밤 시계 04:00 뒤 · 05:00 뒤면 더 일찍 (단계 2에서 밤 시계를 받음)
@export var dawn_from: float = 45.0
@export var dawn_speed: float = 12.0
@export var dawn_from_4: float = 30.0
@export var dawn_from_5: float = 15.0


## 새벽빛이 번지기 시작하는 전투 시각. night_hour = 밤 시계 (자정 뒤 시각, 4.5 = 04:30. 모르면 음수)
func dawn_from_at(night_hour: float) -> float:
	if night_hour >= 5.0 and night_hour < 12.0:
		return dawn_from_5
	if night_hour >= 4.0 and night_hour < 12.0:
		return dawn_from_4
	return dawn_from

## 빛에 밀려남 (철수): 밤 시간 +분
@export var retreat_minutes: int = 60
## 뒤탈 없는 사냥 (빠져나간 적 0 · 쓰러진 동료 0으로 승리): 그 전투 피 보상 +비율
@export var clean_blood_bonus: float = 0.2

@export_group("영주 AI 「조심스러운 손」 (2-11)")
## AI가 손을 쓸지 보는 간격 (초)
@export var ai_interval: float = 0.3
## 동료 HP 합이 이 비율 아래면 피의 가호
@export var ai_bless_hp_ratio: float = 0.4
## 「지닌 피가 넉넉하면」: 박쥐 장막 · 속삭임을 쓰고도 이만큼은 남을 때만
@export var ai_spare_blood: int = 0


## 갈증 보너스 (낚아채기 피해 +비율)
func thirst_bonus(blood: int) -> float:
	if blood <= thirst_blood_2:
		return thirst_bonus_2
	if blood <= thirst_blood_1:
		return thirst_bonus_1
	return 0.0
