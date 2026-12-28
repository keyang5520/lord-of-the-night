extends SceneTree
## 영지 화면에 실제 마우스 클릭을 넣어 보는 UI 테스트 (기본 창 1152×648).
## 실행: Godot_v4.7.2-stable_win64_console.exe --headless --path . --script res://tests/ui_territory_click.gd
## 주의: user://save.json을 새로 만들었다가 지운다.

var _failures: int = 0
## 옛 본 분지 → 256 지도 칸 (C-010)
var _o: Vector2i = Vector2i.ZERO


func _initialize() -> void:
	# 마우스를 가만히 두면 툴팁 창이 떠서 다음 클릭을 가로챌 수 있음 → 테스트에선 툴팁 끔
	ProjectSettings.set_setting("gui/timers/tooltip_delay_sec", 3600.0)
	# 멈추면(버튼을 못 찾는 등) 기다리지 말고 실패로 끝냄
	create_timer(120.0).timeout.connect(func() -> void:
		print("FAIL 시간 초과 (120초)")
		quit(2))
	_run.call_deferred()


func _check(cond: bool, label: String) -> void:
	print("  %s %s" % ["ok  " if cond else "FAIL", label])
	if not cond:
		_failures += 1


func _click(pos: Vector2, button: int = MOUSE_BUTTON_LEFT) -> void:
	var move := InputEventMouseMotion.new()  # 진짜 마우스처럼 먼저 올려 둠 (hover 상태)
	move.position = pos
	move.global_position = pos
	root.push_input(move)
	await process_frame
	for pressed in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = button
		e.pressed = pressed
		e.position = pos
		e.global_position = pos
		root.push_input(e)
		await process_frame


## 칸 좌표 → 화면 (지도 카메라 C-006, 쿼터뷰 C-007이어도 같은 함수)
## 본 분지(40×40, C-178) 칸 좌표 → 화면. 256 지도(C-010)에서는 본 분지가 legacy_offset 자리에 그대로 있어서 그만큼 더함.
## 칸이 2배가 되어 (C-178) 화면 밖이면 그 칸으로 카메라를 옮김 (가장자리 2칸 여유)
func _cell(grid: Control, cell: Vector2) -> Vector2:
	var at: Vector2 = grid.cell_to_screen(cell + Vector2(_o))
	var cs: float = grid.cell_size()
	if not Rect2(Vector2.ZERO, grid.size).grow(-cs * 2.0).has_point(at):
		grid.focus_cell(cell + Vector2(_o))
		at = grid.cell_to_screen(cell + Vector2(_o))
	return grid.global_position + at


func _wheel(pos: Vector2, button: int) -> void:
	for pressed in [true, false]:  # 진짜 휠처럼 누름 + 뗌 (안 떼면 Godot이 마우스를 지도에 묶어 둠)
		var e := InputEventMouseButton.new()
		e.button_index = button
		e.pressed = pressed
		e.position = pos
		e.global_position = pos
		root.push_input(e)
		await process_frame


func _drag(from: Vector2, to: Vector2, button: int) -> void:
	var press := InputEventMouseButton.new()
	press.button_index = button
	press.pressed = true
	press.position = from
	press.global_position = from
	root.push_input(press)
	await process_frame
	var move := InputEventMouseMotion.new()
	move.position = to
	move.global_position = to
	move.relative = to - from
	move.button_mask = MOUSE_BUTTON_MASK_RIGHT
	root.push_input(move)
	await process_frame
	var release := InputEventMouseButton.new()
	release.button_index = button
	release.pressed = false
	release.position = to
	release.global_position = to
	root.push_input(release)
	await process_frame


func _key(code: Key) -> void:
	for pressed in [true, false]:
		var e := InputEventKey.new()
		e.physical_keycode = code
		e.keycode = code
		e.pressed = pressed
		root.push_input(e)
		await process_frame
	if code == KEY_ESCAPE and root.find_child("PausePanel", true, false) != null:  # 닫을 것이 없던 Esc = 일시정지 메뉴 (C-207) → 바로 돌아감
		root.find_child("PauseResume", true, false).pressed.emit()
		await process_frame


func _rect(c: Control) -> Rect2:
	return Rect2(c.global_position, c.size)


func _run() -> void:
	DarkBattleLogic.kinds_override = PackedStringArray()  # 이 파일은 옛 규칙의 영지 화면 (옛 영주 카드 · ★4 · 5 모험가 · 내보내기 창)을 봄. 새 규칙은 test_dark_lord_skills · test_dark_companions (C-203 단계 3)
	NightMapLogic.abilities_override = true
	root.size = Vector2i(1152, 648)
	var gs: Node = root.get_node("GameState")
	var plan: RunPlan = load(gs.FIELD_PLAN)
	plan.territory_map = "res://data/territory/home_256.tres"  # 이 테스트는 옛 256 지도 좌표로 클릭 (벌목 · 채석 · 폐허 포함). 성벽 지도는 ui_portal · ui_gate · ui_guide가 봄 (2026-12-11)
	gs.start_new_run()
	change_scene_to_file(gs.run_scene())
	for i in 10:
		await process_frame
	var scene: Control = current_scene
	var grid: Control = scene._grid
	var bar: Control = scene._bar
	var hud: TerritoryHud = scene._hud
	# 접힘 기억(user://territory_ui.cfg)이 지난 실행에 따라 다르지 않게: 할 일·기록 펼침
	scene._set_pref("todo_open", true)
	scene._set_pref("log_open", true)

	scene._t.first_days = false  # 처음 3일 잠금(C-020)은 여기서 안 봄 — 성 메뉴 · 짓기 목록을 다 누름
	scene._t.unlocks.open_all()  # 열림 사슬 (C-148)도 다 연 채로
	scene._t.rules.battle_event_chance = 0.0  # 무작위 전투 사건(C-017)이 클릭 중간에 끼지 않게 (C-017 묶음은 직접 만듦)
	scene._t.plank = 10  # 오두막 판자 2 (C-021)
	scene._t.battle_plan = {}
	scene._refresh()
	await process_frame
	_o = scene._t.map.legacy_offset
	var cs: float = grid.cell_size()
	var tabs: TerritoryTabs = scene._tabs
	print("[영지 화면 클릭]  칸 %d픽셀" % cs)
	# 새 게임 오프닝 컷씬 (2026-12-08): 장면 + 자막, 클릭 = 다음, Esc = 건너뛰기
	var cut: OpeningCutscene = scene._cutscene
	_check(is_instance_valid(cut) and not scene._report_box.visible, "새 게임 → 오프닝 컷씬부터 (오프닝 창은 아직)")
	if is_instance_valid(cut):
		var cut_text: Label = cut.find_child("CutsceneText", true, false)
		var first: String = cut_text.text
		var m0: float = scene._minute
		await _click(Vector2(576, 300))
		_check(cut_text.visible_characters == -1 and cut_text.text == first and first != "", "글이 나오는 중 클릭 → 한 줄이 한 번에 다 보임 (%s)" % first)
		await _click(Vector2(576, 300))
		_check(cut_text.text != first and scene._minute == m0, "다시 클릭 → 다음 줄 (%s), 컷씬 동안 시계 멈춤" % cut_text.text)
		await _key(KEY_ESCAPE)
		await process_frame
	# 오프닝 끝 글 장면 「지하의 토빈」 (C-075): 데이터 6장 · 클릭으로 넘김 · 속마음 붉은 글 · 속삭임 · 건너뛰기 → 1일 06:00
	await process_frame
	var story: StoryScene = scene._cutscene as StoryScene
	_check(story != null and story.script_data.id == "tobin_cellar" and story.script_data.pages.size() == 6 and not is_instance_valid(scene._talk),
		"컷씬 다음 → 글 장면 「지하의 토빈」 6장 (세바스 대화창은 아직)")
	if story != null:
		var s_text: Label = story.find_child("StoryText", true, false)
		var s_name: Label = story.find_child("StoryName", true, false)
		var s_m0: float = scene._minute
		_check(s_name.text == "세바스" and s_text.text.begins_with("주인 없는 마을입니다"), "1장 세바스 (%s: %s)" % [s_name.text, s_text.text])
		await _click(Vector2(576, 300))
		_check(s_text.visible_characters == -1, "글이 찍히는 중 클릭 → 한 번에 다 보임")
		for i in 40:  # 3장 미라벨 속마음까지 넘김 (장이 바뀔 때 잠깐 어두워짐)
			if story.current_kind() == "thought":
				break
			story.advance()
			await create_timer(0.12).timeout
		var red: Color = s_text.get_theme_color("font_color")
		_check(story.current_kind() == "thought" and s_name.text.contains("(속마음)") and red.r > 0.8 and red.g < 0.5, "3장: 미라벨 속마음 = 붉은 글 · 이름 줄 「(속마음)」 (%s)" % s_name.text)
		for i in 40:
			if story.current_kind() == "whisper":
				break
			story.advance()
			await create_timer(0.12).timeout
		_check(story.current_kind() == "whisper" and s_name.text.contains("(속삭임)") and s_text.get_theme_font_size("font_size") < 18, "4장: 속삭임 = 작은 글 · 「(속삭임)」 (%s)" % s_text.text)
		_check(scene._minute == s_m0, "글 장면 동안 시계 멈춤")
		await _click((story.find_child("StorySkip", true, false) as Button).get_global_rect().get_center())
		await process_frame
		await process_frame
	var talk: SebasDialog = scene._talk
	_check(not is_instance_valid(scene._cutscene) and is_instance_valid(talk) and not scene._report_box.visible and scene._t.day == 1 and scene._t.minute == 0,
		"「건너뛰기」 → 바로 1일 06:00, 화면 아래 세바스 대화창 (2026-12-09 · C-075)")
	var minute: float = scene._minute
	await process_frame
	await process_frame
	_check(scene._minute == minute, "대화창이 떠 있는 동안 시계 멈춤")
	if is_instance_valid(talk):
		var say: Label = talk.find_child("SebasText", true, false)
		var line0: String = say.text
		await _click(Vector2(576, 300))  # 글이 나오는 중 → 끝까지
		await _click(Vector2(576, 300))  # 다음 말
		_check(say.text != line0 and say.text == scene.SEBAS_OPENING[1], "클릭 → 다음 말 (%s)" % say.text)
		talk.skip_to_end()
		var choices: Control = talk.find_child("SebasChoices", true, false)
		_check(choices.visible and talk.find_child("GuideYes", true, false) != null and not talk.find_child("SebasNext", true, false).visible, "마지막 말: [안내 받기] [혼자 하기], ▶ 없음")
		await _click(Vector2(576, 300))
		_check(is_instance_valid(scene._talk), "마지막 말에선 아무 데나 눌러도 안 넘어감 (버튼으로만)")
		scene._talk.get_parent().queue_free()
		scene._talk = null
		await process_frame
	scene._t.gate.arrive_wanderers()  # C-076: 1일 떠돌이는 불러야 옴
	scene._t.gate.accept_wanderers()  # 1일 떠돌이 3명 (카드 뒤집기는 ui_gate_click)
	scene._refresh()

	# 배치 (screens.md ⑧-1): 네 구석이 화면 안, 서로 안 겹침
	print("[HUD 배치 1152×648]")
	var top_row: Control = hud.res_strip.get_parent().get_parent()
	_check(not bar.is_visible_in_tree() and not hud.crest.visible and not tabs.panel.visible, "아래 도구 바 · 영주 집 문장 없음, 탭 패널은 닫혀 있음 (C-028)")
	_check(_rect(top_row).end.x <= 1152 and _rect(hud.people_cell).end.x <= _rect(hud._day_label).position.x, "위 줄(자원 · 사람 칸 · 시간)이 화면 안, 안 겹침")
	_check(tabs.tab_buttons.build.visible and tabs.tab_buttons.size() == 1 and scene.find_child("Tab_companions", true, false) == null, "탭: 건설 (아래)뿐, 왼쪽 위 동료 탭 없음 (C-092)")
	var todo_r: Rect2 = _rect(scene._todo_panel)
	_check(scene._todo_panel.is_visible_in_tree() and todo_r.end.x >= 1100.0 and todo_r.position.y >= _rect(hud._day_label).end.y and scene._todo_box.visible,
		"할 일은 오른쪽 위 시계 아래, 늘 펼쳐 있음 (%s)" % todo_r)
	await _key(KEY_4)
	_check(not scene._todo_box.visible, "4 → 할 일 접힘")
	await _press(scene._todo_toggle)
	_check(scene._todo_box.visible, "할 일 제목 누름 → 다시 펼침")
	await _press(scene.find_child("MenuButton", true, false))
	_check(root.find_child("PausePanel", true, false) != null and paused and root.find_child("PauseSave", true, false) != null and root.find_child("DirectiveButton", true, false) != null, "≡ → 일시정지 메뉴 (C-207)")
	root.find_child("MenuLog", true, false).pressed.emit()
	await process_frame
	_check(root.find_child("PausePanel", true, false) == null and not paused and hud.popup.visible, "메뉴의 「사건 기록」 → 기록 창 · 게임 다시 흐름")
	await _test_log_spot(scene)
	hud.close_popup()
	_check(_rect(grid).size == Vector2(1152, 648), "지도가 창 전체 (C-006)")
	_check(not scene._select_panel.visible, "아무것도 안 고르면 오른쪽 선택 창 없음")
	var castle_px: Vector2 = grid.cell_to_screen(scene._t.castle_center())
	var lord_px: Vector2 = grid.cell_to_screen(scene._lord_draw)
	_check(scene._t.map.size() == Vector2i(256, 256) and grid.cell_size() == 32.0 and lord_px.distance_to(grid.size / 2.0) < 2.0 and castle_px.distance_to(grid.size / 2.0) < 200.0,
		"처음엔 256 지도, 3배 (C-073), 갈림길 영주가 가운데 (C-017: 칸 %d, 영주 %s)" % [grid.cell_size(), lord_px])
	# C-091: 영지 미니맵 · 큰 지도(M) 없음
	var ui_count: int = scene._ui_root.get_child_count()
	var origin_was: Vector2 = grid.origin
	await _key(KEY_M)
	_check(scene._ui_root.find_child("Minimap*", true, false) == null and scene._ui_root.get_child_count() == ui_count and grid.origin == origin_was and not hud.popup.visible,
		"미니맵 없음 · M을 눌러도 아무 일 없음 (C-091)")
	grid.set_origin(grid.origin + Vector2(300, 200))
	await _key(KEY_HOME)
	_check(grid.cell_to_screen(scene._lord_draw).distance_to(grid.size / 2.0) < 2.0, "Home → 영주 · 영주 집 쪽으로 (C-091 그대로)")
	_view16(grid)  # 아래 테스트는 옛 분지 20×20이 가운데에 다 보이는 16픽셀로
	var step_x: Vector2 = grid.cell_to_screen(Vector2(1, 0)) - grid.cell_to_screen(Vector2.ZERO)
	var step_y: Vector2 = grid.cell_to_screen(Vector2(0, 1)) - grid.cell_to_screen(Vector2.ZERO)
	_check(step_x == Vector2(grid.cell_size(), 0) and step_y == Vector2(0, grid.cell_size()), "네모 칸 (C-008): 오른쪽 칸 = 가로로만, 아래 칸 = 세로로만 한 칸")
	_check(_rect(hud._state_cells.satiety.panel).end.x <= _rect(hud._day_label).position.x, "② 자원 | ③ 시간 순서")
	await _press(tabs.tab_buttons.build)
	var dock_r: Rect2 = _rect(tabs.dock_panel)
	var card_r: Rect2 = _rect(tabs.build_panel)
	_check(tabs.active == "build" and tabs.build_panel.visible and not tabs.panel.visible and card_r.end.y <= dock_r.position.y and dock_r.end.y <= 648
		and absf(dock_r.get_center().x - 576.0) < 2.0, "아래 가운데 「건설」 → 아이콘 줄 위에 카드 창 (카드 %s, 줄 %s)" % [card_r, dock_r])
	_check(hud._tool_buttons.demolish.icon != null and hud._tool_buttons.demolish.text == "철거" and tabs.dock_panel.is_ancestor_of(hud._tool_buttons.demolish) and not hud._tool_buttons.has("fell"), "철거 · 도로는 아래 바 도구 묶음, 벌목 · 채석 · 채집 구역 없음 (C-059 · C-180)")
	_check(not hud._tool_buttons.has("select") and tabs.dock_panel.find_child("ToolButton_select", true, false) == null and not tabs.chip_buttons.has("defense"), "선택 버튼 · 방어 칩 없음 (C-180)")
	_check(tabs.dock_panel.find_child("DockGroup_2", true, false).is_ancestor_of(hud._tool_buttons.road) and tabs.dock_panel.find_child("DockGroup_0", true, false).is_ancestor_of(hud._tool_buttons.demolish), "도로는 「마을」 묶음, 철거는 「도구」 묶음 (C-198)")
	var dock_names: Array[String] = []
	for b: Button in [hud._tool_buttons.road, hud._tool_buttons.demolish]:
		dock_names.append(b.text)
	for chip_id: String in ["house", "food", "material", "village", "hunt", "welfare", "decor", "blueprint", "monument"]:
		dock_names.append((tabs.chip_buttons[chip_id] as Button).text)
	_check(dock_names == ["도로", "철거", "집", "먹거리", "재료", "마을", "모험", "복지", "장식", "설계도", "기념물"] and tabs.chip_buttons.values().all(func(b: Button) -> bool: return b.icon != null),
		"아래 바: 도구 2 + 건설 칩 그림 버튼 9개 (C-180, %s)" % [dock_names])
	var urgent_r: Rect2 = _rect(tabs.urgent)
	_check(not tabs.urgent.visible or urgent_r.end.y <= card_r.position.y, "급한 일 한 줄은 카드 창 위 (%s)" % urgent_r)
	_check(card_r.size.y < 648.0 * 0.30, "카드 창 높이 = 카드 한 줄 (화면 30%%보다 얇음, C-080, %.0f)" % card_r.size.y)
	var flow: Node = tabs.build_panel.find_child("BuildCards", true, false)
	var cards_scroll: ScrollContainer = tabs.build_panel.find_child("BuildCardsScroll", true, false)
	_check(flow is HBoxContainer and cards_scroll.horizontal_scroll_mode == ScrollContainer.SCROLL_MODE_AUTO and cards_scroll.vertical_scroll_mode == ScrollContainer.SCROLL_MODE_DISABLED, "카드는 한 줄 · 가로 스크롤 (세로 꺼짐, C-080)")
	# 가장 카드가 많은 칩에서 휠 아래 → 옆으로 (지도 확대는 그대로)
	var most: String = ""
	var most_n: int = -1
	for chip_id: String in tabs.chip_buttons:
		await _press(tabs.chip_buttons[chip_id])
		if flow.get_child_count() > most_n:
			most_n = flow.get_child_count()
			most = chip_id
	if not (tabs.active == "build" and tabs.chip == most):  # 같은 칩을 다시 누르면 닫힘 (C-180)
		await _press(tabs.chip_buttons[most])
	await process_frame
	var zoom_before: float = scene._grid.zoom_px
	var over_x: bool = (flow as Control).size.x > cards_scroll.size.x
	await _click(_rect(cards_scroll).get_center(), MOUSE_BUTTON_WHEEL_DOWN)
	_check(not over_x or cards_scroll.scroll_horizontal > 0, "휠 아래 → 옆으로 넘김 (%s 칩 카드 %d장, %d)" % [most, most_n, cards_scroll.scroll_horizontal])
	_check(scene._grid.zoom_px == zoom_before, "카드 창 위 휠은 지도 확대/축소로 안 샘")
	_check(flow.get_child(0).size.y >= TerritoryTabs.CARD_SIZE.y and flow.get_child(0).size.y <= cards_scroll.size.y, "카드가 창 높이 안에 다 보임 (세로로 잘리지 않음)")
	# C-304: 열린 카드 왼쪽 · 잠긴 카드 오른쪽, 무리 안은 CHIPS 순서
	var locks: BuildUnlocks = scene._t.unlocks
	var opened_before: Dictionary = locks.opened.duplicate()
	var shown := func() -> Array:
		return flow.get_children().map(func(c: Node) -> String: return String(c.name).trim_prefix("BuildItem_"))
	var is_locked := func(id: String) -> bool:
		return TerritoryLogic.building_data(id).unlock_stage > scene._t.stage or scene._t.build_lock(id) != ""
	var tidy := func(order: Array) -> bool:
		var ids: Array = shown.call()
		var want: Array = order.filter(func(id: String) -> bool: return ids.has(id) and not is_locked.call(id)) + order.filter(func(id: String) -> bool: return ids.has(id) and is_locked.call(id))
		return ids == want
	var bad: Array = []
	for entry: Array in TerritoryTabs.CHIPS:
		tabs.chip = entry[0]
		tabs.refresh()
		if not tidy.call(entry[2]):
			bad.append("%s %s" % [entry[0], shown.call()])
	_check(bad.is_empty(), "칩 9개: 열린 카드가 모두 왼쪽 · 무리 안은 정한 순서 (%s)" % [bad])
	for id: String in ["canteen", "farm", "mill"]:
		locks.opened[id] = true
	locks.opened.erase("forager_hut")
	var study_before: String = scene._t.research.current
	scene._t.research.current = "forage"  # 연구 중이면 「다음 고리」라 회색 칸으로 보임
	tabs.chip = "food"
	tabs.refresh()
	var food: Array = shown.call()
	_check(food.has("forager_hut") and food.find("mill") < food.find("forager_hut") and food.slice(0, 2) == ["canteen", "farm"], "채집꾼 오두막이 잠기면 방앗간 뒤로 (%s)" % [food])
	locks.opened["forager_hut"] = true
	tabs.refresh()
	food = shown.call()
	_check(food.find("farm") < food.find("forager_hut") and food.find("forager_hut") < food.find("mill"), "다시 열리면 농장과 방앗간 사이로 (%s)" % [food])
	locks.opened = opened_before
	scene._t.research.current = study_before
	tabs.chip = most
	tabs.refresh()
	await process_frame
	await _press(tabs.chip_buttons.house)
	_check(cards_scroll.scroll_horizontal == 0, "칩을 바꾸면 맨 왼쪽부터")
	await _press(tabs.chip_buttons.welfare)
	var clinic_card: Button = tabs.build_panel.find_child("BuildItem_herb_hut", true, false)
	_check(clinic_card != null and _find_button(tabs.build_panel, "약초방") == null, "복지 칩에 「치료소」 카드 (약초방 없음)")
	await _press(tabs.chip_buttons.house)
	await _press(tabs.tab_buttons.build)
	_check(tabs.active == "" and not tabs.build_panel.visible and tabs.dock_panel.visible, "같은 칩 다시 → 카드 창 닫힘 (아래 바는 그대로, C-180)")
	_check(not tabs.tab_buttons.has("people") and not tabs.tab_buttons.has("food") and not tabs.tab_buttons.has("lord"), "영지민 · 먹거리 · 영주 집 탭 없음 (2026-12-08)")
	await _key(KEY_2)
	_check(scene._side_view == "residents" and scene._manager.visible and not scene._select_panel.visible, "2 → 가운데 영지민 관리창 (C-107)")
	await _key(KEY_ESCAPE)
	_check(scene._side_view == "" and not scene._manager.visible, "Esc → 관리창 닫힘")
	# 「지금 가장 급한 일」 한 줄 (아래 가운데): 누르면 관련 탭이 열림
	scene._refresh()
	await process_frame
	var items: Array[Dictionary] = tabs.urgent_items()
	_check(not items.is_empty() and tabs.urgent.visible and tabs.urgent.text.contains(String(items[0].text)) and _rect(tabs.urgent).end.y <= 648,
		"가장 급한 일 한 줄: %s" % tabs.urgent.text)
	await _press(tabs.urgent)
	_check(String(items[0].tab) in ["", "residents", "canteen", "todo"] or tabs.active == String(items[0].tab), "급한 일 클릭 → %s" % items[0].tab)
	await _key(KEY_ESCAPE)
	await _key(KEY_ESCAPE)
	tabs.toggle("")
	scene._open_view("")
	await _test_dock_stack(scene)
	await _test_dock_one_tool(scene)

	# 낮 시계: 1배로 흐름 → Space 일시정지 → F 2배
	print("[낮 시계]")
	minute = scene._minute
	for i in 5:
		await process_frame
	_check(scene._minute > minute, "시계가 흐름 (%.2f → %.2f)" % [minute, scene._minute])
	await _key(KEY_SPACE)
	_check(scene._speed == 0, "Space → 일시정지")
	minute = scene._minute
	await process_frame
	await process_frame
	_check(scene._minute == minute, "일시정지 중 시계 멈춤")
	await _key(KEY_F)
	_check(scene._speed == 2, "F → 2배")
	await _key(KEY_F)
	_check(scene._speed == 3, "F → 3배")
	await _key(KEY_F)
	_check(scene._speed == 1, "F → 다시 1배")
	await _click(_rect(hud._speed_buttons[3]).get_center())
	_check(scene._speed == 3 and hud._speed_buttons[3].button_pressed, "3배 버튼 클릭 → 3배")
	# 영주 집 그림: 1단계 큰 집 → 2단계부터 성
	var stage_was: int = scene._t.stage
	_check(scene._grid.lord_house_art(scene._t) == "manor" and PixelArt.td_building("manor") != null, "1단계 영주 집 = 큰 집 그림")
	scene._t.stage = 2
	_check(scene._grid.lord_house_art(scene._t) == "castle", "2단계 (승급) → 성 그림")
	scene._t.stage = stage_was
	# 근무 시간 − + (C-039): 오늘부터 바로, 글 「근무 06:00 ~ 21:00」 + 「남은 h:mm」 (C-116)
	var hours_was: int = scene._t.work_hours
	var less: Button = hud._hours_less
	await _click(_rect(less).get_center())
	hud.tick(0.0)
	_check(scene._t.work_hours == hours_was - 1 and hud._hours_label.text.begins_with("근무 06:00 ~ %02d:00" % ((5 + hours_was) % 24)) and hud._hours_label.text.contains("남은 "),
		"− 클릭 → 근무 %d시간 (%s)" % [hours_was - 1, hud._hours_label.text])
	await _click(_rect(hud._hours_more).get_center())
	hud.tick(0.0)
	_check(scene._t.work_hours == hours_was and scene.bed_minute() == 360 + hours_was * 60, "+ 클릭 → 다시 %d시간, 잠드는 시각도 따라감" % hours_was)
	_check(hud._dial.size.x >= 56 and hud._speed_buttons.size() == 4, "24시간 시계 · 속도 버튼 4개")
	# 하늘빛: 한낮 = 그대로, 18:00 노을, 21:00 밤 (푸르게 어두움). 지도 층에만 (UI는 그대로)
	var noon: Color = scene.sky_color(720)
	var sunset: Color = scene.sky_color(1080)
	var night: Color = scene.sky_color(1260)
	_check(noon == Color.WHITE and sunset.r > sunset.b and night.v < 0.6 and night.b > night.r, "하늘빛: 한낮 흰빛 · 노을 붉은빛 · 밤 푸르고 어두움")
	scene._update_daylight(10.0)
	_check(scene._grid.modulate.is_equal_approx(scene.sky_color(scene._minute)) and scene._ui_root.modulate == Color.WHITE, "지도 층만 지금 시각 빛 (UI 층은 그대로)")
	await _click(_rect(hud._speed_buttons[0]).get_center())
	_check(scene._speed == 0, "⏸ 버튼 클릭 → 일시정지")

	# 자원 바 사람 칸 → 오른쪽 영지민 명단 (맨 위 아이콘 한 줄 · 사람마다 한 줄)
	print("[영지민 칸 · 명단]")
	await _click(_rect(hud.people_cell).get_center())
	await process_frame
	var manager: ResidentManager = scene._manager
	_check(scene._side_view == "residents" and manager.visible and (hud.people_cell.get_meta("value") as Label).text == str(scene._t.book.people.size() + scene._t.hunters.size())
		and manager.find_child("HeaderChip_homeless", true, false) != null and manager.find_child("ResidentSort", true, false) == null and manager.find_child("SortHead_skill", true, false) != null,
		"자원 바 사람 칸 (%s명) 클릭 → 관리창, 요약 칩 + 머리줄 정렬 (정렬 고르기 상자 없음)" % (hud.people_cell.get_meta("value") as Label).text)
	scene._resident_filter = ""
	scene._refresh()
	await process_frame
	var rows: Array = manager._rows.get_children().filter(func(c: Node) -> bool: return c.name.begins_with("ResidentRow_"))
	_check(rows.size() == scene._t.book.people.size() and rows.all(func(r: Button) -> bool: return r.text == "" and r.tooltip_text.contains("기분")), "사람마다 한 줄 (숫자는 툴팁)")
	await _test_people_count(scene)
	await _test_resident_manager(scene)
	await _bond_ui(scene)
	await _rank_ui(scene)
	await _click(_rect(manager.find_child("HeaderChip_homeless", true, false)).get_center())
	await process_frame
	_check(scene._side_view == "residents" and scene._resident_filter == "homeless" and (manager.find_child("Filter_homeless", true, false) as Button).button_pressed, "노숙 칩 클릭 → 노숙인 사람만 (거르기 버튼 「노숙」 켜짐)")
	await _key(KEY_ESCAPE)
	_check(not manager.visible and not scene._select_panel.visible and scene._side_view == "", "Esc → 관리창 닫힘")
	_check(hud._state_cells.has("suspicion") and hud._state_cells.has("fatigue") and hud._state_cells.has("satiety") and hud._state_cells.fatigue.value.text.is_valid_int()
		and hud._state_cells.fatigue.panel.tooltip_text == "피로 %s / 100" % hud._state_cells.fatigue.value.text, "자원 바 옆 의심 · 피로 · 포만 3칸 (아이콘 + 숫자, 툴팁 「피로 n / 100」)")
	scene._open_view("")
	await _click(_rect(hud._state_cells.fatigue.panel).get_center())
	await process_frame
	_check(scene._side_view != "residents", "피로 칸은 보기 전용 (눌러도 목록이 안 열림, 2026-12-08)")
	scene._t.book.set_job(scene._t.book.people[0], "")
	scene._open_residents("")
	scene._refresh()
	await process_frame
	var idle_row: Node = manager.find_child("ResidentRow_%d" % int(scene._t.book.people[0].id), true, false)
	_check(idle_row != null and idle_row.find_child("RestIcon", true, false) != null, "노는 영지민 줄 상태 칸에 ⏸ 아이콘")
	var free_chip: Control = manager.find_child("HeaderChip_free", true, false)
	if free_chip != null:
		await _click(_rect(free_chip).get_center())
		await process_frame
		_check(scene._side_view == "residents" and scene._resident_filter == "free", "노는 영지민 칸 클릭 → 노는 영지민만")
		await _key(KEY_ESCAPE)
	scene._refresh()
	await _test_seat_picker(scene)
	await _test_stock_groups(scene)
	# 카메라 (C-006 5장): 휠 확대 → 마우스 아래 칸 그대로, 오른쪽 드래그 이동, Home 전체
	print("[카메라]")
	var fit: float = grid.cell_size()
	var at: Vector2 = _cell(grid, Vector2(24.5, 24.5))
	await _wheel(at, MOUSE_BUTTON_WHEEL_UP)
	_check(grid.cell_size() > fit and grid.screen_to_cell(at - grid.global_position) == _o + Vector2i(24, 24), "휠 위 → 확대 (%d → %d픽셀), 마우스 아래 칸 그대로" % [fit, grid.cell_size()])
	_check(int(grid.cell_size()) % 16 == 0, "확대는 16픽셀 정수 배율 (%d)" % grid.cell_size())
	var before: Vector2 = grid.origin
	await _drag(at, at + Vector2(60, 30), MOUSE_BUTTON_RIGHT)
	_check(grid.origin.distance_to(before + Vector2(60, 30)) < 1.0 and scene._mode == 0, "오른쪽 드래그 → 지도 이동 (오른쪽 클릭으로 안 침)")
	await _key(KEY_HOME)
	_check(grid.cell_size() == 32.0 and grid.cell_to_screen(scene._lord_draw).distance_to(grid.size / 2.0) < 2.0 and not scene._look_free, "Home → 갈림길 가운데 2배로 (C-019 · C-073)")
	var cam_before: Vector2 = grid.origin
	Input.action_press("camera_down")
	await process_frame
	await process_frame
	Input.action_release("camera_down")
	_check(grid.origin.y < cam_before.y, "S(camera_down) → 카메라가 아래로 (C-019: 영주 걷기 대신)")
	_view16(grid)
	# ② 자원 바 묶음 칸 (C-079): 피 · 금화 · 나무류 · 돌류 · 금속류 · 식량, 누른 묶음만 그 칸 아래로 (자세한 건 _test_stock_groups)
	_check(hud._cells.keys() == ["blood", "gold", "wood", "stone", "metal", "food", "magic"], "자원 바: 묶음 칸 7개 (C-112 마법) (%s)" % [hud._cells.keys()])
	await _click(_rect(hud._cells.wood.panel).get_center())
	await process_frame
	_check(hud._drops.has("wood") and not hud.popup.visible, "나무류 칸 클릭 → 나무류 목록")
	await _click(_rect(hud._cells.wood.panel).get_center())
	await process_frame
	_check(not hud.drops_open(), "다시 클릭 → 접힘")
	# 넘침 (C-059 1장): 상한을 넘게 한꺼번에 들어오면 시계가 멈추고 「넘친 물건」 창, 버려서 맞춰야 「확인」
	print("[넘침 창]")
	var wood_cap: int = scene._t.logistics.capacity("wood")
	scene._t.logistics.add("wood", wood_cap - scene._t.wood + 7)
	await process_frame
	var over_minute: float = scene._minute
	await process_frame
	var ok_button: Button = scene._portal_box.find_child("OverflowOk", true, false)
	_check(scene._modal_kind == "overflow" and scene._portal_box.visible and ok_button != null and ok_button.disabled and scene._minute == over_minute,
		"상한 +7 → 「넘친 물건」 창 · 시계 멈춤 · 확인 잠김")
	await _key(KEY_ESCAPE)
	_check(scene._portal_box.visible, "Esc로는 안 닫힘")
	await _press(scene._portal_box.find_child("Overflow_wood", true, false).find_child("Discard", true, false))
	_check(ConfirmBox.is_open() and scene._t.wood > wood_cap and (ConfirmBox.current.find_child("ConfirmQuestion", true, false) as Label).text.contains("나무 7을 버리시겠습니까"), "「버리기」 → 확인 창 (C-071)")
	await _press(ConfirmBox.current.find_child("ConfirmYes", true, false))
	ok_button = scene._portal_box.find_child("OverflowOk", true, false)
	_check(scene._t.wood == wood_cap and ok_button != null and not ok_button.disabled, "「버리기」 (넘친 7) → 상한 안, 확인 켜짐")
	await _press(ok_button)
	_check(not scene._portal_box.visible and not scene._t.logistics.overflowing(), "확인 → 창 닫힘, 시계 다시 흐름")
	# 아래 테스트는 자원을 넉넉히 넣으므로 상한을 크게 (넘침 창이 안 뜨게)
	scene._t.rules = scene._t.rules.duplicate()
	for res: String in Logistics.STORED:
		scene._t.rules.cellar_storage[res] = 99999
	scene._refresh()
	_check(hud._cells.wood.panel.tooltip_text.begins_with("나무류 %d" % scene._t.logistics.group_total("wood")) and hud._cells.gold.panel.tooltip_text == "금화 %d\n누르면 금고 창" % scene._t.gold,
		"툴팁: 묶음 합계 · 금화는 숫자와 금고 창 (%s · %s)" % [hud._cells.wood.panel.tooltip_text, hud._cells.gold.panel.tooltip_text])
	_check(hud._cells.food.panel.tooltip_text.begins_with("식량 %d — 바로 먹을 수 있는 것\n" % scene._t.edible()) and hud._cells.food.panel.tooltip_text.contains("세바스의 빵") and hud._cells.food.panel.tooltip_text.contains("하루에 먹는 양"),
		"식량 툴팁: 합계 + 어디에 있는지 + 하루에 먹는 양 (C-067) (%s)" % hud._cells.food.panel.tooltip_text.replace("\n", " / "))
	# Tab 저장소 현황 (C-042): 누르는 동안 / ≡ 설정에서 토글
	await _key(KEY_TAB)
	_check(not scene.storage_overlay_on(), "Tab을 떼면 오버레이 꺼짐 (누르는 동안만)")
	Input.action_press("storage_overlay")
	scene._grid.queue_redraw()
	await process_frame
	_check(scene.storage_overlay_on(), "Tab을 누르는 동안 저장소 현황 오버레이")
	Input.action_release("storage_overlay")
	scene._set_pref("storage_toggle", true)
	await _key(KEY_TAB)
	await process_frame
	_check(scene.storage_overlay_on(), "토글 설정: Tab 한 번 → 켜짐")
	await _key(KEY_TAB)
	_check(not scene.storage_overlay_on(), "토글 설정: Tab 다시 → 꺼짐")
	scene._set_pref("storage_toggle", false)
	await _click(_cell(grid, Vector2(18.5, 18.5)))
	_check(scene._castle_selected and _find_button(scene._side, "서재") == null and _find_button(scene._side, "보관함") == null and _find_button(scene._side, "영주 각성") == null
		and scene._side.find_child("GazeLabel", true, false) == null and scene._side.find_child("BuildingStatus", true, false) != null and scene._side.find_child("StageBox", true, false) != null and scene._side.find_child("StageOpens", true, false) != null
		and scene._select_foot.find_child("StageUpButton", true, false) != null and (scene._side.find_child("CellarButton", true, false) != null) == scene._t.research.open
		and _find_button(scene._side, "영지민 목록") == null and _find_button(scene._side, "장터") == null and not _has_text(scene._side, "아직 없는 것"),
		"영주 집 클릭 → 건물 창 모양 (상태 · 지하실 · 영지 단계 · 아래 승급 의식), 서재 · 눈빛 · 보관함 · 각성 없음 (C-183)")
	# C-105 · C-183: 안 읽은 새 쪽 = ≡ 메뉴 「서재 ●」, 서재를 열면 ●가 사라짐
	scene._t.life.unread = true
	scene._tabs.open("library")
	await process_frame
	_check(not scene._t.life.unread, "서재를 열면 안 읽음 표시가 사라짐")
	# C-161 의심 10구간: 서재 구간 줄 · 늑대 거래 · 수배서 조각 · 게이지 눈금 · 툴팁
	var sus_was: int = scene._t.suspicion
	scene._t.suspicion = 65
	scene._t.blood = maxi(scene._t.blood, 100)
	scene._t.secret.bounty_scraps = 3
	scene._t.secret.wolf_offered = true  # 늑대 거래 첫 제안을 받음 (C-162)
	scene._tabs.refresh()
	scene._refresh()
	await process_frame
	var wolf: Button = scene.find_child("WolfTrade_ally", true, false)
	_check(scene.find_child("BandLine", true, false) != null and wolf != null and not wolf.disabled and scene.find_child("BurnScraps", true, false) != null, "서재: 구간 줄 · 늑대 거래 (65) · 수배서 조각 태우기")
	if wolf != null:
		await _press(wolf)
		await process_frame
	_check(scene._t.secret.wolf_tonight() == "ally", "늑대 거래 [지원] 클릭 → 오늘 밤 늑대 지원")
	var burn: Button = scene.find_child("BurnScraps", true, false)
	if burn != null:
		await _press(burn)
		await process_frame
	_check(scene._t.secret.bounty_scraps == 0 and scene._t.suspicion == 50, "조각 3개 태우기 → 의심 −15 (%d)" % scene._t.suspicion)
	var chip: Control = scene.find_child("SuspicionChip", true, false)
	_check(chip != null and chip.find_child("SuspicionTicks", true, false) != null and chip.tooltip_text.contains("구간 50~59"), "의심 칸: 눈금 10 · 툴팁 「구간 50~59」")
	# C-162 수도원 밀정: 서재에서 지목
	var be: BandEvents = scene._t.band_events
	var spy_guy: Dictionary = scene._t.book.people[-1]
	be.spy = {"person": int(spy_guy.id), "from": scene._t.day, "guessed": -1}
	scene._tabs.refresh()
	scene._refresh()
	await process_frame
	var spy_pick: OptionButton = scene.find_child("SpyPick", true, false)
	var spy_go: Button = scene.find_child("SpyAccuse", true, false)
	_check(spy_pick != null and spy_go != null and not spy_go.disabled, "서재: 수도원 밀정 지목 (후보 · 버튼)")
	if spy_pick != null and spy_go != null:
		for i in spy_pick.item_count:
			if spy_pick.get_item_text(i).begins_with(String(spy_guy.name)):
				spy_pick.select(i)
		await _press(spy_go)
		await process_frame
	_check(be.spy.is_empty() and scene._t.book.by_id(int(spy_guy.id)).is_empty(), "밀정을 맞힘 → 그 사람 떠남")
	# C-162 구간 사건 창: 아이의 질문 [사탕을 준다]
	scene._t.suspicion = 15
	scene._t.gold = maxi(scene._t.gold, 20)
	be._start("child_question", {})
	be.event.minute = 0
	var band_due: Dictionary = be.due()
	scene._first_ui.show_band_event(band_due)
	await process_frame
	var candy: Button = scene.find_child("Band_candy", true, false)
	_check(candy != null and candy.text.contains("금화 -5"), "구간 사건 창: 버튼에 효과 (%s)" % (candy.text if candy != null else "없음"))
	var gold_was: int = scene._t.gold
	if candy != null:
		await _press(candy)
		await process_frame
	_check(scene._t.gold == gold_was - 5 and be.due().is_empty(), "[사탕을 준다] 클릭 → 금화 −5 · 창 닫힘")
	scene._t.suspicion = sus_was
	scene._tabs.toggle("")  # 서재 창 닫기 (영주 집 창은 그대로)
	scene._refresh()
	await process_frame
	_check(scene._castle_selected and scene._select_foot.find_child("StageUpButton", true, false) != null, "서재를 닫으면 영주 집 창 그대로")
	# 영주 각성은 영주 상태창에서만 (C-183, 로직은 test_territory_logic)
	var castle_text: String = _texts_of(scene._side)
	_check(castle_text.contains("해 질 녘 식사") and castle_text.contains("피 상한"), "영주 집 창: 해 질 녘 식사 · 피 상한 (C-243: 툴팁 대신)")
	scene._refresh()
	await process_frame
	# C-154: 지하 감옥은 지하실 지도에서 (영주 집 창 [지하실] → 감옥 클릭 → 오른쪽 감옥 창 · 외곽선)
	scene._t.research.open_cellar(scene._t)
	scene._refresh()
	await process_frame
	await _press(scene._side.find_child("CellarButton", true, false))  # 지하실 상자 [내려가기] (C-183)
	await process_frame
	_check(scene._in_cellar and scene._cellar.visible and not scene._grid.visible and not scene._tabs.dock_panel.visible, "영주 집 창 [지하실] → 지하실 지도 (짓기 버튼 숨김)")
	await _click(scene._cellar.cell_to_screen(Vector2(2.5, 7.0)))
	_check(scene._side_view == "prison" and scene._cellar.selected == "jail", "지하실 감옥 클릭 → 오른쪽 감옥 창 · 노란 외곽선")
	scene._open_view("")
	await _press(scene._cellar_exit)
	_check(not scene._in_cellar and scene._grid.visible and scene._tabs.dock_panel.visible, "[영지로] → 영지 지도 · 짓기 버튼")
	scene._open_view("")
	await _click(_cell(grid, Vector2(24.5, 14.5)))
	_check(scene._prompt.text == "" and not scene._select_panel.visible, "빈 땅 클릭 → 선택 창 닫힘 · 안내 글 없음 (%s)" % scene._prompt.text)

	# ⑥ 건물 묶음 「주거」 → 위로 목록 → 「오두막」
	print("[건설 탭]")
	scene._t.unlocks.opened["house"] = true  # 오두막은 연구 「주거 확장 I」 뒤 (C-188)
	if not (tabs.active == "build" and tabs.chip == "house"):  # 아래 바 「집」 칩 = 건설 (C-180)
		await _press(tabs.chip_buttons.house)
	await process_frame
	var house_button: Button = _find_button(tabs.build_panel, "오두막")
	_check(house_button != null and house_button.name == "BuildItem_house" and house_button.icon != null and house_button.size.x < 120.0 and house_button.find_child("Purpose", true, false) == null
		and house_button.custom_minimum_size == TerritoryTabs.CARD_SIZE, "건설 → 「집」 칩 → 오두막 카드 (그림 + 이름만, 용도 줄 없음, C-090)")
	house_button.mouse_entered.emit()
	_check(String(scene._tip_ui.get("key", "")) == "build:house", "카드에 마우스 → 비용 툴팁은 그대로")
	await _press(house_button)
	_check(scene._mode == 1 and scene._build_id == "house" and not tabs.build_panel.visible and tabs.active == "" and not tabs.tab_buttons.build.button_pressed, "「오두막」 → 짓기 모드 · 카드 창은 접힘 (C-070)")
	_check(scene._t.roads.is_empty(), "새 게임: 도로 0칸 (C-131: 시작 흙길 없음, 도로 없이도 지음)")
	await _click(_cell(grid, Vector2(28.5, 14.5)))
	var built: Dictionary = scene._t.buildings[-1]
	_check(built.id == "house" and built.days_left == 1 and (scene._prompt.text.contains("비용을 냈어요") or scene._prompt.text.contains("움막 짓기") or scene._prompt.text.contains("지붕 하나")), "빈 땅 클릭 → 오두막 주문, 비용은 바로 냄 (첫 집이면 1일 할 일 · 서장 「지붕 하나」 완료 문장이 먼저) (C-059: %s)" % scene._prompt.text)
	scene._opening_check()  # 첫 집을 놓았으니 「지붕 하나」는 여기서 끝냄 (나중에 다른 검사 중간에 끼어들지 않게)
	_check(scene._run.opening.is_done("p_hut"), "첫 집 주문 → 서장 「지붕 하나」 끝 (일터만 있을 땐 안 끝남)")
	_check(not tabs.build_panel.visible, "놓은 뒤에도 카드 창은 접힌 채")
	await _click(_cell(grid, Vector2(18.5, 18.5)), MOUSE_BUTTON_RIGHT)  # 짓기 도구 내려놓기
	_check(not tabs.build_panel.visible, "오른쪽 클릭으로 그만 → 카드 창은 다시 안 열림")
	await _key(KEY_ESCAPE)
	# 시작 집(C-021 · C-033 오두막)을 치워 한스 · 그레타가 새 오두막에 자동으로 들어오게
	scene._t.buildings = scene._t.buildings.filter(func(b: Dictionary) -> bool: return not (b.get("start", false) and scene._t.is_home(b)))
	for p in scene._t.book.people:
		p.home = 0
	scene._t.book.add_builder()  # 건축소 칸에 한 명 (C-059: 건축공만 지음)
	scene._minute += 180  # 낮 시계 3시간: 건축공이 현장까지 걸어가 지음 (오두막 120분, C-153)
	scene._run_hours()
	_check(built.days_left == 0, "3시간 뒤: 건축공이 오두막 완공 (C-059 · C-153 120분)")
	_check(scene._events.any(func(l: String) -> bool: return l.contains("완공: 오두막")), "사건 기록에 「완공: 오두막」")
	await process_frame
	_check(scene._selected_uid == 0 and not scene._select_panel.visible and scene._prompt.text.begins_with("오두막 완공: ") and scene._prompt.text.ends_with("들어가 삽니다"), "오두막 완공: 창은 저절로 안 열림 (C-246) + 「오두막 완공: … 들어가 삽니다」 (C-078: %s)" % scene._prompt.text)
	scene._set_mode(0)
	scene._side_view = ""
	scene._selected_uid = int(built.uid)  # 오두막을 눌러 창을 엶
	scene._refresh()
	var movers: Array = scene._t.book.people.filter(func(q: Dictionary) -> bool: return int(q.home) == int(built.uid))  # 자동으로 들어온 사람 (C-063: 토빈이 있어 누가 들어올지는 집 배정 규칙대로)
	var greta: Dictionary = movers[-1] if not movers.is_empty() else scene._t.book.people[1]
	for i in 3:  # 완공 뒤 미뤄 둔 창 새로 그리기가 끝날 때까지 (C-153: 공사가 길어 완공 순간이 바로 앞)
		await process_frame
	for i in 12:  # 창 새로 그리기가 다 끝난 뒤 (누르는 도중 버튼이 바뀌지 않게)
		await process_frame
	_check(scene._side.find_child("HomeCard_%d" % int(greta.id), true, false) != null and _find_button(scene._side, "%s 내보내기" % greta.name) == null, "오두막 창: 일터처럼 얼굴 카드 (%s) · 「내보내기」 목록 없음 (C-204)" % greta.name)
	var kick: Button = scene._side.find_child("HomeMinus", true, false) as Button
	_check(kick != null and not kick.disabled, "「사는 사람」 줄에 [−] [+]")
	if kick != null:
		var last: Dictionary = scene._t.book.residents_of(int(built.uid))[-1]
		await _press(kick)
		_check(last.home == 0 and last.home_pref == -1, "[−] → 마지막 사람을 내보냄 (노숙 · 직접 정함)")
		greta = last
	for i in 3:
		await process_frame
	var take_in: Button = scene._side.find_child("HomePlus", true, false) as Button
	_check(take_in != null and not take_in.disabled and scene._side.find_child("BedSlot", true, false) != null, "빈자리 카드 「+」 · [+] 켜짐")
	if take_in != null:
		await _press(take_in)
		await process_frame
		var pick: Button = scene._picker.find_child("Pick_%d" % int(greta.id), true, false) as Button
		_check(scene._picker.visible and pick != null and pick.tooltip_text.contains("기분") and pick.find_child("RestTag", true, false) != null, "[+] → 옆에 영지민 목록 (노숙 중 · 기분 변화)")
		if pick != null:
			await _press(pick)
			_check(greta.home == built.uid and greta.home_pref == greta.home, "고르면 그 집으로 (직접 고른 집)")
		scene._picker.hide_list()
		await process_frame
	await _test_home_swap(scene, built, greta)
	await _click(_cell(grid, Vector2(18.5, 18.5)), MOUSE_BUTTON_RIGHT)
	await _click(_cell(grid, Vector2(28.5, 14.5)))
	_check(scene._selected_uid == built.uid, "오른쪽 클릭으로 짓기 끝 → 지은 건물 클릭 → 선택")
	# 가려진 뒤쪽 고르기 (C-008 2장): 앞(아래 줄) 오두막 그림이 뒤 오두막의 아래 줄을 덮음
	print("[가려진 뒤쪽 고르기]")
	var back: Dictionary = built  # (14, 7) 2×2
	scene._t.buildings.append({"uid": scene._t.next_uid, "id": "house", "pos": back.pos + Vector2i(0, 4), "days_left": 0, "assigned": "", "level": 1, "upgrading": false})
	scene._t.next_uid += 1
	var front: Dictionary = scene._t.buildings[-1]
	scene._selected_uid = 0
	scene._refresh()
	await process_frame
	var under: Vector2 = _cell(grid, Vector2(back.pos - _o) + Vector2(2.0, 3.85))  # 뒤 오두막 바닥 맨 아래 줄
	var covering: Array = grid.sprites.filter(func(s: Dictionary) -> bool: return s.cell == front.pos and (s.rect as Rect2).has_point(under - grid.global_position))
	_check(not covering.is_empty(), "앞 오두막 그림이 뒤 오두막 아래 줄을 덮음")
	await _click(under)
	_check(scene._selected_uid == back.uid, "덮인 자리를 눌러도 커서 아래 바닥 칸의 건물(뒤 오두막)이 골라짐")
	await process_frame
	await _click(_cell(grid, Vector2(back.pos - _o) + Vector2(2.0, 1.0)))
	_check(scene._selected_uid == back.uid, "뒤 오두막 윗부분 클릭 → 뒤 오두막")
	var above_castle: Vector2 = _cell(grid, Vector2(19.0, 15.2))  # 성 바로 위 빈 땅 (성 그림이 위로 솟아 덮음)
	_check(scene._t.building_at(_o + Vector2i(20, 14)).is_empty() and scene._t.ground(_o + Vector2i(20, 14)) != "C", "성 위 칸은 빈 땅")
	await _click(above_castle)
	_check(scene._castle_selected, "빈 땅 위로 솟은 성 그림(지붕)을 누르면 성")
	await _key(KEY_ESCAPE)
	scene._t.buildings.erase(front)  # 아래 사냥막 자리 (16, 10)를 비움
	scene._refresh()
	# C-022: 뱀파이어 건물 없음 → 짓기 목록에 관 안치소 · 혈창고가 없음
	_check(not TerritoryLogic.buildable_list(1).any(func(d: BuildingData) -> bool: return d.id in ["coffin_crypt", "blood_vault", "bat_roost"]), "짓기 목록에 뱀파이어 건물 · 혈창고 없음 (C-022)")

	# C-052: 채집 구역 도구 없음 · 명단 줄 「일터」 고르기 (맨 위 「노는 중」 + 칸 있는 건물)
	await _key(KEY_ESCAPE)
	_check(not hud._tool_buttons.has("gather"), "채집 구역 도구 없음 (C-052: 채집꾼 오두막 · 벌목 표시로)")
	var worker: Dictionary = scene._t.book.people[0]
	scene._open_residents("")
	scene._refresh()
	await process_frame
	var place_pick: OptionButton = scene._manager.find_child("RowJob_%d" % int(worker.id), true, false) as OptionButton
	_check(place_pick != null and place_pick.get_item_text(0) == "노는 중" and place_pick.item_count >= 1, "명단 줄 [일터 ▾]: 맨 위 「노는 중」 (%s)" % (place_pick.get_item_text(0) if place_pick != null else "없음"))
	await _key(KEY_ESCAPE)

	# 업그레이드 버튼: 사냥막을 지어 완공시킨 뒤 선택
	scene._t.gold += 100
	scene._t.wood += 100
	scene._t.plank += 20  # 업그레이드는 판자 · 벽돌 (C-021 · C-194)
	scene._t.brick += 20
	scene._t.stone += 100
	_road(scene._t, Vector2i(24, 22), Vector2i(30, 22))  # 사냥막까지 걷는 길 (C-131: 짓는 데는 도로가 필요 없음)
	scene._t.buildings.append({"uid": 9901, "id": "hunters_guild", "pos": Vector2i(-100, -100), "days_left": 0, "level": 3, "assigned": "", "ruin": ""})  # 사냥막 2레벨 조건 (C-184)
	scene._t.place("forager_hut", _o + Vector2i(32, 20))  # 칸 깜빡임은 채집꾼 오두막으로 (사냥막은 모험가만, C-195)
	scene._t.buildings[-1].days_left = 0
	scene._t.buildings[-1].need = {}
	# 완공 순간 (screens.md ⑧-1 · C-246): 창은 안 열리고 안내 줄만, 눌러서 열면 빈 칸 「+」가 깜빡임
	var lodge_uid: int = int(scene._t.buildings[-1].uid)
	scene._close_selection()
	scene._t.just_completed = lodge_uid
	scene._after_instant()
	scene._refresh()
	await process_frame
	_check(scene._selected_uid == 0 and not scene._select_panel.visible and scene._flash_uid == lodge_uid and scene._prompt.text.contains("건물을 눌러 일할 사람을 앉혀 주세요"),
		"채집꾼 오두막 완공 → 창 안 열림 · 「건물을 눌러 일할 사람을 앉혀 주세요」 (%s)" % scene._prompt.text)
	scene._selected_uid = lodge_uid  # 눌러서 엶
	scene._refresh()
	await create_timer(0.2).timeout
	var blink: Button = scene._side.find_child("SeatSlot", true, false)  # 일하는 빈 칸 (감독 칸 「+」는 늘 보여서 이름으로 찾음, C-074)
	if blink == null:
		blink = scene._side.find_child("OwnerSlot", true, false)
	_check(blink != null and blink.modulate != Color.WHITE, "눌러서 열면 빈 칸 「+」 깜빡임 (%s)" % (blink.modulate if blink != null else "칸 없음"))
	var sat: Dictionary = scene._t.book.people[0]
	var sat_job: Array = [String(sat.job_pref), int(sat.work_pref)]
	var sat2: Dictionary = scene._t.book.people[1]
	var sat2_job: Array = [String(sat2.job_pref), int(sat2.work_pref)]
	scene._t.book.seat(sat, lodge_uid)  # 두 칸을 채움
	scene._t.book.seat(sat2, lodge_uid)
	scene._refresh()
	_check(scene._flash_uid == 0, "칸이 다 차면 깜빡임 멈춤")
	await _complete_quiet(scene, lodge_uid)
	scene._t.book.set_job(sat, sat_job[0], sat_job[1])  # 원래 일로 (뒤 테스트용)
	scene._t.book.set_job(sat2, sat2_job[0], sat2_job[1])
	scene._t.by_uid(lodge_uid).id = "hunting_lodge"  # 같은 자리 · 같은 크기 → 아래 업그레이드 테스트
	scene._refresh()
	await _click(_cell(grid, Vector2(32.4, 20.4)))  # 사냥막 왼쪽 위 (가운데는 일하는 영지민이 섬)
	await process_frame
	var up: Button = scene._select_foot.find_child("UpgradeButton", true, false)  # 맨 아래 고정 줄 (C-181)
	_check(up != null and up.disabled and up.text.ends_with("업그레이드") and up.tooltip_text.contains("부족") and scene._side.find_child("UpgradeCost", true, false) != null,
		"사냥막 선택 → 아래 고정 「▲ 업그레이드」 · 단계 상자에 재료, 잠긴 이유는 툴팁 (가죽 부족: %s)" % (up.tooltip_text if up != null else "없음"))
	scene._t.items["hide"] = 3
	scene._refresh()
	await process_frame
	up = scene._select_foot.find_child("UpgradeButton", true, false)
	await _press(up)
	var up_q: String = (ConfirmBox.current.find_child("ConfirmQuestion", true, false) as Label).text if ConfirmBox.is_open() else ""
	_check(up_q.contains("2레벨로 올리시겠습니까") and not scene._t.buildings[-1].upgrading and int(scene._t.items.get("hide", 0)) == 3, "업그레이드 → 확인 창, 재료는 아직 그대로 (C-071: %s)" % up_q)
	var m_up: float = scene._minute
	await process_frame
	_check(scene._minute == m_up, "확인 창이 떠 있는 동안 시계 멈춤")
	await _press(ConfirmBox.current.find_child("ConfirmYes", true, false))
	_check(scene._t.buildings[-1].upgrading, "가죽 3개 → 업그레이드 [예] → 오늘 낮에 2레벨로")
	scene._t.buildings.erase(scene._t.by_uid(9901))  # 조건용 사냥 길드는 여기까지만 (C-184)

	# 장비: 대장간 → 철 칼 주문 → 낮 → 영주 장비 → 끼기
	scene._t.gold += 200
	scene._t.steel += 20
	scene._t.wood += 100
	scene._t.stone += 100
	scene._t.buildings.append({"uid": scene._t.next_uid, "id": "smithy", "pos": _o + Vector2i(20, 26), "days_left": 0, "assigned": "", "level": 1, "upgrading": false})
	scene._t.next_uid += 1
	scene._t.gain("ore", 2)  # 철 칼 재료 (C-280)
	scene._t.book.seat_best(scene._t.smithy())  # 주인이 있어야 만듦 (C-281)
	scene._refresh()
	await _click(_cell(grid, Vector2(21.4, 27.4)))
	await process_frame
	await _press(_find_button(scene._side, "제작하기"))  # 대장간 창 (C-278)
	await process_frame
	var craft: Button = scene.find_child("SmithyAction", true, false) as Button
	_check(craft != null and not craft.disabled and scene._smithy_screen.current().id == "iron_blade", "대장간 클릭 → [제작하기] → 창에서 「철 칼」")
	await _click(craft.get_global_rect().get_center())
	_check(scene._t.orders.size() == 1, "철 칼 주문")
	scene._smithy_screen.close()
	await process_frame
	scene.show_day_report = true  # 창 없이 바로 넘어가면 장면이 바뀜 → 창을 띄워 두고 봄
	scene._start_day()
	await process_frame
	_check(gs.run.gear.size() == 1, "낮이 지나면 철 칼 완성 (보고: %s)" % " / ".join(gs.run.last_report.filter(func(l: String) -> bool: return l.contains("대장간"))))
	scene._report_box.visible = false
	scene._day_done = false
	scene._selected_uid = 0
	scene._refresh()
	gs.run.equip("lord", int(gs.run.gear[0].uid))  # 장비 끼기는 상태창 장비 칸에서 (C-238: 옛 오른쪽 장비 창 없음, 클릭은 _test_status_screen)
	_check(not gs.run.equipped_gear("lord", "weapon").is_empty(), "만든 철 칼 → 영주가 낌")

	# 폐허 (day-play.md 9-1, C-038): 무너진 주거지 클릭 → 잔해 뒤지기만 (수리 없음), 성 클릭 → 지하 창고 뒤지기
	scene._side_view = ""
	var ruin: Dictionary = scene._t.map.ruin("ruin_house_a")
	await _click(_cell(grid, Vector2(int(ruin.x), int(ruin.y)) - Vector2(_o) + Vector2(2.0, 2.0)))
	await process_frame
	_check(scene._selected_ruin == "ruin_house_a", "폐허 클릭 → 폐허 창")
	_check(_find_button(scene._side, "치울 곳으로 표시") != null and _find_button(scene._side, "수리") == null, "폐허 창: 「치울 곳으로 표시」만 (수리 없음, C-059 · C-153)")
	await _press(_find_button(scene._side, "치울 곳으로 표시"))
	await process_frame
	_check(not scene._t.clear_job_at(Vector2i(int(ruin.x), int(ruin.y))).is_empty() and _find_button(scene._side, "치우기 취소") != null, "「치울 곳으로 표시」 → 공사 줄에 섬 · 버튼은 「치우기 취소」 (C-153)")
	await _press(_find_button(scene._side, "치우기 취소"))
	await process_frame
	_check(scene._t.clear_job_at(Vector2i(int(ruin.x), int(ruin.y))).is_empty(), "「치우기 취소」 → 줄에서 빠짐 (무료)")
	await _click(_cell(grid, Vector2(18.5, 18.5)))
	await process_frame
	_check(_find_button(scene._side, "치울 곳으로 표시") == null, "영주 집 창: 지하실 잔해 없음")
	# C-082: 건설 카드 창에 잔해 칩 없음 · 철거 도구로 잔해 클릭 → 보상 + 빈 땅
	_check(scene._tabs.chip_buttons.size() == 9 and not scene._tabs.chip_buttons.has("ruin") and not scene._tabs.chip_buttons.has("defense") and scene._tabs.dock_panel.find_child("BuildChip_ruin", true, false) == null, "건설 칩 9개 (C-054 설계도 · C-104 사냥, 잔해 · 방어 없음, C-082 · C-180)")
	var village_all: Array = TerritoryTabs.CHIPS.filter(func(e: Array) -> bool: return e[0] == "village")[0][2]
	_check(["fence", "torch_pillar", "watchtower", "castle_gate", "crossbow_tower"].all(func(id: String) -> bool: return village_all.has(id)), "방어 시설 5개는 「마을」 칩 끝 (C-180)")
	# C-104: 「마을」 다음 「모험」 칩 → 길드 · 대련장. 사냥막은 먹거리 그대로
	var chip_ids: Array = TerritoryTabs.CHIPS.map(func(e: Array) -> String: return String(e[0]))
	_check(chip_ids.find("hunt") == chip_ids.find("village") + 1, "「모험」 칩은 「마을」 다음 (%s)" % [chip_ids])
	var was: int = scene._t.stage  # C-305: 숨긴 건물은 카드가 없음 · 2단계 망루는 있음
	scene._t.stage = 2
	scene._tabs.active = "build"
	scene._tabs.chip = "village"
	scene._tabs.refresh()
	var village_box: Node = scene._tabs.build_panel.find_child("BuildCards", true, false)
	_check(["fence", "torch_pillar", "mana_plant", "school"].all(func(id: String) -> bool: return village_box.find_child("BuildItem_" + id, false, false) == null) and village_box.find_child("BuildItem_watchtower", false, false) != null, "「마을」 칩: 울타리 · 빗물통 · 발전소 · 교리당 없음 · 망루 있음")
	var told: Array[String] = ["세바스: 교단 도착까지 하루. 방어 시설을 손보시죠."]
	var crusade_was: int = scene._t.secret.crusade_day
	scene._t.secret.crusade_day = scene._t.day + 1
	var seen_texts: Array = []
	for st: int in [2, 1]:
		scene._t.stage = st
		scene._ledger_ui.set_news(told)
		var a: Dictionary = scene._ledger_ui.alerts[0]
		seen_texts.append([a.sub, scene._ledger_ui._shortcut(a).is_empty(), scene._tabs.urgent_items().any(func(i: Dictionary) -> bool: return String(i.text).contains("방어 시설을 손보세요"))])
	_check(seen_texts == [["방어 시설을 손볼 것", false, true], ["함정 재료를 챙길 것", true, false]], "결산 카드 · 급한 일: 2단계는 방어 시설, 1단계는 함정 · 버튼 없음 (%s)" % [seen_texts])
	scene._t.secret.crusade_day = crusade_was
	scene._ledger_ui.set_news([] as Array[String])
	scene._t.stage = was
	scene._tabs.toggle("")
	if scene._tabs.active != "build":
		scene._tabs.toggle("build")
	await process_frame
	await _press(scene._tabs.chip_buttons["hunt"])
	await process_frame
	var hunt_items: Array = ["hunters_guild", "training_yard"].filter(func(id: String) -> bool:
		var item: Control = scene._tabs.build_panel.find_child("BuildItem_" + id, true, false)
		return item != null and item.is_visible_in_tree() and not item.is_queued_for_deletion())
	_check(scene._tabs.chip == "hunt" and hunt_items.size() == 2, "「모험」 칩 → 길드 · 대련장 카드 2장 (%s)" % [hunt_items])
	var head_rect: Rect2 = scene._tabs.chip_buttons["house"].get_global_rect().merge(scene._tabs.chip_buttons["monument"].get_global_rect())
	_check(scene._tabs.dock_panel.get_global_rect().encloses(head_rect) and Rect2(Vector2.ZERO, Vector2(1152, 648)).encloses(head_rect), "칩 9개가 아래 바 · 화면 안에 한 줄로 (C-180, %s)" % head_rect)
	var food_ids: Array = TerritoryTabs.CHIPS.filter(func(e: Array) -> bool: return e[0] == "food")[0][2]
	_check(food_ids.has("hunting_lodge") and not ["hunters_guild", "training_yard"].any(func(id: String) -> bool: return food_ids.has(id)), "사냥막은 「먹거리」 칩 그대로")
	# C-177: 훈제막은 먹거리 칩에 없음 · 상점은 「마을」 칩 맨 앞, 설계도가 오기 전엔 회색 칸도 없음 → [좋다] 뒤 이름만
	await _press(scene._tabs.chip_buttons["food"])
	await process_frame
	_check(not food_ids.has("smokehouse") and scene._tabs.build_panel.find_child("BuildItem_smokehouse", true, false) == null, "훈제막은 「먹거리」 칩에 안 보임 (C-177)")
	var village_ids: Array = TerritoryTabs.CHIPS.filter(func(e: Array) -> bool: return e[0] == "village")[0][2]
	await _press(scene._tabs.chip_buttons["village"])
	await process_frame
	var had_shop: bool = scene._t.unlocks.opened.has("shop")  # C-189: 연구 「장사」로 열림
	var had_ledger: bool = scene._t.research.done.has("ledger")
	scene._t.unlocks.opened.erase("shop")
	scene._t.research.done.erase("ledger")
	scene._tabs.refresh()
	await process_frame
	_check(village_ids[0] == "shop" and (scene._tabs.build_panel.find_child("BuildItem_shop", true, false) == null or scene._tabs.build_panel.find_child("BuildItem_shop", true, false).is_queued_for_deletion()), "상점은 「마을」 칩 맨 앞, 「셈」 연구 전엔 안 보임 (C-189)")
	scene._t.unlocks.opened["shop"] = true
	if had_ledger:
		scene._t.research.done["ledger"] = true
	scene._t.shop.accept_visit()
	scene._tabs.refresh()
	await process_frame
	var shop_item: Button = scene._tabs.build_panel.find_child("BuildItem_shop", true, false)
	_check(shop_item != null and not shop_item.is_queued_for_deletion() and not shop_item.text.contains("새로"), "상인 [좋다] → 「마을」 칩에 상점, 이름만 (%s)" % (shop_item.text if shop_item != null else "없음"))
	if not had_shop:  # 뒤의 상점 테스트 (_test_shop)가 처음부터 보게 되돌림
		scene._t.unlocks.opened.erase("shop")
		scene._t.unlocks.fresh.erase("shop")
		scene._t.shop.state = "none"
	scene._tabs.toggle("")
	await process_frame
	var ruin_b: Dictionary = scene._t.map.ruin("ruin_house_b")
	if not ruin_b.is_empty() and not scene._t.cleared_ruins.has("ruin_house_b"):
		var wood_before: int = scene._t.wood
		scene._pick_tool("demolish")
		await process_frame
		await _click(_cell(grid, Vector2(int(ruin_b.x), int(ruin_b.y)) - Vector2(_o) + Vector2(2.0, 2.0)))
		await process_frame
		_check(not scene._t.cleared_ruins.has("ruin_house_b") and not scene._t.clear_job_at(Vector2i(int(ruin_b.x), int(ruin_b.y))).is_empty(), "철거 도구로 잔해 클릭 → 치울 곳 (아직 안 치움, C-153)")
		scene._minute += 240  # 건축공이 걸어가 90분 (C-153)
		scene._run_hours()
		_check(scene._t.cleared_ruins.has("ruin_house_b") and scene._t.wood > wood_before, "건축공이 치우면 보상 + 빈 땅 (나무 %d → %d)" % [wood_before, scene._t.wood])
		scene._set_mode(scene.Mode.SELECT)

	# 영지민 (residents.md): 「영지민」 버튼 → 한 명 → 상태창 → 사혈 빼기 (C-088: 영주 집 창엔 영지민 목록 버튼 없음)
	scene._open_residents("")  # 위 도구 줄 「영지민」 버튼과 같음
	await process_frame
	_check(scene._side_view == "residents", "「영지민」 버튼 → 영지민 목록")
	var first: Dictionary = scene._t.book.people[0]
	first.name = "시험영지민"  # 무작위 이름이 겹치면 다른 영지민을 누르게 됨
	scene._refresh()
	await process_frame
	var person: Button = null
	person = scene._manager.find_child("ResidentRow_%d" % int(first.id), true, false)
	# C-106: 줄마다 가장 높은 솜씨 1개 (없으면 「—」) · 툴팁 맨 아래 솜씨 전부 · 일터 고르기는 줄지 않음
	var top_key: String = GateLogic.top_skill(first)
	var want: String = "%s %s" % [scene._t.book.table.skills.get(top_key, top_key), "★".repeat(int(first.skills[top_key]))] if top_key != "" and int(first.skills[top_key]) > 0 else "—"
	var skill_label: Label = person.find_child("RowSkill_%d" % int(first.id), true, false)
	_check(skill_label != null and skill_label.text == want, "영지민 명단 줄에 솜씨 「%s」 (C-106)" % (skill_label.text if skill_label != null else "없음"))
	_check(person.tooltip_text.get_slice("\n", person.tooltip_text.count("\n")).begins_with("솜씨: "), "줄 툴팁 맨 아래 「솜씨: …」 (%s)" % person.tooltip_text.get_slice("\n", person.tooltip_text.count("\n")))
	var row_pick: Control = person.find_child("RowJob_%d" % int(first.id), true, false)
	_check(row_pick != null and row_pick.size.x >= 70.0 and person.get_global_rect().grow(1.0).encloses(row_pick.get_global_rect()), "일터 고르기는 그대로 70 이상 · 줄 안 (%d)" % (row_pick.size.x if row_pick != null else -1))
	var list_scroll: Node = person.get_parent()  # 스크롤해서 보이게
	while list_scroll != null and not list_scroll is ScrollContainer:
		list_scroll = list_scroll.get_parent()
	if list_scroll != null:
		(list_scroll as ScrollContainer).ensure_control_visible(person)
		await process_frame
		await process_frame
	await _click(person.global_position + Vector2(80, person.size.y / 2.0))  # 이름 칸 (☐ · [일 ▾] · ◎ 밖)
	await process_frame
	var detail_name: Label = scene._manager.find_child("DetailName", true, false)
	_check(scene._side_view == "residents" and scene._manager.pick == int(first.id) and detail_name != null and detail_name.text.begins_with(first.name), "줄 클릭 → 오른쪽 상세 (%s)" % first.name)
	var detail_sub: Label = scene._manager.find_child("DetailSub", true, false)
	_check(detail_sub != null and detail_sub.text.begins_with("%d세 · " % int(first.years)) and int(first.years) >= 18, "관리창 상세: 나이가 숫자로 (%s, C-307)" % (detail_sub.text if detail_sub != null else "없음"))
	await _press(scene._manager.find_child("DetailStatus", true, false))
	await process_frame
	_check(scene._side_view == "resident:%d" % first.id and not scene._manager.visible, "상세 「상태창 ▸」 → 상태창 (%s)" % first.name)
	var resident_sub: Label = scene._side.find_child("ResidentSub", true, false)
	_check(resident_sub != null and resident_sub.text.begins_with("%d세 · " % int(first.years)), "상태창 둘째 줄: 나이가 맨 앞에 숫자로 (%s, C-307)" % (resident_sub.text if resident_sub != null else "없음"))
	_check(scene._side.find_child("ResidentTab_mood", true, false) != null and scene._side.find_child("GazeButton", true, false) != null, "상태창: 위 카드 (막대 · 눈빛) + 탭 3개 (알현 칭찬 · 경고는 꺼 둠)")
	var donate: OptionButton = scene._side.find_child("DonatePick", true, false)
	if donate != null:
		donate.select(2)
		donate.item_selected.emit(2)
		await process_frame
	_check(first.donate == "exclude", "상태창 「일 · 집」 탭 사혈 [빼기 ▾]")
	await _press(scene._side.find_child("ResidentTab_mood", true, false))
	await process_frame
	_check(scene._resident_tab == "mood" and scene._side.find_child("DonatePick", true, false) == null, "「기분」 탭 → 기분 이유만")
	scene._resident_tab = "work"
	# 건물 툴팁 (C-011): 짓기 목록 「식량」 → 사냥막에 0.4초 올리면 비용·기능 (C-022: 관 안치소 없앰)
	scene._side_view = ""
	scene._close_selection()
	hud.toggle_popup("group:food", hud._group_buttons.food, true, hud._group_popup.bind("food"))
	await process_frame
	var crypt_button: Button = _find_button(hud.popup, "사냥막")
	_check(crypt_button != null, "식량 묶음에 사냥막")
	if crypt_button != null:
		crypt_button.mouse_entered.emit()
		await create_timer(0.2).timeout
		_check(not scene._tip.visible, "0.4초 전에는 툴팁 없음")
		await create_timer(0.4).timeout
		var text: String = scene._tip_label.get_parsed_text()
		_check(scene._tip.visible and text.contains("사냥막") and text.contains("100분"), "짓기 목록 툴팁: 이름 · 기능")
		crypt_button.mouse_exited.emit()
	hud.close_popup()
	await create_timer(0.1).timeout
	_check(not scene._tip.visible, "벗어나면 툴팁이 사라짐")
	# 지도 위 건물 · 영주 집에 올려도 창이 안 뜸 (C-243)
	var view_rect := Rect2(Vector2(260, 120), Vector2(500, 330))
	var target: Dictionary = {}
	var tip_at := Vector2.ZERO
	for b: Dictionary in scene._t.buildings:
		var p: Vector2 = grid.get_global_transform() * grid.cell_to_screen(scene._t.center_of(b))
		if b.days_left == 0 and view_rect.has_point(p):
			target = b
			tip_at = p
			break
	if not target.is_empty():
		var move := InputEventMouseMotion.new()
		move.position = tip_at
		move.global_position = tip_at
		root.push_input(move)
		await create_timer(0.6).timeout
		var name: String = TerritoryLogic.building_data(target.id).display_name
		_check(not scene._tip.visible, "지도 위 %s에 올려도 창이 안 뜸" % name)
	else:
		_check(false, "툴팁을 시험할 건물이 화면에 없음")
	var castle_at: Vector2 = grid.get_global_transform() * grid.cell_to_screen(scene._t.castle_center())
	var over_castle := InputEventMouseMotion.new()
	over_castle.position = castle_at
	over_castle.global_position = castle_at
	root.push_input(over_castle)
	await create_timer(0.6).timeout
	_check(scene._hover.x >= 0 and not scene._tip.visible, "영주 집에 올려도 창이 안 뜸")
	await _building_window_numbers(scene)
	await _hovel_levels(scene)
	await _building_text_trim(scene)
	await _upgrade_box(scene)
	# 지하 감옥: 포로 → 심문
	scene._t.castle.add_prisoner("bandit")
	scene._side_view = "prison"
	scene._refresh()
	await process_frame
	_check(_find_button(scene._side, "심문실 짓기") == null, "감옥 창에 「심문실 짓기」 없음 (C-022)")
	await _press(_find_exact(scene._side, "심문"))
	_check(scene._t.castle.intel == 1, "지하 감옥 「심문」 → 정보 +1")
	await _drain_cutscene(scene)
	await _test_shop(scene)
	await _test_quest_board(scene)
	await _test_storage(scene)
	await _test_sleep_and_move(scene)
	await _test_move_paused(scene)
	await _test_journal(scene)
	await _test_hunter_gate(scene)
	await _test_dark_cart(scene)
	# 지도 위 영지민 동그라미가 그려짐
	_check(scene._people._spots.size() >= scene._t.residents, "지도 위 영지민 %d명이 걸어 다님" % scene._people._spots.size())
	_test_body_covered(scene)
	await _test_fell(scene)
	await _test_craft_ui(scene)
	await _test_dish_ui(scene)
	await _test_blueprint_ui(scene)
	await _test_lord_menu(scene)
	await _test_meal_sleep(scene)
	#await _test_blood_bath(scene)  # C-022: 피의 목욕탕 · 혈족 없앰
	# C-019: 마녀의 집 · 낮 영주 걷기 꺼 둠 → 테스트도 꺼 둠 (다시 켤 때 주석 해제)
	#await _test_witch_hut(scene)
	#await _test_lord_walk(scene)

	gs.delete_save()
	print("\n결과: %s (실패 %d)" % ["통과" if _failures == 0 else "실패", _failures])
	quit(1 if _failures > 0 else 0)


## 왼쪽 위 「영주」 탭 (C-092 · C-218): 펼침 · 창 · 칙령 낮에 바꿈 · 장비 · ● · Esc · 바깥 클릭 · C · 아이콘 크기
func _test_lord_menu(scene: Control) -> void:
	print("[영주 메뉴 C-092]")
	var menu: LordMenu = scene._lord_menu
	var run: RunState = scene._run
	var t: TerritoryLogic = scene._t
	scene._set_mode(scene.Mode.SELECT)
	scene._close_selection()
	await process_frame
	var sizes: Array = []
	for b: Button in [scene._hud._tool_buttons.road, scene._hud._tool_buttons.demolish] + scene._tabs.chip_buttons.values():
		sizes.append(b.size)
	_check(sizes.all(func(v: Vector2) -> bool: return v == sizes[0]), "아래 바 버튼 다 같은 크기 (C-180, %s)" % [sizes])
	var lord_r: Rect2 = _rect(menu.lord_button)
	_check(menu.lord_button.is_visible_in_tree() and lord_r.position.x <= 20.0 and lord_r.position.y <= 20.0 and lord_r.size.x >= 72.0,
		"왼쪽 위 구석에 큰 영주 동그라미 (%s)" % lord_r)
	var face_img: Image = (menu.lord_button.icon as Texture2D).get_image()
	var corners_clear: bool = [Vector2i(0, 0), Vector2i(21, 0), Vector2i(0, 21), Vector2i(21, 21)].all(func(c: Vector2i) -> bool: return face_img.get_pixelv(c).a == 0.0)
	var face_top: int = face_img.get_used_rect().position.y
	_check(face_img.get_size() == Vector2i(22, 22) and corners_clear and face_top == 2, "영주 얼굴: 22×22 · 네 모서리 투명 (둥글게) · 맨 윗줄 2번째 칸 = 머리가 가운데 (C-237, 윗줄 %d)" % face_top)
	var card_r: Rect2 = _rect(menu.card)
	_check(card_r.position.x >= 0.0 and card_r.position.y >= 0.0 and card_r.encloses(lord_r) and card_r.encloses(_rect(menu.level_badge))
		and not card_r.intersects(_rect(scene._hud.res_strip)) and not card_r.intersects(_rect(scene._tabs.dock_panel)), "영주 탭이 자원 바 · 아래 바와 안 겹침 (C-218, %s · 자원 바 %s)" % [card_r, _rect(scene._hud.res_strip)])
	_check(not menu.is_open(), "처음엔 접혀 있음")
	# 동료 없음 → 작은 동그라미 3개
	var saved_recruits: Array[String] = run.recruited.duplicate()
	run.recruited.clear()
	var saved_hunters: Array[Dictionary] = run.hunter_list.duplicate()
	var saved_sups: Array[Dictionary] = run.sup_list.duplicate()
	run.hunter_list.clear()
	run.sup_list.clear()
	await _press(menu.lord_button)
	await process_frame
	var shown: Array[String] = []
	for id: String in ["inventory", "edicts", "status", "companions"]:
		if (menu.item_buttons[id] as Button).is_visible_in_tree():
			shown.append(id)
	_check(menu.expanded() and shown == ["inventory", "edicts", "status", "companions"], "영주 → 아래로 인벤토리 · 칙령 · 상태창 · 동료 (동료가 없어도 4개, C-115, %s)" % [shown])
	_check(_rect(menu.item_buttons.inventory).position.y >= card_r.end.y and _rect(menu.item_buttons.status).position.y >= _rect(menu.item_buttons.inventory).end.y
		and _rect(menu.item_buttons.values().back()).end.y <= _rect(scene._tabs.dock_panel).position.y, "작은 동그라미는 영주 탭 아래로 위부터 차례로, 아래 바와 안 겹침")
	await _press(menu.item_buttons.companions)
	await process_frame
	var mgr: ResidentManager = scene._manager
	var none_label: Label = menu.window.find_child("CompanionsEmpty", true, false) as Label
	var none_sup: Button = menu.window.find_child("CompTab_sup", true, false) as Button
	var none_hunter: Button = menu.window.find_child("CompTab_hunter", true, false) as Button
	_check(menu.window.visible and menu.expanded() and not mgr.visible and none_label != null and none_label.text == "아직 동료가 없습니다" and menu.window.find_child("CompanionsHow", true, false) != null
		and none_sup != null and none_sup.text == "관리인 0" and none_hunter != null and none_hunter.text == "동료 0" and none_hunter.button_pressed,
		"영주 메뉴 「동료」 → 메뉴는 펼친 채 카드 창: 「동료 0」 · 「관리인 0」 · 「아직 동료가 없습니다」 + 얻는 법 (C-115 · C-275)")
	_check(Rect2(Vector2.ZERO, Vector2(1152, 648)).encloses(_rect(menu.window)), "0명 카드 창이 화면 안 (%s)" % _rect(menu.window))
	await _press(none_sup)
	await process_frame
	none_label = menu.window.find_child("CompanionsEmpty", true, false) as Label
	_check(none_label != null and none_label.text == "아직 관리인이 없습니다", "관리인 0 → 「아직 관리인이 없습니다」")
	_check(scene._prompt.text == "", "카드 창을 열어도 아래 안내 글 없음 (%s)" % scene._prompt.text)
	await _key(KEY_ESCAPE)
	_check(not menu.is_open(), "Esc → 카드 창 · 메뉴 닫힘")
	await _press(menu.lord_button)
	await process_frame
	await _key(KEY_ESCAPE)
	_check(not menu.is_open(), "Esc → 접힘")
	run.recruited.assign(saved_recruits)
	run.hunter_list.assign(saved_hunters)
	run.sup_list.assign(saved_sups)
	if run.recruited.is_empty():
		run.recruited.append("hunter")
	await _key(KEY_C)
	await process_frame
	_check(menu.expanded() and (menu.item_buttons.companions as Button).is_visible_in_tree(), "C → 펼침, 동료까지 4개")
	await _key(KEY_C)
	_check(not menu.is_open(), "C 다시 → 접힘")
	# 인벤토리
	run.inventory["potion_small"] = 2
	var spare: Dictionary = run.add_gear("iron_blade")
	await _key(KEY_C)
	await _press(menu.item_buttons.inventory)
	await process_frame
	_check(menu.window.visible and menu._title.text == "인벤토리" and menu.window.find_child("Cell_item_potion_small", true, false) != null
		and menu.window.find_child("Cell_gear_%d" % int(spare.uid), true, false) != null, "인벤토리 창: 물건 · 안 낀 장비 칸")
	var win_r: Rect2 = _rect(menu.window)
	_check(absf(win_r.get_center().x - 576.0) < 4.0 and absf(win_r.get_center().y - 324.0) < 4.0, "창은 가운데 (%s)" % win_r)
	var potion: Button = menu.window.find_child("Cell_item_potion_small", true, false)
	potion.mouse_entered.emit()
	_check(String(scene._tip_ui.get("key", "")) == "item:potion_small", "칸에 마우스 → 이름 · 효과 툴팁")
	potion.mouse_exited.emit()
	# 칙령: 낮에도 바꿈, 바로 효과 · ● 
	run.see_menu("edicts")
	run.edict_set.drawer.append("stone_roads")
	scene._refresh()
	_check((menu._dots.edicts as Control).visible and not (menu._dots.lord as Control).visible, "새 칙령 → 칙령 ● (창이 열려 있으면 영주 ●는 숨김)")
	await _press(menu.item_buttons.edicts)
	await process_frame
	_check(not (menu._dots.edicts as Control).visible and menu._title.text == "칙령 제단" and menu.window.find_child("AltarTitle", true, false) == null, "칙령 창을 열면 ● 사라짐 · 머리 띠 제목 「칙령 제단」 (C-221)")
	await process_frame
	var edict_r: Rect2 = _rect(menu.window)
	var hint_r: Rect2 = _rect(menu.window.find_child("EdictHint", true, false))
	_check(edict_r.position.y >= 0 and edict_r.end.y <= 648 and edict_r.end.x <= 1152 and hint_r.end.y <= edict_r.end.y and menu._scroll.scroll_vertical == 0
		and _rect(menu.window.find_child("Drawer_stone_roads", true, false)).end.y <= hint_r.position.y, "제단 · 서랍 · 설명 칸이 굴리지 않고 한눈에 (C-221 · C-295, %s)" % edict_r)
	_check(_small_text(menu.window) == "", "칙령 창 글은 13 아래로 없음 (%s)" % _small_text(menu.window))
	var speed: float = t.road_speed()
	if run.edict_set.home.size() >= run.edict_slots_of(CardData.Slot.HOME):  # 돌길 장려가 들어갈 영지 칸 (C-297)
		run.edict_set.home.pop_back()
	run.edict_set.battle.assign(["sharp_fangs"])
	scene._refresh()
	await process_frame
	var altar: Control = menu.window.find_child("EdictSlots", true, false)
	var drawer_button: Button = menu.window.find_child("Drawer_stone_roads", true, false)
	_check(drawer_button != null and altar != null, "칙령 창 = 해 질 녘과 같은 제단 (칸 · 서랍)")
	var locked: int = 0
	for i in 6:
		if altar.find_child("SlotLocked_%d" % i, false, false) != null:
			locked += 1
	_check(locked == 6 - run.edict_slots() and menu.window.find_child("EdictTags", true, false).get_child_count() == 4
		and not menu.window.find_children("*", "Button", true, false).any(func(b: Button) -> bool: return b.text.begins_with("1.")),
		"칸 6개 중 안 열린 %d칸은 자물쇠 · 태그 칩 4개 · 칸 번호 없음" % locked)
	await _press(drawer_button)
	await process_frame
	var info: Control = menu.window.find_child("EdictInfo", true, false)
	_check(info != null and not run.edicts.has("stone_roads"), "서랍 카드 → 설명 칸 (아직 장착 안 됨)")
	altar = menu.window.find_child("EdictSlots", true, false)
	_check((altar.find_child("Slot_%d" % (3 + run.edict_set.home.size()), false, false) as Button).text == "+" and altar.find_child("Slot_0", false, false) == null and altar.find_child("Slot_1", false, false) == null,
		"영지 칙령을 고르면 아래 줄만 「+」 (C-297)")
	await _press(altar.find_child("Edict_sharp_fangs", true, false))
	await process_frame
	_check(not run.edicts.has("stone_roads") and String(menu._edict_state.get("from", "")) == "altar", "전투 칸 카드를 누르면 바뀌지 않고 그 카드를 고름 (C-297)")
	await _press(menu.window.find_child("Drawer_stone_roads", true, false))
	await process_frame
	altar = menu.window.find_child("EdictSlots", true, false)
	await _press(altar.find_child("Slot_%d" % (3 + run.edict_set.home.size()), false, false))
	await process_frame
	_check(run.edicts.has("stone_roads") and t.has_edict("stone_roads") and t.road_speed() > speed, "빈 칸 누르기 → 장착, 바로 효과 (도로 걷기 %.2f → %.2f)" % [speed, t.road_speed()])
	run.edict_set.battle.assign(["sharp_fangs", "dread_aura"])
	scene._refresh()
	await process_frame
	await _press(menu.window.find_child("Edict_sharp_fangs", true, false))
	await process_frame
	_check(menu.window.find_child("EdictUnequip", true, false) != null, "제단 카드 → 설명 칸 + 「장착 해제」")
	await _press(menu.window.find_child("Edict_dread_aura", true, false))
	await process_frame
	_check(run.edict_set.battle == ["dread_aura", "sharp_fangs"], "제단 카드끼리 누르기 → 자리 바꿈")
	# 그림 자리: assets/ui/edicts/<id>.png를 넣으면 코드 수정 없이 그 그림
	var art_path: String = "res://assets/ui/edicts/stone_roads.png"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://assets/ui/edicts"))
	var img: Image = Image.create(8, 8, false, Image.FORMAT_RGBA8)
	img.fill(Color.RED)
	img.save_png(ProjectSettings.globalize_path(art_path))
	CardTile._art_cache.clear()
	scene._refresh()
	await process_frame
	var art_card: Control = menu.window.find_child("Edict_stone_roads", true, false)
	_check(art_card != null and art_card.find_child("Art", true, false) != null, "edicts/<id>.png → 카드 그림")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(art_path))
	DirAccess.remove_absolute(ProjectSettings.globalize_path("res://assets/ui/edicts"))
	CardTile._art_cache.clear()
	scene._refresh()
	await process_frame
	art_card = menu.window.find_child("Edict_stone_roads", true, false)
	_check(art_card != null and (art_card.find_child("Art", true, false) as TextureRect).texture == EdictPanel.pixel("sigil_prosperity"), "그림을 빼면 다시 태그 문양 (C-295)")
	await _test_status_screen(scene, spare)
	# 사람 큰 창의 동료 · 관리인 탭 (C-238): 표 + 상세 (별 등급 카드)
	run.add_hunter(5, "archer")
	run.add_supervisor(2)
	scene._refresh()
	await _test_companion_cards(scene, String(run.recruited[0]), String(run.hunter_list[-1].id))
	await _key(KEY_6)
	var mgr2: ResidentManager = scene._manager
	var mate: String = run.recruited[0]
	var hunter_id: String = String(run.hunter_list[-1].id)
	var sup_tab: Button = mgr2.find_child("PeopleTab_sup", true, false)
	var hunter_tab: Button = mgr2.find_child("PeopleTab_hunter", true, false)
	_check(sup_tab.text.begins_with("관리인 ") and hunter_tab.text.begins_with("동료 ") and (mgr2.find_child("PeopleTab_residents", true, false) as Button).text.begins_with("영지민 "),
		"탭 셋: 「영지민 n」 · 「동료 n」 · 「관리인 n」")
	_check(mgr2.visible and hunter_tab.button_pressed and not sup_tab.button_pressed and mgr2.find_child("CompanionRow_" + hunter_id, true, false) != null
		and mgr2.find_child("CompanionRow_" + mate, true, false) == null, "관리인이 있어도 6 키 → 큰 창 동료 탭 (관리인 줄 없음)")
	var hunter_card: Button = mgr2._detail.find_child("Card_" + hunter_id, true, false)
	_check(hunter_card != null and (hunter_card.find_child("Name", true, false) as Label).text.contains("전설 ")
		and (hunter_card.find_child("Foot0", true, false) as Label).text.begins_with("고유:")
		and (hunter_card.find_child("Foot1", true, false) as Label).text.contains("적 구성")
		and mgr2._detail.find_child("HunterDuty_" + hunter_id, true, false) != null and mgr2._detail.find_child("DetailParty", true, false) != null,
		"동료 상세: ★5 「전설」 카드 · 고유 스킬 · 지도 능력 · 낮 일 · [파티] 버튼")
	var hunters_sorted: Array[String] = (mgr2.tables.hunter as CompanionTable).visible_ids()
	_check(hunters_sorted.size() == run.hunter_list.size() and int(run.hunter(hunters_sorted[0]).star) >= int(run.hunter(hunters_sorted[-1]).star), "동료 표: ★ 높은 순")
	# 파티 넣기 · 빼기 = 파티 창과 같은 값
	var was_in: bool = run.party_pick.has(hunter_id)
	var party_button: Button = mgr2._detail.find_child("DetailParty", true, false)
	if not party_button.disabled:
		await _press(party_button)
		await process_frame
		_check(run.party_pick.has(hunter_id) != was_in and ((mgr2.find_child("RowName_" + hunter_id, true, false) as Label).text.ends_with(" ⚔") == run.hunter_party_ids().has(hunter_id)),
			"[파티에 넣기/빼기] → 파티 값이 바뀌고 이름 옆 ⚔도 같이")
		if run.party_pick.has(hunter_id) != was_in:
			run.party_toggle(hunter_id)
	else:
		_check(party_button.tooltip_text != "", "[파티] 버튼이 막히면 까닭이 보임 (%s)" % party_button.tooltip_text)
	# 관리인 탭: 카드 · 상태창
	await _press(sup_tab)
	await process_frame
	var mate_card: Button = mgr2._detail.find_child("Card_" + mate, true, false)
	_check(mgr2.tab == "sup" and mgr2.find_child("CompanionRow_" + mate, true, false) != null and mgr2.find_child("CompanionRow_" + hunter_id, true, false) == null and mate_card != null,
		"관리인 탭: 관리인 줄만 · 상세에 관리인 카드")
	var face: TextureRect = mate_card.find_child("Art", true, false)
	_check(face != null and face.texture != null and (mate_card.find_child("Stars", true, false) as Label).text.begins_with("★")
		and mate_card.find_child("Foot0", true, false) != null and not (mate_card.find_child("Sub0", true, false) as Label).text.contains("피로"),
		"감독 카드: ★ · 얼굴 · 역할 · 효과, 카드엔 피로 없음")
	var sup_ids: Array[String] = CompanionCards.supervisor_ids(run, t)
	_check(t.sup_star(sup_ids[0]) >= t.sup_star(sup_ids[-1]), "정렬: ★ 높은 순")
	await _press(mgr2._detail.find_child("DetailStatus", true, false))
	await process_frame
	_check(menu.status.visible and menu.status.unit_id == mate and menu.status.find_child("AwakenBig", true, false) == null and not mgr2.visible
		and menu.status.find_child("BackToPeople", true, false) != null,
		"관리인 [상태창 ▸] → 큰 창은 닫히고 같은 모양 상태창 (각성 버튼 없음 · 「◂ 목록으로」)")
	await _press(menu.status.find_child("BackToPeople", true, false))
	await process_frame
	_check(mgr2.visible and mgr2.tab == "sup" and (mgr2.tables.sup as CompanionTable).pick == mate and not menu.status.visible, "「◂ 목록으로」 → 관리인 탭 · 같은 사람")
	# 동료 상태창 → 목록으로
	await _press(hunter_tab)
	await process_frame
	(mgr2.tables.hunter as CompanionTable).pick = hunter_id
	mgr2.refresh()
	await process_frame
	var hunter_status: Button = mgr2._detail.find_child("DetailStatus", true, false)
	if hunter_status != null:
		await _press(hunter_status)
		await process_frame
		_check(menu.status.visible and menu.status.unit_id == hunter_id and not mgr2.visible, "동료 [상태창 ▸] → 상태창")
		await _press(menu.status.find_child("BackToPeople", true, false))
		await process_frame
		_check(mgr2.visible and mgr2.tab == "hunter" and (mgr2.tables.hunter as CompanionTable).pick == hunter_id, "「◂ 목록으로」 → 동료 탭 · 같은 동료")
	# 6 키 · 2 키: 열기 · 바꾸기 · 닫기
	scene._close_selection()
	await process_frame
	await _key(KEY_2)
	_check(mgr2.visible and mgr2.tab == "residents", "2 → 영지민 탭")
	await _key(KEY_6)
	_check(mgr2.visible and mgr2.tab == "hunter" and mgr2.find_child("CompanionRow_" + hunter_id, true, false) != null and _rect(mgr2).has_point(_rect(mgr2.find_child("CompanionRow_" + hunter_id, true, false)).get_center()),
		"영지민 탭이 열린 채 6 → 동료 탭으로 바뀌고 동료 줄이 보임 (가려지지 않음)")
	await _key(KEY_6)
	_check(not mgr2.visible, "동료 탭에서 6 → 닫힘")
	await _key(KEY_6)
	_check(mgr2.visible and mgr2.tab == "hunter", "6 → 관리인이 있어도 동료 탭 바로")
	menu.open("inventory")  # 큰 창이 영주 동그라미 위를 덮으니 C 키 · 동그라미 대신 바로
	await process_frame
	_check(menu.window.visible and not mgr2.visible, "영주 메뉴 창을 열면 큰 창은 닫힘")
	await _key(KEY_6)
	_check(mgr2.visible and not menu.window.visible, "큰 창을 열면 영주 메뉴 창은 닫힘")
	await _test_hunter_side(scene, hunter_id)
	await _press(menu.lord_button)
	await process_frame
	await _key(KEY_ESCAPE)
	_check(not menu.is_open(), "Esc → 창 · 동그라미 접힘")


## 영주 메뉴 「동료」 = 카드 창 → 카드 = 장비창 (C-275)
func _test_companion_cards(scene: Control, mate: String, hunter_id: String) -> void:
	print("[동료 카드 창 C-275]")
	var menu: LordMenu = scene._lord_menu
	var mgr: ResidentManager = scene._manager
	var run: RunState = scene._run
	menu.close()
	await _key(KEY_6)
	_check(mgr.visible, "6 → 큰 창")
	menu.open("companions")  # 큰 창이 영주 탭을 덮으니 바로
	await process_frame
	await process_frame
	var tab: Button = menu.window.find_child("CompTab_hunter", true, false)
	_check(not mgr.visible and menu.window.visible and menu.expanded() and tab.button_pressed and menu.window.find_child("Card_" + hunter_id, true, false) != null
		and menu.window.find_child("Card_" + mate, true, false) == null, "큰 창을 연 채 「동료」 → 큰 창은 닫히고 카드 창, 관리인이 있어도 동료 탭부터")
	_check(Rect2(Vector2.ZERO, Vector2(1152, 648)).encloses(_rect(menu.window)), "카드 창이 화면 안 (%s)" % _rect(menu.window))
	var duty: OptionButton = menu.window.find_child("HunterDuty_" + hunter_id, true, false)
	await _press(duty)
	_check(not menu.status.visible and menu.window.visible, "낮 일 상자를 눌러도 장비창은 안 열림")
	if duty.get_popup().visible:
		duty.get_popup().hide()
	await process_frame
	await _press(menu.window.find_child("Card_" + hunter_id, true, false))
	await process_frame
	_check(menu.status.visible and not menu.window.visible and menu.status.unit_id == hunter_id and menu.status.mode == "weapon", "동료 카드 → 무기 고르기가 펼쳐진 장비창")
	await _press(menu.item_buttons.companions)
	await process_frame
	_check(menu.window.visible and not menu.status.visible, "장비창에서 「동료」 다시 → 카드 창")
	await _press(menu.window.find_child("Card_" + hunter_id, true, false))
	await process_frame
	menu.status.back()
	await process_frame
	await _press(menu.status.find_child("BackToPeople", true, false))
	await process_frame
	_check(menu.window.visible and not menu.status.visible and not mgr.visible, "정보 화면 「◂ 목록으로」 → 온 곳 (카드 창)")
	await _press(menu.window.find_child("CompTab_sup", true, false))
	await process_frame
	var mate_card: Button = menu.window.find_child("Card_" + mate, true, false)
	_check(mate_card != null and menu.window.find_child("Card_" + hunter_id, true, false) == null, "관리인 탭 → 관리인 카드만")
	if Units.exists(mate):
		await _press(mate_card)
		await process_frame
		_check(menu.status.visible and menu.status.unit_id == mate and menu.status.mode == "info", "관리인 카드 → 상태창 정보")
		await _press(menu.status.find_child("BackToPeople", true, false))
		await process_frame
		_check(menu.window.visible and (menu.window.find_child("CompTab_sup", true, false) as Button).button_pressed, "「◂ 목록으로」 → 보던 관리인 탭")
	await _press(menu.item_buttons.companions)
	await process_frame
	_check(not menu.window.visible and menu.expanded(), "카드 창에서 「동료」 다시 → 창만 닫힘")
	await _press(menu.item_buttons.companions)
	await process_frame
	_check((menu.window.find_child("CompTab_hunter", true, false) as Button).button_pressed and not run.menu_news().has("companions"), "다시 열면 동료 탭부터 · 새 동료 ● 사라짐")
	menu.close()
	await process_frame


## 상태창 (C-093): 무대 · 정보 · 장비 격자 (누르기 [장착] · 더블클릭 해제 · 은 무기) · 스킬 격자 (바꾸기 · 끌어 놓기 · 밤엔 막힘)
func _test_status_screen(scene: Control, spare: Dictionary) -> void:
	print("[상태창 C-093]")
	var menu: LordMenu = scene._lord_menu
	var run: RunState = scene._run
	var screen: StatusScreen = menu.status
	run.unequip("lord", "weapon")
	run.cards["lord"] = ["charm_eye", "blood_stab", "fang_bite", "blood_storm"]
	var known: Array[String] = []
	for skill: SkillData in run.lord_known():
		known.append(skill.id)
	run.lord_loadout.assign(known.slice(0, 3))  # 4칸 중 3칸만
	# 레벨 패 (C-144): 영주 동그라미 오른쪽, 늘 보임, 누르면 상태창
	menu.close()
	await process_frame
	var badge: LordLevel = scene.find_child("LordLevel", true, false) as LordLevel
	var badge_r: Rect2 = _rect(badge) if badge != null else Rect2()
	var lord_r: Rect2 = _rect(menu.lord_button)
	var lv: int = int(run.levels.get("lord", 1))
	_check(badge != null and badge.is_visible_in_tree() and badge_r.position.x >= lord_r.end.x and absf(badge_r.get_center().y - lord_r.get_center().y) <= 2.0
		and badge.level_label.text == "Lv %d" % lv, "영지 왼쪽 위: 영주 동그라미 오른쪽에 레벨 패 「Lv %d」 (%s · 동그라미 %s)" % [lv, badge_r, lord_r])
	_check(badge != null and badge.tooltip_text.contains("미라벨 Lv%d · 경험치 %d / %d" % [lv, int(run.exp.get("lord", 0)), run.exp_to_next(lv)]), "레벨 패 툴팁: %s" % (badge.tooltip_text if badge != null else "?"))
	await _click(badge_r.get_center())
	await process_frame
	_check(screen.visible and screen.unit_id == "lord", "레벨 패 누르기 → 영주 상태창")
	menu.close()
	run.seen_levels["lord"] = lv
	run.levels["lord"] = lv + 1  # 레벨업 뒤 처음 열기 → 오른 값 초록 깜빡임
	menu.open("status")
	await process_frame
	var lord_data: UnitData = load("res://data/units/lord.tres")
	var hp_up: int = lord_data.at_level(lv + 1).max_hp - lord_data.at_level(lv).max_hp
	var stats_box: Node = screen.find_child("StatusStats", true, false)
	_check(stats_box != null and _has_text(stats_box, "(+%d)" % hp_up) and int(run.seen_levels["lord"]) == lv + 1, "레벨업 뒤 처음 연 상태창: HP (+%d) 깜빡임 · 본 레벨 갱신" % hp_up)
	menu.close()
	menu.open("status")
	await process_frame
	stats_box = screen.find_child("StatusStats", true, false)
	_check(stats_box != null and not _has_text(stats_box, "(+"), "두 번째로 열면 깜빡임 없음")
	run.levels["lord"] = lv
	run.seen_levels["lord"] = lv
	menu.close()
	menu.expand()
	await process_frame
	await process_frame
	await _press(menu.item_buttons.status)
	await process_frame
	await process_frame
	var r: Rect2 = _rect(screen)
	_check(screen.visible and not menu.window.visible and r.size.x > r.size.y * 1.6 and r.position.x >= 0 and r.end.x <= 1152 and r.end.y <= 648,
		"영주 → 상태창: 가로 큰 창이 화면 안 (%s)" % r)
	_check(screen.find_child("StatusName", true, false) != null and screen.find_child("AwakenBig", true, false) != null and screen.find_child("StatusStats", true, false) != null
		and screen.find_child("ExpBar", true, false) != null and screen.find_child("StatusDetails", true, false) != null, "오른쪽 정보: 이름 · 능력치 · 경험치 · 자세히 · [영주 각성]")
	_check(_small_text(screen) == "", "상태창 글은 13 아래로 없음 (%s)" % _small_text(screen))
	var shown: int = screen.circles.filter(func(c: Button) -> bool: return c.visible).size()
	_check(shown == 5 and screen.circles[4].disabled and screen.circles[3].text == "+" and (screen.slot_buttons.weapon as Button).text == "+",
		"무대: 스킬 동그라미 4개 + 5번째 자물쇠, 빈 칸 「+」, 빈 무기 칸 「+」")
	# 장비 격자
	var attack: int = run.lord_view().attack
	await _press(screen.slot_buttons.weapon)
	await process_frame
	var cell: Button = screen.find_child("Gear_%d" % int(spare.uid), true, false)
	_check(screen.mode == "weapon" and screen.find_child("GearGrid", true, false) != null and cell != null, "무기 칸 → 오른쪽이 무기 격자")
	var grid_r: Rect2 = _rect(screen)
	_check(screen.find_child("StatusStats", true, false) != null and screen.find_child("ExpBar", true, false) != null and screen.find_child("StatusName", true, false) == null
		and screen.find_child("AwakenBig", true, false) == null and grid_r.end.y <= 648 and grid_r.size.y <= r.size.y + 1.0,
		"격자 모드에도 능력치 줄 · 경험치 막대 (이름 · 각성 버튼은 숨김), 창 크기 그대로 (%s → %s)" % [r, grid_r])
	await _press(cell)
	await process_frame
	var act: Button = screen.find_child("GridAction", true, false)
	var compare: RichTextLabel = screen.find_child("CompareText", true, false)
	_check(act != null and act.text == "장착" and compare != null and compare.text.contains("공격 %d →" % attack), "한 번 누르기 → 비교 상자 「공격 %d → …」 + [장착]" % attack)
	await process_frame
	_check(_rect(screen).size.y <= r.size.y + 1.0 and _rect(act).end.y <= _rect(screen).end.y, "능력치 줄 + 격자 + 비교 상자가 창 안에 들어감 (C-144, %s)" % _rect(screen))
	await _press(act)
	await process_frame
	_check(run.equipped_gear("lord", "weapon") == spare and run.lord_view().attack > attack and (screen.slot_buttons.weapon as Button).text != "+", "[장착] → 낌, 공격 %d → %d" % [attack, run.lord_view().attack])
	var dbl := InputEventMouseButton.new()
	dbl.button_index = MOUSE_BUTTON_LEFT
	dbl.pressed = true
	dbl.double_click = true
	(screen.find_child("Gear_%d" % int(spare.uid), true, false) as Button).gui_input.emit(dbl)
	await process_frame
	_check(run.equipped_gear("lord", "weapon").is_empty() and (screen.slot_buttons.weapon as Button).text == "+", "낀 무기 더블클릭 → 해제, 무기 칸 「+」")
	var silver: Dictionary = run.add_gear("iron_blade")
	silver.element = "silver"
	screen.refresh()
	await process_frame
	var silver_cell: Button = screen.find_child("Gear_%d" % int(silver.uid), true, false)
	_check(silver_cell != null and silver_cell.modulate.a < 1.0 and silver_cell.tooltip_text.contains("은 무기") and not run.equip("lord", int(silver.uid)), "은 무기: 영주 창에선 흐림 + 못 낌")
	await _key(KEY_ESCAPE)
	_check(screen.visible and screen.mode == "info", "Esc → 격자에서 정보로 (창은 그대로)")
	# 스킬 격자
	await _press(screen.circles[0])
	await process_frame
	var off_id: String = known[4]
	var old0: String = run.lord_equipped()[0]
	_check(screen.mode == "skill" and screen.find_child("SkillGrid", true, false) != null and screen.find_child("Skill_" + off_id, true, false) != null, "찬 스킬 동그라미 → 배운 스킬 격자")
	await _press(screen.find_child("Skill_" + off_id, true, false))
	await process_frame
	act = screen.find_child("GridAction", true, false)
	_check(act != null and act.text == "장착", "안 낀 스킬 → [장착]")
	await _press(act)
	await process_frame
	_check(run.lord_equipped()[0] == off_id and not run.lord_equipped().has(old0), "[장착] → 누른 동그라미의 스킬과 바뀜 (%s → %s)" % [old0, off_id])
	var battle_ids: Array = run.battle_skills(load("res://data/units/lord.tres")).map(func(s: SkillData) -> String: return s.id)
	_check(battle_ids.has(off_id) and not battle_ids.has(old0), "낮에 바꾼 스킬이 다음 전투 스킬에 그대로")
	var drop_id: String = known[5]
	screen.circle_drop(3, {"skill": drop_id})
	_check(run.lord_equipped().size() == 4 and run.lord_equipped()[3] == drop_id, "격자 스킬을 빈 동그라미로 끌어 놓기 → 들어감")
	var second: String = run.lord_equipped()[1]
	screen.circle_drop(3, {"skill": second})
	_check(run.lord_equipped()[3] == second and run.lord_equipped()[1] == drop_id, "동그라미끼리 끌기 → 자리 바꿈")
	(screen.find_child("Skill_" + drop_id, true, false) as Button).gui_input.emit(dbl)
	await process_frame
	_check(not run.lord_equipped().has(drop_id), "낀 스킬 더블클릭 → 해제")
	run.departed = true
	run.night_done = false
	_check(not run.place_lord_skill(drop_id, 0) and not run.set_lord_equip(drop_id, true), "밤 사냥 중엔 스킬을 못 바꿈")
	run.departed = false
	await _key(KEY_ESCAPE)
	await _key(KEY_ESCAPE)
	_check(not menu.is_open(), "Esc 두 번 → 정보 → 다 접힘")
	await _key(KEY_C)


## 버튼을 실제로 클릭 (스크롤 안에 있으면 먼저 보이게 굴림)
## 영주 집 도로망에서 이어 까는 도로 (지도 기준 칸, C-052)
func _road(t: TerritoryLogic, from: Vector2i, to: Vector2i) -> void:
	t.lay_roads(TerritoryLogic.road_line(_o + from, _o + to))


func _press(button: Button) -> void:
	var text: String = button.text
	var id: String = String(button.name)
	var node: Node = button.get_parent()
	while node != null and not node is ScrollContainer:
		node = node.get_parent()
	if node != null:
		(node as ScrollContainer).ensure_control_visible(button)
		await process_frame
		await process_frame
		if not is_instance_valid(button):  # 그 사이 창을 새로 그림 → 같은 버튼을 다시 찾음
			for b: Node in current_scene.find_children("*", "Button", true, false):
				if (b as Button).text == text and (id.begins_with("@") or String(b.name) == id) and (b as Button).is_visible_in_tree() and not b.is_queued_for_deletion():
					button = b
					break
	await _click(button.global_position + button.size / 2.0)


## 창 안(하위 노드 포함)에서 글자가 이것으로 시작하는 버튼
func _find_exact(parent: Node, text: String) -> Button:
	for child in parent.get_children():
		if child is Button and (child as Button).text == text:
			return child
		var found: Button = _find_exact(child, text)
		if found != null:
			return found
	return null


## 13보다 작은 글자 하나 (없으면 "", ★ 표시는 빼고, C-221)
func _small_text(parent: Node) -> String:
	for node: Node in parent.find_children("*", "Control", true, false):
		if (node is Label or node is Button) and (node as Control).is_visible_in_tree() and String(node.get("text")).replace("★", "") != "" and (node as Control).get_theme_font_size("font_size") < 13:
			return String(node.get("text"))
	return ""


func _has_text(parent: Node, part: String) -> bool:
	for child in parent.get_children():
		if child.is_queued_for_deletion():
			continue
		if (child is Label and (child as Label).text.contains(part)) or (child is Button and (child as Button).text.contains(part)):
			return true
		if _has_text(child, part):
			return true
	return false


## C-326: 공사 줄 ▲ ▼ 한 칸씩 (진짜 클릭). 나무 하나 (corner)가 이미 줄에 있음. 끝나면 줄을 원래대로
func _queue_moves(scene: Control, t: TerritoryLogic, corner: Vector2i) -> void:
	var kept: Array[Dictionary] = t.clear_jobs.duplicate()
	var add := func(key: String, kind: String) -> void:
		t.clear_jobs.append({"key": key, "cell": corner, "ruin": "", "kind": kind, "order": t.site_seq, "min": 60.0, "work_min": 0.0, "blocked": false})
		t.site_seq += 1
	add.call("q_ruin", "ruin")
	for i in 3:
		add.call("q_r%d" % i, "R")
	add.call("q_ruin2", "ruin")
	var tree: String = String(kept[0].key)
	var keys := func() -> Array: return t.work_queue().filter(func(i: Dictionary) -> bool: return i.kind == "clear").map(t.work_key)
	scene._selected_uid = int(t.buildings.filter(func(b: Dictionary) -> bool: return b.id == "carpenter")[0].uid)
	scene._side_view = ""
	scene._refresh()
	await process_frame
	await process_frame
	var press := func(at: int, node: String) -> void:
		var button: Button = scene._side.find_child("WorkQueue", true, false).get_child(at).get_node(node)
		scene._select_scroll.ensure_control_visible(button)
		await process_frame
		await _press(button)
		for f in 3:
			await process_frame
	var rows: Array = scene._queue_rows()
	var first: int = rows.size() - 4  # 나무 · 잔해 · 돌 × 3 · 잔해
	_check(rows[first + 2].items.size() == 3, "돌 셋은 한 줄")
	var box: Node = scene._side.find_child("WorkQueue", true, false)
	_check((box.get_child(0).get_node("Up") as Button).disabled and (box.get_child(rows.size() - 1).get_node("Down") as Button).disabled, "맨 위 ▲ · 맨 아래 ▼는 못 누름")
	await press.call(first + 3, "Up")
	_check(keys.call() == [tree, "q_ruin", "q_ruin2", "q_r0", "q_r1", "q_r2"], "▲ → 돌 묶음 한 줄을 통째로 넘어 한 칸 위 (%s)" % [keys.call()])
	await press.call(first + 2, "Down")
	_check(keys.call() == [tree, "q_ruin", "q_r0", "q_r1", "q_r2", "q_ruin2"], "▼ → 한 칸 아래 (%s)" % [keys.call()])
	await press.call(first + 2, "Up")
	_check(keys.call() == [tree, "q_r0", "q_r1", "q_r2", "q_ruin", "q_ruin2"], "묶음 ▲ → 셋이 같이 (%s)" % [keys.call()])
	(scene._side.find_child("WorkQueue", true, false).get_child(first + 1).get_child(0) as Button).pressed.emit()
	await process_frame
	_check(scene._queue_rows().size() == rows.size() + 2, "묶음 펼침 → 셋 다 한 줄씩")
	await press.call(first + 1, "Down")
	_check(keys.call() == [tree, "q_r1", "q_r0", "q_r2", "q_ruin", "q_ruin2"] and scene._queue_rows().size() == rows.size() + 2, "펼친 묶음 안에서도 한 칸, 펼친 채로 (%s)" % [keys.call()])
	(scene._side.find_child("WorkQueue", true, false).get_child(first + 1).get_child(0) as Button).pressed.emit()
	await process_frame
	_check(scene._queue_rows().size() == rows.size(), "첫 줄 ▴ → 접힘")
	t.clear_jobs.assign(kept)
	scene._queue_open_groups.clear()
	scene._selected_uid = 0
	scene._refresh()
	await process_frame


## C-314: 감옥 [피 뽑기] → 화면 가득 컷신 (시계 멈춤) · 클릭 · Esc로 닫히고 감옥 창은 그대로 · 건강 20이면 포로가 줄어듦
func _drain_cutscene(scene: Control) -> void:
	var castle: CastleLogic = scene._t.castle
	castle.add_prisoner("bandit")
	castle.add_prisoner("bandit")
	castle.prisoners[-1].health = 20
	scene._refresh()
	await process_frame
	var buttons: Array = scene._side.find_children("*", "Button", true, false).filter(func(b: Button) -> bool: return b.text == "피 뽑기" and not b.disabled)
	_check(buttons.size() == 2 and (buttons[1] as Button).tooltip_text.contains("이번에 뽑으면 죽어요") and not (buttons[0] as Button).tooltip_text.contains("죽어요"), "피 뽑기 버튼 둘 (%d) · 건강 20인 포로만 「이번에 뽑으면 죽어요」" % buttons.size())
	var blood: int = scene._t.blood
	var count: int = castle.prisoners.size()
	(buttons[0] as Button).pressed.emit()
	await process_frame
	await process_frame
	var cut: Node = scene.find_child("DrainScene", true, false)
	var minute: float = scene._minute
	for i in 10:
		await process_frame
	_check(cut != null and scene._t.blood == blood + 2 and scene._minute == minute, "[피 뽑기] → 컷신이 뜨고 피 +2 · 컷신 동안 시계 멈춤")
	await _click(Vector2(500, 300))
	await process_frame
	await process_frame
	_check(not is_instance_valid(scene._cutscene) and scene._side_view == "prison" and castle.prisoners.size() == count, "클릭 한 번 → 컷신 끝 · 감옥 창 그대로")
	buttons = scene._side.find_children("*", "Button", true, false).filter(func(b: Button) -> bool: return b.text == "피 뽑기" and not b.disabled)
	(buttons[-1] as Button).pressed.emit()
	await process_frame
	await process_frame
	_check(is_instance_valid(scene._cutscene) and castle.prisoners.size() == count - 1 and bool(castle.last_drain.dead), "건강 20인 포로를 뽑으면 포로가 줄고 마지막 컷신")
	await _key(KEY_ESCAPE)
	await process_frame
	await process_frame
	_check(not is_instance_valid(scene._cutscene) and scene._side_view == "prison", "Esc → 컷신 끝 · 감옥 창 그대로")
	for p: Dictionary in castle.prisoners.duplicate():  # 뒤 검사에 포로 하나만 남게
		if castle.prisoners.size() > 1:
			castle.prisoners.erase(p)
	scene._refresh()
	await process_frame


func _find_button(parent: Node, prefix: String) -> Button:
	for child in parent.get_children():
		if child.is_queued_for_deletion():
			continue
		if child is Button and (child as Button).text.begins_with(prefix):
			return child
		var found: Button = _find_button(child, prefix)
		if found != null:
			return found
	return null


## 16픽셀로 성 가운데 (옛 20×20 분지가 왼쪽 할 일 창·오른쪽 선택 창 사이에 다 보임)
func _view16(grid: Control) -> void:
	grid.zoom_px = 16.0
	grid.focus_cell(grid.scene._t.castle_center())
	await process_frame


## C-014: 오늘 새벽 목욕한 혈족이 지도에서 갈림길 → 목욕탕으로 걸어감, 동료 창에 혈족 기분
func _test_blood_bath(scene: Control) -> void:
	print("[C-014 피의 목욕탕]")
	var t: TerritoryLogic = scene._t
	var gate: Vector2 = Vector2(t.logistics.door(Logistics.CASTLE)) + Vector2(0.5, 0.5)
	var spot: Vector2i = Vector2i(-1, -1)
	for r in range(4, 30):  # 갈림길 근처 3×3 빈 땅
		for dy in range(-r, r + 1):
			for dx in [-r, r]:
				var p := Vector2i(gate) + Vector2i(dx, dy)
				var ok: bool = true
				for y in 3:
					for x in 3:
						if t.ground(p + Vector2i(x, y)) != ".":
							ok = false
				if ok:
					spot = p
					break
			if spot.x >= 0:
				break
		if spot.x >= 0:
			break
	t.buildings.append({"uid": t.next_uid, "id": "blood_bath", "pos": spot, "days_left": 0, "assigned": "", "level": 1, "upgrading": false})
	t.next_uid += 1
	t.logistics.dirty = true
	var run: RunState = scene._run
	var kin_id: String = "hunter"
	if not run.roster().has(kin_id):  # 0일엔 동료가 없음: 리라를 합류시킨 것으로
		run.night_index = maxi(run.night_index, 3)
		run.recruited.append(kin_id)
	run.kin.append(kin_id)
	run.sync_companions_to_territory()
	t._kin_baths([] as Array[String])
	t._kin(kin_id).bath_at = t.day * 1440 + 360  # 오늘 새벽
	scene._minute = TerritoryHud.DAY_START + 1.0
	await process_frame
	await process_frame
	_check(scene._people._spots.has("k:" + kin_id), "목욕하러 가는 혈족이 지도에 보임")
	scene._select_person("k:" + kin_id)
	await process_frame
	var kin_mgr: ResidentManager = scene._manager
	_check(kin_mgr.visible and kin_mgr.tab == "sup" and _find_label(kin_mgr._detail, "혈족 기분") != null, "지도의 혈족 → 관리인 탭 · 상세에 혈족 기분 줄")
	scene._close_selection()


func _find_label(parent: Node, part: String) -> Label:
	for child in parent.get_children():
		if child is Label and (child as Label).text.contains(part):
			return child
		var found: Label = _find_label(child, part)
		if found != null:
			return found
	return null


## C-017: 영주 걷기 · 카메라 · 햇빛 · 사건 "!" → 파티 고르기 → 전투 화면 (맨 끝: 화면이 바뀜)
func _test_lord_walk(scene: Control) -> void:
	print("[C-017 영주 걷기 · 햇빛 · 영지 사건 전투]")
	var t: TerritoryLogic = scene._t
	scene._portal_box.visible = false
	scene._report_box.visible = false
	scene._speed = 0
	var gate: Vector2i = t.logistics.door(Logistics.CASTLE)
	t.lord_cell = gate
	scene._lord_draw = Vector2(gate) + Vector2(0.5, 0.5)
	scene._lord_path.clear()
	scene._grid.focus_cell(Vector2(0, 0))
	_check(scene._look_free, "경고로 다른 데를 보면 따라가기 멈춤")
	Input.action_press("move_down")
	await create_timer(0.6).timeout
	Input.action_release("move_down")
	await create_timer(0.3).timeout
	_check(t.lord_cell.y > gate.y and not scene._look_free, "S(move_down) → 영주가 걸음 (%s → %s) + 카메라가 다시 영주에게" % [gate, t.lord_cell])
	await create_timer(0.5).timeout
	_check(scene._grid.cell_to_screen(scene._lord_draw).distance_to(scene._grid.size / 2.0) < 24.0, "카메라가 영주를 가운데로 따라감")
	var goal: Vector2i = t.lord_cell + Vector2i(4, 1)
	await _click(scene._grid.global_position + scene._grid.cell_to_screen(Vector2(goal) + Vector2(0.5, 0.5)), MOUSE_BUTTON_RIGHT)
	_check(not scene._lord_path.is_empty() or scene._lord_dir != Vector2i.ZERO, "땅 오른쪽 클릭 → 길을 따라 걸어감")
	await create_timer(2.0).timeout
	_check(t.lord_cell == goal, "그 자리에 도착 (%s)" % t.lord_cell)
	# 햇빛: 성에서 먼 곳
	var far: Vector2 = t.castle_center() + Vector2(0, 30)
	scene._lord_draw = far
	scene._sun_check()
	var hp: float = scene._run.lord_hp_ratio()
	scene._t.minute += 10
	scene._sun_check()
	_check(scene._lord_burning and is_equal_approx(scene._run.lord_hp_ratio(), hp - 0.1), "그늘 밖 10분 → HP −10%% (%.2f → %.2f), 연기·화면 가장자리" % [hp, scene._run.lord_hp_ratio()])
	scene._run.hp.clear()
	scene._lord_draw = Vector2(gate) + Vector2(0.5, 0.5)
	scene._sun_check()
	_check(not scene._lord_burning, "성 그림자로 돌아오면 멈춤")
	# 사건 → 닿으면 파티 고르기 → 전투 화면
	t.start_battle_event("wolves" if not t.battle_kinds_possible().has("wolves") else "wolves")
	if t.battle_event.is_empty():
		t.castle.add_prisoner("bandit")
		t.start_battle_event("jailbreak")
	var ev: Vector2i = t.battle_event_cell()
	_check(ev.x >= 0, "사건이 지도에 \"!\" (%s)" % t.battle_event.get("text", ""))
	t.lord_cell = ev + Vector2i(1, 0)
	scene._lord_draw = Vector2(t.lord_cell) + Vector2(0.5, 0.5)
	scene._on_lord_step()
	var fight: Button = _find_button(scene._portal_box, "싸운다")
	_check(scene._portal_box.visible and fight != null, "닿으면 동료 고르기 창")
	var checks: Array = scene._portal_box.find_children("*", "CheckBox", true, false)
	_check(checks.filter(func(c: CheckBox) -> bool: return c.button_pressed).size() <= t.rules.battle_party_max, "동료 최대 %d명" % t.rules.battle_party_max)
	var minute: int = t.minute
	await process_frame  # 새로 만든 창이 자리를 잡을 때까지
	await process_frame
	var gs: Node = get_root().get_node("GameState")
	await _press(fight)
	_check(gs.territory_battle and gs.field_encounter != null and gs.field_encounter.title.contains("일 낮"), "「싸운다」 → 영지 전투 준비 (%s)" % (gs.field_encounter.title if gs.field_encounter != null else "없음"))
	for i in 5:
		await process_frame
	_check(current_scene != null and current_scene.scene_file_path == GameState.BATTLE_SCENE, "전투 화면으로 (%s)" % (current_scene.scene_file_path if current_scene != null else "없음"))
	_check(t.minute == minute, "전투 동안 낮 시계 멈춤")
	# 이긴 척: 적을 모두 쓰러뜨리고 결과 → 「확인」 (영지로)
	var battle: Node = current_scene
	for unit in battle._logic.units:
		if unit.team == BattleUnit.Team.ENEMY:
			unit.hp = 0
	var prisoners: int = gs.run.territory.castle.prisoners.size()
	var helped: int = 1 if gs.run.territory.battle_event.has("helper") else 0  # 도운 영지민은 50%
	for i in 10:  # 화면이 끝난 것을 알아채고 결과 창을 띄울 때까지
		await process_frame
	var back: Button = battle.find_child("ResultOk", true, false)
	_check(back != null and back.text == "영지로 돌아갑니다" and not gs.territory_battle and gs.run.territory.battle_event.is_empty(), "이김 → 사건 끝 + 「영지로 돌아갑니다」")
	_check(gs.run.territory.castle.prisoners.size() == prisoners + helped, "탈옥: 포로 그대로 + 도운 영지민(%d)도 감옥 (%d → %d)" % [helped, prisoners, gs.run.territory.castle.prisoners.size()])
	await _press(back)
	for i in 5:
		await process_frame
	_check(current_scene.scene_file_path == GameState.TERRITORY_SCENE and current_scene._t.minute == minute, "영지로 돌아옴, 낮 시계는 그 시각부터")


## C-018: 보라 늪 · 마녀의 집 — 3일 전엔 못 들어감, 3일엔 문 앞에 닿으면 마녀 창 (시계 멈춤) → 상점에서 사기 → 떠나기
func _test_witch_hut(scene: Control) -> void:
	print("[C-018 보라 늪 · 마녀의 집]")
	var t: TerritoryLogic = scene._t
	var run: RunState = scene._run
	scene._portal_box.visible = false
	scene._report_box.visible = false
	scene._speed = 1
	var door: Vector2i = t.map.witch_door()
	var start: Vector2i = door + Vector2i(1, 3)
	while not t.logistics.lord_walkable(start) and start.y < door.y + 8:
		start += Vector2i(0, 1)
	var saved_day: int = t.day
	t.day = 2
	t.lord_cell = t.logistics.door(Logistics.CASTLE) + Vector2i(0, 1)
	scene._lord_draw = Vector2(t.lord_cell) + Vector2(0.5, 0.5)
	scene._lord_walk_to(door)
	_check(scene._lord_path.is_empty() and scene._prompt.text.contains("아직 길이 보이지 않는다"), "2일: 마녀 집을 눌러도 짙은 안개 (%s)" % scene._prompt.text)
	t.day = 3
	t.gold = 100
	t.lord_cell = start
	scene._lord_draw = Vector2(start) + Vector2(0.5, 0.5)
	scene._lord_walk_to(t.map.witch_rect().position)  # 집을 누르면 문 앞으로
	_check(not scene._lord_path.is_empty() and scene._lord_path[-1] == door, "3일: 집을 오른쪽 클릭 → 문 앞까지 길 (%d칸)" % scene._lord_path.size())
	for i in 40:
		await create_timer(0.1).timeout
		if scene._witch.visible:
			break
	_check(scene._witch.visible and t.lord_cell == door, "문 앞에 닿으면 마녀 창")
	var minute: float = scene._minute
	await create_timer(0.5).timeout
	_check(scene._minute == minute, "마녀 창이 떠 있는 동안 시계 멈춤")
	_check(t.in_shade(scene._lord_draw) and not scene._lord_burning, "늪 안은 그늘 (햇빛 없음)")
	var shop: Button = _find_button(scene._witch, "상점")
	await _press(shop)
	await process_frame
	var buy: Button = _find_button(scene._witch, "금화 20")
	_check(buy != null, "상점: 치유 물약 금화 20 버튼")
	if buy != null:
		await _press(buy)
	await process_frame
	_check(run.inventory.get("witch_heal", 0) >= 1 and t.gold == 80, "치유 물약 · 금화 −20 (영지 금화 %d)" % t.gold)
	await _key(KEY_ESCAPE)
	_check(not scene._witch.visible, "Esc → 마녀 창 닫힘")
	await _key(KEY_E)
	_check(scene._witch.visible, "문 앞에서 E → 다시 마녀 창")
	await _press(_find_button(scene._witch, "떠나기"))
	_check(not scene._witch.visible, "「떠나기」 → 닫힘")
	# 같은 틀의 동료 고르기 창에서 Enter는 「포탈 예」가 아님 (C-017 버그)
	scene._open_modal("시험 창")
	_check(scene._modal_kind == "modal", "동료 고르기·게임 오버 창은 Enter로 포탈 출발하지 않음")
	scene._portal_box.visible = false
	t.day = saved_day
	scene._speed = 0


## 시험용: 빈 땅 칸들에 숲을 심음 (지도 글자를 바꾸고 길찾기 · 그림을 다시)
func _plant(t: TerritoryLogic, cells: Array) -> void:
	for c: Vector2i in cells:
		var row: String = t.map.rows[c.y]
		t.map.rows[c.y] = row.substr(0, c.x) + "F" + row.substr(c.x + 1)
	t.logistics.dirty = true
	t.ground_rebuild = true


## C-059 3장: 도구 바 「철거」 → 나무 칸 클릭 한 번 → 바로 빈 땅 + 나무 2
## C-236: 앞줄 그림의 칠해진 도트가 몸 다섯 점 중 셋 이상을 덮을 때만 가려짐 (그림 네모의 빈 모서리는 아님)
func _test_body_covered(scene: Control) -> void:
	print("[C-236 사람은 몸이 정말 가려질 때만 흐려짐]")
	var layer: GDScript = (scene.get_script() as GDScript).PeopleLayer
	var cs: float = 32.0
	var art: float = cs / MapGrid.ART_CELL
	var tree: Texture2D = PixelArt.td_object("tree")
	var house: Texture2D = PixelArt.td_building("carpenter")
	_check(tree != null and house != null, "나무 · 건축소 그림이 있음")
	if tree == null or house == null:
		return
	var tree_rect := Rect2(Vector2(200, 100), Vector2(tree.get_size()) * art)
	var sprites: Array[Dictionary] = [{"rect": tree_rect, "foot": Rect2(Vector2(5, 5), Vector2(2, 2)), "tex": tree, "key": 1}]
	var behind_at := Vector2(5.5, 6.0)  # 발이 나무 바닥줄 (7)보다 위 = 뒤
	# 빈 모서리: 나무 그림 네모 왼쪽 위 구석 (투명)에 몸이 선 자리
	var corner: Vector2 = tree_rect.position + Vector2(10, 26 * cs / 16.0)
	_check(not PixelArt.opaque_at(tree, Vector2(1, 1)), "나무 그림 왼쪽 위 구석은 투명")
	_check(not layer.body_covered(sprites, behind_at, corner, cs, art), "나무 그림의 빈 모서리에 선 사람은 안 가려짐 (투명도 1)")
	var trunk: Vector2 = Vector2(tree_rect.get_center().x, tree_rect.end.y - 4.0)
	_check(layer.body_covered(sprites, behind_at, trunk, cs, art), "나무 바로 뒤 (줄기 · 잎 한가운데)는 가려짐 (0.65)")
	_check(not layer.body_covered(sprites, Vector2(5.5, 8.0), trunk, cs, art), "나무보다 앞줄에 서면 안 가려짐")
	var house_rect := Rect2(Vector2(400, 100), Vector2(house.get_size()) * art)
	var walls: Array[Dictionary] = [{"rect": house_rect, "foot": Rect2(Vector2(10, 5), Vector2(4, 4)), "tex": house, "key": 2}]
	var wall_spot := Vector2(house_rect.get_center().x, house_rect.end.y - house_rect.size.y * 0.25)
	_check(layer.body_covered(walls, Vector2(11.5, 6.0), wall_spot, cs, art), "건물 벽 바로 뒤에 선 사람은 가려짐 (0.65)")
	_check(layer.BEHIND_ALPHA == 0.65 and layer.FADE_SECONDS == 0.25, "투명도 0.65 · 0.25초에 걸쳐")
	_check(layer.body_covered(sprites, behind_at, corner, cs, art) == layer.body_covered(sprites, behind_at, corner, cs * 1.0, art), "몸은 발 자리에서 잰 18 × 25 도트라 영지민 · 동료 (시트 칸 크기)와 상관없이 같은 결과")


func _test_fell(scene: Control) -> void:
	print("[C-059 철거 클릭]")
	var grid: Control = scene._grid
	await _view16(grid)
	var t: TerritoryLogic = scene._t
	var mid: Vector2i = grid.screen_to_cell(grid.size / 2.0)
	var corner: Vector2i = Vector2i(-1, -1)
	for r in range(0, 12):  # C-025: 마을 터엔 숲이 없음 → 빈 2×2에 숲을 심어 둠
		for dy in range(-r, r + 1):
			for dx in range(-r, r + 1):
				var c: Vector2i = mid + Vector2i(dx, dy)
				if posmod(c.x, 2) != 0 or posmod(c.y, 2) != 0:  # 나무 하나 = 짝수 2×2칸 (C-234)
					continue
				var cells: Array[Vector2i] = [c, c + Vector2i(1, 0), c + Vector2i(0, 1), c + Vector2i(1, 1)]
				if corner.x < 0 and cells.all(func(q: Vector2i) -> bool: return t.ground(q) == "." and t.building_at(q).is_empty()):
					corner = c
					_plant(t, cells)
	_check(corner.x >= 0 and t.ground(corner) == "F", "화면 안에 나무 칸 (%s)" % corner)
	if corner.x < 0:
		return
	# 철거 클릭 (C-059 3장): 나무 칸 한 번 클릭 → 바로 빈 땅 + 나무 2. 드래그 · 벌목 · 채석 도구 없음
	scene._tabs.open("build")
	await process_frame
	_check(not scene._hud._tool_buttons.has("fell") and not scene._hud._tool_buttons.has("mine"), "벌목 · 채석 도구 없음 (C-059)")
	await _press(scene._hud._tool_buttons["demolish"])
	_check(not (scene._hud._tool_buttons["road"] as Button).button_pressed, "철거를 고르면 철거만 눌림 (C-180)")
	_check(scene._mode == scene.Mode.DEMOLISH and (scene._hud._tool_buttons["demolish"] as Button).button_pressed, "「철거」 누름 → 철거 도구")
	_check(scene._prompt.text == "" and (scene._hud._tool_buttons["demolish"] as Button).tooltip_text == "", "철거 도구를 쥐어도 안내 글 · 툴팁 없음 (C-115, %s)" % scene._prompt.text)
	var wood_was: int = t.wood
	var at_corner: Vector2 = grid.global_position + grid.cell_to_screen(Vector2(corner) + Vector2(0.5, 0.5))
	await _click(at_corner)
	_check(t.ground(corner) == "F" and not t.clear_job_at(corner).is_empty() and scene._prompt.text.contains("치울 곳"), "나무 칸 클릭 → 치울 곳 표시 (아직 나무, C-153: %s)" % scene._prompt.text)
	_check(t.place_block_reason("hovel", corner).contains("치우는 중"), "치울 곳 위엔 못 지음 (%s)" % t.place_block_reason("hovel", corner))
	await _click(grid.global_position + grid.cell_to_screen(Vector2(corner) + Vector2(1.5, 1.5)))
	_check(t.clear_job_at(corner).is_empty(), "같은 나무의 다른 칸을 클릭 → 표시 취소 (C-234)")
	await _drag(at_corner, grid.global_position + grid.cell_to_screen(Vector2(corner) + Vector2(1.5, 1.5)), MOUSE_BUTTON_LEFT)
	_check(t.clear_jobs.size() == 1, "끌기 → 사각형 안 나무 하나 표시 (%d)" % t.clear_jobs.size())
	_check(scene._queue_name(t.work_queue().filter(func(i: Dictionary) -> bool: return i.kind == "clear")[0]) == "나무", "공사 줄 이름 「나무」 (C-234)")
	await _queue_moves(scene, t, corner)
	if t.book.builders().is_empty():
		t.book.add_builder()
	scene._minute += 240  # 건축공이 걸어가 나무 하나 60분
	scene._run_hours()
	_check(t.clear_jobs.is_empty() and t.ground(corner) == "." and t.ground(corner + Vector2i(1, 1)) == "." and t.wood >= wood_was + 4, "건축공이 다 치움 → 네 칸 빈 땅 · 나무 +4 (%d → %d)" % [wood_was, t.wood])
	_check(scene._events.any(func(l: String) -> bool: return l.contains("치울 곳을 다 치웠습니다")), "줄이 비면 사건 기록 한 줄 「치울 곳을 다 치웠습니다」")
	# 건물 이동 (C-072): 건물 창 「이동」 → 빈 땅 클릭 = 바로 (확인 창 없음) · Esc = 그대로
	scene._set_mode(scene.Mode.SELECT)
	var mv: Dictionary = {}
	for x: Dictionary in t.buildings:
		if x.days_left == 0 and mv.is_empty():
			mv = x
	_check(not mv.is_empty(), "옮길 건물 있음")
	if not mv.is_empty():
		var mv_from: Vector2i = mv.pos
		var open_move := func() -> Button:
			scene._selected_uid = int(mv.uid)
			scene._side_view = ""
			scene._refresh()
			await process_frame
			return scene._select_foot.find_child("MoveButton", true, false) as Button  # 맨 아래 고정 줄 (C-181)
		var move_button: Button = await open_move.call()
		_check(move_button != null and not move_button.disabled and move_button.get_parent().find_child("DemolishButton", false, false) != null, "건물 창 「이동」 버튼 (「철거」 옆)")
		await _press(move_button)
		_check(scene._mode == scene.Mode.MOVE and scene._selected_uid == 0 and root.find_child("ConfirmPanel", true, false) == null and scene._prompt.text.contains("옮기기"), "「이동」 → 옮기기 도구, 건물 창 닫힘 (%s)" % scene._prompt.text)
		await _key(KEY_ESCAPE)
		_check(scene._mode == scene.Mode.SELECT and mv.pos == mv_from, "Esc = 취소, 건물 그대로")
		var spot := Vector2i(-1, -1)
		var msize: Vector2i = TerritoryLogic.building_data(mv.id).size
		for r in range(3, 14):
			for dy in range(-r, r + 1):
				for dx in range(-r, r + 1):
					var c: Vector2i = corner + Vector2i(dx, dy)
					if spot.x < 0 and not Rect2i(mv_from, msize).intersects(Rect2i(c, msize)) and t.move_block_reason(int(mv.uid), c) == "":
						spot = c
		_check(spot.x >= 0, "화면 안에 옮길 빈 땅 (%s)" % spot)
		move_button = await open_move.call()
		await _press(move_button)
		var tree_cell := Vector2i(-1, -1)
		for dy in range(-6, 7):
			for dx in range(-6, 7):
				if tree_cell.x < 0 and t.ground(corner + Vector2i(dx, dy)) in ["F", "R"]:
					tree_cell = corner + Vector2i(dx, dy)
		if tree_cell.x >= 0:
			await _click(grid.global_position + grid.cell_to_screen(Vector2(tree_cell) + Vector2(0.5, 0.5)))
			_check(mv.pos == mv_from and scene._mode == scene.Mode.MOVE and scene._prompt.text.contains("못 옮김"), "나무 칸 클릭 → 못 옮김, 도구는 쥔 채 (%s)" % scene._prompt.text)
		if spot.x >= 0:
			var gold_mv: int = t.gold
			await _click(grid.global_position + grid.cell_to_screen(Vector2(spot) + Vector2(0.3, 0.3)))
			_check(mv.pos == spot and t.gold == gold_mv and root.find_child("ConfirmPanel", true, false) == null, "빈 땅 클릭 → 바로 옮김 · 무료 · 확인 창 없음 (%s → %s)" % [mv_from, mv.pos])
			_check(scene._mode == scene.Mode.SELECT and scene._selected_uid == int(mv.uid), "옮긴 뒤 그 건물 창이 다시 열림")
	# 건물 철거 (C-071): 확인 창 → 아니오면 그대로 · 예면 헐림
	scene._set_mode(scene.Mode.DEMOLISH)
	var target: Dictionary = t.buildings.filter(func(x: Dictionary) -> bool: return x.id != "lord_house" and not x.get("start", false))[-1] if t.buildings.any(func(x: Dictionary) -> bool: return x.id != "lord_house" and not x.get("start", false)) else {}
	if not target.is_empty():
		scene._ask_demolish(target)
		await process_frame
		var dq: String = (ConfirmBox.current.find_child("ConfirmQuestion", true, false) as Label).text if ConfirmBox.is_open() else ""
		_check(dq.contains("철거하시겠습니까") and not t.by_uid(target.uid).is_empty(), "건물 철거 → 확인 창 (%s)" % dq)
		await _key(KEY_ESCAPE)
		_check(root.find_child("ConfirmPanel", true, false) == null and not t.by_uid(target.uid).is_empty() and scene._mode == scene.Mode.DEMOLISH, "Esc = 아니오 → 건물 그대로 · 철거 도구는 쥔 채")
		scene._ask_demolish(target)
		await process_frame
		await _key(KEY_ENTER)
		_check(t.by_uid(target.uid).is_empty(), "Enter = 예 → 헐림")
	await _click(_cell(grid, Vector2(0, 0)), MOUSE_BUTTON_RIGHT)
	scene._set_mode(scene.Mode.SELECT)
	# 도로 (C-040): 건설 탭 「도로」 → 끌면 가로 줄 · 다시 끌면 지움 · 도로 칸 오른쪽 클릭 = 그 칸 지움
	var road_at := Vector2i(-1, -1)
	for r in range(0, 30):
		if road_at.x >= 0:
			break
		for dy in range(-r, r + 1):
			for dx in range(-r, r + 1):
				var c: Vector2i = corner + Vector2i(dx, dy)
				var clear_of_bar: bool = Rect2(330, 170, 400, 200).has_point(grid.global_position + grid.cell_to_screen(Vector2(c) + Vector2(0.5, 0.5))) and Rect2(330, 170, 400, 200).has_point(grid.global_position + grid.cell_to_screen(Vector2(c) + Vector2(2.5, 0.5)))  # 화면 가운데 (아래 바 · 도로 카드 줄 · 오른쪽 창을 피함, C-180)
				if road_at.x < 0 and clear_of_bar and [0, 1, 2].all(func(i: int) -> bool: return t.can_road(c + Vector2i(i, 0)) and not t.is_road(c + Vector2i(i, 0))):
					road_at = c
	_check(road_at.x >= 0, "화면 안에 빈 땅 3칸 줄 (%s)" % road_at)
	if road_at.x >= 0:
		await _press(scene._hud._tool_buttons["road"])
		_check(scene._mode == scene.Mode.ROAD and (scene._hud._tool_buttons["road"] as Button).button_pressed and scene._prompt.text == "", "「도로」 누름 → 도로 도구 · 안내 글 없음 (C-089)")
		var gold_was: int = t.gold
		var ra: Vector2 = grid.global_position + grid.cell_to_screen(Vector2(road_at) + Vector2(0.5, 0.5))
		var rb: Vector2 = grid.global_position + grid.cell_to_screen(Vector2(road_at) + Vector2(2.5, 0.6))
		await _drag(ra, rb, MOUSE_BUTTON_LEFT)
		_check([0, 1, 2].all(func(i: int) -> bool: return t.is_road(road_at + Vector2i(i, 0))) and t.gold == gold_was and scene._prompt.text == "", "끌기 → 도로 3칸, 무료 · 바로 · 글 없음")
		await _click(grid.global_position + grid.cell_to_screen(Vector2(road_at) + Vector2(1.5, 0.5)), MOUSE_BUTTON_RIGHT)
		_check(not t.is_road(road_at + Vector2i(1, 0)) and scene._mode == scene.Mode.ROAD, "도로 칸 오른쪽 클릭 → 그 칸만 지움, 도구는 그대로")
		await _click(grid.global_position + grid.cell_to_screen(Vector2(road_at) + Vector2(1.5, 0.5)))
		await _drag(ra, rb, MOUSE_BUTTON_LEFT)
		_check([0, 1, 2].all(func(i: int) -> bool: return not t.is_road(road_at + Vector2i(i, 0))), "다 깔린 줄을 다시 끌면 지움 (%s)" % scene._prompt.text)
		# C-083 · C-089: 도로 도구 → 위에 흙 · 나무 · 돌 그림 카드. 나무길 3칸 → 나무 −3, 그 위를 돌길로 → 나무 +3 · 돌 −3
		var tabs = scene._tabs
		_check(tabs.road_bar.visible and tabs.road_buttons.size() == 3 and (tabs.road_buttons.dirt as Button).button_pressed and (tabs.road_buttons.wood as Button).icon != null
		and (tabs.road_buttons.wood as Button).custom_minimum_size == TerritoryTabs.CARD_SIZE, "도로 도구 → 그림 카드 3장, 건설 카드 크기 (흙길 고름)")
		_check(tabs._road_tip("dirt") == "흙길 · 무료", "툴팁 한 줄: %s" % tabs._road_tip("dirt"))
		var bar_r: Rect2 = _rect(tabs.road_bar)
		_check(bar_r.end.y <= _rect(tabs.dock_panel).position.y, "카드 줄은 아이콘 줄 위")
		await _click(_rect(tabs.road_buttons.wood).get_center())
		_check(TerritoryTabs.road_kind == "wood" and (tabs.road_buttons.wood as Button).button_pressed, "나무길 카드 누름 → 고름 (금색 테두리)")
		t.wood = 50
		t.stone = 50
		await _drag(ra, rb, MOUSE_BUTTON_LEFT)
		_check(t.road_kind(road_at + Vector2i(1, 0)) == "wood" and t.wood == 47, "나무길 3칸 → 나무 −3 (%d, %s)" % [t.wood, scene._prompt.text])
		await _click(_rect(tabs.road_buttons.stone).get_center())
		await _drag(ra, rb, MOUSE_BUTTON_LEFT)
		_check(t.road_kind(road_at) == "stone" and t.wood == 50 and t.stone == 47, "돌길로 바꿔 깔기 → 나무 +3 · 돌 −3")
		t.stone = 0
		scene._refresh()
		await process_frame
		_check((tabs.road_buttons.stone as Button).disabled and tabs._road_tip("stone").contains("[color=") and tabs._road_tip("stone").begins_with("돌길 · ") and tabs._road_tip("stone").contains("칸마다 돌 1"), "돌이 없으면 돌길 카드 흐림 · 툴팁 비용 빨강 (%s)" % tabs._road_tip("stone"))
		var plan: Dictionary = t.road_preview(TerritoryLogic.road_line(road_at + Vector2i(0, 1), road_at + Vector2i(2, 1)), "stone")
		_check(plan.values().all(func(v: String) -> bool: return v == "short" or v == "blocked"), "그림자: 돌이 없으면 빨강 (%s)" % [plan.values()])
		var lay: Dictionary = t.road_preview(TerritoryLogic.road_line(road_at, road_at + Vector2i(2, 0)), "stone")
		_check(lay.values().all(func(v: String) -> bool: return v == "remove"), "그림자: 다 깔린 돌길을 다시 끌면 지울 칸 (%s)" % [lay.values()])
		t.stone = 47
		await _drag(ra, rb, MOUSE_BUTTON_LEFT)
		_check(not t.is_road(road_at) and t.stone == 50, "다 깔린 돌길을 다시 끌면 지움 → 돌 +3")
		await _click(_rect(tabs.road_buttons.dirt).get_center())
		await _click(grid.global_position + grid.cell_to_screen(Vector2(road_at) + Vector2(1.5, 0.5)), MOUSE_BUTTON_RIGHT)
		_check(scene._mode == scene.Mode.SELECT, "빈 곳 오른쪽 클릭 → 도구 내려놓기")


## C-219 사건 기록: 왼쪽 아래, 다른 창 · 안내 줄과 안 겹침 (글이 길고 많을 때 · 카드 창 · 건물 창이 열렸을 때도)
func _test_log_spot(scene: Control) -> void:
	print("[사건 기록 왼쪽 아래 C-219]")
	var hud: TerritoryHud = scene._hud
	var tabs: TerritoryTabs = scene._tabs
	var events: Array = scene._events.duplicate()
	var origin: Vector2 = scene._grid.origin
	for i in 40:
		scene._log("한스가 벌목장에서 나무 10을 벴다")
	hud.refresh()
	for state: String in ["그냥", "카드 창", "건물 창"]:
		if state == "카드 창":
			tabs.toggle("build")
		elif state == "건물 창":
			tabs.toggle("")
			scene._focus_building(int(scene._t.buildings[0].uid))
		if not hud.log_visible():
			hud.open_log()
		scene._prompt.text = "안내 (%s): 오두막 완공! 건물을 눌러 일할 사람을 앉혀 주세요. 아가씨, 어서 골라 주시지요." % state
		for i in 4:
			await process_frame
		var log_r: Rect2 = _rect(hud.popup)
		var hit: PackedStringArray = []
		for other: Control in [tabs.dock_panel, tabs.build_panel, tabs.urgent, scene._prompt_panel, scene._lord_menu.card, scene._select_panel, scene._todo_panel, hud.res_strip]:
			if other.is_visible_in_tree() and log_r.intersects(_rect(other)):
				hit.append(str(other.name))
		_check(log_r.position.x <= 10.0 and log_r.get_center().y > 200.0 and Rect2(0, 0, 1152, 648).encloses(log_r) and hit.is_empty(),
			"%s: 왼쪽에 · 화면 안 · 안 겹침 (%s %s)" % [state, log_r, hit])
	scene._close_selection()
	hud.close_popup()
	hud.open_log()
	scene._lord_menu.expand()
	_check(not hud.popup.visible, "영주 메뉴를 펼치면 사건 기록은 닫힘")
	scene._lord_menu.close()
	scene._prompt.text = ""
	scene._events.assign(events)
	scene._grid.set_origin(origin)
	hud.refresh()
	await process_frame


## C-102 아이콘 줄 위 쌓기 줄: 급한 일 알약 1층 · 안내 2층 (안 겹침), 알약이 없으면 안내가 1층, 카드 창이 열리면 둘 다 그 위
func _test_dock_stack(scene: Control) -> void:
	print("[쌓기 줄 C-102]")
	var tabs: TerritoryTabs = scene._tabs
	scene._refresh()
	await process_frame
	_check(tabs.urgent.visible, "급한 일 알약이 떠 있음 (%s)" % tabs.urgent.text)
	scene._prompt.text = "움막 완공: 토빈이 들어가 삽니다"
	await process_frame
	await process_frame
	var pill: Rect2 = _rect(tabs.urgent)
	var note: Rect2 = _rect(scene._prompt_panel)
	_check(tabs.urgent.visible and scene._prompt_panel.visible and not pill.intersects(note) and note.end.y <= pill.position.y - 5.0
		and absf(pill.get_center().x - note.get_center().x) <= 1.0 and pill.end.y < _rect(tabs.dock_panel).position.y,
		"알약 1층 · 안내 2층: 둘 다 보이고 안 겹침, 사이 6px (알약 %s · 안내 %s)" % [pill, note])
	tabs.toggle("build")
	await process_frame
	await process_frame
	var cards: Rect2 = _rect(tabs.build_panel)
	_check(tabs.build_panel.visible and _rect(tabs.urgent).end.y <= cards.position.y and _rect(scene._prompt_panel).end.y <= _rect(tabs.urgent).position.y,
		"건설 카드 창을 열면 알약 · 안내가 둘 다 카드 창 위로")
	tabs.toggle("")
	tabs.urgent.visible = false  # 알약이 없을 때: 안내가 1층으로
	scene._layout_dock_stack()
	_check(absf(_rect(scene._prompt_panel).position.y - pill.position.y - (pill.size.y - _rect(scene._prompt_panel).size.y)) <= 1.0, "알약이 없으면 안내가 1층으로 내려옴")
	scene._prompt.text = ""
	scene._refresh()
	await process_frame


## C-107 영지민 관리창: 제목 · 표 칸 맞춤 · 솜씨순 · 노는 사람 맨 위 · ★ 추천 · 찾기 · 여러 명 · ◎ · 기분 지도 없음
## C-256: ♥ 관계 — 관리창 이름 옆 ♥ · 칩 · 상세 줄, 상태창 분홍 줄 (누르면 상대), 지도 분홍 고리
func _bond_ui(scene: Control) -> void:
	print("[♥ 누가 누구를 좋아하나 C-256]")
	var manager: ResidentManager = scene._manager
	var t: TerritoryLogic = scene._t
	var a: Dictionary = t.book.people[0]
	var b: Dictionary = t.book.people[1]
	var saved_crushes: Array = t.life.crushes.duplicate(true)
	var saved_couples: Array = t.life.couples.duplicate(true)
	var saved_spouse: Dictionary = {}  # 다른 부부가 있으면 잠깐 지움 (이 쌍만 보이게)
	for q in t.book.people:
		saved_spouse[int(q.id)] = int(q.get("spouse", 0))
		q.spouse = 0
	t.life.couples = []
	t.life.crushes = [[int(a.id), int(b.id)]]
	scene._refresh()
	await process_frame
	var heart: Label = manager.find_child("RowHeart_%d" % int(a.id), true, false) as Label
	var row: Button = manager.find_child("ResidentRow_%d" % int(a.id), true, false) as Button
	var chip: Button = manager.find_child("HeaderChip_bond", true, false) as Button
	_check(heart != null and heart.text == "♥" and row != null and row.tooltip_text.split("\n")[1] == t.life.bond_text(a) and chip != null and chip.text.ends_with("1쌍"),
		"관리창: 이름 옆 ♥ · 줄 툴팁 둘째 줄 「%s」 · 칩 「%s」" % [t.life.bond_text(a), chip.text if chip != null else "?"])
	manager.set_filter("bond")
	await process_frame
	var shown: Array = manager._rows.get_children().filter(func(c: Node) -> bool: return c.name.begins_with("ResidentRow_"))
	_check(shown.size() == 2, "♥ 칩 → 그 사람들만 (%d명)" % shown.size())
	manager.set_filter("")
	manager.pick = int(a.id)
	manager.refresh()
	await process_frame
	var detail: Button = manager.find_child("DetailBond", true, false) as Button
	_check(detail != null and detail.text == t.life.bond_text(a), "관리창 상세에도 분홍 한 줄")
	scene._select_person("p:%d" % int(a.id))
	await process_frame
	var line: Button = scene._side.find_child("BondLine", true, false) as Button
	_check(line != null and line.text == "♥ %s 서로 좋아함" % BattleTypes.josa(String(b.name), "과", "와"), "상태창 「지금」 아래 분홍 한 줄 (%s)" % (line.text if line != null else "없음"))
	scene._people.queue_redraw()
	await process_frame
	await process_frame
	_check(scene._people._bond_other == int(b.id), "지도: 고른 사람의 상대에 분홍 고리")
	if line != null:
		line.pressed.emit()
		await process_frame
	_check(scene._side_view == "resident:%d" % int(b.id), "분홍 줄을 누르면 상대의 상태창")
	t.life.crushes = saved_crushes
	t.life.couples = saved_couples
	for q in t.book.people:
		q.spouse = int(saved_spouse.get(int(q.id), 0))
	scene._close_selection()
	scene._side_view = "residents"
	scene._refresh()
	await process_frame


## 이름 옆 「★3 숙련공」 (C-258): 관리창 줄 · 상세 · 상태창 · 고르는 목록 · 건물 창 카드
func _rank_ui(scene: Control) -> void:
	print("[★3 숙련공 · ★4 달인 · ★5 장인 C-258]")
	var manager: ResidentManager = scene._manager
	var t: TerritoryLogic = scene._t
	var p: Dictionary = t.book.people[0]
	var saved: Dictionary = p.skills.duplicate()
	var saved_paid: bool = bool(p.get("paid", false))
	p.skills = {"wood": 3}
	p.paid = false
	scene._refresh()
	await process_frame
	var mark: Label = manager.find_child("RowRank_%d" % int(p.id), true, false) as Label
	var row: Button = manager.find_child("ResidentRow_%d" % int(p.id), true, false) as Button
	_check(mark != null and mark.text == "★3 숙련공" and row != null and row.tooltip_text.contains("★3 숙련공: 아직 품삯 없음 · 움막 · 판자집을 싫어함 (기분 −5)"),
		"관리창: 이름 옆 「★3 숙련공」 · 툴팁 (%s)" % (row.tooltip_text.split("\n")[-1] if row != null else "?"))
	var plain: Dictionary = t.book.people[1]
	_check(t.book.rank_label(plain) != "" or manager.find_child("RowRank_%d" % int(plain.id), true, false) == null, "★2 이하는 글자 없음")
	manager.pick = int(p.id)
	manager.refresh()
	await process_frame
	var detail: Label = manager.find_child("DetailRank", true, false) as Label
	_check(detail != null and detail.text == "★3 숙련공", "관리창 상세: 이름 옆 「★3 숙련공」")
	p.skills = {"wood": 4}
	var keep_from: int = t.wages.wage_from_day
	t.wages.wage_from_day = t.day  # 품삯이 시작된 뒤 (C-317)
	t.book.seat(p, 0)
	scene._select_person("p:%d" % int(p.id))
	await process_frame
	var status: Label = scene._side.find_child("RankMark", true, false) as Label
	_check(status != null and status.text == "★4 달인 · 품삯 없음" and status.tooltip_text.contains("일터가 없으면 품삯이 없습니다"),
		"상태창: 이름 옆 「%s」" % (status.text if status != null else "없음"))
	t.wages.wage_from_day = keep_from
	scene._close_selection()
	if int(p.home) != 0:  # 사는 집 창: 카드 이름 아래 한 줄
		scene._selected_uid = int(p.home)
		scene._refresh()
		await process_frame
		var card: Label = scene._side.find_child("CardRank_%d" % int(p.id), true, false) as Label
		_check(card != null and card.text == "★4 달인", "집 창 카드: 이름 아래 「★4 달인」")
		scene._close_selection()
	var work: Dictionary = {}
	for b: Dictionary in t.buildings:
		if t.book.free_seats(b) > 0 and int(b.get("days_left", 0)) <= 0 and not String(b.id) in ["hovel", "house", "dormitory", "big_house"]:
			work = b
			break
	if not work.is_empty():
		scene._picker.open(int(work.uid), "hands")
		await process_frame
		var pick: Button = scene._picker.find_child("Pick_%d" % int(p.id), true, false) as Button
		var pick_rank: Label = pick.find_child("PickRank", true, false) as Label if pick != null else null
		_check(pick == null or (pick_rank != null and pick_rank.text == "★4 달인"), "고르는 목록: 이름 옆 「★4 달인」 (%s)" % work.id)
		scene._picker.hide_list()
	p.skills = saved
	p.paid = saved_paid
	manager.pick = 0
	scene._side_view = "residents"
	scene._refresh()
	await process_frame


func _test_resident_manager(scene: Control) -> void:
	print("[영지민 관리창 C-107]")
	var manager: ResidentManager = scene._manager
	var book: ResidentBook = scene._t.book
	var tabs: Control = manager.find_child("PeopleTabs", true, false)
	var res_tab: Button = manager.find_child("PeopleTab_residents", true, false)
	_check(res_tab != null and res_tab.button_pressed and res_tab.text == "영지민 %d" % book.people.size() and absf(_rect(tabs).get_center().x - _rect(manager).get_center().x) < 24.0,
		"제목 자리 가운데에 탭 셋, 「영지민 n」이 눌린 채 (C-238)")
	_check(manager.find_child("MoodMapToggle", true, false) == null, "기분 지도 버튼 없음 (관리창)")
	_check(scene._hud._countdown.get_parent().get_child_count() == 2 and scene._hud.map_button.get_parent() == scene._hud._countdown.get_parent(), "시계 상자 아래 줄: 달력 · 지도 (M)뿐 (마력선 없음, C-222)")
	_check(scene._tabs.build_panel.find_children("*", "CheckButton", true, false).is_empty(), "건설 창에 「범위 보기」 없음 (C-109)")
	# 솜씨를 섞어 둠 (끝나면 되돌림): 두 종류 · 별 1~3 · 넷 중 하나는 솜씨 없음, 맨 끝 사람은 노는 사람
	var saved: Dictionary = {}
	var kinds: Array = book.table.skills.keys()
	for i in book.people.size():
		var p: Dictionary = book.people[i]
		saved[p.id] = [p.skills.duplicate(), String(p.job_pref), int(p.work_pref)]
		p.skills = {} if i % 4 == 3 else {kinds[i % 2]: 1 + i % 3}
	var idle_p: Dictionary = book.people[-1]
	book.set_job(idle_p, "")
	scene._refresh()
	await process_frame
	await process_frame
	# 막대가 칸 이름 바로 아래 같은 세로줄 · 창 안
	var aligned: bool = true
	var inside: bool = true
	for row: Node in manager._rows.get_children():
		var id: int = int(String(row.name).get_slice("_", 1))
		for key: String in ["mood", "fatigue", "hunger"]:
			var cell: Control = row.find_child("RowBar_%s_%d" % [key, id], true, false)
			var head: Control = manager.find_child("SortHead_" + key, true, false)
			var bar: Control = cell.get_child(0)
			aligned = aligned and absf(_rect(bar).get_center().x - _rect(head).get_center().x) <= 2.0
			inside = inside and _rect(manager._scroll).encloses(_rect(bar))
		var go: Control = row.find_child("RowGo_%d" % id, true, false)
		inside = inside and _rect(manager._scroll).encloses(_rect(go))
	_check(aligned and inside, "모든 줄의 기분 · 피로 · 배고픔 막대가 칸 이름 아래 같은 세로줄 · ◎까지 표 칸 안 (C-107)")
	# 칸 폭 고정: 일터 글 길이 · 「★ 추천」 항목이 달라도 모든 줄의 칸 x · 폭이 같고, 머리글 칸이 바로 위 (C-107)
	var columns_ok: bool = manager._rows.get_child_count() >= 4
	# 한 줄의 일터 상자에 아주 긴 글 · 긴 항목을 넣음 (「벌목장 2/2」 vs 「식당 1/3」보다 훨씬 긴 경우)
	var long_pick: OptionButton = manager._rows.get_child(0).find_child("RowJob_*", true, false)
	long_pick.add_item("아주 아주 긴 이름의 일터 건물 ★ 추천")
	long_pick.text = "아주 아주 긴 이름의 일터 건물 3/3"
	await process_frame
	await process_frame
	var cell_keys: Dictionary = {"RowJob": "SortHead_work", "RowSkill": "SortHead_skill", "RowBar_mood": "SortHead_mood", "RowBar_hunger": "SortHead_hunger", "RowHome": "SortHead_home", "RowGo": ""}
	for row: Node in manager._rows.get_children():
		var id: int = int(String(row.name).get_slice("_", 1))
		for prefix: String in cell_keys:
			var cell: Control = row.find_child("Cell_%s_%d" % [prefix, id], true, false)
			var first: Control = manager._rows.get_child(0).find_child("Cell_%s_*" % prefix, true, false)
			columns_ok = columns_ok and cell != null and absf(_rect(cell).position.x - _rect(first).position.x) <= 0.5 and absf(cell.size.x - first.size.x) <= 0.5
			if cell != null and cell_keys[prefix] != "":
				var head_cell: Control = manager.find_child(String(cell_keys[prefix]), true, false).get_parent()
				columns_ok = columns_ok and absf(_rect(head_cell).position.x - _rect(cell).position.x) <= 0.5 and absf(head_cell.size.x - cell.size.x) <= 0.5
		var job_cell: Control = row.find_child("Cell_RowJob_%d" % id, true, false)
		columns_ok = columns_ok and absf(job_cell.size.x - ResidentManager._width("work")) <= 0.5
	_check(columns_ok, "일터 글 길이가 달라도 모든 줄의 일터 · 솜씨 · 막대 · 집 · ◎ 칸이 같은 x · 같은 폭, 머리글이 바로 위 (C-107)")
	# 솜씨순: 별 많은 순 → 같은 솜씨끼리 → 이름순, 「—」 맨 아래 / 다시 누르면 별 적은 순 (「—」은 그래도 아래). 노는 사람은 늘 맨 위
	for rev: bool in [false, true]:
		await _press(manager.find_child("SortHead_skill", true, false))
		await process_frame
		var order: Array = manager._rows.get_children().map(func(r: Node) -> Dictionary: return book.by_id(int(String(r.name).get_slice("_", 1))))
		var idle: Array = scene._t.idle_people()
		var ok: bool = manager.sort_rev == rev and not idle.is_empty() and idle.has(order[0])
		for i in range(0, order.size() - 1):
			var a: Dictionary = order[i]
			var b: Dictionary = order[i + 1]
			if idle.has(a) != idle.has(b):  # 노는 사람 → 나머지 (한 번만 바뀜)
				ok = ok and idle.has(a)
				continue
			var sa: String = GateLogic.top_skill(a)
			var sb: String = GateLogic.top_skill(b)
			var na: int = int(a.skills.get(sa, 0)) if sa != "" else 0
			var nb: int = int(b.skills.get(sb, 0)) if sb != "" else 0
			if na == 0 and nb > 0:
				ok = false
			elif na > 0 and nb > 0 and na != nb and ((na < nb) if not rev else (na > nb)):
				ok = false
			elif na == nb and na > 0 and kinds.find(sa) > kinds.find(sb):
				ok = false
		_check(ok, "「솜씨」 %s: 노는 사람 맨 위 → 별 %s 순 → 같은 솜씨끼리, 「—」 맨 아래" % [["한 번", "다시"][int(rev)], ["많은", "적은"][int(rev)]])
	await _press(manager.find_child("SortHead_name", true, false))
	await process_frame
	var idle_now: Array = scene._t.idle_people()
	var first_row: Dictionary = book.by_id(int(String(manager._rows.get_child(0).name).get_slice("_", 1)))
	_check(idle_now.has(first_row) and (manager.find_child("SortHead_name", true, false) as Button).text.contains("▲"),
		"이름순 (▲)에서도 노는 사람 맨 위 (%d명 노는 중)" % idle_now.size())
	# ★ 추천: 솜씨가 맞는 건물 옆 (펼칠 때만, 닫힌 글에는 없음)
	var site: Dictionary = {}
	for b in scene._t.buildings:
		if ResidentBook.SKILL_FOR.has(b.id) and TerritoryLogic.building_data(b.id).slot_kind() != "":
			site = b
			break
	if site.is_empty():
		print("  (칸 있는 솜씨 건물이 없어 ★ 추천은 건너뜀)")
	else:
		var fan: Dictionary = book.people[0]
		fan.skills = {ResidentBook.SKILL_FOR[site.id]: 2}
		scene._refresh()
		await process_frame
		var pick: OptionButton = manager.find_child("RowJob_%d" % int(fan.id), true, false)
		var found: bool = false
		for i in pick.item_count:
			found = found or (pick.get_item_text(i).ends_with("★ 추천") and pick.get_item_text(i).begins_with(TerritoryLogic.building_data(site.id).display_name))
		_check(found and not pick.text.contains("★ 추천"), "일터 펼침에 「★ 추천」 (%s), 닫힌 글엔 없음" % TerritoryLogic.building_data(site.id).display_name)
	# 이름 찾기
	var search: LineEdit = manager.find_child("ResidentSearch", true, false)
	var who: String = String(book.people[1].name)
	search.text = who
	search.text_changed.emit(who)
	await process_frame
	var hits: int = book.people.filter(func(p: Dictionary) -> bool: return String(p.name).to_lower().contains(who.to_lower())).size()
	_check(manager._rows.get_child_count() == hits, "이름 찾기 「%s」 → %d명" % [who, hits])
	search.text = ""
	search.text_changed.emit("")
	await process_frame
	# C-291: 치는 동안 지도는 그대로, Enter로 끝내면 (초점이 남아도) 다시 움직임
	var grid: Control = scene._grid
	search.grab_focus()
	var origin: Vector2 = grid.origin
	_hold_key(KEY_A, true)
	for i in 10:
		await process_frame
	_check(Input.is_action_pressed("camera_left") and search.text == "a" and grid.origin == origin, "이름 찾기에 A를 치는 동안 지도 그대로 (「%s」)" % search.text)
	_hold_key(KEY_A, false)
	_hold_key(KEY_ENTER, true)
	_hold_key(KEY_ENTER, false)
	await process_frame
	_check(not scene._typing(), "Enter를 치면 글자 치기가 끝남")
	search.release_focus()
	_hold_key(KEY_A, true)
	for i in 10:
		await process_frame
	_hold_key(KEY_A, false)
	_check(grid.origin != origin, "칸에서 나오면 A로 지도가 다시 움직임")
	grid.set_origin(origin)
	search.text = ""
	search.text_changed.emit("")
	await process_frame
	# 여러 명 고르기 → 「n명 고름 · 일터 한꺼번에 · 쉬게 하기」
	for p: Dictionary in [book.people[0], book.people[1]]:
		(manager.find_child("RowCheck_%d" % int(p.id), true, false) as CheckBox).button_pressed = true
	await process_frame
	var count: Label = manager.find_child("MultiCount", true, false)
	_check(manager._multi.visible and count != null and count.text == "2명 고름" and manager.find_child("MultiWork", true, false) != null and manager.find_child("MultiRest", true, false) != null,
		"둘 고르면 표 아래 「2명 고름 · 일터 한꺼번에 · 쉬게 하기」")
	manager.checked.clear()
	# 되돌림
	for p: Dictionary in book.people:
		if saved.has(p.id):
			p.skills = saved[p.id][0]
	scene._refresh()
	await process_frame
	# ◎: 창이 닫히고 카메라가 그 사람에게
	scene._look_free = false
	await _press(manager.find_child("RowGo_%d" % int(book.people[0].id), true, false))
	await process_frame
	_check(not manager.visible and scene._side_view == "" and scene._look_free, "◎ → 관리창 닫힘 · 카메라가 그 사람에게")
	scene._open_residents("")
	scene._refresh()
	await process_frame


## 진짜 키처럼 (글자 칸 + Input 눌림 상태 둘 다). C-291
func _hold_key(code: Key, down: bool) -> void:
	var e := InputEventKey.new()
	e.keycode = code
	e.physical_keycode = code
	e.unicode = String.chr(code).to_lower().unicode_at(0) if down else 0
	e.pressed = down
	Input.parse_input_event(e)
	Input.flush_buffered_events()


## C-287: 집 창 얼굴 왼쪽 클릭 → 바꾸기 목록. 끝나면 집 · 모험가를 처음대로
func _test_home_swap(scene: Control, house: Dictionary, greta: Dictionary) -> void:
	print("[C-287 사는 사람 바꾸기]")
	var t: TerritoryLogic = scene._t
	var picker: SeatPicker = scene._picker
	var before: Array = t.book.people.map(func(p: Dictionary) -> Array: return [p, p.home, p.home_pref, int(p.get("out_day", -1))])
	var far: Dictionary = {"uid": 9903, "id": "hovel", "pos": Vector2i(-120, -120), "days_left": 0, "level": 1, "assigned": "", "upgrading": false}
	t.buildings.append(far)
	var other: Dictionary = t.book.people.filter(func(p: Dictionary) -> bool: return p.id != greta.id)[0]
	for p: Dictionary in t.book.people:
		p.home = 0
		p.home_pref = -1
		p.out_day = t.day
	other.home = 9903
	other.home_pref = 9903
	greta.home = int(house.uid)
	greta.home_pref = int(house.uid)
	var hid: String = scene._run.add_hunter(2, "warrior", "가렛")
	scene._run.sync_companions_to_territory()
	var h: Dictionary = scene._run.hunter(hid)
	h.home = int(house.uid)
	var face := func(node_name: String) -> void:
		await _click(_rect(scene._side.find_child(node_name, true, false)).get_center())
		await process_frame
		await process_frame
	scene._refresh()
	await process_frame
	await process_frame
	_check(t.book.living_in(int(house.uid)) == t.home_beds(house), "꽉 찬 집")
	await face.call("Home_%d" % int(greta.id))
	_check(picker.visible and picker.is_swap() and scene._selected_uid == int(house.uid) and scene._side_view == "" and picker._title.text == "누구를 들일까요? (%s 대신)" % greta.name, "얼굴 왼쪽 클릭 → 집 창 그대로 · 「%s」" % picker._title.text)
	var out: Button = picker.find_child("PickerMoveOut", true, false)
	var now: Label = picker._current.get_child(0)
	_check(out != null and picker.get_global_rect().encloses(_rect(out)) and now.get_theme_font("font").get_string_size(now.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x <= now.size.x + 1.0
		and picker._title.get_theme_font("font").get_string_size(picker._title.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x <= picker._title.size.x + 1.0, "제목 · 「지금」 줄 이름이 안 잘림 · [내보내기]가 창 안")
	_check_current(picker, t.book.skill_mark(greta), "집: 가장 높은 솜씨", not t.life.bond_of(int(greta.id)).is_empty())
	var row: Button = picker.find_child("Pick_%d" % int(other.id), true, false)
	_check(row != null and row.tooltip_text.get_slice("\n", row.tooltip_text.get_slice_count("\n") - 1).contains("움막으로 · 기분"), "툴팁 마지막 줄: 밀려나는 사람 (%s)" % (row.tooltip_text.replace("\n", " / ") if row != null else ""))
	await _click(_rect(row).get_center())
	await process_frame
	_check(int(other.home) == int(house.uid) and int(greta.home) == 9903 and not picker.visible and scene._prompt.text.contains("%s 대신" % greta.name) and scene._prompt.text.contains("움막으로"), "줄 클릭 → 맞바뀌고 닫힘 (%s)" % scene._prompt.text)
	await face.call("Home_%d" % int(other.id))
	await _click(_rect(picker.find_child("PickerMoveOut", true, false)).get_center())
	await process_frame
	_check(int(other.home) == 0 and int(other.home_pref) == -1 and not picker.visible and scene._selected_uid == int(house.uid), "[내보내기] → 노숙 · 집 창 그대로")
	await face.call("Lodger_" + hid)
	_check(picker.visible and picker.swap_hunter == hid and picker._title.text.contains("가렛 대신") and picker.find_child("PickerMoveOut", true, false) == null and picker.find_child("PickerStatus", true, false) != null, "모험가 얼굴 → 같은 목록 · [상태창]만")
	_check_current(picker, "★2", "모험가 별")
	await _click(_rect(picker.find_child("Pick_%d" % int(greta.id), true, false)).get_center())
	await process_frame
	_check(int(greta.home) == int(house.uid) and int(h.home) == 9903 and not picker.visible, "모험가와도 맞바뀜")
	await face.call("Home_%d" % int(greta.id))
	await _click(_rect(picker.find_child("PickerStatus", true, false)).get_center())
	await process_frame
	_check(scene._side_view == "resident:%d" % int(greta.id) and not picker.visible, "[상태창] → 그 사람 상태창")
	await _test_home_hearts(scene, house, greta, other)
	t.buildings.erase(far)
	scene._run.dismiss_hunter(hid)
	for row_before: Array in before:
		row_before[0].home = row_before[1]
		row_before[0].home_pref = row_before[2]
		row_before[0].out_day = row_before[3]
	scene._side_view = ""
	scene._selected_uid = int(house.uid)
	scene._refresh()
	await process_frame


## 건물 창의 그 사람 얼굴을 왼쪽 클릭 (C-282)
func _open_swap(scene: Control, p: Dictionary) -> void:
	await _click(_rect(scene._side.find_child("Hand_%d" % int(p.id), true, false)).get_center())
	await process_frame
	await process_frame


## 집 목록의 ♥ (C-301): greta는 이 집, other는 노숙, 다른 집 = 9903. 끝나면 관계 · 솜씨를 처음대로
func _test_home_hearts(scene: Control, house: Dictionary, greta: Dictionary, other: Dictionary) -> void:
	print("[C-301 집 목록의 ♥]")
	var t: TerritoryLogic = scene._t
	var picker: SeatPicker = scene._picker
	var saved: Array = [t.life.crushes, t.life.couples, other.skills]
	var spouses: Dictionary = {}
	for p: Dictionary in t.book.people:
		spouses[int(p.id)] = int(p.get("spouse", 0))
		p.spouse = 0
	t.life.crushes = []
	t.life.couples = []
	other.skills = {"wood": 3}
	other.home = 0
	greta.home = int(house.uid)
	var third: Dictionary = t.book.people.filter(func(p: Dictionary) -> bool: return p.id != greta.id and p.id != other.id)[0]
	var frames := func() -> void:
		await process_frame
		await process_frame
		await process_frame
	var heart := func(p: Dictionary) -> String:
		var label: Label = picker.find_child("Pick_%d" % int(p.id), true, false).find_child("PickHeart", true, false)
		return label.text if label != null else ""
	scene._side_view = ""
	scene._selected_uid = int(house.uid)
	scene._refresh()
	await frames.call()
	picker.open(int(house.uid), "home")
	await frames.call()
	_check(picker.visible and heart.call(other) == "", "관계가 없으면 하트 없음")
	t.life.crushes = [[int(greta.id), int(other.id)]]
	scene._refresh()  # 열어 둔 사이 관계가 바뀜
	await frames.call()
	var row: Button = picker.find_child("Pick_%d" % int(other.id), true, false)
	_check(heart.call(other) == "♥ %s" % greta.name and heart.call(third) == "", "빈자리 「+」: 상대가 이 집에 살면 「%s」 · 남은 사람은 없음" % heart.call(other))
	_check(row.tooltip_text.begins_with("%s · 이 집에 삶\n같이 살면 연인이 되고 둘 다 기분 +5 (3일)\n피로" % t.life.bond_text(other)), "툴팁 맨 앞 (%s)" % row.tooltip_text.replace("\n", " / "))
	var line: Control = row.get_child(0)
	_check(row.find_child("PickRank", true, false) != null and picker.size.x <= SeatPicker.HOME_WIDTH + 1.0 and Rect2(0, 0, 1152, 648).encloses(picker.get_global_rect())
		and _rect(row).grow(1).encloses(_rect(line)) and picker._scroll.get_global_rect().grow(1).encloses(Rect2(_rect(row).position, Vector2(_rect(row).size.x, 1))) and line.get_combined_minimum_size().x <= row.size.x, "등급 + 하트 줄이 목록 안 (줄 %s, 필요 %s)" % [row.size.x, line.get_combined_minimum_size().x])
	await _click(_rect(scene._side.find_child("Home_%d" % int(greta.id), true, false)).get_center())
	await frames.call()
	var now: Label = picker.find_child("CurrentHeart", true, false)
	_check(picker.is_swap() and heart.call(other) == "♥", "바꾸기: 밀려날 사람이 상대면 「♥」만")
	_check(now.visible and now.text == "♥" and now.tooltip_text.begins_with("%s · 노숙 중\n피로" % t.life.bond_text(greta)), "「지금」 줄 ♥ (%s)" % now.tooltip_text.replace("\n", " / "))
	_check_current(picker, t.book.skill_mark(greta), "하트가 있어도 별", true)
	greta.home = 9903
	scene._refresh()
	await frames.call()
	picker.open(int(house.uid), "home")
	await frames.call()
	row = picker.find_child("Pick_%d" % int(other.id), true, false)
	_check(heart.call(other) == "♥" and heart.call(greta) == "♥" and row.tooltip_text.begins_with("%s · 움막에 삶\n피로" % t.life.bond_text(other)), "다른 집: 「♥」만 · 툴팁 (%s)" % row.tooltip_text.get_slice("\n", 0))
	picker.hide_list()
	greta.home = int(house.uid)
	t.life.crushes = saved[0]
	t.life.couples = saved[1]
	other.skills = saved[2]
	for p: Dictionary in t.book.people:
		p.spouse = spouses[int(p.id)]


## 「지금」 줄 (C-300): 별 글자 · 이름이 안 잘림 · 창 안 · 버튼과 안 겹침 · 툴팁
func _check_current(picker: SeatPicker, mark: String, what: String, bond: bool = false) -> void:
	var star: Label = picker.find_child("CurrentStar", true, false)
	var who: Label = picker.find_child("CurrentName", true, false)
	_check(star != null and mark != "" and star.visible and star.text == "· " + mark, "%s 「%s %s」" % [what, who.text, star.text])
	var need: float = who.get_theme_font("font").get_string_size(who.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x
	_check(need <= who.size.x + 1.0 and _rect(who).end.x <= _rect(star).position.x and _rect(star).end.x <= _rect(picker.find_child("PickerStatus", true, false)).position.x and picker.get_global_rect().encloses(_rect(picker._current)), "이름이 다 보이고 버튼과 안 겹침 (%s, 창 %s)" % [_rect(picker._current), picker.get_global_rect()])
	_check(star.tooltip_text.begins_with("♥ " if bond else "피로 ") and star.mouse_filter == Control.MOUSE_FILTER_STOP and who.tooltip_text == star.tooltip_text, "툴팁 (%s)" % star.tooltip_text.replace("\n", " / "))


func _test_seat_picker(scene: Control) -> void:
	print("[C-065 칸 「+」 → 옆에 영지민 목록]")
	scene._opening_wait = 60.0  # 서장 완료 줄 (건축공이 앉으면 「수다쟁이 목수」)이 누르는 중간에 끼어들지 않게: 칸을 다 채운 뒤 한 번에 봄
	var t: TerritoryLogic = scene._t
	var book: ResidentBook = t.book
	var shop: Dictionary = {}
	for b in t.buildings:
		if b.id == "carpenter" and b.days_left == 0:
			shop = b
	for p in book.sent_to(shop.uid):
		book.seat(p, 0)
	for p in book.people:
		p.fatigue = 0
	var tired: Dictionary = book.people[-1]
	tired.fatigue = 85
	scene._side_view = ""
	scene._selected_uid = int(shop.uid)
	scene._refresh()
	await process_frame
	await process_frame
	var slot: Button = scene._side.find_child("SeatSlot", true, false)
	await _click(_rect(slot).get_center())
	await process_frame
	await process_frame
	var picker: SeatPicker = scene._picker
	var rows: Array = picker.find_child("PickerRows", true, false).get_children()
	var want: Array = book.pick_list(shop, t.pick_sort).map(func(p: Dictionary) -> String: return "Pick_%d" % int(p.id))
	_check(picker.visible and rows.map(func(r: Node) -> String: return String(r.name)) == want, "빈 칸 「+」 → 옆에 목록, 능률순 (%d줄)" % rows.size())
	var panel: Rect2 = scene._select_panel.get_global_rect()
	_check(picker.get_global_rect().end.x <= panel.position.x + 1 or picker.get_global_rect().position.x >= panel.end.x - 1, "목록은 건물 창 옆 (겹치지 않음)")
	var dim: Button = picker.find_child("Pick_%d" % int(tired.id), true, false)
	_check(dim != null and dim.disabled and dim.tooltip_text.contains("쉬어야"), "피로 85: 흐리고 못 고름")
	var first: Button = rows[0]
	var first_id: int = int(String(first.name).trim_prefix("Pick_"))
	var resting_rows: Array = rows.filter(func(r: Node) -> bool: return r.find_child("RestTag", true, false) != null)
	var idle_count: int = book.pick_list(shop, t.pick_sort).filter(func(p: Dictionary) -> bool: return int(p.get("work_pref", 0)) == 0).size()
	_check(resting_rows.size() == idle_count and (idle_count == 0 or resting_rows[0] == rows[0]), "노는 사람 줄: 초록 「쉬는 중」 · 맨 위 (C-116, %d명)" % idle_count)
	await _click(_rect(first).get_center())
	await process_frame
	_check(int(book.by_id(first_id).get("work_pref", 0)) == int(shop.uid) and picker.visible, "줄 클릭 → 그 사람이 앉음, 빈 칸이 남아 목록은 열린 채")
	picker.set_sort("name")
	await process_frame
	var names: Array = picker.find_child("PickerRows", true, false).get_children().map(func(r: Node) -> String: return String(r.name))
	_check(t.pick_sort == "name" and names == book.pick_list(shop, "name").map(func(p: Dictionary) -> String: return "Pick_%d" % int(p.id)), "정렬 → 이름순 (기억)")
	await _key(KEY_ESCAPE)
	_check(not picker.visible and scene._select_panel.visible, "Esc → 목록만 닫힘 (건물 창은 그대로)")
	await _click(_rect(scene._side.find_child("HandsPlus", true, false)).get_center())
	await process_frame
	while picker.visible:
		var row: Button = null
		for r: Node in picker.find_child("PickerRows", true, false).get_children():
			if r is Button and not (r as Button).disabled:
				row = r
				break
		if row == null:
			break
		await _click(_rect(row).get_center())
		await process_frame
	_check(not picker.visible and book.free_seats(shop) == 0, "칸이 다 차면 목록이 닫힘")
	scene._opening_check()
	scene._opening_wait = 60.0
	await process_frame
	# C-116: 칸 오른쪽 클릭 = 바로 뺌 (왼쪽 클릭 = 바꾸기, C-282)
	var seated: Array[Dictionary] = book.sent_to(shop.uid)
	var out_p: Dictionary = seated[0]
	var hand: Button = scene._side.find_child("Hand_%d" % int(out_p.id), true, false)
	_check(hand != null and hand.tooltip_text.contains("왼쪽 클릭: 다른 사람으로 바꾸기 · 오른쪽 클릭: 이 건물에서 빼기"), "칸 툴팁 「왼쪽 클릭: 다른 사람으로 바꾸기 · 오른쪽 클릭: 이 건물에서 빼기」")
	if hand != null:
		await _click(_rect(hand).get_center(), MOUSE_BUTTON_RIGHT)
		await process_frame
	_check(int(out_p.get("work_pref", 0)) == 0 and book.free_seats(shop) == 1, "칸 오른쪽 클릭 → 그 사람이 빠짐 (확인 없음)")
	var next_p: Dictionary = book.sent_to(shop.uid)[0]
	# C-282: 칸 왼쪽 클릭 = 건물 창은 그대로, 옆에 바꾸기 목록 (빈 칸이 남아 있어도 그 사람과 바뀜)
	await _open_swap(scene, next_p)
	_check(picker.visible and picker.swap_id == int(next_p.id) and scene._selected_uid == int(shop.uid) and scene._side_view == "" and picker._title.text.contains("%s 대신" % next_p.name), "칸 왼쪽 클릭 → 건물 창 그대로 · 「%s」" % picker._title.text)
	_check(picker.get_global_rect().encloses(_rect(picker.find_child("PickerUnseat", true, false))) and picker.find_child("PickerRows", true, false).find_child("PickerUnseat", true, false) == null, "「지금」 줄은 목록 밖 위쪽 · 창 안에 들어감")
	_check(picker._title.get_theme_font("font").get_string_size(picker._title.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x <= picker._title.size.x + 1.0, "제목이 안 잘림")
	# C-300: 별 · 솜씨가 없으면 「—」 · 목록을 열어 둔 사이 별이 오르면 다시 그림 · 긴 이름은 이름만 말줄임
	var skill: String = ResidentBook.SKILL_FOR[shop.id]
	var keep: Array = [next_p.skills.duplicate(), next_p.name]
	_check_current(picker, book.skill_mark(next_p, skill), "이 건물 솜씨")
	next_p.skills.erase(skill)
	for step: Array in [[0, "—"], [2, "★2"], [3, "★3"]]:
		if int(step[0]) > 0:
			next_p.skills[skill] = step[0]
		if int(step[0]) == 3:
			next_p.name = "그레타"
			picker._drawn = ""
		scene._refresh()
		await process_frame
		await process_frame
		_check_current(picker, "%s %s" % [book.table.skills[skill], step[1]], "솜씨 %d" % step[0])
	_check((picker.find_child("CurrentStar", true, false) as Label).tooltip_text.contains("이 건물 효율") and (picker.find_child("CurrentStar", true, false) as Label).tooltip_text.contains("★3 숙련공: "), "툴팁: 효율 · ★3 등급 줄")
	next_p.name = "아주아주긴이름을가진사람"
	picker._drawn = ""
	scene._refresh()
	await process_frame
	await process_frame
	var long_star: Label = picker.find_child("CurrentStar", true, false)
	_check(long_star.size.x >= long_star.get_minimum_size().x and picker.get_global_rect().encloses(_rect(picker.find_child("PickerUnseat", true, false))) and picker.size.x <= SeatPicker.SWAP_WIDTH + 1.0, "긴 이름: 이름만 줄고 창 너비 그대로 (%s)" % picker.size.x)
	next_p.skills = keep[0]
	next_p.name = keep[1]
	picker._drawn = ""
	scene._refresh()
	await process_frame
	await process_frame
	var hole: Button = scene._side.find_child("SeatSlot", true, false)
	_check(hole != null and (scene._guide.ring_seat(int(shop.uid), "SeatSlot").call() as Rect2).has_point(_rect(hole).get_center()), "바꾸기 목록이 떠 있어도 안내 고리는 빈 칸 「+」")
	await _click(_rect(picker.find_child("Pick_%d" % int(out_p.id), true, false)).get_center())
	await process_frame
	_check(int(out_p.work_pref) == int(shop.uid) and int(next_p.work_pref) == 0 and book.free_seats(shop) == 1 and not picker.visible, "고르면 바뀌고 목록이 닫힘 (빈 칸 수 그대로)")
	_check(scene._prompt.text.contains("%s 대신" % next_p.name), "안내 줄 (%s)" % scene._prompt.text)
	await _open_swap(scene, out_p)
	await _click(_rect(picker.find_child("PickerUnseat", true, false)).get_center())
	await process_frame
	_check(int(out_p.work_pref) == 0 and not picker.visible and scene._selected_uid == int(shop.uid), "[빼기] → 칸이 빔 · 건물 창 그대로")
	book.seat(out_p, int(shop.uid))
	book.seat(next_p, int(shop.uid))
	scene._refresh()
	await process_frame
	await _open_swap(scene, next_p)
	_check(book.free_seats(shop) == 0 and picker.visible, "꽉 찬 건물에서도 목록이 열림")
	await _click(_rect(picker.find_child("PickerStatus", true, false)).get_center())
	await process_frame
	var unseat: Button = scene._side.find_child("UnseatButton", true, false)
	_check(scene._side_view == "resident:%d" % int(next_p.id) and unseat != null and not picker.visible, "[상태창] → 그 사람 상태창 + 「일터에서 빼기」")
	if unseat != null:
		await _press(unseat)
		await process_frame
	_check(int(next_p.get("work_pref", 0)) == 0, "「일터에서 빼기」 → 노는 영지민")
	book.seat(out_p, int(shop.uid))
	book.seat(next_p, int(shop.uid))
	scene._side_view = ""
	scene._selected_uid = int(shop.uid)
	scene._refresh()
	await process_frame
	# 감독 칸 (동료, C-074): 금색 네모 1개 혼자 한 줄 → 12px → 일하는 칸(WorkBox), 빈 감독 칸 「+」 → 동료만
	t.companions["blacksmith"] = {"fatigue": 0, "loyalty": 50}
	t.companions["cook"] = {"fatigue": 0, "loyalty": 50}
	scene._refresh()
	await process_frame
	var frame: Control = scene._side.find_child("SuperviseSlot", true, false)
	var work_box: Control = scene._side.find_child("WorkBox", true, false)
	var hands: Control = scene._side.find_child("HandsPlus", true, false)
	var first_card: Control = work_box.find_child("WorkCards", true, false).get_child(0) if work_box != null else null
	_check(frame != null and work_box != null and hands != null and work_box.is_ancestor_of(hands) and first_card != frame and scene._side.find_child("SupervisePart", true, false) != null and _rect(frame).position.y >= _rect(first_card).end.y,
		"감독 카드는 일꾼 카드 아래 「관리인」 칸에 따로 (C-306)")
	var sup_slot: Button = scene._side.find_child("SupervisePlus", true, false)
	_check(sup_slot.text == "+" and sup_slot.size.x <= 50, "빈 감독 칸: 얼굴 칸 「+」 (%s)" % sup_slot.text)
	await _click(_rect(sup_slot).get_center())
	await process_frame
	var sup_rows: Array = picker.find_child("PickerRows", true, false).get_children().map(func(r: Node) -> String: return String(r.name))
	_check(picker.visible and picker.kind == "supervise" and sup_rows.size() == 2 and sup_rows.all(func(n: String) -> bool: return n.begins_with("Sup_")), "감독 칸 → 동료만 (%s)" % [sup_rows])
	var sup_id: String = String(sup_rows[0]).trim_prefix("Sup_")
	await _click(_rect(picker.find_child(sup_rows[0], true, false)).get_center())
	await process_frame
	_check(not picker.visible and String(shop.assigned) == sup_id, "고르면 감독 · 목록 닫힘")
	var who: Control = scene._side.find_child("SuperviseWho", true, false)
	_check(who != null and who.get_child_count() == 2 and String((who.get_child(1) as Label).text).ends_with("%"), "찬 감독 칸: 이름 · 보너스")
	_check(scene._prompt.text.ends_with("감독을 시작해요"), "쉬던 동료 → 「감독을 시작해요」 (%s)" % scene._prompt.text)
	# 다른 건물 감독 중인 동료를 고르면 옮김: 원래 건물 감독 칸이 빔 + 안내 줄
	var other: Dictionary = {}
	for ob: Dictionary in t.buildings:
		if ob.uid != shop.uid and TerritoryLogic.can_supervise(TerritoryLogic.building_data(ob.id)) and ob.days_left == 0:
			other = ob
			break
	var made_uid: int = 0
	var before: Array = [t.gold, t.wood, t.stone, t.logistics.stock_of.duplicate(true)]
	if other.is_empty():  # 감독 칸이 있는 다른 건물이 없으면 사냥막을 하나 지어 완공시킴 (끝나면 치움)
		var cost: Dictionary = TerritoryLogic.building_data("hunting_lodge").cost()  # 비용만큼만 (많이 주면 넘침 창이 뜸)
		t.gold += int(cost.get("gold", 0))
		t.wood += int(cost.get("wood", 0))
		t.stone += int(cost.get("stone", 0))
		for y in range(t.map.size().y):
			if not other.is_empty():
				break
			for x in range(t.map.size().x):
				if t.place("hunting_lodge", Vector2i(x, y)):
					other = t.buildings[-1]
					made_uid = int(other.uid)
					other.days_left = 0
					other.need = {}
					break
	if other.is_empty():
		_check(false, "감독 칸이 있는 다른 건물이 없음")
	else:
		scene._selected_uid = int(other.uid)
		scene._refresh()
		await process_frame
		await process_frame  # 창 크기가 바뀌는 프레임을 기다림
		(scene._side.find_child("SupervisePlus", true, false) as Button).pressed.emit()  # 앞 목록 줄의 툴팁이 다음 클릭을 먹어서 신호로 누름
		await process_frame
		var move_row: Button = picker.find_child("Sup_" + sup_id, true, false)
		var labels: Array = move_row.find_children("*", "Label", true, false).map(func(l: Label) -> String: return l.text)
		_check(labels.has("%s 감독 중 → 옮김" % TerritoryLogic.building_data(shop.id).display_name), "목록: 「○○ 감독 중 → 옮김」 (%s)" % [labels])
		scene._opening_wait = 60.0  # 서장 완료 줄이 안내 줄을 덮지 않게 (0.5초마다 봄)
		await _click(_rect(move_row).get_center())
		await process_frame
		_check(String(other.assigned) == sup_id and String(shop.assigned) == "", "옮기면 원래 건물 감독 칸이 빔")
		_check(scene._prompt.text.contains("%s → %s 감독으로 옮겼어요" % [TerritoryLogic.building_data(shop.id).display_name, TerritoryLogic.building_data(other.id).display_name]),
			"안내 줄: 옮겼어요 (%s)" % scene._prompt.text)
	t.unassign(sup_id)
	await _test_supervisor_names(scene, shop, picker)
	if made_uid != 0:
		t.buildings.erase(t.by_uid(made_uid))  # 철거 환급이 넘침 창을 띄우지 않게 그냥 지움
		t.logistics.dirty = true
		t.book.assign_jobs()
		t.gold = before[0]
		t.wood = before[1]
		t.stone = before[2]
		t.logistics.stock_of = before[3]
	scene._prompt.text = ""
	t.companions.clear()
	t.pick_sort = "power"
	scene._close_selection()


## C-319: 감독 목록 · 안내 글에 id (s1) 대신 이름. 유닛 데이터가 있는 사람 (볼크)은 전과 같은 이름
func _test_supervisor_names(scene: Control, shop: Dictionary, picker: Control) -> void:
	var t: TerritoryLogic = scene._t
	var run: RunState = scene._run
	var kept: Array = [run.sup_list.duplicate(), run.recruited.duplicate(), run.sup_seq, t.pick_sort]
	if not run.recruited.has("blacksmith"):
		run.recruited.append("blacksmith")
	var hans: String = run.add_supervisor(2, "한스")
	var gaon: String = run.add_supervisor(1, "가온")  # 번호는 뒤, 이름은 앞
	t.pick_sort = "name"
	scene._selected_uid = int(shop.uid)
	scene._refresh()
	await process_frame
	await process_frame
	(scene._side.find_child("SupervisePlus", true, false) as Button).pressed.emit()
	await process_frame
	var texts: Callable = func(id: String) -> Array:
		var row: Node = picker.find_child("Sup_" + id, true, false)
		return row.find_children("*", "Label", true, false).map(func(l: Label) -> String: return l.text) if row != null else []
	_check(texts.call(hans).has("한스 ★★") and not texts.call(hans).any(func(s: String) -> bool: return s.contains(hans)), "감독 목록: 번호가 아니라 이름 (%s)" % [texts.call(hans)])
	_check(texts.call("blacksmith").any(func(s: String) -> bool: return s.begins_with(Units.of("blacksmith").display_name + " ★")), "유닛 데이터가 있는 사람은 그대로 (%s)" % [texts.call("blacksmith")])
	var order: Array = picker.find_child("PickerRows", true, false).get_children().map(func(r: Node) -> String: return String(r.name))
	_check(order.find("Sup_" + gaon) < order.find("Sup_" + hans), "이름순 = 보이는 이름 순서 (%s)" % [order])
	(picker.find_child("Sup_" + hans, true, false) as Button).pressed.emit()
	await process_frame
	_check(String(shop.assigned) == hans and scene._prompt.text.begins_with("한스: "), "안내 글도 이름 (%s)" % scene._prompt.text)
	t.unassign(hans)
	run.sup_list.assign(kept[0])
	run.recruited.assign(kept[1])
	run.sup_seq = kept[2]
	t.pick_sort = kept[3]
	run.sync_companions_to_territory()


## C-079 (C-067 이어서): 묶음 칸 클릭 → 그 묶음만 칸 바로 아래로 (여러 개 동시에) · ▲ 하나만 접기 · Esc 전부 · 줄 툴팁 · 「+n」은 묶음 칸 아래, 식량 = 음식 + 과일
func _test_stock_groups(scene: Control) -> void:
	print("[C-079 자원 바 묶음 칸 · 펼침]")
	var t: TerritoryLogic = scene._t
	var lg: Logistics = t.logistics
	var hud: TerritoryHud = scene._hud
	hud.close_popup()
	hud.close_drops()
	lg.stock_of["fruit"] = 4
	lg.seen["plank"] = true
	lg.seen["grain"] = true
	lg.seen.erase("ore")
	lg.seen.erase("steel")
	lg.stock_of.erase("ore")
	lg.stock_of.erase("steel")
	scene._refresh()
	await process_frame
	var food_cell: Dictionary = hud._cells.food
	_check((food_cell.value as Label).text == str(t.kitchen.total() + 4), "식량 칸 숫자 = 음식 인분 + 과일 (%s)" % (food_cell.value as Label).text)
	_check(String(food_cell.panel.tooltip_text).begins_with("식량 %d — 바로 먹을 수 있는 것" % t.edible()) and String(food_cell.panel.tooltip_text).contains("과일 4 / "), "식량 툴팁: 첫 줄 · 과일 줄")
	_check((hud._cells.wood.value as Label).text == str(lg.stock("wood") + lg.stock("plank")), "나무류 칸 숫자 = 나무 + 판자")
	_check(hud._cells.metal.panel.modulate.a < 0.9, "금속류는 한 번도 없어서 흐림")
	# 나무류 → 나무 · 판자 두 줄만, 칸 바로 아래
	await _click(_rect(hud._cells.wood.panel).get_center())
	await process_frame
	await process_frame
	var wood_drop: Control = hud._drops.get("wood")
	var rows: Array[String] = []
	if wood_drop != null:
		for row in wood_drop.find_children("Row_*", "HBoxContainer", true, false):
			rows.append(row.name)
	_check(rows == ["Row_wood", "Row_plank"], "나무류 펼침 = 나무 · 판자 두 줄 (%s)" % [rows])
	var cell: Control = hud._cells.wood.panel
	_check(wood_drop != null and absf(wood_drop.global_position.x - cell.global_position.x) < 2 and wood_drop.global_position.y > cell.global_position.y + cell.size.y - 1, "목록이 나무류 칸 바로 아래")
	var wood_row: Control = wood_drop.find_child("Row_wood", true, false) if wood_drop != null else null
	_check(wood_row != null and wood_row.tooltip_text == lg.row_tip("wood") and wood_row.tooltip_text.contains(" · 오늘 +"), "줄 툴팁 「나무 n / 상한 · 오늘 + · −」 (%s)" % (wood_row.tooltip_text if wood_row != null else "-"))
	_check(wood_row != null and wood_row.find_child("Fill", true, false) != null, "줄 오른쪽 세로 막대")
	# 식량도 같이 열기 → 먹을 것 / 재료
	await _click(_rect(food_cell.panel).get_center())
	await process_frame
	_check(hud._drops.has("wood") and hud._drops.has("food"), "식량도 누르면 두 목록이 같이 열림")
	var food_drop: Control = hud._drops.get("food")
	_check(food_drop != null and food_drop.find_child("Row_fruit", true, false) != null and food_drop.find_child("Ingredients", true, false) != null, "식량 목록: 과일 줄 · 재료 구분 줄")
	# 금속류 (흐림) → 「아직 없음」
	await _click(_rect(hud._cells.metal.panel).get_center())
	await process_frame
	_check(hud._drops.has("metal") and _find_label(hud._drops.metal, "아직 없음") != null, "흐린 금속류 누르면 「아직 없음」")
	# 숫자가 바뀌면 그 자리에서 새로 (목록 노드는 그대로)
	var row_before: Control = hud._drops.wood.find_child("Row_wood", true, false)
	lg.add("wood", 3)
	scene._refresh()
	await process_frame
	_check(hud._drops.wood.find_child("Row_wood", true, false) == row_before and (row_before.get_node("Text") as Label).text == "나무 %d" % lg.stock("wood"), "숫자가 바뀌어도 줄은 그대로 · 글만 새로")
	# 「+3 과일」은 펼친 식량의 과일 줄 옆, 「+1 철광석」은 금속류 칸 아래
	var before: int = scene.get_children().size()
	hud.close_drop("metal")
	await process_frame
	hud.show_gains([{"res": "fruit", "n": 3}, {"res": "ore", "n": 1}])
	var gain: Label = null
	var ore: Label = null
	for child in scene.get_children().slice(before):
		if child is Label and (child as Label).text == "+3 과일":
			gain = child
		if child is Label and (child as Label).text == "+1 철광석":
			ore = child
	var fruit_row: Control = hud._drops.food.find_child("Row_fruit", true, false)
	_check(gain != null and fruit_row != null and absf(gain.global_position.y + 2 - fruit_row.global_position.y) < 2, "「+3 과일」이 펼친 과일 줄 옆")
	var metal_panel: Control = hud._cells.metal.panel
	_check(ore != null and absf(ore.global_position.x + 20 - (metal_panel.global_position.x + metal_panel.size.x * 0.5)) <= 13, "「+1 철광석」이 금속류 칸 아래")
	# ▲ 손잡이: 나무류만 접힘
	var fold: Button = hud._drops.wood.find_child("DropFold", true, false)
	await _click(_rect(fold).get_center())
	await process_frame
	_check(not hud._drops.has("wood") and hud._drops.has("food"), "나무류 ▲ → 나무류만 접힘")
	await _key(KEY_ESCAPE)
	_check(not hud.drops_open(), "Esc → 열린 묶음 모두 접힘")
	lg.stock_of["fruit"] = 0
	scene._refresh()


## C-077: 가공 건물 창 「만들 수 [−] n [+] [∞ 계속]」 · Shift 5씩 · 직접 입력 · 다 만들면 알림 (누르면 그 건물)
func _test_craft_ui(scene: Control) -> void:
	var t: TerritoryLogic = scene._t
	var lg: Logistics = t.logistics
	scene._set_mode(scene.Mode.SELECT)
	t.buildings.append({"uid": t.next_uid, "id": "smelter", "pos": t.map.castle_rect().position + Vector2i(-12, 12), "days_left": 0, "assigned": "", "level": 1, "upgrading": false})
	t.next_uid += 1
	var saw: Dictionary = t.buildings[-1]
	lg.new_craft(saw)
	lg.dirty = true
	scene._selected_uid = int(saw.uid)
	scene._side_view = ""
	scene._refresh()
	await process_frame
	var plus: Button = scene._side.find_child("CraftPlus", true, false)
	var amount: LineEdit = scene._side.find_child("CraftAmount", true, false)
	_check(plus != null and amount != null and amount.text == "0" and lg.craft_badge(saw) == "0", "새 제련소 창: 「만들 수 0」 · 지도 머리 0")
	if plus == null:
		return
	await _press(plus)
	await _press(scene._side.find_child("CraftPlus", true, false))
	_check(int(lg.craft(saw).goal) == 2 and (scene._side.find_child("CraftAmount", true, false) as LineEdit).text == "2", "「+」 두 번 → 2")
	var shift_plus: Button = scene._side.find_child("CraftPlus", true, false)
	var pos: Vector2 = shift_plus.get_global_rect().get_center()
	for pressed in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = pressed
		e.shift_pressed = true
		e.position = pos
		e.global_position = pos
		root.push_input(e)
		await process_frame
	_check(int(lg.craft(saw).goal) == 7, "Shift + 「+」 → 5씩 (7, 지금 %d)" % int(lg.craft(saw).goal))
	await _press(scene._side.find_child("CraftMinus", true, false))
	_check(int(lg.craft(saw).goal) == 6, "「−」 → 6")
	amount = scene._side.find_child("CraftAmount", true, false)
	amount.text = "12"
	amount.text_submitted.emit("12")
	await process_frame
	_check(int(lg.craft(saw).goal) == 12, "숫자 직접 입력 12 → Enter")
	await _press(scene._side.find_child("CraftLoop", true, false))
	_check(lg.craft(saw).mode == "loop" and (scene._side.find_child("CraftAmount", true, false) as LineEdit).text == "∞" and lg.craft_badge(saw) == "∞", "「∞ 계속」 → ∞")
	await _press(scene._side.find_child("CraftLoop", true, false))
	_check(lg.craft(saw).mode == "count" and int(lg.craft(saw).goal) == 12, "다시 누르면 마지막 수 12")
	# 다 만들면 금색 알림 → 누르면 그 건물 창
	lg.craft(saw).done = 11
	lg._craft_made(saw)
	scene._selected_uid = 0
	scene._refresh()
	await process_frame
	# 알림은 아래 「지금 가장 급한 일」 줄 (✓, 더 급한 일이 있으면 「+n」 뒤에). 그 줄을 이 알림으로 맞추고 클릭
	var tabs: RefCounted = scene._tabs
	var items: Array = tabs.urgent_items().filter(func(it: Dictionary) -> bool: return it.get("notice", false))
	_check(items.size() == 1 and String(items[0].text) == "제련소: 강철 12개를 다 만들었습니다" and lg.craft_badge(saw) == "✓", "다 만들면 알림 「제련소: 강철 12개를 다 만들었습니다」 · 머리 ✓")
	if items.size() == 1:
		tabs._urgent_item = items[0]
		tabs.urgent.text = "✓ " + String(items[0].text)
		tabs.urgent.visible = true
		await process_frame
		await _click(tabs.urgent.get_global_rect().get_center())
		await process_frame
		_check(scene._selected_uid == int(saw.uid) and bool(lg.craft(saw).told) and tabs.urgent_items().filter(func(it: Dictionary) -> bool: return it.get("notice", false)).is_empty(),
			"알림 줄을 누르면 제련소 창 → 알림 사라짐")
	t.buildings.erase(saw)
	lg.dirty = true
	scene._selected_uid = 0
	scene._refresh()
	await _test_keep_ui(scene)


## C-303: 제재소 창 「채울 수 30」 · 두 채가 숫자 하나 · 막대 = 지금 양 · 한 줄 까닭 · 창이 안 깨짐
func _test_keep_ui(scene: Control) -> void:
	print("[C-303 판자 · 벽돌 채우기]")
	var t: TerritoryLogic = scene._t
	var lg: Logistics = t.logistics
	var kept: Dictionary = lg.keep_goal.duplicate()
	var stock: Array = [t.wood, t.plank]
	var saws: Array[Dictionary] = []
	for x: int in [-12, -6]:
		t.buildings.append({"uid": t.next_uid, "id": "sawmill", "pos": t.map.castle_rect().position + Vector2i(x, 12), "days_left": 0, "assigned": "", "level": 1, "upgrading": false})
		t.next_uid += 1
		saws.append(t.buildings[-1])
		lg.new_craft(saws[-1])
	lg.dirty = true
	lg.keep_goal.clear()
	t.plank = 12
	t.wood = 20
	var show := func(b: Dictionary) -> void:
		scene._selected_uid = int(b.uid)
		scene._side_view = ""
		scene._refresh()
		await process_frame
		await process_frame
	var texts := func() -> Array:
		return scene._side.find_children("*", "Label", true, false).map(func(l: Label) -> String: return l.text)
	await show.call(saws[0])
	var amount: LineEdit = scene._side.find_child("CraftAmount", true, false)
	var bar: ProgressBar = scene._side.find_child("CraftBar", true, false)
	_check(amount != null and amount.text == "30" and texts.call().has("채울 수") and not texts.call().has("만들 수") and bar.max_value == 30 and bar.value == 12, "새 제재소: 「채울 수 30」 · 막대 12 / 30")
	_check(texts.call().any(func(x: String) -> bool: return x.begins_with("판자 12 / 30 · ")) and lg.craft_badge(saws[0]) == "12/30", "한 줄 · 머리 12/30 (%s)" % lg.craft_status(saws[0]))
	await _press(scene._side.find_child("CraftPlus", true, false))
	await show.call(saws[1])
	_check((scene._side.find_child("CraftAmount", true, false) as LineEdit).text == "31", "한 곳에서 31로 바꾸면 다른 제재소도 31")
	await _press(scene._side.find_child("CraftLoop", true, false))
	_check((scene._side.find_child("CraftAmount", true, false) as LineEdit).text == "∞" and lg.craft_badge(saws[0]) == "∞", "「∞ 계속」 → ∞")
	await _press(scene._side.find_child("CraftLoop", true, false))
	_check((scene._side.find_child("CraftAmount", true, false) as LineEdit).text == "30", "다시 누르면 30")
	t.plank = 30  # 다 참 · 0이어도 창이 그려짐 (주문 칸이 없는 건물)
	await show.call(saws[1])
	_check(texts.call().has("30개를 다 채워 쉬는 중 (쓰면 바로 다시)") and lg.craft_badge(saws[1]) == "✓", "다 차면 까닭 · 머리 ✓")
	lg.set_craft_goal(saws[1], 0)
	await show.call(saws[1])
	_check(texts.call().has("채울 수가 0이라 쉬는 중") and texts.call().has("채울 수 0 — 정해야 일합니다"), "0이면 까닭")
	for b: Dictionary in saws:
		t.buildings.erase(b)
	lg.keep_goal = kept
	t.wood = stock[0]
	t.plank = stock[1]
	lg.dirty = true
	scene._selected_uid = 0
	scene._refresh()


## C-130: 식당 · 빵집 창 「목표 [−] n [+]」 (5씩) · 메뉴 체크 · 🔒 다음 레벨 · 빵집은 「만들 수」 없음
func _test_dish_ui(scene: Control) -> void:
	print("[C-130 식당 · 빵집 목표량]")
	var t: TerritoryLogic = scene._t
	var k: Kitchen = t.kitchen
	scene._set_mode(scene.Mode.SELECT)
	var made: Array[Dictionary] = []
	for entry: Array in [["canteen", Vector2i(-12, 12)], ["bakery", Vector2i(-12, 20)]]:
		t.buildings.append({"uid": t.next_uid, "id": entry[0], "pos": t.map.castle_rect().position + entry[1], "days_left": 0, "assigned": "", "level": 1, "upgrading": false})
		t.next_uid += 1
		made.append(t.buildings[-1])
	t.logistics.dirty = true
	var hall: Dictionary = made[0]
	scene._selected_uid = int(hall.uid)
	scene._side_view = ""
	scene._refresh()
	await process_frame
	var amount: LineEdit = scene._side.find_child("TargetAmount", true, false)
	var stew: CheckBox = scene._side.find_child("Menu_fish_stew", true, false)
	var day1: int = k.target(hall)
	_check(amount != null and k.target_mode(hall) == "day1" and amount.text == str(day1) and scene._side.find_child("CraftRow", true, false) == null and stew != null and stew.disabled and stew.text.contains("🔒2레벨"),
		"새 식당 창: 목표 1일치 (C-307) · 「만들 수」 없음 · 생선 스튜 🔒2레벨")
	if amount == null:
		return
	await _press(scene._side.find_child("Target_max", true, false))
	_check(k.target(hall) == k.cap(hall) and (scene._side.find_child("TargetAmount", true, false) as LineEdit).text == str(k.cap(hall)), "「최대」 → 보관 상한 %d (C-307)" % k.cap(hall))
	await _press(scene._side.find_child("Target_day1", true, false))
	_check(k.target(hall) == day1, "「1일치」 → %d" % day1)
	await _press(scene._side.find_child("TargetPlus", true, false))
	_check(k.target(hall) == day1 + 5 and (scene._side.find_child("TargetAmount", true, false) as LineEdit).text == str(day1 + 5), "「+」 → %d (5씩)" % (day1 + 5))
	await _press(scene._side.find_child("TargetMinus", true, false))
	await _press(scene._side.find_child("TargetMinus", true, false))
	_check(k.target(hall) == maxi(day1 - 5, 0), "「−」 두 번 → %d" % (day1 - 5))
	var porridge: CheckBox = scene._side.find_child("Menu_porridge", true, false)
	_check(porridge.button_pressed and not porridge.disabled, "1레벨 메뉴 귀리죽은 켜져 있음")
	await _press(porridge)
	_check(not Kitchen.menu_on(hall, "porridge") and not (scene._side.find_child("Menu_porridge", true, false) as CheckBox).button_pressed, "귀리죽 체크를 끄면 메뉴에서 빠짐")
	await _press(scene._side.find_child("Menu_porridge", true, false))
	_check(Kitchen.menu_on(hall, "porridge"), "다시 누르면 켜짐")
	scene._selected_uid = int(made[1].uid)
	scene._refresh()
	await process_frame
	_check(scene._side.find_child("TargetRow", true, false) != null and scene._side.find_child("CraftRow", true, false) == null and scene._side.find_child("Menu_fruit_bread", true, false) != null,
		"빵집 창: 목표 줄 · 과일 빵 메뉴 · 「만들 수」 없음")
	for b in made:
		t.buildings.erase(b)
	t.logistics.dirty = true
	scene._selected_uid = 0
	scene._refresh()


## C-081 · C-116: 나무가 모자라도 오두막을 놓음 → 예비 현장 (그림자 초록 · 안내 「예비 현장」 · 현장 창 창고 / 비용 · 먼저 ▲) · 일 현황 「재료 기다림」
func _test_blueprint_ui(scene: Control) -> void:
	print("[C-081 예비 현장 화면]")
	var t: TerritoryLogic = scene._t
	var grid = scene._grid
	scene._set_mode(scene.Mode.SELECT)
	scene._tabs.toggle("")
	var spot := Vector2i(-1, -1)
	var c: Vector2 = t.castle_center()
	for r in range(3, 20):
		for dy in range(-r, r + 1):
			for dx in range(-r, r + 1):
				var p := Vector2i(int(c.x) + dx, int(c.y) + dy)
				if spot.x < 0 and t.place_block_reason("house", p) == "":
					spot = p
	_check(spot.x >= 0, "오두막 놓을 빈 땅 찾음 %s" % spot)
	if spot.x < 0:
		return
	var keep: Dictionary = {"wood": t.wood, "stone": t.stone}
	t.wood = 0
	t.stone = 0
	grid.focus_cell(Vector2(spot) + Vector2(1, 1))
	scene._start_build("house")
	await process_frame
	_check(t.place_block_reason("house", spot) == "", "나무 0이어도 그림자 초록 (놓을 수 있음)")
	var count: int = t.buildings.size()
	await _click(grid.global_position + grid.cell_to_screen(Vector2(spot) + Vector2(0.5, 0.5)))
	_check(t.buildings.size() == count + 1 and t.is_pending_site(t.buildings[-1]), "땅 클릭 → 예비 현장")
	if t.buildings.size() == count:
		t.wood = keep.wood
		t.stone = keep.stone
		return
	var b: Dictionary = t.buildings[-1]
	_check(scene._prompt.text.contains("예비 현장") and scene._prompt.text.contains("나무 0 / 10"), "안내: 예비 현장 (나무 0 / 10) (%s)" % scene._prompt.text)
	_check(t.work_status().any(func(w: Dictionary) -> bool: return w.id == "blueprint" and int(w.count) >= 1), "일 현황 「재료 기다림」")
	scene._set_mode(scene.Mode.SELECT)
	scene._selected_uid = int(b.uid)
	scene._side_view = ""
	scene._refresh()
	await process_frame
	var cost_box: Node = scene._side.find_child("BlueprintCost", true, false)
	var wood_line: Label = scene._side.find_child("Need_wood", true, false)
	_check(cost_box != null and wood_line != null and wood_line.text == "나무 0 / 10", "현장 창: 비용 줄 「나무 0 / 10」")
	_check(scene._side.find_child("BlueprintFirst", true, false) != null, "현장 창: 「먼저 ▲」")
	t.logistics.add("wood", 2)
	scene._refresh()
	await process_frame
	wood_line = scene._side.find_child("Need_wood", true, false)
	_check(wood_line != null and wood_line.text == "나무 2 / 10" and t.wood == 2 and t.is_pending_site(b), "나무 2가 들어오면 창고에 그대로 (자원 바 나무 2, 현장 창 창고 / 비용, C-116)")
	var need: int = t.pending_need_total("wood") + t.pending_need_total("plank")
	_check(String(scene._hud._cells.wood.panel.tooltip_text).ends_with("\n기다리는 현장에 필요 %d" % need) and need >= 6, "나무류 툴팁 「기다리는 현장에 필요 %d」 (나무 · 판자 합)" % need)
	t.demolish(int(b.uid))
	_check(t.wood == 2, "예비 현장 철거 → 낸 것이 없어 창고 그대로 (나무 2)")
	scene._selected_uid = 0
	t.wood = keep.wood
	t.stone = keep.stone
	scene._refresh()


## C-116: 식사 기준 [−][+] (30~80, 10씩) · [즉시 취침] → 확인 창 [예] → 모두 집으로 · 근무 글 「잠 · 06:00까지」
func _test_meal_sleep(scene: Control) -> void:
	print("[C-116 식사 기준 · 즉시 취침]")
	var t: TerritoryLogic = scene._t
	var hud: TerritoryHud = scene._hud
	var was: int = t.meal_line
	await _click(_rect(hud._meal_more).get_center())
	hud.tick(0.0)
	_check(t.meal_line == mini(was + 10, 80) and hud._meal_label.text == "식사 %d" % t.meal_line, "식사 + → %d (%s)" % [t.meal_line, hud._meal_label.text])
	await _click(_rect(hud._meal_less).get_center())
	_check(t.meal_line == was or was == 80, "식사 − → 다시 %d" % t.meal_line)
	if not t.can_sleep_now() or scene._day_done or scene._run.manual_bedtime():
		print("  (근무가 이미 끝났거나 첫 사냥 전 날 (자면 하루가 끝남): 즉시 취침 [예]는 로직 테스트로)")
		return
	await _click(_rect(hud._sleep_button).get_center())
	await process_frame
	_check(ConfirmBox.is_open() and String(ConfirmBox.current.find_child("ConfirmYes", true, false).text) != "", "[즉시 취침] → 확인 창")
	if root.find_child("ConfirmPanel", true, false) == null:
		return
	await _press(ConfirmBox.current.find_child("ConfirmYes", true, false))
	await process_frame
	hud.tick(0.0)
	var at_work: int = t.logistics.agents.values().filter(func(a: Dictionary) -> bool: return String(a.get("kind", "")) == "seat").size()
	_check(not t.can_sleep_now() and t.work_end() == t.minute and at_work == 0, "[예] → 오늘 근무 끝 = 지금, 칸에 남은 사람 없음 (%d)" % at_work)
	_check(hud._hours_label.text.ends_with("잠 · 06:00까지"), "근무 글 「잠 · 06:00까지」 (%s)" % hud._hours_label.text)


## 상점 (C-086): 상인 방문 [좋다] → 상점 클릭 → ▶ → 사기 → Tab → 팔기 → 확인 창 예 → Esc
func _test_shop(scene: Control) -> void:
	print("[상점 C-086]")
	var t: TerritoryLogic = scene._t
	t.shop.state = "none"
	t.research.done["trade"] = true  # 연구 「장사」 끝 (C-189)
	scene._set_mode(scene.Mode.SELECT)
	var keep_minute: float = scene._minute
	scene._minute = TerritoryHud.DAY_START + 200.0
	scene._check_merchant()
	await process_frame
	_check(is_instance_valid(scene._talk), "연구 「장사」가 끝나면 바로 상인 대화창 (아침이 아니어도, C-189)")
	if is_instance_valid(scene._talk):
		scene._talk.chosen.emit("ShopYes")
	await process_frame
	_check(t.shop.state == "unlocked" and t.unlocks.fresh.has("shop") and t.build_lock("shop") == "", "[좋다] → 상점 「새로」 점")
	t.buildings.append({"uid": t.next_uid, "id": "shop", "pos": Vector2i(1, 1), "days_left": 0, "assigned": "", "level": 1, "upgrading": false,
		"build_min": 0.0, "work_min": 0.0, "need": {}, "cost": {}})
	t.next_uid += 1
	t.gold = 500
	scene._refresh()
	scene.open_shop()
	await process_frame
	await process_frame
	var screen: ShopScreen = scene._shop_screen
	_check(is_instance_valid(screen) and screen.tab == "buy", "상점 화면이 [사기] 탭으로 열림")
	if not is_instance_valid(screen):
		scene._minute = keep_minute
		return
	var minute: float = scene._minute
	await process_frame
	_check(scene._minute == minute, "상점 화면이 열려 있는 동안 시계 멈춤")
	var first: int = screen.index
	await _press(screen.find_child("ShopNext", true, false))
	_check(screen.index == (first + 1) % screen.entries().size(), "▶ → 다음 물건")
	var potion: int = screen.entries().find(screen.entries().filter(func(e: Dictionary) -> bool: return e.id == "potion_small")[0])
	screen.index = potion
	screen.refresh()
	var gold: int = t.gold
	await _press(screen.find_child("ShopAction", true, false))
	_check(t.gold == gold - t.shop.price_of(screen.current()) and int(screen.current().left) == 2, "회복약 사기 → 금화 줄고 남은 수 2 / 3")
	for next: String in ["sell", "deal", "buy", "sell"]:
		await _tap_tab()
		_check(screen.tab == next, "Tab → %s 탭 (C-298)" % next)
	t.wood = maxi(t.wood, 30)
	var wood: int = t.wood
	screen.index = screen.entries().find(screen.entries().filter(func(e: Dictionary) -> bool: return e.kind == "resource" and e.id == "wood")[0])
	screen.refresh()
	gold = t.gold
	await _press(screen.find_child("ShopAction", true, false))
	await process_frame
	_check(ConfirmBox.is_open(), "팔기는 확인 창")
	if ConfirmBox.is_open():
		await _press(ConfirmBox.current.yes_button)
	await process_frame
	_check(t.wood == wood - 10 and t.gold == gold + 5, "나무 10 팔기 → 금화 +5")
	var esc := InputEventKey.new()
	esc.keycode = KEY_ESCAPE
	esc.physical_keycode = KEY_ESCAPE
	esc.pressed = true
	Input.parse_input_event(esc)
	await process_frame
	await process_frame
	_check(not is_instance_valid(scene._shop_screen), "Esc → 상점 화면 닫힘")
	scene._minute = keep_minute


## C-099: 갈림길 면접 「모험가 지원자」 카드 → [모험가로 받기] (빈 침대가 있을 때만) → 모험가 목록
func _test_hunter_gate(scene: Control) -> void:
	print("[모험가 지원자 C-099]")
	var t: TerritoryLogic = scene._t
	var run: RunState = scene._run
	var before: int = run.hunter_list.size()
	t.gate.gate_day = t.day
	t.gate.applicants = [t.gate._make_hunter()]
	t.gate.total_today = 1
	t.hunter_room_free = 0
	scene._first_ui.show_gate(func() -> void: pass)
	await process_frame
	var take: Button = _find_button(scene._report_box, "길드가 없어요")
	_check(take != null and take.disabled, "길드가 없으면 [받기] 잠김")
	t.hunter_room_free = 1
	scene._first_ui.show_gate(func() -> void: pass)
	await process_frame
	await process_frame
	take = _find_button(scene._report_box, "동료로 받기")
	_check(take != null and not take.disabled and _has_text(scene._report_box, "모험가 지원자"), "모험가 지원자 카드 · [동료로 받기] (C-121)")
	var room: bool = run.hunter_room()
	if take != null:
		await _press(take)
	_check(run.hunter_list.size() == before + 1 if room else run.hunter_waiting.size() == 1, "받으면 동료가 하나 늚 (침대가 차 있으면 기다림)")
	scene._report_box.visible = false
	# 침대가 찼을 때 (C-121): 「누구를 내보낼까요?」 → 내보낸 동료는 영지민
	if run.hunter_list.is_empty():
		run.add_hunter(1, "warrior")
	if run.hunter_waiting.is_empty():
		run.hunter_waiting.append({"star": 2, "job": "archer", "name": "새동료", "named": "", "why": "갈림길 면접"})
	var new_name: String = String(run.hunter_waiting[0].name)
	var out_id: String = String(run.hunter_list[0].id)
	var count: int = run.hunter_list.size()
	var people: int = t.book.people.size()
	for i in 6:
		await process_frame
	var question: Label = ConfirmBox.current.find_child("ConfirmQuestion", true, false) if ConfirmBox.is_open() else null
	var out_button: Button = ConfirmBox.current.find_child("Dismiss_" + out_id, true, false) if ConfirmBox.is_open() else null
	_check(question != null and question.text == "누구를 내보낼까요?" and out_button != null and ConfirmBox.current.find_child("DismissNone", true, false) != null, "침대가 차면 「누구를 내보낼까요?」 창 (동료마다 버튼 · 새 사람 돌려보내기)")
	if out_button != null:
		out_button.pressed.emit()
	for i in 4:
		await process_frame
	_check(run.hunter_waiting.is_empty() and run.hunter_list.size() == count and run.hunter(out_id).is_empty() and run.hunter_list.any(func(h: Dictionary) -> bool: return String(h.name) == new_name) and t.book.people.size() == people,
		"고른 동료를 내보내고 (영지를 떠남 · 영지민 그대로, C-166) 새 동료를 받음")


func _tap_tab() -> void:
	for down: bool in [true, false]:
		var key := InputEventKey.new()
		key.keycode = KEY_TAB
		key.physical_keycode = KEY_TAB
		key.pressed = down
		Input.parse_input_event(key)
		await process_frame


## C-099: 어둠의 상인 화면 = 상점 화면 (사기만 · 어두운 색) · 노예는 확인 창
func _test_dark_cart(scene: Control) -> void:
	print("[어둠의 상인 C-099]")
	var t: TerritoryLogic = scene._t
	t.dark_merchant.fill(9, t.rng)
	t.gold = 999
	t.blood = 99
	var layer := CanvasLayer.new()
	layer.layer = 30
	scene.add_child(layer)
	var screen := ShopScreen.new()
	screen.setup(t, "buy", t.dark_merchant)
	layer.add_child(screen)
	await process_frame
	var sell: Button = screen.find_child("ShopSellTab", true, false)
	_check(screen.dark and sell != null and not sell.visible and _has_text(screen, "검은 마차"), "어둠의 상인: 팔기 탭 없음 · 제목")
	await _tap_tab()
	_check(screen.tab == "buy" and not screen.find_child("ShopTabs", true, false).visible, "탭 줄 없음 · Tab을 눌러도 사기 그대로")
	screen.index = screen.entries().find_custom(func(e: Dictionary) -> bool: return e.kind == "slave")
	screen.refresh()
	var people: int = t.book.people.size()
	await _press(screen.find_child("ShopAction", true, false))
	await process_frame
	_check(ConfirmBox.is_open() and ConfirmBox.current != null, "노예를 사려면 확인 창")
	if ConfirmBox.is_open():
		await _press(ConfirmBox.current.yes_button)
	await process_frame
	_check(t.book.people.size() == people + 1, "[예] → 영지민 +1")
	screen.index = screen.entries().find_custom(func(e: Dictionary) -> bool: return e.kind == "gear")
	screen.refresh()
	var gold: int = t.gold
	await _press(screen.find_child("ShopAction", true, false))
	_check(t.gold < gold and root.find_child("ConfirmPanel", true, false) == null, "장비는 바로 삼")
	screen.close()
	layer.queue_free()
	await process_frame


## 영주 집 창의 [의뢰] 탭 (C-336): 붙기 전엔 탭 없음 → 그림 속 게시판 클릭 = [의뢰] · 집 클릭 = [영주 집] · 받기 · 넘기기 · 포기 (확인 창) · 까닭 글 · 시계는 안 멈춤 · Esc로 닫기
func _test_quest_board(scene: Control) -> void:
	print("[영주 집 의뢰 탭 C-336]")
	var t: TerritoryLogic = scene._t
	var grid: Control = scene._grid
	var keep_day: int = t.day
	var keep_stage: int = t.stage
	t.day = maxi(t.day, 4)  # 의뢰는 4일부터
	t.audit.envoy_choice = "polite"  # C-136: 4일 남작의 사자 창이 뜨지 않게
	var qb: QuestBoard = t.quest_board
	var had_study: bool = t.research.done.has("ledger")
	var was_built: bool = qb.built_before
	var was_realm: bool = t.realm_money
	t.realm_money = false
	t.research.done.erase("ledger")
	qb.built_before = false
	qb.offers.clear()
	qb.active.clear()
	qb.first_filled = false
	scene._set_mode(scene.Mode.SELECT)
	scene._close_selection()
	grid.focus_cell(t.castle_center())
	await process_frame
	await process_frame
	var door: Vector2 = _cell(grid, Vector2(18.5, 18.5))  # 영주 집 바닥 한가운데
	_check(not qb.is_up() and grid.lord_house_art(t) == HouseBuildFx.art(t.stage) and grid.board_rect(t).size == Vector2.ZERO, "붙기 전: 영주 집 그림 그대로 · 누를 게시판 없음")
	await _click(door)
	_check(scene._castle_selected and scene._side.find_child("CastleTabs", true, false) == null and scene._select_foot.find_child("StageUpButton", true, false) != null, "붙기 전: 영주 집 창에 탭 줄 없음 (지금 창 그대로)")
	_check(not TerritoryTabs.CHIPS.any(func(chip: Array) -> bool: return (chip[2] as Array).has("quest_board")), "건설 창 마을 칩에 의뢰 게시판 없음")
	scene._close_selection()
	# 붙음: 세 단계 모두 그림 속 게시판 네모가 눌림
	qb.built_before = true
	for stage: int in [3, 2, 1]:
		t.stage = stage
		scene._close_selection()
		scene._refresh()
		grid.focus_cell(t.castle_center())
		await process_frame
		await process_frame
		var box: Rect2 = grid.board_rect(t)
		var ok: bool = grid.lord_house_art(t).ends_with("_board") and box.size.x > 4.0
		for spot: Vector2 in [box.position + Vector2(2, 2), box.end - Vector2(2, 2), box.get_center()]:
			scene._close_selection()
			await _click(grid.global_position + spot)
			if not (scene._castle_selected and scene._castle_tab == "quests"):
				ok = false
		_check(ok, "%d단계: 게시판 끝까지 눌림 → [의뢰] 탭 (%s · %s)" % [stage, grid.lord_house_art(t), box])
	var minute: float = scene._minute
	var tabs: Control = scene._side.find_child("CastleTabs", true, false)
	_check(tabs != null and qb.first_filled and scene._side.find_child("QuestNotes", true, false) != null and not scene._select_foot.visible, "[의뢰] 탭: 첫 쪽지가 바로 · 아래 [승급 의식] 단추는 없음")
	var quest_tab: Button = scene._side.find_child("CastleTab_quests", true, false)
	_check(quest_tab != null and quest_tab.text == ("의뢰 %d" % qb.note_count() if qb.note_count() > 0 else "의뢰"), "탭 이름 「의뢰 n」 = 걸린 쪽지 + 영입 쪽지 (%s)" % (quest_tab.text if quest_tab != null else "-"))
	await _click(_cell(grid, Vector2(18.5, 18.5)))
	_check(scene._castle_selected and scene._castle_tab == "house" and scene._select_foot.find_child("StageUpButton", true, false) != null and scene._side.find_child("CastleTabs", true, false) != null, "집을 누르면 [영주 집] 탭 (탭 줄은 보임)")
	await _press(scene._side.find_child("CastleTab_quests", true, false))
	_check(scene._castle_tab == "quests" and scene._side.find_child("QuestCount", true, false) != null, "탭 단추 [의뢰] → 의뢰 탭")
	# 가져오기 쪽지를 하나 걸고 받기
	qb.offers.clear()
	qb.offers.append(qb._make(QuestBoard.data("lodge_hide"), t.rng))
	qb.offers.append(qb._make(QuestBoard.data("wolf_pack"), t.rng))
	qb.offers.append(qb._make(QuestBoard.data("hungry_meat"), t.rng))
	scene._refresh()
	await process_frame
	await process_frame
	var uid: int = int(qb.offers[0].uid)
	await _press(scene._side.find_child("Accept_%d" % uid, true, false))
	_check(qb.active.size() == 1 and scene._side.find_child("Active_%d" % uid, true, false) != null, "[받기] → 받은 의뢰 줄 (%d)" % qb.active.size())
	var count: Label = scene._side.find_child("QuestCount", true, false)
	_check(count != null and count.text == "받은 의뢰 1 / 2", "받은 의뢰 1 / 2 (%s)" % (count.text if count != null else "-"))
	t.items["hide"] = 0
	scene._refresh()
	await process_frame
	var give: Button = scene._side.find_child("TurnIn_%d" % uid, true, false)
	var row: Control = scene._side.find_child("Active_%d" % uid, true, false)
	_check(give != null and give.disabled and row != null and _has_text(row, "가죽 모자람"), "가죽이 없으면 [넘기기] 꺼짐 · 까닭이 줄 아래 글로")
	# 가득: [받기]가 회색 + 빨간 글
	var second: int = int(qb.offers[0].uid)
	await _press(scene._side.find_child("Accept_%d" % second, true, false))
	await process_frame
	var third: int = int(qb.offers[0].uid)
	var full: Button = scene._side.find_child("Accept_%d" % third, true, false)
	var note: Control = scene._side.find_child("Note_%d" % third, true, false)
	_check(qb.active.size() == 2 and full != null and full.disabled and note != null and _has_text(note, "받은 의뢰가 가득 (2개)"), "가득이면 [받기] 회색 + 그 줄 아래 「받은 의뢰가 가득 (2개)」")
	# 글이 안 겹침 (1152×648): 쪽지 안의 [받기]와 글 상자
	var clash: bool = false
	for label: Node in note.find_children("*", "Label", true, false):
		if (label as Label).get_global_rect().grow(-1.0).intersects(full.get_global_rect()):
			clash = true
	_check(not clash and note.get_global_rect().size.x <= scene._select_scroll.get_global_rect().size.x + 1.0, "쪽지의 [받기]와 글이 안 겹침 · 창 너비 안")
	t.items["hide"] = 5
	scene._refresh()
	await process_frame
	await process_frame
	var gold: int = t.gold
	await _press(scene._side.find_child("TurnIn_%d" % uid, true, false))
	_check(qb.active.size() == 1 and t.gold == gold + QuestRewards.row(1).gold and int(t.items.get("hide", 0)) == 0, "[넘기기] → 가죽 −5 · 💀1 기본 금화 (C-141)")
	# 포기: 확인 창 [예]일 때만
	await process_frame
	await process_frame
	await _press(scene._side.find_child("GiveUp_%d" % second, true, false))
	await process_frame
	var ask: Control = root.find_child("ConfirmPanel", true, false)
	_check(ask != null and qb.active.size() == 1, "[포기] → 확인 창 (아직 안 빠짐)")
	var yes: Button = _find_exact(ask, "예") if ask != null else null
	if yes != null:
		await _click(yes.global_position + yes.size / 2.0)
		await process_frame
	_check(qb.active.is_empty() and qb.failed_count >= 1, "[예] → 받은 의뢰에서 빠짐")
	# 보상 받을 것이 있으면 탭 이름 앞에 붉은 점
	qb.offers.clear()
	qb.offers.append(qb._make(QuestBoard.data("wolf_pack"), t.rng))
	qb.accept(int(qb.offers[0].uid))
	qb.on_night({"wolf": 3}, 0, 0, 0, 0)
	scene._refresh()
	await process_frame
	quest_tab = scene._side.find_child("CastleTab_quests", true, false)
	_check(quest_tab != null and quest_tab.text.begins_with("● ") and scene._side.find_child("Claim_%d" % int(qb.active[0].uid), true, false) != null, "끝난 의뢰 → 탭에 붉은 점 · [보상 받기]")
	await _press(scene._side.find_child("Claim_%d" % int(qb.active[0].uid), true, false))
	_check(qb.active.is_empty(), "[보상 받기] → 끝")
	_check(scene._minute >= minute and not scene._windows_up(), "가운데 창이 아니라 시계는 안 멈춤")
	# 쌓기 줄 「📌 새 부탁이 붙었습니다」 → 누르면 [의뢰] 탭
	scene._close_selection()
	qb.fresh = true
	_check(scene._tabs.urgent_items().any(func(it: Dictionary) -> bool: return it.has("quests") and String(it.text) == QuestBoard.NEW_LINE), "쌓기 줄에 「%s」" % QuestBoard.NEW_LINE)
	scene._tabs._urgent_item = {"text": QuestBoard.NEW_LINE, "tab": "", "quests": true}
	scene._tabs._on_urgent()
	await process_frame
	_check(scene._castle_selected and scene._castle_tab == "quests" and not qb.fresh and not scene._tabs.urgent_items().any(func(it: Dictionary) -> bool: return it.has("quests")), "누르면 [의뢰] 탭 · 본 뒤엔 줄이 사라짐")
	var esc := InputEventAction.new()
	esc.action = "ui_cancel"
	esc.pressed = true
	Input.parse_input_event(esc)
	await process_frame
	await process_frame
	_check(not scene._castle_selected, "Esc → 창 닫힘")
	t.day = keep_day
	t.stage = keep_stage
	t.realm_money = was_realm
	qb.built_before = was_built
	if had_study:
		t.research.done["ledger"] = true
	qb.offers.clear()
	qb.active.clear()
	qb.fresh = false
	scene._refresh()


## 아래 아이콘 줄: 건설 · 선택 · 철거 · 도로 중 한 번에 하나만 (도구를 쥔 채 「건설」 → 도구를 놓음)
func _test_dock_one_tool(scene: Control) -> void:
	print("[아이콘 줄 한 번에 하나]")
	var tabs: TerritoryTabs = scene._tabs
	var build: Button = tabs.tab_buttons["build"]
	tabs.toggle("")
	scene._pick_tool("road")
	await process_frame
	await _press(build)
	await process_frame
	_check(tabs.build_panel.visible and scene._mode == scene.Mode.SELECT and not tabs.road_bar.visible, "도로 → 건설 = 건물 카드만 (도로 카드 줄 없음)")
	tabs.toggle("")
	scene._pick_tool("demolish")
	await process_frame
	await _press(build)
	await process_frame
	_check(tabs.build_panel.visible and scene._mode == scene.Mode.SELECT and not (scene._hud._tool_buttons["demolish"] as Button).button_pressed, "철거 → 건설 = 건물 카드만, 철거 도구 풀림")
	await _press(scene._hud._tool_buttons["road"])
	await process_frame
	_check(not tabs.build_panel.visible and scene._mode == scene.Mode.ROAD and tabs.road_bar.visible, "건설 → 도로 = 도로 카드만")
	await _press(build)
	await process_frame
	await _press(scene._hud._tool_buttons["demolish"])
	await process_frame
	_check(not tabs.build_panel.visible and scene._mode == scene.Mode.DEMOLISH, "건설 → 철거 = 카드 창 접히고 철거만")
	scene._pick_tool("select")
	tabs.toggle("")
	await process_frame


## C-140 창고 창: 창고 클릭 → 건물 창 (C-188) → [창고] 탭 → 가운데 창 [보관] (시계 멈춤) → 칸 → [버리기] 탭 → 확인 창 → 줄어듦 · Esc 닫힘 · 영주 집 「보관함」 · I 키
func _test_storage(scene: Control) -> void:
	print("[창고 창 C-140]")
	var t: TerritoryLogic = scene._t
	var pos := Vector2i(40, 40)
	t.buildings.append({"uid": t.next_uid, "id": "storehouse", "pos": pos, "days_left": 0, "assigned": "", "level": 1, "upgrading": false,
		"build_min": 0.0, "work_min": 0.0, "need": {}, "cost": {}})
	var uid: int = t.next_uid
	t.next_uid += 1
	t.logistics.set_total("wood", 30)
	scene._refresh()
	scene._set_mode(scene.Mode.SELECT)
	scene._on_cell_clicked(pos, MOUSE_BUTTON_LEFT)
	for i in 3:
		await process_frame
	var side: Control = scene._side
	_check(not is_instance_valid(scene._storage_screen) and scene._selected_uid == uid and scene._select_panel.visible and side.find_child("BuildingHead", true, false) != null
		and side.find_child("StageBox", true, false) != null and scene._select_foot.find_child("UpgradeButton", true, false) != null, "창고 클릭 → 다른 건물과 같은 건물 창 (단계 · 업그레이드, C-188)")
	_check(side.find_child("StoreTab_building", true, false) != null and side.find_child("StoreTab_storage", true, false) != null, "탭 [건물] [창고]")
	await _press(side.find_child("StoreTab_storage", true, false))
	await process_frame
	var w: StorageWindow = scene._storage_screen
	_check(is_instance_valid(w) and w.tab == "keep" and w.find_child("Cell_wood", true, false) != null, "[창고] 탭 → 창고 창 [보관] · 나무 칸")
	if not is_instance_valid(w):
		return
	var gs: Node = root.get_node("GameState")
	if gs.guide_busy():
		gs.first_guide.clear()
	var minute: float = scene._minute
	await process_frame
	await process_frame
	_check(scene._minute == minute, "창고 창이 열려 있는 동안 시계 멈춤")
	_check(w.find_child("StorageTab_building", true, false) == null and w.find_child("StorageTab_drop", true, false) != null and (w.find_child("StorageTitle", true, false) as Label).text == "창고", "탭 둘 (보관 · 버리기) · 머리 「창고」")
	(w.find_child("Cell_wood", true, false) as Button).pressed.emit()
	await process_frame
	_check(w.tab == "drop" and w.picked == "wood", "칸을 누르면 [버리기] 탭으로, 그 칸이 골라진 채")
	(w.find_child("Drop10", true, false) as Button).pressed.emit()
	await process_frame
	var wood0: int = t.logistics.stock("wood")  # 앞 단계에서 흐른 시간만큼 나무가 다를 수 있음 → 누르기 직전 값과 비교
	(w.find_child("DropButton", true, false) as Button).pressed.emit()
	await process_frame
	_check(ConfirmBox.is_open() and wood0 >= 10 and t.logistics.stock("wood") == wood0, "[버리기] → 확인 창 (아직 안 줄어듦, 나무 %d)" % wood0)
	if ConfirmBox.is_open():
		ConfirmBox.current.close(true)
	await process_frame
	_check(t.logistics.stock("wood") == wood0 - 10 and (w.find_child("StorageNote", true, false) as Label).text.contains("버렸습니다"), "[예] → 나무 10 줄어듦 + 안내 줄 (%d → %d)" % [wood0, t.logistics.stock("wood")])
	w.drop("wood", 999)
	_check(t.logistics.stock("wood") == 0, "전부보다 많이 버려도 0에서 멈춤")
	await _key(KEY_ESCAPE)
	await process_frame
	_check(not is_instance_valid(scene._storage_screen), "Esc → 닫힘")
	_check(scene._selected_uid == uid and scene._select_panel.visible, "닫으면 창고 건물 창 그대로")
	scene.open_storage()
	await process_frame
	w = scene._storage_screen
	_check(is_instance_valid(w) and w.tab == "drop", "보관함 · I 키 → 마지막에 본 탭")
	if is_instance_valid(w):
		w.close()
	await process_frame
	await _key(KEY_I)
	await process_frame
	_check(is_instance_valid(scene._storage_screen), "I 키 → 창고 창")
	if is_instance_valid(scene._storage_screen):
		scene._storage_screen.close()
	await process_frame
	t.buildings = t.buildings.filter(func(b: Dictionary) -> bool: return int(b.uid) != uid)
	scene._refresh()


## C-188: 건물을 옮기면 「!?」 · 집에 들어가 자면 지도에서 사라짐
func _test_sleep_and_move(scene: Control) -> void:
	print("[자는 사람 · 옮긴 건물 C-188]")
	var t: TerritoryLogic = scene._t
	var was: Array = [t.minute, t.buildings.duplicate(), t.book.people.duplicate(), t.logistics.agents.duplicate()]
	var uid: int = t.next_uid
	for e: Array in [["hovel", Vector2i(40, 40)], ["lumber_yard", Vector2i(44, 40)]]:
		t.buildings.append({"uid": t.next_uid, "id": e[0], "pos": e[1], "days_left": 0, "assigned": "", "level": 1, "upgrading": false, "build_min": 0.0, "work_min": 0.0, "need": {}, "cost": {}})
		t.next_uid += 1
	t.logistics.dirty = true
	var p: Dictionary = t.book.add_new(1, "migrant")[0]
	t.book.seat(p, uid + 1)
	p.on_shift = true
	p.home = uid
	t.minute = 60
	var key: String = "p:%d" % int(p.id)
	t.logistics.agents[key] = {"key": key, "kind": "seat", "who": p, "home": uid + 1, "cell": t.logistics.door(uid + 1), "path": [] as Array[Vector2i], "step": 0.0, "step_cost": 0.0,
		"task": {"type": "produce", "stage": "work"}, "work": 10.0, "wait": 0, "eff": 1.0}
	scene._bubbles.clear()
	scene._start_move(uid + 1)
	var spot := Vector2i(-1, -1)
	for i in 60 * 60:
		var c := Vector2i(20 + i % 60, 20 + i / 60)
		if spot.x < 0 and t.move_block_reason(uid + 1, c) == "" and c.distance_to(Vector2i(44, 40)) > 8.0:
			spot = c
	scene._on_cell_clicked(spot, MOUSE_BUTTON_LEFT)
	_check(t.by_uid(uid + 1).pos == spot and scene._bubbles.any(func(b: Dictionary) -> bool: return int(b.pid) == int(p.id) and String(b.text) == "!?"), "건물을 옮기면 일하던 사람 머리 위 「!?」")
	scene._people.queue_redraw()
	await process_frame
	await process_frame
	_check(scene._people._spots.has(key), "낮엔 지도에 보임")
	t.minute = t.work_end()
	t.logistics.agents.clear()
	scene._people.queue_redraw()
	await process_frame
	await process_frame
	_check(not scene._people._spots.has(key), "집에 들어가 자면 지도에서 사라짐 (집 창문 불빛)")
	t.minute = was[0]
	t.buildings.assign(was[1])
	t.book.people.assign(was[2])
	t.logistics.agents = was[3]
	t.logistics.dirty = true
	scene._bubbles.clear()
	scene._close_selection()
	scene._refresh()


func _test_journal(scene: Control) -> void:
	print("[일지 창 C-141]")
	var run: RunState = scene._run
	var q: QuestLog = run.quests
	run.field_flags["arrived:south"] = true
	run.field_flags["entered:goblin_market"] = true
	scene._refresh()
	await process_frame
	var gs: Node = root.get_node("GameState")
	if gs.guide_busy():
		gs.first_guide.clear()
	_check(q.active_ids().has("sq_south") and scene.find_child("SideTodo_sq_south", true, false) != null, "서브가 생김 → 할 일 상자 ✦ 줄 (저절로 고정)")
	_check(scene.find_child("JournalButton", true, false) != null and (scene.find_child("JournalButton", true, false) as Button).text.contains("•"), "「일지」 버튼에 새 서브 점")
	await _key(KEY_J)
	await process_frame
	var w: JournalWindow = scene._journal
	_check(is_instance_valid(w) and w.find_child("JournalTab_main", true, false) != null and not q.dot, "J → 일지 창 (탭 셋) · 점 사라짐")
	if not is_instance_valid(w):
		return
	var minute: float = scene._minute
	await process_frame
	await process_frame
	_check(scene._minute == minute, "일지 창이 열려 있는 동안 시계 멈춤")
	(w.find_child("JournalTab_sub", true, false) as Button).pressed.emit()
	await process_frame
	_check(w.tab == "sub" and w.find_child("JournalChip_realm", true, false) != null and (w.find_child("JournalChip_realm", true, false) as Button).text.ends_with("%d" % q.active_ids().filter(func(id: String) -> bool: return String(q.info(id).branch) == "realm").size()), "서브 탭: 갈래 칩 7개 (♛ 이웃 영지 n)")
	(w.find_child("JournalChip_village", true, false) as Button).pressed.emit()
	await process_frame
	_check(w.branch == "village" and w.find_child("JournalSide_sq_v_goblin", true, false) != null and w.find_child("JournalSide_sq_south", true, false) == null, "🏘 마을 칩 → 마을 서브만")
	(w.find_child("JournalSide_sq_v_goblin", true, false) as Button).pressed.emit()
	await process_frame
	var pinned: bool = bool(q.info("sq_v_goblin").pinned)
	(w.find_child("JournalPin", true, false) as Button).pressed.emit()
	await process_frame
	_check(bool(q.info("sq_v_goblin").pinned) != pinned, "[할 일 상자에 고정] / [고정 풀기]")
	scene._run.field_flags["side:sq_n_relic:start"] = scene._run.current_day()  # 밤 조우 (C-239): 사냥 메달
	q.update([] as Array[String])
	w.show_tab("sub")
	w.pick_branch("night")
	await process_frame
	var medal: Texture2D = NightMapArt.medal("battle")
	var night_chip: Button = w.find_child("JournalChip_night", true, false)
	var night_row: Node = w.find_child("JournalSide_sq_n_relic", true, false)
	var row_text: String = ""
	if night_row != null:
		for l in night_row.find_children("*", "Label", true, false):
			row_text += (l as Label).text
	_check(night_chip != null and night_chip.icon == medal and not night_chip.text.contains("🌙"), "밤 조우 칩 그림 = 밤 지도 사냥 메달 (%s)" % (night_chip.text if night_chip != null else ""))
	_check(night_row != null and night_row.find_child("SideArt", true, false) != null and (night_row.find_child("SideArt", true, false) as TextureRect).texture == medal
		and not row_text.contains("🌙"), "밤 조우 줄: 메달 + 「%s」 (🌙 없음)" % row_text)
	var chip_h: Array = w.find_children("JournalChip_*", "Button", true, false).map(func(c: Button) -> float: return c.size.y)
	_check(chip_h.all(func(h: float) -> bool: return is_equal_approx(h, chip_h[0])), "칩 높이 모두 같음 (%s)" % [chip_h])
	_check(not q.side_line("sq_n_relic").contains("🌙") and q.side_line("sq_n_relic").contains("⚔"), "할 일 줄: %s" % q.side_line("sq_n_relic"))
	for id: String in JournalWindow.TABS:  # 읽기 편하게 (C-221): 작은 글 없음 · 창 밖으로 안 넘침
		w.show_tab(id)
		await process_frame
		await process_frame
		var panel: Control = w.find_child("JournalPanel", true, false)
		var labels: Array[Node] = w.find_children("*", "Label", true, false)
		_check(labels.all(func(l: Node) -> bool: return (l as Label).get_theme_font_size("font_size") >= JournalWindow.TAG), "일지 %s: 글 %d 이상" % [id, JournalWindow.TAG])
		_check(labels.all(func(l: Node) -> bool: return (l as Label).get_global_rect().end.x <= panel.get_global_rect().end.x) and root.get_visible_rect().encloses(panel.get_global_rect()), "일지 %s: 창 안에 다 들어옴" % id)
	await _key(KEY_ESCAPE)
	await process_frame
	_check(not is_instance_valid(scene._journal), "Esc → 닫힘")
	(scene.find_child("SideTodo_sq_south", true, false) as Button).pressed.emit()
	await process_frame
	_check(is_instance_valid(scene._journal) and scene._journal.tab == "sub" and scene._journal.picked == "sq_south", "✦ 줄 클릭 → 일지 그 서브")
	if is_instance_valid(scene._journal):
		scene._journal.close()
	await process_frame


func _texts_of(node: Node) -> String:
	var parts: PackedStringArray = []
	for c in node.find_children("*", "Label", true, false):
		if (c as Control).is_visible_in_tree():
			parts.append((c as Label).text)
	return "\n".join(parts)


## 누르는 건물 창 (C-243): 기능 줄 · 전체 효율 · 유지비. 벌목장은 유지비 없음 · 조각상은 효율 없음 · 집은 숫자 줄 없음
func _building_window_numbers(scene: Node) -> void:
	var t: TerritoryLogic = scene._t
	var made: Array[Dictionary] = []
	var corner: Vector2i = t.map.size() - Vector2i(12, 12)
	for id: String in ["hospital", "lumber_yard", "statue", "house"]:
		t.buildings.append({"uid": t.next_uid, "id": id, "pos": corner - Vector2i(made.size() * 0, 0), "days_left": 0, "assigned": "", "level": 1, "upgrading": false,
			"build_min": 0.0, "work_min": 0.0, "need": {}, "cost": {}})
		t.next_uid += 1
		made.append(t.buildings[-1])
	var seen: Dictionary = {}
	for b: Dictionary in made:
		scene._side_view = ""
		scene._castle_selected = false
		scene._selected_uid = int(b.uid)
		scene._refresh()
		await process_frame
		await process_frame
		seen[String(b.id)] = [_texts_of(scene._side), scene._side.find_child("BuildingNumbers", true, false) != null]
	var hospital: String = seen.hospital[0]
	var first: String = TerritoryLogic.building_data("hospital").tooltip[0]
	_check(hospital.contains("•\n" + first) and hospital.contains("전체 효율") and hospital.contains("유지비 금화 4/일"), "병원 창: 기능 줄 · 전체 효율 · 유지비 금화 4/일")
	_check(not String(seen.lumber_yard[0]).contains("유지비") and String(seen.lumber_yard[0]).contains("전체 효율") and not String(seen.lumber_yard[0]).contains("칸 하나가"), "벌목장 창: 효율만 (유지비 없음 · 「칸 하나가」 줄 없음)")
	_check(not String(seen.statue[0]).contains("전체 효율"), "조각상 창: 전체 효율 없음")
	_check(not bool(seen.house[1]), "집 창: 숫자 줄 없음")
	_check(not hospital.contains("지금 효율 +"), "레벨 몫은 「레벨 보너스 +n%」")
	for b in made:
		t.buildings.erase(b)
	t.logistics.dirty = true
	scene._selected_uid = 0
	scene._refresh()
	await process_frame


## C-244: 일시정지 중에 건물을 옮겨도 집 앞 사람은 그 자리에 (가까이 · 멀리), 시간이 흐르면 새 문 쪽으로
func _test_move_paused(scene: Control) -> void:
	print("[일시정지 중 건물 옮기기 C-244]")
	var t: TerritoryLogic = scene._t
	var was: Array = [t.minute, t.buildings.duplicate(), t.book.people.duplicate(), t.logistics.agents.duplicate(), scene._speed]
	var uid: int = t.next_uid
	var start := Vector2i(-1, -1)
	for i in 60 * 60:
		var c := Vector2i(20 + i % 60, 20 + i / 60)
		if start.x < 0 and t.place_block_reason("hovel", c) == "":
			start = c
	t.buildings.append({"uid": uid, "id": "hovel", "pos": start, "days_left": 0, "assigned": "", "level": 1, "upgrading": false, "build_min": 0.0, "work_min": 0.0, "need": {}, "cost": {}})
	t.next_uid += 1
	t.logistics.dirty = true
	var p: Dictionary = t.book.add_new(1, "migrant")[0]
	p.home = uid
	p.shift = "day"
	var key: String = "p:%d" % int(p.id)
	t.logistics.agents.erase(key)
	scene._speed = 0
	scene._people.queue_redraw()
	for i in 3:
		await process_frame
	var at_was: Variant = scene._people._moves.get(key, {}).get("at")
	var moved: Array = []
	for want: Array in [[2.0, 8.0], [10.0, 30.0]]:  # 9칸 안 · 9칸 밖
		var spot := Vector2i(-1, -1)
		for i in 80 * 80:
			var c := start + Vector2i(i % 80 - 40, i / 80 - 40)
			var d: float = Vector2(c).distance_to(Vector2(start))
			if spot.x < 0 and d > want[0] and d < want[1] and t.move_block_reason(uid, c) == "":
				spot = c
		scene._start_move(uid)
		scene._on_cell_clicked(spot, MOUSE_BUTTON_LEFT)
		await create_timer(1.0).timeout
		moved.append([t.by_uid(uid).pos == spot, scene._people._moves.get(key, {}).get("at")])
	_check(at_was != null and moved.all(func(m: Array) -> bool: return bool(m[0]) and m[1] != null and (m[1] as Vector2).is_equal_approx(at_was)),
		"배속 0: 가까이 · 멀리 옮겨도 집 앞 사람 그림은 그 자리 (%s → %s)" % [at_was, moved])
	var new_door := Vector2(t.logistics.door(uid)) + Vector2(0.5, 0.5)
	scene._speed = 1
	await create_timer(1.5).timeout
	var now: Variant = scene._people._moves.get(key, {}).get("at")
	_check(now != null and (now as Vector2).distance_to(new_door) < (at_was as Vector2).distance_to(new_door) - 0.05, "배속 1: 새 문 쪽으로 걸어감 (%s → %s, 문 %s)" % [at_was, now, new_door])
	scene._speed = was[4]
	t.minute = was[0]
	t.buildings.assign(was[1])
	t.book.people.assign(was[2])
	t.logistics.agents = was[3]
	t.logistics.dirty = true
	scene._close_selection()
	scene._refresh()


## C-246: 칸을 다 앉힌 채 완공 · 다른 창을 보는 중 · 도구를 쥔 중 · 업그레이드 끝 → 창이 저절로 안 열림 (lodge = 칸이 다 찬 채집꾼 오두막)
func _complete_quiet(scene: Control, lodge: int) -> void:
	print("[완공해도 창이 안 뜸 C-246]")
	var t: TerritoryLogic = scene._t
	scene._close_selection()
	scene._flash_uid = 0
	t.just_completed = lodge
	scene._after_instant()
	_check(scene._selected_uid == 0 and scene._flash_uid == 0 and scene._prompt.text.contains("앉혀 둔 사람이 일하러 갑니다"), "칸을 다 앉힌 채 완공 → 「앉혀 둔 사람이 일하러 갑니다」 · 깜빡임 없음 (%s)" % scene._prompt.text)
	var other: int = -1
	for b: Dictionary in t.buildings:
		if int(b.uid) != lodge and int(b.days_left) == 0 and b.pos.x >= 0:
			other = int(b.uid)
			break
	scene._selected_uid = other
	scene._refresh()
	var occupants: Array = t.book.people.filter(func(q: Dictionary) -> bool: return int(q.get("work", 0)) == lodge)
	var freed: Dictionary = occupants[-1] if not occupants.is_empty() else {}
	var freed_job: Array = [String(freed.get("job_pref", "")), int(freed.get("work_pref", 0))] if not freed.is_empty() else []
	if not freed.is_empty():
		t.book.unseat(freed)  # 빈 칸 하나
	t.events.append("완공: 채집꾼 오두막")
	t.just_completed = lodge
	var minute_was: float = scene._minute
	scene._minute = TerritoryHud.DAY_START + t.minute + 1.0
	scene._run_hours()
	_check(scene._selected_uid == other and t.just_completed == 0 and (freed.is_empty() or scene._flash_uid == lodge), "다른 건물 창을 보는 중에 완공 → 보던 창 그대로 · 빈 칸이 있으면 깜빡일 건물로만 기억 (%s)" % scene._flash_uid)
	scene._close_selection()
	scene._set_mode(1, "house")
	t.events.append("완공: 채집꾼 오두막")
	t.just_completed = lodge
	scene._minute = TerritoryHud.DAY_START + t.minute + 1.0
	scene._run_hours()
	_check(scene._mode == 1 and scene._build_id == "house" and scene._selected_uid == 0, "짓기 도구를 쥔 중에 완공 → 도구 그대로")
	scene._set_mode(0)
	scene._minute = minute_was
	if not freed.is_empty():
		t.book.set_job(freed, freed_job[0], freed_job[1])
	scene._flash_uid = 0
	var events_before: int = t.events.size()
	t.events.append("업그레이드 끝: 채집꾼 오두막 2레벨")  # 업그레이드는 just_completed를 넣지 않음
	scene._after_instant()
	_check(scene._selected_uid == 0 and not scene._select_panel.visible and t.events.size() <= events_before, "업그레이드가 끝나도 창 안 열림")
	scene._refresh()


## C-248: 자원 바 사람 칸 = 영지민 + 동료 (툴팁에 나눠서), 승급 줄의 영지민은 그대로
func _test_people_count(scene: Control) -> void:
	print("[사람 칸에 동료도 C-248]")
	var hud: TerritoryHud = scene._hud
	var t: TerritoryLogic = scene._t
	var run: RunState = scene._run
	var value := func() -> int: return int((hud.people_cell.get_meta("value") as Label).text)
	var needs := func() -> String: return str(t.stage_up_needs().filter(func(n: Dictionary) -> bool: return str(n).contains("영지민")))
	var before: int = value.call()
	var need_before: String = needs.call()
	var id: String = run.add_hunter(1, "warrior")
	scene._refresh()
	var folk: int = t.book.people.size()
	var mates: int = t.hunters.size()
	_check(value.call() == before + 1 and value.call() == folk + mates and hud.people_cell.tooltip_text.begins_with("사람 %d명 (영지민 %d · 동료 %d)" % [folk + mates, folk, mates]),
		"동료를 받으면 숫자 +1 · 툴팁에 나눠서 (%s)" % hud.people_cell.tooltip_text.get_slice(" —", 0))
	_check(needs.call() == need_before, "승급 줄의 영지민은 그대로 (%s)" % need_before)
	run.dismiss_hunter(id)
	scene._refresh()
	_check(value.call() == before, "동료를 내보내면 다시 줄어듦 (%d)" % value.call())


## C-249: 지도의 동료를 누르면 영지민과 같은 오른쪽 상태창 (큰 창 아님)
func _test_hunter_side(scene: Control, hunter_id: String) -> void:
	print("[동료 오른쪽 상태창 C-249]")
	var mgr: ResidentManager = scene._manager
	var run: RunState = scene._run
	scene._close_selection()
	var p: Dictionary = scene._t.book.people[0]
	scene._select_person("p:%d" % int(p.id))
	await process_frame
	_check(scene._side_view == "resident:%d" % int(p.id) and scene._select_panel.visible, "영지민 → 오른쪽 상태창")
	scene._select_person("h:" + hunter_id)
	await process_frame
	await process_frame
	_check(scene._side_view == "hunter:" + hunter_id and scene._select_panel.visible and not mgr.visible and scene._side.find_child("HunterTab_work", true, false) != null
		and scene._side.find_child("HunterTab_skill", true, false) != null and scene._side.find_child("HunterTab_story", true, false) != null and scene._side.find_child("HunterParty", true, false) != null,
		"이어서 동료 → 같은 오른쪽 창에서 동료 내용 (탭 3 · 파티 버튼), 큰 창은 안 뜸")
	_check(scene._people._selected_key == "h:" + hunter_id, "지도 위 고른 표시가 그 동료에 (%s)" % scene._people._selected_key)
	var duty: OptionButton = scene._side.find_child("HunterDuty_" + hunter_id, true, false) as OptionButton
	var target: int = -1
	if duty != null:
		for i in duty.item_count:
			if i != duty.selected and not duty.is_item_disabled(i):
				target = i
				break
	if target >= 0:
		duty.item_selected.emit(target)
		await process_frame
		_check(run.duty_of(hunter_id) == String(RunState.DUTIES[target][0]), "「일 · 집」에서 낮 일을 바꾸면 런 값이 바뀜 (큰 창 · 파티 창과 같은 값: %s)" % run.duty_of(hunter_id))
		run.set_duty(hunter_id, "rest")
	else:
		_check(duty != null, "낮 일 고르기 상자")
	var party: Button = scene._side.find_child("HunterParty", true, false) as Button
	if party != null and not party.disabled:
		var was: bool = run.hunter_party_ids().has(hunter_id)
		await _press(party)
		await process_frame
		_check(run.hunter_party_ids().has(hunter_id) != was, "파티 버튼 → 파티에 넣기 · 빼기")
		run.party_toggle(hunter_id)
	for tab: String in ["skill", "story"]:
		var button: Button = scene._side.find_child("HunterTab_" + tab, true, false) as Button
		if button != null:
			await _press(button)
			await process_frame
	_check(scene._hunter_tab == "story" and scene._side.find_child("HunterWins", true, false) != null or scene._side.find_child("HunterNoStory", true, false) != null, "「사연」 탭 (함께 이긴 전투 또는 「아직 들려준 이야기가 없어요」)")
	scene._select_person("p:%d" % int(p.id))
	await process_frame
	scene._select_person("h:" + hunter_id)
	await process_frame
	_check(scene._hunter_tab == "story" and scene._resident_tab != "story", "탭 기억은 영지민과 따로 (마지막 본 「사연」)")
	scene._hunter_tab = "work"
	var back: Button = scene._side.find_child("HunterBack", true, false) as Button
	if back != null:
		await _press(back)
		await process_frame
	_check(mgr.visible and mgr.tab == "hunter" and (mgr.tables.hunter as CompanionTable).pick == hunter_id, "「◂ 목록으로」 → 큰 창 동료 탭, 그 동료를 고른 채")
	scene._close_selection()
	scene._select_person("h:" + hunter_id)
	await process_frame
	await _key(KEY_ESCAPE)
	await process_frame
	_check(scene._side_view == "" and not scene._select_panel.visible, "Esc → 닫힘")


## C-251: 움막은 레벨마다 그림이 다름 (hovel · hovel_2 · hovel_3, 색 안 곱함), 오두막은 그림이 없어 1단계 그림 + 색. 건물 창 그림도 지금 단계, 올리는 중이면 아직 이전 단계
func _hovel_levels(scene: Node) -> void:
	print("[움막 단계 그림 C-251]")
	var t: TerritoryLogic = scene._t
	var grid = scene._grid
	var spot := Vector2i(-1, -1)
	var center: Vector2i = grid.screen_to_cell(grid.size / 2.0)
	for r in range(0, 20):
		for dy in range(-r, r + 1):
			for dx in range(-r, r + 1):
				if spot.x < 0 and t.place_block_reason("hovel", center + Vector2i(dx, dy)) == "":
					spot = center + Vector2i(dx, dy)
	t.buildings.append({"uid": t.next_uid, "id": "hovel", "pos": spot, "days_left": 0, "assigned": "", "level": 1, "upgrading": false, "build_min": 0.0, "work_min": 0.0, "need": {}, "cost": {}})
	t.next_uid += 1
	var b: Dictionary = t.buildings[-1]
	var art := func() -> String:
		for e: Dictionary in grid.sprites:
			if e.get("cell") == b.pos and e.get("tex") != null:
				return (e.tex as Texture2D).resource_path.get_file().get_basename()
		return ""
	var seen: Array = []
	for level in [1, 2, 3]:
		b.level = level
		grid.queue_redraw()
		await process_frame
		await process_frame
		seen.append(art.call())
	_check(seen == ["hovel", "hovel_2", "hovel_3"], "움막 1 · 2 · 3레벨 그림 = hovel · hovel_2 · hovel_3 (%s)" % [seen])
	var missing: Array = []  # 올릴 수 있고 게임에 나오는 건물은 단계마다 제 그림 (C-329)
	for id: String in t.rules.level_names.keys() + t.rules.home_tiers.keys():
		if t.rules.hidden_buildings.has(id) or id == "bat_nest":
			continue
		for level in range(2, TerritoryLogic.building_data(id).max_level + 1):
			if not PixelArt.has_level_art(id, level) or PixelArt.td_level(id, level).get_width() != PixelArt.td_building(id).get_width():
				missing.append("%s_%d" % [id, level])
	_check(missing.is_empty(), "올릴 수 있는 건물은 2 · 3레벨 그림이 다 있고 폭이 1레벨과 같음 (빠진 것 %s)" % [missing])
	_check(PixelArt.td_map("mill", 1) == PixelArt.td_building("mill_body") and PixelArt.td_map("mill", 3) == PixelArt.td_building("mill_body_3"), "방앗간은 단계마다 날개 없는 몸")
	var panel_art := func() -> String:
		for r: TextureRect in scene._side.find_children("*", "TextureRect", true, false):
			if r.texture != null and r.texture.resource_path.get_file().begins_with("hovel"):
				return r.texture.resource_path.get_file().get_basename()
		return ""
	b.level = 2
	scene._side_view = ""
	scene._selected_uid = int(b.uid)
	scene._refresh()
	await process_frame
	var lv2: String = panel_art.call()
	b.upgrading = true  # 올리는 중: 레벨은 끝날 때 오름
	scene._refresh()
	await process_frame
	var up: String = panel_art.call()
	_check(lv2 == "hovel_2" and up == "hovel_2", "건물 창 그림도 지금 단계 (2레벨 = hovel_2, 올리는 중에도 끝날 때까지 hovel_2: %s / %s)" % [lv2, up])
	scene._close_selection()
	t.buildings.erase(b)
	t.logistics.dirty = true
	scene._refresh()


## C-254: 건물 창 · 건설 카드 글 다듬기. 치료소 사혈 줄은 지금 레벨 값으로 한 줄, `>` 줄은 점 없이 윗줄 글 칸에, `{` 안 남음
func _building_text_trim(scene: Node) -> void:
	print("[건물 창 글 다듬기 C-254]")
	var t: TerritoryLogic = scene._t
	var corner: Vector2i = t.map.size() - Vector2i(12, 12)
	var hut: Dictionary = {"uid": t.next_uid, "id": "herb_hut", "pos": corner, "days_left": 0, "assigned": "", "level": 1, "upgrading": false,
		"build_min": 0.0, "work_min": 0.0, "need": {}, "cost": {}}
	t.next_uid += 1
	t.buildings.append(hut)
	var seen: Array[String] = []
	var one_line: Array[bool] = []
	for level in [1, 2, 3]:
		hut.level = level
		scene._side_view = ""
		scene._castle_selected = false
		scene._selected_uid = int(hut.uid)
		scene._refresh()
		await process_frame
		await process_frame
		var text: String = _texts_of(scene._side)
		seen.append(text)
		var want: String = "하루 사혈 %d명 · 피 1 × 피 맛 · 혈액량 −20" % (t.rules.checkup_slots[level - 1] + t.research.effect("clinic_checkup_plus"))
		var hit: Array = scene._side.find_children("*", "Label", true, false).filter(func(l: Label) -> bool: return l.text == want)
		one_line.append(not hit.is_empty() and (hit[0] as Label).get_line_count() == 1)
	var first: String = seen[0]
	_check(not first.contains("차면") and not first.contains("사실은") and not first.contains("의심 안 오름") and not first.contains(">") and not first.contains("(2레벨") and first.contains("영지민에게 무료로 사혈 치료를 해 줌"),
		"치료소 창: 「차면」 · 「사실은」 · 「의심 안 오름」 · 「>」 · 「(2레벨」 없음")
	_check(one_line == [true, true, true], "1 · 2 · 3레벨 「하루 사혈 3 · 5 · 7명 · 피 1 × 피 맛 · 혈액량 −20」이 한 줄 (%s)" % [one_line])
	t.buildings.erase(hut)
	var wrapped: Array[String] = []  # 1152×648: 나눈 줄마다 한 줄에 들어감 (낱말 중간에서 안 끊김)
	for id: String in ["tavern", "hunting_lodge", "storehouse", "lord_statue", "alchemy_lab", "watchtower", "torch_pillar", "training_yard", "herb_hut", "canteen", "hospital"]:
		var bb: Dictionary = {"uid": t.next_uid, "id": id, "pos": corner, "days_left": 0, "assigned": "", "level": 1, "upgrading": false, "build_min": 0.0, "work_min": 0.0, "need": {}, "cost": {}}
		t.next_uid += 1
		t.buildings.append(bb)
		scene._side_view = ""
		scene._selected_uid = int(bb.uid)
		scene._refresh()
		await process_frame
		await process_frame
		var feats: Node = scene._side.find_child("BuildingFeatures", true, false)
		if feats != null:
			for line: Node in feats.get_children():
				var body: Label = line.get_child(1)
				if body.get_line_count() != body.text.split("\n").size():
					wrapped.append("%s: %s (%d줄)" % [id, body.text.replace("\n", " / "), body.get_line_count()])
		t.buildings.erase(bb)
	_check(wrapped.is_empty(), "1152×648 건물 창: 나눈 줄마다 한 줄 %s" % [wrapped])
	# 대련장 2레벨: 「자리 3」 · 이어지는 줄은 점 없이 같은 글 칸
	var yard_rows: Array[PackedStringArray] = t.tip_rows(TerritoryLogic.building_data("training_yard"), 2)
	var joined: Array = yard_rows.map(func(r: PackedStringArray) -> String: return "\n".join(r))
	_check(joined.has("자리 3") and joined.has("낮에 둔 동료\n지난밤 파티가 받은 경험의 90% · 피로 +15"), "대련장 2레벨: 「자리 3」 · 「경험의 90%%」가 앞줄에 이어짐 (%s)" % [joined])
	_check(t.tip_plain(TerritoryLogic.building_data("carpenter"), 2)[0] == "건축 칸 3", "건축소 2레벨 「건축 칸 3」")
	var left: Array[String] = []
	var every: Array[BuildingData] = []
	for file_name in DirAccess.get_files_at("res://data/buildings/"):
		if file_name.trim_suffix(".remap").ends_with(".tres"):
			every.append(TerritoryLogic.building_data(file_name.trim_suffix(".remap").trim_suffix(".tres")))
	for d: BuildingData in every:
		for lv in [1, 2, 3]:
			for row in t.tip_rows(d, lv):
				for line in row:
					if line.contains("{") or line.begins_with(">"):
						left.append("%s: %s" % [d.id, line])
		if BuildingTip.for_build(t, d).contains("{") or BuildingTip.for_build(t, d).contains("[cell]>"):
			left.append(d.id + " 카드")
	_check(left.is_empty(), "모든 건물 창 · 카드 글에 「{」 · 「>」가 안 남음 %s" % [left])
	var card: String = BuildingTip.for_build(t, TerritoryLogic.building_data("herb_hut"))
	_check(card.contains("[table=2]") and card.contains("하루 사혈 3명 · 피 1 × 피 맛 · 혈액량 −20"), "건설 카드: 두 칸 표 · 1레벨 값")
	t.logistics.dirty = true
	scene._close_selection()
	scene._refresh()


## C-255: 업그레이드 칸 = 「n레벨이 되면」 (바뀌는 줄만, 유지비는 맨 아래) + 「드는 것」 (재료 · 공사 · 조건)
func _upgrade_box(scene: Node) -> void:
	print("[업그레이드 칸 C-255]")
	var t: TerritoryLogic = scene._t
	var corner: Vector2i = t.map.size() - Vector2i(12, 12)
	var open_one := func(id: String, level: int) -> Dictionary:
		var bb: Dictionary = {"uid": t.next_uid, "id": id, "pos": corner, "days_left": 0, "assigned": "", "level": level, "upgrading": false, "build_min": 0.0, "work_min": 0.0, "need": {}, "cost": {}}
		t.next_uid += 1
		t.buildings.append(bb)
		scene._side_view = ""
		scene._castle_selected = false
		scene._selected_uid = int(bb.uid)
		scene._refresh()
		return bb
	var b: Dictionary = open_one.call("house", 1)
	await process_frame
	await process_frame
	var gains: Node = scene._side.find_child("UpgradeGainsBox", true, false)
	var needs: Node = scene._side.find_child("UpgradeNeeds", true, false)
	var g: String = _texts_of(gains) if gains != null else ""
	var n: String = _texts_of(needs) if needs != null else ""
	_check(g.contains("2레벨이 되면") and g.contains("−6 / 시간") and g.contains("−7 / 시간") and g.contains("+2") and g.contains("+5") and g.contains("금화 1 / 일") and not g.contains("사는 사람"),
		"오두막: 「2레벨이 되면」 잠 회복 −6 → −7 · 기분 +2 → +5 · 유지비 금화 1 / 일 · 안 바뀌는 사는 사람은 없음 (%s)" % g.replace("\n", " | "))
	var grid: GridContainer = scene._side.find_child("UpgradeGains", true, false)
	var last_name: String = (grid.get_child(grid.get_child_count() - 4) as Label).text if grid != null else ""
	_check(last_name == "유지비", "유지비는 「n레벨이 되면」 맨 아랫줄 (%s)" % last_name)
	_check(n.contains("드는 것") and n.contains("판자") and n.contains("공사") and not n.contains("유지비"), "「드는 것」: 판자 · 공사 시간 · 유지비 없음 (%s)" % n.replace("\n", " | "))
	_check(scene._side.find_child("UpgradeCost", true, false) != null, "바깥 상자 이름 UpgradeCost 그대로")
	t.buildings.erase(b)
	b = open_one.call("lumber_yard", 1)
	await process_frame
	await process_frame
	g = _texts_of(scene._side.find_child("UpgradeGainsBox", true, false))
	_check(g.contains("나무꾼 칸") and g.contains("레벨 보너스"), "벌목장: 나무꾼 칸 · 레벨 보너스 (%s)" % g.replace("\n", " | "))
	t.buildings.erase(b)
	b = open_one.call("lumber_yard", 3)
	await process_frame
	await process_frame
	var top: String = _texts_of(scene._side)
	_check(top.contains("최고 레벨이에요.") and scene._side.find_child("LevelNow", true, false) != null, "3레벨: 「최고 레벨이에요.」 + 지금 값")
	t.buildings.erase(b)
	# 업그레이드가 있는 모든 건물에서 바뀌는 줄 (또는 밤 보너스)이 하나 이상
	var empty: Array[String] = []
	for file_name in DirAccess.get_files_at("res://data/buildings/"):
		var f: String = file_name.trim_suffix(".remap")
		if not f.ends_with(".tres"):
			continue
		var d: BuildingData = TerritoryLogic.building_data(f.trim_suffix(".tres"))
		if d.max_level <= 1 or d.id in ["mana_plant", "veil_tower", "school", "artisan_workshop", "quest_board"]:  # 숨긴 건물 (C-170 · C-019 · C-099 · C-330 · C-336): 이름 · 모습만 (C-004 224)
			continue
		for lv in range(1, d.max_level):
			var probe: Dictionary = {"uid": -1, "id": d.id, "level": lv, "days_left": 0}
			var has_bonus: bool = d.night_bonuses.size() >= lv and TerritoryLogic.BONUS_TEXT.has(d.night_bonuses[lv - 1])
			if t.level_changes(probe, lv, lv + 1).is_empty() and not has_bonus:
				empty.append("%s %d→%d" % [d.id, lv, lv + 1])
	_check(empty.is_empty(), "업그레이드가 있는 모든 건물에 바뀌는 줄 하나 이상 %s" % [empty])
	# 1152×648: 선술집 · 길드 칸 글이 낱말 중간에서 안 끊기고 [업그레이드]가 보임
	var cut: Array[String] = []
	for id: String in ["tavern", "hunters_guild"]:
		b = open_one.call(id, 1)
		await process_frame
		await process_frame
		var gg: GridContainer = scene._side.find_child("UpgradeGains", true, false)
		if gg != null:
			for c in gg.get_children():
				if (c as Label).get_line_count() > 1:
					cut.append("%s: %s" % [id, (c as Label).text])
		var upb: Button = scene._select_foot.find_child("UpgradeButton", true, false)
		if upb == null or not upb.is_visible_in_tree() or upb.get_global_rect().end.y > 648.0:
			cut.append(id + " 업그레이드 버튼")
		t.buildings.erase(b)
	_check(cut.is_empty(), "1152×648 선술집 · 길드: 칸 글 한 줄 · [업그레이드] 보임 %s" % [cut])
	t.logistics.dirty = true
	scene._close_selection()
	scene._refresh()
