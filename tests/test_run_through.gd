extends SceneTree
## 1막 관통 (로직만): 새 게임 → 낮 → 밤 지도 → 전투 정산 → 귀환 → 저장 · 불러오기까지 13일을 오류 없이 지나는지. 숫자는 안 봄 (run_tests.py가 스크립트 오류를 실패로 셈)
func _initialize() -> void:
	_go.call_deferred()
func _go() -> void:
	var gs: Node = root.get_node("GameState")
	gs.start_new_run()
	gs.run.opening.skip()
	gs.run.add_hunter(2, "archer", "하겐", "h_bram")
	gs.run.add_hunter(1, "warrior", "브란", "h_brann")
	gs.run.levels["lord"] = 6
	for day in 13:
		var run: RunState = gs.run
		if run.act_over != "":
			break
		run.territory.start_day()
		run.leave_by_gate()
		run.depart()
		var night: NightMapLogic = run.make_night_map()
		var asks: Array = []
		night.battle_requested.connect(func(r: Dictionary) -> void: asks.append(r))
		for step in 3:
			var to: Array = night.map.sites.map(func(s: Dictionary) -> String: return String(s.id)).filter(func(id: String) -> bool: return night.can_move(id))
			if to.is_empty() or night.returned:
				break
			night.move_to(to[(day + step) % to.size()])
			if night.is_waiting_battle() and not asks.is_empty():
				var enc: EncounterData = run.night_encounter(asks[-1])
				var logic: DarkBattleLogic = run.instant_battle(enc, day * 10 + step)
				run.battle_done_lines(logic, enc)
				RunState.settle_night_battle(logic, night)
		var back: NightMapLogic = NightMapLogic.from_dict(JSON.parse_string(JSON.stringify(night.to_dict())), night.rules)
		run.end_night_map(back)
		var guard: int = 0
		while run.spoils.picks_left > 0 and guard < 9:
			guard += 1
			var offer: Array = run.spoils.make_spoils_offer()
			if offer.is_empty() or not run.spoils.pick_spoil(String(offer[0].get("id", ""))):
				run.spoils.skip_edict()
		while not run.training.next_skill_pick().is_empty() and guard < 30:
			guard += 1
			run.training.choose_skill(run.training.skill_offer.ids[0])
		gs.save_dawn()
		gs.end_run()
		print(day + 1, " load ", gs.load_run(), " ", gs.continue_info(), " 깃발 ", gs.run.baron_front.baron_text(), " | ", gs.run.baron_front.siege, gs.run.defense.counter, gs.run.act_over)
		if gs.run.defense.hunters_due():
			gs.run.defense.start_hunters({})
			var enc2: EncounterData = gs.run.defense.hunters_encounter()
			gs.run.defense.dark_defense(enc2, 1).run_to_end()
			for wave: Dictionary in gs.run.defense.hunters.waves:  # 지면 1막 끝이라 (선발대도) 막은 것으로 치고 이어 감
				gs.run.defense.hunters_battle_done(BattleOutcome.Result.VICTORY)
			gs.run.defense.finish_hunters()
			print("  방어전 ", gs.run.act_over)
	var ok: bool = gs.run != null and gs.run.defense != null and gs.run.territory.day == 14 and gs.run.field_flags.has("vanguard") and gs.rewind_dawns().size() == 2
	print("  ok   14일 새벽 · 선발대를 겪음 · 되돌아갈 새벽 둘" if ok else "  FAIL %d일 · %s" % [gs.run.territory.day, gs.run.act_over])
	quit(0 if ok else 1)
