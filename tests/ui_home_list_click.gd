extends "res://tests/ui_territory_click.gd"
## 고르는 목록의 ♂/♀ · ★1부터 별 (9일 아침 테스트 영지): 집에 들일 사람 · 「지금」 줄 · 일할 사람 · 얼굴 카드 · 영지민 창
## 실행: Godot --headless --path . --script res://tests/ui_home_list_click.gd


func _shot(name: String) -> void:
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(OS.get_environment("SHOT_DIR") + "/home_%s.png" % name)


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
	var house: Dictionary = t.buildings.filter(func(b: Dictionary) -> bool: return t.home_beds(b) >= 2 and String(b.id) != "castle" and int(b.days_left) == 0)[0]
	print("[집 목록 · %s]" % house.id)
	var one: Dictionary = book.people[0]
	var two: Dictionary = book.people[1]
	for p: Dictionary in book.people:
		if int(p.home) == int(house.uid):
			p.home = 0
	one.home = int(house.uid)
	one.skills = {"wood": 2}
	two.home = 0
	two.skills = {}
	var far: Dictionary = {"uid": 9903, "id": "hovel", "pos": Vector2i(-120, -120), "days_left": 0, "level": 1, "assigned": "", "upgrading": false}
	t.buildings.append(far)
	await _test_home_hearts(scene, house, one, book.people[2])
	t.buildings.erase(far)
	scene.selected_uid = int(house.uid)
	scene.refresh()
	await process_frame
	scene.picker.open(int(house.uid), "home", int(one.id))
	for i in 4:
		await process_frame
	var picker: SeatPicker = scene.picker
	var sex: Label = picker.find_child("CurrentGender", true, false)
	_check(sex.visible and sex.text in ["♂", "♀"], "「지금」 줄 %s" % sex.text)
	var ok: bool = true
	for p: Dictionary in book.people:
		var row: Node = picker.find_child("Pick_%d" % int(p.id), true, false)
		if row == null:
			continue
		var star: Label = row.find_child("PickRank", true, false)
		ok = ok and (star.text if star != null else "") == ("★%d" % ResidentBook.top_star(p) if ResidentBook.top_star(p) > 0 else "")
	_check(ok, "집 목록: 별은 ★1부터, 솜씨가 없으면 없음")
	var card: Label = scene.side_box.find_child("CardRank_%d" % int(one.id), true, false)
	_check(card != null and card.text == "★2" and not card.tooltip_text.contains("싫어함"), "집 창 카드 「★2」 (%s)" % (card.tooltip_text if card != null else ""))
	await _shot("swap")
	picker.hide_list()
	print("[일할 사람 목록]")
	for b: Dictionary in t.buildings:
		if book.seated(int(b.uid)).is_empty() or String(b.id) == "builder_yard":
			continue
		scene.selected_uid = int(b.uid)
		scene.refresh()
		await process_frame
		picker.open(int(b.uid), "hands", int(book.seated(int(b.uid))[0].id))
		break
	for i in 4:
		await process_frame
	var hands: Array = picker.find_child("PickerRows", true, false).get_children()
	_check(picker.visible and not hands.is_empty() and picker.find_child("PickGender", true, false) == null and not (picker.find_child("CurrentGender", true, false) as Label).visible, "♂/♀ 없음 (%d줄)" % hands.size())
	_check(hands.all(func(r: Node) -> bool: return (r.get_child(0) as Control).get_combined_minimum_size().x <= (r as Control).size.x), "별이 다 붙어도 줄이 창 안")
	await _shot("hands")
	picker.hide_list()
	scene.close_selection()
	print("[영지민 창 · 상태창]")
	scene.side_view = "residents"
	scene.refresh()
	for i in 5:
		await process_frame
	var seen: int = 0
	for p: Dictionary in book.people:
		var mark: Label = scene.manager.find_child("RowRank_%d" % int(p.id), true, false)
		seen += 1 if (mark.text if mark != null else "") == book.rank_label(p) else 0
	_check(seen == book.people.size() and book.rank_label(one) == "★2", "이름 옆 별 (%d / %d명)" % [seen, book.people.size()])
	await _shot("table")
	scene.select_person("p:%d" % int(one.id))
	for i in 4:
		await process_frame
	var status: Label = scene.side_box.find_child("RankMark", true, false)
	_check(status != null and status.text.begins_with("★2"), "상태창 「%s」" % (status.text if status != null else "없음"))
	await _shot("status")
	print("결과: %s (실패 %d)" % ["통과" if _failures == 0 else "실패", _failures])
	quit(1 if _failures > 0 else 0)
