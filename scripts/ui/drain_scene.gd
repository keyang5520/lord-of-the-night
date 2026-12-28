class_name DrainScene
extends Control
## 포로 피 뽑기 컷신 (C-314): 화면 가득 잉크 그림 20장 (1920 × 1080, assets/cutscene/drain/00 ~ 19.jpg). 글은 없음.
## 세바스가 칼을 듦 → 겁에 질린 포로 얼굴 (정면) → 비명. 처음 = 칼을 올리는 것부터 · 마지막 = 비명이 끊기고 어두워짐.
## 넘기기: 클릭 · Space · Enter · Esc 한 번이면 바로 끝. 웹으로 치면 그림 몇 장을 확대하며 넘기는 모달.

signal finished

const PATH: String = "res://assets/cutscene/drain/%02d.jpg"
const PICTURE := Vector2(1920, 1080)
## 묶음: [첫 장, 장 수, 한 장 초, 되풀이, 처음 확대, 끝 확대]
const RAISE: Array = [0, 4, 0.11, 1, 1.03, 1.03]   # 칼을 들어 올림
const GLINT: Array = [4, 4, 0.15, 1, 1.03, 1.08]   # 날을 따라 빛이 지나감
const FEAR: Array = [8, 4, 0.14, 2, 1.03, 1.14]    # 겁에 질린 얼굴로 천천히 다가감
const SCREAM: Array = [12, 5, 0.12, 1, 1.18, 1.06] # 비명, 피가 튐
const LAST: Array = [17, 3, 0.3, 1, 1.06, 1.04]    # 비명이 끊기고 어두워짐
## 머무는 동안 비명 끝 두 장을 번갈아 (떨림)
const SHIVER: Array = [15, 2, 0.1]
const FADE_IN: float = 0.2
const FADE_OUT: float = 0.35
## 다 나온 뒤 머무는 초
const HOLD: float = 0.9
## 비명 때 화면이 흔들리는 크기 (그림 점)와 잦아드는 초
const SHAKE: float = 22.0
const SHAKE_TIME: float = 0.7

## [장 번호, 끝나는 초, 확대]
var _plan: Array = []
var _t: float = 0.0
var _length: float = 0.0
## 피 소리를 낼 때 (초) → 낸 것은 지움
var _blood_at: Array[float] = []
var _scream_at: float = 0.0
## 어두워지기 시작하는 초 (마지막이 아니면 -1)
var _dark_at: float = -1.0
var _player: AudioStreamPlayer


func setup(info: Dictionary) -> void:
	name = "DrainScene"
	var parts: Array = [GLINT, FEAR, SCREAM]
	if bool(info.get("first", false)):
		parts = [RAISE, GLINT, FEAR, SCREAM]
	if bool(info.get("dead", false)):
		parts.append(LAST)
	var at: float = 0.0
	for part: Array in parts:
		if part == SCREAM:
			_scream_at = at
			_blood_at.append(at + float(part[2]))
		if part == LAST:
			_dark_at = at
		var steps: int = int(part[1]) * int(part[3])
		for i in steps:
			at += float(part[2])
			_plan.append([int(part[0]) + i % int(part[1]), at, lerpf(float(part[4]), float(part[5]), float(i) / maxi(1, steps - 1))])
	_length = at + HOLD


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	clip_contents = true
	for p: Array in _plan:   # 뒤에서 미리 읽어 둠 (누른 순간 멈칫하지 않게)
		ResourceLoader.load_threaded_request(PATH % int(p[0]))
	if DisplayServer.get_name() != "headless":
		_player = AudioStreamPlayer.new()
		_player.stream = load("res://assets/audio/sfx/blood_drain.wav")
		_player.pitch_scale = 0.6
		add_child(_player)


func _process(delta: float) -> void:
	_t += delta
	while not _blood_at.is_empty() and _t >= _blood_at[0]:
		_blood_at.pop_front()
		var volume: float = get_node("/root/GameState").sfx_volume  # 이름으로 바로 쓰면 이 클래스를 쓰는 --script 테스트가 못 읽음
		if _player != null and volume > 0.001:
			_player.volume_db = linear_to_db(volume) - 8.0
			_player.play()
	if _t >= _length:
		close()
	queue_redraw()


## 지금 보일 장
func frame() -> int:
	for p: Array in _plan:
		if _t < float(p[1]):
			return int(p[0])
	var end: int = int(_plan[-1][0])
	if end >= int(LAST[0]):
		return end
	return int(SHIVER[0]) + int(_t / float(SHIVER[2])) % int(SHIVER[1])


## 지금 확대 (다음 장 확대까지 고르게 이어서 끊겨 보이지 않게)
func zoom() -> float:
	var from: float = 0.0
	for i in _plan.size():
		var to: float = float(_plan[i][1])
		if _t < to:
			var next: float = float(_plan[i][2])
			if i + 1 < _plan.size() and int(_plan[i + 1][0]) / 4 == int(_plan[i][0]) / 4:
				next = float(_plan[i + 1][2])
			return lerpf(float(_plan[i][2]), next, (_t - from) / (to - from))
		from = to
	return float(_plan[-1][2])


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color.BLACK)
	var k: float = minf(size.x / PICTURE.x, size.y / PICTURE.y)
	var off: Vector2 = ((size - PICTURE * k) / 2.0).round()
	var light: float = clampf(minf(_t / FADE_IN, (_length - _t) / FADE_OUT), 0.0, 1.0)
	if _dark_at >= 0.0 and _t > _dark_at:
		light *= lerpf(1.0, 0.15, clampf((_t - _dark_at) / (_length - _dark_at - FADE_OUT), 0.0, 1.0))
	var part: Vector2 = PICTURE / zoom()
	var room: Vector2 = (PICTURE - part) / 2.0
	var shake: float = SHAKE * clampf(1.0 - (_t - _scream_at) / SHAKE_TIME, 0.0, 1.0) if _t >= _scream_at else 0.0
	var move := Vector2(sin(_t * 71.0), cos(_t * 59.0)) * shake
	var picture: Texture2D = load(PATH % frame())
	draw_texture_rect_region(picture, Rect2(off, PICTURE * k), Rect2(room + move.clamp(-room, room), part), Color(light, light, light))
	var spot: Vector2 = off + Vector2(PICTURE.x * k - 200.0, 1050.0 * k)
	var letter: int = roundi(24.0 * k)
	draw_string_outline(ThemeDB.fallback_font, spot, "건너뛰기  Space", HORIZONTAL_ALIGNMENT_RIGHT, 184.0, letter, 4, Color(0, 0, 0, 0.8))
	draw_string(ThemeDB.fallback_font, spot, "건너뛰기  Space", HORIZONTAL_ALIGNMENT_RIGHT, 184.0, letter, Color(MoonTheme.INK3, 0.9))


func _gui_input(event: InputEvent) -> void:
	var click := event as InputEventMouseButton
	if click != null and click.pressed and click.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		close()


## 컷신이 떠 있는 동안 키는 모두 여기서 먹음 (뒤 화면의 단축키가 안 눌리게)
func _input(event: InputEvent) -> void:
	if not event is InputEventKey and not event is InputEventJoypadButton:
		return
	get_viewport().set_input_as_handled()
	if event.is_pressed() and not event.is_echo() and (event.is_action("ui_accept") or event.is_action("ui_cancel")):
		close()


func close() -> void:
	if is_queued_for_deletion():
		return
	finished.emit()
	queue_free()
