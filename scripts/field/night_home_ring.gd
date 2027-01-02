class_name NightHomeRing
extends CanvasLayer
## 확인 창이 떠 있는 동안 [귀환] 단추 둘레에 뛰는 금색 고리: 「못 돌아옵니다」를 물을 때 어디로 돌아가는지 눈으로 알림.
## 확인 창 (layer 90)보다 위에 그리고, 창이 닫히면 저절로 사라짐. 누르기는 받지 않음.

const GOLD: Color = Color("ffe08a")
const BEAT: float = 1.1

var _spot: Callable
var _clock: float = 0.0
var _canvas := Control.new()


## spot: 단추의 화면 칸 (Rect2)을 돌려주는 함수
static func over(host: Node, spot: Callable) -> NightHomeRing:
	var ring := NightHomeRing.new()
	ring.name = "HomeRing"
	ring._spot = spot
	host.add_child(ring)
	return ring


func _init() -> void:
	layer = 91
	process_mode = Node.PROCESS_MODE_ALWAYS
	_canvas.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas.draw.connect(_paint)
	add_child(_canvas)


func _process(delta: float) -> void:
	if not ConfirmBox.is_open() or not _spot.is_valid():
		queue_free()
		return
	_clock = fmod(_clock + delta, BEAT)
	_canvas.queue_redraw()


func _paint() -> void:
	if not _spot.is_valid():
		return
	var box: Rect2 = _spot.call()
	var mid: Vector2 = box.get_center()
	var r: float = maxf(box.size.x, box.size.y) / 2.0 + 8.0
	var beat: float = _clock / BEAT
	_canvas.draw_circle(mid, r, Color(GOLD, 0.16))
	_canvas.draw_arc(mid, r, 0.0, TAU, 48, GOLD, 4.0, true)
	_canvas.draw_arc(mid, r + beat * 26.0, 0.0, TAU, 48, Color(GOLD, 1.0 - beat), 3.0, true)
	var tip: Vector2 = mid + Vector2(-r - 12.0 - 6.0 * absf(beat - 0.5), 0.0)  # 왼쪽에서 단추를 가리키는 화살표
	_canvas.draw_colored_polygon(PackedVector2Array([tip, tip + Vector2(-20, -13), tip + Vector2(-20, 13)]), GOLD)
