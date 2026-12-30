class_name OpeningCutscene
extends Control
## 그림 컷씬: 시작 전투 앞의 「손 인사」(START)와 뒤의 「도망」(ESCAPE). 웹으로 치면 전체 화면 슬라이드쇼.
## 그림 한 장마다 카메라 이동 · 등불의 깜박임 · 떠다니는 불티만 움직임. 가로를 화면 폭에 맞추고 위아래는 검은 띠, 대사는 아래 띠.
## 클릭 · Space · Enter = 다음 대사 (없으면 다음 그림), Esc · 「건너뛰기」 = 끝. 끝나면 finished.
## 순서 · 길이 · 대사는 data/text/opening_cutscene.json. 자리는 모두 그림에 대한 비율이라, 이름이 같은 더 큰 그림으로 바꿔도 됨.
##   art 그림 · seconds 길이 · zoom [처음, 끝] · look 다가가는 곳 · cut 어두워지지 않고 바로 바뀜 · end 끝에 물드는 색 (dark · red)
##   lines [{at, who, text}] · sounds [[이름, 초]] · stop 들어올 때 멎는 소리 · music 이 그림부터 흐를 곡 · shake · shake_to 흔들리는 동안 (초) · sparks 불티 수
##   glows [{at, size, sway 좌우로 흔들리는 도트, patch 같이 흔들릴 그림 조각, last 어두워진 뒤에도 남음}]

signal finished

## 테스트용: 새 게임의 연출 (「지하의 토빈」)을 다음 한 번 건너뜀 (OpeningFlow가 봄)
static var skip_next: bool = false

const FILE: String = "opening_cutscene"
const ART: String = "res://assets/cutscene/opening/%s.png"
const FADE: float = 0.4
const END_SECONDS: float = 2.0
const LINE_FADE: float = 0.25
## 이보다 이른 클릭은 안 받음 (앞 화면의 클릭이 이어져 넘어가지 않게)
const CLICK_AFTER: float = 0.3
## 대사 자리의 높이 (아래 검은 띠가 이보다 좁으면 그림 위에 겹침)
const TALK_H: float = 96.0
const SHAKE_DOTS: float = 1.2
const END_COLORS: Dictionary = {"dark": Color.BLACK, "red": Color("7a0c14")}
const LAMP := Color(1.0, 0.68, 0.32)
const LAMP_CORE := Color(1.0, 0.88, 0.58)
const SPARK := Color(1.0, 0.55, 0.2)

var shots: Array[Dictionary] = []
var index: int = -1
var time: float = 0.0
var sounds := SceneSounds.new()
var _art: Texture2D
var _glow: GradientTexture2D
var _heard: int = 0
var _done: bool = false


func _init(part: String) -> void:
	name = "OpeningCutscene"
	shots = GameText.rows(FILE, part)
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var fade := Gradient.new()
	fade.set_color(0, Color.WHITE)
	fade.set_color(1, Color(1, 1, 1, 0))
	_glow = GradientTexture2D.new()
	_glow.gradient = fade
	_glow.fill = GradientTexture2D.FILL_RADIAL
	_glow.fill_from = Vector2(0.5, 0.5)
	_glow.fill_to = Vector2(1.0, 0.5)


func _ready() -> void:
	add_child(sounds)
	add_child(GameTheme.skip_button("CutsceneSkip", skip))
	_show(0)


func _show(next: int) -> void:
	if next >= shots.size():
		skip()
		return
	index = next
	time = 0.0
	_heard = 0
	var shot: Dictionary = shots[index]
	_art = load(ART % String(shot.art)) as Texture2D
	for sound: String in shot.get("stop", []):
		sounds.stop(sound)
	if shot.has("music"):
		GameStore.now.music.hold(self, String(shot.music))
	queue_redraw()


## 지금 나오는 대사 ({} = 없음)
func line() -> Dictionary:
	var out: Dictionary = {}
	for row: Dictionary in shots[index].get("lines", []):
		if time >= float(row.at):
			out = row
	return out


## 다음 대사로, 없으면 다음 그림으로
func advance() -> void:
	if _done or time < CLICK_AFTER:
		return
	for row: Dictionary in shots[index].get("lines", []):
		if float(row.at) > time:
			time = float(row.at)
			return
	_show(index + 1)


func skip() -> void:
	if _done:
		return
	_done = true
	sounds.stop_all()
	finished.emit()


func _input(event: InputEvent) -> void:
	if _done or not event is InputEventKey:
		return
	get_viewport().set_input_as_handled()  # 컷씬 동안은 전투 키가 안 먹음
	if not event.is_pressed() or event.is_echo():
		return
	if event.is_action_pressed("ui_cancel"):
		skip()
	elif event.is_action_pressed("ui_accept"):
		advance()


func _gui_input(event: InputEvent) -> void:
	var click := event as InputEventMouseButton
	if click != null and click.pressed and click.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		advance()


func _process(delta: float) -> void:
	if _done:
		return
	time += delta
	var cues: Array = shots[index].get("sounds", [])
	while _heard < cues.size() and time >= float(cues[_heard][1]):
		sounds.play(String(cues[_heard][0]))
		_heard += 1
	if time >= float(shots[index].seconds):
		_show(index + 1)
	queue_redraw()


# ── 그리기 ────────────────────────────────────────────

## 그림이 놓이는 띠: 가로는 화면 폭, 세로는 그림 비율대로 가운데
func band() -> Rect2:
	var tall: float = minf(size.x * _art.get_height() / _art.get_width(), size.y)
	return Rect2(0.0, roundf((size.y - tall) / 2.0), size.x, roundf(tall))


## 지금 비추는 그림 조각 (그림 픽셀)
func _view(box: Rect2) -> Rect2:
	var shot: Dictionary = shots[index]
	var zoom: float = lerpf(float(shot.zoom[0]), float(shot.zoom[1]), smoothstep(0.0, 1.0, time / float(shot.seconds)))
	var whole: Vector2 = _art.get_size()
	var part := Vector2(whole.x, whole.x * box.size.y / box.size.x) / zoom
	var room: Vector2 = (whole - part).max(Vector2.ZERO)
	var at: Vector2 = room * Vector2(float(shot.look[0]), float(shot.look[1]))
	if shot.has("shake") and time >= float(shot.shake) and time < float(shot.get("shake_to", INF)):
		at += Vector2(sin(time * 7.3), absf(sin(time * 11.0)) * 2.0 - 1.0) * SHAKE_DOTS
	return Rect2(at.clamp(Vector2.ZERO, room), part)


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color.BLACK)
	if _art == null:
		return
	var shot: Dictionary = shots[index]
	var box: Rect2 = band()
	var view: Rect2 = _view(box)
	draw_texture_rect_region(_art, box, view)
	for glow: Dictionary in shot.get("glows", []):
		_draw_glow(glow, box, view)
	_draw_sparks(int(shot.get("sparks", 0)), box)
	var left: float = float(shot.seconds) - time
	if shot.has("end"):
		draw_rect(box, Color(END_COLORS[String(shot.end)] as Color, clampf(1.0 - left / END_SECONDS, 0.0, 1.0)))
	elif index + 1 < shots.size() and not bool(shots[index + 1].get("cut", false)):
		draw_rect(box, Color(Color.BLACK, clampf(1.0 - left / FADE, 0.0, 1.0)))
	if not bool(shot.get("cut", false)):
		draw_rect(box, Color(Color.BLACK, clampf(1.0 - time / FADE, 0.0, 1.0)))
	for glow: Dictionary in shot.get("glows", []):
		if bool(glow.get("last", false)) and left < END_SECONDS:
			_draw_glow(glow, box, view)
	draw_rect(Rect2(0.0, 0.0, size.x, box.position.y), Color.BLACK)  # 빛이 띠 밖으로 새지 않게
	draw_rect(Rect2(0.0, box.end.y, size.x, size.y - box.end.y), Color.BLACK)
	_draw_line(box)


func _draw_glow(glow: Dictionary, box: Rect2, view: Rect2) -> void:
	var dot: float = box.size.x / view.size.x
	var whole: Vector2 = _art.get_size()
	var spot: Vector2 = whole * Vector2(float(glow.at[0]), float(glow.at[1]))
	var at: Vector2 = box.position + (spot - view.position) * dot
	var sway: float = roundf(sin(time * 2.6) * float(glow.get("sway", 0.0))) * dot
	if glow.has("patch"):  # 그림 속의 불빛도 같이 흔들림
		var piece: Vector2 = whole * Vector2(float(glow.patch[0]), float(glow.patch[1]))
		draw_texture_rect_region(_art, Rect2(at - piece * dot / 2.0 + Vector2(sway, 0.0), piece * dot), Rect2(spot - piece / 2.0, piece))
	at.x += sway
	var flicker: float = 0.8 + 0.12 * sin(time * 9.0 + spot.x) + 0.08 * sin(time * 23.0 + spot.y)
	var wide: float = float(glow.size) * box.size.y * (0.94 + 0.06 * flicker)
	draw_texture_rect(_glow, Rect2(at - Vector2(wide, wide) / 2.0, Vector2(wide, wide)), false, Color(LAMP, 0.42 * flicker))
	if bool(glow.get("last", false)):
		draw_rect(Rect2(at - Vector2(1.0, 1.5) * dot, Vector2(2.0, 3.0) * dot), LAMP_CORE)


func _draw_sparks(count: int, box: Rect2) -> void:
	var dot: float = maxf(roundf(box.size.x / _art.get_width()), 1.0)
	for i in count:
		var seed_x: float = fmod(i * 0.618, 1.0)
		var rise: float = fmod(time * (0.09 + 0.07 * fmod(i * 0.37, 1.0)) + i * 0.273, 1.0)
		var at := Vector2(seed_x + 0.02 * sin(time * 1.7 + i), 1.0 - rise) * box.size + box.position
		draw_rect(Rect2((at / dot).floor() * dot, Vector2(dot, dot)), Color(SPARK, (1.0 - rise) * (0.55 + 0.45 * sin(time * 8.0 + i * 2.0))))


func _draw_line(box: Rect2) -> void:
	var now: Dictionary = line()
	if now.is_empty():
		return
	var shine: float = clampf((time - float(now.at)) / LINE_FADE, 0.0, 1.0)
	var top: float = minf(box.end.y, size.y - TALK_H) + 14.0
	DarkHud.text_px(self, Vector2(size.x / 2.0, top), String(now.who), Color(DarkHud.GOLD, shine), "s", 0)
	DarkHud.text_px(self, Vector2(size.x / 2.0, top + 26.0), "「%s」" % now.text, Color(DarkHud.INK, shine), "t", 0)
