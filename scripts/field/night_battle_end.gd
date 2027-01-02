class_name NightBattleEnd
extends RefCounted
## 밤 전투가 끝난 뒤: 이김 · 짐 · 밀려남. 핀 종류마다 함수 하나 (won_* · lost_*). NightFight가 부름.
## 의심과 잃는 전리품의 셈은 NightToll (값만 받음), 여기서는 그 핀에서 무슨 일이 일어나는지만

var _night: WeakRef


func _init(night: NightMapLogic) -> void:
	_night = weakref(night)


func _n() -> NightMapLogic:
	return _night.get_ref() as NightMapLogic


## 빛에 밀려남 (C-203 2-9): 자리는 못 얻음 (핀 그대로, 다시 올 수 있음). 밤 시간 = 전투 + 철수
func pushed_back(minutes: int) -> void:
	_n().spend(minutes)
	if (_n().pins.get(_n().site, {}) as Dictionary).has("lamp"):  # 2막: 등 앞까지는 갔음
		_n().flags[Flags.ACT2_TRIED] = true
	elif String((_n().pins.get(_n().site, {}) as Dictionary).get("kind", "")) in ["land_guard", "land_lord", "land_raid", "fortress"]:
		_n().flags[Flags.ACT2_FOUGHT] = true
	_n().message.emit("새벽빛에 밀려 물러났다. 그 무리는 제자리에 있다. (밤 시간 +%s)" % NightMapLogic.duration_text(minutes))


# ── 짐 ────────────────────────────────────────────────


## routs: 새 전투에서 영주가 쓰러짐 → 보통 핀이면 쫓겨 돌아옴
func lost(pin: Dictionary, at: String, routs: bool) -> void:
	var night: NightMapLogic = _n()
	var kind: String = String(pin.get("kind", ""))
	if pin.has("guest"):
		_back_home("늑대 떼에 밀려 물러났다. 사냥꾼은 나무에 등을 붙이고 아직 버틴다. 다음 밤 다시 갈 수 있다.")
	elif pin.has("oath_rescue"):
		_back_home("%s 구하지 못하고 물러났다. 아직 거기서 버티고 있을 것이다." % BattleTypes.josa(String(pin.get("rescue_name", "구한 사람")), "을", "를"))
	match kind:
		"boss":  # 강적 (C-119): 게임 오버가 아님 — 핀은 그대로 (다음 밤 다시)
			_back_home("%s에게 밀려 물러났다. 그놈은 제 자리에 그대로 있다. 다음 밤 다시 도전할 수 있다." % String(pin.get("title", "강적")))
		"lamp":
			night.flags[Flags.ACT2_TRIED] = true
		"land_raid":
			night.flags[Flags.ACT2_FOUGHT] = true
			_back_home(String(Act2Plan.SAID.raid_lost if bool(pin.get("keep", false)) else Act2Plan.SAID.retake_lost))
		"fortress":
			night.flags[Flags.ACT2_FALLS] = int(night.flags.get(Flags.ACT2_FALLS, night.flags.get(Flags.ACT2_EASED, 0))) + 1
			var dimmer: bool = Act2Plan.fort_light(night.flags) > Act2Plan.EASE_TO  # 밝아진 요새만 질 때마다 어두워짐 (일부러 져서 0까지 가지는 못함)
			if dimmer:
				night.flags[Flags.ACT2_EASED] = int(night.flags.get(Flags.ACT2_EASED, 0)) + 1
			night.flags[Flags.ACT2_FELL] = true  # 값은 새벽에 (Act2Plan._fort_toll)
			_back_home(String(Act2Plan.SAID.fort_lost) % (String(Act2Plan.SAID.fort_dimmer) if dimmer else ""))
		"land_guard", "land_lord":  # 2막 결판: 그 밤은 끝, 다음 밤 다시 (세 번째면 접어 둔 땅)
			night.flags[Flags.ACT2_FOUGHT] = true
			var last: bool = int(night.flags.get(Flags.ACT2_LOST + String(pin.land), 0)) + 1 >= Act2Plan.DUEL_TRIES
			_back_home(String(Act2Plan.SAID.last_lost if last else (Act2Plan.SAID.guard_lost if kind == "land_guard" else Act2Plan.SAID.duel_lost)) % String(pin.title))
		"core":  # 결전 (C-119): 2일 뒤 반격 (런이 처리)
			night.finale_result = "lost"
			night.finale_realm = night.site_realm(at)
			_back_home("결전에서 졌다. 세바스가 영주를 끌고 성으로 달아났다.")
	if pin.has("vq"):  # 부탁 전투 (C-322): 다시 고를 수 있게
		pin.kind = "village_task"
		pin.erase("vq")
	if routs and not pin.has("guest") and not pin.has("oath_rescue") and not String(pin.get("kind", "")) in ["boss", "core", "land_guard", "land_lord", "land_raid", "fortress"]:
		_routed()
	if night.returned:
		night.main_lost = true


## 물러나고 그 밤 끝
func _back_home(said: String) -> void:
	var night: NightMapLogic = _n()
	night.site = night.castle()
	night.returned = true
	night.message.emit(said)


## 쫓겨 돌아옴. 참가 동료 부상은 RunState.record_battle이 (쓰러진 동료 = 부상), 지닌 피는 런이 버림 (routed를 봄)
func _routed() -> void:
	var night: NightMapLogic = _n()
	var dark_rules: DarkRules = DarkRules.kept()
	night.routed = true
	night.site = night.castle()
	night.returned = true
	night.take_toll(NightToll.rout(night.loot, dark_rules.rout_loot_ratio, 0 if night.flags.has(Flags.ACT2_REVEAL) else dark_rules.rout_suspicion))  # 공개 뒤에는 의심이 안 움직임


# ── 이김 ──────────────────────────────────────────────

## rounds: 한 전투에서 웨이브로 이어 이긴 무리 수 (밤 시간 · 승수는 무리마다)
func won(pin: Dictionary, at: String, minutes: int, rounds: int = 1) -> void:
	var night: NightMapLogic = _n()
	var here: Dictionary = night.map.site(at)
	night.spend(minutes * rounds)
	night.wins += rounds
	if bool(here.get("road", false)):  # 동 · 눈에 띔
		night.take_toll(NightToll.road(night.rules.road_suspicion))
	if String(here.get("realm", "")) == "east":  # 넓히는 일 (C-134): 동 영지 전투 n번
		night.east_wins += rounds
	if pin.is_empty():
		return
	for i in rounds:
		pin.index = int(pin.index) + 1
		night.pins_maker.take_lane(pin)
		_story_steps(pin, at)
		if not bool(pin.get("event_battle", false)):
			_loot_steps(pin)
		_recruit(pin, at)
	if int(pin.index) < (pin.battles as Array).size() and not bool(pin.get("event_battle", false)):
		if pin.kind == "fortress":  # 판 사이 숨 고르기. 져도 다음 밤은 진 판부터
			night.flags[Flags.ACT2_FORT_AT] = int(pin.index)
			night.party_heal_pct += Act2Plan.fort_rest(night.flags)
			night.message.emit(Act2Plan.fort_between(night.flags, int(pin.index) - 1))
		return
	if pin.kind == "core":
		_won_core(pin, at)
		return
	_clear_pin(pin, at)


## 이야기 표시: 10일 준비 · 서장 단계 · 송곳니 흔적 · 구출한 자리
func _story_steps(pin: Dictionary, at: String) -> void:
	var night: NightMapLogic = _n()
	if pin.has("prep"):  # 10일 준비를 끝냄 (C-260)
		FinalePlan.prep_done(night.flags, String(pin.prep))
		if not FinalePlan.road_after(String(pin.prep)).is_empty():  # 자애 · 공포의 옆길: 이긴 자리에서 하나를 고름
			pin.road_after = String(pin.prep)
		if String(pin.prep) == "powder":  # 화약 수레 호위병의 피: 결전 전 각성에 보탬
			night.gain_drink(night.rules.prep_blood)
		night.message.emit(String(pin.prep_won))
		night.notes.append(String(pin.prep_won))
	if pin.has("ostep") and int(pin.index) == 1:  # 서장 단계 (C-139): 그 핀의 첫 전투를 이김
		night.flags[Flags.OPENING + String(pin.ostep)] = true
	if pin.has("tclue") and int(pin.index) == 1 and not night.flags.has(Flags.CLUE + "west_tutorial:%d" % int(pin.tclue)):  # 튜토리얼 송곳니 흔적 (C-120): 첫 전투를 이기면
		night.message.emit(night.site_work.take_tutorial_clue(pin))
	if pin.has("oath_rescue") and night.west_only and at == NightMapLogic.BREATH_SITE:  # 새 이야기 1일 밤: 브란을 구하면 숲 안쪽에서 울음소리
		night.flags[Flags.OPENING + "p_howl"] = true
	elif pin.has("guest") and night.west_only and at == NightMapLogic.BREATH_SITE:  # 서장 구출을 이김 (C-143): 그 자리는 숨 고르기 자리로 (끝난 구출 핀은 버림)
		night.pins[at] = night.breath_pin(night.load_events())


## 야영지 금고 · 창고 안쪽 · 교회 의심
func _loot_steps(pin: Dictionary) -> void:
	var night: NightMapLogic = _n()
	match String(pin.kind):
		"bandit", "depot":
			night.fight.loot_inner(pin)
		"church":
			night.take_toll(NightToll.church(night.rules.church_suspicion))


## 구한 사람
func _recruit(pin: Dictionary, at: String) -> void:
	var night: NightMapLogic = _n()
	if not night.recruit_points.has(at) or int(pin.index) != 1:
		return
	var unit_id: String = night.recruit_points[at]
	night.recruit_points.erase(at)
	night.recruited.emit(unit_id)
	if unit_id.begins_with("oath:"):
		night.message.emit("%s 새벽까지 함께한다." % BattleTypes.josa(String(pin.get("rescue_name", "구한 사람")), "이", "가"))
	elif unit_id.begins_with("land:"):
		pass  # 글은 meet_mate가
	elif unit_id.begins_with("story:"):
		night.message.emit("%s의 사연이 한 고비를 넘었다." % String(pin.get("rescue_name", "")))
	else:
		night.message.emit("%s 구했다! (%s)" % [BattleTypes.josa(String(pin.get("rescue_name", night.unit_name(unit_id))), "을", "를"), "내일 아침 성으로 온다" if unit_id.begins_with("note:") else ("관리인으로 영지에" if Units.exists(unit_id) else "동료로 길드에")])


## 핵심부 결전 승리 (C-119): 1막 끝
func _won_core(pin: Dictionary, at: String) -> void:
	var night: NightMapLogic = _n()
	night.finale_result = "won"
	night.finale_realm = night.site_realm(at)
	night.flags[Flags.ACT_WON] = night.finale_realm
	pin.done = true
	night.returned = true
	night.message.emit("%s 무릎을 꿇었다. 이 땅은 이제 영주님의 것이다." % BattleTypes.josa(String(((night.map.finale as Dictionary).get(night.finale_realm, {}) as Dictionary).get("lord", "영주")), "이", "가"))


## 옛 저장: 이어 싸우던 핀을 한 번 이긴 채 저장했음 → 끝난 핀으로. 유적 · 공방은 남은 보상 (보물상자 · 설계도)까지 (임시)
func settle_old(pin: Dictionary, at: String) -> void:
	if String(pin.kind) in ["ruin", "workshop"]:
		_clear_pin(pin, at)
		return
	_n().hold(at, String(pin.kind))
	_n().site_work.finish_pin(pin)


## 핀의 전투를 다 이김: 종류별 일 → 확보 → 딸린 일 (숨은 자리 · 서브 · 부탁) → 종류별 덤 → 보상
func _clear_pin(pin: Dictionary, at: String) -> void:
	var night: NightMapLogic = _n()
	match String(pin.kind):
		"boss":
			_won_boss(at)
		"beast":
			_won_beast(at)
		"dwarf_quest":  # 드워프 의뢰 (C-099): 이긴 자리에서 고름 (C-322)
			pin.village_quest = "dwarf_village"
		"ruin":
			night.message.emit(night.site_work.open_treasure(1.0))
		"abduct":
			_won_village(pin, at)
		"lamp":
			if bool(pin.get("lamp_lost", false)):  # 이겼지만 등은 빼앗김: 새벽에 못 지킨 것으로
				night.flags[Flags.ACT2_TRIED] = true
				night.message.emit(String(Act2Plan.SAID.lamp_taken))
			else:
				_won_lamp(String(pin.lamp), at)
		"land_raid":
			var keep: bool = bool(pin.get("keep", false))  # 아니면 되찾기
			if bool(pin.get("lamp_lost", false)):
				night.flags[Flags.ACT2_FOUGHT] = true
				night.message.emit(String(Act2Plan.SAID.lamp_taken))
			else:
				night.flags[Flags.ACT2_RAID + String(pin.land)] = true
				night.message.emit(String(Act2Plan.MARCH.raid_won if keep else Act2Plan.SAID.retake_won))
			_back_home(String(Act2Plan.MARCH.raid_home if keep else Act2Plan.SAID.retake_home))
		"fortress":
			night.flags[Flags.ACT2_DONE] = true
			night.story_pending = Act2Plan.ENDING
			night.returned = true
		"land_guard":
			_won_guard(String(pin.land), at)
		"land_lord":  # 이긴 자리에서 점령 · 동맹을 고름
			pin.land_after = String(pin.land)
			night.flags[Flags.SLAIN + at] = true
	night.hold(at, String(pin.kind))  # 확보한 길 (C-174 ④)
	if pin.has("hidden_reward"):  # 숨은 자리 (C-112 ⑦)
		night.site_work.hidden_reward(String(pin.hidden_reward))
	if pin.has("side"):  # 서브 퀘스트 (C-141)
		night.side_won(pin)
	if pin.has("village_quest"):
		_won_errand(pin)
	_extras(pin, at)
	if pin.has("trinket"):  # 정해진 장신구 (C-098 늑대 우두머리 → 늑대 이빨 목걸이)
		night.specials.append({"type": "trinket", "id": String(pin.trinket)})
		night.message.emit("우두머리의 송곳니를 뽑았다. (장신구: 늑대 이빨 목걸이)")
	_reward(pin)
	if pin.kind in ["abduct", "base"] and is_same(night.pins.get(at), pin):  # 마을 · 거점 핀은 늘 있음 (C-112 ⑤)
		night.pins[at] = night.pins_maker.make_pin(String(pin.kind), at, [])
	elif pin.kind == "lamp":  # 등이 사라진 거점은 보통 거점으로
		night.pins[at] = night.pins_maker.make_pin("abduct" if night.village_id(at) != "" else "base", at, [])


## 이웃의 등을 들고 나옴 (2막): 그 땅 바깥이 어두워지고, 그 거점의 포탈로 돌아올 수 있음
func _won_lamp(realm: String, at: String) -> void:
	var night: NightMapLogic = _n()
	Act2Plan.stole(night.flags, realm)
	night.path_cache.clear()
	night.home_cache.clear()
	night.message.emit(String(Act2Plan.land(realm).get("lamp_won", "")) if Act2Plan.land(realm).has("lamp_won") else BattleTypes.fill_name(String(Act2Plan.SAID.lamp_won), String(Act2Plan.land(realm).lamp)))
	if night.flags.has(Flags.GATE_FIXED):
		night.open_base(at)
	else:
		night.deed_base(at)
	if bool((Act2Plan.land(realm).mate as Dictionary).get("early", false)) and not night.flags.has(Flags.ACT2_MET + realm):  # 종을 치던 로완을 그 자리에서 만남
		night.site_work.meet_mate(realm)


## 경비를 넘음: 안쪽 길이 열리고, 갇힌 동료를 구함
func _won_guard(realm: String, at: String) -> void:
	var night: NightMapLogic = _n()
	night.flags[Flags.SLAIN + at] = true
	night.flags[Flags.ACT2_DUEL + realm] = Act2Plan.GUARD
	night.clear_gate(realm)
	night.party_heal_pct += 25
	if not night.flags.has(Flags.ACT2_MET + realm):
		night.message.emit(String(Act2Plan.land(realm).guard.won))
		night.site_work.meet_mate(realm)


## 강한 몹 처치 (C-119): 다시 안 나옴
func _won_boss(at: String) -> void:
	var night: NightMapLogic = _n()
	if night.map.strong.has(at):  # 강적 처치 (C-119): 다시 안 나옴 · 그 영지 분노 +
		night.flags[Flags.SLAIN + at] = true
		if at == NightMapLogic.FANG_SITE and night.side_open():
			night.open_side_path()
		if night.site_role(at) == "elite" and night.site_realm(at) != "" and not night.west_only:  # 띠 1 열쇠 (C-163). 서장 송곳니는 서장이 끝나며 조용히
			night.note_familiar(night.site_realm(at), 1)
		if night.site_realm(at) == "east" and night.site_role(at) == "elite":  # 검문소 대장 (C-138)
			night.checkpoint_slain = true
		if String(night.map.strong[at].unit) == "ash_fang":  # 은빛 인장 (C-120): 늑대인간 부족 떡밥 — 새벽 소식에 한 줄
			night.notes.append("세바스: 잿빛 송곳니의 목에 은빛 인장이 걸려 있었습니다. 짐승이 스스로 찰 물건은 아닙니다. 숲 깊은 곳에 주인이 있습니다.")
			night.message.emit("송곳니의 목에서 은빛 인장을 떼어 냈다.")


## 짐승: 시체를 꾸밀 수 있음 (가짜 뱀파이어 사냥, C-057)
func _won_beast(at: String) -> void:
	var night: NightMapLogic = _n()
	if night.fake_hunt_allowed and not night.fake_hunt_done:  # C-057
		night.fake_hunt_site = at
		night.message.emit("늑대 시체를 꾸밀 수 있다. (가짜 뱀파이어 사냥: +1시간 → 내일 의심 −)")


## 마을 빼 오기 · 습격 (C-112)
func _won_village(pin: Dictionary, at: String) -> void:
	var night: NightMapLogic = _n()
	if bool(pin.get("abduct_force", false)):
		night.flags[Flags.RAIDED + night.village_id(at)] = true  # 습격도 한 번 (C-332)
		if night.village_dwarf(at):
			night.specials.append({"type": "dwarf_residents", "n": night.rules.abduct_force})
			night.message.emit("드워프 %d명을 끌고 간다." % night.rules.abduct_force)
		elif night.village_data(at) != null:  # 다른 마을 습격 (C-112 ⑥)
			var raided: Dictionary = night.village_data(at).raid_loot
			for key: String in raided:
				night.site_work.add_loot(key, int(raided[key]))
			night.message.emit("마을을 털었다: %s" % night.loot_text(raided))


## 마을 의뢰 (C-112 ⑥). 이긴 뒤 고르는 의뢰 (C-322)는 표시만 (옛 저장의 핀도)
func _won_errand(pin: Dictionary) -> void:
	var night: NightMapLogic = _n()
	if not (night.village_data(String(pin.village_quest)).quest.get("after", []) as Array).is_empty():
		pin.village_after = true
	else:
		night.site_work.village_quest_done(String(pin.village_quest), String(pin.get("vq", "")))
		if pin.has("vq"):
			night.message.emit(String(night.village_data(String(pin.village_quest)).quest_choice(String(pin.vq)).get("text", "")))
		elif night.village_data(String(pin.village_quest)).quest.has("text"):
			night.message.emit(String(night.village_data(String(pin.village_quest)).quest.text))


## 종류별 덤: 거점 열기 · 점령 · 설계도 · 문지기 뒤의 길
func _extras(pin: Dictionary, at: String) -> void:
	var night: NightMapLogic = _n()
	var zone: String = String(night.map.site(at).get("zone", ""))
	match String(pin.kind):
		"base":  # 거점 마을 일 · 짧은 전투 (C-117)
			if bool(pin.get("base_fight", false)):
				night.deed_base(at)
		"abduct":
			if bool(pin.get("occupy", false)):
				_occupy(at)
		"ruin":
			if zone == "south_entry" and night.rng.randf() < night.rules.blueprint_chance:
				night.site_work.blueprint("donor_fountain")
		"boss":
			_boss_spoils(at)


## 점령 (C-112 ⑤): 내 마을 · 매일 새벽 공물 · 출전 위치
func _occupy(at: String) -> void:
	var night: NightMapLogic = _n()
	night.flags[Flags.OCCUPIED + night.village_id(at)] = true
	night.home_cache.clear()
	night.flags.erase(Flags.HOSTILE + night.village_id(at))
	night.message.emit("%s 점령! 이제 내 마을이다. 매일 새벽 공물이 오고, %s." % [String(night.map.site(at).name), "마을 안의 포탈을 누르면 여기서 출전할 수 있다" if night.can_link(at) else "포탈로 여기서 출전할 수 있다"])


## 강한 몹이 남긴 것: 서쪽 송곳니의 인장 · 문지기 뒤의 길 · 장신구
func _boss_spoils(at: String) -> void:
	var night: NightMapLogic = _n()
	if night.site_realm(at) == "west" and night.site_role(at) == "elite":
		var fang_gain: int = night.gain_blood(NightMapLogic.FANG_BLOOD)  # 새 이야기 (C-228 단계 4): 설계도 대신 피 6 · 은빛 인장 이야기
		night.message.emit("송곳니의 목에 은빛 인장이 걸려 있다. 하겐: 「늑대 목에 누가 이런 걸 걸었겠소.」" + (" (피 +%d)" % fang_gain if fang_gain > 0 else ""))
	if night.site_role(at) == "gate":  # 문지기 (C-117): 안쪽 길이 열림
		night.clear_gate(night.site_realm(at))
		if night.site_realm(at) == NightMapLogic.ACT1_FINALE_REALM:  # 금니의 장부 (C-133 메인퀘스트 4단계 끝): 글 장면 + 새벽 소식 맨 위 일기
			night.story_pending = NightMapLogic.VARG_LEDGER
			night.notes.insert(0, "미라벨의 일기: 「길을 안내한 사냥꾼이 있었다. 등불 하나. 그 등불이 남작이 되어 있었다.」")
			night.reveal_hidden("vampire_keep", "세바스: 「장부 끝장에 옛 지도가 끼워져 있었습니다. 남과 서 사이 — 붉은 문장이 그려진 자리입니다.」")  # C-176
	if night.map.strong.has(at) and String(night.map.strong[at].unit) == "ash_fang":  # 잿빛 송곳니 (C-139 서장 21): 이빨은 여기 없음
		night.message.emit("송곳니의 입을 벌려 보니, 이빨 하나가 비어 있다. 하겐이 그 자리를 오래 본다.")  # 이빨은 숨은 자리에 (CoreHunt)
	else:
		night.specials.append({"type": "trinket", "source": "boss"})  # 보스 장신구 (C-056)


## 종류별 보상 (C-053). 포로 호송대는 풀어 줄지 고르는 창이 남음
func _reward(pin: Dictionary) -> void:
	var night: NightMapLogic = _n()
	var at: String = night.pin_site(pin)
	if pin.has("village_after"):  # 부탁 전투 (C-322): 고르는 창이 남음, 짐은 고른 대로
		return
	if pin.has("road_after") or pin.has("land_after"):
		return
	match String(pin.kind):
		"elite":  # 정예 무리 (C-117): 보물상자
			night.message.emit(night.site_work.open_treasure(1.0))
		"base_quest":
			night.message.emit("의뢰를 마쳤다.")
			night.deed_base(String(pin.get("base", "")))
		"clue":
			if not pin.has("tclue"):
				night.message.emit(night.site_work.take_clue(pin))
				night.use_up(at)
		"twig_small", "twig_good", "twig_great":
			night.message.emit(night.site_work.twig_reward(pin))
		"wanted":
			night.flags[Flags.WANTED + String(pin.get("wanted", ""))] = true
			night.site_work.add_loot("gold", int(pin.get("gold", 50)))
			night.message.emit("현상수배 %s 처치! 현상금 금화 +%d" % [String(pin.get("wanted_name", "")), int(pin.get("gold", 50))])
		"caravan":
			night.site_work.add_loot("gold", night.rules.caravan_gold)
			night.site_work.add_loot("plank", night.rules.caravan_goods)
			night.site_work.add_loot(ActGoods.mat("alch_oil"), night.rules.caravan_alch_oil)
			night.message.emit("상단의 짐: 금화 +%d · 판자 +%d · %s +%d" % [night.rules.caravan_gold, night.rules.caravan_goods, night.item_name(ActGoods.mat("alch_oil")), night.rules.caravan_alch_oil])
		"convoy":
			pin.freed = true
			night.message.emit("경비가 쓰러졌다. 사슬에 묶인 포로들이 영주를 본다.")
			return
		"workshop":
			night.specials.append({"type": "blueprint", "id": "blast_furnace"})
			night.site_work.add_loot("steel", night.rules.workshop_iron)
			night.message.emit("공방: 설계도 1 · 강철 +%d" % night.rules.workshop_iron)
		"baron":
			night.baron_pushed = true
			night.site_work.add_loot("gold", night.rules.baron_gold)
			night.message.emit("남작군을 밀어냈다. 금빛 깃발이 %d칸으로 물러간다. (금화 +%d)" % [int(night.baron.get("base", night.rules.baron_start_k)), night.rules.baron_gold])
		"siege":
			night.siege_result = "held"
			night.message.emit("거점을 지켜 냈다. 포위하던 군대가 물러간다.")
	night.site_work.magic_site_bonus(at)
	night.site_work.finish_pin(pin)
