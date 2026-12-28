extends SceneTree
## 던전 시험판 화면 (C-324): 타이틀 줄 → 방 지도 → 전투 → 돌아옴 → 보스 → 끝 → 타이틀. 저장 파일은 안 건드림.
## 실행: Godot --headless --path . --script res://tests/ui_dungeon_click.gd   (-- --shot=폴더)

var _failures: int = 0
var _shot_dir: String = ""
var gs: Node


func _initialize() -> void:
	RunState.default_story = false  # 옛 이야기의 규칙을 검사함 (새 이야기로 옮기면 이 줄을 지움)
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--shot="):
			_shot_dir = arg.trim_prefix("--shot=")
	create_timer(100.0).timeout.connect(func() -> void:
		print("FAIL 시간 초과")
		quit(2))
	_run.call_deferred()


func _check(cond: bool, label: String) -> void:
	print("  %s %s" % ["ok  " if cond else "FAIL", label])
	_failures += int(not cond)


func _in(path: String) -> bool:
	return current_scene != null and current_scene.scene_file_path == path


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _shot(id: String) -> void:
	if _shot_dir != "":
		RenderingServer.render_loop_enabled = true  # 찍을 때만 그림 (--fixed-fps 60과 같이)
		await _frames(6)
		root.get_texture().get_image().save_png("%s/%s.png" % [_shot_dir, id])
		RenderingServer.render_loop_enabled = false


func _press(id: String) -> void:
	var b: Button = root.find_child(id, true, false)
	if b == null or b.disabled or not b.is_visible_in_tree():
		_check(false, "버튼 없음: " + id)
		return
	var pos: Vector2 = b.get_global_transform_with_canvas() * (b.size / 2.0)
	_check(root.get_visible_rect().encloses(b.get_global_rect()), "%s 화면 안" % id)
	for pressed in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = pressed
		e.position = pos
		e.global_position = pos
		root.push_input(e)
		await process_frame
	await _frames(4)


## 전투에 들어가 바로 이긴 것으로 하고 돌아옴
func _win() -> void:
	await _press("DungeonFight")
	await _frames(8)
	var battle: Node = current_scene  # 장면 클래스 이름은 여기서 쓰면 GameState보다 먼저 읽혀 컴파일이 안 됨
	_check(_in(gs.BATTLE_SCENE), "전투 화면")
	if not _in(gs.BATTLE_SCENE):
		return
	if gs.dungeon.at in ["stairs", "keeper"]:
		await _frames(40)
		await _shot("battle_" + gs.dungeon.at)
	if gs.dungeon.at == "keeper":
		var boss: DarkUnit = battle._logic.gimmick.boss
		boss.hp = boss.data.max_hp / 2
		await _frames(50)
		await _shot("battle_keeper_half")
	battle._logic._result = BattleOutcome.Result.VICTORY
	battle._finish()
	await _frames(4)
	if gs.dungeon.at == "stairs" or gs.dungeon.finished:
		await _shot("result")
	await _press("ResultOk")
	await _frames(6)
	_check(_in(gs.DUNGEON_SCENE), "던전으로 돌아옴")


func _run() -> void:
	await process_frame
	root.size = Vector2i(1152, 648)
	gs = root.get_node("GameState")
	var had: bool = gs.has_save()
	change_scene_to_file("res://scenes/ui/title.tscn")
	await _frames(6)
	await _shot("title")
	await _press("TitleDungeon")
	await _frames(4)
	_check(_in(gs.DUNGEON_SCENE), "타이틀 → 던전")
	await _shot("map_start")
	await _press("Room_stairs")
	await _win()
	await _press("DungeonCandle")
	for step: String in ["Room_fork", "Room_ward"]:
		await _press(step)
	await _win()
	await _shot("map_ward")
	await _press("Room_beds")
	await _press("DungeonTake")
	await _press("Room_well")
	_check((root.find_child("Room_keeper", true, false) as Button).disabled, "인장 하나로는 보스 문이 안 열림")
	await _press("DungeonRest")
	await _press("DungeonShortcut")
	await _shot("map_well")
	await _press("Room_offering")
	await _press("Room_relics")
	await _win()
	await _press("Room_offering")
	await _press("DungeonTake")
	await _press("Room_well")
	await _press("Room_keeper")
	await _shot("map_keeper")
	await _win()
	_check(root.find_child("DungeonAgain", true, false) != null, "끝 화면")
	await _shot("map_end")
	await _press("DungeonLeave")
	await _frames(6)
	_check(_in("res://scenes/ui/title.tscn") and gs.dungeon == null, "타이틀로 · 던전 비움")
	_check(gs.has_save() == had, "저장 파일은 그대로")
	# 던전 도중 본편 저장을 불러오면 던전은 끝 (제 임시 파일만 쓰고 지움)
	var path: String = gs.user_file("dungeon_test.json")
	gs.start_new_run()
	var data: Dictionary = gs.run.to_dict()
	data["plan"] = gs.run.plan.resource_path
	gs.end_run()
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	file.store_string(JSON.stringify(data))
	file.close()
	await _press("TitleDungeon")
	_check(gs.dungeon != null and gs.load_run(path) and gs.run != null and gs.dungeon == null, "던전 도중 불러오기: 던전이 비워짐")
	DirAccess.remove_absolute(path)
	print("실패 %d개" % _failures if _failures > 0 else "모두 통과")
	quit(int(_failures > 0))
