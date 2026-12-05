extends Control
## 전투 화면. 규칙은 BattleLogic에 맡기고, 여기서는 보여주기와 입력만 한다.
## UI 노드는 전부 코드로 만든다 (도형 프로토타입 단계).
##
## 진영 턴 (battle.md 3장): 아군 턴에는 행동력이 남은 아군을 골라 번갈아 움직이고,
## 모두 쓰거나 "턴 종료"면 적 턴. 적은 자리 순서대로 한 명씩 움직인다.
## 입력 흐름: (캐릭터 고르기) → 행동 메뉴 → (스킬/아이템 목록) → 대상 칸 클릭 → 실행

enum Pending { NONE, SKILL, ITEM, SWAP, SUBDUE }

const ENEMY_ACTION_DELAY: float = 0.6

const SELECT_SCENE: String = "res://scenes/battle/battle_select.tscn"
const REWARD_SCENE: String = "res://scenes/ui/reward.tscn"

## 전투 선택 메뉴를 거치지 않고 이 씬을 바로 실행(F6)할 때 쓰는 기본 전투
@export var encounter: EncounterData = preload("res://data/encounters/stage1_01.tres")

var _logic: BattleLogic
var _actor: BattleUnit = null

var _pending: Pending = Pending.NONE
var _pending_skill: SkillData = null
var _pending_item: ItemData = null

var _slot_views: Array[SlotView] = []
var _turn_label: Label
var _order_box: HBoxContainer
var _prompt_label: Label
var _menu: HFlowContainer
var _log: RichTextLabel
## 연출 (C-013): 화면 효과(갈증·번쩍) · 피 튀김 층
var _screen_fx: ScreenFx
var _fx: BattleFx


func _ready() -> void:
	var run: RunState = GameState.run
	if run != null and GameState.field_encounter != null:
		encounter = GameState.field_encounter  # 필드에서 만난 전투
	elif run != null:
		encounter = run.current_encounter()
	elif GameState.selected_encounter != null:
		encounter = GameState.selected_encounter
	_logic = BattleLogic.from_encounter(encounter, run)
	_logic.rng.randomize()
	_logic.message.connect(_add_log)
	_logic.changed.connect(_refresh)
	_build_ui()
	_logic.struck.connect(func(unit: BattleUnit, _damage: int, crit: bool) -> void: _fx.on_struck(_view_for(unit.team, unit.slot), unit, crit))
	_logic.fell.connect(func(unit: BattleUnit) -> void: _fx.on_fell(_view_for(unit.team, unit.slot), unit))
	_logic.hp_paid.connect(func(unit: BattleUnit, amount: int) -> void: _fx.on_hp_paid(_view_for(unit.team, unit.slot), amount))
	_next_side()


# ── 턴 흐름 ───────────────────────────────────────────

## 지금 진영 턴을 끝내고 다음 진영 턴으로. 적 턴이면 행동 사이사이 잠깐 기다리며 AI가 움직인다.
func _next_side() -> void:
	_actor = null
	_set_targeting([])
	_pending = Pending.NONE
	if not _logic.next_side():
		_show_result()
		return
	if _logic.side == BattleUnit.Team.PLAYER:
		_select_next_ready_ally()
		return
	await _run_enemy_turn()
	_next_side()


func _run_enemy_turn() -> void:
	_update_turn_label()
	_clear_menu("적 턴…")
	for enemy in _logic.get_enemy_turn_order():
		if _logic.is_over():
			break
		if not enemy.is_active() or enemy.ap <= 0:
			continue
		_logic.current = enemy
		_update_turn_label()
		_refresh()
		while true:
			await get_tree().create_timer(ENEMY_ACTION_DELAY).timeout
			if not _logic.ai_step(enemy):
				break
	_logic.current = null
	await get_tree().create_timer(ENEMY_ACTION_DELAY).timeout


## 행동력이 남은 아군 중 첫 번째를 고른다. 아무도 없으면 적 턴으로
func _select_next_ready_ally() -> void:
	var ready: Array[BattleUnit] = _logic.get_ready_allies()
	if ready.is_empty():
		_next_side()
		return
	_select_actor(ready[0])


func _select_actor(unit: BattleUnit) -> void:
	_actor = unit
	_logic.current = unit
	_update_turn_label()
	_refresh()
	_show_main_menu()


func _update_turn_label() -> void:
	var who: String = "아군 턴" if _logic.side == BattleUnit.Team.PLAYER else "적 턴"
	var title: String = encounter.title
	if GameState.run != null:
		title = "%s · %s" % [GameState.run.progress_text(), encounter.title]
	var text: String = "%s · %d라운드 — %s" % [title, _logic.round_number, who]
	if _logic.enrage_bonus() > 0.0:
		text += " · 광폭화 +%d%%" % roundi(_logic.enrage_bonus() * 100)
	elif _logic.round_number >= _logic.rules.dawn_round:
		text += " · 동이 터온다"
	if _logic.current != null:
		text += " (%s)" % _logic.current.get_display_name()
	_turn_label.text = text


## 아군 행동 하나가 끝난 뒤: 이 캐릭터의 행동력이 남으면 메뉴로, 없으면 다음 아군, 모두 없으면 적 턴
func _after_player_action() -> void:
	_set_targeting([])
	_pending = Pending.NONE
	if _logic.is_over():
		_next_side()
	elif _actor.is_active() and _actor.ap > 0:
		_show_main_menu()
	else:
		_select_next_ready_ally()


# ── 메뉴 ──────────────────────────────────────────────

func _show_main_menu() -> void:
	_set_targeting([])
	var rules: BattleRules = _logic.rules
	_clear_menu("%s — %s" % [_actor.get_display_name(), _resource_text(_actor)])

	# 행동력이 남은 아군 + 반격 자세인 아군(골라도 행동은 막혀 있음)으로 바꿀 수 있다
	for ally in _logic.allies_of(_actor):
		if ally == _actor or not (ally.ap > 0 or ally.countering):
			continue
		var state: String = "반격 자세" if ally.countering else "행동력 %d" % ally.ap
		_add_button("▸ %s (%s)" % [ally.get_display_name(), state], "", "이 캐릭터로 바꾸기", _select_actor.bind(ally))

	var basic: SkillData = _actor.data.basic_attack
	_add_button("공격 ·%d" % basic.ap_cost, _logic.skill_block_reason(_actor, basic), basic.description,
		_choose_skill.bind(basic))
	_add_button("스킬 ▸", "" if not _actor.get_skills().is_empty() else "없음", "", _show_skill_menu)
	_add_button("방어 ·%d" % rules.ap_defend, _logic.defend_block_reason(_actor),
		"다음 내 턴 시작까지 받는 피해 50% 감소. 한 턴에 1번", _choose_defend)
	if _logic.can_counter_job(_actor):
		_add_button("반격 ·%d" % rules.ap_counter, _logic.counter_block_reason(_actor),
			"반격 자세: 적 턴에 처음 때린 적에게 기본 공격 1번 (원거리여도). 잡은 뒤에는 이번 턴 다른 행동 불가, 남은 행동력은 사라짐. 방어와 같은 턴 불가", _confirm_counter)
	var item_block: String = BattleLogic.COUNTER_BLOCK if _actor.countering else ("" if _actor.ap >= rules.ap_item else "행동력 부족")
	_add_button("아이템 ▸", item_block, "", _show_item_menu)
	var swap_block: String = BattleLogic.COUNTER_BLOCK if _actor.countering else "행동력 부족"
	_add_button("자리 바꾸기 ·%d" % rules.ap_swap, "" if not _logic.get_swap_slots(_actor).is_empty() else swap_block,
		"인접한 칸으로 이동 (아군이 있으면 맞바꿈)", _choose_swap)
	if not _logic.get_subdue_targets(_actor).is_empty():
		_add_button("제압 ·%d" % rules.ap_subdue, "", "HP 20% 이하 인간형 적을 제압. 전투 후 설득 가능", _choose_subdue)
	if _logic.can_flee():
		_add_button("도망 (%d%%)" % roundi(_logic.flee_chance() * 100), "",
			"아군 모두의 남은 행동력을 쓰고 아군 턴이 끝난다. 실패할 때마다 확률 +25%", _choose_flee)
	_add_button("턴 종료", "", "적 턴으로. 캐릭터마다 남은 행동력은 %d까지 다음 턴으로 넘어간다" % rules.ap_carry_max, _next_side)


func _show_skill_menu() -> void:
	_clear_menu("스킬 — %s" % _resource_text(_actor))
	for skill in _actor.get_skills():
		var label: String = "%s [%s]" % [skill.display_name, _cost_text(skill)]
		var tooltip: String = "%s\n사용 줄: %s" % [skill.description, BattleTypes.ROW_NAMES[skill.usable_row]]
		_add_button(label, _logic.skill_block_reason(_actor, skill), tooltip, _choose_skill.bind(skill))
	_add_button("◂ 뒤로", "", "", _show_main_menu)


func _show_item_menu() -> void:
	_clear_menu("아이템 — 파티 공용 · 행동력 %d" % _logic.rules.ap_item)
	for item in _logic.items:
		var count: int = _logic.item_counts[item]
		_add_button("%s ×%d" % [item.display_name, count], _logic.item_block_reason(_actor, item), item.description,
			_choose_item.bind(item))
	_add_button("◂ 뒤로", "", "", _show_main_menu)


func _choose_skill(skill: SkillData) -> void:
	if skill.target == BattleTypes.Target.ENEMY_ALL or skill.target == BattleTypes.Target.SELF:
		_logic.use_skill(_actor, skill)
		_after_player_action()
		return
	_pending = Pending.SKILL
	_pending_skill = skill
	_ask_target("「%s」 대상을 고르세요" % skill.display_name, _logic.get_skill_targets(_actor, skill))


func _choose_defend() -> void:
	_logic.defend(_actor)
	_after_player_action()


## 반격은 이번 턴의 남은 행동을 모두 포기하므로 한 번 더 묻는다
func _confirm_counter() -> void:
	var lost: String = " (남은 행동력 %d은 사라지고 이월되지 않습니다)" % _actor.ap
	_clear_menu("%s 반격 자세를 잡으면 이번 턴에는 더 행동할 수 없습니다%s. 하시겠습니까?" % [
		BattleTypes.josa(_actor.get_display_name(), "이", "가"), lost])
	_add_button("반격 자세 잡기", "", "", _choose_counter)
	_add_button("취소", "", "", _show_main_menu)


func _choose_counter() -> void:
	_logic.counter_stance(_actor)
	_after_player_action()


func _choose_item(item: ItemData) -> void:
	if item.self_only:
		_logic.use_item(_actor, item, _actor)
		_after_player_action()
		return
	_pending = Pending.ITEM
	_pending_item = item
	_ask_target("%s 누구에게?" % BattleTypes.josa(item.display_name, "을", "를"), _logic.get_item_targets(_actor, item))


func _choose_swap() -> void:
	_pending = Pending.SWAP
	_clear_menu("어느 칸으로 옮길까? (인접한 칸만)")
	_add_button("취소", "", "", _show_main_menu)
	var views: Array[SlotView] = []
	for slot in _logic.get_swap_slots(_actor):
		views.append(_view_for(_actor.team, slot))
	_set_targeting(views)


func _choose_subdue() -> void:
	_pending = Pending.SUBDUE
	_ask_target("누구를 제압할까?", _logic.get_subdue_targets(_actor))


func _choose_flee() -> void:
	_logic.flee(_actor)
	_after_player_action()


func _ask_target(prompt: String, targets: Array[BattleUnit]) -> void:
	_clear_menu(prompt)
	_add_button("취소", "", "", _show_main_menu)
	var views: Array[SlotView] = []
	for unit in targets:
		views.append(_view_for(unit.team, unit.slot))
	_set_targeting(views)


func _on_slot_pressed(view: SlotView) -> void:
	match _pending:
		Pending.SKILL:
			_logic.use_skill(_actor, _pending_skill, view.unit)
		Pending.ITEM:
			_logic.use_item(_actor, _pending_item, view.unit)
		Pending.SWAP:
			_logic.swap(_actor, view.slot)
		Pending.SUBDUE:
			_logic.subdue(_actor, view.unit)
	_after_player_action()


func _show_result() -> void:
	_set_targeting([])
	var lines: PackedStringArray = []
	match _logic.get_result():
		BattleLogic.Result.VICTORY:
			_turn_label.text = "승리!"
			lines.append("전리품: 피 %d, 금화 %d · 경험치 %d (참가자 전원)" % [_logic.get_blood_to_storage(), _logic.get_reward_gold(), _logic.get_reward_exp()])
			var loot: PackedStringArray = _logic.get_reward_items()
			if not loot.is_empty():
				lines.append("획득: %s" % ", ".join(loot))
			var subdued: PackedStringArray = _names(_logic.get_subdued_enemies())
			if not subdued.is_empty():
				lines.append("제압: %s (인간형은 포로로 성 지하 감옥에, 전리품 없음)" % ", ".join(subdued))
			var escaped: PackedStringArray = _names(_logic.get_escaped_enemies())
			if not escaped.is_empty():
				lines.append("도망친 적: %s (전리품 없음)" % ", ".join(escaped))
		BattleLogic.Result.FLED:
			_turn_label.text = "도망쳤다"
			lines.append("도망쳐서 얻은 것이 없다.")
		_:
			_turn_label.text = "패배 — 게임 오버"
			lines.append("영주가 쓰러졌다. 마지막 저장 지점으로 돌아간다.")
	var injured: PackedStringArray = _names(_logic.get_injured_companions())
	if not injured.is_empty() and _logic.get_result() != BattleLogic.Result.DEFEAT:
		lines.append("부상: %s (영지 사혈원으로)" % ", ".join(injured))
	if GameState.run != null:
		_show_run_result(lines)
		return
	_clear_menu("\n".join(lines))
	var next: EncounterData = GameState.next_encounter(encounter)
	if _logic.get_result() == BattleLogic.Result.VICTORY and next != null:
		_add_button("다음 전투 ▶", "", next.title, _start_encounter.bind(next))
	_add_button("다시 하기", "", "", _start_encounter.bind(encounter))
	_add_button("전투 선택으로", "", "", _go_to_select)


## 런: 이기거나 도망치면 다음 전투(또는 귀환 보상), 지면 이 밤 처음(자동 저장)으로
func _show_run_result(lines: PackedStringArray) -> void:
	var run: RunState = GameState.run
	if _logic.get_result() == BattleLogic.Result.DEFEAT:
		_clear_menu("\n".join(lines))
		if GameState.territory_battle:  # 영지 사건 전투에서 영주가 쓰러짐 → 마지막 저장 (C-017)
			GameState.territory_battle = false
			GameState.field_encounter = null
			_add_button("마지막 저장으로", "", "영지 수동 저장 · 밤 출발 자동 저장 중 마지막", func() -> void:
				if GameState.load_run():
					get_tree().change_scene_to_file(GameState.run_scene()))
		else:
			_add_button("%d일 밤 처음부터 (자동 저장)" % run.current_day(), "", "밤을 출발할 때 저장된 상태로 돌아간다", _retry_night)
		_add_button("메뉴로", "", "", _go_to_select)
		return
	run.record_battle(_logic, encounter)
	for unit_id: String in run.last_level_ups:
		lines.append("레벨 업! %s Lv%d (HP·MP 회복)" % [run.roster()[unit_id].display_name, run.last_level_ups[unit_id]])
	if GameState.territory_battle:  # 영지 사건 전투 (C-017): 영지로 돌아감 (낮 시계는 전투 동안 멈춰 있었음)
		GameState.territory_battle = false
		GameState.field_encounter = null
		lines.append_array(run.finish_territory_battle(_logic))
		if _logic.get_result() == BattleLogic.Result.FLED:
			lines.append("사건은 그대로다. 기한 안에 다시 가면 된다.")
		lines.append("HP는 이어진다 (그 밤 사냥까지). 동료 피로 +%d." % run._territory_rules().fatigue_battle)
		_clear_menu("\n".join(lines))
		_add_button("영지로 ▶", "", "", func() -> void: get_tree().change_scene_to_file(GameState.TERRITORY_SCENE))
		return
	if GameState.field_encounter != null:
		# 필드로 돌아간다: 이긴 무리는 사라지고 시간이 흐른다
		if encounter.ambush:
			lines.append("등 뒤에서 덮쳤다. 비겁하지만 효과적이었다.")
		GameState.field.add_battle_loot(_logic)
		GameState.field.resolve_battle(_logic.get_result())
		GameState.field_encounter = null
		_clear_menu("
".join(lines))
		_add_button("필드로 ▶", "", "", _back_to_field)
		return
	if run.is_night_over():
		lines.append("이번 밤 전투 끝 — 성으로 귀환한다. (모은 피 %d)" % run.blood)
		_clear_menu("\n".join(lines))
		_add_button("귀환 ▶ 보상 고르기", "", "", _go_to_reward)
	else:
		lines.append("HP·MP는 다음 전투로 이어진다.")
		_clear_menu("\n".join(lines))
		_add_button("다음 전투 ▶", "", run.current_encounter().title, _reload)
	_add_button("메뉴로", "", "진행은 밤 출발 때 자동 저장된다", _go_to_select)


func _back_to_field() -> void:
	get_tree().change_scene_to_file(GameState.FIELD_SCENE)


func _reload() -> void:
	get_tree().reload_current_scene()


func _retry_night() -> void:
	if GameState.load_run():
		get_tree().reload_current_scene()
	else:
		_go_to_select()


func _go_to_reward() -> void:
	get_tree().change_scene_to_file(REWARD_SCENE)


func _start_encounter(next: EncounterData) -> void:
	GameState.selected_encounter = next
	get_tree().reload_current_scene()


func _go_to_select() -> void:
	get_tree().change_scene_to_file(SELECT_SCENE)


# ── 화면 갱신 ─────────────────────────────────────────

func _refresh() -> void:
	var lord: BattleUnit = _logic.get_lord()
	if lord != null and _screen_fx != null:
		_screen_fx.thirst_ratio = float(lord.hp) / maxf(lord.data.max_hp, 1)
	for view in _slot_views:
		var unit: BattleUnit = _logic.unit_at(view.team, view.slot)
		view.intent_text = ""
		view.threat_count = 0
		if unit != null:
			if unit.team == BattleUnit.Team.ENEMY:
				view.intent_text = _logic.get_intent_text(unit)
			else:
				view.threat_count = _logic.get_threat_count(unit)
		view.show_unit(unit, unit != null and unit == _logic.current)
	_refresh_enemy_order()
	if _actor != null and _actor == _logic.current and _actor.team == BattleUnit.Team.PLAYER and _pending == Pending.NONE:
		_prompt_label.text = "%s — %s" % [_actor.get_display_name(), _resource_text(_actor)]


## 적 턴에 움직일 순서 (자리 순)
func _refresh_enemy_order() -> void:
	for child in _order_box.get_children():
		child.queue_free()
	var head := Label.new()
	head.text = "적 행동 순서:"
	_order_box.add_child(head)
	for enemy in _logic.get_enemy_turn_order():
		var label := Label.new()
		label.text = enemy.get_display_name()
		var color := Color(1.0, 0.7, 0.7)
		if enemy == _logic.current:
			label.text = "▶ " + label.text
		elif _logic.side == BattleUnit.Team.ENEMY and enemy.ap <= 0:
			color.a = 0.4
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


## block_reason이 비어 있지 않으면 버튼을 끄고 이유를 붙인다
func _add_button(text: String, block_reason: String, tooltip: String, on_press: Callable) -> void:
	var button := Button.new()
	button.text = text if block_reason == "" else "%s (%s)" % [text, block_reason]
	button.disabled = block_reason != ""
	button.tooltip_text = tooltip
	button.custom_minimum_size = Vector2(100, 38)
	button.pressed.connect(on_press)
	_menu.add_child(button)


func _cost_text(skill: SkillData) -> String:
	var parts: PackedStringArray = ["행동 %d" % skill.ap_cost]
	match skill.cost_type:
		BattleTypes.Cost.MP:
			parts.append("MP %d" % skill.cost)
		BattleTypes.Cost.HP_PCT:
			parts.append("HP %d (최대 %d%%)" % [_logic.hp_cost(_actor, skill), skill.cost])
	return " · ".join(parts)


func _resource_text(unit: BattleUnit) -> String:
	var text: String = "행동력 %d" % unit.ap
	if unit.data.is_lord:
		text += " · HP %d/%d" % [unit.hp, unit.data.max_hp]
		var thirst: float = _logic.thirst_bonus(unit)
		if thirst > 0.0:
			text += " · 갈증 공격력 +%d%%" % roundi(thirst * 100)
	elif unit.data.max_mp > 0:
		text += " · MP %d/%d" % [unit.mp, unit.data.max_mp]
	return text


func _names(list: Array[BattleUnit]) -> PackedStringArray:
	var names: PackedStringArray = []
	for unit in list:
		names.append(unit.get_display_name())
	return names


# ── UI 만들기 ─────────────────────────────────────────

func _build_ui() -> void:
	var background := ColorRect.new()
	background.color = Color(0.07, 0.06, 0.1)
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(background)

	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side: String in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 14)
	add_child(margin)

	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 8)
	margin.add_child(root)

	var top := HBoxContainer.new()
	root.add_child(top)
	_turn_label = Label.new()
	_turn_label.add_theme_font_size_override("font_size", 22)
	_turn_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(_turn_label)

	_order_box = HBoxContainer.new()
	_order_box.add_theme_constant_override("separation", 12)
	root.add_child(_order_box)

	var field := HBoxContainer.new()
	field.alignment = BoxContainer.ALIGNMENT_CENTER
	field.size_flags_vertical = Control.SIZE_EXPAND_FILL
	field.add_theme_constant_override("separation", 10)
	root.add_child(field)
	# 아군: [뒷줄][앞줄]  vs  적: [앞줄][뒷줄]  — 앞줄끼리 마주 본다
	field.add_child(_make_column(BattleUnit.Team.PLAYER, [3, 4], "뒷줄"))
	field.add_child(_make_column(BattleUnit.Team.PLAYER, [0, 1, 2], "앞줄"))
	var versus := Label.new()
	versus.text = " VS "
	versus.add_theme_color_override("font_color", Color(1, 1, 1, 0.3))
	field.add_child(versus)
	field.add_child(_make_column(BattleUnit.Team.ENEMY, [0, 1, 2], "앞줄"))
	field.add_child(_make_column(BattleUnit.Team.ENEMY, [3, 4], "뒷줄"))

	var bottom := HBoxContainer.new()
	bottom.custom_minimum_size = Vector2(0, 150)
	bottom.add_theme_constant_override("separation", 16)
	root.add_child(bottom)

	var action_box := VBoxContainer.new()
	action_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bottom.add_child(action_box)
	_prompt_label = Label.new()
	_prompt_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	action_box.add_child(_prompt_label)
	_menu = HFlowContainer.new()
	_menu.add_theme_constant_override("h_separation", 6)
	_menu.add_theme_constant_override("v_separation", 6)
	action_box.add_child(_menu)

	_log = RichTextLabel.new()
	_log.custom_minimum_size = Vector2(400, 0)
	_log.scroll_following = true
	_log.add_theme_font_size_override("normal_font_size", 13)
	bottom.add_child(_log)
	# 연출 층: 피 튀김(맨 위, 클릭 통과) + 화면 효과 (갈증 가장자리 · 치명타 번쩍)
	_screen_fx = ScreenFx.new("battle")
	add_child(_screen_fx)
	_fx = BattleFx.new()
	_fx.scene = self
	_fx.shake_target = margin
	_fx.screen_fx = _screen_fx
	add_child(_fx)


func _make_column(team: BattleUnit.Team, slots: Array, title: String) -> VBoxContainer:
	var column := VBoxContainer.new()
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_theme_constant_override("separation", 5)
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
