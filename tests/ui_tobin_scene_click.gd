extends SceneTree
## 새 게임 처음의 지도 위 연출 「지하의 토빈」 (tobin_arrival.tres): 마을 도착 · 지하실 · 작업장의 새벽 → 1일.
## 끝까지 볼 때와 건너뛸 때가 똑같이 끝나는지, 지하실이 잠긴 채인지. 화면이 있으면 장면을 찍음 (-- --snap=폴더)
## 실행: Godot --headless --path . --script res://tests/ui_tobin_scene_click.gd

var _failures: int = 0
var _snap_dir: String = ""


func _init() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--snap="):
			_snap_dir = arg.trim_prefix("--snap=")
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


func _enter() -> TerritoryScene:
	var gs: Node = root.get_node("GameState")
	gs.start_new_run()
	change_scene_to_file(gs.TERRITORY_SCENE)
	await _frames(8)
	return current_scene as TerritoryScene


## 1일이 시작된 모습 (끝까지 본 판 · 건너뛴 판이 같아야 함)
func _day_one(scene: TerritoryScene) -> Array:
	var grid: GridView = scene.grid_view
	return [scene.terr.day, scene.terr.minute, scene.minute, scene.in_cellar, grid.visible, scene.cellar.visible, scene.people.visible, scene.ui_root.visible, scene.terr.research.open,
		scene.terr.research.visited, scene.cellar.show_desk, scene.cellar.show_sebas, scene.cellar.actors, scene.cellar.props, scene.cellar.zoom_px, scene.cellar.tone, grid.origin, grid.zoom_px, is_instance_valid(scene.talk),
		scene.terr.book.people.map(func(p: Dictionary) -> Array: return [p.name, int(p.get("stand", 0)), int(p.home)])]


func _run() -> void:
	root.size = Vector2i(1152, 648)
	var gs: Node = root.get_node("GameState")
	print("[끝까지 보기]")
	var scene: TerritoryScene = await _enter()
	var cut: MapCutscene = scene.map_scene
	_check(is_instance_valid(cut) and cut.data.id == "tobin_arrival" and scene.cutscene == null and not is_instance_valid(scene.talk), "새 게임 → 지도 위 연출 (글 장면 · 대화창 없음)")
	_check(not scene.ui_root.visible and not scene.people.visible, "자원 바 · 할 일 · 영지민이 안 보임")
	var minute: float = scene.minute
	Engine.time_scale = 6.0
	var said: PackedStringArray = []
	var shown: Dictionary = {}  # 본 것
	var heard: Dictionary = {}
	for i in 20000:
		if not is_instance_valid(cut) or cut._done:
			break
		heard = cut.sounds.played
		var cell: Dictionary = scene.cellar.actors
		if not cut._roll.is_empty():
			shown["roll"] = shown.get("roll", true) and cut.sounds.playing.has("cart_wheels")
			if cut._roll.t > 3.0 and not shown.has("snap_cart"):
				shown["snap_cart"] = true
				await _snap("01_cart")
		if not cut._hop.is_empty() and String(cut._hop.id) == "mirabel" and not shown.has("shake_off"):
			shown["shake_off"] = (cut._hop.to as Vector2).x > (cut._hop.from as Vector2).x
			await _snap("shake_off")
		if cell.has("tobin") and (cell.tobin as Dictionary).has("pose") and String(cell.tobin.pose[0]) == "tobin_hold":
			shown["hold"] = shown.get("hold", true) and bool(cell.mirabel.get("hide", false))
		if not cut._say.is_empty():
			var text: String = String(cut._say.text)
			if said.is_empty() or said[-1] != text:
				said.append(text)
				if text.begins_with("전 주인은") or text.begins_with("이 목숨"):
					for id: String in ["sebas", "mirabel"]:  # 계단 위가 아니라 바닥: 영주 집 발자리 아래
						shown["ground_" + id + text.left(2)] = (cut._actors[id].cell as Vector2).y - scene.terr.castle_center().y > 4.0
				if text.begins_with("전 주인은"):
					shown["wheels_stop"] = not cut.sounds.playing.has("cart_wheels")
				if text.contains("야식이"):
					shown["both_look"] = (cell.sebas.cell as Vector2).x < (cell.tobin.cell as Vector2).x and (cell.sebas.dir as Vector2).x > 0.0 and (cell.mirabel.cell as Vector2).x > (cell.tobin.cell as Vector2).x and (cell.mirabel.dir as Vector2).x < 0.0
				if text.contains("피보다 일손"):
					shown["whisper"] = (cell.sebas.cell as Vector2).distance_to(cell.mirabel.cell) < 0.8
				cut._shown = 999.0
				await _frames(2)
				await _snap("say_%02d" % said.size())
			cut._advance_say()
		await process_frame
	Engine.time_scale = 1.0
	await _frames(4)
	_check(shown.get("roll", false) and shown.get("wheels_stop", false), "마차가 굴러 들어오는 동안만 바퀴 소리")
	_check(heard == {"cart_wheels": 1, "chain_drag": 1, "chain_open": 1}, "바퀴 · 쇠사슬 · 철컥이 한 번씩 (%s)" % heard)
	_check(["전 ", "이 "].all(func(k: String) -> bool: return shown.get("ground_sebas" + k, false) and shown.get("ground_mirabel" + k, false)), "밤 · 새벽 둘 다 집 앞 바닥에 섬")
	_check(shown.get("both_look", false), "지하실: 양옆에서 둘 다 토빈을 봄")
	_check(shown.get("whisper", false), "귓속말은 바짝 붙어서")
	_check(shown.get("hold", false), "손을 잡은 그림이 나오는 동안 따로 선 미라벨은 숨음")
	_check(shown.get("shake_off", false), "미라벨이 물러나며 뿌리침")
	_check(said.size() == 16 and "\n".join(said).contains("금니 한 사람들한테 걸렸어요") and "\n".join(said).contains("그 댁 막내따님도 미라벨입니다"), "대사 %d줄 · 토빈이 왜 갇혔는지 · 이름이 같은 까닭" % said.size())
	_check(is_equal_approx(scene.minute, minute), "연출 동안 시계가 멈춤")
	var full: Array = _day_one(scene)
	_check(is_instance_valid(scene.talk) and scene.terr.day == 1 and scene.terr.minute == 0 and not scene.terr.research.open and not scene.in_cellar and scene.ui_root.visible, "1일 06:00 · 세바스 대화창 · 지하실은 아직 잠김")
	var tobin: Dictionary = scene.terr.book.people[0]
	_check(String(tobin.name) == "토빈" and int(tobin.id) == PixelArt.TOBIN_ID and PixelArt.servant(int(tobin.id), String(tobin.gender)) == PixelArt.character("tobin"), "영지의 토빈 = 연출의 토빈 그림")
	_check(PixelArt.walk_sheet(PixelArt.character("tobin")) != null and scene.terr.book.years_text(tobin) == "42세" and PixelArt.servant_art(2, "m") != "tobin" and PixelArt.servant_art(1, "f") != "tobin", "걷는 그림 · 42세 그대로 · 다른 영지민은 그대로")
	await _snap("day_one")
	gs.end_run()
	print("[건너뛰기]")
	for at: String in ["처음", "지하실"]:
		scene = await _enter()
		cut = scene.map_scene
		if at == "지하실":
			Engine.time_scale = 6.0
			for i in 4000:
				if cut._view == "cellar" and not cut._say.is_empty():
					break
				cut._advance_say()
				await process_frame
			Engine.time_scale = 1.0
			_check(scene.cellar.visible and not scene.terr.research.open, "(준비) 잠긴 지하실이 보이기만 함")
		var e := InputEventKey.new()
		e.keycode = KEY_ESCAPE
		e.physical_keycode = KEY_ESCAPE
		e.pressed = true
		Input.parse_input_event(e)
		var gone: MapCutscene = cut
		await _frames(4)
		_check(not is_instance_valid(gone) or gone.sounds.playing.is_empty(), "%s에서 건너뛰면 소리도 멎음" % at)
		var same: Array = _day_one(scene)
		_check(same == full, "%s에서 Esc → 끝까지 본 것과 똑같은 1일%s" % [at, "" if same == full else " (%s / %s)" % [same, full]])
		gs.end_run()
	gs.delete_save()
	print("\n결과: %s (실패 %d)" % ["통과" if _failures == 0 else "실패", _failures])
	quit(1 if _failures > 0 else 0)
