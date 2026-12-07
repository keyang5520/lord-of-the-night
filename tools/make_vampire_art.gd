## C-011 뱀파이어 건물 그림 10개 + 간판 바꾸기 3개 (영지민 급식소 · 사혈원 · 교리당).
## python(art_topdown.py)이 없는 환경용 임시 그림 (make_storage_art.gd와 같은 방식). 실행:
##   Godot --headless --path . --script res://tools/make_vampire_art.gd
## → assets/pixel/td/buildings/<id>.png (새 png는 에디터를 한 번 열거나 --import 하면 들어옴)
## 크기 = 바닥 (칸 × 16) + 위로 솟는 만큼: 1×1 16×28 · 2×2 32×46 · 3×3 48×66 · 4×4 64×86 (마당은 덜 솟음)
extends SceneTree

const OUT: String = "res://assets/pixel/td/buildings/%s.png"

const OUTLINE := Color8(28, 20, 24)
const PAPER := Color8(236, 226, 200)
const STONE := Color8(118, 116, 124)
const STONE_D := Color8(84, 82, 92)
const STONE_L := Color8(156, 152, 160)
const SLATE := Color8(58, 56, 72)
const SLATE_D := Color8(40, 38, 52)
const WOOD := Color8(120, 80, 46)
const WOOD_D := Color8(84, 54, 32)
const BLOOD := Color8(170, 24, 36)
const BLOOD_D := Color8(110, 14, 26)
const BLOOD_L := Color8(220, 60, 70)
const IRON := Color8(60, 62, 70)
const IRON_L := Color8(120, 124, 136)
const GOLD := Color8(214, 170, 72)
const LIGHT := Color8(250, 220, 120)
const LEAF := Color8(34, 64, 40)
const LEAF_D := Color8(22, 44, 28)
const DIRT := Color8(82, 66, 50)
const DIRT_D := Color8(64, 50, 38)
const PURPLE := Color8(92, 52, 120)
const PURPLE_D := Color8(64, 34, 86)
const MIST := Color8(186, 160, 220)
const COPPER := Color8(196, 112, 58)
const COPPER_D := Color8(140, 74, 36)
const GHOUL := Color8(150, 156, 140)


func _init() -> void:
	_save(_coffin_crypt(), "coffin_crypt")
	_save(_bat_roost(), "bat_roost")
	_save(_rose_garden(), "blood_rose_garden")
	_save(_distillery(), "blood_distillery")
	_save(_ghoul_pen(), "ghoul_pen")
	_save(_fountain(), "blood_fountain")
	_save(_chapel(), "blood_chapel")
	_save(_mist_altar(), "mist_altar")
	_save(_masquerade(), "masquerade_hall")
	_save(_kin_gallery(), "kin_gallery")
	_save(_blood_bath(), "blood_bath")  # C-014 (김은 화면이 그림: 목욕 중이면 붉은 김)
	# 간판만 바꾸기 (C-011 3장): 고깃덩이 → 그릇 · 십자 → 핏방울과 칼 · 책 → 박쥐 문장
	_resign("canteen", _bowl)
	_resign("hospital", _drop_knife)
	_resign("school", _bat_crest)
	quit()


# ── 그리기 도구 ───────────────────────────────────────

func _save(img: Image, id: String) -> void:
	var path: String = ProjectSettings.globalize_path(OUT % id)
	var err: int = img.save_png(path)
	print("%s → %s (%s)" % [id, path, "ok" if err == OK else "오류 %d" % err])


func _new(w: int, h: int) -> Image:
	return Image.create_empty(w, h, false, Image.FORMAT_RGBA8)


func _px(img: Image, x: int, y: int, c: Color) -> void:
	if x >= 0 and y >= 0 and x < img.get_width() and y < img.get_height():
		img.set_pixel(x, y, c)


func _rect(img: Image, x0: int, y0: int, x1: int, y1: int, c: Color) -> void:
	for y in range(maxi(y0, 0), mini(y1 + 1, img.get_height())):
		for x in range(maxi(x0, 0), mini(x1 + 1, img.get_width())):
			img.set_pixel(x, y, c)


## 테두리 있는 네모
func _box(img: Image, x0: int, y0: int, x1: int, y1: int, fill: Color, line: Color = OUTLINE) -> void:
	_rect(img, x0, y0, x1, y1, line)
	_rect(img, x0 + 1, y0 + 1, x1 - 1, y1 - 1, fill)


## 점무늬 (지붕 기와 · 돌벽)
func _dots(img: Image, x0: int, y0: int, x1: int, y1: int, c: Color, step: int = 3) -> void:
	for y in range(y0, y1 + 1, step):
		for x in range(x0 + (y / step) % 2 * (step / 2), x1 + 1, step):
			_px(img, x, y, c)


## 집 한 채: 지붕(점무늬) 위 · 벽 아래 · 문 · 창 두 개. 바닥 그림자 줄
func _house(img: Image, roof_bottom: int, roof: Color, roof_dot: Color, wall: Color, wall_dot: Color, door: Color = WOOD_D, windows: bool = true) -> void:
	var w: int = img.get_width()
	var h: int = img.get_height()
	var bottom: int = h - 2
	_box(img, 1, roof_bottom, w - 2, bottom, wall)
	_dots(img, 3, roof_bottom + 2, w - 4, bottom - 2, wall_dot, 3)
	_box(img, 0, 1, w - 1, roof_bottom, roof)
	_dots(img, 2, 3, w - 3, roof_bottom - 2, roof_dot, 3)
	_rect(img, 2, h - 1, w - 3, h - 1, OUTLINE)
	# 문 (가운데 아래) · 창 두 개
	var cx: int = w / 2
	_box(img, cx - 2, bottom - 6, cx + 2, bottom, door)
	_px(img, cx + 1, bottom - 3, GOLD)
	if not windows:
		return
	for x: int in [4, w - 8]:
		_box(img, x, roof_bottom + 3, x + 4, roof_bottom + 6, LIGHT)


## 종이 간판 (7×7)과 그 안 그림 (5×5, 왼쪽 위 = (x, y))
func _sign(img: Image, cx: int, cy: int, icon: Callable) -> void:
	_box(img, cx - 3, cy - 3, cx + 3, cy + 3, PAPER, Color8(120, 100, 80))
	icon.call(img, cx - 2, cy - 2)


# ── 간판 그림 (5×5) ──────────────────────────────────

func _bowl(img: Image, x: int, y: int) -> void:
	_px(img, x + 1, y, STONE_L)  # 김
	_px(img, x + 3, y + 1, STONE_L)
	_rect(img, x, y + 2, x + 4, y + 2, WOOD)
	_rect(img, x + 1, y + 3, x + 3, y + 3, WOOD)
	_rect(img, x + 1, y + 4, x + 3, y + 4, WOOD_D)


func _drop_knife(img: Image, x: int, y: int) -> void:
	_px(img, x + 1, y, BLOOD)  # 핏방울
	_rect(img, x, y + 1, x + 2, y + 2, BLOOD)
	_px(img, x + 1, y + 3, BLOOD_D)
	for i in 4:  # 칼 (오른쪽 대각선)
		_px(img, x + 4 - i / 2, y + i, IRON_L if i < 3 else WOOD_D)


func _bat_crest(img: Image, x: int, y: int) -> void:
	_px(img, x + 1, y, OUTLINE)  # 귀
	_px(img, x + 3, y, OUTLINE)
	_rect(img, x + 1, y + 1, x + 3, y + 3, OUTLINE)  # 몸
	_rect(img, x, y + 1, x, y + 2, OUTLINE)  # 날개
	_rect(img, x + 4, y + 1, x + 4, y + 2, OUTLINE)
	_px(img, x + 2, y + 4, OUTLINE)
	_px(img, x + 1, y + 1, BLOOD_L)  # 눈
	_px(img, x + 3, y + 1, BLOOD_L)


## 기존 그림의 간판(종이색 7×7)을 찾아 안쪽 그림만 바꿈
func _resign(id: String, icon: Callable) -> void:
	var img := Image.load_from_file(ProjectSettings.globalize_path(OUT % id))
	img.convert(Image.FORMAT_RGBA8)
	var lo := Vector2i(999, 999)
	var hi := Vector2i(-1, -1)
	# 간판은 지붕 아래 가장자리 가운데에만 (벽도 종이색인 그림이 있어 범위를 좁힘)
	var w: int = img.get_width()
	var h: int = img.get_height()
	for y in range(h * 3 / 10, h / 2 + 1):
		for x in range(w / 2 - 6, w / 2 + 6):
			var c: Color = img.get_pixel(x, y)
			if c.a > 0.5 and c.r > 0.85 and c.g > 0.8 and c.b > 0.7:
				lo = Vector2i(mini(lo.x, x), mini(lo.y, y))
				hi = Vector2i(maxi(hi.x, x), maxi(hi.y, y))
	if hi.x < 0:
		print("%s: 간판을 못 찾음" % id)
		return
	_rect(img, lo.x, lo.y, hi.x, hi.y, PAPER)
	var cx: int = (lo.x + hi.x) / 2
	var cy: int = (lo.y + hi.y) / 2
	icon.call(img, cx - 2, cy - 2)
	_save(img, id)


# ── 건물 10개 ─────────────────────────────────────────

## 관 안치소 2×2: 낮은 돌집 + 철문, 지붕에 관 모양
func _coffin_crypt() -> Image:
	var img := _new(32, 46)
	_house(img, 22, SLATE, SLATE_D, STONE, STONE_D, IRON)
	_rect(img, 15, 37, 16, 43, IRON_L)  # 철문 리벳 줄
	# 지붕 위 관 (육각형 비슷하게)
	var cx: int = 16
	_rect(img, cx - 3, 6, cx + 3, 6, OUTLINE)
	for y in range(7, 19):
		var half: int = 4 if y < 10 else (4 - (y - 10) / 3)
		_rect(img, cx - half, y, cx + half, y, WOOD if y % 4 != 0 else WOOD_D)
		_px(img, cx - half - 1, y, OUTLINE)
		_px(img, cx + half + 1, y, OUTLINE)
	_rect(img, cx - 1, 19, cx + 1, 19, OUTLINE)
	_rect(img, cx, 9, cx, 14, GOLD)  # 뚜껑 십자가 (거꾸로)
	_rect(img, cx - 1, 12, cx + 1, 12, GOLD)
	return img


## 박쥐 둥지 1×1: 높은 나무 기둥 + 가로대에 거꾸로 매달린 박쥐
func _bat_roost() -> Image:
	var img := _new(16, 28)
	_rect(img, 3, 26, 12, 27, OUTLINE)  # 그림자
	_box(img, 6, 2, 9, 26, WOOD)
	_rect(img, 7, 3, 7, 25, WOOD_D)
	_box(img, 1, 3, 14, 5, WOOD)
	for x: int in [2, 6, 11]:  # 매달린 박쥐 3마리
		_px(img, x + 1, 6, OUTLINE)
		_rect(img, x, 7, x + 2, 9, OUTLINE)
		_px(img, x - 1, 8, OUTLINE)
		_px(img, x + 3, 8, OUTLINE)
		_px(img, x + 1, 9, BLOOD_L)
	return img


## 피의 장미 정원 2×2: 검은 철책 + 붉은 장미 덤불
func _rose_garden() -> Image:
	var img := _new(32, 36)
	var top: int = 4
	_rect(img, 1, top, 30, 34, DIRT)
	_dots(img, 2, top + 1, 29, 33, DIRT_D, 4)
	for b: Vector2i in [Vector2i(7, 12), Vector2i(20, 11), Vector2i(12, 22), Vector2i(24, 25), Vector2i(5, 28)]:
		for dy in range(-3, 4):
			for dx in range(-4, 5):
				if dx * dx + dy * dy * 2 <= 16:
					_px(img, b.x + dx, b.y + dy, LEAF if (dx + dy) % 3 != 0 else LEAF_D)
		for r: Vector2i in [Vector2i(-2, -1), Vector2i(1, -2), Vector2i(2, 1), Vector2i(-1, 2)]:
			_px(img, b.x + r.x, b.y + r.y, BLOOD)
			_px(img, b.x + r.x + 1, b.y + r.y, BLOOD_L)
	# 철책 (창 끝 기둥)
	for x in range(0, 32, 3):
		_rect(img, x, top - 3, x, top + 1, IRON)
		_px(img, x, top - 4, IRON_L)
		_rect(img, x, 33, x, 35, IRON)
	_rect(img, 0, top, 31, top, IRON)
	_rect(img, 0, 34, 31, 34, IRON)
	for y in range(top, 35, 3):
		_px(img, 0, y, IRON)
		_px(img, 31, y, IRON)
	_rect(img, 0, top, 0, 34, IRON)
	_rect(img, 31, top, 31, 34, IRON)
	return img


## 피 증류소 2×2: 돌집 + 구리 증류기 + 붉은 관
func _distillery() -> Image:
	var img := _new(32, 46)
	_house(img, 22, Color8(96, 60, 48), Color8(70, 42, 34), STONE, STONE_D)
	# 지붕 위 구리 솥 + 관
	for dy in range(-5, 6):
		for dx in range(-6, 7):
			var d: int = dx * dx + dy * dy
			if d <= 30:
				_px(img, 11 + dx, 12 + dy, OUTLINE if d >= 24 else (COPPER_D if dx > 2 else COPPER))
	_rect(img, 10, 4, 12, 6, COPPER_D)
	_rect(img, 12, 4, 24, 5, BLOOD_D)  # 관이 오른쪽으로
	_rect(img, 23, 5, 24, 18, BLOOD)
	_rect(img, 21, 17, 26, 20, BLOOD_D)  # 받는 통
	_rect(img, 22, 17, 25, 17, BLOOD_L)
	return img


## 구울 우리 3×3: 흙바닥 + 나무 울타리 + 쇠사슬 + 잿빛 구울
func _ghoul_pen() -> Image:
	var img := _new(48, 54)
	var top: int = 6
	_rect(img, 1, top, 46, 52, DIRT)
	_dots(img, 2, top + 2, 45, 51, DIRT_D, 4)
	for g: Vector2i in [Vector2i(12, 22), Vector2i(30, 18), Vector2i(22, 38), Vector2i(37, 34)]:
		_rect(img, g.x - 1, g.y - 4, g.x + 1, g.y - 2, GHOUL)  # 머리
		_px(img, g.x - 1, g.y - 3, BLOOD_L)
		_rect(img, g.x - 2, g.y - 1, g.x + 2, g.y + 3, Color8(110, 116, 104))  # 몸 (구부정)
		_px(img, g.x - 3, g.y, GHOUL)
		_px(img, g.x + 3, g.y + 1, GHOUL)
		_rect(img, g.x - 2, g.y + 4, g.x - 1, g.y + 5, OUTLINE)
		_rect(img, g.x + 1, g.y + 4, g.x + 2, g.y + 5, OUTLINE)
		_rect(img, g.x - 3, g.y + 6, g.x + 3, g.y + 6, Color(0, 0, 0, 0.3))
	# 말뚝 울타리
	for x in range(0, 48, 4):
		_rect(img, x, top - 5, x + 1, top + 1, WOOD)
		_px(img, x, top - 6, OUTLINE)
		_rect(img, x, 50, x + 1, 53, WOOD)
	_rect(img, 0, top - 2, 47, top - 2, WOOD_D)
	_rect(img, 0, 51, 47, 51, WOOD_D)
	_rect(img, 0, top, 1, 52, WOOD)
	_rect(img, 46, top, 47, 52, WOOD)
	for x in range(4, 44, 2):  # 쇠사슬 (앞 울타리)
		_px(img, x, 49 + x / 2 % 2, IRON_L)
	return img


## 피의 분수 2×2: 돌 분수 + 붉은 물
func _fountain() -> Image:
	var img := _new(32, 38)
	_rect(img, 0, 6, 31, 37, STONE_L)  # 돌 바닥
	_dots(img, 1, 7, 30, 36, STONE, 4)
	for dy in range(-11, 12):
		for dx in range(-12, 13):
			var d: float = dx * dx / 144.0 + dy * dy / 121.0
			if d <= 1.0:
				_px(img, 16 + dx, 24 + dy, OUTLINE if d > 0.82 else (STONE if d > 0.62 else (BLOOD if (dx + dy) % 5 != 0 else BLOOD_L)))
	_box(img, 14, 4, 18, 25, STONE)  # 가운데 기둥
	_rect(img, 12, 2, 20, 4, STONE_D)
	_rect(img, 15, 0, 17, 2, BLOOD_L)  # 뿜는 피
	_px(img, 13, 5, BLOOD)
	_px(img, 19, 5, BLOOD)
	_px(img, 12, 7, BLOOD)
	_px(img, 20, 7, BLOOD)
	return img


## 피의 목욕탕 3×3 (C-014): 검은 대리석 바닥 + 붉은 물 욕조 + 모서리 촛대 두 개
func _blood_bath() -> Image:
	var img := _new(48, 54)
	var marble := Color8(36, 34, 42)
	var marble_l := Color8(70, 66, 80)
	_box(img, 0, 6, 47, 53, marble)  # 바닥 단
	for i in 6:  # 대리석 결
		_rect(img, 3 + i * 7, 9 + (i % 3) * 13, 6 + i * 7, 9 + (i % 3) * 13, marble_l)
	_box(img, 5, 14, 42, 46, Color8(20, 18, 24))  # 욕조 테두리
	_rect(img, 6, 15, 41, 16, marble_l)
	for y in range(18, 45):  # 붉은 물
		for x in range(8, 40):
			_px(img, x, y, BLOOD if (x * 3 + y * 5) % 11 != 0 else BLOOD_L)
	for x in range(8, 40):
		_px(img, x, 18, BLOOD_D)
	for pair: Array in [[9, 26, 20], [24, 30, 14], [16, 38, 18]]:  # 물결
		_rect(img, pair[0], pair[1], pair[0] + pair[2], pair[1], BLOOD_L)
	_rect(img, 21, 44, 26, 47, marble_l)  # 계단
	for x: int in [2, 43]:  # 촛대
		_box(img, x, 0, x + 2, 9, IRON)
		_px(img, x + 1, 0, LIGHT)
		_px(img, x + 1, 1, BLOOD_L)
	return img


## 핏빛 예배당 3×3: 어두운 돌 교회 + 뒤집힌 십자가 첨탑 + 붉은 스테인드글라스
func _chapel() -> Image:
	var img := _new(48, 78)
	_house(img, 46, Color8(48, 36, 52), Color8(32, 24, 38), STONE_D, Color8(64, 62, 72), IRON, false)
	# 첨탑 (지붕 위 가운데)
	for y in range(4, 30):
		var half: int = 1 + (y - 4) / 5
		_rect(img, 24 - half, y, 24 + half, y, Color8(40, 30, 44))
		_px(img, 24 - half - 1, y, OUTLINE)
		_px(img, 24 + half + 1, y, OUTLINE)
	_rect(img, 24, 0, 24, 6, GOLD)  # 뒤집힌 십자가 (가로대가 아래쪽)
	_rect(img, 22, 4, 26, 4, GOLD)
	# 둥근 스테인드글라스 창
	for dy in range(-5, 6):
		for dx in range(-5, 6):
			var d: int = dx * dx + dy * dy
			if d <= 25:
				_px(img, 24 + dx, 38 + dy, OUTLINE if d >= 20 else (BLOOD_L if (dx * dy) % 3 == 0 else BLOOD))
	for x: int in [6, 40]:  # 옆 좁은 창도 붉게
		_rect(img, x, 52, x + 2, 60, OUTLINE)
		_rect(img, x + 1, 53, x + 1, 59, BLOOD)
	return img


## 안개 제단 2×2: 돌 단 + 제단 + 보라 안개
func _mist_altar() -> Image:
	var img := _new(32, 40)
	_box(img, 2, 12, 29, 38, STONE)  # 단
	_dots(img, 4, 14, 27, 36, STONE_D, 4)
	_rect(img, 3, 39, 28, 39, OUTLINE)
	_box(img, 9, 16, 22, 28, STONE_L)  # 제단
	_rect(img, 10, 17, 21, 18, PURPLE)  # 보라 천
	_rect(img, 15, 18, 16, 24, PURPLE_D)
	_px(img, 15, 21, BLOOD_L)
	# 안개 덩어리 (반투명)
	for m: Vector3i in [Vector3i(8, 8, 6), Vector3i(20, 6, 7), Vector3i(26, 14, 5), Vector3i(5, 20, 5), Vector3i(25, 30, 5), Vector3i(12, 33, 4)]:
		for dy in range(-m.z, m.z + 1):
			for dx in range(-m.z - 2, m.z + 3):
				if dx * dx + dy * dy * 3 <= m.z * m.z + 4:
					var x: int = m.x + dx
					var y: int = m.y + dy
					if x >= 0 and y >= 0 and x < 32 and y < 40:
						img.set_pixel(x, y, img.get_pixel(x, y).blend(Color(MIST, 0.45)))
	return img


## 가면 무도회장 4×4: 큰 저택 + 가면 간판 + 촛불 창
func _masquerade() -> Image:
	var img := _new(64, 86)
	_house(img, 44, PURPLE_D, PURPLE, Color8(74, 64, 82), Color8(58, 50, 66), BLOOD_D, false)
	for x: int in [6, 16, 42, 52]:  # 촛불 창 두 줄
		for y: int in [50, 64]:
			_box(img, x, y, x + 5, y + 7, LIGHT)
			_rect(img, x + 2, y + 1, x + 3, y + 6, Color8(240, 160, 70))
	_rect(img, 22, 76, 41, 76, GOLD)  # 계단
	# 지붕 가면 간판 (11×7)
	_box(img, 26, 32, 38, 40, PAPER, GOLD)
	_rect(img, 28, 34, 36, 37, OUTLINE)
	_px(img, 29, 35, PAPER)
	_px(img, 30, 35, PAPER)
	_px(img, 34, 35, PAPER)
	_px(img, 35, 35, PAPER)
	_px(img, 32, 37, PAPER)
	_rect(img, 27, 38, 27, 39, BLOOD)  # 리본
	_rect(img, 37, 38, 37, 39, BLOOD)
	# 굴뚝 둘
	_box(img, 8, 0, 11, 6, STONE_D)
	_box(img, 52, 0, 55, 6, STONE_D)
	return img


## 혈족 회랑 3×3: 긴 돌 회랑 + 초상화 창 (금테)
func _kin_gallery() -> Image:
	var img := _new(48, 66)
	_house(img, 30, SLATE, SLATE_D, STONE, STONE_D, IRON, false)
	for x: int in [4, 14, 28, 38]:  # 초상화 창 (긴 네모, 금테 + 붉은 얼굴 그림자)
		_box(img, x, 36, x + 6, 50, Color8(60, 30, 40), GOLD)
		_rect(img, x + 2, 39, x + 4, 41, Color8(220, 200, 190))
		_rect(img, x + 2, 42, x + 4, 47, BLOOD_D)
	_sign(img, 24, 25, _bat_crest)
	return img
