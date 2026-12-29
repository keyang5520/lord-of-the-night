extends SceneTree
## 마을의 포탈을 눌러 성과 잇는 화면 테스트 (C-335): 네 종족 마을 (보임 · 빛 · 누르기 · 나갈 때 한 번 알림) · 작은 마을 (금색 단추 · 떠날 때 한 번 물음)
## 실행: Godot --headless --path . --script res://tests/ui_portal_link_click.gd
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


func _shot(name: String) -> void:
	if DisplayServer.get_name() != "headless":
		await _frames(2)
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("/tmp/link_%s.png" % name)


## 14칸 마을을 쓰는 검사라 1막 원 (far_land)을 끔 (붙잡아 둠: 놓으면 원래 규칙으로)
var _rules_keep: TerritoryRules


func _run() -> void:
	_rules_keep = load("res://data/territory/rules.tres")
	_rules_keep.act1_off = PackedStringArray(Array(_rules_keep.act1_off).filter(func(id: String) -> bool: return id != "far_land"))
	root.size = Vector2i(1152, 648)
	var gs: Node = root.get_node("GameState")
	gs.start_new_run()
	gs.run.opening.skip()
	gs.run.prologue = false
	gs.run.field_flags["gate_fixed"] = true
	change_scene_to_file(gs.NIGHT_MAP_SCENE)
	await _frames(10)
	var scene: Control = current_scene
	var night: NightMapLogic = scene._night
	night.flags["gate_fixed"] = true
	night.west_only = false
	for at: String in ["w_t7", "e_t7", "s_t7", "n_t7"]:
		await _village(scene, night, at)
	await _town(scene, night)
	await _broken(scene, night)
	gs.delete_save()
	gs.clear_suspend()
	print("\n결과: %s (실패 %d)" % ["통과" if _failures == 0 else "실패", _failures])
	quit(1 if _failures > 0 else 0)


func _village(scene: Control, night: NightMapLogic, at: String) -> void:
	print("[%s]" % night.map.site(at).name)
	night.site = at
	night.flags["seen:" + at] = true
	night.flags["seen:village:" + night.village_id(at)] = true
	night.pins[at] = night.pins_maker.make_pin("abduct", at, [])
	night.site_work.act("enter_village")
	await _frames(3)
	var screen: VillageScreen = scene._village_screen
	var view: VillageView = screen.view
	var gate: Dictionary = screen.logic.data.building(VillageData.GATE)
	var spot: Vector2 = view.position + view.press_point(VillageData.GATE)  # 자리표 (C-337)의 포탈 자리
	_check(not gate.is_empty() and spot.is_finite() and view.building_at_point(spot - view.position).get("id", "") == VillageData.GATE and Rect2(view.position, view.size).has_point(spot)
		and VillageView.art(VillageData.GATE).get_size() == Vector2(64, 100), "포탈이 화면 안에 보이고 눌림 (영지 포탈과 같은 크기 64×100)")
	for b: Dictionary in screen.logic.data.buildings:
		if b.id != VillageData.GATE:
			_check(view.press_point(String(b.id)).is_finite(), "%s 그대로 눌림" % b.name)
	_check(view.gate_light() > 0.1 and view.gate_light() < 0.8, "안 이은 포탈은 은은하게 빛남")
	await _shot(at + "_1")
	screen._leave_button.pressed.emit()
	await _frames(2)
	_check(is_instance_valid(scene._village_screen) and screen.find_child("VillageSay", true, false) != null, "안 잇고 나가려 하면 세바스가 붙잡음")
	await _shot(at + "_2")
	await _click(Vector2(400, 300))
	await _frames(2)
	_check(screen.find_child("VillageSay", true, false) == null, "누르면 닫힘")
	if at == "e_t7":  # 안 잇고 그냥 나감: 두 번째는 안 붙잡음
		screen._leave_button.pressed.emit()
		await _frames(3)
		_check(not is_instance_valid(scene._village_screen) and not night.base_open(at), "또 나가려 하면 그냥 나감")
		return
	await _click(spot)
	await _frames(2)
	_check(night.base_open(at) and is_equal_approx(view.gate_light(), 1.0) and screen._log.text.contains("성과 이어졌다"), "포탈을 누르면 바로 이어짐 (%s)" % screen._log.text)
	await _shot(at + "_3")
	screen._leave_button.pressed.emit()
	await _frames(3)
	_check(not is_instance_valid(scene._village_screen), "이은 뒤엔 바로 나감")
	_check(night.site_work.pin_options().any(func(o: Dictionary) -> bool: return o.id == "end_night"), "지도 창: 여기서 밤을 끝낼 수 있음")


func _town(scene: Control, night: NightMapLogic) -> void:
	print("[작은 마을]")
	for at: String in ["w_t14", "s_t14"]:
		night.site = at
		night.flags["seen:" + at] = true
		night.pins[at] = night.pins_maker.make_pin("base", at, [])
		night.deed_base(at)
		scene._show_pin()
		await _frames(2)
		_check(scene._here_button.visible and scene._here_option == "link_portal", "마을 일 뒤 금색 단추 「%s」" % scene._here_button.text)
		await _shot(at + "_1")
		if at == "w_t14":
			scene._go_home()
			await process_frame
			_check(ConfirmBox.is_open() and ConfirmBox.current.find_children("*", "Label", true, false).any(func(l: Label) -> bool: return l.text.contains("잇지 않고")), "안 잇고 [귀환] → 한 번 물음")
			await _shot(at + "_2")
			ConfirmBox.close_any()
			scene._go_home()
			await process_frame
			_check(ConfirmBox.current.find_children("*", "Label", true, false).all(func(l: Label) -> bool: return not l.text.contains("잇지 않고")), "두 번째는 보통 귀환 창")
			ConfirmBox.close_any()
			scene._act("link_portal")
			await _frames(2)
			_check(night.base_open(at), "누르면 이어짐")
		else:
			var to: String = String(night.map.neighbors(at)[0]) if night.map.has_method("neighbors") else "s_t13"
			night.flags["seen:" + to] = true
			scene._fly(to)
			await process_frame
			_check(ConfirmBox.is_open() and scene._fly_to == "", "안 잇고 옆 칸으로 → 한 번 물음")
			ConfirmBox.current.close(true)
			await _frames(2)
			_check(scene._fly_to == to or night.site == to, "[그냥 떠난다] → 떠남 (%s)" % to)


## 성의 포탈이 부서진 밤: 마을 포탈은 어둡고, 누르면 까닭, 나갈 때 안 붙잡음
func _broken(scene: Control, night: NightMapLogic) -> void:
	print("[성의 포탈이 부서진 밤]")
	night.flags.erase("gate_fixed")
	night.flags.erase("base_open:w_t7")
	night.flags.erase("link_told:w_t7")
	night.site = "w_t7"
	night.pins["w_t7"] = night.pins_maker.make_pin("abduct", "w_t7", [])
	night.site_work.act("enter_village")
	await _frames(3)
	var screen: VillageScreen = scene._village_screen
	var gate: Dictionary = screen.logic.data.building(VillageData.GATE)
	_check(not gate.is_empty(), "마을에 포탈 건물")
	await _click(screen.view.position + screen.view.press_point(VillageData.GATE))
	await _frames(2)
	var why: VillageChoice = screen.find_child("Act_closed", true, false)
	_check(screen.view.gate_light() == 0.0 and not night.base_open("w_t7") and why != null and why.main_text.contains("성의 포탈부터"), "어둡고, 누르면 성의 포탈부터 고치라고 함")
	await _shot("broken")
	screen._leave_button.pressed.emit()
	await _frames(3)
	_check(not is_instance_valid(scene._village_screen), "나갈 때 안 붙잡음")
