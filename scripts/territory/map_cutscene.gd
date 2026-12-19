class_name MapCutscene
extends Control
## 지도 위 연출 재생기 (C-154, 「관과 책상」): 영지 · 지하실 지도를 뒤에 그대로 두고 단계표 (CutsceneData)를 차례로.
## 연출 중엔 지도 클릭 · 짓기 막힘 (이 창이 마우스를 다 받음) · 시계 멈춤 (territory_scene이 _map_scene을 봄) · 위아래 검은 띠.
## 대화창: 아래 가운데 이름표 + 대사 + [다음], 말하는 사람 큰 초상 (세바스 왼쪽 · 미라벨 오른쪽, 프로토타입은 도형 실루엣), 글자 한 자씩.
## 클릭 · Space · [다음] = 다음, Esc · [건너뛰기] = 끝 상태로 바로 (finished). 웹으로 치면 지도 위에 얹는 스크립트 재생 오버레이.

signal finished

const BAR_H: float = 56.0
const NAMES: Dictionary = {"sebas": "세바스", "mirabel": "미라벨"}
## 대화창 초상 일러스트 높이 · 대화창이 초상 반대쪽으로 비켜 서는 거리 (C-155)
const PORTRAIT_H: float = 330.0
const BOX_SHIFT: float = 150.0

var scene: Node
var data: CutsceneData
var step: int = -1
## 지금 단계가 끝났나 (걷기 · 기다리기 · 대사)
var _busy: bool = false
var _wait_left: float = 0.0
var _walk: Dictionary = {}
var _say: Dictionary = {}
var _shown: float = 0.0
var _caption: String = ""
var _tone: Color = Color(0, 0, 0, 0)
## 영지 지도에서 그리는 배우 · 소품 (지하실에선 CellarView가 그림)
var _actors: Dictionary = {}
var _props: Dictionary = {}
var _view: String = "territory"
var _done: bool = false
var next_button: Button
var skip_button: Button


func setup(p_scene: Node, p_data: CutsceneData) -> void:
	scene = p_scene
	data = p_data


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if size == Vector2.ZERO:
		size = get_viewport_rect().size
	mouse_filter = Control.MOUSE_FILTER_STOP
	skip_button = Button.new()
	skip_button.name = "CutsceneSkip"
	skip_button.text = "건너뛰기 (Esc)"
	skip_button.focus_mode = Control.FOCUS_NONE
	skip_button.position = Vector2(size.x - 150.0, 12.0)
	skip_button.pressed.connect(skip)
	add_child(skip_button)
	next_button = Button.new()
	next_button.name = "CutsceneNext"
	next_button.text = "다음"
	next_button.focus_mode = Control.FOCUS_NONE
	next_button.visible = false
	next_button.pressed.connect(_advance_say)
	add_child(next_button)
	_next()


func _gui_input(event: InputEvent) -> void:
	var click := event as InputEventMouseButton
	if click != null and click.pressed and click.button_index == MOUSE_BUTTON_LEFT:
		_advance_say()
		accept_event()


func _input(event: InputEvent) -> void:
	if event.is_echo() or not event.is_pressed():
		return
	if event.is_action_pressed("ui_cancel"):
		skip()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("ui_accept") or (event is InputEventKey and (event as InputEventKey).keycode == KEY_SPACE):
		_advance_say()
		get_viewport().set_input_as_handled()


## 끝 상태로 바로 (연구대 놓임 · 지하실 지도). 화면 쪽 정리는 finished를 받은 territory_scene이
func skip() -> void:
	if _done:
		return
	_done = true
	if _view != "cellar":
		scene.cutscene_view("cellar")
	finished.emit()


func _process(delta: float) -> void:
	if _done:
		return
	if not _walk.is_empty():
		var a: Dictionary = _actor_dict(String(_walk.id))
		var at: Vector2 = a.cell
		var to: Vector2 = _walk.to
		var stepped: Vector2 = at.move_toward(to, data.walk_speed * delta)
		a.cell = stepped
		if _view == "territory":
			scene._grid.focus_cell(stepped)
		if stepped.distance_to(to) < 0.01:
			_walk = {}
			_busy = false
	if _wait_left > 0.0:
		_wait_left -= delta
		if _wait_left <= 0.0:
			_busy = false
	if not _say.is_empty():
		_shown += delta * data.chars_per_second
	queue_redraw()
	while not _busy and not _done:
		_next()


## 다음 단계를 시작 (바로 끝나는 단계면 _busy = false 그대로)
func _next() -> void:
	step += 1
	if step >= data.steps.size():
		_done = true
		finished.emit()
		return
	var s: Dictionary = data.steps[step]
	var cellar: CellarView = scene._cellar
	match String(s.do):
		"tone":
			_tone = s.color as Color
		"caption":
			_caption = String(s.text)
		"hide_people":
			scene._people.visible = false
		"show_people":
			scene._people.visible = true
		"prop":
			if s.has("at"):
				_props[String(s.id)] = _cell(s.at as Vector2)
			else:
				_props.erase(String(s.id))
		"actor":
			_actor_dict(String(s.id))
			var a: Dictionary = _actor_dict(String(s.id))
			a.cell = _cell(s.at as Vector2)
			a.carry = bool(s.get("carry", false))
		"carry":
			_actor_dict(String(s.id)).carry = bool(s.on)
		"camera":
			if _view == "territory":
				scene._grid.focus_cell(_cell(s.at as Vector2))
		"walk":
			_walk = {"id": String(s.id), "to": _cell(s.to as Vector2)}
			_busy = true
		"say":
			_say = {"who": String(s.who), "text": String(s.text), "face": Portraits.face_of(String(s.who), String(s.get("portrait", "")))}
			_shown = 0.0
			next_button.visible = true
			_busy = true
		"view":
			_view = String(s.to)
			_actors.clear()
			_props.clear()
			scene.cutscene_view(_view)
			if _view == "cellar":
				cellar.actors.clear()
		"coffin":
			cellar.props["coffin"] = s.at as Vector2
		"lid":
			cellar.props["lid_t"] = 0.0
			var tw := create_tween()
			tw.tween_method(func(v: float) -> void: cellar.props["lid_t"] = v, 0.0, 1.0, float(s.sec))
			tw.tween_callback(func() -> void:
				cellar.props.clear()
				cellar.show_desk = true)
			_wait_left = float(s.sec)
			_busy = true
		"wait":
			_wait_left = float(s.sec)
			_busy = true
	if _view == "cellar":
		cellar.tone = _tone


## 대화창: 글자가 다 안 나왔으면 다 보이고, 다 나왔으면 다음
func _advance_say() -> void:
	if _say.is_empty():
		return
	if _shown < String(_say.text).length():
		_shown = String(_say.text).length()
		return
	_say = {}
	next_button.visible = false
	_busy = false


## 배우 칸 (영지 = 영주 집 가운데에서 떨어진 칸)
func _cell(at: Vector2) -> Vector2:
	if _view == "territory":
		return scene._t.castle_center() + at
	return at


## 배우 사전: 지하실이면 CellarView의 것 (같은 그림 순서), 영지면 여기 것
func _actor_dict(id: String) -> Dictionary:
	var pool: Dictionary = scene._cellar.actors if _view == "cellar" else _actors
	if not pool.has(id):
		pool[id] = {"cell": Vector2.ZERO, "carry": false}
	return pool[id]


func _draw() -> void:
	var view: Vector2 = size
	if _view == "territory":
		var grid: Control = scene._grid
		var cs: float = grid.cell_size()
		if _props.has("cart"):
			var p: Vector2 = grid.cell_to_screen(_props.cart as Vector2)
			draw_rect(Rect2(p + Vector2(-cs * 0.8, -cs * 0.5), Vector2(cs * 1.6, cs * 0.7)), Color(0.4, 0.27, 0.15))
			draw_circle(p + Vector2(-cs * 0.5, cs * 0.25), cs * 0.22, Color(0.2, 0.14, 0.08))
			draw_circle(p + Vector2(cs * 0.5, cs * 0.25), cs * 0.22, Color(0.2, 0.14, 0.08))
		for id: String in _actors:
			var a: Dictionary = _actors[id]
			var at: Vector2 = grid.cell_to_screen(a.cell as Vector2)
			var coat: Color = Color(0.35, 0.08, 0.14) if id == "mirabel" else Color(0.12, 0.12, 0.16)
			draw_rect(Rect2(at + Vector2(-cs * 0.2, -cs * 0.45), Vector2(cs * 0.4, cs * 0.5)), coat)
			draw_circle(at + Vector2(0, -cs * 0.6), cs * 0.16, Color(0.85, 0.82, 0.78))
			if bool(a.carry):
				draw_rect(Rect2(at + Vector2(-cs * 0.5, -cs * 0.95), Vector2(cs, cs * 0.3)), Color(0.55, 0.52, 0.48))
		if _tone.a > 0.0:
			draw_rect(Rect2(Vector2.ZERO, view), _tone)
	draw_rect(Rect2(0, 0, view.x, BAR_H), Color.BLACK)
	draw_rect(Rect2(0, view.y - BAR_H, view.x, BAR_H), Color.BLACK)
	var font: Font = ThemeDB.fallback_font
	if _caption != "":
		var w: float = font.get_string_size(_caption, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x
		draw_string(font, Vector2((view.x - w) / 2.0, BAR_H + 34.0), _caption, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(0.85, 0.9, 1.0))
	if _say.is_empty():
		return
	var left: bool = Portraits.on_left(String(_say.who))  # 세바스 왼쪽 · 미라벨 오른쪽 (C-155)
	var tex: Texture2D = Portraits.texture(String(_say.get("face", "")))
	if tex != null:  # 가슴 위 일러스트 (바탕 투명), 아래 검은 띠 위에 섬
		var ph: float = PORTRAIT_H
		var pw: float = ph * float(tex.get_width()) / float(tex.get_height())
		var px: float = 10.0 if left else view.x - pw - 10.0
		draw_texture_rect(tex, Rect2(Vector2(px, view.y - BAR_H - ph), Vector2(pw, ph)), false)
	else:  # 그림이 없으면 도형
		var portrait := Rect2(Vector2(40.0 if left else view.x - 220.0, view.y - BAR_H - 300.0), Vector2(180, 300))
		var body: Color = Color(0.35, 0.08, 0.14) if not left else Color(0.12, 0.12, 0.16)
		draw_rect(Rect2(portrait.position + Vector2(20, 110), Vector2(140, 190)), body)
		draw_circle(portrait.position + Vector2(90, 70), 52.0, Color(0.85, 0.82, 0.78))
	var box := Rect2(Vector2(view.x * 0.5 - 300.0 + (BOX_SHIFT if left else -BOX_SHIFT), view.y - BAR_H - 150.0), Vector2(600, 130))
	draw_rect(box, Color(0.06, 0.05, 0.08, 0.95))
	draw_rect(box, Color(1.0, 0.82, 0.3), false, 1.0)
	draw_string(font, box.position + Vector2(16, 28), String(NAMES.get(_say.who, _say.who)), HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(1.0, 0.82, 0.3))
	var text: String = String(_say.text).substr(0, int(_shown))
	draw_multiline_string(font, box.position + Vector2(16, 58), text, HORIZONTAL_ALIGNMENT_LEFT, box.size.x - 32.0, 16, -1, Color(0.95, 0.93, 0.9))
	next_button.position = box.end - Vector2(70, 40)
