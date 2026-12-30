extends SceneTree
## 4일 아침 「남작의 사자」 (EnvoyScene): 걸어 들어와 땅 · 고발 · 지하 이야기를 하고 돌아감, 고르기 없음, 한 번만. 끝나면 4일 심부름은 그대로.
## 세바스가 창 앞을 두 번 막고 · 토빈은 집 뒤에서 엿보고 · 미라벨은 문 안에서만. 판마다 다른 경우 (토빈 없음 · 밤에 안 나감 · 이야기 밀림 · 커진 집 · 막힌 길)도 끝까지 재생.
## 화면이 있으면 장면을 찍음 (-- --snap=폴더). 실행: Godot --headless --path . --script res://tests/ui_envoy_click.gd

var _failures: int = 0
var _snap_dir: String = ""


func _init() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--snap="):
			_snap_dir = arg.trim_prefix("--snap=")
	create_timer(110.0, true, false, true).timeout.connect(func() -> void:
		print("  FAIL 시간 초과 (110초)")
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


## 장면을 끝까지 넘기며 본 것을 모음
func _play(scene: TerritoryScene, tag: String) -> Dictionary:
	var cut: MapCutscene = scene.map_scene
	var got: Dictionary = {"said": PackedStringArray(), "blocks": 0, "peeked": false, "hidden": false, "lady": false, "door": 0}
	var home: Vector2 = scene.terr.castle_center()
	var side: float = 0.0
	Engine.time_scale = 10.0
	while is_instance_valid(cut) and not cut._done:
		_check(false, "고르기가 뜸") if is_instance_valid(cut._box) else null
		got.lady = got.lady or cut._actors.has("mirabel")
		got.door = maxi(got.door, int(cut._house.get("open", 0)))
		if cut._actors.has("tobin") and not got.hidden:
			var x: float = absf((cut._actors.tobin.cell as Vector2).x - home.x)
			got.peeked = got.peeked or x > EnvoyScene.PEEK_X[0] - 0.1
			got.hidden = got.peeked and x < 1.5
		if not cut._say.is_empty():
			var line: String = "%s: %s" % [cut._say.who, cut._say.text]
			if not (got.said as PackedStringArray).has(line):
				got.said.append(line)
				cut._shown = 999.0
				if cut._actors.has("envoy") and cut._actors.has("sebas"):  # 말하는 때마다 둘이 안 겹치고, 창 앞이면 세바스가 창 쪽
					var e: Vector2 = cut._actors.envoy.cell - home
					var s: Vector2 = cut._actors.sebas.cell - home
					_check(e.distance_to(s) >= 0.7, "%s: 둘이 안 겹침 (%.1f)" % [tag, e.distance_to(s)]) if e.distance_to(s) < 0.7 else null
					if e.y < 5.0 and s.y < e.y and signf(s.x - e.x) != side:
						side = signf(s.x - e.x)
						got.blocks += 1
				await _frames(2)
				await _snap("%s_%d" % [tag, got.said.size()])
			cut._advance_say()
		await process_frame
	Engine.time_scale = 1.0
	await _frames(5)
	return got


func _again(scene: TerritoryScene, tag: String) -> Dictionary:
	scene.play_map_scene(EnvoyScene.new(scene, scene.terr).make(), scene.grid_view.fit_view)
	return await _play(scene, tag)


## 판마다 다를 때
func _variants(scene: TerritoryScene) -> void:
	var t: TerritoryLogic = scene.terr
	var run: RunState = scene.the_run
	var flags: Dictionary = run.field_flags.duplicate()
	for key: String in flags:
		if key == Flags.FIRST_OUT or key.begins_with(Flags.SHOWN):
			run.field_flags.erase(key)
	run.rescue_log.story_delays.append(3)
	var named: Array = t.book.people.filter(func(p: Dictionary) -> bool: return String(p.name) == "토빈")
	for p: Dictionary in named:
		p.name = "보리스"
	var got: Dictionary = await _again(scene, "alone")
	var all: String = "\n".join(got.said as PackedStringArray)
	_check(got.said.size() == 20 and not got.peeked and not all.contains("tobin:") and not all.contains("우리 목수"), "토빈이 없으면 엿보기와 그 말이 빠짐 (%d)" % got.said.size())
	_check(all.contains("…나도 봤을까?") and not all.contains("밤에 나가는 거"), "밤에 안 나갔으면 「…나도 봤을까?」까지만")
	_check(all.contains("8일에 감찰관이") and all.contains("8일까지요") and not all.contains("7일"), "이야기가 밀리면 날짜도 밀림")
	for p: Dictionary in named:
		p.name = "토빈"
	run.rescue_log.story_delays.clear()
	run.field_flags = flags
	var stage: int = t.stage
	t.stage = 2
	scene.grid_view.queue_redraw()
	got = await _again(scene, "castle")
	_check(got.said.size() == 22 and got.door == 0 and not got.lady, "커진 집: 문 · 커튼 없이 말만 (%d)" % got.said.size())
	t.stage = stage
	# 서는 자리마다 건물이 있어도 빈칸에 서고 끝까지 감
	t.stage = 3
	got = await _again(scene, "night")
	_check(got.said.size() == 22 and got.door == 0, "3단계 성에서도 끝까지")
	t.stage = stage
	var home: Vector2 = t.castle_center()
	for off: Vector2 in [Vector2(-2, 5), Vector2(1, 4), Vector2(0, 8), Vector2(3, 1)]:
		t.buildings.append({"id": "hovel", "pos": Vector2i(home + off), "uid": 9000 + t.buildings.size(), "days_left": 0, "assigned": "", "level": 1, "upgrading": false})
	t.logistics.dirty = true
	scene.refresh()
	got = await _again(scene, "blocked")
	_check(got.said.size() == 22, "막힌 길에서도 끝까지 (%d)" % got.said.size())
	scene.play_map_scene(EnvoyScene.new(scene, t).make(), scene.grid_view.fit_view)
	await _frames(3)
	scene.map_scene.skip()
	await _frames(5)
	_check(not is_instance_valid(scene.map_scene) and scene.people.visible, "건너뛰어도 똑같이 끝남")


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
	gs.run.field_flags[Flags.FIRST_OUT] = 1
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
	var worry: int = scene.terr.suspicion
	var got: Dictionary = await _play(scene, "envoy")
	var said: PackedStringArray = got.said
	var all: String = "\n".join(said)
	_check(said.size() == 22 and all.contains("envoy: 이 땅은 본디 남작령") and all.contains("없는 마을이라고 적혀") and all.contains("7일에 감찰관이 올 때 남작님도") and all.contains("tobin: 저… 저를") and all.contains("밤에 나가는 거"), "스물두 마디: 땅 · 장부 · 고발 · 지하 · 토빈 (%d)" % said.size())
	_check(got.blocks == 2, "세바스가 창 앞을 두 번 막음 (%d)" % got.blocks)
	_check(got.peeked and got.hidden, "토빈이 집 뒤에서 몸을 반쯤 내밀었다 숨음")
	_check(not got.lady and got.door == HouseLife.WIDE, "미라벨은 지도에 안 서고 문 안에만")
	_check(Portraits.texture("envoy") != null and Portraits.texture("envoy_sour") != null and PixelArt.walk_sheet(PixelArt.character("envoy")) != null, "사자의 얼굴 둘 · 걷는 그림")
	_check(scene.terr.audit.envoy_choice == "polite" and scene.terr.suspicion == worry and not is_instance_valid(scene.map_scene) and scene.people.visible, "한 번만 · 의심 그대로 · 영지민이 다시 보임")
	_check(String(SebasErrand.row_on(gs.run, 4).get("id", "")) == "d4" and ErrandEffects.picked(gs.run.field_flags, "d4") == "", "4일 심부름은 아직 고를 수 있음")
	await _variants(scene)
	gs.delete_save()
	print("\n결과: %s (실패 %d)" % ["통과" if _failures == 0 else "실패", _failures])
	quit(1 if _failures > 0 else 0)
