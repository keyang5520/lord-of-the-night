## 종족 마을 지도 그림 (C-322): 칸 지도 바닥 · 벽 · 나무 · 건물 · 소품 · 사람 · 영주를 영지와 같은 도트로 (칸 16px × 2배).
## 영주와 사람은 길을 찾아 걸음 (AStarGrid2D). 빛 = village_light.gdshader. 규칙은 VillageLogic, 창은 VillageScreen
class_name VillageView
extends Control

signal arrived(bid: String)

const DOT: float = 2.0  # 도트 확대 (정수배)
const CELL: float = 32.0
const ART: String = "res://assets/pixel/village/%s.png"
const LORD_SPEED: float = 6.0  # 칸/초
const HEAD: float = 80.0  # 지도 위 빈 곳 (솟은 건물): 그림 40px
const UNLIT: float = 2.0  # 셰이더 약속: 빨강 +2 = 밤빛을 안 받음
const TILE_SETS: Dictionary = {"goblin": "cave", "wraith": "abbey", "dwarf": "dwarf"}
const FOLK: Dictionary = {"were": ["were_a", "were_b", "were_c"], "goblin": ["gob_a", "gob_b", "gob_c"], "wraith": ["wraith_a", "wraith_b"], "dwarf": ["dwarf_a", "dwarf_b", "dwarf_c"]}
## 늑대인간 어른이 앉는 자리 (모닥불 왼쪽 위 칸에서)
const FIRE_SEATS: Array[Vector2] = [Vector2(-1.3, 0.7), Vector2(3.3, 0.7), Vector2(-0.9, 2.1), Vector2(2.9, 2.2), Vector2(-0.5, -0.2)]
const LOOK_NEAR: float = 3.0
const CART_EVERY: float = 20.0
## 다 가진 뒤 (C-322 「무거운 짐」): 고블린이 영주를 피해 주머니를 감싸는 거리 (칸)
const PURSE_NEAR: float = 2.4

static var _tex: Dictionary = {}

var logic: VillageLogic
var lord: Vector2 = Vector2.ZERO  # 칸 좌표 (가운데 = +0.5)
var going_to: String = ""
var open_building: String = ""
var people: Array[Dictionary] = []  # {kind, tex, pos, path, wait, dir, moving, …}
var _origin: Vector2 = Vector2.ZERO
var _path: Array[Vector2] = []
var _lord_dir: Vector2 = Vector2.UP
var _grid: AStarGrid2D
var _open_cells: Array[Vector2i] = []
var _props: Array[Dictionary] = []
var _rng := RandomNumberGenerator.new()  # 연출 전용
var _clock: float = 0.0
var _bubble: Dictionary = {}  # {who, text, left}
var _ground: Control
var _stand: Control
var _names: Control
var _mat: ShaderMaterial
var _lights: Array[Dictionary] = []


static func art(file: String) -> Texture2D:
	if not _tex.has(file):
		var path: String = ART % file
		_tex[file] = load(path) if ResourceLoader.exists(path) else null
	return _tex[file]


func setup(p_logic: VillageLogic) -> void:
	logic = p_logic


## area 안에 지도를 놓음 (크면 창 아래 끝까지). 그림은 이 노드 크기로 잘림
func place(area: Rect2, bottom: float) -> void:
	var map_size: Vector2 = Vector2(logic.data.size) * CELL
	var top: float = area.position.y + maxf(area.size.y - map_size.y - HEAD, 0.0) / 2.0
	var head: float = HEAD
	if top + head + map_size.y > bottom:
		top = maxf(bottom - map_size.y - head, 36.0)
		head = bottom - map_size.y - top
	position = Vector2(roundf(area.position.x + (area.size.x - map_size.x) / 2.0), roundf(top))
	size = Vector2(map_size.x, map_size.y + head)
	_origin = Vector2(0, head)


func _ready() -> void:
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rng.seed = hash(logic.data.id) + logic.night.day
	refresh_props()
	lord = Vector2(logic.data.entry) + Vector2(0.5, 0.5)
	_make_people()
	_mat = ShaderMaterial.new()
	_mat.shader = load("res://scripts/village/village_light.gdshader")
	_mat.set_shader_parameter("tint", Vector3(logic.data.tint.r, logic.data.tint.g, logic.data.tint.b))
	_ground = _layer("VillageGround", _draw_ground, _mat)
	_stand = _layer("VillageStand", _draw_stand, _mat)
	_names = _layer("VillageNames", _draw_names, null)
	_make_lights()


func _layer(node_name: String, painter: Callable, mat: Material) -> Control:
	var c := Control.new()
	c.name = node_name
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.material = mat
	c.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	c.draw.connect(painter)
	add_child(c)
	return c


func props_here() -> Array[Dictionary]:
	return _props


## 놀이 · 부탁 뒤: 사람 · 소품 · 불빛을 다시 (영주는 그 자리)
func rebuild() -> void:
	refresh_props()
	people.clear()
	_bubble = {}
	_make_people()
	_lights.clear()
	_make_lights()
	_ground.queue_redraw()


## 마을에 남는 것 (부탁 결과에 따라) → 소품 · 막힌 칸
func refresh_props() -> void:
	_props = logic.data.props_for(logic.quest_result())
	_grid = logic.data.grid(VillageData.prop_cells(_props))
	_open_cells = []
	var queue: Array[Vector2i] = [logic.data.entry]
	var seen: Dictionary = {logic.data.entry: true}
	while not queue.is_empty():
		var cell: Vector2i = queue.pop_front()
		_open_cells.append(cell)
		for d: Vector2i in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
			var to: Vector2i = cell + d
			if not seen.has(to) and _grid.is_in_boundsv(to) and not _grid.is_point_solid(to):
				seen[to] = true
				queue.append(to)


# ── 좌표 · 걷기 ─────────────────────────────────────────

## 칸 좌표 → 이 노드 안 자리
func to_view(cell: Vector2) -> Vector2:
	return _origin + cell * CELL


func to_cell(pos: Vector2) -> Vector2i:
	var c: Vector2 = (pos - _origin) / CELL
	return Vector2i(floori(c.x), floori(c.y))


## 누른 자리의 건물: 솟은 그림 (보이는 도트) 먼저, 없으면 발자리
func building_at_point(pos: Vector2) -> Dictionary:
	var list: Array = logic.data.buildings.duplicate()
	var fire: Dictionary = logic.data.fire_spot()
	if not fire.is_empty():
		list.append(fire)
	list.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.cell.y + a.size.y > b.cell.y + b.size.y)
	for b: Dictionary in list:
		var tex: Texture2D = art(String(b.id))
		var rect: Rect2 = _rect_of(b, tex)
		if tex != null and rect.has_point(pos) and PixelArt.opaque_at(tex, (pos - rect.position) / DOT):
			return b
	return logic.data.building_at(to_cell(pos))


## 그 칸 (못 가면 가장 가까운 갈 수 있는 칸)으로 걸어감
func walk_to(cell: Vector2i, bid: String = "") -> void:
	going_to = bid
	var goal: Vector2i = nearest_open(cell)
	_path = _find(Vector2i(lord.floor()), goal)
	if _path.is_empty():
		_arrive()


func nearest_open(cell: Vector2i) -> Vector2i:
	var best: Vector2i = logic.data.entry
	for c in _open_cells:
		if c.distance_squared_to(cell) < best.distance_squared_to(cell):
			best = c
	return best


func _find(from: Vector2i, to: Vector2i) -> Array[Vector2]:
	var out: Array[Vector2] = []
	if from == to or not _grid.is_in_boundsv(from) or _grid.is_point_solid(to):
		return out
	for c: Vector2i in _grid.get_id_path(from, to).slice(1):
		out.append(Vector2(c) + Vector2(0.5, 0.5))
	return out


## 바로 도착 (화면 테스트용)
func arrive_now() -> void:
	if not _path.is_empty():
		lord = _path[-1]
		_path = []
	_arrive()


func _arrive() -> void:
	if going_to != "":
		var bid: String = going_to
		going_to = ""
		_lord_dir = Vector2.UP
		arrived.emit(bid)


# ── 사람 ───────────────────────────────────────────────

func _make_people() -> void:
	var race: String = logic.data.race
	var files: Array = FOLK.get(race, FOLK.dwarf)
	var fire: Dictionary = logic.data.fire_spot()
	var count: int = logic.data.people
	if race == "wraith":  # 이름을 찾은 망령은 떠남 (C-322)
		count = maxi((logic.data.play_data.ghosts as Array).size() - VillageNames.found(logic.night), 0)
	for i in count:
		var p: Dictionary = {"kind": "walk", "file": files[i % files.size()], "pos": _random_spot(), "path": [], "wait": _rng.randf_range(0.0, 2.0), "dir": Vector2.DOWN, "moving": false, "alpha": 1.0, "speed": 1.5, "rest": Vector2(1.0, 4.0)}
		match race:
			"were":
				if i < FIRE_SEATS.size() and not fire.is_empty():
					p.kind = "sit"
					p.pos = Vector2(fire.cell) + FIRE_SEATS[i]
				else:
					p.kind = "pup"
					p.speed = 3.5
					p.rest = Vector2(0.3, 2.0)
					p.follow = _rng.randf_range(8.0, 20.0)  # 양수 = 다음 따라오기까지 · 음수 = 따라오는 중
			"goblin":
				p.speed = 3.0
				p.rest = Vector2(0.2, 1.2)
			"wraith":
				p.kind = "ghost"
				p.speed = 0.7
				p.fade = _rng.randf_range(4.0, 8.0)
				p.meet = Vector2(7.9 if i % 2 == 0 else 10.1, 10.6 + floorf(i / 2.0) * 1.3)  # 자정 미사: 회랑에 두 줄
			"dwarf":
				var spots: Array[Vector2i] = _work_spots()
				if i < spots.size():
					p.kind = "work"
					p.pos = Vector2(spots[i]) + Vector2(0.5, 0.5)
				elif i < spots.size() + 4:
					p.meet = Vector2(2.5 + i - spots.size(), 13.4)  # 교대 맥주: 주점 앞
		if p.has("meet") and logic.gathering():
			p.pos = p.meet
		people.append(p)


## 드워프 셋이 일하는 자리: 모루 양옆 · 대장장이 앞
func _work_spots() -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	var anvil: Dictionary = logic.data.building("anvil")
	var smith: Dictionary = logic.data.building("smith")
	if not anvil.is_empty() and not smith.is_empty():
		out.append(Vector2i(anvil.cell.x - 1, anvil.cell.y + 1))
		out.append(Vector2i(anvil.cell.x + anvil.size.x, anvil.cell.y + 1))
		out.append(Vector2i(smith.cell.x + smith.size.x - 1, smith.cell.y + smith.size.y))
	return out


func _random_spot() -> Vector2:
	return Vector2(_open_cells[_rng.randi_range(0, _open_cells.size() - 1)]) + Vector2(0.5, 0.5)


func _live(p: Dictionary, delta: float) -> void:
	p.moving = false
	if p.has("meet") and logic.gathering():
		p.alpha = 1.0
		var gap: Vector2 = (p.meet as Vector2) - (p.pos as Vector2)
		p.moving = gap.length() > 0.05
		p.dir = gap if p.moving else Vector2.UP
		p.pos = (p.pos as Vector2).move_toward(p.meet, float(p.speed) * delta)
		p.path = []
		return
	p.purse = logic.data.race == "goblin" and logic.quest_result() == "all" and (p.pos as Vector2).distance_to(lord) < PURSE_NEAR
	if p.purse:  # 혼자 다 가진 영주 (C-322): 멈춰 등 돌리고 주머니를 움켜쥠
		p.path = []
		p.dir = (p.pos as Vector2) - lord
		if _bubble.is_empty():
			_bubble = {"who": p, "text": "(주머니를 움켜쥔다)", "left": 1.6}
		return
	match String(p.kind):
		"sit":
			var to: Vector2 = (lord if (p.pos as Vector2).distance_to(lord) <= LOOK_NEAR else Vector2(logic.data.fire_spot().cell) + Vector2.ONE) - (p.pos as Vector2)
			p.dir = to
			return
		"work":
			return
		"ghost":
			p.fade = float(p.fade) - delta
			p.alpha = clampf(float(p.fade), 0.0, 1.0) if float(p.fade) > 0.0 else clampf(-float(p.fade), 0.0, 1.0)
			if float(p.fade) > 0.0 and float(p.fade) - delta <= 0.0:  # 다 흐려졌다: 다른 자리에서 다시
				p.pos = _random_spot()
				p.path = []
				p.fade = -delta
			elif float(p.fade) <= -1.0:
				p.fade = _rng.randf_range(4.0, 8.0)
		"pup":
			p.follow = float(p.follow) - delta
			if float(p.follow) < -5.0:
				p.follow = _rng.randf_range(10.0, 25.0)
				p.path = []
			elif float(p.follow) < 0.0 and (p.path as Array).is_empty() and (p.pos as Vector2).distance_to(lord) > 1.6:
				p.path = _find(Vector2i((p.pos as Vector2).floor()), nearest_open(Vector2i(lord.floor())))
	var path: Array = p.path
	if path.is_empty():
		if String(p.kind) == "pup" and float(p.follow) < 0.0:
			return
		p.wait = float(p.wait) - delta
		if float(p.wait) <= 0.0:
			var goal: Vector2 = _random_spot()
			if logic.gathering() and String(p.kind) == "pup":  # 달맞이: 새끼들도 불가로
				goal = Vector2(nearest_open(logic.data.fire_spot().cell + Vector2i(_rng.randi_range(-2, 3), _rng.randi_range(2, 3)))) + Vector2(0.5, 0.5)
			elif String(p.kind) == "pup":  # 재운 식구들 곁을 지킴 (C-322)
				var sleepers: Array[Dictionary] = _props.filter(func(q: Dictionary) -> bool: return String(q.art) == "sleeper")
				if not sleepers.is_empty():
					goal = Vector2(nearest_open(sleepers[_rng.randi_range(0, sleepers.size() - 1)].cell + Vector2i(_rng.randi_range(-1, 1), 1))) + Vector2(0.5, 0.5)
			p.path = [goal] if String(p.kind) == "ghost" else _find(Vector2i((p.pos as Vector2).floor()), Vector2i(goal.floor()))  # 망령은 벽을 지나감
			var rest: Vector2 = p.rest
			p.wait = _rng.randf_range(rest.x, rest.y)
		return
	p.dir = (path[0] as Vector2) - (p.pos as Vector2)
	p.moving = true
	p.pos = (p.pos as Vector2).move_toward(path[0], float(p.speed) * delta)
	if (p.pos as Vector2).distance_to(path[0]) < 0.01:
		path.pop_front()
	if logic.data.race == "goblin" and _bubble.is_empty() and (p.pos as Vector2).distance_to(lord) < 0.7:
		_bubble = {"who": p, "text": "앗, 실례!", "left": 1.6}


func _process(delta: float) -> void:
	_clock += delta
	var left: float = LORD_SPEED * delta
	while left > 0.0 and not _path.is_empty():
		var gap: float = lord.distance_to(_path[0])
		if gap > 0.001:
			_lord_dir = _path[0] - lord
		lord = lord.move_toward(_path[0], left)
		left -= gap
		if left >= 0.0:
			_path.pop_front()
			if _path.is_empty():
				_arrive()
	for p in people:
		_live(p, delta)
	if not _bubble.is_empty():
		_bubble.left = float(_bubble.left) - delta
		if float(_bubble.left) <= 0.0:
			_bubble = {}
	_push_lights()
	_stand.queue_redraw()
	_names.queue_redraw()


# ── 빛 ─────────────────────────────────────────────────

func _make_lights() -> void:
	for b in logic.data.buildings:
		if art("lights/" + String(b.id)) != null:
			_lights.append({"at": Vector2(b.cell.x + b.size.x / 2.0, b.cell.y + b.size.y - 0.1), "r": b.size.x * 0.85 + 0.6, "k": 0.5, "color": logic.data.glow, "fire": String(b.id) in ["trade_fire", "smith", "anvil"], "bid": String(b.id)})
	var fire: Dictionary = logic.data.fire_spot()
	if not fire.is_empty():
		_lights.append({"at": Vector2(fire.cell) + Vector2(1.0, 1.4), "r": 5.2, "k": 0.6, "color": logic.data.glow, "fire": true, "bid": ""})
	for y in logic.data.rows.size():
		for x in logic.data.rows[y].length():
			if logic.data.rows[y][x] == "c" and candle_lit(Vector2i(x, y)):
				_lights.append({"at": Vector2(x + 0.5, y + 0.9), "r": 2.0, "k": 0.4, "color": logic.data.glow, "fire": false, "bid": ""})
	for p in _props:
		if String(p.art) in ["post_lamp", "candle_stand"]:
			_lights.append({"at": Vector2(p.cell) + Vector2(0.5, 0.9), "r": 2.0, "k": 0.4, "color": logic.data.glow, "fire": false, "bid": ""})


## 수도원 촛대는 이름을 찾은 만큼 켜짐 (위 · 왼쪽부터, C-322). 다른 마을의 등은 늘
func candle_lit(cell: Vector2i) -> bool:
	if logic.data.race != "wraith":
		return true
	var n: int = 0
	for y in logic.data.rows.size():
		for x in logic.data.rows[y].length():
			if logic.data.rows[y][x] == "c":
				if Vector2i(x, y) == cell:
					return n < VillageNames.found(logic.night)
				n += 1
	return false


func _push_lights() -> void:
	var base: Vector2 = global_position
	var spots: PackedVector4Array = []
	var colors: PackedVector3Array = []
	for l in _lights:
		var k: float = float(l.k) * (_flicker() if bool(l.fire) else 1.0)
		if String(l.bid) != "" and not logic.is_open(logic.data.building(String(l.bid))):
			k *= 0.35
		var at: Vector2 = base + to_view(l.at)
		spots.append(Vector4(at.x, at.y, float(l.r) * CELL, k))
		var c: Color = l.color
		colors.append(Vector3(c.r, c.g, c.b))
	_mat.set_shader_parameter("light_count", spots.size())
	_mat.set_shader_parameter("lights", spots)
	_mat.set_shader_parameter("light_colors", colors)


## 모닥불 · 화로: 0.9 ~ 1.1로 일렁임
func _flicker() -> float:
	return 1.0 + 0.1 * sin(_clock * 7.0) * sin(_clock * 3.1 + 1.0)


# ── 그리기 ─────────────────────────────────────────────

func _rect_of(b: Dictionary, tex: Texture2D) -> Rect2:
	var foot := to_view(Vector2(b.cell.x + b.size.x / 2.0, b.cell.y + b.size.y))
	var s: Vector2 = Vector2(tex.get_size()) * DOT if tex != null else Vector2(b.size) * CELL
	return Rect2(foot - Vector2(s.x / 2.0, s.y), s)


func _tile_tex(ch: String, cell: Vector2i) -> Texture2D:
	var base: String = String(TILE_SETS.get(logic.data.race, ""))
	if base == "":
		return PixelArt.td_ground("F" if ch == "T" else ("P" if ch == "=" else "."), cell)
	return art("tiles/%s_%s" % [base, {"#": "top", "=": "path"}.get(ch, "floor")])


func _draw_ground() -> void:
	var c: Control = _ground
	var head_rows: int = ceili(_origin.y / CELL)
	for y in range(-head_rows, logic.data.size.y):
		for x in logic.data.size.x:
			var cell := Vector2i(x, y)
			var ch: String = logic.data.tile_at(Vector2i(x, maxi(y, 0)))
			var rect := Rect2(to_view(Vector2(cell)), Vector2(CELL, CELL))
			var tex: Texture2D = _tile_tex(ch, cell)
			if tex != null:
				c.draw_texture_rect(tex, rect, false)
			if ch == "r":
				c.draw_texture_rect(art("tiles/rail"), rect, false)


func _draw_stand() -> void:
	var items: Array[Dictionary] = []  # {y: 아래 끝, draw}
	for y in range(-1, logic.data.size.y):
		for x in logic.data.size.x:
			var cell := Vector2i(x, y)
			match logic.data.tile_at(Vector2i(x, maxi(y, 0))):
				"T":
					if posmod(x + y, 2) == 0 and not _hides_building(cell):
						var tree: Texture2D = PixelArt.td_object("tree2" if (x * 3 + y) % 4 == 0 else "tree")
						items.append({"y": y + 1.0, "tex": tree, "x": x + 0.5})
				"#":
					if y >= 0 and logic.data.tile_at(cell + Vector2i.DOWN) != "#" and y + 1 < logic.data.size.y:
						items.append({"y": y + 1.0, "tex": art("tiles/%s_face" % TILE_SETS.get(logic.data.race, "cave")), "x": x + 0.5})
				"c":
					var lamp: String = "post_lamp" if logic.data.race == "goblin" else ("candle_stand" if candle_lit(cell) else "candle_out")
					items.append({"y": y + 1.0, "tex": art(lamp), "x": x + 0.5, "light": lamp})
				"g":
					items.append({"y": y + 1.0, "tex": art("grave"), "x": x + 0.5})
	for b in logic.data.buildings:
		items.append({"y": float(b.cell.y + b.size.y), "b": b})
	var fire: Dictionary = logic.data.fire_spot()
	if not fire.is_empty():
		items.append({"y": float(fire.cell.y + 2) - 0.1, "b": fire})
	for p in _props:
		items.append({"y": p.cell.y + (1.5 if String(p.art) == "plaque" else 0.95), "prop": p})  # 벽에 거는 것은 건물 뒤에 그림
	for p in people:
		items.append({"y": (p.pos as Vector2).y + 0.35, "who": p})
	items.append({"y": lord.y + 0.36, "lord": true})
	if logic.data.race == "dwarf":
		_add_cart(items)
	items.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a.y) < float(b.y))
	for it in items:
		if it.has("b"):
			_draw_building(it.b)
		elif it.has("who"):
			_draw_person(it.who)
		elif it.has("lord"):
			_stand.draw_texture_rect(_shadow(), Rect2(to_view(lord) + Vector2(-16, 6), Vector2(32, 12)), false, Color(1, 1, 1, 0.5))
			PixelArt.draw_actor(_stand, PixelArt.character("lord"), to_view(lord) + Vector2(0, 12), DOT, {"dir": _lord_dir, "moving": not _path.is_empty()})
		elif it.has("prop"):
			_draw_prop(it.prop)
		elif it.tex != null:
			_sprite(it.tex, Vector2(float(it.x), float(it.y)), String(it.get("light", "")))


## 이 칸의 나무 (2.75 × 4칸)가 뒤 건물이나 이름을 가리나 → 안 심음
func _hides_building(cell: Vector2i) -> bool:
	var tree := Rect2(cell.x - 0.9, cell.y - 3.0, 2.8, 4.0)
	return logic.data.buildings.any(func(b: Dictionary) -> bool:
		return cell.y + 1 > b.cell.y + b.size.y and tree.intersects(Rect2(b.cell.x + 0.2, b.cell.y, b.size.x - 0.4, b.size.y + 1.0)))


## 아래 가운데가 at (칸)에 오게 한 장 + 불빛 그림
func _sprite(tex: Texture2D, at: Vector2, light: String = "", mod: Color = Color.WHITE) -> void:
	var s: Vector2 = Vector2(tex.get_size()) * DOT
	var rect := Rect2(to_view(at) - Vector2(s.x / 2.0, s.y), s)
	_stand.draw_texture_rect(tex, rect, false, mod)
	var lit: Texture2D = art("lights/" + light) if light != "" else null
	if lit != null:
		_stand.draw_texture_rect(lit, rect, false, Color(1.0 + UNLIT, 1, 1))


func _draw_building(b: Dictionary) -> void:
	var tex: Texture2D = art(String(b.id))
	var rect: Rect2 = _rect_of(b, tex)
	var open: bool = logic.is_open(b) or String(b.id) == VillageData.FIRE
	if tex == null:
		_stand.draw_rect(rect.grow(-2), Color(0.45, 0.35, 0.3))
		return
	_stand.draw_texture_rect(tex, rect, false, Color.WHITE if open else Color(0.5, 0.5, 0.56))
	var lit: Texture2D = art("lights/" + String(b.id))
	if lit != null and open:
		var k: float = _flicker() if String(b.id) in [VillageData.FIRE, "trade_fire", "smith"] else 1.0
		_stand.draw_texture_rect(lit, rect, false, Color(minf(k, 1.0) + UNLIT, k, k))


func _draw_person(p: Dictionary) -> void:
	var foot: Vector2 = to_view(p.pos) + Vector2(0, 11)
	if String(p.kind) == "pup":
		var tex: Texture2D = PixelArt.unit("wolf")
		var hop: float = DOT * float(int(_clock * 9.0) % 2) if bool(p.moving) else 0.0
		var s: Vector2 = Vector2(tex.get_size()) * DOT
		_stand.draw_set_transform(foot - Vector2(0, hop), 0.0, Vector2(-1.0 if (p.dir as Vector2).x < 0.0 else 1.0, 1.0))
		_stand.draw_texture_rect(tex, Rect2(Vector2(-s.x / 2.0, -s.y), s), false)
		_stand.draw_set_transform(Vector2.ZERO)
		return
	var sheet: Texture2D = art("people/walk/" + String(p.file))
	if sheet == null:
		return
	var dir: Vector2 = p.dir
	var sit: bool = String(p.kind) == "sit"
	var look: int = PixelArt.Look.DOWN
	if bool(p.moving) or sit or bool(p.get("purse", false)) or (p.has("meet") and logic.gathering()):
		look = PixelArt.Look.SIDE if absf(dir.x) >= absf(dir.y) else (PixelArt.Look.UP if dir.y < 0.0 else PixelArt.Look.DOWN)
	var frame: int = [1, 0, 2, 0][int(_clock / 0.15) % 4] if bool(p.moving) and String(p.kind) != "ghost" else 0
	if String(p.kind) == "work":  # 망치질: 몸을 굽혔다 폄
		foot.y += DOT if fmod(_clock + (p.pos as Vector2).x, 0.9) < 0.25 else 0.0
	if String(p.kind) == "ghost":
		foot.y -= 4.0 + roundf(sin(_clock * 1.6 + (p.pos as Vector2).x) * 2.0) * DOT / 2.0
	else:
		_stand.draw_texture_rect(_shadow(), Rect2(foot + Vector2(-16, -6), Vector2(32, 12)), false, Color(1, 1, 1, 0.5))
	var region: Rect2 = PixelArt.walk_region(look, frame)
	if sit:  # 앉음: 다리 다섯 줄을 뺌
		region.size.y -= 5.0
	var s2: Vector2 = region.size * DOT
	_stand.draw_set_transform(foot, 0.0, Vector2(-1.0 if look == PixelArt.Look.SIDE and dir.x < 0.0 else 1.0, 1.0))
	_stand.draw_texture_rect_region(sheet, Rect2(Vector2(-s2.x / 2.0, -s2.y), s2), region, Color(1, 1, 1, float(p.alpha)))
	_stand.draw_set_transform(Vector2.ZERO)


## 마을에 남는 것: 돌무덤 (바위 그림) · 잠든 늑대 (다리를 접고 붕대)
func _draw_prop(p: Dictionary) -> void:
	var at := Vector2(p.cell) + Vector2(int(p.get("wide", 1)) / 2.0, 0.95)
	match String(p.art):
		"cairn":
			_sprite(PixelArt.td_object("rock"), at)
		"sleeper":
			var tex: Texture2D = PixelArt.unit("wolf")
			var region := Rect2(0, 0, tex.get_width(), tex.get_height() - 5)
			var s: Vector2 = region.size * DOT
			var foot: Vector2 = to_view(at) + Vector2(0, roundf(sin(_clock * 1.2 + at.x)) * 0.5)
			_stand.draw_texture_rect_region(tex, Rect2(foot - Vector2(s.x / 2.0, s.y), s), region)
			_stand.draw_rect(Rect2(foot + Vector2(-6, -12), Vector2(6, 10)), Color("f4ecd8"))
			_stand.draw_rect(Rect2(foot + Vector2(-6, -8), Vector2(6, 2)), Color("c9bda6"))
		"miner":  # 갱도에서 나온 광부: 머리에 붕대
			var sheet: Texture2D = art("people/walk/dwarf_b")
			var body: Rect2 = PixelArt.walk_region(PixelArt.Look.DOWN, 0)
			var spot: Vector2 = to_view(at)
			_stand.draw_texture_rect(_shadow(), Rect2(spot + Vector2(-16, -6), Vector2(32, 12)), false, Color(1, 1, 1, 0.5))
			_stand.draw_texture_rect_region(sheet, Rect2(spot - Vector2(body.size.x, body.size.y * 2.0), body.size * DOT), body)
			_stand.draw_rect(Rect2(spot + Vector2(-12, -44), Vector2(24, 6)), Color("f4ecd8"))
			_stand.draw_rect(Rect2(spot + Vector2(4, -40), Vector2(4, 4)), Color("d8455a"))
		"plaque":  # 벽의 새 이름
			var top: Vector2 = to_view(Vector2(p.cell)) + Vector2(4, 6)
			_stand.draw_rect(Rect2(top, Vector2(24, 16)), Color("2a2440"))
			_stand.draw_rect(Rect2(top + Vector2(2, 2), Vector2(20, 12)), Color("b9c4da"))
			for i in 2:
				_stand.draw_rect(Rect2(top + Vector2(5, 5 + i * 4), Vector2(14 - i * 4, 2)), Color("4a5478"))
		_:
			_sprite(art(String(p.art)), at, String(p.art))


## 광차 (드워프): 20초마다 수레 길을 지나감
func _add_cart(items: Array[Dictionary]) -> void:
	for y in logic.data.rows.size():
		if logic.data.rows[y].contains("r"):
			var x: float = fmod(_clock + 14.0, CART_EVERY) * 5.0
			if x < logic.data.size.x - 1.0:
				items.append({"y": y + 0.85, "tex": art("mine_cart"), "x": x + 0.5, "light": "mine_cart"})
			return


static var _shadow_tex: ImageTexture


## 발밑 그림자 (도트 타원)
static func _shadow() -> ImageTexture:
	if _shadow_tex == null:
		var img := Image.create(16, 6, false, Image.FORMAT_RGBA8)
		for y in 6:
			for x in 16:
				var d := Vector2((x + 0.5 - 8.0) / 8.0, (y + 0.5 - 3.0) / 3.0)
				if d.length_squared() <= 1.0:
					img.set_pixel(x, y, Color(0.05, 0.03, 0.08))
		_shadow_tex = ImageTexture.create_from_image(img)
	return _shadow_tex


func _draw_names() -> void:
	for b in logic.data.buildings:
		var open: bool = logic.is_open(b)
		var at: Vector2 = to_view(Vector2(b.cell.x + b.size.x / 2.0, b.cell.y + b.size.y))
		_tag(at + Vector2(0, 13), String(b.name), Color("ffd98a") if String(b.id) == open_building else Color(1, 1, 1, 1.0 if open else 0.65))
		if not open:
			_tag(at + Vector2(0, 27), "🔒 적대" if logic.hostile() else "🔒 호감 %d" % int(b.get("favor", 0)), Color(1.0, 0.72, 0.62))
	if not _bubble.is_empty():
		_tag(to_view(_bubble.who.pos) + Vector2(0, -56), String(_bubble.text), Color("fff2c8"))


func _tag(at: Vector2, text: String, color: Color) -> void:
	var font: Font = get_theme_default_font()
	var pos := Vector2(at.x - 80.0, at.y)
	_names.draw_string_outline(font, pos, text, HORIZONTAL_ALIGNMENT_CENTER, 160, 12, 5, Color(0.07, 0.04, 0.09, 0.95))
	_names.draw_string(font, pos, text, HORIZONTAL_ALIGNMENT_CENTER, 160, 12, color)
