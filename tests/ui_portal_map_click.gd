extends "res://tests/ui_guide_click.gd"
## 포탈 지도 화면 테스트 (C-335): 부서진 포탈 옮기기 → 낮엔 묻는 창 → [예] = 18:00에 지도가 저절로 → 저녁엔 바로 지도 → 마을을 눌러 거기서 밤 시작 → 밤에 이은 마을의 포탈 = 같은 지도 → 다른 마을 · 성
## 실행: Godot --headless --path . --script res://tests/ui_portal_map_click.gd
## 주의: user://save.json · suspend.json을 새로 만들었다가 지운다.


func _shot(name: String) -> void:
	if DisplayServer.get_name() != "headless":
		for i in 3:
			await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("/tmp/pmap_%s.png" % name)


func _wait(n: int) -> void:
	for i in n:
		await process_frame


func _texts() -> String:
	var out: String = ""
	if ConfirmBox.is_open():
		for l: Node in ConfirmBox.current.find_children("*", "Label", true, false):
			out += (l as Label).text + " / "
	return out


func _point(pos: Vector2) -> void:
	var e := InputEventMouseMotion.new()
	e.position = pos
	e.global_position = pos
	root.push_input(e)
	await process_frame


func _tab(scene: Control) -> Button:
	return scene.side_box.find_child("StoreTab_portal", true, false) as Button


## 지도에서 포탈 건물을 누름
func _open_panel(scene: Control) -> void:
	scene.close_selection()
	scene.on_cell_clicked(scene.terr.gate_building().pos, MOUSE_BUTTON_LEFT)
	await _wait(4)


func _click_tab(scene: Control) -> void:
	var tab: Button = _tab(scene)
	_check(tab != null, "[포탈] 탭이 있음")
	if tab != null:
		await _click(tab.global_position + tab.size / 2.0)
		await _wait(2)


## 포탈 열일곱을 다 보는 검사라 1막 원 (far_land)을 끔 (붙잡아 둠: 놓으면 원래 규칙으로)
var _rules_keep: TerritoryRules


func _run() -> void:
	_rules_keep = load("res://data/territory/rules.tres")
	_rules_keep.act1_off = PackedStringArray(Array(_rules_keep.act1_off).filter(func(id: String) -> bool: return id != "far_land"))
	root.size = Vector2i(1152, 648)
	(load("res://scripts/ui/portal_map_window.gd") as GDScript).set("ring_seconds", 0.0 if DisplayServer.get_name() == "headless" else 0.05)
	var gs: Node = root.get_node("GameState")
	OpeningCutscene.skip_next = true
	gs.start_new_run()
	gs.run.opening.skip()
	gs.run.field_flags[Flags.FIRST_OUT] = 1  # 첫 밤의 연출은 ui_watching_click에서
	change_scene_to_file(gs.run_scene())
	await _wait(10)
	var scene: Control = current_scene
	var t: TerritoryLogic = scene.terr
	if is_instance_valid(scene.talk):
		scene.talk.skip_to_end()
		await process_frame
		var alone: Button = _find_button(scene.talk, "혼자 하기")
		if alone != null:
			await _click(alone.global_position + alone.size / 2.0)
	await _wait(10)
	await _close_dialogs(gs)
	print("[옮기기]")
	var b: Dictionary = t.gate_building()
	var old: Vector2i = b.pos
	for lit_stage: String in ["부서진", "꺼진"]:
		PortalSide.show_portal_pick(scene)
		await process_frame
		var move: Button = ConfirmBox.current.find_child("GateMove", true, false) as Button if ConfirmBox.is_open() else null
		_check(move != null, "%s 포탈 창에 [옮기기]" % lit_stage)
		if move == null:
			_done(gs)
			return
		if lit_stage == "부서진":
			await _shot("move")
		move.pressed.emit()
		await process_frame
		var to: Vector2i = b.pos + Vector2i(0, 1) if t.move_block_reason(int(b.uid), b.pos + Vector2i(0, 1)) == "" else b.pos + Vector2i(1, 0)
		scene.on_cell_clicked(to, MOUSE_BUTTON_LEFT)
		await _wait(2)
		_check(b.pos == to and scene.selected_uid == 0, "%s 채로 옮김 %s → %s, 건물 창은 안 뜸" % [lit_stage, old, b.pos])
		b.erase("broken")
	print("[포탈 열일곱 개를 다 이었을 때]")
	var night: NightMapLogic = gs.run.day_map()
	night.site = "castle"
	var all: Dictionary = {}
	for id: String in night.map.sites_by_role("base"):
		all[id] = PackedStringArray(["-"])
	var full: Variant = load("res://scripts/ui/portal_map_window.gd").new()
	full.setup_portal(gs.run, night, "castle", "어디서 밤을 시작할까요?", "", all)
	var top := CanvasLayer.new()
	top.layer = 60
	root.add_child(top)
	top.add_child(full)
	await _wait(2)
	var hits: PackedStringArray = []
	for id: String in full._labels:
		for other: String in full._labels:
			if id < other and (full._labels[id] as Rect2).intersects(full._labels[other]):
				hits.append("%s=%s" % [id, other])
			if id != other and (full._labels[id] as Rect2).intersection(full._gate_rect(other)).get_area() > 320.0:  # 포탈 그림의 5분의 1까지는 괜찮음
				hits.append("%s>%s" % [id, other])
		_check(full.gate_at(full._site_pos(id)) == id, "%s 눌림" % id)
	_check(all.size() == 16 and hits.is_empty(), "이름표끼리 안 겹치고 포탈을 5분의 1 넘게 안 가림 %s" % [hits])
	await _shot("all")
	top.queue_free()
	await _wait(2)
	print("[성에서 고르기]")
	for id: String in ["w_t7", "n_t7", "p_sw", "e_t14", "w_t14"]:
		gs.run.field_flags["base_open:" + id] = true
	gs.run.sync_portal()
	scene.refresh()
	await _open_panel(scene)
	_check(not ConfirmBox.is_open() and not is_instance_valid(scene.day_map) and scene.selected_uid == int(b.uid), "켜진 포탈을 누르면 건물 창만")
	scene.day_speed = 1
	var ran: float = scene.minute
	await create_timer(0.5).timeout
	_check(scene.minute > ran, "건물 창이 떠 있어도 시계가 감")
	var foot_move: Button = scene.select_foot.find_child("MoveButton", true, false) as Button
	_check(foot_move != null and foot_move.is_visible_in_tree() and not foot_move.disabled, "다른 창 없이 [이동]을 누를 수 있음")
	await _click_tab(scene)
	_check(not is_instance_valid(scene.day_map) and _texts().contains("포탈로 나가시겠습니까"), "낮 [포탈] 탭: 지도 대신 묻는 창 (%s)" % _texts())
	await _shot("ask")
	var at: float = scene.minute
	await _wait(20)
	_check(scene.minute == at, "묻는 동안 영지가 멈춤")
	var no: Button = ConfirmBox.current.find_child("GateWaitNo", true, false)
	await _click(no.global_position + no.size / 2.0)
	_check(not ConfirmBox.is_open() and t.dusk_day != t.day and t.minute < t.rules.dusk_minute and not scene.gate_map_after and _tab(scene) != null, "[아니오] = 낮 그대로 · 건물 창도 그대로")
	scene.ask_depart_on = true
	PortalSide.show_portal_pick(scene)
	await process_frame
	var yes: Button = ConfirmBox.current.find_child("GateWaitYes", true, false)
	await _click(yes.global_position + yes.size / 2.0)
	for i in 120:
		await process_frame
		if is_instance_valid(scene.day_map):
			break
	_check(is_instance_valid(scene.day_map) and t.dusk_day == t.day and t.minute == t.rules.dusk_minute and not scene.gate_map_after, "[예] → 18:00 · 포탈 지도가 저절로 (%d분)" % t.minute)
	await create_timer(2.0).timeout  # 「출발을 준비할까요?」를 기다리는 1.5초보다 길게
	_check(is_instance_valid(scene.day_map) and not ConfirmBox.is_open(), "지도 위에 「출발을 준비할까요?」가 안 겹침 (%s)" % _texts())
	await _shot("auto")
	if not is_instance_valid(scene.day_map):
		_done(gs)
		return
	scene.day_map.close()
	await create_timer(0.5).timeout
	await _close_dialogs(gs)  # 횃불 첫 안내
	_check(not is_instance_valid(scene.day_map) and not ConfirmBox.is_open() and not scene.leaving and scene.departure_shown(), "닫으면 18:00 영지에 남고 다시 안 뜸 (%s)" % _texts())
	scene.ask_depart_on = false
	print("[못 나가는 때 · 축제]")
	var keep: int = t.minute
	t.minute = t.rules.gate_close_minute
	await _open_panel(scene)
	await _click_tab(scene)
	_check(_texts().contains("오늘 밤은 늦었습니다") and ConfirmBox.current.find_child("GateWaitYes", true, false) == null, "04:00 뒤 (%s)" % _texts())
	ConfirmBox.close_any()
	t.minute = keep
	var result: Dictionary = t.audit.result
	t.audit.result = {"night": "rest", "day": t.day}
	PortalSide.show_portal_pick(scene)
	_check(_texts().contains("감찰관이 묵고"), "감찰관이 묵는 저녁 (%s)" % _texts())
	ConfirmBox.close_any()
	scene.gate_map_after = true
	EveningFlow._after_audit(scene)
	_check(not scene.gate_map_after and scene.to_dawn, "감찰관이 묵으면 포탈 지도를 안 엶")
	scene.to_dawn = false
	t.audit.result = result
	scene.gate_map_after = true
	EveningFlow._ask_festival(scene)
	await _wait(3)
	_check(is_instance_valid(scene.talk) and not is_instance_valid(scene.day_map), "축제 질문 동안엔 포탈 지도 없음")
	var note: Label = scene.talk.find_child("SebasNote", true, false) as Label
	_check(note != null and note.text.contains("사냥을 나갈 수 없습니다"), "축제 질문 아래 작은 글")
	scene.talk.skip_to_end()
	await _wait(2)
	await _shot("festival")
	scene.talk.chosen.emit("FestivalYes")
	await _wait(5)
	_check(not is_instance_valid(scene.day_map) and not scene.gate_map_after and not scene.gate_lit(), "[열어 준다]: 예약한 포탈 지도가 취소됨")
	await _open_panel(scene)
	await _click_tab(scene)
	_check(_texts().contains("오늘 밤은 축제입니다") and not is_instance_valid(scene.day_map), "축제 밤의 [포탈] 탭: 까닭 (%s)" % _texts())
	ConfirmBox.close_any()
	PortalSide.show_portal(scene)
	_check(_texts().contains("오늘 밤은 축제입니다") and ConfirmBox.current.find_child("PortalYes", true, false) == null, "축제 밤의 갈림길: 까닭, [예] 없음")
	ConfirmBox.close_any()
	scene.ask_depart_on = true
	scene.ask_after_ms = 0
	scene.ask_at = 0
	await _wait(20)
	_check(not ConfirmBox.is_open() and not scene.hud.depart_button.visible and EveningFlow.can_skip_to_dawn(scene), "축제 밤: 「출발을 준비할까요?」 · 「출정 가능 ›」 없음, [새벽까지 ▶▶]는 있음")
	scene.ask_depart_on = false
	t.life.festival_day = -1
	scene.gate_map_after = true
	EveningFlow._ask_festival(scene)
	await _wait(3)
	scene.talk.chosen.emit("FestivalNo")
	await _wait(3)
	if is_instance_valid(scene._fx):
		scene._fx.finished.emit()
	await _wait(5)
	_check(is_instance_valid(scene.day_map), "[오늘은 안 된다] 뒤엔 포탈 지도")
	if is_instance_valid(scene.day_map):
		scene.day_map.close()
	await _wait(5)
	await _close_dialogs(gs)
	await _open_panel(scene)
	_check(not is_instance_valid(scene.day_map) and not ConfirmBox.is_open(), "저녁에도 건물 창만")
	await _click_tab(scene)
	await _wait(3)
	var map: Variant = scene.day_map
	_check(map != null, "저녁: 포탈 지도가 뜸")
	if map == null:
		_done(gs)
		return
	_check(map._targets.size() == 5 and not map._targets.has("castle") and map.here == "castle", "이은 마을 다섯만 고를 수 있음")
	await _click(map._site_pos("s_t7"))
	_check(is_instance_valid(map) and map._going == "" and scene.day_map == map, "안 이은 마을은 눌러도 그대로")
	await _click(map._site_pos("castle"))
	_check(map._going == "", "지금 자리도 그대로")
	for id: String in map._labels:
		for other: String in map._labels:
			if id < other:
				_check(not (map._labels[id] as Rect2).intersects(map._labels[other]), "이름표 안 겹침: %s · %s" % [id, other])
	await _point(map._site_pos("e_t14"))
	_check(map._tip.visible and map._tip_box.get_child_count() == 4, "마우스를 대면 설명")
	await _shot("castle")
	var esc := InputEventAction.new()
	esc.action = "ui_cancel"
	esc.pressed = true
	root.push_input(esc)
	await _wait(3)
	_check(not is_instance_valid(scene.day_map) and current_scene == scene, "Esc = 닫기, 영지 그대로")
	PortalSide.show_portal_pick(scene)
	await _wait(3)
	map = scene.day_map
	await _click(map._site_pos("w_t7"))
	for i in 120:
		await process_frame
		if current_scene != null and current_scene != scene and current_scene.get("_night") != null:
			break
	await _wait(10)
	await _night(gs)
	_done(gs)


func _night(gs: Node) -> void:
	print("[밤에 고르기]")
	var scene: Control = current_scene
	var night: NightMapLogic = scene.get("_night")
	_check(night != null and night.site == "w_t7" and night.home_site == "w_t7", "늑대인간 부락에서 밤 시작")
	if night == null:
		return
	_check(gs.run.portal_pick == "" and gs.run.deploy_site != "w_t7", "이 밤만 (다음 밤 출전 위치는 그대로)")
	night.flags["seen:village:" + night.village_id("w_t7")] = true
	for level: int in [0, 1]:
		night.site_work.set_portal_level(level)
		if not is_instance_valid(scene._village_screen):
			scene._open_village("w_t7")
			await _wait(3)
		var screen: VillageScreen = scene._village_screen
		await _click(screen.view.position + screen.view.press_point(VillageData.GATE))
		await _wait(3)
		var map: Variant = scene._portal_map
		_check(is_instance_valid(map), "포탈 %d레벨: 이은 마을의 포탈을 누르면 지도" % level)
		if not is_instance_valid(map):
			return
		if level == 0:
			_check(map._targets.keys() == ["castle"] and map._blocked.size() == 4, "성의 포탈이 없으면: 성만 고를 수 있고 마을은 흐림")
			await _point(map._site_pos("e_t14"))
			await _shot("night1")
			await _click(map._site_pos("e_t14"))
			_check(night.site == "w_t7" and is_instance_valid(map), "흐린 마을은 눌러도 그대로")
			await _click(map._site_pos("castle"))
			_check(_texts().contains("밤을 끝내시겠습니까"), "성은 되물음 (%s)" % _texts())
			ConfirmBox.close_any()
			await process_frame
			_check(not night.returned and is_instance_valid(map), "[더 있는다] = 지도 그대로")
			map.close()
			await _wait(3)
			_check(is_instance_valid(scene._village_screen), "지도를 닫으면 마을 화면")
		else:
			var at_min: int = night.minutes
			await _point(map._site_pos("e_t14"))
			await _shot("night2")
			await _click(map._site_pos("e_t14"))
			await _wait(12)
			_check(night.site == "e_t14" and night.minutes == at_min, "포탈 1레벨로 방앗간 마을에 0분에 건너감")
			_check(not is_instance_valid(scene._portal_map) and not is_instance_valid(scene._village_screen), "지도와 마을 화면이 닫힘")
			await _shot("night3")
	scene._act("portal_hop")
	await _wait(3)
	_check(is_instance_valid(scene._portal_map), "작은 마을 [포탈로 건너간다]도 같은 지도")
	if not is_instance_valid(scene._portal_map):
		return
	await _click((scene._portal_map)._site_pos("castle"))
	ConfirmBox.current.close(true)
	await _wait(3)
	_check(night.returned and night.portal_home == "e_t14" and not is_instance_valid(scene._portal_map), "[돌아간다] = 그 마을의 포탈로 귀환")


func _done(gs: Node) -> void:
	gs.delete_save()
	gs.clear_suspend()
	print("결과: %s (실패 %d)" % ["통과" if _failures == 0 else "실패", _failures])
	quit(1 if _failures > 0 else 0)
