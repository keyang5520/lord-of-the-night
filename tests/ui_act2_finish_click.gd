extends SceneTree
## 2막 19 ~ 24일 화면 (docs/changes/act2-start.md): 행렬 카드 (지킴이 · 직접 막기) → 등 지키기 · 용광로 문 · 거울의 방 · 백야등 무대 → 떠난 사람 · ★5 물음 → 카드를 꾹 눌러 약속 → 요새의 끝 장면.
## 실행: Godot 콘솔 exe --headless --path . --script res://tests/ui_act2_finish_click.gd   (그림으로 볼 때: --headless 없이 끝에 -- shot=폴더)

var _failures: int = 0
var gs: Node


func _initialize() -> void:
	ProjectSettings.set_setting("gui/timers/tooltip_delay_sec", 3600.0)
	create_timer(240.0).timeout.connect(func() -> void:
		print("FAIL 시간 초과")
		quit(2))
	_run.call_deferred()


func _check(cond: bool, label: String) -> void:
	print("  %s %s" % ["ok  " if cond else "FAIL", label])
	if not cond:
		_failures += 1


func _wait(seconds: float) -> void:
	await create_timer(seconds).timeout


func _find(node_name: String) -> Node:
	return root.find_child(node_name, true, false)


func _mouse(pos: Vector2, down: Variant = null) -> void:
	var move := InputEventMouseMotion.new()
	move.position = pos
	move.global_position = pos
	root.push_input(move)
	await process_frame
	if down == null:
		return
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = down
	e.position = pos
	e.global_position = pos
	root.push_input(e)
	await process_frame


func _press(button: Control, hold: float = 0.0) -> void:
	if button == null:
		_check(false, "누를 단추가 있음")
		return
	var pos: Vector2 = button.get_global_rect().get_center()
	await _mouse(pos, true)
	if hold > 0.0:
		await _wait(hold)
	await _mouse(pos, false)
	await _wait(0.1)


func _shot(file: String) -> void:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("shot="):
			await _wait(0.4)
			root.get_texture().get_image().save_png(a.trim_prefix("shot=").path_join(file))


func _plan() -> GDScript:
	return load("res://scripts/run/act2_plan.gd")


## 기획의 그 날 낮. 서쪽은 점령, 남쪽은 동맹. 북쪽은 22일부터 동맹
## ask = 그 날 아침의 물음 (★4 · 사과 · ★5)을 받음. 아니면 이미 받은 것으로 둠
func _day(on: int, ask: bool = false) -> void:
	gs.night_map = null
	gs.field_encounter = null
	gs.start_act2_trial(false)
	var run: Object = gs.run
	var f: Dictionary = run.field_flags
	var realms: Array = ["west", "south"] + (["north"] if on >= 22 else [])
	for realm: String in realms:
		if realm == "north":
			f["act2_north"] = true
		_plan().pick(run, realm)
		_plan().stole(f, realm)
		f["base_open:" + String(_plan().land(realm).lamp_site)] = true
		f["act2_met:" + realm] = true
		f["gate:" + realm] = true
		_plan().meet(run, realm)
		_plan().pick_branch(run, realm, "a")
		_plan().choose(f, realm, "occupy" if realm == "west" else "ally")
	run.rescue_log.place_oath_skill(0)
	f["act2_tale"] = run.territory.day - 2
	f["act2_reveal"] = "told"
	f["act2_held"] = 3
	run.territory.secret.revealed = true
	f["act2_day19"] = run.territory.day - (on - 19)
	if on >= 20 and not f.has("act2_north"):
		f["act2_north"] = true
		_plan().pick(run, "north")
	if not ask:
		f["act2_asked"] = run.territory.day
	for id: String in _plan().SCENES:
		f["act2_scene:" + id] = true


func _open_town() -> void:
	change_scene_to_file(gs.TERRITORY_SCENE)
	await _wait(0.5)
	for b: Button in root.find_children("*", "Button", true, false):
		if b.text == "하루 시작" and b.is_visible_in_tree():
			await _press(b)
			break
	await _wait(0.5)
	for b: Button in root.find_children("*", "Button", true, false):  # 땅을 얻은 다음 아침의 숲 연출은 넘김
		if b.text.begins_with("건너뛰기") and b.is_visible_in_tree() and b.name != "StorySkip":
			await _press(b)
			await _wait(1.0)
			break


## 세바스 대화창의 단추가 나올 때까지 글을 넘김
func _until(button: String) -> Control:
	for i in 80:
		await _wait(0.1)
		var b: Control = _find(button) as Control
		if b != null and b.is_visible_in_tree():
			return b
		if current_scene.talk != null:
			await _mouse(Vector2(600, 560), true)
			await _mouse(Vector2(600, 560), false)
	return null


func _battle(site: String, index: int = 0) -> Node:
	gs.run.run_day()
	gs.run.leave_territory()
	gs.night_map = gs.run.make_night_map()
	gs.night_map.recruited.connect(gs.run.rescue_log.on_rescued)
	gs.night_map.site = site
	gs.night_map.pin_here().index = index
	gs.night_map.site_work.act("fight")
	gs.field_encounter = gs.run.night_encounter(gs.night_map.fight.battle)
	change_scene_to_file(gs.BATTLE_SCENE)
	await _wait(1.2)
	return current_scene


func _run() -> void:
	root.size = Vector2i(1152, 648)
	gs = root.get_node("GameState")
	await process_frame
	print("[할 일 줄 → 지도]")
	_day(19)
	gs.run.field_flags["act2_left"] = 4
	await _open_town()
	var job: Control = null
	for b: Button in root.find_children("LandTodo_*", "Button", true, false):
		if (b.find_child("Left", true, false) as Label).text.contains("서쪽 행렬"):
			job = b
	_check(job != null and (job.find_child("Right", true, false) as Label).text == "막는 힘 0/6", "내일의 행렬이 할 일 상자에")
	await _shot("20_todo.png")
	await _press(job)
	_check(_find("Frontier_west") != null and _find("Frontier_west").find_child("Act_soldiers", true, false) != null, "누르면 지도, 병사를 미리 둘 수 있음")
	await _shot("20b_muster.png")
	await _press(_find("DayMapClose") as Control)
	_day(19, true)
	for named: String in ["h_grey", "h_rowan"]:
		for h: Dictionary in gs.run.hunter_list:
			if h.named == named:
				h["star"] = 3
	await _open_town()
	var four: Control = await _until("Four_" + String(_plan().four_due(gs.run)[0].id))
	_check(four != null, "누구의 이름을 부를지 물음")
	await _shot("20f_four.png")
	await _press(four)
	_check(_plan().four_due(gs.run).size() == 1, "한 사람이 ★4, 남은 사람은 내일")
	_day(23)
	gs.run.territory.wood = 60
	gs.run.territory.gain("beast_sinew", 8)
	gs.run.field_flags["act2_five"] = true
	await _open_town()
	await _shot("20c_todo23.png")
	await _press(_find("MainQuest") as Control)
	await _shot("20d_prep.png")
	await _press(_find("Frontier_west").find_child("Act_prep", true, false) as Control)
	_check(gs.run.field_flags.has("act2_prep:west"), "요새 준비를 삼")
	await _shot("20e_prepped.png")
	await _press(_find("DayMapClose") as Control)
	print("[행렬 카드]")
	_day(20)
	await _open_town()
	await _press(_find("MapButton") as Control)
	await _shot("21_march.png")
	var west: Control = _find("Frontier_west") as Control
	_check((west.find_child("March", true, false) as Label).text.contains("모자람"), "서쪽 카드에 오늘 밤 행렬")
	var box: Rect2 = west.get_global_rect()
	_check(box.end.y <= 648.0, "카드가 화면 안에 들어감 (%d)" % roundi(box.end.y))
	_check(not box.intersects((_find("Frontier_south") as Control).get_global_rect()), "카드끼리 안 겹침")
	await _press(west.find_child("Act_keepers", true, false) as Control)
	await _shot("22_keepers.png")
	var who: String = String(gs.run.hunter_list[0].id)
	await _press(_find("Act_keep_" + who) as Control)
	_check(_plan().power(gs.run, "west") == int(gs.run.hunter(who).star) + 1, "지킴이의 ★만큼 (점령지는 하나 더) 막는 힘")
	await _press(_find("Act_go_west") as Control)
	_check(gs.run.field_flags.get("act2_go", "") == "west", "직접 막기를 고름")
	await _shot("23_go.png")
	await _press(_find("DayMapClose") as Control)
	_day(22)
	await _open_town()
	await _press(_find("MapButton") as Control)
	await _shot("23b_two.png")
	var south: Rect2 = (_find("Frontier_south") as Control).get_global_rect()
	_check(south.end.x <= 1152.0 and south.end.y <= 590.0 and not south.intersects((_find("Frontier_north") as Control).get_global_rect()), "두 땅에 닿는 날도 카드가 화면 안에 (%d)" % roundi(south.end.y))
	print("[등 지키기]")
	_day(20)
	var scene: Node = await _battle("n_t14")
	_check(scene.battle.gimmick != null and scene.gimmick_view != null, "등 지키기가 화면에")
	await _wait(2.0)
	await _shot("24_keep.png")
	print("[용광로 문]")
	_day(21)
	_plan().stole(gs.run.field_flags, "north")
	gs.run.field_flags["act2_duel:north"] = "guard"
	gs.run.field_flags["gate:north"] = true
	scene = await _battle("n_t23")
	await _shot("25_door_shut.png")
	scene.battle.gimmick.next_open = 0.1
	for i in 80:  # 브론의 등장 연출이 끝나야 시계가 감
		await _wait(0.1)
		if scene.battle.gimmick.open_left > 0.0:
			break
	_check(scene.battle.gimmick.open_left > 0.0, "용광로 문이 열림")
	await _shot("26_door_open.png")
	scene.battle.gimmick.boss.hp = scene.battle.gimmick.boss.data.max_hp / 2
	await _wait(0.8)
	await _shot("27_door_held.png")
	print("[낮의 물음]")
	_day(23, true)
	gs.run.field_flags["act2_left"] = 4
	for h: Dictionary in gs.run.hunter_list:
		h["star"] = 4
	gs.run.refresh_hunter_units()
	await _open_town()
	gs.run.field_flags["act2_five"] = true
	await _open_town()
	for b: Button in root.find_children("LandTodo_*", "Button", true, false):
		if (b.find_child("Left", true, false) as Label).text == "떠난 사람들":
			await _press(b)
			break
	var say: Control = await _until("SorrySay")
	_check(say != null, "떠난 사람을 찾아갈지 물음")
	await _shot("28_sorry.png")
	await _press(say)
	_check(gs.run.field_flags.get("act2_sorry", "") == "say", "미안하다고 말함")
	_day(24, true)
	for h: Dictionary in gs.run.hunter_list:
		h["star"] = 4
	gs.run.refresh_hunter_units()
	await _open_town()
	var first: String = String(_plan().five_due(gs.run)[0].id)
	var five: Control = await _until("Five_" + first)
	_check(five != null, "★5로 올릴 사람을 물음")
	await _shot("29_five.png")
	await _press(five)
	_check(int(gs.run.hunter(first).star) == 5, "★5가 됨")
	_check(await _until("FiveDone") != null, "한 사람 더 묻음")
	await _press(_find("FiveDone") as Control)
	_check(_plan().question_due(gs.run) != "five" and _plan().todos(gs.run).any(func(t: Dictionary) -> bool: return t.get("open", "") == "five"), "미루면 저절로는 안 묻고 할 일에 남음")
	print("[거울의 방 · 약속]")
	_day(24)
	for h: Dictionary in gs.run.hunter_list:
		h["star"] = 5
	gs.run.refresh_hunter_units()
	gs.run.sync_party()
	scene = await _battle("e_t23", 1)
	await _shot("30_mirrors.png")
	_check(scene.battle.gimmick.left() == 3, "점령한 서쪽의 거울은 깨진 채")
	var mate: Object = scene.battle.stage_units.filter(func(u: Object) -> bool: return u.is_ally() and u != scene.battle.get_lord() and u.vow_ready)[0]
	var cards: Array = root.find_children("*", "Button", true, false).filter(func(b: Button) -> bool:
		return b.pressed.get_connections().any(func(c: Dictionary) -> bool: return c.callable.get_method() == "_press_ally" and c.callable.get_bound_arguments().has(mate)))
	_check(_find("StillButton") != null and _plan().stills(gs.run).size() == 1, "점령한 서쪽의 등: 갓을 내리는 단추")
	await _press(_find("StillButton") as Control)
	_check(scene.battle.still_used and scene.battle.vow_blind > 0.0, "누르면 모든 빛이 멈춤")
	await _shot("30b_still.png")
	_check(cards.size() == 1, "동료 카드를 찾음")
	if not cards.is_empty():
		await _press(cards[0], 0.7)
		_check(mate.vow_used, "꾹 누르면 약속 (%s)" % mate.get_display_name())
	await _shot("31_vow.png")
	scene.battle.link_unit = mate  # ★4 이어 쓰기 표시: 카드 이름표 · 스킬 칸까지의 빛
	scene.battle.link_left = 8.0
	scene.battle.carried_blood = 10
	await _shot("31b_link.png")
	_check(scene.battle.link_left > 0.0, "이어 쓰기가 보이는 동안")
	scene.battle.link_left = 0.0
	mate.vow_used = false
	await _mouse((cards[0] as Control).get_global_rect().get_center(), true)
	await _wait(0.25)
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("shot="):
			root.get_texture().get_image().save_png(a.trim_prefix("shot=").path_join("31c_hold.png"))
	await _mouse((cards[0] as Control).get_global_rect().get_center(), false)
	_check(not mate.vow_used, "짧게 눌렀다 떼면 약속은 안 씀")
	print("[백야등]")
	_day(24)
	scene = await _battle("e_t23", 2)
	await _shot("32_isolde.png")
	scene.battle.gimmick.steps = 1
	await _wait(0.5)
	await _shot("33_isolde_dim.png")
	gs.night_map.fight.resolve_battle(load("res://scripts/battle/battle_outcome.gd").Result.VICTORY)
	gs.field_encounter = null
	gs.run.field_flags.erase("act2_scene:cassian")
	change_scene_to_file("res://scenes/field/night_map.tscn")
	for i in 60:
		await _wait(0.1)
		if _find("StoryScene") != null:
			break
	_check(_find("StoryScene") != null and _find("StoryScene").script_data.id == "act2_cassian", "이긴 뒤 카시안 장면")
	await _wait(1.0)
	await _shot("34_cassian.png")
	if _find("StoryScene") != null:
		_find("StoryScene").skip()
	for i in 60:
		await _wait(0.1)
		if current_scene != null and current_scene.scene_file_path != "res://scenes/field/night_map.tscn":
			break
	_check(current_scene != null and current_scene.scene_file_path != "res://scenes/field/night_map.tscn" and gs.run.field_flags.has("act2_done"), "장면 뒤 밤이 끝나 새벽으로 (%s)" % (current_scene.scene_file_path if current_scene != null else ""))
	await _shot("35_dawn.png")
	print("실패 %d개" % _failures if _failures > 0 else "모두 통과")
	quit(1 if _failures > 0 else 0)
