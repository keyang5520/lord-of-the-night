class_name PeopleLayer
extends Control
## 영지 지도 위의 사람 층: 영지민 · 동료 · 영주 · 등불 · 솟는 건물을 아래 줄일수록 나중에 그림. TerritoryScene이 GridView 위에 하나 올림.

const RACE_COLORS: Dictionary = {"human": Color(0.95, 0.85, 0.65), "dwarf": Color(0.85, 0.55, 0.3), "werewolf": Color(0.55, 0.7, 0.95)}
var scene: TerritoryScene
var time: float = 0.0
## 일하는 몸짓 시계 (C-012 배속을 조금 따라감, 일시정지면 멈춤)
var _work_time: float = 0.0
## 마지막으로 그린 자리: "p:<id>" · "g:<id>" → 화면 좌표
var _spots: Dictionary = {}
## 누르는 자리 (C-276): 열쇠 → {box 몸 네모, y 발, behind 건물 뒤에 가려짐} · 이번에 그린 사람의 가려짐 (_person이 적음)
var _bodies: Dictionary = {}
var _behind: Dictionary = {}
## _bodies를 적을 때의 카메라 자리: 그 뒤 카메라가 움직였으면 그만큼 옮겨서 봄
var _bodies_origin: Vector2 = Vector2.ZERO
## 오늘의 사람 머리 위 느낌표 자리와 그 사람 열쇠 (C-344): 느낌표를 눌러도 그 사람을 누른 것
var _lie_mark: Rect2 = Rect2()
var _lie_mark_key: String = ""
## 머리 위 아이콘 (C-158): 영지민 id → ResidentBook.head_icon. 기분 계산이 무거워 0.5초마다 다시 구함
var _heads: Dictionary = {}
var _heads_at: float = -1.0
## 공사하던 사람: 열쇠 → 현장 uid (완공된 순간을 앎) · 기뻐하는 사람: 열쇠 → {from 시작 (_work_time), at 자리}
var _crews: Dictionary = {}
var _joys: Dictionary = {}
## 완공하면 두 번 뜀 · 축제에서는 이만큼마다 셋에 하나가 한 번 (초, 임시)
const JOY_TIMES: int = 2
const JOY_GAP: float = 4.0


func _process(delta: float) -> void:
	if scene.modal_up():  # 묻는 창이 떠 있으면 사람도 그 자리에 (시계와 같이 멈춤)
		_step_t = 0.0
		queue_redraw()
		return
	time += delta
	_step_t = delta
	if scene.day_speed > 0 and not scene.day_done:
		_work_time += delta * (1.0 + 0.25 * (scene.day_speed - 1))
	queue_redraw()

# ── 서는 자리 · 보는 쪽 (겹치지 않게) ──────────────────────

## 한 사람이 차지하는 자리 (칸, 발 기준): 큰 머리까지
const BODY_BOX := Rect2(-0.56, -1.75, 1.12, 1.8)
## 비켜설 자리 후보 (칸, 가까운 순)
static var _nudges: Array[Vector2] = []
var _step_t: float = 0.0
## "p:<id>" → {at 지난 자리, off 아직 덜 옮긴 거리, mode, look, flip, moving}
var _moves: Dictionary = {}
## 분수대에 던진 동전 (ComfortVisits): 영지민 id → 던진 때 (time)
var _coins: Dictionary = {}
## 서 있는 사람의 비켜선 자리: 열쇠 → {base, at}. 0.25초마다 다시 봄
var _stands: Dictionary = {}
var _stands_at: float = -1.0

static func _nudge_list() -> Array[Vector2]:
	if _nudges.is_empty():
		for y in range(-3, 5):
			for x in range(-7, 8):
				_nudges.append(Vector2((x + (0.5 if y % 2 != 0 else 0.0)) * 1.2, y * 0.95))
		_nudges.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.length() + (0.4 if a.y < 0.0 else 0.0) < b.length() + (0.4 if b.y < 0.0 else 0.0))
	return _nudges

## 서 있는 사람들을 서로 (일하는 사람 · 소품과도) 안 겹치게 비켜 세움. rows = [{key, at}], taken = 이미 찬 자리
func _spread(rows: Array[Dictionary], taken: Array[Rect2]) -> void:
	var again: bool = time - _stands_at >= 0.25 or _stands_at < 0.0
	var wait: Array[Dictionary] = []
	if again:
		_stands_at = time
		var keys: Dictionary = {}
		for e in rows:
			keys[e.key] = true
		for key: String in _stands.keys():
			if not keys.has(key):
				_stands.erase(key)
	for e in rows:
		var old: Dictionary = _stands.get(e.key, {})
		if old.is_empty() or (old.base as Vector2).distance_to(e.at) > 0.05:
			wait.append(e)
		elif again and _blocked(old.at, taken):
			wait.append(e)
		else:
			e.at = old.at
			taken.append(Rect2(e.at + BODY_BOX.position, BODY_BOX.size))
	for e in wait:
		var base: Vector2 = e.at
		for d in _nudge_list():
			var to: Vector2 = base + d
			if (d == Vector2.ZERO or scene.terr.logistics.walkable(Vector2i(to.floor()))) and not _blocked(to, taken):
				e.at = to
				break
		_stands[e.key] = {"base": base, "at": e.at}
		taken.append(Rect2(e.at + BODY_BOX.position, BODY_BOX.size))

static func _blocked(at: Vector2, taken: Array[Rect2]) -> bool:
	var box := Rect2(at + BODY_BOX.position, BODY_BOX.size).grow(-0.05)
	for r in taken:
		if r.intersects(box):
			return true
	return false

## 그림 자리를 부드럽게: 일 · 서기 · 걷기가 바뀌어 자리가 튀면 걸어서 옮겨 감. 움직인 쪽으로 보는 쪽도 정함
func _glide(key: String, at: Vector2, mode: String) -> Dictionary:
	var m: Dictionary = _moves.get(key, {})
	if m.is_empty():
		m = {"at": at, "to": at, "off": Vector2.ZERO, "mode": mode, "look": PixelArt.Look.DOWN, "flip": 1.0, "moving": false}
		_moves[key] = m
	if m.mode != mode or (mode != "walk" and at.distance_to(m.to) > 0.01):
		m.off = m.at - at
		if (m.off as Vector2).length() > 9.0:  # 아주 먼 곳 (새 아침 · 빨리 감기): 바로 그 자리에
			m.off = Vector2.ZERO
	m.mode = mode
	m.to = at
	if scene.day_speed > 0:  # 일시정지면 그림도 그 자리에 (C-244), 시간이 흐르면 이어서
		m.off = (m.off as Vector2).move_toward(Vector2.ZERO, _step_t * (2.2 * scene.day_speed + (m.off as Vector2).length() * 1.2))
	var now: Vector2 = at + m.off
	var d: Vector2 = now - m.at
	m.at = now
	m.moving = (m.off as Vector2).length() > 0.03 or (mode == "walk" and d.length() > 0.0005)
	if d.length() > 0.0005 and d.length() < 3.0:
		if absf(d.x) >= absf(d.y) * 0.8:
			m.look = PixelArt.Look.SIDE
			m.flip = signf(d.x)
		else:
			m.look = PixelArt.Look.DOWN if d.y > 0.0 else PixelArt.Look.UP
			m.flip = 1.0
	return m

static func _face(m: Dictionary, look: int, flip: float = 1.0) -> void:
	m.look = look
	m.flip = flip

## 일하는 대상 쪽을 봄 (대상 크기에 맞춰 옆 · 위 · 아래)
static func _face_target(m: Dictionary, act: Dictionary) -> void:
	var half: Vector2 = act.get("half", Vector2(0.5, 0.5))
	var d: Vector2 = (act.at as Vector2) - (m.at as Vector2) + Vector2(0, 0.0)
	var over: Vector2 = Vector2(absf(d.x), absf(d.y)) - half
	if over.x >= over.y:
		_face(m, PixelArt.Look.SIDE, -1.0 if d.x < 0.0 else 1.0)
	else:
		_face(m, PixelArt.Look.UP if d.y < 0.0 else PixelArt.Look.DOWN)

## 가만히 서 있을 때: 몇 초마다 다른 쪽을 둘러봄
func _look_around(m: Dictionary, salt: int) -> void:
	if scene.day_speed <= 0:
		return
	var k: int = absi(hash(salt * 31 + int(time / 3.0 + salt * 0.37))) % 5
	if k == 0 or k == 1:
		_face(m, PixelArt.Look.SIDE, -1.0 if k == 0 else 1.0)
	else:
		_face(m, PixelArt.Look.DOWN)

## 그릴 사람 줄의 정렬 · 흔들림 번호: 영지민 = id, 동료 = 키로 만든 수 (C-230: 동료 id h1은 숫자가 아님)
static func _row_salt(row: Dictionary) -> int:
	return int(row.salt) if row.has("salt") else int(row.p.id)

## 지금 고른 사람 (「p:<id>」 · 「h:<id>」, 없으면 "")
var _selected_key: String = ""
## 고른 사람의 ♥ 상대 id (C-256, 0 = 없음) · 이번에 그린 영지민 자리 (칸) · 쌍 → 마지막 하트 시각 · 떠 있는 하트 [{at 칸, start}]
var _bond_other: int = 0
var _person_at: Dictionary = {}
var _bond_last: Dictionary = {}
var _bond_hearts: Array[Dictionary] = []
## ♥인 쌍 (머리 위 아이콘과 같이 0.5초마다 다시 구함)
var _bond_pairs: Array = []

## 하트 도형 (festival_fx와 같은 모양)
func _heart(center: Vector2, r: float, color: Color) -> void:
	if r <= 0.5 or color.a <= 0.0:
		return
	var pts := PackedVector2Array()
	for i in 24:
		var a: float = i * TAU / 24.0
		pts.append(center + Vector2(16.0 * pow(sin(a), 3.0), -(13.0 * cos(a) - 5.0 * cos(2.0 * a) - 2.0 * cos(3.0 * a) - cos(4.0 * a))) * r / 16.0)
	draw_colored_polygon(pts, color)

## ♥인 둘이 가까이 있으면 둘 사이 위로 하트가 떠올랐다 사라짐 (C-256). 시계가 멈춰 있으면 새로 안 띄움
func _draw_bond_hearts(t: TerritoryLogic, grid: GridView, cs: float) -> void:
	var r: TerritoryRules = t.rules
	if scene.day_speed > 0 and not scene.day_done:
		for pair: Array in _bond_pairs:
			if not (_person_at.has(int(pair[0])) and _person_at.has(int(pair[1]))):
				continue
			var a: Vector2 = _person_at[int(pair[0])]
			var b: Vector2 = _person_at[int(pair[1])]
			var key: String = "%d-%d" % [pair[0], pair[1]]
			if a.distance_to(b) <= r.bond_heart_near and (not _bond_last.has(key) or time - float(_bond_last[key]) >= r.bond_heart_every):
				_bond_last[key] = time
				_bond_hearts.append({"at": (a + b) / 2.0, "start": time})
	var keep: Array[Dictionary] = []
	for h in _bond_hearts:
		var k: float = (time - float(h.start)) / r.bond_heart_seconds
		if k >= 1.0:
			continue
		keep.append(h)
		var at: Vector2 = grid.cell_to_screen((h.at as Vector2) - Vector2(0, 0.6 * k)) - Vector2(0, cs * 2.0)
		_heart(at, cs * 0.4 * 0.5, Color(CozyTheme.ROSE, 1.0 - k))
	_bond_hearts = keep

## 이름 있는 동료 한 명 (C-230): 자기 걷기 시트로 걷는 쪽을 보고, 서 있으면 가끔 둘러봄. 일하는 팔 몸짓 · 머리 위 아이콘은 없음
func _draw_town_hunter(row: Dictionary, grid: GridView, cs: float) -> void:
	var move: Dictionary = row.move
	var salt: int = int(row.salt)
	if not move.moving:
		_look_around(move, salt)
	var foot: Vector2 = grid.cell_to_screen(move.at)
	if move.moving and scene.day_speed > 0:
		foot.y -= absf(sin(time * 9.0 + salt)) * cs * 0.06
	if String(row.key) == _selected_key:  # 고른 동료 (C-249): 영지민과 같은 표시
		_pick_ring(foot, cs)
	var tex: Texture2D = PixelArt.hunter(row.hunter)
	if row.has("spar") and not move.moving and SparMotion.COLORS.has(String((row.hunter as Dictionary).get("named", ""))):  # 대련 (C-294)
		_face(move, PixelArt.Look.SIDE, row.spar.flip)
		SparMotion.draw(self, tex, String(row.hunter.named), foot, cs / 16.0, row.spar, _work_time)
		_behind[String(row.key)] = false
		_spots[row.key] = foot - Vector2(0, cs * 1.0)
		_mark_body(String(row.key), foot, cs)
		return
	_person(tex, foot, cs, Color.WHITE, move.at, move.flip, move.look, _walk_frame(move, salt), String(row.key))
	if scene.terr.day_scenes.mate_uid(String(row.hunter.id)) != 0:  # 동료의 낮 (C-309): 자기 물건을 들고 있음
		DaySceneUi.draw_prop(self, String(scene.terr.day_scenes.mate_info().prop), foot, cs, _work_time, float(move.flip))
	_spots[row.key] = foot - Vector2(0, cs * 1.0)
	_mark_body(String(row.key), foot, cs)

## 걸음 칸 (시트): 서기 · 걸음 1 · 서기 · 걸음 2
func _walk_frame(m: Dictionary, salt: int) -> int:
	if not m.moving or scene.day_speed <= 0:
		return 0
	return [1, 0, 2, 0][int(time * 8.0 + salt) % 4]

## 영지민의 지금 장면 (ResidentMotion). 일시정지면 _work_time이 멈춰 그 자세 그대로
func _resident_shot(row: Dictionary, tex: Texture2D) -> Dictionary:
	var move: Dictionary = row.move
	var salt: int = int(row.p.id)
	var step: int = floori(_work_time / ResidentMotion.FRAME)
	if row.has("joy"):
		return ResidentMotion.shot(tex, "joy", floori((_work_time - float(row.joy)) / ResidentMotion.FRAME) % 8)
	if row.dancing and not row.get("arriving", false):  # 축제: 가끔, 사람마다 어긋나게
		var t: float = _work_time + salt * 0.73
		if absi(hash(salt * 31 + floori(t / JOY_GAP))) % 3 == 0 and fmod(t, JOY_GAP) < 8 * ResidentMotion.FRAME:
			return ResidentMotion.shot(tex, "joy", floori(fmod(t, JOY_GAP) / ResidentMotion.FRAME) % 8)
	if move.moving:
		return ResidentMotion.shot(tex, "run" if row.get("run", false) else "walk", (step + salt) % 8, move.look)
	return ResidentMotion.shot(tex, "breath", ResidentMotion.BREATH[floori(_work_time / ResidentMotion.BREATH_FRAME + salt * 2.6) % 8], move.look)


## 막 완공된 현장의 건축공을 기뻐하게. 로직은 그대로 (다음 현장으로 떠나도 그림만 그 자리에서 뜀)
func _watch_crews(t: TerritoryLogic, lg: Logistics) -> void:
	var now: Dictionary = {}
	for key: String in lg.agents:
		var task: Dictionary = lg.agents[key].task
		if key.begins_with("p:") and String(task.get("type", "")) == "build" and (lg.agents[key].path as Array).is_empty():
			now[key] = int(task.uid)
	for key: String in _crews:
		var site: Dictionary = t.by_uid(int(_crews[key]))
		if int(now.get(key, 0)) != int(_crews[key]) and not site.is_empty() and not t.is_build_site(site) and _moves.has(key):
			_joys[key] = {"from": _work_time, "at": _moves[key].at}
	_crews = now
	for key: String in _joys.keys():
		if _work_time - float(_joys[key].from) >= JOY_TIMES * 8 * ResidentMotion.FRAME:
			_joys.erase(key)


## 이 화면 자리의 사람 (맨 앞, "" = 없음). over = 건물 · 영주 집 · 잔해의 칸이나 그림 위인가 → 건물 뒤에 가려진 사람은 뺌 (C-276)
func hit(pos: Vector2, over: bool = false) -> String:
	var best: String = ""
	var best_y: float = -INF
	pos += _bodies_origin - scene.grid_view.origin
	if _lie_mark_key != "" and _lie_mark.has_point(pos):
		return _lie_mark_key
	for key: String in _bodies:
		var b: Dictionary = _bodies[key]
		if (b.box as Rect2).has_point(pos) and not (over and b.behind) and float(b.y) > best_y:
			best = key
			best_y = float(b.y)
	return best

## 누르는 자리 (C-276): 몸 그림 (폭 18 · 키 25 도트) + 1도트. 손에 든 도구 · 소품은 빼서 그쪽은 건물이 눌림
func _mark_body(key: String, foot: Vector2, cs: float) -> void:
	var k: float = cs / 16.0
	var size: Vector2 = BODY_DOTS * k
	_bodies[key] = {"box": Rect2(foot - Vector2(size.x / 2.0, size.y), size).grow(k), "y": foot.y, "behind": bool(_behind.get(key, false))}

## 오늘의 사람 느낌표를 그리고 누르는 자리로 적음 (C-344)
func _draw_lie_mark(key: String, foot: Vector2, cs: float) -> void:
	LieUi.draw_mark(self, foot, cs, time)
	_lie_mark_key = key
	_lie_mark = Rect2(foot + Vector2(-cs * 0.5, -cs * 3.05), Vector2.ONE * cs)

## 다른 사람보다 늘 앞에 그리는 사람의 앞뒤 값에 더함 (C-344, 화면 높이보다 큰 수)
const ON_TOP: float = 100000.0

## 고른 사람 발밑 고리
func _pick_ring(foot: Vector2, cs: float, color: Color = Color(1.0, 0.85, 0.3)) -> void:
	draw_set_transform(foot, 0.0, Vector2(1.0, 0.5))
	draw_arc(Vector2.ZERO, cs * 0.6, 0, TAU, 24, color, 4.0)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

## 지금 분이 얼마나 지났나 (0~1): 낮 시계(_minute, 실수) − 로직이 돈 분. 일시정지면 그대로, 2배속이면 2배로 흐름 (C-012)
func _frac() -> float:
	return clampf(scene.minute - TerritoryHud.DAY_START - scene.terr.minute, 0.0, 1.0)

## 칸 사이를 같은 속도로 미끄러지는 자리 (로직 칸은 그대로, 그림만 보간, C-012)
## 줄 서는 자리 (C-213): 문에서 오른쪽으로 한 사람씩, 여섯 명마다 아랫줄. 막힌 땅이면 문 앞
func _queue_spot(lg: Logistics, agent: Dictionary, at: Vector2) -> Vector2:
	var rank: int = lg.queue_rank(agent)
	var spot: Vector2 = at + Vector2(1.2 + 0.9 * (rank % 6), 0.9 * (rank / 6))
	return spot if lg.walkable(Vector2i(spot.floor())) else at

func _walk_pos(agent: Dictionary) -> Vector2:
	return scene.terr.logistics.draw_pos(agent, _frac())

## 자는 집 (C-188): 지붕 위로 떠오르는 z (창 불은 꺼짐)
func _draw_sleepers(t: TerritoryLogic, grid: GridView, cs: float, sleepers: Dictionary) -> void:
	for uid: int in sleepers:
		var b: Dictionary = t.by_uid(uid)
		if b.is_empty():
			continue
		var size: Vector2 = Vector2(TerritoryLogic.building_data(b.id).size)
		var top: Vector2 = grid.cell_to_screen(Vector2(b.pos) + Vector2(size.x * 0.7, 0))
		for i in 3:
			var k: float = fmod(time * 0.4 + i / 3.0 + uid * 0.17, 1.0)
			draw_string(ThemeDB.fallback_font, top + Vector2(k * cs * 0.6, -k * cs * 1.3), "z", HORIZONTAL_ALIGNMENT_LEFT, -1, int(11 + k * 7), Color(0.92, 0.94, 1.0, sin(k * PI)))

## 영지민 혼잣말 말풍선 (2026-12-09): 머리 위 흰 상자 + 꼬리, 끝나기 전 0.5초 동안 옅어짐
func _draw_bubbles(cs: float) -> void:
	var font: Font = ThemeDB.fallback_font
	var size: int = 13
	var placed: Array[Rect2] = []  # 가까이 선 사람끼리 겹치면 위로 쌓음
	for b: Dictionary in scene.bubbles:
		var key: String = String(b.get("key", "p:%d" % int(b.pid)))
		if not _spots.has(key):
			continue
		var alpha: float = clampf(float(b.left) / 0.5, 0.0, 1.0)
		var text_size: Vector2 = font.get_string_size(String(b.text), HORIZONTAL_ALIGNMENT_LEFT, -1, size)
		var tip: Vector2 = (_spots[key] as Vector2) - Vector2(0, cs * 1.25)
		var box := Rect2(tip + Vector2(-text_size.x / 2.0 - 7, -text_size.y - 10), Vector2(text_size.x + 14, text_size.y + 6))
		for i in 6:
			if not placed.any(func(r: Rect2) -> bool: return r.grow(1).intersects(box)):
				break
			box.position.y -= box.size.y + 3
		placed.append(box)
		if box.end.y < tip.y - 6:  # 위로 밀린 말풍선: 머리까지 가는 가는 줄
			draw_line(Vector2(tip.x, box.end.y), tip - Vector2(0, 4), Color(0.2, 0.15, 0.1, 0.6 * alpha), 1.0)
		var style := StyleBoxFlat.new()
		style.bg_color = Color(1.0, 0.98, 0.92, 0.95 * alpha)
		style.border_color = Color(0.2, 0.15, 0.1, alpha)
		style.set_border_width_all(1)
		style.set_corner_radius_all(6)
		draw_style_box(style, box)
		draw_colored_polygon(PackedVector2Array([tip + Vector2(-5, -4.5), tip + Vector2(5, -4.5), tip]), Color(1.0, 0.98, 0.92, 0.95 * alpha))
		draw_string(font, Vector2(box.position.x + 7, box.end.y - 6), String(b.text), HORIZONTAL_ALIGNMENT_LEFT, -1, size, Color(0.15, 0.1, 0.08, alpha))

func _draw() -> void:
	var t: TerritoryLogic = scene.terr
	var grid: GridView = scene.grid_view
	var cs: float = grid.cell_size()
	var book: ResidentBook = t.book
	var lg: Logistics = t.logistics
	var gate: Vector2 = Vector2(lg.door(Logistics.CASTLE)) + Vector2(0.5, 0.5)
	var lie_now: Dictionary = LieUi.now() if not scene.day_done else {}
	var lie_key: String = LieUi.key_of(lie_now) if not lie_now.is_empty() else ""
	_draw_ground_marks(t, grid, cs)
	_draw_clear_marks(t, grid, cs)
	if not scene.day_done:
		DaySceneUi.draw_trail(self, grid, t.day_scenes, cs, time)  # 발자국 (C-309)
	var cross: Rect2i = t.map.portal_rect()
	if scene.departure_shown() and not t.map.crossroads.is_empty() and scene.land_fx.is_empty():  # 나갈 시간 (C-253): 사람보다 먼저
		_draw_sign_glow(grid, cross, cs)
		_draw_sign_sparkles(grid, cross, cs)
	#_draw_veil_shade(t, grid, cs)  # C-019: 장막탑 그늘 꺼 둠
	_draw_props(t, grid, cs)
	_spots.clear()
	_bodies.clear()
	_lie_mark_key = ""
	_bodies_origin = grid.origin
	_behind.clear()
	_selected_key = ""  # 고른 표시: 영지민 · 동료 (C-249) · 관리인 (C-276)
	for pair: Array in [["resident:", "p:"], ["hunter:", "h:"], ["sup:", "c:"]]:
		if scene.side_view.begins_with(pair[0]):
			_selected_key = String(pair[1]) + scene.side_view.substr(String(pair[0]).length())
	_person_at.clear()
	_bond_other = 0
	if _selected_key.begins_with("p:"):  # 고른 사람의 ♥ 상대 (C-256)
		_bond_other = int(t.life.bond_of(int(_selected_key.substr(2))).get("id", 0))
	if time - _heads_at >= 0.5 or _heads_at < 0.0:
		_heads_at = time
		_bond_pairs = t.life.bond_pairs()
		_heads.clear()
		for p in book.people:
			_heads[int(p.id)] = book.head_icon(p)
	var seats: Dictionary = _work_seats(t)  # C-179: 건물 uid → 그 건물 칸 영지민 id (일하는 자리 순서)
	_draw_work_buildings(t, grid, cs, seats)
	var sleepers: Dictionary = {}  # 집 uid → 자는 사람 수 (C-188)
	var rows: Array[Dictionary] = []  # 그릴 사람: 자리를 다 정한 뒤 뒤쪽(위)부터 그림
	var idle: Array[Dictionary] = []
	var taken: Array[Rect2] = []  # 이미 찬 자리 (일하는 사람 + 소품)
	for uid: int in seats:  # 감독 자리는 비워 둠
		if t.by_uid(uid).is_empty() or not WorkMotion.KIND.has(String(t.by_uid(uid).id)):
			continue
		for i in (seats[uid] as Array).size() + 1:
			var foot: Vector2 = WorkMotion.spot(t, uid, i, (seats[uid] as Array).size())
			var plan: Dictionary = WorkMotion.layout(String(t.by_uid(uid).id), uid, (seats[uid] as Array).size())
			if i < (plan.spots as Array).size() and String(t.by_uid(uid).id) != "fishing_hut":
				var box: Rect2 = plan.spots[i].box
				taken.append(Rect2(box.position + foot - (plan.spots[i].at as Vector2), box.size))
			else:
				taken.append(Rect2(foot + BODY_BOX.position, BODY_BOX.size))
	_watch_crews(t, lg)
	_gather_residents(t, book, lg, gate, seats, sleepers, rows, idle, taken)
	var ring_keys: Array[String] = lg.sparring()
	var ring_yard: Dictionary = lg.spar_yard()
	_gather_mates(t, lg, rows, idle, taken, ring_keys, ring_yard)
	for row in rows:
		row["move"] = _glide(row.key, row.at, row.mode)
	rows.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a.move.at.y) < float(b.move.at.y) or (float(a.move.at.y) == float(b.move.at.y) and _row_salt(a) < _row_salt(b)))
	_draw_rows(t, grid, cs, book, lg, lie_key, seats, rows)
	var call_mark: Rect2 = grid.research_mark(t)  # 연구가 끝났거나 연구대가 비었음
	if call_mark.size != Vector2.ZERO:
		LieUi.exclaim(self, call_mark.get_center() + Vector2(0, -cs * 0.08 * sin(time * 4.0)), call_mark.size.x / 0.64)
	if lie_key == LieUi.VISIT_KEY and not is_instance_valid(scene.map_scene):  # 문 앞의 가족 (LieThread)
		for v: Dictionary in LieUi.visitors(t):
			var v_foot: Vector2 = grid.cell_to_screen(v.cell)
			_person(v.tex, v_foot, cs, Color.WHITE, v.cell)
			var v_size: Vector2 = Vector2((v.tex as Texture2D).get_size()) * cs / 16.0 if v.has("ride") else Vector2.ZERO
			if v.has("ride"):  # 말 탄 사람: 느낌표 · 말풍선은 탄 사람 머리 위에
				v_foot += (v.ride as Vector2) * cs / 16.0
			_mark_body(String(v.key), v_foot, cs)  # 한 사람씩 (C-344): 누구를 눌러도 같은 장면
			if v.has("ride"):  # 말을 눌러도
				_bodies[String(v.key)].box = Rect2(grid.cell_to_screen(v.cell) - Vector2(v_size.x / 2.0, v_size.y), v_size)
			_bodies[String(v.key)].y += ON_TOP  # 지나가는 영지민 위에 그리므로 눌리는 것도 먼저
			if bool(v.mark):
				_spots[LieUi.VISIT_KEY] = v_foot - Vector2(0, cs)
				_draw_lie_mark(LieUi.VISIT_KEY, v_foot, cs)
	if t.day_scenes.hider_cell().x >= 0 and not scene.day_done:  # 숨어 살던 사람 (C-309)
		var hid: Vector2 = Vector2(t.day_scenes.hider_cell()) + Vector2(0.5, 0.5)
		var hid_foot: Vector2 = grid.cell_to_screen(hid)
		_person(DaySceneUi.hider_texture(t.day_scenes), hid_foot, cs, Color.WHITE, hid)
		draw_string(ThemeDB.fallback_font, hid_foot + Vector2(-3, -cs * 2.1), "!", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(1.0, 0.85, 0.3))
		_mark_body("hider", hid_foot, cs)
	_draw_sleepers(t, grid, cs, sleepers)
	_draw_bond_hearts(t, grid, cs)
	WorkMotion.draw_pops(self, cs / 16.0, func(uid: int) -> Vector2:  # 생산 +n (C-179): 그 건물 첫 일꾼 머리 위
		if not seats.has(uid) or t.by_uid(uid).is_empty():
			return Vector2.INF
		return grid.cell_to_screen(WorkMotion.spot(t, uid, 0, (seats[uid] as Array).size())) - Vector2(0, cs * 2.3))
	_draw_bubbles(cs)
	# 감독하는 동료 (C-052 · C-074): 그 건물로 걸어가 앞에 서 있음. 머리 위 표시 없음 (제복 · 자기 도트로 알아봄)
	_draw_foremen(t, grid, cs, lg, seats)
	_show_holes()
	if scene.departure_shown() and not t.map.crossroads.is_empty() and scene.land_fx.is_empty():
		_draw_torches(grid, cross, cs)
	if t.gate.waiting() > 0 and not scene.day_done and scene.land_fx.is_empty():
		scene.bell.draw_call_out(self, grid, t, cs, time)  # 면접 종 위 「면접 n명」 (C-220)
	_draw_clear_count(t, grid)
	# 갈림길 집사 세바스: 2026-12-09 지도에서 안 보이게 함 (다시 켤 때 아래 두 줄 주석 해제)
	#var sebas: Vector2 = gate + Vector2(0.9, 0.3)
	#_person(PixelArt.character("sebas"), grid.cell_to_screen(sebas), cs, Color.WHITE, sebas)


## 영지민마다 자리를 정해 rows에 (자는 사람은 sleepers, 노는 사람은 idle)
func _gather_residents(t: TerritoryLogic, book: ResidentBook, lg: Logistics, gate: Vector2, seats: Dictionary, sleepers: Dictionary, rows: Array[Dictionary], idle: Array[Dictionary], taken: Array[Rect2]) -> void:
	for p in book.people:
		var key: String = "p:%d" % p.id
		if book.asleep_inside(p):  # 집에 들어가 잠: 사람은 안 그리고 지붕 위 z
			sleepers[int(p.home)] = int(sleepers.get(int(p.home), 0)) + 1
			_moves.erase(key)
			continue
		if Injuries.in_treatment(t, p):  # 치료소 안: 안 보임
			_moves.erase(key)
			continue
		var agent: Dictionary = lg.agents.get(key, {})
		var hide: Dictionary = scene.eve.spot(p, _eve_from(p, agent, lg, gate)) if scene.eve != null else {}  # 선발대가 오는 저녁: 집으로 숨음
		if hide.has("gone"):
			_moves.erase(key)
			continue
		if hide.has("at"):
			rows.append({"key": key, "p": p, "agent": {}, "at": hide.at, "mode": "walk", "seat": 0, "dancing": false, "run": true})
			continue
		if _joys.has(key):
			rows.append({"key": key, "p": p, "agent": {}, "at": _joys[key].at, "mode": "joy", "seat": 0, "dancing": false, "joy": _joys[key].from})
			continue
		var at: Vector2
		var mode: String = "stand"
		var seat_uid: int = _seat_uid(agent)
		if seat_uid != 0 and seats.has(seat_uid):  # 건물 앞 일하는 자리 (C-179): 문 앞 줄에 나란히
			var ids: Array = seats[seat_uid]
			at = WorkMotion.spot(t, seat_uid, maxi(ids.find(int(p.id)), 0), ids.size())
			mode = "seat"
		elif not agent.is_empty():
			at = _walk_pos(agent)
			if lg.queue_rank(agent) >= 0:  # 자리를 기다림 (C-213): 문 옆으로 온 순서대로 줄
				at = _queue_spot(lg, agent, at)
			if not (agent.path as Array).is_empty():
				mode = "walk"
			elif ComfortVisits.looking(agent):  # 분수대 · 동상 앞
				mode = "work"
			elif not lg.action(agent).is_empty():  # 짓기 · 치우기
				mode = "work"
				taken.append(Rect2(at + BODY_BOX.position, BODY_BOX.size))
		else:  # 낮에 일 안 함 (밤 근무·쉬기·쓰러짐·일자리 없음): 집 앞
			var home: Vector2 = gate if p.home == 0 else Vector2(lg.door(int(p.home))) + Vector2(0.5, 0.5)
			if p.home == 0 and int(p.get("stand", 0)) != 0 and not t.by_uid(int(p.stand)).is_empty():  # 첫 건축공 토빈: 건축소 앞 (C-076)
				home = Vector2(lg.door(int(p.stand))) + Vector2(0.5, 0.5)
			at = home
		var ring: Vector2 = _festival_spot(t, p, at)  # 광장 축제 (C-068): 광장 둘레에 둥글게
		var dancing: bool = ring.x > -9000.0
		if not dancing and t.wages.striking(p):  # 태업 (C-186): 광장에 모여 섬
			at = _strike_spot(t, p, at)
			mode = "walk"
		if dancing:
			at = ring
			mode = "walk"
		if mode == "stand" and not lg.eating(int(p.id)) and lg.guest_stage(int(p.id)) == "" and book.idle_reason(p) in ["none", "no_seat"]:
			at = _loiter_spot(t, p, at)
		var row: Dictionary = {"key": key, "p": p, "agent": agent, "at": at, "mode": mode, "seat": seat_uid, "dancing": dancing, "arriving": dancing and not _festival_full(t)}
		rows.append(row)
		if mode == "stand":
			idle.append(row)


## 숨으러 나서는 자리: 지금 그려지던 곳
func _eve_from(p: Dictionary, agent: Dictionary, lg: Logistics, gate: Vector2) -> Vector2:
	var m: Dictionary = _moves.get("p:%d" % int(p.id), {})
	if m.has("at"):
		return m.at
	if not agent.is_empty():
		return _walk_pos(agent)
	return gate if int(p.home) == 0 else Vector2(lg.door(int(p.home))) + Vector2(0.5, 0.5)


## 이름 있는 동료 (C-230): 낮에 쉬면 돌아다니고, 낮 일이 있으면 그 자리 둘레
func _gather_mates(t: TerritoryLogic, lg: Logistics, rows: Array[Dictionary], idle: Array[Dictionary], taken: Array[Rect2], ring_keys: Array[String], ring_yard: Dictionary) -> void:
	for key: String in lg.agents:  # 이름 있는 동료 (C-230): 낮에 쉬면 돌아다니고, 낮 일이 있으면 그 자리 둘레를 오감 (C-290)
		if not key.begins_with("h:"):
			continue
		var hagent: Dictionary = lg.agents[key]
		if scene.leaving_ids.has(String(hagent.who.id)):  # 출정 연출 (C-279): 걸어 나가는 그림은 DepartureFx가 그림
			continue
		var hrow: Dictionary = {"key": key, "hunter": hagent.who, "agent": hagent, "at": _walk_pos(hagent), "mode": "walk" if not (hagent.path as Array).is_empty() else "stand",
			"salt": 7919 + absi(key.hash()) % 997}
		var turn: int = ring_keys.find(key)
		if turn >= 0:  # 대련장 안에서 대련 (C-294)
			hrow["spar"] = SparMotion.place(turn, ring_keys.size(), t.minute)
			hrow.at = Vector2(ring_yard.pos) + (hrow.spar.at as Vector2)
			hrow.mode = "seat"
		rows.append(hrow)
		if hrow.mode == "stand":
			idle.append(hrow)
	_spread(idle, taken)


## 정한 자리대로 뒤쪽 (위)부터 그림
func _draw_rows(t: TerritoryLogic, grid: GridView, cs: float, book: ResidentBook, lg: Logistics, lie_key: String, seats: Dictionary, rows: Array[Dictionary]) -> void:
	for row in rows:
		if row.has("hunter"):
			_draw_town_hunter(row, grid, cs)
			continue
		var p: Dictionary = row.p
		var key: String = row.key
		var agent: Dictionary = row.agent
		var seat_uid: int = row.seat
		var dancing: bool = row.dancing
		var move: Dictionary = row.move
		var at: Vector2 = move.at
		var act: Dictionary = {} if move.moving and row.mode != "walk" else lg.action(agent)
		var slot: int = maxi((seats.get(seat_uid, []) as Array).find(int(p.id)), 0)  # 자리마다 다른 일 (C-179)
		var guest: String = lg.guest_stage(int(p.id))
		var eats: bool = row.mode == "stand" and not move.moving and guest == "eat" and (lg.eating(int(p.id)) or String(t.by_uid(int(agent.task.uid)).get("id", "")) == "tavern")
		var gaze: String = String(t.by_uid(int(agent.task.uid)).get("id", "")) if ComfortVisits.looking(agent) and not move.moving else ""
		if dancing and scene.plaza_cell().size() > 0:
			_face_target(move, {"at": t.center_of(scene.plaza_cell()), "half": Vector2.ZERO})
		elif gaze != "":
			_face_target(move, {"at": t.center_of(t.by_uid(int(agent.task.uid))), "half": Vector2.ZERO})
		elif act.has("half"):
			_face_target(move, act)
		elif row.mode == "seat" and not move.moving:
			var plan: Dictionary = WorkMotion.layout(String(t.by_uid(seat_uid).id), seat_uid, (seats[seat_uid] as Array).size())
			if String(t.by_uid(seat_uid).id) == "fishing_hut":
				_face(move, PixelArt.Look.SIDE)
			else:
				_face(move, plan.spots[slot].look, plan.spots[slot].flip)
		elif eats:
			_face(move, PixelArt.Look.DOWN if int(p.id) % 3 == 0 else PixelArt.Look.SIDE, 1.0 if int(p.id) % 3 == 1 else -1.0)
		elif row.has("joy"):
			_face(move, PixelArt.Look.DOWN)
		elif not move.moving and act.is_empty():
			_look_around(move, int(p.id))
		var foot: Vector2 = grid.cell_to_screen(at)
		var tex: Texture2D = PixelArt.servant(p.id, String(p.get("gender", "")))
		var lively: bool = ResidentMotion.has(tex)  # 8장 걷기 · 숨쉬기 (몸의 오르내림이 장면에 들어 있음)
		if move.moving and scene.day_speed > 0 and not lively:
			foot.y -= absf(sin(time * 9.0 + int(p.id))) * cs * 0.06
		var pos: Vector2 = foot + (_work_dip(act, p.id, cs, foot) if WorkMotion.kind_of(act) == "" else Vector2.ZERO)  # 발 자리
		if dancing and scene.day_speed > 0 and not lively:
			pos.y -= absf(sin(time * 4.0 + p.id)) * cs * 0.06
		if gaze == "lord_statue":  # 숭배는 고개를 숙임 · 겁먹음은 떪
			match book.attitude_now(p):
				"worship":
					pos.y += cs / 16.0 * (2.0 if fmod(time, 2.4) < 1.6 else 0.0)
				"scared":
					pos.x += sin(time * 40.0) * cs / 24.0
		var color: Color = Color.WHITE.lerp(RACE_COLORS.get(p.race, Color.WHITE), 0.2)  # 종족은 옅은 물빛 (C-178: 그림이 색이 많아 옅게)
		_person_at[int(p.id)] = at
		if "p:%d" % int(p.id) == _selected_key or int(p.id) == _bond_other:  # 고른 사람 노랑 · 그 ♥ 상대 분홍 (C-256)
			_pick_ring(pos, cs, Color(1.0, 0.85, 0.3) if int(p.id) != _bond_other else Color(1.0, 0.45, 0.65))
		if WorkMotion.kind_of(act) != "":  # 일하는 모습 (C-179): 그 영지민 그림 + 팔 자세 · 도구 · 소품
			var water: bool = WorkMotion.kind_of(act) != "rod" or String(act.get("b", "")) == "fishing_hut" or t.map.tile(Vector2i(at + Vector2(1.4, 0.6))) == "W"  # 낚시찌 자리
			WorkMotion.draw_worker(self, tex, foot, cs / 16.0, act, p.id, _work_time, color, water, slot, move.look, move.flip)
		elif eats:
			WorkMotion.draw_eater(self, tex, foot, cs / 16.0, p.id, _work_time, color, move.look, move.flip)
		else:
			_work_tool(act, p.id, pos, cs, true)
			_person(tex, pos, cs, color, at, move.flip, move.look, _walk_frame(move, int(p.id)), "p:%d" % p.id, _resident_shot(row, tex) if lively else {})
			_work_tool(act, p.id, pos, cs)
		if gaze == "fountain":
			_draw_coin(int(p.id), pos, grid.cell_to_screen(t.center_of(t.by_uid(int(agent.task.uid)))), cs)
		else:
			_coins.erase(int(p.id))
		var head: String = String(_heads.get(int(p.id), ""))
		if guest in ["wait", "eat"] and head in ["starving", "hungry"]:  # 먹으러 와 있는 사람은 배고픔 대신 시계 (C-213)
			head = ""
		if guest == "wait" and head == "hurt":  # 치료소 줄도 시계
			head = ""
		if head in ["starving", "hungry"]:
			_hunger_mark(pos, cs, t.hunger_stage(p), p.id)
		elif head != "":
			_head_mark(pos, cs, head)
		if "p:%d" % int(p.id) == lie_key:
			_draw_lie_mark(lie_key, pos, cs)
		elif t.day_scenes.in_bet(int(p.id)):  # 일 내기 (C-309)
			DaySceneUi.draw_bet_tag(self, t.day_scenes, int(p.id), pos, cs)
		elif head != "":  # 머리 위 아이콘은 하나만 (C-158): 숟가락 · 배탈 · 다툼 · 「…」은 아이콘이 없을 때만
			pass
		elif int(p.id) == _bond_other:  # 고른 사람의 ♥ 상대 (C-256): 머리 위 작은 분홍 ♥
			_heart(pos + Vector2(0, -cs * 2.3), cs * 0.15, Color(1.0, 0.45, 0.65))
		elif guest == "wait":  # 자리를 기다림 (C-213): 머리 위 작은 시계
			var clock: Vector2 = pos + Vector2(0, -cs * 2.35)
			draw_circle(clock, cs * 0.2, Color(0.98, 0.95, 0.86))
			draw_arc(clock, cs * 0.2, 0, TAU, 16, Color(0.35, 0.25, 0.3), 1.5)
			draw_line(clock, clock + Vector2(0, -cs * 0.13), Color(0.35, 0.25, 0.3), 1.5)
			draw_line(clock, clock + Vector2(cs * 0.09, 0), Color(0.35, 0.25, 0.3), 1.5)
		elif lg.eating(int(p.id)) and not eats:  # 밥 먹으러 감 (C-024): 머리 위 숟가락
			draw_line(pos + Vector2(0, -cs * 2.45), pos + Vector2(0, -cs * 2.1), Color(0.9, 0.9, 0.95), 2.0)
			draw_circle(pos + Vector2(0, -cs * 2.5), cs * 0.09, Color(0.9, 0.9, 0.95))
		elif book.is_sick(p):  # 배탈 (C-024): 머리 위 초록 물결
			for i in 2:
				var y: float = -cs * (2.25 + 0.15 * i)
				draw_polyline(PackedVector2Array([pos + Vector2(-6, y), pos + Vector2(-2, y - 3), pos + Vector2(2, y), pos + Vector2(6, y - 3)]), Color(0.45, 0.9, 0.35), 2.0)
		if head != "":
			pass
		elif (p.memories as Array).any(func(m: Dictionary) -> bool: return m.key == "fight"):
			draw_string(ThemeDB.fallback_font, pos + Vector2(-3, -cs * 2.2), "!", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(1, 0.3, 0.3))
		elif not ComfortVisits.is_look(agent) and book.idle_reason(p) in ["none", "no_seat"]:  # 쉬는 영지민 (일 없음 · 칸 없음): 머리 위 「…」 (screens.md ⑧-1)
			draw_string(ThemeDB.fallback_font, pos + Vector2(-6, -cs * 2.15), "…", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(1.0, 0.9, 0.6))
		_spots[key] = pos - Vector2(0, cs * 1.0)  # C-178: 16×32 몸 가운데
		_mark_body(key, pos, cs)


## 분수대에 동전 하나 (한 번 볼 때 한 번): 손에서 물까지 포물선
func _draw_coin(id: int, from: Vector2, to: Vector2, cs: float) -> void:
	if not _coins.has(id):
		_coins[id] = time
	var k: float = (time - float(_coins[id])) / 0.8
	if k < 0.0 or k > 1.0:
		return
	var at: Vector2 = (from - Vector2(0, cs)).lerp(to, k) - Vector2(0, sin(k * PI) * cs * 1.2)
	var dot: float = cs / 8.0
	draw_rect(Rect2(at - Vector2(dot, dot) / 2.0, Vector2(dot, dot)), Color(1.0, 0.85, 0.35))


## 감독하는 관리인 (C-052 · C-074): 그 건물 앞에 서 있음
func _draw_foremen(t: TerritoryLogic, grid: GridView, cs: float, lg: Logistics, seats: Dictionary) -> void:
	for key: String in lg.agents:
		if not key.begins_with("c:"):
			continue
		var agent: Dictionary = lg.agents[key]
		var unit_id: String = key.substr(2)
		var at: Vector2 = _walk_pos(agent)
		var cact: Dictionary = lg.action(agent)
		var cmode: String = "walk"
		if WorkMotion.at_building(cact) and seats.has(int(cact.uid)):  # 감독 (C-179): 일꾼 줄 오른쪽 끝에 섬
			var n: int = (seats[int(cact.uid)] as Array).size()
			at = WorkMotion.spot(t, int(cact.uid), n, n)
			cmode = "seat"  # 순시 (C-290)를 오갈 때 그 자리까지 미끄러지게
		var seed_n: int = unit_id.hash() % 97
		var move: Dictionary = _glide(key, at, cmode)
		if not move.moving:
			_look_around(move, seed_n)
		at = move.at
		var pos: Vector2 = grid.cell_to_screen(at)
		if move.moving and scene.day_speed > 0:
			pos.y -= absf(sin(time * 9.0 + seed_n)) * cs * 0.06
		if key == _selected_key:
			_pick_ring(pos, cs)
		_person(PixelArt.overseer(unit_id, t.companions.get(unit_id, {})), pos, cs, Color.WHITE, at, move.flip, move.look, _walk_frame(move, seed_n), key)
		_spots[key] = pos - Vector2(0, cs * 0.75)
		_mark_body(key, pos, cs)
	_draw_idle_foremen(t, grid, cs)
	_draw_festival_lanterns(t, grid, cs)


## 나갈 시간 (C-253): 이정표 둘레 금빛이 천천히 숨쉼
func _draw_sign_glow(grid: GridView, cross: Rect2i, cs: float) -> void:
	var sky: Color = grid.modulate
	var up := Color(1.0 / maxf(sky.r, 0.2), 1.0 / maxf(sky.g, 0.2), 1.0 / maxf(sky.b, 0.2))
	var foot: Vector2 = grid.cell_to_screen(Vector2(cross.position) + TerritoryScene.SIGN_POS + Vector2(TerritoryScene.SIGN_CELLS.x / 2.0, TerritoryScene.SIGN_CELLS.y))
	var box := Vector2(cs * 5.6, cs * 4.8)
	var a: float = 0.45 + 0.15 * sin(time * TAU / 2.4)
	draw_texture_rect(LandArt.glow(), Rect2(foot - Vector2(0, cs * 1.5) - box / 2.0, box), false, Color(up.r, up.g * 0.86, up.b * 0.48, a))

## 이정표 반짝이 (C-253): 자리 = signpost.png (40×48) 안의 도트 자리, 판자 가장자리
const SPARK_POINTS: Array[Vector2] = [Vector2(6, 8), Vector2(34, 20), Vector2(16, 2), Vector2(8, 30), Vector2(30, 31), Vector2(22, 14), Vector2(36, 24), Vector2(12, 24)]
const SPARK_SLOTS: int = 5
const SPARK_GAP: float = 0.3    # 다음 별까지 (초)
const SPARK_LIFE: float = 0.5   # 별 하나 (초)

func _draw_sign_sparkles(grid: GridView, cross: Rect2i, cs: float) -> void:
	var tex: Texture2D = PixelArt.td_object("signpost")
	if tex == null:
		return
	var sky: Color = grid.modulate
	var up := Color(1.0 / maxf(sky.r, 0.2), 1.0 / maxf(sky.g, 0.2), 1.0 / maxf(sky.b, 0.2))
	var corner: Vector2 = grid.sprite_rect(tex, Vector2(cross.position) + TerritoryScene.SIGN_POS, TerritoryScene.SIGN_CELLS).position
	var dot: float = cs / 16.0  # 그림의 도트 하나
	var turn: float = SPARK_GAP * SPARK_SLOTS
	for i in SPARK_SLOTS:
		var p: float = time - i * SPARK_GAP
		var n: int = floori(p / turn)
		var age: float = p - n * turn
		if age >= SPARK_LIFE:
			continue
		var arm: int = roundi(1.0 + 2.0 * sin(PI * age / SPARK_LIFE))  # 팔 길이 1 → 3 → 1 도트
		var at: Vector2 = corner + SPARK_POINTS[posmod(n * 3 + i, SPARK_POINTS.size())] * dot
		for q in range(-arm, arm + 1):
			var col: Color = Color(1.0, 1.0, 0.94) if absi(q) <= 1 else Color(1.0, 0.88, 0.5)
			draw_rect(Rect2(at + Vector2(q, 0) * dot, Vector2(dot, dot)), col * up)
			draw_rect(Rect2(at + Vector2(0, q) * dot, Vector2(dot, dot)), col * up)

## 갈림길 횃불 (C-210): 18:00 순서가 끝나면 켜짐. 지도 전체에 입힌 밤 색을 되돌려 곱해 불빛만 밝게
func _draw_torches(grid: GridView, cross: Rect2i, cs: float) -> void:
	var sky: Color = grid.modulate
	var up := Color(1.0 / maxf(sky.r, 0.2), 1.0 / maxf(sky.g, 0.2), 1.0 / maxf(sky.b, 0.2))
	var frame: Texture2D = PixelArt.td_object("torch_%d" % (int(time * 8.0) % 4))
	var flick: float = 0.9 + 0.1 * sin(time * 9.0) * sin(time * 5.3)
	var k: float = clampf((time - scene.gate_flare_at) / 1.2, 0.0, 1.0)  # 켜지는 순간 화르륵 1.2초 (C-253)
	var burst: float = (1.0 - k) * (1.0 - k)
	var dot: float = cs / 16.0
	for x: float in [-2.7, 6.9]:  # 꺼진 횃불 그림 (-3.2 · 6.4)과 꼭 같이 옮김 (C-247)
		var foot: Vector2 = grid.cell_to_screen(Vector2(cross.position) + Vector2(x, 2.0))
		var flame: Vector2 = foot - Vector2(0, cs * 2.4)
		var glow: Vector2 = Vector2(cs * 9.0, cs * 7.0) * flick * (1.0 + 0.6 * burst)
		draw_texture_rect(LandArt.glow(), Rect2(flame - glow / 2.0, glow), false, Color(up.r, up.g * 0.62, up.b * 0.25, 0.42 + 0.15 * burst))
		if k < 1.0:  # 불티 6개: 위로 솟으며 옆으로 벌어지고 사라짐 (자리는 번호로)
			for i in 6:
				var side: float = (float(i) - 2.5) * 0.35 * (0.6 + 0.2 * float(i % 3))
				var at: Vector2 = flame + Vector2(side * cs * k, -cs * 2.0 * k * (0.7 + 0.1 * float(i % 4)))
				var spark := Color(1.0, 0.75, 0.35) * up
				spark.a = 1.0 - k
				draw_rect(Rect2(at, Vector2(dot, dot) * 2.0), spark)
		if frame != null:
			var ts: Vector2 = Vector2(frame.get_size()) * cs / 16.0
			draw_texture_rect(frame, Rect2(foot - Vector2(ts.x / 2.0, ts.y), ts), false, up)

## 광장 축제 자리 (C-068): 모인 사람이 18:00부터 30분 동안 집 앞 → 광장 둘레로 걸어가고, 22:00부터 30분 동안 돌아감. 아니면 (-9999, -9999)
func _festival_spot(t: TerritoryLogic, p: Dictionary, home: Vector2) -> Vector2:
	var none := Vector2(-9999, -9999)
	if not t.life.attending(p):
		return none
	var m: float = scene.minute - TerritoryHud.DAY_START
	var start: float = t.rules.dusk_minute
	var end: float = t.life.festival_end_minute()
	if m < start or m >= end + 30.0:
		return none
	var plaza: Dictionary = scene.plaza_cell()
	if plaza.is_empty():
		return none
	var ids: Array = t.book.people.filter(func(o: Dictionary) -> bool: return t.life.attending(o)).map(func(o: Dictionary) -> int: return int(o.id))
	var i: int = ids.find(int(p.id))
	var size: Vector2 = Vector2(TerritoryLogic.building_data("plaza").size)
	var radius: float = maxf(size.x, size.y) * 0.5 + 0.6
	var n: int = ids.size()
	while n > floori(TAU * radius / 1.5):  # 한 바퀴에 다 못 서면 바깥 둘레에 한 겹 더
		var fit: int = floori(TAU * radius / 1.5)
		if i < fit:
			n = fit
			break
		i -= fit
		n -= fit
		radius += 2.0
	var ang: float = TAU * float(i) / float(maxi(n, 1)) + time * 0.15
	var spot: Vector2 = t.center_of(plaza) + Vector2(cos(ang), sin(ang)) * radius
	var k: float = clampf((m - start) / 30.0, 0.0, 1.0) if m < end else 1.0 - clampf((m - end) / 30.0, 0.0, 1.0)
	return home.lerp(spot, smoothstep(0.0, 1.0, k))


## 축제에 다 모여 둘러선 동안인가 (오가는 30분은 아님)
func _festival_full(t: TerritoryLogic) -> bool:
	var m: float = scene.minute - TerritoryHud.DAY_START
	return m >= t.rules.dusk_minute + 30.0 and m < t.life.festival_end_minute()


## 노는 사람 둘 가운데 하나는 광장 (없으면 영주 집 앞뜰)에 나와 섬: 집집마다 문 앞에 몰려 있지 않게. 걸을 수 있는 자리가 없으면 그대로
func _loiter_spot(t: TerritoryLogic, p: Dictionary, home: Vector2) -> Vector2:
	var m: float = scene.minute - TerritoryHud.DAY_START
	if int(p.id) % 2 != 0 or m < 0.0 or m >= t.rules.dusk_minute:
		return home
	var plaza: Dictionary = scene.plaza_cell()
	var house: Rect2i = t.map.castle_rect()
	var center: Vector2 = t.center_of(plaza) if not plaza.is_empty() else Vector2(house.position.x + house.size.x / 2.0, house.end.y + 3.4)
	for i in 6:  # 황금각으로 흩어 놓음
		var n: int = int(p.id) / 2 + i * 7
		var to: Vector2 = center + Vector2.from_angle(n * 2.4) * Vector2(1.6 + (n % 5) * 1.0, 1.0 + (n % 5) * 0.5)
		if t.logistics.walkable(Vector2i(to.floor())):
			return to
	return home


## 태업 자리 (C-186): 07:00부터 20분 동안 광장 (없으면 영주 집 앞)으로 걸어가 한 줄로 섬
func _strike_spot(t: TerritoryLogic, p: Dictionary, home: Vector2) -> Vector2:
	var i: int = (t.wages.strike.ids as Array).find(int(p.id))
	var plaza: Dictionary = scene.plaza_cell()
	var spot: Vector2 = t.center_of(plaza) if not plaza.is_empty() else Vector2(t.logistics.door(Logistics.CASTLE)) + Vector2(0.5, 1.8)
	spot.x += (float(i) - ((t.wages.strike.ids as Array).size() - 1) / 2.0) * 1.2
	return home.lerp(spot, clampf((scene.minute - TerritoryHud.DAY_START - t.rules.strike_minute) / 20.0, 0.0, 1.0))


## 광장 축제 등불 (18:00 ~ 22:00 켜져 살짝 흔들림, 22:00부터 하나씩 꺼짐)
func _draw_festival_lanterns(t: TerritoryLogic, grid: GridView, cs: float) -> void:
	if not t.life.festival_today():
		return
	var plaza: Dictionary = scene.plaza_cell()
	if plaza.is_empty():
		return
	var m: float = scene.minute - TerritoryHud.DAY_START
	var end: float = t.life.festival_end_minute()
	if m < t.rules.dusk_minute or m >= end + 30.0:
		return
	var table: FestivalTable = t.life.festival_table()
	var n: int = table.lanterns if table != null else 10
	var size: Vector2 = Vector2(TerritoryLogic.building_data("plaza").size)
	var c: Vector2 = t.center_of(plaza)
	for i in n:
		if m >= end and (m - end) / 30.0 > float(i) / float(n):
			continue  # 22:00부터 하나씩 꺼짐
		var ang: float = TAU * float(i) / float(n)
		var at: Vector2 = grid.cell_to_screen(c + Vector2(cos(ang), sin(ang)) * (maxf(size.x, size.y) * 0.5 + 0.2)) - Vector2(0, cs * (1.4 + 0.08 * sin(time * 2.0 + i)))
		draw_circle(at, cs * 0.32, Color(1.0, 0.62, 0.25, 0.2))
		draw_circle(at, cs * 0.14, Color(1.0, 0.75, 0.4))


## 일하는 몸짓 (Logistics.action): 도구 이름. 건물 일은 건물마다 (없으면 몸만 살짝)
const CRAFT_TOOLS: Dictionary = {"smithy": "hammer", "lumber_yard": "axe", "quarry": "pick", "farm": "hoe", "garden": "hoe", "canteen": "ladle"}
const ACT_TOOLS: Dictionary = {"chop": "axe", "dig": "pick", "reap": "sickle", "build": "hammer"}
## 도구별 휘두르는 빠르기 (번/초) · 길이 (칸 크기 배)
const TOOL_RATE: Dictionary = {"axe": 0.9, "pick": 0.8, "hammer": 1.7, "sickle": 1.3, "hoe": 1.0, "ladle": 0.7}
const TOOL_LEN: Dictionary = {"axe": 0.85, "pick": 0.85, "hammer": 0.62, "sickle": 0.55, "hoe": 0.95, "ladle": 0.5}
## 내리칠 때 튀는 조각 색
const CHIP_COLORS: Dictionary = {"chop": Color(0.72, 0.5, 0.28), "dig": Color(0.75, 0.75, 0.78), "reap": Color(0.45, 0.8, 0.35),
	"build": Color(0.85, 0.7, 0.45), "smithy": Color(1.0, 0.65, 0.2), "lumber_yard": Color(0.72, 0.5, 0.28), "quarry": Color(0.75, 0.75, 0.78),
	"farm": Color(0.55, 0.4, 0.25), "garden": Color(0.55, 0.4, 0.25)}

func _tool_of(act: Dictionary) -> String:
	if act.is_empty():
		return ""
	if act.act == "craft":
		return CRAFT_TOOLS.get(act.b, "")
	return ACT_TOOLS.get(act.act, "")

## 얼굴 방향 (+1 오른쪽 · -1 왼쪽): 일하는 대상 쪽. 바로 위에 서 있으면 번호로
func _side(act: Dictionary, salt: int, foot: Vector2) -> float:
	var dx: float = scene.grid_view.cell_to_screen(act.at).x - foot.x
	if absf(dx) < 2.0:
		return 1.0 if salt % 2 == 0 else -1.0
	return signf(dx)

## 휘두르기 박자 (0~1): 0 = 막 내리친 순간 → 0.65까지 천천히 들어 올림 → 1까지 빠르게 내리침
func _phase(tool: String, salt: int) -> float:
	return fmod(_work_time * float(TOOL_RATE.get(tool, 1.0)) + salt * 0.137, 1.0)

## 도구 각도 (도: 0 = 머리 위, 100 = 앞으로 내리침)
func _swing_deg(ph: float) -> float:
	if ph < 0.65:
		return lerpf(100.0, -35.0, ease(ph / 0.65, 0.5))
	var k: float = (ph - 0.65) / 0.35
	return lerpf(-35.0, 100.0, k * k)

## 일하는 자리 표 (C-179): 건물 uid → 칸에 앉은 낮 근무 영지민 id (id 순)
func _work_seats(t: TerritoryLogic) -> Dictionary:
	var seats: Dictionary = {}
	for key: String in t.logistics.agents:
		var agent: Dictionary = t.logistics.agents[key]
		if not key.begins_with("p:") or int(agent.get("home", 0)) <= 0:
			continue
		var uid: int = int(agent.home)
		if not seats.has(uid):
			seats[uid] = []
		(seats[uid] as Array).append(key.get_slice(":", 1).to_int())
	for uid: int in seats:
		(seats[uid] as Array).sort()
	return seats

## 이 사람이 지금 건물 앞 자리에 있나 (걷지 않고, 그 건물 일 중): 그 건물 uid (아니면 0)
func _seat_uid(agent: Dictionary) -> int:
	if agent.is_empty() or not (agent.path as Array).is_empty():
		return 0
	if String((agent.get("task", {}) as Dictionary).get("type", "")) != "produce":
		return 0
	var b: Dictionary = scene.terr.by_uid(int(agent.get("home", 0)))
	return int(b.uid) if not b.is_empty() and WorkMotion.KIND.has(String(b.id)) else 0

## 건물 쪽 (C-179): 쌓인 더미 (창고 양) · 일할 때 움직임 (연기 · 불빛 · 물레) · 방앗간 날개
func _draw_work_buildings(t: TerritoryLogic, grid: GridView, cs: float, seats: Dictionary) -> void:
	var view := Rect2(Vector2.ZERO, size).grow(cs * 4.0)
	for b: Dictionary in t.buildings:
		if b.days_left > 0:
			continue
		var id: String = String(b.id)
		if not (WorkMotion.PILE_RES.has(id) or WorkMotion.BUILDING_FX.has(id) or id == "mill"):
			continue
		var level: int = int(b.get("level", 1))
		var tex: Texture2D = PixelArt.td_map(id, level)
		if tex == null:
			continue
		var rect: Rect2 = grid.sprite_rect(tex, Vector2(b.pos), Vector2(TerritoryLogic.building_data(id).size))
		if not view.intersects(rect):
			continue
		var working: bool = false
		for pid: int in seats.get(int(b.uid), []):
			if not t.logistics.action(t.logistics.agents.get("p:%d" % pid, {})).is_empty() and not (scene.eve != null and scene.eve.gone(pid)):
				working = true
				break
		var count: int = (seats.get(int(b.uid), []) as Array).size()
		WorkMotion.draw_pile(self, t, id, grid.cell_to_screen(WorkMotion.pile_spot(t, int(b.uid), count)), cs / 16.0)
		WorkMotion.draw_building(self, id, level, rect, grid.art_scale(), _work_time, working)

## 몸 움직임 (발 자리에 더함): 내리칠 때 앞으로 숙임 · 뒤지기·버섯은 쪼그려 들썩 · 과일은 발돋움
func _work_dip(act: Dictionary, salt: int, cs: float, foot: Vector2) -> Vector2:
	if act.is_empty():
		return Vector2.ZERO
	var tool: String = _tool_of(act)
	if tool != "":
		var strike: float = clampf(1.0 - _phase(tool, salt) / 0.15, 0.0, 1.0)
		return Vector2(_side(act, salt, foot) * cs * 0.05 * strike, cs * 0.05 * strike)
	match String(act.act):
		"search", "forage":
			return Vector2(0, cs * (0.05 + 0.04 * absf(sin(_work_time * 5.0 + salt))))
		"pick":
			return Vector2(0, -cs * 0.06 * absf(sin(_work_time * 3.0 + salt)))
	return Vector2(0, -cs * 0.03 * absf(sin(_work_time * 2.5 + salt)))  # 건물 일 (도구 없음): 살짝 들썩

## 손에 든 도구 + 내리칠 때 튀는 조각 · 뒤지기 먼지 · 과일 따는 손.
## back = 몸 뒤 차례 (사람보다 먼저 그림): 머리 위로 든 도구만 (얼굴을 안 가리게). 나머지는 사람 다음에
func _work_tool(act: Dictionary, salt: int, foot: Vector2, cs: float, back: bool = false) -> void:
	if act.is_empty():
		return
	var side: float = _side(act, salt, foot)
	var hand: Vector2 = foot + Vector2(side * cs * 0.18, -cs * 0.7)
	var tool: String = _tool_of(act)
	var ph: float = _phase(tool, salt) if tool != "" else 0.0
	var deg: float = _swing_deg(ph)
	if back != (tool != "" and tool != "ladle" and deg < 30.0):
		return
	if tool == "":
		_work_hands(act, salt, foot, hand, side, cs)
		return
	if tool == "ladle":  # 국자: 솥을 휘휘 저음 (앞에서 작은 원)
		var c: Vector2 = foot + Vector2(side * cs * 0.4, -cs * 0.45)
		var tip: Vector2 = c + Vector2(cos(_work_time * 4.0 + salt), sin(_work_time * 4.0 + salt) * 0.5) * cs * 0.12
		draw_line(hand, tip, Color(0.55, 0.36, 0.2), maxf(cs * 0.06, 2.0))
		draw_circle(tip, maxf(cs * 0.07, 2.0), Color(0.78, 0.8, 0.85))
		return
	_draw_tool(tool, hand, deg, side, cs)
	if ph < 0.25:  # 막 내리침: 조각이 튐
		var key: String = String(act.b) if act.act == "craft" else String(act.act)
		var col: Color = CHIP_COLORS.get(key, Color(0.8, 0.8, 0.8))
		var th: float = deg_to_rad(100.0)
		var hit: Vector2 = hand + Vector2(sin(th) * side, -cos(th)) * cs * float(TOOL_LEN.get(tool, 0.5))
		var k: float = ph / 0.25
		col.a = 1.0 - k
		for i in 3:
			var spread: float = (float(i) - 1.0) * 0.6 + side * 0.5
			var p: Vector2 = hit + Vector2(spread * cs * 0.3 * k, -cs * 0.35 * k + cs * 0.3 * k * k)
			draw_rect(Rect2(p - Vector2.ONE * maxf(cs * 0.04, 1.5), Vector2.ONE * maxf(cs * 0.08, 3.0)), col)

## 도구 그림: 손잡이(나무) + 머리(쇠). deg = 머리 위에서 앞으로 돈 각도
func _draw_tool(tool: String, hand: Vector2, deg: float, side: float, cs: float) -> void:
	var th: float = deg_to_rad(deg)
	var dir := Vector2(sin(th) * side, -cos(th))  # 손 → 도구 끝
	var n: Vector2 = -dir.orthogonal() * side  # 도구 머리가 향하는 앞쪽
	var tip: Vector2 = hand + dir * cs * float(TOOL_LEN.get(tool, 0.5))
	var wood := Color(0.55, 0.36, 0.2)
	var metal := Color(0.8, 0.82, 0.88)
	var dark := Color(0.15, 0.12, 0.12)
	var w: float = maxf(cs * 0.07, 2.0)
	draw_line(hand, tip, wood, w)
	match tool:
		"axe":  # 앞으로 넓어지는 날
			var a: Vector2 = tip - dir * cs * 0.16
			var poly := PackedVector2Array([a, tip, tip + n * cs * 0.22 + dir * cs * 0.05, a + n * cs * 0.22 - dir * cs * 0.05])
			draw_colored_polygon(poly, metal)
			poly.append(a)
			draw_polyline(poly, dark, 1.0)
		"pick":  # 양쪽으로 휜 쇠
			draw_polyline(PackedVector2Array([tip + n * cs * 0.3 - dir * cs * 0.1, tip + n * cs * 0.1 + dir * cs * 0.02,
				tip - n * cs * 0.1 + dir * cs * 0.02, tip - n * cs * 0.3 - dir * cs * 0.1]), metal, w * 1.2)
		"hammer":  # 네모 머리
			var poly := PackedVector2Array([tip + n * cs * 0.13 - dir * cs * 0.07, tip + n * cs * 0.13 + dir * cs * 0.07,
				tip - n * cs * 0.09 + dir * cs * 0.07, tip - n * cs * 0.09 - dir * cs * 0.07])
			draw_colored_polygon(poly, Color(0.55, 0.57, 0.62))
			poly.append(poly[0])
			draw_polyline(poly, dark, 1.0)
		"sickle":  # 앞으로 굽은 날
			draw_polyline(PackedVector2Array([tip, tip + n * cs * 0.13 + dir * cs * 0.07, tip + n * cs * 0.24 - dir * cs * 0.03,
				tip + n * cs * 0.2 - dir * cs * 0.15]), metal, w)
		"hoe":  # 끝에서 앞으로 꺾인 날
			draw_line(tip, tip + n * cs * 0.18 - dir * cs * 0.08, metal, w * 1.4)

## 도구 없이 손으로 하는 일: 잔해 뒤지기 (먼지 · 조각이 튐) · 버섯 따기 · 과일 따기 (손을 위로) · 건물 일
func _work_hands(act: Dictionary, salt: int, foot: Vector2, hand: Vector2, side: float, cs: float) -> void:
	match String(act.act):
		"search", "forage":
			var low: Vector2 = foot + Vector2(side * cs * 0.3, -cs * 0.2)
			draw_line(hand, low + Vector2(0, -cs * 0.05 * sin(_work_time * 10.0 + salt)), Color(0.95, 0.85, 0.7), maxf(cs * 0.06, 2.0))
			var k: float = fmod(_work_time * 1.2 + salt * 0.31, 1.0)
			var col: Color = Color(0.7, 0.62, 0.5, 1.0 - k) if act.act == "search" else Color(0.75, 0.5, 0.65, 1.0 - k)
			for i in 2:
				var p: Vector2 = low + Vector2((i * 2 - 1) * cs * 0.2 * k, -cs * 0.4 * k + cs * 0.35 * k * k)
				draw_rect(Rect2(p, Vector2.ONE * maxf(cs * 0.07, 2.0)), col)
		"pick":
			var up: Vector2 = foot + Vector2(side * cs * 0.3, -cs * (1.3 + 0.08 * sin(_work_time * 3.0 + salt)))
			draw_line(hand, up, Color(0.95, 0.85, 0.7), maxf(cs * 0.06, 2.0))
			if fmod(_work_time * 0.8 + salt * 0.2, 1.0) < 0.5:
				draw_circle(up, maxf(cs * 0.08, 2.5), Color(0.85, 0.2, 0.25))


## 근무가 끝난 뒤 맡은 건물이 없는 관리인 (낮에는 돌아다님 C-290): 맞는 건물 → 식당 → 영주 집 앞 (C-328)에 나란히
func _draw_idle_foremen(t: TerritoryLogic, grid: GridView, cs: float) -> void:
	var counts: Dictionary = {}  # 건물 uid (영주 집 0) → 그 앞에 선 사람 수
	for unit_id: String in t.companions:
		if not Foremen.assigned_building(t, unit_id).is_empty() or t.logistics.agents.has("c:" + unit_id):  # 낮에는 돌아다님 (C-290)
			continue
		var by: Dictionary = Foremen.idle_building(t, unit_id)
		var house: Rect2 = Rect2(t.map.castle_rect()) if by.is_empty() else Rect2(Vector2(by.pos), Vector2(TerritoryLogic.building_data(String(by.id)).size))
		var front := Vector2(house.get_center().x, house.end.y)  # 건물 앞 가운데 (logistics.door()는 옆 칸을 줄 때가 있어 안 씀)
		var i: int = int(counts.get(int(by.get("uid", 0)), 0))
		counts[int(by.get("uid", 0))] = i + 1
		# 건물 앞에 넷씩 나란히, 문 앞은 비움 (C-274: 몸 폭 18도트 = 1.1칸이라 1.5칸 넘게 벌림)
		var at: Vector2 = front + Vector2(0, 0.9) + Vector2([-1.5, 1.5, -3.0, 3.0][i % 4] + 0.4 * (i / 4 % 2), 1.6 * (i / 4))
		var pos: Vector2 = grid.cell_to_screen(at)
		if "c:" + unit_id == _selected_key:
			_pick_ring(pos, cs)
		_person(PixelArt.overseer(unit_id, t.companions.get(unit_id, {})), pos, cs, Color(1, 1, 1, 0.85), at, 1.0, PixelArt.Look.DOWN, 0, "c:" + unit_id)
		_spots["c:" + unit_id] = pos - Vector2(0, cs * 0.75)
		_mark_body("c:" + unit_id, pos, cs)


## 머리 위 아이콘 (C-158, 배고픔 · 굶주림 빼고): 떠날 마음 ⚠ (깜빡) · 심한 빈혈 · 빈혈 (핏방울) · 쓰러짐 💤 · 원망 💢 · 겁먹음 (떨림) · 경애 👍 (♥는 서로 좋아하는 사이에만, C-256)
const HEAD_MARKS: Dictionary = {"leaving": ["⚠", Color(1.0, 0.65, 0.2)], "strike": ["✊", Color(1.0, 0.8, 0.4)], "severe_anemia": ["💧", Color(0.95, 0.25, 0.25)], "anemia": ["💧", Color(1.0, 0.75, 0.75)],
	"down": ["💤", Color(0.8, 0.85, 1.0)], "hurt": ["🩹", Color(1.0, 0.85, 0.7)], "grudge": ["💢", Color(1.0, 0.35, 0.3)], "scared": ["😨", Color(0.75, 0.8, 1.0)], "adore": ["👍", Color(0.7, 0.95, 0.6)]}

## 겁에 질린 사람의 얼굴 (도트 13×12, 2배)
func _scared_face(at: Vector2) -> void:
	var tex: Texture2D = PixelArt.texture("ui", "scared_mark")
	if tex != null:
		draw_texture_rect(tex, Rect2(at.round(), tex.get_size() * 2.0), false)


func _head_mark(foot: Vector2, cs: float, key: String) -> void:
	if key == "shut":
		_scared_face(foot + Vector2(-13.0 + sin(time * 40.0), -cs * 2.1 - 18.0))  # 덜덜 떪
		return
	var mark: Array = HEAD_MARKS.get(key, [])
	if mark.is_empty():
		return
	if key == "leaving" and fmod(time * 2.0, 1.0) >= 0.7:
		return
	var at: Vector2 = foot + Vector2(-6, -cs * 2.1)
	if key == "scared":  # 떨림
		at.x += sin(time * 40.0) * 1.5
	draw_string(ThemeDB.fallback_font, at, String(mark[0]), HORIZONTAL_ALIGNMENT_LEFT, -1, 13, mark[1])

## 머리 위 배고픔 표시 (C-015): 작은 표정 + 아이콘 (빈 그릇 · 핏방울). 2단계는 깜빡, 인간은 가끔 "꼬르륵"
func _hunger_mark(foot: Vector2, cs: float, stage: int, seed: int) -> void:
	if stage <= 0:
		return
	var head: Vector2 = foot - Vector2(0, cs * 2.05)
	var s: float = maxf(cs * 0.42, 8.0)
	draw_texture_rect(HungerFace.face(stage), Rect2(head + Vector2(-s, -s / 2.0), Vector2(s, s)), false)
	if stage == 1 or fmod(time * 2.0, 1.0) < 0.65:
		draw_texture_rect(HungerFace.icon(stage), Rect2(head + Vector2(1, -s / 2.0), Vector2(s, s)), false)
	if stage == 2 and fmod(time + seed * 0.37, 9.0) < 1.4:
		draw_string(ThemeDB.fallback_font, head + Vector2(-s, -s * 0.8), "꼬르륵", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(1, 0.9, 0.8))


## 지도 위 꾸밈 (C-059: 텃밭 싹은 없앰). 남겨 둔 자리
func _draw_props(t: TerritoryLogic, grid: GridView, cs: float) -> void:
	for b in t.buildings:
		if b.id != "fountain" or b.days_left != 0 or t.is_pending_site(b):
			continue
		# 분수대 (C-084): 가운데 물이 천천히 커졌다 작아지고, 물방울이 솟음
		var c: Vector2 = grid.cell_to_screen(t.center_of(b))
		var pulse: float = 0.5 + 0.5 * sin(time * 2.0 + float(b.uid))
		draw_circle(c, cs * (0.35 + 0.15 * pulse), Color(0.45, 0.7, 1.0, 0.35))
		for k in 4:
			var ph: float = fmod(time * 0.9 + k * 0.25, 1.0)
			var side: float = (float(k % 2) * 2.0 - 1.0) * cs * 0.18 * ph
			draw_circle(c + Vector2(side, -cs * 0.9 * sin(ph * PI)), maxf(cs * 0.06, 1.5), Color(0.7, 0.85, 1.0, 0.9 * (1.0 - ph)))


func _draw_ground_marks(t: TerritoryLogic, grid: GridView, cs: float) -> void:
	var font: Font = ThemeDB.fallback_font
	var lg: Logistics = t.logistics
	# 공사 진행 막대 (buildings.md 2-0) · 건축공 기다림 · 창고 가득 · 원료 없음 (C-059)
	for b in t.buildings:
		var data: BuildingData = TerritoryLogic.building_data(b.id)
		var top: Vector2 = grid.cell_to_screen(Vector2(b.pos) + Vector2(data.size.x / 2.0, 0.0)) - Vector2(0, cs * 0.6)
		var chair: String = WorkReport.empty_chair(t, b)
		if chair != "":  # 빈 의자 (screens.md ⑧-1): 주인 없음 빨강 · 칸이 덜 참 노랑
			_chair(grid.cell_to_screen(Vector2(b.pos) + Vector2(data.size.x, 0.0)) + Vector2(-cs * 0.35, cs * 0.05), cs,
				Color(1.0, 0.35, 0.3) if chair == "red" else Color(1.0, 0.85, 0.3))
		if t.is_pending_site(b):  # 예비 현장 (C-081): 점선 테두리 + 머리 위 모자란 것 「나무 3 / 6 · 돌 0 / 2」
			var foot: Rect2 = grid.cell_rect(Vector2(b.pos), Vector2(data.size))
			_dashed_rect(foot.grow(-1), Color(1.0, 0.85, 0.45, 0.9), maxf(cs * 0.25, 4.0))
			var need: String = t.blueprint_text(b)
			var nw: float = font.get_string_size(need, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x
			draw_rect(Rect2(top - Vector2(nw / 2.0 + 3, 24), Vector2(nw + 6, 18)), Color(0.06, 0.05, 0.08, 0.75))
			draw_string(font, top - Vector2(nw / 2.0, 10), need, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(1.0, 0.6, 0.5))
			continue
		if t.is_build_site(b):
			var bar := Rect2(top - Vector2(cs * 0.9, 10), Vector2(cs * 1.8, 7))
			draw_rect(bar.grow(1), Color(0, 0, 0, 0.7))
			draw_rect(Rect2(bar.position, Vector2(bar.size.x * t.build_progress(b), bar.size.y)), Color(1.0, 0.8, 0.35))
			var crew: int = lg.crew_on(b.uid, false)
			if crew > 0:  # 망치질: 건축공이 붙어 있으면 막대 위에서 「뚝딱」이 들썩임
				var hop: float = absf(sin(Time.get_ticks_msec() / 120.0)) * 3.0
				draw_string(font, top - Vector2(12, 20 + hop), "뚝딱", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(1.0, 0.9, 0.6))
			elif t.waiting_carpenter(b):
				draw_string(font, top - Vector2(38, 21), "건축공 기다림", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(1.0, 0.75, 0.5))
			continue
		var badge: String = lg.craft_badge(b)
		if badge == "":
			badge = t.kitchen.badge(b)  # 식당 · 빵집 (C-130): 「22/30」 · ✓ · 0
		if badge != "":  # 가공 주문 (C-077): 건물 머리 왼쪽 위에 남은 수 · ∞ · ✓ · 0 (흐린 빨강)
			var bc: Color = {"∞": Color(1.0, 0.85, 0.45), "✓": Color(0.55, 0.95, 0.55), "0": Color(0.9, 0.4, 0.4, 0.75)}.get(badge, Color.WHITE)
			var at: Vector2 = grid.cell_to_screen(Vector2(b.pos)) + Vector2(cs * 0.15, -cs * 0.15)
			var bw: float = maxf(font.get_string_size(badge, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x + 6.0, 15.0)
			draw_rect(Rect2(at - Vector2(bw / 2.0, 10), Vector2(bw, 18)), Color(0.06, 0.05, 0.08, 0.8))
			draw_rect(Rect2(at - Vector2(bw / 2.0, 10), Vector2(bw, 18)), Color(bc, 0.8), false, 1.0)
			draw_string(font, at + Vector2(-bw / 2.0 + 3.0, 4), badge, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, bc)
		var text: String = ""
		if t.guest_seats_of(b) > 0 and lg.guests_waiting(int(b.uid)) > 0:  # 자리가 참 (C-213)
			text = "만석 · %d명 기다림" % lg.guests_waiting(int(b.uid))
		elif not t.book.seated(b.uid, "day").is_empty() or not t.book.seated(b.uid, "night").is_empty():
			text = {"full": "창고 가득", "input": "원료 없음", "held": "공사 몫 남김"}.get(lg.stop_reason(b), "")
		if text == "" and t.secret.shut_count(int(b.uid)) > 0:  # 의심 10↑: 일꾼이 겁에 질림
			text = "겁에 질림 %d명" % t.secret.shut_count(int(b.uid))
			var wide: float = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x + 32.0
			var box := Rect2((top - Vector2(wide / 2.0 + 5.0, 24.0)).round(), Vector2(wide + 10.0, 26.0))
			draw_rect(box, Color(0, 0, 0, 0.66))
			_scared_face(box.position + Vector2(5, 1))
			draw_string(font, box.position + Vector2(37, 18), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(1.0, 0.9, 0.6))
			continue
		if text == "":
			continue
		var w: float = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x
		draw_rect(Rect2(top - Vector2(w / 2.0 + 3, 15), Vector2(w + 6, 18)), Color(0, 0, 0, 0.6))
		draw_string(font, top - Vector2(w / 2.0, 1), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(1.0, 0.9, 0.6))

## 치울 곳 (C-153): 주황 테두리 + 도끼 (나무) · 곡괭이 (돌) · 망치 (잔해), 치우는 중이면 진행 막대.
## 줄 순번은 철거 도구를 쥐었거나 공사 줄을 열었을 때만 (나무가 많으면 지저분해서)
## 팻말을 바닥에서 올리는 도트 수
const MARK_UP: Dictionary = {"axe": 24, "pick": 6, "hammer": 14}
func _draw_clear_marks(t: TerritoryLogic, grid: GridView, cs: float) -> void:
	var font: Font = ThemeDB.fallback_font
	for pop: Dictionary in scene.pops:  # 「+나무 2」 떠오름
		var k: float = 1.0 - float(pop.left) / scene.POP_SECONDS
		var at: Vector2 = grid.cell_to_screen(Vector2(pop.cell) + Vector2(1.0, 0.0)) - Vector2(0, cs * 0.3 + k * cs * 0.8)  # 2×2칸 가운데 위 (C-234)
		var tw: float = font.get_string_size(String(pop.text), HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x
		draw_string(font, at - Vector2(tw / 2.0, 0), String(pop.text), HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(1.0, 0.92, 0.6, 1.0 - k * k))
	if t.clear_jobs.is_empty():
		return
	var numbers: bool = scene.tool_mode == TerritoryScene.Mode.DEMOLISH or WorkSide.queue_open(scene)
	var rank: int = 0
	for item: Dictionary in t.work_queue():
		rank += 1
		if item.kind != "clear":
			continue
		var job: Dictionary = item.job
		var cells: Array[Vector2i] = ClearWork.clear_cells(t, job)
		if cells.is_empty():
			continue
		var lo: Vector2i = cells[0]
		var hi: Vector2i = cells[-1]
		var foot: Rect2 = grid.cell_rect(Vector2(lo), Vector2(hi - lo + Vector2i.ONE))
		if String(job.kind) != "ruin":  # 나무 · 돌 하나 = 짝수 2×2칸 네모 (반만 남은 것도, C-234)
			foot = grid.cell_rect(Vector2(lo.x - posmod(lo.x, 2), lo.y - posmod(lo.y, 2)), Vector2(2, 2))
		var tool: String = {"F": "axe", "R": "pick"}.get(String(job.kind), "hammer")
		var dot: float = cs / MapGrid.ART_CELL
		var board: Texture2D = PixelArt.td("marks", tool)  # 둥근 나무 팻말: 나무는 윗부분 높이 (앞 나무에 안 가리게)
		var box := Rect2(Vector2.ZERO, board.get_size() * dot)
		box.position = Vector2(foot.get_center().x - box.size.x / 2.0, foot.end.y - box.size.y - (float(MARK_UP[tool]) - 1.0) * dot)
		draw_texture_rect(board, box, false)
		var top := Vector2(foot.get_center().x, box.position.y)
		if float(job.work_min) > 0.0:
			var bar := Rect2(top - Vector2(11, 6) * dot, Vector2(22, 3) * dot)
			draw_rect(bar.grow(dot), GridView.MARK_DARK)
			draw_rect(bar, Color("a5795f"))
			draw_rect(Rect2(bar.position, Vector2(bar.size.x * ClearWork.clear_progress(t, job), bar.size.y)), ShapeRing.MARKED)
		elif bool(job.get("blocked", false)):
			draw_string(font, top - Vector2(cs * 0.4, 2), "길이 막힘", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(1.0, 0.5, 0.45))
		if numbers:  # 순번: 팻말 옆 빨간 동그라미 (글자가 읽히게 너무 작아지지 않음)
			var round_at: Vector2 = box.position + Vector2(17, 3) * dot
			var size: int = maxi(roundi(6.0 * dot), 13)
			var wide: float = font.get_string_size(str(rank), HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
			var ring: float = maxf(size * 0.62, wide / 2.0 + 2.0)
			draw_circle(round_at, ring + dot, GridView.MARK_DARK)
			draw_circle(round_at, ring, Color("c8433f"))
			draw_string(font, round_at + Vector2(-wide / 2.0, size * 0.36), str(rank), HORIZONTAL_ALIGNMENT_LEFT, -1, size, Color.WHITE)


## 철거로 끄는 동안 고른 수: 밝은 종이 위에. 지도 층이 아니라 여기서, 사람들을 그린 다음에 (사람에 안 가리게)
func _draw_clear_count(t: TerritoryLogic, grid: GridView) -> void:
	if not grid.clear_box_on():
		return
	var cancel: bool = grid.clear_box_cancels()
	var n: Dictionary = ClearWork.count_clear_box(t, scene.box_from, scene.hover_cell, cancel)
	var parts: PackedStringArray = []
	for entry: Array in [["F", "나무"], ["R", "돌"], ["ruin", "잔해"]]:
		if int(n.get(entry[0], 0)) > 0:
			parts.append("%s %d" % [entry[1], int(n[entry[0]])])
	var text: String = ("취소: " if cancel else "") + (", ".join(parts) if not parts.is_empty() else "치울 것 없음")
	var picked: Rect2i = GridView.box_rect(scene.box_from, scene.hover_cell)
	var r: Rect2 = grid.cell_rect(Vector2(picked.position), Vector2(picked.size))
	var font: Font = ThemeDB.fallback_font
	var w: float = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x + 14.0
	var tag := Rect2(Vector2(clampf(r.get_center().x - w / 2.0, 4.0, maxf(size.x - w - 4.0, 4.0)), maxf(r.position.y - 30.0, 60.0)), Vector2(w, 24))
	draw_rect(tag.grow(2), CozyTheme.WOOD)
	draw_rect(tag, CozyTheme.PAPER)
	draw_string(font, tag.position + Vector2(7, 17), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, CozyTheme.INK)


## 점선 네모 (예비 현장 테두리, C-081)
func _dashed_rect(r: Rect2, color: Color, dash: float) -> void:
	var corners: Array[Vector2] = [r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]
	for i in 4:
		draw_dashed_line(corners[i], corners[(i + 1) % 4], color, 2.0, dash)


## 빈 의자 하나 (pos = 의자 아래 가운데): 등받이 · 앉는 판 · 다리 두 개, 검은 테두리
func _chair(pos: Vector2, cs: float, color: Color) -> void:
	var u: float = maxf(cs * 0.09, 2.0)
	var parts: Array[Rect2] = [Rect2(pos + Vector2(-2 * u, -7 * u), Vector2(u, 5 * u)), Rect2(pos + Vector2(-2 * u, -3 * u), Vector2(4 * u, u)),
		Rect2(pos + Vector2(-2 * u, -2 * u), Vector2(u, 2 * u)), Rect2(pos + Vector2(u, -2 * u), Vector2(u, 2 * u))]
	for r in parts:
		draw_rect(r.grow(1), Color(0, 0, 0, 0.8))
	for r in parts:
		draw_rect(r, color)

## 2×2 칸 묶음에서 같은 땅(나무 F · 바위 R)인 첫 칸에만 솟는 그림 (C-178: 나무 44×64 · 바위 32×28 = 칸 2개 넓이)
static func object_anchor(t: TerritoryLogic, cell: Vector2i, ch: String) -> bool:
	var base := Vector2i(cell.x - posmod(cell.x, 2), cell.y - posmod(cell.y, 2))
	for q: Vector2i in [base, base + Vector2i(1, 0), base + Vector2i(0, 1), base + Vector2i(1, 1)]:
		if t.base_ground(q) == ch:
			return q == cell
	return false

## 서 있는 사람 그림 하나 (발 = pos, 16×32 그림을 지도 배율대로, C-178 · 구울은 옛 그림 그대로). 그림이 없으면 동그라미.
## 앞 (아래 줄) 건물 · 나무 그림에 가려지는 자리면 사람은 그대로 또렷하고, 앞 그림이 그 둘레만 뚫림 (_hole)
## 몸 다섯 점 (C-236, 발 자리에서 잰 도트: 폭 18 · 키 25): 머리 · 가슴 · 허리 · 양 어깨. 시트 칸 크기와 상관없음 (동료 칸 40×40은 위 · 옆이 빔)
const BODY_POINTS: Array[Vector2] = [Vector2(0, -22), Vector2(0, -16), Vector2(0, -10), Vector2(-6, -17), Vector2(6, -17)]
const BODY_DOTS := Vector2(18, 25)
const HOLE_SECONDS: float = 0.25
## 앞 그림에 뚫는 구멍 (BodyHole): 사람 열쇠 → {foot 발 (지도 원점에서), row 가려졌던 줄, open 열린 정도, ms, behind, seen} · 열쇠 없는 사람 것 · 이번에 넘긴 것
var _holes: Dictionary = {}
var _loose_holes: Array[Dictionary] = []
var holes_shown: Array[Dictionary] = []

## 앞줄 그림에 몸이 가려졌나 (C-236): 몸 다섯 점 중 셋 이상이 앞줄 그림의 칠해진 도트에 덮임 (여러 그림이 나눠 가려도 합쳐 셈). 그림이 없으면 (색 상자) 네모로
static func body_covered(sprites: Array[Dictionary], at: Vector2, foot: Vector2, cs: float, art: float) -> bool:
	var k: float = cs / 16.0
	var body := Rect2(foot - Vector2(BODY_DOTS.x / 2.0, BODY_DOTS.y) * k, BODY_DOTS * k)
	var front: Array[Dictionary] = []
	for s: Dictionary in sprites:
		if s.get("open", false):  # 바닥만 있는 마당 (대련장, C-294): 안에 선 사람을 안 가림
			continue
		if GridView.is_behind(at, s) and (s.rect as Rect2).intersects(body):
			front.append(s)
	if front.is_empty():
		return false
	var hits: int = 0
	for d: Vector2 in BODY_POINTS:
		var pt: Vector2 = foot + d * k
		for s: Dictionary in front:
			var r: Rect2 = s.rect
			if r.has_point(pt) and (s.get("tex") == null or PixelArt.opaque_at(s.tex, (pt - r.position) / art)):
				hits += 1
				break
	return hits >= 3

## 사람이 선 자리의 구멍을 스르르 열고 닫음. 열쇠가 없으면 바로. 앞줄로 나온 사람도 다 닫힐 때까지는 가려졌던 줄로 셈
func _hole(key: String, behind: bool, foot: Vector2, row: float) -> void:
	if key == "":
		if behind:
			_loose_holes.append({"foot": foot, "row": row, "open": 1.0})
		return
	var h: Dictionary = _holes.get(key, {"open": 1.0 if behind else 0.0, "ms": Time.get_ticks_msec(), "row": row})
	h.foot = foot - scene.grid_view.origin
	h.behind = behind
	h.seen = true
	if behind:
		h.row = row
	_holes[key] = h


## 이번 프레임의 구멍을 지도에 넘김 (_draw 끝). 안 그린 사람 (집에 들어감)의 구멍도 그 자리에서 닫힘. 실제 시간으로 (일시정지 중에도)
func _show_holes() -> void:
	var now: int = Time.get_ticks_msec()
	var list: Array[Dictionary] = _loose_holes.duplicate()
	_loose_holes.clear()
	for key: String in _holes.keys():
		var h: Dictionary = _holes[key]
		var inside: bool = h.seen and h.behind
		h.open = move_toward(float(h.open), 1.0 if inside else 0.0, float(now - int(h.ms)) / 1000.0 / HOLE_SECONDS)
		h.ms = now
		if float(h.open) > 0.0:
			list.append({"foot": (h.foot as Vector2) + scene.grid_view.origin, "row": h.row, "open": h.open})
		elif not h.seen:
			_holes.erase(key)
		h.seen = false
	BodyHole.show(scene.grid_view.material as ShaderMaterial, list, scene.grid_view.art_scale())
	holes_shown = list


func _notification(what: int) -> void:
	if what == NOTIFICATION_VISIBILITY_CHANGED and not is_visible_in_tree() and scene != null and scene.grid_view.material != null:  # 컷신이 사람을 숨김
		_holes.clear()
		BodyHole.show(scene.grid_view.material as ShaderMaterial, [], scene.grid_view.art_scale())

func _person(tex: Texture2D, pos: Vector2, cs: float, tint: Color, at: Vector2, facing: float = 1.0, look: int = 0, frame: int = 0, fade_key: String = "", shot: Dictionary = {}) -> void:
	var sheet: Texture2D = PixelArt.walk_sheet(tex)
	var size := Vector2(cs, cs * 2.0) if tex == null else Vector2(tex.get_size()) * (cs / 16.0)  # 그림 크기대로 (영지민 16×32 · 구울 16×24)
	var cell: Vector2 = PixelArt.walk_cell(sheet)  # 한 칸 크기는 시트마다 (영지민 18×29 · 동료 40×40, C-230)
	if sheet != null:
		size = cell * (cs / 16.0)
	var rect := Rect2(pos - Vector2(size.x / 2.0, size.y), size)
	var behind: bool = body_covered(scene.grid_view.sprites, at, pos, cs, scene.grid_view.art_scale())
	if fade_key != "":
		_behind[fade_key] = behind  # 누르는 자리가 다시 안 재게 (C-276)
	_hole(fade_key, behind, pos, at.y)
	if not shot.is_empty():  # 만들어 둔 장면 (ResidentMotion): 그림 (0, 0) = 발에서 왼쪽 9 · 위 29칸
		var pic: Texture2D = shot.tex
		draw_set_transform(pos, 0.0, Vector2(-1.0 if facing < 0.0 else 1.0, 1.0) * cs / 16.0)
		draw_texture_rect(pic, Rect2(Vector2(shot.at as Vector2i) - Vector2(9, 29), pic.get_size()), false, tint)
		draw_set_transform(Vector2.ZERO)
	elif tex == null:
		draw_circle(rect.get_center(), cs * 0.25, tint)
	elif sheet != null or facing < 0.0:  # 네 방향 시트 · 왼쪽을 볼 땐 좌우를 뒤집어 그림
		draw_set_transform(pos, 0.0, Vector2(-1.0 if facing < 0.0 else 1.0, 1.0))
		var box := Rect2(Vector2(-size.x / 2.0, -size.y), size)
		if sheet != null:
			draw_texture_rect_region(sheet, box, PixelArt.walk_region(look, frame, cell), tint)
		else:
			draw_texture_rect(tex, box, false, tint)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	else:
		draw_texture_rect(tex, rect, false, tint)
