extends SceneTree
## 종족 마을 화면 UI 테스트 (C-112 ⑤, 기본 창 1152×648): 밤 지도 드워프 교역 마을 핀 → [마을로 들어간다] → 마을 지도가 화면 안,
## 건물을 누르면 영주가 걸어가 창 (호감이 모자라면 잠김), 버튼으로 일 하기, [마을을 나간다] → 밤 지도.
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
		root.push_input(e)
		await process_frame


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
	night.pins["n_t7"] = night.pins_maker._make_pin("abduct", "n_t7", [])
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
	for node_name in ["VillageActions", "LeaveVillage"]:
		var node: Control = screen.find_child(node_name, true, false)
		if node == null or not Rect2(Vector2.ZERO, Vector2(1152, 648)).grow(1).encloses(Rect2(node.global_position, node.size)):
			inside = false
			print("    화면 밖: ", node_name)
	_check(inside and map_rect.end.x <= screen.PANEL_X, "마을 지도 24×16 · 오른쪽 창 · 나가기 버튼이 화면 안 (%s)" % map_rect)

	var elder: Dictionary = screen.logic.data.building("elder_hall")
	await _click(screen.view.position + screen.view.to_view(Vector2(elder.cell) + Vector2(1.5, 1.5)))
	_check(screen.view.going_to == "elder_hall", "장로 회관 클릭 → 영주가 걸어감")
	screen.view.arrive_now()  # 걷기는 위에서 확인 (헤드리스는 프레임이 빨라 바로 도착시킴)
	await _frames(2)
	var gift: Button = _button(screen, "Act_gift_gold")
	_check(gift != null and not gift.disabled and _button(screen, "Act_talk") != null, "문 앞에 닿으면 창: 이야기 · 선물")
	if gift != null:
		gift.pressed.emit()
		await _frames(2)
	_check(night.favor_now() == 30 and int(night.loot.gold) == 10 and screen._log.text.contains("선물"), "선물 금화 50 → 호감 30 · 기록에 한 줄")

	var smith: Dictionary = screen.logic.data.building("smith")
	await _click(screen.view.position + screen.view.to_view(Vector2(smith.cell) + Vector2(1.5, 1.5)))
	screen.view.arrive_now()
	await _frames(2)
	var closed: Button = _button(screen, "Act_closed")
	_check(closed != null and closed.disabled and closed.text.contains("호감 50"), "대장장이: 호감 50에서 열림 (잠김)")

	var leave: Button = _button(screen, "LeaveVillage")
	leave.pressed.emit()
	await _frames(3)
	_check(not is_instance_valid(scene._village_screen) and night.site == "n_t7", "[마을을 나간다] → 밤 지도 그 자리")
	await _wolf(gs, scene, night)
	await _plays(scene, night)
	await _towns(scene, night)
	await _ring(gs)
	_end(gs)


## 늑대인간 부락 (C-322 ②): 놀이 「냄새 쫓기」를 끝까지 · 놀이 중엔 못 나감 · 네 마을 그림
func _wolf(_gs: Node, scene: Control, night: NightMapLogic) -> void:
	print("[늑대인간 부락]")
	night.site = "w_t7"
	night.flags["seen:w_t7"] = true
	night.pins["w_t7"] = night.pins_maker._make_pin("abduct", "w_t7", [])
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
	await _click(screen.view.position + screen.view.to_view(Vector2(tent.cell) + Vector2(2.0, -0.5)))
	_check(screen.view.going_to == "chief_tent", "솟은 천막 그림을 눌러도 그 건물")
	screen.view.walk_to(Vector2i(0, 0))
	_check(screen.view._path.is_empty() or screen.logic.data.walkable(Vector2i(screen.view._path[-1].floor())), "못 가는 칸 → 가장 가까운 갈 수 있는 칸")
	var trail: Dictionary = screen.logic.data.building("trail_head")
	await _click(screen.view.position + screen.view.to_view(Vector2(trail.cell) + Vector2(1.5, 1.5)))
	screen.view.arrive_now()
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
		_check(Rect2(16, 56, 800, 560).grow(1).encloses(Rect2(panel.global_position, panel.size)), "갈림길 %d 창이 지도 안 (%s)" % [i + 1, panel.size])
		await _click((_button(view, "Print%d" % int(view.play.forks[view.play.step].answer))).get_global_rect().get_center())
	await _frames(2)
	await _shoot("trail_result")
	_check(view.play.over and view.play.hits == 3 and night.base_open("w_t7") and int(night.loot.meat) == 18, "셋 다 맞힘 → 고기 6 · 거점 포탈")
	_button(view, "PlayDone").pressed.emit()
	await _frames(3)
	_check(not is_instance_valid(screen._play) and not _button(screen, "LeaveVillage").disabled and _button(screen, "Act_play").disabled, "끝나면 건물 창 · 오늘 밤엔 한 번")
	night.flags["vq:wolf_village"] = "calm"
	screen.view.refresh_props()
	night.flags["favor:wolf_village"] = 70
	var fire: Dictionary = screen.logic.data.building("trade_fire")
	await _click(screen.view.position + screen.view.to_view(Vector2(fire.cell) + Vector2(1.5, 1.2)))
	screen.view.arrive_now()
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
			night.pins[at] = night.pins_maker._make_pin("abduct", at, [])
			night.site_work.act("enter_village")
			await _frames(40)
			await _shoot(at)
			_button(scene._village_screen, "LeaveVillage").pressed.emit()
			await _frames(3)


func _enter(scene: Control, night: NightMapLogic, at: String, loot: Dictionary) -> VillageScreen:
	night.site = at
	night.flags["seen:" + at] = true
	night.flags["seen:village:" + night.village_id(at)] = true
	night.pins[at] = night.pins_maker._make_pin("abduct", at, [])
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
	screen.view.walk_to(screen.logic.data.door(screen.logic.data.building(bid)), bid)
	screen.view.arrive_now()
	await _frames(2)
	_button(screen, "Act_play").pressed.emit()
	await _frames(2)
	return screen._play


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
	_check(screen.view.people.size() == 4 and screen.logic.gathering() and screen.view.candle_lit(Vector2i(6, 7)) and not screen.view.candle_lit(Vector2i(7, 12)), "망령 넷 · 촛대 하나 · 자정 미사")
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
		night.pins[at] = night.pins_maker._make_pin("base", at, [])
		if at in ["s_t14", "p_wn"]:
			night._open_base(at)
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
