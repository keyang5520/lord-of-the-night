class_name EndingCutscene
extends CampCutscene
## 1막 엔딩의 움직이는 장면 (단계표 EndingPlay): 배경 한 장 앞에서 CampCutscene의 단계를 재생.
## 더 아는 단계: stage {bg: hall · home · archive} 배경 바꾸기 (배우 · 바닥 것도 치움) · stage_light {on} 방이 어두워짐 · floor {id: lamp · sword, at, look | 없으면 치움} 바닥에 놓인 것
##   dim {to, sec} 검게 (1) · 밝게 (0) · lamp_close {look: out · red, sec, from} 성문 등을 크게 · smile {sec} 웃으며 손 흔드는 남작 · hung 들보에 붉은 등
##   windows {how: trusted 하나씩 모두 · slip 하나가 켜졌다 꺼짐 · fear 안 켜짐} 마을 창문 · act의 kneel 무릎 꿇음 · dead_lamp 꺼진 성문 등을 듦 · sword 목검을 듦

const VIEW := Vector2(1152, 648)  # 자리를 재는 기본 화면. 창이 다르면 통째로 키움
const DOT: float = 3.0
const BACK := Vector2(576, 324)
## bg → [그림, 그림 도트 하나의 크기, 왼쪽으로 민 도트, 다가가는 빠르기]
const STAGES: Dictionary = {
	"hall": [preload("res://assets/pixel/battle/bg/hall_lit.png"), 3.0, Vector2(108, 0), 0.0],
	"home": [preload("res://assets/pixel/story/gate_home_dark.png"), 2.0, Vector2.ZERO, 0.0],
	"archive": [preload("res://assets/pixel/story/archive.png"), 2.0, Vector2.ZERO, 0.008],
}
const HALL_LIGHT := Color(0.62, 0.55, 0.68)
const HALL_DARK := Color(0.4, 0.4, 0.58)
const LIT_HOME: Texture2D = preload("res://assets/pixel/story/gate_home.png")
## 창문 (배경 도트): 켜지는 차례
const WINDOWS: Array[Rect2] = [Rect2(486, 187, 18, 19), Rect2(14, 195, 16, 17), Rect2(537, 187, 18, 19), Rect2(42, 195, 16, 17), Rect2(306, 191, 32, 21),
	Rect2(512, 149, 16, 14), Rect2(278, 157, 18, 21), Rect2(242, 167, 16, 24), Rect2(316, 157, 18, 21), Rect2(30, 199, 12, 6), Rect2(242, 133, 16, 24), Rect2(297, 120, 18, 20)]
const WINDOW_GAP: float = 0.32
const SLIP_ON: float = 0.5  # 말이 어긋난 판: 이때 켜졌다가
const SLIP_OFF: float = 1.6  # 이때 꺼짐
const HOOK := Vector2(288, 56)  # 등을 거는 들보 (배경 도트)
const SMILE: String = "res://assets/cutscene/baron_wave/%02d.jpg"
const SHADE: String = "res://assets/cutscene/baron_wave/shade/%02d.png"
const SHADES: int = 18
const KNEEL_CUT: float = 8.0  # 무릎 꿇으면 안 보이는 아랫도리 (도트)
const KNEEL_LEGS: float = 3.0  # 접은 다리의 높이
## 꺼진 · 금빛 작은 성문 등은 BaronFx.LAMP와 같은 모양, 색만 바꿈
const DEAD_LAMP: Array[Array] = [[-1, -9, 3, 2, "1b1020"], [-3, -7, 7, 2, "1b1020"], [-2, -7, 5, 1, "6a6480"], [-4, -5, 9, 9, "1b1020"], [-3, -5, 7, 8, "6a6480"], [-2, -4, 5, 6, "2a2438"],
	[-1, -3, 3, 5, "342c48"], [-4, 3, 9, 3, "1b1020"], [-3, 3, 7, 1, "6a6480"], [-1, 4, 3, 1, "ff4a5e"]]

var _stage: Dictionary = {"bg": "", "t": 0.0, "lit": true, "hung": false}
var _floor: Dictionary = {}
var _close: Dictionary = {}
var _smile: Dictionary = {}
var _windows: Dictionary = {}
var _shut: Dictionary = {}  # {from, to, t, sec} → _dark
## 만화 그림은 장면이 끝날 때까지 쥐고 있음
var _smiles: Array[Texture2D] = []
var _shades: Array[Texture2D] = []


func play(p_data: CutsceneData) -> void:
	super(p_data)
	if data.steps.any(func(s: Dictionary) -> bool: return s.do == "smile"):
		for i in 7:
			_smiles.append(load(SMILE % i))
		for i in SHADES:
			_shades.append(load(SHADE % i))


func _process(delta: float) -> void:
	_stage.t += delta
	if not _shut.is_empty():
		_shut.t += delta
		_dark = lerpf(float(_shut.from), float(_shut.to), clampf(_shut.t / _shut.sec, 0.0, 1.0))
		if _shut.t >= _shut.sec:
			_shut = {}
	for timed: Dictionary in [_close, _smile, _windows]:
		if not timed.is_empty():
			timed.t += delta
	if not _close.is_empty() and _close.t >= _close.sec:
		_close = {}
	if not _smile.is_empty() and _smile.t >= _smile.sec:
		_smile = {}
	super(delta)


func _play_step(s: Dictionary) -> void:
	match String(s.do):
		"stage":
			_stage = {"bg": String(s.bg), "t": 0.0, "lit": true, "hung": false}
			_actors.clear()
			_floor.clear()
			_coin = {}
			_windows = {}
		"stage_light":
			_stage.lit = bool(s.on)
		"floor":
			if s.has("at"):
				_floor[String(s.id)] = {"at": s.at, "look": String(s.get("look", ""))}
			else:
				_floor.erase(String(s.id))
		"dim":
			_shut = {"from": _dark, "to": float(s.to), "t": 0.0, "sec": float(s.sec)}
			_hold(float(s.sec))
		"lamp_close":
			_close = {"look": String(s.look), "sec": float(s.sec), "from": float(s.get("from", 0.0)), "t": 0.0}
			_hold(float(s.sec))
		"smile":
			_smile = {"sec": float(s.sec), "t": 0.0}
			_hold(float(s.sec))
		"hung":
			_stage.hung = true
		"windows":
			_windows = {"how": String(s.how), "t": 0.0}
		_:
			super(s)


func _hold(sec: float) -> void:
	_wait_left = sec
	_busy = true


func _finish_moves() -> void:
	super()
	if not _shut.is_empty():
		_dark = float(_shut.to)
		_shut = {}
	_close = {}
	_smile = {}
	if not _windows.is_empty():
		_windows.t = 99.0


## 기본 화면을 창에 맞춰 키우는 배
func _scale() -> float:
	return maxf(size.x / VIEW.x, size.y / VIEW.y)


## 기본 화면의 왼쪽 위 (흔들림 포함)
func _corner() -> Vector2:
	var level: float = shake_level()
	var jolt: Vector2 = Vector2(sin(_clock * 90.0), cos(_clock * 70.0)) * level * dot() if level > 0.0 else Vector2.ZERO
	return (size - VIEW * _scale()) / 2.0 + jolt


func dot() -> float:
	return DOT * _scale()


func place(cell: Vector2) -> Vector2:
	return _corner() + (VIEW / 2.0 + (cell - CENTER) * CELL * DOT) * _scale()


## 배경 도트 → 화면 (원점 = 왼쪽 위, 배율)
func _back_fit() -> Transform2D:
	var row: Array = STAGES[_stage.bg]
	var k: float = float(row[1]) * (1.0 + float(row[3]) * float(_stage.t))
	var org: Vector2 = VIEW / 2.0 - (VIEW / 2.0 / float(row[1]) + (row[2] as Vector2)) * k
	return Transform2D(0.0, Vector2.ONE * k * _scale(), 0.0, _corner() + org * _scale())


## 창 하나가 얼마나 켜졌나 (0 ~ 1)
func window_light(i: int) -> float:
	if _windows.is_empty():
		return 0.0
	var t: float = _windows.t
	match String(_windows.how):
		"trusted":
			return clampf((t - i * WINDOW_GAP) / 0.12, 0.0, 1.0)
		"slip":
			return minf(clampf((t - SLIP_ON) / 0.12, 0.0, 1.0), clampf((SLIP_OFF - t) / 0.12, 0.0, 1.0)) if i == 0 else 0.0
	return 0.0


func _draw_back(px: float) -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("0a080d"))
	if not STAGES.has(_stage.bg):
		return
	var fit: Transform2D = _back_fit()
	var tint: Color = Color.WHITE if _stage.bg != "hall" else HALL_LIGHT if _stage.lit else HALL_DARK
	draw_set_transform_matrix(fit)
	draw_texture_rect(STAGES[_stage.bg][0], Rect2(Vector2.ZERO, BACK), false, tint)
	for i in WINDOWS.size():
		var on: float = window_light(i)
		if on > 0.0:
			StoryArt.glow(self, WINDOWS[i].get_center(), 26.0, Color("ffb050"), 0.3 * on)
			draw_texture_rect_region(LIT_HOME, WINDOWS[i], WINDOWS[i], Color(1, 1, 1, on))
	if _stage.hung:
		StoryArt.glow(self, HOOK + Vector2(0, 36), 120.0, StoryArt.EMBER, 0.55 + 0.04 * sin(_clock * 6.0))
		draw_set_transform_matrix(fit * Transform2D(0.0, Vector2(0.5, 0.5), 0.0, HOOK - Vector2(24, 0)))
		StoryArt.gate_lamp(self, "lamp", Vector2.ZERO, "red", 10.0 + _clock)
	draw_set_transform_matrix(Transform2D.IDENTITY)
	for id: String in _floor:
		var at: Vector2 = place(_floor[id].at)
		_shadow(at + Vector2(0, px), px * 5.0)
		if id == "sword":
			_draw_bits(CellarView.SWORD, at, px)
		else:
			var gold: bool = _floor[id].look == "gold"
			at -= Vector2(0, 5) * px
			if gold:
				StoryArt.glow(self, at, 44.0 * px, BaronFx.LAMP_LIGHT, 0.42)
			_draw_bits(BaronFx.LAMP if gold else DEAD_LAMP, at, px)


func _draw_bits(bits: Array[Array], at: Vector2, px: float) -> void:
	at = at.round()
	for bit: Array in bits:
		draw_rect(Rect2(at + Vector2(bit[0], bit[1]) * px, Vector2(bit[2], bit[3]) * px), Color(String(bit[4])))


func _draw_person(id: String, a: Dictionary, at: Vector2, px: float) -> bool:
	if bool(a.get("hide", false)):
		return false
	if bool(a.get("kneel", false)):
		_draw_kneel(_actor_art(id, String(a.get("sprite", ""))), a, at, px)
	elif not super(id, a, at, px):
		return false
	var hand: Vector2 = Vector2(signf((a.get("dir", Vector2.RIGHT) as Vector2).x + 0.01), 1.0)
	var foot: Vector2 = at - Vector2(0, float(a.get("hop", 0.0)) * px)
	if bool(a.get("dead_lamp", false)):
		_draw_bits(DEAD_LAMP, foot + BaronFx.LAMP_HAND * hand * px, px)
	if bool(a.get("sword", false)):
		_draw_bits(CellarView.SWORD, foot + CellarView.SWORD_HAND * hand * px, px)
	return true


## 무릎 꿇은 사람: 옆모습의 아랫도리를 접고, 뒤로 접힌 다리를 한 줄 깖
func _draw_kneel(tex: Texture2D, a: Dictionary, at: Vector2, px: float) -> void:
	var sheet: Texture2D = PixelArt.walk_sheet(tex)
	var cell: Vector2 = PixelArt.walk_cell(sheet)
	var from: Rect2 = PixelArt.walk_region(PixelArt.Look.SIDE, 0, cell)
	from.size.y -= KNEEL_CUT
	var side: float = -1.0 if (a.get("dir", Vector2.LEFT) as Vector2).x < 0.0 else 1.0
	_shadow(at + Vector2(0, px), px * 8.0)
	draw_set_transform(at + Vector2(0, px * 2.0), 0.0, Vector2(side, 1.0))
	draw_rect(Rect2(Vector2(-9, -5) * px, Vector2(14, 5) * px), Color("1b1020"))
	draw_rect(Rect2(Vector2(-8, -4) * px, Vector2(12, 3) * px), Color("2c3354"))
	draw_texture_rect_region(sheet, Rect2(Vector2(-cell.x / 2.0, -from.size.y - KNEEL_LEGS) * px, from.size * px), from)
	draw_set_transform(Vector2.ZERO)


## 고르기 창은 위쪽에: 서 있는 사람을 덜 가리게
func _place_box(choice: bool) -> void:
	super(choice)
	if is_instance_valid(_box):
		_box.position.y = DialogBox.BAR_H + 24.0


func _draw_over() -> void:
	if is_instance_valid(_box):
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.02, 0.01, 0.04, 0.45))
	if not _close.is_empty():
		_draw_close()
	if not _smile.is_empty():
		_draw_smile()


## 성문 등을 화면 가운데 크게
func _draw_close() -> void:
	var t: float = _close.t
	var e: float = clampf(minf(t, float(_close.sec) - t) / 0.35, 0.0, 1.0)
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.03, 0.02, 0.05, 0.93 * e))
	if e < 0.6:
		return
	var look: String = _close.look
	var lit: float = maxf(0.0, t - 0.6) + float(_close.from)
	var k: float = _scale()
	if look == "out" and lit < 1.1:
		StoryArt.glow(self, size / 2.0, 420.0 * k, StoryArt.GOLD, 0.45 * clampf(1.25 - lit, 0.0, 1.0))
	elif look == "red" and lit > 0.95:
		StoryArt.glow(self, size / 2.0, 460.0 * k, StoryArt.EMBER, clampf(lit - 0.95, 0.0, 0.6))
	draw_set_transform(size / 2.0 - Vector2(208, 244) * k, 0.0, Vector2.ONE * 2.0 * k)
	StoryArt.gate_lamp(self, "lampbig", Vector2.ZERO, look, lit)
	draw_set_transform(Vector2.ZERO)


## 걷힌 정도 (0 ~ SHADES − 1): 등불만 → 웃는 입 → 잠깐 멈춤 → 눈
static func shade_at(t: float) -> float:
	if t < 1.8:
		return clampf(remap(t, 0.7, 1.8, 0.0, 7.0), 0.0, 7.0)
	return clampf(remap(t, 2.5, 3.2, 7.0, SHADES - 1.0), 7.0, SHADES - 1.0)


## 그때의 손 그림: 내린 손 → 들어 올림 → 흔듦
static func smile_at(t: float) -> int:
	if t < 3.98:
		return 1 if t < 3.7 else 2 if t < 3.82 else 3
	return [4, 5, 6, 5][int((t - 3.98) / 0.17) % 4]


func _draw_smile() -> void:
	var t: float = _smile.t
	var full: Vector2 = VIEW * _scale() * (1.0 + 0.016 * t)
	var eye := Vector2(0.51, 0.42)  # 이 자리로 다가감
	var rect := Rect2((size - VIEW * _scale()) / 2.0 + eye * (VIEW * _scale() - full), full)
	draw_rect(Rect2(Vector2.ZERO, size), Color.BLACK)
	draw_texture_rect(_smiles[smile_at(t)], rect, false)
	var shade: int = int(shade_at(t))
	if shade < SHADES - 1:
		draw_texture_rect(_shades[shade], rect, false)
	var black: float = maxf(1.0 - t / 0.35, 1.0 - (float(_smile.sec) - t) / 0.3)
	if black > 0.0:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0, 0, 0, black))
