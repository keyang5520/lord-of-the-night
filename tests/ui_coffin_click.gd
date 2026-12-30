extends SceneTree
## 2일 새벽의 지도 위 연출 「관과 책상」 (coffin_desk.tres): 미라벨이 내려와 마주 봄 · 목검을 받아 듦 · 대사 차례 · 끝까지 = 건너뛰기.
## 화면이 있으면 장면을 찍음 (-- --snap=폴더). 나오는 때는 ui_research_click · ui_new_story_click이 봄
## 실행: Godot --headless --path . --script res://tests/ui_coffin_click.gd

const OLD: Array[String] = ["한 번도 안 맞", "매번 맞아", "그날도 투구를 썼는데", "성문"]

var _failures: int = 0
var _snap_dir: String = ""


func _init() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--snap="):
			_snap_dir = arg.trim_prefix("--snap=")
	create_timer(75.0, true, false, true).timeout.connect(func() -> void:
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


func _snap(file: String) -> void:
	if _snap_dir == "" or DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/%s.png" % [_snap_dir, file])


## 새 게임 → 2일로 넘긴 셈 치고 연출만 시작
func _enter() -> TerritoryScene:
	var gs: Node = root.get_node("GameState")
	OpeningCutscene.skip_next = true
	gs.start_new_run()
	gs.run.opening.skip()
	change_scene_to_file(gs.TERRITORY_SCENE)
	await _frames(8)
	var scene := current_scene as TerritoryScene
	if is_instance_valid(scene.talk):
		scene.talk.get_parent().queue_free()
		scene.talk = null
	scene.terr.research.open_cellar(scene.terr)
	scene._play_coffin_desk()
	await _frames(2)
	return scene


func _after(scene: TerritoryScene) -> Array:
	var cellar: CellarView = scene.cellar
	return [scene.in_cellar, cellar.visible, cellar.show_desk, cellar.show_sebas, cellar.actors, cellar.props, cellar.tone, cellar.zoom_px, cellar.origin,
		scene.people.visible, scene.ui_root.visible, scene._cellar_exit.visible, scene.terr.research.open, scene.terr.research.visited, scene.terr.minute, scene.prompt.text]


func _run() -> void:
	root.size = Vector2i(1152, 648)
	var gs: Node = root.get_node("GameState")
	print("[끝까지 보기]")
	var scene: TerritoryScene = await _enter()
	var cut: MapCutscene = scene.map_scene
	_check(is_instance_valid(cut) and cut.data.id == "coffin_desk" and scene.cellar.zoom_px > CellarView.ZOOMS[1], "지하실을 가까이")
	var said: PackedStringArray = []
	var held: Dictionary = {}  # 대사 → 목검을 든 사람
	var facing: bool = true
	Engine.time_scale = 6.0
	for i in 12000:
		if not is_instance_valid(cut) or cut._done:
			break
		if not cut._say.is_empty():
			var text: String = String(cut._say.text)
			if said.is_empty() or said[-1] != text:
				said.append(text)
				var cast: Dictionary = scene.cellar.actors
				held[text] = cast.keys().filter(func(id: String) -> bool: return bool(cast[id].get("sword", false)))
				if text.begins_with("…제재소 정도는") or text.begins_with("왜 그랬을까") or text.begins_with("그럼 왜"):
					facing = facing and (cast.mirabel.cell as Vector2).y > 5.0 and (cast.mirabel.cell as Vector2).x < (cast.sebas.cell as Vector2).x and (cast.mirabel.dir as Vector2).x > 0.0 and (cast.sebas.dir as Vector2).x < 0.0
				cut._shown = 999.0
				await _frames(2)
				await _snap("coffin_%02d" % said.size())
			cut._advance_say()
		await process_frame
	Engine.time_scale = 1.0
	await _frames(4)
	var all: String = "\n".join(said)
	_check(said.size() == 22, "대사 %d줄" % said.size())
	_check(said.size() > 0 and said[-1] == "저도 얼굴은 못 봤습니다. …찾을 사람이 둘이군요.", "끝 줄 「찾을 사람이 둘이군요」")
	_check(OLD.all(func(line: String) -> bool: return not all.contains(line)), "옛 대사 · 성문 이야기는 없음")
	_check(facing, "미라벨이 책상 앞까지 내려와 세바스와 마주 봄")
	var from: int = said.find("관 바닥에서 이런 것도 나왔습니다. 목검입니다. 손잡이에 서툰 글씨로 「C」. …버릴까요?")
	_check(from > 0 and held[said[from]] == ["sebas"] and held[said[from - 1]] == [], "세바스가 목검을 꺼내 듦")
	_check(from > 0 and range(from + 1, said.size()).all(func(i: int) -> bool: return held[said[i]] == ["mirabel"]), "미라벨이 받아서 끝까지 들고 있음")
	var full: Array = _after(scene)
	_check(not is_instance_valid(scene.map_scene) and scene.in_cellar and scene.cellar.show_desk and scene.cellar.zoom_px == CellarView.ZOOMS[1], "끝 → 지하실 지도 · 연구대 · 보통 크기")
	await _snap("coffin_after")
	gs.end_run()
	print("[건너뛰기]")
	for at: int in [0, 9]:  # 처음 · 목검을 든 뒤
		scene = await _enter()
		cut = scene.map_scene
		Engine.time_scale = 6.0
		var count: int = 0
		for i in 4000:
			if count >= at:
				break
			if not cut._say.is_empty():
				count += 1
				cut._shown = 999.0
				cut._advance_say()
			await process_frame
		Engine.time_scale = 1.0
		var e := InputEventKey.new()
		e.keycode = KEY_ESCAPE
		e.physical_keycode = KEY_ESCAPE
		e.pressed = true
		Input.parse_input_event(e)
		await _frames(4)
		var same: Array = _after(scene)
		_check(same == full, "대사 %d줄 뒤 Esc → 끝까지 본 것과 똑같음%s" % [at, "" if same == full else " (%s / %s)" % [same, full]])
		gs.end_run()
	gs.delete_save()
	print("\n결과: %s (실패 %d)" % ["통과" if _failures == 0 else "실패", _failures])
	quit(1 if _failures > 0 else 0)
