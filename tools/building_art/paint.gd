extends RefCounted
## 도트 건물 그리기 도구 (3/4 시점, 따뜻한 밝은 색 · 색 있는 테두리).
## 2026-12-21 두 배 해상도: 칸 하나 = 그림 32px (예전 16px). 부르는 쪽 좌표 · 크기는 예전 단위(칸 = 16) 그대로 쓰고,
## 여기서 S(=2)배 한 실제 그림 픽셀로 그림. 벽 · 지붕 · 마당 · 창 · 문 · 원 · 다각형은 실제 픽셀로 촘촘하게,
## px · hline · vline · line은 S×S 덩이로. 옛 도구: art/source/backup_pre_stardew/
## 그린 뒤 outline()으로 바깥 테두리를 한 번에 두름 (실제 픽셀 1px).

var S: int = 2

var img: Image
var W: int  # 실제 그림 픽셀
var H: int

const OUT := Color("3a2317")
# 재질 팔레트: [밝음, 중간, 어두움]
const WOOD := [Color("e0a062"), Color("bb7a42"), Color("87502b")]
const LOG := [Color("c4854b"), Color("935a30"), Color("643b20")]
const STONE := [Color("d6cdbb"), Color("aaa08f"), Color("776f63")]
const DSTONE := [Color("a29eaa"), Color("78737f"), Color("514c59")]
const PLASTER := [Color("fbf1da"), Color("ead6b0"), Color("c6aa82")]
const RED := [Color("ee6d52"), Color("c84a3a"), Color("8c2e2c")]
const SLATE := [Color("7eaad2"), Color("5884b2"), Color("3d5f88")]
const THATCH := [Color("f6d777"), Color("dcae4a"), Color("a98334")]
const GREEN := [Color("94d454"), Color("62b03c"), Color("3d8a2d")]
const PLUM := [Color("c4688c"), Color("9e4870"), Color("6e2e52")]
const TEAL := [Color("72cbbd"), Color("3f9e93"), Color("2b716b")]
const PURPLE := [Color("c287d8"), Color("9259b4"), Color("613a86")]
const DIRT := [Color("e8b97f"), Color("cf975c"), Color("a06e40")]
const WATER := [Color("a8e8f6"), Color("5fb9e3"), Color("3d86c4")]
const GOLD := Color("ffd25a")
const LIT := Color("ffe48e")
const LIT2 := Color("f7a845")
const FIRE := [Color("fff2a0"), Color("ffae3a"), Color("e8562c")]
const WHITE := Color("fdf6e2")
const SMOKE := [Color(1, 1, 1, 0.6), Color(0.95, 0.95, 0.97, 0.45)]
const GLASS := [Color("cdeffa"), Color("78aad6"), Color("4b6ea3")]


## w, h = 예전 단위 (그림은 w*S × h*S)
func _init(w: int, h: int, s: int = 2) -> void:
	S = s
	W = w * S
	H = h * S
	img = Image.create(W, H, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))


static func hsh(x: int, y: int, s: int = 0) -> int:
	var n: int = x * 374761393 + y * 668265263 + s * 1442695041
	n = (n ^ (n >> 13)) * 1274126177
	n = n ^ (n >> 16)
	return n & 0x7fffffff


## ── 실제 픽셀 (n_) ──

func n_px(x: int, y: int, c: Color) -> void:
	if x < 0 or y < 0 or x >= W or y >= H:
		return
	if c.a <= 0.0:
		return
	if c.a < 1.0:
		img.set_pixel(x, y, img.get_pixel(x, y).blend(c) if img.get_pixel(x, y).a > 0 else c)
	else:
		img.set_pixel(x, y, c)


func n_get(x: int, y: int) -> Color:
	if x < 0 or y < 0 or x >= W or y >= H:
		return Color(0, 0, 0, 0)
	return img.get_pixel(x, y)


func n_rect(x: int, y: int, w: int, h: int, c: Color) -> void:
	for j in h:
		for i in w:
			n_px(x + i, y + j, c)


func n_line(x0: int, y0: int, x1: int, y1: int, c: Color, t: int = 1) -> void:
	var dx: int = absi(x1 - x0)
	var dy: int = -absi(y1 - y0)
	var sx: int = 1 if x0 < x1 else -1
	var sy: int = 1 if y0 < y1 else -1
	var err: int = dx + dy
	while true:
		n_rect(x0, y0, t, t, c)
		if x0 == x1 and y0 == y1:
			break
		var e2: int = 2 * err
		if e2 >= dy:
			err += dy; x0 += sx
		if e2 <= dx:
			err += dx; y0 += sy


func n_poly(pts: Array, c: Color) -> void:
	var miny: int = 999999
	var maxy: int = -999999
	for p in pts:
		miny = mini(miny, int(floor(p.y))); maxy = maxi(maxy, int(ceil(p.y)))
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
				n_px(x, y, c)
			i += 2


func n_circle(cx: float, cy: float, r: float, c: Color, ry: float = -1.0) -> void:
	if ry < 0:
		ry = r
	r = maxf(r, 0.5); ry = maxf(ry, 0.5)
	for y in range(int(cy - ry) - 1, int(cy + ry) + 2):
		for x in range(int(cx - r) - 1, int(cx + r) + 2):
			var dx: float = (x + 0.5 - cx) / r
			var dy: float = (y + 0.5 - cy) / ry
			if dx * dx + dy * dy <= 1.0:
				n_px(x, y, c)


func n_shade_rows(x: int, y: int, w: int, n: int, amt: float) -> void:
	for j in n:
		var a: float = amt * (1.0 - float(j) / float(n + 1))
		for i in range(x, x + w):
			var o: Color = n_get(i, y + j)
			if o.a > 0.0:
				img.set_pixel(i, y + j, o.darkened(a))


func _nbox(x: int, y: int, w: int, h: int, c: Color) -> void:
	n_rect(x, y, w, 1, c); n_rect(x, y + h - 1, w, 1, c); n_rect(x, y, 1, h, c); n_rect(x + w - 1, y, 1, h, c)


## ── 예전 단위 기본 ──

func px(x: int, y: int, c: Color) -> void:
	n_rect(x * S, y * S, S, S, c)


## 지우기 (투명)
func clear(x: int, y: int) -> void:
	for j in S:
		for i in S:
			var qx: int = x * S + i
			var qy: int = y * S + j
			if qx >= 0 and qy >= 0 and qx < W and qy < H:
				img.set_pixel(qx, qy, Color(0, 0, 0, 0))


func get_c(x: int, y: int) -> Color:
	return n_get(x * S, y * S)


func rect(x: int, y: int, w: int, h: int, c: Color) -> void:
	if c.a <= 0.0:
		for j in h:
			for i in w:
				clear(x + i, y + j)
		return
	n_rect(x * S, y * S, w * S, h * S, c)


func hline(x: int, y: int, w: int, c: Color) -> void:
	rect(x, y, w, 1, c)


func vline(x: int, y: int, h: int, c: Color) -> void:
	rect(x, y, 1, h, c)


func box(x: int, y: int, w: int, h: int, c: Color) -> void:
	hline(x, y, w, c); hline(x, y + h - 1, w, c); vline(x, y, h, c); vline(x + w - 1, y, h, c)


func line(x0: int, y0: int, x1: int, y1: int, c: Color) -> void:
	n_line(x0 * S, y0 * S, x1 * S, y1 * S, c, S)


func poly(pts: Array, c: Color) -> void:
	var q: Array = []
	for p in pts:
		q.append(Vector2(p) * S)
	n_poly(q, c)


func circle(cx: float, cy: float, r: float, c: Color, ry: float = -1.0) -> void:
	n_circle(cx * S, cy * S, r * S, c, ry * S if ry >= 0 else -1.0)


func shade_rows(x: int, y: int, w: int, n: int, amt: float) -> void:
	n_shade_rows(x * S, y * S, w * S, n * S, amt)


## ── 부품 (실제 픽셀로 촘촘하게) ──

## 벽: 판자 (세로 판 4px, 판마다 밝은 결 · 어두운 틈 · 옹이 · 이음)
func wall_planks(x: int, y: int, w: int, h: int, m: Array = WOOD) -> void:
	var X: int = x * S
	var Y: int = y * S
	var ww: int = w * S
	var hh: int = h * S
	for i in ww:
		var k: int = i % 4
		var col: Color = m[1]
		if k == 0:
			col = m[1].lerp(m[0], 0.6)
		elif k == 3:
			col = m[1].lerp(m[2], 0.7)
		var seam: int = 6 + hsh((X + i) / 4, 0, 17) % maxi(hh - 6, 1)
		for j in hh:
			var c2: Color = col
			if j == seam and k != 3:
				c2 = m[2]
			elif k == 1 and hsh(X + i, Y + j, 16) % 9 == 0:
				c2 = m[1].lerp(m[0], 0.3)
			n_px(X + i, Y + j, c2)
	for kk in maxi(ww / 7, 1):
		var s: int = hsh(X, Y + kk, 18)
		var kx: int = X + (s % maxi(ww, 1)) / 4 * 4 + 2
		var ky: int = Y + 4 + (s >> 6) % maxi(hh - 7, 1)
		n_px(kx, ky, m[2]); n_px(kx, ky + 1, m[2].lerp(m[1], 0.5))
	n_rect(X, Y + hh - 2, ww, 2, m[2])
	n_shade_rows(X, Y, ww, 5, 0.32)


## 벽: 돌 (돌 6×4, 돌마다 위 밝게 · 아래 어둡게 · 줄눈)
func wall_stone(x: int, y: int, w: int, h: int, m: Array = STONE) -> void:
	var X: int = x * S
	var Y: int = y * S
	var ww: int = w * S
	var hh: int = h * S
	for j in hh:
		var row: int = j / 4
		var r: int = j % 4
		var off: int = (row % 2) * 3
		for i in ww:
			var sid: int = hsh((i + off) / 6, row, 19)
			var base: Color = m[1] if sid % 4 != 0 else m[1].lerp(m[0], 0.35)
			var col: Color = base
			if r == 0:
				col = m[0] if sid % 3 != 0 else base.lightened(0.12)
			elif r == 3:
				col = m[1].lerp(m[2], 0.75)
			if (i + off) % 6 == 0:
				col = m[2]
			elif r == 2 and (i + off) % 6 == 5:
				col = m[1].lerp(m[2], 0.4)
			n_px(X + i, Y + j, col)
	n_rect(X, Y + hh - 2, ww, 2, m[2].darkened(0.2))
	n_shade_rows(X, Y, ww, 5, 0.32)


## 벽: 회반죽 + 나무 기둥 (반목조)
func wall_timber(x: int, y: int, w: int, h: int, m: Array = PLASTER, beam: Array = WOOD) -> void:
	var X: int = x * S
	var Y: int = y * S
	var ww: int = w * S
	var hh: int = h * S
	n_rect(X, Y, ww, hh, m[0])
	for j in hh:
		for i in ww:
			var s: int = hsh(X + i, Y + j, 20) % 29
			if s == 0:
				n_px(X + i, Y + j, m[1])
			elif j >= hh - 5 and s < 10:
				n_px(X + i, Y + j, m[1])
	var bt: int = 3
	n_rect(X, Y, ww, bt, beam[1]); n_rect(X, Y + bt - 1, ww, 1, beam[2])
	n_rect(X, Y + hh - bt, ww, bt, beam[2])
	n_rect(X, Y, bt, hh, beam[1]); n_rect(X + ww - bt, Y, bt, hh, beam[2])
	var step: int = 14 if ww > 28 else ww
	for i in range(X + step, X + ww - 4, step):
		n_rect(i, Y, 2, hh, beam[1]); n_rect(i + 2, Y + bt, 1, hh - bt, beam[2])
	var my: int = Y + hh / 2
	n_rect(X, my, ww, 2, beam[1]); n_rect(X, my + 2, ww, 1, m[1])
	n_shade_rows(X, Y + bt, ww, 4, 0.22)


## 기와 한 칸 색 (줄 row, 줄 안 r(0~3), 가로 위치 i) — 기와 한 장 = 6 × 4
func _shingle(m: Array, i: int, row: int, r: int, seed: int) -> Color:
	var sx: int = i + (row % 2) * 3
	var k: int = sx % 6
	var sid: int = hsh(sx / 6, row, seed)
	var b: Color = m[0]
	if sid % 7 == 0:
		b = m[0].lightened(0.12)
	elif sid % 7 == 1:
		b = m[0].lerp(m[1], 0.5)
	var col: Color = b
	if r == 0 and k >= 1 and k <= 3:
		col = b.lightened(0.14)
	if r == 3:
		col = m[1].lerp(m[2], 0.35)
	elif r == 2:
		col = b.lerp(m[1], 0.45)
	if k == 0 and r != 0:
		col = m[1]
	return col


## 옆으로 긴 박공 지붕 (앞 경사가 보임): 위 끝 y, 높이 h, 처마는 좌우로 1칸 넘침
func roof_side(x: int, y: int, w: int, h: int, m: Array, ridge: bool = true) -> void:
	var X: int = (x - 1) * S
	var Y: int = y * S
	var ww: int = (w + 2) * S
	var hh: int = h * S
	var back: int = maxi(4, hh / 4)
	n_rect(X, Y, ww, back, m[1])
	for i in ww:
		if (i + Y) % 5 == 0:
			n_px(X + i, Y + back - 1, m[2])
	n_rect(X, Y + back, ww, 2, m[0].lightened(0.3) if ridge else m[0])
	for j in range(back + 2, hh):
		var jj: int = j - back - 2
		for i in ww:
			n_px(X + i, Y + j, _shingle(m, i, jj / 4, jj % 4, x * 7 + y))
	n_rect(X, Y + back + 2, 1, hh - back - 2, m[0].lightened(0.2))
	n_rect(X + ww - 1, Y + back + 2, 1, hh - back - 2, m[2])
	n_rect(X, Y + hh - 2, ww, 2, m[2])


## 앞으로 박공이 보이는 지붕 (세모 면 + 양쪽 지붕 띠)
func roof_gable(x: int, y: int, w: int, h: int, m: Array, face: Array = PLASTER) -> void:
	var X: float = x * S
	var Y: int = y * S
	var ww: float = w * S
	var hh: int = h * S
	var cx: float = X + ww / 2.0
	n_poly([Vector2(X - S, Y + hh), Vector2(cx, Y), Vector2(X + ww + S, Y + hh)], m[0])
	for j in range(Y, Y + hh):
		for i in range(int(X) - S, int(X + ww) + S):
			if n_get(i, j) == m[0]:
				n_px(i, j, _shingle(m, i - int(X), (j - Y) / 4, (j - Y) % 4, x * 5 + y))
	var ins: float = 3.0 * S
	n_poly([Vector2(X + ins, Y + hh), Vector2(cx, Y + 4 * S), Vector2(X + ww - ins, Y + hh)], face[0])
	# 박공 면: 위 그늘 · 가로 판자 결
	for j in range(Y + 4 * S, Y + hh):
		for i in range(int(X + ins), int(X + ww - ins)):
			if n_get(i, j) == face[0]:
				if j < Y + 4 * S + 5 or (j - Y) % 5 == 0 or hsh(i, j, 21) % 23 == 0:
					n_px(i, j, face[1])
	n_line(int(X) - S, Y + hh - 1, int(cx) - 1, Y, m[0].lightened(0.25), 2)
	n_line(int(X) + 1, Y + hh - 1, int(cx) - 1, Y + 2, m[2], 1)
	n_line(int(X + ww) + S - 1, Y + hh - 1, int(cx), Y, m[2], 2)
	n_line(int(X + ww) - 2, Y + hh - 1, int(cx), Y + 2, m[2], 1)
	n_rect(int(X) - S, Y + hh, int(ww) + 2 * S, 2, m[2])


## 원뿔 지붕
func roof_cone(cx: float, y: int, w: int, h: int, m: Array) -> void:
	var C: float = cx * S
	var Y: int = y * S
	var ww: float = w * S
	var hh: int = h * S
	n_poly([Vector2(C - ww / 2.0, Y + hh), Vector2(C, Y), Vector2(C + ww / 2.0, Y + hh)], m[0])
	n_poly([Vector2(C, Y + hh), Vector2(C, Y), Vector2(C + ww / 2.0, Y + hh)], m[1])
	for j in range(Y + 3, Y + hh, 4):
		for i in range(int(C - ww / 2.0), int(C + ww / 2.0) + 1):
			var o: Color = n_get(i, j)
			if o == m[0] or o == m[1]:
				n_px(i, j, o.darkened(0.18))
	n_poly([Vector2(C - 2, Y + hh), Vector2(C, Y), Vector2(C - ww / 4.0, Y + hh)], m[0].lightened(0.12))
	n_rect(int(C - ww / 2.0), Y + hh, int(ww) + 2, 2, m[2])


## 창: 나무 틀 + 파란 유리 + 빛 반사 + 십자 창살 + 창턱 (lit = 안에 따뜻한 불빛)
func window(x: int, y: int, w: int = 3, h: int = 3, lit: bool = true) -> void:
	var X: int = x * S
	var Y: int = y * S
	var ww: int = w * S
	var hh: int = h * S
	var fr: Color = WOOD[2].darkened(0.25)
	n_rect(X - 2, Y - 2, ww + 4, hh + 4, fr)
	n_rect(X - 1, Y - 1, ww + 2, 1, WOOD[1])
	for j in hh:
		for i in ww:
			var t: float = float(j) / float(maxi(hh - 1, 1))
			n_px(X + i, Y + j, GLASS[2].lerp(GLASS[1], clampf(t * 1.6, 0.0, 1.0)))
	for k in mini(ww, hh):
		if k + 1 < hh:
			n_px(X + k, Y + hh - 2 - k, GLASS[0])
	if lit:
		n_rect(X + ww - 2, Y + hh - 2, 2, 2, LIT)
	if ww >= 5:
		n_rect(X + ww / 2, Y, 1, hh, fr)
	if hh >= 6:
		n_rect(X, Y + hh / 2, ww, 1, fr)
	n_rect(X - 2, Y + hh + 2, ww + 4, 2, WOOD[0])   # 창턱
	n_rect(X - 2, Y + hh + 3, ww + 4, 1, WOOD[1])


## 문: 판자 + 테 + 쇠띠 + 손잡이 + 돌 문턱. 높이는 사람 키에 맞게 예전의 1.5배 (위로 늘림)
func door(x: int, y: int, w: int = 4, h: int = 6, m: Array = WOOD) -> void:
	var ww: int = w * S
	var hh: int = int(h * S * 1.5)
	var X: int = x * S
	var Y: int = (y + h) * S - hh
	var fr: Color = m[2].darkened(0.35)
	n_rect(X - 2, Y - 2, ww + 4, hh + 2, fr)
	n_rect(X - 1, Y - 3, ww + 2, 1, fr)
	for i in ww:
		var k: int = i % 3
		var col: Color = m[1] if k != 2 else m[2]
		if k == 0:
			col = m[1].lerp(m[0], 0.5)
		for j in hh:
			n_px(X + i, Y + j, col)
	n_rect(X, Y, ww, 2, m[2].darkened(0.2))
	n_rect(X, Y + hh / 4, ww, 1, DSTONE[2]); n_rect(X, Y + hh * 3 / 4, ww, 1, DSTONE[2])
	n_rect(X + ww - 3, Y + hh / 2, 2, 2, GOLD); n_px(X + ww - 3, Y + hh / 2 + 1, LIT2)
	n_rect(X - 2, Y + hh, ww + 4, 2, STONE[1]); n_rect(X - 2, Y + hh, ww + 4, 1, STONE[0])


func chimney(x: int, y: int, h: int = 5, m: Array = STONE, smoke: bool = true) -> void:
	var X: int = x * S
	var Y: int = y * S
	var hh: int = h * S
	n_rect(X, Y, 3 * S, hh, m[1])
	for j in hh:
		for i in 3 * S:
			if j % 3 == 2 or (i + (j / 3) % 2 * 2) % 4 == 0:
				n_px(X + i, Y + j, m[1].lerp(m[2], 0.6))
	n_rect(X, Y, 1, hh, m[0]); n_rect(X + 3 * S - 1, Y, 1, hh, m[2])
	n_rect(X - S, Y, 5 * S, 2, m[2])
	n_rect(X - S, Y - 2, 5 * S, 2, m[0])
	if smoke:
		circle(x + 1.5, y - 3.5, 1.6, SMOKE[0])
		circle(x + 3.0, y - 6.0, 2.0, SMOKE[1])


func barrel(x: int, y: int) -> void:
	var X: int = x * S
	var Y: int = y * S
	n_rect(X, Y, 8, 10, WOOD[1])
	for i in 8:
		if i % 3 == 0:
			n_rect(X + i, Y, 1, 10, WOOD[1].lerp(WOOD[0], 0.5))
	n_rect(X, Y, 2, 10, WOOD[0]); n_rect(X + 6, Y, 2, 10, WOOD[2])
	n_rect(X, Y + 2, 8, 1, DSTONE[2]); n_rect(X, Y + 7, 8, 1, DSTONE[2])
	n_rect(X + 1, Y, 6, 1, WOOD[2])
	_nbox(X - 1, Y - 1, 10, 12, OUT)


func crate(x: int, y: int, s: int = 5) -> void:
	var X: int = x * S
	var Y: int = y * S
	var ss: int = s * S
	n_rect(X, Y, ss, ss, WOOD[1])
	for j in range(0, ss, 3):
		n_rect(X, Y + j, ss, 1, WOOD[1].lerp(WOOD[2], 0.4))
	n_rect(X, Y, ss, 2, WOOD[0]); n_rect(X, Y + ss - 2, ss, 2, WOOD[2])
	n_rect(X, Y, 2, ss, WOOD[0].lerp(WOOD[1], 0.5)); n_rect(X + ss - 2, Y, 2, ss, WOOD[2])
	n_line(X + 1, Y + 2, X + ss - 2, Y + ss - 3, WOOD[2], 2)
	_nbox(X - 1, Y - 1, ss + 2, ss + 2, OUT)


func shadow(x: int, y: int, w: int, h: int = 2) -> void:
	rect(x, y, w, h, Color(0.1, 0.15, 0.05, 0.28))


## 바닥 마당 (발자리 전체): 다진 흙 + 자갈 + 가장자리 어둡게
func yard(x: int, y: int, w: int, h: int, m: Array = DIRT) -> void:
	var X: int = x * S
	var Y: int = y * S
	var ww: int = w * S
	var hh: int = h * S
	n_rect(X, Y, ww, hh, m[1])
	for j in hh:
		for i in ww:
			var s: int = hsh(X + i, Y + j, 22) % 37
			if s == 0:
				n_px(X + i, Y + j, m[0])
			elif s == 1:
				n_px(X + i, Y + j, m[2])
	for k in range(0, ww * hh, 90):
		var s: int = hsh(X + k, Y, 23)
		var ix: int = X + 1 + s % maxi(ww - 4, 1)
		var iy: int = Y + 1 + (s >> 5) % maxi(hh - 3, 1)
		n_rect(ix, iy, 2, 1, STONE[0]); n_rect(ix, iy + 1, 2, 1, STONE[2])
	n_rect(X, Y, ww, 2, m[2])
	n_rect(X, Y + hh - 2, ww, 2, m[2])
	n_rect(X, Y, 2, hh, m[2]); n_rect(X + ww - 2, Y, 2, hh, m[2])


## 깃발 (기둥 + 천)
func banner(x: int, y: int, h: int, m: Array) -> void:
	var X: int = x * S
	var Y: int = y * S
	n_rect(X, Y, 2, h * S, WOOD[2]); n_rect(X, Y, 1, h * S, WOOD[1])
	n_circle(X + 1, Y - 1.5, 1.6, GOLD)
	n_rect(X + 2, Y + 2, 8, 10, m[0]); n_rect(X + 2, Y + 12, 4, 2, m[0]); n_rect(X + 8, Y + 12, 2, 2, m[1])
	n_rect(X + 8, Y + 2, 2, 10, m[1])
	n_rect(X + 2, Y + 2, 6, 1, m[0].lightened(0.25))
	n_rect(X + 4, Y + 5, 3, 3, GOLD)


## 매단 간판 (테두리 + 바탕색), 안에 그림은 부른 쪽이
func sign_board(x: int, y: int, w: int, h: int, bg: Color = PLASTER[0]) -> void:
	rect(x, y, w, h, bg)
	n_rect(x * S, (y + h) * S - 2, w * S, 2, bg.darkened(0.15))
	n_rect(x * S, y * S, w * S, 1, bg.lightened(0.2))
	_nbox(x * S - 2, y * S - 2, w * S + 4, h * S + 4, OUT)
	_nbox(x * S - 1, y * S - 1, w * S + 2, h * S + 2, WOOD[1])


## 덤불: 어두운 바탕 → 중간 → 밝은 덩이 → 잎 반점 (빛은 왼쪽 위)
func bush(x: float, y: float, r: float = 3.0, m: Array = GREEN) -> void:
	var cx: float = x * S
	var cy: float = y * S
	var rr: float = r * S
	n_circle(cx, cy, rr, m[2])
	n_circle(cx - rr * 0.15, cy - rr * 0.2, rr * 0.82, m[1])
	n_circle(cx - rr * 0.35, cy - rr * 0.4, rr * 0.45, m[0])
	for k in int(rr * 1.5):
		var s: int = hsh(int(cx) + k, int(cy), 25)
		var a: float = float(s % 628) / 100.0
		var d: float = rr * (0.3 + float((s >> 10) % 60) / 100.0)
		var qx: int = int(cx + cos(a) * d)
		var qy: int = int(cy + sin(a) * d)
		if n_get(qx, qy).a > 0:
			n_px(qx, qy, m[0] if qy < cy else m[2])


func flowers(x: int, y: int, w: int, colors: Array) -> void:
	var X: int = x * S
	var Y: int = y * S
	n_rect(X, Y + 2, w * S, 2, GREEN[1])
	for i in w * S:
		if i % 2 == 0:
			n_px(X + i, Y + 3, GREEN[2])
	for i in range(1, w * S - 1, 3):
		var c: Color = colors[(i / 3) % colors.size()]
		n_px(X + i, Y, c); n_px(X + i - 1, Y + 1, c); n_px(X + i + 1, Y + 1, c); n_px(X + i, Y + 1, GOLD if c != GOLD else WHITE)


func lantern(x: int, y: int, c: Color = LIT) -> void:
	var X: int = x * S
	var Y: int = y * S
	n_rect(X, Y, 2, 2, OUT)
	n_rect(X - 2, Y + 2, 6, 1, OUT)
	n_rect(X - 2, Y + 3, 6, 5, c); n_rect(X - 1, Y + 4, 2, 2, WHITE)
	n_rect(X - 2, Y + 3, 1, 5, OUT); n_rect(X + 3, Y + 3, 1, 5, OUT)
	n_rect(X - 2, Y + 8, 6, 2, OUT)


func steam(x: float, y: float) -> void:
	circle(x, y, 2.0, Color(1, 1, 1, 0.55)); circle(x + 2, y - 3, 2.4, Color(1, 1, 1, 0.45)); circle(x - 1, y - 6, 1.8, Color(1, 1, 1, 0.35))


func glow(x: float, y: float, r: float, c: Color) -> void:
	for k in 3:
		circle(x, y, r * (1.0 - k * 0.3), Color(c.r, c.g, c.b, 0.25 + k * 0.2))


## 바깥 테두리: 불투명 칸 옆 투명 칸을, 옆 색을 어둡게 한 색으로 (색 있는 테두리)
func outline() -> void:
	var src: Image = img.duplicate()
	for y in H:
		for x in W:
			if src.get_pixel(x, y).a > 0.5:
				continue
			for d in [Vector2i(0, 1), Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, -1)]:
				var q: Vector2i = Vector2i(x, y) + d
				if q.x >= 0 and q.y >= 0 and q.x < W and q.y < H and src.get_pixel(q.x, q.y).a > 0.9:
					var nb: Color = src.get_pixel(q.x, q.y)
					img.set_pixel(x, y, Color(nb.r, nb.g, nb.b, 1.0).darkened(0.62).lerp(OUT, 0.55))
					break
