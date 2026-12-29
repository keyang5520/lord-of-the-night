extends SceneTree
## 종족 마을 화면 UI 테스트 (C-112 ⑤, 기본 창 1152×648): 밤 지도 드워프 교역 마을 핀 → [마을로 들어간다] → 마을 지도가 화면 안,
## 건물을 누르면 바로 창 (호감이 모자라면 잠김), 버튼으로 일 하기, [마을을 나간다] → 밤 지도.
## 실행: Godot_v4.8-stable_win64_console.exe --headless --path . --script res://tests/ui_village_click.gd
## 주의: user://save.json · suspend.json을 새로 만들었다가 지운다.

var _failures: int = 0


func _initialize() -> void:
	_run.call_deferred()


func _check(cond: bool, label: String) -> void:
	print("  %s %s" % ["ok  " if cond else "FAIL", label])
	if not cond:
		_failures += 1


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _click(pos: Vector2) -> void:
	for pressed in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = pressed
		e.position = pos
		e.global_position = pos
		root.push_input(e, true)  # 게임 안 좌표 그대로 (창 크기가 달라도)
		await process_frame


func _move(pos: Vector2) -> void:
	var e := InputEventMouseMotion.new()
	e.position = pos
	e.global_position = pos
	root.push_input(e)
	await process_frame


## 건물도 사람도 없는 땅 (view 안 좌표)
func _empty_spot(view: VillageView) -> Vector2:
	for y in range(300, 600, 12):
		for x in range(380, 780, 12):
			var pos := Vector2(x, y)
			if view.building_at_point(pos).is_empty() and view.person_at_point(pos).is_empty() and view.prop_at_point(pos).is_empty() \
					and view.people.all(func(p: Dictionary) -> bool: return view.to_view(p.pos).distance_to(pos) > 60.0):
				return pos
	return Vector2.ZERO


func _button(parent: Node, node_name: String) -> Button:
	for child in parent.get_children():
		if child is Button and child.name == node_name:
			return child
		var found: Button = _button(child, node_name)
		if found != null:
			return found
	return null


func _run() -> void:
	root.size = Vector2i(1152, 648)
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("shot="):
			_shot_dir = arg.trim_prefix("shot=")
	var gs: Node = root.get_node("GameState")
	gs.start_new_run()
	gs.run.prologue = false
	change_scene_to_file(gs.NIGHT_MAP_SCENE)
	await _frames(10)
	var scene: Control = current_scene
	var night: NightMapLogic = gs.night_map
	print("[드워프 교역 마을 화면]")
	night.site = "n_t7"
	night.flags["seen:n_t7"] = true
	night.dwarf_favor = 20
	night.loot = {"gold": 60}
	night.pins["n_t7"] = night.pins_maker.make_pin("abduct", "n_t7", [])
	night.site_work.act("enter_village")
	await _frames(3)
	var screen: VillageScreen = scene._village_screen
	_check(is_instance_valid(screen), "[마을로 들어간다] → 마을 화면이 뜸")
	if not is_instance_valid(screen):
		_end(gs)
		return
	var first: Control = screen.find_child("VillageFirst", true, false)
	_check(first != null and (first.find_child("FirstText", true, false) as Label).text.contains("망치 소리"), "처음 들어가면 글 한 줄")
	await _click(Vector2(400, 300))
	_check(first != null and (first.find_child("FirstText", true, false) as Label).text.contains("세바스"), "누르면 세바스 한 줄")
	await _click(Vector2(400, 300))
	await _frames(2)
	_check(screen.find_child("VillageFirst", true, false) == null, "또 누르면 닫힘")
	var map_rect := Rect2(screen.view.position, screen.view.size)
	var inside: bool = Rect2(Vector2.ZERO, Vector2(1152, 648)).grow(1).encloses(map_rect)
	for node_name in ["VillageTitle", "LeaveVillage"]:
		var node: Control = screen.find_child(node_name, true, false)
		if node == null or not Rect2(Vector2.ZERO, Vector2(1152, 648)).grow(1).encloses(Rect2(node.global_position, node.size)):
			inside = false
			print("    화면 밖: ", node_name)
	_check(inside and map_rect == Rect2(0, 0, 1152, 648) and VillageView.art("land/dwarf_village").get_size() == Vector2(576, 324), "풍경이 화면 전체 (도트 576×324의 2배) · 제목 상자 · 나가기 버튼이 화면 안 (%s)" % map_rect)
	var log_box: Control = screen.find_child("VillageLog", true, false)
	_check(not screen.panel_open() and log_box.visible and screen._log.text == VillageScreen.HINT and absf(log_box.position.x - VillageScreen.LOG_BOX.position.x) < 1.0, "처음: 건물 창 없음 · 아래 가운데에 안내 글 (%s · %s · %s)" % [log_box.visible, screen._log.text, log_box.position])
	_check(_button(screen, "LeaveVillage").position == VillageScreen.LEAVE_BOX.position and (screen.find_child("VillageTitle", true, false) as Control).position == VillageScreen.TITLE_BOX.position
		and screen._status.text.begins_with("호감 ") and screen._status.text.contains(" / 오늘 밤 금화 "), "제목 상자 둘째 줄 「호감 n · 단계 / 오늘 밤 금화 n」 (%s)" % screen._status.text)

	var elder: Dictionary = screen.logic.data.building("elder_hall")
	await _click(screen.view.press_point("elder_hall"))
	_check(screen._open_building == "elder_hall", "장로 회관 클릭 → 바로 창 (걷기 없음)")
	await _frames(2)
	var panel: Control = screen.find_child("VillagePanel", true, false)
	var hall_x: float = screen.view.to_view(screen.view.spot("elder_hall")).x
	_check(hall_x < 576.0 and panel.visible and panel.position == Vector2(VillageScreen.PANEL_RIGHT_X, VillageScreen.PANEL_Y) and absf(panel.size.x - VillageScreen.PANEL_W) < 1.0 and panel.size.y <= VillageScreen.PANEL_MAX_H,
		"왼쪽 건물 → 창은 오른쪽 (x 808 · y 74 · 너비 332, %s %s)" % [panel.position, panel.size])
	_check(elder.has("name") and not elder.has("cell"), "건물 데이터에 칸이 없음 (자리는 자리표)")
	await _click(screen.view.press_point("market"))
	await _frames(2)
	_check(screen._open_building == "market" and panel.position.x == VillageScreen.PANEL_LEFT_X and not Rect2(panel.position, panel.size).has_point(screen.view.press_point("market")), "오른쪽 건물 → 창은 왼쪽 · 누른 건물을 안 가림")
	await _move(panel.position + Vector2(40, 30))
	_check(screen.view.hover == "", "마우스가 창 위에 있으면 뒤 건물이 안 밝아짐")
	var esc := InputEventAction.new()
	esc.action = "ui_cancel"
	esc.pressed = true
	Input.parse_input_event(esc)
	await _frames(2)
	_check(not screen.panel_open() and screen._open_building == "" and is_instance_valid(screen), "Esc → 창만 닫힘 (마을은 그대로)")
	await _click(screen.view.press_point("elder_hall"))
	await _frames(2)
	var gift: Button = _button(screen, "Act_gift_gold")
	_check(gift != null and not gift.disabled and _button(screen, "Act_talk") != null, "창: 이야기 · 선물")
	if gift != null:
		gift.pressed.emit()
		await _frames(2)
	_check(night.favor_now() == 30 and int(night.loot.gold) == 10 and screen._log.text.contains("선물"), "선물 금화 50 → 호감 30 · 기록에 한 줄")

	screen.close_panel()  # 장로 회관 창이 주점 위에 떠 있음
	await _click(screen.view.press_point("tavern"))
	await _frames(2)
	_check(not screen._scroll.get_v_scroll_bar().visible, "주점: 할 일이 다 보임 (스크롤 없음, C-348)")
	_button(screen, "Act_rumor").pressed.emit()
	await _frames(2)
	await _shoot("tavern")
	var said: Label = screen.find_child("VillageSaid", true, false)
	var heard: VillageChoice = _button(screen, "Act_rumor")
	_check(said != null and said.text.contains("「") and not log_box.visible and not screen._scroll.get_v_scroll_bar().visible, "들은 소문이 창 안에 남음 · 스크롤 없음 (C-348)")
	_check(heard.disabled and heard.main_text == "소문을 듣는다" and heard.detail == "+10분" and heard.why.contains("없다"), "못 하는 일: 할 일 · 시간 · 까닭이 따로 (C-348)")
	await _click(screen.view.press_point("elder_hall"))
	await _frames(2)
	_check(screen.find_child("VillageSaid", true, false) == null, "다른 건물을 누르면 들은 말은 지워짐")

	var smith: Dictionary = screen.logic.data.building("smith")
	await _click(screen.view.press_point("smith"))
	await _frames(2)
	var closed: Button = _button(screen, "Act_closed")
	_check(closed != null and closed.disabled and (closed as VillageChoice).main_text.contains("호감 50"), "대장장이: 호감 50에서 열림 (잠김)")

	var leave: Button = _button(screen, "LeaveVillage")
	leave.pressed.emit()
	await _frames(3)
	_check(not is_instance_valid(scene._village_screen) and night.site == "n_t7", "[마을을 나간다] → 밤 지도 그 자리")
	await _wolf(gs, scene, night)
	await _plays(scene, night)
	await _towns(scene, night)
	await _lands(scene, night)
	await _windows(scene, night)
	await _ring(gs)
	_end(gs)


## 늑대인간 부락 (C-322 ②): 놀이 「냄새 쫓기」를 끝까지 · 놀이 중엔 못 나감 · 네 마을 그림
func _wolf(_gs: Node, scene: Control, night: NightMapLogic) -> void:
	print("[늑대인간 부락]")
	night.site = "w_t7"
	night.flags["seen:w_t7"] = true
	night.pins["w_t7"] = night.pins_maker.make_pin("abduct", "w_t7", [])
	night.loot = {"meat": 12, "moon_herb": 1}
	night.site_work.act("enter_village")
	await _frames(3)
	var screen: VillageScreen = scene._village_screen
	await _shoot("wolf_first")
	for i in 2:
		await _click(Vector2(400, 300))
	await _frames(20)
	await _shoot("wolf")
	var tent: Dictionary = screen.logic.data.building("chief_tent")
	await _click(screen.view.press_point("chief_tent"))
	_check(screen._open_building == "chief_tent" and not tent.is_empty(), "천막 그림을 누르면 그 건물")
	var gate_side: Vector2 = screen.view.press_point("hunter_tent")  # 창 (왼쪽)에 안 가린 건물로
	await _move(screen.view.position + gate_side)
	var edge: Texture2D = VillageView.edge_of("hunter_tent")
	var edge_img: Image = edge.get_image()
	_check(screen.view.hover == "hunter_tent" and screen.mouse_default_cursor_shape == Control.CURSOR_POINTING_HAND, "마우스를 올리면 밝아지고 손가락 커서")
	_check(edge.get_size() == VillageView.art("hunter_tent").get_size() + Vector2(4, 4) and edge_img.get_pixel(0, 0).a == 0.0 and edge_img.get_used_rect().size.x > 8, "노란 테두리 그림: 사방 2도트 넓음 · 모양을 따라감 (네모 상자 아님)")
	await _shoot("wolf_hover")
	var ground: Vector2 = _empty_spot(screen.view)
	await _move(screen.view.position + ground)
	_check(screen.view.hover == "" and screen.mouse_default_cursor_shape == Control.CURSOR_ARROW, "빈 땅에선 보통 커서")
	await _click(screen.view.position + ground)
	_check(ground != Vector2.ZERO and screen._open_building == "" and not screen.panel_open(), "빈 땅을 누르면 창이 닫힘")
	var bonfire: Dictionary = screen.logic.data.fire_spot()
	await _click(screen.view.press_point(VillageData.FIRE))
	_check(screen._open_building == String(bonfire.id), "큰 모닥불도 누르면 바로 창")
	var trail: Dictionary = screen.logic.data.building("trail_head")
	_check(not trail.is_empty(), "냄새 길 들머리 건물")
	await _click(screen.view.press_point("trail_head"))
	await _frames(2)
	_button(screen, "Act_play").pressed.emit()
	await _frames(2)
	await _shoot("trail_say")
	var view: PlayTrail = screen._play
	_check(view != null and _button(screen, "LeaveVillage").disabled, "놀이 창 · 하는 동안 [마을을 나간다] 막힘")
	_button(view, "TrailHeard").pressed.emit()
	for i in 3:
		await _frames(2)
		await _shoot("trail_%d" % (i + 1))
		var panel: Control = view.find_child("PlayPanel", true, false)
		_check(VillageScreen.PLAY_BOX.grow(1).encloses(Rect2(panel.global_position, panel.size)) and screen.find_child("VillagePlayDim", true, false) != null, "갈림길 %d 창이 놀이 창 자리 (가운데 800×560) 안 · 뒤 풍경은 어둡게 (%s)" % [i + 1, panel.size])
		await _click((_button(view, "Print%d" % int(view.play.forks[view.play.step].answer))).get_global_rect().get_center())
	await _frames(2)
	await _shoot("trail_result")
	_check(view.play.over and view.play.hits == 3 and not night.base_open("w_t7") and int(night.loot.meat) == 18, "셋 다 맞힘 → 고기 · 포탈은 놀이로 안 열림 (직접 누름, C-335)")
	_button(view, "PlayDone").pressed.emit()
	await _frames(3)
	_check(not is_instance_valid(screen._play) and not _button(screen, "LeaveVillage").disabled and _button(screen, "Act_play").disabled, "끝나면 건물 창 · 오늘 밤엔 한 번")
	night.flags["vq:wolf_village"] = "calm"
	screen.view.refresh_props()
	night.flags["favor:wolf_village"] = 70
	var fire: Dictionary = screen.logic.data.building("trade_fire")
	_check(not fire.is_empty(), "교환 모닥불 건물")
	await _click(screen.view.press_point("trade_fire"))
	screen._refresh()
	await _frames(3)
	await _shoot("wolf_open")
	_check(_button(screen, "Act_barter_0") != null and not _button(screen, "Act_barter_0").disabled, "교역 모닥불: 맞바꿈")
	_button(screen, "LeaveVillage").pressed.emit()
	await _frames(3)
	if _shot_dir != "":
		for at: String in ["e_t7", "s_t7", "n_t7"]:
			night.site = at
			night.flags["seen:" + at] = true
			night.flags["seen:village:" + night.village_id(at)] = true
			night.pins[at] = night.pins_maker.make_pin("abduct", at, [])
			night.site_work.act("enter_village")
			await _frames(40)
			await _shoot(at)
			_button(scene._village_screen, "LeaveVillage").pressed.emit()
			await _frames(3)


func _enter(scene: Control, night: NightMapLogic, at: String, loot: Dictionary) -> VillageScreen:
	night.site = at
	night.flags["seen:" + at] = true
	night.flags["seen:village:" + night.village_id(at)] = true
	night.pins[at] = night.pins_maker.make_pin("abduct", at, [])
	night.loot = loot
	night.site_work.act("enter_village")
	await _frames(3)
	return scene._village_screen


func _leave(screen: VillageScreen) -> void:
	_button(screen, "LeaveVillage").pressed.emit()
	await _frames(3)


func _wait_button(view: Node, node_name: String, seconds: float) -> Button:
	var until: int = Time.get_ticks_msec() + int(seconds * 1000)
	while Time.get_ticks_msec() < until:
		var b: Button = _button(view, node_name)
		if b != null and not b.is_queued_for_deletion():
			return b
		await process_frame
	return null


func _open_play(screen: VillageScreen, bid: String) -> PlayWindow:
	screen._show_building(bid)
	await _frames(2)
	_button(screen, "Act_play").pressed.emit()
	await _frames(2)
	return screen._play


## 전체 화면 풍경 (C-337): 네 마을에서 모든 건물이 눌리고 · 열린 창이 누른 건물을 안 가리고 · 자리표의 그림이 다 있음
func _lands(scene: Control, night: NightMapLogic) -> void:
	print("[전체 화면 풍경 C-337]")
	for at: String in ["w_t7", "e_t7", "s_t7", "n_t7"]:
		var screen: VillageScreen = await _enter(scene, night, at, {"gold": 0})
		var data: VillageData = screen.logic.data
		var land: Dictionary = data.land_data()
		var ground: Texture2D = VillageView.art("land/" + data.id)
		_check(ground != null and ground.get_size() == VillageView.LAND and screen.view.size == Vector2(1152, 648), "%s: 땅 그림 576×324 → 화면 전체" % data.display_name)
		var missing: Array[String] = []
		for it: Dictionary in land.get("items", []):
			if VillageView.item_art(String(it.art)) == null:
				missing.append(String(it.art))
		for row: Dictionary in land.get("people", []):
			if VillageView.art("people/walk/" + String(row.file)) == null:
				missing.append(String(row.file))
		for b in data.buildings:
			if VillageView.art(String(b.id)) == null or not data.spot(String(b.id)).is_finite():
				missing.append(String(b.id))
		_check(missing.is_empty() and (land.get("lights", []) as Array).size() <= VillageView.MAX_LIGHTS, "%s: 자리표의 그림 · 건물 자리가 다 있음 · 불빛 %d개 (%s)" % [data.display_name, (land.get("lights", []) as Array).size(), missing])
		var bad: Array[String] = []
		for b in data.clickables():
			var bid: String = String(b.id)
			var pos: Vector2 = screen.view.press_point(bid)
			if not pos.is_finite():
				bad.append(bid + " (눌릴 곳 없음)")
				continue
			if bid == VillageData.GATE:  # 포탈은 누르면 이어지므로 눌리는 자리만 봄 (ui_portal_link_click이 누름)
				continue
			screen.close_panel()
			await _click(pos)
			await _frames(2)
			var panel: Control = screen.find_child("VillagePanel", true, false)
			var side_ok: bool = panel.position.x == (VillageScreen.PANEL_RIGHT_X if screen.view.to_view(screen.view.spot(bid)).x < 576.0 else VillageScreen.PANEL_LEFT_X)
			if screen._open_building != bid or not panel.visible or not side_ok or Rect2(panel.position, panel.size).has_point(screen.view.to_view(screen.view.spot(bid)) - Vector2(0, 8)) \
					or panel.position.y + panel.size.y > 648.0 or screen._scroll.get_v_scroll_bar().visible:
				bad.append("%s (창 %s %s)" % [bid, panel.position, panel.size])
		_check(bad.is_empty(), "%s: 모든 건물이 눌리고 창이 그 건물 반대쪽 · 화면 안 · 스크롤 없음 (%s)" % [data.display_name, bad])
		_check(screen.view.people.size() >= 8 and screen.view.people.all(func(p: Dictionary) -> bool: return Rect2(Vector2.ZERO, VillageView.LAND).grow(8).has_point(p.pos)), "%s: 마을 사람 %d명이 화면 안" % [data.display_name, screen.view.people.size()])
		await _frames(30)
		_check(screen.view.people.all(func(p: Dictionary) -> bool: return Rect2(Vector2.ZERO, VillageView.LAND).grow(8).has_point(p.pos)), "%s: 걸어도 화면 안 (자기 길 위)" % data.display_name)
		await _shoot("land_" + data.id)
		night.flags["link_told:" + at] = true
		screen.close_panel()
		await _leave(screen)
		if is_instance_valid(scene._village_screen):
			await _leave(scene._village_screen)


## 여러 창 모양에서 풍경이 꽉 차고 · 다 눌리고 · 버튼이 창 끝에 붙음. 마을 안에서 창을 바꿔도 바로 맞음
func _windows(scene: Control, night: NightMapLogic) -> void:
	print("[창에 꽉 차는 풍경]")
	for at: String in ["w_t7", "e_t7", "s_t7", "n_t7"]:
		var screen: VillageScreen = await _enter(scene, night, at, {"gold": 60})
		var view: VillageView = screen.view
		var title: String = screen.logic.data.display_name
		var first_bid: String = String(screen.logic.data.buildings[0].id)
		for window: Vector2i in [Vector2i(1920, 1017), Vector2i(1920, 1200), Vector2i(2560, 1080), Vector2i(3440, 1440), Vector2i(1600, 1200), Vector2i(1920, 1080)]:
			screen._show_building(first_bid)  # 창이 열린 채로 크기를 바꿈
			root.size = window
			await _frames(3)
			var full: Vector2 = screen.get_viewport_rect().size
			var bad: Array[String] = []
			var land := Rect2(view.position, view.size)
			var filled: Rect2 = land.grow_individual(view.size.x if view.position.x > 0.0 else 0.0, view.size.y if view.position.y > 0.0 else 0.0, view.size.x if view.position.x > 0.0 else 0.0, 0.0)  # 거울 그림까지
			if not filled.grow(0.1).encloses(Rect2(Vector2.ZERO, full)):
				bad.append("빈 자리 %s" % filled)
			if absf(view.size.x / view.size.y - 576.0 / 324.0) > 0.001 or -view.position.x / view.dot > 29.01 or -view.position.y / view.dot > 36.01:
				bad.append("찌그러짐 · 너무 잘림 %s" % land)
			var leave: Button = _button(screen, "LeaveVillage")
			if not leave.position.is_equal_approx(full - Vector2(152, 40)):
				bad.append("나가기 %s" % leave.position)
			var panel: Control = screen.find_child("VillagePanel", true, false)
			for b in screen.logic.data.clickables():
				var bid: String = String(b.id)
				var pos: Vector2 = view.press_point(bid)
				if not pos.is_finite():
					bad.append(bid + " (눌릴 곳 없음)")
					continue
				if bid == VillageData.GATE:
					if view.building_at_point(pos).get("id", "") != bid:
						bad.append(bid)
					continue
				var want_x: float = full.x - 344.0 if view.spot(bid).x < 288.0 else 12.0
				if bid == first_bid and absf(panel.position.x - want_x) > 0.1:
					bad.append("열린 창이 안 따라옴 %s" % panel.position)
				screen.close_panel()
				await _click(view.position + pos)
				if screen._open_building != bid or absf(panel.position.x - want_x) > 0.1:
					bad.append("%s (창 %s)" % [bid, panel.position])
			_check(bad.is_empty(), "%s %s: 꽉 참 · 다 눌림 · 나가기가 오른쪽 아래 구석 (%s)" % [title, window, bad])
			screen.close_panel()
			await _shoot("window_%s_%d" % [screen.logic.data.id, window.x * 10000 + window.y])
		if at == "w_t7":
			await _window_boxes(screen)
		root.size = Vector2i(1152, 648)
		await _frames(3)
		_check(view.position == Vector2.ZERO and view.size == Vector2(1152, 648) and view.dot == 2.0, "%s: 기본 창으로 돌아오면 그대로" % title)
		night.flags["link_told:" + at] = true
		screen.close_panel()
		await _leave(screen)
		if is_instance_valid(scene._village_screen):
			await _leave(scene._village_screen)


## 놀이 창 · 처음 글 · 세바스 한마디도 창을 따라옴
func _window_boxes(screen: VillageScreen) -> void:
	screen.logic.night.flags.erase(screen.logic.tonight("played"))
	screen._show_building("trail_head")
	screen._start_play()
	var play: bool = is_instance_valid(screen._play)
	screen._say("시험")
	for window: Vector2i in [Vector2i(2560, 1080), Vector2i(1600, 1200)]:
		root.size = window
		await _frames(3)
		var full: Vector2 = screen.get_viewport_rect().size
		var gap: Vector2 = screen._play.position + screen._play.size / 2.0 - full / 2.0 if play else Vector2.INF
		_check(play and gap.length() < 1.5, "%s: 열린 놀이 창이 한가운데 (%s)" % [window, gap])
		_check(absf(screen._paper.position.x + 340.0 - full.x / 2.0) < 1.0 and screen._paper.position.y == 64.0, "%s: 세바스 한마디가 위 가운데" % window)
		screen._paper_low = true
		screen._place_ui()
		_check(absf(full.y - screen._paper.position.y - 168.0) < 0.1, "%s: 처음 글은 창 아래에서 같은 거리" % window)
		screen._paper_low = false
	screen._intro.queue_free()
	screen._intro = null
	if play:
		screen._play.play.quit()
		var window: PlayWindow = screen._play
		window.done.emit()
		window.queue_free()
	await _frames(2)


## 세 컵 · 잃은 이름 · 모루 박자를 화면으로 끝까지 (C-322 ③ ~ ⑤)
func _plays(scene: Control, night: NightMapLogic) -> void:
	print("[세 컵]")
	night.rules = night.rules.duplicate()
	night.rules.cup_seconds = PackedFloat32Array([0.05, 0.05, 0.05])  # 테스트는 빨리
	var screen: VillageScreen = await _enter(scene, night, "e_t7", {"gold": 60})
	var view: PlayWindow = await _open_play(screen, "gamble_den")
	await _shoot("cups_show")
	for i in 2:
		_check(await _wait_button(view, "CupQuit", 6.0) != null, "%d번째 판: 섞은 뒤 고르기" % (i + 1))
		await _shoot("cups_pick_%d" % i)
		var table: Control = view.find_child("CupTable", true, false)
		await _click(table.global_position + Vector2(PlayCups.CUP_X[view.play.coin], 150))
		var more: Button = await _wait_button(view, "CupAgain", 4.0)
		_check(more != null, "맞히면 [가져간다] / [한 판 더]")
		await _shoot("cups_win_%d" % i)
		more.pressed.emit()
		await _frames(2)
	var grab: Button = await _wait_button(view, "CupCatch", 8.0)
	_check(grab != null and _button(view, "CupQuit") == null, "셋째 판: 속임수 뒤 [손목을 잡는다]")
	await _shoot("cups_trick")
	grab.pressed.emit()
	await _frames(2)
	await _shoot("cups_result")
	_check(view.play.over and int(night.loot.gold) == 105, "손목을 잡음 → 금화 +45")
	_button(view, "PlayDone").pressed.emit()
	await _frames(3)
	night.flags["vq:goblin_market"] = "share"
	screen.view.rebuild()
	await _frames(10)
	await _shoot("goblin_silk")
	await _leave(screen)

	print("[잃은 이름 찾기]")
	screen = await _enter(scene, night, "s_t7", {})
	view = await _open_play(screen, "name_graves")
	await _shoot("names")
	await _click(_button(view, "Stone%d" % view.play.order.find(0)).get_global_rect().get_center())
	await _frames(2)
	await _shoot("names_read")
	_button(view, "StonePick").pressed.emit()
	await _frames(2)
	await _shoot("names_result")
	_check(bool(view.play.result.won) and VillageNames.found(night) == 1, "맞는 무덤 → 이름 하나")
	_button(view, "PlayDone").pressed.emit()
	night.minutes = 24 * 60 + 10 - night.start_clock
	screen.view.rebuild()
	await _frames(20)
	_check(screen.view.people.size() == 11 and screen.logic.gathering() and screen.view.candle_lit(1) and not screen.view.candle_lit(2) and screen.view.candle_lit(0), "이름 하나를 찾음: 망령 열하나 (열둘 중 하나 떠남) · 번호 촛대 하나 · 자정 미사")
	await _shoot("abbey_mass")
	await _leave(screen)

	print("[모루 박자]")
	night.dwarf_favor = 70
	screen = await _enter(scene, night, "n_t7", {"gold": 50})
	view = await _open_play(screen, "anvil")
	var panel: Control = view.find_child("PlayPanel", true, false)
	_check(Rect2(0, 0, 1152, 648).encloses(Rect2(panel.global_position, panel.size)), "모루 창이 화면 안 (%s)" % panel.size)
	await _strike()
	_check(view.play.points.is_empty(), "처음 1초는 입력을 안 받음")
	for i in 3:
		while view._hold > 0.0 or view.clock < 0.0:
			await process_frame
		view.clock = view.play.zones[i] * night.rules.anvil_seconds[i]
		await _shoot("anvil_%d" % i)
		view.clock = view.play.zones[i] * night.rules.anvil_seconds[i]
		await _strike()
		_check(view.play.points.size() == i + 1 and view.play.points[i] == 2, "%d번째: 스페이스로 금빛 (2점)" % (i + 1))
	var done: Button = await _wait_button(view, "PlayDone", 3.0)
	await _shoot("anvil_result")
	_check(done != null and int(night.loot.get("steel", 0)) == 3, "6점 → 강철 3")
	done.pressed.emit()
	night.minutes = 22 * 60 + 5 - night.start_clock
	night.flags["vq:dwarf_village"] = "people"
	screen.view.rebuild()
	await _frames(20)
	await _shoot("dwarf_beer")
	night.flags["vq:dwarf_village"] = "ore"
	screen.view.rebuild()
	await _frames(5)
	await _shoot("dwarf_ore")
	await _leave(screen)


func _strike() -> void:
	for pressed in [true, false]:
		var e := InputEventKey.new()
		e.keycode = KEY_SPACE
		e.physical_keycode = KEY_SPACE
		e.pressed = pressed
		root.push_input(e)
		if pressed:
			continue
	await process_frame


## 작은 마을 여덟의 핀 창 (C-322 ⑥ · ⑦): 그림 한 장 · 창이 화면 안
func _towns(scene: Control, night: NightMapLogic) -> void:
	print("[작은 마을 여덟]")
	for at: String in ["w_t14", "e_t14", "s_t14", "n_t14", "p_ne", "p_es", "p_sw", "p_wn"]:
		night.site = at
		night.flags["seen:" + at] = true
		night.pins[at] = night.pins_maker.make_pin("base", at, [])
		if at in ["s_t14", "p_wn"]:
			night.open_base(at)
		scene._show_pin()
		await _frames(4)
		var picture: Control = scene.find_child("TownPicture", true, false)
		_check(picture != null and Rect2(0, 0, 1152, 648).encloses(picture.get_global_rect()) and SmallVillageView.SCENES[picture.scene].all(func(it: Array) -> bool: return SmallVillageView.tex_of(String(it[0])) != null), "%s 핀 창 그림" % at)
		await _shoot("town_" + at)


## 수도원 부탁의 반지 (C-322): 낮 영지에서 창 하나 → 고르면 끝
func _ring(gs: Node) -> void:
	print("[반지]")
	gs.clear_suspend()
	gs.start_new_run()
	gs.run.opening.skip()
	gs.run.prologue = false
	gs.run.field_flags["ring:pending"] = true
	change_scene_to_file("res://scenes/territory/territory.tscn")
	await _frames(20)
	var land: Node = current_scene
	for i in 300:  # 조용한 때 저절로 뜸
		if land.find_child("Ring_ring_given", true, false) != null:
			break
		await process_frame
	var give: Button = land.find_child("Ring_ring_given", true, false)
	var melt: Button = land.find_child("Ring_ring_melted", true, false)
	_check(give != null and melt != null and Rect2(0, 0, 1152, 648).encloses(give.get_global_rect()), "갈림길의 노파: 고르기 둘")
	await _shoot("ring")
	if give != null:
		give.pressed.emit()
		await _frames(2)
	_check(gs.run.field_flags.get("vq:wraith_abbey") == "ring_given" and not gs.run.field_flags.has("ring:pending"), "고르면 한 번으로 끝")


## 화면 찍기: -- shot=<폴더> (창 모드에서만)
var _shot_dir: String = ""


func _shoot(file: String) -> void:
	if _shot_dir == "":
		return
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/%s.png" % [_shot_dir, file])


func _end(gs: Node) -> void:
	gs.delete_save()
	gs.clear_suspend()
	print("\n결과: %s (실패 %d)" % ["통과" if _failures == 0 else "실패", _failures])
	quit(1 if _failures > 0 else 0)
