class_name TerritoryRules
extends Resource
## 영지 규칙 수치 (territory.md, resources.md, buildings.md 7장, companions.md). data/territory/rules.tres에서 조정한다.

## 1막에서 끈 사건인가 (act1_off)
static func act_off(key: String) -> bool:
	return (load("res://data/territory/rules.tres") as TerritoryRules).act1_off.has(key)


@export_group("시작 (영지민 5명, C-022: residents.md 1장, 나머지 임시값)")
## 처음부터 있는 영지민 (2026-12-09: 0 — 1일 아침 갈림길에 떠돌이 start_wanderers명이 옴). 규칙 테스트는 늘림
@export var start_residents: int = 0
## 06:00부터 건축소 앞에 서 있는 첫 건축공 토빈 (C-063 · C-076, residents.tres special의 start 표시). 규칙 테스트는 끌 수 있음
@export var start_builder: bool = true
## 1일 아침 떠돌이 (residents.tres special 중 start 표시 없는 것 앞에서부터, 늘 같은 사람 · 같은 값). 뒤집힌 카드 3장 → 모두 들어옴. 0이면 예전 1일 면접
@export var start_wanderers: int = 3
## C-076: [혼자 하기]일 때 1일 떠돌이가 늦어도 이 시각에 갈림길에 옴 (06:00부터 분, 240 = 10:00. 첫 건물 완공이 먼저면 그때). [안내 받기]는 벌목장을 놓는 순간
@export var wanderers_minute: int = 240
## 1일 14:00 늦게 도착한 지원자 (C-027). 2026-12-09: 떠돌이 3명만 → 끔
@export var late_applicant: bool = false
## 금화 40: 1~3일에 쓸 곳이 30뿐이라 감찰 보상 +100이 크게 느껴지게 (C-023)
@export var start_gold: int = 40
## 건설 재료 (C-023): 나무 35 = 1일 필수 세트(첫 결정 + 집 + 급식소)에 딱, 돌 20 = 2일에 채석을 하게
@export var start_wood: int = 35
@export var start_stone: int = 20
@export var start_steel: int = 0
## 시작 피 9 (C-032 · C-064): 해 질 녘 출발 때 영주 식사. 밤에 버는 피는 1/3 (C-321)
@export var start_blood: int = 9

## 시작 재료 아이템
@export var start_items: Dictionary = {}

@export_group("자원 · 생산 (logistics.md, C-059 운반 없는 생산)")
## 영주 집 기본 상한 (C-059 1장): 자원마다. 창고 1채마다 buildings.csv storehouse storage만큼 더함 (레벨 · 채 수).
## 창고가 없어도 이틀 (시작 7 + 벌목 + 땅 치우기 + 첫 밤 짐마차 30 …)은 안 넘치는 만큼 (임시)
@export var cellar_storage: Dictionary = {"wood": 150, "stone": 120, "plank": 40, "brick": 40, "ore": 20, "steel": 20,
	"grain": 60, "flour": 60, "fish": 60, "meat": 60, "fruit": 60, "smoked": 60,
	"beast_sinew": 20, "ledger_scrap": 20, "faded_scripture": 20, "ore_husk": 20, "moon_herb": 20, "shadow_silk": 20, "moon_fang": 20, "soul_ash": 20, "votive_wax": 20, "mana_ore": 20, "rune_stone": 20, "alch_oil": 20, "mana_stone": 20, "arcane_ink": 20, "realm_mark": 20}  # 마법 재료 20 (C-112, 임시)
## 자원 바 묶음 칸 (C-079): 묶음 id → 그 안의 재고 자원 (펼침 목록 줄 순서). 피 · 금화는 칸 하나씩 (펼치지 않음).
## 식량 칸 숫자는 음식 인분 + 과일 (C-067), 목록은 먹을 것 (요리 · 빵 · 과일) + 재료. 새 자원은 여기 한 곳에 넣음 (없으면 「그 밖」)
@export var resource_groups: Dictionary = {"wood": ["wood", "plank"], "stone": ["stone", "brick"], "metal": ["ore", "steel"],
	"food": ["fruit", "grain", "flour", "fish", "meat", "smoked"],
	"magic": ["beast_sinew", "ledger_scrap", "faded_scripture", "ore_husk", "moon_herb", "shadow_silk", "moon_fang", "soul_ash", "votive_wax", "mana_ore", "rune_stone", "alch_oil", "mana_stone", "arcane_ink", "realm_mark"]}
## 재료 길잡이 (C-169): 연구 재료 · 마법 재료 → 주 방향 한 글자 (연구 창 · 재료 툴팁 「빛바랜 경전 (남)」). 가공품 (마석 · 마법 잉크)은 없음. 얻는 칸은 연구 창의 빨간 재료를 누르면 지도에 (C-318)
@export var material_dir: Dictionary = {"beast_sinew": "서", "moon_herb": "서", "shadow_silk": "서", "moon_fang": "서", "ledger_scrap": "동", "alch_oil": "동",
	"faded_scripture": "남", "soul_ash": "남", "votive_wax": "남", "ore_husk": "북", "mana_ore": "북", "rune_stone": "북"}
## 시작 마을 (C-021 · C-059 · C-063): 영주 집(지도의 C 칸) 오른쪽에 다 지어진 채로 놓는 건물 = 건축소만 (창고 없음). 지도에 start_village가 있으면 그쪽 (성벽 지도: 3칸 띄움)
@export var start_village: Array[Dictionary] = [{"id": "carpenter", "x": 7, "y": 2}]  # C-178: 성 6×6 오른쪽 (왼쪽은 포탈)
## 성의 포탈 (C-335, 새 이야기): 영주 집 왼쪽 위 칸에서 잰 자리 (6×6, 건축소의 반대쪽). 처음 화면에 보이면서 2일 식당 (6×6)이 집과 포탈 사이에 들어감
@export var old_gate_at: Vector2i = Vector2i(15, 4)
## 부서진 포탈 고치기 (C-335, 임시): 드는 것 · 건축 ★1 한 명의 분
@export var gate_repair_cost: Dictionary = {"stone": 20}
@export var gate_repair_minutes: int = 180
## 걷기 1칸 = 0.5분 (C-178: 칸이 2배로 잘아져 예전 1칸 = 1분과 같은 빠르기)
@export var walk_minutes: float = 0.5
## 일 없는 영지민의 산책 (C-197): 한 곳에 서 있는 시간 (분, 최소 · 최대) · 걷는 시간 배수 · 근처를 돌 때 거리 (칸)
@export var stroll_wait: PackedInt32Array = [4, 18]
@export var stroll_slow: float = 2.0
@export var stroll_reach: int = 8
## 낮 일이 있는 동료 · 다친 동료의 움직임 (C-290): 한 곳에 서 있는 시간 (분, 최소 · 최대) · 둘레 거리 (칸, 경비는 순찰 갈 건물 문 앞에서) · 다친 사람 걷는 시간 배수
@export var beat_wait: Dictionary = {"guard": [5, 12], "lodge": [5, 12], "hurt": [10, 25]}
@export var beat_reach: Dictionary = {"guard": 2, "lodge": 7, "hurt": 3}
@export var beat_hurt_slow: float = 3.0
## 관리인의 순시 (C-290): 제자리에 서 있는 시간 (분, 최소 · 최대) · 건물 둘레 한 곳을 보는 시간 (분)
@export var inspect_wait: PackedInt32Array = [15, 30]
@export var inspect_look: int = 4
## 노는 건축공이 지을 현장을 다시 보는 간격 (분, C-100). 현장이 생기면 그 순간 알림을 받으므로 이것은 안전장치
@export var builder_recheck_min: int = 1
## 치우기 보상 (C-059 3장 · C-153 다 치운 순간 · C-234 하나마다): 나무 하나 (2×2칸) → 나무 4 · 돌 하나 → 돌 4 (잔해는 지도 ruins의 loot + debris)
@export var clear_yield: Dictionary = {"F": {"wood": 4}, "R": {"stone": 4}}
## 치우기 시간 (C-153 · C-234, 건축 ★1 기준 분): 나무 하나 · 돌 하나 · 잔해 하나마다. ★ 배율 · 효율 · 「부지런한 망치」 적용
@export var clear_minutes: Dictionary = {"F": 60, "R": 90, "ruin": 90}
## 밤 근무 건축공 한 명이 밤새 하는 공사 (C-153, ★1 기준 분, ★ 배율을 곱함)
@export var night_build_minutes: int = 480
## 낮 건축공의 밤 공사 (C-302): 잠드는 시각 뒤로 이만큼 더 (분), 늦어도 late_build_end (06:00부터 분, 1200 = 02:00)까지
@export var late_build_minutes: int = 240
@export var late_build_end: int = 1200
## 생산 건물 (C-059 5장): 칸에 앉은 영지민 한 명이 작업 1번 (분, 효율 100%) → 결과 1개가 바로 자원에
@export var produce_minutes: Dictionary = {"lumber_yard": 45, "quarry": 50, "sawmill": 30, "brick_kiln": 40, "mine": 60, "smelter": 60,
	"farm": 40, "mill": 30, "fishing_hut": 90, "hunting_lodge": 100, "smokehouse": 40, "forager_hut": 60,
	"mana_grinder": 60, "alchemy_lab": 60}  # 마석 연마소 · 연금 공방 (C-112, 임시)
@export var produce_res: Dictionary = {"lumber_yard": "wood", "quarry": "stone", "sawmill": "plank", "brick_kiln": "brick", "mine": "ore", "smelter": "steel",
	"farm": "grain", "mill": "flour", "fishing_hut": "fish", "hunting_lodge": "meat", "smokehouse": "smoked", "forager_hut": "fruit",
	"mana_grinder": "mana_stone", "alchemy_lab": "arcane_ink"}
## 작업 1번에 나오는 양 (없으면 1). 채집꾼 오두막 과일 3 (C-052 · C-059: 반경 · 덤불 없이 건물 안에서)
@export var produce_amount: Dictionary = {}
## 가공: 작업 1번에 드는 원료 (원료는 자원에서 바로, 없으면 쉼). 빵집은 생산 건물이 아님 → 레시피 (C-130)
@export var produce_input: Dictionary = {"sawmill": {"wood": 2}, "brick_kiln": {"stone": 2}, "smelter": {"ore": 2}, "mill": {"grain": 2}, "smokehouse": {"meat": 1},
	"mana_grinder": {"mana_ore": 2}, "alchemy_lab": {"moon_herb": 1, "soul_ash": 1}}
## 게임에서 숨긴 건물 (C-305): 짓기 목록 · 건설 창 · 명인 계약서에 안 나옴 (데이터 · 그림 · 전투 코드는 남음). 되살리려면 여기서 id를 뺌.
## 검은 장막탑 (C-019) · 교리당 (C-099, 1막) · 마력 발전소 (C-170, 1막)
@export var hidden_buildings: PackedStringArray = ["veil_tower", "school", "mana_plant", "artisan_workshop", "quest_board"]
## 저장을 불러올 때 거두고 재료를 돌려주는 건물 (C-330 · C-336). 되살릴 때 여기서도 뺌
@export var removed_buildings: PackedStringArray = ["artisan_workshop", "quest_board"]
## 데이터까지 지운 건물 (망루 · 빗물통 · 나무 울타리 · 석궁 망대 · 관리인 숙소): 옛 저장에 있으면 거두고 든 재료를 전부 돌려줌. id → [처음 짓기, 2레벨, 3레벨]에 들던 재료
@export var deleted_buildings: Dictionary = {
	"fence": [{"wood": 4}, {"plank": 3}, {"plank": 5}],
	"torch_pillar": [{"wood": 3, "stone": 1}, {"plank": 3, "brick": 1}, {"plank": 4, "brick": 2}],
	"watchtower": [{"wood": 6, "stone": 9}, {"plank": 5, "brick": 7}, {"plank": 8, "brick": 12}],
	"crossbow_tower": [{"wood": 8, "stone": 4, "steel": 6}, {"plank": 6, "brick": 3, "steel": 5}, {"plank": 9, "brick": 5, "steel": 9}],
	"barracks_rest": [{"gold": 25, "wood": 12, "stone": 13, "plank": 8, "brick": 9}, {"gold": 44, "wood": 40, "stone": 40, "plank": 15, "brick": 15, "hide": 2, "steel": 2},
		{"gold": 75, "wood": 70, "stone": 70, "plank": 25, "brick": 25, "hide": 4, "silver_shard": 1}],
}
## 가공 주문 (C-077): 정한 수만큼만 만드는 건물 (새로 지으면 0개 = 일 안 함, 「∞ 계속」이면 원료가 있는 한). 나머지 생산 건물은 늘 계속
@export var craft_order: Array[String] = ["sawmill", "brick_kiln", "smelter", "mill", "smokehouse", "mana_grinder", "alchemy_lab"]
## 늘 채워 두는 가공품 (C-303): 영지에 이만큼보다 적으면 만들고 차면 쉼. 여기 든 것을 만드는 가공 건물은 「만들 수」 대신 「채울 수」 (자원마다 숫자 하나, 이 값이 처음 값)
@export var keep_default: Dictionary = {"plank": 30, "brick": 30}
## 만들 수 상한 · Shift + 누르기 한 번에 바뀌는 수
@export var craft_max: int = 99
@export var craft_step_big: int = 5
## 작업 1번마다 덤 (사냥막 가죽 10%)
## 도구 (C-052): 대장간 주문 비용 · 채집 속도 보너스
@export var tool_cost: Dictionary = {"steel": 2, "plank": 1}
@export var tool_gather_bonus: float = 0.5
@export var produce_extra: Dictionary = {"hunting_lodge": ["hide", 0.1]}
## 대성공 (하루 한 번, 효율 × critical_per_efficiency): 건물 → 받는 것 (C-059 5장)
@export var produce_crit: Dictionary = {"lumber_yard": {"wood": 20}, "quarry": {"stone": 10}, "mine": {"ore": 5}, "farm": {"grain": 10}, "hunting_lodge": {"meat": 5, "hide": 3}}
## 빵집 대성공 「갓 구운 빵」: 빵 +n인분 · 영지민 기분 +n (하루)
@export var bakery_crit_bread: int = 6
@export var bakery_crit_mood: int = 2

@export_group("땅")
## 철거하면 돌려받는 비율
@export var demolish_refund: float = 0.5

@export_group("주민·식량")
## 하루 식량: 주민 1명당 0.5, 동료 1명당 1 (territory.md 6장, 2026-12-03 밸런스)
@export var food_per_resident: float = 0.5
## 하루 음식 어림 (임시): 영지민 1인당 인분 — 포만감 하루 약 −56 ÷ 한 끼 약 +25
@export var food_per_head: float = 2.2
## 동료 하루 음식 (C-026: 영지민과 똑같이 = 영지민 평균 약 2.2인분, 걷기 · 포만감은 아직 없음 → 하루 끝에 뺌)
@export var food_per_companion: float = 2.2
## 포로 1명당 하루 식량 (dungeon.md 2장)
@export var food_per_prisoner: float = 0.5
## 식량 부족 3일 연속이면 기분 나쁜 영지민 2명이 떠남 (territory.md 6장)
@export var hunger_leave_days: int = 3
@export var leave_per_day: int = 2

@export_group("영지민 (residents.md, 2026-12-04)")
## 기분 = 기본 50 + 이유들. 15↓가 3일 연속이면 그 영지민이 떠남 (공포 60↑이면 못 떠남)
@export var mood_base: int = 50
@export var leave_mood: int = 15
@export var leave_days: int = 3
## 기분 이유 값 (residents.md 4장 표)
@export var mood_values: Dictionary = {"fed": 5, "glutton_fed": 3, "starving": -15, "hungry": -8, "slept": 3, "tired": -8, "anemia": -5, "severe_anemia": -12,
	"donated": -3, "worship_donated": 3, "castle": -3, "pious_castle": -5,
	"dwarf_table": -8, "dwarf_work": 5, "family_donated": -3, "family_ghoul": -10, "family_executed": -20, "petition_yes": 8, "petition_no": -5,
	"stubborn_no": -10, "dismissed": -2, "praised": 5, "fight": -5, "prisoner_start": -10, "todo": 3,
	"slept_rough": -5, "cold_bread": -3, "diet_ok": 3, "feast": 6, "checkup": 2}
## 기억이 가는 날 수 (사혈 2일, 청원 3일 …)
@export var mood_days: Dictionary = {"donated": 2, "worship_donated": 2, "family_donated": 3, "family_ghoul": 5, "family_executed": 10,
	"petition_yes": 3, "petition_no": 3, "stubborn_no": 3, "dismissed": 2, "praised": 3, "fight": 3, "prisoner_start": 3, "todo": 3,
	"slept_rough": 1, "cold_bread": 1, "diet_ok": 1, "feast": 1, "checkup": 2}
## 긴 근무 (임시): 어제 일한 시간이 이 시간을 넘으면 다음 날 하루 기분 (넘은 것 가운데 가장 큰 줄) · 낮밤 연속 근무
@export var long_work_mood: Dictionary = {12: -3, 14: -6, 16: -10}
@export var long_work_both_mood: int = -10
## 기분·빈혈 → 개인 효율 (residents.md 4·5장): 기분 80↑ +10%, 30↓ −20%, 빈혈 −20%, 부지런함 ±10% (얼어붙은 마을 −10%는 통치 저울, C-157)
@export var mood_high: int = 80
@export var mood_low: int = 30
@export var eff_mood_high: float = 0.1
@export var eff_mood_low: float = -0.2
@export var eff_anemia: float = -0.2
@export var eff_diligent: float = 0.1
## 필요 막대: 배부름 70↑ / 빈혈 50↓ / 심한 빈혈 25↓ (일 못 함)
@export var fed_threshold: int = 70
## 영지민 피로도 (residents.md 7-2, C-020): 0~100, 높을수록 나쁨. 일하면 시간당 +3, 22:00~06:00 잠은 시간당 집마다 회복.
## 30↓ 기분 +3 「잘 잠」 · 50↑ 효율 −20% · 80↑ 일 안 함 (쉬는 중) · 기분 −8 「너무 지침」 · 100 그 자리에서 쓰러짐 (다음 날 오전 일 못 함)
## 도로 위 걷기 배율 (C-052, 팀버본식). 흙길 · 나무길 · 돌길 모두 같음 (C-083)
@export var road_speed: float = 1.5
## 도로 종류 (C-083): 흙길 · 나무길 · 돌길 — 모양만 다르고 걷기 배율은 같음. 칸마다 비용 (지우거나 바꿔 깔면 전부 돌려받음)
@export var road_kinds: Array[String] = ["dirt", "wood", "stone"]
@export var road_kind_names: Dictionary = {"dirt": "흙길", "wood": "나무길", "stone": "돌길"}
@export var road_cost: Dictionary = {"dirt": {}, "wood": {"wood": 1}, "stone": {"stone": 1}}
@export var rest_work_hour: int = 3
@export var rest_good: int = 30
@export var rest_stop: int = 80
## 집 4종 × 3단계 (C-188, 임시 C-004): 건물 id → 단계마다 {name 이름, beds 정원, sleep 잠 회복 (시간당), mood 집 기분, upkeep 유지비 금화/일}.
## 집이 없으면 노숙 (기분 −5 「바닥에서 잠」, 다음 날). 게으름은 잠 회복 −1 더
@export var home_tiers: Dictionary = {
	"hovel": [{"name": "움막", "beds": 1, "sleep": 5, "mood": -3, "upkeep": 0}, {"name": "판자집", "beds": 1, "sleep": 6, "mood": 3, "upkeep": 0}, {"name": "석조 주택", "beds": 1, "sleep": 8, "mood": 7, "upkeep": 1}],
	"house": [{"name": "오두막", "beds": 2, "sleep": 6, "mood": 2, "upkeep": 0}, {"name": "연립 주택", "beds": 2, "sleep": 7, "mood": 5, "upkeep": 1}, {"name": "이층 저택", "beds": 2, "sleep": 9, "mood": 10, "upkeep": 2}],
	"dormitory": [{"name": "여관", "beds": 4, "sleep": 5, "mood": -8, "upkeep": 1}, {"name": "중형 여관", "beds": 6, "sleep": 6, "mood": -6, "upkeep": 2}, {"name": "대형 여관", "beds": 8, "sleep": 7, "mood": -4, "upkeep": 3}],
	"big_house": [{"name": "대저택", "beds": 4, "sleep": 9, "mood": 15, "upkeep": 4}, {"name": "귀족의 관저", "beds": 4, "sleep": 11, "mood": 22, "upkeep": 6}, {"name": "밤의 장원", "beds": 4, "sleep": 12, "mood": 30, "upkeep": 8}],
}
## 짓기 카드에서 견줘 보일 바로 앞 건물 (같은 갈래의 전 단계)
@export var build_before: Dictionary = {"house": "hovel", "dormitory": "house", "big_house": "dormitory"}
## 레벨마다 이름이 바뀌는 다른 건물 (C-190). 값은 buildings.csv (창고 = storage)
@export var level_names: Dictionary = {"storehouse": ["창고", "중형 창고", "대형 창고"],  # C-190 · 나머지 C-191 (장식은 레벨 없음)
	"tax_office": ["장부소", "회계소", "재무관청"],
	"fishing_hut": ["낚시터", "큰 낚시터", "어장"],
	"farm": ["농장", "큰 농장", "대농장"],
	"lumber_yard": ["벌목장", "큰 벌목장", "임업소"],
	"quarry": ["채석장", "큰 채석장", "석재장"],
	"mine": ["광산", "깊은 광산", "대광산"],
	"well": ["우물", "지붕 우물", "맑은 샘"],
	"stable": ["마구간", "큰 마구간", "역마차 마구간"],
	"mill": ["방앗간", "큰 방앗간", "제분소"],
	"smokehouse": ["훈제막", "훈제소", "훈제 공방"],
	"forager_hut": ["채집꾼 오두막", "채집꾼 쉼터", "채집꾼 회관"],
	"bathhouse": ["목욕탕", "큰 목욕탕", "온천탕"],
	"tavern": ["선술집", "주점", "대주점"],
	"sawmill": ["제재소", "큰 제재소", "목재 공장"],
	"brick_kiln": ["벽돌 가마", "쌍둥이 가마", "벽돌 공장"],
	"smelter": ["제련소", "큰 제련소", "제철소"],
	"mana_grinder": ["마석 연마소", "마석 세공소", "마석 공방"],
	"alchemy_lab": ["연금 공방", "큰 연금 공방", "대연금 공방"],
	"shop": ["상점", "잡화점", "상회"],
	"castle_gate": ["바리케이드", "쇠못 바리케이드", "철갑 바리케이드"],
	"blast_furnace": ["드워프식 용광로", "큰 용광로", "대용광로"],
	"artisan_workshop": ["장인의 공방", "명장의 공방", "거장의 공방"],
	"lord_hall": ["영주의 연회장", "큰 연회장", "달빛 연회장"],
	"lord_statue": ["영주의 동상", "은빛 동상", "금빛 동상"],
	"herb_hut": ["치료소", "병원", "대병원"],
	"training_yard": ["대련장", "큰 대련장", "무예 도장"],
	"canteen": ["식당", "큰 식당", "대식당"],
	"smithy": ["대장간", "큰 대장간", "명장의 대장간"],
	"hunting_lodge": ["사냥막", "사냥 산장", "사냥 별장"],
	"gallows": ["교수대", "높은 교수대", "처형대"],
	"mana_plant": ["마력 발전소", "마력 증폭소", "마력로"],
	"school": ["교리당", "큰 교리당", "학당"],
	"military": ["군사시설", "병영", "요새"],
	"carpenter": ["건축소", "큰 건축소", "건축 공방"],
	"bakery": ["빵집", "큰 빵집", "제빵소"],
	"hunters_guild": ["길드", "큰 길드", "대길드"],
}
## 레벨마다 늘어나는 효과 (C-191, 임시 값): 1레벨 값 + 이 값 × (레벨 − 1). 생산 건물은 production_per_level
@export var level_bonus: Dictionary = {
	"tax_office": 0.25,  # 버는 금화 배율
	"well": 2.0,  # 영지 전체 기분
	"lord_statue": 2.0,  # 영지 전체 기분
	"stable": 0.15,  # 마차 이동 시간 −
	"shop": 1.0,  # 늘 파는 물건 수량
	"bathhouse": 4.0,  # 들르는 사람
	"artisan_workshop": 0.25,  # 숨긴 건물 (C-330)
	"lord_hall": 2.0,  # 연회 기분 · 의심 −
	"blast_furnace": 0.25,  # 강철 덤
	"blast_enhance": 0.1,  # 강화 금화 −
}
## 집마다 맞는 사람 (임시): 「혼자가 편함」인 사람의 비율 (%) · 여관이 아닌 집에 혼자 살 때 기분 · 연인 · 부부가 오두막 · 대저택 갈래에 함께 살 때 기분
@export var solo_percent: int = 30
@export var home_alone_mood: int = 20
@export var home_couple_mood: int = 20
## 살다 보면 부부가 됨 (임시, 모두 새벽에 셈): 같은 일터나 집에서 N일 → 영지에서 하루 한 쌍 확률로 서로 좋아함 · 같은 집 N일 → 연인 · N일 더 → 확률로 부부
@export var bond_near_days: int = 4
@export var bond_near_chance: float = 0.1
@export var bond_lover_days: int = 3
@export var bond_marry_days: int = 5
@export var bond_marry_chance: float = 0.1
## C-256 지도: ♥인 둘이 이 칸 안이면 둘 사이에 하트가 떠오름 (초) · 같은 쌍은 이 초에 한 번 (실제 시간)
@export var bond_heart_near: float = 3.0
@export var bond_heart_seconds: float = 1.5
@export var bond_heart_every: float = 12.0
## ★3 ~ 5가 움막 · 판자집에 살 때 기분 (석조 주택은 없음 · 혼자가 편한 사람도 없음)
@export var home_paid_poor_mood: int = -5
## 최고급 집: 2단계부터 사는 사람 효율 · 3단계에 사는 사람은 의심 셈에서 이 비율만
@export var home_noble_eff: float = 0.1
@export var home_manor_suspicion: float = 0.5
## 새 이야기: 지하실은 2일 낮 창고를 놓은 뒤 (C-267, 「농사」 연구) · 1일 시작 나무 (벌목장 5를 내고 2가 남아, 움막 4까지 조금 모아야 함, C-267)
@export var oath_cellar_day: int = 2
@export var oath_start_wood: int = 7
## 건물을 옮겼을 때 일하던 사람이 어리둥절해하는 시간 (게임 분, 화면의 「!?」는 1.5초)
@export var move_daze_min: int = 3
@export var sleep_rough: int = 3
@export var sleep_lazy: int = 1
## 쓰러진 다음 날 오전 (06:00부터 n시간) 일 못 함
@export var collapse_late_hours: int = 6
## 영지민의 하루 (day-cycle.md 0장, C-039): 06:00부터 근무 시간만큼 일하고 자동으로 잠. 기본 16시간 (= 22:00, 06:00부터 분) · 2~20시간 (1시간씩, 20 = 02:00)
## work_end_minute는 기본 근무의 끝 (징세소 하루 몫을 시간당 1/16로 나누는 기준이기도 함)
@export var work_end_minute: int = 960
@export var work_hours_min: int = 2
@export var work_hours_max: int = 20
## 밤 근무 (residents.md 7-4, 4일부터): 22:00~06:00 일 → 피로 시간당 +3 × 8. 산출 = 낮의 절반, 효율 −10%
@export var night_hours: int = 8
@export var night_output: float = 0.5
@export var night_eff: float = -0.1
@export var anemia_threshold: int = 50
@export var severe_anemia_threshold: int = 25
## 기분 30↓인 앙숙끼리 다툼 확률 (하루, 임시값)
@export var fight_chance: float = 0.2

@export_group("사혈 (residents.md 5장)")
## 사혈 1번: 피 1 × 피 맛 × (1 + 그 영지민 공포%), 혈액량 −30
@export var donation_blood: float = 1.0
@export var donation_cost: int = 30
## 사혈 방침 (치료소 2레벨 = 병원부터 고름): 이 혈액량 이상만 뽑음 (가볍게 80 · 보통 60 · 짜내기 40). 저울은 통치 저울 묶음 (C-157)
@export var donation_policies: Dictionary = {"light": 80, "normal": 60, "squeeze": 40}
## 혈액량 회복 하루 +10 (C-109: 식당 근처 보너스 없음), 튼튼함 +5 / 허약함 −5
@export var blood_regen: int = 10
@export var blood_regen_trait: int = 5
## 피 맛 배율과 나올 확률 (%) — 귀한 피 약 5%
@export var taste_mult: Dictionary = {"thin": 0.7, "normal": 1.0, "rich": 1.3, "rare": 1.5}
@export var taste_weights: Dictionary = {"thin": 20, "normal": 55, "rich": 20, "rare": 5}

@export_group("금화 장부 (C-186, residents.md 7장 · 9장)")
## 세율 (징세소 창): 가볍게 (3일 이어지면 저울 +1) · 보통 · 무겁게 (매일 저울 −1 · 모두 기분 −2)
@export var tax_rate_light: float = 0.5
@export var tax_rate_normal: float = 1.0
@export var tax_rate_heavy: float = 1.5
@export var tax_heavy_mood: int = -2
@export var tax_heavy_scale: int = -1
@export var tax_light_days: int = 3
@export var tax_light_scale: int = 1
## 영지 살림 (C-308, 새 이야기 = TerritoryLogic.realm_money): 감찰이 끝난 다음 날 (8일)에 장부소가 열리고 영주 집에 의뢰 게시판이 붙고 (C-336), 그다음 새벽 (9일)부터 하루치 급료 · 제국 세금
## 장부소: 일한 영지민 한 명이 만든 것을 판 돈 (하루 금화)
@export var office_gold_per_worker: int = 2
## 보통 영지민 한 명의 하루 급료 (숙련공 · 달인은 아래 wage_*) · 「줄인다」면 열에 몇 명이 받나
@export var wage_common: int = 1
@export var wage_common_cut_of_ten: int = 7
## 제국 세금: 영지민 한 명당 하루 금화
@export var empire_tax_per_resident: int = 1
## 세금이 밀린 새벽의 의심 · 이틀째에도 밀려 있으면 금화 1을 물건 몇 개로 쳐서 거둬 감 (먹을 것은 안 건드림)
@export var empire_short_suspicion: int = 3
@export var empire_seize_after_days: int = 1
@export var empire_seize_per_gold: int = 3
@export var empire_seize_res: PackedStringArray = PackedStringArray(["wood", "stone", "plank", "brick", "ore", "steel"])
## 영지 이름을 올리는 값 (8일 아침 한 번): 영지민 한 명당 금화, 가진 금화의 이 비율까지만
@export var found_fee_per_resident: int = 3
@export var found_fee_share: float = 0.5
@export_subgroup("낮 사건 (C-309, DayScenes)")
## 셋 다 안 나오는 날: 7일 감찰 · 8일 방어전 · 12일 결전
@export var scene_skip_days: PackedInt32Array = PackedInt32Array([7, 8, 12])
## 일 내기: 첫날 · 며칠마다 · 시작 · 걸 수 있는 마지막 · 끝 (06:00부터 센 분: 08:00 · 12:00 · 16:00)
@export var bet_from_day: int = 3
@export var bet_gap: int = 3
@export var bet_start: int = 120
@export var bet_close: int = 360
@export var bet_end: int = 600
## 둘 다 빨라지는 몫 · 시간마다 바뀌는 기세 (±)
@export var bet_zeal: float = 0.1
@export var bet_wave: float = 0.2
## 새참: 빨라지는 몫 · 이어지는 분 · 배 · 피로
@export var bet_snack_speed: float = 0.15
@export var bet_snack_minutes: int = 180
@export var bet_snack_satiety: int = 50
@export var bet_snack_rest: int = 10
@export var bet_mood: int = 4
## 줄어드는 빵: 두 사람이 나타나는 첫날 · 필요한 음식 · 하룻밤 몇 인분 · 며칠 밤 · 발자국 토막 수 · 숨은 곳까지 거리 (칸)
@export var bread_days: PackedInt32Array = PackedInt32Array([4, 9])
@export var bread_min_food: int = 6
@export var bread_take: PackedInt32Array = PackedInt32Array([2, 3])
@export var bread_nights: int = 3
@export var bread_parts: int = 3
@export var bread_near: int = 9
@export var bread_far: int = 20
@export var bread_guard_fatigue: int = 25
@export var bread_scale: int = 8
@export var bread_send_suspicion: int = 2
## 동료의 낮: 건물 빠르기 · 기분
@export var mate_speed: float = 0.25
@export var mate_mood: int = 5
@export_subgroup("")
## 06:00 급료: 숙련공 ★3 · 달인 ★4 · 장인 ★5 일당 (★4부터 wage_master) · 관리인 ★당 (economy_report로 맞춤, C-004). 웃돈 ×1.5 → 기분 +5
@export var wage_skilled: int = 4
@export var wage_master: int = 6
## 06:00 급료: 영지민 일당 ★1 ~ ★5 (가장 높은 솜씨, C-317 · 임시 값 C-004) · 관리인 ★당. 웃돈 ×1.5 → 기분 +5
@export var wage_by_star: Array[int] = [1, 2, 4, 6, 8]
@export var wage_supervisor_per_star: int = 2
@export var wage_bonus_mult: float = 1.5
@export var wage_bonus_mood: int = 5
## 품삯 지침 (C-205, 금고 창): 「줄인다」 배율 · 기분 (관리인은 충성) · 「웃돈」이 며칠 이어지면 저울 얼마
@export var wage_cut_mult: float = 0.7
@export var wage_cut_mood: int = -5
@export var wage_bonus_days: int = 3
@export var wage_bonus_scale: int = 1
## 결산 창 「오늘 챙길 일」 카드 수 (C-203, 고르는 표 = dawn_alerts.json. 나머지는 「그 밖에 n가지」 툴팁)
@export var ledger_alert_lines: int = 3
## 외상 (빚이 남은 동안 기분 · 그날 의심) · 피의 압박 (저울 · 기분)
@export var wage_unpaid_mood: int = -10
@export var wage_unpaid_suspicion: int = 2
@export var wage_squeeze_scale: int = -10
@export var wage_squeeze_mood: int = -5
## 태업: 빚이 생긴 지 며칠째 새벽에도 남아 있으면 · 모이는 사람 수 · 세 가지 답
@export var strike_after_days: int = 2
## 태업이 일어나는 시각 (06:00부터 분, 60 = 07:00)
@export var strike_minute: int = 60
@export var strike_max_people: int = 4
@export var strike_pay_mood: int = 5
@export var strike_rest_scale: int = 2
@export var strike_gallows_scale: int = -8
@export var strike_scold_scale: int = -5
@export var strike_gallows_mood: int = -10
## 고용: 구인 공고 (선술집) 값 · 솜씨 고르기 · 몇 시간 안에 · 몇 명 · 숙련 지원자 확률 (나그네 · 공고) · 계약금
@export var hire_notice_cost: int = 10
@export var hire_notice_skill_cost: int = 10
@export var hire_notice_hours: int = 3
@export var hire_notice_min: int = 1
@export var hire_notice_max: int = 2
@export var skilled_applicant_chance: float = 0.10
## 공고 · 선술집 레벨마다 (C-192): 숙련 지원자 확률 · 첫 공고 지원자 덤 · 하루 몇 번 · 두 번째 공고에 더 드는 금화 (두 번째는 덤 없음)
@export var notice_skilled_chance: PackedFloat32Array = PackedFloat32Array([0.30, 0.45, 0.45])
@export var notice_extra: PackedInt32Array = PackedInt32Array([0, 1, 1])
@export var notice_per_day: PackedInt32Array = PackedInt32Array([1, 1, 2])
@export var notice_again_cost: int = 10
@export var skilled_signing_fee: int = 30
## 떠나보내기: 의심 (품삯이 밀렸으면 한 번 더) · 짝 · 같은 집 사람 기분과 그 날수
@export var dismiss_suspicion: int = 2
@export var dismiss_partner_mood: int = -10
@export var dismiss_house_mood: int = -5
@export var dismiss_partner_days: int = 5
@export var dismiss_house_days: int = 3
## 부부가 갈라짐 「짝과 헤어짐」 (면접에서 한 명만 받음 · 부부 한 명을 떠나보냄): 남은 사람 기분 · 날수 (임시)
@export var couple_split_mood: int = -30
@export var couple_split_days: int = 10

@export_group("뱀파이어 식사 · 권속 (resources.md 2-3, thralls.md)")
## 하루 피: 영주 (영지 단계별, C-050) · 혈족 5 · 구울 1. 해 질 녘 출발(또는 쉬기) 때 먹음. meal_lord는 옛 값 (안 씀)
@export var meal_lord: int = 3
## 영주 식사 = 영지 단계 1 · 2 · 3 (승급 의식)마다 3 · 5 · 10 (C-050)
@export var meal_lord_by_stage: PackedInt32Array = PackedInt32Array([3, 5, 10])
## 각성 한 번마다 하루에 더 마시는 피 (강해질수록 더 마심)
@export var meal_per_awaken: int = 2
## 영주 굶주림 단계 (C-032): 연속 굶은 날 1 · 2 · 3↑ → 그 밤 최대 HP −15 · −30 · −45%. 2일째부터 「목마른 영주」(눈빛 의심 ×2)
@export var lord_hunger_steps: PackedInt32Array = PackedInt32Array([15, 30, 45])
## 참지 못한 밤 (사흘째 굶을 날 낮): 이 시각에 · [참는다] 의심 +5 (그 밤 −45%) / [문다] 피 +10 · 의심 +20 · 표적 피로 +40 · 표적과 가족 기분 −15 (5일)
@export var hunger_event_minute: int = 480
@export var hunger_resist_suspicion: int = 5
@export var hunger_bite_blood: int = 10
@export var hunger_bite_suspicion: int = 20
@export var hunger_bite_fatigue: int = 40
@export var hunger_bite_mood: int = -15
@export var hunger_bite_days: int = 5

@export_group("영주 각성 (C-050, 지하실 피의 제단 C-201)")
## 차례로 피 60 → 100 → 150 (1막 최대 3번): ① 최대 HP +20% ② 영주 스킬 칸 +1 ③ 갈증 게이지 −10%
@export var awaken_costs: PackedInt32Array = PackedInt32Array([45, 55, 150])
@export var awaken_hp_pct: int = 20
@export var awaken_thirst_ease: float = 0.1

@export_group("지하실 · 연구 (C-154, territory.md 지하실 지도)")
## 지하실 무너진 벽을 치우는 데 드는 재료 (임시). 치우면 1승급 연구를 할 자리가 생김
@export var cellar_wall_cost: Dictionary = {"wood": 30, "stone": 45}
## 연구 재료 (흔한 재료 4): 밤 전투 · 채집 값은 field_rules.gd

@export_group("지하 감옥 (dungeon.md)")
## 칸 3 (승급마다 +2), 탈옥 5% (군사시설·가렛 1%)
@export var prison_cells: int = 3
@export var prison_cells_per_stage: int = 2
@export var escape_chance: float = 0.05
@export var escape_chance_guarded: float = 0.01
## 포로가 되지 않는 적 (영입 대상)
@export var prisoner_excluded: PackedStringArray = ["bandit_accountant"]
## 포로 피 뽑기 (영지 단계별 2 · 2 · 3, C-050) / 건강 −20, 처형 피 +10 (영지민 공포 +3, 기분 −2), 감옥이 꽉 차면 피 마시기 +5
@export var prisoner_donate_blood: int = 2
@export var prisoner_donate_blood_by_stage: PackedInt32Array = PackedInt32Array([2, 2, 3])
@export var prisoner_donate_health: int = 20
@export var execute_blood: int = 10
@export var full_prison_blood: int = 5
@export var interrogations: int = 3
## 신앙형 동료 충성 −3 (처형)
@export var faith_execute_loyalty: int = -3

@export_group("알현 (audience.md)")

@export_group("승급 의식 (buildings.md 3장)")
## 단계마다 다음 단계로 오르는 조건 [1→2, 2→3] (C-202): residents 어른 영지민 · strong 경계 강적 (5칸 ♛, 서장 잿빛 송곳니는 빼고) · gate 문지기 처치 수 · 나머지는 내는 자원 (임시 값)
@export var stage_up: Array[Dictionary] = [{"residents": 12, "blood": 24, "plank": 15, "brick": 15, "strong": 1}, {"residents": 45, "blood": 80, "gold": 300, "steel": 15, "gate": 1}]

## 새 이야기 1막에서 오를 수 있는 마지막 단계. 거기서만 열리는 연구는 잠긴 채 보임
@export var act1_last_stage: int = 2
## 1막에서 끈 사건 (데이터와 코드는 그대로, 2막에서 이름을 빼면 다시 나옴): bet 일 내기 · bread 숨은 남매와 짐꾼 · wish 영지민의 바람 ·
## cough 우물 옆 기침 · village_quest 종족 마을 의뢰 · far_lords 동쪽 말고 세 땅 끝의 주인 표시 · contract 상인의 납품 의뢰 · board_news 게시판 새 부탁 알림 ·
## branded_horse 큰길의 낙인 찍힌 말 · wanted_hide 감찰날 피난민을 손으로 숨기기 (세바스가 알아서 숨김) · wolf_trade 의심 60의 늑대 거래 · far_land 성 둘레 원 (1띠) 바깥의 밤의 땅 · 나머지는 길 위 서브 퀘스트 id
@export var act1_off: PackedStringArray = PackedStringArray(["bet", "bread", "wish", "cough", "village_quest", "far_lords",
	"sq_n_trapped_wolf", "sq_n_relic", "sq_n_miner", "sq_n_outrider", "contract", "board_news", "branded_horse", "wanted_hide", "wolf_trade", "far_land"])
## 1막 동료의 ★ 상한 (StoryQuests): 모두 ★2로 합류하므로 1막에는 승급 · 사연이 없음. 3성 (두 갈래 사연)은 2막
@export var act1_last_star: int = 2
## 나무에서 뺀 연구 (이미 끝냈거나 연구 중이면 보임). 2 · 3승급 칸은 research.csv need_stage로 잠긴 채 보임
@export var act1_hidden_research: PackedStringArray = PackedStringArray(["steel_forge", "noble"])
## 그 연구를 미룬 동안 대신 여는 연구: 업그레이드 키 → 연구 (강철 무기는 제련만 끝내면 벼림)
@export var act1_opens_by: Dictionary = {"steel_weapons": "smelting"}
## 2막으로 미룬 건물: 짓기 목록 · 설계도 · 승급 창에 안 보임. 이미 지은 저장은 그대로 씀 (hidden_buildings는 아예 뺀 것)
@export var act1_hidden_buildings: PackedStringArray = PackedStringArray(["stable", "mana_grinder", "alchemy_lab", "streetlamp", "big_house", "blast_furnace", "lord_hall", "military", "castle_gate"])
## 미룬 연구와 건물에만 쓰던 재료 → 1막에서 대신 나오는 재료 (ActGoods). 2막에서는 비움
@export var act1_swap: Dictionary = {"moon_herb": "beast_sinew", "shadow_silk": "beast_sinew", "moon_fang": "beast_sinew", "votive_wax": "faded_scripture", "alch_oil": "ledger_scrap",
	"mana_ore": "ore", "mana_stone": "rune_stone", "arcane_ink": "rune_stone", "powder": "hide", "ember_core": "steel"}

@export_group("상점 · 장날 (merchant.md, C-086)")
## 상인 방문: 처음 3일이 끝난 뒤 (inspection_day 다음 날부터) 다 지은 건물이 이만큼이면 · 「나중에」면 며칠 뒤 다시
@export var shop_revisit_days: int = 3
## 상점 문 닫는 때 (06:00부터 분, 960 = 22:00)
@export var shop_close_minute: int = 960
## 기본 칸 (아침마다 다시 채움): kind item · bundle, amount 한 번에, count 하루 수, price 금화. 정화약 · 숫돌은 전투 효과가 없어 뺌 (C-004)
@export var shop_stock: Array[Dictionary] = [{"kind": "item", "id": "potion_small", "amount": 1, "count": 3, "price": 15}, {"kind": "bundle", "id": "wood", "amount": 20, "count": 2, "price": 30}, {"kind": "bundle", "id": "stone", "amount": 20, "count": 2, "price": 40},
	{"kind": "bundle", "id": "moon_herb", "amount": 3, "count": 1, "price": 30}, {"kind": "bundle", "id": "alch_oil", "amount": 3, "count": 1, "price": 30},
	{"kind": "bundle", "id": "herb", "amount": 6, "count": 1, "price": 30}]  # 마법 재료 늘 (C-112, 임시) · 약초 6 = 연구 「아픈 사람 돌보기」 한 번 값 (임시)
## 장날 칸 묶음 (장비 2 · 밤 재료 2개와 함께)
@export var shop_festival_bundles: Array[Dictionary] = [{"key": "ore", "amount": 10, "price": 30, "count": 1}, {"key": "mana_ore", "amount": 5, "price": 40, "count": 1}]  # 마석 원석 묶음 (C-112)
## 자원 팔기: 한 번에 이만큼 · 그때 받는 금화 (임시, C-004)
@export var shop_sell_bundle: int = 10
@export var shop_sell_prices: Dictionary = {"wood": 5, "stone": 5, "plank": 20, "brick": 20, "ore": 10, "steel": 45, "grain": 4, "fish": 4, "fruit": 4, "flour": 10, "bread": 15,
	"beast_sinew": 20, "ledger_scrap": 20, "faded_scripture": 20, "ore_husk": 20, "moon_herb": 50, "shadow_silk": 60, "moon_fang": 60, "soul_ash": 60, "votive_wax": 60, "mana_ore": 60, "rune_stone": 60, "alch_oil": 50, "mana_stone": 120, "arcane_ink": 120}  # 마법 재료 10개 = 정가 50% (C-112, 임시)
@export var market_days: PackedInt32Array = [4, 10, 18, 25]
## 되풀이해 사는 것 셋 (8일부터 날마다 하나씩): 첫 값 · 살 때마다 오르는 값. 결전에서 지면 첫 값으로
@export var deal_from_day: int = 8
@export var shop_deals: Dictionary = {"deal_blood": {"price": 100, "step": 50}, "deal_hired": {"price": 120, "step": 60}, "deal_flag": {"price": 150, "step": 100}}
@export var deal_blood: int = 12
## 상인 시세 (C-187, 임시 C-004): 기간 (일) · 찾는 것 ① · ② · 넘쳐 나는 것 · 장날 ③ · 같은 날 같은 물건 n번째 묶음부터 × 배율
@export var market_period_days: int = 3
@export var market_want_main_mult: float = 1.8
@export var market_want_mult: float = 1.5
@export var market_glut_mult: float = 0.6
@export var market_fair_want_mult: float = 1.5
@export var market_bulk_from: int = 3
@export var market_bulk_mult: float = 0.7
## 납품 계약 (C-187, 임시): 양 = 하루 생산량 × n (round 단위 올림, min ~ max) · 보상 = 기본 값 × 배율 · 단골 배율
@export var contract_days_of_output: float = 2.0
@export var contract_round: int = 5
@export var contract_min: int = 10
@export var contract_max: int = 60
@export var contract_reward_mult: float = 1.3
@export var regular_reward_mult: float = 1.2
## 단골: 이어서 지킨 계약 수 · 기본 칸 무기 수
@export var regular_streak: int = 3
@export var regular_weapon_slots: int = 2
## 밤 재료 1종 2개 (40~60)
@export var market_night_items: PackedStringArray = ["silver_shard", "powder"]
## 포로를 팔면 (금화)
@export var prisoner_sale: Dictionary = {"bandit": 25, "bandit_archer": 25, "priest": 45, "silver_monk": 55, "dwarf": 100, "hunter_knight": 150}
## 장비 2개 (그 단계 + 1등급) 값 80~200
@export var market_gear_price: Vector2i = Vector2i(80, 200)
## 귀중품은 정가 +20%, 남는 밤 재료는 정가 50%
@export var valuable_sell_mult: float = 1.2
@export var material_sell_mult: float = 0.5
## 흥정: 핀치가 징세소 감독 −20% (공포의 길 · 얼어붙은 마을 −20%는 통치 저울 표, C-157)
@export var haggle_finch: float = 0.2  # C-052: 핀치가 징세소를 감독하면 장날 −20%
## 피 상한 (C-022): 영주 집이 보관, 영주 집 레벨(= 영지 단계)마다 100 → 1단계 100 · 2단계 200 · 3단계 300
@export var blood_cap_per_level: int = 100
## 피로 동료 치료 (C-306): 모자란 HP 10%마다 피 (올림). 0%면 30
@export var blood_heal_per_tenth: int = 3
## 18:00부터 「출발을 준비할까요?」를 다시 묻는 간격 (게임 분, C-306)
@export var depart_ask_minutes: int = 30
## 고기 1 → 식량 3 (귀환 시)
@export var food_per_meat: int = 3  # C-024: 밤 전리품 고기 1 → 고기 재료 3

@export_group("업그레이드·채집 (day-play.md 3장)")
## 업그레이드 재료 배율 (건설비 ×, 임시): 2레벨 2.5, 3레벨 5. 금화는 upgrade_gold_mult로 덜 오름. 3레벨은 영지 2단계부터
@export var upgrade_cost_mult: Array[float] = [2.5, 5.0]
@export var upgrade_gold_mult: Array[float] = [1.75, 3.0]
## 어느 건물이든 업그레이드에 드는 최소 금화 [2레벨, 3레벨] (임시. 배율로 나온 금화가 더 크면 그 값. upgrade_costs로 따로 정한 건물은 빼고)
@export var upgrade_gold_min: Array[int] = [15, 45]
## 배율로 나온 비용에서 판자 · 벽돌은 이만큼까지, 넘는 하나는 나무 · 돌 2로 냄. 그 나무 · 돌도 upgrade_raw_max까지 [2레벨, 3레벨] (임시. 창고 하나로 늘 낼 수 있게)
@export var upgrade_refined_max: Array[int] = [15, 25]
@export var upgrade_raw_max: Array[int] = [40, 70]
@export var level3_stage: int = 2
## 생산 건물은 레벨마다 산출 +N (임시값, 문서에 없음)
@export var production_per_level: float = 0.2
## 칸이 안 늘어나는 건물 (대장간 등)은 그대로 +50%
@export var production_per_level_fixed: float = 0.5

@export_group("대장간 (equipment.md, buildings.md 7-2)")
## 강화 성공 확률 (+0→+1 … +4→+5), 실패할 때마다 다음 확률 +10%p
@export var enhance_chance: Array[float] = [0.95, 0.85, 0.75, 0.65, 0.55]
@export var enhance_fail_bonus: float = 0.1
@export var enhance_max: int = 3
## 강화 금화 = 현재 강화 × N, 강화석 1
@export var enhance_gold_per_plus: int = 20
## 대장간 효율 120%↑ +5%p, 150%↑ +10%p / 150%↑ 하루 주문 2개·재료 -10%
@export var smithy_bonus_eff: Array[float] = [1.2, 1.5]
## 속성 부여는 +N부터
@export var element_min_plus: int = 3
## 속성 재료 (equipment.md 5장): 화염 잔불의 핵, 은 은 조각, 어둠 피 30
@export var element_costs: Dictionary = {"fire": "ember_core:1", "silver": "silver_shard:1", "dark": "blood:30"}
## 볼크 N레벨 이상이 대장간에 있으면 희귀 제작
@export var smithy_rare_level: int = 8

@export_group("관리인 부르는 말 (companion-roster.md 3장)")
## ★1 ~ ★3 관리인의 이름: 맞는 건물 → [★1 견습, ★2 일손, ★3 고참]. 맨 아래 넷은 2막 몫
@export var sup_ranks: Dictionary = {
	"canteen": ["간 못 맞추는 식당 견습", "손 빠른 식당 일손", "손맛 좋은 식당 고참"],
	"bakery": ["빵 태우는 빵집 견습", "새벽잠 없는 빵집 일손", "반죽에 통달한 빵집 고참"],
	"farm": ["씨앗 흘리는 농장 견습", "흙 묻은 농장 일손", "하늘만 봐도 아는 농장 고참"],
	"mill": ["밀가루 뒤집어쓴 방앗간 견습", "자루 잘 메는 방앗간 일손", "맷돌 소리 아는 방앗간 고참"],
	"fishing_hut": ["미끼만 뺏기는 낚시터 견습", "끈기 있는 낚시터 일손", "물때를 아는 낚시터 고참"],
	"forager_hut": ["길 잘 잃는 채집꾼 견습", "눈 밝은 채집꾼 일손", "숲을 꿰는 채집꾼 고참"],
	"smokehouse": ["연기에 우는 훈제막 견습", "불 잘 지키는 훈제막 일손", "연기 냄새 밴 훈제막 고참"],
	"lumber_yard": ["도끼 놓치는 벌목장 견습", "어깨 넓은 벌목장 일손", "숲에서 늙은 벌목장 고참"],
	"quarry": ["제 발등 찧는 채석장 견습", "팔심 좋은 채석장 일손", "돌결 읽는 채석장 고참"],
	"mine": ["어둠이 무서운 광산 견습", "허리 튼튼한 광산 일손", "광맥 찾는 광산 고참"],
	"sawmill": ["톱밥 뒤집어쓴 제재소 견습", "톱질 곧은 제재소 일손", "눈대중 정확한 제재소 고참"],
	"brick_kiln": ["불씨 꺼뜨리는 벽돌 가마 견습", "불 잘 때는 벽돌 가마 일손", "불 조절 능한 벽돌 가마 고참"],
	"smelter": ["눈썹 태운 제련소 견습", "더위 안 타는 제련소 일손", "쇳물 다루는 제련소 고참"],
	"smithy": ["어리숙한 대장간 견습", "망치질 고른 대장간 일손", "담금질에 밝은 대장간 고참"],
	"carpenter": ["못 구부리는 건축소 견습", "사다리 잘 타는 건축소 일손", "집 여럿 올린 건축소 고참"],
	"tax_office": ["셈 틀리는 장부소 견습", "계산 빠른 장부소 일손", "장부에 밝은 장부소 고참"],
	"herb_hut": ["피 보면 어지러운 치료소 견습", "손 따뜻한 치료소 일손", "맥 잘 짚는 치료소 고참"],
	"tavern": ["잔 깨먹는 선술집 견습", "넉살 좋은 선술집 일손", "단골 다 외우는 선술집 고참"],
	"training_yard": ["목검에 맞는 대련장 견습", "맷집 좋은 대련장 일손", "잔뼈 굵은 대련장 고참"],
	"hunting_lodge": ["발소리 큰 사냥막 견습", "덫 잘 놓는 사냥막 일손", "발자국 읽는 사냥막 고참"],
	"military": ["창 거꾸로 든 군사시설 견습", "보초 잘 서는 군사시설 일손", "전장 겪은 군사시설 고참"],
	"mana_grinder": ["손 잘 베는 마석 연마소 견습", "손끝 여문 마석 연마소 일손", "빛깔 보는 마석 연마소 고참"],
	"alchemy_lab": ["자꾸 터뜨리는 연금 공방 견습", "저울 잘 보는 연금 공방 일손", "냄새로 아는 연금 공방 고참"],
}
## 1막에서 무작위 관리인의 맞는 건물로 안 뽑는 건물
@export var act1_no_sup: PackedStringArray = PackedStringArray(["hunting_lodge"])
## 밤에 길 잃은 사람을 데려오면 관리인이 따라올 확률 (처음 한 번은 꼭 ★1) · 그 관리인이 ★1일 확률 (나머지 ★2). 임시
@export var lost_sup_chance: float = 0.4
@export var lost_sup_star1: float = 0.5

@export_group("배치 효율 (territory.md 4장)")
## 이름 있는 관리인이 맡은 일 (C-308): 카드에 이름과 함께
@export var sup_titles: Dictionary = {"tax_officer": "장부지기", "cook": "주방장", "blacksmith": "대장장이", "hunter": "사냥꾼", "alchemist": "의사", "wolf_child": "벌목꾼"}
## 감독 특수 효과 (C-052): 맞는 건물을 감독하는 동료만. 핀치 세금 +50% · 오스릭 사혈 피 +20% · 리라 고기 ×2 · 마르타 조리 ×2 + 먹은 영지민 기분 +3
@export var supervise_tax: float = 0.5
@export var supervise_donation: float = 0.2
@export var supervise_meat: int = 2
## 루 감독 벌목장: 나무 산출 배수 (C-059 7장, 임시)
@export var supervise_wood: int = 2
@export var supervise_cook: float = 2.0
@export var supervise_meal_mood: int = 3
## 감독 ★1~5 (C-099 2장): 맞는 건물 (◎) · 다른 건물 보너스. ★5는 맞는 건물만 (다른 건물 0 = 감독 못 함)
@export var sup_fit_bonus: PackedFloat32Array = [0.1, 0.2, 0.4, 0.6, 1.0]
@export var sup_other_bonus: PackedFloat32Array = [0.05, 0.1, 0.2, 0.3, 0.0]
@export var eff_per_level: float = 0.02
## 감독 경험: 감독한 날마다 (레벨 × 150이면 레벨업, progression.md)
@export var sup_exp_per_day: int = 50
@export var sup_exp_per_level: int = 150
## 감독 특성 (C-099 2장, 이름 · 수치 임시 C-004): id → {name, tier (bad · normal · good · best), text}
@export var sup_traits: Dictionary = {
	"lazy": {"name": "게으름", "tier": "bad", "text": "그 건물 효율 −5%"},
	"greedy": {"name": "욕심쟁이", "tier": "bad", "text": "하루 금화 −5"},
	"coward": {"name": "겁쟁이", "tier": "bad", "text": "의심 60↑이면 감독 안 함"},
	"diligent": {"name": "부지런함", "tier": "normal", "text": "그 건물 효율 +5%"},
	"careful": {"name": "꼼꼼함", "tier": "normal", "text": "그 건물 대성공 +5%"},
	"kind": {"name": "친절함", "tier": "normal", "text": "그 건물 일꾼 기분 +2"},
	"workaholic": {"name": "일벌레", "tier": "good", "text": "그 건물 효율 +15%"},
	"mentor": {"name": "스승", "tier": "good", "text": "그 건물 ★1 · ★2 일꾼의 일 속도 +20%"},
	"ironman": {"name": "철인", "tier": "good", "text": "그 건물 일꾼의 피로가 덜 쌓임 (1시간 +3 → +2)"},
	"two_buildings": {"name": "두 건물", "tier": "best", "text": "맞닿은 건물도 감독 보너스 절반"},
	"legend_hand": {"name": "전설의 손", "tier": "best", "text": "감독 보너스 ×2"},
	"charisma": {"name": "카리스마", "tier": "best", "text": "영지 전체 기분 +3"},
}
## ★별 특성 뽑기: 칸마다 tier (★1은 bad_chance로 나쁜 특성)
@export var sup_trait_slots: Array = [["normal"], ["normal"], ["normal", "good"], ["good", "good"], ["best", "good", "good"]]
@export var sup_bad_chance: float = 0.3
## 게으름 · 부지런함: 감독 효율에 더함 / 철인: 그 건물 일꾼이 일한 1시간에 쌓이는 피로 (보통은 rest_work_hour)
@export var sup_lazy: float = -0.05
@export var sup_diligent: float = 0.05
@export var sup_ironman_hour: int = 2
@export var sup_greedy_gold: int = 5
@export var sup_coward_suspicion: int = 60
@export var sup_careful_crit: float = 0.05
@export var sup_kind_mood: int = 2
@export var sup_workaholic: float = 0.15
@export var sup_charisma_mood: int = 3
## 대성공 확률 = 효율 × N (효율 100% → 5%)
@export var critical_per_efficiency: float = 0.05

@export_group("모험가 (C-099)")
## 직업 → 능력치 · 스킬 · 반격 틀이 되는 유닛 (전사 = 볼크 데이터 …). 모험가는 이 사본 + ★ 배율
@export var hunter_jobs: Dictionary = {"warrior": "blacksmith", "archer": "hunter", "buffer": "tax_officer", "assassin": "cook", "beast": "wolf_child", "healer": "alchemist"}
@export var hunter_job_names: Dictionary = {"warrior": "전사", "archer": "궁수", "buffer": "버퍼", "assassin": "암살자", "beast": "수인", "healer": "힐러"}
## ★1~5 시작 능력치 배율 (HP · 공격력)
@export var hunter_star_mult: PackedFloat32Array = [0.8, 0.9, 1.0, 1.1, 1.25]
## 모험가 특성 (이름 · 수치 임시 C-004): id → {name, tier, text}. 효과가 있는 것: 튼튼함 · 날쌘 · 굼뜸 · 회복 빠름
@export var hunter_traits: Dictionary = {
	"h_coward": {"name": "겁쟁이", "tier": "bad", "text": "HP 30%↓면 어둠으로 물러남"},
	"h_slow": {"name": "굼뜸", "tier": "bad", "text": "박자 +0.3초"},
	"h_glutton": {"name": "먹보", "tier": "bad", "text": "음식을 하루 1인분 더 먹음 (없으면 피로 +10)"},
	"h_sturdy": {"name": "튼튼함", "tier": "normal", "text": "HP +10%"},
	"h_calm": {"name": "침착함", "tier": "normal", "text": "적의 노림을 받으면 1초를 더 범"},
	"h_quick_heal": {"name": "회복 빠름", "tier": "normal", "text": "다친 HP가 1.5배 빨리 참"},
	"h_nimble": {"name": "날쌘", "tier": "good", "text": "박자 −0.2초"},
	"h_vampiric": {"name": "흡혈", "tier": "good", "text": "준 피해 10% 회복"},
	"h_vital": {"name": "급소", "tier": "good", "text": "치명타 +10%"},
	"h_undying": {"name": "불사", "tier": "best", "text": "전투마다 한 번 HP 1로 버팀"},
	"h_gale": {"name": "질풍", "tier": "best", "text": "전투 시작 때 스킬 대기 0"},
	"h_blood_oath": {"name": "피의 맹세", "tier": "best", "text": "지닌 피 3 이하면 공격 +30%"},
}
@export var hunter_sturdy_hp: float = 0.1
@export var hunter_nimble_beat: float = -0.2
@export var hunter_slow_beat: float = 0.3
## 먹보 (C-121): 하루에 더 먹는 음식 (인분) · 못 먹으면 피로 +
@export var hunter_glutton_food: int = 1
@export var hunter_glutton_fatigue: int = 10
## 길드 레벨 = 밤에 데려갈 모험가 수 (영주 포함 최대 5) · 둘 수 있는 모험가 수 (C-195: 숙소 대신) · 대련장
@export var guild_hold: PackedInt32Array = [3, 5, 6]
## 새 이야기의 밤 파티 칸 (C-308): 길드 없이 (영주 집) · 1 · 2 · 3레벨
@export var guild_slots_story: PackedInt32Array = [2, 3, 4, 5]
## 모험가의 낮 일 (C-195, 임시 C-004): 쉬기 = 길드에서 자면 guild · 길드가 없으면 영주 집 바닥 floor · 경비 · 사냥막 일은 피로가 쌓임
@export var hunter_rest_guild: int = 60
@export var hunter_rest_floor: int = 30
@export var guard_fatigue: int = 10
@export var lodge_fatigue: int = 20
## 경비 자리 = 갈림길 1 + 다 지은 바리케이드 하나마다 1. 효과는 영지민 다툼을 말리는 것뿐
@export var guard_base_seats: int = 1
## 사냥막 칸 (모험가만, 레벨별) · 영지민 ★ 속도에 더 곱하는 배수
@export var lodge_seats: PackedInt32Array = [1, 2, 2]
@export var hunter_lodge_speed: float = 1.5
@export var training_seats: PackedInt32Array = [2, 3, 4]
## 대련장 (C-122): 낮에 둔 동료가 받는 경험 = 그날 밤 파티 한 명이 받은 경험 × 비율 (건물 레벨 1 · 2 · 3). 영주 레벨 − spar_level_gap까지만
@export var spar_ratio: PackedFloat32Array = [0.6, 0.9, 1.2]
@export var spar_level_gap: int = 1
@export var training_fatigue: int = 15
## 다친 동료가 1시간에 채우는 HP % (낮 · 밤, 임시): 안 눕힘 · 치료소 침대 [1 · 2 · 3레벨] · 특성 「회복 빠름」 배율. 침대 수 [1 · 2 · 3레벨]
@export var heal_rest: float = 2.0
@export var heal_bed: PackedFloat32Array = [5.0, 9.0, 9.0]
@export var heal_trait_mult: float = 1.5
@export var clinic_beds: PackedInt32Array = [2, 3, 4]
## 쓰러진 동료 (부상, 사망 없음): 0%에서 시작해 100%면 다시 나감. 영지 1단계는 이 %에서 시작 · 이 %부터 나감
@export var down_start_early: int = 30
@export var down_ready_early: int = 50
## 안 쓰러졌지만 다친 채 돌아온 동료 (C-263): HP가 이 비율 아래면 다침 · 크게 다침 → [다침, 크게] 피로 +
@export var wound_hp: float = 0.5
@export var wound_deep_hp: float = 0.25
@export var wound_fatigue: PackedInt32Array = [15, 30]
## 어둠의 상인 「검은 마차」 (C-099 9장, 값 임시 C-004): 8일부터 · 성에서 출전한 밤 30% · 들른 뒤 2밤은 안 옴
@export var dark_from_day: int = 9
@export var dark_chance: float = 0.3
@export var dark_rest_nights: int = 2
## 노예 종족이 열리는 날 · 값 (금화)
@export var dark_dwarf_day: int = 8
@export var dark_were_day: int = 15
@export var dark_slave_prices: Dictionary = {"human": 30, "dwarf": 80, "werewolf": 100}
## 사람 (★2 · ★3 감독 · 모험가): ★3은 상인이 오는 첫날부터 반반, 값 금화 · 피 [★2, ★3]
@export var dark_star3_day: int = 9
@export var dark_person_gold: Array[int] = [80, 150]
@export var dark_person_blood: Array[int] = [10, 20]
## 장비 · 밤 재료 값 배율 · 수상한 소모품 · 사람 · 노예를 사면 의심
@export var dark_markup: float = 1.3
## 밤 재료 칸이 마법 재료면 한 묶음 수 (정가 = 팔기 값 ×2, C-112 임시)
@export var dark_magic_amount: int = 3
@export var dark_consumables: Array[Dictionary] = [{"id": "stimulant", "price": 30}, {"id": "poison_flask", "price": 35}, {"id": "revive_incense", "price": 60}, {"id": "bat_whistle", "price": 40}]
@export var dark_people_suspicion: int = 3
## 명인 계약서 (C-099 6장 · C-123): 문지기를 잡은 뒤 10% · 금화 · 피
@export var dark_contract_chance: float = 0.1
@export var dark_contract_gold: int = 300
@export var dark_contract_blood: int = 60
## 레벨별 업그레이드 비용을 따로 정한 건물 (C-099, 임시 C-004): id → [2레벨, 3레벨, 4레벨 …]. 있으면 upgrade_cost_mult 대신
@export var upgrade_costs: Dictionary = {
	"hunters_guild": [{"gold": 70, "wood": 20, "stone": 40, "plank": 10}, {"gold": 150, "wood": 50, "stone": 50, "plank": 22, "brick": 20}],
	"hovel": [{"wood": 8, "stone": 8, "plank": 2}, {"gold": 10, "wood": 12, "stone": 16, "plank": 6, "brick": 6}],  # 집 4종 (C-188)
	"house": [{"gold": 10, "wood": 12, "stone": 12, "plank": 6, "brick": 5}, {"gold": 50, "wood": 30, "stone": 30, "plank": 12, "brick": 14, "steel": 3}],
	"dormitory": [{"gold": 20, "wood": 20, "stone": 20, "plank": 8, "brick": 6, "steel": 2}, {"gold": 75, "wood": 40, "stone": 40, "plank": 16, "brick": 18, "steel": 4}],
	"big_house": [{"gold": 100, "wood": 30, "stone": 30, "plank": 20, "brick": 22, "steel": 6}, {"gold": 170, "wood": 60, "stone": 60, "plank": 28, "brick": 30, "steel": 10}],
	"training_yard": [{"gold": 80, "wood": 30, "stone": 40, "plank": 14, "brick": 14, "steel": 3}, {"gold": 160, "wood": 60, "stone": 60, "plank": 25, "brick": 25, "steel": 8}],
	"lord_statue": [{"gold": 70, "stone": 40, "brick": 20}, {"gold": 150, "stone": 80, "brick": 30}],  # 짓는 값이 커서 따로 (C-191)
	"blast_furnace": [{"gold": 60, "brick": 15, "steel": 8}, {"gold": 100, "brick": 25, "steel": 14}],
	"herb_hut": [{"gold": 45, "wood": 19, "stone": 19, "plank": 15, "brick": 15}, {"gold": 68, "wood": 29, "stone": 29, "plank": 23, "brick": 23}],  # 치료소 → 병원 → 대병원 (2레벨 = 옛 병원 건설비, 3레벨 = × 1.5, 임시)
}

@export_group("피로 (companions.md 2장, C-052)")
## 동료 피로: 밤 출정 0 · 전투 한 번 +5. 관리인은 피로가 없음
@export var fatigue_departure: int = 0
@export var fatigue_battle: int = 5
## 피로 4단계 (동료 · 영지민 같음): 0~29 쌩쌩 · 30~59 지침 · 60~79 녹초 · 80↑ 쓰러지기 직전 (출정 불가)
@export var fatigue_tired: int = 30
@export var fatigue_exhausted: int = 60
@export var fatigue_no_work: int = 80
## 단계별: 동료 공격력 감소 · 영지민 효율 감소 (지침 · 녹초)
@export var fatigue_attack_cut: PackedFloat32Array = [0.0, 0.1, 0.2]
@export var fatigue_resident_cut: PackedFloat32Array = [0.0, 0.1, 0.3]

@export_group("뱀파이어 건물 (buildings.md 2-4, C-011)")
## 피 증류소: 주인 1명이 하루 한 번 피 10 → 진한 피 3. 증류소가 있으면 귀한 피 영지민 사혈 ×2
@export var distill_blood: int = 10
@export var distill_out: int = 3
@export var rare_blood_distill_mult: float = 2.0
## 장미 물약: 검은 장미 2 + 피 5 → 1개 (밤 출발 때 마시면 흡혈 +15%p, 보너스 id drain_plus_15)
## 심문실: 심문 1번에 정보 2, 처형 피 +5 더
@export var interrogation_intel: int = 2
@export var interrogation_execute_blood: int = 5
## 핏빛 예배당: 매일 영지민 2명 숭배자로, 통치 저울 +5 (C-157), 아벨 충성 −5/일
@export var chapel_converts: int = 2
@export var chapel_scale: int = 5
@export var chapel_loyalty: Dictionary = {"priest": -5}
## 안개 제단: 농장 산출 −10%
@export var mist_farm: float = -0.1

@export_group("피의 목욕탕 · 혈족 기분 (C-014, 제안값)")
## 혈족 기분 기본값 (혈족이 될 때). 지금은 표시만 (영지 행복·공포 평균에 안 들어감)
## 피의 목욕: 새벽 06:00에 쿨타임이 끝난 혈족이 자동으로 → 기분 +N, 효과·쿨타임 (게임 분)

@export_group("배고픔 표정 (C-015)")
## 인간(영지민 · 인간 동료): 포만감이 이 값 아래면 배고픔 / 굶주림. 오늘 식량이 저녁 끼니에 모자랄 것 같아도 배고픔 (식량 예고)
@export var hunger_satiety_hungry: int = 30
@export var hunger_satiety_starving: int = 10

@export_group("처음 3일 (day-play.md 12장, C-020)")
## 처음 3일 잠금이 끝나는 날 (이 날이 끝나면 = 4일부터 열림, C-087). 그 전엔 사혈 · 밤 근무 · 지침 · 알현 · 지하 감옥 · 서약 · 장터는 잠김 (다음 날부터 열림)
@export var inspection_day: int = 3
## 처음 일을 저절로 줄까 (2026-12-09: false = 시작 5명 · 새로 온 사람 모두 일 없음, 영주가 정해야 일함).
## true면 예전처럼 residents.tres special의 job, 없으면 건축 (규칙 테스트용)
@export var auto_jobs: bool = false
## 3일 아침 영지민 30명↑ 금화 +50
@export var crowd_population: int = 30
@export var crowd_gold: int = 50
## 실패: 저녁 식사 예 = 피 +20 · 의심 +20 / 아니오 = 의심 +10 (그 뒤로 저절로 식지 않으니 전보다 작게)
@export var dine_blood: int = 20
## C-030: 7일 18:00 감찰 (장부 40 · 마을 40 · 밤 20). 장부 기준
@export var audit_day: int = 7
@export var audit_minute: int = 720
## 받을 수 있는 사람을 다 받으면 7일에 14명쯤 (시작 4 + 아침 도착 5 + 피난민 4 + 요나스네 1 ~ 2). 12 = 하나둘은 놓쳐도 됨, 피난민을 돌려보내면 못 채움
@export var audit_population: int = 12
@export var audit_housed: float = 0.7
@export var audit_satiety: int = 55
@export var audit_fatigue: int = 45
@export var audit_suspicion: int = 30
## 마을 점수 (C-209, 영지 전체): 종류마다 이만큼에 한 단계 (감점은 올림 · 가점은 내림), 종류마다 최대 단계 · 기본 점수 · 한 단계 점수
@export var audit_view_per: Dictionary = {"노숙자": 2, "쓰러진 사람": 1, "배탈 난 사람": 2, "수색 명단": 1, "무너진 폐허": 3, "교수대": 1, "화단": 2, "우물": 1, "식당에서 밥 먹는 사람들": 1, "2레벨 이상 건물": 3, "빈자리 없는 집": 4}
@export var audit_view_max: int = 3
@export var audit_walk_base: int = 20
@export var audit_walk_step: int = 4
## 7일 밤: 저녁 식사 좋은 답 하나 +7 (최대 20) · 쉼 10 · 몰래 사냥 30% 들킴 (0점 · 의심 +20)
@export var audit_dine_answer: int = 7
@export var audit_rest_score: int = 10
## 감찰 이야기 (C-136, 임시): 신분 확인을 틀림 · 붉은달 성 질문에 일부러 나쁜 답 → 의심 +
@export var audit_identity_suspicion: int = 15
## 남작의 사자가 오는 날 (새벽 소식 뒤)
@export var audit_envoy_day: int = 4
## 감찰 선택 (C-137, 임시): 5일 피난민 행렬 (모두 받으면 의심 +8 · 셋이면 +4 · 기분 ±3 n일) · 진단서 금화 · 6일 밤 상자를 못 치우면 의심 +
@export var audit_refugee_day: int = 5
## 6일 저녁 식탁 연습 (가문 공부 셋을 한 번에)을 마치면 의심 −
@export var audit_study_cut: int = 8
@export var refugee_suspicion_all: int = 8
@export var refugee_suspicion_some: int = 4
@export var refugee_mood: int = 3
@export var refugee_mood_days: int = 3
@export var audit_note_gold: int = 20
@export var audit_trap_day: int = 6
## 마을이 텅 빈 새벽에 세바스가 데려오는 둘의 밥과 움막 값
@export var refill_grain: int = 10
@export var refill_wood: int = 15
## 수다쟁이를 요리사로 앉히면 한 번
@export var cook_talk_suspicion: int = 6
@export var audit_trap_suspicion: int = 10
## 영지를 키울 이유 (C-138, 임시): 6일 우물 옆 기침 (기분 ±3 · 치료소가 이미 있으면 +2, n일)
@export var reason_cough_day: int = 6
@export var reason_cough_mood: int = 3
@export var reason_cough_had_mood: int = 2
@export var reason_cough_days: int = 3
## 등급 (8일 06:00): S 90↑ · A 70↑ · B 50↑ · C 그 아래, 금화
@export var audit_grade_s: int = 90
@export var audit_grade_a: int = 70
@export var audit_grade_b: int = 50
@export var audit_grade_gold: Dictionary = {"S": 160, "A": 100, "B": 60, "C": 0}
@export var dine_suspicion: int = 20
@export var refuse_suspicion: int = 10

## 거짓말 한 줄기 (LieThread): 물음이 나오는 날 · 말이 맞음 의심 − · 어긋남 + · 해 질 녘까지 안 만남 + · 거울 값
@export var lie_days: Dictionary = {"window": 2, "wine": 3, "mirror": 6}
@export var lie_match_cut: int = 2
## 2일의 첫 물음이 보이는 때 (06:00부터 분, 13:00)
@export var lie_first_minute: int = 420
@export var lie_slip_suspicion: int = 4
@export var lie_miss_suspicion: int = 3
@export var lie_mirror_gold: int = 20
## 어젯밤 나쁜 짓의 반응: 웃어넘김 의심 − · 겁을 줌 의심 − (저울 −)
@export var lie_react_cut: int = 3
@export var lie_hard_cut: int = 6
@export var lie_hard_scale: int = 12
@export var lie_soft_scale: int = 6
## 고민거리 (임시): 웃어넘김 · 겁을 줌 → 모두 기분 (3일) · 남은 물건을 챙김 → 물건과 의심
@export var lie_soft_mood: int = 3
@export var lie_hard_mood: int = -4
## 이야기 (LieThread.REACTS 차례)마다 챙기는 물건: 짐 속 빵 · 칼 두 자루 · 켜 둔 판자 / 구리 주전자 · 신발은 지나가는 상인이 사 감 (임시)
@export var lie_take: Dictionary = {"witness": [{"food": 8}, {"steel": 2}, {"plank": 10}], "drank": [{"gold": 20}, {"gold": 20}]}
@export var lie_take_suspicion: int = 5
## 첫날과 다른 핑계를 대면 마을이 그 핑계에 맞춰 챙겨 주는 것 (ChoiceFx). 의심 · 남작의 귀와 맞바꿈 (임시)
@export var lie_gifts: Dictionary = {"sick": {"food": 6}, "pray": {"mood": 3}, "sleep": {"fatigue": -12}}
## 공포의 길 (RulePath): 이득도 대가도 영지민에게서
## 의심 40 · 70에서 이득과 대가가 함께 커짐: [0 ~ 39, 40 ~ 69, 70 ~]. 근무 시간 +2 · 피로 +6은 「늦은 근무」 값 (late_shift_*)
@export var fear_band: PackedInt32Array = PackedInt32Array([40, 70])
@export var fear_eff: Array[float] = [0.15, 0.25, 0.35]  # 일하는 사람마다 효율 (생산 · 공사)
@export var fear_blood: PackedInt32Array = PackedInt32Array([6, 7, 9])  # 새벽마다 거두는 피의 합 (겁에 질리지 않은 사람 한 명에 1까지)
@export var fear_shut: PackedInt32Array = PackedInt32Array([1, 1, 2])  # 문을 더 잠그는 사람
@export var fear_word: PackedInt32Array = PackedInt32Array([2, 3, 4])  # 새벽마다 오르는 의심 (밀고)
@export var fear_levy: Dictionary = {"plank": 3, "brick": 3, "food": 2}  # 겁에 질린 사람 하나마다 그 집에서 거두는 것
@export var fear_flee: float = 0.3  # 의심 70부터 새벽에 한 명이 달아날 확률
@export var fear_flee_suspicion: int = 5
## 2단계 승급: 영지민이 이만큼이면 되고, 표에서 모자란 한 명마다 피를 더 냄
@export var fear_stage_residents: int = 8
@export var fear_stage_blood: int = 6
## 10일부터 이틀 밤의 옆길 (보통은 서쪽 늑대): 자애 = 숨겨 준 마을 사람이 잡혀감 · 공포 = 밀고하러 나선 사람.
## site 자리 · enemies · level · mult [HP, 공격력] · after 이긴 자리에서 하나를 고름 (suspicion · blood · residents 그 밤에, baron 결전 셋째 판 적 HP 배율) · miss 이틀을 넘기면 (suspicion · lost 영지민)
@export var road10: Dictionary = {
	"love": {"site": "e_t2", "enemies": "road_patrol|crossbowman|road_patrol", "level": 6, "mult": [0.6, 0.75],
		"after": {"home": {"suspicion": -10}, "guide": {"suspicion": 4, "baron": 0.88}}, "miss": {"suspicion": 6, "lost": 1}},
	"fear": {"site": "s_t2", "enemies": "road_patrol|silver_monk|road_patrol", "level": 6, "mult": [0.6, 0.75],
		"after": {"drink": {"blood": 10, "suspicion": -6}, "letter": {"baron": 0.88}}, "miss": {"suspicion": 14, "lost": 0}},
}
@export var road10_nights: int = 2
## 5일 피난민: 모두 · 사제만 빼고 · 돌려보냄 → 저울
@export var refugee_scale: Dictionary = {"all": 12, "no_priest": 4, "away": -20}
## 요나스의 가족: 사실을 말함 + · 노자 · 살려 준 가족의 소문 − · 살려 준 사람에게 말함 + (두 사람 기분 +)
@export var lie_truth_suspicion: int = 8
@export var lie_send_gold: int = 20
@export var lie_spared_cut: int = 4
@export var lie_hint_suspicion: int = 3
@export var lie_known_mood: int = 8
## (임시) 못 봤다고 하면 한나 기분 · 말하면 한나가 뜬 장갑에 모두 기분 · 돌려보내면 의심 − · 살려 준 사람에게 말하면 요나스가 쌓아 두는 판자
@export var lie_lied_mood: int = -6
@export var lie_truth_mood: int = 4
@export var lie_send_cut: int = 4
@export var lie_known_plank: int = 12
## 불빛 속 낚아채기가 한 밤에 이만큼이면 멀리서 본 사람이 생김 · 그 이야기는 며칠에 한 번
## 첫 움막이 이 칸 안이면 창에서 영주 집 뒷문이 보임 · 그때 말이 어긋나면 더 붙는 의심
@export var lie_door_cells: int = 12
@export var lie_door_suspicion: int = 3
## 6일 손거울: 첫날 한 말을 지키면 비춰 보게 됨
@export var lie_trap_suspicion: int = 3
## 10일 남작이 보낸 의사 (누구나 겪음): 대신 막아 줌 · 진짜로 짚게 함 (결전 첫 판 적 −1) · 돌려보내는 금화와 그 의심 · 안 만남
@export var late_eyes_cover: int = 9
@export var late_eyes_scare: int = 18
@export var late_eyes_gold: int = 150
@export var late_eyes_bribe: int = 5
@export var late_eyes_miss: int = 14
## 자애: 온종일 줄을 선 마을의 피로 · 공포: 진짜로 짚게 했을 때의 의심 (임시)
@export var late_eyes_queue: int = 10
@export var late_eyes_fear: int = 12
## 감찰 뒤 문 앞의 사람들 (LateDays, 임시): 저울 · 바르그의 선금 · 위험한 말의 의심 · 어린 병사의 피 · 기분 · 피로
@export var late_scale: int = 8
@export var late_coin: int = 60
@export var late_risk: int = 3
@export var late_blood: int = 10
@export var late_mood: int = 5
## 어린 병사를 마신 뒤 목도리가 남긴 의심 · 니코의 진군 북에 깨는 마을의 피로 (임시)
@export var late_drink_suspicion: int = 5
@export var late_drum: int = 6
@export var late_rest: int = 15
## 7일 식탁에서 말을 바꿈
@export var lie_table_suspicion: int = 8

@export_group("갈림길 면접 (residents.md 9장, C-020)")
## 감찰 통과 뒤 7일 +2 · 감찰관을 저녁 식사에 초대했으면 5일 −2 (감찰 다음 날부터)
@export var gate_pass_bonus: int = 2
@export var gate_pass_days: int = 7
@export var gate_dine_penalty: int = 2
@export var gate_dine_days: int = 5
## 새 이야기 (C-308): 날마다 아침에 정해진 수가 옴 (1일부터, 5일은 피난민 행렬이 따로). 표가 끝난 뒤에는 gate_plan_after명
## 자애의 길 +1 · 의심이 높거나 얼어붙은 마을 −1. 집이 없어도 옴 (C-339)
@export var gate_plan: PackedInt32Array = [0, 1, 2, 1, 0, 1, 0, 2, 2, 3, 2, 0]
@export var gate_plan_after: int = 2
@export var gate_plan_why: Dictionary = {2: "소문을 들은", 3: "살 곳을 찾는", 4: "남작령에서 도망쳐 온", 6: "치료소 소문을 들은", 8: "감찰을 통과했다는 소문을 들은", 9: "환자를 데려온", 10: "장날을 보러 온", 11: "눌러살려는"}
## 지원자는 온 때부터 이 시간까지만 기다림 (벌 없이 떠남, 1일 떠돌이는 안 떠남) · 떠나기 몇 시간 전부터 알릴지 (C-296)
@export var gate_wait_hours: int = 24
@export var gate_wait_warn_hours: int = 3
## 돌려보낸 동료(특별 지원자)는 이만큼 뒤 면접에 다시 옴 (볼크 2일 → 4일)
@export var gate_companion_retry_days: int = 2
## 수상한 지원자: 이 날부터 하루 이 확률로 한 명
@export var suspicious_from_day: int = 2
@export var suspicious_chance: float = 0.5

@export_group("교단의 진격 (crusade.md, C-050)")
## 의심 100: 이 날 전엔 처음 한 번 「공공연한 비밀」 → open_secret_reset, 그 뒤 99에서 멈춤. 이 날부터는 그날 밤 교단의 진격
@export var hunters_from_day: int = 8
## 칙령 태그 보너스 (EdictSet.BONUS의 글과 맞출 것): 피 2장 피 + · 번영 2장 생산 + · 군림 2장 저울의 이로운 효과 × · 그림자 3장 새벽 의심 − · 번영/군림 3장 새벽 저울 ±
@export var edict_blood2_pct: float = 0.15
@export var edict_prosperity2_pct: float = 0.1
@export var edict_dominion2_scale: float = 1.5
@export var edict_shadow3_suspicion: int = 3
@export var edict_title_scale: int = 2
## 칙령 둘째 수치 (cards.csv에 자리가 없는 것): 피의 연회 문턱 (영지 피) · 황금 장부 금화 단위 · 길드 헌장 ★3 한 명의 파티 공격력 % · 자진 헌납 피
@export var edict_feast_blood: int = 15
@export var edict_gold_step: int = 100
@export var edict_charter_attack: float = 1.0
@export var edict_tribute_blood: int = 1
@export var open_secret_reset: int = 60
## 이 값 이상이면 아침 예고 한 줄 · 진 뒤 N일 동안은 안 옴 (99에서 멈춤)
@export var hunters_warn: int = 80
@export var hunters_rest_days: int = 3
## 준비: 피의 결계 (1웨이브 −1명) · 교회에 헌금 (2웨이브 사제 없음)
@export var hunters_barrier_blood: int = 20
@export var hunters_donation_gold: int = 100
## 준비 (C-057): 함정 판자 20 · 철 10 (웨이브마다 앞줄 출혈) · 동료 모두 부르기 (감독 멈춤 → 예비 칸) · 민병 (통치 저울 자애의 길 2칸 · 성녀 영주 3칸, C-157)
@export var hunters_trap_plank: int = 20
@export var hunters_trap_iron: int = 10
## 방어선 = 영주 집 가운데에서 이 반경(칸) 안의 방어 시설만 싸움에 들어옴
@export var defense_radius: float = 16.0  # C-178: 칸 2배
## 적 레벨 (영지 단계 1 · 2 · 3, C-004 임시) · 교단 심판관 최대 수
## 교단의 진격 적 레벨 (C-119): 핵심부 레벨 12 + 2 — 승률 약 5%, 사실상 「들킨 영주」로 끝
@export var hunters_level: int = 14
@export var hunters_knight_max: int = 3
## 결과 (막은 웨이브 0 · 1 · 2 · 3): 의심 → · 반파 · 전소 · 떠나는 영지민 (2 = 2명, 1 = 5% 최소 3, 0 = 10%) · 영지 공포
@export var hunters_suspicion_after: PackedInt32Array = PackedInt32Array([60, 60, 60, 40])
@export var hunters_leave_pct: PackedFloat32Array = PackedFloat32Array([0.10, 0.05, 0.0, 0.0])
@export var hunters_leave_min: PackedInt32Array = PackedInt32Array([1, 3, 2, 0])
## 진격 결과 (지킨 웨이브 0 · 1 · 2 · 3) → 통치 저울 − (C-157)
@export var hunters_scale: PackedInt32Array = PackedInt32Array([10, 5, 0, 0])
## 0웨이브 (또는 사냥을 나감): 다음 밤 영주 최대 HP −N%
@export var hunters_zero_lord_hp_pct: int = 30
## 이기면: 피 (단계 1 · 2 · 3) · 은 조각 · 영지민 기분 +N (N일)
@export var hunters_win_blood: PackedInt32Array = PackedInt32Array([20, 30, 40])
@export var hunters_win_silver: int = 3
@export var hunters_win_mood: int = 5
@export var hunters_win_mood_days: int = 3
## 불탈 건물 찾는 반경 (영주 집에서, 「창가의 눈빛」과 같은 10칸) · 전소한 창고가 잃는 몫 · 다시 짓는 비용 비율
@export var hunters_store_loss: float = 0.3
@export var hunters_rebuild_ratio: float = 0.5
## 정비 (C-057): 반파 건물 · 부서진 시설은 원래 재료의 이만큼으로 고치는 공사 (그동안 일 멈춤)
@export var hunters_repair_ratio: float = 0.3

@export_group("의심 (residents.md 10장, C-020)")
## 하루 끝 자연 감소. 우물을 처음 지으면 −5
@export var suspicion_decay: int = 2
## 남작의 눈: 감찰이 끝난 이 날부터는 저절로 식지 않고 (자애만 sus_decay만큼 식음) 새벽마다 이만큼 오름 → 낮추려면 손을 써야 함 (헌금 · 심부름 · 재판)
@export var suspicion_watch_day: int = 8
@export var suspicion_watch: int = 3
## 남작의 눈이 있는 동안 의심이 이 값부터면 할 일 상자에 [헌금] 줄이 뜸
@export var suspicion_todo_from: int = 40
@export var suspicion_well: int = 5
## 영주의 동상 (C-044): 처음 지으면 의심 −10 (한 번만)
@export var suspicion_lord_statue: int = 10
## 4일부터: 🦇 뱀파이어 건물 한 채마다 +5 · 교수대 +5 · 처형 +10 · 사혈 한 번 +1
@export var suspicion_vampire_building: int = 5
@export var suspicion_gallows: int = 5
@export var suspicion_execution: int = 10
@export var suspicion_donation: int = 1

@export_group("사람 · 장인 · 설계도 (C-054)")
## 영지민 솜씨 ★은 올 때 정해진 그대로 (C-330). 일하며 ★이 오르는 일은 없음
## ★1 · ★2 영지민의 일 속도 덤 (관리인 「스승」, ★3 값까지만)
@export var apprentice_speed: float = 1.2
@export var apprentice_star_max: int = 2
## C-258: 가장 높은 솜씨 ★마다 이름 (이름 옆 글자 · 움막 · 판자집 −5). 장인의 솜씨 ★ · 손재주 특성은 ★4까지
@export var rank_names: Dictionary = {3: "숙련공", 4: "달인", 5: "장인"}
@export var artisan_skill: int = 5
@export var handy_max: int = 4
## 장인 ★5 (밤의 전리품 「찾아온 사람」으로만, 한 종류 한 명, 솜씨 = artisan_skill): 종류 → [이름, 맞는 건물, 솜씨]. 맞는 건물에 앉으면 「명품」
@export var artisans: Dictionary = {"forge_master": ["드워프 화덕장이", "smelter", "smith"], "builder": ["떠돌이 건축가", "carpenter", "smith"],
	"clerk": ["몰락한 귀족 서기", "tax_office", "int"], "nun": ["교회 탈주 수녀", "herb_hut", "int"], "were_hunter": ["늑대인간 어부", "fishing_hut", "farm"],
	"miller": ["제분 장인", "mill", "farm"], "crone": ["숲의 노파", "lumber_yard", "wood"]}
## 명품 효과: 세금 +50% · 수녀 하루 의심 −3 · 숲지기 나무 자람 ×3
@export var masterwork_tax: float = 0.5
@export var nun_suspicion: int = 3
## 설계도 건물: 용광로 철 ×1.5 · 강화 비용 −30% / 피의 분수는 효과 없음 (C-109) / 영주의 연회장 7일마다 기분 +10 · 의심 −10
@export var furnace_iron: float = 0.5
## 짝이 되는 건물이 서 있어야 보상으로 나오는 설계도 (C-307): 설계도 → 건물
@export var blueprint_needs: Dictionary = {"blast_furnace": "smelter"}
## 피의 분수: 새벽마다 피 (C-307)
@export var fountain_blood: int = 5
@export var furnace_enhance_cut: float = 0.3
@export var feast_every: int = 7
@export var feast_mood: int = 10
@export var feast_suspicion: int = 10

@export_group("의심 · 통치 (C-057)")
## 단계 경계: 평온 0~29 · 소문 30~59 · 감시 60~79 · 수배 80~99 · 발각 100
@export var suspicion_stages: PackedInt32Array = PackedInt32Array([30, 60, 80, 100])
## 성장: 하루 영지민 수 ÷ 이 값 (내림)
@export var suspicion_growth_per: int = 20
## 교회 헌금 (서재, 하루 1번, 2일부터): 단계별 금화 → 의심 −10
@export var tithe_gold: PackedInt32Array = PackedInt32Array([50, 80, 120, 120])
@export var tithe_value: int = 10
@export var tithe_from_day: int = 2
## 마녀 재판: 의심 60↑가 처음 된 다음 날 새벽 제안, 18:00 우물 앞, 7일에 1번. −30 (수다쟁이 · 신앙심 −40), 세 번째부터 절반. 공포 +10, 기분 −5 (3일)
@export var trial_value: int = 30
@export var trial_value_gossip: int = 40
@export var trial_every: int = 7
@export var trial_mood: int = 5
@export var trial_mood_days: int = 3
@export var trial_minute: int = 720
## 가짜 뱀파이어 사냥: 의심 50↑, 밤 ⚔ 짐승 핀 이긴 뒤 +60분 → 다음 날 −20 (수배 −10). 밤 1번 · 7일에 2번
@export var fake_hunt_from: int = 50
@export var fake_hunt_value: int = 20
@export var fake_hunt_value_wanted: int = 10
@export var fake_hunt_minutes: int = 60
@export var fake_hunt_per_week: int = 2
## 밀고 (공포의 길 · 얼어붙은 마을, 새벽): 태도 「원망」 영지민마다 5% (얼어붙은 마을 ×2) → 의심 +10 · 그 사람 떠남 (C-158)
@export var informant_chance: float = 0.05
@export var informant_value: int = 10
## 장날 값: 소문 이상 +10% (면접 지원자는 의심 10구간 suspicion_bands, C-161)
@export var market_rumor_markup: float = 0.1

@export_group("의심 10구간 (C-161, residents.md 10장)")
## 겁에 질려 일을 못 하는 벌 (shut)은 이 날부터 · 영지민이 이만큼 될 때부터: 안내를 따라가는 처음 며칠, 넷뿐인 일손에서 하나가 빠지면 고장처럼 보임
@export var shut_from_day: int = 5
@export var shut_from_people: int = 10
## 구간 = 의심 ÷ 10 (0~9, 100은 10). 줄 하나 = 구간 하나 (0~9). 값은 임시 (C-004). 키:
##   mood 영지민 기분 상시 (− 값은 저울 고마움↑이면 절반) · eff_pious 신앙심 특성 효율 · eff_all 모두 효율 (공포의 길↓은 안 받음)
##   leave 「기분 band_leave_mood↓」 영지민이 하루에 떠날 확률 (공포의 길↓은 떠남 대신 밀고) · leave_max 하루 최대 가족 수 (0 = 끝 없음)
##   shut 하루에 겁에 질려 일을 못 하는 사람 수 (10↑부터 눈에 보이게) · applicants 면접 지원자 (4일부터) · chatter 말풍선 열쇠 ("" = 의심 말 없음) · market_items 장날 물건 +
@export var suspicion_bands: Array[Dictionary] = [
	{"mood": 3, "applicants": 1, "chatter": "sus0", "market_items": 1},
	{"shut": 1, "market_items": 1},
	{"shut": 1, "applicants": -1},
	{"shut": 1, "applicants": -1, "eff_pious": -0.05, "chatter": "sus1"},
	{"shut": 1, "applicants": -1, "eff_pious": -0.05, "chatter": "sus1"},
	{"shut": 2, "applicants": -1, "mood": -3, "eff_pious": -0.05, "chatter": "sus1"},
	{"shut": 2, "applicants": -1, "mood": -3, "eff_pious": -0.05, "chatter": "sus2"},
	{"shut": 3, "mood": -5, "eff_pious": -0.05, "leave": 0.1, "applicants": -1, "chatter": "sus2"},
	{"shut": 3, "mood": -5, "eff_all": -0.1, "leave": 0.1, "applicants": -1, "chatter": "sus3"},
	{"shut": 3, "mood": -8, "eff_all": -0.1, "leave": 0.2, "leave_max": 2, "applicants": -2, "chatter": "sus3"},
]
## 떠남 후보: 기분 이 값↓ · 저울 이 값↑이면 기분 − 절반 (고마움) · 저울 이 값↑이면 「경애」 · 「숭배」는 기분 − · 효율 − · 떠남을 안 받음 (자애의 길)
@export var band_leave_mood: int = 30
@export var band_half_scale: int = 20
@export var band_exempt_scale: int = 30
## 남작의 보고서 (70↑, 한 번): 감찰 전이면 감찰 「의심」 판정 기준 − · 최후통첩 (90↑ 처음 새벽 한 번): 모든 영지민 기분 − (일)
@export var baron_report_from: int = 70
@export var baron_report_audit: int = 10
@export var ultimatum_from: int = 90
@export var ultimatum_mood: int = 3
@export var ultimatum_days: int = 3
## 늑대 거래 (60↑, 서재, N일에 한 번): 피 → 그 밤 서 영지 시야 +1칸 또는 서 전투 한 번 늑대 지원 · 늑대 굴 피난 (80↑, 런에 한 번): 피 → 예고된 교단의 진격 하루 미룸
@export var wolf_trade_from: int = 60
@export var wolf_trade_every: int = 3
@export var wolf_trade_blood: int = 20
## 늑대 거래 첫 제안 (C-162 구간 사건)을 받아들인 뒤 첫 거래 피
@export var wolf_trade_first_blood: int = 10
@export var wolf_den_from: int = 80
@export var wolf_den_blood: int = 50
## 현상 수배서 (80↑): 잡으면 금화 + · 조각 1, 조각 N개를 태우면 의심 −
@export var bounty_from: int = 80
@export var bounty_gold: int = 15
@export var bounty_scraps_burn: int = 3
@export var bounty_burn_value: int = 15
## 남작의 끄나풀 (40↑): 잡으면 다음 새벽 의심 −
@export var spy_from: int = 40
@export var spy_value: int = 5

@export_group("통치 저울 (C-157, residents.md 10-2장)")
## 저울 하나 −100 (공포) ~ +100 (자애), 새 게임 0. 새벽마다 0 쪽으로 scale_drift
@export var scale_drift: int = 1
## 7단계 (아래 경계 min부터, 낮은 쪽 먼저). 빈 키 = 효과 없음. 키:
##   eff 효율 (− 쪽은 건물 전체, + 쪽은 태도 「겁먹음」 영지민만, C-158) · sus_gain 의심 오름 배율 차 (−0.3 = −30%) · applicants 면접 지원자 · no_leave 못 떠남 · inform 밀고 확률 배율 (0 = 밀고 없음)
##   mood_cap 기분 최대 · no_chatter 혼잣말 없음 · tax · donation 세금 · 사혈 + · haggle 상인 값 −
##   gaze_minutes 창가의 눈빛 시간 + · work_end 근무 끝 (분) + · leave_days 떠나기 기준 +일
##   checkup_mood 치료소 사혈 기분 + · sus_decay 의심 하루 감소 (없으면 suspicion_decay, suspicion_watch_day부터는 0) · donate_no_mood 사혈 기분 안 상함
##   militia 진격 민병 칸 (태도 「경애」 영지민 수까지, C-158) · embrace 의심 100 날 한 번 이 값으로 · no_trial 마녀 재판 못 함 · hospital_slots 병원 (2레벨부터) 사혈 자리 + · volunteer_mood 자원 사혈 기분 +
@export var scale_stages: Array[Dictionary] = [
	{"stage": -3, "min": -100, "name": "얼어붙은 마을", "icon": "☠", "applicants": -1, "no_leave": true, "inform": 2.0, "mood_cap": 70, "no_chatter": true,
		"tax": 0.15, "donation": 0.15, "haggle": 0.2},
	{"stage": -2, "min": -69, "name": "공포의 길", "icon": "☠", "applicants": -1, "no_leave": true, "inform": 1.0, "tax": 0.1, "donation": 0.1, "haggle": 0.2},
	{"stage": -1, "min": -19, "name": "엄격", "icon": "", "gaze_minutes": 60, "work_end": -60},
	{"stage": 0, "min": -9, "name": "보통", "icon": "", "sus_gain": -0.1},
	{"stage": 1, "min": 15, "name": "고마움", "icon": "♥", "leave_days": 1, "checkup_mood": 2},
	{"stage": 2, "min": 30, "name": "자애의 길", "icon": "♥", "sus_decay": 3, "applicants": 1, "donate_no_mood": true, "militia": 2},
	{"stage": 3, "min": 70, "name": "성녀 영주", "icon": "♥", "sus_decay": 3, "applicants": 1, "donate_no_mood": true, "militia": 3,
		"embrace": 90, "no_trial": true, "hospital_slots": 2, "volunteer_mood": 2},
]
## 하루 (새벽): 굶주린 영지민이 있으면 − · 노숙 0 · 굶주림 0이면 + · 기분 평균 scale_mood_at↑ + · 떠나려는 사람을 보내 줌 +
@export var scale_hungry_day: int = 1
@export var scale_fed_day: int = 1
@export var scale_mood_day: int = 1
@export var scale_mood_at: int = 70
## 포로 (첫 포로 뒤): 교수대 세움 − (철거 +) · 처형 − · 심문 − · 풀어 줌 +
@export var scale_gallows: int = 10
@export var scale_execute: int = 10
@export var scale_interrogate: int = 2
## 마녀 재판 − · 사혈 짜내기 한 날 − · 광장 축제 + · 「가볍게」 사혈 N명마다 +
@export var scale_trial: int = 15
@export var scale_squeeze_day: int = 2
@export var scale_festival: int = 3
@export var scale_checkup_every: int = 5
@export var scale_checkup: int = 1
## 옛 공포 출처를 저울로 옮긴 것 (C-157 임시, C-004): 포로가 굶어 · 짜여 죽음 · 영지민을 구울로 · 혈족 의식 · 억지 혈족
@export var scale_prisoner_died: int = 1

@export_group("저울과 게임 연결 (C-160, 임시)")
## 공포의 길의 늦은 근무 (TerritoryLogic.works_late): 근무 끝 + 분 · 일한 사람 피로 하루 +
@export var late_shift_minutes: int = 120
@export var late_shift_fatigue: int = 6
## 자애 쪽 「자발적 일손」 · 공사 거들기: 저울이 이 값 이상이면 매 시각 노는 영지민 1명이 빈 칸에 스스로 앉음 · 대성공 + · 건축공이 짓는 현장마다 노는 영지민 1명이 거들면 공사 속도 +
@export var volunteer_scale: int = 30
@export var volunteer_crit: float = 0.05
@export var helper_build_bonus: float = 0.2
## 스스로 앉을 때 머리 위 말 (가안)
@export var volunteer_line: String = "제가 해 볼게요!"

@export_group("저울 사건 (C-159, day-events.md 9장)")

@export_group("의심 구간 사건 (C-162, day-events.md 8-1장)")
## 의심 사건(8장)과 같은 「하루 0~1개」 자리를 나눠 씀. 이 날부터 (1~3일 감찰 기간엔 안 나옴) · 같은 사건은 N일에 한 번 · 창 시각 (06:00부터 분, 사건마다 from · to로 바꿈)
## 자리 나누기: 예고된 순회 수사가 먼저 → 의심 사건 확률(secret_event_chances)이 맞은 날, 구간 사건 후보가 있으면 그중 하나 · 없으면 옛 의심 사건 (C-004 131)
@export var band_event_from_day: int = 4

@export_group("영지민 태도 (C-158, residents.md 4-1장)")
## 태도는 저장하지 않고 기분 + 저울 + 특성으로 매번 계산 (ResidentBook.attitude). 기분 경계는 위 mood_low (30) · leave_mood (15)를 같이 씀
## 경애: 기분 이 값↑ · 저울 이 값↑ (신앙심 깊음은 _pious↑)
@export var attitude_adore_mood: int = 70
@export var attitude_adore_scale: int = 30
@export var attitude_adore_scale_pious: int = 60
## 눈치: 기분 이 값↓ · 저울 attitude_wary_scale ~ (attitude_fear_scale + 1) (−20 ~ −49)
@export var attitude_wary_mood: int = 40
@export var attitude_wary_scale: int = -10
## 겁먹음 · 원망: 저울 이 값↓ (겁쟁이는 겁먹음만 _coward↓부터). 원망 = 기분 mood_low↓ (30↓), 겁먹음 = 그 위
@export var attitude_fear_scale: int = -20
@export var attitude_fear_scale_coward: int = -15
## 경애 효율 + · 겁먹음: 영주 집 gaze_radius칸 안에서 걷는 속도 ×(1 + 이 값)
@export var attitude_adore_eff: float = 0.05
@export var attitude_scared_walk: float = 0.3

@export_group("아이 (residents.md 8장, C-020)")

@export_group("건설 시간 (buildings.md 2-0, C-020)")
## 건축공 한 명이 짓는 시간 (buildings.csv build_seconds = 게임 분, 크기 기준 60 ~ 480 (C-153), 건축 솜씨 ★ 배율로 나눔, C-059): 업그레이드 = 건물 시간 × 1.5 (2레벨) · × 2 (3레벨)
@export var upgrade_time_mult: Dictionary = {2: 1.5, 3: 2.0}

@export_group("식당과 조리 (residents.md 7-3, C-024)")
## 배고프면 알아서: 포만감이 식사 기준 아래면 하던 일을 마치고 먹으러 감 (먹는 데 N분 + 걷기).
## 식사 기준은 영주 지침 (C-116): 처음 값 eat_below, HUD [−][+]로 meal_line_min ~ max, meal_line_step씩
@export var eat_below: int = 50
## 포만감이 이 아래면 요리 · 공사 도중에도 멈추고 먹으러 감 (C-307, 진행은 남음)
@export var eat_now_below: int = 30
@export var meal_line_min: int = 30
@export var meal_line_max: int = 80
@export var meal_line_step: int = 10
@export var eat_minutes: int = 20
## 짓기 · 치우기를 하다가 다른 쪽으로 자리를 옮기는 간격 (분)
@export var work_turn_minutes: int = 30
## 새로 온 사람 (면접 · 구출 · 이주 · 노예)은 이 포만감으로 옴 ("먼 길을 왔습니다"). 시작 5명은 70
@export var new_arrival_satiety: int = 50
## 포만감이 줄어드는 양 (시간당): 깨어 있으면 −3, 자면 −1
@export var satiety_awake_hour: int = 3
@export var satiety_sleep_hour: int = 1
## 식량 재료 이름
@export var ingredient_names: Dictionary = {"grain": "곡식", "fish": "생선", "meat": "고기", "fruit": "과일", "flour": "밀가루", "smoked": "훈제 고기"}
## 들어온 뒤 이만큼 날이 지나면 상함 (곡식 · 밀가루 · 훈제 고기는 안 상함)
@export var spoil_days: Dictionary = {"fish": 1, "meat": 1, "fruit": 3}
## 날것 (식당 음식이 없을 때): 포만감 · 기분 기억 · 배탈 확률
@export var raw_food: Dictionary = {"fruit": {"satiety": 15}, "grain": {"satiety": 5, "memory": "raw_grain"},
	"fish": {"satiety": 20, "sick": 0.3}, "meat": {"satiety": 20, "sick": 0.3}}
## 날것을 먹는 순서 (과일 다음): 포만감 큰 것부터
@export var raw_order: PackedStringArray = PackedStringArray(["meat", "fish", "grain"])
## 배탈: N분 일 못 함 (집에서 누움) · 피로 +N · 기분 −5 「배탈」 (1일)
@export var sick_minutes: int = 240
@export var sick_fatigue: int = 20

@export_group("영지민 부상")
## 다칠 수 있는 일터 · 이 피로부터 (녹초) · 실제로 일한 1시간마다 확률. 하루에 영지 전체에서 한 명까지 (모두 임시)
@export var hurt_buildings: PackedStringArray = PackedStringArray(["lumber_yard", "quarry", "mine", "sawmill"])
@export var hurt_fatigue: int = 60
@export var hurt_chance: float = 0.02
## 치료를 못 받으면 다친 때부터 N분 뒤에 저절로 나음 · 치료소 레벨마다 치료 분 (약초사 지능 ★1) · 다쳐 있는 동안 기분
@export var hurt_rest_minutes: int = 1800
@export var hurt_treat_minutes: Array[int] = [120, 60, 30]
@export var hurt_mood: int = -5

@export_group("복지 · 장식 (C-044)")
## 치료소 → 병원 → 대병원 (id herb_hut): 주인이 있으면 하루 사혈 자리 (레벨별, 주인 효율과 상관없음) · 「가볍게」는 혈액량 이만큼 이상만 · 혈액량 −N
@export var checkup_slots: Array[int] = [3, 6, 10]
@export var checkup_threshold: int = 80
@export var checkup_cost: int = 20
## 이 레벨부터 병원: 사혈 방침을 고름 · 영지민 건강 + · 성녀 영주 자리 + · 유지비
@export var hospital_level: int = 2
@export var hospital_health: int = 3
## 레벨마다 하루 유지비 금화가 다른 건물 (없으면 buildings.csv upkeep_gold)
@export var level_upkeep: Dictionary = {"herb_hut": [0, 4, 4]}
## 치료소: 주인이 앉은 치료소가 한 채라도 있으면 빈혈 영지민 혈액량 회복 × 이만큼
@export var anemia_heal_mult: float = 2.0
## 목욕탕: 근무가 끝나면 피로 높은 순으로 한 채에 N명 · 피로 −N · 그날 사혈 피 +N
@export var bath_visitors: int = 8
@export var bath_fatigue: int = 15
@export var bath_donation: float = 0.1
## 손님 자리 (C-213): 동시에 앉는 수 (건물 레벨별). 차면 문 앞에 온 순서대로 줄을 서서 기다림. 표에 없는 건물은 자리 제한 없음
@export var guest_seats: Dictionary = {"canteen": [6, 10, 16], "tavern": [4, 6, 8], "herb_hut": [1, 3, 4]}
@export var guest_seat_names: Dictionary = {"canteen": "식탁 자리", "tavern": "술자리", "herb_hut": "진료 자리"}
## 한 사람이 자리에 있는 시간 (분). 식당은 eat_minutes
@export var guest_minutes: Dictionary = {"tavern": 30, "herb_hut": 20}
## 선술집: 하룻저녁에 자리가 도는 횟수 → 손님 수 = 자리 × N (12 / 18 / 24명)
@export var tavern_rounds: int = 3
## 선술집: 주인이 있으면 근무가 끝난 영지민이 들름 (기분 낮은 순) · 기분 +N (기억 날 수, 2 = 다음 날까지)
@export var tavern_mood: int = 4
@export var tavern_mood_days: int = 2
## 기분이 나쁜 영지민이 밥을 먹고 들르는 곳 (ComfortVisits, 모두 임시): 한꺼번에 서는 사람 수 · 이 기분 아래면 감 · 보는 시간 (분) · 겁먹은 사람이 영주의 동상 앞에 서 있는 시간 · 기분과 날 (2 = 다음 날까지)
@export var look_seats: Dictionary = {"statue": 2, "fountain": 4, "lord_statue": 6}
@export var look_mood_below: int = 50
@export var look_minutes: int = 10
@export var look_minutes_scared: int = 5
@export var look_mood: int = 3
@export var look_mood_days: int = 2
## 메뉴 (C-130, buildings.md 3-1): 건물 레벨 = 메뉴 단계, kitchen = 만드는 건물 (없으면 식당 · "bakery" 빵집).
## input 재료 → out 인분, 포만감, 기분 +N (하루), 조리 분 (요리 ★1 · 효율 100%)
@export var recipes: Array[Dictionary] = [
	{"id": "porridge", "name": "귀리죽", "level": 1, "input": {"grain": 1}, "out": 2, "satiety": 20, "mood": 0, "minutes": 30},
	{"id": "grilled_fish", "name": "구운 생선", "level": 1, "input": {"fish": 1}, "out": 1, "satiety": 25, "mood": 0, "minutes": 30},
	{"id": "roast", "name": "고기 구이", "level": 1, "input": {"meat": 1}, "out": 1, "satiety": 30, "mood": 0, "minutes": 30},
	{"id": "smoked_roast", "name": "훈제 고기 구이", "level": 1, "input": {"smoked": 1}, "out": 1, "satiety": 30, "mood": 1, "mood_text": "훈제 고기", "minutes": 30},
	{"id": "fruit_compote", "name": "과일 졸임", "level": 1, "input": {"fruit": 2}, "out": 2, "satiety": 20, "mood": 1, "mood_text": "달콤한 것", "minutes": 30},
	{"id": "fish_stew", "name": "생선 스튜", "level": 2, "input": {"fish": 1, "grain": 1}, "out": 3, "satiety": 35, "mood": 3, "mood_text": "따뜻한 스튜", "minutes": 45},
	{"id": "meat_stew", "name": "고기 스튜", "level": 2, "input": {"meat": 1, "grain": 1}, "out": 3, "satiety": 40, "mood": 3, "mood_text": "든든한 스튜", "minutes": 45},
	{"id": "fruit_porridge", "name": "과일 귀리죽", "level": 2, "input": {"grain": 1, "fruit": 2}, "out": 3, "satiety": 30, "mood": 2, "mood_text": "달콤한 죽", "minutes": 45},
	{"id": "fruit_glazed_meat", "name": "과일 소스 고기", "level": 2, "input": {"meat": 1, "fruit": 1}, "out": 2, "satiety": 40, "mood": 2, "mood_text": "새콤한 고기", "minutes": 45},
	{"id": "bread", "name": "빵", "level": 1, "kitchen": "bakery", "input": {"flour": 1}, "out": 3, "satiety": 30, "mood": 0, "minutes": 40},
	{"id": "fruit_bread", "name": "과일 빵", "level": 1, "kitchen": "bakery", "input": {"flour": 1, "fruit": 1}, "out": 3, "satiety": 30, "mood": 2, "mood_text": "달콤한 빵", "minutes": 40},
	{"id": "fish_pie", "name": "생선 파이", "level": 2, "kitchen": "bakery", "input": {"flour": 1, "fish": 1}, "out": 3, "satiety": 40, "mood": 2, "mood_text": "바삭한 파이", "minutes": 60},
	{"id": "meat_pie", "name": "고기 파이", "level": 2, "kitchen": "bakery", "input": {"flour": 1, "meat": 1}, "out": 3, "satiety": 45, "mood": 3, "mood_text": "고기 파이", "minutes": 60},
]
## 조리 안 하는 음식: 세바스의 빵 (시작 · 할 일 보상)
@export var special_dishes: Dictionary = {"sebas_bread": {"name": "세바스의 빵", "satiety": 30, "mood": 2, "mood_text": "세바스의 빵"}}
## 좋아하는 음식을 먹으면 기분 +N (하루, C-059 6장)
@export var favorite_food_mood: int = 3
## 시작 음식 (C-130): 세바스의 빵 N인분 (영주 집에) + 곡식 N (마차에 실어 온 곡식 자루 = 귀리죽 30인분)
@export var start_bread: int = 8
@export var start_grain: int = 15
## 영주 집 빵 칸 (식당 · 빵집이 없을 때 음식이 들어가는 곳, C-063). 넘친 빵은 버림 (임시: 넘침 창 대신, C-004)
@export var castle_bread_cap: int = 30
## 목표량 (C-130 · C-307): 식당 · 빵집마다 「이 건물에 늘 n인분 쌓아 두기」. 새로 지으면 dish_target_default (「1일치」, 사람이 늘면 같이 늚) ·
## 하루치 = 사람 수 × dish_day_per_person (적어도 dish_target_min) · [−] [+] 한 번에 · Shift + 누르기
@export var dish_target_default: String = "day1"
@export var dish_day_per_person: float = 3.0
@export var dish_target_min: int = 10
@export var dish_target_step: int = 5
@export var dish_target_step_shift: int = 20
## 같은 음식을 N번 연속 먹으면 기분 −5 「또 ○○이야」 (하루)
@export var monotony_meals: int = 3
@export var monotony_mood: int = -5
## 솜씨 ★ 속도 (2026-12-08): 칸에서 하는 일은 맞는 솜씨 ★1 ×1, ★ 하나마다 +N (★5 = ×3). 솜씨 없으면 ×1. ★는 최대 skill_star_max
@export var skill_speed_per_star: float = 0.5
@export var skill_star_max: int = 5
## 요리 ★3 · 마르타는 가끔 1인분 더 「손이 큼」
@export var big_hand_chance: float = 0.2
## C-027: 1일 낮 장면 — 10:00 「지붕 밑에서 자고 싶어요」 (06:00부터 분) · 기분 「지붕이 생김」 · 14:00 늦게 도착한 지원자
@export var roof_minute: int = 240
@export var roof_mood: int = 5
@export var roof_mood_days: int = 3
@export var late_applicant_minute: int = 480
## C-068 해 질 녘 (06:00부터 분): 18:00 = 720 → 영주 식사 · 정해진 일 · 광장 축제 · 갈림길 횃불이 켜짐. 횃불은 04:00 (= 1320)에 꺼짐
@export var dusk_minute: int = 720
@export var gate_close_minute: int = 1320
## C-068 광장 축제: 광장이 있으면 18:00에 이 확률 · 22시에 해산 · 모인 사람 기분 「축제」 · 22:00 피로 · 영지 의심 · 공포
@export var festival_chance: float = 0.2
## 이날은 주사위 없이 반드시 물음 (선발대를 막은 다음 날의 잔치. 이야기가 밀리면 같이 밀림)
@export var festival_sure_day: int = 9
## 이날부터는 축제를 굴리지 않음 (1막 마지막 날)
@export var festival_last_day: int = 28
@export var festival_end_hour: int = 22
@export var festival_mood: int = 8
@export var festival_mood_days: int = 2
@export var festival_drunk_mood: int = 5
@export var festival_fatigue: int = -20
@export var festival_suspicion: int = -5
## C-068 고백 시간 (20시): 남녀가 있으면 1쌍 · 짝 없는 어른 N명마다 1쌍 더 · 최대 M쌍 · 기분 「고백」 · 같은 집 · 같은 일터면 뽑힐 확률 ×2
@export var confession_hour: int = 20
@export var confession_per: int = 6
@export var confession_max: int = 2
@export var confession_mood: int = 5
@export var confession_mood_days: int = 3
@export var confession_near_weight: int = 2
## C-068 고백한 다음 날 「같은 방」 바람이 먼저 나오는 시각 (06:00부터 분, 07:00 = 60)
@export var together_wish_minute: int = 60
## C-031 ② 바람: 약 N분에 하나 (동시 1개) · 들어주면 기분 · 식당이 먼 기준 · 지친 기준
@export var wish_every: int = 180
@export var wish_mood: int = 5
@export var wish_mood_days: int = 3
@export var wish_far: float = 30.0
@export var wish_tired: int = 60
## C-031 ⑥ 창가의 눈빛: 이날부터 · 하루 N번 · 영주 집 반경 · 효과 시간 (분) · 일 속도 · 의심
@export var gaze_from_day: int = 2
@export var gaze_per_day: int = 3
@export var gaze_radius: float = 20.0  # C-178: 칸 2배
@export var gaze_minutes: int = 240
@export var gaze_speed: float = 0.5
@export var gaze_suspicion: int = 3
## 목마른 영주 (C-032)면 눈빛 의심 × N
@export var gaze_thirsty_mult: int = 2
## 낮 시계 (C-118): 실제 1초 = 게임 N분 (06:00~18:00 = 실제 8분). 배속은 여기에 곱함
@export var minutes_per_second: float = 1.5

@export_group("영주 걷기 · 낮 햇빛 (C-017)")
## 첫 검은 장막탑은 무료 (0일 튜토리얼, 세바스의 선물)
@export var first_veil_free: bool = true

@export_group("영지 사건 전투 (C-017)")
## 늑대 떼: 숲(F)이 이 칸 안에 있는 농장 (2단계). 안 가면 그날 그 농장 산출 ×

@export_group("보라 늪 · 마녀의 집 (C-018)")


## 피로 단계 (C-052): 0 쌩쌩 · 1 지침 · 2 녹초 · 3 쓰러지기 직전
func fatigue_stage(fatigue: int) -> int:
	if fatigue >= fatigue_no_work:
		return 3
	if fatigue >= fatigue_exhausted:
		return 2
	if fatigue >= fatigue_tired:
		return 1
	return 0
