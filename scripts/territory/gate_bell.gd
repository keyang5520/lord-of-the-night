class_name GateBell
extends RefCounted
## 갈림길 면접 종 (C-220): 면접 볼 사람이 오면 흔들리며 울리고, 누르면 면접이 시작됨. 여기는 흔들림 · 소리 · 이름표만 (언제 울릴지는 TerritoryScene._check_bell).
## 그림 = assets/pixel/td/objects/gate_bell_0 (가만히) · 1 (왼쪽) · 2 (오른쪽), tools/building_art/gate_bell.gd

const SOUND: String = "res://assets/audio/sfx/gate_bell.wav"
const RING_SECONDS: float = 1.7
const SWING_SECONDS: float = 0.21  # 한쪽으로 기우는 시간 (소리 0.42초 간격의 절반)

## 이미 알린 사람 수: 기다리는 사람이 이보다 늘면 다시 울림
var told: int = 0
var rings: int = 0
var _left: float = 0.0
var _player: AudioStreamPlayer


func ring(scene: TerritoryScene) -> void:
	rings += 1
	_left = RING_SECONDS
	if DisplayServer.get_name() == "headless" or GameSettings.now.sfx_volume <= 0.001 or not ResourceLoader.exists(SOUND):
		return
	if _player == null:
		_player = AudioStreamPlayer.new()
		_player.stream = load(SOUND)
		_player.process_mode = Node.PROCESS_MODE_ALWAYS  # 처음 안내가 게임을 멈춰도 끝까지 울림
		scene.add_child(_player)
	_player.volume_db = linear_to_db(GameSettings.now.sfx_volume)
	_player.play()


func ringing() -> bool:
	return _left > 0.0


## 흔들리는 동안 그림이 바뀔 때만 지도를 다시 그림
func tick(delta: float, grid: CanvasItem) -> void:
	if _left <= 0.0:
		return
	var before: int = frame()
	_left = maxf(_left - delta, 0.0)
	if frame() != before:
		grid.queue_redraw()


func frame() -> int:
	return 0 if _left <= 0.0 else 1 + int((RING_SECONDS - _left) / SWING_SECONDS) % 2


## 종 위에 떠 있는 「면접 n명」 (사람 층이 그림, 살짝 오르내림)
func draw_call_out(ci: CanvasItem, grid: GridView, t: TerritoryLogic, cs: float, time: float) -> void:
	var r: Rect2i = t.map.bell_rect()
	if r.size == Vector2i.ZERO:
		return
	var soon: bool = not t.gate.leaving_soon().is_empty()  # 곧 떠날 사람이 있으면 붉은 말풍선 (C-296)
	var text: String = "면접 %d명%s" % [t.gate.waiting(), " · 곧 떠남" if soon else ""]
	var paper: Color = CozyTheme.BAD if soon else Color("ffe08a")
	var font: Font = ThemeDB.fallback_font
	var w: float = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x + 12.0
	var foot: Vector2 = grid.cell_to_screen(Vector2(r.position.x + r.size.x / 2.0, r.end.y))
	var tip: Vector2 = (foot - Vector2(0, cs * 3.15 + 2.0 + 2.0 * sin(time * 4.0))).round()
	var box := Rect2(tip - Vector2(roundf(w / 2.0), 25), Vector2(w, 19))
	var ink := Color("4a2c22")
	ci.draw_rect(box.grow(1.0), ink)
	ci.draw_colored_polygon(PackedVector2Array([tip + Vector2(-6, -7), tip + Vector2(6, -7), tip + Vector2(0, 0)]), ink)
	ci.draw_rect(box, paper)
	ci.draw_colored_polygon(PackedVector2Array([tip + Vector2(-4, -7), tip + Vector2(4, -7), tip + Vector2(0, -2)]), paper)
	ci.draw_string(font, box.position + Vector2(6, 14), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color.WHITE if soon else ink)
