extends SceneTree
## 마을 포탈로 밤을 끝내는 화면 테스트 (C-335): 확인 창 글 · 마을 → 성 연출 · 보상 화면
## 실행: Godot --headless --path . --script res://tests/ui_portal_home_click.gd
## 주의: user://save.json · suspend.json을 새로 만들었다가 지운다.

var _failures: int = 0


func _initialize() -> void:
	_run.call_deferred()


func _check(cond: bool, label: String) -> void:
	print("  %s %s" % ["ok  " if cond else "FAIL", label])
	if not cond:
		_failures += 1


func _shot(name: String) -> void:
	if DisplayServer.get_name() != "headless":
		await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("/tmp/shot_%s.png" % name)


## at에 서서 밤을 끝냄. button = 열린 거점의 [여기서 밤을 끝낸다] 대신 [귀환]
func _night(at: String, by_pin: bool, label: String) -> void:
	print("[%s]" % label)
	var gs: Node = root.get_node("GameState")
	gs.start_new_run()
	gs.run.opening.skip()
	gs.run.prologue = false
	change_scene_to_file(gs.NIGHT_MAP_SCENE)
	for i in 10:
		await process_frame
	var scene: Control = current_scene
	var night: NightMapLogic = scene._night
	night.flags["base_open:w_t14"] = true
	night.site = at
	night.pins.erase(at) if not by_pin else null
	scene._refresh()
	if by_pin:
		scene._act("end_night")
	else:
		scene._go_home()
		await process_frame
		_check(ConfirmBox.is_open(), "확인 창")
		var text: String = ""
		for l: Node in ConfirmBox.current.find_children("*", "Label", true, false):
			text += (l as Label).text + " / "
		print("    ", text)
		_check(text.contains("숯쟁이 마을") == (at != "castle") and text.contains("포탈") == (at != "castle"), "마을 포탈로 갈 때만 마을 이름과 포탈을 알림")
		await _shot(label + "_1")
		ConfirmBox.close_any()
		scene._go_home_now()
	var towns: bool = false
	var home: bool = false
	var start: int = Time.get_ticks_msec()
	while current_scene == scene and Time.get_ticks_msec() - start < 8000:
		if scene._portal_t > 0.3 and scene._portal_t < 0.7:
			if night.site == "w_t14" and not towns:
				towns = true
				await _shot(label + "_2")
			elif night.site == night.castle() and not home:
				home = true
				await _shot(label + "_3")
		await process_frame
	for i in 3:
		await process_frame
	_check(towns == (at != "castle") and home == (at != "castle"), "포탈 연출: 마을 → 성 (성으로 걸어오면 없음)")
	_check(current_scene != null and current_scene.scene_file_path == "res://scenes/ui/reward.tscn", "보상 화면으로 (%d ms)" % (Time.get_ticks_msec() - start))


## 14칸 마을을 쓰는 검사라 1막 원 (far_land)을 끔 (붙잡아 둠: 놓으면 원래 규칙으로)
var _rules_keep: TerritoryRules


func _run() -> void:
	_rules_keep = load("res://data/territory/rules.tres")
	_rules_keep.act1_off = PackedStringArray(Array(_rules_keep.act1_off).filter(func(id: String) -> bool: return id != "far_land"))
	root.size = Vector2i(1152, 648)
	await _night("w_t16", false, "마을에서 두 칸")
	await _night("w_t14", false, "마을에 서서 귀환")
	await _night("w_t14", true, "마을에서 밤을 끝낸다")
	await _night("castle", false, "성에 서서 귀환")
	print("결과: %s (실패 %d)" % ["통과" if _failures == 0 else "실패", _failures])
	quit(_failures)
