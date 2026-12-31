extends SceneTree
## 세바스 안내 (C-027 · C-061): 새 게임 → 「안내 받기」 → 1일 꼭 따라가기 7단계 (단계마다 대화창) → 처음 하는 일 안내 · 줄 서기 · 고리 · 「안내 그만 보기」
## 실행: Godot_v4.7.2-stable_win64_console.exe --headless --path . --script res://tests/ui_guide_click.gd
## 주의: user://save.json을 새로 만든다 (새 게임).

var _failures: int = 0


func _initialize() -> void:
	ProjectSettings.set_setting("gui/timers/tooltip_delay_sec", 3600.0)
	create_timer(200.0, true, false, true).timeout.connect(func() -> void:
		print("FAIL 시간 초과 (200초)")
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
	var t: TerritoryLogic = scene.terr
	var c: Vector2i = t.map.castle_rect().position
	for r in range(3, 14):
		for dy in range(-r, r + 1):
			for dx in range(-r, r + 1):
				var cell := c + Vector2i(dx, dy)
				var px: Vector2 = scene.grid_view.global_position + scene.grid_view.cell_to_screen(Vector2(cell) + Vector2(0.5, 0.5))
				if t.place_block_reason(scene.building_now, cell) == "" and Rect2(200, 120, 700, 330).has_point(px) and _margin_ok(t, scene.building_now, cell):  # 화면 안쪽 (UI 밑 말고, C-073 3배)
					return cell
	return Vector2i(-1, -1)


## 둘레 한 칸에 다른 건물이 없음 (C-153: 공사 중인 현장 옆에 바로 붙여 지어 문이 막히지 않게)
func _margin_ok(t: TerritoryLogic, id: String, cell: Vector2i) -> bool:
	var size: Vector2i = TerritoryLogic.building_data(id).size
	for y in range(-1, size.y + 1):
		for x in range(-1, size.x + 1):
			if not t.building_at(cell + Vector2i(x, y)).is_empty():
				return false
	return true


func _click_cell(scene: Node, cell: Vector2i) -> void:
	var grid: Control = scene.grid_view
	await _click(grid.global_position + grid.cell_to_screen(Vector2(cell) + Vector2(0.5, 0.5)))

## 도로를 깔 수 있는 가로 4칸의 첫 칸 (화면 안쪽, C-131)
func _road_row(scene: Node) -> Vector2i:
	var t: TerritoryLogic = scene.terr
	var c: Vector2i = t.map.castle_rect().position
	for r in range(3, 14):
		for dy in range(-r, r + 1):
			for dx in range(-r, r + 1):
				var cell := c + Vector2i(dx, dy)
				var ok: bool = true
				for k in 4:
					var px: Vector2 = scene.grid_view.global_position + scene.grid_view.cell_to_screen(Vector2(cell + Vector2i(k, 0)) + Vector2(0.5, 0.5))
					ok = ok and ClearWork.can_road(t, cell + Vector2i(k, 0)) and Rect2(200, 120, 700, 330).has_point(px)
				if ok:
					return cell
	return Vector2i(-1, -1)


## 도로 도구로 칸 a에서 눌러 b에서 뗌 (C-040 직선)
func _drag_cells(scene: Node, a: Vector2i, b: Vector2i) -> void:
	var grid: Control = scene.grid_view
	var pa: Vector2 = grid.global_position + grid.cell_to_screen(Vector2(a) + Vector2(0.5, 0.5))
	var pb: Vector2 = grid.global_position + grid.cell_to_screen(Vector2(b) + Vector2(0.5, 0.5))
	for ev: Array in [["move", pa], ["down", pa], ["move", pb], ["up", pb]]:
		var pos: Vector2 = ev[1]
		var e: InputEventMouse
		if ev[0] == "move":
			var m := InputEventMouseMotion.new()
			m.button_mask = MOUSE_BUTTON_MASK_LEFT if pos == pb else 0
			e = m
		else:
			var c := InputEventMouseButton.new()
			c.button_index = MOUSE_BUTTON_LEFT
			c.pressed = ev[0] == "down"
			e = c
		e.position = pos
		e.global_position = pos
		root.push_input(e)
		await process_frame


func _right_click_cell(scene: Node, cell: Vector2i) -> void:
	var grid: Control = scene.grid_view
	var pos: Vector2 = grid.global_position + grid.cell_to_screen(Vector2(cell) + Vector2(0.5, 0.5))
	var move := InputEventMouseMotion.new()
	move.position = pos
	move.global_position = pos
	root.push_input(move)
	await process_frame
	for pressed in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_RIGHT
		e.pressed = pressed
		e.position = pos
		e.global_position = pos
		root.push_input(e)
		await process_frame


## 처음 안내 대화창이 떠 있으면 클릭으로 끝까지 넘김 (몇 개가 줄 서 있어도). 넘긴 개수
func _close_dialogs(gs: Node) -> int:
	var n: int = 0
	for i in 40:
		if not gs.guide_busy():
			break
		await _click(Vector2(576, 560))
		await process_frame
		if not gs.guide_busy():
			n += 1
			await process_frame
	return n


func _run() -> void:
	root.size = Vector2i(1152, 648)
	var gs: Node = root.get_node("GameState")
	OpeningCutscene.skip_next = true  # 컷씬은 ui_territory_click에서 봄
	gs.start_new_run()
	change_scene_to_file(gs.run_scene())
	for i in 10:
		await process_frame
	var scene: Control = current_scene
	var t: TerritoryLogic = scene.terr
	var guide: TerritoryGuide = scene.guide_flow
	t.rules.suspicious_chance = 0.0
	print("[새 게임 → 안내 받기]")
	scene.talk.skip_to_end()  # 세바스 대화창 마지막 말 (2026-12-09)
	await process_frame
	var yes: Button = _find_button(scene.talk, "안내 받기")
	_check(yes != null and not t.guide_on, "오프닝: 「세바스의 안내를 받으시겠습니까?」")
	scene.refresh()
	_check(not (scene.tabs._dock_buttons["demolish"] as Button).visible, "답하기 전: [철거] 안 보임")
	await _click(yes.global_position + yes.size / 2.0)
	for i in 3:
		await process_frame
	_check(t.guide_on and guide.step.get("id", "") == "h_builder" and t.roads.is_empty() and gs.guide_busy() and paused and not scene.report_box.visible,
		"예 → 면접 없이 바로 영지, 세바스 대화창 ① 토빈을 건축소에 · 길 깔기 단계 없음 (게임 멈춤, C-076 · C-150)")
	scene.refresh()
	_check(not (scene.tabs._dock_buttons["demolish"] as Button).visible, "[안내 받기]: 첫 벌목장 전엔 [철거] 안 보임")
	_check(t.gate.applicants.is_empty() and t.gate.wanderers_waiting and t.book.builders().is_empty(), "06:00 갈림길은 비어 있고 토빈은 아직 칸 밖 (C-076)")
	var who: Label = root.find_child("SebasName", true, false)
	var name0: String = who.text if who != null else ""
	for i in 6:  # 첫 말 끝까지 → 다음 말 (「[토빈] 맡겨만 주십쇼!」)
		if who != null and who.text == "토빈":
			break
		await _click(Vector2(576, 560))
		await process_frame
	var say_now: Label = root.find_child("SebasText", true, false)
	_check(name0 == "세바스" and who != null and who.text == "토빈" and say_now != null and say_now.text.begins_with("맡겨만"), "대사 앞 「[토빈] 」 → 이름 줄이 토빈 (%s → %s)" % [name0, who.text if who != null else "?"])
	await _close_dialogs(gs)
	for i in 2:
		await process_frame
	_check(not paused and guide.target.size != Vector2.ZERO and guide._shades[0].visible, "대화창을 닫으면 고리 + 어둡게 (고리 자리만 뚫림)")
	var minute: float = scene.minute
	await process_frame
	_check(scene.minute == minute and guide.holds_clock(), "꼭 따라가기 동안 시계 멈춤")
	# 꼭 따라가기 7단계를 고리 자리 클릭으로 끝까지 (공사 · 벌목장 · 식당 짓기는 시간을 흘림)
	var seen: Array[String] = []
	var said: int = 1
	var gate_clicked: bool = false
	var gate_off_screen: bool = false
	var picked_other: bool = false
	var ledger_lines: Array = []

	for i in 400:
		await process_frame
		if gs.guide_busy():  # 단계마다 세바스 대화창
			said += await _close_dialogs(gs)
			continue
		if is_instance_valid(scene.talk) and scene.talk.name == "LedgerTalk":  # C-150: 첫 면접 뒤 「장부에 오르기」 대화창
			ledger_lines = scene.talk._lines.duplicate()
			_check(not t.audit.ledger_told and scene.hud._countdown.text.find("감찰") < 0 and scene.hud._day_label.text.contains("이름 없는 마을"), "장부 대화 전: 이름 칸 「…」 · 감찰 D-n 없음 (%s / %s)" % [scene.hud._day_label.text, scene.hud._countdown.text])
			while is_instance_valid(scene.talk):
				await _click(Vector2(576, 560))
				await process_frame
			continue
		var id: String = String(guide.step.get("id", ""))
		if guide.is_done("h_owner"):
			break
		if not seen.has(id):
			seen.append(id)

		var later: Button = _find_button(scene.report_box, "나중에") if scene.report_box.visible else null
		if later == null and scene.report_box.visible:  # 10:00 늦은 지원자 면접
			later = _find_button(scene.report_box, "받기")
		if later != null:  # 1일 10:00 「지붕」 창이 칸을 가리면 먼저 닫음
			await _click(later.global_position + later.size / 2.0)
			continue
		match id:
			"h_decide":  # 1일 떠돌이: 뒤집힌 카드 → 다 뒤집으면 「함께 영지로」 (고리가 차례로 가리킴)
				await _click(guide.target.get_center())
				await create_timer(0.4).timeout  # 뒤집는 연출
			"h_builder", "h_owner":  # 건축소 · 식당 → 빈 칸 「+」 → 목록이 열리면 마지막 줄 (C-101: 고리는 줄 전체, 아무나)
				var last: Button = _last_pick_row(scene)
				if last != null:
					await _click(last.get_global_rect().get_center())
				elif guide.holds_clock() and guide.target.size != Vector2.ZERO:
					await _click(guide.target.get_center())
				else:
					_pass_time(scene)
			"h_gate":  # C-076 ④ · C-220: 종 고리 → 누르면 면접
				var view := Rect2(Vector2.ZERO, Vector2(1152, 648))
				if view.has_point(guide.target.get_center()):
					for k in 3:  # C-316: 고리 둘레 어둠이 켜지기 시작할 틈
						await process_frame
					var arrow: Rect2 = FirstGuide.arrow_rect(guide.target, TerritoryGuide.BELL_LIFT)
					_check(not guide._say.visible or not guide._say.get_global_rect().intersects(arrow), "④ 종 단계: 말풍선이 화살표와 안 겹침 (말풍선 %s · 화살표 %s)" % [guide._say.get_global_rect(), arrow])
					_check(guide._shades[0].visible or guide._dim.now > 0.0, "④ 종 단계: 화면을 안 막는 단계는 고리 둘레가 살짝 어두워짐 (%.2f)" % guide._dim.now)
					await _click(guide.target.get_center())
					gate_clicked = true
				else:
					gate_off_screen = true
					scene.on_cell_clicked(t.map.bell_rect().position, MOUSE_BUTTON_LEFT)
				await process_frame
			"h_lumber":  # 벌목장 공사 중엔 시간을 흘리고, 다 지어지면 빈 칸 「+」
				if scene.picker.visible and not picked_other:  # C-101: 목록이 열리면 고리 = 줄 전체 · 말풍선은 목록 밖 · 둘째 줄을 골라도 넘어감
					picked_other = true
					for k in 3:  # 목록이 막 열린 프레임엔 줄 자리 · 고리가 아직 안 맞춰짐
						await process_frame
					var rows: Array[Button] = []
					for row in scene.picker.find_child("PickerRows", true, false).get_children():
						if row is Button and not (row as Button).disabled:
							rows.append(row)
					var say_rect: Rect2 = guide._say.get_global_rect()
					var list_rect: Rect2 = scene.picker.get_global_rect()
					_check(rows.size() >= 2 and guide.target.encloses(rows[0].get_global_rect()) and guide.target.encloses(rows[1].get_global_rect()),
						"⑥ 목록이 열리면 고리가 고를 수 있는 줄 전체를 감쌈 (%d줄)" % rows.size())
					_check(guide._say.visible and not say_rect.intersects(list_rect) and not say_rect.intersects(guide.ring_bounds()),
						"⑥ 말풍선이 목록 · 고리와 안 겹침 (말풍선 %s · 목록 %s)" % [say_rect, list_rect])
					_check(not say_rect.intersects(scene.select_panel.get_global_rect()), "⑥ 말풍선이 건물 창과도 안 겹침 (건물 창 %s)" % scene.select_panel.get_global_rect())
					_check(guide._say_label.text.contains("누구든"), "⑥ 목록이 열린 뒤 대사: 「누구든 한 사람 골라 앉히시죠」")
					var close: Control = scene.picker.find_child("PickerClose", true, false)
					_check(close != null and guide._hole.encloses(close.get_global_rect()), "⑥ 닫기(✕) · 정렬도 어두운 판 구멍 안 (눌림)")
					if rows.size() >= 2:
						var other: String = rows[1].name
						await process_frame  # 목록이 열린 그 프레임엔 줄을 다시 만들 수 있음 (사람 손은 한 프레임보다 느림)
						await _click(rows[1].get_global_rect().get_center())
						for k in 3:
							await process_frame
						var yard: Dictionary = guide._first_of("lumber_yard")
						var sat: Array = t.book.sent_to(int(yard.uid)).map(func(q: Dictionary) -> String: return "Pick_%d" % int(q.id))
						_check(sat.has(other), "⑥ 둘째 줄 사람을 앉혀도 됨 (두 자리를 채우거나 사람이 없으면 다음 단계로, C-306) (%s)" % [sat])
					continue
				if guide.holds_clock() and guide.target.size != Vector2.ZERO:
					await _click(guide.target.get_center())
				else:
					_pass_time(scene)
			"h_place", "h_storage", "h_yard", "h_canteen":
				if id == "h_storage" and not t.can_pay(t.build_cost("storehouse")):
					t.wood += 20
				if id == "h_canteen" and not t.can_pay(t.build_cost("canteen")):
					t.wood = maxi(t.wood, int(t.build_cost("canteen").get("wood", 0)))  # 테스트: 나무 모으기를 건너뜀 (그동안 시계가 흐르는지는 아래에서) · 상한 40을 넘기면 「넘친 물건」 창이 클릭을 막음
				if scene.tool_mode == scene.Mode.BUILD:
					await _click_cell(scene, _free_cell(scene))
					await _key(KEY_ESCAPE)
				elif guide.target.size != Vector2.ZERO and (guide.holds_clock() or id == "h_place"):
					await _click(guide.target.get_center())
				else:
					_pass_time(scene)
			"h_site":
				_pass_time(scene)

	_check(picked_other, "⑥ 벌목장 칸 목록을 열어 봄 (C-101 검사를 지나감)")
	_check(guide.is_done("h_owner") and not t.book.sent_to(int(guide._canteen().uid)).is_empty() and scene.event_lines.any(func(l: String) -> bool: return l.contains("해 질 녘까지 넘깁니다")),
		"7단계 끝: 식당 요리사 칸에 미리 한 명 (C-153) → 「갈림길을 누르면 해 질 녘까지 넘깁니다」 (C-150) (지나간 단계 %s)" % [seen])
	_check(seen == ["h_builder", "h_place", "h_storage", "h_yard", "h_gate", "h_decide", "h_lumber", "h_canteen", "h_owner"],
		"토빈을 건축소에 → 움막 (놓으면 넘어감, C-153) → 창고 → 벌목장 놓기 → 갈림길 → 면접 → 벌목장 칸 → 식당 → 요리사 차례로 (C-076, %s)" % [seen])
	_check(said >= 9, "단계마다 세바스 대화창 (%d번)" % said)
	for k in 60:  # 움막 · 식당이 다 지어질 때까지 시간을 흘림 (C-153: 서장은 완공을 안 기다림)
		if t.has_owner(guide._canteen()) and t.is_home(guide._first_of("hovel")):
			break
		while gs.guide_busy():
			said += await _close_dialogs(gs)
		var later_btn: Button = _find_button(scene.report_box, "나중에") if scene.report_box.visible else null
		if later_btn == null and scene.report_box.visible:  # 10:00 늦은 지원자 면접
			later_btn = _find_button(scene.report_box, "받기")
		if later_btn != null:  # 1일 10:00 「지붕」 창
			await _click(later_btn.global_position + later_btn.size / 2.0)
			continue
		_pass_time(scene)
		await process_frame
	if scene.selection_open():
		scene.close_selection()  # 식당 창 · 칸 목록을 닫음 (식당 요리사 칸이 둘이라 목록이 남음)
	_check(t.has_owner(guide._canteen()) and scene.event_lines.any(func(l: String) -> bool: return l.contains("제 집이요?")),
		"완공되면 미리 앉힌 요리사가 일함 · 움막 완공 때 토빈 「제 집이요?」 한 줄 (C-153)")
	_check(t.audit.ledger_told and not ledger_lines.is_empty() and String(ledger_lines[-1]).contains("한스") and scene.hud._countdown.text.contains("감찰") and scene.hud._day_label.text.contains("잿불 마을"),
		"첫 면접이 닫힌 뒤 「장부에 오르기」 (끝 줄 한스) → 이름 칸 「잿불 마을」 · 감찰 D-n (%s)" % [ledger_lines.back() if not ledger_lines.is_empty() else ""])
	var tobin: Dictionary = t.book.people.filter(func(q: Dictionary) -> bool: return q.name == "토빈").front()
	_check(int(tobin.home) != 0 and t.by_uid(int(tobin.home)).id == "hovel" and scene.event_lines.any(func(l: String) -> bool: return l.contains("토빈가 새 움막") or l.contains("토빈이 새 움막")),
		"움막 완공 → 토빈이 새 움막에 들어감 (②-끝)")
	_check(t.residents == 4 and not t.gate.first_interview_pending(), "갈림길 면접으로 떠돌이 3명 → 영지민 4명")
	_check(gate_clicked or gate_off_screen, "④ 종 고리 → 종을 누르면 면접 (%s)" % ("화면 클릭" if gate_clicked else "종이 화면 밖: 칸 클릭으로"))
	_check(not guide.holds_clock(), "꼭 따라가기가 끝나면 시계가 흐름")
	await _check_say_spot(scene, guide)
	# 처음 하는 일: 꼭 따라가기 동안 줄 선 안내가 하나씩 → 닫고 나면 다시 안 뜸
	await create_timer(0.7).timeout
	for k in 6:  # 마지막 단계 대사를 닫음 (한 마디씩)
		if not gs.guide_busy():
			break
		await _click(Vector2(576, 560))
	_check(not scene.selection_open(), "1장 끝 → 건물 창을 닫음 (갈림길이 안 가리게)")
	var gate_at: Vector2 = PortalSide.portal_rect(scene).get_center()
	_check(gs.first_guide.ring_rect() == PortalSide.portal_rect(scene) and Rect2(60, 60, 760, 440).has_point(gate_at), "1장 끝 → 갈림길이 화면 안 (아래 바 위) · 고리 = 갈림길 (%s)" % gate_at)
	await create_timer(0.7).timeout
	_check(not gs.guide_busy() and gs.first_guide.ringing(), "갈림길 고리가 떠 있는 동안 다른 처음 안내가 덮지 않음")
	await _click(PortalSide.portal_rect(scene).position + Vector2(40, 16))  # 이정표 그림 위
	await process_frame
	_check(ConfirmBox.is_open(), "고리 자리를 누르면 갈림길 확인 창")
	ConfirmBox.close_any()
	guide._lead_gate = false  # 여기선 낮을 더 씀
	print("[처음 하는 일]")
	await create_timer(0.7).timeout
	await _close_dialogs(gs)
	var p: Dictionary = t.book.people[0]
	scene.report_box.visible = false  # 1일 10:00 「지붕」 · 늦은 지원자 창 (창이 떠 있으면 처음 안내를 살피지 않음)
	p.fatigue = 70
	await create_timer(0.7).timeout
	for i in 5:  # 앞에 다른 처음 안내(노는 영지민 · C-063 토빈)가 떠 있으면 하나씩 넘김
		if t.guide_done.has("first_tired") or not gs.guide_busy():
			break
		await _click(Vector2(576, 560))
		await create_timer(0.3).timeout
	_check(gs.guide_busy() and t.guide_done.has("first_tired") and paused, "영지민 피로 70 → 처음 「녹초」 안내 (게임 멈춤)")
	await _close_dialogs(gs)
	await create_timer(0.7).timeout
	_check(not gs.guide_busy(), "같은 일 두 번째는 안 뜸")
	# 한 번에 하나: 두 개가 같이 오면 줄 서기
	gs.first("first_smithy")
	gs.first("first_tax")
	await process_frame
	var text1: String = _dialog_text(gs)
	await _click(Vector2(576, 560))
	await _click(Vector2(576, 560))
	await process_frame
	var text2: String = _dialog_text(gs)
	_check(text1.contains("벼리") and text2.contains("금화"), "두 개가 같이 오면 하나씩 차례로 (%s / %s)" % [text1.left(12), text2.left(12)])
	await _close_dialogs(gs)
	# 고리: 대화창이 닫히면 그 자리에 15초
	gs.first("first_suspicion", "SuspicionChip")
	await process_frame
	await _close_dialogs(gs)
	_check(gs.first_guide.ring_rect().size != Vector2.ZERO, "닫으면 「의심」 칸에 고리")
	# 「안내 그만 보기」 = 전부 끔 · 저장
	print("[안내 그만 보기]")
	gs.first("first_promote")
	await process_frame
	var stop: Control = null
	for node in gs.first_guide.find_children("GuideStop", "Control", true, false):
		stop = node
	_check(stop != null, "대화창 오른쪽 위 「안내 그만 보기」")
	if stop != null:
		await _click(stop.global_position + stop.size / 2.0)
	await process_frame
	_check(not t.guide_on and not gs.guide_busy() and not paused, "「안내 그만 보기」 → 안내 끔 · 게임 다시 흐름")
	_check(not gs.first("first_hungry") and t.guide_done.has("first_hungry"), "끈 동안 일어난 일은 본 것으로 (켜도 안 뜸)")
	var copy := TerritoryLogic.from_dict(t.map, t.rules, JSON.parse_string(JSON.stringify(t.to_dict())))
	_check(not copy.guide_on and copy.guide_done.has("h_owner") and copy.guide_done.has("first_tired"), "저장: 안내 켜짐 · 끝낸 단계 · 본 안내")
	await _no_cutscene_during_guide(gs)
	await _guild_ring(gs)
	gs.delete_save()
	print("\n결과: %s (실패 %d)" % ["통과" if _failures == 0 else "실패", _failures])
	quit(1 if _failures > 0 else 0)


## 세바스 말풍선이 건설 바 · 카드 창 · 급한 일 · 안내 줄과 안 겹침 (고리 없음 / 아래 바 칩 고리 × 창 크기)
func _check_say_spot(scene: Node, guide: TerritoryGuide) -> void:
	var tabs: TerritoryTabs = scene.tabs
	guide.set_process(false)
	guide.step = {"id": "test"}
	guide._say_label.text = "세바스: 받든 돌려보내든 아가씨 뜻입니다."
	for size: Vector2i in [Vector2i(1152, 648), Vector2i(1024, 768), Vector2i(1920, 1080), Vector2i(1152, 648)]:
		root.size = size
		for cards in [false, true]:
			if (tabs.active == "build") != cards:
				tabs.open_chip("material")
			scene.prompt.text = "안내 줄 %s %s" % [size, cards]
			await process_frame
			await process_frame
			for ring in [false, true]:
				guide.target = guide.node_rect("BuildChip_house") if ring else Rect2()
				guide._say.visible = true
				guide._place_say()
				await process_frame
				guide._place_say()
				var say: Rect2 = guide._say.get_global_rect()
				var hit: Array = [tabs.dock_panel, tabs.build_panel, tabs.urgent, scene.prompt_panel].filter(func(c: Control) -> bool: return c.is_visible_in_tree() and c.get_global_rect().intersects(say))
				_check(guide._say.visible and scene.prompt_panel.visible and hit.is_empty() and root.get_visible_rect().encloses(say), "말풍선이 아래 바 · 알림과 안 겹침 (%s · 카드 창 %s · 고리 %s) %s" % [size, cards, ring, hit])
	tabs.toggle("")
	scene.prompt.text = ""
	guide._hide_all()
	guide.set_process(true)
	await process_frame


## 칸 「+」 목록이 열려 있으면 고를 수 있는 마지막 줄 (없으면 null)
func _last_pick_row(scene: Node) -> Button:
	if not scene.picker.visible:
		return null
	var last: Button = null
	for row in scene.picker.find_child("PickerRows", true, false).get_children():
		if row is Button and not (row as Button).disabled and not row.is_queued_for_deletion():
			last = row
	return last


func _pass_time(scene: Node) -> void:
	scene.minute += 20.0
	scene._run_hours()
	scene.refresh()


func _dialog_text(gs: Node) -> String:
	for node in gs.first_guide.find_children("SebasText", "Label", true, false):
		return (node as Label).text
	return ""


## 0.5초마다 돌던 검사가 몇 번 돌 만큼 기다림 · 그동안 지도 위 연출이 한 번이라도 떴나
func _wait_seen(scene: Node, seconds: float) -> bool:
	var seen: bool = false
	var until: int = Time.get_ticks_msec() + int(seconds * 1000.0)
	while Time.get_ticks_msec() < until:
		await process_frame
		seen = seen or is_instance_valid(scene.map_scene)
	return seen


## C-231: 2일 아침 장비 · 칙령 안내 중엔 「관과 책상」이 안 나옴 → 칙령을 끼우고 영주 메뉴를 닫으면 연출 → 농사 대사. 09:00 뒤엔 저절로
func _no_cutscene_during_guide(gs: Node) -> void:
	print("[C-231 안내 중에는 컷신이 안 나오게]")
	var scene: Control = await _day_two(gs)
	var t: TerritoryLogic = scene.terr
	var run: RunState = gs.run
	var seen: bool = false
	for i in 12:  # 장 제목 · 장비 대사
		seen = seen or await _wait_seen(scene, 0.3)
		await _close_dialogs(gs)
	var tooth: Dictionary = run.gear_rack.add_gear(OpeningQuest.FANG_TOOTH)
	_check(run.gear_rack.equip("lord", int(tooth.uid)), "송곳니 이빨을 영주에게")
	for i in 12:  # 장비 끝 → 칙령 대사 · 처음 안내 「칙령」
		seen = seen or await _wait_seen(scene, 0.3)
		await _close_dialogs(gs)
	_check(not seen and not t.research.open, "장비 → 칙령 대사가 나오는 동안 지도 위 연출이 한 번도 안 생김")
	scene.lord_menu.open("edicts")
	await process_frame
	_check(run.spoils.equip_edict(String(run.spoils.edict_set.drawer[0])), "칙령 1장 장착")
	seen = false
	for i in 6:
		seen = seen or await _wait_seen(scene, 0.3)
		await _close_dialogs(gs)
	_check(run.opening.is_done("p_edict") and not seen and scene.lord_menu.is_open(), "칙령 창을 연 채 칙령 장착 끝 → 창을 닫기 전엔 연출 없음")
	scene.lord_menu.close()
	gs.first_guide.stop_ring()  # 고리 자리를 누른 셈
	await _close_dialogs(gs)
	gs.first_guide.stop_ring()
	for i in 20:
		if is_instance_valid(scene.map_scene):
			break
		await create_timer(0.2).timeout
	var cut: Node = scene.map_scene
	_check(is_instance_valid(cut) and t.research.open, "영주 메뉴를 닫으면 「관과 책상」 시작 · 지하실 열림")
	var quiet: bool = true
	for i in 20:
		await process_frame
		quiet = quiet and not gs.guide_busy() and not gs.first_guide.ringing()
	_check(quiet and not scene.lord_menu.is_open(), "연출 중엔 대화창 · 고리 없음")
	await _key(KEY_ESCAPE)
	for i in 10:
		await process_frame
	var farm: bool = false
	for i in 20:
		if gs.guide_busy() and _dialog_text(gs).contains("농사"):
			farm = true
			break
		await create_timer(0.2).timeout
	_check(not is_instance_valid(scene.map_scene) and farm, "건너뛰면 「농사부터 연구하지요」 (%s)" % _dialog_text(gs).left(20))
	await _close_dialogs(gs)
	gs.first_guide.stop_ring()
	print("[C-231 아무것도 안 하면 09:00 뒤에]")
	scene = await _day_two(gs)
	t = scene.terr
	await _close_dialogs(gs)
	gs.first_guide.stop_ring()
	seen = await _wait_seen(scene, 1.2)
	_check(not seen and not t.research.open, "08:59까지는 연출 없음")
	t.minute = t.rules.cellar_scene_latest_minute
	for i in 30:
		scene.report_box.visible = false  # 무작위 낮 사건 창이 먼저 뜨면 연출은 (맞게) 기다림 → 닫음
		await _close_dialogs(gs)
		gs.first_guide.stop_ring()
		if is_instance_valid(scene.map_scene):
			break
		await create_timer(0.2).timeout
	_check(is_instance_valid(scene.map_scene), "09:00 뒤 화면이 비면 연출 시작")


## 2일 아침 · 안내 받기 · 1일 꼭 따라가기는 끝 · 서장은 p_spoils까지 · 서랍에 칙령 1장
func _day_two(gs: Node, until: String = "") -> Control:
	OpeningCutscene.skip_next = true
	gs.start_new_run()
	var run: RunState = gs.run
	run.prologue = false
	run.territory.day = 2
	run.territory.guide_on = true
	var ids: Array = OpeningQuest.steps().map(func(s: Dictionary) -> String: return String(s.id))
	run.opening.done.assign(ids.slice(0, ids.find("p_spoils") + 1) if until == "" else ids.slice(0, ids.find(until)))
	run.spoils.edict_set.drawer.append("busy_hands")
	change_scene_to_file(gs.TERRITORY_SCENE)
	for i in 10:
		await process_frame
	var scene: Control = current_scene
	for s: Dictionary in scene.guide_flow.table.steps:
		if not scene.terr.guide_done.has(String(s.id)):
			scene.terr.guide_done.append(String(s.id))
	scene.guide_flow._refresh()
	if is_instance_valid(scene.talk):
		scene.talk.get_parent().queue_free()
		scene.talk = null
	scene.report_box.visible = false
	await process_frame
	return scene


## C-240: 서장 「함께 나갈 자리」 고리 = 「모험」 칩 → 「길드」 카드 → 고르면 사라짐 · 고리는 대상에 딱 맞게
func _guild_ring(gs: Node) -> void:
	print("[C-240 길드 단계 고리]")
	var scene: Control = await _day_two(gs, "p_guild")
	var run: RunState = gs.run
	for e: Dictionary in gs.first_guide.table.first:  # 2일 낮이면 건설 칩 · 카드 처음 안내는 이미 봄 (처음 안내 대화창이 뜨면 고리가 꺼짐)
		gs.guide_mark(String(e.id))
	for i in 40:  # 장 제목 · 서장 대사 · 줄 선 안내를 다 넘김
		await _close_dialogs(gs)
		if is_instance_valid(scene.map_scene):
			await _key(KEY_ESCAPE)
		await create_timer(0.15).timeout
		if i > 10 and not gs.guide_busy() and not gs.first_guide.waiting() and not is_instance_valid(scene.cutscene) and not is_instance_valid(scene.map_scene):
			break
	gs.first_guide.hold = func() -> bool: return true  # 이 검사 동안 새 처음 안내는 줄에서 기다림
	gs.first_guide.stop_ring()
	if scene.tabs.active == "build":
		scene.tabs.toggle("build")
	await process_frame
	_check(String(run.opening.current(false).get("id", "")) == "p_guild", "지금 서장 단계 = 함께 나갈 자리 (%s)" % run.opening.current(false).get("id", ""))
	OpeningFlow.opening_replay(scene)
	await process_frame
	await _close_dialogs(gs)
	await process_frame
	var guide: FirstGuide = gs.first_guide
	var chip: Button = scene.tabs.chip_buttons["hunt"]
	_check(guide.ring_rect() == chip.get_global_rect() and guide.ring_rect().size.x < 120.0, "대사를 닫으면 고리 = 「모험」 칩 하나 (%s)" % guide.ring_rect())
	await _click(chip.get_global_rect().get_center())
	await process_frame
	await process_frame
	var card: Control = scene.guide_flow.find_target("BuildItem_hunters_guild")
	_check(card != null and guide.ringing() and guide.ring_rect() == card.get_global_rect(), "칩을 누르면 고리가 「길드」 카드로 옮겨 가고 아직 떠 있음")
	if card != null:
		await _click(card.get_global_rect().get_center())
	await process_frame
	_check(scene.building_now == "hunters_guild", "카드를 누름 → 짓기 도구")
	await create_timer(1.4).timeout
	_check(not guide.ringing(), "카드를 고르면 1초 남짓 뒤 고리가 사라짐")
	scene.set_mode(scene.Mode.SELECT)
	# 길드가 공사 중이면 다시 눌러도 고리 없음
	var spot := Vector2i(-1, -1)
	var castle: Vector2i = scene.terr.map.castle_rect().position
	for r in range(3, 30):
		for dy in range(-r, r + 1):
			for dx in range(-r, r + 1):
				if spot.x < 0 and scene.terr.place_block_reason("hunters_guild", castle + Vector2i(dx, dy)) == "":
					spot = castle + Vector2i(dx, dy)
	var building: bool = scene.terr.place("hunters_guild", spot)
	_check(building, "시험용 길드 공사 시작 (%s)" % scene.terr.place_block_reason("hunters_guild", spot))
	if building:
		OpeningFlow.opening_replay(scene)
		await process_frame
		await _close_dialogs(gs)
		await process_frame
		_check(guide.ring_rect().size == Vector2.ZERO, "길드가 공사 중이면 서장 줄을 다시 눌러도 고리 없음")
	# 고리 크기 · 모양
	var bar: Control = scene.guide_flow.find_target("ResourceBar")
	if bar != null:
		var r: Rect2 = bar.get_global_rect()
		_check(FirstGuide.ring_is_box(r) and FirstGuide.ring_extent(r).is_equal_approx(r.grow(7.0)), "길쭉한 대상 (자원 바)은 둥근 네모, 사방 7까지")
	var chip_r: Rect2 = chip.get_global_rect()
	var ext: Rect2 = FirstGuide.ring_extent(chip_r)
	_check(not FirstGuide.ring_is_box(chip_r) and ext.size.x <= maxf(chip_r.size.x, chip_r.size.y) + 14.01, "거의 정사각형 칩은 동그라미, 긴 변 쪽으로 사방 7까지 (%s → %s)" % [chip_r.size, ext.size])
	# 처음 안내 고리 이름
	_check(String(guide.entry("first_homeless").get("ring", "")) == "BuildChip_house", "「처음 노숙」 기본 고리 = 「집」 칩")
	for name: String in ["BuildChip_house", "BuildChip_material"]:
		guide.say_ring(["시험"] as Array[String], name)
		await process_frame
		await _close_dialogs(gs)
		await process_frame
		_check(guide.ring_rect() == scene.guide_flow.find_target(name).get_global_rect(), "%s 고리 = 그 칩 사각형" % name)
		guide.stop_ring()
	# C-316: 화살표 자리 · 둘레 어둡게
	var arrow_r: Rect2 = FirstGuide.arrow_rect(chip_r)
	_check(not arrow_r.intersects(ext) and arrow_r.end.y <= ext.position.y, "화살표는 고리 위에 있고 고리와 안 겹침 (%s · 고리 %s)" % [arrow_r, ext])
	var lord: Control = scene.guide_flow.find_target("LordButton")
	_check(lord != null, "영주 동그라미가 있음")
	if lord != null:
		var lord_r: Rect2 = lord.get_global_rect()
		_check(FirstGuide.arrow_rect(lord_r).position.y >= FirstGuide.ring_extent(lord_r).end.y, "화면 맨 위 대상 (영주 얼굴)은 화살표가 고리 아래 (%s)" % FirstGuide.arrow_rect(lord_r))
	guide.say_ring(["시험"] as Array[String], "BuildChip_house")
	await process_frame
	await _close_dialogs(gs)
	await create_timer(0.6).timeout
	_check(guide.ringing() and guide._dim.visible and is_equal_approx(guide._dim.now, 1.0), "고리가 뜨면 둘레가 어두워짐 (%.2f)" % guide._dim.now)
	var other: Button = scene.guide_flow.find_target("BuildChip_material")
	var hits: Array[int] = [0]
	other.pressed.connect(func() -> void: hits[0] += 1)
	await _click(other.get_global_rect().get_center())
	await process_frame
	_check(guide._dim.mouse_filter == Control.MOUSE_FILTER_IGNORE and hits[0] == 1 and guide.ringing(), "어두운 동안 고리 밖 (다른 칩)도 눌리고 고리는 남음")
	guide._dim.shown = RingDim.SECONDS  # 15초가 지난 것으로
	await create_timer(0.6).timeout
	_check(guide.ringing() and not guide._dim.visible and guide._dim.now == 0.0, "15초 뒤 어둠만 걷히고 고리는 남음")
	guide._dim.restart()
	await create_timer(0.6).timeout
	_check(guide._dim.now > 0.9, "고리가 새로 뜨면 다시 어두워짐")
	guide.say_ring(["시험"] as Array[String], "BuildChip_material")
	await process_frame
	await process_frame
	_check(gs.guide_busy() and guide._dim.now == 0.0 and not guide._dim.visible, "대화창이 뜨면 어둠이 바로 꺼짐")
	await _close_dialogs(gs)
	await process_frame
	guide.stop_ring()
	guide.hold = Callable()
