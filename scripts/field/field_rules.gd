class_name FieldRules
extends Resource
## 필드 규칙 수치 (field.md, field-play.md). data/field/rules.tres에서 조정한다.

@export_group("시간")
## 밤 시작·끝 (분, 0시 기준): 18:00 ~ 다음 날 06:00
@export var night_start: int = 18 * 60
@export var night_length: int = 12 * 60
## 한 칸 걸을 때마다 흐르는 시간 (분). 지도 거리 ↔ field-map의 "걸어서 N시간"이 맞게 3분
@export var minutes_per_tile: int = 3
@export var minutes_battle: int = 30
@export var minutes_fled: int = 10
@export var minutes_instant_kill: int = 5
@export var minutes_gather: int = 10
@export var minutes_lost_person: int = 10
## 새벽 경고 (밤 시작부터 분): 04:00, 05:30
@export var warn_minutes: int = 10 * 60
@export var strong_warn_minutes: int = 11 * 60 + 30
## 06:00 이후 게임 10분마다 영주 최대 HP의 10% 햇빛 피해
@export var sun_damage_every: int = 10
@export var sun_damage_pct: int = 10
## 06:00 이후 귀환하면 그날 얻은 자원 손실 비율
@export var dawn_loss_ratio: float = 0.3

@export_group("적")
## 시야 부채꼴: 길이(칸)와 각도 (field-play.md 3-1)
@export var sight_length: int = 4
@export var sight_angle_deg: float = 90.0
## 적이 한 칸 움직이는 데 걸리는 실제 시간 (초). 추격은 영주와 같은 속도
@export var patrol_step_seconds: float = 0.6
@export var chase_step_seconds: float = 0.2
## 놓치면 이 시간 뒤 순찰로 돌아감
@export var lose_sight_seconds: float = 3.0
## 수풀: N칸 걸을 때마다 조우 확률
@export var brush_steps: int = 4
@export var brush_chance: float = 0.15
## 약한 적 즉시 처치: 적 레벨이 파티 평균보다 N 이상 낮으면
@export var instant_kill_level_gap: int = 5

@export_group("영주 능력 (field-play.md 5장)")
## 어둠 걸음: N초 동안 적 시야에 안 걸림, 재사용 대기, 최대 HP N%
@export var dark_walk_seconds: float = 5.0
@export var dark_walk_cooldown: float = 30.0
@export var dark_walk_hp_pct: int = 3
## 박쥐 변신: 밤 시간 +N분
@export var bat_minutes: int = 10
## 피 냄새: 반경 N칸의 숨은 물건·길 잃은 사람을 N초 동안 표시, 밤 시간 +N분
@export var scent_radius: int = 15
@export var scent_seconds: float = 60.0
@export var scent_minutes: int = 5
## 박쥐 탑 순간 이동 (field.md 2장)
@export var tower_minutes: int = 30

@export_group("이동")
## 영주가 한 칸 움직이는 실제 시간 (초) — 화면용
@export var player_step_seconds: float = 0.18
