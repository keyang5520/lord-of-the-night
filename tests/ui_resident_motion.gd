extends SceneTree
## 영지민 동작 (ResidentMotion): 장면이 사람마다 다 만들어지는지 · 발이 땅에 붙는지 · 도구는 오른손 · 완공의 기쁨 · 숨으러 달리기 · 일시정지.
## 실행: python tests/run_tests.py ui_resident_motion

var _failures: int = 0


func _initialize() -> void:
	create_timer(60.0).timeout.connect(func() -> void:
		print("FAIL 시간 초과")
		quit(2))
	_run.call_deferred()


func _check(ok: bool, text: String) -> void:
	print("  %s %s" % ["ok  " if ok else "FAIL", text])
	if not ok:
		_failures += 1


func _run() -> void:
	root.size = Vector2i(1152, 648)
	_shots()
	await _town()
	print("실패 %d" % _failures)
	quit(1 if _failures > 0 else 0)


func _bottom(shot: Dictionary) -> int:
	return (shot.at as Vector2i).y + int((shot.tex as Texture2D).get_height())


func _shots() -> void:
	print("[장면]")
	var grounded: bool = true
	var moving: bool = true
	var air: bool = true
	for file: String in PixelArt.RESIDENTS_M + PixelArt.RESIDENTS_F:
		var tex: Texture2D = PixelArt.texture("characters/residents", file)
		if not ResidentMotion.has(tex):
			_check(false, "%s: 걷기 시트 (18×29)가 있음" % file)
			continue
		for look in 3:
			var seen: Dictionary = {}
			for i in 8:
				var s: Dictionary = ResidentMotion.shot(tex, "walk", i, look)
				grounded = grounded and absi(_bottom(s) - 29) <= 1
				seen[(s.tex as Texture2D).get_image().get_data()] = true
				ResidentMotion.shot(tex, "run", i, look)
			moving = moving and seen.size() >= 6
		air = air and _bottom(ResidentMotion.shot(tex, "joy", 4)) == 23 and _bottom(ResidentMotion.shot(tex, "run", 3, 1)) < 29
		for kind: String in ["chop", "pick", "hammer"]:
			for i in int(ResidentMotion.FRAMES[kind]):
				for cross: bool in [true, false]:
					grounded = grounded and _bottom(ResidentMotion.shot(tex, kind, i, 0, cross)) >= 28
		for kind: String in ["dig", "water", "carry", "return"]:
			for i in int(ResidentMotion.FRAMES.get(kind, 8)):
				grounded = grounded and _bottom(ResidentMotion.shot(tex, kind, i)) >= 28
	_check(grounded, "영지민 열 명의 걷기 · 일하기가 모두 만들어지고 발이 땅에 있음")
	_check(moving, "걷기 8장이 앞 · 옆 · 뒤 모두 서로 다름")
	_check(air, "기뻐하기는 6도트 뜨고, 달리기엔 공중에 뜨는 장면이 있음")
	# 일감이 오른쪽이면 오른손 (화면 왼쪽)이 뒤로 젖힘. 왼쪽이면 통째로 뒤집히므로 그림에서는 오른쪽 손
	var smith: Texture2D = PixelArt.texture("characters/residents", "smith")
	_check((ResidentMotion.shot(smith, "chop", 4, 0, true).at as Vector2i).x < -12 and (ResidentMotion.shot(smith, "chop", 4, 0, false).at as Vector2i).x > -8, "도끼는 어느 쪽을 봐도 캐릭터의 오른손")
	for kind: String in ["chop", "pick", "hammer", "hoe"]:
		var plan: Array = WorkMotion.NEW_SWING[kind]
		_check(is_equal_approx(float(WorkMotion.PERIOD[kind]), int(ResidentMotion.FRAMES[plan[0]]) * ResidentMotion.FRAME), "%s 한 번 = 장면 수 × 0.08초" % kind)
	_check(WorkMotion.POSE_ARMS.size() == 5 and WorkMotion.CROSS_ARMS.size() == 5, "대련이 쓰는 여섯 자세표는 그대로")


func _town() -> void:
	print("[영지]")
	var gs: Node = root.get_node("GameState")
	gs.start_test_run("res://data/run/test_mid_day9.json")
	gs.run.opening.skip()
	gs.run.dawn_pending = false
	change_scene_to_file(gs.TERRITORY_SCENE)
	for i in 10:
		await process_frame
	var scene: TerritoryScene = current_scene
	var people: PeopleLayer = scene.people
	scene.set_process(false)
	people.set_process(false)
	var t: TerritoryLogic = scene.terr
	var p: Dictionary = t.book.people[0]
	var tex: Texture2D = PixelArt.servant(p.id, String(p.get("gender", "")))
	var move: Dictionary = {"moving": true, "look": PixelArt.Look.SIDE}
	var row: Dictionary = {"p": p, "move": move, "dancing": false}
	people._work_time = 1.0
	var first: Dictionary = people._resident_shot(row, tex)
	_check(people._resident_shot(row, tex) == first, "시계가 멈추면 (일시정지) 그 자세 그대로")
	people._work_time += ResidentMotion.FRAME
	_check(people._resident_shot(row, tex) != first, "0.08초마다 다음 장면")
	row["run"] = true
	var index: int = (floori(people._work_time / ResidentMotion.FRAME) + int(p.id)) % 8
	_check(people._resident_shot(row, tex) == ResidentMotion.shot(tex, "run", index, PixelArt.Look.SIDE), "숨으러 갈 때는 달림")
	# 완공: 현장에 있던 건축공이 두 번 뜀
	var lg: Logistics = t.logistics
	var site: Dictionary = t.buildings.filter(func(b: Dictionary) -> bool: return not t.is_build_site(b))[0]
	var key: String = "p:%d" % int(p.id)
	people._moves[key] = {"at": Vector2(5, 5)}
	people._crews = {key: int(site.uid)}
	var stock: int = t.wood
	people._watch_crews(t, lg)
	_check(people._joys.has(key) and people._joys[key].at == Vector2(5, 5), "완공된 순간 그 현장의 건축공이 그 자리에서 기뻐함")
	_check(t.wood == stock and not site.is_empty(), "로직은 그대로")
	people._work_time += PeopleLayer.JOY_TIMES * 8 * ResidentMotion.FRAME + 0.01
	people._watch_crews(t, lg)
	_check(not people._joys.has(key), "두 번 뛰면 끝")
	people._crews = {key: -5}
	people._watch_crews(t, lg)
	_check(not people._joys.has(key), "헐린 현장에서는 안 기뻐함")
