## 움막(1×1, 16×24) · 창고 · 광산(2×2, 32×46) 도트 그림. 다른 건물처럼 위 = 지붕 (위에서 본 모양), 아래 = 앞벽 (2026-12-08)
## 실행: Godot --headless --path . --script res://tools/make_village_art.gd → assets/pixel/td/buildings/hovel.png · storehouse.png · mine.png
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


func _init() -> void:
	_save(_hovel(), "hovel")
	_save(_storehouse(), "storehouse")
	_save(_mine(), "mine")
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
