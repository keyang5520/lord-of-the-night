class_name BuildUnlocks
extends RefCounted
## 재료를 따라 건물이 열림 (C-148, buildings.md 1장 「열림 사슬」).
## 건물 데이터의 unlock_by · unlock_arg (조건 종류 · 값)를 보고, 한 판에 한 번 채우면 그 건물이 계속 열려 있음 (자원을 다 써도 안 잠김).
## 기록: 처음 얻은 자원 · 한 번이라도 쌓인 최대치 · 사건 (첫 요리 · 첫 귀환 · 송곳니) · 런이 넣는 수 (동료). 열린 건물 · 「새로」 점.
## 화면은 announce를 꺼내 알림 · 세바스 한 줄을 띄움.

## 새 이야기 (C-308, TerritoryLogic.realm_money): 연구가 아니라 8일 아침에 저절로 열리는 건물. 그 전엔 짓기 목록에 잠긴 채 보임
const REALM_BUILDINGS: Array[String] = ["quest_board", "tax_office"]

## 이름표 (짓기 목록 · 툴팁의 묶음 이름일 뿐, 규칙은 조건만 봄)
const LABELS: Array[String] = ["", "① 살아남기", "② 다듬기", "③ 돌의 성"]
## 조건 → 이름표 번호
const LABEL_OF: Dictionary = {"start": 0, "first_cook": 1, "night_return": 1, "residents": 2, "first_prisoner": 2, "companions": 2, "fang": 2,
	"res_peak": 3, "stage": 3, "level": 3}
const LABEL_RES: Dictionary = {"wood": 1, "stone": 1, "plank": 2, "brick": 2, "ore": 2, "mana_ore": 2, "steel": 3, "flour": 3, "mana_stone": 3, "alch_oil": 3}
## 「다음 고리」 판단 (짓기 목록에 회색으로 보이나): 조건을 채우는 데 필요한 건물. 없으면 늘 보임
const NEEDS_RES: Dictionary = {"plank": "sawmill", "brick": "brick_kiln", "ore": "mine", "steel": "smelter", "flour": "mill", "mana_stone": "mana_grinder"}
const NEEDS_PEAK: Dictionary = {"ore": "mine", "grain": "farm"}
## 세바스 한 줄 (가안, writer가 다듬음): 조건 키 → 말. 처음 한 번
const SEBAS: Dictionary = {
	"first_res:wood": "나무가 들어왔습니다. 쌓아 둘 곳부터 마련하시지요.",
	"first_res:stone": "돌이군요. 무거운 건 인간들이 나르면 됩니다.",
	"research:home_expand_1": "두 사람이 살 집입니다. 인간은 붙어 살면 덜 울더군요.",  # C-188
	"research:mass_housing": "여관입니다. 한 지붕에 넷. 시끄럽겠습니다만, 싸게 먹힙니다.",
	"research:farming": "씨를 뿌리면 곡식이 난답니다. 인간의 지혜란 놀랍지요.",  # C-204
	"research:forage": "숲에 먹을 것이 널렸더군요. 인간은 많이 먹으니까요.",  # C-180: 먹거리 연구
	"research:trade": "장사꾼 셈법까지 익혔습니다. 가게 하나면 금화가 제 발로 걸어 들어오겠지요.",  # C-189
	"realm": "이제 정식 영지입니다. 장부소에서 판 돈을 적고, 게시판에는 부탁을 붙이시지요.",  # C-308
	"first_prisoner": "…본보기가 필요하시다면.",
	"level:herb_hut:2": "치료소가 비좁습니다. 제대로 된 병원을 지을 때입니다.",
}
## 설계도 알림의 키 머리 (C-307)
const BLUEPRINT_KEY: String = "blueprint:"
## 서장 안전장치: 서장 단계 → 그 단계가 지으라고 하는 건물 (그 단계가 되면 조건과 상관없이 엶). 농장은 연구 「농사」로 (C-204), 새 이야기 3일엔 연구가 덜 끝났어도 (C-285)
const STEP_BUILDINGS: Dictionary = {"p_hut": ["hovel"], "p_lumber": ["lumber_yard"], "p_canteen": ["canteen"], "p_storage": ["storehouse"],
	"p_guild": ["hunters_guild"], "p_smithy": ["smithy"], "p_field": ["farm"]}
## 옛 저장 (C-148 전): 영지 2단계에 열리던 2차 생산 · 3일까지 지을 수 있던 건물 · 날짜로 열리던 건물
const OLD_STAGE2: Array[String] = ["smelter", "mana_grinder", "mill", "bakery", "mana_plant", "alchemy_lab", "hospital", "bathhouse", "big_house", "plaza", "lord_statue"]
const OLD_EARLY: Array[String] = ["hovel", "house", "dormitory", "canteen", "farm", "fishing_hut", "hunting_lodge", "well", "lumber_yard", "quarry", "mine",
	"storehouse", "forager_hut", "sawmill", "brick_kiln", "flowerbed", "fountain", "hunters_guild"]
const OLD_OPEN_DAY: Dictionary = {"flowerbed": 2, "stable": 5, "quest_board": 4, "smithy": 5, "gallows": 5}

## 처음 얻은 자원 (재고 · 마법 재료 모두): 자원 → true
var got: Dictionary = {}
## 한 번이라도 쌓인 최대치: 자원 → 수
var peak: Dictionary = {}
## 한 번 일어난 일: first_cook · night_return · fang → true
var events: Dictionary = {}
## 런이 넣는 수 (영지 밖 정보): companions → 수
var counts: Dictionary = {}
## 열린 건물: 건물 id → true
var opened: Dictionary = {}
## 「새로」 점 (짓기 목록에서 한 번 눌러 보면 사라짐): 건물 id → true
var fresh: Dictionary = {}
## 화면이 꺼내 갈 새 열림: [{ids: [건물 id], key: 조건 키, sebas: 말}]
var announce: Array[Dictionary] = []
## 승급 진행 줄을 보일까 (대장간을 처음 완공한 뒤)
var stage_line: bool = false
## 지난 검사 때 가진 재료 아이템 (저장 안 함: 새 게임 · 불러오기 때 지금 가진 것으로)
var _items_seen: Dictionary = {}
## 조건 데이터 (건물 id → BuildingData, 사슬 안 건물만). 처음 쓸 때 읽음
static var _chain: Dictionary = {}


static func chain() -> Dictionary:
	if _chain.is_empty():
		for file_name in DirAccess.get_files_at("res://data/buildings/"):
			var id: String = file_name.trim_suffix(".remap").trim_suffix(".tres")
			if not file_name.trim_suffix(".remap").ends_with(".tres"):
				continue
			var data: BuildingData = load("res://data/buildings/%s.tres" % id)
			if data != null and data.unlock_by != "":
				_chain[id] = data
	return _chain


## 지금 가진 재료 아이템을 기준으로 (이보다 늘어야 「얻음」)
func baseline(t: TerritoryLogic) -> void:
	_items_seen = t.items.duplicate()


## 새 게임: 처음부터 열린 건물 (start)
func start_new() -> void:
	opened.clear()
	for id: String in chain():
		if (chain()[id] as BuildingData).unlock_by == "start":
			opened[id] = true


## 자원이 들어옴 (Logistics._put이 부름): 처음 얻음 · 최대치
func note_res(res: String, total: int) -> void:
	if total <= 0:
		return
	got[res] = true
	if total > int(peak.get(res, 0)):
		peak[res] = total


## 한 번 일어난 일 (first_cook · night_return · fang)
func note(event: String) -> void:
	events[event] = true


## 사슬 안 건물이면 조건 키 ("first_res:wood"), 사슬 밖이면 ""
static func key_of(data: BuildingData) -> String:
	if data == null or data.unlock_by == "":
		return ""
	return data.unlock_by if data.unlock_arg == "" else "%s:%s" % [data.unlock_by, data.unlock_arg]


## 그 건물이 열려 있나 (사슬 밖 건물은 늘 true — 단계 · 설계도는 따로)
func is_open(id: String) -> bool:
	return not chain().has(id) or opened.has(id)


## 조건을 지금 채웠나
func met(t: TerritoryLogic, data: BuildingData) -> bool:
	var arg: String = data.unlock_arg
	if realm_locked(t, data.id):
		return t.day >= t.wages.realm_day()
	match data.unlock_by:
		"start":
			return true
		"first_res":
			return got.has(arg)
		"res_peak":
			return int(peak.get(arg.get_slice(":", 0), 0)) >= int(arg.get_slice(":", 1))
		"built":
			return _built_level(t, arg) >= 1
		"level":
			return _built_level(t, arg.get_slice(":", 0)) >= int(arg.get_slice(":", 1))
		"first_cook", "night_return", "fang":
			return events.has(data.unlock_by)
		"first_prisoner":
			return events.has("first_prisoner") or (t.castle != null and not t.castle.prisoners.is_empty())
		"residents":
			return t.book.population() >= int(arg)
		"companions":
			return int(counts.get("companions", 0)) >= int(arg)
		"stage":
			return t.stage >= int(arg)
		"research":  # 지하 연구실 (C-154): 그 연구가 끝났나
			return t.research.done.has(arg)
	return false


## 새 이야기에서 날짜로 열리는 건물인가 (C-308)
static func realm_locked(t: TerritoryLogic, id: String) -> bool:
	return t != null and t.realm_money and REALM_BUILDINGS.has(id)


## 그 종류 완공된 건물 중 가장 높은 레벨 (없으면 0)
static func _built_level(t: TerritoryLogic, id: String) -> int:
	var best: int = 0
	for b in t.buildings:
		if b.id == id and int(b.get("days_left", 0)) == 0 and String(b.get("ruin", "")) == "":
			best = maxi(best, int(b.get("level", 1)))
	return best


## 조건을 다시 보고 새로 열린 건물 id 목록 (없으면 빈 목록). 열리면 「새로」 점 · announce에 한 묶음 (조건마다)
func check(t: TerritoryLogic) -> Array[String]:
	for res: String in t.items:  # 재료 아이템은 items에 바로 넣는 길도 있어서 (밤 전리품 · 상점), 지난번보다 늘었으면 얻은 것
		var n: int = int(t.items[res])
		if n > int(_items_seen.get(res, 0)):
			note_res(res, n)
	_items_seen = t.items.duplicate()
	if t.castle != null and not t.castle.prisoners.is_empty():
		events["first_prisoner"] = true
	if not stage_line and _built_level(t, "smithy") >= 1:
		stage_line = true
	var fresh_ids: Array[String] = []
	var by_key: Dictionary = {}
	for id: String in chain():
		if opened.has(id):
			continue
		var data: BuildingData = chain()[id]
		if not met(t, data):
			continue
		opened[id] = true
		fresh[id] = true
		fresh_ids.append(id)
		var key: String = key_of(data) if not realm_locked(t, id) else "realm"
		var list: Array = by_key.get(key, [])
		list.append(id)
		by_key[key] = list
	for key: String in by_key:
		var ids: Array[String] = []
		ids.assign(by_key[key])
		ids.sort()
		announce.append({"ids": ids, "key": key, "sebas": String(SEBAS.get(key, ""))})
	return fresh_ids


## 서장 단계가 지으라고 하는 건물은 그 단계가 되면 엶 (이미 열렸으면 그대로). 새로 연 건물 목록
func open_for_step(step_id: String) -> Array[String]:
	var list: Array[String] = []
	for id: String in STEP_BUILDINGS.get(step_id, []):
		if not opened.has(id):
			opened[id] = true
			fresh[id] = true
			list.append(id)
	if not list.is_empty():
		announce.append({"ids": list, "key": "step:" + step_id, "sebas": ""})
	return list


## 설계도를 얻음 (C-307): 다른 새 건물처럼 「새로」 기록 · 아침 알림 (화면이 누르면 짓기 목록이 열리는 카드로)
func note_blueprint(id: String) -> void:
	fresh[id] = true
	announce.append({"ids": [id], "key": BLUEPRINT_KEY + id, "sebas": "설계도를 책상에 펼쳐 두었습니다. 인부들이 벌써 자를 들고 서성입니다."})


## 짓기 목록에 회색으로 보일 「다음 고리」인가 (안 열린 사슬 건물 중): 조건을 채울 길이 지금 열려 있는 것 + 승급 것.
## 연구로 열리는 건물 (C-154)은 그 연구가 「연구 가능」이거나 연구 중일 때만 (지하실이 열리기 전엔 안 보임)
func is_next(data: BuildingData, t: TerritoryLogic = null) -> bool:
	if data == null or not chain().has(data.id) or opened.has(data.id):
		return false
	if realm_locked(t, data.id):
		return true
	var arg: String = data.unlock_arg
	match data.unlock_by:
		"research":
			return t != null and (t.research.available(arg) or t.research.current == arg)
		"first_res":
			return not NEEDS_RES.has(arg) or _can_build(String(NEEDS_RES[arg]))
		"res_peak":
			var res: String = arg.get_slice(":", 0)
			return not NEEDS_PEAK.has(res) or _can_build(String(NEEDS_PEAK[res]))
		"built":
			return _can_build(arg)
		"level":
			return _can_build(arg.get_slice(":", 0))
		"companions":
			return _can_build("hunters_guild")
	return true


func _can_build(id: String) -> bool:
	return is_open(id)


## 잠긴 까닭 한 줄 (툴팁 · 회색 칸). 열려 있으면 ""
func lock_line(t: TerritoryLogic, id: String) -> String:
	if is_open(id):
		return ""
	if realm_locked(t, id):
		return "감찰이 끝나고 %d일 아침에 저절로 열립니다" % t.wages.realm_day()
	var data: BuildingData = chain()[id]
	var arg: String = data.unlock_arg
	match data.unlock_by:
		"first_res":
			return "%s 처음 %s 열립니다" % [josa(TerritoryLogic.resource_name(arg), "을", "를"), "만들면" if arg in ["plank", "brick", "steel", "flour", "mana_stone"] else "얻으면"]
		"res_peak":
			var res: String = arg.get_slice(":", 0)
			return "%s 한 번이라도 %s개 쌓이면 열립니다 (지금까지 %d)" % [josa(TerritoryLogic.resource_name(res), "이", "가"), arg.get_slice(":", 1), int(peak.get(res, 0))]
		"built":
			return "%s 처음 지으면 열립니다" % josa(_name(arg), "을", "를")
		"level":
			return "%s %s레벨로 올리면 열립니다" % [josa(_name(arg.get_slice(":", 0)), "을", "를"), arg.get_slice(":", 1)]
		"first_cook":
			return "식당에서 처음 요리가 나오면 열립니다"
		"night_return":
			return "첫 밤 사냥에서 돌아오면 열립니다"
		"residents":
			return "영지민 %s명이 되면 열립니다 (지금 %d)" % [arg, t.book.population()]
		"first_prisoner":
			return "처음 포로를 잡으면 열립니다"
		"companions":
			return "동료가 %s명이 되면 열립니다 (지금 %d)" % [arg, int(counts.get("companions", 0))]
		"fang":
			return "잿빛 송곳니를 쓰러뜨리면 열립니다"
		"stage":
			return "승급 의식 뒤에 열립니다"
		"research":
			var r: ResearchData = ResearchLogic.data(arg)
			return "지하 연구실: 「%s」 연구 뒤에 열립니다" % (r.display_name if r != null else arg)
	return "아직 열리지 않았습니다"


## 이름표 (① 살아남기 …). 사슬 밖이면 ""
static func label_of(data: BuildingData) -> String:
	if data == null or data.unlock_by == "":
		return ""
	var i: int = int(LABEL_RES.get(data.unlock_arg, 2)) if data.unlock_by == "first_res" else int(LABEL_OF.get(data.unlock_by, 2))
	if data.unlock_by == "built":
		i = 2
	if data.unlock_by == "research":  # 연구 (C-154): 1층 칸은 ② 다듬기, 무너진 벽 뒤 칸은 ③ 돌의 성
		var r: ResearchData = ResearchLogic.data(data.unlock_arg)
		i = 3 if r != null and r.lab_level >= 2 else 2
	return LABELS[i]


## 받침에 맞는 조사를 붙임 (「돌을」 · 「나무를」)
static func josa(word: String, with_final: String, without_final: String) -> String:
	if word == "":
		return word
	var code: int = word.unicode_at(word.length() - 1) - 0xAC00
	var has_final: bool = code >= 0 and code < 11172 and code % 28 != 0
	return word + (with_final if has_final else without_final)


## 모든 사슬 건물을 엶 (테스트 영지 · 규칙 테스트)
func open_all() -> void:
	for id: String in chain():
		opened[id] = true


static func _name(id: String) -> String:
	var data: BuildingData = TerritoryLogic.building_data(id)
	return data.display_name if data != null else id


## 옛 저장 (C-148 전, 「열린 건물」이 없음): 옛 규칙으로 그 날짜 · 단계에 열려 있던 건물 + 지금 영지에 있는 건물을 모두 엶. 처음 얻은 자원은 지금 가진 것으로
func from_old_save(t: TerritoryLogic) -> void:
	opened.clear()
	var first_days: bool = t.first_days and t.day <= t.rules.inspection_day
	for id: String in chain():
		var data: BuildingData = chain()[id]
		var stage_need: int = 2 if OLD_STAGE2.has(id) else 1
		var ok: bool = t.stage >= stage_need and t.day >= int(OLD_OPEN_DAY.get(id, 0))
		if first_days and not OLD_EARLY.has(id):
			ok = false
		if ok or data.unlock_by == "start":
			opened[id] = true
	for b in t.buildings:
		if chain().has(String(b.id)):
			opened[String(b.id)] = true
	for res: String in t.logistics.stock_of:
		note_res(res, t.logistics.stock(res))
	for res: String in t.items:
		note_res(res, int(t.items[res]))


func to_dict() -> Dictionary:
	return {"got": got.keys(), "peak": peak.duplicate(), "events": events.keys(), "counts": counts.duplicate(), "opened": opened.keys(), "fresh": fresh.keys(), "stage_line": stage_line,
		"blueprint_news": announce.filter(func(a: Dictionary) -> bool: return String(a.key).begins_with(BLUEPRINT_KEY)).map(func(a: Dictionary) -> String: return String(a.ids[0]))}


func load_dict(d: Dictionary) -> void:
	got.clear()
	peak.clear()
	events.clear()
	opened.clear()
	fresh.clear()
	for k in d.get("got", []):
		got[String(k)] = true
	for k in (d.get("peak", {}) as Dictionary):
		peak[String(k)] = int(d.peak[k])
	for k in d.get("events", []):
		events[String(k)] = true
	counts = (d.get("counts", {}) as Dictionary).duplicate()
	for k in d.get("opened", []):
		opened[String(k)] = true
	for k in d.get("fresh", []):
		fresh[String(k)] = true
	announce.clear()
	for k in d.get("blueprint_news", []):  # 새벽에 받고 아침 화면을 보기 전에 저장한 설계도 알림 (C-307)
		note_blueprint(String(k))
	stage_line = bool(d.get("stage_line", false))
