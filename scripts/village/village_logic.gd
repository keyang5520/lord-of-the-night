## 종족 마을 안 (C-112 ⑤ · ⑥): 건물마다 할 수 있는 일 · 호감 단계 · 점령한 마을 값. 화면 없이 테스트 가능 (밤 지도 로직에 기록)
## 시간: 사고팔기 · 대화 0분, 소문 · 의뢰 받기 · 종 +10분 (rules). 돈은 그 밤 모은 금화 (night.loot), 산 것은 그 밤 전리품으로
class_name VillageLogic
extends RefCounted

## 잡동사니 노점에 나올 수 있는 것 (마법 재료 아무거나)
const JUNK_POOL: Array[String] = ["moon_herb", "shadow_silk", "moon_fang", "soul_ash", "votive_wax", "mana_ore", "rune_stone", "alch_oil"]

var night: NightMapLogic
var data: VillageData
## 이 밤에 들은 소문 (밤마다 하나)
var rumor_heard: bool = false
## 잡동사니 노점 (C-322: 밤마다 한 번 정해짐, 밤 저장에) [{res, price 처음 값, sold, asks 깎은 번, angry}]
var junk: Array[Dictionary]:
	get:
		return night.village_junk


func _init(p_night: NightMapLogic, p_data: VillageData) -> void:
	night = p_night
	data = p_data
	rumor_heard = night.flags.has(Flags.RUMOR + "%s:%d" % [data.id, night.day])
	if data.building("junk_stall").size() > 0 and junk.is_empty():
		var pool: Array[String] = ActGoods.list(JUNK_POOL)
		for i in mini(night.rules.junk_count, pool.size()):
			var res: String = pool.pop_at(night.rng.randi_range(0, pool.size() - 1))
			junk.append({"res": res, "price": night.rng.randi_range(night.rules.junk_price_min, night.rules.junk_price_max), "sold": false, "asks": 0, "angry": false})


## 호감 0~100: 드워프는 C-099 드워프 호감 그대로, 다른 마을은 자리마다 (20에서 시작)
func favor() -> int:
	return night.village_favor(data.id)


func occupied() -> bool:
	return night.flags.has(Flags.OCCUPIED + data.id)


func hostile() -> bool:
	return night.village_hostile(data.id)


## 호감 단계 이름 (「불가의 손님」)
func favor_name() -> String:
	return data.stage_name(favor())


## 이 밤에 묶인 표시 (밤마다 지워지는 것처럼 날을 붙임): 이름:<마을>:<날>
func tonight(key: String) -> String:
	return "%s:%s:%d" % [key, data.id, night.day]


## 지금이 그 시각인가 [부터, 까지) — 자정을 넘기는 것 (x > y)도
func in_hours(hours: Vector2i) -> bool:
	var h: float = night.night_hour()
	return (h >= hours.x and h < hours.y) if hours.x < hours.y else (h >= hours.x or h < hours.y)


## 지금 모두 모이는 때인가 (화면이 사람을 모음): 달맞이 · 자정 미사 · 교대 맥주
func gathering() -> bool:
	var r: FieldRules = night.rules
	var hours: Dictionary = {"were": r.howl_hours, "wraith": r.mass_hours, "dwarf": r.beer_hours}
	return hours.has(data.race) and not hostile() and in_hours(hours[data.race])


## 이 밤 이 마을 부탁에서 고른 것 (1막 동안 남음, "" = 없음)
func quest_result() -> String:
	return String(night.flags.get(Flags.VQ + data.id, ""))


## 놀이를 못 하는 까닭 ("" = 됨). 밤에 한 번 (시작하면 씀)
func play_why() -> String:
	if data.play == "names" and VillageNames.found(night) >= (data.play_data.ghosts as Array).size():
		return "모두 이름을 되찾았다"
	if night.flags.has(tonight("played")):
		return "오늘 밤엔 이미 했다"
	return _gold_why(night.rules.gamble_bet) if data.play == "cups" else ""


## 놀이가 끝남 (C-322): 얻는 것 · 호감 (내 마을이면 안 오름)
func play_result(loot: Dictionary, favor_up: int, _won: bool) -> void:
	for res: String in loot:
		night.site_work.add_loot(res, int(loot[res]))
	if favor_up != 0 and not occupied():  # 포탈은 직접 누름 (C-335)
		night.village_favor_add(data.id, favor_up, "놀이")
	night.changed.emit()


## 마을의 포탈 상태 (C-335): open 이어짐 · ready 빛남 (누르면 이어짐) · off 꺼짐 (적대 · 옛 이야기의 닫힌 포탈)
func gate_state() -> String:
	var base: String = night.village_site(data.id)
	return "open" if night.base_open(base) else ("ready" if night.can_link(base) else "off")


## 건물이 열렸나: 점령한 마을은 다 열림, 적대면 다 닫힘, 아니면 호감 단계
func is_open(b: Dictionary) -> bool:
	if occupied():
		return true
	if hostile():
		return false
	return favor() >= int(b.get("favor", 0))


func closed_reason(b: Dictionary) -> String:
	if hostile():
		return "적대 — 문이 닫혀 있다"
	return "호감 %d에서 열림 (지금 %d)" % [int(b.get("favor", 0)), favor()]


func _price(base: int) -> int:
	return ceili(base * night.rules.village_occupied_mult) if occupied() else base


func _opt(id: String, label: String, why: String = "") -> Dictionary:
	return {"id": id, "label": label, "enabled": why == "", "reason": why}


func _gold() -> int:
	return int(night.loot.get("gold", 0))


func _have(res: String) -> int:
	return int(night.loot.get(res, 0))


func _name(res: String) -> String:
	return night.item_name(res)


func _gold_why(price: int) -> String:
	return "" if _gold() >= price else "오늘 밤 모은 금화 %d 필요" % price


func _gifted() -> bool:
	return night.favor_gifted if data.race == "dwarf" else night.flags.has(Flags.GIFTED + "%s:%d" % [data.id, night.day])


## 장물아비가 사 주는 값: 상점 파는 값 × 1.3
func fence_price(res: String) -> int:
	var tr: TerritoryRules = load("res://data/territory/rules.tres")
	return roundi(int(tr.shop_sell_prices.get(res, 0)) * night.rules.fence_bonus)


## 건물을 눌렀을 때 고를 수 있는 일
func options(bid: String) -> Array[Dictionary]:
	var list: Array[Dictionary] = []
	var b: Dictionary = data.building(bid)
	if b.is_empty():
		return list
	if not is_open(b):
		list.append(_opt("closed", closed_reason(b), closed_reason(b)))
		return list
	var r: FieldRules = night.rules
	match bid:
		VillageData.GATE:  # 누르는 순간 이어지므로 (VillageScreen) 여기는 설명 한 줄
			if night.gate_broken_here(night.village_site(data.id)):
				list.append(_opt("closed", "맞은편이 어둡다. 영지에서 성의 포탈부터 고쳐야 이어진다", "성의 포탈이 부서짐"))
				return list
			var state: String = gate_state()
			list.append(_opt("closed", "성과 이어져 있다" if state == "open" else "꺼져 있다", {"open": "포탈을 다시 누르면 지도가 펼쳐진다", "ready": "누르면 성과 이어진다"}.get(state, "잠시 닫혔다")))
		"elder_hall", "chief_tent", "boss_den", "confession":  # 우두머리: 대화 · 선물 · 의뢰
			list.append(_opt("talk", "이야기한다"))
			_gift_options(list)
			_quest_options(list)
			if bid == "confession":  # 망령 수도원 소문 (C-176): 숨은 자리 단서
				list.append(_opt("rumor", "망령의 속삭임을 듣는다 (+%d분)" % r.village_rumor_minutes, "오늘 밤엔 더 들을 소문이 없다" if rumor_heard else ""))
		"tavern", "shaman_hut":
			list.append(_opt("rumor", "소문을 듣는다 (+%d분)" % r.village_rumor_minutes, "오늘 밤엔 더 들을 소문이 없다" if rumor_heard else ""))
			if data.race == "dwarf":  # 교대 맥주 (C-322)
				var gold: int = _price(r.beer_gold)
				var why: String = _gold_why(gold)
				if night.flags.has(tonight("beer")):
					why = "오늘 밤엔 이미 샀다"
				elif not in_hours(r.beer_hours):
					why = "%d ~ %d시, 갱도 반이 바뀔 때" % [r.beer_hours.x, r.beer_hours.y]
				list.append(_opt("beer", "교대 맥주를 한 잔 산다: 금화 %d (호감 +%d · 소문 하나 더)" % [gold, r.beer_favor], why))
		"trail_head":
			list.append(_opt("play", "냄새를 쫓는다 (+%d분)" % r.trail_minutes, play_why()))
		"gamble_den":
			list.append(_opt("play", "세 컵에 금화 %d을 건다 (+%d분)" % [r.gamble_bet, r.gamble_minutes], play_why()))
		"name_graves":
			list.append(_opt("play", "망령의 이름을 찾는다 (+%d분 · 찾은 이름 %d/%d)" % [r.name_minutes, VillageNames.found(night), (data.play_data.ghosts as Array).size()], play_why()))
		"anvil":
			list.append(_opt("play", "망치를 든다 (+%d분)" % r.anvil_minutes, play_why()))
		VillageData.FIRE:
			var why: String = ""
			if favor() < r.howl_favor and not occupied():
				why = "호감 %d 필요" % r.howl_favor
			elif night.flags.has(tonight("howl")):
				why = "오늘 밤엔 이미 울었다"
			elif not in_hours(r.howl_hours):
				why = "%d ~ %d시에 다 같이 모인다" % [r.howl_hours.x, r.howl_hours.y]
			list.append(_opt("howl", "함께 운다 (+%d분 · 파티 HP +%d%%)" % [r.howl_minutes, r.howl_heal_pct], why))
		"market", "trade_fire", "ossuary_market":
			_barter_options(list)
			_story_options(list)
			_order_option(list)
			if data.race == "dwarf" and night.steel_bought < r.favor_steel_max:
				var price: int = _price(r.favor_steel_price)
				list.append(_opt("buy:steel", "강철 1 사기 (금화 %d · 오늘 %d/%d)" % [price, night.steel_bought, r.favor_steel_max], _gold_why(price)))
			for res: String in data.market:
				var pair: Array = data.market[res]
				if int(pair[0]) > 0:
					list.append(_opt("buy:" + res, "%s 1 사기 (금화 %d)" % [_name(res), _price(int(pair[0]))], _gold_why(_price(int(pair[0])))))
			for res: String in data.market:
				var pair: Array = data.market[res]
				if int(pair[1]) > 0:
					list.append(_opt("sell:" + res, "%s 1 팔기 (금화 %d)" % [_name(res), int(pair[1])], "" if _have(res) > 0 else "오늘 밤 모은 %s 없음" % _name(res)))
		"smith":
			var gold: int = _price(r.village_refine_gold)
			var why: String = "오늘 밤 모은 마석 원석 2 필요" if _have("mana_ore") < 2 else _gold_why(gold)
			if ActGoods.mat("mana_ore") == "mana_ore":
				list.append(_opt("refine", "마석 가공 대행: 마석 원석 2 + 금화 %d → 마석 1" % gold, why))
		_:
			_craft_options(bid, list)
	return list


## 종족마다 하나뿐인 자리: 룬 방 · 사냥꾼 천막 · 달의 제단 · 고물상 · 장물아비 …
func _craft_options(bid: String, list: Array[Dictionary]) -> void:
	var r: FieldRules = night.rules
	match bid:
		"rune_room":
			var rune: int = _price(r.carve_rune)
			var gold: int = _price(r.carve_gold)
			var why: String = _gold_why(gold)
			if night.flags.has(tonight("carve")):
				why = "오늘 밤엔 이미 새겼다"
			elif _have("rune_stone") < rune:
				why = _need("rune_stone", rune)
			list.append(_opt("carve", "새김돌: 룬 돌 %d + 금화 %d → 강화석 1" % [rune, gold], why))
		"hunter_tent":
			var meat: int = _price(r.guide_wolf_meat)
			var why: String = "이미 앞장서고 있다" if night.guide_wolf else ("" if _have("meat") >= meat else _need("meat", meat))
			list.append(_opt("guide_wolf", "길잡이 늑대를 데려간다: 고기 %d (이 밤 서쪽이 %d칸까지 보이고, 늑대 무리가 덮치지 않음)" % [meat, r.guide_wolf_sight], why))
		"moon_rite":
			var why: String = ""
			if int(night.flags.get(Flags.WOLF_PEACE_UNTIL, -1)) >= night.day:
				why = "이미 달래 두었다 (%d일까지)" % int(night.flags.wolf_peace_until)
			elif night.blood_left() < r.moon_rite_blood:
				why = "영지 피 %d 필요" % r.moon_rite_blood
			list.append(_opt("moon_rite", "피 %d를 달에 바친다 (%d일 동안 서쪽 늑대 무리가 덮치지 않음)" % [r.moon_rite_blood, r.moon_rite_days], why))
		"junk_stall":
			var sale: int = sale_index()
			for i in junk.size():
				var j: Dictionary = junk[i]
				var price: int = junk_price(i)
				var why: String = "팔렸다" if bool(j.sold) else ("「안 팔아!」" if bool(j.angry) else _gold_why(price))
				list.append(_opt("junk:%d" % i, "%s%s 1 사기 (금화 %d)" % ["떨이! " if i == sale else "", _name(String(j.res)), price], why))
				if not bool(j.sold) and not bool(j.angry) and i != sale and int(j.asks) < r.haggle_anger.size():
					list.append(_opt("haggle:%d" % i, "%s 깎아 달란다 — %s" % [_name(String(j.res)), HAGGLE_FACES[int(j.asks)]]))
		"fence":
			for res: String in ActGoods.list(JUNK_POOL):
				if _have(res) > 0 and fence_price(res) > 0:
					list.append(_opt("fence:" + res, "%s 1 넘기기 (금화 %d, 상점보다 30%% 비쌈)" % [_name(res), fence_price(res)]))
			if list.is_empty():
				list.append(_opt("none", "넘길 물건이 없다 (오늘 밤 모은 마법 재료)", "없음"))
		"map_seller" when night.ringed:  # 지도가 가리키는 굴은 1막 원 바깥
			list.append(_opt("none", "지도 장수가 자리를 비웠다. 「새 지도 그리러 감」", "없음"))
		"map_seller":
			var why: String = "이미 샀다" if night.flags.has(Flags.MAP + "goblin_den") else _gold_why(r.map_price)
			list.append(_opt("buy_map", "수상한 지도를 산다 (금화 %d)" % r.map_price, why))
		"bell_tower":
			var rung: bool = night.flags.has(Flags.BELL + "%d" % night.day)
			list.append(_opt("bell", "망령의 종을 울린다 (+%d분 · 내일 의심 −%d%s)" % [r.bell_minutes, bell_cut(), " · 자정 미사" if gathering() else ""], "오늘 밤엔 이미 울렸다" if rung else ""))
		"abbot_room":
			list.append(_opt("abbot", "옛 부원장의 룬 돌을 받는다 (룬 돌 %d)" % r.abbot_runes, "이미 받았다" if night.flags.has(Flags.ABBOT_PORTAL) else ""))


const HAGGLE_FACES: Array[String] = ["고블린이 웃고 있다", "고블린이 실눈을 뜬다", "고블린이 이를 간다"]


## 노점 물건 값: 깎을 때마다 처음 값의 −20% · 떨이는 반값 · 내 마을 ×1.5
func junk_price(i: int) -> int:
	var j: Dictionary = junk[i]
	var r: FieldRules = night.rules
	var mult: float = r.sale_mult if i == sale_index() else 1.0 - int(j.asks) * r.haggle_step_pct / 100.0
	return _price(maxi(roundi(int(j.price) * mult), 1))


## 화낼 확률 (%): 단골은 −10
func anger_pct(i: int) -> int:
	var r: FieldRules = night.rules
	return maxi(r.haggle_anger[mini(int(junk[i].asks), r.haggle_anger.size() - 1)] - (r.haggle_friend.y if favor() >= r.haggle_friend.x else 0), 0)


## 떨이 (2시 뒤): 안 팔린 물건 하나 (한 번 정하면 그 밤 그대로), 없으면 -1
func sale_index() -> int:
	if data.building("junk_stall").is_empty() or not in_hours(night.rules.sale_hours):
		return -1
	var key: String = tonight("sale")
	if not night.flags.has(key):
		var left: Array = range(junk.size()).filter(func(i: int) -> bool: return not bool(junk[i].sold) and not bool(junk[i].angry))
		night.flags[key] = left[night.rng.randi_range(0, left.size() - 1)] if not left.is_empty() else -1
	return int(night.flags[key])


func bell_cut() -> int:
	return night.rules.mass_suspicion if gathering() else night.rules.bell_suspicion


## 이야기 값 (망령): 들어 주는 시간으로 삼. 밤마다 합쳐 story_max번
func _story_options(list: Array[Dictionary]) -> void:
	if data.stories.is_empty():
		return
	var r: FieldRules = night.rules
	var done: int = int(night.flags.get(tonight("stories"), 0))
	for res: String in ["soul_ash", "votive_wax"]:
		list.append(_opt("story:" + res, "망령의 이야기를 듣고 %s 1을 받는다 (+%d분 · 오늘 %d/%d)" % [_name(res), _price(r.story_minutes), done, r.story_max], "오늘 밤엔 더 할 이야기가 없다" if done >= r.story_max else ""))


## 주문판 (드워프): 오늘 찾는 것 하나를 비싸게
func order_today() -> Dictionary:
	return data.orders[night.day % data.orders.size()] if not data.orders.is_empty() else {}


func _order_option(list: Array[Dictionary]) -> void:
	var order: Dictionary = order_today()
	if order.is_empty():
		return
	var done: int = int(night.flags.get(tonight("order"), 0))
	var why: String = "오늘 주문은 다 찼다" if done >= night.rules.order_max else ("" if _have(String(order.res)) > 0 else "오늘 밤 모은 %s 없음" % _name(String(order.res)))
	list.append(_opt("order", "주문판 · 오늘 찾는 것: %s 1 넘기기 (금화 %d · 오늘 %d/%d)" % [_name(String(order.res)), int(order.gold), done, night.rules.order_max], why))


## 맞바꿈 (C-322, 금화 안 받음): 밤마다 정해진 번수 · 내 마을이면 내는 수 ×1.5 올림
func _barter_options(list: Array[Dictionary]) -> void:
	for i in data.barter.size():
		var b: Dictionary = data.barter[i]
		var n: int = _price(int(b.n))
		var done: int = int(night.flags.get(tonight("barter") + ":%d" % i, 0))
		var why: String = ""
		if done >= int(b.times):
			why = "오늘 밤엔 더 안 바꾼다"
		elif _have(String(b.give)) < n:
			why = _need(String(b.give), n)
		list.append(_opt("barter:%d" % i, "%s %d → %s 1 (오늘 %d/%d)" % [_name(String(b.give)), n, _name(String(b.get)), done, int(b.times)], why))


func _need(res: String, n: int) -> String:
	return "오늘 밤 모은 %s %d 필요 · 지금 %d" % [_name(res), n, _have(res)]


func _gift_options(list: Array[Dictionary]) -> void:
	if occupied() or _gifted():
		return
	var r: FieldRules = night.rules
	var gifts: Dictionary = {"gold": r.favor_gift_gold, "steel": r.favor_gift_steel} if data.race == "dwarf" else data.gifts
	for res: String in gifts:
		var n: int = int(gifts[res])
		list.append(_opt("gift:" + res, "선물: %s %d (호감 +%d)" % [_name(res), n, r.favor_gift], "" if _have(res) >= n else "오늘 밤 모은 %s %d 필요" % [_name(res), n]))


func _quest_options(list: Array[Dictionary]) -> void:
	if TerritoryRules.act_off("village_quest"):  # 1막: 포탈은 선물 · 놀이로 열림
		return
	var r: FieldRules = night.rules
	if data.race == "dwarf":
		if night.favor_quest_open and String(((night.pins as Dictionary).get(r.favor_quest_site, {}) as Dictionary).get("kind", "")) != "dwarf_quest" and not night.favor_quest_done:
			list.append(_opt("quest", "의뢰를 받는다: 깊은 갱도의 정예 광물 짐승 (+%d분, 호감 +%d)" % [r.village_quest_minutes, r.favor_quest]))
		return
	if data.quest.is_empty() or occupied() or night.flags.has(Flags.QUEST_DONE + data.id) or String(((night.pins as Dictionary).get(String(data.quest.site), {}) as Dictionary).get("village_quest", "")) == data.id:  # 마을마다 한 번 (C-141)
		return
	var why: String = ""
	if favor() < 30:
		why = "호감 30 필요"
	if data.quest.has("choices"):  # 도착해서 고르는 부탁 (C-322): 호감은 고른 것에 따라
		list.append(_opt("quest", "부탁을 듣는다: %s (+%d분)" % [String(data.quest.title), r.village_quest_minutes], why))
		return
	list.append(_opt("quest", "의뢰를 받는다: %s (+%d분, 호감 +%d)" % [String(data.quest.get("title", "의뢰")), r.village_quest_minutes, r.favor_quest], why))


## 고른 일 → 한 줄 (기록 · 창에)
func act(bid: String, option: String) -> String:
	var found: Array = options(bid).filter(func(o: Dictionary) -> bool: return o.id == option)
	if found.is_empty() or not bool(found[0].enabled):
		return ""
	var text: String = _meet(option) + _deal(option)  # 둘 중 맞는 하나만 글을 돌려줌
	if text != "":
		night.message.emit(text)
		night.changed.emit()
	return text


## 사람을 만나는 일: 대화 · 선물 · 부탁 · 소문 · 이야기
func _meet(option: String) -> String:
	var r: FieldRules = night.rules
	var text: String = ""
	if option == "talk":
		text = _talk()
	elif option.begins_with("gift:"):
		var res: String = option.trim_prefix("gift:")
		var n: int = r.favor_gift_gold if res == "gold" and data.race == "dwarf" else (r.favor_gift_steel if data.race == "dwarf" else int(data.gifts[res]))
		night.site_work.add_loot(res, -n)
		if data.race == "dwarf":
			night.favor_gifted = true
		else:
			night.flags[Flags.GIFTED + "%s:%d" % [data.id, night.day]] = true
		night.village_favor_add(data.id, r.favor_gift, "선물", true)
		text = "선물을 건넸다. 우두머리가 냄새를 맡고 고개를 끄덕인다."
	elif option == "quest":
		night.spend(r.village_quest_minutes)
		if data.race == "dwarf":
			night.site_work.take_dwarf_quest()
		else:
			night.pins_maker.place_village_quest(data)
		text = "의뢰를 받았다. 지도에 의뢰 핀이 생겼다."
		if data.quest.has("ask"):
			text = "「%s」 (지도에 부탁 핀이 생겼다)" % String(data.quest.ask)
	elif option == "howl":
		night.spend(r.howl_minutes)
		night.flags[tonight("howl")] = true
		night.party_heal_pct += r.howl_heal_pct
		text = "불가의 모두가 고개를 젖히고 운다. (파티 HP +%d%%)\n미라벨: 「…아우.」\n세바스: 「저는 아무것도 듣지 못했습니다.」" % r.howl_heal_pct
	elif option.begins_with("barter:"):
		var b: Dictionary = data.barter[int(option.get_slice(":", 1))]
		var n: int = _price(int(b.n))
		var key: String = tonight("barter") + ":" + option.get_slice(":", 1)
		night.site_work.add_loot(String(b.give), -n)
		night.site_work.add_loot(String(b.get), 1)
		night.flags[key] = int(night.flags.get(key, 0)) + 1
		text = "%s %d → %s 1. 저울도 말도 없다. 냄새만 맡고 고개를 끄덕인다." % [_name(String(b.give)), n, _name(String(b.get))]
	elif option == "guide_wolf":
		night.site_work.add_loot("meat", -_price(r.guide_wolf_meat))
		night.call_guide_wolf()
		text = "늙은 늑대 한 마리가 고기를 물고 일어나 앞장선다. 이 밤 서쪽 숲이 조금 더 멀리 보인다."
	elif option == "rumor":
		night.spend(r.village_rumor_minutes)
		rumor_heard = true
		night.flags[Flags.RUMOR + "%s:%d" % [data.id, night.day]] = true
		text = _rumor()
	elif option == "beer":
		night.site_work.add_loot("gold", -_price(r.beer_gold))
		night.flags[tonight("beer")] = true
		if not occupied():
			night.village_favor_add(data.id, r.beer_favor, "교대 맥주")
		text = "미라벨: 「…쓰다.」 드워프: 「그게 맛이오.」\n" + _rumor()
	elif option == "carve":
		night.site_work.add_loot("rune_stone", -_price(r.carve_rune))
		night.site_work.add_loot("gold", -_price(r.carve_gold))
		night.site_work.add_loot("temper_stone", 1)
		night.flags[tonight("carve")] = true
		text = "룬 새김이가 돌 둘을 맞대고 줄 하나를 긋는다. 돌이 하나가 되었다. (%s +1)" % _name("temper_stone")
	elif option == "order":
		var order: Dictionary = order_today()
		night.site_work.add_loot(String(order.res), -1)
		night.site_work.add_loot("gold", int(order.gold))
		night.flags[tonight("order")] = int(night.flags.get(tonight("order"), 0)) + 1
		text = "주문판의 줄 하나가 지워진다. 값은 적힌 대로다. (금화 +%d)" % int(order.gold)
	elif option.begins_with("story:"):
		night.spend(_price(r.story_minutes))
		var res: String = option.get_slice(":", 1)
		night.site_work.add_loot(res, 1)
		night.flags[tonight("stories")] = int(night.flags.get(tonight("stories"), 0)) + 1
		var told: int = int(night.flags.get(Flags.STORIES + data.id, 0))
		night.flags[Flags.STORIES + data.id] = told + 1
		text = "%s (%s +1)" % [data.stories[told % data.stories.size()], _name(res)]
	return text


## 사고파는 일 · 자리마다의 일
func _deal(option: String) -> String:
	var r: FieldRules = night.rules
	var text: String = ""
	if option.begins_with("haggle:"):
		var i: int = int(option.get_slice(":", 1))
		if night.rng.randi_range(1, 100) <= anger_pct(i):
			junk[i].angry = true
			text = "고블린이 물건을 등 뒤로 감춘다. 「안 팔아!」"
		else:
			junk[i].asks = int(junk[i].asks) + 1
			text = "고블린이 값표를 고쳐 쓴다. 「이건 팔수록 손해야!」 (금화 %d)" % junk_price(i)
	elif option == "buy:steel":
		night.site_work.add_loot("gold", -_price(r.favor_steel_price))
		night.site_work.add_loot("steel", 1)
		night.steel_bought += 1
		text = "강철 한 덩이를 샀다. (금화 −%d)" % _price(r.favor_steel_price)
	elif option.begins_with("buy:"):
		var res: String = option.trim_prefix("buy:")
		var price: int = _price(int(data.market[res][0]))
		night.site_work.add_loot("gold", -price)
		night.site_work.add_loot(res, 1)
		text = "%s 1을 샀다. (금화 −%d)" % [_name(res), price]
	elif option.begins_with("sell:"):
		var res: String = option.trim_prefix("sell:")
		night.site_work.add_loot(res, -1)
		night.site_work.add_loot("gold", int(data.market[res][1]))
		text = "%s 1을 팔았다. (금화 +%d)" % [_name(res), int(data.market[res][1])]
	elif option == "refine":
		night.site_work.add_loot("mana_ore", -2)
		night.site_work.add_loot("gold", -_price(r.village_refine_gold))
		night.site_work.add_loot("mana_stone", 1)
		text = "대장장이가 원석 두 덩이를 갈아 맑은 마석 하나를 내민다."
	elif option == "moon_rite":
		night.pay_blood(r.moon_rite_blood)
		night.flags[Flags.WOLF_PEACE_UNTIL] = night.day + r.moon_rite_days
		text = "피가 달빛에 검게 빛난다. 숲 저편의 울음이 잦아든다. (%d일까지 늑대 무리가 덮치지 않음)" % (night.day + r.moon_rite_days)
	elif option.begins_with("junk:"):
		var j: Dictionary = junk[int(option.get_slice(":", 1))]
		var paid: int = junk_price(int(option.get_slice(":", 1)))
		var on_sale: bool = int(option.get_slice(":", 1)) == sale_index()
		night.site_work.add_loot("gold", -paid)
		night.site_work.add_loot(String(j.res), 1)
		j.sold = true
		text = "고블린이 %s 던져 준다. %s (금화 −%d)" % [BattleTypes.josa(String(_name(String(j.res))), "을", "를"), "「해 뜨면 못 팔아! 가져가, 가져가!」" if on_sale else "「반품 없어!」", paid]
	elif option.begins_with("fence:"):
		var res: String = option.trim_prefix("fence:")
		night.site_work.add_loot(res, -1)
		night.site_work.add_loot("gold", fence_price(res))
		text = "장물아비가 %s 품에 넣는다. (금화 +%d)" % [BattleTypes.josa(String(_name(res)), "을", "를"), fence_price(res)]
	elif option == "buy_map":
		night.site_work.add_loot("gold", -r.map_price)
		night.reveal_hidden("goblin_den")  # 숨은 칸이 드러남 (C-176)
		night.flags[Flags.MAP + "goblin_den"] = true
		text = "기름 얼룩투성이 지도. 상단 큰길 근처에 동그라미가 쳐져 있다."
	elif option == "bell":
		var bell: int = bell_cut()
		night.spend(r.bell_minutes)
		night.flags[Flags.BELL + "%d" % night.day] = true
		night.suspicion_cut += bell
		text = "소리 없는 종이 울린다. 마을 사람들이 오늘 밤 일을 조금 잊는다. (내일 의심 −%d)" % bell
	elif option == "abbot":
		night.flags[Flags.ABBOT_PORTAL] = true
		night.site_work.add_loot("rune_stone", r.abbot_runes)  # 성에 돌문이 이미 있음 (C-335): 올릴 재료
		text = "옛 부원장의 망령이 룬 돌 한 줌을 내민다. 「돌문의 돌이요. 우리는 더 갈 곳이 없으니.」"
	return text


## 소문 하나: 아직 안 들은 단서부터, 다 들었으면 아무거나
func _rumor() -> String:
	if night.ringed:  # 1막: 원 바깥 이야기가 없는 소문만
		return data.near_rumors[night.rng.randi_range(0, data.near_rumors.size() - 1)] if not data.near_rumors.is_empty() else "별다른 소문은 없다."
	var text: String = ""
	var flags: PackedStringArray = data.rumor_flag.split(",", false)
	var next: String = ""
	for f: String in flags:  # 단서 소문 (C-176): 아직 안 들은 첫 깃발. heard:<숨은 자리>면 숨은 칸이 드러남
		if not night.flags.has(f) and not (f.begins_with("heard:") and night.hidden_known(f.get_slice(":", 1))):
			next = f
			break
	if next != "":
		var hid: String = next.get_slice(":", 1) if next.begins_with("heard:") else ""
		if data.clue_rumor != "" and next == flags[0]:
			text = data.clue_rumor
		elif NightMapLogic.HIDDEN.has(hid):
			text = String(NightMapLogic.HIDDEN[hid].rumor)
		else:
			text = data.rumors[0] if not data.rumors.is_empty() else ""
		if NightMapLogic.HIDDEN.has(hid):
			night.reveal_hidden(hid)
		else:
			night.flags[next] = true
	elif not data.rumors.is_empty():
		text = data.rumors[night.rng.randi_range(0, data.rumors.size() - 1)]
	else:
		text = "별다른 소문은 없다."
	return text


func _talk() -> String:
	if occupied():
		return "우두머리가 이를 악물고 고개를 숙인다. 「…영주님.」"
	var picked: Dictionary = data.quest_choice(quest_result())  # 부탁을 끝낸 뒤 첫마디 (C-322, 한 번)
	if picked.has("talk") and not night.flags.has(Flags.SAID + "vq:" + data.id):
		night.flags[Flags.SAID + "vq:" + data.id] = true
		return String(picked.talk)
	var f: int = favor()
	var lines: Dictionary = {
		"dwarf": ["장로가 팔짱을 낀다. 「볼일만 보고 가시오.」", "장로가 수염을 쓰다듬는다. 「인간 영주치곤 말이 통하는군.」", "장로가 맥주잔을 들어 보인다. 「우리 갱도의 친구로군.」"],
		"were": ["족장이 코를 찡그린다. 「피 냄새가 난다, 인간.」", "족장이 이를 드러내고 웃는다. 「사냥은 잘 되나?」", "족장이 어깨를 두드린다. 「같이 달을 보자.」"],
		"goblin": ["두목이 금니를 번쩍인다. 「살 거 아니면 꺼져.」", "두목이 손을 비빈다. 「단골 대접 해 주지.」", "두목이 귓속말한다. 「너한텐 특별히… 반값은 아니고.」"],
		"wraith": ["망령이 대답하지 않는다. 촛불만 흔들린다.", "망령이 속삭인다. 「우리도 한때는 기도했지.」", "망령이 고개를 숙인다. 「당신도 우리처럼 잠들지 못하는군.」"],
	}
	var set: Array = lines.get(data.race, lines.dwarf)
	return String(set[2 if f >= 70 else (1 if f >= 30 else 0)])
