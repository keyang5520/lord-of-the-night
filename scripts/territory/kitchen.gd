class_name Kitchen
extends RefCounted
## 식당과 조리 (residents.md 7-3, C-024). TerritoryLogic이 들고 있다.
##
## - 재료 (곡식 · 생선 · 고기 · 과일 · 밀가루 · 훈제 고기)는 Logistics의 자원 (C-059: 위치 없음). 요리사가 자원에서 바로 씀.
##   생선 · 고기 1일 · 과일 3일이 지나면 상함 (새벽에 셈).
## - 음식은 인분 (한 사람 한 끼). 건물마다 dishes[uid] = {음식 id: 인분}. 식당이 조리한 것 · 빵집 빵 · 세바스의 빵 (창고) · 수상한 국.
## - 배고프면 알아서 (포만감 식사 기준 meal_line 아래, C-116): 좋아하는 음식(식당 요리 / 빵)이 있는 가장 가까운 곳 → 다른 음식 → 과일 → 날것 (C-059 6장).
##   좋아하는 것을 먹으면 기분 +3. 일하거나 산책하는 영지민은 Logistics가 걸어서 보내고, 그 밖의 깨어 있는 영지민은 feed_idle()이 그 자리에서 먹임.
## - 식당은 자리 수만큼만 앉음 (C-213, rules.guest_seats). 차면 문 앞에서 온 순서대로 기다림 (줄은 Logistics)

const INGREDIENTS: Array[String] = ["grain", "fish", "meat", "fruit", "flour", "smoked"]

var _t: WeakRef
## 보관 건물 uid (0 = 영주 집) → {음식 id: 인분}
var dishes: Dictionary = {}
## 상함 장부: "s:<res>" → [[들어온 날, 수], …] (오래된 것부터)
var lots: Dictionary = {}
## 오늘 (새벽에 비움)
var eaten: int = 0
var raw_eaten: int = 0
var sick_today: int = 0
var missed: int = 0
var made: Dictionary = {}
var _missed_ids: Dictionary = {}
var warned_day: int = -1
## 만든 적 있는 음식 (할 일 「음식 2가지 이상 만들기」)
var made_ever: Dictionary = {}
## 처음 날생선 · 날고기를 먹었을 때 세바스 한 줄 (한 번)
var told_raw: bool = false
## feed_idle로 앉아 먹는 사람이 차지한 자리: [{uid, until (절대 분)}] (저장 안 함, C-213)
var _sits: Array[Dictionary] = []


func _init(territory: TerritoryLogic) -> void:
	_t = weakref(territory)


func _terr() -> TerritoryLogic:
	return _t.get_ref()


func _rules() -> TerritoryRules:
	return _terr().rules


# ── 음식 ──────────────────────────────────────────────

## 음식 정보 {name, satiety, mood, mood_text} (레시피 또는 세바스의 빵 · 수상한 국)
func dish(id: String) -> Dictionary:
	for rec: Dictionary in _rules().recipes:
		if rec.id == id:
			return rec
	return _rules().special_dishes.get(id, {"name": id, "satiety": 20, "mood": 0})


func dish_name(id: String) -> String:
	return String(dish(id).get("name", id))


func total() -> int:
	var n: int = 0
	for uid: int in dishes:
		n += store_total(uid)
	return n


## 한쪽 음식 합계 (자원 바 펼침 목록, C-059): "bread" 빵집 · "canteen" 식당 · "" 그 밖 (영주 집 세바스의 빵 등)
func total_kind(kind: String) -> int:
	var n: int = 0
	for uid: int in dishes:
		if kind_of(uid) == kind:
			n += store_total(uid)
	return n


func store_total(uid: int) -> int:
	var n: int = 0
	for id: String in dishes.get(uid, {}):
		n += int(dishes[uid][id])
	return n


func add_dish(uid: int, id: String, n: int) -> void:
	if n <= 0:
		return
	if not dishes.has(uid):
		dishes[uid] = {}
	dishes[uid][id] = int((dishes[uid] as Dictionary).get(id, 0)) + n


func _take_dish(uid: int, id: String, n: int = 1) -> void:
	dishes[uid][id] = int(dishes[uid][id]) - n
	if int(dishes[uid][id]) <= 0:
		(dishes[uid] as Dictionary).erase(id)
	if (dishes[uid] as Dictionary).is_empty():
		dishes.erase(uid)


## 빵집에 있는 빵을 싼 것부터 n개 뺌 (상점에 팔기, C-186). 실제로 뺀 수
func take_bread(n: int) -> int:
	var taken: int = 0
	while taken < n:
		var best_uid: int = 0
		var best_id: String = ""
		for uid: int in dishes:
			if kind_of(uid) != "bread":
				continue
			for id: String in dishes[uid]:
				if best_id == "" or int(dish(id).get("satiety", 0)) < int(dish(best_id).get("satiety", 0)):
					best_uid = uid
					best_id = id
		if best_id == "":
			break
		_take_dish(best_uid, best_id)
		taken += 1
	return taken


## 보상 · 사건으로 들어오는 음식이 놓이는 곳: 식당 → 창고 → 영주 집
func dish_home() -> int:
	var t: TerritoryLogic = _terr()
	for b in t.buildings:
		if b.id == "canteen" and b.days_left == 0:
			return int(b.uid)
	for b in t.buildings:
		if b.id == "storehouse" and b.days_left == 0:
			return int(b.uid)
	return Logistics.CASTLE


## 가장 싼 음식부터 n인분 빼기 (포로 · 동료 · 사건). 실제로 뺀 수
func take_cheapest(n: int) -> int:
	var taken: int = 0
	while taken < n:
		var best_uid: int = -1
		var best_id: String = ""
		var best_sat: int = 9999
		for uid: int in dishes:
			for id: String in dishes[uid]:
				var s: int = int(dish(id).get("satiety", 0))
				if s < best_sat:
					best_sat = s
					best_uid = uid
					best_id = id
		if best_uid < 0 and best_id == "":
			break
		_take_dish(best_uid, best_id)
		taken += 1
	return taken


## 이 보관 건물의 음식 중 포만감이 가장 큰 것
func _best_dish(uid: int) -> String:
	var best: String = ""
	for id: String in dishes.get(uid, {}):
		if best == "" or int(dish(id).satiety) > int(dish(best).satiety):
			best = id
	return best


## 음식 한 줄 ("귀리죽 12 · 구운 생선 4"). 없으면 "없음"
func dishes_text(uid: int = -1) -> String:
	var sum: Dictionary = {}
	for u: int in dishes:
		if uid >= 0 and u != uid:
			continue
		for id: String in dishes[u]:
			sum[id] = int(sum.get(id, 0)) + int(dishes[u][id])
	var parts: Array[String] = []
	for id: String in sum:
		parts.append("%s %d" % [dish_name(id), int(sum[id])])
	return " · ".join(parts) if not parts.is_empty() else "없음"


# ── 먹기 ──────────────────────────────────────────────

## 이 건물 음식이 어느 쪽인가: "bread" 빵집 · "canteen" 식당 · "" 그 밖 (창고 · 영주 집의 세바스의 빵)
func kind_of(uid: int) -> String:
	match String(_terr().by_uid(uid).get("id", "")):
		"bakery":
			return "bread"
		"canteen":
			return "canteen"
	return ""


## 먹을 곳 (C-059 6장: 좋아하는 음식이 있는 가장 가까운 곳 → 다른 음식 중 가까운 곳 → 과일 → 날것).
## {kind: "dish" · "raw", res, uid, pos}. 없으면 {}
func best_source(from: Vector2i, p: Dictionary = {}) -> Dictionary:
	var lg: Logistics = _terr().logistics
	var fav: String = String(p.get("favorite", ""))
	var best: Dictionary = {}
	var best_d: float = INF
	for pass_fav: bool in [true, false]:
		for uid: int in dishes:
			if store_total(uid) <= 0 or (pass_fav and (fav == "" or kind_of(uid) != fav)):
				continue
			var d: float = Vector2(lg.door(uid)).distance_to(from) + lg.crowd_distance(uid)  # 붐비면 다른 식당으로 (C-213)
			if d < best_d:
				best_d = d
				best = {"kind": "dish", "uid": uid, "pos": lg.door(uid)}
		if not best.is_empty():
			return best
	var order: Array[String] = ["fruit"]
	for res: String in _rules().raw_order:
		order.append(res)
	for res: String in order:
		if lg.stock(res) > 0:
			return {"kind": "raw", "res": res, "uid": Logistics.CASTLE, "pos": lg.door(Logistics.CASTLE)}
	return {}


## p가 src에서 한 끼 먹음 (src = best_source). 그 사이 없어졌으면 false
func eat(p: Dictionary, src: Dictionary) -> bool:
	var t: TerritoryLogic = _terr()
	var r: TerritoryRules = _rules()
	var adult: bool = p.has("memories")
	if src.get("kind", "") == "dish":
		var uid: int = int(src.uid)
		var id: String = _best_dish(uid)
		if id == "":
			return false
		_take_dish(uid, id)
		var info: Dictionary = dish(id)
		p.satiety = mini(int(p.satiety) + int(info.satiety), 100)
		eaten += 1
		if adult:
			if Foremen.special(t, t.by_uid(uid), "cook"):  # 마르타 감독 식당: 먹은 영지민 기분 +3 (C-052)
				t.book.add_memory_text(p, "marta_meal", "마르타의 손맛", r.supervise_meal_mood, 1)
			if int(info.get("mood", 0)) != 0:
				t.book.add_memory_text(p, "dish:" + id, String(info.get("mood_text", info.name)), int(info.mood), 1)
			var fav: String = String(p.get("favorite", ""))
			if fav != "" and kind_of(uid) == fav:  # 좋아하는 음식 (C-059 6장)
				t.book.add_memory_text(p, "favorite", "좋아하는 빵을 먹었다" if fav == "bread" else "좋아하는 요리를 먹었다", r.favorite_food_mood, 1)
			_monotony(p, id)
		return true
	var res: String = String(src.get("res", ""))
	if t.logistics.stock(res) <= 0:
		return false
	t.logistics.remove(res, 1)
	var raw: Dictionary = r.raw_food.get(res, {"satiety": 5})
	p.satiety = mini(int(p.satiety) + int(raw.satiety), 100)
	if res != "fruit":
		raw_eaten += 1
	if adult:
		if raw.has("memory"):
			t.book.add_memory_text(p, String(raw.memory), "생곡식을 씹음", -3, 1)
		if float(raw.get("sick", 0.0)) > 0.0 and t.rng.randf() < float(raw.sick):
			p.sick_until = t.day * 10000 + t.minute + roundi(r.sick_minutes)
			p.fatigue = mini(int(p.fatigue) + r.sick_fatigue, 100)
			t.book.add_memory_text(p, "sick", "배탈", -5, 1)
			sick_today += 1
		if res in ["fish", "meat"] and not told_raw:
			told_raw = true
			t.day_report.append("세바스: 인간은 날생선을 먹으면 고장 납니다. 굽는 사람이 필요합니다. (식당을 짓고 요리사를)")
	return true


## 같은 음식 N번 연속 → 「또 ○○이야」
func _monotony(p: Dictionary, id: String) -> void:
	var r: TerritoryRules = _rules()
	var last: Array = p.get("last_meals", [])
	last.append(id)
	while last.size() > r.monotony_meals:
		last.pop_front()
	p.last_meals = last
	if last.size() >= r.monotony_meals and last.all(func(x: String) -> bool: return x == id):
		var name: String = dish_name(id)
		_terr().book.add_memory_text(p, "monotony", "또 %s%s" % [name, "이야" if _has_batchim(name) else "야"], r.monotony_mood, 1)


static func _has_batchim(word: String) -> bool:
	if word.is_empty():
		return false
	var c: int = word.unicode_at(word.length() - 1)
	return c >= 0xAC00 and c <= 0xD7A3 and (c - 0xAC00) % 28 != 0


## 먹을 게 없어 끼니를 거름 (사람마다 하루 한 번 셈)
func missed_meal(p: Dictionary) -> void:
	var key: String = "%s" % p.get("id", "")
	if not _missed_ids.has(key):
		_missed_ids[key] = true
		missed += 1


func _now() -> int:
	return _terr().day * 1440 + _terr().minute


## feed_idle로 앉아 있는 사람 수 (Logistics.guests_seated가 더함)
func sitting(uid: int) -> int:
	return _sits.filter(func(s: Dictionary) -> bool: return int(s.uid) == uid and int(s.until) > _now()).size()


## 지도에 안 나와 있는 깨어 있는 영지민: 배고프면 그 자리에서 먹음 (걷기 없음). 식당 자리가 차 있으면 다음에 (C-213)
func feed_idle() -> void:
	var t: TerritoryLogic = _terr()
	var r: TerritoryRules = _rules()
	var everyone: Array[Dictionary] = []
	for p in t.book.people:
		var walker: Dictionary = t.logistics.agents.get("p:%d" % p.id, {})
		if not walker.is_empty() or not t.book.awake(p):  # 산책하는 사람은 걸어가서 줄을 섬 (C-213)
			continue
		everyone.append(p)
	_sits = _sits.filter(func(s: Dictionary) -> bool: return int(s.until) > _now())
	for p in everyone:
		if int(p.satiety) >= t.meal_line:  # 식사 기준 = 영주 지침 (C-116)
			continue
		var from: Vector2i = t.logistics.door(int(p.get("home", 0))) if int(p.get("home", 0)) != 0 else t.logistics.door(Logistics.CASTLE)
		var src: Dictionary = best_source(from, p)
		if not src.is_empty() and src.kind == "dish" and not t.logistics.has_free_seat(int(src.uid)):
			continue
		if src.is_empty() or not eat(p, src):
			if p.has("memories"):
				missed_meal(p)
		elif src.kind == "dish" and t.guest_seats_of(t.by_uid(int(src.uid))) > 0:
			_sits.append({"uid": int(src.uid), "until": _now() + r.eat_minutes})


## 먹을 것이 모자란 까닭 (경고 · 배고픔 표정, C-307): "" 넉넉함 · "food" 재료까지 다 만들어도 하루치가 안 됨 · "cook" 재료는 있는데 만들 식당 · 요리사가 모자람
func shortage() -> String:
	var t: TerritoryLogic = _terr()
	if t.book.people.is_empty():
		return ""
	var ready: int = t.edible()
	var need: int = t.food_need()
	if ready >= need:
		return ""
	if ready + makeable() < need:
		return "food"
	return "cook" if ready <= 0 or _kitchens().is_empty() else ""


func short() -> bool:
	return shortage() != ""


## 다 지은 식당 · 빵집
func _kitchens() -> Array[Dictionary]:
	return _terr().buildings.filter(func(b: Dictionary) -> bool: return is_kitchen(b) and int(b.get("days_left", 0)) == 0)


## 지금 재료를 다 쓰면 더 만들 수 있는 인분 (C-307, 어림). 식당 · 빵집이 없으면 1레벨 식당 메뉴로 셈.
## 과일은 그냥도 먹으니 (edible에 이미 셈) 여기서는 안 씀. 재료 하나에 인분이 많은 메뉴부터
func makeable() -> int:
	var have: Dictionary = {}
	for res: String in INGREDIENTS:
		if res != "fruit":
			have[res] = _terr().logistics.stock(res)
	var level_of: Dictionary = {}
	for b: Dictionary in _kitchens():
		level_of[b.id] = maxi(int(level_of.get(b.id, 0)), int(b.get("level", 1)))
	if level_of.is_empty():
		level_of["canteen"] = 1
	var recs: Array[Dictionary] = _rules().recipes.filter(func(rec: Dictionary) -> bool:
		return int(rec.level) <= int(level_of.get(String(rec.get("kitchen", "canteen")), 0)) and not (rec.input as Dictionary).has("fruit"))
	var per_input := func(rec: Dictionary) -> float:
		var used: int = 0
		for res: String in rec.input:
			used += int(rec.input[res])
		return float(rec.out) / maxi(used, 1)
	recs.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return per_input.call(x) > per_input.call(y))
	var out: int = 0
	for rec: Dictionary in recs:
		var times: int = 9999
		for res: String in rec.input:
			times = mini(times, int(have.get(res, 0)) / int(rec.input[res]))
		for res: String in rec.input:
			have[res] = int(have[res]) - times * int(rec.input[res])
		out += times * int(rec.out)
	return out


# ── 조리 (식당 주인) ───────────────────────────────────

## 메뉴를 만드는 건물인가: 식당 · 빵집 (C-130, 같은 조리 고리 · 목표량)
static func is_kitchen(b: Dictionary) -> bool:
	return not b.is_empty() and String(b.get("id", "")) in ["canteen", "bakery"]


## 이 건물의 음식 보관 상한 (60 / 120 / 200인분, 건물 레벨)
func cap(b: Dictionary) -> int:
	return TerritoryLogic.building_data(b.id).storage_cap("dish", int(b.get("level", 1)))


## 목표 단추 (C-307): b.target에 숫자 대신 이 말이 들어 있으면 사람 수 · 보관 상한을 따라 움직임
const TARGET_MODES: Dictionary = {"day1": "1일치", "day2": "2일치", "max": "최대"}


## 목표 n인분 (C-130): 이 건물 음식이 n보다 적으면 만듦. 보관 상한을 넘지 않음 (업그레이드하면 상한만 오름)
func target(b: Dictionary) -> int:
	var r: TerritoryRules = _rules()
	match target_mode(b):
		"day1":
			return clampi(day_dishes(), r.dish_target_min, cap(b))
		"day2":
			return clampi(day_dishes() * 2, r.dish_target_min, cap(b))
		"max":
			return cap(b)
	return clampi(int(b.get("target", 0)), 0, cap(b))


## 하루치 (C-307): 사람 수 × dish_day_per_person
func day_dishes() -> int:
	return ceili(_terr().book.people.size() * _rules().dish_day_per_person)


## 지금 눌려 있는 목표 단추 ("" = 숫자를 직접 정함)
func target_mode(b: Dictionary) -> String:
	var now: Variant = b.get("target", _rules().dish_target_default)
	return String(now) if now is String and TARGET_MODES.has(now) else ""


func set_target(b: Dictionary, n: int) -> void:
	b["target"] = clampi(n, 0, cap(b))


func set_target_mode(b: Dictionary, mode: String) -> void:
	b["target"] = mode


## 메뉴가 켜져 있나 (처음엔 다 켜짐, 끈 메뉴 id만 b.menu_off에)
static func menu_on(b: Dictionary, id: String) -> bool:
	return not (b.get("menu_off", []) as Array).has(id)


func toggle_menu(b: Dictionary, id: String) -> void:
	var off: Array = b.get("menu_off", [])
	if off.has(id):
		off.erase(id)
	else:
		off.append(id)
	b["menu_off"] = off


## 이 건물 메뉴 전체 (레벨과 상관없이, 표 순서)
func menu(b: Dictionary) -> Array[Dictionary]:
	var list: Array[Dictionary] = []
	for rec: Dictionary in _rules().recipes:
		if String(rec.get("kitchen", "canteen")) == String(b.id):
			list.append(rec)
	return list


## 재료가 자원에 있나 (C-059: 요리사가 자원에서 바로 씀)
func _can_make(_b: Dictionary, rec: Dictionary) -> bool:
	var lg: Logistics = _terr().logistics
	for res: String in rec.input:
		if lg.stock(res) < int(rec.input[res]):
			return false
	return true


func use_inputs(rec: Dictionary) -> void:
	for res: String in rec.input:
		_terr().logistics.remove(res, int(rec.input[res]))


## 이 건물 레벨에서 만들 수 있는 메뉴 (재료 · 켜기와 상관없이)
func unlocked(b: Dictionary) -> Array[Dictionary]:
	return menu(b).filter(func(rec: Dictionary) -> bool: return int(rec.level) <= int(b.get("level", 1)))


## 지금 만들 것 (C-130): 켜진 메뉴 중 재료가 있는 것 → ① 상하기 직전 재료를 쓰는 것 먼저 → ② 포만감 큰 것 (같으면 기분 큰 것)
## → ③ 한 메뉴가 이 건물 음식의 절반을 넘으면 다음 것. 이 건물 음식이 목표에 닿았거나 만들 게 없으면 {}
func choose_recipe(b: Dictionary) -> Dictionary:
	var here: int = store_total(int(b.uid))
	if here >= target(b):
		return {}
	var cands: Array[Dictionary] = unlocked(b).filter(func(rec: Dictionary) -> bool: return menu_on(b, String(rec.id)) and _can_make(b, rec))
	if cands.is_empty():
		return {}
	cands.sort_custom(func(x: Dictionary, y: Dictionary) -> bool:
		if int(x.satiety) != int(y.satiety):
			return int(x.satiety) > int(y.satiety)
		return int(x.get("mood", 0)) > int(y.get("mood", 0)))
	var urgent: Array[Dictionary] = cands.filter(func(rec: Dictionary) -> bool:
		return (rec.input as Dictionary).keys().any(func(res: String) -> bool: return perishable_outside(res) > 0))
	if not urgent.is_empty():
		cands = urgent
	for rec in cands:
		if here == 0 or int((dishes.get(int(b.uid), {}) as Dictionary).get(rec.id, 0)) * 2 <= here:
			return rec
	return cands[0]


## 조리 하나가 끝남: 음식 → 이 건물 (식당만: 요리 ★3 · 마르타 「손이 큼」은 가끔 1인분 더)
func finish_cooking(b: Dictionary, cook: Dictionary) -> void:
	var t: TerritoryLogic = _terr()
	var id: String = String(b.cooking.dish)
	var out: int = int(dish(id).get("out", 1))
	var big: bool = b.id == "canteen" and (int((cook.get("skills", {}) as Dictionary).get("cook", 0)) >= 3 or String(b.get("assigned", "")) == "cook")
	if big and t.rng.randf() < _rules().big_hand_chance:
		out += 1
	add_dish(int(b.uid), id, mini(out, maxi(cap(b) - store_total(int(b.uid)), 0)))  # 보관 상한 넘게는 안 쌓임
	made[id] = int(made.get(id, 0)) + out
	made_ever[id] = true
	if b.id == "canteen":
		t.unlocks.note("first_cook")  # 식당 첫 요리 → 식재료 건물이 열림 (C-148)


## 모자란 재료 이름 「고기 · 곡식」 (다 있으면 "")
func lacking(rec: Dictionary) -> String:
	var lack: Array[String] = []
	for res: String in rec.input:
		if _terr().logistics.stock(res) < int(rec.input[res]):
			lack.append(String(_rules().ingredient_names.get(res, res)))
	return " · ".join(lack)


## 상태 한 줄 (건물 창 · 툴팁): 「지금 만드는 중: 고기 구이 (12분 남음)」 · 「목표에 닿아 쉼」 · 「재료가 없어 쉼」 · 「목표 0 — 정해야 일합니다」
func status_line(b: Dictionary) -> String:
	var cooking: Dictionary = b.get("cooking", {})
	if not cooking.is_empty():
		return "지금 만드는 중: %s (%d분 남음)" % [dish_name(String(cooking.dish)), ceili(float(cooking.left))]
	if target(b) == 0:
		return "목표 0 — 정해야 일합니다"
	if store_total(int(b.uid)) >= target(b):
		return "목표에 닿아 쉼"
	if unlocked(b).filter(func(rec: Dictionary) -> bool: return menu_on(b, String(rec.id))).is_empty():
		return "켜진 메뉴가 없어 쉼"
	if choose_recipe(b).is_empty():
		return "재료가 없어 쉼"
	return "만들 준비 중"


## 지도 위 건물 머리 (C-130): 「22/30」 · 목표에 닿으면 「✓」 · 목표 0이면 「0」. 식당 · 빵집이 아니거나 짓는 중이면 ""
func badge(b: Dictionary) -> String:
	if not is_kitchen(b) or int(b.get("days_left", 0)) > 0:
		return ""
	var goal: int = target(b)
	if goal == 0:
		return "0"
	var here: int = store_total(int(b.uid))
	return "✓" if here >= goal else "%d/%d" % [here, goal]


# ── 상함 (새벽) ────────────────────────────────────────

## 상하는 재료가 있나 (요리사가 그 재료를 쓰는 요리 먼저)
func perishable_outside(res: String) -> int:
	return _terr().logistics.stock(res) if _rules().spoil_days.has(res) else 0


## 장부를 지금 양에 맞춤: 늘었으면 어제 들어온 것, 줄었으면 오래된 것부터 씀
func _reconcile(key: String, now: int) -> void:
	var list: Array = lots.get(key, [])
	var sum: int = 0
	for lot: Array in list:
		sum += int(lot[1])
	if now > sum:
		list.append([_terr().day - 1, now - sum])
	var over: int = sum - now
	while over > 0 and not list.is_empty():
		var take: int = mini(over, int(list[0][1]))
		list[0][1] = int(list[0][1]) - take
		over -= take
		if int(list[0][1]) <= 0:
			list.pop_front()
	if list.is_empty():
		lots.erase(key)
	else:
		lots[key] = list


## 오래된 것을 꺼냄 (상함). 상한 수
func _spoil(key: String, days: int) -> int:
	var list: Array = lots.get(key, [])
	var n: int = 0
	while not list.is_empty() and _terr().day - int(list[0][0]) > days:
		n += int(list[0][1])
		list.pop_front()
	if list.is_empty():
		lots.erase(key)
	return n


## 새벽: 생선 · 고기 · 과일이 날이 지나면 상함. 보고 문장
func spoil_check() -> Array[String]:
	var lg: Logistics = _terr().logistics
	var gone: Dictionary = {}
	var seen: Dictionary = {}
	for res: String in _rules().spoil_days:
		var days: int = int(_rules().spoil_days[res])
		var key: String = "s:" + res
		seen[key] = true
		_reconcile(key, lg.stock(res))
		var n: int = mini(_spoil(key, days), lg.stock(res))
		if n > 0:
			lg.remove(res, n)
			gone[res] = n
	for key: String in lots.keys():
		if not seen.has(key):
			lots.erase(key)
	var lines: Array[String] = []
	for res: String in gone:
		lines.append("%s %d개가 상했습니다. 요리사가 먼저 쓰게 식당을 돌리세요." % [_rules().ingredient_names.get(res, res), int(gone[res])])
	return lines


# ── 하루 · 저장 ────────────────────────────────────────

func start_day() -> void:
	eaten = 0
	raw_eaten = 0
	sick_today = 0
	missed = 0
	made.clear()
	_missed_ids.clear()


## 하루 보고 한 줄
func day_line() -> String:
	var parts: Array[String] = ["음식 −%d인분" % eaten]
	if raw_eaten > 0:
		parts.append("날것 %d번%s" % [raw_eaten, " (배탈 %d명)" % sick_today if sick_today > 0 else ""])
	if not made.is_empty():
		var cooked: Array[String] = []
		for id: String in made:
			cooked.append("%s %d" % [dish_name(id), int(made[id])])
		parts.append("조리 " + " · ".join(cooked))
	if missed > 0:
		return "먹을 것이 모자랍니다! %d명이 끼니를 걸렀습니다. (%s, 남은 음식 %d인분)" % [missed, ", ".join(parts), total()]
	return "%s (남은 음식 %d인분)" % [", ".join(parts), total()]


func to_dict() -> Dictionary:
	var d: Dictionary = {}
	for uid: int in dishes:
		d[str(uid)] = (dishes[uid] as Dictionary).duplicate()
	return {"dishes": d, "lots": lots.duplicate(true), "made_ever": made_ever.keys(), "told_raw": told_raw, "sits": _sits.duplicate(true),
		"today": {"eaten": eaten, "raw_eaten": raw_eaten, "sick_today": sick_today, "missed": missed, "made": made.duplicate(), "missed_ids": _missed_ids.keys()}}


func load_dict(d: Dictionary) -> void:
	dishes.clear()
	for key: String in d.get("dishes", {}):
		var inner: Dictionary = {}
		for id: String in d.dishes[key]:
			var now: String = "bread" if id == "bakery_bread" else id  # C-130 전 저장: 빵집 빵 = 빵 레시피
			inner[now] = int(inner.get(now, 0)) + int(d.dishes[key][id])
		dishes[int(key)] = inner
	lots.clear()
	for key: String in d.get("lots", {}):
		var list: Array = []
		for lot: Array in d.lots[key]:
			list.append([int(lot[0]), int(lot[1])])
		lots[key] = list
	made_ever.clear()
	for id: String in d.get("made_ever", []):
		made_ever[id] = true
	told_raw = bool(d.get("told_raw", false))
	var today: Dictionary = d.get("today", {})  # 그날의 식사 집계 (새벽 보고에 씀). 없으면 0부터
	eaten = int(today.get("eaten", 0))
	raw_eaten = int(today.get("raw_eaten", 0))
	sick_today = int(today.get("sick_today", 0))
	missed = int(today.get("missed", 0))
	made.clear()
	for id: String in today.get("made", {}):
		made[id] = int(today.made[id])
	_missed_ids.clear()
	for id: Variant in today.get("missed_ids", []):
		_missed_ids[String(id)] = true
	_sits.clear()  # 식당에 앉은 것으로 치는 자리 (C-242)
	for s: Dictionary in d.get("sits", []):
		_sits.append({"uid": int(s.uid), "until": int(s.until)})
