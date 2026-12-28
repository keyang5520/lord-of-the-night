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
	var evening: bool = scene.terr.dusk_day == scene.terr.day
	var closed: String = ""
	if scene.the_run.is_quiet_day():  # 밤 사냥을 꺼 둔 날만 (C-037)
		closed = "꺼진 돌문입니다.|세바스: 밤 사냥 문은 아직 닫혀 있습니다."
	elif evening and scene.audit_stay():
		closed = "오늘 밤은 나갈 수 없습니다.|세바스: 손님방에 감찰관이 묵고 있습니다."
	elif evening and scene.terr.minute >= scene.terr.rules.gate_close_minute:
		closed = "곧 동이 틉니다. 오늘 밤은 늦었습니다."
	if closed != "":
		ConfirmBox.ask(closed.get_slice("|", 0), [closed.get_slice("|", 1)] if closed.contains("|") else [], Callable(), Callable(), {"no_only": true, "no_text": "닫기"})
		return
	var region: Dictionary = scene.the_run.departure_region(scene.the_run.next_night_day())
	var box: ConfirmBox = ConfirmBox.ask("사냥 맵으로 이동하시겠습니까?" if evening else "아직 해가 떠 있습니다. 해 질 녘까지 기다렸다가 사냥 맵으로 이동하시겠습니까?",
		[], func() -> void: _portal_yes(scene), Callable(), {"yes_name": "PortalYes", "extra": [portal_info(scene)], "after": [portal_links(scene)]})
	box.yes_button.disabled = region.is_empty()


## 「검은 숲 · 미라벨 + 브람 · 18:00 · 남은 밤 12시간」 한 줄 (갈림길 창 · 18:00 물음)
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


## 포탈 건물 (C-171, screens.md ⑱-2): 출전 위치는 갈림길에서만. 이 건물은 밤 도중 열린 거점끼리 건너가기 (한 밤 n번)
static func show_portal_pick(scene: TerritoryScene) -> void:
	scene.hud.close_popup()
	var level: int = scene.the_run.portal_level()
	var hops: int = (load("res://data/field/rules.tres") as FieldRules).portal_hops[clampi(level, 1, 3) - 1]
	var notes: Array = ["출전 위치는 갈림길의 「출발 준비」에서 고르십시오."]
	if hops > 0:
		notes.append("밤마다 건너가기 %d번: 밤 지도에서 열린 포탈 거점에 서면 [포탈로 건너간다]로 다른 열린 거점에 갑니다 (0분 · 전투 없음)" % hops)
	else:
		notes.append("밤에 거점끼리 건너가는 것은 승급한 뒤 2레벨부터입니다.")
	ConfirmBox.ask(scene.terr.home_name({"id": "portal", "level": maxi(level, 1)}), notes, Callable(), Callable(), {"no_only": true, "no_text": "닫기"})


## 「예」: 저녁이면 바로 출발, 낮이면 남은 낮 빨리 감기 → 18:00 순서 (축제 질문이 걸리면 물어봄) → 출발
static func _portal_yes(scene: TerritoryScene) -> void:
	if scene.terr.dusk_day != scene.terr.day:
		scene.portal_after_report = true
		scene.add_event("갈림길: 남은 낮을 빨리 감는다")
		scene.fast_to_dusk()
		return
	portal_go(scene)


## 「출발 준비 ›」 (C-168): 출발 준비 화면 (영지는 그대로, [닫기]로 돌아옴. 낮이면 먼저 18:00까지 빨리 감기)
static func _portal_change(scene: TerritoryScene) -> void:
	if scene.terr.dusk_day != scene.terr.day:
		scene.portal_after_report = false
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
	if scene.terr.map.crossroads.is_empty() or DepartureFx.skip_all or scene.the_run.departure_region(scene.the_run.next_night_day()).is_empty():
		EveningFlow.leave_by_gate(scene, false)
		return
	EveningFlow.play_departure(scene, (func() -> void: EveningFlow.leave_by_gate(scene, false)))
