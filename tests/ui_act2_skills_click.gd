extends SceneTree
## 2막 시험판 「새 스킬 넷」 화면: 타이틀 → 전투 → 3번 사냥 순서 (차례로 클릭 · 취소 · 일찍 시작) → 4번 실 끌기 (누른 채 끌기 · 놓기) (진짜 마우스).
## 실행: Godot 콘솔 exe --headless --path . --script res://tests/ui_act2_skills_click.gd   (-- --shot=폴더)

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
	var line: Button = root.find_child("TitleAct2Skills", true, false)
	_check(line != null and line.is_visible_in_tree() and line.get_global_rect().end.x < 1152.0, "타이틀에 「새 스킬 넷」")
	await _shot("skills_0_title")
	await _click(line.get_global_rect().get_center())
	await _frames(8)
	var scene: DarkBattleScene = current_scene as DarkBattleScene
	_check(scene != null and scene.battle.orders and scene.battle.strings and scene.battle.throws and scene.battle.fogs, "네 스킬이 켜진 전투에 들어감")
	if scene == null:
		quit(1)
		return
	var logic: DarkBattleLogic = scene.battle
	var foes: Array = logic.stage_units.filter(func(u: DarkUnit) -> bool: return u.team == BattleUnit.Team.ENEMY)
	for unit: DarkUnit in logic.stage_units:
		unit.frozen = 60.0
	for i in foes.size():
		(foes[i] as DarkUnit).pos = Vector2(440 + (i % 3) * 110, 170 + (i / 3) * 150)
	await _frames(40)
	await _shot("skills_1_idle")
	var spot := func(unit: DarkUnit) -> Vector2: return scene.stage_view.global_position + scene.stage_view.to_view(scene.stage_view.seat(unit)) - Vector2(0, 14)
	await _key(KEY_3)
	_check(scene.aim != null and scene.aim.display_name == "사냥 순서", "3번 키 → 사냥 순서")
	await _click(spot.call(foes[1]))
	await _click(spot.call(foes[1]))
	_check(scene.order_picks == [foes[1]] and scene.aim != null, "같은 적은 한 번만 찍힘")
	await _button(spot.call(foes[1]), true, MOUSE_BUTTON_RIGHT)
	await _button(spot.call(foes[1]), false, MOUSE_BUTTON_RIGHT)
	_check(scene.aim == null and scene.order_picks.is_empty() and logic.carried_blood == 10, "오른쪽 클릭으로 거둠 (피 안 듦)")
	await _key(KEY_3)
	await _click(spot.call(foes[1]))
	await _click(spot.call(foes[3]))
	await _shot("skills_2_pick")
	for unit: DarkUnit in foes:
		unit.hp = 5000
	var cuts: Array[DarkUnit] = []
	logic.snatched.connect(func(unit: DarkUnit, _lit: bool, _killed: bool) -> void: cuts.append(unit))
	await _click(spot.call(foes[5]))
	_check(scene.aim == null and logic.order_queue.size() + cuts.size() == 3 and logic.carried_blood == 9, "셋을 찍으면 바로 시작")
	var drawn: int = 0
	for i in 600:
		if cuts.size() == 3 and drawn > 0 and i % 4 == 0 and scene.stage_view.fx._hunt_left <= 0.0:
			break
		drawn = maxi(drawn, scene.stage_view.fx._shots.filter(func(o: Dictionary) -> bool: return o.id == "hunt_cut").size())
		if i % 4 == 0 and i < 160:
			await _shot("skills_3_cut_%03d" % i)
		await process_frame
	_check(cuts == [foes[1], foes[3], foes[5]], "클릭하지 않아도 차례로 셋을 이어서 벰")
	_check(drawn >= 2, "칼자국이 그려지고 끝 손은 둘 (%d)" % drawn)
	await _frames(40)
	await _shot("skills_4_after")
	logic.order_queue.clear()
	logic.skill_cd["dh_mark"] = 0.0
	await _key(KEY_3)
	await _click(spot.call(foes[3]))
	await _key(KEY_3)
	_check(logic.order_queue == [foes[3]] and scene.aim == null, "하나만 찍고 키를 한 번 더 누르면 시작")
	logic.order_queue.clear()
	logic.carried_blood = 10
	var torch: DarkUnit = foes[0]
	_check(torch.torch_radius > 0.0, "첫 적은 횃불을 듦")
	await _key(KEY_4)
	var at: Vector2 = spot.call(torch)
	await _move(at)
	await _button(at, true)
	_check(scene.is_pulling() and logic.string_unit == torch and is_equal_approx(scene.time_scale(), logic.dark.string_time_scale), "4번 → 적을 누르면 실에 걸림 · 시간 50%")
	var to: Vector2 = scene.stage_to_screen(Vector2(250, 400)) - Vector2(0, 14)
	await _move(to)
	var from: Vector2 = torch.pos
	for i in 600:
		if torch.pos.distance_to(from) > 120.0:
			break
		await process_frame
	_check(torch.pos.distance_to(from) > 120.0 and torch.pos.x < from.x, "커서를 따라 끌려옴 (%s → %s)" % [from.round(), torch.pos.round()])
	await _shot("skills_5_string")
	await _button(to, false)
	_check(logic.string_unit == null and not scene.is_pulling(), "놓으면 끝")
	logic.skill_cd["dh_puppet"] = 0.0
	logic.carried_blood = 10
	await _key(KEY_4)
	await _move(spot.call(foes[4]))
	await _button(spot.call(foes[4]), true)
	_check(scene.is_pulling(), "다른 적에게 다시 걺")
	await _key(KEY_ESCAPE)
	_check(not scene.is_pulling() and current_scene == scene, "Esc로도 놓음")
	await _button(to, false)
	for unit: DarkUnit in foes:
		unit.hp = 0
	for i in 240:
		if root.find_child("ResultPanel", true, false) != null:
			break
		await process_frame
	_check(root.find_child("ResultRetry", true, false) != null, "이기면 결과 창")
	print("실패 %d개" % _failures if _failures > 0 else "모두 통과")
	quit(1 if _failures > 0 else 0)
