extends SceneTree
## 4일 아침 「남작의 사자」 (AuditScene.envoy): 걸어 들어와 땅 · 고발 · 지하 이야기를 하고 돌아감, 고르기 없음, 한 번만. 끝나면 4일 심부름은 그대로.
## 화면이 있으면 장면을 찍음 (-- --snap=폴더). 실행: Godot --headless --path . --script res://tests/ui_envoy_click.gd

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


func _run() -> void:
	root.size = Vector2i(1152, 648)
	TerritoryScene.ask_depart_on = false
	var gs: Node = root.get_node("GameState")
	gs.start_test_run("res://data/run/test_mid_day6.json")
	gs.run.opening.skip()
	gs.run.territory.gate.applicants.clear()
	gs.run.territory.audit.envoy_choice = ""
	gs.run.dawn_pending = false
	gs.run.territory.day = 4
	gs.run.night_index = 2
	gs.run.territory.audit.ledger_told = true
	change_scene_to_file(gs.TERRITORY_SCENE)
	await _frames(8)
	var scene := current_scene as TerritoryScene
	gs.guide_set_on(false)
	for i in 300:  # 아침의 다른 창을 닫음
		if is_instance_valid(scene.map_scene):
			break
		gs.first_guide.clear()
		if is_instance_valid(scene.talk):
			scene.talk.get_parent().queue_free()
			scene.talk = null
		if is_instance_valid(scene.cutscene):
			scene.cutscene.queue_free()
			scene.cutscene = null
		scene.report_box.visible = false
		await process_frame
	var cut: MapCutscene = scene.map_scene
	_check(is_instance_valid(cut), "4일 아침에 저절로 시작 (%d일)" % scene.terr.day)
	if not is_instance_valid(cut):
		quit(1)
		return
	var said: PackedStringArray = []
	var worry: int = scene.terr.suspicion
	Engine.time_scale = 4.0
	while is_instance_valid(cut) and not cut._done:
		_check(not is_instance_valid(cut._box), "고르기 없음") if is_instance_valid(cut._box) else null
		if not cut._say.is_empty():
			var line: String = "%s: %s" % [cut._say.who, cut._say.text]
			if not said.has(line):
				said.append(line)
				cut._shown = 999.0
				await _frames(2)
				await _snap("envoy_%d" % said.size())
			cut._advance_say()
		await process_frame
	Engine.time_scale = 1.0
	await _frames(5)
	var all: String = "\n".join(said)
	_check(said.size() == 6 and all.contains("envoy: 이 땅은 본디 남작령") and all.contains("없는 마을이라 하셨더군요") and all.contains("7일에 감찰관과 함께 남작님도") and all.contains("지하는 어떻게 알지"), "여섯 마디: 땅 · 신청서 · 고발 · 지하")
	_check(scene.terr.audit.envoy_choice == "polite" and scene.terr.suspicion == worry and not is_instance_valid(scene.map_scene), "한 번만 · 의심 그대로")
	_check(String(SebasErrand.row_on(gs.run, 4).get("id", "")) == "d4" and ErrandEffects.picked(gs.run.field_flags, "d4") == "", "4일 심부름은 아직 고를 수 있음")
	gs.delete_save()
	print("\n결과: %s (실패 %d)" % ["통과" if _failures == 0 else "실패", _failures])
	quit(1 if _failures > 0 else 0)
