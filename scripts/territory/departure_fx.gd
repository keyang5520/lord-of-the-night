class_name DepartureFx
extends Control
## 밤 출정 연출 (C-210): 파티가 흙길을 따라 이정표 · 횃불을 지나 어두운 숲으로 걸어 들어가고 화면이 어두워짐 → finished (밤 지도로).
## 클릭 · Space · Esc = 바로 끝.

signal finished

## 걷는 속도 (칸/초) · 갈림길 몇 칸 앞에서 시작 · 숲으로 몇 칸 들어가나 · 앞뒤 사이 (칸)
const SPEED: float = 3.6
const BEFORE: float = 6.0
const INTO: float = 8.0
const GAP: float = 1.35
const ZOOM: float = 48.0
## 끝나기 전 이만큼 동안 화면이 까매짐 (초)
const BLACK_SECONDS: float = 1.3
const STAND_INS: Array[String] = ["guard", "smith", "weaver", "herbwife", "farmer"]
## 걷는 그림 한 장 (초, C-230)
const STEP_SECONDS: float = 0.15
## 화면 테스트: 연출 없이 바로 출발
static var skip_all: bool = false

var scene: TerritoryScene
var party: PackedStringArray = []
var _t: float = 0.0
var _cross: Rect2i
var _done: bool = false


func setup(p_scene: TerritoryScene, ids: PackedStringArray) -> void:
	scene = p_scene
	party = ids
	_cross = scene.terr.map.portal_rect()


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	scene.grid_view.zoom_px = ZOOM
	_look()


func length() -> float:
	return (BEFORE + _cross.size.y + INTO) / SPEED


func _look() -> void:
	var y: float = _cross.position.y - BEFORE * 0.4 + minf(_t * SPEED * 0.35, 4.0)
	scene.grid_view.focus_cell(Vector2(_cross.get_center().x, y))


func _process(delta: float) -> void:
	if _done:
		return
	_t += delta
	_look()
	queue_redraw()
	if _t >= length():
		_end()


func _end() -> void:
	if _done:
		return
	_done = true
	queue_redraw()
	finished.emit()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.is_pressed():
		accept_event()
		_end()


func _input(event: InputEvent) -> void:
	if event.is_pressed() and not event.is_echo() and (event.is_action_pressed("ui_cancel") or event.is_action_pressed("ui_accept")):
		get_viewport().set_input_as_handled()
		_end()


func _draw() -> void:
	var grid: GridView = scene.grid_view
	var cs: float = grid.cell_size()
	var px: float = cs / 16.0
	var sky: Color = scene.grid_view.modulate
	for i in range(party.size() - 1, -1, -1):
		var walked: float = _t * SPEED - i * GAP
		var cell := Vector2(_cross.end.x - 1.4 + (0.3 if i % 2 == 1 else 0.0), _cross.position.y - BEFORE + walked)
		var deep: float = clampf((cell.y - _cross.end.y - 1.0) / (INTO - 2.0), 0.0, 1.0)  # 숲에 들어갈수록 어둠에 묻힘
		var near: float = clampf(1.0 - absf(cell.y - _cross.get_center().y) / 4.0, 0.0, 1.0)  # 횃불 곁에선 밝음
		var tint: Color = sky.lerp(Color(1.0, 0.86, 0.68), 0.25 + 0.6 * near) * (1.0 - deep)
		tint.a = 1.0 - deep * deep
		var at: Vector2 = grid.cell_to_screen(cell)
		draw_circle(at + Vector2(0, px), px * 5.0, Color(0, 0, 0, 0.25 * tint.a))
		var tex: Texture2D = _art(party[i])
		var sheet: Texture2D = PixelArt.walk_sheet(tex)
		if sheet != null:  # 네 방향 시트 (C-230): 앞모습 줄로 발을 바꿔 디디며 걸음 (화면 아래로), 들썩임 없음
			var cell_px: Vector2 = PixelArt.walk_cell(sheet)
			var body: Vector2 = cell_px * px
			var frame: int = [1, 0, 2, 0][int(maxf(walked, 0.0) / SPEED / STEP_SECONDS) % 4]
			draw_texture_rect_region(sheet, Rect2(at + Vector2(-body.x / 2.0, px * 2.0 - body.y), body), PixelArt.walk_region(PixelArt.Look.DOWN, frame, cell_px), tint)
		elif tex != null:
			var hop: float = absf(sin(walked * 4.0)) * px * 1.5
			var ts: Vector2 = Vector2(tex.get_size()) * px
			draw_texture_rect(tex, Rect2(at + Vector2(-ts.x / 2.0, px * 2.0 - ts.y - hop), ts), false, tint)
		else:
			draw_circle(at - Vector2(0, cs * 0.6), cs * 0.3, tint)
	DialogBox.draw_bars(self, size)
	var dark: float = 1.0 if _done else clampf((_t - (length() - BLACK_SECONDS)) / BLACK_SECONDS, 0.0, 1.0)
	if dark > 0.0:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.01, 0.01, 0.03, dark))


## 그 사람의 그림 (C-230): 미라벨 · 이름 있는 동료는 자기 그림, 이름 없는 동료 (옛 저장)는 직업이 같은 관리인 그림 (C-288). 그것도 없으면 영지민 그림 중 하나
func _art(id: String) -> Texture2D:
	if id == "lord":
		return PixelArt.character("lord")
	var run: RunState = scene.the_run
	var tex: Texture2D = PixelArt.hunter(run.hunter(id)) if run != null else null
	if tex == null:
		tex = PixelArt.unit(id)
	if tex == null:  # 이름 없는 동료 (옛 저장, C-288)
		tex = PixelArt.unit(Units.template_of(id))
	if tex == null:
		tex = PixelArt.character("residents/" + STAND_INS[absi(hash(id)) % STAND_INS.size()])
	return tex
