class_name VillageLife
extends RefCounted
## 빈 시간 채우기 (C-034): 광장 축제 (C-068) · ♥ (서로 좋아함 · 연인 · 부부, C-256) · 영지민 바람 · 영주의 「창가의 눈빛」 · 영주의 일기 · 서재.
## TerritoryLogic이 들고 있고, 낮 시계가 10분마다 tick()을 부름.

const LIBRARY_PATH: String = "res://data/territory/library.tres"
const FESTIVAL_PATH: String = "res://data/territory/festival.tres"
## 바람 종류 → [말풍선 글, 들어주는 법 (build:<건물> · person · together)]
const WISHES: Dictionary = {
	"roof": ["영주님, 오늘 밤엔 지붕 밑에서 자고 싶어요.", "build:hovel"],
	"monotony": ["또 같은 것만 먹었어요… 다른 것도 먹고 싶어요.", "person"],
	"far": ["식당이 너무 멀어요. 밥 먹으러 가다 하루가 가요.", "person"],
	"snore": ["옆 사람이 코를 골아요. 다른 집으로 가고 싶어요.", "person"],
	"together": ["%s랑 같은 방을 쓰고 싶어요.", "together"],
	"flowers": ["꽃이 보고 싶어요. 이 마을엔 꽃이 하나도 없네요.", "build:flowerbed"],
	"tired": ["일이 너무 힘들어요. 좀 쉬면 안 될까요?", "person"],
}

var _t: WeakRef
## 광장 축제 (C-068): 굴린 날 · 연 날 · 지금까지 연 횟수 (두 번째부터 연출 짧게)
var festival_rolled_day: int = -1
var festival_day: int = -1
var festival_count: int = 0
## 오늘 밤 고백한 쌍 [[남 id, 여 id], …] · 영주가 고백 시간을 영지에서 봤나 (안 봤으면 아침 보고 한 줄)
var confessed: Array = []
var confess_seen: bool = false
## 고백한 다음 날 「같은 방」 바람을 먼저 낼 쌍 [[남 id, 여 id], …]
var together_queue: Array = []
## 서로 좋아하는 쌍 (축제의 고백 · 함께 지내다가) [[남 id, 여 id], …]
var crushes: Array = []
## 연인 (서로 좋아하던 둘이 같은 집에서 며칠을 이어 삶) [[남 id, 여 id], …]. 따로 살게 돼도 연인
var couples: Array = []
## 둘이 이어서 함께 지낸 날수 {"작은 id_큰 id": 날}. 남남이면 같은 일터나 집 · ♥면 같은 집. 하루라도 갈리면 지워지고, 단계가 오르면 0부터
var bond_days: Dictionary = {}
## 아직 사건 기록에 안 옮긴 「…가 연인이 됐습니다. ♥」 (10분 tick이 옮김)
var notes: Array[String] = []
const BOND_WORD: Dictionary = {"spouse": "부부", "couple": "연인", "crush": "서로 좋아함"}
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
var _festival: FestivalTable


func _init(territory: TerritoryLogic) -> void:
	_t = weakref(territory)
	library = load(LIBRARY_PATH)


func _terr() -> TerritoryLogic:
	return _t.get_ref()


func _rules() -> TerritoryRules:
	return _terr().rules


func _now() -> int:
	return _terr().day * 10000 + _terr().minute


# ── 광장 축제 · 고백 (C-068) ─────────────────────────────

## 축제 대사 · 연출 값 (data/territory/festival.tres)
func festival_table() -> FestivalTable:
	if _festival == null and ResourceLoader.exists(FESTIVAL_PATH):
		_festival = load(FESTIVAL_PATH)
	return _festival

## 오늘 광장 축제를 열었나
func festival_today() -> bool:
	return festival_day == _terr().day


## 축제가 끝나 모두 자러 가는 시각 (06:00부터 분, 22:00 = 960)
func festival_end_minute() -> int:
	return (_rules().festival_end_hour - 6) * 60


func _confession_minute() -> int:
	return (_rules().confession_hour - 6) * 60


## 지금 광장 축제 중인가 (연 날 18:00 ~ 22:00): 모인 사람은 광장에 둥글게, 일하지 않음
func evening() -> bool:
	var t: TerritoryLogic = _terr()
	return festival_today() and t.minute >= _rules().dusk_minute and t.minute < festival_end_minute()


## 축제에 모인 사람인가 (오늘 축제 · 휴식 중이 아니었음)
func attending(p: Dictionary) -> bool:
	return festival_today() and int(p.get("festival_day", -1)) == _terr().day


## 18:00 광장 축제 굴리기 (하루 한 번): 광장 1채 이상 · 감찰 날 · 1막 마지막 날 · blocked (꼭 나가야 하는 이야기가 있는 밤, BaronPlan.must_go_out)면 안 굴림. festival_sure_day는 반드시. 열자고 하면 true
func roll_festival(blocked: bool = false) -> bool:
	var t: TerritoryLogic = _terr()
	if festival_rolled_day == t.day:
		return false
	festival_rolled_day = t.day
	if TerritoryRules.act_off("festival") or blocked or t.count_built("plaza") == 0 or t.day == _rules().audit_day or t.day >= _rules().festival_last_day:
		return false
	return t.day == _rules().festival_sure_day or t.rng.randf() < _rules().festival_chance


## [열어 준다]: 휴식 중이 아닌 영지민이 모임 → 기분 「축제」 (술꾼 더 · 칙령 「광장 축제」 더) · 의심 · 통치 저울 +3 (C-157). 사건 문장
func open_festival() -> String:
	var t: TerritoryLogic = _terr()
	var r: TerritoryRules = _rules()
	festival_day = t.day
	festival_count += 1
	confessed.clear()
	confess_seen = false
	var n: int = 0
	for p in t.book.people:
		if p.get("down", false) or t.book.is_sick(p) or t.book.is_hurt(p) or not t.book.can_rest_work(p):  # 휴식 중 (피로 80↑ · 심한 빈혈)은 집에
			continue
		p.festival_day = t.day
		var mood: int = r.festival_mood
		if Array(p.get("traits", [])).has("drunkard"):
			mood += r.festival_drunk_mood
		t.book.add_memory_text(p, "festival", "축제", mood, r.festival_mood_days)
		n += 1
	t.secret.add(r.festival_suspicion)
	t.add_scale(r.scale_festival, "광장 축제")
	return "광장 축제가 열렸습니다. 영지민 %d명이 일을 멈추고 광장에 모입니다. (기분 +%d 「축제」 · 의심 %d · %s)" % [n, r.festival_mood, r.festival_suspicion, FearText.gauge(r.scale_festival)]


## 고백에 뽑힐 수 있나 (C-256): 부부 · 같은 집에 사는 연인은 안 뽑힘
func _single(p: Dictionary) -> bool:
	var bond: Dictionary = bond_of(int(p.id))
	if bond.is_empty() or bond.kind == "crush":
		return true
	if bond.kind == "spouse":
		return false
	var other: Dictionary = _terr().book.by_id(int(bond.id))
	return int(p.home) == 0 or int(other.home) != int(p.home)


## 이 사람의 ♥ 관계 (C-256): {kind: "spouse" | "couple" | "crush", id: 상대} 또는 {}. 부부 > 연인 > 서로 좋아함. 상대가 영지에 없으면 {}
func bond_of(person_id: int) -> Dictionary:
	var book: ResidentBook = _terr().book
	var p: Dictionary = book.by_id(person_id)
	if p.is_empty():
		return {}
	var spouse: int = int(p.get("spouse", 0))
	if spouse != 0 and not book.by_id(spouse).is_empty():
		return {"kind": "spouse", "id": spouse}
	for kind: String in ["couple", "crush"]:
		for pair: Array in (couples if kind == "couple" else crushes):
			if pair.has(person_id):
				var other: int = int(pair[1]) if int(pair[0]) == person_id else int(pair[0])
				if not book.by_id(other).is_empty():
					return {"kind": kind, "id": other}
	return {}


## 「♥ 그레타와 서로 좋아함」 (상태창 · 관리창 · 툴팁 같이 씀). 관계가 없으면 ""
func bond_text(p: Dictionary) -> String:
	var bond: Dictionary = bond_of(int(p.get("id", 0)))
	if bond.is_empty():
		return ""
	var other: String = String(_terr().book.by_id(int(bond.id)).name)
	return "♥ %s %s" % [BattleTypes.josa(other, "과", "와"), BOND_WORD[bond.kind]]


## ♥인 둘 [[a, b], …] (부부 · 연인 · 서로 좋아함, 한 번씩)
func bond_pairs() -> Array:
	var out: Array = []
	var seen: Dictionary = {}
	for p in _terr().book.people:
		var bond: Dictionary = bond_of(int(p.id))
		if bond.is_empty() or seen.has(int(p.id)):
			continue
		seen[int(p.id)] = true
		seen[int(bond.id)] = true
		out.append([int(p.id), int(bond.id)])
	return out


## 같은 집에 삶 (노숙은 아님)
func _same_home(a: Dictionary, b: Dictionary) -> bool:
	return int(a.get("home", 0)) != 0 and int(a.home) == int(b.get("home", 0))


## ♥ 상대와 같은 집에 사나
func with_partner(person_id: int) -> bool:
	var bond: Dictionary = bond_of(person_id)
	var book: ResidentBook = _terr().book
	return not bond.is_empty() and _same_home(book.by_id(person_id), book.by_id(int(bond.id)))


## 같은 건물 칸에 앉음 (노는 사람끼리는 아님)
func _same_work(a: Dictionary, b: Dictionary) -> bool:
	return int(a.work) != 0 and String(a.job) != "idle" and int(a.work) == int(b.work)


func _days_key(a: int, b: int) -> String:
	return "%d_%d" % [mini(a, b), maxi(a, b)]


## 새벽마다 한 번: 함께 지낸 날수를 세고, 차면 서로 좋아함 → 연인 → 부부. 한 쌍은 하루에 한 단계만
func grow_bonds() -> void:
	var t: TerritoryLogic = _terr()
	var r: TerritoryRules = _rules()
	var counted: Dictionary = {}
	for pair: Array in couples.duplicate():
		if _count_home_day(pair, counted) >= r.bond_marry_days and t.rng.randf() < r.bond_marry_chance:
			_step_up(pair, "married", "부부가 됨 ♥", "%s 부부가 됐습니다. ♥", counted)
			couples.erase(pair)
			for i in 2:
				var p: Dictionary = t.book.by_id(int(pair[i]))
				p.spouse = int(pair[1 - i])
				(p.family as Array).append(int(pair[1 - i]))
	for pair: Array in crushes.duplicate():
		if _count_home_day(pair, counted) >= r.bond_lover_days:
			_step_up(pair, "together", "같은 집에 삶 ♥", "%s 연인이 됐습니다. ♥", counted)
			crushes.erase(pair)
			couples.append(pair)
	var ready: Array = _count_near_days(counted)
	if not ready.is_empty() and t.rng.randf() < r.bond_near_chance:  # 영지에서 하루 한 번만 굴림
		var pair: Array = ready[t.rng.randi_range(0, ready.size() - 1)]
		_step_up(pair, "confess", "서로 좋아하게 됨 ♥", "%s 서로 좋아하게 됐습니다. ♥", counted)
		crushes.append(pair)
	bond_days = counted


## ♥인 쌍이 같은 집이면 하루를 더해 counted에 적음. 이어 산 날수 (갈렸으면 0)
func _count_home_day(pair: Array, counted: Dictionary) -> int:
	var book: ResidentBook = _terr().book
	if not _same_home(book.by_id(int(pair[0])), book.by_id(int(pair[1]))):
		return 0
	var key: String = _days_key(int(pair[0]), int(pair[1]))
	counted[key] = int(bond_days.get(key, 0)) + 1
	return int(counted[key])


## 정이 들 수 있는 짝 없는 남녀의 날수를 셈. 날이 찬 쌍 [[남 id, 여 id], …]
func _count_near_days(counted: Dictionary) -> Array:
	var book: ResidentBook = _terr().book
	var ready: Array = []
	var single: Array[Dictionary] = book.people.filter(func(p: Dictionary) -> bool: return bond_of(int(p.id)).is_empty() and not book.solo_nature(p))
	for m: Dictionary in single:
		if m.gender != "m":
			continue
		for f: Dictionary in single:
			if f.gender != "f" or (m.family as Array).has(f.id) or not (_same_home(m, f) or _same_work(m, f)):
				continue
			var key: String = _days_key(int(m.id), int(f.id))
			counted[key] = int(bond_days.get(key, 0)) + 1
			if int(counted[key]) >= _rules().bond_near_days:
				ready.append([int(m.id), int(f.id)])
	return ready


## 단계가 오름: 둘 다 기분 (고백과 같은 값) · 사건 기록 한 줄 · 날수는 0부터
func _step_up(pair: Array, key: String, text: String, line: String, counted: Dictionary) -> void:
	var book: ResidentBook = _terr().book
	for id: int in pair:
		book.add_memory_text(book.by_id(id), key, text, _rules().confession_mood, _rules().confession_mood_days)
	notes.append(line % confess_names(pair))
	counted[_days_key(int(pair[0]), int(pair[1]))] = 0


func take_notes() -> Array[String]:
	var list: Array[String] = notes.duplicate()
	notes.clear()
	return list


## 떠난 사람의 관계를 지움 (C-256)
func forget_person(person_id: int) -> void:
	for list: Array in [crushes, couples, together_queue, confessed]:
		for i in range(list.size() - 1, -1, -1):
			if (list[i] as Array).has(person_id):
				list.remove_at(i)
	for key: String in bond_days.keys():
		if key.split("_").has(str(person_id)):
			bond_days.erase(key)


## 고백 쌍 수: 남녀가 각 1명 이상이면 1쌍 · 짝 없는 어른 N명마다 1쌍 더 · 최대 M쌍 (축제에 모인 사람만)
func confession_target() -> int:
	var singles: Array[Dictionary] = _terr().book.people.filter(func(p: Dictionary) -> bool: return attending(p) and _single(p))
	var men: int = singles.filter(func(p: Dictionary) -> bool: return p.gender == "m").size()
	var women: int = singles.size() - men
	if men == 0 or women == 0:
		return 0
	return mini(1 + singles.size() / _rules().confession_per, _rules().confession_max)


## 20:00 고백 시간: 쌍을 뽑아 기분 「고백」 · ♥ · 다음 날 「같은 방」 바람. 이미 서로 좋아하는 사람은 그 상대와만 (같은 쌍이면 기분만 다시).
## 같은 집 · 같은 일터면 뽑힐 확률 ×2. 거절 · 실패 없음. 보고 문장
func confess() -> Array[String]:
	var t: TerritoryLogic = _terr()
	var r: TerritoryRules = _rules()
	var lines: Array[String] = []
	var count: int = confession_target()
	var used: Dictionary = {}
	for i in count:
		var options: Array = []  # [남, 여, 무게]
		var total: int = 0
		for m in t.book.people:
			if m.gender != "m" or used.has(int(m.id)) or not attending(m) or not _single(m):
				continue
			for f in t.book.people:
				if f.gender != "f" or used.has(int(f.id)) or not attending(f) or not _single(f):
					continue
				var cm: int = crush_of(int(m.id))
				var cf: int = crush_of(int(f.id))
				if (cm >= 0 or cf >= 0) and (cm != cf):
					continue  # 서로 좋아하는 사람은 그 상대와만
				var w: int = r.confession_near_weight if (int(m.home) != 0 and int(m.home) == int(f.home)) or (int(m.work) != 0 and int(m.work) == int(f.work)) else 1
				options.append([m, f, w])
				total += w
		if options.is_empty():
			break
		var roll: int = t.rng.randi_range(1, total)
		var pick: Array = options[-1]
		for o: Array in options:
			roll -= int(o[2])
			if roll <= 0:
				pick = o
				break
		var a: Dictionary = pick[0]
		var b: Dictionary = pick[1]
		used[int(a.id)] = true
		used[int(b.id)] = true
		t.book.add_memory_text(a, "confess", "고백", r.confession_mood, r.confession_mood_days)
		t.book.add_memory_text(b, "confess", "고백", r.confession_mood, r.confession_mood_days)
		var pair: Array = [int(a.id), int(b.id)]
		if crush_of(int(a.id)) < 0:
			for i2 in range(couples.size() - 1, -1, -1):  # 따로 살던 연인이 다시 고백하면 옛 연인 기록은 지움 (C-256)
				if (couples[i2] as Array).has(int(a.id)) or (couples[i2] as Array).has(int(b.id)):
					couples.remove_at(i2)
			crushes.append(pair)
			bond_days.erase(_days_key(int(a.id), int(b.id)))  # 고백한 날부터 셈
		confessed.append(pair)
		lines.append("광장 축제: %s 서로 좋아하게 됐습니다. ♥" % confess_names(pair))
		if not _same_home(a, b):  # 이미 같은 집이면 「같은 방」 바람 없음
			together_queue.append(pair)
	return lines


## 「한스와 그레타가」 (고백 문장 · 아침 보고)
func confess_names(pair: Array) -> String:
	var book: ResidentBook = _terr().book
	return "%s %s" % [BattleTypes.josa(String(book.by_id(int(pair[0])).get("name", "?")), "과", "와"), BattleTypes.josa(String(book.by_id(int(pair[1])).get("name", "?")), "이", "가")]


## 22:00 해산: 모인 사람 피로 −20 · 집으로 (잠)
func _disperse() -> String:
	var t: TerritoryLogic = _terr()
	var n: int = 0
	for p in t.book.people:
		if attending(p):
			p.fatigue = clampi(int(p.fatigue) + _rules().festival_fatigue, 0, 100)
			n += 1
	return "광장 축제가 끝났습니다. 영지민 %d명이 웃으며 집으로 돌아갑니다. (피로 %d)" % [n, _rules().festival_fatigue]


## 서로 좋아하는 한 쌍을 같은 집에 (빈 두 사람짜리 집 먼저). 결과 문장 ("" = 못 함)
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
		return "둘이 같이 살 빈 집이 없습니다. (2인용 집을 하나 더)"
	a.home = 0
	b.home = 0
	var ok: bool = t.book.set_home(a, home_uid) and t.book.set_home(b, home_uid)
	if not ok:
		return "둘이 같이 살 빈 집이 없습니다."
	return "%s %s %s에 같이 삽니다. ♥" % [BattleTypes.josa(String(a.name), "과", "와"), BattleTypes.josa(String(b.name), "이", "가"), t.home_name(t.by_uid(home_uid))]


## 아무도 안 사는 집 (2명 이상, 딱 두 사람짜리 먼저). 없으면 0
func free_home_for_two() -> int:
	var t: TerritoryLogic = _terr()
	var best: int = 0
	for b in t.buildings:
		if not t.is_home(b) or t.book.living_in(int(b.uid)) > 0:
			continue
		var data: BuildingData = TerritoryLogic.building_data(b.id)
		var beds: int = t.home_beds(b)
		if beds < 2:
			continue
		if beds == 2 and data.rooms <= 1:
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
	lines.append_array(take_notes())  # 단계가 오른 ♥ 둘
	# 광장 축제 (C-068): 20:00 고백 · 매시 소문 한 줄 · 22:00 해산
	if festival_today():
		if t.minute == _confession_minute():
			lines.append_array(confess())
		if evening() and t.minute % 60 == 0 and t.minute != r.dusk_minute:
			var talk: String = t.secret.rumor_line()
			if talk != "":
				lines.append("광장 축제: %s" % talk)
		if t.minute == festival_end_minute():
			lines.append(_disperse())
	# 고백한 다음 날 07:00: 「같은 방을 쓰고 싶어요」가 먼저 (C-068)
	if not TerritoryRules.act_off("wish") and wish.is_empty() and not together_queue.is_empty() and t.minute >= r.together_wish_minute and t.minute < t.work_end():
		var pair: Array = together_queue.pop_front()
		var i: int = crush_of(int(pair[0]))
		if i >= 0 and (crushes[i] as Array).has(int(pair[1])) and not with_partner(int(pair[0])):
			wish = {"person": int(pair[t.rng.randi_range(0, 1)]), "kind": "together", "day": t.day}
			next_wish = _now() + r.wish_every
			lines.append("%s의 바람: 「%s」" % [t.book.by_id(int(wish.person)).name, wish_text()])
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
	elif not TerritoryRules.act_off("wish") and _now() >= next_wish and t.minute >= 60 and t.minute < mini(900, t.work_end()) and not evening():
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
			text = BattleTypes.fill_name(text, String(t.book.by_id(other).get("name", "그 사람")))
	return text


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
			return crush_of(int(p.id)) >= 0 and not with_partner(int(p.id))
		"flowers":
			return t.day >= 2 and t.count_built("flowerbed") == 0
		"tired":
			return int(p.fatigue) >= _rules().wish_tired
	return false


func _fulfilled(p: Dictionary, kind: String) -> bool:
	var t: TerritoryLogic = _terr()
	match kind:
		"together":
			return with_partner(int(p.id))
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
	if int(p.home) == 0 and int(p.get("stand", 0)) != 0 and not t.by_uid(int(p.stand)).is_empty():  # 첫 건축공 토빈: 건축소 앞 (C-076)
		return Vector2(t.logistics.door(int(p.stand)))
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
	p.charm_until = _now() + gaze_minutes()
	var sus: int = gaze_suspicion()
	t.secret.add(sus, "창가의 눈빛")
	return "창가에서 %s 바라봅니다. 눈이 붉게 빛나고, %s 지칠 줄 모르고 일합니다. (%d시간 · 의심 +%d · 오늘 %d번 남음)" % [BattleTypes.josa(String(p.name), "을", "를"), BattleTypes.josa(String(p.name), "은", "는"), gaze_minutes() / 60, sus, gaze_left()]


## 눈빛 한 번이 가는 시간 (분): 4시간, 통치 저울 엄격 +1시간 (C-157)
func gaze_minutes() -> int:
	return _rules().gaze_minutes + int(_terr().secret.scale_effect("gaze_minutes", 0))


## 눈빛 한 번의 의심 (목마른 영주면 × 2 — 굶주린 눈은 감추기 어려움)
func gaze_suspicion() -> int:
	return _rules().gaze_suspicion * (_rules().gaze_thirsty_mult if _terr().lord_thirsty() else 1)


func charmed(p: Dictionary) -> bool:
	return _now() < int(p.get("charm_until", -1))


# ── 일기 · 서재 ──────────────────────────────────────

func start_day() -> void:
	grow_bonds()
	_start_people = _terr().book.population()
	if not together_queue.is_empty():  # 어젯밤 고백 → 오늘 07:00 첫 바람은 「같은 방」 (C-068)
		next_wish = mini(next_wish, _terr().day * 10000 + _rules().together_wish_minute)


## 하루 끝: 영주의 일기 한 장 (그날 숫자를 영주 말투로)
func write_diary() -> void:
	var t: TerritoryLogic = _terr()
	var grown: int = t.book.population() - _start_people
	var lines: Array = library.diary_lines if library != null else []
	var text: String = ""
	if grown > 0:
		text = "오늘 영지민이 %d명 늘었다. 다들 혈색이 좋다. …좋은 뜻이다. 아마도." % grown
	elif grown < 0:
		text = "오늘 인간 %d명이 줄었다. 흥, 떠날 테면 떠나라지. …세바스, 장부는 고쳐 두도록." % -grown
	else:
		text = "오늘은 인간의 수가 그대로였다. 평범한 하루. 평범한 척은 내 특기다. 나쁘지 않군."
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
	return {"festival_rolled_day": festival_rolled_day, "festival_day": festival_day, "festival_count": festival_count, "confessed": confessed.duplicate(true),
		"confess_seen": confess_seen, "together_queue": together_queue.duplicate(true), "crushes": crushes.duplicate(true), "couples": couples.duplicate(true), "bond_days": bond_days.duplicate(), "wish": wish.duplicate(), "next_wish": next_wish, "gaze_day": gaze_day, "gaze_used": gaze_used,
		"diary": diary.duplicate(true), "pages": pages.duplicate(), "unread": unread}


func load_dict(d: Dictionary) -> void:
	festival_rolled_day = int(d.get("festival_rolled_day", -1))
	festival_day = int(d.get("festival_day", -1))
	festival_count = int(d.get("festival_count", 0))
	confess_seen = bool(d.get("confess_seen", false))
	crushes.clear()
	for pair in d.get("crushes", []):
		crushes.append([int(pair[0]), int(pair[1])])
	couples.clear()
	for pair in d.get("couples", []):
		couples.append([int(pair[0]), int(pair[1])])
	bond_days.clear()  # 없으면 (옛 저장) 불러온 날부터 셈
	for key: String in d.get("bond_days", {}):
		bond_days[key] = int(d.bond_days[key])
	confessed.clear()
	for pair in d.get("confessed", []):
		confessed.append([int(pair[0]), int(pair[1])])
	together_queue.clear()
	for pair in d.get("together_queue", []):
		together_queue.append([int(pair[0]), int(pair[1])])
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
