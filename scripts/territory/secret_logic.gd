class_name SecretLogic
extends RefCounted
## 정체와 의심 · 제국 감찰 (residents.md 10장, day-events.md 8장, day-play.md 12장, C-020). TerritoryLogic이 들고 있고, 화면을 모른다.
## 의심 값은 TerritoryLogic.suspicion (영지 하나 0~100). 100이 되면 (C-050):
##   8일 전엔 처음 한 번 「공공연한 비밀」 영지민 회의 → 60, 게이지 이름이 「소문」. 그 뒤 8일 전엔 99에서 멈춤
##   8일부터는 그날 밤이 **교단의 진격** (hunters_tonight). 진 뒤 3일은 99에서 멈춤

const TABLE_PATH: String = "res://data/territory/secret.tres"

## 공공연한 비밀 회의를 했음 → 게이지 이름 「소문」 (게이지는 계속)
var open_secret: bool = false
## 오늘 밤 사냥꾼이 옴 (의심 100, 8일부터) · 이 날까지는 안 옴 (진 뒤 쉬는 날) · 지금까지 온 횟수 · 예고를 한 날
var hunters_tonight: bool = false
var hunters_rest_until: int = 0
var hunters_count: int = 0
var hunters_warned_day: int = -1
## 우물을 처음 지음 (의심 −5 한 번)
var well_done: bool = false
## 영주의 동상 의심 −10을 받았나 (C-044, 한 번만)
var statue_done: bool = false
## 의심을 이미 올린 건물 uid (🦇 뱀파이어 건물 · 교수대)
var counted: Dictionary = {}
## 오늘 의심 사건 {id, minute, person: 영지민 id (0 = 없음), done}. 없으면 {}
var event: Dictionary = {}
var event_day: int = -1
var last_event: String = ""
## 제국 서기 출신이 알려 준 질문 ("" = 없음)
var clerk_hint: String = ""
## 감찰 결과 {day, results: {체크 id: bool}, score, passed, perfect, dine: "" · "pending" · "yes" · "no"}. 아직이면 {}
var inspection: Dictionary = {}
## 감찰 통과 뒤 정한 영지 이름
var estate_name: String = ""
## 3일 아침 30명 칭찬을 받았나
var crowd_paid: bool = false
## 의심 내역 (C-057): 오늘 들어온 의심 출처 → 합. 하루 끝 새벽 보고 한 줄 「의심 42 → 47 · 성장 +3 …」
var ledger: Dictionary = {}
var ledger_from: int = 0
## 교단의 진격 (C-057): 의심 100이 된 다음 날 밤 (-1 = 없음). 그때까지 의심 100에서 멈춤
var crusade_day: int = -1
## 교회 헌금한 날 · 마녀 재판 {offer_day, person, day (재판 날), done} · 재판 횟수 · 마지막 재판 날 · 60↑ 처음 된 날
var tithe_day: int = -1
var trial: Dictionary = {}
var trials_done: int = 0
var last_trial_day: int = -100
var high_seen_day: int = -1
## 가짜 뱀파이어 사냥: 한 날들 · 다음 날 내릴 값
var fake_hunt_days: Array[int] = []
var fake_hunt_pending: int = 0
var table: SecretTable
var _t: WeakRef


func _init(territory: TerritoryLogic) -> void:
	_t = weakref(territory)
	table = load(TABLE_PATH)


func _terr() -> TerritoryLogic:
	return _t.get_ref()


## 보고 · 화면 사건 기록에 한 줄
func _say(line: String) -> void:
	var t: TerritoryLogic = _terr()
	t._day_report.append(line)
	t.events.append(line)


# ── 의심 ──────────────────────────────────────────────

## 의심 더하기 (빼기는 음수), source = 새벽 내역에 쓸 출처 (C-057). 100에 닿으면: 8일 전 처음이면 공공연한 비밀 → 60,
## 8일부터는 **다음 날 밤 교단의 진격** 예고 (그때까지 100에서 멈춤), 그 밖 (8일 전 두 번째 · 진 뒤 쉬는 날)은 99에서 멈춤
func add(amount: int, source: String = "기타") -> void:
	var t: TerritoryLogic = _terr()
	if amount == 0:
		return
	if crusade_pending() or hunters_tonight:
		return  # 교단이 오기로 함: 100에서 멈춤
	if amount > 0 and t.edict_tag_level("shadow") >= 2:
		amount = maxi(roundi(amount * 0.8), 1)  # 칙령 그림자 태그 2장: 의심 오르는 양 −20% (C-047)
	if amount > 0 and fear_path():
		amount = maxi(roundi(amount * t.rules.fear_path_gain), 1)  # 공포의 길: 오르는 양 −30% (C-057)
	var before: int = t.suspicion
	t.suspicion = clampi(t.suspicion + amount, 0, 100)
	ledger[source] = int(ledger.get(source, 0)) + (t.suspicion - before)
	if t.suspicion >= t.rules.suspicion_stages[1] and high_seen_day < 0:
		high_seen_day = t.day  # 60↑ 처음 (다음 날 새벽 마녀 재판 제안)
	if t.suspicion < 100:
		return
	if t.day >= t.rules.hunters_from_day and t.day > hunters_rest_until:
		crusade_day = t.day + 1
		_say("세바스: 주인님, 교단이 움직였습니다. **내일 밤** 도착합니다. (교단의 진격 — 방어 시설을 손보시죠)")
	elif not open_secret and t.day < t.rules.hunters_from_day:
		_become_open()
	else:
		t.suspicion = 99


## 교단이 오기로 했나 (예고된 뒤 그 밤까지)
func crusade_pending() -> bool:
	return crusade_day >= 0 and crusade_day >= _terr().day


## 교단 도착까지 남은 게임 시간 (분, 그날 밤 18:00 기준). 예고가 없으면 -1
func crusade_minutes_left() -> int:
	var t: TerritoryLogic = _terr()
	if not crusade_pending():
		return -1
	return maxi((crusade_day - t.day) * 24 * 60 + 12 * 60 - t.minute, 0)


## 공포의 길 · 자애의 길 (C-057): 영지 공포 60↑ / 기분 평균 70↑. 둘 다면 공포 먼저
func fear_path() -> bool:
	var t: TerritoryLogic = _terr()
	return not t.book.people.is_empty() and t.fear >= t.rules.fear_path_at


func kind_path() -> bool:
	var t: TerritoryLogic = _terr()
	return not t.book.people.is_empty() and not fear_path() and t.book.average_mood() >= t.rules.kind_path_at


## 교단의 진격 (C-057): 공포의 길이고 기분 30↓ 영지민이 있으면 밀고자가 문을 엶
func informant_at_gate() -> bool:
	var t: TerritoryLogic = _terr()
	return fear_path() and t.book.people.any(func(p: Dictionary) -> bool: return t.book.mood(p) <= t.rules.informant_mood)


func path_name() -> String:
	return "공포의 길" if fear_path() else ("자애의 길" if kind_path() else "")


func _become_open() -> void:
	open_secret = true
	event = {}
	for line in table.open_secret_lines:
		_say(line)
	var book: ResidentBook = _terr().book
	for p in book.people:
		book.add_log(p, table.open_secret_log)
	_terr().suspicion = _terr().rules.open_secret_reset


## 게이지 이름: 공공연한 비밀 회의 전 「의심」, 뒤 「소문」 (C-050)
func gauge_name() -> String:
	return "소문" if open_secret else "의심"


## 교단의 진격이 끝남 (HuntersLogic.apply_result): 의심 · 쉬는 날 · 횟수
func hunters_done(held_all: bool, suspicion_after: int) -> void:
	var t: TerritoryLogic = _terr()
	hunters_tonight = false
	crusade_day = -1
	hunters_count += 1
	t.suspicion = suspicion_after
	if not held_all:
		hunters_rest_until = t.day + t.rules.hunters_rest_days


## 의심 단계 (C-057): 0 평온 0~29 · 1 소문 30~59 · 2 감시 60~79 · 3 수배 80~99 · 4 발각 100
const STAGE_NAMES: Array[String] = ["평온", "소문", "감시", "수배", "발각"]


func stage() -> int:
	var v: int = _terr().suspicion
	var bounds: PackedInt32Array = _terr().rules.suspicion_stages
	for i in bounds.size():
		if v < bounds[i]:
			return i
	return bounds.size()


func stage_name() -> String:
	return STAGE_NAMES[stage()]


## 성 반경 안의 집에 사는 영지민 수 (노숙은 뺌 — 성문 앞에서 자도 이웃은 아님)
func near_castle_count() -> int:
	var t: TerritoryLogic = _terr()
	var n: int = 0
	for p in t.book.people:
		if int(p.home) != 0 and t.book.home_center(p).distance_to(t.castle_center()) <= t.rules.castle_radius:
			n += 1
	return n


## 지금 의심 단계의 소문 한 줄 (모닥불 대화, C-031). 없으면 ""
func rumor_line() -> String:
	var lines: PackedStringArray = _rumors()
	return lines[_terr().rng.randi_range(0, lines.size() - 1)] if not lines.is_empty() else ""


## 소문 줄 (표는 3단계: 평온 · 소문 · 감시 이상)
func _rumors() -> PackedStringArray:
	return table.rumors[mini(stage(), table.rumors.size() - 1)] if not table.rumors.is_empty() else PackedStringArray()


## 하루 끝 (advance_day): 성장 (영지민 ÷ 20) · 성 가까이 사는 영지민 · 밀고 (공포의 길) · 하루 감소 (자애의 길 −8) → 새벽 보고 의심 내역 한 줄 (C-057)
func daily(report: Array[String]) -> void:
	var t: TerritoryLogic = _terr()
	var r: TerritoryRules = t.rules
	add(t.book.people.size() / r.suspicion_growth_per, "성장")
	add(near_castle_count() * r.suspicion_near_castle, "성 이웃")
	if fear_path():  # 밀고: 기분 30↓ 영지민마다 5% → 의심 +10, 그 사람 떠남
		for p in t.book.people.duplicate():
			if t.book.mood(p) <= r.informant_mood and t.rng.randf() < r.informant_chance:
				add(r.informant_value, "밀고")
				report.append("%s이(가) 교회에 영주님 이야기를 일러바치고 영지를 떠났습니다. (공포의 길 · 밀고)" % p.name)
				t.book.remove(p)
	add(-(r.kind_path_decay if kind_path() else r.suspicion_decay), "하루")
	report.append(ledger_line())
	ledger.clear()
	ledger_from = t.suspicion
	var lines: PackedStringArray = _rumors()
	if not lines.is_empty() and not t.book.people.is_empty():
		var line: String = lines[t.rng.randi_range(0, lines.size() - 1)]
		t.book.add_log(t.book.people[t.rng.randi_range(0, t.book.people.size() - 1)], line)
		report.append("영지민들 사이 소문: 「%s」" % line)


## 새벽 보고 의심 내역: "의심 42 → 47 (소문) · 성장 +3 · 나그네 +8 · 헌금 −10 · 하루 −5"
func ledger_line() -> String:
	var t: TerritoryLogic = _terr()
	var parts: PackedStringArray = []
	for key: String in ledger:
		if int(ledger[key]) != 0:
			parts.append("%s %+d" % [key, int(ledger[key])])
	var path: String = path_name()
	var total: int = 0
	for key: String in ledger:
		total += int(ledger[key])
	return "%s %d → %d (%s%s)%s" % [gauge_name(), t.suspicion - total, t.suspicion, stage_name(), " · " + path if path != "" else "", " · " + " · ".join(parts) if not parts.is_empty() else ""]


# ── 의심 내리기 (C-057) ─────────────────────────────

## 교회 헌금 (영주 집 → 서재, 하루 1번, 2일부터): 단계별 금화 → −10. 못 하는 이유 ("" = 됨)
func tithe_cost() -> int:
	var costs: PackedInt32Array = _terr().rules.tithe_gold
	return costs[clampi(stage(), 0, costs.size() - 1)]


func tithe_block_reason() -> String:
	var t: TerritoryLogic = _terr()
	if t.day < t.rules.tithe_from_day:
		return "%d일부터" % t.rules.tithe_from_day
	if tithe_day == t.day:
		return "오늘은 이미 냄"
	if crusade_pending():
		return "교단이 이미 움직였음"
	if t.gold < tithe_cost():
		return "금화 %d 필요" % tithe_cost()
	return ""


func pay_tithe() -> String:
	var t: TerritoryLogic = _terr()
	if tithe_block_reason() != "":
		return ""
	var cost: int = tithe_cost()
	t.gold -= cost
	tithe_day = t.day
	var before: int = t.suspicion
	add(-t.rules.tithe_value, "헌금")
	return "교회에 금화 %d을 헌금했습니다. 신부님이 영주님의 신앙심을 칭찬했습니다. (의심 %+d)" % [cost, t.suspicion - before]


## 마녀 재판: 60↑가 처음 된 다음 날 새벽부터 제안 (7일에 1번). 재판할 수 있나
func trial_open() -> bool:
	var t: TerritoryLogic = _terr()
	return high_seen_day >= 0 and t.day > high_seen_day and t.day - last_trial_day >= t.rules.trial_every and trial.is_empty() and not t.book.people.is_empty()


## 재판할 영지민 고름 → 오늘 18:00 우물 앞에서 (trial_minute)
func schedule_trial(person_id: int) -> String:
	var t: TerritoryLogic = _terr()
	var p: Dictionary = t.book.by_id(person_id)
	if not trial_open() or p.is_empty():
		return ""
	trial = {"person": person_id, "day": t.day}
	return "세바스: 오늘 저녁 우물 앞에서 %s의 재판을 열겠습니다. 마을 사람들이 모일 겁니다." % p.name


## 18:00 재판 (TerritoryLogic 낮 시계가 부름): −30 (수다쟁이 · 신앙심 −40, 세 번째부터 절반), 그 사람 떠남 (아이가 있으면 가족째), 공포 +10, 모두 기분 −5 (3일)
func run_trial(force: bool = false) -> Array[String]:
	var t: TerritoryLogic = _terr()
	var r: TerritoryRules = t.rules
	var lines: Array[String] = []
	if trial.is_empty() or int(trial.day) != t.day or (t.minute < r.trial_minute and not force):
		return lines
	var p: Dictionary = t.book.by_id(int(trial.person))
	trial = {}
	if p.is_empty():
		return lines
	var value: int = r.trial_value_gossip if t.book.has_trait(p, "gossip") or t.book.has_trait(p, "pious") else r.trial_value
	if trials_done >= 2:
		value = value / 2
	trials_done += 1
	last_trial_day = t.day
	var before: int = t.suspicion
	add(-value, "마녀 재판")
	var going: Array[Dictionary] = [p]
	var has_kids: bool = t.book.children.any(func(c: Dictionary) -> bool: return int(c.get("mother", 0)) == int(p.id) or int(c.get("father", 0)) == int(p.id))
	if has_kids:
		for id: int in p.get("family", []):
			var other: Dictionary = t.book.by_id(id)
			if not other.is_empty():
				going.append(other)
	for q in going:
		t.book.remove(q)
	t.book.add_fear_all(r.trial_fear)
	for q in t.book.people:
		t.book.add_memory_text(q, "witch_trial", "마녀 재판을 봄", -r.trial_mood, r.trial_mood_days)
	lines.append("18:00 우물 앞 마녀 재판: %s%s이(가) 마을을 떠났습니다. (의심 %+d · 공포 +%d · 모두 기분 −%d)" % [p.name, " 가족" if going.size() > 1 else "", t.suspicion - before, r.trial_fear, r.trial_mood])
	return lines


## 가짜 뱀파이어 사냥 (밤 ⚔ 짐승 핀을 이긴 뒤): 할 수 있나 · 하기 (다음 날 새벽 −20, 수배 −10)
func fake_hunt_open() -> bool:
	var t: TerritoryLogic = _terr()
	var recent: int = fake_hunt_days.filter(func(d: int) -> bool: return t.day - d < t.rules.trial_every).size()
	return t.suspicion >= t.rules.fake_hunt_from and not fake_hunt_days.has(t.day) and recent < t.rules.fake_hunt_per_week


func fake_hunt() -> bool:
	var t: TerritoryLogic = _terr()
	if not fake_hunt_open():
		return false
	fake_hunt_days.append(t.day)
	fake_hunt_pending = t.rules.fake_hunt_value_wanted if stage() >= 3 else t.rules.fake_hunt_value
	return true


## 건물이 다 지어짐 (_on_completed): 우물 처음 −5 · 🦇 뱀파이어 건물 +5 · 교수대 +5 (한 채마다 한 번)
func on_built(b: Dictionary, report: Array[String]) -> void:
	var t: TerritoryLogic = _terr()
	var r: TerritoryRules = t.rules
	var data: BuildingData = TerritoryLogic.building_data(b.id)
	if b.id == "well" and not well_done:
		well_done = true
		add(-r.suspicion_well, "우물")
		report.append("평범한 동네 우물이 생겼습니다. 아주 평범한. (의심 −%d)" % r.suspicion_well)
	elif b.id == "lord_statue" and not statue_done:
		statue_done = true
		add(-r.suspicion_lord_statue, "영주의 동상")
		report.append("광장에 영주님의 동상이 섰습니다. 「이렇게 인자한 얼굴이 뱀파이어일 리가.」 (의심 −%d)" % r.suspicion_lord_statue)
	elif counted.has(b.uid):
		return
	elif data.upkeep_blood > 0 or data.upkeep_kin > 0:
		counted[b.uid] = true
		add(r.suspicion_vampire_building, "건물")
		report.append("영지민들이 %s 쪽을 힐끔거립니다. (의심 +%d)" % [data.display_name, r.suspicion_vampire_building])
	elif b.id == "gallows":
		counted[b.uid] = true
		add(r.suspicion_gallows, "교수대")
		report.append("평범한 영지에도 교수대는 있습니다. 대개는. (의심 +%d)" % r.suspicion_gallows)


# ── 의심 사건 (day-events.md 8장) ─────────────────────

## 오늘 나올 수 있는 사건 id
func possible_events() -> Array[String]:
	var t: TerritoryLogic = _terr()
	var list: Array[String] = ["window"]
	if near_castle_count() > 0:
		list.append("noise")
	if t.day >= 3:
		list.append("wine")
	if t.count_built("canteen") > 0 and not _pious().is_empty():
		list.append("garlic_soup")
	if t.book.population() >= t.rules.secret_mirror_population:
		list.append("mirror")
	return list


func _pious() -> Array[Dictionary]:
	var book: ResidentBook = _terr().book
	return book.people.filter(func(p: Dictionary) -> bool: return book.has_trait(p, "pious"))


## 새벽 (start_day): 3일 아침 30명 칭찬 · 오늘 의심 사건 정하기 (창문의 그림자는 2일 고정, 그 뒤 하루 50%)
func morning(lines: Array[String]) -> void:
	var t: TerritoryLogic = _terr()
	var r: TerritoryRules = t.rules
	if t.first_days and t.day == r.inspection_day and not crowd_paid and t.book.population() >= r.crowd_population:
		crowd_paid = true
		t.gold += r.crowd_gold
		lines.append(table.crowd_line)
	event = {}
	event_day = t.day
	if fake_hunt_pending > 0:  # 어젯밤 가짜 뱀파이어 사냥 (C-057)
		var v: int = fake_hunt_pending
		fake_hunt_pending = 0
		var before: int = t.suspicion
		add(-v, "가짜 뱀파이어")
		lines.append("마을에 「뱀파이어의 시체」 소문이 돕니다. 영주님이 잡으셨다고. (의심 %+d)" % (t.suspicion - before))
	if crusade_day == t.day:  # 교단의 진격: 오늘 밤 (C-057)
		hunters_tonight = true
		lines.append("세바스: 오늘 밤입니다. 교단이 국경을 넘었습니다. (교단의 진격 — 18:00에 [성을 지킨다])")
	elif crusade_pending():
		lines.append("세바스: 교단 도착까지 하루. 울타리 · 망루를 손보시죠.")
	# 수배 단계 경고 (80↑): 하루 한 번
	if t.suspicion >= r.hunters_warn and t.day >= r.hunters_from_day - 1 and hunters_warned_day != t.day and not hunters_tonight and not crusade_pending():
		hunters_warned_day = t.day
		lines.append("세바스: 국경 너머 교회에서 주인님 이야기를 한다더군요. (%s %d · %s — 100이 되면 다음 날 밤 교단이 옵니다)" % [gauge_name(), t.suspicion, stage_name()])
	if trial_open():
		lines.append("세바스: 마을이 술렁입니다. 마녀 재판을 열면 의심을 크게 덜 수 있습니다. (영주 집 → 서재, 7일에 한 번)")
	var id: String = ""
	var chances: PackedFloat32Array = r.secret_event_chances
	if t.first_days and t.day == r.secret_window_day:
		id = "window"
	elif t.day > r.secret_window_day and t.rng.randf() < chances[clampi(stage(), 0, chances.size() - 1)]:
		var list: Array[String] = possible_events()
		if list.size() > 1:
			list.erase(last_event)
		id = list[t.rng.randi_range(0, list.size() - 1)]
	if id == "":
		return
	var person: int = 0
	var calm: Callable = func(q: Dictionary) -> bool: return not (kind_path() and t.book.mood(q) >= r.kind_path_at)  # 자애의 길: 기분 70↑는 안 낌
	match id:
		"wine":
			var owners: Array = t.book.people.filter(func(p: Dictionary) -> bool: return p.job in ResidentBook.OWNER_JOBS)
			var pool: Array = (owners if not owners.is_empty() else t.book.people).filter(calm)
			if not pool.is_empty():
				person = int(pool[t.rng.randi_range(0, pool.size() - 1)].id)
		"garlic_soup":
			var pious: Array = _pious().filter(calm)
			person = int(pious[0].id) if not pious.is_empty() else 0
	if person == 0:  # 입막음할 사람: 성 가까이 사는 영지민 중 아무나
		var pool: Array = t.book.people.filter(calm)
		if not pool.is_empty():
			person = int(pool[t.rng.randi_range(0, pool.size() - 1)].id)
	event = {"id": id, "minute": t.rng.randi_range(r.secret_event_from, r.secret_event_to), "person": person, "done": false}


## 지금 띄울 사건 (시각이 지났고 아직 안 고름): 표 한 줄 + {person_name}. 없으면 {}
func due_event() -> Dictionary:
	var t: TerritoryLogic = _terr()
	if event.is_empty() or bool(event.done) or event_day != t.day or t.minute < int(event.minute) or open_secret:
		return {}
	var data: Dictionary = event_data(String(event.id)).duplicate()
	var p: Dictionary = t.book.by_id(int(event.person))
	data.person_name = String(p.name) if not p.is_empty() else ""
	return data


func event_data(id: String) -> Dictionary:
	for e: Dictionary in table.events:
		if e.id == id:
			return e
	return {}


## 고를 수 없는 이유 ("" = 고를 수 있음). 세바스 핑계 3선택 (C-057): excuse 둘러댐 · ignore 못 본 척 · hush 입막음
func choice_block_reason(choice: String) -> String:
	if not choice in ["excuse", "ignore", "hush"]:
		return "없는 선택"
	if choice == "hush" and _terr().book.by_id(int(event.get("person", 0))).is_empty():
		return "입을 막을 사람이 없음"
	return ""


## 이 사건의 원래 의심 값
func event_base(id: String = "") -> int:
	return int(_terr().rules.secret_event_base.get(id if id != "" else String(event.get("id", "")), 5))


## [둘러댐] 성공 확률: 단계별 (평온 80 · 소문 65 · 감시 50 · 수배 35%), 칙령 「세바스의 입담」 +20%p
func excuse_chance() -> float:
	var t: TerritoryLogic = _terr()
	var list: PackedFloat32Array = t.rules.excuse_success
	var c: float = list[clampi(stage(), 0, list.size() - 1)]
	if t.has_edict("sebas_wit"):
		c += t.rules.excuse_wit_bonus
	return clampf(c, 0.0, 1.0)


## 사건에 답함. 결과 문장
func answer_event(choice: String) -> String:
	var t: TerritoryLogic = _terr()
	if event.is_empty() or bool(event.done) or choice_block_reason(choice) != "":
		return ""
	var id: String = String(event.id)
	var book: ResidentBook = t.book
	var p: Dictionary = book.by_id(int(event.person))
	var before: int = t.suspicion
	var base: int = event_base(id)
	var how: String = ""
	match choice:
		"excuse":
			if t.rng.randf() < excuse_chance():
				add(-t.rules.excuse_success_value, "핑계")
				how = "세바스가 그럴듯하게 둘러댔습니다"
			else:
				add(roundi(base * t.rules.excuse_fail_mult), "의심 사건")
				how = "둘러댄 말이 오히려 의심을 샀습니다"
		"ignore":
			add(base, "의심 사건")
			how = "못 본 척했습니다"
		"hush":
			book.add_fear(p, t.rules.hush_fear)
			book.add_memory_text(p, "hushed", "입막음 당함", -t.rules.hush_mood, 3)
			how = "%s의 입을 막았습니다 (공포 +%d · 기분 −%d)" % [p.name, t.rules.hush_fear, t.rules.hush_mood]
	event.done = true
	last_event = id
	var data: Dictionary = event_data(id)
	var line: String = "%s → %s (의심 %+d)" % [data.get("text", ""), how, t.suspicion - before]
	t._day_report.append(line)
	return line


# ── 감찰 (day-play.md 12장) ──────────────────────────

## 체크리스트 6칸: [{id, text, ok, value}] — value = "18 / 20명" 같은 지금 값
func checklist() -> Array[Dictionary]:
	var t: TerritoryLogic = _terr()
	var r: TerritoryRules = t.rules
	var book: ResidentBook = t.book
	var list: Array[Dictionary] = []
	for row: Dictionary in table.checklist:
		if String(row.id) == "population":  # C-030: 예비 점검엔 영지민 수 항목 없음 (7일 장부에)
			continue
		var ok: bool = false
		var value: String = ""
		match String(row.id):
			"population":
				ok = book.population() >= r.inspection_population
				value = "영지민 %d / %d명" % [book.population(), r.inspection_population]
			"housed":
				var housed: int = housed_count()
				var total: int = book.population()
				ok = total > 0 and float(housed) / total >= r.inspection_housed
				value = "집 있는 영지민 %d / %d명 (%d%%, %d%% 필요)" % [housed, total, roundi(100.0 * housed / maxi(total, 1)), roundi(r.inspection_housed * 100)]
			"craft":  # 가공 시작 (C-021: 성문 수리 대신)
				ok = t.plank >= r.inspection_plank and t.brick >= r.inspection_brick
				value = "판자 %d / %d · 벽돌 %d / %d" % [t.plank, r.inspection_plank, t.brick, r.inspection_brick]
			"suspicion":
				ok = t.suspicion <= r.inspection_suspicion
				value = "%s %d / %d 이하" % [gauge_name(), t.suspicion, r.inspection_suspicion]
			"fatigue":
				ok = book.average_fatigue() < r.inspection_fatigue
				value = "피로도 평균 %d / %d 미만 (아이 뺌)" % [book.average_fatigue(), r.inspection_fatigue]
			"satiety":
				ok = book.average_satiety() >= r.inspection_satiety
				value = "포만감 평균 %d / %d 이상 (아이 포함)" % [book.average_satiety(), r.inspection_satiety]
		list.append({"id": String(row.id), "text": String(row.text), "ok": ok, "value": value})
	return list


## 집이 있는 영지민 (어른은 자기 집, 아이는 부모 집)
func housed_count() -> int:
	var book: ResidentBook = _terr().book
	var n: int = book.people.filter(func(p: Dictionary) -> bool: return int(p.home) != 0).size()
	for c: Dictionary in book.children:
		if book.child_home(c) != 0:
			n += 1
	return n


## 체크리스트를 보여 줄 때 (처음 3일, 감찰 전)
func checklist_shown() -> bool:
	var t: TerritoryLogic = _terr()
	return t.first_days and t.day <= t.rules.inspection_day and inspection.is_empty()


## 견습 서기 루카가 올 때 (3일 16:00, 아직 안 함, C-030)
func inspection_due() -> bool:
	var t: TerritoryLogic = _terr()
	return t.first_days and t.day == t.rules.inspection_day and t.minute >= t.rules.review_minute and inspection.is_empty()


## 예비 점검 (C-030): 5칸을 보고 ✔면 바로 보상, ✖는 「주의 항목」 (7일 장부에서 ×2). 5칸 다면 감찰관 취향 힌트.
## 결과 {day, results, score, perfect, watch, rewards: {id: 글}}
func inspect() -> Dictionary:
	var t: TerritoryLogic = _terr()
	var r: TerritoryRules = t.rules
	var results: Dictionary = {}
	var rewards: Dictionary = {}
	var watch: Array = []
	var score: int = 0
	for row: Dictionary in checklist():
		results[row.id] = row.ok
		if not row.ok:
			watch.append(row.id)
			continue
		score += 1
		var gift: Dictionary = r.review_rewards.get(row.id, {})
		var parts: Array[String] = []
		for key: String in gift:
			t.gain(key, int(gift[key]))
			parts.append("%s +%d%s" % [TerritoryLogic.resource_name(key) if key != "food" else "빵", int(gift[key]), "인분" if key == "food" else ""])
		if row.id == "fatigue":
			parts.append("내일 면접 지원자 +%d" % r.review_rest_applicants)
		rewards[row.id] = ", ".join(parts)
	var perfect: bool = watch.is_empty()
	inspection = {"day": t.day, "results": results, "score": score, "perfect": perfect, "watch": watch, "rewards": rewards, "passed": true, "dine": ""}
	t._day_report.append("견습 서기 루카의 예비 점검: %d/%d칸%s" % [score, results.size(), " — 모범 영지!" if perfect else " — 주의 항목 %d개 (7일 감찰에서 ×2)" % watch.size()])
	return inspection


## 질문 3개와 고를 수 있는 답: [{q, answer, ok}] (체크리스트 ✔면 좋은 답, ✖면 궁색한 답)
func questions() -> Array[Dictionary]:
	var list: Array[Dictionary] = []
	var results: Dictionary = inspection.get("results", {})
	for q: Dictionary in table.questions:
		var ok: bool = bool(results.get(q.check, false))
		list.append({"q": String(q.q), "answer": String(q.ok if ok else q.bad), "ok": ok})
	return list


## 실패 뒤 「저녁 식사에 모실까요?」: 예 = 피 +20 · 의심 +30 · 5일 동안 면접 −2 / 아니오 = 의심 +15. 결과 문장
func dine(yes: bool) -> String:
	var t: TerritoryLogic = _terr()
	var r: TerritoryRules = t.rules
	if String(inspection.get("dine", "")) != "pending":
		return ""
	inspection.dine = "yes" if yes else "no"
	if yes:
		t.blood = mini(t.blood + r.dine_blood, t.blood_cap())
		add(r.dine_suspicion)
		t._day_report.append("제국 감찰 실패 → 감찰관을 저녁 식사에 모심 (피 +%d · 의심 +%d)" % [r.dine_blood, r.dine_suspicion])
		return table.dine_yes_line
	add(r.refuse_suspicion)
	t._day_report.append("제국 감찰 실패 → 영지 등록 보류 (의심 +%d)" % r.refuse_suspicion)
	return table.dine_no_line


func set_estate_name(text: String) -> void:
	estate_name = text.strip_edges().left(16)


## 면접 지원자 수 변화: 예비 점검 「쉬는 영지」 ✔면 다음 날 +1 (C-030) + 7일 감찰 결과 (AuditLogic)
func applicant_change(day: int) -> int:
	var t: TerritoryLogic = _terr()
	var n: int = t.audit.applicant_change(day)
	if not inspection.is_empty() and day == int(inspection.day) + 1 and bool(inspection.get("results", {}).get("fatigue", false)):
		n += t.rules.review_rest_applicants
	return n


## 제국 서기 출신을 받음: 질문 하나를 미리 알려 줌. 문장
func give_clerk_hint() -> String:
	var t: TerritoryLogic = _terr()
	if table.questions.is_empty():
		return ""
	clerk_hint = String(table.questions[t.rng.randi_range(0, table.questions.size() - 1)].q)
	return "서기 출신이 귀띔합니다: 감찰관 오토는 %s (취향: %s)" % ["꼭 「%s」 하고 묻는답니다" % clerk_hint, AuditLogic.TASTE_TEXT.get(t.audit.taste, "?")]


# ── 저장 ──────────────────────────────────────────────

func to_dict() -> Dictionary:
	return {"ledger": ledger.duplicate(), "ledger_from": ledger_from, "crusade_day": crusade_day, "tithe_day": tithe_day, "trial": trial.duplicate(), "trials_done": trials_done, "last_trial_day": last_trial_day,
		"high_seen_day": high_seen_day, "fake_hunt_days": fake_hunt_days.duplicate(), "fake_hunt_pending": fake_hunt_pending,
		"open_secret": open_secret, "hunters_tonight": hunters_tonight, "hunters_rest_until": hunters_rest_until, "hunters_count": hunters_count, "hunters_warned_day": hunters_warned_day, "well_done": well_done, "statue_done": statue_done, "counted": counted.keys(), "event": event.duplicate(), "event_day": event_day,
		"last_event": last_event, "clerk_hint": clerk_hint, "inspection": inspection.duplicate(true), "estate_name": estate_name, "crowd_paid": crowd_paid}


func load_dict(d: Dictionary) -> void:
	open_secret = bool(d.get("open_secret", false))
	for key: String in d.get("ledger", {}):
		ledger[key] = int(d.ledger[key])
	ledger_from = int(d.get("ledger_from", 0))
	crusade_day = int(d.get("crusade_day", -1))
	tithe_day = int(d.get("tithe_day", -1))
	var tr: Dictionary = d.get("trial", {})
	trial = {} if tr.is_empty() else {"person": int(tr.person), "day": int(tr.day)}
	trials_done = int(d.get("trials_done", 0))
	last_trial_day = int(d.get("last_trial_day", -100))
	high_seen_day = int(d.get("high_seen_day", -1))
	for x in d.get("fake_hunt_days", []):
		fake_hunt_days.append(int(x))
	fake_hunt_pending = int(d.get("fake_hunt_pending", 0))
	hunters_tonight = bool(d.get("hunters_tonight", false))
	hunters_rest_until = int(d.get("hunters_rest_until", 0))
	hunters_count = int(d.get("hunters_count", 0))
	hunters_warned_day = int(d.get("hunters_warned_day", -1))
	well_done = bool(d.get("well_done", false))
	statue_done = bool(d.get("statue_done", false))
	for key in d.get("counted", []):
		counted[int(key)] = true
	var e: Dictionary = d.get("event", {})
	event = {} if e.is_empty() else {"id": String(e.id), "minute": int(e.minute), "person": int(e.get("person", 0)), "done": bool(e.get("done", false))}
	event_day = int(d.get("event_day", -1))
	last_event = String(d.get("last_event", ""))
	clerk_hint = String(d.get("clerk_hint", ""))
	var i: Dictionary = d.get("inspection", {})
	if not i.is_empty():
		var results: Dictionary = {}
		for key: String in i.get("results", {}):
			results[key] = bool(i.results[key])
		inspection = {"day": int(i.day), "results": results, "score": int(i.score), "passed": bool(i.get("passed", true)), "perfect": bool(i.get("perfect", false)),
			"dine": String(i.get("dine", "")), "watch": Array(i.get("watch", [])).map(func(x: Variant) -> String: return String(x)), "rewards": (i.get("rewards", {}) as Dictionary).duplicate()}
	estate_name = String(d.get("estate_name", ""))
	crowd_paid = bool(d.get("crowd_paid", false))
