## 움막 · 가로등 · 조각상(1×1, 16×24~28) · 창고 · 광산 · 약초방 · 목욕탕 · 선술집(2×2, 32×46) · 영주의 동상(3×3, 48×66) 도트 그림. 다른 건물처럼 위 = 지붕 (위에서 본 모양), 아래 = 앞벽 (2026-12-08)
## 실행: Godot --headless --path . --script res://tools/make_village_art.gd → assets/pixel/td/buildings/<id>.png
## (새 png는 --import 한 번)
extends SceneTree

const OUT: String = "res://assets/pixel/td/buildings/%s.png"

const OUTLINE := Color8(28, 20, 24)
# 움막: 짚 지붕 + 흙벽
const STRAW := Color8(196, 158, 78)
const STRAW_L := Color8(226, 194, 112)
const STRAW_D := Color8(150, 112, 52)
const MUD := Color8(132, 100, 70)
const MUD_D := Color8(102, 76, 54)
const POLE := Color8(92, 62, 38)
# 창고: 널판 지붕 + 널판 벽 + 큰 문
const ROOF := Color8(96, 64, 48)
const ROOF_L := Color8(124, 86, 62)
const ROOF_D := Color8(70, 46, 36)
const PLANK := Color8(168, 118, 70)
const PLANK_L := Color8(194, 142, 88)
const PLANK_D := Color8(128, 86, 50)
const DOOR := Color8(92, 60, 36)
const DOOR_D := Color8(64, 42, 26)
const IRON := Color8(70, 72, 80)
const SACK := Color8(206, 186, 140)
const SACK_D := Color8(160, 140, 100)
# 광산: 바위 언덕 + 갱도 입구 + 버팀목 + 광석 수레 (C-043)
const ROCK := Color8(118, 114, 120)
const ROCK_L := Color8(150, 146, 150)
const ROCK_D := Color8(84, 80, 88)
const ORE := Color8(110, 140, 190)
const PIT := Color8(16, 12, 16)
const RAIL := Color8(140, 140, 150)
# 복지 · 장식 · 기념물 (C-044)
const HERB := Color8(88, 140, 72)
const HERB_L := Color8(132, 182, 96)
const HERB_D := Color8(58, 96, 50)
const TILE := Color8(86, 100, 124)
const TILE_L := Color8(116, 132, 156)
const TILE_D := Color8(62, 72, 92)
const STONE := Color8(170, 164, 156)
const STONE_L := Color8(204, 198, 188)
const STONE_D := Color8(124, 118, 112)
const GLOW := Color8(255, 214, 120)
const GLOW_D := Color8(214, 150, 60)
const STEAM := Color8(230, 236, 240, 200)
const CAPE := Color8(40, 30, 44)
const CAPE_R := Color8(150, 30, 40)
const BRICK := Color8(150, 82, 62)
const BRICK_D := Color8(112, 58, 46)


func _init() -> void:
	_save(_hovel(), "hovel")
	_save(_storehouse(), "storehouse")
	_save(_mine(), "mine")
	_save(_herb_hut(), "herb_hut")
	_save(_bathhouse(), "bathhouse")
	_save(_tavern(), "tavern")
	_save(_streetlamp(), "streetlamp")
	_save(_statue(), "statue")
	_save(_lord_statue(), "lord_statue")
	quit()


func _save(img: Image, id: String) -> void:
	var path: String = ProjectSettings.globalize_path(OUT % id)
	var err: int = img.save_png(path)
	print("%s → %s (%s)" % [id, path, "ok" if err == OK else "오류 %d" % err])


func _rect(img: Image, x0: int, y0: int, x1: int, y1: int, c: Color) -> void:
	for y in range(maxi(y0, 0), mini(y1 + 1, img.get_height())):
		for x in range(maxi(x0, 0), mini(x1 + 1, img.get_width())):
			img.set_pixel(x, y, c)


func _px(img: Image, x: int, y: int, c: Color) -> void:
	if x >= 0 and y >= 0 and x < img.get_width() and y < img.get_height():
		img.set_pixel(x, y, c)


## 움막: 둥근 짚 지붕이 낮은 흙벽을 덮음, 가운데 작은 문 · 옆에 기댄 막대
func _hovel() -> Image:
	var w: int = 16
	var h: int = 24
	var img := Image.create_empty(w, h, false, Image.FORMAT_RGBA8)
	# 흙벽 (아래 9줄)
	_rect(img, 1, 14, w - 2, h - 1, OUTLINE)
	_rect(img, 2, 15, w - 3, h - 2, MUD)
	for i in 9:
		_px(img, 2 + (i * 5) % (w - 4), 16 + (i * 3) % 7, MUD_D)
	# 문 (가운데, 위가 둥근 거적)
	_rect(img, 6, 17, 9, h - 2, OUTLINE)
	_rect(img, 7, 18, 8, h - 2, DOOR_D)
	_px(img, 6, 17, MUD)
	_px(img, 9, 17, MUD)
	# 짚 지붕 (위 15줄, 가장자리가 둥글고 처마가 벽 위로 내려옴)
	var top: int = 1
	var eave: int = 16
	for y in range(top, eave + 1):
		var inset: int = 0
		if y == top:
			inset = 4
		elif y == top + 1:
			inset = 2
		elif y == top + 2:
			inset = 1
		_rect(img, inset, y, w - 1 - inset, y, OUTLINE)
		if y > top and y < eave:
			var inner: int = inset + 1
			for x in range(inner, w - 1 - inset):
				var c: Color = STRAW
				if (x + y * 2) % 5 == 0:
					c = STRAW_D
				elif (x * 3 + y) % 7 == 0:
					c = STRAW_L
				if y <= top + 3:
					c = c.lightened(0.08)  # 꼭대기는 밝게
				_px(img, x, y, c)
	# 처마 끝 짚 술 (들쭉날쭉)
	for x in range(1, w - 1):
		if x % 2 == 0:
			_px(img, x, eave, STRAW_D)
	# 꼭대기 묶음 (용마루)
	_rect(img, 6, top + 1, 9, top + 1, STRAW_D)
	# 벽에 기댄 막대
	for i in 6:
		_px(img, w - 2 - i / 3, h - 2 - i, POLE)
	return img


## 광산: 위는 바위 언덕 (푸른 철광석 알갱이), 앞은 버팀목으로 짠 갱도 입구 · 밖으로 나온 레일 위에 광석 수레
func _mine() -> Image:
	var w: int = 32
	var h: int = 46
	var img := Image.create_empty(w, h, false, Image.FORMAT_RGBA8)
	# 바위 언덕 (둥근 윗선, 아래로 갈수록 넓게)
	for y in range(0, h - 6):
		var inset: int = maxi(0, 6 - y) if y < 6 else 0
		_rect(img, inset, y, w - 1 - inset, y, OUTLINE)
		if y > 0:
			for x in range(inset + 1, w - 1 - inset):
				var c: Color = ROCK
				if (x * 5 + y * 3) % 11 == 0:
					c = ROCK_D
				elif (x * 3 + y * 7) % 13 == 0:
					c = ROCK_L
				if y <= 4:
					c = c.lightened(0.1)
				_px(img, x, y, c)
	# 바위 금 · 철광석 알갱이
	for i in 7:
		var x: int = 3 + (i * 9) % (w - 6)
		var y: int = 3 + (i * 7) % 18
		_px(img, x, y, ROCK_D)
		_px(img, x + 1, y + 1, ROCK_D)
	for i in 9:
		var x: int = 2 + (i * 7 + 3) % (w - 4)
		var y: int = 4 + (i * 5) % 20
		_px(img, x, y, ORE)
		_px(img, x + 1, y, ORE.lightened(0.25))
	# 언덕 아래 그늘 (앞면 시작)
	_rect(img, 1, 22, w - 2, 23, ROCK_D)
	# 갱도 입구 (가운데, 버팀목 틀)
	var x0: int = 9
	var x1: int = 22
	var y0: int = 24
	_rect(img, x0, y0, x1, h - 7, OUTLINE)
	_rect(img, x0 + 1, y0 + 1, x1 - 1, h - 7, PIT)
	_rect(img, x0 + 3, y0 + 4, x1 - 3, h - 7, PIT.lightened(0.04))
	# 기둥 두 개 + 들보
	_rect(img, x0, y0, x0 + 2, h - 7, POLE)
	_rect(img, x1 - 2, y0, x1, h - 7, POLE)
	_rect(img, x0 - 1, y0 - 1, x1 + 1, y0 + 1, OUTLINE)
	_rect(img, x0, y0, x1, y0, PLANK)
	_rect(img, x0, y0 + 1, x1, y0 + 1, PLANK_D)
	_rect(img, x0 + 1, y0 + 2, x0 + 1, h - 7, PLANK_D)
	_rect(img, x1 - 1, y0 + 2, x1 - 1, h - 7, PLANK_D)
	# 땅 (앞 6줄): 흙 바닥 + 레일 두 줄 + 침목
	_rect(img, 0, h - 6, w - 1, h - 1, OUTLINE)
	_rect(img, 1, h - 6, w - 2, h - 2, MUD)
	for x in range(1, w - 1):
		if x % 3 == 0:
			_rect(img, x, h - 6, x, h - 2, MUD_D)  # 침목
	_rect(img, 1, h - 5, w - 2, h - 5, RAIL)
	_rect(img, 1, h - 3, w - 2, h - 3, RAIL)
	# 광석 수레 (오른쪽 앞, 레일 위)
	var cx: int = w - 11
	var cy: int = h - 14
	_rect(img, cx, cy, cx + 9, cy + 7, OUTLINE)
	_rect(img, cx + 1, cy + 2, cx + 8, cy + 6, IRON)
	_rect(img, cx + 1, cy + 2, cx + 8, cy + 2, IRON.lightened(0.2))
	for i in 4:  # 수레 위 광석 더미
		_px(img, cx + 2 + i * 2, cy + 1, ORE)
		_px(img, cx + 3 + i * 2, cy, ORE.lightened(0.25) if i % 2 == 0 else ROCK)
	_rect(img, cx + 1, cy + 8, cx + 2, cy + 9, OUTLINE)  # 바퀴
	_rect(img, cx + 7, cy + 8, cx + 8, cy + 9, OUTLINE)
	# 왼쪽에 곡괭이 기대 놓음
	for i in 7:
		_px(img, 4 + i / 3, h - 8 - i, POLE)
	_rect(img, 2, h - 15, 7, h - 15, IRON)
	_px(img, 2, h - 14, IRON)
	_px(img, 7, h - 14, IRON)
	return img


## 2×2 집 몸통: 위 = 지붕 (줄무늬 + 용마루), 아래 = 널판 앞벽 + 가운데 문. 돌려주는 값 = 처마 줄
func _body(img: Image, roof: Color, roof_l: Color, roof_d: Color, wall: Color, wall_d: Color) -> int:
	var w: int = img.get_width()
	var h: int = img.get_height()
	var eave: int = 21
	_rect(img, 1, eave, w - 2, h - 1, OUTLINE)
	_rect(img, 2, eave + 1, w - 3, h - 2, wall)
	for x in range(2, w - 2):
		if x % 4 == 1:
			_rect(img, x, eave + 1, x, h - 2, wall_d)
	_rect(img, 2, eave + 1, w - 3, eave + 2, wall_d)
	_rect(img, 13, h - 12, 18, h - 2, OUTLINE)
	_rect(img, 14, h - 11, 17, h - 2, DOOR)
	_px(img, 16, h - 6, IRON)
	_rect(img, 0, 0, w - 1, eave, OUTLINE)
	_rect(img, 1, 1, w - 2, eave - 1, roof)
	for y in range(1, eave):
		for x in range(1, w - 1):
			if y % 3 == 0:
				_px(img, x, y, roof_d)
			elif (x + (y / 3) * 3) % 6 == 0:
				_px(img, x, y, roof_d)
	_rect(img, 1, 9, w - 2, 11, roof_l)
	_rect(img, 1, 12, w - 2, 12, roof_d)
	_rect(img, 1, eave - 1, w - 2, eave - 1, roof_d)
	return eave


## 약초방: 이끼 낀 초록 지붕 · 처마에 매단 약초 다발 · 앞에 약초 화분과 말리는 틀
func _herb_hut() -> Image:
	var img := Image.create_empty(32, 46, false, Image.FORMAT_RGBA8)
	var eave: int = _body(img, HERB, HERB_L, HERB_D, PLANK, PLANK_D)
	for i in 4:  # 처마 밑 약초 다발
		var x: int = 4 + i * 7 if i < 2 else 21 + (i - 2) * 6
		_px(img, x, eave + 1, POLE)
		_rect(img, x - 1, eave + 2, x + 1, eave + 4, HERB_L if i % 2 == 0 else HERB)
		_px(img, x, eave + 5, HERB_D)
	_rect(img, 3, 31, 9, 35, OUTLINE)  # 창
	_rect(img, 4, 32, 8, 34, GLOW_D)
	for i in 2:  # 화분 두 개
		var x: int = 22 + i * 5
		_rect(img, x, 41, x + 3, 44, OUTLINE)
		_rect(img, x + 1, 42, x + 2, 44, BRICK)
		_rect(img, x, 38, x + 3, 40, HERB_L)
		_px(img, x + 1, 37, HERB)
	return img


## 목욕탕: 푸른 기와 · 굴뚝에서 김 · 앞에 나무 욕조
func _bathhouse() -> Image:
	var img := Image.create_empty(32, 46, false, Image.FORMAT_RGBA8)
	_body(img, TILE, TILE_L, TILE_D, STONE, STONE_D)
	_rect(img, 22, 2, 26, 8, OUTLINE)  # 굴뚝
	_rect(img, 23, 3, 25, 8, BRICK)
	for i in 3:  # 김
		_rect(img, 21 + i * 2, -i * 0 + 0 + (2 - i), 22 + i * 2, 1 + (2 - i), STEAM)
	_px(img, 27, 0, STEAM)
	_px(img, 20, 1, STEAM)
	_rect(img, 3, 31, 9, 35, OUTLINE)  # 김 서린 창
	_rect(img, 4, 32, 8, 34, STEAM)
	_rect(img, 21, 37, 30, 44, OUTLINE)  # 욕조
	_rect(img, 22, 38, 29, 43, PLANK)
	_rect(img, 22, 38, 29, 39, Color8(120, 170, 210))
	_rect(img, 22, 41, 29, 41, IRON)
	_px(img, 24, 36, STEAM)
	_px(img, 27, 35, STEAM)
	return img


## 선술집: 갈색 지붕 · 따뜻한 불빛 창 · 맥주잔 간판 · 앞에 술통
func _tavern() -> Image:
	var img := Image.create_empty(32, 46, false, Image.FORMAT_RGBA8)
	_body(img, ROOF, ROOF_L, ROOF_D, PLANK, PLANK_D)
	for x0 in [3, 22]:  # 불빛 창 두 개
		_rect(img, x0, 29, x0 + 6, 34, OUTLINE)
		_rect(img, x0 + 1, 30, x0 + 5, 33, GLOW)
		_rect(img, x0 + 3, 30, x0 + 3, 33, GLOW_D)
	_rect(img, 10, 23, 10, 27, IRON)  # 간판 (맥주잔)
	_rect(img, 8, 27, 13, 32, OUTLINE)
	_rect(img, 9, 28, 12, 31, GLOW_D)
	_rect(img, 9, 28, 12, 28, Color.WHITE)
	_rect(img, 2, 38, 8, 44, OUTLINE)  # 술통
	_rect(img, 3, 39, 7, 43, PLANK_D)
	_rect(img, 3, 40, 7, 40, IRON)
	_rect(img, 3, 42, 7, 42, IRON)
	return img


## 가로등: 돌 받침 · 쇠기둥 · 위에 노란 등
func _streetlamp() -> Image:
	var img := Image.create_empty(16, 28, false, Image.FORMAT_RGBA8)
	_rect(img, 4, 23, 11, 27, OUTLINE)
	_rect(img, 5, 24, 10, 26, STONE)
	_rect(img, 5, 24, 10, 24, STONE_L)
	_rect(img, 7, 8, 8, 23, OUTLINE)
	_rect(img, 7, 9, 7, 22, IRON)
	_rect(img, 4, 1, 11, 8, OUTLINE)  # 등
	_rect(img, 5, 2, 10, 7, GLOW)
	_rect(img, 5, 2, 10, 2, GLOW_D)
	_rect(img, 7, 3, 8, 6, Color.WHITE)
	_rect(img, 5, 0, 10, 0, OUTLINE)
	return img


## 조각상: 돌 받침 위 사람 모양 (돌빛)
func _statue() -> Image:
	var img := Image.create_empty(16, 28, false, Image.FORMAT_RGBA8)
	_rect(img, 2, 20, 13, 27, OUTLINE)
	_rect(img, 3, 21, 12, 26, STONE_D)
	_rect(img, 3, 21, 12, 21, STONE)
	_rect(img, 5, 3, 10, 20, OUTLINE)  # 몸
	_rect(img, 6, 8, 9, 19, STONE)
	_rect(img, 6, 8, 6, 19, STONE_L)
	_rect(img, 6, 2, 9, 7, OUTLINE)  # 머리
	_rect(img, 7, 3, 8, 6, STONE_L)
	_rect(img, 3, 9, 5, 10, OUTLINE)  # 든 팔
	_rect(img, 2, 5, 3, 9, OUTLINE)
	_px(img, 4, 9, STONE)
	return img


## 영주의 동상: 벽돌 받침 · 망토 깃을 세운 인자한(?) 영주 · 받침에 금빛 판
func _lord_statue() -> Image:
	var w: int = 48
	var h: int = 66
	var img := Image.create_empty(w, h, false, Image.FORMAT_RGBA8)
	_rect(img, 4, 44, w - 5, h - 1, OUTLINE)  # 받침 (벽돌 두 단)
	_rect(img, 5, 45, w - 6, h - 2, BRICK)
	for y in range(45, h - 1):
		if (y - 45) % 4 == 3:
			_rect(img, 5, y, w - 6, y, BRICK_D)
		else:
			for x in range(5, w - 5):
				if (x + ((y - 45) / 4) * 4) % 8 == 0:
					_px(img, x, y, BRICK_D)
	_rect(img, 8, 40, w - 9, 44, OUTLINE)
	_rect(img, 9, 41, w - 10, 43, STONE)
	_rect(img, 17, 52, 30, 57, OUTLINE)  # 금빛 판
	_rect(img, 18, 53, 29, 56, GLOW_D)
	_rect(img, 19, 54, 28, 54, GLOW)
	# 망토 (아래로 넓게)
	for y in range(14, 41):
		var half: int = 5 + (y - 14) / 3
		_rect(img, 24 - half - 1, y, 23 + half + 1, y, OUTLINE)
		_rect(img, 24 - half, y, 23 + half, y, CAPE)
		_px(img, 24 - half, y, CAPE_R)  # 안감
		_px(img, 23 + half, y, CAPE_R)
	_rect(img, 22, 16, 25, 39, STONE_D)  # 앞섶
	_rect(img, 23, 18, 24, 18, GLOW_D)  # 단추
	_rect(img, 23, 22, 24, 22, GLOW_D)
	# 세운 깃 · 머리
	_rect(img, 16, 8, 31, 15, OUTLINE)
	_rect(img, 17, 9, 19, 14, CAPE_R)
	_rect(img, 28, 9, 30, 14, CAPE_R)
	_rect(img, 20, 3, 27, 13, OUTLINE)
	_rect(img, 21, 4, 26, 12, STONE_L)
	_rect(img, 21, 4, 26, 5, CAPE)  # 넘긴 머리
	_px(img, 22, 8, OUTLINE)
	_px(img, 25, 8, OUTLINE)
	_rect(img, 23, 10, 24, 10, STONE_D)  # 인자한 미소
	_px(img, 22, 11, CAPE_R)  # 송곳니 끝 (자세히 보면)
	_px(img, 25, 11, CAPE_R)
	return img


## 창고: 큰 널판 헛간. 지붕 널 + 용마루, 앞벽 가운데 두 짝 큰 문 (X 버팀) · 옆에 자루 · 상자
func _storehouse() -> Image:
	var w: int = 32
	var h: int = 46
	var img := Image.create_empty(w, h, false, Image.FORMAT_RGBA8)
	var eave: int = 21  # 지붕이 끝나는 줄
	# 앞벽
	_rect(img, 1, eave, w - 2, h - 1, OUTLINE)
	_rect(img, 2, eave + 1, w - 3, h - 2, PLANK)
	for x in range(2, w - 2):
		if x % 4 == 1:
			_rect(img, x, eave + 1, x, h - 2, PLANK_D)  # 세로 널 줄눈
		elif x % 4 == 3:
			_rect(img, x, eave + 1, x, h - 2, PLANK_L)
	_rect(img, 2, eave + 1, w - 3, eave + 2, PLANK_D)  # 처마 그늘
	# 큰 문 (두 짝)
	var dx0: int = 9
	var dx1: int = 22
	var dy0: int = 29
	_rect(img, dx0, dy0, dx1, h - 2, OUTLINE)
	_rect(img, dx0 + 1, dy0 + 1, dx1 - 1, h - 2, DOOR)
	_rect(img, (dx0 + dx1) / 2, dy0 + 1, (dx0 + dx1) / 2, h - 2, DOOR_D)  # 가운데 틈
	for i in range(0, h - 2 - dy0):  # X 버팀 (짝마다)
		var t: float = float(i) / float(h - 3 - dy0)
		var lw: int = (dx0 + dx1) / 2 - dx0 - 2
		_px(img, dx0 + 1 + roundi(t * lw), dy0 + 1 + i, DOOR_D)
		_px(img, (dx0 + dx1) / 2 - 1 - roundi(t * lw), dy0 + 1 + i, DOOR_D)
		_px(img, (dx0 + dx1) / 2 + 1 + roundi(t * lw), dy0 + 1 + i, DOOR_D)
		_px(img, dx1 - 1 - roundi(t * lw), dy0 + 1 + i, DOOR_D)
	_rect(img, (dx0 + dx1) / 2 - 2, dy0 + 7, (dx0 + dx1) / 2 + 2, dy0 + 7, IRON)  # 빗장
	# 문 위 작은 다락 창
	_rect(img, 13, eave + 3, 18, eave + 6, OUTLINE)
	_rect(img, 14, eave + 4, 17, eave + 5, DOOR_D)
	# 자루 (왼쪽 앞) · 상자 (오른쪽 앞)
	_rect(img, 2, h - 7, 7, h - 2, OUTLINE)
	_rect(img, 3, h - 6, 6, h - 2, SACK)
	_rect(img, 3, h - 6, 6, h - 6, SACK_D)
	_px(img, 4, h - 7, SACK_D)
	_rect(img, w - 8, h - 7, w - 3, h - 2, OUTLINE)
	_rect(img, w - 7, h - 6, w - 4, h - 3, PLANK_L)
	_rect(img, w - 7, h - 5, w - 4, h - 5, PLANK_D)
	# 지붕 (위에서 본 널판, 가운데 용마루)
	_rect(img, 0, 0, w - 1, eave, OUTLINE)
	_rect(img, 1, 1, w - 2, eave - 1, ROOF)
	for y in range(1, eave):
		for x in range(1, w - 1):
			if y % 3 == 0:
				_px(img, x, y, ROOF_D)  # 널 줄
			elif (x + (y / 3) * 5) % 9 == 0:
				_px(img, x, y, ROOF_D)  # 널 이음
			elif y % 3 == 1 and (x * 7 + y) % 11 == 0:
				_px(img, x, y, ROOF_L)
	_rect(img, 1, 9, w - 2, 11, ROOF_L)  # 용마루
	_rect(img, 1, 12, w - 2, 12, ROOF_D)
	_rect(img, 1, eave - 1, w - 2, eave - 1, ROOF_D)  # 처마 끝
	return img
