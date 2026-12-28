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
