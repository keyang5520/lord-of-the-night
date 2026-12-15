extends SceneTree
## 종족 마을 화면 UI 테스트 (C-112 ⑤, 기본 창 1152×648): 밤 지도 드워프 마을 핀 → [마을로 들어간다] → 마을 지도가 화면 안,
## 건물을 누르면 영주가 걸어가 창 (호감이 모자라면 잠김), 버튼으로 일 하기, [마을을 나간다] → 밤 지도.
## 실행: Godot_v4.7.2-stable_win64_console.exe --headless --path . --script res://tests/ui_village_click.gd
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
	var gs: Node = root.get_node("GameState")
	gs.start_new_run()
	gs.run.prologue = false
	change_scene_to_file(gs.field_scene())
	await _frames(10)
	var scene: Control = current_scene
	var night: NightMapLogic = gs.night_map
	print("[드워프 마을 화면]")
	night.site = "dwarf_village"
	night.flags["seen:dwarf_village"] = true
	night.dwarf_favor = 20
	night.loot = {"gold": 60}
	night.pins["dwarf_village"] = night._make_pin("abduct", "dwarf_village", [])
	night.act("enter_village")
	await _frames(3)
	var screen: VillageScreen = scene._village_screen
	_check(is_instance_valid(screen), "[마을로 들어간다] → 마을 화면이 뜸")
	if not is_instance_valid(screen):
		_end(gs)
		return
	var map_rect := Rect2(screen._origin, Vector2(screen.logic.data.size) * screen._cell)
	var inside: bool = Rect2(Vector2.ZERO, Vector2(1152, 648)).grow(1).encloses(map_rect)
	for node_name in ["VillageActions", "LeaveVillage"]:
		var node: Control = screen.find_child(node_name, true, false)
		if node == null or not Rect2(Vector2.ZERO, Vector2(1152, 648)).grow(1).encloses(Rect2(node.global_position, node.size)):
			inside = false
			print("    화면 밖: ", node_name)
	_check(inside and screen._cell >= 20.0, "마을 지도 24×16 · 오른쪽 창 · 나가기 버튼이 화면 안 (칸 %d px)" % screen._cell)

	var elder: Dictionary = screen.logic.data.building("elder_hall")
	await _click(screen._to_screen(Vector2(elder.cell) + Vector2(1.5, 1.5)))
	_check(screen._going_to == "elder_hall", "장로 회관 클릭 → 영주가 걸어감")
	screen.arrive_now()  # 걷기는 위에서 확인 (헤드리스는 프레임이 빨라 바로 도착시킴)
	await _frames(2)
	var gift: Button = _button(screen, "Act_gift_gold")
	_check(gift != null and not gift.disabled and _button(screen, "Act_talk") != null, "문 앞에 닿으면 창: 이야기 · 선물")
	if gift != null:
		gift.pressed.emit()
		await _frames(2)
	_check(night.favor_now() == 30 and int(night.loot.gold) == 10 and screen._log.text.contains("선물"), "선물 금화 50 → 호감 30 · 기록에 한 줄")

	var smith: Dictionary = screen.logic.data.building("smith")
	await _click(screen._to_screen(Vector2(smith.cell) + Vector2(1.5, 1.5)))
	screen.arrive_now()
	await _frames(2)
	var closed: Button = _button(screen, "Act_closed")
	_check(closed != null and closed.disabled and closed.text.contains("호감 50"), "대장장이: 호감 50에서 열림 (잠김)")

	var leave: Button = _button(screen, "LeaveVillage")
	leave.pressed.emit()
	await _frames(3)
	_check(not is_instance_valid(scene._village_screen) and night.site == "dwarf_village", "[마을을 나간다] → 밤 지도 그 자리")
	_end(gs)


func _end(gs: Node) -> void:
	gs.delete_save()
	gs.clear_suspend()
	print("\n결과: %s (실패 %d)" % ["통과" if _failures == 0 else "실패", _failures])
	quit(1 if _failures > 0 else 0)
