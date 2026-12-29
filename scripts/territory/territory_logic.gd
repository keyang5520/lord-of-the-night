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
static var BONUS_TEXT: Dictionary = GameText.dict("territory_logic", "BONUS_TEXT")

## 집사 지침 (day-events.md 1장): id → 이름. 낮 사건을 집사가 이 경향대로 판단
const DIRECTIVES: Dictionary = {"mercy": "자비롭게", "strict": "엄격하게", "practical": "실리 우선", "defense": "방어 우선"}
const TODO_PATH: String = "res://data/territory/todos.tres"
const DARK_FOREST: String = "어두운 숲이에요 (승급하면 열려요)"

var map: TerritoryMapData
var rules: TerritoryRules
## 영주 각성 단계 (RunState.awakening이 넣음): 하루 식사가 늘어남
var lord_awakening: int = 0
var day: int = 1
## 영지 단계 (1~3): 지을 수 있는 건물 (buildings.md 1장)
var stage: int = 1:
	set(value):
		stage = value
		if research != null:  # 연구 칸의 「영지 n단계」 조건 (C-201)
			research.stage = value
		ClearWork.open_land(self)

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
## 빈 시간 채우기 (C-031): 광장 축제 (C-068) · ♥ · 바람 · 눈빛 · 일기 · 서재
var life: VillageLife
## 낮 사건 셋 (C-309): 일 내기 · 줄어드는 빵 · 동료의 낮
var day_scenes: DayScenes
var blood: int = 0
## 의심 (residents.md 10장, C-020): 영지 하나의 값 0~100. 오르내리는 규칙은 SecretLogic
var suspicion: int = 0
## 공포 (안쪽 값, C-157, residents.md 10-2장): −100 (공포) ~ +100 (자애), 처음 0. 화면에는 부호를 뒤집어 보임 (FearText). 단계 · 효과는 SecretLogic.scale_stage() · rules.scale_stages.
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
## 18:00 해 질 녘 순서를 치른 날 (C-068: 영주 식사 · 정해진 일 · 광장 축제 · 횃불 켜짐). 하루에 한 번
var dusk_day: int = -1
var hunger_event: Dictionary = {}
var guide_done: Array[String] = []
## 과일 덤불 (지도 Y, C-020): 칸 "x,y" → 다시 열리는 날 (없으면 열려 있음)
var bush_ripe_day: Dictionary = {}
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
var todo_list: TodoList = null
## 칸 → 폐허 (ruin_at 캐시)
var ruin_cells: Dictionary = {}
## 대장간에서 만드는 것: [{id, grade, at 주문한 시각, worked · eff · volk 만드는 동안 센 것}] → 다 되면 finished_gear로 (SmithyWork.tick)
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
var day_report: Array[String] = []
## 화면 사건 기록에 아직 안 옮긴 문장 (바로 완공) · 방금 바로 완공된 건물 uid (화면이 안내 줄 · 빈 칸 깜빡임에 씀, 0 = 없음)
var events: Array[String] = []
var just_completed: int = 0
## 방금 완공된 집에 들어간 사람 한 줄 (C-078 「움막 완공: 토빈이 들어가 삽니다」, 화면이 안내 줄에 띄움)
var move_in_text: String = ""
var day_acc: Dictionary = {}
var day_got: Dictionary = {}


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
	logistics.put_item("grain", rules.start_grain)  # 마차에 실어 온 곡식 자루 (C-130: 식당을 지으면 바로 귀리죽)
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


## 짓기 목록 · 건설 창 · 설계도 뽑기에서 빠지는 건물인가: 게임에서 숨긴 건물 (C-305, rules.hidden_buildings) · 2막으로 미룬 건물 (act1_hidden_buildings)
static func build_hidden(id: String) -> bool:
	var r: TerritoryRules = load("res://data/territory/rules.tres")
	return r.hidden_buildings.has(id) or r.act1_hidden_buildings.has(id)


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
	if not ClearWork.ruin_at(self, pos).is_empty():
		return "X"
	return base_ground(pos)


## 건물·폐허를 빼고 본 땅 (철거해 빈 땅이 된 나무 · 돌 칸은 "."). 지도 그리기·길찾기용 (빠름)
func base_ground(pos: Vector2i) -> String:
	var ch: String = map.tile(pos)
	if (ch == "F" or ch == "R") and cleared.has(do_key(pos)):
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


func zone_bonus(b: Dictionary) -> float:
	return float((map.zone_at(b.pos).get("bonus", {}) as Dictionary).get(b.id, 0.0))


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
	return int(table[clampi(level, 1, (table as Array).size()) - 1]) if not table.is_empty() else 0


func guest_seats_of(b: Dictionary) -> int:
	return guest_seats(String(b.id), int(b.get("level", 1))) if not b.is_empty() else 0


## 업그레이드 공사 시간 (게임 분): upgrade()와 같은 식 (C-255)
func upgrade_minutes(b: Dictionary) -> float:
	return float(building_data(b.id).build_seconds) * float(rules.upgrade_time_mult.get(int(b.get("level", 1)) + 1, 1.5)) * edict_build_mult()


## 하루 음식 (인분, 대충): 사람마다 하루 포만감 약 −56 ÷ 한 끼 약 +25 = 2.2인분 · 동료도 같음 · 포로 1 (C-024)
func food_need() -> int:
	return ceili(food_need_exact())


func food_need_exact() -> float:
	var humans: int = companions.size()
	return book.people.size() * rules.food_per_head + humans * rules.food_per_companion + castle.prisoners.size() * rules.food_per_prisoner


## 건물 잠금 (C-148 열림 사슬, buildings.md 1장): "" 지을 수 있음 · 아니면 열리는 조건 한 줄 (「판자를 처음 만들면 열립니다」)
func build_lock(id: String) -> String:
	var bdata: BuildingData = building_data(id)
	if bdata != null and bdata.blueprint and not blueprints.has(id):
		return "설계도가 있어야 (밤에서)"
	return unlocks.lock_line(self, id)


## 명품 (C-054): 이 건물에 맞는 장인이 앉아 있으면 1, 아니면 0
func masterwork(b: Dictionary) -> float:
	if b.is_empty() or int(b.get("days_left", 0)) > 0:
		return 0.0
	return 1.0 if not book.master_of(b).is_empty() else 0.0


## 그 종류 건물 중 가장 큰 명품 값
func masterwork_of(id: String) -> float:
	var best: float = 0.0
	for b in buildings:
		if b.id == id:
			best = maxf(best, masterwork(b))
	return best


## 영지에 있는 장인 종류
func artisan_kinds() -> Array[String]:
	var list: Array[String] = []
	for p in book.people:
		if String(p.get("artisan", "")) != "":
			list.append(String(p.artisan))
	return list


## 방어선 (C-057): 영주 집 반경 rules.defense_radius (8칸) 안에 서 있는 멀쩡한 방어 시설 수 {gate, gate_lv}
const DEFENSE_IDS: Dictionary = {"castle_gate": "gate"}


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


func center_of(b: Dictionary) -> Vector2:
	return Vector2(b.pos) + Vector2(building_data(b.id).size) / 2.0


## 성 가운데 (지도의 C 칸들)
func castle_center() -> Vector2:
	if _castle_center.x < 0:
		var r: Rect2i = map.castle_rect()
		_castle_center = Vector2(r.position) + Vector2(r.size) / 2.0 if r.size != Vector2i.ZERO else Vector2(map.size()) / 2.0
	return _castle_center


## 영주 하루 식사 피: 영지 단계별 3 · 5 · 10 (C-050, resources.md 2-3)
## 각성한 만큼 더 마시는 피
func _awaken_meal() -> int:
	return lord_awakening * rules.meal_per_awaken


func lord_meal() -> int:
	var list: PackedInt32Array = rules.meal_lord_by_stage
	if has_edict("hungry_night"):  # 칙령 「굶주린 밤」: 저녁을 거름
		return 0
	return (list[clampi(stage - 1, 0, list.size() - 1)] if not list.is_empty() else rules.meal_lord) + _awaken_meal() + roundi(edict_set.value2("blood_pact"))  # 「핏빛 계약」의 대가


# ── 폐허 (day-play.md 9-1) ────────────────────────────

## 공사 현장 열기 (C-059 4장 · C-116): 놓을 때는 아무것도 안 묶음. 비용 전부를 need에 두고 (= 예비 현장),
## 창고에 다 모인 순간 (놓은 순서대로) 한꺼번에 차감 → 보통 현장. 주문 순서를 적음
func open_site(b: Dictionary, cost: Dictionary) -> void:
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


## 기다리는 예비 현장들에 아직 필요한 이 자원의 합 (자원 바 툴팁 「기다리는 현장에 필요 n」, C-116)
func pending_need_total(key: String) -> int:
	var n: int = 0
	for b in buildings:
		if is_pending_site(b):
			n += int((b.need as Dictionary).get(key, 0))
	return n


## 예비 현장 정산 (C-116): 놓은 순서대로 보며, 모자란 것 (need)이 창고에 다 있으면 한꺼번에 차감 → 보통 현장.
## 앞 현장이 기다리는 자원은 뒤 현장이 먼저 못 씀 (다른 자원만 쓰는 뒤 현장은 먼저 됨). quiet면 알림 없음 (놓자마자 된 경우)
var settling: bool = false
func settle_pending_sites(quiet: bool = false) -> void:
	if settling or buildings.is_empty() or logistics == null:
		return
	settling = true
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
	settling = false


## 이 자원이 비용으로 창고 상한보다 많이 필요한가 (놓을 때 경고, C-116). [자원, 비용, 상한] 목록
func over_capacity(cost: Dictionary) -> Array:
	var out: Array = []
	for key: String in cost:
		if Logistics.STORED.has(key):
			var cap: int = logistics.capacity(key)
			if cap >= 0 and int(cost[key]) > cap:
				out.append([key, int(cost[key]), cap])
	return out


## 성의 포탈 (C-335): 지을 수 없고 처음부터 서 있는 포탈. 부서진 채 시작해 (건물의 broken) 고치면 꺼진 포탈. gate_lit = 밤에 거점과 이어져 켜졌나 (RunState.sync_portal이 넣음)
var old_gate: bool = false
var gate_lit: bool = true


## 포탈을 세우고 (없을 때만) 켜짐을 맞춤. 정한 자리가 막혔으면 가까운 빈 자리
func set_old_gate(lit: bool) -> void:
	old_gate = true
	gate_lit = lit
	var b: Dictionary = gate_building()
	if not b.is_empty():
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
	open_site(b, rules.gate_repair_cost)
	return true


## 현장 창 「맨 위로」: 이 예비 현장을 맨 앞으로
func blueprint_first(uid: int) -> void:
	var b: Dictionary = by_uid(uid)
	if b.is_empty():
		return
	b.order = mini(ClearWork.lowest_order(self), int(b.get("order", 0))) - 1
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
		parts.append("%s %d / %d" % [Goods.title(key), int(got.get(key, 0)) + maxi(available(key), 0), int(b.cost[key])])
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
		day_report.append(line)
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
	day_report.append_array(lines)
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
			if Goods.NAMES.has(key):
				set(key, int(get(key)) + amount)
			elif Logistics.STORED.has(key):
				logistics.add(key, amount)
			else:
				items[key] = items.get(key, 0) + amount
	if amount > 0:
		settle_pending_sites()  # 재료 아이템이 비용이면 (C-116)


## 자원이나 재료 아이템을 얼마나 가졌나 (보관된 양)
func amount_of(key: String) -> int:
	if Goods.NAMES.has(key):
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
		if Goods.NAMES.has(key):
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


## 재료 이름 + 방향 글자 (C-169): 「빛바랜 경전 (남)」. 방향이 없는 자원은 이름만
func material_label(key: String) -> String:
	var dir: String = String(rules.material_dir.get(key, ""))
	return Goods.title(key) + (" (%s)" % dir if dir != "" else "")


## 비용 → "금화 10 · 나무 20 · 돌 10" (0은 뺌)
static func cost_text(cost: Dictionary) -> String:
	var parts: PackedStringArray = []
	for key: String in cost:
		if int(cost[key]) > 0:
			parts.append("%s %d" % [Goods.title(key), int(cost[key])])
	return " · ".join(parts) if not parts.is_empty() else "무료"


## 보상 묶음 → 보고용 문장 ("금화 +30, 피 주머니 +1")
func loot_text(loot: Dictionary) -> String:
	var parts: Array[String] = []
	for key: String in loot:
		parts.append("%s +%d" % [Goods.title(key), loot[key]])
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
			var b: Dictionary = Foremen.assigned_building(self, arg.get_slice(":", 0))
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
	if not ClearWork.clear_job_at(self, pos).is_empty():
		ClearWork.unmark_clear(self, pos)
		return "치우기 취소"
	return ClearWork.mark_clear(self, pos)


## 공사 줄 (C-153): 현장 (예비 현장 포함) + 치울 곳을 주문 순서대로. [{kind: "site" · "clear", b 또는 job, order}]
func work_queue() -> Array[Dictionary]:
	var list: Array[Dictionary] = []
	for b in build_queue(true):
		list.append({"kind": "site", "b": b, "order": int(b.get("order", 0))})
	for job in clear_jobs:
		list.append({"kind": "clear", "job": job, "order": int(job.order)})
	list.sort_custom(func(a: Dictionary, c: Dictionary) -> bool: return int(a.order) < int(c.order))
	return list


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
				return "빈 땅이 아님 (치우는 중)" if not ClearWork.clear_job_at(self, pos + Vector2i(x, y)).is_empty() else "빈 땅이 아님 (나무 · 돌 · 잔해는 먼저 치우기)"
			if ClearWork.road_kind(self, pos + Vector2i(x, y)) != "":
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
	open_site(buildings[-1], cost)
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
			if not ClearWork.ruin_at(self, c).is_empty() or g in ["F", "R"]:
				trees = true
			elif g != ".":
				wall = true
			elif ClearWork.road_kind(self, c) != "":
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
	var _size: Vector2i = building_data(b.id).size
	var old_door: Vector2i = logistics.door(uid)
	var stood: Array[Dictionary] = logistics.standing_at(uid)  # 옮기기 전에 그 건물 앞에 그려지던 사람 (C-244)
	b.pos = pos
	logistics.building_moved(uid, old_door, stood)
	return true


## 처음 짓는 중인 현장인가 (예비 현장 포함): 없애는 말이 「철거」가 아니라 「취소」. 부서져 고치는 건물 · 성의 포탈은 아님
func is_new_site(b: Dictionary) -> bool:
	return int(b.get("days_left", 0)) > 0 and String(b.get("damaged", "")) == "" and b.id != "portal"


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
			parts.append([bound(b), 1.0])  # 재료를 기다리는 중이면 낸 것이 없음
	for part: Array in parts:
		var cost: Dictionary = part[0]
		for key: String in cost:
			var amount: int = floori(int(cost[key]) * float(part[1]))
			if amount > 0:
				back[key] = int(back.get(key, 0)) + amount
	return back


func demolish(uid: int) -> bool:
	var b: Dictionary = by_uid(uid)
	if b.is_empty() or (old_gate and b.id == "portal"):  # 성의 포탈은 다시 지을 수 없어 철거도 안 됨 (C-335)
		return false
	var back: Dictionary = demolish_refund(b)
	var tag: String = "공사 취소 환불" if is_new_site(b) else "철거 환불"
	if b.id == "gallows" and fear_applied.has(uid):
		fear_applied.erase(uid)
		_on_gallows_removed()
	buildings.erase(b)  # 먼저 빼고 돌려줌: 돌려받은 것은 다른 예비 현장이 먼저 가져갈 수 있음 (C-081)
	for key: String in back:
		if key == "gold":
			wages.tag("other", tag)
		gain(key, int(back[key]))
	settle_pending_sites()  # 앞 예비 현장이 없어지면 뒤 현장이 될 수 있음 (C-116)
	logistics.dirty = true
	book.assign_jobs()
	return true


## 업그레이드만 취소: 건물은 원래 레벨로 그대로 일하고, 낸 비용은 짓기 취소처럼 전부 돌려받음. 돌려받은 것 (업그레이드 중이 아니면 {})
func cancel_upgrade(uid: int) -> Dictionary:
	var b: Dictionary = by_uid(uid)
	if b.is_empty() or not b.get("upgrading", false):
		return {}
	var back: Dictionary = bound(b)
	b.upgrading = false
	b.work_min = 0.0
	b.cost = {}
	b.erase("need")
	b.erase("build_min")
	for key: String in back:
		if key == "gold":
			wages.tag("other", "공사 취소 환불")
		gain(key, int(back[key]))
	settle_pending_sites()
	logistics.dirty = true
	book.assign_jobs()
	return back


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
	return moved


# ── 저울과 게임 연결 (C-160) ──────────────────────────

## 오늘 늦게까지 일하나: 공포의 길 (RulePath)
func works_late() -> bool:
	return RulePath.of(self) == "fear"


## 자애 쪽 「자발적 일손」 · 공사 거들기가 도나: 저울 +50↑
func volunteers_on() -> bool:
	return rule_scale >= rules.volunteer_scale


## 새벽 (advance_day): 굶주림 · 노숙 · 기분 평균 · 하루 이동 (0 쪽으로 2) → 보고 한 줄
func _scale_daily(report: Array[String]) -> void:
	if not book.people.is_empty():
		var starving: bool = book.people.any(func(p: Dictionary) -> bool: return hunger_stage(p) == 2)
		if starving:
			add_scale(-rules.scale_hungry_day, "굶주림")
		elif book.homeless().is_empty() and rule_scale >= 0:  # 무서운 영주에게는 배부른 것이 고마움이 안 됨
			add_scale(rules.scale_fed_day, "노숙 · 굶주림 없음")
		if book.average_mood() >= rules.scale_mood_at and rule_scale >= 0:
			add_scale(rules.scale_mood_day, "기분 좋은 마을")
	wages.daily_scale()  # 세율 (C-186): 무겁게 · 가볍게
	var drift: int = mini(rules.scale_drift, absi(rule_scale)) if rule_scale > 0 and secret.scale_stage() < 2 else 0  # 자애 · 공포에 들어서면 저절로 식지 않음 (선택으로만 바뀜)
	if drift > 0:
		add_scale(-drift, "하루")
	report.append(scale_line())
	scale_ledger.clear()
	scale_from = rule_scale


## 새벽 소식 저울 내역: "공포 −35 → −31 (자애) · 칭찬 −2 · 입을 막음 +5 · 하루 +1" (보이는 부호, FearText)
func scale_line() -> String:
	var parts: PackedStringArray = []
	var total: int = 0
	for key: String in scale_ledger:
		total += int(scale_ledger[key])
		if int(scale_ledger[key]) != 0:
			parts.append("%s %s" % [key, FearText.num(int(scale_ledger[key]))])
	return FearText.LINE_HEAD + "%s → %s (%s)%s" % [FearText.num(rule_scale - total), FearText.num(rule_scale), secret.scale_name(), " · " + " · ".join(parts) if not parts.is_empty() else ""]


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


# ── 대장간 (equipment.md 6장, buildings.md 7-2) ───────

## 마석 등불 (C-112 ⑦, items.md): 연금 공방에서 마석 1 + 연금 기름 1 → 아이템 (밤 가방으로). 못 만드는 이유 ("" = 됨)
const LANTERN_COST: Dictionary = {"mana_stone": 1, "alch_oil": 1}


## 건물 효율 (territory.md 4장): 100% + 감독 ★ 보너스 (◎ 맞는 건물 · 다른 건물) + 레벨당 2% + 특성, × 피로 (C-099)
func efficiency(b: Dictionary) -> float:
	if not is_on(b):
		return 0.0
	if building_data(b.id).slots_owner > 0 and not has_owner(b):  # 주인 건물은 주인이 없으면 멈춤 (residents.md 7-1)
		return 0.0
	return _efficiency_raw(b)


func _efficiency_raw(b: Dictionary) -> float:
	var base: float = 1.0 + zone_bonus(b) + minf(float(secret.scale_effect("eff", 0.0)), 0.0)  # 통치 저울: 얼어붙은 마을 −10% (C-157). 공포의 길 +10%는 「겁먹음」 영지민만 (C-158, ResidentBook.efficiency)
	if b.id == "smithy":
		base += edict_value("forge_ember") / 100.0  # 칙령 「대장간 불씨」
	if b.id == "farm" and count_on("mist_altar") > 0:
		base += rules.mist_farm  # 안개 제단 (C-011)
	base += day_scenes.speed_bonus(int(b.uid))  # 동료의 낮 (C-309)
	base += Foremen.two_buildings_bonus(self, b)  # 맞닿은 건물의 「두 건물」 감독 (C-099)
	var unit_id: String = b.assigned
	if unit_id == "" or not Foremen.sup_working(self, unit_id):
		return base
	return base + Foremen.sup_bonus(self, unit_id, b)


# ── 도로 (C-040) ──────────────────────────────────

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
## 공포의 길은 근무 시간 + 2시간 (엄격의 1시간 일찍은 안 받음, 최대 근무 시간까지)
func _work_end_base() -> int:
	if works_late():
		return mini(work_hours * 60 + rules.late_shift_minutes, rules.work_hours_max * 60)
	var shift: int = int(secret.scale_effect("work_end", 0)) if secret != null else 0
	return maxi(work_hours * 60 + shift, rules.work_hours_min * 60)


## 하루의 끝 (06:00부터 분): 다음 날 06:00 = 1440 (C-068: 영주가 나가지 않으면 영지 시계가 새벽까지 흐름)
const NIGHT_END: int = 1440


## 낮에 이만큼 (분) 일하면 다음 날 받는 기분 (0 = 그대로)
func long_work_mood(minutes: int) -> int:
	var worst: int = 0
	for hours: int in rules.long_work_mood:
		if minutes > hours * 60:
			worst = mini(worst, int(rules.long_work_mood[hours]))
	return worst


## 「16시간」 · 「12시간 30분」
static func work_length_text(minutes: int) -> String:
	return "%d시간" % (minutes / 60) + (" %d분" % (minutes % 60) if minutes % 60 > 0 else "")


## 근무 시간 바꾸기 (C-039, 오늘부터 바로): 2~20시간, 이미 지난 시각보다 짧게는 못 줄임. 바뀌었으면 true
func set_work_hours(h: int) -> bool:
	if not can_work_hours(h):
		return false
	work_hours = h
	evening_day = -1  # 늘려서 다시 일하면 그날 퇴근을 한 번 더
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


## 사혈 피 배율: 칙령 「헌금함」
func edict_donation_mult() -> float:
	return 1.0 + edict_value("tithe_box") / 100.0


## 생산 배율 (피 빼고): 번영 2장 · 밤샘 공방 · 길드 헌장 (★3 영지민마다) · 황금 장부 (금화 100마다)
func edict_production_mult() -> float:
	var pct: float = edict_value("night_workshop")
	if edict_tag_level("prosperity") >= EdictSet.HABIT:
		pct += rules.edict_prosperity2_pct * 100.0
	pct += edict_value("guild_charter") * mini(book.skilled_count(), roundi(edict_set.value2("guild_charter")))
	pct += edict_value("golden_ledger") * mini(floori(gold / float(rules.edict_gold_step)), roundi(edict_set.value2("golden_ledger")))
	return 1.0 + pct / 100.0


## 새벽마다 칙령이 하는 일 (칭호까지)
func _edicts_new_day(report: Array[String]) -> void:
	if has_edict("iron_curfew") and not curfew_scaled:  # 처음 건 새벽 한 번 (떼었다 걸어도 다시 안 움직임)
		curfew_scaled = true
		add_scale(-roundi(edict_set.value2("iron_curfew")), "철의 통금")
	if has_edict("willing_tribute"):  # 자진 헌납
		var twice: int = 1
		var coins: int = roundi(edict_value("willing_tribute")) * twice
		gold += coins
		blood = mini(blood + edict_blood(rules.edict_tribute_blood * twice), maxi(blood_cap(), blood))
		add_scale(-roundi(edict_set.value2("willing_tribute")), "자진 헌납")
		report.append("자진 헌납: 문 앞에 금화 %d과 작은 병이 놓여 있었습니다. 병은 아직 따뜻했습니다. (금화 +%d · 피 +%d)" % [coins, coins, rules.edict_tribute_blood * twice])
	if has_edict("bonfire_festival"):  # 광장 축제
		_edict_mood("edict_festival", "광장 축제", roundi(edict_value("bonfire_festival")))
		add_scale(roundi(edict_set.value2("bonfire_festival")), "광장 축제")
	if has_edict("blood_feast") and blood >= rules.edict_feast_blood:
		_edict_mood("edict_feast", "피의 연회", roundi(edict_set.value2("blood_feast")))
	if has_edict("night_workshop"):
		for p: Dictionary in book.people:
			p.fatigue = mini(int(p.fatigue) + roundi(edict_set.value2("night_workshop")), 100)
	if has_edict("outside_dawn"):
		secret.add(roundi(edict_set.value2("outside_dawn")), "칙령")
		report.append("관 밖의 새벽: 밤늦게 돌아다니는 영주를 본 사람이 있습니다. (의심 +%d)" % roundi(edict_set.value2("outside_dawn")))
	if edict_tag_level("shadow") >= EdictSet.TITLE:
		secret.add(-rules.edict_shadow3_suspicion, "보이지 않는 영주")
	if edict_tag_level("dominion") >= EdictSet.TITLE:
		add_scale(-rules.edict_title_scale, "절대 군주")
	if edict_tag_level("prosperity") >= EdictSet.TITLE:
		add_scale(rules.edict_title_scale, "황금 시대")
		for b in buildings:
			if is_build_site(b):
				b.work_min = build_minutes(b)
				report.append("황금 시대: %s 공사를 새벽에 끝냈습니다." % building_data(b.id).display_name)
				break


func _edict_mood(key: String, title: String, amount: int) -> void:
	for p: Dictionary in book.people:
		book.add_memory_text(p, key, title, amount, 1)


func advance_day() -> Array[String]:
	dusk_day = day  # 해 질 녘 순서를 안 치렀으면 (영주 없음 · 테스트) 그냥 지나감
	night_sites.clear()
	for site: Dictionary in build_queue():
		night_sites.append(int(site.uid))
	var rest: Array[String] = work_until(maxi(minute, sleep_minute()))  # 남은 근무 · 광장 축제 (22:00 해산)까지 빨리 감기 (C-068)
	_close_roof_wish()
	_close_life()
	bed_minute = sleep_minute()
	late_crew = _late_crew()
	_close_work_day()
	var report: Array[String] = day_report.duplicate()
	report.append_array(castle.take_lines())  # 낮 도중 새벽 창(알현·감옥·장터)에서 생긴 문장
	day_report.clear()
	castle.lines.append_array(rest.filter(func(l: String) -> bool: return l.ends_with(GateLogic.LEFT_TEXT)))  # 영주가 없는 저녁에 떠난 지원자 (C-296): 새벽 사건 기록에
	# 3. 음식 (C-024): 배고프면 알아서 먹음 (낮 시계가 이미) → 끼니를 거른 사람이 있었나 · 혈액량 · 건강. 포로는 남은 가장 싼 음식 1인분씩, 동료는 하루 2인분
	var fed: bool = kitchen.missed == 0
	hunger_days = 0 if fed else hunger_days + 1
	var humans: int = companions.size()
	kitchen.take_cheapest(roundi(humans * rules.food_per_companion))
	var prisoners_fed: bool = kitchen.take_cheapest(castle.prisoners.size()) >= castle.prisoners.size()
	report.append(kitchen.day_line())
	book.daily_needs(fed)
	castle.daily(prisoners_fed, report)
	if count_on("blood_chapel") > 0:
		_chapel_mass(report)
	# 4. 영지민: 다툼·떠남·쓰러짐. 새 사람은 늘 아침 갈림길 면접으로 (C-020 ⑥: 예전 매일 이주민 +2는 없앰)
	book.end_of_day(report)
	book.remember_long_work()  # 지난 기억을 줄인 뒤 (하루 동안)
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
	report.append("영지민 %d명 · 행복 %d · %s (%s)" % [residents, happiness, FearText.gauge(rule_scale), secret.scale_name()])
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
	_rest_companions(report)
	finish_orders(report, true)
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


## 동료 피로 (C-052)와 감독 특성 기분 (C-099)
func _rest_companions(report: Array[String]) -> void:
	# 6. 피로
	# 관리인 (C-052 · C-328): 감독 하루 +15 · 쉬면 숙소 침대 −60, 침대가 없어 다른 건물에서 자면 −30
	var sleeps: Dictionary = Foremen.sleep_places(self)  # 도는 중에 감독이 풀려도 안 바뀌게 먼저 한 번
	for unit_id: String in companions:
		var info: Dictionary = companions[unit_id]
		var change: int = roundi(rules.fatigue_work * _sup_fatigue_mult(unit_id))
		var at: Dictionary = Foremen.assigned_building(self, unit_id)
		if not at.is_empty() and int(at.days_left) == 0 and Foremen.sup_working(self, unit_id):  # 감독 경험 (C-099): 감독한 날마다 +50, 레벨 × 150
			info.exp = int(info.get("exp", 0)) + rules.sup_exp_per_day
			while int(info.exp) >= int(info.get("level", 1)) * rules.sup_exp_per_level:
				info.exp = int(info.exp) - int(info.get("level", 1)) * rules.sup_exp_per_level
				info.level = int(info.get("level", 1)) + 1
				report.append("%s: 감독 레벨 %d (효율 +%d%%)" % [Foremen.companion_name(self, unit_id), int(info.level), roundi(rules.eff_per_level * 100 * (int(info.level) - 1))])
		if Foremen.sup_traits(self, unit_id).has("greedy"):  # 욕심쟁이: 하루 금화 −5
			gold = maxi(gold - rules.sup_greedy_gold, 0)
		if at.is_empty():
			change = rules.fatigue_lodging if bool((sleeps.get(unit_id, {}) as Dictionary).get("bed", false)) else rules.fatigue_floor
		info.fatigue = clampi(info.get("fatigue", 0) + change, 0, 100)
		if info.fatigue >= rules.fatigue_no_work and not Foremen.assigned_building(self, unit_id).is_empty():  # 쓰러지기 직전: 감독 못 함 → 숙소로 (C-052)
			Foremen.unassign(self, unit_id)
			report.append("%s: 너무 지쳐 감독을 그만두고 쉬러 갔습니다. (피로 %d)" % [Foremen.companion_name(self, unit_id), info.fatigue])
	# 감독 특성 기분 (C-099): 친절함 = 그 건물 일꾼 +2 · 카리스마 = 영지 전체 +3 (하루)
	for b: Dictionary in buildings:
		if Foremen.sup_trait_on(self, b, "kind"):
			for p: Dictionary in book.seated(int(b.uid)):
				book.add_memory_text(p, "sup_kind", "친절한 감독", rules.sup_kind_mood, 1)
		if Foremen.sup_trait_on(self, b, "charisma"):
			for p: Dictionary in book.people:
				book.add_memory_text(p, "sup_charisma", "감독의 카리스마", rules.sup_charisma_mood, 1)


## 대장간 주문 완성 (주문마다 대성공: 한 등급 위 「명품」)
## dawn = 하루가 닫힘 (남은 것도 모두 완성) · 아니면 시간이 다 된 것만
func finish_orders(report: Array[String], dawn: bool) -> void:
	# 6-1. 대장간 주문 완성 (주문마다 대성공: 한 등급 위 "명품")
	var waiting: Array[Dictionary] = []
	for order in orders:
		if not dawn and minute < SmithyWork.order_due(order):
			waiting.append(order)
			continue
		if not (order.get("need", {}) as Dictionary).is_empty():  # 재료가 아직 대장간에 다 안 옴 → 내일
			waiting.append(order)
			continue
		if String(order.id) == "tool":  # 도구 (C-052)
			items["tool"] = int(items.get("tool", 0)) + 1
			report.append("대장간: 도구 1개 완성 (채집 +%d%%, 지금 %d개)" % [roundi(rules.tool_gather_bonus * 100), int(items.tool)])
			continue
		var own: ExclusiveData = ExclusiveData.of(String(order.id))
		if own != null:  # 동료 전용 아이템: run_state가 주인에게 끼움
			finished_gear.append({"id": own.id, "grade": 0, "label": ""})
			report.append("대장간: %s의 「%s」 완성. 세바스: 「%s」" % [own.owner_name, own.display_name, own.sebas])
			continue
		var grade: int = SmithyWork.order_grade(self, order)
		var label: String = ""
		if rng.randf() < SmithyWork.order_efficiency(self, order) * rules.critical_per_efficiency and grade < BattleTypes.Grade.RARE:
			grade += 1
			label = "명품"
			report.append("대성공! 볼크가 오늘은 망치를 사랑스럽게 내려쳤습니다. (명품)")
		finished_gear.append({"id": order.id, "grade": grade, "label": label})
		var data: EquipmentData = load("res://data/equipment/%s.tres" % order.id)
		report.append("대장간: %s%s 완성" % ["명품 " if label != "" else "", data.display_name])
	orders = waiting


## 지금 가진 자원 + 재료 아이템 (자원 바 증감용)
func amounts() -> Dictionary:
	var d: Dictionary = {"blood": blood, "gold": gold, "wood": wood, "stone": stone, "steel": steel, "ore": ore, "food": food, "plank": plank, "brick": brick}
	for key: String in items:
		d[key] = int(items[key])
	return d


## 영지민 시계를 m분(06:00부터)까지 1분씩 돌림. 근무가 끝나는 시각까지는 일 (한 시간이 찰 때마다 징세소·피로도),
## 그 뒤 다음 날 06:00까지는 저녁 · 밤 (C-068: 영지민은 잠, 광장 축제 · 고백만). 생긴 문장
func work_until(m: int) -> Array[String]:
	var lines: Array[String] = []
	if not day_started and hour == 0 and minute == 0:
		lines.append_array(start_day())
	if wages.pending:  # 결산 창 없이 시계가 감 (C-186): 낼 수 있으면 내고 모자라면 외상
		var settled: Array[String] = wages.auto_settle()
		lines.append_array(settled)
		day_report.append_array(settled)
	var want: int = mini(m, NIGHT_END)
	m = mini(m, work_end())
	while minute < m:
		logistics.tick()
		minute += 1
		research.sync(self)  # 지하 연구 (C-154): 영지 시계 그대로
		if not orders.is_empty():
			var forged: Array[String] = SmithyWork.tick(self)
			lines.append_array(forged)
			day_report.append_array(forged)
		if not logistics.lines.is_empty():
			lines.append_array(logistics.lines)
			day_report.append_array(logistics.lines)
			logistics.lines.clear()
		if minute % 60 == 0:
			lines.append_array(_end_hour())
			var judged: Array[String] = secret.run_trial()  # 18:00 마녀 재판 (C-057)
			lines.append_array(judged)
			day_report.append_array(judged)
			if minute == rules.strike_minute:  # 07:00 태업 (C-186)
				var stopped: String = wages.strike_check()
				if stopped != "":
					lines.append(stopped)
					day_report.append(stopped)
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
			day_report.append_array(life_lines)
	if minute >= work_end():  # 근무 끝에 딱 멈춰도 (18:00 = 근무 12시간 · 즉시 취침) 퇴근은 그 순간 (버그 2026-12-15)
		lines.append_array(_evening_until(want))
	return lines


## 퇴근 (logistics.end_day)을 부른 날 (하루 한 번, 저장함 C-242: 저녁에 불러온 뒤 다시 부르면 퇴근길 손님이 집으로 돌아섬)
var evening_day: int = -1


## 근무가 끝난 뒤 ~ 다음 날 06:00 (C-068): 영지민은 집에서 잠 (광장 축제 날은 22:00까지 광장). 10분마다 축제 · 고백만
func _evening_until(m: int) -> Array[String]:
	var lines: Array[String] = []
	if evening_day != day:  # 하루 한 번: 일하던 사람은 집으로 걸어감 (C-078)
		evening_day = day
		logistics.end_day()
		if minute <= work_end():  # 저녁 늦게 불러온 저장에서는 다시 안 감
			logistics.start_visits(EveningVisits.visit_plan(self))  # 퇴근길: 치료소 · 병원 · 선술집에 걸어가 자리에 앉음 (C-213)
	while minute < m:
		logistics.walk_tick()
		minute += 1
		research.sync(self)
		if not orders.is_empty():
			var forged: Array[String] = SmithyWork.tick(self)
			lines.append_array(forged)
			day_report.append_array(forged)
		if minute % 10 == 0:
			var life_lines: Array[String] = []
			life.tick(life_lines)
			shop.market.lapse(life_lines)
			lines.append_array(life_lines)
			day_report.append_array(life_lines)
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
	day_report.append_array(lines)
	return lines


## 영지민을 재움 (근무가 끝남, C-039): 하루 한 번 일 (대성공·사혈 …) + 건물 보고 줄
func _close_work_day() -> void:
	var lines: Array[String] = []
	EveningVisits.evening_visits(self, lines)  # 목욕탕 · 선술집 (사혈보다 먼저)
	EveningVisits.checkups(self, lines)  # 치료소 사혈 (병원 사혈보다 먼저, C-069)
	for b in buildings:
		var eff: float = efficiency(b)
		if eff <= 0.0:
			continue
		var crit: bool = rng.randf() < eff * rules.critical_per_efficiency + (rules.sup_careful_crit if Foremen.sup_trait_on(self, b, "careful") else 0.0) + (rules.volunteer_crit if volunteers_on() else 0.0)  # 꼼꼼함 +5%p (C-099) · 자발적 일손 +5%p (C-160)
		_produce(b, eff, "day", crit, lines, 0.0, true)
	if works_late():  # 공포의 길: 오늘 일한 사람 피로 하루 +6 더
		for p: Dictionary in book.people:
			if String(p.job) != "idle" and book.works_in(p, "day"):
				p.fatigue = clampi(int(p.fatigue) + rules.late_shift_fatigue, 0, 100)
	logistics.end_day()
	day_report.append_array(lines)


## 낮 시작 (06:00, 하루 한 번): 지난밤 근무·새벽 사건 문장, 집·일자리, 근무 시작, 아침 자원 기록, 다시 자란 숲·바위.
## 영지 화면이 들어오자마자 부름 (06:00). 안 불렀으면 첫 work_hour가 부름. 이미 했으면 빈 배열
func start_day() -> Array[String]:
	var lines: Array[String] = []
	if day_started or hour > 0 or minute > 0:
		return lines
	day_started = true
	day_acc.clear()
	day_got.clear()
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
	day_acc.clear()
	day_got.clear()
	# 새벽에 있었던 일 (알현·감옥·장날·서약 결과)
	lines.append_array(castle.take_lines())
	lines.append_array(gate.leave_tick())  # 근무가 끝난 뒤 다 기다린 지원자 (C-296)
	var came: String = gate.morning_plan()  # 새 이야기: 정해진 수가 아침에 (C-308)
	if came != "":
		lines.append(came)
	secret.shut_in(lines)
	secret.cook_talk(lines)
	_refill_village(lines)
	secret.morning(lines)  # 3일 아침 30명 칭찬 · 오늘 의심 사건 (C-020 ⑧ ⑩)
	_pay_upkeep(lines)
	wages.start_day()  # 어제 장부를 닫고 오늘 급료 (C-186): 결산 창이 settle을 부름
	if wages.first_pay_line() != "":  # 처음 모두에게 품삯이 나가는 날 (C-317)
		lines.append(wages.first_pay_line())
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
	var acc: float = float(day_acc.get(key, 0.5)) + amount
	var n: int = floori(acc + 0.000001)  # 1/16씩 나눠 더한 소수 오차
	day_acc[key] = acc - n
	if n > 0:
		if res == "gold":
			wages.tag("tax", "장부소")
		gain(res, n)
		day_got[key] = int(day_got.get(key, 0)) + n
	return n
static func do_key(pos: Vector2i) -> String:
	return "%d,%d" % [pos.x, pos.y]


## 영주 집 가까운 빈 자리 (size 칸이 모두 빈 땅). 처음엔 want, 없으면 가까운 순. 못 찾으면 (-1, -1)
func _free_spot(want: Vector2i, size: Vector2i) -> Vector2i:
	var fits: Callable = func(pos: Vector2i) -> bool:
		for y in size.y:
			for x in size.x:
				if ground(pos + Vector2i(x, y)) != "." or ClearWork.is_road(self, pos + Vector2i(x, y)):
					return false
		return true
	for r in range(0, 20):
		for y in range(want.y - r, want.y + r + 1):
			for x in range(want.x - r, want.x + r + 1):
				if maxi(absi(x - want.x), absi(y - want.y)) == r and fits.call(Vector2i(x, y)):
					return Vector2i(x, y)
	return Vector2i(-1, -1)


# ── 저장 ──────────────────────────────────────────────

func to_dict() -> Dictionary:
	return TerritorySave.write(self)


static func from_dict(p_map: TerritoryMapData, p_rules: TerritoryRules, d: Dictionary) -> TerritoryLogic:
	return TerritorySave.read(p_map, p_rules, d)


## 하루 산출 예상 (건물 창 산출 한 줄, C-006 3장): {자원: 하루 양}. 산출이 있는 건물이 아니면 {} (사혈은 영지민 수에 따라 빠짐).
## 채집 · 식량 칸 건물(벌목장·채석장·사냥막·농장)은 앉은 영지민마다 16시간 (06:00~22:00) ÷ 작업 1번 × 개인 효율 (걷는 시간 빼기 전, C-009)
## with_tool = 도구 +50%까지 · with_star = 솜씨 ★ 속도까지 (둘 다 건물 창의 「하루 약 n개」, C-341). 납품 계약 수량은 둘 다 빼고 셈
func daily_yield(b: Dictionary, with_tool: bool = false, with_star: bool = false) -> Dictionary:
	if b.days_left > 0:
		return {}
	var res: String = logistics.produce_res(b)
	if res != "":
		var total: float = 0.0
		var skill: String = String(ResidentBook.SKILL_FOR.get(b.id, ""))
		for p in book.seated(b.uid, "day"):
			var star: float = book.star_speed(p, skill, b) if with_star else 1.0
			total += float(work_end()) / logistics.produce_minutes(b) * book.efficiency(p) * star * (1.0 + rules.tool_gather_bonus if with_tool and SmithyWork.has_tool(self, p) else 1.0)
		for h in lodge_crew(int(b.uid)):  # 사냥막 (C-195)
			total += float(work_end()) / logistics.produce_minutes(b) * hunter_speed(h)
		return {res: total}
	var eff: float = efficiency(b) * _level_mult(b)
	return _rate(b, eff, book.labor_mult(b.uid, "day"))


## 오늘 낮에 이 건물에서 받은 양 (채집 · 식량 칸 건물은 만든 개수)
func got_today(b: Dictionary, res: String) -> int:
	return int(day_got.get("b:%d:day:%s" % [b.uid, res], 0))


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
			total = float(book.people.filter(func(p: Dictionary) -> bool: return String(p.job) != "idle").size() * rules.office_gold_per_worker)  # C-308: 걷는 것이 아니라 일한 사람들이 만든 것을 판 돈
			var star: float = 1.0  # 세금 일 영지민의 솜씨 「지능」 ★ (★1 ×1 · ★2 ×1.5 …, 2026-12-09)
			for p in book.seated(b.uid, "day"):
				star = maxf(star, book.star_speed(p, "int"))
			var finch: float = 1.0 + rules.supervise_tax if Foremen.special(self, b, "tax_officer") else 1.0  # 핀치 감독: 세금 +50% (C-052)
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
			if lodge_crew(int(b.uid)).is_empty() and int(day_got.get(key + res, 0)) == 0:
				report.append("%s: 일하는 동료가 없어 비어 있습니다. (동료 창에서 낮 일을 「사냥막 일」로)" % name)
				return
		elif book.seated(b.uid, phase).is_empty():
			if phase == "day" and book.seated(b.uid, "night").is_empty():
				report.append("%s: 칸에 앉은 영지민이 없어 멈춰 있습니다. (%s 눌러 빈 칸 「+」)" % [name, BattleTypes.josa(name, "을", "를")])
			return
		var parts: Array[String] = []
		for r: String in [res, "hide"]:
			if int(day_got.get(key + r, 0)) > 0 and not (r == res and parts.size() > 0):
				parts.append("%s +%d" % [Goods.title(r), int(day_got[key + r])])
		var stop: String = logistics.stop_reason(b)
		var rest: String = " (주문 끝 · 만들 수를 정하면 다시)"
		if logistics.is_keep(b):  # C-303
			rest = " (다 채워 쉼)" if logistics.keep_of(res) > 0 else " (채울 수가 0이라 쉼)"
		report.append("%s%s: %s%s" % [tag, name, ", ".join(parts) if not parts.is_empty() else "%s +0" % Goods.title(res),
			{"full": " (창고가 가득 차 쉼)", "input": " (원료가 없어 쉼)", "held": " (공사에 쓸 원료를 남겨 둠)", "order": rest}.get(stop, "")])
		if crit and phase == "day":
			_produce_crit(b, report)
		return
	match b.id:
		"tax_office":
			_accrue(key + "gold", "gold", _rate(b, eff, labor).gold * share)
			if final:
				report.append("%s장부소: 금화 +%d" % [tag, int(day_got.get(key + "gold", 0))])
				if crit:
					wages.tag("tax", "묵은 외상값")
					gold += 50
					report.append("대성공! 묵은 외상값을 받아 냈습니다 (금화 +50)")
		"hospital":  # C-022: 사혈은 병원에서 (예전 혈창고)
			if phase == "night" or not final:
				return  # 사혈은 하루 한 번 (낮이 끝날 때)
			# 사혈 자리 5명 × 효율, 영지민 한 명씩 (residents.md 5장)
			var result: Dictionary = book.donate(EveningVisits.donation_quota(self, eff))
			_donation_scale(int(result.count))
			var before: int = blood
			var osric: bool = Foremen.special(self, b, "alchemist")  # 오스릭 감독: 사혈 피 +20% · 하급 회복약 1 (C-052)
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
		var acc: float = float(day_acc.get(key + "acc", 0.5)) + units
		var n: int = floori(acc)
		day_acc[key + "acc"] = acc - n
		for i in n:
			if logistics.stop_reason(b) != "":
				break
			logistics.use_input(b)
			logistics.produce_one(b, "night")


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
		report.append("교수대가 섰습니다. 영지민들이 갑자기 예의 바르게 굽니다. (%s)" % FearText.gauge(-rules.scale_gallows))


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
			if ClearWork.add_clear_work(self, job, use_c):
				cleared_n += 1
	if cleared_n > 0:
		lines.append("밤 근무: 치울 곳 %d곳을 치웠습니다" % cleared_n)
	_night_working = false
	lines.append_array(_night_site_lines())
	for p in book.people:
		if book.works_in(p, "night"):
			book.write_log(p, "night_shift")
	var slept: Dictionary = book.night_sleep(bed_minute)
	if not (slept.rough as Array).is_empty():
		lines.append("잘 곳이 없어 %s명이 바닥에서 잤습니다. (기분 %d · 피로가 덜 풀림)" % [(slept.rough as Array).size(), rules.mood_values.slept_rough])
	if not (slept.down as Array).is_empty():
		lines.append("밤새 일한 %s 쓰러져 잠들었습니다. 오늘 오전엔 일을 못 합니다." % BattleTypes.josa(", ".join(slept.down), "이", "가"))
	bed_minute = work_end()
	return lines


## 밤 근무 건축공이 밤새 하는 공사 분 (C-153): 사람마다 rules.night_build_minutes × 건축 ★ 배율 (구울은 ★1)
func night_build_budget() -> float:
	var total: float = 0.0
	for p: Dictionary in book.builders("night"):
		total += float(rules.night_build_minutes) * book.star_speed(p, "build")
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
			use = minf(left, build_minutes(item.b) - float((item.b as Dictionary).get("work_min", 0.0)))
			add_build_work(item.b, use)
		else:
			use = minf(left, float(item.job.min) - float(item.job.work_min))
			ClearWork.add_clear_work(self, item.job, use)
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


## 노는 영지민 (C-052): 일할 수 있는데 칸이 없음
func idle_people() -> Array[Dictionary]:
	return book.people.filter(func(p: Dictionary) -> bool: return book.idle_reason(p) in ["none", "no_seat"])


# ── 뱀파이어 건물 (buildings.md 2-4, C-011) ───────────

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


## 이 건물의 하루 피 유지비 (혈족 회랑은 혈족 1명당 더)
func upkeep_of(b: Dictionary) -> int:
	var data: BuildingData = building_data(b.id)
	return data.upkeep_blood


## 06:00 피 유지비: 지은 순서대로 내고, 모자라면 그 건물은 오늘 하루 꺼짐 (효과 없음)
## 새벽 (2일부터): 마을에 사람이 하나도 안 남았으면 세바스가 둘을 주워 옴 (사흘에 한 번). 막다른 판이 안 되게
func _refill_village(lines: Array[String]) -> void:
	if day < 2 or not book.people.is_empty() or day - last_refill < 3:
		return
	last_refill = day
	book.add_new(2, "migrant")
	gain("grain", rules.refill_grain)
	gain("wood", rules.refill_wood)
	lines.append("세바스: 「갈 데가 없다는 사람 둘을 큰길에서 주워 왔습니다. 저희도 그렇다고 했더니 웃더군요. 웃음소리가 오랜만입니다.」 (영지민 +2 · 곡식 %d · 나무 %d)" % [rules.refill_grain, rules.refill_wood])


var last_refill: int = -9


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


## 밤의 미사 (핏빛 예배당): 영지민 2명이 숭배자로, 공포가 충성으로 = 통치 저울 +5 (C-157), 아벨 충성 −5
func _chapel_mass(report: Array[String]) -> void:
	var names: Array[String] = book.chapel_mass(rules.chapel_converts)
	add_scale(rules.chapel_scale, "밤의 미사")
	if not names.is_empty():
		report.append("핏빛 예배당 밤의 미사: %s 뱀파이어 숭배자가 되었습니다." % BattleTypes.josa(", ".join(names), "이", "가"))
	for unit_id: String in rules.chapel_loyalty:
		if companions.has(unit_id):
			var info: Dictionary = companions[unit_id]
			info.loyalty = clampi(int(info.get("loyalty", 50)) + int(rules.chapel_loyalty[unit_id]), 0, 100)
			report.append("뒤집힌 십자가를 본 동료의 충성 %+d" % int(rules.chapel_loyalty[unit_id]))


# ── 배고픔 표정 (C-015) ────────────────────────────────
## 단계: 0 괜찮음 · 1 배고픔(혈족: 목마름) · 2 굶주림(혈족: 갈증)

const HUNGER_NAMES: Array[String] = ["괜찮음", "배고픔", "굶주림"]


## 바로 먹을 수 있는 것 (C-067, 자원 바 식량 숫자): 음식 인분 + 과일 개수
func edible() -> int:
	return kitchen.total() + logistics.stock("fruit")


## 먹을 것이 모자란가 (C-024 경고 · 배고픔 표정, C-307: 창고의 재료까지 셈 — Kitchen.shortage)
func food_short() -> bool:
	return kitchen.short()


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
	if fed:  # C-037: 사냥을 꺼 두면 굶주림 없음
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
	return hunger_pct(lord_hunger_days + 1)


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
			day_report.append(line)
	elif roof_wish > 0:
		var p: Dictionary = book.by_id(roof_wish)
		if p.is_empty():
			roof_wish = -1
		elif int(p.home) != 0:
			book.add_memory_text(p, "roof", "지붕이 생김", rules.roof_mood, rules.roof_mood_days)
			var thanks: String = "%s: 고맙습니다, 영주님! (기분 +%d 「지붕이 생김」)" % [p.name, rules.roof_mood]
			lines.append(thanks)
			day_report.append(thanks)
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
			day_report.append("어젯밤 광장 축제: %s 서로 좋아하게 됐습니다. ♥" % life.confess_names(pair))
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
	day_report.append(line)


## 영지민: 포만감 10 아래 굶주림, 30 아래이거나 식량 예고가 모자라면 배고픔
func hunger_stage(p: Dictionary) -> int:
	if int(p.satiety) < rules.hunger_satiety_starving:
		return 2
	if int(p.satiety) < rules.hunger_satiety_hungry or food_short():
		return 1
	return 0


## 동료: 혈족은 목마름·갈증, 인간 동료는 식당에서 같이 먹음 (어제 식량이 모자랐으면 굶주림, 오늘 모자랄 것 같으면 배고픔)
func companion_hunger_stage(unit_id: String) -> int:
	if hunger_days > 0:
		return 2
	return 1 if food_short() else 0


# ── 영주 걷기 · 낮 햇빛 · 영지 사건 전투 (C-017) ───────────
## 영주는 지도 위를 직접 걷는다 (화면이 한 칸씩 옮김). 낮(06~18시)에 그늘 밖이면 햇빛 피해.
## 전투 사건: 하루 최대 1번, 정해진 시각에 지도에 "!" → 영주가 걸어가 닿으면 전투, 기한(2시간)이 지나면 나쁜 결과.


## 영주가 선 칸 (-1이면 아직 → 갈림길)
var lord_cell: Vector2i = Vector2i(-1, -1)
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


func _clock(m: int) -> String:
	return clock_text(m)


## 06:00부터 센 분 → 「14:30」
static func clock_text(m: int) -> String:
	return "%02d:%02d" % [(360 + m) / 60 % 24, (360 + m) % 60]


# ── 보라 늪 · 마녀의 집 (C-018) ────────────────────────
## 늪 칸은 짓기·개간이 안 되고(빈 땅이 아님) 영지민 길이 아님 (Logistics.SOLID). 영주만 진흙·오솔길·독버섯을 걸음 (Logistics.lord_walkable).

## 감독 피로 배율 (C-099 특성): 게으름 ×1.5 · 부지런함 ×0.8 · 철인 ×0.5
func _sup_fatigue_mult(unit_id: String) -> float:
	var mult: float = 1.0
	var traits: Array = Foremen.sup_traits(self, unit_id)
	if traits.has("lazy"):
		mult *= rules.sup_lazy_fatigue
	if traits.has("diligent"):
		mult *= rules.sup_diligent_fatigue
	if traits.has("ironman"):
		mult *= rules.sup_ironman_fatigue
	return mult
