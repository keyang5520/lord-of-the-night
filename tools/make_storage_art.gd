## C-009 보관 건물 그림 2개 (목재 야적장 · 석재 창고), 32×46 (바닥 2×2 = 32×32 + 솟는 14)
## python(art_topdown.py)이 없는 환경용 임시 그림. 실행:
##   Godot --headless --path . --script res://tools/make_storage_art.gd
## → assets/pixel/td/buildings/timber_yard.png · stone_store.png (새 png는 에디터를 한 번 열거나 --import 하면 들어옴)
extends SceneTree

const W: int = 32
const H: int = 46
const OUT: String = "res://assets/pixel/td/buildings/%s.png"

const OUTLINE := Color8(28, 20, 24)
const BARK := Color8(110, 70, 38)
const BARK_D := Color8(78, 48, 28)
const RING := Color8(214, 176, 120)
const RING_D := Color8(170, 128, 80)
const FENCE := Color8(134, 92, 52)
const DIRT := Color8(92, 74, 52)
const DIRT_D := Color8(74, 58, 40)


func _init() -> void:
	_save(_timber_yard(), "timber_yard")
	_save(_stone_store(), "stone_store")
	quit()


func _save(img: Image, id: String) -> void:
	var path: String = ProjectSettings.globalize_path(OUT % id)
	var err: int = img.save_png(path)
	print("%s → %s (%s)" % [id, path, "ok" if err == OK else "오류 %d" % err])


func _rect(img: Image, x0: int, y0: int, x1: int, y1: int, c: Color) -> void:
	for y in range(maxi(y0, 0), mini(y1 + 1, img.get_height())):
		for x in range(maxi(x0, 0), mini(x1 + 1, img.get_width())):
			img.set_pixel(x, y, c)


## 통나무 끝 (동그라미 + 나이테)
func _log_end(img: Image, cx: int, cy: int) -> void:
	for dy in range(-2, 3):
		for dx in range(-2, 3):
			var d: int = dx * dx + dy * dy
			if d <= 5:
				img.set_pixel(cx + dx, cy + dy, OUTLINE if d >= 4 else (RING_D if d == 0 else RING))


## 통나무 더미: 옆으로 누운 통나무 줄 (몸통 + 앞쪽 끝)
func _log_pile(img: Image, x: int, y: int, cols: int, rows: int) -> void:
	for r in rows:
		var n: int = cols - r
		for i in n:
			var cx: int = x + i * 5 + r * 2 + 2
			var cy: int = y - r * 4
			_rect(img, cx - 2, cy - 6, cx + 2, cy - 2, BARK if (i + r) % 2 == 0 else BARK_D)
			_rect(img, cx - 2, cy - 7, cx + 2, cy - 7, OUTLINE)
			_log_end(img, cx, cy)


## 목재 야적장: 지붕 없는 흙바닥 + 낮은 울타리 + 통나무 더미 두 개
func _timber_yard() -> Image:
	var img := Image.create_empty(W, H, false, Image.FORMAT_RGBA8)
	var top: int = H - 32  # 바닥이 시작하는 줄
	_rect(img, 1, top + 2, W - 2, H - 2, DIRT)
	for i in 30:
		var x: int = 2 + (i * 7) % (W - 4)
		var y: int = top + 3 + (i * 11) % 28
		img.set_pixel(x, y, DIRT_D)
	# 울타리: 뒤·양옆 낮은 말뚝 + 가로대
	for x in range(1, W - 1, 3):
		_rect(img, x, top - 2, x, top + 2, FENCE)
		img.set_pixel(x, top - 3, OUTLINE)
	_rect(img, 1, top, W - 2, top, BARK_D)
	for y in range(top, H - 1, 3):
		_rect(img, 0, y - 2, 0, y + 1, FENCE)
		_rect(img, W - 1, y - 2, W - 1, y + 1, FENCE)
	_rect(img, 0, H - 2, W - 1, H - 2, BARK_D)
	# 더미 두 개 (뒤 큰 것 · 앞 작은 것)
	_log_pile(img, 3, top + 14, 5, 3)
	_log_pile(img, 7, H - 5, 4, 2)
	return img


## 석재 창고: 주거지 그림을 회색 돌집으로 + 문 위 곡괭이 간판
func _stone_store() -> Image:
	var src := Image.load_from_file(ProjectSettings.globalize_path(OUT % "house"))
	src.convert(Image.FORMAT_RGBA8)
	var img := Image.create_empty(W, H, false, Image.FORMAT_RGBA8)
	for y in H:
		for x in W:
			var c: Color = src.get_pixel(x, y)
			if c.a < 0.5:
				continue
			var v: float = c.get_luminance()
			# 돌 무늬: 밝기를 회청색으로, 벽돌 줄눈을 살짝
			var stone := Color(0.42, 0.44, 0.5).lerp(Color(0.78, 0.78, 0.82), clampf(v * 1.3, 0.0, 1.0))
			if y > H - 20 and (y % 4 == 0 or (x + (y / 4) * 3) % 7 == 0) and v > 0.25:
				stone = stone.darkened(0.25)
			img.set_pixel(x, y, Color(stone, c.a))
	# 곡괭이 간판 (문 위 가운데)
	var cx: int = W / 2
	var cy: int = H - 15
	_rect(img, cx - 4, cy - 4, cx + 4, cy + 3, Color8(60, 44, 32))
	_rect(img, cx - 3, cy - 3, cx + 3, cy + 2, Color8(150, 110, 70))
	for i in 5:  # 자루 (대각선)
		img.set_pixel(cx - 2 + i, cy + 2 - i, Color8(90, 60, 36))
	for dx in range(-3, 4):  # 날 (위쪽 활 모양)
		img.set_pixel(cx + 1 + dx, cy - 3 + absi(dx) / 2, Color8(200, 205, 215))
	return img
