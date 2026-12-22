extends SceneTree
## 귀환 보상 화면 레벨업 스킬 → 확인 창 (reward_scene.gd _choose_skill). 실제 클릭 (기본 창 1152×648).
## 영주 (칸 안 참) · 동료 (칸이 차면 「하나를 잊어야」 줄) 둘 다: 카드 클릭 → 확인 창 → [예] → 다음으로 넘어가는지 (멈추지 않는지)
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


## 지금 보이는 레벨업 스킬 카드 하나를 눌러 확인 창 → [예]. 고른 스킬 id를 돌려줌 ("" = 실패)
func _pick_one(gs: Node, label: String) -> String:
	var pick: Dictionary = gs.run.next_skill_pick()
	_check(not pick.is_empty(), "%s: 레벨업 스킬 고르기가 있음 %s" % [label, pick])
	if pick.is_empty():
		return ""
	var unit_id: String = pick.unit_id
	var full: bool = gs.run.slots_full(unit_id)
	var flip_all: Control = _find(current_scene, "FlipAll")  # 카드는 뒷면으로 깔림 → 모두 뒤집기
	_check(flip_all != null, "%s: [모두 뒤집기]가 보임" % label)
	if flip_all != null:
		await _click(_center(flip_all))
		await create_timer(1.0).timeout
	var card: Control = _find(current_scene, "Skill_")
	_check(card != null, "%s: 스킬 카드가 보임" % label)
	if card == null:
		return ""
	var skill_id: String = String(card.name).trim_prefix("Skill_")
	await _click(_center(card))
	await _frames(3)
	_check(ConfirmBox.is_open(), "%s: 카드 클릭 → 확인 창이 뜸" % label)
	if not ConfirmBox.is_open():
		return ""
	var box: ConfirmBox = ConfirmBox.current
	var has_note: bool = _find(box, "") != null and _text_of(box).contains("하나를 잊어야")
	_check(has_note == full, "%s: 칸이 %s → 「하나를 잊어야」 줄 %s" % [label, "참" if full else "안 참", "있음" if has_note else "없음"])
	await _click(_center(box.yes_button))
	await _frames(5)
	_check(not ConfirmBox.is_open(), "%s: [예] → 확인 창 닫힘" % label)
	if full:
		_check(_text_of(current_scene).contains("잊어야 한다"), "%s: 칸이 차서 잊을 스킬 고르기로 넘어감" % label)
	else:
		_check(gs.run.cards_of(unit_id).has(skill_id) or gs.run.skill_offer.get("unit_id", "") != unit_id, "%s: 「%s」 배움 → 다음으로 넘어감" % [label, skill_id])
	return skill_id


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
	gs.run.picks_left = 0  # 전리품 없이 바로 레벨업 스킬
	gs.run.levels["lord"] = 2
	change_scene_to_file(REWARD_SCENE)
	await _frames(5)
	gs.first_guide.clear()
	ConfirmBox.close_any()
	print("[영주 Lv2 · 새 성장 규칙 (C-203 3-1): 영주 스킬 3개 중 1개]")
	var offer: Dictionary = gs.run.next_skill_pick()
	_check((offer.get("ids", []) as Array).size() == 3 and (offer.ids as Array).all(func(id: String) -> bool: return id.begins_with("dh_")), "후보 3장 · 모두 새 영주 스킬 %s" % [offer.get("ids", [])])
	var picked: String = await _pick_one(gs, "영주")
	_check(_count(current_scene, "Skill_") == 0 or gs.run.skill_offer.get("unit_id", "") != "lord", "고른 뒤 영주 카드가 남아 있지 않음")
	_check(gs.run.lord_equipped().has(picked) and gs.run.lord_equipped().size() == 4, "빈 칸이 있어 바로 장착 (서장을 건너뛴 런: 장막 · 속삭임 · 가호 + 고른 것 = 4칸) (%s)" % ", ".join(PackedStringArray(gs.run.lord_equipped())))
	var hid0: String = gs.run.add_hunter(2, "archer", "브란", "h_brann")
	gs.run.levels[hid0] = 3
	gs.run.skill_offer = {}
	_check(gs.run.next_skill_pick().is_empty(), "동료 3레벨: 새 규칙에선 방향 고르기가 없음 (4-4)")
	DarkBattleLogic.kinds_override = PackedStringArray()  # 아래는 옛 규칙의 동료 방향 고르기 화면 (옛 전투와 함께 단계 6에서 지움)

	# 동료: 3레벨 방향 고르기, 칸을 채워 둠
	print("[동료 Lv3 · 칸 참]")
	var hid: String = gs.run.add_hunter(2, "archer", "브람", "h_bram")
	gs.run.levels[hid] = 3
	var data: UnitData = gs.run.roster()[hid]
	var have: Array = gs.run.cards_of(hid).duplicate()
	for sid: String in data.levelup_skills:  # 칸이 찰 때까지 다른 스킬을 넣어 둠 (3레벨 방향 두 장은 빼고)
		if have.size() >= gs.run.card_slots(hid):
			break
		if not have.has(sid) and data.levelup_skills.find(sid) % 3 != 0:
			have.append(sid)
	gs.run.cards[hid] = have
	print("  (동료 칸 %d/%d, 참 = %s)" % [gs.run.cards_of(hid).size(), gs.run.card_slots(hid), gs.run.slots_full(hid)])
	gs.run.skill_offer = {}
	change_scene_to_file(REWARD_SCENE)
	await _frames(5)
	gs.first_guide.clear()
	ConfirmBox.close_any()
	await _pick_one(gs, "동료")

	if FileAccess.file_exists("user://save.json"):
		DirAccess.remove_absolute("user://save.json")
	print("결과: %s (실패 %d)" % ["통과" if _failures == 0 else "실패", _failures])
	quit(0 if _failures == 0 else 1)
