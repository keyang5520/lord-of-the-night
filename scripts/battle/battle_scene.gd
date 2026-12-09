extends Control
## 전투 화면. 규칙은 BattleLogic에 맡기고, 여기서는 보여주기와 입력만 한다.
## UI 노드는 전부 코드로 만든다 (도형 프로토타입 단계).
##
## 반자동 (battle.md 0장, C-045): 아군 턴에 플레이어는 영주만 조종하고, 턴 종료를 누르면
## 동료가 자리 순서대로 자동 행동한 뒤 적 턴. [자동]을 켜면 영주도 AI(「갈증 유지」).
## 입력 흐름: 영주 행동 바 → 대상 칸 클릭 → 실행. 동료 칸 클릭 = 성향, 적 칸 오른쪽 클릭 = 집중 공격

enum Pending { NONE, SKILL, ITEM, SWAP, SUBDUE, FOCUS, STANCE }
## 지금 누가 움직이는가
enum Phase { LORD, LORD_AUTO, COMPANIONS, ENEMIES, OVER }

const SELECT_SCENE: String = "res://scenes/battle/battle_select.tscn"
const REWARD_SCENE: String = "res://scenes/ui/reward.tscn"

## 전투 선택 메뉴를 거치지 않고 이 씬을 바로 실행(F6)할 때 쓰는 기본 전투
@export var encounter: EncounterData = preload("res://data/encounters/stage1_01.tres")

var _logic: BattleLogic
var _actor: BattleUnit = null

var _pending: Pending = Pending.NONE
var _phase: Phase = Phase.LORD
var _pending_skill: SkillData = null
var _pending_item: ItemData = null

var _slot_views: Array[SlotView] = []
var _turn_label: Label
var _order_box: HBoxContainer
var _prompt_label: Label
var _menu: HFlowContainer
var _log: RichTextLabel
var _auto_button: Button
var _speed_button: Button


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
	# 보스 · 정예 전투는 [자동]이 꺼진 채 시작 (battle.md 0장)
	if GameState.hunters_battle or _logic.units.any(func(u: BattleUnit) -> bool: return u.team == BattleUnit.Team.ENEMY and u.data.tier != BattleTypes.Tier.NORMAL):
		_set_auto(false)
	_next_side()


# ── 턴 흐름 (battle.md 0장, C-045 반자동) ──────────────
## 아군 턴 = 영주 차례(플레이어 또는 [자동]) → 턴 종료 → 동료 자동 행동 → 적 턴

## 지금 진영 턴을 끝내고 다음 진영 턴으로
func _next_side() -> void:
	_actor = null
	_set_targeting([])
	_pending = Pending.NONE
	if not _logic.next_side():
		_phase = Phase.OVER
		_show_result()
		return
	if _logic.side == BattleUnit.Team.PLAYER:
		_start_lord_turn()
		return
	_phase = Phase.ENEMIES
	await _run_enemy_turn()
	_next_side()


## 동료·적 행동 하나 사이 간격 (1배 0.4초, 2배 0.2, 4배 0.1)
func _delay() -> float:
	return _logic.rules.action_delay / maxf(GameState.battle_speed, 1.0)


func _wait() -> void:
	await get_tree().create_timer(_delay()).timeout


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
			await _wait()
			if not _logic.ai_step(enemy):
				break
	_logic.current = null
	await _wait()


## 영주 차례 시작. 영주가 기절 등으로 행동력이 없으면 바로 동료 차례
func _start_lord_turn() -> void:
	_actor = _logic.get_lord()
	if _actor == null or not _actor.is_active() or _actor.ap <= 0:
		_end_lord_turn()
		return
	_logic.current = _actor
	_update_turn_label()
	_refresh()
	if GameState.battle_auto:
		_run_lord_auto()
	else:
		_phase = Phase.LORD
		_show_main_menu()


## [자동] 영주 「갈증 유지」: 한 행동씩. 제압할 수 있는 적이 생기면 자동을 끄고 직접 조종으로
func _run_lord_auto() -> void:
	_phase = Phase.LORD_AUTO
	_clear_menu("[자동] 영주가 「갈증 유지」로 싸운다…")
	while GameState.battle_auto and _phase == Phase.LORD_AUTO:
		await _wait()
		if _phase != Phase.LORD_AUTO:
			return
		if not _logic.lord_auto_step(_actor):
			break
	if _phase != Phase.LORD_AUTO:
		return
	if _logic.auto_stop_reason != "":
		_logic.auto_stop_reason = ""
		_set_auto(false)
		_phase = Phase.LORD
		_show_main_menu()
		_prompt_label.text = "⚑ 제압할 수 있습니다 — [자동]을 껐어요. " + _prompt_label.text
		return
	if not GameState.battle_auto and _actor.is_active() and _actor.ap > 0 and not _logic.is_over():
		_phase = Phase.LORD
		_show_main_menu()
		return
	_end_lord_turn()


## 턴 종료: 동료가 자리 순서대로 자동 행동 → 적 턴
func _end_lord_turn() -> void:
	_phase = Phase.COMPANIONS
	_set_targeting([])
	_pending = Pending.NONE
	_logic.end_lord_turn()
	_clear_menu("동료가 움직인다…")
	for unit in _logic.get_companion_order():
		if _logic.is_over():
			break
		if not unit.is_active() or unit.ap <= 0:
			continue
		_logic.current = unit
		_update_turn_label()
		_refresh()
		var guard: int = 0
		while guard < 10:
			guard += 1
			await _wait()
			if not _logic.companion_step(unit):
				break
	_logic.current = null
	_next_side()


func _update_turn_label() -> void:
	var who: String = "적 턴"
	if _logic.side == BattleUnit.Team.PLAYER:
		who = "아군 턴 · 동료 자동" if _phase == Phase.COMPANIONS else "아군 턴 · 영주 차례"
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


## 영주 행동 하나가 끝난 뒤: 행동력이 남으면 메뉴로, 없으면 동료 차례 (도망 성공 등으로 끝났으면 결과)
func _after_player_action() -> void:
	_set_targeting([])
	_pending = Pending.NONE
	if _logic.is_over():
		_next_side()
	elif _logic.fled or not _actor.is_active():
		_next_side()
	elif _actor.ap > 0:
		_show_main_menu()
	else:
		_end_lord_turn()


# ── [자동] · 속도 ─────────────────────────────────────

func _toggle_auto() -> void:
	_set_auto(not GameState.battle_auto)
	if GameState.battle_auto and _phase == Phase.LORD and _pending == Pending.NONE:
		_run_lord_auto()


func _set_auto(on: bool) -> void:
	GameState.battle_auto = on
	_auto_button.text = "[자동] 켬" if on else "[자동] 끔"
	_auto_button.button_pressed = on


func _cycle_speed() -> void:
	GameState.battle_speed = 1 if GameState.battle_speed >= 4 else GameState.battle_speed * 2
	_speed_button.text = "속도 %d배" % GameState.battle_speed


func _unhandled_input(event: InputEvent) -> void:
	if not event.is_pressed() or event.is_echo():
		return
	if event.is_action("battle_auto"):
		_toggle_auto()
	elif event.is_action("battle_speed"):
		_cycle_speed()
	elif _phase != Phase.LORD:
		return
	elif event.is_action("ui_cancel") and _pending != Pending.NONE:
		_show_main_menu()
	elif _pending != Pending.NONE:
		return
	elif event.is_action("battle_end_turn"):
		_end_lord_turn()
	elif event.is_action("battle_attack") and _logic.can_use_skill(_actor, _actor.data.basic_attack):
		_choose_skill(_actor.data.basic_attack)
	elif event.is_action("battle_defend") and _logic.defend_block_reason(_actor) == "":
		_choose_defend()
	elif event.is_action("battle_focus") and _logic.focus_block_reason() == "":
		_choose_focus()
	elif event.is_action("battle_swap") and not _logic.get_swap_slots(_actor).is_empty():
		_choose_swap()
	elif event.is_action("battle_subdue") and not _logic.get_subdue_targets(_actor).is_empty():
		_choose_subdue()
	elif event.is_action("battle_item"):
		_show_item_menu()
	else:
		var skills: Array[SkillData] = _actor.get_skills()
		for i in mini(skills.size(), 4):
			if event.is_action("battle_skill_%d" % (i + 1)) and _logic.can_use_skill(_actor, skills[i]):
				_choose_skill(skills[i])
				return
		return
	get_viewport().set_input_as_handled()


# ── 메뉴 (영주만) ─────────────────────────────────────

func _show_main_menu() -> void:
	_set_targeting([])
	_pending = Pending.NONE
	var rules: BattleRules = _logic.rules
	_clear_menu("%s — %s" % [_actor.get_display_name(), _resource_text(_actor)])

	var basic: SkillData = _actor.data.basic_attack
	_add_button("공격 ·%d [Q]" % basic.ap_cost, _logic.skill_block_reason(_actor, basic), basic.description,
		_choose_skill.bind(basic))
	var skills: Array[SkillData] = _actor.get_skills()
	for i in skills.size():
		var skill: SkillData = skills[i]
		var key: String = " [%d]" % (i + 1) if i < 4 else ""
		var tooltip: String = "%s\n사용 줄: %s" % [skill.description, BattleTypes.ROW_NAMES[skill.usable_row]]
		_add_button("%s ·%s%s" % [skill.display_name, _cost_text(skill), key], _logic.skill_block_reason(_actor, skill),
			tooltip, _choose_skill.bind(skill))
	_add_button("방어 ·%d [D]" % rules.ap_defend, _logic.defend_block_reason(_actor),
		"다음 내 턴 시작까지 받는 피해 50% 감소. 한 턴에 1번", _choose_defend)
	_add_button("집중 공격 [F]", _logic.focus_block_reason(),
		"행동력 0, 턴당 1번: 적 하나를 고르면 이번 턴 동료가 그 적을 먼저 노린다 (적 칸 오른쪽 클릭도 됨)", _choose_focus)
	var item_block: String = "" if _actor.ap >= rules.ap_item else "행동력 부족"
	if _logic.items.is_empty():
		item_block = "없음"
	_add_button("아이템 ▸ [I]", item_block, "", _show_item_menu)
	_add_button("자리 바꾸기 ·%d [S]" % rules.ap_swap, "" if not _logic.get_swap_slots(_actor).is_empty() else "행동력 부족",
		"인접한 칸으로 이동 (아군이 있으면 맞바꿈)", _choose_swap)
	if not _logic.get_subdue_targets(_actor).is_empty():
		_add_button("제압 ·%d [C]" % rules.ap_subdue, "", "HP 20% 이하 인간형 적을 제압. 전투 후 설득 가능", _choose_subdue)
	if _logic.can_flee():
		_add_button("도망 (%d%%)" % roundi(_logic.flee_chance() * 100), "",
			"아군 턴이 끝난다 (동료도 행동하지 않음). 실패할 때마다 확률 +25%", _choose_flee)
	_add_button("턴 종료 [Space]", "", "영주 차례를 끝낸다 → 동료 자동 행동 → 적 턴. 남은 행동력은 %d까지 다음 턴으로" % rules.ap_carry_max, _end_lord_turn)


func _show_item_menu() -> void:
	_clear_menu("아이템 — 영주만 · 행동력 %d" % _logic.rules.ap_item)
	for item in _logic.items:
		var count: int = _logic.item_counts[item]
		_add_button("%s ×%d" % [item.display_name, count], _logic.item_block_reason(_actor, item), item.description,
			_choose_item.bind(item))
	_add_button("◂ 뒤로", "", "", _show_main_menu)


func _choose_skill(skill: SkillData) -> void:
	if skill.target == BattleTypes.Target.ENEMY_ALL or skill.target == BattleTypes.Target.SELF or skill.target == BattleTypes.Target.ALLY_ALL:
		_logic.use_skill(_actor, skill)
		_after_player_action()
		return
	_pending = Pending.SKILL
	_pending_skill = skill
	_ask_target("「%s」 대상을 고르세요" % skill.display_name, _logic.get_skill_targets(_actor, skill))


func _choose_defend() -> void:
	_logic.defend(_actor)
	_after_player_action()


func _choose_focus() -> void:
	_pending = Pending.FOCUS
	_ask_target("집중 공격: 이번 턴 동료가 먼저 노릴 적을 고르세요", _logic.foes_of(_actor))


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
		Pending.FOCUS:
			_logic.set_focus(view.unit)
			_show_main_menu()
			return
		Pending.STANCE:
			return
	_after_player_action()


## 적 칸 오른쪽 클릭 = 집중 공격 (영주 차례에만)
func _on_focus_requested(view: SlotView) -> void:
	if _phase == Phase.LORD and _pending == Pending.NONE and _logic.focus_block_reason() == "" and view.unit.is_active():
		_logic.set_focus(view.unit)
		_show_main_menu()


## 동료 칸 클릭 = 성향 바꾸기 (전투 중 무료, battle.md 0장). 영주 차례에만
func _on_slot_inspected(view: SlotView) -> void:
	var unit: BattleUnit = view.unit
	if unit == null or unit.team != BattleUnit.Team.PLAYER or unit.data.is_lord:
		return
	if _phase != Phase.LORD or _pending != Pending.NONE:
		return
	_pending = Pending.STANCE
	var lines: PackedStringArray = ["%s — 성향 (지금 %s). 스킬:" % [unit.get_display_name(), BattleTypes.STANCE_NAMES[unit.stance]]]
	for skill in unit.get_skills():
		lines.append("  · %s" % _companion_skill_text(unit, skill))
	if _logic.has_counter(unit):
		lines.append("  · 반격 (패시브): 적 턴에 처음 맞으면 기본 공격으로 되받아침")
	_clear_menu("\n".join(lines))
	var tips: Dictionary = {
		BattleTypes.Stance.AGGRESSIVE: "HP가 가장 적은 적 · 피해 스킬 먼저 · 방어 안 함",
		BattleTypes.Stance.BALANCED: "영주를 노리는 적 → 앞줄 · 스킬 칸 순서",
		BattleTypes.Stance.PROTECT: "영주를 치려는 적 · 수호·회복·도발 먼저 · HP 40% 이하면 방어",
	}
	for stance: BattleTypes.Stance in tips:
		var label: String = BattleTypes.STANCE_NAMES[stance] + (" ✓" if stance == unit.stance else "")
		_add_button(label, "", tips[stance], _set_stance.bind(unit, stance))
	_add_button("◂ 뒤로", "", "", _show_main_menu)


func _set_stance(unit: BattleUnit, stance: BattleTypes.Stance) -> void:
	unit.stance = stance
	if GameState.run != null:
		GameState.run.set_stance(unit.data.id, stance)
	_add_log("%s 성향: %s" % [unit.get_display_name(), BattleTypes.STANCE_NAMES[stance]])
	_refresh()
	_show_main_menu()


## 동료 스킬 한 줄: 이름 · 대기 · 켜지는 조건 (controls.md 2장 툴팁)
func _companion_skill_text(unit: BattleUnit, skill: SkillData) -> String:
	var wait: int = unit.cooldowns.get(skill, 0)
	var state: String = "쓸 수 있음" if wait <= 0 else "대기 %d" % wait
	return "%s (대기 %d라운드 · %s · %s) — %s" % [skill.display_name, _logic.skill_cooldown(skill),
		condition_text(skill), state, skill.description]


## 켜지는 조건을 읽을 수 있는 말로
static func condition_text(skill: SkillData) -> String:
	match skill.ai_condition:
		BattleTypes.AiCondition.ALLY_HP_BELOW:
			return "아군 HP %s%% 이하" % skill.ai_value
		BattleTypes.AiCondition.LORD_HP_BELOW:
			return "영주 HP %s%% 이하" % skill.ai_value
		BattleTypes.AiCondition.ENEMY_COUNT_FROM:
			return "적 %s명 이상" % skill.ai_value
		BattleTypes.AiCondition.ENEMY_HP_BELOW:
			return "HP %s%% 이하인 적" % skill.ai_value
		BattleTypes.AiCondition.TARGET_HAS:
			var status: int = BattleTypes.STATUS_IDS.get(skill.ai_value, -1)
			return "%s 걸린 적" % BattleTypes.STATUS_NAMES.get(status, skill.ai_value)
	return "언제나"


func _show_result() -> void:
	_set_targeting([])
	var lines: PackedStringArray = []
	match _logic.get_result():
		BattleLogic.Result.VICTORY:
			_turn_label.text = "승리!"
			var reason: String = _logic.get_win_reason()
			if reason != "":
				lines.append("이긴 이유: " + reason)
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
		lines.append("부상: %s (영지 병원으로)" % ", ".join(injured))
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
	if GameState.hunters_battle:
		_show_hunters_result(lines)
		return
	if _logic.get_result() == BattleLogic.Result.DEFEAT:
		_clear_menu("\n".join(lines))
		if GameState.territory_battle:  # 영지 사건 전투에서 영주가 쓰러짐 → 마지막 저장 (C-017)
			GameState.territory_battle = false
			GameState.field_encounter = null
			_add_button("마지막 저장으로", "", "영지 수동 저장 · 밤 출발 자동 저장 중 마지막", func() -> void:
				if GameState.load_run():
					get_tree().change_scene_to_file(GameState.run_scene()))
		elif GameState.night_map != null:  # 밤 지도 (C-049): 영주 사망 = 마지막 새벽
			_add_button("마지막 새벽으로", "", "귀환한 새벽 자동 저장으로 돌아간다 (없으면 이 밤 출발)", func() -> void:
				if GameState.load_last_dawn():
					get_tree().change_scene_to_file(GameState.run_scene()))
		else:
			_add_button("%d일 밤 처음부터 (자동 저장)" % run.current_day(), "", "밤을 출발할 때 저장된 상태로 돌아간다", _retry_night)
		_add_button("메뉴로", "", "", _go_to_select)
		return
	run.record_battle(_logic, encounter)
	for unit_id: String in run.last_level_ups:
		lines.append("레벨 업! %s Lv%d (HP 회복)" % [run.roster()[unit_id].display_name, run.last_level_ups[unit_id]])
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
			lines.append("그림자 속에서 덮쳤다. 비겁하지만 효과적이었다.")
		if GameState.night_map != null:  # 밤 지도 (C-049): 핀 진행 → 중단 저장
			GameState.night_map.add_battle_loot(_logic)
			GameState.night_map.resolve_battle(_logic.get_result())
			GameState.save_suspend()
		else:
			GameState.field.add_battle_loot(_logic)
			GameState.field.resolve_battle(_logic.get_result())
		GameState.field_encounter = null
		_clear_menu("
".join(lines))
		_add_button("지도로 ▶" if GameState.night_map != null else "필드로 ▶", "", "", _back_to_field)
		return
	if run.is_night_over():
		lines.append("이번 밤 전투 끝 — 성으로 귀환한다. (모은 피 %d)" % run.blood)
		_clear_menu("\n".join(lines))
		_add_button("귀환 ▶ 보상 고르기", "", "", _go_to_reward)
	else:
		lines.append("HP는 다음 전투로 이어진다.")
		_clear_menu("\n".join(lines))
		_add_button("다음 전투 ▶", "", run.current_encounter().title, _reload)
	_add_button("메뉴로", "", "진행은 밤 출발 때 자동 저장된다", _go_to_select)


## 사냥꾼의 밤 웨이브 (C-050): 이기면 다음 웨이브 (HP 이어짐), 지거나 3웨이브를 다 막으면 결과 → 새벽.
## 영주가 쓰러져도 게임 오버가 아님 (관으로 도망 = 그 웨이브 패배)
func _show_hunters_result(lines: PackedStringArray) -> void:
	var run: RunState = GameState.run
	var result: BattleLogic.Result = _logic.get_result()
	if result == BattleLogic.Result.DEFEAT:
		lines = PackedStringArray(["영주님이 관으로 몸을 피했습니다. 사냥꾼들이 문을 두드립니다… (사냥꾼의 밤엔 게임 오버가 아님)"])
	else:
		run.record_battle(_logic, encounter)
	GameState.field_encounter = null
	if run.hunters_battle_done(result):
		lines.append("다음 웨이브가 몰려온다! HP는 이어진다.")
		GameState.save_run()
		_clear_menu("\n".join(lines))
		_add_button("%d웨이브 ▶" % (int(run.hunters.wave) + 1), "", "", func() -> void:
			GameState.field_encounter = run.hunters_encounter()
			get_tree().reload_current_scene())
		return
	GameState.hunters_battle = false
	lines.append_array(run.finish_hunters())
	GameState.save_dawn()
	_clear_menu("\n".join(lines))
	_add_button("새벽으로 ▶", "", "남은 밤은 빨리 감기 (밤 근무 영지민은 그대로)", func() -> void: get_tree().change_scene_to_file(GameState.TERRITORY_SCENE))


func _back_to_field() -> void:
	get_tree().change_scene_to_file(GameState.field_scene())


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
	for view in _slot_views:
		var unit: BattleUnit = _logic.unit_at(view.team, view.slot)
		view.intent_text = ""
		view.threat_count = 0
		view.ally_info = ""
		view.focused = unit != null and unit == _logic.focus_target
		if unit != null:
			if unit.team == BattleUnit.Team.ENEMY:
				view.intent_text = _logic.get_intent_text(unit)
			else:
				view.threat_count = _logic.get_threat_count(unit)
				view.ally_info = _ally_info(unit)
		view.show_unit(unit, unit != null and unit == _logic.current)
	_refresh_enemy_order()
	if _actor != null and _phase == Phase.LORD and _actor.team == BattleUnit.Team.PLAYER and _pending == Pending.NONE:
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
	var text: String = "%d" % skill.ap_cost
	if skill.cost_type == BattleTypes.Cost.HP_PCT:
		text += " · HP %d" % _logic.hp_cost(_actor, skill)
	return text


## 동료 칸 아래 한 줄: 성향 · 반격 · 스킬 대기
func _ally_info(unit: BattleUnit) -> String:
	if unit.data.is_lord:
		return "[자동]" if GameState.battle_auto else ""
	var parts: PackedStringArray = [BattleTypes.STANCE_NAMES[unit.stance]]
	if _logic.has_counter(unit):
		parts.append("반격")
	for skill in unit.get_skills():
		var wait: int = unit.cooldowns.get(skill, 0)
		parts.append("%s%s" % [skill.display_name, "" if wait <= 0 else " %d" % wait])
	return " · ".join(parts)


func _resource_text(unit: BattleUnit) -> String:
	var text: String = "행동력 %d" % unit.ap
	if unit.data.is_lord:
		text += " · HP %d/%d" % [unit.hp, unit.data.max_hp]
		var thirst: float = _logic.thirst_bonus(unit)
		if thirst > 0.0:
			text += " · 갈증 공격력 +%d%%" % roundi(thirst * 100)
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
	# [자동] 버튼은 모든 전투 화면 구석에 늘 있다 (battle.md 0장). 키 A, 속도 V
	_speed_button = Button.new()
	_speed_button.text = "속도 %d배" % GameState.battle_speed
	_speed_button.tooltip_text = "동료 · 적 행동 속도 1 · 2 · 4배 [V]"
	_speed_button.focus_mode = Control.FOCUS_NONE
	_speed_button.pressed.connect(_cycle_speed)
	top.add_child(_speed_button)
	_auto_button = Button.new()
	_auto_button.toggle_mode = true
	_auto_button.focus_mode = Control.FOCUS_NONE
	_auto_button.custom_minimum_size = Vector2(110, 0)
	_auto_button.tooltip_text = "켜면 영주도 AI가 조종 (「갈증 유지」: HP 50~70%를 지키며 스킬). 다음 전투에도 이어짐 [A]"
	_auto_button.pressed.connect(_toggle_auto)
	top.add_child(_auto_button)
	_set_auto(GameState.battle_auto)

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
		view.inspected.connect(_on_slot_inspected)
		view.focus_requested.connect(_on_focus_requested)
		column.add_child(view)
		_slot_views.append(view)
	return column
