extends SceneTree
## 2막 시험판 「내던지기」 화면: 타이틀 줄 → 전투 → 1번 → 적을 누르고 당겼다 놓기 (진짜 마우스) → 날아감 · 취소 · 덜 당김 · 결과 창에서 다시 / 타이틀로.
## 실행: Godot 콘솔 exe --headless --path . --script res://tests/ui_act2_throw_click.gd   (-- --shot=폴더)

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


func _run() -> void:
	root.size = Vector2i(1152, 648)
	change_scene_to_file(TITLE)
	await _frames(6)
	var line: Button = root.find_child("TitleAct2Throw", true, false)
	_check(line != null and line.is_visible_in_tree(), "타이틀에 「2막 전투 (시험판) · 내던지기」")
	var quit_line: Button = root.find_child("TitleQuit", true, false)
	_check(quit_line.get_global_rect().end.y < 620.0, "메뉴가 창 안에 들어감 (맨 아래 %.0f)" % quit_line.get_global_rect().end.y)
	await _shot("throw_0_title")
	await _move(line.get_global_rect().get_center())
	await _button(line.get_global_rect().get_center(), true)
	await _button(line.get_global_rect().get_center(), false)
	await _frames(8)
	var scene: DarkBattleScene = current_scene as DarkBattleScene
	_check(scene != null and scene.battle.throws, "전투에 들어감")
	if scene == null:
		quit(1)
		return
	var logic: DarkBattleLogic = scene.battle
	var foes: Array = logic.stage_units.filter(func(u: DarkUnit) -> bool: return u.team == BattleUnit.Team.ENEMY)
	for unit: DarkUnit in foes:
		unit.frozen = 60.0
	for unit: DarkUnit in logic.stage_units:
		if unit.is_ally():
			unit.frozen = 60.0
	for id: String in logic.skill_cd:
		logic.skill_cd[id] = 0.0
	(foes[0] as DarkUnit).pos = Vector2(560, 250)
	(foes[1] as DarkUnit).pos = Vector2(470, 262)
	(foes[2] as DarkUnit).pos = Vector2(440, 238)
	await _frames(40)
	await _shot("throw_1_idle")
	var target: DarkUnit = foes[0]
	await _key(KEY_1)
	_check(scene.aim != null and scene.aim.display_name == "내던지기", "1번 키 → 내던지기 조준")
	var at: Vector2 = scene.stage_view.global_position + scene.stage_view.to_view(scene.stage_view.seat(target)) - Vector2(0, 14)
	var away: Vector2 = at + (scene.stage_view.to_view(Vector2(100, 0)) - scene.stage_view.to_view(Vector2.ZERO))
	await _move(at)
	await _button(at, true)
	_check(scene.throw_unit == target and scene.line_on, "적을 누르면 잡음")
	await _button(at, false)
	_check(target.fly == Vector2.ZERO and scene.aim != null and logic.carried_blood == 8, "안 당기고 놓으면 그대로 (조준은 남음)")
	await _button(at, true)
	await _move(away)
	_check(is_equal_approx(scene.time_scale(), logic.dark.throw_time_scale), "당기는 동안 시간 15%")
	await _shot("throw_2_pull")
	await _button(away, true, MOUSE_BUTTON_RIGHT)
	await _button(away, false, MOUSE_BUTTON_RIGHT)
	_check(scene.aim == null and scene.throw_unit == null, "오른쪽 클릭으로 거둠")
	await _button(away, false)
	await _key(KEY_1)
	await _move(at)
	await _button(at, true)
	await _move(away)
	var end: Vector2 = logic.throw_preview(target, scene.throw_spot()).end
	await _button(away, false)
	_check(scene.aim == null and logic.carried_blood == 6, "놓으면 던짐 · 지닌 피 −2")
	var burst: int = 0
	for i in 40:
		if target.fly == Vector2.ZERO:
			break
		var now: int = scene.stage_view.fx._shots.filter(func(o: Dictionary) -> bool: return o.id == "bump").size()
		if now > burst:
			burst = now
			await _frames(4)
			await _shot("throw_3_fly_%d" % burst)
		await process_frame
	_check(burst == 2, "길에 있는 둘 모두에게서 충돌 이펙트 (%d)" % burst)
	for i in 120:
		if target.fly == Vector2.ZERO:
			break
		await process_frame
	_check(target.pos.distance_to(end) < 30.0, "본 자리에 떨어짐 (%s · %s)" % [target.pos.round(), end.round()])
	await _frames(10)
	await _shot("throw_4_land")
	await _key(KEY_3)
	var fog: Vector2 = scene.stage_view.global_position + scene.stage_view.to_view(Vector2(440, 250))
	await _move(fog)
	await _button(fog, true)
	await _button(fog, false)
	_check(logic.in_fog((foes[2] as DarkUnit).pos), "3번 → 자리 클릭 = 피안개")
	var before: int = (foes[2] as DarkUnit).hp
	for i in 200:
		if (foes[2] as DarkUnit).hp < before:
			break
		await process_frame
	_check((foes[2] as DarkUnit).hp < before, "안의 적의 피가 닳음")
	await _shot("throw_6_fog")
	(foes[4] as DarkUnit).pos = Vector2(640, 250)
	logic.skill_cd["dh_tether"] = 0.0
	await _frames(30)
	await _key(KEY_1)
	at = scene.stage_view.global_position + scene.stage_view.to_view(scene.stage_view.seat(foes[4])) - Vector2(0, 14)
	away = at + (scene.stage_view.to_view(Vector2(62, 0)) - scene.stage_view.to_view(Vector2.ZERO))
	await _move(at)
	await _button(at, true)
	await _move(away)
	await _shot("throw_7_into_fog")
	await _button(away, false)
	var soaked: Array[int] = []
	logic.hit.connect(func(_a: BattleUnit, _v: BattleUnit, amount: int, info: Dictionary) -> void:
		if bool(info.get("soaked", false)):
			soaked.append(amount))
	for i in 300:
		if not soaked.is_empty():
			break
		await process_frame
	_check(soaked == [logic.fog_damage() * 2], "던져 넣은 적은 닳는 피해 2배 (%s)" % [soaked])
	await _frames(3)
	await _shot("throw_8_soaked")
	for unit: DarkUnit in foes:
		unit.hp = 0
	for i in 240:
		if root.find_child("ResultPanel", true, false) != null:
			break
		await process_frame
	var again: Button = root.find_child("ResultRetry", true, false)
	_check(again != null, "이기면 결과 창")
	await _shot("throw_5_result")
	if again != null:
		again.pressed.emit()
		await _frames(8)
		_check(current_scene is DarkBattleScene and (current_scene as DarkBattleScene).battle.throws, "[다시 사냥] = 같은 시험판")
		(current_scene as DarkBattleScene).battle.get_lord().hp = 0
		(current_scene as DarkBattleScene).finish()
		await _frames(4)
		(root.find_child("ResultOk", true, false) as Button).pressed.emit()
		await _frames(8)
		_check(root.find_child("TitleMenu", true, false) != null, "[확인]은 타이틀로")
	print("실패 %d개" % _failures if _failures > 0 else "모두 통과")
	quit(1 if _failures > 0 else 0)
