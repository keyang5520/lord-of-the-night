extends SceneTree
## 낮 영지의 생김새: 모양대로 두르는 테두리 (ShapeRing) · 철거 표시가 네모가 아닌지 · 건물 창의 그림 머리.
## 실행: python tests/run_tests.py ui_day_look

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
	_rings()
	_ground()
	_art()
	await _town()
	print("실패 %d" % _failures)
	quit(1 if _failures > 0 else 0)


func _rings() -> void:
	print("[테두리]")
	var tree: Texture2D = PixelArt.td_object("tree")
	var ring: Texture2D = ShapeRing.of(tree)
	_check(ring.get_size() == tree.get_size() + Vector2(4, 4) and ShapeRing.of(tree) == ring, "그림보다 사방 2도트 크고, 한 번만 만듦")
	var src: Image = tree.get_image()
	var out: Image = ring.get_image()
	var hollow: bool = true
	var around: bool = false
	for y in src.get_height():
		for x in src.get_width():
			if src.get_pixel(x, y).a > 0.9:
				hollow = hollow and out.get_pixel(x + 2, y + 2).a == 0.0
				around = around or out.get_pixel(x, y + 2).a > 0.0
	_check(hollow and around and out.get_pixel(0, 0).a == 0.0, "속은 비고 윤곽에만 있음 (네모가 아님)")
	for file: String in ["axe", "pick", "hammer"]:
		_check(PixelArt.td("marks", file) != null, "팻말 그림 %s" % file)


func _ground() -> void:
	print("[땅]")
	var grass: Image = TownGround.grass().get_image()
	_check(grass.get_size() == Vector2i(768, 768) and TownGround.grass_at(Vector2i(-1, 48)) == Rect2i(752, 0, 16, 16), "풀밭은 48칸마다 되풀이")
	var all := func(_dir: Vector2i) -> bool: return true
	var none := func(_dir: Vector2i) -> bool: return false
	var full: Image = TownGround.dirt_image(Vector2i(5, 5), all)
	var lone: Image = TownGround.dirt_image(Vector2i(5, 5), none)
	_check(full.get_used_rect().size == Vector2i(16, 16) and full.get_pixel(0, 0).a == 1.0, "둘레가 다 흙길이면 칸이 꽉 참")
	_check(lone.get_pixel(0, 0).a == 0.0 and lone.get_pixel(15, 15).a == 0.0 and lone.get_pixel(8, 8).a == 1.0, "혼자인 흙길은 모서리에 풀이 파고듦")
	var left := func(dir: Vector2i) -> bool: return dir == Vector2i.LEFT
	_check(TownGround.dirt(Vector2i(1, 1), left) == TownGround.dirt(Vector2i(5, 1), left) and TownGround.dirt(Vector2i(1, 1), left) != TownGround.dirt(Vector2i(1, 1), none), "이웃이 바뀌면 그림도 바뀌고, 같으면 다시 씀")


func _art() -> void:
	print("[건물 그림]")
	var roofs: Array = [0, 1, 2, 3].map(func(uid: int) -> String: return PixelArt.art_id({"id": "house", "uid": uid}))
	_check(roofs == ["house", "house_b", "house_c", "house"] and PixelArt.art_id({"id": "smithy", "uid": 1}) == "smithy", "오두막 지붕색은 uid로 정해짐")
	for id: String in PixelArt.HOUSE_ROOFS:
		_check(PixelArt.has_level_art(id, 2) and PixelArt.has_level_art(id, 3) and NightLights.light_of(PixelArt.td_level(id, 3)) != null, "%s 2 · 3단계 그림과 밤 불빛" % id)
	var signs: GDScript = load("res://tools/building_art/signs.gd")
	var places: Dictionary = signs.get_script_constant_map()["PLACES"]
	var bad: Array[String] = []
	var odd: Array[String] = []
	for name: String in places:
		var tex: Texture2D = PixelArt.td_building(name)
		if tex == null or name == "school":
			continue
		var at: Array = places[name]
		var spot := Rect2i(int(at[0]) - 12, int(at[1]), 24, 24)
		var img: Image = tex.get_image()
		if not Rect2i(Vector2i.ZERO, img.get_size()).encloses(spot) or not img.get_pixel(spot.position.x + 4, spot.position.y + 3).is_equal_approx(Color("fff6e0")):
			bad.append(name)
		var light: Texture2D = NightLights.light_of(tex)
		if light != null and light.get_size() != tex.get_size():
			odd.append(name)
	_check(places.size() > 78 and bad.is_empty(), "일터 · 가게 모든 단계에 명패 (없는 것 %s)" % [bad])
	_check(odd.is_empty(), "밤 불빛 그림은 건물 그림과 같은 크기 (%s)" % [odd])
	var loose: Array[String] = []
	for id: String in ["hovel", "house", "house_b", "house_c", "dormitory"]:
		for level in [1, 2, 3]:
			for mood: String in ["love", "fear"]:
				var home: Texture2D = PixelArt.td_level(id, level)
				var over: Texture2D = PixelArt.td("mood", "%s_%s" % [home.resource_path.get_file().get_basename(), mood])
				if over == null or over.get_size() != home.get_size():
					loose.append("%s %d %s" % [id, level, mood])
	_check(loose.is_empty(), "집 장식 (덧창 · 마늘)이 새 집 그림과 같은 크기 (%s)" % [loose])
	var kinds: Dictionary = {}
	for i in 40:
		kinds[LandArt.tree_name(Vector2i(i * 2, i % 7 * 2))] = true
	_check(kinds.size() == 4, "나무 네 가지가 섞임")


func _item(grid: GridView, t: TerritoryLogic, kind: String, at: Vector2i) -> Color:
	return grid.ring_color(t, {"kind": kind, "pos": Vector2(at), "size": Vector2(2, 2)})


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
	scene.report_box.visible = false
	scene.day_speed = 0
	scene.set_process(false)
	var t: TerritoryLogic = scene.terr
	var grid: GridView = scene.grid_view
	for job: Dictionary in t.clear_jobs.duplicate():
		t.clear_jobs.erase(job)
	var spots: Array[Vector2i] = []
	for y in range(0, t.map.size().y - 1, 2):
		for x in range(0, t.map.size().x - 1, 2):
			if t.ground(Vector2i(x, y)) == "F" and ClearWork.ruin_at(t, Vector2i(x, y)).is_empty():
				spots.append(Vector2i(x, y))
	var a: Vector2i = spots[0]
	var far: Vector2i = spots[-1]
	_check(_item(grid, t, "object", a) == ShapeRing.NONE, "평소엔 테두리 없음")
	scene.tool_mode = TerritoryScene.Mode.DEMOLISH
	scene.hover_cell = a + Vector2i(1, 1)
	grid.pick_hover = Vector2i(-1, -1)
	_check(_item(grid, t, "object", a) == ShapeRing.AIMED and _item(grid, t, "object", far) == ShapeRing.NONE, "철거로 가리킨 나무만 크림 테두리")
	scene.box_from = a
	scene.hover_cell = a + Vector2i(3, 3)
	_check(grid.clear_box_on() and not grid.clear_box_cancels() and _item(grid, t, "object", a) == ShapeRing.AIMED, "끌어서 들어온 나무도 크림 테두리")
	scene.box_from = Vector2i(-1, -1)
	ClearWork.mark_clear(t, a)
	scene.tool_mode = TerritoryScene.Mode.SELECT
	scene.hover_cell = Vector2i(-1, -1)
	_check(_item(grid, t, "object", a) == ShapeRing.MARKED, "치울 곳으로 표시하면 노란 테두리")
	var b: Dictionary = t.buildings[0]
	scene.selected_uid = int(b.uid)
	_check(grid.ring_color(t, {"kind": "building", "b": b}) == ShapeRing.PICKED, "고른 건물은 노란 테두리")
	scene.refresh()
	await process_frame
	var head: BuildingBanner = scene.side_box.find_child("BuildingHead", true, false)
	_check(head != null and head.art() != null and head.size.y >= BuildingBanner.HEIGHT, "건물 창 맨 위는 그림 머리")
	var sign_r: Rect2 = (head.find_child("BuildingTop", true, false) as Control).get_global_rect()
	var close_r: Rect2 = (head.find_child("BuildingClose", true, false) as Control).get_global_rect()
	_check(head.get_global_rect().encloses(sign_r) and head.get_global_rect().encloses(close_r) and not sign_r.intersects(close_r), "간판과 ✕가 머리 안에서 안 겹침")
	scene.close_selection()
	scene.select_castle()
	scene.set_process(true)
	await create_timer(0.5).timeout
	head = scene.side_box.find_child("BuildingHead", true, false)
	_check(head != null and head.size.y >= BuildingBanner.TALL, "영주 집은 더 큰 그림 머리")
	_check(CozyTheme.window(8.0).content_margin_left >= CozyTheme.FRAME, "창 안쪽 여백이 액자보다 넓음")
