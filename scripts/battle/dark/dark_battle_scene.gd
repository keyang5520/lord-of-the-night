class_name DarkBattleScene
extends Control
## 새 전투 「어둠 속의 손」 화면 (C-203 2-13). 규칙은 DarkBattleLogic에 맡기고, 여기서는 시간 흘리기 · 보여주기 · 입력만 한다.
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
## 영주 HP 바 (C-204) · 맞았을 때 화면 가장자리 붉은 번쩍 남은 초
var _lord_bar: ProgressBar
var _lord_label: Label
var _hurt_flash: float = 0.0
var _hurt_rect: ColorRect
## 조준 중인 아이템 (적 · 자리를 찍어야 하는 것) · [자동] (영주 AI 「조심스러운 손」이 대신 손을 씀. 익숙해진 땅에서만)
var _aim_item: ItemData = null
var _auto: bool = false
var _auto_button: Button
var _hold_button: Button
var _subdue_button: Button
var _item_box: HBoxContainer
## 한 획 (끌어 긋기): 끄는 중인가 · 시작 자리. 갈증 게이지 · 본모습 버튼 (6번 키)
var _line_on: bool = false
## 서장 안내 문장 (무대 위 한 줄) · 「몰린 사냥꾼」 전투 앞 글이 떠 있는 남은 초
const INTRO_SECONDS: float = 5.0
var _lesson_label: Label
var _lesson_text: String = ""
var _intro_left: float = 0.0
var _line_from: Vector2 = Vector2.ZERO
var _form_button: Button


func _ready() -> void:
	var run: RunState = GameState.run
	if GameState.selected_encounter != null:
		encounter = GameState.selected_encounter
	elif run != null and GameState.field_encounter != null:
		encounter = GameState.field_encounter
	if encounter == null:  # 씬만 따로 열었을 때 (F6): 첫 테스트 전투
		encounter = load("res://data/encounters/dark/test_east_camp.tres")
	if run != null and GameState.hunters_battle and encounter == GameState.field_encounter:  # 성 앞 방어 (교단의 진격 · 반격, 6-3)
		_logic = run.dark_defense(encounter)
		_logic.wave_cleared.connect(func(_index: int) -> void:
			GameState.run.hunters_battle_done(BattleOutcome.Result.VICTORY)  # 웨이브를 넘길 때마다 저장 (중단하면 그 웨이브 처음부터)
			GameState.save_run())
	else:
		_logic = run.dark_battle(encounter) if run != null and encounter == GameState.field_encounter else DarkBattleLogic.from_encounter(encounter, run)
	_logic.rng.randomize()
	_auto = _in_night() and ((encounter.auto_ok and GameState.battle_auto) or GameState.test_auto)  # [자동] (2-11): 「익숙해진 땅」 잠금 규칙 그대로. 테스트 자동 사냥 (F9, C-177)은 잠금 무시
	_build_ui()
	_connect_fx()
	_logic.start()
	_refresh()
	if _in_night() and _logic.stage_units.any(func(u: DarkUnit) -> bool: return u.team == BattleUnit.Team.ENEMY and _logic.can_subdue(u)):
		GameState.first("first_subdue", "SubdueButton")  # 제압할 수 있는 사람 적이 처음 나옴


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

	# 지시 줄: [자동] · 태도 · 제압 · 아이템
	var orders := HBoxContainer.new()
	orders.name = "Orders"
	orders.add_theme_constant_override("separation", 8)
	root.add_child(orders)
	var order_pad := Control.new()
	order_pad.custom_minimum_size = Vector2(4, 0)
	orders.add_child(order_pad)
	_auto_button = _order_button("AutoButton", _toggle_auto)
	orders.add_child(_auto_button)
	_hold_button = _order_button("HoldButton", func() -> void: _set_hold(not _logic.hold))
	orders.add_child(_hold_button)
	_subdue_button = _order_button("SubdueButton", func() -> void: _logic.set_subdue(not _logic.subdue_mode))
	orders.add_child(_subdue_button)
	_form_button = _order_button("TrueFormButton", func() -> void: _use_true_form())
	orders.add_child(_form_button)
	_item_box = HBoxContainer.new()
	_item_box.name = "Items"
	_item_box.add_theme_constant_override("separation", 6)
	orders.add_child(_item_box)
	for item in _logic.items:
		var item_button: Button = _order_button("Item_" + item.id, _press_item.bind(item))
		item_button.set_meta("item", item)
		_item_box.add_child(item_button)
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
	_blood_box.tooltip_text = "지닌 피: 어둠 속에서 낚아채면 차고 (+%d, 쓰러뜨리면 +%d), 스킬에 써요" % [_logic.dark.snatch_gain, _logic.dark.snatch_kill_gain]
	blood_col.add_child(_blood_box)
	for i in _logic.dark.blood_max:
		var vial := ColorRect.new()
		vial.custom_minimum_size = Vector2(12, 22)
		_blood_box.add_child(vial)

	var lord_col := VBoxContainer.new()  # 영주 HP 바 (C-204): 지닌 피 병 옆
	lord_col.alignment = BoxContainer.ALIGNMENT_CENTER
	bottom.add_child(lord_col)
	_lord_label = Label.new()
	_lord_label.name = "LordHpLabel"
	_lord_label.add_theme_font_size_override("font_size", 13)
	lord_col.add_child(_lord_label)
	_lord_bar = ProgressBar.new()
	_lord_bar.name = "LordHpBar"
	_lord_bar.show_percentage = false
	_lord_bar.custom_minimum_size = Vector2(88, 12)
	_lord_bar.tooltip_text = "영주 HP: 불빛 안에서 낚아채면 잠깐 드러나 그 빛 안의 적에게 맞아요. 0이 되면 쫓겨 돌아와요 (게임 오버 아님)"
	lord_col.add_child(_lord_bar)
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
		button.custom_minimum_size = Vector2(104, 60)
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
		col.custom_minimum_size = Vector2(72, 0)
		portraits.add_child(col)
		var name_label := Label.new()
		name_label.text = "● %s" % unit.get_display_name()
		name_label.add_theme_color_override("font_color", ALLY)
		name_label.add_theme_font_size_override("font_size", 13)
		col.add_child(name_label)
		var bar := ProgressBar.new()
		bar.max_value = unit.data.max_hp
		bar.show_percentage = false
		bar.custom_minimum_size = Vector2(72, 10)
		col.add_child(bar)
		var hp_label := Label.new()
		hp_label.add_theme_font_size_override("font_size", 12)
		col.add_child(hp_label)
		_ally_bars[unit] = {"bar": bar, "label": hp_label, "name": name_label}
	var pause_button := Button.new()
	pause_button.name = "PauseButton"
	pause_button.text = "일시정지 [Space]"
	pause_button.focus_mode = Control.FOCUS_NONE
	pause_button.custom_minimum_size = Vector2(0, 0)
	pause_button.add_theme_font_size_override("font_size", 12)
	pause_button.add_theme_font_size_override("font_size", 13)
	pause_button.pressed.connect(_toggle_pause)
	orders.add_child(pause_button)
	var pad_right := Control.new()
	pad_right.custom_minimum_size = Vector2(4, 0)
	bottom.add_child(pad_right)

	_hurt_rect = ColorRect.new()
	_hurt_rect.name = "HurtFlash"
	_hurt_rect.color = Color(0.8, 0.05, 0.1, 0.0)
	_hurt_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_hurt_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_hurt_rect)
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
	# 서장 안내 문장 (C-203 6-1): 무대 위 한 줄. 「몰린 사냥꾼」이면 전투 앞 글을 먼저 몇 초 보여 줌
	var lesson_text: String = String(_logic.dark.prologue_lines.get(_logic.lesson, ""))
	if lesson_text != "" or encounter.intro == "bram_rescue":
		_lesson_label = Label.new()
		_lesson_label.name = "LessonLine"
		_lesson_label.add_theme_font_size_override("font_size", 14)
		_lesson_label.add_theme_color_override("font_color", Color(0.9, 0.85, 1.0))
		_lesson_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_lesson_label.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
		_lesson_label.grow_horizontal = Control.GROW_DIRECTION_BOTH
		_lesson_label.position.y = 56
		_lesson_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_lesson_text = lesson_text
		_intro_left = INTRO_SECONDS if encounter.intro == "bram_rescue" else 0.0
		_lesson_label.text = "\n".join(_logic.dark.prologue_bram_before) if _intro_left > 0.0 else lesson_text
		add_child(_lesson_label)


func _connect_fx() -> void:
	_logic.hit.connect(func(attacker: BattleUnit, victim: BattleUnit, amount: int, info: Dictionary) -> void:
		if bool(info.get("lord", false)):  # 영주가 맞음 (C-204): 눈 자리에 숫자 + 화면 가장자리 붉은 번쩍
			_float(_logic.lord_place() + Vector2(0, -40), "-%d" % amount, EYE, 1.0)
			_hurt_flash = 0.45
			return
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
			_float(target.pos + Vector2(0, -50), "드러났다!", RED, 1.2))
	_logic.witnessed.connect(func(list: Array) -> void:
		if _in_night():  # 처음 본 목격자: 세바스 한 마디 (그동안 전투는 멈춤)
			GameState.first("first_witness")
		for u: DarkUnit in list:
			_float(u.pos + Vector2(0, -36), "봤다!", GOLD, 1.2))
	_logic.escaped.connect(func(unit: DarkUnit) -> void:
		var p := Vector2(clampf(unit.pos.x, 70, _logic.dark.stage_width - 70), clampf(unit.pos.y, 50, _logic.dark.stage_height - 20))
		_float(p, "달아났다 · 의심 +%d" % _logic.dark.witness_suspicion, RED, 1.6))
	_logic.tracker_arrived.connect(func(unit: DarkUnit) -> void:
		if _in_night():
			GameState.first("first_hunter")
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
	if GameState.first_guide != null and GameState.first_guide.busy():  # 세바스 한 마디가 떠 있는 동안은 멈춤
		return 0.0
	if _aim != null and _line_on:  # 한 획을 긋는 동안: 시간 15%
		return _logic.dark.stroke_time_scale
	return _logic.dark.aim_time_scale if _aim != null else 1.0


func _process(delta: float) -> void:
	if _intro_left > 0.0 and _lesson_label != null:
		_intro_left -= delta
		if _intro_left <= 0.0:
			_lesson_label.text = _lesson_text
	var flow: float = delta * time_scale()
	_hurt_flash = maxf(_hurt_flash - delta, 0.0)
	for fx in _fx:
		fx.life = float(fx.life) - (flow if not _over else delta)
	_fx = _alive_fx()
	if not _over:
		_accum += flow
		var guard: int = 0
		_logic.ai_policy = DarkTypes.Policy.CAREFUL if _auto else DarkTypes.Policy.NONE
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
	if event.is_action_pressed("battle_true_form"):  # 본모습 (6): 갈증 게이지가 가득일 때
		get_viewport().set_input_as_handled()
		_use_true_form()
		return
	if event.is_action_pressed("battle_auto"):
		get_viewport().set_input_as_handled()
		_toggle_auto()
		return
	if event.is_action_pressed("battle_command_1"):  # 태도: 들어가라
		get_viewport().set_input_as_handled()
		_set_hold(false)
		return
	if event.is_action_pressed("battle_command_2"):  # 태도: 기다려라
		get_viewport().set_input_as_handled()
		_set_hold(true)
		return
	if event.is_action_pressed("battle_target"):  # 표적: 커서 아래의 적
		get_viewport().set_input_as_handled()
		_logic.set_focus(enemy_at(_mouse_stage))
		return
	if event.is_action_pressed("battle_item"):  # 아이템: 쓸 수 있는 첫 아이템
		get_viewport().set_input_as_handled()
		for item in _logic.items:
			if _logic.item_block_reason(item) == "":
				_press_item(item)
				break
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
	elif event is InputEventMouseButton and not event.pressed and event.button_index == MOUSE_BUTTON_LEFT and _line_on:  # 한 획: 놓으면 그음
		_mouse_stage = _stage_view.to_stage(event.position)
		_line_on = false
		if _aim != null and not _over and not _paused:
			if _line_from.distance_to(_mouse_stage) >= 10.0 and _logic.use_skill(_aim, null, _line_from, _mouse_stage):
				_aim = null
			else:
				_say("한 획: 끌어서 선을 그으세요")
		_stage_view.accept_event()
	elif event is InputEventMouseButton and event.pressed:
		_mouse_on = true
		_mouse_stage = _stage_view.to_stage(event.position)
		if event.button_index == MOUSE_BUTTON_LEFT and _aim != null and _logic.skill_target_kind(_aim) == "line" and not _over and not _paused:
			_line_on = true  # 한 획: 누른 자리에서 끌기 시작
			_line_from = _mouse_stage
			_stage_view.accept_event()
		elif event.button_index == MOUSE_BUTTON_LEFT:
			_click_stage(_mouse_stage)
			_stage_view.accept_event()
		elif event.button_index == MOUSE_BUTTON_RIGHT and (_aim != null or _aim_item != null):
			_cancel_aim()
			_stage_view.accept_event()
		elif event.button_index == MOUSE_BUTTON_RIGHT and not _over and not _paused:  # 표적: 적 오른쪽 클릭 (다시 누르면 끔)
			_logic.set_focus(enemy_at(_mouse_stage))
			_stage_view.accept_event()


## 무대를 찍음: 조준 중이면 그 스킬을 찍은 적에게, 아니면 낚아채기
func _click_stage(p: Vector2) -> void:
	if _over or _paused:
		return
	_logic.set_eye(p)
	var target: DarkUnit = enemy_at(p)
	if _aim_item != null:  # 아이템 조준: 적 또는 자리
		var ok: bool = _logic.use_item(_aim_item, target, p) if _logic.item_target_kind(_aim_item) == "spot" else (target != null and _logic.use_item(_aim_item, target))
		if ok:
			_aim_item = null
		return
	if _aim != null:
		match _logic.skill_target_kind(_aim):
			"spot":  # 자리를 찍는 스킬 (밤안개 · 달 가리기)
				if _logic.use_skill(_aim, null, p):
					_aim = null
			"light":  # 든 횃불 (적) · 꽂힌 횃불 (자리)
				if _logic.use_skill(_aim, target, p):
					_aim = null
				else:
					_say(_logic.skill_block_reason(_aim, target, p))
			_:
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
	_line_on = false
	_aim_item = null


## 밤 지도에서 들어온 전투인가 (런의 전투). 아니면 테스트 전투 메뉴
func _in_night() -> bool:
	return GameState.run != null and GameState.night_map != null and encounter == GameState.field_encounter


func _order_button(node_name: String, on_press: Callable) -> Button:
	var button := Button.new()
	button.name = node_name
	button.focus_mode = Control.FOCUS_NONE
	button.add_theme_font_size_override("font_size", 12)
	button.pressed.connect(on_press)
	return button


## [자동] (A): 영주 AI 「조심스러운 손」이 대신 손을 씀. 익숙해진 땅이 아니면 잠김 (테스트 전투는 늘 됨)
func _toggle_auto() -> void:
	if _over:
		return
	if _in_night() and not encounter.auto_ok:
		_say(encounter.auto_lock_text if encounter.auto_lock_text != "" else "아직 익숙하지 않은 땅 — [자동]을 못 씀")
		return
	_auto = not _auto
	if _in_night():
		GameState.battle_auto = _auto


func _use_true_form() -> void:
	if _over or _paused:
		return
	if not _logic.use_true_form():
		_say("본모습: " + _logic.true_form_block_reason())


## 태도 (F1 들어가라 · F2 기다려라). 「기다려라」는 사냥 길드 2레벨부터
func _set_hold(on: bool) -> void:
	if not _logic.set_hold(on):
		_say("「기다려라」는 사냥 길드 2레벨부터")


## 아이템 버튼 (· Q): 대상이 없거나 동료면 바로 (가장 다친 동료), 적 · 자리는 조준
func _press_item(item: ItemData) -> void:
	if _over or _paused:
		return
	var block: String = _logic.item_block_reason(item)
	if block != "":
		_say("%s: %s" % [item.display_name, block])
		return
	if _logic.item_target_kind(item) in ["enemy", "spot"]:
		_aim = null
		_aim_item = null if _aim_item == item else item
	elif not _logic.use_item(item):
		_say("%s: 쓸 대상이 없어요" % item.display_name)


## 전투가 끝난 뒤 런 · 밤 지도에 남김 (전투 화면 · 즉결이 같이 씀): 결과가 무엇이든 정산 (새 전투는 져도 게임 오버가 아님) → 결과 창 줄
static func settle_lines(logic: DarkBattleLogic, encounter: EncounterData, run: RunState, night: NightMapLogic) -> PackedStringArray:
	var lines: PackedStringArray = []
	if logic.get_reward_exp() > 0:
		lines.append("경험치 %d · 전투 %s" % [logic.get_reward_exp(), logic.time_text()])
	if encounter.repeat_note != "" and logic.get_result() != BattleOutcome.Result.DEFEAT:
		lines.append(encounter.repeat_note)
	if logic.is_clean():
		lines.append("뒤탈 없는 사냥 — 피 +%d%%" % roundi(logic.dark.clean_blood_bonus * 100))
	var subdued: Array = logic.get_subdued_enemies().map(func(u: BattleUnit) -> String: return u.get_display_name())
	if not subdued.is_empty():
		lines.append("제압: %s (포로로 성 지하 감옥에, 전리품 없음)" % ", ".join(PackedStringArray(subdued)))
	if logic.get_suspicion() > 0:
		lines.append("본 사람이 달아났다 — 내일 의심 +%d" % logic.get_suspicion())
	var injured: Array = logic.get_injured_companions().map(func(u: BattleUnit) -> String: return u.get_display_name())
	if not injured.is_empty():
		lines.append("부상: %s (영지 병원으로)" % ", ".join(PackedStringArray(injured)))
	lines.append_array(run.battle_done_lines(logic, encounter))
	var lord: BattleUnit = logic.get_lord()
	if lord != null:
		lines.append("영주 HP %d/%d · 지닌 피 %d" % [lord.hp, lord.data.max_hp, logic.carried_blood])
	match logic.get_result():
		BattleOutcome.Result.RETREAT:
			lines.append("새벽빛에 밀려 물러났다 (밤 시간 +%d분). 그 무리는 제자리에 있다." % (night.rules.minutes_battle + logic.extra_minutes))
		BattleOutcome.Result.DEFEAT:
			lines.append("쫓겨 성으로 돌아간다 — 이 밤 전리품 절반 · 내일 의심 +%d · 지닌 피를 잃음 (게임 오버 아님)" % logic.dark.rout_suspicion)
	RunState.settle_night_battle(logic, night)
	return lines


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
	_auto_button.text = "[자동] 켜짐 (A)" if _auto else ("[자동] 잠김" if _in_night() and not encounter.auto_ok else "[자동] 꺼짐 (A)")
	_auto_button.tooltip_text = "켜면 영주의 손을 「조심스러운 손」이 대신 써요 (불빛 안은 안 건드림)" + ("\n" + encounter.auto_lock_text if _in_night() and not encounter.auto_ok else "")
	_hold_button.text = "태도: 기다려라 (F1 들어가라)" if _logic.hold else "태도: 들어가라 (F2 기다려라)"
	_hold_button.modulate = Color(1, 1, 1, 1.0 if _logic.hold_open else 0.5)
	_subdue_button.text = "제압: 켬" if _logic.subdue_mode else "제압: 끔"
	_subdue_button.tooltip_text = "켠 채 사람 적을 낚아채 쓰러뜨리면 포로로 (지닌 피 · 전리품 없음)"
	_form_button.text = "본모습 %.1f초" % _logic.true_form_left if _logic.true_form_left > 0.0 else "갈증 %d%% [6]" % floori(_logic.thirst_ratio() * 100)
	_form_button.modulate = Color(1, 1, 1, 1.0 if _logic.true_form_block_reason() == "" or _logic.true_form_left > 0.0 else 0.6)
	_form_button.tooltip_text = "갈증 게이지 (밤 동안 이어짐): 스킬에 쓴 지닌 피 + 낚아채기로 얻은 지닌 피만큼 참. 가득이면 6번 키로 %s초 본모습 — 불빛을 무시하고 낚아챔 (안 드러남 · 재사용 %s초). 본 사람 적은 그대로 목격자, 끝나면 이 전투 동안 스킬 지닌 피 값 +%d" % [BattleOutcome._sec(_logic.dark.true_form_seconds), BattleOutcome._sec(_logic.dark.true_form_snatch_cd), _logic.dark.true_form_cost_up]
	for item_button: Button in _item_box.get_children():
		var item: ItemData = item_button.get_meta("item")
		var block: String = _logic.item_block_reason(item)
		item_button.text = "%s ×%d%s" % [item.display_name, int(_logic.item_counts.get(item, 0)), " (조준)" if _aim_item == item else ""]
		item_button.modulate = Color(1, 1, 1, 1.0 if block == "" else 0.5)
		item_button.tooltip_text = item.description + ("\n(%s)" % block if block != "" else "")
	_blood_label.text = "지닌 피 %d / %d%s" % [_logic.carried_blood, dark.blood_max, "  (갈증 +%d%%)" % roundi(_logic.thirst_bonus() * 100) if _logic.thirst_bonus() > 0.0 else ""]
	var lord: BattleUnit = _logic.get_lord()
	if lord != null:
		_lord_bar.max_value = lord.data.max_hp
		_lord_bar.value = lord.hp
		_lord_label.text = "영주 HP %d / %d%s" % [lord.hp, lord.data.max_hp, "  드러남!" if _logic.lord_exposed > 0.0 else ""]
		_lord_label.add_theme_color_override("font_color", RED if _logic.lord_exposed > 0.0 else Color.WHITE)
	_hurt_rect.color.a = clampf(_hurt_flash, 0.0, 0.45) * 0.6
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
		match _logic.skill_target_kind(_aim):
			"line":
				if _line_on:
					var view: Dictionary = _logic.stroke_preview(_line_from, _mouse_stage)
					return "한 획: 벨 적 %d명 · 볼 적 %d명 — 놓으면 그어요 (Esc 취소)" % [(view.hits as Array).size(), (view.seen as Array).size()]
				return "%s: 끌어서 선을 그으세요 (길이 %d까지 · 어둠 속 적만 벰 · Esc 취소)" % [_aim.display_name, roundi(_logic.dark.stroke_length)]
			"spot":
				return "%s: 자리를 클릭하세요 (Esc 취소)" % _aim.display_name
			"light":
				return "%s: 횃불을 든 적이나 꽂힌 횃불을 클릭하세요 (Esc 취소)" % _aim.display_name
		return "%s: 대상이 될 적을 클릭하세요 (조준 중엔 시간이 %d%%로 흘러요 · Esc 취소)" % [_aim.display_name, roundi(_logic.dark.aim_time_scale * 100)]
	if target == null:
		return "어둠 속의 적을 클릭하면 낚아채요 · 1 ~ 4 스킬 · Space 일시정지"
	return "%s: %s" % [target.get_display_name(), snatch_preview(target)]


## 이 적을 낚아채면: 어둠 속인지 · 불빛 안이면 값과 볼 사람 수
func snatch_preview(target: DarkUnit) -> String:
	if not _logic.unit_lit(target):
		return "어둠 속 — 낚아챌 수 있어요 (피해 %d)" % _logic.snatch_damage(target)
	var seen: int = _logic.witnesses_for(target).size()
	var hitters: int = _logic.attackers_for(target).size()
	return "불빛 안 — 드러남 · 때릴 적 %d명 · 볼 사람 %d명" % [hitters, seen]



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
	if GameState.hunters_battle and GameState.run != null:  # 성 앞 방어: 결과 → 새벽 (못 막으면 1막 끝 / 게임 오버 규칙은 런이)
		_defense_result(box)
		return
	if GameState.territory_battle and GameState.run != null:  # 낮 사건 전투: 영지로 돌아감
		_day_result(box)
		return
	if _in_night():  # 밤 지도 전투: 정산 → 중단 저장 → 밤 지도로 (지든 밀려나든 같은 길, 2-9 · C-204)
		var settled: PackedStringArray = settle_lines(_logic, encounter, GameState.run, GameState.night_map)
		GameState.save_suspend()
		GameState.field_encounter = null
		var loot_line := Label.new()
		loot_line.name = "ResultLoot"
		loot_line.text = "전리품: 피 %d · 금화 %d%s" % [_logic.get_blood_to_storage(), _logic.get_reward_gold(), " · " + ", ".join(_logic.get_reward_items()) if not _logic.get_reward_items().is_empty() and _logic.get_result() != BattleOutcome.Result.DEFEAT else ""]
		box.add_child(loot_line)
		var body := Label.new()
		body.name = "ResultLines"
		body.text = "\n".join(settled)
		body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		body.custom_minimum_size = Vector2(380, 0)
		body.add_theme_font_size_override("font_size", 13)
		box.add_child(body)
		if encounter.intro == "bram_rescue" and _logic.get_result() == BattleOutcome.Result.VICTORY:  # 브람 = 첫 목격자 → 밤의 서약 (6-1, 대사 임시)
			var oath := Label.new()
			oath.name = "OathLines"
			oath.text = "\n".join(_logic.dark.prologue_bram_after)
			oath.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			oath.custom_minimum_size = Vector2(380, 0)
			oath.add_theme_font_size_override("font_size", 13)
			oath.add_theme_color_override("font_color", GOLD)
			box.add_child(oath)
		var back := Button.new()
		back.name = "ResultOk"
		back.text = "성으로 쫓겨 돌아간다" if _logic.is_routed() else "밤 지도로 돌아갑니다"
		back.custom_minimum_size = Vector2(200, 40)
		back.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		back.pressed.connect(func() -> void: get_tree().change_scene_to_file(GameState.field_scene()))
		box.add_child(back)
		back.grab_focus()
		if GameState.test_auto:  # 테스트 자동 사냥 (C-177): 결과 창을 혼자 넘김. 쫓겨 돌아오면 끔
			if _logic.is_routed():
				GameState.set_test_auto(false)
			get_tree().create_timer(0.8).timeout.connect(func() -> void:
				if is_inside_tree() and GameState.test_auto:
					back.pressed.emit())
		return
	var rows: Array = [
		["걸린 시간", _logic.time_text()],
		["달아난 목격자", "%d명" % _logic.witness_escaped],
		["의심", "+%d" % _logic.get_suspicion() if _logic.get_suspicion() > 0 else "그대로"],
		["쓰러뜨린 적", "%d명" % _logic.get_defeated_enemies().size()],
		["다친 동료", "%d명" % _logic.get_injured_companions().size()],
		["남은 지닌 피", "%d" % _logic.carried_blood],
		["영주 HP", "%d / %d" % [_logic.get_lord().hp, _logic.get_lord().data.max_hp] if _logic.get_lord() != null else "-"],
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


func _result_body(box: VBoxContainer, lines: PackedStringArray, button_text: String, go: Callable) -> void:
	var body := Label.new()
	body.name = "ResultLines"
	body.text = "\n".join(lines)
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.custom_minimum_size = Vector2(420, 0)
	body.add_theme_font_size_override("font_size", 13)
	box.add_child(body)
	var back := Button.new()
	back.name = "ResultOk"
	back.text = button_text
	back.custom_minimum_size = Vector2(200, 40)
	back.pressed.connect(go)
	box.add_child(back)
	back.grab_focus()


## 성 앞 방어 결과 (6-3): 막은 웨이브 수대로 런이 결과를 적용 → 새벽 저장 → 새벽 (또는 1막 끝)
func _defense_result(box: VBoxContainer) -> void:
	var run: RunState = GameState.run
	var lines: PackedStringArray = []
	if _logic.get_result() == BattleOutcome.Result.VICTORY:
		run.record_battle(_logic, encounter)
		while int(run.hunters.wave) < (run.hunters.waves as Array).size():
			run.hunters_battle_done(BattleOutcome.Result.VICTORY)
		lines.append("세 웨이브를 모두 막았다.")
	else:
		lines.append("심판관들이 영주 집 문을 부쉈다." if _logic.door_broken else "영주가 쓰러졌다. 세바스가 영주를 관으로 옮겼다.")
		lines.append("막은 웨이브 %d / %d" % [int(run.hunters.get("held", 0)), (run.hunters.waves as Array).size()])
	run.carried_blood = _logic.carried_blood
	GameState.field_encounter = null
	GameState.hunters_battle = false
	lines.append_array(run.finish_hunters())
	GameState.save_dawn()
	if run.act_over != "":
		_result_body(box, lines, "…", func() -> void: get_tree().change_scene_to_file(GameState.ENDING_SCENE))
	else:
		_result_body(box, lines, "새벽으로", func() -> void: get_tree().change_scene_to_file(GameState.TERRITORY_SCENE))


## 낮 사건 전투 결과 (6-4): 이기면 사건 해결, 영주가 쓰러지면 나쁜 결과. 어느 쪽이든 영지로
func _day_result(box: VBoxContainer) -> void:
	var run: RunState = GameState.run
	var lines: PackedStringArray = run.battle_done_lines(_logic, encounter)
	GameState.territory_battle = false
	GameState.field_encounter = null
	lines.append_array(run.finish_day_battle(_logic))
	_result_body(box, lines, "영지로 돌아갑니다", func() -> void: get_tree().change_scene_to_file(GameState.TERRITORY_SCENE))


func _result_tip() -> String:
	match _logic.get_result():
		BattleOutcome.Result.VICTORY:
			if _logic.is_clean():
				return "아무도 못 봤고 동료도 무사해요. 야영지의 불이 꺼졌어요."
			if _logic.witness_escaped > 0:
				return "이겼지만 본 사람이 살아서 돌아갔어요. 달아나는 길은 어둠이라 낚아챌 수 있어요."
			return "이겼지만 동료가 다쳤어요. 피의 가호를 아끼지 마세요."
		BattleOutcome.Result.DEFEAT:
			return "영주가 너무 많이 맞았어요. 불빛 안의 적은 박쥐 장막 · 속삭임으로 어둠에 둔 뒤 낚아채고, 동료가 쓰러지기 전에 피의 가호를 쓰세요."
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
		# 달빛 (무대 전체) + 구름 그림자 · 왼쪽의 못 밝히는 어둠 · 덫
		if logic.moon:
			draw_rect(Rect2(0, 0, dark.stage_width, dark.stage_height), Color(0.75, 0.82, 1.0, 0.13))
			for cloud in logic.clouds:
				draw_rect(Rect2(float(cloud.x) - float(cloud.w) / 2.0, 0, float(cloud.w), dark.stage_height), Color(0.02, 0.02, 0.06, 0.62))
		if logic.left_dark > 0.0:
			draw_rect(Rect2(0, 0, logic.left_dark, dark.stage_height), Color(0.02, 0.02, 0.06, 0.55))
		for trap in logic.traps:
			var tp: Vector2 = trap.pos
			draw_arc(tp, 7.0, 0.0, TAU, 12, Color("9be0a0"), 1.5)
			draw_line(tp + Vector2(-5, -5), tp + Vector2(5, 5), Color("9be0a0"), 1.5)
		if logic.focus_target != null and logic.focus_target.on_stage():
			draw_arc(logic.focus_target.pos, 24.0, 0.0, TAU, 24, Color("8fb3d9"), 2.0)
		if logic.lord_exposed > 0.0 or logic.lord_hunted() or logic.stage_units.any(func(u: DarkUnit) -> bool: return u.hunting and u.on_stage()):  # 드러난 영주 (C-204) · 적이 덤비는 영주 자리
			draw_circle(logic.lord_place() + Vector2(0, -6), 9.0, Color(EYE, 0.85))
			draw_arc(logic.lord_place() + Vector2(0, -6), 14.0, 0.0, TAU, 24, Color(1, 1, 1, 0.8), 1.5)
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
		# 탐조등 부채꼴 (포탑) · 큰 기술을 모으는 강한 몹 (예고 테)
		for unit in logic.stage_units:
			if logic.beam_on(unit):
				var half: float = deg_to_rad(logic.dark.search_angle) / 2.0
				var cone: PackedVector2Array = [unit.pos]
				for i in 9:
					cone.append(unit.pos + Vector2.from_angle(unit.beam_angle - half + half * 2.0 * i / 8.0) * logic.dark.search_length)
				draw_colored_polygon(cone, Color(1.0, 0.95, 0.7, 0.28))
			if unit.on_stage() and unit.wind_left > 0.0:
				draw_arc(unit.pos, 30.0, -PI / 2.0, -PI / 2.0 + TAU * unit.wind_left / maxf(logic.dark.boss_cast_seconds, 0.1), 32, EYE, 4.0)
				_text(font, unit.pos + Vector2(0, -58), "큰 기술!", EYE, 13)
		# 달 가리기 구역 · 한 획 미리보기 (벨 적 붉은 테 · 볼 적 금색 테)
		for zone in logic.eclipse_zones:
			draw_circle(zone.pos, float(zone.radius), Color(0.01, 0.01, 0.04, 0.9))
		if aim != null and logic.skill_target_kind(aim) == "line" and bool(scene.get("_line_on")):
			var line_from: Vector2 = scene.get("_line_from")
			var view: Dictionary = logic.stroke_preview(line_from, scene.get("_mouse_stage"))
			draw_line(line_from, view.end, EYE, 3.0)
			for cut: DarkUnit in view.hits:
				draw_arc(cut.pos, 22.0, 0.0, TAU, 24, EYE, 2.5)
			for saw: DarkUnit in view.seen:
				draw_arc(saw.pos, 22.0, 0.0, TAU, 24, GOLD, 2.0)
			_text(font, (view.end as Vector2) + Vector2(0, -30), "벨 적 %d · 볼 적 %d" % [(view.hits as Array).size(), (view.seen as Array).size()], Color.WHITE, 12)
		for unit in logic.stage_units:
			if unit.on_stage() and unit.marked > 0.0:
				_text(font, unit.pos + Vector2(0, -44), "✦", EYE, 14)
			if unit.on_stage() and unit.puppet > 0.0:
				draw_arc(unit.pos, 18.0, 0.0, TAU, 24, Color("d59be0"), 2.5)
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
