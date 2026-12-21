extends SceneTree
## 영지민 움직임 확인용 스크린샷 (창 모드로 실행): 테스트 영지 6일 → 사람 많은 곳 확대 → 몇 장 찍음
var out: String = OS.get_cmdline_user_args()[0] if not OS.get_cmdline_user_args().is_empty() else "user://"

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	root.size = Vector2i(1152, 648)
	var gs: Node = root.get_node("GameState")
	var list: Array[Dictionary] = TestPreset.list()
	gs.start_test_run(list[0].path)
	change_scene_to_file(gs.TERRITORY_SCENE)
	for i in 20:
		await process_frame
	var scene: Control = current_scene
	for n in ["_report_box", "_cutscene"]:
		var c: Variant = scene.get(n)
		if c is CanvasItem and is_instance_valid(c):
			c.visible = false
	var grid: Control = scene._grid
	for i in 5:  # 대화 · 안내가 뜨면 「나중에」로 닫음
		if is_instance_valid(scene._talk):
			scene._talk.chosen.emit("ShopLater")
		await process_frame
	for k in 30:  # 뜬 창(면접 · 안내 등)은 「돌려보내기 · 나중에 · 닫기」로 닫음
		if is_instance_valid(scene._talk):
			scene._talk.chosen.emit("ShopLater")
		for btn in scene.find_children("*", "BaseButton", true, false):
			if btn is Button and (btn as Control).is_visible_in_tree() and (btn as Button).text in ["돌려보내기", "나중에", "닫기", "확인", "건너뛰기"]:
				(btn as Button).pressed.emit()
				break
		await process_frame
	scene._report_box.visible = false
	var tt: TerritoryLogic = scene._t
	for b in tt.buildings:  # 빈 일 칸마다 사람을 앉힘 (화면 확인용)
		for i in 6:
			if not tt.book.seat_best(b):
				break
	tt.logistics.dirty = true
	scene._refresh()
	scene._set_speed(3)
	await create_timer(10.0).timeout
	scene._set_speed(1)  # 낮 시계가 돌아 사람들이 일터로
	# 영지민이 가장 많이 모인 칸
	var t: TerritoryLogic = scene._t
	var best := Vector2.ZERO
	var best_n: int = -1
	var spots: Array[Vector2] = []
	for p in t.book.people:
		var a: Dictionary = t.logistics.agents.get("p:%d" % p.id, {})
		if not a.is_empty():
			spots.append(t.logistics.draw_pos(a, 0.0))
	for s in spots:
		var n: int = spots.filter(func(o: Vector2) -> bool: return o.distance_to(s) < 4.0).size()
		if n > best_n:
			best_n = n
			best = s
	print("사람 %d명 · 모인 곳 %s (%d명)" % [spots.size(), best, best_n])
	grid.set_zoom(96.0, grid.cell_to_screen(best))
	grid.focus_cell(best)
	for i in 8:
		await create_timer(0.13).timeout
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("%s/shot_%d.png" % [out, i])
	print("찍음")
	if OS.get_cmdline_user_args().has("stay"):  # 창을 열어 둠 (닫으면 끝)
		return
	quit(0)
