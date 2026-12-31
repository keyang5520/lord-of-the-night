extends "res://tests/support/nightmap_test.gd"
## 종족 마을 · 거점

var _act2: TerritoryRules  # 붙잡아 둠 (놓으면 캐시가 풀려 원래 규칙으로)


func _tests() -> void:
	_act2 = load("res://data/territory/rules.tres")  # 마을 의뢰는 2막 몫: 여기서만 켜고 재료도 원래대로
	_act2.act1_off = PackedStringArray()
	_act2.act1_swap = {}
	ActGoods.off = true  # 2막 재료 표까지 봄 (1막 바꿈은 test_day_flow)
	_run("C-117 포탈 거점: 마을 일 → 열림 → 출전 · 쉬기 · 밤 끝", _test_bases)
	_run("C-112 ⑥: 마을 3곳 (늑대인간 · 고블린 · 망령)", _test_villages_more)
	_run("C-322 ①: 마을 틀 (칸 지도 · 길 · 이름)", _test_village_maps)
	_run("C-322 ②: 늑대인간 부락 (냄새 쫓기 · 맞바꿈 · 달맞이 · 길잡이)", _test_wolf_village)
	_run("C-322 ②: 부탁 「은독에 미친 식구들」", _test_wolf_task)
	_run("C-322 ③: 고블린 (세 컵 · 흥정 · 떨이 · 무거운 짐)", _test_goblin_village)
	_run("C-322 ④: 망령 (이름 · 이야기 · 미사 · 반지)", _test_wraith_village)
	_run("C-322 ⑤: 드워프 (모루 · 주문판 · 맥주 · 새김돌 · 갱도)", _test_dwarf_village)
	_run("C-322 ⑥ ⑦: 작은 마을 여덟", _test_small_villages)
	_run("C-099: 드워프 호감 (선물 · 강철 사기 · 약탈 −30 · 분노 60↑ 멈춤 · 의뢰 · 60/100 보상)", _test_dwarf_favor)


## C-174 자동 이동: 가 본 칸을 따라 먼 칸까지 (한 칸씩 간 것과 같은 시간) · 멈추는 칸 · 🌅 · 확보한 길 · 되찾기
## C-117 포탈 거점: 걸어서 닿아 마을 일 (선물 · 의뢰 · 짧은 전투)을 풀면 열림 → 다음 밤 출전 위치 · 쉬기 · 거기서 밤 끝
## 성의 포탈이 멀쩡한 밤에 마을의 포탈을 누름 (C-335). 이어졌으면 true — 작은 마을은 마을 일을 풀어야 눌림
func _link(night: NightMapLogic, at: String) -> bool:
	var stand: String = night.site
	night.flags["gate_fixed"] = true
	night.site = night.village_site(at) if NightMapLogic.VILLAGES.has(at) else at
	night.link_base(night.site)
	var open: bool = night.base_open(night.site)
	night.site = stand
	return open


func _test_bases() -> void:
	var night: NightMapLogic = _night(6)
	night.pins_maker.place_pins()
	night.night_length = 99999
	var bases: Array[String] = night.map.sites_by_role("base")
	_check(bases.all(func(at: String) -> bool: return night.pins.has(at) and String(night.pins[at].kind) == ("abduct" if night.village_id(at) != "" else "base")), "거점 16곳에 늘 핀 (종족 마을 거점은 마을 핀)")
	_check(night.home_targets() == ["castle"] and not night.base_open("w_t14"), "처음엔 성에서만 출전 · 밤 끝")
	# 의뢰 (예전 규칙 그대로인 자리로)
	night.map = night.map.duplicate(true)
	night.map.site("w_t14")["task"] = "quest"
	_stand(night, "w_t14")
	var ids: Array = night.site_work.pin_options().map(func(o: Dictionary) -> String: return String(o.id))
	_check(ids == ["base_quest", "pass"] and night.pin_title().contains("성의 포탈을 고치면"), "닫힌 거점 (14칸): 의뢰 / 지나간다")
	var before: int = night.minutes
	var said: String = night.site_work.act("base_quest")
	var quests: Array = night.pins.values().filter(func(p: Dictionary) -> bool: return p.kind == "base_quest")
	_check(quests.size() == 1 and String(quests[0].base) == "w_t14" and night.minutes == before + night.rules.base_quest_minutes and night.sites_within("w_t14", 2).has(String(quests[0].site)) and night.site_visible(String(quests[0].site)), "의뢰를 받으면 두 칸 안에 의뢰 핀 (%s) · +10분" % said)
	_check(not night.site_work.pin_options()[0].enabled, "의뢰는 한 번만 받음")
	var target: String = String(quests[0].site)
	night.battle_requested.connect(func(_r: Dictionary) -> void: pass)
	var path: Array = night.route("w_t14", target).path
	for i in range(1, path.size()):
		if String(path[i]) != target:
			night.pins.erase(String(path[i]))
		night.move_to(String(path[i]))
	_check(night.site == target and night.is_waiting_battle(), "의뢰 자리 도착 → 전투")
	night.fight.resolve_battle(BattleOutcome.Result.VICTORY)
	_stand(night, "w_t14")
	_check(night.site_work.pin_options()[0].id == "base_info", "마을 일을 풀어도 성의 포탈이 부서졌으면 못 이음 (C-335)")
	_check(_link(night, "w_t14") and night.flags.has("base_open:w_t14") and night.home_targets().has("w_t14"), "의뢰를 이긴 뒤 누르면 거점의 포탈이 이어짐")
	# 열린 거점: 쉬기 · 회복약 · 밤 끝
	_stand(night, "w_t14")
	night.loot["gold"] = 100
	ids = night.site_work.pin_options().map(func(o: Dictionary) -> String: return String(o.id))
	_check(ids == ["rest", "perk", "base_buy", "end_night", "pass"], "열린 거점: 쉬기 · 회복약 · 밤 끝 · 지나간다 (%s)" % [ids])
	night.site_work.act("rest")
	_check(night.party_heal_pct == night.rules.base_rest_heal_pct and night.base_rested and not night.site_work.pin_options()[0].enabled, "쉬기: 파티 HP +25% · 밤에 한 번")
	night.site_work.act("base_buy")
	_check(int(night.loot.get("potion_small", 0)) == 1 and not night.pin_here().is_empty(), "회복약을 사도 거점 핀은 그대로")
	night.site_work.act("pass")
	_check(not night.pin_here().is_empty(), "[지나간다]: 거점 핀은 늘 있음")
	_stand(night, "w_t16")
	night.walked.clear()  # 의뢰 자리까지 걸은 길 (절반)이 섞이지 않게
	_check(night.nearest_home("w_t16") == "w_t14" and night.home_minutes() == 60, "밤 끝은 가장 가까운 성 · 열린 거점 (16칸에서 거점 ②까지 1시간)")
	night.go_home()
	_check(night.returned and night.site == "w_t14", "[귀환] → 가까운 거점에서 밤 끝 (포탈로 성에)")
	# 선물 · 짧은 전투 (20칸)
	var gift: NightMapLogic = _night(6)
	gift.map = gift.map.duplicate(true)
	gift.pins_maker.place_pins()
	gift.map.site("p_ne")["task"] = "gift"
	_stand(gift, "p_ne")
	var g: Dictionary = gift.site_work.pin_options()[0]
	_check(g.id == "base_gift" and not g.enabled, "선물: 오늘 밤 모은 금화가 모자라면 못 고름")
	gift.loot["gold"] = 50
	gift.site_work.act("base_gift")
	_check(_link(gift, "p_ne") and int(gift.loot.gold) == 50 - gift.rules.base_gift_gold, "선물 (금화 30) → 포탈 열림")
	gift.site_work.act("end_night")
	_check(gift.returned, "열린 거점에서 [여기서 밤을 끝낸다]")
	var fight: NightMapLogic = _night(6)
	fight.pins_maker.place_pins()
	_stand(fight, "n_t20")
	fight.battle_requested.connect(func(_r: Dictionary) -> void: pass)
	_check(fight.site_work.pin_options()[0].id == "base_fight", "진지 (20칸): 짧은 전투")
	fight.site_work.act("base_fight")
	_check(fight.is_waiting_battle() and not fight.base_open("n_t20"), "진지를 치면 전투")
	fight.fight.resolve_battle(BattleOutcome.Result.VICTORY)
	_check(_link(fight, "n_t20") and fight.pin_here().kind == "base", "이기면 포탈 열림 · 거점 핀은 남음")
	# 런: 출전 위치 = 성 + 열린 거점
	var run := RunState.new(load("res://data/run/stage1_field.tres"))
	run.start()
	run.opening.skip()  # 서장 (C-139)을 건너뛰고 중간부터
	_check(run.deploy_options().size() == 1, "런: 처음엔 성만")
	run.field_flags["base_open:n_t7"] = true
	run.sync_portal()  # 거점이 이어졌으면 성의 포탈도 켜짐 (C-335)
	run.set_deploy("n_t7")
	_check(run.deploy_options().size() == 2 and run.deploy_site == "n_t7" and String(run.deploy_options()[1].name).contains("드워프 교역 마을"), "출전 위치: 성 / 드워프 교역 마을")
	var from: NightMapLogic = run.make_night_map()
	_check(from.site == "n_t7" and from.home_site == "n_t7" and from.minutes == 0 and from.home_minutes() == 0 and not from.is_waiting_battle() and not from.pin_here().is_empty(), "거점에서 출발: 이동 0분 · 전투 없음 · 거점 핀 그대로")
	run.set_deploy("n_t14")
	_check(run.deploy_site == "castle", "안 열린 곳은 못 고름 → 성")
	_check(run.portal_level() == 1 and from.portal_on and from.site_work.pin_options().any(func(o: Dictionary) -> bool: return o.id == "portal_hop" and not o.enabled), "포탈 1레벨: [포탈로 건너간다]가 있고, 이은 마을이 하나뿐이면 회색 + 까닭")
	run.set_deploy("n_t7")
	var hop_to: String = String(from.map.sites_by_role("base", "east").filter(func(id: String) -> bool: return int(from.map.site(id).get("trunk_k", 0)) == 14 or String(id).begins_with("e_"))[0])
	run.field_flags["base_open:" + hop_to] = true
	var hop: NightMapLogic = run.make_night_map()
	var hop_opt: Array = hop.site_work.pin_options().filter(func(o: Dictionary) -> bool: return o.id == "portal_hop")
	_check(hop.portal_on and hop_opt.size() == 1 and bool(hop_opt[0].enabled) and hop.site_work.portal_hop_targets() == [hop_to], "포탈 1레벨부터 거점 핀 창에 [포탈로 건너간다] (C-171, %s)" % [hop.site_work.portal_hop_targets()])
	var at_min: int = hop.minutes
	_check(hop.site_work.portal_hop(hop_to) != "" and hop.site == hop_to and hop.minutes == at_min and not hop.is_waiting_battle(), "건너가기: 0분 · 전투 없음 → %s" % hop_to)
	var many: bool = true
	for i in 8:
		many = many and hop.site_work.portal_hop("n_t7" if hop.site == hop_to else hop_to) != ""
	_check(many and hop.minutes == at_min and hop.site == hop_to, "몇 번이든 건너감 (이어서 8번 · 0분)")
	_check(hop.site_work.portal_hop("s_t14") == "", "안 이은 마을로는 못 감")
	var hop_load: NightMapLogic = NightMapLogic.from_dict(hop.to_dict(), hop.rules)
	_check(hop_load.portal_on and hop_load.site_work.can_portal_hop(), "밤 중 저장 뒤에도 건너감")
	var old_save: Dictionary = hop.to_dict()
	old_save.erase("portal_on")
	old_save["portal_hops_max"] = 0
	_check(NightMapLogic.from_dict(old_save, hop.rules).site_work.can_portal_hop(), "횟수로 적던 옛 밤 중 저장도 건너감")
	var hop2: NightMapLogic = run.make_night_map()
	hop2.siege_site = hop_to
	hop2.pins[hop_to] = {"kind": "siege", "site": hop_to, "battles": ["wolf"], "index": 0, "done": false}
	_check(not hop2.site_work.portal_hop_targets().has(hop_to) and not hop2.site_work.can_portal_hop(), "포위된 거점은 목록에 없음")
	run.field_flags["hostile:dwarf_village"] = true
	_check(not run.deploy_options().any(func(o: Dictionary) -> bool: return o.id == "n_t7"), "적대가 된 마을 거점은 닫힘")


## C-112 ⑤: 마을 빼 오기 → 적대 (가게 닫힘 · 습격 · 점령) → 점령 3전 → 내 마을 (값 ×1.5 · 다 열림 · 공물 · 포탈 거점)
## C-112 ⑥: 늑대인간 부락 · 고블린 땅굴 시장 · 망령 수도원 — 지도 자리 · 호감 · 가게 · 의뢰 · 의식 · 도박 · 종 · 습격
func _test_villages_more() -> void:
	var night: NightMapLogic = _night(16)
	for id: String in ["wolf_village", "goblin_market", "wraith_abbey"]:
		var data: VillageData = night.village_data(id)
		_check(night.village_site(id) != "" and data != null and data.buildings.size() >= 4 and data.occupy_battles.size() == 3 and not night.map.site(String(data.quest.site)).is_empty(), "%s: 거점 자리 · 데이터 · 건물 · 점령 전투 3 · 의뢰 자리" % id)
		var ok_enemies: bool = true
		for group: String in data.occupy_battles + [data.raid_battle]:
			for e: String in group.split("|"):
				if not ResourceLoader.exists("res://data/enemies/%s.tres" % e):
					ok_enemies = false
		_check(ok_enemies, "%s: 전투 적이 다 있음" % id)
	night.site = WOLF
	night.loot = {"meat": 3, "gold": 100}
	night.pins[WOLF] = night.pins_maker.make_pin("abduct", WOLF, [])
	var _ids: Array = night.site_work.pin_options().map(func(o: Dictionary) -> String: return String(o.id))
	var wolf := VillageLogic.new(night, night.village_data(WOLF))
	_check(wolf.favor() == 20 and not wolf.is_open(wolf.data.building("trade_fire")), "호감 20에서 시작 · 교역 모닥불 (30) 닫힘")
	wolf.act("chief_tent", "gift:meat")
	_check(wolf.favor() == 30 and wolf.is_open(wolf.data.building("trade_fire")) and int(night.loot.get("meat", 0)) == 0 and _link(night, WOLF), "고기 3 선물 → 호감 30 · 모닥불 열림 · 거점 포탈 열림")
	wolf.act("shaman_hut", "rumor")
	_check(night.flags.has("heard:moon_gate") and night.site_visible("h_moon_gate") == night.site_visible("w_b2_2_w2") and night.pins.has("h_moon_gate"), "주술사 소문 → 달의 문 단서 (숨은 칸이 드러남 · 지키는 무리)")
	var quest: Array = wolf.options("chief_tent").filter(func(o: Dictionary) -> bool: return o.id == "quest")
	_check(not quest.is_empty() and quest[0].enabled, "호감 30: 사냥 의뢰")
	wolf.act("chief_tent", "quest")
	var qsite: String = String(wolf.data.quest.site)
	_check(night.pins.has(qsite) and night.pins[qsite].has("village_quest") and night.pins[qsite].kind == "village_task", "부탁 → 그 자리에 부탁 핀")
	night.flags["favor:wolf_village"] = 70
	night.blood_pool = 50
	wolf.act("moon_rite", "moon_rite")
	_check(int(night.flags.get("wolf_peace_until", -1)) == 16 + night.rules.moon_rite_days, "달 의식 (아무 밤): 피 20 → 7일 동안 늑대 무리 없음")
	night.pins_maker._place_wolfpack([])
	_check(not night.pins.values().any(func(p: Dictionary) -> bool: return p.kind == "wolfpack"), "의식 뒤엔 늑대 무리가 안 나옴")

	var gob: NightMapLogic = _night(16)
	gob.site = GOBLIN
	gob.loot = {"gold": 200, "moon_fang": 1}
	gob.flags["favor:goblin_market"] = 50
	var g := VillageLogic.new(gob, gob.village_data(GOBLIN))
	_check(g.junk.size() == 3 and g.options("junk_stall").size() == 6, "잡동사니 노점: 물건 3개 (사기 · 깎기)")
	g.act("junk_stall", "junk:0")
	_check(not g.options("junk_stall")[0].enabled, "산 물건은 「팔렸다」")
	var fang: Array = g.options("fence").filter(func(o: Dictionary) -> bool: return o.id == "fence:moon_fang")
	_check(not fang.is_empty() and g.fence_price("moon_fang") > 0, "장물아비: 달의 송곳니를 상점보다 비싸게 (%d)" % g.fence_price("moon_fang"))
	g.act("map_seller", "buy_map")
	_check(gob.flags.has("map:goblin_den"), "지도 장수: 금화 100 → 고블린 비밀 굴 지도")

	var ab: NightMapLogic = _night(16)
	ab.site = ABBEY
	ab.flags["favor:wraith_abbey"] = 70
	var w := VillageLogic.new(ab, ab.village_data(ABBEY))
	w.act("bell_tower", "bell")
	_check(ab.suspicion_cut == ab.rules.bell_suspicion and not w.options("bell_tower")[0].enabled, "망령의 종: 내일 의심 −3 · 하룻밤 1번")
	w.act("abbot_room", "abbot")
	_check(int(ab.loot.get("rune_stone", 0)) == ab.rules.abbot_runes, "옛 부원장의 방: 룬 돌 (C-335)")
	ab.site_work.village_quest_done("wraith_abbey")
	_check(ab.flags.has("heard:saint_tomb") and ab.village_favor("wraith_abbey") == 90 and _link(ab, ABBEY), "죽은 자의 소원을 마침 → 호감 +20 · 성자의 묘 단서 · 거점 포탈 열림")
	ab.site = "s_t9"
	ab.village_fight_favor({"kind": "church"})
	_check(ab.village_favor(ABBEY) == 92 and ab.village_favor("wraith_abbey") == 92, "교회와 싸우면 망령 호감 +2 (자리 · 마을 id 어느 쪽으로 물어도)")

	var raid: NightMapLogic = _night(16)
	raid.site = GOBLIN
	raid.pins[GOBLIN] = raid.pins_maker.make_pin("abduct", GOBLIN, [])
	raid.battle_requested.connect(func(_r: Dictionary) -> void: pass)
	raid.site_work.act("force")
	raid.fight.resolve_battle(BattleOutcome.Result.VICTORY)
	_check(raid.village_hostile(GOBLIN) and raid.flags.has("hostile:goblin_market") and int(raid.loot.get("gold", 0)) >= 60 and raid.specials.all(func(s: Dictionary) -> bool: return s.type != "dwarf_residents") and not raid.pin_here().is_empty(), "고블린 시장 습격: 적대 · 금화 · 연금 기름 (드워프 영지민 아님) · 마을 핀은 남음")


## C-322 ①: 네 마을 모두 입구 → 모든 문까지 길이 이어짐 · 건물이 안 겹침 · 걷는 칸에 안 걸침 · 이름이 한 가지
func _test_village_maps() -> void:
	var night: NightMapLogic = _night(16)
	for id: String in NightMapLogic.VILLAGES:
		var data: VillageData = night.village_data(id)
		var land: Dictionary = data.land_data()
		var area := Rect2(0, 0, 576, 324)
		var spots: Dictionary = {}
		var off: PackedStringArray = []
		for b: Dictionary in data.clickables():
			var at: Vector2 = data.spot(String(b.id))
			if not area.has_point(at) or spots.has(at) or b.has("cell"):
				off.append(String(b.id))
			spots[at] = true
		_check(not land.is_empty() and off.is_empty() and data.buildings.all(func(b: Dictionary) -> bool: return data.spot(String(b.id)).is_finite()) and (land.buildings as Dictionary).size() == data.clickables().size(),
			"%s: 자리표에 건물 %d곳이 다 있고 화면 (576×324) 안 · 겹친 자리 없음 %s" % [data.display_name, data.clickables().size(), off])
		var lines: Array = land.get("walks", []) + ([land.pups] if land.has("pups") else [])
		var stray: int = 0
		for line: Array in lines:
			for p: Array in line:
				if not area.grow(1).has_point(Vector2(float(p[0]), float(p[1]))):
					stray += 1
		_check(stray == 0 and (land.get("people", []) as Array).size() >= 8 and (data.race == "wraith" or not lines.is_empty()), "%s: 걷는 길 %d줄이 화면 안 · 사람 %d명" % [data.display_name, lines.size(), (land.get("people", []) as Array).size()])
		var said: PackedStringArray = []
		for result: String in (data.quest.get("choices", []) + data.quest.get("after", []) + data.quest.get("dawn", [])).map(func(c: Dictionary) -> String: return String(c.id)):  # 마을에 남는 것: 자리는 자리표, 말은 .tres
			for prop: Dictionary in data.props_for(result):
				if not area.has_point(prop.at):
					said.append("%s %s 화면 밖" % [result, prop.art])
		var with_say: int = data.props.filter(func(p: Dictionary) -> bool: return String(p.get("say", "")) != "").size()
		var kept: Dictionary = {}
		for result: String in (data.quest.get("choices", []) + data.quest.get("after", []) + data.quest.get("dawn", [])).map(func(c: Dictionary) -> String: return String(c.id)):
			for prop: Dictionary in data.props_for(result):
				if String(prop.say) != "":
					kept[prop.at] = true
		_check(said.is_empty() and data.props.size() == (land.get("props", []) as Array).size() and kept.size() == with_say and data.props.all(func(p: Dictionary) -> bool: return not p.has("cell")),
			"%s: 마을에 남는 것 %d개의 자리 · 말이 짝이 맞음 %s" % [data.display_name, data.props.size(), said])
		_check(String(night.map.site(night.village_site(id)).name) == data.display_name, "지도 이름 = 마을 이름 (%s)" % data.display_name)
		_check(data.stage_names.size() == 4 and data.stage_name(29) == data.stage_names[0] and data.stage_name(30) == data.stage_names[1] and data.stage_name(70) == data.stage_names[3] and data.first_text != "" and data.first_sebas != "", "호감 이름 넷 · 처음 글")
		for b in data.buildings:
			if not ResourceLoader.exists("res://assets/pixel/village/%s.png" % b.id):
				_check(false, "그림 없음: %s" % b.id)


## C-322 ②: 냄새 쫓기 (답이 꼭 하나 · 밤에 한 번 · 이기면 포탈 · 내 마을 · 적대) · 맞바꿈 · 달맞이 시각 · 길잡이 늑대 · 저장
func _test_wolf_village() -> void:
	var rng := RandomNumberGenerator.new()
	var data: VillageData = load(NightMapLogic.VILLAGES.wolf_village)
	var bad: int = 0
	for i in 1000:
		rng.seed = i
		var beast: Dictionary = data.play_data.beasts[i % 4]
		var forks: Array[Dictionary] = VillageTrail.trail_forks(beast, rng)
		for f in forks.size():
			var same: int = 0
			for p: Dictionary in forks[f].prints:
				same += 1 if VillageTrail.look_same(p, beast, VillageTrail.TRAIL_SEEN[f]) else 0
			if same != 1 or forks[f].prints.size() != 3 or not VillageTrail.look_same(forks[f].prints[int(forks[f].answer)], beast, VillageTrail.TRAIL_SEEN[2]):
				bad += 1
	_check(bad == 0, "냄새 쫓기: 씨앗 1,000개에서 갈림마다 답이 꼭 하나 (어긋남 %d)" % bad)
	for hits in 4:
		var n: NightMapLogic = _wolf_night({})
		var v := VillageLogic.new(n, n.village_data(WOLF))
		var play := VillagePlay.make(v)
		play.begin()
		for i in 3:
			var answer: int = int(play.forks[i].answer)
			play.pick(answer if i < hits else (answer + 1) % 3)
		_check(play.over and play.hits == hits and n.minutes == 20 and v.favor() == 20 + [0, 0, 5, 10][hits] and int(n.loot.get("meat", 0)) == [0, 2, 4, 6][hits] and int(n.loot.get("hide", 0)) == [0, 0, 1, 3][hits] and not n.base_open(WOLF), "%d번 맞힘: 고기 · 가죽 · 호감 · 포탈은 놀이로 안 열림" % hits)
		_check(not VillagePlay.make(v).begin() and not v.options("trail_head")[0].enabled, "밤에 한 번")
	var quit: NightMapLogic = _wolf_night({})
	var qp := VillagePlay.make(VillageLogic.new(quit, quit.village_data(WOLF)))
	qp.begin()
	qp.pick(int(qp.forks[0].answer))
	qp.quit()
	_check(not bool(qp.result.won) and quit.loot.is_empty() and not quit.base_open(WOLF) and quit.flags.has("played:wolf_village:16"), "그만두면 진 것")
	var mine: NightMapLogic = _wolf_night({"meat": 12})
	mine.flags["occupied:wolf_village"] = true
	var mv := VillageLogic.new(mine, mine.village_data(WOLF))
	var mp := VillagePlay.make(mv)
	mp.begin()
	for i in 3:
		mp.pick(int(mp.forks[i].answer))
	_check(mv.favor() == 20 and int(mine.loot.meat) == 18, "내 마을: 얻는 것은 같고 호감은 그대로")
	mv.act("trade_fire", "barter:0")
	_check(int(mine.loot.meat) == 12 and int(mine.loot.moon_herb) == 1, "내 마을 맞바꿈: 내는 수 ×1.5 (4 → 6)")
	var foe: NightMapLogic = _wolf_night({})
	foe.flags["hostile:wolf_village"] = true
	var fv := VillageLogic.new(foe, foe.village_data(WOLF))
	_check(not VillagePlay.make(fv).begin() and fv.options("trail_head")[0].id == "closed", "적대면 놀이도 닫힘")

	var night: NightMapLogic = _wolf_night({"meat": 40, "gold": 500})
	night.flags["favor:wolf_village"] = 50
	var v := VillageLogic.new(night, night.village_data(WOLF))
	_check(v.options("trade_fire").all(func(o: Dictionary) -> bool: return String(o.id).begins_with("barter:")), "교역 모닥불: 금화로 사고팔기 없음")
	for i in 4:
		v.act("trade_fire", "barter:0")
	_check(int(night.loot.moon_herb) == 3 and int(night.loot.meat) == 28 and int(night.loot.gold) == 500, "고기 4 → 월광초 1, 밤마다 3번")
	for c: Array in [[23 * 60 + 59, false], [24 * 60, true], [26 * 60 - 1, true], [26 * 60, false]]:
		night.minutes = int(c[0]) - night.start_clock
		_check(bool(v.options("bonfire")[0].enabled) == bool(c[1]), "달맞이 %02d:%02d %s" % [int(c[0]) / 60 % 24, int(c[0]) % 60, "열림" if c[1] else "닫힘"])
	night.minutes = 24 * 60 - night.start_clock
	var heal: int = night.party_heal_pct
	var howl: String = v.act("bonfire", "howl")
	_check(night.party_heal_pct == heal + 20 and howl.contains("아우") and not v.options("bonfire")[0].enabled, "함께 운다: 파티 HP +20% · 밤에 한 번")
	var low: NightMapLogic = _wolf_night({})
	low.minutes = 24 * 60 - low.start_clock
	_check(not VillageLogic.new(low, low.village_data(WOLF)).options("bonfire")[0].enabled, "달맞이는 호감 30부터")

	var before: int = night.visible_sites().size()
	night.pins["w_t9"] = night.pins_maker.make_pin("wolfpack", "w_t9", [])
	v.act("hunter_tent", "guide_wolf")
	_check(night.sight_of("w_t8") == 2 and night.visible_sites().size() > before and int(night.loot.meat) == 25 and not night.pins.values().any(func(p: Dictionary) -> bool: return p.kind == "wolfpack"), "길잡이 늑대: 고기 3 · 서쪽 2칸 · 늑대 무리가 물러남")
	night.sus.wolf = "sight"
	_check(night.sight_of("w_t8") == 2 and night.sight_of("e_t8") == night.rules.sight_steps, "늑대 거래 시야와 겹쳐도 2칸 · 다른 영지는 그대로")
	var back: NightMapLogic = NightMapLogic.from_dict(JSON.parse_string(JSON.stringify(night.to_dict())), night.rules)
	var bv := VillageLogic.new(back, back.village_data(WOLF))
	_check(back.guide_wolf and not bv.options("trade_fire")[0].enabled and not bv.options("bonfire")[0].enabled, "저장하고 불러와도: 길잡이 · 맞바꾼 수 · 달맞이")


## C-322 ②: 재우기 · 끝내기 · 지면 다시 고르기 · 저장 · 일지 · 옛 핀
func _test_wolf_task() -> void:
	const TASK: String = "w_b2_1"
	var ids: Callable = func(n: NightMapLogic) -> Array: return n.site_work.pin_options().map(func(o: Dictionary) -> String: return String(o.id))
	var make: Callable = func(herbs: int) -> NightMapLogic:
		var n: NightMapLogic = _wolf_night({"moon_herb": herbs} if herbs > 0 else {})
		n.flags["favor:wolf_village"] = 30
		VillageLogic.new(n, n.village_data(WOLF)).act("chief_tent", "quest")
		n.site = TASK
		return n
	var calm: NightMapLogic = make.call(1)
	_check(ids.call(calm) == ["task:kill", "task:calm", "pass"] and not calm.site_work.pin_options()[1].enabled and String(calm.site_work.pin_options()[1].reason).contains("3 필요 · 지금 1") and not calm.is_waiting_battle(), "부탁 핀: 바로 안 싸우고 고름 · 모자란 재료는 까닭 (%s)" % calm.site_work.pin_options()[1].reason)
	calm.site_work.act("pass")
	_check(not ids.call(calm).is_empty(), "지나가도 핀은 그 밤 남음")
	calm = NightMapLogic.from_dict(JSON.parse_string(JSON.stringify(calm.to_dict())), calm.rules)
	calm.loot = {"moon_herb": 3}
	var minutes: int = calm.minutes
	calm.site_work.act("task:calm")
	_check(calm.village_favor(WOLF) == 60 and calm.minutes == minutes + 30 and int(calm.loot.get("moon_herb", 0)) == 0 and calm.flags.get("vq:wolf_village") == "calm" and _link(calm, WOLF) and calm.wins == 0, "재운다: 월광초 3 · +30분 · 호감 +30 · 포탈 · 전투 없음")
	var after := VillageLogic.new(calm, calm.village_data(WOLF))
	var first: String = after.act("chief_tent", "talk")
	_check(first.contains("빚") and not after.act("chief_tent", "talk").contains("빚") and not after.options("chief_tent").any(func(o: Dictionary) -> bool: return o.id == "quest"), "족장의 첫마디 한 번 · 부탁은 한 번뿐")

	var kill: NightMapLogic = make.call(0)
	var asked: Array[Dictionary] = []
	kill.battle_requested.connect(func(r: Dictionary) -> void: asked.append(r))
	kill.site_work.act("task:kill")
	_check(asked.size() == 1 and asked[0].enemies == ["wolf_alpha", "wolf", "wolf"] and String(asked[0].get("pin_kind", "beast")) == "beast", "끝내 준다: 지금 전투 (짐승 무리)")
	kill.fight.resolve_battle(BattleOutcome.Result.VICTORY)
	_check(kill.village_favor(WOLF) == 50 and kill.flags.get("vq:wolf_village") == "kill", "이기면 호감 +20")
	var lost: NightMapLogic = make.call(0)
	lost.battle_requested.connect(func(_r: Dictionary) -> void: pass)
	lost.site_work.act("task:kill")
	lost.fight.resolve_battle(BattleOutcome.Result.DEFEAT)
	_check(String(lost.pins[TASK].kind) == "village_task" and not lost.flags.has("vq:wolf_village") and not lost.flags.has("quest_done:wolf_village"), "지면 부탁 핀이 그대로 (다시 고름)")
	var old: NightMapLogic = _wolf_night({})
	var pin: Dictionary = old.pins_maker.make_pin("beast", TASK, [])
	pin.battles = ["wolf_alpha|wolf|wolf"]
	pin.village_quest = "wolf_village"
	old.pins[TASK] = pin
	_check(old.fights_on_arrival(pin), "옛 저장의 의뢰 핀은 옛 방식대로 도착하면 전투")

	var run := RunState.new(load("res://data/run/stage1_field.tres"))
	run.start()
	run.opening.skip()
	for f: String in ["entered:wolf_village", "quest_day:wolf_village", "quest_done:wolf_village"]:
		run.field_flags[f] = 16
	run.field_flags["vq:wolf_village"] = "calm"
	run.field_flags["favor:wolf_village"] = 60
	var lines: Array[String] = []
	run.quests._update_villages(lines)
	_check(String(run.quests.sides["sq_v_wolf"].status) == "done" and String(run.quests.info("sq_v_wolf").note).contains("재워"), "일지 ✦: 끝 + 고른 결과 한 줄")


func _test_goblin_village() -> void:
	# 세 컵: 금화 자리를 눈으로 쫓은 것과 답이 같음 (속임수 포함)
	var bad: int = 0
	for seed_n in 200:
		var v: VillageLogic = _in_village(GOBLIN, {"gold": 100}, 0)
		v.night.rng.seed = seed_n
		var play: VillageCups = VillagePlay.make(v)
		play.begin()
		for step in 3:
			var at: int = play.start
			for pair in play.swaps:
				at = pair.y if at == pair.x else (pair.x if at == pair.y else at)
			if play.swaps.size() != [5, 7, 9][step] or play.swaps.any(func(q: Vector2i) -> bool: return q.x == q.y):
				bad += 1
			if at != play.coin:
				bad += 1
			var moved: int = play.trick()
			if (moved >= 0) != (step == 2) or (step == 2 and (absi(moved - at) != 1 or play.coin != moved)):
				bad += 1
			play.pick(play.coin)
			if step < 2:
				play.again()
		if not play.over or int(v.night.loot.gold) != 145 or v.favor() != 0:
			bad += 1
	_check(bad == 0, "세 컵: 씨앗 200개에서 금화 자리 = 섞은 대로 · 셋째 판만 옆 컵으로 옮김 · 다 맞히면 +45 (어긋남 %d)" % bad)
	var g: VillageLogic = _in_village(GOBLIN, {"gold": 100}, 0)
	var cups: VillageCups = VillagePlay.make(g)
	cups.begin()
	_check(int(g.night.loot.gold) == 80 and g.night.minutes == 10 and not cups.catch_hand(), "판돈 20 · +10분 · 속임수 전엔 손목을 못 잡음")
	cups.pick(cups.coin)
	cups.take()
	_check(int(g.night.loot.gold) == 110 and _link(g.night, GOBLIN) and not g.options("gamble_den")[0].enabled, "첫 판에서 멈추면 +10 · 거점 포탈 · 밤에 한 번")
	var lose: VillageLogic = _in_village(GOBLIN, {"gold": 100}, 0)
	var lp: VillageCups = VillagePlay.make(lose)
	lp.begin()
	lp.pick(lp.coin)
	lp.again()
	lp.pick((lp.coin + 1) % 3)
	_check(lp.over and int(lose.night.loot.gold) == 80 and not lose.night.base_open(GOBLIN), "둘째 판에서 틀리면 판돈까지 잃음")
	var grab: VillageLogic = _in_village(GOBLIN, {"gold": 20}, 0)
	var gp: VillageCups = VillagePlay.make(grab)
	gp.begin()
	for i in 2:
		gp.pick(gp.coin)
		gp.again()
	gp.trick()
	_check(gp.catch_hand() and int(grab.night.loot.gold) == 65 and grab.favor() == 10 and _link(grab.night, GOBLIN), "손목을 잡음 → +45 · 호감 +10")
	_check(not VillagePlay.make(_in_village(GOBLIN, {"gold": 19}, 0)).begin(), "판돈이 모자라면 못 함")
	# 흥정
	var h: VillageLogic = _in_village(GOBLIN, {"gold": 500}, 30)
	var full: int = int(h.junk[0].price)
	_check(h.anger_pct(0) == 15 and h.junk_price(0) == full, "처음 값 · 화낼 확률 15%")
	h.junk[0].asks = 2
	_check(h.junk_price(0) == roundi(full * 0.6) and h.anger_pct(0) == 60, "두 번 깎음: 처음 값의 60% · 다음은 60%")
	h.night.flags["favor:goblin_market"] = 50
	_check(h.anger_pct(0) == 50, "단골은 −10%p")
	h.junk[0].asks = 3
	_check(not _ids(h.options("junk_stall")).has("haggle:0"), "세 번까지만")
	h.junk[1].angry = true
	var kept: Array[Dictionary] = h.junk.duplicate(true)
	var again := VillageLogic.new(_reload(h.night), h.data)
	_check(again.junk.size() == 3 and range(3).all(func(i: int) -> bool: return again.junk[i].res == kept[i].res and int(again.junk[i].price) == int(kept[i].price) and int(again.junk[i].asks) == int(kept[i].asks)) and bool(again.junk[1].angry) and not again.options("junk_stall").filter(func(o: Dictionary) -> bool: return o.id == "junk:1")[0].enabled, "나갔다 들어와도 · 저장해도 물건 · 값 · 화가 그대로")
	var counts: Array[int] = [0, 0]
	for i in 400:
		h.junk[2].angry = false
		h.junk[2].asks = 0
		h.act("junk_stall", "haggle:2")
		counts[0] += 1 if bool(h.junk[2].angry) else 0
	_check(counts[0] > 5 and counts[0] < 60, "단골 첫 흥정: 화는 5%%쯤 (400번 가운데 %d)" % counts[0])
	h.junk[2].angry = false
	h.junk[2].asks = 0
	for c: Array in [[26 * 60 - 1, false], [26 * 60, true]]:
		h.night.minutes = int(c[0]) - h.night.start_clock
		_check((h.sale_index() >= 0) == bool(c[1]), "떨이 %02d:%02d %s" % [int(c[0]) / 60 % 24, int(c[0]) % 60, "있음" if c[1] else "없음"])
	var sale: int = h.sale_index()
	var gold: int = int(h.night.loot.gold)
	var price: int = maxi(roundi(int(h.junk[sale].price) * 0.5), 1)
	_check(sale != 1 and h.junk_price(sale) == price and not _ids(h.options("junk_stall")).has("haggle:%d" % sale) and VillageLogic.new(_reload(h.night), h.data).sale_index() == sale, "떨이: 화 안 난 물건 하나 반값 · 흥정 안 됨 · 저장해도 그 물건")
	h.act("junk_stall", "junk:%d" % sale)
	_check(int(h.night.loot.gold) == gold - price and h.sale_index() == sale and bool(h.junk[sale].sold), "떨이는 하나뿐")
	# 무거운 짐
	var swap: VillageLogic = _in_village(GOBLIN, {})
	var n: NightMapLogic = _take_quest(swap, "boss_den", "")
	_check(_ids(n.site_work.pin_options()) == ["task:raid", "task:swap", "pass"] and not n.is_waiting_battle(), "상단 수레 앞: 덮친다 / 바꿔치기 / 지나감 (%s)" % [_ids(n.site_work.pin_options())])
	var at: int = n.minutes
	n.site_work.act("task:swap")
	_check(n.minutes == at + 40 and int(n.loot.get("alch_oil", 0)) == 2 and swap.favor() == 50 and n.wins == 0 and _link(n, GOBLIN) and swap.quest_result() == "swap", "바꿔치기: +40분 · 연금 기름 2 · 호감 +20 · 포탈")
	for c: Array in [["share", 40, 1, 50], ["all", 90, 2, 20]]:
		var v: VillageLogic = _in_village(GOBLIN, {})
		var m: NightMapLogic = _take_quest(v, "boss_den", "task:raid")
		m = _reload(m)
		_check(m.choice_asking() and _ids(m.site_work.pin_options()) == ["after:share", "after:all"] and not m.flags.has("vq:goblin_market"), "이긴 뒤 꼭 고름 (저장해도)")
		_check(m.site_work.act("pass") == "" and m.choice_asking(), "고르기 전엔 못 지나감")
		var had: Array[int] = [int(m.loot.get("gold", 0)), int(m.loot.get("alch_oil", 0))]
		m.site_work.act("after:" + String(c[0]))
		_check(int(m.loot.gold) == had[0] + int(c[1]) and int(m.loot.alch_oil) == had[1] + int(c[2]) and m.village_favor(GOBLIN) == int(c[3]) and _link(m, GOBLIN) and m.flags.get("vq:goblin_market") == c[0] and not m.choice_asking(), "%s: 금화 %d · 기름 %d · 호감 %d · 포탈" % c)


func _test_wraith_village() -> void:
	var v: VillageLogic = _in_village(ABBEY, {}, 0)
	var n: NightMapLogic = v.night
	_check(v.data.play_data.ghosts.size() == 5 and v.data.play_data.ghosts.all(func(g: Dictionary) -> bool: return g.stones.size() == 3), "망령 다섯 · 묘비 셋씩")
	var miss: VillageNames = VillagePlay.make(v)
	miss.begin()
	miss.pick(miss.order.find(1))
	_check(not bool(miss.result.won) and VillageNames.found(n) == 0 and n.loot.is_empty() and not VillagePlay.make(v).begin(), "틀리면 못 찾음 · 밤에 한 번")
	n.day += 1
	var same: VillageNames = VillagePlay.make(v)
	same.begin()
	_check(same.ghost == miss.ghost, "다음 밤에 같은 망령")
	same.quit()
	for i in 5:
		n.day += 1
		var play: VillageNames = VillagePlay.make(v)
		play.begin()
		play.pick(play.order.find(0))
		if i == 0:
			_check(int(n.loot.soul_ash) == 2 and v.favor() == 10 and _link(n, ABBEY) and n.suspicion_cut == 0, "맞힘: 영혼 재 2 · 호감 +10 · 포탈")
	n.day += 1
	_check(VillageNames.found(n) == 5 and int(n.loot.soul_ash) == 10 and int(n.loot.votive_wax) == 4 and n.suspicion_cut == 5 and not VillagePlay.make(v).begin() and v.play_why() != "", "다섯을 다 찾음: 촛농 4 · 내일 의심 −5 · 놀이 닫힘")
	# 이야기 값
	var s: VillageLogic = _in_village(ABBEY, {"gold": 50}, 70)
	_check(_ids(s.options("ossuary_market")) == ["story:soul_ash", "story:votive_wax"], "납골당: 금화 매매 없음 (%s)" % [_ids(s.options("ossuary_market"))])
	var told: Dictionary = {}
	for i in 4:
		told[s.act("ossuary_market", "story:" + ("soul_ash" if i < 3 else "votive_wax")).get_slice("(", 0)] = true
	_check(told.size() == 4 and int(s.night.loot.soul_ash) == 3 and int(s.night.loot.votive_wax) == 1 and int(s.night.loot.gold) == 50 and s.night.minutes == 40 and not s.options("ossuary_market")[0].enabled, "이야기 넷 · +10분씩 · 합쳐 4번")
	for c: Array in [[24 * 60 - 1, 3], [24 * 60, 5], [25 * 60 - 1, 5], [25 * 60, 3]]:
		s.night.minutes = int(c[0]) - s.night.start_clock
		_check(s.bell_cut() == int(c[1]), "종 %02d:%02d 의심 −%d" % [int(c[0]) / 60 % 24, int(c[0]) % 60, c[1]])
	# 반지
	for c: Array in [["ring_given", 60], ["ring_melted", 40]]:
		var q: VillageLogic = _in_village(ABBEY, {})
		var m: NightMapLogic = q.night
		q.act("confession", "quest")
		m.site = "s_t9"
		if not m.is_waiting_battle():
			m.site_work.act("fight")
		m.fight.resolve_battle(BattleOutcome.Result.VICTORY)
		_check(q.favor() == 50 and m.flags.has("heard:saint_tomb") and m.flags.has("ring:pending") and _link(m, ABBEY) and not m.choice_asking(), "반지를 되찾음: 호감 +20 · 성자의 묘 · 포탈")
		var run := RunState.new(load("res://data/run/stage1_field.tres"))
		run.start()
		run.opening.skip()
		run.field_flags.merge(JSON.parse_string(JSON.stringify(m.flags)), true)
		run.field_flags["entered:wraith_abbey"] = 16
		var lines: Array[String] = []
		run.quests._update_villages(lines)
		_check(run.ring_quest().get("dawn", []).size() == 2, "다음 낮: 갈림길의 노파")
		run.territory.suspicion = 10
		var text: String = run.choose_ring(String(c[0]))
		_check(int(run.field_flags["favor:wraith_abbey"]) == int(c[1]) and run.field_flags["vq:wraith_abbey"] == c[0] and run.ring_quest().is_empty() and run.choose_ring(String(c[0])) == "", "%s → 호감 %d · 한 번만: %s" % [c[0], c[1], text])
		_check(int(run.territory.items.get("silver_shard", 0)) == (3 if c[0] == "ring_melted" else 0) and run.territory.suspicion == (10 if c[0] == "ring_melted" else 8), "전하면 의심 −2 · 녹이면 은 조각 3")
		var side: Dictionary = run.quests.sides.get(QuestLog.VILLAGE_SIDES.wraith_abbey, {})
		_check(String(side.get("note", "")) == String(q.data.quest_choice(String(c[0])).note), "일지 한 줄: %s" % side.get("note", ""))


func _test_dwarf_village() -> void:
	var v: VillageLogic = _in_village(DWARF, {}, 0)
	var play: VillageAnvil = VillagePlay.make(v)
	play.begin()
	var z: float = play.zones[0]
	_check(play.score_at(z + 0.04, z) == 2 and play.score_at(z + 0.041, z) == 1 and play.score_at(z - 0.12, z) == 1 and play.score_at(z - 0.121, z) == 0, "모루 구간 끝: 금빛 8% · 붉은 24%")
	_check(is_equal_approx(play.marker(1.1), 1.0) and is_equal_approx(play.marker(0.55), 0.5) and is_equal_approx(play.marker(1.65), 0.5), "표시는 1.1초에 끝까지 갔다 돌아옴")
	var bad: int = 0
	for seed_n in 500:
		var w: VillageLogic = _in_village(DWARF, {}, 0)
		w.night.rng.seed = seed_n
		var p: VillageAnvil = VillagePlay.make(w)
		p.begin()
		bad += p.zones.filter(func(q: float) -> bool: return q - 0.12 < 0.15 - 0.0001 or q + 0.12 > 0.85 + 0.0001).size()
	_check(bad == 0, "구간은 양 끝 15% 안쪽")
	for points in 7:
		var w: VillageLogic = _in_village(DWARF, {}, 0)
		var p: VillageAnvil = VillagePlay.make(w)
		p.begin()
		var left: int = points
		for i in 3:
			var want: int = mini(left, 2)
			left -= want
			p.strike(p.zones[i] + [0.3, 0.08, 0.0][want] * (1.0 if p.zones[i] < 0.5 else -1.0) if want > 0 else -1.0)
		var step: int = 2 if points >= 5 else (1 if points >= 3 else 0)
		_check(p.over and p.total() == points and int(w.night.loot.get("steel", 0)) == [0, 1, 3][step] and w.favor() == [0, 5, 10][step] and not w.night.base_open(DWARF), "%d점: 강철 %d · 호감 +%d" % [points, [0, 1, 3][step], [0, 5, 10][step]])
	# 주문판: 되팔이로 금화가 안 늘어남
	for day in 4:
		var o: VillageLogic = _in_village(DWARF, {"gold": 100}, 100)
		o.night.day = 16 + day
		var res: String = String(o.order_today().res)
		o.night.loot[res] = 9
		for i in 7:
			o.act("market", "order")
		var gold: int = int(o.night.loot.gold)
		_check(res == ["mana_ore", "rune_stone", "hide", "moon_herb"][(16 + day) % 4] and int(o.night.loot[res]) == 4 and gold == 100 + 5 * int(o.order_today().gold), "주문판 %s: 5개까지 정찰제로" % res)
		var buy: Array = o.options("market").filter(func(q: Dictionary) -> bool: return String(q.id) == "buy:" + res)
		if not buy.is_empty():
			o.night.flags.erase(o.tonight("order"))
			var had: int = int(o.night.loot.gold)
			o.act("market", "buy:" + res)
			_check(had - int(o.night.loot.gold) >= int(o.order_today().gold), "사서 되팔아도 안 남음 (%s: 사는 값 %d · 주문 %d)" % [res, had - int(o.night.loot.gold), int(o.order_today().gold)])
	# 교대 맥주 · 새김돌
	var b: VillageLogic = _in_village(DWARF, {"gold": 100, "rune_stone": 4}, 70)
	var beer: Callable = func() -> Dictionary: return b.options("tavern").filter(func(q: Dictionary) -> bool: return q.id == "beer")[0]
	for c: Array in [[22 * 60 - 1, false], [22 * 60, true], [23 * 60 - 1, true], [23 * 60, false]]:
		b.night.minutes = int(c[0]) - b.night.start_clock
		_check(bool(beer.call().enabled) == bool(c[1]), "교대 맥주 %02d:%02d %s" % [int(c[0]) / 60, int(c[0]) % 60, "열림" if c[1] else "닫힘"])
	b.night.minutes = 22 * 60 - b.night.start_clock
	var clock: int = b.night.minutes
	var said: String = b.act("tavern", "beer")
	_check(int(b.night.loot.gold) == 90 and b.favor() == 75 and b.night.minutes == clock and said.contains("쓰다") and not bool(beer.call().enabled), "맥주: 금화 10 · 호감 +5 · 밤에 한 번 (%s)" % said)
	b.act("rune_room", "carve")
	_check(int(b.night.loot.get("temper_stone", 0)) == 1 and int(b.night.loot.rune_stone) == 2 and int(b.night.loot.gold) == 70 and not b.options("rune_room").filter(func(q: Dictionary) -> bool: return q.id == "carve")[0].enabled, "새김돌: 룬 돌 2 + 금화 20 → 강화석 1 · 밤에 한 번")
	# 무너진 갱도
	for c: Array in [["people", 30, 60, 0], ["ore", 10, 35, 4]]:
		var q: VillageLogic = _in_village(DWARF, {})
		var m: NightMapLogic = _take_quest(q, "elder_hall", "fight")
		_check(m.choice_asking() and _ids(m.site_work.pin_options()) == ["after:people", "after:ore"] and m.pin_title().contains("두드리는"), "갱도: 이긴 자리에서 고름")
		m = _reload(m)
		var at: int = m.minutes
		var ore: int = int(m.loot.get("mana_ore", 0))
		m.site_work.act("after:" + String(c[0]))
		_check(m.minutes == at + int(c[1]) and m.favor_now() == int(c[2]) and int(m.loot.get("mana_ore", 0)) == ore + int(c[3]) and m.favor_quest_done and _link(m, DWARF) and m.flags.get("vq:dwarf_village") == c[0], "%s: +%d분 · 호감 %d · 마석 원석 +%d · 포탈" % c)
		var first: String = VillageLogic.new(m, m.village_data(DWARF)).act("elder_hall", "talk")
		_check(first == String(q.data.quest_choice(String(c[0])).talk), "장로의 첫마디")


func _test_small_villages() -> void:
	var at_town: Callable = func(at: String, loot: Dictionary) -> NightMapLogic:
		var n: NightMapLogic = _night(16)
		n.pins_maker.place_pins()
		n.night_length = 99999
		n.site = at
		n.loot = loot
		n.battle_requested.connect(func(_r: Dictionary) -> void: pass)
		return n
	var opt: Callable = func(n: NightMapLogic, id: String) -> Dictionary:
		var found: Array = n.site_work.pin_options().filter(func(o: Dictionary) -> bool: return o.id == id)
		return found[0] if not found.is_empty() else {}
	for w: Array in [["w_t14", "way:guard"], ["w_t14", "way:burn"], ["e_t14", "way:cart"], ["e_t14", "way:pay"], ["s_t14", "way:bury"], ["s_t14", "way:beat"], ["n_t14", "way:sneak"], ["n_t14", "way:patrol"]]:
		var n: NightMapLogic = at_town.call(w[0], {"gold": 40})
		if w[1] == "way:patrol":
			_check(opt.call(n, "way:patrol").is_empty(), "경보가 없으면 순찰도 없음")
			n.alarm = 1
			_check(opt.call(n, "way:sneak").is_empty(), "경보가 있으면 소리 없이 못 들어감")
		_check(n.pin_title().contains(String(SmallVillageData.of(w[0]).text)), "%s 마을 글" % w[0])
		var at: int = n.minutes
		n.site_work.act(w[1])
		if w[1] in ["way:burn", "way:bury"]:
			_check(n.minutes == at + 40, "일: +40분")
		if w[1] == "way:pay":
			_check(int(n.loot.get("gold", 0)) == 0, "금화 40")
		if w[1] == "way:cart":
			var quests: Array = n.pins.values().filter(func(p: Dictionary) -> bool: return p.kind == "base_quest")
			_check(quests.size() == 1 and quests[0].battles == ["road_patrol|road_patrol|crossbowman"] and not opt.call(n, "way:cart").enabled, "세곡 수레 의뢰 핀 · 한 번만")
			n.site = String(quests[0].site)
			n.pin_here().erase("quest_taken")
			n.fight.request_pin_battle(n.pin_here())
		if n.is_waiting_battle():
			n.fight.resolve_battle(BattleOutcome.Result.VICTORY)
		_check(_link(n, w[0]), "%s → 포탈이 열림" % w[1])
	_check(not opt.call(at_town.call("e_t14", {}), "way:pay").enabled, "금화가 없으면 [대신 낸다] 막힘")
	for at: String in ["p_ne", "p_es", "p_sw", "p_wn"]:
		var n: NightMapLogic = at_town.call(at, {})
		_check(n.site_work.act("base_quest").contains(String(SmallVillageData.of(at).ask)), "%s 의뢰 글" % at)
	# 열린 뒤 하나: 하룻밤 한 번 · 다음 밤 다시
	for at: String in ["w_t14", "e_t14", "s_t14", "n_t14", "p_ne", "p_es", "p_wn"]:
		var n: NightMapLogic = at_town.call(at, {"gold": 25, "hide": 3})
		n.open_base(at)
		if at == "n_t14":
			_check(not opt.call(n, "perk").enabled, "경보 0이면 망치를 못 빌림")
			n.alarm = 2
		var minutes: int = n.minutes
		var cut: int = n.suspicion_cut
		var seen: int = n.pins.values().size() + n.flags.size()
		var said: String = n.site_work.act("perk")
		var got: bool = false
		match at:
			"w_t14":
				got = n.smoke_ready
			"e_t14":
				got = int(n.loot.get("flour", 0)) == 3
			"s_t14":
				var foe: Dictionary = n.pins_maker.make_pin("beast", "s_t14", [])
				foe.level = 9
				got = n.crypt_lamp and n.fight.pin_level(foe) == 9 - maxi(int(n.map.site("s_t14").get("depth", 1)) - 1, 0)
			"n_t14":
				got = n.alarm == 1
			"p_ne":
				got = int(n.loot.gold) == 0 and int(n.loot.get("rune_stone", 0)) == 1
			"p_es":
				got = n.minutes == minutes + 20 and n.suspicion_cut == cut + 2
			"p_wn":
				got = int(n.loot.get("hide", 0)) == 0 and n.flags.size() + n.pins.size() > seen
		_check(got and said != "" and not opt.call(n, "perk").enabled, "%s: %s" % [at, said])
		var saved: NightMapLogic = _reload(n)
		_check(not opt.call(saved, "perk").enabled and saved.smoke_ready == n.smoke_ready and saved.crypt_lamp == n.crypt_lamp, "저장해도 오늘 밤 한 번")
		n.day += 1
		n.loot = {"gold": 25, "hide": 3}
		n.alarm = 1
		_check(opt.call(n, "perk").enabled, "다음 밤엔 다시")
	var well: NightMapLogic = at_town.call("p_sw", {})
	well.open_base("p_sw")
	well.site_work.act("rest")
	_check(well.party_heal_pct == 40, "은 우물: 쉬기 HP +40%")


func _test_dwarf_favor() -> void:
	var night: NightMapLogic = _night(16)
	night.dwarf_favor = 20
	night.pins[DWARF] = night.pins_maker.make_pin("abduct", DWARF, [])
	night.site = DWARF
	night.loot = {"gold": 60}
	var ids: Array = night.site_work.pin_options().map(func(o: Dictionary) -> String: return String(o.id))
	var v := VillageLogic.new(night, night.village_data(DWARF))
	var elder: Array[Dictionary] = v.options("elder_hall")
	var steel_gift: Dictionary = elder.filter(func(o: Dictionary) -> bool: return o.id == "gift:steel")[0]
	_check(ids.has("enter_village") and ids.has("charm") and not ids.has("gift:gold") and not steel_gift.enabled and not v.is_open(v.data.building("market")), "드워프 교역 마을 (C-112): 핀은 들어가기 · 빼 오기, 선물은 장로 회관 (강철이 없으면 잠김) · 호감 30 전엔 시장 닫힘")
	v.act("elder_hall", "gift:gold")
	_check(night.favor_now() == 30 and int(night.loot.gold) == 10, "선물 금화 50 → 호감 20 → 30")
	_check(not v.options("elder_hall").any(func(o: Dictionary) -> bool: return o.id == "gift:gold") and v.options("market").any(func(o: Dictionary) -> bool: return o.id == "buy:steel"), "선물은 밤마다 1번 · 호감 30이면 강철 사기 (시장)")
	v.act("market", "buy:steel")
	_check(int(night.loot.get("steel", 0)) == 1 and int(night.loot.gold) == 2 and night.steel_bought == 1, "강철 1 = 금화 8")
	night.site_work.act("charm")
	var quest: NightMapLogic = _night(16)
	quest.favor_quest_open = true
	quest.pins_maker.place_pins()
	var qsite: String = quest.rules.favor_quest_site
	_check(not quest.pins.has(qsite) or quest.pins[qsite].kind != "dwarf_quest", "의뢰 핀은 저절로 안 생김 (C-112: 장로 회관에서 받음)")
	var qv := VillageLogic.new(quest, quest.village_data(DWARF))
	qv.act("elder_hall", "quest")
	_check(quest.pins.has(qsite) and quest.pins[qsite].kind == "dwarf_quest" and quest.is_battle_pin(quest.pins[qsite]) and quest.minutes == quest.rules.village_quest_minutes, "장로 회관 [의뢰를 받는다] (+10분) → 북쪽 가지에 드워프 의뢰 핀 (정예 광물 짐승)")
	_stand(quest, qsite)
	quest.battle_requested.connect(func(_r: Dictionary) -> void: pass)
	quest.site_work.act("fight")
	quest.fight.resolve_battle(BattleOutcome.Result.VICTORY)
	_check(not quest.favor_quest_done and quest.choice_asking(), "이긴 자리에서 꼭 고름")
	quest.site_work.act("after:people")
	_check(quest.favor_quest_done and _link(quest, DWARF), "드워프 의뢰를 마치면 호감 + · 드워프 교역 마을의 포탈이 열림")
	# 런: 호감 100 + 의뢰를 끝냄 → ★5 드워프 갱도장 (광산만)
	var run := RunState.new(load("res://data/run/stage1_field.tres"))
	run.start()
	run.opening.skip()  # 서장 (C-139)을 건너뛰고 중간부터
	run.prologue = false
	_check(run.dwarf_favor == 20, "호감 20에서 시작")
	run.dwarf_favor = 55
	var done: NightMapLogic = _night(16)
	done.favor_gain = 5
	done.favor_quest_done = true
	var notes: Array[String] = []
	run._dwarf_dawn(done, notes)
	var sup: Dictionary = run.sup_list[-1] if not run.sup_list.is_empty() else {}
	_check(run.dwarf_favor == 60 and sup.is_empty() and run.favor_quest_day == 16, "호감 60: 의뢰를 끝냈어도 아직 안 옴")
	run.dwarf_favor = 95
	run.favor_quest_day = -99
	done.favor_quest_done = false
	run._dwarf_dawn(done, notes)
	_check(run.dwarf_favor == 100 and run.sup_list.is_empty(), "호감 100이어도 의뢰를 안 끝냈으면 안 옴")
	done.favor_quest_done = true
	run._dwarf_dawn(done, notes)
	sup = run.sup_list[-1] if not run.sup_list.is_empty() else {}
	_check(run.dwarf_favor == 100 and String(run.sup_why.get(String(sup.get("id", "")), "")) == "드워프 호감" and int(sup.get("star", 0)) == 5 and Array(sup.get("fit", [])) == ["mine"] and notes.any(func(l: String) -> bool: return l.contains("드워프 갱도장")), "호감 100 + 의뢰 끝 → ★5 드워프 갱도장 (%s)" % [notes])
	_check(run.favor_quest_day == 16, "의뢰를 마친 날 → 3일 뒤 다시")
	run._dwarf_dawn(done, notes)
	_check(run.sup_list.size() == 1, "보상은 한 번만")
	var copy := RunState.from_dict(run.plan, JSON.parse_string(JSON.stringify(run.to_dict())))
	_check(copy.dwarf_favor == run.dwarf_favor and copy.favor_rewards == [100], "호감 저장")
