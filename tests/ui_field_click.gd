extends SceneTree
## 필드 화면 UI 테스트 (기본 창 1152×648): HUD가 화면 안에 있는지, 마우스 클릭으로 걸어가는지.
## 실행: Godot_v4.7.2-stable_win64_console.exe --headless --path . --script res://tests/ui_field_click.gd
## 주의: user://save.json을 새로 만들었다가 지운다.

var _failures: int = 0


func _initialize() -> void:
	_run.call_deferred()


func _check(cond: bool, label: String) -> void:
	print("  %s %s" % ["ok  " if cond else "FAIL", label])
	if not cond:
		_failures += 1


func _run() -> void:
	root.size = Vector2i(1152, 648)
	var gs: Node = root.get_node("GameState")
	gs.start_new_run()
	gs.run.prologue = false
	change_scene_to_file(gs.FIELD_SCENE)
	for i in 10:
		await process_frame
	var field: Node = current_scene
	print("[필드 화면]")
	var inside: bool = true
	for child in field.get_node("Hud").get_children():
		if child is Control and child.visible and child.size != Vector2.ZERO:
			var rect := Rect2(child.global_position, child.size)
			if not Rect2(Vector2.ZERO, Vector2(1152, 648)).encloses(rect):
				inside = false
				print("    화면 밖: ", child.get_class(), " ", rect)
	_check(inside, "HUD(시계·얻은 것·파티·능력 버튼·안내)가 모두 화면 안")

	var before: Vector2i = gs.field.player
	var target: Vector2i = before + Vector2i(0, -3)
	var screen: Vector2 = field.get_viewport().get_canvas_transform() * field._to_screen(target)
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = true
	e.position = screen
	e.global_position = screen
	root.push_input(e)
	await create_timer(1.5).timeout
	_check(gs.field.player == target, "땅 클릭 → 그 칸까지 걸어감 (%s → %s)" % [before, gs.field.player])
	_check(gs.field.minutes >= 1 and gs.field.minutes <= 3, "실시간 시계: 1.5초 동안 1~2분 (%d분)" % gs.field.minutes)
	await _test_smooth_walk(gs, field)
	await _test_witch(gs, field)
	gs.delete_save()
	print("\n결과: %s (실패 %d)" % ["통과" if _failures == 0 else "실패", _failures])
	quit(1 if _failures > 0 else 0)


## C-012: 방향 키를 누르고 있으면 칸 사이를 미끄러지며 멈춤 없이 걷고, 칸은 도착할 때 바뀜. 벽 쪽은 방향만
func _test_smooth_walk(gs: Node, field: Node) -> void:
	print("[C-012 미끄러지는 걷기]")
	var f: FieldLogic = gs.field
	var actions: Dictionary = {"move_up": Vector2i(0, -1), "move_down": Vector2i(0, 1), "move_left": Vector2i(-1, 0), "move_right": Vector2i(1, 0)}
	# 풀숲·적·막힘 없이 5칸 곧게 갈 수 있는 쪽 (조우로 화면이 바뀌지 않게)
	var pick: String = ""
	for action: String in actions:
		var d: Vector2i = field._screen_dir_to_map(actions[action])
		var ok: bool = true
		for i in range(1, 6):
			var c: Vector2i = f.player + d * i
			if not f.can_walk(c) or f.in_brush(c) or f.enemy_at(c) != null or not f.point_at(c).is_empty():
				ok = false
		if ok:
			pick = action
			break
	_check(pick != "", "곧게 5칸 걸을 수 있는 방향이 있음")
	if pick == "":
		return
	var start: Vector2i = f.player
	var map_dir: Vector2i = field._screen_dir_to_map(actions[pick])
	Input.action_press(pick)
	var stops: int = 0
	var between: bool = false
	var tile_changes: int = 0
	var last: Vector2i = f.player
	for i in 40:  # 약 0.6초
		await process_frame
		if i > 2 and field._walk_dir == Vector2i.ZERO:
			stops += 1
		var frac: Vector2 = field._lord_pos - Vector2(f.player)
		if frac.length() > 0.05 and frac.length() < 0.95:
			between = true
		if f.player != last:
			tile_changes += 1
			last = f.player
	Input.action_release(pick)
	await create_timer(0.4).timeout
	var walked: int = maxi(absi(f.player.x - start.x), absi(f.player.y - start.y))
	_check(walked >= 2 and f.player == start + map_dir * walked, "키를 누르고 있으면 곧게 %d칸 걸음" % walked)
	_check(between, "칸 사이 자리가 화면에 보임 (순간이동 아님)")
	_check(stops == 0, "누르는 동안 칸마다 멈추지 않음 (멈춘 프레임 %d)" % stops)
	_check(field._walk_dir == Vector2i.ZERO and field._lord_pos == Vector2(f.player), "놓으면 칸 가운데에 섬")
	_check(is_equal_approx(field._step_seconds(Vector2i(1, 1)), f.rules.player_step_seconds * 1.4142), "대각선 한 칸 = 시간 ×1.41")
	# 벽: 막힌 칸이 옆에 있는 자리로 옮겨 놓고 그쪽으로 누르기
	var wall_at: Vector2i = Vector2i(-1, -1)
	var wall_action: String = ""
	for y in range(maxi(f.player.y - 12, 1), f.player.y + 12):
		for x in range(maxi(f.player.x - 12, 1), f.player.x + 12):
			var c := Vector2i(x, y)
			if not f.can_walk(c) or f.in_brush(c) or f.enemy_at(c) != null:
				continue
			for action: String in actions:
				var n: Vector2i = c + field._screen_dir_to_map(actions[action])
				if not f.can_walk(n) and f.enemy_at(n) == null:
					wall_at = c
					wall_action = action
					break
			if wall_action != "":
				break
		if wall_action != "":
			break
	_check(wall_action != "", "벽 옆 자리를 찾음")
	if wall_action == "":
		return
	f.player = wall_at
	await process_frame
	Input.action_press(wall_action)
	await create_timer(0.3).timeout
	Input.action_release(wall_action)
	await process_frame
	_check(f.player == wall_at and field._lord_pos == Vector2(wall_at) and f.facing == field._screen_dir_to_map(actions[wall_action]),
		"벽 쪽으로 누르면 안 움직이고 방향만 바뀜 (벽에 파고들지 않음)")


## C-016: 마녀의 집 문 앞에서 E → 마녀 창, [상점]에서 치유 물약을 금화로 산다. 창이 열려 있어도 밤 시계는 흐르고 걷기는 멈춤
func _test_witch(gs: Node, field: Node) -> void:
	print("[C-016 마녀의 집]")
	var f: FieldLogic = gs.field
	f.day = 3  # 늪이 열리는 밤
	f.attach_witch(gs.run.witch, 1)
	gs.run.territory.gold = 100
	f.player = f.witch_point().pos
	field._lord_pos = Vector2(f.player)
	var press := InputEventAction.new()
	press.action = "interact"
	press.pressed = true
	root.push_input(press)
	await process_frame
	await process_frame
	_check(field._witch_panel.visible, "E → 마녀 창")
	var shop: Button = _find_button(field._witch_panel, "상점")
	shop.pressed.emit()
	await process_frame
	var buy: Button = _find_button(field._witch_panel, "금화 20")
	_check(buy != null, "상점: 치유 물약 금화 20 버튼")
	if buy != null:
		buy.pressed.emit()
	await process_frame
	_check(gs.run.inventory.get("witch_heal", 0) == 1 and gs.run.territory.gold == 80, "치유 물약 1개 · 금화 −20")
	var clock: int = f.minutes
	var at: Vector2i = f.player
	Input.action_press("move_up")
	await create_timer(1.2).timeout
	Input.action_release("move_up")
	_check(f.minutes > clock and f.player == at, "창이 열려 있어도 시계는 흐르고 (%d → %d분) 걷지는 않음" % [clock, f.minutes])
	_find_button(field._witch_panel, "떠나기").pressed.emit()
	await process_frame
	_check(not field._witch_panel.visible, "떠나기 → 창 닫힘")


func _find_button(parent: Node, part: String) -> Button:
	for child in parent.get_children():
		if child is Button and (child as Button).text.begins_with(part):
			return child
		var found: Button = _find_button(child, part)
		if found != null:
			return found
	return null
