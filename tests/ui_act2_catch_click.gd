extends SceneTree
## 시험판 「도망 막기」 화면: 타이틀 → 전투 → 1번 그림자 목줄 (클릭 한 번) → 튕겨 돌아옴 → 2번 검은 울타리 (끌어서 긋기) → 부딪힘 (진짜 마우스).
## 실행: Godot 콘솔 exe --headless --path . --script res://tests/ui_act2_catch_click.gd   (-- --shot=폴더)

const TITLE: String = "res://scenes/ui/title.tscn"

var _failures: int = 0
var _shot_dir: String = ""


func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--shot="):
			_shot_dir = arg.trim_prefix("--shot=")
	create_timer(120.0).timeout.connect(func() -> void:
		print("FAIL 시간 초과")
		quit(2))
	_run.call_deferred()


func _check(cond: bool, label: String) -> void:
	print("  %s %s" % ["ok  " if cond else "FAIL", label])
	if not cond:
		_failures += 1


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _shot(id: String) -> void:
	if _shot_dir != "":
		await _frames(2)
		root.get_texture().get_image().save_png("%s/%s.png" % [_shot_dir, id])


func _move(pos: Vector2) -> void:
	var e := InputEventMouseMotion.new()
	e.position = pos
	e.global_position = pos
	root.push_input(e)
	await process_frame


func _button(pos: Vector2, down: bool, which: MouseButton = MOUSE_BUTTON_LEFT) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = which
	e.pressed = down
	e.position = pos
	e.global_position = pos
	root.push_input(e)
	await process_frame


func _key(code: Key) -> void:
	for down: bool in [true, false]:
		var e := InputEventKey.new()
		e.physical_keycode = code
		e.keycode = code
		e.pressed = down
		root.push_input(e)
		await process_frame


func _click(pos: Vector2) -> void:
	await _move(pos)
	await _button(pos, true)
	await _button(pos, false)


func _run() -> void:
	root.size = Vector2i(1152, 648)
	change_scene_to_file(TITLE)
	await _frames(6)
	var line: Button = root.find_child("TitleAct2Catch", true, false)
	_check(line != null and line.is_visible_in_tree() and line.get_global_rect().end.x < 1152.0, "타이틀에 「도망 막기」")
	await _shot("catch_0_title")
	await _click(line.get_global_rect().get_center())
	await _frames(8)
	var scene: DarkBattleScene = current_scene as DarkBattleScene
	_check(scene != null and scene.battle.leashes and scene.battle.fences, "전투에 들어감")
	if scene == null:
		quit(1)
		return
	var logic: DarkBattleLogic = scene.battle
	var foes: Array = logic.stage_units.filter(func(u: DarkUnit) -> bool: return u.team == BattleUnit.Team.ENEMY)
	for unit: DarkUnit in logic.stage_units:
		unit.frozen = 60.0
		if not unit.is_ally():
			unit.hp = 5000
	var runner: DarkUnit = foes[0]
	var chaser: DarkUnit = foes[3]
	runner.pos = Vector2(480, 420)
	chaser.pos = Vector2(530, 425)
	await _frames(40)
	await _shot("catch_1_idle")
	runner.frozen = 0.0
	runner.noticed = true
	runner.fleeing = true
	runner.pos = Vector2(480, 250)
	chaser.pos = Vector2(535, 255)
	await _frames(20)
	await _key(KEY_1)
	_check(scene.aim != null and scene.aim.display_name == "그림자 목줄", "1번 키 → 그림자 목줄")
	await _click(scene.stage_to_screen(scene.stage_view.seat(runner)) - Vector2(0, 14))
	_check(runner.leash > 0.0 and scene.aim == null, "클릭 한 번으로 묶음")
	var snapped: Array[int] = [0]
	logic.leash_snapped.connect(func(_u: DarkUnit) -> void: snapped[0] += 1)
	var after: int = 0
	for i in 400:
		if snapped[0] > 0:
			after += 1
		if i % 40 == 30 and snapped[0] == 0 or after % 5 == 1 and after < 32:
			await _shot("catch_2_leash_%03d" % i)
		if after > 40:
			break
		await process_frame
	_check(snapped[0] > 0, "달아나다 튕겨 돌아옴")
	runner.leash = 0.0
	runner.frozen = 60.0
	await _key(KEY_2)
	_check(scene.aim != null and scene.aim.display_name == "검은 울타리", "2번 키 → 검은 울타리")
	var a: Vector2 = scene.stage_to_screen(Vector2(560, 160))
	var b: Vector2 = scene.stage_to_screen(Vector2(600, 390))
	await _move(a)
	await _button(a, true)
	await _move(b)
	await _shot("catch_3_aim")
	await _button(b, false)
	_check(logic.walls.size() == 1 and scene.aim == null, "끌어서 놓으면 울타리가 섬")
	await _frames(30)
	runner.pos = Vector2(440, 300)
	runner.frozen = 0.0
	logic._throw(runner, Vector2(260, 0))
	var slams: Array[int] = [0]
	logic.walled.connect(func(_u: DarkUnit, _w: Vector2, slam: bool) -> void: slams[0] += 1 if slam else 0)
	after = 0
	for i in 200:
		if slams[0] > 0:
			after += 1
		if after % 5 == 1:
			await _shot("catch_4_wall_%03d" % i)
		if after > 16:
			break
		await process_frame
	_check(slams[0] == 1 and runner.pos.x < 590.0, "날아가다 울타리에 부딪힘")
	for unit: DarkUnit in foes:
		unit.hp = 0
	for i in 240:
		if root.find_child("ResultPanel", true, false) != null:
			break
		await process_frame
	_check(root.find_child("ResultRetry", true, false) != null, "이기면 결과 창")
	print("실패 %d개" % _failures if _failures > 0 else "모두 통과")
	quit(1 if _failures > 0 else 0)
