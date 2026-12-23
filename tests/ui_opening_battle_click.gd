extends SceneTree
## 시작 전투 「붉은달 성의 밤」 화면 (C-226): 시작 화면 「초기 전투」 → 다섯 가지를 직접 배움 → 힘을 잃음 → 어머니 → 시작 화면. 건너뛰기.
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
	create_timer(240.0).timeout.connect(func() -> void:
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


func _enter() -> Control:
	change_scene_to_file(TITLE)
	for i in 6:
		await process_frame
	var button: Button = _find("TitleOpening")
	_check(button != null and _find("TitleNew") != null, "시작 화면에 「새 게임 시작」과 따로 「초기 전투」가 있음")
	await _snap("0_title")
	await _click(button.get_global_rect().get_center())
	for i in 6:
		await process_frame
	return current_scene as Control


## 진행표의 시각이 at이 될 때까지 로직만 빨리 돌림 (배우는 중이면 멈춤)
func _until(scene: Control, at: float) -> void:
	var logic: DarkBattleLogic = scene._logic
	for i in 3000:
		if logic.is_over() or logic.beats.clock >= at or logic.beats.learning != "":
			break
		logic.step()
		if i % 8 == 0:
			scene._stage_view.advance(0.1)
	for i in 6:
		await process_frame


func _foe(scene: Control, want: Callable) -> DarkUnit:
	for u in scene._logic.stage_units:
		if u.team == E and u.on_stage() and want.call(u):
			return u
	return null


func _run() -> void:
	root.size = Vector2i(1152, 648)
	print("[들어가기]")
	var saved: bool = root.get_node("GameState").has_save()
	var scene: Control = await _enter()
	_check(scene != null and scene.opening != null, "「초기 전투」를 누르면 붉은달 성의 밤")
	if scene != null and scene.get("opening") != null:  # 여덟 모두 제 그림 (C-229): 실루엣이 아님
		var bare: Array = ["op_soldier", "op_torch", "op_archer", "op_judge", "op_knight1", "op_knight2", "op_knight3", "op_knight4"].filter(func(id: String) -> bool:
			return not ResourceLoader.exists("res://assets/pixel/battle/foe/%s.png" % id))
		_check(bare.is_empty() and scene._logic.stage_units.all(func(u: DarkUnit) -> bool: return scene._stage_view.actor(u) is DarkFoeActor), "은서약 · 서약기사 모두 제 그림 %s" % [bare])
	if scene == null or scene.get("opening") == null:
		quit(1)
		return
	var logic: DarkBattleLogic = scene._logic
	_check(scene.time_scale() == 0.0 and scene.first_target() != null, "멈춘 채 시작 · 첫 적에 고리")
	_check(not (scene._auto_button.visible or scene._form_button.visible or scene._dawn_bar.is_visible_in_tree() or scene._witness.is_visible_in_tree()), "자동 · 본모습 · 새벽 · 목격자 칸은 숨김")
	await _snap("1_snatch")

	print("[배우기]")
	await _click(scene.stage_to_screen(scene.first_target().pos))
	_check(logic.beats.learning == "" and logic.snatches == 1, "클릭 한 번으로 낚아채고 시간이 흐름")
	await _snap("2_after_snatch")
	await _until(scene, 13.0)
	_check(logic.beats.learning == "dh_stroke" and scene.time_scale() == 0.0, "한 획을 배우며 멈춤")
	await _key(KEY_1)
	await _snap("3_stroke")
	await _move(scene.stage_to_screen(Vector2(540, 205)))
	await _button(scene.stage_to_screen(Vector2(540, 205)), true)
	await _move(scene.stage_to_screen(Vector2(540, 420)), true)
	await _snap("4_stroke_line")
	await _button(scene.stage_to_screen(Vector2(540, 420)), false)
	_check(logic.beats.learning == "", "끌어서 그으면 풀림")
	await _snap("5_stroke_hit")
	await _until(scene, 28.0)
	await _key(KEY_2)
	var torch: DarkUnit = _foe(scene, func(u: DarkUnit) -> bool: return u.torch_radius > 0.0 and u.torch_off <= 0.0)
	await _snap("6_snuff")
	await _click(scene.stage_to_screen(torch.pos))
	_check(torch.torch_off > 0.0 and logic.beats.learning == "", "불씨 삼키기로 횃불을 끔")
	await _until(scene, 43.0)
	await _key(KEY_3)
	var lit: DarkUnit = _foe(scene, func(u: DarkUnit) -> bool: return logic.unit_lit(u) and u.torch_radius <= 0.0)
	await _snap("7_whisper")
	await _click(scene.stage_to_screen(lit.pos))
	_check(lit.lured > 0.0 and logic.beats.learning == "", "속삭임으로 불빛 안의 적을 부름")
	await _until(scene, 58.0)
	_check(_foe(scene, func(u: DarkUnit) -> bool: return u.fleeing) != null, "달아나는 적")
	await _snap("8_dread")
	await _key(KEY_4)
	_check(logic.beats.learning == "" and _foe(scene, func(u: DarkUnit) -> bool: return u.fleeing and u.frozen > 0.0) != null, "돌아보지 마로 굳힘")

	print("[무너짐]")
	await _until(scene, 71.0)
	_check(logic.beats.lamp_carried, "성문이 열리고 등불을 떼어 감")
	await _snap("9_gate")
	await _until(scene, 73.0)
	_check(logic.beats.learning == "true_form" and scene.time_scale() == 0.0 and scene._form_button.visible, "본모습을 배우며 멈춤 · 단추가 나옴")
	await _snap("9b_form_lesson")
	await _key(KEY_6)
	_check(logic.true_form_left > 0.0 and logic.beats.learning == "" and scene._stage_view.fx.form == "in", "6번으로 변신")
	await create_timer(0.7).timeout
	await _snap("9c_form_in")
	await create_timer(1.2).timeout
	_check(scene._stage_view.fx.form == "on", "본모습으로 섬")
	await _snap("9d_form_on")
	var prey: DarkUnit = _foe(scene, func(u: DarkUnit) -> bool: return not u.data.is_boss)
	if prey != null:
		await _click(scene.stage_to_screen(prey.pos))
		await _snap("9e_form_hit")
	await _until(scene, 80.8)
	await _snap("10_blink")
	await _until(scene, 82.2)
	await _snap("10b_form_off")
	await create_timer(0.6).timeout
	await _snap("10c_form_off")
	await create_timer(0.7).timeout
	await _snap("10d_spent")
	_check(logic.true_form_left <= 0.0, "첫 기사가 쓰러지며 본모습이 풀림")
	var fx = scene._stage_view.fx
	fx._set_form("off")
	var again: DarkUnit = _foe(scene, func(u: DarkUnit) -> bool: return not u.data.is_boss)
	fx.on_snatch(again, false, false, logic.lord_place())  # 풀리는 그림 도중에 낚아채기 · 한 획
	scene._stage_view.lord_dash(again.pos, 1.0)
	_check(fx.form != "on" and fx.form != "hit", "풀리는 도중에 낚아채도 본모습으로 안 돌아감")
	for i in 20:
		fx._tick_form(0.1)
	_check(fx.form == "", "소녀로 돌아옴")
	await _until(scene, 84.0)
	_check(not scene._form_button.visible, "본모습 단추도 사라짐")
	await _snap("11_first_loss")
	await _key(KEY_4)
	_check(logic.skill_block_reason(logic.lord_skills[3]) == "서약이 끊겼어요" and scene._toast.text.contains("서약이 끊겼어요"), "꺼진 스킬은 까닭을 말함")
	await _until(scene, 121.5)
	_check(logic.beats.lamps_left() == 0 and scene._ally_cards.keys().all(func(u: DarkUnit) -> bool: return u.hp <= 0), "기사 넷이 다 쓰러지고 등 다섯이 다 꺼짐")
	await _snap("12_alone")
	await _until(scene, 142.0)
	await _snap("13_lamp")
	await _until(scene, 999.0)
	for i in 400:
		if scene.opening._mother.visible:
			break
		await process_frame
	_check(scene._over and scene._result == null and scene.opening._mother.visible, "결과 창 없이 어머니의 말")
	await create_timer(1.2).timeout
	await _snap("14_mother")
	await _click(Vector2(576, 324))
	for i in 6:
		await process_frame
	_check(_find("TitleMenu") != null and root.get_node("GameState").run == null and root.get_node("GameState").selected_encounter == null, "클릭하면 시작 화면 · 런에 남는 것 없음")
	_check(root.get_node("GameState").has_save() == saved, "저장은 그대로")

	print("[건너뛰기]")
	scene = await _enter()
	await _click((scene.opening.get_node("SkipButton") as Control).get_global_rect().get_center())
	_check(scene._over, "건너뛰기 → 바로 마지막")
	await create_timer(2.6).timeout
	await _key(KEY_ENTER)
	for i in 6:
		await process_frame
	_check(_find("TitleMenu") != null, "Enter로도 시작 화면")
	print("\n%s" % ("모두 통과" if _failures == 0 else "실패 %d" % _failures))
	quit(0 if _failures == 0 else 1)
