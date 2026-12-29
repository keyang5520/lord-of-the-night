extends SceneTree
## 밤 지도의 구름: 언제 걷히는 연출이 나오고 언제 안 나오는지, 연출이 조작을 막지 않는지.
## 실행: Godot --headless --path . --script res://tests/ui_night_clouds.gd

var _failures: int = 0
var gs: Node


func _initialize() -> void:
	_run.call_deferred()


func _check(cond: bool, label: String) -> void:
	print("  %s %s" % ["ok  " if cond else "FAIL", label])
	if not cond:
		_failures += 1


func _frames(n: int) -> void:
	for i in n:
		await process_frame


## 밤 지도 화면을 새로 띄움. night가 null이면 새 밤. 구름 시계는 멈춰 두고 검사가 직접 돌림
func _enter(night: NightMapLogic) -> NightMapScene:
	if current_scene != null:
		current_scene.free()
	gs.night_map = night
	var scene: NightMapScene = (load(gs.NIGHT_MAP_SCENE) as PackedScene).instantiate()
	root.add_child(scene)
	current_scene = scene
	scene._clouds.set_process(false)
	scene.set_process(false)
	await _frames(1)
	return scene


func _new_run(index: int) -> void:
	gs.start_new_run()
	gs.run.opening.skip()
	gs.run.prologue = false
	gs.run.night_index = index


func _run() -> void:
	gs = root.get_node("GameState")
	_clock()
	await _first_night()
	await _arrive()
	await _later()
	await _road()
	print("결과: %d 실패" % _failures)
	quit(1 if _failures > 0 else 0)


func _clock() -> void:
	print("[구름 시계]")
	var c := NightClouds.new()
	c.open(["a"], Vector2.ZERO, 0.1)
	c.tick(0.4)
	c.open(["b"], Vector2.ZERO, 0.1)
	_check(c.slot_of.a != c.slot_of.b and c.progress(c.slot_of.a) > c.progress(c.slot_of.b), "앞 구름이 다 안 걷혀도 다음이 겹쳐서 열림")
	_check(c.fade(c.slot_of.a) == 0.0 and c.unseen().size() == 2, "절반까지는 새 길과 핀이 안 보임")
	c.tick(0.35)
	_check(c.fade(c.slot_of.a) > 0.0 and c.unseen() == ["b"], "절반부터 서서히 나타남")
	c.open(["c"], Vector2.ZERO, -1.0)
	c.open(["d"], Vector2.ZERO, 0.1)
	_check(not c.slot_of.has("a") and c.slot_of.size() == 3, "네 번째가 오면 가장 오래된 것을 바로 끝냄")
	c.tick(1.0)
	_check(not c.busy() and c.slot_of.is_empty(), "1초 뒤 모두 걷힘")
	c.free()


func _first_night() -> void:
	print("[첫 밤]")
	_new_run(0)
	var scene: NightMapScene = await _enter(null)
	_check(scene._clouds.slot_of.size() == scene._vis.size() and scene._vis.has("castle"), "온통 구름에서 보이는 자리가 모두 한꺼번에 열림")
	scene._clouds.tick(1.2)
	_check(scene._clouds.busy(), "첫 밤은 1.5초")
	scene._clouds.tick(0.4)
	_check(not scene._clouds.busy(), "다 걷힘")
	scene = await _enter(gs.night_map)
	_check(not scene._clouds.busy(), "같은 밤에 다시 들어오면 (이어하기 · 전투 뒤) 이미 걷힌 모습")


func _arrive() -> void:
	print("[한 칸 도착]")
	_new_run(3)
	var scene: NightMapScene = await _enter(null)
	_check(not scene._clouds.busy(), "첫 밤이 아니면 이미 밝힌 땅에 연출 없음")
	var night: NightMapLogic = gs.night_map
	night.pins.clear()
	night.rules = night.rules.duplicate() as FieldRules
	night.rules.small_chance = ""
	var had: Dictionary = scene._vis.duplicate()
	night.move_to("n_t1")
	night.pins.clear()
	scene._refresh()
	scene._clouds.tick(2.0)
	had = scene._vis.duplicate()
	night.move_to("n_t2")
	scene._refresh()
	var ids: Array = scene._clouds.slot_of.keys()
	_check(not ids.is_empty() and ids.all(func(id: String) -> bool: return not had.has(id) and scene._vis.has(id)), "새로 보이는 곳만 열림 (%s)" % ", ".join(ids))
	_check(scene._clouds.wave(0).z >= 0.0, "영주가 선 자리부터 바깥으로")
	scene._set_zoom(1)
	_check(ids.has("n_t4") and scene._site_at(scene._site_pos("n_t4")) == "n_t4", "구름이 걷히는 중에도 새 칸이 눌림")
	scene._click_site("n_t3")
	_check(scene._fly_to == "n_t3", "걷히는 중에 다음 칸을 눌러도 바로 움직임")
	# 구름을 못 본 채 전투로 넘어갔다 오면 그 자리만 다시
	scene = await _enter(night)
	_check(scene._clouds.slot_of.size() == ids.size(), "도착하자마자 전투로 넘어가 못 본 자리는 돌아와서 열림")
	scene._clouds.tick(0.7)
	scene = await _enter(night)
	_check(not scene._clouds.busy(), "절반 넘게 걷힌 것을 봤으면 돌아와도 다시 안 덮임")
	# 제자리에서 드러난 곳
	night.flags[Flags.SHOWN + "s_t6"] = true
	scene._refresh()
	_check(scene._clouds.slot_of.has("s_t6") and scene._clouds.wave(int(scene._clouds.slot_of["s_t6"])).z < 0.0, "피 냄새 · 정찰로 드러난 곳은 그 자리에서 열림")


func _later() -> void:
	print("[칙령 · 낮 지도]")
	_new_run(5)
	var night: NightMapLogic = gs.run.make_night_map()
	night.no_fog = true
	var scene: NightMapScene = await _enter(night)
	_check(not scene._clouds.busy(), "이어한 밤엔 칙령이 있어도 연출 없음")
	scene._fresh_night = true
	scene._vis_known = false
	scene._refresh()
	_check(scene._clouds.slot_of.size() > 20 and scene._clouds.wave(0).z < 0.0, "「그림자 군주」를 얻고 처음 나온 밤: 드러난 자리가 모두 한꺼번에 (%d곳)" % scene._clouds.slot_of.size())
	scene._clouds.tick(2.0)
	scene._vis_known = false
	scene._refresh()
	_check(not scene._clouds.busy(), "한 판에 한 번")
	var day := DayMapWindow.new()
	day.setup(gs.run, false)
	root.add_child(day)
	_check(day._clouds == null and not day._vis.is_empty(), "낮 지도는 연출 없이 걷힌 모습")
	day.free()


func _road() -> void:
	print("[동쪽 큰길]")
	_new_run(10)
	gs.run.field_flags[Flags.VARG_ROAD] = true
	var scene: NightMapScene = await _enter(null)
	_check(scene._night.ringed and scene._road_t >= 0.0, "큰길이 열리고 처음 나온 밤: 성 쪽부터 열림")
	scene._tick_road(2.0)
	_check(scene._road_t < 0.0, "1.5초면 끝")
	scene._vis_known = false
	scene._refresh()
	_check(scene._road_t < 0.0, "한 판에 한 번")
