extends Control
## 전투 화면. 규칙은 BattleLogic에 맡기고, 여기서는 보여주기와 입력만 한다.
## UI 노드는 전부 코드로 만든다 (도형 프로토타입 단계).
##
## 입력 흐름: 행동 메뉴 → (스킬/아이템 목록) → 대상 칸 클릭 → 실행

enum Pending { NONE, SKILL, ITEM, SWAP }

const ENEMY_TURN_DELAY: float = 0.8
const TURN_PREVIEW_COUNT: int = 8

@export var encounter: EncounterData = preload("res://data/encounters/forest_ambush.tres")

var _logic: BattleLogic
var _actor: BattleUnit = null

var _pending: Pending = Pending.NONE
var _pending_skill: SkillData = null
var _pending_item: ItemData = null

var _slot_views: Array[SlotView] = []
var _turn_label: Label
var _blood_label: Label
var _order_box: HBoxContainer
var _prompt_label: Label
var _menu: HFlowContainer
var _log: RichTextLabel


func _ready() -> void:
	_logic = BattleLogic.from_encounter(encounter)
	_logic.rng.randomize()
	_logic.message.connect(_add_log)
	_logic.changed.connect(_refresh)
	_build_ui()
	_advance()


# ── 턴 흐름 ───────────────────────────────────────────

## 다음 차례로 넘긴다. 적 차례면 잠깐 기다렸다가 AI가 행동한다.
func _advance() -> void:
	_actor = _logic.next_turn()
	if _actor == null:
		_show_result()
		return
	_turn_label.text = "%d라운드 — %s의 차례" % [_logic.round_number, _actor.get_display_name()]
	if _actor.team == BattleUnit.Team.PLAYER:
		_show_main_menu()
	else:
		_clear_menu("%s 움직인다…" % BattleTypes.josa(_actor.get_display_name(), "이", "가"))
		await get_tree().create_timer(ENEMY_TURN_DELAY).timeout
		_logic.run_ai_turn(_actor)
		_advance()


func _finish_player_action(turn_used: bool = true) -> void:
	_set_targeting([])
	_pending = Pending.NONE
	if turn_used or _logic.is_over():
		_advance()
	else:
		_show_main_menu()


# ── 메뉴 ──────────────────────────────────────────────

func _show_main_menu() -> void:
	_set_targeting([])
	var free_note: String = "  (박쥐: 자리 바꾸기 공짜)" if _actor.free_swap else ""
	_clear_menu("무엇을 할까?" + free_note)
	var basic: SkillData = _actor.data.basic_attack
	var attack_reason: String = _logic.skill_block_reason(_actor, basic)
	_add_button("공격" + _reason_suffix(attack_reason), attack_reason != "", basic.description,
		func() -> void: _choose_skill(basic))
	_add_button("스킬 ▸", _actor.data.skills.is_empty(), "", _show_skill_menu)
	_add_button("방어", false, "다음 차례까지 받는 피해 절반", _choose_defend)
	_add_button("아이템 ▸", false, "", _show_item_menu)
	var swap_slots: Array[int] = _logic.get_swap_slots(_actor)
	_add_button("자리 바꾸기", swap_slots.is_empty(), "같은 편 칸을 골라 자리를 바꾼다 (빈 칸으로 이동도 가능)",
		_choose_swap)


func _show_skill_menu() -> void:
	_clear_menu("스킬 — %s" % _resource_text(_actor))
	for skill in _actor.data.skills:
		var reason: String = _logic.skill_block_reason(_actor, skill)
		var label: String = "%s [%s]%s" % [skill.display_name, _cost_text(skill), _reason_suffix(reason)]
		var tooltip: String = "%s\n사용 줄: %s" % [skill.description, BattleTypes.ROW_NAMES[skill.usable_row]]
		_add_button(label, reason != "", tooltip, _choose_skill.bind(skill))
	_add_button("◂ 뒤로", false, "", _show_main_menu)


func _show_item_menu() -> void:
	_clear_menu("아이템 — 파티 공용")
	for item in _logic.items:
		var count: int = _logic.item_counts[item]
		_add_button("%s ×%d" % [item.display_name, count], count <= 0, item.description, _choose_item.bind(item))
	_add_button("◂ 뒤로", false, "", _show_main_menu)


func _choose_skill(skill: SkillData) -> void:
	if skill.target == BattleTypes.Target.ENEMY_ALL or skill.target == BattleTypes.Target.SELF:
		_logic.use_skill(_actor, skill)
		_finish_player_action()
		return
	_pending = Pending.SKILL
	_pending_skill = skill
	_ask_target("「%s」 대상을 고르세요" % skill.display_name, _logic.get_skill_targets(_actor, skill))


func _choose_defend() -> void:
	_logic.defend(_actor)
	_finish_player_action()


func _choose_item(item: ItemData) -> void:
	_pending = Pending.ITEM
	_pending_item = item
	_ask_target("%s 누구에게?" % BattleTypes.josa(item.display_name, "을", "를"), _logic.get_item_targets(_actor))


func _choose_swap() -> void:
	_pending = Pending.SWAP
	_clear_menu("어느 칸으로 옮길까?")
	_add_button("취소", false, "", _show_main_menu)
	var views: Array[SlotView] = []
	for slot in _logic.get_swap_slots(_actor):
		views.append(_view_for(_actor.team, slot))
	_set_targeting(views)


func _ask_target(prompt: String, targets: Array[BattleUnit]) -> void:
	_clear_menu(prompt)
	_add_button("취소", false, "", _show_main_menu)
	var views: Array[SlotView] = []
	for unit in targets:
		views.append(_view_for(unit.team, unit.slot))
	_set_targeting(views)


func _on_slot_pressed(view: SlotView) -> void:
	match _pending:
		Pending.SKILL:
			_logic.use_skill(_actor, _pending_skill, view.unit)
			_finish_player_action()
		Pending.ITEM:
			_logic.use_item(_actor, _pending_item, view.unit)
			_finish_player_action()
		Pending.SWAP:
			_finish_player_action(_logic.swap(_actor, view.slot))


func _show_result() -> void:
	_set_targeting([])
	var lines: PackedStringArray = []
	if _logic.get_result() == BattleLogic.Result.VICTORY:
		_turn_label.text = "승리!"
		lines.append("모은 피 +%d (영지로 가져감)" % _logic.blood_gained)
		var injured: PackedStringArray = []
		for unit in _logic.get_injured_companions():
			injured.append(unit.get_display_name())
		if not injured.is_empty():
			lines.append("부상: %s (영지 병원으로)" % ", ".join(injured))
	else:
		_turn_label.text = "패배 — 게임 오버"
		lines.append("영주가 쓰러졌다. 마지막 저장 지점으로 돌아간다.")
	_clear_menu("  /  ".join(lines))
	_add_button("다시 하기", false, "", func() -> void: get_tree().reload_current_scene())


# ── 화면 갱신 ─────────────────────────────────────────

func _refresh() -> void:
	for view in _slot_views:
		var unit: BattleUnit = _logic.unit_at(view.team, view.slot)
		view.show_unit(unit, unit != null and unit == _logic.current)
	_blood_label.text = "피 %d / %d" % [_logic.blood, _logic.max_blood]
	_refresh_turn_order()


func _refresh_turn_order() -> void:
	for child in _order_box.get_children():
		child.queue_free()
	var head := Label.new()
	head.text = "순서:"
	_order_box.add_child(head)
	var list: Array[BattleUnit] = []
	if _logic.current != null:
		list.append(_logic.current)
	list.append_array(_logic.get_turn_preview(TURN_PREVIEW_COUNT - list.size()))
	for i in list.size():
		var label := Label.new()
		label.text = list[i].get_display_name()
		var color: Color = Color(0.75, 0.85, 1.0) if list[i].team == BattleUnit.Team.PLAYER else Color(1.0, 0.7, 0.7)
		if i == 0 and list[i] == _logic.current:
			label.text = "▶ " + label.text
		else:
			color.a = 0.6
		label.add_theme_color_override("font_color", color)
		_order_box.add_child(label)


func _add_log(text: String) -> void:
	_log.append_text(text + "\n")


func _set_targeting(views: Array[SlotView]) -> void:
	for view in _slot_views:
		view.targetable = views.has(view)


func _view_for(team: BattleUnit.Team, slot: int) -> SlotView:
	for view in _slot_views:
		if view.team == team and view.slot == slot:
			return view
	return null


func _clear_menu(prompt: String) -> void:
	_prompt_label.text = prompt
	for child in _menu.get_children():
		child.queue_free()


func _add_button(text: String, disabled: bool, tooltip: String, on_press: Callable) -> void:
	var button := Button.new()
	button.text = text
	button.disabled = disabled
	button.tooltip_text = tooltip
	button.custom_minimum_size = Vector2(110, 40)
	button.pressed.connect(on_press)
	_menu.add_child(button)


func _reason_suffix(reason: String) -> String:
	return "" if reason == "" else " (%s)" % reason


func _cost_text(skill: SkillData) -> String:
	match skill.cost_type:
		BattleTypes.Cost.MP:
			return "MP %d" % skill.cost
		BattleTypes.Cost.BLOOD:
			return "피 %d" % skill.cost
	return "무료"


func _resource_text(unit: BattleUnit) -> String:
	if unit.data.is_lord:
		return "피 %d" % _logic.blood
	return "MP %d/%d" % [unit.mp, unit.data.max_mp]


# ── UI 만들기 ─────────────────────────────────────────

func _build_ui() -> void:
	var background := ColorRect.new()
	background.color = Color(0.07, 0.06, 0.1)
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(background)

	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side: String in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 16)
	add_child(margin)

	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 10)
	margin.add_child(root)

	var top := HBoxContainer.new()
	root.add_child(top)
	_turn_label = Label.new()
	_turn_label.add_theme_font_size_override("font_size", 22)
	_turn_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(_turn_label)
	_blood_label = Label.new()
	_blood_label.add_theme_font_size_override("font_size", 22)
	_blood_label.add_theme_color_override("font_color", Color(0.9, 0.2, 0.3))
	top.add_child(_blood_label)

	_order_box = HBoxContainer.new()
	_order_box.add_theme_constant_override("separation", 12)
	root.add_child(_order_box)

	var field := HBoxContainer.new()
	field.alignment = BoxContainer.ALIGNMENT_CENTER
	field.size_flags_vertical = Control.SIZE_EXPAND_FILL
	field.add_theme_constant_override("separation", 12)
	root.add_child(field)
	# 아군: [뒷줄][앞줄]  vs  적: [앞줄][뒷줄]  — 앞줄끼리 마주 본다
	field.add_child(_make_column(BattleUnit.Team.PLAYER, [3, 4], "뒷줄"))
	field.add_child(_make_column(BattleUnit.Team.PLAYER, [0, 1, 2], "앞줄"))
	var versus := Label.new()
	versus.text = "  VS  "
	versus.add_theme_color_override("font_color", Color(1, 1, 1, 0.3))
	field.add_child(versus)
	field.add_child(_make_column(BattleUnit.Team.ENEMY, [0, 1, 2], "앞줄"))
	field.add_child(_make_column(BattleUnit.Team.ENEMY, [3, 4], "뒷줄"))

	var bottom := HBoxContainer.new()
	bottom.custom_minimum_size = Vector2(0, 170)
	bottom.add_theme_constant_override("separation", 16)
	root.add_child(bottom)

	var action_box := VBoxContainer.new()
	action_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bottom.add_child(action_box)
	_prompt_label = Label.new()
	_prompt_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	action_box.add_child(_prompt_label)
	_menu = HFlowContainer.new()
	_menu.add_theme_constant_override("h_separation", 8)
	_menu.add_theme_constant_override("v_separation", 8)
	action_box.add_child(_menu)

	_log = RichTextLabel.new()
	_log.custom_minimum_size = Vector2(420, 0)
	_log.scroll_following = true
	_log.add_theme_font_size_override("normal_font_size", 13)
	bottom.add_child(_log)


func _make_column(team: BattleUnit.Team, slots: Array, title: String) -> VBoxContainer:
	var column := VBoxContainer.new()
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_theme_constant_override("separation", 6)
	var header := Label.new()
	header.text = title
	header.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	header.add_theme_color_override("font_color", Color(1, 1, 1, 0.35))
	column.add_child(header)
	for slot: int in slots:
		var view := SlotView.new(team, slot)
		view.pressed.connect(_on_slot_pressed)
		column.add_child(view)
		_slot_views.append(view)
	return column
