class_name ReasonEvents
extends RefCounted
## 영지를 키울 이유 사건 (C-138, day-events.md 3장 · merchant.md · buildings.md 영주 집):
## 6일 「우물 옆 기침」 · ⚑ 뒤 첫 장날 「큰길 봉쇄」 → 임시 장날 · 영주 집 레벨 유품 · ⚑ 3칸 방어 권유

## 영주 집 레벨 (= 영지 단계)마다 붉은달 성의 유품 (글 장면 id, data/scenes/)
const RELICS: Dictionary = {2: "relic_diary_first", 3: "relic_sword", 4: "relic_diary_last"}
const RELIC_NAMES: Dictionary = {2: "어머니의 일기 첫 장", 3: "어린 카시안의 목검", 4: "일기 마지막 장"}

## 우물 옆 기침: "" 아직 · "clinic" 서두름 (짓는 중) · "sebas" · "ignore" · "had" 이미 치료소 · "built" 서두른 치료소 완공
var cough: String = ""
## ⚑ (C-134)가 지도에 나왔나 (RunState가 새벽에 알려 줌)
var baron_seen: bool = false
## 큰길 봉쇄: "" 아직 · "on" 막힘 (할 일 「큰길 열기」) · "open" 열림 (임시 장날 잡음) · "done"
var blockade: String = ""
## 임시 장날 (그 날, 0 = 없음)
var temp_market_day: int = 0
## 이미 본 유품 (영주 집 레벨)
var relics_seen: Array[int] = []
## 보여 줄 차례인 유품 (영지 화면이 글 장면으로 띄우고 지움)
var relic_queue: Array[int] = []
## ⚑ 3칸 방어 권유를 영지 화면에서 띄울 차례 (한 번)
var defense_advice: String = ""

## 새 이야기 8일의 선발대 (C-260): "" 해당 없음 · "wait" 오늘 밤 옴 · "held" 막음 · "lost" 못 막음. 장날은 이것만 봄
var vanguard: String = ""

var _t: WeakRef


func _init(territory: TerritoryLogic) -> void:
	_t = weakref(territory)


func _terr() -> TerritoryLogic:
	return _t.get_ref() as TerritoryLogic


func _has_clinic(built_only: bool) -> bool:
	for b in _terr().buildings:
		if String(b.id) == "herb_hut" and (not built_only or _terr().is_on(b)):
			return true
	return false


# ── ① 우물 옆 기침 (6일) ──

func cough_due(day: int) -> bool:
	return not TerritoryRules.act_off("cough") and cough == "" and day == _terr().rules.reason_cough_day


## 이미 치료소가 있으면 고르지 않고 지나감 → 문장 (없으면 "")
func cough_auto() -> String:
	if not _has_clinic(true):
		return ""
	cough = "had"
	var r: TerritoryRules = _terr().rules
	for p in _terr().book.people:
		_terr().book.add_memory_text(p, "cough_clinic", "치료소가 있어 다행", r.reason_cough_had_mood, r.reason_cough_days)
	return "우물 옆 기침 — 역병 마을이었다는 소문이 돌았지만, 다행히 치료소가 있었다. (기분 +%d)" % r.reason_cough_had_mood


## 고르기: clinic (치료소를 서두른다 → 지으면 기분 +) · sebas · ignore (기분 −)
func choose_cough(choice: String) -> String:
	if cough != "":
		return ""
	cough = choice
	var r: TerritoryRules = _terr().rules
	match choice:
		"clinic":
			return "세바스: 치료소 자리를 봐 두겠습니다. 지어지면 사람들이 안심하겠지요."
		"sebas":
			return "세바스: 「우물물을 끓여 먹으면 됩니다.」 기침 소리가 잦아들었다."
		_:
			for p in _terr().book.people:
				_terr().book.add_memory_text(p, "cough_ignored", "기침을 모른 척함", -r.reason_cough_mood, r.reason_cough_days)
			return "기침 소리를 못 들은 척했다. 우물가 수군거림이 길어진다. (기분 −%d)" % r.reason_cough_mood


## 서두른 치료소가 다 지어졌으면 기분 + (매일 아침 확인)
func check_clinic_built(lines: Array[String]) -> void:
	if cough != "clinic" or not _has_clinic(true):
		return
	cough = "built"
	var r: TerritoryRules = _terr().rules
	for p in _terr().book.people:
		_terr().book.add_memory_text(p, "cough_clinic", "치료소가 생겼다", r.reason_cough_mood, r.reason_cough_days)
	lines.append("치료소가 문을 열었습니다. 우물가 기침 소문이 가라앉았습니다. (기분 +%d)" % r.reason_cough_mood)


# ── ② 큰길 봉쇄 ──

## 장날 목록: 새 이야기는 둘째 장이 10일 (C-260)
func market_days() -> PackedInt32Array:
	return _terr().rules.market_days


## 오늘 장날이 막혔나 (⚑ 뒤 첫 장날)
func market_blocked(day: int) -> bool:
	return blockade == "on" and market_days().has(day) and temp_market_day != day


## 아침: ⚑가 나온 뒤 첫 장날이면 봉쇄 (상점이 있을 때만 장날이 있음) → 문장
func start_day(day: int, lines: Array[String]) -> void:
	var t: TerritoryLogic = _terr()
	check_clinic_built(lines)
	if blockade == "" and baron_seen and not t.secret.baron_gone and t.shop.built() and market_days().has(day) and vanguard != "held":
		blockade = "on"
		lines.append("남작이 큰길을 막았습니다. 상인이 안 옵니다.")
		lines.append("세바스: 식량은 우리 손으로 키우셔야겠습니다. 밭 · 농장을 늘려 두시지요.")
	if blockade == "open" and temp_market_day == day:
		blockade = "done"
		lines.append("큰길이 열렸습니다. 늦게라도 상인들이 짐마차를 끌고 왔습니다. 오늘은 임시 장날입니다.")


## 남작군을 밀어냈거나 검문소 대장을 쓰러뜨림 → 다음 날 임시 장날
func open_road(next_day: int) -> String:
	if blockade != "on":
		return ""
	blockade = "open"
	temp_market_day = next_day
	return "세바스: 큰길의 검문이 풀렸습니다. 오늘 임시 장날이 섭니다."


func road_todo() -> String:
	return "큰길 열기: 남작군을 한 번 밀어내거나 검문소 대장을 쓰러뜨리기" if blockade == "on" else ""


# ── ③ 영주 집 유품 ──

## 영지 단계 (= 영주 집 레벨)가 올랐을 때
func on_stage(stage: int) -> void:
	if RELICS.has(stage) and not relics_seen.has(stage):
		relics_seen.append(stage)
		relic_queue.append(stage)


# ── ④ 방어 권유 (⚑ 3칸, RunState가 새벽에 켬) ──

func advise_defense() -> void:
	if defense_advice == "":
		defense_advice = "due"


func to_dict() -> Dictionary:
	return {"cough": cough, "baron_seen": baron_seen, "blockade": blockade, "temp_market_day": temp_market_day,
		"relics_seen": relics_seen.duplicate(), "relic_queue": relic_queue.duplicate(), "defense_advice": defense_advice, "vanguard": vanguard}


func load_dict(d: Dictionary) -> void:
	cough = String(d.get("cough", ""))
	baron_seen = bool(d.get("baron_seen", false))
	blockade = String(d.get("blockade", ""))
	temp_market_day = int(d.get("temp_market_day", 0))
	relics_seen.clear()
	for v in d.get("relics_seen", []):
		relics_seen.append(int(v))
	relic_queue.clear()
	for v in d.get("relic_queue", []):
		relic_queue.append(int(v))
	defense_advice = String(d.get("defense_advice", ""))
	vanguard = String(d.get("vanguard", ""))
