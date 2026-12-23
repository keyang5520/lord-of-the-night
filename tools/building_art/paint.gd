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

const OUT := Color("1b1020")
# 재질 팔레트: [밝음, 중간, 어두움] (2026-12-22 새 느낌: 진한 색 · 검은 보라 외곽선 · 큰 덩어리)
const WOOD := [Color("c07a48"), Color("95583b"), Color("5a2c28")]
const LOG := [Color("b0693f"), Color("7d4632"), Color("44222a")]
const STONE := [Color("b9b2c8"), Color("8d86a0"), Color("5d5670")]
const DSTONE := [Color("7d7692"), Color("5d5670"), Color("3a3148")]
const PLASTER := [Color("f0d9ac"), Color("dcb989"), Color("a5795f")]
const RED := [Color("d0404a"), Color("a82a3e"), Color("6e1830")]
const SLATE := [Color("4390cc"), Color("2f68a6"), Color("1f3a70")]
const THATCH := [Color("f0b84a"), Color("cb8a34"), Color("86482c")]
const GREEN := [Color("5fbe56"), Color("2f8a4c"), Color("1c5546")]
const PLUM := [Color("ae4884"), Color("7e2f6a"), Color("4a1a4a")]
const TEAL := [Color("3fb8a8"), Color("25857f"), Color("1a4c5a")]
const PURPLE := [Color("9c5cd2"), Color("6c3aa4"), Color("3f2268")]
const DIRT := [Color("cf9a70"), Color("b57f5c"), Color("7c4e44")]
const WATER := [Color("8fe0f0"), Color("3f9ad8"), Color("2a5fa8")]
const GOLD := Color("ffd75e")
const LIT := Color("ffe27a")
const LIT2 := Color("ffb13b")
const FIRE := [Color("fff6c8"), Color("ffb13b"), Color("f0802e")]
const WHITE := Color("fff4dc")
const SMOKE := [Color("e8e2f0b0"), Color("d4cce088")]
const GLASS := [Color("fff6c8"), Color("ffe27a"), Color("ffb13b")]
const DARK := Color("2a1626")
## 밤에 빛나는 색 (창 · 등불 · 불): lights()가 이 색만 골라 불빛 그림을 만듦
const GLOWS := ["fff6c8", "ffe27a", "ffb13b", "f0802e"]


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
	if c == OUT and S > 1:   # 검은 테두리는 실제 1px로 (물건에 붙여서)
		_nbox(x * S + 1, y * S + 1, w * S - 2, h * S - 2, c)
		return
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
	n_rect(X, Y, ww, hh, m[1])
	var i: int = 0
	while i < ww:   # 판 하나 7px: 왼쪽 밝은 선 · 오른쪽 어두운 틈 (잔무늬 없음)
		n_rect(X + i, Y, 1, hh, m[1].lerp(m[0], 0.75))
		if i + 6 < ww:
			n_rect(X + i + 6, Y, 1, hh, m[2])
		i += 7
	n_rect(X + ww - 2, Y, 2, hh, m[2])
	n_rect(X, Y + hh - 3, ww, 3, m[2])
	n_shade_rows(X, Y, ww, 6, 0.4)


## 벽: 돌 (돌 6×4, 돌마다 위 밝게 · 아래 어둡게 · 줄눈)
func wall_stone(x: int, y: int, w: int, h: int, m: Array = STONE) -> void:
	var X: int = x * S
	var Y: int = y * S
	var ww: int = w * S
	var hh: int = h * S
	for j in hh:
		var row: int = j / 7
		var r: int = j % 7
		var off: int = (row % 2) * 6
		for i in ww:
			var k: int = (i + off) % 12
			var sid: int = hsh((i + off) / 12, row, 19 + X)
			var col: Color = m[1]
			if sid % 5 == 0:
				col = m[1].lerp(m[0], 0.35)
			elif sid % 5 == 1:
				col = m[1].lerp(m[2], 0.25)
			if r == 6 or k == 11:
				col = m[2]
			elif r == 0:
				col = m[1].lerp(m[0], 0.7)
			n_px(X + i, Y + j, col)
	n_rect(X + ww - 2, Y, 2, hh, m[2])
	n_rect(X, Y + hh - 2, ww, 2, m[2].darkened(0.2))
	n_shade_rows(X, Y, ww, 6, 0.4)


## 벽: 회반죽 + 나무 기둥 (반목조)
func wall_timber(x: int, y: int, w: int, h: int, m: Array = PLASTER, beam: Array = WOOD, foot: bool = true) -> void:
	var X: int = x * S
	var Y: int = y * S
	var ww: int = w * S
	var hh: int = h * S
	n_rect(X, Y, ww, hh, m[0].lerp(m[1], 0.35))
	n_rect(X, Y, ww, 7, m[2])                 # 처마 그늘
	n_rect(X, Y + 7, ww, 2, m[1])
	var n: int = maxi(1, int(round(ww / 15.0)))
	for k in n + 1:
		var px_: int = X + int(round(float(ww - 5) * k / n))
		n_rect(px_, Y, 5, hh, beam[1].lerp(beam[2], 0.45))
		n_rect(px_, Y + 4, 1, hh - 4, beam[1]); n_rect(px_ + 4, Y, 1, hh, beam[2].darkened(0.25))
	var fy: int = Y + hh - (9 if foot else 4)
	n_rect(X, fy, ww, 3, beam[2].darkened(0.25))
	if foot:                                  # 돌 밑단
		n_rect(X - 2, fy + 3, ww + 4, 6, DSTONE[1])
		for i in range(0, ww + 4, 8):
			n_rect(X - 2 + i, fy + 3, mini(7, ww + 4 - i), 2, STONE[1])
			if i + 7 < ww + 4:
				n_rect(X - 2 + i + 7, fy + 3, 1, 6, DSTONE[2])
		n_rect(X - 2, fy + 8, ww + 4, 1, DSTONE[2])


## 굵은 기와 한 장 색: 줄 row, 줄 안 r(0~6), 가로 i. 기와 한 장 = 10 × 7
func _tile(m: Array, i: int, row: int, r: int, seed: int) -> Color:
	var sx: int = i + (row % 2) * 5
	var k: int = sx % 10
	if r == 6 or k == 9:
		return m[2]
	var on: bool = hsh(sx / 10, row, seed) % 3 == 0
	if r >= 4:
		return m[0].lightened(0.18) if on else m[0]
	return m[0] if on else m[1]


## 옆으로 긴 지붕: 위가 살짝 좁은 큰 기와 줄 + 마룻대 + 처마 널
func roof_side(x: int, y: int, w: int, h: int, m: Array, ridge: bool = true) -> void:
	var X: int = (x - 1) * S - 1
	var Y: int = y * S
	var ww: int = (w + 2) * S + 2
	var hh: int = h * S
	var top: int = 5 if ridge else 0
	var eave: int = 4
	var body: int = maxi(hh - top - eave, 1)
	var rows: int = maxi(1, int(ceil(body / 7.0)))
	for j in body:
		var fromb: int = (body - 1 - j) / 7        # 아래 줄부터 셈
		var ins: int = mini(fromb * 2 + 1, 9)
		var r: int = 6 - (body - 1 - j) % 7
		for i in range(ins, ww - ins):
			var c: Color = _tile(m, i, rows - fromb, r, x * 7 + y)
			if i >= ww - ins - 5:
				c = Color(c.r * 0.74, c.g * 0.7, c.b * 0.85)
			n_px(X + i, Y + top + j, c)
	if ridge:
		var ri: int = mini((rows - 1) * 2 + 1, 9) - 1
		n_rect(X + ri, Y, ww - ri * 2, 5, WOOD[1].lerp(WOOD[2], 0.6)); n_rect(X + ri, Y, ww - ri * 2, 2, WOOD[1])
		n_rect(X + ri, Y + 4, ww - ri * 2, 1, WOOD[2].darkened(0.3))
	n_rect(X, Y + hh - 4, ww, 4, WOOD[1].lerp(WOOD[2], 0.6)); n_rect(X, Y + hh - 4, ww, 1, WOOD[0])
	n_rect(X, Y + hh - 1, ww, 1, WOOD[2].darkened(0.3))


## 앞으로 박공이 보이는 지붕 (세모 면 + 두꺼운 지붕 띠)
func roof_gable(x: int, y: int, w: int, h: int, m: Array, face: Array = PLASTER) -> void:
	var X: float = x * S
	var Y: int = y * S
	var ww: float = w * S
	var hh: int = h * S
	var cx: float = X + ww / 2.0
	var band: float = 9.0 if ww > 34 else 6.0
	for j in hh + 2:
		var half: float = (ww / 2.0 + S + 1) * float(j + 1) / float(hh + 2)
		for i in range(int(floor(cx - half)), int(ceil(cx + half))):
			var d: float = half - absf(i + 0.5 - cx)      # 지붕 바깥선에서 안쪽으로
			var c: Color
			if d < band:
				var left: bool = i + 0.5 < cx
				var on: bool = (j / 7) % 2 == 0
				c = (m[0] if on else m[0].lerp(m[1], 0.6)) if left else (m[1] if on else m[1].lerp(m[2], 0.45))
				if j % 7 == 6:
					c = m[2]
				elif d < 2.0:
					c = m[0].lightened(0.2) if left else m[1]
				elif d > band - 2.0:
					c = m[2]
			else:
				c = face[1] if j < hh * 0.55 else face[0].lerp(face[1], 0.35)
				if d < band + 3.0:
					c = face[2]
			n_px(i, Y + j, c)
	n_rect(int(X + band), Y + hh - 1, int(ww - band * 2), 3, WOOD[2])


## 원뿔 지붕: 굵은 가로 띠
func roof_cone(cx: float, y: int, w: int, h: int, m: Array) -> void:
	var C: float = cx * S
	var Y: int = y * S
	var ww: float = w * S
	var hh: int = h * S
	for j in hh:
		var half: float = maxf(1.0, ww / 2.0 * (j + 1) / hh)
		for i in range(int(floor(C - half)), int(ceil(C + half))):
			var u: float = (i + 0.5 - C) / half
			var c: Color = m[0] if u < -0.1 else m[1]
			if u < -0.55:
				c = m[0].lightened(0.15)
			elif u > 0.6:
				c = m[1].lerp(m[2], 0.5)
			var rr: int = (hh - 1 - j) % 8
			if rr == 0 and j > 5:
				c = m[2]
			elif rr <= 2 and j > 5 and u < 0.6:
				c = c.lightened(0.1)
			elif j > 5 and (int(i - C) + ((hh - 1 - j) / 8 % 2) * 4 + 80) % 8 == 0:
				c = m[2].lerp(m[1], 0.4)
			n_px(i, Y + j, c)
	n_rect(int(C - ww / 2.0) - 1, Y + hh, int(ww) + 2, 3, WOOD[1].lerp(WOOD[2], 0.6)); n_rect(int(C - ww / 2.0) - 1, Y + hh, int(ww) + 2, 1, WOOD[0])


## 창: 나무 틀 + 파란 유리 + 빛 반사 + 십자 창살 + 창턱 (lit = 안에 따뜻한 불빛)
func window(x: int, y: int, w: int = 3, h: int = 3, _lit: bool = true) -> void:
	# 자리 가운데는 그대로, 크기는 조금 키움 (안에 따뜻한 불빛)
	var ww: int = w * S + 2
	var hh: int = h * S + 3
	var X: int = x * S - 1
	var Y: int = y * S - 2
	n_rect(X - 1, Y - 1, ww + 2, hh + 2, DARK)
	n_rect(X, Y, ww, hh, LIT2)
	n_rect(X, Y, ww, maxi(2, hh * 4 / 11), LIT)
	n_rect(X + 1, Y + 1, mini(3, ww / 2 - 1), 2, Color("fff6c8"))
	n_rect(X, Y + hh - 3, ww, 3, FIRE[2])
	var fr: Color = WOOD[1].lerp(WOOD[2], 0.7)
	if ww >= 6:
		n_rect(X + ww / 2 - 1, Y, 2, hh, fr)
	if hh >= 8:
		n_rect(X, Y + hh / 2, ww, 1, fr)
	n_rect(X - 2, Y + hh + 1, ww + 4, 2, WOOD[2]); n_rect(X - 2, Y + hh + 1, ww + 4, 1, WOOD[1])


## 문: 판자 + 테 + 쇠띠 + 손잡이 + 돌 문턱. 높이는 사람 키에 맞게 예전의 1.5배 (위로 늘림)
func door(x: int, y: int, w: int = 4, h: int = 6, m: Array = WOOD) -> void:
	var ww: int = w * S + 2
	var hh: int = int(h * S * 1.5)
	var X: int = x * S - 1
	var Y: int = (y + h) * S - hh
	n_rect(X - 2, Y - 1, ww + 4, hh + 1, DARK)
	n_rect(X - 1, Y - 2, ww + 2, 1, DARK)
	n_rect(X, Y + 1, ww, hh - 1, m[1]); n_rect(X + 1, Y, ww - 2, 1, m[1])
	n_rect(X, Y + 1, 2, hh - 1, m[0]); n_rect(X + ww - 2, Y + 1, 2, hh - 1, m[2])
	n_rect(X + ww / 2 - 1, Y + 1, 1, hh - 1, m[2])
	n_rect(X, Y + hh / 4 + 2, ww, 2, DSTONE[2]); n_rect(X, Y + hh * 3 / 4, ww, 2, DSTONE[2])
	if hh >= 16:
		n_rect(X + 2, Y + 2, ww - 4, 2, LIT2)
	n_rect(X + ww - 4, Y + hh / 2, 2, 2, GOLD)
	n_rect(X - 3, Y + hh, ww + 6, 3, STONE[1]); n_rect(X - 3, Y + hh + 2, ww + 6, 1, DSTONE[1])


func chimney(x: int, y: int, h: int = 5, m: Array = STONE, smoke: bool = true) -> void:
	var X: int = x * S - 1
	var Y: int = y * S
	var hh: int = h * S
	n_rect(X, Y, 8, hh, m[2]); n_rect(X, Y, 3, hh, m[1]); n_rect(X + 7, Y, 1, hh, m[2].darkened(0.35))
	for j in range(5, hh - 1, 6):
		n_rect(X + (3 if (j / 6) % 2 == 0 else 1), Y + j, 4, 1, m[2].darkened(0.35))
	n_rect(X - 2, Y - 3, 12, 4, m[1]); n_rect(X - 2, Y - 3, 12, 2, m[0]); n_rect(X - 2, Y + 1, 12, 1, m[2].darkened(0.35))
	if smoke:
		circle(x + 1.5, y - 3.5, 1.6, SMOKE[0])
		circle(x + 3.0, y - 6.0, 2.0, SMOKE[1])


func barrel(x: int, y: int) -> void:
	var X: int = x * S
	var Y: int = y * S
	n_rect(X, Y, 8, 10, WOOD[1])
	n_rect(X, Y, 2, 10, WOOD[0]); n_rect(X + 6, Y, 2, 10, WOOD[2])
	n_rect(X, Y + 3, 8, 1, DSTONE[2]); n_rect(X, Y + 7, 8, 1, DSTONE[2])
	n_rect(X + 1, Y, 6, 2, WOOD[2])
	_nbox(X - 1, Y - 1, 10, 12, OUT)


func crate(x: int, y: int, s: int = 5) -> void:
	var X: int = x * S
	var Y: int = y * S
	var ss: int = s * S
	n_rect(X, Y, ss, ss, WOOD[2])
	n_rect(X, Y, ss, 2, WOOD[0]); n_rect(X, Y + ss - 2, ss, 2, WOOD[1])
	n_rect(X, Y, 2, ss, WOOD[1]); n_rect(X + ss - 2, Y, 2, ss, WOOD[1])
	n_rect(X + 2, Y + ss / 2 - 1, ss - 4, 2, WOOD[1])
	_nbox(X - 1, Y - 1, ss + 2, ss + 2, OUT)


func shadow(x: int, y: int, w: int, h: int = 2) -> void:
	rect(x, y, w, h, Color(0.1, 0.15, 0.05, 0.28))


## 바닥 마당 (발자리 전체): 다진 흙 + 자갈 + 가장자리 어둡게
func yard(x: int, y: int, w: int, h: int, m: Array = DIRT) -> void:
	var X: int = x * S
	var Y: int = y * S
	var ww: int = w * S
	var hh: int = h * S
	n_rect(X + 2, Y, ww - 4, hh, m[1]); n_rect(X, Y + 2, ww, maxi(hh - 4, 1), m[1])
	for k in maxi(1, ww * hh / 260):        # 큼직한 얼룩만 몇 개
		var s: int = hsh(X + k * 7, Y, 23)
		var ix: int = X + 3 + s % maxi(ww - 10, 1)
		var iy: int = Y + 2 + (s >> 5) % maxi(hh - 6, 1)
		n_rect(ix + 1, iy, 3, 1, m[1].lerp(m[2], 0.45)); n_rect(ix, iy + 1, 5, 1, m[1].lerp(m[2], 0.45))
	n_rect(X + 2, Y, ww - 4, 1, m[0])
	n_rect(X + 2, Y + hh - 2, ww - 4, 2, m[2])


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
	n_rect(x * S, (y + h) * S - 2, w * S, 2, bg.darkened(0.2))
	_nbox(x * S - 2, y * S - 2, w * S + 4, h * S + 4, OUT)
	_nbox(x * S - 1, y * S - 1, w * S + 2, h * S + 2, WOOD[1])


## 덤불: 어두운 바탕 → 중간 → 밝은 덩이 → 잎 반점 (빛은 왼쪽 위)
func bush(x: float, y: float, r: float = 3.0, m: Array = GREEN) -> void:
	var cx: float = x * S
	var cy: float = y * S
	var rr: float = r * S
	n_circle(cx, cy, rr + 1, OUT)
	n_circle(cx, cy, rr, m[2])
	n_circle(cx - rr * 0.12, cy - rr * 0.2, rr * 0.8, m[1])
	n_circle(cx - rr * 0.35, cy - rr * 0.42, rr * 0.4, m[0])


func flowers(x: int, y: int, w: int, colors: Array) -> void:
	var X: int = x * S
	var Y: int = y * S
	n_rect(X, Y + 2, w * S, 2, GREEN[1]); n_rect(X, Y + 4, w * S, 1, WOOD[2])
	var k: int = 0
	for i in range(0, w * S - 1, 4):
		n_rect(X + i, Y + 1, 2, 2, colors[k % colors.size()])
		k += 1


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


## 초승달 장식 (밤의 영애의 표시): 가운데 x, 위 y — 실제 픽셀
func moon(X: int, Y: int) -> void:
	for j in 12:
		for i in 12:
			var a: float = Vector2(i + 0.5 - 5.5, j + 0.5 - 5.5).length()
			var b: float = Vector2(i + 0.5 - 9.0, j + 0.5 - 2.5).length()
			if a <= 5.6 and b > 5.0:
				n_px(X + i, Y + j, Color("fff0a8") if i < 3 and j < 7 else GOLD)
	n_rect(X + 5, Y + 11, 3, 4, STONE[1])


## 바깥 테두리: 검은 보라 한 색 (그림이 또렷하게)
func outline() -> void:
	var src: Image = img.duplicate()
	for y in H:
		for x in W:
			if src.get_pixel(x, y).a > 0.5:
				continue
			for d in [Vector2i(0, 1), Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, -1)]:
				var q: Vector2i = Vector2i(x, y) + d
				if q.x >= 0 and q.y >= 0 and q.x < W and q.y < H and src.get_pixel(q.x, q.y).a > 0.9:
					img.set_pixel(x, y, OUT)
					break


## 밤 불빛 그림: 창 · 등불 · 불 색만 남김 (없으면 null)
func lights() -> Image:
	var out := Image.create(W, H, false, Image.FORMAT_RGBA8)
	var n: int = 0
	for y in H:
		for x in W:
			var c: Color = img.get_pixel(x, y)
			if c.a > 0.9 and GLOWS.has(c.to_html(false)):
				out.set_pixel(x, y, c)
				n += 1
	return out if n >= 4 else null
