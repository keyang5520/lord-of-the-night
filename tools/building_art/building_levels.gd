extends "buildings.gd"
## 건물 단계 그림 (2 · 3레벨): godot --headless --script building_levels.gd -- <출력 폴더> <id_2 id_3 ...>
## 함수 이름 b_<건물>_<레벨> = 파일 이름. 폭은 1레벨과 같고 위로만 높아짐 (바닥 아래 끝을 맞춰 그리므로 칸은 그대로).
## 마당 · 화덕처럼 일하는 사람과 맞는 자리는 _base()로 1레벨 그림을 아래에 깔고 위만 새로 그림.

const CLR := Color(0, 0, 0, 0)
const BRONZE := Color("b8742e")
const MANA := Color("6ec6ff")
const ACID := Color("7cf0a0")


## 1레벨 그림을 아래에 붙이고 위로 add만큼 (예전 단위) 빈 자리를 더한 새 그림
func _base(id: String, add: int):
	var b = call("b_" + id)
	var p = mk(b.W / b.S, b.H / b.S + add)
	p.img.blit_rect(b.img, Rect2i(0, 0, b.W, b.H), Vector2i(0, add * b.S))
	return p


## 지붕창: 가운데 cx · 꼭대기 y (예전 단위), 지붕 색 m
func _dormer(p, cx: float, y: int, m: Array, face: Array = []) -> void:
	var f: Array = P.PLASTER if face.is_empty() else face
	var X: int = int(cx * 2)
	var Y: int = y * 2
	p.n_rect(X - 6, Y + 8, 13, 13, m[2]); p.n_rect(X - 5, Y + 8, 11, 13, f[1]); p.n_rect(X - 5, Y + 8, 2, 13, f[0])
	p.n_poly([Vector2(X, Y), Vector2(X + 1, Y), Vector2(X + 10, Y + 10), Vector2(X - 9, Y + 10)], m[2])
	p.n_line(X, Y + 1, X - 8, Y + 9, m[0].lightened(0.25), 2); p.n_line(X, Y + 1, X + 7, Y + 9, m[0], 2)
	p.n_rect(X - 3, Y + 10, 7, 9, P.DARK); p.n_rect(X - 2, Y + 11, 5, 7, P.LIT2); p.n_rect(X - 2, Y + 11, 5, 3, P.LIT); p.n_rect(X, Y + 11, 1, 7, P.WOOD[2])


## 금빛 꼭대기 장식: 가운데 cx, 지붕 꼭대기 y
func _finial(p, cx: float, y: int) -> void:
	var X: int = int(cx * 2)
	p.n_rect(X, y * 2 - 6, 2, 8, P.THATCH[2]); p.n_circle(X + 1, y * 2 - 7, 2.5, P.GOLD)


## 줄무늬 차양: x, y, 폭 w, 높이 4
func _awning(p, x: int, y: int, w: int, m: Array) -> void:
	p.rect(x, y, w, 4, P.WHITE)
	for i in range(0, w, 4):
		p.rect(x + i, y, 2, 4, m[1])
	p.n_rect(x * 2, y * 2, w * 2, 2, m[2]); p.n_rect(x * 2, y * 2 + 8, w * 2, 1, P.DARK)


## 큰 아치 창 (불 켜진)
func _arch(p, x: int, y: int, w: int, h: int) -> void:
	var X: int = x * 2
	var Y: int = y * 2
	var ww: int = w * 2
	var hh: int = h * 2
	p.n_rect(X - 1, Y + 1, ww + 2, hh, P.DARK); p.n_rect(X + 1, Y - 1, ww - 2, 2, P.DARK)
	p.n_rect(X, Y + 2, ww, hh - 2, P.LIT2); p.n_rect(X + 1, Y, ww - 2, 2, P.LIT); p.n_rect(X, Y + 2, ww, hh / 3, P.LIT)
	p.n_rect(X + ww / 2 - 1, Y, 2, hh, P.WOOD[2]); p.n_rect(X, Y + hh / 2, ww, 1, P.WOOD[2])
	p.n_rect(X - 2, Y + hh, ww + 4, 2, P.STONE[0])


## 금빛 띠 (쇠 장식)
func _band(p, x: int, y: int, w: int, c: Color = Color("ffd75e")) -> void:
	p.n_rect(x * 2, y * 2, w * 2, 2, c); p.n_rect(x * 2, y * 2 + 2, w * 2, 1, P.WOOD[2])




## 돌 흉벽: x, y, 폭 w
func _battlement(p, x: int, y: int, w: int, m: Array) -> void:
	p.rect(x, y + 2, w, 3, m[0]); p.hline(x, y + 4, w, m[2])
	for i in range(x, x + w - 1, 4):
		p.rect(i, y, 2, 2, m[0])


# ════════ 집 ════════

# 연립 주택: 빨강 · 청록 박공 두 채가 붙은 집
func b_house_2():
	var p = mk(32, 52)
	p.yard(1, 47, 30, 4, P.GREEN)
	p.chimney(14, 6, 22, P.STONE, true)
	p.wall_timber(2, 31, 14, 18); p.wall_stone(16, 31, 14, 18, P.STONE)
	p.roof_gable(2, 12, 14, 19, P.RED); p.roof_gable(16, 12, 14, 19, P.TEAL)
	p.window(7, 24, 4, 3); p.window(21, 24, 4, 3)
	p.door(4, 41, 4, 7); p.door(24, 41, 4, 7, P.TEAL)
	p.window(11, 37, 3, 4); p.window(18, 37, 3, 4)
	p.flowers(10, 42, 5, [P.RED[0], P.GOLD]); p.flowers(17, 42, 5, [P.WHITE, P.RED[0]])
	return p


# 이층 저택: 돌 아래층 + 반목조 위층 + 지붕창 둘 + 발코니
func b_house_3():
	var p = mk(32, 66)
	p.yard(1, 61, 30, 4, P.GREEN)
	p.chimney(4, 6, 9, P.STONE, false); p.chimney(24, 6, 9, P.STONE, true)
	p.vline(15, 8, 3, P.WOOD[2]); p.moon(30, 4)
	p.roof_side(3, 11, 26, 19, P.RED)
	_dormer(p, 9, 16, P.RED); _dormer(p, 22, 16, P.RED)
	p.wall_timber(3, 30, 26, 14, P.PLASTER, P.WOOD, false)
	p.window(6, 34, 4, 4); p.window(22, 34, 4, 4)
	p.wall_stone(3, 44, 26, 19, P.STONE)
	p.door(14, 55, 5, 8, P.RED)
	p.window(6, 50, 4, 5); p.window(22, 50, 4, 5)
	# 발코니
	p.rect(13, 33, 6, 9, P.DARK); p.rect(14, 34, 4, 8, P.LIT2); p.rect(14, 34, 4, 3, P.LIT); p.vline(16, 34, 8, P.WOOD[2])
	p.rect(10, 43, 12, 2, P.WOOD[2]); p.hline(10, 39, 12, P.WHITE)
	for i in range(10, 22, 2):
		p.n_rect(i * 2, 80, 2, 7, P.WHITE)
	p.flowers(5, 56, 6, [P.RED[0], P.GOLD]); p.flowers(21, 56, 6, [P.RED[0], P.WHITE])
	p.bush(3, 61, 2.4); p.bush(29, 61, 2.4)
	return p


# 중형 여관: 세 층 + 문 위 차양 + 침대 간판
func b_dormitory_2():
	var p = _base("dormitory", 12)
	p.rect(0, 0, 48, 40, CLR)
	p.chimney(9, 6, 7, P.STONE, true); p.chimney(36, 6, 7, P.STONE, true)
	p.roof_side(3, 12, 42, 16, P.SLATE)
	_dormer(p, 24, 16, P.SLATE)
	p.wall_timber(3, 28, 42, 13, P.PLASTER, P.WOOD, false)
	for i in [7, 14, 22, 29, 36]:
		p.window(i, 33, 3, 3)
	_awning(p, 18, 50, 13, P.RED)
	p.sign_board(38, 50, 7, 5); p.rect(39, 53, 5, 1, P.RED[1]); p.rect(39, 52, 2, 1, P.WHITE)
	return p


# 대형 여관: 가운데 높은 박공 탑 + 양쪽 네 층 날개 + 깃발
func b_dormitory_3():
	var p = _base("dormitory", 26)
	p.rect(0, 0, 48, 84, CLR)
	p.yard(1, 77, 46, 8, P.STONE)
	p.chimney(6, 13, 7, P.STONE, true); p.chimney(39, 13, 7, P.STONE, true)
	p.roof_side(2, 19, 44, 14, P.SLATE)
	_dormer(p, 8, 22, P.SLATE); _dormer(p, 40, 22, P.SLATE)
	p.wall_timber(2, 33, 44, 24, P.PLASTER, P.WOOD, false)
	p.wall_stone(2, 57, 44, 22, P.STONE)
	for i in [4, 11, 34, 41]:
		p.window(i, 37, 3, 4); p.window(i, 47, 3, 4); p.window(i, 62, 3, 5)
	# 가운데 탑
	p.wall_timber(16, 26, 16, 31, P.PLASTER, P.WOOD, false); p.wall_stone(16, 57, 16, 22, P.STONE)
	p.roof_gable(16, 8, 16, 18, P.SLATE)
	_finial(p, 23.5, 7)
	p.circle(24, 20, 2.6, P.DARK); p.circle(24, 20, 2.0, P.LIT)
	for y in [31, 41]:
		p.window(19, y, 4, 4); p.window(26, y, 4, 4)
	_band(p, 2, 57, 44, P.WOOD[1])
	_awning(p, 15, 58, 18, P.RED)
	p.door(21, 70, 6, 9, P.RED)
	p.lantern(18, 66); p.lantern(29, 66)
	p.banner(12, 52, 14, P.SLATE); p.banner(34, 52, 14, P.SLATE)
	p.bush(4, 80, 2.8); p.bush(44, 80, 2.8)
	return p


# 귀족의 관저: 좌우 대칭 박공 날개 + 가운데 현관 기둥
func b_big_house_2():
	var p = mk(48, 74)
	p.yard(1, 65, 46, 8, P.GREEN)
	p.chimney(14, 6, 9, P.STONE, true); p.chimney(31, 6, 9, P.STONE, true)
	p.roof_side(6, 12, 36, 18, P.SLATE)
	_dormer(p, 24, 16, P.SLATE)
	p.wall_stone(6, 30, 36, 37, P.PLASTER)
	for s in [2, 33]:
		p.wall_stone(s, 36, 13, 31, P.STONE)
		p.roof_gable(s, 20, 13, 16, P.SLATE)
		_finial(p, s + 6, 19)
		p.window(s + 3, 40, 2, 5); p.window(s + 8, 40, 2, 5)
		_arch(p, s + 4, 53, 5, 8)
	p.window(18, 35, 3, 5); p.window(27, 35, 3, 5)
	# 현관
	p.rect(16, 46, 16, 3, P.WHITE); p.hline(16, 48, 16, P.PLASTER[2])
	p.rect(16, 49, 2, 17, P.WHITE); p.rect(30, 49, 2, 17, P.WHITE)
	p.door(21, 58, 6, 9, P.RED)
	p.rect(18, 67, 12, 2, P.STONE[0])
	p.flowers(3, 68, 12, [P.RED[0], P.GOLD]); p.flowers(33, 68, 12, [P.WHITE, P.RED[0]])
	return p


# 밤의 장원: 보라 지붕 + 원뿔 탑 둘 + 초승달 + 붉은 융단
func b_big_house_3():
	var p = mk(48, 92)
	p.yard(1, 82, 46, 9, P.STONE)
	p.roof_side(9, 24, 30, 18, P.PURPLE)
	p.wall_stone(9, 42, 30, 42, P.DSTONE)
	# 가운데 박공
	p.wall_stone(15, 38, 18, 46, P.STONE)
	p.roof_gable(15, 16, 18, 22, P.PURPLE, P.DSTONE)
	p.moon(43, 60)
	_finial(p, 23.5, 15)
	# 탑
	for s in [1, 35]:
		p.wall_stone(s, 34, 12, 50, P.DSTONE)
		p.roof_cone(s + 6, 13, 14, 20, P.PURPLE)
		_finial(p, s + 5.5, 13)
		_arch(p, s + 4, 41, 4, 8); _arch(p, s + 4, 57, 4, 8)
		_band(p, s, 53, 12); _band(p, s, 71, 12)
	_arch(p, 18, 47, 4, 9); _arch(p, 26, 47, 4, 9)
	_band(p, 15, 61, 18)
	p.door(20, 74, 8, 10, P.RED)
	p.lantern(16, 68); p.lantern(31, 68)
	p.rect(17, 84, 14, 3, P.STONE[0]); p.rect(20, 84, 8, 7, P.RED[1]); p.vline(20, 84, 7, P.GOLD); p.vline(27, 84, 7, P.GOLD)
	p.bush(5, 86, 3.0, P.PLUM); p.bush(43, 86, 3.0, P.PLUM)
	return p


# ════════ 먹을 것 ════════

# 큰 식당: 위층 객실 + 줄무늬 차양
func b_canteen_2():
	var p = _base("canteen", 12)
	p.rect(0, 0, 34, 38, CLR)
	p.chimney(26, 4, 10, P.STONE, true)
	p.roof_side(3, 12, 30, 14, P.RED)
	p.wall_timber(3, 26, 30, 12, P.PLASTER, P.WOOD, false)
	for i in [6, 13, 20, 27]:
		p.window(i, 30, 3, 4)
	_awning(p, 14, 38, 20, P.RED)
	return p


# 대식당: 돌 아래층 + 오른쪽 부엌 날개 + 지붕창 + 굴뚝 둘
func b_canteen_3():
	var p = _base("canteen", 24)
	p.rect(0, 0, 48, 68, CLR)
	p.chimney(5, 6, 9, P.STONE, true); p.chimney(26, 6, 9, P.STONE, true)
	p.roof_side(3, 13, 30, 17, P.RED)
	_dormer(p, 11, 18, P.RED); _dormer(p, 25, 18, P.RED)
	p.wall_timber(3, 30, 30, 14, P.PLASTER, P.WOOD, false)
	for i in [6, 13, 20, 27]:
		p.window(i, 34, 3, 5)
	p.wall_stone(3, 44, 30, 24, P.STONE)
	_arch(p, 15, 51, 6, 9); _arch(p, 24, 51, 6, 9)
	p.door(6, 59, 6, 9, P.RED)
	_awning(p, 3, 44, 30, P.RED)
	# 부엌 날개
	p.wall_timber(33, 46, 13, 22)
	p.roof_gable(33, 29, 13, 17, P.RED)
	p.sign_board(36, 49, 7, 6); p.circle(39.5, 52.5, 2.6, P.WOOD[1], 1.4); p.hline(38, 51, 4, P.WHITE)
	p.window(37, 58, 5, 4)
	return p


# 사냥 산장: 돌 밑단 + 높은 초가 박공 + 큰 뿔
func b_hunting_lodge_2():
	var p = _base("hunting_lodge", 12)
	p.rect(0, 0, 32, 40, CLR); p.rect(0, 0, 26, 53, CLR)
	p.chimney(20, 7, 12, P.STONE, true)
	p.wall_planks(3, 30, 22, 23, P.LOG)
	for j in range(33, 50, 4):
		p.hline(3, j, 22, P.LOG[2])
	p.wall_stone(3, 47, 22, 6, P.STONE)
	p.roof_gable(3, 9, 22, 21, P.THATCH, P.LOG)
	p.rect(12, 21, 4, 3, P.WHITE)
	for d in [-1, 1]:
		p.line(14 + d * 2, 21, 14 + d * 6, 15, P.WHITE); p.line(14 + d * 4, 18, 14 + d * 7, 19, P.WHITE)
	p.door(11, 45, 5, 8); p.window(5, 37, 3, 4); p.window(20, 37, 3, 4)
	return p


# 사냥 별장: 두 층 통나무집 + 돌 굴뚝 벽 + 난간 발코니 + 곰 가죽
func b_hunting_lodge_3():
	var p = _base("hunting_lodge", 24)
	p.rect(0, 0, 32, 65, CLR)
	p.roof_side(2, 12, 28, 18, P.GREEN)
	_dormer(p, 16, 17, P.GREEN, P.LOG)
	p.wall_planks(3, 30, 26, 35, P.LOG)
	for j in range(33, 63, 4):
		p.hline(3, j, 26, P.LOG[2])
	# 돌 굴뚝 벽
	p.wall_stone(23, 14, 7, 51, P.STONE); p.rect(22, 11, 9, 3, P.STONE[0]); p.circle(27, 7, 2.2, P.SMOKE[0]); p.circle(29, 4, 1.8, P.SMOKE[1])
	p.window(6, 34, 4, 5); p.window(16, 34, 4, 5)
	p.rect(2, 45, 21, 2, P.WOOD[2]); p.hline(2, 41, 21, P.WOOD[0])
	for i in range(2, 23, 3):
		p.vline(i, 41, 5, P.WOOD[0])
	p.door(5, 56, 6, 9); p.window(15, 53, 5, 5)
	p.rect(12, 48, 3, 2, P.WHITE); p.line(12, 48, 9, 46, P.WHITE); p.line(14, 48, 17, 46, P.WHITE)
	p.lantern(3, 52)
	return p


# 큰 낚시터: 두 층 오두막 + 돛 단 배
func b_fishing_hut_2():
	var p = _base("fishing_hut", 12)
	p.rect(0, 0, 32, 33, CLR); p.rect(32, 0, 5, 35, CLR)
	p.chimney(23, 3, 7, P.STONE, true)
	p.roof_side(2, 8, 29, 14, P.TEAL)
	p.wall_timber(5, 22, 23, 12, P.PLASTER, P.WOOD, false)
	p.window(9, 26, 4, 4); p.window(19, 26, 4, 4)
	# 돛
	p.vline(39, 44, 18, P.WOOD[2])
	p.poly([Vector2(40, 45), Vector2(48, 59), Vector2(40, 59)], P.WHITE); p.poly([Vector2(38, 48), Vector2(38, 59), Vector2(33, 59)], P.RED[0])
	return p


# 어장: 등대 + 이층 청록 집 + 돛배
func b_fishing_hut_3():
	var p = _base("fishing_hut", 26)
	p.rect(0, 0, 32, 47, CLR); p.rect(32, 0, 5, 49, CLR)
	# 등대 (뒤 왼쪽)
	p.poly([Vector2(5, 18), Vector2(14, 18), Vector2(16, 50), Vector2(3, 50)], P.WHITE)
	for j in [22, 32]:
		p.poly([Vector2(5, j), Vector2(14, j), Vector2(15, j + 5), Vector2(4, j + 5)], P.RED[1])
	p.rect(3, 16, 13, 2, P.WOOD[2]); p.rect(6, 9, 7, 7, P.LIT); p.box(5, 9, 9, 7, P.WOOD[2]); p.vline(9, 9, 7, P.WOOD[2])
	p.roof_cone(9.5, 3, 11, 6, P.RED)
	# 집
	p.chimney(26, 16, 8, P.STONE, true)
	p.wall_timber(9, 36, 20, 12, P.PLASTER, P.WOOD, false)
	p.roof_side(8, 21, 22, 15, P.TEAL); _dormer(p, 19, 25, P.TEAL)
	p.window(13, 39, 3, 4); p.window(22, 39, 3, 4)
	p.vline(39, 54, 22, P.WOOD[2])
	p.poly([Vector2(40, 55), Vector2(50, 73), Vector2(40, 73)], P.WHITE); p.poly([Vector2(38, 59), Vector2(38, 73), Vector2(32, 73)], P.TEAL[0])
	return p


# 큰 농장: 높은 헛간 + 사일로 둘
func b_farm_2():
	var p = _base("farm", 12)
	p.rect(0, 0, 48, 39, CLR)
	p.wall_planks(2, 22, 24, 18, P.RED)
	p.roof_gable(2, 5, 24, 17, P.RED, P.RED)
	p.rect(11, 13, 6, 6, P.WHITE); p.rect(12, 14, 4, 4, P.DARK)
	p.rect(6, 26, 16, 14, P.WOOD[2]); p.box(6, 26, 16, 14, P.WHITE); p.line(6, 26, 21, 39, P.WHITE); p.line(21, 26, 6, 39, P.WHITE)
	for s in [[28, 12], [38, 17]]:
		p.rect(s[0], s[1], 9, 40 - s[1], P.STONE[0]); p.rect(s[0] + 6, s[1], 3, 40 - s[1], P.STONE[1])
		for j in range(s[1] + 4, 40, 5):
			p.hline(s[0], j, 9, P.STONE[2])
		p.circle(s[0] + 4.5, s[1], 4.6, P.SLATE[1], 4); p.circle(s[0] + 3.5, s[1] - 1, 2.4, P.SLATE[0], 2)
	return p


# 대농장: 돌 밑단 큰 헛간 + 농가 + 바람개비 + 큰 사일로
func b_farm_3():
	var p = _base("farm", 24)
	p.rect(0, 0, 48, 51, CLR)
	# 사일로
	p.rect(26, 13, 9, 39, P.STONE[0]); p.rect(32, 13, 3, 39, P.STONE[1])
	for j in range(18, 50, 6):
		p.hline(26, j, 9, BRONZE)
	p.roof_cone(30.5, 5, 10, 8, P.RED)
	# 헛간 (꺾인 지붕)
	p.wall_planks(1, 30, 25, 22, P.RED); p.wall_stone(1, 46, 25, 6, P.STONE)
	p.poly([Vector2(0, 31), Vector2(3, 19), Vector2(13.5, 9), Vector2(24, 19), Vector2(27, 31)], P.RED[2])
	p.poly([Vector2(3, 31), Vector2(5, 20), Vector2(13.5, 12), Vector2(22, 20), Vector2(24, 31)], P.RED[1])
	p.line(1, 30, 4, 19, P.WHITE); p.line(4, 19, 13, 10, P.WHITE); p.line(13, 10, 23, 19, P.WHITE); p.line(23, 19, 25, 30, P.WHITE)
	_finial(p, 13, 9)
	p.window(11, 19, 5, 5)
	p.rect(5, 33, 17, 19, P.WOOD[2]); p.box(5, 33, 17, 19, P.WHITE); p.line(5, 33, 13, 51, P.WHITE); p.line(21, 33, 13, 51, P.WHITE); p.vline(13, 33, 19, P.WHITE)
	# 농가
	p.wall_timber(35, 36, 12, 16); p.roof_gable(35, 23, 12, 13, P.THATCH)
	p.window(37, 40, 3, 4); p.door(42, 44, 3, 7)
	return p


# 큰 방앗간: 돌탑 + 나무 난간 + 붉은 지붕 (sails = 날개까지, false = 지도용 몸)
func _mill_2(sails: bool):
	var p = mk(32, 74)
	p.yard(2, 62, 28, 10)
	p.poly([Vector2(8, 24), Vector2(24, 24), Vector2(28, 71), Vector2(4, 71)], P.STONE[0])
	p.poly([Vector2(19, 24), Vector2(24, 24), Vector2(28, 71), Vector2(21, 71)], P.STONE[1])
	for j in range(28, 71, 5):
		p.hline(7, j, 18, P.STONE[2])
	p.window(14, 40, 4, 4)
	# 난간
	p.rect(3, 53, 26, 2, P.WOOD[1]); p.hline(3, 55, 26, P.WOOD[2]); p.hline(3, 49, 26, P.WOOD[0])
	for i in range(3, 29, 4):
		p.vline(i, 49, 5, P.WOOD[0])
	p.door(13, 63, 6, 8); p.window(21, 60, 3, 4)
	p.roof_cone(16, 7, 22, 17, P.RED)
	_sails(p, 24, 13, sails)
	p.rect(3, 65, 5, 6, P.PLASTER[1]); p.rect(6, 67, 5, 4, P.PLASTER[0])
	return p


# 제분소: 흰 탑 + 옆 창고 + 금빛 장식 + 긴 날개
func _mill_3(sails: bool):
	var p = mk(32, 86)
	p.yard(1, 74, 30, 11, P.STONE)
	p.poly([Vector2(8, 24), Vector2(24, 24), Vector2(27, 82), Vector2(5, 82)], P.WHITE)
	p.poly([Vector2(19, 24), Vector2(24, 24), Vector2(27, 82), Vector2(20, 82)], P.PLASTER[1])
	for j in [42, 57]:
		p.rect(6, j, 20, 2, P.TEAL[1]); p.hline(6, j + 1, 20, P.TEAL[2])
	_arch(p, 14, 47, 4, 7)
	p.roof_cone(16, 6, 22, 18, P.TEAL); _finial(p, 15.5, 6)
	# 옆 창고 둘
	for s in [1, 20]:
		p.wall_stone(s, 68, 11, 14, P.STONE); p.roof_side(s, 61, 11, 7, P.TEAL)
		p.window(s + 4, 72, 3, 4)
	p.door(13, 73, 6, 9, P.TEAL)
	_sails(p, 25, 15, sails)
	return p


## 방앗간 날개 (굴대 (16, cy), 길이 len): 1레벨과 같은 모양
func _sails(p, cy: int, length: int, on: bool) -> void:
	var c := Vector2i(16, cy)
	for d in ([Vector2i(-1, -1), Vector2i(1, -1), Vector2i(1, 1), Vector2i(-1, 1)] if on else []):
		var e: Vector2i = c + d * length
		p.line(c.x, c.y, e.x, e.y, P.WOOD[2])
		for k in range(4, length, 2):
			var q: Vector2i = c + d * k
			var side: Vector2i = Vector2i(d.y, -d.x) if d.x * d.y > 0 else Vector2i(-d.y, d.x)
			p.px(q.x + side.x, q.y + side.y, P.WHITE); p.px(q.x + side.x * 2, q.y + side.y * 2, P.PLASTER[1]); p.px(q.x + side.x, q.y, P.PLASTER[0])
	p.circle(16, cy, 1.6, P.WOOD[2])


func b_mill_2():
	return _mill_2(true)


func b_mill_3():
	return _mill_3(true)


func b_mill_body_2():
	return _mill_2(false)


func b_mill_body_3():
	return _mill_3(false)


# 훈제소: 돌집 위 나무 훈연탑
func b_smokehouse_2():
	var p = _base("smokehouse", 12)
	p.rect(0, 0, 32, 40, CLR)
	p.roof_side(4, 28, 24, 12, P.RED)
	p.wall_planks(10, 14, 12, 16, P.LOG); p.roof_gable(10, 6, 12, 9, P.RED, P.LOG)
	for j in [19, 23]:
		p.rect(13, j, 6, 2, P.DARK)
	p.circle(16, 3, 2.4, P.SMOKE[0])
	return p


# 훈제 공방: 굴뚝 셋 + 넓은 지붕 + 생선 · 고기 걸이
func b_smokehouse_3():
	var p = _base("smokehouse", 22)
	p.rect(0, 0, 32, 51, CLR)
	for s in [4, 13, 22]:
		p.wall_stone(s, 12, 6, 22, P.DSTONE); p.rect(s - 1, 10, 8, 3, P.STONE[0]); _band(p, s, 18, 6, BRONZE)
		p.circle(s + 3, 6, 2.6, P.SMOKE[0]); p.circle(s + 5, 2, 1.8, P.SMOKE[1])
	p.roof_side(2, 27, 28, 13, P.RED)
	p.wall_timber(3, 40, 26, 11, P.PLASTER, P.WOOD, false)
	p.hline(4, 43, 24, P.WOOD[2])
	for i in range(5, 28, 4):
		p.rect(i, 44, 2, 5, P.RED[1] if i % 8 == 1 else P.STONE[0])
	return p


# 채집꾼 쉼터: 잎 지붕 두 채 + 약초 줄
func b_forager_hut_2():
	var p = _base("forager_hut", 10)
	p.rect(0, 0, 32, 36, CLR)
	p.wall_planks(4, 32, 24, 18, P.LOG)
	for s in [[2, 14, 18], [15, 19, 15]]:
		var cx: float = s[0] + s[2] / 2.0
		p.poly([Vector2(s[0], 37), Vector2(cx, s[1] - 7), Vector2(s[0] + s[2], 37)], P.GREEN[1])
		p.poly([Vector2(cx, s[1] - 7), Vector2(s[0] + s[2], 37), Vector2(cx + 3, 37)], P.GREEN[2])
	for k in 8:
		p.bush(4 + k * 3.5, 36 - (k % 2) * 2, 1.8)
	p.window(9, 24, 3, 3)
	p.door(8, 42, 5, 8); p.window(19, 41, 5, 4)
	for i in [16, 25]:
		p.vline(i, 38, 4, P.GREEN[0]); p.px(i, 42, P.PURPLE[0])
	return p


# 채집꾼 회관: 큰 나무 위의 집 + 사다리 + 등불
func b_forager_hut_3():
	var p = _base("forager_hut", 26)
	p.rect(0, 0, 32, 64, CLR)
	# 줄기 (문이 있음)
	p.poly([Vector2(8, 38), Vector2(24, 38), Vector2(28, 66), Vector2(4, 66)], P.LOG[1])
	p.poly([Vector2(20, 38), Vector2(24, 38), Vector2(28, 66), Vector2(22, 66)], P.LOG[2])
	p.line(10, 42, 8, 62, P.LOG[0]); p.line(18, 40, 19, 50, P.LOG[2])
	p.door(13, 57, 6, 9); p.lantern(22, 53)
	# 잎 뭉치
	for c in [[6, 20, 6], [26, 20, 6], [16, 11, 9], [9, 12, 7], [23, 12, 7]]:
		p.bush(c[0], c[1], c[2])
	# 나무 위 집
	p.wall_planks(6, 26, 20, 13, P.WOOD); p.roof_gable(6, 13, 20, 13, P.THATCH, P.WOOD)
	p.window(9, 30, 4, 5); p.window(19, 30, 4, 5); p.window(14, 20, 4, 3)
	p.rect(2, 39, 28, 2, P.WOOD[0]); p.hline(2, 41, 28, P.WOOD[2])
	for i in range(2, 31, 4):
		p.vline(i, 36, 4, P.WOOD[0])
	# 사다리
	p.vline(26, 41, 24, P.WOOD[0]); p.vline(30, 41, 24, P.WOOD[0])
	for j in range(43, 65, 4):
		p.hline(26, j, 5, P.WOOD[1])
	p.bush(4, 38, 2.4); p.px(4, 38, P.RED[0]); p.px(6, 36, P.RED[0])
	return p


# 큰 빵집: 위층 + 빨간 차양 + 화덕 굴뚝
func b_bakery_2():
	var p = _base("bakery", 12)
	p.rect(0, 0, 25, 37, CLR); p.rect(0, 0, 32, 34, CLR)
	p.chimney(8, 4, 7, P.STONE, true)
	p.roof_side(3, 10, 21, 14, P.THATCH)
	p.wall_timber(3, 24, 20, 13, P.PLASTER, P.WOOD, false)
	p.window(6, 28, 4, 4); p.window(15, 28, 4, 4)
	p.wall_stone(24, 28, 5, 14, P.RED); p.rect(23, 26, 7, 3, P.STONE[0]); p.circle(27, 22, 1.8, P.SMOKE[0])
	_awning(p, 2, 37, 21, P.RED)
	return p


# 제빵소: 돌 밑층 + 큰 진열창 + 큰 빵 간판 + 화덕 돔
func b_bakery_3():
	var p = _base("bakery", 24)
	p.rect(0, 0, 32, 48, CLR); p.rect(0, 0, 21, 66, CLR)
	p.chimney(4, 15, 12, P.STONE, true)
	p.wall_timber(2, 33, 21, 15, P.PLASTER, P.WOOD, false); p.wall_stone(2, 48, 19, 18, P.STONE)
	p.roof_gable(2, 13, 21, 20, P.THATCH)
	# 큰 빵 간판
	p.circle(12.5, 26, 4.4, P.THATCH[2], 3.4); p.circle(12.5, 25.6, 3.8, P.THATCH[1], 2.6)
	for i in [10, 12, 14]:
		p.vline(i, 24, 3, P.THATCH[0])
	p.window(5, 38, 4, 5); p.window(15, 38, 4, 5)
	_awning(p, 1, 48, 21, P.RED)
	p.door(3, 58, 4, 8); p.window(11, 55, 8, 5); p.rect(11, 61, 8, 2, P.WOOD[0])
	for i in [11, 14, 17]:
		p.rect(i, 60, 2, 1, P.THATCH[0])
	# 화덕 돔 굴뚝
	p.wall_stone(24, 38, 6, 16, P.RED); p.rect(23, 36, 8, 3, P.STONE[0]); _band(p, 24, 44, 6)
	p.circle(27, 31, 2.2, P.SMOKE[0]); p.circle(29, 28, 1.6, P.SMOKE[1])
	return p


# ════════ 자원 ════════

# 큰 벌목장: 양박공 헛간 + 다락 + 도르래
func b_lumber_yard_2():
	var p = _base("lumber_yard", 10)
	p.rect(0, 0, 32, 30, CLR)
	p.wall_planks(3, 20, 26, 10, P.LOG); p.rect(12, 21, 8, 8, P.DARK); p.rect(12, 26, 8, 3, P.WOOD[0]); p.hline(12, 27, 8, P.WOOD[2])
	p.roof_gable(3, 4, 26, 16, P.GREEN, P.LOG)
	p.hline(16, 5, 12, P.WOOD[2]); p.vline(27, 6, 9, P.OUT); p.rect(24, 15, 7, 2, P.WOOD[0]); p.rect(24, 17, 7, 2, P.LOG[1])
	p.vline(3, 28, 20, P.WOOD[2]); p.vline(28, 28, 20, P.WOOD[2])
	return p


# 임업소: 두 층 통나무 회관 + 큰 톱날 간판 + 기중기
func b_lumber_yard_3():
	var p = _base("lumber_yard", 24)
	p.rect(0, 0, 32, 43, CLR)
	p.roof_side(2, 14, 28, 14, P.GREEN); p.chimney(5, 8, 7, P.STONE, true)
	p.wall_planks(3, 28, 26, 15, P.LOG)
	for j in range(31, 42, 4):
		p.hline(3, j, 26, P.LOG[2])
	p.window(5, 32, 4, 5); p.window(23, 32, 4, 5)
	# 톱날 간판
	p.circle(16, 34, 6, P.STONE[2]); p.circle(16, 34, 5.2, P.STONE[0]); p.circle(16, 34, 1.6, P.RED[1])
	for k in 8:
		p.px(int(16 + cos(k * PI / 4) * 6.4), int(34 + sin(k * PI / 4) * 6.4), P.STONE[1])
	# 기중기
	p.vline(27, 4, 12, P.WOOD[1]); p.line(27, 5, 14, 5, P.WOOD[1]); p.line(27, 10, 21, 5, P.WOOD[2]); p.vline(15, 6, 4, P.OUT); p.rect(10, 10, 11, 3, P.LOG[1]); p.circle(10.5, 11.5, 1.5, P.WOOD[0])
	p.vline(3, 43, 18, P.WOOD[2]); p.vline(28, 43, 18, P.WOOD[2]); _band(p, 3, 43, 26, P.WOOD[1])
	return p


# 큰 채석장: 나무 기중기 + 비계
func b_quarry_2():
	var p = _base("quarry", 14)
	# 뒤 바위 한 층
	p.poly([Vector2(5, 28), Vector2(9, 17), Vector2(20, 16), Vector2(26, 25), Vector2(26, 28)], P.STONE[1])
	p.rect(8, 18, 14, 2, P.STONE[0]); p.rect(8, 20, 14, 4, P.STONE[2])
	# 기중기
	p.vline(25, 5, 38, P.WOOD[1]); p.vline(26, 5, 38, P.WOOD[2]); p.line(26, 5, 8, 7, P.WOOD[1]); p.line(25, 14, 17, 7, P.WOOD[2])
	p.vline(9, 8, 5, P.OUT); p.rect(6, 12, 7, 5, P.STONE[0]); p.hline(6, 16, 7, P.STONE[2])
	# 비계
	p.rect(3, 34, 20, 2, P.WOOD[0]); p.vline(4, 34, 14, P.WOOD[2]); p.vline(21, 34, 14, P.WOOD[2])
	return p


# 석재장: 높은 하얀 채석 벽 + 석공 오두막 + 다듬은 돌 + 쇠 기중기
func b_quarry_3():
	var p = _base("quarry", 28)
	p.rect(0, 0, 32, 62, CLR)
	p.poly([Vector2(1, 63), Vector2(2, 26), Vector2(9, 16), Vector2(22, 15), Vector2(30, 27), Vector2(31, 63)], P.STONE[1])
	for s in [[5, 20, 22], [3, 30, 26], [2, 40, 28], [2, 50, 28]]:
		p.rect(s[0], s[1], s[2], 2, P.WHITE); p.rect(s[0], s[1] + 2, s[2], 6, P.STONE[2])
		for i in range(s[0] + 3, s[0] + s[2], 6):
			p.vline(i, s[1] + 2, 6, P.DSTONE[2])
	# 석공 오두막
	p.wall_stone(2, 47, 14, 16, P.STONE); p.roof_side(2, 38, 14, 9, P.SLATE); p.door(4, 55, 4, 8); p.window(11, 52, 3, 4)
	# 기중기 (쇠띠)
	p.vline(27, 4, 58, P.WOOD[1]); p.vline(28, 4, 58, P.WOOD[2]); p.line(28, 4, 6, 6, P.WOOD[1]); p.line(27, 16, 17, 6, P.WOOD[2])
	p.rect(26, 14, 4, 2, BRONZE); p.rect(26, 34, 4, 2, BRONZE)
	p.vline(8, 7, 4, P.OUT); p.rect(4, 11, 9, 6, P.WHITE); p.rect(4, 15, 9, 2, P.STONE[2])
	# 다듬은 돌 더미
	for b in [[18, 57], [23, 57], [20, 53]]:
		p.rect(b[0], b[1], 5, 4, P.WHITE); p.hline(b[0], b[1] + 3, 5, P.STONE[1]); p.box(b[0], b[1], 5, 4, P.STONE[2])
	return p


# 깊은 광산: 언덕 위 나무 갱탑 + 도르래
func b_mine_2():
	var p = _base("mine", 16)
	for s in [-1, 1]:
		p.line(16 + s * 9, 32, 16 + s * 3, 8, P.WOOD[1]); p.line(16 + s * 10, 32, 16 + s * 4, 8, P.WOOD[2])
	p.hline(9, 24, 14, P.WOOD[1]); p.hline(11, 16, 10, P.WOOD[1]); p.line(9, 24, 20, 16, P.WOOD[2]); p.line(22, 24, 11, 16, P.WOOD[2])
	p.roof_gable(10, 1, 12, 6, P.RED, P.RED)
	p.circle(16, 11, 3.4, P.DSTONE[2]); p.circle(16, 11, 2.2, BRONZE); p.vline(16, 14, 17, P.OUT)
	p.lantern(24, 41, P.LIT2)
	return p


# 대광산: 돌 갱문 + 쇠 갱탑 + 푸른 광맥
func b_mine_3():
	var p = _base("mine", 28)
	# 넓은 언덕
	p.poly([Vector2(1, 66), Vector2(1, 46), Vector2(7, 33), Vector2(24, 31), Vector2(31, 44), Vector2(31, 66)], P.DSTONE[1])
	p.poly([Vector2(1, 50), Vector2(7, 33), Vector2(16, 32), Vector2(9, 48)], P.DSTONE[0])
	for v in [[5, 45], [26, 42], [10, 38], [27, 52], [3, 55]]:
		p.poly([Vector2(v[0], v[1] + 2), Vector2(v[0] + 1.5, v[1] - 2), Vector2(v[0] + 3, v[1] + 2)], MANA); p.px(v[0] + 1, v[1], P.WHITE)
	# 갱탑 (쇠)
	for s in [-1, 1]:
		p.line(16 + s * 10, 40, 16 + s * 4, 9, P.DSTONE[2]); p.line(16 + s * 9, 40, 16 + s * 3, 9, P.STONE[1])
	for j in [16, 24, 32]:
		p.hline(10, j, 12, BRONZE)
	p.line(11, 24, 20, 16, P.DSTONE[2]); p.line(20, 24, 11, 16, P.DSTONE[2]); p.line(9, 32, 21, 24, P.DSTONE[2]); p.line(22, 32, 10, 24, P.DSTONE[2])
	p.roof_side(8, 1, 16, 7, P.SLATE); p.circle(16, 12, 4, P.DSTONE[2]); p.circle(16, 12, 2.8, P.GOLD); p.circle(16, 12, 1, P.DSTONE[2])
	# 돌 갱문
	p.wall_stone(5, 45, 22, 21, P.STONE); _battlement(p, 4, 42, 24, P.STONE)
	p.circle(16, 54, 7, P.DARK, 6); p.rect(9, 54, 14, 12, P.DARK); p.circle(16, 54, 5.5, Color("140f10"), 4.5); p.rect(11, 54, 10, 12, Color("140f10"))
	p.vline(13, 62, 5, P.DSTONE[2]); p.vline(18, 62, 5, P.DSTONE[2])
	p.lantern(7, 52, P.LIT2); p.lantern(24, 52, P.LIT2)
	return p


# 중형 창고: 돌 밑단 + 지붕창 + 옆 곡물칸
func b_storehouse_2():
	var p = _base("storehouse", 10)
	p.rect(0, 0, 32, 48, CLR)
	p.wall_planks(2, 28, 28, 25, P.WOOD); p.wall_stone(2, 44, 28, 9, P.STONE)
	p.roof_side(2, 10, 28, 18, P.LOG)
	p.wall_planks(11, 18, 10, 10, P.WOOD); p.roof_gable(11, 8, 10, 10, P.LOG, P.WOOD); p.rect(13, 19, 6, 7, P.DARK)
	p.hline(16, 7, 11, P.WOOD[2]); p.vline(25, 8, 7, P.OUT); p.rect(23, 15, 5, 5, P.PLASTER[1]); p.hline(23, 17, 5, P.PLASTER[2])
	p.rect(8, 33, 16, 20, P.WOOD[2]); p.box(8, 33, 16, 20, P.WOOD[0]); p.line(8, 33, 15, 52, P.WOOD[0]); p.line(23, 33, 16, 52, P.WOOD[0]); p.vline(16, 33, 20, P.OUT)
	p.rect(1, 49, 4, 5, P.PLASTER[1]); p.rect(4, 50, 4, 4, P.PLASTER[0]); p.crate(24, 50, 5); p.crate(25, 44, 5)
	return p


# 대형 창고: 돌 창고 세 층 + 푸른 지붕 + 쇠문 + 기중기
func b_storehouse_3():
	var p = _base("storehouse", 26)
	p.rect(0, 0, 32, 64, CLR)
	p.wall_stone(2, 29, 28, 40, P.STONE)
	p.roof_gable(2, 7, 28, 22, P.SLATE, P.STONE); _finial(p, 15.5, 6)
	p.rect(12, 18, 8, 8, P.DARK); p.box(12, 18, 8, 8, P.WOOD[1]); p.rect(13, 23, 6, 3, P.WOOD[0])
	for i in [5, 23]:
		p.rect(i, 34, 4, 7, P.DARK); p.vline(i + 1, 34, 7, P.STONE[1]); p.vline(i + 3, 34, 7, P.STONE[1])
	p.rect(12, 33, 8, 9, P.WOOD[1]); p.box(12, 33, 8, 9, P.WOOD[2]); p.vline(16, 33, 9, P.WOOD[2])
	p.hline(8, 30, 16, P.WOOD[2]); p.vline(16, 26, 5, P.OUT)
	_band(p, 2, 45, 28, BRONZE)
	p.rect(7, 49, 18, 20, P.DSTONE[2]); p.box(7, 49, 18, 20, P.WOOD[2]); p.vline(16, 49, 20, P.OUT)
	for j in [53, 60, 66]:
		p.rect(8, j, 16, 2, BRONZE)
	p.px(14, 58, P.GOLD); p.px(17, 58, P.GOLD)
	p.rect(1, 65, 4, 5, P.PLASTER[1]); p.rect(4, 66, 4, 4, P.PLASTER[0]); p.crate(25, 66, 5); p.crate(26, 60, 5)
	return p


# 큰 제재소: 다락 있는 높은 톱집
func b_sawmill_2():
	var p = _base("sawmill", 10)
	p.rect(9, 0, 23, 34, CLR); p.rect(0, 0, 32, 34, CLR)
	p.wall_planks(9, 22, 21, 12, P.WOOD); p.roof_gable(9, 5, 21, 17, P.WOOD, P.WOOD)
	p.window(17, 14, 4, 4); p.window(12, 26, 4, 4); p.window(23, 26, 4, 4)
	p.hline(9, 34, 21, P.WOOD[2])
	return p


# 목재 공장: 돌집 + 톱니 지붕 + 높은 굴뚝
func b_sawmill_3():
	var p = _base("sawmill", 22)
	p.rect(0, 0, 32, 46, CLR)
	p.wall_stone(24, 8, 6, 26, P.RED); p.rect(23, 6, 8, 3, P.STONE[0]); _band(p, 24, 14, 6, BRONZE); p.circle(28, 3, 1.8, P.SMOKE[0])
	p.wall_stone(8, 30, 22, 17, P.STONE)
	# 톱니 지붕 셋
	for k in 3:
		var x: int = 8 + k * 7
		p.poly([Vector2(x, 30), Vector2(x, 19), Vector2(x + 8, 30)], P.GREEN[1]); p.line(x, 19, x + 7, 29, P.GREEN[0])
		p.rect(x, 23, 2, 6, P.LIT)
	p.hline(7, 30, 24, P.WOOD[2]); p.hline(7, 31, 24, P.WOOD[1])
	_arch(p, 11, 36, 4, 7); _arch(p, 18, 36, 4, 7); _arch(p, 25, 36, 4, 7)
	return p


# 쌍둥이 가마: 돔 뒤에 하나 더
func b_brick_kiln_2():
	var p = _base("brick_kiln", 12)
	var q = _base("brick_kiln", 12)
	p.rect(0, 0, 32, 26, CLR)
	p.chimney(22, 6, 8, P.RED, true)
	p.circle(22, 28, 9, P.RED[2], 15); p.circle(21, 27, 8, P.RED[1], 14); p.circle(18, 22, 4, P.RED[0], 6)
	for j in range(18, 40, 5):
		p.hline(14, j, 16, P.RED[2])
	p.rect(20, 25, 5, 6, P.DARK); p.rect(21, 27, 3, 4, P.FIRE[2]); p.rect(21, 28, 3, 2, P.FIRE[1])
	p.img.blend_rect(q.img, Rect2i(0, 26 * 2, 64, 30 * 2), Vector2i(-2, 26 * 2))
	p.chimney(12, 13, 14, P.RED, true)
	return p


# 벽돌 공장: 긴 벽돌 건물 + 굴뚝 둘 + 아궁이
func b_brick_kiln_3():
	var p = _base("brick_kiln", 28)
	p.rect(0, 0, 32, 46, CLR)
	for s in [5, 21]:
		p.wall_stone(s, 9, 6, 24, P.RED); p.rect(s - 1, 7, 8, 3, P.STONE[0]); _band(p, s, 15, 6); p.circle(s + 4, 3, 2.0, P.SMOKE[0])
	p.wall_stone(2, 34, 28, 14, P.RED); p.roof_side(2, 24, 28, 10, P.DSTONE)
	_arch(p, 5, 38, 4, 6); _arch(p, 14, 38, 4, 6); _arch(p, 23, 38, 4, 6)
	_band(p, 2, 47, 28)
	return p


# 큰 건축소: 두 층 작업장 + 비계 + 기중기
func b_carpenter_2():
	var p = _base("carpenter", 14)
	p.rect(0, 0, 18, 42, CLR)
	p.wall_timber(2, 28, 15, 14, P.PLASTER, P.WOOD, false); p.roof_gable(2, 12, 15, 16, P.WOOD)
	p.window(7, 22, 4, 3); p.window(5, 32, 3, 4); p.window(11, 32, 3, 4)
	p.vline(23, 4, 18, P.WOOD[1]); p.line(23, 5, 31, 7, P.WOOD[1]); p.vline(30, 8, 7, P.OUT); p.rect(26, 15, 6, 2, P.WOOD[0])
	p.rect(18, 26, 12, 9, P.PLASTER[1]); p.box(18, 26, 12, 10, P.WOOD[1]); p.window(22, 28, 3, 3)
	return p


# 건축 공방: 다 지은 돌집 + 푸른 지붕 + 큰 망치 간판 + 탑 모형
func b_carpenter_3():
	var p = _base("carpenter", 24)
	p.rect(0, 0, 32, 62, CLR)
	p.chimney(24, 8, 9, P.STONE, true)
	p.roof_side(2, 14, 28, 16, P.SLATE); _dormer(p, 24, 19, P.SLATE)
	p.wall_timber(2, 30, 28, 14, P.PLASTER, P.WOOD, false); p.wall_stone(2, 44, 28, 20, P.STONE)
	# 큰 박공 + 망치
	p.wall_timber(4, 28, 16, 16, P.PLASTER, P.WOOD, false); p.roof_gable(4, 9, 16, 19, P.SLATE); _finial(p, 11.5, 8)
	p.sign_board(7, 31, 10, 9); p.line(9, 38, 14, 33, P.WOOD[2]); p.rect(12, 32, 5, 3, P.DSTONE[1]); p.px(12, 32, P.STONE[0])
	p.window(23, 34, 4, 5)
	p.rect(4, 49, 14, 15, P.DARK); p.box(4, 49, 14, 15, P.WOOD[1]); p.rect(5, 58, 12, 2, P.WOOD[0]); p.rect(7, 55, 4, 3, P.RED[1]); p.line(13, 52, 13, 57, P.STONE[0])
	p.lantern(20, 49); p.window(23, 51, 4, 5)
	return p


# 큰 제련소: 굴뚝 탑 둘 + 넓은 지붕
func b_smelter_2():
	var p = _base("smelter", 10)
	p.rect(0, 0, 19, 38, CLR); p.rect(0, 0, 32, 19, CLR)
	p.wall_stone(4, 13, 7, 20, P.DSTONE); p.rect(3, 11, 9, 3, P.STONE[0]); _band(p, 4, 18, 7, BRONZE); p.circle(8, 7, 2.2, P.SMOKE[0])
	p.roof_side(1, 28, 18, 10, P.RED)
	p.poly([Vector2(17, 12), Vector2(28, 12), Vector2(29, 24), Vector2(17, 24)], P.STONE[1]); p.rect(16, 10, 13, 3, P.STONE[0]); p.hline(16, 13, 13, P.DSTONE[2])
	_band(p, 17, 17, 12, BRONZE); _band(p, 17, 33, 13, BRONZE)
	p.circle(22, 6, 2.6, Color(0.4, 0.38, 0.42, 0.8)); p.circle(25, 2, 2.4, Color(0.5, 0.48, 0.5, 0.6))
	return p


# 제철소: 큰 쇠 화로 + 굴뚝 셋 + 빛나는 창
func b_smelter_3():
	var p = _base("smelter", 24)
	p.rect(0, 0, 32, 42, CLR); p.rect(0, 0, 17, 61, CLR)
	for s in [[2, 19], [10, 14]]:
		p.wall_stone(s[0], s[1], 6, 24, P.RED); p.rect(s[0] - 1, s[1] - 2, 8, 3, P.STONE[0]); _band(p, s[0], s[1] + 6, 6, BRONZE); p.circle(s[0] + 4, s[1] - 6, 2.0, P.SMOKE[0])
	p.wall_stone(1, 42, 17, 28, P.DSTONE); p.roof_side(1, 32, 17, 10, P.DSTONE)
	_arch(p, 4, 46, 4, 7); _arch(p, 11, 46, 4, 7); p.door(7, 61, 5, 8)
	# 큰 화로
	p.poly([Vector2(18, 13), Vector2(29, 13), Vector2(31, 58), Vector2(16, 58)], P.DSTONE[0])
	p.poly([Vector2(25, 13), Vector2(29, 13), Vector2(31, 58), Vector2(26, 58)], P.DSTONE[1])
	p.rect(17, 10, 13, 4, P.DSTONE[2]); p.hline(17, 10, 13, BRONZE)
	for j in [20, 30, 40, 50]:
		_band(p, 17, j, 14, BRONZE)
	p.rect(20, 33, 7, 6, P.DARK); p.rect(21, 34, 5, 4, P.FIRE[2]); p.rect(22, 34, 3, 3, P.FIRE[1])
	p.circle(23, 6, 3, Color(0.4, 0.38, 0.42, 0.8)); p.circle(27, 2, 2.4, Color(0.5, 0.48, 0.5, 0.6))
	p.rect(20, 58, 6, 6, P.FIRE[2]); p.rect(21, 59, 4, 4, P.FIRE[1]); p.rect(22, 60, 2, 2, P.FIRE[0])
	return p


# 마석 세공소: 위층 둥근 창 + 수정 꼭대기
func b_mana_grinder_2():
	var p = _base("mana_grinder", 14)
	p.rect(0, 0, 32, 37, CLR)
	p.wall_stone(3, 26, 16, 13, P.DSTONE); p.roof_gable(3, 9, 16, 17, P.PURPLE, P.DSTONE)
	_crystal(p, 11, 10, 9)
	p.circle(11, 21, 2.6, P.DARK); p.circle(11, 21, 2.0, P.LIT)
	p.window(6, 30, 3, 4); p.window(13, 30, 3, 4); _band(p, 3, 38, 16, BRONZE)
	return p


# 마석 공방: 원뿔 탑 + 큰 떠 있는 수정 + 관
func b_mana_grinder_3():
	var p = _base("mana_grinder", 30)
	p.rect(0, 0, 32, 53, CLR); p.rect(0, 0, 17, 68, CLR)
	p.wall_stone(2, 36, 17, 34, P.DSTONE)
	p.roof_cone(10.5, 15, 20, 20, P.PURPLE); _crystal(p, 10.5, 16, 12)
	_arch(p, 8, 41, 5, 8); _band(p, 2, 53, 17); p.door(7, 60, 6, 9, P.PURPLE)
	# 큰 수정과 받침
	p.wall_stone(21, 46, 8, 7, P.STONE); p.rect(20, 44, 10, 2, P.STONE[0])
	p.glow(25, 34, 7, MANA); _crystal(p, 25, 42, 16)
	p.line(19, 44, 21, 47, BRONZE)
	return p


## 푸른 수정: 가운데 cx, 바닥 y, 높이 h
func _crystal(p, cx: float, y: int, h: int) -> void:
	var r: float = h * 0.28
	p.poly([Vector2(cx - r, y - h * 0.35), Vector2(cx, y - h), Vector2(cx + r, y - h * 0.35), Vector2(cx, y)], MANA)
	p.poly([Vector2(cx, y - h), Vector2(cx + r, y - h * 0.35), Vector2(cx, y)], P.SLATE[0])
	p.poly([Vector2(cx - r * 0.6, y - h * 0.4), Vector2(cx - r * 0.1, y - h * 0.85), Vector2(cx - r * 0.1, y - h * 0.4)], P.WHITE)


# 큰 연금 공방: 탑 + 옆 온실
func b_alchemy_lab_2():
	var p = _base("alchemy_lab", 12)
	p.rect(0, 0, 32, 33, CLR)
	p.chimney(17, 13, 11, P.STONE, false); p.circle(19, 9, 2.0, Color(0.5, 0.95, 0.6, 0.7))
	p.wall_stone(4, 24, 16, 12, P.STONE); p.roof_cone(12, 5, 20, 19, P.PURPLE); _finial(p, 11.5, 5)
	p.window(7, 27, 3, 4); p.rect(7, 27, 3, 4, ACID); p.window(14, 27, 3, 4); p.rect(14, 27, 3, 4, ACID)
	# 온실
	p.rect(20, 33, 11, 11, P.TEAL[1]); p.poly([Vector2(19, 33), Vector2(25, 26), Vector2(32, 33)], P.TEAL[0])
	for i in [20, 25, 30]:
		p.vline(i, 32, 12, P.WHITE)
	p.hline(20, 38, 11, P.WHITE); p.bush(23, 42, 1.4); p.bush(28, 42, 1.4)
	return p


# 대연금 공방: 탑 둘 + 구름다리 + 큰 초록 플라스크
func b_alchemy_lab_3():
	var p = _base("alchemy_lab", 32)
	p.rect(0, 0, 32, 64, CLR)
	p.wall_stone(2, 30, 14, 46, P.STONE); p.roof_cone(9, 8, 18, 22, P.PURPLE); _finial(p, 8.5, 8)
	p.wall_stone(20, 42, 11, 23, P.DSTONE); p.roof_cone(25.5, 26, 13, 16, P.PURPLE); _finial(p, 25, 26)
	# 구름다리
	p.rect(15, 46, 6, 6, P.WOOD[1]); p.hline(15, 45, 6, P.WOOD[0]); p.hline(15, 51, 6, P.WOOD[2])
	p.rect(16, 47, 4, 2, P.LIT)
	for w in [[6, 34], [6, 46]]:
		_arch(p, w[0], w[1], 5, 7); p.rect(w[0], w[1] + 1, 5, 6, ACID); p.vline(w[0] + 2, w[1], 7, P.WOOD[2])
	_band(p, 2, 57, 14); p.door(6, 67, 6, 9, P.PURPLE)
	# 큰 플라스크 (작은 탑 앞)
	p.circle(25.5, 54, 4.6, P.DARK); p.circle(25.5, 54, 4, ACID); p.circle(24, 52.6, 1.3, P.WHITE); p.rect(24, 46, 3, 5, P.WHITE); p.rect(23, 45, 5, 1, P.WOOD[1])
	return p


# 큰 용광로: 뒤에 굴뚝 하나 더 + 쇠 지붕
func b_blast_furnace_2():
	var p = _base("blast_furnace", 12)
	p.rect(0, 0, 32, 20, CLR)
	for s in [4, 21]:
		p.wall_stone(s, 9, 6, 20, P.DSTONE); p.rect(s - 1, 7, 8, 3, BRONZE); p.circle(s + 4, 3, 2.0, Color(0.4, 0.38, 0.42, 0.8))
	p.poly([Vector2(5, 26), Vector2(9, 14), Vector2(23, 14), Vector2(27, 26)], P.DSTONE[0]); p.poly([Vector2(18, 14), Vector2(23, 14), Vector2(27, 26), Vector2(20, 26)], P.DSTONE[1])
	_band(p, 8, 15, 16, BRONZE); p.rect(13, 17, 6, 5, P.DARK); p.rect(14, 18, 4, 3, P.FIRE[1])
	return p


# 대용광로: 드워프 얼굴 화로 + 굴뚝 셋 + 금띠
func b_blast_furnace_3():
	var p = _base("blast_furnace", 26)
	p.rect(0, 0, 32, 40, CLR)
	for s in [[2, 16], [13, 9], [24, 16]]:
		p.wall_stone(s[0], s[1], 6, 30, P.DSTONE); p.rect(s[0] - 1, s[1] - 2, 8, 3, BRONZE); _band(p, s[0], s[1] + 6, 6); p.circle(s[0] + 4, s[1] - 6, 2.2, Color(0.4, 0.38, 0.42, 0.8))
	p.wall_stone(3, 30, 26, 34, P.DSTONE); _battlement(p, 2, 27, 28, P.DSTONE)
	_band(p, 3, 35, 26); _band(p, 3, 61, 26)
	# 얼굴: 눈 둘 + 수염 화구
	p.rect(8, 40, 5, 4, P.FIRE[2]); p.rect(9, 41, 3, 2, P.FIRE[1]); p.rect(19, 40, 5, 4, P.FIRE[2]); p.rect(20, 41, 3, 2, P.FIRE[1])
	p.hline(7, 38, 7, BRONZE); p.hline(18, 38, 7, BRONZE); p.rect(15, 41, 3, 7, BRONZE)
	p.poly([Vector2(7, 49), Vector2(25, 49), Vector2(27, 73), Vector2(5, 73)], BRONZE)
	for i in [9, 13, 18, 22]:
		p.vline(i, 51, 20, Color("7a4a1e"))
	p.rect(10, 60, 12, 13, P.OUT); p.rect(11, 63, 10, 10, P.FIRE[2]); p.rect(13, 65, 6, 6, P.FIRE[1]); p.rect(15, 67, 2, 3, P.FIRE[0])
	return p


# 명장의 공방: 위층 + 굴뚝
func b_artisan_workshop_2():
	var p = _base("artisan_workshop", 12)
	p.rect(0, 0, 32, 36, CLR)
	p.chimney(23, 5, 8, P.STONE, true)
	p.roof_side(3, 11, 26, 13, P.TEAL); _dormer(p, 10, 14, P.TEAL)
	p.wall_timber(3, 24, 26, 12, P.PLASTER, P.WOOD, false)
	p.window(6, 28, 4, 4); p.window(22, 28, 4, 4)
	_gear(p, 16, 30, 4)
	return p


# 거장의 공방: 돌 · 시계탑 · 큰 톱니
func b_artisan_workshop_3():
	var p = _base("artisan_workshop", 30)
	p.rect(0, 0, 32, 54, CLR)
	p.roof_side(12, 26, 18, 13, P.TEAL); p.wall_stone(12, 39, 17, 15, P.STONE)
	_arch(p, 20, 43, 6, 8)
	p.wall_stone(3, 24, 13, 30, P.STONE); p.roof_cone(9.5, 6, 16, 18, P.TEAL); _finial(p, 9, 6)
	p.circle(9.5, 32, 4.6, P.DARK); p.circle(9.5, 32, 3.9, P.WHITE); p.vline(9, 29, 4, P.DARK); p.hline(9, 32, 3, P.DARK)
	_band(p, 3, 39, 13); _gear(p, 9, 47, 4); _gear(p, 16, 48, 3)
	return p


## 금빛 톱니
func _gear(p, x: int, y: int, r: int) -> void:
	for d in [[0, -1], [1, 0], [0, 1], [-1, 0]]:
		p.rect(x - 1 + d[0] * r, y - 1 + d[1] * r, 2, 2, BRONZE)
	p.circle(x, y, r, P.GOLD); p.circle(x, y, r - 1.2, BRONZE); p.circle(x, y, 1.2, P.DARK)


# ════════ 마을 · 관청 ════════

# 회계소: 두 층 + 시계 박공
func b_tax_office_2():
	var p = _base("tax_office", 14)
	p.rect(0, 0, 32, 36, CLR)
	p.roof_side(2, 14, 28, 11, P.RED)
	p.wall_stone(3, 25, 26, 12, P.PLASTER)
	p.window(6, 28, 3, 5); p.window(23, 28, 3, 5)
	p.wall_stone(10, 17, 12, 20, P.PLASTER); p.roof_gable(10, 5, 12, 12, P.RED); _finial(p, 15.5, 4)
	p.circle(16, 22, 3.6, P.DARK); p.circle(16, 22, 3, P.WHITE); p.vline(16, 20, 3, P.DARK); p.hline(16, 22, 2, P.DARK)
	p.window(14, 29, 4, 5); _band(p, 3, 36, 26)
	return p


# 재무관청: 금빛 돔 + 흰 기둥 넷 + 넓은 계단
func b_tax_office_3():
	var p = _base("tax_office", 26)
	p.rect(0, 0, 32, 67, CLR)
	_finial(p, 15.5, 7)
	p.circle(16, 18, 9, P.THATCH[1], 11); p.circle(13, 15, 4.5, P.GOLD, 7); p.rect(6, 18, 20, 12, CLR)
	for i in [11, 16, 21]:
		p.vline(i, 9, 9, P.THATCH[2])
	p.wall_stone(7, 18, 18, 10, P.PLASTER); _band(p, 6, 18, 20)
	for i in [9, 15, 21]:
		p.window(i, 21, 2, 4)
	p.wall_stone(4, 28, 24, 12, P.PLASTER); p.hline(3, 28, 26, P.WHITE)
	# 박공 앞면
	p.poly([Vector2(1, 38), Vector2(16, 27), Vector2(31, 38)], P.WHITE); p.poly([Vector2(6, 37), Vector2(16, 30), Vector2(26, 37)], P.PLASTER[1])
	p.circle(16, 35, 2, P.GOLD); p.rect(1, 38, 30, 3, P.WHITE); _band(p, 1, 40, 30)
	p.wall_stone(3, 42, 26, 25, P.PLASTER)
	p.window(8, 47, 3, 7); p.window(21, 47, 3, 7); p.door(13, 58, 6, 9, P.RED)
	for i in [3, 11, 19, 26]:
		p.rect(i, 42, 3, 25, P.WHITE); p.vline(i + 2, 42, 25, P.PLASTER[2]); p.rect(i - 1, 65, 5, 2, P.STONE[0])
	return p


# 큰 대장간: 위층 + 굴뚝 둘
func b_smithy_2():
	var p = _base("smithy", 12)
	p.rect(0, 0, 30, 48, CLR); p.rect(0, 0, 48, 40, CLR)
	p.chimney(7, 7, 9, P.STONE, true); p.chimney(22, 7, 9, P.STONE, true)
	p.wall_timber(3, 32, 26, 16, P.PLASTER, P.WOOD, false)
	p.roof_side(3, 15, 26, 17, P.SLATE); _dormer(p, 16, 20, P.SLATE)
	p.window(6, 37, 4, 5); p.window(14, 37, 4, 5); p.window(22, 37, 4, 5)
	# 화덕 헛간: 기와 지붕 + 벽돌 굴뚝
	p.wall_stone(35, 22, 6, 18, P.RED); p.rect(34, 20, 8, 3, P.STONE[0])
	p.poly([Vector2(29, 37), Vector2(46, 41), Vector2(47, 50), Vector2(29, 46)], P.SLATE[1]); p.line(29, 38, 46, 42, P.SLATE[0]); p.line(29, 46, 46, 50, P.WOOD[2])
	return p


# 명장의 대장간: 돌 성채 같은 대장간 + 박공 화덕 + 황금 모루
func b_smithy_3():
	var p = _base("smithy", 28)
	p.rect(0, 0, 48, 64, CLR); p.rect(0, 0, 30, 84, CLR)
	# 뒤 큰 굴뚝
	p.wall_stone(20, 8, 8, 30, P.DSTONE); p.rect(19, 5, 10, 4, P.STONE[0]); _band(p, 20, 14, 8, BRONZE); p.circle(25, 1, 2.0, P.SMOKE[0])
	p.wall_stone(3, 36, 26, 48, P.STONE); p.roof_gable(3, 14, 26, 22, P.SLATE, P.STONE); _finial(p, 15.5, 13)
	# 황금 모루 문장
	p.rect(11, 28, 10, 3, P.GOLD); p.rect(14, 31, 4, 3, P.GOLD); p.rect(12, 34, 8, 2, P.THATCH[1])
	for i in [6, 14, 22]:
		_arch(p, i, 43, 4, 8)
	_band(p, 3, 56, 26, BRONZE)
	p.door(6, 75, 6, 9, P.WOOD); _arch(p, 17, 66, 8, 9)
	p.banner(14, 58, 14, P.RED)
	# 화덕 날개
	p.wall_stone(29, 52, 17, 14, P.STONE); p.roof_gable(29, 34, 17, 18, P.SLATE, P.DSTONE)
	p.circle(37.5, 46, 2.6, P.DARK); p.circle(37.5, 46, 2, P.FIRE[1])
	p.rect(29, 62, 3, 22, P.STONE[0]); p.rect(43, 62, 3, 22, P.STONE[0]); _band(p, 29, 62, 17, BRONZE)
	return p


# 큰 동료 숙소: 통나무 숙소 + 천막 하나
func b_barracks_rest_2():
	var p = _base("barracks_rest", 14)
	p.rect(0, 0, 27, 40, CLR)
	p.chimney(4, 8, 8, P.STONE, true)
	p.roof_side(2, 14, 20, 12, P.TEAL); p.wall_planks(2, 26, 19, 14, P.LOG)
	p.door(9, 32, 5, 8); p.window(4, 30, 3, 4); p.window(16, 30, 3, 4)
	p.poly([Vector2(20, 40), Vector2(26, 22), Vector2(32, 40)], P.PLASTER[0]); p.poly([Vector2(26, 22), Vector2(32, 40), Vector2(28, 40)], P.PLASTER[1]); p.poly([Vector2(24, 40), Vector2(26, 31), Vector2(28, 40)], P.DARK)
	return p


# 동료 회관: 돌 · 나무 두 층 회관 + 방패 문장 + 깃발 둘
func b_barracks_rest_3():
	var p = _base("barracks_rest", 30)
	p.rect(0, 0, 32, 55, CLR)
	p.chimney(24, 8, 8, P.STONE, true)
	p.wall_timber(3, 28, 26, 13, P.PLASTER, P.WOOD, false); p.wall_stone(3, 41, 26, 15, P.STONE)
	p.roof_side(2, 14, 28, 14, P.TEAL)
	p.wall_timber(10, 24, 12, 17, P.PLASTER, P.WOOD, false); p.roof_gable(10, 9, 12, 15, P.TEAL); _finial(p, 15.5, 8)
	p.circle(16, 32, 4, P.DARK); p.circle(16, 32, 3.2, P.TEAL[1]); p.vline(16, 29, 6, P.GOLD); p.hline(14, 32, 5, P.GOLD)
	p.window(5, 32, 3, 5); p.window(24, 32, 3, 5)
	p.door(13, 47, 6, 9, P.TEAL); p.window(6, 46, 3, 5); p.window(23, 46, 3, 5)
	p.banner(1, 36, 18, P.TEAL); p.banner(26, 40, 14, P.TEAL)
	return p


# 높은 교수대: 돌 단 + 두 기둥 + 올가미 둘
func b_gallows_2():
	var p = mk(16, 38)
	p.wall_stone(1, 30, 14, 7, P.STONE); p.rect(0, 28, 16, 3, P.WOOD[0]); p.hline(0, 30, 16, P.WOOD[2])
	for i in [1, 13]:
		p.vline(i, 4, 24, P.WOOD[1]); p.vline(i + 1, 4, 24, P.WOOD[2])
	p.rect(0, 3, 16, 2, P.WOOD[1]); p.hline(0, 5, 16, P.WOOD[2]); p.line(3, 9, 6, 6, P.WOOD[2]); p.line(12, 9, 9, 6, P.WOOD[2])
	for i in [5, 10]:
		p.vline(i, 6, 8, P.THATCH[1]); p.circle(i + 0.5, 15.5, 1.9, P.THATCH[1]); p.px(i, 15, CLR)
	p.rect(4, 26, 8, 2, P.WOOD[2])
	return p


# 처형대: 검은 돌 단 + 단두대 + 붉은 깃발
func b_gallows_3():
	var p = mk(16, 48)
	p.wall_stone(0, 37, 16, 10, P.DSTONE); p.rect(0, 35, 16, 3, P.STONE[0]); p.hline(0, 37, 16, P.STONE[2]); _band(p, 0, 42, 16)
	for i in [3, 11]:
		p.vline(i, 8, 27, P.LOG[1]); p.vline(i + 1, 8, 27, P.LOG[2])
	p.rect(2, 5, 12, 4, P.LOG[1]); p.hline(2, 5, 12, P.LOG[0]); p.px(7, 4, P.RED[0]); p.px(8, 4, P.RED[0])
	p.poly([Vector2(5, 10), Vector2(11, 10), Vector2(11, 14), Vector2(5, 18)], P.STONE[0]); p.line(5, 17, 10, 14, P.WHITE); p.rect(5, 9, 6, 2, P.DSTONE[2])
	p.rect(3, 27, 10, 4, P.WOOD[1]); p.circle(8, 29, 1.4, P.DARK); p.rect(5, 32, 6, 3, P.THATCH[1]); p.hline(5, 33, 6, P.THATCH[2])
	p.px(6, 36, P.RED[1]); p.px(9, 36, P.RED[1])
	p.n_rect(0, 14, 2, 56, P.WOOD[2]); p.rect(14, 12, 2, 9, P.RED[1]); p.rect(0, 12, 2, 9, P.RED[1]); p.px(0, 15, P.GOLD); p.px(15, 15, P.GOLD)
	return p


# 큰 병원: 가운데 박공 + 세 층
func b_hospital_2():
	var p = _base("hospital", 14)
	p.rect(0, 0, 48, 40, CLR)
	p.chimney(8, 6, 8, P.STONE, false); p.chimney(37, 6, 8, P.STONE, false)
	p.roof_side(3, 13, 42, 14, P.SLATE); p.wall_timber(3, 27, 42, 14, P.PLASTER, P.WOOD, false)
	for i in [6, 38]:
		p.window(i, 31, 4, 5)
	p.wall_timber(15, 24, 18, 17, P.PLASTER, P.WOOD, false); p.roof_gable(15, 6, 18, 18, P.SLATE)
	_blood(p, 24, 16)
	p.window(18, 31, 3, 5); p.window(27, 31, 3, 5)
	return p


## 병원 표시: 흰 네모 + 핏방울 (가운데 cx, cy)
func _blood(p, cx: int, cy: int) -> void:
	p.rect(cx - 4, cy - 4, 8, 8, P.WHITE); p.box(cx - 5, cy - 5, 10, 10, P.OUT)
	p.circle(cx, cy + 0.8, 2.2, P.RED[1]); p.px(cx, cy - 3, P.RED[1]); p.px(cx - 1, cy - 2, P.RED[1]); p.px(cx, cy - 2, P.RED[1])


# 대병원: 흰 돌 건물 + 원뿔 탑 둘 + 큰 아치 문
func b_hospital_3():
	var p = _base("hospital", 32)
	p.rect(0, 0, 48, 85, CLR)
	p.roof_side(6, 22, 36, 14, P.SLATE); p.wall_stone(6, 36, 36, 49, P.PLASTER)
	for s in [1, 35]:
		p.wall_stone(s, 30, 12, 55, P.PLASTER); p.roof_cone(s + 6, 10, 14, 19, P.SLATE); _finial(p, s + 5.5, 10)
		for y in [36, 51, 67]:
			_arch(p, s + 4, y, 4, 8)
		_band(p, s, 47, 12); _band(p, s, 63, 12)
	p.wall_stone(14, 33, 20, 52, P.PLASTER); p.roof_gable(14, 13, 20, 20, P.SLATE)
	_blood(p, 24, 25)
	for y in [39, 53]:
		_arch(p, 17, y, 4, 8); _arch(p, 27, y, 4, 8)
	_band(p, 14, 65, 20)
	p.door(19, 74, 10, 11, P.RED); p.lantern(16, 69, Color("e85a4a")); p.lantern(31, 69, Color("e85a4a"))
	return p


# 병영: 막사 두 층 + 돌 망루 하나
func b_military_2():
	var p = _base("military", 12)
	p.rect(0, 0, 48, 34, CLR)
	p.roof_side(13, 14, 30, 12, P.RED); p.wall_timber(13, 26, 29, 9, P.PLASTER, P.WOOD, false)
	for i in [16, 25, 34]:
		p.window(i, 29, 4, 3)
	p.wall_stone(2, 12, 11, 40, P.STONE); _battlement(p, 1, 9, 13, P.STONE)
	p.rect(6, 19, 3, 5, P.DARK); p.rect(6, 33, 3, 5, P.DARK)
	p.banner(6, 1, 9, P.RED); p.banner(41, 10, 17, P.RED)
	return p


# 요새: 돌 성벽 + 탑 둘 + 가운데 성채
func b_military_3():
	var p = _base("military", 28)
	p.rect(0, 0, 48, 78, CLR)
	p.wall_stone(12, 24, 24, 42, P.STONE); _battlement(p, 11, 20, 26, P.STONE); p.banner(23, 5, 16, P.RED)
	for i in [15, 22, 29]:
		_arch(p, i, 29, 4, 8)
	p.rect(14, 42, 20, 14, P.RED[1]); p.box(14, 42, 20, 14, P.GOLD)
	p.line(18, 45, 29, 53, P.STONE[0]); p.line(29, 45, 18, 53, P.STONE[0])
	for s in [1, 36]:
		p.wall_stone(s, 31, 11, 59, P.STONE); _battlement(p, s - 1, 27, 13, P.STONE)
		p.rect(s + 4, 37, 3, 6, P.DARK); p.rect(s + 4, 52, 3, 6, P.DARK); _band(p, s, 47, 11, BRONZE)
		p.banner(s + 5, 16, 12, P.RED)
	# 앞 성벽 + 문
	p.wall_stone(12, 66, 24, 24, P.STONE); _battlement(p, 12, 62, 24, P.STONE)
	p.circle(24, 76, 7, P.DARK, 6); p.rect(17, 76, 14, 14, P.DARK)
	for i in range(18, 31, 3):
		p.vline(i, 72, 18, P.DSTONE[0])
	for j in [76, 82, 87]:
		p.hline(17, j, 14, P.DSTONE[1])
	return p


# 큰 마구간: 다락 있는 높은 지붕 + 말 머리 간판
func b_stable_2():
	var p = _base("stable", 12)
	p.rect(0, 0, 48, 30, CLR)
	p.roof_side(3, 15, 36, 15, P.RED)
	p.wall_planks(14, 18, 14, 12, P.WOOD); p.roof_gable(14, 5, 14, 13, P.RED, P.WOOD)
	p.rect(17, 19, 8, 9, P.DARK); p.rect(17, 24, 8, 4, P.THATCH[0]); p.hline(17, 26, 8, P.THATCH[1])
	_dormer(p, 8, 19, P.RED); _dormer(p, 34, 19, P.RED)
	p.rect(39, 34, 8, 6, P.THATCH[0]); p.hline(39, 37, 8, P.THATCH[1])
	return p


# 역마차 마구간: 돌 밑단 + 시계탑 + 마차
func b_stable_3():
	var p = _base("stable", 26)
	p.rect(0, 0, 48, 44, CLR); p.rect(1, 62, 26, 9, CLR); p.yard(1, 62, 46, 9, P.STONE)
	p.roof_side(2, 28, 44, 16, P.SLATE); _dormer(p, 9, 32, P.SLATE); _dormer(p, 38, 32, P.SLATE)
	p.wall_timber(17, 18, 13, 26, P.PLASTER, P.WOOD, false); p.roof_gable(17, 5, 13, 13, P.SLATE); _finial(p, 23, 4)
	p.circle(23.5, 25, 4, P.DARK); p.circle(23.5, 25, 3.3, P.WHITE); p.vline(23, 22, 4, P.DARK); p.hline(23, 25, 3, P.DARK)
	p.window(20, 34, 6, 5)
	p.wall_stone(39, 44, 8, 18, P.STONE); p.window(41, 49, 4, 5)
	# 마차
	p.rect(6, 57, 17, 8, P.PURPLE[1]); p.rect(6, 56, 17, 2, P.GOLD); p.rect(9, 59, 4, 4, P.LIT); p.rect(16, 59, 4, 4, P.LIT); p.box(6, 57, 17, 8, P.OUT)
	for x in [10, 19]:
		p.circle(x, 66, 3, P.OUT); p.circle(x, 66, 2, P.WOOD[0]); p.circle(x, 66, 0.8, P.OUT)
	return p


# 지붕 우물: 네모 돌 우물 + 넓은 기와 지붕
func b_well_2():
	var p = mk(16, 34)
	p.wall_stone(1, 23, 14, 9, P.STONE); p.rect(0, 21, 16, 3, P.STONE[0]); p.rect(3, 21, 10, 2, P.WATER[1]); p.hline(4, 21, 4, P.WATER[0])
	p.vline(1, 11, 11, P.WOOD[1]); p.vline(14, 11, 11, P.WOOD[2])
	p.hline(2, 14, 12, P.WOOD[1]); p.vline(8, 14, 4, P.DSTONE[2]); p.rect(6, 17, 4, 4, P.WOOD[0]); p.hline(6, 19, 4, P.DSTONE[2])
	p.roof_side(1, 3, 14, 9, P.RED)
	return p


# 맑은 샘: 흰 돌 정자 + 둥근 물받이 + 물줄기
func b_well_3():
	var p = mk(16, 42)
	p.circle(8, 35, 7.8, P.STONE[2], 5); p.circle(8, 34, 7.8, P.WHITE, 4.6); p.circle(8, 33.5, 6, P.WATER[1], 3); p.circle(6, 33, 2.5, P.WATER[0], 1)
	p.vline(7, 24, 9, P.WATER[0]); p.vline(8, 24, 9, P.WHITE); p.px(5, 31, P.WHITE); p.px(10, 31, P.WHITE)
	for i in [1, 13]:
		p.rect(i, 16, 2, 17, P.WHITE); p.vline(i + 1, 16, 17, P.STONE[1])
	p.rect(0, 14, 16, 3, P.WHITE); p.hline(0, 16, 16, P.STONE[1]); p.rect(6, 17, 4, 5, P.STONE[0]); p.px(7, 22, P.WATER[0]); p.px(8, 22, P.WATER[0])
	p.circle(8, 14, 7, P.SLATE[1], 9); p.rect(0, 14, 16, 0, CLR); p.circle(5.5, 11, 3, P.SLATE[0], 5)
	p.rect(0, 14, 16, 3, P.WHITE); p.hline(0, 16, 16, P.STONE[1]); p.rect(3, 17, 10, 7, CLR); p.rect(6, 17, 4, 4, P.STONE[0]); p.vline(7, 21, 12, P.WATER[0]); p.vline(8, 21, 12, P.WHITE)
	_finial(p, 7.5, 5)
	return p


# 큰 치료소: 위층 + 약초 온실
func b_herb_hut_2():
	var p = _base("herb_hut", 12)
	p.rect(0, 0, 32, 36, CLR); p.rect(24, 0, 8, 48, CLR)
	p.chimney(5, 6, 8, P.STONE, true)
	p.roof_side(3, 12, 20, 13, P.GREEN); p.wall_timber(4, 25, 18, 11, P.PLASTER, P.WOOD, false)
	p.window(6, 28, 4, 4); p.window(16, 28, 4, 4)
	# 온실 (오른쪽)
	p.rect(23, 37, 8, 14, P.TEAL[1]); p.poly([Vector2(22, 38), Vector2(24, 31), Vector2(32, 38)], P.TEAL[0])
	for i in [23, 27, 30]:
		p.vline(i, 37, 14, P.WHITE)
	p.hline(23, 43, 8, P.WHITE); p.bush(25.5, 49, 1.8); p.bush(29, 49, 1.8); p.px(25, 48, P.PURPLE[0])
	return p


# 요양원: 흰 두 층 + 긴 발코니 + 초록 박공 셋
func b_herb_hut_3():
	var p = _base("herb_hut", 26)
	p.rect(0, 0, 32, 65, CLR)
	p.roof_side(2, 14, 28, 13, P.GREEN); p.wall_timber(3, 27, 26, 15, P.PLASTER, [P.WHITE, P.STONE[0], P.STONE[2]], false); p.wall_stone(3, 42, 26, 23, P.PLASTER)
	_dormer(p, 6, 17, P.GREEN); _dormer(p, 26, 17, P.GREEN)
	p.wall_stone(10, 22, 12, 20, P.PLASTER); p.roof_gable(10, 7, 12, 15, P.GREEN); _finial(p, 15.5, 6)
	p.sign_board(13, 23, 6, 6); p.rect(15, 24, 2, 4, P.GREEN[1]); p.rect(14, 25, 4, 2, P.GREEN[1])
	p.window(5, 31, 3, 5); p.window(24, 31, 3, 5); p.window(14, 33, 4, 5)
	p.rect(2, 42, 28, 2, P.WHITE); p.hline(2, 38, 28, P.WHITE)
	for i in range(2, 31, 3):
		p.vline(i, 38, 5, P.WHITE)
	p.door(13, 56, 6, 9, P.GREEN); _arch(p, 6, 50, 4, 9); _arch(p, 22, 50, 4, 9)
	return p


# 큰 목욕탕: 위층 + 굴뚝 김
func b_bathhouse_2():
	var p = _base("bathhouse", 12)
	p.rect(0, 0, 32, 40, CLR)
	p.wall_stone(22, 7, 6, 14, P.STONE); p.rect(21, 5, 8, 3, P.STONE[0]); p.circle(26, 2, 1.8, Color(1, 1, 1, 0.55))
	p.roof_side(3, 14, 26, 13, P.TEAL); p.wall_timber(3, 27, 26, 13, P.PLASTER, P.WOOD, false)
	_wave(p, 9, 31)
	p.window(5, 31, 2, 4); p.window(25, 31, 2, 4)
	return p


## 목욕탕 물결 간판
func _wave(p, x: int, y: int) -> void:
	p.rect(x, y, 14, 6, P.WHITE); p.box(x - 1, y - 1, 16, 8, P.OUT)
	for k in 3:
		p.line(x + 1 + k * 4, y + 4, x + 3 + k * 4, y + 2, P.WATER[1]); p.line(x + 3 + k * 4, y + 2, x + 5 + k * 4, y + 4, P.WATER[1])


# 온천탕: 둥근 청록 돔 + 흰 기둥 + 큰 탕
func b_bathhouse_3():
	var p = _base("bathhouse", 24)
	p.rect(0, 0, 32, 65, CLR)
	_finial(p, 15.5, 9)
	p.circle(16, 22, 11, P.TEAL[2], 14); p.circle(15.5, 22, 10.3, P.TEAL[1], 13); p.circle(12, 17, 4, P.TEAL[0], 7)
	p.rect(0, 23, 32, 14, CLR)
	for x in [4, 28]:
		p.circle(x, 34, 4, P.TEAL[1], 6); p.circle(x - 1, 32, 1.6, P.TEAL[0], 3)
	p.wall_stone(6, 23, 20, 14, P.PLASTER); _band(p, 5, 23, 22)
	_wave(p, 9, 28)
	p.wall_stone(1, 36, 30, 29, P.PLASTER); _band(p, 0, 36, 32)
	for i in [1, 9, 20, 28]:
		p.rect(i, 39, 3, 26, P.WHITE); p.vline(i + 2, 39, 26, P.PLASTER[2])
	_arch(p, 5, 46, 3, 9); _arch(p, 24, 46, 3, 9)
	p.door(13, 55, 6, 10, P.TEAL)
	p.steam(6, 14); p.steam(26, 13)
	return p


# 주점: 세 층 + 큰 간판
func b_tavern_2():
	var p = _base("tavern", 12)
	p.rect(0, 0, 32, 30, CLR)
	p.chimney(22, 3, 10, P.STONE, true)
	p.wall_timber(3, 22, 26, 9, P.PLASTER, P.WOOD, false); p.roof_gable(3, 4, 26, 18, P.RED)
	p.window(14, 14, 4, 4)
	for i in [6, 14, 22]:
		p.window(i, 25, 3, 4)
	_awning(p, 3, 43, 26, P.RED)
	return p


# 대주점: 돌 · 나무 네 층 + 발코니 + 큰 맥주통 간판
func b_tavern_3():
	var p = _base("tavern", 28)
	p.rect(0, 0, 32, 75, CLR)
	p.chimney(4, 8, 9, P.STONE, true); p.chimney(25, 8, 9, P.STONE, true)
	p.roof_side(2, 15, 28, 15, P.PLUM); _dormer(p, 8, 19, P.PLUM); _dormer(p, 24, 19, P.PLUM)
	p.wall_timber(3, 30, 26, 25, P.PLASTER, P.WOOD, false); p.wall_stone(3, 55, 26, 20, P.STONE)
	for i in [5, 23]:
		p.window(i, 34, 4, 5); p.window(i, 46, 4, 4)
	# 큰 술통 간판
	p.circle(16, 38, 5.6, P.WOOD[2]); p.circle(16, 38, 4.8, P.WOOD[0]); p.vline(14, 34, 9, P.WOOD[1]); p.vline(18, 34, 9, P.WOOD[1]); p.rect(14, 36, 4, 5, P.GOLD); p.rect(14, 35, 4, 2, P.WHITE); p.px(18, 38, P.GOLD)
	# 발코니
	p.rect(1, 54, 30, 2, P.WOOD[2]); p.hline(1, 50, 30, P.WOOD[0])
	for i in range(1, 31, 3):
		p.vline(i, 50, 5, P.WOOD[0])
	p.door(13, 66, 6, 9, P.PLUM); _arch(p, 5, 61, 6, 8); _arch(p, 22, 61, 6, 8)
	p.lantern(12, 58); p.lantern(20, 58)
	return p


# 잡화점: 위층 + 넓은 초록 차양
func b_shop_2():
	var p = _base("shop", 14)
	p.rect(0, 0, 32, 41, CLR)
	p.roof_side(3, 9, 26, 14, P.TEAL); _dormer(p, 16, 13, P.TEAL); p.chimney(5, 4, 7, P.STONE, true)
	p.wall_timber(4, 23, 24, 19, P.PLASTER, P.WOOD, false)
	p.window(7, 29, 4, 5); p.window(21, 29, 4, 5)
	p.sign_board(13, 28, 7, 7); p.circle(16.5, 31.5, 2.4, P.GOLD); p.px(16, 31, P.THATCH[2])
	return p


# 상회: 돌 건물 + 둥근 탑 + 큰 진열창 + 금화 문장
func b_shop_3():
	var p = _base("shop", 30)
	p.rect(0, 0, 32, 57, CLR)
	p.wall_stone(3, 32, 26, 26, P.PLASTER); p.roof_side(11, 18, 19, 14, P.TEAL); _dormer(p, 24, 22, P.TEAL)
	# 모서리 탑
	p.wall_stone(2, 26, 12, 32, P.STONE); p.roof_cone(8, 7, 15, 19, P.TEAL); _finial(p, 7.5, 7)
	_arch(p, 6, 30, 4, 8); _arch(p, 6, 45, 4, 8); _band(p, 2, 41, 12)
	p.window(17, 36, 4, 5); p.window(24, 36, 4, 5); _band(p, 14, 44, 15)
	p.circle(21.5, 51, 4.6, P.THATCH[2]); p.circle(21.5, 51, 3.8, P.GOLD); p.rect(21, 49, 1, 4, P.THATCH[2])
	p.banner(28, 20, 16, P.RED)
	return p


# 은빛 동상: 은빛 소녀 + 높은 받침 + 등불
func b_lord_statue_2():
	var p = _base("lord_statue", 12)
	_recolor(p, 0, 46, P.DSTONE, P.STONE)
	var top: Image = p.img.get_region(Rect2i(0, 0, 96, 92))
	p.rect(0, 0, 48, 46, CLR); p.img.blit_rect(top, Rect2i(0, 24, 96, 68), Vector2i(0, 0))
	p.wall_stone(16, 34, 16, 13, P.STONE); p.rect(14, 33, 20, 2, P.WHITE); p.hline(14, 46, 20, P.WHITE)
	p.circle(24, 40, 3.4, P.SLATE[1]); p.circle(24, 40, 2.4, P.WHITE); p.circle(25.4, 39.2, 2.2, P.SLATE[1])
	for x in [9, 37]:
		p.rect(x, 48, 3, 14, P.DSTONE[1]); p.lantern(x + 1, 43)
	return p


# 금빛 동상: 금빛 소녀 + 기둥 넷 + 붉은 깃발 + 물
func b_lord_statue_3():
	var p = _base("lord_statue", 24)
	_recolor(p, 0, 58, P.DSTONE, [Color("ffe99a"), P.GOLD, P.THATCH[1]])
	var top: Image = p.img.get_region(Rect2i(0, 0, 96, 116))
	p.rect(0, 0, 48, 58, CLR); p.img.blit_rect(top, Rect2i(0, 46, 96, 70), Vector2i(0, 2))
	p.wall_stone(15, 35, 18, 24, P.DSTONE); p.rect(13, 34, 22, 2, P.WHITE); _band(p, 14, 57, 20)
	p.moon(43, 82); _band(p, 15, 39, 18)
	for x in [5, 39]:
		p.rect(x, 36, 4, 38, P.WHITE); p.vline(x + 3, 36, 38, P.STONE[1]); p.rect(x - 1, 34, 6, 3, P.STONE[0]); p.rect(x - 1, 72, 6, 3, P.STONE[0])
		p.circle(x + 2, 31, 2.4, P.FIRE[2], 3); p.circle(x + 2, 31, 1.4, P.FIRE[1], 2)
		p.rect(x, 42, 4, 14, P.RED[1]); p.rect(x + 1, 46, 2, 3, P.GOLD)
	return p


## 위쪽 줄 y0 ~ y1 (예전 단위)의 재질 색을 바꿈
func _recolor(p, y0: int, y1: int, from: Array, to: Array) -> void:
	for y in range(y0 * 2, y1 * 2):
		for x in p.W:
			var c: Color = p.img.get_pixel(x, y)
			for k in 3:
				if c.a > 0.9 and c.to_html(false) == from[k].to_html(false):
					p.img.set_pixel(x, y, to[k])


# ════════ 방어 ════════

# 높은 망루: 돌 밑단 + 두 층 발판
func b_watchtower_2():
	var p = _base("watchtower", 10)
	p.wall_stone(4, 50, 24, 19, P.STONE); _battlement(p, 3, 46, 26, P.STONE); p.door(13, 61, 5, 8)
	p.rect(3, 34, 26, 2, P.WOOD[0]); p.hline(3, 36, 26, P.WOOD[2]); p.banner(24, 37, 9, P.RED)
	return p


# 감시탑: 돌탑 + 큰 등불방 + 푸른 원뿔 지붕
func b_watchtower_3():
	var p = mk(32, 86)
	p.yard(2, 77, 28, 8, P.STONE)
	p.poly([Vector2(8, 36), Vector2(24, 36), Vector2(27, 82), Vector2(5, 82)], P.STONE[0])
	p.poly([Vector2(19, 36), Vector2(24, 36), Vector2(27, 82), Vector2(20, 82)], P.STONE[1])
	for j in range(40, 82, 5):
		p.hline(7, j, 19, P.STONE[2])
	_battlement(p, 4, 31, 24, P.STONE)
	p.rect(7, 20, 18, 11, P.WOOD[2]); p.rect(9, 22, 6, 8, P.LIT); p.rect(17, 22, 6, 8, P.LIT); p.rect(9, 27, 6, 3, P.LIT2); p.rect(17, 27, 6, 3, P.LIT2)
	p.roof_cone(16, 5, 24, 15, P.SLATE); _finial(p, 15.5, 5)
	p.rect(15, 46, 3, 6, P.DARK); p.rect(15, 58, 3, 6, P.DARK); p.door(13, 73, 6, 9)
	p.banner(5, 44, 14, P.SLATE); p.banner(22, 44, 14, P.SLATE)
	return p


# 쇠못 바리케이드: 높은 탑 + 쇠못
func b_castle_gate_2():
	var p = _base("castle_gate", 8)
	p.rect(0, 0, 32, 22, CLR)
	for t in [1, 23]:
		p.wall_stone(t, 14, 8, 10, P.STONE); _battlement(p, t - 1, 10, 10, P.STONE); _band(p, t, 28, 8, BRONZE); _band(p, t, 44, 8, BRONZE)
		p.banner(t + 3, 2, 9, P.RED)
	p.wall_stone(9, 24, 14, 6, P.STONE); _battlement(p, 9, 20, 14, P.STONE)
	for i in range(1, 31, 4):
		p.poly([Vector2(i, 62), Vector2(i + 1.5, 54), Vector2(i + 3, 62)], P.STONE[0]); p.vline(i + 2, 58, 4, P.STONE[2])
	return p


# 철갑 바리케이드: 원뿔 탑 둘 + 쇠문 + 문장
func b_castle_gate_3():
	var p = mk(32, 78)
	p.yard(1, 72, 30, 5, P.STONE)
	p.wall_stone(8, 32, 16, 42, P.DSTONE); _battlement(p, 8, 28, 16, P.DSTONE)
	p.circle(16, 50, 7, P.DARK, 7); p.rect(9, 50, 14, 24, P.DARK); p.rect(10, 50, 12, 24, P.DSTONE[1]); p.circle(16, 50, 6, P.DSTONE[1], 6); p.vline(16, 44, 30, P.DARK)
	for j in [50, 58, 66]:
		p.rect(10, j, 12, 2, BRONZE); p.px(12, j, P.GOLD); p.px(19, j, P.GOLD)
	p.circle(16, 37, 3.6, P.DARK); p.circle(16, 37, 2.8, P.RED[1]); p.px(16, 37, P.GOLD)
	for t in [0, 22]:
		p.wall_stone(t, 26, 10, 48, P.DSTONE); p.roof_cone(t + 5, 9, 11, 16, P.RED); _finial(p, t + 4.5, 9)
		p.rect(t + 4, 33, 2, 5, P.LIT2); p.rect(t + 4, 48, 2, 5, P.DARK); _band(p, t, 43, 10); _band(p, t, 60, 10)
	return p


# 쌍석궁 망대: 석궁 둘 + 넓은 위
func b_crossbow_tower_2():
	var p = _base("crossbow_tower", 10)
	p.rect(0, 0, 32, 28, CLR)
	p.rect(2, 26, 28, 7, P.STONE[0]); p.hline(2, 32, 28, P.STONE[2]); _battlement(p, 2, 22, 28, P.STONE); _band(p, 6, 42, 20, BRONZE)
	for c in [8, 23]:
		_bow(p, c, 12, 7)
	return p


## 석궁: 가운데 cx, 위 y, 반 폭 r
func _bow(p, cx: int, y: int, r: int, m: Array = []) -> void:
	var w: Array = P.WOOD if m.is_empty() else m
	p.rect(cx - 1, y, 3, 12, w[1]); p.vline(cx - 1, y, 12, w[2])
	p.line(cx - r, y + 5, cx - 1, y + 1, w[2]); p.line(cx + r, y + 5, cx + 1, y + 1, w[2])
	p.line(cx - r, y + 5, cx, y + 9, P.WHITE); p.line(cx + r, y + 5, cx, y + 9, P.WHITE)
	p.vline(cx, y - 5, 6, P.STONE[0]); p.px(cx, y - 6, P.WHITE)


# 대석궁 망대: 검은 돌탑 + 금 장식 거대 석궁
func b_crossbow_tower_3():
	var p = mk(32, 84)
	p.yard(2, 76, 28, 7, P.STONE)
	p.wall_stone(5, 34, 22, 46, P.DSTONE); p.rect(3, 72, 26, 8, P.STONE[1]); p.hline(3, 72, 26, P.STONE[0])
	p.rect(1, 30, 30, 6, P.DSTONE[0]); p.hline(1, 35, 30, P.DSTONE[2]); _battlement(p, 1, 26, 30, P.DSTONE); _band(p, 1, 33, 30)
	_bow(p, 16, 13, 15, [P.GOLD, BRONZE, Color("7a4a1e")]); p.rect(14, 20, 5, 8, BRONZE); _band(p, 14, 23, 5)
	for x in [9, 20]:
		p.rect(x, 42, 3, 6, P.LIT2); p.box(x - 1, 41, 5, 8, P.DARK)
	p.banner(14, 40, 16, P.RED); p.door(13, 71, 6, 9, P.RED)
	return p


# ════════ 밤 · 모험 ════════

# 큰 연회장: 원뿔 탑 둘을 더한 홀
func b_lord_hall_2():
	var p = _base("lord_hall", 10)
	for s in [0, 37]:
		p.wall_stone(s, 30, 11, 36, P.PLASTER); p.roof_cone(s + 5.5, 12, 12, 17, P.PURPLE); _finial(p, s + 5, 12)
		_arch(p, s + 4, 35, 3, 8); _arch(p, s + 4, 50, 3, 8); _band(p, s, 46, 11)
	return p


# 달빛 연회장: 세 층 + 큰 초승달 + 높은 탑 셋
func b_lord_hall_3():
	var p = _base("lord_hall", 32)
	p.rect(0, 0, 48, 62, CLR)
	p.roof_side(4, 32, 40, 14, P.PURPLE); p.wall_stone(4, 46, 40, 17, P.PLASTER); _band(p, 3, 60, 42)
	for i in [13, 32]:
		_arch(p, i, 49, 4, 8)
	p.wall_stone(16, 30, 16, 32, P.PLASTER); p.roof_cone(24, 8, 20, 21, P.PURPLE); _finial(p, 23.5, 8)
	p.circle(24, 41, 6.4, P.DARK); p.circle(24, 41, 5.6, P.PURPLE[2]); p.circle(23, 41, 4.4, P.LIT); p.circle(25.4, 40, 3.8, P.PURPLE[2])
	p.window(20, 52, 3, 5); p.window(25, 52, 3, 5)
	for s in [0, 37]:
		p.wall_stone(s, 38, 11, 50, P.PLASTER); p.roof_cone(s + 5.5, 19, 12, 18, P.PURPLE); _finial(p, s + 5, 19)
		for y in [43, 57, 71]:
			_arch(p, s + 4, y, 3, 8)
		_band(p, s, 53, 11); _band(p, s, 67, 11)
	return p


## 포탈 단계: 1레벨 돌문 + 양쪽 기둥 · 수정
func _portal_up(level: int, lit: bool):
	var add: int = 8 if level == 2 else 20
	var p = _base("portal_lit" if lit else "portal", add)
	var c: Color = Color("c69bff") if lit else Color("6a5a80")
	if level == 2:
		p.rect(12, 5, 8, 8, P.STONE[0]); p.poly([Vector2(13, 8), Vector2(16, 1), Vector2(19, 8), Vector2(16, 12)], c); p.px(15, 6, P.WHITE)
		for s in [0, 27]:
			p.wall_stone(s, 24, 5, 30, P.DSTONE); p.poly([Vector2(s, 24), Vector2(s + 2.5, 15), Vector2(s + 5, 24)], c); p.px(s + 1, 21, P.WHITE); _band(p, s, 30, 5)
		return p
	for s in [0, 25]:
		p.wall_stone(s, 26, 7, 40, P.DSTONE); p.roof_cone(s + 3.5, 11, 8, 14, P.PURPLE); _finial(p, s + 3, 11)
		p.rect(s + 2, 32, 3, 8, c); p.rect(s + 2, 46, 3, 8, c); p.px(s + 2, 32, P.WHITE); _band(p, s, 28, 7); _band(p, s, 60, 7)
	p.circle(16, 17, 7, P.DARK, 7); p.circle(16, 17, 6, P.GOLD); p.circle(18.5, 15.5, 5, P.DARK, 5); p.glow(18, 16, 3, c)
	return p


func b_portal_2():
	return _portal_up(2, true)


func b_portal_3():
	return _portal_up(3, true)


# 큰 길드: 위층 + 돌 굴뚝 + 큰 활 문장
func b_hunters_guild_2():
	var p = _base("hunters_guild", 12)
	p.rect(0, 0, 32, 34, CLR)
	p.chimney(24, 8, 10, P.STONE, true)
	p.roof_side(3, 14, 26, 11, P.GREEN); p.wall_timber(3, 25, 26, 10, P.PLASTER, P.WOOD, false)
	p.wall_timber(9, 22, 14, 13, P.PLASTER, P.WOOD, false); p.roof_gable(9, 6, 14, 16, P.GREEN)
	p.window(5, 28, 3, 4); p.window(24, 28, 3, 4)
	p.line(12, 32, 20, 24, P.WOOD[2]); p.line(12, 24, 20, 32, P.WOOD[2]); p.circle(16, 28, 1.8, P.GOLD)
	return p


# 대길드: 돌 회관 + 망루 탑 + 금빛 사슴 문장
func b_hunters_guild_3():
	var p = _base("hunters_guild", 30)
	p.rect(0, 0, 32, 72, CLR)
	p.wall_stone(3, 34, 26, 39, P.STONE); p.roof_gable(3, 13, 20, 21, P.GREEN)
	p.circle(13, 26, 3.4, P.DARK); p.circle(13, 26, 2.6, P.GOLD); p.line(11, 23, 9, 20, P.GOLD); p.line(15, 23, 17, 20, P.GOLD)
	# 탑
	p.wall_stone(20, 25, 11, 48, P.STONE); p.roof_cone(25.5, 6, 13, 19, P.GREEN); _finial(p, 25, 6)
	_arch(p, 23, 30, 5, 8); _band(p, 20, 42, 11); _band(p, 3, 52, 28)
	_arch(p, 6, 39, 4, 8); _arch(p, 14, 39, 4, 8); _arch(p, 24, 58, 4, 8)
	p.door(9, 63, 8, 10, P.GREEN); p.lantern(6, 57); p.lantern(19, 57)
	p.banner(22, 45, 6, P.GREEN); p.banner(0, 46, 24, P.GREEN)
	return p


# 큰 대련장: 뒤에 관람석 지붕 + 깃발 (마당 · 허수아비 자리는 그대로)
func b_training_yard_2():
	var p = _base("training_yard", 14)
	p.rect(0, 0, 64, 19, CLR)
	p.wall_planks(3, 13, 58, 8, P.WOOD); p.roof_side(2, 4, 60, 9, P.RED)
	for i in range(3, 62, 11):
		p.vline(i, 13, 8, P.WOOD[2])
	p.hline(3, 16, 58, P.WOOD[0])
	p.banner(1, 8, 16, P.RED); p.banner(58, 8, 16, P.RED)
	return p


# 무예 도장: 돌벽 도장 건물 + 모서리 탑 둘 + 칼 문장
func b_training_yard_3():
	var p = _base("training_yard", 32)
	p.rect(0, 0, 64, 38, CLR)
	p.wall_stone(4, 25, 56, 15, P.STONE); p.roof_side(4, 12, 56, 13, P.SLATE)
	for i in [15, 45]:
		_arch(p, i, 29, 5, 7)
	p.wall_stone(24, 21, 16, 19, P.STONE); p.roof_gable(24, 5, 16, 16, P.SLATE); _finial(p, 31.5, 4)
	p.line(28, 32, 36, 23, P.WHITE); p.line(28, 23, 36, 32, P.WHITE); p.px(28, 32, P.GOLD); p.px(36, 32, P.GOLD); p.circle(32, 27.5, 1.6, P.GOLD)
	for s in [0, 54]:
		p.wall_stone(s, 22, 10, 21, P.STONE); p.roof_cone(s + 5, 6, 11, 16, P.SLATE); _finial(p, s + 4.5, 6); p.rect(s + 4, 28, 2, 5, P.LIT2)
		p.banner(s + 2, 34, 7, P.RED)
	return p
