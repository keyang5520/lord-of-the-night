extends SceneTree
## 영지 지도 그리기 시간: ① 로직만 (칸 400개 ground + 짓기 미리 보기) ② 실제 화면 한 장 (네모 칸 3/4 시점, 처음 맞춤 · 3배 확대)
## 실행: Godot_v4.7.2-stable_win64_console.exe --headless --path . --script res://tests/bench_territory_draw.gd
## (headless는 그리기 명령만 돌고 GPU는 안 씀 → ②는 _draw 계산 시간에 가까움)


func _init() -> void:
	_run.call_deferred()


func _run() -> void:
	var m: TerritoryMapData = load("res://data/territory/home_basin.tres")
	var t := TerritoryLogic.new(m, load("res://data/territory/rules.tres"))
	t.gold = 999
	t.wood = 999
	t.workers()
	t.place("house", Vector2i(12, 7))
	t.place("tax_office", Vector2i(13, 10))
	var start: int = Time.get_ticks_usec()
	for i in 20:
		for y in 20:
			for x in 20:
				t.ground(Vector2i(x, y))
		t.place_block_reason("canteen", Vector2i(5, 5))
	print("지도 로직 1번: %.1f ms" % ((Time.get_ticks_usec() - start) / 20.0 / 1000.0))
	start = Time.get_ticks_usec()
	for i in 5:
		TerritoryLogic.buildable_list(3)
	print("건물 바 1번 만들기: %.1f ms" % ((Time.get_ticks_usec() - start) / 5.0 / 1000.0))
	# ② 실제 영지 화면
	root.size = Vector2i(1152, 648)
	var gs: Node = root.get_node("GameState")
	gs.start_new_run()
	change_scene_to_file(gs.run_scene())
	for i in 10:
		await process_frame
	var scene: Control = current_scene
	scene._report_box.visible = false
	var grid: Control = scene._grid
	for zoom: float in [grid.cell_size(), 48.0]:
		grid.set_zoom(zoom, grid.size / 2.0)
		await process_frame
		start = Time.get_ticks_usec()
		for i in 20:
			grid.queue_redraw()
			await process_frame
		print("영지 화면 한 장 (칸 %d픽셀): %.1f ms (프레임 전체)" % [zoom, (Time.get_ticks_usec() - start) / 20.0 / 1000.0])
	quit()
