class_name DarkRescue
extends Control
## 동료 구출 전투 (C-259)의 화면: 전투 화면 (DarkBattleScene) 위에 한 겹.
## 규칙은 DarkRescueRunner, 여기서는 멈춘 동안의 대사 · 서약 (등 + 되찾은 스킬) · 한 획 안내선 · 매달린 고치만.
## 웹으로 치면 게임 캔버스 위의 대화 모달. 클릭 · Space · Enter = 다음, Esc · 「건너뛰기」 = 이어지는 대사를 한꺼번에 넘김.
## 고치는 임시 도형 (그림은 C-261 몫)

const TYPE_SPEED: float = 34.0  # 초당 글자
const SAY_SECONDS: float = 3.0
## 고치가 찢어져 떨어지는 초
const DROP_SECONDS: float = 0.5
const LORD: String = "미라벨"
const SILK := Color("d9d6e6")
const SILK_LOW := Color("8f8aa6")

var scene: DarkBattleScene
var runner: DarkRescueRunner
var _line: Label
var _hint: String = ""
var _said: String = ""
var _say_left: float = 0.0
var _shown: float = 0.0
var _t: float = 0.0
var _oath: OathScene = null
var _skip: Button
## 갇힌 동료 이름 → 고치가 매달린 무대 자리 · 떨어지기 시작한 뒤 지난 초 (-1 = 아직 매달림)
var _hung: Dictionary = {}
var _drop: Dictionary = {}


func _init(p_scene: DarkBattleScene) -> void:
	scene = p_scene
	runner = scene._logic.beats
	name = "Rescue"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for row in runner.rows:
		if String(row["do"]) == "free":
			_hung[String(row.who)] = DarkRescueRunner._point(row.args[0])
			_drop[String(row.who)] = -1.0
	runner.beat.connect(_on_beat)


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	for node: Control in [scene._dawn_bar, scene._dawn_label]:  # 구출 전투는 새벽빛이 없음
		node.visible = false
	_line = scene._line_label("RescueLine", Color(1.0, 0.92, 0.7))
	_line.add_theme_font_override("font", DarkHud.font("t"))
	_line.add_theme_font_size_override("font_size", DarkHud.font_size("t"))
	_line.add_theme_stylebox_override("normal", scene._line_box(Color(DarkHud.SILVER, 0.8)))
	scene._center(_line, "tc", 46.0)
	scene._lesson_label = _line
	_skip = Button.new()
	_skip.name = "RescueSkip"
	_skip.text = "건너뛰기 ▶▶"
	_skip.focus_mode = Control.FOCUS_NONE
	_skip.visible = false
	_skip.pressed.connect(skip_talk)
	add_child(_skip)
	_show_cards()


## 이 동안 시간이 멈춤: 대사 · 서약 · 되찾은 스킬을 쓸 때까지 ([자동]이면 기다리지 않음)
func waiting() -> bool:
	return not scene._over and not runner.held.is_empty() and not (scene._auto and _held() == "learn")


func _held() -> String:
	return String(runner.held.get("do", ""))


func _on_beat(id: String, row: Dictionary) -> void:
	match id:
		"talk":
			_shown = 0.0
			_t = 0.0
			scene._cancel_aim()
		"hint":
			_hint = row.text
		"say":
			_said = ("%s 「%s」" % [row.who, row.text]) if row.who != "" else String(row.text)
			_say_left = SAY_SECONDS
		"free":
			_drop[String(row.who)] = DROP_SECONDS if scene._quick else 0.0
			_show_cards()
		"oath":
			scene.open_new_slots()
			if not scene._quick:
				_open_oath(String(row.who), String(row.text))
		"learn":
			scene._cancel_aim()


## 아직 매달린 동료의 카드는 숨김
func _show_cards() -> void:
	for unit: DarkUnit in scene._ally_cards:
		(scene._ally_cards[unit] as Control).visible = unit.entered


## 서약: 영주 집 지하에 등이 켜지고 스킬이 돌아옴 (OathScene의 두 쪽만. 약속의 말은 앞의 대사가 함)
func _open_oath(skill_id: String, line: String) -> void:
	scene._cancel_aim()
	_oath = OathScene.new()
	_oath.name = "OathScene"
	_oath._friend = DarkActor.new("bram")
	_oath._lit = clampi(_oaths_before() + 1, 1, OathScene.LAMPS)
	_oath.pages.assign([{"kind": "lamp"}, {"kind": "skill", "id": skill_id, "line": line}])
	_oath.finished.connect(func() -> void:
		_oath.queue_free()
		_oath = null
		runner.go_on())
	add_child(_oath)


## 이 전투 전에 맺은 서약 수. 시험판 (런 없음)은 같이 온 동료 수
func _oaths_before() -> int:
	var count: int = 0
	for unit in scene._logic.stage_units:
		if unit.is_ally() and not _hung.has(unit.get_display_name()):
			count += 1
	return count


# ── 대사 ──────────────────────────────────────────────

func advance() -> void:
	if _held() != "talk" or scene._over:
		return
	if _shown < String(runner.held.text).length():
		_shown = 9999.0
		return
	runner.go_on()


## 이어지는 대사만 넘김 (서약 · 배우기는 그대로)
func skip_talk() -> void:
	while _held() == "talk":
		runner.go_on()


func _talking() -> bool:
	return _held() == "talk" and not scene._over


func _input(event: InputEvent) -> void:
	if not _talking() or not event is InputEventKey:
		return
	get_viewport().set_input_as_handled()  # 대사 동안은 전투 키가 안 먹음
	if not event.is_pressed() or event.is_echo():
		return
	if event.is_action_pressed("ui_cancel"):
		skip_talk()
	elif event.is_action_pressed("ui_accept"):
		advance()


func _gui_input(event: InputEvent) -> void:
	var click := event as InputEventMouseButton
	if _talking() and click != null and click.pressed and click.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		advance()


func _process(delta: float) -> void:
	_t += delta
	_shown += delta * TYPE_SPEED
	for named: String in _drop:
		if float(_drop[named]) >= 0.0:
			_drop[named] = float(_drop[named]) + delta
	mouse_filter = Control.MOUSE_FILTER_STOP if _talking() else Control.MOUSE_FILTER_IGNORE
	_skip.visible = _talking()
	_skip.position = _talk_box().position + Vector2(_talk_box().size.x - _skip.size.x, -_skip.size.y - 6.0)
	if scene._over and _oath != null:  # 서약 중에 AI 자동전투로 끝낸 경우
		_oath.queue_free()
		_oath = null
	_say_left = maxf(_say_left - (0.0 if scene._paused else delta), 0.0)
	_line.text = _lesson() if _held() == "learn" else (_said if _say_left > 0.0 else _hint)
	_line.visible = _line.text != "" and not _talking() and not scene._over
	_line.add_theme_color_override("font_color", DarkHud.GOLD if _held() == "learn" else Color(1.0, 0.92, 0.7))
	queue_redraw()


## 배우는 스킬의 안내 글. {칸} = 그 스킬이 있는 칸 번호
func _lesson() -> String:
	return String(runner.held.text).replace("{칸}", str(_slot_of(runner.learning) + 1))


func _slot_of(skill_id: String) -> int:
	for i in scene._logic.lord_skills.size():
		if scene._logic.lord_skills[i].id == skill_id:
			return i
	return -1


## 결과 창의 한 줄
func result_tip() -> String:
	var who: String = " · ".join(PackedStringArray(_hung.keys()))
	if scene._logic.get_result() == BattleOutcome.Result.VICTORY:
		return "%s 함께 성으로 갑니다." % BattleTypes.josa(who, "이", "가")
	return "%s 구하지 못했어요. 「다시 사냥」으로 처음부터 해 볼 수 있어요." % BattleTypes.josa(who, "을", "를")


# ── 그리기 ────────────────────────────────────────────

func _draw() -> void:
	if scene._over:
		return
	if _talking():
		_draw_talk()
	elif _held() == "learn" and waiting():
		_draw_lesson()


func _talk_box() -> Rect2:
	return Rect2(size.x * 0.14, size.y - 158.0, size.x * 0.72, 118.0)


func _draw_talk() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.02, 0.0, 0.05, 0.35))
	var who: String = String(runner.held.who)
	var text: String = String(runner.held.text)
	var box: Rect2 = _talk_box()
	draw_rect(box, Color(DarkHud.PANEL, 0.96))
	draw_rect(box, DarkHud.SILVER_LOW, false, 2.0)
	var pad: float = 22.0
	var face: Texture2D = _face(who)
	if face != null:
		var frame := Rect2(box.position + Vector2(12, 12), Vector2(102, 94))
		draw_rect(frame, Color("3a1020") if who == LORD else DarkHud.DARK)
		if who == LORD:
			draw_texture_rect_region(face, frame, Rect2(18, 20, 300, 276))
		else:
			draw_texture_rect(face, frame, false)
		draw_rect(frame, DarkHud.SILVER_LOW, false, 2.0)
		pad = 132.0
	DarkHud.text_px(self, box.position + Vector2(pad, 16), who, DarkHud.GOLD, "s")
	DarkHud.text_px(self, box.position + Vector2(pad, 48), "「%s」" % text.left(int(_shown)), DarkHud.INK, "t")
	if _shown >= text.length() and fmod(_t, 1.0) < 0.6:
		DarkHud.text_px(self, box.end - Vector2(20, 28), "▼", DarkHud.SUB, "s", 1)


func _face(who: String) -> Texture2D:
	if who == LORD:
		return DarkHud.tex("res://assets/portraits/mirabel_smug.png")
	var id: String = String(DarkBattleScene.FACE_BY_NAME.get(who, ""))
	return DarkHud.tex("ally/" + id) if id != "" else null


## 배우는 스킬: 칸에 금색 테 + 무대에 그을 선
func _draw_lesson() -> void:
	var slot: int = _slot_of(runner.learning)
	if slot >= 0 and slot < scene._skill_buttons.size():
		draw_set_transform(scene._skill_buttons[slot].global_position - global_position)
		DarkHud.glow(self, 0, 0, 51, 60, DarkHud.GOLD)
		draw_set_transform(Vector2.ZERO)
	if scene._line_on:
		return
	var line: PackedVector2Array = best_line()
	if line.is_empty():
		return
	var view: DarkStageView = scene._stage_view
	var origin: Vector2 = view.global_position - global_position
	var from: Vector2 = origin + view.to_view(line[0])
	var to: Vector2 = origin + view.to_view(line[1])
	draw_dashed_line(from, to, Color(DarkHud.GOLD, 0.75), 3.0, 14.0)
	draw_circle(from, 7.0, Color(DarkHud.GOLD, 0.9))
	var tip: Vector2 = (to - from).normalized()
	for side: float in [-2.6, 2.6]:
		draw_line(to, to + tip.rotated(side) * 18.0, Color(DarkHud.GOLD, 0.9), 3.0)
	draw_circle(from.lerp(to, fmod(_t * 0.8, 1.0)), 5.0, Color.WHITE)


## 한 획으로 가장 많이 베는 선 (적 둘씩 지나는 선 가운데): [시작, 끝]. 적이 없으면 빈 것
func best_line() -> PackedVector2Array:
	var logic: DarkBattleLogic = scene._logic
	var foes: Array[DarkUnit] = logic.stage_units.filter(func(u: DarkUnit) -> bool: return not u.is_ally() and u.on_stage())
	var best := PackedVector2Array()
	var most: int = 0
	for a in foes:
		for b in foes:
			if a == b and foes.size() > 1:
				continue
			var way: Vector2 = (b.pos - a.pos).normalized() if a != b else Vector2.RIGHT
			if way == Vector2.ZERO:
				continue
			var spare: float = maxf(logic.dark.stroke_length - a.pos.distance_to(b.pos), 0.0)
			var from: Vector2 = logic._clamp_stage(a.pos - way * minf(spare / 2.0, 70.0))
			var to: Vector2 = logic._clamp_stage(b.pos + way * minf(spare / 2.0, 70.0))
			var count: int = (logic.stroke_preview(from, to).hits as Array).size()
			if count > most:
				most = count
				best = PackedVector2Array([from, to])
	return best


## 매달린 고치 (DarkStageView가 몸보다 먼저 부름): 나뭇가지에서 내려온 실 + 꿈틀대는 고치. 풀려나면 찢어져 떨어짐
func draw_on_stage(view: DarkStageView) -> void:
	var d: float = view.dot()
	for named: String in _hung:
		var gone: float = float(_drop[named])
		if gone >= DROP_SECONDS:
			continue
		var foot: Vector2 = view._foot(_hung[named])
		var fall: float = clampf(gone / DROP_SECONDS, 0.0, 1.0) if gone >= 0.0 else 0.0
		var sway: float = sin(_t * 1.7) * 3.0 + (sin(_t * 23.0) * 1.5 if fmod(_t, 3.2) < 0.5 else 0.0)
		var mid: Vector2 = foot + Vector2(sway * d * (1.0 - fall), lerpf(-44.0, -20.0, fall) * d)
		var fade: float = 1.0 - fall
		if gone < 0.0:
			view.draw_line(Vector2(foot.x, 0), mid - Vector2(0, 26.0 * d), Color(SILK, 0.55), 1.5 * d)
			for side: float in [-1.0, 1.0]:
				view.draw_line(mid + Vector2(side * 8.0, -16.0) * d, foot + Vector2(side * 70.0, -120.0) * d, Color(SILK, 0.25), 1.0 * d)
		var shape := PackedVector2Array()
		for i in 20:
			var angle: float = TAU * i / 20.0
			var r := Vector2(13.0 - 3.0 * sin(angle), 28.0)  # 아래가 조금 좁은 알 모양
			shape.append(mid + Vector2(cos(angle) * r.x, sin(angle) * r.y) * d)
		view.draw_colored_polygon(shape, Color(SILK_LOW, fade))
		var inner := PackedVector2Array()
		for p in shape:
			inner.append(mid + (p - mid) * 0.84 + Vector2(-1.5, -1.5) * d)
		view.draw_colored_polygon(inner, Color(SILK, fade))
		for i in 6:  # 감긴 실
			var y: float = (-20.0 + i * 8.0) * d
			var half: float = 12.0 * d * sqrt(maxf(1.0 - pow(y / (28.0 * d), 2.0), 0.0))
			view.draw_line(mid + Vector2(-half, y + 3.0 * d), mid + Vector2(half, y - 3.0 * d), Color(SILK_LOW, fade * 0.8), 1.0 * d)
		view.draw_rect(Rect2(mid + Vector2(-5, -17) * d, Vector2(10, 6) * d), Color("2a2030", fade))  # 눈 자리만 트임
		view.draw_rect(Rect2(mid + Vector2(-3, -15) * d, Vector2(2, 2) * d), Color(DarkHud.INK, fade))
		view.draw_rect(Rect2(mid + Vector2(2, -15) * d, Vector2(2, 2) * d), Color(DarkHud.INK, fade))
