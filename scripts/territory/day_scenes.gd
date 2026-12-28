class_name DayScenes
extends RefCounted
## 낮 사건 (C-309): 창을 띄우지 않고 지도 위 사람들의 행동이 달라지는 것으로 보임. 새 이야기 (TerritoryLogic.realm_money)에서만.
## 셋: 일 내기 (bet) · 밤마다 줄어드는 빵 (bread) · 동료의 낮 (mate). 모르고 지나가도 벌은 없음 (빵 몇 인분만 줆).
## TerritoryLogic이 들고 있고 화면을 모름. 그림은 PeopleLayer, 글 · 단추는 DaySceneUi.

## 숨어 사는 사람 둘 (차례로 한 번씩). hello = 찾았을 때 하는 말 · special = ResidentBook.make에 넘기는 값
const HIDERS: Array[Dictionary] = [
	{"title": "숨어 사는 남매", "hello": "동생이 배고파해서요. 저는 일할 수 있어요. 동생만 재워 주세요.", "join": "누나가 영지민이 됩니다. 동생은 어려서 일하지 않습니다.",
		"special": {"name": "레니", "gender": "f", "age": "young", "origin": "rescued", "traits": ["diligent"], "skills": {"cook": 2}, "quote": "빵값은 일해서 갚을게요. 동생 몫까지요."}},
	{"title": "검문소에서 달아난 짐꾼", "hello": "남작의 짐을 지다 도망쳤습니다. 빵은… 냄새가 너무 좋았습니다.", "join": "힘쓰는 일에 익숙한 사람입니다.",
		"special": {"name": "볼프람", "gender": "m", "age": "middle", "origin": "rescued", "traits": ["sturdy"], "skills": {"stone": 2}, "quote": "여기 빵은 훔칠 때보다 앉아서 먹을 때가 낫군요."}},
]
## 동료마다 낮에 가는 곳 (앞에서부터 있는 것 · "site" = 짓는 중인 건물), 하는 일, 혼잣말, 손에 든 것
const MATES: Dictionary = {
	"h_brann": {"places": ["site", "quarry", "brick_kiln", "lumber_yard"], "act": "돌을 나르고 있습니다", "prop": "stone", "lines": ["이쯤은 칼보다 가볍지.", "비켜. 돌 간다.", "밥값은 해야지."]},
	"h_bram": {"places": ["lumber_yard", "sawmill", "site"], "act": "나무를 고르고 있습니다", "prop": "log", "lines": ["이 나무가 제일 잘 말랐어요.", "숲 냄새가 나네요. 좋은 쪽으로요."]},
	"h_kas": {"places": ["tavern", "canteen", "tax_office"], "act": "주사위를 굴리고 있습니다", "prop": "dice", "lines": ["한 판 하지. 돈은 말고, 비밀로.", "또 여섯이군. 운이 나쁜데."]},
	"h_sera": {"places": ["tax_office", "sawmill", "quarry", "lumber_yard"], "act": "나온 물건을 세고 있습니다", "prop": "arrow", "lines": ["마흔둘, 마흔셋. 셈이 맞아요.", "하나 비어요. 누가 앉았나 봐요."]},
	"h_elin": {"places": ["clinic", "canteen", "bakery", "farm"], "act": "사람들 안색을 살피고 있습니다", "prop": "bowl", "lines": ["살아 계시죠? 그럼 드세요.", "맥이 뛰네요. 좋은 날이에요."]},
}

## 일 내기 {uid 건물, a, b 영지민 id, sa, sb 지금까지 해낸 일, pick 건 사람 (0 = 안 걺), snack 새참을 준 분 (−1 = 안 줌), done, won}. 없으면 {}
var bet: Dictionary = {}
var bet_day: int = -1
## 줄어드는 빵 {who HIDERS 번호, nights 없어진 밤 수, path [[x,y] …] 식당 → 숨은 곳, shown 보이는 토막 수, guard 지키는 영지민 id, found}. 없으면 {}
var bread: Dictionary = {}
## 끝난 숨은 사람 수 · 다음 일이 시작될 수 있는 날
var bread_done: int = 0
var bread_from: int = -1
## 동료의 낮 {id 동료, named, uid 건물, pick 옆에 붙인 영지민 id (0 = 아직)}. 없으면 {}
var mate: Dictionary = {}
var mate_last: String = ""
## 지난밤 이긴 전투에 나간 동료 id (런이 적음)
var fought: Array[String] = []
var _t: WeakRef
## 게임 결과에 안 섞이게 따로 굴림
var rng := RandomNumberGenerator.new()


func _init(territory: TerritoryLogic) -> void:
	_t = weakref(territory)


func _terr() -> TerritoryLogic:
	return _t.get_ref() as TerritoryLogic


func _rules() -> TerritoryRules:
	return _terr().rules


func on() -> bool:
	return true


func note_fought(ids: Array) -> void:
	for id: Variant in ids:
		if not fought.has(String(id)):
			fought.append(String(id))


# ── 하루 시작 · 10분마다 ─────────────────────────────

## 06:00 (자리에 다 앉은 뒤): 빵 → 동료. 내기는 일이 시작된 뒤 tick이 엶
func start_day(lines: Array[String]) -> void:
	bet = {}
	mate = {}
	if not on():
		fought.clear()
		return
	_bread_morning(lines)
	_mate_morning()
	fought.clear()


func tick(lines: Array[String]) -> void:
	if not on():
		return
	var t: TerritoryLogic = _terr()
	var r: TerritoryRules = _rules()
	if bet.is_empty() and t.minute >= r.bet_start and t.minute < r.bet_close and _bet_day_ok():
		_open_bet(lines)
	elif bet_running() and t.minute >= r.bet_end:
		_finish_bet(lines)


# ── 일 내기 ─────────────────────────────────────────

func _bet_day_ok() -> bool:
	var t: TerritoryLogic = _terr()
	var r: TerritoryRules = _rules()
	return not TerritoryRules.act_off("bet") and t.day >= r.bet_from_day and not r.scene_skip_days.has(t.day) and (bet_day < 0 or t.day - bet_day >= r.bet_gap)


## 같은 건물에서 같은 일을 하는 두 사람 가운데 빠르기가 가장 비슷한 쌍
func _open_bet(lines: Array[String]) -> void:
	var t: TerritoryLogic = _terr()
	var best: Array = []
	var best_gap: float = INF
	for b: Dictionary in t.buildings:
		if t.logistics.produce_res(b) == "" or not t.is_on(b) or t.logistics.stop_reason(b) != "" or not ResidentBook.SKILL_FOR.has(String(b.id)):
			continue
		var crew: Array[Dictionary] = t.book.seated(int(b.uid), "day")
		for i in crew.size():
			for j in range(i + 1, crew.size()):
				var gap: float = absf(t.book.work_power(crew[i], b) - t.book.work_power(crew[j], b))
				if gap < best_gap:
					best_gap = gap
					best = [b, crew[i], crew[j]]
	if best.is_empty():
		return
	bet_day = t.day
	bet = {"uid": int(best[0].uid), "a": int(best[1].id), "b": int(best[2].id), "sa": 0.0, "sb": 0.0, "pick": 0, "snack": -1, "done": false, "won": 0}
	lines.append("%s에서 %s %s 누가 많이 하나 겨루기 시작했습니다." % [_place(int(bet.uid)), BattleTypes.josa(String(best[1].name), "과", "와"), BattleTypes.josa(String(best[2].name), "이", "가")])


func _place(uid: int) -> String:
	var b: Dictionary = _terr().by_uid(uid)
	return TerritoryLogic.building_data(b.id).display_name if not b.is_empty() else "일터"


func bet_running() -> bool:
	return not bet.is_empty() and not bool(bet.done)


func in_bet(person_id: int) -> bool:
	return bet_running() and person_id in [int(bet.a), int(bet.b)]


func bet_score(person_id: int) -> float:
	return float(bet.sa) if person_id == int(bet.a) else float(bet.sb)


func rival_of(person_id: int) -> Dictionary:
	return _terr().book.by_id(int(bet.b) if person_id == int(bet.a) else int(bet.a))


## 겨루는 동안의 빠르기 배수: 둘 다 신이 나서 조금 빠르고, 한 시간마다 기세가 바뀜. 새참을 먹으면 한동안 더 빠름
func pace(person_id: int, uid: int) -> float:
	if not in_bet(person_id) or uid != int(bet.uid):
		return 1.0
	var t: TerritoryLogic = _terr()
	var r: TerritoryRules = _rules()
	var wave: float = float(absi(hash("%d:%d:%d" % [t.day, person_id, t.minute / 60])) % 1000) / 999.0
	var out: float = 1.0 + r.bet_zeal + lerpf(-r.bet_wave, r.bet_wave, wave)
	if person_id == int(bet.pick) and int(bet.snack) >= 0 and t.minute < int(bet.snack) + r.bet_snack_minutes:
		out += r.bet_snack_speed
	return out


## 1분 일한 몫 (작업 1번 = 1.0). 일하지 못한 시간 (밥 · 창고 가득)은 안 쌓임
func worked(person_id: int, uid: int, share: float) -> void:
	if not in_bet(person_id) or uid != int(bet.uid) or _terr().minute < _rules().bet_start:
		return
	var key: String = "sa" if person_id == int(bet.a) else "sb"
	bet[key] = float(bet[key]) + share


func pick_block(person_id: int) -> String:
	if not in_bet(person_id):
		return "내기가 끝났어요"
	if int(bet.pick) != 0:
		return "이미 걸었어요"
	if _terr().minute >= _rules().bet_close:
		return "승부가 기울어 이제는 못 걸어요"
	return ""


func pick(person_id: int) -> String:
	var why: String = pick_block(person_id)
	if why != "":
		return why
	bet.pick = person_id
	return "%s 이긴다는 데 걸었습니다. %s까지 겨룹니다." % [BattleTypes.josa(String(_terr().book.by_id(person_id).name), "이", "가"), TerritoryLogic.clock_text(_rules().bet_end)]


func snack_block(person_id: int) -> String:
	if not in_bet(person_id) or int(bet.pick) != person_id:
		return "건 사람에게만 줄 수 있어요"
	if int(bet.snack) >= 0:
		return "새참은 한 번이에요"
	if _terr().kitchen.total() < 1:
		return "남은 음식이 없어요"
	return ""


## 새참 (음식 1인분): 배가 차서 밥 먹으러 자리를 안 비우고, 피로가 조금 풀리고, 한동안 더 빠름
func snack(person_id: int) -> String:
	var why: String = snack_block(person_id)
	if why != "":
		return why
	var t: TerritoryLogic = _terr()
	var r: TerritoryRules = _rules()
	t.kitchen.take_cheapest(1)
	var p: Dictionary = t.book.by_id(person_id)
	p.satiety = mini(int(p.satiety) + r.bet_snack_satiety, 100)
	p.fatigue = maxi(int(p.fatigue) - r.bet_snack_rest, 0)
	bet.snack = t.minute
	return "%s 새참을 받고 소매를 걷었습니다." % BattleTypes.josa(String(p.name), "이", "가")


func _finish_bet(lines: Array[String]) -> void:
	var t: TerritoryLogic = _terr()
	var r: TerritoryRules = _rules()
	bet.done = true
	var a: Dictionary = t.book.by_id(int(bet.a))
	var b: Dictionary = t.book.by_id(int(bet.b))
	if a.is_empty() or b.is_empty() or float(bet.sa) + float(bet.sb) < 1.0:
		lines.append("%s의 내기는 일이 멈춰 승부가 나지 않았습니다." % _place(int(bet.uid)))
		return
	var won: Dictionary = a if float(bet.sa) >= float(bet.sb) else b
	var lost: Dictionary = b if won == a else a
	bet.won = int(won.id)
	for pair: Array in [[a, b], [b, a]]:  # 겨룬 둘은 친해짐
		(pair[0].rivals as Array).erase(int(pair[1].id))
		if not (pair[0].friends as Array).has(int(pair[1].id)) and not (pair[0].family as Array).has(int(pair[1].id)):
			(pair[0].friends as Array).append(int(pair[1].id))
		t.book.add_memory_text(pair[0], "bet", "신나게 겨룬 날", r.bet_mood, 2)
	var text: String = "내기: %s %s 이겼습니다. 둘은 친구가 됐습니다." % [BattleTypes.josa(String(won.name), "이", "가"), BattleTypes.josa(String(lost.name), "을", "를")]
	if int(bet.pick) == int(won.id):
		text += " " + _raise_star(won, String(t.by_uid(int(bet.uid)).get("id", "")))
	lines.append(text)


## 건 사람이 이김: 솜씨 경험을 다음 ★까지 채움 → 오늘 밤 daily_growth가 올림 (숙련공 처리도 그쪽). ★3까지만
func _raise_star(p: Dictionary, building_id: String) -> String:
	var r: TerritoryRules = _rules()
	var skill: String = String(ResidentBook.SKILL_FOR.get(building_id, ""))
	var star: int = maxi(int((p.skills as Dictionary).get(skill, 0)), 1)
	if skill == "" or star >= r.bet_star_max:
		_terr().book.add_memory_text(p, "bet_won", "영주님이 나를 믿어 주셨다", r.bet_mood * 2, 3)
		return "거신 대로입니다. (%s의 기분 +%d)" % [p.name, r.bet_mood * 2]
	if not p.has("exp"):
		p.exp = {}
	p.exp[skill] = maxi(int((p.exp as Dictionary).get(skill, 0)), int(r.exp_thresholds[star - 1]))
	return "거신 대로입니다. 오늘 밤 %s의 %s 솜씨가 ★%d이 됩니다." % [p.name, String(_terr().book.table.skills.get(skill, skill)), star + 1]


# ── 밤마다 줄어드는 빵 ──────────────────────────────

func _bread_morning(lines: Array[String]) -> void:
	var t: TerritoryLogic = _terr()
	var r: TerritoryRules = _rules()
	if bread.is_empty():
		if TerritoryRules.act_off("bread"):
			return
		var first: int = r.bread_days[bread_done] if bread_done < r.bread_days.size() and bread_done < HIDERS.size() else 9999
		if t.day < maxi(first, bread_from) or r.scene_skip_days.has(t.day) or t.kitchen.total() < r.bread_min_food:
			return
		var path: Array = _make_trail()
		if path.is_empty():
			return
		bread = {"who": bread_done, "nights": 0, "path": path, "shown": 1, "guard": 0, "found": false}
	elif bool(bread.found):
		return
	elif int(bread.guard) != 0:  # 지난밤 지킨 사람이 잡음
		var p: Dictionary = t.book.by_id(int(bread.guard))
		bread.guard = 0
		if not p.is_empty():
			p.fatigue = mini(int(p.fatigue) + r.bread_guard_fatigue, 100)
			bread.found = true
			bread.path = [bread.path[0]]
			lines.append("%s 밤새 음식을 지키다 빵을 집던 손을 붙잡았습니다. 그 자리에서 기다립니다." % BattleTypes.josa(String(p.name), "이", "가"))
			return
	if int(bread.nights) >= r.bread_nights:
		lines.append("발자국이 영지 밖으로 이어집니다. 이제 음식은 줄지 않습니다.")
		_end_bread()
		return
	bread.nights = int(bread.nights) + 1
	var took: int = t.kitchen.take_cheapest(mini(rng.randi_range(r.bread_take[0], r.bread_take[1]), t.kitchen.total()))
	lines.append("밤사이 음식이 %d인분 없어졌습니다. 작은 발자국이 남아 있습니다." % took)


func _end_bread() -> void:
	bread = {}
	bread_done += 1
	bread_from = _terr().day + 2


## 식당 문 앞에서 숨은 곳까지 걷는 길 [[x, y] …]. 식당이 막힌 자리에 있으면 빵집 · 창고 · 영주 집에서. 없으면 []
func _make_trail() -> Array:
	var t: TerritoryLogic = _terr()
	for id: String in ["canteen", "bakery", "storehouse"]:
		for b: Dictionary in t.buildings:
			if String(b.id) == id and int(b.days_left) == 0:
				var path: Array = _trail_from(t.logistics.door(int(b.uid)))
				if not path.is_empty():
					return path
	return _trail_from(t.logistics.door(Logistics.CASTLE))


## 숨은 곳 = 나무 · 돌 · 어두운 숲 · 폐허 바로 옆의 걸을 수 있는 칸
func _trail_from(from: Vector2i) -> Array:
	var t: TerritoryLogic = _terr()
	var r: TerritoryRules = _rules()
	var spots: Array[Vector2i] = []
	for y in range(from.y - r.bread_far, from.y + r.bread_far + 1):
		for x in range(from.x - r.bread_far, from.x + r.bread_far + 1):
			var c := Vector2i(x, y)
			if maxi(absi(x - from.x), absi(y - from.y)) < r.bread_near or not t.logistics.walkable(c) or ClearWork.is_road(t, c):
				continue
			for d: Vector2i in [Vector2i.UP, Vector2i.LEFT, Vector2i.RIGHT]:
				if t.base_ground(c + d) in ["F", "R", "N"] or not ClearWork.ruin_at(t, c + d).is_empty():
					spots.append(c)
					break
	for i in mini(12, spots.size()):
		var path: Array[Vector2i] = t.logistics.path_between(from, spots[rng.randi_range(0, spots.size() - 1)])
		if path.size() >= r.bread_near and path.size() <= r.bread_far * 3:
			return path.map(func(c: Vector2i) -> Array: return [c.x, c.y])
	return []


func trail_cells() -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	if bread.is_empty() or bool(bread.found):
		return out
	var n: int = ceili(float((bread.path as Array).size()) * int(bread.shown) / _rules().bread_parts)
	for i in mini(n, (bread.path as Array).size()):
		out.append(Vector2i(int(bread.path[i][0]), int(bread.path[i][1])))
	return out


## 지금 살펴볼 자리 = 보이는 발자국의 끝. 없으면 (−1, −1)
func trail_end() -> Vector2i:
	var cells: Array[Vector2i] = trail_cells()
	return cells[-1] if not cells.is_empty() else Vector2i(-1, -1)


## 숨어 살던 사람이 서 있는 칸 (찾은 뒤)
func hider_cell() -> Vector2i:
	if bread.is_empty() or not bool(bread.found):
		return Vector2i(-1, -1)
	return Vector2i(int(bread.path[-1][0]), int(bread.path[-1][1]))


## 발자국 끝을 살펴봄: 다음 토막이 드러나고, 마지막이면 사람을 찾음
func follow() -> String:
	if trail_end().x < 0:
		return ""
	if int(bread.shown) < _rules().bread_parts:
		bread.shown = int(bread.shown) + 1
		return "풀을 헤치니 발자국이 더 이어집니다."
	bread.found = true
	return "%s 찾았습니다." % BattleTypes.josa(String(hider().title), "을", "를")


func hider() -> Dictionary:
	return HIDERS[clampi(int(bread.get("who", 0)), 0, HIDERS.size() - 1)]


## 오늘 밤 식당을 지킴: 가장 덜 지친 사람 하나 (피로 +, 새벽에 잡음)
func set_guard() -> String:
	if bread.is_empty() or bool(bread.found) or int(bread.guard) != 0:
		return ""
	var list: Array[Dictionary] = _terr().book.people.filter(func(p: Dictionary) -> bool: return not bool(p.get("down", false)) and int(p.fatigue) < _rules().rest_stop)
	if list.is_empty():
		return "모두 지쳐서 밤을 새울 사람이 없어요"
	list.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a.fatigue) < int(b.fatigue) if int(a.fatigue) != int(b.fatigue) else int(a.id) < int(b.id))
	bread.guard = int(list[0].id)
	return "오늘 밤 %s 음식을 지킵니다. (내일 피로 +%d)" % [BattleTypes.josa(String(list[0].name), "이", "가"), _rules().bread_guard_fatigue]


## 찾은 사람: 받아 줌 (영지민 +1) 또는 빵을 쥐여 보냄 (음식 1 · 의심 −)
func answer(take_in: bool) -> String:
	if bread.is_empty() or not bool(bread.found):
		return ""
	var t: TerritoryLogic = _terr()
	var r: TerritoryRules = _rules()
	var h: Dictionary = hider()
	var text: String = ""
	if take_in:
		var p: Dictionary = t.book.add(t.book.make(String(h.special.origin), "human", h.special))
		t.add_scale(r.bread_scale, "숨은 사람을 받아 줌")
		text = "%s 영지민이 됐습니다. %s" % [BattleTypes.josa(String(p.name), "이", "가"), String(h.join)]
	else:
		t.kitchen.take_cheapest(1)
		t.secret.add(-r.bread_send_suspicion, "빵을 쥐여 보냄")
		text = "빵을 쥐여 보냈습니다. 밖에서 좋은 소문이 돕니다. (의심 −%d)" % r.bread_send_suspicion
	_end_bread()
	return text


# ── 동료의 낮 ───────────────────────────────────────

## 어젯밤 이긴 전투에 나갔고 오늘 쉬는 동료 하나 (어제 나온 동료는 되도록 뺌)
func _mate_morning() -> void:
	var t: TerritoryLogic = _terr()
	if _rules().scene_skip_days.has(t.day):
		return
	var list: Array[Dictionary] = []
	for h: Dictionary in t.hunters:
		if fought.has(String(h.id)) and MATES.has(String(h.get("named", ""))) and String(h.get("doing", "rest")) == "rest" and not t.hunter_injury.has(String(h.id)):
			list.append(h)
	var fresh: Array[Dictionary] = list.filter(func(h: Dictionary) -> bool: return String(h.id) != mate_last)
	if not fresh.is_empty():
		list = fresh
	while not list.is_empty():
		var h: Dictionary = list.pop_at(rng.randi_range(0, list.size() - 1))
		for place: String in MATES[String(h.named)].places:
			var b: Dictionary = _place_for(place)
			if b.is_empty():
				continue
			mate = {"id": String(h.id), "named": String(h.named), "uid": int(b.uid), "pick": 0}
			if helpers().is_empty():
				mate = {}
				continue
			mate_last = String(h.id)
			return


func _place_for(place: String) -> Dictionary:
	var t: TerritoryLogic = _terr()
	for b: Dictionary in t.buildings:
		if place == "site":
			if t.is_build_site(b) and not t.is_pending_site(b):
				return b
		elif String(b.id) == place and int(b.days_left) == 0 and t.is_on(b):
			return b
	return {}


## 낮 일이 바뀌거나 다치면 그만둠
func mate_uid(hunter_id: String) -> int:
	if mate.is_empty() or String(mate.id) != hunter_id or _terr().by_uid(int(mate.uid)).is_empty():
		return 0
	return int(mate.uid)


func mate_info() -> Dictionary:
	return MATES.get(String(mate.get("named", "")), {})


## 옆에 붙일 수 있는 사람 (셋까지): 그 건물에서 일하는 사람 (공사장이면 건축공), 빈 칸이 있으면 노는 사람도
func helpers() -> Array[Dictionary]:
	var t: TerritoryLogic = _terr()
	if mate.is_empty():
		return []
	var b: Dictionary = t.by_uid(int(mate.uid))
	if b.is_empty():
		return []
	var site: bool = t.is_build_site(b)
	var out: Array[Dictionary] = t.book.builders("day") if site else t.book.seated(int(b.uid), "day")
	if not site and t.book.free_seats(b) > 0:
		for p: Dictionary in t.book.people:
			if int(p.get("work_pref", 0)) == 0 and t.book.can_work_today(p) and t.book.pick_block_reason(p) == "":
				out.append(p)
	return out.slice(0, 3)


## 옆에서 배울 솜씨 (공사장 = 건축)
func mate_skill() -> String:
	var b: Dictionary = _terr().by_uid(int(mate.get("uid", 0)))
	if b.is_empty():
		return ""
	return "build" if _terr().is_build_site(b) else String(ResidentBook.SKILL_FOR.get(String(b.id), ""))


## 옆에 붙임: 그 사람 솜씨 경험 +, 그 건물 빨라짐, 오늘 밤 그 동료의 재주가 전투마다 한 번 더
func join(person_id: int) -> String:
	var t: TerritoryLogic = _terr()
	var r: TerritoryRules = _rules()
	if mate.is_empty() or int(mate.pick) != 0:
		return ""
	var found: Array[Dictionary] = helpers().filter(func(q: Dictionary) -> bool: return int(q.id) == person_id)
	if found.is_empty():
		return ""
	var p: Dictionary = found[0]
	var b: Dictionary = t.by_uid(int(mate.uid))
	var skill: String = mate_skill()
	if int(p.get("work_pref", 0)) == 0:  # 놀던 사람은 빈 칸에 앉음
		t.book.seat_by_hand(p, int(b.uid))
		t.book.assign_jobs()
	mate.pick = person_id
	if skill != "":
		if not p.has("exp"):
			p.exp = {}
		p.exp[skill] = int((p.exp as Dictionary).get(skill, 0)) + r.mate_exp
	t.book.add_memory_text(p, "mate", "%s 보낸 낮" % BattleTypes.josa(mate_name(), "과", "와"), r.mate_mood, 2)
	return "%s %s 옆에서 거듭니다." % [BattleTypes.josa(String(p.name), "이", "가"), mate_name()]


func mate_name() -> String:
	for h: Dictionary in _terr().hunters:
		if String(h.id) == String(mate.get("id", "")):
			return String(h.name)
	return "동료"


## 이 건물이 오늘 빨라진 몫 (0 = 없음)
func speed_bonus(uid: int) -> float:
	return _rules().mate_speed if not mate.is_empty() and int(mate.pick) != 0 and int(mate.uid) == uid else 0.0


## 오늘 밤 재주가 전투마다 한 번 더 나가는 동료 id ("" = 없음)
func encore_id() -> String:
	return String(mate.id) if on() and not mate.is_empty() and int(mate.pick) != 0 else ""


# ── 말풍선 ──────────────────────────────────────────

## 사건에 낀 사람의 한마디 {key 지도 위 사람 열쇠, text}. 없으면 {}
func say() -> Dictionary:
	var out: Array[Dictionary] = []
	if bet_running():
		var a_leads: bool = float(bet.sa) >= float(bet.sb)
		out.append({"key": "p:%d" % int(bet.a), "text": ["벌써 지쳤어?", "봐, 내가 앞섰지."][rng.randi_range(0, 1)] if a_leads else "이제부터가 진짜야."})
		out.append({"key": "p:%d" % int(bet.b), "text": "이제부터가 진짜야." if a_leads else ["벌써 지쳤어?", "봐, 내가 앞섰지."][rng.randi_range(0, 1)]})
	if not mate.is_empty() and _terr().logistics.agents.has("h:" + String(mate.id)):
		var said: Array = mate_info().lines
		out.append({"key": "h:" + String(mate.id), "text": String(said[rng.randi_range(0, said.size() - 1)])})
	return out[rng.randi_range(0, out.size() - 1)] if not out.is_empty() else {}


# ── 저장 ────────────────────────────────────────────

func to_dict() -> Dictionary:
	return {"bet": bet.duplicate(), "bet_day": bet_day, "bread": bread.duplicate(true), "bread_done": bread_done, "bread_from": bread_from,
		"mate": mate.duplicate(), "mate_last": mate_last, "fought": fought.duplicate()}


func load_dict(d: Dictionary) -> void:
	bet = (d.get("bet", {}) as Dictionary).duplicate()
	for key: String in ["uid", "a", "b", "pick", "snack", "won"]:  # JSON은 정수를 실수로 돌려줌
		if bet.has(key):
			bet[key] = int(bet[key])
	bet_day = int(d.get("bet_day", -1))
	bread = (d.get("bread", {}) as Dictionary).duplicate(true)
	for key: String in ["who", "nights", "shown", "guard"]:
		if bread.has(key):
			bread[key] = int(bread[key])
	if bread.has("path"):
		bread.path = (bread.path as Array).map(func(c: Array) -> Array: return [int(c[0]), int(c[1])])
	bread_done = int(d.get("bread_done", 0))
	bread_from = int(d.get("bread_from", -1))
	mate = (d.get("mate", {}) as Dictionary).duplicate()
	for key: String in ["uid", "pick"]:
		if mate.has(key):
			mate[key] = int(mate[key])
	mate_last = String(d.get("mate_last", ""))
	fought.clear()
	for id: Variant in d.get("fought", []):
		fought.append(String(id))
