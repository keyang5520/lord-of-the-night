extends SceneTree
## 세바스의 안내 고리 (C-027 5장): 새 게임 → 「예」 → 꼭 따라가기 9단계를 고리 자리 클릭으로 끝까지 → 가벼운 안내 · ✕ 끄기.
## 실행: Godot_v4.7.2-stable_win64_console.exe --headless --path . --script res://tests/ui_guide_click.gd
## 주의: user://save.json을 새로 만든다 (새 게임).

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


func _key(code: Key) -> void:
	for pressed in [true, false]:
		var e := InputEventKey.new()
		e.keycode = code
		e.physical_keycode = code
		e.pressed = pressed
		root.push_input(e)
		await process_frame


func _find_button(parent: Node, prefix: String) -> Button:
	for child in parent.get_children():
		if child is Button and not child.is_queued_for_deletion() and (child as Button).text.begins_with(prefix):
			return child
		var found: Button = _find_button(child, prefix)
		if found != null:
			return found
	return null


## 지금 짓기 도구로 놓을 수 있는 빈 칸 (영주 집 둘레부터 바깥으로)
func _free_cell(scene: Node) -> Vector2i:
	var t: TerritoryLogic = scene._t
	var c: Vector2i = t.map.castle_rect().position
	for r in range(3, 14):
		for dy in range(-r, r + 1):
			for dx in range(-r, r + 1):
				var cell := c + Vector2i(dx, dy)
				if t.place_block_reason(scene._build_id, cell) == "":
					return cell
	return Vector2i(-1, -1)


func _click_cell(scene: Node, cell: Vector2i) -> void:
	var grid: Control = scene._grid
	await _click(grid.global_position + grid.cell_to_screen(Vector2(cell) + Vector2(0.5, 0.5)))


func _run() -> void:
	root.size = Vector2i(1152, 648)
	var gs: Node = root.get_node("GameState")
	OpeningCutscene.skip_next = true  # 컷씬은 ui_territory_click에서 봄
	gs.start_new_run()
	change_scene_to_file(gs.run_scene())
	for i in 10:
		await process_frame
	var scene: Control = current_scene
	var t: TerritoryLogic = scene._t
	var guide: TerritoryGuide = scene._guide
	t.rules.suspicious_chance = 0.0
	print("[새 게임 → 안내 받기]")
	var yes: Button = _find_button(scene._report_box, "예 — 안내")
	_check(yes != null and not t.guide_on, "오프닝: 「세바스의 안내를 받으시겠습니까?」")
	await _click(yes.global_position + yes.size / 2.0)
	for i in 3:
		await process_frame
	_check(t.guide_on and guide.step.get("id", "") == "h_job" and guide.target.size != Vector2.ZERO, "예 → 면접 카드의 「일」 칸에 고리 (%s)" % guide.step.get("id", ""))
	_check(guide._shades[0].visible, "꼭 따라가기: 화면이 어두워지고 고리 자리만 뚫림")
	var minute: float = scene._minute
	await process_frame
	_check(scene._minute == minute and guide.holds_clock(), "꼭 따라가기 동안 시계 멈춤")
	# 꼭 따라가기를 고리 자리 클릭으로 끝까지 (공사 · 식당 짓기는 시간을 흘림)
	var seen: Array[String] = []
	for i in 120:
		await process_frame
		var id: String = String(guide.step.get("id", ""))
		if guide.is_done("h_owner"):
			break
		if not seen.has(id):
			seen.append(id)
		match id:
			"h_job":
				var row: Control = guide.find_target("GateJobs")
				var b: Button = row.get_child(1)  # 「일:」 다음 첫 일 버튼
				await _click(b.global_position + b.size / 2.0)
			"h_home":
				var homes: OptionButton = guide.find_target("GateHome")
				await _click(homes.global_position + homes.size / 2.0)
				homes.get_popup().hide()
			"h_decide":
				var accept: Button = guide.find_target("GateAccept")
				await _click(accept.global_position + accept.size / 2.0)
			"h_choice":
				if guide.target.size == Vector2.ZERO:  # 남은 지원자 → 나머지 돌려보내고 영지로
					var rest: Button = _find_button(scene._report_box, "나머지 돌려보내기")
					if rest == null:
						rest = _find_button(scene._report_box, "영지로")
					if rest != null:
						await _click(rest.global_position + rest.size / 2.0)
				else:
					await _click(guide.target.get_center())
			"h_place", "h_canteen", "h_house":
				if scene._mode == scene.Mode.BUILD:
					await _click_cell(scene, _free_cell(scene))
					await _key(KEY_ESCAPE)
				elif guide.target.size != Vector2.ZERO:
					await _click(guide.target.get_center())
			"h_site", "h_owner":
				var later: Button = _find_button(scene._report_box, "나중에") if scene._report_box.visible else null
				if later != null:  # 1일 10:00 「지붕」 창이 칸을 가리면 먼저 닫음
					await _click(later.global_position + later.size / 2.0)
				elif guide.holds_clock() and guide.target.size != Vector2.ZERO:
					await _click(guide.target.get_center())
				else:
					scene._minute += 20.0
					scene._run_hours()
					scene._refresh()
	_check(guide.is_done("h_owner") and t.has_owner(guide._canteen()) and scene._events.any(func(l: String) -> bool: return l.contains("맡기겠습니다")),
		"9단계 끝: 식당에 요리사 → 「이제부터는 맡기겠습니다」 (지나간 단계 %s)" % [seen])
	_check(["h_job", "h_home", "h_decide", "h_choice", "h_house", "h_canteen", "h_owner"].all(func(s: String) -> bool: return seen.has(s)), "면접 · 첫 결정 · 집 · 식당 · 주인 단계를 차례로")
	_check(not guide.holds_clock(), "꼭 따라가기가 끝나면 시계가 흐름")
	# 가벼운 안내: 나무가 바닥이면 건설 탭 → 벌목, 어둡게 안 함 · ✕ → 안내 끄기
	print("[가벼운 안내 · 끄기]")
	scene._speed_used = true  # 09:00 2배속 안내는 이미 지난 걸로 (위에서부터 하나만 뜸)
	t.wood = 0
	t.clear_orders.clear()
	for i in 3:
		await process_frame
	_check(guide.step.get("id", "") == "s_fell" and not guide._shades[0].visible and guide.target.size != Vector2.ZERO, "나무 바닥 → 「벌목」 쪽 고리 (어둡게 안 함, %s)" % guide.step.get("id", ""))
	var close: Control = guide.find_target("GuideClose")
	await _click(close.global_position + close.size / 2.0)
	await process_frame
	_check(not t.guide_on and not guide._say.visible, "✕ → 안내 끔")
	var copy := TerritoryLogic.from_dict(t.map, t.rules, JSON.parse_string(JSON.stringify(t.to_dict())))
	_check(not copy.guide_on and copy.guide_done.has("h_owner"), "저장: 안내 켜짐 · 끝낸 단계")
	gs.delete_save()
	print("\n결과: %s (실패 %d)" % ["통과" if _failures == 0 else "실패", _failures])
	quit(1 if _failures > 0 else 0)
