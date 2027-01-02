extends SceneTree
## 성문 앞 장면 창 (FinaleGate): 결전 · 항복 권고를 그림 카드로 고름 · 못 권하는 이유 · 물러났다 다시 섬 · 넘기기 → 전투.
## 싸우지 않고 이기기의 투닥투닥 (ScuffleView): 누르면 결과 · 다시 누르면 지도로.
## 실행: --headless --path . --script res://tests/ui_finale_gate_click.gd

var _fails: int = 0
var gs: Node


func _initialize() -> void:
	_run.call_deferred()


func _check(cond: bool, label: String) -> void:
	print(("  ok   " if cond else "  FAIL ") + label)
	_fails += int(not cond)


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _click(at: Vector2) -> void:
	for down: bool in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = down
		e.position = at
		e.global_position = at
		root.push_input(e)
		await process_frame


func _key(key: Key) -> void:
	for down: bool in [true, false]:
		var e := InputEventKey.new()
		e.keycode = key
		e.physical_keycode = key
		e.pressed = down
		root.push_input(e)
		await process_frame


## 케일 남작 성 앞에 선 밤 지도. flag_k = 남작 깃발의 칸 (8이면 항복을 권할 수 있음)
func _at_gate(flag_k: int) -> NightMapScene:
	gs.start_test_run("res://data/run/test_mid_day9.json")
	gs.run.night_index = 11
	gs.night_map = null
	change_scene_to_file(gs.NIGHT_MAP_SCENE)
	await _frames(12)
	for d in root.find_children("*", "", true, false):
		if d is SebasDialog:
			(d as SebasDialog)._finish("")
	await _frames(4)
	var night: NightMapLogic = gs.night_map
	night.flags["gate:east"] = true
	night.flags["prep10:powder"] = true
	night.baron = {"k": flag_k, "base": 8}
	night.site = "e_t23"
	night.pins["e_t23"] = night.pins_maker.make_pin("core", "e_t23", [])
	var scene := current_scene as NightMapScene
	scene._show_pin()
	await _frames(3)
	return scene


func _run() -> void:
	root.size = Vector2i(1152, 648)
	gs = root.get_node("GameState")
	print("[성문 앞: 못 권함 · 물러남 · 결전]")
	var scene: NightMapScene = await _at_gate(4)
	var gate: FinaleGate = scene._gate
	_check(gate != null and not scene._pin_panel.visible and not ConfirmBox.is_open(), "도착하면 글 단추 대신 성문 앞 장면 창")
	var yield_card: Button = gate.find_child("Gate_surrender", true, false)
	_check(yield_card.disabled and (yield_card.find_child("Note", true, false) as Label).text.contains("지금 4칸"), "항복을 못 권하면 카드에 이유")
	var all_ids: Array = gate.facts.battles
	_check(all_ids.size() == 3 and not (all_ids[1] as PackedStringArray).has("powder_bandit") and (gate.facts.missing[1] as PackedStringArray).has("powder_bandit"), "두 판의 적이 그림으로 · 화약을 끊어 빠진 적은 따로")
	_check(gate.find_child("GatePreps", true, false).get_child_count() >= 3, "해 둔 준비 딱지")
	await _key(KEY_ESCAPE)
	await _frames(3)
	var back: Button = scene._pin_box.find_child("Pin_gate", true, false)
	_check(not is_instance_valid(scene._gate) and back != null and not gs.night_map.finale_fighting(), "[Esc] 물러나면 핀 창에 [성문 앞에 선다]만, 결전은 안 시작")
	if back == null:
		quit(1)
		return
	back.pressed.emit()
	await _frames(12)
	gate = scene._gate
	var card: Button = gate.find_child("Gate_finale", true, false)
	await _click(card.get_global_rect().get_center())
	_check(gate.phase == "finale" and not gs.night_map.finale_fighting(), "[결전을 벌인다] → 짧은 장면부터")
	await _frames(4)
	await _click(Vector2(500, 300))
	_check(gs.night_map.finale_fighting() and int(gs.night_map.pins["e_t23"].index) == 0, "누르면 장면을 넘기고 성벽부터 결전")
	await create_timer(0.8).timeout
	await _frames(4)
	_check(String(current_scene.scene_file_path) == gs.BATTLE_SCENE, "전투 화면으로")

	print("[항복 권고: 장면을 끝까지]")
	scene = await _at_gate(8)
	gate = scene._gate
	(gate.find_child("Gate_surrender", true, false) as Button).pressed.emit()
	await create_timer(1.0).timeout
	_check(gate.phase == "surrender" and not gs.night_map.finale_fighting(), "미라벨이 성문으로 다가감")
	for i in 900:  # 헤드리스는 프레임마다 시간이 짧음
		if not is_instance_valid(gate) or gate.phase == "done":
			break
		await create_timer(0.02).timeout
	_check(gs.night_map.finale_fighting() and int(gs.night_map.pins["e_t23"].index) == 1, "장면이 저절로 끝나고 안뜰부터")
	await create_timer(0.8).timeout

	print("[장면 창 없이 선택지를 바로 부름 (자동 플레이)]")
	scene = await _at_gate(8)
	scene._act("finale")
	_check(gs.night_map.finale_fighting(), "_act(\"finale\")로 바로 시작")
	await create_timer(0.8).timeout

	print("[싸우지 않고 이기기: 투닥투닥]")
	gs.start_test_run("res://data/run/test_mid_day9.json")
	gs.night_map = null
	change_scene_to_file(gs.NIGHT_MAP_SCENE)
	await _frames(12)
	scene = current_scene as NightMapScene
	for d in root.find_children("*", "", true, false):
		if d is SebasDialog:
			(d as SebasDialog)._finish("")
	var night: NightMapLogic = gs.night_map
	night.site = "w_t3"
	night.party_power = 99999.0
	night.pins["w_t3"] = {"kind": "beast", "site": "w_t3", "battles": ["wolf|wolf"], "level": 1, "enemy_first": [], "index": 0, "event": "", "done": false, "instant_ask": true}
	scene._show_pin()
	scene._act("instant")
	await _frames(3)
	var view: ScuffleView = scene._pin_box.get_node_or_null("Scuffle")
	_check(view != null and view.friends.size() >= 2 and view.friends[0].id == "mirabel" and view.foes.size() >= 2 and not view.done and night.pin_at("w_t3").is_empty(), "우리 파티와 적이 투닥거리고, 정산은 이미 끝남")
	if view != null:
		var stage: Control = view.find_child("ScuffleStage", true, false)
		await _click(stage.get_global_rect().get_center())
		var title: Label = view.find_child("InstantTitle", true, false)
		_check(view.done and title.is_visible_in_tree() and view.find_child("Loot_blood", true, false) != null, "누르면 바로 결과와 전리품")
		await _frames(3)
		await _click(stage.get_global_rect().get_center())
		await _frames(3)
		_check(not scene._instant_open and not is_instance_valid(view), "한 번 더 누르면 지도로")
	print("ui_finale_gate_click: 실패 %d" % _fails)
	quit(1 if _fails > 0 else 0)
