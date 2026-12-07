## 영주 집 1단계 그림 「큰 집」 (3×3 바닥, 48×70 = 바닥 48 + 솟는 22). 2단계부터는 성 그림 (castle.png).
## 오두막(house.png)과 같은 색: 빨간 지붕 · 나무 벽. 2층 창 · 굴뚝 · 보라 깃발 (뱀파이어 가문).
## 실행: Godot --headless --path . --script res://tools/make_manor_art.gd
## → assets/pixel/td/buildings/manor.png (새 png는 --import 하면 들어옴)
extends SceneTree

const W: int = 48
const H: int = 70
const OUT: String = "res://assets/pixel/td/buildings/manor.png"

const OUTLINE := Color8(28, 20, 24)
const ROOF := Color8(190, 62, 58)
const ROOF_D := Color8(128, 38, 40)
const ROOF_L := Color8(214, 96, 84)
const WALL := Color8(139, 90, 43)
const WALL_L := Color8(192, 138, 75)
const BEAM := Color8(90, 58, 34)
const STONE := Color8(118, 112, 120)
const STONE_D := Color8(84, 80, 90)
const GLASS := Color8(250, 214, 120)
const GLASS_D := Color8(200, 150, 70)
const BANNER := Color8(120, 52, 150)
const BANNER_D := Color8(80, 32, 104)


func _init() -> void:
	var img := Image.create(W, H, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	_roof(img)
	_wall(img)
	var err: int = img.save_png(ProjectSettings.globalize_path(OUT))
	print("manor → %s (%s)" % [OUT, "ok" if err == OK else "오류 %d" % err])
	quit()


func _rect(img: Image, x0: int, y0: int, x1: int, y1: int, c: Color) -> void:
	for y in range(maxi(y0, 0), mini(y1 + 1, H)):
		for x in range(maxi(x0, 0), mini(x1 + 1, W)):
			img.set_pixel(x, y, c)


func _box(img: Image, x0: int, y0: int, x1: int, y1: int, fill: Color) -> void:
	_rect(img, x0, y0, x1, y1, OUTLINE)
	_rect(img, x0 + 1, y0 + 1, x1 - 1, y1 - 1, fill)


## 지붕 (위에서 본 면): 기와 줄 · 가운데 용마루 · 굴뚝
func _roof(img: Image) -> void:
	_box(img, 0, 6, W - 1, 35, ROOF)
	for y in range(10, 35, 4):  # 기와 줄
		_rect(img, 1, y, W - 2, y, ROOF_D)
		for x in range(1 + (y / 4 % 2) * 3, W - 1, 6):
			img.set_pixel(x, y - 1, ROOF_D)
	_rect(img, 1, 20, W - 2, 21, ROOF_L)  # 용마루
	_rect(img, 1, 22, W - 2, 22, ROOF_D)
	# 굴뚝 (돌, 지붕 위로 솟음)
	_box(img, 34, 0, 40, 12, STONE)
	_rect(img, 35, 1, 39, 1, STONE_D)
	_rect(img, 35, 6, 39, 6, STONE_D)
	# 깃발 (보라, 가문 문장)
	_rect(img, 7, 0, 7, 14, OUTLINE)
	_box(img, 8, 1, 15, 8, BANNER)
	_rect(img, 10, 3, 13, 6, BANNER_D)


## 앞벽 (2층): 나무 판자 · 들보 · 창 4 · 문 · 돌 기단
func _wall(img: Image) -> void:
	_box(img, 1, 35, W - 2, H - 1, WALL)
	for x in range(4, W - 3, 4):  # 판자 결
		_rect(img, x, 37, x, H - 6, WALL_L)
	_rect(img, 2, 50, W - 3, 51, BEAM)  # 층 사이 들보
	_rect(img, 2, 36, W - 3, 37, BEAM)
	for x in [2, W / 2 - 1, W - 4]:
		_rect(img, x, 36, x + 1, H - 6, BEAM)
	# 2층 창 2 · 1층 창 2 (불 켜짐)
	for wx in [7, 32]:
		_window(img, wx, 40)
		_window(img, wx, 54)
	# 문 (가운데, 아치 대신 각진 틀)
	_box(img, 19, 53, 28, H - 5, BEAM)
	_rect(img, 21, 55, 26, H - 6, WALL)
	_rect(img, 23, 55, 24, H - 6, BEAM)
	img.set_pixel(25, 61, GLASS)  # 손잡이
	# 돌 기단
	_rect(img, 1, H - 5, W - 2, H - 2, STONE)
	for x in range(3, W - 2, 5):
		_rect(img, x, H - 5, x, H - 2, STONE_D)
	_rect(img, 1, H - 1, W - 2, H - 1, OUTLINE)


func _window(img: Image, x: int, y: int) -> void:
	_box(img, x, y, x + 8, y + 7, GLASS)
	_rect(img, x + 4, y + 1, x + 4, y + 6, OUTLINE)
	_rect(img, x + 1, y + 4, x + 7, y + 4, OUTLINE)
	_rect(img, x + 1, y + 1, x + 3, y + 1, GLASS_D)
