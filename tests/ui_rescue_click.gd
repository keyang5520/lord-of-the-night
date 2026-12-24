extends SceneTree
## 동료 구출 시험판 화면 (C-259, 브란): 시작 화면 → 대사 → 매달린 고치 → 풀려남 → 약속 · 등 · 되찾은 스킬 → 한 획 → 결과.
## 기본 창 1152 × 648. 실행: Godot_v4.7.2-stable_win64_console.exe --headless --path . --script res://tests/ui_rescue_click.gd
## 화면 찍기 (창이 있을 때): … --script res://tests/ui_rescue_click.gd -- shot=폴더

const TITLE: String = "res://scenes/ui/title.tscn"
const E := BattleUnit.Team.ENEMY

var _failures: int = 0
var _shot: String = ""


func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("shot="):
			_shot = arg.trim_prefix("shot=")
	create_timer(150.0).timeout.connect(func() -> void:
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


func _frames(count: int) -> void:
	for i in count:
		await process_frame


## 로직만 빨리 돌림: 멈추는 줄이 오거나 다 돌 때까지
func _play(scene: Control, steps: int) -> void:
	for i in steps:
		if not scene.rescue.runner.held.is_empty() or scene._logic.is_over():
			break
		scene._logic.step()
	await _frames(3)


func _foes(scene: Control) -> Array:
	return scene._logic.stage_units.filter(func(u: DarkUnit) -> bool: return u.team == E and u.on_stage())


func _kill(scene: Control) -> void:
	for foe: DarkUnit in _foes(scene):
		foe.hp = 0
		scene._logic._knock_out(foe)


func _screen(scene: Control, at: Vector2) -> Vector2:
	return scene._stage_view.global_position + scene._stage_view.to_view(at)


func _run() -> void:
	root.size = Vector2i(1152, 648)  # 창 없이 돌리면 64 × 64라 단추가 안 눌림
	print("[들어가기]")
	change_scene_to_file(TITLE)
	await _frames(6)
	var item: Button = root.find_child("TitleRescue", true, false)
	_check(item != null, "시작 화면에 「동료 구출 · 브란」")
	await _snap("0_title")
	await _click(item.get_global_rect().get_center())
	await _frames(8)
	var scene: Control = current_scene
	var rescue: Control = scene.rescue
	_check(rescue != null and rescue.waiting() and scene.time_scale() == 0.0, "대사로 시작, 시간이 멈춤")
	_check(scene._skill_buttons.size() == 5 and not scene._skill_buttons[4].visible, "다섯째 칸은 아직 안 보임")
	_check(scene._ally_cards.keys().filter(func(u: DarkUnit) -> bool: return scene._ally_cards[u].visible).size() == 1, "동료 카드는 브람만")
	await _key(KEY_1)
	_check(scene._aim == null and rescue.runner.held.who == "브란", "대사 동안은 스킬 키가 안 먹음")
	rescue._shown = 999.0
	await _snap("1_talk")
	await _click(Vector2(576, 300))
	_check(rescue.runner.held.get("who", "") == "미라벨", "클릭하면 다음 대사")
	await _key(KEY_SPACE)
	_check(not scene._paused, "Space는 일시정지가 아니라 대사를 넘김")
	await _key(KEY_SPACE)
	_check(rescue.runner.held.is_empty() and scene.time_scale() == 1.0, "대사가 끝나면 싸움 시작")

	print("[앞 절반]")
	await _play(scene, 72)
	await _snap("2_spiders")
	_check(rescue._line.visible and rescue._line.text.contains("내려올 때"), "안내 한 줄")
	await _play(scene, 40)
	_kill(scene)
	await _play(scene, 12)
	_check(rescue._talking() and rescue.runner.freed.has("브란"), "셋을 잡으면 브란이 내려와 말함")
	_check(scene._ally_cards.keys().all(func(u: DarkUnit) -> bool: return scene._ally_cards[u].visible), "브란 카드가 나타남")
	rescue._shown = 999.0
	await _snap("3_freed")
	await _frames(40)
	rescue._shown = 999.0
	await _snap("4_promise")
	await _key(KEY_ESCAPE)
	print("[약속]")
	_check(rescue._oath != null and scene.time_scale() == 0.0, "Esc는 대사만 넘기고 서약 장면은 나옴")
	await _frames(20)
	rescue._oath._t = 2.0
	await _snap("5_lamp")
	rescue._oath.advance()
	rescue._oath._t = 1.0
	await _snap("6_skill")
	rescue._oath.advance()
	await _frames(3)
	_check(rescue._oath == null and rescue.runner.held.is_empty(), "서약이 끝나면 싸움으로")
	_check(scene._skill_buttons[4].visible and scene._logic.lord_skills[4].id == "dh_whisper", "다섯째 칸에 속삭임")
	await _snap("7_mother")

	print("[속삭임]")
	await _play(scene, 20)
	_check(rescue._talking() and rescue.runner.held.text.contains("안 내려와"), "브란: 저 큰 놈은 안 내려와")
	rescue._shown = 999.0
	await _snap("8_mother_talk")
	await _key(KEY_ESCAPE)
	await _frames(3)
	_check(rescue.runner.learning == "dh_whisper" and scene.time_scale() == 0.0, "배우는 동안 멈춤")
	_check(rescue._line.text.begins_with("5번"), "안내에 칸 번호가 맞게")
	var mother: DarkUnit = rescue.lesson_targets()[0]
	_check(mother != null and mother.get_display_name() == "어미 거미", "부를 거미를 가리킴")
	await _frames(20)
	await _snap("9_learn")
	await _click(_screen(scene, mother.pos))
	_check(rescue.waiting() and mother.hp == mother.data.max_hp, "그냥 누르면 아무 일도 없음")
	await _key(KEY_5)
	_check(scene._aim != null and scene._aim.id == "dh_whisper", "5번으로 조준")
	await _click(_screen(scene, mother.pos) - Vector2(0, 14))
	_check(mother.lured > 0.0 and not rescue.waiting(), "어미 거미가 홀리고 시간이 다시 흐름")
	await _play(scene, 32)
	_check(not scene._logic.in_web(mother.pos), "거미줄 밖으로 걸어 나옴")
	await _snap("10_lured")
	var full: int = mother.hp
	await _click(_screen(scene, mother.pos) - Vector2(0, 14))
	await _frames(3)
	_check(mother.hp < full, "나온 어미를 낚아챔 (%d → %d)" % [full, mother.hp])
	_kill(scene)
	await _play(scene, 40)
	_check(_foes(scene).size() >= 3 and rescue._line.text.contains("한 획"), "이어서 새끼 넷, 브란이 끌어냄")
	await _snap("10b_brood")

	print("[끝]")
	for i in 400:
		if rescue._talking() or scene._over:
			break
		scene._logic.step()
		_kill(scene)
	await _frames(3)
	_check(rescue._talking() and rescue.runner.held.text.contains("늑대 머리"), "끝 대사: 늑대 머리 낙인")
	rescue._shown = 999.0
	await _snap("11_end_talk")
	await _click(rescue._skip.get_global_rect().get_center())
	await _frames(30)
	_check(scene._over and scene._logic.get_result() == BattleOutcome.Result.VICTORY, "건너뛰면 결과 창")
	await _snap("12_result")
	await _click((root.find_child("ResultOk", true, false) as Button).get_global_rect().get_center())
	await _frames(6)
	_check(current_scene.scene_file_path == TITLE, "확인 → 시작 화면")

	print("[AI 자동전투]")
	await _click((root.find_child("TitleRescue", true, false) as Button).get_global_rect().get_center())
	await _frames(8)
	scene = current_scene
	scene._ai_finish()
	await _frames(5)
	_check(scene._over and scene.rescue._oath == null and scene._skill_buttons[4].visible, "대사 중에 눌러도 끝까지 계산됨")
	print("")
	print("실패 %d" % _failures if _failures > 0 else "모두 통과")
	quit(1 if _failures > 0 else 0)
