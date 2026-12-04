extends SceneTree
## 필드 화면 UI 테스트 (기본 창 1152×648): HUD가 화면 안에 있는지, 마우스 클릭으로 걸어가는지.
## 실행: Godot_v4.7.2-stable_win64_console.exe --headless --path . --script res://tests/ui_field_click.gd
## 주의: user://save.json을 새로 만들었다가 지운다.

var _failures: int = 0


func _initialize() -> void:
	_run.call_deferred()


func _check(cond: bool, label: String) -> void:
	print("  %s %s" % ["ok  " if cond else "FAIL", label])
	if not cond:
		_failures += 1


func _run() -> void:
	root.size = Vector2i(1152, 648)
	var gs: Node = root.get_node("GameState")
	gs.start_new_run()
	gs.run.prologue = false
	change_scene_to_file(gs.FIELD_SCENE)
	for i in 10:
		await process_frame
	var field: Node = current_scene
	print("[필드 화면]")
	var inside: bool = true
	for child in field.get_node("Hud").get_children():
		if child is Control and child.visible and child.size != Vector2.ZERO:
			var rect := Rect2(child.global_position, child.size)
			if not Rect2(Vector2.ZERO, Vector2(1152, 648)).encloses(rect):
				inside = false
				print("    화면 밖: ", child.get_class(), " ", rect)
	_check(inside, "HUD(시계·얻은 것·파티·능력 버튼·안내)가 모두 화면 안")

	var before: Vector2i = gs.field.player
	var target: Vector2i = before + Vector2i(0, -3)
	var screen: Vector2 = field.get_viewport().get_canvas_transform() * field._to_screen(target)
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = true
	e.position = screen
	e.global_position = screen
	root.push_input(e)
	await create_timer(1.5).timeout
	_check(gs.field.player == target, "땅 클릭 → 그 칸까지 걸어감 (%s → %s)" % [before, gs.field.player])
	_check(gs.field.minutes >= 1 and gs.field.minutes <= 3, "실시간 시계: 1.5초 동안 1~2분 (%d분)" % gs.field.minutes)
	gs.delete_save()
	print("\n결과: %s (실패 %d)" % ["통과" if _failures == 0 else "실패", _failures])
	quit(1 if _failures > 0 else 0)
