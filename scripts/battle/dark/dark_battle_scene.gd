class_name DarkBattleScene
extends Control
## 새 전투 「어둠 속의 손」 화면 (C-203 2-13). 규칙은 DarkBattleLogic에 맡기고, 여기서는 시간 흘리기 · 칸 놓기 · 입력만 한다.
## 무대 그림은 DarkStageView, 칸 하나하나의 그림은 DarkHud (C-215).
## 웹으로 치면: 로직 = 스토어, 이 씬 = requestAnimationFrame 루프 + 캔버스 (DarkStageView._draw) + 그 위에 뜬 HUD.
## 노드는 전부 코드로 만든다. 자리는 시안 (art/source/battle_ui/) 그대로: 768 × 432 도트 = 창 1152 × 648의 1.5배.
## 동료 카드: 올리면 무대에 고리 + 재주 설명. 물약 · 서약의 잔을 고르는 중이면 누른 동료에게 씀 (같은 버튼을 또 누르면 알아서).
## 조작 (InputMap 액션, controls.md): 적 왼쪽 클릭 · battle_attack (Enter) = 낚아채기 · battle_skill_1~4 = 스킬 · battle_pause = 일시정지 · ui_cancel · 오른쪽 클릭 = 조준 취소. 조준 중이 아니면 ui_cancel = 일시정지 메뉴.
## 게임의 모든 전투가 이 화면. 테스트 전투면 끝나고 타이틀로.

const SELECT_SCENE: String = "res://scenes/ui/title.tscn"
const SKILL_ACTIONS: Array[String] = ["battle_skill_1", "battle_skill_2", "battle_skill_3", "battle_skill_4", "battle_skill_5"]

const RED := Color("ff6b7a")
const EYE := Color("ff3b52")
const GOLD := Color("ffd76b")
const TEXT_DIM := Color("a79db3")
## 아래 스킬 칸 네 개 (+ 구출 전투의 다섯째 칸, C-259)의 x · 공통 y (도트) · 조준 중이면 칸이 올라오는 높이
const SKILL_X: Array[float] = [247.0, 299.0, 418.0, 470.0, 522.0]
const SKILL_Y: float = 366.0
## 동료 카드의 보통 너비
const ALLY_W: float = 58.0
const SKILL_LIFT: float = 5.0
const FACE_BY_NAME: Dictionary = {"하겐": "h_bram", "브란": "h_brann", "세라": "h_sera", "카스": "h_kas", "엘린": "h_elin"}
## AI 자동전투 (개발용 임시): 한 번에 계산하는 상한 (전투 시간 초, run_to_end와 같음)
const CALL_LIFT_SECONDS: float = 0.3
## 부를 만한 순간의 카드 반짝임: 한 번 깜빡이는 초 · 서서히 켜지고 꺼지는 초
const HINT_PULSE_SECONDS: float = 1.2
const HINT_FADE_SECONDS: float = 0.25
## 「어둠 속의 적을 클릭하면…」 안내를 보이는 마지막 밤 (C-223)
const HINT_NIGHTS: int = 3
const AI_FINISH_SECONDS: float = 900.0

var encounter: EncounterData
var battle: DarkBattleLogic
var paused: bool = false
var over: bool = false
## 조준 중인 스킬 (대상을 찍어야 하는 스킬을 누른 뒤). null이면 낚아채기
var aim: SkillData = null
## 모아 둔 시간 (dark.tick마다 step 한 번)
var _accum: float = 0.0
## 마우스가 무대 위에 있나 · 무대 좌표
var mouse_on: bool = false
var mouse_stage: Vector2 = Vector2(-99, -99)
## 떠오르는 글 · 연출: {kind, pos, text, color, life, total}
var skill_fx: Array[Dictionary] = []

var stage_view: DarkStageView
var dawn_bar: DarkHud.Art
var dawn_label: Label
var _notice: Label
var _hint: Label
## 못 쓰는 이유를 잠깐 띄우는 줄 (아래 칸들 위)
var _toast: Label
## 안내 줄의 바탕: 조준 중 (금색 띠) · 평소 (옅은 어둠). 매 프레임 다시 그릴 그림 칸들
var _aim_box: StyleBoxFlat
var _plain_box: StyleBoxFlat
var _menace_box: StyleBoxFlat
var _painted: Array[Control] = []
## 붙는 자리 6곳 (왼쪽 위 tl · 가운데 위 tc · 오른쪽 위 tr · 아래 bl bc br): 창 비율이 달라도 그 귀퉁이에 붙음
var _corners: Dictionary = {}
var foe_line: DarkHud.Art
## 왼쪽 위 칸에 맞게 줄인 전투 이름
var _foe_title: String = ""
var witness: DarkHud.Art
var _orders: HBoxContainer
var _tools: HBoxContainer
var _lord_panel: DarkHud.Art
var _blood_box: HBoxContainer
var _blood_label: Label
var _snatch_ring: DarkHud.Art
var skill_buttons: Array[Button] = []
## 동료 → 카드 버튼 · 얼굴 그림. 지금 커서가 올라간 카드의 동료 (없으면 null) · 그 설명 상자
var ally_cards: Dictionary = {}
var _ally_faces: Dictionary = {}
var hover_ally: DarkUnit = null
## 방금 이름을 불린 동료 → 카드가 떠올라 있을 남은 초 (C-223)
var _called: Dictionary = {}
## 지금 부를 만한 동료 (카드가 반짝임, 없으면 null) · 동료 → 반짝임 세기 0 ~ 1 (서서히 켜지고 꺼짐) · 깜빡임 시계
var _hint_ally: DarkUnit = null
var _hint_glow: Dictionary = {}
var _hint_clock: float = 0.0
var _ally_tip: Label
var _pause_label: Label
var _result: PanelContainer
## 영주 HP 바 (C-204) · 맞았을 때 화면 가장자리 붉은 번쩍 남은 초
var _lord_bar: DarkHud.Art
var _lord_label: Label
var _hurt_flash: float = 0.0
var _hurt_rect: ColorRect
## 조준 중인 아이템 (적 · 자리를 찍어야 하는 것) · [자동] (영주 AI 「조심스러운 손」이 대신 손을 씀. 익숙해진 땅에서만)
var _aim_item: ItemData = null
var auto: bool = false
var auto_button: Button
## AI 자동전투로 한 번에 계산하는 중 (연출 · 세바스 한 마디를 안 띄움)
var quick: bool = false
var hold_button: Button
var subdue_button: Button
var still_button: Button
var item_box: Control
## 한 획 (끌어 긋기): 끄는 중인가 · 시작 자리. 갈증 게이지 · 본모습 버튼 (6번 키)
var line_on: bool = false
## 서장 안내 문장 (무대 위 한 줄) · 「몰린 사냥꾼」 전투 앞 글이 떠 있는 남은 초
const INTRO_SECONDS: float = 5.0
var lesson_label: Label
var _lesson_text: String = ""
## 서장 전투 번호 (1 ~ 4, 0 = 서장 아님): 아직 안 배운 버튼은 숨김
var _lesson_no: int = 0
## 서장 전투 1: 처음 낚아챌 때까지 시간이 멈춰 있음 (무엇을 누를지 고리로 가리킴)
var _first_wait: bool = false
## 첫 본모습을 기다리는 중 (새 이야기의 송곳니)
var _form_wait: bool = false
var _skills_box: Control
var _intro_left: float = 0.0
var line_from: Vector2 = Vector2.ZERO
## 내던지기 (2막 시험판): 누르고 있는 적. 당기는 동안에는 line_on
var throw_unit: DarkUnit = null
## 사냥 순서 (2막 시험판): 지금까지 찍은 적 · 실 끌기: 누른 자리에서 그 적의 발밑까지
var order_picks: Array[DarkUnit] = []
var _string_from: Vector2 = Vector2.ZERO
## 등 훔치기: 마우스로 등을 누르고 있나
var _gripping: bool = false
var form_button: Button
## 시작 전투 「붉은달 성의 밤」의 화면 (C-226). 다른 전투는 null
var opening: DarkOpening = null
## 동료 구출 전투의 화면 (C-259). 다른 전투는 null
var rescue: DarkRescue = null
## 강한 몹의 장치를 그리는 것 (C-260). 장치가 없는 전투는 null
var gimmick_view: DarkGimmickView = null
## 성 앞 방어전에 덧입히는 화면 (물결 글자 · 기다리는 횃불 · 문 쿵 · 끝 장면). 다른 전투는 null
var defense_view: DarkDefenseView = null
## 보스전의 연출: 등장 · 위쪽 HP 막대 · 단계 · 마무리. 보스가 없는 전투는 null
var boss_show: BossShow = null
## 5인 테스트 전투의 셋팅 화면이 위에 떠 있으면 그것 (개발용)
var _setup: DarkTestSetup = null


func _ready() -> void:
	var run: RunState = GameStore.now.run
	GameStore.now.music.follow(self, func() -> Dictionary: return _tune() if battle != null else GameStore.now.music.mix)
	if GameStore.now.selected_encounter != null:
		encounter = GameStore.now.selected_encounter
	elif run != null and GameStore.now.field_encounter != null:
		encounter = GameStore.now.field_encounter
	if encounter == null:  # 씬만 따로 열었을 때 (F6): 첫 테스트 전투
		encounter = load("res://data/encounters/dark/test_party5.tres")
	if run != null and GameStore.now.hunters_battle and encounter == GameStore.now.field_encounter:  # 성 앞 방어 (교단의 진격 · 반격, 6-3)
		battle = run.defense.dark_defense(encounter)
		battle.wave_cleared.connect(func(_index: int) -> void:
			GameStore.now.run.defense.hunters_battle_done(BattleOutcome.Result.VICTORY)  # 웨이브를 넘길 때마다 저장 (중단하면 그 웨이브 처음부터)
			GameStore.now.save_run())
	else:
		battle = run.dark_battle(encounter) if run != null and encounter == GameStore.now.field_encounter else run.battle_of(encounter) if run != null and encounter.dark_kind != "opening" else DarkBattleLogic.from_encounter(encounter)
	if GameStore.now.dungeon != null:
		GameStore.now.dungeon.carry_in(battle)  # 던전 시험판 (C-324): HP가 전투 사이에 이어짐
	battle.rng.randomize()
	auto = in_night() and ((encounter.auto_ok and GameStore.now.battle_auto) or GameStore.now.test_auto)  # [자동] (2-11): 「익숙해진 땅」 잠금 규칙 그대로. 테스트 자동 사냥 (F9, C-177)은 잠금 무시
	_build_ui()
	if encounter.dark_kind == "opening":
		opening = DarkOpening.new(self)
		add_child(opening)
	elif encounter.dark_kind == "rescue":
		rescue = DarkRescue.new(self)
		add_child(rescue)
		if in_night() and run.opening.west_phase():  # 1 · 2일 밤 (C-320): 본모습은 송곳니 앞에서 처음, 아이템 · 태도는 2일 밤부터
			form_button.visible = false
			item_box.visible = false
			hold_button.visible = not run.hunter_list.is_empty()
	if battle.gimmick != null:
		gimmick_view = DarkGimmickView.new(self)
		add_child(gimmick_view)
		if in_night() and encounter.dark_kind == "strong" and String(BloodReturn.line(GameStore.now.night_map.site, "open")[1]) != "":  # 그날 밤을 아는 강적의 한마디 (J-5)
			battle.gimmick.said.emit.call_deferred(battle.gimmick.boss, BloodReturn.line(GameStore.now.night_map.site, "open")[1])
	if battle.defense_mode:
		defense_view = DarkDefenseView.new(self)
		add_child(defense_view)
	if BossShow.wanted(self):
		boss_show = BossShow.new(self)
		add_child(boss_show)
	stage_view.fx.red_light = rescue != null or (GameStore.now.run != null)
	_connect_fx()
	battle.start()
	_refresh()
	if in_night() and battle.stage_units.any(func(u: DarkUnit) -> bool: return u.team == BattleUnit.Team.ENEMY and battle.can_subdue(u)):
		GameStore.now.first("first_subdue", "SubdueButton")  # 제압할 수 있는 사람 적이 처음 나옴
	if in_night() and battle.calls_open() and battle.stage_units.any(func(u: DarkUnit) -> bool: return battle.call_block_reason(u) == ""):
		GameStore.now.first("first_call")  # 이름을 부를 수 있는 전투가 처음 (C-223)


## 지금 흐를 곡: 보스전은 거센 층을 겹치고, 마지막 한 방의 순간은 고요
func _tune() -> Dictionary:
	if boss_show != null and boss_show.end_t >= 0.0:
		return {}
	return BattleMusic.mix(battle, over, boss_show.heat() if boss_show != null else -1.0)


# ── 화면 만들기 ───────────────────────────────────────

func _build_ui() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var background := ColorRect.new()
	background.color = Color(0.05, 0.04, 0.08)
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(background)

	stage_view = DarkStageView.new()  # 무대: 화면 전체
	stage_view.name = "Stage"
	stage_view.scene = self
	stage_view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	stage_view.mouse_default_cursor_shape = Control.CURSOR_CROSS
	stage_view.gui_input.connect(_on_stage_input)
	stage_view.mouse_exited.connect(func() -> void: mouse_on = false)
	add_child(stage_view)

	for spot: Array in [["tl", 0.0, 0.0], ["tc", 0.5, 0.0], ["tr", 1.0, 0.0], ["bl", 0.0, 1.0], ["bc", 0.5, 1.0], ["br", 1.0, 1.0]]:
		var corner := Control.new()
		corner.anchor_left = spot[1]
		corner.anchor_right = spot[1]
		corner.anchor_top = spot[2]
		corner.anchor_bottom = spot[2]
		corner.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(corner)
		_corners[spot[0]] = corner
	_build_top()
	_build_lord()
	_build_items()
	_build_skills()
	_build_allies()

	_hint = line_label("HintLabel", DarkHud.INK)
	_aim_box = slim_box(GOLD)
	_menace_box = slim_box(EYE)
	_plain_box = slim_box(Color.TRANSPARENT)
	_plain_box.bg_color = Color(DarkHud.DARK, 0.55)
	_plain_box.set_border_width_all(0)
	center(_hint, "tc", 46.0)
	_toast = line_label("ToastLabel", RED)
	_toast.add_theme_stylebox_override("normal", line_box(RED))
	_toast.visible = false
	center(_toast, "bc", 322.0)
	for node: Node in find_children("*", "Control", true, false):
		if node is DarkHud.Art or node is DarkHud.ArtButton:
			_painted.append(node)

	_hurt_rect = ColorRect.new()
	_hurt_rect.name = "HurtFlash"
	var edge := ShaderMaterial.new()
	edge.shader = load("res://scripts/battle/dark/dark_hurt_edge.gdshader")
	_hurt_rect.material = edge
	_hurt_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_hurt_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_hurt_rect)
	move_child(_hurt_rect, stage_view.get_index() + 1)  # 무대 위 · 칸들 아래
	_pause_label = Label.new()
	_pause_label.name = "PauseLabel"
	_pause_label.text = "일시정지 — Space로 계속 (멈춘 동안은 볼 수만 있어요)"
	_pause_label.add_theme_font_override("font", DarkHud.font("t"))
	_pause_label.add_theme_font_size_override("font_size", DarkHud.font_size("t"))
	_pause_label.add_theme_color_override("font_color", GOLD)
	_pause_label.add_theme_stylebox_override("normal", line_box(GOLD))
	_pause_label.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_pause_label.position.y = 150
	_pause_label.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_pause_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pause_label.visible = false
	add_child(_pause_label)
	# 서장 안내 문장 (C-203 6-1): 무대 위 한 줄. 「몰린 사냥꾼」이면 전투 앞 글을 먼저 몇 초 보여 줌
	var lesson_text: String = _lesson_line(battle.lesson)
	if lesson_text != "" or encounter.intro == "bram_rescue":
		lesson_label = Label.new()
		lesson_label.name = "LessonLine"
		lesson_label.add_theme_font_override("font", DarkHud.font("t"))
		lesson_label.add_theme_font_size_override("font_size", DarkHud.font_size("t"))
		lesson_label.add_theme_color_override("font_color", Color(1.0, 0.92, 0.7))
		lesson_label.add_theme_stylebox_override("normal", line_box(Color(DarkHud.SILVER, 0.8)))
		lesson_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lesson_label.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
		lesson_label.grow_horizontal = Control.GROW_DIRECTION_BOTH
		lesson_label.position.y = 58
		lesson_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_lesson_text = lesson_text
		_intro_left = INTRO_SECONDS if encounter.intro == "bram_rescue" else 0.0
		lesson_label.text = "\n".join(battle.dark.prologue_bram_before) if _intro_left > 0.0 else lesson_text
		add_child(lesson_label)
		if battle.lesson == LEASH_LESSON:  # 한 번 묶어 보면 사라짐
			lesson_label.visible = gimmick_view == null
			battle.skill_used.connect(func(id: String) -> void:
				if id == "a2_leash":
					_leash_told = true
					lesson_label.visible = false)
	_setup_lesson()


## 도트 자리 (768 × 432 그림에서의 왼쪽 위 · 크기)에 놓음. corner = 붙는 귀퉁이
func _place(node: Control, corner: String, x: float, y: float, w: float, h: float) -> void:
	node.position = Vector2(x - {"l": 0.0, "c": 384.0, "r": 768.0}[corner[1]], y - (432.0 if corner[0] == "b" else 0.0)) * DarkHud.U
	node.size = Vector2(w, h) * DarkHud.U
	(_corners[corner] as Control).add_child(node)


## 가운데 정렬로 떠 있는 한 줄 (글 길이만큼 양옆으로 늘어남)
func center(label: Label, corner: String, y: float) -> void:
	label.grow_horizontal = Control.GROW_DIRECTION_BOTH
	label.position = Vector2(0, y - (432.0 if corner[0] == "b" else 0.0)) * DarkHud.U
	(_corners[corner] as Control).add_child(label)


func line_label(node_name: String, color: Color) -> Label:
	var label := Label.new()
	label.name = node_name
	label.add_theme_font_override("font", DarkHud.font("s"))
	label.add_theme_font_size_override("font_size", DarkHud.font_size("s"))
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_outline_color", DarkHud.DARK)
	label.add_theme_constant_override("outline_size", 4)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label


func line_box(line: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(DarkHud.PANEL, 0.94)
	style.border_color = line
	style.set_border_width_all(2)
	style.anti_aliasing = false
	style.set_content_margin_all(7)
	style.content_margin_left = 14
	style.content_margin_right = 14
	return style


## 위쪽 한 줄 글의 얇은 상자
func slim_box(line: Color) -> StyleBoxFlat:
	var style: StyleBoxFlat = line_box(line)
	style.content_margin_top = 3
	style.content_margin_bottom = 3
	style.set_border_width_all(1)
	return style


## 위: 어디 · 누구 / 새벽까지 / 목격자 · 조작 단추
func _build_top() -> void:
	foe_line = DarkHud.Art.new(func(ci: Control) -> void:
		var left: int = battle.stage_units.filter(func(u: DarkUnit) -> bool: return u.team == BattleUnit.Team.ENEMY and u.hp > 0 and not u.escaped).size()
		var w: float = ci.size.x / DarkHud.U
		DarkHud.panel(ci, 0, 0, w, 34)
		DarkHud.art(ci, DarkHud.GLYPH + "medal_battle.png", 5, 4)
		DarkHud.text(ci, Vector2(35, 5), _foe_title, DarkHud.INK)
		DarkHud.text(ci, Vector2(35, 19), "%s · 적 %d" % [battle.stage.display_name, left], DarkHud.SUB))
	foe_line.name = "PlacePanel"
	var place_w: float = clampf(maxf(DarkHud.text_width(encounter.title), DarkHud.text_width(battle.stage.display_name + " · 적 00")) + 44.0, 120.0, 250.0)
	_foe_title = encounter.title
	for unit in battle.stage_units:
		if not unit.is_ally() and unit.data.is_boss:
			_foe_title = DarkHud.fit_names(encounter.title, place_w - 44.0, unit.get_display_name())
			break
	_foe_title = DarkHud.fit_names(_foe_title, place_w - 44.0)
	_place(foe_line, "tl", 8, 6, place_w, 34)

	dawn_bar = DarkHud.Art.new(func(ci: Control) -> void:
		DarkHud.dawn(ci, battle.dawn_seconds_left(), battle.dawn_from + battle.dark.stage_width / battle.dark.dawn_speed))
	dawn_bar.name = "DawnBar"
	dawn_bar.mouse_filter = Control.MOUSE_FILTER_STOP
	dawn_bar.tooltip_text = "새벽빛이 무대를 다 덮으면 빛에 밀려나요 (철수 · 밤 시간 +%d분)" % battle.dark.retreat_minutes
	_place(dawn_bar, "tc", 268, 5, 232, 30)
	dawn_label = line_label("DawnLabel", DarkHud.INK)
	center(dawn_label, "tc", 7.0)

	witness = DarkHud.Art.new(func(ci: Control) -> void:
		var seen: bool = battle.witness_escaped > 0
		DarkHud.panel(ci, 0, 0, 178, 20, DarkHud.RED if seen else DarkHud.SILVER)
		DarkHud.art(ci, "ui/eye_" + ("on" if seen else "off"), 6, 5))
	witness.name = "WitnessPanel"
	_place(witness, "tr", 582, 6, 178, 20)
	_notice = line_label("NoticeLabel", DarkHud.INK)
	_notice.position = Vector2(24, 3) * DarkHud.U
	_notice.size = Vector2(150, 14) * DarkHud.U
	witness.add_child(_notice)

	_orders = HBoxContainer.new()  # 지시 줄: [자동] · 태도 · 제압 · 일시정지
	_orders.name = "Orders"
	_orders.alignment = BoxContainer.ALIGNMENT_END
	_orders.add_theme_constant_override("separation", 3)
	_orders.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_place(_orders, "tr", 440, 29, 320, 16)
	_tools = HBoxContainer.new()  # 개발용 단추는 그 아랫줄 (지시 줄이 길어져 새벽 막대를 덮지 않게)
	_tools.name = "Tools"
	_tools.alignment = BoxContainer.ALIGNMENT_END
	_tools.add_theme_constant_override("separation", 3)
	_tools.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_place(_tools, "tr", 640, 47, 120, 16)
	auto_button = _order_button("AutoButton", _toggle_auto, func() -> Array:
		var locked: bool = in_night() and not encounter.auto_ok
		return ["자동 잠김" if locked else "자동", "" if locked else "A", auto, locked])
	hold_button = _order_button("HoldButton", func() -> void: _set_hold(not battle.hold), func() -> Array:
		return ["기다리는 중" if battle.hold else "들어가는 중", "F1" if battle.hold else "F2", battle.hold, not battle.hold_open])
	subdue_button = _order_button("SubdueButton", func() -> void: battle.set_subdue(not battle.subdue_mode), func() -> Array:
		return ["제압 켬" if battle.subdue_mode else "제압 끔", "", battle.subdue_mode, false])
	var pause_button: Button = _order_button("PauseButton", _toggle_pause, func() -> Array: return ["||", "Space", paused, false])
	pause_button.text = "일시정지 [Space]"
	if _is_test_plan():  # 5인 테스트 전투: 도중에도 스킬 · 단계를 바꿔 다시 시작
		var setup_button: Button = _order_button("SetupButton", _open_setup, func() -> Array: return ["셋팅", "", false, false])
		setup_button.text = "스킬 셋팅"
		setup_button.reparent(_tools, false)
	if OS.is_debug_build():  # AI 자동전투 (개발용 임시): 에디터 실행에서만 보임. 오른쪽 위 끝
		var ai_button: Button = _order_button("AiFinishButton", _ai_finish, func() -> Array: return ["AI", "", false, false])  # 보이는 이름은 짧게 (새벽 막대와 안 겹치게)
		ai_button.text = "AI 자동전투"
		ai_button.reparent(_tools, false)
		ai_button.tooltip_text = "개발용: 이 전투를 바로 끝까지 계산해 결과로 (영주의 손은 [자동] 「조심스러운 손」 — 스킬을 보통 사람만큼 씀)"


## 왼쪽 아래: 영주 (초상 · HP · 지닌 피 · 갈증)
func _build_lord() -> void:
	_lord_panel = DarkHud.Art.new(func(ci: Control) -> void:
		var hot: bool = battle.lord_exposed > 0.0
		var line: Color = DarkHud.RED if hot else DarkHud.SILVER
		DarkHud.panel(ci, 0, 8, 196, 62, line)
		var lord: BattleUnit = battle.get_lord()
		var hurt: bool = hot or (lord != null and lord.hp_ratio() < 0.35)
		ci.draw_set_transform(Vector2(4, 0) * DarkHud.U)
		DarkHud.lord_face(ci, "angry" if hurt else "smug", line, battle.true_form_left > 0.0 or battle.true_form_block_reason() == "")
		ci.draw_set_transform(Vector2.ZERO)
		DarkHud.text(ci, Vector2(64, 13), "드러남!" if hot else "미라벨", DarkHud.RED if hot else DarkHud.INK)
		if lord != null:
			DarkHud.bar(ci, 65, 26, 124, 6, lord.hp_ratio(), Color("d0344a"), Color("ff8c98"))
		if can_pick_lord():  # 회복약을 고르는 중 (C-263): 동료 카드처럼 금색 테
			ci.draw_rect(Rect2(Vector2.ZERO, ci.size).grow(-1.0), GOLD, false, 2.0))
	_lord_panel.name = "LordPanel"
	_lord_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	_lord_panel.gui_input.connect(_lord_input)
	_place(_lord_panel, "bl", 6, 356, 196, 70)
	_lord_label = line_label("LordHpLabel", DarkHud.SUB)
	_lord_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_lord_label.position = Vector2(110, 13) * DarkHud.U
	_lord_label.size = Vector2(79, 12) * DarkHud.U
	_lord_panel.add_child(_lord_label)
	_lord_bar = DarkHud.Art.new()  # HP 바 자리 (그림은 판이 그림, 여기는 설명만)
	_lord_bar.name = "LordHpBar"
	_lord_bar.mouse_filter = Control.MOUSE_FILTER_STOP
	_lord_bar.gui_input.connect(_lord_input)
	_lord_bar.position = Vector2(64, 12) * DarkHud.U
	_lord_bar.size = Vector2(126, 21) * DarkHud.U
	_lord_bar.tooltip_text = "영주 HP: 불빛 안에서 낚아채면 잠깐 드러나 그 빛 안의 적에게 맞아요. 0이 되면 쫓겨 돌아와요 (게임 오버 아님)"
	_lord_panel.add_child(_lord_bar)
	_blood_box = HBoxContainer.new()
	_blood_box.name = "BloodVials"
	_blood_box.add_theme_constant_override("separation", 0)
	_blood_box.mouse_filter = Control.MOUSE_FILTER_STOP
	_blood_box.tooltip_text = "지닌 피: 어둠 속에서 낚아채면 차고 (+%d, 쓰러뜨리면 +%d), 스킬에 써요. 해골 · 망령 · 석상은 피가 없어요" % [battle.dark.snatch_gain, battle.dark.snatch_kill_gain] + ("\n「피 항아리」를 연구하면 %d까지 지닐 수 있어요" % battle.dark.blood_max if battle.blood_max < battle.dark.blood_max else "")
	_blood_box.position = Vector2(65, 36) * DarkHud.U
	_lord_panel.add_child(_blood_box)
	for i in battle.blood_max:
		var vial := DarkHud.Art.new(func(ci: Control) -> void:
			var have: int = battle.carried_blood
			var spend: int = battle.skill_cost(aim) if aim != null else 0  # 조준 중인 스킬에 들어갈 피는 금색
			DarkHud.art(ci, "ui/drop_%s" % ("off" if i >= have else ("use" if i >= have - spend else "on")), 1, 0))
		vial.custom_minimum_size = Vector2(minf(10.0, 104.0 / battle.blood_max), 11) * DarkHud.U
		_blood_box.add_child(vial)
	_blood_label = line_label("BloodLabel", Color("ff98a0"))
	_blood_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_blood_label.position = Vector2(160, 35) * DarkHud.U
	_blood_label.size = Vector2(29, 12) * DarkHud.U
	_lord_panel.add_child(_blood_label)
	form_button = DarkHud.ArtButton.new(func(ci: Button) -> void:
		DarkHud.thirst(ci, battle.thirst_ratio(), battle.true_form_block_reason() == "", battle.true_form_left))
	form_button.name = "TrueFormButton"
	form_button.pressed.connect(_use_true_form)
	form_button.position = Vector2(63, 51) * DarkHud.U
	form_button.size = Vector2(128, 14) * DarkHud.U
	_lord_panel.add_child(form_button)
	if battle.stills:  # 점령한 땅의 등 (2막): 밤마다 땅 하나에 한 번, 전투에 하나
		var left: int = 1 if GameStore.now.run == null else maxi(Act2Plan.stills(GameStore.now.run).size(), 1)
		var label: String = "붉은 갓 내리기 · %d"
		still_button = DarkHud.ArtButton.new(func(ci: Button) -> void:
			if battle.still_left > 0.0:
				DarkHud.glow(ci, 0, 0, ci.size.x / DarkHud.U, 16, DarkHud.RED)
			DarkHud.order(ci, label % (left - int(battle.still_used)), "", battle.still_block() == "", battle.still_block() != ""))
		still_button.name = "StillButton"
		still_button.theme = MoonTheme.tip_theme()  # 도움말에 어두운 받침
		still_button.tooltip_text = "%s초 동안 모든 빛이 멈추고 낚아채기가 ×%s (한 싸움에 하나)" % [BattleOutcome.sec(battle.dark.still_seconds), BattleOutcome.sec(battle.dark.still_snatch)]
		still_button.pressed.connect(func() -> void: _say("멈춘 동안은 쓸 수 없어요" if paused else battle.use_still()))
		_place(still_button, "bl", 6, 332, DarkHud.order_width(label % left, ""), 16)


## 아이템 칸: 두 개까지는 영주 판 옆, 더 많으면 위로 쌓음
func _build_items() -> void:
	item_box = Control.new()
	item_box.name = "Items"
	item_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_place(item_box, "bc", 211, 367, 0, 0)
	for i in battle.items.size():
		var item: ItemData = battle.items[i]
		var button := DarkHud.ArtButton.new()
		button.paint = func(ci: Button) -> void:
			DarkHud.item(ci, item, int(battle.item_counts.get(item, 0)), battle.item_block_reason(item) != "", _aim_item == item, battle.item_cd if int(battle.item_counts.get(item, 0)) > 0 else 0.0, i == 0)
		button.name = "Item_" + item.id
		button.set_meta("item", item)
		button.pressed.connect(_press_item.bind(item))
		button.position = Vector2(0, (i - maxi(battle.items.size() - 2, 0)) * 30) * DarkHud.U
		button.size = Vector2(28, 27) * DarkHud.U
		item_box.add_child(button)


## 가운데 아래: 스킬 1 2 · 낚아채기 · 스킬 3 4
func _build_skills() -> void:
	_snatch_ring = DarkHud.Art.new(func(ci: Control) -> void:
		var lure: DarkUnit = lit_hover()
		DarkHud.medal(ci, 1.0 - clampf(battle.snatch_cd / maxf(battle.snatch_cd_from, battle.snatch_cooldown()), 0.0, 1.0), battle.snatch_cd, lure != null, battle.eyes_on(lure).size() if lure != null else 0, battle.lit_power(lure) if lure != null else 2.0))
	_snatch_ring.name = "SnatchRing"
	_snatch_ring.mouse_filter = Control.MOUSE_FILTER_STOP
	_snatch_ring.tooltip_text = "낚아채기 (적 왼쪽 클릭 · Enter): 재사용 %s초. 어둠 속의 적은 들키지 않고 낚아채요\n불빛 속의 적은 피해 ×%s · 쓰러뜨리면 지닌 피 +%d\n대신 드러나 맞고, 못 쓰러뜨린 그 사람은 겁에 질려 달아나요 (놓치면 의심)\n못 쓰러뜨리면 손을 외워 어둠에 들 때까지 피해 ×%s (손은 %s초 뒤에)" % [BattleOutcome.sec(battle.snatch_cooldown()),
			String.num(battle.dark.lit_snatch_power, 1), battle.dark.lit_kill_blood, String.num(battle.dark.lit_wary_power, 1), BattleOutcome.sec(battle.dark.lit_snatch_cooldown)]
	_place(_snatch_ring, "bc", 344.5, 354.5, 79, 77)
	_skills_box = Control.new()
	_skills_box.name = "Skills"
	_skills_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_place(_skills_box, "bc", 0, SKILL_Y, 0, 0)
	for i in 5 if encounter.dark_kind == "rescue" else maxi(4, battle.lord_skills.size()):
		var button := DarkHud.ArtButton.new(_paint_skill.bind(i))
		button.name = "Skill%d" % (i + 1)
		button.position = Vector2(SKILL_X[i], 0) * DarkHud.U
		button.size = Vector2(51, 60) * DarkHud.U
		if i < battle.lord_skills.size():
			button.pressed.connect(_press_skill.bind(i))
		else:
			button.text = "%d\n(빈 칸)" % (i + 1)
			if _dead_slots():
				button.tooltip_text = "꺼진 서약등. 사람을 구해 서약하면 다시 켜져요"
			button.disabled = true
			button.visible = i < 4  # 다섯째 칸은 스킬이 들어올 때 보임
		_skills_box.add_child(button)
		skill_buttons.append(button)


## 전투 중에 새로 들어온 스킬의 칸을 엶 (구출 전투, C-259)
func open_new_slots() -> void:
	for i in mini(battle.lord_skills.size(), skill_buttons.size()):
		var button: Button = skill_buttons[i]
		if button.disabled:
			button.disabled = false
			button.visible = true
			button.pressed.connect(_press_skill.bind(i))


func _paint_skill(ci: Button, i: int) -> void:
	if i >= battle.lord_skills.size():
		DarkHud.empty_slot(ci, i + 1, _dead_slots())
		return
	var skill: SkillData = battle.lord_skills[i]
	if rescue != null and rescue.waiting() and rescue.runner.learning == skill.id and aim != skill:
		DarkHud.glow(ci, 0, 0, 51, 60, DarkHud.GOLD)
	DarkHud.skill(ci, {"id": skill.id, "name": skill.display_name, "evolved": skill.evolved, "number": i + 1, "cost": battle.skill_cost(skill), "blood": battle.carried_blood,
			"cd": float(battle.skill_cd.get(skill.id, 0.0)), "total": battle.skill_cooldown(skill), "block": battle.skill_block_reason(skill), "aiming": aim == skill, "full": battle.renamed.has(skill.id) and skill.id.begins_with("dh_")})
	if _menace_help and _menace_on() and aim != skill and battle.menace.answered_by(skill.id) and battle.skill_block_reason(skill) == "":  # 지금의 노림에 답이 되는 스킬
		DarkHud.glow(ci, 0, 0, 51, 60, Color(DarkHud.READY, 0.6 + 0.4 * sin(Time.get_ticks_msec() / 130.0)))
		var way: int = 2 if battle.menace.kind == DarkMenace.Kind.DRAIN else (1 if skill.id == "dh_bless" else 0)
		var tag: String = ["끊기", "버티기", "쓰기"][way]
		DarkHud.box(ci, 1, -14, 49, 14, DarkHud.WELL, DarkHud.READY)
		DarkHud.art(ci, "ui/" + ["tag_break", "tag_guard", "tag_spend"][way], 3, -12.5)
		DarkHud.text(ci, Vector2(32, -12), tag, DarkHud.READY, "s", 0, false)
	elif battle.link_left > 0.0 and battle.link_unit != null and aim != skill and not over and battle.skill_block_reason(skill) == "":  # ★4의 이름을 부름: 지금 쓰면 그 동료가 이어서 움직임
		DarkHud.glow(ci, 0, 0, 51, 60, Color(DarkHud.READY, 0.55))
		DarkHud.box(ci, 1, -14, 49, 14, DarkHud.WELL, DarkHud.READY)
		DarkHud.text(ci, Vector2(25.5, -12), "%d초" % ceili(battle.link_left), DarkHud.READY, "s", 0, false)


## 새 이야기: 아직 안 켜진 칸은 꺼진 서약등
func _dead_slots() -> bool:
	return GameStore.now.run != null


## 노림에 무엇으로 답할지 알려 주나: 노림의 종류마다 처음 몇 번만 (그 뒤는 누가 무엇을 하는지만). 설정으로 늘 켤 수 있음
const MENACE_LESSONS: int = 4
var _menace_help: bool = true


func _count_menace() -> void:
	_menace_help = true
	if not in_night() or auto or GameSettings.now.menace_help:
		return
	var key: String = Flags.MENACE_SEEN + String(DarkMenace.Kind.keys()[battle.menace.kind]).to_lower()
	var seen: int = int(GameStore.now.run.field_flags.get(key, 0))
	_menace_help = seen < MENACE_LESSONS
	if _menace_help:
		GameStore.now.run.field_flags[key] = seen + 1


## 지금 노리는 적이 있나
func _menace_on() -> bool:
	return not over and battle.menace != null and battle.menace.by != null


## 커서가 가리키는, 지금 낚아채면 드러나는 적 (손 버튼 · 커서 · 눈 표시가 같이 봄). 없으면 null
func lit_hover() -> DarkUnit:
	if over or not mouse_on or is_aiming() or not battle.order_queue.is_empty():
		return null
	var target: DarkUnit = enemy_at(mouse_stage)
	return target if target != null and battle.would_expose(target) and not battle.in_web(target.pos) else null


## 동료 카드 한 장의 너비 (도트): 마지막 스킬 칸 (구출 전투는 5번)과 오른쪽 끝 사이를 나눔. 넓으면 58
func ally_card_width(count: int) -> float:
	var room: float = 761.0 - (SKILL_X[skill_buttons.size() - 1] + 51.0 + 5.0)
	return minf(ALLY_W, floorf((room + 1.0) / maxi(count, 1)) - 1.0)


## 오른쪽 아래: 동료 카드
func _build_allies() -> void:
	var cards := HBoxContainer.new()
	cards.name = "Portraits"
	cards.alignment = BoxContainer.ALIGNMENT_END
	cards.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var allies: Array[DarkUnit] = battle.stage_units.filter(func(u: DarkUnit) -> bool: return u.is_ally())
	var card_w: float = ally_card_width(allies.size())
	cards.add_theme_constant_override("separation", 1 if card_w < ALLY_W else roundi(DarkHud.U))
	var w: float = maxf(allies.size() - 1, 0.0) * (card_w + 1.0) + card_w
	_place(cards, "br", 761.0 - w, 358, w, 70)
	for unit in allies:
		_ally_faces[unit] = _ally_face(unit)
		var card := DarkHud.ArtButton.new(func(ci: Button) -> void:
			DarkHud.ally(ci, unit, _ally_faces[unit], battle.talent_cooldown(unit), can_pick(unit),
					battle.call_block_reason(unit) == "" and not over, sin(PI * float(_called.get(unit, 0.0)) / CALL_LIFT_SECONDS) * 7.0,
					float(_hint_glow.get(unit, 0.0)) * (0.65 + 0.35 * sin(_hint_clock * TAU / HINT_PULSE_SECONDS)))
			if _menace_on() and battle.menace.at == unit:
				DarkHud.glow(ci, 0, 0, card_w, 70, Color(EYE, 0.65 + 0.35 * sin(Time.get_ticks_msec() / 110.0)))
			_paint_star(ci, unit, card_w))
		card.name = "Ally_" + unit.data.id
		card.text = unit.get_display_name()
		card.custom_minimum_size = Vector2(card_w, 70) * DarkHud.U
		card.button_down.connect(_hold_card.bind(unit))
		card.pressed.connect(_press_ally.bind(unit))
		card.mouse_entered.connect(func() -> void: hover_ally = unit)
		card.mouse_exited.connect(func() -> void:
			if hover_ally == unit:
				hover_ally = null)
		cards.add_child(card)
		ally_cards[unit] = card
	_ally_tip = line_label("AllyTip", DarkHud.INK)
	_ally_tip.add_theme_stylebox_override("normal", line_box(DarkHud.SILVER))
	_ally_tip.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_ally_tip.visible = false
	_place(_ally_tip, "br", 760, 344, 0, 0)


## 이름 있는 동료의 id (h_bram …). 없으면 ""
func ally_named(unit: DarkUnit) -> String:
	var named: String = "" if GameStore.now.run == null else String(GameStore.now.run.hunter(unit.data.id).get("named", ""))
	if named == "":  # 테스트 전투 · 런 밖: 이름 있는 다섯의 이름이면 그 사람
		named = String(FACE_BY_NAME.get(unit.get_display_name(), ""))
	return named


## 동료 얼굴: 이름 있는 동료의 도트 초상 (대화창과 같은 그림). 없으면 조합 얼굴 (PortraitArt)
func _ally_face(unit: DarkUnit) -> Texture2D:
	var named: String = ally_named(unit)
	var job: String = "" if GameStore.now.run == null else String(GameStore.now.run.hunter(unit.data.id).get("job", ""))
	var face: Texture2D = DarkHud.tex("ally/face_" + named) if named != "" else null
	return face if face != null else PortraitArt.hunter(unit.data.id, named, job)


## 안내 문장. {스킬 id}는 지금 그 스킬이 있는 칸 번호로 바꿈 (장착 순서가 바뀌어도 맞게)
func _lesson_line(id: String) -> String:
	var text: String = String(battle.dark.prologue_lines.get(id, ""))
	if _oath_story() and battle.dark.oath_lines.has(id):
		text = String(battle.dark.oath_lines[id])
	for i in battle.lord_skills.size():
		text = text.replace("{%s}" % battle.lord_skills[i].id, str(i + 1))
	var unset := RegEx.create_from_string(" ?\\(\\{\\w+\\}번\\)")  # 칸에 없는 스킬은 번호를 뺌
	return unset.sub(text, "", true)


## 서장 전투 (6-1): 배우는 순서대로 버튼이 하나씩 보임 — 1 낚아채기 · 2 아이템 · 3 스킬 (+ 동료 태도) · 4 갈증
func _setup_lesson() -> void:
	if not battle.lesson.begins_with("tutorial_") or battle.kind != "prologue":
		return
	_lesson_no = int(battle.lesson.trim_prefix("tutorial_"))
	auto_button.visible = not in_night() or encounter.auto_ok
	subdue_button.visible = false  # 서장엔 사람 적이 없음
	item_box.visible = _lesson_no >= 2
	_skills_box.visible = _lesson_no >= 3
	if not _oath_story() and battle.dark.prologue_skills_shown.has(_lesson_no):  # 안내 문장이 알려 주는 스킬만 (C-263): 나머지는 다음 전투에서 소개와 함께
		_show_skills(battle.dark.prologue_skills_shown[_lesson_no])
	hold_button.visible = _lesson_no >= 3
	form_button.visible = _lesson_no >= 4
	if _oath_story():  # 새 이야기 (C-228): 낀 스킬만 칸이 보임 (하겐 전에는 없음), 아이템 · 태도는 2일 밤부터
		var _shown: Array = battle.lord_skills.map(func(s: SkillData) -> String: return s.id)
		item_box.visible = false
		hold_button.visible = _lesson_no in [4, 6]  # 태도 버튼은 2일 밤 길목부터
		form_button.visible = false
		_skills_box.visible = true  # 꺼진 서약등 네 칸은 처음부터 보임 (잃은 자리)
	for c: Control in [dawn_label, dawn_bar, witness]:  # 새벽빛 · 목격자가 없는 전투 (자리는 그대로)
		c.modulate.a = 0.0
		c.set_meta("gone", true)
	if _lesson_no == 1 and in_night() and not auto:
		_first_wait = true
		lesson_label.text = _lesson_line("tutorial_1_wait")
		battle.snatched.connect(func(_target: DarkUnit, _lit: bool, _killed: bool) -> void:
			if _first_wait:
				_first_wait = false
				lesson_label.text = _lesson_text)
	if _oath_story() and _lesson_no == 4:
		_setup_first_form()


## 첫 본모습 (C-228 단계 4): 송곳니 HP 절반 → 구름이 걷히고 멈춤 → 세바스 한마디 → 본모습 버튼 (처음 보임)
func _setup_first_form() -> void:
	for u: DarkUnit in battle.stage_units:
		if u.data.id == "ash_fang":
			battle.bare_at_half = u
			_fang_fight = true
	battle.moon_bared.connect(func() -> void:
		cancel_aim()
		form_button.visible = true
		if auto or quick:
			battle.use_true_form()
			return
		_form_wait = true
		paused = false
		_pause_label.visible = false
		_show_form_ring()
		lesson_label.text = _lesson_line("tutorial_4_wait")
		GameStore.now.first_guide.say(["아가씨. …참지 마십시오."] as Array[String]))
	battle.true_form_changed.connect(func(on: bool) -> void:
		_form_wait = false
		if form_button.visible:
			lesson_label.text = _lesson_line("tutorial_4_form") if on else _lesson_text)


## 첫 본모습을 기다리는 동안 버튼 둘레에 뛰는 금색 테 (C-306): 전투가 멈춘 것처럼 보이지 않게. 무대를 눌러도 드러남
func _show_form_ring() -> void:
	var ring := Panel.new()
	ring.name = "FormRing"
	ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var line := StyleBoxFlat.new()
	line.draw_center = false
	line.border_color = GOLD
	line.set_border_width_all(4)
	line.set_corner_radius_all(4)
	ring.add_theme_stylebox_override("panel", line)
	form_button.add_child(ring)
	ring.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, -8)
	var beat: Tween = ring.create_tween().set_loops()
	beat.tween_property(ring, "modulate:a", 0.25, 0.4)
	beat.tween_property(ring, "modulate:a", 1.0, 0.4)
	# 한 번만: 본모습이 풀릴 때 또 불리면 이미 지운 테를 붙잡고 있어 오류
	battle.true_form_changed.connect(func(_on: bool) -> void: ring.queue_free(), CONNECT_ONE_SHOT)


## 스킬 칸을 이 id들만 보이게
func _show_skills(shown: Array) -> void:
	for i in skill_buttons.size():
		skill_buttons[i].visible = i < battle.lord_skills.size() and shown.has(battle.lord_skills[i].id)


## 새 이야기의 서장 전투인가 (C-228)
func _oath_story() -> bool:
	return in_night() and battle.kind == "prologue"


func _skill_of(id: String) -> SkillData:
	for skill: SkillData in battle.lord_skills:
		if skill.id == id:
			return skill
	return null


## 처음 「한 획」을 배울 때 무대에 보이는 금색 선 [시작, 끝]. 기다리는 중이 아니면 빈 것
func guide_line() -> PackedVector2Array:
	if rescue != null and rescue.waiting() and rescue.runner.learning == "dh_stroke":  # 하겐의 서약 (C-320)
		return battle.best_stroke()
	return PackedVector2Array()


## 처음 누를 적 (서장 전투 1의 고리): 영주 자리에서 가장 가까운 어둠 속의 적. 없으면 null
func first_target() -> DarkUnit:
	if not (_first_wait or (opening != null and not opening.entering() and opening.runner.learning == "snatch")) or over:
		return null
	var best: DarkUnit = null
	for u: DarkUnit in battle.stage_units:
		if u.team == BattleUnit.Team.ENEMY and u.on_stage() and battle.snatch_block_reason(u) == "" and not battle.unit_lit(u):
			if best == null or u.pos.distance_to(lord_mark()) < best.pos.distance_to(lord_mark()):
				best = u
	return best


func _connect_fx() -> void:
	stage_view.fx.listen(battle)
	battle.hit.connect(func(attacker: BattleUnit, victim: BattleUnit, amount: int, info: Dictionary) -> void:
		stage_view.on_hit(attacker, victim, bool(info.get("lord", false)))
		if bool(info.get("lord", false)):  # 영주가 맞음 (C-204): 눈 자리에 숫자 + 화면 가장자리 붉은 번쩍
			show_float(stage_view.over_lord(), "-%d" % amount, EYE, 1.0, "t")
			skill_fx.append({"kind": "bite", "pos": stage_view.lord_at(), "life": 0.35, "total": 0.35})
			_hurt_flash = 0.45
			stage_view.fx.sfx.play("hurt")
			return
		var unit: DarkUnit = victim as DarkUnit
		if unit == null:
			return
		if bool(info.get("fog", false)):  # 피안개: 작고 붉은 숫자가 톡톡
			show_float(stage_view.over_head(unit), "-%d" % amount, Color("ff3b52") if bool(info.get("soaked", false)) else Color("ff6b7a"), 0.8, "t" if bool(info.get("soaked", false)) else "s")
			return
		var color: Color = Color("ffb3a8") if unit.is_ally() else Color("ffe1a8")
		var mine: bool = bool(info.get("snatch", false)) or bool(info.get("throw", false))  # 영주의 손은 크게, 나머지 주고받는 숫자는 작게 비켜서
		var heavy: bool = mine or bool(info.get("menace", false))
		_damage_number(unit, amount, mine, heavy, info, color)
		if attacker == null and bool(info.get("stroke", false)):  # 낚아채기는 snatched에서 (영주가 선 쪽을 알아야 해서)
			stage_view.fx.on_stroke_hit(unit, bool(info.get("back", false)))
		elif attacker is DarkUnit and (attacker as DarkUnit).ranged:
			stage_view.fx.arrow(attacker as DarkUnit, unit)
		elif attacker is DarkUnit and (info.has("counter") or info.has("guard")):  # 가까운 보통 공격 (attack_with · 영주 대신 맞음)
			stage_view.fx.sfx.play("bite" if (attacker as DarkUnit).data.faction in ["beast", "werewolf"] else "melee"))
	battle.guards_came.connect(func(list: Array[DarkUnit], left: int) -> void:  # 남작의 호위가 더 들어옴
		stage_view.fx.sfx.play("horn")
		stage_view.fx.sfx.play("door_break", 1.0, -4.0)
		stage_view.fx.shake(3.0, 0.5)
		_banner("문이 부서질 듯 열린다! 호위 %d명 더%s" % [list.size(), "" if left > 0 else " · 마지막 무리"], RED, 2.4))
	battle.guards_ran.connect(func(_count: int) -> void: _banner("남은 호위가 무기를 버리고 달아난다", Color("9be0a0"), 2.4))
	battle.knocked_out.connect(func(unit: BattleUnit, _last: bool) -> void:
		var u: DarkUnit = unit as DarkUnit
		if u != null:
			if not u.subdued:
				stage_view.fx.sfx.play("ally_down" if u.is_ally() else "enemy_down")
			show_float(stage_view.over_head(u), "" if not u.is_ally() or opening != null else "%s 부상" % u.get_display_name(), Color.WHITE, 1.1)
			if u.is_ally() and in_night() and rescue == null:  # 쓰러진 동료 (C-306): 어떻게 되는지 바로 알림
				_banner("%s 쓰러졌다! 죽지는 않지만 오늘 밤은 더 못 싸운다" % BattleTypes.josa(u.get_display_name(), "이", "가"), RED, 3.0)
				if not quick:
					GameStore.now.first("first_ally_down"))
	battle.snatched.connect(func(target: DarkUnit, lit: bool, killed: bool) -> void:
		if battle.order_running:  # 사냥 순서: 할퀴는 대신 스치며 그음
			stage_view.on_order_cut(target, lit, killed)
			if lit:
				_later(PENALTY_AFTER, func() -> void:
					if not skill_fx.any(func(f: Dictionary) -> bool: return f.get("text", "") == "드러났다!"):
						show_float(stage_view.over_lord(12.0), "드러났다!", RED, 1.2, "t"))
			return
		stage_view.on_snatch(target, lit, killed)
		if not lit and not target.subdued:  # 피가 안 찬 까닭을 그 자리에서
			var why: String = "피가 없는 적" if not battle.has_blood(target) else ("은에 데었다 · 피 −%d" % battle.dark.silver_burn if target.tag == "silver" and not killed else ("피가 가득" if battle.carried_blood >= battle.blood_max else ""))
			if why != "":
				show_float(stage_view.over_head(target), why, DarkHud.SUB, 0.9)
		if lit:  # 얻은 것이 먼저, 치를 값은 조금 뒤
			var talking: bool = skill_fx.any(func(f: Dictionary) -> bool: return String(f.kind) == "line")  # 말풍선이 떠 있으면 발밑에
			if gimmick_view != null:
				gimmick_view.hold(1.1)
			show_float(stage_view.seat(target) + Vector2(0, 30) if talking else stage_view.over_head(target, 30.0), "빛 속 한 방%s" % [" · 피 +%d" % battle.dark.lit_kill_blood if killed and battle.has_blood(target) else (" · 손을 봤다" if target.wary else "")], GOLD if killed or not target.wary else RED, 1.1, "t")
			_later(PENALTY_AFTER, func() -> void: show_float(stage_view.over_lord(12.0), "드러났다!", RED, 1.2, "t")))
	battle.skill_felt.connect(func(unit: DarkUnit, kind: String, text: String) -> void:  # 스킬이 만든 한 가지
		if kind == "parry":
			stage_view.fx.sfx.play("parry")
			stage_view.fx.stop_left = DarkSkillFx.LIT_STOP
			stage_view.fx.shake(2.2, 0.3)
			stage_view.fx.shot_on("pierce", unit, "chest")
		show_float(stage_view.over_head(unit) if kind != "order" else stage_view.seat(unit) + Vector2(0, 34), text, GOLD if kind in ["parry", "charm", "fury", "order"] else Color("c4b4ff"), 1.3, "m" if kind in ["parry", "charm"] else "s"))
	if battle.menace != null:
		battle.menace.started.connect(func(_by: DarkUnit, _at: DarkUnit) -> void:
			_count_menace()
			stage_view.fx.sfx.play("menace"))
		battle.menace.broken.connect(func(by: DarkUnit, why: String) -> void:
			show_float(stage_view.over_head(by), "끊었다! %s" % why, DarkHud.READY, 1.3, "m"))
		battle.menace.delayed.connect(func(by: DarkUnit) -> void:
			show_float(stage_view.over_head(by, 30.0), "잠깐 늦췄을 뿐이다", RED, 1.2))
		battle.menace.landed.connect(func(by: DarkUnit, at: DarkUnit) -> void:
			stage_view.fx.shake(1.6, 0.3)
			show_float(stage_view.over_head(at if at != null else by), ["막지 못했다", "불길이 커졌다", "상처가 아물었다", "피를 빼앗겼다 −%d" % battle.dark.drain_blood][battle.menace.kind], RED, 1.2))
	battle.role_used.connect(_tell_talent)
	battle.role_used.connect(_show_talent)
	battle.exclusive_used.connect(func(unit: DarkUnit, text: String) -> void:  # 동료 전용 아이템 (C-264): 주인 머리 위에
		show_float(stage_view.over_head(unit), text, GOLD, 1.3))
	battle.witnessed.connect(func(list: Array) -> void: _later(PENALTY_AFTER, _show_witnesses.bind(list)))
	battle.escaped.connect(func(unit: DarkUnit) -> void:
		if opening != null:  # 시작 전투: 의심이 없음
			return
		var p := Vector2(clampf(unit.pos.x, 70, battle.dark.stage_width - 70), clampf(unit.pos.y, 50, battle.dark.stage_height - 20))
		show_float(p, "달아났다 · 의심 +%d" % battle.dark.witness_suspicion, RED, 1.6))
	battle.tracker_arrived.connect(func(unit: DarkUnit) -> void:
		if in_night() and not quick:
			GameStore.now.first("first_hunter")
		if not skill_fx.any(func(f: Dictionary) -> bool: return f.get("text", "") == "횃불 든 추적자가 왔다"):  # 둘이 같이 오면 한 번만
			show_float(unit.pos + Vector2(-110, 20), "횃불 든 추적자가 왔다", GOLD, 2.2))
	battle.ally_called.connect(func(unit: DarkUnit) -> void:
		_called[unit] = CALL_LIFT_SECONDS
		var line: String = String(battle.dark.call_lines.get(ally_named(unit), ""))
		if line != "" and gimmick_view != null:  # 결전 · 강한 몹: 약속 · 남작의 말과 한 줄로
			gimmick_view.answer(unit, line)
		elif line != "":
			skill_fx.append({"kind": "line", "unit": unit, "pos": unit.pos, "text": line, "life": 1.8, "total": 1.8}))
	battle.skill_used.connect(func(id: String) -> void:
		if id == "dh_bless":
			for u in battle.stage_units:
				if u.is_ally() and u.on_stage():
					show_float(stage_view.over_head(u), "+%d" % battle.bless_amount(), Color("9be0a0"), 1.0))


## 본 사람들 (낚아챈 연출이 지난 뒤): 머리 위 「봤다!」 · 위쪽 큰 줄 · 처음이면 세바스 한 마디 (그동안 전투는 멈춤)
func _show_witnesses(list: Array) -> void:
	if over:
		return
	if in_night() and not quick:
		GameStore.now.first("first_witness")
	for u: DarkUnit in list:
		show_float(stage_view.over_head(u), "히익…!", Color("bcd4f0"), 1.2)
	if in_night():
		_banner("들켰다! 겁에 질려 달아난다 · 놓치면 의심 +%d" % mini(list.size() * battle.dark.witness_suspicion, battle.dark.witness_suspicion_max), RED, 2.6)


## 벌의 연출이 보상보다 늦게 뜨는 초 · 미뤄 둔 연출 [{t, call}]
const PENALTY_AFTER: float = 0.55
var _pending: Array[Dictionary] = []


func _later(seconds: float, call: Callable) -> void:
	_pending.append({"t": seconds, "call": call})


func _tick_later(dt: float) -> void:
	var due: Array[Dictionary] = []
	for one in _pending:
		one.t = float(one.t) - dt
		if float(one.t) <= 0.0:
			due.append(one)
	for one in due:
		_pending.erase(one)
		(one.call as Callable).call()


## 재주를 쓴 것이 보이게 (C-306): 쓴 동료 머리 위에 재주 이름, 덫에 걸린 적 머리 위에 묶인 초. 결과 창에 셈
var _talent_uses: Dictionary = {}  # 동료 → 쓴 횟수
var _traps_sprung: int = 0


func _show_talent(unit: DarkUnit, kind: String, info: Dictionary) -> void:
	if opening != null:
		return
	skill_fx.assign(skill_fx.filter(func(f: Dictionary) -> bool: return not f.has("talent")))  # 재주 글은 한 번에 하나만
	if kind == "snap":
		var caught: DarkUnit = info.target
		_traps_sprung += 1
		show_float(stage_view.over_head(caught), "덫에 걸렸다! %s초 묶임" % BattleOutcome.sec(caught.rooted), GOLD, 1.6, "t")
		skill_fx[-1]["talent"] = true
	elif unit != null and unit.is_ally() and unit.talent != "":
		_talent_uses[unit] = int(_talent_uses.get(unit, 0)) + 1
		show_float(stage_view.over_head(unit), DarkTypes.TALENT_NAMES.get(unit.talent, unit.talent) + "!", Color("8fd0ff"), 1.3)
		skill_fx[-1]["talent"] = true


## 결과 창의 한 줄: 동료마다 재주를 몇 번 썼나
func _talent_lines() -> PackedStringArray:
	var lines: PackedStringArray = []
	for unit: DarkUnit in _talent_uses:
		lines.append("%s의 「%s」 %d번%s" % [unit.get_display_name(), DarkTypes.TALENT_NAMES.get(unit.talent, unit.talent), _talent_uses[unit],
				" · 걸린 적 %d" % _traps_sprung if unit.talent == "trap" else ""])
	return lines


## 화면 가운데 위에 크게 뜨는 한 줄 (들킴 · 동료 쓰러짐)
func _banner(text: String, color: Color, seconds: float) -> void:
	if _banner_label == null:
		_banner_label = line_label("BannerLine", color)
		GameTheme.title(_banner_label, 20)
		_banner_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_banner_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		center(_banner_label, "tc", 100 if gimmick_view != null else 92)  # 강한 몹 장치의 안내 줄 아래
	_banner_label.text = text
	_banner_label.add_theme_color_override("font_color", Color.WHITE)
	_banner_label.add_theme_stylebox_override("normal", slim_box(color))
	_banner_label.reset_size()
	_banner_label.visible = true
	banner_left = seconds


var _banner_label: Label
var banner_left: float = 0.0


## 피해 숫자: 영주의 손 · 노림은 크게. 주고받는 작은 피해는 같은 유닛끼리 한 숫자로 합치고, 동료가 준 피해는 흐리게
const MERGE: float = 0.7


func _damage_number(unit: DarkUnit, amount: int, mine: bool, heavy: bool, info: Dictionary, color: Color) -> void:
	var at: Vector2 = stage_view.over_head(unit)
	if not heavy:
		for one in skill_fx:
			if one.get("small") == unit and float(one.total) - float(one.life) < MERGE:
				one.sum = int(one.sum) + amount
				one.text = "-%d" % int(one.sum)
				one.life = float(one.total) - 0.1
				return
		show_float(at, "-%d" % amount, Color(color, 0.95 if unit.is_ally() else 0.6), 0.9)
		skill_fx[-1]["small"] = unit
		skill_fx[-1]["sum"] = amount
		return
	var size_kind: String = "l" if mine and not bool(info.get("stroke", false)) and not bool(info.get("throw", false)) and not battle.order_running else "t"
	if size_kind == "l" and not bool(info.get("crit", false)) and not bool(info.get("lit", false)):  # 급소나 불빛 속 한 방만 가장 크게
		size_kind = "m"
	show_float(at + Vector2(0, 0 if not battle.order_running else -30), "-%d%s" % [amount, "!" if bool(info.get("crit", false)) else ""], GOLD if bool(info.get("lit", false)) else (Color.WHITE if mine else EYE), 1.0, size_kind)


func show_float(p: Vector2, text: String, color: Color, life: float, size_kind: String = "s") -> void:
	if text == "":
		return
	var one: Dictionary = {"kind": "text", "pos": p, "text": text, "color": color, "life": life, "total": life, "size": size_kind}
	if opening == null:
		one.pos = _free_spot(one)
	skill_fx.append(one)


## 먼저 뜬 글 · 「큰 기술!」과 안 겹치는 자리 (무대 좌표): 짧은 글은 옆부터, 긴 글은 위부터. 다 찼으면 그냥 제자리
func _free_spot(one: Dictionary) -> Vector2:
	var box: Rect2 = stage_view.float_box(one)
	var taken: Array[Rect2] = []
	for other in skill_fx:
		if String(other.kind) == "text":
			taken.append(stage_view.float_box(other))
	for unit in battle.stage_units:
		if unit.wind_left > 0.0 and unit.on_stage():
			taken.append(stage_view.cast_word(unit))
	var tries: Array[Vector2] = []
	for row in 4:
		for side: float in [0.0, 1.0, -1.0]:
			tries.append(Vector2(side * (box.size.x + 4.0), -row * (box.size.y + 1.0)))
	if box.size.x > 70.0:
		tries.sort_custom(func(a: Vector2, b: Vector2) -> bool: return absf(a.x) * 10.0 - a.y < absf(b.x) * 10.0 - b.y)
	for by: Vector2 in tries:
		var spot := Rect2(box.position + by, box.size)
		if spot.position.y >= minf(lines_end, box.position.y) and not taken.any(func(t: Rect2) -> bool: return t.intersects(spot)):
			return stage_view.to_stage(stage_view.to_view(one.pos) + by)
	return one.pos


# ── 시간 ──────────────────────────────────────────────

## 동료의 재주 소개 (C-269): 새 이야기에서 영입한 뒤 첫 전투의 첫 사용 때만 잠깐 느려지며 이름과 하는 일을 보여 줌.
## 그 전투에서 안 썼으면 다시 안 나옴 (RunState.record_battle이 표시). 구출 전투 (아직 손님)와 [자동]에서는 안 함
const TALENT_SLOW: float = 0.3
const TALENT_SECONDS: float = 2.6
var _talent_left: float = 0.0
var _talent_label: Label


func _tell_talent(unit: DarkUnit, _kind: String, _info: Dictionary) -> void:
	if unit == null or not unit.is_ally() or _talent_left > 0.0 or auto or quick or over or not in_night():
		return
	if opening != null or rescue != null or GameStore.now.run.hunter(unit.data.id).is_empty() or not DarkHud.TALENT_HELP.has(unit.talent):
		return
	var flag: String = RunState.TALENT_TOLD + unit.data.id
	if GameStore.now.run.field_flags.has(flag):
		return
	GameStore.now.run.field_flags[flag] = true
	_talent_left = TALENT_SECONDS
	_talent_label = line_label("TalentLine", Color(1.0, 0.92, 0.7))
	_talent_label.add_theme_stylebox_override("normal", line_box(GOLD))
	_talent_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_talent_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center(_talent_label, "tc", 58)
	_talent_label.text = "%s의 재주 「%s」\n%s" % [unit.get_display_name(), DarkTypes.TALENT_NAMES.get(unit.talent, unit.talent), DarkHud.TALENT_HELP[unit.talent]]
	if lesson_label != null and lesson_label.visible and lesson_label.text != "":  # 안내 문장이 있으면 그 아래
		_talent_label.position.y = lesson_label.position.y + lesson_label.size.y + 8.0


## 지금 시간이 흐르는 비율: 일시정지 0 · 스킬 조준 중 30% · 보통 1
func time_scale() -> float:
	if paused or over:
		return 0.0
	if opening != null and opening.waiting():  # 시작 전투: 배우는 것을 쓸 때까지
		return 0.0
	if rescue != null and rescue.waiting():  # 구출 전투: 대사 · 약속 · 되찾은 스킬을 쓸 때까지
		return 0.0
	if _first_wait and not auto:  # 서장 전투 1: 첫 낚아채기를 기다림
		return 0.0
	if _form_wait and not auto:  # 새 이야기: 첫 본모습을 기다림
		return 0.0
	if GameStore.now.first_guide != null and GameStore.now.first_guide.busy():  # 세바스 한 마디가 떠 있는 동안은 멈춤
		return 0.0
	if _talent_left > 0.0:  # 동료의 재주를 처음 보는 순간 (C-269)
		return TALENT_SLOW
	if is_pulling():
		return battle.dark.string_time_scale
	if aim != null and line_on:  # 한 획을 긋는 동안: 시간 15%
		return battle.dark.stroke_time_scale if throw_unit == null else battle.dark.throw_time_scale
	return battle.dark.aim_time_scale if aim != null else 1.0


## 그림자 목줄을 처음 쓸 수 있게 된 전투 (그레이): 장치전에서는 위쪽 안내가 한 줄만 보이게, 쓸 수 있는 동안만 장치 글 대신 잠깐 (쓰거나 몇 초 지나면 끝)
const LEASH_LESSON: String = "act2_leash"
var _leash_told: bool = false
var _leash_tell: float = 6.0


func _tell_leash(delta: float) -> void:
	if battle.lesson != LEASH_LESSON or lesson_label == null or gimmick_view == null or _leash_told or over:
		return
	var ready: bool = battle.lord_skills.any(func(s: SkillData) -> bool: return s.id == "a2_leash" and battle.skill_block_reason(s) == "")
	lesson_label.visible = ready
	if ready and not paused:
		_leash_tell -= delta
		if _leash_tell <= 0.0:
			_leash_told = true
			lesson_label.visible = false


## 위쪽에 배우는 글이 떠 있나 (장치 글은 그동안 쉼)
func is_teaching() -> bool:
	return battle.lesson == LEASH_LESSON and lesson_label != null and lesson_label.visible


func _process(delta: float) -> void:
	_tick_vow_hold()
	_tell_leash(delta)
	if _intro_left > 0.0 and lesson_label != null:
		_intro_left -= delta
		if _intro_left <= 0.0:
			lesson_label.text = _lesson_text
	if _talent_left > 0.0 and not paused:
		_talent_left -= delta
		if _talent_left <= 0.0 or over:
			_talent_left = 0.0
			_talent_label.queue_free()
			_talent_label = null
	if banner_left > 0.0:
		banner_left -= delta
		_banner_label.visible = banner_left > 0.0 and not over
	var pace: Array[float] = stage_view.fx.pace(delta, delta * time_scale())  # 맞는 순간의 멈춤 · 변신 (C-227)
	var flow: float = pace[0] if boss_show == null or boss_show.intro_left <= 0.0 else 0.0  # 등장 그림이 가린 동안은 맞지 않음
	_hurt_flash = maxf(_hurt_flash - delta, 0.0)
	if throw_unit != null and not throw_unit.on_stage():  # 당기는 사이에 쓰러짐
		throw_unit = null
		line_on = false
	if battle.skill_target_kind(aim) == "order":  # 찍는 사이에 쓰러진 적은 빠짐
		order_picks.assign(order_picks.filter(func(u: DarkUnit) -> bool: return u.on_stage()))
	else:
		order_picks.clear()
	if is_pulling():
		battle.pull_string(mouse_stage + _string_from)
	for unit: DarkUnit in _called:
		_called[unit] = maxf(float(_called[unit]) - delta, 0.0)
	_advance_hint(delta)
	for fx in skill_fx:
		fx.life = float(fx.life) - (flow if not over else delta)
	skill_fx = _alive_fx()
	_tick_later(delta if over else flow)
	if not over:
		if _is_test_plan():
			DarkTestPlan.apply_cheats(battle)
		_accum += flow
		var guard: int = 0
		battle.ai_policy = DarkTypes.Policy.CAREFUL if auto else DarkTypes.Policy.NONE
		while _accum >= battle.dark.tick and guard < 5:
			_accum -= battle.dark.tick
			guard += 1
			battle.step()
			if _is_test_plan():
				DarkTestPlan.apply_cheats(battle)
			if battle.is_over():
				break
		if guard >= 5:
			_accum = 0.0  # 프레임이 밀렸을 때 한꺼번에 몰아 돌리지 않음
		if battle.is_over():
			finish()
	stage_view.advance((delta if over else pace[1]) * (boss_show.slow() if boss_show != null else 1.0))
	_refresh()
	_clear_view(delta)


func _alive_fx() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for fx in skill_fx:
		if float(fx.life) > 0.0:
			out.append(fx)
	return out


# ── 입력 ──────────────────────────────────────────────

func _unhandled_input(event: InputEvent) -> void:
	if _setup != null or (event is InputEventKey and event.is_echo()):
		return
	if over:
		if event.is_action_pressed("ui_accept"):
			if opening != null:
				get_viewport().set_input_as_handled()
				opening.leave()
				return
			var ok: Button = _result.find_child("ResultOk", true, false) if _result != null else null
			if ok != null:
				get_viewport().set_input_as_handled()
				ok.pressed.emit()
		return
	if event.is_action_pressed("battle_pause"):  # Space. battle_attack에도 Space가 있어 먼저 봄 (새 전투에선 Space = 일시정지)
		get_viewport().set_input_as_handled()
		_toggle_pause()
		return
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		if is_aiming():
			cancel_aim()
		else:
			_open_menu()
		return
	if paused:  # 멈춘 동안은 볼 수만 있음 (예약 없음)
		return
	for i in SKILL_ACTIONS.size():
		if event.is_action_pressed(SKILL_ACTIONS[i]):
			get_viewport().set_input_as_handled()
			_press_skill(i)
			return
	if opening != null and not event.is_action_pressed("battle_attack"):  # 시작 전투: 낚아채기와 스킬만 (본모습은 2일 밤에 처음 · 자동 · 태도 · 표적 없음)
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
		battle.set_focus(enemy_at(mouse_stage))
		return
	if event.is_action_pressed("battle_item"):  # 아이템: 쓸 수 있는 첫 아이템
		get_viewport().set_input_as_handled()
		for item in battle.items:
			if battle.item_block_reason(item) == "":
				_press_item(item)
				break
		return
	if event.is_action_pressed("battle_attack"):  # Enter: 커서 아래의 적을 낚아챔
		get_viewport().set_input_as_handled()
		_click_stage(mouse_stage)


func _on_stage_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		mouse_on = true
		mouse_stage = stage_view.to_stage((event as InputEventMouse).position)
		if not over:
			battle.set_eye(mouse_stage)
	elif event is InputEventMouseButton and not event.is_pressed() and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT and _gripping:  # 등: 떼면 멈춤
		_gripping = false
		(battle.gimmick as GimmickLantern).grip(false)
		stage_view.accept_event()
	elif event is InputEventMouseButton and not event.is_pressed() and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT and is_pulling():  # 실 끌기: 놓으면 끝
		battle.let_string()
		stage_view.accept_event()
	elif event is InputEventMouseButton and not event.is_pressed() and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT and line_on:  # 한 획: 놓으면 그음
		mouse_stage = stage_view.to_stage((event as InputEventMouse).position)
		line_on = false
		if throw_unit != null:
			_let_fly()
		elif aim != null and not over and not paused:
			if not guide_line().is_empty() and (battle.stroke_preview(line_from, mouse_stage).hits as Array).size() < 2:
				_say("금색 선을 따라 그어 보세요")  # 처음 배울 때는 헛긋지 않게 (C-267)
			elif line_from.distance_to(mouse_stage) >= 10.0 and battle.use_skill(aim, null, line_from, mouse_stage):
				aim = null
			else:
				_say("%s: %s" % [aim.display_name, "더 길게 그으세요" if battle.skill_target_kind(aim) == "wall" and battle.skill_block_reason(aim) == "" else "끌어서 선을 그으세요"])
		stage_view.accept_event()
	elif event is InputEventMouseButton and event.is_pressed():
		mouse_on = true
		mouse_stage = stage_view.to_stage((event as InputEventMouse).position)
		if (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT and aim != null and battle.skill_target_kind(aim) in ["line", "wall"] and not over and not paused:
			line_on = true  # 한 획: 누른 자리에서 끌기 시작
			line_from = mouse_stage
			stage_view.accept_event()
		elif (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT and aim != null and battle.skill_target_kind(aim) == "throw" and not over and not paused:
			throw_unit = enemy_at(mouse_stage)  # 내던지기: 적을 누른 자리에서 당기기 시작
			line_on = throw_unit != null
			line_from = mouse_stage
			if throw_unit == null:
				_say("던질 적을 누르고 뒤로 당기세요")
			stage_view.accept_event()
		elif (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT and aim != null and battle.skill_target_kind(aim) == "drag" and not over and not paused:
			_grab_string(enemy_at(mouse_stage))
			stage_view.accept_event()
		elif (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT and _on_lantern(mouse_stage):
			_gripping = (battle.gimmick as GimmickLantern).grip(true)
			stage_view.accept_event()
		elif (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
			_click_stage(mouse_stage)
			stage_view.accept_event()
		elif (event as InputEventMouseButton).button_index == MOUSE_BUTTON_RIGHT and is_aiming():
			cancel_aim()
			stage_view.accept_event()
		elif (event as InputEventMouseButton).button_index == MOUSE_BUTTON_RIGHT and not over and not paused and opening == null:  # 표적: 적 오른쪽 클릭 (다시 누르면 끔)
			battle.set_focus(enemy_at(mouse_stage))
			stage_view.accept_event()


## 누를 수 있는 등 위인가 (등 훔치기). 적과 겹치면 등이 먼저
func _on_lantern(p: Vector2) -> bool:
	var lantern: GimmickLantern = battle.gimmick as GimmickLantern
	if lantern == null or not lantern.can_grip() or aim != null or _aim_item != null or over or paused:
		return false
	var up: float = 24.0 if lantern.state == GimmickLantern.State.HOME else 9.0
	return stage_view.to_view(p).distance_to(stage_view.foot_at(lantern.pos) - Vector2(0, up * stage_view.dot())) < 20.0 * stage_view.dot()


## 내던지기: 당긴 만큼 옮긴 자리 (적의 발밑 기준. 몸 어디를 눌렀든 당긴 거리만 봄)
func throw_spot() -> Vector2:
	return throw_unit.pos + mouse_stage - line_from


func _let_fly() -> void:
	var unit: DarkUnit = throw_unit
	var spot: Vector2 = throw_spot()
	throw_unit = null
	if aim == null or over or paused:
		return
	if battle.throw_path(unit, spot) == Vector2.ZERO:
		_say("내던지기: 뒤로 더 당겼다 놓으세요")
	elif battle.use_skill(aim, unit, spot):
		aim = null
	else:
		_say(battle.skill_block_reason(aim, unit))


## 실 끌기: 누른 적을 실에 걸고, 놓을 때까지 커서를 따라오게 함
func _grab_string(unit: DarkUnit) -> void:
	if unit == null:
		_say("끌고 갈 적을 누른 채 움직이세요")
	elif battle.use_skill(aim, unit, unit.pos):
		aim = null
		battle.string_hand = true
		_string_from = unit.pos - mouse_stage
	else:
		_say(battle.skill_block_reason(aim, unit))


func is_pulling() -> bool:
	return battle != null and battle.string_unit != null and battle.string_hand


## 사냥 순서: 하나씩 찍음. 다 찍었거나 더 찍을 적이 없으면 바로 시작
func _pick_order(unit: DarkUnit) -> void:
	if unit == null:
		return
	if order_picks.has(unit):
		_say("이미 찍은 적이에요")
		return
	order_picks.append(unit)
	var foes: int = battle.stage_units.filter(func(u: DarkUnit) -> bool: return u.team == BattleUnit.Team.ENEMY and u.on_stage()).size()
	if order_picks.size() >= mini(battle.dark.order_mults.size(), foes):
		_begin_order()


func _begin_order() -> void:
	battle.order_picks = order_picks.duplicate()
	if battle.use_skill(aim, order_picks[0]):
		aim = null
	else:
		_say(battle.skill_block_reason(aim, order_picks[0]))
	order_picks.clear()


## 무대를 찍음: 조준 중이면 그 스킬을 찍은 적에게, 아니면 낚아채기
func _click_stage(p: Vector2) -> void:
	if over or paused:
		return
	if _form_wait and not auto:  # 첫 본모습을 기다림 (C-306): 어디를 눌러도 드러남
		_use_true_form()
		return
	battle.set_eye(p)
	var target: DarkUnit = enemy_at(p)
	if target == null and aim == null and _aim_item == null and battle.gimmick != null and battle.gimmick.touch(p):  # 오도의 종을 직접 울림
		return
	if is_ally_aim():  # 물약 · 서약의 잔: 무대 위의 동료를 눌러도 됨
		var ally: DarkUnit = ally_at(p)
		if ally != null:
			_press_ally(ally)
		elif can_pick_lord() and stage_view.lord_at().distance_to(p) < battle.dark.snatch_click_radius:
			_press_lord()
		return
	if _aim_item != null:  # 아이템 조준: 적 또는 자리
		var ok: bool = battle.use_item(_aim_item, target, p) if battle.item_target_kind(_aim_item) == "spot" else (target != null and battle.use_item(_aim_item, target))
		if ok:
			_aim_item = null
		return
	if aim != null:
		match battle.skill_target_kind(aim):
			"order":
				_pick_order(target)
			"spot":  # 자리를 찍는 스킬 (밤안개 · 달 가리기)
				if battle.use_skill(aim, null, p):
					aim = null
			"light":  # 든 횃불 (적) · 꽂힌 횃불 (자리)
				if battle.use_skill(aim, target, p):
					aim = null
				else:
					_say(battle.skill_block_reason(aim, target, p))
			_:
				if target != null and battle.use_skill(aim, target):
					aim = null
				elif target != null:
					_say(battle.skill_block_reason(aim, target))
		return
	if target == null:
		return
	if not battle.snatch(target):
		_say(battle.snatch_block_reason(target))


## 스킬 칸 (1 ~ 4): 대상이 없는 스킬은 바로, 대상을 찍는 스킬은 조준 (그동안 시간 30%)
func _press_skill(i: int) -> void:
	if not _skills_box.visible:  # 서장 전투 1 · 2: 아직 안 배움
		return
	if over or paused or i >= battle.lord_skills.size() or not skill_buttons[i].visible:
		return
	var skill: SkillData = battle.lord_skills[i]
	if aim == skill:
		if not order_picks.is_empty():  # 사냥 순서: 셋을 다 안 찍고 시작
			_begin_order()
			return
		if is_ally_aim():  # 서약의 잔: 한 번 더 누르면 알아서 (HP가 가장 많은 동료)
			battle.use_skill(skill)
		cancel_aim()
		return
	var block: String = battle.skill_block_reason(skill)
	if block != "":
		UiSounds.cue("denied")
		_say("%s: %s" % [skill.display_name, block])
		return
	_aim_item = null
	if battle.needs_target(skill) or (battle.skill_target_kind(skill) == "ally" and battle.stage_units.filter(func(u: DarkUnit) -> bool: return u.is_ally() and u.on_stage()).size() > 1):
		aim = skill
	else:
		aim = null
		battle.use_skill(skill)


## 조준 중인가 · 그중 동료를 고르는 중인가 (물약 · 서약의 잔)
func is_aiming() -> bool:
	return aim != null or _aim_item != null or is_pulling()


func is_ally_aim() -> bool:
	return (_aim_item != null and battle.item_target_kind(_aim_item) == "ally") or (aim != null and battle.skill_target_kind(aim) == "ally")


## 지금 이 동료를 고를 수 있는가 (금색 테). 되살림 향은 쓰러진 동료만
func can_pick(unit: DarkUnit) -> bool:
	if over or not unit.is_ally() or not is_ally_aim():
		return false
	if _aim_item != null:
		return _item_fits(unit, _aim_item)
	return battle.skill_block_reason(aim, unit) == ""


func _item_fits(unit: DarkUnit, item: ItemData) -> bool:
	return unit.is_ally() and (unit.hp <= 0 and not unit.subdued if DarkBattleLogic.item_effect(item) == "revive" else unit.on_stage())


## 회복 아이템을 고르는 중이고 영주에게도 쓸 수 있나 (금색 테, C-263)
func can_pick_lord() -> bool:
	return not over and _aim_item != null and battle.item_fits_lord(_aim_item)


## 영주 판 (또는 드러난 영주)을 누름: 회복약 · 도시락을 고르는 중이면 영주에게 씀 (C-263)
func _press_lord() -> void:
	if over or paused or _aim_item == null or battle.item_target_kind(_aim_item) != "ally":
		return
	if battle.use_item_on_lord(_aim_item):
		_aim_item = null
	else:
		_say("%s: %s" % [_aim_item.display_name, "영주 HP가 가득 찼어요" if battle.get_lord() != null and battle.get_lord().hp > 0 and DarkBattleLogic.item_effect(_aim_item).begins_with("heal_hp") else "영주에게는 못 써요"])


func _lord_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.is_pressed() and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		_press_lord()


## 동료 카드 (또는 무대 위의 동료)를 누름: 물약 · 서약의 잔을 고르는 중이면 그 동료에게 씀. 평소에는 이름 부르기 (C-223): 재주를 바로, 전투마다 한 번
## 동료 카드를 누르기 시작한 때 (꾹 누르면 고리가 차고, 다 차면 5성의 약속)
const VOW_HOLD_MS: int = 450
var _card_down: int = 0
var _card_unit: DarkUnit = null
var _vow_fired: bool = false


func _hold_card(unit: DarkUnit) -> void:
	_card_down = Time.get_ticks_msec()
	_card_unit = unit
	_vow_fired = false


## 이 카드를 꾹 누른 정도 (0 ~ 1). 약속을 쓸 수 있는 ★5만
func _vow_hold(unit: DarkUnit) -> float:
	if _card_down <= 0 or _card_unit != unit or over or paused or is_aiming() or is_ally_aim() or not (ally_cards[unit] as Button).button_pressed or battle.vow_block(unit) != "":
		return 0.0
	return clampf(float(Time.get_ticks_msec() - _card_down) / VOW_HOLD_MS, 0.0, 1.0)


func _tick_vow_hold() -> void:
	if _card_unit != null and _vow_hold(_card_unit) >= 1.0:
		_card_down = 0
		_vow_fired = true
		_say(battle.use_vow(_card_unit))


## ★4 · ★5의 상태를 카드에: 이어 쓰기 · 약속의 남은 초, 꾹 누르는 고리, 이어진 스킬 칸까지의 빛줄기
func _paint_star(ci: Button, unit: DarkUnit, w: float) -> void:
	if unit.data.star < 4 or unit.hp <= 0 or over:
		return
	if battle.link_of(unit) > 0.0:
		for i in battle.lord_skills.size():
			if battle.skill_block_reason(battle.lord_skills[i]) == "":
				var slot: Button = skill_buttons[i]
				DarkHud.thread(ci, Vector2(w / 2.0, -2.0) * DarkHud.U, slot.global_position - ci.global_position + Vector2(25.5, -16.0) * DarkHud.U)
		DarkHud.mate_tag(ci, w, "이어 쓰기 %d" % ceili(battle.link_of(unit)), battle.link_of(unit) / battle.dark.link_seconds, DarkHud.READY)
	elif battle.vow_left(unit) > 0.0:
		DarkHud.mate_tag(ci, w, "약속 %d" % ceili(battle.vow_left(unit)), battle.vow_left(unit) / battle.dark.vow_seconds, DarkHud.GOLD)
	elif battle.vow_block(unit) == "" and _vow_hold(unit) <= 0.0:
		DarkHud.mate_tag(ci, w, "꾹 · 약속", 0.0, Color(DarkHud.GOLD, 0.7))
	DarkHud.hold_ring(ci, w, _vow_hold(unit))


func _press_ally(unit: DarkUnit) -> void:
	_card_down = 0
	if _vow_fired:  # 꾹 눌러 약속을 쓴 손을 뗌: 이름까지 부르지 않음
		_vow_fired = false
		return
	if over:
		return
	if not is_ally_aim():
		if battle.calls_open():
			_say("멈춘 동안은 부를 수 없어요" if paused else battle.call_ally(unit))
		return
	if paused:
		return
	if _aim_item != null:
		if battle.use_item(_aim_item, unit):
			_aim_item = null
		else:
			_say("%s: %s에게는 못 써요" % [_aim_item.display_name, unit.get_display_name()])
	elif battle.use_skill(aim, unit):
		aim = null
	else:
		_say(battle.skill_block_reason(aim, unit))


func cancel_aim() -> void:
	aim = null
	line_on = false
	throw_unit = null
	order_picks.clear()
	if is_pulling():
		battle.let_string()
	_aim_item = null


## 밤 지도에서 들어온 전투인가 (런의 전투). 아니면 테스트 전투 메뉴
func in_night() -> bool:
	return GameStore.now.run != null and GameStore.now.night_map != null and encounter == GameStore.now.field_encounter


## 위쪽 조작 단추. look() → [이름, 키, 켜짐, 흐림]
func _order_button(node_name: String, on_press: Callable, look: Callable) -> Button:
	var button := DarkHud.ArtButton.new(func(ci: Button) -> void: DarkHud.order.callv([ci] + look.call()))
	button.name = node_name
	button.set_meta("look", look)
	button.custom_minimum_size = Vector2(16, 16) * DarkHud.U
	button.pressed.connect(on_press)
	_orders.add_child(button)
	return button


## [자동] (A): 영주 AI 「조심스러운 손」이 대신 손을 씀. 익숙해진 땅이 아니면 잠김 (테스트 전투는 늘 됨)
func _toggle_auto() -> void:
	if over:
		return
	if in_night() and not encounter.auto_ok:
		UiSounds.cue("denied")
		_say(encounter.auto_lock_text if encounter.auto_lock_text != "" else "아직 익숙하지 않은 땅 — [자동]을 못 씀")
		return
	auto = not auto
	if in_night():
		GameStore.now.battle_auto = auto


## AI 자동전투 (개발용 임시, 에디터에서만): 이 전투를 그 자리에서 끝까지 계산해 바로 결과 창.
## 영주의 손은 [자동] · 즉결과 같은 「조심스러운 손」 (DarkLordAi). [자동] 잠금 · 일시정지와 상관없이 끝냄. GameState.battle_auto는 안 건드림
func _ai_finish() -> void:
	if over:
		return
	cancel_aim()
	paused = false
	_pause_label.visible = false
	_intro_left = 0.0
	_first_wait = false
	_form_wait = false
	if lesson_label != null:
		lesson_label.text = _lesson_text
	quick = true
	battle.ai_policy = DarkTypes.Policy.CAREFUL
	battle.run_to_end(AI_FINISH_SECONDS)
	quick = false
	stage_view.fx.clear()
	_pending.clear()
	skill_fx.clear()  # 한 번에 계산한 전투의 숫자 · 글자가 몰려 뜨지 않게
	_hurt_flash = 0.0
	_accum = 0.0
	if battle.is_over():
		finish()
	else:
		_say("AI 자동전투: %d초 안에 안 끝났어요 — 이어서 직접 싸우세요" % roundi(AI_FINISH_SECONDS))
	_refresh()


func _use_true_form() -> void:
	if over or paused:
		return
	if not battle.use_true_form():
		UiSounds.cue("denied")
		_say("본모습: " + battle.true_form_block_reason())


## 태도 (F1 들어가라 · F2 기다려라). 「기다려라」는 길드 2레벨부터
func _set_hold(on: bool) -> void:
	if not battle.set_hold(on):
		_say("「기다려라」는 길드 2레벨부터")


## 아이템 버튼 (· Q): 대상이 없으면 바로, 적 · 자리 · 동료는 고르기. 동료는 고를 사람이 하나면 바로, 고르는 중에 또 누르면 알아서 (가장 다친 동료)
func _press_item(item: ItemData) -> void:
	if over or paused:
		return
	var block: String = battle.item_block_reason(item)
	if block != "":
		UiSounds.cue("denied")
		_say("%s: %s" % [item.display_name, block])
		return
	if battle.item_target_kind(item) in ["enemy", "spot"]:
		aim = null
		_aim_item = null if _aim_item == item else item
	elif _aim_item != item and battle.item_target_kind(item) == "ally" and not item.self_only and not item.lord_only \
			and battle.stage_units.filter(_item_fits.bind(item)).size() + (1 if battle.item_fits_lord(item) else 0) > 1:
		aim = null
		_aim_item = item
	else:
		_aim_item = null
		if not battle.use_item(item):
			var full: bool = battle.get_lord() != null and battle.get_lord().hp_ratio() >= 1.0 and DarkBattleLogic.item_effect(item).begins_with("heal_hp")
			_say("%s: %s" % [item.display_name, "영주 HP가 가득 찼어요" if full else "쓸 대상이 없어요"])


## 전투가 끝난 뒤 런 · 밤 지도에 남김 (전투 화면 · 즉결이 같이 씀): 결과가 무엇이든 정산 (새 전투는 져도 게임 오버가 아님) → 결과 창 줄
static func settle_lines(logic: DarkBattleLogic, encounter: EncounterData, run: RunState, night: NightMapLogic) -> PackedStringArray:
	var lines: PackedStringArray = []
	if logic.get_reward_exp() > 0:
		lines.append("경험치 %d · 전투 %s" % [logic.get_reward_exp(), logic.time_text()])
	if logic.is_clean():
		lines.append("뒤탈 없는 사냥" + (" — 피 +%d%%" % roundi(logic.dark.clean_blood_bonus * 100) if logic.get_blood_to_storage() > 0 else ""))
	var subdued: Array = logic.get_subdued_enemies().map(func(u: BattleUnit) -> String: return u.get_display_name())
	if not subdued.is_empty():
		lines.append("제압: %s (포로로 성 지하 감옥에, 전리품 없음)" % ", ".join(PackedStringArray(subdued)))
	if logic.get_suspicion() > 0:
		lines.append("본 사람이 달아났다 — 내일 의심 +%d" % logic.get_suspicion())
	lines.append_array(run.battle_done_lines(logic, encounter))
	for u: BattleUnit in logic.get_injured_companions():
		lines.append(run.injury_line(u.data.id, u.get_display_name()))
	if run.first_card_new != "":  # 서장에서 얻은 스킬 (C-263): 조용히 들어오지 않게 결과 창에서 알림
		var gift: SkillData = RunState.load_card(run.first_card_new)
		run.first_card_new = ""
		if gift != null:
			lines.append("새 스킬 「%s」 — %s" % [gift.display_name, gift.description])
	var lord: BattleUnit = logic.get_lord()
	if lord != null:
		lines.append("영주 HP %d/%d · 지닌 피 %d" % [lord.hp, lord.data.max_hp, logic.carried_blood])
	match logic.get_result():
		BattleOutcome.Result.RETREAT:
			lines.append("새벽빛에 밀려 물러났다 (밤 시간 +%d분). 그 무리는 제자리에 있다." % (night.rules.minutes_battle + logic.extra_minutes))
		BattleOutcome.Result.DEFEAT:
			if encounter.dark_kind == "rescue":
				lines.append("성으로 물러난다 — 얻은 것은 그대로, 이 밤은 여기까지")
			else:
				lines.append("쫓겨 성으로 돌아간다 — 이 밤 전리품 절반 · 내일 의심 +%d · 지닌 피를 잃음 (게임 오버 아님)" % logic.dark.rout_suspicion)
	var alone: bool = night.recruited.get_connections().is_empty()  # 전투 화면에서는 밤 지도가 없어 구한 사람 · 사연 승리가 런에 안 닿던 것 (C-259)
	if alone:
		night.recruited.connect(run.rescue_log.on_rescued)
	var before: int = run.rescue_log.rescued_tonight.size()
	RunState.settle_night_battle(logic, night)
	if logic.get_result() == BattleOutcome.Result.VICTORY and encounter.dark_kind == "strong":  # 강적의 심장: 쓰러뜨린 자리에서 아는 스킬 하나의 모양이 바뀜 (고르기는 BloodScene, 못 고르면 새벽에)
		run.blood_from = night.site
		run.training.offer_heart(night.site)
	for id: String in run.rescue_log.rescued_tonight.slice(before):  # 구한 사람은 이 밤부터 함께 (C-269)
		var data: UnitData = run.unit_view(id)
		lines.append("%s 합류했다 (HP %d/%d) · 오늘 밤 남은 전투부터 함께 싸운다" % [BattleTypes.josa(data.display_name, "이", "가"), run.carried_hp(data), data.max_hp])
	if alone:
		night.recruited.disconnect(run.rescue_log.on_rescued)
	return lines


## 일시정지 메뉴 (C-207): 전투는 도중에 저장 안 함
func _open_menu() -> void:
	var run: RunState = GameStore.now.run
	PauseMenu.open("battle", "붉은달 성의 밤" if opening != null else ("제 %d일차 · 전투 중" % run.current_day() if run != null else "테스트 전투"), {
		"save_block": "이어하기를 누르면 이 밤의 처음부터 다시 시작해요" if opening != null and run != null else "전투 중에는 저장할 수 없어요. 전투가 끝나면 저절로 저장돼요" if run != null else "테스트 전투는 저장되지 않아요"})


## 5인 테스트 전투인가 (DarkTestPlan의 단계 · 스위치를 씀)
func _is_test_plan() -> bool:
	return encounter.lord_stands and GameStore.now.run == null


## 셋팅 화면을 위에 덮음 (그동안 멈춤). 시작을 누르면 처음부터, 닫으면 이어서
func _open_setup() -> void:
	if _setup != null:
		return
	var was_paused: bool = paused
	paused = true
	_setup = DarkTestSetup.new()
	_setup.name = "TestSetup"
	_setup.closed.connect(func() -> void:
		_setup.queue_free()
		_setup = null
		paused = was_paused)
	add_child(_setup)


func _toggle_pause() -> void:
	if over:
		return
	paused = not paused
	_pause_label.visible = paused


## 잠깐 띄우는 알림 (못 쓰는 이유)
func _say(text: String) -> void:
	if text == "":
		return
	_toast.text = text
	_toast.set_meta("until", Time.get_ticks_msec() + 1800)


## 이 무대 자리의 적: 보이는 몸 (발 ~ 머리)이 커서에 가장 가까운 적. 발밑만 재면 앞에 선 적의 가슴을 눌러도 뒤에 선 적이 잡힘. 없으면 null
func enemy_at(p: Vector2) -> DarkUnit:
	if _gripping or _on_lantern(p):  # 등 훔치기: 등 위에서는 뒤의 적을 겨누지 않음
		return null
	var best: DarkUnit = null
	var best_d: float = battle.dark.snatch_click_radius
	for unit in battle.stage_units:
		if unit.team == BattleUnit.Team.ENEMY and unit.on_stage():
			var d: float = stage_view.body_distance(unit, p) if opening == null else stage_view.seat(unit).distance_to(p)  # 비켜 그린 자리 기준 (C-229). 시작 전투는 발밑 그대로
			if d < best_d:
				best_d = d
				best = unit
	return best if best != null or opening != null else stage_view.body_at(p)  # 발밑이 아니어도 보이는 몸이면 그 적 (C-229)


## 이 무대 자리의 동료 (고르는 중일 때만 씀: 쓰러진 동료도). 없으면 null
func ally_at(p: Vector2) -> DarkUnit:
	var best: DarkUnit = null
	for unit in battle.stage_units:
		if can_pick(unit) and stage_view.seat(unit).distance_to(p) < battle.dark.snatch_click_radius and (best == null or stage_view.seat(unit).distance_to(p) < stage_view.seat(best).distance_to(p)):
			best = unit
	return best


## 영주 표시를 그릴 자리 (보이기만): 낚아챈 자리 = 그 적의 자리라 겹쳐 가려지므로, 적과 겹치면 왼쪽으로 비켜 그림
func lord_mark() -> Vector2:
	var at: Vector2 = battle.lord_place()
	for unit in battle.stage_units:
		if unit.on_stage() and unit.pos.distance_to(at) < 24.0:
			return Vector2(maxf(minf(at.x, unit.pos.x) - 34.0, 16.0), at.y)
	return at


## 무대 좌표 → 화면 (전체) 좌표. 클릭 테스트가 씀
func stage_to_screen(p: Vector2) -> Vector2:
	return stage_view.global_position + stage_view.to_view(p)


# ── 보여주기 ──────────────────────────────────────────

func _refresh() -> void:
	var left: float = battle.dawn_seconds_left()
	dawn_label.text = "새벽까지 %d초" % ceili(left) if left >= 0.0 else "새벽빛 없음"
	dawn_label.add_theme_color_override("font_color", Color("ffb060") if left >= 0.0 and left < 20.0 else DarkHud.INK)
	_notice.text = "달아난 목격자 %d · 의심 +%d" % [battle.witness_escaped, battle.get_suspicion()] if battle.witness_escaped > 0 else "달아난 목격자 0"
	_notice.add_theme_color_override("font_color", DarkHud.RED if battle.witness_escaped > 0 else DarkHud.SUB)
	_toast.visible = _toast.has_meta("until") and Time.get_ticks_msec() < int(_toast.get_meta("until"))
	# 위쪽 단추
	auto_button.text = "[자동] 켜짐 (A)" if auto else ("[자동] 잠김" if in_night() and not encounter.auto_ok else "[자동] 꺼짐 (A)")
	auto_button.tooltip_text = "켜면 영주의 손을 「조심스러운 손」이 대신 써요 (불빛 안은 안 건드림)" + ("\n" + encounter.auto_lock_text if in_night() and not encounter.auto_ok else "")
	hold_button.text = "태도: 기다려라 (F1 들어가라)" if battle.hold else "태도: 들어가라 (F2 기다려라)"
	hold_button.tooltip_text = "누르면 바뀜 · 들어가라 (F1): 적에게 붙음 · 기다려라 (F2): 어둠에서 기다림" + ("" if battle.hold_open else "\n(「기다려라」는 길드 2레벨부터)")
	if _lesson_no == 0 and opening == null:  # 제압할 수 있는 적이 있는 전투에서만 (C-223)
		subdue_button.visible = _has_subduable()
	subdue_button.text = "제압: 켬" if battle.subdue_mode else "제압: 끔"
	subdue_button.tooltip_text = "켠 채 사람 적을 낚아채 쓰러뜨리면 포로로 (지닌 피 · 전리품 없음)"
	for button: Button in _orders.get_children() + _tools.get_children():
		var look: Array = (button.get_meta("look") as Callable).call()
		button.custom_minimum_size.x = DarkHud.order_width(look[0], look[1]) * DarkHud.U
	# 영주
	form_button.text = "본모습 %.1f초" % battle.true_form_left if battle.true_form_left > 0.0 else "갈증 %d%% [6]" % floori(battle.thirst_ratio() * 100)
	form_button.tooltip_text = "갈증 게이지 (밤 동안 이어짐): 스킬에 쓴 지닌 피 + 낚아채기로 얻은 지닌 피만큼 참. 가득이면 6번 키로 %s초 본모습 — 불빛을 무시하고 낚아챔 (안 드러남 · 재사용 %s초). 본 사람 적은 그대로 목격자, 끝나면 이 전투 동안 스킬 지닌 피 값 +%d" % [BattleOutcome.sec(battle.dark.true_form_seconds), BattleOutcome.sec(battle.dark.true_form_snatch_cd), battle.dark.true_form_cost_up]
	if battle.thirst_bonus() > 0.0:
		form_button.tooltip_text += "\n지금 갈증 보너스 +%d%%" % roundi(battle.thirst_bonus() * 100)
	_blood_label.text = str(battle.carried_blood)
	var lord: BattleUnit = battle.get_lord()
	if lord != null:
		_lord_label.text = "%d / %d" % [lord.hp, lord.data.max_hp]
		_lord_label.add_theme_color_override("font_color", DarkHud.RED if battle.lord_exposed > 0.0 or lord.hp_ratio() < 0.35 else DarkHud.SUB)
	var danger: float = maxf(clampf(_hurt_flash / 0.45, 0.0, 1.0), 0.6 if battle.lord_exposed > 0.0 else 0.0)  # 맞은 순간 짙게 · 드러나 있는 동안 옅게
	(_hurt_rect.material as ShaderMaterial).set_shader_parameter("strength", danger)
	(_hurt_rect.material as ShaderMaterial).set_shader_parameter("view_size", _hurt_rect.size)
	for button: Button in item_box.get_children():
		var item: ItemData = button.get_meta("item")
		var block: String = battle.item_block_reason(item)
		button.text = "%s ×%d%s" % [item.display_name, int(battle.item_counts.get(item, 0)), " (조준)" if _aim_item == item else ""]
		button.tooltip_text = item.display_name + "\n" + item.description + ("\n(%s)" % block if block != "" else "")
	# 스킬 칸 (첫 구출은 서약 뒤에 처음 나타남, C-320)
	if rescue != null:
		_skills_box.visible = _dead_slots() or not battle.lord_skills.is_empty()
	for i in battle.lord_skills.size():
		var skill: SkillData = battle.lord_skills[i]
		var button: Button = skill_buttons[i]
		var cd: float = float(battle.skill_cd.get(skill.id, 0.0))
		var block: String = battle.skill_block_reason(skill)
		var state: String = "조준 중 (Esc 취소)" if aim == skill else ("%.1f초" % cd if cd > 0.0 else "피 %d · %s초" % [battle.skill_cost(skill), BattleOutcome.sec(skill.cooldown_sec)])
		button.text = "%d  %s\n%s" % [i + 1, skill.display_name, state]
		button.tooltip_text = "%s (피 %d · 재사용 %s초)\n%s%s" % [skill.display_name, battle.skill_cost(skill), BattleOutcome.sec(skill.cooldown_sec), skill.description, "\n(%s)" % block if block != "" and not over else ""]
		button.position.y = -SKILL_LIFT * DarkHud.U if aim == skill else 0.0
	# 동료 카드에 올렸을 때의 설명
	_ally_tip.visible = hover_ally != null and not over
	if _ally_tip.visible:
		_ally_tip.text = _ally_tip_text(hover_ally)
		_ally_tip.reset_size()
		_ally_tip.position = Vector2(-8, -88) * DarkHud.U - _ally_tip.size  # 카드 바로 위, 오른쪽 끝 맞춤
	# 안내 줄: 조준 중엔 금색 띠, 평소엔 흐린 한 줄. 적을 가리키는 동안은 숨김 (C-311, 불빛 안의 적은 머리 위 붉은 상자가 알림)
	_hint.text = _hint_text()
	_hint.visible = _hint.text != "" and (is_aiming() or _menace_on() or (gimmick_view == null and enemy_at(mouse_stage) == null) or (gimmick_view == null and not mouse_on))
	if opening != null or rescue != null:  # 나머지는 _stack_lines가 쌓음
		_hint.position.y = (72.0 if rescue == null and lesson_label != null and lesson_label.visible else 46.0) * DarkHud.U
	_hint.add_theme_stylebox_override("normal", _aim_box if is_aiming() else (_menace_box if _menace_on() else _plain_box))
	_hint.add_theme_color_override("font_color", GOLD if is_aiming() else (DarkHud.INK if _menace_on() else Color(DarkHud.SUB, 0.75)))
	_stack_lines()
	stage_view.refresh()
	for node: Control in _painted:
		node.queue_redraw()


## 이 전투에 제압할 수 있는 적이 나오나 (방어전은 다음 웨이브까지)
func _has_subduable() -> bool:
	return battle.stage_units.any(func(u: DarkUnit) -> bool: return battle.can_subdue(u)) \
			or battle.later_waves.any(func(wave: Array) -> bool: return wave.any(func(d: UnitData) -> bool: return d.humanoid and not d.is_boss))


## 위쪽 안내 줄들이 보스 HP 막대를 비켜 내려감
func _boss_room() -> float:
	var by: float = boss_show.room() if boss_show != null else 0.0
	if gimmick_view != null:
		gimmick_view.drop = by
	return by


## 위쪽 가운데의 글 (배우는 글 · 조준 안내 · 장치 안내 · 해설이나 큰 알림 · 재주 소개 · 일시정지)을 새벽 막대와 보스 막대 아래로 한 줄씩 쌓음: 몇이 떠도 안 겹침.
## 첫 줄은 비어 있어도 자리를 남겨 큰 알림이 들썩이지 않음. 시작 전투 · 구출 전투는 제 자리 그대로
const LINES_TOP: float = 69.0
const LINE_TALL: float = 32.0
## 쌓인 글의 아래 끝 (픽셀): 머리 위 말과 숫자는 이 아래에
var lines_end: float = LINES_TOP


func _stack_lines() -> void:
	if opening != null or rescue != null:
		return
	var top: float = LINES_TOP + _boss_room()
	var y: float = top
	var first: Array[Label] = [lesson_label, _hint]
	var then: Array[Label] = [_banner_label, _talent_label, _pause_label]
	if gimmick_view != null:
		first.append(gimmick_view.hint_line())
		then.push_front(gimmick_view.told_line())
	lines_end = top
	for label in first:
		y = _stack_one(label, y)
	y = maxf(y, top + LINE_TALL)
	for label in then:
		y = _stack_one(label, y)


func _stack_one(label: Label, y: float) -> float:
	if label == null or not label.visible:
		return y
	label.global_position = Vector2(label.global_position.x, y)
	lines_end = y + label.size.y
	return lines_end + 4.0


## 부를 만한 동료의 카드를 서서히 반짝이게 (C-223). 다른 것을 고르는 중 · [자동] · 끝난 뒤에는 끔
func _advance_hint(delta: float) -> void:
	_hint_ally = null if over or auto or is_aiming() or is_ally_aim() else battle.call_hint()
	_hint_clock = fmod(_hint_clock + delta, HINT_PULSE_SECONDS)
	for unit: DarkUnit in ally_cards:
		_hint_glow[unit] = move_toward(float(_hint_glow.get(unit, 0.0)), 1.0 if unit == _hint_ally else 0.0, delta / HINT_FADE_SECONDS)


## 2막: 무대 아래를 안 가리게 두 줄만 (재주가 하는 일 · 누르면 되는 일)
func _ally_tip_short(unit: DarkUnit) -> String:
	if unit.hp <= 0:
		return "%s · 쓰러졌어요" % unit.get_display_name()
	var wait: String = "" if unit.talent_cd <= 0.0 else " (%d초 뒤)" % ceili(unit.talent_cd)
	var first: String = "%s · %s%s" % [unit.get_display_name(), DarkHud.TALENT_HELP.get(unit.talent, ""), wait] if unit.talent != "" else unit.get_display_name()
	if is_ally_aim():
		return first + "\n" + ("클릭: %s" % (_aim_item.display_name if _aim_item != null else aim.display_name) if can_pick(unit) else "이 동료에게는 지금 못 써요")
	if not battle.calls_open() or unit.talent == "":
		return first
	var block: String = battle.call_block_reason(unit)
	var second: String = "클릭: 이름 부르기" if block == "" else block
	if unit.data.star >= 4 and battle.vow_block(unit) == "":
		var vow: Dictionary = (Act2Plan.STARS.five as Dictionary).get(ally_named(unit), {})
		second += " · 꾹: 약속 「%s」" % String(vow.get("name", ""))
	return first + "\n" + second


## 동료 카드 설명: 이름 · 재주 (무엇을 하는지 · 남은 대기) · HP
func _ally_tip_text(unit: DarkUnit) -> String:
	if GameStore.now != null and GameStore.now.run != null and GameStore.now.run.in_act2():
		return _ally_tip_short(unit)
	var lines: PackedStringArray = ["%s  HP %d / %d" % [unit.get_display_name(), maxi(unit.hp, 0), unit.data.max_hp]]
	if unit.talent != "":
		lines.append("%s ★%d — %s" % [DarkTypes.TALENT_NAMES.get(unit.talent, unit.talent), unit.talent_star, DarkHud.TALENT_HELP.get(unit.talent, "")])
	for item_id: String in ExclusiveData.ALL:  # 전용 아이템 (C-264)
		if unit.data.gear_options.has(item_id):
			lines.append("%s — %s" % [ExclusiveData.of(item_id).display_name, ExclusiveData.of(item_id).effect])
	if unit.hp <= 0:
		lines.append("쓰러졌어요. 싸움이 끝나면 영지에서 치료해요")
	elif unit.talent != "":
		lines.append("재주는 스스로 써요 · " + ("지금 쓸 수 있음" if unit.talent_cd <= 0.0 else "%d초 뒤" % ceili(unit.talent_cd)))
	if is_ally_aim():
		lines.append("클릭: %s에게 %s" % [unit.get_display_name(), (_aim_item.display_name if _aim_item != null else aim.display_name)] if can_pick(unit) else "이 동료에게는 지금 못 써요")
	elif battle.calls_open() and unit.talent != "" and unit.hp > 0:
		var each: String = "웨이브" if battle.defense_mode or battle.waved else "전투"
		var most: String = "한 번"
		if unit.data.star >= 4:
			lines.append("이름을 부르고 %d초 안에 스킬을 쓰면 이어서 움직여요" % roundi(battle.dark.link_seconds))
			if battle.vow_block(unit) == "":
				var vow: Dictionary = (Act2Plan.STARS.five as Dictionary).get(ally_named(unit), {})
				lines.append("꾹 누르기: 약속 「%s」 (밤에 한 번)" % String(vow.get("name", "")))
		if battle.gimmick != null and battle.gimmick.calls_each():
			each = "동료"
		elif unit.data.star >= 4:
			each = "%d초" % roundi(battle.dark.link_rest)
		elif battle.calls_left > 1:
			most = "여러 번 · 남은 부르기 %d번" % battle.calls_left
		var call_block: String = battle.call_block_reason(unit)
		lines.append("클릭: 이름 부르기 (%s마다 %s)" % [each, most] if call_block == "" else call_block)
		if unit == _hint_ally:
			lines.append("지금 부르면 좋아요: " + DarkTypes.CALL_HINT.get(unit.talent, ""))
	return "\n".join(lines)


## 위쪽 안내 한 줄: 조준 중이면 그 스킬 · 아이템 안내, 적에 올린 동안은 비움 (C-311)
func _hint_text() -> String:
	if over:
		return ""
	var target: DarkUnit = enemy_at(mouse_stage) if mouse_on else null
	if is_ally_aim():
		return "%s: 쓸 %s 클릭하세요 (한 번 더 누르면 %s · Esc 취소)" % [_aim_item.display_name if _aim_item != null else aim.display_name,
				"영주나 동료를" if can_pick_lord() else "동료를", ("가장 다친 사람" if can_pick_lord() else "가장 다친 동료") if _aim_item != null else "HP가 가장 많은 동료"]
	if _aim_item != null:
		return "%s: %s 클릭하세요 (Esc 취소)" % [_aim_item.display_name, "자리를" if battle.item_target_kind(_aim_item) == "spot" else "적을"]
	if is_pulling():
		return "실 끌기: %s초 남음 · 놓으면 끝 (끄는 동안 낚아채기는 못 해요)" % String.num(battle.string_unit.puppet, 1)
	if aim != null:
		if target != null and battle.skill_block_reason(aim, target) != "":
			return "%s: %s" % [aim.display_name, battle.skill_block_reason(aim, target)]
		match battle.skill_target_kind(aim):
			"line":
				if line_on:
					var view: Dictionary = battle.stroke_preview(line_from, mouse_stage)
					return "%s: 벨 적 %d명 · 볼 적 %d명 — 놓으면 그어요 (Esc 취소)" % [aim.display_name, (view.hits as Array).size(), (view.seen as Array).size()]
				return "%s: 끌어서 선을 그으세요 (길이 %d까지 · 어둠 속 적만 벰 · Esc 취소)" % [aim.display_name, roundi(battle.dark.stroke_length)]
			"wall":
				return "%s: 끌어서 선을 그으면 담이 서요 (길이 %d까지 · 적만 막음 · Esc 취소)" % [aim.display_name, roundi(battle.dark.wall_length)]
			"throw":
				return "%s: 적을 누른 채 뒤로 당겼다 놓으세요 (반대쪽으로 날아감 · 오른쪽 클릭이나 Esc 취소)" % aim.display_name
			"order":
				var seen: int = order_picks.filter(func(u: DarkUnit) -> bool: return battle.would_expose(u)).size()
				return "%s: %d번째로 벨 적을 클릭하세요 (%s%s)" % [aim.display_name, order_picks.size() + 1, "불빛 속 %d명 = 드러남 · " % seen if seen > 0 else "", "스킬 키를 한 번 더 누르면 바로 시작" if not order_picks.is_empty() else "다 찍으면 저절로 이어서 벰 · Esc 취소"]
			"drag":
				return "%s: 적을 누른 채 끌고 다니세요 (횃불을 든 적은 빛도 따라와요 · Esc 취소)" % aim.display_name
			"spot":
				return "%s: 자리를 클릭하세요 (Esc 취소)" % aim.display_name
			"light":
				return "%s: 횃불을 든 적이나 꽂힌 횃불을 클릭하세요 (Esc 취소)" % aim.display_name
		return "%s: 대상이 될 적을 클릭하세요 (조준 중엔 시간이 %d%%로 흘러요 · Esc 취소)" % [aim.display_name, roundi(battle.dark.aim_time_scale * 100)]
	if _menace_on():
		return _menace_text()
	if target != null:
		return ""
	if _lesson_no > 0 or opening != null or rescue != null:  # 서장: 안내 문장 한 줄만 (같은 말을 두 번 안 함)
		return ""
	if in_night() and GameStore.now.run.current_day() > HINT_NIGHTS:  # 익숙해진 뒤에는 안 보임 (C-223)
		return ""
	if battle.leashes and battle.fences:
		return "1번 목줄: 달아나는 적을 클릭하면 튕겨 돌아와요 · 2번 울타리: 끌어서 그으면 길을 막아요"
	if battle.orders and battle.strings:
		return "1 ~ 4번을 누르면 쓰는 법이 여기에 나와요 · 어둠 속의 적을 클릭하면 낚아채요"
	return "어둠 속의 적을 클릭하면 낚아채요 · 1 ~ 4 스킬 · Space 일시정지"


## 위쪽 칸에 사람이 가리면 그 칸만 비치게, 글은 바탕만 (뒤의 적이 보이고 클릭도 됨). 배우는 글을 읽는 동안 (멈춤)은 그대로
const VEIL_ALPHA: float = 0.28
const LINE_VEIL: float = 0.75
const VEIL_SPEED: float = 5.0


func _clear_view(delta: float) -> void:
	var bodies: Array[Rect2] = []
	for unit: DarkUnit in battle.stage_units:
		if unit.on_stage() and unit.entered:
			var top: Vector2 = stage_view.unit_top(unit)
			var foot: Vector2 = stage_view.unit_foot(unit)
			var half: float = maxf((foot.y - top.y) * 0.35, 20.0)
			bodies.append(Rect2(stage_view.global_position + Vector2(foot.x - half, top.y - 14.0), Vector2(half * 2.0, foot.y - top.y + 14.0)))
	var held: bool = over or paused or (rescue != null and rescue.waiting()) or (opening != null and opening.waiting())
	var spots: Array[Control] = [foe_line, dawn_bar, dawn_label, witness]
	var lines: Array[Control] = [_hint]
	if lesson_label != null:
		lines.append(lesson_label)
	if gimmick_view != null:
		lines.append_array(gimmick_view.lines())
	spots.append_array(lines)
	for spot: Control in spots:
		if spot.has_meta("gone"):
			continue
		var box: Rect2 = spot.get_global_rect()
		var hidden: bool = not held and spot.visible and bodies.any(func(b: Rect2) -> bool: return b.intersects(box))
		if lines.has(spot):  # 글은 늘 또렷하게, 바탕만 비침
			_thin_box(spot, hidden, delta)
			continue
		spot.modulate.a = move_toward(spot.modulate.a, VEIL_ALPHA if hidden else 1.0, VEIL_SPEED * delta)


func _thin_box(line: Control, hidden: bool, delta: float) -> void:
	var box: StyleBoxFlat = line.get_theme_stylebox("normal") as StyleBoxFlat
	if box == null:
		return
	if not box.has_meta("full"):
		box.set_meta("full", Vector2(box.bg_color.a, box.border_color.a))
		box.set_meta("veil", 1.0)
	var full: Vector2 = box.get_meta("full")
	var veil: float = move_toward(float(box.get_meta("veil")), LINE_VEIL if hidden else 1.0, VEIL_SPEED * delta)
	if is_equal_approx(veil, float(box.get_meta("veil"))):
		return
	box.set_meta("veil", veil)
	box.bg_color.a = full.x * veil
	box.border_color.a = full.y * veil


## 조준 안내가 떠 있거나 단계 띠가 지나가는 중 (장치 안내는 같은 자리라 그동안 숨음)
func is_guiding() -> bool:
	return _hint.visible or (boss_show != null and boss_show.is_turning())


## 누가 무엇을 노리고, 지금 무엇으로 답할 수 있나
func _menace_text() -> String:
	var menace: DarkMenace = battle.menace
	if not _menace_help:
		return "%s %s" % [BattleTypes.josa(menace.by.get_display_name(), "이", "가"), menace.deed()]
	var ways: PackedStringArray = []
	for i in battle.lord_skills.size():
		var skill: SkillData = battle.lord_skills[i]
		if menace.answered_by(skill.id) and battle.skill_block_reason(skill) == "":
			ways.append("%d %s" % [i + 1, skill.display_name])
	var bare: String = "쓰러뜨리지 못하면 빛 속 손은 1초만 늦춰요" if battle.would_expose(menace.by) else "지금 그 적을 낚아채면 끊겨요"
	if menace.kind == DarkMenace.Kind.DRAIN:
		bare = "빛 속에서만 손에 잡혀요"
	elif menace.kind == DarkMenace.Kind.HYMN:
		bare = "사제를 표적으로 찍거나 (오른쪽 클릭), 빛 속에서 쓰러뜨려요"
	return "%s %s · %s" % [BattleTypes.josa(menace.by.get_display_name(), "이", "가"), menace.deed(), " / ".join(ways) if not ways.is_empty() else bare]


## 불빛 속 낚아채기의 몫 (머리 위 상자의 윗줄): 쓰러지나 · 피
func lit_promise(target: DarkUnit) -> String:
	var after: int = target.hp + target.shield - battle.lit_snatch_damage(target)
	var gain: String = " · 피 +%d" % battle.dark.lit_kill_blood if battle.has_blood(target) else ""
	return "%s ×%s — %s" % ["손을 본 적! 빛 속" if target.wary else "빛 속", String.num(battle.lit_power(target), 1), "쓰러뜨림" + gain if after <= 0 else "못 쓰러뜨림 (HP %d 남음)" % after]


## 불빛 안의 적을 낚아채면 어떻게 되는지 (C-306): 그 적 머리 위 붉은 상자의 글. 어둠 속 적 · 시작 전투는 "" = 상자 없음 (C-311)
func lit_warning(target: DarkUnit) -> String:
	if opening != null or not battle.would_expose(target):
		return ""
	var seen: int = battle.witnesses_for(target).size()
	if seen == 0:
		return "불빛 안! 드러나서 적 %d명에게 맞아요" % battle.attackers_for(target).size()
	return "불빛 안! %s · 놓치면 의심 +%d" % ["%d명이 봐요" % seen if battle.revealed else "맞은 적이 달아나요", mini(seen * battle.dark.witness_suspicion, battle.dark.witness_suspicion_max)]



# ── 끝 ────────────────────────────────────────────────

func finish() -> void:
	if over:
		return
	over = true
	aim = null
	paused = false
	_pause_label.visible = false
	if opening != null:
		opening.finish()
		return
	if defense_view != null and not quick:
		defense_view.play_end(_show_result)
		return
	if boss_show != null:
		boss_show.play_end(_show_result)
		return
	_show_result()


## 새 이야기의 첫 본모습 전투였나 (이긴 뒤의 말, C-267)
var _fang_fight: bool = false
## 결과 창 안쪽 폭
const RESULT_WIDTH: float = 420.0


func _show_result() -> void:
	_result = PanelContainer.new()
	_result.name = "ResultPanel"
	_result.theme = NightMapArt.theme()  # 글꼴 하나로 (전투 HUD · 밤 지도와 같음)
	_result.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_result.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_result.grow_vertical = Control.GROW_DIRECTION_BOTH
	var shade := ColorRect.new()  # 뒤의 무대를 눌러 결과만 눈에 들어오게 (C-267)
	shade.color = Color(0.02, 0.01, 0.05, 0.74)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(shade)
	if lesson_label != null:
		lesson_label.visible = false
	_result.add_theme_stylebox_override("panel", MoonTheme.window(1.0, 4.0))
	add_child(_result)
	var margin := MarginContainer.new()
	for side: String in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 18)
	_result.add_child(margin)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	box.custom_minimum_size = Vector2(RESULT_WIDTH, 0)
	margin.add_child(box)
	box.add_child(NightReport.title_row(battle.result_title(), MoonTheme.SILVER_HI if battle.get_result() == BattleOutcome.Result.VICTORY else MoonTheme.BLOOD_HI))
	if GameStore.now.dungeon != null:
		_dungeon_result(box)
		return
	if GameStore.now.hunters_battle and GameStore.now.run != null:  # 성 앞 방어: 결과 → 새벽 (못 막으면 1막 끝 / 게임 오버 규칙은 런이)
		_defense_result(box)
		return
	if in_night():  # 밤 지도 전투: 정산 → 중단 저장 → 밤 지도로 (지든 밀려나든 같은 길, 2-9 · C-204)
		var known: Array = GameStore.now.run.rescue_log.rescued_tonight.duplicate()
		var settled: PackedStringArray = settle_lines(battle, encounter, GameStore.now.run, GameStore.now.night_map)
		GameStore.now.save_suspend()
		GameStore.now.field_encounter = null
		for id: String in GameStore.now.run.rescue_log.rescued_tonight:  # 구한 동료: 결과 창에서 가장 크게
			if not known.has(id):
				_join_card(box, id)
				settled = PackedStringArray(Array(settled).filter(func(l: String) -> bool: return not l.contains("합류했다")))
		var loot: Control = NightReport.battle_loot(battle)
		if loot != null:
			box.add_child(loot)
			UiSounds.cue("loot")
		settled.append_array(_talent_lines())
		box.add_child(NightReport.notes(settled, RESULT_WIDTH, 15))
		var said: PackedStringArray = _after_lines() if rescue == null else PackedStringArray([rescue.result_tip()])
		if not said.is_empty():
			var oath := Label.new()
			oath.name = "OathLines"
			oath.text = "\n".join(said)
			oath.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			oath.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			oath.custom_minimum_size = Vector2(RESULT_WIDTH, 0)
			oath.add_theme_font_size_override("font_size", 15)
			oath.add_theme_color_override("font_color", GOLD)
			box.add_child(oath)
		var back: Button = NightReport.main_button(("성으로 물러난다" if rescue != null else "성으로 쫓겨 돌아간다") if battle.is_routed() else "밤 지도로 돌아갑니다")
		back.name = "ResultOk"
		back.pressed.connect(func() -> void: get_tree().change_scene_to_file(GameStore.NIGHT_MAP_SCENE))
		box.add_child(back)
		back.grab_focus()
		_play_blood()
		if GameStore.now.test_auto:  # 테스트 자동 사냥 (C-177): 결과 창을 혼자 넘김. 쫓겨 돌아오면 끔
			if battle.is_routed():
				GameStore.now.set_test_auto(false)
			get_tree().create_timer(0.8).timeout.connect(func() -> void:
				if is_inside_tree() and GameStore.now.test_auto:
					back.pressed.emit())
		return
	var rows: Array = [
		["걸린 시간", battle.time_text()],
		["달아난 목격자", "%d명" % battle.witness_escaped],
		["의심", "+%d" % battle.get_suspicion() if battle.get_suspicion() > 0 else "그대로"],
		["쓰러뜨린 적", "%d명" % battle.get_defeated_enemies().size()],
		["다친 동료", "%d명" % battle.get_injured_companions().size()],
		["남은 지닌 피", "%d" % battle.carried_blood],
		["영주 HP", "%d / %d" % [battle.get_lord().hp, battle.get_lord().data.max_hp] if battle.get_lord() != null else "-"],
		["전리품", "%s금화 %d · 경험치 %d%s" % ["피 %d · " % battle.get_blood_to_storage() if battle.get_blood_to_storage() > 0 else "", battle.get_reward_gold(), battle.get_reward_exp(), " (뒤탈 없는 사냥: 피 +%d%%)" % roundi(battle.dark.clean_blood_bonus * 100) if battle.is_clean() and battle.get_blood_to_storage() > 0 else ""]],
	]
	if battle.extra_minutes > 0:
		rows.append(["밤 시간", "+%d분 (철수)" % battle.extra_minutes])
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
	tip.add_theme_font_size_override("font_size", 15)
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
	if _is_test_plan():
		var change := Button.new()
		change.name = "ResultSetup"
		change.text = "스킬 셋팅"
		change.custom_minimum_size = Vector2(120, 40)
		change.pressed.connect(_open_setup)
		buttons.add_child(change)
		if battle.get_result() == BattleOutcome.Result.VICTORY and DarkTestPlan.has_next():
			var next := Button.new()
			next.name = "ResultNext"
			next.text = "다음 단계 (%d) ▶" % (DarkTestPlan.stage + 2)
			next.custom_minimum_size = Vector2(150, 40)
			next.pressed.connect(func() -> void:
				DarkTestPlan.stage += 1
				DarkTestSetup.start_battle(get_tree()))
			buttons.add_child(next)
			next.grab_focus()


func _join_card(box: VBoxContainer, id: String) -> void:
	var h: Dictionary = GameStore.now.run.hunter(id)
	var named: String = String(h.get("named", ""))
	var data: RescueData = RescueData.of(named) if named != "" else null
	var job: String = String(GameStore.now.run.territory.rules.hunter_job_names.get(String(h.get("job", "")), "")) if GameStore.now.run.territory != null else ""
	var unit: UnitData = GameStore.now.run.unit_view(id)
	var line: String = "%s오늘 밤부터 함께 싸웁니다 · HP %d/%d" % [job + " · " if job != "" else "", GameStore.now.run.carried_hp(unit), unit.max_hp]
	var card := JoinCard.new(named, unit.display_name, line, data.quote if data != null else "")
	box.add_child(card)
	box.move_child(card, 1)
	box.add_theme_constant_override("separation", 9)


## 강적의 심장: 결과 창 위에 덮이는 장면. 정한 글이 없는 강적이면 안 나옴
func _play_blood() -> void:
	var run: RunState = GameStore.now.run
	var at: String = run.blood_from
	run.blood_from = ""
	if at == "" or GameStore.now.test_auto:
		return
	var shown: BloodScene = BloodScene.of(at, run)
	if shown.pages.is_empty():
		shown.free()
		return
	add_child(shown)
	stage_view.fx.sfx.play("drain", 0.7, 6.0)
	shown.finished.connect(func() -> void:
		GameStore.now.save_suspend()  # 고른 변형이 이 밤에 남게
		shown.queue_free())


## 이긴 뒤에 나누는 말: 몰린 사냥꾼 (하겐 = 첫 목격자, 6-1) · 새 이야기의 잿빛 송곳니 (첫 본모습을 본 뒤, C-267). 대사 임시
func _after_lines() -> PackedStringArray:
	if battle.get_result() != BattleOutcome.Result.VICTORY:
		return []
	if encounter.intro == "bram_rescue":
		return battle.dark.prologue_bram_after.slice(0, 2)  # 새 이야기: 서약은 바로 뒤의 서약 장면에서 (C-228)
	if _fang_fight and GameStore.now.run.opening.bram == "joined":
		return battle.dark.oath_fang_after + PackedStringArray(["%s: 「%s」" % BloodReturn.line("w_t5", "back")])
	return []


func _result_body(box: VBoxContainer, lines: PackedStringArray, button_text: String, go: Callable) -> void:
	box.add_child(NightReport.notes(lines, RESULT_WIDTH, 15))
	var back: Button = NightReport.main_button(button_text)
	back.name = "ResultOk"
	back.pressed.connect(go)
	box.add_child(back)
	back.grab_focus()


## 던전 시험판 전투 결과 (C-324): 던전 지도로 돌아감. 지면 다음 밤 입구부터
func _dungeon_result(box: VBoxContainer) -> void:
	var dungeon: DungeonRun = GameStore.now.dungeon
	var lines: PackedStringArray = []
	if dungeon.settle(battle):
		lines.append("영주 HP %d / %d · 지닌 피 %d" % [battle.get_lord().hp, battle.get_lord().data.max_hp, battle.carried_blood])
		for unit in battle.get_injured_companions():
			lines.append("%s 부상 · 이번 밤에는 더 못 싸웁니다" % unit.data.display_name)
	else:
		lines.append("입구까지 쫓겨났습니다. 이긴 방은 그대로입니다")
	_result_body(box, lines, "던전으로 돌아갑니다" if battle.get_result() == BattleOutcome.Result.VICTORY else "다음 밤 다시 내려갑니다", func() -> void:
		get_tree().change_scene_to_file(GameStore.DUNGEON_SCENE))


## 성 앞 방어 결과 (6-3): 막은 웨이브 수대로 런이 결과를 적용 → 새벽 저장 → 새벽 (또는 1막 끝)
func _defense_result(box: VBoxContainer) -> void:
	var run: RunState = GameStore.now.run
	var lines: PackedStringArray = []
	if battle.get_result() == BattleOutcome.Result.VICTORY:
		run.record_battle(battle, encounter)
		while int(run.defense.hunters.wave) < (run.defense.hunters.waves as Array).size():
			run.defense.hunters_battle_done(BattleOutcome.Result.VICTORY)
		lines.append("%s 웨이브를 모두 막았다." % ("세" if (run.defense.hunters.waves as Array).size() == 3 else "두"))
	else:
		var foe: String = "심판관들"  # 교단의 진격. 반격 방어전이면 그 영지 군대 (남작군 등)
		if run.defense.hunters.has("counter"):
			foe = String((((load(RunState.FRONTIER_MAP) as NightMapData).finale as Dictionary).get(String(run.defense.hunters.counter), {}) as Dictionary).get("army", "이웃 군대"))
		lines.append("%s 영주 집 문을 부쉈다." % BattleTypes.josa(foe, "이", "가") if battle.door_broken else "영주가 쓰러졌다. 세바스가 영주를 관으로 옮겼다.")
		lines.append("막은 웨이브 %d / %d" % [int(run.defense.hunters.get("held", 0)), (run.defense.hunters.waves as Array).size()])
	run.carried_blood = battle.carried_blood
	GameStore.now.field_encounter = null
	GameStore.now.hunters_battle = false
	lines.append_array(run.defense.finish_hunters())
	GameStore.now.save_dawn()
	if run.act_over != "":
		_result_body(box, lines, "…", func() -> void: get_tree().change_scene_to_file(GameStore.ENDING_SCENE))
	else:
		_result_body(box, lines, "새벽으로", func() -> void: get_tree().change_scene_to_file(GameStore.TERRITORY_SCENE))


func _result_tip() -> String:
	if rescue != null and rescue.result_tip() != "":
		return rescue.result_tip()
	match battle.get_result():
		BattleOutcome.Result.VICTORY:
			if battle.is_clean():
				return "아무도 못 봤고 동료도 무사해요. 야영지의 불이 꺼졌어요."
			if battle.witness_escaped > 0:
				return "이겼지만 본 사람이 살아서 돌아갔어요. 달아나는 길은 어둠이라 낚아챌 수 있어요."
			return "이겼지만 동료가 다쳤어요. %s" % ("피의 가호를 아끼지 마세요." if _skill_of("dh_bless") != null else "동료를 때리는 적부터 낚아채세요.")
		BattleOutcome.Result.DEFEAT:
			if GameStore.now.run != null:  # 새 이야기: 아직 없는 스킬을 권하지 않게
				return "영주가 너무 많이 맞았어요. 불빛 안의 적은 어둠으로 나올 때까지 기다렸다 낚아채고, 동료를 때리는 적부터 떼어 내세요."
			return "영주가 너무 많이 맞았어요. 불빛 안의 적은 박쥐 장막 · 속삭임으로 어둠에 둔 뒤 낚아채고, 동료가 쓰러지기 전에 피의 가호를 쓰세요."
		BattleOutcome.Result.RETREAT:
			return "새벽빛이 무대를 다 덮었어요. 그때까지 쓰러뜨린 적의 몫만 챙겨 물러나요."
	return ""
