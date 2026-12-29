extends SceneTree
## 귀환 보상 화면의 영주 고르기 (레벨업 강화 · 강적의 심장)를 실제 클릭으로 (기본 창 1152×648)
## 실행: Godot_v4.7.2-stable_win64_console.exe --headless --path . --script res://tests/ui_reward_skill_click.gd
## 주의: user://save.json을 새로 만들었다가 지운다.

const REWARD_SCENE: String = "res://scenes/ui/reward.tscn"

var _failures: int = 0


func _initialize() -> void:
	ProjectSettings.set_setting("gui/timers/tooltip_delay_sec", 3600.0)
	create_timer(120.0).timeout.connect(func() -> void:
		print("FAIL 시간 초과 (120초) — 멈춤")
		quit(2))
	_run.call_deferred()


func _check(cond: bool, label: String) -> void:
	print("  %s %s" % ["ok  " if cond else "FAIL", label])
	if not cond:
		_failures += 1


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _click(pos: Vector2) -> void:
	var move := InputEventMouseMotion.new()
	move.position = pos
	move.global_position = pos
	root.push_input(move)
	await process_frame
	for pressed in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = pressed
		e.position = pos
		e.global_position = pos
		root.push_input(e)
		await process_frame


func _find(node: Node, prefix: String) -> Control:
	for child in node.get_children():
		if child is Control and String(child.name).begins_with(prefix) and (child as Control).is_visible_in_tree():
			return child
		var found: Control = _find(child, prefix)
		if found != null:
			return found
	return null


func _center(c: Control) -> Vector2:
	return c.get_global_rect().get_center()


## 지금 보이는 카드 하나를 누름. 고른 카드 이름을 돌려줌 ("" = 실패)
func _pick_one(gs: Node) -> String:
	_check(not gs.run.training.next_skill_pick().is_empty(), "고를 것이 있음")
	await create_timer(1.4).timeout  # 카드가 저절로 뒤집힐 때까지 (C-267)
	var card: Control = _find(current_scene, "Skill_")
	_check(card != null, "카드가 보임")
	if card == null:
		return ""
	var picked: String = String(card.name).trim_prefix("Skill_")
	await _click(_center(card))
	await _frames(5)
	return picked


func _count(node: Node, prefix: String) -> int:
	var n: int = 0
	for child in node.get_children():
		if child is Control and String(child.name).begins_with(prefix) and (child as Control).is_visible_in_tree():
			n += 1
		n += _count(child, prefix)
	return n


func _text_of(node: Node) -> String:
	var out: String = ""
	if node is Label:
		out += (node as Label).text + "\n"
	elif node is RichTextLabel:
		out += (node as RichTextLabel).get_parsed_text() + "\n"
	elif node is Button:
		out += (node as Button).text + "\n"
	for child in node.get_children():
		out += _text_of(child)
	return out


func _run() -> void:
	root.size = Vector2i(1152, 648)
	var gs: Node = root.get_node("GameState")
	gs.start_new_run()
	gs.run.opening.skip()
	gs.run.spoils.picks_left = 0  # 전리품 없이 바로 레벨업 스킬
	gs.run.levels["lord"] = 2
	change_scene_to_file(REWARD_SCENE)
	await _frames(5)
	gs.first_guide.clear()
	ConfirmBox.close_any()
	print("[영주 Lv2: 강화 셋 중 하나]")
	var offer: Dictionary = gs.run.training.next_skill_pick()
	_check((offer.get("ids", []) as Array).size() == 3 and (offer.ids as Array).all(func(id: String) -> bool: return id.begins_with("refine_")), "후보 3장 · 모두 강화 %s" % [offer.get("ids", [])])
	await _pick_one(gs)
	_check(not gs.run.training.lord_refines.is_empty() and gs.run.training.skill_offer.is_empty(), "카드를 누르면 강화되고 다음으로")
	print("[강적의 심장을 새벽에 고름]")
	gs.run.training.cards["lord"] = ["dh_stroke", "dh_bless"]
	gs.run.training.offer_heart("e_t5")
	change_scene_to_file(REWARD_SCENE)
	await _frames(5)
	ConfirmBox.close_any()
	await create_timer(1.4).timeout
	_check(_text_of(current_scene).contains("강적의 심장") and _text_of(current_scene).contains("두 획"), "제목과 바뀔 스킬 이름이 보임")
	var picked: String = (await _pick_one(gs)).trim_prefix("evolve_")
	_check(gs.run.training.is_evolved(picked) and gs.run.training.cards_of("lord").size() == 2, "카드를 누르면 모양이 바뀜 (%s), 새 스킬은 없음" % picked)
	var hid0: String = gs.run.add_hunter(2, "archer", "브란", "h_brann")
	gs.run.levels[hid0] = 3
	gs.run.training.skill_offer = {}
	_check(gs.run.training.next_skill_pick().is_empty(), "동료 3레벨: 새 규칙에선 방향 고르기가 없음 (4-4)")

	gs.delete_save()
	print("결과: %s (실패 %d)" % ["통과" if _failures == 0 else "실패", _failures])
	quit(0 if _failures == 0 else 1)
