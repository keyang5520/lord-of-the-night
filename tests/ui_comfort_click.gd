extends "res://tests/ui_territory_click.gd"
## 분수대 · 동상 앞의 영지민 화면 (9일 아침 테스트 영지): 서는 자리 · 보는 쪽 · 말풍선 · 「기분 +3」 · 건물 창 글
## 실행: Godot --headless --path . --script res://tests/ui_comfort_click.gd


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
	for id: String in ["fountain", "lord_statue"]:
		print("[%s]" % id)
		var b: Dictionary = {"uid": 9900 + id.length(), "id": id, "pos": _room(t, id), "days_left": 0, "level": 1, "assigned": "", "upgrading": false, "build_min": 0.0, "work_min": 0.0, "need": {}, "cost": {}}
		t.buildings.append(b)
		t.logistics.dirty = true
		var p: Dictionary = t.book.people[0]
		t.book.unseat(p)
		var place: Dictionary = {}
		t.logistics.agents.erase("p:%d" % int(p.id))
		t.logistics.tick()
		for spot: Vector2i in [Vector2i(b.pos) + Vector2i(1, TerritoryLogic.building_data(id).size.y)]:
			place = {"uid": int(b.uid), "spot": spot}
		var a: Dictionary = {"key": "p:%d" % int(p.id), "kind": "stroll", "who": p, "home": -1, "cell": place.spot, "path": [] as Array[Vector2i],
			"step": 0.0, "step_cost": 0.0, "task": {"type": "look", "stage": "look", "uid": int(place.uid)}, "work": 9.0, "wait": 0, "eff": 1.0, "slow": 1.0}
		t.logistics.agents[String(a.key)] = a
		(scene.people.get("_moves") as Dictionary).erase(String(a.key))  # 멈춘 시계에서는 미끄러지지 않음
		scene.people.queue_redraw()
		for i in 4:
			await process_frame
		var move: Dictionary = (scene.people.get("_moves") as Dictionary).get(String(a.key), {})
		_check(not move.is_empty() and (move.at as Vector2).distance_to(Vector2(a.cell) + Vector2(0.5, 0.5)) < 1.0, "서는 자리에 그려짐 (%s · 칸 %s)" % [move.get("at"), a.cell])
		_check(int(move.get("look", -1)) == PixelArt.Look.UP, "건물 쪽 (위)을 봄")
		_check((scene.people.get("_coins") as Dictionary).has(int(p.id)) == (id == "fountain"), "동전은 분수대에서만")
		scene.bubbles.clear()
		scene.day_speed = 1
		t.logistics.look_lines.append({"pid": int(p.id), "key": "look_" + ("fountain" if id == "fountain" else "lord")})
		t.logistics.look_pops.append({"cell": Vector2(a.cell), "text": "기분 +3"})
		scene._update_chatter(0.01)
		scene.day_speed = 0
		_check(scene.pops.any(func(x: Dictionary) -> bool: return x.text == "기분 +3") and t.logistics.look_pops.is_empty() and t.logistics.look_lines.is_empty(), "「기분 +3」이 떠오름")
		_check(scene.bubbles.any(func(x: Dictionary) -> bool: return int(x.pid) == int(p.id)), "말풍선 (%s)" % [scene.bubbles])
		for i in 3:
			await process_frame
		if id == "fountain":
			scene.selected_uid = int(b.uid)
			scene.refresh()
			for i in 3:
				await process_frame
			var words: String = _all_text(scene.side_box)
			_check(not words.contains("효과 없음") and words.contains("기분 +3"), "건물 창에 「효과 없음」이 없고 「기분 +3」 (%s)" % words.replace("\n", " / ").left(200))
			scene.close_selection()
	print("결과: %s (실패 %d)" % ["통과" if _failures == 0 else "실패", _failures])
	quit(1 if _failures > 0 else 0)


func _room(t: TerritoryLogic, id: String) -> Vector2i:
	var size: Vector2i = TerritoryLogic.building_data(id).size
	for y in t.map.size().y - size.y - 1:
		for x in t.map.size().x - size.x:
			var free: bool = true
			for dy in size.y + 1:
				for dx in size.x:
					free = free and t.logistics.walkable(Vector2i(x + dx, y + dy))
			if free:
				return Vector2i(x, y)
	return Vector2i(-1, -1)


func _all_text(node: Node) -> String:
	var out: String = ""
	if node is Label or node is Button:
		out = String(node.get("text")) + "\n"
	elif node is RichTextLabel:
		out = (node as RichTextLabel).get_parsed_text() + "\n"
	for child: Node in node.get_children():
		out += _all_text(child)
	return out
