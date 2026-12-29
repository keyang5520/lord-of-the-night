class_name FirstGuide
extends CanvasLayer
## 처음 하는 일 안내 (C-061, screens.md ⑧-2). 웹으로 치면 전역 「투어 · 토스트」 서비스: 어느 화면이든
## GameState.first("first_battle", 고리, 다음 할 일)를 부르면, 안내를 켰고 처음이면
## ① 게임을 멈추고 (트리 일시정지 = 시계 · 전투 멈춤) 세바스 대화창 1~3마디 → ② 닫히면 다음 할 일 → ③ 고리 15초.
## 한 번에 하나: 대화창이 떠 있는 동안 온 안내는 줄을 서고, 앞의 것이 닫히면 (조건이 아직 맞으면) 다음 것.
## 대사 · 기본 고리는 data/territory/guide.tres의 first 묶음. 본 안내 id는 영지 데이터 guide_done (런 저장에 들어감).

const TABLE_PATH: String = "res://data/territory/guide.tres"
## 고리가 남는 초 (C-004 임시 값)
const RING_SECONDS: float = 15.0
## 고리 모양 (C-240 · C-316): 바깥 끝 = 대상에서 RING_OUT. 그 안에 어두운 테두리 · 금색 선 · 어두운 테두리 (흐려지지 않음)
const RING_OUT: float = 7.0
const RING_WIDTH: float = 4.0
const RING_EDGE: float = 1.5
const RING_DARK: Color = Color("1c0f1e")
## 밝기만 오감: 진한 금색 ↔ 밝은 금색 · 빠르기
const RING_LOW: Color = Color("ffb81c")
const RING_HIGH: Color = Color("ffe27a")
const RING_SPEED: float = 5.0
## 화살표 (C-316): 차지하는 자리 (통통 뛰는 폭까지) · 고리와의 틈 · 뛰는 폭
const ARROW_SIZE: Vector2 = Vector2(30.0, 36.0)
const ARROW_GAP: float = 2.0
const ARROW_HOP: float = 6.0
## 이 비율보다 길쭉하면 둥근 네모 · 그 모서리
const RING_LONG: float = 1.3
const RING_CORNER: float = 10.0

## 전역 상태 (GameState 오토로드). 오토로드가 만들 때 넣어 줌 — 이 스크립트는 GameState보다 먼저 컴파일돼 이름으로 못 부름
var state: GuideNotes

var table: GuideTable
## 줄: [{id, lines, ring, then, still}]
var _queue: Array[Dictionary] = []
## 앞의 대화 · 연출이 끝나기를 기다리는 말 (안내 줄보다 먼저): [{lines, ring, then, seconds, follow, clear_back, from, homeless}]
var _lines: Array[Dictionary] = []
var _dialog: SebasDialog
## 지금 고리: 화면 사각형을 주는 Callable 또는 노드 이름 · 남은 초
var _ring: Variant = null
var _ring_left: float = 0.0
## 고리를 누른 프레임 (C-276): 고리는 지도보다 먼저 지워지므로, 지도는 이 번호로 「방금 고리를 눌렀나」를 봄
var pressed_frame: int = -1
var _ring_total: float = RING_SECONDS
var _ring_scene: Node = null  # 고리를 띄운 화면: 화면이 바뀌면 고리도 끝
var _ring_follow: bool = false  # 켜져 있으면 고리 자리를 눌러도 안 끝남 (칩 → 카드로 옮겨 가는 고리, C-240)
var _pulse: float = 0.0
var _canvas: Control
## 둘레를 살짝 어둡게 하는 판 (고리 밑, C-316)
var _dim: RingDim
## 막아 둔 동안 (1일 꼭 따라가기 등) 처음 안내는 띄우지 않고 줄에서 기다림
var hold: Callable = Callable()
## 화면이 여는 대화창 · 장 제목 · 연출이 떠 있나: 그동안 고리는 안 보이고 남은 초도 멈춤 (C-270)
var cover: Callable = Callable()
## 고리 자리(노드 이름 또는 Callable)가 지금 안 보이는 곳인가 (큰 창 뒤 · 꼭 따라가기 중): 고리만 숨기고 남은 초도 멈춤. 안내가 뜨는 것은 안 막음
var behind: Callable = Callable()


func _init() -> void:
	layer = 40
	process_mode = Node.PROCESS_MODE_ALWAYS
	table = load(TABLE_PATH)
	_dim = RingDim.new()
	add_child(_dim)
	_canvas = Control.new()
	_canvas.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas.draw.connect(_draw_ring)
	add_child(_canvas)


func busy() -> bool:
	return is_instance_valid(_dialog)


## 처음 안내의 대사 (guide.tres first 묶음)
func entry(id: String) -> Dictionary:
	for e: Dictionary in table.first:
		if String(e.id) == id:
			return e
	return {}


## 줄에 넣음. 바로 띄우면 true (then은 대화창이 닫힌 뒤), 안 띄우면 (꺼짐 · 본 것 · 대사 없음) then을 바로 부르고 false.
## still: 줄에서 기다리다 차례가 왔을 때도 조건이 맞나 (없으면 늘 맞음)
func request(id: String, ring: Variant = null, then: Callable = Callable(), still: Callable = Callable()) -> bool:
	var e: Dictionary = entry(id)
	if e.is_empty() or not state.wants(id) or _queued(id):
		if not e.is_empty() and not state.is_on():
			state.mark(id)  # 꺼 둔 동안 해 버린 일: 나중에 켜도 안 뜸 (C-061 1장)
		if then.is_valid():
			then.call()
		return false
	var lines: Array[String] = []
	for line in e.get("lines", []):
		lines.append(String(line))
	if ring == null and String(e.get("ring", "")) != "":
		ring = String(e.ring)
	# 다른 창 앞에 뜨는 안내 (then이 있음)는 기다리지 않고 바로: 창을 여는 일이 막히면 안 됨
	if then.is_valid() or (not busy() and not _held()):
		state.mark(id)
		_open(lines, ring, then)
		return true
	_queue.append({"id": id, "lines": lines, "ring": ring, "then": then, "still": still, "scene": weakref(get_tree().current_scene), "homeless": get_tree().current_scene == null})
	return true


## 안내가 아닌 세바스 말 (1일 꼭 따라가기 단계): 본 것 표시 없이 대화창만
## 서장 단계 줄을 눌렀을 때 (C-139): 대화창 → 닫히면 고리 15초
## seconds: 고리가 남는 초 (밤으로 가는 갈림길처럼 꼭 찾아야 하는 곳은 길게)
## follow: 고리 자리를 눌러도 끝나지 않고 남은 시간만 처음으로 (자리 크기가 0이 되면 끝, C-240)
func say_ring(lines: Array[String], ring: Variant, seconds: float = RING_SECONDS, follow: bool = false) -> void:
	_open(lines, ring, Callable(), seconds, follow)


## 말 없이 고리만 (방금 연 창 안의 단추 등). 값은 say_ring과 같음
func point(ring: Variant, seconds: float = RING_SECONDS, follow: bool = false) -> void:
	if state.test_auto or not state.is_on():
		return
	_set_ring(ring, seconds, follow, get_tree().current_scene)


func _set_ring(ring: Variant, seconds: float, follow: bool, on_scene: Node) -> void:
	_ring = ring
	_ring_follow = follow
	_ring_left = seconds
	_ring_total = seconds
	_ring_scene = on_scene  # 화면이 바뀌면 고리도 끝
	_dim.restart()


## 고리가 떠 있나
func ringing() -> bool:
	return _ring != null


## 줄에서 기다리는 안내가 있나 (C-231)
func waiting() -> bool:
	return not _queue.is_empty() or not _lines.is_empty()


## 이 이름을 가리키는 고리만 끔 (버튼 대신 키로 그 창을 열었을 때)
func stop_ring_at(node_name: String) -> void:
	if _ring is String and String(_ring) == node_name:
		_ring = null
		_dim.follow(Rect2(), 0.0, true)


## 고리만 끔 (연출을 시작할 때, C-231). 기다리던 안내는 그대로 (clear()는 줄까지 비움)
func stop_ring() -> void:
	_ring = null


func _ring_alive() -> bool:
	return is_instance_valid(_ring_scene) and _ring_scene == get_tree().current_scene


func say(lines: Array[String], then: Callable = Callable()) -> void:
	_open(lines, null, then)


## 뒤 화면을 어둡게 누르지 않고 말함 (밤 지도가 자리를 보여 주며 말할 때, C-267)
func say_over(line: String, then: Callable = Callable()) -> void:
	_open([line] as Array[String], null, then, RING_SECONDS, false, true)


func _queued(id: String) -> bool:
	return _queue.any(func(q: Dictionary) -> bool: return q.id == id)


## 고리를 지금 숨기나
func covered() -> bool:
	return _cut() or _ring != null and behind.is_valid() and bool(behind.call(_ring))


func _cut() -> bool:
	return cover.is_valid() and bool(cover.call())


func _held() -> bool:
	return _cut() or hold.is_valid() and bool(hold.call())


func _open(lines: Array[String], ring: Variant, then: Callable, seconds: float = RING_SECONDS, follow: bool = false, clear_back: bool = false) -> void:
	if state.test_auto:  # 테스트 자동 (C-177, F9): 대화창 없이 (멈추지 않게) 다음 일만
		if then.is_valid():
			then.call()
		return
	if busy() or covered():  # 앞의 대화 · 연출이 아직 떠 있음: 겹치지도 지우지도 않고 차례를 기다림
		_lines.append({"lines": lines, "ring": ring, "then": then, "seconds": seconds, "follow": follow, "clear_back": clear_back,
			"from": weakref(get_tree().current_scene), "homeless": get_tree().current_scene == null})
		return
	_ring = null
	_dialog = SebasDialog.new()
	_dialog.corner_text = "안내 그만 보기"
	_dialog.setup(lines)
	_dialog.see_through = clear_back
	var dialog: SebasDialog = _dialog
	var from: WeakRef = weakref(get_tree().current_scene)  # 대화창이 떠 있는 동안 화면이 바뀔 수 있음
	var homeless: bool = get_tree().current_scene == null
	dialog.chosen.connect(func(choice: String) -> void:
		dialog.queue_free()
		if _dialog == dialog:
			_dialog = null
		get_tree().paused = false
		if choice == "corner":
			state.set_on(false)
			_queue.clear()
		elif ring != null:
			_set_ring(ring, seconds, follow, from.get_ref() as Node)
		if then.is_valid() and (homeless or from.get_ref() != null):  # 부른 화면이 닫혔으면 이을 일도 없음
			then.call()
		_next())
	add_child(dialog)
	get_tree().paused = true


## 줄의 다음 것 (조건이 아직 맞는 것만)
func _next() -> void:
	while not _lines.is_empty() and not busy() and not covered():
		var l: Dictionary = _lines.pop_front()
		if bool(l.homeless) or (l.from as WeakRef).get_ref() == get_tree().current_scene:  # 부른 화면이 이미 닫혔으면 버림
			_open(l.lines, l.ring, l.then, l.seconds, l.follow, l.clear_back)
	while not _queue.is_empty() and not busy() and not _held():
		var q: Dictionary = _queue.pop_front()
		if not state.wants(String(q.id)):
			continue
		if q.ring is Callable and (q.scene as WeakRef).get_ref() != get_tree().current_scene:  # 가리킬 화면이 이미 바뀜: 지금 띄우면 늦음 (다음 기회에)
			continue
		var still: Callable = q.still
		if not bool(q.homeless) and (q.scene as WeakRef).get_ref() == null and still.is_valid():  # 물어볼 화면이 닫힘
			continue
		if still.is_valid() and not bool(still.call()):
			continue
		state.mark(String(q.id))
		_open(q.lines, q.ring, q.then)
		return


## 줄을 비움 (장면이 바뀔 때: 영지 → 밤 지도 등)
func clear() -> void:
	_queue.clear()
	_lines.clear()
	_ring = null
	if busy():
		_dialog.queue_free()
		_dialog = null
		get_tree().paused = false


func _process(delta: float) -> void:
	_pulse += delta
	if waiting() and not busy():
		_next()
	if _ring is Callable and not _ring_alive():  # 고리를 준 화면이 닫힘 (밤 지도 → 전투)
		_ring = null
	if _ring != null and not covered():
		_ring_left -= delta
		if _ring_left <= 0.0 or ring_rect().size == Vector2.ZERO and _ring_left < _ring_total - 1.0:
			_ring = null
	var hidden: bool = covered() or busy()
	_dim.follow(Rect2() if hidden else ring_rect(), delta, hidden)
	_canvas.queue_redraw()


## 고리를 누르면 (그 일을 했음) 사라짐. 입력은 막지 않음
func _input(event: InputEvent) -> void:
	if _ring != null and not covered() and event is InputEventMouseButton and event.is_pressed() and ring_rect().grow(8.0).has_point((event as InputEventMouse).position):
		pressed_frame = Engine.get_process_frames()
		if _ring_follow:
			_ring_left = _ring_total
			_dim.restart()
		else:
			_ring = null


## 지금 고리 자리 (화면 좌표). 노드 이름이면 지금 화면에서 보이는 그 이름의 노드
func ring_rect() -> Rect2:
	if _ring == null:
		return Rect2()
	if _ring is Callable:
		if not _ring_alive():
			return Rect2()
		var r: Variant = (_ring as Callable).call()
		return r if r is Rect2 else Rect2()
	var root: Node = get_tree().current_scene
	if root == null:
		return Rect2()
	for node in root.find_children(String(_ring), "Control", true, false):
		var c: Control = node
		if c.is_visible_in_tree() and not c.is_queued_for_deletion():
			return c.get_global_rect()
	return Rect2()


func _draw_ring() -> void:
	if covered():
		return
	var r: Rect2 = ring_rect()
	if r.size == Vector2.ZERO:
		return
	draw_ring(_canvas, r, _pulse)


## 길쭉한 대상 (긴 변이 짧은 변의 RING_LONG배 넘음) 또는 box면 둥근 네모, 아니면 동그라미
static func ring_is_box(r: Rect2, box: bool = false) -> bool:
	return box or maxf(r.size.x, r.size.y) > minf(r.size.x, r.size.y) * RING_LONG


## 고리 하나 (C-240 · C-316): 처음 안내 · 꼭 따라가기가 같이 씀. 크기는 안 바뀌고 밝기만 오가며, 화살표가 통통 뜀
## box = 목록의 줄 전체 (네모 고리, 화살표 없음) · lift = 대상 위에 이름표가 있을 때 화살표를 그만큼 더 띄움
static func draw_ring(canvas: CanvasItem, r: Rect2, pulse: float, box: bool = false, lift: float = 0.0) -> void:
	var color: Color = RING_LOW.lerp(RING_HIGH, 0.5 + 0.5 * sin(pulse * RING_SPEED))
	_ring_line(canvas, r, RING_OUT, RING_WIDTH + RING_EDGE * 2.0, RING_DARK, box)
	_ring_line(canvas, r, RING_OUT - RING_EDGE, RING_WIDTH, color, box)
	if not box:
		_draw_arrow(canvas, r, pulse, lift)


## 바깥 끝이 대상에서 out만큼 떨어진 굵기 width의 선
static func _ring_line(canvas: CanvasItem, r: Rect2, out: float, width: float, color: Color, box: bool) -> void:
	if ring_is_box(r, box):
		var style := StyleBoxFlat.new()
		style.draw_center = false
		style.border_color = color
		style.set_border_width_all(int(width))
		style.set_corner_radius_all(int(RING_CORNER))
		style.anti_aliasing = true
		canvas.draw_style_box(style, r.grow(out))
		return
	canvas.draw_arc(r.get_center(), maxf(r.size.x, r.size.y) / 2.0 + out - width / 2.0, 0, TAU, 64, color, width, true)


## 화살표 자리: 고리 위 (아래를 가리킴), 화면 위에 자리가 없으면 고리 아래 (위를 가리킴)
static func arrow_rect(r: Rect2, lift: float = 0.0) -> Rect2:
	var ring: Rect2 = ring_extent(r)
	var x: float = r.get_center().x - ARROW_SIZE.x / 2.0
	var y: float = ring.position.y - ARROW_GAP - lift - ARROW_SIZE.y
	return Rect2(Vector2(x, y if y >= 4.0 else ring.end.y + ARROW_GAP), ARROW_SIZE)


static func _draw_arrow(canvas: CanvasItem, r: Rect2, pulse: float, lift: float) -> void:
	var a: Rect2 = arrow_rect(r, lift)
	var down: bool = a.position.y < r.position.y
	var hop: float = ARROW_HOP * absf(sin(pulse * 4.0))
	var tip := Vector2(a.get_center().x, a.end.y - 2.0 - hop if down else a.position.y + 2.0 + hop)
	var side: float = -1.0 if down else 1.0
	var points := PackedVector2Array()
	for p: Vector2 in [Vector2(0, 0), Vector2(13, 14), Vector2(6, 14), Vector2(6, 27), Vector2(-6, 27), Vector2(-6, 14), Vector2(-13, 14)]:
		points.append(tip + Vector2(p.x, p.y * side))
	canvas.draw_colored_polygon(points, RING_LOW)
	var line: PackedVector2Array = points.duplicate()
	line.append_array([points[0], points[1]])
	canvas.draw_polyline(line, RING_DARK, 2.5, true)


## 고리가 그려지는 가장 큰 넓이 (말풍선이 피하는 자리). 화살표는 arrow_rect
static func ring_extent(r: Rect2, box: bool = false) -> Rect2:
	if ring_is_box(r, box):
		return r.grow(RING_OUT)
	var radius: float = maxf(r.size.x, r.size.y) / 2.0 + RING_OUT
	return Rect2(r.get_center() - Vector2(radius, radius), Vector2(radius, radius) * 2.0)
