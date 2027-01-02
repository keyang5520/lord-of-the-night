extends SceneTree
## 지하 연구실 (C-154): 서장 끝 → 지도 위 연출 「관과 책상」 (세바스 걷기 · 장면 바꾸기 · Esc 건너뛰기) → 지하실 지도 ·
## 연구대 → 연구 창 · 칸 고르기 · 회색 버튼 안 눌림 · 초록 누르면 시작 · 무너진 벽 치우기 · 계단으로 영지에 돌아옴. 실제 클릭 · 키 (기본 창 1152×648).
## 실행: Godot_v4.7.2-stable_win64_console.exe --headless --path . --script res://tests/ui_research_click.gd

var _failures: int = 0


func _initialize() -> void:
	ProjectSettings.set_setting("gui/timers/tooltip_delay_sec", 3600.0)
	create_timer(120.0).timeout.connect(func() -> void:
		print("FAIL 시간 초과 (120초)")
		quit(2))
	_run.call_deferred()


func _check(cond: bool, label: String) -> void:
	print("  %s %s" % ["ok  " if cond else "FAIL", label])
	if not cond:
		_failures += 1


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _click(pos: Vector2) -> void:
	var move := InputEventMouseMotion.new()
	move.position = pos
	move.global_position = pos
	root.push_input(move)
	await process_frame
	for pressed in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = pressed
		e.position = pos
		e.global_position = pos
		root.push_input(e)
		await process_frame


func _snap(id: String) -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("shot="):
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png(a.trim_prefix("shot=") + "/" + id + ".png")


func _press(button: Button) -> void:
	await _click(button.global_position + button.size / 2.0)


func _key(code: Key) -> void:
	for pressed in [true, false]:
		var e := InputEventKey.new()
		e.physical_keycode = code
		e.keycode = code
		e.pressed = pressed
		root.push_input(e)
		await process_frame


func _run() -> void:
	root.size = Vector2i(1152, 648)
	var gs: Node = root.get_node("GameState")
	OpeningCutscene.skip_next = true
	gs.start_new_run()
	var run: RunState = gs.run
	run.prologue = false
	run.territory.day = 2
	var ids: Array = OpeningQuest.steps().map(func(s: Dictionary) -> String: return String(s.id))
	run.opening.done.assign(ids)  # 서장을 다 끝낸 2일 낮 (「서장 끝」 큰 글은 이미 본 것으로)
	run.opening.end_shown = true
	change_scene_to_file(gs.TERRITORY_SCENE)
	await _frames(10)
	var scene: Control = current_scene
	if is_instance_valid(scene.talk):
		scene.talk.get_parent().queue_free()
		scene.talk = null
	scene.report_box.visible = false
	var t: TerritoryLogic = scene.terr
	print("[서장 끝 → 지도 위 연출 「관과 책상」]")
	for i in 40:
		if is_instance_valid(scene.map_scene):
			break
		await _frames(3)
	var cut: MapCutscene = scene.map_scene
	_check(cut != null and t.research.open, "서장이 끝나면 지하실이 열리고 연출이 시작됨")
	if cut == null:
		quit(1)
		return
	var minute: int = t.minute
	_check(scene.in_cellar and scene.cellar.visible and not scene.grid_view.visible and cut._actors.is_empty() and cut._props.is_empty(), "연출은 처음부터 지하실 지도 (영지 · 마차 없음)")
	_check(bool((scene.cellar.actors.get("sebas", {}) as Dictionary).get("carry", false)) and not scene.cellar.show_desk, "첫 장면: 계단의 세바스가 관을 메고 있음 · 연구대 자리는 빔")
	var start: Vector2 = (scene.cellar.actors.get("sebas", {}) as Dictionary).get("cell", Vector2.ZERO)
	await _frames(20)
	var now: Vector2 = (scene.cellar.actors.get("sebas", {}) as Dictionary).get("cell", Vector2.ZERO)
	_check(start != Vector2.ZERO and now != start and cut._tone.a > 0.0, "새벽 톤 · 세바스가 관을 메고 걸어감 (%s → %s)" % [start, now])
	_check(t.minute == minute, "연출 중엔 시계 멈춤")
	# C-155: 대사마다 일러스트 초상 (세바스 왼쪽 · 미라벨 오른쪽 · 표정)
	var faces: Array[String] = []
	var drawn: bool = true
	for s: Dictionary in cut.data.steps:
		if String(s.get("do", "")) != "say":
			continue
		var face: String = Portraits.face_of(String(s.who), String(s.get("portrait", "")))
		faces.append("%s:%s:%s" % [s.who, face, "L" if Portraits.on_left(String(s.who)) else "R"])
		var tex: Texture2D = Portraits.texture(face)
		drawn = drawn and tex != null and tex.get_width() > 0
	_check(drawn and faces.slice(0, 5) == ["sebas:sebas:L", "sebas:sebas_sigh:L", "mirabel:flustered:R", "sebas:sebas_smile:L", "mirabel:pout:R"] and faces[-1] == "sebas:sebas_stern:L",
			"「관과 책상」 초상: 세바스 왼쪽 (혼잣말 한숨 · 제재소 미소) · 「…내 관을」 당황 오른쪽 · 끝 줄 굳은 얼굴 (%s)" % [faces])
	var tex0: Texture2D = Portraits.texture("sebas")
	_check(tex0 != null and tex0.get_image().get_pixel(2, 2).a < 0.1, "초상 흰 바탕은 투명")
	_check(Portraits.face_of("mirabel", "") == "troubled", "미라벨 표정이 없으면 「troubled」")
	_check(Portraits.face_of("sebas", "smile") == "sebas_smile" and Portraits.face_of("sebas", "cough") == "sebas_stern" and Portraits.face_of("sebas", "") == "sebas", "세바스 표정 · 별칭 · 기본")
	_check(Portraits.face_of("mirabel", "fang") == "fang" and Portraits.texture("laugh") != null and Portraits.texture("sebas_worried") != null, "미라벨 송곳니 · 새 표정 그림 있음")
	for i in 200:
		if not cut._say.is_empty():
			break
		await _frames(3)
	_check(String(cut._say.get("face", "")) == "sebas" and Portraits.on_left(String(cut._say.get("who", ""))), "첫 대사 「병약한 소녀 집에…」 중엔 왼쪽 세바스 초상")
	await _key(KEY_ESCAPE)
	await _frames(5)
	_check(not is_instance_valid(scene.map_scene) and scene.in_cellar and scene.cellar.show_desk and scene._cellar_exit.visible, "Esc → 끝 상태로 바로: 지하실 지도 · 연구대 · [영지로]")
	_check(scene.prompt.text == "영주 집: 지하실이 열렸습니다" and t.research.visited, "알림 줄 「영주 집: 지하실이 열렸습니다」 + 세바스 말풍선")
	_check(scene.cellar.badge_text("desk") == "연구 · 쉼", "연구대 배지 「연구 · 쉼」")
	print("[연구 창]")
	var cellar: CellarView = scene.cellar
	await _click(cellar.cell_to_screen(Vector2(6.5, 4.0)))
	await _frames(3)
	var win: ResearchWindow = scene.research_screen
	_check(win != null and scene.windows_up(), "연구대 클릭 → 연구 창 (시계 멈춤)")
	if win == null:
		quit(1)
		return
	_check(win.selected == "farming" and win.node_buttons.size() <= 6 and win.node_buttons.keys().all(func(id: String) -> bool: return win.state_of(id) != "locked"), "첫 연구 전: 할 수 있는 것만 · 농사부터 %s" % [win.node_buttons.keys()])
	await _snap("research_first")
	win.close()
	await _frames(3)
	t.research.done["farming"] = true
	t.gain("wood", 10)  # 「목공」 값
	await _click(cellar.cell_to_screen(Vector2(6.5, 4.0)))
	await _frames(3)
	win = scene.research_screen
	var letters: Array = win._node_parts.keys().filter(func(id: String) -> bool: return win._node_parts[id][2] is Label)
	_check(win._node_parts.size() > 24 and letters == ["bell_keeper"], "글자 한 자로 나오는 연구 칸은 그림이 아직 없는 종지기뿐 %s" % [letters])
	_check(win.selected == "woodwork" and win.start_button != null and not win.start_button.disabled, "처음엔 「연구 가능」 첫 칸 (목공) · 버튼 초록")
	await _press(win.node_buttons["kiln"])
	await _frames(2)
	_check(win.selected == "kiln" and win.start_button.disabled, "벽돌 굽기 (앞 칸 안 끝남) → 버튼 회색")
	await _press(win.start_button)
	_check(t.research.current == "", "회색 버튼은 눌러도 아무 일 없음")
	_check(not _all_text(win).contains("서쪽") and not _all_text(win).contains("한 번에"), "방향 · 규칙 글 없음")
	# 대장간 연구 (강철 무기 만들기 · 속성 새김은 2막): 장비 강화는 대장간 불 피우기 바로 오른쪽
	for id: String in ["temper"]:
		var node: Button = win.node_buttons[id]
		var box: Node = node.get_parent()
		while box != null and not box is ScrollContainer:
			box = box.get_parent()
		if box != null:
			(box as ScrollContainer).ensure_control_visible(node)
			await _frames(2)
		await _press(node)
		await _frames(2)
		_check(win.selected == id and win.start_button.disabled and _all_text(win).contains(ResearchLogic.opens_text(id)), "%s: 누르면 여는 것 「%s」" % [ResearchLogic.data(id).display_name, ResearchLogic.opens_text(id)])
	var over: Control = win.node_buttons["bellows"]
	var under: Control = win.node_buttons["temper"]
	_check(is_equal_approx(over.position.y, under.position.y) and under.position.x > over.position.x and over.position.y > (win.node_buttons["store_mid"] as Control).position.y, "대장간 불 피우기 → 장비 강화는 「재료 · 쇠」 넷째 줄")
	_check(not win.node_buttons.has("ledger") and not win.node_buttons.has("checkup") and ResearchLogic.order().filter(t.research.shown).size() == 54 and win.node_buttons.size() == 54 and not win.node_buttons.has("guestroom"), "연구 54칸 · 「셈」 「사혈 요령」 「객실」 없음")
	for a: String in win.node_buttons:
		for b: String in win.node_buttons:
			if a < b and (win.node_buttons[a] as Control).get_rect().intersects((win.node_buttons[b] as Control).get_rect()):
				_check(false, "연구 칸이 겹침: %s · %s" % [a, b])
	await _snap("research")
	for step: int in ResearchWindow.GATES:
		_check(win._gate_text(int(ResearchWindow.GATES[step])) == ResearchLogic.rank_text(int(ResearchWindow.GATES[step])), "칸막이 「%s」" % win._gate_text(int(ResearchWindow.GATES[step])))
	for id: String in ["fishing", "bell_keeper", "mana"]:
		(win.find_child("TreeScroll", true, false) as ScrollContainer).ensure_control_visible(win.node_buttons[id])
		await _frames(2)
		await _press(win.node_buttons[id])
		await _frames(2)
		var late: bool = id != "fishing"
		_check(win.selected == id and win.start_button.disabled and (win._node_parts[id][1] as Label).text == {"fishing": "🔒 1승급 뒤", "bell_keeper": "🔒 2승급 뒤", "mana": "🔒 3승급 뒤"}[id] and _all_text(win._detail).contains("재료") != late, "%s: 잠긴 까닭 · 2승급부터는 비용 없음 (%s)" % [id, (win._node_parts[id][1] as Label).text])
	await _snap("research_right")
	(win.find_child("TreeScroll", true, false) as ScrollContainer).ensure_control_visible(win.node_buttons["woodwork"])
	await _frames(2)
	# 칸 상태 다섯 (C-307): 가능 · 재료 부족 (그림 + 모자란 수) · 잠김 (🔒 + 까닭) · 연구 중 (막대) · 완료
	var wood_had: int = t.amount_of("wood")
	t.logistics.stock_of["wood"] = 3
	win.rebuild()
	await _frames(2)
	var part: Array = win._node_parts["woodwork"]
	_check(win.look_of("woodwork") == "short" and (part[3] as TextureRect).visible and (part[3] as TextureRect).texture != null and (part[1] as Label).text.ends_with("3/10"), "재료 부족: 그림 + 모자란 수 (%s)" % (part[1] as Label).text)
	await _snap("research_short")
	t.logistics.stock_of["wood"] = wood_had
	win.rebuild()
	await _frames(2)
	_check(win.look_of("woodwork") == "available" and not (part[3] as TextureRect).visible and (part[1] as Label).text == "지금 가능 · 4시간", "가능: 걸리는 시간 (%s)" % (part[1] as Label).text)
	var kiln_sub: String = (win._node_parts["kiln"][1] as Label).text
	_check(win.look_of("kiln") == "locked" and kiln_sub == "🔒 앞 연구", "잠김: 까닭 (%s)" % kiln_sub)
	var looks: Array = ResearchWindow.LOOKS.values().map(func(v: Array) -> String: return String(v[0]))
	_check(looks.all(func(word: String) -> bool: return _all_text(win).contains(word)), "맨 위 범례 다섯 (%s)" % [looks])
	await _material_map(scene, win)
	win = scene.research_screen
	win.selected = "woodwork"
	win.node_buttons["woodwork"].pressed.emit()
	await _frames(2)
	await _press(win.node_buttons["woodwork"])
	await _frames(2)
	var wood: int = t.amount_of("wood")
	await _press(win.start_button)
	await _frames(2)
	_check(t.research.current == "woodwork" and t.amount_of("wood") == wood - 10, "초록 「연구하기」 → 시작 · 나무 −10 (확인 창 없음)")
	_check(win.find_child("ResearchNow", true, false) != null, "맨 위에 「지금 연구」 상자")
	part = win._node_parts["woodwork"]
	_check(win.look_of("woodwork") == "current" and (part[4] as ProgressBar).visible and (part[1] as Label).text.ends_with("시간 남음"), "연구 중: 칸 안 막대 + 남은 시간 (%s)" % (part[1] as Label).text)
	var bench: ResearchLogic = t.research
	bench.done["smelting"] = true
	win.rebuild()
	await _frames(2)
	await _snap("research_now")
	bench.done.erase("smelting")
	win.rebuild()
	await _key(KEY_ESCAPE)
	await _frames(3)
	_check(not is_instance_valid(scene.research_screen) and scene.in_cellar, "Esc → 연구 창 닫힘 · 지하실 지도 그대로")
	_check(cellar.badge_text("desk").begins_with("연구 · 목공"), "배지 「연구 · 목공 6h」 (%s)" % cellar.badge_text("desk"))
	print("[무너진 벽]")
	await _click(cellar.cell_to_screen(Vector2(10.5, 4.5)))
	await _frames(2)
	_check(is_instance_valid(scene.wall_box) and _all_text(scene.wall_box).contains("1승급 연구를 할 자리"), "무너진 벽 → 드는 재료 · 생기는 것 (%s)" % _all_text(scene.wall_box))
	t.rules.cellar_storage = t.rules.cellar_storage.duplicate()
	t.rules.cellar_storage["wood"] = 99  # 「넘친 물건」이 끼어들지 않게
	t.rules.cellar_storage["stone"] = 99
	t.logistics.stock_of["wood"] = 30
	t.logistics.stock_of["stone"] = 44
	TownWindows.show_wall_box(scene)
	await _frames(3)
	_check((scene.wall_box.find_child("WallClear", true, false) as Button).disabled, "돌 44개 → [치우기] 회색")
	await _snap("wall")
	t.logistics.stock_of["stone"] = 45
	t.stage = 2
	TownWindows.show_wall_box(scene)
	await _frames(3)
	await _press(scene.wall_box.find_child("WallClear", true, false))
	await _frames(2)
	_check(t.research.level == 2 and cellar.spot_at(Vector2i(10, 4)) == "" and t.amount_of("wood") == 0 and t.amount_of("stone") == 0, "[치우기] → 나무 30 · 돌 45를 내고 벽이 사라짐")
	print("[뱀파이어 시설 (C-201)]")
	_check(cellar.spot_at(Vector2i(5, 7)) == "" and cellar.spot_at(Vector2i(8, 7)) == "" and cellar.spot_at(Vector2i(13, 3)) == "", "연구 전엔 시설 자리가 빈 바닥")
	for id: String in ["blood_jar", "blood_altar", "ash_furnace"]:
		t.research.done[id] = true
	await _click(cellar.cell_to_screen(Vector2(6.0, 8.0)))
	await _frames(2)
	_check(is_instance_valid(scene.wall_box) and _all_text(scene.wall_box).contains("피 상한 +50") and scene.wall_box.find_child("AltarAwaken", true, false) == null, "피 항아리 → 작은 창 (효과 · 다음 연구)")
	await _click(cellar.cell_to_screen(Vector2(14.0, 4.0)))
	await _frames(2)
	_check(_all_text(scene.wall_box).contains("소각로"), "소각로 → 작은 창")
	t.blood = run.awaken_cost()
	await _click(cellar.cell_to_screen(Vector2(9.0, 8.0)))
	await _frames(2)
	var altar: Button = scene.wall_box.find_child("AltarAwaken", true, false)
	_check(altar != null and not altar.disabled and Rect2(Vector2.ZERO, Vector2(1152, 648)).encloses((scene.wall_box as Control).get_global_rect()), "피의 제단 → [각성한다] · 창이 화면 안")
	await _press(altar)
	await _frames(3)
	altar = scene.wall_box.find_child("AltarAwaken", true, false)
	_check(run.awakening == 1 and t.blood == 0 and altar != null and altar.disabled and _all_text(scene.wall_box).contains("붉은 제단"), "[각성한다] → 각성 1 · 피를 냄 · 다음은 붉은 제단 연구 뒤")
	await _press(scene.wall_box.find_child("FacilityClose", true, false))
	await _frames(2)
	print("[영지로]")
	await _click(cellar.cell_to_screen(Vector2(2.0, 2.0)))
	await _frames(3)
	_check(not scene.in_cellar and scene.grid_view.visible, "계단 클릭 → 영지 지도")
	scene.select_castle()
	await _frames(2)
	_check(_find(scene.side_box, "CellarButton") != null and _all_text(scene.side_box).contains("시간 남음") and _all_text(scene.side_box).contains("목공"), "영주 집 창 [지하실] 상자 「목공 · n시간 남음」 (C-243: 툴팁 대신)")
	print("결과: %s (실패 %d)" % ["통과" if _failures == 0 else "실패", _failures])
	quit(1 if _failures > 0 else 0)


## 빨간 재료 → 공급처 창 → [밤 지도에서 보기] → Esc → 연구 창이 그대로 (C-318)
func _material_map(scene: Control, win: ResearchWindow) -> void:
	print("[빨간 재료 → 공급처 → 밤 지도]")
	var t: TerritoryLogic = scene.terr
	var center: Callable = func(c: Control) -> Vector2: return c.global_position + c.size / 2.0
	(win.find_child("TreeScroll", true, false) as ScrollContainer).ensure_control_visible(win.node_buttons["millstone"])
	await _frames(2)
	await _click(center.call(win.node_buttons["millstone"]))
	await _frames(2)
	var sinew: Control = _find(win, "Mat_beast_sinew")
	_check(win.selected == "millstone" and sinew != null and sinew is Button and _all_text(sinew).contains("짐승 힘줄\n%d / 4" % t.amount_of("beast_sinew")), "맷돌: 빨간 「짐승 힘줄」 칸이 단추 (%s · %s)" % [win.selected, _all_text(sinew).replace("\n", "|") if sinew != null else "없음"])
	if sinew == null:
		return
	await _snap("research_material")
	var minute: float = scene.minute
	await _click(center.call(sinew))
	await _frames(3)
	_check(ConfirmBox.is_open() and _all_text(ConfirmBox.current).contains("서쪽 길에서 싸워 이기면") and ConfirmBox.current.yes_button != null, "누르면 공급처 창 (%s)" % (_all_text(ConfirmBox.current) if ConfirmBox.is_open() else "없음"))
	await _snap("research_sources")
	await _click(center.call(ConfirmBox.current.yes_button))
	await _frames(3)
	var map: Control = scene.day_map
	_check(is_instance_valid(map) and not map._marks.is_empty(), "[밤 지도에서 보기] → 얻는 칸 고리")
	if not is_instance_valid(map):
		return
	await _snap("material_map")
	_check((_find(map, "MaterialLine") as Label).text == "짐승 힘줄 %d / 4 · %d개 모자람" % [t.amount_of("beast_sinew"), 4 - t.amount_of("beast_sinew")], "위 줄: %s" % (_find(map, "MaterialLine") as Label).text)
	_check((_find(map, "LegendText") as Label).text.contains("서쪽 길에서 싸워 이기면"), "아래 둘째 줄")
	var at: String = map._marks.keys()[0]
	_check(Array(map._hover_lines(at)).any(func(l: String) -> bool: return l.begins_with("짐승 힘줄: ")), "마우스 상자: %s" % [map._hover_lines(at)])
	for i in 4:
		map._set_zoom(i)
		await _frames(2)
		await _snap("material_zoom_%d" % i)
	_check(scene.minute == minute, "보는 동안 시계 멈춤")
	await _key(KEY_ESCAPE)
	await _frames(3)
	_check(not is_instance_valid(scene.day_map) and is_instance_valid(scene.research_screen) and win.selected == "millstone", "Esc → 지도만 닫히고 연구 창은 맷돌 그대로")
	# 보이는 칸에 없는 재료: 화살표
	TownWindows.open_material_map(scene, "moon_fang", 2)
	await _frames(3)
	map = scene.day_map
	_check(is_instance_valid(map) and map._marks.is_empty() and map._arrow_at != "" and (_find(map, "LegendText") as Label).text.contains("아직 밝힌 칸에는 없습니다. 서쪽 길을 더 밝혀 보세요."), "달의 송곳니: 고리 대신 화살표 (%s)" % [map._arrow_at if is_instance_valid(map) else "-"])
	await _snap("material_arrow")
	await _key(KEY_M)
	await _frames(3)
	_check(not is_instance_valid(scene.day_map) and is_instance_valid(scene.research_screen), "M → 지도만 닫힘")
	# 영지 재료: 짓는 건물과 다른 길까지
	var kept: int = t.wood
	t.wood = 0
	win.selected = "woodwork"
	win.rebuild()
	await _frames(2)
	await _click(center.call(_find(win, "Mat_wood")))
	await _frames(2)
	_check(ConfirmBox.is_open() and _all_text(ConfirmBox.current).contains("벌목장") and ConfirmBox.current.yes_button == null, "목공: 모자란 나무 → 벌목장 (지도 단추 없음)")
	await _snap("material_hint")
	await _key(KEY_ESCAPE)
	await _frames(2)
	_check(not ConfirmBox.is_open() and is_instance_valid(scene.research_screen), "Esc → 공급처 창만 닫힘")
	t.wood = kept
	# 끝난 연구의 재료 줄은 흐린 글자
	t.research.done["millstone"] = true
	win.selected = "millstone"
	win.rebuild()
	await _frames(2)
	_check(_find(win, "Mat_beast_sinew") == null and _all_text(win).contains("이미 냈습니다"), "끝난 연구: 재료 칸은 안 눌림 · 「이미 냈습니다」")
	t.research.done.erase("millstone")
	win.rebuild()


func _find(parent: Node, node_name: String) -> Node:
	return parent.find_child(node_name, true, false)


func _all_text(node: Node) -> String:
	var parts: PackedStringArray = []
	if node is Label:
		parts.append((node as Label).text)
	elif node is Button:
		parts.append((node as Button).text)
	for c in node.get_children():
		parts.append(_all_text(c))
	return "\n".join(parts)
