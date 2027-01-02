class_name PortalSide
extends RefCounted
## 성의 포탈: 열린 거점 · 출전 위치


## 해 질 녘 갈림길 횃불이 켜짐이고 사냥을 나갈 수 있나 (처음 안내 first_departure, C-061)
static func portal_open(scene: TerritoryScene) -> bool:
	return scene.gate_lit() and not scene.report_box.visible and not scene.modal_up()


## 갈림길 (포탈)의 화면 사각형
static func portal_rect(scene: TerritoryScene) -> Rect2:
	var r: Rect2i = scene.terr.map.portal_rect()
	if not scene.terr.map.crossroads.is_empty():
		r = r.merge(Rect2i(r.position + Vector2i(-1, -1), Vector2i(3, 2)))  # 이정표 그림은 갈림길 칸보다 왼쪽 · 위로 나와 있음 (C-210)
	var a: Vector2 = scene.grid_view.global_position + scene.grid_view.cell_to_screen(Vector2(r.position))
	var b: Vector2 = scene.grid_view.global_position + scene.grid_view.cell_to_screen(Vector2(r.end))
	return Rect2(a, Vector2.ZERO).expand(b)


## 갈림길 확인 창 (screens.md ⑱, C-068 · C-071 공용 확인 창): 낮 「아직 해가 떠 있습니다…」 / 18:00 ~ 04:00 「사냥 맵으로…」 / 04:00 ~ 06:00 「오늘 밤은 늦었습니다」
static func show_portal(scene: TerritoryScene, from_portal: bool = false) -> void:
	scene.hud.close_popup()
	if not from_portal:  # 갈림길로 나가면 포탈에서 고른 자리는 버림 (C-112 ④)
		scene.the_run.portal_pick = ""
	if _ask_closed(scene):
		return
	var evening: bool = scene.terr.dusk_day == scene.terr.day
	var region: Dictionary = scene.the_run.departure_region(scene.the_run.next_night_day())
	var box: ConfirmBox = ConfirmBox.ask("사냥 맵으로 이동하시겠습니까?" if evening else "아직 해가 떠 있습니다. 해 질 녘까지 기다렸다가 사냥 맵으로 이동하시겠습니까?",
		[], func() -> void: _portal_yes(scene), Callable(), {"yes_name": "PortalYes", "extra": [portal_info(scene)], "after": [portal_links(scene)]})
	box.yes_button.disabled = region.is_empty()


## 오늘 밤 못 나가는 까닭 창 (갈림길 · 성의 포탈 같이 씀): 사냥 없는 날 · 감찰관이 묵는 저녁 · 축제를 연 밤 · 04:00 뒤. 띄웠으면 true
static func _ask_closed(scene: TerritoryScene) -> bool:
	var evening: bool = scene.terr.dusk_day == scene.terr.day
	var closed: String = ""
	if scene.the_run.is_quiet_day():  # 밤 사냥을 꺼 둔 날만 (C-037)
		closed = "꺼진 돌문입니다.|세바스: 밤 사냥 문은 아직 닫혀 있습니다."
	elif evening and scene.audit_stay():
		closed = "오늘 밤은 나갈 수 없습니다.|세바스: 손님방에 감찰관이 묵고 있습니다."
	elif evening and scene.terr.life.festival_today():
		closed = scene.terr.life.festival_table().closed_line
	elif evening and scene.terr.minute >= scene.terr.rules.gate_close_minute:
		closed = "곧 동이 틉니다. 오늘 밤은 늦었습니다."
	if closed == "":
		return false
	ConfirmBox.ask(closed.get_slice("|", 0), [closed.get_slice("|", 1)] if closed.contains("|") else [], Callable(), Callable(), {"no_only": true, "no_text": "닫기"})
	return true


## 「검은 숲 · 미라벨 + 하겐 · 18:00 · 남은 밤 12시간」 한 줄 (갈림길 창 · 18:00 물음)
static func portal_info(scene: TerritoryScene) -> Label:
	var region: Dictionary = scene.the_run.departure_region(scene.the_run.next_night_day())
	var names: PackedStringArray = []
	for unit in scene.the_run.next_party():
		names.append(unit.display_name)
	var m: int = int(scene.minute) if scene.terr.dusk_day == scene.terr.day else TerritoryHud.DAY_END
	var left: int = scene.night_left()
	var info := Label.new()
	info.name = "PortalInfo"
	info.text = "%s · %s · %02d:%02d · 남은 밤 %d시간%s" % [region.get("name", "갈 수 있는 곳 없음"), " + ".join(names), m / 60 % 24, m % 60,
		left / 60, " %d분" % (left % 60) if left % 60 != 0 else ""]
	if not scene.the_run.opening.west_phase():  # 오늘 밤의 옆길 둘 (밤 지도에 이름표로 보임)
		for row: Dictionary in (load(NightMapLogic.LANES_PATH) as SidePathTable).tonight(scene.the_run.next_night_day()):
			info.text += "\n옆길: %s (%s) — %s" % [String(row.name), String(NightMapData.REALMS[String(row.realm)].short), String(row.text)]
	info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	info.add_theme_font_size_override("font_size", 13)
	info.add_theme_color_override("font_color", CozyTheme.INK2)
	return info


## 「파티 바꾸기 ›」 (영주 메뉴 파티 창) · 「출발 준비 ›」 (출전 위치 · 칙령 · 스킬 · 장신구) (C-168)
static func portal_links(scene: TerritoryScene) -> HBoxContainer:
	var links := HBoxContainer.new()
	links.name = "PortalLinks"
	links.alignment = BoxContainer.ALIGNMENT_END
	links.add_theme_constant_override("separation", 12)
	for entry: Array in [["PortalParty", "파티 바꾸기 ›", "영주 메뉴의 파티 창 (동료 넣기 · 빼기). 다시 갈림길을 누르면 이 창", func() -> void:
			ConfirmBox.close_any()
			scene.lord_menu.open("party")],
		["PortalChange", "출발 준비 ›", "출발 준비 화면으로 (출전 위치 · 칙령 · 스킬 · 장신구). [닫기]로 영지에 돌아옴", func() -> void:
			ConfirmBox.close_any()
			_portal_change(scene)]]:
		var link := Button.new()
		link.name = String(entry[0])
		link.text = String(entry[1])
		link.flat = true
		link.focus_mode = Control.FOCUS_NONE
		link.add_theme_font_size_override("font_size", 13)
		link.add_theme_color_override("font_color", CozyTheme.GRAPE)
		link.tooltip_text = String(entry[2])
		link.pressed.connect(entry[3] as Callable)
		links.add_child(link)
	return links


## 성의 포탈 1레벨 그림 (C-335): 부서짐 · 꺼짐 (고치는 중에도) · 켜짐
static func gate_art(t: TerritoryLogic, b: Dictionary) -> String:
	if bool(b.get("broken", false)):
		return "portal_broken"
	return "portal_lit" if t.gate_lit and int(b.days_left) == 0 else "portal"


static func _ask_repair_gate(scene: TerritoryScene) -> void:
	var t: TerritoryLogic = scene.terr
	var notes: Array[String] = ["성보다 오래된 돌문입니다. 아치에서 돌 몇 개가 빠졌습니다."]
	if t.gate.opening:
		notes.append("세바스: 「지붕부터 얹으시지요. 이 문은 수백 년을 기다렸습니다.」")
		ConfirmBox.ask("부서진 포탈", notes, Callable(), Callable(), {"no_only": true, "no_text": "닫기"})
		return
	notes.append("드는 것: %s · 건축공 한 명이 %d시간" % [TerritoryLogic.cost_text(t.rules.gate_repair_cost), ceili(t.rules.gate_repair_minutes * t.edict_build_mult() / 60.0)])
	notes.append("고친 뒤 밤에 마을의 포탈을 누르면 성과 이어집니다.")
	ConfirmBox.ask("부서진 포탈을 고치시겠습니까?", notes, func() -> void:
		t.repair_gate()
		scene.refresh(), Callable(), {"yes_text": "고친다", "no_text": "나중에", "extra": _short_cells(t, t.rules.gate_repair_cost), "after": [_gate_move_link(scene)]})


## 모자란 재료 칸 (누르면 공급처). 다 있으면 빈 배열
static func _short_cells(t: TerritoryLogic, cost: Dictionary) -> Array[Control]:
	var out: Array[Control] = []
	for key: String in cost:
		var have: int = maxi(t.available(key), 0)
		if have < int(cost[key]):
			var cell: Control = MaterialLink.cell(t, key, "%s %d / %d" % [Goods.title(key), have, int(cost[key])], have, int(cost[key]), 13, CozyTheme.LEAF, CozyTheme.ROSE)
			cell.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
			out.append(cell)
	return out


## 포탈 창 아래의 [옮기기] (C-335): 부서졌거나 꺼진 포탈은 건물 창이 없어서 여기서 옮김. 켜진 뒤엔 건물 창의 「이동」
static func _gate_move_link(scene: TerritoryScene) -> Button:
	var link := Button.new()
	link.name = "GateMove"
	link.text = "옮기기 ›"
	link.flat = true
	link.focus_mode = Control.FOCUS_NONE
	link.size_flags_horizontal = Control.SIZE_SHRINK_END
	link.add_theme_font_size_override("font_size", 13)
	link.add_theme_color_override("font_color", CozyTheme.GRAPE)
	link.tooltip_text = "포탈을 다른 자리로 옮김 (무료 · 바로)"
	link.pressed.connect(func() -> void:
		ConfirmBox.close_any()
		scene.start_move(int(scene.terr.gate_building().uid)))
	return link


## 포탈 건물 (C-171 · C-335, screens.md ⑱-2): 부서짐 · 고치는 중 · 꺼짐 = 작은 창, 켜졌으면 저녁엔 포탈 지도, 낮엔 「해 질 녘까지 기다렸다가…」, 못 나가는 때엔 까닭 글
static func show_portal_pick(scene: TerritoryScene) -> void:
	scene.hud.close_popup()
	var t: TerritoryLogic = scene.terr
	var b: Dictionary = t.gate_building()
	var shut: Dictionary = {"no_only": true, "no_text": "닫기"}
	if bool(b.get("broken", false)):
		_ask_repair_gate(scene)
		return
	if not t.gate_whole():
		ConfirmBox.ask("포탈을 고치는 중", ["재료를 기다립니다: " + TerritoryLogic.cost_text(b.get("cost", {})) if t.is_pending_site(b) else "남은 공사 %d분 (건축공 한 명)" % t.build_minutes_left(b)], Callable(), Callable(), shut.merged({"extra": _short_cells(t, b.get("cost", {})) if t.is_pending_site(b) else []}))
		return
	if not t.gate_lit:  # 고쳤지만 아직 안 이음
		ConfirmBox.ask("꺼진 포탈", ["성보다 오래된 돌문입니다. 지금은 꺼져 있습니다.", "밤에 마을의 포탈을 누르면 이 포탈과 이어집니다."], Callable(), Callable(), {"no_only": true, "no_text": "닫기", "after": [_gate_move_link(scene)]})
		return
	if scene.departure_shown() and not scene.the_run.defense.hunters_due():
		open_portal_map(scene)
		return
	if _ask_closed(scene):
		return
	if t.dusk_day != t.day:
		ConfirmBox.ask("아직 해가 떠 있습니다. 해 질 녘까지 기다렸다가 포탈로 나가시겠습니까?", ["이은 마을을 골라, 걷지 않고 거기서 밤을 시작합니다."],
			func() -> void: _gate_wait(scene), Callable(), {"yes_name": "GateWaitYes", "no_name": "GateWaitNo"})
		return
	var level: int = scene.the_run.portal_level()
	var notes: Array = ["해가 지고 갈림길에 횃불이 켜진 뒤 누르면, 이은 마을을 골라 거기서 밤을 시작합니다."]
	notes.append("밤에 이은 마을에서 포탈을 누르면 다른 이은 마을로 몇 번이든 건너갑니다 (0분 · 전투 없음)")
	ConfirmBox.ask(t.home_name({"id": "portal", "level": maxi(level, 1)}), notes, Callable(), Callable(), shut)


## 저녁에 켜진 성의 포탈 (C-335): 포탈 지도에서 마을을 고르면 갈림길을 걷지 않고 바로 거기서 밤 시작
## after_wait = 낮에 「예」로 기다려 저절로 뜬 지도: 닫으면 「출발을 준비할까요?」도 「아니오」처럼 30분 뒤에
static func open_portal_map(scene: TerritoryScene, after_wait: bool = false) -> void:
	if is_instance_valid(scene.day_map) or scene.leaving:
		return
	var run: RunState = scene.the_run
	var night: NightMapLogic = run.day_map()
	night.site = night.castle()  # 보기만 하는 지도라 자리만 성으로
	var targets: Dictionary = {}
	for id: String in night.home_targets():
		if id != night.site:
			var realm: String = night.site_realm(id)
			targets[id] = PackedStringArray([String(NightMapData.REALMS[realm].short) if realm != "" else "갈림길 마을", "걷지 않고 여기서 시작", "누르면 밤이 시작됨"])
	var layer := CanvasLayer.new()
	layer.layer = 30
	scene.add_child(layer)
	var dim := ColorRect.new()  # 지도 (1152×648 비율) 밖에 남는 곳
	dim.color = Color(0.03, 0.03, 0.05)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(dim)
	var window := PortalMapWindow.new()
	window.setup_portal(run, night, night.site, "어디서 밤을 시작할까요?", "보랏빛 마을을 누르십시오. 어두운 포탈은 아직 안 이은 마을입니다.", targets)
	window.closed.connect(func() -> void:
		layer.queue_free()
		scene.day_map = null
		if after_wait:
			scene.ask_day = scene.terr.day
			scene.ask_off = false
			scene.ask_at = int(scene.terr.minute) + scene.terr.rules.depart_ask_minutes
		scene.refresh())
	window.picked.connect(func(id: String) -> void: _leave_through(scene, id))
	scene.day_map = window
	layer.add_child(window)


## 낮의 포탈 「예」: 갈림길처럼 남은 낮을 빨리 감음 → 18:00 순서 → 포탈 지도가 저절로 (TerritoryScene.open_gate)
static func _gate_wait(scene: TerritoryScene) -> void:
	scene.portal_after_report = false
	scene.gate_map_after = true
	scene.add_event("포탈: 남은 낮을 빨리 감는다")
	scene.fast_to_dusk()


## 포탈로 나감: 갈림길로 나갈 때처럼 핑계는 한 번 물음
static func _leave_through(scene: TerritoryScene, id: String) -> void:
	if TerritoryScene.ask_depart_on and not DepartureFx.skip_all and LieUi.ask_alibi(scene, func() -> void: _leave_through(scene, id)):
		return
	scene.the_run.portal_pick = id
	if EveningFlow.play_first_night(scene):
		return
	scene.leaving = true
	UiSounds.cue("portal")
	EveningFlow.leave_by_gate(scene, false)


## 「예」: 저녁이면 바로 출발, 낮이면 남은 낮 빨리 감기 → 18:00 순서 (축제 질문이 걸리면 물어봄) → 출발
static func _portal_yes(scene: TerritoryScene) -> void:
	if scene.terr.dusk_day != scene.terr.day:
		scene.portal_after_report = true
		scene.gate_map_after = false
		scene.add_event("갈림길: 남은 낮을 빨리 감는다")
		scene.fast_to_dusk()
		return
	portal_go(scene)


## 「출발 준비 ›」 (C-168): 출발 준비 화면 (영지는 그대로, [닫기]로 돌아옴. 낮이면 먼저 18:00까지 빨리 감기)
static func _portal_change(scene: TerritoryScene) -> void:
	if scene.terr.dusk_day != scene.terr.day:
		scene.portal_after_report = false
		scene.gate_map_after = false
		scene.fast_to_dusk()
		if scene.day_done or scene.terr.dusk_day != scene.terr.day or scene.window_open():
			return  # 18:00 순서가 창을 띄웠거나 (축제 · 감찰) 영지를 떠났음 → 다시 갈림길을 누르면 됨
	GameStore.now.prep_from_territory = true
	GameStore.now.save_run()
	scene.get_tree().change_scene_to_file(GameStore.DUSK_SCENE)


## 갈림길 출발 → 자동 저장 → 밤 지도 (지역 · 파티는 출발 준비에서 마지막으로 정한 그대로)
static func portal_go(scene: TerritoryScene) -> void:
	if TerritoryScene.ask_depart_on and not DepartureFx.skip_all and LieUi.ask_alibi(scene, func() -> void: portal_go(scene)):  # 갈림길을 바로 눌러 나가도 핑계는 한 번
		return
	if EveningFlow.play_first_night(scene):
		return
	if scene.terr.map.crossroads.is_empty() or DepartureFx.skip_all or scene.the_run.departure_region(scene.the_run.next_night_day()).is_empty():
		EveningFlow.leave_by_gate(scene, false)
		return
	EveningFlow.play_departure(scene, (func() -> void: EveningFlow.leave_by_gate(scene, false)))
