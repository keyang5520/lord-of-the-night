extends SceneTree
## 밤 마을 (C-322) 도트 그림: 영지 건물과 같은 붓 · 색 (paint.gd). 칸 하나 = 16px, 좌표는 칸 = 8의 예전 단위 (S = 2).
## 그림 아래 끝 = 발자리 아래 끝, 너비 = 발자리 너비. 밤 불빛 그림 (창 · 등불 · 불)은 <출력 폴더>/lights
## godot --headless --path . --script res://tools/building_art/village.gd -- <출력 폴더> [id ...]

var P: GDScript

const HIDE := [Color("d9a066"), Color("b0743f"), Color("6e3f34")]
const HIDE2 := [Color("a8a070"), Color("7c7650"), Color("4a4438")]
const VEIL := [Color("8a78c0"), Color("5e4c94"), Color("352a5c")]
const EARTH := [Color("a8704e"), Color("7a4c3c"), Color("4a2c30")]
const BONE := [Color("fff4dc"), Color("dcc9a8"), Color("a08a7c")]
const IRON := [Color("b9c4da"), Color("7f8cab"), Color("4a5478")]
const PALE := [Color("dcd8f4"), Color("a8a2d0"), Color("6a6498")]
const SPIRIT := Color("c9b4ff")


func _init() -> void:
	P = load(get_script().resource_path.get_base_dir() + "/paint.gd")
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var out_dir: String = args[0]
	DirAccess.make_dir_recursive_absolute(out_dir + "/lights")
	var ids: Array = Array(args.slice(1))
	if ids.is_empty():
		for m in get_method_list():
			if String(m.name).begins_with("v_"):
				ids.append(String(m.name))
	for id: String in ids:
		var p = call(id)
		if id.begins_with("v_"):
			p.outline()
		p.img.save_png(out_dir + "/" + id.substr(2) + ".png")
		var lit: Image = _lights(p)
		if lit != null and id.begins_with("v_"):
			lit.save_png(out_dir + "/lights/" + id.substr(2) + ".png")
	quit()


## 창 · 등불 · 불 + 망령의 보랏빛
func _lights(p) -> Image:
	var out := Image.create(p.W, p.H, false, Image.FORMAT_RGBA8)
	var n: int = 0
	for y in p.H:
		for x in p.W:
			var c: Color = p.img.get_pixel(x, y)
			if c.a > 0.9 and (P.GLOWS.has(c.to_html(false)) or c.to_html(false) in ["c9b4ff", "8fe0f0"]):
				out.set_pixel(x, y, c)
				n += 1
	return out if n >= 4 else null


func mk(w: int, h: int):
	return P.new(w, h, 2)


func tile(w: int, h: int, c: Color):
	var p = P.new(w, h, 1)
	p.n_rect(0, 0, w, h, c)
	return p


# ── 부품 ──

## 가죽 천막: 원뿔 + 꿰맨 가죽 폭 + 꼭대기 장대 + 젖힌 입구 (x 가운데, 아래 y)
func _tent(p, cx: float, y: int, w: int, h: int, m: Array, band: Array) -> void:
	var C: float = cx * 2
	var B: int = y * 2
	var ww: float = w * 2.0
	var hh: int = h * 2
	for q in [[-5, -9], [0, -11], [5, -8]]:   # 장대 끝
		p.n_line(int(C), B - hh + 6, int(C) + q[0], B - hh + q[1], P.WOOD[2], 2)
		p.n_line(int(C), B - hh + 6, int(C) + q[0], B - hh + q[1], P.WOOD[0], 1)
	for j in hh:
		var t: float = float(j) / hh
		var half: float = 3.0 + (ww / 2.0 - 3.0) * pow(t, 0.92)
		for i in range(int(floor(C - half)), int(ceil(C + half))):
			var u: float = (i + 0.5 - C) / half
			var fold: int = int(floor((u + 1.0) * 3.0))
			var c: Color = m[1]
			if u < -0.34:
				c = m[0]
			elif u > 0.4:
				c = m[1].lerp(m[2], 0.55)
			var seam: float = (u + 1.0) * 3.0 - fold
			if seam < 0.09 and fold > 0:
				c = m[2]
			elif seam < 0.18 and fold > 0 and u < 0.4:
				c = m[0].lightened(0.12)
			if j > hh - 5:
				c = m[2]
			var bj: int = j - int(hh * 0.52)      # 무늬 띠 (톱니)
			if bj >= 0 and bj < 8:
				var z: int = absi(posmod(int(i - C), 12) - 6)
				if bj == 0 or bj == 7:
					c = band[2]
				elif z > bj - 1:
					c = band[0] if u < 0.35 else band[1]
				else:
					c = band[1] if u < 0.35 else band[2]
			if j < 9:
				c = m[2] if j > 6 else m[1]
			p.n_px(i, B - hh + j, c)
	# 입구
	var d: int = int(hh * 0.42)
	p.n_poly([Vector2(C, B - d - 3), Vector2(C + 10, B), Vector2(C - 10, B)], P.DARK)
	p.n_poly([Vector2(C, B - d + 6), Vector2(C + 6, B), Vector2(C - 6, B)], P.FIRE[2])
	p.n_poly([Vector2(C, B - d + 12), Vector2(C + 4, B), Vector2(C - 4, B)], P.LIT2)
	p.n_poly([Vector2(C - 1, B - d - 4), Vector2(C - 11, B), Vector2(C - 16, B), Vector2(C - 6, B - d + 4)], m[0].lightened(0.15))
	p.n_line(int(C) - 1, B - d - 4, int(C) - 11, B - 1, m[2])


func _fire(p, x: float, y: float, r: float = 1.0) -> void:
	p.circle(x, y - 3 * r, 3.2 * r, P.FIRE[2], 3.4 * r)
	p.poly([Vector2(x - 3 * r, y - 4 * r), Vector2(x - 0.5 * r, y - 11 * r), Vector2(x + 3 * r, y - 4 * r)], P.FIRE[2])
	p.circle(x, y - 2.4 * r, 2.1 * r, P.FIRE[1], 2.4 * r)
	p.poly([Vector2(x - 2 * r, y - 3 * r), Vector2(x + 0.4 * r, y - 7.5 * r), Vector2(x + 2 * r, y - 3 * r)], P.FIRE[1])
	p.circle(x, y - 1.8 * r, 1.1 * r, P.FIRE[0], 1.4 * r)


func _skull(p, X: int, Y: int, horn: bool = false) -> void:   # 실제 픽셀 10×10
	p.n_rect(X + 1, Y, 8, 6, BONE[0]); p.n_rect(X, Y + 1, 10, 4, BONE[0]); p.n_rect(X + 2, Y + 6, 6, 3, BONE[1])
	p.n_rect(X + 2, Y + 2, 2, 3, P.DARK); p.n_rect(X + 6, Y + 2, 2, 3, P.DARK); p.n_rect(X + 4, Y + 7, 1, 2, P.DARK)
	if horn:
		p.n_line(X, Y + 1, X - 5, Y - 4, BONE[1], 2); p.n_line(X + 8, Y + 1, X + 13, Y - 4, BONE[1], 2)


func _candle(p, X: int, Y: int, h: int, c: Color = SPIRIT) -> void:   # Y = 바닥
	p.n_rect(X, Y - h, 4, h, P.WHITE); p.n_rect(X + 3, Y - h, 1, h, P.PLASTER[1])
	p.n_rect(X + 1, Y - h - 5, 2, 5, c); p.n_rect(X + 1, Y - h - 3, 2, 2, P.FIRE[0]); p.n_px(X + 1, Y - h - 6, c)


func _cross(p, X: int, Y: int) -> void:
	p.n_rect(X, Y, 2, 9, PALE[0]); p.n_rect(X - 2, Y + 3, 6, 2, PALE[0])


## 돌 수도원 벽 (보랏빛 도는 돌)
func _abbey_wall(p, x: int, y: int, w: int, h: int) -> void:
	p.wall_stone(x, y, w, h, [Color("a9a3c4"), Color("7e789c"), Color("4f4868")])


## 뾰족 창 (안에 촛불)
func _lancet(p, X: int, Y: int, w: int, h: int) -> void:
	p.n_rect(X - 1, Y + 3, w + 2, h - 2, P.DARK); p.n_poly([Vector2(X - 1, Y + 4), Vector2(X + w / 2.0, Y - 2), Vector2(X + w + 1, Y + 4)], P.DARK)
	p.n_rect(X, Y + 4, w, h - 4, Color("8a6cd8")); p.n_poly([Vector2(X, Y + 4), Vector2(X + w / 2.0, Y), Vector2(X + w, Y + 4)], Color("8a6cd8"))
	p.n_rect(X + 1, Y + h - 6, w - 2, 5, SPIRIT); p.n_rect(X + w / 2, Y + 1, 1, h - 1, P.DARK)
	p.n_rect(X - 2, Y + h + 1, w + 4, 2, P.STONE[0])


func _arch(p, X: int, Y: int, w: int, h: int, wood: Array) -> void:   # 뾰족 문, Y = 바닥
	p.n_rect(X - 3, Y - h + 7, w + 6, h - 7, P.STONE[0]); p.n_poly([Vector2(X - 3, Y - h + 7), Vector2(X + w / 2.0, Y - h - 5), Vector2(X + w + 3, Y - h + 7)], P.STONE[0])
	p.n_rect(X - 1, Y - h + 8, w + 2, h - 8, P.DARK); p.n_poly([Vector2(X - 1, Y - h + 8), Vector2(X + w / 2.0, Y - h - 1), Vector2(X + w + 1, Y - h + 8)], P.DARK)
	p.n_rect(X, Y - h + 9, w, h - 9, wood[1]); p.n_poly([Vector2(X, Y - h + 9), Vector2(X + w / 2.0, Y - h + 1), Vector2(X + w, Y - h + 9)], wood[1])
	p.n_rect(X, Y - h + 9, 2, h - 9, wood[0]); p.n_rect(X + w / 2, Y - h + 2, 1, h - 2, P.DARK)
	p.n_rect(X, Y - h / 2 - 1, w, 2, IRON[2]); p.n_rect(X + w - 4, Y - h / 2 + 3, 2, 2, P.GOLD)


## 굴방 앞면: 둥근 흙 언덕 + 돌 박힘
func _mound(p, cx: float, by: float, rx: float, ry: float) -> void:
	p.circle(cx, by, rx, EARTH[2], ry)
	p.circle(cx - 0.6, by, rx - 0.8, EARTH[1], ry - 1)
	p.circle(cx - rx * 0.2, by - ry * 0.16, rx * 0.72, EARTH[1].lerp(EARTH[0], 0.45), ry * 0.72)
	p.circle(cx - rx * 0.32, by - ry * 0.46, rx * 0.34, EARTH[0], ry * 0.26)
	for k in 5:
		var a: float = PI * (0.12 + 0.19 * k)
		p.circle(cx - cos(a) * rx * 0.8, by - sin(a) * ry * 0.8, 1.5, P.STONE[2], 1.2); p.circle(cx - cos(a) * rx * 0.8 - 0.3, by - sin(a) * ry * 0.8 - 0.4, 1.0, P.STONE[1], 0.7)


## 기운 천 차양 (폭마다 다른 천)
func _awning(p, x: int, y: int, w: int, cloths: Array) -> void:
	var X: int = x * 2
	var ww: int = w * 2
	var n: int = cloths.size()
	for j in 20:
		var ins: int = maxi(0, (12 - j) / 3)
		for i in range(ins, ww - ins):
			var k: int = mini(i * n / ww, n - 1)
			var m: Array = cloths[k]
			var edge: int = i - k * ww / n
			if j > 15 and absi(edge - ww / n / 2) > ww / n / 2 - (j - 14):   # 물결 끝
				continue
			var c: Color = m[0] if j < 6 else m[1]
			if edge < 1 or j > 17:
				c = m[2]
			p.n_px(X + i, y * 2 + j, c)
	p.n_rect(X + 4, y * 2, ww - 8, 2, P.WOOD[1])


func _pot(p, X: int, Y: int, c: Color) -> void:   # 작은 병, Y = 바닥
	p.n_rect(X, Y - 6, 6, 6, c); p.n_rect(X, Y - 6, 2, 6, c.lightened(0.3)); p.n_rect(X + 2, Y - 9, 2, 3, P.WHITE); p._nbox(X - 1, Y - 7, 8, 8, P.OUT)


## 드워프 돌집: 두꺼운 돌 + 모서리 큰 돌 + 금 띠
func _dwarf_wall(p, x: int, y: int, w: int, h: int) -> void:
	p.wall_stone(x, y, w, h, [Color("c4b4ac"), Color("948580"), Color("5c4c54")])
	for q in [x, x + w - 3]:
		for j in range(0, h, 4):
			p.rect(q, y + j, 3, 3, P.STONE[0]); p.n_rect(q * 2, (y + j) * 2 + 5, 6, 1, P.STONE[2]); p.n_rect(q * 2 + 5, (y + j) * 2, 1, 6, P.STONE[1])
	p.n_rect(x * 2, y * 2, w * 2, 3, P.THATCH[1]); p.n_rect(x * 2, y * 2, w * 2, 1, P.GOLD); p.n_rect(x * 2, y * 2 + 3, w * 2, 1, P.OUT)


# ════════ 서 · 늑대인간 부락 ════════

## 족장 천막 4×3: 큰 붉은 띠 천막 + 뿔 해골 + 송곳니 기둥 둘
func v_chief_tent():
	var p = mk(32, 48)
	p.yard(1, 40, 30, 7)
	_tent(p, 16, 44, 28, 34, HIDE, P.RED)
	_skull(p, 27, 45, true)
	for x in [1, 28]:   # 송곳니 기둥
		p.poly([Vector2(x, 47), Vector2(x + 0.5, 36), Vector2(x + (2.5 if x < 9 else 0.5), 31), Vector2(x + 3, 36), Vector2(x + 3, 47)], BONE[1])
		p.vline(x, 37, 9, BONE[0]); p.hline(x, 42, 3, P.RED[1])
	return p


## 주술사 움막 3×3: 보라 천막 + 약초 다발 + 달 표시 + 솥
func v_shaman_hut():
	var p = mk(24, 44)
	p.yard(1, 37, 22, 6, P.GREEN)
	_tent(p, 12, 41, 21, 30, VEIL, P.TEAL)
	p.moon(18, 34)
	p.line(3, 27, 3, 40, P.WOOD[2]); p.line(3, 28, 8, 26, P.WOOD[1])   # 약초 걸이
	for q in [4, 6]:
		p.vline(q, 28, 3, P.GREEN[0]); p.px(q, 31, P.PURPLE[0]); p.px(q, 28, P.GREEN[2])
	p.circle(19.5, 39.5, 3, P.DSTONE[2], 2.6); p.circle(19.5, 37.8, 2.5, P.TEAL[0], 1.0); p.steam(19.5, 34)
	return p


## 사냥꾼 천막 3×3: 누런 풀빛 천막 + 창 · 활 + 가죽 틀
func v_hunter_tent():
	var p = mk(24, 44)
	p.yard(1, 37, 22, 6)
	_tent(p, 11, 41, 20, 29, HIDE2, P.THATCH)
	for q in [[19, 24], [21, 26]]:   # 창
		p.vline(q[0], q[1], 42 - q[1], P.WOOD[1]); p.n_poly([Vector2(q[0] * 2 - 2, q[1] * 2), Vector2(q[0] * 2 + 1, q[1] * 2 - 8), Vector2(q[0] * 2 + 4, q[1] * 2)], IRON[0])
	p.hline(18, 32, 6, P.WOOD[2])
	p.rect(1, 33, 6, 8, HIDE[1]); p.rect(2, 34, 4, 6, HIDE[0]); p.px(3, 36, HIDE[2]); p.px(4, 38, HIDE[2]); p.box(1, 33, 6, 8, P.WOOD[2])
	return p


## 냄새 길 어귀 3×2: 굽은 이정목 + 발톱 자국 판 + 숲으로 이어지는 발자국
func v_trail_head():
	var p = mk(24, 32)
	p.yard(1, 24, 22, 7)
	for q in [[9, 28], [14, 26], [19, 28]]:   # 발자국
		var X: int = q[0] * 2
		var Y: int = q[1] * 2
		p.n_rect(X, Y, 4, 3, P.DARK); p.n_rect(X - 1, Y - 3, 2, 2, P.DARK); p.n_rect(X + 1, Y - 4, 2, 2, P.DARK); p.n_rect(X + 4, Y - 3, 2, 2, P.DARK)
	p.rect(4, 8, 3, 22, P.LOG[1]); p.vline(4, 8, 22, P.LOG[0]); p.vline(6, 9, 21, P.LOG[2])
	p.poly([Vector2(1, 11), Vector2(16, 11), Vector2(20, 14.5), Vector2(16, 18), Vector2(1, 18)], P.WOOD[1])
	p.hline(1, 11, 15, P.WOOD[0]); p.hline(1, 17, 15, P.WOOD[2])
	for k in 3:   # 발톱 자국
		p.n_line(10 + k * 6, 25, 7 + k * 6, 33, P.DARK, 2)
	_skull(p, 6, 8)
	p.bush(2.5, 28, 2.2)
	return p


## 교역 모닥불 3×2: 돌 고리 불 + 짐승 가죽 깔개 위 물건 + 매단 고기
func v_trade_fire():
	var p = mk(24, 32)
	p.yard(1, 21, 22, 10)
	p.rect(1, 23, 8, 6, P.RED[1]); p.box(1, 23, 8, 6, P.THATCH[1])
	_pot(p, 5, 54, P.TEAL[0]); p.rect(6, 25, 2, 2, BONE[0])
	p.rect(16, 23, 7, 6, VEIL[1]); p.box(16, 23, 7, 6, P.THATCH[1]); p.rect(18, 24, 3, 2, HIDE[0]); p.rect(18, 26, 3, 2, HIDE[1])
	for a in 8:
		p.circle(12 + cos(a * PI / 4) * 4.2, 27 + sin(a * PI / 4) * 2.4, 1.3, P.STONE[1], 1.0)
	p.line(9, 28, 15, 26, P.LOG[1]); p.line(9, 26, 15, 28, P.LOG[0])
	_fire(p, 12, 27, 0.8)
	p.line(6, 27, 9, 11, P.WOOD[2]); p.line(18, 27, 15, 11, P.WOOD[2]); p.hline(7, 13, 11, P.WOOD[1])
	p.rect(9, 14, 2, 4, P.RED[0]); p.rect(13, 14, 2, 4, P.RED[1])
	return p


## 달 의식터 3×3: 선돌 다섯 + 달빛 고인 초승달 바닥
func v_moon_rite():
	var p = mk(24, 40)
	p.circle(12, 31, 11.5, P.DSTONE[1], 8); p.circle(12, 30.5, 10.5, P.STONE[1], 7)
	p.circle(12, 31, 8, Color("3a4a86"), 5); p.circle(11, 31, 6, P.WATER[0], 3.8); p.circle(14, 30.2, 5.2, Color("3a4a86"), 3.2)
	for q in [[1, 27, 10], [5, 23, 14], [10, 21, 16], [15, 23, 14], [20, 27, 10]]:
		var X: int = q[0] * 2
		var Y: int = q[1] * 2
		var h: int = q[2] * 2
		p.n_rect(X, Y - h + 4, 8, h - 2, P.STONE[1]); p.n_rect(X + 1, Y - h + 1, 6, 4, P.STONE[0]); p.n_rect(X, Y - h + 4, 2, h - 3, P.STONE[0]); p.n_rect(X + 6, Y - h + 4, 2, h - 2, P.STONE[2])
		p.n_rect(X + 3, Y - h + 9, 2, 2, P.WATER[0]); p.n_rect(X + 2, Y - h + 12, 4, 2, P.WATER[0]); p.n_rect(X + 3, Y - h + 15, 2, 4, P.WATER[0])
	return p


## 큰 모닥불 2×2칸
func v_bonfire():
	var p = mk(16, 32)
	for a in 10:
		var t: float = a * PI / 5
		p.circle(8 + cos(t) * 6.3, 26 + sin(t) * 4.0, 1.9, P.STONE[2], 1.6); p.circle(7.7 + cos(t) * 6.3, 25.6 + sin(t) * 4.0, 1.4, P.STONE[0], 1.0)
	p.circle(8, 26, 4.6, P.DARK, 2.8)
	p.line(4, 28, 12, 23, P.LOG[1]); p.line(4, 23, 12, 28, P.LOG[0]); p.line(8, 29, 8, 23, P.LOG[2])
	_fire(p, 8, 27, 1.7)
	return p


# ════════ 동 · 고블린 땅굴 시장 ════════

## 잡동사니 노점 4×3: 누더기 차양 + 어수선한 좌판 + 더미
func v_silk_stall():   # 고블린 광장의 비단 노점 (C-322 「무거운 짐」이 남긴 것)
	var p = mk(16, 20)
	p.vline(1, 6, 13, P.WOOD[2]); p.vline(14, 6, 13, P.WOOD[2]); p.rect(2, 8, 12, 5, P.DARK)
	_awning(p, 0, 2, 16, [P.PLUM, P.THATCH, P.PLUM, P.THATCH])
	p.rect(1, 13, 14, 2, P.WOOD[0]); p.rect(1, 15, 14, 4, P.WOOD[1]); p.hline(1, 19, 14, P.WOOD[2])
	for q in [[2, P.PURPLE[0]], [5, P.RED[0]], [8, P.TEAL[0]], [11, P.GOLD]]:   # 둥글게 만 비단
		p.rect(q[0], 11, 3, 2, q[1]); p.px(q[0], 11, P.WHITE)
	p.rect(4, 13, 3, 4, P.RED[0]); p.rect(9, 13, 3, 3, P.PURPLE[0])
	return p


func v_junk_stall():
	var p = mk(32, 40)
	p.yard(1, 32, 30, 7, EARTH)
	p.vline(3, 10, 26, P.WOOD[2]); p.vline(28, 10, 26, P.WOOD[2]); p.rect(4, 14, 24, 14, P.DARK)
	for q in [[6, 17, P.SLATE[0]], [11, 18, P.RED[0]], [17, 17, P.GREEN[0]], [22, 18, P.THATCH[0]]]:   # 뒤 선반 물건
		p.rect(q[0], q[1], 3, 3, q[2]); p.px(q[0], q[1], P.WHITE)
	p.hline(4, 21, 24, P.WOOD[1])
	_awning(p, 1, 5, 30, [P.THATCH, P.RED, P.TEAL, P.THATCH, P.PLUM])
	p.rect(2, 26, 28, 3, P.WOOD[0]); p.rect(2, 29, 28, 6, P.WOOD[1]); p.hline(2, 34, 28, P.WOOD[2])
	for x in [9, 16, 23]:
		p.vline(x, 29, 6, P.WOOD[2])
	_pot(p, 10, 53, P.PURPLE[0]); _pot(p, 20, 53, P.TEAL[0]); _skull(p, 30, 43); _pot(p, 44, 53, P.RED[0])
	p.circle(26.5, 24.5, 2, P.GOLD); p.circle(26.5, 24.5, 1, P.THATCH[2])
	p.crate(1, 34, 5); p.barrel(26, 33); p.lantern(4, 16, P.LIT)
	return p


## 두목 굴 4×3: 이빨 두른 굴 입구 + 금화 더미 위 의자
func v_boss_den():
	var p = mk(32, 44)
	_mound(p, 16, 42, 16, 34)
	p.circle(16, 41, 11, P.OUT, 21); p.circle(16, 42, 10, P.DARK, 20)
	p.circle(16, 42, 8, P.PLUM[2], 15)
	for k in 7:   # 굴 이빨
		var t: float = PI * (0.14 + 0.12 * k)
		var c := Vector2(16 - cos(t) * 10.5, 41 - sin(t) * 20.5)
		var i := Vector2(16 - cos(t) * 8.0, 41 - sin(t) * 16.0)
		p.poly([c + Vector2(-1.4, 0), c + Vector2(1.4, 0), i], BONE[0])
	# 의자
	p.rect(12, 24, 8, 13, P.RED[1]); p.box(12, 24, 8, 13, P.GOLD); p.px(12, 23, P.GOLD); p.px(19, 23, P.GOLD); p.rect(11, 33, 10, 3, P.RED[0]); p.hline(11, 36, 10, P.THATCH[2])
	for q in [[8, 41, 3.4], [23, 41, 4.0], [15.5, 41.5, 5.0]]:   # 금화
		p.circle(q[0], q[1], q[2], P.THATCH[1], q[2] * 0.6); p.circle(q[0] - 0.3, q[1] - 0.6, q[2] * 0.8, P.GOLD, q[2] * 0.4)
	p.rect(0, 43, 32, 1, EARTH[2])
	p.lantern(5, 22, P.LIT2); p.lantern(26, 22, P.LIT2)
	return p


## 장물아비 4×3: 커튼 친 어두운 가게 + 초록 등 + 자물쇠 궤짝
func v_fence():
	var p = mk(32, 42)
	_mound(p, 16, 40, 15.5, 30)
	p.rect(4, 14, 24, 21, P.DARK); p.box(3, 13, 26, 23, P.LOG[2])
	for x in [4, 20]:   # 커튼
		for i in 8:
			p.vline(x + i, 14, 18 - (i if x == 4 else 7 - i), P.GREEN[2] if i % 3 == 0 else P.TEAL[2] if i % 3 == 1 else P.TEAL[1])
	p.hline(3, 13, 26, P.WOOD[1]); p.hline(3, 14, 26, P.WOOD[2])
	p.rect(6, 28, 20, 3, P.WOOD[0]); p.rect(6, 31, 20, 7, P.WOOD[2])
	p.rect(8, 25, 4, 3, P.GOLD); p.rect(14, 26, 2, 2, P.WATER[0]); p.rect(18, 24, 5, 4, IRON[1]); p.hline(18, 24, 5, IRON[0])
	p.rect(23, 35, 8, 6, P.WOOD[1]); p.hline(23, 35, 8, P.WOOD[0]); p.hline(23, 37, 8, IRON[2]); p.rect(26, 37, 2, 2, P.GOLD); p.box(22, 34, 10, 8, P.OUT)
	p.lantern(15, 15, P.LIT)
	return p


## 세 컵 판 4×3: 둥근 붉은 탁자 + 금빛 컵 셋 + 걸상 + 매단 등
func v_gamble_den():
	var p = mk(32, 36)
	p.circle(16, 26, 15.5, P.PLUM[2], 9.5); p.circle(16, 25.6, 14.5, P.PLUM[1], 8.6); p.circle(16, 25.6, 12.5, P.PLUM[2], 7.0)   # 깔개
	for x in [3, 26]:
		p.rect(x, 25, 4, 2, P.WOOD[0]); p.rect(x, 27, 4, 4, P.WOOD[2])
	p.rect(14, 26, 4, 7, P.WOOD[2]); p.circle(16, 33, 5, P.WOOD[2], 1.6)
	p.circle(16, 24, 11, P.WOOD[2], 6.4); p.circle(16, 22.6, 11, P.WOOD[0], 6.2); p.circle(16, 22.6, 9.8, P.RED[2], 5.2); p.circle(16, 22.2, 9.4, P.RED[1], 4.8)
	for x in [8, 14, 20]:   # 엎은 컵 셋
		var X: int = x * 2 - 1
		p.n_poly([Vector2(X - 2, 49), Vector2(X + 2, 31), Vector2(X + 9, 31), Vector2(X + 13, 49)], P.OUT)
		p.n_poly([Vector2(X, 47), Vector2(X + 3, 33), Vector2(X + 8, 33), Vector2(X + 11, 47)], P.THATCH[1])
		p.n_poly([Vector2(X, 47), Vector2(X + 3, 33), Vector2(X + 5, 33), Vector2(X + 4, 47)], P.GOLD)
		p.n_rect(X - 1, 45, 13, 3, P.THATCH[2]); p.n_rect(X - 1, 45, 6, 1, P.GOLD); p.n_rect(X + 1, 39, 9, 2, P.RED[0])
	p.vline(16, 0, 6, P.DSTONE[2]); p.lantern(16, 5, P.LIT)
	return p


## 지도 장수 4×3: 둘둘 만 지도 통 + 펼친 지도 + 청록 천막
func v_map_seller():
	var p = mk(32, 40)
	p.yard(1, 32, 30, 7, EARTH)
	p.vline(3, 10, 26, P.WOOD[2]); p.vline(28, 10, 26, P.WOOD[2])
	p.rect(4, 13, 24, 15, P.DARK)
	p.rect(8, 14, 16, 10, P.PLASTER[0]); p.box(8, 14, 16, 10, P.PLASTER[2])   # 큰 지도
	p.line(10, 21, 14, 17, P.RED[1]); p.line(14, 17, 18, 20, P.RED[1]); p.n_line(42, 34, 46, 38, P.RED[1], 2); p.n_line(46, 34, 42, 38, P.RED[1], 2); p.circle(12, 18, 1.5, P.GREEN[1]); p.circle(19, 17, 1.2, P.WATER[1])
	_awning(p, 1, 4, 30, [P.TEAL, P.PLASTER, P.TEAL, P.PLASTER, P.TEAL])
	p.rect(2, 27, 28, 3, P.WOOD[0]); p.rect(2, 30, 28, 5, P.WOOD[1]); p.hline(2, 34, 28, P.WOOD[2])
	for x in [6, 13]:
		p.rect(x, 25, 6, 2, P.PLASTER[0]); p.px(x, 25, P.RED[0]); p.px(x, 26, P.RED[0])
	p.rect(23, 32, 7, 7, P.LOG[1]); p.hline(23, 34, 7, IRON[1])   # 지도 통
	for q in [[24, 26], [26, 25], [28, 27]]:
		p.rect(q[0], q[1], 2, 33 - q[1], P.PLASTER[0]); p.vline(q[0] + 1, q[1], 33 - q[1], P.PLASTER[1]); p.px(q[0], q[1], P.PLASTER[2])
	p.lantern(27, 15, P.LIT)
	return p


# ════════ 남 · 망령 수도원 ════════

func _chapel(p, x: int, y: int, w: int, h: int, roof: Array) -> void:
	_abbey_wall(p, x, y + 14, w, h - 14)
	p.roof_gable(x, y, w, 14, roof, [Color("a9a3c4"), Color("7e789c"), Color("4f4868")])
	_cross(p, x * 2 + w - 1, y * 2 - 9)


## 고해소 4×3: 뾰족 지붕 작은 예배당 + 두 창 + 무릎 꿇는 단
func v_confession():
	var p = mk(32, 48)
	p.yard(1, 40, 30, 7, P.DSTONE)
	_chapel(p, 4, 7, 24, 37, P.PURPLE)
	p.circle(16, 17, 3, P.DARK); p.circle(16, 17, 2.3, SPIRIT); p.n_rect(31, 28, 1, 12, P.DARK); p.n_rect(26, 34, 12, 1, P.DARK)
	_arch(p, 26, 88, 12, 30, P.PLUM)
	_lancet(p, 13, 56, 6, 20); _lancet(p, 45, 56, 6, 20)
	_candle(p, 4, 92, 9); _candle(p, 10, 94, 6); _candle(p, 52, 93, 7); _candle(p, 58, 91, 10)
	return p


## 납골당 4×3: 낮고 넓은 돌방 + 벽감마다 해골
func v_ossuary_market():
	var p = mk(32, 44)
	p.yard(1, 37, 30, 6, P.DSTONE)
	_abbey_wall(p, 3, 18, 26, 23)
	p.roof_side(3, 8, 26, 11, P.DSTONE)
	_cross(p, 31, 5)
	p.n_poly([Vector2(20, 24), Vector2(32, 12), Vector2(44, 24)], P.STONE[1]); p.n_line(20, 24, 32, 12, P.STONE[0], 2); p.n_line(32, 12, 43, 23, P.STONE[2], 2); _skull(p, 27, 17)
	for q in [[10, 44], [10, 58], [44, 44], [44, 58]]:   # 벽감
		p.n_rect(q[0] - 1, q[1] - 1, 12, 11, P.DARK); _skull(p, q[0], q[1]); p.n_rect(q[0] - 2, q[1] + 10, 14, 2, P.STONE[0])
	_arch(p, 26, 82, 12, 28, P.DSTONE)
	_candle(p, 3, 86, 7); _candle(p, 56, 86, 9)
	return p


## 종탑 4×3: 높은 돌탑 + 소리 없는 종 + 보라 뾰족지붕
func v_bell_tower():
	var p = mk(32, 66)
	p.yard(3, 58, 26, 7, P.DSTONE)
	_abbey_wall(p, 7, 27, 18, 36)
	p.rect(5, 55, 3, 8, P.STONE[1]); p.rect(24, 55, 3, 8, P.STONE[2]); p.hline(5, 55, 3, P.STONE[0]); p.hline(24, 55, 3, P.STONE[0])
	p.rect(5, 26, 22, 2, P.STONE[0]); p.hline(5, 28, 22, P.STONE[2])
	p.roof_cone(16, 7, 24, 18, P.PURPLE)
	_cross(p, 31, 3)
	p.n_rect(20, 60, 24, 24, P.DARK); p.n_circle(32, 62, 12, P.DARK, 6.0)   # 종루
	p.n_rect(20, 84, 24, 2, P.STONE[0])
	p.n_poly([Vector2(29, 61), Vector2(35, 61), Vector2(38, 74), Vector2(41, 78), Vector2(23, 78), Vector2(26, 74)], P.THATCH[1]); p.n_rect(28, 63, 2, 13, P.GOLD); p.n_rect(23, 76, 18, 2, P.THATCH[2]); p.n_rect(31, 78, 3, 3, P.THATCH[2])
	_lancet(p, 29, 90, 6, 16)
	_arch(p, 26, 126, 12, 18, P.PLUM)
	return p


## 이름 없는 무덤 셋 4×2: 비석 셋 + 흙무덤 + 촛불
func v_name_graves():
	var p = mk(32, 30)
	for k in 3:
		var x: int = 1 + k * 10
		p.circle(x + 4.5, 26, 4.6, P.DIRT[2], 2.6); p.circle(x + 4.3, 25.4, 3.8, P.DIRT[1], 1.8)
		p.rect(x, 9 + k % 2, 9, 14 - k % 2, P.STONE[1]); p.circle(x + 4.5, 9 + k % 2, 4.5, P.STONE[1], 4); p.vline(x, 10, 13, P.STONE[0]); p.circle(x + 4.0, 8.6 + k % 2, 3.4, P.STONE[0], 2.4)
		p.vline(x + 8, 11, 12, P.STONE[2]); p.hline(x + 2, 13, 5, P.DSTONE[2]); p.hline(x + 2, 15, 5, P.DSTONE[2]); p.hline(x + 2, 17, 3, P.DSTONE[2])
		p.rect(x - 0, 22, 9, 1, P.STONE[2]); p.px(x + 1, 21, P.GREEN[1]); p.px(x, 20, P.GREEN[1]); p.px(x + 7, 22, P.GREEN[1])
		_candle(p, x * 2 + 7, 54, 5)
	return p


## 옛 부원장의 방 4×3: 책 · 설계도 보이는 큰 창 + 푸른 지붕
func v_abbot_room():
	var p = mk(32, 50)
	p.yard(1, 42, 30, 7, P.DSTONE)
	p.chimney(23, 6, 9, P.STONE, false)
	p.roof_side(3, 11, 26, 14, P.PLUM)
	_abbey_wall(p, 3, 25, 26, 21)
	_cross(p, 31, 13)
	_arch(p, 12, 92, 12, 28, P.WOOD)
	p.n_rect(31, 58, 24, 20, P.DARK); p.n_rect(32, 59, 22, 18, Color("8a6cd8")); p.n_rect(32, 67, 22, 10, SPIRIT)   # 큰 창
	for q in [[34, P.RED[1]], [37, P.TEAL[1]], [40, P.THATCH[1]], [46, P.PURPLE[1]], [49, P.RED[2]]]:
		p.n_rect(q[0], 70, 3, 7, q[1])
	p.n_rect(42, 59, 2, 18, P.DARK); p.n_rect(29, 78, 28, 3, P.STONE[0])
	_candle(p, 30, 94, 7); _candle(p, 54, 95, 5)
	p.n_rect(38, 88, 14, 7, P.PLASTER[0]); p.n_rect(40, 90, 9, 1, P.SLATE[1]); p.n_rect(40, 92, 6, 1, P.SLATE[1]); p._nbox(37, 87, 16, 9, P.OUT)
	return p


## 촛대 1×1
func v_candle_stand():
	var p = P.new(16, 34, 1)
	p.n_rect(7, 14, 3, 16, IRON[1]); p.n_rect(7, 14, 1, 16, IRON[0]); p.n_rect(4, 29, 9, 3, IRON[2]); p.n_rect(2, 13, 13, 2, IRON[1])
	_candle(p, 1, 13, 5); _candle(p, 6, 13, 8); _candle(p, 11, 13, 5)
	return p


func v_candle_out():   # 아직 안 켜진 촛대 (잃은 이름 다섯)
	var p = P.new(16, 34, 1)
	p.n_rect(7, 14, 3, 16, IRON[1]); p.n_rect(7, 14, 1, 16, IRON[0]); p.n_rect(4, 29, 9, 3, IRON[2]); p.n_rect(2, 13, 13, 2, IRON[1])
	for q in [[1, 5], [6, 8], [11, 5]]:
		p.n_rect(q[0], 13 - q[1], 4, q[1], PALE[1]); p.n_rect(q[0] + 1, 11 - q[1], 1, 2, P.DARK)
	return p


func v_grave():
	var p = P.new(16, 24, 1)
	p.n_circle(8, 21, 7, P.DIRT[2], 2.5)
	p.n_rect(3, 6, 10, 14, P.STONE[1]); p.n_circle(8, 6, 5, P.STONE[1], 5.0); p.n_rect(3, 6, 2, 14, P.STONE[0]); p.n_circle(7, 5, 3, P.STONE[0], 2.5); p.n_rect(11, 7, 2, 13, P.STONE[2])
	p.n_rect(7, 7, 2, 8, P.DSTONE[2]); p.n_rect(5, 9, 6, 2, P.DSTONE[2]); p.n_rect(3, 18, 4, 2, P.GREEN[1])
	return p


# ════════ 북 · 드워프 교역 마을 ════════

## 대장장이 4×3: 화덕이 앞으로 열린 돌집 + 큰 굴뚝
func v_smith():
	var p = mk(32, 52)
	p.yard(1, 44, 30, 7, P.DSTONE)
	p.chimney(24, 7, 14, P.STONE, true)
	p.roof_side(3, 13, 26, 13, P.RED)
	_dwarf_wall(p, 3, 26, 26, 22)
	p.rect(14, 31, 12, 17, P.DARK); p.box(13, 30, 14, 18, P.STONE[0])   # 화덕
	p.rect(15, 41, 10, 7, P.RED[2]); p.hline(15, 43, 10, P.OUT); _fire(p, 20, 42, 0.9)
	p.door(6, 40, 4, 8, P.LOG)
	p.rect(4, 48, 7, 2, IRON[0]); p.rect(6, 50, 3, 1, IRON[2])
	p.vline(29, 38, 11, P.WOOD[1]); p.rect(27, 37, 5, 3, IRON[1]); p.hline(27, 37, 5, IRON[0])
	return p


## 장로 회관 6×4: 넓은 돌 회관 + 기둥 넷 + 금 망치 방패 + 계단
func v_elder_hall():
	var p = mk(48, 62)
	p.yard(1, 53, 46, 8, P.DSTONE)
	p.chimney(8, 8, 10, P.STONE, true); p.chimney(37, 8, 10, P.STONE, true)
	p.roof_side(3, 14, 42, 16, P.THATCH)
	_dwarf_wall(p, 3, 30, 42, 26)
	p.roof_gable(13, 12, 22, 18, P.RED, [Color("c4b4ac"), Color("948580"), Color("5c4c54")])
	p.poly([Vector2(20, 18), Vector2(28, 18), Vector2(28, 25), Vector2(24, 29), Vector2(20, 25)], P.GOLD)   # 방패
	p.poly([Vector2(21, 19), Vector2(27, 19), Vector2(27, 24.5), Vector2(24, 27.5), Vector2(21, 24.5)], P.RED[2]); p.rect(22, 20, 4, 2, IRON[0]); p.rect(23, 22, 2, 4, P.WOOD[0])
	for x in [10, 17, 28, 35]:   # 기둥
		p.rect(x, 33, 3, 22, P.STONE[0]); p.vline(x + 2, 33, 22, P.STONE[2]); p.rect(x - 1, 32, 5, 2, P.THATCH[1]); p.rect(x - 1, 54, 5, 2, P.STONE[1])
	p.window(5, 38, 4, 5); p.window(39, 38, 4, 5)
	p.door(21, 46, 6, 9, P.RED)
	p.rect(16, 56, 16, 2, P.STONE[0]); p.rect(14, 58, 20, 2, P.STONE[1]); p.hline(14, 60, 20, P.STONE[2])
	p.lantern(15, 40, P.LIT); p.lantern(32, 40, P.LIT)
	return p


## 룬 새김방 4×3: 푸른 룬이 빛나는 돌집
func v_rune_room():
	var p = mk(32, 50)
	p.yard(1, 42, 30, 7, P.DSTONE)
	p.roof_side(3, 11, 26, 14, P.SLATE)
	_dwarf_wall(p, 3, 25, 26, 21)
	var g: Color = P.WATER[0]
	p.rect(11, 5, 10, 22, P.STONE[2]); p.rect(11, 5, 9, 22, P.STONE[1]); p.circle(16, 5, 5, P.STONE[1], 3); p.vline(11, 5, 22, P.STONE[0])   # 룬 돌
	p.n_line(32, 14, 32, 44, g, 2); p.n_line(32, 16, 38, 22, g, 2); p.n_line(38, 22, 32, 28, g, 2); p.n_line(32, 30, 26, 36, g, 2)
	p.door(14, 38, 5, 8, P.SLATE)
	for x in [14, 46]:
		p.n_rect(x - 3, 62, 10, 16, P.DARK); p.n_line(x + 1, 64, x + 1, 74, g, 2); p.n_line(x + 1, 65, x + 4, 69, g, 2) if x == 14 else p.n_line(x - 2, 69, x + 1, 65, g, 2)
	p.circle(6, 47, 2.4, P.STONE[0], 1.8); p.n_rect(10, 92, 4, 2, g); p.circle(26, 47, 2.8, P.STONE[1], 2.0); p.n_rect(50, 92, 5, 2, g)
	return p


## 주점 4×3: 맥주통 문 + 거품 잔 간판
func v_tavern():
	var p = mk(32, 50)
	p.yard(1, 42, 30, 7, P.DIRT)
	p.chimney(6, 5, 9, P.STONE, true)
	p.roof_side(3, 11, 26, 14, P.THATCH)
	_dwarf_wall(p, 3, 25, 26, 21)
	p.circle(16, 37, 8, P.OUT, 9.5); p.circle(16, 37, 7.4, P.WOOD[1], 8.8)   # 통 문
	for x in [11, 14, 17, 20]:
		p.vline(x, 30, 14, P.WOOD[2])
	p.circle(16, 37, 8, Color(0, 0, 0, 0), 9); p.rect(9, 33, 15, 1, IRON[1]); p.rect(9, 40, 15, 1, IRON[1]); p.rect(19, 36, 2, 2, P.GOLD)
	p.rect(5, 46, 23, 1, P.STONE[0])
	p.window(5, 31, 2, 4); p.window(25, 31, 2, 4)
	p.sign_board(21, 12, 9, 11, P.WOOD[1]); p.rect(23, 16, 4, 6, P.THATCH[1]); p.vline(23, 16, 6, P.GOLD); p.rect(22, 14, 6, 2, P.WHITE); p.px(24, 13, P.WHITE); p.vline(28, 17, 3, P.GOLD); p.px(27, 17, P.GOLD); p.px(27, 19, P.GOLD)   # 잔
	p.barrel(1, 42); p.barrel(27, 43)
	return p


## 모루 마당 4×2: 돌 단 + 큰 모루 위 달군 쇠 + 물통
func v_anvil():
	var p = mk(32, 32)
	p.circle(16, 24, 15, P.DSTONE[2], 7); p.circle(16, 23.4, 14.4, P.DSTONE[1], 6.4); p.circle(16, 23.2, 12, P.DSTONE[0], 5)
	p.rect(12, 19, 8, 7, P.LOG[1]); p.vline(12, 19, 7, P.LOG[0]); p.hline(12, 22, 8, IRON[2])
	p.poly([Vector2(4, 9), Vector2(24, 9), Vector2(24, 13), Vector2(19, 15), Vector2(20, 19), Vector2(11, 19), Vector2(12, 15), Vector2(9, 14)], IRON[1])
	p.rect(6, 9, 18, 2, IRON[0]); p.rect(11, 18, 9, 1, IRON[2]); p.poly([Vector2(20, 13), Vector2(24, 11), Vector2(24, 13), Vector2(19, 15)], IRON[2])
	p.rect(10, 7, 12, 2, P.FIRE[2]); p.rect(12, 7, 8, 1, P.FIRE[0]); p.rect(12, 8, 8, 1, P.FIRE[1])
	for q in [[9, 4], [14, 2], [19, 3], [22, 5]]:
		p.px(q[0], q[1], P.LIT2)
	p.barrel(26, 20); p.hline(27, 20, 2, P.WATER[0])
	p.line(4, 26, 8, 19, P.WOOD[1]); p.rect(6, 17, 5, 3, IRON[1]); p.hline(6, 17, 5, IRON[0])
	return p


## 시장 · 주문판 4×3: 돌 진열대 + 광석 상자 + 큰 주문판
func v_market():
	var p = mk(32, 46)
	p.yard(1, 38, 30, 7, P.DSTONE)
	p.rect(4, 16, 2, 24, P.STONE[1]); p.rect(26, 16, 2, 24, P.STONE[2]); p.rect(6, 22, 20, 12, P.DARK)
	p.roof_side(3, 9, 26, 12, P.GREEN)
	p.rect(2, 32, 20, 3, P.STONE[0]); p.rect(2, 35, 20, 7, P.STONE[1]); p.hline(2, 41, 20, P.STONE[2])
	for q in [[3, P.WATER], [9, P.THATCH], [15, IRON]]:
		p.rect(q[0], 29, 5, 4, P.WOOD[1]); p.hline(q[0], 32, 5, P.WOOD[2]); p.circle(q[0] + 1.5, 28.5, 1.5, q[1][1]); p.circle(q[0] + 3.5, 28.3, 1.6, q[1][0]); p.circle(q[0] + 2.5, 27.4, 1.3, q[1][0])
	p.vline(24, 24, 20, P.WOOD[2]); p.vline(30, 24, 20, P.WOOD[2])   # 주문판
	p.sign_board(22, 24, 9, 13, P.WOOD[0])
	p.rect(23, 25, 7, 5, P.WHITE); p.rect(24, 31, 5, 4, P.PLASTER[0]); p.n_rect(48, 53, 8, 1, P.DARK); p.n_rect(48, 56, 6, 1, P.DARK); p.n_rect(50, 65, 6, 1, P.DARK); p.px(26, 25, P.RED[0])
	p.lantern(14, 21, P.LIT)
	return p


## 광차
func v_mine_cart():
	var p = P.new(32, 26, 1)
	for q in [[6, 6, P.WATER[1]], [13, 3, P.STONE[1]], [20, 5, P.WATER[0]], [16, 7, P.THATCH[1]]]:
		p.n_circle(q[0] + 3, q[1] + 3, 4.5, P.OUT); p.n_circle(q[0] + 3, q[1] + 3, 3.6, q[2])
	p.n_poly([Vector2(2, 10), Vector2(30, 10), Vector2(27, 21), Vector2(5, 21)], IRON[1]); p.n_rect(2, 10, 28, 2, IRON[0]); p.n_rect(5, 19, 22, 2, IRON[2])
	for x in [10, 21]:
		p.n_rect(x, 12, 1, 8, IRON[2])
	for x in [9, 23]:
		p.n_circle(x, 22, 3, P.DARK); p.n_circle(x, 22, 1.5, P.WOOD[0])
	return p


## 벽 등 (드워프 · 고블린 길목)
func v_post_lamp():
	var p = P.new(14, 34, 1)
	p.n_rect(6, 10, 3, 22, P.LOG[1]); p.n_rect(6, 10, 1, 22, P.LOG[0]); p.n_rect(4, 30, 7, 2, P.LOG[2])
	p.n_rect(3, 2, 9, 9, P.OUT); p.n_rect(4, 3, 7, 7, P.LIT); p.n_rect(5, 4, 3, 3, P.FIRE[0]); p.n_rect(4, 8, 7, 2, P.LIT2); p.n_rect(2, 1, 11, 2, IRON[2])
	return p


# ════════ 드워프 마을 살림 (2026-12-28) ════════

func _round_door(p, cx: float, by: int, r: float, m: Array) -> void:
	p.circle(cx, by - r, r + 1.2, P.STONE[0], r + 1.2); p.circle(cx, by - r, r + 0.4, P.OUT, r + 0.4); p.circle(cx, by - r, r, m[1], r)
	for k in range(-2, 3):
		p.n_rect(int(cx * 2 + k * r * 0.8), int((by - r * 1.8) * 2), 1, int(r * 3.2), m[2])
	p.n_rect(int((cx - r * 0.9) * 2), int((by - r * 1.25) * 2), int(r * 3.6), 2, IRON[2]); p.n_rect(int((cx + r * 0.4) * 2), int((by - r) * 2), 3, 3, P.GOLD)


func v_home_a():   # 푸른 지붕 돌집
	var p = mk(28, 44)
	p.yard(1, 38, 26, 5, P.DSTONE)
	p.chimney(19, 7, 10, P.STONE, true)
	p.roof_side(3, 12, 22, 12, P.SLATE)
	_dwarf_wall(p, 3, 24, 22, 17)
	p.window(5, 29, 3, 4); p.window(20, 29, 3, 4)
	_round_door(p, 14, 41, 5, P.WOOD)
	p.barrel(23, 36)
	return p


func v_home_b():   # 붉은 박공 통나무집
	var p = mk(28, 50)
	p.yard(1, 44, 26, 5, P.DIRT)
	p.chimney(5, 10, 12, P.STONE, true)
	p.wall_timber(4, 24, 20, 13); _dwarf_wall(p, 3, 35, 22, 12)
	p.roof_gable(2, 9, 24, 17, P.RED)
	p.window(12, 19, 4, 4); p.window(7, 29, 3, 4); p.window(18, 29, 3, 4)
	p.door(16, 41, 4, 6, P.LOG); p.window(6, 39, 4, 4)
	return p


func v_home_c():   # 풀 지붕 언덕집
	var p = mk(34, 34)
	p.circle(17, 30, 16.4, P.GREEN[2], 24); p.circle(16.4, 29.4, 15.4, P.GREEN[1], 22.6); p.circle(14, 24, 9.5, P.GREEN[1].lerp(P.GREEN[0], 0.35), 12)
	p.rect(0, 31, 34, 3, Color(0, 0, 0, 0))
	for y in range(62, 68):
		for x in 68:
			p.img.set_pixel(x, y, Color(0, 0, 0, 0))
	p.circle(17, 28, 11.6, P.OUT, 14.4); p.circle(17, 28, 11, Color("948580"), 13.8)
	p.rect(5, 31, 24, 3, P.DSTONE[1]); p.hline(5, 31, 24, P.DSTONE[0])
	for k in 9:
		var a: float = PI + PI * (k + 0.5) / 9.0
		p.circle(17 + cos(a) * 10, 28 + sin(a) * 12.6, 2.0, P.STONE[0] if k % 2 == 0 else P.STONE[1])
	_round_door(p, 17, 31, 5, P.TEAL)
	p.window(8, 24, 2, 3); p.window(24, 24, 2, 3); p.chimney(24, 6, 6, P.STONE, true)
	p.flowers(3, 30, 4, [P.RED[0], P.GOLD]) 
	return p


func v_wheel_house():   # 물레방앗간
	var p = mk(44, 48)
	p.yard(1, 41, 28, 6, P.DSTONE)
	p.chimney(6, 6, 10, P.STONE, true)
	p.roof_side(3, 11, 24, 13, P.TEAL)
	_dwarf_wall(p, 3, 24, 24, 20)
	p.window(6, 30, 3, 4); p.door(14, 38, 5, 6, P.LOG)
	p.rect(25, 30, 6, 3, P.LOG[1])
	p.circle(32, 32, 11.5, P.WOOD[2]); p.circle(32, 32, 10.6, P.WOOD[0]); p.circle(32, 32, 9.0, P.WOOD[2]); p.circle(32, 32, 8.2, P.DARK)
	for k in 8:
		var a: float = TAU * k / 8.0
		p.n_line(64, 64, int(64 + cos(a) * 18), int(64 + sin(a) * 18), P.WOOD[1], 2)
		p.circle(32 + cos(a) * 11.2, 32 + sin(a) * 11.2, 1.8, P.WOOD[1]); p.circle(32 + cos(a) * 11.2, 31.5 + sin(a) * 11.2, 1.0, P.WOOD[0])
	p.circle(32, 32, 2.6, IRON[2]); p.circle(32, 32, 1.7, IRON[0])
	return p


func v_mouth():   # 굴 입구
	var p = mk(28, 26)
	p.poly([Vector2(5, 25), Vector2(5, 9), Vector2(9, 6), Vector2(19, 6), Vector2(23, 9), Vector2(23, 25)], P.OUT)
	p.poly([Vector2(8, 25), Vector2(8, 12), Vector2(11, 9), Vector2(17, 9), Vector2(20, 12), Vector2(20, 25)], Color("120a18"))
	p.rect(4, 7, 3, 18, P.WOOD[1]); p.vline(4, 7, 18, P.WOOD[0]); p.rect(21, 7, 3, 18, P.WOOD[1]); p.vline(23, 7, 18, P.WOOD[2])
	p.rect(2, 4, 24, 4, P.WOOD[1]); p.hline(2, 4, 24, P.WOOD[0]); p.hline(2, 7, 24, P.WOOD[2])
	p.lantern(12, 9, P.LIT)
	return p


func v_table():   # 긴 탁자 + 잔
	var p = mk(22, 13)
	p.rect(2, 4, 18, 4, P.WOOD[0]); p.hline(2, 4, 18, P.WOOD[0].lightened(0.2)); p.rect(2, 7, 18, 2, P.WOOD[2]); p.rect(3, 9, 2, 4, P.WOOD[2]); p.rect(17, 9, 2, 4, P.WOOD[2])
	for x in [4, 9, 14]:
		p.rect(x, 2, 3, 4, P.THATCH[0]); p.rect(x, 1, 3, 1, P.WHITE); p.px(x + 3, 3, P.GOLD)
	return p


func v_bench():
	var p = mk(20, 6)
	p.rect(1, 1, 18, 2, P.WOOD[0]); p.hline(1, 2, 18, P.WOOD[1]); p.rect(2, 3, 2, 3, P.WOOD[2]); p.rect(16, 3, 2, 3, P.WOOD[2])
	return p


func v_goods():   # 통 · 상자 · 광석
	var p = mk(20, 16)
	p.crate(1, 8, 7); p.crate(4, 2, 6); p.barrel(9, 9); p.barrel(14, 10)
	p.circle(3, 8, 1.6, P.WATER[1])
	return p


func v_ore():
	var p = mk(14, 10)
	p.circle(4, 7, 3, P.DSTONE[1]); p.circle(9, 7, 3.2, P.DSTONE[0]); p.circle(6.5, 4, 2.8, P.STONE[1]); p.circle(9.5, 4.8, 1.4, P.WATER[0]); p.circle(4, 6.5, 1.2, P.THATCH[0])
	return p


func v_flag():
	var p = mk(8, 26)
	p.vline(1, 1, 24, P.WOOD[1]); p.rect(2, 2, 6, 11, P.RED[1]); p.vline(2, 2, 11, P.RED[0]); p.poly([Vector2(2, 13), Vector2(8, 13), Vector2(5, 10)], Color(0, 0, 0, 0)); p.rect(4, 5, 3, 2, P.GOLD); p.vline(5, 6, 4, P.GOLD); p.rect(0, 0, 3, 2, P.GOLD)
	return p


func v_mushroom():
	var p = mk(9, 8)
	p.rect(3, 4, 2, 4, P.WHITE); p.circle(4, 3, 3.4, P.WATER[1], 2.4); p.circle(3.5, 2.5, 2.2, P.WATER[0], 1.4)
	return p


# ════════ 늑대인간 부락 살림 ════════

func v_wtent_a():
	var p = mk(22, 36)
	p.yard(1, 31, 20, 4, P.DIRT)
	_tent(p, 11, 34, 19, 27, HIDE, P.TEAL)
	return p


func v_wtent_b():
	var p = mk(26, 40)
	p.yard(1, 35, 24, 4, P.DIRT)
	_tent(p, 13, 38, 23, 31, HIDE2, P.RED)
	return p


func v_wlodge():   # 통나무 긴 집: 풀 얹은 지붕 + 엇갈린 어금니
	var p = mk(40, 42)
	p.yard(1, 36, 38, 5, P.DIRT)
	p.roof_side(3, 9, 34, 14, HIDE)
	for x in [8, 18, 28]:
		p.poly([Vector2(x, 12), Vector2(x + 6, 12), Vector2(x + 5, 20), Vector2(x + 1, 21)], HIDE2[1]); p.rect(x + 2, 14, 2, 3, HIDE2[0])
	p.wall_planks(3, 23, 34, 15, P.LOG)
	for x in [3, 19, 35]:
		p.rect(x, 22, 2, 16, P.WOOD[1]); p.vline(x, 22, 16, P.WOOD[0])
	p.rect(9, 26, 7, 12, P.DARK); p.rect(9, 26, 2, 11, HIDE[1]); p.rect(14, 26, 2, 11, HIDE[2]); p.rect(11, 32, 3, 6, P.FIRE[2]); p.rect(12, 34, 2, 4, P.LIT2)
	p.window(25, 28, 5, 4)
	p.n_line(74, 20, 66, 2, BONE[1], 3); p.n_line(66, 20, 74, 2, BONE[0], 3); p.n_line(6, 20, 14, 2, BONE[0], 3); p.n_line(14, 20, 6, 2, BONE[1], 3)
	_skull(p, 21, 46, true)
	return p


func v_whide():   # 가죽 말리는 틀
	var p = mk(16, 20)
	p.vline(2, 1, 18, P.WOOD[1]); p.vline(13, 1, 18, P.WOOD[2]); p.rect(1, 2, 14, 1, P.WOOD[0]); p.rect(1, 15, 14, 1, P.WOOD[1])
	p.n_poly([Vector2(9, 8), Vector2(23, 8), Vector2(21, 14), Vector2(24, 26), Vector2(17, 23), Vector2(8, 27), Vector2(11, 14)], HIDE[0]); p.n_poly([Vector2(12, 10), Vector2(20, 10), Vector2(18, 21), Vector2(13, 22)], HIDE[1])
	for q in [[5, 5, 9, 9], [27, 5, 23, 9], [5, 30, 9, 26], [27, 30, 23, 25]]:
		p.n_line(q[0], q[1], q[2], q[3], P.PLASTER[0], 1)
	return p


func v_wtotem():
	var p = mk(14, 34)
	p.rect(4, 4, 6, 29, P.WOOD[1]); p.vline(4, 4, 29, P.WOOD[0]); p.vline(9, 4, 29, P.WOOD[2])
	p.poly([Vector2(3, 8), Vector2(3, 1), Vector2(6, 5)], IRON[1]); p.poly([Vector2(11, 8), Vector2(11, 1), Vector2(8, 5)], IRON[2]); p.rect(3, 6, 8, 8, IRON[1]); p.rect(3, 6, 8, 2, IRON[0]); p.rect(4, 9, 2, 1, P.LIT); p.rect(8, 9, 2, 1, P.LIT); p.rect(5, 11, 4, 4, IRON[0]); p.rect(6, 11, 2, 1, P.OUT)
	p.rect(3, 17, 8, 2, P.RED[0]); p.rect(3, 19, 8, 1, P.RED[2]); p.rect(5, 22, 4, 4, P.TEAL[0]); p.rect(6, 23, 2, 2, P.OUT); p.rect(3, 28, 8, 2, P.THATCH[0]); p.rect(2, 32, 10, 2, P.DSTONE[1])
	return p


func v_wlog():   # 걸터앉는 통나무
	var p = mk(18, 7)
	p.rect(2, 1, 14, 5, P.LOG[1]); p.rect(2, 1, 14, 2, P.LOG[0]); p.hline(2, 5, 14, P.LOG[2]); p.circle(15.5, 3.5, 2.2, P.PLASTER[1], 2.6); p.circle(15.5, 3.5, 1.1, P.PLASTER[2], 1.4)
	return p


func v_wdrum():
	var p = mk(10, 9)
	p.rect(1, 3, 8, 5, P.RED[1]); p.vline(1, 3, 5, P.RED[0]); p.vline(8, 3, 5, P.RED[2]); p.circle(5, 3, 4, BONE[1], 1.8); p.circle(5, 2.7, 3.5, BONE[0], 1.4); p.n_line(4, 8, 8, 15, P.GOLD, 1); p.n_line(8, 15, 12, 8, P.GOLD, 1)
	return p


# ════════ 고블린 시장 살림 ════════

func v_gshack_a():   # 이 층 누더기 판잣집
	var p = mk(28, 50)
	p.yard(1, 44, 26, 5, EARTH)
	p.wall_planks(4, 28, 20, 18, P.WOOD); p.wall_planks(6, 15, 19, 13, P.LOG)
	p.roof_side(4, 7, 21, 8, P.TEAL); p.rect(8, 9, 5, 4, P.RED[1]); p.rect(17, 9, 4, 5, P.THATCH[1])
	_awning(p, 2, 27, 13, [P.RED, P.THATCH, P.RED])
	p.window(9, 20, 3, 4); p.window(18, 19, 4, 5); p.rect(6, 38, 5, 8, P.DARK); p.rect(6, 38, 5, 3, P.PLUM[1]); p.window(17, 34, 4, 4)
	p.line(15, 44, 24, 30, P.WOOD[2]); p.rect(22, 4, 2, 5, IRON[1]); p.rect(21, 3, 4, 1, IRON[0]); p.crate(20, 40, 5); p.lantern(3, 30, P.LIT)
	return p


func v_gshack_b():   # 통을 눕힌 집
	var p = mk(28, 34)
	p.yard(1, 28, 26, 5, EARTH)
	p.circle(14, 17, 13, P.OUT); p.circle(14, 17, 12.4, P.WOOD[2]); p.circle(14, 17, 10.6, P.WOOD[1])
	for x in [6, 10, 18, 22]:
		p.vline(x, 9, 17, P.WOOD[2])
	p.circle(14, 17, 13, Color(0, 0, 0, 0), 1); p.rect(2, 12, 24, 2, IRON[1]); p.rect(2, 22, 24, 2, IRON[2])
	p.window(6, 15, 3, 4); p.door(13, 23, 5, 7, P.GREEN); p.window(20, 15, 3, 4)
	p.rect(16, 2, 2, 5, IRON[1]); p.rect(15, 1, 4, 1, IRON[0]); p.rect(2, 29, 24, 1, EARTH[2])
	return p


func v_ghole():   # 작은 굴집
	var p = mk(28, 30)
	_mound(p, 14, 29, 14, 24)
	_round_door(p, 14, 28, 6, P.RED)
	p.window(5, 20, 2, 3); p.window(21, 20, 2, 3); p.lantern(13, 8, P.LIT2)
	return p


func v_gsacks():
	var p = mk(18, 14)
	for q in [[5, 9, P.PLASTER], [12, 9, HIDE], [8.5, 5, P.THATCH]]:
		p.circle(q[0], q[1], 4, q[2][1], 3.8); p.circle(q[0] - 1, q[1] - 1, 2.4, q[2][0], 2.4); p.rect(int(q[0]) - 1, int(q[1]) - 5, 2, 2, q[2][2])
	p.rect(14, 11, 3, 2, P.GOLD); p.rect(1, 12, 3, 1, P.GOLD)
	return p


func v_gcoins():
	var p = mk(18, 10)
	p.circle(9, 8, 8, P.THATCH[1], 3.4); p.circle(8.5, 6, 6, P.GOLD, 3); p.circle(8, 4, 3.4, P.THATCH[0], 2); p.rect(4, 6, 2, 1, P.WHITE); p.rect(10, 4, 1, 1, P.WHITE); p.rect(12, 7, 2, 1, P.WHITE); p.rect(7, 2, 3, 2, P.RED[0]); p.rect(7, 2, 1, 1, P.WHITE)
	return p


func v_glift():   # 도르래와 두레박
	var p = mk(20, 40)
	p.rect(2, 2, 2, 37, P.WOOD[1]); p.vline(2, 2, 37, P.WOOD[0]); p.rect(2, 2, 15, 2, P.WOOD[1]); p.hline(2, 2, 15, P.WOOD[0]); p.line(4, 12, 11, 4, P.WOOD[2])
	p.circle(14, 6, 2.6, IRON[2]); p.circle(14, 6, 1.4, IRON[0]); p.vline(14, 8, 18, P.PLASTER[1]); p.rect(10, 26, 9, 7, P.WOOD[1]); p.rect(10, 26, 9, 2, P.WOOD[0]); p.rect(10, 30, 9, 1, IRON[1]); p.circle(13, 25.5, 2, P.WATER[0]); p.circle(16, 25.5, 1.8, P.GOLD)
	return p


# ════════ 망령 수도원 살림 ════════

func v_anave():   # 무너진 큰 성당 앞면
	var p = mk(74, 66)
	p.yard(1, 58, 72, 7, P.DSTONE)
	_abbey_wall(p, 14, 20, 46, 42); _abbey_wall(p, 3, 34, 11, 28); _abbey_wall(p, 60, 42, 10, 20)
	p.poly([Vector2(14, 20), Vector2(37, 2), Vector2(60, 20)], Color("7e789c")); p.poly([Vector2(18, 20), Vector2(37, 5), Vector2(56, 20)], Color("4f4868"))
	for q in [[46, 0, 16, 9], [54, 8, 12, 6], [58, 14, 6, 9]]:   # 무너져 나간 모서리
		for y in range(q[1] * 2, (q[1] + q[3]) * 2):
			for x in range(q[0] * 2, (q[0] + q[2]) * 2):
				if x < p.W and (x + y) % 23 != 0:
					p.img.set_pixel(x, y, Color(0, 0, 0, 0))
	p.circle(37, 25, 10, P.STONE[0]); p.circle(37, 25, 8.8, P.DARK); p.circle(37, 25, 8, Color("8a6cd8"))   # 장미창
	for k in 8:
		var a: float = TAU * k / 8.0
		p.circle(37 + cos(a) * 5.4, 25 + sin(a) * 5.4, 1.8, SPIRIT); p.n_line(74, 50, int(74 + cos(a + 0.39) * 16), int(50 + sin(a + 0.39) * 16), P.DARK, 1)
	p.circle(37, 25, 2.2, P.WHITE)
	for x in [14, 26, 45, 57]:   # 버팀 기둥
		p.rect(x, 22, 3, 40, P.STONE[1]); p.vline(x, 22, 40, P.STONE[0]); p.vline(x + 2, 22, 40, P.STONE[2]); p.rect(x - 1, 38, 5, 2, P.STONE[0]); p.rect(x - 1, 60, 5, 2, P.STONE[1])
	_lancet(p, 40, 84, 8, 28); _lancet(p, 100, 84, 8, 28); _lancet(p, 12, 82, 8, 26)
	_arch(p, 62, 124, 24, 38, P.PLUM); p.rect(28, 62, 18, 1, P.STONE[0]); p.rect(26, 63, 22, 2, P.STONE[1])
	for q in [[4, 33], [10, 35], [61, 42], [66, 44], [20, 40], [52, 30]]:
		p.circle(q[0], q[1] + 1, 2.4, P.GREEN[2], 1.8); p.circle(q[0] - 0.5, q[1] + 0.5, 1.4, P.GREEN[1], 1.0)
	p.rect(64, 58, 6, 4, P.STONE[1]); p.rect(68, 60, 5, 3, P.STONE[0])
	_cross(p, 73, 0)
	return p


func v_acell():   # 수도사의 작은 방
	var p = mk(28, 44)
	p.yard(1, 37, 26, 6, P.DSTONE)
	_chapel(p, 4, 6, 20, 35, P.PLUM)
	_lancet(p, 13, 54, 5, 16); _arch(p, 28, 82, 11, 26, P.LOG); _candle(p, 46, 86, 7)
	return p


func v_aarch():   # 무너진 아치 회랑
	var p = mk(40, 34)
	for x in [2, 18, 34]:
		p.rect(x, 12, 4, 21, P.STONE[1]); p.vline(x, 12, 21, P.STONE[0]); p.vline(x + 3, 12, 21, P.STONE[2]); p.rect(x - 1, 10, 6, 3, P.STONE[0]); p.rect(x - 1, 31, 6, 2, P.STONE[2])
	for cx in [12, 28]:
		for k in 24:
			var a: float = PI + PI * k / 23.0
			if cx == 28 and k > 8 and k < 16:
				continue
			p.rect(int(cx + cos(a) * 8) - 1, int(11 + sin(a) * 8) - 1, 3, 3, P.STONE[1] if k % 3 else P.STONE[0])
	p.rect(2, 2, 14, 3, P.STONE[0]); p.rect(2, 4, 12, 1, P.STONE[2]); p.circle(4, 11, 2, P.GREEN[1], 1.6); p.circle(20, 30, 2.4, P.GREEN[2], 1.6)
	return p


func v_atree():   # 마른 나무
	var p = mk(24, 38)
	for q in [[24, 74, 24, 40, 5], [24, 46, 12, 28, 3], [24, 42, 36, 22, 3], [12, 28, 6, 14, 2], [12, 28, 18, 12, 2], [36, 22, 42, 10, 2], [36, 22, 30, 8, 2], [24, 42, 24, 20, 2], [14, 30, 4, 28, 2], [35, 24, 44, 24, 2]]:
		p.n_line(q[0], q[1], q[2], q[3], Color("5d4a6a"), q[4]); p.n_line(q[0] - 1, q[1], q[2] - 1, q[3], Color("8a7498"), 1)
	p.circle(12, 37, 5, Color("3a3148"), 1.5)
	return p


func v_aangel():   # 두 손 모은 석상
	var p = mk(16, 32)
	p.rect(3, 26, 10, 5, P.STONE[2]); p.rect(3, 26, 10, 2, P.STONE[0]); p.poly([Vector2(5, 26), Vector2(6, 12), Vector2(10, 12), Vector2(11, 26)], P.STONE[1]); p.vline(6, 13, 13, P.STONE[0])
	p.circle(8, 9, 2.8, P.STONE[0], 3); p.poly([Vector2(5, 12), Vector2(0, 5), Vector2(1, 19), Vector2(5, 20)], PALE[1]); p.poly([Vector2(11, 12), Vector2(16, 5), Vector2(15, 19), Vector2(11, 20)], PALE[2]); p.rect(7, 14, 2, 4, P.STONE[0]); p.circle(8, 4.4, 2.6, P.GOLD, 0.9)
	return p


func v_acoffin():
	var p = mk(18, 9)
	p.poly([Vector2(1, 3), Vector2(4, 1), Vector2(16, 2), Vector2(17, 5), Vector2(16, 7), Vector2(4, 8), Vector2(1, 6)], P.WOOD[2]); p.poly([Vector2(2, 3), Vector2(4, 1.6), Vector2(15.5, 2.6), Vector2(16, 5), Vector2(4, 6), Vector2(2, 5)], P.WOOD[1]); p.rect(5, 3, 7, 1, P.GOLD); p.rect(7, 2, 1, 3, P.GOLD)
	return p


func v_agate():   # 쇠창살 문
	var p = mk(40, 34)
	for x in [2, 32]:
		p.rect(x, 8, 6, 25, P.STONE[1]); p.vline(x, 8, 25, P.STONE[0]); p.vline(x + 5, 8, 25, P.STONE[2]); p.rect(x - 1, 6, 8, 3, P.STONE[0]); p.circle(x + 3, 4, 2.4, SPIRIT, 2.6)
	for x in range(9, 32, 3):
		if x > 15 and x < 24:
			continue
		p.vline(x, 12, 20, IRON[2]); p.px(x, 11, IRON[0])
	p.rect(8, 15, 8, 1, IRON[1]); p.rect(24, 15, 8, 1, IRON[1]); p.rect(8, 27, 8, 1, IRON[1]); p.rect(24, 27, 8, 1, IRON[1])
	for k in 20:
		var a: float = PI + PI * k / 19.0
		p.rect(int(20 + cos(a) * 12), int(11 + sin(a) * 8), 1, 1, IRON[1])
	return p
