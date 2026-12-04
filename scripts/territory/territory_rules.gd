class_name TerritoryRules
extends Resource
## 영지 규칙 수치 (territory.md, resources.md, buildings.md 7장, companions.md). data/territory/rules.tres에서 조정한다.

@export_group("시작 (임시값, economy.md 1일 주민 14 기준)")
@export var start_residents: int = 14
@export var start_gold: int = 60
@export var start_material: int = 40
@export var start_food: int = 30
@export var start_blood: int = 20
@export var start_happiness: int = 50
@export var start_fear: int = 0

## 시작 재료 (임시값): 볼크가 가진 고철 = 철광석 4 (equipment.md 6장 "1단계는 볼크의 고철로 대체")
@export var start_items: Dictionary = {"iron_ore": 4}

@export_group("땅")
## 개간 비용 (금화)과 얻는 자재 (economy.md: 숲 +3, 바위 +5)
@export var clear_forest_gold: int = 5
@export var clear_rock_gold: int = 10
@export var clear_forest_material: int = 3
@export var clear_rock_material: int = 5
## 바위 개간 때 철광석 1개 확률 (day-play.md 9-3)
@export var clear_rock_ore_chance: float = 0.2
## 우물 (buildings.md 2-2): 행복 +5, 반경 6칸 식당 효율 +10%
@export var well_happiness: int = 5
@export var well_radius: float = 6.0
@export var well_canteen_bonus: float = 0.1
## 철거하면 돌려받는 비율
@export var demolish_refund: float = 0.5

@export_group("주민·식량")
## 일꾼: 주민 N명마다 1명 (day-play.md), 최소 min_workers (0일에 주거지·혈창고 둘을 짓게 2, 2026-12-03)
@export var residents_per_worker: int = 5
@export var min_workers: int = 2
## 하루 식량: 주민 1명당 0.5, 동료 1명당 1 (territory.md 6장, 2026-12-03 밸런스)
@export var food_per_resident: float = 0.5
@export var food_per_companion: float = 1.0
## 행복 50 이상이면 매일 +2명 (주거지 수용량까지), 30 이하면 매일 -2명
@export var migrate_happiness: int = 50
@export var migrate_per_day: int = 2
@export var leave_happiness: int = 30
@export var leave_per_day: int = 2
## 식량 부족: 행복 -10/일, 3일 연속이면 주민 이탈
@export var hunger_happiness: int = 10
@export var hunger_leave_days: int = 3
## 행복 70 이상이면 생산 +10%
@export var happy_bonus_threshold: int = 70
@export var happy_production_bonus: float = 0.1
## 피 상한: 기본 50 + 혈창고당 100
@export var blood_cap_base: int = 50
@export var blood_cap_per_bank: int = 100
## 고기 1 → 식량 3 (귀환 시)
@export var food_per_meat: int = 3

@export_group("업그레이드·채집 (day-play.md 3장)")
## 업그레이드 비용 배율 (건설비 ×): 2레벨 1.5, 3레벨 2.5. 3레벨은 영지 2단계부터
@export var upgrade_cost_mult: Array[float] = [1.5, 2.5]
@export var level3_stage: int = 2
## 생산 건물은 레벨마다 산출 +N (임시값, 문서에 없음)
@export var production_per_level: float = 0.5
## 채집 구역: 일꾼 1명이 하루에 얻는 것 (숲 자재 2, 바위 자재 1 + 철광석 10%, 약초밭 약초 1, 버섯 동굴 버섯 1)
@export var gather_forest_material: int = 2
@export var gather_rock_material: int = 1
@export var gather_rock_ore_chance: float = 0.1
@export var gather_herb: int = 1
@export var gather_mushroom: int = 1
## 공포 N↑이면 버섯 동굴에서 피버섯 (피 +2)
@export var blood_mushroom_fear: int = 60

@export_group("대장간 (equipment.md, buildings.md 7-2)")
## 강화 성공 확률 (+0→+1 … +4→+5), 실패할 때마다 다음 확률 +10%p
@export var enhance_chance: Array[float] = [0.95, 0.85, 0.75, 0.65, 0.55]
@export var enhance_fail_bonus: float = 0.1
@export var enhance_max: int = 5
## 강화 금화 = 현재 강화 × N, 강화석 1
@export var enhance_gold_per_plus: int = 20
## 대장간 효율 120%↑ +5%p, 150%↑ +10%p / 150%↑ 하루 주문 2개·재료 -10%
@export var smithy_bonus_eff: Array[float] = [1.2, 1.5]
@export var smithy_bonus_chance: Array[float] = [0.05, 0.1]
## 속성 부여는 +N부터
@export var element_min_plus: int = 3
## 속성 재료 (equipment.md 5장): 화염 잔불의 핵, 냉기 서리 수정, 은 은 조각, 어둠 피 30
@export var element_costs: Dictionary = {"fire": "ember_core:1", "ice": "frost_crystal:1", "silver": "silver_shard:1", "dark": "blood:30"}
## 볼크 N레벨 이상이 대장간에 있으면 희귀 제작
@export var smithy_rare_level: int = 8

@export_group("배치 효율 (territory.md 4장)")
@export var eff_any_talent: float = 0.2
@export var eff_fit_job: float = 0.5
@export var eff_per_level: float = 0.02
## 영지 적성 (맞는 건물에 배치할 때): S, A, B, C
@export var eff_aptitude: Dictionary = {"S": 0.6, "A": 0.4, "B": 0.2, "C": 0.1}
## 대성공 확률 = 효율 × N (효율 100% → 5%)
@export var critical_per_efficiency: float = 0.05

@export_group("피로 (companions.md 2장)")
@export var fatigue_departure: int = 20
@export var fatigue_battle: int = 10
@export var fatigue_work: int = -10
@export var fatigue_lodging: int = -30
@export var lodging_capacity: int = 6
## 피로 → 영지 효율: 0~29 100%, 30~59 70%, 60~79 40%, 80↑ 배치 불가
@export var fatigue_tired: int = 30
@export var fatigue_exhausted: int = 60
@export var fatigue_no_work: int = 80
