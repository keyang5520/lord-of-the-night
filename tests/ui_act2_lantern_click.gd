extends SceneTree
## 2막 시험판 「서쪽 등 훔치기」 화면: 타이틀 줄 → 전투 → 등을 꾹 누름 (진짜 마우스) → 들고 걸음 → 적을 누르면 내려놓음 → 다시 듦 → 출구 → 결과 창.
## 실행: Godot 콘솔 exe --headless --path . --script res://tests/ui_act2_lantern_click.gd   (-- --shot=폴더)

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


func _lamp_at(scene: DarkBattleScene, up: float) -> Vector2:
	var lamp: GimmickLantern = scene.battle.gimmick
	return scene.stage_view.global_position + scene.stage_view.foot_at(lamp.pos) - Vector2(0, up * scene.stage_view.dot())


func _wait_state(lamp: GimmickLantern, state: GimmickLantern.State, frames: int = 400) -> bool:
	for i in frames:
		if lamp.state == state:
			return true
		await process_frame
	return false


func _run() -> void:
	root.size = Vector2i(1152, 648)
	change_scene_to_file(TITLE)
	await _frames(6)
	var line: Button = root.find_child("TitleAct2Lantern", true, false)
	_check(line != null and line.is_visible_in_tree() and line.get_global_rect().end.x < 1152.0, "타이틀에 「등 훔치기」")
	await _shot("lantern_0_title")
	await _move(line.get_global_rect().get_center())
	await _button(line.get_global_rect().get_center(), true)
	await _button(line.get_global_rect().get_center(), false)
	await _frames(8)
	var scene: DarkBattleScene = current_scene as DarkBattleScene
	_check(scene != null and scene.battle.gimmick is GimmickLantern, "전투에 들어감")
	if scene == null:
		quit(1)
		return
	var logic: DarkBattleLogic = scene.battle
	var lamp: GimmickLantern = logic.gimmick
	for unit: DarkUnit in logic.stage_units:
		unit.frozen = 600.0
	await _frames(40)
	await _shot("lantern_1_idle")
	var at: Vector2 = _lamp_at(scene, 24.0)
	await _move(at)
	await _button(at, true)
	_check(lamp.holding, "등을 누르면 떼기 시작")
	for i in 200:
		if lamp.progress > 0.3:
			break
		await process_frame
	await _button(at, false)
	for i in 200:
		if lamp.progress == 0.0:
			break
		await process_frame
	_check(not lamp.holding and lamp.progress == 0.0 and lamp.state == GimmickLantern.State.HOME, "일찍 떼면 처음부터")
	await _button(at, true)
	await _frames(50)
	await _shot("lantern_2_pull")
	_check(await _wait_state(lamp, GimmickLantern.State.CARRIED), "2초 누르고 있으면 떼어 냄")
	await _button(at, false)
	_check(lamp.state == GimmickLantern.State.CARRIED, "손을 떼도 계속 듦")
	await _frames(90)
	await _shot("lantern_3_carry")
	var foe: DarkUnit = logic.stage_units.filter(func(u: DarkUnit) -> bool: return not u.is_ally())[0]
	foe.pos = Vector2(420, 380)
	logic.snatch_cd = 0.0
	await _frames(40)
	var body: Vector2 = scene.stage_view.global_position + scene.stage_view.to_view(scene.stage_view.seat(foe)) - Vector2(0, 14)
	await _move(body)
	await _button(body, true)
	await _button(body, false)
	_check(lamp.state == GimmickLantern.State.DOWN, "적을 낚아채면 등을 내려놓음")
	await _frames(12)
	await _shot("lantern_4_down")
	foe.frozen = 0.0
	foe.fleeing = false
	logic.lord_exposed = 0.0
	_check(await _wait_state(lamp, GimmickLantern.State.STOLEN, 1500), "내버려 두면 적이 주워 듦")
	await _frames(20)
	await _shot("lantern_5_stolen")
	foe.frozen = 600.0
	_check(await _wait_state(lamp, GimmickLantern.State.DOWN), "굳히면 떨어뜨림")
	at = _lamp_at(scene, 9.0)
	await _move(at)
	await _button(at, true)
	_check(await _wait_state(lamp, GimmickLantern.State.CARRIED), "바닥의 등을 다시 듦")
	await _button(at, false)
	logic.put_lord(Vector2(90, 250))
	lamp.pos = Vector2(90, 250)
	await _frames(20)
	await _shot("lantern_6_exit")
	for i in 400:
		if root.find_child("ResultPanel", true, false) != null:
			break
		await process_frame
	_check(logic.get_result() == BattleOutcome.Result.VICTORY and root.find_child("ResultRetry", true, false) != null, "출구에 닿으면 이기고 결과 창")
	await _shot("lantern_7_result")
	(root.find_child("ResultOk", true, false) as Button).pressed.emit()
	await _frames(8)
	_check(root.find_child("TitleMenu", true, false) != null, "[확인]은 타이틀로")
	print("실패 %d개" % _failures if _failures > 0 else "모두 통과")
	quit(1 if _failures > 0 else 0)
