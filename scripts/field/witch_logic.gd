class_name WitchLogic
extends RefCounted
## 마녀의 집 (C-016, C-018부터 영지 보라 늪): 친분 · 매일 06:00에 바뀌는 상점 · 의뢰 1개 · 「마녀의 부탁」 3단계. 화면 없이 테스트할 수 있는 상태만.
## 돈·물건을 옮기는 일(영지 금화·피·창고·소지품)은 RunState.witch_* 가 한다. 저장은 RunState가 to_dict()로.
## day = 영지의 날 (N일 낮 → 그다음이 N+1일 밤). 사냥 의뢰의 기한 "다음 날"은 받은 뒤 첫 사냥 밤에 잡고 그 새벽에 넘김

var rules: WitchRules
var friendship: int = 0
## 상점: 이 날(day)의 물건 [{item, gold, blood, slot, left, ready, name}]
var stock_day: int = -1
var stock: Array[Dictionary] = []
## 오늘 받을 수 있는 의뢰 (없으면 {}) · 받은 의뢰 (없으면 {})
## 받은 의뢰: {id, kind, item, enemy, need, have, deadline, rewards, text, chain}
var offer_day: int = -1
var offer: Dictionary = {}
var quest: Dictionary = {}
## 이 날부터 새 의뢰 (끝낸 다음 날 06:00)
var next_quest_day: int = 0
## 마녀의 부탁: 0 아직 · 1~3 진행 단계 · 4 끝
var chain_step: int = 0
var chain_pages: Array[String] = []
var chain_battle_won: bool = false
var talk_index: int = 0


func _init(p_rules: WitchRules = null) -> void:
	rules = p_rules if p_rules != null else WitchRules.new()


# ── 친분 ──────────────────────────────────────────────

## 0 낯선 손님 · 1 단골 · 2 밤의 벗
func tier() -> int:
	var t: int = 0
	for i in rules.tier_at.size():
		if friendship >= rules.tier_at[i]:
			t = i
	return t


func tier_name() -> String:
	return rules.tier_names[tier()]


func add_friendship(amount: int) -> void:
	friendship = clampi(friendship + amount, 0, rules.friendship_max)


# ── 밤마다 ────────────────────────────────────────────

## 마녀의 집에 들어갈 때마다 부름: 기한 넘긴 의뢰 실패 · 오늘 상점 · 오늘 의뢰. 실패했으면 그 문장
func open_day(day: int, rng: RandomNumberGenerator) -> String:
	var text: String = expire(day)
	if stock_day != day:
		_make_stock(rng)
		stock_day = day
	if offer_day != day:
		offer_day = day
		offer = _make_offer(day, rng)
	return text


## 단골 칸 · 밤의 벗 칸은 친분이 오르면 그날에도 바로 보이게: 상점을 볼 때 열린 칸만
func visible_stock() -> Array[Dictionary]:
	var list: Array[Dictionary] = []
	for entry in stock:
		if tier() >= int(entry.tier):
			list.append(entry)
	return list


func _make_stock(rng: RandomNumberGenerator) -> void:
	stock.clear()
	var randoms: Array[Dictionary] = []
	var rares: Array[Dictionary] = []
	for entry in rules.stock:
		match String(entry.slot):
			"random":
				randoms.append(entry)
			"rare":
				rares.append(entry)
	for entry in rules.stock:
		if entry.slot == "fixed":
			stock.append(_slot(entry, 0))
	for i in mini(rules.random_slots, randoms.size()):
		stock.append(_slot(randoms.pop_at(rng.randi_range(0, randoms.size() - 1)), 0))
	for entry in rules.stock:
		if entry.slot == "regular":
			stock.append(_slot(entry, 1))
	if not rares.is_empty():
		stock.append(_slot(rares[rng.randi_range(0, rares.size() - 1)], 1))
	for entry in rules.stock:
		if entry.slot == "friend":
			stock.append(_slot(entry, 2))


func _slot(entry: Dictionary, need_tier: int) -> Dictionary:
	return {"item": entry.item, "gold": int(entry.gold), "blood": int(entry.blood), "slot": entry.slot, "tier": need_tier,
		"left": rules.stock_per_slot, "ready": entry.get("ready", true), "name": entry.get("name", "")}


## 기한(deadline 날)을 넘긴 의뢰는 실패: 친분 −5, 다음 날 새 의뢰
func expire(day: int) -> String:
	if quest.is_empty() or quest.get("chain", false) or day <= int(quest.deadline):
		return ""
	var text: String = "마녀의 의뢰 「%s」 기한이 지났다. (친분 %d)" % [quest.text, rules.fail_friendship]
	add_friendship(rules.fail_friendship)
	quest = {}
	next_quest_day = day
	return text


func _make_offer(day: int, rng: RandomNumberGenerator) -> Dictionary:
	if not quest.is_empty() or day < next_quest_day:
		return {}
	if chain_step == 0 and tier() >= 2:
		return _chain_quest(1)
	var pool: Array[Dictionary] = []
	for q in rules.quests:
		if q.get("ready", true):
			pool.append(q)
	return pool[rng.randi_range(0, pool.size() - 1)].duplicate(true) if not pool.is_empty() else {}


func _chain_quest(step: int) -> Dictionary:
	var text: String = "마녀의 부탁 %d/3 · %s" % [step, rules.chain_titles[step - 1]]
	match step:
		1:
			return {"id": "chain_1", "kind": "pages", "need": rules.chain_pages, "text": text, "chain": true, "rewards": []}
		2:
			return {"id": "chain_2", "kind": "chain_battle", "need": 1, "text": text, "chain": true, "rewards": []}
	return {"id": "chain_3", "kind": "cauldron", "need": rules.chain_blood, "text": text, "chain": true, "rewards": []}


## 의뢰 받기. 받았으면 그 문장, 못 받으면 ""
func accept(day: int) -> String:
	if offer.is_empty() or not quest.is_empty():
		return ""
	quest = offer.duplicate(true)
	quest["have"] = 0
	quest["deadline"] = day + int(quest.get("days", 0))
	if quest.get("chain", false):
		chain_step = int(String(quest.id).get_slice("_", 1))
	offer = {}
	return "의뢰를 받았다: %s" % quest.text


## 단골부터 보상 ×1.5 (보상 하나 = {key: 수})
func reward_options() -> Array[Dictionary]:
	var list: Array[Dictionary] = []
	if quest.is_empty():
		return list
	var mult: float = rules.regular_reward_mult if tier() >= 1 else 1.0
	for reward: Dictionary in quest.get("rewards", []):
		var scaled: Dictionary = {}
		for key: String in reward:
			scaled[key] = maxi(roundi(int(reward[key]) * mult), 1)
		list.append(scaled)
	return list


## 전투에서 이김 (필드가 부름): 사냥은 그 무리가 낀 전투마다 1, 정예는 그 적마다 1
func note_victory(enemy_ids: Array) -> void:
	if quest.is_empty():
		return
	match String(quest.kind):
		"hunt":
			if enemy_ids.has(quest.enemy):
				quest.have = int(quest.have) + 1
		"elite":
			quest.have = int(quest.have) + enemy_ids.count(quest.enemy)


## 사냥 밤 필드에 보일 것: 책장 지점 · 묘지 보스 (마녀의 부탁 1 · 2단계는 그대로 필드에서)
func pages_active(territory_stage: int) -> bool:
	return chain_step == 1 and not quest.is_empty() and territory_stage >= rules.chain_page_stage


func battle_active() -> bool:
	return chain_step == 2 and not quest.is_empty() and not chain_battle_won


func take_page(point_id: String) -> void:
	if not chain_pages.has(point_id):
		chain_pages.append(point_id)


## 지금 진행 수 (모아 오기는 가진 수를 넘겨 받음)
func progress(holding: int) -> int:
	if quest.is_empty():
		return 0
	match String(quest.kind):
		"gather", "cauldron":
			return holding
		"pages":
			return chain_pages.size()
		"chain_battle":
			return 1 if chain_battle_won else 0
	return int(quest.have)


func is_ready(holding: int) -> bool:
	return not quest.is_empty() and progress(holding) >= int(quest.need)


## 화면 한 줄 ("마녀: 약초 3/5")
func progress_text(holding: int) -> String:
	if quest.is_empty():
		return ""
	return "마녀: %s %d/%d" % [quest.text, mini(progress(holding), int(quest.need)), int(quest.need)]


## 의뢰 끝: 친분 +10, 다음 날 새 의뢰. 마녀의 부탁은 다음 단계로 (3단계 끝이면 친분 최대)
func complete(day: int) -> void:
	var chain: bool = quest.get("chain", false)
	quest = {}
	next_quest_day = day + 1
	if not chain:
		add_friendship(rules.quest_friendship)
		return
	chain_step += 1
	if chain_step >= 4:
		friendship = rules.friendship_max
		return
	add_friendship(rules.quest_friendship)
	quest = _chain_quest(chain_step)
	quest["have"] = 0
	quest["deadline"] = day


func next_talk() -> String:
	if rules.talk_lines.is_empty():
		return ""
	var line: String = rules.talk_lines[talk_index % rules.talk_lines.size()]
	talk_index += 1
	return line


# ── 저장 ──────────────────────────────────────────────

func to_dict() -> Dictionary:
	return {"friendship": friendship, "stock_day": stock_day, "stock": stock.duplicate(true), "offer_day": offer_day, "offer": offer.duplicate(true),
		"quest": quest.duplicate(true), "next_quest_day": next_quest_day, "chain_step": chain_step, "chain_pages": chain_pages.duplicate(),
		"chain_battle_won": chain_battle_won, "talk_index": talk_index}


static func from_dict(d: Dictionary, p_rules: WitchRules = null) -> WitchLogic:
	var w := WitchLogic.new(p_rules)
	w.friendship = int(d.get("friendship", 0))
	w.stock_day = int(d.get("stock_day", -1))
	for entry: Dictionary in d.get("stock", []):
		var e: Dictionary = entry.duplicate(true)
		for key in ["gold", "blood", "tier", "left"]:
			e[key] = int(e.get(key, 0))
		w.stock.append(e)
	w.offer_day = int(d.get("offer_day", -1))
	w.offer = _ints(d.get("offer", {}))
	w.quest = _ints(d.get("quest", {}))
	w.next_quest_day = int(d.get("next_quest_day", 0))
	w.chain_step = int(d.get("chain_step", 0))
	for id in d.get("chain_pages", []):
		w.chain_pages.append(String(id))
	w.chain_battle_won = bool(d.get("chain_battle_won", false))
	w.talk_index = int(d.get("talk_index", 0))
	return w


## JSON은 숫자를 float로 돌려주므로 의뢰의 숫자를 int로
static func _ints(d: Dictionary) -> Dictionary:
	var out: Dictionary = d.duplicate(true)
	for key in ["need", "have", "deadline", "days"]:
		if out.has(key):
			out[key] = int(out[key])
	var rewards: Array = []
	for reward: Dictionary in out.get("rewards", []):
		var r: Dictionary = {}
		for k: String in reward:
			r[k] = int(reward[k])
		rewards.append(r)
	if out.has("rewards"):
		out["rewards"] = rewards
	return out
