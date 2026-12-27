class_name BaronRules
extends Resource
## 새 이야기의 남작 사건 값 (C-260, 7 ~ 12일). data/run/baron_rules.tres에서 조정한다. 전부 임시 값 (C-004).

@export_group("7일 저녁 (남작 방문)")
## 남작에게 되물었을 때 (「남작님은 어디 계셨나요?」) · 모른다고 답했을 때 오르는 의심
@export var ask_suspicion: int = 6
@export var odd_suspicion: int = 4
## 마차 뒤지기 (C-308): 시간 (초) · 카스가 마부를 재우면 더 받는 시간 · 한 곳을 누르고 있을 시간
@export var cart_seconds: float = 30.0
@export var cart_kas_seconds: float = 10.0
@export var cart_hold_seconds: float = 3.0
## 등불 빛: 1초에 가는 거리 (마차 길이 = 1) · 빛의 폭 · 빛 속에 이만큼 있으면 들킴 (초)
@export var cart_light_speed: float = 0.3
@export var cart_light_width: float = 0.24
@export var cart_catch_seconds: float = 0.35
## 이만큼 들키면 끝 · 한 번 들킬 때 의심
@export var cart_catches: int = 2
@export var cart_suspicion: int = 5
## 일찍 잔 다음 밤 영주 최대 HP +%
@export var sleep_hp_pct: int = 10

@export_group("3 ~ 7일 경험치 (C-284)")
## 새 이야기에서 이 날들 [처음, 끝] 밤의 지도 전투 경험치 × early_exp_mult (8일 선발대 전에 3레벨이 넘게)
@export var early_exp_days: Array[int] = [3, 7]
@export var early_exp_mult: float = 2.0

@export_group("검문소 대장 (4일부터)")
## 경계 종 장치가 붙은 만큼 낮춘 배율 [HP, 공격력]
@export var captain_site: String = "e_t5"
@export var captain_mult: Array[float] = [0.19, 0.66]

@export_group("8일 선발대")
## 웨이브마다 들어오는 순서대로 (모자라면 앞에서부터 셈)
@export var vanguard_waves: PackedStringArray = ["road_patrol|bandit_raider|road_patrol|road_patrol", "bandit_raider|crossbowman|bandit_raider|road_patrol"]
@export var vanguard_size: int = 3
@export var vanguard_least: int = 2
@export var vanguard_level: int = 4
@export var vanguard_mult: Array[float] = [0.2, 0.62]
## 문에 이만큼 닿으면 짐
@export var vanguard_door: int = 2
## 깃발이 선 뒤 걷기 시작하는 새벽까지의 날 수
@export var flag_wait: int = 2
## 막으면 열리는 거점
@export var vanguard_base: String = "e_t7"

@export_group("10일 준비")
@export var prep_day: int = 10
## 준비마다 {site 자리, enemies, level, mult [HP, 공격력]}
@export var preps: Dictionary = {}
## 동료의 부탁: 동료 id → [자리, 적]
@export var bond_spots: Dictionary = {}

@export_group("11일 바르그")
## 바르그가 내려온 새벽에 열리는 거점 · 바르그의 자리
@export var varg_base: String = "e_t14"
@export var varg_site: String = "e_t17"
@export var varg_level: int = 7
@export var varg_mult: Array[float] = [0.13, 0.6]

@export_group("12일 결전")
@export var finale_battles: PackedStringArray = ["empire_scout|road_patrol|crossbowman", "powder_bandit|bandit_raider|road_patrol", "baron|crossbowman"]
@export var finale_stages: PackedStringArray = ["finale_1", "finale_2", "finale_lamp"]
@export var finale_level: int = 8
## 판마다 [HP, 공격력] 배율 (성벽 · 안뜰 · 영주)
@export var finale_mult: Array = [[0.6, 0.72], [0.48, 0.64], [0.17, 0.53]]
## 2판에서 목격자를 놓치면 3판에 더 오는 적 · 서쪽 늑대와 거래했을 때의 원군
@export var finale_extra: String = "road_patrol"
@export var wolf_ally: String = "were_scout"
## 결전에 온 원군의 [HP, 공격력] 배율 (한 명이 결전을 다 이겨 주지 않게)
@export var ally_mult: Array[float] = [0.4, 0.35]
