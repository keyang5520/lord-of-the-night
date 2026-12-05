class_name FieldRules
extends Resource
## 필드 규칙 수치 (field.md, field-play.md). data/field/rules.tres에서 조정한다.

@export_group("시간")
## 밤 시작·끝 (분, 0시 기준): 18:00 ~ 다음 날 06:00
@export var night_start: int = 18 * 60
@export var night_length: int = 12 * 60
## 실시간 시계: 실제 1초에 흐르는 게임 분 (day-cycle.md 0장, R-09: 1초 = 1분, 서 있어도 흐름)
@export var minutes_per_second: float = 1.0
## 한 칸 걸을 때마다 더 드는 시간 (분). 2026-12-04 걸음 수 시계는 없앰 → 0 (실시간 시계로)
@export var minutes_per_tile: int = 0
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
## 수풀: N칸 걸을 때마다 조우 확률 (2026-12-04 순찰 적을 없애며 15% → 30%, 평균 약 13칸에 한 번)
@export var brush_steps: int = 4
@export var brush_chance: float = 0.3
## 튜토리얼 밤 (act1-tutorial.md 1일 밤): 이 밤엔 수풀 무리가 파티 수보다 크지 않음 (혼자면 늑대 1, 볼크와 2). 0이면 끔
@export var tutorial_night: int = 1
## 약한 적 즉시 처치: 적 레벨이 파티 평균보다 N 이상 낮으면
@export var instant_kill_level_gap: int = 5

@export_group("영주 능력 (field-play.md 5장)")
## 어둠 걸음: N초 동안 수풀 조우 없음 (2026-12-04, 포켓몬 벌레 퇴치 스프레이 자리), 재사용 대기, 최대 HP N%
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
## 영주가 한 칸 움직이는 실제 시간 (초) — 화면용. 그동안 칸 사이를 미끄러지고, 도착하면 칸이 바뀜 (C-012).
## 대각선은 ×1.41 (거리 √2). 밤 시간은 칸마다 minutes_per_tile 그대로
@export var player_step_seconds: float = 0.18
## 카메라가 보이는 영주 자리를 따라가는 늦음 (초, C-012)
@export var camera_follow_seconds: float = 0.1

@export_group("시체 (C-013)")
## 시체 흡혈: 영주 최대 HP % 회복 (한 시체 1번)
@export var corpse_drain_hp_pct: int = 5
## 시체 끌고 가기: 한 밤 최대 (파티 짐) · 한 구에 밤 시간
@export var corpse_drag_max: int = 3
@export var corpse_drag_minutes: int = 10
