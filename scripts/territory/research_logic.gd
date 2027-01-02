class_name ResearchLogic
extends RefCounted
## 지하 연구실 (C-154, territory.md 「지하실 지도」 · buildings.md 1장): 세바스가 혼자 연구 나무 (data/research/*.tres)를 한 칸씩.
## 기본 건물 (벌목장 · 채석장 · 식당 · 창고 · 길드)은 연구 없이. 농장은 「농사」 · 대장간은 「대장간 불 피우기」. 연구를 끝내야 나머지 ② · ③ 건물 (BuildUnlocks 조건 "research") · 치료소 2레벨 · 강철 업그레이드 · 효과 2개가 열림.
## 시간은 영지 시계 그대로 (게임 분). 낮 · 저녁은 1분씩, 밤 사냥 동안은 귀환 때 한꺼번에 — 연구는 자기 시계(날 × 1440 + 분)로 따져서 두 번 세지 않음.
## 화면 없이 테스트 (tests/test_territory_logic.gd). 화면은 지하실 지도 · ResearchWindow.

## 하루 = 1440분 (영지 시계 06:00 → 다음 날 06:00)
const DAY_MINUTES: int = 1440

## 지하실이 열렸나 (2일 06:00: 감옥 · 연구대 + 세바스, C-188)
var open: bool = false
## 2막: 정체가 드러남 (저장 안 함, SecretLogic.revealed가 넣어 줌)
var revealed: bool = false
## 지하 연구실 레벨 (2 = 무너진 벽을 재료를 내고 치움: 서가 · 두 번째 작업대. 1승급 칸은 승급과 이 벽이 모두 있어야)
var level: int = 1
## 영지 단계 (TerritoryLogic.stage가 바뀔 때 같이 넣어 줌, 저장 안 함, C-201)
var stage: int = 1
## 끝난 연구: id → true
var done: Dictionary = {}
## 지금 연구 (없으면 "") · 남은 분
var current: String = ""
var left_min: float = 0.0
## 마지막으로 시간을 센 영지 시계 (날 × 1440 + 분). -1 = 아직 안 셈
var clock: int = -1
## 화면이 꺼내 갈 끝난 연구 id (알림 한 줄 · 사건 기록)
var announce: Array[String] = []
## 지하실에 처음 들어감 (세바스 말풍선 한 번)
var visited: bool = false
## 끝난 연구를 아직 연구 창에서 안 봄: 영주 집 · 연구대 위 느낌표. 창을 열면 꺼짐
var unseen: bool = false

## 지금 막 (1막만): ResearchData.act가 이보다 크면 숨김 (C-170 「마력」)
const ACT: int = 1
## 지하실 시설 (C-201, 피 갈래): 시설 → 1 · 2 · 3레벨 연구. 연구가 끝나면 지하실의 정해진 자리에 나타남
const FACILITIES: Dictionary = {
	"jar": ["blood_jar", "blood_jar_2", "blood_jar_3"],
	"altar": ["blood_altar", "blood_altar_2", "blood_altar_3"],
	"ash": ["ash_furnace", "ash_furnace_2", "ash_furnace_3"],
}

## 대장간 연구 (C-280): 여는 것 → 연구 끝 · 「연다」 줄 글. 건물이 아니라 대장간에서 할 수 있는 일을 엶
const SMITHY_OPENS: Dictionary = {
	"smithy_enhance": "장비 강화 +1 ~ +3",
	"steel_weapons": "강철 무기 (칼 · 활 · 마법 도구)",
	"weapon_element": "+3 무기에 속성 (화염 · 은 · 어둠)",
}

static var _all: Dictionary = {}
static var _order: Array[String] = []


## 연구 나무 전부 (id → ResearchData). 처음 쓸 때 data/research/에서 읽음
static func all() -> Dictionary:
	if _all.is_empty():
		for file_name in DirAccess.get_files_at("res://data/research/"):
			var name: String = file_name.trim_suffix(".remap")
			if not name.ends_with(".tres"):
				continue
			var r: ResearchData = load("res://data/research/" + name)
			if r != null and r.act <= ACT:  # 2막 칸 (C-170)은 그리지도 세지도 않음 · 옛 저장에서 끝낸 기록은 남아도 쓰이지 않음
				_all[r.id] = r
		_order.assign(_all.keys())
		_order.sort_custom(func(a: String, b: String) -> bool:
			var ra: ResearchData = _all[a]
			var rb: ResearchData = _all[b]
			return ra.row < rb.row or (ra.row == rb.row and ra.col < rb.col))
	return _all


## 나무 순서 (줄 → 가로 자리)
static func order() -> Array[String]:
	all()
	return _order


static func data(id: String) -> ResearchData:
	return all().get(id, null)


## 앞 칸 중 하나라도 끝났나 (앞 칸이 없으면 true)
func parents_done(id: String) -> bool:
	var r: ResearchData = data(id)
	if r == null:
		return false
	if r.parents.is_empty():
		return true
	for p in r.parents:
		if done.has(p):
			return true
	return false


## 「연구 가능」 딱지: 지하실이 열렸고 · 안 끝났고 · 앞 칸 ✓ · 연구실 레벨 ✓ (재료 · 지금 연구는 안 봄)
func available(id: String) -> bool:
	var r: ResearchData = data(id)
	return r != null and open and not useless(id) and not put_off(id) and not done.has(id) and current != id and parents_done(id) and r.lab_level <= level and r.need_stage <= stage


## 정체가 드러나 쓸모없어진 연구 (소각로 셋: 나그네 피의 의심만 줄임). 이미 끝낸 것은 그대로
func useless(id: String) -> bool:
	return revealed and not done.has(id) and data(id).effect.has("traveler_cut")


## 하던 연구가 쓸모없어졌으면 멈추고 낸 것을 돌려줌. 한 줄 ("" = 없음)
func drop_useless(t: TerritoryLogic) -> String:
	if current == "" or not useless(current):
		return ""
	var r: ResearchData = data(current)
	for key: String in r.cost:
		t.gain(key, int(r.cost[key]))
	current = ""
	left_min = 0.0
	return "세바스: 「%s」 연구는 접었습니다. 태워 없앨 소문이 없으니까요. (낸 것을 모두 돌려받음)" % r.display_name


## 「연구하기」가 초록인가: 연구 가능 + 재료 다 있음 + 지금 다른 연구 없음
func can_start(t: TerritoryLogic, id: String) -> bool:
	return available(id) and current == "" and t.can_pay(data(id).cost)


## 시작: 재료를 한꺼번에 냄 (취소 없음). 됐으면 true
func start(t: TerritoryLogic, id: String) -> bool:
	if not can_start(t, id):
		return false
	_sync(t)
	if int(data(id).cost.get("gold", 0)) > 0:
		t.wages.tag("spent", "연구")  # 새벽 결산 창 (C-193)
	t.pay(data(id).cost)
	current = id
	left_min = float(data(id).hours * 60)
	return true


## 지금 연구의 진행 (0 ~ 1)
func progress() -> float:
	if current == "":
		return 0.0
	var total: float = float(data(current).hours * 60)
	return clampf(1.0 - left_min / total, 0.0, 1.0)


## 영지 시계가 갔음 (work_until · 저녁 1분마다 · night_work 때): 지난번 뒤로 흐른 분만큼 진행
func sync(t: TerritoryLogic, minute_of_day: int = -1) -> void:
	var now: int = t.day * DAY_MINUTES + (t.minute if minute_of_day < 0 else minute_of_day)
	if clock < 0 or now < clock:
		clock = now
		return
	var passed: int = now - clock
	clock = now
	if passed > 0:
		advance(t, float(passed))


func _sync(t: TerritoryLogic) -> void:
	sync(t)


## 방향 재료 (C-320): 모자라면 다른 방향 것 SWAP_COST개를 하나로 바꿔 씀. 한 방향을 늦게 가도 연구가 안 막힘
const SWAP_MATS: Array[String] = ["beast_sinew", "ledger_scrap", "faded_scripture", "ore_husk"]
const SWAP_COST: int = 2


## 이 연구에 모자란 방향 재료 하나를 만들 때 낼 것: {want, pay: {재료: 수}}. 바꿀 수 없으면 {}.
## 가장 많이 남은 것부터 (이 연구에 쓸 몫은 남겨 둠)
func swap_offer(t: TerritoryLogic, id: String) -> Dictionary:
	var cost: Dictionary = data(id).cost
	for want: String in cost:
		if not SWAP_MATS.has(want) or t.amount_of(want) >= int(cost[want]):
			continue
		var spare: Dictionary = {}
		for mat: String in SWAP_MATS:
			if mat != want:
				spare[mat] = maxi(t.amount_of(mat) - int(cost.get(mat, 0)), 0)
		var pay: Dictionary = {}
		for i in SWAP_COST:
			var best: String = ""
			for mat: String in spare:
				if int(spare[mat]) > 0 and (best == "" or int(spare[mat]) > int(spare[best])):
					best = mat
			if best == "":
				return {}
			spare[best] = int(spare[best]) - 1
			pay[best] = int(pay.get(best, 0)) + 1
		return {"want": want, "pay": pay}
	return {}


func swap(t: TerritoryLogic, id: String) -> bool:
	var offer: Dictionary = swap_offer(t, id)
	if offer.is_empty() or not t.can_pay(offer.pay):
		return false
	t.pay(offer.pay)
	t.gain(String(offer.want), 1)
	return true


## 분만큼 진행. 끝나면 열림 (BuildUnlocks가 다음 검사 때 건물을 엶) + 알림
func advance(t: TerritoryLogic, minutes: float) -> void:
	if current == "" or minutes <= 0.0:
		return
	left_min -= minutes
	if left_min > 0.0:
		return
	var id: String = current
	done[id] = true
	current = ""
	left_min = 0.0
	unseen = true
	announce.append(id)
	t.events.append(finish_line(id))


## 건물이 먼저 열릴 수 있는 연구 (서장 안전장치 · 옛 저장): 열린 건물 → 끝난 것으로 치는 연구. 열린 건물의 연구가 나무에 남지 않게
const OPENED_STUDY: Dictionary = {"farm": "farming", "smithy": "bellows", "bathhouse": "hot_water"}
## 없앤 연구와 그 값: 옛 저장의 끝낸 기록은 버리고, 하던 중이면 멈추고 재료를 돌려줌
const REMOVED: Dictionary = {"ledger": {"ledger_scrap": 4}, "checkup": {"faded_scripture": 8},
	"guestroom": {"gold": 45, "wood": 30, "stone": 30, "plank": 15, "ledger_scrap": 8}}


## 이미 열린 농장 · 대장간 · 목욕탕의 연구를 끝난 것으로 (하던 중이면 그 자리에서 끝남)
func settle_opened(t: TerritoryLogic) -> void:
	for building: String in OPENED_STUDY:
		var id: String = OPENED_STUDY[building]
		if done.has(id) or not t.unlocks.opened.has(building):
			continue
		done[id] = true
		if current == id:
			current = ""
			left_min = 0.0


## 불러온 저장을 지금 나무에 맞춤: 없앤 연구를 하던 중이었으면 재료를 돌려줌 · 이미 열린 건물의 연구는 끝난 것으로
func settle_loaded(t: TerritoryLogic, saved: Dictionary) -> void:
	var refund: Dictionary = REMOVED.get(String(saved.get("current", "")), {})
	for key: String in refund:
		t.gain(key, int(refund[key]))
	settle_opened(t)


## 나무에서 뺀 연구인가 (자료는 옛 저장 때문에 남김)
static func hidden(id: String) -> bool:
	return (load("res://data/territory/rules.tres") as TerritoryRules).act1_hidden_research.has(id)


## 지금 막에서 할 수 없는 연구인가: 2 · 3승급 칸 (잠긴 채 보임) · 나무에서 뺀 것
static func put_off(id: String) -> bool:
	var rules: TerritoryRules = load("res://data/territory/rules.tres")
	return data(id).need_stage > rules.act1_last_stage or hidden(id)


## 연구 창에 그릴까: 나무에서 뺀 것도 이미 끝냈거나 연구 중이면 보임
func shown(id: String) -> bool:
	return not hidden(id) or done.has(id) or current == id


## 승급을 기다리는 칸의 말: 「2승급 뒤」 (3단계 = 2승급)
static func rank_text(need_stage: int) -> String:
	return "%d승급 뒤" % (need_stage - 1)


## 잠긴 까닭 (연구 창의 칸, "" = 안 잠김): 승급 → 벽 → 앞 연구 차례로
func lock_text(id: String) -> String:
	var r: ResearchData = data(id)
	if useless(id):
		return "소용없음"
	if r.need_stage > stage:
		return rank_text(r.need_stage)
	if r.lab_level > level:
		return "무너진 벽"
	return "" if parents_done(id) else "앞 연구"


## 「연구 끝: 선술집 열기 — 새 건물: 선술집」 (건물이 없으면 하는 일)
static func finish_line(id: String) -> String:
	var r: ResearchData = data(id)
	if SMITHY_OPENS.has(r.opens_upgrade):
		return "연구 끝: %s — 대장간: %s" % [r.display_name, SMITHY_OPENS[r.opens_upgrade]]
	var names: Array[String] = []
	for b in r.opens_building:
		names.append(TerritoryLogic.building_data(b).display_name)
	var tail: String = " — 새 건물: " + " · ".join(names) if not names.is_empty() else (" — 집 올리기: " + r.note if r.lane == "home" else (" — 지하실: " + r.note if r.lane == "blood" else (" — " + r.note if not r.effect.is_empty() else "")))
	return "연구 끝: %s%s" % [r.display_name, tail]


## 효과 값 (끝난 연구의 effect 키 합): blood_cap · altar_level · night_party_max_hp_pct · yield_건물 (그 건물이 만드는 양 +%) …
func effect(key: String) -> int:
	var n: int = 0
	for id: String in done:
		var r: ResearchData = data(id)
		if r != null:
			n += int(r.effect.get(key, 0))
	return n


## 지하실 시설 레벨 0 ~ 3 (0 = 아직 없음, C-201)
func facility_level(facility: String) -> int:
	var n: int = 0
	for id: String in FACILITIES[facility]:
		if not done.has(id):
			break
		n += 1
	return n


## 그 시설의 지금 연구 칸 (level 0이면 첫 칸) · 다음 칸 (없으면 null)
static func facility_data(facility: String, at_level: int) -> ResearchData:
	var ids: Array = FACILITIES[facility]
	return data(ids[at_level - 1]) if at_level >= 1 and at_level <= ids.size() else null


## 업그레이드 열림 (steel_upgrades · clinic_lv2): 그 연구가 끝났나
func upgrade_open(key: String) -> bool:
	for id: String in done:
		var r: ResearchData = data(id)
		if r != null and r.opens_upgrade == key:
			return true
	return done.has(_stand_in(key))


## 여는 연구를 2막으로 미룬 업그레이드를 1막에서 대신 여는 연구 ("" = 없음, act1_opens_by)
static func _stand_in(key: String) -> String:
	var by: String = String((load("res://data/territory/rules.tres") as TerritoryRules).act1_opens_by.get(key, ""))
	return by if by != "" and order().any(func(id: String) -> bool: return data(id).opens_upgrade == key and put_off(id)) else ""


## 1막에는 열 수 없는 업그레이드인가 (화면에서 뺌): 여는 연구가 2막이고 대신할 것도 없음
func later_act(key: String) -> bool:
	return not upgrade_open(key) and _stand_in(key) == "" and order().any(func(id: String) -> bool: return data(id).opens_upgrade == key and put_off(id))


## 그 업그레이드를 여는 연구 이름 (툴팁)
static func upgrade_research(key: String) -> String:
	if _stand_in(key) != "":
		return data(_stand_in(key)).display_name
	for id: String in order():
		if data(id).opens_upgrade == key:
			return data(id).display_name
	return ""


## 그 업그레이드가 아직이면 까닭 「연구 「장비 강화」 필요」, 열렸으면 "" (대장간, C-280)
func need_text(key: String) -> String:
	return "" if upgrade_open(key) else "연구 「%s」 필요" % upgrade_research(key)


## 옛 저장 (C-280 전): 이미 하던 것은 빼앗지 않음. 강화한 장비 → 담금질 · 다 지은 제련소 → 강철 단조 · 속성 붙은 무기 → 속성 새김 (앞 칸은 안 건드림)
func from_before_smithy(t: TerritoryLogic, gear: Array[Dictionary]) -> void:
	if gear.any(func(g: Dictionary) -> bool: return int(g.plus) > 0):
		done["temper"] = true
	if t.count_built("smelter") > 0:
		done["steel_forge"] = true
	if gear.any(func(g: Dictionary) -> bool: return String(g.element) != ""):
		done["rune_etch"] = true


## 지하실을 엶 (2일 06:00 · 옛 저장)
func open_cellar(t: TerritoryLogic) -> void:
	if open:
		return
	open = true
	clock = t.day * DAY_MINUTES + t.minute


## 연구 칸이 여는 건물 · 업그레이드 · 효과 한 줄 (연구 창 「연다」 줄)
static func opens_text(id: String) -> String:
	var r: ResearchData = data(id)
	var parts: Array[String] = []
	for b in r.opens_building:
		parts.append(TerritoryLogic.building_data(b).display_name)
	match r.opens_upgrade:
		"steel_upgrades":
			parts.append("강철 업그레이드")
			if _stand_in("steel_weapons") == id:
				parts.append(SMITHY_OPENS.steel_weapons)
		"clinic_lv2":
			parts.append("치료소 → 병원")
		"smithy_enhance", "steel_weapons", "weapon_element":
			parts.append(SMITHY_OPENS[r.opens_upgrade])
	if r.note != "" and r.opens_building.is_empty() and r.opens_upgrade == "":
		parts.append(r.note)
	return " · ".join(parts)


func _mark_with_parents(id: String) -> void:
	if done.has(id):
		return
	done[id] = true
	if not parents_done(id):
		_mark_with_parents(String(data(id).parents[0]))


func to_dict() -> Dictionary:
	return {"open": open, "level": level, "done": done.keys(), "current": current, "left_min": left_min, "clock": clock, "visited": visited, "unseen": unseen,
		"smithy_research": true}  # C-280 뒤의 저장 (없으면 RunState.from_dict가 from_before_smithy)


func load_dict(d: Dictionary) -> void:
	open = bool(d.get("open", false))
	level = int(d.get("level", 1))
	done.clear()
	for k in d.get("done", []):
		if not REMOVED.has(String(k)):
			done[String(k)] = true
	current = String(d.get("current", ""))
	left_min = float(d.get("left_min", 0.0))
	if current != "" and data(current) == null:  # 옛 저장에서 하던 2막 칸 (C-170 「마력」) · 없앤 칸: 멈춤
		current = ""
		left_min = 0.0
	if current != "":  # 연구 시간이 짧아졌으면 그만큼만 남음
		left_min = minf(left_min, float(data(current).hours * 60))
	clock = int(d.get("clock", -1))
	visited = bool(d.get("visited", false))
	unseen = bool(d.get("unseen", false))


## 지금 「연구하기」가 초록인 칸이 하나라도 있나 (할 일 상자 「세바스가 지하에서 놀고 있어요」)
func any_startable(t: TerritoryLogic) -> bool:
	if not open or current != "":
		return false
	for id: String in order():
		if can_start(t, id):
			return true
	return false


## 연구대로 불러야 하나 (느낌표): 끝난 연구를 아직 안 봤거나, 연구대가 비었는데 지금 시작할 연구가 있음
func calls(t: TerritoryLogic) -> bool:
	return open and (unseen or any_startable(t))


## 남은 시간 (시간, 올림) — 배지 「연구 · 아픈 사람 돌보기 5h」
func hours_left() -> int:
	return ceili(left_min / 60.0)
