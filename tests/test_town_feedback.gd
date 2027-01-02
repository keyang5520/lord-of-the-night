extends "res://tests/support/town_test.gd"
## 1막 플레이 의견 (영지): 안내 글의 빈칸 · 쉬는 중 · 겁에 질림 · 맨 위로 · 시작 보관량 · 건물 비교 · 낀 무기 · 길드 자리 · 이동 키


func _tests() -> void:
	_run("안내 대사에 소스 조각이 없음", _test_guide_text)
	_run("방금 앉힌 사람은 쉬는 중이 아님", _test_hand_state)
	_run("겁에 질린 사람", _test_scared)
	_run("공사 줄 맨 위로", _test_queue_top)
	_run("창고 없이 이틀", _test_first_days)
	_run("지금 건물 → 다음 건물", _test_compare)
	_run("낀 무기 보기", _test_weapon)
	_run("길드 자리", _test_guild_room)
	_run("건물 이동 키", _test_move_key)


func _test_guide_text() -> void:
	var guide := TerritoryGuide.new()
	guide._t = _open(TerritoryLogic.new(load("res://data/territory/home_ruins.tres"), _rules2()))
	var table: GuideTable = load(TerritoryGuide.TABLE_PATH)
	var bad: Array[String] = []
	var blanks: int = 0
	for s: Dictionary in table.steps + table.oath_steps + table.first:
		guide.step = s
		var raw: Array = []
		for key: String in ["say", "done_say"]:
			raw.append_array(s.get(key, []))
		blanks += raw.filter(func(l: String) -> bool: return l.contains("{")).size()
		for line: String in guide.filled(raw):
			if line.contains("{") or line.contains("}"):
				bad.append("%s: %s" % [s.id, line])
	_check(bad.is_empty() and blanks > 0, "빈칸이 있는 대사 %d줄이 모두 한글로 채워짐 %s" % [blanks, bad])
	guide.free()


func _test_hand_state() -> void:
	var t := _flat()
	t.food = 999
	var yard := _put_building(t, "lumber_yard", Vector2i(0, 0))
	var p: Dictionary = t.book.people[0]
	t.book.set_job(p, "idle")
	_hours(t, 1)  # 노는 사람으로 산책 중
	t.book.set_job(p, "gather", yard.uid)
	_check(WorkReport.hand_state(t, yard, p) == "coming", "시계가 안 간 채 앉히자마자 → 「오는 중」 (%s)" % WorkReport.hand_state(t, yard, p))
	_hours(t, 2)
	_check(WorkReport.hand_state(t, yard, p) == "work", "두 시간 뒤 → 「일하는 중」 (%s)" % WorkReport.hand_state(t, yard, p))
	p.shift = "rest"
	_check(WorkReport.hand_state(t, yard, p) == "rest", "쉬기 근무일 때만 「쉬는 중」")


func _test_scared() -> void:
	var t := _flat()
	var yard := _put_building(t, "lumber_yard", Vector2i(0, 0))
	var p: Dictionary = t.book.people[0]
	t.day = t.rules.shut_from_day
	t.rules.shut_from_people = 1
	p.shut_day = t.day
	if not t.secret.is_shut(p):
		_check(false, "준비: 겁에 질린 날이 아님")
		return
	_check(t.book.pick_block_reason(p) == SecretLogic.SCARED_WHY, "고르기 창에서 못 고르고 까닭이 나옴")
	t.book.set_job(p, "gather", yard.uid)
	_check(WorkReport.HAND_TEXT[WorkReport.hand_state(t, yard, p)] == "겁에 질림", "칸 카드: 「겁에 질림」")


func _test_queue_top() -> void:
	var t := _flat()
	for i in 3:
		t.clear_jobs.append({"key": "j%d" % i, "cell": Vector2i(2, 2), "ruin": "", "kind": "R", "order": t.site_seq, "min": 60.0, "work_min": 0.0, "blocked": false})
		t.site_seq += 1
	ClearWork.set_work_order(t, ["j2"] as Array[String])
	_check(t.work_queue().map(ClearWork.work_key) == ["j2", "j0", "j1"], "맨 위로 올린 것만 앞, 나머지 순서는 그대로")


func _test_first_days() -> void:
	var run := RunState.new(load("res://data/run/stage1_field.tres"))
	run.start()
	var t: TerritoryLogic = run.territory
	t.logistics.incoming.clear()
	for id: String in ["wood", "stone"]:  # 시작 + 벌목장(채석장) 둘이 이틀 내내 + 첫 밤 전리품 (넉넉히 30)
		var two_days: int = 2 * 2 * 12 * 60 / (45 if id == "wood" else 50)
		var all: int = int(t.get(id)) + two_days + 30
		_check(all <= t.logistics.capacity(id), "%s: 이틀 모아도 %d ≤ 상한 %d" % [Goods.title(id), all, t.logistics.capacity(id)])
	_check(not t.logistics.overflowing(), "시작부터 넘치지 않음")


func _test_compare() -> void:
	var t := _flat()
	var v: Dictionary = BuildingLevels.against_before(t, "house")
	var beds: Array = (v.rows as Array).filter(func(r: Dictionary) -> bool: return r.now != r.next and int(r.better) == 1)
	_check(v.name == TerritoryLogic.building_data("hovel").display_name and not beds.is_empty(), "오두막 카드: 움막보다 나아지는 줄 (%s)" % [v.rows])
	_check(BuildingLevels.against_before(t, "hovel").is_empty(), "첫 집은 견줄 앞 건물 없음")
	var tip: String = BuildingTip.for_build(t, TerritoryLogic.building_data("house"))
	_check(tip.contains("움막보다") and tip.contains(" → "), "툴팁에 전 → 후")
	var bad: Array[String] = []
	for data: BuildingData in TerritoryLogic.buildable_list(3):
		var text: String = BuildingTip.for_build(t, data)
		if data.max_level > 1 and not BuildingLevels.next_if_built(t, data.id).is_empty() and not text.contains("2레벨로 올리면"):
			bad.append(data.id)
	_check(bad.is_empty(), "올릴 수 있는 건물 카드마다 2레벨 비교 %s" % [bad])


func _test_weapon() -> void:
	var run := _field_run()
	var id: String = run.add_hunter(4, "archer", "세라", "h_sera")
	var g: Dictionary = run.gear_rack.equipped_gear(id, "weapon")
	if not g.is_empty():
		run.gear_rack.unequip(id, "weapon")
	var none: Dictionary = CompanionCards.info_hunter(run, run.territory.rules, id)
	_check(CompanionCards.weapon_text(none).begins_with("무기 없음") and CompanionCards.weapon_icon(none) == null, "안 꼈을 때: %s" % CompanionCards.weapon_text(none))
	var bow: Dictionary = run.gear_rack.add_gear("iron_bow")
	_check(run.gear_rack.equip(id, int(bow.uid)), "철 활을 끼움")
	var info: Dictionary = CompanionCards.info_hunter(run, run.territory.rules, id)
	var w: Dictionary = info.weapon
	_check(int(w.attack) == GearRack.gear_data(bow).attack + int(bow.plus) and int(w.total) == int(none.attack) + int(w.attack), "공격이 낀 만큼 오름: %s" % CompanionCards.weapon_text(info))
	_check(CompanionCards.weapon_icon(info) != null and CompanionCards.weapon_icon(info) == PixelArt.texture("shop", "iron_bow"), "철 활 그림")
	var card: Button = CompanionCards.make_card(info, null)
	_check(card.find_child("WeaponIcon", true, false) != null, "동료 카드에 무기 그림")
	card.free()


func _test_guild_room() -> void:
	var run := _field_run()
	var t: TerritoryLogic = run.territory
	for id: String in ["h_bram", "h_brann", "h_kas", "h_sera"]:
		run.add_hunter(3, String(RescueData.of(id).job), RescueData.of(id).display_name, id)
	run.fill_party_slots()
	var out: Array[String] = run.left_out_mates()
	_check(run.guild_level() == 0 and run.guild_need() == 1 and run.party_free() == 0 and not out.is_empty(), "길드가 없어 못 나가는 동료 %s" % [out])
	run.party_out.append(out[0])
	_check(not run.left_out_mates().has(out[0]), "일부러 뺀 동료는 안 알림")
	run.party_out.erase(out[0])
	var guild: Dictionary = _shop(t, Vector2i(2, 2))  # 아무 자리에 다 지은 길드
	guild.id = "hunters_guild"
	guild.level = 3
	run.fill_party_slots()
	_check(run.guild_need() == 0 and run.left_out_mates().is_empty(), "길드 3레벨: 더 안 늘어나니 안내도 없음 (%d레벨 · %d · %s)" % [run.guild_level(), run.guild_need(), run.left_out_mates()])


func _test_move_key() -> void:
	var keys: Dictionary = (load("res://autoload/controls.gd") as GDScript).get_script_constant_map().DEFAULTS
	_check(keys.get("building_move", []) == [KEY_G], "건물 이동 = G")
	var same: Array = keys.keys().filter(func(a: String) -> bool: return a != "building_move" and (keys[a] as Array).has(KEY_G))
	_check(same.is_empty(), "G를 쓰는 다른 액션 없음 %s" % [same])
