extends Control
## 새 전투 「어둠 속의 손」 화면 (C-186 2-13). 규칙은 DarkBattleLogic에 맡기고, 여기서는 시간 흘리기 · 보여주기 · 입력만 한다.
## 웹으로 치면: 로직 = 스토어, 이 씬 = requestAnimationFrame 루프 + 캔버스 (StageView._draw) + 아래 HUD.
## 노드는 전부 코드로 만든다. 색은 시안 (docs/archive/dark-hand-proto/ui.js): 따뜻한 빛 원 · 남색 어둠 · 붉은 테.
## 조작 (InputMap 액션, controls.md): 적 왼쪽 클릭 · battle_attack (Enter) = 낚아채기 · battle_skill_1~4 = 스킬 · battle_pause = 일시정지 · ui_cancel · 오른쪽 클릭 = 조준 취소.
## 단계 1: 테스트 전투 메뉴에서만 들어온다 (끝나면 메뉴로).

const SELECT_SCENE: String = "res://scenes/battle/battle_select.tscn"
const SKILL_ACTIONS: Array[String] = ["battle_skill_1", "battle_skill_2", "battle_skill_3", "battle_skill_4"]

const BG := Color("17131f")
const BG_SPOT := Color("120f19")
const LIGHT := Color(1.0, 0.77, 0.43)
const ALLY := Color("8fb3d9")
const FOE_LIT := Color("d99a72")
const FOE_DARK := Color("8a6a5c")
const TRACKER := Color("e8d9a8")
const RED := Color("ff6b7a")
const EYE := Color("ff3b52")
const HP_ALLY := Color("6fbf73")
const HP_FOE := Color("c22a3a")
const GOLD := Color("ffd76b")
const TEXT_DIM := Color("a79db3")

var encounter: EncounterData
var _logic: DarkBattleLogic
var _paused: bool = false
var _over: bool = false
## 조준 중인 스킬 (대상을 찍어야 하는 스킬을 누른 뒤). null이면 낚아채기
var _aim: SkillData = null
## 모아 둔 시간 (dark.tick마다 step 한 번)
var _accum: float = 0.0
## 마우스가 무대 위에 있나 · 무대 좌표
var _mouse_on: bool = false
var _mouse_stage: Vector2 = Vector2(-99, -99)
## 떠오르는 글 · 연출: {kind, pos, text, color, life, total}
var _fx: Array[Dictionary] = []

var _stage_view: StageView
var _dawn_bar: ProgressBar
var _dawn_label: Label
var _notice: Label
var _hint: Label
var _blood_box: HBoxContainer
var _blood_label: Label
var _snatch_ring: CooldownRing
var _skill_buttons: Array[Button] = []
var _ally_bars: Dictionary = {}
var _pause_label: Label
var _result: PanelContainer


func _ready() -> void:
	var run: RunState = GameState.run
	if GameState.selected_encounter != null:
		encounter = GameState.selected_encounter
	elif run != null and GameState.field_encounter != null:
		encounter = GameState.field_encounter
	if encounter == null:  # 씬만 따로 열었을 때 (F6): 첫 테스트 전투
		encounter = load("res://data/encounters/dark/test_east_camp.tres")
	_logic = DarkBattleLogic.from_encounter(encounter, run)
	_logic.rng.randomize()
	_build_ui()
	_connect_fx()
	_logic.start()
	_refresh()


# ── 화면 만들기 ───────────────────────────────────────

func _build_ui() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var background := ColorRect.new()
	background.color = Color(0.05, 0.04, 0.08)
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(background)

	var root := VBoxContainer.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_theme_constant_override("separation", 4)
	add_child(root)

	# 위: 새벽 띠 (남은 시간) · 의심 알림
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 10)
	root.add_child(top)
	var title := Label.new()
	title.text = "  %s — %s" % [encounter.title, _logic.stage.display_name]
	title.add_theme_font_size_override("font_size", 14)
	top.add_child(title)
	_dawn_label = Label.new()
	_dawn_label.name = "DawnLabel"
	_dawn_label.add_theme_font_size_override("font_size", 14)
	top.add_child(_dawn_label)
	_dawn_bar = ProgressBar.new()
	_dawn_bar.name = "DawnBar"
	_dawn_bar.show_percentage = false
	_dawn_bar.custom_minimum_size = Vector2(220, 14)
	_dawn_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_dawn_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_dawn_bar.tooltip_text = "새벽빛이 무대를 다 덮으면 빛에 밀려나요 (철수 · 밤 시간 +%d분)" % _logic.dark.retreat_minutes
	top.add_child(_dawn_bar)
	_notice = Label.new()
	_notice.name = "NoticeLabel"
	_notice.add_theme_font_size_override("font_size", 14)
	_notice.custom_minimum_size = Vector2(200, 0)
	top.add_child(_notice)

	_hint = Label.new()
	_hint.name = "HintLabel"
	_hint.add_theme_font_size_override("font_size", 14)
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	root.add_child(_hint)

	# 가운데: 무대
	_stage_view = StageView.new()
	_stage_view.name = "Stage"
	_stage_view.scene = self
	_stage_view.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_stage_view.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_stage_view.mouse_default_cursor_shape = Control.CURSOR_CROSS
	_stage_view.gui_input.connect(_on_stage_input)
	_stage_view.mouse_exited.connect(func() -> void: _mouse_on = false)
	root.add_child(_stage_view)

	# 아래: 피 병 · 낚아채기 재사용 고리 · 스킬 칸 · 동료 초상
	var bottom := HBoxContainer.new()
	bottom.add_theme_constant_override("separation", 10)
	bottom.custom_minimum_size = Vector2(0, 76)
	root.add_child(bottom)
	var pad := Control.new()
	pad.custom_minimum_size = Vector2(4, 0)
	bottom.add_child(pad)

	var blood_col := VBoxContainer.new()
	blood_col.alignment = BoxContainer.ALIGNMENT_CENTER
	bottom.add_child(blood_col)
	_blood_label = Label.new()
	_blood_label.name = "BloodLabel"
	_blood_label.add_theme_font_size_override("font_size", 13)
	blood_col.add_child(_blood_label)
	_blood_box = HBoxContainer.new()
	_blood_box.name = "BloodVials"
	_blood_box.add_theme_constant_override("separation", 3)
	_blood_box.tooltip_text = "지닌 피: 어둠 속에서 낚아채면 차고 (+%d, 쓰러뜨리면 +%d), 스킬과 불빛 안 낚아채기 (−%d)에 써요" % [_logic.dark.snatch_gain, _logic.dark.snatch_kill_gain, _logic.dark.lit_cost]
	blood_col.add_child(_blood_box)
	for i in _logic.dark.blood_max:
		var vial := ColorRect.new()
		vial.custom_minimum_size = Vector2(12, 22)
		_blood_box.add_child(vial)

	_snatch_ring = CooldownRing.new()
	_snatch_ring.name = "SnatchRing"
	_snatch_ring.custom_minimum_size = Vector2(60, 60)
	_snatch_ring.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_snatch_ring.tooltip_text = "낚아채기 (적 왼쪽 클릭 · Enter): 재사용 %s초. 어둠 속의 적만 그냥 낚아챌 수 있어요" % BattleOutcome._sec(_logic.dark.snatch_cooldown)
	bottom.add_child(_snatch_ring)

	var skills := HBoxContainer.new()
	skills.name = "Skills"
	skills.add_theme_constant_override("separation", 6)
	bottom.add_child(skills)
	for i in 4:
		var button := Button.new()
		button.name = "Skill%d" % (i + 1)
		button.custom_minimum_size = Vector2(112, 60)
		button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		button.focus_mode = Control.FOCUS_NONE  # Space (일시정지)가 버튼을 누르지 않게
		button.add_theme_font_size_override("font_size", 12)
		button.clip_text = true
		if i < _logic.lord_skills.size():
			button.pressed.connect(_press_skill.bind(i))
		else:
			button.text = "%d\n(빈 칸)" % (i + 1)
			button.disabled = true
		skills.add_child(button)
		_skill_buttons.append(button)

	var portraits := HBoxContainer.new()
	portraits.name = "Portraits"
	portraits.add_theme_constant_override("separation", 8)
	portraits.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	portraits.alignment = BoxContainer.ALIGNMENT_END
	bottom.add_child(portraits)
	for unit in _logic.stage_units:
		if not unit.is_ally():
			continue
		var col := VBoxContainer.new()
		col.alignment = BoxContainer.ALIGNMENT_CENTER
		col.custom_minimum_size = Vector2(84, 0)
		portraits.add_child(col)
		var name_label := Label.new()
		name_label.text = "● %s" % unit.get_display_name()
		name_label.add_theme_color_override("font_color", ALLY)
		name_label.add_theme_font_size_override("font_size", 13)
		col.add_child(name_label)
		var bar := ProgressBar.new()
		bar.max_value = unit.data.max_hp
		bar.show_percentage = false
		bar.custom_minimum_size = Vector2(84, 10)
		col.add_child(bar)
		var hp_label := Label.new()
		hp_label.add_theme_font_size_override("font_size", 12)
		col.add_child(hp_label)
		_ally_bars[unit] = {"bar": bar, "label": hp_label, "name": name_label}
	var pause_button := Button.new()
	pause_button.name = "PauseButton"
	pause_button.text = "일시정지\n[Space]"
	pause_button.focus_mode = Control.FOCUS_NONE
	pause_button.custom_minimum_size = Vector2(76, 60)
	pause_button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	pause_button.add_theme_font_size_override("font_size", 13)
	pause_button.pressed.connect(_toggle_pause)
	bottom.add_child(pause_button)
	var pad_right := Control.new()
	pad_right.custom_minimum_size = Vector2(4, 0)
	bottom.add_child(pad_right)

	_pause_label = Label.new()
	_pause_label.name = "PauseLabel"
	_pause_label.text = "일시정지 — Space로 계속 (멈춘 동안은 볼 수만 있어요)"
	_pause_label.add_theme_font_size_override("font_size", 22)
	_pause_label.add_theme_color_override("font_color", GOLD)
	_pause_label.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_pause_label.position.y = 90
	_pause_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pause_label.visible = false
	add_child(_pause_label)


func _connect_fx() -> void:
	_logic.hit.connect(func(attacker: BattleUnit, victim: BattleUnit, amount: int, info: Dictionary) -> void:
		var unit: DarkUnit = victim as DarkUnit
		if unit == null:
			return
		var color: Color = Color("ffb3a8") if unit.is_ally() else Color("ffe1a8")
		_float(unit.pos + Vector2(0, -18), "-%d%s" % [amount, "!" if bool(info.get("crit", false)) else ""], color, 0.7)
		if attacker == null and bool(info.get("snatch", false)):
			_fx.append({"kind": "claw", "pos": unit.pos, "life": 0.35, "total": 0.35})
		elif attacker is DarkUnit and (attacker as DarkUnit).ranged:
			_fx.append({"kind": "shot", "pos": (attacker as DarkUnit).pos, "to": unit.pos, "life": 0.15, "total": 0.15,
					"color": Color("a9c8ea") if (attacker as DarkUnit).is_ally() else Color("e7b58a")}))
	_logic.knocked_out.connect(func(unit: BattleUnit, _last: bool) -> void:
		var u: DarkUnit = unit as DarkUnit
		if u != null:
			_float(u.pos + Vector2(0, -34), "쓰러짐" if not u.is_ally() else "%s 부상" % u.get_display_name(), Color.WHITE, 1.1))
	_logic.snatched.connect(func(target: DarkUnit, lit: bool, _killed: bool) -> void:
		if lit:
			_float(target.pos + Vector2(0, -50), "불빛 안 · 지닌 피 −%d" % _logic.dark.lit_cost, RED, 1.2))
	_logic.witnessed.connect(func(list: Array) -> void:
		for u: DarkUnit in list:
			_float(u.pos + Vector2(0, -36), "봤다!", GOLD, 1.2))
	_logic.escaped.connect(func(unit: DarkUnit) -> void:
		var p := Vector2(clampf(unit.pos.x, 70, _logic.dark.stage_width - 70), clampf(unit.pos.y, 50, _logic.dark.stage_height - 20))
		_float(p, "달아났다 · 의심 +%d" % _logic.dark.witness_suspicion, RED, 1.6))
	_logic.tracker_arrived.connect(func(unit: DarkUnit) -> void:
		_float(unit.pos + Vector2(-110, 20), "횃불 든 추적자가 왔다", GOLD, 2.2))
	_logic.skill_used.connect(func(id: String) -> void:
		if id == "dh_veil":
			for fire in _logic.fires:
				_fx.append({"kind": "bats", "pos": fire.pos, "life": 0.9, "total": 0.9})
		elif id == "dh_bless":
			for u in _logic.stage_units:
				if u.is_ally() and u.on_stage():
					_float(u.pos + Vector2(0, -34), "+%d" % _logic.dark.bless_heal, Color("9be0a0"), 1.0))


func _float(p: Vector2, text: String, color: Color, life: float) -> void:
	_fx.append({"kind": "text", "pos": p, "text": text, "color": color, "life": life, "total": life})


# ── 시간 ──────────────────────────────────────────────

## 지금 시간이 흐르는 비율: 일시정지 0 · 스킬 조준 중 30% · 보통 1
func time_scale() -> float:
	if _paused or _over:
		return 0.0
	return _logic.dark.aim_time_scale if _aim != null else 1.0


func _process(delta: float) -> void:
	var flow: float = delta * time_scale()
	for fx in _fx:
		fx.life = float(fx.life) - (flow if not _over else delta)
	_fx = _alive_fx()
	if not _over:
		_accum += flow
		var guard: int = 0
		while _accum >= _logic.dark.tick and guard < 5:
			_accum -= _logic.dark.tick
			guard += 1
			_logic.step()
			if _logic.is_over():
				break
		if guard >= 5:
			_accum = 0.0  # 프레임이 밀렸을 때 한꺼번에 몰아 돌리지 않음
		if _logic.is_over():
			_finish()
	_refresh()


func _alive_fx() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for fx in _fx:
		if float(fx.life) > 0.0:
			out.append(fx)
	return out


# ── 입력 ──────────────────────────────────────────────

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.echo:
		return
	if _over:
		if event.is_action_pressed("ui_accept"):
			var ok: Button = _result.find_child("ResultOk", true, false) if _result != null else null
			if ok != null:
				get_viewport().set_input_as_handled()
				ok.pressed.emit()
		return
	if event.is_action_pressed("battle_pause"):  # Space. battle_attack에도 Space가 있어 먼저 봄 (새 전투에선 Space = 일시정지)
		get_viewport().set_input_as_handled()
		_toggle_pause()
		return
	if event.is_action_pressed("ui_cancel") and _aim != null:
		get_viewport().set_input_as_handled()
		_cancel_aim()
		return
	if _paused:  # 멈춘 동안은 볼 수만 있음 (예약 없음)
		return
	for i in SKILL_ACTIONS.size():
		if event.is_action_pressed(SKILL_ACTIONS[i]):
			get_viewport().set_input_as_handled()
			_press_skill(i)
			return
	if event.is_action_pressed("battle_attack"):  # Enter: 커서 아래의 적을 낚아챔
		get_viewport().set_input_as_handled()
		_click_stage(_mouse_stage)


func _on_stage_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		_mouse_on = true
		_mouse_stage = _stage_view.to_stage(event.position)
		if not _over:
			_logic.set_eye(_mouse_stage)
	elif event is InputEventMouseButton and event.pressed:
		_mouse_on = true
		_mouse_stage = _stage_view.to_stage(event.position)
		if event.button_index == MOUSE_BUTTON_LEFT:
			_click_stage(_mouse_stage)
			_stage_view.accept_event()
		elif event.button_index == MOUSE_BUTTON_RIGHT and _aim != null:
			_cancel_aim()
			_stage_view.accept_event()


## 무대를 찍음: 조준 중이면 그 스킬을 찍은 적에게, 아니면 낚아채기
func _click_stage(p: Vector2) -> void:
	if _over or _paused:
		return
	_logic.set_eye(p)
	var target: DarkUnit = enemy_at(p)
	if _aim != null:
		if target != null and _logic.use_skill(_aim, target):
			_aim = null
		elif target != null:
			_say(_logic.skill_block_reason(_aim, target))
		return
	if target == null:
		return
	if not _logic.snatch(target):
		_say(_logic.snatch_block_reason(target))


## 스킬 칸 (1 ~ 4): 대상이 없는 스킬은 바로, 대상을 찍는 스킬은 조준 (그동안 시간 30%)
func _press_skill(i: int) -> void:
	if _over or _paused or i >= _logic.lord_skills.size():
		return
	var skill: SkillData = _logic.lord_skills[i]
	if _aim == skill:
		_cancel_aim()
		return
	var block: String = _logic.skill_block_reason(skill)
	if block != "":
		_say("%s: %s" % [skill.display_name, block])
		return
	if _logic.needs_target(skill):
		_aim = skill
	else:
		_aim = null
		_logic.use_skill(skill)


func _cancel_aim() -> void:
	_aim = null


func _toggle_pause() -> void:
	if _over:
		return
	_paused = not _paused
	_pause_label.visible = _paused


## 잠깐 띄우는 알림 (못 쓰는 이유)
func _say(text: String) -> void:
	if text == "":
		return
	_notice.text = text
	_notice.add_theme_color_override("font_color", RED)
	_notice.set_meta("until", Time.get_ticks_msec() + 1800)


## 이 무대 자리의 적 (클릭 반지름 안에서 가장 가까운). 없으면 null
func enemy_at(p: Vector2) -> DarkUnit:
	var best: DarkUnit = null
	var best_d: float = _logic.dark.snatch_click_radius
	for unit in _logic.stage_units:
		if unit.team == BattleUnit.Team.ENEMY and unit.on_stage():
			var d: float = unit.pos.distance_to(p)
			if d < best_d:
				best_d = d
				best = unit
	return best


## 무대 좌표 → 화면 (전체) 좌표. 클릭 테스트가 씀
func stage_to_screen(p: Vector2) -> Vector2:
	return _stage_view.global_position + _stage_view.to_view(p)


# ── 보여주기 ──────────────────────────────────────────

func _refresh() -> void:
	var dark: DarkRules = _logic.dark
	# 새벽 띠
	var left: float = _logic.dawn_seconds_left()
	if left < 0.0:
		_dawn_label.text = "새벽빛 없음"
		_dawn_bar.value = 100.0
	else:
		var total: float = _logic.dawn_from + dark.stage_width / dark.dawn_speed
		_dawn_label.text = "새벽까지 %d초" % ceili(left)
		_dawn_bar.max_value = total
		_dawn_bar.value = left
	# 의심 알림 (못 쓰는 이유를 잠깐 띄운 뒤엔 다시 이걸로)
	if not _notice.has_meta("until") or Time.get_ticks_msec() > int(_notice.get_meta("until")):
		_notice.remove_meta("until")
		if _logic.witness_escaped > 0:
			_notice.text = "달아난 목격자 %d명 · 의심 +%d" % [_logic.witness_escaped, _logic.get_suspicion()]
			_notice.add_theme_color_override("font_color", RED)
		else:
			_notice.text = "달아난 목격자 0명 · 의심 그대로"
			_notice.add_theme_color_override("font_color", TEXT_DIM)
	# 피 병
	_blood_label.text = "지닌 피 %d / %d%s" % [_logic.carried_blood, dark.blood_max, "  (갈증 +%d%%)" % roundi(_logic.thirst_bonus() * 100) if _logic.thirst_bonus() > 0.0 else ""]
	for i in _blood_box.get_child_count():
		(_blood_box.get_child(i) as ColorRect).color = Color("c22a3a") if i < _logic.carried_blood else Color(0.2, 0.16, 0.22)
	_snatch_ring.ratio = 1.0 - clampf(_logic.snatch_cd / dark.snatch_cooldown, 0.0, 1.0)
	_snatch_ring.seconds = _logic.snatch_cd
	_snatch_ring.queue_redraw()
	# 스킬 칸
	for i in _logic.lord_skills.size():
		var skill: SkillData = _logic.lord_skills[i]
		var button: Button = _skill_buttons[i]
		var cd: float = float(_logic.skill_cd.get(skill.id, 0.0))
		var block: String = _logic.skill_block_reason(skill)
		var state: String = "조준 중 (Esc 취소)" if _aim == skill else ("%.1f초" % cd if cd > 0.0 else "피 %d · %s초" % [_logic.skill_cost(skill), BattleOutcome._sec(skill.cooldown_sec)])
		button.text = "%d  %s\n%s" % [i + 1, skill.display_name, state]
		button.modulate = Color(1, 1, 1, 1.0 if block == "" else 0.5)
		button.tooltip_text = "%s%s" % [skill.description, "\n(%s)" % block if block != "" and not _over else ""]
		button.add_theme_color_override("font_color", GOLD if _aim == skill else Color.WHITE)
	# 동료 초상
	for unit: DarkUnit in _ally_bars:
		var row: Dictionary = _ally_bars[unit]
		(row.bar as ProgressBar).value = unit.hp
		(row.label as Label).text = "%d / %d" % [unit.hp, unit.data.max_hp] if unit.hp > 0 else "부상"
		(row.name as Label).modulate = Color(1, 1, 1, 1.0 if unit.hp > 0 else 0.4)
	_hint.text = _hint_text()
	_stage_view.queue_redraw()


## 커서 아래 미리보기 (2-13): 어둠 속 = 낚아챌 수 있음 · 불빛 안 = 「지닌 피 −2 · 볼 사람 n명」
func _hint_text() -> String:
	if _over:
		return ""
	var target: DarkUnit = enemy_at(_mouse_stage) if _mouse_on else null
	if _aim != null:
		if target != null and _logic.skill_block_reason(_aim, target) != "":
			return "%s: %s" % [_aim.display_name, _logic.skill_block_reason(_aim, target)]
		return "%s: 대상이 될 적을 클릭하세요 (조준 중엔 시간이 %d%%로 흘러요 · Esc 취소)" % [_aim.display_name, roundi(_logic.dark.aim_time_scale * 100)]
	if target == null:
		return "어둠 속의 적을 클릭하면 낚아채요 · 1 ~ 4 스킬 · Space 일시정지"
	return "%s: %s" % [target.get_display_name(), snatch_preview(target)]


## 이 적을 낚아채면: 어둠 속인지 · 불빛 안이면 값과 볼 사람 수
func snatch_preview(target: DarkUnit) -> String:
	if not _logic.is_lit(target.pos):
		return "어둠 속 — 낚아챌 수 있어요 (피해 %d)" % _logic.snatch_damage(target)
	var seen: int = _logic.witnesses_for(target).size()
	if _logic.carried_blood < _logic.dark.lit_cost:
		return "불빛 안 — 지닌 피가 %d은 있어야 해요" % _logic.dark.lit_cost
	return "불빛 안 — 지닌 피 −%d · 볼 사람 %d명" % [_logic.dark.lit_cost, seen]


# ── 끝 ────────────────────────────────────────────────

func _finish() -> void:
	if _over:
		return
	_over = true
	_aim = null
	_paused = false
	_pause_label.visible = false
	_show_result()


func _show_result() -> void:
	_result = PanelContainer.new()
	_result.name = "ResultPanel"
	_result.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_result.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_result.grow_vertical = Control.GROW_DIRECTION_BOTH
	var style := StyleBoxFlat.new()  # 뒤의 무대 글씨가 비치지 않게 불투명하게
	style.bg_color = Color(0.09, 0.07, 0.12, 0.98)
	style.border_color = Color(GOLD, 0.6)
	style.set_border_width_all(1)
	_result.add_theme_stylebox_override("panel", style)
	add_child(_result)
	var margin := MarginContainer.new()
	for side: String in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 18)
	_result.add_child(margin)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	box.custom_minimum_size = Vector2(360, 0)
	margin.add_child(box)
	var big := Label.new()
	big.name = "ResultTitle"
	big.text = _logic.result_title()
	big.add_theme_font_size_override("font_size", 26)
	big.add_theme_color_override("font_color", GOLD if _logic.get_result() == BattleOutcome.Result.VICTORY else RED)
	big.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(big)
	var rows: Array = [
		["걸린 시간", _logic.time_text()],
		["달아난 목격자", "%d명" % _logic.witness_escaped],
		["의심", "+%d" % _logic.get_suspicion() if _logic.get_suspicion() > 0 else "그대로"],
		["쓰러뜨린 적", "%d명" % _logic.get_defeated_enemies().size()],
		["다친 동료", "%d명" % _logic.get_injured_companions().size()],
		["남은 지닌 피", "%d" % _logic.carried_blood],
		["전리품", "피 %d · 금화 %d · 경험치 %d%s" % [_logic.get_blood_to_storage(), _logic.get_reward_gold(), _logic.get_reward_exp(), " (뒤탈 없는 사냥: 피 +%d%%)" % roundi(_logic.dark.clean_blood_bonus * 100) if _logic.is_clean() else ""]],
	]
	if _logic.extra_minutes > 0:
		rows.append(["밤 시간", "+%d분 (철수)" % _logic.extra_minutes])
	for row: Array in rows:
		var line := HBoxContainer.new()
		box.add_child(line)
		var key := Label.new()
		key.text = String(row[0])
		key.add_theme_color_override("font_color", TEXT_DIM)
		key.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		line.add_child(key)
		var value := Label.new()
		value.text = String(row[1])
		line.add_child(value)
	var tip := Label.new()
	tip.text = _result_tip()
	tip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tip.custom_minimum_size = Vector2(360, 0)
	tip.add_theme_font_size_override("font_size", 13)
	tip.add_theme_color_override("font_color", TEXT_DIM)
	box.add_child(tip)
	var buttons := HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	buttons.add_theme_constant_override("separation", 12)
	box.add_child(buttons)
	var again := Button.new()
	again.name = "ResultRetry"
	again.text = "다시 사냥"
	again.custom_minimum_size = Vector2(120, 40)
	again.pressed.connect(func() -> void: get_tree().reload_current_scene())
	buttons.add_child(again)
	var ok := Button.new()
	ok.name = "ResultOk"
	ok.text = "확인 (메뉴로)"
	ok.custom_minimum_size = Vector2(120, 40)
	ok.pressed.connect(func() -> void: get_tree().change_scene_to_file(SELECT_SCENE))
	buttons.add_child(ok)
	ok.grab_focus()


func _result_tip() -> String:
	match _logic.get_result():
		BattleOutcome.Result.VICTORY:
			if _logic.is_clean():
				return "아무도 못 봤고 동료도 무사해요. 야영지의 불이 꺼졌어요."
			if _logic.witness_escaped > 0:
				return "이겼지만 본 사람이 살아서 돌아갔어요. 달아나는 길은 어둠이라 낚아챌 수 있어요."
			return "이겼지만 동료가 다쳤어요. 피의 가호를 아끼지 마세요."
		BattleOutcome.Result.DEFEAT:
			return "동료만으로는 못 이겨요. 낚아채기를 쉬지 않고 쓰고, 불빛 안의 적은 박쥐 장막이나 속삭임으로 어둠에 두세요."
		BattleOutcome.Result.RETREAT:
			return "새벽빛이 무대를 다 덮었어요. 그때까지 쓰러뜨린 적의 몫만 챙겨 물러나요."
	return ""


# ── 무대 그리기 ───────────────────────────────────────

## 무대 캔버스: 로직 좌표 (900 × 500)를 제 크기에 맞춰 늘려 그린다. 웹의 <canvas> + draw 루프와 같은 자리
class StageView extends Control:
	var scene: Control

	func _logic() -> DarkBattleLogic:
		return scene.get("_logic")

	## 늘리는 비율 · 왼쪽 위 여백 (가운데 정렬)
	func _fit() -> Array:
		var logic: DarkBattleLogic = _logic()
		var k: float = minf(size.x / logic.dark.stage_width, size.y / logic.dark.stage_height)
		var origin := Vector2((size.x - logic.dark.stage_width * k) / 2.0, (size.y - logic.dark.stage_height * k) / 2.0)
		return [k, origin]

	## 무대 좌표 → 이 컨트롤 안 좌표
	func to_view(p: Vector2) -> Vector2:
		var fit: Array = _fit()
		return (fit[1] as Vector2) + p * float(fit[0])

	func to_stage(p: Vector2) -> Vector2:
		var fit: Array = _fit()
		return (p - (fit[1] as Vector2)) / float(fit[0])

	func _draw() -> void:
		var logic: DarkBattleLogic = _logic()
		if logic == null:
			return
		var fit: Array = _fit()
		var k: float = fit[0]
		var origin: Vector2 = fit[1]
		var dark: DarkRules = logic.dark
		var font: Font = ThemeDB.fallback_font
		draw_set_transform(origin, 0.0, Vector2(k, k))
		draw_rect(Rect2(0, 0, dark.stage_width, dark.stage_height), BG)
		for i in 26:  # 나무 그림자 (고정 무늬)
			draw_circle(Vector2(float((i * 137) % int(dark.stage_width)), 40.0 + float((i * 89) % int(dark.stage_height - 60.0))), 14.0 + (i % 4) * 5.0, BG_SPOT)
		# 불빛: 따뜻한 원 (안쪽이 더 밝게) + 가장자리 점선
		for light in logic.lights():
			var r: float = light.radius
			var p: Vector2 = light.pos
			draw_circle(p, r, Color(LIGHT, 0.10))
			draw_circle(p, r * 0.75, Color(LIGHT, 0.10))
			draw_circle(p, r * 0.45, Color(LIGHT, 0.14))
			draw_arc(p, r, 0.0, TAU, 64, Color(LIGHT, 0.4), 1.2)
		# 어둠 구역 (연기 · 밤안개)
		for zone in logic.dark_zones:
			draw_circle(zone.pos, float(zone.radius), Color(0.03, 0.02, 0.06, 0.85))
		# 새벽빛
		var cover: float = logic.dawn_cover()
		if cover > 0.0:
			var x: float = 0.0 if logic.stage.dawn_side == "left" else dark.stage_width - cover
			draw_rect(Rect2(x, 0, cover, dark.stage_height), Color(1.0, 0.86, 0.62, 0.22))
			var edge: float = cover if logic.stage.dawn_side == "left" else dark.stage_width - cover
			draw_line(Vector2(edge, 0), Vector2(edge, dark.stage_height), Color(1.0, 0.9, 0.7, 0.6), 2.0)
		# 모닥불
		for fire in logic.fires:
			var fp: Vector2 = fire.pos
			var flame: Color = Color("4a4038") if bool(fire.off) else Color("ffb347")
			draw_colored_polygon(PackedVector2Array([fp + Vector2(0, -14), fp + Vector2(10, 8), fp + Vector2(-10, 8)]), flame)
			if bool(fire.off):
				_text(font, fp + Vector2(0, 26), "꺼짐", TEXT_DIM, 12)
		# 꽂힌 횃불 (날아오는 중이면 포물선)
		for flare in logic.flares:
			var to: Vector2 = flare.pos
			if float(flare.delay) > 0.0:
				var t: float = 1.0 - float(flare.delay) / maxf(dark.flare_delay, 0.01)
				var from: Vector2 = flare.from
				draw_circle(from.lerp(to, t) + Vector2(0, -sin(t * PI) * 60.0), 5.0, Color("ffcf6b"))
				continue
			draw_line(to + Vector2(0, 10), to + Vector2(0, -6), Color("8a6a4a"), 3.0)
			draw_circle(to + Vector2(0, -9), 5.0, Color("ffcf6b"))
			_text(font, to + Vector2(0, 26), "%d초" % ceili(float(flare.life)), Color("f0d2bd"), 12)
		var aim: SkillData = scene.get("_aim")
		var hover: DarkUnit = scene.call("enemy_at", scene.get("_mouse_stage")) if bool(scene.get("_mouse_on")) else null
		for unit in logic.stage_units:
			if unit.escaped or not unit.entered:
				continue
			var up: Vector2 = unit.pos
			if unit.hp <= 0:
				draw_rect(Rect2(up + Vector2(-8, -2), Vector2(16, 4)), Color(0.63, 0.59, 0.67, 0.3))
				continue
			var ally: bool = unit.is_ally()
			var lit: bool = logic.is_lit(up)
			var body: Color = Color.WHITE if unit.flash > 0.0 else (ALLY if ally else (TRACKER if unit.role == DarkTypes.Role.TRACKER else (FOE_LIT if lit else FOE_DARK)))
			if ally:
				draw_circle(up, 11.0, body)
			else:
				var z: float = 15.0 if unit.role == DarkTypes.Role.BOSS or unit.data.is_boss else 11.0
				draw_rect(Rect2(up - Vector2(z, z), Vector2(z, z) * 2.0), body)
			if unit.ranged:
				draw_arc(up, 5.0, -1.2, 1.2, 8, BG, 2.0)
			if unit.torch_radius > 0.0:
				draw_circle(up + Vector2(12, -13), 4.0, Color("5a5048") if unit.torch_off > 0.0 else Color("ffcf6b"))
			if unit.role == DarkTypes.Role.TRACKER:
				draw_circle(up + Vector2(-12, -13), 4.0, Color("5a5048") if logic.flare_cd > 0.0 else Color("ffcf6b"))
			if unit.fleeing:
				_text(font, up + Vector2(0, -32), "!", GOLD, 18)
			if unit.haste > 0.0:
				draw_arc(up, 15.0, 0.0, TAU, 24, Color("9be0a0"), 2.0)
			if unit.lured > 0.0:
				draw_arc(up, 17.0, 0.0, TAU, 24, Color("d59be0"), 2.0)
			if unit.has_status(BattleTypes.Status.STUN) or unit.frozen > 0.0:
				draw_arc(up, 14.0, 0.0, TAU, 24, Color(1, 1, 1, 0.7), 1.5)
			# 낚아챌 수 있는 적: 어둠 속이면 가는 붉은 테, 불빛 안이면 테 없음. 조준 중이면 대상이 될 적에 금색 테
			if not ally and aim != null:
				if logic.skill_block_reason(aim, unit) == "":
					draw_arc(up, 19.0, 0.0, TAU, 24, GOLD, 1.5)
			elif not ally and not lit:
				draw_arc(up, 19.0, 0.0, TAU, 24, Color(RED, 1.0 if logic.snatch_cd <= 0.0 else 0.45), 1.2)
			var w: float = 40.0 if unit.role == DarkTypes.Role.BOSS else 30.0
			draw_rect(Rect2(up + Vector2(-w / 2.0, -26), Vector2(w, 4)), Color("0c0a10"))
			draw_rect(Rect2(up + Vector2(-w / 2.0, -26), Vector2(w * unit.hp_ratio(), 4)), HP_ALLY if ally else HP_FOE)
			_text(font, up + Vector2(0, 28), unit.get_display_name(), Color("c9dcf0") if ally else (Color("f0d2bd") if lit else TEXT_DIM), 11)
		# 불빛 안의 적에 올리면: 볼 사람들에 표시 + 미리보기 글
		if hover != null and aim == null and logic.is_lit(hover.pos):
			for seen in logic.witnesses_for(hover):
				draw_arc(seen.pos, 21.0, 0.0, TAU, 24, GOLD, 1.5)
			_text(font, hover.pos + Vector2(0, -40), String(scene.call("snatch_preview", hover)), RED, 12)
		# 연출
		for fx: Dictionary in scene.get("_fx"):
			var life: float = fx.life
			var fpos: Vector2 = fx.pos
			match String(fx.kind):
				"text":
					var total: float = fx.total
					_text(font, fpos + Vector2(0, -(1.0 - life / total) * 16.0), String(fx.text), Color(fx.color as Color, minf(1.0, life * 2.0)), 14)
				"claw":
					for i in range(-1, 2):
						draw_line(fpos + Vector2(-16 + i * 8, -20), fpos + Vector2(4 + i * 8, 20), EYE, 3.0)
				"shot":
					draw_line(fpos, fx.to, fx.color, 1.0)
				"bats":
					for i in 9:
						var a: float = i * 0.7 + life * 6.0
						draw_circle(fpos + Vector2(cos(a), sin(a)) * (14.0 + i * 4.0), 4.0, Color("05040a"))
		# 붉은 눈 (커서 자리)
		if not bool(scene.get("_over")):
			var e: Vector2 = logic.eye
			draw_circle(e + Vector2(-6, -22), 2.6, EYE)
			draw_circle(e + Vector2(6, -22), 2.6, EYE)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	func _text(font: Font, at: Vector2, text: String, color: Color, font_size: int) -> void:
		var w: float = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
		draw_string(font, at - Vector2(w / 2.0, 0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)


## 낚아채기 재사용 고리: 차오르는 붉은 원호 + 남은 초
class CooldownRing extends Control:
	var ratio: float = 1.0
	var seconds: float = 0.0

	func _draw() -> void:
		var center: Vector2 = size / 2.0
		var radius: float = minf(size.x, size.y) / 2.0 - 4.0
		draw_arc(center, radius, 0.0, TAU, 48, Color(0.25, 0.2, 0.28), 5.0)
		draw_arc(center, radius, -PI / 2.0, -PI / 2.0 + TAU * ratio, 48, RED if ratio >= 1.0 else Color(RED, 0.55), 5.0)
		var font: Font = ThemeDB.fallback_font
		var text: String = "낚아채기" if ratio >= 1.0 else "%.1f" % seconds
		var w: float = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x
		draw_string(font, center + Vector2(-w / 2.0, 4), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color.WHITE if ratio >= 1.0 else TEXT_DIM)
