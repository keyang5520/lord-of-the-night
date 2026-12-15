class_name QuestBoard
extends RefCounted
## 의뢰 게시판 (C-114, day-play.md 7-4): 게시판 건물을 지으면 쪽지 3장 (2레벨 4장), 받은 의뢰 2개까지 (2레벨 3개 · 희귀 의뢰).
## 기한 없음: 받은 의뢰는 끝내거나 포기할 때까지 그대로, 받지 않은 쪽지도 그대로. 매일 06:00 빈 자리만 새 의뢰로.
## 실패 · 포기 → 의뢰한 사람 기분 −5 (동료 충성 −3, 떠돌이 없음), 👁 의뢰는 의심 +3 (조건을 어기면 +5).
## 화면 없는 규칙만 (화면은 QuestScreen). 영지(TerritoryLogic)가 하나 가지고 저장함.
## 의뢰 하나 = {uid, id (QuestData), who ("resident" · "companion" · "wanderer"), who_id, who_name, progress, ready (보상 받을 수 있음)}

const DIR: String = "res://data/quests/"
const BUILDING: String = "quest_board"
## 쪽지 수 · 받을 수 있는 수 (레벨 1 · 2)
const OFFERS: Array[int] = [3, 4]
const ACTIVE: Array[int] = [2, 3]
const FAIL_MOOD: int = -5
const FAIL_LOYALTY: int = -3
const FAIL_SUSPICION: int = 3
const BREACH_SUSPICION: int = 5
const REWARD_MOOD_DAYS: int = 3
## 서랍 기본 칸 (RunPlan.drawer_slots_base와 같게, 영지는 런 계획을 모름)
const DRAWER_BASE: int = 4
const WANDERERS: Array[String] = ["떠돌이 상인", "지나가던 나그네", "늙은 행상"]
const KEEP_TEXT: Dictionary = {"no_human": "인간은 죽이지 말 것", "no_church": "교회 쪽과 싸우지 말 것"}

var t: TerritoryLogic
var offers: Array[Dictionary] = []
var active: Array[Dictionary] = []
var seq: int = 1
## 보상 「건물 할인」: 건물 id → % (그 건물 다음 업그레이드 한 번)
var discounts: Dictionary = {}
## 끝낸 · 실패한 수 (보고 · 테스트)
var done_count: int = 0
var failed_count: int = 0
## 처음 쪽지를 붙였나 (게시판을 막 지었으면 06:00을 기다리지 않고 처음 열 때 붙임)
var first_filled: bool = false

static var _all: Array[QuestData] = []


func _init(territory: TerritoryLogic) -> void:
	t = territory


static func all() -> Array[QuestData]:
	if _all.is_empty():
		for file in DirAccess.get_files_at(DIR):
			var path: String = DIR + file.trim_suffix(".remap")
			if path.ends_with(".tres"):
				_all.append(load(path))
	return _all


static func data(id: String) -> QuestData:
	for q: QuestData in all():
		if q.id == id:
			return q
	return null


## 게시판 레벨 (없으면 0)
func level() -> int:
	var best: int = 0
	for b: Dictionary in t.buildings:
		if String(b.id) == BUILDING and int(b.days_left) == 0:
			best = maxi(best, int(b.get("level", 1)))
	return best


func offer_slots() -> int:
	return OFFERS[clampi(level(), 1, 2) - 1] if level() > 0 else 0


func active_slots() -> int:
	return ACTIVE[clampi(level(), 1, 2) - 1] if level() > 0 else 0


## 매일 06:00: 의뢰한 사람이 떠났으면 실패 · 영지 일 자동 완료 · 빈 쪽지 자리 채우기
func start_day(lines: Array[String], rng: RandomNumberGenerator) -> void:
	if level() == 0:
		return
	for q: Dictionary in active.duplicate():
		if String(q.who) == "resident" and t.book.by_id(int(q.who_id)).is_empty():
			lines.append(fail(q, "의뢰한 사람이 영지를 떠났습니다"))
	for q: Dictionary in offers.duplicate():  # 떠난 사람의 쪽지는 떼어 냄 (벌칙 없음)
		if String(q.who) == "resident" and t.book.by_id(int(q.who_id)).is_empty():
			offers.erase(q)
	check_build(lines)
	fill(rng)


## 게시판을 처음 열 때: 아직 한 번도 안 붙였으면 바로 붙임
func ensure_first(rng: RandomNumberGenerator) -> void:
	if not first_filled and level() > 0:
		fill(rng)


## 빈 쪽지 자리를 새 의뢰로 (받은 의뢰 · 걸린 쪽지와 같은 의뢰는 안 나옴)
func fill(rng: RandomNumberGenerator) -> void:
	if level() > 0:
		first_filled = true
	var room: int = offer_slots() - offers.size()
	for i in room:
		var pool: Array[QuestData] = []
		var total: int = 0
		for q: QuestData in all():
			if _can_offer(q):
				pool.append(q)
				total += q.weight
		if pool.is_empty():
			return
		var roll: int = rng.randi_range(1, maxi(total, 1))
		for q: QuestData in pool:
			roll -= q.weight
			if roll <= 0:
				offers.append(_make(q, rng))
				break


func _can_offer(q: QuestData) -> bool:
	if t.day < q.day_from or (q.rare and level() < 2):
		return false
	for list: Array[Dictionary] in [offers, active]:
		for o: Dictionary in list:
			if String(o.id) == q.id:
				return false
	if q.kind == "build":
		for bid: String in q.need:
			if _built_level(bid) >= int(q.need[bid]):
				return false  # 이미 된 일
			var bd: BuildingData = TerritoryLogic.building_data(bid)
			if bd == null or bd.unlock_stage > t.stage:
				return false  # 아직 못 짓는 건물
	if q.requester.begins_with("companion:"):
		return t.companions.has(q.requester.trim_prefix("companion:"))
	if q.requester.begins_with("owner:"):
		return t.count_built(q.requester.trim_prefix("owner:")) > 0 and not t.book.people.is_empty()
	if q.requester == "resident":
		return not t.book.people.is_empty()
	return true


func _make(q: QuestData, rng: RandomNumberGenerator) -> Dictionary:
	var entry: Dictionary = {"uid": seq, "id": q.id, "who": "wanderer", "who_id": "", "who_name": WANDERERS[rng.randi_range(0, WANDERERS.size() - 1)], "progress": 0, "ready": false}
	seq += 1
	if q.requester.begins_with("companion:"):
		var cid: String = q.requester.trim_prefix("companion:")
		entry.who = "companion"
		entry.who_id = cid
		entry.who_name = t.companion_name(cid)
	elif q.requester == "resident" or q.requester.begins_with("owner:"):
		var p: Dictionary = t.book.people[rng.randi_range(0, t.book.people.size() - 1)]
		entry.who = "resident"
		entry.who_id = int(p.id)
		entry.who_name = String(p.name)
		if q.requester.begins_with("owner:"):
			var bd: BuildingData = TerritoryLogic.building_data(q.requester.trim_prefix("owner:"))
			entry.who_name = "%s 주인 %s" % [bd.display_name if bd != null else "", p.name]
	return entry


# ── 받기 · 넘기기 · 보상 · 포기 ─────────────────────────

func accept_block(uid: int) -> String:
	if find(offers, uid).is_empty():
		return "없는 쪽지"
	if active.size() >= active_slots():
		return "받은 의뢰가 가득 (%d개)" % active_slots()
	return ""


func accept(uid: int) -> bool:
	if accept_block(uid) != "":
		return false
	var q: Dictionary = find(offers, uid)
	offers.erase(q)
	active.append(q)
	check_build([])
	return true


## 가져오기: 가진 재료로 넘길 수 있나
func turn_in_block(uid: int) -> String:
	var q: Dictionary = find(active, uid)
	var qd: QuestData = data(String(q.get("id", "")))
	if qd == null or qd.kind != "fetch":
		return "넘기는 의뢰가 아님"
	for key: String in qd.need:
		if t.amount_of(key) < int(qd.need[key]):
			return "%s 모자람 (%d / %d)" % [TerritoryLogic.resource_name(key), t.amount_of(key), int(qd.need[key])]
	return ""


## 넘기기 → 바로 보상. 한 일을 문장으로 ("" = 못 함)
func turn_in(uid: int) -> String:
	if turn_in_block(uid) != "":
		return ""
	var q: Dictionary = find(active, uid)
	t.pay(data(String(q.id)).need)
	return _finish(q)


## 처치 · 구출 · 영지 일이 끝난 의뢰의 보상 받기
func claim(uid: int) -> String:
	var q: Dictionary = find(active, uid)
	if q.is_empty() or not bool(q.ready):
		return ""
	return _finish(q)


func _finish(q: Dictionary) -> String:
	var qd: QuestData = data(String(q.id))
	active.erase(q)
	done_count += 1
	var parts: PackedStringArray = []
	for key: String in qd.reward:
		var n: int = int(qd.reward[key])
		match key:
			"mood":
				var p: Dictionary = t.book.by_id(int(q.who_id)) if String(q.who) == "resident" else {}
				if not p.is_empty():
					t.book.add_memory_text(p, "quest_thanks", "영주님이 부탁을 들어주셨다", n, REWARD_MOOD_DAYS)
					parts.append("%s 기분 +%d" % [q.who_name, n])
			"happy":
				for p: Dictionary in t.book.people:
					t.book.add_memory_text(p, "quest_town", "영주님이 마을 부탁을 들어주셨다", n, REWARD_MOOD_DAYS)
				parts.append("영지민 기분 +%d" % n)
			"loyalty":
				if String(q.who) == "companion" and t.companions.has(String(q.who_id)):
					var info: Dictionary = t.companions[String(q.who_id)]
					info.loyalty = clampi(int(info.get("loyalty", 50)) + n, 0, 100)
					parts.append("%s 충성 +%d" % [q.who_name, n])
			_:
				if key.begins_with("discount:"):
					var bid: String = key.trim_prefix("discount:")
					discounts[bid] = n
					parts.append("%s 다음 업그레이드 −%d%%" % [TerritoryLogic.building_data(bid).display_name, n])
				elif key.begins_with("card:"):
					parts.append(_give_card(key.trim_prefix("card:")))
				else:
					t.gain(key, n)
					parts.append("%s +%d" % [TerritoryLogic.resource_name(key), n])
	return "의뢰 끝: %s → %s" % [qd.title, ", ".join(parts)]


## 칙령 카드 보상: 서랍에 (서랍이 차면 금화 50으로)
func _give_card(card_id: String) -> String:
	var edicts: EdictSet = t.edict_set
	var card: CardData = load("res://data/cards/%s.tres" % card_id) if ResourceLoader.exists("res://data/cards/%s.tres" % card_id) else null
	if edicts != null and card != null and not edicts.drawer.has(card_id) and not edicts.equipped.has(card_id) and edicts.drawer.size() < DRAWER_BASE + edicts.drawer_bought:
		edicts.drawer.append(card_id)
		return "칙령 「%s」 (서랍)" % card.display_name
	t.gain("gold", 50)
	return "금화 +50 (칙령 대신)"


## 포기 (받은 의뢰)
func give_up(uid: int) -> String:
	var q: Dictionary = find(active, uid)
	if q.is_empty():
		return ""
	return fail(q, "포기했습니다")


## 실패 · 포기 벌칙: 의뢰한 사람 기분 −5 (동료 충성 −3) · 👁 의심 +3 (조건을 어기면 +5). 문장
func fail(q: Dictionary, why: String, breach: bool = false) -> String:
	var qd: QuestData = data(String(q.id))
	active.erase(q)
	failed_count += 1
	var parts: PackedStringArray = []
	match String(q.who):
		"resident":
			var p: Dictionary = t.book.by_id(int(q.who_id))
			if not p.is_empty():
				t.book.add_memory_text(p, "quest_failed", "영주님이 부탁을 저버렸다", FAIL_MOOD, REWARD_MOOD_DAYS)
				parts.append("%s 기분 %d" % [q.who_name, FAIL_MOOD])
		"companion":
			if t.companions.has(String(q.who_id)):
				var info: Dictionary = t.companions[String(q.who_id)]
				info.loyalty = clampi(int(info.get("loyalty", 50)) + FAIL_LOYALTY, 0, 100)
				parts.append("%s 충성 %d" % [q.who_name, FAIL_LOYALTY])
	if qd != null and qd.suspicion:
		var s: int = BREACH_SUSPICION if breach else FAIL_SUSPICION
		t.secret.add(s, "의뢰")
		parts.append("의심 +%d" % s)
	return "의뢰 실패: %s (%s)%s" % [qd.title if qd != null else String(q.id), why, " — " + ", ".join(parts) if not parts.is_empty() else ""]


# ── 저절로 끝나는 의뢰 ──────────────────────────────────

## 영지 일: 건물이 되면 보상 받기로
func check_build(lines: Array[String]) -> void:
	for q: Dictionary in active:
		var qd: QuestData = data(String(q.id))
		if qd == null or qd.kind != "build" or bool(q.ready):
			continue
		var all_done: bool = true
		for bid: String in qd.need:
			if _built_level(bid) < int(qd.need[bid]):
				all_done = false
		if all_done:
			q.ready = true
			lines.append("의뢰 「%s」 끝 — 게시판에서 보상을 받으세요." % qd.title)


func _built_level(bid: String) -> int:
	var best: int = 0
	for b: Dictionary in t.buildings:
		if String(b.id) == bid and int(b.days_left) == 0:
			best = maxi(best, int(b.get("level", 1)) - (1 if bool(b.get("upgrading", false)) else 0))
	return best


## 밤이 끝난 새벽: 잡은 적 {적 id: 수} · 죽인 인간 수 · 교회와 싸움 · 구한 길 잃은 사람 · 못 데려온 길 잃은 사람 → 진행 · 완료 · 실패. 보고 문장
func on_night(kills: Dictionary, humans: int, church: int, rescued: int, missed: int) -> Array[String]:
	var lines: Array[String] = []
	for q: Dictionary in active.duplicate():
		var qd: QuestData = data(String(q.id))
		if qd == null or bool(q.ready):
			continue
		if qd.keep == "no_human" and humans > 0:
			lines.append(fail(q, "약속을 어겼습니다: 인간을 죽였습니다", true))
			continue
		if qd.keep == "no_church" and church > 0:
			lines.append(fail(q, "약속을 어겼습니다: 교회 쪽과 싸웠습니다", true))
			continue
		match qd.kind:
			"kill":
				for key: String in qd.need:
					for enemy: String in key.split("|", false):
						q.progress = int(q.progress) + int(kills.get(enemy, 0))
					if int(q.progress) >= int(qd.need[key]):
						q.progress = int(qd.need[key])
						q.ready = true
			"rescue":
				if rescued > 0:
					q.progress = mini(int(q.progress) + rescued, int(qd.need.get("lost", 1)))
					q.ready = int(q.progress) >= int(qd.need.get("lost", 1))
				elif missed > 0:
					lines.append(fail(q, "찾은 사람을 데려오지 못했습니다"))
					continue
		if bool(q.ready):
			lines.append("의뢰 「%s」 끝 — 게시판에서 보상을 받으세요." % qd.title)
	return lines


# ── 보이기 ────────────────────────────────────────────

## 할 일 한 줄: 「가죽 5 가져오기」 · 「굶주린 늑대 3 처치」 …
static func task_text(qd: QuestData) -> String:
	var parts: PackedStringArray = []
	for key: String in qd.need:
		var n: int = int(qd.need[key])
		match qd.kind:
			"fetch":
				parts.append("%s %d" % [TerritoryLogic.resource_name(key), n])
			"kill":
				var first: String = key.get_slice("|", 0)
				var unit: UnitData = load("res://data/enemies/%s.tres" % first) if ResourceLoader.exists("res://data/enemies/%s.tres" % first) else null
				parts.append("%s %d" % [unit.display_name if unit != null else first, n])
			"rescue":
				parts.append("길 잃은 사람 %d" % n)
			"build":
				var bd: BuildingData = TerritoryLogic.building_data(key)
				parts.append("%s%s" % [bd.display_name if bd != null else key, " %d레벨" % n if n > 1 else ""])
	return " · ".join(parts) + {"fetch": " 가져오기", "kill": " 처치", "rescue": " 데려오기", "build": " 짓기" if qd.need.values().max() <= 1 else ""}[qd.kind]


## 진행 「가죽 3 / 5」 (가져오기는 지금 가진 양)
func progress_text(q: Dictionary) -> String:
	var qd: QuestData = data(String(q.id))
	if bool(q.ready):
		return "끝 — 보상 받기"
	match qd.kind:
		"fetch":
			var parts: PackedStringArray = []
			for key: String in qd.need:
				parts.append("%s %d / %d" % [TerritoryLogic.resource_name(key), mini(t.amount_of(key), int(qd.need[key])), int(qd.need[key])])
			return " · ".join(parts)
		"build":
			return "짓는 중"
	var total: int = 0
	for key: String in qd.need:
		total += int(qd.need[key])
	return "%d / %d" % [int(q.progress), total]


## 보상 글
static func reward_text(qd: QuestData) -> String:
	var parts: PackedStringArray = []
	for key: String in qd.reward:
		var n: int = int(qd.reward[key])
		match key:
			"mood":
				parts.append("기분 +%d" % n)
			"happy":
				parts.append("영지민 기분 +%d" % n)
			"loyalty":
				parts.append("충성 +%d" % n)
			_:
				if key.begins_with("discount:"):
					parts.append("%s 업그레이드 −%d%%" % [TerritoryLogic.building_data(key.trim_prefix("discount:")).display_name, n])
				elif key.begins_with("card:"):
					parts.append("칙령 카드 1장")
				else:
					parts.append("%s +%d" % [TerritoryLogic.resource_name(key), n])
	return " · ".join(parts)


## 벌칙 미리 보기 글 (쪽지에)
static func penalty_text(qd: QuestData, who: String) -> String:
	var parts: PackedStringArray = []
	if who == "resident":
		parts.append("포기하면 기분 %d" % FAIL_MOOD)
	elif who == "companion":
		parts.append("포기하면 충성 %d" % FAIL_LOYALTY)
	if qd.suspicion:
		parts.append("👁 실패하면 의심 +%d" % FAIL_SUSPICION)
	return " · ".join(parts)


static func find(list: Array[Dictionary], uid: int) -> Dictionary:
	for q: Dictionary in list:
		if int(q.uid) == uid:
			return q
	return {}


# ── 저장 ──────────────────────────────────────────────

func to_dict() -> Dictionary:
	return {"offers": offers.duplicate(true), "active": active.duplicate(true), "seq": seq, "discounts": discounts.duplicate(), "done": done_count, "failed": failed_count, "first": first_filled}


func load_dict(d: Dictionary) -> void:
	offers.clear()
	active.clear()
	for q in d.get("offers", []):
		if data(String(q.get("id", ""))) != null:
			offers.append(q)
	for q in d.get("active", []):
		if data(String(q.get("id", ""))) != null:
			active.append(q)
	seq = int(d.get("seq", 1))
	discounts = d.get("discounts", {}).duplicate()
	done_count = int(d.get("done", 0))
	failed_count = int(d.get("failed", 0))
	first_filled = bool(d.get("first", false))
