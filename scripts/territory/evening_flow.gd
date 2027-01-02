class_name EveningFlow
extends RefCounted
## 18:00 뒤의 차례: 저녁 물음 · 축제 · 손님 · 출정 · 쉬기 · 새벽


## 저녁 · 밤에 매 프레임: 18:00 순서 → 20:00 고백 컷인 → 「출발을 준비할까요?」 (30분마다, C-306) → 06:00 쉰 밤
static func evening(scene: TerritoryScene) -> void:
	if scene.day_done or scene.leaving or scene.window_open():
		return
	if scene.terr.dusk_day != scene.terr.day:
		if scene.terr.minute >= scene.terr.rules.dusk_minute:
			dusk(scene)
		return
	if scene.terr.life.festival_today() and not scene.terr.life.confess_seen and scene.terr.minute >= (scene.terr.rules.confession_hour - 6) * 60:
		scene.terr.life.confess_seen = true
		scene.play_confessions(scene.terr.life.confessed.duplicate(), 0)
		return
	if scene.terr.minute >= TerritoryLogic.NIGHT_END:
		scene.leaving = true
		(func() -> void: rest_at_home(scene)).call_deferred()
		return
	_ask_depart(scene)


## 18:00 순서가 끝나면 「출발을 준비할까요?」 → 예 = 바로 출발, 아니오 = 영지에 남고 30분 뒤 다시. 서장의 사냥 밤은 나가는 것만
static func _ask_depart(scene: TerritoryScene) -> void:
	if not TerritoryScene.ask_depart_on or not scene.departure_shown() or scene.to_dawn or GameStore.now.guide_busy() or scene.portal_after_report or Time.get_ticks_msec() < scene.ask_after_ms:
		return
	if scene.ask_day != scene.terr.day:
		scene.ask_day = scene.terr.day
		scene.ask_at = scene.terr.rules.dusk_minute
		scene.ask_off = false
	if scene.ask_off or scene.terr.minute < scene.ask_at or scene.the_run.departure_region(scene.the_run.next_night_day()).is_empty():
		return
	if scene.lord_menu.window.visible or scene.lord_menu.status.visible or scene.tool_mode != TerritoryScene.Mode.SELECT:  # 무언가 하는 중이면 끝난 뒤
		return
	scene.ask_at = int(scene.terr.minute) + scene.terr.rules.depart_ask_minutes
	TownWindows.make_room(scene)
	if TownWindows.open_study(scene):  # 감찰 전날 해 질 녘: 식탁 연습
		scene.ask_at = int(scene.terr.minute)
		return
	if LieUi.ask_alibi(scene, func() -> void: PortalSide.portal_go(scene)):  # 1일 저녁: [출발한다] 자리에서 핑계를 고름
		return
	if _ask_cook(scene):
		return
	if must_depart(scene):
		ConfirmBox.ask("해가 졌습니다. 사냥을 나가실 시간입니다.", ["세바스: 말을 준비해 두었습니다, 아가씨. 영지민들은 22:00까지 하던 일을 계속할 겁니다."], Callable(), func() -> void: PortalSide.portal_go(scene),
			{"no_only": true, "no_text": "출발한다", "no_name": "DepartGo", "locked": true, "extra": [PortalSide.portal_info(scene)]})
		return
	var quiet := Button.new()  # 오늘은 그만 묻기: 갈림길 · 「출정 가능 ›」로는 언제든 나감
	quiet.name = "DepartQuiet"
	quiet.text = "오늘은 그만 묻기"
	quiet.flat = true
	quiet.focus_mode = Control.FOCUS_NONE
	quiet.add_theme_font_size_override("font_size", 13)
	quiet.add_theme_color_override("font_color", CozyTheme.INK2)
	quiet.tooltip_text = "나가실 때는 갈림길이나 시계 옆 「출정 가능 ›」을 누르시면 됩니다"
	quiet.pressed.connect(func() -> void:
		scene.ask_off = true
		ConfirmBox.close_any())
	ConfirmBox.ask("출발을 준비할까요?", ["「아니오」면 영지에 남고, %d분 뒤에 다시 여쭙겠습니다." % scene.terr.rules.depart_ask_minutes], func() -> void: PortalSide.portal_go(scene), Callable(),
		{"yes_name": "DepartGo", "no_name": "DepartLater", "extra": [PortalSide.portal_info(scene)], "after": [PortalSide.portal_links(scene), quiet]})


static func _ask_cook(scene: TerritoryScene) -> bool:
	if scene.cook_asked == scene.terr.day or not scene.the_run.opening.cook_missing():
		return false
	scene.cook_asked = scene.terr.day
	var place: Array = scene.terr.buildings.filter(func(b: Dictionary) -> bool: return String(b.id) == "canteen")
	if place.is_empty() or scene.terr.book.free_seats(place[0]) <= 0:
		return false
	scene.ask_at = int(scene.terr.minute)
	ConfirmBox.ask("식당에 불이 꺼져 있습니다.", ["세바스: 「솥은 있는데 젓는 사람이 없군요. 이대로 나가시면 마을은 굶고, 숲의 주인은 내일로 미뤄집니다. 한 사람 앉혀 두고 나가시지요.」"], func() -> void:
		if not scene.terr.book.seat_best(place[0]):  # 노는 사람이 없으면 벌목장 (없으면 다른 채집 칸)에서 한 명
			for id: String in ["lumber_yard", "quarry", "forager_hut", "farm"]:
				var from: Array = scene.terr.buildings.filter(func(b: Dictionary) -> bool: return String(b.id) == id and not scene.terr.book.sent_to(int(b.uid)).is_empty())
				if not from.is_empty():
					scene.terr.book.unseat_last(int(from[0].uid))
					break
			scene.terr.book.seat_best(place[0])
		scene.terr.book.assign_jobs()
		scene.opening_check()
		scene.refresh(),
		Callable(), {"yes_name": "CookSeat", "yes_text": "한 명 앉히고 간다", "no_name": "CookLater", "no_text": "그대로 나간다"})
	return true


## 서장에서 꼭 나가야 하는 밤인가 (C-306): 낮 할 일을 다 했고 다음 단계가 「출발」. 쉬기 · 새벽까지 넘기기가 없음
static func must_depart(scene: TerritoryScene) -> bool:
	return scene.the_run != null and scene.the_run.opening != null and String(scene.the_run.opening.current(false).get("id", "")) in ["p_depart", "p_depart2"]


## 18:00 순서 (C-068): ① 영주 식사 (자동) → ② 그날 정해진 일 (사냥꾼의 밤 · 감찰) → ③ 광장 축제 → ④ 갈림길 횃불이 켜짐
static func dusk(scene: TerritoryScene) -> void:
	LieUi.dusk(scene)  # 안 만난 사람의 말이 퍼짐
	for line: String in SebasErrand.dusk(scene.the_run):
		scene.add_event(line)
	scene.terr.dusk_day = scene.terr.day
	scene.to_dusk = false
	scene.dusk_busy = true
	scene.the_run.dusk_meal()
	var meal: Dictionary = scene.the_run.last_meal
	if not meal.is_empty() and not bool(meal.get("lord_fed", true)):
		scene.add_event("18:00 세바스: 아가씨, 오늘 밤 드실 피가 모자랍니다. (굶주림)")
	elif not meal.is_empty():
		scene.add_event("18:00 영주 식사: 피 %d (남은 피 %d)" % [int(meal.get("eaten", 0)), scene.terr.blood])
	scene.refresh()
	if not meal.is_empty() and bool(meal.get("lord_fed", true)) and scene.the_run.opening != null and scene.the_run.opening.active() and not scene.the_run.field_flags.has(Flags.FIRST_MEAL_TOLD):
		scene.the_run.field_flags[Flags.FIRST_MEAL_TOLD] = true  # 서장 첫 식사 (C-150): 피 칸이 붉게 3번 · 세바스 한 줄 ([혼자 하기]도)
		scene.hud.flash_cell("blood")
		var left: int = scene.terr.blood
		var home: WeakRef = weakref(scene)  # 그 사이 출발하면 영지 화면이 닫힘
		scene.get_tree().create_timer(1.1).timeout.connect(func() -> void:
			var here: TerritoryScene = home.get_ref() as TerritoryScene
			if here != null:
				var days: int = left / maxi(here.terr.lord_meal(), 1)
				var word: String = "하루도 못 갈" if days <= 0 else (TerritoryScene.DAY_WORDS[days] if days < TerritoryScene.DAY_WORDS.size() else "%d일" % days)
				GameStore.now.first_guide.say([TerritoryScene.FIRST_MEAL_LINE % [left, word]] as Array[String]))
	if not scene.the_run.is_quiet_day() and scene.the_run.defense.hunters_due():  # 사냥꾼의 밤 (C-050): 출발 준비 화면이 저절로
		scene.portal_after_report = false
		scene.gate_map_after = false
		scene.the_run.defense.hold_hunters()
		scene.leaving = true
		RaidMarch.play(scene, func() -> void: (func() -> void: leave_by_gate(scene, true)).call_deferred())  # 횃불 행렬 → 준비 창
		return
	if scene.terr.audit.due():  # 7일 제국 감찰 (C-030)
		scene.first_ui.show_audit((func() -> void: _after_audit(scene)))
		return
	_dusk_festival(scene)


## 감찰 뒤: 감찰관이 묵으면 그 밤은 새벽까지 넘김 (사냥 없음), 몰래 사냥이면 갈림길
static func _after_audit(scene: TerritoryScene) -> void:
	scene.report_box.visible = false
	if scene.audit_stay():
		scene.portal_after_report = false
		scene.gate_map_after = false
		scene.add_event("세바스: 오늘 밤은 손님방에 감찰관이 묵습니다. 관 속에서 얌전히 계시지요. (새벽까지 넘깁니다)")
		_start_dawn_skip(scene)
		return
	scene.open_gate()


## ③ 광장 축제 굴리기 → 오픈 연출 → (처음이면 세바스 안내) → 질문
static func _dusk_festival(scene: TerritoryScene) -> void:
	if not scene.terr.life.roll_festival(BaronPlan.must_go_out(scene.the_run)):
		scene.open_gate()
		return
	var table: FestivalTable = scene.terr.life.festival_table()
	var plaza: Dictionary = scene.plaza_cell()
	if not plaza.is_empty():
		scene.grid_view.focus_cell(scene.terr.center_of(plaza))
	var short: bool = scene.terr.life.festival_count > 0
	scene.play_fx(func(fx: FestivalFx) -> void:
		fx.play_open(scene.plaza_screen(), table.lanterns, table.fireworks, table.open_short_seconds if short else table.open_seconds, short),
		func() -> void: GameStore.now.first("first_festival", null, (func() -> void: _ask_festival(scene))))


## 축제 질문 (세바스 대화창): [열어 준다] / [오늘은 안 된다]
static func _ask_festival(scene: TerritoryScene) -> void:
	TownWindows.make_room(scene)
	var table: FestivalTable = scene.terr.life.festival_table()
	var layer := CanvasLayer.new()
	layer.layer = 20
	scene.add_child(layer)
	scene.talk = SebasDialog.new()
	scene.talk.note_text = table.question_note
	var lines: Array[String] = [table.question]
	scene.talk.setup(lines, [{"name": "FestivalYes", "text": "열어 준다 (%s)" % FearText.gauge(scene.terr.rules.scale_festival), "main": true}, {"name": "FestivalNo", "text": "오늘은 안 된다", "main": false}])
	scene.talk.chosen.connect(func(choice: String) -> void:
		layer.queue_free()
		scene.talk = null
		if choice == "FestivalYes":
			scene.add_event("세바스: " + table.yes_line)
			scene.add_event(scene.terr.life.open_festival())
			_festival_night(scene)
		else:
			scene.add_event("세바스: " + table.no_line)
			scene.play_fx(func(fx: FestivalFx) -> void: fx.play_fall(scene.plaza_screen(), table.lanterns), scene.open_gate))
	layer.add_child(scene.talk)


## 2막의 아침 장면 (Act2Plan): 새벽 소식 · 면접 창이 다 닫힌 뒤, 해 지기 전에 한 번
static func check_act2(scene: TerritoryScene) -> void:
	if scene.the_run == null or not scene.the_run.in_act2() or scene.terr.dusk_day == scene.terr.day or scene.the_run.dawn_pending or scene.terr.wages.pending:
		return
	if not scene.calm():
		return
	var id: String = Act2Plan.scene_due(scene.the_run)
	if id != "":
		scene.play_story(Act2Plan.take_scene(scene.the_run, id), scene.refresh)
		return
	if not scene.terr.forest_news.is_empty():  # 얻은 땅 쪽 숲이 열린 아침
		scene.play_forest_open()
		return
	var recap: Array[String] = Act2Plan.recap(scene.the_run)
	if not recap.is_empty() and not ConfirmBox.is_open():  # 2막 끝: 「이번 밤들」
		ConfirmBox.ask(String(Act2Plan.RECAP.title), recap, Callable(), func() -> void: scene.the_run.field_flags[Flags.ACT2_RECAP] = true,
			{"no_only": true, "no_text": String(Act2Plan.RECAP.close), "no_name": "RecapClose", "width": 520})
		return
	match Act2Plan.question_due(scene.the_run):
		"reveal":
			_ask_reveal(scene)
		"four":
			_ask_names(scene, Act2Plan.STARS.four_question, Act2Plan.four_due(scene.the_run), Act2Plan.STARS.four, "Four_", "", func(run: RunState, id: String) -> String:
				Act2Plan.asked(run)
				return Act2Plan.raise_four(run, id))
		"five":
			_ask_five(scene)


## ★5 약속 (23일 아침에 저절로, 미루면 할 일 줄에서)
static func _ask_five(scene: TerritoryScene) -> void:
	_ask_names(scene, Act2Plan.STARS.question if Act2Plan.date(scene.the_run) < 24 else Act2Plan.STARS.question_late, Act2Plan.five_due(scene.the_run), Act2Plan.STARS.five_fx, "Five_", "FiveDone", func(run: RunState, id: String) -> String:
		Act2Plan.asked(run)
		return Act2Plan.raise_five(run, id))


## 할 일 줄을 눌러 여는 물음: five ★5 약속 · sorry 떠난 사람 · branch 새 동료의 갈래
static func ask_act2(scene: TerritoryScene, what: String) -> void:
	if not scene.calm():
		return
	if what == "sorry" and Act2Plan.sorry_due(scene.the_run):
		_ask_sorry(scene)
	elif what == "branch" and Act2Plan.branch_due(scene.the_run) != "":
		_ask_branch(scene, Act2Plan.branch_due(scene.the_run))
	elif what == "five" and not Act2Plan.five_due(scene.the_run).is_empty():
		_ask_five(scene)


## 2막 물음 하나: 세바스 대화창 + 단추들. 고르면 then(단추 이름)
static func _ask(scene: TerritoryScene, lines: Array, buttons: Array, then: Callable) -> void:
	TownWindows.make_room(scene)
	var layer := CanvasLayer.new()
	layer.layer = 20
	scene.add_child(layer)
	scene.talk = SebasDialog.new()
	var said: Array[String] = []
	said.assign(lines)
	scene.talk.setup(said, buttons)
	scene.talk.chosen.connect(func(choice: String) -> void:
		layer.queue_free()
		scene.talk = null
		var text: String = then.call(choice)
		if text != "":
			scene.add_event(text)
		scene.refresh())
	layer.add_child(scene.talk)


## 떠난 사람을 찾아감 (할 일 줄에서)
static func _ask_sorry(scene: TerritoryScene) -> void:
	var m: Dictionary = Act2Plan.MARCH
	_ask(scene, m.sorry, [{"name": "SorrySay", "text": String(m.sorry_say), "main": true}, {"name": "SorryLamp", "text": String(m.sorry_lamp), "main": true}, {"name": "SorryLater", "text": "오늘은 안 간다", "main": false}],
		func(choice: String) -> String: return Act2Plan.say_sorry(scene.the_run, {"SorrySay": "say", "SorryLamp": "lamp"}.get(choice, "")))


## 이름을 고르는 물음 (19일 ~ ★4 한 사람 · 23일 ★5 둘까지): 단추마다 이름과 그 사람의 효과 한 줄
static func _ask_names(scene: TerritoryScene, lines: Array, people: Array[Dictionary], fx: Dictionary, prefix: String, done: String, then: Callable) -> void:
	var buttons: Array = []
	for h: Dictionary in people:
		buttons.append({"name": prefix + String(h.id), "text": "%s\n%s" % [String(h.name), String(fx[String(h.named)])], "main": true})
	if done != "":
		buttons.append({"name": done, "text": "나중에 (할 일에서 다시)", "main": false})
	_ask(scene, lines, buttons, func(choice: String) -> String: return then.call(scene.the_run, choice.trim_prefix(prefix)))


## 2막의 공개: [내 입으로 말한다] / [부인한다]. 의심이 100이었으면 고를 틈 없이 거울
static func _ask_reveal(scene: TerritoryScene) -> void:
	if scene.terr.suspicion >= 100:
		Act2Plan.reveal(scene.the_run, "mirror")
		return
	TownWindows.make_room(scene)
	var layer := CanvasLayer.new()
	layer.layer = 20
	scene.add_child(layer)
	scene.talk = SebasDialog.new()
	var lines: Array[String] = []
	lines.assign(Act2Plan.REVEAL.question)
	scene.talk.setup(lines, [{"name": "RevealTell", "text": String(Act2Plan.REVEAL.tell), "main": true}, {"name": "RevealDeny", "text": String(Act2Plan.REVEAL.deny), "main": false}])
	scene.talk.chosen.connect(func(choice: String) -> void:
		layer.queue_free()
		scene.talk = null
		Act2Plan.reveal(scene.the_run, "told" if choice == "RevealTell" else "denied")
		scene.refresh())
	layer.add_child(scene.talk)


## 2막의 새 동료: 「여기서 어떻게 살래」라는 첫 물음 = ★3 갈래
static func _ask_branch(scene: TerritoryScene, realm: String) -> void:
	TownWindows.make_room(scene)
	var mate: Dictionary = Act2Plan.land(realm).mate
	var layer := CanvasLayer.new()
	layer.layer = 20
	scene.add_child(layer)
	scene.talk = SebasDialog.new()
	var lines: Array[String] = []
	lines.assign(mate.question)
	scene.talk.setup(lines, [{"name": "BranchA", "text": String(mate.branches.a.button), "main": true}, {"name": "BranchB", "text": String(mate.branches.b.button), "main": true}])
	scene.talk.chosen.connect(func(choice: String) -> void:
		layer.queue_free()
		scene.talk = null
		scene.add_event(Act2Plan.pick_branch(scene.the_run, realm, "a" if choice == "BranchA" else "b"))
		scene.refresh())
	layer.add_child(scene.talk)


## 축제를 연 밤: 사냥을 쉼 (TerritoryScene.gate_lit가 막음). 횃불 소식 · 저녁 이야기 (open_gate) 없이 저녁을 흘려보내고, 낮에 예약한 출발도 지움
static func _festival_night(scene: TerritoryScene) -> void:
	scene.portal_after_report = false
	scene.gate_map_after = false
	scene.dusk_busy = false
	scene.refresh()


## 4일 새벽 「남작의 사자」: 새벽 소식 · 면접 · 알현 창이 다 닫힌 뒤 한 번. 지도 위로 걸어 들어와 말하고 돌아감 → 4일 심부름
static func check_baron_envoy(scene: TerritoryScene) -> void:
	if scene.terr.day != scene.terr.rules.audit_envoy_day or scene.terr.audit.envoy_choice != "" or scene.day_done or scene.leaving:
		return
	if not scene.calm():  # 안내 고리 · 영주 메뉴를 보는 중엔 기다림 (C-231)
		return
	for line in scene.terr.audit.meet_envoy():
		scene.add_event(line)
	scene.play_map_scene(EnvoyScene.new(scene, scene.terr).make(), scene.grid_view.fit_view)


## 상인 방문 (C-086 1장 · C-189): 연구 「장사」가 끝나면 바로 (다른 창이 다 닫히고 도구를 안 쥔 때), 「나중에」 뒤엔 그날 아침 (07:00 전)
static func check_merchant(scene: TerritoryScene) -> void:
	if scene.day_done or scene.leaving or scene.tool_mode != TerritoryScene.Mode.SELECT or not scene.terr.shop.visit_due():
		return
	if scene.terr.shop.state == "later" and scene.minute - TerritoryHud.DAY_START >= 60.0:
		return
	if not scene.calm():  # 안내 고리 · 영주 메뉴를 보는 중엔 기다림 (C-231)
		return
	_ask_merchant(scene)


## 상인 대화창 (세바스 대화창 틀, 이름 줄 [상인]): [좋다] / [나중에] → 3일 뒤 다시 (상점은 어느 쪽이든 지을 수 있음)
static func _ask_merchant(scene: TerritoryScene) -> void:
	TownWindows.make_room(scene)
	var layer := CanvasLayer.new()
	layer.layer = 20
	scene.add_child(layer)
	scene.talk = SebasDialog.new()
	var lines: Array[String] = ["{smile} 영주님, 갈림길에 짐 보따리를 진 상인이 찾아왔습니다.",
		"[상인] 이 영지, 사람 냄새가 제법 나는군요. 장사가 되겠습니다. 영주님, 작은 가게 하나만 지어 주시면 안 되겠습니까? 재료 절반은 제가 대지요."]
	scene.talk.setup(lines, [{"name": "ShopYes", "text": "좋다", "main": true}, {"name": "ShopLater", "text": "나중에", "main": false}])
	scene.talk.chosen.connect(func(choice: String) -> void:
		layer.queue_free()
		scene.talk = null
		if choice == "ShopYes":
			scene.add_event(scene.terr.shop.accept_visit())
			scene.add_event("상인: 현명하십니다. 다 지어지면 바로 문을 열지요.")
		else:
			scene.add_event(scene.terr.shop.postpone_visit())
		scene.refresh())
	layer.add_child(scene.talk)


## 해 질 녘의 남작 이야기 (C-260): 바르그를 이긴 뒤 첫 저녁 = 다 함께 먹는 저녁, 10일부터 = 결전 준비 고르기. 띄웠으면 true
static func baron_evening(scene: TerritoryScene) -> bool:
	if scene.the_run.is_quiet_day():
		return false
	if BaronPlan.supper_due(scene.the_run):
		scene.the_run.field_flags[Flags.SUPPER12] = true
		scene.play_story(BaronScenes.supper(scene.the_run), scene.open_gate)
		return true
	if scene.prep_asked == scene.terr.day or not BaronPlan.prep_due(scene.the_run):
		return false
	scene.prep_asked = scene.terr.day
	TownWindows.make_room(scene)
	var layer := CanvasLayer.new()
	layer.layer = 20
	scene.add_child(layer)
	var panel := BaronPrepPanel.new()
	panel.setup(BaronPlan.bond_list(scene.the_run), scene.the_run)
	panel.told.connect(scene.add_event)
	scene.cutscene = panel
	panel.done.connect(func(pick: String) -> void:
		layer.queue_free()
		scene.cutscene = null
		if pick != "":
			BaronPlan.pick_prep(scene.the_run, pick)
			for line: String in BaronPlan.pick_lines(pick, FinalePlan.road_of(scene.the_run.field_flags)):
				scene.add_event(line)
		scene.open_gate())
	layer.add_child(panel)
	return true


## [새벽까지 ▶▶]를 보일까 (18:00 ~ 06:00, 영지에 남아 있는 동안)
static func can_skip_to_dawn(scene: TerritoryScene) -> bool:
	return not scene.the_run.manual_bedtime() and not scene.day_done and scene.terr.dusk_day == scene.terr.day and not must_depart(scene)


## 1일 안내를 다 따라왔으면 빈 오후 없이 저녁으로 (한 번만, [혼자 하기]는 버튼으로)
static func guide_dusk_due(scene: TerritoryScene) -> bool:
	if not scene.terr.guide_on or scene.the_run.field_flags.has(Flags.DUSK_AUTO) or scene.tool_mode != TerritoryScene.Mode.SELECT or String(scene.the_run.opening.current(false).get("id", "")) != "p_depart" or not can_skip_to_dusk(scene):
		return false
	scene.the_run.field_flags[Flags.DUSK_AUTO] = true
	return true


## [저녁까지 ▶▶]를 보일까: 새 이야기의 낮마다, 서장의 낮 할 일이 없고 (공사만 기다리는 것은 됨) 안내 · 창이 없는 18:00 전
static func can_skip_to_dusk(scene: TerritoryScene) -> bool:
	if scene.the_run == null or scene.the_run.opening == null or scene.the_run.manual_bedtime():
		return false
	if scene.day_done or scene.leaving or scene.terr.dusk_day == scene.terr.day or scene.terr.minute >= scene.terr.rules.dusk_minute or not (OpeningFlow.opening_free(scene) or OpeningFlow.opening_rising(scene)):
		return false
	return not scene.window_open() and not scene.windows_up() and not is_instance_valid(scene.shop_screen) and not scene.guide_flow.hard_active() and not GameStore.now.guide_busy()


## [저녁까지 ▶▶] 확인 창: 순간이동 (_fast_to_dusk)이 아니라 감아서 일꾼 · 자원이 차는 것이 보임. 18:00에 멈추고 저절로 나가지는 않음
static func ask_skip_to_dusk(scene: TerritoryScene) -> void:
	if not can_skip_to_dusk(scene) or scene.to_dusk:
		return
	scene.hud.close_popup()
	ConfirmBox.ask("해 질 녘까지 넘기시겠습니까?", TodoCard.skip_lines(scene.the_run),
		(func() -> void: start_dusk_skip(scene)), Callable(), {"yes_name": "DuskYes"})


static func start_dusk_skip(scene: TerritoryScene) -> void:
	scene.to_dusk = true
	scene.dusk_seen = TodoCard.open_things(scene.the_run)
	scene.close_selection()
	if scene.day_speed == 0:
		scene.set_speed(1)
	scene.add_event("해 질 녘까지 넘깁니다 ▶▶")
	scene.refresh()


## [새벽까지 ▶▶] 확인 창 (공용 확인 창, C-071)
static func ask_skip_to_dawn(scene: TerritoryScene) -> void:
	if not can_skip_to_dawn(scene) or scene.to_dawn:
		return
	scene.hud.close_popup()
	ConfirmBox.ask("새벽까지 넘기시겠습니까? 오늘 밤은 나가지 않습니다.", ["쉰 밤: 동료 피로 0 · 부상 회복. 귀환 보상은 없습니다."] + Act2Plan.rest_loss(scene.the_run),
		(func() -> void: _start_dawn_skip(scene)), Callable(), {"yes_name": "DawnYes"})


## 새벽까지 빨리 감기 (밤 근무 산출은 새벽 정산 그대로). 20:00 고백 컷인이 있으면 한 번 멈춰 보여 줌
static func _start_dawn_skip(scene: TerritoryScene) -> void:
	scene.to_dawn = true
	if scene.day_speed == 0:
		scene.set_speed(1)
	scene.add_event("새벽까지 넘깁니다 ▶▶")
	scene.refresh()


## 06:00 (나가지 않음) · 감찰관이 묵는 밤: 쉰 밤 → 새벽 영지 (C-068)
static func rest_at_home(scene: TerritoryScene) -> void:
	if not scene.day_done:
		for line in scene.close_day():
			scene.add_event(line)
	scene.the_run.leave_territory()
	if scene.the_run.is_finished():
		scene.get_tree().change_scene_to_file(TerritoryScene.MENU_SCENE)
		return
	scene.the_run.rest_night()
	GameStore.now.field_region_chosen = false
	GameStore.now.save_dawn()  # 쉰 밤의 새벽도 되돌아갈 새벽
	scene.get_tree().change_scene_to_file(GameStore.TERRITORY_SCENE)


## 갈림길로 나감 (C-068): 하루를 닫고 (나간 시각 기억) → 밤 지도. to_prep · 갈 곳 없음 · 사냥꾼의 밤이면 출발 준비 화면
static func leave_by_gate(scene: TerritoryScene, to_prep: bool = false) -> void:
	if not scene.day_done:
		scene.day_done = true
		scene.to_dawn = false
		scene.hud.close_popup()
		scene.the_run.leave_by_gate()
	else:
		scene.the_run.leave_territory()
	if scene.the_run.is_finished():
		scene.get_tree().change_scene_to_file(TerritoryScene.MENU_SCENE)
		return
	var region: Dictionary = scene.the_run.departure_region(scene.the_run.current_day())
	if to_prep or region.is_empty() or scene.the_run.defense.hunters_due():
		GameStore.now.prep_from_territory = false
		scene.get_tree().change_scene_to_file(GameStore.DUSK_SCENE)
		return
	GameStore.now.depart_to_field(region.id)


## 처음으로 밤에 나가는 때인가 (「지켜보는 불빛」). 부서진 포탈이 없는 옛 지도 · 성을 지키는 밤이면 아님
static func first_night_due(run: RunState) -> bool:
	return not DepartureFx.skip_all and not run.went_out() and not run.territory.gate_building().is_empty() and not run.defense.hunters_due() \
		and not run.departure_region(run.next_night_day()).is_empty()


## 처음 나가는 밤의 연출 → 바로 밤 지도. 나올 차례가 아니면 false (늘 하던 출정 연출로)
static func play_first_night(scene: TerritoryScene) -> bool:
	if not first_night_due(scene.the_run):
		return false
	scene.leaving = true
	scene.hud.close_popup()
	scene.set_mode(TerritoryScene.Mode.SELECT)
	scene.close_selection()
	if scene.in_cellar:
		scene.leave_cellar()
	scene.ui_root.visible = false
	var layer := CanvasLayer.new()
	layer.layer = 24
	scene.add_child(layer)
	scene.map_scene = MapCutscene.new()
	scene.map_scene.name = "MapCutscene"
	scene.map_scene.setup(scene, WatchingLight.make(scene.terr, scene.the_run.next_night_day()))
	scene.map_scene.finished.connect(func() -> void: (func() -> void: leave_by_gate(scene, false)).call_deferred(), CONNECT_ONE_SHOT)  # 까만 화면은 밤 지도가 뜰 때까지 그대로
	layer.add_child(scene.map_scene)
	return true


## 파티가 갈림길을 지나 어두운 숲으로 걸어 나감 (C-210) → then
static func play_departure(scene: TerritoryScene, then: Callable) -> void:
	scene.leaving = true
	scene.hud.close_popup()
	scene.set_mode(TerritoryScene.Mode.SELECT)
	scene.close_selection()
	scene.ui_root.visible = false
	var ids: PackedStringArray = []
	for unit in scene.the_run.next_party():
		ids.append(unit.id)
	scene.leaving_ids = ids
	var layer := CanvasLayer.new()
	layer.layer = 24
	scene.add_child(layer)
	scene.departure = DepartureFx.new()
	scene.departure.name = "DepartureFx"
	scene.departure.setup(scene, ids)
	scene.departure.finished.connect(func() -> void: then.call_deferred())
	layer.add_child(scene.departure)


## 귀환 · 쉰 밤 뒤 영지의 새벽 (C-203): 따로 보고 창 없이 문장은 모두 사건 기록에, 놓치면 안 되는 것만 결산 창에
static func start_dawn(scene: TerritoryScene) -> void:
	var lines: Array[String] = _dawn_lines(scene)
	for line in lines:
		scene.add_event(line)
	scene.ledger_ui.set_news(lines)
	after_dawn(scene)


## 어젯밤 문장들 (밤 결과 · 영지 하루). 얻은 것은 귀환 정산 화면이 이미 보여 줌
static func _dawn_lines(scene: TerritoryScene) -> Array[String]:
	var night: Dictionary = scene.the_run.last_night
	var lines: Array[String] = []
	if not night.get("quiet", false) and not night.get("rested", false):
		var parts: PackedStringArray = []
		var gained: Dictionary = night.get("gained", {})
		for key: String in gained:
			if int(gained[key]) > 0:
				parts.append(scene.loot_label(key, int(gained[key])))
		lines.append("어젯밤 얻은 것: " + (", ".join(parts) if not parts.is_empty() else "없음"))
	if night.get("dawn_loss", false):
		lines.append("해가 뜬 뒤에 돌아오셔서 짐의 30%를 잃었습니다. 햇빛은 언제나 세금이 비쌉니다.")
	for key: String in ["prisoners", "notes", "joined"]:
		for line: String in night.get(key, []):
			lines.append(line.replace("**", ""))
	for line in scene.the_run.day_report:  # 어제 하루를 닫으며 만든 보고 (굶주림 · 떠남 · 의심 · 저울): 갈림길로 나가면 볼 틈이 없었음
		lines.append(line.replace("**", ""))
	for line: String in night.get("night_work", []):
		lines.append(line.replace("**", ""))
	var meal: Dictionary = scene.the_run.last_meal
	if not meal.is_empty() and not meal.get("lord_fed", true) and scene.terr.hunger_pct() > 0:
		lines.append("어젯밤 영주님은 피가 모자라 굶으셨습니다 (최대 HP −%d%%)." % scene.terr.hunger_pct())
	if scene.terr.castle.is_market_day():
		lines.append("오늘은 장날입니다. 상점에 금색 특별 물건이 들어왔습니다 (22:00까지).")
	return lines


## 새벽 순서: 결산 창 (C-186). 갈림길에 온 사람은 창이 다 닫힌 뒤 종이 알림 (C-220)
static func after_dawn(scene: TerritoryScene) -> void:
	scene.ledger_ui.show_ledger(func() -> void:
		scene.the_run.dawn_pending = false
		scene.the_run.day_report.clear()
		scene.terr.gate.open_today()
		scene.report_box.visible = false)
