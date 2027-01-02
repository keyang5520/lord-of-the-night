extends SceneTree
## 밤 지도의 안내 (1막 의견): 못 돌아오는 칸의 물음 → 아니오 → 귀환 물음 · 지금 할 일 · 의뢰 표시 · 그림 카드와 손놀이
## 실행: python tests/run_tests.py ui_night_guide_click

var _failures: int = 0
var gs: Node
var scene: NightMapScene


func _initialize() -> void:
	_go.call_deferred()


func _check(cond: bool, label: String) -> void:
	print("  ok   " if cond else "  FAIL ", label)
	if not cond:
		_failures += 1


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _click(at: Vector2) -> void:
	for down: bool in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = down
		e.position = at
		e.global_position = at
		root.push_input(e)
		await _frames(2)


func _go() -> void:
	root.size = Vector2i(1152, 648)
	gs = root.get_node("GameState")
	gs.guide_set_on(false)
	gs.start_test_run("res://data/run/test_mid_day9.json")
	gs.run.night_index += 1
	var board: QuestBoard = gs.run.territory.quest_board
	board.active.clear()
	board.active.append(board._make(QuestBoard.data("wolf_pack"), gs.run.rng))
	scene = (load(gs.NIGHT_MAP_SCENE) as PackedScene).instantiate()
	root.add_child(scene)
	current_scene = scene
	await _frames(30)
	var night: NightMapLogic = gs.night_map
	night.rules = night.rules.duplicate()
	night.rules.small_chance = ""
	print("[지금 할 일 · 의뢰]")
	var panel: Control = scene.find_child("QuestPanel", true, false)
	_check(panel.find_child("GuideHead", true, false) != null and panel.find_child("GuideLine", true, false) != null, "「오늘 밤 갈 곳」과 길 안내 줄")
	var errand: Array = scene.quest_rows().filter(func(r: Dictionary) -> bool: return String(r.kind) == "errand")
	_check(panel.is_visible_in_tree() and errand.size() == 1 and panel.find_children("QuestTitle", "Label", true, false).any(func(l: Label) -> bool: return l.text == String(errand[0].name)), "받은 의뢰도 카드로 보임 (%s)" % errand)
	_check(not night.quests.marks().is_empty(), "의뢰 자리 표시 %s" % [night.quests.marks().keys()])
	print("[채집: 그림 카드 → 손놀이]")
	night.site = "w_t1"
	night.pins["w_t1"] = night.pins_maker.make_pin("gather", "w_t1", night.load_events())
	scene._show_pin()
	await _frames(4)
	var card: Button = scene.find_child("Pin_gather_herb", true, false)
	_check(card != null and card.icon != null and scene.find_child("PinPicture", true, false) != null, "장면 그림 + 그림 카드")
	await _click(card.get_global_rect().get_center())
	var play: HandPlayView = scene.find_child("HandPlay", true, false)
	_check(play != null and not bool(night.pins["w_t1"].done), "카드를 누르면 손놀이 (아직 안 받음)")
	if play != null:
		for i in 400:
			if play.play.over:
				break
			play._press(play._spots[play.play.lit])
			await _frames(1)
		await create_timer(HandPlayView.LINGER + 0.4).timeout
	_check(int(night.loot.get("herb", 0)) == 8 and not (scene.find_child("PinPanel", true, false) as Control).visible, "다 맞히면 약초 6 + 2 (%d)" % int(night.loot.get("herb", 0)))
	night.pins["w_t1"] = night.pins_maker.make_pin("gather", "w_t1", night.load_events())
	scene._show_pin()
	await _frames(4)
	await _click((scene.find_child("Pin_gather_meat", true, false) as Button).get_global_rect().get_center())
	await _click((scene.find_child("HandPlaySkip", true, false) as Button).get_global_rect().get_center())
	_check(int(night.loot.get("meat", 0)) == 3, "[건너뛰기] → 기본 고기 3 (%d)" % int(night.loot.get("meat", 0)))
	print("[의뢰를 다 채운 순간]")
	board.active.append(board._make(QuestBoard.data("lost_family"), gs.run.rng))
	night.quests.rows = board.night_rows()
	scene._refresh()
	night.pins["w_t1"] = night.pins_maker.make_pin("lost", "w_t1", night.load_events())
	scene._show_pin()
	await _frames(4)
	var take: Array = scene.find_child("PinPanel", true, false).find_children("*", "Button", true, false).filter(func(b: Button) -> bool: return b.is_visible_in_tree() and b.text.contains("성으로 데려간다"))
	_check(take.size() == 1, "「성으로 데려간다」 카드")
	if not take.is_empty():
		await _click((take[0] as Button).get_global_rect().get_center())
	_check(night.quest_rescued == 1 and bool(night.pins["w_t1"].done), "데려옴")
	var ended: Array = scene.quest_rows().filter(func(r: Dictionary) -> bool: return String(r.text).contains("길 잃은 가족 찾기"))
	_check(ended.size() == 1 and String(ended[0].note).contains("새벽에"), "할 일 칸이 멈추지 않고 「다 했습니다」 %s" % [ended])
	print("[못 돌아오는 칸]")
	night.minutes = night.night_length - 40
	scene._refresh()
	var late: Array = night.reach_states().keys().filter(func(id: String) -> bool: return String(night.reach_states()[id]) == NightMapLogic.REACH_LATE)
	_check(not late.is_empty(), "새벽 직전: 가면 늦는 칸 %d곳" % late.size())
	if not late.is_empty():
		_check(night.reach_line(String(late[0])).contains("못 돌아"), "까닭 한 줄 (%s)" % night.reach_line(String(late[0])))
		var went: Array = []
		var near: Array = late.filter(func(id: String) -> bool: return night.can_move(id))
		_check(not near.is_empty(), "그 가운데 옆 칸 %s" % [near])
		scene._ask_late(String(near[0]), func() -> void: went.append(1))
		await _frames(4)
		_check(ConfirmBox.is_open() and root.find_child("HomeRing", true, false) != null, "묻는 동안 [귀환]에 고리")
		ConfirmBox.current.close(false)
		await _frames(4)
		_check(ConfirmBox.is_open() and went.is_empty() and not night.returned, "아니오 → 지금 돌아갈지 물음")
		ConfirmBox.current.close(false)
		await _frames(4)
		_check(not ConfirmBox.is_open() and not night.returned, "또 아니오 → 그 자리에 그대로")
	print("모두 통과" if _failures == 0 else "실패 %d개" % _failures)
	quit(1 if _failures > 0 else 0)
