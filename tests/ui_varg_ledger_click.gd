extends SceneTree
## 11일 밤 「금니의 장부」 (LedgerScene · CampCutscene): 밤 지도 위의 야영지. 8일의 대답 넷 · 카스가 없는 판 · 동료가 없는 판 · 다섯 · 건너뛰기.
## 실행: Godot --path . --script res://tests/ui_varg_ledger_click.gd [-- --snap=<폴더>]

var _failures: int = 0
var _snap_dir: String = ""


func _init() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--snap="):
			_snap_dir = arg.trim_prefix("--snap=")
	create_timer(60.0, true, false, true).timeout.connect(func() -> void:
		print("  FAIL 시간 초과 (60초)")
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


func _open(map: Node, run: RunState, coin: String, mates: Array) -> CampCutscene:
	run.field_flags.erase(Flags.VARG_COIN)
	if coin != "":
		run.field_flags[Flags.VARG_COIN] = coin
	var night: NightMapLogic = map._night
	var party: Array[String] = ["lord"]
	for h: Dictionary in run.hunter_list:
		if mates.has(String(h.named)):
			party.append(String(h.id))
	night.party_ids = party
	night.story_pending = NightMapLogic.VARG_LEDGER
	map._play_pending_story()
	await process_frame
	return map.find_child("NightStory", true, false) as CampCutscene


## 끝까지 보며 본 것을 모음. shots = {이 말이 다 나왔을 때: 사진 이름}
func _play(map: Node, run: RunState, tag: String, coin: String, mates: Array, shots: Dictionary = {}) -> Dictionary:
	var cut: CampCutscene = await _open(map, run, coin, mates)
	var got: Dictionary = {"text": "", "coin": false, "landed": false, "book": false, "fell": false, "still": false, "same": false, "fits": true, "clear": true, "near": 0, "covered": true}
	var before: Dictionary = {}
	var seen: Dictionary = {}
	Engine.time_scale = 6.0
	while is_instance_valid(cut) and not cut._done:
		if not cut._coin.is_empty():
			got.coin = true
			got.landed = got.landed or (cut._coin.to == "varg" and float(cut._coin.t) >= float(cut._coin.sec))
			if float(cut._coin.t) > 0.3 and not seen.has("coin"):
				seen["coin"] = true
				await _snap("%s_coin" % tag)
		if bool((cut._actors.get("mirabel", {}) as Dictionary).get("book", false)):
			got.book = true
			got.fell = got.fell or float(cut._actors.varg.lean) >= 1.4
		if not cut._still.is_empty():
			if before.is_empty():
				before = cut._actors.duplicate(true)
			if float(cut._still.t) > 1.6 and not seen.has("still"):
				seen["still"] = true
				got.still = true
				await _snap("%s_still" % tag)
		elif not before.is_empty() and not seen.has("back"):
			seen["back"] = true
			got.same = before.keys().all(func(id: String) -> bool: return cut._actors[id].cell == before[id].cell)
		if not cut._paper.is_empty():
			var r: Rect2 = cut.paper_rect()
			got.clear = got.clear and r.end.y + 12.0 <= DialogBox.box_rect(cut.size).position.y and r.position.y >= DialogBox.BAR_H
			for n in (cut._paper.lines as Array).size():
				got.fits = got.fits and ThemeDB.fallback_font.get_string_size(String(cut._paper.lines[n]), HORIZONTAL_ALIGNMENT_LEFT, -1, 27 if cut._paper.kid and n == 0 else 19).x < CampCutscene.PAPER_W - 56.0
			for n in (cut._paper.note as Array).size():
				got.fits = got.fits and ThemeDB.fallback_font.get_string_size(String(cut._paper.note[n]), HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x + 40.0 + n * 14.0 < CampCutscene.PAPER_W - 40.0
		if not cut._say.is_empty():
			var line: String = "%s: %s\n" % [cut._say.who, cut._say.text]
			if not (got.text as String).contains(line):
				got.text += line
				if String(cut._say.text).contains("같이 가자"):
					got.near = cut._actors.keys().filter(func(id: String) -> bool: return id != "mirabel" and id != "varg" and (cut._actors[id].cell as Vector2).distance_to(cut._actors.mirabel.cell) < 4.0).size()
				for word: String in shots:
					if String(cut._say.text).contains(word):
						cut._shown = 999.0
						await create_timer(3.0).timeout
						await _snap("%s_%s" % [tag, shots[word]])
			if is_instance_valid(cut) and not cut._say.is_empty():
				cut._shown = 999.0
				cut._advance_say()
		await process_frame
	Engine.time_scale = 1.0
	await _frames(3)
	return got


func _run() -> void:
	await process_frame
	root.size = Vector2i(1152, 648)
	var gs: Node = root.get_node("GameState")
	OpeningCutscene.skip_next = true
	gs.start_new_run()
	var run: RunState = gs.run
	run.opening.skip()
	run.prologue = false
	for h: Array in [["하겐", "h_bram"], ["세라", "h_sera"], ["카스", "h_kas"], ["브란", "h_brann"], ["엘린", "h_elin"]]:
		if not run.has_named(h[1]):
			run.add_hunter(4, "", h[0], h[1])
	gs.guide_set_on(false)
	change_scene_to_file(gs.NIGHT_MAP_SCENE)
	await _frames(12)
	var map: Node = current_scene
	while is_instance_valid(map._story_layer):
		map._story_layer.queue_free()
		await _frames(2)
	var night: NightMapLogic = map._night
	night.day = 11
	var minute: int = night.minutes
	run.field_flags[Flags.AUDIT7 + "lamp"] = true
	run.field_flags[Flags.AUDIT7 + "asked"] = true
	var flags: Dictionary = run.field_flags.duplicate(true)
	print("[견본: 물어본 판 · 카스와 하겐]")
	var got: Dictionary = await _play(map, run, "a", "asked", ["h_bram", "h_kas"], {"값을 잘못": "camp", "다치신": "sebas", "정말이었네": "row1", "값이 비어": "book", "우리 집이잖아": "bill1", "남작이야": "baron", "사는 마을은": "land", "뺏길까": "note", "가르친": "sign", "서명을 해": "turn", "혼자서요": "alone", "데려가": "join"})
	_check(got.coin and got.landed and got.book and got.fell, "금화가 바르그의 손에 · 장부를 건넨 뒤 쓰러짐")
	_check(got.fits and got.clear, "장부 · 영수증 글이 칸 안에, 대화창과 안 겹침")
	_check(got.still and got.same, "손 인사 그림이 나왔다가 서 있던 자리 그대로")
	_check(got.text.contains("h_kas: 우리도 데려가.") and got.text.contains("정말이었네") and got.near == 2, "카스가 읽음 · 둘이 미라벨 곁에")
	_check(got.text.contains("우리 달이었어") and got.text.contains("잔을 내려놓더라") and got.text.count("뺏길까") == 1, "7일에 본 것 · 혼자 쳐들어온 까닭 한 번")
	_check(not got.text.contains("성문") and not got.text.contains("열었"), "성문 이야기는 안 나옴")
	flags[Flags.VARG_COIN] = "asked"
	_check(map.find_child("NightStory", true, false) == null and night.story_pending == "" and night.minutes == minute and run.field_flags == flags, "밤 지도로 돌아옴 (시계 · 깃발 그대로)")
	print("[돌려준 판 · 카스 없이 둘]")
	run.field_flags.erase(Flags.AUDIT7 + "lamp")
	run.field_flags.erase(Flags.AUDIT7 + "asked")
	got = await _play(map, run, "b", "back", ["h_sera", "h_elin"], {"값이 빈": "book"})
	_check(not got.coin and got.text.contains("안 판다고 했잖아.") and got.text.contains("이걸 가져가시오") and got.text.contains("자기 값부터") and got.text.contains("h_sera: 우리도 데려가세요."), "금화를 안 던짐 · 세라가 읽음")
	_check(not got.text.contains("우리 달이었어") and not got.text.contains("잔을 내려놓더라"), "7일에 못 본 것은 안 말함")
	print("[받은 판 · 다섯]")
	got = await _play(map, run, "c", "kept", ["h_bram", "h_sera", "h_kas", "h_brann", "h_elin"], {"값을 잘못": "camp", "데려가": "join"})
	_check(got.coin and got.text.contains("이거 돌려주러") and got.text.contains("자기 값부터") and got.near == 5, "금화를 돌려줌 · 다섯이 곁에 (%d)" % got.near)
	print("[8일을 못 본 판 · 동료 없음]")
	got = await _play(map, run, "d", "", [], {"값을 잘못": "camp", "데려가": "join"})
	_check(not got.coin and got.text.contains("우리 마을은 못 줘.") and got.text.contains("sebas: 저도 데려가 주십시오.") and got.text.contains("이번엔 같이 가자") and got.near == 1, "세바스가 읽고 곁에 섬")
	print("[건너뛰기]")
	flags = run.field_flags.duplicate(true)
	var cut: CampCutscene = await _open(map, run, "", ["h_kas"])
	await _frames(20)
	_check(map._scene_up(), "보는 동안 뒤 지도가 멈춤")
	cut.skip()
	await _frames(3)
	_check(not is_instance_valid(cut) and night.story_pending == "" and night.minutes == minute and run.field_flags == flags, "건너뛰어도 똑같이 돌아옴")
	gs.delete_save()
	print("\n결과: %s (실패 %d)" % ["통과" if _failures == 0 else "실패", _failures])
	quit(1 if _failures > 0 else 0)
