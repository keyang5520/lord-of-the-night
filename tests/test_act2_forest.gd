extends SceneTree
## 2막: 얻은 땅 쪽 숲이 새벽에 열리고, 저장 · 옛 저장에서도 그대로인지. 창으로 띄우면 (-- shot=경로) 열린 모습 한 장.

var _failures: int = 0


func _initialize() -> void:
	create_timer(100.0).timeout.connect(func() -> void: quit(2))
	_go.call_deferred()


func _check(ok: bool, label: String) -> void:
	print("  %s %s" % ["ok  " if ok else "FAIL", label])
	_failures += int(not ok)


func _go() -> void:
	await process_frame
	var gs: GameStore = root.get_node("GameState")
	gs.start_act2_trial(false)
	var run: RunState = gs.run
	var t: TerritoryLogic = run.territory
	var base: int = t.map.land_cells(t.stage)
	run.field_flags[Flags.ACT2_DUEL + "north"] = Act2Plan.FOLDED
	for realm: String in ["west", "south"]:
		Act2Plan.choose(run.field_flags, realm, Act2Plan.OCCUPY)
	var notes: Array[String] = []
	HomeForest.dawn(run, notes)
	_check(t.stage == 2 and t.map.open_sides == (["west", "south"] as Array[String]) and t.map.land_cells(2) > base and notes.size() == 1, "서 · 남이 열림, 접은 북쪽은 안 열림 %s" % [notes])
	_check(DawnAlerts.pick(notes).size() == 1 and t.base_ground(Vector2i(4, 30)) != "N" and t.base_ground(Vector2i(48, 5)) == "N", "새벽 카드 · 땅")
	_check(t.map.portal_rect() == t.map.crossroads[2], "갈림길이 남쪽 끝으로")
	var saved: Dictionary = JSON.parse_string(JSON.stringify(run.to_dict()))
	var again: RunState = RunState.from_dict(run.plan, saved)
	_check(again.territory.map.rows == t.map.rows and again.territory.forest_news == t.forest_news and again.territory.buildings.size() == t.buildings.size(), "저장 → 그대로")
	saved.territory.erase("open_sides")
	saved.territory.erase("forest_news")
	again = RunState.from_dict(run.plan, saved)
	_check(again.territory.map.rows == t.map.rows and again.territory.forest_news.is_empty(), "옛 저장 → 얻은 땅에서 채움")
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("shot="):
			await _shot(gs, arg.trim_prefix("shot="))
	print("실패 %d개" % _failures if _failures > 0 else "모두 통과")
	quit(1 if _failures > 0 else 0)


func _shot(gs: GameStore, path: String) -> void:
	change_scene_to_file(gs.run_scene())
	for i in 20:
		await process_frame
	var scene: TerritoryScene = current_scene as TerritoryScene
	scene.play_forest_open()
	for i in 900:
		if not is_instance_valid(scene.map_scene):
			break
		if not scene.map_scene._say.is_empty():
			scene.map_scene._advance_say()
		await process_frame
	_check(not is_instance_valid(scene.map_scene) and scene.land_fx.is_empty(), "연출이 끝남")
	scene.report_box.visible = false
	scene.ui_root.visible = false
	scene.grid_view.modulate = Color.WHITE
	scene.grid_view.zoom_px = 10.0
	scene.grid_view.focus_cell(Vector2(48, 30))
	for i in 5:
		await process_frame
	root.get_texture().get_image().save_png(path)
