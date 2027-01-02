class_name RaidMarch
extends Control
## 군대가 오는 밤의 18:00 (지도 위 연출): 창문이 꺼지고 → 갈림길에 횃불 → 두 줄로 마을 길을 올라와 → 영주 집 앞에 늘어섬 → 큰 글자 → finished.
## 남작의 선발대 · 남작 본대의 반격 · 교단의 진격이 같이 씀. 깃발과 큰 글자만 다르고 대사는 선발대만. 한 판에서 두 번째부터는 짧게.
## 시각 t (초) 하나로 모든 것을 정함 (웹의 타임라인 애니메이션). 장면 조각 (clips)을 이어 보여 줘서, 짧은 판은 조각만 다름.

signal finished

## 화면 테스트가 끔
static var skip_all: bool = false
const MEN: int = 12
const GAP: float = 1.3
const PACE: float = 2.75
const ZOOM_FAR: float = 24.0
const ZOOM_ROAD: float = 32.0
const ZOOM_DOOR: float = 48.0
## 장면이 바뀌는 시각 (초)
const PAN_AT: float = 4.7
const TORCH_AT: float = 7.0
const WALK_AT: float = 11.0
const DOOR_AT: float = 16.8
const LINE_AT: float = 24.6
const TITLE_AT: float = 26.0
const LAST: float = 30.0
## 보여 줄 조각 [부터, 까지]: 다 · 대사 없이 · 두 번째부터 (약 8초)
const FULL: Array[Vector2] = [Vector2(0.0, LAST)]
const SILENT: Array[Vector2] = [Vector2(0.0, 17.4), Vector2(LINE_AT, LAST)]
const SHORT: Array[Vector2] = [Vector2(13.6, DOOR_AT), Vector2(LINE_AT, LAST)]
## 횃불이 켜지는 시각 (사람 순서)
const LIT: Array[float] = [7.0, 8.2, 8.2, 9.1, 9.1, 9.1, 9.1, 9.8, 9.8, 9.8, 10.4, 10.4]
## 북이 울리는 [시각, 세기]. 화면도 같이 조금 흔들림
const BEATS: Array[Vector2] = [Vector2(7.0, 0.3), Vector2(8.2, 0.36), Vector2(9.1, 0.42), Vector2(9.8, 0.48), Vector2(10.4, 0.55), Vector2(11.2, 0.6), Vector2(12.0, 0.65), Vector2(12.8, 0.7),
	Vector2(13.6, 0.75), Vector2(14.4, 0.8), Vector2(15.2, 0.85), Vector2(16.0, 0.9), Vector2(16.8, 0.55), Vector2(18.4, 0.45), Vector2(20.0, 0.5), Vector2(21.6, 0.55), Vector2(23.2, 0.65), Vector2(24.6, 1.0)]
## 그 밖의 소리 [시각, 이름, 세기]
const NOISES: Array[Array] = [[0.0, "night_wind", 0.9], [3.5, "door_bolt", 0.8], [3.95, "door_bolt", 0.7], [4.3, "door_bolt", 0.5], [7.0, "torch_lit", 0.6], [8.2, "torch_lit", 0.6], [9.1, "torch_lit", 0.8],
	[9.8, "torch_lit", 0.8], [10.4, "torch_lit", 0.9], [11.0, "war_steps", 1.0], [24.75, "war_horn", 1.0], [26.0, "war_boom", 1.0]]
## 대사 [부터, 까지, 누구, 표정, 글]
const LINES: Array[Array] = [[17.6, 20.8, "sebas", "stern", "손님이 오셨습니다, 아가씨. 초대한 기억은 없습니다만."], [21.0, 24.5, "mirabel", "angry", "…내 마을에 신발도 안 털고 들어왔어."]]
## 하늘빛: 해 질 녘 → 밤 (분)
const SKY_FROM: float = 1085.0
const SKY_TO: float = 1210.0
const SHADE: String = "shader_type canvas_item;
uniform vec4 lights[40]; uniform int n = 0; uniform float dim = 0.0; uniform vec2 res = vec2(1152.0, 648.0); uniform float dot_px = 2.0;
void fragment() {
	vec2 p = (floor(UV * res / dot_px) + 0.5) * dot_px;
	float k = 0.0;
	for (int i = 0; i < n; i++) {
		vec2 d = p - lights[i].xy;
		d.y *= 1.35;
		float v = clamp(1.0 - length(d) / lights[i].z, 0.0, 1.0);
		k += v * v * (3.0 - 2.0 * v) * lights[i].w;
	}
	k = floor(clamp(k, 0.0, 1.0) * 9.0 + 0.5) / 9.0;
	COLOR = vec4(mix(vec3(0.012, 0.016, 0.07), vec3(0.75, 0.30, 0.05), k), mix(dim, 0.13, k));
}"

var scene: TerritoryScene
## "vanguard" 선발대 · "counter" 본대의 반격 · "crusade" 교단의 진격
var kind: String = "vanguard"
var title: String = ""
var clips: Array[Vector2] = FULL
var clip: int = 0
var t: float = 0.0
var sounds := SceneSounds.new()
## 행렬이 걷는 길 (지도 칸, 사람 발) · 곳곳까지의 거리 · 처음에 맨 앞이 선 거리
var road: PackedVector2Array = []
var _far: PackedFloat32Array = []
var _start: float = 0.0
## 집 앞에 늘어설 자리 (깃발 · 북 · 병사 열둘)
var posts: Array[Vector2] = []
var _sebas: Vector2 = Vector2.ZERO
var _home: Vector2 = Vector2.ZERO
var _gate: Vector2 = Vector2.ZERO
var _off_at: Dictionary = {}
## 집으로 뛰는 영지민 {tex, path, from, sec}
var _runners: Array[Dictionary] = []
var _done: bool = false
var _world := Control.new()
var _night := ColorRect.new()
var _top := Control.new()
var _flames: Array[Array] = []
var _soldier: Texture2D = PixelArt.texture("raid", "soldier")
var _flag: Texture2D = PixelArt.texture("raid", "flag")


## 이 밤에 온 군대의 행렬을 보여 주고 then
static func play(on: TerritoryScene, then: Callable) -> void:
	var run: RunState = on.the_run
	if skip_all or DepartureFx.skip_all:
		then.call()
		return
	on.clear_for_scene()
	on.hud.close_popup()
	on.set_mode(TerritoryScene.Mode.SELECT)
	on.close_selection()
	on.tabs.toggle("")
	if on.in_cellar:
		on.leave_cellar()
	on.ui_root.visible = false
	var march := RaidMarch.new()
	march.name = "RaidMarch"
	march.scene = on
	march.kind = kind_of(run)
	march.title = title_of(run)
	march.clips = SHORT if run.field_flags.has(Flags.RAID_SEEN) else FULL if march.kind == "vanguard" else SILENT
	run.field_flags[Flags.RAID_SEEN] = true
	march.finished.connect(then, CONNECT_ONE_SHOT)  # 까만 화면은 준비 창이 뜰 때까지 그대로
	var layer := CanvasLayer.new()
	layer.layer = 24
	on.add_child(layer)
	on.cutscene = march
	layer.add_child(march)


static func kind_of(run: RunState) -> String:
	if not run.defense.counter_tonight():
		return "crusade"
	return "vanguard" if run.defense.vanguard_tonight() else "counter"


static func title_of(run: RunState) -> String:
	match kind_of(run):
		"crusade":
			return "교단의 진격"
		"vanguard":
			return "남작의 선발대"
	return String((((load(RunState.FRONTIER_MAP) as NightMapData).finale as Dictionary).get(String(run.defense.counter.realm), {}) as Dictionary).get("army", "이웃 군대"))


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(sounds)
	for c: Control in [_world, _night, _top]:
		c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		c.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		add_child(c)
	var m := ShaderMaterial.new()
	m.shader = Shader.new()
	m.shader.code = SHADE
	_night.material = m
	_world.draw.connect(_draw_world)
	_top.draw.connect(_draw_top)
	add_child(GameTheme.skip_button("RaidSkip", skip))
	GameStore.now.music.hold(self, Music.QUIET)
	scene.people.visible = false
	_find_road()
	_find_posts()
	_find_runners()
	var rng := RandomNumberGenerator.new()
	rng.seed = scene.terr.day
	for b in scene.terr.buildings:  # 창문이 하나씩. 영지민이 뛰어드는 집은 맨 나중
		_off_at[int(b.uid)] = 1.2 + rng.randf() * 3.0
	for r: Dictionary in _runners:
		_off_at[int(r.home)] = float(r.from) + float(r.sec) + 0.3
	for uid: int in scene.shut_homes:  # 오후에 이미 꺼진 창문 (RaidEve)
		_off_at[uid] = 0.0
	t = clips[0].x
	if t > 0.0:
		_noises(0.0, 0.01)  # 바람은 처음부터
	_show()


func _exit_tree() -> void:
	if is_instance_valid(scene):
		scene.sky_at = -1.0
		scene.shut_homes = {}
		scene.grid_view.shake = Vector2.ZERO


# ── 자리 찾기 ─────────────────────────────────────────

func _walkable(at: Vector2) -> bool:
	return scene.terr.logistics.lord_walkable(Vector2i(at.floor()))


static func _foot(c: Vector2i) -> Vector2:
	return Vector2(c) + Vector2(0.5, 0.7)


## 갈림길 앞에서 옆으로 물러난 곳 (행렬 길이만큼) → 갈림길 → 영주 집 앞. 건물 · 나무를 돌아감 (영주 걷기와 같은 길찾기)
func _find_road() -> void:
	var t_logic: TerritoryLogic = scene.terr
	var gate: Vector2i = t_logic.logistics.portal_door()
	var castle: Rect2i = t_logic.map.castle_rect()
	_home = Vector2(castle.get_center().x, castle.end.y)
	var front := Vector2i(int(_home.x), castle.end.y + 4)
	var want: int = ceili((MEN / 2 + 1) * GAP) + 1
	var back := Vector2i.ZERO
	var most: int = 0
	for dir: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.DOWN]:
		var n: int = 0
		while n < want and t_logic.logistics.lord_walkable(gate + dir * (n + 1)):
			n += 1
		if n > most:
			most = n
			back = dir
	road = []
	for i in range(most, 0, -1):
		road.append(_foot(gate + back * i))
	road.append(_foot(gate))
	for c: Vector2i in t_logic.logistics.path_for_lord(gate, front):
		road.append(_foot(c))
	if road.size() < 2:  # 길이 막힌 영지: 집 앞에서만
		road = [_foot(front + Vector2i(0, 6)), _foot(front)]
	_far = [0.0]
	for i in range(1, road.size()):
		_far.append(_far[-1] + road[i].distance_to(road[i - 1]))
	_start = minf(float(most), _far[-1])
	_gate = _at(_start)[0]


## 길 위의 거리 → [칸, 걷는 쪽]
func _at(d: float) -> Array:
	d = clampf(d, 0.0, _far[-1])
	for i in range(1, road.size()):
		if d <= _far[i]:
			var dir: Vector2 = (road[i] - road[i - 1]).normalized()
			return [road[i - 1] + dir * (d - _far[i - 1]), dir]
	return [road[-1], Vector2.UP]


## want에서 가장 가까운, 비어 있고 걸어올 수 있는 자리
func _free(want: Vector2) -> Vector2:
	var best: Vector2 = want
	var gap: float = INF
	var c := Vector2i(want.floor())
	var tries: Array[Vector2] = [want]
	for y in range(c.y - 6, c.y + 7):
		for x in range(c.x - 8, c.x + 9):
			tries.append(_foot(Vector2i(x, y)))
	for at: Vector2 in tries:
		if at.y > _home.y + 0.6 and at.distance_to(want) < gap and _walkable(at) and posts.all(func(p: Vector2) -> bool: return p.distance_to(at) >= 1.15):
			best = at
			gap = at.distance_to(want)
	return best


func _find_posts() -> void:
	_sebas = _free(_home + Vector2(1.9, 1.9))
	posts = [_sebas]
	posts.append(_free(_home + Vector2(0.0, 4.9)))
	posts.append(_free(_home + Vector2(1.7, 5.2)))
	for i in MEN:
		posts.append(_free(_home + Vector2((i % 6 - 2.5) * 1.75, 6.3 + floori(i / 6.0) * 1.5)))
	posts.remove_at(0)


## 마지막 영지민 둘: 영주 집에서 가까운 집으로
func _find_runners() -> void:
	var list: Array[Dictionary] = []
	for p in scene.terr.book.people:
		var home: int = int(p.get("home", 0))
		if home == 0 or p.get("down", false) or list.any(func(q: Dictionary) -> bool: return int(q.home) == home):
			continue
		var door: Vector2i = scene.terr.logistics.rest_door(p)
		var path: Array[Vector2i] = scene.terr.logistics.path_for_lord(Vector2i(_home) + Vector2i(0, 4), door)
		if path.size() >= 3:
			list.append({"p": p, "home": home, "path": path.slice(-7), "far": path.size()})
	list.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a.far) < int(b.far))
	for r: Dictionary in list.slice(0, 2):
		var p: Dictionary = r.p
		_runners.append({"tex": PixelArt.servant(int(p.id), String(p.get("gender", ""))), "home": r.home, "path": (r.path as Array).map(_foot), "from": 0.4 + 0.5 * _runners.size(), "sec": (r.path as Array).size() * 0.45})


# ── 시각 ──────────────────────────────────────────────

func _process(delta: float) -> void:
	if _done:
		return
	var was: float = t
	t = minf(t + delta, clips[clip].y)
	_noises(was, t)
	if t >= clips[clip].y:
		clip += 1
		if clip >= clips.size():
			_finish()
			return
		t = clips[clip].x
		_noises(t - 0.01, t)
	_show()


func _noises(from: float, to: float) -> void:
	for beat: Vector2 in BEATS:
		if beat.x > from and beat.x <= to:
			sounds.ring("war_drum", linear_to_db(beat.y))
	for n: Array in NOISES:
		if float(n[0]) >= from and float(n[0]) < to:
			sounds.ring(String(n[1]), linear_to_db(float(n[2])))
	if from < DOOR_AT and to >= DOOR_AT or from < LINE_AT and to >= LINE_AT:
		sounds.stop("war_steps")


func skip() -> void:
	if not _done:
		_finish()


## 끝: 까만 화면으로 멈춰 있음 (다음 화면이 뜰 때까지)
func _finish() -> void:
	_done = true
	t = LAST
	sounds.stop_all()
	scene.grid_view.shake = Vector2.ZERO
	_top.queue_redraw()
	finished.emit()


## 누름: 말이 나오는 중이면 그 말을 마저 보이고, 다시 누르면 다음으로
func _tap() -> void:
	for line: Array in LINES:
		if t >= float(line[0]) and t < float(line[1]) and clips == FULL:
			var full: float = float(line[0]) + String(line[4]).length() / 24.0
			var was: float = t
			t = full if t < full else float(line[1])
			_noises(was, t)
			_show()
			return


func _gui_input(event: InputEvent) -> void:
	var click := event as InputEventMouseButton
	if click != null and click.pressed and click.button_index == MOUSE_BUTTON_LEFT:
		_tap()
		accept_event()


func _input(event: InputEvent) -> void:
	var view: Viewport = get_viewport()  # 닫으면서 트리에서 빠지면 나중에는 null
	if event.is_echo() or not event.is_pressed() or not event is InputEventKey:
		return
	if event.is_action_pressed("ui_cancel"):
		skip()
	elif event.is_action_pressed("ui_accept"):
		_tap()
	view.set_input_as_handled()


func _ease(a: float, b: float) -> float:
	return smoothstep(a, b, t)


## 맨 앞이 걸어온 거리
func _lead() -> float:
	return minf(_start + maxf(t - WALK_AT, 0.0) * PACE, _far[-1])


## 지금 보이는 병사들 [칸, 보는 쪽, 걷는 중, 횃불 0 ~ 1, 누구 (flag · drum · man)]
func men() -> Array[Array]:
	var out: Array[Array] = []
	if t < TORCH_AT - 0.4 or (t >= DOOR_AT and t < LINE_AT):
		return out
	if t >= LINE_AT:
		for i in posts.size():
			out.append([posts[i], Vector2.UP, false, 0.0 if i < 2 else 1.0, "flag" if i == 0 else "drum" if i == 1 else "man"])
		return out
	var walk: bool = t >= WALK_AT and _lead() < _far[-1]
	for i in MEN + 2:
		var d: float = _lead() - (float(i) if i < 2 else 2.0 + floorf((i - 2) / 2.0)) * GAP
		if d < 0.0:  # 아직 숲길에서 안 나온 사람
			continue
		var spot: Array = _at(d)
		var cell: Vector2 = spot[0]
		if i >= 2:  # 두 줄. 한쪽이 막혔으면 길 가운데로
			var side: Vector2 = cell + (spot[1] as Vector2).orthogonal() * (0.5 if i % 2 == 0 else -0.5)
			if _walkable(side):
				cell = side
		out.append([cell, spot[1], walk, clampf((t - LIT[i - 2]) / 0.18, 0.0, 1.0) if i >= 2 else 0.0, "flag" if i == 0 else "drum" if i == 1 else "man"])
	return out


## 화면 흔들림 (1배에서 픽셀). 「화면 흔들림」을 껐으면 0
func shake_level() -> float:
	if not GameSettings.now.fx_shake:
		return 0.0
	if t >= TITLE_AT and t < TITLE_AT + 0.5:
		return 6.0 * (1.0 - (t - TITLE_AT) / 0.5)
	var level: float = 0.0
	for beat: Vector2 in BEATS:
		if beat.x > 10.5 and t >= beat.x and t < beat.x + 0.3:
			level = maxf(level, (1.0 - (t - beat.x) / 0.3) * (1.6 if beat.x < LINE_AT else 2.5))
	return level


# ── 그리기 ────────────────────────────────────────────

func _show() -> void:
	var g: GridView = scene.grid_view
	var middle: Vector2 = scene.terr.castle_center()
	var cam: Vector2 = middle + Vector2(-1.0, 3.5)
	var zoom: float = ZOOM_FAR
	if t >= LINE_AT:
		zoom = ZOOM_ROAD
		cam = _home + Vector2(0.0, lerpf(3.0, 2.4, _ease(LINE_AT, LAST)))
	elif t >= DOOR_AT:
		zoom = ZOOM_DOOR
		cam = _home + Vector2(0.6, 0.4)
	elif t >= WALK_AT + 0.9:
		zoom = ZOOM_ROAD
		cam = _at(maxf(_lead() - 2.6, 0.0))[0] + Vector2(0, -1.6)
	else:
		cam = cam.lerp(_gate + Vector2(0, -2.0), _ease(PAN_AT, PAN_AT + 2.0))
	g.zoom_px = zoom
	g.focus_cell(cam)
	scene.sky_at = lerpf(SKY_FROM, SKY_TO, _ease(0.3, 5.0))
	var off: Dictionary = {}
	for uid: int in _off_at:
		if t >= float(_off_at[uid]):
			off[uid] = true
	scene.shut_homes = off
	var level: float = shake_level()
	var f: int = int(t * 30.0)
	g.shake = Vector2((1.0 if f % 2 == 0 else -1.0) * level, (1.0 if f % 4 < 2 else -1.0) * level * 0.7).round()
	g.queue_redraw()
	_light(g, zoom / 16.0)
	_world.queue_redraw()
	_top.queue_redraw()


func _light(g: GridView, px: float) -> void:
	var lights: PackedVector4Array = []
	_flames = []
	if t < 5.5 or t >= DOOR_AT:  # 영주 집 창: 불 켜진 창은 여기 하나
		var house: Vector2 = g.cell_to_screen(scene.terr.castle_center() + Vector2(0.6, 1.0))
		lights.append(Vector4(house.x, house.y, 115.0 * px, 0.55 * _ease(1.0, 4.0)))
	for m: Array in men():
		if float(m[3]) <= 0.0:
			continue
		var foot: Vector2 = g.cell_to_screen(m[0])
		var hand: Vector2 = foot + Vector2(-9 if (m[1] as Vector2).x < -0.5 else 8, -21) * px
		if not _covered(g, m[0], hand):
			_flames.append([hand, float(m[3]), px])
		lights.append(Vector4(hand.x, hand.y + 12 * px, (56.0 + 3.0 * sin(t * 11.0 + foot.x)) * px, 0.62 * float(m[3])))
	if t >= DOOR_AT and t < LINE_AT:  # 아래에서 번져 오는 횃불 빛
		var k: float = _ease(DOOR_AT + 0.2, LINE_AT - 1.1)
		for i in 5:
			lights.append(Vector4(size.x * (0.1 + 0.2 * i), size.y * lerpf(1.39, 0.93, k) + 10.0 * sin(t * 9.0 + i * 2.0), 400.0, 0.6 * k))
	var mat: ShaderMaterial = _night.material
	mat.set_shader_parameter("lights", lights)
	mat.set_shader_parameter("n", lights.size())
	mat.set_shader_parameter("dim", lerpf(0.0, 0.66, _ease(1.5, 6.4)))
	mat.set_shader_parameter("res", size)
	mat.set_shader_parameter("dot_px", px)


## 앞에 선 건물 · 나무가 이 불을 가리나
func _covered(g: GridView, cell: Vector2, at: Vector2) -> bool:
	return g.sprites.any(func(s: Dictionary) -> bool:
		var r: Rect2 = s.rect
		return s.tex != null and (s.foot as Rect2).end.y > cell.y + 0.3 and r.has_point(at) and PixelArt.opaque_at(s.tex, (at - r.position) * Vector2((s.tex as Texture2D).get_size()) / r.size))


func _draw_world() -> void:
	var g: GridView = scene.grid_view
	var px: float = g.cell_size() / 16.0
	for r: Dictionary in _runners:
		var k: float = (t - float(r.from)) / float(r.sec)
		if t < 6.0 and k < 1.0 and r.tex != null:
			var path: Array = r.path
			var d: float = clampf(k, 0.0, 1.0) * (path.size() - 1)
			var i: int = mini(int(d), path.size() - 2)
			_person(r.tex, (path[i] as Vector2).lerp(path[i + 1], d - i), path[i + 1] - path[i], k > 0.0, g.modulate.lerp(Color.WHITE, 0.25))
	if t >= DOOR_AT:
		HouseLife.draw(_world, g, scene.terr, {"curtain": true, "open": HouseLife.HALF if t > 20.8 else HouseLife.SHUT, "who": "lord"})
		_person(PixelArt.character("sebas"), _sebas, Vector2.LEFT if t > 20.8 and t < LINE_AT else Vector2.DOWN, false, g.modulate.lerp(Color.WHITE, 0.25))
	var list: Array[Array] = men()
	list.sort_custom(func(a: Array, b: Array) -> bool: return (a[0] as Vector2).y < (b[0] as Vector2).y)
	for m: Array in list:
		var foot: Vector2 = g.cell_to_screen(m[0])
		var left: bool = (m[1] as Vector2).x < -0.5
		if m[4] == "flag":
			_draw_flag(foot + Vector2(-8 if left else 6, 0) * px, px)
		_soldier_at(m[0], m[1], m[2], int((m[0] as Vector2).x * 3.0))
		if m[4] == "drum":
			var d: Vector2 = foot + (Vector2(-12, -11) if left else Vector2(4, -10)) * px
			for q: Array in [[Rect2(-1, -1, 11, 10), Color("1b1020")], [Rect2(0, 0, 9, 2), Color("e8dcc0")], [Rect2(0, 2, 9, 5), Color("8a2433")], [Rect2(0, 7, 9, 1), Color("d6a63c")]]:
				_world.draw_rect(Rect2(d + (q[0] as Rect2).position * px, (q[0] as Rect2).size * px), q[1])
		_draw_fronts(g, m[0], px)


func _person(tex: Texture2D, cell: Vector2, dir: Vector2, moving: bool, tint: Color) -> void:
	var g: GridView = scene.grid_view
	var px: float = g.cell_size() / 16.0
	var foot: Vector2 = g.cell_to_screen(cell)
	_shadow(foot, px)
	PixelArt.draw_actor(_world, tex, foot + Vector2(0, 2) * px, px, {"dir": dir, "moving": moving, "look": true, "tint": tint})


func _shadow(foot: Vector2, px: float) -> void:
	_world.draw_set_transform(foot, 0.0, Vector2(1, 0.34))
	_world.draw_circle(Vector2.ZERO, 7 * px, Color(0, 0, 0, 0.3))
	_world.draw_set_transform(Vector2.ZERO)


func _soldier_at(cell: Vector2, dir: Vector2, moving: bool, salt: int) -> void:
	var g: GridView = scene.grid_view
	var px: float = g.cell_size() / 16.0
	var foot: Vector2 = g.cell_to_screen(cell)
	_shadow(foot, px)
	var one: Vector2 = Vector2(_soldier.get_size()) / Vector2(PixelArt.WALK_COLS, PixelArt.WALK_ROWS)
	var look: int = PixelArt.Look.SIDE if absf(dir.x) > absf(dir.y) else PixelArt.Look.UP if dir.y < 0 else PixelArt.Look.DOWN
	var frame: int = [1, 0, 2, 0][absi(int(t / 0.14) + salt) % 4] if moving else 0
	_world.draw_set_transform(foot, 0.0, Vector2(-1.0 if dir.x < 0 and look == PixelArt.Look.SIDE else 1.0, 1.0))
	_world.draw_texture_rect_region(_soldier, Rect2(Vector2(-one.x / 2, -one.y + 2) * px, one * px), PixelArt.walk_region(look, frame, one))
	_world.draw_set_transform(Vector2.ZERO)


## 앞에 선 건물 · 나무를 병사 둘레만 한 번 더 그림 → 뒤로 지나가는 것처럼
func _draw_fronts(g: GridView, cell: Vector2, px: float) -> void:
	var area := Rect2(g.cell_to_screen(cell) - Vector2(14, 60) * px, Vector2(40, 64) * px)
	for thing: Dictionary in g.sprites:
		var r: Rect2 = thing.rect
		if thing.tex == null or not bool(thing.get("solid", true)) or (thing.foot as Rect2).end.y <= cell.y + 0.3 or not r.intersects(area):
			continue
		var part: Rect2 = r.intersection(area)
		var dots: Vector2 = Vector2((thing.tex as Texture2D).get_size()) / r.size
		_world.draw_texture_rect_region(thing.tex, part, Rect2((part.position - r.position) * dots, part.size * dots), g.modulate)


## 깃발 (펄럭임). 교단은 같은 깃대에 흰 천과 붉은 십자 (임시)
func _draw_flag(foot: Vector2, px: float) -> void:
	var h: int = _flag.get_height()
	for c in _flag.get_width():
		var y: float = 0.0 if c < 5 else roundf(sin(t * 5.0 - c * 0.35) * (c / 26.0) * 1.6)
		var at: Vector2 = foot + Vector2(-3 + c, -h - 2 + y) * px
		_world.draw_texture_rect_region(_flag, Rect2(at, Vector2(1, h) * px), Rect2(c, 0, 1, h))
		if kind == "crusade" and c >= 5 and c < 24:
			_world.draw_rect(Rect2(at + Vector2(0, 4) * px, Vector2(1, 18) * px), Color("e8dcc0"))
			var bar: bool = c >= 13 and c < 16
			_world.draw_rect(Rect2(at + Vector2(0, 6 if bar else 11) * px, Vector2(1, 14 if bar else 3) * px), Color("b02a35"))


func _draw_top() -> void:
	for f: Array in _flames:
		torch(_top, f[0], f[1], f[2], t)
	DialogBox.draw_bars(_top, size)
	if t < 4.6:
		DialogBox.draw_caption(_top, size, "%d일 저녁" % scene.terr.day)
	if clips == FULL:
		for line: Array in LINES:
			if t >= float(line[0]) and t < float(line[1]):
				DialogBox.draw_say(_top, size, line[2], Portraits.face_of(line[2], line[3]), line[4], (t - float(line[0])) * 24.0)
	if t >= TITLE_AT:
		big_title(_top, size, title, t - TITLE_AT)
	var black: float = maxf(1.0 - (t - clips[0].x) / 0.5, _ease(LAST - 0.8, LAST - 0.05))
	if absf(t - DOOR_AT) < 0.12 or absf(t - LINE_AT) < 0.12:
		black = 1.0
	if black > 0.0:
		_top.draw_rect(Rect2(Vector2.ZERO, size), Color(0, 0, 0, black))


## 횃불 하나 (손 = at, 도트 하나 = px, 세기 k)
static func torch(ci: CanvasItem, at: Vector2, k: float, px: float, clock: float) -> void:
	if k <= 0.0:
		return
	var j: int = int(clock * 9.0 + at.x * 0.05)
	StoryArt.glow(ci, at, 26.0 * px, Color("ff9a35"), 0.3 * k)
	var h: float = [7.0, 8.0, 6.0, 8.0][j % 4]
	for q: Array in [[Rect2(-1, 2, 2, 9), "4a2c1e"], [Rect2(-2, 3 - h, 4, h), "e8622a"], [Rect2(-3, -2, 6, 4), "e8622a"], [Rect2(-2, -2, 4, 4), "ffb13b"], [Rect2(-1, -1, 2, 3), "fff0b0"], [Rect2([-1, 0, 1, 0][j % 4], -h - 1 - j % 3, 1, 1), "ff9a35"]]:
		ci.draw_rect(Rect2(at + (q[0] as Rect2).position * px, (q[0] as Rect2).size * px), Color(Color(String(q[1])), k))


## 화면 가운데 띠와 큰 글자 (쿵 하고 박힘). since = 나온 뒤 초 · fade = 사라지는 정도 (0 ~ 1). 방어전의 물결 글자도 씀
static func big_title(ci: CanvasItem, view: Vector2, text: String, since: float, fade: float = 0.0, height: int = 60) -> void:
	var a: float = clampf(since / 0.1, 0.0, 1.0) * (1.0 - fade)
	if a <= 0.0:
		return
	var z: int = roundi(lerpf(2.0, 1.0, clampf(since / 0.1, 0.0, 1.0)) * height)
	var y: float = roundf(view.y * 0.33)
	var font: Font = GameTheme.pixel(60)
	ci.draw_rect(Rect2(0, y - height * 1.3, view.x, height * 1.88), Color(0.02, 0.01, 0.05, 0.62 * a))
	for e: float in [-1.33, 0.58]:
		ci.draw_rect(Rect2(0, y + e * height, view.x, 2), Color(0.84, 0.65, 0.24, a))
	var p := Vector2((view.x - font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, z).x) / 2.0, y)
	ci.draw_string_outline(font, p, text, HORIZONTAL_ALIGNMENT_LEFT, -1, z, 14, Color(0.1, 0.02, 0.04, a))
	ci.draw_string(font, p, text, HORIZONTAL_ALIGNMENT_LEFT, -1, z, Color(1.0, 0.86, 0.5, a))
