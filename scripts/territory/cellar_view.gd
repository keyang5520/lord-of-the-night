class_name CellarView
extends Control
## 지하실 지도 (C-154, territory.md 「지하실 지도」): 영주 집 아래 16 × 10칸 탑뷰. 영지 지도 (GridView)와 같은 공식 (MapGrid) ·
## 휠 확대 · 오른쪽 / 가운데 끌기 이동. 짓기 없음 · 영지민 없음. 놓인 것: 계단 (영지로) · 감옥 · 연구대 + 세바스 · 무너진 벽 (치우면 서가 · 작업대) ·
## 뱀파이어 시설 3개 (피 항아리 · 피의 제단 · 소각로, 「피」 연구가 끝나면 정해진 자리에, C-201).
## 웹에 빗대면: 영지 지도와 같은 페이지 안에서 바꿔 끼우는 다른 「뷰 컴포넌트」 (상태는 같은 스토어 = TerritoryLogic).
## 그림은 도트 (2026-12-23, assets/pixel/cellar/, 만드는 곳 tools/building_art/cellar.gd): 칸 하나 = 그림 32px, 그림 아래 끝 = 발자리 아래 끝.
## 층 (아래 → 위): 이 노드 (방 · 물건 · 사람) → _dark (어둠 · 불빛 셰이더) → _glow_layer (불 · 물약처럼 빛나는 색) → _top (배지 · 외곽선 · 막대). 연출 (MapCutscene)이 쓰는 배우 · 소품 칸도 여기서 그림.

## 누른 시설: "stairs" · "jail" · "desk" · "wall" · "jar" · "altar" · "ash"
signal object_pressed(id: String)

const W: int = 16
const H: int = 10
const ZOOMS: Array[float] = [32.0, 48.0, 64.0]
## 시설 자리 (칸 사각형, 고정). wall = 무너진 벽 (옆방과 막힌 칸) · shelf · bench = 2레벨 가구
const SPOTS: Dictionary = {
	"stairs": Rect2i(1, 1, 2, 2), "jail": Rect2i(1, 5, 3, 4), "desk": Rect2i(5, 3, 3, 2),
	"wall": Rect2i(10, 4, 1, 2), "shelf": Rect2i(11, 1, 4, 1), "bench": Rect2i(12, 5, 2, 2),
	"jar": Rect2i(5, 7, 2, 2), "altar": Rect2i(8, 7, 2, 2), "ash": Rect2i(13, 3, 2, 2),
}
## 누를 수 있는 것 · 배지가 뜨는 것
const PRESS_IDS: Array[String] = ["stairs", "jail", "desk", "wall", "jar", "altar", "ash"]
const BADGE_IDS: Array[String] = ["jail", "desk", "jar", "altar", "ash"]
## 세바스 자리 (연구대 앞)
const SEBAS_CELL: Vector2 = Vector2(6.5, 5.6)
## 가운데 방과 옆방 사이 벽 줄 (x)
const SPLIT_X: int = 10
const TORCHES: Array[int] = [4, 8]
## 칸 하나 = 그림 32px, 불빛 색
const ART: float = 32.0
const WARM := Color(1.0, 0.62, 0.28)
const RED := Color(1.0, 0.25, 0.3)
const BLUE := Color(0.42, 0.6, 1.0)
const VIOLET := Color(0.62, 0.38, 1.0)
const MINT := Color(0.35, 1.0, 0.62)
## 꾸미기 (누를 수 없음): [그림, 칸 x (왼쪽), 발 y, 2레벨에만]
const DECOR: Array = [["crates", 3.37, 2.0, false], ["wine", 7.88, 2.0, false], ["crates", 11.1, 8.8, true]]
## 갇힌 사람이 서는 자리 (칸)
const JAIL_CELLS: Array[Vector2] = [Vector2(1.9, 7.5), Vector2(2.65, 6.95), Vector2(3.35, 7.55), Vector2(2.5, 8.3), Vector2(3.1, 8.4), Vector2(1.5, 8.4), Vector2(3.45, 6.75)]

var research: ResearchLogic
var castle: CastleLogic
var zoom_px: float = 48.0
var origin: Vector2 = Vector2.ZERO
## 고른 시설 (노란 외곽선이 남음, 예: 감옥 창이 열린 동안)
var selected: String = ""
var _hover: String = ""
var _drag_button: int = 0
var _fitted: bool = false
## 연출 (MapCutscene)용: 연구대를 그리나 (연출 전엔 빈 자리) · 연구대 세바스를 그리나 · 화면 톤 · 배우 · 소품
var show_desk: bool = true
var show_sebas: bool = true
var tone: Color = Color(0, 0, 0, 0)
## 배우: id → {cell: Vector2, carry: bool, …}. sebas · mirabel · tobin (나머지 값은 CutsceneData의 act)
var actors: Dictionary = {}
## 소품: "coffin" → 칸 (관 몸통) · lid_t (뚜껑이 책상으로 0 → 1) · "chains" → 칸 (바닥에 떨어진 사슬)
var props: Dictionary = {}
## 처음 나타난 가구 반짝임 (초)
var _glow: Dictionary = {}
## 각성 붉은 기둥 (제단 위, 남은 초, C-201)
var _pillar_left: float = 0.0
var _dark: Array[ColorRect] = []
var _glow_layer: Control
var _top: Control


## 층은 한 번만 만듦 (setup은 저장을 불러올 때 다시 불림)
func _init() -> void:
	var mul: Shader = load("res://scripts/territory/cellar_light.gdshader")
	var add := Shader.new()  # 같은 셰이더의 더하기 판 (횃불 둘레를 더 따뜻하게)
	add.code = mul.code.replace("blend_mul", "blend_add").replace("ADD = false", "ADD = true")
	for shader: Shader in [mul, add]:
		var rect := ColorRect.new()
		rect.material = ShaderMaterial.new()
		(rect.material as ShaderMaterial).shader = shader
		_dark.append(rect)
	_glow_layer = _layer(_draw_glow)
	_top = _layer(_draw_top)
	for c: Control in [_dark[0], _dark[1], _glow_layer, _top]:
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		add_child(c)


func setup(p_research: ResearchLogic, p_castle: CastleLogic) -> void:
	research = p_research
	castle = p_castle
	mouse_filter = Control.MOUSE_FILTER_STOP
	clip_contents = true


## 자기 그리기 함수를 가진 빈 층
func _layer(draw_it: Callable) -> Control:
	var c := Control.new()
	c.draw.connect(draw_it)
	return c


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED and size.x > 0 and not _fitted:
		_fitted = true
		center()


## 지도 가운데가 화면 가운데에 (뒷벽이 지도 위로 한 칸쯤 솟아 그만큼 아래로)
func center() -> void:
	origin = (size / 2.0 - Vector2(W, H - 1.2) * zoom_px / 2.0).round()
	queue_redraw()


## 칸 → 화면 (영지 GridView와 같은 이름)
func cell_to_screen(cell: Vector2) -> Vector2:
	return origin + MapGrid.to_screen(cell, zoom_px)


func screen_to_cell(pos: Vector2) -> Vector2i:
	return MapGrid.to_cell(pos - origin, zoom_px)


func cell_size() -> float:
	return zoom_px


## 그 칸 · 자리에 있는 시설 (없으면 "")
func spot_at(cell: Vector2i) -> String:
	for id: String in PRESS_IDS:
		if not _spot_on(id):
			continue
		if (SPOTS[id] as Rect2i).has_point(cell):
			return id
	if show_desk and show_sebas and Rect2(SEBAS_CELL - Vector2(0.5, 0.8), Vector2(1, 1.2)).has_point(Vector2(cell) + Vector2(0.5, 0.5)):
		return "desk"  # 세바스를 눌러도 연구 창
	return ""


## 시설이 지금 지도에 있나 (연구대는 연출 뒤 · 무너진 벽은 2레벨 전)
func _spot_on(id: String) -> bool:
	match id:
		"desk":
			return show_desk
		"wall":
			return research == null or research.level < 2
		"jar", "altar", "ash":
			return research != null and research.facility_level(id) > 0 and (id != "ash" or research.level >= 2)
	return true


## 배지 자리 (화면): 시설 그림 위 가운데
func badge_rect(id: String) -> Rect2:
	var r: Rect2i = SPOTS[id]
	var top := Vector2(cell_to_screen(Vector2(r.position) + Vector2(r.size) / 2.0).x, sprite_rect(id).position.y)
	var text: String = badge_text(id)
	var w: float = ThemeDB.fallback_font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x + 14.0
	return Rect2(top + Vector2(-w / 2.0, -26), Vector2(w, 20))


## 연구대 위 느낌표를 보일까 (ResearchLogic.calls, 영지 화면이 넣어 줌)
var calls: bool = false


func badge_text(id: String) -> String:
	match id:
		"jail":
			return "지하 감옥 %d/%d" % [castle.prisoners.size(), castle.prison_cells()] if castle != null else "지하 감옥"
		"desk":
			if research == null or research.current == "":
				return "연구 · 쉼"
			return "연구 · %s %dh" % [ResearchLogic.data(research.current).display_name, research.hours_left()]
		"jar", "altar", "ash":
			return ResearchLogic.facility_data(id, research.facility_level(id)).display_name
	return ""


## 새로 놓인 가구를 잠깐 반짝임 (연출 「먼지 · 횃불」 대신)
func glow(id: String) -> void:
	_glow[id] = 1.5


## 영주 각성: 제단에서 붉은 기둥 1초
func pillar() -> void:
	_pillar_left = 1.0


func _process(delta: float) -> void:
	if not visible:
		return
	for k: String in _glow.keys():
		_glow[k] = float(_glow[k]) - delta
		if float(_glow[k]) <= 0.0:
			_glow.erase(k)
	_pillar_left = maxf(_pillar_left - delta, 0.0)
	queue_redraw()  # 세바스 움직임 · 진행 막대 · 횃불 흔들림
	_glow_layer.queue_redraw()
	_top.queue_redraw()
	_update_dark()


func _gui_input(event: InputEvent) -> void:
	var motion := event as InputEventMouseMotion
	if motion != null:
		if _drag_button != 0:
			origin += motion.relative
			queue_redraw()
		_hover = _press_target(motion.position)
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if _hover != "" else Control.CURSOR_ARROW
		return
	var click := event as InputEventMouseButton
	if click == null:
		return
	if click.pressed and click.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		zoom_step(1 if click.button_index == MOUSE_BUTTON_WHEEL_UP else -1, click.position)
		accept_event()
		return
	if click.button_index in [MOUSE_BUTTON_RIGHT, MOUSE_BUTTON_MIDDLE]:
		_drag_button = click.button_index if click.pressed else 0
		accept_event()
		return
	if click.button_index == MOUSE_BUTTON_LEFT and click.pressed:
		var id: String = _press_target(click.position)
		if id != "":
			object_pressed.emit(id)
		accept_event()


## 누른 자리의 시설: 배지 · 발자리 위로 솟은 그림을 눌러도 그 시설 (앞에 있는 것부터)
func _press_target(pos: Vector2) -> String:
	for id: String in BADGE_IDS:
		if _spot_on(id) and badge_rect(id).has_point(pos):
			return id
	var hit: String = ""
	for id: String in PRESS_IDS:
		var tex: Texture2D = _tex(_sprite(id))
		var r: Rect2 = sprite_rect(id)
		if _spot_on(id) and tex != null and r.has_point(pos) and PixelArt.opaque_at(tex, (pos - r.position) / _px()) and (hit == "" or (SPOTS[id] as Rect2i).end.y > (SPOTS[hit] as Rect2i).end.y):
			hit = id
	return hit if hit != "" else spot_at(screen_to_cell(pos))


func zoom_step(dir: int, at: Vector2) -> void:
	var i: int = clampi(ZOOMS.find(zoom_px) + dir, 0, ZOOMS.size() - 1)
	var cell: Vector2 = (at - origin) / zoom_px
	zoom_px = ZOOMS[i]
	origin = at - cell * zoom_px
	queue_redraw()


# ── 그리기 ───────────────────────────────────────────

func _opened() -> bool:
	return research != null and research.level >= 2


## 그림 도트 하나 = 화면 몇 px
func _px() -> float:
	return zoom_px / ART


static func _tex(file: String) -> Texture2D:
	return PixelArt.texture("cellar", file)


## 0 · 1을 번갈아 (불꽃 · 물결)
func _beat(ms: int) -> int:
	return int(Time.get_ticks_msec() / float(ms)) % 2


## 시설의 지금 그림 이름 (레벨마다 다름, 움직이는 것은 두 칸)
func _sprite(id: String) -> String:
	match id:
		"jail":
			return "jail_back"
		"wall":
			return "rubble"
		"jar", "altar", "ash":
			var level: int = maxi(research.facility_level(id), 1) if research != null else 1
			var moves: bool = id == "ash" or (id == "jar" and level == 3)
			return "%s%d%s" % [id, level, "_b" if moves and _beat(220 if id == "ash" else 700) == 1 else ""]
	return id


## 시설 그림이 놓이는 화면 자리 (발자리 가운데 · 아래 끝에 맞춤)
func sprite_rect(id: String) -> Rect2:
	var spot: Rect2i = SPOTS[id]
	var tex: Texture2D = _tex(_sprite(id))
	if tex == null:
		return Rect2(cell_to_screen(Vector2(spot.position)), Vector2(spot.size) * zoom_px)
	return _foot_rect(tex, Vector2(spot.position.x + spot.size.x / 2.0, spot.end.y))


## 발 자리 (칸, 아래 가운데)에 세운 그림의 화면 사각형. 도트가 어긋나지 않게 그림 px에 맞춤
func _foot_rect(tex: Texture2D, foot: Vector2) -> Rect2:
	var ts: Vector2 = Vector2(tex.get_size())
	var art: Vector2 = (foot * ART - Vector2(ts.x / 2.0, ts.y)).round()
	return Rect2(origin + art * _px(), ts * _px())


## 그림 이름 → 그림 px 자리 (왼쪽 위)에
func _put(file: String, x: float, y: float) -> void:
	var tex: Texture2D = _tex(file)
	if tex != null:
		draw_texture_rect(tex, Rect2(origin + Vector2(x, y) * _px(), Vector2(tex.get_size()) * _px()), false)


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.03, 0.02, 0.04))
	_room()
	if show_desk:
		_put("rug", 4.5 * ART, 107)
	draw_texture_rect(_tex("jail_back"), sprite_rect("jail"), false)
	if props.has("chains"):
		_fallen_chains(props.chains)
	# 놓인 것 · 사람: 발이 위에 있는 것부터 (아래 것이 앞)
	var list: Array = []  # [발 y (칸), 그리는 함수]
	for it: Array in _objects():
		list.append([float(it[2]), func() -> void: draw_texture_rect(it[0], it[1], false)])
	if props.has("coffin"):
		var at: Vector2 = props.coffin
		var tex: Texture2D = _tex("coffin_open" if props.has("lid_t") else "coffin")
		list.append([at.y + 0.9, func() -> void: draw_texture_rect(tex, _foot_rect(tex, at + Vector2(0, 0.9)), false)])
	if not show_desk and props.has("lid_t"):  # 뚜껑이 책상 자리로 올라감
		var r: Rect2 = sprite_rect("desk")
		r.position.y += (1.0 - float(props.lid_t)) * zoom_px * 0.8
		list.append([5.01, func() -> void: draw_texture_rect(_tex("lid"), r, false)])
	if show_desk and show_sebas:
		list.append([SEBAS_CELL.y, func() -> void: _person(PixelArt.character("sebas"), SEBAS_CELL, _sebas_bob())])
	for id: String in actors:
		var a: Dictionary = actors[id]
		list.append([(a.cell as Vector2).y, func() -> void: _actor(id, a)])
	var n: int = castle.prisoners.size() if castle != null else 0
	for i in mini(n, JAIL_CELLS.size()):
		var who: int = int(castle.prisoners[i].id)
		var breath: float = float((Time.get_ticks_msec() / 900 + who) % 2)
		list.append([JAIL_CELLS[i].y, func() -> void: _person(PixelArt.prisoner(who), JAIL_CELLS[i], breath)])
	list.append([9.0, func() -> void: _put("jail_front", ART, 9 * ART - _tex("jail_front").get_height())])
	list.sort_custom(func(p: Array, q: Array) -> bool: return p[0] < q[0])
	for it: Array in list:
		(it[1] as Callable).call()


## 바닥 · 벽 · 벽에 붙은 것
func _room() -> void:
	var opened: bool = _opened()
	var last: int = W - 1 if opened else SPLIT_X  # 들어갈 수 있는 칸의 오른쪽 끝 (벽)
	var top: Texture2D = _tex("wall_top")
	var from: Vector2i = screen_to_cell(Vector2.ZERO) - Vector2i.ONE
	var to: Vector2i = screen_to_cell(size) + Vector2i.ONE
	for y in range(maxi(from.y, -4), mini(to.y, H + 3) + 1):  # 화면을 채우는 돌 (밖으로 갈수록 어두움)
		for x in range(maxi(from.x, -4), mini(to.x, W + 3) + 1):
			draw_texture_rect(top, Rect2(cell_to_screen(Vector2(x, y)), Vector2.ONE * zoom_px), false)
	for y in range(1, H - 1):
		for x in range(1, last + (0 if opened else 1)):
			if _is_wall(x, y):
				continue
			var h: int = (x * 7349 + y * 9151 + x * y * 31) % 17
			_put("floor%d" % ({3: 1, 7: 2, 12: 3, 9: 2}.get(h, 0) as int), x * ART, y * ART)
	for x in range(1, last):
		if x != SPLIT_X:
			_put("wall_back", x * ART, -ART)
	_put("wall_end", SPLIT_X * ART, 4 * ART - 40)  # 무너진 자리 위 벽 끝
	# 벽 윗면이 바닥과 만나는 가장자리 + 벽 밑 그늘
	var ink := Color("1b1020")
	var rim := Color("5d5670")
	var split: float = SPLIT_X * ART
	_bar(30, ART, 2, 8 * ART, ink)
	_bar(29, -20, 1, 308, rim)
	_bar(30, 288, split - 28, 1, ink)
	_bar(30, 289, split - 28, 1, rim)
	_bar(split, ART, 2, 56, ink)
	_bar(split, 6 * ART, 2, 3 * ART, ink)
	_bar(split, 6 * ART, ART, 1, ink)
	_bar(split, 6 * ART + 1, ART, 1, rim)
	if opened:
		_bar(split + 30, ART, 2, 56, ink)
		_bar(split + 30, 6 * ART, 2, 3 * ART, ink)
		_bar(480, ART, 2, 8 * ART, ink)
		_bar(482, -20, 1, 308, rim)
		_bar(split + 30, 288, 132, 1, ink)
		_bar(split + 30, 289, 132, 1, rim)
		_put("opened", split, 4 * ART)
	for i in 6:
		_bar(ART, ART + i, split - ART, 1, Color(0.08, 0.04, 0.16, 0.42 - i * 0.06))
		if opened:
			_bar(split + ART, ART + i, 128, 1, Color(0.08, 0.04, 0.16, 0.42 - i * 0.06))
	_put("beam", 99, -30)
	_put("beam", 288, -30)
	if opened:
		_put("beam", 352, -30)
		_put("beam", 464, -30)
	_put("banner", 162, -16)
	_put("banner", 229, -16)
	for tx: int in TORCHES:
		_put("torch", tx * ART + 8, -8)


## 그림 px로 색 띠
func _bar(x: float, y: float, w: float, h: float, color: Color) -> void:
	draw_rect(Rect2(origin + Vector2(x, y) * _px(), Vector2(w, h) * _px()), color)


## 지금 지도에 서 있는 물건: [그림, 화면 자리, 발 y (칸), 이름] (감옥 · 사람 빼고)
func _objects() -> Array:
	var out: Array = []
	for id: String in PRESS_IDS:
		if id != "jail" and _spot_on(id):
			var file: String = _sprite(id)
			out.append([_tex(file), sprite_rect(id), float((SPOTS[id] as Rect2i).end.y), file])
	if _opened():
		for id: String in ["shelf", "bench"]:
			out.append([_tex(id), sprite_rect(id), float((SPOTS[id] as Rect2i).end.y), id])
	for d: Array in DECOR:
		if d[3] and not _opened():
			continue
		var tex: Texture2D = _tex(d[0])
		out.append([tex, _foot_rect(tex, Vector2(float(d[1]) + tex.get_width() / ART / 2.0, d[2])), float(d[2]), d[0]])
	return out


## 어둠 위에 다시 그리는 빛나는 색 (불꽃 · 물약 · 문밖 달빛)
func _draw_glow() -> void:
	for it: Array in _objects():
		var lit: Texture2D = PixelArt.texture("cellar/lights", it[3])
		if lit != null:
			_glow_layer.draw_texture_rect(lit, it[1], false)
	for tx: int in TORCHES:  # 불꽃
		var lit: Texture2D = PixelArt.texture("cellar/lights", "torch")
		if lit == null:
			continue
		var r := Rect2(origin + Vector2(tx * ART + 8, -8) * _px(), Vector2(lit.get_size()) * _px())
		_glow_layer.draw_texture_rect(lit, r, false)
	if _pillar_left > 0.0:  # 각성: 제단에서 붉은 기둥
		var a: float = minf(_pillar_left, 0.5) * 2.0
		var c: Vector2 = cell_to_screen(Vector2(9.0, 7.5))
		_glow_layer.draw_rect(Rect2(c.x - zoom_px * 0.7, 0, zoom_px * 1.4, c.y), Color(0.9, 0.05, 0.1, 0.45 * a))
		_glow_layer.draw_rect(Rect2(c.x - zoom_px * 0.25, 0, zoom_px * 0.5, c.y), Color(1.0, 0.5, 0.5, 0.6 * a))


## 불빛 자리를 셰이더로 (그림 px)
func _update_dark() -> void:
	var at := PackedVector4Array()
	var colors := PackedVector4Array()
	var add := func(x: float, y: float, r: float, c: Color, k: float) -> void:
		at.append(Vector4(x, y, r, k))
		colors.append(Vector4(c.r, c.g, c.b, 1.0))
	var tick: int = int(Time.get_ticks_msec() / 160.0)
	for tx: int in TORCHES:
		add.call(tx * ART + 16, 16, 120, WARM, 0.94 + 0.06 * float((tick * 7 + tx * 3) % 3))
	add.call(64, 8, 90, BLUE, 0.8)
	add.call(64, 34, 60, WARM, 0.5)
	add.call(80, 208, 70, BLUE, 0.28)
	if show_desk:
		add.call(194, 96, 92, WARM, 0.9)
	if _opened():
		add.call(403, 173, 60, MINT, 0.6)
		add.call(397, 42, 90, WARM, 0.55)
	if research != null:
		var altar: int = research.facility_level("altar")
		if _spot_on("jar"):
			add.call(192, 256, 56, RED, 0.5)
		if _spot_on("altar"):
			add.call(288, 234, 60 + altar * 14, VIOLET if altar == 3 else WARM, 0.75 + _pillar_left)
		if _spot_on("ash"):
			add.call(448, 147, 110, BLUE if research.facility_level("ash") == 3 else WARM, 0.94 + 0.06 * float(tick * 5 % 3))
	var count: int = at.size()
	at.resize(14)
	colors.resize(14)
	for rect: ColorRect in _dark:
		var mat: ShaderMaterial = rect.material
		mat.set_shader_parameter("origin", origin)
		mat.set_shader_parameter("dot_px", _px())
		mat.set_shader_parameter("light_count", count)
		mat.set_shader_parameter("lights", at)
		mat.set_shader_parameter("colors", colors)


## 맨 위 층: 고른 · 가리킨 시설 외곽선, 반짝임, 배지, 연구 막대, 연출 톤
func _draw_top() -> void:
	for id: String in PRESS_IDS:
		if not _spot_on(id):
			continue
		var r: Rect2 = sprite_rect(id)
		if id == selected:
			_top.draw_rect(r.grow(2), Color(1.0, 0.85, 0.2), false, 3.0)
		elif id == _hover:
			_top.draw_rect(r.grow(1), Color(1, 1, 1, 0.5), false, 2.0)
		if _glow.has(id):
			_top.draw_rect(r.grow(3), Color(1.0, 0.8, 0.4, clampf(float(_glow[id]), 0.0, 1.0)), false, 4.0)
	if show_desk and show_sebas:
		var at: Vector2 = cell_to_screen(SEBAS_CELL) - Vector2(0, _sebas_bob() * _px())
		if research != null and research.current != "":
			var bar := Rect2(at + Vector2(-zoom_px * 0.45, -zoom_px * 1.05), Vector2(zoom_px * 0.9, 6))
			_top.draw_rect(bar, Color(0.1, 0.1, 0.1))
			_top.draw_rect(Rect2(bar.position, Vector2(bar.size.x * research.progress(), bar.size.y)), Color(0.4, 0.85, 0.45))
		else:
			_text(at + Vector2(zoom_px * 0.45, -zoom_px * 0.75), "z", 14, Color(0.8, 0.8, 1.0))
	for id: String in BADGE_IDS:
		if _spot_on(id) and actors.is_empty():
			_badge(id)
			if id == "desk" and research != null and calls:  # 끝난 연구를 안 봤거나 쉬는 중
				var r: Rect2 = badge_rect(id)
				LieUi.exclaim(_top, Vector2(r.get_center().x, r.position.y - 20.0), 44.0)
	if tone.a > 0.0:
		_top.draw_rect(Rect2(Vector2.ZERO, size), tone)


## 벽 칸: 가장자리 + 가운데 방 / 옆방 사이 줄 (무너진 벽 자리는 빼고: 돌무더기 · 치우면 바닥)
func _is_wall(x: int, y: int) -> bool:
	if x == 0 or y == 0 or x == W - 1 or y == H - 1:
		return true
	return x == SPLIT_X and not (SPOTS.wall as Rect2i).has_point(Vector2i(x, y))


## 세바스가 들썩인 도트 수 (연구 중이면 빠르게, 아니면 꾸벅)
func _sebas_bob() -> float:
	return float(_beat(260 if research != null and research.current != "" else 900))


## 연출 배우 (세바스 · 미라벨 · 토빈): 걷는 쪽을 봄. carry = 천에 싼 관을 머리 위로 · hide = 다른 그림 안에 있어서 숨김
func _actor(id: String, a: Dictionary) -> void:
	var cell: Vector2 = a.cell
	var foot: Vector2 = cell_to_screen(cell)
	if bool(a.get("hide", false)):
		return
	_foot_shadow(foot)
	if bool(a.get("chain", false)):
		_wall_chains(cell)
	if a.has("pose"):  # 특별한 자세 한 장: [그림 이름, 발이 놓이는 그림 x (도트)]
		var tex: Texture2D = PixelArt.character(String(a.pose[0]))
		draw_texture_rect(tex, Rect2(foot - Vector2(float(a.pose[1]), tex.get_height()) * _px(), Vector2(tex.get_size()) * _px()), false)
		return
	PixelArt.draw_actor(self, PixelArt.character("lord" if id == "mirabel" else id), foot, _px(), a)
	if bool(a.get("sword", false)):
		_sword(foot - Vector2(0.0, float(a.get("hop", 0.0))) * _px(), (a.get("dir", Vector2.LEFT) as Vector2).x)
	if bool(a.get("carry", false)):
		var b: Texture2D = _tex("bundle")
		draw_texture_rect(b, _foot_rect(b, cell - Vector2(0, 0.72)), false)


## 어린 카시안의 목검: 손 앞에 세워 듦 (도트 네모 [x, y, 폭, 높이, 색], 손잡이가 0)
const SWORD: Array[Array] = [[-2, -15, 4, 20, "1b1020"], [-3, -3, 6, 4, "1b1020"], [-1, -14, 1, 11, "e8b880"], [0, -14, 1, 11, "b06a40"],
	[-2, -2, 4, 2, "95583b"], [-1, 0, 2, 4, "5a2c28"]]
const SWORD_HAND: Vector2 = Vector2(9, -6)


func _sword(foot: Vector2, side: float) -> void:
	var hand: Vector2 = foot + SWORD_HAND * Vector2(-1.0 if side < 0.0 else 1.0, 1.0) * _px()
	for bit: Array in SWORD:
		draw_rect(Rect2(hand + Vector2(bit[0], bit[1]) * _px(), Vector2(bit[2], bit[3]) * _px()), Color(String(bit[4])))


const CHAIN_INK := Color("1b1020")
const CHAIN_LIGHT := Color("d8d4ea")
const CHAIN_DARK := Color("8f89a8")
const CHAIN_LINKS: int = 13


## 벽 고리에서 두 손목까지 늘어진 쇠사슬 (cell = 묶인 사람의 발)
func _wall_chains(cell: Vector2) -> void:
	for side: float in [-1.0, 1.0]:
		var ring := Vector2(cell.x * ART + side * 22.0, 4.0)
		var wrist: Vector2 = cell * ART + Vector2(side * 8.0, -10.0)
		draw_circle(origin + ring * _px(), 3.0 * _px(), Color("5d5670"))
		var links: Array[Vector2] = []
		for i in CHAIN_LINKS:
			var k: float = i / float(CHAIN_LINKS - 1)
			links.append((ring.lerp(wrist, k) + Vector2(0, sin(k * PI) * 4.0)).round())
		for q: Vector2 in links:
			_bar(q.x - 2, q.y - 2, 4, 4, CHAIN_INK)
		for i in CHAIN_LINKS:
			_bar(links[i].x - 1, links[i].y - 1, 2, 2, CHAIN_LIGHT if i % 2 == 0 else CHAIN_DARK)


## 풀려서 바닥에 떨어진 사슬
func _fallen_chains(cell: Vector2) -> void:
	for side: float in [-1.0, 1.0]:
		for i in 6:
			var q: Vector2 = (cell * ART + Vector2(side * (6.0 + i * 3.0), -1.0 + (i % 2))).round()
			_bar(q.x - 1, q.y - 1, 4, 4, CHAIN_INK)
			_bar(q.x, q.y, 2, 2, CHAIN_LIGHT if i % 2 == 0 else CHAIN_DARK)


## 사람 한 명: 발밑 그림자 + 그림 (up = 위로 들썩인 도트 수)
func _person(tex: Texture2D, cell: Vector2, up: float) -> void:
	if tex == null:
		return
	_foot_shadow(cell_to_screen(cell))
	var r: Rect2 = _foot_rect(tex, cell)
	r.position.y -= up * _px()
	draw_texture_rect(tex, r, false)


func _badge(id: String) -> void:
	var r: Rect2 = badge_rect(id)
	_top.draw_rect(r, Color(0.08, 0.07, 0.1, 0.9))
	_top.draw_rect(r, Color(0.8, 0.65, 0.35), false, 1.0)
	_text(r.get_center() + Vector2(0, 5), badge_text(id), 13, Color(1.0, 0.92, 0.75))


func _text(at: Vector2, text: String, font_size: int, color: Color) -> void:
	var font: Font = ThemeDB.fallback_font
	var w: float = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	_top.draw_string(font, at - Vector2(w / 2.0, 0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)


func _foot_shadow(foot: Vector2) -> void:
	draw_set_transform(foot - Vector2(0, _px()), 0.0, Vector2(1.0, 0.34))
	draw_circle(Vector2.ZERO, 10.0 * _px(), Color(0.08, 0.04, 0.16, 0.45))
	draw_set_transform(Vector2.ZERO)
