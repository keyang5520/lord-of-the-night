extends SceneTree
## 연출 · 대화창이 떠 있는 동안 카메라 키 (WASD · Home · 확대)로 뒤 지도가 안 움직임 (C-327). 닫으면 다시 움직임.
## 실행: Godot --headless --path . --script res://tests/ui_scene_camera_click.gd
## 주의: user://save.json · suspend.json을 새로 만들었다가 지운다.

var _failures: int = 0


func _init() -> void:
	_run.call_deferred()


func _check(ok: bool, text: String) -> void:
	print("  %s %s" % ["ok  " if ok else "FAIL", text])
	if not ok:
		_failures += 1


func _frames(n: int) -> void:
	for i in n:
		await process_frame


## 진짜 키처럼 (Input 상태도 바뀌고 _input으로도 감)
func _key(code: Key, frames: int = 1) -> void:
	for pressed: bool in [true, false]:
		var e := InputEventKey.new()
		e.keycode = code
		e.physical_keycode = code
		e.pressed = pressed
		Input.parse_input_event(e)
		await _frames(frames)


## S를 누르고 있기 → 확대 → Home. 하나라도 화면을 움직이면 true
func _moved(look: Callable) -> bool:
	var before: Array = look.call()
	var hit: bool = false
	for code: Key in [KEY_S, KEY_EQUAL, KEY_HOME]:
		await _key(code, 6)
		hit = hit or look.call() != before
	return hit


func _run() -> void:
	root.size = Vector2i(1152, 648)
	var gs: Node = root.get_node("GameState")
	OpeningCutscene.skip_next = true
	gs.start_new_run()
	gs.run.opening.skip()
	gs.run.prologue = false
	change_scene_to_file(gs.TERRITORY_SCENE)
	await _frames(10)
	var scene: Control = current_scene
	if is_instance_valid(scene._talk):
		scene._talk.get_parent().queue_free()
		scene._talk = null
	scene._report_box.visible = false
	while is_instance_valid(scene._cutscene):
		scene._cutscene.finished.emit()
		await _frames(3)
	await _frames(3)
	print("[영지]")
	var grid: Control = scene._grid
	var look: Callable = func() -> Array: return [grid.origin, grid.zoom_px]
	grid.pan(Vector2(-40, -40))  # Home이 움직이면 알 수 있게
	scene._play_story(load("res://data/scenes/relic_sword.tres"), func() -> void: pass)
	await _frames(3)
	_check(not await _moved(look), "글 장면: 뒤 지도가 안 움직임")
	scene._cutscene.finished.emit()
	await _frames(3)
	scene._show_chapter("시험 장")
	await _frames(2)
	scene._cutscene._left = 60.0
	_check(not await _moved(look), "장 제목: 뒤 지도가 안 움직임")
	scene._cutscene.finished.emit()
	await _frames(3)
	scene._ask_festival()
	await _frames(3)
	_check(not await _moved(look), "세바스 대화창: 뒤 지도가 안 움직임")
	scene._talk.chosen.emit("FestivalNo")
	await _frames(3)
	scene._play_fx(func(_fx: FestivalFx) -> void: pass, Callable())
	scene._fx.set_process(false)
	await _frames(2)
	_check(not await _moved(look), "축제 연출: 뒤 지도가 안 움직임")
	scene._fx.finished.emit()
	await _frames(3)
	var at: Vector2 = grid.origin
	await _key(KEY_S, 6)
	_check(grid.origin.y < at.y, "다 닫으면 S로 다시 내려감")

	print("[밤 지도]")
	change_scene_to_file(gs.field_scene())
	await _frames(12)
	scene = current_scene
	look = func() -> Array: return [scene._cam_at(), scene._look_on, scene._zoom_step]
	scene._night.story_pending = "res://data/scenes/relic_sword.tres"
	scene._play_pending_story()
	await _frames(3)
	_check(not await _moved(look), "글 장면: 뒤 지도가 안 움직임")
	var story: Node = scene.find_children("*", "StoryScene", true, false).front()
	_check(story != null, "(준비) 글 장면이 떠 있음")
	if story != null:
		story.finished.emit()
	await _frames(3)
	scene._night.oath_story = true
	scene._night.flags["opening:p_howl"] = true
	scene._night.flags.erase("seen:p_howl")
	scene._play_oath()
	await _frames(3)
	var howl: Node = scene.find_children("*", "OathScene", true, false).front()
	_check(howl != null and not await _moved(look), "울음소리 장면: 뒤 지도가 안 움직임")
	if howl != null:
		howl.finished.emit()
	await _frames(3)
	await _key(KEY_S, 6)
	_check(scene._look_on, "다 닫으면 S로 다시 내려감")
	gs.delete_save()
	print("\n결과: %s (실패 %d)" % ["통과" if _failures == 0 else "실패", _failures])
	quit(1 if _failures > 0 else 0)
