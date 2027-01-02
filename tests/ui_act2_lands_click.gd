extends SceneTree
## 2막의 두 땅과 공개 화면 (docs/changes/act2-start.md): 결판 카드 (요구) → 종소리 등 훔치기 (꾹 누르면 걷고 떼면 멈춤) → 아스트라 · 오도 무대 → 점령 · 동맹 고르기 → 지킴이 · 부탁 카드 → 공개 물음 → 방어전 준비.
## 실행: Godot 콘솔 exe --headless --path . --script res://tests/ui_act2_lands_click.gd   (그림으로 볼 때: --headless 없이 끝에 -- shot=폴더)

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


func _press(button: Control) -> void:
	if button == null:
		_check(false, "누를 단추가 있음")
		return
	var pos: Vector2 = button.get_global_rect().get_center()
	await _mouse(pos, true)
	await _mouse(pos, false)
	await _wait(0.1)


func _key(code: Key) -> void:
	for down: bool in [true, false]:
		var e := InputEventKey.new()
		e.keycode = code
		e.physical_keycode = code
		e.pressed = down
		root.push_input(e)
		await process_frame


func _shot(file: String) -> void:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("shot="):
			await _wait(0.4)
			root.get_texture().get_image().save_png(a.trim_prefix("shot=").path_join(file))


func _plan() -> GDScript:
	return load("res://scripts/run/act2_plan.gd")


## 서쪽 등을 훔친 다음 날. south = 서쪽을 동맹으로 얻고 남쪽 등을 훔치러 가는 날
func _start(south: bool) -> void:
	gs.start_act2_trial(false)
	var f: Dictionary = gs.run.field_flags
	f["act2_scene:house"] = true
	_plan().pick(gs.run, "west")
	_plan().stole(f, "west")
	_plan().dawn(gs.run, [] as Array[String])
	for id: String in ["west_stolen", "west_ally", "west_occupy", "south_stolen", "south_missed", "south_ally", "south_occupy"]:
		f["act2_scene:" + id] = true
	if south:
		f["act2_met:west"] = true
		_plan().meet(gs.run, "west")
		gs.run.rescue_log.place_oath_skill(0)
		_plan().pick_branch(gs.run, "west", "a")
		_plan().choose(f, "west", "ally")
		_plan().pick(gs.run, "south")


func _open_map() -> void:
	gs.run.territory.wood = 20  # 새벽 재료로 창고가 넘쳐 「넘친 물건」 창이 지도를 막지 않게
	change_scene_to_file(gs.TERRITORY_SCENE)
	await _wait(0.5)
	for b: Button in root.find_children("*", "Button", true, false):
		if b.text == "하루 시작" and b.is_visible_in_tree():
			await _press(b)
			break
	await _wait(0.5)
	for b: Button in root.find_children("*", "Button", true, false):  # 땅을 얻은 다음 아침의 숲 연출은 넘김
		if b.text.begins_with("건너뛰기") and b.is_visible_in_tree():
			await _press(b)
			await _wait(1.0)
			break
	await _press(_find("MapButton") as Control)


## 밤으로 나가 그 칸의 전투 화면을 엶
func _battle(site: String) -> Node:
	gs.run.run_day()
	gs.run.leave_territory()
	gs.night_map = gs.run.make_night_map()
	gs.night_map.recruited.connect(gs.run.rescue_log.on_rescued)
	gs.night_map.site = site
	gs.night_map.arrive_pin()
	gs.field_encounter = gs.run.night_encounter(gs.night_map.fight.battle)
	change_scene_to_file(gs.BATTLE_SCENE)
	await _wait(1.2)
	return current_scene


## 점령 / 동맹 화면을 진짜 마우스와 키보드로: 잠긴 동맹 → 키보드로 동맹 → (되돌려) 마우스로 점령
func _choose_land() -> void:
	var flags: Dictionary = gs.night_map.flags
	var pin: Dictionary = gs.night_map.pin_here()
	var asked: Variant = flags["act2_demand:west"]
	flags.erase("act2_demand:west")
	change_scene_to_file("res://scenes/field/night_map.tscn")
	await _wait(1.0)
	await _press(_find("Pin_land_ally") as Control)
	_check((_find("LandGo") as Button).disabled and not flags.has("act2_out:west"), "요구를 안 들어줬으면 동맹은 눌러도 안 골라짐")
	await _shot("13b_locked.png")
	flags["act2_demand:west"] = asked
	var pin_before: Dictionary = pin.duplicate(true)
	var flags_before: Dictionary = flags.duplicate(true)
	change_scene_to_file("res://scenes/field/night_map.tscn")
	await _wait(1.0)
	await _shot("13_choose.png")
	await _key(KEY_ENTER)
	_check(not flags.has("act2_out:west"), "고르기 전의 Enter는 아무 일 없음")
	await _key(KEY_RIGHT)
	await _key(KEY_RIGHT)
	_check((_find("Pin_land_ally") as Button).button_pressed and not flags.has("act2_out:west"), "→ 두 번이면 동맹이 골라지고 아직 안 정해짐")
	await _shot("13c_picked.png")
	await _key(KEY_ENTER)
	_check(flags.get("act2_out:west", "") == "ally", "Enter로 동맹을 정함")
	pin.clear()
	pin.merge(pin_before)
	flags.clear()
	flags.merge(flags_before)
	change_scene_to_file("res://scenes/field/night_map.tscn")
	await _wait(1.0)
	await _press(_find("Pin_land_occupy") as Control)
	_check(not flags.has("act2_out:west"), "카드를 한 번 누르면 고르기만")
	await _press(_find("LandGo") as Control)
	await _wait(0.2)
	_check(flags.get("act2_out:west", "") == "occupy" and _find("LandChoice") == null, "아래 단추로 점령을 정하고 화면이 닫힘")


func _run() -> void:
	root.size = Vector2i(1152, 648)
	gs = root.get_node("GameState")
	await process_frame
	print("[결판 카드]")
	_start(false)
	await _open_map()
	var gold: int = gs.run.territory.gold
	await _shot("11_demand.png")
	await _press(_find("Frontier_west").find_child("Act_demand", true, false) as Control)
	_check(gs.run.field_flags.has("act2_demand:west") and gs.run.territory.gold < gold, "요구를 들어줌")
	await _press(_find("Frontier_west").find_child("Act_fold", true, false) as Control)
	_check(ConfirmBox.is_open() and gs.run.field_flags["act2_duel:west"] == "open", "접어 두기 전에 한 번 물음")
	await _shot("11b_fold.png")
	await _press(ConfirmBox.current.no_button)
	_check(not ConfirmBox.is_open() and gs.run.field_flags["act2_duel:west"] == "open", "그만두면 그대로")
	await _press(_find("Frontier_west").find_child("Act_fold", true, false) as Control)
	await _press(ConfirmBox.current.yes_button)
	_check(gs.run.field_flags["act2_duel:west"] == "folded", "한 번 더 누르면 접힘")
	gs.run.field_flags["act2_duel:west"] = "open"
	await _press(_find("DayMapClose") as Control)
	print("[아스트라]")
	gs.run.field_flags["act2_duel:west"] = "guard"
	gs.run.field_flags["gate:west"] = true
	gs.run.field_flags["act2_met:west"] = true
	_plan().meet(gs.run, "west")
	gs.run.rescue_log.place_oath_skill(0)
	var scene: Node = await _battle("w_t23")
	_check(scene.battle.gimmick != null and scene.gimmick_view != null, "냄새 장치가 화면에")
	scene.battle.gimmick._wait = 0.0
	scene.battle.gimmick._mark(Vector2(480, 300))
	await _wait(1.0)
	await _shot("12_astra.png")
	gs.night_map.fight.resolve_battle(load("res://scripts/battle/battle_outcome.gd").Result.VICTORY)
	gs.field_encounter = null
	await _choose_land()
	gs.night_map.returned = true
	gs.run.end_night_map(gs.night_map)
	gs.night_map = null
	gs.run.dawn_pending = false
	gs.run.spoils.picks_left = 0
	_plan().pick_branch(gs.run, "west", "a")
	print("[지킴이]")
	await _open_map()
	await _press(_find("Act_keepers") as Control)
	await _shot("14_keepers.png")
	var who: String = String(gs.run.hunter_list[0].id)
	await _press(_find("Act_keep_" + who) as Control)
	_check(gs.run.field_flags.get("act2_keep:west", "") == who, "지킴이를 세움")
	var legend: Rect2 = (_find("DayMapLegend") as Control).get_global_rect()
	_check(not (_find("Frontier_west") as Control).get_global_rect().intersects((_find("Frontier_south") as Control).get_global_rect()) and not (_find("Frontier_south") as Control).get_global_rect().intersects(legend), "카드끼리 안 겹침")
	await _press(_find("DayMapClose") as Control)
	print("[종소리에 맞춰 걷기]")
	_start(true)
	scene = await _battle("s_t14")
	var lamp: Object = scene.battle.gimmick
	for unit: Object in scene.battle.stage_units:
		unit.frozen = 600.0
	var at: Vector2 = scene.stage_view.get_global_transform() * (scene.stage_view.foot_at(lamp.pos) - Vector2(0, 24.0 * scene.stage_view.dot()))
	await _mouse(at, true)
	await _wait(2.6)
	_check(lamp.state == 1, "등을 꾹 눌러 뗌")
	var x: float = lamp.pos.x
	await _wait(0.8)
	_check(lamp.pos.x < x - 10.0, "누르고 있으면 걸음")
	await _shot("15_walk.png")
	await _mouse(at, false)
	await _wait(0.2)
	x = lamp.pos.x
	await _wait(0.5)
	_check(absf(lamp.pos.x - x) < 1.0, "떼면 멈춤")
	at = scene.stage_view.get_global_transform() * (scene.stage_view.foot_at(lamp.pos) - Vector2(0, 9.0 * scene.stage_view.dot()))
	await _mouse(at, true)
	await _wait(0.5)
	_check(lamp.pos.x < x - 5.0, "다시 누르면 걸음")
	await _mouse(at, false)
	lamp.dark_left = 3.0
	await _wait(0.5)
	await _shot("16_bell.png")
	print("[오도]")
	_start(true)
	_plan().stole(gs.run.field_flags, "south")
	gs.run.field_flags["act2_duel:south"] = "guard"
	gs.run.field_flags["gate:south"] = true
	scene = await _battle("s_t23")
	await _wait(1.5)
	await _shot("17_odo.png")
	print("[공개]")
	_start(true)
	_plan().stole(gs.run.field_flags, "south")
	_plan().choose(gs.run.field_flags, "south", "ally")
	gs.run.field_flags["act2_tale"] = gs.run.territory.day - 1
	gs.run.field_flags["act2_scene:letter"] = true
	gs.night_map = null
	change_scene_to_file(gs.TERRITORY_SCENE)
	await _wait(0.6)
	for b: Button in root.find_children("*", "Button", true, false):
		if b.text == "하루 시작" and b.is_visible_in_tree():
			await _press(b)
			break
	for i in 100:
		await _wait(0.1)
		if _find("StoryScene") != null:
			break
	_check(_find("StoryScene") != null and _find("StoryScene").script_data.id == "act2_reveal", "공개 장면")
	await _wait(1.0)
	await _shot("18_reveal.png")
	_find("StoryScene").skip()
	for i in 60:
		await _wait(0.1)
		if _find("RevealTell") != null and (_find("RevealTell") as Control).is_visible_in_tree():
			break
		if current_scene.talk != null:
			var pos := Vector2(600, 560)
			await _mouse(pos, true)
			await _mouse(pos, false)
	_check(_find("RevealTell") != null, "말할지 부인할지 묻는 창")
	await _shot("19_ask.png")
	await _key(KEY_ENTER)
	_check(_find("RevealTell") != null and not gs.run.field_flags.has("act2_reveal"), "고르기 전의 Enter는 아무 일 없음")
	await _key(KEY_RIGHT)
	_check((_find("RevealTell") as Button).button_pressed, "→로 첫 카드를 고름")
	await _key(KEY_ENTER)
	for i in 60:
		await _wait(0.1)
		if _find("StoryScene") != null:
			break
	_check(gs.run.field_flags.get("act2_reveal", "") == "told" and _find("StoryScene") != null, "내 입으로 말하면 그 장면으로")
	_find("StoryScene").skip()
	await _wait(0.3)
	gs.run.defense.hold_hunters()
	gs.run.leave_by_gate()
	change_scene_to_file("res://scenes/ui/dusk.tscn")
	await _wait(0.8)
	_check(_find("HuntAnyway") != null and not (_find("HuntAnyway") as Control).visible and _find("Defend") != null, "오늘 밤은 성을 지키는 것뿐")
	await _shot("20_dusk.png")
	print("실패 %d개" % _failures if _failures > 0 else "모두 통과")
	quit(1 if _failures > 0 else 0)
