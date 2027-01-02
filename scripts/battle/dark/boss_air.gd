class_name BossAir
extends Control
## 보스전의 분위기 (그림일 뿐, 규칙의 빛 · 어둠은 안 바꿈): 재와 숲속의 눈 · 비와 순찰 등불 · 불씨와 금빛 · 번개 치는 창과 성문 등의 빛줄기 · 눈보라.
## 둘을 씀: 인물 뒤 (back)와 인물 앞 (front). 도트는 배경 그림 칸 (576 × 324)에 맞춰 찍음. 웹으로 치면 배경 위의 파티클 캔버스 두 장.

const PLACE := Vector2(576, 324)
## 숲속에서 지켜보는 눈 자리 · 숲길 뒤로 지나가는 등불의 높이
const EYES: PackedVector2Array = [Vector2(96, 46), Vector2(212, 38), Vector2(398, 44), Vector2(536, 92), Vector2(38, 128), Vector2(300, 34), Vector2(548, 232), Vector2(24, 226), Vector2(146, 288), Vector2(430, 292), Vector2(470, 40), Vector2(262, 296)]
const PATROL_Y: float = 58.0
## 영주의 방 (bg/hall): 창 두 개 · 창빛이 바닥에 떨어지는 네모 · 해 문장
const WINDOWS: Array[Rect2] = [Rect2(81, 3, 31, 44), Rect2(488, 3, 31, 44)]
const SHAFTS: Array[PackedVector2Array] = [[Vector2(81, 47), Vector2(112, 47), Vector2(232, 268), Vector2(150, 268)], [Vector2(488, 47), Vector2(519, 47), Vector2(452, 268), Vector2(370, 268)]]
const SUN := Vector2(300, 18)
const STORM := Color("bcd2ff")
const RED_MOON := Color("ff4a5e")
## 번개 간격 (초, 단계마다) · 번쩍임이 남는 초
const BOLT_EVERY: Array[float] = [7.5, 5.0, 3.2]
const BOLT_SECONDS: float = 0.5

var show: BossShow
var front: bool = false
var _clock: float = 0.0
var _bolt: float = 0.0
var _next_bolt: float = 2.6


func _init(p_show: BossShow, p_front: bool) -> void:
	show = p_show
	front = p_front
	name = "BossAirFront" if front else "BossAirBack"
	show_behind_parent = not front  # 뒤쪽은 무대가 그리는 인물 아래에
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


## 시간이 흐름. 단계가 오를수록 바람 · 비 · 불씨가 빨라짐
func flow(dt: float) -> void:
	_clock += dt * (1.0 + 0.45 * show.stage)
	_bolt = maxf(_bolt - dt / BOLT_SECONDS, 0.0)
	if not front and show.air in ["lamp", "rain"]:
		_next_bolt -= dt
		if _next_bolt <= 0.0:
			_next_bolt = BOLT_EVERY[show.stage] * randf_range(0.75, 1.3)
			bolt()
	queue_redraw()


func bolt() -> void:
	_bolt = 1.0
	show.sound("boss_thunder", -7.0 if show.air == "rain" else -3.0)


## 늘 같은 0 ~ 1 (입자마다 자리 · 빠르기)
static func _seed(i: int, salt: float) -> float:
	return fposmod(sin(i * 12.9898 + salt * 78.233) * 43758.547, 1.0)


func _dot(at: Vector2, color: Color, wide: float = 1.0, tall: float = 1.0) -> void:
	var d: float = show.view.dot()
	draw_rect(Rect2(show.view.art_at(at.floor()), Vector2(wide, tall) * d), color)


## 흘러가는 점들: 개수 · 1초에 가는 만큼 · 색
func _drift(count: int, speed: Vector2, color: Color, wide: float, tall: float, salt: float, sway: float = 0.0) -> void:
	for i in count:
		var pace: float = 0.6 + 0.8 * _seed(i, salt)
		var at := Vector2(_seed(i, salt + 1.0), _seed(i, salt + 2.0)) * (PLACE + Vector2(40, 40)) + speed * pace * _clock
		at.x += sin(_clock * 1.7 + i) * sway
		at = Vector2(fposmod(at.x, PLACE.x + 40.0) - 20.0, fposmod(at.y, PLACE.y + 40.0) - 20.0)
		_dot(at, Color(color, color.a * (0.45 + 0.55 * _seed(i, salt + 3.0))), wide, tall)


func _draw() -> void:
	var stage: int = show.stage
	match show.air:
		"rain":
			_draw_rain(stage)
		"fire":
			_draw_fire(stage)
		"lamp":
			_draw_hall(stage)
		"snow":
			if front:
				_drift(34 + 26 * stage, Vector2(-150, 74), Color(1, 1, 1, 0.75), 2, 2, 5.0, 6.0)
			else:
				_drift(90 + 50 * stage, Vector2(-96, 52), Color(0.86, 0.92, 1.0, 0.6), 1, 1, 9.0, 8.0)
		_:
			_draw_ash(stage)
	if not front:
		_draw_aura(stage)


## 보스 발밑에서 피어오르는 기운: 단계마다 짙어짐
func _draw_aura(stage: int) -> void:
	if show.boss == null or not show.boss.on_stage():
		return
	var foot: Vector2 = show.view.art_of(show.view.seat(show.boss)) + Vector2(0, 8)
	for i in 18 + 18 * stage:
		var life: float = fposmod(_clock * (0.5 + 0.5 * _seed(i, 21.0)) + _seed(i, 22.0), 1.0)
		var side: float = (_seed(i, 23.0) * 2.0 - 1.0) * (27.0 + 3.0 * stage)
		var at: Vector2 = foot + Vector2(side * (1.0 - 0.45 * life), 3.0 - life * (40.0 + 10.0 * stage) + absf(side) * 0.12)
		_dot(at, Color(show.color if i % 3 else show.color.darkened(0.45), (1.0 - life) * (0.5 + 0.2 * stage)), 2 if life < 0.5 else 1, 2)


## 잿빛 송곳니: 흩날리는 재 · 숲속의 눈
func _draw_ash(stage: int) -> void:
	if front:
		_drift(18 + 14 * stage, Vector2(-120, 30), Color(0.80, 0.82, 0.90, 0.5), 2, 1, 3.0, 9.0)
		return
	_drift(70 + 40 * stage, Vector2(-62, 22), Color(0.74, 0.77, 0.86, 0.45), 1, 1, 7.0, 10.0)
	if show.id != "ash_fang" and show.id != "moon_wolf":
		return
	var hot: Color = Color("ffd76b").lerp(Color("ff3b52"), stage / 2.0)
	for i in mini(4 + 4 * stage, EYES.size()):
		var beat: float = fposmod(_clock * 0.16 + _seed(i, 31.0), 1.0)
		if beat > 0.84:  # 깜빡
			continue
		var at: Vector2 = EYES[i] + Vector2(roundf(sin(_clock * 0.35 + i) * 3.0), 0)
		for side: float in [-3.0, 2.0]:
			_dot(at + Vector2(side, 0), hot, 2, 1)
			_dot(at + Vector2(side - 1.0, -1), Color(hot, 0.22), 4, 3)


## 검문소 대장: 비 · 번개 · 숲 뒤로 지나가는 순찰 등불
func _draw_rain(stage: int) -> void:
	if front:
		_drift(44 + 34 * stage, Vector2(-150, 620), Color(0.74, 0.84, 1.0, 0.34), 1, 9, 11.0)
		return
	if _bolt > 0.0 and show.may_flash():
		draw_rect(Rect2(Vector2.ZERO, size), Color(STORM, 0.26 * _bolt * (0.5 + 0.5 * signf(sin(_bolt * 21.0)))))
	_drift(90 + 50 * stage, Vector2(-120, 500), Color(0.60, 0.72, 0.95, 0.28), 1, 6, 13.0)
	for i in 26 + 16 * stage:  # 땅에 튀는 물방울
		var life: float = fposmod(_clock * 2.2 + _seed(i, 41.0), 1.0)
		var turn: float = floorf(_clock * 2.2 + _seed(i, 41.0))
		var at := Vector2(_seed(i, turn + 42.0) * PLACE.x, 110.0 + _seed(i, turn + 43.0) * 190.0)
		_dot(at - Vector2(1.0 + life * 3.0, 0), Color(0.75, 0.86, 1.0, 0.4 * (1.0 - life)), 2.0 + life * 6.0, 1)
	for i in 3 + 3 * stage:
		var at := Vector2(fposmod(_seed(i, 51.0) * 700.0 - _clock * (9.0 + 5.0 * _seed(i, 52.0)), 700.0) - 60.0, PATROL_Y + _seed(i, 53.0) * 12.0 + sin(_clock * 3.0 + i) * 1.2)
		for halo: float in [9.0, 5.0]:
			_dot(at - Vector2(halo, halo) / 2.0, Color(1.0, 0.66, 0.26, 0.14), halo, halo)
		_dot(at - Vector2(1, 1), Color("ffdc8c"), 2, 3)


## 금니 바르그: 번지는 불빛 · 불씨 · 바닥의 금화
func _draw_fire(stage: int) -> void:
	if front:
		for i in 22 + 18 * stage:
			_ember(i, 61.0, 2.0, 0.95)
		return
	var glow: float = 0.17 + 0.09 * stage + 0.03 * sin(_clock * 7.0) + 0.02 * sin(_clock * 17.0)
	for band in 14:  # 숲 너머가 타는 빛: 아래로 갈수록 층층이 옅어짐
		_dot(Vector2(-60, -40), Color(1.0, 0.42, 0.10, glow * 0.3), 700, 50.0 + band * 6.0)
	for i in 50 + 36 * stage:
		_ember(i, 71.0, 1.0, 0.8)
	if show.id != "gold_tooth_varg":
		return
	for i in 12 + 12 * stage:  # 바닥에 흩어진 금화가 반짝
		var at := Vector2(190.0 + _seed(i, 81.0) * 340.0, 118.0 + _seed(i, 82.0) * 150.0)
		_dot(at, Color("b9781e"), 3, 2)
		_dot(at, Color("ffd76b"), 2, 1)
		var shine: float = fposmod(_clock * 0.5 + _seed(i, 83.0), 1.0)
		if shine < 0.12:
			_dot(at + Vector2(1, -3), Color("fff6cf"), 1, 7)
			_dot(at + Vector2(-2, 0), Color("fff6cf"), 7, 1)


func _ember(i: int, salt: float, wide: float, deep: float) -> void:
	var life: float = fposmod(_clock * (0.14 + 0.16 * _seed(i, salt)) + _seed(i, salt + 1.0), 1.0)
	var at := Vector2(_seed(i, salt + 2.0) * PLACE.x + sin(_clock * 1.3 + i) * 9.0 - life * 40.0, PLACE.y * (1.05 - life * 1.1))
	_dot(at, Color(Color("ffe08a").lerp(Color("ff4a1e"), life), deep * (1.0 - life) * (0.55 + 0.45 * sin(_clock * 9.0 + i * 2.0))), wide, wide)


## 케일 남작의 방: 등의 빛줄기가 한 칸 줄 때마다 하나씩 걷히고 방이 어두워짐. 등을 빼앗으면 붉은 달빛과 불씨
func _draw_hall(stage: int) -> void:
	if show.view.dot() <= 0.0:  # 아직 화면 크기가 안 잡힌 첫 순간
		return
	var steps: int = show.lamp_steps()
	var gone: float = 1.0 - steps / maxf(show.lamp_most(), 1.0)
	if front:
		if gone > 0.0:  # 위아래에서 조여 오는 어둠
			for band in 6:
				var tall: float = 10.0 + 11.0 * gone * band
				_dot(Vector2(-60, -40), Color(0.03, 0.01, 0.07, 0.15 * gone), 700, 40.0 + tall)
				_dot(Vector2(-60, PLACE.y - tall), Color(0.03, 0.01, 0.07, 0.15 * gone), 700, 40.0 + tall)
		if steps == 0:
			for i in 26 + 14 * stage:
				_ember(i, 91.0, 2.0, 0.9)
		else:  # 등불 빛 속의 금빛 먼지
			_drift(5 * steps, Vector2(-7, -9), Color(1.0, 0.90, 0.60, 0.55), 1, 1, 95.0, 5.0)
		return
	var moon: Color = RED_MOON if steps == 0 else STORM
	var bright: float = 0.07 + 0.13 * gone
	if _bolt > 0.0 and show.may_flash():
		bright += 0.5 * _bolt * (0.5 + 0.5 * signf(sin(_bolt * 23.0)))
	for i in WINDOWS.size():
		var pane: Rect2 = WINDOWS[i]
		draw_rect(Rect2(show.view.art_at(pane.position), pane.size * show.view.dot()), Color(moon, minf(bright * 1.3, 0.85)))
		var shape: PackedVector2Array = []
		for p in SHAFTS[i]:
			shape.append(show.view.art_at(p))
		draw_colored_polygon(shape, Color(moon, bright * 0.62))
	for i in steps * 2:  # 해 문장에서 퍼지는 금빛 줄기: 한 칸에 둘
		var turn: float = lerpf(0.16, PI - 0.16, (i + 0.5) / (show.lamp_most() * 2.0)) + sin(_clock * 0.22 + i) * 0.05
		var wide: float = 0.055 + 0.02 * sin(_clock * 0.9 + i * 2.0)
		var long: float = 330.0
		draw_colored_polygon(PackedVector2Array([show.view.art_at(SUN), show.view.art_at(SUN + Vector2.from_angle(turn - wide) * long), show.view.art_at(SUN + Vector2.from_angle(turn + wide) * long)]), Color(1.0, 0.86, 0.45, 0.13))
