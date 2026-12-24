## 종족 마을 안 (C-112 ⑤ · ⑥): 건물마다 할 수 있는 일 · 호감 단계 · 점령한 마을 값. 화면 없이 테스트 가능 (밤 지도 로직에 기록)
## 시간: 사고팔기 · 대화 0분, 소문 · 의뢰 받기 · 도박 · 종 +10분 (rules). 돈은 그 밤 모은 금화 (night.loot), 산 것은 그 밤 전리품으로
class_name VillageLogic
extends RefCounted

## 잡동사니 노점에 나올 수 있는 것 (마법 재료 아무거나)
const JUNK_POOL: Array[String] = ["moon_herb", "shadow_silk", "moon_fang", "soul_ash", "votive_wax", "mana_ore", "rune_stone", "alch_oil"]

var night: NightMapLogic
var data: VillageData
## 이 밤에 들은 소문 (밤마다 하나)
var rumor_heard: bool = false
## 잡동사니 노점 (들어올 때마다 새로) [{res, price, sold}]
var junk: Array[Dictionary] = []


func _init(p_night: NightMapLogic, p_data: VillageData) -> void:
	night = p_night
	data = p_data
	rumor_heard = night.flags.has("rumor:%s:%d" % [data.id, night.day])
	if data.building("junk_stall").size() > 0:
		var pool: Array[String] = JUNK_POOL.duplicate()
		for i in mini(night.rules.junk_count, pool.size()):
			var res: String = pool.pop_at(night.rng.randi_range(0, pool.size() - 1))
			junk.append({"res": res, "price": night.rng.randi_range(night.rules.junk_price_min, night.rules.junk_price_max), "sold": false})


## 호감 0~100: 드워프는 C-099 드워프 호감 그대로, 다른 마을은 자리마다 (20에서 시작)
func favor() -> int:
	return night.village_favor(data.id)


func occupied() -> bool:
	return night.flags.has("occupied:" + data.id)


func hostile() -> bool:
	return night.village_hostile(data.id)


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
	return night._item_name(res)


func _gold_why(price: int) -> String:
	return "" if _gold() >= price else "오늘 밤 모은 금화 %d 필요" % price


func _gifted() -> bool:
	return night.favor_gifted if data.race == "dwarf" else night.flags.has("gifted:%s:%d" % [data.id, night.day])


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
		"elder_hall", "chief_tent", "boss_den", "confession":  # 우두머리: 대화 · 선물 · 의뢰
			list.append(_opt("talk", "이야기한다"))
			_gift_options(list)
			_quest_options(list)
			if bid == "confession":  # 망령 수도원 소문 (C-176): 숨은 자리 단서
				list.append(_opt("rumor", "망령의 속삭임을 듣는다 (+%d분)" % r.village_rumor_minutes, "오늘 밤엔 더 들을 소문이 없다" if rumor_heard else ""))
		"tavern", "shaman_hut":
			list.append(_opt("rumor", "소문을 듣는다 (+%d분)" % r.village_rumor_minutes, "오늘 밤엔 더 들을 소문이 없다" if rumor_heard else ""))
		"market", "trade_fire", "ossuary_market":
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
			list.append(_opt("refine", "마석 가공 대행: 마석 원석 2 + 금화 %d → 마석 1" % gold, why))
		"rune_room":
			list.append(_opt("rune", "무기에 룬 새기기", "아직 준비 중 (장비 화면에서, 다음 단계)"))
		"hunter_tent":
			list.append(_opt("hire", "늑대인간 사냥꾼 고용", "아직 준비 중 (사냥꾼 고용, 다음 단계)"))
		"moon_rite":
			var why: String = ""
			if int(night.flags.get("wolf_peace_until", -1)) >= night.day:
				why = "이미 달래 두었다 (%d일까지)" % int(night.flags.wolf_peace_until)
			elif night.blood_left() < r.moon_rite_blood:
				why = "영지 피 %d 필요" % r.moon_rite_blood
			list.append(_opt("moon_rite", "피 %d를 달에 바친다 (%d일 동안 서쪽 늑대 무리가 덮치지 않음)" % [r.moon_rite_blood, r.moon_rite_days], why))
		"junk_stall":
			for i in junk.size():
				var j: Dictionary = junk[i]
				list.append(_opt("junk:%d" % i, "%s 1 사기 (금화 %d)" % [_name(String(j.res)), _price(int(j.price))], "팔렸다" if bool(j.sold) else _gold_why(_price(int(j.price)))))
		"fence":
			for res: String in JUNK_POOL:
				if _have(res) > 0 and fence_price(res) > 0:
					list.append(_opt("fence:" + res, "%s 1 넘기기 (금화 %d, 상점보다 30%% 비쌈)" % [_name(res), fence_price(res)]))
			if list.is_empty():
				list.append(_opt("none", "넘길 물건이 없다 (오늘 밤 모은 마법 재료)", "없음"))
		"gamble_den":
			list.append(_opt("gamble", "금화 %d 걸기 (반반, +%d분)" % [r.gamble_bet, r.gamble_minutes], _gold_why(r.gamble_bet)))
		"map_seller":
			var why: String = "이미 샀다" if night.flags.has("map:goblin_den") else _gold_why(r.map_price)
			list.append(_opt("buy_map", "수상한 지도를 산다 (금화 %d)" % r.map_price, why))
		"bell_tower":
			var rung: bool = night.flags.has("bell:%d" % night.day)
			list.append(_opt("bell", "망령의 종을 울린다 (+%d분 · 내일 의심 −%d)" % [r.bell_minutes, r.bell_suspicion], "오늘 밤엔 이미 울렸다" if rung else ""))
		"abbot_room":
			list.append(_opt("abbot", "수도원장의 오래된 설계도를 받는다 (불안정한 포탈)", "이미 받았다" if night.flags.has("abbot_portal") else ""))
	return list


func _gift_options(list: Array[Dictionary]) -> void:
	if occupied() or _gifted():
		return
	var r: FieldRules = night.rules
	var gifts: Dictionary = {"gold": r.favor_gift_gold, "steel": r.favor_gift_steel} if data.race == "dwarf" else data.gifts
	for res: String in gifts:
		var n: int = int(gifts[res])
		list.append(_opt("gift:" + res, "선물: %s %d (호감 +%d)" % [_name(res), n, r.favor_gift], "" if _have(res) >= n else "오늘 밤 모은 %s %d 필요" % [_name(res), n]))


func _quest_options(list: Array[Dictionary]) -> void:
	var r: FieldRules = night.rules
	if data.race == "dwarf":
		if night.favor_quest_open and String(night.pins.get(r.favor_quest_site, {}).get("kind", "")) != "dwarf_quest" and not night.favor_quest_done:
			list.append(_opt("quest", "의뢰를 받는다: 깊은 갱도의 정예 광물 짐승 (+%d분, 호감 +%d)" % [r.village_quest_minutes, r.favor_quest]))
		return
	if data.quest.is_empty() or occupied() or night.flags.has("quest_done:" + data.id) or String(night.pins.get(String(data.quest.site), {}).get("village_quest", "")) == data.id:  # 마을마다 한 번 (C-141)
		return
	var why: String = ""
	if favor() < 30:
		why = "호감 30 필요"
	list.append(_opt("quest", "의뢰를 받는다: %s (+%d분, 호감 +%d)" % [String(data.quest.get("title", "의뢰")), r.village_quest_minutes, r.favor_quest], why))


## 고른 일 → 한 줄 (기록 · 창에)
func act(bid: String, option: String) -> String:
	var found: Array = options(bid).filter(func(o: Dictionary) -> bool: return o.id == option)
	if found.is_empty() or not bool(found[0].enabled):
		return ""
	var r: FieldRules = night.rules
	var text: String = ""
	if option == "talk":
		text = _talk()
	elif option.begins_with("gift:"):
		var res: String = option.trim_prefix("gift:")
		var n: int = r.favor_gift_gold if res == "gold" and data.race == "dwarf" else (r.favor_gift_steel if data.race == "dwarf" else int(data.gifts[res]))
		night._add_loot(res, -n)
		if data.race == "dwarf":
			night.favor_gifted = true
		else:
			night.flags["gifted:%s:%d" % [data.id, night.day]] = true
		night.village_favor_add(data.id, r.favor_gift, "선물", true)
		text = "선물을 건넸다. 우두머리가 냄새를 맡고 고개를 끄덕인다."
	elif option == "quest":
		night._spend(r.village_quest_minutes)
		if data.race == "dwarf":
			night.take_dwarf_quest()
		else:
			night.place_village_quest(data)
		text = "의뢰를 받았다. 지도에 의뢰 핀이 생겼다."
	elif option == "rumor":
		night._spend(r.village_rumor_minutes)
		rumor_heard = true
		night.flags["rumor:%s:%d" % [data.id, night.day]] = true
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
	elif option == "buy:steel":
		night._add_loot("gold", -_price(r.favor_steel_price))
		night._add_loot("steel", 1)
		night.steel_bought += 1
		text = "강철 한 덩이를 샀다. (금화 −%d)" % _price(r.favor_steel_price)
	elif option.begins_with("buy:"):
		var res: String = option.trim_prefix("buy:")
		var price: int = _price(int(data.market[res][0]))
		night._add_loot("gold", -price)
		night._add_loot(res, 1)
		text = "%s 1을 샀다. (금화 −%d)" % [_name(res), price]
	elif option.begins_with("sell:"):
		var res: String = option.trim_prefix("sell:")
		night._add_loot(res, -1)
		night._add_loot("gold", int(data.market[res][1]))
		text = "%s 1을 팔았다. (금화 +%d)" % [_name(res), int(data.market[res][1])]
	elif option == "refine":
		night._add_loot("mana_ore", -2)
		night._add_loot("gold", -_price(r.village_refine_gold))
		night._add_loot("mana_stone", 1)
		text = "대장장이가 원석 두 덩이를 갈아 맑은 마석 하나를 내민다."
	elif option == "moon_rite":
		night._pay_blood(r.moon_rite_blood)
		night.flags["wolf_peace_until"] = night.day + r.moon_rite_days
		text = "피가 달빛에 검게 빛난다. 숲 저편의 울음이 잦아든다. (%d일까지 늑대 무리가 덮치지 않음)" % (night.day + r.moon_rite_days)
	elif option.begins_with("junk:"):
		var j: Dictionary = junk[int(option.get_slice(":", 1))]
		night._add_loot("gold", -_price(int(j.price)))
		night._add_loot(String(j.res), 1)
		j.sold = true
		text = "고블린이 %s 던져 준다. 「반품 없어!」" % BattleTypes.josa(String(_name(String(j.res))), "을", "를")
	elif option.begins_with("fence:"):
		var res: String = option.trim_prefix("fence:")
		night._add_loot(res, -1)
		night._add_loot("gold", fence_price(res))
		text = "장물아비가 %s 품에 넣는다. (금화 +%d)" % [BattleTypes.josa(String(_name(res)), "을", "를"), fence_price(res)]
	elif option == "gamble":
		night._spend(r.gamble_minutes)
		if night.rng.randf() < 0.5:
			night._add_loot("gold", r.gamble_bet)
			text = "주사위가 웃었다. (금화 +%d)" % r.gamble_bet
		else:
			night._add_loot("gold", -r.gamble_bet)
			text = "고블린들이 낄낄댄다. (금화 −%d)" % r.gamble_bet
	elif option == "buy_map":
		night._add_loot("gold", -r.map_price)
		night.reveal_hidden("goblin_den")  # 숨은 칸이 드러남 (C-176)
		night.flags["map:goblin_den"] = true
		text = "기름 얼룩투성이 지도. 상단 큰길 근처에 동그라미가 쳐져 있다."
	elif option == "bell":
		night._spend(r.bell_minutes)
		night.flags["bell:%d" % night.day] = true
		night.suspicion_cut += r.bell_suspicion
		text = "소리 없는 종이 울린다. 마을 사람들이 오늘 밤 일을 조금 잊는다. (내일 의심 −%d)" % r.bell_suspicion
	elif option == "abbot":
		night.flags["abbot_portal"] = true
		night._blueprint("portal")
		text = "수도원장의 망령이 누런 양피지를 내민다. 「돌문의 설계도요. 우리는 더 갈 곳이 없으니.」"
	if text != "":
		night.message.emit(text)
		night.changed.emit()
	return text


func _talk() -> String:
	if occupied():
		return "우두머리가 이를 악물고 고개를 숙인다. 「…영주님.」"
	var f: int = favor()
	var lines: Dictionary = {
		"dwarf": ["장로가 팔짱을 낀다. 「볼일만 보고 가시오.」", "장로가 수염을 쓰다듬는다. 「인간 영주치곤 말이 통하는군.」", "장로가 맥주잔을 들어 보인다. 「우리 갱도의 친구로군.」"],
		"were": ["족장이 코를 찡그린다. 「피 냄새가 난다, 인간.」", "족장이 이를 드러내고 웃는다. 「사냥은 잘 되나?」", "족장이 어깨를 두드린다. 「같이 달을 보자.」"],
		"goblin": ["두목이 금니를 번쩍인다. 「살 거 아니면 꺼져.」", "두목이 손을 비빈다. 「단골 대접 해 주지.」", "두목이 귓속말한다. 「너한텐 특별히… 반값은 아니고.」"],
		"wraith": ["망령이 대답하지 않는다. 촛불만 흔들린다.", "망령이 속삭인다. 「우리도 한때는 기도했지.」", "망령이 고개를 숙인다. 「당신도 우리처럼 잠들지 못하는군.」"],
	}
	var set: Array = lines.get(data.race, lines.dwarf)
	return String(set[2 if f >= 70 else (1 if f >= 30 else 0)])
