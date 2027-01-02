class_name BaronRules
extends Resource
## 새 이야기의 남작 사건 값 (C-260, 7 ~ 12일). data/run/baron_rules.tres에서 조정한다. 전부 임시 값 (C-004).

const PATH: String = "res://data/run/baron_rules.tres"


static func kept() -> BaronRules:
	return load(PATH)


@export_group("7일 저녁 (남작 방문)")
## 남작에게 되물었을 때 (「남작님은 어디 계셨나요?」) · 모른다고 답했을 때 오르는 의심
@export var ask_suspicion: int = 6
@export var odd_suspicion: int = 4
## 되물은 뒤 8일 선발대의 HP 배율 (모른 척했으면 물결마다 하나 빠짐, ErrandEffects.drops) (임시)
@export var asked_vanguard_hp: float = 0.85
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

@export_group("검문소 대장 (4일부터)")
## 경계 종 장치가 붙은 만큼 낮춘 배율 [HP, 공격력]
@export var captain_site: String = "e_t5"
@export var captain_mult: Array[float] = [0.21, 0.98]

@export_group("8일 선발대")
## 웨이브마다 들어오는 순서대로 (모자라면 앞에서부터 셈)
@export var vanguard_waves: PackedStringArray = ["road_patrol|bandit_raider|road_patrol|road_patrol", "bandit_raider|crossbowman|bandit_raider|road_patrol"]
@export var vanguard_size: int = 3
@export var vanguard_least: int = 2
@export var vanguard_level: int = 4
@export var vanguard_mult: Array[float] = [0.27, 1.3]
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
@export var varg_mult: Array[float] = [0.135, 0.59]

@export_group("10일 금고 (한 번, 하나만)")
@export var gold_blood_cost: int = 300
@export var gold_blood: int = 30
@export var gold_bribe_cost: int = 350

@export_group("12일 결전")
## 결전은 약한 적이 많이 나오는 싸움: 하나하나는 finale_mult로 약하게. 빠지는 효과는 맨 뒤부터 하나씩 (finale_least는 남김)
@export var finale_battles: PackedStringArray = ["empire_scout|road_patrol|crossbowman|bandit|bandit|bandit_archer|bandit|road_patrol", "powder_bandit|bandit_raider|road_patrol|bandit|powder_bandit|bandit_archer|bandit|bandit", "baron|crossbowman|bandit|road_patrol|bandit"]
@export var finale_least: int = 4
## 성벽 · 안뜰의 경험 · 금화 · 피 배율 (적 수가 는 만큼 하나의 몫을 줄임: 전체는 셋씩 나오던 때와 같게)
@export var finale_loot: float = 0.4
## 남작의 호위: 서 있는 호위가 finale_guard_least 이하면 finale_guard_rest초 뒤 다음 무리가 문으로 들어옴. 남작이 쓰러지면 모두 달아남
@export var finale_guards: PackedStringArray = ["bandit|bandit_archer|bandit", "bandit|road_patrol|bandit"]
@export var finale_guard_least: int = 2
@export var finale_guard_rest: float = 3.0
## 남작 판의 호위 (목격자가 불러온 순찰병도)에게 더 곱하는 [HP, 공격력]
@export var finale_guard_mult: Array[float] = [0.8, 0.55]
@export var finale_stages: PackedStringArray = ["finale_1", "finale_2", "finale_lamp"]
@export var finale_level: int = 8
## 판마다 [HP, 공격력] 배율 (성벽 · 안뜰 · 영주)
@export var finale_mult: Array = [[0.27, 0.78], [0.27, 0.78], [0.155, 0.46]]
## 동료가 셋을 넘을 때 하나마다 더해지는 적 HP · 공격력 (작게: 더 데려온 사람이 손해 보지 않게)
@export var finale_crowd: Array[float] = [0.04, 0.01]
## 파티 평균 레벨이 이 기준에서 1 벗어날 때마다 결전의 HP · 공격력이 이만큼 (비율) 따라감
@export var finale_par: float = 7.25
@export var finale_lean: float = 0.04
## 결전 한 판을 이기고 다음 판까지 되찾는 HP (최대 HP의 비율)
@export var finale_rest: float = 0.25
## 응급 처치를 하는 동료 (엘린) 없이 온 파티가 대신 되찾는 HP: 싸우는 동안 못 고친 몫
@export var finale_rest_alone: float = 0.6
## 하룻밤 용병 (상점): HP · 공격력 = [바탕, 영주 레벨마다]
@export var hired_hp: Array[float] = [30.0, 4.5]
@export var hired_atk: Array[float] = [3.0, 0.65]
## 다음 판을 시작할 때 지닌 피의 최소 (앞 판의 적이 적었어도 스킬로 답할 수 있게)
@export var finale_blood: int = 10
## 2판에서 목격자를 놓치면 3판에 더 오는 적 · 서쪽 늑대와 거래했을 때의 원군
@export var finale_extra: String = "road_patrol"
## 남작군 깃발이 이만큼 걸어왔으면 [첫, 둘째] 전투에 finale_extra가 하나 더. 한 칸도 못 걸었으면 첫 전투에서 하나 빠짐
@export var walk_extra: PackedInt32Array = PackedInt32Array([2, 6])
@export var wolf_ally: String = "were_scout"
## 결전에 온 원군의 [HP, 공격력] 배율 (한 명이 결전을 다 이겨 주지 않게)
@export var ally_mult: Array[float] = [0.4, 0.35]
## 자애의 길 민병이 결전에 올 때
@export var militia_mult: Array[float] = [2.2, 1.4]
