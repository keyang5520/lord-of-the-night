## 종족 마을 풍경 (C-337): 창을 꽉 채우는 그림 한 장 (도트 576×324, 1152×648 창에서 2배) 위에 건물 · 꾸밈 · 사람을 y 순서로.
## 자리는 모두 도트 (data/villages/<마을>_land.json, 그림의 아래 가운데). 미라벨은 안 그림, 누르기만 (C-333).
## 마을 사람은 자기 길 (walks) 위만 오감. 빛 = village_light.gdshader. 규칙은 VillageLogic, 창은 VillageScreen
class_name VillageView
extends Control

const CROP_SIDE: float = 29.0  # 창을 덮느라 왼쪽 · 오른쪽이 잘리는 한도 (도트)
const CROP_TOP: float = 36.0  # 위쪽이 잘리는 한도 (도트)
const MIRROR_DIM: float = 0.6  # 한도까지 키워도 남는 자리: 땅 그림을 뒤집어 이은 것의 밝기
const LAND := Vector2(576, 324)  # 풍경 크기 (도트)
const STEP: float = 16.0  # 옛 한 칸 = 16도트 (속도 · 거리 값을 옮길 때)
const ART: String = "res://assets/pixel/village/%s.png"
const UNLIT: float = 2.0  # 셰이더 약속: 빨강 +2 = 밤빛을 안 받음
const MAX_LIGHTS: int = 32  # village_light.gdshader와 같은 수
const LOOK_NEAR: float = 48.0  # 늑대 어른이 마우스 쪽으로 고개를 돌리는 거리 (도트)
const HOVER: float = 1.35  # 마우스를 올린 건물 밝기 (1.5부터는 셰이더 약속과 겹침)
const EDGE := Color("ffd94a")  # 마우스를 올린 건물의 노란 테두리
const EDGE_WIDE: int = 2  # 테두리 굵기 (도트)
## 다 가진 뒤 (C-322 「무거운 짐」): 고블린이 마우스를 피해 주머니를 감싸는 거리 (도트)
const PURSE_NEAR: float = 38.0
const FALL_COLOR := Color("8fe0f0")
const FALL_SPEED: float = 40.0  # 폭포 물줄기 (1초에 도트)
const CART_SPEED: float = 20.0  # 광차 (1초에 도트)
const SITTERS: int = 5  # 늑대 어른: 앞 다섯은 앉음
const WOLF_WALKERS: int = 3  # 그다음 셋은 걸음, 나머지는 새끼
const LOST_GHOSTS: int = 5  # 망령: 앞 다섯이 이름을 잃은 망령 (이름을 찾으면 떠남)

static var _tex: Dictionary = {}
static var _edges: Dictionary = {}

var logic: VillageLogic
var dot: float = 2.0  # 도트 확대. 창에 맞춰 바뀜 (fit). 그리기 · 누르기 · 빛이 모두 이 값을 씀
var _window := Vector2(1152, 648)  # 지금 창 크기
var pointer: Vector2 = Vector2.INF  # 마우스가 있는 자리 (도트, 화면 밖 = INF)
var hover: String = ""  # 마우스를 올린 건물
var open_building: String = ""
var people: Array[Dictionary] = []  # {kind, file, pos (도트), line, at, goal, wait, dir, moving, …}
var _land: Dictionary = {}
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


## 꾸밈 그림: "td:이름" = 영지 물건 그림, 나머지 = 마을 그림
static func item_art(file: String) -> Texture2D:
	return PixelArt.td_object(file.trim_prefix("td:")) if file.begins_with("td:") else art(file)


## 그림의 보이는 도트 바깥쪽 두 도트를 두른 노란 테두리 (사방 2도트 넓힌 그림). 처음 올릴 때 한 번 만듦
static func edge_of(file: String) -> Texture2D:
	if not _edges.has(file):
		var tex: Texture2D = art(file)
		if tex == null:
			_edges[file] = null
			return null
		var src: Image = tex.get_image()
		if src.is_compressed():
			src.decompress()
		var w: int = src.get_width()
		var h: int = src.get_height()
		var solid := func(x: int, y: int) -> bool: return x >= 0 and y >= 0 and x < w and y < h and src.get_pixel(x, y).a > 0.5
		var out := Image.create(w + EDGE_WIDE * 2, h + EDGE_WIDE * 2, false, Image.FORMAT_RGBA8)
		for y in out.get_height():
			for x in out.get_width():
				var sx: int = x - EDGE_WIDE
				var sy: int = y - EDGE_WIDE
				if solid.call(sx, sy):
					continue
				var near: bool = false
				for d in range(1, EDGE_WIDE + 1):  # 상하좌우 두 걸음 안에 보이는 도트
					near = near or solid.call(sx - d, sy) or solid.call(sx + d, sy) or solid.call(sx, sy - d) or solid.call(sx, sy + d)
				if near:
					out.set_pixel(x, y, EDGE)
		_edges[file] = ImageTexture.create_from_image(out)
	return _edges[file]


func setup(p_logic: VillageLogic) -> void:
	logic = p_logic
	_land = logic.data.land_data()


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rng.seed = hash(logic.data.id) + logic.night.day
	refresh_props()
	_make_people()
	var tint: Color = logic.data.tint()
	_mat = ShaderMaterial.new()
	_mat.shader = load("res://scripts/village/village_light.gdshader")
	_mat.set_shader_parameter("tint", Vector3(tint.r, tint.g, tint.b))
	_ground = _layer("VillageGround", _draw_ground, _mat)
	_stand = _layer("VillageStand", _draw_stand, _mat)
	_stand.clip_contents = true  # 광차가 풍경 밖 (거울 그림 위)으로 안 나감
	_names = _layer("VillageNames", _draw_names, null)
	_make_lights()
	fit(get_viewport_rect().size)


## 창을 덮을 만큼 키움 (비율 그대로, 잘리는 한도까지). 가로는 가운데, 세로는 아래를 맞춤
static func dot_for(window: Vector2) -> float:
	return minf(maxf(window.x / LAND.x, window.y / LAND.y), minf(window.x / (LAND.x - CROP_SIDE * 2.0), window.y / (LAND.y - CROP_TOP)))


func fit(window: Vector2) -> void:
	_window = window
	dot = dot_for(window)
	size = LAND * dot
	position = Vector2((window.x - size.x) / 2.0, window.y - size.y)
	_mat.set_shader_parameter("dot_size", dot)
	_mat.set_shader_parameter("land_at", position)
	_ground.queue_redraw()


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


## 놀이 · 부탁 뒤: 사람 · 소품 · 불빛을 다시
func rebuild() -> void:
	refresh_props()
	people.clear()
	_bubble = {}
	_make_people()
	_lights.clear()
	_make_lights()
	_ground.queue_redraw()


## 마을에 남는 것 (부탁 결과에 따라)
func refresh_props() -> void:
	_props = logic.data.props_for(logic.quest_result())


# ── 좌표 · 누르기 ─────────────────────────────────────────

## 도트 자리 → 이 노드 안 자리
func to_view(at: Vector2) -> Vector2:
	return at * dot


## 건물 · 큰 모닥불 · 포탈이 선 자리 (도트, 그림의 아래 가운데)
func spot(bid: String) -> Vector2:
	return logic.data.spot(bid)


## 눌리는 것 모두 (건물 · 포탈 · 큰 모닥불)
func clickables() -> Array[Dictionary]:
	return logic.data.clickables()


## 누른 자리의 건물: 그림의 보이는 도트로만, 앞 (y가 큰 것)부터. 꾸밈 그림에 가려도 눌림
func building_at_point(pos: Vector2) -> Dictionary:
	var list: Array[Dictionary] = clickables()
	list.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return spot(String(a.id)).y > spot(String(b.id)).y)
	for b: Dictionary in list:
		var tex: Texture2D = art(String(b.id))
		var rect: Rect2 = _rect_of(b, tex)
		if rect.has_point(pos) and (tex == null or PixelArt.opaque_at(tex, (pos - rect.position) / dot)):
			return b
	return {}


## 그 건물이 눌리는 한 점 (이 노드 안 좌표, 없으면 INF): 그림의 보이는 도트 가운데 다른 건물에 안 가린 곳. 테스트 · 안내가 씀
func press_point(bid: String) -> Vector2:
	var b: Dictionary = logic.data.building(bid)
	if b.is_empty() or not spot(bid).is_finite():
		return Vector2.INF
	var rect: Rect2 = _rect_of(b, art(bid))
	for fy: float in [0.6, 0.45, 0.75, 0.3, 0.9, 0.15]:
		for fx: float in [0.5, 0.35, 0.65, 0.2, 0.8]:
			var pos: Vector2 = rect.position + rect.size * Vector2(fx, fy)
			if not Rect2(-position, _window).has_point(pos):  # 창 밖으로 잘린 곳
				continue
			if String(building_at_point(pos).get("id", "")) == bid:
				return pos
	return Vector2.INF


## 누른 자리의 마을 사람 ({} = 없음). 다 흐려진 망령은 안 눌림
func person_at_point(pos: Vector2) -> Dictionary:
	for p in people:
		if float(p.alpha) > 0.3 and (to_view(p.pos) + Vector2(0, -7) * dot).distance_to(pos) < 13.0 * dot:
			return p
	return {}


## 부탁이 남긴 사람 (C-322, 말이 있는 소품)
func prop_at_point(pos: Vector2) -> Dictionary:
	for q in _props:
		if String(q.get("say", "")) != "" and (to_view(q.at) + Vector2(0, -7) * dot).distance_to(pos) < 14.0 * dot:
			return q
	return {}


## 마우스 자리 (이 노드 안 좌표, 밖이면 INF) → 올린 건물에 노란 테두리. 누를 것이 있으면 true
func point_at(pos: Vector2) -> bool:
	var inside: bool = pos.is_finite() and Rect2(Vector2.ZERO, size).has_point(pos)
	pointer = pos / dot if inside else Vector2.INF
	hover = String(building_at_point(pos).get("id", "")) if inside else ""
	return hover != "" or (inside and not (person_at_point(pos).is_empty() and prop_at_point(pos).is_empty()))


# ── 길 ────────────────────────────────────────────────

static func _points(list: Array) -> Array[Vector2]:
	var out: Array[Vector2] = []
	for p: Array in list:
		out.append(Vector2(float(p[0]), float(p[1])))
	return out


static func line_length(line: Array[Vector2]) -> float:
	var total: float = 0.0
	for i in range(1, line.size()):
		total += line[i - 1].distance_to(line[i])
	return total


## 꺾은선 위에서 처음부터 at도트 간 자리
static func line_point(line: Array[Vector2], at: float) -> Vector2:
	if line.is_empty():
		return Vector2.ZERO
	var left: float = maxf(at, 0.0)
	for i in range(1, line.size()):
		var part: float = line[i - 1].distance_to(line[i])
		if left <= part and part > 0.0:
			return line[i - 1].lerp(line[i], left / part)
		left -= part
	return line[-1]


## 자리에서 가장 가까운 꺾은선 위의 점 → [거리, 처음부터 잰 길이]
static func line_near(line: Array[Vector2], pos: Vector2) -> Array[float]:
	var best: Array[float] = [INF, 0.0]
	var walked: float = 0.0
	for i in range(1, line.size()):
		var on: Vector2 = Geometry2D.get_closest_point_to_segment(pos, line[i - 1], line[i])
		if on.distance_to(pos) < best[0]:
			best = [on.distance_to(pos), walked + line[i - 1].distance_to(on)]
		walked += line[i - 1].distance_to(line[i])
	return best


## 자리에서 가장 가까운 걷는 길 (자기 길 안에서만 오감)
func _walk_for(pos: Vector2) -> Dictionary:
	var out: Dictionary = {}
	var near: float = INF
	for raw: Array in _land.get("walks", []):
		var line: Array[Vector2] = _points(raw)
		var hit: Array[float] = line_near(line, pos)
		if hit[0] < near:
			near = hit[0]
			out = {"line": line, "at": hit[1]}
	return out


# ── 사람 ───────────────────────────────────────────────

func _make_people() -> void:
	var race: String = logic.data.race
	var list: Array = _land.get("people", [])
	var gone: int = mini(VillageNames.found(logic.night), LOST_GHOSTS) if race == "wraith" else 0  # 이름을 찾은 망령은 떠남 (C-322)
	var seats: Array[Vector2] = _points(_land.get("seats", []))
	var pups: Array[Vector2] = _points(_land.get("pups", []))
	var work: Array = _land.get("work", [])
	var meet: Array[Vector2] = _points(_land.get("meet", []))
	for i in range(gone, list.size()):
		var row: Dictionary = list[i]
		var p: Dictionary = {"kind": "walk", "file": String(row.file), "pos": Vector2(float(row.x), float(row.y)), "wait": _rng.randf_range(0.0, 2.0), "dir": Vector2.DOWN, "moving": false, "alpha": 1.0, "speed": 1.5 * STEP, "rest": Vector2(1.0, 4.0)}
		match race:
			"were":
				if i < SITTERS and i < seats.size():
					p.kind = "sit"
					p.pos = seats[i]
				elif i >= SITTERS + WOLF_WALKERS and pups.size() >= 2:
					p.kind = "pup"
					p.speed = 3.5 * STEP
					p.rest = Vector2(0.3, 2.0)
					p.line = pups
					p.at = line_near(pups, p.pos)[1]
					p.pos = line_point(pups, p.at)
					p.meet = pups[1 + (i - SITTERS - WOLF_WALKERS) % maxi(pups.size() - 2, 1)]  # 달맞이: 모닥불 앞 (길의 가운데 셋)
			"goblin":
				p.speed = 3.0 * STEP
				p.rest = Vector2(0.2, 1.2)
			"wraith":
				p.kind = "ghost"
				p.fade = _rng.randf_range(4.0, 8.0)
				if i - gone < meet.size():
					p.meet = meet[i - gone]  # 자정 미사
			"dwarf":
				if i < work.size():
					p.kind = "work"
					p.pos = Vector2(float(work[i][0]), float(work[i][1]))
					p.dir = Vector2(float(work[i][2]), 0.0)
				elif i - work.size() < meet.size():
					p.meet = meet[i - work.size()]  # 교대 맥주: 주점 앞
		if String(p.kind) == "walk":
			var road: Dictionary = _walk_for(p.pos)
			if road.is_empty():
				p.kind = "stand"
			else:
				p.line = road.line
				p.at = road.at
				p.pos = line_point(p.line, p.at)
		if p.has("line"):
			p.goal = p.at
		if p.has("meet") and logic.gathering():
			p.pos = p.meet
		people.append(p)


func _fire() -> Vector2:
	return spot(VillageData.FIRE) - Vector2(0, 8)


func _live(p: Dictionary, delta: float) -> void:
	p.moving = false
	if p.has("meet") and logic.gathering():
		p.alpha = 1.0
		var gap: Vector2 = (p.meet as Vector2) - (p.pos as Vector2)
		p.moving = gap.length() > 0.5
		p.dir = gap if p.moving else Vector2.UP
		p.pos = (p.pos as Vector2).move_toward(p.meet, float(p.speed) * delta)
		p.away = true  # 모임이 끝나면 자기 길로 돌아감
		return
	p.purse = logic.data.race == "goblin" and logic.quest_result() == "all" and (p.pos as Vector2).distance_to(pointer) < PURSE_NEAR
	if p.purse:  # 혼자 다 가진 영주 (C-322): 멈춰 등 돌리고 주머니를 움켜쥠
		p.dir = (p.pos as Vector2) - pointer
		if _bubble.is_empty():
			_bubble = {"who": p, "text": "(주머니를 움켜쥔다)", "left": 1.6}
		return
	match String(p.kind):
		"sit":
			p.dir = (pointer if (p.pos as Vector2).distance_to(pointer) <= LOOK_NEAR else _fire()) - (p.pos as Vector2)
			return
		"work", "stand":
			return
		"ghost":
			p.fade = float(p.fade) - delta
			p.alpha = clampf(float(p.fade), 0.0, 1.0) if float(p.fade) > 0.0 else clampf(-float(p.fade), 0.0, 1.0)
			if float(p.fade) > 0.0 and float(p.fade) - delta <= 0.0:  # 다 흐려졌다: 다른 자리에서 다시
				var spots: Array[Vector2] = _points(_land.get("spots", []))
				if not spots.is_empty():
					p.pos = spots[_rng.randi_range(0, spots.size() - 1)]
				p.fade = -delta
			elif float(p.fade) <= -1.0:
				p.fade = _rng.randf_range(4.0, 8.0)
			return
	if not p.has("line"):
		return
	var line: Array[Vector2] = p.line
	if bool(p.get("away", false)):  # 모임 자리에서 자기 길로
		var back: Vector2 = line_point(line, float(p.at))
		p.dir = back - (p.pos as Vector2)
		p.moving = true
		p.pos = (p.pos as Vector2).move_toward(back, float(p.speed) * delta)
		p.away = (p.pos as Vector2).distance_to(back) > 0.5
		return
	if absf(float(p.goal) - float(p.at)) < 0.5:
		p.wait = float(p.wait) - delta
		if float(p.wait) <= 0.0:
			p.goal = _rng.randf_range(0.0, line_length(line))
			var rest: Vector2 = p.rest
			p.wait = _rng.randf_range(rest.x, rest.y)
		return
	var before: Vector2 = p.pos
	p.at = move_toward(float(p.at), float(p.goal), float(p.speed) * delta)
	p.pos = line_point(line, float(p.at))
	p.dir = (p.pos as Vector2) - before
	p.moving = true


func _process(delta: float) -> void:
	_clock += delta
	for p in people:
		_live(p, delta)
	if not _bubble.is_empty():
		_bubble.left = float(_bubble.left) - delta
		if float(_bubble.left) <= 0.0:
			_bubble = {}
	_push_lights()
	if _land.has("falls"):
		_ground.queue_redraw()
	_stand.queue_redraw()
	_names.queue_redraw()


# ── 빛 ─────────────────────────────────────────────────

func _make_lights() -> void:
	for l: Dictionary in _land.get("lights", []):
		var c: Array = l.get("color", [1.0, 0.69, 0.27])
		_lights.append({"at": Vector2(float(l.x), float(l.y)), "r": float(l.r), "k": float(l.k), "color": Color(float(c[0]), float(c[1]), float(c[2])), "fire": bool(l.get("fire", false)),
			"of": String(l.get("of", "")), "name_light": int(l.get("name_light", 0))})
	for p in _props:
		if String(p.art) in ["post_lamp", "candle_stand"]:
			_lights.append({"at": (p.at as Vector2) - Vector2(0, 2), "r": 2.0 * STEP, "k": 0.4, "color": logic.data.glow(), "fire": false, "of": "", "name_light": 0})
	if _lights.size() > MAX_LIGHTS:
		_lights.resize(MAX_LIGHTS)


## 수도원의 번호 붙은 촛대 (1 ~ 6)는 찾은 이름 수만큼 켜짐 (C-322). 번호 없는 것은 늘
func candle_lit(number: int) -> bool:
	return number <= 0 or number <= VillageNames.found(logic.night)


func _push_lights() -> void:
	var base: Vector2 = global_position
	var spots: PackedVector4Array = []
	var colors: PackedVector3Array = []
	for l in _lights:
		var k: float = float(l.k) * (_flicker() if bool(l.fire) else 1.0)
		if not candle_lit(int(l.name_light)):
			k = 0.0
		elif String(l.of) == VillageData.GATE:  # 포탈 (C-335): 이어짐 · 숨 쉼 · 꺼짐
			k *= gate_light()
		elif String(l.of) != "" and not logic.is_open(logic.data.building(String(l.of))):
			k *= 0.35
		var at: Vector2 = base + to_view(l.at)
		spots.append(Vector4(at.x, at.y, float(l.r) * dot, k))
		var c: Color = l.color
		colors.append(Vector3(c.r, c.g, c.b))
	_mat.set_shader_parameter("light_count", spots.size())
	_mat.set_shader_parameter("lights", spots)
	_mat.set_shader_parameter("light_colors", colors)


## 포탈 빛 (C-335): 이어짐 = 늘 · 누를 수 있음 = 은은하게 숨 쉼 (2.4초에 한 번) · 꺼짐 = 0
func gate_light() -> float:
	match logic.gate_state():
		"open":
			return 1.0
		"ready":
			return 0.45 + 0.25 * sin(_clock * TAU / 2.4)
	return 0.0


## 모닥불 · 화로: 0.9 ~ 1.1로 일렁임
func _flicker() -> float:
	return 1.0 + 0.1 * sin(_clock * 7.0) * sin(_clock * 3.1 + 1.0)


# ── 그리기 ─────────────────────────────────────────────

func _rect_of(b: Dictionary, tex: Texture2D) -> Rect2:
	var foot: Vector2 = to_view(spot(String(b.id)))
	var s: Vector2 = Vector2(tex.get_size()) * dot if tex != null else Vector2(STEP, STEP) * 2.0 * dot
	return Rect2(foot - Vector2(s.x / 2.0, s.y), s)


func _draw_ground() -> void:
	var land: Texture2D = art("land/" + logic.data.id)
	if land != null:
		_draw_mirrors(land)
		_ground.draw_texture_rect(land, Rect2(Vector2.ZERO, LAND * dot), false)
	else:
		_ground.draw_rect(Rect2(Vector2.ZERO, LAND * dot), Color(0.2, 0.22, 0.2))
	for f: Array in _land.get("falls", []):  # 폭포: 폭 6도트에 한 줄씩, 1×5도트 밝은 줄이 아래로
		var area := Rect2(float(f[0]), float(f[1]), float(f[2]), float(f[3]))
		for i in int(area.size.x / 6.0):
			var x: float = area.position.x + 3.0 + i * 6.0
			var y: float = fposmod(_clock * FALL_SPEED + i * 37.0, area.size.y + 5.0) - 5.0
			var top: float = maxf(y, 0.0)
			var bottom: float = minf(y + 5.0, area.size.y)
			if bottom > top:
				_ground.draw_rect(Rect2(to_view(Vector2(x, area.position.y + floorf(top))), Vector2(1.0, floorf(bottom - top)) * dot), Color(FALL_COLOR, 0.85))


## 풍경 밖에 남는 자리 (아주 긴 창 · 4:3): 땅 그림을 거울처럼 뒤집어 이음. 이음매가 안 벌어지게 1픽셀 겹침
func _draw_mirrors(land: Texture2D) -> void:
	var dim := Color(MIRROR_DIM, MIRROR_DIM, MIRROR_DIM)
	var rect := Rect2(Vector2.ZERO, size)
	if position.x > 0.0:
		for right: float in [1.0, size.x * 2.0 - 1.0]:  # 뒤집은 그림의 오른쪽 끝
			_ground.draw_set_transform(Vector2(right, 0.0), 0.0, Vector2(-1.0, 1.0))
			_ground.draw_texture_rect(land, rect, false, dim)
	if position.y > 0.0:
		_ground.draw_set_transform(Vector2(0.0, 1.0), 0.0, Vector2(1.0, -1.0))
		_ground.draw_texture_rect(land, rect, false, dim)
	_ground.draw_set_transform(Vector2.ZERO)


func _draw_stand() -> void:
	var items: Array[Dictionary] = []  # {y: 앞뒤 순서, rank: 같은 y면 건물 0 → 꾸밈 1 → 사람 2}
	for b in clickables():
		items.append({"y": spot(String(b.id)).y, "rank": 0, "b": b})
	for it: Dictionary in _land.get("items", []):
		items.append({"y": float(it.get("sort", it.y)), "rank": 1, "item": it})
	for p in _props:
		items.append({"y": (p.at as Vector2).y + (40.0 if String(p.art) == "plaque" else 0.0), "rank": 1, "prop": p})  # 벽에 거는 것은 그 건물 다음에
	for p in people:
		items.append({"y": (p.pos as Vector2).y, "rank": 2, "who": p})
	var carts: Dictionary = _land.get("carts", {})
	for start in carts.get("xs", []):  # 광차: 오른쪽으로, 화면 밖으로 나가면 왼쪽에서 다시
		var x: float = fposmod(float(start) + _clock * CART_SPEED + 24.0, LAND.x + 48.0) - 24.0
		items.append({"y": float(carts.y), "rank": 1, "item": {"art": "mine_cart", "x": x, "y": float(carts.y)}})
	items.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a.y) < float(b.y) if float(a.y) != float(b.y) else int(a.rank) < int(b.rank))
	for it in items:
		if it.has("b"):
			_draw_building(it.b)
		elif it.has("who"):
			_draw_person(it.who)
		elif it.has("prop"):
			_draw_prop(it.prop)
		else:
			_draw_item(it.item)


## 꾸밈 한 장: 아래 가운데가 (x, y). corner면 (x, y)가 왼쪽 위
func _draw_item(it: Dictionary) -> void:
	var file: String = String(it.art)
	var number: int = int(it.get("name_light", 0))
	if not candle_lit(number):
		file = "candle_out"
	var tex: Texture2D = item_art(file)
	if tex == null:
		return
	var s: Vector2 = Vector2(tex.get_size()) * dot
	var at: Vector2 = to_view(Vector2(float(it.x), float(it.y)))
	var rect := Rect2(at, s) if bool(it.get("corner", false)) else Rect2(at - Vector2(s.x / 2.0, s.y), s)
	var mod := Color.WHITE
	if it.has("mod"):
		mod = Color(float(it.mod[0]), float(it.mod[1]), float(it.mod[2]))
	var flip: bool = bool(it.get("flip", false))
	if flip:
		_stand.draw_set_transform(Vector2(rect.position.x * 2.0 + rect.size.x, 0.0), 0.0, Vector2(-1.0, 1.0))
	_stand.draw_texture_rect(tex, rect, false, mod)
	var lit: Texture2D = art("lights/" + file) if not file.begins_with("td:") else null
	if lit != null:
		var k: float = _flicker() if file == "td:torch_1" else 1.0
		_stand.draw_texture_rect(lit, rect, false, Color(minf(k, 1.0) + UNLIT, k, k))
	if flip:
		_stand.draw_set_transform(Vector2.ZERO)


## 아래 가운데가 at (도트)에 오게 한 장 + 불빛 그림
func _sprite(tex: Texture2D, at: Vector2, light: String = "", mod: Color = Color.WHITE) -> void:
	if tex == null:
		return
	var s: Vector2 = Vector2(tex.get_size()) * dot
	var rect := Rect2(to_view(at) - Vector2(s.x / 2.0, s.y), s)
	_stand.draw_texture_rect(tex, rect, false, mod)
	var lit: Texture2D = art("lights/" + light) if light != "" else null
	if lit != null:
		_stand.draw_texture_rect(lit, rect, false, Color(1.0 + UNLIT, 1, 1))


func _draw_building(b: Dictionary) -> void:
	var bid: String = String(b.id)
	var tex: Texture2D = art(bid)
	var rect: Rect2 = _rect_of(b, tex)
	var open: bool = logic.is_open(b) or bid == VillageData.FIRE
	if tex == null:
		_stand.draw_rect(rect.grow(-2), Color(0.45, 0.35, 0.3))
		return
	var mod: Color = Color.WHITE if open else Color(0.5, 0.5, 0.56)
	if bid == hover:  # 누를 수 있다는 표시: 한 단 밝게
		mod = Color(mod.r * HOVER, mod.g * HOVER, mod.b * HOVER)
	_stand.draw_texture_rect(tex, rect, false, mod)
	var lit: Texture2D = art("lights/" + bid)
	if bid == VillageData.GATE:
		if lit != null:
			_stand.draw_texture_rect(lit, rect, false, Color(1.0 + UNLIT, 1, 1, gate_light()))
	elif lit != null and open:
		var k: float = _flicker() if bid in [VillageData.FIRE, "trade_fire", "smith"] else 1.0
		_stand.draw_texture_rect(lit, rect, false, Color(minf(k, 1.0) + UNLIT, k, k))
	if bid == hover:  # 노란 테두리 (C-337): 밤빛을 안 받음. 이 건물 바로 다음에 그려 앞에 선 사람은 그 위에
		var edge: Texture2D = edge_of(bid)
		if edge != null:
			_stand.draw_texture_rect(edge, rect.grow(EDGE_WIDE * dot), false, Color(1.0 + UNLIT, 1, 1))


func _draw_person(p: Dictionary) -> void:
	var foot: Vector2 = to_view(p.pos)
	if String(p.kind) == "pup":
		var tex: Texture2D = PixelArt.unit("wolf")
		var hop: float = dot * float(int(_clock * 9.0) % 2) if bool(p.moving) else 0.0
		var s: Vector2 = Vector2(tex.get_size()) * dot
		_stand.draw_set_transform(foot - Vector2(0, hop), 0.0, Vector2(-1.0 if (p.dir as Vector2).x < 0.0 else 1.0, 1.0))
		_stand.draw_texture_rect(tex, Rect2(Vector2(-s.x / 2.0, -s.y), s), false)
		_stand.draw_set_transform(Vector2.ZERO)
		return
	var sheet: Texture2D = art("people/walk/" + String(p.file))
	if sheet == null:
		return
	var dir: Vector2 = p.dir
	var sit: bool = String(p.kind) == "sit"
	var work: bool = String(p.kind) == "work"
	var look: int = PixelArt.Look.DOWN
	if bool(p.moving) or sit or work or bool(p.get("purse", false)) or (p.has("meet") and logic.gathering()):
		look = PixelArt.Look.SIDE if absf(dir.x) >= absf(dir.y) else (PixelArt.Look.UP if dir.y < 0.0 else PixelArt.Look.DOWN)
	var frame: int = [1, 0, 2, 0][int(_clock / 0.15) % 4] if bool(p.moving) and String(p.kind) != "ghost" else 0
	if work:  # 망치질: 몸을 굽혔다 폄
		foot.y += dot if fmod(_clock + (p.pos as Vector2).x, 0.9) < 0.25 else 0.0
	if String(p.kind) == "ghost":
		foot.y -= 2.0 * dot + roundf(sin(_clock * 1.6 + (p.pos as Vector2).x) * 2.0) * dot / 2.0
	else:
		_stand.draw_texture_rect(_shadow(), _dots(foot, -8, -3, 16, 6), false, Color(1, 1, 1, 0.5))
	var region: Rect2 = PixelArt.walk_region(look, frame)
	if sit:  # 앉음: 다리 다섯 줄을 뺌
		region.size.y -= 5.0
	var s2: Vector2 = region.size * dot
	_stand.draw_set_transform(foot, 0.0, Vector2(-1.0 if look == PixelArt.Look.SIDE and dir.x < 0.0 else 1.0, 1.0))
	_stand.draw_texture_rect_region(sheet, Rect2(Vector2(-s2.x / 2.0, -s2.y), s2), region, Color(1, 1, 1, float(p.alpha)))
	_stand.draw_set_transform(Vector2.ZERO)


## 마을에 남는 것: 돌무덤 (바위 그림) · 잠든 늑대 (다리를 접고 붕대) · 광부 · 새 이름 · 그 밖의 그림
func _draw_prop(p: Dictionary) -> void:
	var at: Vector2 = p.at
	match String(p.art):
		"cairn":
			_sprite(PixelArt.td_object("rock"), at)
		"sleeper":
			var tex: Texture2D = PixelArt.unit("wolf")
			var region := Rect2(0, 0, tex.get_width(), tex.get_height() - 5)
			var s: Vector2 = region.size * dot
			var foot: Vector2 = to_view(at) + Vector2(0, roundf(sin(_clock * 1.2 + at.x)) * 0.25 * dot)
			_stand.draw_texture_rect_region(tex, Rect2(foot - Vector2(s.x / 2.0, s.y), s), region)
			_stand.draw_rect(_dots(foot, -3, -6, 3, 5), Color("f4ecd8"))
			_stand.draw_rect(_dots(foot, -3, -4, 3, 1), Color("c9bda6"))
		"miner":  # 갱도에서 나온 광부: 머리에 붕대
			var sheet: Texture2D = art("people/walk/dwarf_b")
			var body: Rect2 = PixelArt.walk_region(PixelArt.Look.DOWN, 0)
			var spot_at: Vector2 = to_view(at)
			_stand.draw_texture_rect(_shadow(), _dots(spot_at, -8, -3, 16, 6), false, Color(1, 1, 1, 0.5))
			_stand.draw_texture_rect_region(sheet, Rect2(spot_at - Vector2(body.size.x / 2.0, body.size.y) * dot, body.size * dot), body)
			_stand.draw_rect(_dots(spot_at, -6, -22, 12, 3), Color("f4ecd8"))
			_stand.draw_rect(_dots(spot_at, 2, -20, 2, 2), Color("d8455a"))
		"plaque":  # 벽의 새 이름 (at = 판의 위 가운데)
			var top: Vector2 = to_view(at) + Vector2(-6, 0) * dot
			_stand.draw_rect(_dots(top, 0, 0, 12, 8), Color("2a2440"))
			_stand.draw_rect(_dots(top, 1, 1, 10, 6), Color("b9c4da"))
			for i in 2:
				_stand.draw_rect(_dots(top, 2.5, 2.5 + i * 2, 7 - i * 2, 1), Color("4a5478"))
		_:
			_sprite(art(String(p.art)), at, String(p.art))


## 기준 자리에서 도트로 잰 네모
func _dots(from: Vector2, x: float, y: float, w: float, h: float) -> Rect2:
	return Rect2(from + Vector2(x, y) * dot, Vector2(w, h) * dot)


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
		var at: Vector2 = to_view(spot(String(b.id)))
		_tag(at + Vector2(0, 13), String(b.name), Color("ffd98a") if String(b.id) in [open_building, hover] else Color(1, 1, 1, 1.0 if open else 0.65))
		if not open:
			_tag(at + Vector2(0, 27), "🔒 적대" if logic.hostile() else "🔒 호감 %d" % int(b.get("favor", 0)), Color(1.0, 0.72, 0.62))
	if not _bubble.is_empty():
		_tag(to_view(_bubble.who.pos) + Vector2(0, -28) * dot, String(_bubble.text), Color("fff2c8"))


func _tag(at: Vector2, text: String, color: Color) -> void:
	var font: Font = get_theme_default_font()
	var pos := Vector2(at.x - 80.0, at.y)
	_names.draw_string_outline(font, pos, text, HORIZONTAL_ALIGNMENT_CENTER, 160, 12, 5, Color(0.07, 0.04, 0.09, 0.95))
	_names.draw_string(font, pos, text, HORIZONTAL_ALIGNMENT_CENTER, 160, 12, color)
