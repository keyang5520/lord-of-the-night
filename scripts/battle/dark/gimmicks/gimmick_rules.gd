class_name GimmickRules
extends Resource
## 강한 몹마다 하나씩 있는 장치의 값 (C-260 4 · 5장). data/battle/gimmick_rules.tres에서 조정한다. 전부 임시 값 (C-004).
## 거리는 무대 단위 (900 × 500), 시간은 초.

@export_group("경계 종 (검문소 대장)")
## 처음 종을 치러 가기까지 · 그 뒤 간격 · 끊겼을 때 다시 가기까지
@export var bell_first: float = 5.0
@export var bell_every: float = 13.0
@export var bell_broken_off: float = 9.0
## 종까지 걷는 빠르기 배율 · 종을 치는 데 걸리는 초 · 부를 수 있는 순찰병 수
@export var bell_walk: float = 0.9
@export var bell_ring: float = 0.8
@export var bell_most: int = 3
## 부른 순찰병의 HP (처음부터 있던 순찰병의 몇 배)
@export var bell_hp: float = 0.6
@export var bell_reach: float = 14.0

@export_group("금화 던지기 (금니 바르그)")
@export var coin_first: float = 5.0
@export var coin_every: float = 13.0
## 금화 표식이 붙어 있는 초
@export var coin_seconds: float = 8.0
## 돈이 떨어진 뒤 바르그의 걸음 · 공격 박자 배율
@export var coin_rage_speed: float = 1.7
@export var coin_rage_beat: float = 0.7

@export_group("성문 등 (베르톨트 케일)")
## 등이 비추는 반지름: 칸 수 0 ~ 5
@export var lamp_radius: PackedFloat32Array = [0.0, 130.0, 220.0, 320.0, 430.0, 560.0]
## 등이 흔들리는 조건: 남은 칸 · 남작 HP 비율
@export var lamp_shake_steps: int = 2
@export var lamp_shake_hp: float = 0.25
## 부탁을 들어 준 동료 (10일): 이름을 부른 뒤 받는 피해 배율
@export var lamp_bond_guard: float = 0.35
## 성문 밖에서 목소리가 들리는 남작의 HP 비율
@export var lamp_voices: PackedFloat32Array = [0.75, 0.5, 0.25]
## 등을 빼앗긴 뒤 굳는 초 · 받는 피해 배율
@export var lamp_taken_freeze: float = 3.0
@export var lamp_taken_mult: float = 1.5
## 약속과 약속 사이 · 남작이 되받아 큰 기술을 모으기까지의 초
@export var lamp_call_gap: float = 5.5
@export var lamp_answer: float = 1.2
## 등을 빼앗긴 뒤: 등 기름을 던지는 간격 · 날아오는 초 · 불의 반지름 · 타는 초 · 맞은 동료가 잃는 최대 HP · 남작의 걸음
@export var oil_every: float = 6.5
@export var oil_warn: float = 1.5
@export var oil_radius: float = 95.0
@export var oil_seconds: float = 7.0
@export var oil_hurt: float = 0.14
@export var oil_speed: float = 1.35

@export_group("기도 (은도끼 수도사단장)")
@export var pray_first: float = 4.0
@export var pray_every: float = 11.0
@export var pray_seconds: float = 6.0
## HP 절반부터 도끼를 던지는 간격 (꽂힌 도끼는 꽂힌 횃불과 같은 빛)
@export var axe_every: float = 8.0

@export_group("돌 껍질 (광산 골렘)")
## 껍질이 닫혔을 때 · 등이 열렸을 때 받는 피해 배율 · 큰 기술 뒤 열려 있는 초
@export var shell_shut: float = 0.5
@export var shell_open: float = 2.0
@export var shell_seconds: float = 4.0
## HP 절반부터: 계속 열린 등에서 새는 불빛
@export var shell_leak: float = 110.0
@export var shell_leak_mult: float = 1.2

@export_group("옮겨 다니는 달빛 (달의 늑대)")
@export var beam_radius: float = 95.0
@export var beam_every: float = 8.0
@export var beam_every_half: float = 4.5
## 달빛 안의 늑대가 1초마다 되찾는 HP 비율
@export var beam_heal: float = 0.02
## 달빛 안에서 낚아채면 끌려 나오는 거리
@export var beam_pull: float = 170.0

@export_group("다시 일어나는 뼈 (뼈 수도원장)")
@export var bone_seconds: float = 6.0
@export var bone_hp: float = 0.5
## 수도원장이 한 번 일어날 때의 HP 비율
@export var bone_boss_hp: float = 0.3

@export_group("방패 줄 (국경 사령관)")
@export var wall_reach: float = 130.0
@export var wall_mult: float = 0.25
## HP 절반부터: 돌진하는 간격 · 걸음 배율 · 이어지는 초
@export var charge_every: float = 7.0
@export var charge_speed: float = 3.2
@export var charge_seconds: float = 1.6

@export_group("다시 켜는 초 (촛불지기, C-324)")
## 꺼진 초를 하나씩 다시 켜는 간격 · 들고 다니는 초의 반지름 · 자동 손이 드러남을 감수하는 영주 HP
@export var candle_every: float = 15.0
@export var candle_held: float = 110.0
## 끄고 들어온 초 하나마다 촛불지기의 공격력 +
@export var candle_anger: float = 0.1
@export var candle_ai_hp: float = 0.45

@export_group("등 훔치기 (2막 시험판)")
## 등이 걸린 자리 · 출구 x · 걸려 있을 때와 들었을 때의 빛 반지름
@export var lantern_home: Vector2 = Vector2(720, 250)
@export var lantern_exit: float = 60.0
@export var lantern_home_light: float = 120.0
@export var lantern_light: float = 90.0
## 떼는 초 · 바닥의 등을 다시 드는 초 · 걷는 빠르기 · 적이 없을 때의 빠르기
@export var lantern_pull: float = 2.0
@export var lantern_grip: float = 0.5
@export var lantern_walk: float = 40.0
@export var lantern_fast: float = 130.0
## 등빛 속 영주가 맞는 피해 배율
@export var lantern_hit: float = 1.6
## 내려놓은 등을 적이 주우러 오기까지 · 줍는 초 · 들고 가는 걸음 배율
@export var lantern_wait: float = 3.0
@export var lantern_lift: float = 1.0
@export var lantern_foe_walk: float = 0.7
## 자동 손: 영주 HP가 이 아래면 등을 놓고 싸움 · 새벽까지 이만큼 남으면 덜 잡았어도 나감
@export var lantern_ai_hp: float = 0.35
@export var lantern_ai_late: float = 35.0
## 등을 안 들고 미적대면 순찰이 하나씩 더 오는 간격 · 수 · HP (처음 적의 몇 배)
@export var lantern_patrol: float = 16.0
@export var lantern_patrol_most: int = 2
@export var lantern_patrol_hp: float = 0.7

@export_group("냄새 (은갈기 아스트라, 2막 시험판)")
## 처음 맡기까지 · 그 뒤 간격 (HP 절반부터) · 맡고 덮치기까지의 초 · 덮치는 반지름
@export var scent_first: float = 5.0
@export var scent_every: float = 7.0
@export var scent_every_half: float = 5.0
@export var scent_seconds: float = 2.0
@export var scent_radius: float = 80.0
## 영주가 맞는 배율 · 냄새가 묻은 제 편이 맞는 배율 (아스트라 공격력 ×) · 헛쳐 등을 보이는 초와 그동안 받는 피해 · HP 절반의 구름 폭
@export var scent_hit: float = 5.0
## 물렸을 때 빼앗기는 지닌 피
@export var scent_blood: int = 4
@export var scent_prey: float = 3.0
@export var scent_open: float = 1.5
@export var scent_open_mult: float = 1.8
@export var scent_cloud: float = 0.65
## 곁에 부하가 없으면 무리를 부르기까지의 초 · 부를 수 있는 수 · 부른 늑대의 HP (처음 부하의 몇 배)
@export var scent_call: float = 6.0
@export var scent_call_most: int = 4
@export var scent_call_hp: float = 0.6

@export_group("종소리 (등 훔치기 ② · 수도원장 오도, 2막 시험판)")
## 첫 종까지 · 종과 종 사이 · 촛불이 꺼져 있는 초 · 꺼진 동안 걷는 빠르기 · 던진 적이 종을 치는 거리
@export var toll_first: float = 6.0
@export var toll_every: float = 12.0
@export var toll_dark: float = 3.5
@export var toll_walk: float = 80.0
@export var toll_bell_reach: float = 90.0
## 불이 돌아온 직후 오도가 눈이 부셔 되받아치지 못하는 초
@export var toll_blink: float = 2.0
## 기둥 그늘의 자리 · 반지름
@export var toll_pillars: PackedVector2Array = [Vector2(500, 250), Vector2(300, 250), Vector2(150, 250)]
@export var toll_shade: float = 42.0

@export_group("등 지키기 (북쪽 · 은빛 행렬, 2막 시험판)")
## 등의 자리 · 빛 반지름 (북쪽 · 갓을 씌운 내 등 · 떼는 끝) · 떼는 초 · 줍는 초 · 제자리로 돌아가기까지의 초 · 들고 걷는 배율 · 둘째 웨이브 수
@export var keep_home: Vector2 = Vector2(470, 250)
@export var keep_light: float = 130.0
@export var keep_shade: float = 90.0
@export var keep_dim: float = 18.0
@export var keep_pull: float = 6.0
@export var keep_lift: float = 2.0
@export var keep_calm: float = 3.0
@export var keep_walk: float = 0.7
@export var keep_second: int = 3

@export_group("용광로 문 (강철수염 브론, 2막 시험판)")
## 첫 문까지 · 간격 · 열려 있는 초 · 부하를 낚아챌 때마다 늦춰지는 초 · 던진 적이 닫는 거리 · HP 절반: 든 문이 비추는 앞쪽 거리
@export var door_first: float = 7.0
@export var door_every: float = 14.0
@export var door_open: float = 5.0
@export var door_delay: float = 2.5
@export var door_reach: float = 120.0
@export var door_front: float = 120.0
## 문이 닫힌 동안 늦출 수 있는 횟수 · HP 절반: 든 문의 빛 반지름 (front보다 커서 브론도 그 빛 안) · 문을 놓치게 하는 낚아채기 수 · 던진 적이 닿는 거리 · 놓친 초 · 그동안 받는 피해
@export var door_delay_most: int = 2
@export var door_held: float = 150.0
@export var door_knocks: int = 2
## 앞 절반에 혼자 남은 브론이 부하 둘을 부르기까지의 초 · 그 HP 배율
@export var door_call: float = 4.0
@export var door_call_hp: float = 0.6
@export var door_hit: float = 60.0
@export var door_down: float = 6.0
@export var door_down_mult: float = 1.4

@export_group("거울의 방 · 백야등 (백야 요새, 2막 시험판)")
## 빛 웅덩이의 반지름 · 도는 빠르기 · 동맹이 오는 간격 · 적이 휘청이는 초
@export var mirror_pool: float = 100.0
@export var mirror_speed: float = 0.35
@export var mirror_help: float = 15.0
@export var mirror_stun: float = 3.0
## 큰 거울의 빛이 영주를 쫓는 빠르기 · 이만큼 비치면 · 잃는 최대 HP 비율
@export var mirror_chase: float = 50.0
@export var mirror_burn: float = 3.0
@export var mirror_hurt: float = 0.06
## 요새의 빛 (0 ~ 3, 보통 1)이 한 칸 오를 때마다: 큰 거울이 쫓는 빠르기 + · 경보가 빨라지는 초 · 백야등의 틈이 짧아지는 초
@export var light_chase: float = 0.25
@export var light_alarm: float = 6.0
@export var light_window: float = 1.0
## 성문의 경보 (요새 첫 판): 울리기까지의 초 · 울리면 오는 적의 HP 배율
@export var alarm_seconds: float = 42.0
@export var alarm_hp: float = 0.6
## 종 줄을 붙잡으면 늦춰지는 초 · 붙잡을 수 있는 횟수 · 불빛 속에서 들킬 때마다 빨라지는 초 (모두 임시)
@export var alarm_hold: float = 8.0
@export var alarm_hold_most: int = 2
@export var alarm_seen: float = 4.0
## 은빛 행렬: 떼는 데 걸리는 배율 (북쪽의 몇 배) · 사제가 노래하는 동안의 빠르기
@export var raid_slow: float = 1.5
@export var raid_song: float = 2.2
## 백야등: 칸마다의 반지름 · 이름과 이름 사이 · 한 칸일 때 받는 피해
@export var white_radius: PackedFloat32Array = [0.0, 70.0, 180.0, 320.0, 500.0]
@export var white_gap: float = 4.0
@export var white_weak: float = 1.6
## 어두워진 등을 이졸데가 다시 치켜들기까지의 초 (HP 절반부터) · 치켜든 뒤의 칸
@export var white_window: float = 7.0
@export var white_window_half: float = 5.5
@export var white_back: int = 3
## 이졸데의 단계가 바뀌는 HP 비율 · 그때 들어오는 기사들의 수 · HP 배율 (처음 부하의)
@export var white_stages: PackedFloat32Array = [0.667, 0.334]
@export var white_guards: PackedInt32Array = [1, 2]
@export var white_guard_hp: float = 0.45
