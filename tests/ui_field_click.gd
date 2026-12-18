extends SceneTree
## 밤 지도 화면 UI 테스트 (C-049, 기본 창 1152×648): 화면 안에 다 들어오는지, 자리를 누르면 날아가는지,
## 핀 창 버튼으로 전투 · 글 이벤트, 귀환 버튼, 중단 저장.
## 실행: Godot_v4.7.2-stable_win64_console.exe --headless --path . --script res://tests/ui_field_click.gd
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
	gs.run.recruit("blacksmith")
	gs.run.recruit("cook")
	change_scene_to_file(gs.field_scene())
	await _frames(10)
	var scene: Control = current_scene
	print("[밤 지도 화면 · 1일 첫 밤]")
	_check(scene.scene_file_path == gs.NIGHT_MAP_SCENE and gs.night_map != null, "밤 지도가 열림 (걷는 필드는 꺼 둠)")
	var night: NightMapLogic = gs.night_map
	_check(night.clock_text() == "18:00" and night.pins.has("forest_path") and night.pins.herb_grove.battles == ["wolf_alpha"], "18:00 · 고정 핀 2개 그대로 (숲길 늑대 · 나머지 열린 칸도 채움, C-110)")
	var inside: bool = true
	for child in scene.get_children():
		if child is Control and child.visible and child.size != Vector2.ZERO:
			var rect := Rect2(child.global_position, child.size)
			if not Rect2(Vector2.ZERO, Vector2(1152, 648)).grow(1).encloses(rect):
				inside = false
				print("    화면 밖: ", child.get_class(), " ", child.name, " ", rect)
	_check(inside, "시계 알약 · 작은 줄 · 귀환 · 기록 ≡이 모두 화면 안")
	_check(scene._home.text.begins_with("성까지 0분"), "성에 있으면 「성까지 0분」 (%s)" % scene._home.text)
	# C-116 사냥 맵 정리: 늘 떠 있는 건 시계 알약 · [귀환] · 기록 ≡뿐
	var pill: Control = scene.find_child("ClockPill", true, false)
	var pill_mid: float = pill.global_position.x + pill.size.x / 2.0 if pill != null else -1.0
	_check(pill != null and pill.is_visible_in_tree() and absf(pill_mid - 576.0) <= 2.0 and pill.global_position.y < 40.0, "위 가운데 시계 알약 (가운데 %.0f)" % pill_mid)
	_check(scene.find_child("Abilities", true, false) == null and _button(scene, "Dark") == null and _button(scene, "Bat") == null and _button(scene, "Scent") == null, "영주 능력 동그라미 3개 없음")
	var log_button: Button = _button(scene, "LogButton")
	var log_panel: Control = scene.find_child("LogPanel", true, false)
	_check(log_button != null and log_button.global_position.x > 1050.0 and log_button.global_position.y > 590.0 and log_panel != null and not log_panel.visible, "오른쪽 아래 구석 기록 ≡ (기록 창은 접혀 있음)")
	_check(not (scene.find_child("PinPanel", true, false) as Control).visible and not _button(scene, "QuestButton").visible, "핀 창 · 「📜 n」은 필요할 때만 (성 · 받은 의뢰 없음)")
	_check((scene.find_child("NightInfo", true, false) as Label).text.begins_with("1일 밤") and (scene.find_child("NightInfo", true, false) as Label).tooltip_text.contains("오늘 얻은 것"), "왼쪽 위 작은 줄 (자세한 건 툴팁)")
	log_button.button_pressed = true
	await _frames(2)
	_check(log_panel.visible, "≡ → 기록 창 펼침")
	log_button.button_pressed = false
	var move := InputEventMouseMotion.new()
	move.position = scene._site_pos("forest_path")
	move.global_position = move.position
	root.push_input(move)
	await _frames(2)
	_check(scene._hover == "forest_path" and night.hover_lines("forest_path").size() == 2 and night.hover_lines("forest_path")[1].contains("도착"), "핀에 마우스 → 작은 상자 「이름 · 종류」 · 「n분 → 도착 시각」 (%s)" % [night.hover_lines("forest_path")])
	_check(scene._picked_path(night.movable_neighbors()) == ["castle", "forest_path"], "마우스를 댄 길만 금색")

	# C-085: 처음엔 성과 성 옆 칸만 보임 · 이웃을 한 번 누르면 바로 1.5초 날아감 → 도착하면 바로 전투 화면
	_check(night.site_visible("forest_path") and not night.site_visible("herb_grove") and scene.get_node_or_null("MapView") != null, "성 옆 숲길만 보임 (약초 숲은 안개)")
	await _click(scene._site_pos("herb_grove"))
	_check(scene._fly_to == "" and night.site == "castle", "안 보이는 자리를 눌러도 안 감")
	await _click(scene._site_pos("forest_path"))
	_check(scene._fly_to == "forest_path" and night.minutes == 0, "숲길 한 번 클릭 → 바로 날아가기 시작 (시계는 도착할 때)")
	await create_timer(1.0).timeout
	_check(night.site == "castle", "1.0초엔 아직 가는 중 (연출 1.5초)")
	await create_timer(0.8).timeout
	_check(night.site == "forest_path" and night.clock_text() == "18:30" and night.is_waiting_battle(), "도착: 숲길 · 18:30 (이동 30분) · 바로 전투")
	_check(_button(scene._pin_box, "Pin_fight") == null and _button(scene._pin_box, "Pin_leave") == null, "핀 창에 [싸운다] · 지나가기 버튼 없음")
	await create_timer(0.6).timeout
	await _frames(5)
	_check(current_scene.scene_file_path == gs.BATTLE_SCENE and gs.field_encounter != null, "도착 → 확인 창 없이 전투 화면 (%s)" % current_scene.scene_file_path)
	# 이긴 것으로 치고 지도로
	gs.run.record_battle(BattleLogic.from_encounter(gs.field_encounter, gs.run), gs.field_encounter)
	night.resolve_battle(BattleLogic.Result.VICTORY)
	gs.field_encounter = null
	change_scene_to_file(gs.field_scene())
	await _frames(10)
	scene = current_scene
	_check(night.pin_at("forest_path").is_empty() and night.clock_text() == "19:00", "지도로 돌아옴: 핀 끝 · 19:00")
	_check(night.site_visible("herb_grove") and night.movable_neighbors().has("herb_grove") and night.movable_neighbors().has("castle"), "숲길의 이웃 (약초 숲 · 성)이 드러나 밝게")
	var home: Button = _button(scene, "Home")
	_check(home != null and home.text == "귀환 30분" and not (scene.find_child("PinPanel", true, false) as Control).visible, "[귀환 n분] · 끝낸 자리엔 핀 창 없음 (%s)" % (home.text if home else "?"))

	# 중단 저장에서 이어하기
	gs.save_suspend()
	_check(gs.load_run() and gs.night_map != null and gs.night_map.site == "forest_path" and gs.run_scene() == gs.NIGHT_MAP_SCENE, "이어하기: 중단 저장의 그 자리에서")
	_check(not FileAccess.file_exists(gs.SUSPEND_PATH), "불러오면 중단 저장은 지워짐 (전투 되돌리기 방지)")
	change_scene_to_file(gs.run_scene())
	await _frames(10)
	scene = current_scene
	night = gs.night_map

	# R(귀환) → 보상 화면
	var r := InputEventAction.new()
	r.action = "map_return"
	r.pressed = true
	root.push_input(r)
	await _frames(3)
	var ask: bool = ConfirmBox.is_open() and (ConfirmBox.current.find_child("ConfirmQuestion", true, false) as Label).text.contains("성으로 돌아가시겠습니까")
	_check(ask, "R(귀환) → 확인 창 「오늘 밤 사냥을 끝내고 성으로 돌아가시겠습니까?」 (C-071)")
	var enter := InputEventKey.new()
	enter.keycode = KEY_ENTER
	enter.physical_keycode = KEY_ENTER
	enter.pressed = true
	root.push_input(enter)  # Enter = 예
	await create_timer(1.8).timeout
	await create_timer(1.2).timeout
	await _frames(5)
	_check(current_scene.scene_file_path == "res://scenes/ui/reward.tscn" and gs.night_map == null and not FileAccess.file_exists(gs.SUSPEND_PATH),
		"귀환 → 보상 화면, 중단 저장 지움 (%s)" % current_scene.scene_file_path)
	# 전리품 카드 → 확인 창 (C-071 ④): 아니오면 다시 고름 · 예면 가져감
	var spoil: Button = null
	for b: Node in current_scene.find_children("Spoil_*", "Button", true, false):
		spoil = b
		break
	if spoil != null:
		var picks: int = gs.run.picks_left
		spoil.pressed.emit()
		await _frames(2)
		_check(ConfirmBox.is_open() and (ConfirmBox.current.find_child("ConfirmQuestion", true, false) as Label).text.contains("가져가시겠습니까") and gs.run.picks_left == picks, "전리품 카드 → 확인 창 「~를 가져가시겠습니까?」")
		(ConfirmBox.current.find_child("ConfirmNo", true, false) as Button).pressed.emit()
		await _frames(2)
		_check(not ConfirmBox.is_open() and gs.run.picks_left == picks and is_instance_valid(spoil), "아니오 → 다시 고름 (그대로)")
		spoil.pressed.emit()
		await _frames(2)
		(ConfirmBox.current.find_child("ConfirmYes", true, false) as Button).pressed.emit()
		await _frames(2)
		_check(gs.run.picks_left < picks or current_scene.scene_file_path != "res://scenes/ui/reward.tscn", "예 → 가져감 (남은 고르기 %d → %d)" % [picks, gs.run.picks_left])
	else:
		_check(false, "보상 화면에 전리품 카드")

	gs.delete_save()
	gs.clear_suspend()
	print("\n결과: %s (실패 %d)" % ["통과" if _failures == 0 else "실패", _failures])
	quit(1 if _failures > 0 else 0)
