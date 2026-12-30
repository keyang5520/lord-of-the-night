extends SceneTree
## 처음 밤에 나갈 때의 지도 위 연출 「지켜보는 불빛」 (WatchingLight): 한 번만 · 숨는 순서 · 날짜 · 바로 끝내기 · 출발 준비 화면에서 나설 때.
## 화면이 있으면 장면을 찍음 (-- --snap=폴더). 실행: Godot --headless --path . --script res://tests/ui_watching_click.gd

var _failures: int = 0
var _snap_dir: String = ""


func _init() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--snap="):
			_snap_dir = arg.trim_prefix("--snap=")
	create_timer(75.0, true, false, true).timeout.connect(func() -> void:
		print("  FAIL 시간 초과 (75초)")
		quit(2))
	_run.call_deferred()


func _check(ok: bool, text: String) -> void:
	print("  %s %s" % ["ok  " if ok else "FAIL", text])
	if not ok:
		_failures += 1


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _snap(file: String) -> void:
	if _snap_dir == "" or DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/%s.png" % [_snap_dir, file])


## 새 게임 → day일 18:00 영지
func _dusk(day: int) -> TerritoryScene:
	var gs: Node = root.get_node("GameState")
	OpeningCutscene.skip_next = true
	gs.start_new_run()
	gs.run.territory.day = day
	gs.run.night_index = day - 1
	gs.run.territory.minute = 720
	gs.run.dawn_pending = false
	change_scene_to_file(gs.TERRITORY_SCENE)
	await _frames(8)
	var scene := current_scene as TerritoryScene
	if is_instance_valid(scene.talk):
		scene.talk.get_parent().queue_free()
		scene.talk = null
	gs.guide_set_on(false)
	gs.first_guide.clear()
	scene.minute = 1080.0
	scene.terr.dusk_day = scene.terr.day
	scene.refresh()
	return scene


func _run() -> void:
	root.size = Vector2i(1152, 648)
	TerritoryScene.ask_depart_on = false
	var gs: Node = root.get_node("GameState")
	print("[1일 밤: 끝까지]")
	var scene: TerritoryScene = await _dusk(1)
	_check(not gs.run.went_out(), "새 게임은 아직 밤에 나간 적이 없음")
	var minute: float = scene.minute
	PortalSide.portal_go(scene)
	await _frames(2)
	var cut: MapCutscene = scene.map_scene
	_check(is_instance_valid(cut) and cut.data.id == "watching_light" and not is_instance_valid(scene.departure), "출정 연출 대신 「지켜보는 불빛」")
	_check(not cut.data.steps.any(func(s: Dictionary) -> bool: return String(s.do) in ["say", "mark", "sound"]), "대사 · 이름표 · 소리 없음")
	var gate: Dictionary = scene.terr.gate_building()
	var door := Rect2(Vector2(gate.pos as Vector2i), Vector2(6, 6))
	var house: Rect2i = scene.terr.map.castle_rect()
	var man_ok: bool = true
	var lady_ok: bool = true
	var dark_when_seen: bool = false
	var seen: Dictionary = {}
	Engine.time_scale = 3.0
	for i in 20000:
		if not is_instance_valid(cut) or cut._done:
			break
		var tag: String = ""
		if cut._actors.has("man"):
			var man: Dictionary = cut._actors.man
			man_ok = man_ok and (man.cell as Vector2).y < door.end.y and (man.cell as Vector2).y > door.position.y
			if cut._actors.has("mirabel"):
				var lady: Dictionary = cut._actors.mirabel
				var at: Vector2 = lady.cell
				lady_ok = lady_ok and not (at.y > house.end.y and at.x < house.end.x)
				if not cut._hop.is_empty():
					seen["hop"] = true
				if seen.has("hop") and cut._hop.is_empty() and at.x < scene.terr.castle_center().x + 3.0 and float(man.lamp) == 0.0:
					dark_when_seen = true
					tag = "3_hidden"
				if at.y > scene.terr.castle_center().y + 3.0:
					tag = "4_leaving"
			elif bool(man.get("look", false)) and not seen.has("hop"):
				tag = "2_half"
			elif float(man.lamp) == 1.0 and not seen.has("hop") and bool(man.get("moving", false)):
				tag = "1_comes"
			elif seen.has("4_leaving") and float(man.lamp) == 1.0:
				tag = "5_back"
		if tag != "" and not seen.has(tag):
			seen[tag] = true
			await _snap(tag)
		await process_frame
	Engine.time_scale = 1.0
	_check(man_ok, "남자는 늘 돌문 바닥보다 뒤 줄 (문에 가려짐)")
	_check(dark_when_seen, "미라벨이 내다보면 등불이 꺼지고 문 뒤로")
	_check(lady_ok, "미라벨은 앞문 앞을 지나지 않음")
	_check(["1_comes", "2_half", "3_hidden", "4_leaving", "5_back"].all(func(k: String) -> bool: return seen.has(k)), "다섯 장면이 차례로 (%s)" % [seen.keys()])
	_check(is_equal_approx(scene.minute, minute) if is_instance_valid(scene) else true, "시계가 멈춰 있음")
	await _frames(8)
	_check(current_scene != null and current_scene.scene_file_path == gs.NIGHT_MAP_SCENE, "→ 바로 밤 지도")
	_check(int(gs.run.field_flags.get(Flags.FIRST_OUT, 0)) == 1 and not EveningFlow.first_night_due(gs.run), "나간 날 기록 · 다음 밤부터는 안 나옴")
	_check(RunState.from_dict(gs.run.plan, JSON.parse_string(JSON.stringify(gs.run.to_dict()))).went_out(), "저장해도 기억")
	gs.end_run()

	print("[2일에 처음 나감 · 바로 끝내기]")
	scene = await _dusk(2)
	PortalSide.portal_go(scene)
	await _frames(3)
	cut = scene.map_scene
	_check(is_instance_valid(cut) and cut.data.steps.any(func(s: Dictionary) -> bool: return String(s.get("text", "")) == "2일 밤"), "자막은 그날")
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	click.position = Vector2(500, 300)
	root.push_input(click)
	await _frames(8)
	_check(current_scene != null and current_scene.scene_file_path == gs.NIGHT_MAP_SCENE and int(gs.run.field_flags.get(Flags.FIRST_OUT, 0)) == 2, "클릭 한 번에 밤 지도 · 나간 날 2일")
	gs.end_run()

	print("[이미 나가 본 저장 · 출발 준비 화면에서]")
	scene = await _dusk(3)
	gs.run.field_flags[Flags.SHOWN + "w_t1"] = true
	PortalSide.portal_go(scene)
	await _frames(3)
	_check(not is_instance_valid(scene.map_scene) and is_instance_valid(scene.departure), "나가 본 판은 늘 하던 출정 연출")
	gs.end_run()
	scene = await _dusk(1)
	gs.prep_from_territory = true
	change_scene_to_file(gs.DUSK_SCENE)
	await _frames(8)
	current_scene.call("_depart")
	await _frames(12)
	scene = current_scene as TerritoryScene
	_check(scene != null and is_instance_valid(scene.map_scene) and scene.map_scene.data.id == "watching_light", "출발 준비에서 나서도 영지에서 연출부터")
	if scene != null and is_instance_valid(scene.map_scene):
		scene.map_scene.skip()
	await _frames(8)
	_check(current_scene != null and current_scene.scene_file_path == gs.NIGHT_MAP_SCENE, "→ 밤 지도")
	gs.delete_save()
	print("\n결과: %s (실패 %d)" % ["통과" if _failures == 0 else "실패", _failures])
	quit(1 if _failures > 0 else 0)
