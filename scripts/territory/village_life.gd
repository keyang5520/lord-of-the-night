class_name VillageLife
extends RefCounted
## 빈 시간 채우기 (C-034): 저녁 모닥불 (그날 고름) · ♥? (썸) · 영지민 바람 · 영주의 「창가의 눈빛」 · 영주의 일기 · 서재.
## TerritoryLogic이 들고 있고, 낮 시계가 10분마다 tick()을 부름.

const LIBRARY_PATH: String = "res://data/territory/library.tres"
## 바람 종류 → [말풍선 글, 들어주는 법 (build:<건물> · person · together)]
const WISHES: Dictionary = {
	"roof": ["영주님, 오늘 밤엔 지붕 밑에서 자고 싶어요.", "build:hovel"],
	"monotony": ["또 같은 것만 먹었어요… 다른 것도 먹고 싶어요.", "person"],
	"far": ["식당이 너무 멀어요. 밥 먹으러 가다 하루가 가요.", "person"],
	"snore": ["옆 사람이 코를 골아요. 다른 집으로 가고 싶어요.", "person"],
	"together": ["%s랑 같은 집이면 좋겠어요.", "together"],
	"flowers": ["꽃이 보고 싶어요. 이 마을엔 꽃이 하나도 없네요.", "build:flowerbed"],
	"tired": ["일이 너무 힘들어요. 좀 쉬면 안 될까요?", "person"],
}

var _t: WeakRef
## 모닥불 (C-034 ①): 다음에 따를 선택 (기본 = 지난번 선택) · 오늘 정했나 · 오늘 피웠나 · 영주가 영지에 있어 18:00에 직접 물어보는 날인가 (화면이 정함)
var bonfire_plan: bool = true
var bonfire_decided_day: int = -1
var bonfire_lit_day: int = -1
var ask_bonfire: bool = false
## 오늘 저녁 생긴 ♥? 수 (영주가 없던 밤 → 아침 보고에 몰아서)
var crushes_tonight: int = 0
## 아직 같은 집에 안 들어간 ♥? 쌍 [[남 id, 여 id], …]
var crushes: Array = []
## 지금 바람 {person, kind, day} ({} = 없음) · 다음 바람이 올 수 있는 때 (날 × 10000 + 분)
var wish: Dictionary = {}
var next_wish: int = 0
## 창가의 눈빛: 오늘 쓴 수
var gaze_day: int = -1
var gaze_used: int = 0
## 영주의 일기 [{day, text}] · 서재에서 열린 쪽 id · 안 읽은 새 쪽이 있나
var diary: Array = []
var pages: Array = []
var unread: bool = false
var _start_people: int = 0
var library: LibraryTable


func _init(territory: TerritoryLogic) -> void:
	_t = weakref(territory)
	library = load(LIBRARY_PATH)


func _terr() -> TerritoryLogic:
	return _t.get_ref()


func _rules() -> TerritoryRules:
	return _terr().rules


func _now() -> int:
	return _terr().day * 10000 + _terr().minute


# ── 저녁 모닥불 · ♥? ───────────────────────────────────

## 지금 모닥불 시간인가 (오늘 피웠고 18:00 뒤: 일이 끝나고 우물 앞에 모임). 안 피우면 근무가 끝날 때까지 일함
func evening() -> bool:
	var t: TerritoryLogic = _terr()
	return bonfire_lit_day == t.day and t.minute >= _rules().bonfire_minute


## 모닥불이 있는 영지인가 (새 게임 · 처음 3일 잠금을 쓰는 영지)
func bonfire_open() -> bool:
	return _terr().first_days


## 18:00 세바스 질문을 기다리는 중 (영주가 영지에 있는 날 · 아직 안 정함 · 근무가 18:00 뒤까지). 이 동안 시계는 18:00에서 멈춤
func waiting_answer() -> bool:
	var t: TerritoryLogic = _terr()
	return ask_bonfire and bonfire_open() and bonfire_decided_day != t.day and t.work_end() > _rules().bonfire_minute


## 오늘 밤 모닥불을 피울까 (18:00 세바스 질문의 답 · 영주가 없는 날은 지난번 선택). 다음에도 이 선택을 따름. 사건 문장 ("" = 안 피움)
func decide_bonfire(light: bool) -> String:
	var t: TerritoryLogic = _terr()
	bonfire_plan = light
	bonfire_decided_day = t.day
	bonfire_lit_day = t.day if light else -1
	crushes_tonight = 0
	if not light:
		return ""
	t.bonfire_night_day = t.day  # 그 밤 아이 확률 80% → 95% (C-033)
	_gather()
	return "18:00 일이 끝나고 영지민들이 우물 앞 모닥불에 모입니다. (기분 +%d 「모닥불 밤」)" % _rules().bonfire_mood


## 18:00에 모인 사람: 기분 +3 「모닥불 밤」 (1일). 낮 근무가 없는 사람 (밤 근무 · 아픈 사람)은 빠짐
func _gather() -> int:
	var t: TerritoryLogic = _terr()
	var n: int = 0
	for p in t.book.people:
		if String(p.get("shift", "day")) == "night" or t.book.is_sick(p):
			continue
		t.book.add_memory_text(p, "bonfire", "모닥불 밤", _rules().bonfire_mood + roundi(t.edict_value("bonfire_festival")), _rules().bonfire_mood_days)  # 칙령 「모닥불 축제」
		n += 1
	return n


## 모닥불 자리 (우물 앞, 없으면 영주 집 앞)
func bonfire_cell() -> Vector2i:
	var t: TerritoryLogic = _terr()
	for b in t.buildings:
		if b.id == "well" and b.days_left == 0:
			return t.logistics.door(int(b.uid))
	return t.logistics.door(Logistics.CASTLE)


## 짝이 없는 어른 (같은 방에 남녀 딱 둘이 아님 · ♥?도 아님)
func _single(p: Dictionary) -> bool:
	var t: TerritoryLogic = _terr()
	for pair: Array in crushes:
		if pair.has(int(p.id)):
			return false
	if int(p.home) == 0:
		return true
	for room: Array in t.book.home_rooms(t.by_uid(int(p.home))):
		if room.any(func(o: Dictionary) -> bool: return o.id == p.id) and t.book.is_pair(room):
			return false
	return true


## ♥? 쌍을 만듦: 이번에 만들 수 (짝 없는 사람 4명당 한 쌍이 한 저녁 목표). 보고 문장
func make_crushes(count: int) -> Array[String]:
	var t: TerritoryLogic = _terr()
	var lines: Array[String] = []
	var men: Array[Dictionary] = t.book.people.filter(func(p: Dictionary) -> bool: return p.gender == "m" and _single(p))
	var women: Array[Dictionary] = t.book.people.filter(func(p: Dictionary) -> bool: return p.gender == "f" and _single(p))
	for i in count:
		if men.is_empty() or women.is_empty():
			break
		var m: Dictionary = men.pop_at(t.rng.randi_range(0, men.size() - 1))
		var f: Dictionary = women.pop_at(t.rng.randi_range(0, women.size() - 1))
		crushes.append([int(m.id), int(f.id)])
		lines.append("모닥불 가에서 %s와 %s가 자꾸 눈이 마주칩니다. ♥?" % [m.name, f.name])
	return lines


## 이 저녁에 만들 ♥? 목표 (짝 없는 어른 4명당 한 쌍)
func evening_target() -> int:
	var t: TerritoryLogic = _terr()
	return t.book.people.filter(func(p: Dictionary) -> bool: return _single(p)).size() / _rules().crush_per_singles


## ♥? 한 쌍을 같은 집에 (빈 집 중 아이 칸이 있는 것 먼저). 결과 문장 ("" = 못 함)
func place_together(index: int, home_uid: int = 0) -> String:
	var t: TerritoryLogic = _terr()
	if index < 0 or index >= crushes.size():
		return ""
	var pair: Array = crushes[index]
	var a: Dictionary = t.book.by_id(int(pair[0]))
	var b: Dictionary = t.book.by_id(int(pair[1]))
	if a.is_empty() or b.is_empty():
		crushes.remove_at(index)
		return ""
	if home_uid == 0:
		home_uid = free_home_for_two()
	if home_uid == 0:
		return "둘이 같이 살 빈 집이 없습니다. (움막 · 오두막을 하나 더)"
	a.home = 0
	b.home = 0
	if not (t.book.set_home(a, home_uid) and t.book.set_home(b, home_uid)):
		return "둘이 같이 살 빈 집이 없습니다."
	crushes.remove_at(index)
	t.book.add_memory_text(a, "together", "같은 집에 삶 ♥", 5, 3)
	t.book.add_memory_text(b, "together", "같은 집에 삶 ♥", 5, 3)
	return "%s와 %s가 %s에 같이 삽니다. ♥" % [a.name, b.name, TerritoryLogic.building_data(t.by_uid(home_uid).id).display_name]


## 아무도 안 사는 집 (어른 2명 이상 · 아이 칸 있는 것 먼저). 없으면 0
func free_home_for_two() -> int:
	var t: TerritoryLogic = _terr()
	var best: int = 0
	for b in t.buildings:
		if not t.is_home(b) or not t.book.residents_of(b.uid).is_empty():
			continue
		var data: BuildingData = TerritoryLogic.building_data(b.id)
		if data.beds < 2:
			continue
		if data.cribs > 0 and data.rooms <= 1:
			return int(b.uid)
		if best == 0:
			best = int(b.uid)
	return best


func crush_of(person_id: int) -> int:
	for i in crushes.size():
		if (crushes[i] as Array).has(person_id):
			return i
	return -1


# ── 10분마다 ─────────────────────────────────────────

func tick(lines: Array[String]) -> void:
	var t: TerritoryLogic = _terr()
	var r: TerritoryRules = _rules()
	# 모닥불: 18:00에 정함 (영주가 없는 날은 지난번 선택) → 19:00 · 21:00에 ♥? (한 저녁 목표의 절반씩) · 매시 대화 한 줄
	if t.minute == r.bonfire_minute and bonfire_open() and bonfire_decided_day != t.day and not waiting_answer():
		var lit: String = decide_bonfire(bonfire_plan)
		if lit != "":
			lines.append(lit)
	if evening():
		if t.minute == r.bonfire_minute + 60:
			var made: Array[String] = make_crushes(maxi(evening_target() / 2, 0))
			crushes_tonight += made.size()
			lines.append_array(made)
		if t.minute == r.bonfire_minute + 180:
			var made2: Array[String] = make_crushes(evening_target())
			crushes_tonight += made2.size()
			lines.append_array(made2)
		if t.minute % 60 == 0:
			var talk: String = t.secret.rumor_line()
			if talk != "":
				lines.append("모닥불: %s" % talk)
	# 바람: 이뤄졌나 → 새 바람 (약 3시간에 하나, 07~21시)
	if not wish.is_empty():
		var p: Dictionary = t.book.by_id(int(wish.person))
		if p.is_empty():
			wish = {}
		elif _fulfilled(p, String(wish.kind)):
			t.book.add_memory_text(p, "wish", "바람이 이뤄짐", r.wish_mood, r.wish_mood_days)
			t.book.add_log(p, "바람이 이뤄졌다. 영주님께 고마워했다.")
			lines.append("%s: 고맙습니다, 영주님! (기분 +%d 「바람이 이뤄짐」)" % [p.name, r.wish_mood])
			wish = {}
	elif _now() >= next_wish and t.minute >= 60 and t.minute < 900 and not evening():
		var pick: Dictionary = _pick_wish()
		next_wish = _now() + r.wish_every
		if not pick.is_empty():
			wish = pick
			lines.append("%s의 바람: 「%s」" % [t.book.by_id(int(pick.person)).name, wish_text()])


func wish_text() -> String:
	if wish.is_empty():
		return ""
	var t: TerritoryLogic = _terr()
	var text: String = String(WISHES[wish.kind][0])
	if wish.kind == "together":
		var i: int = crush_of(int(wish.person))
		if i >= 0:
			var other: int = int(crushes[i][1]) if int(crushes[i][0]) == int(wish.person) else int(crushes[i][0])
			text = text % t.book.by_id(other).get("name", "그 사람")
	return text


func wish_action() -> String:
	return String(WISHES[wish.kind][1]) if not wish.is_empty() else ""


func _canteen_far(p: Dictionary) -> bool:
	var t: TerritoryLogic = _terr()
	if int(p.work) == 0:
		return false
	for b in t.buildings:
		if b.id == "canteen" and b.days_left == 0:
			return Vector2(t.logistics.door(int(p.work))).distance_to(Vector2(t.logistics.door(int(b.uid)))) > _rules().wish_far
	return false


func _has_condition(p: Dictionary, kind: String) -> bool:
	var t: TerritoryLogic = _terr()
	match kind:
		"roof":
			return int(p.home) == 0 and int(t.roof_wish) != int(p.id)
		"monotony":
			var last: Array = p.get("last_meals", [])
			return last.size() >= _rules().monotony_meals and last.all(func(x: String) -> bool: return x == last[0])
		"far":
			return _canteen_far(p)
		"snore":
			return int(p.home) != 0 and String(t.by_uid(int(p.home)).get("id", "")) == "dormitory"
		"together":
			return crush_of(int(p.id)) >= 0
		"flowers":
			return t.day >= 2 and t.count_built("flowerbed") == 0
		"tired":
			return int(p.fatigue) >= _rules().wish_tired
	return false


func _fulfilled(p: Dictionary, kind: String) -> bool:
	var t: TerritoryLogic = _terr()
	match kind:
		"together":
			return crush_of(int(p.id)) < 0 and int(p.home) != 0
		"tired":
			return int(p.fatigue) < _rules().wish_tired - 20 or String(p.get("shift", "day")) == "rest"
		"flowers":
			return t.count_built("flowerbed") > 0
	return not _has_condition(p, kind)


func _pick_wish() -> Dictionary:
	var t: TerritoryLogic = _terr()
	var options: Array[Dictionary] = []
	for p in t.book.people:
		for kind: String in WISHES:
			if _has_condition(p, kind):
				options.append({"person": int(p.id), "kind": kind, "day": t.day})
	if options.is_empty():
		return {}
	return options[t.rng.randi_range(0, options.size() - 1)]


# ── 창가의 눈빛 ──────────────────────────────────────

func gaze_left() -> int:
	var t: TerritoryLogic = _terr()
	return _rules().gaze_per_day - (gaze_used if gaze_day == t.day else 0)


## 눈빛을 줄 수 없는 이유 ("" = 됨): 2일부터 · 하루 3번 · 영주 집 반경 10칸 · 이미 매혹됨
func gaze_block(p: Dictionary) -> String:
	var t: TerritoryLogic = _terr()
	if t.day < _rules().gaze_from_day:
		return "%d일부터" % _rules().gaze_from_day
	if gaze_left() <= 0:
		return "오늘은 다 썼습니다"
	if charmed(p):
		return "이미 눈이 붉습니다"
	if person_cell(p).distance_to(t.castle_center()) > _rules().gaze_radius:
		return "영주 집 창가에서 너무 멂 (%d칸 안)" % int(_rules().gaze_radius)
	return ""


## 영지민이 지금 있는 칸 (지도에서 일하는 중이면 그 자리, 아니면 집 앞)
func person_cell(p: Dictionary) -> Vector2:
	var t: TerritoryLogic = _terr()
	var a: Dictionary = t.logistics.agents.get("p:%d" % int(p.id), {})
	if not a.is_empty():
		return Vector2(a.cell)
	return Vector2(t.logistics.door(int(p.home)) if int(p.home) != 0 else t.logistics.door(Logistics.CASTLE))


func gaze(p: Dictionary) -> String:
	var t: TerritoryLogic = _terr()
	var why: String = gaze_block(p)
	if why != "":
		return why
	if gaze_day != t.day:
		gaze_day = t.day
		gaze_used = 0
	gaze_used += 1
	p.charm_until = _now() + _rules().gaze_minutes
	var sus: int = gaze_suspicion()
	t.secret.add(sus, "창가의 눈빛")
	return "창가에서 %s를 바라봅니다. 눈이 붉게 빛나고, %s는 지칠 줄 모르고 일합니다. (%d시간 · 의심 +%d · 오늘 %d번 남음)" % [p.name, p.name, _rules().gaze_minutes / 60, sus, gaze_left()]


## 눈빛 한 번의 의심 (목마른 영주면 × 2 — 굶주린 눈은 감추기 어려움)
func gaze_suspicion() -> int:
	return _rules().gaze_suspicion * (_rules().gaze_thirsty_mult if _terr().lord_thirsty() else 1)


func charmed(p: Dictionary) -> bool:
	return _now() < int(p.get("charm_until", -1))


# ── 일기 · 서재 ──────────────────────────────────────

func start_day() -> void:
	_start_people = _terr().book.population()


## 하루 끝: 영주의 일기 한 장 (그날 숫자를 영주 말투로)
func write_diary() -> void:
	var t: TerritoryLogic = _terr()
	var grown: int = t.book.population() - _start_people
	var born: int = t.book.children.filter(func(c: Dictionary) -> bool: return int(c.born_day) == t.day).size()
	var lines: Array = library.diary_lines if library != null else []
	var text: String = ""
	if grown > 0:
		text = "오늘 인간 %d명이 늘었다. 세바스는 기뻐했다. 나는 배가 고팠다." % grown
	elif grown < 0:
		text = "오늘 인간 %d명이 줄었다. 세바스는 장부를 고쳐 썼다. 나는 아무 말도 하지 않았다." % -grown
	else:
		text = "오늘은 인간의 수가 그대로였다. 평범한 하루. 평범해 보이는 것이 내 일이다."
	if born > 0:
		text += " 아기가 %d명 태어났다. 작고, 시끄럽고, 따뜻하다고들 한다." % born
	if not lines.is_empty():
		text += " " + String(lines[t.rng.randi_range(0, lines.size() - 1)])
	diary.append({"day": t.day, "text": text})
	unread = true


## 서재 쪽 열기 (얻는 곳 id: start · review · audit …). 새로 열렸으면 true
func unlock_pages(source: String) -> bool:
	if library == null:
		return false
	var got: bool = false
	for page: Dictionary in library.pages:
		if String(page.source) == source and not pages.has(String(page.id)):
			pages.append(String(page.id))
			got = true
	if got:
		unread = true
	return got


func page(id: String) -> Dictionary:
	for p: Dictionary in library.pages:
		if String(p.id) == id:
			return p
	return {}


func to_dict() -> Dictionary:
	return {"bonfire_plan": bonfire_plan, "bonfire_decided_day": bonfire_decided_day, "bonfire_lit_day": bonfire_lit_day, "crushes_tonight": crushes_tonight,
		"crushes": crushes.duplicate(true), "wish": wish.duplicate(), "next_wish": next_wish, "gaze_day": gaze_day, "gaze_used": gaze_used,
		"diary": diary.duplicate(true), "pages": pages.duplicate(), "unread": unread}


func load_dict(d: Dictionary) -> void:
	bonfire_plan = bool(d.get("bonfire_plan", true))
	bonfire_decided_day = int(d.get("bonfire_decided_day", -1))
	bonfire_lit_day = int(d.get("bonfire_lit_day", -1))
	crushes_tonight = int(d.get("crushes_tonight", 0))
	crushes.clear()
	for pair in d.get("crushes", []):
		crushes.append([int(pair[0]), int(pair[1])])
	var w: Dictionary = d.get("wish", {})
	wish = {} if w.is_empty() else {"person": int(w.person), "kind": String(w.kind), "day": int(w.day)}
	next_wish = int(d.get("next_wish", 0))
	gaze_day = int(d.get("gaze_day", -1))
	gaze_used = int(d.get("gaze_used", 0))
	diary = (d.get("diary", []) as Array).duplicate(true)
	pages.clear()
	for id in d.get("pages", []):
		pages.append(String(id))
	unread = bool(d.get("unread", false))
