class_name BaronFx
## 「남작의 방문」에 덧그리는 것 (MapCutscene의 wind · true_shadow · gate_lamp · 마차 창의 등).
## 성문 등은 걸을 때도 바람에도 안 흔들리고, 가까이 비추면 바닥에 본모습의 그림자가 드러남.

const DARK := Color("1b1020")
const LAMP_LIGHT := Color("ffc04a")
const SHADOW := Color(0.03, 0.0, 0.07, 0.8)
const EYE := Color("ff3b46")
## 성문 등: [x, y, 폭, 높이, 색] (손에서 떨어진 도트)
const LAMP: Array[Array] = [[-1, -9, 3, 2, "1b1020"], [-3, -7, 7, 2, "1b1020"], [-2, -7, 5, 1, "d9a93c"], [-4, -5, 9, 9, "1b1020"], [-3, -5, 7, 8, "d9a93c"], [-2, -4, 5, 6, "ffd45e"],
	[-1, -3, 3, 5, "fff3b8"], [0, -2, 1, 3, "ffffff"], [-4, 3, 9, 3, "1b1020"], [-3, 3, 7, 1, "d9a93c"], [-1, 4, 3, 1, "8e2238"]]
const LAMP_HAND: Vector2 = Vector2(11, -9)
const GLOW: float = 40.0
## 그림자가 눕는 방향: 키 1도트 · 옆 1도트가 바닥에서 가는 만큼
const ALONG: Vector2 = Vector2(1.15, 1.6)
const ACROSS: Vector2 = Vector2(1.45, -0.5)
## 바람: 줄과 잎의 수 · 빠르기 (화면 도트/초)
const GUSTS: int = 26
const GUST_SPEED: float = 900.0
## 마차 창 (그림 도트): 등이 타는 창의 유리
const CART_PANE: Rect2 = Rect2(45, 23, 8, 11)

## 그림자 모양 (줄마다 이어진 도트) 기억: 같은 크기를 다시 재지 않게
static var _shapes: Dictionary = {}


## k = 0 ~ 1 (불어왔다 지나감), t = 지난 시간
static func wind(ci: CanvasItem, view: Vector2, k: float, t: float) -> void:
	for i in GUSTS:
		var x: float = fmod(i * 173.0 + t * (GUST_SPEED + (i % 5) * 140.0), view.x + 300.0) - 150.0
		var y: float = 70.0 + fmod(i * 97.0, view.y - 190.0)
		if i % 3 == 0:  # 잎
			var q: Vector2 = Vector2(x, y + sin(t * 9.0 + i) * 14.0).snapped(Vector2(3, 3))
			ci.draw_rect(Rect2(q, Vector2(9, 6)), DARK)
			ci.draw_rect(Rect2(q + Vector2(3, 0), Vector2(6, 3)), Color("b0743c") if i % 2 == 0 else Color("7d8a3c"))
		else:
			ci.draw_rect(Rect2(Vector2(x, y).snapped(Vector2(3, 3)), Vector2(60 + (i % 4) * 27, 3)), Color(0.9, 0.95, 1.0, 0.3 * sin(k * PI)))


## 든 성문 등: 발 = at, 보는 쪽 손에
static func lamp(ci: CanvasItem, at: Vector2, px: float, dir: Vector2) -> void:
	var c: Vector2 = (at + Vector2(-LAMP_HAND.x if dir.x < 0.0 else LAMP_HAND.x, LAMP_HAND.y) * px).round()
	StoryArt.glow(ci, c, GLOW * px, LAMP_LIGHT, 0.36)
	for bit: Array in LAMP:
		ci.draw_rect(Rect2(c + Vector2(bit[0], bit[1]) * px, Vector2(bit[2], bit[3]) * px), Color(String(bit[4])))


## 마차 창 안에서 타는 성문 등
static func cart_lamp(ci: CanvasItem, cart: Rect2, px: float) -> void:
	var pane := Rect2(cart.position + CART_PANE.position * px, CART_PANE.size * px)
	StoryArt.glow(ci, pane.get_center(), GLOW * 0.8 * px, LAMP_LIGHT, 0.36)
	ci.draw_rect(pane, Color("d9a93c"))
	ci.draw_rect(pane.grow(-px), Color("ffd45e"))
	ci.draw_rect(Rect2(pane.position + Vector2(3, 3) * px, Vector2(2, 5) * px), Color("fff3b8"))


## 확 밝아진 등빛 (그림자 밑에 깔림)
static func flare(ci: CanvasItem, at: Vector2, px: float, k: float) -> void:
	for g: float in [1.0, 0.72, 0.45]:
		StoryArt.glow(ci, at + Vector2(8, 10) * px, 78.0 * g * px, LAMP_LIGHT, 0.34 * minf(1.0, k * 1.6))


## 본모습의 그림자: k = 0 ~ 1 길어지며 날개를 펴고, 끝에 붉은 눈을 뜸
static func true_shadow(ci: CanvasItem, foot: Vector2, px: float, k: float, clock: float) -> void:
	if k <= 0.0:
		return
	var long: float = snappedf(0.35 + 0.65 * smoothstep(0.0, 0.6, k), 0.02)
	var wing: float = snappedf(smoothstep(0.35, 1.0, k) * (1.0 + 0.05 * sin(clock * 11.0)), 0.02)
	var color := Color(SHADOW, SHADOW.a * minf(1.0, k * 3.0))
	for run: Rect2 in _shape(long, wing):
		ci.draw_rect(Rect2(foot + run.position * px, run.size * px), color)
	if k > 0.75:
		for e: float in [-2.6, 2.6]:
			ci.draw_rect(Rect2(foot + (ALONG * long * 20.5 + ACROSS * e).round() * px, Vector2(3, 1) * px), EYE)


static func _shape(long: float, wing: float) -> Array:
	var key := Vector2(long, wing)
	if _shapes.has(key):
		return _shapes[key]
	var along: Vector2 = ALONG * long
	var det: float = along.x * ACROSS.y - along.y * ACROSS.x
	var runs: Array = []
	for y in range(-24, 62):
		var from: int = 999
		for x in range(-40, 80):
			var hit: bool = x < 79 and _inside((along.x * y - along.y * x) / det, (x * ACROSS.y - y * ACROSS.x) / det, wing)
			if hit and from == 999:
				from = x
			elif not hit and from != 999:
				runs.append(Rect2(from, y, x - from, 1))
				from = 999
	_shapes[key] = runs
	return runs


## 선 모습의 그 도트가 몸인가: u = 가운데에서 옆으로, v = 발에서 위로, w = 날개를 편 정도
static func _inside(u: float, v: float, w: float) -> bool:
	var x: float = absf(u)
	if v >= 0.0 and v <= 17.0 and x <= maxf(3.0, 7.0 - v * 0.4):  # 치마
		return true
	if Vector2(x, v - 21.0).length() <= 6.0:  # 머리
		return true
	if x >= 4.0 and x <= 6.0 + 6.0 * w and absf(v - 21.5 - (x - 5.0) * 0.5) <= 2.4 * (1.0 - (x - 5.0) / (1.5 + 6.0 * w)):  # 뾰족한 귀
		return true
	var span: float = 27.0 * w
	if w <= 0.08 or x < 1.0 or x > span * 0.96:
		return false
	var k: float = x / span  # 박쥐 날개: 위는 뾰족한 두 마디, 아래는 물결
	var top: float = 11.0 + (32.0 * k * k if k < 0.5 else 8.0 - 22.0 * (k - 0.5) + 28.0 * maxf(0.0, k - 0.78)) * w
	return v <= top and v >= -1.0 + 5.0 * k + 7.0 * absf(sin(k * PI * 3.0)) * (1.0 - 0.3 * k)
