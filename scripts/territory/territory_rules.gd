class_name TerritoryRules
extends Resource
## 영지 규칙 수치 (territory.md, resources.md, buildings.md 7장, companions.md). data/territory/rules.tres에서 조정한다.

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
## 시작 피 9 (C-032 · C-064): 해 질 녘 출발 때 영주 식사. 1일 밤부터 사냥 피로 채움
@export var start_blood: int = 9
@export var start_happiness: int = 50

## 시작 재료 아이템
@export var start_items: Dictionary = {}

@export_group("자원 · 생산 (logistics.md, C-059 운반 없는 생산)")
## 영주 집 기본 상한 (C-059 1장): 자원마다. 창고 1채마다 buildings.csv storehouse storage만큼 더함 (레벨 · 채 수)
@export var cellar_storage: Dictionary = {"wood": 40, "stone": 40, "plank": 20, "brick": 20, "ore": 10, "steel": 10,
	"grain": 30, "flour": 30, "fish": 30, "meat": 30, "fruit": 30, "smoked": 30,
	"beast_sinew": 10, "ledger_scrap": 10, "faded_scripture": 10, "ore_husk": 10, "moon_herb": 10, "shadow_silk": 10, "moon_fang": 10, "soul_ash": 10, "votive_wax": 10, "mana_ore": 10, "rune_stone": 10, "alch_oil": 10, "mana_stone": 10, "arcane_ink": 10}  # 마법 재료 10 (C-112, 임시)
## 자원 바 묶음 칸 (C-079): 묶음 id → 그 안의 재고 자원 (펼침 목록 줄 순서). 피 · 금화는 칸 하나씩 (펼치지 않음).
## 식량 칸 숫자는 음식 인분 + 과일 (C-067), 목록은 먹을 것 (요리 · 빵 · 과일) + 재료. 새 자원은 여기 한 곳에 넣음 (없으면 「그 밖」)
@export var resource_groups: Dictionary = {"wood": ["wood", "plank"], "stone": ["stone", "brick"], "metal": ["ore", "steel"],
	"food": ["fruit", "grain", "flour", "fish", "meat", "smoked"],
	"magic": ["beast_sinew", "ledger_scrap", "faded_scripture", "ore_husk", "moon_herb", "shadow_silk", "moon_fang", "soul_ash", "votive_wax", "mana_ore", "rune_stone", "alch_oil", "mana_stone", "arcane_ink"]}
## 재료 길잡이 (C-169): 연구 재료 · 마법 재료 → 주 방향 한 글자 (연구 창 · 재료 툴팁 「빛바랜 경전 (남)」). 가공품 (마석 · 마법 잉크)은 없음. 자리 · 적은 쓰지 않음
@export var material_dir: Dictionary = {"beast_sinew": "서", "moon_herb": "서", "shadow_silk": "서", "moon_fang": "서", "ledger_scrap": "동", "alch_oil": "동",
	"faded_scripture": "남", "soul_ash": "남", "votive_wax": "남", "ore_husk": "북", "mana_ore": "북", "rune_stone": "북"}
## 시작 마을 (C-021 · C-059 · C-063): 영주 집(지도의 C 칸) 오른쪽에 다 지어진 채로 놓는 건물 = 건축소만 (창고 없음). 지도에 start_village가 있으면 그쪽 (성벽 지도: 3칸 띄움)
@export var start_village: Array[Dictionary] = [{"id": "carpenter", "x": 7, "y": 2}]  # C-178: 성 6×6 오른쪽 (왼쪽은 포탈)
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
## 검은 장막탑 (C-019) · 교리당 (C-099, 1막) · 마력 발전소 (C-170, 1막) · 나무 울타리 · 빗물통
@export var hidden_buildings: PackedStringArray = ["veil_tower", "school", "mana_plant", "fence", "torch_pillar"]
## 저장을 불러올 때 거두고 재료를 전부 돌려주는 건물 (C-305). 되살릴 때 여기서도 뺌
@export var removed_buildings: PackedStringArray = ["mana_plant", "fence", "torch_pillar"]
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
## 우물 (buildings.md 2-2): 행복 +5 (C-109: 반경 효과 없음)
@export var well_happiness: int = 5
## 밭 (C-052): 물(W)에서 이 반경까지 젖은 땅 · 씨 뿌리기 · 거두기 분 · 한 칸 수확 곡식
@export var wet_water_radius: float = 6.0  # C-178: 칸 2배
@export var field_sow_minutes: int = 20
@export var field_harvest_minutes: int = 20
@export var field_yield: int = 3
## 철거하면 돌려받는 비율
@export var demolish_refund: float = 0.5

@export_group("주민·식량")
## 하루 식량: 주민 1명당 0.5, 동료 1명당 1 (territory.md 6장, 2026-12-03 밸런스)
@export var food_per_resident: float = 0.5
## 동료 하루 음식 (C-026: 영지민과 똑같이 = 영지민 평균 약 1.6인분, 걷기 · 포만감은 아직 없음 → 하루 끝에 뺌)
@export var food_per_companion: float = 1.6
## 포로 1명당 하루 식량 (dungeon.md 2장)
@export var food_per_prisoner: float = 0.5
## 행복(영지민 기분 평균) 50 이상이면 매일 이주민 +2명 (주거지 수용량까지)
@export var migrate_happiness: int = 50
@export var migrate_per_day: int = 2
## 식량 부족 3일 연속이면 기분 나쁜 영지민 2명이 떠남 (territory.md 6장)
@export var hunger_leave_days: int = 3
@export var leave_per_day: int = 2

@export_group("영지민 (residents.md, 2026-12-04)")
## 기분 = 기본 50 + 이유들. 15↓가 3일 연속이면 그 영지민이 떠남 (공포 60↑이면 못 떠남)
@export var mood_base: int = 50
@export var leave_mood: int = 15
@export var leave_days: int = 3
## 기분 이유 값 (residents.md 4장 표)
@export var mood_values: Dictionary = {"fed": 5, "glutton_fed": 3, "starving": -15, "slept": 3, "tired": -8, "anemia": -5, "severe_anemia": -12,
	"donated": -3, "worship_donated": 3, "castle": -3, "pious_castle": -5,
	"dwarf_table": -8, "dwarf_work": 5, "family_donated": -3, "family_ghoul": -10, "family_executed": -20, "petition_yes": 8, "petition_no": -5,
	"stubborn_no": -10, "dismissed": -2, "praised": 5, "fight": -5, "prisoner_start": -10, "todo": 3,
	"slept_rough": -5, "cold_bread": -3, "diet_ok": 3, "feast": 6, "checkup": 2}
## 기억이 가는 날 수 (헌혈 2일, 청원 3일 …)
@export var mood_days: Dictionary = {"donated": 2, "worship_donated": 2, "family_donated": 3, "family_ghoul": 5, "family_executed": 10,
	"petition_yes": 3, "petition_no": 3, "stubborn_no": 3, "dismissed": 2, "praised": 3, "fight": 3, "prisoner_start": 3, "todo": 3,
	"slept_rough": 1, "cold_bread": 1, "diet_ok": 1, "feast": 1, "checkup": 2}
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
	"hovel": [{"name": "움막", "beds": 1, "sleep": 5, "mood": 0, "upkeep": 0}, {"name": "판자집", "beds": 1, "sleep": 6, "mood": 3, "upkeep": 0}, {"name": "석조 주택", "beds": 1, "sleep": 8, "mood": 7, "upkeep": 1}],
	"house": [{"name": "오두막", "beds": 2, "sleep": 6, "mood": 2, "upkeep": 0}, {"name": "연립 주택", "beds": 2, "sleep": 7, "mood": 5, "upkeep": 1}, {"name": "이층 저택", "beds": 2, "sleep": 9, "mood": 10, "upkeep": 2}],
	"dormitory": [{"name": "여관", "beds": 4, "sleep": 5, "mood": -3, "upkeep": 1}, {"name": "중형 여관", "beds": 6, "sleep": 6, "mood": -1, "upkeep": 2}, {"name": "대형 여관", "beds": 8, "sleep": 7, "mood": 0, "upkeep": 3}],
	"big_house": [{"name": "대저택", "beds": 4, "sleep": 9, "mood": 15, "upkeep": 4}, {"name": "귀족의 관저", "beds": 4, "sleep": 11, "mood": 22, "upkeep": 6}, {"name": "밤의 장원", "beds": 4, "sleep": 12, "mood": 30, "upkeep": 8}],
}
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
	"quest_board": ["의뢰 게시판", "큰 게시판", "의뢰소"],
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
	"fence": ["나무 울타리", "높은 울타리", "말뚝 방책"],
	"watchtower": ["망루", "높은 망루", "감시탑"],
	"castle_gate": ["바리케이드", "쇠못 바리케이드", "철갑 바리케이드"],
	"crossbow_tower": ["석궁 망대", "쌍석궁 망대", "대석궁 망대"],
	"torch_pillar": ["빗물통", "큰 빗물통", "빗물 저수조"],  # C-203 6-3: 옛 횃불 기둥 (id는 그대로, 이름 임시)
	"blast_furnace": ["드워프식 용광로", "큰 용광로", "대용광로"],
	"artisan_workshop": ["장인의 공방", "명장의 공방", "거장의 공방"],
	"bat_nest": ["박쥐 둥지", "큰 박쥐 둥지", "박쥐 탑"],
	"lord_hall": ["영주의 연회장", "큰 연회장", "달빛 연회장"],
	"lord_statue": ["영주의 동상", "은빛 동상", "금빛 동상"],
	"herb_hut": ["치료소", "큰 치료소", "요양원"],
	"portal": ["불안정한 포탈", "포탈", "밤의 관문"],
	"training_yard": ["대련장", "큰 대련장", "무예 도장"],
	"canteen": ["식당", "큰 식당", "대식당"],
	"smithy": ["대장간", "큰 대장간", "명장의 대장간"],
	"barracks_rest": ["동료 숙소", "큰 동료 숙소", "동료 회관"],
	"hunting_lodge": ["사냥막", "사냥 산장", "사냥 별장"],
	"gallows": ["교수대", "높은 교수대", "처형대"],
	"hospital": ["병원", "큰 병원", "대병원"],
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
	"artisan_workshop": 0.25,  # 일 경험 배율
	"bat_nest": 1.0,  # 박쥐 정찰
	"lord_hall": 2.0,  # 연회 기분 · 의심 −
	"blast_furnace": 0.25,  # 강철 덤
	"blast_enhance": 0.1,  # 강화 금화 −
}
## 2인용 집에 둘이 살 때 기분 · 숙련공(품삯 받는 사람)이 1인용 1 · 2단계에 살 때 기분 (3단계는 없음)
@export var home_together_mood: int = 3
## C-256 지도: ♥인 둘이 이 칸 안이면 둘 사이에 하트가 떠오름 (초) · 같은 쌍은 이 초에 한 번 (실제 시간)
@export var bond_heart_near: float = 3.0
@export var bond_heart_seconds: float = 1.5
@export var bond_heart_every: float = 12.0
@export var home_paid_poor_mood: int = -5
## 최고급 집: 2단계부터 사는 사람 효율 · 3단계에 사는 사람은 의심 셈에서 이 비율만
@export var home_noble_eff: float = 0.1
@export var home_manor_suspicion: float = 0.5
## 지하 연구실이 열리는 날 (06:00)
@export var cellar_day: int = 2
## 새 이야기: 지하실은 2일 낮 창고를 놓은 뒤 (C-267, 「농사」 연구) · 1일 시작 나무 (벌목장 5를 내고 2가 남아, 움막 4까지 조금 모아야 함, C-267)
@export var oath_cellar_day: int = 2
@export var oath_start_wood: int = 7
## 「관과 책상」 연출 (서장을 따라 할 때, C-231): 칙령 장착 (p_edict) 뒤, 아니면 이 분 (06:00부터 센 게임 분 = 09:00)부터 화면이 빌 때
@export var cellar_scene_latest_minute: int = 180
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

@export_group("헌혈 (residents.md 5장)")
## 병원 1개 = 하루 헌혈 자리 5명 (효율로 늘어남)
@export var donation_slots: int = 5
## 헌혈 1번: 피 1 × 피 맛 × (1 + 그 영지민 공포%), 혈액량 −30
@export var donation_blood: float = 1.0
@export var donation_cost: int = 30
## 헌혈 정책: 이 혈액량 이상만 뽑음 (가볍게 80 · 보통 60 · 짜내기 40). 저울은 통치 저울 묶음 (C-157)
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
## 영지 살림 (C-308, 새 이야기 = TerritoryLogic.realm_money): 감찰이 끝난 다음 날 (8일)에 장부소 · 의뢰 게시판이 열리고, 그다음 새벽 (9일)부터 하루치 급료 · 제국 세금
## 장부소: 일한 영지민 한 명이 만든 것을 판 돈 (하루 금화). 연구 「셈」 +%
@export var office_gold_per_worker: int = 2
@export var office_study_bonus: float = 0.25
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
## 새 이야기에서 의심 · 저울에 따라 갑자기 뜨는 사건 창 (3일부터)을 쓸까. 정해진 날의 큰 사건은 그대로
@export var random_day_windows: bool = false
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
## 이 ★까지만 내기로 오름
@export var bet_star_max: int = 3
## 줄어드는 빵: 두 사람이 나타나는 첫날 · 필요한 음식 · 하룻밤 몇 인분 · 며칠 밤 · 발자국 토막 수 · 숨은 곳까지 거리 (칸)
@export var bread_days: PackedInt32Array = PackedInt32Array([4, 9])
@export var bread_min_food: int = 6
@export var bread_take: PackedInt32Array = PackedInt32Array([2, 3])
@export var bread_nights: int = 3
@export var bread_parts: int = 3
@export var bread_near: int = 9
@export var bread_far: int = 20
@export var bread_guard_fatigue: int = 25
@export var bread_scale: int = 2
@export var bread_send_suspicion: int = 2
## 동료의 낮: 건물 빠르기 · 옆 사람 솜씨 경험 · 기분
@export var mate_speed: float = 0.25
@export var mate_exp: int = 20
@export var mate_mood: int = 5
@export_subgroup("")
## 06:00 급료: 숙련공 ★3 · 달인 ★4 · 장인 ★5 일당 (★4부터 wage_master) · 관리인 ★당 (economy_report로 맞춤, C-004). 웃돈 ×1.5 → 기분 +5
@export var wage_skilled: int = 4
@export var wage_master: int = 6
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
## 품삯 요청: 숙련으로 들어온 무급 영지민은 며칠째 · 들어줌 / 거절 / 두 번째 거절 기분 · 다시 오는 날
@export var raise_request_delay_days: int = 3
@export var raise_accept_mood: int = 10
@export var raise_refuse_mood: int = -10
@export var raise_refuse2_mood: int = -15
@export var raise_retry_days: int = 7
## 떠나보내기: 의심 (품삯이 밀렸으면 한 번 더) · 짝 · 같은 집 사람 기분
@export var dismiss_suspicion: int = 2
@export var dismiss_partner_mood: int = -10
@export var dismiss_house_mood: int = -5

@export_group("뱀파이어 식사 · 권속 (resources.md 2-3, thralls.md)")
## 하루 피: 영주 (영지 단계별, C-050) · 혈족 5 · 구울 1. 해 질 녘 출발(또는 쉬기) 때 먹음. meal_lord는 옛 값 (안 씀)
@export var meal_lord: int = 3
## 영주 식사 = 영지 단계 1 · 2 · 3 (승급 의식)마다 3 · 5 · 10 (C-050)
@export var meal_lord_by_stage: PackedInt32Array = PackedInt32Array([3, 5, 10])
@export var meal_kin: int = 5
@export var meal_ghoul: int = 1
## 영주가 굶으면 그날 밤 최대 HP −15%
@export var lord_hunger_hp_pct: int = 15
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
## 구울: 피 20, 영지 단계 × 5까지. 3일 굶으면 날뛰어 근처 영지민 건강 −10 → 쓰러짐
@export var ghoul_cost: int = 20

@export_group("영주 각성 (C-050, 지하실 피의 제단 C-201)")
## 차례로 피 60 → 100 → 150 (1막 최대 3번): ① 최대 HP +20% ② 영주 스킬 칸 +1 ③ 갈증 구간 +10%p (50→60 · 30→40)
@export var awaken_costs: PackedInt32Array = PackedInt32Array([60, 100, 150])
@export var awaken_hp_pct: int = 20
@export var awaken_thirst_shift: float = 0.1
@export var ghouls_per_stage: int = 5
@export var ghoul_rampage_days: int = 3
@export var ghoul_rampage_damage: int = 10
## 혈족: 피 100 (강제 150, 충성 70 미만), 영지 단계만큼. 영주 최대 HP −10% (다음 밤)
@export var kin_cost: int = 100
@export var kin_forced_cost: int = 150
@export var kin_loyalty: int = 70
@export var kin_hp_pct: int = 10
## 혈족 전투: 최대 HP +20%, 공격력 +15%, 흡혈 10%
@export var kin_hp_bonus: float = 0.2
@export var kin_atk_bonus: float = 0.15
@export var kin_drain: int = 10
## 의식 한 번에 구울 최대 3명, 후보 3명 (충성 60↑ 또는 공포 70↑ 영지민 · 포로 · 노예 출신)
@export var oath_ghoul_max: int = 3
@export var oath_candidates: int = 3
@export var ghoul_loyalty: int = 60

@export_group("지하실 · 연구 (C-154, territory.md 지하실 지도)")
## 지하실 무너진 벽이 같이 치워지는 승급 단계 (C-200 · C-202: 연구 뒤쪽은 2단계 몫)
@export var cellar_wall_stage: int = 2
## 연구 재료 (흔한 재료 4): 밤 전투 · 채집 값은 field_rules.gd

@export_group("지하 감옥 (dungeon.md)")
## 칸 3 (승급마다 +2), 탈옥 5% (군사시설·가렛 1%)
@export var prison_cells: int = 3
@export var prison_cells_per_stage: int = 2
@export var escape_chance: float = 0.05
@export var escape_chance_guarded: float = 0.01
## 포로가 되지 않는 적 (영입 대상)
@export var prisoner_excluded: PackedStringArray = ["bandit_accountant"]
## 몸값 (금화): 적 id → 값
@export var ransom: Dictionary = {"bandit": 20, "bandit_archer": 20, "priest": 40, "silver_monk": 50, "dwarf": 80, "dwarf_shield": 80, "dwarf_gunner": 80, "hunter_knight": 150}
## 헌혈 피 (영지 단계별 2 · 2 · 3, C-050) / 건강 −20, 처형 피 +10 (영지민 공포 +3, 기분 −2), 감옥이 꽉 차면 피 마시기 +5
@export var prisoner_donate_blood: int = 2
@export var prisoner_donate_blood_by_stage: PackedInt32Array = PackedInt32Array([2, 2, 3])
@export var prisoner_donate_health: int = 20
@export var execute_blood: int = 10
@export var full_prison_blood: int = 5
@export var interrogations: int = 3
## 설득 성공 = 40% (+ 통치 저울 「엄격」 +10%p, C-157). 실패하면 그날 탈옥 확률 ×2
@export var persuade_base: float = 0.4
## 설득·몸값 외 신앙형 동료 충성 −3 (처형)
@export var faith_execute_loyalty: int = -3

@export_group("알현 (audience.md)")
## 새벽에 1~2명, 같은 영지민은 5일에 한 번
@export var petitions_max: int = 2
@export var petition_cooldown: int = 5
## 알현을 여나: 새벽 청원 + 상태창 「칭찬 · 경고」 (2026-12-09: 일단 없앰 — 다시 설계할 때까지. 규칙 테스트는 켬)
@export var audience_on: bool = false

@export_group("승급 의식 (buildings.md 3장)")
## 단계마다 다음 단계로 오르는 조건 [1→2, 2→3] (C-202): residents 어른 영지민 · strong 경계 강적 (5칸 ♛, 서장 잿빛 송곳니는 빼고) · gate 문지기 처치 수 · 나머지는 내는 자원 (임시 값)
@export var stage_up: Array[Dictionary] = [{"residents": 20, "blood": 40, "plank": 30, "brick": 30, "strong": 1}, {"residents": 45, "blood": 80, "gold": 300, "steel": 15, "gate": 1}]

@export_group("상점 · 장날 (merchant.md, C-086)")
## 상인 방문: 처음 3일이 끝난 뒤 (inspection_day 다음 날부터) 다 지은 건물이 이만큼이면 · 「나중에」면 며칠 뒤 다시
@export var shop_revisit_days: int = 3
## 상점 문 닫는 때 (06:00부터 분, 960 = 22:00)
@export var shop_close_minute: int = 960
## 기본 칸 (아침마다 다시 채움): kind item · bundle, amount 한 번에, count 하루 수, price 금화. 정화약 · 숫돌은 전투 효과가 없어 뺌 (C-004)
@export var shop_stock: Array[Dictionary] = [{"kind": "item", "id": "potion_small", "amount": 1, "count": 3, "price": 15}, {"kind": "bundle", "id": "wood", "amount": 20, "count": 2, "price": 30}, {"kind": "bundle", "id": "stone", "amount": 20, "count": 2, "price": 40},
	{"kind": "bundle", "id": "moon_herb", "amount": 3, "count": 1, "price": 30}, {"kind": "bundle", "id": "alch_oil", "amount": 3, "count": 1, "price": 30}]  # 마법 재료 늘 (C-112, 임시)
## 장날 칸 묶음 (장비 2 · 밤 재료 2개와 함께)
@export var shop_festival_bundles: Array[Dictionary] = [{"key": "ore", "amount": 10, "price": 30, "count": 1}, {"key": "mana_ore", "amount": 5, "price": 40, "count": 1}]  # 마석 원석 묶음 (C-112)
## 자원 팔기: 한 번에 이만큼 · 그때 받는 금화 (임시, C-004)
@export var shop_sell_bundle: int = 10
@export var shop_sell_prices: Dictionary = {"wood": 5, "stone": 5, "plank": 20, "brick": 20, "ore": 10, "steel": 45, "grain": 4, "fish": 4, "fruit": 4, "flour": 10, "bread": 15,
	"beast_sinew": 20, "ledger_scrap": 20, "faded_scripture": 20, "ore_husk": 20, "moon_herb": 50, "shadow_silk": 60, "moon_fang": 60, "soul_ash": 60, "votive_wax": 60, "mana_ore": 60, "rune_stone": 60, "alch_oil": 50, "mana_stone": 120, "arcane_ink": 120}  # 마법 재료 10개 = 정가 50% (C-112, 임시)
@export var market_days: PackedInt32Array = [4, 11, 18, 25]  # C-058
@export var oath_market_days: PackedInt32Array = [4, 10, 18, 25]  # 새 이야기 (C-260)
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
## 노예: 종족 → 값, 나오는 영지 단계 (인간 1, 드워프 2, 늑대인간 3). 1막엔 안 나옴 (C-086, 데이터만 남김)
@export var slave_prices: Dictionary = {"human": 30, "dwarf": 80, "werewolf": 100}
@export var slave_stage: Dictionary = {"human": 1, "dwarf": 2, "werewolf": 3}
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
## 피로 동료 치료 (C-306): 부상 남은 하루마다 · 다친 채 돌아온 동료 (HP가 덜 찬 채 시작) 한 번
@export var blood_heal_per_day: int = 15
@export var blood_heal_wound: int = 10
## 18:00부터 「출발을 준비할까요?」를 다시 묻는 간격 (게임 분, C-306)
@export var depart_ask_minutes: int = 30
## 고기 1 → 식량 3 (귀환 시)
@export var food_per_meat: int = 3  # C-024: 밤 전리품 고기 1 → 고기 재료 3

@export_group("업그레이드·채집 (day-play.md 3장)")
## 업그레이드 비용 배율 (건설비 ×): 2레벨 1.5, 3레벨 2.5. 3레벨은 영지 2단계부터
@export var upgrade_cost_mult: Array[float] = [1.5, 2.5]
@export var level3_stage: int = 2
## 생산 건물은 레벨마다 산출 +N (임시값, 문서에 없음)
@export var production_per_level: float = 0.2
## 칸이 안 늘어나는 건물 (병원 등)은 그대로 +50%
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
@export var smithy_bonus_chance: Array[float] = [0.05, 0.1]
## 속성 부여는 +N부터
@export var element_min_plus: int = 3
## 속성 재료 (equipment.md 5장): 화염 잔불의 핵, 은 은 조각, 어둠 피 30
@export var element_costs: Dictionary = {"fire": "ember_core:1", "silver": "silver_shard:1", "dark": "blood:30"}
## 볼크 N레벨 이상이 대장간에 있으면 희귀 제작
@export var smithy_rare_level: int = 8

@export_group("배치 효율 (territory.md 4장)")
## 새 이야기: 8일에 고르지 않은 관리인이 장날에 찾아오는 날 (C-308)
@export var market_recruit_day: int = 10
## 이름 있는 관리인이 맡은 일 (C-308): 카드에 이름과 함께
@export var sup_titles: Dictionary = {"tax_officer": "장부지기", "cook": "주방장", "blacksmith": "대장장이", "hunter": "사냥꾼", "alchemist": "의사", "wolf_child": "벌목꾼"}
## 감독 특수 효과 (C-052): 맞는 건물을 감독하는 동료만. 핀치 세금 +50% · 오스릭 헌혈 피 +20% · 리라 고기 ×2 · 마르타 조리 ×2 + 먹은 영지민 기분 +3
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
	"lazy": {"name": "게으름", "tier": "bad", "text": "감독 피로 +50%"},
	"greedy": {"name": "욕심쟁이", "tier": "bad", "text": "하루 금화 −5"},
	"coward": {"name": "겁쟁이", "tier": "bad", "text": "의심 60↑이면 감독 안 함"},
	"diligent": {"name": "부지런함", "tier": "normal", "text": "감독 피로 −20%"},
	"careful": {"name": "꼼꼼함", "tier": "normal", "text": "그 건물 대성공 +5%"},
	"kind": {"name": "친절함", "tier": "normal", "text": "그 건물 일꾼 기분 +2"},
	"workaholic": {"name": "일벌레", "tier": "good", "text": "그 건물 효율 +15%"},
	"mentor": {"name": "스승", "tier": "good", "text": "그 건물 일꾼 솜씨 경험 ×1.5"},
	"ironman": {"name": "철인", "tier": "good", "text": "감독 피로 −50%"},
	"two_buildings": {"name": "두 건물", "tier": "best", "text": "맞닿은 건물도 감독 보너스 절반"},
	"legend_hand": {"name": "전설의 손", "tier": "best", "text": "감독 보너스 ×2"},
	"charisma": {"name": "카리스마", "tier": "best", "text": "영지 전체 기분 +3"},
}
## ★별 특성 뽑기: 칸마다 tier (★1은 bad_chance로 나쁜 특성)
@export var sup_trait_slots: Array = [["normal"], ["normal"], ["normal", "good"], ["good", "good"], ["best", "good", "good"]]
@export var sup_bad_chance: float = 0.3
@export var sup_lazy_fatigue: float = 1.5
@export var sup_diligent_fatigue: float = 0.8
@export var sup_ironman_fatigue: float = 0.5
@export var sup_greedy_gold: int = 5
@export var sup_coward_suspicion: int = 60
@export var sup_careful_crit: float = 0.05
@export var sup_kind_mood: int = 2
@export var sup_workaholic: float = 0.15
@export var sup_mentor_exp: float = 1.5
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
	"h_coward": {"name": "겁쟁이", "tier": "bad", "text": "HP 30%↓면 스킬 대신 웅크림"},
	"h_slow": {"name": "굼뜸", "tier": "bad", "text": "박자 +0.3초"},
	"h_glutton": {"name": "먹보", "tier": "bad", "text": "음식을 하루 1인분 더 먹음 (없으면 피로 +10)"},
	"h_sturdy": {"name": "튼튼함", "tier": "normal", "text": "HP +10%"},
	"h_calm": {"name": "침착함", "tier": "normal", "text": "예고 바를 끊는 스킬이 1초 일찍 준비됨"},
	"h_quick_heal": {"name": "회복 빠름", "tier": "normal", "text": "부상 −1일 (최소 반나절)"},
	"h_nimble": {"name": "날쌘", "tier": "good", "text": "박자 −0.2초"},
	"h_vampiric": {"name": "흡혈", "tier": "good", "text": "준 피해 10% 회복"},
	"h_vital": {"name": "급소", "tier": "good", "text": "치명타 +10%"},
	"h_undying": {"name": "불사", "tier": "best", "text": "전투마다 한 번 HP 1로 버팀"},
	"h_gale": {"name": "질풍", "tier": "best", "text": "전투 시작 때 스킬 대기 0"},
	"h_blood_oath": {"name": "피의 맹세", "tier": "best", "text": "영주 HP 50%↓면 공격 +30%"},
}
@export var hunter_sturdy_hp: float = 0.1
@export var hunter_nimble_beat: float = -0.2
@export var hunter_slow_beat: float = 0.3
## 먹보 (C-121): 하루에 더 먹는 음식 (인분) · 못 먹으면 피로 +
@export var hunter_glutton_food: int = 1
@export var hunter_glutton_fatigue: int = 10
## 길드 레벨 = 밤에 데려갈 모험가 수 (영주 포함 최대 5) · 둘 수 있는 모험가 수 (C-195: 숙소 대신) · 대련장
@export var guild_slots: PackedInt32Array = [2, 3, 4]
@export var guild_hold: PackedInt32Array = [3, 5, 6]
## 새 이야기의 밤 파티 칸 (C-308): 길드 없이 (영주 집) · 1 · 2 · 3레벨
@export var guild_slots_story: PackedInt32Array = [2, 3, 4, 5]
## 모험가의 낮 일 (C-195, 임시 C-004): 쉬기 = 사는 집의 잠 회복 × 10 (집이 없으면 영주 집 바닥) · 경비 · 사냥막 일은 피로가 쌓임
@export var hunter_rest_per_sleep: int = 10
@export var hunter_rest_floor: int = 30
@export var guard_fatigue: int = 10
@export var lodge_fatigue: int = 20
## 경비 자리 = 갈림길 1 + 다 지은 망루 · 석궁 망대 · 바리케이드 하나마다 1. (효과는 battle_rules.guard_defense)
@export var guard_base_seats: int = 1
## 사냥막 칸 (모험가만, 레벨별) · 영지민 ★ 속도에 더 곱하는 배수
@export var lodge_seats: PackedInt32Array = [1, 2, 2]
@export var hunter_lodge_speed: float = 1.5
@export var training_seats: PackedInt32Array = [2, 3, 4]
## 대련장 (C-122): 낮에 둔 동료가 받는 경험 = 그날 밤 파티 한 명이 받은 경험 × 비율 (건물 레벨 1 · 2 · 3). 영주 레벨 − spar_level_gap까지만
@export var spar_ratio: PackedFloat32Array = [0.6, 0.9, 1.2]
@export var spar_level_gap: int = 1
@export var training_fatigue: int = 15
## 부상 (사망 없음): 낫는 날 — 병원 침대 · 치료소 · 숙소 (둘 다 없으면)
@export var injury_days_hospital: int = 1
@export var injury_days_clinic: int = 2
@export var injury_days_rest: int = 4
## 안 쓰러졌지만 다친 채 돌아온 동료 (C-263): HP가 이 비율 아래면 다침 · 크게 다침 → [다침, 크게] 피로 + · 다음 밤 시작 HP %. 낮에 쉬면 · 치료소 · 병원이 있으면 시작 HP %p +
@export var wound_hp: float = 0.5
@export var wound_deep_hp: float = 0.25
@export var wound_fatigue: PackedInt32Array = [15, 30]
@export var wound_start_pct: PackedInt32Array = [70, 50]
@export var wound_heal_rest: int = 15
@export var wound_heal_clinic: int = 15
@export var wound_heal_hospital: int = 30
## ★1~3 얻는 곳 (C-099 3장, 확률 임시 C-004): 갈림길 면접 모험가 지원자 (2일 보장 · 그 뒤 면접 날마다) · 길 잃은 사람 · 포로 설득 · 찾아온 사람
@export var gate_hunter_day: int = 2
@export var gate_hunter_chance: float = 0.2
@export var lost_sup_chance: float = 0.2
@export var lost_hunter_chance: float = 0.1
@export var persuade_sup_chance: float = 0.2
@export var persuade_hunter_chance: float = 0.1
@export var visitor_sup_chance: float = 0.2
@export var visitor_hunter_chance: float = 0.2
@export var visitor_star3_day: int = 8
## 어둠의 상인 「검은 마차」 (C-099 9장, 값 임시 C-004): 8일부터 · 성에서 출전한 밤 30% · 들른 뒤 2밤은 안 옴
@export var dark_from_day: int = 8
@export var dark_chance: float = 0.3
@export var dark_rest_nights: int = 2
## 노예 종족이 열리는 날 · 값 (금화)
@export var dark_dwarf_day: int = 8
@export var dark_were_day: int = 15
@export var dark_slave_prices: Dictionary = {"human": 30, "dwarf": 80, "werewolf": 100}
## 사람 (★2 · ★3 감독 · 모험가): ★3은 15일부터, 값 금화 · 피 [★2, ★3]
@export var dark_star3_day: int = 15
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
	"hunters_guild": [{"plank": 8, "stone": 22, "gold": 50}, {"plank": 14, "brick": 19, "gold": 120}],
	"hovel": [{"wood": 2, "plank": 2}, {"plank": 2, "brick": 4}],  # 집 4종 (C-188)
	"house": [{"plank": 3, "brick": 4}, {"plank": 6, "brick": 8, "steel": 1, "gold": 30}],
	"dormitory": [{"plank": 5, "brick": 4}, {"plank": 8, "brick": 10, "steel": 2, "gold": 40}],
	"big_house": [{"gold": 100, "plank": 12, "brick": 15, "steel": 4}, {"gold": 150, "plank": 15, "brick": 20, "steel": 6}],
	"training_yard": [{"plank": 12, "brick": 16, "gold": 60}, {"plank": 20, "brick": 27, "gold": 120, "steel": 4}],
	"lord_statue": [{"brick": 30, "gold": 40}, {"brick": 50, "gold": 100}],  # 짓는 값이 커서 따로 (C-191)
	"blast_furnace": [{"gold": 60, "brick": 15, "steel": 8}, {"gold": 100, "brick": 25, "steel": 14}],
	"crossbow_tower": [{"plank": 6, "brick": 3, "steel": 5}, {"plank": 9, "brick": 5, "steel": 9}],
	"portal": [{"mana_stone": 10, "rune_stone": 5, "arcane_ink": 5, "moon_fang": 2}, {"mana_stone": 14, "rune_stone": 8, "arcane_ink": 8, "moon_fang": 3}],  # 불안정한 포탈 → 포탈 (C-112 ④, 임시)
}

@export_group("피로 (companions.md 2장, C-052)")
## 동료 피로: 밤 출정 0 · 전투 한 번 +5 · 감독 하루 +15 · 휴식 하루 −60 (숙소 침대가 없으면 영주 집 바닥, 절반)
@export var fatigue_departure: int = 0
@export var fatigue_battle: int = 5
@export var fatigue_work: int = 15
@export var fatigue_lodging: int = -60
@export var fatigue_floor: int = -30
@export var lodging_capacity: int = 4
## 피로 4단계 (동료 · 영지민 같음): 0~29 쌩쌩 · 30~59 지침 · 60~79 녹초 · 80↑ 쓰러지기 직전 (출정 · 감독 불가)
@export var fatigue_tired: int = 30
@export var fatigue_exhausted: int = 60
@export var fatigue_no_work: int = 80
## 단계별: 동료 감독 효과 배율 · 동료 공격력 감소 · 영지민 효율 감소 (지침 · 녹초)
@export var fatigue_supervise_mult: PackedFloat32Array = [1.0, 0.7, 0.4]
@export var fatigue_attack_cut: PackedFloat32Array = [0.0, 0.1, 0.2]
@export var fatigue_resident_cut: PackedFloat32Array = [0.0, 0.1, 0.3]

@export_group("뱀파이어 건물 (buildings.md 2-4, C-011)")
## 피 증류소: 주인 1명이 하루 한 번 피 10 → 진한 피 3. 증류소가 있으면 귀한 피 영지민 헌혈 ×2
@export var distill_blood: int = 10
@export var distill_out: int = 3
@export var rare_blood_distill_mult: float = 2.0
## 장미 물약: 검은 장미 2 + 피 5 → 1개 (밤 출발 때 마시면 흡혈 +15%p, 보너스 id drain_plus_15)
@export var rose_potion_cost: Dictionary = {"black_rose": 2, "blood": 5}
## 구울 우리: 한 채마다 구울 상한 +5, 있으면 구울 식사 0.5 (반올림 올림)·안 날뜀
@export var ghoul_pen_cap: int = 5
@export var ghoul_pen_meal: float = 0.5
## 심문실: 심문 1번에 정보 2, 설득 +20%, 처형 피 +5 더
@export var interrogation_intel: int = 2
@export var interrogation_persuade: float = 0.2
@export var interrogation_execute_blood: int = 5
## 핏빛 예배당: 매일 영지민 2명 숭배자로, 통치 저울 +5 (C-157), 교회 포로 설득 +30%, 아벨 충성 −5/일
@export var chapel_converts: int = 2
@export var chapel_scale: int = 5
@export var chapel_persuade: float = 0.3
@export var chapel_loyalty: Dictionary = {"priest": -5}
## 안개 제단: 농장 산출 −10%
@export var mist_farm: float = -0.1
## 가면 무도회장: 연회 7일에 1번, 피 30 + 금화 100 → 라이벌 긴장도 −10, 동료 충성 +3
@export var banquet_every: int = 7
@export var banquet_cost: Dictionary = {"blood": 30, "gold": 100}
@export var banquet_tension: int = 10
@export var banquet_loyalty: int = 3
## 관 안치소: 혈족 상한 +1 (여러 채여도 +1)
@export var crypt_kin_cap: int = 1

@export_group("피의 목욕탕 · 혈족 기분 (C-014, 제안값)")
## 혈족 기분 기본값 (혈족이 될 때). 지금은 표시만 (영지 행복·공포 평균에 안 들어감)
@export var kin_mood_base: int = 50
## 피의 목욕: 새벽 06:00에 쿨타임이 끝난 혈족이 자동으로 → 기분 +N, 효과·쿨타임 (게임 분)
@export var bath_mood: int = 10
@export var bath_effect_minutes: int = 1440
@export var bath_cooldown_minutes: int = 1440
## 지도: 목욕탕에 머무는 게임 분 (오가는 길은 영지민 걷기 속도)
@export var bath_stay_minutes: int = 10

@export_group("배고픔 표정 (C-015)")
## 인간(영지민 · 인간 동료): 포만감이 이 값 아래면 배고픔 / 굶주림. 오늘 식량이 저녁 끼니에 모자랄 것 같아도 배고픔 (식량 예고)
@export var hunger_satiety_hungry: int = 30
@export var hunger_satiety_starving: int = 10

@export_group("처음 3일 (day-play.md 12장, C-020)")
## 처음 3일 잠금이 끝나는 날 (이 날이 끝나면 = 4일부터 열림, C-087). 그 전엔 헌혈 · 밤 근무 · 지침 · 알현 · 지하 감옥 · 서약 · 장터는 잠김 (다음 날부터 열림)
@export var inspection_day: int = 3
## 처음 3일 경제 리포트가 3일 인구를 재는 때 (06:00부터 분, economy_report.gd)
@export var inspection_minute: int = 720
## 처음 일을 저절로 줄까 (2026-12-09: false = 시작 5명 · 새로 온 사람 모두 일 없음, 영주가 정해야 일함).
## true면 예전처럼 residents.tres special의 job, 없으면 건축 (규칙 테스트용)
@export var auto_jobs: bool = false
## 3일 아침 영지민 30명↑ 금화 +50
@export var crowd_population: int = 30
@export var crowd_gold: int = 50
## 실패: 저녁 식사 예 = 피 +20 · 의심 +30 / 아니오 = 의심 +15
@export var dine_blood: int = 20
## C-030: 7일 18:00 감찰 (장부 40 · 마을 40 · 밤 20). 장부 기준
@export var audit_day: int = 7
@export var audit_minute: int = 720
@export var audit_population: int = 40
@export var audit_housed: float = 0.7
@export var audit_satiety: int = 55
@export var audit_fatigue: int = 45
@export var audit_suspicion: int = 50
## C-035: 제국 세금 = 영지민 × N (「세금」 취향이면 × 2 더)
@export var audit_tax_per_resident: int = 2
## 마을 점수 (C-209, 영지 전체): 종류마다 이만큼에 한 단계 (감점은 올림 · 가점은 내림), 종류마다 최대 단계 · 기본 점수 · 한 단계 점수
@export var audit_view_per: Dictionary = {"노숙자": 2, "쓰러진 사람": 1, "배탈 난 사람": 2, "수색 명단": 1, "무너진 폐허": 3, "교수대": 1, "화단": 2, "우물": 1, "식당에서 밥 먹는 사람들": 1, "2레벨 이상 건물": 3, "빈자리 없는 집": 4}
@export var audit_view_max: int = 3
@export var audit_walk_base: int = 20
@export var audit_walk_step: int = 4
## 7일 밤: 저녁 식사 좋은 답 하나 +7 (최대 20) · 쉼 10 · 몰래 사냥 30% 들킴 (0점 · 의심 +20)
@export var audit_dine_answer: int = 7
@export var audit_rest_score: int = 10
## 감찰 이야기 (C-136, 임시): 신분 확인을 틀림 · 붉은달 성 질문에 일부러 나쁜 답 · 남작의 사자에게 직접 나섬 → 의심 +
@export var audit_identity_suspicion: int = 15
@export var audit_castle_suspicion: int = 10
@export var audit_envoy_bold_suspicion: int = 3
## 남작의 사자가 오는 날 (새벽 소식 뒤)
@export var audit_envoy_day: int = 4
## 감찰 선택 (C-137, 임시): 5일 피난민 행렬 (모두 받으면 의심 +8 · 셋이면 +4 · 기분 ±3 n일) · 진단서 금화 · 6일 밤 상자를 못 치우면 의심 +
@export var audit_refugee_day: int = 5
@export var refugee_suspicion_all: int = 8
@export var refugee_suspicion_some: int = 4
@export var refugee_mood: int = 3
@export var refugee_mood_days: int = 3
@export var audit_note_gold: int = 20
@export var audit_trap_day: int = 6
@export var audit_trap_suspicion: int = 10
## 영지를 키울 이유 (C-138, 임시): 6일 우물 옆 기침 (기분 ±3 · 치료소가 이미 있으면 +2, n일)
@export var reason_cough_day: int = 6
@export var reason_cough_mood: int = 3
@export var reason_cough_had_mood: int = 2
@export var reason_cough_days: int = 3
@export var audit_sneak_caught: float = 0.3
@export var audit_sneak_suspicion: int = 20
## 등급 (8일 06:00): S 90↑ · A 70↑ · B 50↑ · C 그 아래, 금화
@export var audit_grade_s: int = 90
@export var audit_grade_a: int = 70
@export var audit_grade_b: int = 50
@export var audit_grade_gold: Dictionary = {"S": 200, "A": 120, "B": 60, "C": 0}
@export var dine_suspicion: int = 30
@export var refuse_suspicion: int = 15

@export_group("갈림길 면접 (residents.md 9장, C-020)")
## 지원자 수: 1 · 2 · 3일 4 · 6 · 8명, 4일부터 2~4명 (기분 평균 60↑이면 +1). 1일은 남 2 · 여 2
## C-033: 기본 1 · 2 · 3일 2 · 3 · 4 (4일부터 min~max) + 아침에 빈 어른 침대 N개당 +1 (최대) + 어제 포만 평균 ↑ +1
@export var gate_applicants: PackedInt32Array = PackedInt32Array([2, 3, 4])
@export var gate_bed_per: int = 2
@export var gate_bed_max: int = 2
@export var gate_fed_at: int = 60
@export var gate_fed_bonus: int = 1
@export var gate_applicants_min: int = 2
@export var gate_applicants_max: int = 4
@export var gate_happy_at: int = 60
@export var gate_happy_bonus: int = 1
## 감찰 통과 뒤 7일 +2 · 감찰관을 저녁 식사에 초대했으면 5일 −2 (감찰 다음 날부터)
@export var gate_pass_bonus: int = 2
@export var gate_pass_days: int = 7
@export var gate_dine_penalty: int = 2
@export var gate_dine_days: int = 5
## 2026-12-09: 갈림길엔 매일 아침 오지 않음. 1일 아침(튜토리얼) · 동료가 올 날만 아침 면접, 그 밖엔 한 시간마다 이 확률로
## 나그네가 min~max명 (낮 · 저녁 아무 때나, 근무가 끝날 때까지). 확률을 무엇에 따라 바꿀지는 나중에
@export var gate_visit_chance: float = 0.06
@export var gate_visit_min: int = 1
## 새 이야기 (C-308): 날마다 아침에 정해진 수가 옴 (1일부터, 5일은 피난민 행렬이 따로). 표가 끝난 뒤에는 gate_plan_after명
## 자애의 길 +1 · 의심이 높거나 얼어붙은 마을 −1. 빈 침대가 없는 만큼은 다음 날로 미룸
@export var gate_plan: PackedInt32Array = [0, 1, 2, 1, 0, 1, 0, 2, 2, 3, 2, 0]
@export var gate_plan_after: int = 2
## 빈 침대가 없어 내일로 미룬 사람은 이만큼까지만 쌓임
@export var gate_turned_max: int = 4
@export var gate_plan_why: Dictionary = {2: "소문을 들은", 3: "살 곳을 찾는", 4: "남작령에서 도망쳐 온", 6: "치료소 소문을 들은", 8: "감찰을 통과했다는 소문을 들은", 9: "환자를 데려온", 10: "장날을 보러 온", 11: "눌러살려는"}
@export var gate_visit_max: int = 2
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
## 칙령 태그 보너스 · 칙령 수치 (C-055, C-004 임시): 피 2장 피 +15% · 번영 2장 생산 +10% · 그림자 6장 하루 의심 −5 · 피의 연회 영지 피 50↑
@export var edict_blood2_pct: float = 0.15
@export var edict_prosperity2_pct: float = 0.1
@export var edict_shadow6_suspicion: int = 5
@export var edict_feast_blood: int = 50
## C-297 (임시): 번영 4장 일 경험 ×1.5 · 군림 2장 저울 단계의 이로운 효과 ×1.5 · 군림 4장 감독 보너스 ×1.5 · 배운 장인의 명품은 0.95까지
@export var edict_prosperity4_exp: float = 1.5
@export var edict_dominion2_scale: float = 1.5
@export var edict_dominion4_sup: float = 1.5
@export var heir_max: float = 0.95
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
@export var hunters_half: PackedInt32Array = PackedInt32Array([0, 0, 1, 0])
@export var hunters_burn: PackedInt32Array = PackedInt32Array([2, 1, 0, 0])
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
@export var hunters_radius: float = 20.0  # C-178: 칸 2배
@export var hunters_store_loss: float = 0.3
@export var hunters_rebuild_ratio: float = 0.5
## 정비 (C-057): 반파 건물 · 부서진 시설은 원래 재료의 이만큼으로 고치는 공사 (그동안 일 멈춤)
@export var hunters_repair_ratio: float = 0.3
## 1레벨 건물 반파 = 일 멈춤: 고치는 공사 (1명 기준 분, C-004 임시)
@export var hunters_repair_minutes: float = 240.0

@export_group("의심 (residents.md 10장, C-020)")
## 하루 끝 자연 감소 −5. 우물을 처음 지으면 −5
@export var suspicion_decay: int = 5
@export var suspicion_well: int = 5
## 영주의 동상 (C-044): 처음 지으면 의심 −10 (한 번만)
@export var suspicion_lord_statue: int = 10
## 4일부터: 🦇 뱀파이어 건물 한 채마다 +5 · 교수대 +5 · 처형 +10 · 헌혈 한 번 +1
@export var suspicion_vampire_building: int = 5
@export var suspicion_gallows: int = 5
@export var suspicion_execution: int = 10
@export var suspicion_donation: int = 1
## 의심 사건 (day-events.md 8장): 창문의 그림자는 이 날 고정, 그다음 날부터 하루 이 확률로 하나. 이 사이(06:00부터 분) 무작위 시각에 뜸
@export var secret_window_day: int = 2
@export var secret_event_chance: float = 0.5
@export var secret_event_from: int = 60
@export var secret_event_to: int = 660
@export var secret_mirror_population: int = 15
@export var secret_mirror_gold: int = 20

@export_group("사람 · 장인 · 설계도 (C-054)")
## 영지민 성장: 칸에서 일한 날마다 그 일(솜씨)의 경험 +10. ★2 30 · ★3 80 · ★4 160 · ★5 300 (★5는 장인 밑에서만, 장인과 같은 건물이면 경험 ×2)
@export var exp_per_day: int = 10
@export var exp_thresholds: PackedInt32Array = PackedInt32Array([30, 80, 160, 300])
@export var artisan_exp_mult: float = 2.0
## 장인의 공방 (설계도): 영지민 경험 ×1.5
@export var workshop_exp_mult: float = 1.5
## ★3 숙련이 되면 고르는 특성 후보 (2개를 보여 줌)
## C-258: 가장 높은 솜씨 ★마다 이름 (이름 옆 글자 · 움막 · 판자집 −5). 밤에 데려오는 장인의 솜씨 ★ · 손재주 특성은 ★4까지
@export var rank_names: Dictionary = {3: "숙련공", 4: "달인", 5: "장인"}
@export var artisan_skill: int = 5
@export var handy_max: int = 4
@export var skilled_traits: PackedStringArray = PackedStringArray(["diligent", "sturdy", "handy", "chatty"])
## 장인 ★5 (밤에서만, 한 종류 한 명, 솜씨 = artisan_skill): 종류 → [이름, 맞는 건물, 솜씨]. 맞는 건물에 앉으면 「명품」
@export var artisans: Dictionary = {"forge_master": ["드워프 화덕장이", "smelter", "smith"], "builder": ["떠돌이 건축가", "carpenter", "smith"],
	"clerk": ["몰락한 귀족 서기", "tax_office", "int"], "nun": ["교회 탈주 수녀", "hospital", "int"], "were_hunter": ["늑대인간 어부", "fishing_hut", "farm"],
	"miller": ["제분 장인", "mill", "farm"], "crone": ["숲의 노파", "lumber_yard", "wood"]}
## 장인 포로: 설득 +30%p · 마시면 피 +40 · 하루 지나면 정체 공개
@export var artisan_persuade_bonus: float = 0.3
@export var artisan_blood: int = 40
## 명품 효과: 세금 +50% · 수녀 하루 의심 −3 · 숲지기 나무 자람 ×3 (영지에서 배운 장인은 절반)
@export var masterwork_tax: float = 0.5
@export var nun_suspicion: int = 3
@export var crone_sapling: float = 3.0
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
## 의심 사건: 단계별 하루 확률 (평온 · 소문 · 감시 · 수배), 07:00 ~ 17:00 (06:00부터 분)
@export var secret_event_chances: PackedFloat32Array = PackedFloat32Array([0.2, 0.35, 0.5, 0.65])
## 의심 사건의 원래 값 (사건 id → 의심)
@export var secret_event_base: Dictionary = {"window": 8, "noise": 4, "wine": 4, "garlic_soup": 4, "mirror": 5}
## 세바스 핑계 [둘러댐] 성공 확률 (단계별) · 칙령 「세바스의 입담」 +20%p · 성공 −5 / 실패 원래 × 1.5 · [입막음] 그 영지민 공포 +5 · 기분 −10
@export var excuse_success: PackedFloat32Array = PackedFloat32Array([0.8, 0.65, 0.5, 0.35])
@export var excuse_wit_bonus: float = 0.2
@export var excuse_success_value: int = 5
@export var excuse_fail_mult: float = 1.5
@export var hush_mood: int = 10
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
## 구간 = 의심 ÷ 10 (0~9, 100은 10). 줄 하나 = 구간 하나 (0~9). 값은 임시 (C-004). 키:
##   mood 영지민 기분 상시 (− 값은 저울 고마움↑이면 절반) · eff_pious 신앙심 특성 효율 · eff_all 모두 효율 (공포의 길↓은 안 받음)
##   leave 「기분 band_leave_mood↓」 영지민이 하루에 떠날 확률 (공포의 길↓은 떠남 대신 밀고) · leave_max 하루 최대 가족 수 (0 = 끝 없음)
##   applicants 면접 지원자 (4일부터) · chatter 말풍선 열쇠 ("" = 의심 말 없음) · market_items 장날 물건 +
@export var suspicion_bands: Array[Dictionary] = [
	{"mood": 3, "applicants": 1, "chatter": "sus0", "market_items": 1},
	{"applicants": 1, "market_items": 1},
	{"applicants": 1},
	{"eff_pious": -0.05, "chatter": "sus1"},
	{"eff_pious": -0.05, "chatter": "sus1"},
	{"mood": -3, "eff_pious": -0.05, "chatter": "sus1"},
	{"mood": -3, "eff_pious": -0.05, "chatter": "sus2"},
	{"mood": -5, "eff_pious": -0.05, "leave": 0.1, "applicants": -1, "chatter": "sus2"},
	{"mood": -5, "eff_all": -0.1, "leave": 0.1, "applicants": -1, "chatter": "sus3"},
	{"mood": -8, "eff_all": -0.1, "leave": 0.2, "leave_max": 2, "applicants": -2, "chatter": "sus3"},
]
## 떠남 후보: 기분 이 값↓ · 저울 이 값↑이면 기분 − 절반 (고마움) · 저울 이 값↑이면 「경애」 · 「숭배」는 기분 − · 효율 − · 떠남을 안 받음 (자애의 길)
@export var band_leave_mood: int = 30
@export var band_half_scale: int = 20
@export var band_exempt_scale: int = 50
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
@export var start_scale: int = 0
@export var scale_drift: int = 2
## 옛 저장 (영지민마다 공포 0~100): 저울 = −평균 × 이 값 (임시)
@export var scale_from_old_fear: float = 0.8
## 7단계 (아래 경계 min부터, 낮은 쪽 먼저). 빈 키 = 효과 없음. 키:
##   eff 효율 (− 쪽은 건물 전체, + 쪽은 태도 「겁먹음」 영지민만, C-158) · sus_gain 의심 오름 배율 차 (−0.3 = −30%) · applicants 면접 지원자 · no_leave 못 떠남 · inform 밀고 확률 배율 (0 = 밀고 없음)
##   mood_cap 기분 최대 · no_chatter 혼잣말 없음 · tax · donation 세금 · 헌혈 + · no_petitions 청원 없음 · haggle 상인 값 −
##   gaze_minutes 창가의 눈빛 시간 + · work_end 근무 끝 (분) + · persuade 포로 설득 %p · excuse 세바스 [둘러댄다] %p · leave_days 떠나기 기준 +일
##   checkup_mood 검진 기분 + · sus_decay 의심 하루 감소 (없으면 suspicion_decay) · donate_no_mood 헌혈 기분 안 상함
##   militia 진격 민병 칸 (태도 「경애」 영지민 수까지, C-158) · embrace 의심 100 날 한 번 이 값으로 · no_trial 마녀 재판 못 함 · hospital_slots 병원 자리 + · volunteer_mood 자원 헌혈 기분 +
@export var scale_stages: Array[Dictionary] = [
	{"stage": -3, "min": -100, "name": "얼어붙은 마을", "icon": "☠", "eff": -0.1, "sus_gain": -0.5, "applicants": -1, "no_leave": true, "inform": 2.0, "mood_cap": 70, "no_chatter": true,
		"tax": 0.15, "donation": 0.15, "no_petitions": true, "haggle": 0.2},
	{"stage": -2, "min": -79, "name": "공포의 길", "icon": "☠", "eff": 0.1, "sus_gain": -0.3, "no_leave": true, "inform": 1.0, "tax": 0.1, "donation": 0.1, "haggle": 0.2},
	{"stage": -1, "min": -49, "name": "엄격", "icon": "", "gaze_minutes": 60, "work_end": -60, "persuade": 0.1},
	{"stage": 0, "min": -19, "name": "보통", "icon": "", "sus_gain": -0.1},
	{"stage": 1, "min": 20, "name": "고마움", "icon": "♥", "excuse": 0.1, "leave_days": 1, "checkup_mood": 2},
	{"stage": 2, "min": 50, "name": "자애의 길", "icon": "♥", "sus_decay": 8, "applicants": 1, "donate_no_mood": true, "militia": 2},
	{"stage": 3, "min": 80, "name": "성녀 영주", "icon": "♥", "sus_decay": 8, "applicants": 1, "donate_no_mood": true, "militia": 3,
		"embrace": 90, "no_trial": true, "hospital_slots": 2, "volunteer_mood": 2},
]
## 저울을 움직이는 것 (− 공포 쪽 / + 자애 쪽, 크기만): 의심 사건 [입을 막는다] · 알현 경고 · 칭찬 · 청원 들어줌
@export var scale_hush: int = 5
@export var scale_warn: int = 3
@export var scale_praise: int = 2
@export var scale_petition_yes: int = 3
## 하루 (새벽): 굶주린 영지민이 있으면 − · 노숙 0 · 굶주림 0이면 + · 기분 평균 scale_mood_at↑ + · 떠나려는 사람을 보내 줌 +
@export var scale_hungry_day: int = 1
@export var scale_fed_day: int = 1
@export var scale_mood_day: int = 1
@export var scale_mood_at: int = 70
@export var scale_let_go: int = 2
## 포로 (첫 포로 뒤): 교수대 세움 − (철거 +) · 처형 − · 심문 − · 풀어 줌 +
@export var scale_gallows: int = 10
@export var scale_execute: int = 10
@export var scale_interrogate: int = 2
@export var scale_release: int = 3
## 마녀 재판 − · 헌혈 짜내기 한 날 − · 광장 축제 + · 검진 N명마다 + · 헌혈 가볍게 N일 연속 +
@export var scale_trial: int = 15
@export var scale_squeeze_day: int = 2
@export var scale_festival: int = 3
@export var scale_checkup_every: int = 5
@export var scale_checkup: int = 1
@export var scale_light_days: int = 3
@export var scale_light: int = 1
## 옛 공포 출처를 저울로 옮긴 것 (C-157 임시, C-004): 포로가 굶어 · 짜여 죽음 · 영지민을 구울로 · 혈족 의식 · 억지 혈족
@export var scale_prisoner_died: int = 1
@export var scale_ghoul_resident: int = 2
@export var scale_kin: int = 3
@export var scale_kin_forced: int = 10

@export_group("저울과 게임 연결 (C-160, 임시)")
## 공포 쪽 「늦은 근무」 (영주 지침): 저울이 이 값 이하면 켤 수 있음 (넘으면 자동으로 꺼짐) · 근무 끝 + 분 · 생산 + · 일한 사람 피로 하루 + · 켠 날마다 저울 −
@export var late_shift_scale: int = -20
@export var late_shift_minutes: int = 120
@export var late_shift_eff: float = 0.15
@export var late_shift_fatigue: int = 6
@export var late_shift_scale_day: int = 1
## 자애 쪽 「자발적 일손」 · 공사 거들기: 저울이 이 값 이상이면 매 시각 노는 영지민 1명이 빈 칸에 스스로 앉음 · 대성공 + · 건축공이 짓는 현장마다 노는 영지민 1명이 거들면 공사 속도 +
@export var volunteer_scale: int = 50
@export var volunteer_crit: float = 0.05
@export var helper_build_bonus: float = 0.2
## 스스로 앉을 때 머리 위 말 (가안)
@export var volunteer_line: String = "제가 해 볼게요!"

@export_group("저울 사건 (C-159, day-events.md 9장)")
## 이 날부터 (1~3일 감찰 기간엔 안 나옴) · 하루 최대 1개, 조건이 맞으면 이 확률 · 같은 사건은 N일에 한 번 · 이 사이(06:00부터 분) 무작위 시각에 뜸
@export var scale_event_from_day: int = 4
@export var scale_event_chance: float = 1.0
@export var scale_event_gap: int = 5
@export var scale_event_from: int = 120
@export var scale_event_to: int = 600
## 사건 6개 (위에서부터 먼저 고름 = 저울 끝 쪽 먼저). 조건: scale_at_most · scale_at_least · attitude_count {태도: 명 이상}
## who: 사건에 낀 사람 (grudge = 「원망」 중 아무나 · leaving = 「떠날 마음」 → 「원망」 → 기분 낮은 순, 가족째) · auto: 선택 없이 아침에 처리
## 선택 효과: scale 저울 · suspicion 의심 · gold 금화 · food 식량 · mood 기분 (mood_who person · family · all, mood_days 일) · leave 그 가족 떠남 · say 대사
## 글은 가안 (writer가 다듬음)
@export var scale_events: Array[Dictionary] = [
	{"id": "night_flight", "name": "야반도주", "scale_at_most": -80, "who": "leaving",
		"text": "새벽 갈림길, %s네 식구가 짐 보따리를 지고 서 있습니다. 「…가게 해 주십시오.」 (가안)",
		"choices": [{"id": "let_go", "label": "보내 준다", "leave": true, "scale": 3, "suspicion": 5},
			{"id": "hold", "label": "붙잡는다", "scale": -5, "mood": -10, "mood_who": "family", "mood_days": 5}]},
	{"id": "night_letter", "name": "밤의 편지", "scale_at_most": -50, "attitude_count": {"grudge": 2}, "who": "grudge",
		"text": "세바스가 교회로 가던 편지 한 통을 가로챘습니다. 쓴 사람은 %s. (가안)",
		"choices": [{"id": "summon", "label": "쓴 사람을 부른다", "scale": -5, "mood": -5, "mood_who": "person", "mood_days": 3},
			{"id": "rewrite", "label": "편지를 고쳐 쓴다", "suspicion": 3}]},
	{"id": "closed_evening", "name": "문 닫힌 저녁", "scale_at_most": -20,
		"text": "해가 지기도 전에 거리가 텅 비었습니다. 덧문 닫는 소리만 이어집니다. (가안)",
		"choices": [{"id": "leave_be", "label": "그대로 둔다", "scale": -1},
			{"id": "rumor", "label": "세바스가 「영애께서 산책을 좋아하신다」 소문을 낸다", "gold": -20, "scale": 3}]},
	{"id": "shield", "name": "감싸 주기", "scale_at_least": 80, "auto": true,
		"text": "수상한 나그네가 영주님 이야기를 캐묻자, 영지민들이 「우리 영주님은 그런 분이 아니오」 하고 돌려보냈습니다. (가안)"},
	{"id": "cough_syrup", "name": "기침약", "scale_at_least": 50,
		"text": "영지민이 영주님 기침에 좋다며 약초를 달여 왔습니다. 김이 모락모락. (가안)",
		"choices": [{"id": "drink", "label": "마신다", "suspicion": -3, "say": "미라벨: 「…끔찍한 맛이군.」"},
			{"id": "sebas", "label": "세바스가 대신 받는다"}]},
	{"id": "flowers", "name": "창가의 꽃", "scale_at_least": 20,
		"text": "영주 집 창 아래에 누가 들꽃 한 다발을 두고 갔습니다. (가안)",
		"choices": [{"id": "accept", "label": "받는다", "scale": 1},
			{"id": "bread", "label": "답례로 빵을 돌린다", "food": -5, "mood": 3, "mood_who": "all", "mood_days": 2}]},
]

@export_group("의심 구간 사건 (C-162, day-events.md 8-1장)")
## 의심 사건(8장)과 같은 「하루 0~1개」 자리를 나눠 씀. 이 날부터 (1~3일 감찰 기간엔 안 나옴) · 같은 사건은 N일에 한 번 · 창 시각 (06:00부터 분, 사건마다 from · to로 바꿈)
## 자리 나누기: 예고된 순회 수사가 먼저 → 의심 사건 확률(secret_event_chances)이 맞은 날, 구간 사건 후보가 있으면 그중 하나 · 없으면 옛 의심 사건 (C-004 131)
@export var band_event_from_day: int = 4
@export var band_event_gap: int = 5
@export var band_event_from: int = 60
@export var band_event_to: int = 660
## 「최근 들어온 영지민」 (수도원 밀정): 이 날 수 안에 들어온 사람 · 밀정 기한 (단서 일지 · 못 찾으면 의심 +) · 지목할 후보 수 (가장 최근에 들어온 순)
@export var band_recent_days: int = 3
@export var band_spy_days: int = 3
@export var band_spy_pick: int = 5
## 밀정 결과: 맞힘 → 의심 − · 남 분노 − / 틀림 → 그 사람 기분 − (일) · 저울 − / 못 찾음 → 의심 +
@export var band_spy_right: int = 10
@export var band_spy_rage: int = 10
@export var band_spy_wrong_mood: int = 15
@export var band_spy_wrong_days: int = 5
@export var band_spy_wrong_scale: int = 3
@export var band_spy_miss: int = 15
## 밀정 단서 (가안, writer): 하루 한 줄씩 그 사람 일지에
@export var band_spy_clues: PackedStringArray = PackedStringArray([
	"밤늦게 남쪽을 향해 오래 기도했다. 무릎이 다 젖도록.",
	"성 창문 수를 세어 작은 수첩에 적었다. 왜 세었는지는 말하지 않았다.",
	"수도원 종소리 이야기가 나오자 혼자 고개를 끄덕였다.",
])
## 순례자 [재운다]: 그날 밤 늦게 나감 (분) · 다음 날 갈림길에 신앙심 지원자 +1
@export var band_pilgrim_minutes: int = 30
## 안부 편지 [헌금 약속]: N일 안 다음 헌금 값 × · 안 내면 의심 +
@export var band_promise_days: int = 3
@export var band_promise_cut: float = 0.5
@export var band_promise_miss: int = 3
## 현상금 사냥꾼 [유인한다]: 이기면 의심 − · 수배서 조각 +1 / 지거나 안 가면 의심 + · 유인 핀 자리 (성에서 길로 N칸 안) · 적 무리
@export var band_lure_win: int = 15
@export var band_lure_miss: int = 10
@export var band_lure_steps: int = 2
@export var band_lure_group: String = "bounty_hunter|vigilante"
## 최후의 고해 [세바스가 따라간다]: 성공 확률 · 성공 의심 − · 진격 예고가 없을 때 의심 +
@export var band_confess_chance: float = 0.5
@export var band_confess_win: int = 20
@export var band_confess_miss: int = 10
## 탈출 행렬: [보내 준다] 영지민 이 비율 (기분 낮은 순, 가족째) · [길을 막는다] 그 가족들 효율 − (일)
@export var band_exodus_ratio: float = 0.2
@export var band_exodus_eff: float = 0.3
@export var band_exodus_days: int = 3
## 사건 15개 (16번째 남작의 보고서는 C-161 새벽 한 줄 그대로 — 1~3일엔 안 감). 조건: band_at_least · band_at_most (구간 = 의심 ÷ 10) · chance 그날 확률 (없으면 1)
## who: any (아무나) · low_family (기분 가장 낮은 사람 + 가족) · low_mood (기분 band_leave_mood↓) · grudge (「원망」) · pious (신앙심 깊음) · recent (최근 들어온 사람) — 「경애」 · 「숭배」는 안 뽑힘 (C-158)
## 선택 효과: gold · suspicion · scale · scale_let_go (C-157 보내 줌 +2) · mood (mood_who person · family · all, mood_days) · leave (person · family) ·
##   rage {영지: n} (밤 시작 때 런이 가져감) · risk {chance, suspicion} · excuse 원래 값 (세바스 [둘러댄다] 판정) · tithe_mult 지금 헌금 값 × · do 특별 처리 · note 미리보기 글 · say 결과 한 줄
## 글은 가안 (writer가 다듬음)
@export var band_events: Array[Dictionary] = [
	{"id": "gift", "name": "감사 선물", "band_at_most": 0, "chance": 0.15, "who": "any",
		"text": "%s가 손수 만든 물건을 들고 갈림길에 왔습니다. 「영주님께 드리고 싶어서요.」 (가안)",
		"choices": [{"id": "take", "label": "받는다", "gold": 5, "mood": 2, "mood_who": "person", "mood_days": 3},
			{"id": "give_back", "label": "돌려준다", "suspicion": -2}]},
	{"id": "pilgrim", "name": "순례자 하룻밤", "band_at_most": 0,
		"text": "남쪽 수도원으로 가는 순례자 일행이 하룻밤 묵기를 청합니다. (가안)",
		"choices": [{"id": "host", "label": "재운다", "suspicion": -5, "do": "pilgrim", "note": "오늘 밤 30분 늦게 나감 · 내일 갈림길에 신앙심 지원자 +1"},
			{"id": "refuse", "label": "거절한다"}]},
	{"id": "child_question", "name": "아이의 질문", "band_at_least": 1, "band_at_most": 1,
		"text": "광장에서 아이가 영주님 소매를 잡고 묻습니다. 「영주님은 왜 그림자가 흐려요?」 (가안)",
		"choices": [{"id": "laugh", "label": "웃어넘긴다", "excuse": 4},
			{"id": "candy", "label": "사탕을 준다", "gold": -5}]},
	{"id": "letter", "name": "안부 편지", "band_at_least": 2, "band_at_most": 2,
		"text": "남쪽 수도원에서 안부 편지가 왔습니다. 「영주님의 건강을 위해 기도합니다. 헌금은 언제든 환영입니다.」 (가안)",
		"choices": [{"id": "promise", "label": "답장 + 헌금 약속", "do": "promise", "note": "3일 안 다음 헌금 값 −50% · 안 내면 의심 +3"},
			{"id": "reply", "label": "답장만 쓴다"}]},
	{"id": "friar", "name": "순회 수사 방문", "band_at_least": 3, "band_at_most": 3, "notice": true,
		"text": "수도원 수사가 지팡이를 짚고 마을을 한 바퀴 돕니다. 코를 킁킁거리면서. (가안)",
		"choices": [{"id": "rest", "label": "🦇 건물을 쉬게 한다", "do": "rest", "note": "뱀파이어 건물 오늘 멈춤"},
			{"id": "as_is", "label": "그대로 둔다", "risk": {"chance": 0.5, "suspicion": 8}}]},
	{"id": "silver_cross", "name": "마을 어귀 은 십자가", "band_at_least": 4, "band_at_most": 4,
		"text": "마을 어귀 길가 나무에 누군가 은 십자가를 걸어 두었습니다. 하필 영주님 산책길에. (가안)",
		"choices": [{"id": "remove", "label": "떼어 낸다", "suspicion": 3, "scale": -2},
			{"id": "leave", "label": "그대로 둔다", "do": "cross", "note": "오늘 밤 출발 칸 옆 길 하나 막힘"}]},
	{"id": "wolf_envoy", "name": "늑대인간 사자", "band_at_least": 4, "band_at_most": 4, "from": 690, "to": 710,
		"text": "해 질 녘, 서쪽 부족령의 사자가 갈림길에 섰습니다. 「사람 흉내, 피곤하지 않나?」 (가안)",
		"choices": [{"id": "listen", "label": "이야기를 듣는다", "rage": {"west": -10}, "suspicion": 2},
			{"id": "chase", "label": "쫓아낸다", "rage": {"west": 10}}]},
	{"id": "moving_family", "name": "가족의 이사 상담", "band_at_least": 5, "band_at_most": 5, "who": "low_family",
		"text": "%s네 식구가 영주 집을 찾아왔습니다. 「다른 영지로 갈까 합니다…」 (가안)",
		"choices": [{"id": "keep", "label": "붙잡는다", "gold": -20, "mood": 10, "mood_who": "family", "mood_days": 5},
			{"id": "let_go", "label": "보낸다", "leave": "family", "suspicion": -5, "scale_let_go": true, "say": "떠난 이들이 「별일 없던데」 하고 말해 줄 겁니다. (가안)"},
			{"id": "threaten", "label": "협박한다", "scale": -5, "mood": -10, "mood_who": "family", "mood_days": 5}]},
	{"id": "tithe_demand", "name": "헌금 요구", "band_at_least": 5, "band_at_most": 5,
		"text": "수도원 사자가 영주 집 창 아래에서 헌금을 청합니다. 평소보다 넉넉히. (가안)",
		"choices": [{"id": "pay", "label": "낸다", "tithe_mult": 1.5, "suspicion": -10, "do": "tithe", "note": "오늘 헌금으로 침"},
			{"id": "refuse", "label": "안 낸다", "rage": {"south": 15}}]},
	{"id": "monastery_spy", "name": "수도원 밀정", "band_at_least": 6, "band_at_most": 6, "who": "recent",
		"text": "세바스: 아가씨, 최근 들어온 사람 가운데 수도원 사람이 섞였다는 소문입니다. 사흘 안에 찾아야 합니다. (가안)",
		"choices": [{"id": "watch", "label": "찾아보겠다", "do": "spy", "note": "3일 동안 영지민 일지에 단서 · 서재에서 지목 (맞히면 의심 −10)"}]},
	{"id": "wolf_offer", "name": "늑대 거래 첫 제안", "band_at_least": 6, "band_at_most": 6,
		"text": "서쪽 부족령에서 늑대 한 마리가 편지를 물고 영주 집 창에 왔습니다. 「피를 나누면 길을 알려 주지.」 (가안)",
		"choices": [{"id": "accept", "label": "받아들인다", "do": "wolf", "note": "서재에 늑대 거래가 열림 · 첫 거래 피 10"},
			{"id": "later", "label": "미룬다", "note": "다음에 다시 제안"}]},
	{"id": "informant", "name": "밀고자 회유", "band_at_least": 7, "band_at_most": 7, "who": "low_mood",
		"text": "세바스: %s가 교회에 가려 한다는 소식입니다. (가안)",
		"choices": [{"id": "pay", "label": "돈으로 막는다", "gold": -30},
			{"id": "heart", "label": "마음을 산다", "mood": 20, "mood_who": "person", "mood_days": 5, "do": "off_day", "note": "그 사람 오늘 일 안 함"},
			{"id": "ignore", "label": "그냥 둔다", "risk": {"chance": 0.5, "suspicion": 10}}]},
	{"id": "bounty_inquiry", "name": "현상금 사냥꾼 탐문", "band_at_least": 8, "band_at_most": 8,
		"text": "현상금 사냥꾼 하나가 마을을 돌며 묻습니다. 「창백한 아가씨 못 봤소?」 (가안)",
		"choices": [{"id": "hide", "label": "숨긴다", "excuse": 8},
			{"id": "lure", "label": "유인한다", "do": "lure", "note": "오늘 밤 성 가까이 「현상금 사냥꾼」 핀 → 이기면 의심 −15 · 조각 +1 / 지거나 안 가면 의심 +10"}]},
	{"id": "last_confession", "name": "최후의 고해", "band_at_least": 9, "band_at_most": 9, "who": "pious",
		"text": "%s가 수도원에 고해하러 가겠다고 합니다. 눈을 마주치지 않습니다. (가안)",
		"choices": [{"id": "stop", "label": "막는다", "scale": -10},
			{"id": "send", "label": "보낸다", "suspicion": 5, "leave": "person"},
			{"id": "sebas", "label": "세바스가 따라간다", "do": "confess", "note": "50% 의심 −20 / 50% 예고된 교단의 진격이 오늘 밤으로 (예고 없으면 의심 +10)"}]},
	{"id": "exodus", "name": "탈출 행렬", "band_at_least": 9, "band_at_most": 9, "from": 0, "to": 30,
		"text": "새벽 갈림길에 짐을 진 가족들이 모였습니다. 아무도 먼저 말하지 않습니다. (가안)",
		"choices": [{"id": "let_go", "label": "보내 준다", "suspicion": -10, "scale": 3, "do": "exodus_go", "note": "영지민 20% 떠남 (기분 낮은 순)"},
			{"id": "close", "label": "길을 막는다", "scale": -10, "mood": -10, "mood_who": "all", "mood_days": 3, "do": "exodus_close", "note": "그 가족들 효율 −30% (3일)"}]},
]

@export_group("영지민 태도 (C-158, residents.md 4-1장)")
## 태도는 저장하지 않고 기분 + 저울 + 특성으로 매번 계산 (ResidentBook.attitude). 기분 경계는 위 mood_low (30) · leave_mood (15)를 같이 씀
## 경애: 기분 이 값↑ · 저울 이 값↑ (신앙심 깊음은 _pious↑)
@export var attitude_adore_mood: int = 70
@export var attitude_adore_scale: int = 50
@export var attitude_adore_scale_pious: int = 80
## 눈치: 기분 이 값↓ · 저울 attitude_wary_scale ~ (attitude_fear_scale + 1) (−20 ~ −49)
@export var attitude_wary_mood: int = 40
@export var attitude_wary_scale: int = -20
## 겁먹음 · 원망: 저울 이 값↓ (겁쟁이는 겁먹음만 _coward↓부터). 원망 = 기분 mood_low↓ (30↓), 겁먹음 = 그 위
@export var attitude_fear_scale: int = -50
@export var attitude_fear_scale_coward: int = -20
## 경애 효율 + · 겁먹음: 영주 집 gaze_radius칸 안에서 걷는 속도 ×(1 + 이 값)
@export var attitude_adore_eff: float = 0.05
@export var attitude_scared_walk: float = 0.3

@export_group("아이 (residents.md 8장, C-020)")
## 방에 남녀 딱 두 명 · 둘 다 집에서 잠 · 포만감 50↑ · 피로 80↓면 그 밤 80% (한스 · 그레타 첫 아이 100%). 7일 뒤 어른. 아이 식량 하루 0.25
@export var birth_chance: float = 0.8
## C-033: 모닥불 밤엔 이 확률 · 아이가 태어난 방(엄마)은 N밤 쉼
@export var birth_chance_bonfire: float = 0.95
@export var birth_rest_nights: int = 3
@export var birth_satiety: int = 50
@export var birth_fatigue: int = 80
@export var child_days: int = 7
@export var food_per_child: float = 0.25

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
## 포만감이 줄어드는 양 (시간당): 깨어 있으면 −2, 자면 −1
@export var satiety_awake_hour: int = 2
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

@export_group("복지 · 장식 (C-044)")
## 치료소 (C-069, 약초방을 바꿈, id herb_hut): 주인이 있으면 하루 검진 자리 (레벨별) · 혈액량 이만큼 이상만 · 혈액량 −N
@export var checkup_slots: Array[int] = [3, 5, 7]
@export var checkup_threshold: int = 80
@export var checkup_cost: int = 20
## 치료소: 주인이 앉은 치료소가 한 채라도 있으면 빈혈 영지민 혈액량 회복 × 이만큼
@export var anemia_heal_mult: float = 2.0
## 목욕탕: 근무가 끝나면 피로 높은 순으로 한 채에 N명 · 피로 −N · 그날 헌혈 피 +N
@export var bath_visitors: int = 8
@export var bath_fatigue: int = 15
@export var bath_donation: float = 0.1
## 손님 자리 (C-213): 동시에 앉는 수 (건물 레벨별). 차면 문 앞에 온 순서대로 줄을 서서 기다림. 표에 없는 건물은 자리 제한 없음
@export var guest_seats: Dictionary = {"canteen": [6, 10, 16], "tavern": [4, 6, 8], "herb_hut": [1, 2, 3], "hospital": [2, 3, 4]}
@export var guest_seat_names: Dictionary = {"canteen": "식탁 자리", "tavern": "술자리", "herb_hut": "진료 자리", "hospital": "병상"}
## 한 사람이 자리에 있는 시간 (분). 식당은 eat_minutes
@export var guest_minutes: Dictionary = {"tavern": 30, "herb_hut": 20, "hospital": 30}
## 선술집: 하룻저녁에 자리가 도는 횟수 → 손님 수 = 자리 × N (12 / 18 / 24명)
@export var tavern_rounds: int = 3
## 선술집: 주인이 있으면 근무가 끝난 영지민이 들름 (기분 낮은 순) · 기분 +N (기억 날 수, 2 = 다음 날까지)
@export var tavern_mood: int = 4
@export var tavern_mood_days: int = 2
## 메뉴 (C-130, buildings.md 3-1): 건물 레벨 = 메뉴 단계, kitchen = 만드는 건물 (없으면 식당 · "bakery" 빵집).
## input 재료 → out 인분, 포만감, 기분 +N (하루), 조리 분 (요리 ★1 · 효율 100%)
@export var recipes: Array[Dictionary] = [
	{"id": "porridge", "name": "귀리죽", "level": 1, "input": {"grain": 1}, "out": 2, "satiety": 20, "mood": 0, "minutes": 30},
	{"id": "grilled_fish", "name": "구운 생선", "level": 1, "input": {"fish": 1}, "out": 1, "satiety": 25, "mood": 0, "minutes": 30},
	{"id": "roast", "name": "고기 구이", "level": 1, "input": {"meat": 1}, "out": 1, "satiety": 30, "mood": 0, "minutes": 30},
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
@export var dish_day_per_person: float = 2.0
@export var dish_target_min: int = 10
@export var dish_target_step: int = 5
@export var dish_target_step_shift: int = 20
## 같은 음식을 N번 연속 먹으면 기분 −2 「또 ○○이야」 (하루)
@export var monotony_meals: int = 3
@export var monotony_mood: int = -2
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
## C-034 ④ 면접 카드 줄이기 (1~3일): 지원자 N명마다 남녀 한 쌍을 부부 카드로 (4명 → 3장 · 6명 → 4장 · 7명 → 5장). 0이면 안 묶음
@export var gate_couple_every: int = 3
## 낮 시계 (C-118): 실제 1초 = 게임 N분 (06:00~18:00 = 실제 8분). 배속은 여기에 곱함
@export var minutes_per_second: float = 1.5

@export_group("영주 걷기 · 낮 햇빛 (C-017)")
## 낮(06~18시)에 그늘 밖이면 게임 N분마다 영주 최대 HP의 M% (필드와 같음)
@export var lord_sun_every: int = 10
@export var lord_sun_pct: int = 10
## 성 그림자: 성 둘레 이 칸 안은 안전 (검은 장막탑 반경은 건물 aura_radius)
@export var castle_shade_radius: float = 12.0  # C-178: 칸 2배
## HP가 이 비율 아래면 경고 + 그늘 쪽 화살표
@export var lord_sun_warn_ratio: float = 0.3
## 첫 검은 장막탑은 무료 (0일 튜토리얼, 세바스의 선물)
@export var first_veil_free: bool = true

@export_group("영지 사건 전투 (C-017)")
## 하루 최대 1번. 날뛰는 구울이 아니면 이 확률로 그날 전투 사건이 하나 (1단계 3일에 1번꼴)
@export var battle_event_chance: float = 0.34
## 나타나는 때 (06:00부터 분): 이 사이 무작위. 안 가면 이만큼 뒤 나쁜 결과
@export var battle_event_from: int = 60
@export var battle_event_to: int = 480
@export var battle_event_deadline: int = 120
## 영주 + 영지에 있는 동료 최대 N명
@export var battle_party_max: int = 4
## 날뛰는 구울: 이기면 통치 저울 −N, 안 가면 영지민 하나 부상(구울에 물림) + 저울 −N (C-157)
@export var rampage_win_scale: int = 3
@export var rampage_fail_scale: int = 5
## 탈옥: 포로가 있으면 사건 후보. 도와준 영지민이 낄 확률 (충성이 가장 낮은 영지민)
@export var jailbreak_helper_chance: float = 0.5
@export var jailbreak_fail_tension: int = 5
## 사냥꾼 첩자: 이 단계부터 · 라이벌 긴장도 이상. 안 가면 다음 보복 점수 +N% (보복은 구현 전: 기록만)
@export var spy_stage: int = 2
@export var spy_tension: int = 50
@export var spy_fail_raid_pct: int = 20
## 늑대 떼: 숲(F)이 이 칸 안에 있는 농장 (2단계). 안 가면 그날 그 농장 산출 ×
@export var wolves_forest_range: int = 6  # C-178: 칸 2배
@export var wolves_fail_output: float = 0.5
## 적 레벨 = 영지 단계 × 이 값 + 1
@export var battle_level_per_stage: int = 2

@export_group("보라 늪 · 마녀의 집 (C-018)")
## 이 날 06:00부터 늪에 들어갈 수 있음 (그 전엔 짙은 안개)
@export var witch_open_day: int = 3
## 늪 경계 + N칸 안의 영지민 집: 기분 (늪 냄새)
@export var swamp_smell_range: float = 8.0  # C-178: 칸 2배
@export var swamp_smell_mood: int = -2


## 피로 단계 (C-052): 0 쌩쌩 · 1 지침 · 2 녹초 · 3 쓰러지기 직전
func fatigue_stage(fatigue: int) -> int:
	if fatigue >= fatigue_no_work:
		return 3
	if fatigue >= fatigue_exhausted:
		return 2
	if fatigue >= fatigue_tired:
		return 1
	return 0
