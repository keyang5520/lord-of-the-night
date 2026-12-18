class_name OpeningQuest
extends RefCounted
## 서장 퀘스트 (C-139 · C-143, story/act1-tutorial.md): 1일 밤 잿빛 송곳니 → 2일 낮 칙령 장착까지 24단계 한 줄.
## 단계 글 · 보상은 data/story/prologue.tres (OpeningTable), 끝 조건은 여기서 id로. 지금 단계 하나만 보고, 맞으면 완료 (해낸 일은 건너뜀).
## 밤에는 밤 단계가 앞에 끼어듦 (낮 단계가 남아 있어도). 새 게임만 켜짐 — 옛 저장은 끝난 것으로 (load_dict).
## 브람 (C-143): 서 4칸에서 구하면 바로 동료 목록에 (침대 없음 = 영주 집 앞) · 서장 동안 늘 동행 → 사냥꾼 숙소가 생기면 입주

const TABLE_PATH: String = "res://data/story/prologue.tres"
## 브람 (이름 있는 ★2 궁수, docs/data/hunters.csv h_bram)
const BRAM: String = "h_bram"
const BRAM_NAME: String = "브람"
const BRAM_JOB: String = "archer"
const BRAM_STAR: int = 2
## 송곳니 굴 (서 5칸 경계 강적)
const FANG_SITE: String = "w_t5"
const FANG_TOOTH: String = "ashen_fang_tooth"
const END_LINE: String = "축하드립니다. 이제 아가씨는 공식적으로 이 동네의 괴물이십니다."

static var _table: OpeningTable = null

## 끝낸 단계 id
var done: Array[String] = []
## 화면이 알려 준 일: road_erase · stance · skill · spoils
var notes: Dictionary = {}
## 장 제목을 띄운 마지막 장 (0 = 아직)
var chapter_shown: int = 0
## 브람: "" 아직 · "guest" 영주 집 앞 (동료지만 침대 없음) · "joined" 숙소에 입주
var bram: String = ""
## 송곳니 처치 → 다음 밤 지도를 처음 열 때 마커 공개 연출 (C-143 5장)
var reveal_pending: bool = false
## 서장 끝 장면을 보여 줬나 (영지 화면)
var end_shown: bool = false
## 화면에 보여 줄 문장 (브람 입주 등, take_messages로 비움)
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
	return "%d장 · %s" % [n, names[n - 1] if n >= 1 and n <= names.size() else ""]


## 서장 중인가 (끝났거나 건너뛰면 false)
func active() -> bool:
	return not skipped and done.size() < steps().size()


## 서쪽만 보는 때 (C-143 5장): 서장 중이고 아직 송곳니를 안 잡음. 영지 분노 · 남작군 ⚑ 멈춤 · 서쪽 안개 장벽
func west_phase() -> bool:
	var run: RunState = _r()
	return active() and run != null and not run.field_flags.has("slain:" + FANG_SITE)


## 서장을 건너뜀 (옛 저장 · 중간부터 시작하는 테스트)
func skip() -> void:
	skipped = true


func is_done(id: String) -> bool:
	return done.has(id) or skipped


## 지금 단계 ({} = 없음). 밤이면 남은 밤 단계부터 (낮 단계가 남아 있어도 끼어듦), 낮이면 남은 것 중 맨 앞
func current(night: bool) -> Dictionary:
	if not active():
		return {}
	for s: Dictionary in steps():
		if done.has(String(s.id)):
			continue
		if night and not bool(s.night):
			continue
		return s
	return {}


func number(id: String) -> int:
	var list: Array[Dictionary] = steps()
	for i in list.size():
		if String(list[i].id) == id:
			return i + 1
	return 0


## 할 일 줄 글: 「서장 n/24 · 이름 — 끝 조건 (진행)」. 낮에 밤 단계면 「해 질 녘을 기다림 (18:00)」
func line(night: bool) -> String:
	var s: Dictionary = current(night)
	if s.is_empty():
		return ""
	var goal: String = String(s.goal)
	var progress: String = _progress(String(s.id))
	if progress != "":
		goal += " (%s)" % progress
	if bool(s.night) and not night:
		goal = "해 질 녘을 기다림 (18:00)"
	return "서장 %d/%d · %s — %s" % [number(String(s.id)), steps().size(), String(s.title), goal]


func _progress(id: String) -> String:
	var run: RunState = _r()
	if run == null or run.territory == null:
		return ""
	match id:
		"p_road":
			return "도로 %d/3%s" % [mini(run.territory.roads.size(), 3), " · 지우기 1/1" if notes.has("road_erase") else ""]
	return ""


## 화면이 알려 준 일 (road_erase · stance · skill · spoils)
func note(kind: String) -> void:
	if active():
		notes[kind] = true


## 지금 단계부터 끝 조건을 보고 완료 (보상은 바로). ctx = {night: NightMapLogic (밤) · returned: true (귀환 순간)}.
## 끝낸 단계 목록 (화면이 완료 글 · 다음 세바스 한 줄을 띄움)
func tick(ctx: Dictionary = {}) -> Array[Dictionary]:
	var finished: Array[Dictionary] = []
	if not active():
		return finished
	settle_bram()
	var night: bool = ctx.get("night") != null or bool(ctx.get("returned", false))
	for i in steps().size():
		var s: Dictionary = current(night)
		if s.is_empty() or not _met(String(s.id), ctx):
			break
		done.append(String(s.id))
		_on_done(String(s.id), ctx)
		finished.append(s)
	return finished


## 영주 집 앞의 브람 (C-143): 사냥꾼 숙소 침대 수가 동료 수 이상이 되면 입주 (확인 창 없음). 들어갔으면 문장
func settle_bram() -> String:
	var run: RunState = _r()
	if bram != "guest" or run == null:
		return ""
	if bram_id() == "":  # 옛 저장 (C-139 손님방): 동료 목록에 아직 없음
		run.add_hunter(BRAM_STAR, BRAM_JOB, BRAM_NAME, BRAM)
		run.sync_companions_to_territory()
	if run.hunter_beds() < run.hunter_list.size():
		return ""
	bram = "joined"
	messages.append("사냥꾼 숙소 완공: 브람이 들어갑니다. 「잘 곳만 주면 활은 영주님 거요. …약속이니까.」")
	return "사냥꾼 숙소 완공: 브람이 들어갑니다."


## 정식 동료가 된 브람의 사냥꾼 id ("" = 아직)
func bram_id() -> String:
	var run: RunState = _r()
	if run == null:
		return ""
	for h: Dictionary in run.hunter_list:
		if String(h.get("named", "")) == BRAM:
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


func _met(id: String, ctx: Dictionary) -> bool:
	var run: RunState = _r()
	var t: TerritoryLogic = run.territory
	var night: NightMapLogic = ctx.get("night")
	if t == null:
		return false
	match id:
		"p_road":
			return t.roads.size() >= 3 and notes.has("road_erase")
		"p_carpenter":
			return not t.book.builders().is_empty()
		"p_hut":
			return t.buildings.any(func(b: Dictionary) -> bool: return not b.get("start", false) and int(b.days_left) == 0 and String(b.get("ruin", "")) == "")
		"p_lumber":
			return not _first_building("lumber_yard").is_empty()
		"p_interview":
			return t.gate.gate_day == t.day and t.gate.total_today - t.gate.applicants.size() >= 1
		"p_worker":
			var yard: Dictionary = _first_building("lumber_yard")
			return not yard.is_empty() and not t.book.sent_to(int(yard.uid)).is_empty()
		"p_canteen":
			var canteen: Dictionary = _built("canteen")
			return not canteen.is_empty() and t.has_owner(canteen)
		"p_depart":
			return night != null or bool(ctx.get("returned", false))
		"p_wolves":
			return _has_flag("opening:p_wolves", ctx) or _has_flag("clue:west_tutorial:1", ctx)  # 늑대 둘을 돌아가 우두머리부터 잡아도 넘어감
		"p_alpha":
			return _has_flag("clue:west_tutorial:1", ctx)
		"p_tracks":
			return _has_flag("clue:west_tutorial:2", ctx)
		"p_rescue":
			return _has_flag("clue:west_tutorial:3", ctx)
		"p_rest":  # 숨 고르기를 했거나, 안 하고 송곳니 굴로 감 (C-143)
			return _has_flag("opening:p_rest", ctx) or _has_flag("slain:" + FANG_SITE, ctx) or (night != null and night.site == FANG_SITE)
		"p_return1":
			return bool(ctx.get("returned", false))
		"p_storage":  # 창고 완공 + 창고 창 [버리기] 탭을 한 번 봄 (C-140)
			return not _built("storehouse").is_empty() and notes.has("storage_drop")
		"p_lodge":
			return bram == "joined"
		"p_guild":
			return run.hunter_slots() > 0
		"p_stance":
			return notes.has("stance")
		"p_skill":
			return notes.has("skill")
		"p_farm":
			var farm: Dictionary = _built("farm")
			return not farm.is_empty() and (not t.book.sent_to(int(farm.uid)).is_empty() or t.has_owner(farm))
		"p_fang":
			return _has_flag("slain:" + FANG_SITE, ctx)
		"p_spoils":
			return notes.has("spoils")
		"p_equip":
			for unit_id: String in run.equipped:
				var g: Dictionary = run.gear_by_uid(int(run.equipped[unit_id].get("accessory", 0)))
				if String(g.get("id", "")) == FANG_TOOTH:
					return true
			return false
		"p_edict":
			return run.edicts.any(func(e: String) -> bool: return e != "")
	return false


## 단계 완료: 보상 (자원은 바로, xp_bram = 브람 경험치) · 브람 동행 · 지도 공개 표시
func _on_done(id: String, ctx: Dictionary = {}) -> void:
	var run: RunState = _r()
	var s: Dictionary = step_of(id)
	var reward: Dictionary = s.get("reward", {})
	for key: String in reward:
		if key == "xp_bram":
			if bram_id() != "":
				run._hunter_exp(bram_id(), int(reward[key]), [] as Array[String])
		elif run.territory != null:
			run.territory.gain(key, int(reward[key]))
	if id == "p_rescue" and bram == "":  # C-143: 바로 동료 (침대 없음 = 영주 집 앞) · 이 밤부터 동행
		var hid: String = run.add_hunter(BRAM_STAR, BRAM_JOB, BRAM_NAME, BRAM)
		bram = "guest"
		run.sync_companions_to_territory()
		var night: NightMapLogic = ctx.get("night")
		if night != null and not night.party_ids.has(hid):
			night.party_ids.append(hid)
			night.bram_id = hid
		messages.append("브람이 동행합니다. 서장 동안은 파티 칸 · 숙소와 상관없이 함께 갑니다.")
	if id == "p_fang":
		reveal_pending = true


## 장 제목을 띄울 차례면 그 장 번호 (0 = 아님). 부르면 띄운 것으로
func take_chapter(night: bool) -> int:
	var s: Dictionary = current(night)
	if s.is_empty() or int(s.chapter) <= chapter_shown:
		return 0
	chapter_shown = int(s.chapter)
	return chapter_shown


## 영주 집 앞 브람의 하루 식량 (C-123 손님방 규칙 그대로). 새벽마다
func guest_meal() -> void:
	var run: RunState = _r()
	if bram == "guest" and run != null and run.territory != null:
		run.territory.food = maxi(run.territory.food - 1, 0)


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
