class_name NightSites
extends RefCounted
## 핀 · 빈 칸에서 하는 일: 고를 수 있는 것(pin_options) · 하기(act) · 거점 · 마을 · 작은 일과 그 보상. NightMapLogic이 하나 들고 있음 (night.site_work).


## 전투로 넘어가 화면이 바뀌는 답 (알림을 따로 안 띄움)
const BUSY: Array[String] = ["전투!", "결전!", "들켰다!"]

var _night: WeakRef


func _init(night: NightMapLogic) -> void:
	_night = weakref(night)


func _n() -> NightMapLogic:
	return _night.get_ref() as NightMapLogic


## 장로 회관에서 드워프 의뢰를 받음 → 깊은 갱도에 의뢰 핀
func take_dwarf_quest() -> void:
	var night: NightMapLogic = _n()
	night.pins_maker.place_dwarf_quest([])
	night.changed.emit()


func _village_options(pin: Dictionary, options: Array[Dictionary]) -> void:
	var night: NightMapLogic = _n()
	var data: VillageData = night.village_data(night.site)
	var dwarf: bool = night.village_dwarf(night.site)
	if bool(pin.get("occupy", false)) and int(pin.get("index", 0)) > 0 and int(pin.index) < (pin.battles as Array).size():  # 점령 전투 이어서
		options.append(_option("fight", "점령: 다음 전투 (%d/%d)" % [int(pin.index) + 1, (pin.battles as Array).size()]))
		options.append(_option("leave", "물러난다 (점령 실패 · 적대 그대로)"))
		return
	var raid_gain: String = "드워프 %d명 · 호감 %d" % [night.rules.abduct_force, night.rules.favor_loot] if dwarf else night.loot_text(data.raid_loot if data != null else {})
	if night.village_hostile(night.site):
		var raid: Dictionary = _option("raid", "습격한다 (전투 · %s)" % raid_gain)
		if not night.village_raid_ready(night.site):
			raid.enabled = false
			raid.reason = "이미 털었음"
		options.append(raid)
		if data != null:
			options.append(_option("occupy", "점령한다 (한 전투에 웨이브 %d · 이기면 내 마을%s)" % [data.occupy_battles.size(), ""]))
		options.append(_option("pass", "지나간다"))
		return
	var vid: String = night.village_id(night.site)
	options.append(_option("enter_village", "마을로 들어간다" + (" (내 마을)" if night.flags.has(Flags.OCCUPIED + vid) else "")))
	if night.pins_maker.side_miner_due():  # 광부의 지도 3단계 (C-141)
		options.append(_option("miner_give", "✦ 광부의 몫을 동생에게 준다"))
		options.append(_option("miner_keep", "✦ 몫을 다 가진다"))
	if night.base_open(night.site):
		_base_open_options(options)
	elif night.can_link(night.site):  # C-335: 마을 안의 포탈을 누름
		options.append({"id": "base_info", "label": "포탈 꺼짐 — 마을 안의 포탈을 누르면 성과 이어짐", "enabled": false, "reason": "마을로 들어가서"})
	elif night.gate_broken_here(night.site):
		options.append({"id": "base_info", "label": "포탈 꺼짐 — 영지에서 성의 포탈부터 고쳐야 이어짐", "enabled": false, "reason": "성의 포탈이 부서짐"})
	else:  # 포위 · 반격으로 닫힘 (C-119)
		options.append({"id": "base_info", "label": "포탈 닫힘 — %d일 밤까지" % int(night.flags.get(Flags.BASE_CLOSED + night.site, 0)), "enabled": false, "reason": "며칠 뒤 다시 열림"})
	if not night.flags.has(Flags.OCCUPIED + vid):
		if dwarf:
			options.append(_option("charm", "매혹해 데려온다 (드워프 %d명 · 영주 HP %d%% · 적대가 됨)" % [night.rules.abduct_charm, night.rules.abduct_hp_pct]))
			options.append(_option("force", "힘으로 끌고 온다 (전투 · %s · 적대가 됨)" % raid_gain))
		elif not night.flags.has(Flags.ACT2):  # 2막: 이웃이 된 (될) 땅의 마을은 안 텀
			options.append(_option("force", "습격한다 (전투 · %s · 적대가 됨)" % raid_gain))
	options.append(_option("pass", "지나간다"))


## 부탁 핀에서 고를 것 (C-322): 데이터의 choices. 재료가 모자란 줄은 흐리게 + 까닭
func _task_options(pin: Dictionary, options: Array[Dictionary]) -> void:
	_choice_options(pin, "choices", "task:", options)


## 데이터의 고르기 줄들 (key = choices 도착해서 · after 이긴 뒤) → 값 · 시간 · 얻는 것 · 호감을 괄호에
func _choice_options(pin: Dictionary, key: String, prefix: String, options: Array[Dictionary]) -> void:
	var night: NightMapLogic = _n()
	for c: Dictionary in night.village_data(String(pin.village_quest)).quest.get(key, []):
		var parts: PackedStringArray = []
		var why: PackedStringArray = []
		if bool(c.get("fight", false)):
			var foe: Dictionary = pin.duplicate()
			foe.kind = String(night.village_data(String(pin.village_quest)).quest.kind)
			var skulls: String = NightMapLogic.danger_text(night.fight.danger(foe))
			parts.append("전투" + (" " + skulls if skulls != "" else ""))
		var cost: Dictionary = c.get("cost", {})
		for res: String in cost:
			parts.append("%s %d" % [night.item_name(res), int(cost[res])])
			if int(night.loot.get(res, 0)) < int(cost[res]):
				why.append("%s %d 필요 · 지금 %d" % [night.item_name(res), int(cost[res]), int(night.loot.get(res, 0))])
		if int(c.get("minutes", 0)) > 0:
			parts.append("+%d분" % int(c.minutes))
		if c.has("hint"):
			parts.append(String(c.hint))
		if c.has("gain"):
			parts.append(night.loot_text(c.gain))
		if int(c.favor) != 0:
			parts.append("호감 %+d" % int(c.favor))
		var o: Dictionary = _option(prefix + String(c.id), "%s (%s)" % [String(c.label), " · ".join(parts)])
		o.enabled = why.is_empty()
		o.reason = " · ".join(why)
		options.append(o)


## 부탁에서 하나를 고름 (C-322): 전투면 핀을 그 종류로 바꿔 싸움 (지면 되돌림), 아니면 값을 치르고 바로 끝
func _pick_task(pin: Dictionary, id: String) -> String:
	var night: NightMapLogic = _n()
	var vid: String = String(pin.village_quest)
	var quest: Dictionary = night.village_data(vid).quest
	var c: Dictionary = night.village_data(vid).quest_choice(id)
	if c.is_empty():
		return ""
	if bool(c.get("fight", false)):
		pin.kind = String(quest.kind)
		pin.vq = id
		return act("fight")
	for res: String in c.get("cost", {}):
		if int(night.loot.get(res, 0)) < int(c.cost[res]):
			return ""
	for res: String in c.get("cost", {}):
		add_loot(res, -int(c.cost[res]))
	for res: String in c.get("gain", {}):
		add_loot(res, int(c.gain[res]))
	night.spend(int(c.get("minutes", 0)))
	pin.erase("village_after")
	finish_pin(pin)
	village_quest_done(vid, id)
	return String(c.get("text", ""))


## 자애 · 공포의 10일 옆길에서 이긴 뒤 고름 (FinalePlan.road_after)
func _pick_road(pin: Dictionary, id: String) -> String:
	var night: NightMapLogic = _n()
	var kind: String = String(pin.road_after)
	var fx: Dictionary = (FinalePlan.road_rules()[kind].after as Dictionary).get(id, {})
	if fx.is_empty():
		return ""
	night.flags[Flags.ROAD10_END] = id
	if int(fx.get("suspicion", 0)) > 0:
		night.suspicion += int(fx.suspicion)
	else:
		night.suspicion_cut -= int(fx.get("suspicion", 0))
	if fx.has("blood"):
		night.gain_drink(int(fx.blood))
	pin.erase("road_after")
	finish_pin(pin)
	var text: String = String(FinalePlan.PREP_TEXT[kind].after[id][1])
	night.notes.append(text)
	return text


## 2막: 그 땅의 동료를 만나 약속하고 새 스킬을 받음 (합류는 Act2Plan.meet, 런이 신호를 받아)
func meet_mate(realm: String) -> void:
	var night: NightMapLogic = _n()
	if night.flags.has(Flags.ACT2_MET + realm):
		return
	night.flags[Flags.ACT2_MET + realm] = night.day  # 만난 날: 다음 아침에 첫 만남 장면 (날이 없는 옛 저장에는 안 나옴)
	night.recruited.emit("land:" + realm)
	night.message.emit(String(Act2Plan.land(realm).mate.said))


## 2막 결판: 주인을 이긴 자리에서 점령 · 동맹
func _pick_land(pin: Dictionary, how: String) -> String:
	var night: NightMapLogic = _n()
	var realm: String = String(pin.land_after)
	if not Act2Plan.after_options(night.flags, realm).any(func(o: Dictionary) -> bool: return String(o.id) == "land:" + how and bool(o.enabled)):
		return ""
	pin.erase("land_after")
	finish_pin(pin)
	var text: String = Act2Plan.choose(night.flags, realm, how)
	night.path_cache.clear()
	night.notes.append(text)
	return text


## 마을 의뢰를 마침 (한 번뿐): 호감 + · 망령 수도원은 숨은 자리 단서 (잠든 성자의 묘, C-176)
## result = 고른 것 (C-322, flags "vq:<마을>"): 호감은 그 값으로, 포탈은 호감과 상관없이 열림
func village_quest_done(vid: String, result: String = "") -> void:
	var night: NightMapLogic = _n()
	night.flags[Flags.QUEST_DONE + vid] = true  # 마을마다 한 번 (C-141)
	if vid == "dwarf_village":
		night.favor_quest_done = true
	if night.village_data(vid).quest.has("dawn"):  # 다음 새벽 영지에서 고를 일 (C-322 반지)
		night.flags[Flags.RING + "pending"] = true
	var c: Dictionary = night.village_data(vid).quest_choice(result)
	if not c.is_empty():
		night.flags[Flags.VQ + vid] = result
	night.village_favor_add(vid, int(c.get("favor", night.rules.favor_quest)), "부탁" if not c.is_empty() else "의뢰", true)
	if not night.village_hostile(vid):
		night.deed_base(night.village_site(vid))
	if vid != "wraith_abbey":
		return
	night.reveal_hidden("saint_tomb", "망령이 속삭인다. " + String(NightMapLogic.HIDDEN.saint_tomb.rumor))  # 숨은 자리 단서 (C-176)


const ROAD_FIRE_LINE: String = "순찰병이 두고 간 불이 꺼져 간다. 그 곁에서 숨을 골랐다. 큰길 너머로 망치 소리가 들린다. 교수대를 고치는 소리다. 이 밤중에, 부지런하기도 하지. (모두 HP 가득)"


func _breath_option() -> Dictionary:
	if _n().pin_here().has("road_fire"):
		return _option("breath", "숨 고르기 (+%d분 · 모두 HP 가득, 한 번)" % NightMapLogic.BREATH_MINUTES)
	return _option("breath", "숨 고르기 (+%d분 · 영주 · 하겐 HP 가득, 한 번)" % NightMapLogic.BREATH_MINUTES)


func take_tutorial_clue(pin: Dictionary) -> String:
	var night: NightMapLogic = _n()
	var i: int = clampi(int(pin.get("tclue", 1)), 1, NightMapLogic.TUTORIAL_CLUES.size())
	night.flags[Flags.CLUE + "west_tutorial:%d" % i] = true
	var n: int = night.tutorial_clue_count()
	var text: String = "%s (흔적 %d/%d)" % [NightMapLogic.TUTORIAL_CLUES[i - 1] if not (i == 3) else NightMapLogic.OATH_CLUE, n, NightMapLogic.TUTORIAL_CLUES.size()]
	if n >= NightMapLogic.TUTORIAL_CLUES.size() and night.fang_too_early():
		text += " — 굴을 찾았다. 서 5칸, 잿빛 송곳니의 집이다."
	elif n >= NightMapLogic.TUTORIAL_CLUES.size():
		text += " — 굴이 열렸다! 서 5칸의 잿빛 송곳니가 기다린다."
	elif i == 1:
		text += " — 지도 서쪽의 회색 ♛이 그놈의 굴이다."
	return text


func take_clue(pin: Dictionary) -> String:
	var night: NightMapLogic = _n()
	var at: String = night.pin_site(pin)
	var realm: String = night.site_realm(at)
	var i: int = int(pin.get("clue", 1))
	night.flags[Flags.CLUE + "%s:%d" % [realm, i]] = true
	var n: int = night.clue_count(realm)
	var texts: Array = NightMapLogic.CLUE_TEXT.get(realm, [])
	var text: String = "%s (흔적 %d/%d)" % [String(texts[i - 1]) if i - 1 < texts.size() else "흔적을 찾았다.", n, night.rules.clue_need]
	if n >= night.rules.clue_need:
		var gate: Array[String] = night.map.sites_by_role("gate", realm)
		var who: String = String(((night.map.strong as Dictionary).get(gate[0], {}) as Dictionary).get("name", "문지기")) if not gate.is_empty() else "문지기"
		text += " — %s의 자리가 열렸다! 이제 아무 밤에나 도전할 수 있다." % who
	return text


## 글 창 선택 효과 「서브」: "id:start" · "id:pass" · "id:bad" (C-141)
func _side_choice(pin: Dictionary, value: String) -> String:
	var night: NightMapLogic = _n()
	var id: String = value.get_slice(":", 0)
	var what: String = value.get_slice(":", 1)
	match what:
		"start":
			night.flags[Flags.SIDE + "%s:start" % id] = night.day
			pin.side = id
			pin.sstep = 0
			if id == NightMapLogic.SIDE_WOLF:  # 덫을 풀어 줌 → 달의 문 단서 (C-176)
				night.reveal_hidden("moon_gate", "늑대인간 사냥꾼이 이를 악문다. 「…달빛 빈터. 자정에 가 봐라.」")
			return "✦ 새 이야기"
		"pass":
			night.flags[Flags.SIDE + "%s:pass" % id] = int(night.side_of(id).get("passes", 0)) + 1
			return "✦ 다른 밤에 다시 만날지도 모른다" if int(night.flags[Flags.SIDE + "%s:pass" % id]) < 2 else "✦ 지나침"
		"bad":
			night.flags[Flags.SIDE + "%s:bad" % id] = night.day
			return "✦ 끝 (먹음)"
	return ""


## 설계도 (C-054): 그 장소의 설계도 (이미 받은 건 RunState가 무작위로 바꿈)
func blueprint(id: String) -> void:
	var night: NightMapLogic = _n()
	night.specials.append({"type": "blueprint", "id": id})
	night.message.emit("설계도를 찾았다!")


## 도착한 핀에서 고를 수 있는 것: [{id, label, enabled, reason}]. 핀이 없으면 []
func pin_options() -> Array[Dictionary]:
	var night: NightMapLogic = _n()
	var options: Array[Dictionary] = []
	var pin: Dictionary = night.pin_here()
	if pin.is_empty() or night.returned or night.is_waiting_battle():
		return options
	if pin.has("village_after"):  # 부탁 전투를 이긴 자리 (C-322): 꼭 하나를 고름
		_choice_options(pin, "after", "after:", options)
		return options
	if pin.has("land_after"):
		return Act2Plan.after_options(night.flags, String(pin.land_after))
	if pin.kind == "land_open":
		options.append(_option("land_wait", "문을 붙잡고 기다린다"))
		return options
	if pin.has("road_after"):
		for row: Dictionary in FinalePlan.road_after(String(pin.road_after)):
			options.append(_option("road:" + String(row.id), String(row.label)))
		return options
	if pin.has("hidden_reward") and int(pin.get("index", 0)) == 0 and night.hidden_lock_reason(String(pin.hidden_reward)) != "":  # 숨은 자리 여는 조건 (C-176)
		var why: String = night.hidden_lock_reason(String(pin.hidden_reward))
		options.append({"id": "locked", "label": why, "enabled": false, "reason": why})
		options.append(_option("pass", "물러난다"))
		return options
	if pin.kind == "convoy" and bool(pin.get("freed", false)):  # 경비를 쓰러뜨린 호송대
		options.append(_option("free", "풀어 준다 (내일 영지민 +%d)" % night.rules.convoy_residents))
		options.append(_option("drink", "피를 마신다 (피 +%d · 내일 의심 +%d)" % [night.blood_gain(night.rules.convoy_blood), night.rules.convoy_suspicion] if NightMapLogic.blood_share(night.rules) > 0.0 else "피를 마신다 (내일 의심 +%d)" % night.rules.convoy_suspicion))
		return options
	var lock: String = night.strong_lock_reason(night.site) if String(pin.kind) in ["boss", "core"] else ""  # 강한 몹 · 핵심부 (C-119)
	if lock != "":
		options.append({"id": "locked", "label": "잠김: " + lock, "enabled": false, "reason": lock})
		options.append(_option("pass", "물러난다"))
		return options
	if pin.kind == "core":
		if not bool(pin.get("finale_started", false)):
			var realm: String = night.site_realm(night.site)
			options.append(_option("finale", "결전을 벌인다"))
			var surrender: Dictionary = _option("surrender", "항복을 권한다")
			if night.surrender_block(realm) != "":
				surrender.enabled = false
				surrender.reason = night.surrender_block(realm)
			options.append(surrender)
			options.append(_option("pass", "물러난다"))
		else:
			options.append(_option("fight", "결전: %s (%d/%d)" % [["성벽", "안뜰", "영주"][clampi(int(pin.index), 0, 2)], int(pin.index) + 1, (pin.battles as Array).size()]))
		return options
	if pin.kind == "side" and pin.has("side_clue"):  # 척후의 흔적 (C-141)
		options.append(_option("side_search", "흔적을 살핀다 (+%d분)" % night.rules.clue_search_minutes))
		options.append(_option("pass", "지나간다"))
		return options
	if pin.kind == "trap_box":  # 남작의 덫 (C-137): 살펴 치움 (전투 없음)
		options.append(_option("inspect_box", "상자를 살펴 치운다 (+%d분)" % night.rules.trap_box_minutes))
		options.append(_option("pass", "지나간다"))
		return options
	if pin.kind == "clue" and not night.is_battle_pin(pin):
		options.append(_option("search", "흔적을 살핀다 (+%d분)" % night.rules.clue_search_minutes))
		options.append(_option("pass", "지나간다"))
		return options
	if night.is_battle_pin(pin):
		_battle_options(pin, options)
	else:
		_quiet_options(pin, options)
	return options


## 전투 핀: 싸운다 · 다음 웨이브 · 떠나기
func _battle_options(pin: Dictionary, options: Array[Dictionary]) -> void:
	var night: NightMapLogic = _n()
	var index: int = int(pin.index)
	var left: int = (pin.battles as Array).size() - index
	if index == 0:  # 도착하면 곧장 전투라 보통은 안 보임 (중단 저장에서 이어 왔을 때만)
		options.append(_option("fight", String(pin.fight_label)) if pin.has("fight_label") else _option("fight", "전투" + (" (웨이브 %d)" % (pin.battles as Array).size() if (pin.battles as Array).size() > 1 and pin.kind == "siege" else "")))
		if night.can_instant(pin):  # 즉결 (C-163): 도착 → [싸운다] / [즉결]
			if not pin.has("fight_label"):
				options[-1].label = String(options[-1].label).replace("전투", "싸운다")
			options.append(_option("instant", NightMapLogic.INSTANT_LABEL))
		return
	elif left > 0:
		match String(pin.kind):
			"siege":
				options.append(_option("fight", "다음 웨이브를 막는다 (%d/%d)" % [index + 1, (pin.battles as Array).size()]))
			_:
				options.append(_option("fight", "더 들어간다 (전투 %d/%d)" % [index + 1, (pin.battles as Array).size()]))
		if night.can_instant(pin):  # 즉결 (C-163)
			options.append(_option("instant", NightMapLogic.INSTANT_LABEL))
	if pin.kind == "fortress":  # 요새 안에서는 못 돌아감
		return
	if night.breath_ready():  # 서장 숨 고르기 (C-143): 구출에 이긴 자리에서 한 번
		options.append(_breath_option())
	options.append(_option("leave", "떠나기"))


## 싸우지 않는 핀: 종류별로 고를 것
func _quiet_options(pin: Dictionary, options: Array[Dictionary]) -> void:
	var night: NightMapLogic = _n()
	match String(pin.kind):
		"breath":  # 서장 숨 고르기 자리 (C-143, 구출 다음 밤부터)
			if night.breath_ready():
				options.append(_breath_option())
			options.append(_option("pass", "지나간다"))
		"black_cart":  # 어둠의 상인 (C-099)
			options.append(_option("cart", "마차에 들른다 (+%d분)" % night.rules.dark_visit_minutes if not night.cart_visited else "마차를 다시 본다"))
			options.append(_option("leave", "떠나기"))
		"rescue_wait":  # 구출 조건이 모자람 (C-099)
			options.append({"id": "wait", "label": "모자람: " + String(pin.get("need", "")), "enabled": false, "reason": String(pin.get("need", ""))})
			options.append(_option("leave", "떠나기"))
		"traveler", "event", "lost", "grave", "trap", "side":
			var ev: NightEventData = event(pin.event)
			if ev == null:
				options.append(_option("leave", "떠나기"))
				return
			var longest: int = 0
			for c: Dictionary in ev.choices:
				longest = maxi(longest, int(c.minutes))
			for i in ev.choices.size():
				var c: Dictionary = ev.choices[i]
				var label: String = String(c.text) + (" (+%d분)" % int(c.minutes) if int(c.minutes) > 0 else "")
				var reason: String = ""
				var blood_cost: int = -night.staged((c.effects as Dictionary).get("blood", 0))
				if blood_cost > 0 and night.blood_left() < blood_cost:  # 내는 피는 영지 피로 (C-321)
					reason = "영지 피 %d 필요" % blood_cost
				var choice: Dictionary = {"id": "choice:%d" % i, "label": label, "enabled": reason == "", "reason": reason}
				if ev.must_choose and not (c.effects as Dictionary).has("battle") and int(c.minutes) == longest and night.minutes + longest + night.home_minutes() > night.night_length:  # C-310: 못 피하니 미리 알림 (가장 오래 걸리는 「숨는다」)
					choice.note = NightMapLogic.CHOICE_DAWN_NOTE
				options.append(choice)
			if not ev.must_choose and not ev.choices.any(func(ch: Dictionary) -> bool: return String(ch.text).contains("지나간다")):
				options.append(_option("pass", "지나간다"))  # 시간 안 듦 · 핀 끝 (C-110). 꼭 골라야 하는 이벤트엔 없음 (C-310)
		"gather":
			for entry in gather_list():
				var item: String = entry.get_slice(":", 0)
				var amount: int = gather_amount(item, int(entry.get_slice(":", 1)))
				options.append(_option("gather:" + item, "%s × %d (+%d분)%s" % [night.item_name(item), amount, night.rules.gather_minutes, _gather_note(item, amount)]))
			options.append(_option("pass", "지나간다"))  # C-110
		"treasure":
			options.append(_option("open", "상자를 연다"))
		"twig_small", "twig_good", "twig_great":
			options.append(_option("open", "길 끝을 살펴본다"))
		"base":
			_base_options(pin, options)
		"spring":
			options.append(_option("spring", "샘물을 마신다 (파티 HP %d%%, +%d분)" % [night.rules.spring_heal_pct, night.rules.spring_minutes]))
			options.append(_option("leave", "떠나기"))
		"altar":
			var offer: Dictionary = _option("altar", "피 %d를 바친다 (파티 HP 가득)" % night.rules.altar_blood)
			if night.blood_left() < night.rules.altar_blood:
				offer.enabled = false
				offer.reason = "영지 피 %d 필요" % night.rules.altar_blood
			options.append(offer)
			options.append(_option("leave", "떠나기"))
		"peddler":
			var buy: Dictionary = _option("buy", "회복약을 산다 (금화 %d)" % night.rules.peddler_gold)
			if int(night.loot.get("gold", 0)) < night.rules.peddler_gold:
				buy.enabled = false
				buy.reason = "오늘 밤 모은 금화 %d 필요" % night.rules.peddler_gold
			options.append(buy)
			var plan: Dictionary = _option("plan", "설계도를 산다 — 장인의 공방 (금화 %d)" % night.rules.peddler_blueprint_gold)
			if int(night.loot.get("gold", 0)) < night.rules.peddler_blueprint_gold:
				plan.enabled = false
				plan.reason = "오늘 밤 모은 금화 %d 필요" % night.rules.peddler_blueprint_gold
			if night.blueprints_owned.has("artisan_workshop") or night.specials.any(func(sp: Dictionary) -> bool: return String(sp.get("type", "")) == "blueprint" and String(sp.get("id", "")) == "artisan_workshop"):
				plan.enabled = false
				plan.reason = "이미 가진 설계도"
			if not TerritoryLogic.build_hidden("artisan_workshop"):  # 숨긴 건물의 설계도는 안 팖 (C-330)
				options.append(plan)
			options.append(_option("leave", "떠나기"))
		"scout":
			options.append(_option("scout", "몰래 정찰한다 (+%d분, %d%% 들킴)" % [night.rules.scout_minutes, roundi(night.rules.scout_caught * 100)]))
			options.append(_option("leave", "떠나기"))
		"abduct":  # 종족 마을 (C-112 ⑤): 들어가기 · 빼 오기 / 적대면 습격 · 점령. 선물 · 강철은 마을 안 건물로
			_village_options(pin, options)
		"village_task":  # 마을의 부탁 (C-322)
			_task_options(pin, options)
			options.append(_option("pass", "지나간다"))


## 포탈 거점 핀 (C-117): 닫힘 = 마을 일 하나 (자리의 task: 선물 · 의뢰 · 짧은 전투) / 열림 = 쉬기 · 회복약 · 밤 끝
func _base_options(pin: Dictionary, options: Array[Dictionary]) -> void:
	var night: NightMapLogic = _n()
	if night.base_open(night.site):
		_base_open_options(options)
		options.append(_option("pass", "지나간다"))
		return
	if night.can_link(night.site):  # 마을 일은 풀었고 포탈만 남음 (C-335)
		options.append(_option("link_portal", "빛나는 포탈을 누른다 (성과 이어짐)"))
		options.append(_option("pass", "지나간다"))
		return
	if night.gate_broken_here(night.site) and night.flags.has(Flags.BASE_READY + night.site):  # 마을 일은 풀었지만 성의 포탈이 부서짐
		options.append({"id": "base_info", "label": "포탈을 누른다", "enabled": false, "reason": "성의 포탈부터 고쳐야 함"})
		options.append(_option("pass", "지나간다"))
		return
	var town: Dictionary = SmallVillageData.of(night.site)
	match String(night.map.site(night.site).get("task", "quest")):
		"kiln", "toll", "regrave", "quiet":  # 14칸 마을 (C-322): 여는 법이 저마다
			for way: Dictionary in town.ways:
				if (String(way.get("alarm", "")) == "none" and night.alarm > 0) or (String(way.get("alarm", "")) == "loud" and night.alarm == 0):
					continue
				options.append(_way_option(pin, way))
		"gift":
			var gift: Dictionary = _option("base_gift", "선물을 건넨다 (금화 %d) — 포탈을 이을 수 있음" % night.rules.base_gift_gold)
			if int(night.loot.get("gold", 0)) < night.rules.base_gift_gold:
				gift.enabled = false
				gift.reason = "오늘 밤 모은 금화 %d 필요" % night.rules.base_gift_gold
			options.append(gift)
		"fight":
			options.append(_option("base_fight", "진지를 친다 (짧은 전투) — 이기면 포탈을 이을 수 있음"))
		_:
			var quest: Dictionary = _option("base_quest", "의뢰를 받는다 (+%d분) — 근처의 적을 쓰러뜨리면 포탈을 이을 수 있음" % night.rules.base_quest_minutes)
			if bool(pin.get("quest_taken", false)):
				quest.enabled = false
				quest.reason = "이미 받았다"
			options.append(quest)
	options.append(_option("pass", "지나간다"))


## 14칸 마을을 여는 한 가지 (C-322): fight 그 자리 전투 · work 시간 · pay 금화 · quest 근처 의뢰 · quiet 바로
func _way_option(pin: Dictionary, w: Dictionary) -> Dictionary:
	var night: NightMapLogic = _n()
	var note: String = {"fight": "전투", "work": "+%d분" % night.rules.town_work_minutes, "pay": "금화 %d" % night.rules.town_pay_gold, "quest": "+%d분 · 근처 전투" % night.rules.base_quest_minutes, "quiet": "경보 0"}[String(w.kind)]
	if String(w.kind) == "fight":
		var foe: Dictionary = pin.duplicate()
		foe.merge({"kind": "base_quest", "battles": [String(w.group)], "index": 0}, true)
		note = (note + " " + NightMapLogic.danger_text(night.fight.danger(foe))).strip_edges()
	var o: Dictionary = _option("way:" + String(w.id), "%s (%s) — 포탈을 이을 수 있음" % [String(w.label), note])
	if String(w.kind) == "pay" and int(night.loot.get("gold", 0)) < night.rules.town_pay_gold:
		o.enabled = false
		o.reason = "오늘 밤 모은 금화 %d 필요 · 지금 %d" % [night.rules.town_pay_gold, int(night.loot.get("gold", 0))]
	if String(w.kind) == "quest" and bool(pin.get("quest_taken", false)):
		o.enabled = false
		o.reason = "이미 받았다"
	return o


func _open_way(pin: Dictionary, id: String) -> String:
	var night: NightMapLogic = _n()
	var ways: Array = (SmallVillageData.of(night.site).ways as Array).filter(func(way: Dictionary) -> bool: return String(way.id) == id)
	if ways.is_empty() or night.base_open(night.site):
		return ""
	var w: Dictionary = ways[0]
	if not _way_option(pin, w).enabled:
		return ""
	match String(w.kind):
		"fight":
			return night.fight.fight_for_base(pin, String(w.group))
		"quest":
			night.spend(night.rules.base_quest_minutes)
			return night.pins_maker.place_base_quest(pin, String(w.group))
		"work":
			night.spend(night.rules.town_work_minutes)
		"pay":
			add_loot("gold", -night.rules.town_pay_gold)
	night.deed_base(night.site)
	return String(w.said)


## 열린 작은 마을에서 하룻밤에 한 번 (C-322, perk:<자리>:<날>)
func _perk_option(perk: Dictionary) -> Dictionary:
	var night: NightMapLogic = _n()
	var note: String = ""
	var why: String = ""
	match String(perk.id):
		"flour":
			note = "%s %d" % [night.item_name("flour"), night.rules.town_flour]
		"hammer":
			why = "경보가 없다" if night.alarm <= 0 else ""
			note = "지금 %d/%d" % [night.alarm, night.rules.alarm_max]
		"smuggle":
			note = "금화 %d → %s 1" % [night.rules.town_smuggle_gold, night.item_name(_smuggled())]
			if int(night.loot.get("gold", 0)) < night.rules.town_smuggle_gold:
				why = "오늘 밤 모은 금화 %d 필요 · 지금 %d" % [night.rules.town_smuggle_gold, int(night.loot.get("gold", 0))]
		"poster":
			note = "+%d분 · 내일 의심 −%d" % [night.rules.town_poster_minutes, night.rules.town_poster_suspicion]
		"trails":
			note = "가죽 %d → 안 보이는 자리 %d곳" % [night.rules.town_trap_hide, night.rules.scout_reveal]
			if int(night.loot.get("hide", 0)) < night.rules.town_trap_hide:
				why = "오늘 밤 모은 가죽 %d 필요 · 지금 %d" % [night.rules.town_trap_hide, int(night.loot.get("hide", 0))]
	if night.flags.has(Flags.PERK + "%s:%d" % [night.site, night.day]):
		why = "오늘 밤엔 이미 했다"
	var o: Dictionary = _option("perk", String(perk.label) + (" (%s)" % note if note != "" else ""))
	o.enabled = why == ""
	o.reason = why
	return o


## 뒷문 물건: 짝수 날 룬 돌 · 홀수 날 연금 기름
func _smuggled() -> String:
	var night: NightMapLogic = _n()
	return "rune_stone" if night.day % 2 == 0 else ActGoods.mat("alch_oil")


func _use_perk() -> String:
	var night: NightMapLogic = _n()
	var perk: Dictionary = SmallVillageData.of(night.site).get("perk", {})
	if perk.is_empty() or not night.base_open(night.site) or not _perk_option(perk).enabled:
		return ""
	night.flags[Flags.PERK + "%s:%d" % [night.site, night.day]] = true
	var text: String = String(perk.said)
	match String(perk.id):
		"smoke":
			night.smoke_ready = true
		"flour":
			add_loot("flour", night.rules.town_flour)
		"lamp":
			night.crypt_lamp = true
		"hammer":
			night.alarm -= 1
		"smuggle":
			add_loot("gold", -night.rules.town_smuggle_gold)
			add_loot(_smuggled(), 1)
		"poster":
			night.spend(night.rules.town_poster_minutes)
			night.suspicion_cut += night.rules.town_poster_suspicion
		"trails":
			add_loot("hide", -night.rules.town_trap_hide)
			text += " (모르던 자리 %d곳)" % night.scout_reveal()
	return text


## [쉬어 간다]의 HP %: 은 우물은 더 많이 (C-322)
func rest_pct() -> int:
	var night: NightMapLogic = _n()
	return night.rules.town_well_heal_pct if String(SmallVillageData.of(night.site).get("scene", "")) == "well" else night.rules.base_rest_heal_pct


## 열린 거점에서 할 수 있는 것 (마을 거점도 같이 씀)
func _base_open_options(options: Array[Dictionary]) -> void:
	var night: NightMapLogic = _n()
	var rest: Dictionary = _option("rest", "쉬어 간다 (파티 HP %d%%, +%d분)" % [rest_pct(), night.rules.base_rest_minutes])
	if night.base_rested:
		rest.enabled = false
		rest.reason = "오늘 밤엔 이미 쉬었다"
	options.append(rest)
	var perk: Dictionary = SmallVillageData.of(night.site).get("perk", {})
	if not perk.is_empty():
		options.append(_perk_option(perk))
	var buy: Dictionary = _option("base_buy", "회복약을 산다 (금화 %d)" % night.rules.peddler_gold)
	if int(night.loot.get("gold", 0)) < night.rules.peddler_gold:
		buy.enabled = false
		buy.reason = "오늘 밤 모은 금화 %d 필요" % night.rules.peddler_gold
	options.append(buy)
	options.append(_option("end_night", "여기서 밤을 끝낸다 (포탈로 성에)"))
	if night.portal_on:  # 다른 열린 거점으로 건너가기 (C-171)
		var hop: Dictionary = _option("portal_hop", "포탈로 건너간다 (0분)")
		if portal_hop_targets().is_empty():
			hop.enabled = false
			hop.reason = "건너갈 다른 열린 거점이 없다"
		options.append(hop)


## 성의 포탈이 서 있으면 (1레벨부터) 이은 마을끼리 마음대로 건너감
func set_portal_level(level: int) -> void:
	_n().portal_on = level > 0


## 건너갈 수 있는 열린 거점 (C-171): 지금 자리 말고 · 열림 · 오늘 밤 포위된 거점은 빼고 (문지기 안쪽 거점은 문지기를 잡아야 열리니 그대로)
func portal_hop_targets() -> Array[String]:
	var night: NightMapLogic = _n()
	var list: Array[String] = []
	for id: String in night.map.sites_by_role("base"):
		if id == night.site or not night.base_open(id) or not night.site_open(id):
			continue
		if id == night.siege_site and String(night.pin_at(id).get("kind", "")) == "siege":
			continue
		list.append(id)
	return list


## 건너가기를 할 수 있나: 성의 포탈 · 지금 자리가 성이나 열린 거점 · 갈 곳
func can_portal_hop() -> bool:
	var night: NightMapLogic = _n()
	var gate_here: bool = night.site == night.castle() or (night.site_role(night.site) == "base" and night.base_open(night.site))
	return night.portal_on and gate_here and not night.returned and not night.is_waiting_battle() and not portal_hop_targets().is_empty()


## 포탈로 건너감 (C-171): 0분 · 전투 없음 · 가운데 칸 일 없음. 도착한 거점 핀 창이 그대로 열림
func portal_hop(to: String) -> String:
	var night: NightMapLogic = _n()
	if not can_portal_hop() or not portal_hop_targets().has(to):
		return ""
	var text: String = night.arrive(to, 0, "포탈로 %s → %s (0분)" % [String(night.map.site(night.site).name), String(night.map.site(to).name)])
	night.arrive_pin()
	return text


## 채집 양: 갱도 칸 (ore, C-097)이면 철광석 × ore_gather_mult
func gather_amount(item: String, base: int, at: String = "") -> int:
	var night: NightMapLogic = _n()
	if at == "":
		at = night.site
	if item == ActGoods.mat("mana_ore") and bool(night.map.site(at).get("crystal", false)):  # 수정 동굴 ×3 (C-112)
		return base * night.rules.crystal_gather_mult
	if item in ["steel", "mana_ore"] and bool(night.map.site(at).get("ore", false)):
		return base * night.rules.ore_gather_mult
	return base


## 이 자리 채집 선택지 "자원:양" (C-320): 방향마다 다름 + 갱도 칸은 강철 · 마석 원석
func gather_list(at: String = "") -> PackedStringArray:
	var night: NightMapLogic = _n()
	if at == "":
		at = night.site
	var list: PackedStringArray = ActGoods.text(String(night.rules.gather_by_realm.get(night.site_realm(at), night.rules.gather_options))).split("|", false)
	if bool(night.map.site(at).get("ore", false)):
		for entry in ActGoods.text(night.rules.gather_ore_site).split("|", false):
			if not Array(list).any(func(e: String) -> bool: return e.get_slice(":", 0) == entry.get_slice(":", 0)):
				list.append(entry)
	return list


func _gather_note(item: String, amount: int) -> String:
	var night: NightMapLogic = _n()
	var note: String = String(night.gather_use.call(item, amount, int(night.loot.get(item, 0)))) if night.gather_use.is_valid() else ""
	return " · " + note if note != "" else ""


## 잔가지 칸 보너스 마법 재료 (C-112 · C-117): 그 구역 잔가지 칸의 핀을 이기거나 상자를 열면
func magic_site_bonus(at: String) -> void:
	var night: NightMapLogic = _n()
	if night.site_kind(at) != "twig":
		return
	var zone_id: String = String(night.map.site(at).get("zone", ""))
	for entry in ActGoods.text(night.rules.magic_site_bonus).split("|", false):
		var parts: PackedStringArray = entry.split(":")
		if parts.size() == 3 and parts[0] == zone_id:
			add_loot(parts[1], int(parts[2]))
			night.message.emit("%s +%d" % [night.item_name(parts[1]), int(parts[2])])


func _option(id: String, label: String) -> Dictionary:
	return {"id": id, "label": label, "enabled": true, "reason": ""}


## 이 선택에 붙는 짧은 손놀이 {kind, look} ({} = 없음): 고르기만 하던 일 가운데 손맛이 어울리는 것만
func hand_play(option: String) -> Dictionary:
	var night: NightMapLogic = _n()
	var pin: Dictionary = night.pin_here()
	var verb: String = option.get_slice(":", 0)
	match verb:
		"gather":
			var row: Array = HandPlay.GATHER.get(option.get_slice(":", 1), ["pick", "herb"])
			return {"kind": row[0], "look": row[1]}
		"open":
			return {"kind": "lock", "look": "chest"}
		"spring":
			return {"kind": "hold", "look": "spring"}
		"drink":
			return {"kind": "hold", "look": "blood"}
		"free":
			return {"kind": "tie", "look": "free"}
		"choice":
			var fx: Dictionary = choice_effects(option)
			if fx.has("captive"):
				return {"kind": "tie", "look": "bind"}
			if night.staged(fx.get("blood", 0)) > 0 and not String(pin.get("event", "")).begins_with("traveler_"):
				return {"kind": "hold", "look": "blood"}
	return {}


## 글 사건 선택지의 효과 ({} = 글 사건이 아님)
func choice_effects(option: String) -> Dictionary:
	var ev: NightEventData = event(String(_n().pin_here().get("event", "")))
	var i: int = int(option.get_slice(":", 1))
	return ev.choices[i].effects if ev != null and option.begins_with("choice:") and i < ev.choices.size() else {}


## 손놀이를 잘한 만큼 더 받는 것. 기본 양은 이미 받은 뒤라 덜 받는 일은 없음. 글 ("" = 없음)
func _skill_bonus(option: String, play: Dictionary, before: Dictionary, heal: int, skill: float) -> String:
	var night: NightMapLogic = _n()
	if play.is_empty() or skill < 0.5:
		return ""
	var share: float = night.rules.hand_play_bonus * skill
	if option == "spring":
		var more: int = roundi((night.party_heal_pct - heal) * share)
		night.party_heal_pct += more
		return "파티 HP +%d%%" % more
	var key: String = option.get_slice(":", 1) if option.begins_with("gather:") else ("blood" if String(play.look) == "blood" else "gold")
	var got: int = int(night.loot.get(key, 0)) - int(before.get(key, 0))
	if key == "blood":
		if got <= 0:
			return ""
		var drop: int = maxi(roundi(got * share), 1)
		night.gain_drink(drop)
		return "피 +%d" % drop
	var extra: int = maxi(roundi(got * share), 1) if got > 0 else roundi(night.rules.hand_play_gold * skill)
	add_loot(key, extra)
	return "%s +%d" % [night.item_name(key), extra]


## pin_options()의 id를 실행. skill = 손놀이 점수 0~1 (0 = 안 함 · 건너뜀). 결과 문장
func act(option: String, skill: float = 0.0) -> String:
	var play: Dictionary = hand_play(option) if skill > 0.0 else {}
	var before: Dictionary = _n().loot.duplicate()
	var heal: int = _n().party_heal_pct
	var text: String = _do(option)
	if text == "" or _n().is_waiting_battle():
		return text
	var more: String = _skill_bonus(option, play, before, heal, skill)
	if more != "":
		_n().message.emit("솜씨가 좋아 더 챙겼습니다: " + more)
		_n().changed.emit()
	return text


func _do(option: String) -> String:
	var night: NightMapLogic = _n()
	var pin: Dictionary = night.pin_here()
	if pin.is_empty() or night.returned or night.is_waiting_battle():
		return ""
	if pin.has("village_after") and not option.begins_with("after:"):
		return ""
	if pin.has("road_after") and not option.begins_with("road:"):
		return ""
	if pin.has("land_after") and not option.begins_with("land:"):
		return ""
	if option in ["pass", "leave"] and night.must_choose_event(pin) != null:  # C-310: 꼭 골라야 하는 이벤트는 그냥 못 지나감
		return ""
	var text: String = ""
	var verb: String = option.get_slice(":", 0)
	if option == "instant" and not night.can_instant(pin):  # 즉결 (C-163)
		return ""
	if option in ["fight", "instant"]:
		if int(pin.index) == 0 and pin.kind in NightMapLogic.DWARF_ANGRY and not bool(pin.get("raged", false)):
			pin.raged = true
			night.loot_favor(pin)
			if pin.kind in NightMapLogic.DWARF_KINDS:
				night.flags[Flags.LOOTED + night.site] = night.day
		night.fight.request_pin_battle(pin, option == "instant")
		return "전투!"
	elif verb in ["free", "drink", "spring", "altar", "buy", "plan", "scout"]:
		text = _act_pin(option, pin)
		if text == "" or BUSY.has(text):
			return text
	elif verb in ["charm", "force", "raid", "occupy", "task", "enter_village", "cart"]:
		text = _act_village(option, pin)
		if text == "" or BUSY.has(text):
			return text
	elif verb in ["link_portal", "base_gift", "base_quest", "base_fight", "way", "perk", "breath", "rest", "base_buy", "end_night"]:
		text = _act_base(option, pin)
		if text == "" or BUSY.has(text):
			return text
	elif verb in ["side_search", "miner_give", "miner_keep", "inspect_box", "search", "finale", "surrender"]:
		text = _act_clue(option, pin)
		if text == "" or BUSY.has(text):
			return text
	elif option.begins_with("after:"):
		text = _pick_task(pin, option.get_slice(":", 1))
	elif option.begins_with("land:"):
		text = _pick_land(pin, option.get_slice(":", 1))
	elif option == "land_wait":  # 공포의 길: 경비가 없음
		finish_pin(pin)
		night.flags[Flags.SLAIN + night.site] = true
		night.flags[Flags.ACT2_DUEL + String(pin.land)] = Act2Plan.GUARD
		night.clear_gate(String(pin.land))
		meet_mate(String(pin.land))
		text = "한참 뒤에 그가 문밖으로 한 발을 내디뎠다."
	elif option.begins_with("road:"):
		text = _pick_road(pin, option.get_slice(":", 1))
	elif option == "leave":
		text = "자리를 떴다."
		finish_pin(pin)
	elif option == "pass":  # C-110: 시간 안 듦, 핀은 끝 (다시 지나가면 빈 칸 작은 일). 마을 · 거점 · 강한 몹 · 핵심부 · 흔적 핀은 그대로 (C-112 ⑤ · C-119)
		text = "그냥 지나갔다."
		if not pin.kind in ["abduct", "base", "boss", "core", "clue", "village_task"]:
			finish_pin(pin)
	elif option.begins_with("choice:"):
		text = _choose(pin, int(option.get_slice(":", 1)))
	elif option.begins_with("gather:"):
		var item: String = option.get_slice(":", 1)
		for entry in gather_list():
			if entry.get_slice(":", 0) == item:
				var amount: int = gather_amount(item, int(entry.get_slice(":", 1)))
				add_loot(item, amount)
				text = "채집: %s +%d" % [night.item_name(item), amount]
		night.spend(night.rules.gather_minutes)
		if text != "":
			night.use_up(night.site)
		finish_pin(pin)
	elif option == "open":
		if NightMapLogic.TWIG_KINDS.has(String(pin.kind)):  # 잔가지 끝 (C-117)
			text = twig_reward(pin)
		else:
			text = open_treasure(1.0)
			night.use_up(night.site)
		magic_site_bonus(night.site)
		if is_same(night.pins.get(night.site), pin):  # 숨은 자리 입구가 열렸으면 그 핀이 대신 놓임
			finish_pin(pin)
	night.message.emit(text)
	night.changed.emit()
	return text


## 보물 · 샘 · 행상 · 정찰: 이 핀에서 바로 끝나는 일. 한 일의 글 ("" = 못 함, BUSY = 전투로 넘어감)
func _act_pin(option: String, pin: Dictionary) -> String:
	var night: NightMapLogic = _n()
	var text: String = ""
	if option == "free":
		add_loot("residents", night.rules.convoy_residents)
		if night.rng.randf() < night.rules.blueprint_chance:  # 호송대에 끌려가던 귀족 (C-054)
			blueprint("lord_hall")
		text = "사슬을 끊어 줬다. 포로들이 영주님을 따라온다. (내일 영지민 +%d)" % night.rules.convoy_residents
		finish_pin(pin)
	elif option == "drink":
		var drunk: int = night.gain_blood(night.rules.convoy_blood)
		night.suspicion += night.rules.convoy_suspicion
		text = "…호송대가 짊어지고 가던 짐이 가벼워졌다. " + ("(피 +%d · 내일 의심 +%d)" % [drunk, night.rules.convoy_suspicion] if drunk > 0 else "(내일 의심 +%d)" % night.rules.convoy_suspicion)
		finish_pin(pin)
	elif option == "spring":
		night.party_heal_pct += night.rules.spring_heal_pct
		night.spend(night.rules.spring_minutes)
		text = "검붉은 샘물이 상처를 메운다. (파티 HP +%d%%)" % night.rules.spring_heal_pct
		night.use_up(night.site)
		finish_pin(pin)
	elif option == "altar":
		night.blood_spent += night.rules.altar_blood
		night.party_heal_pct += 100
		text = "달빛이 피를 마셨다. 파티의 상처가 모두 아문다. (영지 피 −%d)" % night.rules.altar_blood
		night.use_up(night.site)
		finish_pin(pin)
	elif option == "buy":
		add_loot("gold", -night.rules.peddler_gold)
		add_loot("potion_small", 1)
		text = "행상: 「밤길엔 이게 최고죠.」 하급 회복약 +1"
		night.use_up(night.site)
		finish_pin(pin)
	elif option == "plan":
		add_loot("gold", -night.rules.peddler_blueprint_gold)
		blueprint("artisan_workshop")
		text = "행상: 「장인들이 탐내는 물건이죠.」 설계도 — 장인의 공방"
		night.use_up(night.site)
		finish_pin(pin)
	elif option == "scout":
		night.spend(night.rules.scout_minutes)
		night.use_up(night.site)
		if night.rng.randf() < night.rules.scout_caught:
			night.add_favor(night.rules.favor_scout_caught, "정찰하다 들킴")
			pin.battles = [String(night.map.zone(String(night.map.site(night.site).get("zone", ""))).get("encounters", "dwarf_shield|dwarf_gunner")).split(";", false)[0]]
			pin.event_battle = true
			night.fight.request_pin_battle(pin)
			return "들켰다!"
		var lit: int = night.scout_reveal()
		text = "능선 위에서 드워프 땅을 내려다봤다. 모르던 자리 %d곳이 보인다." % lit
		finish_pin(pin)
	return text


## 마을: 들어가기 · 부탁 · 빼 오기 · 습격 · 점령. 한 일의 글 ("" = 못 함, BUSY = 전투로 넘어감)
func _act_village(option: String, pin: Dictionary) -> String:
	var night: NightMapLogic = _n()
	var text: String = ""
	if option == "charm":
		night.lord_hp_cost_pct += night.rules.abduct_hp_pct
		night.spend(night.rules.abduct_minutes)
		night.add_favor(night.rules.favor_loot, "약탈 (마을 빼 오기)")
		night.flags[Flags.LOOTED + night.village_id(night.site)] = night.day
		night.flags[Flags.RAIDED + night.village_id(night.site)] = true  # 빼 오기 · 습격은 합쳐서 한 번 (C-332)
		night.flags[Flags.HOSTILE + night.village_id(night.site)] = true  # 적대 (C-112 ⑤)
		night.specials.append({"type": "dwarf_residents", "n": night.rules.abduct_charm})
		text = "영주의 눈이 붉게 빛났다. 드워프 %d명이 짐을 싸서 따라온다. (영주 HP −%d%%)" % [night.rules.abduct_charm, night.rules.abduct_hp_pct]
		night.pins[night.site] = night.pins_maker.make_pin("abduct", night.site, [])  # 마을 핀은 그대로 · 이제 적대 (C-112 ⑤)
	elif option == "force" or option == "raid":  # 습격 = 적대 마을 다시 털기 (C-112 ⑤)
		if night.village_dwarf(night.site):
			night.add_favor(night.rules.favor_loot, "약탈 (마을 빼 오기)")
		else:  # 다른 마을: 호감 0 (C-112 ⑥)
			night.village_favor_add(night.site, -night.village_favor(night.site), "습격")
		night.flags[Flags.LOOTED + night.village_id(night.site)] = night.day
		night.flags[Flags.HOSTILE + night.village_id(night.site)] = true
		var vd: VillageData = night.village_data(night.site)
		pin.battles = [vd.raid_battle if vd != null and vd.raid_battle != "" else "dwarf_shield|dwarf_gunner|dwarf_shield"]
		pin.index = 0
		pin.abduct_force = true
		night.fight.request_pin_battle(pin)
		return "전투!"
	elif option == "occupy":  # 점령 (C-112 ⑤): 전투 3 (경비 → 정예 → 우두머리), 자리 레벨 +1
		var vd: VillageData = night.village_data(night.site)
		pin.battles = vd.occupy_battles.duplicate()
		pin.index = 0
		pin.occupy = true
		pin.abduct_force = false
		if not bool(pin.get("occupy_leveled", false)):
			pin.level = int(pin.level) + 1
			pin.occupy_leveled = true
		night.fight.request_pin_battle(pin)
		return "전투!"
	elif option.begins_with("task:"):
		text = _pick_task(pin, option.get_slice(":", 1))
		if text == "" or text == "전투!":
			return text
	elif option == "enter_village":
		night.flags[Flags.ENTERED + night.village_id(night.site)] = true  # 🏘 마을 서브 (C-141)
		night.village_opened.emit(night.site)
		text = "%s 들어갔다." % BattleTypes.josa(String(night.map.site(night.site).name), "으로", "로")
	elif option == "cart":  # 어둠의 상인 (C-099): 처음 들를 때만 +30분, 화면이 상점을 엶
		if not night.cart_visited:
			night.spend(night.rules.dark_visit_minutes)
			night.cart_visited = true
		night.cart_opened.emit()
		text = "검은 천을 두른 마차의 문이 소리 없이 열린다."
	return text


## 거점: 여는 길 · 쉬기 · 사기 · 밤 끝. 한 일의 글 ("" = 못 함, BUSY = 전투로 넘어감)
func _act_base(option: String, pin: Dictionary) -> String:
	var night: NightMapLogic = _n()
	var text: String = ""
	if option == "base_gift":  # 거점 마을 일 (C-117)
		if int(night.loot.get("gold", 0)) < night.rules.base_gift_gold:
			return ""
		add_loot("gold", -night.rules.base_gift_gold)
		text = "마을 사람들에게 선물을 건넸다. 굳어 있던 얼굴들이 조금 풀린다. (금화 −%d)" % night.rules.base_gift_gold
		night.deed_base(night.site)
	elif option == "link_portal":  # C-335
		if not night.link_base(night.site):
			return ""
		text = "포탈이 보랏빛으로 차오른다. 문 너머로 성의 뜰이 보인다."
	elif option == "base_quest":
		if bool(pin.get("quest_taken", false)):
			return ""
		night.spend(night.rules.base_quest_minutes)
		text = night.pins_maker.place_base_quest(pin)
	elif option == "base_fight":
		var table: PackedStringArray = String(night.map.zone(String(night.map.site(night.site).get("zone", ""))).get("encounters", "")).split(";", false)
		if table.is_empty():
			return ""
		return night.fight.fight_for_base(pin, table[night.rng.randi_range(0, table.size() - 1)])
	elif option.begins_with("way:"):
		text = _open_way(pin, option.get_slice(":", 1))
		if text == "" or text == "전투!":
			return text
	elif option == "perk":
		text = _use_perk()
		if text == "":
			return ""
	elif option == "breath":  # 서장 숨 고르기 (C-143)
		if not night.breath_ready():
			return ""
		night.breath_used = true
		night.party_floor_pct = maxi(night.party_floor_pct, NightMapLogic.BREATH_PCT)
		night.spend(NightMapLogic.BREATH_MINUTES)
		if not pin.has("road_fire"):
			night.flags[Flags.OPENING + "p_rest"] = true
		text = ROAD_FIRE_LINE if pin.has("road_fire") else "하겐: 「붕대는 있소. 한 번뿐이오.」 거친 천으로 상처를 동였다. (영주 · 하겐 HP 가득)"
		if String(pin.kind) == "breath":
			finish_pin(pin)
	elif option == "rest":
		if night.base_rested or not night.base_open(night.site):
			return ""
		night.base_rested = true
		night.party_heal_pct += rest_pct()
		night.spend(night.rules.base_rest_minutes)
		text = "거점의 불가에서 숨을 돌렸다. (파티 HP +%d%%)" % rest_pct()
	elif option == "base_buy":
		if int(night.loot.get("gold", 0)) < night.rules.peddler_gold:
			return ""
		add_loot("gold", -night.rules.peddler_gold)
		add_loot("potion_small", 1)
		text = "거점 상인에게서 하급 회복약을 샀다. (금화 −%d)" % night.rules.peddler_gold
	elif option == "end_night":  # 열린 거점에서 밤 끝 (C-117)
		if not night.base_open(night.site):
			return ""
		night.returned = true
		text = night.home_text(night.site)
	return text


## 흔적 · 서브 퀘스트 · 핵심부 결전. 한 일의 글 ("" = 못 함, BUSY = 전투로 넘어감)
func _act_clue(option: String, pin: Dictionary) -> String:
	var night: NightMapLogic = _n()
	var text: String = ""
	if option == "side_search":  # 척후의 흔적 (C-141)
		if not pin.has("side_clue"):
			return ""
		night.spend(night.rules.clue_search_minutes)
		night.flags[Flags.SIDE + "%s:clue:%s" % [NightMapLogic.SIDE_OUTRIDER, String(pin.side_clue)]] = night.day
		text = "✦ 말발굽 자국과 찢어진 장부 한 장. 「…연기 셋, 장부에 없음.」 척후가 여기도 들렀다."
		finish_pin(pin)
	elif option == "miner_give" or option == "miner_keep":  # 광부의 몫 (C-141)
		if not night.pins_maker.side_miner_due():
			return ""
		text = night.pins_maker.side_miner(option == "miner_give")
	elif option == "inspect_box":  # 남작의 덫 (C-137)
		if pin.kind != "trap_box":
			return ""
		night.spend(night.rules.trap_box_minutes)
		night.trap_cleared = true
		night.flags[Flags.MAIN + "box"] = true  # 메인 퀘스트 「남작의 상자」 (C-321)
		text = "피 묻은 은잔과 붉은 달 문장이 든 상자. 누군가 감찰관 눈에 띄게 두려 했다. 숲 깊이 묻었다."
		finish_pin(pin)
	elif option == "search":  # 흔적을 살핌 (C-119)
		if pin.kind != "clue" or night.is_battle_pin(pin):
			return ""
		night.spend(night.rules.clue_search_minutes)
		text = take_tutorial_clue(pin) if pin.has("tclue") else take_clue(pin)
		if not pin.has("tclue"):
			night.use_up(night.site)
		if pin.has("ostep"):  # 서장 단계 (C-139)
			night.flags[Flags.OPENING + String(pin.ostep)] = true
		finish_pin(pin)
	elif option in ["finale", "surrender"]:  # 핵심부 결전 (C-119): 준비 효과를 적용하고 연속 전투 3
		if pin.kind != "core" or night.strong_lock_reason(night.site) != "" or bool(pin.get("finale_started", false)):
			return ""
		var realm: String = night.site_realm(night.site)
		if option == "surrender" and night.surrender_block(realm) != "":
			return ""
		pin.finale_started = true
		night.finale_realm = realm
		if night.realm_favor(realm) >= night.rules.finale_favor:
			var wall: PackedStringArray = String(pin.battles[0]).split("|", false)
			if wall.size() > 1:
				wall.remove_at(wall.size() - 1)
				pin.battles[0] = "|".join(wall)
			night.message.emit("거점 마을 사람들이 성벽 문지기 하나를 빼돌렸다. (성벽 적 −1)")
		if RulePath.FINALE.has(String(night.flags.get(Flags.RULE_PATH, ""))):  # 자애 · 공포 (J-4): 따라나선 사람 / 먼저 달아난 적
			night.message.emit(String(RulePath.FINALE[String(night.flags[Flags.RULE_PATH])]))
		if night.flags.has(Flags.PREP10 + "wolf"):  # 서쪽 늑대와 거래함 (C-260): 마지막 판에
			pin.wolf_ally = BaronRules.kept().wolf_ally
		if option == "surrender":
			pin.index = 1
			night.message.emit("항복 권고에 성벽 문이 열렸다. 안뜰부터 싸운다.")
		night.fight.request_pin_battle(pin)
		return "결전!"
	return text


## 핀 하나를 끝냄 (중단 저장 시점, field-play.md 8장)
func finish_pin(pin: Dictionary) -> void:
	pin.done = true


func open_treasure(scale: float) -> String:
	var night: NightMapLogic = _n()
	if night.rng.randf() < night.rules.trinket_chest_chance:  # 장신구 (C-056)
		night.specials.append({"type": "trinket", "source": "chest"})
		night.message.emit("상자 바닥에 장신구가 하나 있다!")
	var gold: int = roundi(night.rng.randi_range(night.rules.treasure_gold_min, night.rules.treasure_gold_max) * scale)
	gold = gold / 2
	add_loot("gold", gold)
	var text: String = "상자: 금화 +%d" % gold
	if night.rng.randi_range(1, 100) <= night.rules.treasure_temper_chance:  # 강화석 (C-172): 장비 강화 재료
		add_loot("temper_stone", 1)
		text += ", %s +1" % night.item_name("temper_stone")
	else:
		text += " (금고는 잠겨 있다.)"
	return text


## 글 이벤트 선택지 i (field-play.md 6장). 전투가 붙은 선택이면 전투를 부름
func _choose(pin: Dictionary, i: int) -> String:
	var night: NightMapLogic = _n()
	var ev: NightEventData = event(pin.event)
	if ev == null or i < 0 or i >= ev.choices.size():
		return ""
	var c: Dictionary = ev.choices[i]
	var fx: Dictionary = c.effects
	night.spend(int(c.minutes))
	var zone: Dictionary = night.map.zone(String(night.map.site(night.site).get("zone", "")))
	var level: int = night.site_level(night.site)
	# 매복: 이 확률로 그 자리 구역의 무리가 덮침 (다른 효과 대신)
	if fx.has("ambush") and night.rng.randi_range(1, 100) <= night.staged(fx.ambush):
		var table: PackedStringArray = String(zone.get("encounters", "wolf")).split(";", false)
		pin.battles = [table[night.rng.randi_range(0, table.size() - 1)]]
		pin.level = level
		pin.enemy_first = [true]
		pin.event_battle = true
		night.message.emit("매복이다!")
		night.fight.request_pin_battle(pin)
		return "매복이다!"
	var parts: PackedStringArray = []
	var paid: bool = false  # 피 + · 금화 + · 영지민 · 포로를 줬나 → 이 칸은 끝 (C-306)
	if fx.has("blood"):
		if night.staged(fx.blood) < 0:  # 피를 내는 선택: 영지 피에서 (C-321)
			night.pay_blood(-night.staged(fx.blood))
			parts.append("영지 피 %d" % night.staged(fx.blood))
		elif NightMapLogic.blood_share(night.rules) > 0.0:
			parts.append("피 %+d" % (night.gain_drink(night.staged(fx.blood)) if pin.kind == "traveler" else night.gain_blood(night.staged(fx.blood))))
		paid = paid or night.staged(fx.blood) > 0
		if pin.kind == "traveler" and night.staged(fx.blood) > 0:
			night.drank_traveler = true
			if not fx.has("lord_hp_pct") and not fx.has("jonas"):  # 다음 날 낮에 사람들이 말함 (LieThread)
				NightMemo.add(night.flags, night.day, NightMemo.DRANK)
	if fx.has("jonas"):
		night.flags[Flags.JONAS] = String(fx.jonas)
		night.flags[Flags.JONAS_DAY] = night.day
	if pin.kind == "traveler" and night.site_realm(night.site) == "east" and night.site_kind(night.site) == "trunk":  # 동 큰길 나그네의 소문 (C-176)
		night.reveal_hidden("goblin_den", "나그네가 중얼거린다. " + String(NightMapLogic.HIDDEN.goblin_den.rumor))
	if fx.has("gold"):
		add_loot("gold", night.staged(fx.gold))
		parts.append("금화 %+d" % night.staged(fx.gold))
		paid = paid or night.staged(fx.gold) > 0
	if fx.has("suspicion"):
		var sus_add: int = night.staged(fx.suspicion)
		if pin.kind == "traveler" and not fx.has("lord_hp_pct"):  # 지하실 소각로 (C-201): 「피를 마신다」만 (「조금만」 +2는 그대로)
			sus_add = maxi(sus_add - night.traveler_cut, 0)
		night.suspicion += sus_add
		parts.append("내일 의심 +%d" % sus_add)
	if fx.has("lord_hp_pct"):
		night.lord_hp_cost_pct += -night.staged(fx.lord_hp_pct)
		parts.append("영주 HP %d%%" % night.staged(fx.lord_hp_pct))
	if fx.has("residents"):
		var n: int = night.rng.randi_range(int(fx.residents[0]), int(fx.residents[1]))
		add_loot("residents", n)
		parts.append("내일 영지민 +%d" % n)
		paid = paid or n > 0
		if String(pin.get("event", "")) == "lost_person":
			var sup: Dictionary = night.sup_roll.call(night) if night.sup_roll.is_valid() else {}
			if not sup.is_empty():
				night.sup_found.append(sup)
				parts.append("%s 따라나섭니다. 새벽에 성으로 옵니다" % SupNames.with_star(String(sup.name), int(sup.star)))
			night.quest_rescued += 1  # 의뢰 「길 잃은 가족」 (C-114)
			night.reveal_hidden("fairy_ring", "길 잃은 사람이 떨며 말한다. 「…숲 북쪽에서 아이들이 웃었어요. 혼자 있을 때만요.」")
	if fx.has("captive"):
		night.captives.append(String(fx.captive))
		parts.append("포로 1 (지하 감옥으로)")
		paid = true
	if fx.has("loyalty"):
		night.loyalty_change += night.staged(fx.loyalty)
		parts.append("동료 충성 %+d" % night.staged(fx.loyalty))
	if fx.has("report"):
		night.notes.append("세바스: " + String(fx.report))
	if fx.has("side"):  # 서브 퀘스트 (C-141): 시작 · 지나침 · 나쁜 끝
		var said: String = _side_choice(pin, String(fx.side))
		if said != "":
			parts.append(said)
		paid = paid or String(fx.side).get_slice(":", 1) == "start"  # ✦ 조우: 이야기를 시작함
	if paid:
		night.use_up(night.site)
	var text: String = String(c.text) + (" — " + ", ".join(parts) if not parts.is_empty() else "")
	if fx.has("battle"):
		pin.battles = [String(fx.battle)]
		pin.level = level
		pin.event_battle = true
		night.message.emit(text)
		night.fight.request_pin_battle(pin)
		return text
	finish_pin(pin)
	return text


func event(event_id: String) -> NightEventData:
	var path: String = NightMapLogic.EVENT_DIR + event_id + ".tres"
	return load(path) if event_id != "" and ResourceLoader.exists(path) else null


## full: 피만, 비율을 곱하기 전의 양 (C-321). 늘어난 피가 0이어도 쌓아 둠
func add_loot(item: String, amount: int, full: int = 0) -> void:
	var night: NightMapLogic = _n()
	night.blood_full += full
	if amount != 0:
		night.loot[item] = int(night.loot.get(item, 0)) + amount
	if amount > 0 and item != "blood":
		night.looted.emit()


## 핀 없는 칸 · 끝낸 핀 칸에 들어올 때마다 하나: 작은 채집 · 혼잣말 · 흔적 · 기습 (확률은 rules.small_chance, 1~3일 기습 없음). 한 일을 문장으로
func small_event() -> String:
	var night: NightMapLogic = _n()
	var table: Dictionary = {}
	for entry in night.rules.small_chance.split("|", false):
		table[entry.get_slice(":", 0)] = float(entry.get_slice(":", 1))
	if night.day <= night.rules.small_ambush_until_day or night.quiet_road(night.site):
		table.erase("ambush")
	var total: float = 0.0
	for w: float in table.values():
		total += w
	var roll: float = night.rng.randf() * total
	var pick: String = "chatter"
	for key: String in table:
		roll -= float(table[key])
		if roll <= 0.0:
			pick = key
			break
	var text: String = ""
	match pick:
		"gather":
			text = _small_gather()
		"trace":
			text = _small_trace()
		"ambush":
			text = _small_ambush()
	if text == "":
		text = _small_chatter()
	if text != "기습!":  # 기습은 전투 요청이 알림을 냄
		night.message.emit(text)
		night.changed.emit()
	return text


## "west:herb,wood|east:…" 같은 표에서 그 영지 값 (없으면 "")
func realm_entry(table: String, realm: String) -> String:
	for entry in table.split("|", false):
		if entry.get_slice(":", 0) == realm:
			return entry.get_slice(":", 1)
	return ""


## 작은 채집: 그 영지 자원 중 하나 +small_gather_min~max (0분)
func _small_gather() -> String:
	var night: NightMapLogic = _n()
	var realm: String = night.site_realm(night.site)
	var items: PackedStringArray = realm_entry(night.rules.small_gather, realm).split(",", false)
	if items.is_empty():
		return ""
	var item: String = items[night.rng.randi_range(0, items.size() - 1)]
	if night.rng.randi_range(1, 100) <= night.rules.small_magic_chance and realm_entry(ActGoods.text(night.rules.small_magic), realm) != "":  # 그 영지 마법 재료가 섞임 (C-112)
		item = realm_entry(ActGoods.text(night.rules.small_magic), realm)
	elif night.rng.randi_range(1, 100) <= night.rules.research_small_chance and realm_entry(night.rules.research_mat, realm) != "":  # 연구 재료 (C-154)
		item = realm_entry(night.rules.research_mat, realm)
	var amount: int = night.rng.randi_range(night.rules.small_gather_min, night.rules.small_gather_max)
	add_loot(item, amount)
	return "길가에서 주웠다: %s +%d" % [night.item_name(item), amount]


## 혼잣말: 파티 동료 한 줄 (없으면 영주). 새벽이 가까우면 새벽 줄, 아니면 그 방향 줄 (글은 data/field/night_chatter.json, writer 몫)
func _small_chatter() -> String:
	var night: NightMapLogic = _n()
	var lines: Dictionary = _chatter_lines()
	var key: String = "dawn" if night.is_warning() and lines.has("dawn") else night.site_realm(night.site)
	var list: Array = lines.get(key, lines.get("any", []))
	if list.is_empty():
		return "바람 소리뿐이다."
	var speakers: Array[String] = []
	for id in night.party_ids:
		if id != "lord" and Units.exists(id):
			speakers.append(night.unit_name(id))
	var who: String = speakers[night.rng.randi_range(0, speakers.size() - 1)] if not speakers.is_empty() else "미라벨"
	var own: Dictionary = (lines.get("mates", {}) as Dictionary).get(who, {})  # 이름 있는 동료는 자기 말투로
	if not own.is_empty():
		list = own.get("dawn", list) if key == "dawn" else (own.get(key, []) as Array) + (own.get("any", []) as Array)
	return "%s: 「%s」" % [who, String(list[night.rng.randi_range(0, list.size() - 1)])]


static func _chatter_lines() -> Dictionary:
	if NightMapLogic.chatter_cache.is_empty() and FileAccess.file_exists(NightMapLogic.CHATTER_PATH):
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(NightMapLogic.CHATTER_PATH))
		if parsed is Dictionary:
			NightMapLogic.chatter_cache = parsed
	return NightMapLogic.chatter_cache


## 흔적: 아직 안 보이는 핀 칸 중 길로 가장 가까운 곳 하나를 드러냄 (1막 동안 보임). 없으면 "" (→ 혼잣말)
func _small_trace() -> String:
	var night: NightMapLogic = _n()
	var seen: Dictionary = {night.site: true}
	var frontier: Array[String] = [night.site]
	while not frontier.is_empty():
		var next: Array[String] = []
		for cur in frontier:
			for other in night.road_neighbors(cur):
				if seen.has(other) or not night.site_open(other):
					continue
				seen[other] = true
				if not night.site_visible(other) and not night.pin_at(other).is_empty():
					night.flags[Flags.SHOWN + other] = true
					var pin: Dictionary = night.pin_at(other)
					return "흔적을 찾았다. %s 쪽에 %s %s 있다." % [String(night.map.site(other).name), NightMapLogic.GROUP_ICONS.get(NightMapLogic.PIN_GROUPS.get(pin.kind, "mystery"), "?"), BattleTypes.josa(String(NightMapLogic.KIND_NAMES.get(pin.kind, pin.kind)).trim_suffix(" ⚑"), "이", "가")]
				next.append(other)
		frontier = next
	return ""


## 기습: 그 구역 무리에서 약한 적 1~2마리, 적 선제 (기습 규칙 그대로). 그 칸에 잠깐 기습 핀을 둠
func _small_ambush() -> String:
	var night: NightMapLogic = _n()
	var table: PackedStringArray = String(night.map.zone(String(night.map.site(night.site).get("zone", ""))).get("encounters", "")).split(";", false)
	if table.is_empty():
		return ""
	var group: PackedStringArray = table[night.rng.randi_range(0, table.size() - 1)].split("|", false)
	var count: int = mini(night.rng.randi_range(night.rules.small_ambush_min, night.rules.small_ambush_max), group.size())
	var no_events: Array[NightEventData] = []
	var pin: Dictionary = night.pins_maker.make_pin("ambush", night.site, no_events)
	pin.battles = ["|".join(group.slice(0, count))]
	pin.enemy_first = [true]
	pin.event_battle = true
	night.pins[night.site] = pin
	night.message.emit("어둠 속에서 무언가 덮쳐 왔다!")
	night.fight.request_pin_battle(pin)
	return "기습!"


## 여는 조건에 드는 값을 냄 (전투를 시작할 때 한 번): 등불 1 · 볼크가 없으면 강철
func pay_hidden(id: String) -> String:
	var night: NightMapLogic = _n()
	var open: String = String((NightMapLogic.HIDDEN[id] as Dictionary).get("open", ""))
	var cost: Dictionary = {}
	if open.begins_with("item:"):
		cost[open.get_slice(":", 1)] = 1
	elif open.begins_with("steel:"):
		cost["steel"] = int(open.get_slice(":", 1))
	elif open.begins_with("companion:") and not night.in_party(open.get_slice(":", 1).get_slice("|", 0)):
		var res: String = open.get_slice("|", 1)
		cost[res.get_slice(":", 0)] = int(res.get_slice(":", 1))
	var parts: PackedStringArray = []
	for key: String in cost:
		night.stock_spent[key] = int(night.stock_spent.get(key, 0)) + int(cost[key])
		parts.append("%s −%d" % [night.item_name(key), int(cost[key])])
	return " · ".join(parts)


## 잔가지 끝 핀을 엶 (지키는 적이 있으면 이긴 뒤): 작은 보상 / 좋은 보상 / 희귀. 등급과 상관없이 1막에 한 번 (used, C-306)
func twig_reward(pin: Dictionary) -> String:
	var night: NightMapLogic = _n()
	var at: String = night.pin_site(pin)
	night.use_up(at, true)
	var parts: PackedStringArray = []
	match String(pin.kind):
		"twig_good":
			if bool(pin.get("good", false)):
				parts.append(good_reward(at))
				night.flags[Flags.TWIG_TAKEN + at] = true
			else:
				parts.append(_small_reward(at))
				parts.append(_small_reward(at))
		"twig_great":
			parts.append(good_reward(at))
			add_loot("gold", night.rules.twig_great_gold)
			parts.append("금화 +%d" % night.rules.twig_great_gold)
			night.flags[Flags.TWIG_TAKEN + at] = true
			if bool(pin.get("rare", false)):
				parts.append(_rare_reward(at))
		_:
			parts.append(_small_reward(at))
	return "길 끝에서 찾았다: " + " · ".join(parts)


## 작은 보상: 그 영지 자원 조금 또는 금화 조금
func _small_reward(at: String) -> String:
	var night: NightMapLogic = _n()
	var items: PackedStringArray = realm_entry(night.rules.small_gather, night.site_realm(at)).split(",", false)
	if items.is_empty() or night.rng.randf() < 0.5:
		var gold: int = night.rng.randi_range(night.rules.twig_small_gold_min, night.rules.twig_small_gold_max)
		add_loot("gold", gold)
		return "금화 +%d" % gold
	var item: String = items[night.rng.randi_range(0, items.size() - 1)]
	var amount: int = night.rng.randi_range(night.rules.twig_small_min, night.rules.twig_small_max)
	add_loot(item, amount)
	return "%s +%d" % [night.item_name(item), amount]


## 좋은 보상: 장신구 · 재료 ×2 (그 영지 자원 둘) · 마법 재료 중 하나
func good_reward(at: String) -> String:
	var night: NightMapLogic = _n()
	var realm: String = night.site_realm(at)
	var items: PackedStringArray = realm_entry(night.rules.small_gather, realm).split(",", false)
	var magic: String = realm_entry(ActGoods.text(night.rules.small_magic), realm)
	var options: Array[String] = ["trinket"]
	if not items.is_empty():
		options.append("goods")
	if magic != "":
		options.append("magic")
	match options[night.rng.randi_range(0, options.size() - 1)]:
		"goods":
			var parts: PackedStringArray = []
			for item in items:
				add_loot(item, night.rules.twig_good_amount)
				parts.append("%s +%d" % [night.item_name(item), night.rules.twig_good_amount])
			return " · ".join(parts)
		"magic":
			add_loot(magic, night.rules.twig_good_magic)
			return "%s +%d" % [night.item_name(magic), night.rules.twig_good_magic]
	night.specials.append({"type": "trinket", "source": "chest"})
	return "장신구 하나"


## 희귀 보상: 설계도 · 숨은 자리 소문 (단서 없는 곳이 있을 때, C-176)
func _rare_reward(_at: String) -> String:
	var night: NightMapLogic = _n()
	var options: Array[String] = ["blueprint"]
	if not night.hidden_unknown().is_empty():
		options.append("hidden")
	match options[night.rng.randi_range(0, options.size() - 1)]:
		"hidden":
			return night.reveal_hidden_clue()
	blueprint("")
	return "설계도"


## 숨은 자리를 지키는 무리를 이김 → 보상 (한 번)
func hidden_reward(id: String) -> void:
	var night: NightMapLogic = _n()
	var h: Dictionary = NightMapLogic.HIDDEN[id]
	night.flags[Flags.CLEARED + id] = true
	night.path_cache.clear()
	for key: String in h.loot:
		if key == "blood":
			night.gain_blood(int(h.loot[key]))
		else:
			add_loot(key, int(h.loot[key]))
	if bool(h.get("blueprint", false)):
		blueprint("")
	if bool(h.get("trinket", false)):
		night.specials.append({"type": "trinket", "source": "boss"})
	if h.has("core"):  # 동료 전용 아이템의 핵심 재료: 귀환하면 받음
		night.specials.append({"type": "exclusive", "id": String(h.core)})
	night.message.emit(String(h.text))
