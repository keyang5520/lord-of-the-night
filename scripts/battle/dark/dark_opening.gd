class_name DarkOpening
extends Control
## 시작 전투 「붉은달 성의 밤」 (C-226)의 화면: 전투 화면 (DarkBattleScene) 위에 한 겹.
## 웹으로 치면 게임 캔버스 위의 튜토리얼 오버레이. 규칙은 DarkBeatRunner, 여기서는 배우는 안내 · 서약등 · 대사 · 마지막 검은 화면만.

const TITLE_SCENE: String = "res://scenes/ui/title.tscn"
const MOTHER: String = "미라벨. 그 힘은 네 것이 아니었다.\n이제부터 네 것을 찾아라."
const SAY_SECONDS: float = 3.0
const BLINK_SECONDS: float = 2.0
const FADE_SECONDS: float = 1.2
const LAMP := Color("ff5a4a")
const LAMP_HI := Color("ffd0a0")
const ASH := Color("8a8494")
## 그림이 없을 때의 실루엣: 유닛 id → [그림, 색, 크기]. 지금은 여덟 모두 제 그림이 있음 (C-229, enemy_night의 op_*)
const LOOKS: Dictionary = {
	"op_knight1": ["bran", Color("c22c44"), 1.0],
	"op_knight2": ["kas", Color("c22c44"), 1.0],
	"op_knight3": ["sera", Color("c22c44"), 1.0],
	"op_knight4": ["elin", Color("c22c44"), 1.0],
	"op_soldier": ["bran", Color("d3dcec"), 0.95],
	"op_torch": ["kas", Color("ecdcc4"), 0.95],
	"op_archer": ["sera", Color("b4c8ea"), 0.95],
	"op_judge": ["bran", Color(1.25, 1.28, 1.35), 1.3],
}
const RED_NIGHT: float = 0.6

var scene: DarkBattleScene
var runner: DarkBeatRunner
var _line: Label
var _say_left: float = 0.0
var _said: String = ""
var _shade: ColorRect
var _mother: Label
var _after: float = 0.0
var _bearer := DarkActor.new("bram")


func _init(p_scene: DarkBattleScene) -> void:
	scene = p_scene
	runner = scene._logic.beats
	name = "Opening"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_bearer.play("walk")


func _ready() -> void:
	for node: Control in [scene._dawn_bar, scene._dawn_label, scene._witness, scene._item_box, scene._form_button, scene._auto_button, scene._hold_button, scene._subdue_button]:
		node.visible = false
	for extra: String in ["AiFinishButton", "Portraits"]:
		var found: Node = scene.find_child(extra, true, false)
		if found != null:
			(found as Control).visible = false
	_line = scene._line_label("OpeningLine", Color(1.0, 0.92, 0.7))
	_line.add_theme_font_override("font", DarkHud.font("t"))
	_line.add_theme_font_size_override("font_size", DarkHud.font_size("t"))
	_line.add_theme_stylebox_override("normal", scene._line_box(Color(DarkHud.SILVER, 0.8)))
	scene._center(_line, "tc", 46.0)
	scene._lesson_label = _line
	var skip := Button.new()
	skip.name = "SkipButton"
	skip.text = "건너뛰기"
	skip.focus_mode = Control.FOCUS_NONE
	skip.pressed.connect(skip_all)
	add_child(skip)
	skip.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT, Control.PRESET_MODE_MINSIZE, 10)
	_shade = ColorRect.new()
	_shade.name = "EndShade"
	_shade.color = Color(0.01, 0.0, 0.02, 0.0)
	_shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_shade)
	_mother = Label.new()
	_mother.name = "MotherLine"
	_mother.text = MOTHER + "\n\n(클릭하면 시작 화면으로)"
	_mother.add_theme_font_override("font", DarkHud.font("t"))
	_mother.add_theme_font_size_override("font_size", DarkHud.font_size("t") + 4)
	_mother.add_theme_color_override("font_color", Color("e8c8d0"))
	_mother.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_mother.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_mother.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_mother.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_mother.visible = false
	add_child(_mother)
	runner.beat.connect(_on_beat)
	scene._stage_view._mat.set_shader_parameter("red_night", RED_NIGHT)


## 이 동안 시간이 멈춤 (배우는 것을 쓸 때까지)
func waiting() -> bool:
	return runner.learning != ""


func _on_beat(id: String, row: Dictionary) -> void:
	match id:
		"say":
			_said = ("%s 「%s」" % [row.who, row.text]) if row.who != "" else String(row.text)
			_say_left = SAY_SECONDS
		"shake":
			scene._stage_view.fx._shake(3.0, 0.7)
		"learn":
			scene._cancel_aim()
		"skill_off":
			if scene._aim != null and scene._aim.id == row.who:
				scene._cancel_aim()
			var knight: DarkUnit = runner.keeper_of(row.who)
			if knight != null:
				scene._float(knight.pos + Vector2(0, -60), "서약이 끊겼다", LAMP, 2.0, "m")


## 지금 배우는 것의 안내 글
func _lesson() -> String:
	for row in runner.rows:
		if String(row["do"]) == "learn" and String(row.who) == runner.learning:
			return row.text
	return ""


func skip_all() -> void:
	if scene._over:
		return
	runner.skip()
	scene._logic._check_over()
	scene._finish()


## 전투 끝: 결과 창 대신 검은 화면 → 어머니 → 클릭 → 시작 화면
func finish() -> void:
	scene._stage_view.fx.clear()
	_line.visible = false
	(get_node("SkipButton") as Control).visible = false
	_shade.mouse_filter = Control.MOUSE_FILTER_STOP
	_shade.gui_input.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.pressed:
			leave())


## 대사가 뜬 뒤에만 나감 (전투 끝의 클릭이 이어져 넘어가지 않게)
func leave() -> void:
	if not _mother.visible or _after < FADE_SECONDS + 0.6:
		return
	GameState.selected_encounter = null
	get_tree().change_scene_to_file(TITLE_SCENE)


func _process(delta: float) -> void:
	if scene._over:
		_after += delta
		_shade.color.a = clampf(_after / FADE_SECONDS, 0.0, 1.0)
		_mother.visible = _after >= FADE_SECONDS
	else:
		_say_left = maxf(_say_left - delta * (0.0 if scene._paused else 1.0), 0.0)
		_line.text = _lesson() if waiting() else (_said if _say_left > 0.0 else "")
		_line.visible = _line.text != ""
		scene._form_button.visible = runner.learning == "true_form" or scene._logic.true_form_left > 0.0
		_line.add_theme_color_override("font_color", DarkHud.GOLD if waiting() else Color(1.0, 0.92, 0.7))
		if runner.lamp_arrive > 0.0 and not scene._paused and not waiting():
			_bearer.t += delta * 0.7
	queue_redraw()


# ── 서약등 (스킬 칸 위) ───────────────────────────────

func _draw() -> void:
	if scene._over:
		return
	var u: float = DarkHud.U
	if runner.learning == "true_form":
		draw_set_transform(scene._form_button.global_position - global_position)
		DarkHud.glow(self, 0, 0, 128, 14, DarkHud.GOLD)
		draw_set_transform(Vector2.ZERO)
	var form_left: float = scene._logic.true_form_left
	if form_left > 0.0 and form_left < BLINK_SECONDS and not scene._logic.lord_skills.is_empty():  # 곧 찢어질 본모습: 쓰러질 기사와 영주를 잇는 붉은 줄
		var first: DarkUnit = runner.keeper_of("dh_dread")
		if first != null:
			var view: DarkStageView = scene._stage_view
			var lift := Vector2(0, 26.0 * view.dot())
			var origin: Vector2 = view.global_position - global_position
			draw_line(origin + view.unit_top(first) + lift, origin + view.foot_at(view.lord_at()) - lift, Color(LAMP, 0.35 + 0.5 * float(fmod(form_left, 0.4) >= 0.2)), 3.0)
	for i in scene._logic.lord_skills.size():
		var id: String = scene._logic.lord_skills[i].id
		var slot: Control = scene._skill_buttons[i]
		var at: Vector2 = slot.global_position - global_position
		var state: String = String(runner.skills.get(id, ""))
		var left: float = runner.off_in(id)
		var blink: bool = state == "on" and left < BLINK_SECONDS
		draw_set_transform(at)
		if state != "on":
			DarkHud.block(self, 0, 0, 51, 60, Color(DarkHud.DARK, 0.62) if state == "" else Color("2c2a30", 0.9), 3)
			if state == "off":
				DarkHud.text(self, Vector2(25.5, 20), "서약이", ASH, "s", 0)
				DarkHud.text(self, Vector2(25.5, 32), "끊겼다", ASH, "s", 0)
		elif runner.learning == id or (blink and fmod(left, 0.4) < 0.2):
			DarkHud.glow(self, 0, 0, 51, 60, DarkHud.GOLD if not blink else LAMP)
		var lit: bool = state != "off" and (not blink or fmod(left, 0.4) >= 0.2)
		_lamp(Vector2(25.5, -13), lit)
		draw_set_transform(Vector2.ZERO)
		var knight: DarkUnit = runner.keeper_of(id)
		if blink and knight != null:  # 곧 끊어질 서약: 기사와 등을 잇는 붉은 줄
			var from: Vector2 = scene._stage_view.global_position - global_position + scene._stage_view.unit_top(knight) + Vector2(0, 26.0 * scene._stage_view.dot())
			draw_line(from, at + Vector2(25.5, -13) * u, Color(LAMP, 0.35 + 0.5 * float(lit)), 2.0)


## 작은 등 하나 (가운데 자리, 도트)
func _lamp(at: Vector2, lit: bool) -> void:
	if lit:
		for r: float in [11.0, 7.0]:
			draw_circle(at * DarkHud.U, r * DarkHud.U, Color(LAMP, 0.13))
	DarkHud.rect(self, at.x - 4, at.y - 5, 8, 10, DarkHud.DARK)
	DarkHud.rect(self, at.x - 3, at.y - 6, 6, 1, DarkHud.SILVER_LOW)
	DarkHud.rect(self, at.x - 3, at.y - 4, 6, 8, LAMP if lit else Color("3a3640"))
	DarkHud.rect(self, at.x - 1, at.y - 2, 2, 5, LAMP_HI if lit else Color("55505c"))


# ── 무대 (DarkStageView가 부름) ────────────────────────

func make_actor(unit: DarkUnit) -> DarkActor:
	var own: DarkFoeActor = DarkFoeActor.of(unit)
	if own != null:
		return own
	var look: Array = LOOKS.get(unit.data.id, [])
	if look.is_empty():
		return null
	var made := DarkActor.new(look[0])
	made.flat = look[1]
	made.size = look[2]
	return made if made.tex != null else null


## 미라벨의 붉은 빛: 남은 서약등만큼 진함 (다섯 → 없음)
func draw_lord_glow(view: DarkStageView, at: Vector2) -> void:
	var left: int = runner.lamps_left()
	var body: Vector2 = view._foot(at) - Vector2(0, 22.0 * view.dot())
	for i in left:
		view.draw_circle(body, (12.0 + 6.0 * i) * view.dot(), Color(1.0, 0.12, 0.2, 0.07))


## 등불을 든 사람: 검은 실루엣 + 손의 흰 등불. 얼굴 · 이름 없음
func draw_bearer(view: DarkStageView) -> void:
	if not runner.lamp_carried or _bearer.tex == null:
		return
	var at: Vector2 = scene._logic.fires[0].pos
	_bearer.flat = Color("0a070e")
	_bearer.size = 1.2
	_bearer.face = -1
	if runner.lamp_arrive <= 0.0:
		_bearer.play("idle")
	else:
		_bearer.play("walk")
	view._draw_actor(_bearer, at, Color.WHITE, false)
	var hand: Vector2 = view._foot(at) + Vector2(-13.0, -20.0) * view.dot()
	for r: float in [13.0, 8.0, 4.0]:
		view.draw_circle(hand, r * view.dot(), Color(0.95, 0.97, 1.0, 0.22))
	view.draw_rect(Rect2(hand - Vector2(2, 3) * view.dot(), Vector2(4, 6) * view.dot()), Color.WHITE)
