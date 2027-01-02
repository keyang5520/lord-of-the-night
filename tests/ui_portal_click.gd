extends SceneTree
## 영지 포탈 → 사냥 맵 확인 창 (screens.md ⑱, R-12). 실제 클릭·키 입력 (기본 창 1152×648).
## 실행: Godot_v4.7.2-stable_win64_console.exe --headless --path . --script res://tests/ui_portal_click.gd
## 주의: user://save.json을 새로 만들었다가 지운다.

var _failures: int = 0


func _initialize() -> void:
	# 마우스를 가만히 두면 툴팁 창이 떠서 다음 클릭을 가로챌 수 있음 → 테스트에선 툴팁 끔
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
	var move := InputEventMouseMotion.new()  # 진짜 마우스처럼 먼저 올려 둠 (hover 상태)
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
		e.physical_keycode = code
		e.keycode = code
		e.pressed = pressed
		root.push_input(e)
		await process_frame


func _portal_point(scene: Control) -> Vector2:
	var r: Rect2i = scene.terr.map.portal_rect()
	scene.grid_view.focus_cell(Vector2(r.position) + Vector2(r.size) / 2.0)  # 성벽 지도: 갈림길은 아래 끝 (2026-12-11)
	return scene.grid_view.global_position + scene.grid_view.cell_to_screen(Vector2(r.position) + Vector2(r.size) / 2.0)


func _find_button(parent: Node, prefix: String) -> Button:
	for child in parent.get_children():
		if child is Button and (child as Button).text.begins_with(prefix):
			return child
		var found: Button = _find_button(child, prefix)
		if found != null:
			return found
	return null


## 공용 확인 창 (C-071): 갈림길 · 새벽 창은 여기로 옮김
var _none: Node = Node.new()


func _cbox() -> Node:
	return ConfirmBox.current if ConfirmBox.is_open() else _none


func _all_text(node: Node) -> String:
	var text: String = (node as Label).text if node is Label else ""
	for child in node.get_children():
		text += " " + _all_text(child)
	return text


func _run() -> void:
	root.size = Vector2i(1152, 648)
	var gs: Node = root.get_node("GameState")
	DepartureFx.skip_all = true  # 걸어 나가는 연출은 ui_land_click에서 봄 (C-210)
	OpeningCutscene.skip_next = true  # 컷씬은 ui_territory_click에서 봄
	gs.start_new_run()
	change_scene_to_file(gs.run_scene())
	await _frames(10)
	var scene: Control = current_scene
	if is_instance_valid(scene.talk):  # 세바스 대화창은 ui_territory_click에서 봄
		scene.talk.get_parent().queue_free()
		scene.talk = null
	scene.report_box.visible = false
	scene.terr.roof_wish = -1  # 1일 10:00 「지붕 밑에서 자고 싶어요」 (노숙하는 첫 건축공, C-027 · C-063)는 이 테스트에서 안 봄
	scene.terr.life.next_wish = 1 << 30  # 영지민 바람 카드 (C-031)도 안 봄
	scene.terr.gate.arrive_wanderers()  # 1일 떠돌이 면접 (C-076: 10:00 · 첫 완공)은 ui_gate_click에서 봄
	scene.terr.gate.accept_wanderers()
	print("[0일: 포탈]")
	_check(scene.terr.map.portal_rect().size == Vector2i(4, 2) and scene.terr.map.portal_rect().position.y > scene.terr.map.castle_rect().end.y, "영주 집 남쪽 흙길 끝 갈림길 4×2칸 = 밤 사냥 출발 (C-210) (%s)" % scene.terr.map.portal_rect())
	_check(scene.terr.place_block_reason("house", scene.terr.map.portal_rect().position) != "", "갈림길 자리에는 못 지음")
	print("[1일 낮: 갈림길은 잠기지 않음 (C-064)]")
	await _click(_portal_point(scene))
	var text0: String = _all_text(_cbox())
	_check(ConfirmBox.is_open() and text0.contains("아직 해가 떠 있습니다") and not text0.contains("꺼진 돌문"), "1일 낮 갈림길 → 「해 질 녘까지 기다렸다가…」 (%s)" % text0.strip_edges())
	await _click(_find_button(_cbox(), "아니오").global_position + Vector2(10, 10))
	_check(not ConfirmBox.is_open() and not scene.day_done, "「아니오」 → 낮 계속")
	print("[1일 18:00: 시계는 안 멈추고 갈림길만 열림 (C-068)]")
	gs.guide_set_on(false)  # 처음 안내는 ui_guide_click에서 봄
	gs.first_guide.clear()
	var blood_before: int = scene.terr.blood
	await _frames(2)
	_check(not scene.hud.depart_button.visible and not scene.departure_shown(), "18:00 전: 「출정 가능 ›」 없음 (C-253)")
	scene.fast_to_dusk()
	await _frames(3)
	_check(scene.terr.dusk_day == scene.terr.day and not scene.day_done and not scene.report_box.visible and scene.gate_lit(), "18:00: 갈림길 횃불이 켜짐")
	for i in 600:  # 첫 식사 한 줄이 먼저, 닫으면 물음
		await process_frame
		if gs.guide_busy():
			gs.first_guide.clear()
		if ConfirmBox.is_open():
			break
	# 1일 저녁 한 번: 출발을 묻기 전에 핑계부터 (LieThread). 안 나가면 다음 물음에도 다시 (고를 때까지)
	var back: Button = _cbox().find_child("AlibiBack", true, false)
	_check(ConfirmBox.is_open() and _cbox().find_child("Alibi_sick", true, false) != null and back != null and back.is_visible_in_tree() and back.text.begins_with("아직 안 나간다"), "1일 18:00: 핑계를 고르는 창이 저절로 뜸 · 낮 할 일이 남았으면 「아직 안 나간다」도 (%s)" % _all_text(_cbox()).strip_edges().left(60))
	await _click(back.global_position + Vector2(10, 10))
	await _frames(3)
	_check(not ConfirmBox.is_open() and not scene.leaving and LieThread.alibi_due(gs.run), "아직 안 나간다 → 영지에 남음 · 핑계는 아직")
	LieThread.pick_alibi(gs.run, "sick")  # 고르면 바로 출발하는 것은 ui_lie_click에서 봄. 여기서는 골라 둔 뒤의 물음
	_check(scene.ask_at > scene.terr.minute and scene.ask_at - scene.terr.minute <= scene.terr.rules.depart_ask_minutes, "핑계 창도 30분 뒤에 다시")
	scene.minute = TerritoryHud.DAY_START + scene.ask_at + 1
	await _frames(4)
	_check(ConfirmBox.is_open() and _all_text(_cbox()).contains("출발을 준비할까요?") and _find_button(_cbox(), "파티 바꾸기 ›") != null, "핑계를 고른 뒤: 「출발을 준비할까요?」 · 여기서 파티도 바꿈 (C-306)")
	await _frames(3)
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("shot="):
			root.get_texture().get_image().save_png(arg.trim_prefix("shot=") + "/depart_ask.png")
	await _click(_find_button(_cbox(), "아니오").global_position + Vector2(10, 10))
	await _frames(3)
	_check(not ConfirmBox.is_open() and not scene.leaving, "아니오 → 영지에 남음")
	_check(scene.ask_at - scene.terr.minute <= scene.terr.rules.depart_ask_minutes and scene.ask_at > scene.terr.minute, "다음 물음은 30분 뒤")
	scene.minute = TerritoryHud.DAY_START + scene.ask_at + 1
	await _frames(4)
	_check(ConfirmBox.is_open() and _all_text(_cbox()).contains("출발을 준비할까요?"), "30분 뒤 다시 물음 (C-306)")
	await _click(_find_button(_cbox(), "오늘은 그만 묻기").global_position + Vector2(10, 10))
	scene.minute = TerritoryHud.DAY_START + scene.ask_at + 1
	await _frames(4)
	_check(not ConfirmBox.is_open(), "「오늘은 그만 묻기」 → 더 안 물음")
	_check(gs.run.meal_night == 1 and scene.terr.blood <= blood_before, "18:00 영주 식사 (나가지 않아도, 피 %d → %d)" % [blood_before, scene.terr.blood])
	var m0: float = scene.minute
	await _frames(10)
	_check(scene.minute > m0, "18:00 뒤에도 시계가 흐름 (%.1f → %.1f)" % [m0, scene.minute])
	await _click(_portal_point(scene))
	var text1: String = _all_text(_cbox())
	_check(ConfirmBox.is_open() and text1.contains("사냥 맵으로 이동하시겠습니까?") and text1.contains("남은 밤 1"), "저녁 갈림길 → 「이동하시겠습니까?」 · 남은 밤 (%s)" % text1.strip_edges())
	_check(text1.contains("미라벨") and not text1.contains("볼크"), "첫 밤은 영주 혼자")
	await _click(_find_button(_cbox(), "아니오").global_position + Vector2(10, 10))
	print("[C-253 「출정 가능 ›」]")
	var depart: Button = scene.hud.depart_button
	_check(depart.visible and scene.departure_shown() and depart.name == "DepartReady", "18:00 뒤: 시계 상자에 「출정 가능 ›」 · 이정표 빛")
	scene.grid_view.focus_cell(Vector2(scene.terr.map.castle_rect().position) + Vector2(0, -30))
	scene.set_mode(scene.Mode.BUILD, "house")
	await _frames(2)
	var far: bool = not Rect2(Vector2.ZERO, Vector2(root.size)).has_point(PortalSide.portal_rect(scene).get_center())
	var m1: float = scene.minute
	await _click(depart.global_position + depart.size / 2.0)
	await _frames(3)
	_check(far and Rect2(Vector2.ZERO, Vector2(root.size)).has_point(PortalSide.portal_rect(scene).get_center()), "버튼 → 화면이 갈림길로 (전엔 화면 밖: %s)" % far)
	_check(scene.tool_mode == scene.Mode.SELECT and not ConfirmBox.is_open() and scene.minute > m1, "짓기 도구 → 고르기 · 확인 창 없음 · 시계 흐름")
	scene.to_dawn = true
	await _frames(2)
	_check(not depart.visible, "새벽까지 넘기는 중엔 버튼 숨김")
	scene.to_dawn = false
	await _frames(2)
	print("[22:00 갈림길 → 남은 밤 8시간 → 밤 지도 22:00부터]")
	scene.minute = TerritoryHud.DAY_START + 960
	scene._run_hours()
	await _frames(2)
	await _click(_portal_point(scene))
	var text2: String = _all_text(_cbox())
	_check(text2.contains("22:00") and text2.contains("남은 밤 8시간"), "22:00 갈림길 (%s)" % text2.strip_edges())
	await _key(KEY_ENTER)
	await _frames(10)
	_check(current_scene.scene_file_path == gs.NIGHT_MAP_SCENE and gs.run.current_day() == 1 and not gs.run.prologue, "→ 1일 밤 지도 (%s)" % current_scene.scene_file_path)
	var night: NightMapLogic = gs.night_map
	_check(night != null and night.start_clock == 22 * 60 and night.night_length == 480, "밤 지도 시계가 나간 시각부터 (%s · %d분)" % [night.clock_text() if night != null else "?", night.night_length if night != null else -1])

	# 새 런: 1일 04:00 갈림길 → 늦음 · [새벽까지 ▶▶] → 쉰 밤 → 2일 낮
	OpeningCutscene.skip_next = true  # 컷씬은 ui_territory_click에서 봄
	gs.start_new_run()
	change_scene_to_file(gs.run_scene())
	await _frames(10)
	scene = current_scene
	if is_instance_valid(scene.talk):
		scene.talk.get_parent().queue_free()
		scene.talk = null
	scene.report_box.visible = false
	scene.terr.gate.arrive_wanderers()  # 1일 떠돌이 면접 (C-076)은 ui_gate_click에서 봄
	scene.terr.gate.accept_wanderers()
	scene.fast_to_dusk()
	scene.minute = TerritoryHud.DAY_START + scene.terr.rules.gate_close_minute
	scene._run_hours()
	await _frames(2)
	print("[04:00 갈림길 → 오늘 밤은 늦었습니다]")
	_check(not scene.hud.depart_button.visible and not scene.departure_shown(), "04:00 뒤: 「출정 가능 ›」 · 이정표 빛 없음 (C-253)")
	await _click(_portal_point(scene))
	_check(ConfirmBox.is_open() and _all_text(_cbox()).contains("오늘 밤은 늦었습니다") and _find_button(_cbox(), "예") == null, "04:00 뒤 갈림길 → 「곧 동이 틉니다…」 [닫기]만")
	await _click(_find_button(_cbox(), "닫기").global_position + Vector2(10, 10))
	scene.terr.roof_wish = -1  # 밤 지도에서 돌아오면 영지를 새로 읽음: 지붕 장면 · 바람 카드 다시 끔 (C-063)
	scene.terr.life.next_wish = 1 << 30
	scene.terr.life.wish = {}  # 떠돌이를 미리 받아 둬서 생긴 바람 카드 (C-076)
	scene.report_box.visible = false
	print("[새벽까지 ▶▶ → 쉰 밤]")
	var dawn: Button = scene.hud.dawn_button
	_check(dawn.visible, "18:00 뒤 시계 옆 [새벽까지 ▶▶]")
	await _click(dawn.global_position + dawn.size / 2.0)
	_check(ConfirmBox.is_open() and _all_text(_cbox()).contains("새벽까지 넘기시겠습니까"), "확인 창")
	await _click((_cbox().find_child("DawnYes", true, false) as Button).global_position + Vector2(10, 10))
	for i in 300:
		await _frames(1)
		if current_scene != scene:
			break
	await _frames(5)
	scene = current_scene
	_check(scene.terr.day == 2 and gs.run.rested_days.has(1) and bool(gs.run.last_night.get("rested", false)), "06:00 → 쉰 밤 → 2일 새벽 (날 %d)" % scene.terr.day)
	print("[%d일 낮: 포탈]" % scene.terr.day)
	gs.guide_set_on(false)  # 2일 면접 안내 · 면접은 ui_gate_click에서 봄
	gs.first_guide.clear()
	paused = false
	scene.terr.gate.open_today()
	scene.terr.gate.applicants.clear()  # 2일 면접 (볼크)은 ui_gate_click에서 봄
	await _frames(3)
	scene.report_box.visible = false
	scene.the_run.dawn_pending = false
	scene.report_box.visible = false
	scene.the_run.dawn_pending = false
	await _click(_portal_point(scene))
	_check(ConfirmBox.is_open() and _all_text(_cbox()).contains("아직 해가 떠 있습니다"), "낮 포탈 클릭 → 낮 문구")
	_check(_all_text(_cbox()).contains("황혼 변경"), "창에 갈 곳: 황혼 변경 · 출전 위치 (C-053) (%s)" % _all_text(_cbox()).strip_edges())
	var minute: float = scene.minute
	await _frames(3)
	_check(scene.minute == minute, "창이 떠 있는 동안 낮 시계 멈춤")
	await _key(KEY_ESCAPE)
	_check(not ConfirmBox.is_open() and not scene.day_done, "Esc → 아니오 (낮 계속)")
	for i in 30:  # 창이 닫히면 열리는 2일 낮 연출 (지도 위 컷씬)은 넘김
		await _frames(1)
		if is_instance_valid(scene.map_scene):
			(scene.map_scene as MapCutscene).skip()
	if scene.in_cellar:  # 「관과 책상」은 지하실에서 끝남
		scene.leave_cellar()
		await _frames(3)
	await _click(_portal_point(scene))
	await _click(_find_button(_cbox(), "아니오").global_position + Vector2(10, 10))
	_check(not ConfirmBox.is_open() and not scene.day_done, "「아니오」 클릭 → 아무 일 없음")
	await _click(_portal_point(scene))
	var night_before: int = gs.run.night_index
	await _key(KEY_ENTER)
	await _frames(10)
	_check(current_scene.scene_file_path == gs.NIGHT_MAP_SCENE, "Enter → 남은 낮 빨리 감기 → 18:00 순서 → 밤 지도 (%s)" % current_scene.scene_file_path)
	_check(gs.run.night_index == night_before + 1 and gs.field_region_chosen and gs.has_save(), "다음 밤 · 지역 고름 · 자동 저장")

	gs.delete_save()
	print("\n결과: %s (실패 %d)" % ["통과" if _failures == 0 else "실패", _failures])
	quit(1 if _failures > 0 else 0)
