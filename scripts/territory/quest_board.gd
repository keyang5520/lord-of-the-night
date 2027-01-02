class_name QuestBoard
extends RefCounted
## 의뢰 게시판 (C-114 · C-141 · C-336, day-play.md 7-4): 짓지 않고 영주 집 문 옆에 저절로 붙음 (is_up). 단계 = 영주 집 단계: 쪽지 3 / 4 / 4장, 받은 의뢰 2 / 2 / 3개. 쪽지는 **한 판에 한 번씩** (끝 · 포기 · 실패하면 다시 안 붙음).
## 기한 없음: 받은 의뢰는 끝내거나 포기할 때까지 그대로, 받지 않은 쪽지도 그대로. 매일 06:00 빈 자리에 줄 선 의뢰 하나씩 (다 쓰면 빈 자리).
## 실패 · 포기 → 의뢰한 사람 기분 −5 (동료 충성 −3, 떠돌이 없음), 👁 의뢰는 의심 +3 (조건을 어기면 +5).
## 화면 없는 규칙만 (화면은 의뢰 게시판 창 = QuestWindow). 영지(TerritoryLogic)가 하나 가지고 저장함.
## 의뢰 하나 = {uid, id (QuestData), who ("resident" · "companion" · "wanderer"), who_id, who_name, progress, ready (보상 받을 수 있음)}
## 영입 쪽지 (C-123): 일반 의뢰와 따로 1자리 · 받으면 손님방 1명 (식량 1) · 쉬운 길 / 어려운 길 · 끝내면 다음 아침 합류 (RunState가 데려옴)

const DIR: String = "res://data/quests/"
## 옛 저장에 서 있던 게시판 건물 (불러올 때 거두고 재료를 돌려줌, C-336)
const BUILDING: String = "quest_board"
## 쪽지 수 · 받을 수 있는 수 (영주 집 단계별, C-191 · C-336)
const OFFERS: Array[int] = [3, 4, 4]
const ACTIVE: Array[int] = [2, 2, 3]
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
## 한 판에 한 번 (C-141): 의뢰 id → {status: "done" · "gave_up" · "failed", day}. 여기 있으면 다시 안 붙음
var history: Dictionary = {}
## 처음 쪽지를 붙였나 (막 붙었으면 06:00을 기다리지 않고 처음 열 때 붙임)
var first_filled: bool = false
## 옛 저장에서 이미 지어 쓰던 게시판 (C-336): 날짜 · 연구와 상관없이 붙은 것으로
var built_before: bool = false
## 아직 안 본 새 쪽지가 있나 (쌓기 줄 「📌 새 부탁이 붙었습니다」, 게시판 창을 열면 꺼짐)
var fresh: bool = false
## 영입 쪽지 (C-123): 걸린 쪽지 {uid, id, name} · 손님방 {uid, id, name, path ("easy" · "hard"), progress, ready} · 끝냈거나 떠난 쪽지 id · 데려온 ★4 수 · ★5를 데려왔나
var recruit_offer: Dictionary = {}
var recruit_active: Dictionary = {}
var recruit_gone: Array[String] = []
var named_joined: int = 0
var star5_done: bool = false
## 데려온 영입 쪽지 id (C-141 일지 「끝낸 것」, recruit_gone은 데려온 사람 + 떠난 사람) · 손님방에 들어온 날
var recruit_done: Array[String] = []
var recruit_since: int = 0
## 런이 이어 줌 (저장 안 함): 단계 0~3 (RunState.recruit_stage) · 받을 자리 검사 ("hunter" · "sup" → "" 또는 못 받는 이유)
var stage_of: Callable = Callable()
## 끝낸 의뢰의 난이도 기본 보상 · 런이 할 일 (C-141 6장): on_reward.call(grade, 제목, 고유 보상 {}) → 문장 ("" = 없음)
var on_reward: Callable = Callable()
var room_check: Callable = Callable()
## 쪽지로 안 오고 밤 지도에서만 구하는 사람인가 (hunters.csv id → bool, C-259 새 이야기)
var night_only: Callable = Callable()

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


## 영주 집에 게시판이 붙었나 (C-336): 8일 아침 (장부소와 같은 날) · 이미 지어 쓰던 저장
func is_up() -> bool:
	if built_before:
		return true
	return t.day >= t.wages.realm_day()


## 게시판 단계 = 영주 집 단계 (아직 안 붙었으면 0)
func level() -> int:
	return clampi(t.stage, 1, 3) if is_up() else 0


func offer_slots() -> int:
	return OFFERS[mini(level(), OFFERS.size()) - 1] if level() > 0 else 0


func active_slots() -> int:
	return ACTIVE[mini(level(), ACTIVE.size()) - 1] if level() > 0 else 0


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
	var before: int = offers.size()
	fill(rng)
	if offers.size() > before:  # 새 쪽지가 붙은 아침 (C-141)
		if not TerritoryRules.act_off("board_news"):
			lines.append(NEW_LINE)
		fresh = true
	if not recruit_active.is_empty():  # 손님방 식량 1 (C-123)
		t.food = maxi(t.food - GUEST_FOOD, 0)
	fill_recruit(rng)


## 쌓기 줄 (누르면 의뢰 게시판 창)
const NEW_LINE: String = "📌 새 부탁이 붙었습니다"


## 처음 열 때: 아직 한 번도 안 붙였으면 바로 붙임
func ensure_first(rng: RandomNumberGenerator) -> void:
	if not first_filled and level() > 0:
		fill(rng)
		fill_recruit(rng)


## 빈 쪽지 자리를 새 의뢰로 (받은 의뢰 · 걸린 쪽지와 같은 의뢰는 안 나옴)
func fill(rng: RandomNumberGenerator) -> void:
	if level() > 0:
		first_filled = true
	var room: int = offer_slots() - offers.size()
	for i in room:
		var pool: Array[QuestData] = []
		var total: int = 0
		for q: QuestData in all():
			if q.kind != "recruit" and _can_offer(q):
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
	if t.day < q.day_from or history.has(q.id):  # 한 판에 한 번 (C-141)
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
			if bd == null or bd.unlock_stage > t.stage or not t.unlocks.is_open(bid):
				return false  # 아직 못 짓는 건물 (열림 사슬 C-148 포함)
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
		entry.who_name = Foremen.companion_name(t, cid)
	elif q.requester == "resident" or q.requester.begins_with("owner:"):
		var p: Dictionary = t.book.people[rng.randi_range(0, t.book.people.size() - 1)]
		entry.who = "resident"
		entry.who_id = int(p.id)
		entry.who_name = String(p.name)
		if q.requester.begins_with("owner:"):
			var bd: BuildingData = TerritoryLogic.building_data(q.requester.trim_prefix("owner:"))
			entry.who_name = "%s 주인 %s" % [bd.display_name if bd != null else "", p.name]
			if bd != null and bd.id == "hunting_lodge":  # 사냥막은 동료만 (C-195)
				entry.who_name = "사냥막 단골 %s" % p.name  # 기분이 바뀌는 그 영지민 (C-336)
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
			return "%s 모자람 (%d / %d)" % [Goods.title(key), t.amount_of(key), int(qd.need[key])]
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
	history[qd.id] = {"status": "done", "day": t.day}
	var parts: PackedStringArray = []
	var run_keys: Dictionary = {}  # 런이 할 고유 보상 (지금은 없음, C-336)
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
			"people":  # 그 가족 영지민 (길 잃은 가족 찾기)
				for i in n:
					t.book.add(t.book.make("migrant"))
				parts.append("영지민 +%d" % n)
			_:
				if key.begins_with("discount:"):
					var bid: String = key.trim_prefix("discount:")
					discounts[bid] = n
					parts.append("%s 다음 업그레이드 −%d%%" % [TerritoryLogic.building_data(bid).display_name, n])
				elif key.begins_with("card:"):
					parts.append(_give_card(key.trim_prefix("card:")))
				else:
					t.gain(key, n)
					parts.append("%s +%d" % [Goods.title(key), n])
	var base: String = String(on_reward.call(qd.grade, qd.title, run_keys)) if on_reward.is_valid() else ", ".join(QuestRewards.give_resources(t, qd.grade))
	if base != "":
		parts.insert(0, base)
	return "의뢰 끝: %s %s → %s" % [qd.title, QuestRewards.skulls(qd.grade), ", ".join(parts)]


## 칙령 카드 보상: 서랍에 (서랍이 차면 금화 50으로)
func _give_card(card_id: String) -> String:
	var edicts: EdictSet = t.edict_set
	var card: CardData = load("res://data/cards/%s.tres" % card_id) if ResourceLoader.exists("res://data/cards/%s.tres" % card_id) else null
	if edicts != null and card != null and not edicts.owns(card_id) and edicts.drawer.size() < DRAWER_BASE + edicts.drawer_bought:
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
	history[String(q.id)] = {"status": "gave_up" if why == "포기했습니다" else "failed", "day": t.day}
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
	if not recruit_active.is_empty() and not bool(recruit_active.ready):  # 영입 쪽지 「짓기」
		var task: Dictionary = parse_task(recruit_task(data(String(recruit_active.id)), String(recruit_active.path)))
		if String(task.type) == "build" and _built_level(String(task.building)) >= int(task.n):
			recruit_active.ready = true
			lines.append("%s의 부탁을 들어줬습니다 — 내일 아침 성으로 옵니다." % String(recruit_active.name))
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
			lines.append("의뢰 「%s」 끝 — 영주 집에서 보상을 받으세요." % qd.title)


func _built_level(bid: String) -> int:
	var best: int = 0
	for b: Dictionary in t.buildings:
		if String(b.id) == bid and int(b.days_left) == 0:
			best = maxi(best, int(b.get("level", 1)) - (1 if bool(b.get("upgrading", false)) else 0))
	return best


## 밤이 끝난 새벽: 잡은 적 {적 id: 수} · 죽인 인간 수 · 교회와 싸움 · 구한 길 잃은 사람 → 진행 · 완료 · 실패. 보고 문장
func on_night(kills: Dictionary, humans: int, church: int, rescued: int) -> Array[String]:
	var lines: Array[String] = []
	if not recruit_active.is_empty() and not bool(recruit_active.ready):  # 영입 쪽지 「처치」 (C-123)
		var task: Dictionary = parse_task(recruit_task(data(String(recruit_active.id)), String(recruit_active.path)))
		if String(task.type) == "kill":
			for enemy: String in String(task.enemies).split("|", false):
				recruit_active.progress = int(recruit_active.progress) + int(kills.get(enemy, 0))
			if int(recruit_active.progress) >= int(task.n):
				recruit_active.progress = int(task.n)
				recruit_active.ready = true
				lines.append("%s의 부탁을 들어줬습니다 — 아침에 합류합니다." % String(recruit_active.name))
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
		if bool(q.ready):
			lines.append("의뢰 「%s」 끝 — 영주 집에서 보상을 받으세요." % qd.title)
	return lines


# ── 보이기 ────────────────────────────────────────────

## 탭 이름의 수: 걸린 쪽지 + 영입 쪽지
func note_count() -> int:
	return offers.size() + (0 if recruit_offer.is_empty() else 1)


## 보상을 받을 수 있는 의뢰가 있나 (탭의 붉은 점)
func any_ready() -> bool:
	return active.any(func(q: Dictionary) -> bool: return bool(q.ready))


## 할 일 한 줄: 「가죽 5 가져오기」 · 「굶주린 늑대 3 처치」 …
static func task_text(qd: QuestData) -> String:
	var parts: PackedStringArray = []
	for key: String in qd.need:
		var n: int = int(qd.need[key])
		match qd.kind:
			"fetch":
				parts.append("%s %d개" % [Goods.title(key), n])
			"kill":
				parts.append("%s %d마리" % [foes_name(key), n])
			"rescue":
				parts.append("길 잃은 사람 %d명" % n)
			"build":
				var bd: BuildingData = TerritoryLogic.building_data(key)
				parts.append("%s%s" % [bd.display_name if bd != null else key, " %d레벨" % n if n > 1 else ""])
	return " · ".join(parts) + {"fetch": " 가져오기", "kill": " 잡기", "rescue": " 데려오기", "build": " 짓기" if qd.need.values().max() <= 1 else ""}[qd.kind]


## 오늘 밤 할 의뢰 (QuestMarks.rows): 아직 안 끝난 처치 · 가져오기 · 데려오기 + 손님방 사람의 부탁. fights = 영입 전투 자리 (RescueLog.rescue_pins)
func night_rows(fights: Dictionary = {}) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for q: Dictionary in active:
		var qd: QuestData = data(String(q.id))
		if qd == null or bool(q.ready) or qd.kind == "build":
			continue
		for key: String in qd.need:
			out.append(_night_row("sq_b_" + qd.id, qd.title, qd.kind, key, int(qd.need[key]), int(q.progress)))
	if recruit_active.is_empty() or bool(recruit_active.ready):
		return out
	var id: String = "sq_rc_" + String(recruit_active.id)
	var title: String = "%s의 부탁" % String(recruit_active.name)
	var task: Dictionary = parse_task(recruit_task(data(String(recruit_active.id)), String(recruit_active.path)))
	match String(task.type):
		"kill":
			out.append(_night_row(id, title, "kill", String(task.enemies), int(task.n), int(recruit_active.progress)))
		"fetch":
			for key: String in task.pay:
				if key != "gold":
					out.append(_night_row(id, title, "fetch", key, int(task.pay[key]), 0))
		"fight":
			for at: String in fights:
				if String(fights[at].id) == "note:" + String(recruit_active.id):
					out.append({"id": id, "title": title, "kind": "fight", "foes": [], "mat": "", "need": 1, "base": 0, "what": "그를 쫓는 무리 이기기", "site": at, "who": String(fights[at].id)})
	return out


func _night_row(id: String, title: String, kind: String, key: String, need: int, progress: int) -> Dictionary:
	var what: String = foes_name(key) if kind == "kill" else ("길 잃은 사람" if kind == "rescue" else Goods.title(key))
	return {"id": id, "title": title, "kind": kind, "foes": Array(key.split("|", false)) if kind == "kill" else [], "mat": key if kind == "fetch" else "",
		"need": need, "base": mini(t.amount_of(key), need) if kind == "fetch" else progress, "what": what, "site": "", "who": ""}


## 잡을 적 이름: 하나 · 「둘 중 아무거나」 · 셋부터는 「늑대」 「도적 무리」처럼 묶어서
static func foes_name(key: String) -> String:
	var names: PackedStringArray = []
	for foe: String in key.split("|", false):
		var path: String = "res://data/enemies/%s.tres" % foe
		var unit: UnitData = load(path) if ResourceLoader.exists(path) else null
		names.append(unit.display_name if unit != null else foe)
	if names.size() <= 2:
		return " 또는 ".join(names)
	return "늑대" if key.begins_with("wolf") else names[0] + " 무리"


## 진행 「가죽 3 / 5」 (가져오기는 지금 가진 양)
func progress_text(q: Dictionary) -> String:
	var qd: QuestData = data(String(q.id))
	if bool(q.ready):
		return "다 했어요. [보상 받기]를 누르세요"
	match qd.kind:
		"fetch":
			var parts: PackedStringArray = []
			for key: String in qd.need:
				parts.append("%s %d / %d" % [Goods.title(key), mini(t.amount_of(key), int(qd.need[key])), int(qd.need[key])])
			return " · ".join(parts)
		"build":
			return "아직"
	var total: int = 0
	for key: String in qd.need:
		total += int(qd.need[key])
	return "%s %d / %d" % [foes_name(String(qd.need.keys()[0])) if qd.kind == "kill" else "길 잃은 사람", int(q.progress), total]


## 보상 글
static func reward_text(qd: QuestData) -> String:
	var parts: PackedStringArray = []
	for key: String in qd.reward:
		var n: int = int(qd.reward[key])
		match key:
			"mood":
				parts.append("부탁한 사람 기분 +%d" % n)
			"happy":
				parts.append("영지민 모두 기분 +%d" % n)
			"loyalty":
				parts.append("충성 +%d" % n)
			"people":
				parts.append("영지민 +%d" % n)
			"baron_back":
				parts.append("남작군 깃발 %d칸 물러남" % n)
			_:
				if key.begins_with("discount:"):
					parts.append("%s 다음 업그레이드 값 −%d%%" % [TerritoryLogic.building_data(key.trim_prefix("discount:")).display_name, n])
				elif key.begins_with("card:"):
					parts.append("칙령 카드 1장")
				else:
					parts.append("%s +%d" % [Goods.title(key), n])
	return " · ".join(parts)


## 벌칙 미리 보기 글 (쪽지에)
static func penalty_text(qd: QuestData, who: String) -> String:
	var parts: PackedStringArray = []
	if who == "resident":
		parts.append("포기하면 기분 %d" % FAIL_MOOD)
	elif who == "companion":
		parts.append("포기하면 충성 %d" % FAIL_LOYALTY)
	if qd.suspicion:
		parts.append("포기하면 의심 +%d" % FAIL_SUSPICION)
	return " · ".join(parts)


static func find(list: Array[Dictionary], uid: int) -> Dictionary:
	for q: Dictionary in list:
		if int(q.uid) == uid:
			return q
	return {}


# ── 저장 ──────────────────────────────────────────────

func to_dict() -> Dictionary:
	return {"offers": offers.duplicate(true), "active": active.duplicate(true), "seq": seq, "discounts": discounts.duplicate(), "done": done_count, "failed": failed_count, "first": first_filled, "built_before": built_before, "fresh": fresh,
		"recruit_offer": recruit_offer.duplicate(), "recruit_active": recruit_active.duplicate(), "recruit_gone": recruit_gone.duplicate(), "named_joined": named_joined, "star5_done": star5_done, "history": history.duplicate(true), "recruit_done": recruit_done.duplicate(), "recruit_since": recruit_since}


func load_dict(d: Dictionary) -> void:
	offers.clear()
	active.clear()
	for q: Dictionary in d.get("offers", []):
		if data(String(q.get("id", ""))) != null:
			offers.append(q)
	for q: Dictionary in d.get("active", []):
		if data(String(q.get("id", ""))) != null:
			active.append(q)
	seq = int(d.get("seq", 1))
	discounts = (d.get("discounts", {}) as Dictionary).duplicate()
	done_count = int(d.get("done", 0))
	failed_count = int(d.get("failed", 0))
	first_filled = bool(d.get("first", false))
	built_before = bool(d.get("built_before", false))
	fresh = bool(d.get("fresh", false))
	recruit_offer = (d.get("recruit_offer", {}) as Dictionary).duplicate()
	recruit_active = (d.get("recruit_active", {}) as Dictionary).duplicate()
	for key: Dictionary in [recruit_offer, recruit_active]:
		if not key.is_empty() and data(String(key.get("id", ""))) == null:
			key.clear()
	recruit_gone.clear()
	for id in d.get("recruit_gone", []):
		recruit_gone.append(String(id))
	named_joined = int(d.get("named_joined", 0))
	star5_done = bool(d.get("star5_done", false))
	history = (d.get("history", {}) as Dictionary).duplicate(true)
	for id: String in history.keys():  # 없어진 의뢰 (C-336): 기록도 지움 (일지에 제목 없는 줄이 안 남게)
		if data(id) == null:
			history.erase(id)
	recruit_done.clear()
	for id in d.get("recruit_done", []):
		recruit_done.append(String(id))
	recruit_since = int(d.get("recruit_since", 0))


# ── 영입 쪽지 (C-123) ────────────────────────────────

## 손님방에 머무는 사람이 먹는 식량 (하루)
const GUEST_FOOD: int = 1
## 단계마다 나오는 ★ (0 게시판이 붙은 뒤 · 1 잿빛 송곳니 뒤 · 2 흔적 3 · 3 문지기 뒤)
const STAGE_STARS: Array = [[2], [2, 3], [3, 4], [4, 5]]
const JOB_NAMES: Dictionary = {"warrior": "전사", "archer": "궁수", "buffer": "버퍼", "assassin": "암살자", "beast": "수인", "healer": "힐러"}


func recruit_stage() -> int:
	return clampi(int(stage_of.call()), 0, 3) if stage_of.is_valid() else 0


## 그 쪽지의 사람: {kind: "hunter" · "sup", star, job, fit, named (구출 id 또는 "")}
static func recruit_info(qd: QuestData) -> Dictionary:
	var parts: PackedStringArray = qd.recruit.split(":")
	if parts[0] == "named":
		var r: RescueData = RescueData.of(parts[1] if parts.size() > 1 else "")
		if r == null:
			return {}
		var star: int = r.join_star if r.kind == "hunter" else r.star  # 이름 있는 동료의 ★ = 합류 ★ (승급 단계의 시작, C-203 4-1)
		return {"kind": "hunter" if r.kind == "hunter" else "sup", "star": star, "job": r.job, "fit": r.fit, "named": r.id, "name": r.display_name, "act": r.act, "note_stage": r.note_stage}
	return {"kind": parts[0], "star": int(parts[1]) if parts.size() > 1 else 2, "job": parts[2] if parts[0] == "hunter" and parts.size() > 2 else "",
		"fit": parts[2] if parts[0] == "sup" and parts.size() > 2 else "", "named": "", "name": ""}


## 빈 영입 쪽지 자리를 채움 · 단계가 올라 낮아진 ★ 쪽지는 바꿈. 손님방에 사람이 있으면 그대로
func fill_recruit(rng: RandomNumberGenerator) -> void:
	if level() == 0 or not recruit_active.is_empty():
		return
	var stars: Array = STAGE_STARS[recruit_stage()]
	if _brann_due():  # 길드를 지으면 브란의 쪽지가 바로 붙음 (C-203 4-6)
		if String(recruit_offer.get("id", "")) != BRANN_NOTE:
			recruit_offer = {"uid": seq, "id": BRANN_NOTE, "name": String(recruit_info(data(BRANN_NOTE)).name)}
			seq += 1
		return
	if not recruit_offer.is_empty():
		var qd: QuestData = data(String(recruit_offer.id))
		if qd != null and String(recruit_info(qd).get("kind", "")) == "hunter" and _recruit_can_offer(qd, stars):
			return
		if qd != null and int(recruit_info(qd).get("star", 0)) >= int(stars[0]) and not NOT_ON_NOTE.has(qd.id):
			return
		recruit_offer = {}
	var pool: Array[QuestData] = []
	var total: int = 0
	for q: QuestData in all():
		if q.kind == "recruit" and _recruit_can_offer(q, stars):
			pool.append(q)
			total += q.weight
	if pool.is_empty():
		return
	var roll: int = rng.randi_range(1, maxi(total, 1))
	for q: QuestData in pool:
		roll -= q.weight
		if roll <= 0:
			var info: Dictionary = recruit_info(q)
			var person: String = String(info.name)
			if person == "" and String(info.kind) == "sup":  # ★2~3 관리인은 쪽지에 적힌 말이 이름
				person = q.title
			elif person == "":
				person = t.book.new_name("m" if rng.randf() < 0.55 else "f", rng)
			recruit_offer = {"uid": seq, "id": q.id, "name": person}
			seq += 1
			return


const BRANN_NOTE: String = "rc_h_brann"
## 쪽지로 안 오는 사람: 핀치는 3장 보상 · 리라와 루는 1막에 안 나옴
const NOT_ON_NOTE: Array[String] = ["rc_tax_officer", "rc_hunter", "rc_wolf_child"]
## 그 건물이 열린 뒤에만 걸리는 영입 쪽지: 쪽지 → 건물 (은퇴한 조련사는 사냥막을 맡으러 옴)
const NEEDS_OPEN: Dictionary = {"rc_tamer": "hunting_lodge"}


## 브란의 쪽지를 걸 때인가: 길드가 서 있고, 아직 안 데려왔고, 손님방이 비었음
func _brann_due() -> bool:
	if night_only.is_valid() and night_only.call("h_brann"):
		return false
	if recruit_gone.has(BRANN_NOTE) or data(BRANN_NOTE) == null or not recruit_active.is_empty():
		return false
	return t.buildings.any(func(b: Dictionary) -> bool: return String(b.id) == "hunters_guild" and int(b.days_left) == 0)


func _recruit_can_offer(q: QuestData, stars: Array) -> bool:
	if night_only.is_valid() and night_only.call(String(recruit_info(q).get("named", ""))):
		return false
	if not recruit_gone.has(q.id) and t.day >= q.day_from:
		var who: Dictionary = recruit_info(q)
		if String(who.get("kind", "")) == "hunter":  # 밤 동료는 이름 있는 1막 다섯뿐 (C-203 4-1): 무작위 · 뒤 막 동료 쪽지는 안 걸림. 단계는 hunters.csv note_stage
			return String(who.get("named", "")) != "" and int(who.get("act", 0)) == 1 and int(who.get("note_stage", 0)) <= recruit_stage()
	if recruit_gone.has(q.id) or NOT_ON_NOTE.has(q.id) or q.stage > recruit_stage() or t.day < q.day_from:
		return false
	if NEEDS_OPEN.has(q.id) and not t.unlocks.is_open(String(NEEDS_OPEN[q.id])):
		return false
	var info: Dictionary = recruit_info(q)
	if info.is_empty() or not int(info.star) in stars:
		return false
	if recruit_paths(q).all(func(path: String) -> bool: return path_block(q, path) != ""):
		return false  # 둘 다 지금은 못 들어줌
	match int(info.star):
		4:  # 1막 ★4는 1~2명: 한 명을 데려오면 다음 ★4는 단계 3에
			return named_joined < (1 if recruit_stage() < 3 else 2)
		5:
			return not star5_done
	return true


## 받을 수 있나 ("" = 됨)
func recruit_accept_block() -> String:
	if recruit_offer.is_empty():
		return "걸린 영입 쪽지가 없음"
	if not recruit_active.is_empty():
		return "손님방에 이미 한 명이 머묾"
	var info: Dictionary = recruit_info(data(String(recruit_offer.id)))
	if room_check.is_valid():
		return String(room_check.call(String(info.kind)))
	return ""


## 이 쪽지에서 고를 수 있는 길: ★4부터 관리인은 싸우기만 (쉬운 길 글은 그 전에 받은 옛 저장이 씀)
static func recruit_paths(qd: QuestData) -> Array[String]:
	var info: Dictionary = recruit_info(qd)
	return ["hard"] if String(info.get("kind", "")) == "sup" and int(info.get("star", 0)) >= 4 else ["easy", "hard"]


## 그 부탁을 지금 영지에서 할 수 있나 ("" = 됨): 아직 못 짓는 건물을 바라는 부탁은 못 고름
func path_block(qd: QuestData, path: String) -> String:
	var task: Dictionary = parse_task(recruit_task(qd, path))
	var need: PackedStringArray = [String(task.building)] if String(task.type) == "build" else PackedStringArray()
	if String(task.type) == "need":
		for part in String(task.cond).split(";", false):
			if part.get_slice(":", 0) in ["level", "built"]:
				need.append(part.get_slice(":", 1))
	for bid: String in need:
		var bd: BuildingData = TerritoryLogic.building_data(bid)
		if _built_level(bid) == 0 and (bd == null or bd.unlock_stage > t.stage or not t.unlocks.is_open(bid)):
			return "%s 아직 지을 수 없어요" % BattleTypes.josa(bd.display_name if bd != null else bid, "은", "는")
	return ""


## 그 길의 이름
static func path_name(qd: QuestData, path: String) -> String:
	if recruit_paths(qd).size() == 1 and path == "hard":
		return "싸워서 돕기"
	return "쉬운 부탁" if path == "easy" else "어려운 부탁"


## 받기: path "easy" 쉬운 길 · "hard" 어려운 길 → 손님방
func accept_recruit(path: String) -> bool:
	if recruit_accept_block() != "" or not recruit_paths(data(String(recruit_offer.id))).has(path) or path_block(data(String(recruit_offer.id)), path) != "":
		return false
	recruit_active = recruit_offer.duplicate()
	recruit_since = t.day
	recruit_active.path = path
	recruit_active.progress = 0
	recruit_active.ready = false
	recruit_offer = {}
	check_build([])
	return true


## 고른 길의 할 일 글 (QuestData.easy / hard)
static func recruit_task(qd: QuestData, path: String) -> String:
	if qd == null:
		return ""
	return qd.hard if path == "hard" else qd.easy


## 그 길로 얻는 특성 id
static func recruit_traits(qd: QuestData, path: String) -> Array[String]:
	var list: Array[String] = []
	for id in (qd.hard_traits if path == "hard" else qd.easy_traits).split("|", false):
		list.append(id)
	return list


## 할 일 글 → {type, …}: fetch {pay: {자원: 수}} · kill {enemies, n} · build {building, n} · need {cond} · fight {group, realm} (group "guard" = ★4 자리의 지키는 적)
static func parse_task(spec: String) -> Dictionary:
	var type: String = spec.get_slice(":", 0)
	var rest: String = spec.substr(type.length() + 1)
	match type:
		"fetch":
			var pay: Dictionary = {}
			for part in rest.split(";", false):
				pay[part.get_slice(":", 0)] = int(part.get_slice(":", 1))
			return {"type": type, "pay": pay}
		"kill":
			var at: int = rest.rfind(":")
			return {"type": type, "enemies": rest.substr(0, at), "n": int(rest.substr(at + 1))}
		"build":
			return {"type": type, "building": rest.get_slice(":", 0), "n": maxi(int(rest.get_slice(":", 1)), 1)}
		"need":
			return {"type": type, "cond": rest}
		"fight":
			return {"type": type, "group": rest.get_slice("@", 0), "realm": rest.get_slice("@", 1) if rest.contains("@") else ""}
	return {"type": type}


## 할 일 한 줄 (쪽지 · 받은 줄)
static func recruit_task_text(qd: QuestData, path: String) -> String:
	var task: Dictionary = parse_task(recruit_task(qd, path))
	match String(task.type):
		"fetch":
			var parts: PackedStringArray = []
			for key: String in task.pay:
				parts.append("%s %d" % [Goods.title(key), int(task.pay[key])])
			return " · ".join(parts) + " 주기"
		"kill":
			return "밤에 %s %d마리 잡기" % [foes_name(String(task.enemies)), int(task.n)]
		"build":
			var bd: BuildingData = TerritoryLogic.building_data(String(task.building))
			return "%s%s 짓기" % [bd.display_name if bd != null else String(task.building), " %d레벨" % int(task.n) if int(task.n) > 1 else ""]
		"need":
			return need_text(String(task.cond))
		"fight":
			return "밤에 그를 쫓는 무리와 싸워 이기기 (밤 지도의 두루마리 자리)"
	return String(task.type)


## 조건 글 「대장간 2레벨 · 금화 300 보유」
static func need_text(cond: String) -> String:
	var parts: PackedStringArray = []
	for part in cond.split(";", false):
		var key: String = part.get_slice(":", 0)
		var arg: String = part.get_slice(":", 1)
		var n: int = int(part.get_slice(":", 2)) if part.get_slice_count(":") > 2 else int(arg)
		match key:
			"level":
				parts.append("치료소를 병원으로 올림" if arg == "herb_hut" and n == 2 else BuildUnlocks.level_name(arg, n))
			"built":
				parts.append("%s 짓기" % TerritoryLogic.building_data(arg).display_name)
			"gold":
				parts.append("금화 %d 모아 두기" % n)
			"mood":
				parts.append("영지민 평균 기분 %d 넘기기" % n)
			"checkups":
				parts.append("사혈 치료 %d명 하기" % n)
			"wins":
				parts.append("그 자리에서 %d번 이기기" % n)
			"visits":
				parts.append("그 자리에 %d번 가 보기" % n)
			_:
				parts.append(part)
	return " · ".join(parts)


## 조건 부탁의 지금 수 「기분 48 / 55」 ("" = 셀 것 없음)
func need_now(cond: String) -> String:
	var parts: PackedStringArray = []
	for part in cond.split(";", false):
		var n: int = int(part.get_slice(":", part.get_slice_count(":") - 1))
		match part.get_slice(":", 0):
			"level":
				parts.append("지금 %d레벨" % _built_level(part.get_slice(":", 1)))
			"gold":
				parts.append("금화 %d / %d" % [mini(t.gold, n), n])
			"mood":
				parts.append("기분 %d / %d" % [t.book.average_mood(), n])
			"checkups":
				parts.append("%d / %d명" % [mini(t.checkups_total, n), n])
	return " · ".join(parts)


## 건네기 (fetch 길): 가진 것으로 낼 수 있나
func recruit_turn_in_block() -> String:
	if recruit_active.is_empty() or bool(recruit_active.ready):
		return "건넬 것 없음"
	var task: Dictionary = parse_task(recruit_task(data(String(recruit_active.id)), String(recruit_active.path)))
	if String(task.type) != "fetch":
		return "건네는 부탁이 아님"
	for key: String in task.pay:
		if t.amount_of(key) < int(task.pay[key]):
			return "%s 모자람 (%d / %d)" % [Goods.title(key), t.amount_of(key), int(task.pay[key])]
	return ""


func recruit_turn_in() -> String:
	if recruit_turn_in_block() != "":
		return ""
	var task: Dictionary = parse_task(recruit_task(data(String(recruit_active.id)), String(recruit_active.path)))
	t.pay(task.pay)
	recruit_active.ready = true
	return "%s에게 건넸다. 내일 아침 성으로 온다." % String(recruit_active.name)


## 조건 · 전투 길이 끝남 (RunState가 부름)
func recruit_mark_ready() -> void:
	if not recruit_active.is_empty():
		recruit_active.ready = true


## 포기: 그 사람은 떠남 (벌칙 없음, 그 판엔 다시 안 나옴). 다음 날 새 쪽지
func give_up_recruit() -> String:
	if recruit_active.is_empty():
		return ""
	var person: String = String(recruit_active.name)
	recruit_gone.append(String(recruit_active.id))
	recruit_active = {}
	return "%s 손님방을 비우고 떠났다." % BattleTypes.josa(person, "이", "가")


## 합류 끝 (RunState가 데려온 뒤): 손님방을 비우고 ★4 · ★5 셈
func finish_recruit() -> void:
	if recruit_active.is_empty():
		return
	var info: Dictionary = recruit_info(data(String(recruit_active.id)))
	if int(info.get("star", 0)) == 4:
		named_joined += 1
	elif int(info.get("star", 0)) == 5:
		star5_done = true
	recruit_gone.append(String(recruit_active.id))
	recruit_done.append(String(recruit_active.id))
	recruit_active = {}


## 쪽지 끝 한 줄 (단계 2부터): 「이 사람이라면 ○○를 넘을 수 있습니다」
func recruit_wall_text() -> String:
	match recruit_stage():
		2:
			return "이 사람이라면 문지기의 방패를 넘을 수 있습니다."
		3:
			return "이 사람이라면 핵심부의 성벽을 넘을 수 있습니다."
	return ""


## 특성 이름들
func trait_names(qd: QuestData, path: String) -> String:
	var info: Dictionary = recruit_info(qd)
	var table: Dictionary = t.rules.hunter_traits if String(info.get("kind", "")) == "hunter" else t.rules.sup_traits
	var names: PackedStringArray = []
	for id in recruit_traits(qd, path):
		names.append(String((table.get(id, {}) as Dictionary).get("name", id)))
	return " · ".join(names) if not names.is_empty() else "고유 효과"
