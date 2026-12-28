extends SceneTree
## 영지 지도 그리기 시간: ① 로직만 (옛 20×20 칸 400개 ground + 짓기 미리 보기) ② 실제 화면 한 장 (256 지도, 확대 5단계 · C-010) ③ 256 길찾기
## 실행: Godot_v4.7.2-stable_win64_console.exe --headless --path . --script res://tests/bench_territory_draw.gd
## (headless는 그리기 명령만 돌고 GPU는 안 씀 → ②는 _draw 계산 시간에 가까움)


func _init() -> void:
	RunState.default_story = false  # 옛 이야기의 규칙을 검사함 (새 이야기로 옮기면 이 줄을 지움)
	_run.call_deferred()


func _run() -> void:
	var m: TerritoryMapData = load("res://data/territory/home_basin.tres")
	var t := TerritoryLogic.new(m, load("res://data/territory/rules.tres"))
	t.gold = 999
	t.wood = 999
	t.builders()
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
	# 256 지도 길찾기 (C-010): 전체 다시 만들기 · 성 → 먼 곳 길 하나
	var lt: TerritoryLogic = scene._t
	start = Time.get_ticks_usec()
	lt.logistics.dirty = true
	lt.logistics.walkable(Vector2i(128, 128))
	print("길찾기 격자 256×256 다시 만들기: %.1f ms" % ((Time.get_ticks_usec() - start) / 1000.0))
	var walker: Dictionary = {"cell": lt.logistics.door(Logistics.CASTLE), "path": [], "step": 0.0, "step_cost": 0.0, "carry_n": 0}
	start = Time.get_ticks_usec()
	var ok: bool = lt.logistics._go(walker, lt.logistics.nearest_walkable(Vector2i(31, 101)))
	print("성 → 서쪽 철광맥 길 (%s, %d칸): %.1f ms" % ["ok" if ok else "못 감", walker.path.size(), (Time.get_ticks_usec() - start) / 1000.0])
	start = Time.get_ticks_usec()
	lt.ground_rebuild = true
	grid.overview()
	print("지도 한 장 그림 통째로: %.1f ms" % ((Time.get_ticks_usec() - start) / 1000.0))
	start = Time.get_ticks_usec()
	lt.depleted["130,120"] = 99  # 캐서 빈 땅 → 그 칸만
	lt.mark_ground(Vector2i(130, 120))
	grid.overview()
	print("지도 한 장 그림 한 칸 고치기: %.2f ms" % ((Time.get_ticks_usec() - start) / 1000.0))
	for zoom: float in [4.0, 8.0, 16.0, 32.0, 48.0]:
		grid.set_zoom(zoom, grid.size / 2.0)
		await process_frame
		start = Time.get_ticks_usec()
		for i in 20:
			grid.queue_redraw()
			await process_frame
		print("영지 화면 한 장 (칸 %d픽셀): %.1f ms (프레임 전체)" % [zoom, (Time.get_ticks_usec() - start) / 20.0 / 1000.0])
	quit()
