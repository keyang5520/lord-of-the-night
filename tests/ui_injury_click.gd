extends "res://tests/ui_territory_click.gd"
## 영지민 부상 화면 (9일 아침 테스트 영지): 알림 → 상태창 · 치료소 창 한 줄 · 칸 목록 「지능 ★」 · 얼굴 툴팁 · 치료소 안에서는 안 보임
## 실행: Godot --headless --path . --script res://tests/ui_injury_click.gd


func _shot(name: String) -> void:
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(OS.get_environment("SHOT_DIR") + "/injury_%s.png" % name)


func _run() -> void:
	root.size = Vector2i(1152, 648)
	var gs: Node = root.get_node("GameState")
	gs.start_test_run("res://data/run/test_mid_day9.json")
	gs.run.territory.guide_on = false
	change_scene_to_file(gs.TERRITORY_SCENE)
	for i in 10:
		await process_frame
	var scene: Control = current_scene
	var t: TerritoryLogic = scene.terr
	scene.day_speed = 0
	scene.report_box.visible = false
	scene.hud.close_popup()
	var book: ResidentBook = t.book
	var clinic: Dictionary = {}
	var yard: Dictionary = {}
	for b: Dictionary in t.buildings:
		if String(b.id) == "herb_hut" and int(b.days_left) == 0:
			clinic = b
		elif String(b.id) == "lumber_yard" and int(b.days_left) == 0:
			yard = b
	if clinic.is_empty():
		clinic = {"uid": 9904, "id": "herb_hut", "pos": _clinic_spot(t), "days_left": 0, "level": 1, "assigned": "", "upgrading": false, "build_min": 0.0, "work_min": 0.0, "need": {}, "cost": {}}
		t.buildings.append(clinic)
		t.logistics.dirty = true
	var worker: Dictionary = book.people[0]
	var healer: Dictionary = book.people[1]
	book.unseat(worker)
	book.unseat(healer)
	for p: Dictionary in book.sent_to(int(clinic.uid)) + book.sent_to(int(yard.uid)):
		book.unseat(p)
	healer.skills = {"int": 3}
	healer.fatigue = 0
	worker.fatigue = 65
	book.seat(worker, int(yard.uid))
	book.hurt_from = 1
	print("[얼굴 툴팁 · 칸 목록 · 치료소 창]")
	scene.selected_uid = int(yard.uid)
	scene.refresh()
	for i in 3:
		await process_frame
	var face: Button = scene.side_box.find_child("Hand_%d" % int(worker.id), true, false)
	_check(face != null and face.tooltip_text.contains("녹초: 이대로 일하면 다칠 수 있음"), "녹초인 얼굴 툴팁")
	scene.selected_uid = int(clinic.uid)
	scene.refresh()
	await process_frame
	_check(_all_text(scene.side_box).contains("약초사가 앉으면 시작"), "약초사 없음")
	scene.picker.open(int(clinic.uid), "hands")
	for i in 4:
		await process_frame
	var row: Node = scene.picker.find_child("Pick_%d" % int(healer.id), true, false)
	_check(row != null and _all_text(row).contains("지능 ★★★"), "칸 목록에 지능 ★3 (%s)" % (_all_text(row) if row != null else "없음"))
	await _shot("picker")
	scene.picker.hide_list()
	book.seat(healer, int(clinic.uid))
	scene.refresh()
	for i in 3:
		await process_frame
	_check(_all_text(scene.side_box).contains(Injuries.clinic_line(t, clinic).trim_prefix("부상 치료 ")) and Injuries.clinic_line(t, clinic).contains("약초사 지능 ★3"), Injuries.clinic_line(t, clinic))
	await _shot("clinic")
	print("[다친 순간 · 상태창 · 안에 있을 때]")
	scene.close_selection()
	Injuries.hurt(t, worker, yard)
	scene._tell_hurt()
	for i in 4:
		await process_frame
	var card: Button = scene.ui_root.get_node_or_null("HurtCard")
	_check(card != null and card.text.contains("벌목장에서 다쳤습니다"), "알림 한 줄 (%s)" % (card.text if card != null else "없음"))
	await _shot("card")
	card.pressed.emit()
	for i in 4:
		await process_frame
	_check(_all_text(scene.side_box).contains("다침 ·") and _all_text(scene.side_box).contains(String(worker.name)), "누르면 상태창")
	t.logistics.tick()
	scene.refresh()
	for i in 3:
		await process_frame
	_check(scene.hud._warn.visible and scene.hud._warn.text.contains("다침 1"), "위쪽 경고 (%s)" % scene.hud._warn.text)
	await _shot("status")
	Injuries.admit(t, worker, clinic)
	scene.people.queue_redraw()
	for i in 3:
		await process_frame
	_check(not (scene.people.get("_moves") as Dictionary).has("p:%d" % int(worker.id)), "치료소 안에서는 지도에 안 보임")
	print("결과: %s (실패 %d)" % ["통과" if _failures == 0 else "실패", _failures])
	quit(1 if _failures > 0 else 0)


func _clinic_spot(t: TerritoryLogic) -> Vector2i:
	for y in t.map.size().y:
		for x in t.map.size().x:
			if t.place_block_reason("herb_hut", Vector2i(x, y)) == "" or t.ground(Vector2i(x, y)) == "." and t.place_block_reason("herb_hut", Vector2i(x, y)).contains("모자"):
				return Vector2i(x, y)
	return Vector2i(-100, -100)


func _all_text(node: Node) -> String:
	var out: String = ""
	if node is Label or node is Button:
		out = String(node.get("text")) + "\n"
	for child: Node in node.get_children():
		out += _all_text(child)
	return out
