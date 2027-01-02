extends SceneTree
## 시작 전투 「붉은달 성의 밤」 화면: 「새 게임 시작」 → 「손 인사」 → 하나씩 배움 → 힘을 잃음 → 「도망」 → 「7년 뒤」 → 영지. 도중에 껐다 켜기 · 건너뛰기.
## 기본 창 1152 × 648. 실행: Godot_v4.7.2-stable_win64_console.exe --headless --path . --script res://tests/ui_opening_battle_click.gd
## 화면 찍기 (창이 있을 때): … --script res://tests/ui_opening_battle_click.gd -- shot=폴더

const TITLE: String = "res://scenes/ui/title.tscn"
const E := BattleUnit.Team.ENEMY

var _failures: int = 0
var _shot: String = ""


func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("shot="):
			_shot = arg.trim_prefix("shot=")
	create_timer(100.0).timeout.connect(func() -> void:
		print("FAIL 시간 초과")
		quit(2))
	_run.call_deferred()


func _check(cond: bool, label: String) -> void:
	print("  %s %s" % ["ok  " if cond else "FAIL", label])
	if not cond:
		_failures += 1


func _move(pos: Vector2, held: bool = false) -> void:
	var move := InputEventMouseMotion.new()
	move.position = pos
	move.global_position = pos
	move.button_mask = MOUSE_BUTTON_MASK_LEFT if held else 0
	root.push_input(move)
	await process_frame


func _button(pos: Vector2, pressed: bool) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = pressed
	e.position = pos
	e.global_position = pos
	root.push_input(e)
	await process_frame


func _click(pos: Vector2) -> void:
	await _move(pos)
	await _button(pos, true)
	await _button(pos, false)


func _key(code: Key) -> void:
	for pressed in [true, false]:
		var e := InputEventKey.new()
		e.physical_keycode = code
		e.keycode = code
		e.pressed = pressed
		root.push_input(e)
		await process_frame


func _snap(file: String) -> void:
	if _shot == "":
		return
	for i in 4:
		await process_frame
	root.get_texture().get_image().save_png(_shot.path_join(file + ".png"))


func _find(node_name: String) -> Node:
	return root.find_child(node_name, true, false)


func _enter(from_new: bool) -> Control:
	change_scene_to_file(TITLE)
	for i in 6:
		await process_frame
	if from_new:
		await _click((_find("TitleNew") as Button).get_global_rect().get_center())
		if ConfirmBox.is_open():
			await _click((_find("ConfirmYes") as Button).get_global_rect().get_center())
	else:
		await _click((_find("TitleContinue") as Button).get_global_rect().get_center())
	for i in 6:
		await process_frame
	return current_scene as Control


## 진행표의 시각이 at이 될 때까지 로직만 빨리 돌림 (배우는 중이면 멈춤)
func _until(scene: Control, at: float) -> void:
	var logic: DarkBattleLogic = scene.battle
	for i in 3000:
		if logic.is_over() or logic.beats.clock >= at or logic.beats.learning != "":
			break
		logic.step()
		if i % 8 == 0:
			scene.stage_view.advance(0.1)
	for i in 6:
		await process_frame


## 그림 컷씬을 끝까지 넘김: 처음 대사는 클릭으로, 나머지는 시간을 당겨서. 나온 대사를 차례로 돌려줌
func _watch(scene: Control, file: String) -> Array[String]:
	var film: OpeningCutscene = scene.opening.film
	var said: Array[String] = []
	var total: float = 0.0
	var count: int = film.shots.size()
	for i in count:
		_check(film.index == i and ResourceLoader.exists(OpeningCutscene.ART % film.shots[i].art), "그림 %s" % film.shots[i].art)
		total += float(film.shots[i].seconds)
		for row: Dictionary in film.shots[i].get("lines", []):
			film.time = maxf(film.time, OpeningCutscene.CLICK_AFTER)
			await _click(Vector2(576, 324))
			said.append(String(film.line().get("text", "")))
			film.time = float(row.at) + 0.5
			await _snap("%s_%s_%d" % [file, film.shots[i].art, said.size()])
		film.time = maxf(film.time, float(film.shots[i].seconds) - 0.7)
		await _snap("%s_%s_end" % [file, film.shots[i].art])
		if i == count - 1:
			for id: String in ["chain_drag", "chain_open", "gate_bell"] if file == "start" else ["cry", "cart_wheels"]:
				_check(film.sounds.played.has(id), "소리 %s" % id)
		film.time = float(film.shots[i].seconds)
		await process_frame
		await process_frame
		if i < count - 1 and not is_instance_valid(scene.opening.film):
			_check(false, "도중에 끝남")
			break
	print("  길이 %d초" % total)
	return said


func _foe(scene: Control, want: Callable) -> DarkUnit:
	for u in scene.battle.stage_units:
		if u.team == E and u.on_stage() and want.call(u):
			return u
	return null


func _run() -> void:
	root.size = Vector2i(1152, 648)
	print("[들어가기]")
	var gs: Node = root.get_node("GameState")
	var scene: Control = await _enter(true)
	_check(scene != null and scene.opening != null, "「새 게임 시작」의 맨 앞이 붉은달 성의 밤")
	if scene != null and scene.get("opening") != null:  # 여덟 모두 제 그림 (C-229): 실루엣이 아님
		var bare: Array = ["op_soldier", "op_torch", "op_archer", "op_judge", "op_knight1", "op_knight2", "op_knight3", "op_knight4"].filter(func(id: String) -> bool:
			return not ResourceLoader.exists("res://assets/pixel/battle/foe/%s.png" % id))
		_check(bare.is_empty() and scene.battle.stage_units.all(func(u: DarkUnit) -> bool: return scene.stage_view.actor(u) is DarkFoeActor), "은서약 · 서약기사 모두 제 그림 %s" % [bare])
	if scene == null or scene.get("opening") == null:
		quit(1)
		return
	var logic: DarkBattleLogic = scene.battle
	print("[손 인사]")
	_check(is_instance_valid(scene.opening.film) and scene.time_scale() == 0.0 and scene.first_target() == null, "맨 앞에 그림 컷씬 · 전투는 멈춤")
	await _key(KEY_1)
	_check(is_instance_valid(scene.opening.film), "컷씬 동안 전투 키는 안 먹음")
	var said: Array[String] = await _watch(scene, "start")
	_check(said.size() == 11 and said[0].begins_with("이백 년째") and said.has("곧 따라가마. 여기는 걱정 말고.") and said[-1].begins_with("손님을 두고"), "대사가 차례로 (%d)" % said.size())
	_check(not said.any(func(l: String) -> bool: return l.contains("안에서")), "성문이 안에서 열렸다는 말은 없음")
	_check(scene.opening.film == null and scene.opening.entering() and logic.beats.clock == 0.0, "끊기지 않고 전투 무대로: 뛰어 들어옴")
	await create_timer(1.2).timeout
	await _snap("0_entry")
	_check(scene.opening._line.text.contains("영애를 지켜라") and scene.opening._line.visible, "서약기사 「영애를 지켜라!」")
	await create_timer(0.8).timeout
	await _snap("0_entry_b")
	await create_timer(1.0).timeout
	_check(not scene.opening.entering() and scene.opening._shade.color.a == 0.0 and scene.opening.mouse_filter == Control.MOUSE_FILTER_IGNORE, "제자리에 서면 손 버튼을 배움")
	_check(scene.time_scale() == 0.0 and scene.first_target() != null, "멈춘 채 시작 · 첫 적에 고리")
	_check(scene.skill_buttons.all(func(b: Button) -> bool: return not b.visible), "처음에는 손 버튼만")
	_check(not (scene.auto_button.visible or scene.form_button.visible or scene.dawn_bar.is_visible_in_tree() or scene.witness.is_visible_in_tree()), "자동 · 본모습 · 새벽 · 목격자 칸은 숨김")
	await _snap("1_snatch")

	print("[배우기]")
	await _click(scene.stage_to_screen(scene.first_target().pos))
	_check(logic.beats.learning == "" and logic.snatches == 1, "클릭 한 번으로 낚아채고 시간이 흐름")
	await _snap("2_after_snatch")
	await _until(scene, 8.0)
	_check(logic.beats.learning == "dh_stroke" and scene.time_scale() == 0.0, "한 획을 배우며 멈춤")
	_check(scene.skill_buttons[0].visible and not scene.skill_buttons[1].visible, "배우는 칸만 켜짐")
	await _key(KEY_1)
	await _snap("3_stroke")
	await _move(scene.stage_to_screen(Vector2(540, 205)))
	await _button(scene.stage_to_screen(Vector2(540, 205)), true)
	await _move(scene.stage_to_screen(Vector2(540, 420)), true)
	await _snap("4_stroke_line")
	await _button(scene.stage_to_screen(Vector2(540, 420)), false)
	_check(logic.beats.learning == "", "끌어서 그으면 풀림")
	await _snap("5_stroke_hit")
	await _until(scene, 16.0)
	await _key(KEY_2)
	var torch: DarkUnit = _foe(scene, func(u: DarkUnit) -> bool: return u.torch_radius > 0.0 and u.torch_off <= 0.0)
	await _snap("6_mist")
	await _click(scene.stage_to_screen(torch.pos))
	_check(not logic.unit_lit(torch) and logic.beats.learning == "", "피안개로 횃불 든 적을 덮음 (안개 속은 어둠)")
	await _until(scene, 24.0)
	await _key(KEY_3)
	var lit: DarkUnit = _foe(scene, func(u: DarkUnit) -> bool: return logic.unit_lit(u) and u.torch_radius <= 0.0)
	await _snap("7_whisper")
	await _click(scene.stage_to_screen(lit.pos))
	_check(lit.lured > 0.0 and logic.beats.learning == "", "속삭임으로 불빛 안의 적을 부름")
	await _until(scene, 33.0)
	_check(_foe(scene, func(u: DarkUnit) -> bool: return u.fleeing) != null, "달아나는 적")
	await _snap("8_dread")
	await _key(KEY_4)
	_check(logic.beats.learning == "" and _foe(scene, func(u: DarkUnit) -> bool: return u.fleeing and u.frozen > 0.0) != null, "돌아보지 마로 굳힘")

	print("[무너짐]")
	await _until(scene, 42.0)
	_check(logic.beats.lamp_carried, "성문이 열리고 등불을 떼어 감")
	await _snap("9_gate")
	await _until(scene, 49.0)
	await _snap("10_blink")
	await _until(scene, 51.0)
	_check(not scene.form_button.visible and logic.true_form_left <= 0.0, "본모습은 안 나옴")
	await _snap("11_first_loss")
	await _key(KEY_4)
	_check(logic.skill_block_reason(logic.lord_skills[3]) == "서약이 끊겼어요" and scene._toast.text.contains("서약이 끊겼어요"), "꺼진 스킬은 까닭을 말함")
	await _until(scene, 74.0)
	_check(logic.beats.lamps_left() == 0 and scene.ally_cards.keys().all(func(u: DarkUnit) -> bool: return u.hp <= 0), "기사 넷이 다 쓰러지고 등 다섯이 다 꺼짐")
	await _snap("12_alone")
	await _until(scene, 87.0)
	await _snap("13_lamp")
	await _until(scene, 999.0)
	for i in 400:
		if is_instance_valid(scene.opening.film):
			break
		await process_frame
	_check(scene.over and scene._result == null and is_instance_valid(scene.opening.film), "결과 창 없이 「도망」")
	said = await _watch(scene, "escape")
	_check(said.size() == 6 and said[0] == "…끝내자. …영애." and said[1].begins_with("미라벨. 그 힘은") and said[4] == "….", "어머니 · 세바스 「….」 (%d)" % said.size())
	_check(scene.opening.film == null and scene.opening._later.visible and scene.opening._later.text == "7년 뒤", "「7년 뒤」")
	print("[도중에 끄고 이어하기]")
	gs.end_run()
	scene = await _enter(false)
	_check(scene.get("opening") != null and gs.run != null, "끝나기 전에 껐으면 이어하기 = 이 전투 처음부터")
	print("[건너뛰기 → 7년 뒤 → 영지]")
	await _click((scene.opening.film.get_node("CutsceneSkip") as Control).get_global_rect().get_center())
	await process_frame
	_check(scene.opening.film == null and scene.opening.entering() and not scene.over, "컷씬 건너뛰기 → 전투로")
	await _click(Vector2(576, 324))
	_check(not scene.opening.entering() and scene.battle.snatches == 0, "클릭 → 바로 제자리 (낚아채기로 안 셈)")
	await _click((scene.opening.get_node("SkipButton") as Control).get_global_rect().get_center())
	_check(scene.over, "전투 건너뛰기 → 바로 마지막")
	for i in 400:
		if is_instance_valid(scene.opening.film):
			break
		await process_frame
	await _key(KEY_ESCAPE)
	_check(scene.opening._later.visible and scene.opening._later.text == "7년 뒤", "Esc → 「7년 뒤」")
	await create_timer(0.7).timeout
	await _snap("15_seven")
	await _click(Vector2(576, 324))
	for i in 12:
		await process_frame
	_check(current_scene.scene_file_path == gs.TERRITORY_SCENE and not gs.opening_battle_due() and gs.selected_encounter == null, "영지로 이어짐")
	_check(is_instance_valid(current_scene.map_scene) and current_scene.map_scene.data.id == "tobin_arrival", "이어서 지도 위 연출 「지하의 토빈」")
	await create_timer(1.5).timeout
	await _snap("16_village")
	gs.end_run()
	change_scene_to_file(TITLE)
	for i in 6:
		await process_frame
	await _click((_find("TitleContinue") as Button).get_global_rect().get_center())
	for i in 6:
		await process_frame
	_check(current_scene.scene_file_path == gs.TERRITORY_SCENE, "이어하기 = 영지 (전투는 다시 안 나옴)")
	print("
%s" % ("모두 통과" if _failures == 0 else "실패 %d" % _failures))
	quit(0 if _failures == 0 else 1)
