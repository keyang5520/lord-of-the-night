extends SceneTree
## 지하실 도트 그림 (2026-12-22 새 느낌: 진한 색 · 검은 보라 외곽선 · 큰 덩어리). 칸 하나 = 32px.
## godot --headless --path . --script res://tools/building_art/cellar.gd -- <출력 폴더 = assets/pixel/cellar>
## 어두운 데서도 빛나는 색 (불 · 달빛 · 물약)만 남긴 그림은 <출력 폴더>/lights 에 같이 나옴 (cellar_view.gd가 어둠 위에 덧그림)
## 그림마다 폭 = 발자리 폭, 아래 끝 = 발자리 아래 끝 (위로 솟은 만큼 더 높음)

var P: GDScript
const IRON := [Color("8f8aa6"), Color("5b5570"), Color("332c44")]
const BLOOD := [Color("f0505a"), Color("b81e38"), Color("6e1030")]
const FLOOR := [Color("7a7390"), Color("676080"), Color("534c6a"), Color("453e5a")]
const CLAY := [Color("d07a50"), Color("a0523c"), Color("5e2a2c")]
const BRICK := [Color("c8604a"), Color("9a3e3a"), Color("5a2230")]
const MINT := [Color("d8ffe0"), Color("7af0a8"), Color("2fa878")]
const GLOWS := ["fff6c8", "ffe27a", "ffb13b", "f0802e", "a8dcff", "4a8ad8", "c98cff", "8fb4f0", "7af0a8", "d8ffe0"]
const VELVET := [Color("b8304a"), Color("8a2040"), Color("561434")]


func _init() -> void:
	var a: PackedStringArray = OS.get_cmdline_user_args()
	P = load(get_script().resource_path.get_base_dir() + "/paint.gd")
	DirAccess.make_dir_recursive_absolute(a[0] + "/lights")
	for m in get_method_list():
		var n: String = String(m.name)
		if n.begins_with("t_") or n.begins_with("b_"):
			var p = call(n)
			if n.begins_with("b_"):
				p.outline()
				_edge(p)
			p.img.save_png(a[0] + "/" + n.substr(2) + ".png")
			var lit: Image = _lights(p)
			if lit != null:
				lit.save_png(a[0] + "/lights/" + n.substr(2) + ".png")
	quit()


## 빛나는 색만 남긴 그림 (없으면 null)
func _lights(p) -> Image:
	var out := Image.create(p.W, p.H, false, Image.FORMAT_RGBA8)
	var n: int = 0
	for y in p.H:
		for x in p.W:
			var c: Color = p.n_get(x, y)
			if c.a > 0.9 and GLOWS.has(c.to_html(false)):
				out.set_pixel(x, y, c)
				n += 1
	return out if n >= 4 else null


## 그림 가장자리에 꽉 찬 것도 테두리가 보이게
func _edge(p) -> void:
	for y in p.H:
		for x in [0, p.W - 1]:
			if p.n_get(x, y).a > 0.9:
				p.n_px(x, y, P.OUT)
	for x in p.W:
		if p.n_get(x, p.H - 1).a > 0.9:
			p.n_px(x, p.H - 1, P.OUT)


func mk(w: int, h: int):
	return P.new(w, h, 1)


# ── 바닥 · 벽 ──

## 돌 판석 32×32: 큰 돌 두 줄 (엇갈려 이어짐)
func _floor(kind: int):
	var p = mk(32, 32)
	p.n_rect(0, 0, 32, 32, FLOOR[1])
	for row in 2:
		var y: int = row * 16
		var cut: int = 31 if row == 0 else 15
		p.n_rect(0, y, 32, 1, FLOOR[0].lerp(FLOOR[1], 0.45))
		p.n_rect(0, y + 14, 32, 1, FLOOR[2])
		p.n_rect(0, y + 15, 32, 1, FLOOR[3])
		p.n_rect(cut, y, 1, 16, FLOOR[3])
		p.n_rect((cut + 1) % 32, y, 1, 14, FLOOR[0].lerp(FLOOR[1], 0.45))
	match kind:
		1:   # 금 간 돌
			p.n_line(6, 3, 10, 7, FLOOR[3]); p.n_line(10, 7, 9, 11, FLOOR[3]); p.n_line(10, 7, 15, 8, FLOOR[3])
		2:   # 어두운 돌 한 장
			p.n_rect(16, 17, 16, 12, FLOOR[1].lerp(FLOOR[2], 0.5)); p.n_rect(20, 21, 5, 1, FLOOR[2])
		3:   # 이끼
			for q in [Vector2i(2, 12), Vector2i(5, 14), Vector2i(0, 14)]:
				p.n_rect(q.x, q.y, 5, 2, P.GREEN[2])
			p.n_rect(3, 12, 3, 1, P.GREEN[1])
	return p


func t_floor0(): return _floor(0)
func t_floor1(): return _floor(1)
func t_floor2(): return _floor(2)
func t_floor3(): return _floor(3)


## 뒷벽 한 칸 32×64: 위 덮개 12 + 앞면 돌 52
func t_wall_back():
	var p = mk(32, 64)
	p.wall_stone(0, 12, 32, 52, [P.STONE[1], P.DSTONE[1], P.DSTONE[2]])
	p.n_rect(30, 12, 2, 52, P.DSTONE[1]); p.wall_stone(0, 12, 36, 52, [P.STONE[1], P.DSTONE[1], P.DSTONE[2]])
	p.n_rect(0, 56, 32, 8, P.DSTONE[2]); p.n_rect(0, 56, 32, 2, P.DSTONE[0]); p.n_rect(0, 62, 32, 2, P.OUT)
	_cap(p, 0, 0, 32, 12)
	p.n_rect(0, 11, 32, 2, P.OUT)
	return p


func _cap(p, x: int, y: int, w: int, h: int) -> void:
	p.n_rect(x, y, w, h, Color("2c2440"))
	p.n_rect(x, y + h / 2, w, 1, Color("231b34"))


## 옆벽 · 아래벽 윗면 32×32 (어두운 돌)
func t_wall_top():
	var p = mk(32, 32)
	p.n_rect(0, 0, 32, 32, Color("2c2440"))
	for r in 2:
		p.n_rect(0, r * 16 + 15, 32, 1, Color("1f182e"))
		p.n_rect(8 + r * 16, r * 16, 1, 16, Color("1f182e"))
		p.n_rect(10 + r * 16 - (16 if r else 0), r * 16 + 2, 6, 1, Color("3a3152"))
	return p


## 가운데 벽 끝 앞면 32×40 (무너진 자리 위)
func t_wall_end():
	var p = mk(32, 40)
	p.wall_stone(0, 0, 32, 40, [P.STONE[1], P.DSTONE[1], P.DSTONE[2]])
	p.n_rect(0, 0, 32, 2, P.OUT)
	p.n_rect(0, 34, 32, 6, P.DSTONE[2]); p.n_rect(0, 34, 32, 1, P.DSTONE[0]); p.n_rect(0, 39, 32, 1, P.OUT)
	return p


## 나무 받침 기둥 14×62 (뒷벽에 붙음)
func b_beam():
	var p = mk(16, 62)
	p.n_rect(3, 2, 10, 58, P.LOG[1]); p.n_rect(3, 2, 3, 58, P.LOG[0]); p.n_rect(11, 2, 2, 58, P.LOG[2])
	p.n_rect(1, 2, 14, 6, P.WOOD[1]); p.n_rect(1, 2, 14, 2, P.WOOD[0]); p.n_rect(1, 7, 14, 1, P.LOG[2])
	p.n_rect(3, 24, 10, 3, IRON[1]); p.n_rect(3, 24, 10, 1, IRON[0])
	p.n_rect(1, 54, 14, 7, P.STONE[2]); p.n_rect(1, 54, 14, 2, P.STONE[1])
	return p


## 벽 횃불 14×30
func b_torch():
	var p = mk(16, 30)
	p.n_rect(6, 16, 4, 11, P.WOOD[1]); p.n_rect(6, 16, 1, 11, P.WOOD[0]); p.n_rect(9, 16, 1, 11, P.WOOD[2])
	p.n_rect(3, 14, 10, 4, IRON[1]); p.n_rect(3, 14, 10, 1, IRON[0]); p.n_rect(5, 22, 6, 2, IRON[2])
	p.n_circle(8, 9.5, 5, P.FIRE[2]); p.n_poly([Vector2(4, 8), Vector2(7, 1), Vector2(12, 8)], P.FIRE[2])
	p.n_circle(8, 10.5, 3.4, P.FIRE[1]); p.n_poly([Vector2(6, 8), Vector2(8, 4), Vector2(10, 8)], P.FIRE[1])
	p.n_circle(8, 11.5, 2, P.FIRE[0])
	return p


## 초승달 깃발 24×42
func b_banner():
	var p = mk(26, 44)
	p.n_rect(1, 1, 24, 3, P.WOOD[1]); p.n_rect(1, 1, 24, 1, P.WOOD[0])
	p.n_rect(3, 4, 20, 30, VELVET[1]); p.n_rect(3, 4, 20, 2, VELVET[2])
	p.n_poly([Vector2(3, 34), Vector2(23, 34), Vector2(13, 42)], VELVET[1])
	p.n_rect(5, 6, 1, 28, P.GOLD.darkened(0.15)); p.n_rect(20, 6, 1, 28, P.GOLD.darkened(0.15))
	p.n_rect(9, 6, 2, 28, VELVET[0]); p.n_rect(16, 6, 1, 28, VELVET[2])
	p.moon(8, 12)
	p.n_rect(13, 23, 3, 4, VELVET[1])
	return p


# ── 계단 (발자리 64×64, 위 52 = 뒷벽의 문) ──
func b_stairs():
	var p = mk(64, 116)
	# 아치문 (바깥 달빛)
	p.n_rect(8, 14, 48, 50, P.STONE[1]); p.n_circle(32, 22, 24, P.STONE[1], 20.0)
	p.n_circle(32, 25, 18, P.OUT, 17.0); p.n_rect(14, 25, 36, 39, P.OUT)
	p.n_circle(32, 26, 16, Color("2a3f86"), 15.0); p.n_rect(16, 26, 32, 38, Color("2a3f86"))
	p.n_circle(32, 28, 11, Color("4a6cc0"), 12.0); p.n_rect(21, 28, 22, 36, Color("4a6cc0"))
	p.n_circle(32, 31, 6, Color("8fb4f0"), 8.0); p.n_rect(26, 31, 12, 33, Color("8fb4f0"))
	for q in [Vector2i(9, 32), Vector2i(9, 44), Vector2i(9, 56), Vector2i(51, 32), Vector2i(51, 44), Vector2i(51, 56)]:
		p.n_rect(q.x, q.y, 4, 1, P.STONE[2])
	for k in [Vector2(15, 11), Vector2(49, 11), Vector2(11, 21), Vector2(53, 21)]:
		p.n_line(int(k.x), int(k.y), int(k.x + (3 if k.x < 32 else -3)), int(k.y + 3), P.STONE[2])
	p.n_rect(28, 2, 8, 9, P.STONE[0]); p.n_rect(28, 9, 8, 2, P.STONE[2])
	# 계단 7단 (아래로 올수록 넓고 밝음)
	var y: int = 50
	for i in 7:
		var x0: int = 13 - i
		var w: int = 64 - x0 * 2
		var t: float = i / 6.0
		var top: Color = P.STONE[2].lerp(P.STONE[0], 0.35 + t * 0.55)
		p.n_rect(x0, y, w, 5, top); p.n_rect(x0, y, w, 1, top.lightened(0.25))
		p.n_rect(x0, y + 5, w, 4, P.STONE[2].lerp(P.STONE[1], t * 0.4)); p.n_rect(x0, y + 8, w, 1, P.DSTONE[2])
		# 붉은 길
		p.n_rect(20 - i, y, 24 + i * 2, 5, VELVET[0]); p.n_rect(20 - i, y + 5, 24 + i * 2, 4, VELVET[1]); p.n_rect(20 - i, y + 8, 24 + i * 2, 1, VELVET[2])
		p.n_rect(20 - i, y, 2, 8, P.GOLD.darkened(0.1)); p.n_rect(42 + i, y, 2, 8, P.GOLD.darkened(0.1))
		y += 9
	# 양옆 난간 돌
	for x in [0, 54]:
		p.n_rect(x, 62, 10, 51, P.STONE[2]); p.n_rect(x, 62, 10, 32, P.STONE[1]); p.n_rect(x, 62, 2, 32, P.STONE[0])
		p.n_rect(x, 94, 10, 1, P.OUT)
		for j in [101, 108]:
			p.n_rect(x, j, 10, 1, P.DSTONE[2])
		p.n_rect(x + (4 if j_odd(x) else 5), 95, 1, 6, P.DSTONE[2])
		p.n_rect(x + 3, 56, 4, 12, P.WHITE); p.n_rect(x + 6, 58, 1, 10, P.PLASTER[1])
		p.n_rect(x + 1, 67, 8, 2, P.GOLD.darkened(0.2))
		p.n_rect(x + 4, 51, 2, 5, P.FIRE[1]); p.n_rect(x + 4, 53, 2, 2, P.FIRE[0])
	return p


func j_odd(x: int) -> bool:
	return x % 4 == 0


# ── 감옥 (발자리 96×128): 뒤 / 앞을 따로 그려 갇힌 사람이 사이에 섬 ──
const JH: int = 44   # 창살 높이

func _bars(p, x0: int, y0: int, w: int, h: int, m: Array, gate: bool) -> void:
	for x in range(x0 + (9 if gate else 4), x0 + w - 3, 11 if gate else 8):
		p.n_rect(x, y0, 3, h, m[1]); p.n_rect(x, y0, 1, h, m[0]); p.n_rect(x + 2, y0, 1, h, m[2])
	for yy in [y0, y0 + h - 5]:
		p.n_rect(x0, yy, w, 5, m[1]); p.n_rect(x0, yy, w, 1, m[0]); p.n_rect(x0, yy + 4, w, 1, m[2])
	if gate:
		p.n_rect(x0, y0 + h / 2 - 1, w, 3, m[1]); p.n_rect(x0, y0 + h / 2 - 1, w, 1, m[0])


func b_jail_back():
	var p = mk(96, 128 + JH)
	# 안쪽 바닥 (어두운 돌 + 짚)
	p.n_rect(0, JH, 96, 128, Color("3a3350"))
	for r in range(0, 128, 16):
		p.n_rect(0, JH + r + 15, 96, 1, Color("2c2540"))
		for c in 3:
			p.n_rect(c * 32 + (15 if (r / 16) % 2 else 31), JH + r, 1, 16, Color("2c2540"))
	p.n_shade_rows(0, JH, 96, 12, 0.4)
	# 짚 침대
	p.n_rect(8, JH + 20, 38, 18, P.THATCH[2]); p.n_rect(6, JH + 23, 42, 12, P.THATCH[2])
	p.n_rect(8, JH + 20, 38, 13, P.THATCH[1]); p.n_rect(10, JH + 21, 34, 4, P.THATCH[0])
	for q in [Vector2i(12, 28), Vector2i(22, 30), Vector2i(32, 27), Vector2i(40, 30)]:
		p.n_line(q.x, JH + q.y, q.x + 5, JH + q.y - 3, P.THATCH[0])
	p.n_rect(10, JH + 17, 12, 8, P.PLASTER[1]); p.n_rect(10, JH + 17, 12, 3, P.WHITE); p.n_rect(10, JH + 24, 12, 1, P.PLASTER[2])
	# 흩어진 짚 · 그릇 · 양동이
	for q in [Vector2i(56, 62), Vector2i(20, 58), Vector2i(74, 48), Vector2i(34, 110), Vector2i(66, 114)]:
		p.n_line(q.x, JH + q.y, q.x + 6, JH + q.y - 2, P.THATCH[1])
	p.n_rect(74, JH + 19, 13, 13, P.WOOD[1]); p.n_rect(74, JH + 19, 3, 13, P.WOOD[0]); p.n_rect(84, JH + 19, 3, 13, P.WOOD[2])
	p.n_rect(74, JH + 23, 13, 2, IRON[2]); p.n_rect(75, JH + 18, 11, 3, P.WOOD[2])
	p._nbox(73, JH + 17, 15, 16, P.OUT)
	# 뒤 창살 + 위 테
	_bars(p, 0, 0, 96, JH + 4, [IRON[1], Color("463f5a"), Color("2a2338")], false)
	for x in [0, 91]:   # 옆 위 테 (뒤 → 앞)
		p.n_rect(x, 0, 5, 128, IRON[1]); p.n_rect(x, 0, 1, 128, IRON[0]); p.n_rect(x + 4, 0, 1, 128, IRON[2])
	return p


func b_jail_front():
	var p = mk(96, JH + 8)
	_bars(p, 0, 4, 96, JH + 4, IRON, true)
	for x in [0, 90]:   # 모서리 기둥 + 뾰족한 끝
		p.n_rect(x, 2, 6, JH + 6, IRON[1]); p.n_rect(x, 2, 2, JH + 6, IRON[0]); p.n_rect(x + 5, 2, 1, JH + 6, IRON[2])
		p.n_rect(x + 1, 0, 4, 2, P.GOLD.darkened(0.15))
	# 문짝 + 자물쇠
		p.n_rect(56, 22, 11, 11, P.OUT); p.n_rect(57, 23, 9, 9, P.GOLD.darkened(0.12)); p.n_rect(57, 23, 9, 2, P.GOLD); p.n_rect(57, 30, 9, 2, P.THATCH[2])
	p.n_rect(61, 26, 2, 4, P.OUT)
	return p


# ── 붉은 깔개 128×92 ──
func t_rug():
	var p = mk(128, 92)
	p.n_rect(2, 0, 124, 92, P.OUT); p.n_rect(3, 1, 122, 90, VELVET[1])
	p._nbox(6, 4, 116, 84, P.GOLD.darkened(0.12)); p._nbox(7, 5, 114, 82, P.GOLD.darkened(0.3))
	p._nbox(11, 9, 106, 74, VELVET[0])
	for x in range(3, 125, 4):
		p.n_rect(x, 0, 2, 1, P.THATCH[0]); p.n_rect(x, 90, 2, 2, P.THATCH[1])
	for q in [Vector2(18, 16), Vector2(110, 16), Vector2(18, 76), Vector2(110, 76)]:
		p.n_poly([q + Vector2(-5, 0), q + Vector2(0, -5), q + Vector2(5, 0), q + Vector2(0, 5)], P.GOLD.darkened(0.12))
		p.n_poly([q + Vector2(-2, 0), q + Vector2(0, -2), q + Vector2(2, 0), q + Vector2(0, 2)], VELVET[2])
	return p


# ── 연구대 = 미라벨의 관 뚜껑 책상 (발자리 96×64) ──
func b_desk():
	var p = mk(96, 88)
	# 다리 (X자 받침)
	for x in [14, 74]:
		p.n_line(x, 56, x + 8, 82, P.LOG[1], 4); p.n_line(x + 8, 56, x, 82, P.LOG[0], 4)
		p.n_rect(x - 3, 82, 18, 4, P.LOG[2]); p.n_rect(x - 3, 82, 18, 1, P.LOG[1])
	p.n_rect(20, 68, 58, 3, P.LOG[2])
	_lid(p)
	# 펼친 책
	p.n_rect(35, 37, 25, 13, P.OUT); p.n_rect(36, 37, 11, 11, P.WHITE); p.n_rect(48, 37, 11, 11, P.PLASTER[0]); p.n_rect(47, 37, 1, 12, P.PLASTER[2])
	p.n_rect(36, 48, 23, 1, P.PLASTER[2])
	for j in [39, 41, 43, 45]:
		p.n_rect(38, j, 7, 1, P.PLASTER[2]); p.n_rect(50, j, 7 if j != 45 else 4, 1, P.PLASTER[2])
	p.n_rect(50, 39, 3, 3, BLOOD[1])
	# 촛대 셋
	for q in [Vector2i(28, 14), Vector2i(33, 10), Vector2i(38, 14)]:
		p.n_rect(q.x - 1, q.y, 5, 10, P.OUT); p.n_rect(q.x, q.y, 3, 9, P.WHITE); p.n_rect(q.x + 2, q.y + 1, 1, 8, P.PLASTER[1])
		p.n_rect(q.x, q.y - 5, 3, 5, P.FIRE[1]); p.n_rect(q.x + 1, q.y - 6, 1, 5, P.FIRE[0])
	p.n_rect(27, 24, 15, 2, P.GOLD.darkened(0.1)); p.n_rect(33, 19, 3, 12, P.GOLD.darkened(0.2)); p.n_rect(30, 31, 9, 2, P.GOLD.darkened(0.3))
	# 책 더미
	var cols: Array = [P.SLATE, P.GREEN, P.PURPLE]
	for i in 3:
		var bx: int = 66 + (i % 2) * 2
		var by: int = 34 - i * 5
		p.n_rect(bx - 1, by - 1, 19, 6, P.OUT); p.n_rect(bx, by, 17, 4, cols[i][1]); p.n_rect(bx, by, 17, 1, cols[i][0]); p.n_rect(bx + 14, by + 1, 3, 2, P.WHITE)
	# 플라스크 · 깃펜
	_flask(p, 84, 43, 4, MINT)
	p.n_rect(65, 43, 6, 5, P.OUT); p.n_rect(66, 44, 4, 3, P.SLATE[2]); p.n_line(69, 43, 74, 34, P.WHITE, 1); p.n_line(70, 42, 75, 34, P.STONE[0], 1)
	return p


func _lid(p) -> void:
	# 관 뚜껑: 머리 쪽(왼쪽)이 넓은 여섯모, 옆면 두께 7
	var lid: Array = [Vector2(2, 32), Vector2(24, 20), Vector2(94, 26), Vector2(94, 50), Vector2(24, 58), Vector2(2, 46)]
	var side: Array = []
	for v in lid:
		side.append(v + Vector2(0, 7))
	p.n_poly(side, Color("3a1024"))
	p.n_poly([Vector2(2, 46), Vector2(24, 58), Vector2(94, 50), Vector2(94, 57), Vector2(24, 65), Vector2(2, 53)], Color("561434"))
	p.n_poly(lid, P.OUT)
	var inn: Array = [Vector2(3, 32.5), Vector2(24, 21), Vector2(93, 27), Vector2(93, 49), Vector2(24, 57), Vector2(3, 45.5)]
	p.n_poly(inn, P.GOLD.darkened(0.12))
	var inn2: Array = [Vector2(6, 34), Vector2(25, 24), Vector2(90, 29.5), Vector2(90, 46.5), Vector2(25, 54), Vector2(6, 44)]
	p.n_poly(inn2, Color("8a2040"))
	p.n_poly([Vector2(6, 34), Vector2(25, 24), Vector2(90, 29.5), Vector2(90, 33), Vector2(25, 28), Vector2(8, 37)], Color("b8304a"))
	p.n_line(24, 63, 93, 56, P.GOLD.darkened(0.3))
	# 관 뚜껑 초승달
	p.moon(12, 33); p.n_rect(17, 44, 3, 4, Color("8a2040"))


## 연출 「관과 책상」: 뚜껑만 (연구대와 같은 자리) · 닫힌 관 · 뚜껑 없는 관 · 천에 싼 관
func b_lid():
	var p = mk(96, 88)
	_lid(p)
	return p


func _coffin_body(open: bool):
	var p = mk(96, 64)
	p.n_poly([Vector2(2, 24), Vector2(24, 36), Vector2(94, 28), Vector2(94, 50), Vector2(24, 60), Vector2(2, 46)], Color("3a1024"))
	p.n_poly([Vector2(24, 36), Vector2(94, 28), Vector2(94, 50), Vector2(24, 60)], Color("561434"))
	p.n_line(24, 56, 93, 47, P.GOLD.darkened(0.3))
	if not open:
		var q = mk(96, 88)
		_lid(q)
		for y in 58:
			for x in 96:
				var c: Color = q.n_get(x, y + 18)
				if c.a > 0.5 and y < 44:
					p.n_px(x, y, c)
		return p
	p.n_poly([Vector2(2, 14), Vector2(24, 2), Vector2(94, 8), Vector2(94, 30), Vector2(24, 38), Vector2(2, 26)], P.GOLD.darkened(0.2))
	p.n_poly([Vector2(5, 15), Vector2(25, 5), Vector2(91, 10.5), Vector2(91, 28), Vector2(25, 35), Vector2(5, 25)], P.OUT)
	p.n_poly([Vector2(7, 20), Vector2(25, 11), Vector2(89, 15), Vector2(89, 27), Vector2(25, 34), Vector2(7, 25)], VELVET[1])
	p.n_rect(12, 17, 14, 9, P.WHITE); p.n_rect(12, 24, 14, 2, P.PLASTER[1])
	return p


func b_coffin(): return _coffin_body(false)
func b_coffin_open(): return _coffin_body(true)


func b_bundle():
	var p = mk(46, 20)
	p.n_rect(2, 4, 42, 13, P.PLASTER[1]); p.n_rect(4, 2, 38, 4, P.PLASTER[0]); p.n_rect(2, 14, 42, 4, P.PLASTER[2])
	for x in [11, 32]:
		p.n_rect(x, 2, 3, 16, P.WOOD[1]); p.n_rect(x, 2, 1, 16, P.WOOD[0])
	p.n_line(17, 8, 27, 11, P.PLASTER[2])
	return p


func _flask(p, cx: int, by: int, r: int, m: Array) -> void:
	p.n_circle(cx, by - r, r + 1, P.OUT); p.n_rect(cx - 2, by - r * 2 - 5, 4, 6, P.OUT)
	p.n_rect(cx - 1, by - r * 2 - 5, 2, 5, Color("c8dce8")); p.n_circle(cx, by - r, r, Color("c8dce8"))
	p.n_circle(cx, by - r + 1, r - 0.4, m[1], r - 1.0); p.n_rect(cx - r / 2 - 1, by - r - 1, 2, 2, m[0])
	p.n_rect(cx - 2, by - r * 2 - 6, 4, 2, P.WOOD[1])


# ── 무너진 벽 (발자리 32×64, 양옆으로 조금 넘침 → 폭 56) ──
func b_rubble():
	var p = mk(64, 104)
	# 벽돌이 쏟아진 더미: 뒤(위)에서 앞(아래)으로, 아래로 갈수록 넓게
	var rows: Array = [[27, 12, 1], [21, 22, 2], [15, 33, 3], [20, 43, 2], [9, 53, 3], [14, 64, 3], [4, 74, 4], [8, 85, 3]]
	p.n_poly([Vector2(32, 8), Vector2(46, 26), Vector2(60, 72), Vector2(60, 98), Vector2(4, 98), Vector2(4, 72), Vector2(18, 26)], P.DSTONE[2])
	for i in rows.size():
		var r: Array = rows[i]
		for k in r[2]:
			var h: int = P.hsh(k, i, 31)
			_block(p, r[0] + k * 14 + h % 5 - 2, r[1] + (h >> 3) % 5 - 2, 13 + (h >> 6) % 5, 10 + (h >> 9) % 4, (h >> 12) % 3 - 1)
		if i == 2:
			_beam_piece(p, 6, 50, 40, 22)
		if i == 5:
			_beam_piece(p, 20, 62, 50, 78)
	for q in [Vector2i(1, 97), Vector2i(56, 96), Vector2i(27, 99), Vector2i(1, 66)]:
		p.n_rect(q.x, q.y, 6, 4, P.STONE[2]); p.n_rect(q.x, q.y, 5, 2, P.STONE[1])
	return p


func _beam_piece(p, x0: int, y0: int, x1: int, y1: int) -> void:
	p.n_line(x0 - 1, y0 - 1, x1 - 1, y1 - 1, P.OUT, 9); p.n_line(x0, y0, x1, y1, P.LOG[2], 7); p.n_line(x0, y0, x1, y1, P.WOOD[1], 5); p.n_line(x0, y0, x1, y1, P.WOOD[0], 2)
	p.n_rect(x0 - 1, y0, 4, 6, P.PLASTER[1]); p.n_rect(x1 + 3, y1, 4, 6, P.PLASTER[1])


## 기운 돌덩이: 윗면 밝게 · 앞면 어둡게 (tilt = 옆으로 갈수록 내려가는 정도)
func _block(p, x: int, y: int, w: int, h: int, tilt: int) -> void:
	for i in range(-1, w + 1):
		var d: int = y + int(i * tilt * 0.3)
		p.n_rect(x + i, d - 1, 1, h + 2, P.OUT)
	for i in w:
		var d: int = y + int(i * tilt * 0.3)
		p.n_rect(x + i, d, 1, h, P.STONE[2])
		p.n_rect(x + i, d, 1, h / 2, P.STONE[1] if i > 1 else P.STONE[0]); p.n_rect(x + i, d, 1, 2, P.STONE[0])
		if i >= w - 2:
			p.n_rect(x + i, d + 2, 1, h - 2, P.DSTONE[1])


## 벽을 치운 자리 (양쪽 부서진 끝 · 바닥 부스러기) 32×64
func t_opened():
	var p = mk(32, 64)
	for q in [Vector2i(2, 58), Vector2i(22, 60), Vector2i(26, 55), Vector2i(5, 4), Vector2i(24, 6)]:
		p.n_rect(q.x - 1, q.y - 1, 7, 5, P.OUT); p.n_rect(q.x, q.y, 5, 3, P.STONE[2]); p.n_rect(q.x, q.y, 4, 1, P.STONE[0])
	return p


# ── 서가 (발자리 128×32) ──
func b_shelf():
	var p = mk(128, 76)
	p.n_rect(1, 4, 126, 70, P.LOG[2]); p.n_rect(1, 4, 126, 5, P.WOOD[1]); p.n_rect(1, 4, 126, 2, P.WOOD[0])
	p.n_rect(0, 1, 128, 4, P.WOOD[1]); p.n_rect(0, 1, 128, 1, P.WOOD[0])
	var cols: Array = [P.RED, P.SLATE, P.GREEN, P.PURPLE, P.THATCH, P.TEAL, P.PLUM]
	for bay in 3:
		var bx: int = 5 + bay * 41
		for sh in 3:
			var by: int = 11 + sh * 20
			p.n_rect(bx, by, 36, 17, P.OUT)
			var x: int = bx + 1
			var kind: int = (bay * 3 + sh) % 9
			var stop: int = bx + 35 if not kind in [1, 5, 6] else bx + 18
			while x < stop:
				var h: int = P.hsh(x, sh, 5)
				var w: int = 3 + h % 3
				var hh: int = 11 + (h >> 4) % 5
				var m: Array = cols[(h >> 7) % cols.size()]
				w = mini(w, stop - x)
				p.n_rect(x, by + 17 - hh, w, hh, m[1]); p.n_rect(x, by + 17 - hh, 1, hh, m[0]); p.n_rect(x, by + 17 - hh + 2, w, 1, P.GOLD.darkened(0.1))
				if w >= 4:
					p.n_rect(x + w - 1, by + 17 - hh, 1, hh, m[2])
				x += w
			if kind == 1:     # 해골
				p.n_circle(bx + 26, by + 9, 6, P.WHITE); p.n_rect(bx + 23, by + 13, 7, 4, P.PLASTER[0])
				p.n_rect(bx + 23, by + 8, 2, 3, P.OUT); p.n_rect(bx + 27, by + 8, 2, 3, P.OUT); p.n_rect(bx + 25, by + 14, 1, 3, P.OUT); p.n_rect(bx + 27, by + 14, 1, 3, P.OUT)
			elif kind == 5:   # 물약 셋
				_flask(p, bx + 23, by + 17, 3, BLOOD); _flask(p, bx + 31, by + 17, 3, MINT)
			elif kind == 6:   # 두루마리 + 등불
				for k in 2:
					p.n_rect(bx + 20, by + 12 - k * 5, 14, 5, P.PLASTER[0]); p.n_rect(bx + 20, by + 16 - k * 5, 14, 1, P.PLASTER[2]); p.n_rect(bx + 26, by + 12 - k * 5, 2, 5, P.RED[1])
			p.n_rect(bx - 1, by + 17, 38, 3, P.WOOD[1]); p.n_rect(bx - 1, by + 17, 38, 1, P.WOOD[0])
	for x in [1, 42, 83, 123]:
		p.n_rect(x, 6, 4, 68, P.WOOD[1]); p.n_rect(x, 6, 1, 68, P.WOOD[0]); p.n_rect(x + 3, 6, 1, 68, P.WOOD[2])
	p.n_rect(1, 71, 126, 3, P.WOOD[2])
	return p


# ── 두 번째 작업대 (발자리 64×64) ──
func b_bench():
	var p = mk(64, 84)
	for x in [4, 54]:
		p.n_rect(x, 50, 6, 32, P.LOG[1]); p.n_rect(x, 50, 2, 32, P.LOG[0])
	p.n_rect(8, 70, 48, 4, P.LOG[1]); p.n_rect(8, 70, 48, 1, P.LOG[0])
	_box_crate(p, 14, 58, 14, 12)
	p.n_rect(34, 60, 16, 10, IRON[1]); p.n_rect(34, 60, 16, 2, IRON[0]); p.n_rect(41, 63, 3, 3, P.GOLD)
	p._nbox(33, 59, 18, 12, P.OUT)
	p.n_rect(1, 34, 62, 18, P.WOOD[1]); p.n_rect(1, 34, 62, 2, P.WOOD[0]); p.n_rect(1, 40, 62, 1, P.WOOD[2]); p.n_rect(1, 46, 62, 1, P.WOOD[2])
	p.n_rect(1, 51, 62, 6, P.WOOD[2]); p.n_rect(1, 51, 62, 1, P.OUT)
	# 증류기: 불 → 큰 유리 → 굽은 관 → 받는 병
	p.n_rect(8, 40, 14, 3, IRON[2]); p.n_rect(9, 35, 2, 6, IRON[2]); p.n_rect(19, 35, 2, 6, IRON[2])
	p.n_rect(12, 36, 6, 5, P.FIRE[1]); p.n_rect(14, 37, 2, 4, P.FIRE[0])
	p.n_circle(15, 26, 10, P.OUT); p.n_circle(15, 26, 9, Color("c8dce8")); p.n_circle(15, 28, 8, MINT[2], 6.5); p.n_circle(14, 27, 6, MINT[1], 4.0)
	p.n_rect(9, 21, 3, 4, P.WHITE); p.n_rect(16, 26, 2, 2, MINT[0]); p.n_rect(12, 29, 2, 2, MINT[0])
	p.n_rect(12, 6, 6, 12, P.OUT); p.n_rect(13, 6, 4, 13, Color("c8dce8"))
	p.n_line(15, 5, 36, 12, P.OUT, 4); p.n_line(15, 6, 36, 13, Color("c8dce8"), 2); p.n_line(37, 13, 37, 24, P.OUT, 4); p.n_line(38, 13, 38, 25, Color("c8dce8"), 2)
	_flask(p, 39, 43, 6, MINT)
	p.n_rect(50, 26, 9, 14, P.OUT); p.n_rect(51, 27, 7, 12, BLOOD[1]); p.n_rect(51, 27, 2, 12, BLOOD[0]); p.n_rect(50, 24, 9, 3, P.WOOD[1])
	return p


func _box_crate(p, x: int, y: int, w: int, h: int) -> void:
	p.n_rect(x, y, w, h, P.WOOD[1]); p.n_rect(x, y, w, 2, P.WOOD[0]); p.n_rect(x, y + h - 2, w, 2, P.WOOD[2]); p.n_rect(x, y + h / 2, w, 1, P.WOOD[2])
	p._nbox(x - 1, y - 1, w + 2, h + 2, P.OUT)


# ── 피 항아리 1 → 큰 항아리 둘 2 → 피의 저수조 3 (발자리 64×64) ──
func _urn(p, cx: float, by: float, r: float) -> void:
	p.n_circle(cx, by - r, r + 1, P.OUT, r + 1); p.n_rect(int(cx - r * 0.55), int(by - 3), int(r * 1.1), 4, P.OUT)
	p.n_circle(cx, by - r, r, CLAY[2]); p.n_circle(cx - r * 0.12, by - r - 1, r * 0.86, CLAY[1]); p.n_circle(cx - r * 0.38, by - r * 1.3, r * 0.34, CLAY[0])
	var ny: int = int(by - r * 2 - 5)
	var nw: int = int(r * 1.1)
	p.n_rect(int(cx) - nw / 2 - 1, ny, nw + 2, 9, P.OUT); p.n_rect(int(cx) - nw / 2, ny, nw, 8, CLAY[1]); p.n_rect(int(cx) - nw / 2, ny, 3, 8, CLAY[0])
	p.n_circle(cx, ny, nw * 0.72 + 1, P.OUT, 5.0); p.n_circle(cx, ny, nw * 0.72, CLAY[0], 4.0); p.n_circle(cx, ny, nw * 0.55, BLOOD[2], 3.0); p.n_circle(cx, ny + 0.6, nw * 0.45, BLOOD[1], 2.0)
	p.n_rect(int(cx) - 3, ny - 1, 3, 1, BLOOD[0])
	# 금띠 + 핏방울 표시
	var hw: int = int(r * 0.93)
	p.n_rect(int(cx) - hw, int(by - r * 1.45), hw * 2, 2, P.GOLD.darkened(0.15))
	_drop(p, int(cx), int(by - r * 0.95))


func _drop(p, x: int, y: int) -> void:
	p.n_rect(x, y - 3, 1, 2, BLOOD[0]); p.n_rect(x - 1, y - 1, 3, 2, BLOOD[0]); p.n_rect(x - 2, y + 1, 5, 3, BLOOD[0]); p.n_rect(x - 1, y + 4, 3, 1, BLOOD[0]); p.n_rect(x + 1, y + 1, 1, 2, P.WHITE)


func b_jar1():
	var p = mk(64, 72)
	p.n_rect(16, 58, 34, 10, P.STONE[2]); p.n_rect(16, 58, 34, 4, P.STONE[1]); p.n_rect(16, 58, 34, 1, P.STONE[0])
	_urn(p, 33, 62, 17)
	return p


func b_jar2():
	var p = mk(64, 80)
	p.n_rect(2, 64, 60, 12, P.STONE[2]); p.n_rect(2, 64, 60, 5, P.STONE[1]); p.n_rect(2, 64, 60, 1, P.STONE[0])
	_urn(p, 45, 66, 17); _urn(p, 17, 72, 15.5)
	return p


func b_jar3(): return _cistern(0)
func b_jar3_b(): return _cistern(4)


## 피의 저수조 (wave = 물결이 옆으로 밀린 칸)
func _cistern(wave: int):
	var p = mk(64, 92)
	# 뒷벽 + 사자 대신 박쥐 머리 샘
	p.wall_stone(12, 8, 40, 44, P.STONE); p.n_rect(9, 4, 46, 6, P.STONE[0]); p.n_rect(9, 9, 46, 2, P.STONE[2])
	p.n_poly([Vector2(20, 4), Vector2(32, -4), Vector2(44, 4)], P.STONE[1])
	p.n_circle(32, 22, 8, P.OUT); p.n_circle(32, 22, 7, P.DSTONE[1])
	p.n_poly([Vector2(23, 10), Vector2(30, 16), Vector2(25, 21)], P.DSTONE[0]); p.n_poly([Vector2(41, 10), Vector2(34, 16), Vector2(39, 21)], P.DSTONE[0])
	p.n_rect(27, 20, 3, 2, P.LIT2); p.n_rect(34, 20, 3, 2, P.LIT2); p.n_rect(29, 26, 6, 3, P.OUT)
	p.n_rect(29, 28, 6, 26, BLOOD[1]); p.n_rect(30, 28, 2, 26, BLOOD[0])
	# 수조
	p.n_rect(1, 50, 62, 40, P.STONE[2]); p.n_rect(1, 50, 62, 30, P.STONE[1]); p.n_rect(1, 50, 62, 2, P.STONE[0])
	p.n_rect(7, 55, 50, 21, P.OUT); p.n_rect(8, 57, 48, 18, BLOOD[2]); p.n_rect(8, 59, 48, 16, BLOOD[1])
	p.n_rect(24, 58, 16, 3, BLOOD[0]); p.n_rect(12 + wave, 64, 9, 1, BLOOD[0]); p.n_rect(36 - wave, 68, 13, 1, BLOOD[0]); p.n_rect(20 + wave, 71, 6, 1, BLOOD[0])
	p.n_rect(1, 80, 62, 1, P.OUT); p.n_rect(1, 80, 62, 2, P.STONE[2])
	for x in [16, 32, 48]:
		p.n_rect(x, 82, 1, 8, P.DSTONE[2])
	p.n_rect(27, 80, 11, 9, P.GOLD.darkened(0.15)); p._nbox(26, 79, 13, 11, P.OUT); p.n_rect(32, 81, 1, 2, BLOOD[1]); p.n_rect(31, 83, 3, 3, BLOOD[1])
	return p


# ── 피의 제단 1 → 붉은 제단 2 → 밤의 제단 3 (발자리 64×64) ──
func _candle(p, x: int, y: int, h: int, purple: bool = false) -> void:
	p.n_rect(x - 1, y - h - 1, 5, h + 2, P.OUT); p.n_rect(x, y - h, 3, h, P.WHITE); p.n_rect(x + 2, y - h, 1, h, P.PLASTER[1])
	p.n_rect(x, y - h - 5, 3, 4, Color("c98cff") if purple else P.FIRE[1]); p.n_rect(x + 1, y - h - 6, 1, 4, P.FIRE[0])


func _altar(level: int):
	var p = mk(64, 104)
	var m: Array = [P.STONE, [Color("c8505a"), Color("96283e"), Color("541430")], [Color("7a62b8"), Color("4e3a8a"), Color("2a1c56")]][level - 1]
	var cy: int = 56
	if level == 3:    # 뒤 돌 병풍 + 큰 초승달
		p.n_rect(10, 26, 44, 40, m[2]); p.n_circle(32, 28, 22, m[2], 22.0); p.n_circle(32, 29, 19, m[1], 19.0); p.n_rect(13, 29, 38, 36, m[1])
		for yy in 26:
			for xx in 26:
				var a: float = Vector2(xx - 12.5, yy - 12.5).length()
				var b: float = Vector2(xx - 17.5, yy - 8.5).length()
				if a <= 12.0 and b > 10.0:
					p.n_px(19 + xx, 15 + yy, P.LIT if xx < 8 else P.GOLD)
		for q in [Vector2i(39, 20), Vector2i(43, 30), Vector2i(36, 28)]:
			p.n_rect(q.x, q.y, 2, 2, P.WHITE)
	elif level == 2:  # 뒤 뾰족한 돌기둥 둘
		for x in [5, 50]:
			p.n_rect(x, 38, 9, 40, m[1]); p.n_rect(x, 38, 3, 40, m[0]); p.n_poly([Vector2(x, 38), Vector2(x + 4.5, 26), Vector2(x + 9, 38)], m[0]); p.n_rect(x, 48, 9, 2, P.GOLD.darkened(0.15))
	# 받침 두 단
	p.n_rect(0, 90, 64, 12, m[2]); p.n_rect(0, 86, 64, 8, m[1]); p.n_rect(0, 86, 64, 2, m[0]); p.n_rect(0, 94, 64, 1, P.OUT)
	# 몸돌 + 윗판
	p.n_rect(9, 66, 46, 22, m[2]); p.n_rect(9, 66, 46, 14, m[1].lerp(m[2], 0.4)); p.n_rect(9, 86, 46, 1, P.OUT)
	p.n_rect(5, cy, 54, 12, m[1]); p.n_rect(5, cy, 54, 2, m[0]); p.n_rect(5, cy + 11, 54, 1, P.OUT)
	# 붉은 천 + 달
	p.n_rect(23, cy, 18, 26, P.OUT); p.n_rect(24, cy, 16, 25, VELVET[1]); p.n_rect(24, cy, 3, 25, VELVET[0]); p.n_rect(24, cy + 22, 16, 1, P.GOLD.darkened(0.1))
	_drop(p, 32, cy + 15)
	# 금 피 그릇
	p.n_circle(32, cy - 4, 13, P.OUT, 8.0); p.n_circle(32, cy - 4, 12, P.GOLD.darkened(0.2), 7.0); p.n_circle(32, cy - 6, 12, P.GOLD, 4.6); p.n_circle(32, cy - 6, 10, BLOOD[2], 3.6); p.n_circle(32, cy - 5.4, 8.6, BLOOD[1], 2.6)
	p.n_rect(26, cy - 7, 5, 1, BLOOD[0]); p.n_rect(28, cy + 3, 9, 3, P.GOLD.darkened(0.25))
	_candle(p, 9, cy + 6, 11, level == 3); _candle(p, 52, cy + 6, 11, level == 3)
	if level >= 2:
		_candle(p, 2, 92, 9, level == 3); _candle(p, 59, 92, 9, level == 3)
	if level >= 3:
		_candle(p, 15, cy + 4, 7, true); _candle(p, 46, cy + 4, 7, true)
	return p


func b_altar1(): return _altar(1)
func b_altar2(): return _altar(2)
func b_altar3(): return _altar(3)


# ── 소각로 1 → 깊은 소각로 2 → 잿빛 화로 3 (발자리 64×64) ──
func _furnace(level: int, frame: int = 0):
	var p = mk(64, 116)
	var m: Array = BRICK if level < 3 else [Color("a8a4b8"), Color("76708a"), Color("423a56")]
	var f: Array = P.FIRE if level < 3 else [Color("ffffff"), Color("a8dcff"), Color("4a8ad8")]
	var cw: int = [16, 20, 22][level - 1]
	# 굴뚝 (아래에서 위 20줄을 잘라 낮춤)
	p.wall_stone(32 - cw / 2, 8, cw, 44, m); p.n_rect(29 - cw / 2, 4, cw + 6, 6, P.STONE[1]); p.n_rect(29 - cw / 2, 4, cw + 6, 2, P.STONE[0]); p.n_rect(29 - cw / 2, 9, cw + 6, 1, P.OUT)
	if level >= 2:
		p.n_rect(31 - cw / 2, 28, cw + 2, 3, IRON[1]); p.n_rect(31 - cw / 2, 28, cw + 2, 1, IRON[0])
	# 몸: 둥근 어깨
	p.n_circle(32, 56, 29, m[2], 18.0); p.wall_stone(3, 54, 58, 52, m)
	for y in range(38, 56):
		var half: int = int(29.0 * sqrt(maxf(0.0, 1.0 - pow((56.0 - y) / 18.0, 2))))
		for x in range(32 - half, 32 + half):
			p.n_px(x, y, m[2] if (y % 7 == 6 or (x + (y / 7 % 2) * 6) % 12 == 11) else (m[0] if y < 42 else m[1]))
	p.n_rect(1, 104, 62, 10, P.STONE[2]); p.n_rect(1, 104, 62, 4, P.STONE[1]); p.n_rect(1, 104, 62, 1, P.STONE[0])
	# 아궁이
	p.n_circle(32, 76, 21, P.STONE[2], 19.0); p.n_rect(11, 76, 42, 28, P.STONE[2])
	p.n_circle(32, 76, 20, P.STONE[1], 18.0); p.n_rect(12, 76, 40, 27, P.STONE[1])
	p.n_circle(32, 77, 16, P.OUT, 14.0); p.n_rect(16, 77, 32, 27, P.OUT)
	var fl: Array = [[24, 16], [32, 22], [40, 15]] if level > 1 else [[27, 14], [37, 17]]
	if frame == 1:   # 불꽃 흔들림
		for q in fl:
			q[1] = 31 - q[1] if level == 1 else 36 - q[1]
	for q in fl:
		var h: float = q[1]
		p.n_circle(q[0], 96, 7, f[2]); p.n_poly([Vector2(q[0] - 6, 95), Vector2(q[0] + 1, 98 - h * 1.35), Vector2(q[0] + 6, 95)], f[2])
	for q in fl:
		var h: float = q[1]
		p.n_circle(q[0], 97, 4.6, f[1]); p.n_poly([Vector2(q[0] - 4, 96), Vector2(q[0], 99 - h), Vector2(q[0] + 4, 96)], f[1]); p.n_circle(q[0], 98.5, 2.6, f[0])
	p.n_rect(16, 100, 32, 4, IRON[2])
	for x in range(18, 48, 6):
		p.n_rect(x, 90, 2, 13, IRON[1])
	p.n_rect(16, 90, 32, 2, IRON[1]); p.n_rect(16, 90, 32, 1, IRON[0])
	if level >= 2:   # 쇠띠 + 옆 삽
		p.n_rect(3, 60, 8, 3, IRON[1]); p.n_rect(53, 60, 8, 3, IRON[1])
	if level == 3:   # 재 무더기 + 초승달
		p.moon(26, 42); p.n_rect(31, 53, 3, 5, m[1])
		p.n_circle(53, 108, 8, P.OUT, 5.0); p.n_circle(53, 108, 7, P.STONE[0], 4.0)
	var q = mk(64, 98)
	q.img.blit_rect(p.img, Rect2i(0, 0, 64, 20), Vector2i.ZERO)
	q.img.blit_rect(p.img, Rect2i(0, 38, 64, 78), Vector2i(0, 20))
	return q


func b_ash1(): return _furnace(1)
func b_ash2(): return _furnace(2)
func b_ash3(): return _furnace(3)
func b_ash1_b(): return _furnace(1, 1)
func b_ash2_b(): return _furnace(2, 1)
func b_ash3_b(): return _furnace(3, 1)


# ── 꾸미기: 약용 포도주 (겉으로 내세운 핑계) ──
func b_wine():
	var p = mk(64, 58)
	for q in [Vector2(16, 42), Vector2(47, 42), Vector2(32, 18)]:
		p.n_circle(q.x, q.y, 15, P.OUT); p.n_circle(q.x, q.y, 14, P.WOOD[2]); p.n_circle(q.x, q.y, 12.4, IRON[1]); p.n_circle(q.x, q.y, 11, P.WOOD[1])
		for dx in [-6, 0, 6]:
			p.n_rect(int(q.x) + dx, int(q.y) - 9, 1, 18, P.WOOD[2])
		p.n_rect(int(q.x) - 5, int(q.y) - 9, 4, 2, P.WOOD[0])
		p.n_rect(int(q.x) - 2, int(q.y) + 2, 4, 4, P.GOLD.darkened(0.15)); p.n_rect(int(q.x) - 1, int(q.y) + 6, 2, 3, P.OUT)
	return p


func b_crates():
	var p = mk(50, 52)
	_box_crate(p, 2, 24, 24, 24); _box_crate(p, 28, 30, 18, 18); _box_crate(p, 8, 4, 18, 18)
	p.n_rect(8, 4, 18, 5, P.THATCH[1]); p.n_rect(11, 1, 4, 6, P.GREEN[1]); p.n_rect(12, 0, 2, 3, P.OUT); p.n_rect(18, 2, 4, 6, P.RED[1])
	return p


# ── 연출 「관과 책상」의 영지 장면: 미라벨의 마차 (128×70, 오른쪽을 봄. 왼쪽 끝 = 뒷문) ──
func _wheel(p, cx: int, cy: int, r: int) -> void:
	p.n_circle(cx, cy, r, P.OUT); p.n_circle(cx, cy, r - 1, P.LOG[1]); p.n_circle(cx, cy, r - 3, P.OUT)
	for k in 4:
		var d := Vector2.from_angle(k * PI / 4.0) * (r - 2)
		p.n_line(int(cx - d.x), int(cy - d.y), int(cx + d.x), int(cy + d.y), P.WOOD[1])
	p.n_circle(cx, cy, 2.5, P.GOLD.darkened(0.15))


func b_cart():
	var p = mk(128, 70)
	var m: Array = [Color("5a4a82"), Color("3c2f60"), Color("251b40")]
	# 말 (끄는 쪽)
	var h: Array = [Color("6a5a72"), Color("483a50"), Color("2c2236")]
	p.n_poly([Vector2(75, 32), Vector2(70, 38), Vector2(69, 52), Vector2(73, 52), Vector2(77, 40)], h[2])   # 꼬리
	for q in [[78, h[2]], [98, h[2]], [82, h[1]], [102, h[1]]]:
		p.n_rect(q[0], 44, 5, 20, q[1]); p.n_rect(q[0], 62, 6, 5, P.OUT); p.n_rect(q[0], 58, 5, 2, P.STONE[1])
	p.n_circle(91, 39, 17, h[1], 10.0); p.n_circle(88, 36, 13, h[0], 5.0); p.n_circle(92, 40, 15, h[1], 6.0)
	p.n_poly([Vector2(98, 36), Vector2(107, 14), Vector2(116, 18), Vector2(108, 42)], h[1])
	p.n_poly([Vector2(105, 14), Vector2(114, 11), Vector2(125, 22), Vector2(123, 28), Vector2(112, 24)], h[1])
	p.n_poly([Vector2(107, 14), Vector2(114, 12), Vector2(122, 20), Vector2(112, 18)], h[0])
	p.n_rect(107, 7, 3, 7, h[1]); p.n_rect(112, 8, 3, 6, h[0])
	p.n_poly([Vector2(97, 34), Vector2(104, 10), Vector2(108, 12), Vector2(102, 36)], h[2])   # 갈기
	p.n_rect(114, 17, 2, 3, P.OUT); p.n_rect(121, 24, 2, 2, P.OUT)
	p.n_line(110, 23, 117, 13, P.RED[1], 1); p.n_line(118, 25, 120, 17, P.RED[1], 1)
	p.n_rect(96, 30, 4, 18, P.RED[1]); p.n_rect(96, 30, 1, 18, P.RED[0]); p.n_rect(96, 38, 4, 2, P.GOLD.darkened(0.1))
	p.n_line(60, 44, 97, 40, P.WOOD[1], 2); p.n_line(68, 26, 111, 24, P.WOOD[2], 1)
	# 마부 자리
	p.n_rect(56, 36, 15, 4, P.WOOD[1]); p.n_rect(56, 36, 15, 1, P.WOOD[0]); p.n_rect(58, 28, 3, 9, VELVET[1]); p.n_rect(66, 40, 3, 12, P.WOOD[2])
	# 몸 (검은 보라 · 금테)
	p.n_poly([Vector2(4, 16), Vector2(58, 16), Vector2(58, 44), Vector2(52, 53), Vector2(10, 53), Vector2(4, 44)], m[1])
	p.n_rect(4, 16, 54, 3, m[2]); p.n_rect(6, 20, 1, 23, m[0])
	p.n_rect(4, 41, 54, 2, P.GOLD.darkened(0.15))
	p.n_poly([Vector2(0, 16), Vector2(8, 7), Vector2(54, 7), Vector2(62, 16)], m[2]); p.n_poly([Vector2(4, 13), Vector2(9, 8), Vector2(53, 8), Vector2(56, 11)], m[1])
	p.n_rect(0, 15, 62, 2, P.GOLD.darkened(0.15)); p.n_rect(28, 3, 6, 4, P.GOLD.darkened(0.15)); p.n_rect(30, 1, 2, 3, P.GOLD)
	# 문 + 초승달, 양옆 창 (안쪽 커튼)
	p.n_rect(22, 20, 18, 32, P.OUT); p.n_rect(23, 21, 16, 30, m[1]); p.n_rect(23, 21, 2, 30, m[0]); p.moon(26, 25); p.n_rect(31, 36, 3, 5, m[1]); p.n_rect(35, 40, 2, 3, P.GOLD)
	for x in [9, 44]:
		p.n_rect(x, 22, 10, 13, P.OUT); p.n_rect(x + 1, 23, 8, 11, VELVET[1]); p.n_rect(x + 1, 23, 2, 11, VELVET[0]); p.n_rect(x + 5, 23, 1, 11, VELVET[2]); p.n_rect(x + 1, 23, 8, 2, P.GOLD.darkened(0.2))
	# 등불
	p.n_rect(59, 20, 5, 9, P.OUT); p.n_rect(60, 21, 3, 6, P.LIT2); p.n_rect(60, 22, 2, 3, P.LIT)
	p.n_rect(6, 53, 50, 3, P.LOG[1]); p.n_rect(6, 53, 50, 1, P.LOG[0])
	_wheel(p, 14, 58, 11); _wheel(p, 50, 60, 9)
	return p
