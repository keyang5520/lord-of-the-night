extends SceneTree
## 1막 컷신 일곱의 소리와 음악 (SceneCue): 대사마다 어떤 곡이 얼마나 크게 나나 · 효과음이 제 수만큼 · 콰쾅이 글자와 같이 · 건너뛰면 멎고 원래 음악.
## 표는 docs/plan/sound.md. 실행: Godot --headless --path . --script res://tests/ui_cutscene_sound_click.gd (창으로 켜면 진짜 소리까지)

const PICKS: Array[String] = ["Identity_*", "PanelNext", "NightDine", "Alibi_sick", "Answer", "BaronSafe", "Late_back", "EndingChoice_jailed"]

var _failures: int = 0
var gs: Node


func _init() -> void:
	create_timer(240.0, true, false, true).timeout.connect(func() -> void:
		print("  FAIL 시간 초과")
		quit(2))
	_run.call_deferred()


func _check(ok: bool, text: String) -> void:
	print("  %s %s" % ["ok  " if ok else "FAIL", text])
	if not ok:
		_failures += 1


func _frames(n: int) -> void:
	for i in n:
		await process_frame


## 이 연출이 지금 부탁한 음악: "night 0.15" · "quiet" · "" (안 정함)
func _tune(cut: MapCutscene) -> String:
	for h: Dictionary in gs.music._held:
		if h.who == cut:
			return "quiet" if String(h.id) == Music.QUIET or float(h.level) == 0.0 else "%s %s" % [h.id, h.level]
	return ""


## 끝까지 보며: tunes 대사 → 음악, lines 순서대로, heard 난 소리, booms 콰쾅이 터진 때 (연출의 초), shown 붉은 줄 · 흔들림이 나온 때
func _watch(cut: MapCutscene) -> Dictionary:
	var got: Dictionary = {"tunes": {}, "first": "", "heard": {}, "booms": [], "shown": [], "early": true, "loops": true}
	var twists: Array = []
	var red: String = ""
	var shook: bool = false
	Engine.time_scale = 8.0 if cut is CampCutscene else 20.0  # 콰쾅을 재는 장면은 천천히
	while is_instance_valid(cut) and not cut._done:
		if got.first == "" and cut.step >= 0:
			got.first = _tune(cut)
		for name: String in PICKS:
			var b: Button = cut.find_child(name, true, false) as Button
			if b != null and not b.is_queued_for_deletion() and b.is_visible_in_tree():
				b.pressed.emit()
				await process_frame
				break
		if not is_instance_valid(cut) or cut._done:
			break
		got.heard = cut.sounds.played.duplicate()
		for id: String in SceneCue.TWIST_LEAD:
			if twists.has(id) or not got.heard.has("c_twist_" + id):
				continue
			twists.append(id)
			got.booms.append(cut._clock + SceneCue.TWIST_LEAD[id])
			got.early = got.early and _tune(cut) == "quiet"
		if cut is CampCutscene:
			var paper: Dictionary = (cut as CampCutscene)._paper
			if not paper.is_empty() and int(paper.red) >= int(paper.from) and int(paper.red) < int(paper.shown):  # 새로 나오는 붉은 줄
				var key: String = "%s %s" % [paper.title, paper.shown]
				var wait: float = (int(paper.red) - int(paper.from)) * CampCutscene.ROW_GAP
				if key != red and float(paper.k) >= wait:
					red = key
					got.shown.append([key, cut._clock - float(paper.k) + wait])
			if not cut._rumble.is_empty() and not shook:
				got.shown.append(["흔들림", cut._clock - float(cut._rumble.t)])
			shook = not cut._rumble.is_empty()
		for id: String in ["c_night", "c_campfire"]:
			if got.heard.has(id) and not cut.sounds.playing.has(id):
				got.loops = false
		if not cut._say.is_empty():
			var text: String = cut._say.text
			if not got.tunes.has(text):
				got.tunes[text] = _tune(cut)
			cut._shown = 999.0
			if not is_instance_valid(cut._box):
				cut._advance_say()
		await process_frame
	Engine.time_scale = 1.0
	await _frames(3)
	return got


## rows = [대사의 앞부분, 음악]: 그 대사부터 다음 줄 앞까지 모두 그 음악
func _match(got: Dictionary, rows: Array, tag: String) -> void:
	var wrong: Array = []
	var at: int = -1
	var hit: int = 0
	for text: String in got.tunes:
		if at + 1 < rows.size() and text.begins_with(rows[at + 1][0]):
			at += 1
			hit += 1
		var want: String = got.first if at < 0 else String(rows[at][1])
		if got.tunes[text] != want:
			wrong.append("%s → %s (바람 %s)" % [text.left(18), got.tunes[text], want])
	_check(wrong.is_empty() and hit == rows.size(), "%s: 대사마다 음악 (%d줄, 바뀌는 곳 %d/%d) %s" % [tag, got.tunes.size(), hit, rows.size(), wrong])


func _heard(got: Dictionary, want: Dictionary, tag: String) -> void:
	_check(got.heard == want, "%s: 효과음 %s%s" % [tag, got.heard, "" if got.heard == want else " (바람 %s)" % want])


## 콰쾅은 꼭 names의 순간에만
func _booms(got: Dictionary, names: Array, tag: String) -> void:
	var off: Array = []
	for i in names.size():
		var when: Array = got.shown.filter(func(s: Array) -> bool: return s[0] == names[i])
		off.append(absf(float(when[-1][1]) - float(got.booms[i])) if i < got.booms.size() and not when.is_empty() else 99.0)
	_check(got.booms.size() == names.size() and got.early and off.all(func(x: float) -> bool: return x < 0.12), "%s: 콰쾅 %d번, 글자와 같이 (어긋남 %s초)" % [tag, got.booms.size(), off])


func _camp(cut: CampCutscene, data: CutsceneData) -> CampCutscene:
	cut.play(data)
	root.add_child(cut)
	return cut


## id 소리가 나는 순간까지 보다가 건너뜀: 나던 소리와 기다리던 소리가 다 멎음
func _skip_at(cut: MapCutscene, id: String, tag: String) -> void:
	Engine.time_scale = 20.0
	while is_instance_valid(cut) and not cut._done and not cut.sounds.played.has(id):
		if not cut._say.is_empty():
			cut._shown = 999.0
			if not is_instance_valid(cut._box):
				cut._advance_say()
		await process_frame
	Engine.time_scale = 1.0
	var rang: bool = is_instance_valid(cut) and cut.sounds.playing.has(id)
	if rang:
		cut.skip()
	_check(rang and (not is_instance_valid(cut) or (cut.sounds.playing.is_empty() and cut._later.is_empty())), "%s: %s 도중에 건너뛰면 바로 멎음" % [tag, id])
	await _close(cut)


## 다 본 뒤: 연출이 사라지면 부탁한 음악도 없음
func _close(cut: MapCutscene) -> void:
	if is_instance_valid(cut):
		cut.queue_free()
	await _frames(2)
	gs.music._choose()
	_check(gs.music._held.is_empty(), "끝나면 화면의 원래 음악으로")


func _territory() -> TerritoryScene:
	gs.start_test_run("res://data/run/test_mid_day6.json")
	gs.run.opening.skip()
	gs.run.dawn_pending = false
	gs.run.territory.gate.applicants.clear()
	gs.run.territory.audit.ledger_told = true
	gs.run.territory.audit.envoy_choice = "polite"
	gs.run.territory.first_days = true
	gs.run.field_flags.merge({"alibi": "sick", Flags.FIRST_OUT: 1}, true)
	change_scene_to_file(gs.TERRITORY_SCENE)
	await _frames(12)
	var scene := current_scene as TerritoryScene
	gs.guide_set_on(false)
	scene.day_speed = 0
	scene.report_box.visible = false
	if is_instance_valid(scene.talk):
		scene.talk.get_parent().queue_free()
		scene.talk = null
	return scene


func _run() -> void:
	root.size = Vector2i(1152, 648)
	TerritoryScene.ask_depart_on = false
	await process_frame
	gs = root.get_node("GameState")
	var none: Callable = func() -> void: pass
	var scene: TerritoryScene = await _territory()
	var t: TerritoryLogic = scene.terr
	var run: RunState = gs.run

	print("[1일 지켜보는 불빛]")
	scene.play_map_scene(WatchingLight.make(t, 1), none)
	var got: Dictionary = await _watch(scene.map_scene)
	_check(got.first == "quiet" and got.loops, "음악은 멎고 밤 소리가 끝까지 이어짐")
	_heard(got, {"c_night": 1, "c_hide": 1}, "1일")

	print("[2일 관과 책상]")
	scene.play_map_scene(load("res://data/scenes/coffin_desk.tres"), none)
	got = await _watch(scene.map_scene)
	_check(got.first == "night 1.0", "밤 곡으로 시작 (%s)" % got.first)
	_match(got, [["그런데 그날은", "night 0.15"], ["…맨 앞에", "quiet"]], "2일")
	_heard(got, {"c_coffin": 1}, "2일")
	await _close(null)
	scene = await _territory()
	t = scene.terr
	run = gs.run

	print("[4일 남작의 사자]")
	scene.play_map_scene(EnvoyScene.new(scene, t).make(), none)
	got = await _watch(scene.map_scene)
	_match(got, [["이른 아침에", "day 1.0"], ["…그리고 이 집", "day 0.15"], ["그런데 이상해", "quiet"], ["그래서 관을", "day 1.0"]], "4일")
	_heard(got, {"c_door": 1, "c_doorshut": 1}, "4일")

	print("[8일 금니 바르그]")
	t.day = 8
	scene.play_map_scene(LateScenes.new(scene, t).late("varg"), none)
	got = await _watch(scene.map_scene)
	_match(got, [["어느 댁에서", "day 1.0"], ["오늘 해가", "day 0.15"], ["대신 재미있는", "quiet"], ["저 사람이에요", "day 0.35"]], "8일")
	_heard(got, {"c_hoofs": 1, "c_coin": 3, "c_door_peek": 1, "c_door_push": 1, "c_recall_spy": 1, "c_shut_bolt": 1, "c_toss9": 2, "c_hoofsgo": 1}, "8일")
	run.field_flags.erase(Flags.FIRST_OUT)
	run.field_flags.erase(Flags.LATE + "varg")
	var plain: CutsceneData = LateScenes.new(scene, t).late("varg")
	if not run.went_out():
		scene.play_map_scene(plain, none)
		got = await _watch(scene.map_scene)
		_match(got, [["어느 댁에서", "day 1.0"], ["오늘 해가", "day 0.15"], ["그런데 영애께서는", "quiet"], ["저 사람이에요", "day 0.35"]], "8일, 밤에 나간 적 없음")
	else:
		_check(false, "(준비) 밤에 나간 적 없는 판")

	print("[건너뛰기]")
	run.field_flags[Flags.FIRST_OUT] = 1
	scene.play_map_scene(LateScenes.new(scene, t).late("varg"), none)
	var cut: MapCutscene = scene.map_scene
	await _frames(3)
	cut.skip()
	await _frames(2)
	_check(cut.sounds.playing.is_empty() and cut._later.is_empty() and not cut.sounds.played.has("c_recall_spy") and not cut.sounds.played.has("c_toss9"), "고르기까지 건너뛰면 지나간 소리는 안 남 %s" % cut.sounds.played)
	_check(_tune(cut) == "quiet", "고르는 동안은 그 순간의 음악 (멎음)")
	(cut.find_child("Late_back", true, false) as Button).pressed.emit()
	await _frames(1)
	if is_instance_valid(cut):
		cut.skip()
	await _close(null)

	print("[7일 남작의 방문 · 식탁 · 떠나는 남작]")
	t.day = 7
	t.minute = 700
	t.dusk_day = 7
	t.audit.result = {}
	run.field_flags.erase(Flags.GATE + "east")
	scene.first_ui.show_audit(none)
	await process_frame
	got = await _watch(scene.map_scene)
	_check(not got.tunes.values().any(func(m: String) -> bool: return m.begins_with("day") or m == ""), "저녁 내내 낮 음악이 안 남")
	_match(got, [["먼 길 오셨", "night 1.0"], ["앗, 불이", "quiet"], ["등을 조금만", "night 0.15"], ["오토가 수저", "supper 1.0"], ["장부에 오르면", "night 0.15"], ["등을 알아본", "quiet"],
		["저 등 밑에서", "night 0.15"], ["꼭 찾아올", "night 1.0"]], "7일")
	_heard(got, {"cart_wheels": 2, "c_gust": 1, "c_oathlamp": 1, "c_lamp_near": 1, "c_shadow": 1, "c_door_rush": 1}, "7일")
	await _close(null)

	print("[11일 금니의 장부]")
	run.field_flags[Flags.VARG_COIN] = "asked"
	var party: Array[String] = ["lord"]
	cut = _camp(CampCutscene.new(), LedgerScene.build(run, party, 11))
	got = await _watch(cut)
	_match(got, [["…졌군", "night 0.15"], ["붉은달 성?", "quiet"], ["그날 밤 숲에", "night 0.15"], ["…제가 가르친" if got.tunes.has("…제가 가르친 글씨입니다.") else "제가 가르친", "quiet"], ["지금 갈래", "night 1.0"]], "11일")
	_heard(got, {"c_campfire": 1, "c_toss8": 1, "c_fall": 1, "c_paper_book": 1, "c_paper": 1, "c_paper_again": 1, "c_twist_baron": 1, "c_twist_sign": 1, "c_recall": 1}, "11일")
	_booms(got, ["길잡이 보상금 4", "길잡이 보상금 6"], "11일")
	_check(got.loops, "모닥불은 끝까지 이어짐")
	await _close(cut)

	print("[12일 엔딩]")
	cut = _camp(EndingCutscene.new(), EndingPlay.hall(run, "", func(_id: String) -> void: pass))
	got = await _watch(cut)
	_match(got, [["아이고", "night 0.15"], ["부숴?", "quiet"], ["…누가 그랬을까", "night 0.15"], ["…안 꺼지는" if got.tunes.has("…안 꺼지는 등이라더니.") else String(EndingPlay._voice(EndingPlay._mates(run)).out).left(8), "quiet"], ["필요 없어", "night 0.15"]], "남작의 성")
	_heard(got, {"c_fall": 1, "c_recall": 1, "c_smile": 1, "c_twist_gate": 1, "c_gate": 1, "c_toss6": 1, "c_lampdie": 1}, "남작의 성")
	_booms(got, ["흔들림"], "남작의 성")
	await _close(cut)
	cut = _camp(EndingCutscene.new(), EndingPlay.home(run))
	var how: String = EndingText.village(run)
	got = await _watch(cut)
	_match(got, [["잘 다녀오", "supper 1.0"], ["카시안에게 문을", "quiet"], ["그 아이의", "supper 0.15"], ["숨을 시간은", "supper 1.0"], ["미라벨…", "night 0.15"]], "돌아온 마을 · 기록청")
	var want: Dictionary = {"c_paper_diary": 1, "c_paper_roll": 1, "c_paper_order": 1, "c_twist_diary": 1, "c_redlamp": 1}
	want.merge({"trusted": {"c_windows": 1}, "slip": {"c_window_one": 1}}.get(how, {}))
	_heard(got, want, "돌아온 마을 (창문 %s)" % how)
	_booms(got, ["어머니의 일기, 마지막 장 2"], "돌아온 마을")
	await _close(cut)
	for row: Array in [["trusted", "c_windows"], ["slip", "c_window_one"], ["fear", ""]]:
		var ids: Array = EndingPlay._hang([], row[0]).filter(func(s: Dictionary) -> bool: return String(s.do) == "sound" and String(s.id).begins_with("c_window")).map(func(s: Dictionary) -> String: return String(s.id))
		_check(ids == ([row[1]] if row[1] != "" else []), "창문 %s → %s" % [row[0], ids])

	print("[중간에 건너뛰기]")
	await _skip_at(_camp(CampCutscene.new(), LedgerScene.build(run, party, 11)), "c_twist_sign", "11일")
	await _skip_at(_camp(EndingCutscene.new(), EndingPlay.hall(run, "", func(_id: String) -> void: pass)), "c_twist_gate", "남작의 성")
	await _skip_at(_camp(EndingCutscene.new(), EndingPlay.home(run)), "c_twist_diary", "돌아온 마을")
	scene = await _territory()
	scene.terr.day = 7
	scene.terr.minute = 700
	scene.terr.dusk_day = 7
	scene.terr.audit.result = {}
	scene.first_ui.show_audit(none)
	await process_frame
	await _skip_at(scene.map_scene, "c_lamp_near", "7일")

	print("[크기]")
	var who := Node.new()
	root.add_child(who)
	gs.music.hold(who, "night", 0.35)
	_check(gs.music._choose() == {"night": 0.35}, "곡과 크기를 같이 부탁함")
	gs.music.hold(who, Music.QUIET, 0.0)
	_check(gs.music._choose().is_empty(), "멎음")
	who.queue_free()
	var sounds := SceneSounds.new()
	root.add_child(sounds)
	var loop: AudioStreamWAV = sounds._looped(load(SceneSounds.PATH % "c_night"))
	_check(loop.loop_mode == AudioStreamWAV.LOOP_FORWARD and is_equal_approx(loop.loop_end / float(loop.mix_rate), 8.0), "밤 소리는 8초를 되풀이 (%d)" % loop.loop_end)
	var lost: Array = "night hide coffin door doorshut gust oathlamp shadow hoofs hoofsgo coin toss9 toss8 toss6 recall campfire paper fall smile gate lampdie redlamp windows window_one twist_baron twist_sign twist_gate twist_diary recall_spy paper_book paper_again paper_diary paper_roll paper_order door_rush door_peek door_push shut_bolt lamp_near".split(" ")
	_check(lost.size() == 39 and lost.all(func(id: String) -> bool: return ResourceLoader.exists(SceneSounds.PATH % ("c_" + id))), "소리 파일 39개")
	_check(not ResourceLoader.exists(SceneSounds.PATH % "c_twist"), "옛 콰쾅 파일은 없음")
	sounds.queue_free()
	gs.delete_save()
	print("\n결과: %s (실패 %d)" % ["통과" if _failures == 0 else "실패", _failures])
	quit(1 if _failures > 0 else 0)
