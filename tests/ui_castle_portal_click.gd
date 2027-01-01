extends "res://tests/ui_guide_click.gd"
## 밤 지도에서 성을 눌러 포탈 타기: 성에 서서 = 포탈 지도 · 성 밖 = 귀환 창의 「성의 포탈로 가기」 → 걸어가면 지도 · [귀환]과 포탈을 못 쓸 때는 전처럼
## 실행: Godot --headless --path . --script res://tests/ui_castle_portal_click.gd
## 주의: user://save.json · suspend.json을 새로 만들었다가 지운다.

var _scene: Control
var _map_night: NightMapLogic


func _wait(n: int) -> void:
	for i in n:
		await process_frame


func _shot(name: String) -> void:
	if DisplayServer.get_name() != "headless":
		await _wait(3)
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(OS.get_environment("SHOT_DIR") + "/castle_%s.png" % name)


func _texts() -> String:
	var out: String = ""
	if ConfirmBox.is_open():
		for l: Node in ConfirmBox.current.find_children("*", "Label", true, false):
			out += (l as Label).text + " / "
	return out


func _walk() -> Button:
	return ConfirmBox.current.find_child("WalkToPortal", true, false) as Button if ConfirmBox.is_open() else null


## 성을 진짜로 클릭
func _castle() -> void:
	ConfirmBox.close_any()
	_scene._set_zoom(_scene.ZOOMS.size() - 1)  # 먼 마을에서도 성이 화면 안에
	_scene._look_home()
	await _wait(40)
	await _click(_scene._site_pos("castle"))
	await _wait(3)


## 핀 없는 길로 성에서 n칸 나가 섬
func _stand(at: String) -> void:
	ConfirmBox.close_any()
	_map_night.pins.erase(at)
	_map_night.site = at
	_map_night.flags["seen:" + at] = true
	_scene._refresh()
	await _wait(3)


func _run() -> void:
	root.size = Vector2i(1152, 648)
	(load("res://scripts/ui/portal_map_window.gd") as GDScript).set("ring_seconds", 0.0)
	var gs: Node = root.get_node("GameState")
	OpeningCutscene.skip_next = true
	gs.start_new_run()
	gs.run.opening.skip()
	gs.run.prologue = false
	change_scene_to_file(gs.NIGHT_MAP_SCENE)
	await _wait(12)
	_scene = current_scene
	_map_night = _scene._night
	var night: NightMapLogic = _map_night
	night.siege_site = ""
	var path: Array[String] = ["w_t1", "w_t2"]
	for id: String in path:
		night.pins.erase(id)
		night.flags["seen:" + id] = true
	print("[포탈을 못 쓸 때]")
	night.site_work.set_portal_level(0)
	night.flags["base_open:w_t7"] = true
	await _stand("castle")
	await _castle()
	_check(_texts().contains("사냥을 끝내고") and not is_instance_valid(_scene._portal_map), "꺼진 포탈: 성에 서서 눌러도 귀환 창 (%s)" % _texts())
	await _stand("w_t2")
	await _castle()
	_check(_texts().contains("사냥을 끝내고") and _walk() == null, "꺼진 포탈: 성 밖에서도 귀환 창뿐")
	night.site_work.set_portal_level(1)
	night.siege_site = "w_t7"
	var old_pin: Dictionary = night.pin_at("w_t7")
	night.pins["w_t7"] = {"kind": "siege"}
	await _castle()
	_check(_texts().contains("사냥을 끝내고") and _walk() == null, "이은 마을이 모두 포위됨: 귀환 창뿐")
	night.siege_site = ""
	night.pins["w_t7"] = old_pin
	print("[성에 서서]")
	await _stand("castle")
	var clock: int = night.minutes
	await _castle()
	var map: Variant = _scene._portal_map
	_check(is_instance_valid(map) and not ConfirmBox.is_open(), "성을 누르면 바로 포탈 지도")
	if not is_instance_valid(map):
		_end(gs)
		return
	_check(map._targets.keys() == ["w_t7"] and map.here == "castle", "이은 마을만 고를 수 있고 성은 지금 자리")
	await _shot("map")
	map.close()
	await _wait(3)
	_check(not is_instance_valid(_scene._portal_map) and not night.returned and night.site == "castle" and night.minutes == clock, "닫으면 밤이 안 끝나고 성에 그대로")
	_scene._go_home()
	await _wait(2)
	_check(_texts().contains("사냥을 끝내고") and _walk() == null, "[귀환] · R은 성에서도 전처럼")
	ConfirmBox.close_any()
	await _castle()
	await _click(_scene._portal_map._site_pos("w_t7"))
	await _wait(12)
	_check(night.site == "w_t7" and night.minutes == clock and not night.returned and not is_instance_valid(_scene._portal_map), "마을을 누르면 시계가 안 흐른 채 그 마을 (%s · %d분)" % [night.site, night.minutes - clock])
	await _wait(3)
	if is_instance_valid(_scene._village_screen):
		_scene._close_portal_map(CanvasLayer.new())
	print("[이은 마을에 서서]")
	await _castle()
	_check(_texts().contains("사냥을 끝내고") and _walk() == null, "이은 마을에서는 새 줄 없음 (%s)" % _texts())
	print("[성 밖에서]")
	await _stand("w_t2")
	_scene._go_home()
	await _wait(2)
	_check(_walk() == null, "[귀환] · R에는 새 줄 없음")
	ConfirmBox.close_any()
	await _castle()
	var go: Button = _walk()
	_check(go != null and _texts().contains("사냥을 끝내고") and go.text.contains("2칸"), "성을 누르면 귀환 창 + 「%s」" % (go.text if go != null else "없음"))
	if go == null:
		_end(gs)
		return
	await _shot("walk")
	var cost: int = int(night.auto_route("castle").minutes)
	clock = night.minutes
	await _click(go.global_position + go.size / 2.0)
	_check(_scene._fly_to != "" and not ConfirmBox.is_open(), "누르면 걸어감")
	for i in 600:
		await process_frame
		if is_instance_valid(_scene._portal_map):
			break
	_check(is_instance_valid(_scene._portal_map) and night.site == "castle" and night.minutes == clock + cost and cost > 0, "성에 닿으면 포탈 지도가 저절로 (%d분 흐름)" % (night.minutes - clock))
	if is_instance_valid(_scene._portal_map):
		_scene._portal_map.close()
	await _wait(3)
	print("[가다가 돌아서면]")
	await _stand("w_t2")
	await _castle()
	_walk().pressed.emit()
	await _wait(2)
	_scene._redirect("w_t2")
	for i in 60:
		await process_frame
	_check(not is_instance_valid(_scene._portal_map) and not _scene._to_portal, "돌아서면 지도가 안 뜸")
	print("[예]")
	await _stand("w_t2")
	await _castle()
	ConfirmBox.current.close(true)
	for i in 900:
		await process_frame
		if night.returned:
			break
	_check(night.returned, "귀환 창의 [예]는 전처럼 밤을 끝냄")
	_end(gs)


func _end(gs: Node) -> void:
	gs.delete_save()
	gs.clear_suspend()
	print("결과: %s (실패 %d)" % ["통과" if _failures == 0 else "실패", _failures])
	quit(1 if _failures > 0 else 0)
