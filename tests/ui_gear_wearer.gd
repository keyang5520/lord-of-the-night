extends "res://tests/ui_new_story_click.gd"
## 상태창 장비 격자: 누가 끼든 낀 사람의 작은 모습이 오른쪽 아래에 보이는지 (C-345).
## 실행: <콘솔 exe> --headless --path . --script res://tests/ui_gear_wearer.gd   (화면 찍기: -- shot=폴더, --headless 없이)
## 주의: user://save.json · suspend.json을 새로 만들었다가 지운다.


func _run() -> void:
	create_timer(60.0, true, false, true).timeout.connect(func() -> void: quit(2))
	root.size = Vector2i(1152, 648)
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("shot="):
			_shot = arg.trim_prefix("shot=")
	var gs: Node = root.get_node("GameState")
	OpeningCutscene.skip_next = true
	gs.start_new_run()
	for s: Dictionary in OpeningQuest.steps():
		gs.run.opening.done.append(String(s.id))
	gs.run.opening.chapter_shown = 5
	gs.run.dawn_pending = false
	gs.run.territory.day = 6
	var rack: GearRack = gs.run.gear_rack
	var mates: Array[String] = []
	for named: String in ["h_bram", "h_brann", "h_sera", "h_kas", "h_elin"]:
		var data: RescueData = RescueData.of(named)
		mates.append(gs.run.add_hunter(data.join_star, data.job, String(Vows.NAMES[named]), named))
	var ids: Array[String] = ["broken_vial", "wolf_tooth", "blood_ring", "bat_brooch", "skull_ring", "dwarf_earplug", "broken_vial"]
	var uids: Array[int] = []
	for id: String in ids:
		uids.append(int(rack.add_gear(id).uid))
	rack.equip("lord", uids[0])
	for i in mates.size():
		rack.equip(mates[i], uids[i + 1])
	change_scene_to_file(gs.TERRITORY_SCENE)
	await _frames_n(30)
	var scene: Control = current_scene
	if is_instance_valid(scene.talk):
		scene.talk.skip_to_end()
		await _frames_n(3)
	var screen: StatusScreen = scene.lord_menu.status
	if is_instance_valid(scene.talk):
		_find_button(scene.talk, "혼자 하기").pressed.emit()
		await _frames_n(3)
	for i in 20:  # 떠 있는 안내 대사는 닫음
		if not gs.guide_busy():
			break
		await _close_dialogs(gs)
	print("[장비 격자의 낀 사람 모습 (C-345)]")
	for who: String in ["lord", mates[0], mates[4]]:
		scene.lord_menu.show_status(who, "accessory")
		await _frames_n(4)
		var wearers: Array[String] = ["lord"]
		wearers.append_array(mates)
		var looks: Array[Texture2D] = []
		for i in wearers.size():
			var cell: Button = screen.find_child("Gear_%d" % uids[i], true, false)
			var face: TextureRect = cell.find_child("WearerFace", true, false) as TextureRect if cell != null else null
			_check(face != null and face.texture != null, "%s 창: %s 낀 칸에 모습" % [who, wearers[i]])
			if face != null:
				looks.append(face.texture)
				_check(Rect2(Vector2.ZERO, StatusScreen.CELL).encloses(Rect2(face.position, face.size)) and face.mouse_filter == Control.MOUSE_FILTER_IGNORE, "칸 안에 들어가고 누르기를 안 막음 (%s)" % face.size)
		var seen: Dictionary = {}
		for tex: Texture2D in looks:
			seen[tex] = true
		_check(seen.size() == wearers.size(), "여섯 사람이 서로 다른 모습 (%d)" % seen.size())
		var spare: Button = screen.find_child("Gear_%d" % uids[6], true, false)
		_check(spare != null and spare.find_child("WearerFace", true, false) == null, "아무도 안 낀 칸엔 없음")
		await _snap("gear_" + who)
	# 무기 격자도 같음 (아이콘이 없는 칸)
	var melee: String = ""
	for id: String in mates:
		if String(RunState.WEAPON_GROUPS.get(Units.of(id).job, "melee")) == "melee":
			melee = id
	var blade: int = int(rack.add_gear("iron_blade").uid)
	var blade2: int = int(rack.add_gear("iron_blade").uid)
	_check(rack.equip("lord", blade) and rack.equip(melee, blade2), "영주와 근접 동료가 철 칼을 하나씩 낌")
	scene.lord_menu.show_status("lord", "weapon")
	await _frames_n(4)
	for uid: int in [blade, blade2]:
		_check((screen.find_child("Gear_%d" % uid, true, false) as Button).find_child("WearerFace", true, false) != null, "무기 칸에도 모습")
	await _snap("gear_weapon")
	scene.lord_menu.show_status(mates[4], "accessory")
	await _frames_n(3)
	# 끼고 벗으면 바로 바뀜
	var elin: String = mates[4]
	screen.gear_act(uids[5], "accessory")
	await _frames_n(3)
	_check((screen.find_child("Gear_%d" % uids[5], true, false) as Button).find_child("WearerFace", true, false) == null, "해제하면 모습이 사라짐")
	screen.gear_act(uids[0], "accessory")
	await _frames_n(3)
	_check(rack.gear_wearer(uids[0]) == elin and (screen.find_child("Gear_%d" % uids[0], true, false) as Button).find_child("WearerFace", true, false) != null, "영주 것을 가져오면 그 칸은 엘린 모습")
	gs.end_run()
	print("실패 %d" % _failures)
	quit(1 if _failures > 0 else 0)
