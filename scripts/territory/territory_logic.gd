class_name TerritoryLogic
extends RefCounted
## 영지 규칙 (territory.md, buildings.md 7장, resources.md). 화면을 모르기 때문에 테스트에서 그대로 돌릴 수 있다.
##
## 새벽(설계): clear(pos) 개간, place(id, pos) 건설 주문, demolish(uid), assign(unit_id, uid) 동료 배치,
##   order_search(ruin_id) 잔해 뒤지기 → 그날 끝에 보상 + 그 자리 재료 더미, 폐허는 치워짐 (day-play.md 9-1, C-038)
## 낮 진행: advance_day() → 완공·생산·식량·주민·행복·피로·대성공 → 집사 보고(문장 목록)
## 저장: to_dict() / from_dict()

const BUILDING_DIR: String = "res://data/buildings/"
## 밤 보너스 설명 (화면용, day-play.md 3장 기둥 ①). (구현 전)은 아직 효과 없음
const BONUS_TEXT: Dictionary = {
	"weapon_atk_1": "파티 공격력 +1",
	"element_dmg_15": "무기 속성 피해 +15% (구현 전)",
	"drain_plus_10": "영주 흡혈 +10%",
	"hp_cost_minus_1": "영주 스킬 HP 소모 -1%p",
	"max_hp_10": "출정 시 파티 최대 HP +10%",
	"post_heal_5": "전투 후 HP 5% 회복",
	"companion_heal_5": "전투 후 동료 HP 5% 회복",
	"companion_heal_10": "전투 후 동료 HP 10% 회복",
	"sight_minus_10": "적 시야 -10% (선제 쉬움)",
	"cards_ready": "전투 시작 때 영주 카드가 모두 차 있음 (기습당하면 안 됨)",
	"companion_ready": "전투 시작 때 동료 스킬 대기 0",
	"depart_fatigue_15": "출정 피로 없음 (C-052부터 출정 피로 0이라 효과 없음)",
	"battle_fatigue_5": "전투 피로 +5 → +3",
	"weaken_one": "전투 시작 시 적 1명 약화",
	"weaken_all": "전투 시작 시 적 전원 약화",
	"loyalty_1": "동료 충성 매일 +1 (구현 전)",
	"pair_bonus_15": "좋은 궁합 보너스 +15% (구현 전)",
	"def_plus_1": "파티 방어력 +1",
	"counter_dmg_20": "반격 피해 +20% (구현 전)",
	"lord_max_hp_10": "영주 최대 HP +10% (관 안치소)",
	"bat_scout": "숨은 물건 1곳 미리 표시 (박쥐 정찰)",
	"kin_full_hp": "출발 때 혈족 HP 가득 (혈족 회랑)",
	"hp_cost_minus_2": "영주 스킬 HP 소모 -2%p (진한 피)",
	"drain_plus_15": "영주 흡혈 +15% (장미 물약)",
	"drain_plus_20": "영주 흡혈 +20% (흡혈 강화 약)",
	"exp_10": "경험치 +10%",
	"exp_20": "경험치 +20%",
	"research_2days": "연구 2일 (구현 전)",
	"research_gold_20": "연구 금색 확률 +20% (구현 전)",
}

## 집사 지침 (day-events.md 1장): id → 이름. 낮 사건을 집사가 이 경향대로 판단
const DIRECTIVES: Dictionary = {"mercy": "자비롭게", "strict": "엄격하게", "practical": "실리 우선", "defense": "방어 우선"}
const TODO_PATH: String = "res://data/territory/todos.tres"
## 영지 자원 6종 (resources.md 1장, 2026-12-04): 변수 이름 → 화면 이름
## 마법 재료 8 + 가공 2 (C-112 ②, 상한 있는 재고 자원 · 자원 바 「마법」 묶음)
const MAGIC_NAMES: Dictionary = {"beast_sinew": "짐승 힘줄", "ledger_scrap": "장부 쪽지", "faded_scripture": "빛바랜 경전", "ore_husk": "광물 껍질", "moon_herb": "월광초", "shadow_silk": "그림자 비단", "moon_fang": "달의 송곳니", "soul_ash": "영혼 재",
	"votive_wax": "봉헌 촛농", "mana_ore": "마석 원석", "rune_stone": "룬 돌", "alch_oil": "연금 기름", "mana_stone": "마석", "arcane_ink": "마법 잉크", "realm_mark": "경계의 표식"}
const RESOURCE_NAMES: Dictionary = {"blood": "피", "gold": "금화", "wood": "나무", "stone": "돌", "steel": "강철", "tool": "도구", "ore": "철광석", "food": "음식", "plank": "판자", "brick": "벽돌"}

## 성이 처음부터 품는 영지민 수 (주거지가 없을 때도 시작 영지민이 살 곳, 임시값). 주거지 1채 10명

## 안 열린 땅을 눌렀을 때 (C-210)
## C-210 전 성벽 지도의 id (저장을 옮길 때)
const WALLED_ID: String = "home_walled_48"
const DARK_FOREST: String = "어두운 숲이에요 (승급하면 열려요)"

var map: TerritoryMapData
var rules: TerritoryRules
var day: int = 1
## 영지 단계 (1~3): 지을 수 있는 건물 (buildings.md 1장)
var stage: int = 1:
	set(value):
		stage = value
		if research != null:  # 연구 칸의 「영지 n단계」 조건 (C-201)
			research.stage = value
		_open_land()

## 금화. 늘어나면 예비 현장 비용이 다 모였나 봄 (C-116, 나무 · 돌과 같게)
var _gold: int = 0
var gold: int:
	get:
		return _gold
	set(value):
		var delta: int = value - _gold
		var up: bool = delta > 0
		_gold = value
		if wages != null:
			wages.note(delta)  # 금화 장부 (C-186): 어디서 들어오고 어디에 썼나
		if up:
			settle_pending_sites()  # 예비 현장 비용이 다 모였나 (C-116)
## 금화 장부 (C-186): 세율 · 급료 · 유지비 · 외상 · 태업
var wages: WageLedger
## 새 이야기의 영지 살림 (C-308): 1~7일 제국 세금 없음 · 8일 영지 이름을 올리는 값 · 9일 새벽부터 급료와 제국 세금. 옛 저장 · 옛 새 게임은 false
var realm_money: bool = false
## 자원 · 상한 · 생산 · 건설 (logistics.md, C-059): 자원 한 수 · 창고 상한 · 넘침 · 지도 위 영지민
var logistics: Logistics
## 재료를 따라 건물이 열림 (C-148): 처음 얻은 자원 · 최대치 · 열린 건물
var unlocks: BuildUnlocks = BuildUnlocks.new()
## 지하 연구실 (C-154): 세바스 혼자 연구 → ② · ③ 건물 · 업그레이드 · 효과
var research: ResearchLogic = ResearchLogic.new()
## 나무 · 돌 · 판자 · 벽돌 · 철광석 · 강철 = 영지 자원 (C-059: 위치 없이 하나의 수). 대입하면 넣거나 뺌 (상한을 넘으면 넘침 창)
var wood: int:
	get:
		return logistics.stock("wood")
	set(value):
		logistics.set_total("wood", value)
var stone: int:
	get:
		return logistics.stock("stone")
	set(value):
		logistics.set_total("stone", value)
var steel: int:
	get:
		return logistics.stock("steel")
	set(value):
		logistics.set_total("steel", value)
var ore: int:
	get:
		return logistics.stock("ore")
	set(value):
		logistics.set_total("ore", value)
## 판자 · 벽돌 (C-021 · C-059): 제재소 · 벽돌 가마가 나무 · 돌을 가공한 것
var plank: int:
	get:
		return logistics.stock("plank")
	set(value):
		logistics.set_total("plank", value)
var brick: int:
	get:
		return logistics.stock("brick")
	set(value):
		logistics.set_total("brick", value)
## 음식 (인분, C-024): 식당 · 빵집 · 창고의 음식 합. 늘리면 세바스의 빵으로 (보상 · 사건), 줄이면 싼 것부터
var food: int:
	get:
		return kitchen.total()
	set(value):
		var now: int = kitchen.total()
		if value > now:
			var home: int = kitchen.dish_home()
			var n: int = value - now
			if home == Logistics.CASTLE:  # 영주 집 빵 칸은 castle_bread_cap까지, 넘친 빵은 버림 (C-063, 임시)
				var room: int = maxi(rules.castle_bread_cap - kitchen.store_total(Logistics.CASTLE), 0)
				if n > room:
					events.append("세바스: 영주 집 빵 칸이 가득 차 %d인분은 버렸습니다. 식당이나 빵집을 지으시지요." % (n - room))
					n = room
			kitchen.add_dish(home, "sebas_bread", n)
		elif value < now:
			kitchen.take_cheapest(now - value)
## 식당과 조리 (C-024): 음식 · 먹기 · 조리 · 상함
var kitchen: Kitchen
## 7일 제국 감찰 (C-030): 장부 · 마을 · 밤 · 등급 · 취향
var audit: AuditLogic
## 영지를 키울 이유 사건 (C-138): 우물 옆 기침 · 큰길 봉쇄 · 유품 · 방어 권유
var reasons: ReasonEvents
## 저울 사건 (C-159): 문 닫힌 저녁 · 밤의 편지 · 야반도주 · 창가의 꽃 · 기침약 · 감싸 주기
var scale_events: ScaleEvents
## 의심 구간 사건 (C-162): 의심 10구간마다 이웃 영지 · 영지민 사건 (의심 사건 자리를 나눠 씀)
var band_events: BandEvents
## 빈 시간 채우기 (C-031): 광장 축제 (C-068) · ♥ · 바람 · 눈빛 · 일기 · 서재
var life: VillageLife
## 낮 사건 셋 (C-309): 일 내기 · 줄어드는 빵 · 동료의 낮
var day_scenes: DayScenes
var blood: int = 0
## 의심 (residents.md 10장, C-020): 영지 하나의 값 0~100. 오르내리는 규칙은 SecretLogic
var suspicion: int = 0
## 통치 저울 (C-157, residents.md 10-2장): −100 (공포) ~ +100 (자애), 처음 0. 단계 · 효과는 SecretLogic.scale_stage() · rules.scale_stages.
## 바꿀 땐 add_scale (이유가 새벽 소식 저울 내역에 쌓임)
var rule_scale: int = 0
## 오늘 저울 내역: 이유 → 합 · 하루가 시작될 때 값 (새벽 소식 한 줄 「저울 +35 → +31 (고마움) · 칭찬 +2 · 하루 −2」)
var scale_ledger: Dictionary = {}
var scale_from: int = 0
## 사혈 「가볍게」 이어진 날 (C-157: 3일 연속 → 저울 +1) · 칙령 「철의 통금」 저울 −10을 받았나 (떼면 다시 받을 수 있음)
var light_streak: int = 0
var curfew_scaled: bool = false
## 처음 3일 잠금을 쓰나 (C-020: 필드 런 새 게임만 켬, 로직 테스트 · 옛 저장은 끔)
var first_days: bool = false
## 출정이 처음 열려 영지민으로 살던 동료 후보가 동료로 드러났나 (C-026). 그 전 면접의 볼크 · 마르타는 영지민으로 들어옴
var companions_revealed: bool = false
## 칸 「+」 목록 정렬 (C-065, ResidentBook.PICK_SORTS): 마지막에 고른 것을 기억 · 저장
var pick_sort: String = "power"
## C-027 1일 장면: 「지붕」 영지민 id (0 아직 · -1 끝) · 늦은 지원자 · 처음 빈 땅 (칸 · 분) · 2배속 안내
var roof_wish: int = 0
var late_done: bool = false
var first_clear_done: bool = false
var speed_hint_done: bool = false
## 세바스의 안내 (C-027 · C-061): 켜짐 · 본 안내 id (꼭 따라가기 단계 h_* · 처음 하는 일 first_*)
var guide_on: bool = false
## 영주가 해 질 녘 식사를 연속으로 굶은 날 (C-032) · 오늘의 「참지 못한 밤」 {day, person, choice: "" · "resist" · "bite"}
var lord_hunger_days: int = 0
## 어제 하루 끝의 포만 평균 (면접 +1, C-033)
var yesterday_satiety: int = 0
## 18:00 해 질 녘 순서를 치른 날 (C-068: 영주 식사 · 정해진 일 · 광장 축제 · 횃불 켜짐). 하루에 한 번
var dusk_day: int = -1
var hunger_event: Dictionary = {}
var guide_done: Array[String] = []
## 과일 덤불 (지도 Y, C-020): 칸 "x,y" → 다시 열리는 날 (없으면 열려 있음)
var bush_ripe_day: Dictionary = {}
var _bushes: Array[String] = []
## 가진 설계도 (C-054): 건물 id. 있어야 그 설계도 건물을 지음 (영지에 하나씩)
var blueprints: Array[String] = []
## 설계도와 같이 마법 재료를 이미 받은 건물 (C-173, 처음 한 번만) · 방금 준 재료 글 「 + 그림자 비단 3」 (화면 · 보고가 씀)
var blueprint_mats: Array[String] = []
var last_blueprint_bonus: String = ""
## 볼크 걸작 (C-052): 무기 강화 +1 더를 쓴 날
var masterwork_day: int = -1
## 영지민 한 명씩 + 구울 (residents.md, thralls.md)
var book: ResidentBook
## 성의 일: 지하 감옥 · 알현 · 장날 · 피의 서약 (dungeon.md, audience.md, merchant.md, thralls.md)
var castle: CastleLogic
## 상점 (C-086): 상인 방문 · 사고팔기
var shop: ShopLogic
## 어둠의 상인 「검은 마차」 (C-099 9장)
var dark_merchant: DarkMerchantLogic
## 다음 아침 성에 오는 감독 · 모험가 (C-099): [{type: sup · hunter, star, why}] — 런이 run_day에서 받음
var arrivals: Array[Dictionary] = []
## 둘 수 있는 모험가 수 = 길드 (런이 넘겨줌, 갈림길 면접 「모험가 지원자」 받기에 씀 — 차 있어도 한 명을 내보내고 받음, C-121)
var hunter_room_free: int = 0
## 영지의 모험가들 (C-195, 런의 hunter_list를 그대로 가리킴 · 저장은 런이): 집 (home) · 낮 일 (doing) · 일하는 사냥막 (post)
var hunters: Array[Dictionary] = []
## 다친 모험가 (C-230, 런의 injury_days를 그대로 가리킴): 모험가 id → 남은 날. 영지에선 집 앞에 서 있음
var hunter_injury: Dictionary = {}


## 이 사냥막의 칸 (모험가만, C-195). 사냥막이 아니거나 짓는 중이면 0
func lodge_seats(b: Dictionary) -> int:
	if String(b.get("id", "")) != "hunting_lodge" or int(b.days_left) > 0:
		return 0
	return rules.lodge_seats[clampi(int(b.get("level", 1)), 1, rules.lodge_seats.size()) - 1]


## 이 사냥막에서 일하는 모험가
func lodge_crew(uid: int) -> Array[Dictionary]:
	return hunters.filter(func(h: Dictionary) -> bool: return String(h.get("doing", "")) == "lodge" and int(h.get("post", 0)) == uid)


## 모험가 한 명의 사냥 속도: ★ 속도 (영지민 솜씨와 같은 표) × 1.5
func hunter_speed(h: Dictionary) -> float:
	return (1.0 + rules.skill_speed_per_star * (int(h.get("star", 1)) - 1)) * rules.hunter_lodge_speed


## 경비 서는 모험가 수
func guard_count() -> int:
	return hunters.filter(func(h: Dictionary) -> bool: return String(h.get("doing", "")) == "guard").size()


## 이 집에 사는 모험가
func hunters_in(uid: int) -> Array[Dictionary]:
	return hunters.filter(func(h: Dictionary) -> bool: return int(h.get("home", 0)) == uid)
## 정체 · 의심 · 감찰 (C-020 ⑧ ⑩) · 갈림길 면접 (C-020 ⑥)
var secret: SecretLogic
## 의뢰 게시판 (C-114)
var quest_board: QuestBoard
var gate: GateLogic
## 영지민 수 (설정하면 이주민을 만들거나 기분 나쁜 순으로 내보냄 — 테스트·밤 구출용)
var residents: int:
	get:
		return book.people.size()
	set(value):
		if value > book.people.size():
			book.add_new(value - book.people.size(), "migrant")
		elif value < book.people.size():
			book.leave_unhappiest(book.people.size() - value)
		book.assign_jobs()
## 영지 행복 = 영지민 기분 평균 (residents.md 2장). 직접 바꾸지 말고 book으로. 공포 · 자애는 통치 저울 rule_scale (C-157)
var happiness: int:
	get:
		return book.average_mood()
## 재료 아이템 (가죽·약초·뼈 …): id → 수 (resources.md 3장)
var items: Dictionary = {}
## 가진 칙령 (C-055). RunState.edict_set과 같은 객체 (저장은 RunState가)
var edict_set: EdictSet = EdictSet.new()
## 지은 건물: [{uid, id, pos: Vector2i, days_left, assigned: 동료 id, level, upgrading, cost, order, build_min, work_min}]
## days_left 1이면 짓는 중 (0 = 다 지음), upgrading이면 레벨을 올리는 중 (그동안도 원래 레벨로 일함).
## 공사 (buildings.md 2-0, C-059): 주문할 때 비용을 다 냄 → 건축공 한 명이 현장에 와서 build_min분 (건축 ★1 기준) → work_min이 차면 완공 · 레벨 업
var buildings: Array[Dictionary] = []
## 철거한 나무 · 돌 칸 "x,y" (C-059: 빈 땅)
var cleared: Dictionary = {}
## 도로 칸 "x,y" (C-040): 모양만 (규칙은 빈 땅과 같음). 무료 · 바로 깔림, 건물을 지으면 그 밑 도로는 없어짐
var roads: Dictionary = {}
## 철거한 잔해(폐허) id (C-059: 철거 클릭 → 보상 · 빈 땅). 옛 저장의 「고친 · 치운 폐허」도 여기로
var cleared_ruins: Dictionary = {}
## 폐허마다 옛 저장에서 뒤진 횟수 (C-059 전): ruin id → 수. 철거할 때 남은 보상만 줌
var ruin_searches: Dictionary = {}
## 공사 주문 순서 (C-059: 건축공은 주문 순서대로). 현장마다 order에 씀
var site_seq: int = 1
## 집사 지침 id ("" = 아직 안 고름)와 고른 날
var directive: String = ""
var directive_day: int = -1
## 오늘 다 치운 나무 · 돌 칸 수 (할 일 "clear")
var clears_today: int = 0
## 치울 곳 (C-153): 건축공이 걸어가 치우는 나무 · 돌 칸 · 잔해. 공사 현장과 같은 줄 (order = site_seq).
## {key, cell, ruin (잔해 id 또는 ""), kind ("F" · "R" · "ruin"), order, min (★1 기준 분), work_min, blocked}
var clear_jobs: Array[Dictionary] = []
## 줄의 치울 곳이 다 끝날 때까지 칸에서 얻은 것 (마지막에 사건 기록 한 줄, C-153)
var clear_tally: Dictionary = {}
## 다 치운 칸 머리 위 「+나무 2」 (화면이 take_clear_pops로 가져감) [{cell, text}]
var clear_pops: Array[Dictionary] = []
var _todo_list: TodoList = null
## 칸 → 폐허 (ruin_at 캐시)
var _ruin_cells: Dictionary = {}
## 오늘 대장간 주문: [{id, grade}] → 낮이 끝나면 finished_gear로
var orders: Array[Dictionary] = []
## 완성된 장비 (런이 가져감): [{id, grade, label}]
var finished_gear: Array[Dictionary] = []
## 저울을 이미 내린 교수대 uid (한 번만, 철거하면 되돌림)
var fear_applied: Dictionary = {}
## 밤 근무를 처리한 날 (그 날 새벽 전의 밤). 같은 밤을 두 번 하지 않게 (residents.md 7-1)
var slept_day: int = 0
## 어젯밤 영지민을 재운 시각 (06:00부터 분: 22:00 = 960, 02:00 = 1200). 밤잠 회복 시간 (C-020)
var bed_minute: int = 960
## 이 밤에 더 짓는 낮 건축공마다 할 수 있는 공사 (★1 기준 분, C-302). 하루를 닫을 때 정하고 night_work가 씀. 저장함
var late_crew: Array[float] = []
## 하루를 닫을 때 있던 현장 uid (C-302): 새벽에 「밤사이 완공」을 말하려고. 저장함
var night_sites: Array[int] = []
## 근무 시간 (C-039): 06:00부터 몇 시간 일하나 (2~20, 기본 16 = 22:00). 끝나면 자동으로 잠. 저장 · 다음 날로 이어짐
var work_hours: int = 16
## 즉시 취침 (C-116): 이 날은 이 시각 (06:00부터 분)에 근무가 끝남. 다음 날은 원래 근무 시간대로
var sleep_now_day: int = -1
var sleep_now_minute: int = 0
## 식사 기준 (영주 지침, C-116): 포만감이 이 값 아래면 하던 일을 마치고 먹으러 감. 30~80, 10씩, 영지 전체 하나 (저장)
var meal_line: int = 50
## 「늦은 근무」 (영주 지침, C-160): 저울 −20↓에서만 켬 · 근무 +2시간 · 생산 + · 피로 + · 켠 날마다 저울 −1 (저장)
var late_shift: bool = false
## 이 날은 모든 영지민이 일을 쉼 (교단의 진격 「영지민을 숨긴다」, C-050)
var holiday_day: int = -1
## 쓰러뜨린 경계 강적 (서장 잿빛 송곳니는 빼고) · 문지기 수 (승급 조건, C-202). RunState가 밤 깃발에서 세어 넣음
var strong_kills: int = 0
var gate_kills: int = 0
var hunger_days: int = 0
var next_uid: int = 1
## 감독 상태 (런이 넘겨줌, C-099): 동료 id → {star, traits, fit, level, exp, fatigue, injured, name}
var companions: Dictionary = {}
var rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _castle_center: Vector2 = Vector2(-1, -1)
## 자원 바 증감 (screens.md ⑧-1 ②): 마지막 낮이 시작될 때 가진 양 · 그 낮 동안 바뀐 양 (자원 6종 + 재료 아이템)
var prev_amounts: Dictionary = {}
var day_delta: Dictionary = {}
## 자원 바 고정 칸 2개: 재료 아이템 id ("" = 없음)
var pinned: Array[String] = ["", ""]
## 오늘 낮이 몇 시간 지났나 (0 ~ HOURS, 06:00부터). 낮 시계가 한 시간마다 work_hour를 부름 (R-09)
var hour: int = 0
## 오늘 낮이 몇 분 지났나 (0 ~ HOURS × 60). 1분마다 영지민이 걷고 캐고 나름 (C-009). hour = minute / 60
var minute: int = 0
## 오늘 06:00 정리(start_day)를 했나
var day_started: bool = false
## 밤 근무를 셈하는 중 (night_work): 이때 완공은 지난밤 일
var _night_working: bool = false
## 시각별 자원 (i번째 = 06:00 + i시간, amounts()). 어제 것과 비교해 자원 바 ▲▼ (어제 이맘때보다)
var today_snaps: Array = []
var yesterday_snaps: Array = []
## 오늘 낮 동안 모인 보고 문장 · 하루치를 나눠 쌓는 소수 (열쇠 → 남은 소수) · 오늘 받은 양 (열쇠 → 정수). 낮 도중 저장에도 들어감
var _day_report: Array[String] = []
## 화면 사건 기록에 아직 안 옮긴 문장 (바로 완공) · 방금 바로 완공된 건물 uid (화면이 안내 줄 · 빈 칸 깜빡임에 씀, 0 = 없음)
var events: Array[String] = []
var just_completed: int = 0
## 방금 완공된 집에 들어간 사람 한 줄 (C-078 「움막 완공: 토빈이 들어가 삽니다」, 화면이 안내 줄에 띄움)
var move_in_text: String = ""
var _acc: Dictionary = {}
var _got: Dictionary = {}


func _init(p_map: TerritoryMapData, p_rules: TerritoryRules = null) -> void:
	map = p_map.for_play()
	map.open_land(stage)
	rules = p_rules if p_rules != null else TerritoryRules.new()
	meal_line = rules.eat_below  # 식사 기준 처음 값 (C-116)
	logistics = Logistics.new(self)
	wages = WageLedger.new(self)
	kitchen = Kitchen.new(self)
	audit = AuditLogic.new(self)
	reasons = ReasonEvents.new(self)
	scale_events = ScaleEvents.new(self)
	band_events = BandEvents.new(self)
	life = VillageLife.new(self)
	day_scenes = DayScenes.new(self)
	life.unlock_pages("start")
	life.unread = false
	_start_village()  # 건축소 (C-063: 시작 창고 없음, 나무 · 돌은 영주 집 기본 상한 안)
	gold = rules.start_gold
	wood = rules.start_wood
	stone = rules.start_stone
	steel = rules.start_steel
	kitchen.add_dish(kitchen.dish_home(), "sebas_bread", rules.start_bread)  # 세바스가 실어 온 빵 (영주 집, C-024 · C-063)
	blood = rules.start_blood
	items = rules.start_items.duplicate()
	logistics._put("grain", rules.start_grain)  # 마차에 실어 온 곡식 자루 (C-130: 식당을 지으면 바로 귀리죽)
	book = ResidentBook.new(self)
	castle = CastleLogic.new(self)
	shop = ShopLogic.new(self)
	dark_merchant = DarkMerchantLogic.new(self)
	secret = SecretLogic.new(self)
	quest_board = QuestBoard.new(self)
	gate = GateLogic.new(self)
	book.start_population(rules.start_residents)
	var hut: Dictionary = buildings.filter(func(b: Dictionary) -> bool: return b.id == "hovel").front() if buildings.any(func(b: Dictionary) -> bool: return b.id == "hovel") else {}
	if not hut.is_empty():
		for i in book.people.size():  # 시작 움막엔 정원만큼 (나머지는 노숙으로 시작, 자동 배정)
			book.people[i].home = int(hut.uid) if i < home_beds(hut) else 0
	if rules.start_builder:
		book.add_start_people()  # 건축소 앞의 첫 건축공 토빈 (C-063 · C-076)
	book.assign_jobs()
	unlocks.got.clear()  # 시작 짐 (나무 · 돌 · 곡식)은 「처음 얻음」이 아님 (C-148): 벌목장 · 채석장에서 처음 들어올 때
	unlocks.start_new()
	unlocks.baseline(self)
	wages.reset_flow()  # 시작 금화는 「들어온 돈」이 아님 (C-186)


## 시작 마을 건물 하나의 영주 집 기준 자리 (지도 → 규칙 순)
func _start_offset(id: String) -> Vector2i:
	for entry: Dictionary in (map.start_village if not map.start_village.is_empty() else rules.start_village):
		if String(entry.id) == id:
			return Vector2i(int(entry.x), int(entry.y))
	return Vector2i(7, 2)


## 시작 마을 (C-021): 영주 집(C 칸) 옆에 창고 · 움막 · 우물을 다 지어진 채로. 자리가 막혔으면 건너뜀 (작은 시험 지도)
func _start_village() -> void:
	var home: Rect2i = map.castle_rect()
	if home.size == Vector2i.ZERO:
		return
	for entry: Dictionary in (map.start_village if not map.start_village.is_empty() else rules.start_village):
		var id: String = String(entry.id)
		var data: BuildingData = building_data(id)
		var pos: Vector2i = home.position + Vector2i(int(entry.x), int(entry.y))
		var free: bool = data != null
		for y in (data.size.y if free else 0):
			for x in data.size.x:
				if ground(pos + Vector2i(x, y)) != ".":
					free = false
		if not free and data != null:  # 자리가 막혔으면 가까운 빈 자리 (C-059: 건축소는 꼭 있어야 함)
			pos = _free_spot(pos, data.size)
			free = pos.x >= 0
		if not free:
			continue
		buildings.append({"uid": next_uid, "id": id, "pos": pos, "days_left": 0, "assigned": "", "level": 1, "upgrading": false,
			"build_min": 0.0, "work_min": 0.0, "cost": {}, "start": true})
		next_uid += 1
	logistics.dirty = true


# ── 조회 ──────────────────────────────────────────────

## 건물 데이터 캐시: id → BuildingData. 지도를 그릴 때 칸마다 불리므로 load()는 처음 한 번만
## (load()도 캐시를 쓰지만 경로 확인 비용이 커서, 칸 400개 × 건물 수만큼 부르면 한 번 그리기에 0.4초 걸렸음)
static var _data_cache: Dictionary = {}
static var _all_cache: Array[BuildingData] = []


static func building_data(id: String) -> BuildingData:
	var data: BuildingData = _data_cache.get(id)
	if data == null:
		if not ResourceLoader.exists(BUILDING_DIR + id + ".tres"):
			return null  # 없앤 건물 (C-021: 목재 야적장 · 석재 창고 · 옛 성문) — 옛 저장 · 옛 주문
		data = load(BUILDING_DIR + id + ".tres")
		_data_cache[id] = data
	return data


## 짓기 목록 · 건설 창 · 설계도 뽑기에서 빠지는 건물인가: 게임에서 숨긴 건물 (C-305, rules.hidden_buildings) ·
## 지도 능력을 꺼 둔 동안 (C-205) 박쥐 둥지. 데이터는 그대로
static func build_hidden(id: String) -> bool:
	if (load("res://data/territory/rules.tres") as TerritoryRules).hidden_buildings.has(id):
		return true
	if NightMapLogic.abilities_on():
		return false
	return (load("res://data/field/rules.tres") as FieldRules).map_ability_buildings.has(id)


## 지금 단계에서 지을 수 있는 건물
static func buildable_list(p_stage: int) -> Array[BuildingData]:
	if _all_cache.is_empty():
		for file_name in DirAccess.get_files_at(BUILDING_DIR):
			var path: String = BUILDING_DIR + file_name.trim_suffix(".remap")
			if path.ends_with(".tres"):
				_all_cache.append(building_data(path.get_file().trim_suffix(".tres")))
	var list: Array[BuildingData] = []
	for data in _all_cache:
		if build_hidden(data.id):
			continue
		if data.unlock_stage <= p_stage and not data.ruin_only and not data.castle_part:
			list.append(data)
	list.sort_custom(func(a: BuildingData, b: BuildingData) -> bool: return a.unlock_stage < b.unlock_stage or (a.unlock_stage == b.unlock_stage and a.id < b.id))
	return list


## 칸의 땅: "." 빈 땅, "F" 숲, "R" 바위, "C" 성, "B" 건물, "H" 약초밭, "M" 버섯 동굴, "X" 폐허 , "P" 포탈
func ground(pos: Vector2i) -> String:
	if building_at(pos) != {}:
		return "B"
	if not ruin_at(pos).is_empty():
		return "X"
	return base_ground(pos)


## 건물·폐허를 빼고 본 땅 (철거해 빈 땅이 된 나무 · 돌 칸은 "."). 지도 그리기·길찾기용 (빠름)
func base_ground(pos: Vector2i) -> String:
	var ch: String = map.tile(pos)
	if (ch == "F" or ch == "R") and cleared.has(_key(pos)):
		return "."
	return ch


## 땅 모양이 바뀐 칸 (개간·캐기·다시 자람): 화면이 지도 한 장 그림에서 그 칸만 다시 칠함 (C-010). 너무 쌓이면 통째로
var ground_changes: Array[Vector2i] = []
var ground_rebuild: bool = true


func mark_ground(c: Vector2i) -> void:
	if ground_changes.size() >= 2000:
		ground_changes.clear()
		ground_rebuild = true
	elif not ground_rebuild:
		ground_changes.append(c)


## 이 칸의 구역 이름 · 그 건물 보너스 (C-010). 구역이 없는 지도면 ""
func zone_name(pos: Vector2i) -> String:
	return String(map.zone_at(pos).get("name", ""))


func zone_bonus(b: Dictionary) -> float:
	return float((map.zone_at(b.pos).get("bonus", {}) as Dictionary).get(b.id, 0.0))


## 저장의 칸 좌표를 모두 off만큼 옮김 (옛 본 분지 저장 → 256 지도, C-010)
static func _shift_save(saved: Dictionary, off: Vector2i) -> Dictionary:
	var d: Dictionary = saved.duplicate(true)
	var shift_key := func(key: Variant) -> String:
		var c: Vector2i = cell_of(String(key)) + off
		return "%d,%d" % [c.x, c.y]
	for b: Dictionary in d.get("buildings", []):
		b.x = int(b.x) + off.x
		b.y = int(b.y) + off.y
	for list_key: String in ["cleared", "roads"]:
		d[list_key] = (d.get(list_key, []) as Array).map(shift_key)
	var depleted: Dictionary = {}
	for key: String in d.get("depleted", {}):
		depleted[shift_key.call(key)] = d.depleted[key]
	d.depleted = depleted
	var kinds: Dictionary = {}
	for key: String in d.get("road_kinds", {}):
		kinds[shift_key.call(key)] = d.road_kinds[key]
	d.road_kinds = kinds
	for p: Dictionary in (d.get("logistics", {}) as Dictionary).get("piles", []):
		p.x = int(p.x) + off.x
		p.y = int(p.y) + off.y
	return d


## "x,y" → 칸
static func cell_of(key: String) -> Vector2i:
	return Vector2i(int(key.get_slice(",", 0)), int(key.get_slice(",", 1)))


func building_at(pos: Vector2i) -> Dictionary:
	for b in buildings:
		if Rect2i(b.pos, building_data(b.id).size).has_point(pos):
			return b
	return {}


func by_uid(uid: int) -> Dictionary:
	for b in buildings:
		if b.uid == uid:
			return b
	return {}


## 낮에 짓는 사람 = 건축소 칸에 앉은 낮 · 연속 근무 영지민 (C-059). 동시에 지을 수 있는 현장 수
func builders() -> int:
	return book.builders("day").size()


## 공사 현장 수 (새로 짓기 + 업그레이드)
func under_construction() -> int:
	return buildings.filter(func(b: Dictionary) -> bool: return b.days_left > 0 or b.get("upgrading", false)).size()


## 건축공이 지을 현장 (주문 순서대로, C-059 4장). 예비 현장 (비용이 덜 모임, C-081)은 빼고, all이면 넣음
func build_queue(all: bool = false) -> Array[Dictionary]:
	var list: Array[Dictionary] = buildings.filter(func(b: Dictionary) -> bool: return is_build_site(b) and (all or not is_pending_site(b)))
	list.sort_custom(func(a: Dictionary, c: Dictionary) -> bool: return int(a.get("order", 0)) < int(c.get("order", 0)) if int(a.get("order", 0)) != int(c.get("order", 0)) else int(a.uid) < int(c.uid))
	return list


## 건축공을 기다리는 현장인가 (맡은 건축공이 없음)
func waiting_carpenter(b: Dictionary) -> bool:
	return is_build_site(b) and not is_pending_site(b) and logistics.crew_on(int(b.uid)) == 0 and not (b.id == "carpenter" and count_built("carpenter") == 0)


func count_built(id: String) -> int:
	return buildings.filter(func(b: Dictionary) -> bool: return b.id == id and b.days_left == 0).size()


## 피 상한 (C-022): 영주 집 레벨 = 영지 단계 × 100
func blood_cap() -> int:
	return rules.blood_cap_per_level * maxi(stage, 1) + research.effect("blood_cap")  # 지하실 피 항아리 (C-201)


## 영지 수용 = 다 지은 집마다 어른 정원의 합 (residents.md 8장, C-020: 예전 성 20 + 주거지 10씩을 바꿈)
func housing() -> int:
	var total: int = 0
	for b in buildings:
		if is_home(b):
			total += home_beds(b)
	return total


## 시작 마을(C-021) 말고는 아직 아무것도 안 지었나 (1일 아침 오프닝 · 첫 결정)
func only_start_village() -> bool:
	return buildings.all(func(b: Dictionary) -> bool: return b.get("start", false))


## C-076: 1일 떠돌이가 갈림길에 올 때가 됐나. [안내 받기] = 벌목장을 놓음 (완공 안 기다림) · [혼자 하기] = 첫 건물 완공 또는 10:00 중 먼저
func wanderers_ready() -> bool:
	gate.open_today()
	if not gate.wanderers_waiting:
		return false
	if guide_on:
		return buildings.any(func(b: Dictionary) -> bool: return b.id == "lumber_yard")
	return minute >= rules.wanderers_minute or buildings.any(func(b: Dictionary) -> bool:
		return not b.get("start", false) and int(b.days_left) == 0 and String(b.get("ruin", "")) == "")


## 다 지은 집인가 (1인용 · 2인용 · 여관 · 최고급)
func is_home(b: Dictionary) -> bool:
	var data: BuildingData = building_data(b.id)
	return b.days_left == 0 and data != null and data.beds > 0


## 집 단계 값 (C-188, rules.home_tiers): {name, beds, sleep, mood, upkeep}. level을 안 주면 지금 레벨. 집이 아니면 {}
func home_tier(b: Dictionary, level: int = 0) -> Dictionary:
	var tiers: Array = rules.home_tiers.get(String(b.get("id", "")), [])
	if tiers.is_empty():
		return {}
	var lv: int = level if level > 0 else int(b.get("level", 1))
	return tiers[clampi(lv, 1, tiers.size()) - 1]


## 집 어른 정원 (레벨 반영)
func home_beds(b: Dictionary) -> int:
	return int(home_tier(b).get("beds", building_data(b.id).beds))


## 집 잠 회복 (시간당, 레벨 반영)
func home_sleep(b: Dictionary) -> int:
	return int(home_tier(b).get("sleep", rules.sleep_rough))


## 집 종류 기분 [글, 값] 또는 [] (레벨 반영). 유지비를 못 낸 날은 없음
func home_mood_of(b: Dictionary) -> Array:
	var value: int = int(home_tier(b).get("mood", 0))  # 유지비가 밀린 날은 + 기분만 없음, − (여관)는 그대로 (C-257)
	return [] if value == 0 or (value > 0 and wages != null and wages.upkeep_short(b)) else [home_name(b), value]


## 건물 이름 (레벨 반영: 움막 → 판자집 → 석조 주택 · 창고 → 중형 창고 → 대형 창고, C-190). level을 안 주면 지금 레벨
func home_name(b: Dictionary, level: int = 0) -> String:
	if String(b.get("id", "")) == "portal" and level == 0 and not gate_lit:
		return "부서진 포탈" if bool(b.get("broken", false)) else "꺼진 포탈"
	var names: Array = rules.level_names.get(String(b.get("id", "")), [])
	if not names.is_empty():
		return String(names[clampi(level if level > 0 else int(b.get("level", 1)), 1, names.size()) - 1])
	return String(home_tier(b, level).get("name", building_data(b.id).display_name))


## 창고 한 채가 늘리는 상한 한 줄 (C-190): 「상한 나무 · 돌 +150 · 판자 · 벽돌 +75 · 쇠 · 재료 +50 · 식량 +75」
func store_text(b: Dictionary, level: int = 0) -> String:
	var data: BuildingData = building_data(b.id)
	var lv: int = level if level > 0 else int(b.get("level", 1))
	return "상한 나무 · 돌 +%d · 판자 · 벽돌 +%d · 쇠 · 재료 +%d · 식량 +%d" % [data.storage_cap("wood", lv), data.storage_cap("plank", lv), data.storage_cap("ore", lv), data.storage_cap("grain", lv)]


## 다 지은 이 건물 가운데 가장 높은 레벨 (없으면 0, C-191)
func best_level(id: String) -> int:
	var best: int = 0
	for b in buildings:
		if b.id == id and is_on(b):
			best = maxi(best, int(b.get("level", 1)))
	return best


## 1레벨보다 더 받는 몫 (rules.level_bonus × (레벨 − 1), C-191). level 0 = 영지에서 가장 높은 레벨 · key = 다른 이름의 값
func level_bonus(id: String, level: int = 0, key: String = "") -> float:
	return float(rules.level_bonus.get(key if key != "" else id, 0.0)) * maxi((level if level > 0 else best_level(id)) - 1, 0)


## 손님 자리 수 (C-213): 이 건물 · 레벨에 동시에 앉는 수. 0 = 자리 제한 없는 건물
func guest_seats(id: String, level: int) -> int:
	var table: Array = rules.guest_seats.get(id, [])
	return int(table[clampi(level, 1, table.size()) - 1]) if not table.is_empty() else 0


func guest_seats_of(b: Dictionary) -> int:
	return guest_seats(String(b.id), int(b.get("level", 1))) if not b.is_empty() else 0


## 「식탁 자리 4/6 · 2명 기다림」 (건물 창 · 툴팁). 자리 제한 없는 건물이면 ""
func guest_text(b: Dictionary) -> String:
	var seats: int = guest_seats_of(b)
	if seats <= 0 or int(b.get("days_left", 0)) > 0:
		return ""
	var waiting: int = logistics.guests_waiting(int(b.uid))
	return "%s %d/%d%s" % [rules.guest_seat_names.get(b.id, "자리"), logistics.guests_seated(int(b.uid)), seats, " · %d명 기다림" % waiting if waiting > 0 else ""]


## 그 레벨의 값 줄 (건물 창 「n레벨이 되면」 · 업그레이드 확인 창, C-191 · C-255): [{key, name, value, upkeep}]
## 지금 레벨과 다음 레벨을 key로 짝지어 다른 줄만 보여 줌. 유지비 줄은 upkeep = true (맨 아래). 밤 보너스는 창이 따로 적음
func level_rows(b: Dictionary, level: int) -> Array[Dictionary]:
	var id: String = String(b.id)
	var data: BuildingData = building_data(id)
	var rows: Array[Dictionary] = []
	var add := func(key: String, name: String, value: String, upkeep: bool = false) -> void:
		rows.append({"key": key, "name": name, "value": value, "upkeep": upkeep})
	var br: BattleRules = load("res://data/battle/rules.tres")
	var up: int = maxi(level - 1, 0)
	var at: Callable = func(table: Variant) -> Variant: return table[clampi(level, 1, table.size()) - 1]
	var pct := func(x: float) -> String: return "%d%%" % roundi(x * 100.0)
	var tier: Dictionary = home_tier(b, level)
	if not tier.is_empty():  # 집 4종 (C-188)
		add.call("beds", "사는 사람", "%d명" % int(tier.beds))
		add.call("sleep", "잠 회복", "−%d / 시간" % int(tier.sleep))
		add.call("mood", "기분", ("%+d" % int(tier.mood)).replace("-", "−") if int(tier.mood) != 0 else "0")
		add.call("upkeep", "유지비", "금화 %d / 일" % int(tier.upkeep) if int(tier.upkeep) > 0 else "없음", true)
		return rows
	if id == "storehouse":  # 창고 (C-190)
		add.call("cap_wood", "나무 · 돌 상한", "+%d" % data.storage_cap("wood", level))
		add.call("cap_plank", "판자 · 벽돌 상한", "+%d" % data.storage_cap("plank", level))
		add.call("cap_ore", "쇠 · 재료 상한", "+%d" % data.storage_cap("ore", level))
		add.call("cap_grain", "식량 상한", "+%d" % data.storage_cap("grain", level))
		return rows
	var kind: String = data.slot_kind()
	if kind != "" and id != "hunting_lodge":  # 일하는 칸 (C-194). 사냥막은 아래 「모험가 칸」
		add.call("slots", "%s 칸" % (data.worker if data.worker != "" else ResidentBook.JOB_TEXT[kind]), "%d" % data.slots(kind, level))
	if logistics.produce_res(b) != "" or id == "hospital":
		add.call("bonus", "레벨 보너스", "+" + pct.call(level_step(id) * up))
	match id:
		"canteen", "hospital":
			add.call("seats", String(rules.guest_seat_names[id]), "%d" % guest_seats(id, level))
		"tax_office":
			add.call("tax", "버는 금화", "×%s" % String.num(1.0 + level_bonus(id, level), 2))
		"well":
			add.call("aura", "영지 기분", "+%d" % roundi(level_bonus(id, level)))
		"lord_statue":
			add.call("aura", "영지 기분", "+%d" % (data.aura_mood + roundi(level_bonus(id, level))))
		"stable":
			add.call("ride", "마차 이동 시간", "−" + pct.call(level_bonus(id, level)))
		"herb_hut":
			add.call("checkup", "하루 사혈", "%d명" % (at.call(rules.checkup_slots) + research.effect("clinic_checkup_plus")))
			add.call("seats", "진료 자리", "%d" % guest_seats(id, level))
		"bathhouse":
			add.call("bath", "저녁 손님", "%d명" % (rules.bath_visitors + roundi(level_bonus(id, level))))
		"tavern":
			add.call("seats", "술자리", "%d" % guest_seats(id, level))
			add.call("guests", "저녁 손님", "%d명" % (guest_seats(id, level) * rules.tavern_rounds))
			add.call("notice", "구인 공고", "하루 %d번" % at.call(rules.notice_per_day))
			add.call("applicants", "공고 지원자", "%d~%d명" % [rules.hire_notice_min + at.call(rules.notice_extra), rules.hire_notice_max + at.call(rules.notice_extra)])
			add.call("skilled", "숙련 지원자", pct.call(at.call(rules.notice_skilled_chance)))
		"shop":
			add.call("stock", "물건 수량", "+%d" % roundi(level_bonus(id, level)))
		"portal":
			add.call("hops", "한 밤 건너가기", "%d번" % at.call((load("res://data/field/rules.tres") as FieldRules).portal_hops) if level > 1 else "2레벨부터")
		"hunters_guild":
			add.call("night", "밤에 데려갈 동료", "%d명" % (rules.guild_slots_story[mini(level, 3)] if realm_money else at.call(rules.guild_slots)))
		"hunting_lodge":
			add.call("lodge", "모험가 칸", "%d" % at.call(rules.lodge_seats))
			add.call("make", "생산", "×%s" % String.num(1.0 + level_step(id) * up, 2))
		"training_yard":
			add.call("seats", "자리", "%d" % at.call(rules.training_seats))
			add.call("spar", "받는 경험", pct.call(at.call(rules.spar_ratio)))
		"fence":
			add.call("hold", "앞줄 적 묶음", "%d초" % roundi(br.fence_hold + br.fence_hold_lv * up))
		"watchtower":
			add.call("hit", "적 하나 피해", "HP " + pct.call(br.tower_damage_pct + br.tower_damage_lv * up))
		"crossbow_tower":
			add.call("hit", "적 모두 피해", "HP " + pct.call(br.crossbow_damage_pct + br.crossbow_damage_lv * up))
		"torch_pillar":
			add.call("atk", "우리 편 공격", "+" + pct.call(br.torch_attack + br.torch_attack_lv * up))
		"castle_gate":
			add.call("gate", "적 −1인 웨이브", "%d웨이브까지" % level)
		"blast_furnace":
			add.call("steel", "강철", "×%s" % String.num(1.0 + rules.furnace_iron + level_bonus(id, level), 2))
			add.call("enhance", "강화 금화", "−" + pct.call(rules.furnace_enhance_cut + level_bonus(id, level, "blast_enhance")))
		"donor_fountain":
			add.call("fountain", "새벽마다 피", "+%d" % rules.fountain_blood)
		"bat_nest":
			add.call("scout", "박쥐 정찰", "+%d" % (1 + roundi(level_bonus(id, level))))
		"lord_hall":
			add.call("feast_mood", "연회 기분", "+%d" % (rules.feast_mood + roundi(level_bonus(id, level))))
			add.call("feast_sus", "연회 의심", "−%d" % (rules.feast_suspicion + roundi(level_bonus(id, level))))
	return rows


## 지금 → 다음 레벨에서 바뀌는 줄만 (C-255): [{name, now, next, upkeep}]. 유지비 줄은 맨 아래
func level_changes(b: Dictionary, level: int, next: int) -> Array[Dictionary]:
	var now_rows: Dictionary = {}
	for r in level_rows(b, level):
		now_rows[r.key] = r
	var out: Array[Dictionary] = []
	var tail: Array[Dictionary] = []
	for r in level_rows(b, next):
		var was: String = String(now_rows[r.key].value) if now_rows.has(r.key) else "없음"
		if was == String(r.value):
			continue
		(tail if bool(r.upkeep) else out).append({"name": r.name, "now": was, "next": r.value, "upkeep": r.upkeep})
	out.append_array(tail)
	return out


## 업그레이드 공사 시간 (게임 분): upgrade()와 같은 식 (C-255)
func upgrade_minutes(b: Dictionary) -> float:
	return float(building_data(b.id).build_seconds) * float(rules.upgrade_time_mult.get(int(b.get("level", 1)) + 1, 1.5)) * edict_build_mult()


## 하루 음식 (인분, 대충): 사람마다 하루 포만감 약 −40 ÷ 한 끼 약 +25 = 1.6인분 · 동료 2 · 포로 1 (C-024)
func food_need() -> int:
	return ceili(food_need_exact())


func food_need_exact() -> float:
	var humans: int = companions.keys().filter(func(id: String) -> bool: return not companions[id].get("kin", false)).size()
	return book.people.size() * 1.6 + humans * rules.food_per_companion + castle.prisoners.size() * rules.food_per_prisoner


## C-026 · C-064: 영지민으로 살던 동료 후보 중 받은 날이 before_day 전인 사람을 명단에서 빼고 돌려줌 (받은 다음 날 18:00에 드러남)
## [{unit, seat (주인 칸에 앉아 있던 건물 uid, 0 = 없음), fatigue, name}]. 런이 동료로 받고 주인 칸에 다시 앉힘
func reveal_companions(before_day: int = 999) -> Array[Dictionary]:
	var list: Array[Dictionary] = []
	for p in book.people.duplicate():
		var unit: String = String(p.get("companion_id", ""))
		if unit == "" or int(p.get("companion_since", 0)) >= before_day:
			continue
		var seat: int = int(p.work) if p.job in ResidentBook.OWNER_JOBS and int(p.work) != 0 else 0
		list.append({"unit": unit, "seat": seat, "fatigue": int(p.fatigue), "name": String(p.name)})
		book.remove(p)
		companions_revealed = true
	return list


## 건물 잠금 (C-148 열림 사슬, buildings.md 1장): "" 지을 수 있음 · 아니면 열리는 조건 한 줄 (「판자를 처음 만들면 열립니다」)
func build_lock(id: String) -> String:
	var bdata: BuildingData = building_data(id)
	if bdata != null and bdata.blueprint and not blueprints.has(id):
		return "설계도가 있어야 (밤에서)"
	return unlocks.lock_line(self, id)


## 명품 (C-054): 이 건물에 맞는 장인 (밤에서 데려온)이 앉아 있으면 1 (「장인의 긍지」 1.5), 아니면 0
func masterwork(b: Dictionary) -> float:
	if b.is_empty() or int(b.get("days_left", 0)) > 0:
		return 0.0
	var pride: float = 1.0 + edict_value("artisan_pride") / 100.0  # 칙령 「장인의 긍지」 (C-297)
	return pride if not book.master_of(b).is_empty() else 0.0


## 그 종류 건물 중 가장 큰 명품 값
func masterwork_of(id: String) -> float:
	var best: float = 0.0
	for b in buildings:
		if b.id == id:
			best = maxf(best, masterwork(b))
	return best


## 영지에 있는 장인 종류 (영지민 · 지하 감옥 포로)
func artisan_kinds() -> Array[String]:
	var list: Array[String] = []
	for p in book.people:
		if String(p.get("artisan", "")) != "":
			list.append(String(p.artisan))
	for q in castle.prisoners:
		if String(q.get("artisan", "")) != "":
			list.append(String(q.artisan))
	return list


## 설계도 하나 주기 (C-053 · C-054): want가 있고 아직 없으면 그것, 아니면 아직 없는 설계도 건물 중 무작위. 다 있으면 ""
func grant_blueprint(roll: RandomNumberGenerator, want: String = "") -> String:
	last_blueprint_bonus = ""
	if want != "" and blueprint_useful(want):
		_take_blueprint(want)
		return want
	var options: Array[String] = blueprint_options()
	if options.is_empty():
		return ""
	var got: String = options[roll.randi_range(0, options.size() - 1)]
	_take_blueprint(got)
	return got


## 지금 받아서 쓸 수 있는 설계도인가 (C-307): 아직 없음 · 숨긴 건물 아님 · 포탈 아님 (승급이 줌, C-112) · 지금 단계에서 지을 수 있음 · 짝이 되는 건물이 있음 (용광로 = 제련소)
func blueprint_useful(id: String) -> bool:
	var data: BuildingData = building_data(id)
	if data == null or not data.blueprint or blueprints.has(id) or id == "portal" or build_hidden(id) or data.unlock_stage > stage:
		return false
	var pair: String = String(rules.blueprint_needs.get(id, ""))
	return pair == "" or count_built(pair) > 0


## 지금 보상으로 나올 수 있는 설계도 목록 (전리품 카드 · 무작위 보상이 같이 씀, C-307)
func blueprint_options() -> Array[String]:
	var list: Array[String] = []
	for data: BuildingData in buildable_list(stage):
		if blueprint_useful(data.id):
			list.append(data.id)
	return list


## 성의 포탈 (C-335, 새 이야기): 지을 수 없고 처음부터 서 있는 포탈. 부서진 채 시작해 (건물의 broken) 고치면 꺼진 포탈. gate_lit = 밤에 거점과 이어져 켜졌나 (RunState.sync_portal이 넣음)
var old_gate: bool = false
var gate_lit: bool = true


## 포탈을 세우고 (없을 때만) 켜짐을 맞춤. 정한 자리가 막혔으면 가까운 빈 자리
func set_old_gate(lit: bool) -> void:
	old_gate = true
	gate_lit = lit
	for b in buildings:
		if b.id == "portal":
			if lit and (bool(b.get("broken", false)) or int(b.days_left) > 0):  # 이야기가 거점을 먼저 연 경우 (C-325): 다 고친 것으로
				b.erase("broken")
				b.erase("need")
				b.days_left = 0
				logistics.dirty = true
			return
	var home: Rect2i = map.castle_rect()
	if home.size == Vector2i.ZERO:
		return
	var pos: Vector2i = _free_spot(home.position + rules.old_gate_at, building_data("portal").size)
	if pos.x < 0:
		return
	buildings.append({"uid": next_uid, "id": "portal", "pos": pos, "days_left": 0, "assigned": "", "level": 1, "upgrading": false,
		"build_min": 0.0, "work_min": 0.0, "cost": {}, "start": true})
	if not lit:
		buildings[-1]["broken"] = true
	next_uid += 1
	logistics.dirty = true


func gate_building() -> Dictionary:
	for b in buildings:
		if b.id == "portal":
			return b
	return {}


## 성의 포탈이 멀쩡한가 (고치는 중이면 아직): 그래야 밤에 마을과 이을 수 있음
func gate_whole() -> bool:
	var b: Dictionary = gate_building()
	return b.is_empty() or (not bool(b.get("broken", false)) and int(b.days_left) == 0)  # 세울 땅이 없던 옛 저장은 막지 않음


## 부서진 포탈 고치기 (C-335): 보통 공사처럼 줄을 서고 건축공이 고침. 재료가 모자라면 예비 현장
func repair_gate() -> bool:
	var b: Dictionary = gate_building()
	if b.is_empty() or not bool(b.get("broken", false)) or gate.opening:
		return false
	b.erase("broken")
	b.days_left = 1
	b.build_min = float(rules.gate_repair_minutes) * edict_build_mult()
	_open_site(b, rules.gate_repair_cost)
	return true


## 설계도를 받음 → 재료 · 짓기 목록에 열림 · 아침 알림 (C-307)
func _take_blueprint(id: String) -> void:
	blueprints.append(id)
	_give_blueprint_mats(id)
	unlocks.note_blueprint(id)


## 설계도와 같이 받는 마법 재료 (C-173): 그 건물 cost_magic 한 번 지을 만큼 · 처음 한 번만 · 포탈 설계도는 빼기. {} = 없음
func blueprint_bonus(id: String) -> Dictionary:
	var data: BuildingData = building_data(id)
	if id == "portal" or blueprint_mats.has(id) or data == null:
		return {}
	return data.cost_magic.duplicate()


## 「 + 그림자 비단 3」 (없으면 "")
func blueprint_bonus_text(id: String) -> String:
	var parts: PackedStringArray = []
	var bonus: Dictionary = blueprint_bonus(id)
	for key: String in bonus:
		parts.append("%s %d" % [resource_name(key), int(bonus[key])])
	return " + " + " · ".join(parts) if not parts.is_empty() else ""


func _give_blueprint_mats(id: String) -> void:
	last_blueprint_bonus = blueprint_bonus_text(id)
	var bonus: Dictionary = blueprint_bonus(id)
	if bonus.is_empty():
		return
	blueprint_mats.append(id)
	for key: String in bonus:
		gain(key, int(bonus[key]))  # 상한을 넘으면 넘친 물건 창 (logistics)


## 방어선 (C-057): 영주 집 반경 rules.defense_radius (8칸) 안에 서 있는 멀쩡한 방어 시설 수 {fence, tower, gate, crossbow, torch}
const DEFENSE_IDS: Dictionary = {"fence": "fence", "watchtower": "tower", "castle_gate": "gate", "crossbow_tower": "crossbow", "torch_pillar": "torch"}


## 손볼 방어 시설이 있나 (C-305): 숨기지 않은 시설이 서 있거나 지금 지을 수 있음. 아니면 안내 글에서 방어 시설 말을 뺌
func defense_ready() -> bool:
	for id: String in DEFENSE_IDS:
		if build_hidden(id):
			continue
		if building_data(id).unlock_stage <= stage and build_lock(id) == "":
			return true
		if buildings.any(func(b: Dictionary) -> bool: return b.id == id):
			return true
	return false


func in_defense_line(b: Dictionary) -> bool:
	return center_of(b).distance_to(castle_center()) <= rules.defense_radius


func defense_counts() -> Dictionary:
	var counts: Dictionary = {}
	for b in buildings:
		if DEFENSE_IDS.has(b.id) and int(b.days_left) == 0 and String(b.get("damaged", "")) == "" and in_defense_line(b):
			var key: String = DEFENSE_IDS[b.id]
			counts[key] = int(counts.get(key, 0)) + 1
			if int(b.get("level", 1)) > int(counts.get(key + "_lv", 1)):  # 가장 높은 레벨 (C-191, 2레벨부터 적음)
				counts[key + "_lv"] = int(b.level)
	return counts


## 처음 3일에 잠긴 기능 (사혈 · 밤 근무 · 집사 지침 · 지하 감옥 · 서약 · 장터 · 알현): 잠겼으면 이유, 아니면 ""
func feature_lock() -> String:
	return "감찰관이 다녀간 뒤에 (%d일부터)" % (rules.inspection_day + 1) if first_days and day <= rules.inspection_day else ""


## 지도의 과일 덤불 칸 "x,y" (처음 한 번 지도에서 찾아 둠)
func fruit_bushes() -> Array[String]:
	if _bushes.is_empty():
		for y in map.rows.size():
			var x: int = map.rows[y].find("Y")
			while x >= 0:
				_bushes.append("%d,%d" % [x, y])
				x = map.rows[y].find("Y", x + 1)
		if _bushes.is_empty():
			_bushes.append("")  # 덤불 없는 지도: 다시 찾지 않게
	return _bushes.filter(func(k: String) -> bool: return k != "")


## 지금 딸 수 있는 덤불
func ripe_bushes() -> Array[String]:
	return fruit_bushes().filter(func(k: String) -> bool: return day >= int(bush_ripe_day.get(k, -1)))


## 식당이 밥을 주나 (완공 · 켜짐 · 주인 있음, residents.md 7-1)
func canteen_serving() -> bool:
	return buildings.any(func(b: Dictionary) -> bool: return b.id == "canteen" and efficiency(b) > 0.0)


## 이 자리에서 반경 안의 완공된 건물 하나 (없으면 {})
func nearest_built(id: String, pos: Vector2, radius: float) -> Dictionary:
	for b in buildings:
		if b.id == id and b.days_left == 0 and center_of(b).distance_to(pos) <= radius:
			return b
	return {}


func center_of(b: Dictionary) -> Vector2:
	return Vector2(b.pos) + Vector2(building_data(b.id).size) / 2.0


## 성 가운데 (지도의 C 칸들)
func castle_center() -> Vector2:
	if _castle_center.x < 0:
		var r: Rect2i = map.castle_rect()
		_castle_center = Vector2(r.position) + Vector2(r.size) / 2.0 if r.size != Vector2i.ZERO else Vector2(map.size()) / 2.0
	return _castle_center


## 공사 현장 자리 (지도 위 영지민 걷기용)
func work_sites() -> Array[Vector2]:
	var sites: Array[Vector2] = []
	for b in buildings:
		if b.days_left > 0 or b.get("upgrading", false):
			sites.append(center_of(b))
	return sites


## 영주 하루 식사 피: 영지 단계별 3 · 5 · 10 (C-050, resources.md 2-3)
func lord_meal() -> int:
	var list: PackedInt32Array = rules.meal_lord_by_stage
	return list[clampi(stage - 1, 0, list.size() - 1)] if not list.is_empty() else rules.meal_lord



# ── 폐허 (day-play.md 9-1) ────────────────────────────

## 이 칸의 아직 안 치운 폐허 (없으면 {}). 지도를 그릴 때 칸마다 불리므로 칸 → 폐허를 한 번만 계산해 둔다
func ruin_at(pos: Vector2i) -> Dictionary:
	if _ruin_cells.is_empty() and not map.ruins.is_empty():
		for r: Dictionary in map.ruins:
			if r.building == "":
				continue
			var size: Vector2i = building_data(r.building).size
			for y in size.y:
				for x in size.x:
					_ruin_cells[Vector2i(r.x + x, r.y + y)] = r
	var r: Dictionary = _ruin_cells.get(pos, {})
	return {} if r.is_empty() or cleared_ruins.has(r.id) else r


## 남은 보상 묶음 수 (옛 저장에서 뒤진 만큼 뺌)
func searches_left(ruin_id: String) -> int:
	var r: Dictionary = map.ruin(ruin_id)
	if r.is_empty() or cleared_ruins.has(ruin_id):
		return 0
	return r.loot.size() - ruin_searches.get(ruin_id, 0)


## 폐허 칸 (building은 크기만 씀, C-038)
func ruin_rect(r: Dictionary) -> Rect2i:
	return Rect2i(Vector2i(int(r.x), int(r.y)), building_data(r.building).size)


## 잔해 철거 (C-059 3장): 남은 잔해 뒤지기 보상(loot) + 재료(debris)가 바로 자원에, 폐허는 치워져 빈 땅. 보고 문장
func _clear_ruin(r: Dictionary) -> String:
	var got: Dictionary = {}
	for i in range(int(ruin_searches.get(r.id, 0)), r.loot.size()):
		for key: String in r.loot[i]:
			got[key] = int(got.get(key, 0)) + int(r.loot[i][key])
	var debris: Dictionary = r.get("debris", {})
	for key: String in debris:
		got[key] = int(got.get(key, 0)) + int(debris[key])
	for key: String in got:
		gain(key, int(got[key]))
	cleared_ruins[r.id] = true
	ruin_searches[r.id] = r.loot.size()
	logistics.dirty = true
	return "잔해를 치웠습니다: %s" % (loot_text(got) if not got.is_empty() else "나온 것 없음")


## 공사 현장 열기 (C-059 4장 · C-116): 놓을 때는 아무것도 안 묶음. 비용 전부를 need에 두고 (= 예비 현장),
## 창고에 다 모인 순간 (놓은 순서대로) 한꺼번에 차감 → 보통 현장. 주문 순서를 적음
func _open_site(b: Dictionary, cost: Dictionary) -> void:
	var need: Dictionary = {}
	for key: String in cost:
		if int(cost[key]) > 0:
			need[key] = int(cost[key])
	b.cost = cost.duplicate()
	if not need.is_empty():
		b.need = need
	b.work_min = 0.0
	b.order = site_seq
	site_seq += 1
	logistics.dirty = true
	if need.is_empty():
		logistics.wake_builders()  # C-100: 노는 건축공이 그 순간 출발
	else:
		settle_pending_sites(true)  # 처음부터 다 있으면 (앞에 같은 자원을 기다리는 현장이 없을 때) 바로 보통 현장


## 건축공이 붙을 수 있는 현장인가: 새로 짓기 · 업그레이드 중 (예비 현장 포함, 건축공은 build_queue에서 거름)
func is_build_site(b: Dictionary) -> bool:
	return b.days_left > 0 or b.get("upgrading", false)


# ── 예비 현장 (C-081 · C-116): 비용이 모자라도 놓고, 창고에 다 모이면 놓은 순서대로 한꺼번에 차감 ──

## 아직 모자란 것이 있는 현장인가
func is_pending_site(b: Dictionary) -> bool:
	return not (b.get("need", {}) as Dictionary).is_empty()


## 예비 현장 목록 (놓은 순서 = order)
func pending_sites() -> Array[Dictionary]:
	return build_queue(true).filter(func(b: Dictionary) -> bool: return is_pending_site(b))


## 이 현장에 이미 낸 것 (비용 − 모자란 것). 새 규칙 (C-116)에서는 차감 전 0 · 차감 뒤 비용 전부, 옛 저장 (C-081)만 그 사이
func bound(b: Dictionary) -> Dictionary:
	var out: Dictionary = {}
	var need: Dictionary = b.get("need", {})
	for key: String in b.get("cost", {}):
		var n: int = int(b.cost[key]) - int(need.get(key, 0))
		if n > 0:
			out[key] = n
	return out


## 옛 저장 (C-081)에서 예비 현장에 이미 묶여 있는 이 자원의 합. 새 규칙 (C-116)에서는 늘 0
func bound_total(key: String) -> int:
	var n: int = 0
	for b in buildings:
		if is_pending_site(b):
			n += int(bound(b).get(key, 0))
	return n


## 기다리는 예비 현장들에 아직 필요한 이 자원의 합 (자원 바 툴팁 「기다리는 현장에 필요 n」, C-116)
func pending_need_total(key: String) -> int:
	var n: int = 0
	for b in buildings:
		if is_pending_site(b):
			n += int((b.need as Dictionary).get(key, 0))
	return n


## 예비 현장 정산 (C-116): 놓은 순서대로 보며, 모자란 것 (need)이 창고에 다 있으면 한꺼번에 차감 → 보통 현장.
## 앞 현장이 기다리는 자원은 뒤 현장이 먼저 못 씀 (다른 자원만 쓰는 뒤 현장은 먼저 됨). quiet면 알림 없음 (놓자마자 된 경우)
var _settling: bool = false
func settle_pending_sites(quiet: bool = false) -> void:
	if _settling or buildings.is_empty() or logistics == null:
		return
	_settling = true
	var waiting: Dictionary = {}  # 앞 현장이 기다리는 자원
	for b in pending_sites():
		var need: Dictionary = b.need
		var ready: bool = true
		for key: String in need:
			if waiting.has(key) or available(key) < int(need[key]):
				ready = false
		if not ready:
			for key: String in need:
				waiting[key] = true
			continue
		wages.tag("spent", "건설")
		pay(need)
		wages.tag_clear()
		b.erase("need")
		if not quiet:
			events.append("%s 현장에 재료가 다 모였습니다. 건축공이 갑니다." % building_data(b.id).display_name)
		logistics.dirty = true
		logistics.wake_builders()  # C-100: 다 모인 순간 출발
	_settling = false


## 이 자원이 비용으로 창고 상한보다 많이 필요한가 (놓을 때 경고, C-116). [자원, 비용, 상한] 목록
func over_capacity(cost: Dictionary) -> Array:
	var out: Array = []
	for key: String in cost:
		if Logistics.STORED.has(key):
			var cap: int = logistics.capacity(key)
			if cap >= 0 and int(cost[key]) > cap:
				out.append([key, int(cost[key]), cap])
	return out


## 현장 창 「먼저 ▲」: 이 예비 현장을 맨 앞으로
func blueprint_first(uid: int) -> void:
	var b: Dictionary = by_uid(uid)
	if b.is_empty():
		return
	b.order = mini(_lowest_order(), int(b.get("order", 0))) - 1
	settle_pending_sites()


## 예비 현장 중 몇 번째인가 (1부터, 아니면 0)
func pending_rank(b: Dictionary) -> int:
	var list: Array[Dictionary] = pending_sites()
	for i in list.size():
		if int(list[i].uid) == int(b.uid):
			return i + 1
	return 0


## 「나무 15 / 20 · 돌 0 / 2」 (창고 / 비용, 아직 차감 안 된 것만, 금화 포함, C-116). 옛 저장에서 이미 묶인 몫은 창고 쪽에 더함
func blueprint_text(b: Dictionary) -> String:
	var parts: PackedStringArray = []
	var got: Dictionary = bound(b)
	for key: String in b.get("need", {}):
		parts.append("%s %d / %d" % [resource_name(key), int(got.get(key, 0)) + maxi(available(key), 0), int(b.cost[key])])
	return " · ".join(parts)


## 이 현장의 공사 시간 (건축 ★1 건축공 기준 분). 예전 저장이면 건물 데이터로 다시 셈
func build_minutes(b: Dictionary) -> float:
	if b.has("build_min"):
		return float(b.build_min)
	var base: float = float(building_data(b.id).build_seconds)
	if b.get("upgrading", false):
		base *= float(rules.upgrade_time_mult.get(int(b.get("level", 1)) + 1, 1.5))
	return base * edict_build_mult()


## 칙령 「부지런한 망치」: 건설 시간 −20% (새로 여는 현장부터)
func edict_build_mult() -> float:
	return maxf(1.0 - edict_value("busy_hands") / 100.0, 0.1)


## 남은 공사 시간 (건축 ★1 기준 분, 올림)
func build_minutes_left(b: Dictionary) -> int:
	return maxi(ceili(build_minutes(b) - float(b.get("work_min", 0.0)) - 0.0001), 0)


## 공사 진행 0~1 (진행 막대)
func build_progress(b: Dictionary) -> float:
	var total: float = build_minutes(b)
	return 1.0 if total <= 0.0 else clampf(float(b.get("work_min", 0.0)) / total, 0.0, 1.0)


## 공사를 amount분(건축 ★1 기준) 진행. 다 차면 완공 · 레벨 업 → true
func add_build_work(b: Dictionary, amount: float) -> bool:
	if not is_build_site(b) or is_pending_site(b):  # 예비 현장은 아직 못 지음 (C-081)
		return false
	b.work_min = float(b.get("work_min", 0.0)) + amount
	if float(b.work_min) + 0.0001 < build_minutes(b):
		return false
	b.work_min = 0.0
	b.erase("build_min")
	if b.get("upgrading", false):
		b.upgrading = false
		b.level = int(b.get("level", 1)) + 1
		var data: BuildingData = building_data(b.id)
		var bonus: String = String(BONUS_TEXT.get(data.night_bonuses[b.level - 2], "")) if data.night_bonuses.size() >= b.level - 1 else ""
		var line: String = "%s %d레벨!" % [data.display_name, b.level] + (" 밤 보너스: " + bonus if bonus != "" else "")
		if data.beds > 0 or rules.level_names.has(b.id):  # 집 · 창고는 단계마다 이름이 바뀜 (C-188 · C-190)
			line = "%s → %s" % [home_name(b, int(b.level) - 1), home_name(b)] + (" 밤 보너스: " + bonus if bonus != "" else "")
		_day_report.append(line)
		events.append(line)
		logistics.dirty = true
		book.assign_jobs()  # 건축소 칸이 늘었을 수 있음
	else:
		b.days_left = 0
		_complete_now(b, "완공")
	return true


## 바로 완공: 완공 문장은 오늘 보고와 화면 사건 기록(take_events)에, 집·일자리 다시 정함
func _complete_now(b: Dictionary, label: String) -> void:
	var lines: Array[String] = []
	_on_completed(b, label, lines)
	var moved: Array[Dictionary] = book.assign_homes(int(b.uid))  # 집이면 노숙하던 사람이 바로 들어감 (C-078)
	move_in_text = ""
	if is_home(b):
		var names: Array[String] = []
		for m: Dictionary in moved:
			if int(m.uid) == int(b.uid):
				names.append(String(m.person.name))
				logistics.walk_home(m.person)  # 놀고 있으면 바로 걸어감 (일하는 중이면 근무가 끝난 뒤)
		if not names.is_empty():
			move_in_text = "%s 완공: %s 들어가 삽니다" % [home_name(b),
				BattleTypes.josa(names[0], "이", "가") if names.size() == 1 else "%s 외 %d명이" % [names[0], names.size() - 1]]
			lines.append(move_in_text)
	_day_report.append_array(lines)
	events.append_array(lines)
	book.assign_jobs()
	just_completed = b.uid


## 화면이 사건 기록에 옮길 문장 (바로 완공 등). 가져가면 비움
func take_events() -> Array[String]:
	var list: Array[String] = events.duplicate()
	events.clear()
	return list


## 보상 하나 받기: 자원(gold·blood·wood·stone·steel·ore·food)·식량 재료 · meat(밤 전리품 고기) 또는 재료·소모품 아이템 (소모품은 런이 소지품으로 옮김).
## 상한을 넘으면 넘침 창 (C-059)
func gain(key: String, amount: int) -> void:
	match key:
		"blood":
			blood = clampi(blood + amount, 0, maxi(blood_cap(), blood))
		"meat":
			logistics.add("meat", amount * rules.food_per_meat)  # 밤 전리품 고기 1 → 고기 재료 3 (C-024)
		_:
			if RESOURCE_NAMES.has(key):
				set(key, int(get(key)) + amount)
			elif Logistics.STORED.has(key):
				logistics.add(key, amount)
			else:
				items[key] = items.get(key, 0) + amount
	if amount > 0:
		settle_pending_sites()  # 재료 아이템이 비용이면 (C-116)


## 자원이나 재료 아이템을 얼마나 가졌나 (보관된 양)
func amount_of(key: String) -> int:
	if RESOURCE_NAMES.has(key):
		return int(get(key))
	return logistics.stock(key) if Logistics.STORED.has(key) else int(items.get(key, 0))


## 새 주문에 쓸 수 있는 양 (C-059: 주문할 때 바로 빠지므로 가진 양 그대로)
func available(key: String) -> int:
	return amount_of(key)


## 비용 사전 {gold·wood·stone·steel·blood·food·아이템 id: 수}을 낼 수 있나
func can_pay(cost: Dictionary) -> bool:
	for key: String in cost:
		if available(key) < int(cost[key]):
			return false
	return true


func pay(cost: Dictionary) -> void:
	for key: String in cost:
		var amount: int = int(cost[key])
		if RESOURCE_NAMES.has(key):
			set(key, int(get(key)) - amount)
		elif Logistics.STORED.has(key):
			logistics.remove(key, amount)
		elif amount > 0:
			items[key] = items.get(key, 0) - amount


## 비용의 ratio만큼 돌려받기 (철거 50%)
func refund(cost: Dictionary, ratio: float) -> void:
	for key: String in cost:
		var amount: int = floori(int(cost[key]) * ratio)
		if amount > 0:
			gain(key, amount)


## 이름 (자원·아이템): "나무", "가죽"
static func resource_name(key: String) -> String:
	if RESOURCE_NAMES.has(key):
		return RESOURCE_NAMES[key]
	const INGREDIENT_NAMES: Dictionary = {"grain": "곡식", "fish": "생선", "meat": "고기", "fruit": "과일", "flour": "밀가루", "smoked": "훈제 고기", "bread": "빵"}
	if INGREDIENT_NAMES.has(key):
		return INGREDIENT_NAMES[key]
	if MAGIC_NAMES.has(key):
		return MAGIC_NAMES[key]
	var path: String = "res://data/items/%s.tres" % key
	return (load(path) as ItemData).display_name if ResourceLoader.exists(path) else key


## 재료 이름 + 방향 글자 (C-169): 「빛바랜 경전 (남)」. 방향이 없는 자원은 이름만
func material_label(key: String) -> String:
	var dir: String = String(rules.material_dir.get(key, ""))
	return resource_name(key) + (" (%s)" % dir if dir != "" else "")


## 비용 → "금화 10 · 나무 20 · 돌 10" (0은 뺌)
static func cost_text(cost: Dictionary) -> String:
	var parts: PackedStringArray = []
	for key: String in cost:
		if int(cost[key]) > 0:
			parts.append("%s %d" % [resource_name(key), int(cost[key])])
	return " · ".join(parts) if not parts.is_empty() else "무료"


## 보상 묶음 → 보고용 문장 ("금화 +30, 피 주머니 +1")
func loot_text(loot: Dictionary) -> String:
	var parts: Array[String] = []
	for key: String in loot:
		parts.append("%s +%d" % [resource_name(key), loot[key]])
	return ", ".join(parts)


# ── 집사 지침 · 세바스의 할 일 (day-events.md 1장, day-play.md 9-2) ──

func set_directive(id: String) -> void:
	if DIRECTIVES.has(id):
		directive = id
		directive_day = day










func todo_met(todo: Dictionary) -> bool:
	var arg: String = String(todo.get("arg", ""))
	match String(todo.check):
		"build":  # 건물 id ("a|b"면 그중 아무거나), ":n"이면 n채 (주문만 해도 됨)
			var want: int = int(arg.get_slice(":", 1)) if arg.contains(":") else 1
			var ids: PackedStringArray = arg.get_slice(":", 0).split("|", false)
			return buildings.filter(func(b: Dictionary) -> bool: return ids.has(b.id) and String(b.get("ruin", "")) == "" and not b.get("start", false)).size() >= want  # 시작 마을은 안 셈 (C-021)
		"owner":  # 이 건물에 주인 (영지민 주인 칸 또는 동료)
			return buildings.any(func(b: Dictionary) -> bool: return b.id == arg and b.days_left == 0 and has_owner(b))
		"have":  # 자원이 이만큼 ("plank:10|brick:5", C-021)
			for part: String in arg.split("|", false):
				if amount_of(part.get_slice(":", 0)) < int(part.get_slice(":", 1)):
					return false
			return true
		"diet", "dishes":  # 음식 n가지 이상 만들어 봄 (C-024)
			return kitchen.made_ever.size() >= int(arg)
		"shift":  # 이 근무인 영지민이 있음 (연속 근무도 밤에 일함)
			return book.people.any(func(p: Dictionary) -> bool: return p.get("shift", "day") == arg or (arg == "night" and p.get("shift", "day") == "both"))
		"hand":  # 이 건물 칸에 영지민을 보냈음 (짓는 중이어도, residents.md 7-1)
			return buildings.any(func(b: Dictionary) -> bool: return b.id == arg and not book.sent_to(b.uid).is_empty())
		"directive":
			return directive_day == day
		"home":  # 주거지에 직접 들인 영지민이 있음 (C-005 4장)
			return book.people.any(func(p: Dictionary) -> bool: return int(p.get("home_pref", 0)) > 0)
		"search":
			return ruin_searches.get(arg, 0) > 0 or cleared_ruins.has(arg)
		"assign":
			var b: Dictionary = assigned_building(arg.get_slice(":", 0))
			var allowed: PackedStringArray = arg.get_slice(":", 1).split("|", false)
			return not b.is_empty() and (allowed.is_empty() or allowed.has(b.id))
		"upgrade":
			return buildings.any(func(b: Dictionary) -> bool: return b.get("level", 1) >= 2 or b.get("upgrading", false))
		"clear":
			return clears_today >= int(arg)
		"blood":
			return blood >= int(arg)
	return false








# ── 새벽: 설계 ────────────────────────────────────────

## 철거 도구 클릭 (C-153 · C-234): 나무 하나 · 돌 하나 (2×2칸) · 잔해를 「치울 곳」으로 표시 (건축공이 와서 치움), 이미 표시돼 있으면 취소.
## 보고 문장 (못 하면 "못 함: 이유")
func demolish_cell(pos: Vector2i) -> String:
	if not clear_job_at(pos).is_empty():
		unmark_clear(pos)
		return "치우기 취소"
	return mark_clear(pos)


## 치울 곳 열쇠: 잔해는 "ruin:id", 나무 · 돌은 그 하나 (2×2칸)의 첫 칸 "x,y" (C-234), 그 밖의 칸은 "x,y"
func clear_key(pos: Vector2i) -> String:
	var r: Dictionary = ruin_at(pos)
	if not r.is_empty():
		return "ruin:" + String(r.id)
	var cells: Array[Vector2i] = thing_cells(pos)
	return _key(cells[0] if not cells.is_empty() else pos)


## 나무 · 돌 하나가 차지하는 칸 (C-234): 같은 짝수 2×2칸 안에서 같은 글자 (F · R)인 칸, 왼쪽 위부터. 나무 · 돌이 아니면 []
func thing_cells(pos: Vector2i) -> Array[Vector2i]:
	return _block_cells(pos, ground(pos), func(c: Vector2i) -> String: return ground(c))


## 짝수 2×2칸 안에서 look(c)가 ch인 칸들 (ch가 F · R이 아니면 [])
func _block_cells(pos: Vector2i, ch: String, look: Callable) -> Array[Vector2i]:
	var list: Array[Vector2i] = []
	if ch != "F" and ch != "R":
		return list
	var base := Vector2i(pos.x - posmod(pos.x, 2), pos.y - posmod(pos.y, 2))
	for dy in 2:
		for dx in 2:
			var c := base + Vector2i(dx, dy)
			if String(look.call(c)) == ch:
				list.append(c)
	return list


## 이 칸의 치울 곳 (없으면 {})
func clear_job_at(pos: Vector2i) -> Dictionary:
	return clear_job(clear_key(pos))


func clear_job(key: String) -> Dictionary:
	for job in clear_jobs:
		if String(job.key) == key:
			return job
	return {}


## 치울 곳으로 표시 (C-153): 공사 줄 맨 뒤. "" 대신 보고 문장 (못 하면 "못 함: 이유")
func mark_clear(pos: Vector2i) -> String:
	var r: Dictionary = ruin_at(pos)
	var kind: String = "ruin" if not r.is_empty() else ground(pos)
	if kind == "N":
		return "못 함: " + DARK_FOREST
	if kind != "ruin" and kind != "F" and kind != "R":
		return "못 함: 나무 · 돌 · 잔해가 아님"
	var key: String = clear_key(pos)
	if not clear_job(key).is_empty():
		return "못 함: 이미 치울 곳"
	var cell: Vector2i = Vector2i(int(r.x), int(r.y)) if kind == "ruin" else thing_cells(pos)[0]
	clear_jobs.append({"key": key, "cell": cell, "ruin": String(r.get("id", "")), "kind": kind, "order": site_seq,
		"min": float(rules.clear_minutes.get(kind, 30)) * edict_build_mult(), "work_min": 0.0, "blocked": false})
	site_seq += 1
	logistics.wake_builders()
	return "치울 곳으로 표시"


## 끌어서 표시 (C-153): 사각형에 한 칸이라도 걸친 나무 · 돌 (하나 = 2×2칸, C-234) · 잔해를 왼쪽 위부터 차례로 표시 (건물 · 빈 땅 · 도로는 건너뜀).
## cancel이면 사각형 안 표시를 모두 취소. 바뀐 곳 수 (칸 수가 아니라 개수)
func mark_clear_box(a: Vector2i, c: Vector2i, cancel: bool = false) -> int:
	var lo := Vector2i(mini(a.x, c.x), mini(a.y, c.y))
	var hi := Vector2i(maxi(a.x, c.x), maxi(a.y, c.y))
	var n: int = 0
	for y in range(lo.y, hi.y + 1):
		for x in range(lo.x, hi.x + 1):
			var pos := Vector2i(x, y)
			if cancel:
				if unmark_clear(pos):
					n += 1
			elif building_at(pos).is_empty() and clear_job_at(pos).is_empty() and mark_clear(pos) == "치울 곳으로 표시":
				n += 1
	return n


## 끌고 있는 네모 안의 개수 {F, R, ruin} (C-308, 표시는 안 바꿈). cancel이면 이미 표시한 것
func count_clear_box(a: Vector2i, c: Vector2i, cancel: bool = false) -> Dictionary:
	var out: Dictionary = {}
	var seen: Dictionary = {}
	for y in range(mini(a.y, c.y), maxi(a.y, c.y) + 1):
		for x in range(mini(a.x, c.x), maxi(a.x, c.x) + 1):
			var pos := Vector2i(x, y)
			var kind: String = "ruin" if not ruin_at(pos).is_empty() else ground(pos)
			if not kind in ["F", "R", "ruin"] or not building_at(pos).is_empty() or seen.has(clear_key(pos)) or clear_job_at(pos).is_empty() == cancel:
				continue
			seen[clear_key(pos)] = true
			out[kind] = int(out.get(kind, 0)) + 1
	return out


## 치울 곳 표시 취소 (무료, 치우던 진행은 사라짐 · 건축공은 다음 일로)
func unmark_clear(pos: Vector2i) -> bool:
	var job: Dictionary = clear_job_at(pos)
	if job.is_empty():
		return false
	clear_jobs.erase(job)
	return true


## 치울 곳이 차지하는 칸들 (잔해는 그 크기 전부, 나무 · 돌은 그 하나의 남은 칸, C-234)
func clear_cells(job: Dictionary) -> Array[Vector2i]:
	if String(job.kind) != "ruin":
		var cells: Array[Vector2i] = thing_cells(job.cell)
		if cells.is_empty():  # 한 줄 if-else로 쓰면 형이 풀려 (Array) 그릴 때 에러가 남
			cells.append(job.cell)
		return cells
	var list: Array[Vector2i] = []
	var r: Dictionary = map.ruin(String(job.ruin))
	if r.is_empty():
		return list
	var rect: Rect2i = ruin_rect(r)
	for y in rect.size.y:
		for x in rect.size.x:
			list.append(rect.position + Vector2i(x, y))
	return list


## 남은 치우기 시간 (★1 기준 분, 올림) · 진행 0~1
func clear_minutes_left(job: Dictionary) -> int:
	return maxi(ceili(float(job.min) - float(job.work_min) - 0.0001), 0)


func clear_progress(job: Dictionary) -> float:
	return 1.0 if float(job.min) <= 0.0 else clampf(float(job.work_min) / float(job.min), 0.0, 1.0)


## 치우기를 amount분 (★1 기준) 진행. 다 치우면 보상 · 빈 땅 → true
func add_clear_work(job: Dictionary, amount: float) -> bool:
	if not clear_jobs.has(job):
		return false
	job.work_min = float(job.work_min) + amount
	if float(job.work_min) + 0.0001 < float(job.min):
		return false
	clear_jobs.erase(job)
	if String(job.kind) == "ruin":
		var r: Dictionary = map.ruin(String(job.ruin))
		if not r.is_empty() and not cleared_ruins.has(r.id):
			var line: String = _clear_ruin(r)
			events.append(line)
			_day_report.append(line)
	else:
		var got: Dictionary = rules.clear_yield.get(String(job.kind), {})
		if ground(job.cell) == String(job.kind):
			clear_cell_now(job.cell)
			for res: String in got:
				clear_tally[res] = int(clear_tally.get(res, 0)) + int(got[res])
			var c: Vector2i = job.cell
			clear_pops.append({"cell": Vector2i(c.x - posmod(c.x, 2), c.y - posmod(c.y, 2)), "text": loot_text(got)})  # 화면은 2×2칸 가운데 위에 띄움 (C-234)
	if not clear_jobs.any(func(j: Dictionary) -> bool: return String(j.kind) != "ruin") and not clear_tally.is_empty():
		events.append("치울 곳을 다 치웠습니다 (%s)" % loot_text(clear_tally))
		clear_tally.clear()
	logistics.dirty = true
	return true


## 화면이 머리 위에 띄울 「+나무 2」를 가져감
func take_clear_pops() -> Array[Dictionary]:
	var out: Array[Dictionary] = clear_pops.duplicate()
	clear_pops.clear()
	return out


## 공사 줄 (C-153): 현장 (예비 현장 포함) + 치울 곳을 주문 순서대로. [{kind: "site" · "clear", b 또는 job, order}]
func work_queue() -> Array[Dictionary]:
	var list: Array[Dictionary] = []
	for b in build_queue(true):
		list.append({"kind": "site", "b": b, "order": int(b.get("order", 0))})
	for job in clear_jobs:
		list.append({"kind": "clear", "job": job, "order": int(job.order)})
	list.sort_custom(func(a: Dictionary, c: Dictionary) -> bool: return int(a.order) < int(c.order))
	return list


## 공사 줄 한 칸의 이름표: 현장 "site:uid" · 치울 곳은 그 key
func work_key(item: Dictionary) -> String:
	return "site:%d" % int(item.b.uid) if item.kind == "site" else String(item.job.key)


## 공사 줄을 이 순서로 다시 세움 (공사 줄 ▲ ▼, C-326). keys에 없는 일은 순서대로 맨 뒤.
## 예비 현장끼리 앞뒤가 바뀌면 재료를 먼저 쓰는 차례도 바뀌므로 바로 다시 정산
func set_work_order(keys: Array[String]) -> void:
	var by_key: Dictionary = {}
	for item in work_queue():
		by_key[work_key(item)] = item
	var order: int = _lowest_order()
	var names: Array = keys.filter(func(k: String) -> bool: return by_key.has(k))
	names.append_array(by_key.keys().filter(func(k: String) -> bool: return not keys.has(k)))
	for k: String in names:
		var item: Dictionary = by_key[k]
		if item.kind == "site":
			item.b.order = order
		else:
			item.job.order = order
		order += 1
	site_seq = maxi(site_seq, order)  # 새로 놓는 것은 늘 맨 뒤
	settle_pending_sites()


func _lowest_order() -> int:
	var lowest: int = site_seq
	for other in buildings:
		if is_build_site(other):
			lowest = mini(lowest, int(other.get("order", 0)))
	for job in clear_jobs:
		lowest = mini(lowest, int(job.order))
	return lowest


## 바로 치움 (C-059 3장 규칙, C-153부터는 건축공이 다 치운 순간에 씀): 나무 하나 · 돌 하나 (2×2칸, C-234) · 잔해 → 빈 땅 + 보상이 바로 자원에.
## 보고 문장 (못 하면 "못 함: 이유")
func clear_cell_now(pos: Vector2i) -> String:
	var r: Dictionary = ruin_at(pos)
	if not r.is_empty():
		var line: String = _clear_ruin(r)
		events.append(line)
		_day_report.append(line)
		return line
	var ch: String = ground(pos)
	if ch != "F" and ch != "R":
		return "못 함: 나무 · 돌 · 잔해가 아님"
	var cells: Array[Vector2i] = thing_cells(pos)  # 나무 · 돌 하나 = 2×2칸을 한꺼번에 (C-234). 치우기 전에 받아 둠
	for c in cells:
		cleared[_key(c)] = true
		logistics.refresh_cell(c)
		mark_ground(c)
	clears_today += 1
	var got: Dictionary = rules.clear_yield.get(ch, {})
	for res: String in got:
		gain(res, int(got[res]))
	if first_days and day == 1 and not first_clear_done:  # C-027: 처음 빈 땅이 된 칸 — 세바스 한 줄
		first_clear_done = true
		events.append("세바스: 땅이 생겼습니다. 이 자리에도 지을 수 있습니다.")
	return "%s 치웠습니다: %s" % ["나무를" if ch == "F" else "돌을", loot_text(got)]


## 영지 단계만큼 땅을 엶 (C-210): 길찾기 · 폐허 칸 · 지도 그림을 다시 만들게
func _open_land() -> void:
	if map == null or not map.open_land(stage):
		return
	_ruin_cells.clear()
	ground_rebuild = true
	if logistics != null:
		logistics.dirty = true


const BELL_SPOT: String = "갈림길 종이 서는 자리예요"
## 도로 위에는 못 지음 · 못 옮김 (C-306)
const ON_ROAD: String = "도로 위예요 (도로를 먼저 지워 주세요: 도로 도구로 오른쪽 클릭)"

## 이 칸들 중 아직 안 열린 땅이 있나
func in_dark_forest(pos: Vector2i, size: Vector2i) -> bool:
	for y in size.y:
		for x in size.x:
			if base_ground(pos + Vector2i(x, y)) == "N":
				return true
	return false


## 이 자리에 지을 수 없는 이유 (지을 수 있으면 "")
func place_block_reason(id: String, pos: Vector2i) -> String:
	var data: BuildingData = building_data(id)
	if data == null:
		return "없는 건물"
	if data.ruin_only:
		return "지을 수 없음"
	if data.castle_part:
		return "영주 집 증축 (영주 집 → 지하 감옥에서)"
	if data.unlock_stage > stage:
		return "영지 %d단계부터" % data.unlock_stage
	var lock: String = build_lock(id)
	if lock != "":
		return lock
	if data.max_count > 0 and buildings.filter(func(b: Dictionary) -> bool: return b.id == id).size() >= data.max_count:
		return "영지에 %d채만" % data.max_count
	if id != "carpenter" and not buildings.any(func(b: Dictionary) -> bool: return b.id == "carpenter"):
		return "건축소가 필요해요"
	if in_dark_forest(pos, data.size):
		return DARK_FOREST
	for y in data.size.y:
		for x in data.size.x:
			if map.keeps_for_bell(pos + Vector2i(x, y)):
				return BELL_SPOT
			if ground(pos + Vector2i(x, y)) != ".":  # 나무 · 돌 · 잔해 위에는 못 지음 (철거 도구로 먼저, C-059 · C-153)
				return "빈 땅이 아님 (치우는 중)" if not clear_job_at(pos + Vector2i(x, y)).is_empty() else "빈 땅이 아님 (나무 · 돌 · 잔해는 먼저 치우기)"
			if road_kind(pos + Vector2i(x, y)) != "":
				return ON_ROAD
	return ""


## 건설 주문: 현장을 연다. 비용이 창고에 다 있으면 바로 차감, 모자라면 예비 현장 (C-081 · C-116). 다 모이면 건축공이 와서 build_seconds분 (buildings.md 2-0, C-059: 동시 공사 = 건축공 수)
func place(id: String, pos: Vector2i) -> bool:
	if place_block_reason(id, pos) != "":
		return false
	var data: BuildingData = building_data(id)
	var cost: Dictionary = build_cost(id)
	if id == "shop":
		shop.discount_used = true
	if id == "veil_tower" and cost.is_empty():
		veil_freebie_used = true  # 첫 검은 장막탑은 무료 (C-017)
	buildings.append({"uid": next_uid, "id": id, "pos": pos, "days_left": 1, "assigned": "", "level": 1, "upgrading": false,
		"build_min": float(data.build_seconds) * edict_build_mult(), "work_min": 0.0})
	next_uid += 1
	logistics.new_craft(buildings[-1])  # 가공 건물은 0개로 시작 (C-077)
	_open_site(buildings[-1], cost)
	return true


## 건물 옮기기 (C-072): 막는 것은 나무 · 돌 · 잔해 · 다른 건물(영주 집 · 포탈 포함) · 성벽 · 지도 밖뿐.
## 비용 · 날짜 잠금 · n채만 · 건축소는 따지지 않음. 자기 자리 칸은 빈 땅으로 셈. "" = 놓을 수 있음
func move_block_reason(uid: int, pos: Vector2i) -> String:
	var b: Dictionary = by_uid(uid)
	if b.is_empty():
		return "없는 건물"
	var size: Vector2i = building_data(b.id).size
	var own := Rect2i(b.pos, size)
	if in_dark_forest(pos, size):
		return DARK_FOREST
	var trees: bool = false
	var wall: bool = false
	var road: bool = false
	for y in size.y:
		for x in size.x:
			var c: Vector2i = pos + Vector2i(x, y)
			if own.has_point(c):
				continue
			var other: Dictionary = building_at(c)
			var g: String = base_ground(c)
			if not other.is_empty() or g in ["C", "P"]:
				return "다른 건물과 겹쳐요"
			if map.keeps_for_bell(c):
				return BELL_SPOT
			if not ruin_at(c).is_empty() or g in ["F", "R"]:
				trees = true
			elif g != ".":
				wall = true
			elif road_kind(c) != "":
				road = true
	if trees:
		return "나무 · 돌 · 잔해는 철거 도구로 먼저 치워 주세요"
	if wall:
		return "여기엔 놓을 수 없어요"
	if road:
		return ON_ROAD
	return ""


## 옮기기 (C-072): 무료 · 바로. pos만 바뀌고 uid · 레벨 · 진행도 · 칸 · 집 · 보관은 그대로. 도로 위로는 못 옮김 (C-306)
func move_building(uid: int, pos: Vector2i) -> bool:
	if move_block_reason(uid, pos) != "":
		return false
	var b: Dictionary = by_uid(uid)
	if b.pos == pos:
		return true
	var size: Vector2i = building_data(b.id).size
	var old_door: Vector2i = logistics.door(uid)
	var stood: Array[Dictionary] = logistics.standing_at(uid)  # 옮기기 전에 그 건물 앞에 그려지던 사람 (C-244)
	b.pos = pos
	logistics.building_moved(uid, old_door, stood)
	return true


## 철거 (C-059 4장): 다 지은 건물은 건설비의 50%를 바로 자원으로, 덜 지은 현장은 낸 것 전부. 올리는 중이면 업그레이드 비용도 전부.
## 상한을 넘으면 넘침 창 (창고를 철거해 상한이 줄어도 같음)
## 철거하면 돌려받는 것 (확인 창 글, C-071). demolish()와 같은 셈
func demolish_refund(b: Dictionary) -> Dictionary:
	var back: Dictionary = {}
	var parts: Array = []
	if b.days_left > 0:
		parts.append([bound(b), 1.0])  # 덜 지은 현장 = 낸 것 · 예비 현장 = 낸 것 없음 (옛 저장은 이미 낸 몫, C-116)
	else:
		parts.append([building_data(b.id).cost(), rules.demolish_refund])
		if b.get("upgrading", false):
			parts.append([b.get("cost", {}), 1.0])
	for part: Array in parts:
		var cost: Dictionary = part[0]
		for key: String in cost:
			var amount: int = floori(int(cost[key]) * float(part[1]))
			if amount > 0:
				back[key] = int(back.get(key, 0)) + amount
	return back


## 거두는 건물 (C-305)에 든 재료 전부. 다 지은 것 = 짓는 비용 + 올린 레벨마다 · 업그레이드 중 = 거기에 이번에 낸 것 · 짓는 중 = 낸 것 · 예비 현장 = 없음.
## 부서져 정비 중인 것은 (저장에 표시가 없어 레벨 · 정비 비용으로 앎) 다 지은 것 + 정비에 낸 것
func full_refund(b: Dictionary) -> Dictionary:
	var data: BuildingData = building_data(b.id)
	var level: int = int(b.get("level", 1))
	var parts: Array[Dictionary] = []
	var working: bool = int(b.days_left) > 0
	if working or bool(b.get("upgrading", false)):
		parts.append(bound(b))
	if not working or level > 1 or (b.get("cost", {}) as Dictionary) == HuntersLogic.repair_cost(self, data):
		parts.append(data.cost())
		for lv in range(1, level):
			parts.append(upgrade_cost({"id": b.id, "level": lv}))
	var back: Dictionary = {}
	for part in parts:
		for key: String in part:
			if int(part[key]) > 0:
				back[key] = int(back.get(key, 0)) + int(part[key])
	return back


## 불러온 저장에서 숨긴 건물을 거둠 (C-305): 재료를 back에 더하고, 앉아 있던 영지민은 일 없음 · 관리인은 쉬기 (감독은 건물에만 적혀 있음)
func _take_away_removed(back: Dictionary) -> void:
	var counts: Dictionary = {}
	for b in buildings.duplicate():
		if not rules.removed_buildings.has(String(b.id)):
			continue
		var got_back: Dictionary = full_refund(b)
		for key: String in got_back:
			back[key] = int(back.get(key, 0)) + int(got_back[key])
		counts[b.id] = int(counts.get(b.id, 0)) + 1
		if String(b.id) == QuestBoard.BUILDING and int(b.days_left) == 0:  # 이미 지어 쓰던 게시판 → 영주 집에 붙은 것으로 (C-336)
			quest_board.built_before = true
		buildings.erase(b)
		for p in book.people:
			if int(p.get("work", 0)) == int(b.uid):
				p.work = 0
				p.job = "idle"
			if int(p.get("work_pref", 0)) == int(b.uid):
				p.work_pref = 0
				p.job_pref = ""
	if counts.is_empty():
		return
	var names: Array = counts.keys().map(func(id: String) -> String: return "%s %d채" % [building_data(id).display_name, int(counts[id])])
	events.append("%s를 거두고 재료를 돌려받았습니다." % " · ".join(names))


func demolish(uid: int) -> bool:
	var b: Dictionary = by_uid(uid)
	if b.is_empty() or (old_gate and b.id == "portal"):  # 성의 포탈은 다시 지을 수 없어 철거도 안 됨 (C-335)
		return false
	var back: Dictionary = demolish_refund(b)
	if b.id == "gallows" and fear_applied.has(uid):
		fear_applied.erase(uid)
		_on_gallows_removed()
	buildings.erase(b)  # 먼저 빼고 돌려줌: 돌려받은 것은 다른 예비 현장이 먼저 가져갈 수 있음 (C-081)
	for key: String in back:
		if key == "gold":
			wages.tag("other", "철거 환불")
		gain(key, int(back[key]))
	settle_pending_sites()  # 앞 예비 현장이 없어지면 뒤 현장이 될 수 있음 (C-116)
	logistics.dirty = true
	book.assign_jobs()
	return true


## 교수대 철거: 내렸던 저울을 되돌림 (buildings.md: 철거하면 저울 +10, C-157)
func _on_gallows_removed() -> void:
	add_scale(rules.scale_gallows, "교수대 철거")


# ── 통치 저울 (C-157) ─────────────────────────────────

## 저울 움직이기: − 공포 쪽 / + 자애 쪽. why = 새벽 소식 저울 내역에 쓸 이유. 실제로 움직인 양
func add_scale(amount: int, why: String = "기타") -> int:
	if amount == 0:
		return 0
	var before: int = rule_scale
	rule_scale = clampi(rule_scale + amount, -100, 100)
	var moved: int = rule_scale - before
	if moved != 0:
		scale_ledger[why] = int(scale_ledger.get(why, 0)) + moved
	if late_shift and not can_late_shift():  # 「늦은 근무」 (C-160): 저울이 −20을 넘으면 자동으로 꺼짐
		late_shift = false
		_day_report.append("저울이 %+d을 넘어 「늦은 근무」가 꺼졌습니다." % rules.late_shift_scale)
	return moved


# ── 저울과 게임 연결 (C-160) ──────────────────────────

## 「늦은 근무」를 켤 수 있나: 저울 −20↓
func can_late_shift() -> bool:
	return rule_scale <= rules.late_shift_scale


## 「늦은 근무」 켜기 · 끄기 (영지민 관리창 · 서재). 저울이 −20을 넘으면 못 켬. 바뀌었으면 true
func set_late_shift(on: bool) -> bool:
	if on == late_shift or (on and not can_late_shift()):
		return false
	late_shift = on
	_evening_day = -1  # 늘려서 다시 일하면 그날 퇴근을 한 번 더
	return true


## 자애 쪽 「자발적 일손」 · 공사 거들기가 도나: 저울 +50↑
func volunteers_on() -> bool:
	return rule_scale >= rules.volunteer_scale


## 새벽 (advance_day): 굶주림 · 노숙 · 기분 평균 · 하루 이동 (0 쪽으로 2) → 보고 한 줄
func _scale_daily(report: Array[String]) -> void:
	if not book.people.is_empty():
		var starving: bool = book.people.any(func(p: Dictionary) -> bool: return hunger_stage(p) == 2)
		if starving:
			add_scale(-rules.scale_hungry_day, "굶주림")
		elif book.homeless().is_empty():
			add_scale(rules.scale_fed_day, "노숙 · 굶주림 없음")
		if book.average_mood() >= rules.scale_mood_at:
			add_scale(rules.scale_mood_day, "기분 좋은 마을")
	wages.daily_scale()  # 세율 (C-186): 무겁게 · 가볍게
	if late_shift:  # 「늦은 근무」를 켠 날 (C-160)
		add_scale(-rules.late_shift_scale_day, "늦은 근무")
	var drift: int = mini(rules.scale_drift, absi(rule_scale))
	if drift > 0:
		add_scale(-drift if rule_scale > 0 else drift, "하루")
	report.append(scale_line())
	scale_ledger.clear()
	scale_from = rule_scale


## 새벽 소식 저울 내역: "저울 +35 → +31 (고마움) · 칭찬 +2 · 입을 막음 −5 · 하루 −2"
func scale_line() -> String:
	var parts: PackedStringArray = []
	var total: int = 0
	for key: String in scale_ledger:
		total += int(scale_ledger[key])
		if int(scale_ledger[key]) != 0:
			parts.append("%s %+d" % [key, int(scale_ledger[key])])
	return "저울 %+d → %+d (%s)%s" % [rule_scale - total, rule_scale, secret.scale_name(), " · " + " · ".join(parts) if not parts.is_empty() else ""]


## 옛 저장 (C-157 전)의 영지민 공포 0~100 → 저울 값 (−평균 × scale_from_old_fear). 공포가 없으면 0
static func scale_from_old_people(people: Array, r: TerritoryRules) -> int:
	var total: float = 0.0
	var n: int = 0
	for raw: Variant in people:
		if raw is Dictionary and (raw as Dictionary).has("fear"):
			total += float(raw.fear)
			n += 1
	if n == 0:
		return 0
	return clampi(-roundi(total / n * r.scale_from_old_fear), -100, 0)


## 병원 사혈 하루 (C-157): 짜내기로 뽑은 날 저울 −2 · 가볍게 3일 연속 +1
func _donation_scale(count: int) -> void:
	if book.policy == "squeeze" and count > 0:
		add_scale(-rules.scale_squeeze_day, "사혈 짜내기")
	if book.policy == "light":
		light_streak += 1
		if light_streak >= rules.scale_light_days:
			light_streak = 0
			add_scale(rules.scale_light, "사혈 가볍게")
	else:
		light_streak = 0


## 업그레이드 비용: {gold·wood·stone·steel·blood·재료 id: 수} (건설비 × 2 / × 3.5 · 금화는 적어도 20 / 60 + 밤 재료, C-334). 더 못 올리면 {}
func upgrade_cost(b: Dictionary) -> Dictionary:
	var data: BuildingData = building_data(b.id)
	var level: int = b.get("level", 1)
	if level >= data.max_level:
		return {}
	if rules.upgrade_costs.has(String(b.id)):  # 레벨별 비용을 따로 정한 건물 (C-099)
		var fixed: Array = rules.upgrade_costs[String(b.id)]
		return (fixed[mini(level - 1, fixed.size() - 1)] as Dictionary).duplicate()
	var mult: float = rules.upgrade_cost_mult[level - 1]
	var cost: Dictionary = {}
	var base: Dictionary = data.cost()
	for key: String in base:
		if base[key] > 0:
			cost[key] = ceili(base[key] * mult)
	# 업그레이드는 가공 재료로 (C-021): 나무 → 판자 · 돌 → 벽돌 (절반)
	for pair: Array in [["wood", "plank"], ["stone", "brick"]]:
		if cost.has(pair[0]):
			cost[pair[1]] = int(cost.get(pair[1], 0)) + ceili(int(cost[pair[0]]) / 2.0)
			cost.erase(pair[0])
	var extra: Dictionary = data.upgrade_items[level - 1]
	for key: String in extra:
		cost[key] = cost.get(key, 0) + int(extra[key])
	cost["gold"] = maxi(int(cost.get("gold", 0)), rules.upgrade_gold_min[level - 1])  # 업그레이드마다 금화 (C-334)
	var off: int = int(quest_board.discounts.get(String(b.id), 0))  # 의뢰 보상 「업그레이드 할인」 (C-114)
	if off > 0:
		for key: String in cost:
			cost[key] = ceili(int(cost[key]) * (100 - off) / 100.0)
	return cost


func upgrade_block_reason(uid: int) -> String:
	var b: Dictionary = by_uid(uid)
	if b.is_empty():
		return "건물이 없음"
	if b.days_left > 0:
		return "짓는 중"
	if b.get("upgrading", false):
		return "올리는 중"
	if b.id == "portal" and not gate_lit:
		return "먼저 고쳐야 함" if bool(b.get("broken", false)) else "밤에 마을과 먼저 이어야 함"
	var cost: Dictionary = upgrade_cost(b)
	if cost.is_empty():
		return "최고 레벨" if building_data(b.id).max_level > 1 else "업그레이드 없음"
	for req: Dictionary in upgrade_conditions(b):  # 업그레이드 조건 (C-184): 첫 번째 안 맞는 것
		if not req.ok:
			return String(req.text)
	for key: String in cost:
		if available(key) < int(cost[key]):
			return "%s 부족 (%d 필요)" % [resource_name(key), cost[key]]
	return ""


## 다음 레벨 업그레이드 조건 (C-184, buildings.md 2-1장): [{text, ok}]. 3레벨은 영지 단계가 먼저, 그다음 buildings.csv `upgrade_req_2/3`
func upgrade_conditions(b: Dictionary) -> Array[Dictionary]:
	var list: Array[Dictionary] = []
	var data: BuildingData = building_data(b.id)
	var next: int = int(b.get("level", 1)) + 1
	if data == null or next > data.max_level:
		return list
	if next >= 3 and not (next - 2 < data.upgrade_reqs.size() and String(data.upgrade_reqs[next - 2]).contains("stage:")):  # 단계를 따로 정한 건물 (밤의 장원)은 그 줄만
		list.append({"text": "3레벨은 영지 %d단계부터" % rules.level3_stage, "ok": stage >= rules.level3_stage})
	if next - 2 < data.upgrade_reqs.size():
		for entry: String in String(data.upgrade_reqs[next - 2]).split("|", false):
			list.append(_upgrade_req(entry.strip_edges()))
	return list


## 조건 한 줄: 「제재소가 있어야 합니다」 · 「영지민 30명 (지금 22)」
func _upgrade_req(entry: String) -> Dictionary:
	var kind: String = entry.get_slice(":", 0)
	var arg: String = entry.get_slice(":", 1)
	match kind:
		"built":
			return {"text": "%s 있어야 합니다" % BuildUnlocks.josa(BuildUnlocks._name(arg), "이", "가"), "ok": BuildUnlocks._built_level(self, arg) >= 1}
		"level":
			var n: int = int(entry.get_slice(":", 2))
			return {"text": "%s %d레벨이 있어야 합니다" % [BuildUnlocks._name(arg), n], "ok": BuildUnlocks._built_level(self, arg) >= n}
		"residents":
			return {"text": "영지민 %s명 (지금 %d)" % [arg, book.population()], "ok": book.population() >= int(arg)}
		"companions":
			var have: int = int(unlocks.counts.get("companions", 0))
			return {"text": "동료 %s명 (지금 %d)" % [arg, have], "ok": have >= int(arg)}
		"research":
			var r: ResearchData = ResearchLogic.data(arg)
			return {"text": "지하 연구실: 「%s」 연구 뒤에 열립니다" % (r.display_name if r != null else arg), "ok": research.done.has(arg)}
		"stage":
			return {"text": "영지 %s단계 (승급 의식 뒤에 열립니다)" % arg, "ok": stage >= int(arg)}
	return {"text": entry, "ok": false}


## 업그레이드 주문: 비용을 바로 냄 (C-059). 건축공이 와서 건물 시간 × 1.5 (2레벨) · × 2 (3레벨)
func upgrade(uid: int) -> bool:
	if upgrade_block_reason(uid) != "":
		return false
	var b: Dictionary = by_uid(uid)
	b.upgrading = true
	b.build_min = upgrade_minutes(b)
	_open_site(b, upgrade_cost(b))
	quest_board.discounts.erase(String(b.id))  # 할인은 한 번만
	return true


## 지금 건물 레벨로 켜진 밤 보너스 id 목록 (day-play.md 3장 기둥 ①)
func night_bonuses() -> Array[String]:
	var list: Array[String] = []
	for b in buildings:
		var data: BuildingData = building_data(b.id)
		if not is_on(b):
			continue
		if data.night_bonus != "" and not list.has(data.night_bonus):
			list.append(data.night_bonus)  # 1레벨부터 (관 안치소 · 박쥐 둥지 · 혈족 회랑, C-011)
		if data.night_bonuses.is_empty():
			continue
		for lv in range(2, b.get("level", 1) + 1):
			if lv - 2 >= data.night_bonuses.size():  # 4레벨 건물 (길드, C-099)
				break
			var id: String = data.night_bonuses[lv - 2]
			if id != "" and not list.has(id):
				list.append(id)
	return list


# ── 대장간 (equipment.md 6장, buildings.md 7-2) ───────

## 완공된 대장간 (없으면 {})
func smithy() -> Dictionary:
	for b in buildings:
		if b.id == "smithy" and b.days_left == 0:
			return b
	return {}


## 대장간에서 지금 아무것도 못 만드는 까닭 ("" = 됨, C-281): 다 지은 대장간 + 주인 칸에 앉은 영지민. 만들기 · 강화 · 속성 · 전용 아이템이 모두 씀
func smithy_block() -> String:
	var b: Dictionary = smithy()
	if b.is_empty():
		return "대장간이 필요"
	return "" if has_owner(b) else "대장간에 일할 사람이 없습니다"


func smithy_efficiency() -> float:
	var b: Dictionary = smithy()
	return efficiency(b) if not b.is_empty() else 0.0


## 지금 만들 수 있는 장비 (대장간 제작, 재질 단계 ≤ 영지 단계)
## 무기 재질 (C-056): 1 철 · 2 강철 = 제련소 + 연구 「강철 단조」 (C-280) · 3 드워프강 = 화덕장이 명품 또는 드워프식 용광로
func material_open(tier: int) -> bool:
	match tier:
		1:
			return true
		2:
			return count_built("smelter") > 0 and research.upgrade_open("steel_weapons")
		3:
			return masterwork_of("smelter") >= 1.0 or count_built("blast_furnace") > 0
	return false


## 마석 등불 (C-112 ⑦, items.md): 연금 공방에서 마석 1 + 연금 기름 1 → 아이템 (밤 가방으로). 못 만드는 이유 ("" = 됨)
const LANTERN_COST: Dictionary = {"mana_stone": 1, "alch_oil": 1}


func lantern_block() -> String:
	if count_built("alchemy_lab") <= 0:
		return "연금 공방이 있어야"
	for key: String in LANTERN_COST:
		if available(key) < int(LANTERN_COST[key]):
			return "%s %d 필요" % [resource_name(key), int(LANTERN_COST[key])]
	return ""


func craft_lantern() -> bool:
	if lantern_block() != "":
		return false
	for key: String in LANTERN_COST:
		logistics.remove(key, int(LANTERN_COST[key]))
	items["mana_lantern"] = int(items.get("mana_lantern", 0)) + 1
	events.append("연금 공방: 마석 등불 하나가 푸르게 켜졌습니다.")
	return true


## 재질이 안 열린 까닭 ("" = 열림, C-280). 강철은 연구가 먼저
func craft_lock_reason(data: EquipmentData) -> String:
	if material_open(data.tier):
		return ""
	if data.tier == 2:
		return research.need_text("steel_weapons") if not research.upgrade_open("steel_weapons") else "제련소가 필요"
	return "아직 벼릴 수 없는 재질"


## 지금 만들 수 있는 무기
func craft_recipes() -> Array[EquipmentData]:
	return _smithy_weapons(func(data: EquipmentData) -> bool: return material_open(data.tier))


## 대장간 창 목록: 만들 수 있는 무기 + 잠긴 강철 (다음 목표가 보이게, C-280). 드워프강은 열렸을 때만
func craft_list() -> Array[EquipmentData]:
	return _smithy_weapons(func(data: EquipmentData) -> bool: return data.tier == 2 or material_open(data.tier))


func _smithy_weapons(shown: Callable) -> Array[EquipmentData]:
	var list: Array[EquipmentData] = []
	for file_name in DirAccess.get_files_at("res://data/equipment/"):
		var path: String = "res://data/equipment/" + file_name.trim_suffix(".remap")
		if path.ends_with(".tres"):
			var data: EquipmentData = load(path)
			if data.source == "smithy" and data.slot == EquipmentData.Slot.WEAPON and shown.call(data):  # 무기만 (갑옷 없음, C-056)
				list.append(data)
	list.sort_custom(func(a: EquipmentData, b: EquipmentData) -> bool: return a.tier < b.tier or (a.tier == b.tier and a.id < b.id))
	return list


## 제작 등급: 볼크(대장장이)가 대장간에 있으면 고급, 8레벨↑이면 희귀 (equipment.md 4장)
func craft_grade() -> BattleTypes.Grade:
	var b: Dictionary = smithy()
	if b.is_empty() or b.assigned != "blacksmith":
		return BattleTypes.Grade.COMMON
	return BattleTypes.Grade.RARE if companions.get("blacksmith", {}).get("level", 1) >= rules.smithy_rare_level else BattleTypes.Grade.UNCOMMON


## 제작비: {gold, steel·재료 id: 수} (대장간 효율 150%↑ 재료 -10%)
func craft_cost(data: EquipmentData) -> Dictionary:
	var discount: float = 0.9 if smithy_efficiency() >= rules.smithy_bonus_eff[1] else 1.0
	var cost: Dictionary = {"gold": data.cost_gold}
	for item: String in data.cost_materials:
		cost[item] = ceili(data.cost_materials[item] * discount)
	return cost


func max_orders() -> int:
	return 2 if smithy_efficiency() >= rules.smithy_bonus_eff[1] else 1


func craft_block_reason(data: EquipmentData) -> String:
	if smithy_block() != "":
		return smithy_block()
	if craft_lock_reason(data) != "":  # 연구 · 제련소 까닭이 주문 수 · 재료보다 먼저 (C-280)
		return craft_lock_reason(data)
	if orders.size() >= max_orders():
		return "오늘 주문은 %d개까지" % max_orders()
	var cost: Dictionary = craft_cost(data)
	for key: String in cost:
		if available(key) < int(cost[key]):
			return "%s 부족" % resource_name(key)
	return ""


## 제작 주문: 금화 · 강철 · 재료를 바로 냄 (C-059). 하루가 닫힐 때 (새벽) 완성
func order_craft(data: EquipmentData) -> bool:
	if craft_block_reason(data) != "":
		return false
	pay(craft_cost(data))
	orders.append({"id": data.id, "grade": craft_grade(), "at": minute})
	return true


## 대장간 주문의 진행 (0 ~ 1, C-273): 주문한 시각 → 하루가 닫히는 시각 (end, 06:00부터 분). 주문이 둘이면 둘 다 같이 끝나므로 먼저 넣은 것 기준. 주문 없으면 -1
func order_progress(end: int = NIGHT_END) -> float:
	if orders.is_empty():
		return -1.0
	var from: int = int(orders[0].get("at", 0))
	return clampf(float(minute - from) / float(maxi(end - from, 1)), 0.0, 1.0)


## 도구 (C-052 생산 사슬 ③): 대장간에서 강철 · 판자로 주문 → 새벽에 items["tool"] +1.
## 채집 칸(벌목장 · 채석장 · 광산 · 채집꾼 · 가공)에 앉은 사람 중 앞에서부터 도구 수만큼 채집 +50%
func tool_cost() -> Dictionary:
	return rules.tool_cost.duplicate()


func tool_block_reason() -> String:
	if smithy_block() != "":
		return smithy_block()
	if orders.size() >= max_orders():
		return "오늘 주문은 %d개까지" % max_orders()
	for key: String in rules.tool_cost:
		if available(key) < int(rules.tool_cost[key]):
			return "%s 부족" % resource_name(key)
	return ""


func order_tool() -> bool:
	if tool_block_reason() != "":
		return false
	pay(tool_cost())  # 재료는 바로 냄 (C-059)
	orders.append({"id": "tool", "grade": 0, "at": minute})
	return true


## 이 영지민이 도구를 들고 채집하나: 채집 칸에 앉은 사람을 uid · id 순으로 줄 세워 앞에서 도구 수만큼
func has_tool(p: Dictionary) -> bool:
	var n: int = int(items.get("tool", 0))
	if n <= 0:
		return false
	var line: Array = []
	for b in buildings:
		if int(b.days_left) == 0 and TerritoryLogic.building_data(String(b.id)).slots_gather > 0:
			for q in book.seated(b.uid, "day"):
				line.append(int(q.id))
	line.sort()
	var at: int = line.find(int(p.id))
	return at >= 0 and at < n


## 감독 칸이 있는 건물 (C-052): 일꾼 칸이 있는 건물 전부 + 따로 정한 건물 (talent_slot)
static func can_supervise(data: BuildingData) -> bool:
	return data != null and (data.talent_slot or data.slot_kind() != "")


## 동료 배치 못 하는 이유 ("" = 가능)
func assign_block_reason(unit_id: String, uid: int) -> String:
	var b: Dictionary = by_uid(uid)
	if b.is_empty():
		return "건물이 없음"
	if not can_supervise(building_data(b.id)):
		return "감독 칸이 없는 건물"
	var info: Dictionary = companions.get(unit_id, {})
	if info.is_empty():
		return "동료가 아님"
	if info.get("injured", false):
		return "부상"
	if info.get("fatigue", 0) >= rules.fatigue_no_work:
		return "쓰러지기 직전 (피로 %d)" % info.fatigue
	if sup_star(unit_id) >= 5 and not sup_fits(unit_id, String(b.id)):  # ★5는 그 건물 전용 (C-099 2장)
		return "★5 감독은 맞는 건물만"
	return ""


## 이 건물을 맞는 동료가 감독하는 중인가 (C-052 특수 효과): 완공 · 관리인 = 그 건물의 맞는 동료 · 피로 80 아래
func special(b: Dictionary, unit_id: String) -> bool:
	if b.is_empty() or b.days_left > 0 or String(b.get("assigned", "")) != unit_id or building_data(b.id).fit_job != unit_id:
		return false
	return sup_working(unit_id)


## 이 종류 건물 중 하나라도 맞는 동료가 감독 중인가
func special_on(id: String, unit_id: String) -> bool:
	return buildings.any(func(b: Dictionary) -> bool: return b.id == id and special(b, unit_id))


func assign(unit_id: String, uid: int) -> bool:
	if assign_block_reason(unit_id, uid) != "":
		return false
	unassign(unit_id)
	var b: Dictionary = by_uid(uid)
	b.assigned = unit_id
	return true


func unassign(unit_id: String) -> void:
	for b in buildings:
		if b.assigned == unit_id:
			b.assigned = ""


func assigned_building(unit_id: String) -> Dictionary:
	for b in buildings:
		if b.assigned == unit_id:
			return b
	return {}


## 건물 효율 (territory.md 4장): 100% + 감독 ★ 보너스 (◎ 맞는 건물 · 다른 건물) + 레벨당 2% + 특성, × 피로 (C-099)
func efficiency(b: Dictionary) -> float:
	if not is_on(b):
		return 0.0
	if building_data(b.id).slots_owner > 0 and not has_owner(b):  # 주인 건물은 주인이 없으면 멈춤 (residents.md 7-1)
		return 0.0
	if band_events.resting(b):  # 순회 수사 [🦇 건물을 쉬게 한다] (C-162)
		return 0.0
	if int(b.get("wolf_day", -1)) == day:  # 늑대 떼를 막지 못한 날 (C-017)
		return _efficiency_raw(b) * rules.wolves_fail_output
	return _efficiency_raw(b)


func _efficiency_raw(b: Dictionary) -> float:
	var base: float = 1.0 + zone_bonus(b) + minf(float(secret.scale_effect("eff", 0.0)), 0.0)  # 통치 저울: 얼어붙은 마을 −10% (C-157). 공포의 길 +10%는 「겁먹음」 영지민만 (C-158, ResidentBook.efficiency)
	if late_shift:
		base += rules.late_shift_eff  # 「늦은 근무」 생산 +15% (C-160)
	if b.id == "smithy":
		base += edict_set.value("forge_ember", CardData.Slot.HOME) / 100.0  # 칙령 「대장간 불씨」 (영지 칸, C-297)
	if b.id == "farm" and count_on("mist_altar") > 0:
		base += rules.mist_farm  # 안개 제단 (C-011)
	base += day_scenes.speed_bonus(int(b.uid))  # 동료의 낮 (C-309)
	base += _two_buildings_bonus(b)  # 맞닿은 건물의 「두 건물」 감독 (C-099)
	var unit_id: String = b.assigned
	if unit_id == "" or not sup_working(unit_id):
		return base
	return base + sup_bonus(unit_id, b)


## 감독이 더해 주는 효율 (C-099 2장): ★ 표 (맞는 건물 ◎ · 다른 건물) + 레벨당 2% + 특성, × 피로
func sup_bonus(unit_id: String, b: Dictionary) -> float:
	var info: Dictionary = companions.get(unit_id, {})
	var star: int = clampi(sup_star(unit_id), 1, 5)
	var bonus: float = rules.sup_fit_bonus[star - 1] if sup_fits(unit_id, String(b.id)) else rules.sup_other_bonus[star - 1]
	bonus += rules.eff_per_level * (int(info.get("level", 1)) - 1)
	if String(info.get("effect_kind", "")) == "eff" and sup_fits(unit_id, String(b.id)):  # ★5 효과 (C-099 6장)
		bonus += float(info.get("effect_value", 0.0))
	if sup_traits(unit_id).has("workaholic"):
		bonus += rules.sup_workaholic
	if sup_traits(unit_id).has("legend_hand"):
		bonus *= 2.0
	var tired_mult: float = rules.fatigue_supervise_mult[mini(rules.fatigue_stage(int(info.get("fatigue", 0))), 2)]  # 감독 ×1 · 0.7 · 0.4 (C-052)
	bonus *= 1.0 + edict_value("oath_of_loyalty") / 100.0  # 칙령 「충성의 맹세」 × 군림 태그 4장 (C-297)
	if edict_tag_level("dominion") >= 4:
		bonus *= rules.edict_dominion4_sup
	return bonus * tired_mult  # 피로는 감독이 더해 준 몫에만 (주민만으로도 100%는 돌아감)


## 「두 건물」 특성 감독이 맞닿은 건물에 감독 보너스 절반 (감독이 없는 건물만)
func _two_buildings_bonus(b: Dictionary) -> float:
	if String(b.assigned) != "":
		return 0.0
	var area: Rect2i = Rect2i(b.pos, building_data(b.id).size).grow(1)
	for other: Dictionary in buildings:
		var who: String = String(other.get("assigned", ""))
		if who == "" or other.uid == b.uid or not sup_traits(who).has("two_buildings") or not sup_working(who) or int(other.days_left) > 0:
			continue
		if area.intersects(Rect2i(other.pos, building_data(other.id).size)):
			return sup_bonus(who, b) * 0.5
	return 0.0


# ── 감독 ★ · 특성 (C-099) ────────────────────────────

func sup_star(unit_id: String) -> int:
	return int(companions.get(unit_id, {}).get("star", 1))


## ★5 효과 글 (C-099 6장, 없으면 "")
func sup_effect_text(unit_id: String) -> String:
	var master: String = String(companions.get(unit_id, {}).get("master", ""))
	var r: RescueData = RunState.rescue_data(master) if master != "" else null
	return r.effect_text if r != null else ""

func sup_traits(unit_id: String) -> Array:
	return companions.get(unit_id, {}).get("traits", [])


## 관리인의 잠자리 (C-328): 쉬는 사람부터 숙소 침대 (한 채 4), 없으면 맞는 건물 → 식당 → {} (영주 집)
## {id: {"building": 건물 또는 {}, "bed": 숙소 침대인가}}. 다 지은 건물만 · 그 건물의 칸은 차지하지 않음
func sup_sleep_places() -> Dictionary:
	var places: Dictionary = {}
	var lodges: Array = buildings.filter(func(b: Dictionary) -> bool: return b.id == "barracks_rest" and int(b.days_left) == 0)
	var order: Array = companions.keys().filter(func(id: String) -> bool: return assigned_building(id).is_empty())
	order.append_array(companions.keys().filter(func(id: String) -> bool: return not assigned_building(id).is_empty()))
	var beds: int = 0
	for unit_id: String in order:
		if beds < lodges.size() * rules.lodging_capacity:
			places[unit_id] = {"building": lodges[beds / rules.lodging_capacity], "bed": true}
			beds += 1
			continue
		var at: Dictionary = {}
		for b: Dictionary in buildings:
			if int(b.days_left) == 0 and sup_fits(unit_id, String(b.id)):
				at = b
				break
		if at.is_empty():
			for b: Dictionary in buildings:
				if int(b.days_left) == 0 and String(b.id) == "canteen":
					at = b
					break
		places[unit_id] = {"building": at, "bed": false}
	return places


## 잠자리 한 줄 (관리인 상세 · 합류 글): 「동료 숙소」 / 「식당」 / 「영주 집」
func sup_sleep_name(unit_id: String) -> String:
	var at: Dictionary = sup_sleep_places().get(unit_id, {}).get("building", {})
	return home_name(at) if not at.is_empty() else "영주 집"


func sup_sleep_bed(unit_id: String) -> bool:
	return bool(sup_sleep_places().get(unit_id, {}).get("bed", false))


## 맞는 건물 (◎): 건물 데이터의 맞는 동료 · 감독마다 정해진 건물 (★1~3 무작위, C-099)
func sup_fits(unit_id: String, building_id: String) -> bool:
	return building_data(building_id).fit_job == unit_id or Array(companions.get(unit_id, {}).get("fit", [])).has(building_id)


## 지금 감독하고 있나: 피로 80 아래 · 겁쟁이는 의심 60↑이면 안 함
func sup_working(unit_id: String) -> bool:
	var info: Dictionary = companions.get(unit_id, {})
	if int(info.get("fatigue", 0)) >= rules.fatigue_no_work:
		return false
	return not (sup_traits(unit_id).has("coward") and suspicion >= rules.sup_coward_suspicion)


## 이 건물 감독이 이 특성으로 일하고 있나
func sup_trait_on(b: Dictionary, trait_id: String) -> bool:
	var who: String = String(b.get("assigned", ""))
	return who != "" and int(b.days_left) == 0 and sup_traits(who).has(trait_id) and sup_working(who)


## 특성 이름 줄 (「일벌레 · 스승」)
func sup_trait_names(unit_id: String) -> String:
	var names: Array[String] = []
	for id: String in sup_traits(unit_id):
		names.append(String(rules.sup_traits.get(id, {}).get("name", id)))
	return " · ".join(names)


## ★별 특성 뽑기 (얻을 때 한 번, 바뀌지 않음)
static func roll_sup_traits(r: TerritoryRules, star: int, roll: RandomNumberGenerator) -> Array[String]:
	var list: Array[String] = []
	var slots: Array = r.sup_trait_slots[clampi(star, 1, 5) - 1]
	for tier_name: String in slots:
		var tier: String = tier_name
		if star == 1 and roll.randf() < r.sup_bad_chance:
			tier = "bad"
		var pool: Array[String] = []
		for id: String in r.sup_traits:
			if String(r.sup_traits[id].tier) == tier and not list.has(id):
				pool.append(id)
		if not pool.is_empty():
			list.append(pool[roll.randi_range(0, pool.size() - 1)])
	return list


# ── 낮 진행 ───────────────────────────────────────────

## 낮 근무 시간 수 (06:00 ~ 18:00, day-cycle.md 0장). 하루 산출을 1시간마다 1/12씩
const HOURS: int = 12

# ── 도로 (C-040) ──────────────────────────────────

## 두 칸 사이 직선 (가로 · 세로 중 긴 쪽, 누른 칸에서 시작)
static func road_line(a: Vector2i, b: Vector2i) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	var d: Vector2i = b - a
	var step: Vector2i = Vector2i(signi(d.x), 0) if absi(d.x) >= absi(d.y) else Vector2i(0, signi(d.y))
	var n: int = maxi(absi(d.x), absi(d.y))
	for i in n + 1:
		cells.append(a + step * i)
	return cells


func is_road(cell: Vector2i) -> bool:
	return roads.has("%d,%d" % [cell.x, cell.y])


## 도로 위 걷기 배율 (C-052): ×1.5, 칙령 「돌길 장려」 +0.25
func road_speed() -> float:
	return rules.road_speed + edict_value("stone_roads") / 100.0


## 도로를 깔 수 있는 칸: 빈 땅만 (숲 · 바위 · 물 · 건물 · 폐허 · 영주 집 · 포탈 · 늪 X)
func can_road(cell: Vector2i) -> bool:
	return ground(cell) == "." and not map.portal_rect().has_point(cell) and not map.keeps_for_bell(cell) and not is_swamp_cell(cell)


## 이 칸의 도로 종류 ("dirt" · "wood" · "stone", 도로가 아니면 ""). 옛 값 true = 흙길
func road_kind(cell: Vector2i) -> String:
	var v: Variant = roads.get("%d,%d" % [cell.x, cell.y], null)
	if v == null:
		return ""
	return String(v) if v is String else "dirt"


## 도로 한 칸 비용 (C-083): 흙길 무료 · 나무길 나무 1 · 돌길 돌 1
func road_cost(kind: String) -> Dictionary:
	return (rules.road_cost.get(kind, {}) as Dictionary).duplicate()


## 줄 하나 깔기 (C-040 · C-083): 깔 수 있는 칸이 다 이 종류 도로면 지움 (비용 돌려받음).
## 아니면 앞에서부터 — 빈 칸은 깔고, 다른 종류는 바꿔 깔고 (전 종류 비용 돌려받음), 비용이 모자라면 거기서 멈춤.
## 돌려줌 {added, changed, removed, short: 모자란 자원 id 또는 ""}
func lay_roads(cells: Array[Vector2i], kind: String = "dirt") -> Dictionary:
	var ok: Array[Vector2i] = cells.filter(func(c: Vector2i) -> bool: return can_road(c))
	var out: Dictionary = {"added": 0, "changed": 0, "removed": 0, "short": ""}
	if not ok.is_empty() and ok.all(func(c: Vector2i) -> bool: return road_kind(c) == kind):
		for c in ok:
			remove_road(c)
			out.removed += 1
		return out
	var cost: Dictionary = road_cost(kind)
	for c in ok:
		var old: String = road_kind(c)
		if old == kind:
			continue
		if not can_pay(cost):
			for key: String in cost:
				if available(key) < int(cost[key]):
					out.short = key
			break
		if old != "":
			refund(road_cost(old), 1.0)
			out.changed += 1
		else:
			out.added += 1
		pay(cost)
		roads["%d,%d" % [c.x, c.y]] = kind
		logistics.refresh_cell(c)
	return out


## 끄는 동안 그림자 (C-089): lay_roads와 같은 셈을 하되 바꾸지 않음. {칸: "lay" · "remove" · "blocked" · "short"}
func road_preview(cells: Array[Vector2i], kind: String) -> Dictionary:
	var out: Dictionary = {}
	var ok: Array[Vector2i] = cells.filter(func(c: Vector2i) -> bool: return can_road(c))
	for c in cells:
		out[c] = "blocked"
	if ok.is_empty():
		return out
	if ok.all(func(c: Vector2i) -> bool: return road_kind(c) == kind):
		for c in ok:
			out[c] = "remove"
		return out
	var cost: Dictionary = road_cost(kind)
	var left: Dictionary = {}
	for key: String in cost:
		left[key] = available(key)
	var stop: bool = false
	for c in ok:
		var old: String = road_kind(c)
		if old == kind:
			out[c] = "lay"
			continue
		if not stop:
			for key: String in cost:
				if int(left[key]) < int(cost[key]):
					stop = true
		if stop:
			out[c] = "short"
			continue
		var back: Dictionary = road_cost(old) if old != "" else {}
		for key: String in cost:
			left[key] = int(left[key]) - int(cost[key]) + int(back.get(key, 0))
		out[c] = "lay"
	return out


## 한 칸 지우기 (비용 전부 돌려받음). 지웠으면 true
func remove_road(cell: Vector2i) -> bool:
	var kind: String = road_kind(cell)
	if kind == "":
		return false
	roads.erase("%d,%d" % [cell.x, cell.y])
	refund(road_cost(kind), 1.0)
	logistics.refresh_cell(cell)
	return true


## 저장할 도로 종류: 흙길이 아닌 칸만 {"x,y": kind}
func _road_kinds_saved() -> Dictionary:
	var out: Dictionary = {}
	for key: String in roads:
		var kind: String = road_kind(cell_of(key))
		if kind != "dirt":
			out[key] = kind
	return out


## 근무가 끝나는 시각 (06:00부터 분, C-039): 16시간 = 960 (22:00) · 20시간 = 1200 (02:00).
## 광장 축제를 연 날 (C-068)은 18:00에 일이 끝남 (모두 광장 → 22:00 취침)
func work_end() -> int:
	var end: int = _work_end_base()
	if life != null and life.festival_today():
		end = mini(end, rules.dusk_minute)
	if sleep_now_day == day:  # 즉시 취침 (C-116)
		end = mini(end, sleep_now_minute)
	return end


## 그날 잠드는 시각 (06:00부터 분): 근무 끝, 광장 축제 날은 22:00 (C-068)
func sleep_minute() -> int:
	if sleep_now_day == day:  # 즉시 취침 (C-116): 광장 축제 날도 지금 잠
		return mini(work_end(), sleep_now_minute)
	if life != null and life.festival_today():
		return life.festival_end_minute()
	return _work_end_base()


## 근무 시간 끝 (통치 저울 「엄격」: 1시간 일찍 = 22시 → 21시, C-157). 최소 근무 시간은 지킴.
## 「늦은 근무」 (C-160)를 켜면 근무 시간 + 2시간 (엄격의 1시간 일찍은 안 받음, 최대 근무 시간까지)
func _work_end_base() -> int:
	if late_shift:
		return mini(work_hours * 60 + rules.late_shift_minutes, rules.work_hours_max * 60)
	var shift: int = int(secret.scale_effect("work_end", 0)) if secret != null else 0
	return maxi(work_hours * 60 + shift, rules.work_hours_min * 60)


## 하루의 끝 (06:00부터 분): 다음 날 06:00 = 1440 (C-068: 영주가 나가지 않으면 영지 시계가 새벽까지 흐름)
const NIGHT_END: int = 1440


## 근무 시간 바꾸기 (C-039, 오늘부터 바로): 2~20시간, 이미 지난 시각보다 짧게는 못 줄임. 바뀌었으면 true
func set_work_hours(h: int) -> bool:
	if not can_work_hours(h):
		return false
	work_hours = h
	_evening_day = -1  # 늘려서 다시 일하면 그날 퇴근을 한 번 더
	return true


## 즉시 취침 (C-116): 오늘 근무 끝을 지금 시각으로 → 모두 일을 멈추고 집으로. 이미 근무가 끝났으면 false
func can_sleep_now() -> bool:
	return minute < work_end()


func sleep_now() -> bool:
	if not can_sleep_now():
		return false
	sleep_now_day = day
	sleep_now_minute = minute
	return true


## 식사 기준 바꾸기 (C-116, 영주 지침): rules.meal_line_min ~ max 안에서만. 바뀌었으면 true
func set_meal_line(v: int) -> bool:
	if v < rules.meal_line_min or v > rules.meal_line_max or v == meal_line:
		return false
	meal_line = v
	return true


func can_work_hours(h: int) -> bool:
	return h >= rules.work_hours_min and h <= rules.work_hours_max and h * 60 > minute


## 하루를 돌리고 집사 보고 문장을 돌려준다. 낮 시계가 이미 돌린 시간은 건너뛰고 남은 시간만 빨리 감음.
## 영지민은 근무가 끝날 때까지 일함 (영주가 18:00에 사냥을 나가도, day-cycle.md 0장, C-039) → 그 시각에 재움 = bed_minute
# ── 칙령 카드 효과 (cards.md, C-055) ─────────────────

func has_edict(card_id: String) -> bool:
	return edict_set.has(card_id)


## 칙령 효과 첫 수치 (「+」 · 거울 복사 반영, 장착 안 했으면 0)
func edict_value(card_id: String) -> float:
	return edict_set.value(card_id)


## 태그 보너스 단계 0 · 2 · 4 · 6
func edict_tag_level(tag: String) -> int:
	return edict_set.tag_level(tag)


## 피 태그 2장: 모든 피 획득 +15%
func edict_blood(amount: int) -> int:
	return roundi(amount * (1.0 + rules.edict_blood2_pct)) if amount > 0 and edict_tag_level("blood") >= 2 else amount


## 사혈 피 배율: 헌금함 · 공범의 마을 · 자애로운 영주 (자애로운 영주는 영지 칸일 때, 둘째 수치가 사혈)
func edict_donation_mult() -> float:
	return 1.0 + (edict_value("tithe_box") + edict_value("accomplice_village") + edict_set.value2_all("benevolent_lord", CardData.Slot.HOME)) / 100.0


## 생산 배율 (피 빼고): 번영 태그 2장 +10% · 밤샘 공방 +15% · 길드 헌장 ★3 영지민마다 +1% · 황금 장부 (영지 칸) 금화 100마다 +2% (10번까지)
func edict_production_mult() -> float:
	var pct: float = edict_value("night_workshop")
	if edict_tag_level("prosperity") >= 2:
		pct += rules.edict_prosperity2_pct * 100.0
	if edict_tag_level("prosperity") >= 4:  # C-330: 번영 4장 = 생산 +10% 더
		pct += rules.edict_prosperity4_pct * 100.0
	if has_edict("guild_charter"):  # 그때 그때 셈 (C-297)
		pct += minf(edict_value("guild_charter") * book.skilled_count(), edict_set.value2("guild_charter"))
	if edict_set.has("golden_ledger", CardData.Slot.HOME):
		pct += edict_set.value("golden_ledger", CardData.Slot.HOME) * mini(floori(gold / 100.0), 10)
	return 1.0 + pct / 100.0


## 칙령이 하루를 시작할 때 (C-055): 피의 연회 기분 · 밤샘 공방 피로 · 관 밖의 새벽 의심 · 그림자 6장 의심 · 번영 6장 건설 하나 즉시
func _edicts_new_day(report: Array[String]) -> void:
	if has_edict("iron_curfew") and not curfew_scaled:  # 철의 통금 (C-157): 처음 단 날 저울 −10, 떼면 다시 받을 수 있음
		curfew_scaled = true
		add_scale(-roundi(edict_value("iron_curfew")), "철의 통금")
	elif not has_edict("iron_curfew"):
		curfew_scaled = false
	if edict_set.has("blood_feast", CardData.Slot.HOME) and blood >= rules.edict_feast_blood:
		for p: Dictionary in book.people:
			book.add_memory_text(p, "edict_feast", "피의 연회", roundi(edict_set.value2_all("blood_feast", CardData.Slot.HOME)), 1)
	if has_edict("night_workshop"):
		for p: Dictionary in book.people:
			p.fatigue = mini(int(p.fatigue) + roundi(edict_set.value2("night_workshop")), 100)
	if has_edict("outside_dawn"):
		secret.add(roundi(edict_set.value2("outside_dawn")), "칙령")
		report.append("관 밖의 새벽: 밤늦게 돌아다니는 영주를 본 사람이 있습니다. (의심 +%d)" % roundi(edict_set.value2("outside_dawn")))
	if edict_tag_level("shadow") >= 6:
		secret.add(-rules.edict_shadow6_suspicion, "칙령")
	if edict_tag_level("prosperity") >= 6:
		for b in buildings:
			if is_build_site(b):
				b.work_min = build_minutes(b)
				report.append("황금 시대: %s 공사를 새벽에 끝냈습니다." % building_data(b.id).display_name)
				break


func advance_day() -> Array[String]:
	dusk_day = day  # 해 질 녘 순서를 안 치렀으면 (영주 없음 · 테스트) 그냥 지나감
	night_sites.clear()
	for site: Dictionary in build_queue():
		night_sites.append(int(site.uid))
	var rest: Array[String] = work_until(maxi(minute, sleep_minute()))  # 남은 근무 · 광장 축제 (22:00 해산)까지 빨리 감기 (C-068)
	_close_roof_wish()
	yesterday_satiety = book.average_satiety()
	_close_life()
	bed_minute = sleep_minute()
	late_crew = _late_crew()
	_close_work_day()
	var report: Array[String] = _day_report.duplicate()
	report.append_array(castle.take_lines())  # 낮 도중 새벽 창(알현·감옥·장터)에서 생긴 문장
	_day_report.clear()
	castle.lines.append_array(rest.filter(func(l: String) -> bool: return l.ends_with(GateLogic.LEFT_TEXT)))  # 영주가 없는 저녁에 떠난 지원자 (C-296): 새벽 사건 기록에
	# 3. 음식 (C-024): 배고프면 알아서 먹음 (낮 시계가 이미) → 끼니를 거른 사람이 있었나 · 혈액량 · 건강. 포로는 남은 가장 싼 음식 1인분씩, 동료는 하루 2인분
	var fed: bool = kitchen.missed == 0
	hunger_days = 0 if fed else hunger_days + 1
	var humans: int = companions.keys().filter(func(id: String) -> bool: return not companions[id].get("kin", false)).size()
	kitchen.take_cheapest(roundi(humans * rules.food_per_companion))
	var prisoners_fed: bool = kitchen.take_cheapest(castle.prisoners.size()) >= castle.prisoners.size()
	report.append(kitchen.day_line())
	book.daily_needs(fed)
	castle.daily(prisoners_fed, report)
	if count_on("blood_chapel") > 0:
		_chapel_mass(report)
	# 4. 영지민: 다툼·떠남·쓰러짐. 새 사람은 늘 아침 갈림길 면접으로 (C-020 ⑥: 예전 매일 이주민 +2는 없앰)
	book.end_of_day(report)
	_edicts_new_day(report)
	if hunger_days >= rules.hunger_leave_days:
		var names: Array[String] = book.leave_unhappiest(mini(rules.leave_per_day, residents))
		if not names.is_empty():
			report.append("굶주림을 못 견딘 %s 떠났습니다." % BattleTypes.josa(", ".join(names), "이", "가"))
	# 5. 의심: 성장 · 밀고 · 하루 감소 · 소문 → 내역 한 줄 (C-057). 근무가 일찍 끝나 못 연 재판은 지금
	report.append_array(secret.run_trial(true))
	secret.daily(report)
	_scale_daily(report)  # 통치 저울 (C-157): 하루 오르내림 · 0 쪽으로 2 → 한 줄
	book.assign_homes()
	report.append("영지민 %d명 · 행복 %d · 저울 %+d (%s)" % [residents, happiness, rule_scale, secret.scale_name()])
	var idle_n: int = idle_people().size()
	if idle_n > 0:  # C-052: 노는 영지민 한 줄
		report.append("노는 영지민 %d명 (빈 칸이 있는 건물에 앉히거나, 건축공이 없으면 공사를 돕습니다)" % idle_n)
	if not book.self_found.is_empty():  # 자발적 일손 · 공사 거들기 (C-160)
		report.append("스스로 일을 찾은 영지민 %d명" % book.self_found.size())
		book.self_found.clear()
	if masterwork_of("hospital") > 0.0:  # 교회 탈주 수녀: 하루 의심 −3
		secret.add(-roundi(rules.nun_suspicion * masterwork_of("hospital")), "수녀")
	if count_built("donor_fountain") > 0:  # 피의 분수 (설계도, C-307): 새벽마다 피
		var fountain: int = mini(rules.fountain_blood, maxi(blood_cap() - blood, 0))
		blood += fountain
		report.append("피의 분수에 붉은 물이 고였습니다. (피 +%d)" % fountain if fountain > 0 else "피의 분수가 넘칩니다. 피 보관이 가득 차 받지 못했습니다.")
	if count_built("lord_hall") > 0 and day % rules.feast_every == 0:  # 영주의 연회장 (설계도): 7일마다 연회
		var feast_more: int = roundi(level_bonus("lord_hall"))  # C-191
		for p in book.people:
			book.add_memory_text(p, "lord_feast", "영주님의 연회", rules.feast_mood + feast_more, 3)
		secret.add(-rules.feast_suspicion - feast_more, "연회")
		report.append("영주의 연회장에서 연회가 열렸습니다. 영주님은 와인만 드셨습니다. (기분 +%d · 의심 −%d)" % [rules.feast_mood + feast_more, rules.feast_suspicion + feast_more])
	# 6. 피로
	# 관리인 (C-052 · C-328): 감독 하루 +15 · 쉬면 숙소 침대 −60, 침대가 없어 다른 건물에서 자면 −30
	var sleeps: Dictionary = sup_sleep_places()  # 도는 중에 감독이 풀려도 안 바뀌게 먼저 한 번
	for unit_id: String in companions:
		var info: Dictionary = companions[unit_id]
		var change: int = roundi(rules.fatigue_work * _sup_fatigue_mult(unit_id))
		var at: Dictionary = assigned_building(unit_id)
		if not at.is_empty() and int(at.days_left) == 0 and sup_working(unit_id):  # 감독 경험 (C-099): 감독한 날마다 +50, 레벨 × 150
			info.exp = int(info.get("exp", 0)) + rules.sup_exp_per_day
			while int(info.exp) >= int(info.get("level", 1)) * rules.sup_exp_per_level:
				info.exp = int(info.exp) - int(info.get("level", 1)) * rules.sup_exp_per_level
				info.level = int(info.get("level", 1)) + 1
				report.append("%s: 감독 레벨 %d (효율 +%d%%)" % [companion_name(unit_id), int(info.level), roundi(rules.eff_per_level * 100 * (int(info.level) - 1))])
		if sup_traits(unit_id).has("greedy"):  # 욕심쟁이: 하루 금화 −5
			gold = maxi(gold - rules.sup_greedy_gold, 0)
		if at.is_empty():
			change = rules.fatigue_lodging if bool(sleeps.get(unit_id, {}).get("bed", false)) else rules.fatigue_floor
		info.fatigue = clampi(info.get("fatigue", 0) + change, 0, 100)
		if info.fatigue >= rules.fatigue_no_work and not assigned_building(unit_id).is_empty():  # 쓰러지기 직전: 감독 못 함 → 숙소로 (C-052)
			unassign(unit_id)
			report.append("%s: 너무 지쳐 감독을 그만두고 쉬러 갔습니다. (피로 %d)" % [companion_name(unit_id), info.fatigue])
	# 감독 특성 기분 (C-099): 친절함 = 그 건물 일꾼 +2 · 카리스마 = 영지 전체 +3 (하루)
	for b: Dictionary in buildings:
		if sup_trait_on(b, "kind"):
			for p: Dictionary in book.seated(int(b.uid)):
				book.add_memory_text(p, "sup_kind", "친절한 감독", rules.sup_kind_mood, 1)
		if sup_trait_on(b, "charisma"):
			for p: Dictionary in book.people:
				book.add_memory_text(p, "sup_charisma", "감독의 카리스마", rules.sup_charisma_mood, 1)
	# 6-1. 대장간 주문 완성 (주문마다 대성공: 한 등급 위 "명품")
	var smithy_eff: float = smithy_efficiency()
	var waiting: Array[Dictionary] = []
	for order in orders:
		if not order.get("need", {}).is_empty():  # 재료가 아직 대장간에 다 안 옴 → 내일
			waiting.append(order)
			continue
		if String(order.id) == "tool":  # 도구 (C-052)
			items["tool"] = int(items.get("tool", 0)) + 1
			report.append("대장간: 도구 1개 완성 (채집 +%d%%, 지금 %d개)" % [roundi(rules.tool_gather_bonus * 100), int(items.tool)])
			continue
		var grade: int = order.grade
		var label: String = ""
		if rng.randf() < smithy_eff * rules.critical_per_efficiency and grade < BattleTypes.Grade.RARE:
			grade += 1
			label = "명품"
			report.append("대성공! 볼크가 오늘은 망치를 사랑스럽게 내려쳤습니다. (명품)")
		finished_gear.append({"id": order.id, "grade": grade, "label": label})
		var data: EquipmentData = load("res://data/equipment/%s.tres" % order.id)
		report.append("대장간: %s%s 완성" % ["명품 " if label != "" else "", data.display_name])
	orders = waiting
	day += 1
	hour = 0
	minute = 0
	day_started = false
	yesterday_snaps = today_snaps
	today_snaps = []
	clears_today = 0
	day_delta.clear()
	var after: Dictionary = amounts()
	for key: String in after:
		if int(after[key]) != int(prev_amounts.get(key, 0)):
			day_delta[key] = int(after[key]) - int(prev_amounts.get(key, 0))
	return report


## 지금 가진 자원 + 재료 아이템 (자원 바 증감용)
func amounts() -> Dictionary:
	var d: Dictionary = {"blood": blood, "gold": gold, "wood": wood, "stone": stone, "steel": steel, "ore": ore, "food": food, "plank": plank, "brick": brick}
	for key: String in items:
		d[key] = int(items[key])
	return d


## 어제 이맘때보다 얼마나 늘었나 (자원 바 ▲▼, screens.md ⑧-1 ②). 어제 같은 시각(06:00 + hour)의 자원과 비교.
## 어제 기록이 없으면 (0일 · 옛 저장) 0
func change_since_yesterday(key: String) -> int:
	if yesterday_snaps.is_empty():
		return 0
	var snap: Dictionary = yesterday_snaps[clampi(hour, 0, yesterday_snaps.size() - 1)]
	return amount_of(key) - int(snap.get(key, 0))


## 영지민 패널 경고 (screens.md ⑧-1 ①): 굶주림 · 빈혈 · 너무 지친 (피로 80↑ · 쓰러짐) 영지민 수
func resident_warnings() -> Dictionary:
	var d: Dictionary = {"hungry": 0, "anemia": 0, "tired": 0}
	for p in book.people:
		if hunger_stage(p) == 2:
			d.hungry += 1
		if p.blood_vol <= rules.anemia_threshold:
			d.anemia += 1
		if not book.can_rest_work(p):
			d.tired += 1
	return d


## 다음 큰 일까지 남은 날 (screens.md ⑧-1 ③): [{text, days}] 가까운 순. 장날
func upcoming_events() -> Array[Dictionary]:
	var list: Array[Dictionary] = []
	for d in (reasons.market_days() if shop.built() else PackedInt32Array()):  # 장날은 상점이 있을 때만 (C-086)
		if d >= day and not reasons.market_blocked(d):  # 큰길 봉쇄 (C-138)
			list.append({"text": "장날", "days": d - day})
			break
	list.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.days < b.days)
	return list




## 영지민 한 시간 (06:00부터 hour번째, R-09): 1분씩 60번 (영지민이 걷고·캐고·나르고·짓고, C-009) + 징세소 1/12 · 영지민 피로도.
## 첫 시간에 새벽 정리 (지난밤 근무·새벽 사건·일자리). 하루 한 번 일 (대성공·사혈 …) + 보고 줄은 재울 때 (advance_day → _close_work_day).
## 이 시간에 생긴 일 (완공 등) 문장을 돌려줌 — 낮 시계가 사건 기록에 씀. 하루 보고는 advance_day가 모아서
func work_hour() -> Array[String]:
	if minute >= work_end():
		return []
	var morning: Array[String] = start_day()  # 화면이 06:00에 이미 불렀으면 빈 배열 (하루 보고에는 start_day가 넣음)
	var lines: Array[String] = work_until((hour + 1) * 60)
	morning.append_array(lines)
	return morning


## 영지민 시계를 m분(06:00부터)까지 1분씩 돌림. 근무가 끝나는 시각까지는 일 (한 시간이 찰 때마다 징세소·피로도),
## 그 뒤 다음 날 06:00까지는 저녁 · 밤 (C-068: 영지민은 잠, 광장 축제 · 고백만). 생긴 문장
func work_until(m: int) -> Array[String]:
	var lines: Array[String] = []
	if not day_started and hour == 0 and minute == 0:
		lines.append_array(start_day())
	if wages.pending:  # 결산 창 없이 시계가 감 (C-186): 낼 수 있으면 내고 모자라면 외상
		var settled: Array[String] = wages.auto_settle()
		lines.append_array(settled)
		_day_report.append_array(settled)
	var want: int = mini(m, NIGHT_END)
	m = mini(m, work_end())
	while minute < m:
		logistics.tick()
		minute += 1
		research.sync(self)  # 지하 연구 (C-154): 영지 시계 그대로
		if not logistics.lines.is_empty():
			lines.append_array(logistics.lines)
			_day_report.append_array(logistics.lines)
			logistics.lines.clear()
		if minute % 60 == 0:
			lines.append_array(_end_hour())
			var judged: Array[String] = secret.run_trial()  # 18:00 마녀 재판 (C-057)
			lines.append_array(judged)
			_day_report.append_array(judged)
			var visit: String = gate.visit_hour()  # 갈림길 나그네 (확률, 2026-12-09)
			if visit != "":
				lines.append(visit)
			if minute == rules.strike_minute:  # 07:00 태업 (C-186)
				var stopped: String = wages.strike_check()
				if stopped != "":
					lines.append(stopped)
					_day_report.append(stopped)
		if minute % 10 == 0:
			lines.append_array(gate.leave_tick())  # 다 기다린 지원자가 떠남 (C-296)
			var hired: String = gate.notice_tick()  # 구인 공고를 보고 온 사람 (C-186)
			if hired != "":
				lines.append(hired)
			book.assign_helpers()  # 공사 거들기 (C-160): 저울 +50↑
			kitchen.feed_idle()  # 일하지 않는 깨어 있는 영지민는 그 자리에서 (C-024)
			_food_warning(lines)
			_first_day_scenes(lines)
			_hunger_check(lines)
			var life_lines: Array[String] = []
			life.tick(life_lines)  # 광장 축제 · 고백 · 바람 (C-031 · C-068)
			day_scenes.tick(life_lines)  # 일 내기 (C-309)
			shop.market.lapse(life_lines)  # 22:00 납품 기한 (C-187)
			lines.append_array(life_lines)
			_day_report.append_array(life_lines)
		_battle_tick(lines)
	if minute >= work_end():  # 근무 끝에 딱 멈춰도 (18:00 = 근무 12시간 · 즉시 취침) 퇴근은 그 순간 (버그 2026-12-15)
		lines.append_array(_evening_until(want))
	return lines


## 퇴근 (logistics.end_day)을 부른 날 (하루 한 번, 저장함 C-242: 저녁에 불러온 뒤 다시 부르면 퇴근길 손님이 집으로 돌아섬)
var _evening_day: int = -1


## 근무가 끝난 뒤 ~ 다음 날 06:00 (C-068): 영지민은 집에서 잠 (광장 축제 날은 22:00까지 광장). 10분마다 축제 · 고백만
func _evening_until(m: int) -> Array[String]:
	var lines: Array[String] = []
	if _evening_day != day:  # 하루 한 번: 일하던 사람은 집으로 걸어감 (C-078)
		_evening_day = day
		logistics.end_day()
		if minute <= work_end():  # 저녁 늦게 불러온 저장에서는 다시 안 감
			logistics.start_visits(visit_plan())  # 퇴근길: 치료소 · 병원 · 선술집에 걸어가 자리에 앉음 (C-213)
	while minute < m:
		logistics.walk_tick()
		minute += 1
		research.sync(self)
		if minute % 10 == 0:
			var life_lines: Array[String] = []
			life.tick(life_lines)
			shop.market.lapse(life_lines)
			lines.append_array(life_lines)
			_day_report.append_array(life_lines)
	return lines


## 한 시간이 끝남 (hour번째): 징세소 하루 몫의 1/16 (기본 근무 16시간 기준, 근무를 늘리면 더 걷힘) · 영지민 피로도 · 자원 기록
func _end_hour() -> Array[String]:
	var lines: Array[String] = []
	var share: float = 60.0 / rules.work_end_minute
	for b in buildings:
		var eff: float = efficiency(b)
		if eff <= 0.0:
			continue
		_produce(b, eff, "day", false, lines, share, false)
	book.fatigue_hour(hour)
	book.volunteer_hour()  # 자발적 일손 (C-160): 저울 +50↑이면 노는 영지민 1명이 빈 칸에
	logistics.refresh_eff()
	hour += 1
	today_snaps.append(amounts())  # hour시 (06:00 + hour) 자원 → 내일 같은 시각과 비교
	_day_report.append_array(lines)
	return lines


## 영지민을 재움 (근무가 끝남, C-039): 하루 한 번 일 (대성공·사혈 …) + 건물 보고 줄
func _close_work_day() -> void:
	var lines: Array[String] = []
	_evening_visits(lines)  # 목욕탕 · 선술집 (사혈보다 먼저)
	_checkups(lines)  # 치료소 사혈 (병원 사혈보다 먼저, C-069)
	for b in buildings:
		var eff: float = efficiency(b)
		if eff <= 0.0:
			continue
		var crit: bool = rng.randf() < eff * rules.critical_per_efficiency + (rules.sup_careful_crit if sup_trait_on(b, "careful") else 0.0) + (rules.volunteer_crit if volunteers_on() else 0.0)  # 꼼꼼함 +5%p (C-099) · 자발적 일손 +5%p (C-160)
		_produce(b, eff, "day", crit, lines, 0.0, true)
	if late_shift:  # 「늦은 근무」 (C-160): 오늘 일한 사람 피로 하루 +6 더
		for p: Dictionary in book.people:
			if String(p.job) != "idle" and book.works_in(p, "day"):
				p.fatigue = clampi(int(p.fatigue) + rules.late_shift_fatigue, 0, 100)
	logistics.end_day()
	_day_report.append_array(lines)


## 주인(약초사)이 앉은 치료소가 있나 (C-069, id herb_hut): 있으면 빈혈 영지민 혈액량 회복 2배
func clinic_staffed() -> bool:
	return clinic_slots() > 0


## 치료소 하루 사혈 자리 = 주인이 앉은 치료소마다 레벨별 자리 (효율과 상관없음, 복지 건물 규칙)
func clinic_slots() -> int:
	var n: int = 0
	for b in buildings:
		n += clinic_quota(b)
	return n


## 건물 기능 줄 (C-254, buildings.csv `tooltip`): `{이름}` = 이 레벨의 값, `>`로 시작하는 줄 = 앞줄에 이어지는 줄.
## 돌려주는 것 = 점 하나마다 [첫 줄, 이어지는 줄 …]. 건물 창은 지금 레벨, 건설 카드는 1
func tip_rows(data: BuildingData, level: int) -> Array[PackedStringArray]:
	var rows: Array[PackedStringArray] = []
	for line: String in data.tooltip:
		var text: String = tip_text(line, data, level)
		if text.begins_with(">") and not rows.is_empty():
			var last: PackedStringArray = rows[-1]
			last.append(text.substr(1).strip_edges())
			rows[-1] = last
		else:
			rows.append(PackedStringArray([text.trim_prefix(">").strip_edges()]))
	return rows


## 한 줄에 다 (설계도 설명처럼 줄을 못 나누는 곳): 점마다 「 · 」, 이어지는 줄은 빈칸으로
func tip_plain(data: BuildingData, level: int) -> PackedStringArray:
	var out: PackedStringArray = []
	for row in tip_rows(data, level):
		out.append(" ".join(row))
	return out


## `{checkup}` · `{build_slots}` · `{spar_seats}` · `{spar_pct}`를 이 레벨 값으로 (C-254)
func tip_text(line: String, data: BuildingData, level: int) -> String:
	if not line.contains("{"):
		return line
	var lv: int = clampi(level, 1, 3)
	return line.format({
		"checkup": rules.checkup_slots[mini(lv, rules.checkup_slots.size()) - 1] + research.effect("clinic_checkup_plus"),  # clinic_quota()와 같은 값
		"build_slots": data.slots(data.slot_kind(), lv),
		"spar_seats": rules.training_seats[mini(lv, rules.training_seats.size()) - 1],
		"spar_pct": roundi(rules.spar_ratio[mini(lv, rules.spar_ratio.size()) - 1] * 100.0),
	})


## 이 치료소가 하루에 보는 사람 수 (주인이 없거나 치료소가 아니면 0)
func clinic_quota(b: Dictionary) -> int:
	if b.id != "herb_hut" or not is_on(b) or book.seated(b.uid).is_empty():
		return 0
	var level: int = clampi(int(b.get("level", 1)), 1, rules.checkup_slots.size())
	return rules.checkup_slots[level - 1] + research.effect("clinic_checkup_plus")  # 연구 「사혈 요령」 +1 (C-154)


## 이 병원이 하루에 받는 사혈 수 (자리 5 × 효율 · 성녀 영주: 스스로 받는 사혈 자리 +2, C-157)
func donation_quota(eff: float) -> int:
	return roundi(rules.donation_slots * eff) + int(secret.scale_effect("hospital_slots", 0))


## 이 선술집에 하룻저녁 들르는 손님 수 = 자리 × 도는 횟수 (C-213). 주인이 없으면 0
func tavern_quota(b: Dictionary) -> int:
	if b.id != "tavern" or not is_on(b) or book.seated(b.uid).is_empty():
		return 0
	return guest_seats_of(b) * rules.tavern_rounds


## 선술집에 들를 사람: 기분 낮은 순 n명 (누운 사람 · 배탈 빼고)
func tavern_guests(n: int) -> Array[Dictionary]:
	var guests: Array[Dictionary] = book.people.filter(func(p: Dictionary) -> bool: return not p.get("down", false) and not book.is_sick(p))
	guests.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return book.mood(a) < book.mood(b) if book.mood(a) != book.mood(b) else int(a.id) < int(b.id))
	return guests.slice(0, n)


## 오늘 퇴근길에 누가 어디를 들르나 (C-213): 영지민 id → [건물 uid …] (치료소 · 병원 먼저, 선술집은 나중).
## 지도에서 걷고 줄 서는 모습만 정함. 피 · 기분은 하루가 끝날 때 _close_work_day가 같은 기준으로 셈
func visit_plan() -> Dictionary:
	var plan: Dictionary = {}
	var send: Callable = func(list: Array[Dictionary], quota_of: Callable) -> void:
		var i: int = 0
		for b in buildings:
			for k in int(quota_of.call(b)):
				if i >= list.size():
					return
				var id: int = int(list[i].id)
				if not plan.has(id):
					plan[id] = []
				(plan[id] as Array).append(int(b.uid))
				i += 1
	send.call(book.checkup_list(), clinic_quota)
	var donors: Array[Dictionary] = book.donor_list().filter(func(p: Dictionary) -> bool: return not plan.has(int(p.id)))
	send.call(donors, func(b: Dictionary) -> int: return donation_quota(efficiency(b)) if b.id == "hospital" and efficiency(b) > 0.0 else 0)
	send.call(tavern_guests(book.people.size()), tavern_quota)
	return plan


## 치료소 사혈 치료 (C-069): 병원 사혈보다 먼저 (한 사람은 하루 한 곳). 의심은 오르지 않음
func _checkups(lines: Array[String]) -> void:
	checkups_today = 0
	var slots: int = clinic_slots()
	if slots <= 0:
		return
	var result: Dictionary = book.checkup(slots)
	checkups_today = int(result.count)
	if checkups_today <= 0:
		return
	if checkups_total / rules.scale_checkup_every < (checkups_total + checkups_today) / rules.scale_checkup_every:  # 사혈 5명마다 저울 +1 (C-157)
		add_scale(rules.scale_checkup * ((checkups_total + checkups_today) / rules.scale_checkup_every - checkups_total / rules.scale_checkup_every), "치료소 사혈")
	checkups_total += checkups_today
	var before: int = blood
	blood = mini(blood + edict_blood(int(result.blood)), blood_cap())
	lines.append("치료소: 영지민 %d명 사혈 치료, 피 +%d" % [checkups_today, blood - before])


## 근무가 끝나 집에 가는 길 (C-044): 목욕탕 (피로 높은 순 8명/채 · 피로 −15 · 그날 사혈 피 +10%) · 선술집 (주인이 있으면 기분 낮은 순, 한 채에 자리 × 3명 · 기분 +4, C-213)
func _evening_visits(lines: Array[String]) -> void:
	var awake: Array[Dictionary] = book.people.filter(func(p: Dictionary) -> bool: return not p.get("down", false) and not book.is_sick(p))
	var baths: int = 0
	for b in buildings:
		if b.id == "bathhouse" and is_on(b):
			baths += rules.bath_visitors + roundi(level_bonus("bathhouse", int(b.get("level", 1))))
	if baths > 0:
		var tired: Array[Dictionary] = awake.filter(func(p: Dictionary) -> bool: return int(p.fatigue) > 0)
		tired.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a.fatigue) > int(b.fatigue) if int(a.fatigue) != int(b.fatigue) else int(a.id) < int(b.id))
		tired = tired.slice(0, baths)
		for p in tired:
			p.fatigue = maxi(int(p.fatigue) - rules.bath_fatigue, 0)
			p.bath_day = day
		if not tired.is_empty():
			lines.append("목욕탕: 영지민 %d명이 몸을 씻고 갔습니다 (피로 −%d · 오늘 사혈 피 +%d%%)" % [tired.size(), rules.bath_fatigue, roundi(rules.bath_donation * 100)])
	var bars: int = 0
	for b in buildings:
		bars += tavern_quota(b)
	if bars > 0:
		var guests: Array[Dictionary] = tavern_guests(bars)
		for p in guests:
			book.add_memory_text(p, "tavern", "선술집에서 한잔", rules.tavern_mood, rules.tavern_mood_days)
		if not guests.is_empty():
			lines.append("선술집: 영지민 %d명이 한잔하고 갔습니다 (기분 +%d). 영주님 몫의 잔은 늘 비어 있습니다." % [guests.size(), rules.tavern_mood])


## 낮 시작 (06:00, 하루 한 번): 지난밤 근무·새벽 사건 문장, 집·일자리, 근무 시작, 아침 자원 기록, 다시 자란 숲·바위.
## 영지 화면이 들어오자마자 부름 (06:00). 안 불렀으면 첫 work_hour가 부름. 이미 했으면 빈 배열
func start_day() -> Array[String]:
	var lines: Array[String] = []
	if day_started or hour > 0 or minute > 0:
		return lines
	day_started = true
	_acc.clear()
	_got.clear()
	kitchen.start_day()
	logistics.start_day()  # 오늘 들어온 · 나간 양 0으로 (C-079)
	research.sync(self)  # 지난밤 (사냥 · 잠) 동안의 연구를 한꺼번에 (C-154)
	if lord_hunger_days >= 2:  # 목마른 영주 (C-032)
		lines.append("세바스: 아가씨, 눈이 붉습니다. (목마른 영주: 창가의 눈빛 의심 ×2)")
	life.start_day()
	if day == rules.audit_day + 1:  # 8일 06:00: 감찰관 오토가 떠나며 등급 발표 (C-030)
		lines.append_array(audit.finish())
	var reasons_lines: Array[String] = []  # 기침 · 큰길 봉쇄 (C-138)
	reasons.start_day(day, reasons_lines)
	lines.append_array(reasons_lines)
	lines.append_array(kitchen.spoil_check())  # 식재창고 밖의 생선 · 고기 · 과일 (C-024)
	# 지난밤 근무·수면이 아직이면 먼저 (런이 새벽에 이미 했으면 건너뜀)
	if day > 0:
		lines.append_array(night_work())
	_acc.clear()
	_got.clear()
	# 새벽에 있었던 일 (알현·감옥·장날·서약 결과)
	lines.append_array(castle.take_lines())
	lines.append_array(gate.leave_tick())  # 근무가 끝난 뒤 다 기다린 지원자 (C-296)
	var came: String = gate.morning_plan()  # 새 이야기: 정해진 수가 아침에 (C-308)
	if came != "":
		lines.append(came)
	secret.morning(lines)  # 3일 아침 30명 칭찬 · 오늘 의심 사건 (C-020 ⑧ ⑩)
	scale_events.morning(lines)  # 오늘 저울 사건 (C-159): 감싸 주기는 위 의심 사건을 없앰
	_pay_upkeep(lines)
	wages.start_day()  # 어제 장부를 닫고 오늘 급료 (C-186): 결산 창이 settle을 부름
	if wages.first_pay_line() != "":  # 처음 모두에게 품삯이 나가는 날 (C-317)
		lines.append(wages.first_pay_line())
	_kin_baths(lines)  # 새벽에 돌아온 혈족: 피의 목욕 (C-014)
	#plan_battle_event(lines)  # 오늘 전투 사건 (C-017) — C-019: 영지 사건 전투 꺼 둠
	if false and day == rules.witch_open_day and map.swamp_radius > 0.0:  # 보라 늪이 열림 (C-018) — C-019: 마녀의 집 꺼 둠
		lines.append("북서쪽 늪의 안개가 옅어졌습니다. 늙은 마녀의 집으로 가는 판자 길이 보입니다.")
		if companions.has("hunter"):
			lines.append("(임시) 리라: 영지 북서쪽 보라 늪에 늙은 마녀가 산대요. 등불이 켜져 있으면 손님을 받는다나.")
	for said in castle.reveal_artisans():  # 장인 포로 정체 공개 (C-054)
		lines.append(said)
	quest_board.start_day(lines, rng)  # 의뢰 게시판: 빈 자리 채우기 · 영지 일 완료 · 의뢰한 사람이 떠났으면 실패 (C-114)
	book.assign_homes()
	book.assign_jobs()
	book.start_shift("day")
	day_scenes.start_day(lines)  # 줄어드는 빵 · 동료의 낮 (C-309): 자리에 다 앉은 뒤
	var market_lines: Array[String] = shop.market.morning()  # 상인 시세 · 납품 계약 (C-187): 칸에 앉은 뒤라야 하루 생산량을 셈
	lines.append_array(market_lines)
	# 아침 자원 (어제 낮 증감 day_delta의 기준) · 06:00 칸 (어제 이맘때 비교)
	prev_amounts = amounts()
	today_snaps = [prev_amounts.duplicate()]
	return lines  # 아침 문장은 받은 쪽이 사건 기록에 (하루 보고에 또 넣으면 다음 새벽 소식에 어제 아침 일이 다시 나옴)


## 하루치를 나눠 쌓다가 정수가 되면 받음. 0.5에서 시작해 하루 합이 반올림과 같음 (key: 어느 건물·구역의 무엇)
func _accrue(key: String, res: String, amount: float) -> int:
	if res != "blood":
		amount *= edict_production_mult()  # 칙령 생산 +% (C-055)
	var acc: float = float(_acc.get(key, 0.5)) + amount
	var n: int = floori(acc + 0.000001)  # 1/16씩 나눠 더한 소수 오차
	_acc[key] = acc - n
	if n > 0:
		if res == "gold":
			wages.tag("tax", "장부소")
		gain(res, n)
		_got[key] = int(_got.get(key, 0)) + n
	return n
## 식당이 줄이는 식량 비율: 효율 10%마다 2% (최대 20%)
func _canteen_saving() -> float:
	var best: float = 0.0
	for b in buildings:
		if b.id == "canteen" and b.days_left == 0:
			best = maxf(best, clampf((efficiency(b) - 1.0) * 0.2, 0.0, 0.2))
	return best


static func _key(pos: Vector2i) -> String:
	return "%d,%d" % [pos.x, pos.y]


# ── 저장 ──────────────────────────────────────────────

func to_dict() -> Dictionary:
	var list: Array = []
	for b in buildings:
		list.append({"uid": b.uid, "id": b.id, "x": b.pos.x, "y": b.pos.y, "days_left": b.days_left, "assigned": b.assigned,
			"level": b.get("level", 1), "upgrading": b.get("upgrading", false), "ruin": b.get("ruin", ""), "work_min": float(b.get("work_min", 0.0)),
			"cost": b.get("cost", {}).duplicate(), "order": int(b.get("order", 0)),
			"start": b.get("start", false), "off_day": int(b.get("off_day", -1))})
		if bool(b.get("broken", false)):  # 부서진 포탈 (C-335)
			list[-1]["broken"] = true
		if b.has("cooking"):
			list[-1]["cooking"] = b.cooking.duplicate()
		if b.has("craft"):  # 가공 주문 (C-077)
			list[-1]["craft"] = b.craft.duplicate()
		if b.has("target"):  # 식당 · 빵집 목표량 · 끈 메뉴 (C-130)
			list[-1]["target"] = b.target if b.target is String else int(b.target)  # 목표 단추 (C-307)는 글 그대로
		if float(b.get("hunt_left", 0.0)) > 0.0:  # 사냥막 진행 (C-242)
			list[-1]["hunt_left"] = float(b.hunt_left)
		if not (b.get("menu_off", []) as Array).is_empty():
			list[-1]["menu_off"] = (b.menu_off as Array).duplicate()
		if is_pending_site(b):  # 예비 현장: 아직 모자란 것 (C-081)
			list[-1]["need"] = (b.need as Dictionary).duplicate()
		if b.days_left > 0 or b.get("upgrading", false):
			list[-1]["build_min"] = build_minutes(b)
	return {
		"day": day, "stage": stage, "gold": gold, "food": food, "blood": blood, "c059": true, "c188": true, "c189": true, "c191": true, "c194": true, "c195": true, "c294": true,
		"logistics": logistics.to_dict(), "minute": minute, "site_seq": site_seq, "evening_day": _evening_day,
		"book": book.to_dict(), "castle": castle.to_dict(), "shop": shop.to_dict(), "dark_merchant": dark_merchant.to_dict(), "arrivals": arrivals.duplicate(true), "secret": secret.to_dict(), "gate": gate.to_dict(), "items": items.duplicate(),
		"map_id": map.id, "cells2": true, "buildings": list, "cleared": cleared.keys(), "roads": roads.keys(), "road_kinds": _road_kinds_saved(), "fear_applied": fear_applied.keys(), "rule_scale": rule_scale, "scale_ledger": scale_ledger.duplicate(), "scale_from": scale_from, "light_streak": light_streak, "curfew_scaled": curfew_scaled, "slept_day": slept_day, "bed_minute": bed_minute, "late_crew": late_crew.duplicate(), "night_sites": night_sites.duplicate(), "work_hours": work_hours, "sleep_now": [sleep_now_day, sleep_now_minute], "meal_line": meal_line, "late_shift": late_shift, "holiday_day": holiday_day, "strong_kills": strong_kills, "gate_kills": gate_kills,
		"kitchen": kitchen.to_dict(), "suspicion": suspicion, "first_days": first_days, "companions_revealed": companions_revealed, "pick_sort": pick_sort, "guide": {"on": guide_on, "done": guide_done.duplicate()}, "lord_hunger_days": lord_hunger_days, "yesterday_satiety": yesterday_satiety, "dusk_day": dusk_day, "checkups": {"today": checkups_today, "total": checkups_total}, "hunger_event": hunger_event.duplicate(), "audit": audit.to_dict(), "reasons": reasons.to_dict(), "scale_events": scale_events.to_dict(), "wages": wages.to_dict(), "realm_money": realm_money, "band_events": band_events.to_dict(), "life": life.to_dict(), "day_scenes": day_scenes.to_dict(), "first_day": {"roof": roof_wish, "late": late_done, "clear": first_clear_done, "speed": speed_hint_done}, "bush_ripe_day": bush_ripe_day.duplicate(), "blueprints": blueprints.duplicate(), "blueprint_mats": blueprint_mats.duplicate(), "masterwork_day": masterwork_day,
		"hunger_days": hunger_days, "next_uid": next_uid, "unlocks": unlocks.to_dict(), "research": research.to_dict(),
		"orders": orders.duplicate(true),
		"directive": directive, "directive_day": directive_day, "clears_today": clears_today, "clear_jobs": clear_jobs.map(func(j: Dictionary) -> Dictionary:
			return {"key": j.key, "cell": [j.cell.x, j.cell.y], "ruin": j.ruin, "kind": j.kind, "order": j.order, "min": j.min, "work_min": j.work_min}),
		"clear_tally": clear_tally.duplicate(),
		"cleared_ruins": cleared_ruins.keys(), "ruin_searches": ruin_searches.duplicate(),
		"prev_amounts": prev_amounts.duplicate(), "day_delta": day_delta.duplicate(), "pinned": pinned.duplicate(), "hour": hour,
		"day_started": day_started, "today_snaps": today_snaps.duplicate(true), "yesterday_snaps": yesterday_snaps.duplicate(true),
		"day_report": _day_report.duplicate(), "acc": _acc.duplicate(), "got": _got.duplicate(), "last_banquet": last_banquet, "kin_state": kin_state.duplicate(true), "kin_unfed": kin_unfed.duplicate(),
		"lord_cell": [lord_cell.x, lord_cell.y], "battle_day": battle_day, "battle_plan": battle_plan.duplicate(true), "battle_event": battle_event.duplicate(true),
		"raid_bonus_pct": raid_bonus_pct, "veil_freebie_used": veil_freebie_used,
		"quests": quest_board.to_dict(),
	}


static func from_dict(p_map: TerritoryMapData, p_rules: TerritoryRules, saved: Dictionary) -> TerritoryLogic:
	var t := TerritoryLogic.new(p_map, p_rules)
	t._settling = true  # 불러오는 동안은 예비 현장 정산을 미룸 (C-116), 끝에 한 번
	# 옛 20×20 본 분지 저장 (map_id 없음) → 256 지도 가운데로 옮김 (C-010: 옛 분지가 legacy_offset 자리에 그대로 있음)
	var d: Dictionary = saved
	if p_map.legacy_offset == Vector2i.ZERO and String(saved.get("map_id", p_map.id)) != p_map.id and not (String(saved.get("map_id", "")) == WALLED_ID and not p_map.land.is_empty()):
		return t  # 다른 지도의 저장 (예: 256 지도 → 성벽 지도, 2026-12-11): 좌표가 안 맞아 영지는 새로 시작
	if not saved.get("cells2", false) and not (saved.get("buildings", []) as Array).is_empty():
		return t  # C-178 전 저장: 건물 칸이 절반이라 새 크기로는 겹침 → 영지는 새로 시작
	if p_map.legacy_offset != Vector2i.ZERO and String(saved.get("map_id", "")) != p_map.id:
		d = _shift_save(saved, p_map.legacy_offset)
	t.buildings.clear()  # _init이 놓은 시작 마을(C-021)은 버리고 저장된 건물로
	t.logistics.stock_of.clear()
	var old: bool = not d.has("c059")  # C-059 전 저장: 운반 · 더미 · 텃밭 · 건축 일을 옮김 (C-059 8장)
	var leftovers: Dictionary = {}  # 출고 칸 · 원료 칸 · 텃밭 환불 → 자원
	for key in ["day", "stage", "gold", "blood", "hunger_days", "next_uid", "hour", "site_seq"]:
		t.set(key, int(d.get(key, t.get(key))))
	t.minute = int(d.get("minute", t.hour * 60))
	t._evening_day = int(d.get("evening_day", -1))  # 퇴근을 부른 날 (C-242): 저녁에 불러와도 퇴근길 손님이 집으로 돌아서지 않게
	if d.has("book"):
		t.book.load_dict(d.book)
	else:  # 2026-12-04 이전 저장: 영지민 수만 있음 → 그 수만큼 새로 만듦
		t.book.people.clear()
		t.book.start_population(int(d.get("residents", t.rules.start_residents)))
	t.castle.load_dict(d.get("castle", {}))
	t.shop.load_dict(d.get("shop", {}))
	t.dark_merchant.load_dict(d.get("dark_merchant", {}))
	for a in d.get("arrivals", []):
		t.arrivals.append(a)
	t.secret.load_dict(d.get("secret", {}))
	t.quest_board.load_dict(d.get("quests", {}))
	t.gate.load_dict(d.get("gate", {}))
	for b: Dictionary in d.get("buildings", []):
		if String(b.id) == "castle_gate" and not d.has("c059"):  # C-021: 옛 성문 없앰 (옛 저장만. 지금 castle_gate는 방어 시설 바리케이드, C-057)
			continue
		if String(b.id) in ["timber_yard", "stone_store"]:  # C-021: 창고로 합침
			b.id = "storehouse"
		if String(b.id) == "hunters_quarters":  # C-195: 사냥꾼 숙소 → 같은 자리 · 같은 레벨의 오두막 (크기가 같음)
			b.id = "house"
			b.assigned = ""
			t.events.append("사냥꾼 숙소가 없어져 그 자리가 오두막이 됐습니다. 모험가도 이제 집에서 잡니다.")
		for slot: String in ["output", "input"]:  # C-059: 출고 칸 · 원료 칸에 있던 것 → 자원
			for res: String in b.get(slot, {}):
				var key: String = Logistics.old_res(res)
				leftovers[key] = int(leftovers.get(key, 0)) + int(b[slot][res])
		if String(b.id) == "garden":  # C-059: 텃밭 없앰 → 철거 + 비용 전부 환불 (3×3 농장이 안 들어갈 수 있어서)
			var paid: Dictionary = _int_dict(b.get("cost", {}))
			for res: String in (paid if not paid.is_empty() else {"wood": 6}):
				leftovers[res] = int(leftovers.get(res, 0)) + int((paid if not paid.is_empty() else {"wood": 6})[res])
			continue
		if building_data(String(b.id)) == null:  # C-022 · C-059: 없앤 건물 (뱀파이어 건물 · 혈창고 · 식재창고 …)은 옛 저장에서 빼고 읽음
			continue
		var cost: Dictionary = {}
		for res: String in _int_dict(b.get("cost", {})):
			cost[Logistics.old_res(res)] = int(b.cost[res])
		t.buildings.append({"uid": int(b.uid), "id": b.id, "pos": Vector2i(int(b.x), int(b.y)), "days_left": mini(int(b.days_left), 1), "assigned": b.assigned,
			"level": int(b.get("level", 1)), "upgrading": bool(b.get("upgrading", false)), "ruin": String(b.get("ruin", "")),
			"work_min": float(b.get("work_min", 0.0)) if b.has("build_min") else 0.0,
			"cost": cost, "order": int(b.get("order", b.uid)), "start": bool(b.get("start", false)),
			"off_day": int(b.get("off_day", -1))})  # 덜 지은 현장은 재료를 다 낸 것으로 (C-059)
		if b.has("build_min"):  # 예전 저장(일수 공사)은 건물 데이터로 다시 셈 (build_minutes)
			t.buildings[-1]["build_min"] = float(b.build_min)
		if bool(b.get("broken", false)):  # 부서진 포탈 (C-335)
			t.buildings[-1]["broken"] = true
		if b.has("cooking"):  # 식당 조리 중 (C-024)
			t.buildings[-1]["cooking"] = {"dish": String(b.cooking.dish), "left": float(b.cooking.left)}
		if b.has("target"):  # 식당 · 빵집 목표량 (C-130). 없으면 (옛 저장) 기본 30 · 메뉴 다 켜짐
			t.buildings[-1]["target"] = b.target if b.target is String else int(b.target)
		if b.has("hunt_left"):  # 사냥막 진행 (C-242)
			t.buildings[-1]["hunt_left"] = float(b.hunt_left)
		if b.has("menu_off"):
			t.buildings[-1]["menu_off"] = Array(b.menu_off).map(func(x: Variant) -> String: return String(x))
		if b.has("craft") and t.rules.craft_order.has(String(b.id)) and not t.rules.keep_default.has(String(t.rules.produce_res.get(b.id, ""))):  # 가공 주문 (C-077). 없으면 (옛 저장) 「∞ 계속」. 채우는 건물의 옛 주문은 버림 (C-303). 옛 빵집 주문은 버림 (C-130)
			t.buildings[-1]["craft"] = {"mode": "loop" if String(b.craft.get("mode", "loop")) == "loop" else "count", "goal": int(b.craft.get("goal", 0)),
				"done": int(b.craft.get("done", 0)), "told": bool(b.craft.get("told", true))}
		if b.has("need"):  # 예비 현장 (C-081)
			var need: Dictionary = {}
			for res: String in _int_dict(b.need):
				if int(b.need[res]) > 0:
					need[res] = int(b.need[res])
			if not need.is_empty():
				t.buildings[-1]["need"] = need
	t._take_away_removed(leftovers)  # 나무 울타리 · 빗물통 · 마력 발전소 (C-305)
	for p: Dictionary in t.book.people:  # 예전 저장 ("worker" · "hand") → 일 4종 (C-020)
		t.book.upgrade_old_job(p)
	for key in d.get("cleared", []):
		t.cleared[String(key)] = true
	for key in d.get("roads", []):
		t.roads[String(key)] = "dirt"
	for key: String in d.get("road_kinds", {}):  # 나무길 · 돌길 (C-083), 없으면 흙길
		if t.roads.has(key):
			t.roads[key] = String(d.road_kinds[key])
	for key: String in d.get("depleted", {}):  # C-025: 다시 자랄 예정이던 칸은 빈 땅으로
		t.cleared[key] = true
	for key: String in d.get("node_left", {}):  # C-059: 캐다 만 칸은 빈 땅으로
		t.cleared[key] = true
	t.items.clear()
	for key: String in d.get("items", {}):
		t.items[key] = int(d.items[key])
	# 자원 (C-059: 하나의 수). 옛 저장의 보관 칸 · 땅 더미는 load_dict가 합침, 더 옛날 저장은 합계만
	if d.has("logistics"):
		t.logistics.load_dict(d.logistics)
	else:
		for key in ["wood", "stone"]:
			t.logistics._put(key, int(d.get(key, 0)))
		t.logistics._put("steel", int(d.get("iron", 0)))
		t.logistics._put("grain", int(d.get("food", 0)))  # 예전 식량 → 곡식 (C-024)
	# 2026-12-04 이전 저장: 자재 → 나무, 철광석 아이템 → 강철
	if d.has("material") and not d.has("wood"):
		t.logistics.stock_of.clear()
		t.logistics._put("wood", int(d.material))
	t.logistics._put("steel", int(t.items.get("iron_ore", 0)))
	t.items.erase("iron_ore")
	t.gold += int(leftovers.get("gold", 0))  # 금화는 창고 밖 (C-305 발전소)
	leftovers.erase("gold")
	for res: String in leftovers:
		t.logistics._put(res, int(leftovers[res]))
	for order: Dictionary in d.get("orders", []):
		t.orders.append({"id": order.id, "grade": int(order.grade), "at": int(order.get("at", 0))})
	for key in d.get("fear_applied", []):
		t.fear_applied[int(key)] = true
	if d.has("rule_scale"):  # 통치 저울 (C-157)
		t.rule_scale = clampi(int(d.rule_scale), -100, 100)
		for key: String in d.get("scale_ledger", {}):
			t.scale_ledger[key] = int(d.scale_ledger[key])
		t.scale_from = int(d.get("scale_from", t.rule_scale))
	else:  # C-157 전 저장: 영지민마다 공포 → 저울 = −평균 × 0.8 (임시)
		t.rule_scale = scale_from_old_people(Array(d.get("book", {}).get("people", [])), t.rules)
		t.scale_from = t.rule_scale
	t.light_streak = int(d.get("light_streak", 0))
	t.curfew_scaled = bool(d.get("curfew_scaled", false))
	t.slept_day = int(d.get("slept_day", t.day))
	t.work_hours = clampi(int(d.get("work_hours", t.work_hours)), t.rules.work_hours_min, t.rules.work_hours_max)
	var slept: Array = d.get("sleep_now", [-1, 0])
	t.sleep_now_day = int(slept[0]) if slept.size() == 2 else -1
	t.sleep_now_minute = int(slept[1]) if slept.size() == 2 else 0
	t.meal_line = clampi(int(d.get("meal_line", t.rules.eat_below)), t.rules.meal_line_min, t.rules.meal_line_max)
	t.late_shift = bool(d.get("late_shift", false)) and t.can_late_shift()
	t.holiday_day = int(d.get("holiday_day", -1))
	t.strong_kills = int(d.get("strong_kills", 0))
	t.gate_kills = int(d.get("gate_kills", 0))
	t.bed_minute = int(d.get("bed_minute", t.work_end()))
	for v: Variant in d.get("late_crew", []):
		t.late_crew.append(float(v))
	for v: Variant in d.get("night_sites", []):
		if not t.by_uid(int(v)).is_empty():
			t.night_sites.append(int(v))
	t.kitchen.load_dict(d.get("kitchen", {}))
	t.suspicion = int(d.get("suspicion", 0))
	t.first_days = bool(d.get("first_days", false))
	t.companions_revealed = bool(d.get("companions_revealed", false))
	t.pick_sort = String(d.get("pick_sort", "power"))
	t.audit.load_dict(d.get("audit", {}))
	t.reasons.load_dict(d.get("reasons", {}))
	t.scale_events.load_dict(d.get("scale_events", {}))
	t.band_events.load_dict(d.get("band_events", {}))
	t.lord_hunger_days = int(d.get("lord_hunger_days", 0))
	t.yesterday_satiety = int(d.get("yesterday_satiety", 0))
	t.dusk_day = int(d.get("dusk_day", -1))
	var checkups: Dictionary = d.get("checkups", {})
	t.checkups_today = int(checkups.get("today", 0))
	t.checkups_total = int(checkups.get("total", 0))
	var he: Dictionary = d.get("hunger_event", {})
	t.hunger_event = {} if he.is_empty() else {"day": int(he.day), "person": int(he.person), "choice": String(he.get("choice", ""))}
	if d.has("life"):
		t.life.load_dict(d.life)
	t.day_scenes.load_dict(d.get("day_scenes", {}))
	var guide: Dictionary = d.get("guide", {})
	t.guide_on = bool(guide.get("on", false))
	t.realm_money = bool(d.get("realm_money", false))
	for id in guide.get("done", []):
		t.guide_done.append(String(id))
	var fd: Dictionary = d.get("first_day", {})
	t.roof_wish = int(fd.get("roof", -1 if t.day > 1 else 0))
	t.late_done = bool(fd.get("late", t.day > 1))
	t.first_clear_done = bool(fd.get("clear", t.day > 1))
	t.speed_hint_done = bool(fd.get("speed", t.day > 1))
	for key: String in d.get("bush_ripe_day", {}):
		t.bush_ripe_day[key] = int(d.bush_ripe_day[key])

	t.masterwork_day = int(d.get("masterwork_day", -1))
	for id in d.get("blueprints", []):
		t.blueprints.append(String(id))
	for id in d.get("blueprint_mats", []):
		t.blueprint_mats.append(String(id))
	t.directive = String(d.get("directive", ""))
	t.directive_day = int(d.get("directive_day", -1))
	t.clears_today = int(d.get("clears_today", 0))
	for j: Dictionary in d.get("clear_jobs", []):  # 치울 곳 (C-153, 옛 저장은 없음)
		var cell: Array = j.get("cell", [0, 0])
		t.clear_jobs.append({"key": String(j.key), "cell": Vector2i(int(cell[0]), int(cell[1])), "ruin": String(j.get("ruin", "")), "kind": String(j.kind),
			"order": int(j.order), "min": float(j.min), "work_min": float(j.get("work_min", 0.0)), "blocked": false})
	for key: String in d.get("clear_tally", {}):
		t.clear_tally[key] = int(d.clear_tally[key])
	t.last_banquet = int(d.get("last_banquet", -100))
	var lc: Array = d.get("lord_cell", [-1, -1])
	t.lord_cell = Vector2i(int(lc[0]), int(lc[1]))
	t.battle_day = int(d.get("battle_day", -1))
	t.battle_plan = _battle_ints(d.get("battle_plan", {}))
	t.battle_event = _battle_ints(d.get("battle_event", {}))
	t.raid_bonus_pct = int(d.get("raid_bonus_pct", 0))
	t.veil_freebie_used = bool(d.get("veil_freebie_used", false))
	for id in d.get("kin_unfed", []):
		t.kin_unfed.append(String(id))
	var saved_kin: Dictionary = d.get("kin_state", {})
	for unit_id: String in saved_kin:
		var s: Dictionary = saved_kin[unit_id]
		var memories: Array = []
		for m: Dictionary in s.get("memories", []):
			memories.append({"key": String(m.key), "text": String(m.text), "value": int(m.value), "until": int(m.until)})
		t.kin_state[unit_id] = {"bath_at": int(s.get("bath_at", -1)), "memories": memories}
	for key in d.get("cleared_ruins", []) + d.get("repaired_ruins", []):  # 옛 저장의 고친 폐허도 치운 것으로 (C-038)
		t.cleared_ruins[String(key)] = true
	for r: Dictionary in t.map.ruins:  # C-038로 자리를 옮긴 폐허가 옛 저장의 건물과 겹치면 치운 것으로
		if String(r.building) != "" and t.buildings.any(func(b: Dictionary) -> bool:
				return Rect2i(b.pos, building_data(b.id).size).intersects(t.ruin_rect(r))):
			t.cleared_ruins[String(r.id)] = true
	for key: String in d.get("ruin_searches", {}):
		t.ruin_searches[key] = int(d.ruin_searches[key])
	if String(d.get("map_id", "")) == WALLED_ID and p_map.id != WALLED_ID:
		t._migrate_c210()
	if old:
		t._migrate_c059()
	for key: String in d.get("prev_amounts", {}):
		t.prev_amounts[key] = int(d.prev_amounts[key])
	for key: String in d.get("day_delta", {}):
		t.day_delta[key] = int(d.day_delta[key])
	var pins: Array = d.get("pinned", [])
	for i in mini(pins.size(), t.pinned.size()):
		t.pinned[i] = String(pins[i])
	# 낮 도중 상태 (낮 도중 저장해도 남은 시간 채집·생산·보고가 이어지게)
	t.day_started = bool(d.get("day_started", t.hour > 0))
	for key: String in ["today_snaps", "yesterday_snaps"]:
		var list: Array = t.get(key)
		for snap: Dictionary in d.get(key, []):
			var clean: Dictionary = {}
			for res: String in snap:
				clean[res] = int(snap[res])
			list.append(clean)
	for line in d.get("day_report", []):
		t._day_report.append(String(line))
	for key: String in d.get("acc", {}):
		t._acc[key] = float(d.acc[key])
	for key: String in d.get("got", {}):
		t._got[key] = int(d.got[key])
	if d.has("unlocks"):  # 열림 사슬 (C-148)
		t.unlocks.load_dict(d.unlocks)
	else:  # 옛 저장: 그때 지을 수 있던 건물 · 지금 있는 건물은 다 열린 채로
		t.unlocks.from_old_save(t)
	t.unlocks.baseline(t)
	if d.has("research"):  # 지하 연구실 (C-154)
		t.research.load_dict(d.research)
	else:  # 옛 저장: 지금 열린 건물을 여는 연구는 끝난 것으로 (지하실은 런이 서장을 보고 엶)
		t.research.from_old_save(t, false)
	t.wages.load_dict(d.get("wages", {}))  # 금화 장부 (C-186)
	if not d.has("c188"):
		t._migrate_c188()
	if not d.has("c189"):
		t._migrate_c189()
	if not d.has("c191"):
		t._migrate_c191()
	if not d.has("c194"):
		t._migrate_c194()
	if not d.has("c195"):
		t._migrate_c195()
	if not d.has("c294"):
		t._migrate_c294()
	t._merge_clear_jobs()
	t._settling = false
	t.settle_pending_sites(true)  # 옛 저장 (C-081): 이미 묶인 몫은 그대로, 남은 것만 새 규칙
	t.logistics.restore_agents(["p:"] as Array[String])  # 영지민 자리 · 하던 일 (C-242). 동료 · 관리인은 런이 목록을 채운 뒤
	return t


## 옛 저장 (C-234 전): 나무 · 돌 하나에 칸마다 일이 최대 4개 → 하나로 합침 (진행은 큰 쪽 · 순서는 앞쪽). 이미 빈 땅이면 버림
func _merge_clear_jobs() -> void:
	var kept: Array[Dictionary] = []
	var by_key: Dictionary = {}
	for job in clear_jobs:
		if String(job.kind) == "ruin":
			kept.append(job)
			continue
		var cells: Array[Vector2i] = thing_cells(job.cell)
		if cells.is_empty() or ground(cells[0]) != String(job.kind):
			continue
		var key: String = _key(cells[0])
		if by_key.has(key):
			var first: Dictionary = by_key[key]
			first.work_min = maxf(float(first.work_min), float(job.work_min))
			first.order = mini(int(first.order), int(job.order))
			continue
		job.key = key
		job.cell = cells[0]
		by_key[key] = job
		kept.append(job)
	clear_jobs = kept


## C-188 전 저장 옮기기: 공동 숙소 (8명 · 벽돌 숙소 10명) → 대형 여관, 정원보다 많은 사람은 빈자리로 (없으면 노숙), 이미 열렸거나 올린 집의 연구는 끝난 것으로
func _migrate_c188() -> void:
	for b in buildings:
		if b.id == "dormitory" and int(b.days_left) == 0:
			b.level = 2 if b.get("upgrading", false) else 3  # 올리는 중이면 끝날 때 3단계
	for id: String in ["house", "dormitory", "big_house"]:
		if unlocks.opened.has(id):
			research.mark_done(String(building_data(id).unlock_arg))
	for b in buildings:
		var data: BuildingData = building_data(b.id)
		if data.beds <= 0:
			continue
		for lv in range(2, int(b.get("level", 1)) + (2 if b.get("upgrading", false) else 1)):
			for entry: String in String(data.upgrade_reqs[lv - 2]).split("|", false):
				if entry.begins_with("research:"):
					research.mark_done(entry.get_slice(":", 1))
		var living: Array[Dictionary] = book.residents_of(int(b.uid))
		for i in range(home_beds(b), living.size()):
			living[i].home = 0
			living[i].home_pref = 0
	book.assign_homes()


## C-189 전 저장 옮기기: 상점 설계도가 있거나 상인이 이미 다녀갔으면 「장사」는 끝난 것으로 (앞 칸은 그대로), 아니면 연구해야 열림
func _migrate_c189() -> void:
	if blueprints.has("shop") or shop.state != "none" or buildings.any(func(b: Dictionary) -> bool: return b.id == "shop"):
		research.done["trade"] = true
		unlocks.opened["shop"] = true
	else:
		research.done.erase("trade")
		unlocks.opened.erase("shop")
	blueprints.erase("shop")


## C-294 전 저장: 대련장이 6×4 → 8×6. 옆 건물 · 땅 밖과 겹치면 가까운 빈자리로, 자리가 없으면 헐고 재료를 돌려줌
func _migrate_c294() -> void:
	for b: Dictionary in buildings.filter(func(x: Dictionary) -> bool: return x.id == "training_yard"):
		var size: Vector2i = building_data(b.id).size
		var was: Vector2i = b.pos
		buildings.erase(b)
		var spot: Vector2i = _nearest_open(was, size)
		buildings.append(b)
		if spot.x < 0:  # 땅이 모자람: 철거한 것과 같게 재료를 돌려줌
			demolish(int(b.uid))
			events.append("세바스: 넓어진 대련장을 둘 자리가 없어 걷어 냈습니다. 재료는 창고에 두었습니다.")
			continue
		b.pos = spot
		_clear_under(Rect2i(spot, size))
		if spot != was:
			events.append("세바스: 대련장을 넓히느라 옆자리로 옮겼습니다.")
	logistics.dirty = true


## C-195 전 저장 옮기기 (사냥꾼 숙소 → 오두막은 건물을 읽을 때 바로): 사냥막에 앉아 있던 영지민은 노는 영지민으로 (솜씨 「사냥」 → 「농사」는 ResidentBook)
func _migrate_c195() -> void:
	for b in buildings:
		if b.id == "hunting_lodge":
			for p in book.sent_to(int(b.uid)):
				book.unseat(p)
				events.append("%s: 사냥막은 이제 모험가만 일합니다. 다른 일을 정해 주세요." % p.name)


## C-194 전 저장 옮기기: 농장 · 식당 1레벨 칸 3 → 2, 넘친 사람 (나중에 앉은 사람)은 노는 영지민으로
func _migrate_c194() -> void:
	for b in buildings:
		var kind: String = building_data(b.id).slot_kind()
		if kind == "":
			continue
		var sent: Array[Dictionary] = book.sent_to(int(b.uid))
		for i in range(book.seats_of(b, kind), sent.size()):
			book.unseat(sent[i])
			events.append("%s: %s 자리가 줄어 쉬고 있습니다. 다른 일을 정해 주세요." % [home_name(b), sent[i].name])


## C-191 전 저장 옮기기: 낚시터 2×4 → 7×7 (제자리에 안 들어가면 가까운 빈자리로) · 광장은 레벨 없음 · 이미 올린 창고의 연구는 끝난 것으로
func _migrate_c191() -> void:
	for b in buildings:
		if b.id == "plaza":
			if b.get("upgrading", false):
				b.upgrading = false
				b.days_left = 0
			b.level = 1
		elif b.id == "storehouse":
			var lv: int = int(b.get("level", 1)) + (1 if b.get("upgrading", false) else 0)
			if lv >= 2:
				research.mark_done("store_mid")
			if lv >= 3:
				research.mark_done("store_big")
	for b in buildings:
		if b.id != "fishing_hut":
			continue
		var spot: Vector2i = _grown_spot(b)
		if spot.x >= 0:
			var size: Vector2i = building_data(b.id).size
			b.pos = spot
			for y in size.y:
				for x in size.x:
					remove_road(spot + Vector2i(x, y))
		else:
			events.append("넓어진 낚시터가 다른 건물과 겹칩니다. 「이동」으로 빈 땅에 옮겨 주세요.")
	logistics.dirty = true


## 커진 건물이 들어갈 가장 가까운 자리: 도로를 안 밟는 자리 먼저, 없으면 도로를 지우고. 없으면 (-1, -1)
func _grown_spot(b: Dictionary) -> Vector2i:
	var size: Vector2i = building_data(b.id).size
	for keep_roads: bool in [true, false]:
		for ring in 40:
			var best := Vector2i(-1, -1)
			for dy in range(-ring, ring + 1):
				for dx in range(-ring, ring + 1):
					if maxi(absi(dx), absi(dy)) != ring:
						continue
					var pos: Vector2i = b.pos + Vector2i(dx, dy)
					if (best.x < 0 or Vector2(pos - b.pos).length() < Vector2(best - b.pos).length()) and _grown_fits(b, pos, size, keep_roads):
						best = pos
			if best.x >= 0:
				return best
	return Vector2i(-1, -1)


func _grown_fits(b: Dictionary, pos: Vector2i, size: Vector2i, keep_roads: bool) -> bool:
	var area := Rect2i(pos, size)
	for other in buildings:
		if other != b and area.intersects(Rect2i(other.pos, building_data(other.id).size)):
			return false
	for y in size.y:
		for x in size.x:
			var c: Vector2i = pos + Vector2i(x, y)
			if base_ground(c) != "." or not ruin_at(c).is_empty() or (keep_roads and is_road(c)):
				return false
	return true


## C-059 전 저장 옮기기 (C-059 8장): 건축소가 없으면 영주 집 왼쪽에 1채 · 건축 일 영지민 → 건축 칸 ·
## 건물 · 도로 밑의 나무 · 돌 칸은 빈 땅 · 상한을 넘으면 넘침 창 (Logistics.load_dict가 표시)
func _migrate_c059() -> void:
	for b in buildings:  # 새 지도의 나무 · 돌은 건물 · 도로가 없는 자리에만
		var size: Vector2i = building_data(b.id).size
		for y in size.y:
			for x in size.x:
				var c: Vector2i = b.pos + Vector2i(x, y)
				if map.tile(c) in ["F", "R"]:
					cleared[_key(c)] = true
	for key: String in roads:
		if map.tile(cell_of(key)) in ["F", "R"]:
			cleared[key] = true
	if not buildings.any(func(b: Dictionary) -> bool: return b.id == "carpenter"):
		var spot: Vector2i = _free_spot(map.castle_rect().position + _start_offset("carpenter"), building_data("carpenter").size)
		if spot.x >= 0:
			buildings.append({"uid": next_uid, "id": "carpenter", "pos": spot, "days_left": 0, "assigned": "", "level": 1, "upgrading": false,
				"build_min": 0.0, "work_min": 0.0, "cost": {}, "start": true})
			next_uid += 1
	var workshop: Dictionary = {}
	for b in buildings:
		if b.id == "carpenter" and b.days_left == 0:
			workshop = b
	for p in book.people:
		if String(p.get("job_pref", "")) in ["build", "gather", "food"] and int(p.get("work_pref", 0)) == 0:
			if String(p.job_pref) == "build" and not workshop.is_empty() and book.free_seats(workshop) > 0:
				p.work_pref = int(workshop.uid)
			else:
				p.job_pref = ""  # 칸 없는 채집 · 식량 → 노는 영지민 (C-059)
	book.assign_jobs()
	logistics.dirty = true
	_ruin_cells.clear()


## 영주 집 가까운 빈 자리 (size 칸이 모두 빈 땅). 처음엔 want, 없으면 가까운 순. 못 찾으면 (-1, -1)
func _free_spot(want: Vector2i, size: Vector2i) -> Vector2i:
	var fits: Callable = func(pos: Vector2i) -> bool:
		for y in size.y:
			for x in size.x:
				if ground(pos + Vector2i(x, y)) != "." or is_road(pos + Vector2i(x, y)):
					return false
		return true
	for r in range(0, 20):
		for y in range(want.y - r, want.y + r + 1):
			for x in range(want.x - r, want.x + r + 1):
				if maxi(absi(x - want.x), absi(y - want.y)) == r and fits.call(Vector2i(x, y)):
					return Vector2i(x, y)
	return Vector2i(-1, -1)


## JSON에서 읽은 {키: 수} (수가 float로 옴)
static func _int_dict(d: Dictionary) -> Dictionary:
	var out: Dictionary = {}
	for key: String in d:
		out[key] = int(d[key])
	return out


## 성벽 지도 저장 → 폐허 지도 (C-210): 크기와 영주 집 자리가 같아 건물은 그 자리에 둠. 밑의 나무 · 돌 · 잔해는 치운 것으로,
## 아직 안 열린 땅에 있던 건물은 가까운 열린 땅으로 옮김. 옛 지도의 치운 칸 · 치울 곳 · 숲에 묻힌 도로는 버림
func _migrate_c210() -> void:
	cleared.clear()
	cleared_ruins.clear()
	ruin_searches.clear()
	clear_jobs.clear()
	clear_tally.clear()
	for key: String in roads.keys():
		var c: Vector2i = cell_of(key)
		if base_ground(c) in ["N", "P", "C", "#"]:
			roads.erase(key)
		else:
			_free_cell_quietly(c)
	var moved: int = 0
	var waiting: Array[Dictionary] = []
	for b in buildings:
		if _fits_open_land(b.pos, building_data(b.id).size):
			_clear_under(Rect2i(b.pos, building_data(b.id).size))
		else:
			waiting.append(b)
	for b in waiting:
		buildings.erase(b)
	for b in waiting:
		var size: Vector2i = building_data(b.id).size
		var spot: Vector2i = _nearest_open(b.pos, size)
		buildings.append(b)
		if spot.x < 0:  # 땅이 모자람: 철거한 것과 같게 재료를 돌려줌
			demolish(int(b.uid))
			continue
		b.pos = spot
		_clear_under(Rect2i(spot, size))
		moved += 1
	lord_cell = Vector2i(-1, -1)
	logistics.dirty = true
	events.append("세바스: 성벽을 걷어 냈습니다. 이제 여기는 숲속 폐허입니다.%s" % (" 숲에 묻힌 건물 %d채는 안쪽으로 옮겼습니다." % moved if moved > 0 else ""))


## 건물을 둘 수 있는 땅인가: 다 열렸고 영주 집 · 갈림길 · 다른 건물이 아님 (나무 · 돌 · 잔해는 치우면 되므로 됨)
func _fits_open_land(pos: Vector2i, size: Vector2i, others: bool = false) -> bool:
	for y in size.y:
		for x in size.x:
			var c: Vector2i = pos + Vector2i(x, y)
			if not base_ground(c) in [".", "F", "R"] or (others and not building_at(c).is_empty()):
				return false
	return true


func _nearest_open(want: Vector2i, size: Vector2i) -> Vector2i:
	var best := Vector2i(-1, -1)
	for y in map.size().y:
		for x in map.size().x:
			var pos := Vector2i(x, y)
			if (best.x < 0 or pos.distance_squared_to(want) < best.distance_squared_to(want)) and _fits_open_land(pos, size, true):
				best = pos
	return best


## 이 네모 밑의 나무 · 돌 · 잔해 · 도로를 보상 없이 치움
func _clear_under(rect: Rect2i) -> void:
	for y in range(rect.position.y, rect.end.y):
		for x in range(rect.position.x, rect.end.x):
			_free_cell_quietly(Vector2i(x, y))
			roads.erase(_key(Vector2i(x, y)))


func _free_cell_quietly(c: Vector2i) -> void:
	for t: Vector2i in _block_cells(c, base_ground(c), func(x: Vector2i) -> String: return base_ground(x)):  # 걸친 나무 · 돌은 통째로 (반쪽이 안 남게, C-234)
		cleared[_key(t)] = true
	var r: Dictionary = ruin_at(c)
	if not r.is_empty():
		cleared_ruins[String(r.id)] = true


## 다음 단계 승급 조건 (buildings.md 3장). 없으면 {} (1막 마지막 단계)
func stage_up_cost() -> Dictionary:
	var index: int = stage - 1
	return rules.stage_up[index] if index >= 0 and index < rules.stage_up.size() else {}


## 승급 조건 줄 (C-202): [{key, name, have, want, ok}] — 창 · 급한 일 줄 · 막힌 까닭이 모두 이것을 씀
func stage_up_needs() -> Array[Dictionary]:
	var list: Array[Dictionary] = []
	var cost: Dictionary = stage_up_cost()
	for key: String in cost:
		var have: int = 0
		var label: String = ""
		match key:
			"residents":
				have = book.people.size()
				label = "영지민"
			"strong":
				have = strong_kills + gate_kills  # 문지기는 더 센 몹이라 같이 침 (서쪽으로만 간 사람)
				label = "경계 강적"
			"gate":
				have = gate_kills
				label = "문지기"
			_:
				have = available(key)
				label = resource_name(key)
		list.append({"key": key, "name": label, "have": have, "want": int(cost[key]), "ok": have >= int(cost[key])})
	return list


## 승급 의식을 못 하는 이유 ("" = 가능, buildings.md 3장)
func stage_up_block_reason() -> String:
	if stage_up_cost().is_empty():
		return "더 오를 단계 없음"
	var missing: PackedStringArray = []
	for n: Dictionary in stage_up_needs():
		if not n.ok:
			missing.append("%s %d / %d" % [n.name, n.have, n.want])
	return "" if missing.is_empty() else "모자람: " + " · ".join(missing)


## 승급 의식: 피 · 금화 · 재료를 쓰고 영지 단계 +1 (영주 집 레벨 = 피 상한 +100, 다음 건물 열림). 결과 문장
func stage_up() -> String:
	var reason: String = stage_up_block_reason()
	if reason != "":
		return reason
	for n: Dictionary in stage_up_needs():
		if not n.key in ["residents", "strong", "gate"]:
			pay({n.key: n.want})
	stage += 1
	reasons.on_stage(stage)  # 영주 집 유품 (C-138)
	var line: String = "승급 의식: 영지가 %d단계가 되었습니다. 피 상한 %d · 영주 식사 하루 피 %d. 세바스: 성이 조금 더 성다워졌습니다." % [stage, blood_cap(), lord_meal()]
	events.append(line)
	if stage == ResearchLogic.data(ResearchLogic.EXPAND).need_stage and research.level < 2:  # C-331: 벽은 연구로 치움
		events.append("세바스: 의식의 울림에 지하실의 무너진 벽이 헐거워졌습니다. 「지하실 증축」을 맡겨 주시면 제가 치우겠습니다.")
	if stage == 2 and not old_gate and not blueprints.has("portal"):  # 포탈 설계도 (C-112 ④, 임시: 승급하자마자)
		_take_blueprint("portal")
		events.append("세바스: 서재 구석에서 낡은 설계도를 찾았습니다. 「불안정한 포탈」 — 돌문 하나로 밤의 땅 어디로든. 이론상으로는요.")
	return line


## 다음 단계에 열리는 것 (C-200, 영주 집 창): [[이름, 내용]]. 2단계만 (3단계 몫은 아직 안 정함). 포탈 설계도는 승급이 바로 줌. 숫자 · 건물은 데이터에서
func stage_opens() -> Array[Array]:
	var list: Array[Array] = []
	if stage != 1:
		return list
	var next: int = stage + 1
	var names: PackedStringArray = []
	for d in buildable_list(next):
		if d.unlock_stage == next:
			names.append(d.display_name + (" (설계도 필요)" if d.blueprint and d.id != "portal" else ""))
	list.append(["새 건물", " · ".join(names)])
	if ResearchLogic.data(ResearchLogic.EXPAND).need_stage == next and research.level < 2:
		var cells: int = ResearchLogic.order().filter(func(id: String) -> bool: return ResearchLogic.data(id).lab_level >= 2 and ResearchLogic.data(id).need_stage <= next).size()
		list.append(["지하 연구", "「지하실 증축」 → 연구 %d칸" % cells])
	if rules.level3_stage == next:
		list.append(["건물", "3레벨까지 올리기"])
	if not map.land.is_empty() and map.land_cells(next) > map.land_cells(stage):  # C-210: 승급 = 땅이 넓어짐
		list.append(["땅", "%s칸 → %s칸 (숲이 물러남)" % [map.land_cells(stage), map.land_cells(next)]])
	list.append(["칙령", "칸 +1"])
	list.append(["영주 집", "피 상한 +100 · 지하 감옥 +%d칸" % rules.prison_cells_per_stage])
	var meals: PackedInt32Array = rules.meal_lord_by_stage
	if meals.size() > stage:
		list.append(["영주 식사", "하루 피 %d → %d" % [meals[stage - 1], meals[stage]]])
	return list


## 승급 조건 안내 문장 ("2단계: 영지민 20 + 피 100 + 판자 30 + …")
func stage_up_text() -> String:
	if stage_up_cost().is_empty():
		return "더 오를 단계 없음"
	var parts: PackedStringArray = []
	for n: Dictionary in stage_up_needs():
		parts.append("%s %d" % [n.name, n.want])
	return "%d단계: %s" % [stage + 1, " + ".join(parts)]


## 건물 둘레(바로 옆 칸)에 이 땅이 있는가 ("F" 숲 → 벌목장 보너스)
func next_to_ground(b: Dictionary, kind: String) -> bool:
	var size: Vector2i = building_data(b.id).size
	for y in range(b.pos.y - 1, b.pos.y + size.y + 1):
		for x in range(b.pos.x - 1, b.pos.x + size.x + 1):
			var inside: bool = x >= b.pos.x and x < b.pos.x + size.x and y >= b.pos.y and y < b.pos.y + size.y
			if not inside and ground(Vector2i(x, y)) == kind:
				return true
	return false


## 하루 산출 예상 (건물 창 산출 한 줄, C-006 3장): {자원: 하루 양}. 산출이 있는 건물이 아니면 {} (사혈은 영지민 수에 따라 빠짐).
## 채집 · 식량 칸 건물(벌목장·채석장·사냥막·농장)은 앉은 영지민마다 16시간 (06:00~22:00) ÷ 작업 1번 × 개인 효율 (걷는 시간 빼기 전, C-009)
func daily_yield(b: Dictionary) -> Dictionary:
	if b.days_left > 0:
		return {}
	var res: String = logistics.produce_res(b)
	if res != "":
		var total: float = 0.0
		for p in book.seated(b.uid, "day"):
			total += float(work_end()) / logistics.produce_minutes(b) * book.efficiency(p)
		for h in lodge_crew(int(b.uid)):  # 사냥막 (C-195)
			total += float(work_end()) / logistics.produce_minutes(b) * hunter_speed(h)
		return {res: total * (1.0 + research.effect("yield_" + String(b.id)) / 100.0)}
	var eff: float = efficiency(b) * _level_mult(b)
	return _rate(b, eff, book.labor_mult(b.uid, "day"))


## 오늘 낮에 이 건물에서 받은 양 (채집 · 식량 칸 건물은 만든 개수)
func got_today(b: Dictionary, res: String) -> int:
	return int(_got.get("b:%d:day:%s" % [b.uid, res], 0))


## 레벨이 곱하는 산출 (C-191 · C-194): 징세소는 레벨마다 +25%, 일꾼 칸이 늘어나는 건물은 +20%, 나머지는 +50%
func level_step(id: String) -> float:
	var grows: bool = building_data(id).slots_per_level > 0
	return float(rules.level_bonus.get(id, rules.production_per_level if grows else rules.production_per_level_fixed))


func _level_mult(b: Dictionary) -> float:
	return 1.0 + level_step(String(b.id)) * (int(b.get("level", 1)) - 1)


## 바로 들어오는 산출 (징세소 금화): {자원: 하루 양} — eff는 레벨까지 곱한 효율
func _rate(b: Dictionary, eff: float, labor: float) -> Dictionary:
	match b.id:
		"tax_office":
			# 영지민 1명당 1 (통치 저울 세금 보너스, C-157 · residents.md 5장)
			var total: float = float(book.people.size())
			if realm_money:  # C-308: 걷는 것이 아니라 일한 사람들이 만든 것을 판 돈
				total = float(book.people.filter(func(p: Dictionary) -> bool: return String(p.job) != "idle").size() * rules.office_gold_per_worker)
				total *= 1.0 + (rules.office_study_bonus if research.done.has("ledger") else 0.0)
			var star: float = 1.0  # 세금 일 영지민의 솜씨 「지능」 ★ (★1 ×1 · ★2 ×1.5 …, 2026-12-09)
			for p in book.seated(b.uid, "day"):
				star = maxf(star, book.star_speed(p, "int"))
			var finch: float = 1.0 + rules.supervise_tax if special(b, "tax_officer") else 1.0  # 핀치 감독: 세금 +50% (C-052)
			finch *= 1.0 + float(secret.scale_effect("tax", 0.0))  # 통치 저울: 공포의 길 +10% · 얼어붙은 마을 +15% (C-157)
			finch *= wages.rate_mult()  # 세율 (C-186): 가볍게 ×0.5 · 무겁게 ×1.5
			finch *= 1.0 + rules.masterwork_tax * masterwork(b)  # 몰락한 귀족 서기 (C-054)
			return {"gold": total * eff * labor * star * finch}
	return {}


## 건물 하나의 산출 (낮 시간·밤 근무가 같이 씀). phase "day" · "night" (밤은 칸에 앉은 밤 근무 영지민만, residents.md 7-4)
## share: 하루치 중 이번에 받는 몫 (낮 한 시간 = 1/12, 밤 근무 = 1). final: 그날 마지막 몫 → 하루 한 번 일 (대성공·사혈) + 보고 줄.
## 생산 건물은 낮엔 칸 영지민이 분마다 만들어 바로 자원에 (Logistics), 밤엔 여기서 한꺼번에 (C-059)
func _produce(b: Dictionary, eff: float, phase: String, crit: bool, report: Array[String], share: float = 1.0, final: bool = true) -> void:
	eff *= _level_mult(b)
	var labor: float = book.labor_mult(b.uid, phase)
	var tag: String = "밤 근무 " if phase == "night" else ""
	var key: String = "b:%d:%s:" % [b.uid, phase]
	var res: String = logistics.produce_res(b)
	if res != "":
		var name: String = building_data(b.id).display_name
		if phase == "night":
			_night_output(b, rules.night_output * (1.0 + rules.night_eff))
		if not final:
			return
		if b.id == "hunting_lodge":
			if phase != "day":
				return
			if lodge_crew(int(b.uid)).is_empty() and int(_got.get(key + res, 0)) == 0:
				report.append("%s: 일하는 모험가가 없어 비어 있습니다. (동료 창에서 낮 일을 「사냥막 일」로)" % name)
				return
		elif book.seated(b.uid, phase).is_empty():
			if phase == "day" and book.seated(b.uid, "night").is_empty():
				report.append("%s: 칸에 앉은 영지민이 없어 멈춰 있습니다. (%s 눌러 빈 칸 「+」)" % [name, BattleTypes.josa(name, "을", "를")])
			return
		var parts: Array[String] = []
		for r: String in [res, "hide"]:
			if int(_got.get(key + r, 0)) > 0 and not (r == res and parts.size() > 0):
				parts.append("%s +%d" % [resource_name(r), int(_got[key + r])])
		var stop: String = logistics.stop_reason(b)
		var rest: String = " (주문 끝 · 만들 수를 정하면 다시)"
		if logistics.is_keep(b):  # C-303
			rest = " (다 채워 쉼)" if logistics.keep_of(res) > 0 else " (채울 수가 0이라 쉼)"
		report.append("%s%s: %s%s" % [tag, name, ", ".join(parts) if not parts.is_empty() else "%s +0" % resource_name(res),
			{"full": " (창고가 가득 차 쉼)", "input": " (원료가 없어 쉼)", "held": " (공사에 쓸 원료를 남겨 둠)", "order": rest}.get(stop, "")])
		if crit and phase == "day":
			_produce_crit(b, report)
		return
	match b.id:
		"tax_office":
			_accrue(key + "gold", "gold", _rate(b, eff, labor).gold * share)
			if final:
				report.append("%s장부소: 금화 +%d" % [tag, int(_got.get(key + "gold", 0))])
				if crit:
					wages.tag("tax", "묵은 외상값")
					gold += 50
					report.append("대성공! 묵은 외상값을 받아 냈습니다 (금화 +50)")
		"hospital":  # C-022: 사혈은 병원에서 (예전 혈창고)
			if phase == "night" or not final:
				return  # 사혈은 하루 한 번 (낮이 끝날 때)
			# 사혈 자리 5명 × 효율, 영지민 한 명씩 (residents.md 5장)
			var result: Dictionary = book.donate(donation_quota(eff))
			_donation_scale(int(result.count))
			var before: int = blood
			var osric: bool = special(b, "alchemist")  # 오스릭 감독: 사혈 피 +20% · 하급 회복약 1 (C-052)
			var fear_bonus: float = 1.0 + float(secret.scale_effect("donation", 0.0))  # 통치 저울: 공포의 길 +10% · 얼어붙은 마을 +15% (C-157)
			blood = mini(blood + edict_blood(roundi(int(result.blood) * (1.0 + rules.supervise_donation if osric else 1.0) * fear_bonus)), blood_cap())
			report.append("병원: 영지민 %d명 사혈 치료, 피 +%d" % [result.count, blood - before])
			if osric:
				items["potion_small"] = int(items.get("potion_small", 0)) + 1
				report.append("오스릭: 하급 회복약 1개를 달였습니다.")
			secret.add(int(result.count) * rules.suspicion_donation, "병원 사혈")
			if crit:
				blood = mini(blood + 20, blood_cap())
				report.append("대성공! 희귀 혈액형 (피 +20)")
		"blood_rose_garden":
			if phase == "night" or not final:
				return
			gain("black_rose", 1)
			report.append("피의 장미 정원: 검은 장미 +1")
		"blood_distillery":
			if phase == "night" or not final:
				return
			if not has_owner(b):
				report.append("피 증류소: 주인이 없어 멈춰 있습니다.")
			elif blood < rules.distill_blood:
				report.append("피 증류소: 피가 %d 아래라 못 졸였습니다." % rules.distill_blood)
			else:
				blood -= rules.distill_blood
				gain("thick_blood", rules.distill_out)
				report.append("피 증류소: 피 -%d → 진한 피 +%d" % [rules.distill_blood, rules.distill_out])


## 대성공 (하루 한 번, C-059 5장): 받는 것은 바로 자원 (상한까지, 넘치는 몫은 버림 없이 넘침 창). 빵집은 빵 +6 · 영지민 기분 +2
func _produce_crit(b: Dictionary, report: Array[String]) -> void:
	if b.id == "bakery":
		kitchen.add_dish(int(b.uid), "bread", mini(rules.bakery_crit_bread, maxi(kitchen.cap(b) - kitchen.store_total(int(b.uid)), 0)))
		for p in book.people:
			book.add_memory_text(p, "fresh_bread", "갓 구운 빵 냄새", rules.bakery_crit_mood, 1)
		report.append("대성공! 갓 구운 빵 (빵 +%d, 영지민 기분 +%d)" % [rules.bakery_crit_bread, rules.bakery_crit_mood])
		return
	var got: Dictionary = rules.produce_crit.get(b.id, {})
	if got.is_empty():
		return
	for res: String in got:
		gain(res, int(got[res]))
	var title: String = {"lumber_yard": "좋은 목재", "quarry": "좋은 돌", "mine": "풍부한 광맥", "farm": "풍작", "hunting_lodge": "큰 사냥감"}.get(b.id, "대성공")
	report.append("대성공! %s (%s)" % [title, loot_text(got)])


## 밤 근무 칸 영지민: 한 명마다 8시간 ÷ 작업 1번 × 개인 효율 × 밤 몫 (낮의 절반 × 효율 −10%) → 바로 자원 (상한 · 원료가 없으면 멈춤)
func _night_output(b: Dictionary, night_scale: float) -> void:
	var key: String = "b:%d:night:" % b.uid
	for p in book.seated(b.uid, "night"):
		var units: float = rules.night_hours * 60.0 / logistics.produce_minutes(b) * book.efficiency(p) * night_scale
		var acc: float = float(_acc.get(key + "acc", 0.5)) + units
		var n: int = floori(acc)
		_acc[key + "acc"] = acc - n
		for i in n:
			if logistics.stop_reason(b) != "":
				break
			logistics.use_input(b)
			logistics._produce_one(b, "night")


## 다 지어졌을 때 (낮·밤 공통): 보고 + 교수대 저울 −10 (C-157)
func _on_completed(b: Dictionary, label: String, report: Array[String]) -> void:
	b.erase("damaged")  # 정비 · 다시 짓기 끝 (C-057)
	if b.id == "portal" and old_gate:  # 부서진 포탈을 다 고침 (C-335)
		report.append("성의 포탈을 다 고쳤습니다. 세바스: 이제 맞은편만 있으면 됩니다. 밤에 마을의 포탈을 누르십시오.")
	else:
		report.append("%s: %s" % [label, building_data(b.id).display_name])
	secret.on_built(b, report)  # 우물 −5 · 뱀파이어 건물 · 교수대 + (C-020 ⑧)
	if b.id == "tax_office":  # 첫 징세소 (C-317): 다음 06:00부터 품삯. 밤 공사 때 day는 이미 다음 날
		wages.open_wages(day if _night_working or not day_started else day + 1)
	if b.id == "gallows" and not fear_applied.has(b.uid):
		fear_applied[b.uid] = true
		add_scale(-rules.scale_gallows, "교수대")
		for p in book.people:
			book.write_log(p, "gallows")
		report.append("교수대가 섰습니다. 영지민들이 갑자기 예의 바르게 굽니다. (저울 −%d)" % rules.scale_gallows)


## 밤 근무 (residents.md 7-1): 영주가 사냥하는 동안 밤 근무 영지민이 낮 산출의 절반을 효율 −10%로.
## 칸 영지민 → 그 건물 산출, 밤 근무 건축공 → 현장 하나씩 (주문 순서). 그다음 수면. 보고 문장
func night_work() -> Array[String]:
	var lines: Array[String] = []
	if slept_day == day:
		return lines
	slept_day = day
	_night_working = true
	var scale: float = rules.night_output * (1.0 + rules.night_eff)
	for b in buildings:
		if b.days_left == 0 and not book.seated(b.uid, "night").is_empty():
			_produce(b, efficiency(b) * scale, "night", false, lines)
	for site: Dictionary in build_queue():
		if not night_sites.has(int(site.uid)):
			night_sites.append(int(site.uid))
	_late_build()  # 낮 건축공 (C-302)
	var budget: float = night_build_budget()  # 밤 근무 건축공 (C-153): 밤새 480분 × ★ 어치를 공사 줄 순서대로 (현장 · 치울 곳)
	var cleared_n: int = 0
	for item: Dictionary in work_queue():
		if budget <= 0.0:
			break
		if item.kind == "site":
			var b: Dictionary = item.b
			if is_pending_site(b):
				continue
			var use: float = minf(budget, build_minutes(b) - float(b.get("work_min", 0.0)))
			budget -= use
			add_build_work(b, use)  # 완공은 아래 「밤사이 완공」 한 줄 (C-302)
		else:
			var job: Dictionary = item.job
			var use_c: float = minf(budget, float(job.min) - float(job.work_min))
			budget -= use_c
			if add_clear_work(job, use_c):
				cleared_n += 1
	if cleared_n > 0:
		lines.append("밤 근무: 치울 곳 %d곳을 치웠습니다" % cleared_n)
	_night_working = false
	lines.append_array(_night_site_lines())
	for p in book.people:
		if book.works_in(p, "night"):
			book.write_log(p, "night_shift")
	var slept: Dictionary = book.night_sleep(bed_minute)
	if not slept.rough.is_empty():
		lines.append("잘 곳이 없어 %s명이 바닥에서 잤습니다. (기분 %d · 피로가 덜 풀림)" % [slept.rough.size(), rules.mood_values.slept_rough])
	if not slept.down.is_empty():
		lines.append("밤새 일한 %s 쓰러져 잠들었습니다. 오늘 오전엔 일을 못 합니다." % BattleTypes.josa(", ".join(slept.down), "이", "가"))
	bed_minute = work_end()
	return lines


## 밤 근무 건축공이 밤새 하는 공사 분 (C-153): 사람마다 rules.night_build_minutes × 건축 ★ 배율 (구울은 ★1)
func night_build_budget() -> float:
	var total: float = 0.0
	for p: Dictionary in book.builders("night"):
		total += float(rules.night_build_minutes) * book.star_speed(p, "build")
	total += float(rules.night_build_minutes) * book.ghouls.filter(func(g: Dictionary) -> bool: return g.fed).size()
	return total


## 이 밤에 더 짓는 낮 건축공 (C-302): 건축소 칸에 앉은 낮 근무 영지민이 잠드는 시각 뒤로 late_build_minutes (늦어도 late_build_end까지).
## [사람마다 공사 분 (★ · 효율 · 달인 반영)]. 즉시 취침한 날 · 모두 쉬는 날은 없음. 연속 근무는 밤 근무 몫에 이미 들어감
func _late_crew() -> Array[float]:
	var out: Array[float] = []
	var minutes: int = mini(rules.late_build_minutes, rules.late_build_end - sleep_minute())
	if minutes <= 0 or sleep_now_day == day or holiday_day == day:
		return out
	for p: Dictionary in book.builders("day"):
		if String(p.get("shift", "day")) == "day":
			out.append(minutes * maxf(book.efficiency(p), 0.1) * book.star_speed(p, "build") * (1.0 + masterwork(by_uid(int(p.work)))))
	return out


## 낮 건축공의 밤 공사 (C-302): 남은 몫이 가장 큰 사람부터 공사 줄 맨 앞 일을 하나씩 (현장 하나에 한 명, 끝내면 다음 일). 피로는 안 늘어남
func _late_build() -> void:
	var taken: Array = []
	while not late_crew.is_empty():
		late_crew.sort()
		var left: float = late_crew.pop_back()
		var item: Dictionary = {}
		for it: Dictionary in work_queue():
			var thing: Dictionary = it.b if it.kind == "site" else it.job
			var key: String = str(thing.uid) if it.kind == "site" else String(thing.key)
			if taken.has(key) or (it.kind == "site" and is_pending_site(thing)) or (it.kind == "clear" and bool(thing.get("blocked", false))):
				continue
			taken.append(key)
			item = it
			break
		if item.is_empty():
			break
		var use: float = 0.0
		if item.kind == "site":
			use = minf(left, build_minutes(item.b) - float(item.b.get("work_min", 0.0)))
			add_build_work(item.b, use)
		else:
			use = minf(left, float(item.job.min) - float(item.job.work_min))
			add_clear_work(item.job, use)
		if left - use > 0.01:
			late_crew.append(left - use)
	late_crew.clear()


## 새벽 소식 (C-302): 하루를 닫을 때 있던 현장 가운데 다 된 것 · 아직 짓는 것. 따로 뜨던 「완공: …」 줄은 이 한 줄로 갈음
func _night_site_lines() -> Array[String]:
	var count: Dictionary = {}  # 이름 → 몇 채 (같은 건물은 묶음)
	var left: PackedStringArray = []
	for uid: int in night_sites:
		var b: Dictionary = by_uid(uid)
		if b.is_empty():
			continue
		if not is_build_site(b):
			count[home_name(b)] = int(count.get(home_name(b), 0)) + 1
			events.erase("완공: %s" % building_data(b.id).display_name)
		elif float(b.get("work_min", 0.0)) > 0.0:
			left.append("%s %d%%" % [building_data(b.id).display_name, floori(build_progress(b) * 100.0)])
	night_sites.clear()
	var lines: Array[String] = []
	if not count.is_empty():
		lines.append("밤사이 완공: %s" % " · ".join(count.keys().map(func(n: String) -> String: return n if int(count[n]) == 1 else "%s %d채" % [n, int(count[n])])))
	if not left.is_empty():
		lines.append("아직 짓는 중: %s" % " · ".join(left))
	return lines


## 0일 세바스 안내 (act1-tutorial.md 0일 낮): 아직 안 한 첫 단계의 대사. 0일이 아니면 ""
func tutorial_hint() -> String:
	if day != 0:
		return ""
	if _todo_list == null:
		_todo_list = load(TODO_PATH)
	for step in _todo_list.tutorial:
		if not todo_met(step):
			return String(step.text)
	return _todo_list.tutorial_done



## 「일 현황」 칸 (screens.md ⑧-1, C-020 9-2): 0이 아닌 줄만 [{id, icon, text, count, red, targets, builder_plus}].
## 쉬는 중 (일 없음 · 칸 없음) · 주인 없는 건물 · 빈 채집 칸 · 빈 식량 칸 · 건축공을 기다리는 현장 (건축 칸이 비었으면 「건축공 1명 더?」)
func work_status() -> Array[Dictionary]:
	var list: Array[Dictionary] = []
	var idle: Array[Dictionary] = idle_people()
	if not idle.is_empty():
		var seats: Array = []
		for b in buildings:
			if b.days_left == 0 and book.free_seats(b) > 0:
				seats.append({"kind": "building", "uid": b.uid})
		list.append({"id": "idle", "icon": "users", "text": "노는 영지민", "count": idle.size(), "red": false,
			"targets": seats if not seats.is_empty() else [{"kind": "residents", "filter": "free"}]})
	if under_construction() + clear_jobs.size() > 0 and builders() == 0:  # 치울 곳도 (C-153)
		list.append({"id": "no_builder", "icon": "hammer", "text": "짓는 사람이 없음", "count": under_construction() + clear_jobs.size(), "red": true, "targets": [{"kind": "build", "id": "carpenter"}]})
	var no_owner: Array = []
	var empty: Dictionary = {"gather": [], "food": []}
	var empty_count: Dictionary = {"gather": 0, "food": 0}
	var waiting: Array = []
	for b in buildings:
		if waiting_carpenter(b):
			waiting.append({"kind": "building", "uid": b.uid})
		if b.days_left > 0:
			continue
		var data: BuildingData = building_data(b.id)
		if data.slots_owner > 0 and not has_owner(b):
			no_owner.append({"kind": "building", "uid": b.uid})
		for kind: String in ["gather", "food"]:
			var free: int = book.seats_of(b, kind) - book.sent_to(b.uid).size()
			if free > 0:
				empty[kind].append({"kind": "building", "uid": b.uid})
				empty_count[kind] += free
	if not no_owner.is_empty():
		list.append({"id": "no_owner", "icon": "alert-triangle", "text": "주인 없음", "count": no_owner.size(), "red": true, "targets": no_owner})
	if not empty.gather.is_empty():
		list.append({"id": "empty_gather", "icon": "axe", "text": "채집 칸 빔", "count": empty_count.gather, "red": false, "targets": empty.gather})
	if not empty.food.is_empty():
		list.append({"id": "empty_food", "icon": "meat", "text": "식량 칸 빔", "count": empty_count.food, "red": false, "targets": empty.food})
	var plans: Array = pending_sites().map(func(b: Dictionary) -> Dictionary: return {"kind": "building", "uid": b.uid})
	if not plans.is_empty():  # 예비 현장 (C-081): 누르면 차례로
		list.append({"id": "blueprint", "icon": "hammer", "text": "재료 기다림", "count": plans.size(), "red": false, "targets": plans})
	if not waiting.is_empty():
		var seat_free: bool = buildings.any(func(b: Dictionary) -> bool: return b.id == "carpenter" and b.days_left == 0 and book.free_seats(b) > 0)
		list.append({"id": "waiting", "icon": "hammer", "text": "건축공을 기다림", "count": waiting.size(), "red": builders() == 0, "targets": waiting,
			"builder_plus": seat_free and book.people.any(func(p: Dictionary) -> bool: return book.idle_reason(p) in ["none", "no_seat"])})
	return list


## 노는 영지민 (C-052): 일할 수 있는데 칸이 없음
func idle_people() -> Array[Dictionary]:
	return book.people.filter(func(p: Dictionary) -> bool: return book.idle_reason(p) in ["none", "no_seat"])


## 이 건물 위 빈 의자 (지도 표시, screens.md ⑧-1): "red" 주인 없음 · "yellow" 칸이 덜 참 · "" 없음
func empty_chair(b: Dictionary) -> String:
	if b.days_left > 0:
		return ""
	var data: BuildingData = building_data(b.id)
	if data.slots_owner > 0:
		return "" if has_owner(b) else "red"
	var kind: String = data.slot_kind()
	if kind != "" and book.sent_to(b.uid).size() < book.seats_of(b, kind):
		return "yellow"
	return ""


## 경고 묶음 (C-006 4장): [{id, text, count, targets: [{kind, ...}]}], 위 순서가 우선, 최대 5개. 일 · 칸에 관한 줄은 「일 현황」 (work_status)
## targets kind: jobs(일자리 목록) · building(uid) · tool(gather·clear) · residents(filter) · resident(id). 같은 경고를 다시 누르면 다음 대상
func warnings() -> Array[Dictionary]:
	var list: Array[Dictionary] = []
	var homeless: Array[Dictionary] = book.homeless()
	if not homeless.is_empty():
		list.append({"id": "homeless", "text": "집 없는 영지민 (노숙) → 집 짓기", "count": homeless.size(), "targets": [{"kind": "residents", "filter": "homeless"}]})
	var thirsty: int = kin_ids().filter(func(id: String) -> bool: return kin_thirst_stage(id) == 2).size()
	if thirsty > 0:  # 갈증 혈족 (C-015) → 동료 창
		list.append({"id": "kin_thirst", "text": "갈증 혈족 (어제 해 질 녘 피를 못 마심)", "count": thirsty, "targets": [{"kind": "view", "view": "companions"}]})
	for pair: Array in [["hungry", "굶는 영지민", func(p: Dictionary) -> bool: return hunger_stage(p) == 2],
			["anemia", "빈혈 영지민", func(p: Dictionary) -> bool: return p.blood_vol <= rules.anemia_threshold],
			["tired", "너무 지친 영지민", func(p: Dictionary) -> bool: return not book.can_rest_work(p)]]:
		var n: int = book.people.filter(pair[2]).size()
		if n > 0:
			list.append({"id": pair[0], "text": pair[1], "count": n, "targets": [{"kind": "residents", "filter": pair[0]}]})
	# 창고 가득으로 쉬는 생산 건물 (C-059)
	var full: Array = buildings.filter(func(b: Dictionary) -> bool: return logistics.stop_reason(b) == "full" and not book.seated(b.uid, "day").is_empty())
	if not full.is_empty():
		list.append({"id": "store_full", "text": "창고가 가득 차 쉬는 건물 → 창고 짓기 · 올리기", "count": full.size(),
			"targets": [{"kind": "build", "id": "storehouse"}]})
	if food_short():  # C-024 · C-307: 재료까지 세어 하루치가 안 되거나, 재료는 있는데 만들 사람이 없음
		list.append({"id": "food_low", "text": food_short_text(), "count": 0, "targets": [{"kind": "build", "id": "canteen"}]})
	if blood >= blood_cap() * 0.9:  # C-022: 영주 집 피 보관이 거의 참 (승급하면 늘어남)
		list.append({"id": "blood_full", "text": "영주 집 피 보관이 거의 찼습니다 (피 %d/%d, 승급 · 지하실 피 항아리로 늘어요)" % [blood, blood_cap()], "count": 0, "targets": []})
	list.append_array(craft_notices())
	return list.slice(0, 5)


## 가공 주문을 다 채운 건물 알림 (C-077, notice): 「제련소: 강철 10개를 다 만들었습니다」, 누르면 그 건물로, 건물 창을 열면 사라짐
func craft_notices() -> Array[Dictionary]:
	var list: Array[Dictionary] = []
	for b in buildings:
		var c: Dictionary = logistics.craft(b)
		if not c.is_empty() and not c.told:
			list.append({"id": "craft_done:%d" % b.uid, "text": logistics.craft_done_text(b), "count": 0, "notice": true, "targets": [{"kind": "building", "uid": int(b.uid)}]})
	return list


## 이 영지민이 경고 필터에 맞나 (영지민 목록 거르기: hungry · anemia · tired)
func resident_matches(p: Dictionary, filter: String) -> bool:
	match filter:
		"hungry":
			return hunger_stage(p) == 2
		"anemia":
			return p.blood_vol <= rules.anemia_threshold
		"tired":
			return not book.can_rest_work(p)
		"free":  # 노는 영지민 (칸 없음 · 반경에 할 일이 떨어짐, 「일 현황」, C-052)
			return idle_people().has(p)
	return true






# ── 뱀파이어 건물 (buildings.md 2-4, C-011) ───────────

## 마지막 연회 날 (가면 무도회장, 7일에 1번)
var last_banquet: int = -100
## 치료소 (C-069): 오늘 사혈한 사람 수 (창 「오늘 사혈 n/3」) · 지금까지 사혈 수 (처음 안내 first_checkup)
var checkups_today: int = 0
var checkups_total: int = 0


## 오늘 돌아가는 건물인가: 완공 + 오늘 피 유지비를 냄 (못 냈으면 그날 꺼짐)
## 주인 건물에 주인이 있나: 주인 칸에 앉아 오늘 일하는 영지민 (C-052: 동료는 감독 칸 — 일꾼 칸과 따로, 주인 대신 못 함)
func has_owner(b: Dictionary) -> bool:
	return not book.seated(b.uid).is_empty()


func is_on(b: Dictionary) -> bool:
	return b.days_left == 0 and int(b.get("off_day", -1)) != day


func count_on(id: String) -> int:
	var n: int = 0
	for b in buildings:
		if b.id == id and is_on(b):
			n += 1
	return n


## 혈족 수 (런이 넘겨 준 동료 정보의 kin)
func kin_count() -> int:
	var n: int = 0
	for unit_id: String in companions:
		if companions[unit_id].get("kin", false):
			n += 1
	return n


## 혈족 상한 보너스: 관 안치소가 있으면 +1 (여러 채여도 +1)
func kin_cap_bonus() -> int:
	return rules.crypt_kin_cap if count_on("coffin_crypt") > 0 else 0


## 이 건물의 하루 피 유지비 (혈족 회랑은 혈족 1명당 더)
func upkeep_of(b: Dictionary) -> int:
	var data: BuildingData = building_data(b.id)
	return data.upkeep_blood + data.upkeep_kin * kin_count()


func upkeep_total() -> int:
	var n: int = 0
	for b in buildings:
		if b.days_left == 0:
			n += upkeep_of(b)
	return n


## 06:00 피 유지비: 지은 순서대로 내고, 모자라면 그 건물은 오늘 하루 꺼짐 (효과 없음)
func _pay_upkeep(lines: Array[String]) -> void:
	var paid: int = 0
	var off: PackedStringArray = []
	for b in buildings:
		var cost: int = upkeep_of(b)
		if b.days_left > 0 or cost <= 0:
			continue
		if blood >= cost:
			blood -= cost
			paid += cost
			b.erase("off_day")
		else:
			b.off_day = day
			off.append(building_data(b.id).display_name)
	if paid > 0:
		lines.append("건물 유지비: 피 -%d (남은 피 %d)" % [paid, blood])
	if not off.is_empty():
		lines.append("피가 모자라 오늘 꺼졌습니다: %s" % ", ".join(off))


## 영지민 기분·공포를 바꾸는 곳 [{id, data, center, global}]: 켜진 건물 + 성 안 시설 (심문실)
func aura_sources() -> Array[Dictionary]:
	var list: Array[Dictionary] = []
	for b in buildings:
		var data: BuildingData = building_data(b.id)
		if data.has_aura() and is_on(b):
			list.append({"id": b.id, "data": data, "center": center_of(b), "global": data.aura_radius <= 0.0})
	for id: String in castle.parts:
		if castle.has_part(id):
			var data: BuildingData = building_data(id)
			if data.has_aura():
				list.append({"id": id, "data": data, "center": castle_center(), "global": true})
	return list


## 장미 물약 (피의 장미 정원): 검은 장미 2 + 피 5 → 1개. 못 하면 이유
func rose_potion_block_reason() -> String:
	if count_on("blood_rose_garden") == 0:
		return "피의 장미 정원이 필요"
	for key: String in rules.rose_potion_cost:
		if amount_of(key) < int(rules.rose_potion_cost[key]):
			return "%s 부족" % resource_name(key)
	return ""


func make_rose_potion() -> bool:
	if rose_potion_block_reason() != "":
		return false
	pay(rules.rose_potion_cost)
	gain("rose_potion", 1)
	return true


## 연회 (가면 무도회장, 7일에 1번): 피 30 + 금화 100 → 라이벌 긴장도 −10, 동료 충성 +3
func banquet_block_reason() -> String:
	if count_on("masquerade_hall") == 0:
		return "가면 무도회장이 필요"
	if day - last_banquet < rules.banquet_every:
		return "%d일에 다시 열 수 있음" % (last_banquet + rules.banquet_every)
	if not can_pay(rules.banquet_cost):
		return "비용 부족 (%s)" % cost_text(rules.banquet_cost)
	return ""


func hold_banquet() -> String:
	var reason: String = banquet_block_reason()
	if reason != "":
		return reason
	pay(rules.banquet_cost)
	last_banquet = day
	castle.rival_tension = maxi(castle.rival_tension - rules.banquet_tension, 0)
	for unit_id: String in companions:
		var info: Dictionary = companions[unit_id]
		if not info.get("kin", false):
			info.loyalty = clampi(int(info.get("loyalty", 50)) + rules.banquet_loyalty, 0, 100)
	var text: String = "가면 무도회가 밤새 이어졌습니다. 거울은 하나도 없었지요. (라이벌 긴장도 -%d → %d, 동료 충성 +%d)" % [
		rules.banquet_tension, castle.rival_tension, rules.banquet_loyalty]
	return text


## 밤의 미사 (핏빛 예배당): 영지민 2명이 숭배자로, 공포가 충성으로 = 통치 저울 +5 (C-157), 아벨 충성 −5
func _chapel_mass(report: Array[String]) -> void:
	var names: Array[String] = book.chapel_mass(rules.chapel_converts)
	add_scale(rules.chapel_scale, "밤의 미사")
	if not names.is_empty():
		report.append("핏빛 예배당 밤의 미사: %s 뱀파이어 숭배자가 되었습니다." % BattleTypes.josa(", ".join(names), "이", "가"))
	for unit_id: String in rules.chapel_loyalty:
		if companions.has(unit_id) and not companions[unit_id].get("kin", false):
			var info: Dictionary = companions[unit_id]
			info.loyalty = clampi(int(info.get("loyalty", 50)) + int(rules.chapel_loyalty[unit_id]), 0, 100)
			report.append("뒤집힌 십자가를 본 동료의 충성 %+d" % int(rules.chapel_loyalty[unit_id]))


# ── 혈족 기분 · 피의 목욕탕 (C-014) ──────────────────────

## 혈족마다: {bath_at: 마지막 목욕 (절대 게임 분, -1 = 없음), memories: [{key, text, value, until(절대 분)}]}
var kin_state: Dictionary = {}


## 지금 절대 게임 분 (0일 00:00부터). 낮 시계 minute은 06:00부터
func now_minutes() -> int:
	return day * 1440 + 6 * 60 + minute


## 지금 혈족 id (런이 넘겨 준 동료 정보)
func kin_ids() -> Array[String]:
	var ids: Array[String] = []
	for unit_id: String in companions:
		if companions[unit_id].get("kin", false):
			ids.append(unit_id)
	return ids


func _kin(unit_id: String) -> Dictionary:
	if not kin_state.has(unit_id):
		kin_state[unit_id] = {"bath_at": -1, "memories": []}
	return kin_state[unit_id]


## 혈족 기분 이유 (지금 살아 있는 기억): [{text, value}]
func kin_mood_reasons(unit_id: String) -> Array[Dictionary]:
	var list: Array[Dictionary] = []
	for m: Dictionary in _kin(unit_id).memories:
		if int(m.until) > now_minutes():
			list.append({"text": m.text, "value": int(m.value)})
	return list


## 혈족 기분 0~100 (기본 50 + 이유). 지금은 표시만
func kin_mood(unit_id: String) -> int:
	var total: int = rules.kin_mood_base
	for r in kin_mood_reasons(unit_id):
		total += int(r.value)
	return clampi(total, 0, 100)


## 다음 목욕까지 남은 게임 분 (0 = 바로 가능)
func bath_cooldown_left(unit_id: String) -> int:
	var at: int = int(_kin(unit_id).bath_at)
	if at < 0:
		return 0
	return maxi(at + rules.bath_cooldown_minutes - now_minutes(), 0)


## 오늘 새벽(06:00)에 목욕한 혈족 (지도: 목욕탕에 들렀다 성으로)
func bathed_this_morning() -> Array[String]:
	var dawn: int = day * 1440 + 6 * 60
	return kin_ids().filter(func(id: String) -> bool: return int(_kin(id).bath_at) == dawn)


## 06:00: 피의 목욕탕이 있으면 쿨타임이 끝난 혈족이 알아서 목욕 → 기분 +N (24시간). 버튼 없음, 비용 없음
func _kin_baths(lines: Array[String]) -> void:
	if count_on("blood_bath") == 0:
		return
	var now: int = now_minutes()
	var names: PackedStringArray = []
	for unit_id in kin_ids():
		if bath_cooldown_left(unit_id) > 0:
			continue
		var s: Dictionary = _kin(unit_id)
		s.bath_at = now
		s.memories = s.memories.filter(func(m: Dictionary) -> bool: return m.key != "blood_bath" and int(m.until) > now)
		s.memories.append({"key": "blood_bath", "text": "피의 목욕", "value": rules.bath_mood, "until": now + rules.bath_effect_minutes})
		names.append(_unit_name(unit_id))
	if not names.is_empty():
		lines.append("혈족 %s 피의 목욕탕에 들렀다가 관에 들었습니다. (기분 +%d) 물은 갈지 않습니다. 그게 비결입니다." % [
			BattleTypes.josa(", ".join(names), "이", "가"), rules.bath_mood])


func _unit_name(unit_id: String) -> String:
	return Units.of(unit_id).display_name if Units.exists(unit_id) else unit_id


# ── 배고픔 표정 (C-015) ────────────────────────────────
## 단계: 0 괜찮음 · 1 배고픔(혈족: 목마름) · 2 굶주림(혈족: 갈증)

const HUNGER_NAMES: Array[String] = ["괜찮음", "배고픔", "굶주림"]
const THIRST_NAMES: Array[String] = ["괜찮음", "목마름", "갈증"]

## 어제 해 질 녘 피를 못 마신 혈족 (런이 식사 뒤 넣음)
var kin_unfed: Array[String] = []


## 지금 가진 자원으로 지을 수 있는 건물이 하나라도 있나 (자리는 안 봄, C-031 ⑦)
func anything_buildable() -> bool:
	for data in buildable_list(stage):
		if build_lock(data.id) == "" and not data.ruin_only and can_pay(data.cost()):
			return true
	return false


## 바로 먹을 수 있는 것 (C-067, 자원 바 식량 숫자): 음식 인분 + 과일 개수
func edible() -> int:
	return kitchen.total() + logistics.stock("fruit")


## 먹을 것이 모자란가 (C-024 경고 · 배고픔 표정, C-307: 창고의 재료까지 셈 — Kitchen.shortage)
func food_short() -> bool:
	return kitchen.short()


## 경고 한 줄 (C-307). 모자라지 않으면 ""
func food_short_text() -> String:
	match kitchen.shortage():
		"food":
			return "식량이 모자랍니다 (음식 %d · 재료로 %d인분 더 · 하루 %d인분) → 농장 · 채집 · 사냥" % [edible(), kitchen.makeable(), food_need()]
		"cook":
			return "%s 모자랍니다 (재료로 %d인분을 만들 수 있어요)" % ["요리사가" if has_kitchen() else "식당이", kitchen.makeable()]
	return ""


func has_kitchen() -> bool:
	return buildings.any(func(b: Dictionary) -> bool: return Kitchen.is_kitchen(b) and int(b.get("days_left", 0)) == 0)


## 아침 면접 때 비어 있는 침대 (C-033)
func free_adult_beds() -> int:
	return maxi(housing() - (book.people + hunters).filter(func(p: Dictionary) -> bool: return int(p.get("home", 0)) != 0).size(), 0)


## 목마른 영주 (C-032): 이틀 연속 굶음
func lord_thirsty() -> bool:
	return lord_hunger_days >= 2


## 오늘 해 질 녘에 또 굶으면 사흘째 → 낮 사건 「참지 못한 밤」 (14:00, 하루 한 번). 표적 = 영주 집에서 가장 가까이 사는 영지민
func _hunger_check(lines: Array[String]) -> void:
	if lord_hunger_days < 2 or blood >= lord_meal() or minute < rules.hunger_event_minute or int(hunger_event.get("day", -1)) == day or book.people.is_empty():
		return
	var near: Array[Dictionary] = book.people.duplicate()
	near.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return book.home_center(a).distance_to(castle_center()) < book.home_center(b).distance_to(castle_center()))
	hunger_event = {"day": day, "person": int(near[0].id), "choice": ""}
	lines.append("세바스: 아가씨…? 창가에서 %s 너무 오래 보고 계십니다." % BattleTypes.josa(String(near[0].name), "을", "를"))


func hunger_pending() -> bool:
	return int(hunger_event.get("day", -1)) == day and String(hunger_event.get("choice", "")) == ""


## 「참지 못한 밤」 답: "resist" 참는다 (그 밤 −45% · 의심 +5) / "bite" 문다 (피 +10 → 오늘 식사가 됨 · 의심 +20 · 표적 피로 +40 · 표적과 가족 기분 −15). 결과 문장
func answer_hunger(choice: String) -> String:
	if not hunger_pending():
		return ""
	hunger_event.choice = choice
	var p: Dictionary = book.by_id(int(hunger_event.person))
	if choice == "resist":
		secret.add(rules.hunger_resist_suspicion, "굶주림")
		return "영주는 커튼을 닫았습니다. 오늘 밤은 몹시 굶주릴 것입니다. (그 밤 최대 HP −%d%% · 의심 +%d)" % [rules.lord_hunger_steps[-1], rules.hunger_resist_suspicion]
	blood = mini(blood + rules.hunger_bite_blood, blood_cap())
	secret.add(rules.hunger_bite_suspicion, "굶주림")
	if not p.is_empty():
		p.fatigue = mini(int(p.fatigue) + rules.hunger_bite_fatigue, 100)
		var hurt: Array = [p]
		for id in p.get("family", []):
			var f: Dictionary = book.by_id(int(id))
			if not f.is_empty():
				hurt.append(f)
		for q: Dictionary in hurt:
			book.add_memory_text(q, "lord_bit", "영주님이…", rules.hunger_bite_mood, rules.hunger_bite_days)
		book.add_log(p, "영주님 방에 불려 갔다. 돌아와서 한참을 아무 말도 하지 않았다.")
	return "%s 영주 집에 불려 갔다가, 창백한 얼굴로 돌아왔습니다. (피 +%d · 의심 +%d)" % [BattleTypes.josa(String(p.get("name", "누군가")), "이", "가"), rules.hunger_bite_blood, rules.hunger_bite_suspicion]


## 해 질 녘 식사 결과 → 연속 굶은 날 · 그 밤 영주 최대 HP −% (런이 부름)
func lord_meal_result(fed: bool) -> int:
	if fed or not RunState.hunt_on:  # C-037: 사냥을 꺼 두면 굶주림 없음
		lord_hunger_days = 0
		return 0
	lord_hunger_days += 1
	if int(hunger_event.get("day", -1)) == day and String(hunger_event.get("choice", "")) == "resist":
		return rules.lord_hunger_steps[-1]
	return hunger_pct()


## 연속 굶은 날 → 그 밤 영주 최대 HP −% (굶주림 단계 C-032, 안 굶었으면 0). 새벽 소식 글이 씀
func hunger_pct(days: int = lord_hunger_days) -> int:
	if days <= 0:
		return 0
	return rules.lord_hunger_steps[mini(days, rules.lord_hunger_steps.size()) - 1]


## 오늘 해 질 녘에 굶으면 붙을 −% (출정 준비 글이 씀). 사냥을 꺼 두면 0 (C-037)
func next_hunger_pct() -> int:
	return hunger_pct(lord_hunger_days + 1) if RunState.hunt_on else 0


## C-027 1일 낮 장면 (처음 3일 잠금을 쓰는 새 게임의 1일만): 10:00 노숙자 「지붕」 → 집이 생기면 기분 +5, 14:00 늦은 지원자
func _first_day_scenes(lines: Array[String]) -> void:
	if not first_days or day != 1:
		return
	if roof_wish == 0 and minute >= rules.roof_minute:
		var rough: Array[Dictionary] = book.homeless()
		roof_wish = -1
		if not rough.is_empty():
			rough.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return book.mood(a) < book.mood(b))
			roof_wish = int(rough[0].id)
			var line: String = "%s: 영주님, 오늘 밤엔 지붕 밑에서 자고 싶어요." % rough[0].name
			lines.append(line)
			_day_report.append(line)
	elif roof_wish > 0:
		var p: Dictionary = book.by_id(roof_wish)
		if p.is_empty():
			roof_wish = -1
		elif int(p.home) != 0:
			book.add_memory_text(p, "roof", "지붕이 생김", rules.roof_mood, rules.roof_mood_days)
			var thanks: String = "%s: 고맙습니다, 영주님! (기분 +%d 「지붕이 생김」)" % [p.name, rules.roof_mood]
			lines.append(thanks)
			_day_report.append(thanks)
			roof_wish = -1
	if rules.late_applicant and not late_done and minute >= rules.late_applicant_minute and not gate.first_interview_pending():  # 첫 면접(떠돌이)이 아직이면 그 뒤로 (C-076)
		late_done = true
		gate.add_late()
		lines.append("갈림길에 늦게 도착한 지원자가 한 명 있습니다.")


## 하루 끝 (C-034): 못 들어준 바람은 그냥 사라짐 (불이익 없음) · 영주가 없던 광장 축제의 고백은 아침 보고에 몰아서 (C-068) · 영주의 일기
func _close_life() -> void:
	if not life.wish.is_empty():
		var p: Dictionary = book.by_id(int(life.wish.person))
		if not p.is_empty():
			book.add_log(p, "바람을 말했지만 오늘은 아무 일도 없었다.")
		life.wish = {}
	if life.festival_today() and not life.confess_seen:  # 영주가 없던 광장 축제 (C-068): 아침 보고에 한 줄
		for pair: Array in life.confessed:  # 쌍마다 한 줄 (C-256)
			_day_report.append("어젯밤 광장 축제: %s 서로 좋아하게 됐습니다. ♥" % life.confess_names(pair))
	life.write_diary()
	if bool(audit.result.get("done", false)):
		life.unlock_pages("audit")


## 「지붕」을 오늘 못 들어줬으면 (취침) 일지 한 줄 · 끝
func _close_roof_wish() -> void:
	if roof_wish > 0:
		var p: Dictionary = book.by_id(roof_wish)
		if not p.is_empty():
			book.add_log(p, "오늘도 별을 보며 잤다. 낭만적이라고 생각하기로 했다.")
	roof_wish = -1 if roof_wish != 0 else 0


## 음식이 모자라면 하루 한 번 세바스 한 줄 (C-024, 자원 바는 노랑)
func _food_warning(lines: Array[String]) -> void:
	if kitchen.warned_day == day or not kitchen.short():
		return
	kitchen.warned_day = day
	var line: String = "세바스: 먹을 것이 %d뿐입니다. 식당이나 채집꾼 오두막에 사람을 앉혀 보시죠." % edible()
	if kitchen.shortage() == "cook":
		line = "세바스: 재료는 있는데 %s 모자랍니다. 날것을 씹는 소리가 여기까지 들립니다." % ("요리할 손이" if has_kitchen() else "요리할 곳이")
	lines.append(line)
	_day_report.append(line)


## 영지민: 포만감 10 아래 굶주림, 30 아래이거나 식량 예고가 모자라면 배고픔
func hunger_stage(p: Dictionary) -> int:
	if int(p.satiety) < rules.hunger_satiety_starving:
		return 2
	if int(p.satiety) < rules.hunger_satiety_hungry or food_short():
		return 1
	return 0


## 혈족: 어제 해 질 녘에 못 마심 → 갈증, 오늘 피(+진한 피)가 해 질 녘 식사에 모자랄 것 같음 → 목마름
func kin_thirst_stage(unit_id: String) -> int:
	if kin_unfed.has(unit_id):
		return 2
	var need: int = lord_meal() + rules.meal_kin * kin_count()
	if blood + int(items.get("thick_blood", 0)) * rules.meal_kin < need:
		return 1
	return 0


## 동료: 혈족은 목마름·갈증, 인간 동료는 식당에서 같이 먹음 (어제 식량이 모자랐으면 굶주림, 오늘 모자랄 것 같으면 배고픔)
func companion_hunger_stage(unit_id: String) -> int:
	if companions.get(unit_id, {}).get("kin", false):
		return kin_thirst_stage(unit_id)
	if hunger_days > 0:
		return 2
	return 1 if food_short() else 0


## 지도 툴팁 한 줄
func hunger_tip(p: Dictionary) -> String:
	var stage: int = hunger_stage(p)
	match stage:
		2:
			return "굶주림 · 포만감 %d (어제 못 먹음)" % p.satiety
		1:
			return "배고픔 · 포만감 %d%s" % [p.satiety, " (음식이 모자람)" if food_short() else ""]
	return "괜찮음 · 포만감 %d" % p.satiety


func kin_thirst_tip(unit_id: String) -> String:
	match kin_thirst_stage(unit_id):
		2:
			return "갈증 · 어제 해 질 녘 피를 못 마셨다"
		1:
			return "목마름 · 피가 모자라 오늘 밤 못 마실 것 같다"
	return "괜찮음"


# ── 영주 걷기 · 낮 햇빛 · 영지 사건 전투 (C-017) ───────────
## 영주는 지도 위를 직접 걷는다 (화면이 한 칸씩 옮김). 낮(06~18시)에 그늘 밖이면 햇빛 피해.
## 전투 사건: 하루 최대 1번, 정해진 시각에 지도에 "!" → 영주가 걸어가 닿으면 전투, 기한(2시간)이 지나면 나쁜 결과.

const BATTLE_KINDS: Dictionary = {"rampage": "날뛰는 구울", "jailbreak": "탈옥", "spy": "사냥꾼 첩자", "wolves": "늑대 떼 침입"}

## 영주가 선 칸 (-1이면 아직 → 갈림길)
var lord_cell: Vector2i = Vector2i(-1, -1)
var sun_carry: int = 0
## 오늘 생길 사건 (아직 안 나타남): {kind, at, ...} · 나타난 사건: {kind, cell, deadline, enemies, level, text, ...}
var battle_day: int = -1
var battle_plan: Dictionary = {}
var battle_event: Dictionary = {}
## 사냥꾼 첩자를 놓친 만큼 다음 보복 공격 점수 +% (보복 공격은 구현 전: 기록만)
var raid_bonus_pct: int = 0
var veil_freebie_used: bool = false


func lord_at() -> Vector2i:
	if lord_cell.x < 0:
		lord_cell = logistics.door(Logistics.CASTLE)
	return lord_cell


## 짓는 비용: 첫 검은 장막탑은 무료
func build_cost(id: String) -> Dictionary:
	if id == "shop" and not shop.discount_used:  # 첫 상점은 상인이 재료 절반 (C-086)
		var half: Dictionary = {}
		var full: Dictionary = building_data(id).cost()
		for key: String in full:
			if int(full[key]) > 0:
				half[key] = ceili(int(full[key]) / 2.0)
		return half
	if id == "veil_tower" and rules.first_veil_free and not veil_freebie_used and count_built("veil_tower") == 0:
		return {}
	return building_data(id).cost()


## 그늘인가: 안개 제단이 있으면 영지 전체 · 성 둘레 N칸 · 검은 장막탑 반경 · 보라 늪 (C-018)
func in_shade(pos: Vector2) -> bool:
	if count_on("mist_altar") > 0 or map.in_swamp(pos):
		return true
	var castle: Rect2 = Rect2(map.castle_rect())
	var nearest: Vector2 = pos.clamp(castle.position, castle.end)
	if pos.distance_to(nearest) <= rules.castle_shade_radius:
		return true
	for b in buildings:
		if b.id == "veil_tower" and b.days_left == 0 and pos.distance_to(center_of(b)) <= building_data(b.id).aura_radius:
			return true
	return false


## 가장 가까운 그늘 가운데 (화살표용)
func nearest_shade(from: Vector2) -> Vector2:
	var best: Vector2 = castle_center()
	for b in buildings:
		if b.id == "veil_tower" and b.days_left == 0 and from.distance_to(center_of(b)) < from.distance_to(best):
			best = center_of(b)
	return best


## 낮에 minutes분이 지남: 그늘 밖에서 N분이 쌓일 때마다 1번 맞음 (그늘에 들면 처음부터). 맞은 횟수
func sun_step(minutes: int, pos: Vector2) -> int:
	if minutes <= 0:
		return 0
	if in_shade(pos):
		sun_carry = 0
		return 0
	sun_carry += minutes
	var hits: int = sun_carry / rules.lord_sun_every
	sun_carry %= rules.lord_sun_every
	return hits


## 06:00: 오늘 전투 사건을 정함 (하루 최대 1번). 굶주려 날뛰는 구울이 있으면 꼭, 아니면 확률로 후보 중 하나
func plan_battle_event(_lines: Array[String]) -> void:
	if battle_day == day:
		return
	battle_day = day
	battle_plan = {}
	var at: int = rng.randi_range(rules.battle_event_from, rules.battle_event_to)
	if book.ghouls.any(func(g: Dictionary) -> bool: return g.get("rampage", false)):
		battle_plan = {"kind": "rampage", "at": at}
		return
	if rng.randf() >= rules.battle_event_chance:
		return
	var kinds: Array[String] = battle_kinds_possible()
	if not kinds.is_empty():
		battle_plan = {"kind": kinds[rng.randi_range(0, kinds.size() - 1)], "at": at}


## 오늘 생길 수 있는 사건 (날뛰는 구울 빼고)
func battle_kinds_possible() -> Array[String]:
	var list: Array[String] = []
	if not castle.prisoners.is_empty():
		list.append("jailbreak")
	if stage >= rules.spy_stage and castle.rival_tension >= rules.spy_tension:
		list.append("spy")
	if not _wolf_farms().is_empty():
		list.append("wolves")
	return list


## 숲(F)이 N칸 안에 있는 완공된 농장
func _wolf_farms() -> Array[Dictionary]:
	var list: Array[Dictionary] = []
	for b in buildings:
		if b.id != "farm" or b.days_left > 0:
			continue
		var size: Vector2i = building_data(b.id).size
		var r: int = rules.wolves_forest_range
		var found: bool = false
		for y in range(b.pos.y - r, b.pos.y + size.y + r):
			for x in range(b.pos.x - r, b.pos.x + size.x + r):
				if ground(Vector2i(x, y)) == "F":
					found = true
					break
			if found:
				break
		if found:
			list.append(b)
	return list


## 매 분: 정한 시각이 되면 사건이 나타나고, 기한이 지나면 나쁜 결과
func _battle_tick(lines: Array[String]) -> void:
	if not battle_plan.is_empty() and minute >= int(battle_plan.at):
		var plan: Dictionary = battle_plan
		battle_plan = {}
		battle_event = _make_battle_event(String(plan.kind))
		if not battle_event.is_empty():
			lines.append("⚔ %s 영주님이 가셔야 합니다. (%s까지)" % [battle_event.text, _clock(int(battle_event.deadline))])
	if not battle_event.is_empty() and minute >= int(battle_event.deadline):
		lines.append_array(fail_battle_event())


func _clock(m: int) -> String:
	return clock_text(m)


## 06:00부터 센 분 → 「14:30」
static func clock_text(m: int) -> String:
	return "%02d:%02d" % [(360 + m) / 60 % 24, (360 + m) % 60]


## 나타난 사건: 자리 · 적 · 글
func start_battle_event(kind: String) -> Dictionary:
	battle_event = _make_battle_event(kind)
	return battle_event


func _make_battle_event(kind: String) -> Dictionary:
	var gate_cell: Vector2i = logistics.door(Logistics.CASTLE)
	var e: Dictionary = {"kind": kind, "deadline": minute + rules.battle_event_deadline, "level": battle_level(), "enemies": []}
	match kind:
		"rampage":
			var mad: Array = book.ghouls.filter(func(g: Dictionary) -> bool: return g.get("rampage", false))
			if mad.is_empty():
				return {}
			for i in mini(mad.size(), 2):
				e.enemies.append("starving_ghoul")
			e.cell = gate_cell + Vector2i(3, 2)
			e.text = "굶주린 구울 %s 날뛴다! (갈림길 옆)" % BattleTypes.josa(String(mad[0].name), "이", "가")
		"jailbreak":
			var breakers: Array = castle.prisoners.filter(func(q: Dictionary) -> bool: return String(q.get("artisan", "")) == "")  # 장인은 탈옥 안 함 (C-054)
			if breakers.is_empty():
				return {}
			var p: Dictionary = breakers[rng.randi_range(0, breakers.size() - 1)]
			e.prisoner = int(p.id)
			e.enemies.append(String(p.enemy))
			if not book.people.is_empty() and rng.randf() < rules.jailbreak_helper_chance:
				var helper: Dictionary = book.people[0]
				for q in book.people:
					if int(q.loyalty) < int(helper.loyalty):
						helper = q
				e.helper = int(helper.id)
				e.enemies.append("bandit")  # 도와준 영지민 (도적 수치)
			e.cell = gate_cell + Vector2i(-3, 2)
			e.text = "%s 감옥을 빠져나왔다!%s (갈림길 옆)" % [BattleTypes.josa(String(p.name), "이", "가"),
				" 영지민 %s 도왔다." % BattleTypes.josa(String(book.by_id(int(e.helper)).name), "이", "가") if e.has("helper") else ""]
		"spy":
			e.enemies = ["empire_scout", "bandit"]
			var spots: Array = buildings.filter(func(b: Dictionary) -> bool: return b.days_left == 0)
			var b: Dictionary = spots[rng.randi_range(0, spots.size() - 1)] if not spots.is_empty() else {}
			e.cell = logistics.door(b.uid) if not b.is_empty() else gate_cell + Vector2i(6, 6)
			e.text = "사냥꾼 첩자가 영지를 엿본다! (%s 옆)" % (building_data(b.id).display_name if not b.is_empty() else "성 밖")
		"wolves":
			var farms: Array[Dictionary] = _wolf_farms()
			if farms.is_empty():
				return {}
			var farm: Dictionary = farms[rng.randi_range(0, farms.size() - 1)]
			e.farm = int(farm.uid)
			for i in 2 + rng.randi_range(0, 1):
				e.enemies.append("wolf")
			e.cell = logistics.door(farm.uid)
			e.text = "늑대 떼가 농장을 덮친다! (농장 옆)"
		_:
			return {}
	e.cell = logistics.nearest_walkable(e.cell)
	e.cell = [e.cell.x, e.cell.y]
	return e


func battle_event_cell() -> Vector2i:
	if battle_event.is_empty():
		return Vector2i(-1, -1)
	return Vector2i(int(battle_event.cell[0]), int(battle_event.cell[1]))


## 적 레벨: 영지 단계 × N − 1 (1단계 1 · 2단계 3)
func battle_level() -> int:
	return maxi(stage * rules.battle_level_per_stage - 1, 1)


## 이김: 사건마다 좋은 결과 (전리품은 전투가 줌). 문장들
func win_battle_event() -> Array[String]:
	var lines: Array[String] = []
	var e: Dictionary = battle_event
	battle_event = {}
	match String(e.get("kind", "")):
		"rampage":
			for g in book.ghouls:
				if g.get("rampage", false):
					g.rampage = false
					g.hungry_days = 0
			add_scale(-rules.rampage_win_scale, "구울 진압")
			lines.append("날뛰던 구울을 눌러 앉혔다. 영지민들이 영주님을 다시 봤다. (저울 −%d)" % rules.rampage_win_scale)
		"jailbreak":
			lines.append("도망친 포로를 다시 감옥에 넣었다.")
			if e.has("helper"):
				var helper: Dictionary = book.by_id(int(e.helper))
				if not helper.is_empty():
					book.people.erase(helper)
					var text: String = castle.add_prisoner("bandit")
					if not castle.prisoners.is_empty() and text.contains("가뒀습니다"):
						castle.prisoners[-1].name = String(helper.name)
					lines.append("도운 영지민 %s 지하 감옥으로." % BattleTypes.josa(String(helper.name), "은", "는"))
		"spy":
			castle.intel += 1
			lines.append("첩자에게서 정보를 하나 캐냈다. (정보 %d)" % castle.intel)
		"wolves":
			lines.append("농장을 지켰다.")
	return lines


## 기한이 지남: 나쁜 결과. 문장들
func fail_battle_event() -> Array[String]:
	var lines: Array[String] = []
	var e: Dictionary = battle_event
	battle_event = {}
	match String(e.get("kind", "")):
		"rampage":
			var mad: Array = book.ghouls.filter(func(g: Dictionary) -> bool: return g.get("rampage", false))
			if not mad.is_empty() and not book.people.is_empty():
				add_scale(-rules.rampage_fail_scale, "날뛴 구울")
			for g in mad:
				g.rampage = false
			lines.append("아무도 구울을 말리지 않았다.")
		"jailbreak":
			for p in castle.prisoners:
				if int(p.id) == int(e.get("prisoner", -1)):
					castle.prisoners.erase(p)
					lines.append("%s 숲으로 도망쳤다. 라이벌 영주가 소문을 들었다. (긴장도 +%d)" % [BattleTypes.josa(String(p.name), "이", "가"), rules.jailbreak_fail_tension])
					break
			castle.rival_tension += rules.jailbreak_fail_tension
		"spy":
			raid_bonus_pct += rules.spy_fail_raid_pct
			lines.append("첩자가 영지를 다 보고 갔다. 다음 보복 공격이 +%d%% 매서워진다. (보복 공격은 구현 전)" % rules.spy_fail_raid_pct)
		"wolves":
			var farm: Dictionary = by_uid(int(e.get("farm", -1)))
			if not farm.is_empty():
				farm.wolf_day = day
			lines.append("늑대 떼가 농장을 헤집었다. 오늘 농장 산출 −%d%%." % roundi((1.0 - rules.wolves_fail_output) * 100))
	return lines


## JSON은 숫자를 float로: 사건의 숫자를 int로
static func _battle_ints(d: Dictionary) -> Dictionary:
	var out: Dictionary = d.duplicate(true)
	for key in ["at", "deadline", "level", "prisoner", "helper", "farm"]:
		if out.has(key):
			out[key] = int(out[key])
	if out.has("cell"):
		out["cell"] = [int(out.cell[0]), int(out.cell[1])]
	if out.has("enemies"):
		var list: Array = []
		for id in out.enemies:
			list.append(String(id))
		out["enemies"] = list
	return out


# ── 보라 늪 · 마녀의 집 (C-018) ────────────────────────
## 늪 칸은 짓기·개간이 안 되고(빈 땅이 아님) 영지민 길이 아님 (Logistics.SOLID). 영주만 진흙·오솔길·독버섯을 걸음 (Logistics.lord_walkable).

## 늪에 들어갈 수 있나 (3일 06:00부터)
func swamp_open() -> bool:
	return day >= rules.witch_open_day


## 늪 칸인가
func is_swamp_cell(pos: Vector2i) -> bool:
	return TerritoryMapData.SWAMP.contains(map.tile(pos))


## 영주가 마녀 창을 열 수 있는 자리인가: 문 앞이거나 집에서 2칸 안 (늪이 열렸을 때)
func near_witch(pos: Vector2i) -> bool:
	var door: Vector2i = map.witch_door()
	if door.x < 0 or not swamp_open():
		return false
	var r: Rect2i = map.witch_rect().grow(2)
	return pos == door or r.has_point(pos)


## 늪 냄새: 늪 경계 + N칸 안의 자리
func smells_swamp(pos: Vector2) -> bool:
	return map.swamp_radius > 0.0 and map.witch_rect().size != Vector2i.ZERO and pos.distance_to(map.swamp_center()) <= map.swamp_radius + rules.swamp_smell_range


## 감독 칸 「+」 목록 (C-065): 동료 id (display = id → 화면 이름, 이름순용). 능률순 = 맞는 건물 먼저 → 피로 낮은 순 → 이름순 (피로 · 이름 정렬은 ResidentBook.pick_list와 같게)
func supervise_list(b: Dictionary, sort: String = "power", display: Dictionary = {}) -> Array[String]:
	var fit_id: String = building_data(b.id).fit_job
	var ids: Array[String] = []
	for unit_id: String in companions:
		if unit_id != String(b.get("assigned", "")):
			ids.append(unit_id)
	var names: Dictionary = {}
	for unit_id in ids:
		names[unit_id] = String(display.get(unit_id, unit_id))
	ids.sort_custom(func(a: String, c: String) -> bool:
		var fa: int = int(companions[a].get("fatigue", 0))
		var fc: int = int(companions[c].get("fatigue", 0))
		var by_name: bool = String(names[a]) < String(names[c]) if names[a] != names[c] else a < c
		match sort:
			"name":
				return by_name
			"fatigue":
				if fa != fc:
					return fa < fc
		if (a == fit_id) != (c == fit_id):
			return a == fit_id
		if fa != fc:
			return fa < fc
		return by_name)
	return ids


## 이 동료가 지금 감독하는 건물 ({} = 없음)
func supervising(unit_id: String) -> Dictionary:
	for b in buildings:
		if String(b.get("assigned", "")) == unit_id:
			return b
	return {}


## 동료 · 감독 이름 (데이터가 없으면 id)
func companion_name(unit_id: String) -> String:
	var custom: String = String(companions.get(unit_id, {}).get("name", ""))
	if custom != "":
		return custom
	return Units.of(unit_id).display_name if Units.exists(unit_id) else unit_id


## 감독 피로 배율 (C-099 특성): 게으름 ×1.5 · 부지런함 ×0.8 · 철인 ×0.5
func _sup_fatigue_mult(unit_id: String) -> float:
	var mult: float = 1.0
	var traits: Array = sup_traits(unit_id)
	if traits.has("lazy"):
		mult *= rules.sup_lazy_fatigue
	if traits.has("diligent"):
		mult *= rules.sup_diligent_fatigue
	if traits.has("ironman"):
		mult *= rules.sup_ironman_fatigue
	return mult
