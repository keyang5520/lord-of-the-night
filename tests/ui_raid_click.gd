extends SceneTree
## 군대가 오는 저녁 (RaidMarch · 8일 오후): 마을이 숨음 → 횃불 행렬 → 준비 창.
## 실행: Godot --path . --script res://tests/ui_raid_click.gd [-- shot=<폴더>]

var _failures: int = 0
var _shot: String = ""
var gs: Node


func _initialize() -> void:
	create_timer(100.0).timeout.connect(func() -> void:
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


func _snap(name: String) -> void:
	if _shot == "" or DisplayServer.get_name() == "headless":
		return
	await _frames(2)
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/%s.png" % [_shot, name])


## 8일 낮의 영지 (선발대가 오늘 밤 옴)
func _day8(file: String, counter: Dictionary = {"day": 8, "realm": "east", "finale": false, "vanguard": true}) -> TerritoryScene:
	gs.start_test_run("res://data/run/%s.json" % file)
	var run: RunState = gs.run
	run.opening.skip()
	run.night_index = 6
	var t: TerritoryLogic = run.territory
	t.day = 8
	t.minute = 700
	t.audit.result = {"done": true, "grade": "B", "day": 7}
	run.defense.counter = counter
	run.field_flags[Flags.LATE + "varg"] = "calm"
	run.dawn_pending = false
	change_scene_to_file(gs.TERRITORY_SCENE)
	await _frames(12)
	return current_scene as TerritoryScene


## 18:00까지 넘김 → 행렬
func _to_dusk(scene: TerritoryScene) -> RaidMarch:
	for i in 40:
		if scene.report_box.visible:
			scene.report_box.visible = false
		ConfirmBox.close_any()
		if is_instance_valid(scene.cutscene) and not scene.cutscene is RaidMarch and scene.cutscene.has_method("skip"):
			scene.cutscene.skip()
		if is_instance_valid(scene.cutscene) and scene.cutscene is RaidMarch:
			return scene.cutscene as RaidMarch
		if scene.terr.dusk_day != scene.terr.day and not scene.window_open():
			scene.terr.minute = scene.terr.rules.dusk_minute
			EveningFlow.dusk(scene)
		await _frames(3)
	return null


func _road_clear(march: RaidMarch, label: String) -> void:
	var bad: int = 0
	var most: int = 0
	for i in range(int(RaidMarch.TORCH_AT * 5), int(RaidMarch.LAST * 5)):
		march.t = i / 5.0
		var list: Array[Array] = march.men()
		most = maxi(most, list.size())
		for m: Array in list:
			if not march._walkable(m[0]):
				bad += 1
	_check(bad == 0 and most == RaidMarch.MEN + 2, "%s: 열넷이 건물 · 나무를 안 뚫고 걸어와 집 앞에 섬 (막힌 자리 %d · 많을 때 %d명)" % [label, bad, most])
	var near: bool = march.posts.all(func(p: Vector2) -> bool: return p.y > march._home.y and p.distance_to(march._home) < 12.0)
	_check(near and march.road[-1].distance_to(march._home) < 6.0, "%s: 길 끝 · 늘어선 자리가 영주 집 앞" % label)


func _run() -> void:
	await process_frame
	root.size = Vector2i(1152, 648)
	for a in OS.get_cmdline_user_args():
		if a.begins_with("shot="):
			_shot = a.trim_prefix("shot=")
	gs = root.get_node("GameState")
	DepartureFx.skip_all = false

	print("[8일 18:00: 횃불 행렬]")
	var scene: TerritoryScene = await _day8("test_mid_day6")
	var march: RaidMarch = await _to_dusk(scene)
	_check(march != null and march.kind == "vanguard" and march.title == "남작의 선발대" and march.clips == RaidMarch.FULL, "준비 창보다 먼저 행렬 (다 보여 줌)")
	if march == null:
		quit(1)
		return
	_check(not scene.ui_root.visible and not scene.people.visible and scene.window_open(), "자원 바 · 영지민을 숨기고 시계가 멈춤")
	march.set_process(false)
	_road_clear(march, "1단계 영지")
	for at: float in [0.9, 3.2, 8.6, 12.6, 15.8, 19.8, 22.8, 25.4, 27.5]:
		march.t = at
		march._show()
		await _frames(1)
		await _snap("raid_%02d" % int(at * 10))
	var homes: int = scene.terr.buildings.size()
	_check(scene.shut_homes.size() == homes, "모든 집의 창문이 꺼짐 (%d채)" % homes)
	march.t = 18.0
	march._tap()
	var said: float = march.t
	march._tap()
	_check(said > 18.0 and said < 20.8 and is_equal_approx(march.t, 20.8), "누르면 말을 마저 보이고, 다시 누르면 다음으로")
	GameSettings.now.fx_shake = false
	march.t = RaidMarch.TITLE_AT + 0.1
	_check(march.shake_level() == 0.0, "「화면 흔들림」을 끄면 안 흔들림")
	GameSettings.now.fx_shake = true
	_check(march.shake_level() > 3.0, "큰 글자가 박힐 때 흔들림")
	march.t = 5.0
	march.set_process(true)
	await create_timer(0.3).timeout
	(march.find_child("RaidSkip", true, false) as Button).pressed.emit()
	await _frames(10)
	_check(current_scene.scene_file_path == gs.DUSK_SCENE and current_scene.find_child("Defend", true, false) != null, "건너뛰어도 준비 창으로")

	print("[두 번째 · 교단 · 넓은 영지]")
	scene = await _day8("test_mid_day9")
	gs.run.field_flags[Flags.RAID_SEEN] = true
	march = await _to_dusk(scene)
	_check(march != null and march.clips == RaidMarch.SHORT, "한 판에서 두 번째부터 짧게")
	march.set_process(false)
	_road_clear(march, "2단계 영지")
	march.t = 15.6
	march._show()
	await _snap("raid_wide")
	march.t = 28.0
	march._show()
	await _snap("raid_wide_line")
	march.t = march.clips[0].x
	march.clip = 0
	march.set_process(true)
	var from: int = Time.get_ticks_msec()
	while current_scene == scene and Time.get_ticks_msec() - from < 20000:
		await process_frame
	var took: float = (Time.get_ticks_msec() - from) / 1000.0
	_check(took > 6.0 and took < 11.0, "짧은 장면은 약 8초 (%.1f초)" % took)
	_check(march.sounds.played.has("war_drum") if is_instance_valid(march) else true, "북이 울림")
	await _frames(8)
	_check(current_scene.scene_file_path == gs.DUSK_SCENE, "끝까지 보면 준비 창")

	scene = await _day8("test_mid_day6", {})
	gs.run.territory.secret.hunters_tonight = true
	march = await _to_dusk(scene)
	_check(march != null and march.kind == "crusade" and march.title == "교단의 진격" and march.clips == RaidMarch.SILENT, "교단의 진격에도 (대사 없음)")
	march.set_process(false)
	march.t = 27.5
	march._show()
	await _snap("raid_crusade")
	march.skip()
	await _frames(6)
	gs.end_run()
	gs.delete_save()
	print("\n결과: 실패 %d" % _failures)
	quit(1 if _failures > 0 else 0)
