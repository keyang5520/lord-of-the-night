extends RefCounted
## 도트 건물 그리기 도구 (3/4 시점). 그린 뒤 outline()으로 바깥 테두리를 한 번에 두름.

var img: Image
var W: int
var H: int

const OUT := Color("241a16")
# 재질 팔레트: [밝음, 중간, 어두움]
const WOOD := [Color("c99556"), Color("9c6a3a"), Color("6b4426")]
const LOG := [Color("a8743f"), Color("7d5230"), Color("553620")]
const STONE := [Color("a9a398"), Color("837d73"), Color("5c5750")]
const DSTONE := [Color("7d7a80"), Color("5d5a62"), Color("403e46")]
const PLASTER := [Color("ece2c6"), Color("d2c5a3"), Color("a89a7a")]
const RED := [Color("cf5a42"), Color("a33e2f"), Color("6e2620")]
const SLATE := [Color("6e7891"), Color("525a70"), Color("383e50")]
const THATCH := [Color("dcb35a"), Color("b48a3c"), Color("7e5f2a")]
const GREEN := [Color("6fae4a"), Color("4e8a36"), Color("335f26")]
const TEAL := [Color("5fa3a0"), Color("3f7c7a"), Color("2a5554")]
const PURPLE := [Color("8a5fb0"), Color("66428a"), Color("452c60")]
const DIRT := [Color("a17c52"), Color("85643f"), Color("654b2f")]
const WATER := [Color("7cc4e4"), Color("4a8fc0"), Color("2f5f8a")]
const GOLD := Color("f2c44e")
const LIT := Color("ffe08a")
const LIT2 := Color("f5a742")
const FIRE := [Color("fff2a0"), Color("ffae3a"), Color("e0502a")]
const WHITE := Color("f4f0e6")
const SMOKE := [Color(0.85, 0.85, 0.88, 0.85), Color(0.7, 0.7, 0.75, 0.7)]


func _init(w: int, h: int) -> void:
	W = w
	H = h
	img = Image.create(w, h, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))


func px(x: int, y: int, c: Color) -> void:
	if x < 0 or y < 0 or x >= W or y >= H:
		return
	if c.a < 1.0:
		img.set_pixel(x, y, img.get_pixel(x, y).blend(c) if img.get_pixel(x, y).a > 0 else c)
	else:
		img.set_pixel(x, y, c)


func rect(x: int, y: int, w: int, h: int, c: Color) -> void:
	for j in h:
		for i in w:
			px(x + i, y + j, c)


func hline(x: int, y: int, w: int, c: Color) -> void:
	rect(x, y, w, 1, c)


func vline(x: int, y: int, h: int, c: Color) -> void:
	rect(x, y, 1, h, c)


func box(x: int, y: int, w: int, h: int, c: Color) -> void:
	hline(x, y, w, c); hline(x, y + h - 1, w, c); vline(x, y, h, c); vline(x + w - 1, y, h, c)


func line(x0: int, y0: int, x1: int, y1: int, c: Color) -> void:
	var dx: int = absi(x1 - x0)
	var dy: int = -absi(y1 - y0)
	var sx: int = 1 if x0 < x1 else -1
	var sy: int = 1 if y0 < y1 else -1
	var err: int = dx + dy
	while true:
		px(x0, y0, c)
		if x0 == x1 and y0 == y1:
			break
		var e2: int = 2 * err
		if e2 >= dy:
			err += dy; x0 += sx
		if e2 <= dx:
			err += dx; y0 += sy


## 볼록 다각형 채우기 (점 배열)
func poly(pts: Array, c: Color) -> void:
	var miny: int = 9999
	var maxy: int = -9999
	for p in pts:
		miny = mini(miny, int(p.y)); maxy = maxi(maxy, int(p.y))
	for y in range(miny, maxy + 1):
		var xs: Array = []
		var fy: float = y + 0.5
		for k in pts.size():
			var a: Vector2 = pts[k]
			var b: Vector2 = pts[(k + 1) % pts.size()]
			if (a.y <= fy and b.y > fy) or (b.y <= fy and a.y > fy):
				xs.append(a.x + (fy - a.y) / (b.y - a.y) * (b.x - a.x))
		xs.sort()
		var i: int = 0
		while i + 1 < xs.size():
			for x in range(int(round(xs[i])), int(round(xs[i + 1]))):
				px(x, y, c)
			i += 2


func circle(cx: float, cy: float, r: float, c: Color, ry: float = -1.0) -> void:
	if ry < 0:
		ry = r
	for y in range(int(cy - ry) - 1, int(cy + ry) + 2):
		for x in range(int(cx - r) - 1, int(cx + r) + 2):
			var dx: float = (x + 0.5 - cx) / r
			var dy: float = (y + 0.5 - cy) / ry
			if dx * dx + dy * dy <= 1.0:
				px(x, y, c)


## ── 부품 ──

## 벽: 판자 (세로 줄)
func wall_planks(x: int, y: int, w: int, h: int, m: Array = WOOD) -> void:
	rect(x, y, w, h, m[0])
	for i in range(x + 2, x + w, 3):
		vline(i, y, h, m[1])
	hline(x, y, w, m[2])  # 처마 그림자
	hline(x, y + 1, w, m[1])
	hline(x, y + h - 1, w, m[2])


## 벽: 돌 (벽돌 줄눈)
func wall_stone(x: int, y: int, w: int, h: int, m: Array = STONE) -> void:
	rect(x, y, w, h, m[0])
	for j in range(0, h, 3):
		hline(x, y + j, w, m[1])
		var off: int = 0 if (j / 3) % 2 == 0 else 2
		for i in range(off, w, 4):
			px(x + i, y + j + 1, m[1]); px(x + i, y + j + 2, m[1])
	hline(x, y, w, m[2])
	hline(x, y + h - 1, w, m[2])


## 벽: 회반죽 + 나무 기둥 (반목조)
func wall_timber(x: int, y: int, w: int, h: int, m: Array = PLASTER, beam: Array = WOOD) -> void:
	rect(x, y, w, h, m[0])
	hline(x, y, w, beam[2]); hline(x, y + 1, w, beam[1])
	hline(x, y + h - 1, w, beam[2])
	vline(x, y, h, beam[1]); vline(x + w - 1, y, h, beam[1])
	var step: int = 7 if w > 14 else w
	for i in range(x + step, x + w - 2, step):
		vline(i, y, h, beam[1])
	hline(x, y + h / 2, w, beam[1])
	rect(x + 1, y + h - 3, w - 2, 2, m[1])


## 옆으로 긴 박공 지붕 (앞 경사가 보임): 위 끝 y, 높이 h, 처마는 좌우로 1칸 넘침
func roof_side(x: int, y: int, w: int, h: int, m: Array, ridge: bool = true) -> void:
	var back: int = maxi(2, h / 4)
	rect(x - 1, y, w + 2, back, m[1])            # 뒷면 (어두움)
	hline(x - 1, y + back, w + 2, m[0].lightened(0.25) if ridge else m[0])  # 용마루
	rect(x - 1, y + back + 1, w + 2, h - back - 1, m[0])   # 앞면
	for j in range(y + back + 3, y + h - 1, 3):
		hline(x - 1, j, w + 2, m[1])
		for i in range(x + ((j / 3) % 2) * 2, x + w, 4):
			px(i, j - 1, m[1])
	hline(x - 1, y + h - 1, w + 2, m[2])        # 처마 끝


## 앞으로 박공이 보이는 지붕 (세모 면 + 양쪽 지붕 띠)
func roof_gable(x: int, y: int, w: int, h: int, m: Array, face: Array = PLASTER) -> void:
	var cx: float = x + w / 2.0
	poly([Vector2(x - 1, y + h), Vector2(cx, y), Vector2(x + w + 1, y + h)], m[0])
	poly([Vector2(x + 3, y + h), Vector2(cx, y + 4), Vector2(x + w - 3, y + h)], face[0])
	line(x - 1, y + h - 1, int(cx) - 1, y, m[2])
	line(x + w, y + h - 1, int(cx), y, m[1])
	hline(x - 1, y + h, w + 2, m[2])


## 원뿔 지붕
func roof_cone(cx: float, y: int, w: int, h: int, m: Array) -> void:
	poly([Vector2(cx - w / 2.0, y + h), Vector2(cx, y), Vector2(cx + w / 2.0, y + h)], m[0])
	poly([Vector2(cx, y + h), Vector2(cx, y), Vector2(cx + w / 2.0, y + h)], m[1])
	hline(int(cx - w / 2.0), y + h, w + 1, m[2])


func window(x: int, y: int, w: int = 3, h: int = 3, lit: bool = true) -> void:
	rect(x - 1, y - 1, w + 2, h + 2, OUT)
	rect(x, y, w, h, LIT if lit else Color("3b4458"))
	if lit:
		px(x, y, WHITE)
	if w >= 3:
		vline(x + w / 2, y, h, Color("8a6a3a") if lit else OUT)


func door(x: int, y: int, w: int = 4, h: int = 6, m: Array = WOOD) -> void:
	rect(x - 1, y - 1, w + 2, h + 1, OUT)
	rect(x, y, w, h, m[2])
	vline(x + w / 2, y, h, m[1])
	px(x + w - 1, y + h / 2, GOLD)


func chimney(x: int, y: int, h: int = 5, m: Array = STONE, smoke: bool = true) -> void:
	rect(x, y, 3, h, m[1])
	vline(x, y, h, m[0])
	hline(x - 1, y, 5, m[2])
	if smoke:
		circle(x + 1.5, y - 2.5, 1.6, SMOKE[0])
		circle(x + 3.0, y - 5.0, 2.0, SMOKE[1])


func barrel(x: int, y: int) -> void:
	rect(x, y, 4, 5, WOOD[1]); vline(x, y, 5, WOOD[0])
	hline(x, y + 1, 4, DSTONE[2]); hline(x, y + 3, 4, DSTONE[2])
	box(x - 1, y - 1, 6, 7, OUT)


func crate(x: int, y: int, s: int = 5) -> void:
	rect(x, y, s, s, WOOD[0]); line(x, y, x + s - 1, y + s - 1, WOOD[2]); box(x - 1, y - 1, s + 2, s + 2, OUT)


func shadow(x: int, y: int, w: int, h: int = 2) -> void:
	rect(x, y, w, h, Color(0, 0, 0, 0.28))


## 바닥 흙 마당 (발자리 전체)
func yard(x: int, y: int, w: int, h: int, m: Array = DIRT) -> void:
	rect(x, y, w, h, m[1])
	for k in range(0, w * h, 7):
		px(x + (k * 5) % w, y + (k * 3) % h, m[0])
		px(x + (k * 11) % w, y + (k * 7) % h, m[2])


## 깃발 (기둥 + 천)
func banner(x: int, y: int, h: int, m: Array) -> void:
	vline(x, y, h, WOOD[2])
	px(x, y - 1, GOLD)
	rect(x + 1, y + 1, 4, 5, m[0]); rect(x + 1, y + 6, 2, 1, m[0]); px(x + 4, y + 6, m[1])
	vline(x + 4, y + 1, 5, m[1])


## 매단 간판 (테두리 + 바탕색), 안에 그림은 부른 쪽이
func sign_board(x: int, y: int, w: int, h: int, bg: Color = PLASTER[0]) -> void:
	rect(x, y, w, h, bg); box(x - 1, y - 1, w + 2, h + 2, OUT)


func bush(x: float, y: float, r: float = 3.0, m: Array = GREEN) -> void:
	circle(x, y, r, m[1]); circle(x - r * 0.3, y - r * 0.3, r * 0.6, m[0])


func flowers(x: int, y: int, w: int, colors: Array) -> void:
	for i in w:
		px(x + i, y + 1, GREEN[2] if i % 2 == 0 else GREEN[1])
		if i % 2 == 0:
			px(x + i, y, colors[(i / 2) % colors.size()])


func lantern(x: int, y: int, c: Color = LIT) -> void:
	px(x, y, OUT); rect(x - 1, y + 1, 3, 3, c); px(x, y + 2, WHITE); hline(x - 1, y + 4, 3, OUT)


func steam(x: float, y: float) -> void:
	circle(x, y, 2.0, Color(1, 1, 1, 0.55)); circle(x + 2, y - 3, 2.4, Color(1, 1, 1, 0.45)); circle(x - 1, y - 6, 1.8, Color(1, 1, 1, 0.35))


func glow(x: float, y: float, r: float, c: Color) -> void:
	for k in 3:
		circle(x, y, r * (1.0 - k * 0.3), Color(c.r, c.g, c.b, 0.25 + k * 0.2))


## 바깥 테두리: 불투명 칸 옆 투명 칸을 진한 색으로
func outline() -> void:
	var src: Image = img.duplicate()
	for y in H:
		for x in W:
			if src.get_pixel(x, y).a > 0.5:
				continue
			for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var q: Vector2i = Vector2i(x, y) + d
				if q.x >= 0 and q.y >= 0 and q.x < W and q.y < H and src.get_pixel(q.x, q.y).a > 0.9:
					img.set_pixel(x, y, OUT)
					break
