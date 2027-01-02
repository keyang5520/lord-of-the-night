class_name FoeArtView
extends Control
## 적의 고유 기술 연출 (보이고 들리는 것만, 규칙은 DarkBattleLogic): 예고 (바닥에 차오르는 붉은 자리 + 이름) → 터짐 (기술마다 다른 그림) → 끊김 (유리처럼 깨짐).
## 이 노드는 인물 앞, _ground는 인물 뒤 (바닥). 로직의 art_started · art_fired · art_broken을 듣고, 시간은 무대 그림과 같이 흐름 (advance).
## 그림은 배경 도트 칸 (576 × 324)에 맞춘 네모로 찍음. 웹으로 치면 이벤트를 듣는 파티클 캔버스 두 장.

const DANGER := Color("ff4052")
const HOT := Color("ffe2c4")
const MEND := Color("9be0a0")
const ASH := Color("c3cbe0")
const MOON := Color("e6ecff")
const FIRE := Color("ff7a2a")
const COIN := Color("ffd76b")
const SILVER := Color("dff0ff")
const DIRT := Color("8a6f5a")
## 기술 → 소리 [예고, 음높이, 크기 더하기, 터짐, 음높이, 크기 더하기]
const SOUNDS: Dictionary = {
	"moon_howl": ["boss_howl", 1.12, -2.0, "art_wolf", 1.0, 0.0],
	"fire_rain": ["gate_bell", 1.3, -1.0, "art_fire", 1.0, 0.0],
	"gold_burst": ["coin", 0.7, 0.0, "art_gold", 1.0, 0.0],
	"lamp_sweep": ["oath", 0.8, 0.0, "art_beam", 1.0, 0.0],
	"pounce": ["art_growl", 1.0, 0.0, "stroke", 0.9, 0.0],
	"silver_cross": ["bell", 1.7, -2.0, "art_silver", 1.0, 0.0],
	"quake": ["drum", 0.7, 3.0, "boom", 0.75, 1.0],
	"aimed_shot": ["tether", 1.5, -10.0, "claw", 1.5, -7.0],
	"mend": ["whisper", 1.3, -7.0, "bless", 1.4, -8.0],
}
const SOUND_OTHER: Array = ["menace", 0.9, 2.0, "boom", 1.0, -2.0]
## 보통 적의 작은 기술: 떨림도 번쩍임도 없이 가늘게
const SMALL: Array[String] = ["aimed_shot", "mend"]
## 터진 그림이 남는 초 · 떨림 (세기, 초)
const LAST: Dictionary = {"moon_howl": 0.85, "fire_rain": 0.9, "gold_burst": 1.25, "pounce": 0.6, "silver_cross": 1.0, "quake": 1.3, "aimed_shot": 0.3, "mend": 0.8}
const SHAKE: Dictionary = {"moon_howl": [1.6, 0.25], "fire_rain": [1.3, 0.2], "gold_burst": [3.0, 0.4], "lamp_sweep": [1.4, 0.6], "pounce": [2.2, 0.25], "silver_cross": [2.8, 0.4], "quake": [4.5, 0.6]}
## 터지기 직전에 먼저 오는 것 (불화살이 떨어짐 · 자루가 날아옴)과 테두리가 번쩍이는 초
const ARROW_FALL: float = 0.3
const SACK_FLY: float = 0.6
const LAST_CALL: float = 0.45
## 빛기둥은 규칙에서 8조각으로 나뉘어 맞음: 조각의 가운데에 기둥이 서고, 폭도 조각만큼 넓게 그림
const SWEEP_PIECES: float = 8.0
const MOON_AT := Vector2(470, 70)
const BREAK_SECONDS: float = 0.75
## 한꺼번에 그리는 터짐의 한도
const MOST: int = 16

var view: DarkStageView
var _ground := Control.new()
var _clock: float = 0.0
## 예고: 유닛 → {art, area, t, total, fired}
var _casts: Dictionary[DarkUnit, Dictionary] = {}
## 터짐: {art, area, index, t, last, unit, who} · 끊김: {at, polys, t, color}
var _bursts: Array[Dictionary] = []
var _breaks: Array[Dictionary] = []
var _flash: float = 0.0
var _flash_color: Color = Color.WHITE
var _moon: float = 0.0
var _wolf: DarkFoeActor = null


func _init(on: DarkStageView) -> void:
	view = on
	name = "FoeArtView"
	_ground.name = "FoeArtGround"
	_ground.show_behind_parent = true
	for one: Control in [_ground, self]:
		one.mouse_filter = Control.MOUSE_FILTER_IGNORE
		one.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		one.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_ground.draw.connect(_draw_ground)
	view.add_child(_ground)
	view.add_child(self)


func listen(logic: DarkBattleLogic) -> void:
	logic.art_started.connect(on_started)
	logic.art_fired.connect(on_fired)
	logic.art_broken.connect(on_broken)


## 이 적이 예고 중인가 (무대가 옛 「큰 기술!」 표시를 겹쳐 그리지 않게)
func casting(unit: DarkUnit) -> bool:
	return _casts.has(unit)


func _sound(art: String, fired: bool, louder: float = 0.0) -> void:
	var row: Array = SOUNDS.get(art, SOUND_OTHER)
	var i: int = 3 if fired else 0
	view.fx.sfx.play(String(row[i]), float(row[i + 1]), float(row[i + 2]) + louder)


# ── 로직이 알려 줌 ────────────────────────────────────

func on_started(unit: DarkUnit, art: String, area: Dictionary, seconds: float) -> void:
	if view.scene.quick:
		return
	_casts[unit] = {"art": art, "area": area, "t": 0.0, "total": maxf(seconds, 0.05), "fired": 0}
	_raise(unit, true)
	_sound(art, false)


func on_fired(unit: DarkUnit, art: String, area: Dictionary, _hits: Array[DarkUnit]) -> void:
	if view.scene.quick:
		return
	var index: int = int(area.get("index", 0))
	var shape: String = String(area.get("shape", ""))
	if _casts.has(unit):
		var cast: Dictionary = _casts[unit]
		cast.fired = index + 1
		_raise(unit, false)
		if shape == "sweep" or index + 1 >= _pieces(area):
			_casts.erase(unit)
	if shape == "sweep" and index > 0:  # 기둥은 하나가 쭉 이어서 지나감
		return
	var last: float = float(LAST.get(art, 0.7))
	if shape == "sweep":
		last = float(area.get("seconds", 2.0)) + 0.6
	if _bursts.size() >= MOST:
		_bursts.pop_front()
	_bursts.append({"art": art, "area": area, "index": index, "t": 0.0, "last": last, "unit": unit, "who": view.actor(unit)})
	_sound(art, true, -2.5 if index > 0 else 0.0)
	if art == "quake":
		view.fx.sfx.play("boss_thunder", 0.8, -5.0)
	if SHAKE.has(art):
		view.fx.shake(float(SHAKE[art][0]), float(SHAKE[art][1]))
	if art in ["gold_burst", "silver_cross", "quake"]:
		_flash = 1.0
		_flash_color = SILVER if art == "silver_cross" else Color("ffe6b0")


func on_broken(unit: DarkUnit, art: String) -> void:
	if view.scene.quick:
		return
	var polys: Array[PackedVector2Array] = []
	if _casts.has(unit):
		var cast: Dictionary = _casts[unit]
		_casts.erase(unit)
		_raise(unit, false, true)
		for i in range(int(cast.fired), _pieces(cast.area)):
			polys.append(_poly(cast.area, i))
	else:  # 쓸고 지나가던 빛기둥이 도중에 끊김
		for one in _bursts:
			if one.unit == unit and one.art == "lamp_sweep" and float(one.t) < float(one.area.seconds):
				var half: float = _beam_half(one.area)
				var x: float = _beam_x(one)
				polys.append(PackedVector2Array([Vector2(x - half, 0), Vector2(x + half, 0), Vector2(x + half, _bottom()), Vector2(x - half, _bottom())]))
				one.t = float(one.last)
		if polys.is_empty():
			return
	_breaks.append({"at": view.chest(unit), "polys": polys, "t": 0.0, "small": art in SMALL, "color": MEND if art == "mend" else DANGER})
	view.fx.sfx.play("art_break", 1.15 if art in SMALL else 1.0, -5.0 if art in SMALL else 0.0)
	view.scene.show_float(view.over_head(unit), "끊었다!", DarkHud.READY, 1.2, "s" if art in SMALL else "m")


func _raise(unit: DarkUnit, on: bool, broke: bool = false) -> void:
	var who: DarkFoeActor = view.actor(unit) as DarkFoeActor
	if who != null:
		who.raise(on, broke)


## 무대 그림과 같은 시간. 등장 그림 · 변신이 전투를 세운 동안에는 예고도 멈춤
func advance(dt: float) -> void:
	_clock += dt
	var show: BossShow = view.scene.boss_show
	var held: bool = view.fx.form == "in" or (show != null and show.intro_left > 0.0)
	if view.scene.over:
		for unit: DarkUnit in _casts:
			_raise(unit, false, true)
		_casts.clear()
	if not held:
		for unit: DarkUnit in _casts.keys():
			var cast: Dictionary = _casts[unit]
			cast.t = float(cast.t) + dt
			if float(cast.t) > float(cast.total) + _step(cast.area) * _pieces(cast.area) + 1.5:  # 터짐도 끊김도 안 온 예고는 치움
				_casts.erase(unit)
				_raise(unit, false, true)
	for list: Array[Dictionary] in [_bursts, _breaks]:
		for one in list:
			one.t = float(one.t) + dt
	_bursts = _bursts.filter(func(one: Dictionary) -> bool: return float(one.t) < float(one.last))
	_breaks = _breaks.filter(func(one: Dictionary) -> bool: return float(one.t) < BREAK_SECONDS)
	_flash = maxf(_flash - dt * 4.0, 0.0)
	var moon: bool = _bursts.any(func(one: Dictionary) -> bool: return one.art == "moon_howl") or _casts.values().any(func(one: Dictionary) -> bool: return one.art == "moon_howl")
	_moon = move_toward(_moon, 1.0 if moon else 0.0, dt * (0.9 if moon else 2.2))
	queue_redraw()
	_ground.queue_redraw()


# ── 모양 (무대 좌표 → 화면) ───────────────────────────

static func _pieces(area: Dictionary) -> int:
	match String(area.get("shape", "")):
		"line":
			return (area.lines as Array).size()
		"spots":
			return (area.spots as Array).size()
	return 1


static func _step(area: Dictionary) -> float:
	return float(area.get("step", 0.0))


## 무대 길이 → 화면 픽셀
func _long(stage: float) -> float:
	return stage * DarkStageView.K * view.dot()


static func _round(at: Vector2, r: float) -> PackedVector2Array:
	var out: PackedVector2Array = []
	for i in 36:
		out.append(at + Vector2.from_angle(i * TAU / 36.0) * r)
	return out


static func _band(a: Vector2, b: Vector2, wide: float) -> PackedVector2Array:
	var side: Vector2 = (b - a).normalized().orthogonal() * wide / 2.0
	return [a + side, b + side, b - side, a - side]


static func _cross(at: Vector2, arm: float, half: float) -> PackedVector2Array:
	var out: PackedVector2Array = []
	for p: Vector2 in [Vector2(-half, -arm), Vector2(half, -arm), Vector2(half, -half), Vector2(arm, -half), Vector2(arm, half), Vector2(half, half), Vector2(half, arm), Vector2(-half, arm), Vector2(-half, half), Vector2(-arm, half), Vector2(-arm, -half), Vector2(-half, -half)]:
		out.append(at + p)
	return out


func _top() -> float:
	return view.foot_at(Vector2.ZERO).y


func _bottom() -> float:
	return view.foot_at(Vector2(0, view.battle_logic().dark.stage_height)).y


## 조각 하나의 위험한 자리. k < 1이면 차오른 만큼만
func _poly(area: Dictionary, i: int, k: float = 1.0) -> PackedVector2Array:
	match String(area.get("shape", "")):
		"line":
			var ends: Array = area.lines[i]
			var a: Vector2 = view.foot_at(ends[0])
			return _band(a, a.lerp(view.foot_at(ends[1]), k), _long(area.width))
		"spots":
			return _round(view.foot_at(area.spots[i]), _long(area.radius) * k)
		"circle":
			return _round(view.foot_at(area.at), _long(area.radius) * k)
		"cross":
			return _cross(view.foot_at(area.at), lerpf(_long(area.width) / 2.0, _long(area.size), k), _long(area.width) / 2.0)
		"sweep":  # 기둥이 처음 내려올 자리
			var x: float = _sweep_x(area, 0.0)
			var half: float = _beam_half(area)
			var low: float = _bottom()
			var high: float = lerpf(low, _top(), k)
			return [Vector2(x - half, high), Vector2(x + half, high), Vector2(x + half, low), Vector2(x - half, low)]
	return []


## 빛기둥의 폭 (반) · 쓸기 시작한 지 k (0 ~ 1)일 때의 가운데 (화면 x)
func _beam_half(area: Dictionary) -> float:
	return _long(float(area.width) + absf(float(area.to) - float(area.from)) / SWEEP_PIECES) / 2.0


func _sweep_x(area: Dictionary, k: float) -> float:
	return view.foot_at(Vector2(lerpf(float(area.from), float(area.to), minf(k + 0.5 / SWEEP_PIECES, 1.0)), 0)).x


# ── 그리기 도구 ───────────────────────────────────────

## 늘 같은 0 ~ 1 (입자마다)
static func _seed(i: int, salt: float) -> float:
	return fposmod(sin(i * 12.9898 + salt * 78.233) * 43758.547, 1.0)


## 도트 칸에 맞춘 네모: 가운데 자리 (화면) · 크기 (배경 도트)
func _dot(ci: CanvasItem, at: Vector2, color: Color, wide: float = 1.0, tall: float = 1.0) -> void:
	var d: float = view.dot()
	ci.draw_rect(Rect2(((at / d) - Vector2(wide, tall) / 2.0).round() * d, Vector2(wide, tall) * d), color)


func _edge(ci: CanvasItem, poly: PackedVector2Array, color: Color, wide: float) -> void:
	if poly.size() < 3:
		return
	var loop: PackedVector2Array = poly.duplicate()
	loop.append(poly[0])
	ci.draw_polyline(loop, color, wide * view.dot())


## 움직이는 빗금: 색을 못 가려도 위험한 자리로 보이게
func _hatch(ci: CanvasItem, poly: PackedVector2Array, color: Color, gap: float, wide: float) -> void:
	var box := Rect2(poly[0], Vector2.ZERO)
	for p in poly:
		box = box.expand(p)
	var d: float = view.dot()
	var step: float = gap * d
	var x: float = box.position.x - box.size.y + fposmod(_clock * 14.0 * d - box.position.x, step)
	while x < box.end.x:
		for part: PackedVector2Array in Geometry2D.intersect_polyline_with_polygon(PackedVector2Array([Vector2(x, box.end.y), Vector2(x + box.size.y, box.position.y)]), poly):
			if part.size() > 1:
				ci.draw_polyline(part, color, wide * d)
		x += step


func _sheet(ci: CanvasItem, id: String, at: Vector2, t: float, big: float = 1.0, turn: float = 0.0, alpha: float = 1.0) -> void:
	var tex: Texture2D = DarkHud.tex("fx/" + id)
	if tex == null or t < 0.0 or t >= DarkSkillFx.seconds(id):
		return
	var sheet: Array = DarkFxSheets.SHEETS[id]
	var cell := Vector2(sheet[0], sheet[1])
	var frame: int = 0
	var left: float = t
	for one: float in sheet[4]:
		left -= one
		if left < 0.0:
			break
		frame += 1
	var k: float = view.dot() * DarkStageView.HERO_DOT * big
	ci.draw_set_transform(at.round(), turn, Vector2(k, k))
	ci.draw_texture_rect_region(tex, Rect2(-Vector2(sheet[2], sheet[3]), cell), Rect2(Vector2(frame * cell.x, 0), cell), Color(1, 1, 1, alpha))
	ci.draw_set_transform(Vector2.ZERO)


## 인물의 흰 실루엣을 한 색으로 (잔상 · 재 늑대)
func _shade(ci: CanvasItem, who: DarkActor, foot: Vector2, face: int, color: Color, big: float = 1.0) -> void:
	var k: float = view.dot() * DarkStageView.HERO_DOT * big
	ci.draw_set_transform(foot.round(), 0.0, Vector2(k * face, k))
	ci.draw_texture_rect_region(who.tex, Rect2(-who.foot, who.cell), who.source(true), color)
	ci.draw_set_transform(Vector2.ZERO)


## 사방으로 튀는 점
func _spray(ci: CanvasItem, at: Vector2, t: float, count: int, speed: float, fall: float, colors: Array[Color], salt: float, wide: float = 2.0, life: float = 0.6) -> void:
	var d: float = view.dot()
	for i in count:
		var mine: float = life * (0.6 + 0.4 * _seed(i, salt))
		if t >= mine:
			continue
		var way: Vector2 = Vector2.from_angle(_seed(i, salt + 1.0) * TAU) * Vector2(1.0, 0.6) * speed * (0.35 + 0.65 * _seed(i, salt + 2.0))
		var p: Vector2 = at + (way * t * (1.0 - 0.4 * t / mine) + Vector2(0, -fall * 0.35 * t + fall * t * t)) * d
		_dot(ci, p, Color(colors[i % colors.size()], 1.0 - t / mine), maxf(wide * (1.0 - 0.5 * t / mine), 1.0), maxf(wide * (1.0 - 0.5 * t / mine), 1.0))


func _ring(ci: CanvasItem, at: Vector2, r: float, color: Color, wide: float) -> void:
	if r > 0.0 and color.a > 0.0:
		ci.draw_arc(at, r, 0.0, TAU, 48, color, wide * view.dot())


# ── 바닥: 예고와 바닥에 남는 자국 ─────────────────────

func _draw_ground() -> void:
	if _moon > 0.0:
		_draw_moon()
	for one in _bursts:
		_burst_ground(one)
	for unit: DarkUnit in _casts:
		var cast: Dictionary = _casts[unit]
		var art: String = cast.art
		var shape: String = String((cast.area as Dictionary).get("shape", ""))
		if shape == "target":
			continue
		if shape == "sweep":
			_draw_path(cast)
		for i in range(int(cast.fired), _pieces(cast.area)):
			_draw_zone(cast, i, art in SMALL)
		if not art in SMALL and shape != "sweep":
			_draw_caught(cast)


## 그 자리에 선 우리 편의 발밑: 끊어진 붉은 고리 (공통 큰 기술과 같음)
func _draw_caught(cast: Dictionary) -> void:
	var logic: DarkBattleLogic = view.battle_logic()
	var feet: Array[Vector2] = []
	var spots: Array[Vector2] = []
	for unit in logic.stage_units:
		if unit.is_ally() and unit.on_stage():
			spots.append(unit.pos)
			feet.append(view.unit_foot(unit))
	if logic.lord_reachable():
		spots.append(logic.lord_place())
		feet.append(view.foot_at(view.lord_at()))
	var area: Dictionary = (cast.area as Dictionary).duplicate()
	for n in spots.size():
		for i in range(int(cast.fired), _pieces(area)):
			area["index"] = i
			if FoeArts.inside(area, spots[n]):
				_ground.draw_set_transform(feet[n], 0.0, Vector2(1.0, 0.45))
				for part in 4:
					var from: float = part * PI / 2.0 + _clock * 1.5
					_ground.draw_arc(Vector2.ZERO, 20.0 * view.dot(), from, from + 1.0, 8, HOT, 2.5 * view.dot())
				_ground.draw_set_transform(Vector2.ZERO)
				break


func _draw_zone(cast: Dictionary, i: int, small: bool) -> void:
	var due: float = float(cast.total) + _step(cast.area) * i
	var k: float = clampf(float(cast.t) / due, 0.0, 1.0)
	var left: float = due - float(cast.t)
	var full: PackedVector2Array = _poly(cast.area, i)
	if full.size() < 3:
		return
	var come: float = clampf(float(cast.t) / 0.15, 0.0, 1.0)
	if small:  # 가는 조준선: 점선 위로 실선이 차오름
		var ends: Array = cast.area.lines[i]
		var a: Vector2 = view.foot_at(ends[0])
		var b: Vector2 = view.foot_at(ends[1])
		_edge(_ground, full, Color(DANGER, 0.3 * come), 0.5)
		_ground.draw_dashed_line(a, b, Color(DANGER, 0.55 * come), view.dot(), 5.0 * view.dot())
		_ground.draw_line(a, a.lerp(b, k), Color(HOT, 0.85), view.dot())
		return
	_ground.draw_colored_polygon(full, Color(0.35, 0.02, 0.07, 0.38 * come))
	_hatch(_ground, full, Color(DANGER, 0.34 * come), 11.0, 2.0)
	if k > 0.02:
		var part: PackedVector2Array = _poly(cast.area, i, k)
		_ground.draw_colored_polygon(part, Color(DANGER, 0.34 + 0.14 * k))
		_edge(_ground, part, Color(1.0, 0.72, 0.5, 0.8), 1.0)
	_edge(_ground, full, Color(DarkHud.DARK, 0.8 * come), 4.0)
	var line: Color = DANGER
	if left < LAST_CALL:  # 곧 터짐: 테두리가 흰빛으로 깜빡
		line = HOT if sin(left * 42.0) > 0.0 else DANGER
	_edge(_ground, full, Color(line, come), 2.0)


## 쓸고 지나갈 길: 옅은 빗금과 가는 쪽으로 흐르는 꺾쇠
func _draw_path(cast: Dictionary) -> void:
	var area: Dictionary = cast.area
	var d: float = view.dot()
	var a: float = view.foot_at(Vector2(float(area.from), 0)).x
	var b: float = view.foot_at(Vector2(float(area.to), 0)).x
	var high: float = _top()
	var low: float = _bottom()
	var way: float = signf(b - a)
	var come: float = clampf(float(cast.t) / 0.3, 0.0, 1.0)
	_hatch(_ground, [Vector2(a, high), Vector2(b, high), Vector2(b, low), Vector2(a, low)], Color(DANGER, 0.13 * come), 22.0, 2.0)
	var far: float = absf(b - a)
	for i in 7:
		var go: float = fposmod(_clock * 0.28 + i / 7.0, 1.0)
		var x: float = a + way * far * go
		var tone := Color(1.0, 0.8, 0.45, 0.55 * come * sin(go * PI))
		for row: float in [0.3, 0.7]:
			var y: float = lerpf(high, low, row)
			_ground.draw_polyline([Vector2(x - way * 6.0 * d, y - 8.0 * d), Vector2(x, y), Vector2(x - way * 6.0 * d, y + 8.0 * d)], tone, 2.0 * d)


func _draw_mend(unit: DarkUnit, cast: Dictionary) -> void:
	var to: DarkUnit = (cast.area as Dictionary).get("unit") as DarkUnit
	if to == null:
		return
	var k: float = clampf(float(cast.t) / float(cast.total), 0.0, 1.0)
	var d: float = view.dot()
	var a: Vector2 = view.chest(unit)
	var b: Vector2 = view.chest(to)
	if to != unit:
		draw_dashed_line(a, b, Color(MEND, 0.5), d, 4.0 * d)
		_dot(self, a.lerp(b, k), Color(0.9, 1.0, 0.9), 3, 3)
	draw_set_transform(view.unit_foot(to), 0.0, Vector2(1.0, 0.45))
	draw_arc(Vector2.ZERO, 15.0 * d, -PI / 2.0, -PI / 2.0 + TAU * k, 32, Color(MEND, 0.9), 1.5 * d)
	draw_set_transform(Vector2.ZERO)


func _burst_ground(one: Dictionary) -> void:
	var t: float = one.t
	var k: float = t / float(one.last)
	var area: Dictionary = one.area
	var d: float = view.dot()
	match String(one.art):
		"quake":
			var at: Vector2 = view.foot_at(area.at)
			_cracks(at, _long(area.radius), clampf(t / 0.16, 0.0, 1.0), 1.0 - smoothstep(0.6, 1.0, k))
		"silver_cross":
			var poly: PackedVector2Array = _poly(area, 0)
			_ground.draw_colored_polygon(poly, Color(SILVER, 0.75 * pow(1.0 - k, 2.0)))
			_edge(_ground, poly, Color(1, 1, 1, 1.0 - k), 2.0)
		"fire_rain":
			var at: Vector2 = view.foot_at(area.spots[int(one.index)])
			_ground.draw_circle(at, _long(area.radius) * 1.15, Color(1.0, 0.55, 0.2, 0.4 * (1.0 - k)))
			_ground.draw_circle(at, _long(area.radius) * 0.6, Color(1.0, 0.85, 0.5, 0.4 * (1.0 - k)))
		"gold_burst":
			var at: Vector2 = view.foot_at(area.at)
			_ground.draw_circle(at, _long(area.radius) * clampf(t / 0.12, 0.0, 1.0), Color(1.0, 0.78, 0.3, 0.45 * pow(1.0 - k, 2.0)))
		"moon_howl", "pounce":
			_ground.draw_colored_polygon(_poly(area, int(one.index)), Color(ASH if one.art == "moon_howl" else HOT, 0.3 * pow(1.0 - k, 2.0)))
		"lamp_sweep":
			var x: float = _beam_x(one)
			var a: float = view.foot_at(Vector2(float(area.from), 0)).x
			var fade: float = 1.0 - smoothstep(float(area.seconds), float(one.last), t)
			for i in 10:  # 지나간 바닥이 달아오른 채 식음
				var far: float = (i + 1) * 9.0 * d
				var from: float = x - signf(x - a) * far
				if absf(x - a) < far:
					break
				_ground.draw_rect(Rect2(from - 4.5 * d, _top(), 9.0 * d, _bottom() - _top()), Color(1.0, 0.75, 0.3, 0.2 * (1.0 - i / 10.0) * fade))
		"aimed_shot", "mend":
			pass
		_:
			for i in _pieces(area):
				var poly: PackedVector2Array = _poly(area, i)
				if poly.size() > 2 and (i == int(one.index) or _pieces(area) == 1):
					_ground.draw_colored_polygon(poly, Color(HOT, 0.5 * (1.0 - k)))


## 꺾이며 퍼지는 금: 검은 틈과 속에서 비치는 불빛
func _cracks(at: Vector2, r: float, grow: float, alpha: float) -> void:
	var d: float = view.dot()
	for ray in 11:
		var turn: float = ray * TAU / 11.0 + (_seed(ray, 3.0) - 0.5) * 0.4
		var path := PackedVector2Array([at])
		var far: float = r * (0.75 + 0.25 * _seed(ray, 4.0)) * grow
		for i in 6:
			var side: float = (_seed(ray * 7 + i, 5.0) - 0.5) * 0.5
			path.append(at + Vector2.from_angle(turn + side) * far * (i + 1) / 6.0)
		for i in range(1, path.size()):
			var wide: float = 5.0 * (1.0 - (i - 1) / 6.0) + 1.0
			_ground.draw_line(path[i - 1], path[i], Color(0.03, 0.01, 0.04, 0.95 * alpha), wide * d)
			_ground.draw_line(path[i - 1], path[i], Color(1.0, 0.5, 0.2, 0.75 * alpha), wide * 0.35 * d)
		if grow >= 1.0:  # 곁가지
			for i: int in [2, 4]:
				var out: Vector2 = path[i] + Vector2.from_angle(turn + (0.8 if ray % 2 else -0.8)) * r * 0.16
				_ground.draw_line(path[i], out, Color(0.03, 0.01, 0.04, 0.9 * alpha), 1.5 * d)


# ── 앞: 터짐 · 이름 · 끊김 ───────────────────────────

func _draw() -> void:
	for unit: DarkUnit in _casts:
		_edge_over(_casts[unit])
		_cast_front(unit, _casts[unit])
	for one in _bursts:
		_burst_front(one)
	for one in _breaks:
		_draw_break(one)
	if _flash > 0.0 and GameSettings.now.fx_shake:
		draw_rect(Rect2(Vector2.ZERO, size), Color(_flash_color, 0.22 * _flash * _flash))
	for unit: DarkUnit in _casts:
		if int(_casts[unit].fired) == 0:
			_draw_name(unit, _casts[unit])


## 몰려 선 몸에 자리가 묻히지 않게 테두리만 몸 위에 한 번 더
func _edge_over(cast: Dictionary) -> void:
	if cast.art in SMALL:
		return
	for i in range(int(cast.fired), _pieces(cast.area)):
		var left: float = float(cast.total) + _step(cast.area) * i - float(cast.t)
		var poly: PackedVector2Array = _poly(cast.area, i)
		_edge(self, poly, Color(DarkHud.DARK, 0.55), 3.0)
		_edge(self, poly, Color(HOT if left < LAST_CALL and sin(left * 42.0) > 0.0 else DANGER, 0.55 if cast.art == "fire_rain" else 0.85), 1.5)


## 이름이 차지한 네모 (화면): 적 머리 위, 위쪽 안내 줄들보다는 아래
func word_box(unit: DarkUnit) -> Rect2:
	var small: bool = _casts[unit].art in SMALL
	var kind: String = "s" if small else "m"
	var box := Vector2(DarkHud.text_width(String(FoeArts.info(_casts[unit].art).name), kind) * DarkHud.U + 12.0, DarkHud.font_size(kind) + (6.0 if small else 15.0))
	var at: Vector2 = view.unit_top(unit) - Vector2(box.x / 2.0, box.y + 5.0 * view.dot())
	return Rect2(Vector2(clampf(at.x, 4.0, maxf(size.x - box.x - 4.0, 4.0)), maxf(at.y, view.scene.lines_end + 2.0)).round(), box)


## 이름과 줄어드는 막대
func _draw_name(unit: DarkUnit, cast: Dictionary) -> void:
	var small: bool = cast.art in SMALL
	var box: Rect2 = word_box(unit)
	draw_rect(box, Color(DarkHud.DARK, 0.75))
	var tint: Color = MEND if cast.art == "mend" else (Color("ffb0a8") if small else HOT)
	DarkHud.text_px(self, Vector2(box.get_center().x, box.position.y + 1.0), String(FoeArts.info(cast.art).name), tint, "s" if small else "m", 0)
	if small:
		return
	var k: float = clampf(1.0 - float(cast.t) / float(cast.total), 0.0, 1.0)
	draw_rect(Rect2(box.position.x, box.end.y - 6.0, box.size.x, 6.0), DarkHud.DARK)
	draw_rect(Rect2(box.position.x + 1.0, box.end.y - 5.0, roundf((box.size.x - 2.0) * k), 4.0), DANGER if k > 0.25 else HOT)


## 예고하는 동안 앞에 보이는 것: 떨어지는 불화살 · 날아오는 자루 · 들어 올린 등 · 몸을 낮춘 먼지
func _cast_front(unit: DarkUnit, cast: Dictionary) -> void:
	var t: float = cast.t
	var total: float = cast.total
	var k: float = clampf(t / total, 0.0, 1.0)
	var d: float = view.dot()
	var area: Dictionary = cast.area
	var foot: Vector2 = view.unit_foot(unit)
	match String(cast.art):
		"mend":
			_draw_mend(unit, cast)
		"fire_rain":
			for i in range(int(cast.fired), _pieces(area)):
				var left: float = total + _step(area) * i - t
				if left < ARROW_FALL:
					var to: Vector2 = view.foot_at(area.spots[i])
					for j in 3:
						_fire_arrow(to + Vector2((j - 1) * 9.0, (j % 2) * 6.0) * d, left / ARROW_FALL + j * 0.08)
		"gold_burst":
			var left: float = total - t
			if left < SACK_FLY:
				var go: float = clampf(1.0 - left / SACK_FLY, 0.0, 1.0)
				var at: Vector2 = view.chest(unit).lerp(view.foot_at(area.at), go) - Vector2(0, sin(go * PI) * 60.0 * d)
				for j in 4:
					_coin(at - Vector2((j + 1) * 5.0 * signf(view.foot_at(area.at).x - foot.x), -j * 3.0) * d, _clock * 3.0 + j, 0.7 - j * 0.15)
				_dot(self, at, Color("3a2212"), 13, 13)
				_dot(self, at, Color("9a6430"), 11, 11)
				_dot(self, at + Vector2(-2, -2) * d, Color("c68a48"), 5, 5)
				_dot(self, at - Vector2(0, 7.0 * d), COIN, 7, 3)
		"lamp_sweep":
			var lamp: Vector2 = view.unit_top(unit) + Vector2(0, 6.0 * d)
			for i in 10:
				var turn: float = i * TAU / 10.0 + _clock * 0.5
				var far: float = (18.0 + 46.0 * k + 6.0 * sin(_clock * 6.0 + i)) * d
				draw_colored_polygon([lamp, lamp + Vector2.from_angle(turn - 0.07) * far, lamp + Vector2.from_angle(turn + 0.07) * far], Color(1.0, 0.85, 0.45, 0.16 + 0.22 * k))
			for r: float in [14.0, 9.0, 5.0]:
				draw_circle(lamp, r * (0.4 + 0.6 * k) * d, Color(1.0, 0.9, 0.6, 0.35))
		"silver_cross":
			_star(view.foot_at(area.at) - Vector2(0, 46.0 * (1.0 - 0.2 * k) * d), 6.0 + 14.0 * k, 0.5 + 0.5 * k)
		"quake":
			for i in 14:  # 바닥의 돌이 들썩임
				var p: Vector2 = view.foot_at(area.at) + Vector2.from_angle(_seed(i, 8.0) * TAU) * _long(area.radius) * sqrt(_seed(i, 9.0))
				_dot(self, p - Vector2(0, absf(sin(_clock * 16.0 + i * 2.0)) * 7.0 * k * d), DIRT.lightened(0.2 * _seed(i, 6.0)), 3, 2)
		"pounce":
			for i in 8:
				var life: float = fposmod(_clock * 1.8 + _seed(i, 11.0), 1.0)
				_dot(self, foot + Vector2((_seed(i, 12.0) - 0.5) * 50.0, -life * 9.0) * d, Color(0.7, 0.66, 0.7, 0.6 * (1.0 - life) * k), 3, 2)


func _fire_arrow(to: Vector2, up: float) -> void:
	var d: float = view.dot()
	var slant := Vector2(0.32, -1.0).normalized()
	var at: Vector2 = to + slant * up * 240.0 * d
	for i in 9:
		_dot(self, at + slant * i * 5.0 * d, Color(Color("ffe08a").lerp(FIRE, i / 9.0), 0.95 - i * 0.1), maxf(4.0 - i * 0.4, 1.0), 5)
	_dot(self, at, Color.WHITE, 2, 4)


func _coin(at: Vector2, turn: float, alpha: float = 1.0) -> void:
	var wide: float = 1.0 + roundf(4.0 * absf(sin(turn * 5.0)))
	_dot(self, at, Color(0.45, 0.24, 0.05, alpha), wide + 2.0, 7)
	_dot(self, at, Color(COIN, alpha), wide, 5)
	if wide > 3.0:
		_dot(self, at - Vector2(view.dot(), view.dot()), Color(1.0, 0.97, 0.8, alpha), 1, 2)


func _star(at: Vector2, r: float, alpha: float) -> void:
	for row: Array in [[1.0, 1.0], [3.0, 0.45]]:
		_dot(self, at, Color(SILVER, alpha), row[0], r * 2.0 * float(row[1]))
		_dot(self, at, Color(SILVER, alpha), r * 2.0 * float(row[1]), row[0])
	_dot(self, at, Color(1, 1, 1, alpha), 3, 3)


## 재의 달: 구름이 걷히듯 드러나는 달과 흩날리는 재
func _draw_moon() -> void:
	var d: float = view.dot()
	_ground.draw_rect(Rect2(Vector2.ZERO, size), Color(0.03, 0.04, 0.12, 0.42 * _moon))
	var at: Vector2 = view.art_at(MOON_AT)
	for r: float in [46.0, 38.0, 31.0]:
		_ground.draw_circle(at, r * d, Color(MOON, 0.07 * _moon))
	for y in range(-24, 25):  # 도트 줄로 찍은 달
		var half: float = roundf(sqrt(25.0 * 25.0 - y * y))
		_dot(_ground, at + Vector2(0, y * d), Color(Color("b4bedc").lerp(MOON, 0.5 - y / 50.0), _moon), half * 2.0, 1)
	for spot: Array in [[-9, -7, 9, 6], [6, 4, 12, 8], [-5, 11, 7, 4], [10, -11, 5, 4], [-15, 5, 5, 5]]:
		_dot(_ground, at + Vector2(spot[0], spot[1]) * d, Color(0.55, 0.6, 0.76, 0.6 * _moon), spot[2], spot[3])
		_dot(_ground, at + Vector2(float(spot[0]) + 1.0, float(spot[1]) + 1.0) * d, Color(0.62, 0.67, 0.84, 0.6 * _moon), float(spot[2]) - 2.0, float(spot[3]) - 2.0)
	var open: float = 1.0 - _moon
	for i in 9:  # 걷히는 구름
		var side: float = 1.0 if i % 2 else -1.0
		_dot(_ground, at + Vector2(side * (4.0 + _moon * 46.0 + _seed(i, 14.0) * 12.0), (i - 4) * 6.0) * d, Color(0.13, 0.13, 0.24, 0.35 + 0.6 * open * _moon) * Color(1, 1, 1, _moon), 34.0 + _seed(i, 15.0) * 22.0, 5)
	for i in 46:
		var p := Vector2(fposmod(_seed(i, 16.0) * 620.0 - _clock * (60.0 + 80.0 * _seed(i, 17.0)), 620.0) - 20.0, fposmod(_seed(i, 18.0) * 340.0 + _clock * 24.0, 340.0))
		_dot(_ground, view.art_at(p), Color(ASH, 0.55 * _moon * (0.4 + 0.6 * _seed(i, 19.0))), 2, 1)


## 빛기둥이 지금 있는 자리 (화면 x)
func _beam_x(one: Dictionary) -> float:
	return _sweep_x(one.area, float(one.t) / maxf(float(one.area.seconds), 0.1))


func _burst_front(one: Dictionary) -> void:
	var t: float = one.t
	var k: float = t / float(one.last)
	var area: Dictionary = one.area
	var d: float = view.dot()
	match String(one.art):
		"moon_howl":
			_ash_wolf(one, t)
		"pounce":
			_pounce(one, t)
		"fire_rain":
			var at: Vector2 = view.foot_at(area.spots[int(one.index)])
			var salt: float = 20.0 + int(one.index)
			var flame: Texture2D = DarkHud.tex("ui/flame")  # 24 × 30 세 장 (모닥불과 같은 불)
			for j in 5 if flame != null else 0:
				var big: float = [0.7, 1.05, 1.6, 1.15, 0.7][j] * sin(clampf((t - j % 2 * 0.05) / 0.65, 0.0, 1.0) * PI)
				if big > 0.1:
					draw_set_transform(at + Vector2((j - 2) * 8.0, absf(j - 2) * 3.0) * d, 0.0, Vector2(d, d * 1.2) * big)
					draw_texture_rect_region(flame, Rect2(-12, -28, 24, 30), Rect2((int(t * 12.0) + j) % 3 * 24, 0, 24, 30))
					draw_set_transform(Vector2.ZERO)
			_spray(self, at, t, 22, 110.0, 130.0, [Color("ffe08a"), FIRE, Color("ff4a1e")], salt, 3.0, 0.85)
			_ring(self, at, _long(area.radius) * (0.5 + 0.9 * clampf(t / 0.25, 0.0, 1.0)), Color(1.0, 0.8, 0.4, 1.0 - clampf(t / 0.3, 0.0, 1.0)), 2.0)
		"gold_burst":
			_gold(one, t, k)
		"lamp_sweep":
			_beam(one, t)
		"silver_cross":
			_silver(one, t, k)
		"quake":
			_quake(one, t, k)
		"aimed_shot":
			var ends: Array = area.lines[int(one.index)]
			var lift := Vector2(0, -14.0 * d)
			var a: Vector2 = view.foot_at(ends[0]) + lift
			var b: Vector2 = view.foot_at(ends[1]) + lift
			var head: float = clampf(t / 0.12, 0.0, 1.0)
			draw_line(a.lerp(b, maxf(head - 0.35, 0.0)), a.lerp(b, head), Color(1.0, 0.95, 0.85, 1.0 - k), 1.5 * d)
			if head >= 1.0:
				_spray(self, b, t - 0.12, 6, 60.0, 60.0, [HOT, DANGER], 31.0, 2.0, 0.18)
		"mend":
			var to: DarkUnit = area.get("unit") as DarkUnit
			if to != null:
				for i in 9:
					var rise: float = clampf(t * 1.5 - _seed(i, 33.0) * 0.3, 0.0, 1.0)
					_dot(self, view.unit_foot(to) + Vector2((_seed(i, 34.0) - 0.5) * 30.0, -6.0 - rise * 34.0) * d, Color(MEND if i % 3 else HOT, sin(rise * PI)), 1 if i % 2 else 3, 3 if i % 2 else 1)
		_:
			var poly: PackedVector2Array = _poly(area, int(one.index) if _pieces(area) > 1 else 0)
			if poly.size() > 2:
				_edge(self, poly, Color(HOT, 1.0 - k), 3.0)
				_spray(self, poly[0].lerp(poly[floori(poly.size() / 2.0)], 0.5), t, 20, 130.0, 120.0, [HOT, DANGER], 35.0, 3.0)


## 재로 된 늑대 하나가 줄을 따라 가로지름: 재 꼬리 · 눈빛
func _ash_wolf(one: Dictionary, t: float) -> void:
	if _wolf == null:
		_wolf = DarkFoeActor.by_id("wolf")
		if _wolf != null:
			_wolf.play("walk")
	var ends: Array = one.area.lines[int(one.index)]
	var a: Vector2 = view.foot_at(ends[0])
	var b: Vector2 = view.foot_at(ends[1])
	var d: float = view.dot()
	var run: float = clampf(t / 0.5, 0.0, 1.0)
	var way: Vector2 = (b - a).normalized()
	var at: Vector2 = a.lerp(b + way * 40.0 * d, run)
	var face: int = 1 if b.x >= a.x else -1
	for i in 54:  # 지나간 자리에 남아 떠오르는 재
		var spot: float = _seed(i, 41.0 + int(one.index))
		var age: float = t - spot * 0.5
		if age > 0.0 and age < 0.4:
			var side: float = (_seed(i, 42.0) - 0.5) * _long(one.area.width) * 0.8
			_dot(self, a.lerp(b, spot) + way.orthogonal() * side + Vector2(0, -12.0 - age * 40.0) * d, Color(ASH if i % 3 else Color("7d86a4"), 1.0 - age / 0.4), 4 if i % 2 else 2, 2)
	if _wolf == null or run >= 1.0:
		return
	_wolf.t = t * 3.0
	for j in range(4, -1, -1):
		var back: Vector2 = at - way * j * 13.0 * d
		if (back - a).dot(way) >= 0.0:
			_shade(self, _wolf, back, face, Color(Color("444b66").lerp(Color("a9b4d2"), 1.0 - j / 4.0), 0.9 - j * 0.17), 1.7)
	var k: float = d * DarkStageView.HERO_DOT * 1.7  # 맨 앞 하나는 털결이 비치게
	draw_set_transform(at.round(), 0.0, Vector2(k * face, k))
	draw_texture_rect_region(_wolf.tex, Rect2(-_wolf.foot, _wolf.cell), _wolf.source(false), Color(0.9, 0.95, 1.2, 0.62))
	draw_set_transform(Vector2.ZERO)
	var eye: Vector2 = at + Vector2(face * 21.0, -24.0) * d
	_dot(self, eye, DANGER, 3, 2)
	_dot(self, eye - Vector2(face * 7.0 * d, 0), Color(DANGER, 0.6), 9, 1)


func _pounce(one: Dictionary, t: float) -> void:
	var ends: Array = one.area.lines[int(one.index)]
	var a: Vector2 = view.foot_at(ends[0])
	var b: Vector2 = view.foot_at(ends[1])
	var d: float = view.dot()
	var run: float = clampf(t / 0.16, 0.0, 1.0)
	var face: int = 1 if b.x >= a.x else -1
	var who: DarkActor = one.who
	if who != null:
		for j in 7:
			var at: float = j / 6.0
			if at <= run:
				var age: float = t - at * 0.16
				_shade(self, who, a.lerp(b, at) - Vector2(0, sin(at * PI) * 16.0 * d), face, Color(DANGER.lerp(HOT, at), 0.75 * clampf(1.0 - age / 0.35, 0.0, 1.0)), who.size)
	for i in 7:  # 바람을 가르는 줄
		var off: Vector2 = (b - a).normalized().orthogonal() * (i - 3) * 5.0 * d - Vector2(0, 14.0 * d)
		draw_line(a.lerp(b, maxf(run - 0.5, 0.0)) + off, a.lerp(b, run) + off, Color(1.0, 0.9, 0.85, 0.6 * clampf(1.0 - t / 0.3, 0.0, 1.0)), d)
	_sheet(self, "claw_3", b - Vector2(0, 14.0 * d), t - 0.12, 1.2)
	_sheet(self, "land", b, t - 0.12, 1.4)


## 금화가 사방으로 튀어 올라 바닥에서 한 번 더 튐
func _gold(one: Dictionary, t: float, k: float) -> void:
	var at: Vector2 = view.foot_at(one.area.at)
	var r: float = _long(one.area.radius)
	var d: float = view.dot()
	_ring(self, at, r * clampf(t / 0.18, 0.0, 1.1), Color(1.0, 0.9, 0.55, 1.0 - clampf(t / 0.35, 0.0, 1.0)), 4.0)
	if t < 0.22:
		for i in 14:
			var way := Vector2.from_angle(i * TAU / 14.0 + 0.1)
			var far: float = r * (0.7 + 0.5 * _seed(i, 51.0)) * (0.4 + t * 3.0)
			draw_colored_polygon([at + way.orthogonal() * 5.0 * d, at + way * far, at - way.orthogonal() * 5.0 * d], Color(1.0, 0.92, 0.6, 0.85 * (1.0 - t / 0.22)))
	for i in 52:
		var way: Vector2 = Vector2.from_angle(_seed(i, 52.0) * TAU) * r * (0.3 + 0.95 * _seed(i, 53.0))
		var fly: float = 0.45 + 0.25 * _seed(i, 54.0)
		var high: float = (16.0 + 50.0 * _seed(i, 55.0)) * d
		var go: float = t / fly
		var hop: float = sin(clampf(go, 0.0, 1.0) * PI) * high
		if go > 1.0:
			hop = sin(clampf((go - 1.0) / 0.5, 0.0, 1.0) * PI) * high * 0.22
		_coin(at + way * (1.0 - pow(1.0 - minf(go / 1.5, 1.0), 2.5)) - Vector2(0, hop), t * 2.0 + i if go < 1.5 else 0.3, clampf((1.0 - k) * 4.0, 0.0, 1.0))
	for i in 7:
		var blink: float = fposmod(t * 2.4 + _seed(i, 56.0), 1.0)
		_star(at + Vector2.from_angle(_seed(i, 57.0) * TAU) * r * _seed(i, 58.0) - Vector2(0, 20.0 * d), 7.0 * sin(blink * PI), (1.0 - k) * 0.9)


## 하늘에서 바닥까지 금빛 기둥: 앞이 밝고 뒤로 먼지가 남음
func _beam(one: Dictionary, t: float) -> void:
	var area: Dictionary = one.area
	var d: float = view.dot()
	var x: float = _beam_x(one)
	var half: float = _beam_half(area)
	var seconds: float = area.seconds
	var open: float = smoothstep(0.0, 0.12, t) * (1.0 - smoothstep(seconds, float(one.last), t))
	var low: float = _bottom()
	for layer: Array in [[1.0, 0.22], [0.72, 0.24], [0.42, 0.34], [0.16, 0.7]]:
		var w: float = half * float(layer[0]) * open * (1.0 + 0.05 * sin(_clock * 26.0 + float(layer[0]) * 9.0))
		draw_colored_polygon([Vector2(x - w * 0.7, 0), Vector2(x + w * 0.7, 0), Vector2(x + w, low), Vector2(x - w, low)], Color(Color("ffb83c").lerp(Color("fff8dc"), 1.0 - float(layer[0])), float(layer[1]) * open))
	for side: float in [-1.0, 1.0]:  # 또렷한 가장자리 = 맞는 폭
		draw_line(Vector2(x + side * half * 0.7 * open, 0), Vector2(x + side * half * open, low), Color(1.0, 0.93, 0.65, 0.9 * open), 1.5 * d)
	draw_set_transform(Vector2(x, low), 0.0, Vector2(1.0, 0.3))
	draw_circle(Vector2.ZERO, half * 1.5 * open, Color(1.0, 0.86, 0.45, 0.4 * open))
	draw_set_transform(Vector2.ZERO)
	var way: float = signf(float(area.to) - float(area.from))
	for i in 60:
		var life: float = fposmod(t * 1.3 + _seed(i, 61.0), 1.0)
		var p := Vector2(x - way * (life * 90.0 - 14.0) * d + (_seed(i, 62.0) - 0.5) * half, lerpf(low, _top(), _seed(i, 63.0)) - life * 26.0 * d)
		_dot(self, p, Color(Color("fff3c0") if i % 3 else COIN, (1.0 - life) * open), 1 if i % 2 else 3, 3 if i % 2 else 1)


## 십자에서 솟는 은빛 날
func _silver(one: Dictionary, t: float, k: float) -> void:
	var at: Vector2 = view.foot_at(one.area.at)
	var arm: float = _long(one.area.size)
	var d: float = view.dot()
	for i in 29:
		var along: float = (i % 15 - 7) / 7.0 if i < 15 else ((i - 15) % 14 - 6.5) / 6.5
		var wait: float = absf(along) * 0.16
		var life: float = clampf((t - wait) / 0.55, 0.0, 1.0)
		if life <= 0.0 or life >= 1.0:
			continue
		var p: Vector2 = at + (Vector2(along, 0) if i < 15 else Vector2(0, along)) * arm
		var tall: float = (64.0 - 26.0 * absf(along)) * sin(pow(life, 0.5) * PI) * d
		var w: float = 4.0 * d * (1.0 - life * 0.6)
		draw_colored_polygon([p + Vector2(-w, 0), p + Vector2(0, -tall - 2.0 * d), p + Vector2(w, 0), p + Vector2(0, 3.0 * d)], Color(SILVER, 0.55))
		draw_colored_polygon([p + Vector2(-w * 0.4, 0), p + Vector2(0, -tall), p + Vector2(w * 0.4, 0), p + Vector2(0, 2.0 * d)], Color(1, 1, 1, 0.95))
	if t < 0.45:  # 하늘로 선 큰 십자
		var show: float = 1.0 - t / 0.45
		_dot(self, at - Vector2(0, 70.0 * d), Color(SILVER, 0.55 * show), 12.0 * show, 190)
		_dot(self, at - Vector2(0, 70.0 * d), Color(1, 1, 1, show), 4.0 * show, 200)
		_dot(self, at - Vector2(0, 104.0 * d), Color(1, 1, 1, show), 96, 4.0 * show)
	_spray(self, at, t, 34, 170.0, 40.0, [SILVER, Color.WHITE, Color("9fc4ea")], 71.0, 3.0, 0.9)
	for i in 6:
		_star(at + Vector2((_seed(i, 72.0) - 0.5) * 2.0 * arm, -(_seed(i, 73.0) * 70.0 + t * 30.0) * d), 8.0 * sin(fposmod(t * 2.0 + _seed(i, 74.0), 1.0) * PI), 1.0 - k)


## 땅울림: 둘레로 솟는 흙기둥 · 튀는 돌 · 퍼지는 고리
func _quake(one: Dictionary, t: float, k: float) -> void:
	var at: Vector2 = view.foot_at(one.area.at)
	var r: float = _long(one.area.radius)
	var d: float = view.dot()
	for ring in 2:
		var go: float = clampf((t - ring * 0.1) / 0.35, 0.0, 1.0)
		_ring(self, at, r * go, Color(1.0, 0.85, 0.65, 0.8 * (1.0 - go)), 4.0 - ring * 1.5)
	for i in 15:
		var far: float = 0.62 + 0.38 * _seed(i, 81.0)
		var age: float = t - far * 0.18
		if age <= 0.0 or age > 0.6:
			continue
		var p: Vector2 = at + Vector2.from_angle(i * TAU / 15.0) * r * far
		var tall: float = (9.0 + 14.0 * _seed(i, 82.0)) * sin(age / 0.6 * PI) * d
		var w: float = (4.0 + 3.0 * _seed(i, 86.0)) * d
		var tip: Vector2 = p + Vector2((p - at).normalized().x * tall * 0.45, -tall)  # 바깥으로 기운 바위 조각
		draw_colored_polygon([p + Vector2(-w - d, d), tip - Vector2(0, 2.0 * d), p + Vector2(w + d, d)], Color("1c141a"))
		draw_colored_polygon([p + Vector2(-w, 0), tip, p + Vector2(w, 0)], DIRT.darkened(0.35))
		draw_colored_polygon([p + Vector2(-w, 0), tip, p + Vector2(-w * 0.2, 0)], DIRT.lightened(0.2))
	_spray(self, at, t, 40, 190.0, 230.0, [DIRT, DIRT.lightened(0.35), Color("4a3a3c")], 83.0, 5.0, 1.0)
	for i in 16:  # 가라앉는 먼지
		var p: Vector2 = at + Vector2.from_angle(_seed(i, 84.0) * TAU) * r * _seed(i, 85.0) - Vector2(0, (6.0 + 20.0 * k) * d)
		_dot(self, p, Color(0.62, 0.53, 0.47, 0.34 * sin(k * PI)), 16.0 + 10.0 * k, 7)


## 끊김: 차오르던 자리가 유리처럼 조각나 떨어짐
func _draw_break(one: Dictionary) -> void:
	var t: float = one.t
	var k: float = t / BREAK_SECONDS
	var d: float = view.dot()
	var small: bool = one.small
	var tone: Color = one.color
	var polys: Array = one.polys
	var count: int = (10 if small else 64) / maxi(polys.size(), 1)
	for n in polys.size():
		var poly: PackedVector2Array = polys[n]
		if poly.size() < 3:
			continue
		var box := Rect2(poly[0], Vector2.ZERO)
		for p in poly:
			box = box.expand(p)
		for i in count:
			var p: Vector2 = box.position + box.size * Vector2(_seed(i, 91.0 + n), _seed(i, 92.0 + n))
			if Geometry2D.is_point_in_polygon(p, poly):
				_shard(p, box.get_center(), i, t, k, tone, 5.0 if small else 11.0)
	for i in 6 if small else 20:  # 적의 손에서도 한 번
		_shard(one.at, (one.at as Vector2) - Vector2.from_angle(i * 2.4) * 10.0, i, t * 1.6, k, Color(0.75, 0.94, 1.0), 4.0 if small else 8.0)
	if not small:
		_ring(self, one.at, (8.0 + 70.0 * k) * d, Color(0.75, 0.94, 1.0, 1.0 - k), 3.0 * (1.0 - k) + 0.5)
		_star(one.at, 26.0 * (1.0 - k), 1.0 - k)


func _shard(from: Vector2, center: Vector2, i: int, t: float, k: float, tone: Color, big: float) -> void:
	var d: float = view.dot()
	var way: Vector2 = (from - center).normalized() * (30.0 + 60.0 * _seed(i, 93.0))
	var p: Vector2 = from + (way * t + Vector2(0, -50.0 * t + 190.0 * t * t)) * d
	var turn: float = _seed(i, 94.0) * TAU + t * (6.0 if i % 2 else -6.0)
	var r: float = big * (0.5 + 0.5 * _seed(i, 95.0)) * d * (1.0 - 0.4 * k)
	var shape := PackedVector2Array([p + Vector2.from_angle(turn) * r, p + Vector2.from_angle(turn + 2.0) * r * 0.6, p + Vector2.from_angle(turn + 3.9) * r * 0.8])
	draw_colored_polygon(shape, Color(tone.lerp(Color.WHITE, 0.25 + 0.5 * absf(sin(turn))), 0.9 * (1.0 - k * k)))
	draw_line(shape[0], shape[1], Color(1, 1, 1, 1.0 - k), d * 0.5)
