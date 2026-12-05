class_name HungerFace
extends RefCounted
## 배고픔 표정과 머리 위 아이콘 (C-015). 그림 파일 없이 코드로 찍는 도트 (얼굴 12×12, 아이콘 8×8), 한 번 만들고 재사용.
## 인간: 0 평소 · 1 배고픔(눈썹 처짐, 입 일자) · 2 굶주림(눈 질끈, 입 벌림, 볼 홀쭉)
## 혈족: 0 평소 · 1 목마름(송곳니 보임, 입술 핥음) · 2 갈증(눈 빨갛게, 송곳니 드러냄, 더 창백)

const OUT := Color8(28, 20, 24)
const SKIN := Color8(236, 200, 170)
const SKIN_D := Color8(196, 150, 124)
const PALE := Color8(214, 216, 228)
const PALE_D := Color8(170, 172, 190)
const RED := Color8(200, 24, 36)
const WHITE := Color8(250, 250, 250)

static var _cache: Dictionary = {}


## 얼굴 그림 (kin = 혈족)
static func face(stage: int, kin: bool = false) -> Texture2D:
	var key: String = "f%d%s" % [stage, "k" if kin else "h"]
	if not _cache.has(key):
		_cache[key] = ImageTexture.create_from_image(_face_image(clampi(stage, 0, 2), kin))
	return _cache[key]


## 머리 위 아이콘: 인간 = 빈 그릇 (1 흰색 · 2 빨강), 혈족 = 핏방울 (1 흰 테두리 · 2 빨강). 0이면 null
static func icon(stage: int, kin: bool = false) -> Texture2D:
	if stage <= 0:
		return null
	var key: String = "i%d%s" % [stage, "k" if kin else "h"]
	if not _cache.has(key):
		_cache[key] = ImageTexture.create_from_image(_drop_image(stage) if kin else _bowl_image(stage))
	return _cache[key]


static func _face_image(stage: int, kin: bool) -> Image:
	var img := Image.create_empty(12, 12, false, Image.FORMAT_RGBA8)
	var skin: Color = PALE if kin else SKIN
	var shade: Color = PALE_D if kin else SKIN_D
	if kin and stage == 2:
		skin = Color8(232, 234, 244)
	for y in 12:
		for x in 12:
			var d: float = Vector2(x - 5.5, y - 5.5).length()
			if d <= 5.6:
				img.set_pixel(x, y, OUT if d > 4.7 else skin)
	if not kin and stage == 2:  # 볼 홀쭉
		for y in range(5, 9):
			img.set_pixel(2, y, shade)
			img.set_pixel(9, y, shade)
	# 눈
	match stage:
		0:
			_px(img, [[3, 4], [8, 4]], OUT)
		1:
			_px(img, [[3, 5], [8, 5]], OUT)
			if kin:
				_px(img, [[3, 4], [8, 4]], OUT)
			else:  # 눈썹 처짐 (바깥이 아래)
				_px(img, [[2, 4], [3, 3], [8, 3], [9, 4]], OUT)
		2:
			if kin:  # 빨갛게 빛나는 눈
				_px(img, [[3, 4], [4, 4], [7, 4], [8, 4]], RED)
			else:  # 질끈 감은 눈 > <
				_px(img, [[2, 3], [3, 4], [2, 5], [9, 3], [8, 4], [9, 5]], OUT)
	# 입
	match stage:
		0:
			_px(img, [[4, 8], [5, 9], [6, 9], [7, 8]], OUT)  # 살짝 웃음
		1:
			if kin:  # 송곳니 + 입술 핥는 혀
				_px(img, [[4, 8], [5, 8], [6, 8], [7, 8]], OUT)
				_px(img, [[4, 9], [7, 9]], WHITE)
				_px(img, [[6, 9]], RED)
			else:  # 입 일자
				_px(img, [[4, 8], [5, 8], [6, 8], [7, 8]], OUT)
		2:
			if kin:  # 크게 벌린 입 + 송곳니
				_px(img, [[3, 7], [4, 7], [5, 7], [6, 7], [7, 7], [8, 7], [3, 8], [8, 8], [3, 9], [4, 9], [5, 9], [6, 9], [7, 9], [8, 9]], OUT)
				_px(img, [[4, 8], [7, 8]], WHITE)
				_px(img, [[5, 8], [6, 8]], RED)
			else:  # 벌린 입
				_px(img, [[5, 7], [6, 7], [4, 8], [7, 8], [5, 9], [6, 9]], OUT)
	return img


## 빈 그릇 8×8
static func _bowl_image(stage: int) -> Image:
	var img := Image.create_empty(8, 8, false, Image.FORMAT_RGBA8)
	var c: Color = RED if stage == 2 else WHITE
	for x in 8:
		img.set_pixel(x, 3, OUT)
	for y in range(4, 7):
		var inset: int = y - 4
		for x in range(inset, 8 - inset):
			img.set_pixel(x, y, OUT if x == inset or x == 7 - inset else c)
	for x in range(2, 6):
		img.set_pixel(x, 7, OUT)
	return img


## 핏방울 8×8 (1 = 흰 테두리, 2 = 빨강)
static func _drop_image(stage: int) -> Image:
	var img := Image.create_empty(8, 8, false, Image.FORMAT_RGBA8)
	var rows: Array = [[3, 4], [3, 4], [2, 5], [1, 6], [1, 6], [1, 6], [2, 5], [3, 4]]
	for y in 8:
		for x in range(rows[y][0], rows[y][1] + 1):
			var edge: bool = x == rows[y][0] or x == rows[y][1] or y == 0 or y == 7
			img.set_pixel(x, y, (WHITE if stage == 1 else OUT) if edge else (Color(0, 0, 0, 0) if stage == 1 else RED))
	if stage == 2:
		img.set_pixel(3, 3, Color8(255, 140, 140))  # 반짝
	return img


static func _px(img: Image, points: Array, c: Color) -> void:
	for p: Array in points:
		img.set_pixel(p[0], p[1], c)
