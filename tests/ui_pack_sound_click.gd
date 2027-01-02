extends SceneTree
## 빈 소리 채우기: 버튼은 한 번에 한 소리 · 전투의 타격과 재주 · 밤 지도 · 공사 · 배경 소리. 팩 (assets/audio/pack)이 없어도 통과해야 함.
## 실행: Godot --path . --script res://tests/ui_pack_sound_click.gd (창으로 켜면 진짜로 나는지도 봄)

var _failures: int = 0
var ui: UiSounds


func _initialize() -> void:
	create_timer(90.0).timeout.connect(func() -> void:
		print("FAIL 시간 초과")
		quit(2))
	_run.call_deferred()


func _check(ok: bool, text: String) -> void:
	print("  %s %s" % ["ok  " if ok else "FAIL", text])
	if not ok:
		_failures += 1


func _frames(n: int) -> void:
	for i in n:
		await process_frame


## does를 한 뒤 두 프레임 안에 난 소리들 {이름: 횟수}
func _heard(does: Callable) -> Dictionary:
	await create_timer(0.06).timeout  # 같은 소리의 사이
	ui.played.clear()
	does.call()
	await _frames(2)
	return ui.played.duplicate()


func _click(at: Vector2) -> void:
	for down: bool in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = down
		event.position = at
		event.global_position = at
		root.push_input(event, true)


func _esc() -> void:
	var event := InputEventKey.new()
	event.keycode = KEY_ESCAPE
	event.pressed = true
	root.push_input(event)


func _run() -> void:
	root.size = Vector2i(1152, 648)
	await process_frame
	var gs: Node = root.get_node("GameState")
	ui = UiSounds.now
	GameSettings.now.sfx_volume = 0.5
	await _buttons()
	await _battle()
	await _night(gs)
	await _town(gs)
	_check(LicenseText.HEAD.contains("Leohpaz") and LicenseText.HEAD.contains("TomMusic"), "저작권 화면에 두 제작자의 이름")
	gs.end_run()
	gs.delete_save()
	print("\n결과: 실패 %d" % _failures)
	quit(1 if _failures > 0 else 0)


func _buttons() -> void:
	print("[버튼]")
	var layer := CanvasLayer.new()
	layer.layer = 120
	root.add_child(layer)
	var b := Button.new()
	b.text = "아무 버튼"
	b.position = Vector2(20, 20)
	b.size = Vector2(160, 40)
	layer.add_child(b)
	await _frames(2)
	_check(await _heard(_click.bind(Vector2(60, 40))) == {"click": 1}, "누르면 click 하나")
	b.disabled = true
	_check(await _heard(_click.bind(Vector2(60, 40))) == {"denied": 1}, "흐린 버튼은 denied 하나")
	b.disabled = false
	b.text = "닫기"
	_check(await _heard(_click.bind(Vector2(60, 40))) == {"cancel": 1}, "[닫기]는 cancel")
	b.text = "사기"
	b.pressed.connect(func() -> void: UiSounds.cue("trade"), CONNECT_ONE_SHOT)
	_check(await _heard(_click.bind(Vector2(60, 40))) == {"trade": 1}, "사고팔기가 click을 이김")
	b.pressed.connect(func() -> void: UiSounds.cue("portal"), CONNECT_ONE_SHOT)
	_check(await _heard(_click.bind(Vector2(60, 40))) == {"portal": 1}, "누르자마자 난 세상의 소리도 click을 이김")
	layer.remove_child(b)
	layer.add_child(b)
	_check(await _heard(_click.bind(Vector2(60, 40))) == {"click": 1}, "떼었다 다시 붙여도 한 번만")
	GameSettings.now.sfx_volume = 0.0
	_check((await _heard(_click.bind(Vector2(60, 40)))).is_empty(), "효과음 0이면 안 남")
	GameSettings.now.sfx_volume = 0.5
	layer.queue_free()
	var box: ConfirmBox = ConfirmBox.ask("물음")
	_check(await _heard(func() -> void: box.yes_button.pressed.emit()) == {"confirm": 1}, "[예]는 confirm")
	box = ConfirmBox.ask("물음")
	_check(await _heard(func() -> void: box.no_button.pressed.emit()) == {"cancel": 1}, "[아니오]는 cancel")
	ConfirmBox.ask("물음")
	_check(await _heard(_esc) == {"cancel": 1} and not ConfirmBox.is_open(), "Esc로 닫아도 cancel")


func _battle() -> void:
	print("[전투]")
	change_scene_to_file("res://scenes/battle/dark_battle.tscn")
	await _frames(6)
	var scene: Control = current_scene
	var logic: DarkBattleLogic = scene.get("battle")
	scene.set("paused", true)
	var view: DarkStageView = scene.get("stage_view")
	var fx: DarkSkillFx = view.fx
	var n: Dictionary = fx.sfx.played
	var ally: DarkUnit = logic.stage_units.filter(func(u: DarkUnit) -> bool: return u.is_ally())[0]
	var foes: Array = logic.stage_units.filter(func(u: DarkUnit) -> bool: return not u.is_ally())
	var foe: DarkUnit = foes[0]
	foe.ranged = false
	ally.ranged = false
	foe.data = foe.data.duplicate()
	n.clear()
	foe.data.faction = "bandit"
	logic.hit.emit(foe, ally, 1, {"counter": false})
	_check(n == {"melee": 1}, "가까운 보통 공격 = melee %s" % n)
	n.clear()
	foe.data.faction = "werewolf"
	logic.hit.emit(foe, ally, 1, {"counter": false})
	_check(n == {"bite": 1}, "짐승은 bite %s" % n)
	n.clear()
	logic.hit.emit(foe, logic.get_lord(), 1, {"lord": true})
	_check(n == {"hurt": 1}, "미라벨이 맞으면 hurt만 %s" % n)
	n.clear()
	logic.hit.emit(null, foe, 1, {"dot": true})
	_check(n.is_empty(), "출혈 피해는 조용함 %s" % n)
	foe.ranged = true
	logic.hit.emit(foe, ally, 1, {"counter": false})
	var at_once: bool = n == {"bow": 1}
	fx.advance(0.3)
	_check(at_once and n == {"bow": 1, "arrow": 1}, "활: 쏠 때 bow, 화살 그림이 닿을 때 arrow %s" % n)
	n.clear()
	logic.role_used.emit(ally, "pull", {"target": foe})
	fx.advance(0.1)
	var early: bool = n.has("shield")
	fx.advance(0.15)
	_check(not early and n.get("shield", 0) == 1, "브란: 방패가 땅에 닿을 때 (화면이 울릴 때)")
	n.clear()
	logic.role_used.emit(ally, "trap", {"at": foe.pos})
	fx.advance(0.5)
	var quiet: bool = n.is_empty()
	for branch: String in ["", "a", "b"]:
		logic.role_used.emit(null, "snap", {"target": foe, "at": foe.pos, "from": foe.pos, "branch": branch})
		fx.advance(0.6)
	_check(quiet and n == {"trap": 3}, "하겐: 놓을 때는 조용하고 물 때 trap %s" % n)
	n.clear()
	logic.role_used.emit(ally, "douse", {"at": foe.pos})
	fx.advance(0.5)
	_check(n == {"bow": 1, "douse": 1}, "세라: 쏘고, 모닥불에 닿으면 douse %s" % n)
	n.clear()
	logic.role_used.emit(ally, "torch", {"target": foe, "branch": ""})
	fx.advance(0.5)
	_check(n == {"bow": 1}, "횃불을 떨어뜨릴 때는 bow만 %s" % n)
	n.clear()
	logic.knocked_out.emit(foe, false)
	logic.knocked_out.emit(ally, false)
	_check(n == {"enemy_down": 1, "ally_down": 1}, "쓰러짐: 적과 동료가 다름 %s" % n)
	foe.subdued = true
	logic.knocked_out.emit(foe, false)
	foe.subdued = false
	_check(n.enemy_down == 1, "포로로 잡은 적은 쓰러지는 소리가 없음")
	if DisplayServer.get_name() != "headless" and SoundFiles.stream("p_melee") != null:
		fx.sfx.play("ally_down")
		_check(fx.sfx.get_children().any(func(p: AudioStreamPlayer) -> bool: return p.playing and p.stream.resource_path.contains("/pack/")), "팩 소리가 진짜로 남")


func _night(gs: Node) -> void:
	print("[밤 지도]")
	OpeningCutscene.skip_next = true
	gs.start_test_run("res://data/run/test_mid_day6.json")
	gs.run.opening.skip()
	change_scene_to_file(gs.NIGHT_MAP_SCENE)
	await _frames(10)
	await create_timer(0.5).timeout
	var scene: Control = current_scene
	var night: NightMapLogic = gs.night_map
	_check(gs.ambience.playing == "night", "밤 숲이 깔림 (%s)" % gs.ambience.playing)
	var heard: Dictionary = await _heard(func() -> void:
		night.site_work.add_loot("gold", 5)
		night.site_work.add_loot("plank", 2))
	_check(heard == {"loot": 1}, "전리품 여럿도 한 번 %s" % heard)
	await create_timer(0.5).timeout
	heard = await _heard(func() -> void:
		night.site_work.add_loot("blood", 5)
		night.site_work.add_loot("gold", -1))
	_check(heard.is_empty(), "피 · 쓴 금화는 조용함 %s" % heard)
	ui.played.clear()
	var to: String = ""
	for s: Dictionary in night.map.sites:
		if night.can_move(String(s.id)):
			to = String(s.id)
			break
	scene.call("_fly_begin", to, [to])
	for i in 200:
		await process_frame
		if ui.played.has("step_3"):
			break
	_check(to != "" and ui.played.get("step_1", 0) == 1 and ui.played.get("step_2", 0) == 1 and ui.played.get("step_3", 0) == 1, "한 번 움직이면 세 걸음 %s" % ui.played)
	heard = await _heard(func() -> void: scene.call("_portal_ring", true))
	_check(heard.get("portal", 0) == 1, "보라 고리가 오므라들 때 portal")


func _town(gs: Node) -> void:
	print("[낮 영지]")
	gs.start_test_run("res://data/run/test_mid_day6.json")
	gs.run.opening.skip()
	gs.run.dawn_pending = false
	change_scene_to_file(gs.TERRITORY_SCENE)
	await _frames(12)
	var scene: TerritoryScene = current_scene
	var t: TerritoryLogic = scene.terr
	scene.day_speed = 0
	await create_timer(0.3).timeout
	_check(gs.ambience.playing == "day", "낮 숲이 깔림 (%s)" % gs.ambience.playing)
	scene.in_cellar = true
	await create_timer(0.3).timeout
	_check(gs.ambience.playing == "", "지하실에서는 멎음")
	scene.in_cellar = false
	var was: float = scene.minute
	scene.minute = TerritoryHud.DAY_START + t.rules.dusk_minute
	await create_timer(0.3).timeout
	_check(gs.ambience.playing == "night", "해가 지면 밤 숲으로")
	scene.minute = was
	var b: Dictionary = {}
	for x in t.buildings:
		if x.id == "house" and int(x.days_left) == 0:
			b = x
			break
	b.days_left = 1
	b.erase("need")
	b.work_min = 0.0
	b.build_min = 10.0
	var heard: Dictionary = await _heard(func() -> void: t.add_build_work(b, 1.0))
	_check(heard == {"hammer": 1}, "첫 손을 대면 hammer %s" % heard)
	heard = await _heard(func() -> void: t.add_build_work(b, 1.0))
	_check(heard.is_empty(), "짓는 동안은 조용함 %s" % heard)
	heard = await _heard(func() -> void: t.add_build_work(b, 20.0))
	_check(heard == {"built": 1}, "다 지으면 built %s" % heard)
