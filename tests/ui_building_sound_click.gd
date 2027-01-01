extends SceneTree
## 건물 누르는 소리 (BuildingSounds): 21채만 · 다 지은 것만 · 고르는 클릭에서만 · 한 번에 하나 · 효과음 0이면 조용.
## 실행: Godot --path . --script res://tests/ui_building_sound_click.gd (창으로 켜면 겹침까지 봄)

var _failures: int = 0


func _initialize() -> void:
	create_timer(50.0).timeout.connect(func() -> void:
		print("FAIL 시간 초과")
		quit(2))
	_run.call_deferred()


func _check(ok: bool, text: String) -> void:
	print("  %s %s" % ["ok  " if ok else "FAIL", text])
	if not ok:
		_failures += 1


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _run() -> void:
	await process_frame
	var gs: Node = root.get_node("GameState")
	gs.start_test_run("res://data/run/test_mid_day6.json")
	gs.run.opening.skip()
	gs.run.dawn_pending = false
	change_scene_to_file(gs.TERRITORY_SCENE)
	await _frames(12)
	var scene: TerritoryScene = current_scene
	var t: TerritoryLogic = scene.terr
	var sounds: BuildingSounds = scene.building_sounds
	scene.day_speed = 0
	GameSettings.now.sfx_volume = 0.5
	var lacking: Array = Array(BuildingSounds.IDS).filter(func(id: String) -> bool: return not ResourceLoader.exists(BuildingSounds.PATH % id) or TerritoryLogic.building_data(id) == null)
	_check(BuildingSounds.IDS.size() == 21 and lacking.is_empty(), "건물 21채 모두 소리 파일이 있음 %s" % [lacking])

	# 한 채의 이름을 바꿔 가며 진짜로 누름 (자리는 그대로)
	var b: Dictionary = {}
	for x in t.buildings:
		if x.id == "house" and int(x.days_left) == 0:
			b = x
			break
	var others: Array = ["house", "hovel", "dormitory", "big_house", "canteen", "farm", "bakery", "mill", "fountain", "statue", "flowerbed", "plaza"]
	for id: String in others:
		b.id = id
		_press(scene, b)
	_check(sounds.played.is_empty(), "집 · 먹거리 · 꾸미기는 조용함")
	_press_castle(scene)
	_check(sounds.played.is_empty(), "영주 집은 조용함")
	for id: String in BuildingSounds.IDS:
		if id in ["shop", "portal"]:  # 창이 따로 열리는 둘은 아래에서
			continue
		b.id = id
		_press(scene, b)
	_check(sounds.played.size() == 19 and sounds.played.values().all(func(n: int) -> bool: return n == 1), "누르면 저마다 제 소리 한 번 (%d채)" % sounds.played.size())
	b.id = "smithy"
	var n: int = sounds.played.smithy
	b.days_left = 1
	_press(scene, b)
	b.days_left = 0
	b.need = {"wood": 1}
	_press(scene, b)
	b.need = {}
	_check(sounds.played.smithy == n, "짓는 중 · 예비 현장은 조용함")
	for mode: int in [TerritoryScene.Mode.ROAD, TerritoryScene.Mode.BUILD, TerritoryScene.Mode.DEMOLISH]:
		scene.tool_mode = mode
		scene.building_now = "house"
		_press(scene, b)
		ConfirmBox.close_any()
	scene.on_cell_clicked(b.pos, MOUSE_BUTTON_RIGHT)
	scene.set_mode(TerritoryScene.Mode.SELECT)
	_check(sounds.played.smithy == n, "도구를 든 동안 · 오른쪽 클릭은 조용함")
	GameSettings.now.sfx_volume = 0.0
	_press(scene, b)
	_check(sounds.played.smithy == n, "효과음 크기 0이면 안 남")
	GameSettings.now.sfx_volume = 0.5
	if DisplayServer.get_name() != "headless":
		await create_timer(1.2).timeout
		for id: String in ["graveyard", "smithy", "well", "tavern", "mine"]:
			b.id = id
			_press(scene, b)
			await _frames(1)
		await create_timer(0.1).timeout
		var live: Array = sounds.get_children().filter(func(p: AudioStreamPlayer) -> bool: return p.playing and not p.is_queued_for_deletion())
		_check(live.size() == 1 and (live[0] as AudioStreamPlayer).stream.resource_path.ends_with("b_mine.wav"), "빨리 다섯 채를 눌러도 0.1초 뒤엔 마지막 하나만 (%d)" % live.size())
		_check(absf((live[0] as AudioStreamPlayer).pitch_scale - 1.0) <= BuildingSounds.PITCH, "음높이 ±4%")
		await create_timer(1.2).timeout
		_check(sounds.get_child_count() == 0, "다 나면 치워짐")
	b.id = "shop"
	_press(scene, b)
	_check(int(sounds.played.get("shop", 0)) == 1, "상점도 건물 창이 열리며 소리")
	b.id = "house"
	await _frames(3)
	var gate: Dictionary = t.gate_building()
	if not gate.is_empty():
		for whole: bool in [false, true]:
			gate.days_left = 0
			gate.broken = not whole
			sounds.played.erase("portal")
			sounds.press(t, gate)
			_check(sounds.played.has("portal") == whole and t.gate_whole() == whole, "포탈: %s" % ("멀쩡하면 우웅" if t.gate_whole() else "부서졌으면 조용함"))
	gs.end_run()
	gs.delete_save()
	print("\n결과: 실패 %d" % _failures)
	quit(1 if _failures > 0 else 0)


func _press(scene: TerritoryScene, b: Dictionary) -> void:
	scene.on_cell_clicked(b.pos, MOUSE_BUTTON_LEFT)


func _press_castle(scene: TerritoryScene) -> void:
	scene.on_cell_clicked(scene.terr.map.castle_rect().get_center(), MOUSE_BUTTON_LEFT)
