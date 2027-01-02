class_name QuestLog
extends RefCounted
## 메인 퀘스트 ★ 하위 단계 · 서브 퀘스트 ✦ 6갈래 · 위협 ⚠ (C-141). 런(RunState)이 하나 가지고 저장함. 화면을 모름.
## 글 · 난이도는 데이터 (data/story/main_quest_oath.tres · side_quests.tres, 게시판 · 영입은 data/quests), 시작 · 끝 조건은 여기서 id로 봄.
## 상태는 대부분 게임 상태 (깃발 · 영지 · 마을)에서 매번 읽고, 한 번 일어난 일 (보상 · 시작 날 · 고정)만 저장.
## update()는 낮 (영지 화면) · 새벽 (밤 정산)에만 부름 → 보상 · 쌓기 줄. 밤 동안 할 일 줄은 night_flags를 같이 읽어 보여 주기만.

## 새 이야기 (RunState.oath_story)의 메인 단계표 (C-321). 표를 바꾸면 MAIN_VER를 올리고 migrate_main에 옮기는 법을 더함
const MAIN_PATH: String = "res://data/story/main_quest_oath.tres"
const MAIN_VER: int = 2
const SIDE_PATH: String = "res://data/story/side_quests.tres"
const PIN_MAX: int = 3
const BRANCHES: Array[String] = ["board", "recruit", "night", "realm", "village", "home"]
const BRANCH_ICONS: Dictionary = {"board": "📌", "recruit": "👤", "night": "⚔", "realm": "♛", "village": "🏘", "home": "🏰"}
const BRANCH_NAMES: Dictionary = {"board": "게시판", "recruit": "영입", "night": "밤 조우", "realm": "이웃 영지", "village": "마을", "home": "영지"}
## 끝난 상태 → 일지 「끝낸 것」 글
const END_NAMES: Dictionary = {"done": "끝", "gave_up": "포기", "failed": "실패", "missed": "놓침", "passed": "지나침", "left": "떠남"}
## ♛ 이웃 영지 서브: 영지 → [id, 5칸 강적이 단계인가]
const REALM_SIDES: Dictionary = {"west": ["sq_west", false], "south": ["sq_south", true], "north": ["sq_north", true]}
## 🏘 마을: 마을 id → 서브 id · 이웃 영지
const VILLAGE_SIDES: Dictionary = {"dwarf_village": "sq_v_dwarf", "wolf_village": "sq_v_wolf", "goblin_market": "sq_v_goblin", "wraith_abbey": "sq_v_wraith"}
## ♛ 동 영지 서브 (C-321, 새 이야기만): 검문소 대장. 이날부터는 동쪽에 안 가 봤어도 시작
const EAST_SIDE: String = "sq_east"
const EAST_DAY: int = 8
const REALM_VILLAGE: Dictionary = {"west": "wolf_village", "south": "wraith_abbey", "north": "dwarf_village", "east": "goblin_market"}
## 고유 보상 수 (임시, C-004)
const WOLF_FAVOR: int = 20
const RELIC_SUSPICION: int = -5
const RELIC_FAVOR: int = 10
const SERFS_PEOPLE: int = 4
const SERFS_SUSPICION: int = 3
const OUTRIDER_SUSPICION: int = -10
const OUTRIDER_MISS_SUSPICION: int = 10
const OUTRIDER_LAST_DAY: int = 12
const REALM_FAVOR: int = 10
const REFUGEE_MOOD: int = 10
const VARG_GOLD: int = 60
const OUTRIDER_SCENE: String = "outrider_report"

var _run: WeakRef
## 서브 (⚔ · ♛ · 🏘 · 🏰 · 게시판 · 영입 모두): id → {status, step, day (시작), end_day, pinned, note, seen (일지에서 봄)}
var sides: Dictionary = {}
## 메인: 보상을 준 하위 단계 · 단계 id · 지난번 단계 (단계가 바뀐 것을 앎)
var main_done: Array[String] = []
var main_stage: int = -1
var main_ver: int = MAIN_VER
## 일지 「소문」 메모
var rumors: Array[String] = []
## 일지 버튼 점 (새 서브)
var dot: bool = false
## 화면이 보여 줄 차례: 퀘스트 전리품 [{title, grade}] · 「찾아온 사람들」 [{stage, picks}] · 글 장면 id
var spoils: Array[Dictionary] = []
var recruits: Array[Dictionary] = []
var scenes: Array[String] = []
## 메인 영입으로 고른 사람이 자리를 기다림 (영입 쪽지 id)
var waiting: Array[String] = []

## 오늘 밤 지도 (약하게 쥠): 영주가 선 땅을 물어 메인의 순서를 정함. 낮 · 테스트에서는 없음
var _tonight: WeakRef

static var _main_table: QuestTable
static var _side_table: QuestTable


func _init(owner_run: RunState) -> void:
	_run = weakref(owner_run)


func run() -> RunState:
	return _run.get_ref() as RunState


## 밤 지도가 만들어지거나 저장에서 돌아오면 RunState · GameState가 부름
func watch(night: NightMapLogic) -> void:
	_tonight = weakref(night)


func _night() -> NightMapLogic:
	return _tonight.get_ref() as NightMapLogic if _tonight != null else null


## 이 런의 메인 단계표: 새 이야기면 새 표 (C-321)
func main_table() -> QuestTable:
	if _main_table == null:
		_main_table = load(MAIN_PATH)
	return _main_table


static func side_table() -> QuestTable:
	if _side_table == null:
		_side_table = load(SIDE_PATH) if ResourceLoader.exists(SIDE_PATH) else QuestTable.new()
	return _side_table


# ── 깃발 · 상태 읽기 ─────────────────────────────────────

func _has(key: String, nf: Dictionary = {}) -> bool:
	return run().field_flags.has(key) or nf.has(key)


func _flag(key: String, nf: Dictionary = {}) -> Variant:
	return nf.get(key, run().field_flags.get(key, null))


func _day() -> int:
	return run().current_day()


## 화면이 보는 오늘: 낮이면 영지 날, 밤이면 그 밤의 날 (_day()는 낮에 어젯밤 날)
func _today() -> int:
	var r: RunState = run()
	return r.territory_day() if r.night_done or r.prologue else r.current_day()


func _t() -> TerritoryLogic:
	return run().territory


func _clues(realm: String, nf: Dictionary = {}) -> int:
	var n: int = 0
	for i in range(1, 4):
		if _has(Flags.CLUE + "%s:%d" % [realm, i], nf):
			n += 1
	return n


# ── 메인 ★ ──────────────────────────────────────────────

## 지금 단계 (1~5, 0 = 없음)
func stage(nf: Dictionary = {}) -> int:
	return run().main_quest_stage(nf)


## 그 단계의 하위 단계 줄들 (sub 1~)
func subs_of(st: int) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for r: Dictionary in main_table().rows:
		if int(r.stage) == st and int(r.sub) > 0:
			out.append(r)
	return out


func stage_row(st: int) -> Dictionary:
	for r: Dictionary in main_table().rows:
		if int(r.stage) == st and int(r.sub) == 0:
			return r
	return {}


## 하위 단계를 마쳤나
func sub_done(id: String, nf: Dictionary = {}) -> bool:
	var t: TerritoryLogic = _t()
	match id:
		"m2a":
			return t != null and (t.audit.study_day >= 0 or _day() >= t.rules.audit_day)
		"m2b":
			return t != null and bool(t.audit.result.get("done", false))
		"m3a":
			return _has(Flags.STORY + "branded_horse", nf)
		"m3b":
			return _has(Flags.SLAIN + "e_t5", nf)
		"m3c":
			return _clues("east", nf) >= 3
		"m4a":
			return _has(Flags.GATE + "east", nf)
		"m5a":
			return _has(Flags.BASE_OPEN + "e_t20", nf)
		"m5b":
			return run().act_over.begins_with("won") or _has(Flags.ACT_WON, nf)
		"c1r":  # 부서진 포탈 고치기 (C-335)
			return t != null and t.gate_whole()
		"c1p":  # 성의 포탈 (C-335): 아무 마을이나 하나 이으면
			return (run().field_flags.keys() + nf.keys()).any(func(k: String) -> bool: return k.begins_with(Flags.BASE_OPEN))
		"c1s":
			return t != null and t.audit.study_day >= 0
		"c1l":
			return t != null and not t.audit.result.is_empty()
		"c1d":
			return t != null and (t.audit.trap == "cleared" or _has(Flags.MAIN + "box", nf))
		"c1e":
			return t != null and bool(t.audit.result.get("done", false))
		"c2a":
			return String(_flag_text(Flags.VANGUARD, nf)) == "held"
		"c2c":
			return _has(Flags.PREP10 + "powder", nf)  # 북쪽 화약이 메인 (C-325)
		"c1g":
			return _has(Flags.SLAIN + "e_t5", nf)
		"c3a":
			return _has(Flags.GATE + "east", nf)
		"c4a":
			return _has(Flags.SUPPER12, nf)
		"c4b":
			return run().act_over.begins_with("won") or _has(Flags.ACT_WON, nf)
	var who: String = String(main_table().row(id).get("who", ""))  # 구출 (C-259): 표의 who
	return who != "" and run().rescue_log.oath_done.has(who)


func _flag_text(key: String, nf: Dictionary = {}) -> String:
	var v: Variant = _flag(key, nf)
	return "" if v == null else str(v)


## 진행 글 「2/3」 · 「✔ 3/5」 (없으면 "")
func sub_progress(id: String, nf: Dictionary = {}) -> String:
	var t: TerritoryLogic = _t()
	match id:
		"m2b", "c1l":
			if t == null:
				return ""
			var oks: int = t.audit.ledger().filter(func(row: Dictionary) -> bool: return bool(row.ok)).size()
			return "✔ %d/%d" % [oks, t.audit.ledger().size()]
		"m3c":
			return "%d/3" % _clues("east", nf)
	return ""


## 지금 하위 단계 줄 ({} = 없음). 앞 단계를 건너뛰었으면 다음으로
func current_sub(nf: Dictionary = {}) -> Dictionary:
	if stage(nf) >= 2:
		return main_now(nf, not nf.is_empty()).get("row", {})
	var st: int = stage(nf)
	var subs: Array[Dictionary] = subs_of(st)
	for i in subs.size():
		var later_done: bool = false
		for j in range(i + 1, subs.size()):
			later_done = later_done or sub_done(String(subs[j].id), nf)
		if not sub_done(String(subs[i].id), nf) and not later_done:
			if String(subs[i].id) == "m3a" and _day() < 8:  # 낙인 찍힌 말은 8일 06:00부터 (그 전엔 검문소 대장부터)
				continue
			return subs[i]
	return {}


## 할 일 줄 한 칸: 「장부에 오르기 · 에버른 가 공부 0/3 — 셋 다 외움 · 또는 7일 06:00  💀💀」 ("" = 없음, 서장은 opening이)
func main_line(nf: Dictionary = {}, at_night: bool = false) -> String:
	var st: int = stage(nf)
	if run().in_act2() and run().act_over == "":
		return Act2Plan.line(run(), nf)  # 2막은 단계표 대신 Act2Plan
	if st == 0:
		return ""
	if st == 1:
		return run().main_quest_line(nf, at_night)
	var now: Dictionary = main_now(nf, at_night)
	if bool(now.wait):
		return String(now.goal)
	return "%s%s — %s" % [String(now.title), " " + String(now.progress) if String(now.progress) != "" else "", String(now.goal)]


## 지금 큰 목표가 있는 밤 지도 자리 ("" = 없음, C-308)
const MAIN_SITES: Dictionary = {"m3a": "e_t1", "m3b": "e_t5", "m3c": "e_t5", "m4a": "e_t17", "m5a": "e_t20", "m5b": "e_t23"}

const OATH_SITES: Dictionary = {"c1g": "e_t5", "c2c": "n_t4", "c3a": "e_t17", "c4b": "e_t23"}  # 새 이야기 (C-321). 구출 단계의 자리는 밤 지도가 앎

func main_site(nf: Dictionary = {}) -> String:
	if run().in_act2():
		return Act2Plan.goal_site(run(), nf)
	if stage(nf) == 1 and run().opening.active():  # 서장: 지금 밤 단계의 자리 (귀환은 성)
		return run().opening.night_site()
	if stage(nf) >= 2:
		return _sub_site(main_now(nf, true).row as Dictionary, nf)
	return String(MAIN_SITES.get(String(current_sub(nf).get("id", "")), ""))


## 끝 조건 (툴팁)
func main_goal(nf: Dictionary = {}) -> String:
	if run().in_act2():
		return Act2Plan.goal(run(), nf)
	if stage(nf) >= 2:
		return String(main_now(nf, not nf.is_empty()).goal)
	var sub: Dictionary = current_sub(nf)
	return String(sub.get("goal", stage_row(stage(nf)).get("goal", "")))


# ── 새 이야기의 메인 (C-321): 「꺼지지 않는 등불」 ───────

## 하위 단계 상태: later (아직) · open · done · closed (놓침, 보상 없음). 앞 단계를 건너뛰었다고 끝난 것으로 치지 않음
func sub_state(id: String, nf: Dictionary = {}) -> String:
	var row: Dictionary = main_table().row(id)
	var t: TerritoryLogic = _t()
	if row.is_empty() or t == null:
		return "later"
	if sub_done(id, nf):
		return "done"
	var today: int = _today()
	match id:
		"c1s":
			if today >= t.rules.audit_day:
				return "closed"
		"c1d":
			if t.audit.trap == "missed" or today > t.rules.audit_trap_day:
				return "closed"
		"c2a":  # 바르그를 먼저 이기면 선발대는 오지 않음
			if _flag_text(Flags.VANGUARD, nf) == "lost" or (_has(Flags.GATE + "east", nf) and not bool(run().defense.counter.get("vanguard", false))):
				return "closed"
		"c1g", "c1p", "c1r":  # 바르그를 먼저 이기면 큰길이 빔 (C-325) · 포탈도 그만 권함 (C-335)
			if _has(Flags.GATE + "east", nf):
				return "closed"
		"c2c":
			if _flag_text(Flags.PREP10_PICK, nf) == "none" or _has(Flags.ACT_WON, nf):
				return "closed"
		"c4a":
			if _has(Flags.ACT_WON, nf):
				return "closed"
	if id == "c1p" and not sub_done("c1r", nf):  # 고친 다음에 잇기 (C-335)
		return "later"
	return "open" if stage(nf) >= int(row.stage) and today >= _open_day(row) else "later"


## 열리는 날: 구출은 RescueData가 맞음 (표의 from은 읽는 사람을 위한 것)
func _open_day(row: Dictionary) -> int:
	if String(row.who) != "":
		return run().rescue_log.story_date(RescueData.of(String(row.who)).night_day)
	return run().rescue_log.story_date(int(row.from))


## 열려 있지만 지금은 할 수 없어 ★ · 남은 일에서 빼는 단계
func _not_now(row: Dictionary, nf: Dictionary, at_night: bool) -> bool:
	match String(row.id):
		"c1s":  # 낮 · 해 질 녘에만
			return at_night
		"c2c":  # 준비는 해 질 녘에 고름: 안 고른 밤에는 할 것이 없음
			return at_night and _flag_text(Flags.PREP10_PICK, nf) == ""
		"c4b":  # 저녁을 먹기 전에는 돌아가자고 (결전에 가는 것을 막지는 않음)
			return at_night and sub_state("c4a", nf) == "open"
	return at_night and String(row.when) == "day"


func _latest(rows: Array[Dictionary]) -> Dictionary:
	var best: Dictionary = {}
	for row: Dictionary in rows:
		if best.is_empty() or _open_day(row) >= _open_day(best):
			best = row
	return best


# ── 밤길의 순서 ───────────────────────────────────────

## 밤 단계를 할 자리 ("" = 정한 자리 없음). 상자는 오늘 밤 지도에 놓인 자리
func _sub_site(row: Dictionary, nf: Dictionary) -> String:
	var id: String = String(row.get("id", ""))
	if id == "c1p":
		return link_site(nf)
	if id == "c1d" and _night() != null:
		for at: String in _night().pins:
			if String((_night().pins[at] as Dictionary).get("kind", "")) == "trap_box":
				return at
	if String(row.get("who", "")) != "":
		return RescueData.of(String(row.who)).night_site
	return String(OATH_SITES.get(id, ""))


func _map() -> NightMapData:
	return RunState.kept(run().night_map_path()) as NightMapData


func _realm_of(at: String) -> String:
	return String(_map().site(at).get("realm", ""))


## 포탈을 이을 마을: 그 밤 메인과 같은 쪽의 7칸 (하루 내내 같은 곳이라 걷는 도중 안 바뀜).
## 길목의 강한 몹이 아직 서 있거나 (동쪽 검문소는 메인이라 빼고) 남작군 깃발이 동쪽 마을까지 왔으면 늑대인간 부락
func link_site(nf: Dictionary = {}) -> String:
	var realm: String = ""
	var latest: int = -1
	for row: Dictionary in main_table().rows:
		if int(row.sub) == 0 or int(row.stage) < 2 or int(row.stage) > stage(nf) or String(row.when) == "day" or String(row.id) in ["c1p", "c1d"]:
			continue
		var at: String = _realm_of(_sub_site(row, nf))
		var from: int = _open_day(row)
		if at != "" and from <= _today() and from >= latest:
			latest = from
			realm = at
	var flag: Dictionary = run().baron_front.baron_flag
	var shut: bool = not flag.is_empty() and int(flag.get("k", 99)) <= 7 if realm == "east" else not _has(Flags.SLAIN + realm.left(1) + "_t5", nf)
	return "w_t7" if realm == "" or shut else realm.left(1) + "_t7"


## 영주가 지금 선 땅 ("" = 성 · 낮). 땅을 넘어갈 때만 바뀌니 한 땅 안을 걷는 동안 ★이 그대로
func _here() -> String:
	return _realm_of(_night().site) if _night() != null and not _night().returned else ""


## 밀린 밤 단계를 도는 차례: 지금 있는 땅의 것 → 성에서 가까운 것 → 자리가 없는 것
func _by_way(rows: Array[Dictionary], nf: Dictionary, at_night: bool) -> Array[Dictionary]:
	var here: String = _here() if at_night else ""
	var home: Vector2 = _map().site("castle").get("pos", Vector2.ZERO)
	var far: Dictionary = {}
	for i in rows.size():
		var site: Dictionary = _map().site(_sub_site(rows[i], nf))
		var way: float = 99.0
		if not site.is_empty():
			way = home.distance_to(site.pos) + (0.0 if here != "" and String(site.realm) == here else 10.0)
		far[String(rows[i].id)] = way + i * 0.00001
	var out: Array[Dictionary] = rows.duplicate()
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(far[String(a.id)]) < float(far[String(b.id)]))
	return out


## 밤의 메인: 오늘 새로 열린 것 → 밀린 것은 도는 차례대로. 포탈 잇기는 날짜가 없는 일이라 늘 밀린 쪽
func _night_pick(rows: Array[Dictionary], nf: Dictionary, at_night: bool) -> Dictionary:
	var fresh: Array[Dictionary] = rows.filter(func(row: Dictionary) -> bool: return _open_day(row) == _today() and String(row.id) != "c1p")
	if not fresh.is_empty():
		return _latest(fresh)
	return {} if rows.is_empty() else _by_way(rows, nf, at_night)[0]


## ★ 한 줄. 할 일 상자 · 밤 지도 · 일지가 모두 이것만 봄 (단계 2~5에서):
## {id ("" = 할 일이 없어 기다림), row, title, goal, progress, wait, tonight (낮 단계일 때 오늘 밤 할 단계 줄, {} = 없음)}
func main_now(nf: Dictionary = {}, at_night: bool = false) -> Dictionary:
	var st: int = stage(nf)
	var head: Dictionary = stage_row(st)
	var both: Array[Dictionary] = []
	var by_day: Array[Dictionary] = []
	var by_night: Array[Dictionary] = []
	for row: Dictionary in subs_of(st):
		if sub_state(String(row.id), nf) != "open" or _not_now(row, nf, at_night):
			continue
		match String(row.when):
			"both":
				both.append(row)
			"day":
				by_day.append(row)
			_:
				by_night.append(row)
	var pick: Dictionary = _latest(both)
	if not at_night and run().defense.vanguard_tonight():
		for row: Dictionary in both:
			if String(row.id) == "c2a":
				pick = row
	var tonight: Dictionary = {}
	if pick.is_empty() and not by_day.is_empty():
		pick = by_day[0]
		tonight = _night_pick(by_night, nf, at_night)
	if pick.is_empty():
		pick = _night_pick(by_night, nf, at_night)
	if pick.is_empty():
		return {"id": "", "row": {}, "title": String(head.get("title", "")), "goal": String(head.get("wait", "")), "progress": "", "wait": true, "tonight": {}}
	return {"id": String(pick.id), "row": pick, "title": String(pick.title), "goal": sub_goal(pick, nf, at_night), "progress": sub_progress(String(pick.id), nf), "wait": false, "tonight": tonight}


## 끝 조건 글: 지금 사정에 맞춤 (깃발이 막은 구출 · 밀린 선발대 · 고른 준비 · 낮에 보는 밤 단계)
func sub_goal(row: Dictionary, nf: Dictionary = {}, at_night: bool = false) -> String:
	var r: RunState = run()
	var goal: String = r.rescue_log.story_text(String(row.goal))
	if String(row.who) != "" and r.rescue_log.rescue_blocked(RescueData.of(String(row.who))):
		goal = "검문소 앞 남작군 깃발부터 물리기"
	elif String(row.id) == "c2a" and ((not r.defense.counter.is_empty() and not bool(r.defense.counter.get("vanguard", false))) or _t().secret.hunters_tonight):
		goal = "다른 군대부터 막기 (선발대는 그다음 밤)"
	elif String(row.id) == "c2c" and _flag_text(Flags.PREP10_PICK, nf) != "":
		var pin_now: Dictionary = FinalePlan.prep_pin({"prep10_pick": _flag_text(Flags.PREP10_PICK, nf)})
		if not pin_now.is_empty():
			goal = "북쪽 고개 『%s』에서 이기기" % String(pin_now.title)
	elif String(row.id) == "c1p":  # 마을이 그 밤 메인과 같은 쪽
		goal = goal.replace("가까운 마을", "%s 마을" % _side(link_site(nf)))
	return "해 질 녘부터 · " + goal if not at_night and String(row.when) == "night" else goal


const SPARE: String = "더 사냥하거나 성으로"


## 오늘 밤 메인을 끝낸 뒤의 한 줄: 더 사냥하면 무엇에 닿는지 (모자란 것만). loot = 이 밤에 모은 것, spy = 동쪽 첫 싸움에 끄나풀이 섞임
func wait_line(goal: String, loot: Dictionary = {}, spy: bool = false) -> String:
	if not goal.ends_with(SPARE):
		return goal
	var r: RunState = run()
	var t: TerritoryLogic = _t()
	var want: PackedStringArray = []
	for need: Dictionary in BuildingLevels.stage_up_needs(t):
		var lack: int = int(need.want) - int(need.have) - int(loot.get(need.key, 0))
		if lack > 0 and not String(need.key) in ["residents", "strong", "gate"]:
			want.append("승급까지 %s %d" % [need.name, lack])
	if r.awaken_cost() > 0 and t.research.facility_level("altar") > r.awakening:
		var short: int = r.awaken_cost() - t.blood - int(loot.get("blood", 0))
		want.append("각성까지 피 %d" % short if short > 0 else "각성할 피가 모였다")
	elif r.awakening < 2:  # 제단 연구에 모자란 방향 재료: 어느 쪽에서 사냥할지
		var altar: String = String(ResearchLogic.FACILITIES.altar[r.awakening])
		var cost: Dictionary = ResearchLogic.data(altar).cost
		for mat: String in cost:
			var few: int = int(cost[mat]) - t.amount_of(mat) - int(loot.get(mat, 0))
			if few > 0 and ResearchLogic.SWAP_MATS.has(mat) and t.research.current != altar and not t.research.done.has(altar):
				want.append("각성 연구에 %s %d (%s쪽)" % [Goods.title(mat), few, String(t.rules.material_dir.get(mat, ""))])
	if spy:
		want.append("동쪽에서 남작의 끄나풀을 잡으면 의심 −%d" % t.rules.spy_value)
	if want.is_empty():
		return goal.trim_suffix(SPARE) + "성으로 돌아가도 좋다"
	return goal.trim_suffix(SPARE) + "더 사냥하면: " + " · ".join(want.slice(0, 2))


## 짧은 이름 (「오늘 밤」 · 「남은 일」 줄): 구출이면 「카스 구하기」
func sub_label(row: Dictionary) -> String:
	return "%s 구하기" % RescueData.of(String(row.who)).display_name if String(row.get("who", "")) != "" else String(row.get("title", ""))


## 어느 쪽인가 (「동쪽」, 구출만. 나머지는 "")
func sub_side(row: Dictionary) -> String:
	if String(row.get("who", "")) == "":
		return ""
	return _side(RescueData.of(String(row.who)).night_site)


func _side(at: String) -> String:
	return String(((NightMapData.REALMS as Dictionary).get(_realm_of(at), {}) as Dictionary).get("name", "")).left(1) + "쪽"


## 남은 일: 서장의 지금 단계 → ★에 안 뽑힌 열린 단계 (낮에는 지난 장 것부터, 밤에는 도는 차례). [{id, label, side, title, goal, progress, opening}]
func main_leftovers(nf: Dictionary = {}, at_night: bool = false) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var st: int = stage(nf)
	if st < 2:
		return out
	var op: OpeningQuest = run().opening
	var cur: Dictionary = op.current(at_night) if op.active() else {}
	if not cur.is_empty():
		out.append({"id": String(cur.id), "label": String(cur.title), "side": "", "title": "서장 · " + String(cur.title), "goal": String(cur.goal), "progress": "", "opening": true})
	var now: Dictionary = main_now(nf, at_night)
	var rows: Array[Dictionary] = main_table().rows
	for row: Dictionary in _by_way(rows, nf, true) if at_night else rows:  # 밤에는 도는 차례대로
		var id: String = String(row.id)
		if int(row.sub) == 0 or int(row.stage) < 2 or int(row.stage) > st or id == String(now.id) or id == String((now.tonight as Dictionary).get("id", "")):
			continue
		if sub_state(id, nf) == "open" and not _not_now(row, nf, at_night):
			out.append({"id": id, "label": sub_label(row), "side": sub_side(row), "title": String(row.title), "goal": sub_goal(row, nf, at_night), "progress": sub_progress(id, nf), "opening": false, "at": _sub_site(row, nf)})
	return out


## 일지 맨 아래 「등불의 단서」: 이미 겪은 것만 (글은 가안, C-004)
func lamp_clues(nf: Dictionary = {}) -> Array[String]:
	var out: Array[String] = []
	for row: Array in [
		[_has(Flags.TOLD + "kas_ledger", nf), "7년 전, 남작에게 한 번 들어온 큰돈. 준 사람 칸만 긁혀 있다"],
		[_has(Flags.TOLD + "kas_valere", nf), "그 칸에 남은 서명은 끝을 위로 올려 쓴다"],
		[sub_done("c1d", nf), "상자 속 은잔에 붉은 달 문장"],
		[sub_done("c1e", nf), "우리 집 성문에 걸려 있던 등이 남작의 손에 있다"],
		[_has(Flags.AUDIT7 + "lamp", nf), "등 받침의 긁힌 자국 아래 붉은 초승달"],
		[_has(Flags.AUDIT7 + "asked", nf), "「남작님은 어디 계셨나요?」 남작이 잔을 내려놓았다"],
		[_has(Flags.GATE + "east", nf), "길잡이 보상금 금화 500. 덤으로 성문 등 하나. 확인 서명은 C. 발레르"],
		[sub_done("c4b", nf), "등을 되찾았다. 이제 붉은 불빛으로 켜진다"],
	]:
		if bool(row[0]):
			out.append(String(row[1]))
	return out


## 장 제목을 띄울 차례면 그 장 줄 ({} = 아님). 부르면 띄운 것으로 (건너뛴 장은 안 띄움)
func take_chapter(nf: Dictionary = {}) -> Dictionary:
	var st: int = stage(nf)
	if st < 2 or main_done.has("title:%d" % st):
		return {}
	for k in range(2, st + 1):
		if not main_done.has("title:%d" % k):
			main_done.append("title:%d" % k)
	return stage_row(st)


## 지금 ★이 처음 된 단계의 세바스 한 줄 ("" = 없음). 부르면 말한 것으로
func take_say(nf: Dictionary = {}, at_night: bool = false) -> String:
	if stage(nf) < 2:
		return ""
	var now: Dictionary = main_now(nf, at_night)
	var line: String = String((now.row as Dictionary).get("sebas", ""))
	if line == "" or main_done.has("said:" + String(now.id)):
		return ""
	main_done.append("said:" + String(now.id))
	return line


## 새 표 전의 저장 (C-321): 이미 준 장 보상 · 끝낸 단계를 준 것으로 (한 번만)
func migrate_main() -> void:
	if main_ver >= MAIN_VER:
		return
	main_ver = MAIN_VER
	var r: RunState = run()
	if r.territory == null:
		return
	if r.field_flags.has(Flags.SLAIN + OpeningQuest.FANG_SITE) and _today() >= 4:
		r.field_flags[Flags.MAIN + "open1"] = true
	if main_stage < 0:  # 퀘스트가 없던 저장: 첫 update가 맞춤
		return
	for pair: Array in [["m2", "c1"], ["m3", "c2"], ["m4", "c3"]]:
		if main_done.has(pair[0]) and not main_done.has(pair[1]):
			main_done.append(pair[1])
	_mark_done_subs()
	if not sides.has(EAST_SIDE) and _has(Flags.SLAIN + "e_t5") and _clues("east") >= 3:  # 옛 메인 3단계에서 이미 받은 몫
		sides[EAST_SIDE] = {"status": "done", "step": 1, "day": _day(), "end_day": _day(), "pinned": false}


## 지금까지 끝낸 하위 단계를 보상 없이 적음
func _mark_done_subs() -> void:
	for row: Dictionary in main_table().rows:
		if int(row.sub) > 0 and sub_done(String(row.id)) and not main_done.has(String(row.id)):
			main_done.append(String(row.id))


## 새 이야기 (C-321): 해낸 단계만 금화 (지난 장 것도 나중에 해내면), 장이 바뀌면 장 보상 한 번씩. 서장 동안 끝낸 구출은 금화 없이 적기만
func _update_oath_main(lines: Array[String]) -> void:
	var st: int = stage()
	if st == 0:  # 1막 끝
		return
	if main_stage < 0:
		main_stage = st
		for row: Dictionary in main_table().rows:
			if int(row.sub) == 0 and int(row.stage) < st:
				main_done.append(String(row.id))
		_mark_done_subs()
		return
	if st == 1:  # 서장 동안 구한 사람 (1일 밤 브란, C-320): ★에 뜬 적이 없으니 줄 · 금화 없이 끝난 것으로
		for row: Dictionary in main_table().rows:
			if String(row.who) != "" and sub_done(String(row.id)) and not main_done.has(String(row.id)):
				main_done.append(String(row.id))
	for row: Dictionary in main_table().rows:
		var id: String = String(row.id)
		if int(row.sub) == 0 or int(row.stage) > st or main_done.has(id):
			continue
		match sub_state(id):
			"done":
				main_done.append(id)
				if id == "c4b":  # 결전은 엔딩이 보상
					continue
				_t().gain("gold", QuestRewards.STEP_GOLD)
				lines.append("★ 완료: %s" % String(row.title))
				if String(row.done) != "":
					lines.append(String(row.done))
			"closed":
				if not main_done.has("closed:" + id):
					main_done.append("closed:" + id)
	while main_stage < st:
		_finish_stage(main_stage, lines)
		main_stage += 1
	main_stage = st


# ── 서브 ✦ 목록 ────────────────────────────────────────

## 서브 한 줄 정보: {id, branch, title, grade, story, where, steps [글], step (지금), progress, status, unique, pinned, day, end_day}
func info(id: String) -> Dictionary:
	var s: Dictionary = sides.get(id, {})
	var out: Dictionary = {"id": id, "status": String(s.get("status", "")), "step": int(s.get("step", 0)), "pinned": bool(s.get("pinned", false)),
		"day": int(s.get("day", 0)), "end_day": int(s.get("end_day", 0)), "note": String(s.get("note", "")), "progress": ""}
	if id.begins_with("sq_b_") or id.begins_with("sq_rc_"):
		var qd: QuestData = QuestBoard.data(id.trim_prefix("sq_rc_") if id.begins_with("sq_rc_") else id.trim_prefix("sq_b_"))
		if qd == null:
			return {}
		var recruit: bool = id.begins_with("sq_rc_")
		var board: QuestBoard = _t().quest_board if _t() != null else null
		out.branch = "recruit" if recruit else "board"
		out.title = (String(board.recruit_active.get("name", qd.title)) + "의 부탁" if recruit and board != null and String(board.recruit_active.get("id", "")) == qd.id else qd.title)
		out.story = qd.text
		out.where = "영주 집 · 의뢰"
		if recruit:
			var path: String = String(board.recruit_active.get("path", "easy")) if board != null else "easy"
			out.grade = recruit_grade(qd, path)
			out.steps = [QuestBoard.recruit_task_text(qd, path)]
			out.unique = "성에 들어옴"
		else:
			out.grade = qd.grade
			out.steps = [QuestBoard.task_text(qd)]
			out.unique = QuestBoard.reward_text(qd)
			if board != null:
				for q: Dictionary in board.active:
					if String(q.id) == qd.id:
						out.progress = board.progress_text(q)
		return out
	var row: Dictionary = side_table().row(id)
	if row.is_empty():
		return {}
	out.merge(row, false)
	out.progress = _side_progress(id)
	if id == EAST_SIDE:  # 순서 없는 두 단계 (C-321): 대장이 남았으면 대장부터 보임
		out.step = 1 if _has(Flags.SLAIN + "e_t5") else 0
	return out


## 영입 쪽지 난이도 (C-141 6-3): ★2 쉬운 1 · 어려운 2 / ★3 2 · 3 / ★4 3 · 4 / ★5 4 · 4
static func recruit_grade(qd: QuestData, path: String) -> int:
	var star: int = int(QuestBoard.recruit_info(qd).get("star", 2))
	return clampi(star - 1 + (1 if path == "hard" else 0), 1, 4)


func _side_progress(id: String) -> String:
	var s: Dictionary = sides.get(id, {})
	match id:
		"sq_n_outrider":
			if int(s.get("step", 0)) == 0:
				return "%d/3" % _outrider_clues().size()
		"sq_west", "sq_south", "sq_north":
			var realm: String = {"sq_west": "west", "sq_south": "south", "sq_north": "north"}[id]
			return "흔적 %d/3" % _clues(realm)
		"sq_refugees":
			if _t() != null:
				var n: int = _t().book.people.filter(func(p: Dictionary) -> bool: return bool(p.get("wanted", false))).size()
				return "숨길 사람 %d명" % n
	return ""


func _outrider_clues() -> Array[String]:
	var out: Array[String] = []
	for realm: String in NightMapData.REALMS:
		if _has(Flags.SIDE + "sq_n_outrider:clue:" + realm):
			out.append(realm)
	return out


## 진행 중 서브 id (갈래 순서 · 시작 날 순)
func active_ids() -> Array[String]:
	var out: Array[String] = []
	for id: String in sides:
		if String((sides[id] as Dictionary).get("status", "")) == "active" and not info(id).is_empty():
			out.append(id)
	out.sort_custom(func(a: String, b: String) -> bool: return int((sides[a] as Dictionary).get("day", 0)) < int((sides[b] as Dictionary).get("day", 0)))
	return out


## 끝난 서브 id (끝낸 날 순)
func ended_ids() -> Array[String]:
	var out: Array[String] = []
	for id: String in sides:
		var st: String = String((sides[id] as Dictionary).get("status", ""))
		if st != "" and st != "active" and not info(id).is_empty():
			out.append(id)
	out.sort_custom(func(a: String, b: String) -> bool: return int((sides[a] as Dictionary).get("end_day", 0)) < int((sides[b] as Dictionary).get("end_day", 0)))
	return out


func pinned_ids() -> Array[String]:
	return active_ids().filter(func(id: String) -> bool: return bool((sides[id] as Dictionary).get("pinned", false)))


## 고정 · 풀기 → "" 또는 못 하는 이유
func pin(id: String, on: bool) -> String:
	if not sides.has(id) or String((sides[id] as Dictionary).get("status", "")) != "active":
		return "진행 중인 이야기가 아님"
	if on and pinned_ids().size() >= PIN_MAX and not bool((sides[id] as Dictionary).get("pinned", false)):
		return "할 일 상자엔 %d개까지 고정할 수 있어요" % PIN_MAX
	sides[id].pinned = on
	return ""


## 서브 한 줄: 「✦ ⚔ 덫에 걸린 사냥꾼 — 다른 밤 늑대인간 부락까지 (1/2)  💀💀」
func side_line(id: String) -> String:
	var i: Dictionary = info(id)
	if i.is_empty():
		return ""
	var steps: Array = i.get("steps", [])
	var step_text: String = String(steps[clampi(int(i.step), 0, steps.size() - 1)]) if not steps.is_empty() else ""
	var prog: String = String(i.progress)
	return "✦ %s %s — %s%s  %s" % [BRANCH_ICONS.get(String(i.branch), ""), String(i.title), step_text, " (%s)" % prog if prog != "" else "", QuestRewards.skulls(int(i.get("grade", 1)))]


## 포기 (게시판 · 영입만): 문장
func give_up(id: String) -> String:
	var t: TerritoryLogic = _t()
	if t == null:
		return ""
	if id.begins_with("sq_b_"):
		for q: Dictionary in t.quest_board.active:
			if String(q.id) == id.trim_prefix("sq_b_"):
				return t.quest_board.give_up(int(q.uid))
	if id.begins_with("sq_rc_") and String(t.quest_board.recruit_active.get("id", "")) == id.trim_prefix("sq_rc_"):
		return t.quest_board.give_up_recruit()
	return ""


# ── 위협 ⚠ ───────────────────────────────────────────────

## 가장 급한 하나: {text, kind ("crusade" · "counter" · "baron" · "siege" · "suspicion"), site} · {} = 없음
func threat() -> Dictionary:
	var r: RunState = run()
	var t: TerritoryLogic = r.territory
	if t == null or r.act_over != "":
		return {}
	if t.secret.crusade_day >= 0:
		return {"text": "⚠ 교단의 진격 — %d일 밤 영지 앞마당" % t.secret.crusade_day, "kind": "crusade"}
	if not r.defense.counter.is_empty() and r.defense.counter.has("day"):
		return {"text": "⚠ 반격 예고 — %d일 밤%s" % [int(r.defense.counter.day), " (%s)" % String(((NightMapData.REALMS as Dictionary).get(String((r.defense.counter as Dictionary).get("realm", "")), {}) as Dictionary).get("short", "")) if r.defense.counter.has("realm") else ""], "kind": "counter"}
	if not r.baron_front.baron_flag.is_empty() and not bool(r.baron_front.baron_flag.get("gone", false)) and r.baron_front.baron_flag.has("k") and int(r.baron_front.baron_flag.k) <= 3:
		return {"text": "⚠ 남작군 ⚑ 성까지 %d칸" % int(r.baron_front.baron_flag.k), "kind": "baron"}
	if not r.baron_front.siege.is_empty():
		return {"text": "⚠ 거점 포위 예고", "kind": "siege"}
	if t.suspicion >= 90:
		return {"text": "⚠ 의심 %d — 100이면 교단의 진격" % t.suspicion, "kind": "suspicion"}
	if t.suspicion >= 70:
		return {"text": "⚠ 의심 %d" % t.suspicion, "kind": "suspicion"}
	return {}


# ── 갱신 (낮 · 새벽) ─────────────────────────────────────

## 상태를 읽어 시작 · 단계 · 끝 · 놓침을 정하고 보상. 쌓기 줄 문장을 lines에 더함. at_night = 새벽 정산 (퀘스트 전리품은 귀환 화면이)
func update(lines: Array[String], _at_night: bool = false) -> void:
	var r: RunState = run()
	if r == null or r.territory == null:
		return
	_update_main(lines)
	_sync_board(lines)
	_update_night_sides(lines)
	_update_realms(lines)
	_update_east(lines)
	_update_villages(lines)
	_update_home(lines)
	_join_waiting(lines)


func _update_main(lines: Array[String]) -> void:
	_update_oath_main(lines)
	return



## 단계 끝 보상 (2 · 3 · 4): 난이도 기본 보상 + 고유 + 정해진 관리인 한 명
func _finish_stage(st: int, lines: Array[String]) -> void:
	var row: Dictionary = stage_row(st)
	if row.is_empty() or main_done.has(String(row.id)):
		return
	main_done.append(String(row.id))
	var grade: int = int(row.get("grade", 0))
	if grade <= 0:
		return
	var parts: PackedStringArray = []
	match st:
		3:
			var back: String = ""  # 새 이야기에서는 서브 「큰길의 주인」이 줌 (C-321)
			if back != "":
				parts.append(back)
		4:
			_t().gain("gold", VARG_GOLD)
			parts.append("금니의 금고 금화 +%d" % VARG_GOLD)
	var base: String = reward(grade, String(row.title), {})
	if base != "":
		parts.insert(0, base)
	lines.append("★ 끝: %s %s → %s" % [String(row.title), QuestRewards.skulls(grade), ", ".join(parts)])
	for spec: String in row.get("recruit_pick", []):
		var said: String = _send_manager(spec, st - 1)
		if said != "":
			lines.append(said)


## 장이 끝나 찾아오는 관리인 (고르지 않음): "sup:3:lumber_yard" = ★3 그 건물 · "named:tax_officer" = 이름 있는 ★4. 문장
const CHAPTER_WORDS: Dictionary = {
	"lumber_yard": ["새 영지가 사람을 받는다는 소문을 듣고 한 사람이 찾아왔습니다.", "나무는 어디서나 같은 소리로 넘어갑디다. 사람을 받는 데는 여기뿐이고."],
	"smithy": ["남작의 징집을 피해 도망친 사람이 뒷문을 두드렸습니다.", "남작은 칼 백 자루를 치라더군요. 저는 냄비가 좋습니다."],
}
## 핀치가 이미 와 있으면 대신 올 사람 (이 차례로 아직 안 온 한 명)
const CHAPTER_SPARE: Array[String] = ["rc_blacksmith", "rc_cook", "rc_alchemist"]


func _send_manager(spec: String, chapter: int) -> String:
	var why: String = "%d장을 끝내고 찾아옴" % chapter
	var r: RunState = run()
	if spec.begins_with("sup:"):
		var fit: String = spec.get_slice(":", 2)
		r.add_supervisor(int(spec.get_slice(":", 1)), "", fit, [], why)
		var s: Dictionary = r.sup_list[-1]
		var words: Array = CHAPTER_WORDS.get(fit, ["한 사람이 찾아왔습니다.", ""])
		return "세바스: %s 이제 관리인입니다. %s %s · 맞는 건물: %s%s" % [words[0], s.name, "★".repeat(int(s.star)), TerritoryLogic.building_data(fit).display_name,
			" 「%s」" % words[1] if String(words[1]) != "" else ""]
	var qid: String = "rc_" + spec.trim_prefix("named:")
	var board: QuestBoard = _t().quest_board
	var here: Callable = func(id: String) -> bool:
		var named: String = String(QuestBoard.recruit_info(QuestBoard.data(id)).get("named", ""))
		return r.recruited.has(named) or r.rescue_log.rescue_done.has(named) or waiting.has(id)
	var opener: String = "바르그의 장부를 쓰던 사람이 제 발로 따라왔습니다."
	if here.call(qid):
		var spare: Array[String] = CHAPTER_SPARE.filter(func(id: String) -> bool: return not here.call(id) and String(board.recruit_active.get("id", "")) != id)
		if spare.is_empty():
			return ""
		qid = spare[0]
		opener = "바르그가 쓰러졌다는 소문을 듣고 한 사람이 찾아왔습니다."
	if String(board.recruit_active.get("id", "")) == qid:  # 손님방에 있으면 부탁과 상관없이 합류
		board.recruit_active = {}
	if String(board.recruit_offer.get("id", "")) == qid:
		board.recruit_offer = {}
	for list: Array[String] in [board.recruit_gone, board.recruit_done]:
		if not list.has(qid):
			list.append(qid)
	r.rescue_log.join_named_recruit(qid, why)
	var qd: QuestData = QuestBoard.data(qid)
	var info: Dictionary = QuestBoard.recruit_info(qd)
	var fits: Array[String] = CompanionCards.fit_buildings(_t(), String(info.named))
	return "세바스: %s 이제 관리인입니다. %s %s%s 「%s」" % [opener, info.name, "★".repeat(int(info.star)),
		" · 맞는 건물: %s" % TerritoryLogic.building_data(fits[0]).display_name if not fits.is_empty() else "", qd.quote]


## 난이도 기본 보상: 금화 · 자원은 바로, 경험치는 영주 + 지금 파티, 💀3↑ 퀘스트 전리품은 화면 차례로. 문장
func reward(grade: int, title: String, _keys: Dictionary) -> String:
	var parts: PackedStringArray = QuestRewards.give_resources(_t(), grade)
	var row: Dictionary = QuestRewards.row(grade)
	if int(row.exp) > 0:
		run().grant_quest_exp(int(row.exp))
		parts.append("경험치 +%d" % int(row.exp))
	if int(row.spoils) > 0:
		spoils.append({"title": title, "grade": grade})  # 💀3 = 3장 중 1장 · 💀4 = 금색 1장 보장 (RunState.edict_gold_guaranteed)
		parts.append("퀘스트 전리품")
	return ", ".join(parts)


# ── 게시판 · 영입 (QuestBoard가 원본) ─────────────────────

func _sync_board(lines: Array[String]) -> void:
	var board: QuestBoard = _t().quest_board
	for q: Dictionary in board.active:
		_start("sq_b_" + String(q.id), lines)
	for qid: String in board.history:
		var id: String = "sq_b_" + qid
		_start(id, [])
		_end(id, String((board.history[qid] as Dictionary).get("status", "done")), [], false)
	if not board.recruit_active.is_empty():
		_start("sq_rc_" + String(board.recruit_active.id), lines)
	for qid: String in board.recruit_gone:
		var id: String = "sq_rc_" + qid
		if waiting.has(qid):  # 기다리는 사람은 떠난 것이 아님 (C-328)
			continue
		if sides.has(id):
			_end(id, "done" if board.recruit_done.has(qid) else "left", [], false)


## 시작 (처음 한 번): 고정 칸이 비었으면 저절로 고정 · 일지 점 · 쌓기 줄
func _start(id: String, lines: Array[String], step: int = 0) -> bool:
	if sides.has(id):
		return false
	sides[id] = {"status": "active", "step": step, "day": _day(), "pinned": false}
	if pinned_ids().size() < PIN_MAX:
		sides[id].pinned = true
	dot = true
	var i: Dictionary = info(id)
	lines.append("✦ 새 이야기: %s %s" % [BRANCH_ICONS.get(String(i.get("branch", "")), ""), String(i.get("title", id))])
	return true


## 끝 · 놓침 …: 끝이면 난이도 보상 (reward = false면 상태만)
func _end(id: String, status: String, lines: Array[String], give: bool = true, note: String = "") -> void:
	if not sides.has(id) or String(sides[id].status) != "active":
		return
	sides[id].status = status
	sides[id].end_day = _day()
	sides[id].pinned = false
	if note != "":
		sides[id].note = note
	var i: Dictionary = info(id)
	match status:
		"done":
			var got: String = reward(int(i.get("grade", 1)), String(i.title), {}) if give else ""
			lines.append("✦ 끝: %s%s%s" % [String(i.title), " (%s)" % note if note != "" else "", " → " + got if got != "" else ""])
		"missed", "passed", "failed":
			lines.append("✦ %s: %s" % [END_NAMES[status], String(i.title)])


func _step(id: String, step: int, lines: Array[String]) -> void:
	if not sides.has(id) or int((sides[id] as Dictionary).get("step", 0)) >= step:
		return
	sides[id].step = step
	var i: Dictionary = info(id)
	var steps: Array = i.get("steps", [])
	_t().gain("gold", QuestRewards.STEP_GOLD)  # 하위 단계 끝마다 금화 15 (6-2)
	if step < steps.size():
		lines.append("✦ %s — %s" % [String(i.title), String(steps[step])])


# ── ⚔ 밤 조우 ───────────────────────────────────────────

## 밤 지도가 받는 상태: id → {status, step, passes, clue_realms}
func night_state() -> Dictionary:
	var out: Dictionary = {}
	for id: String in NightMapLogic.SIDE_MEET:
		var s: Dictionary = sides.get(id, {})
		out[id] = {"status": String(s.get("status", "")), "step": int(s.get("step", 0)), "passes": int(_flag(Flags.SIDE + "%s:pass" % id) if _flag(Flags.SIDE + "%s:pass" % id) != null else 0)}
	out["sq_n_outrider"]["clue_realms"] = _outrider_clues()
	return out


func _update_night_sides(lines: Array[String]) -> void:
	var r: RunState = run()
	for id: String in NightMapLogic.SIDE_MEET:
		var started: Variant = _flag(Flags.SIDE + "%s:start" % id)
		var passes: int = int(_flag(Flags.SIDE + "%s:pass" % id)) if _flag(Flags.SIDE + "%s:pass" % id) != null else 0
		if _flag(Flags.SIDE + "%s:bad" % id) != null and not sides.has(id):  # 그 자리에서 끝 (먹음): 기본 보상 없음
			sides[id] = {"status": "active", "step": 0, "day": _day(), "pinned": false}
			_end(id, "done", lines, false, "먹음")
			continue
		if started == null and passes >= 2 and not sides.has(id):
			sides[id] = {"status": "active", "step": 0, "day": _day(), "pinned": false}
			_end(id, "passed", lines)
			if id == "sq_n_serfs":
				lines.append("일지: 남작의 사냥꾼들이 넷을 끌고 갔다.")
			continue
		if started == null:
			if passes == 1 and id == "sq_n_serfs" and not sides.has(id) and not r.field_flags.has(Flags.SIDE + "sq_n_serfs:passlog"):
				r.field_flags[Flags.SIDE + "sq_n_serfs:passlog"] = true
				lines.append("일지: 남작의 사냥꾼들이 넷을 끌고 갔다.")
			continue
		var first: int = {"sq_n_trapped_wolf": 1, "sq_n_miner": 1}.get(id, 0)
		_start(id, lines, first)
		if String(sides[id].status) != "active":
			continue
		match id:
			"sq_n_trapped_wolf":
				if _has(Flags.SIDE + "%s:s1" % id):
					_end(id, "done", lines)
					_village_favor("wolf_village", WOLF_FAVOR)
					_rumor("달의 문 — 늑대인간 주술사")
			"sq_n_relic":
				if int(sides[id].step) == 0 and _day() > int(started):
					_step(id, 1, lines)
				if _has(Flags.SIDE + "%s:s1" % id):
					_step(id, 2, lines)
					_end(id, "done", lines)
					_t().secret.add(RELIC_SUSPICION, "은빛 순례자")
					_village_favor("wraith_abbey", RELIC_FAVOR)
			"sq_n_miner":
				if _has(Flags.SIDE + "%s:s1" % id):
					_step(id, 2, lines)
				if _flag(Flags.SIDE + "%s:share" % id) != null:
					_end(id, "done", lines, true, "몫을 줌" if String(_flag(Flags.SIDE + "%s:share" % id)) == "give" else "다 가짐")
			"sq_n_serfs":
				if _has(Flags.SIDE + "%s:s0" % id):
					_end(id, "done", lines)
					_t().book.add_new(SERFS_PEOPLE, "migrant")
					_t().secret.add(SERFS_SUSPICION, "쫓기는 농노 가족")
					var back: String = r.baron_front.baron_step_back(1)
					lines.append("농노 가족 %d명이 영지에 짐을 풀었다.%s" % [SERFS_PEOPLE, " " + back if back != "" else ""])
				elif _day() > int(started):
					_end(id, "failed", lines)
			"sq_n_outrider":
				if int(sides[id].step) == 0 and _outrider_clues().size() >= 3:
					_step(id, 1, lines)
				if _has(Flags.SIDE + "%s:s1" % id):
					_end(id, "done", lines)
					_t().secret.add(OUTRIDER_SUSPICION, "척후의 보고서")
					scenes.append(OUTRIDER_SCENE)
				elif _day() > OUTRIDER_LAST_DAY:
					_end(id, "missed", lines)
					_t().secret.add(OUTRIDER_MISS_SUSPICION, "보고서가 수도로")
					lines.append("일지: 보고서가 수도로 갔다.")
	# 남작의 덫 (6일 밤, C-137 규칙 그대로)
	var t: TerritoryLogic = _t()
	if not sides.has("sq_baron_trap"):  # 새 이야기에서는 메인 「남작의 상자」가 대신 (C-321)
		return
	if _day() >= t.rules.audit_trap_day and (t.audit.trap != "" or _day() == t.rules.audit_trap_day):
		_start("sq_baron_trap", lines)
		match t.audit.trap:
			"cleared":
				_end("sq_baron_trap", "done", lines)
			"missed":
				_end("sq_baron_trap", "missed", lines)


func _village_favor(vid: String, n: int) -> void:
	var r: RunState = run()
	if vid == "dwarf_village":
		r.dwarf_favor = clampi(r.dwarf_favor + n, 0, 100)
		return
	r.field_flags[Flags.FAVOR + vid] = clampi(int(r.field_flags.get(Flags.FAVOR + vid, 20)) + n, 0, 100)


func _rumor(text: String) -> void:
	if not rumors.has(text):
		rumors.append(text)


# ── ♛ 이웃 영지 · 🏘 마을 ────────────────────────────────

func _update_realms(lines: Array[String]) -> void:
	var r: RunState = run()
	if TerritoryRules.act_off("far_land"):  # 흔적 · 문지기가 1막 원 바깥: 2막 몫
		return
	for realm: String in REALM_SIDES:
		var id: String = String(REALM_SIDES[realm][0])
		var open: bool = _has(Flags.ARRIVED + realm)  # 처음 들어선 영지 · 서는 서장을 끝낸 때 (건너뛴 서장 = 옛 저장은 처음 들어설 때)
		if realm == "west" and not r.opening.skipped and not r.opening.active():
			open = true
		if not open:
			continue
		var five: bool = bool(REALM_SIDES[realm][1])
		_start(id, lines)
		if five and _has(Flags.SLAIN + "%s_t5" % realm.substr(0, 1)):
			_step(id, 1, lines)
		if _clues(realm) >= 3:
			_step(id, 2 if five else 1, lines)
		if _has(Flags.GATE + realm):
			_end(id, "done", lines)
			_village_favor(String(REALM_VILLAGE[realm]), REALM_FAVOR)
			if realm == "west":
				lines.append("일지: 울음숲의 핵심부는 아직 때가 아니다.")


## ♛ 「큰길의 주인」 (C-321, 새 이야기만): 검문소 대장을 이기면 끝. 바르그를 먼저 이기면 지나침
func _update_east(lines: Array[String]) -> void:
	var boss: bool = _has(Flags.SLAIN + "e_t5")
	var gate: bool = _has(Flags.GATE + "east")
	if (gate and not boss and not sides.has(EAST_SIDE)) or not (_has(Flags.ARRIVED + "east") or _today() >= EAST_DAY):
		return
	_start(EAST_SIDE, lines)
	if String(sides[EAST_SIDE].status) != "active":
		return
	if boss:
		_end(EAST_SIDE, "done", lines)
		var back: String = run().baron_front.baron_step_back(1) if not main_done.has("m3") else ""  # 옛 메인 3단계에서 이미 물린 저장은 빼고
		if back != "":
			lines.append(back)
	elif gate:
		_end(EAST_SIDE, "passed", lines)


## 끝난 마을 부탁의 결과 한 줄 (C-322: 수도원의 반지는 다음 새벽에 정해짐)
func note_village(vid: String, note: String) -> void:
	var id: String = String(VILLAGE_SIDES.get(vid, ""))
	if sides.has(id):
		sides[id].note = note


func _update_villages(lines: Array[String]) -> void:
	var r: RunState = run()
	for vid: String in VILLAGE_SIDES:
		var id: String = String(VILLAGE_SIDES[vid])
		if not _has(Flags.ENTERED + vid) or (TerritoryRules.act_off("village_quest") and not sides.has(id)):
			continue
		_start(id, lines)
		var favor: int = r.dwarf_favor if vid == "dwarf_village" else int(r.field_flags.get(Flags.FAVOR + vid, 20))
		if favor >= 30:
			_step(id, 1, lines)
		if _has(Flags.QUEST_DAY + vid) or (vid == "dwarf_village" and r.favor_quest_day >= 0):
			_step(id, 2, lines)
		if _has(Flags.QUEST_DONE + vid) or (vid == "dwarf_village" and r.favor_quest_day >= 0):
			var picked: Dictionary = (load(NightMapLogic.VILLAGES[vid]) as VillageData).quest_choice(String(r.field_flags.get(Flags.VQ + vid, "")))  # 고른 결과 한 줄 (C-322)
			_end(id, "done", lines, true, String(picked.get("note", "")))
		elif _has(Flags.HOSTILE + vid) or _has(Flags.OCCUPIED + vid):
			_end(id, "missed", lines)


# ── 🏰 영지 이야기 ───────────────────────────────────────

func _update_home(lines: Array[String]) -> void:
	var t: TerritoryLogic = _t()
	if t.audit.refugee_choice in ["all", "no_priest"] and (not TerritoryRules.act_off("wanted_hide") or sides.has("sq_refugees")):  # 정화령 피난민
		_start("sq_refugees", lines)
		if bool(t.audit.result.get("done", false)):
			var caught: bool = int(((((t.audit.result as Dictionary).get("walk", {}) as Dictionary) as Dictionary).get("minus", {}) as Dictionary).get("수색 명단", 0)) > 0 if (t.audit.result as Dictionary).get("walk", {}) is Dictionary else false
			if caught:
				_end("sq_refugees", "done", lines, false, "감점 있음")
			else:
				_end("sq_refugees", "done", lines, true, "모두 지켜 냈다")
				for p: Dictionary in t.book.people:
					if String(p.get("origin", "")) == "refugee":
						t.book.add_memory_text(p, "refugee_safe", "영주님이 우리를 숨겨 주셨다", REFUGEE_MOOD, 3)
	if t.reasons.cough in ["clinic", "built"]:  # 우물 옆 기침
		_start("sq_well", lines)
		if t.reasons.cough == "built":
			_end("sq_well", "done", lines)
	if t.reasons.blockade != "":  # 큰길 열기
		if _start("sq_road", lines):
			sides["sq_road"].day = _day()
		if t.reasons.blockade in ["open", "done"]:
			_end("sq_road", "done", lines)
		elif t.reasons.blockade == "on":
			for m: int in t.reasons.market_days():
				if m > int(sides["sq_road"].day) and m < _day():
					_end("sq_road", "missed", lines)
					break
	if not t.reasons.relics_seen.is_empty():  # 붉은달 성의 유품 (유품마다 💀1)
		_start("sq_relics", lines)
		var n: int = t.reasons.relics_seen.size()
		var given: int = int((sides["sq_relics"] as Dictionary).get("given", 0))
		for k in range(given, n):
			lines.append("✦ 유품: %s %s → %s" % [String(ReasonEvents.RELIC_NAMES.get(t.reasons.relics_seen[k], "")), QuestRewards.skulls(1), ", ".join(QuestRewards.give_resources(t, 1))])
		sides["sq_relics"].given = n
		sides["sq_relics"].step = mini(n, 2)
		if n >= 3:
			_end("sq_relics", "done", lines, false)


# ── 메인 영입 보상 (6-4) ────────────────────────────────

## 고름: 그 사람을 데려옴 (밤 동료는 길드 자리가 없으면 기다림 · 관리인은 바로, C-328). 문장
func take_recruit(qid: String) -> String:
	if recruits.is_empty():
		return ""
	var chapter: int = int(recruits[0].get("stage", 2)) - 1  # 옛 저장에 떠 있던 「찾아온 사람들」
	recruits.pop_front()
	var board: QuestBoard = _t().quest_board
	if not board.recruit_gone.has(qid):
		board.recruit_gone.append(qid)
	if String(board.recruit_offer.get("id", "")) == qid:
		board.recruit_offer = {}
	var said: String = run().rescue_log.join_named_recruit(qid, "%d장을 끝내고 찾아옴" % chapter)
	if said == "":
		waiting.append(qid)
		_start("sq_rc_" + qid, [])
		return "%s — 자리가 없어 손님방에서 기다립니다." % _recruit_name(qid)
	if not board.recruit_done.has(qid):
		board.recruit_done.append(qid)
	return said


func _join_waiting(lines: Array[String]) -> void:
	for qid: String in waiting.duplicate():
		var said: String = run().rescue_log.join_named_recruit(qid)
		if said != "":
			waiting.erase(qid)
			var board: QuestBoard = _t().quest_board
			if not board.recruit_done.has(qid):
				board.recruit_done.append(qid)
			if sides.has("sq_rc_" + qid) and String((sides["sq_rc_" + qid] as Dictionary).get("status", "")) == "left":  # 잘못 적힌 「떠남」을 되돌림
				sides["sq_rc_" + qid].status = "active"
			_end("sq_rc_" + qid, "done", [], false)
			lines.append(said)


func _recruit_name(qid: String) -> String:
	var qd: QuestData = QuestBoard.data(qid)
	return String(QuestBoard.recruit_info(qd).get("name", qid)) if qd != null else qid


# ── 저장 ──────────────────────────────────────────────

func to_dict() -> Dictionary:
	return {"sides": sides.duplicate(true), "main_done": main_done.duplicate(), "main_stage": main_stage, "main_ver": main_ver, "rumors": rumors.duplicate(), "dot": dot,
		"spoils": spoils.duplicate(true), "recruits": recruits.duplicate(true), "scenes": scenes.duplicate(), "waiting": waiting.duplicate()}


func load_dict(d: Dictionary) -> void:
	sides = (d.get("sides", {}) as Dictionary).duplicate(true)
	for id: String in sides.keys():  # 없어진 게시판 의뢰 (C-336): 벌칙 없이 사라짐
		if id.begins_with("sq_b_") and QuestBoard.data(id.trim_prefix("sq_b_")) == null:
			sides.erase(id)
	if TerritoryRules.act_off("far_land"):  # 1막에서 못 끝내는 이웃 영지 서브는 일지에서 내림 (2막에 다시 시작)
		for realm: String in REALM_SIDES:
			var far: String = String(REALM_SIDES[realm][0])
			if String((sides.get(far, {}) as Dictionary).get("status", "")) == "active":
				sides.erase(far)
	for id: String in sides:
		for key: String in ["step", "day", "end_day"]:
			if (sides[id] as Dictionary).has(key):
				sides[id][key] = int(sides[id][key])
	main_done.clear()
	for id in d.get("main_done", []):
		main_done.append(String(id))
	main_stage = int(d.get("main_stage", -1))
	main_ver = int(d.get("main_ver", 1))
	rumors.clear()
	for t in d.get("rumors", []):
		rumors.append(String(t))
	dot = bool(d.get("dot", false))
	spoils.clear()
	for s: Dictionary in d.get("spoils", []):
		spoils.append({"title": String(s.get("title", "")), "grade": int(s.get("grade", 3))})
	recruits.clear()
	for r: Dictionary in d.get("recruits", []):
		var picks: Array[String] = []
		for p in r.get("picks", []):
			picks.append(String(p))
		recruits.append({"stage": int(r.get("stage", 0)), "title": String(r.get("title", "")), "picks": picks})
	scenes.clear()
	for s in d.get("scenes", []):
		scenes.append(String(s))
	waiting.clear()
	for q in d.get("waiting", []):
		waiting.append(String(q))
