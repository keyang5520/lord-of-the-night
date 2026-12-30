class_name OpeningQuest
extends RefCounted
## 서장 퀘스트 (C-139 · C-143, story/act1-tutorial.md): 1일 밤 잿빛 송곳니 → 2일 낮 길드까지 22단계 한 줄 (C-150).
## 단계 글 · 보상은 data/story/prologue_oath.tres (OpeningTable), 끝 조건은 여기서 id로. 지금 단계 하나만 보고, 맞으면 완료 (해낸 일은 건너뜀).
## 밤에는 밤 단계가 앞에 끼어듦 (낮 단계가 남아 있어도). 새 게임만 켜짐 — 옛 저장은 끝난 것으로 (load_dict).
## 하겐 (C-143 · C-204): 서 4칸에서 구하면 바로 정식 동료 · 서장 동안 늘 동행. 잠은 다른 동료처럼 길드 (없으면 영주 집)에서

## 하겐 (이름 있는 ★2 궁수, docs/data/hunters.csv h_bram)
const BRAM: String = "h_bram"
const BRAM_NAME: String = "하겐"
const BRAM_JOB: String = "archer"
const BRAM_STAR: int = 2
## 새 이야기 (C-320): 첫 동료는 근접인 브란 (1일 서 4칸), 하겐은 2일 북쪽 산길 (북 3칸). 둘 다 구출 전투 (DarkRescueRunner)로 합류
const BRANN: String = "h_brann"
const JOIN_STEPS: Dictionary = {"p_rescue": BRANN, "p_pack": BRAM}
## 송곳니 굴 (서 5칸 경계 강적)
const FANG_SITE: String = "w_t5"
## 밤 단계의 자리: 세바스가 말할 때 지도가 그리로 옮겨 가 가리킴 (C-267, 새 이야기)
const STEP_SITES: Dictionary = {"p_wolves": "w_t1", "p_alpha": "w_t2", "p_rescue": "w_t4", "p_pack": "n_t3", "p_fang": "w_t5"}
## 귀환 단계가 가리키는 자리 (밤 지도의 성)
const HOME_SITE: String = "castle"
const FANG_TOOTH: String = "ashen_fang_tooth"
const END_LINE: String = "축하드립니다. 이제 아가씨는 공식적으로 이 동네의 괴물이십니다."
## 새 이야기: 시계 옆 [저녁까지 ▶▶] 버튼이 있음 (territory_scene.can_skip_to_dusk)
const DUSK_GO: String = "해가 졌습니다 · 갈림길을 눌러 출발"
const WAIT_DUSK_OATH: String = "18:00부터 출발 · 그전에는 영지 돌보기 (시계 옆 [저녁까지 ▶▶]로 넘김)"

## 새 이야기의 1일 밤 장 · 귀환 단계 · 송곳니 굴을 여는 두 단계 (1일 밤 귀환 + 창고)
const FIRST_NIGHT_CHAPTER: int = 2
const RETURN_STEPS: Array[String] = ["p_return1", "p_return2"]
const READY_STEPS: Array[String] = ["p_return1", "p_storage"]
## 2일 낮 준비 (식당 · 창고)가 끝나야 나아가는 밤 단계: 숨 고르기 · 송곳니 · 그 밤의 귀환. 출발 · 하겐 구출 (p_depart2 · p_pack)은 준비 없이도 됨
const NEED_READY: Array[String] = ["p_fang", "p_return2"]
## 준비 없이 나온 밤, 하겐까지 구한 뒤의 할 일 줄 (%s = 남은 건물)
const NOT_READY_LINE: String = "서장 · 숲의 주인은 내일 — 낮에 %s 갖추세요 (지금은 성으로 귀환)"
const READY_NAMES: Dictionary = {"p_canteen": "식당", "p_storage": "창고"}
## 준비 단계의 건물: 줄은 단계가 아니라 놓인 건물을 보고 말함 (식당에 요리사가 없으면 창고를 놓아도 단계는 식당에 멈춰 있음)
const READY_BUILDINGS: Dictionary = {"p_canteen": "canteen", "p_storage": "storehouse"}
const COOK_STEP: String = "p_canteen"
## 식당은 놓았는데 요리사 칸이 빈 밤의 할 일 줄 (둘째 = 창고도 없음)
const NOT_READY_COOK_LINE: String = "서장 · 숲의 주인은 내일 — 낮에 식당 요리사 칸에 한 명을 앉히세요 (노는 사람이 없으면 벌목장에서 빼기 · 지금은 성으로 귀환)"
const NOT_READY_COOK_MORE_LINE: String = "서장 · 숲의 주인은 내일 — 낮에 식당 요리사 칸에 한 명을 앉히고 %s 갖추세요 (지금은 성으로 귀환)"
## 낮 「따뜻한 한 끼」: 식당을 이미 놓았으면 할 일 줄의 끝 조건은 요리사만
const COOK_GOAL: String = "식당 요리사 칸에 1명 앉히기 (노는 사람이 없으면 벌목장에서 빼기)"
## 「뿌릴 땅」: 앉힐 건물 칸이 비었는데 노는 사람이 없으면 할 일 줄 끝에 붙는 말 (단계 → 건물)
const HAND_STEPS: Dictionary = {"p_field": "farm"}
const NO_HAND_HINT: String = " (노는 사람이 없으면 벌목장에서 빼기)"
## 「누울 자리」 (p_beds): 이만큼만 놓으면 끝 (첫날 움막 + 하나 더). 움막이 1인용이라 모두 재우기를 목표로 하면 넷을 더 놓으며 나무만 기다렸음. 나머지는 하고 싶을 때
const BEDS_GOAL: int = 2
const BEDS_STEP: String = "p_beds"
## 지하 연구실에서 연구를 시작하기만 하면 끝나는 단계 → 연구
const STUDY_STEPS: Dictionary = {"p_farm": "farming", "p_bellows": "bellows"}
## 「식은 화덕」: 다른 연구가 아직이면 할 일 줄 끝에 붙는 말. 송곳니를 잡으면 안 했어도 지나간 것으로 (3일 대장간 단계가 대장간을 엶)
const BELLOWS_STEP: String = "p_bellows"
const STUDY_BUSY: String = " (「%s」 끝나기까지 %d시간)"
## 「누울 자리」 할 일 줄 끝에 붙는 지금 수: 지은 집 + 짓는 집의 침대 / 필요한 침대
const BEDS_COUNT: String = " (침대 %d/%d)"
## 「이빨을 벼릴 곳」 (p_smithy): 새 이야기에서 이 단계가 차례가 됐는데 대장간 값의 이 재료가 모자라면 그 값까지 한 번만 채워 줌.
## 첫 전리품의 판자 · 벽돌이 대장간 값과 딱 같아, 그사이 연구에 하나만 써도 벽돌 가마 (연구 둘 뒤)가 설 때까지 서장이 멈췄음
const SMITHY_STEP: String = "p_smithy"
const NECKLACE_STEP: String = "p_necklace"
const SMITHY_BUILDING: String = "smithy"
const SMITHY_STOCK: Array[String] = ["plank", "brick"]
const SMITHY_STOCK_NOTE: String = "smithy_stock"
const SMITHY_STOCK_LINE: String = "세바스: 「대장간 자재는 따로 챙겨 두었습니다.」"

## 새 이야기 (C-228)의 27단계 표를 쓰나: RunState.oath_story가 맞춤
const TABLE_PATH: String = "res://data/story/prologue_oath.tres"
static var _table: OpeningTable = null

## 끝낸 단계 id
## 지금 밤 지도의 깃발 (GameStore.night_map이 넣음, 밤이 아니면 {})
var night_flags: Dictionary = {}
var done: Array[String] = []
## 화면이 알려 준 일: spoils
var notes: Dictionary = {}
## 장 제목을 띄운 마지막 장 (0 = 아직)
var chapter_shown: int = 0
## 하겐: "" 아직 · "joined" 동료 (옛 저장의 "guest" = 영주 집 앞은 tick이 "joined"로, C-204)
var bram: String = ""
## 송곳니 처치 → 다음 밤 지도를 처음 열 때 마커 공개 연출 (C-143 5장)
var reveal_pending: bool = false
## 서장 끝 장면을 보여 줬나 (영지 화면)
var end_shown: bool = false
## 화면에 보여 줄 문장 (하겐 동행 등, take_messages로 비움)
var messages: Array[String] = []
## 꺼짐 (옛 저장 · 테스트가 서장을 건너뜀)
var skipped: bool = false

var _run: WeakRef


func _init(run: RunState) -> void:
	_run = weakref(run)


func _r() -> RunState:
	return _run.get_ref() as RunState


static func table() -> OpeningTable:
	if _table == null:
		_table = load(TABLE_PATH)
	return _table


static func steps() -> Array[Dictionary]:
	return table().steps


static func step_of(id: String) -> Dictionary:
	for s: Dictionary in steps():
		if String(s.id) == id:
			return s
	return {}


static func chapter_title(n: int) -> String:
	var names: PackedStringArray = table().chapters
	return "서장 %d장 · %s" % [n, names[n - 1] if n >= 1 and n <= names.size() else ""]


## 서장 중인가 (끝났거나 건너뛰면 false)
func active() -> bool:
	return not skipped and steps().any(func(s: Dictionary) -> bool: return not done.has(String(s.id)))


## 서쪽만 보는 때 (C-143 5장): 서장 중이고 아직 송곳니를 안 잡음. 영지 분노 · 남작군 ⚑ 멈춤 · 서쪽 안개 장벽
func west_phase() -> bool:
	var run: RunState = _r()
	return active() and run != null and not run.field_flags.has(Flags.SLAIN + FANG_SITE)


## 서장을 건너뜀 (옛 저장 · 중간부터 시작하는 테스트)
func skip() -> void:
	skipped = true


func is_done(id: String) -> bool:
	return done.has(id) or skipped


## 지금 단계 ({} = 없음). 밤이면 남은 밤 단계부터 (낮 단계가 남아 있어도 끼어듦), 낮이면 남은 것 중 맨 앞.
## 새 이야기: 1일 밤을 다 못 끝냈어도 2일 낮부터는 낮 단계 (식당 · 창고 · 농사)가 먼저 — 남은 1일 밤 단계는 다음 밤에 이어짐
func current(night: bool) -> Dictionary:
	if not active():
		return {}
	var held: Dictionary = {}  # 낮이라 미뤄 둔 1일 밤 단계 · 송곳니 뒤의 「누울 자리」 (맨 앞 것)
	for s: Dictionary in steps():
		if done.has(String(s.id)):
			continue
		if night and not bool(s.night):
			continue
		if _too_early(s):  # 며칠부터인 단계 (농장 · 길드는 4일): 그날까지 줄이 비고, 할 일 상자는 메인을 보임
			continue
		if night and int(s.chapter) == 4 and not done.has("p_storage") and (NEED_READY.has(String(s.id)) or not _pack_open()):  # 숲의 주인 (C-228): 송곳니는 2일 낮 준비 (식당 · 창고) 뒤의 밤에만. 출발 · 하겐 구출은 준비 없이도, 다만 1일 밤 귀환 뒤에 나선 밤부터 (그 귀환이 다음 밤 단계 · 장 제목까지 끝내지 않게)
			return {}
		if _first_night_left(s, night) or _beds_left(s, night):
			if held.is_empty():
				held = s
			continue
		if bool(s.night) and not held.is_empty():  # 낮 단계를 다 했으면 줄은 남은 1일 밤 단계를 가리킴
			return held
		return s
	return held


## 아직 그 단계의 날 (표의 from)이 안 됐나
func _too_early(s: Dictionary) -> bool:
	var run: RunState = _r()
	if String(s.id) == NECKLACE_STEP and run != null and not run.gear_rack.exclusives.has(BRAM):  # 이빨을 아직 못 찾음 (숨은 자리, CoreHunt): 다른 할 일을 막지 않음
		return true
	return run != null and run.territory != null and run.territory.day < run.rescue_log.story_date(int(s.get("from", 0)))


## 송곳니를 잡고 오늘 몫을 다 해, 남은 단계가 다른 날 것뿐인가 (3일 오후 ~ 4일 아침): 그동안은 1장 (구출)이 메인
func resting() -> bool:
	return active() and not west_phase() and current(false).is_empty()


## 1일 밤 귀환 뒤에 나선 밤이 있었나 (RunState가 밤을 만들 때 깃발을 남김)
func _pack_open() -> bool:
	var run: RunState = _r()
	return run != null and run.field_flags.has(NightMapLogic.PACK_OPEN_FLAG)


## 새 이야기의 2일 낮부터, 못 끝낸 1일 밤 (2장) 단계인가: 낮 단계를 막지 않게 뒤로 미룸
func _first_night_left(s: Dictionary, night: bool) -> bool:
	if night or not bool(s.night) or int(s.chapter) != FIRST_NIGHT_CHAPTER:
		return false
	var run: RunState = _r()
	return run != null and run.territory != null and run.territory.day > 1


## 새 이야기에서 송곳니를 잡고도 못 끝낸 「누울 자리」인가: 첫 전리품 ~ 길드 (5장 낮 단계)를 막지 않게 뒤로 미룸.
## 구할 때마다 필요한 침대가 늘어, 집을 안 늘리면 5장이 며칠씩 밀렸음. 미룬 동안에도 침대를 채우면 바로 끝남 (tick)
func _beds_left(s: Dictionary, night: bool) -> bool:
	if night or String(s.id) != BEDS_STEP:
		return false
	var run: RunState = _r()
	return done.has("p_fang") or (run != null and run.field_flags.has(Flags.SLAIN + FANG_SITE))


## 낮 안내가 이 단계 뒤의 것을 열어도 되나: 끝났거나, 뒤로 미뤄 둔 것 (못 끝낸 1일 밤 단계 · 송곳니 뒤의 「누울 자리」, 꼭 따라가기의 after)
func passed(id: String) -> bool:
	var s: Dictionary = step_of(id)
	return is_done(id) or (not s.is_empty() and (_first_night_left(s, false) or _beds_left(s, false)))


## 밤인데 낮 준비 (식당 · 창고)가 안 끝나 송곳니 쪽 단계가 막혀 있나: 이 밤은 돌아가는 것뿐
func not_ready() -> bool:
	if not active() or done.has("p_storage"):
		return false
	for s: Dictionary in steps():
		if bool(s.night) and not done.has(String(s.id)):
			return NEED_READY.has(String(s.id))
	return false


## 준비가 덜 된 밤의 할 일 줄: 식당 · 창고 중 아직 안 놓은 것을 말함. 식당은 놓았는데 요리사 칸이 비었으면 요리사를 말함
func _not_ready_line() -> String:
	var left: Array[String] = []
	for id: String in READY_NAMES:
		if not done.has(id) and not _placed(String(READY_BUILDINGS[id])):
			left.append(String(READY_NAMES[id]))
	if _cook_missing():
		return NOT_READY_COOK_LINE if left.is_empty() else NOT_READY_COOK_MORE_LINE % BattleTypes.josa("과 ".join(left), "을", "를")
	if left.is_empty():  # 둘 다 놓였는데 단계만 안 끝남 (낮에 영지 화면이 끝냄): 마지막 준비 건물을 말함
		left.append(String(READY_NAMES["p_storage"]))
	return NOT_READY_LINE % BattleTypes.josa("과 ".join(left), "을", "를")


## 건물을 놓았나 (공사 중이어도)
func _placed(building: String) -> bool:
	var run: RunState = _r()
	return run != null and run.territory != null and not _first_building(building).is_empty()


## 이 건물 칸에 앉은 사람이 없고 (아직 안 놓았어도) 노는 영지민도 없나: 일하는 사람을 빼 와야 하는 때
func _no_hand(building: String) -> bool:
	var run: RunState = _r()
	if run == null or run.territory == null:
		return false
	var t: TerritoryLogic = run.territory
	if t.buildings.any(func(b: Dictionary) -> bool: return String(b.id) == building and not t.book.sent_to(int(b.uid)).is_empty()):
		return false
	return t.idle_people().is_empty()


## 식당은 놓았는데 요리사 칸이 비어 「따뜻한 한 끼」가 안 끝났나
func cook_missing() -> bool:
	return active() and _cook_missing()


func _cook_missing() -> bool:
	return not done.has(COOK_STEP) and _placed(String(READY_BUILDINGS[COOK_STEP]))


## 지금 밤 단계가 가리키는 밤 지도 자리 ("" = 없음): 할 일 ★ 줄 · 오늘의 목표 고리. 귀환 단계는 성
func night_site() -> String:
	var id: String = String(current(true).get("id", ""))
	if RETURN_STEPS.has(id) or not_ready():
		return HOME_SITE
	if id == "p_rescue" and not _has_flag(Flags.CLUE + "west_tutorial:2", {}) and not _tracks_seen():  # 큰 발자국 앞을 지나 거미 숲으로
		return "w_t3"
	return step_site(id)


## 그 밤 단계의 자리 ("" = 없음). 하겐을 이미 구한 옛 저장의 「덫을 놓는 사냥꾼」은 서쪽 길목의 늑대
func step_site(id: String) -> String:
	if id == "p_pack" and bram_id() != "" and not _has_flag(Flags.OPENING + "p_pack", {}):
		return NightMapLogic.PACK_SITE
	return String(STEP_SITES.get(id, ""))


## 이 밤에 큰 발자국 (흔적 ②)을 살폈나
func _tracks_seen() -> bool:
	return night_flags.has(Flags.CLUE + "west_tutorial:2")


func number(id: String) -> int:
	var list: Array[Dictionary] = steps()
	for i in list.size():
		if String(list[i].id) == id:
			return i + 1
	return 0


## 할 일 줄 글: 「서장 · 이름 — 끝 조건」. 낮에 밤 단계면 「해 질 녘을 기다림 — 갈림길을 누르면 넘김」 (C-150)
func line(night: bool) -> String:
	var s: Dictionary = current(night)
	if s.is_empty():
		return _not_ready_line() if night and not_ready() else ""
	var goal: String = String(s.goal)
	if bool(s.night) and not night:
		goal = WAIT_DUSK_OATH if _r() == null or _r().territory == null or _r().territory.dusk_day != _r().territory.day else DUSK_GO
	elif String(s.id) == COOK_STEP and _cook_missing():
		goal = COOK_GOAL
	elif String(s.id) == BEDS_STEP and _r() != null and _r().territory != null:
		goal += BEDS_COUNT % [_beds_planned(_r().territory), _beds_needed(_r().territory)]
	elif String(s.id) == BELLOWS_STEP and _r() != null and _r().territory != null and _r().territory.research.current != "":
		var study: ResearchLogic = _r().territory.research
		goal += STUDY_BUSY % [ResearchLogic.data(study.current).display_name, study.hours_left()]
	elif HAND_STEPS.has(String(s.id)) and _no_hand(String(HAND_STEPS[String(s.id)])):
		goal += NO_HAND_HINT
	return "서장 · %s — %s" % [String(s.title), goal]


## 화면이 알려 준 일 (spoils)
func note(kind: String) -> void:
	if active():
		notes[kind] = true


## 지금 단계부터 끝 조건을 보고 완료 (보상은 바로). ctx = {night: NightMapLogic (밤) · returned: true (귀환 순간)}.
## 끝낸 단계 목록 (화면이 완료 글 · 다음 세바스 한 줄을 띄움)
func tick(ctx: Dictionary = {}) -> Array[Dictionary]:
	var finished: Array[Dictionary] = []
	if not active():
		return finished
	_settle_old_guest()
	var night: bool = ctx.get("night") != null or bool(ctx.get("returned", false))
	if not done.has(BELLOWS_STEP) and _has_flag(Flags.SLAIN + FANG_SITE, ctx):
		done.append(BELLOWS_STEP)
	var beds: Dictionary = step_of(BEDS_STEP)
	if not beds.is_empty() and not done.has(BEDS_STEP) and _beds_left(beds, night) and _met(BEDS_STEP, ctx):  # 미뤄 둔 「누울 자리」: 차례가 아니어도 침대를 채우면 끝
		done.append(BEDS_STEP)
		_on_done(BEDS_STEP, ctx)
		finished.append(beds)
	for i in steps().size():
		var s: Dictionary = current(night)
		if s.is_empty() or not _met(String(s.id), ctx):
			break
		done.append(String(s.id))
		_on_done(String(s.id), ctx)
		finished.append(s)
		if RETURN_STEPS.has(String(s.id)):  # 귀환은 그 밤의 끝: 다음 밤의 「출발」까지 이어서 끝내지 않음
			break
	if not night:
		_stock_smithy()
		if active() and steps().all(func(s: Dictionary) -> bool: return done.has(String(s.id)) or String(s.id) == NECKLACE_STEP) and not _r().gear_rack.exclusives.has(BRAM):  # 이빨만 남았으면 서장은 끝. 나중에 찾으면 「어젯밤의 짐」 줄이 대장간으로
			done.append(NECKLACE_STEP)
	return finished


## 낮에 「이빨을 벼릴 곳」이 차례가 됐고 대장간을 아직 안 놓았으면, 모자란 판자 · 벽돌을 대장간 값까지 한 번만 채움 (상한까지만)
func _stock_smithy() -> void:
	var run: RunState = _r()
	if notes.has(SMITHY_STOCK_NOTE) or run == null or run.territory == null:
		return
	if String(current(false).get("id", "")) != SMITHY_STEP or _placed(SMITHY_BUILDING):
		return
	notes[SMITHY_STOCK_NOTE] = true
	var t: TerritoryLogic = run.territory
	var cost: Dictionary = t.build_cost(SMITHY_BUILDING)
	var given: bool = false
	for key: String in SMITHY_STOCK:
		var n: int = int(cost.get(key, 0)) - t.amount_of(key)
		if Logistics.STORED.has(key):
			n = mini(n, t.logistics.room(key))
		if n > 0:
			t.gain(key, n)
			given = true
	if given:
		messages.append(SMITHY_STOCK_LINE)


## 옛 저장 (C-204 전)의 영주 집 앞 하겐 → 바로 정식 동료. C-139 손님방 저장은 동료 목록에도 넣음
func _settle_old_guest() -> void:
	var run: RunState = _r()
	if bram != "guest" or run == null:
		return
	if bram_id() == "":
		run.add_hunter(BRAM_STAR, BRAM_JOB, BRAM_NAME, BRAM)
		run.sync_companions_to_territory()
	bram = "joined"


## 정식 동료가 된 하겐의 모험가 id ("" = 아직)
func bram_id() -> String:
	return mate_id(BRAM)


## 이름 있는 동료의 모험가 id ("" = 아직)
func mate_id(named: String) -> String:
	var run: RunState = _r()
	if run == null:
		return ""
	for h: Dictionary in run.hunter_list:
		if String(h.get("named", "")) == named:
			return String(h.id)
	return ""


func _has_flag(key: String, ctx: Dictionary) -> bool:
	var run: RunState = _r()
	var night: NightMapLogic = ctx.get("night")
	return run.field_flags.has(key) or (night != null and night.flags.has(key))


func _first_building(id: String) -> Dictionary:
	for b in _r().territory.buildings:
		if String(b.id) == id:
			return b
	return {}


func _built(id: String) -> Dictionary:
	for b in _r().territory.buildings:
		if String(b.id) == id and int(b.days_left) == 0:
			return b
	return {}


## 「누울 자리」에 필요한 침대
func _beds_needed(_t: TerritoryLogic) -> int:
	return BEDS_GOAL


## 지은 집 + 공사 중인 집의 어른 침대 (폐허는 안 셈)
func _beds_planned(t: TerritoryLogic) -> int:
	var total: int = 0
	for b in t.buildings:
		var data: BuildingData = TerritoryLogic.building_data(String(b.id))
		if data != null and data.beds > 0 and String(b.get("ruin", "")) == "":
			total += t.home_beds(b)
	return total


func _met(id: String, ctx: Dictionary) -> bool:
	var run: RunState = _r()
	var t: TerritoryLogic = run.territory
	var night: NightMapLogic = ctx.get("night")
	if t == null:
		return false
	match id:
		"p_carpenter":
			return not t.book.builders().is_empty()
		"p_hut":  # 집 (움막 · 오두막 …)을 놓으면 (C-153: 공사가 길어 완공은 안 기다림). 벌목장 같은 일터는 안 셈
			return t.buildings.any(func(b: Dictionary) -> bool:
				var data: BuildingData = TerritoryLogic.building_data(String(b.id))
				return data != null and data.category == "housing" and not b.get("start", false) and String(b.get("ruin", "")) == "")
		"p_lumber":
			var yard: Dictionary = _first_building("lumber_yard")
			return not yard.is_empty() and not t.book.sent_to(int(yard.uid)).is_empty()
		"p_canteen":  # 식당을 놓고 요리사 칸에 한 명 (공사 중에 미리 앉혀도, C-153)
			var canteen: Dictionary = _first_building("canteen")
			return not canteen.is_empty() and not t.book.sent_to(int(canteen.uid)).is_empty()
		"p_depart":
			return night != null or bool(ctx.get("returned", false))
		"p_depart2":  # 새 이야기: 1일 밤 귀환 뒤에 나선 밤에만 (그 귀환을 끝낸 밤에 같이 끝나지 않게)
			return (night != null or bool(ctx.get("returned", false))) and (_has_flag(NightMapLogic.PACK_OPEN_FLAG, ctx))
		"p_wolves":
			return _has_flag(Flags.OPENING + "p_wolves", ctx) or _has_flag(Flags.CLUE + "west_tutorial:1", ctx)  # 늑대 둘을 돌아가 우두머리부터 잡아도 넘어감
		"p_alpha":
			return _has_flag(Flags.CLUE + "west_tutorial:1", ctx)
		"p_rescue":
			return _has_flag(Flags.CLUE + "west_tutorial:3", ctx)
		"p_pack":  # 산길에서 하겐을 구함 (C-320, 전에 하겐을 이미 구한 저장은 늑대 넷). 굴부터 끝냈으면 넘어감
			return _has_flag(Flags.OPENING + "p_pack", ctx) or _has_flag(Flags.SLAIN + FANG_SITE, ctx)
		"p_return1", "p_return2":
			return bool(ctx.get("returned", false))
		"p_storage":  # 창고를 놓으면 (C-153, [버리기] 탭은 처음 안내 first_storage가 가르침)
			return not _first_building("storehouse").is_empty()
		"p_beds":  # 2일 낮: 지은 집 + 짓는 집의 침대가 BEDS_GOAL만큼이면 (공사는 안 기다림, C-153)
			return _beds_planned(t) >= _beds_needed(t)
		"p_guild":
			return run.guild_level() > 0

		"p_farm", "p_bellows":  # 2일 낮에는 연구를 시키기만 (농장은 4일 p_field · 대장간은 3일 p_smithy)
			return t.research.current == STUDY_STEPS[id] or t.research.done.has(STUDY_STEPS[id])
		"p_field":  # 3일 낮 (C-285): 농장을 놓고 한 명 (공사 중에 미리 앉혀도)
			return t.buildings.any(func(b: Dictionary) -> bool: return String(b.id) == "farm" and not t.book.sent_to(int(b.uid)).is_empty())
		"p_fang":
			return _has_flag(Flags.SLAIN + FANG_SITE, ctx)
		"p_spoils":
			return notes.has("spoils")
		"p_equip":
			for unit_id: String in run.gear_rack.equipped:
				var g: Dictionary = run.gear_rack.gear_by_uid(int((run.gear_rack.equipped[unit_id] as Dictionary).get("accessory", 0)))
				if String(g.get("id", "")) == FANG_TOOTH:
					return true
			return false
		"p_smithy":  # 대장간을 놓으면 (C-264, 공사는 안 기다림)
			return not _first_building("smithy").is_empty()
		"p_necklace":
			return run.gear_rack.exclusive_made(BRAM) or run.gear_rack.exclusive_ordered(BRAM)  # 주문하면 됨 (6시간 뒤 완성)
		"p_edict":
			return run.spoils.edicts.any(func(e: String) -> bool: return e != "")
	return false


## 단계 완료: 보상 (자원은 바로, xp_bram = 하겐 경험치) · 하겐 동행 · 지도 공개 표시
func _on_done(id: String, ctx: Dictionary = {}) -> void:
	var run: RunState = _r()
	var s: Dictionary = step_of(id)
	var reward: Dictionary = s.get("reward", {})
	for key: String in reward:
		if key == "xp_bram":
			if bram_id() != "":
				run.hunter_exp(bram_id(), int(reward[key]), [] as Array[String])
		elif run.territory != null:
			var n: int = int(reward[key])
			if Logistics.STORED.has(key):  # 서장 보상은 상한까지만 (넘친 물건 창이 안내 중에 뜨지 않게, act1-tutorial.md)
				n = mini(n, run.territory.logistics.room(key))
			if n > 0:
				run.territory.gain(key, n)
	if JOIN_STEPS.has(id):
		_mate_joined(String(JOIN_STEPS[id]), ctx.get("night"))
	elif id == "p_rescue" and bram == "":  # C-143: 바로 동료 · 이 밤부터 동행
		var hid: String = run.add_hunter(BRAM_STAR, BRAM_JOB, BRAM_NAME, BRAM)
		bram = "joined"
		run.sync_companions_to_territory()
		var night: NightMapLogic = ctx.get("night")
		if night != null and not night.party_ids.has(hid):
			night.party_ids.append(hid)
			night.bram_id = hid
		messages.append("하겐이 동행합니다. 서장 동안은 파티 칸과 상관없이 함께 갑니다.")
	if READY_STEPS.has(id) and READY_STEPS.all(func(need: String) -> bool: return done.has(need)):  # 1일 밤 귀환 + 2일 낮 준비 끝 (C-228): 송곳니 굴이 열림
		run.field_flags[NightMapLogic.READY_FLAG] = true
	if id == "p_fang":
		reveal_pending = true


## 서장에서 구한 사람 (새 이야기, C-320): 전투를 이기면 이미 합류함 (RunState.win_oath_rescue). 이 밤의 파티에 넣음
func _mate_joined(named: String, night: NightMapLogic) -> void:
	var run: RunState = _r()
	if named == BRAM:
		bram = "joined"
	if night != null and mate_id(named) != "":
		if not night.party_ids.has(mate_id(named)):
			night.party_ids.append(mate_id(named))
		night.bram_id = bram_id()
	if not messages.any(func(line: String) -> bool: return line.begins_with("서장 동안")) and mate_id(named) != "":
		messages.append("서장 동안 %s 파티 칸과 상관없이 늘 함께 갑니다." % BattleTypes.josa(String(run.hunter(mate_id(named)).name), "은", "는"))


## 장 제목을 띄울 차례면 그 장 번호 (0 = 아님). 부르면 띄운 것으로
func take_chapter(night: bool) -> int:
	var s: Dictionary = current(night)
	if s.is_empty() or int(s.chapter) <= chapter_shown:
		return 0
	chapter_shown = int(s.chapter)
	return chapter_shown


func to_dict() -> Dictionary:
	return {"done": done.duplicate(), "notes": notes.duplicate(), "chapter_shown": chapter_shown, "bram": bram,
		"reveal_pending": reveal_pending, "end_shown": end_shown, "skipped": skipped}


## 옛 저장 (서장 데이터가 없음)은 끝난 것으로
func load_dict(d: Dictionary) -> void:
	if d.is_empty():
		skipped = true
		return
	done.clear()
	for id in d.get("done", []):
		if not step_of(String(id)).is_empty():  # 없어진 단계 (C-143 p_party · p_ambush)는 버림
			done.append(String(id))
	if done.has("p_spoils") and not done.has("p_farm"):  # 「농사」가 2일 낮에 들어오기 전 저장 (C-267): 이미 지나간 날은 끝난 것으로
		done.append("p_farm")
	if done.has("p_spoils") and not done.has("p_beds"):  # 「누울 자리」가 2일 낮에 들어오기 전 저장: 이미 지나간 날은 끝난 것으로
		done.append("p_beds")
	if done.has("p_fang") and not done.has(BELLOWS_STEP):  # 「식은 화덕」이 들어오기 전 저장 · 안 하고 송곳니를 잡음: 지나간 것으로
		done.append(BELLOWS_STEP)
	if done.has("p_guild") and not done.has("p_field"):  # 「뿌릴 땅」이 들어오기 전 저장 (C-285): 지나간 것으로 (끝난 서장이 다시 켜지지 않게). 지금은 농장이 길드 바로 앞 (4일)이라 길드로 봄
		done.append("p_field")
	notes = (d.get("notes", {}) as Dictionary).duplicate()
	chapter_shown = int(d.get("chapter_shown", 0))
	bram = String(d.get("bram", ""))
	reveal_pending = bool(d.get("reveal_pending", false))
	end_shown = bool(d.get("end_shown", false))
	skipped = bool(d.get("skipped", false))


func take_messages() -> Array[String]:
	var out: Array[String] = messages.duplicate()
	messages.clear()
	return out
