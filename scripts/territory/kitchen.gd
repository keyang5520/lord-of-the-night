class_name Kitchen
extends RefCounted
## 식당과 조리 (residents.md 7-3, C-024). TerritoryLogic이 들고 있다.
##
## - 재료 (곡식 · 생선 · 고기 · 과일 · 밀가루 · 훈제 고기)는 Logistics의 보관 칸 (식재창고 · 창고) · 땅 더미에.
##   식재창고 밖에서는 상함 (생선 · 고기 1일 · 과일 3일, 새벽에 셈).
## - 음식은 인분 (한 사람 한 끼). 보관 건물마다 dishes[uid] = {음식 id: 인분}. 식당이 조리한 것 · 세바스의 빵 (창고) · 수상한 국.
## - 배고프면 알아서 (포만감 eat_below 아래): 음식 → 과일 → 날것 순서로 가까운 곳에서 먹음. 일하는 영지민은 Logistics가 걸어서 보내고,
##   그 밖의 깨어 있는 영지민 · 아이는 feed_idle()이 그 자리에서 먹임.

const INGREDIENTS: Array[String] = ["grain", "fish", "meat", "fruit", "flour", "smoked"]

var _t: WeakRef
## 보관 건물 uid (0 = 영주 집) → {음식 id: 인분}
var dishes: Dictionary = {}
## 상함 장부: "s:<uid>:<res>" · "p:<더미 id>" → [[들어온 날, 수], …] (오래된 것부터)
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


func _init(territory: TerritoryLogic) -> void:
	_t = weakref(territory)


func _terr() -> TerritoryLogic:
	return _t.get_ref()


func _rules() -> TerritoryRules:
	return _terr().rules


static func is_ingredient(res: String) -> bool:
	return INGREDIENTS.has(res)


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
	dishes[uid][id] = int(dishes[uid].get(id, 0)) + n


func _take_dish(uid: int, id: String, n: int = 1) -> void:
	dishes[uid][id] = int(dishes[uid][id]) - n
	if int(dishes[uid][id]) <= 0:
		dishes[uid].erase(id)
	if (dishes[uid] as Dictionary).is_empty():
		dishes.erase(uid)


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


## 재료 한 줄 ("곡식 10 · 생선 3")
func ingredients_text() -> String:
	var parts: Array[String] = []
	for res: String in INGREDIENTS:
		var n: int = _terr().logistics.stock(res) + _terr().logistics.piled(res)
		if n > 0:
			parts.append("%s %d" % [_rules().ingredient_names.get(res, res), n])
	return " · ".join(parts) if not parts.is_empty() else "재료 없음"


# ── 먹기 ──────────────────────────────────────────────

## 먹을 곳 (음식 → 과일 → 날것, 가까운 곳부터). {kind: "dish" · "raw", res, uid (-1 = 더미), pile, pos}. 없으면 {}
func best_source(from: Vector2i) -> Dictionary:
	var lg: Logistics = _terr().logistics
	var best: Dictionary = {}
	var best_d: float = INF
	for uid: int in dishes:
		if store_total(uid) <= 0:
			continue
		var d: float = Vector2(lg.door(uid)).distance_to(from)
		if d < best_d:
			best_d = d
			best = {"kind": "dish", "uid": uid, "pos": lg.door(uid)}
	if not best.is_empty():
		return best
	var order: Array[String] = ["fruit"]
	for res: String in _rules().raw_order:
		order.append(res)
	for res: String in order:
		best_d = INF
		for uid: int in lg.stores:
			if lg.store_amount(uid, res) <= 0:
				continue
			var d: float = Vector2(lg.door(uid)).distance_to(from)
			if d < best_d:
				best_d = d
				best = {"kind": "raw", "res": res, "uid": uid, "pos": lg.door(uid)}
		for p: Dictionary in lg.piles:
			if p.res != res or int(p.n) - lg._pile_reserved(p) <= 0:
				continue
			var d: float = Vector2(p.pos).distance_to(from)
			if d < best_d:
				best_d = d
				best = {"kind": "raw", "res": res, "uid": -1, "pile": int(p.id), "pos": lg.nearest_walkable(p.pos)}
		if not best.is_empty():
			return best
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
			if t.special(t.by_uid(uid), "cook"):  # 마르타 감독 식당: 먹은 영지민 기분 +3 (C-052)
				t.book.add_memory_text(p, "marta_meal", "마르타의 손맛", r.supervise_meal_mood, 1)
			if int(info.get("mood", 0)) != 0:
				t.book.add_memory_text(p, "dish:" + id, String(info.get("mood_text", info.name)), int(info.mood), 1)
			_monotony(p, id)
		return true
	var res: String = String(src.get("res", ""))
	if int(src.get("uid", -1)) >= 0:
		if t.logistics.store_amount(int(src.uid), res) <= 0:
			return false
		t.logistics._put(int(src.uid), res, -1)
	else:
		var pile: Dictionary = t.logistics._pile_by_id(int(src.get("pile", -1)))
		if pile.is_empty() or int(pile.n) <= 0:
			return false
		pile.n = int(pile.n) - 1
		if int(pile.n) <= 0:
			t.logistics.piles.erase(pile)
	var raw: Dictionary = r.raw_food.get(res, {"satiety": 5})
	p.satiety = mini(int(p.satiety) + int(raw.satiety), 100)
	if res != "fruit":
		raw_eaten += 1
	if adult:
		if raw.has("memory"):
			t.book.add_memory_text(p, String(raw.memory), "생곡식을 씹음", -3, 1)
		if float(raw.get("sick", 0.0)) > 0.0 and t.rng.randf() < float(raw.sick):
			p.sick_until = t.day * 10000 + t.minute + roundi(r.sick_minutes * (r.herb_sick_mult if t.herb_staffed() else 1.0))  # 약초방 (C-044)
			p.fatigue = mini(int(p.fatigue) + r.sick_fatigue, 100)
			t.book.add_memory_text(p, "sick", "배탈", -5, 1)
			sick_today += 1
		if res in ["fish", "meat"] and not told_raw:
			told_raw = true
			t._day_report.append("세바스: 인간은 날생선을 먹으면 고장 납니다. 굽는 사람이 필요합니다. (식당을 짓고 요리사를)")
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


## 지도에서 일하지 않는 깨어 있는 영지민 · 아이: 배고프면 그 자리에서 먹음 (걷기 없음)
func feed_idle() -> void:
	var t: TerritoryLogic = _terr()
	var r: TerritoryRules = _rules()
	var everyone: Array[Dictionary] = []
	for p in t.book.people:
		if t.logistics.agents.has("p:%d" % p.id) or not t.book.awake(p):
			continue
		everyone.append(p)
	everyone.append_array(t.book.children)
	for p in everyone:
		if int(p.satiety) >= r.eat_below:
			continue
		var from: Vector2i = t.logistics.door(int(p.get("home", 0))) if int(p.get("home", 0)) != 0 else t.logistics.door(Logistics.CASTLE)
		var src: Dictionary = best_source(from)
		if src.is_empty() or not eat(p, src):
			if p.has("memories"):
				missed_meal(p)


## 음식 + 과일이 사람 수보다 적은가 (경고 · 배고픔 표정)
func short() -> bool:
	var t: TerritoryLogic = _terr()
	var people: int = t.book.people.size() + t.book.children.size()
	var fruit: int = t.logistics.stock("fruit") + t.logistics.piled("fruit")
	return people > 0 and total() + fruit < ceili(people * _rules().food_warn_per_person)


# ── 조리 (식당 주인) ───────────────────────────────────

## 요리사가 쉬는 기준: (어른 + 아이) × 1.5인분
func cook_target() -> int:
	var t: TerritoryLogic = _terr()
	return ceili((t.book.people.size() + t.book.children.size()) * _rules().cook_target_per_person)


func _can_make(b: Dictionary, rec: Dictionary) -> bool:
	var t: TerritoryLogic = _terr()
	for res: String in rec.input:
		if int(b.get("input", {}).get(res, 0)) + t.available(res) < int(rec.input[res]):
			return false
	return true


func has_inputs(b: Dictionary, rec: Dictionary) -> bool:
	for res: String in rec.input:
		if int(b.get("input", {}).get(res, 0)) < int(rec.input[res]):
			return false
	return true


func use_inputs(b: Dictionary, rec: Dictionary) -> void:
	for res: String in rec.input:
		b.input[res] = int(b.input[res]) - int(rec.input[res])
		if int(b.input[res]) <= 0:
			b.input.erase(res)


## 이 식당 레벨에서 만들 수 있는 레시피 (재료와 상관없이)
func unlocked(b: Dictionary) -> Array[Dictionary]:
	var list: Array[Dictionary] = []
	for rec: Dictionary in _rules().recipes:
		if String(rec.get("kitchen", "canteen")) == String(b.id) and int(rec.level) <= int(b.get("level", 1)):
			list.append(rec)
	return list


## 지금 만들 것: 만들 수 있는 것 중 포만감이 가장 큰 것 (상하기 직전 재료를 쓰는 것 먼저 · 한 음식이 절반을 넘으면 다음 것). 쉴 때 {}
func choose_recipe(b: Dictionary) -> Dictionary:
	var here: int = store_total(int(b.uid))
	var cap: int = TerritoryLogic.building_data(b.id).storage_cap("dish", int(b.get("level", 1)))
	if here >= cap or total() >= cook_target():
		return {}
	var cands: Array[Dictionary] = unlocked(b).filter(func(rec: Dictionary) -> bool: return _can_make(b, rec))
	if cands.is_empty():
		return {}
	cands.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return int(x.satiety) > int(y.satiety))
	var urgent: Array[Dictionary] = cands.filter(func(rec: Dictionary) -> bool:
		return (rec.input as Dictionary).keys().any(func(res: String) -> bool: return perishable_outside(res) > 0))
	if not urgent.is_empty():
		cands = urgent
	for rec in cands:
		if here == 0 or int(dishes.get(int(b.uid), {}).get(rec.id, 0)) * 2 <= here:
			return rec
	return cands[0]


## 조리 하나가 끝남: 음식 → 이 식당 (요리 ★3 · 마르타는 가끔 1인분 더)
func finish_cooking(b: Dictionary, cook: Dictionary) -> void:
	var t: TerritoryLogic = _terr()
	var id: String = String(b.cooking.dish)
	var out: int = int(dish(id).get("out", 1))
	var big: bool = int(cook.get("skills", {}).get("cook", 0)) >= 3 or String(b.get("assigned", "")) == "cook"
	if big and t.rng.randf() < _rules().big_hand_chance:
		out += 1
	add_dish(int(b.uid), id, out)
	made[id] = int(made.get(id, 0)) + out
	made_ever[id] = true


## 식당 창 줄들
func canteen_lines(b: Dictionary) -> Array[String]:
	var lines: Array[String] = []
	var cap: int = TerritoryLogic.building_data(b.id).storage_cap("dish", int(b.get("level", 1)))
	lines.append("음식 %d / %d인분: %s" % [store_total(int(b.uid)), cap, dishes_text(int(b.uid))])
	var cooking: Dictionary = b.get("cooking", {})
	if not cooking.is_empty():
		lines.append("지금 만드는 중: %s (%d분 남음)" % [dish_name(String(cooking.dish)), ceili(float(cooking.left))])
	elif total() >= cook_target():
		lines.append("요리사가 쉼: 음식이 넉넉함 (영지민 × %.1f = %d인분)" % [_rules().cook_target_per_person, cook_target()])
	var recs: Array[String] = []
	for rec: Dictionary in _rules().recipes:
		if String(rec.get("kitchen", "canteen")) != String(b.id):
			continue  # 다른 부엌 것 (빵은 빵집, C-052)
		var why: String = ""
		if int(rec.level) > int(b.get("level", 1)):
			why = "%d레벨부터" % int(rec.level)
		elif not _can_make(b, rec):
			var lack: Array[String] = []
			for res: String in rec.input:
				lack.append(String(_rules().ingredient_names.get(res, res)))
			why = "%s 없음" % " · ".join(lack)
		recs.append("%s%s" % [rec.name, " (%s)" % why if why != "" else " ✔"])
	lines.append("레시피: " + " · ".join(recs))
	return lines


# ── 상함 (새벽) ────────────────────────────────────────

func _is_pantry(uid: int) -> bool:
	return String(_terr().by_uid(uid).get("id", "")) == "pantry"


## 식재창고 밖(창고 · 땅)에 있는 상하는 재료
func perishable_outside(res: String) -> int:
	if not _rules().spoil_days.has(res):
		return 0
	var lg: Logistics = _terr().logistics
	var n: int = lg.piled(res)
	for uid: int in lg.stores:
		if not _is_pantry(uid):
			n += lg.store_amount(uid, res)
	return n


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


## 새벽: 식재창고 밖의 생선 · 고기 · 과일이 상함. 보고 문장
func spoil_check() -> Array[String]:
	var t: TerritoryLogic = _terr()
	var lg: Logistics = t.logistics
	var gone: Dictionary = {}
	var seen: Dictionary = {}
	for res: String in _rules().spoil_days:
		var days: int = int(_rules().spoil_days[res])
		for uid: int in lg.stores.keys():
			if _is_pantry(uid):
				continue
			var key: String = "s:%d:%s" % [uid, res]
			seen[key] = true
			_reconcile(key, lg.store_amount(uid, res))
			var n: int = mini(_spoil(key, days), lg.store_amount(uid, res))
			if n > 0:
				lg._put(uid, res, -n)
				gone[res] = int(gone.get(res, 0)) + n
		for p: Dictionary in lg.piles.duplicate():
			if p.res != res:
				continue
			var key: String = "p:%d" % int(p.id)
			seen[key] = true
			_reconcile(key, int(p.n))
			var n: int = mini(_spoil(key, days), int(p.n))
			if n > 0:
				p.n = int(p.n) - n
				gone[res] = int(gone.get(res, 0)) + n
				if int(p.n) <= 0:
					lg.piles.erase(p)
	for key: String in lots.keys():
		if not seen.has(key):
			lots.erase(key)
	var lines: Array[String] = []
	for res: String in gone:
		lines.append("%s %d개가 상했습니다 (창고 · 땅 더미). 식재창고에 두면 안 상해요." % [_rules().ingredient_names.get(res, res), int(gone[res])])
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
	return {"dishes": d, "lots": lots.duplicate(true), "made_ever": made_ever.keys(), "told_raw": told_raw}


func load_dict(d: Dictionary) -> void:
	dishes.clear()
	for key: String in d.get("dishes", {}):
		var inner: Dictionary = {}
		for id: String in d.dishes[key]:
			inner[id] = int(d.dishes[key][id])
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
