extends SceneTree
## 7일 「남작의 방문」 (BaronAuditScene): 저녁에 마차 · 바람 · 그림자, 모두 잠든 뒤 엿듣기와 떠나는 마차. 밤 고르기 세 갈래와 점수는 ui_baron_click.
## 바르그를 이미 이긴 판 · 커진 집 · 막힌 자리 · 건너뛰기까지. 실행: Godot --path . --script res://tests/ui_baron_visit_click.gd [-- --snap=<폴더>]

var _failures: int = 0
var _snap_dir: String = ""


func _init() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--snap="):
			_snap_dir = arg.trim_prefix("--snap=")
	create_timer(100.0, true, false, true).timeout.connect(func() -> void:
		print("  FAIL 시간 초과 (100초)")
		quit(2))
	_run.call_deferred()


func _check(ok: bool, text: String) -> void:
	print("  %s %s" % ["ok  " if ok else "FAIL", text])
	if not ok:
		_failures += 1


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _snap(file: String) -> void:
	if _snap_dir == "" or DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/%s.png" % [_snap_dir, file])


## 연출을 넘기며 본 것을 모음. 고르기는 신분 확인 첫 답 → 일찍 잔다
func _play(scene: TerritoryScene, tag: String) -> Dictionary:
	var cut: MapCutscene = scene.map_scene
	var got: Dictionary = {"said": PackedStringArray(), "shade": 0.0, "shade_end": 1.0, "hides": true, "cart": false, "luka": 1.0, "steady": true, "blocked": false}
	Engine.time_scale = 6.0
	var seen: Dictionary = {}
	while is_instance_valid(cut) and not cut._done:
		for name: String in ["Identity_*", "NightRest", "PanelNext"]:
			var b: Button = cut.find_child(name, true, false) as Button
			if b != null and not b.is_queued_for_deletion() and b.is_visible_in_tree():
				b.pressed.emit()
				await process_frame
				break
		if not is_instance_valid(cut):
			break
		var k: float = float(cut._shade.get("k", 0.0))
		got.shade = maxf(got.shade, k)
		if k >= 1.0 and not seen.has("shade"):
			seen["shade"] = true
			await _snap("%s_shade" % tag)
		if not cut._wind.is_empty() and float(cut._wind.t) > 0.8 and not seen.has("wind"):
			seen["wind"] = true
			await _snap("%s_wind" % tag)
		if not cut._roll.is_empty() and cut._cart.get("art", "") == "baron_":
			got.cart = true
			if cut._roll.even and float(cut._roll.t) > 2.6 and not seen.has("leaves"):
				seen["leaves"] = true
				await _snap("%s_leaves" % tag)
			if cut._roll.even and cut._actors.has("mirabel"):
				got.hides = false
		if cut._actors.has("luka") and cut._actors.luka.has("lamp"):
			got.luka = minf(got.luka, float(cut._actors.luka.lamp))
		if cut._actors.has("baron") and not bool(cut._actors.baron.get("gate_lamp", false)):
			got.steady = false
		if not cut._say.is_empty():
			var line: String = "%s: %s" % [cut._say.who, cut._say.text]
			if not (got.said as PackedStringArray).has(line):
				got.said.append(line)
				cut._shown = 999.0
				if line.contains("등을 조금만"):  # 등과 미라벨 사이
					var s: Vector2 = cut._actors.sebas.cell
					var m: Vector2 = cut._actors.mirabel.cell
					var b2: Vector2 = cut._actors.baron.cell
					got.blocked = s.distance_to(m) < 1.3 and s.distance_to(b2) < 1.8
				if line.contains("장부에 오르면") or line.contains("그 아가씨는"):
					got.hides = got.hides and not cut._actors.has("mirabel")
					got["door"] = int(cut._house.get("open", 0))
				await _frames(2)
				await _snap("%s_%02d" % [tag, got.said.size()])
			got.shade_end = float(cut._shade.get("k", 0.0)) if line.contains("이런, 실례했소") else got.shade_end
			if not is_instance_valid(cut._box):
				cut._advance_say()
		await process_frame
	Engine.time_scale = 1.0
	await _frames(4)
	return got


func _audit(scene: TerritoryScene, tag: String) -> Dictionary:
	scene.terr.audit.result = {}
	scene.first_ui.show_audit(func() -> void: pass)
	await process_frame
	return await _play(scene, tag)


func _run() -> void:
	root.size = Vector2i(1152, 648)
	var gs: Node = root.get_node("GameState")
	gs.start_test_run("res://data/run/test_mid_day6.json")
	var run: RunState = gs.run
	run.opening.skip()
	run.night_index += 1
	var t: TerritoryLogic = run.territory
	t.day = 7
	t.minute = 700
	t.first_days = true
	t.audit.ledger_told = true
	t.audit.envoy_choice = "polite"
	t.gate.applicants.clear()
	change_scene_to_file(gs.TERRITORY_SCENE)
	await _frames(12)
	var scene := current_scene as TerritoryScene
	t = scene.terr
	gs.guide_set_on(false)
	scene.day_speed = 0
	scene.report_box.visible = false
	if is_instance_valid(scene.talk):
		scene.talk.get_parent().queue_free()
		scene.talk = null
	t.dusk_day = 7
	# 먼저 집 앞이 빈 영지에서, 나중에 빽빽한 영지에서
	var home: Vector2 = t.castle_center()
	var crowded: Dictionary = {}  # 치워 둔 건물 → 제자리
	var yard := Rect2(home + Vector2(-13, 2.5), Vector2(22, 8))
	for b: Dictionary in t.buildings:
		if Rect2(b.pos, TerritoryLogic.building_data(b.id).size).intersects(yard):
			crowded[int(b.uid)] = b.pos
			b.pos = Vector2i.ONE
	t.logistics.dirty = true
	scene.refresh()
	var zoom: float = scene.grid_view.zoom_px
	var worry: int = t.suspicion
	var got: Dictionary = await _audit(scene, "visit")
	var all: String = "\n".join(got.said as PackedStringArray)
	_check(got.cart and got.steady and got.luka == 0.0, "남작의 마차가 굴러오고, 루카의 등불만 꺼짐")
	_check(got.shade >= 1.0 and got.shade_end == 0.0 and got.blocked, "그림자가 드러났다가 세바스가 막으면 사라짐 (%.1f → %.1f)" % [got.shade, got.shade_end])
	_check(all.contains("저건 우리 집 성문에") and all.contains("따뜻해 보여서요") and all.find("장부부터 봅시다") < all.find("서류상 미라벨"), "방문이 끝나고 신분 확인으로")
	_check(got.get("door", 0) == HouseLife.HALF and got.hides, "엿듣는 동안은 문틈에만, 마차가 떠난 뒤에 나옴")
	_check(all.contains("잉크가 마르기 전에 되찾아야") and all.contains("걸음 빠른 놈들부터") and all.contains("꼭 찾아올 거야"), "선발대를 보내라는 말 · 끝의 다짐")
	_check(not is_instance_valid(scene.map_scene) and scene.people.visible and is_equal_approx(scene.grid_view.zoom_px, zoom) and scene.sky_at < 0.0, "지도 배율 · 하늘 · 영지민이 돌아옴")
	_check(t.suspicion == worry, "의심은 안 바뀜")
	# 바르그를 이미 이김 + 커진 집 + 마차와 사람이 설 자리에 건물
	run.field_flags[Flags.GATE + "east"] = true
	t.stage = 2
	for uid: int in crowded:
		t.by_uid(uid).pos = crowded[uid]
	for off: Vector2 in [Vector2(-9, 5), Vector2(-2, 5), Vector2(1, 5), Vector2(4, 5)]:
		t.buildings.append({"id": "hovel", "pos": Vector2i(home + off), "uid": 9000 + t.buildings.size(), "days_left": 0, "assigned": "", "level": 1, "upgrading": false})
	t.logistics.dirty = true
	scene.refresh()
	got = await _audit(scene, "castle")
	all = "\n".join(got.said as PackedStringArray)
	_check(not all.contains("잉크가") and not all.contains("큰길에 전해라") and all.contains("눈은 안 그랬어") and all.contains("꼭 찾아올 거야"), "바르그를 이긴 판에는 선발대 이야기가 없음")
	_check(got.get("door", 0) == 0 and got.hides and got.shade >= 1.0, "커진 집 · 막힌 자리에서도 끝까지")
	# 건너뛰기: 고르기만 남고 끝은 같음
	t.audit.result = {}
	scene.first_ui.show_audit(func() -> void: pass)
	await _frames(2)
	for i in 40:
		if not is_instance_valid(scene.map_scene):
			break
		scene.map_scene.skip()
		for name: String in ["Identity_*", "NightRest", "PanelNext"]:
			var b: Button = scene.map_scene.find_child(name, true, false) as Button if is_instance_valid(scene.map_scene) else null
			if b != null and not b.is_queued_for_deletion():
				b.pressed.emit()
				break
		await _frames(2)
	_check(not is_instance_valid(scene.map_scene) and scene.audit_stay(), "건너뛰어도 손님이 묵는 밤으로")
	gs.delete_save()
	print("\n결과: %s (실패 %d)" % ["통과" if _failures == 0 else "실패", _failures])
	quit(1 if _failures > 0 else 0)
