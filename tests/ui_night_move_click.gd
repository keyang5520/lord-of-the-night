extends SceneTree
## 밤 지도에서 가고 싶은 대로 가나: 같은 목적지까지 걸린 클릭 · 시간 · 이동 중 다시 누르기 · 못 가는 이유 · 지도가 튀지 않음
## 실행: python tests/run_tests.py ui_night_move_click

var _failures: int = 0
var scene: NightMapScene
var night: NightMapLogic


func _initialize() -> void:
	_go.call_deferred()


func _check(cond: bool, label: String) -> void:
	print("  %s %s" % ["ok  " if cond else "FAIL", label])
	if not cond:
		_failures += 1


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _click(pos: Vector2) -> void:
	for pressed: bool in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = pressed
		e.position = pos
		e.global_position = pos
		root.push_input(e)
		await process_frame


## 가는 중이 아닐 때까지 (n초 안에)
func _arrive(seconds: float = 6.0) -> void:
	var until: int = Time.get_ticks_msec() + int(seconds * 1000)
	while (scene._fly_to != "" or scene._lord_at != Vector2.INF or scene._cam_off != Vector2.ZERO) and Time.get_ticks_msec() < until:
		await process_frame


func _open() -> void:
	root.size = Vector2i(1152, 648)
	var gs: Node = root.get_node("GameState")
	gs.start_new_run()
	gs.run.opening.skip()
	gs.run.prologue = false
	gs.run.night_index = 5
	gs.night_map = null
	change_scene_to_file(gs.NIGHT_MAP_SCENE)
	await _frames(12)
	scene = current_scene as NightMapScene
	night = gs.night_map
	night.pins.clear()
	night.rules = night.rules.duplicate() as FieldRules
	night.rules.small_chance = ""
	for realm: String in ["west", "east", "south", "north"]:
		night.flags[Flags.ARRIVED + realm] = true  # 처음 들어선 영지에서 멈추는 것은 ui_field_click이 봄
	NightTodo.fold = NightTodo.Fold.CLOSED  # 펴 둔 목록이 오른쪽 칸을 덮지 않게
	scene._refresh()
	await _arrive()


func _go() -> void:
	await _open()
	print("[안 가 본 먼 칸도 한 번 클릭]")
	_check(night.site_visible("e_t2") and not night.site_seen("e_t1"), "동쪽 2칸이 보이고 1칸은 아직 안 가 봄")
	await _click(scene._site_pos("e_t2"))
	_check(scene._fly_to == "e_t1" and scene._auto_target == "e_t2", "한 번 클릭 → 바로 출발")
	var worst: float = 0.0
	var last: Vector2 = scene._origin()
	while scene._fly_to != "":
		await process_frame
		worst = maxf(worst, scene._origin().distance_to(last))
		last = scene._origin()
	_check(night.site == "e_t2" and night.minutes == 60, "동쪽 2칸 도착 · 60분 (한 칸씩 간 것과 같음: %s · %d분)" % [night.site, night.minutes])
	_check(worst < 60.0, "가는 동안 지도가 영주를 따라감 (한 프레임에 가장 크게 %.1fpx, 두 칸 거리 %.0fpx)" % [worst, scene._map_pos("castle").distance_to(scene._map_pos("e_t2")) * scene._span()])

	print("[이동 중 다시 누르기]")
	var at: int = night.minutes
	await _click(scene._site_pos("e_t1"))
	await create_timer(0.25).timeout
	_check(scene._fly_to == "e_t1" and scene._fly_t > 0.1, "되돌아가는 중")
	var from: Vector2 = scene._lord_map_pos()
	await _click(scene._site_pos("e_t3"))
	_check(scene._fly_to == "e_t3" and scene._auto_target == "" and night.minutes == at, "가는 중에 반대쪽 → 바로 방향이 바뀜 (시계는 그대로)")
	_check(scene._lord_map_pos().distance_to(from) * scene._span() < 40.0, "영주가 튀지 않고 그 자리에서 돌아섬 (%.1fpx)" % (scene._lord_map_pos().distance_to(from) * scene._span()))
	await _arrive()
	_check(night.site == "e_t3" and night.minutes == at + 30, "도착 · 한 칸 값 30분만 (%s · %d분)" % [night.site, night.minutes - at])
	at = night.minutes
	await _click(scene._site_pos("e_t2"))
	await create_timer(0.2).timeout
	await _click(scene._site_pos("e_t3"))
	await _arrive()
	_check(night.site == "e_t3" and night.minutes == at and scene._lord_at == Vector2.INF, "떠나온 자리를 누르면 돌아옴 · 시간 안 씀")
	await _click(scene._site_pos("e_t2"))
	await create_timer(0.2).timeout
	scene._redirect("n_t23")
	_check(scene._fly_to == "e_t2" and scene._toast.text != "" and scene._toast.modulate.a > 0.5, "못 가는 곳이면 이유만 알리고 가던 길 그대로 (%s)" % scene._toast.text)
	await _arrive()
	_check(night.site == "e_t2", "가던 곳에 도착")

	print("[자동 이동 중 다시 누르기 · 앞을 막은 무리]")
	scene._click_site("w_t1")
	_check(scene._auto_path.size() == 3 and scene._fly_to == "e_t1", "동 2칸 → 서 1칸: 성을 지나 3칸 (%s)" % [scene._auto_path])
	await create_timer(0.55).timeout
	scene._redirect("e_t2")
	_check(scene._auto_path.is_empty() == (scene._fly_to == "e_t2") and (scene._auto_target == "e_t2" or scene._fly_to == "e_t2"), "자동 이동 중에도 바로 바뀜 (%s)" % scene._fly_to)
	await _arrive()
	_check(night.site == "e_t2", "새로 누른 곳에 도착 (%s)" % night.site)
	night.pins["e_t3"] = {"kind": "bandit", "site": "e_t3", "battles": ["bandit"], "level": 1, "enemy_first": [], "index": 0, "event": "", "done": false}
	scene._refresh()
	at = night.minutes
	scene._click_site("e_t4")
	await _frames(2)
	var more: Button = scene._pin_box.get_node_or_null("AutoContinue") as Button
	_check(night.site == "e_t2" and night.minutes == at and more != null and more.text.begins_with("맞서 싸운다") and scene._toast.text.contains("앞에서 멈췄다"), "길 가운데 무리: 그 앞에서 멈추고 이유 + [맞서 싸운다] (%s · %s)" % [scene._toast.text, more.text if more != null else "단추 없음"])

	print("[빈 땅 · 금색 단추]")
	scene._clear_pin_box()
	scene._selected = ""
	scene._preview_clear()
	var empty: Vector2 = Vector2.ZERO
	for x in range(300, 800, 20):
		if scene._site_at(Vector2(x, 420)) == "" and empty == Vector2.ZERO:
			empty = Vector2(x, 420)
	print("  빈 땅 %s · 위의 칸: %s" % [empty, scene._pin_panel.visible])
	await _click(empty)
	_check(scene._toast.text.contains("길 위의 자리"), "빈 땅을 누르면 한 줄 안내 (%s)" % scene._toast.text)
	await _arrive()
	var hidden: int = 0
	for id: String in ["castle", "e_t3", "n_t3", "s_t3", "w_t3", "s_t7", "n_t7"]:
		night.site = id
		night.flags[Flags.SEEN + id] = true
		scene._look_on = false
		scene._cam_off = Vector2.ZERO
		var box := Rect2(scene._here_spot(), scene._here_button.size.max(Vector2(300, 40)))
		for other: String in night.movable_neighbors():
			hidden += 1 if box.has_point(scene._site_pos(other)) else 0
	_check(hidden == 0, "금색 단추가 갈 수 있는 이웃 칸을 안 가림 (%d)" % hidden)
	print("\n결과: %s (실패 %d)" % ["통과" if _failures == 0 else "실패", _failures])
	quit(1 if _failures > 0 else 0)
