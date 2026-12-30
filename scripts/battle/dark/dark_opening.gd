class_name DarkOpening
extends Control
## 시작 전투 「붉은달 성의 밤」 (C-226)의 화면: 전투 화면 (DarkBattleScene) 위에 한 겹.
## 웹으로 치면 게임 캔버스 위의 튜토리얼 오버레이. 규칙은 DarkBeatRunner, 여기서는 배우는 안내 · 서약등 · 대사와,
## 앞뒤의 그림 컷씬 (「손 인사」 → 뛰어 들어옴 → 전투 → 「도망」 → 「7년 뒤」)만.

const TITLE_SCENE: String = "res://scenes/ui/title.tscn"
## 「도망」 뒤 검은 화면의 글 · 저절로 넘어가는 초
const LATER: String = "7년 뒤"
const LATER_SECONDS: float = 2.6
const PAGE_FADE: float = 0.5
## 「손 인사」 뒤 무대가 밝아지며 미라벨과 서약기사 넷이 뛰어 들어오는 초 · 떨어진 거리 (무대 좌표) · 외치는 때
const ENTRY_SECONDS: float = 2.6
const ENTRY_FAR: float = 320.0
const ENTRY_CRY: float = 0.7
const ENTRY_LINE: String = "서약기사 「영애를 지켜라!」"
const SAY_SECONDS: float = 3.0
const BLINK_SECONDS: float = 2.0
const FADE_SECONDS: float = 1.2
const LAMP := Color("ff5a4a")
const LAMP_HI := Color("ffd0a0")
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
var _later: Label
var _after: float = 0.0
## 떠 있는 그림 컷씬 (없으면 null) · 뛰어 들어온 초 · 「7년 뒤」가 뜬 뒤의 초 (-1 = 아직)
var film: OpeningCutscene = null
var _entry: float = 0.0
var _later_t: float = -1.0
var _left: bool = false
var _bearer := DarkActor.new("bram")


func _init(p_scene: DarkBattleScene) -> void:
	scene = p_scene
	runner = scene.battle.beats
	name = "Opening"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_bearer.play("walk")


func _ready() -> void:
	for node: Control in [scene.dawn_bar, scene.dawn_label, scene.witness, scene.item_box, scene.form_button, scene.auto_button, scene.hold_button, scene.subdue_button]:
		node.visible = false
	for extra: String in ["AiFinishButton", "Portraits"]:
		var found: Node = scene.find_child(extra, true, false)
		if found != null:
			(found as Control).visible = false
	_line = scene.line_label("OpeningLine", Color(1.0, 0.92, 0.7))
	_line.add_theme_font_override("font", DarkHud.font("t"))
	_line.add_theme_font_size_override("font_size", DarkHud.font_size("t"))
	_line.add_theme_stylebox_override("normal", scene.line_box(Color(DarkHud.SILVER, 0.8)))
	scene.center(_line, "tc", 46.0)
	scene.lesson_label = _line
	add_child(GameTheme.skip_button("SkipButton", skip_all))
	_shade = ColorRect.new()
	_shade.name = "EndShade"
	_shade.color = Color(0.01, 0.0, 0.02, 0.0)
	_shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_shade)
	_later = Label.new()
	_later.name = "LaterLine"
	_later.add_theme_color_override("font_color", DarkHud.INK)
	_later.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_later.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_later.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_later.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_later.add_theme_font_override("font", DarkHud.font("l"))
	_later.add_theme_font_size_override("font_size", DarkHud.font_size("l") + 4)
	_later.visible = false
	add_child(_later)
	runner.beat.connect(_on_beat)
	_play_film("START", func() -> void: mouse_filter = Control.MOUSE_FILTER_STOP)
	_show_slots()
	scene.stage_view.ground_mat.set_shader_parameter("red_night", RED_NIGHT)


func _play_film(part: String, after: Callable) -> void:
	film = OpeningCutscene.new(part)
	film.finished.connect(func() -> void:
		film.queue_free()
		film = null
		after.call(), CONNECT_ONE_SHOT)
	add_child(film)


## 이 동안 시간이 멈춤 (앞의 컷씬 · 뛰어 들어오기 · 배우는 것을 쓸 때까지)
func waiting() -> bool:
	return entering() or runner.learning != ""


## 아직 싸움 전: 「손 인사」가 떠 있거나 뛰어 들어오는 중
func entering() -> bool:
	return not scene.over and _entry < ENTRY_SECONDS


## 뛰어 들어오기를 바로 끝냄 (클릭 · 키)
func end_entry() -> void:
	_entry = ENTRY_SECONDS
	_place_entry()


func _place_entry() -> void:
	var left: float = 1.0 - _entry / ENTRY_SECONDS
	_shade.color.a = clampf(1.0 - _entry / PAGE_FADE, 0.0, 1.0)
	scene.stage_view.stride_in(ENTRY_FAR * left, _entry)
	if left <= 0.0:
		mouse_filter = Control.MOUSE_FILTER_IGNORE


func _gui_input(event: InputEvent) -> void:
	if entering() and event is InputEventMouseButton and event.is_pressed():
		accept_event()
		end_entry()


func _on_beat(id: String, row: Dictionary) -> void:
	match id:
		"say":
			_said = ("%s 「%s」" % [row.who, row.text]) if row.who != "" else String(row.text)
			_say_left = SAY_SECONDS
		"shake":
			scene.stage_view.fx.shake(3.0, 0.7)
		"learn":
			scene.cancel_aim()
			_show_slots()
		"skill_off":
			if scene.aim != null and scene.aim.id == row.who:
				scene.cancel_aim()
			var knight: DarkUnit = runner.keeper_of(row.who)
			if knight != null:
				scene.show_float(knight.pos + Vector2(0, -60), "서약이 끊겼다", LAMP, 2.0, "m")


## 처음엔 손만. 스킬 칸은 배울 때 하나씩 켜지고, 서약이 끊겨도 꺼진 채 남음
func _show_slots() -> void:
	for i in scene.battle.lord_skills.size():
		scene.skill_buttons[i].visible = runner.skills.has(scene.battle.lord_skills[i].id)


## 지금 배우는 것의 안내 글
func _lesson() -> String:
	for row in runner.rows:
		if String(row["do"]) == "learn" and String(row.who) == runner.learning:
			return row.text
	return ""


## Esc = 건너뛰기 (다른 장면과 같게). 조준 중이면 전투가 받아 조준만 취소, 메뉴가 떠 있으면 메뉴가 받음
func _input(event: InputEvent) -> void:
	if entering() and film == null and event is InputEventKey:
		get_viewport().set_input_as_handled()
		if event.is_pressed() and not event.is_echo():
			end_entry()
		return
	if event.is_action_pressed("ui_cancel") and not event.is_echo() and not scene.over and not scene.is_aiming() and not get_tree().paused:
		get_viewport().set_input_as_handled()
		skip_all()


func skip_all() -> void:
	if scene.over:
		return
	runner.skip()
	scene.battle.check_over()
	scene.finish()


## 전투 끝: 결과 창 대신 검은 화면 → 「도망」 → 「7년 뒤」 → 밝은 영지 (새 게임이 아니면 시작 화면)
func finish() -> void:
	scene.stage_view.fx.clear()
	_line.visible = false
	(get_node("SkipButton") as Control).visible = false
	_shade.mouse_filter = Control.MOUSE_FILTER_STOP
	_shade.gui_input.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.is_pressed():
			leave())


## 「7년 뒤」를 넘김 (클릭 · Enter)
func leave() -> void:
	if _later_t >= PAGE_FADE:
		_go_on()


func _show_later() -> void:
	_later_t = 0.0
	_later.text = LATER
	_later.visible = true


func _go_on() -> void:
	if _left:
		return
	_left = true
	var new_game: bool = GameStore.now.opening_battle_due()
	GameStore.now.opening_battle_done()
	get_tree().change_scene_to_file(GameStore.now.run_scene() if new_game else TITLE_SCENE)


func _process(delta: float) -> void:
	if scene.over:
		var before: float = _after
		_after += delta
		_shade.color.a = clampf(_after / FADE_SECONDS, 0.0, 1.0)
		if before < FADE_SECONDS and _after >= FADE_SECONDS:
			_play_film("ESCAPE", _show_later)
		if _later_t >= 0.0:
			_later_t += delta
			_later.modulate.a = clampf(_later_t / PAGE_FADE, 0.0, 1.0)
			if _later_t >= LATER_SECONDS:
				_go_on()
	elif entering():
		if film == null:
			_entry = minf(_entry + delta * (0.0 if scene.paused else 1.0), ENTRY_SECONDS)
			_line.text = ENTRY_LINE if _entry >= ENTRY_CRY else ""
		_line.visible = film == null and _line.text != ""
		_place_entry()
	else:
		_say_left = maxf(_say_left - delta * (0.0 if scene.paused else 1.0), 0.0)
		_line.text = _lesson() if waiting() else (_said if _say_left > 0.0 else "")
		_line.visible = _line.text != ""
		_line.add_theme_color_override("font_color", DarkHud.GOLD if waiting() else Color(1.0, 0.92, 0.7))
		if runner.lamp_arrive > 0.0 and not scene.paused and not waiting():
			_bearer.t += delta * 0.7
	queue_redraw()


# ── 서약등 (스킬 칸 위) ───────────────────────────────

func _draw() -> void:
	if scene.over:
		return
	var u: float = DarkHud.U
	for i in scene.battle.lord_skills.size():
		var id: String = scene.battle.lord_skills[i].id
		var slot: Control = scene.skill_buttons[i]
		var at: Vector2 = slot.global_position - global_position
		var state: String = String(runner.skills.get(id, ""))
		if state == "":  # 아직 안 배움: 칸도 등도 없음
			continue
		var left: float = runner.off_in(id)
		var blink: bool = state == "on" and left < BLINK_SECONDS
		draw_set_transform(at)
		if state != "on":
			DarkHud.block(self, 0, 0, 51, 60, Color("1c1922"), 3)
			DarkHud.dead_lamp(self)
		elif runner.learning == id or (blink and fmod(left, 0.4) < 0.2):
			DarkHud.glow(self, 0, 0, 51, 60, DarkHud.GOLD if not blink else LAMP)
		var lit: bool = state == "on" and (not blink or fmod(left, 0.4) >= 0.2)
		_lamp(Vector2(25.5, -13), lit)
		draw_set_transform(Vector2.ZERO)
		var knight: DarkUnit = runner.keeper_of(id)
		if blink and knight != null:  # 곧 끊어질 서약: 기사와 등을 잇는 붉은 줄
			var from: Vector2 = scene.stage_view.global_position - global_position + scene.stage_view.unit_top(knight) + Vector2(0, 26.0 * scene.stage_view.dot())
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
	var left: int = mini(runner.lamps_left(), ceili(5.0 * _entry / ENTRY_SECONDS))  # 뛰어 들어오는 동안 하나씩 켜짐
	var body: Vector2 = view.foot_of(at) - Vector2(0, 22.0 * view.dot())
	for i in left:
		view.draw_circle(body, (12.0 + 6.0 * i) * view.dot(), Color(1.0, 0.12, 0.2, 0.07))


## 등불을 든 사람: 검은 실루엣 + 손의 흰 등불. 얼굴 · 이름 없음
func draw_bearer(view: DarkStageView) -> void:
	if not runner.lamp_carried or _bearer.tex == null:
		return
	var at: Vector2 = scene.battle.fires[0].pos
	_bearer.flat = Color("0a070e")
	_bearer.size = 1.2
	_bearer.face = -1
	if runner.lamp_arrive <= 0.0:
		_bearer.play("idle")
	else:
		_bearer.play("walk")
	view.draw_actor(_bearer, at, Color.WHITE, false)
	var hand: Vector2 = view.foot_of(at) + Vector2(-13.0, -20.0) * view.dot()
	for r: float in [13.0, 8.0, 4.0]:
		view.draw_circle(hand, r * view.dot(), Color(0.95, 0.97, 1.0, 0.22))
	view.draw_rect(Rect2(hand - Vector2(2, 3) * view.dot(), Vector2(4, 6) * view.dot()), Color.WHITE)
