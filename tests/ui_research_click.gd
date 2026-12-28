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
	if is_instance_valid(scene._talk):
		scene._talk.get_parent().queue_free()
		scene._talk = null
	scene._report_box.visible = false
	var t: TerritoryLogic = scene._t
	print("[서장 끝 → 지도 위 연출 「관과 책상」]")
	for i in 40:
		if is_instance_valid(scene._map_scene):
			break
		await _frames(3)
	var cut: MapCutscene = scene._map_scene
	_check(cut != null and t.research.open, "서장이 끝나면 지하실이 열리고 연출이 시작됨")
	if cut == null:
		quit(1)
		return
	var minute: int = t.minute
	_check(scene._in_cellar and scene._cellar.visible and not scene._grid.visible and cut._actors.is_empty() and cut._props.is_empty(), "연출은 처음부터 지하실 지도 (영지 · 마차 없음)")
	_check(bool((scene._cellar.actors.get("sebas", {}) as Dictionary).get("carry", false)) and not scene._cellar.show_desk, "첫 장면: 계단의 세바스가 관을 메고 있음 · 연구대 자리는 빔")
	var start: Vector2 = (scene._cellar.actors.get("sebas", {}) as Dictionary).get("cell", Vector2.ZERO)
	await _frames(20)
	var now: Vector2 = (scene._cellar.actors.get("sebas", {}) as Dictionary).get("cell", Vector2.ZERO)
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
	_check(drawn and faces == ["sebas:sebas:L", "sebas:sebas_sigh:L", "mirabel:flustered:R", "sebas:sebas_smile:L", "mirabel:pout:R"],
			"「관과 책상」 초상: 세바스 왼쪽 (혼잣말 한숨 · 제재소 미소) · 「…내 관을」 당황 오른쪽 · 끝 줄 뾰로통 (%s)" % [faces])
	var tex0: Texture2D = Portraits.texture("sebas")
	_check(tex0 != null and tex0.get_image().get_pixel(2, 2).a < 0.1, "초상 흰 바탕은 투명")
	_check(Portraits.face_of("mirabel", "") == "troubled", "미라벨 표정이 없으면 「troubled」")
	_check(Portraits.face_of("sebas", "smile") == "sebas_smile" and Portraits.face_of("sebas", "cough") == "sebas_stern" and Portraits.face_of("sebas", "") == "sebas", "세바스 표정 · 별칭 · 기본")
	_check(Portraits.face_of("mirabel", "fang") == "smug" and Portraits.texture("laugh") != null and Portraits.texture("sebas_worried") != null, "미라벨 별칭 · 새 표정 그림 있음")
	for i in 200:
		if not cut._say.is_empty():
			break
		await _frames(3)
	_check(String(cut._say.get("face", "")) == "sebas" and Portraits.on_left(String(cut._say.get("who", ""))), "첫 대사 「병약한 소녀 집에…」 중엔 왼쪽 세바스 초상")
	await _key(KEY_ESCAPE)
	await _frames(5)
	_check(not is_instance_valid(scene._map_scene) and scene._in_cellar and scene._cellar.show_desk and scene._cellar_exit.visible, "Esc → 끝 상태로 바로: 지하실 지도 · 연구대 · [영지로]")
	_check(scene._prompt.text == "영주 집: 지하실이 열렸습니다" and t.research.visited, "알림 줄 「영주 집: 지하실이 열렸습니다」 + 세바스 말풍선")
	_check(scene._cellar.badge_text("desk") == "연구 · 쉼", "연구대 배지 「연구 · 쉼」")
	print("[연구 창]")
	var cellar: CellarView = scene._cellar
	await _click(cellar.cell_to_screen(Vector2(6.5, 4.0)))
	await _frames(3)
	var win: ResearchWindow = scene._research_screen
	_check(win != null and scene._windows_up(), "연구대 클릭 → 연구 창 (시계 멈춤)")
	if win == null:
		quit(1)
		return
	var letters: Array = win._node_parts.keys().filter(func(id: String) -> bool: return win._node_parts[id][2] is Label)
	_check(win._node_parts.size() > 24 and letters.is_empty(), "글자 한 자로 나오는 연구 칸 없음 (C-286) %s" % [letters])
	_check(win.selected == "woodwork" and win.start_button != null and not win.start_button.disabled, "처음엔 「연구 가능」 첫 칸 (목공) · 버튼 초록")
	await _press(win.node_buttons["kiln"])
	await _frames(2)
	_check(win.selected == "kiln" and win.start_button.disabled, "가마 (앞 칸 안 끝남) → 버튼 회색")
	await _press(win.start_button)
	_check(t.research.current == "", "회색 버튼은 눌러도 아무 일 없음")
	_check(not _all_text(win).contains("서쪽") and not _all_text(win).contains("한 번에"), "방향 · 규칙 글 없음")
	# 대장간 연구 셋 (C-280): 담금질은 풀무 다음 칸의 아랫줄, 나머지는 그 줄 오른쪽 (C-331)
	for id: String in ["temper", "steel_forge", "rune_etch"]:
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
	_check(under.position.x > over.position.x and under.position.y > over.position.y, "담금질은 풀무 다음 칸의 아랫줄")
	for a: String in win.node_buttons:
		for b: String in win.node_buttons:
			if a < b and (win.node_buttons[a] as Control).get_rect().intersects((win.node_buttons[b] as Control).get_rect()):
				_check(false, "연구 칸이 겹침: %s · %s" % [a, b])
	await _snap("research")
	# 칸 상태 다섯 (C-307): 가능 · 재료 부족 (그림 + 모자란 수) · 잠김 (🔒 + 까닭) · 연구 중 (막대) · 완료
	var wood_had: int = t.amount_of("wood")
	t.logistics.stock_of["wood"] = 3
	win.rebuild()
	await _frames(2)
	var part: Array = win._node_parts["woodwork"]
	_check(win.look_of("woodwork") == "short" and (part[3] as TextureRect).visible and (part[3] as TextureRect).texture != null and (part[1] as Label).text == "3/10 부족", "재료 부족: 그림 + 모자란 수 (%s)" % (part[1] as Label).text)
	await _snap("research_short")
	t.logistics.stock_of["wood"] = wood_had
	win.rebuild()
	await _frames(2)
	_check(win.look_of("woodwork") == "available" and not (part[3] as TextureRect).visible and (part[1] as Label).text.begins_with("가능 · "), "가능: 걸리는 시간 (%s)" % (part[1] as Label).text)
	var kiln_sub: String = (win._node_parts["kiln"][1] as Label).text
	_check(win.look_of("kiln") == "locked" and kiln_sub == "🔒 앞 연구", "잠김: 까닭 (%s)" % kiln_sub)
	var looks: Array = ResearchWindow.LOOKS.values().map(func(v: Array) -> String: return String(v[0]))
	_check(looks.all(func(word: String) -> bool: return _all_text(win).contains(word)), "맨 위 범례 다섯 (%s)" % [looks])
	await _material_map(scene, win)
	win = scene._research_screen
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
	_check(not is_instance_valid(scene._research_screen) and scene._in_cellar, "Esc → 연구 창 닫힘 · 지하실 지도 그대로")
	_check(cellar.badge_text("desk").begins_with("연구 · 목공"), "배지 「연구 · 목공 6h」 (%s)" % cellar.badge_text("desk"))
	print("[무너진 벽]")
	await _click(cellar.cell_to_screen(Vector2(10.5, 4.5)))
	await _frames(2)
	_check(is_instance_valid(scene._wall_box) and _all_text(scene._wall_box).contains("영지 2단계"), "무너진 벽 → 「영지 2단계부터 연구 「지하실 증축」으로 치워요」 (C-331)")
	t.stage = 2
	await _click(cellar.cell_to_screen(Vector2(10.5, 4.5)))
	await _frames(2)
	_check(_all_text(scene._wall_box).contains("지하실 증축") and not _all_text(scene._wall_box).contains("단계"), "2단계 → 연구대에서 「지하실 증축」을 연구하라는 줄")
	var had: String = t.research.current
	t.research.current = ""
	scene.open_research()
	await _frames(4)
	var win2: Control = scene._research_screen
	var node2: Control = win2.node_buttons["cellar_expand"]
	_check(win2.selected == "cellar_expand" and (win2.find_child("TreeScroll", true, false) as Control).get_global_rect().encloses(node2.get_global_rect()), "승급 뒤 연구 창: 「지하실 증축」이 골라진 채 보임")
	await _snap("research_expand")
	await _key(KEY_ESCAPE)
	await _frames(3)
	t.research.current = had
	t.research.expand()
	await _frames(2)
	_check(t.research.level == 2 and cellar.spot_at(Vector2i(10, 4)) == "", "증축 끝 → 벽이 사라짐")
	print("[뱀파이어 시설 (C-201)]")
	_check(cellar.spot_at(Vector2i(5, 7)) == "" and cellar.spot_at(Vector2i(8, 7)) == "" and cellar.spot_at(Vector2i(13, 3)) == "", "연구 전엔 시설 자리가 빈 바닥")
	for id: String in ["blood_jar", "blood_altar", "ash_furnace"]:
		t.research.done[id] = true
	await _click(cellar.cell_to_screen(Vector2(6.0, 8.0)))
	await _frames(2)
	_check(is_instance_valid(scene._wall_box) and _all_text(scene._wall_box).contains("피 상한 +50") and scene._wall_box.find_child("AltarAwaken", true, false) == null, "피 항아리 → 작은 창 (효과 · 다음 연구)")
	await _click(cellar.cell_to_screen(Vector2(14.0, 4.0)))
	await _frames(2)
	_check(_all_text(scene._wall_box).contains("소각로"), "소각로 → 작은 창")
	t.blood = 60
	await _click(cellar.cell_to_screen(Vector2(9.0, 8.0)))
	await _frames(2)
	var altar: Button = scene._wall_box.find_child("AltarAwaken", true, false)
	_check(altar != null and not altar.disabled and Rect2(Vector2.ZERO, Vector2(1152, 648)).encloses((scene._wall_box as Control).get_global_rect()), "피의 제단 → [각성한다] · 창이 화면 안")
	await _press(altar)
	await _frames(3)
	altar = scene._wall_box.find_child("AltarAwaken", true, false)
	_check(run.awakening == 1 and t.blood == 0 and altar != null and altar.disabled and _all_text(scene._wall_box).contains("붉은 제단"), "[각성한다] → 각성 1 · 피 −60 · 다음은 붉은 제단 연구 뒤")
	await _press(scene._wall_box.find_child("FacilityClose", true, false))
	await _frames(2)
	print("[영지로]")
	await _click(cellar.cell_to_screen(Vector2(2.0, 2.0)))
	await _frames(3)
	_check(not scene._in_cellar and scene._grid.visible, "계단 클릭 → 영지 지도")
	scene._select_castle()
	await _frames(2)
	_check(_find(scene._side, "CellarButton") != null and _all_text(scene._side).contains("목공 · 남은"), "영주 집 창 [지하실] 상자 「목공 · 남은 …」 (C-243: 툴팁 대신)")
	print("결과: %s (실패 %d)" % ["통과" if _failures == 0 else "실패", _failures])
	quit(1 if _failures > 0 else 0)


## C-318: 빨간 밤 재료 → 얻는 칸 지도 → Esc → 연구 창이 그대로 · 영지 재료는 설명 한 줄
func _material_map(scene: Control, win: ResearchWindow) -> void:
	print("[빨간 재료 → 밤 지도 (C-318)]")
	var t: TerritoryLogic = scene._t
	var center: Callable = func(c: Control) -> Vector2: return c.global_position + c.size / 2.0
	await _click(center.call(win.node_buttons["millstone"]))
	await _frames(2)
	var sinew: Control = _find(win, "MatMap_beast_sinew")
	_check(win.selected == "millstone" and sinew != null and (sinew as LinkButton).text == "🗺 짐승 힘줄 (서) %d / 5" % t.amount_of("beast_sinew"), "맷돌: 빨간 「짐승 힘줄」이 버튼")
	if sinew == null:
		return
	await _snap("research_material")
	var minute: float = scene._minute
	await _click(center.call(sinew))
	await _frames(3)
	var map: Control = scene._day_map
	_check(is_instance_valid(map) and not map._marks.is_empty(), "누르면 지도 · 얻는 칸 고리")
	if not is_instance_valid(map):
		return
	await _snap("material_map")
	_check((_find(map, "MaterialLine") as Label).text == "짐승 힘줄 %d / 5 · %d개 모자람" % [t.amount_of("beast_sinew"), 5 - t.amount_of("beast_sinew")], "위 줄: %s" % (_find(map, "MaterialLine") as Label).text)
	_check((_find(map, "LegendText") as Label).text.ends_with("서쪽에서 싸워 이기면 나옵니다"), "아래 둘째 줄")
	var at: String = map._marks.keys()[0]
	_check(Array(map._hover_lines(at)).any(func(l: String) -> bool: return l.begins_with("짐승 힘줄: ")), "마우스 상자: %s" % [map._hover_lines(at)])
	for i in 4:
		map._set_zoom(i)
		await _frames(2)
		await _snap("material_zoom_%d" % i)
	_check(scene._minute == minute, "보는 동안 시계 멈춤")
	await _key(KEY_ESCAPE)
	await _frames(3)
	_check(not is_instance_valid(scene._day_map) and is_instance_valid(scene._research_screen) and win.selected == "millstone", "Esc → 지도만 닫히고 연구 창은 맷돌 그대로")
	sinew = _find(win, "MatMap_beast_sinew")
	await _click(center.call(sinew))
	await _frames(3)
	await _key(KEY_M)
	await _frames(3)
	_check(not is_instance_valid(scene._day_map) and is_instance_valid(scene._research_screen), "M → 지도만 닫힘")
	# 보이는 칸에 없는 재료: 화살표
	win.selected = "horses"
	win.rebuild()
	await _frames(2)
	var fang: Control = _find(win, "MatMap_moon_fang")
	_check(fang != null, "말 다루기: 달의 송곳니도 버튼")
	await _click(center.call(fang))
	await _frames(3)
	map = scene._day_map
	_check(is_instance_valid(map) and map._marks.is_empty() and map._arrow_at != "" and (_find(map, "LegendText") as Label).text.ends_with("아직 밝힌 칸에는 없습니다. 서쪽 길을 더 밝혀 보세요."), "달의 송곳니: 고리 대신 화살표 (%s)" % [map._arrow_at if is_instance_valid(map) else "-"])
	await _snap("material_arrow")
	await _key(KEY_ESCAPE)
	await _frames(3)
	# 영지 재료: 지도는 안 열리고 설명 한 줄
	var kept: int = t.wood
	t.wood = 0
	win.selected = "woodwork"
	win.rebuild()
	await _frames(2)
	var wood: Control = _find(win, "MatHint_wood")
	_check(wood != null and wood.tooltip_text == "벌목장에서", "목공: 모자란 나무에 설명")
	await _click(center.call(wood))
	await _frames(2)
	_check(not is_instance_valid(scene._day_map) and (wood as LinkButton).text.ends_with("벌목장에서"), "누르면 설명 한 줄 · 지도는 안 열림")
	await _snap("material_hint")
	t.wood = kept
	# 끝난 연구의 재료 줄은 흐린 글자
	t.research.done["millstone"] = true
	win.selected = "millstone"
	win.rebuild()
	await _frames(2)
	_check(_find(win, "MatMap_beast_sinew") == null and _all_text(win).contains("짐승 힘줄 (서)"), "끝난 연구: 재료 줄은 글자만")
	t.research.done.erase("millstone")
	win._map_ok = false
	win.rebuild()
	await _frames(2)
	_check(_find(win, "MatMap_beast_sinew") == null, "첫 밤 전이면 버튼 없이 빨간 글자")
	win._map_ok = true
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
