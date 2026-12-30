extends SceneTree
## 8일 낮 「금니 바르그」 (LateScenes._varg): 말 탄 채 기다림 · 금화 · 토빈 앞을 막는 세바스 · 회상 · 문 안의 미라벨 · 고르기 셋 · 건너뛰기.
## 핑계 셋 · 첫 출정이 늦은 판 · 안 나간 판 · 커진 집과 빽빽한 영지까지. 실행: Godot --path . --script res://tests/ui_varg_visit_click.gd [-- --snap=<폴더>]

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


func _open(scene: TerritoryScene, run: RunState) -> MapCutscene:
	run.field_flags.erase("late:varg")
	run.field_flags.erase("varg_coin")
	run.field_flags.merge({"lie:day": scene.terr.day, "lie:scene": "late:varg", "lie:open": true}, true)
	scene.refresh()
	await _frames(2)
	LieUi.open(scene)
	await process_frame
	return scene.map_scene


## 끝까지 보며 본 것을 모음. how = 고를 단추
func _play(scene: TerritoryScene, run: RunState, tag: String, how: String) -> Dictionary:
	var cut: MapCutscene = await _open(scene, run)
	var got: Dictionary = {"said": PackedStringArray(), "inside": true, "between": false, "same": false, "memory": false, "coin_to": "", "door": 0, "ride": false}
	var seen: Dictionary = {}
	var before: Dictionary = {}
	Engine.time_scale = 6.0
	while is_instance_valid(cut) and not cut._done:
		var recall: bool = not cut._present.is_empty()
		if recall and cut._actors.has("mirabel") and (cut._actors.mirabel.cell as Vector2).y > scene.terr.castle_center().y + 0.5 and not seen.has("memory"):
			seen["memory"] = true
			got.memory = cut._veil.visible and cut._actors.has("man") and not cut._actors.has("varg")
			before = cut._present.actors.duplicate(true)
			await _snap("%s_memory" % tag)
		if not recall and not before.is_empty() and not seen.has("back"):
			seen["back"] = true
			got.same = ["varg", "sebas", "tobin"].all(func(id: String) -> bool: return cut._actors[id].cell == before[id].cell) and cut._coin.from == "varg"
		if not recall and cut._actors.has("mirabel"):
			got.inside = false
		if not cut._roll.is_empty() and cut._cart.art == "varg_ride_":
			got.ride = true
			var part: String = "off" if cut._cart.flip else "in"
			if float(cut._roll.t) > 1.4 and not seen.has(part):
				seen[part] = true
				await _snap("%s_ride_%s" % [tag, part])
		if String(cut._coin.get("to", "")) == "tobin" and not bool(cut._coin.loop):
			got.coin_to = "tobin"
			if float(cut._coin.t) > 0.4 and not seen.has("toss"):
				seen["toss"] = true
				await _snap("%s_toss" % tag)
		if String(cut._coin.get("to", "")) == "varg" and not bool(cut._coin.loop):
			got.coin_to = "varg"
		var b: Button = cut.find_child(how, true, false) as Button
		if b != null and not b.is_queued_for_deletion() and b.is_visible_in_tree():
			got.door = int(cut._house.get("open", 0))
			await create_timer(1.5).timeout
			await _snap("%s_choice" % tag)
			b.pressed.emit()
			await process_frame
			continue
		if not cut._say.is_empty() and String(cut._say.text) != "":
			var line: String = "%s: %s" % [cut._say.who, cut._say.text]
			if not (got.said as PackedStringArray).has(line):
				got.said.append(line)
				cut._shown = 999.0
				if line.contains("저희 목수입니다"):
					var x: Callable = func(id: String) -> float: return (cut._actors[id].cell as Vector2).x
					got.between = x.call("varg") < x.call("sebas") and x.call("sebas") < x.call("tobin")
				await _frames(2)
				await _snap("%s_%02d" % [tag, got.said.size()])
			cut._advance_say()
		await process_frame
	Engine.time_scale = 1.0
	await _frames(4)
	got["text"] = "\n".join(got.said as PackedStringArray)
	return got


## 건너뛰기: 고르기에서 멈추고, 고른 뒤에는 끝까지
func _skip(scene: TerritoryScene, run: RunState, how: String) -> bool:
	var cut: MapCutscene = await _open(scene, run)
	cut.skip()
	await _frames(2)
	var b: Button = cut.find_child(how, true, false) as Button
	if b == null or run.field_flags.has("late:varg"):
		return false
	cut.skip()  # 고르기는 못 건너뜀
	await _frames(2)
	if not is_instance_valid(scene.map_scene):
		return false
	b.pressed.emit()
	await _frames(2)
	if is_instance_valid(scene.map_scene):
		scene.map_scene.skip()
	await _frames(3)
	return not is_instance_valid(scene.map_scene) and String(run.field_flags.get("varg_coin", "")) == how.trim_prefix("Late_") and scene.people.visible


func _words(scene: TerritoryScene, run: RunState) -> String:
	var maker := LateScenes.new(scene, scene.terr)
	return "\n".join(maker.late("varg").steps.filter(func(s: Dictionary) -> bool: return String(s.do) == "say").map(func(s: Dictionary) -> String: return String(s.text)))


func _run() -> void:
	root.size = Vector2i(1152, 648)
	var gs: Node = root.get_node("GameState")
	gs.start_test_run("res://data/run/test_mid_day6.json")
	var run: RunState = gs.run
	run.opening.skip()
	run.night_index += 1
	var t: TerritoryLogic = run.territory
	t.day = 8
	t.minute = 360
	t.gate.applicants.clear()
	run.field_flags.merge({"alibi": "sick", Flags.FIRST_OUT: 1}, true)
	change_scene_to_file(gs.TERRITORY_SCENE)
	await _frames(12)
	var scene := current_scene as TerritoryScene
	t = scene.terr
	t.day = 8
	gs.guide_set_on(false)
	scene.day_speed = 0
	scene.report_box.visible = false
	if is_instance_valid(scene.talk):
		scene.talk.get_parent().queue_free()
		scene.talk = null
	var home: Vector2 = t.castle_center()
	var crowded: Dictionary = {}  # 치워 둔 건물 → 제자리
	var yard := Rect2(home + Vector2(-13, 2.5), Vector2(22, 8))
	for b: Dictionary in t.buildings:
		if Rect2(b.pos, TerritoryLogic.building_data(b.id).size).intersects(yard):
			crowded[int(b.uid)] = b.pos
			b.pos = Vector2i.ONE
	t.logistics.dirty = true
	run.field_flags.merge({"lie:day": 8, "lie:scene": "late:varg", "lie:open": true}, true)
	scene.refresh()
	scene.grid_view.focus_cell(home + Vector2(-4, 3))
	await _frames(4)
	var wait: Array[Dictionary] = LieUi.visitors(t)
	_check(wait.size() == 1 and (wait[0].cell as Vector2).x < home.x - 6.0 and scene.people._bodies.has(LieUi.VISIT_KEY), "열기 전: 마을 왼쪽에서 말을 탄 채 기다림")
	await _snap("wait")
	var zoom: float = scene.grid_view.zoom_px
	var got: Dictionary = await _play(scene, run, "open", "Late_asked")
	_check(got.ride and got.between, "말을 타고 옴 · 세바스가 바르그와 토빈 사이에")
	_check(got.memory and got.same, "회상이 나왔다가 서 있던 자리 그대로 돌아옴")
	_check(got.coin_to == "tobin" and got.inside and got.door == HouseLife.WIDE, "금화는 토빈의 손에, 미라벨은 문 안에서만")
	_check(got.text.contains("첫날 밤에 저 녀석을") and got.text.contains("그날 밤 「열이 나서 누워 있었다」고") and got.text.contains("누워 계시라고") and got.text.contains("내가 직접 돌려줄 거야") and got.text.contains("집으로 돌려보냈답니다"), "대사: 첫날 나간 판 · 열")
	_check(is_equal_approx(scene.grid_view.zoom_px, zoom) and scene.sky_at < 0.0 and scene.people.visible and run.field_flags.varg_coin == "asked", "지도 배율 · 하늘 · 영지민이 돌아옴, 고른 것이 남음")
	# 커진 집 + 빽빽한 영지 + 첫 출정이 늦은 판
	for uid: int in crowded:
		t.by_uid(uid).pos = crowded[uid]
	t.stage = 2
	t.logistics.dirty = true
	run.field_flags.merge({"alibi": "pray", Flags.FIRST_OUT: 2}, true)
	got = await _play(scene, run, "castle", "Late_back")
	_check(got.between and got.inside and got.coin_to == "varg" and got.memory and got.same, "커진 집 · 막힌 자리에서도, 금화를 돌려줌")
	_check(not got.text.contains("첫날 밤에") and got.text.contains("밤에 저 녀석을") and got.text.contains("첫날 밤 「밤새 기도했다」고") and got.text.contains("꼭 그러시라고") and not got.text.contains("이 금화는"), "대사: 늦게 나간 판 · 기도")
	run.field_flags["alibi"] = "sleep"
	_check(_words(scene, run).contains("「일찍 잠들었다」고 하셨다면서"), "대사: 잠")
	for key: String in run.field_flags.keys():
		if key == Flags.FIRST_OUT or key.begins_with(Flags.SHOWN):
			run.field_flags.erase(key)
	var quiet: String = _words(scene, run)
	_check(not quiet.contains("재미있는 걸") and not quiet.contains("나를 본 사람") and quiet.contains("빈손으로 돌아왔더군"), "안 나간 판: 지켜본 이야기가 없음")
	run.field_flags[Flags.FIRST_OUT] = 1
	for how: String in ["Late_back", "Late_kept", "Late_asked"]:
		_check(await _skip(scene, run, how), "건너뛰기: " + how)
	gs.delete_save()
	print("\n결과: %s (실패 %d)" % ["통과" if _failures == 0 else "실패", _failures])
	quit(1 if _failures > 0 else 0)
