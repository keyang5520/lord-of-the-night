class_name StoryQuests
extends RefCounted
## 동료 사연 퀘스트 (C-203 4-3 · C-330). ★은 합류한 그대로: 함께 이긴 전투가 차면 사연 자리가 생기고 →
## 낮 준비 → 밤 전투 (그 동료가 파티에 있어야 함) → 갈래 선택 → 다음 새벽에 재주가 달라짐 (★은 그대로).
## 화면 없이 도는 로직 (RunState가 가짐). 사연 표는 data/stories/*.tres (docs/data/stories.csv).

const DIR: String = "res://data/stories/"
## 사연 상태: "" 아직 · open 자리가 생김 (낮 준비 전) · ready 준비 끝 (밤에 갈 수 있음) · won 이김 (선택 대기) · promote 새벽에 재주가 달라짐 (이름은 옛 저장 때문에 그대로) · done 끝
const OPEN: String = "open"
const READY: String = "ready"
const WON: String = "won"
const PROMOTE: String = "promote"
const DONE: String = "done"
## 대련 준비의 피로 (C-004 임시)
const SPAR_FATIGUE: int = 15

var _run: WeakRef
## 함께 이긴 전투 수: 이름 있는 동료 id (h_bram …) → 횟수
var wins: Dictionary = {}
## 사연 id → 상태 · 고른 갈래 ("a" · "b")
var state: Dictionary = {}
var picks: Dictionary = {}
## 선택이 남긴 깃발 (bram_wolf · brann_drill · kas_debt · elin_ward — 영지 쪽 효과는 아직 글로만)
var flags: Dictionary = {}
## 새로 열린 사연의 세바스 한 줄 (새벽 보고가 가져감)
var news: Array[String] = []

static var _all: Array[StoryData] = []


func _init(run: RunState) -> void:
	_run = weakref(run)


func _r() -> RunState:
	return _run.get_ref() as RunState


## 모든 사연 (id 순)
static func all() -> Array[StoryData]:
	if _all.is_empty():
		var names: PackedStringArray = DirAccess.get_files_at(DIR)
		names.sort()
		for file_name in names:
			var path: String = DIR + file_name.trim_suffix(".remap")
			if path.ends_with(".tres"):
				_all.append(load(path) as StoryData)
	return _all


static func find(id: String) -> StoryData:
	for story in all():
		if story.id == id:
			return story
	return null


## 그 사연의 동료 (런의 모험가 줄, 없으면 {})
func hunter_of(story: StoryData) -> Dictionary:
	for h: Dictionary in _r().hunter_list:
		if String(h.get("named", "")) == story.hunter:
			return h
	return {}


func status(id: String) -> String:
	return String(state.get(id, ""))


## 열리는 데 필요한 함께 이긴 전투 수 (★2로 합류한 동료는 적게)
func need_wins(story: StoryData) -> int:
	var data: RescueData = RunState.rescue_data(story.hunter)
	return story.wins_star2 if data != null and data.join_star >= 2 else story.wins


func wins_of(named: String) -> int:
	return int(wins.get(named, 0))


## 이긴 전투 하나: 그 전투에 나간 이름 있는 동료마다 +1 → 열릴 사연이 있으면 엶
func note_victory(unit_ids: Array) -> void:
	for h: Dictionary in _r().hunter_list:
		var named: String = String(h.get("named", ""))
		if named != "" and unit_ids.has(String(h.id)):
			wins[named] = wins_of(named) + 1
	check_open()


## 조건이 찬 사연을 엶 (동료가 있고 · 함께 이긴 수 · 레벨, ★은 안 봄 · C-330). 새로 열린 사연 id들
func check_open() -> Array[String]:
	var opened: Array[String] = []
	for story in all():
		if status(story.id) != "":
			continue
		var h: Dictionary = hunter_of(story)
		if h.is_empty():
			continue
		if wins_of(story.hunter) < need_wins(story) or int(_r().levels.get(String(h.id), 1)) < story.min_level:
			continue
		if all().any(func(other: StoryData) -> bool: return other.hunter == story.hunter and status(other.id) in [OPEN, READY, WON, PROMOTE]):
			continue  # 한 동료의 사연은 한 번에 하나
		state[story.id] = OPEN
		opened.append(story.id)
		news.append(story.open_line if story.open_line != "" else "세바스: %s에게 사연이 생겼습니다." % String(h.name))
	return opened


## 지금 진행 중인 사연 (일지 · 동료 창)
func active() -> Array[StoryData]:
	var list: Array[StoryData] = []
	for story in all():
		if status(story.id) in [OPEN, READY, WON, PROMOTE]:
			list.append(story)
	return list


## 낮 준비를 못 하는 이유 ("" = 할 수 있음). 준비 글의 "|"는 둘 중 하나
func prep_block(id: String) -> String:
	var story: StoryData = find(id)
	if story == null or status(id) != OPEN:
		return "준비할 사연이 아님"
	var why: String = ""
	for option in story.prep.split("|", false):
		why = _option_block(story, option)
		if why == "":
			return ""
	return why


func _option_block(story: StoryData, option: String) -> String:
	var run: RunState = _r()
	var t: TerritoryLogic = run.territory
	var parts: PackedStringArray = option.split(":")
	match parts[0]:
		"pay", "show":
			var cost: Dictionary = _cost(option)
			if t == null or not t.can_pay(cost):
				return "모자라요: " + ", ".join(PackedStringArray(cost.keys().map(func(k: String) -> String: return "%s %d" % [TerritoryLogic.resource_name(k), int(cost[k])])))
		"level":
			var level: int = 0
			if t != null:
				for b: Dictionary in t.buildings:
					if String(b.id) == parts[1] and int(b.days_left) == 0:
						level = maxi(level, int(b.get("level", 1)))
			if level < int(parts[2]):
				return "%s %d레벨이 있어야 해요" % [TerritoryLogic.building_data(parts[1]).display_name if TerritoryLogic.building_data(parts[1]) != null else parts[1], int(parts[2])]
		"spar":
			if t == null or t.count_built("training_yard") == 0:
				return "대련장이 있어야 해요"
			if hunter_of(story).is_empty():
				return "동료가 없어요"
	return ""


## "pay:iron:3;gold:30" → {iron: 3, gold: 30}
static func _cost(option: String) -> Dictionary:
	var cost: Dictionary = {}
	for part in option.substr(option.find(":") + 1).split(";", false):
		cost[part.get_slice(":", 0)] = int(part.get_slice(":", 1))
	return cost


## 낮 준비를 함 (값을 치름) → 밤에 사연 자리로 갈 수 있음
func do_prep(id: String) -> bool:
	if prep_block(id) != "":
		return false
	var story: StoryData = find(id)
	var run: RunState = _r()
	for option in story.prep.split("|", false):
		if _option_block(story, option) != "":
			continue
		match option.get_slice(":", 0):
			"pay":
				run.territory.pay(_cost(option))
			"spar":
				var hid: String = String(hunter_of(story).id)
				run.fatigue[hid] = int(run.fatigue.get(hid, 0)) + SPAR_FATIGUE
		break
	state[id] = READY
	return true


## 이 밤 지도에 놓을 사연 자리: 준비를 끝냈고 그 동료가 오늘 파티에 있는 것만. [{id, title, name, realm, band, enemies, stage}]
func night_pins() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var party: Array[String] = _r().tonight_party_ids()
	for story in all():
		var h: Dictionary = hunter_of(story)
		if status(story.id) != READY or h.is_empty() or not party.has(String(h.id)):
			continue
		out.append({"id": story.id, "title": "사연 · %s 「%s」" % [String(h.name), story.title], "name": String(h.name), "realm": story.realm, "band": story.band,
			"enemies": "|".join(story.enemies), "stage": story.stage})
	return out


## 사연 전투를 이김: 선택이 있으면 고르기를 기다리고, 없으면 새벽으로
func on_won(id: String) -> void:
	var story: StoryData = find(id)
	if story == null or status(id) != READY:
		return
	state[id] = WON if story.has_choice() else PROMOTE


## 고를 것이 남은 사연 ("" = 없음)
func choice_pending() -> String:
	for story in all():
		if status(story.id) == WON:
			return story.id
	return ""


## 갈래를 고름 ("a" 어둠 쪽 · "b" 불빛 쪽): 곁들인 값을 바로 치르고 새벽에 재주가 달라짐. 한 번 정하면 못 바꿈. 결과 문장들
func choose(id: String, pick: String) -> PackedStringArray:
	var story: StoryData = find(id)
	var lines: PackedStringArray = []
	if story == null or status(id) != WON or not pick in ["a", "b"]:
		return lines
	picks[id] = pick
	state[id] = PROMOTE
	lines.append("%s: %s" % [story.title, story.a_name if pick == "a" else story.b_name])
	lines.append_array(_apply(story.a_effect if pick == "a" else story.b_effect))
	return lines


func _apply(effect: String) -> PackedStringArray:
	var lines: PackedStringArray = []
	var run: RunState = _r()
	var t: TerritoryLogic = run.territory
	for part in effect.split(";", false):
		var f: PackedStringArray = part.split(":")
		match f[0]:
			"gold":
				if t != null:
					t.gain("gold", int(f[1]))
				lines.append("금화 %+d" % int(f[1]))
			"rage":
				run.realm_rage[f[1]] = clampi(int(run.realm_rage.get(f[1], 0)) + int(f[2]), 0, 100)
				lines.append("%s 영지 분노 %+d" % [{"west": "서", "east": "동", "south": "남", "north": "북"}.get(f[1], f[1]), int(f[2])])
			"suspicion":
				if t != null:
					t.suspicion = clampi(t.suspicion + int(f[1]), 0, 100)
				lines.append("의심 %+d" % int(f[1]))
			"scale":
				if t != null:
					t.add_scale(int(f[1]), "사연")
				lines.append("통치 저울 %+d" % int(f[1]))
			"happy":
				if t != null:
					for p: Dictionary in t.book.people:
						t.book.add_memory_text(p, "story_quest", "밤길이 조용해졌다", int(f[1]), QuestBoard.REWARD_MOOD_DAYS)
				lines.append("영지민 기분 %+d" % int(f[1]))
			"flag":
				flags[f[1]] = true
	return lines


## 새벽: 끝낸 사연의 동료의 재주 갈래를 켬 (★은 그대로, C-330). 보고 문장을 notes에 넣음
func dawn(notes: Array[String]) -> void:
	var changed: bool = false
	for story in all():
		if status(story.id) != PROMOTE:
			continue
		state[story.id] = DONE
		var h: Dictionary = hunter_of(story)
		if h.is_empty():
			continue
		if picks.has(story.id):
			h["branch"] = String(picks[story.id])
		changed = true
		notes.append("%s의 재주가 달라졌습니다%s" % [String(h.name), " — " + (story.a_name if String(picks[story.id]) == "a" else story.b_name) if picks.has(story.id) else ""])
	if changed:
		_r()._refresh_hunter_units()
		_r().sync_companions_to_territory()
	check_open()
	notes.append_array(news)
	news.clear()
	if choice_pending() != "":
		notes.append("세바스: 「%s의 일, 어떻게 매듭지을지 정하셔야 합니다.」 (일지 → 사연)" % String(hunter_of(find(choice_pending())).get("name", "")))


## 일지 줄 (서브 퀘스트 ✦ 👤 「사연 · 이름」): [{id, title, line}]
func journal() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for story in active():
		var h: Dictionary = hunter_of(story)
		var line: String = ""
		match status(story.id):
			OPEN:
				line = "낮 준비: %s" % story.prep_text
			READY:
				line = "밤에 %s 영지의 사연 자리로 (%s 파티에 있어야 함)" % [{"west": "서쪽", "east": "동쪽", "south": "남쪽", "north": "북쪽"}.get(story.realm, story.realm), BattleTypes.josa(String(h.get("name", "")), "이", "가")]
			WON:
				line = "선택이 남았어요"
			PROMOTE:
				line = "다음 새벽에 재주가 달라짐"
		out.append({"id": story.id, "title": "✦ 👤 사연 · %s 「%s」" % [String(h.get("name", "")), story.title], "line": line, "tale": story.tale})
	return out


func to_dict() -> Dictionary:
	return {"wins": wins.duplicate(), "state": state.duplicate(), "picks": picks.duplicate(), "flags": flags.duplicate(), "news": news.duplicate()}


func load_dict(d: Dictionary) -> void:
	wins = d.get("wins", {}).duplicate()
	for key: String in wins:
		wins[key] = int(wins[key])
	state = d.get("state", {}).duplicate()
	picks = d.get("picks", {}).duplicate()
	for id: String in state.keys():  # 없어진 사연 (C-330: ★2로 올리기만 하던 둘)의 상태는 버림
		if find(id) == null:
			state.erase(id)
			picks.erase(id)
	flags = d.get("flags", {}).duplicate()
	news.clear()
	for line in d.get("news", []):
		news.append(String(line))
