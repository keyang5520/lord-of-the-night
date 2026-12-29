extends SceneTree
## 강적의 심장 장면을 실제 클릭으로: 넘기기 → 카드 셋 → 고르기 → 바뀐 스킬 → 끝. 건너뛰어도 고르기에서 멈춤. 카드가 창 안에 들어옴.
## 실행: python tests/run_tests.py ui_blood_scene_click. SHOT=폴더 를 주면 (화면 있는 실행) 그림으로도 남김

var _failures: int = 0


func _initialize() -> void:
	_go.call_deferred()


func _check(cond: bool, label: String) -> void:
	print("  %s %s" % ["ok  " if cond else "FAIL", label])
	if not cond:
		_failures += 1


func _click(pos: Vector2) -> void:
	for pressed in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = pressed
		e.position = pos
		e.global_position = pos
		root.push_input(e)
		await process_frame


func _shot(named: String) -> void:
	if OS.get_environment("SHOT") == "":
		return
	await process_frame
	await process_frame
	root.get_texture().get_image().save_png("%s/heart_%s.png" % [OS.get_environment("SHOT"), named])


func _open(run: RunState, at: String) -> BloodScene:
	run.training.offer_heart(at)
	var scene: BloodScene = BloodScene.of(at, run)
	root.add_child(scene)
	return scene


func _go() -> void:
	root.size = Vector2i(1152, 648)
	var run := RunState.new(load("res://data/run/stage1_field.tres"))
	run.rng.seed = 1
	run.start()
	run.training.cards["lord"] = ["dh_stroke", "dh_bless", "dh_veil", "dh_snuff"]
	print("[끝까지 보기]")
	var scene: BloodScene = _open(run, "e_t5")
	var ended: Array[bool] = [false]
	scene.finished.connect(func() -> void: ended[0] = true)
	await process_frame
	scene._t = 1.0
	await _shot("drink")
	for i in 40:
		if String(scene.page().kind) == "choose":
			break
		scene._t = 9.0
		await _click(Vector2(200, 300))
	_check(String(scene.page().kind) == "choose", "눌러서 고르기까지 넘어감")
	await process_frame
	await _shot("choose")
	var cards: Array[Node] = scene.find_children("Heart_*", "Button", true, false)
	_check(cards.size() == 3, "카드 셋")
	_check(cards.all(func(b: Button) -> bool: return Rect2(0, 0, 1152, 648).encloses(b.get_global_rect())), "카드가 창 안")
	await _click(Vector2(20, 600))
	_check(String(scene.page().kind) == "choose" and not ended[0], "빈 곳을 눌러도 안 넘어감")
	var id: String = String(cards[0].name).trim_prefix("Heart_evolve_")
	await _click((cards[0] as Button).get_global_rect().get_center())
	_check(run.training.is_evolved(id) and String(scene.page().kind) == "slots", "카드를 누르면 바뀜 → 네 칸 (%s)" % id)
	scene._t = 2.0
	await _shot("slots")
	await _click(Vector2(200, 300))
	scene._t = 2.0
	_check(String(scene.page().kind) == "skill" and String(scene.page().title).contains("→"), "바뀐 스킬: %s" % scene.page().get("title", ""))
	await _shot("skill")
	await _click(Vector2(200, 300))
	_check(ended[0], "끝")
	scene.free()
	print("[건너뛰기]")
	scene = _open(run, "s_t5")
	await process_frame
	scene.close()
	_check(String(scene.page().kind) == "choose", "건너뛰면 고르기로")
	scene.close()
	_check(not run.training.skill_offer.is_empty(), "고르지 않고 닫으면 새벽까지 남음")
	scene.free()
	print("\n결과: %s (실패 %d)" % ["통과" if _failures == 0 else "실패", _failures])
	quit(1 if _failures > 0 else 0)
