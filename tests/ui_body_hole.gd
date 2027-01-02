extends SceneTree
## 건물 뒤에 선 사람 둘레만 앞 그림이 뚫림 (BodyHole): 열리고 닫히는 데 0.25초 · 줄 · 표. 창으로 켜면 진짜 픽셀도 봄 (화면 없이는 건너뜀).
## 실행: python tests/run_tests.py ui_body_hole / 픽셀까지: Godot --path . --script res://tests/ui_body_hole.gd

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
	await process_frame
	await _pixels()
	await _opening()
	print("실패 %d" % _failures)
	quit(1 if _failures > 0 else 0)


## 지도에서 열리고 닫히기
func _opening() -> void:
	print("[열리고 닫히기]")
	var gs: Node = root.get_node("GameState")
	gs.start_test_run("res://data/run/test_mid_day9.json")
	gs.run.opening.skip()
	gs.run.dawn_pending = false
	change_scene_to_file(gs.TERRITORY_SCENE)
	for i in 10:
		await process_frame
	var scene: Control = current_scene
	var people: PeopleLayer = scene.people
	var mat: ShaderMaterial = scene.grid_view.material
	_check(mat != null and mat.shader == BodyHole.SHADER, "영지 지도에 구멍 셰이더가 걸림")
	people.set_process(false)  # 지도가 스스로 다시 그리지 않게
	await process_frame
	people._holes.clear()
	var foot: Vector2 = scene.grid_view.origin + Vector2(100, 100)
	var step: Callable = func(behind: bool, row: float) -> Dictionary:
		people._hole("t", behind, foot, row)
		people._show_holes()
		return people.holes_shown[0] if not people.holes_shown.is_empty() else {}
	step.call(false, 5.0)
	_check(people.holes_shown.is_empty(), "안 가려진 사람은 구멍이 없음")
	await create_timer(0.1).timeout
	var mid: Dictionary = step.call(true, 6.0)
	_check(not mid.is_empty() and float(mid.open) > 0.05 and float(mid.open) < 0.95, "건물 뒤로 들어가면 스르르 열림 (%s)" % mid.get("open"))
	await create_timer(0.3).timeout
	_check(float(step.call(true, 6.0).get("open", 0.0)) == 1.0, "0.25초가 지나면 다 열림")
	await create_timer(0.1).timeout
	var out: Dictionary = step.call(false, 9.0)
	_check(float(out.get("open", 1.0)) < 1.0 and float(out.get("row", 0.0)) == 6.0, "앞줄로 나오면 가려졌던 줄에서 닫힘")
	await create_timer(0.3).timeout
	step.call(false, 9.0)
	_check(people.holes_shown.is_empty(), "다 닫히면 사라짐")
	step.call(true, 6.0)
	await create_timer(0.3).timeout
	people._show_holes()
	await create_timer(0.3).timeout
	people._show_holes()
	_check(not people._holes.has("t"), "집에 들어가 안 그려진 사람 것은 닫히고 잊음")


## 셰이더가 진짜로 뚫나: 초록 땅 위 빨간 건물 (40 × 60 도트, 2배), 사람 둘
func _pixels() -> void:
	print("[뚫린 모양]")
	_check(BodyHole.row_code(5.0) < BodyHole.row_code(7.0) and BodyHole.row_code(-3.0) > 0.0, "줄이 아래일수록 큰 수 · 지도 위쪽 밖도 됨")
	if DisplayServer.get_name() == "headless":
		print("  (화면이 없어 픽셀은 건너뜀)")
		return
	var art := Image.create(60, 60, false, Image.FORMAT_RGBA8)
	art.fill(Color.RED)
	var tex: ImageTexture = ImageTexture.create_from_image(art)
	var board := Control.new()
	board.material = BodyHole.material()
	board.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	board.size = Vector2(200, 200)
	board.draw.connect(func() -> void:
		board.draw_rect(Rect2(0, 0, 200, 200), Color.GREEN)
		BodyHole.paint(board, tex, Rect2(20, 20, 120, 120), Color.WHITE, 10.0))
	root.add_child(board)
	var mat: ShaderMaterial = board.material
	var holes: Array[Dictionary] = [{"foot": Vector2(60, 104), "row": 8.0, "open": 1.0}]  # 가운데 = 도트 (20, 30)
	BodyHole.show(mat, holes, 2.0)
	var got: Image = await _shot()
	var same: bool = true
	var k2 := Vector2i.ZERO
	for y in 60:
		for x in 60:
			var q: Vector2 = (Vector2(x, y) - Vector2(20, 30)).abs() - Vector2(11, 15) + Vector2(9, 9)
			var d: float = Vector2(maxf(q.x, 0), maxf(q.y, 0)).length() + minf(maxf(q.x, q.y), 0) - 9.0
			var cut: bool = d <= 0.0 or (d <= 3.0 and (x + y) % 2 == 0)
			if cut != (got.get_pixel(21 + x * 2, 21 + y * 2).g > 0.5):
				same = false
				k2 = Vector2i(x, y)
	_check(same, "시안의 셈과 도트마다 같음 (다른 곳 %s)" % k2)
	_check(got.get_pixel(5, 5).g > 0.5, "땅은 그대로")
	holes.append({"foot": Vector2(90, 104), "row": 8.0, "open": 1.0})
	BodyHole.show(mat, holes, 2.0)
	got = await _shot()
	var clean: bool = true
	for x in range(20, 36):
		clean = clean and got.get_pixel(21 + x * 2, 81).g > 0.5
	_check(clean, "둘이 붙으면 사이에 무늬 없이 하나로 이어짐")
	holes = [{"foot": Vector2(60, 104), "row": 10.0, "open": 1.0}]
	BodyHole.show(mat, holes, 2.0)
	got = await _shot()
	_check(got.get_pixel(61, 81).r > 0.5 and got.get_pixel(61, 81).g < 0.5, "사람보다 뒷줄 건물은 안 뚫림")
	board.queue_free()


func _shot() -> Image:
	await process_frame
	await RenderingServer.frame_post_draw
	return root.get_texture().get_image()
