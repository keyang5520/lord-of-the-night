extends SceneTree
## 군대가 오는 날의 오후 (RaidEve): 빨간 줄 · 먼 북소리 · 숨는 마을 · 수입은 그대로.
## 실행: Godot --path . --script res://tests/ui_raid_eve_click.gd [-- shot=<폴더>]

var _failures: int = 0
var _shot: String = ""
var gs: Node


func _initialize() -> void:
	create_timer(70.0).timeout.connect(func() -> void:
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
	current_scene.set("day_speed", 0)
	return current_scene as TerritoryScene


func _afternoon(scene: TerritoryScene) -> void:
	var run: RunState = gs.run
	var t: TerritoryLogic = scene.terr
	scene.day_speed = 0
	_check(scene.shut_homes.size() > 0 and scene.eve.hiding(), "17:40에 불러와도 이미 숨는 중")
	run.field_flags.erase(Flags.LATE + "varg")
	t.minute = 500
	scene.minute = TerritoryHud.DAY_START + 500.0
	await _frames(3)
	_check(RaidEve.line(run) == "" and scene.shut_homes.is_empty(), "바르그 전 14:20: 아직 보통 날")
	run.field_flags[Flags.LATE + "varg"] = "calm"
	_check(RaidEve.line(run).begins_with("선발대 도착까지 4시간"), "바르그를 만나면 바로: " + RaidEve.line(run))
	run.field_flags.erase(Flags.LATE + "varg")
	t.minute = 610
	scene.minute = TerritoryHud.DAY_START + 610.0
	scene.refresh()
	await create_timer(0.4).timeout
	var line: Button = scene.tabs.urgent
	_check(line.visible and line.text.contains("선발대 도착까지 2시간") and (line.get_theme_stylebox("normal") as StyleBox) != null and scene.tabs._urgent_red, "안 만났으면 15:00부터 빨간 줄 (%s)" % line.text)
	_check(is_equal_approx(float(gs.music.mix.get("day", 0.0)), RaidEve.MUSIC.x), "낮 음악이 잦아듦")
	scene.day_speed = 1
	scene.eve._drum = 0.0
	await _frames(2)
	scene.day_speed = 0
	_check(int(scene.eve.sounds.played.get("war_drum", 0)) == 1, "먼 북소리")
	await _snap("eve_1610")
	var crowd: int = t.book.people.size()
	var last_shut: int = 0
	for m: int in [672, 690, 705, 719]:
		t.minute = m
		scene.minute = TerritoryHud.DAY_START + m + 0.5
		await create_timer(0.3).timeout
		var in_n: int = t.book.people.filter(func(p: Dictionary) -> bool: return scene.eve.gone(int(p.id))).size()
		_check(scene.shut_homes.size() >= last_shut, "%s: 집에 들어간 사람 %d / %d · 꺼진 건물 %d / %d" % [TerritoryLogic.clock_text(m), in_n, crowd, scene.shut_homes.size(), t.buildings.size()])
		last_shut = scene.shut_homes.size()
		await _snap("eve_%d" % m)
	_check(last_shut == t.buildings.size() and t.book.people.all(func(p: Dictionary) -> bool: return scene.eve.gone(int(p.id)) or not scene.people._spots.has("p:%d" % int(p.id))), "18:00 전에 길에 아무도 없고 창문이 모두 꺼짐")


## 연출은 그림뿐: 숨는 동안 규칙 상태가 한 글자도 안 바뀌고, 숨은 일꾼도 17:00 뒤에 계속 벎.
## (하루 수입 총합은 영지의 무작위 때문에 같은 조건끼리도 조금씩 달라서 견주지 않음)
func _income() -> void:
	var scene: TerritoryScene = await _day8("test_mid_day9")
	scene.set_process(false)
	var t: TerritoryLogic = scene.terr
	t.minute = 540
	t.logistics.agents.clear()
	t.book.apply_seats(t.book.plan_seats(true))
	t.work_until(660)
	var state: String = _state(t)
	for m in range(660, 721, 5):
		scene.minute = TerritoryHud.DAY_START + m
		await _frames(2)
	var gone: Array = t.book.people.filter(func(p: Dictionary) -> bool: return scene.eve.gone(int(p.id)))
	_check(gone.size() > 10 and _state(t) == state, "%d명이 숨는 동안 영지 규칙 상태는 그대로" % gone.size())
	var before: Dictionary = t.amounts()
	t.work_until(720)
	var after: Dictionary = t.amounts()
	_check(after.keys().any(func(k: String) -> bool: return int(after[k]) > int(before.get(k, 0))), "마지막 1시간의 일도 한 것으로 침 (%s → %s)" % [before, after])


func _state(t: TerritoryLogic) -> String:
	return var_to_str([gs.run.to_dict(), t.logistics.agents.keys(), t.logistics.agents.values().map(func(a: Dictionary) -> Array: return [a.kind, a.cell, a.path, a.work, a.wait, a.home])])


func _run() -> void:
	await process_frame
	root.size = Vector2i(1152, 648)
	for a in OS.get_cmdline_user_args():
		if a.begins_with("shot="):
			_shot = a.trim_prefix("shot=")
	gs = root.get_node("GameState")
	DepartureFx.skip_all = false
	print("[8일 오후: 마을이 숨을 죽임]")
	await _afternoon(await _day8("test_mid_day6"))
	print("[수입]")
	await _income()
	gs.end_run()
	gs.delete_save()
	print("\n결과: 실패 %d" % _failures)
	quit(1 if _failures > 0 else 0)
