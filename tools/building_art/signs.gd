extends RefCounted
## 건물 명패 (24×24 실제 픽셀): 나무 테두리 · 크림 바탕은 모두 같고 가운데 그림만 다름. 함수 s_<건물 id>.
## put_signs.gd가 새 건물 그림 (day_town/ 도구로 그린 것)의 PLACES 자리(지붕 앞면 · 박공)에 박음. 그림은 20×20 안, 작게 보여도 읽히게 굵은 덩어리와 검은 외곽선으로.

## 명패 자리: 그림 이름 (단계 그림은 <id>_<레벨>) → [가운데 x, 위 y] (실제 픽셀)
const PLACES: Dictionary = {
	"lumber_yard": [37, 12], "lumber_yard_2": [37, 5], "lumber_yard_3": [37, 20],
	"sawmill": [37, 17], "sawmill_2": [37, 5], "sawmill_3": [31, 19],
	"carpenter": [24, 44], "carpenter_2": [24, 18], "carpenter_3": [29, 50],
	"quarry": [37, 18], "quarry_2": [32, 40], "quarry_3": [35, 50],
	"mine": [37, 24], "mine_2": [37, 54], "mine_3": [33, 86],
	"brick_kiln": [37, 32], "brick_kiln_2": [24, 25], "brick_kiln_3": [37, 39],
	"smelter": [22, 42], "smelter_2": [22, 37], "smelter_3": [24, 64],
	"smithy": [39, 30], "smithy_2": [40, 28], "smithy_3": [37, 24],
	"farm": [28, 9], "farm_2": [30, 32], "farm_3": [30, 44],
	"canteen": [40, 15], "canteen_2": [40, 16], "canteen_3": [42, 31],
	"bakery": [31, 22], "bakery_2": [33, 22], "bakery_3": [37, 27],
	"mill": [37, 77], "mill_body": [37, 77], "mill_2": [37, 96], "mill_body_2": [37, 96], "mill_3": [37, 110], "mill_body_3": [37, 110],
	"hunting_lodge": [33, 30], "hunting_lodge_2": [33, 38], "hunting_lodge_3": [29, 40],
	"fishing_hut": [30, 16], "fishing_hut_2": [30, 11], "fishing_hut_3": [28, 21],
	"forager_hut": [37, 32], "forager_hut_2": [37, 30], "forager_hut_3": [50, 50],
	"smokehouse": [37, 28], "smokehouse_2": [37, 26], "smokehouse_3": [37, 26],
	"herb_hut": [33, 21], "herb_hut_2": [33, 24], "herb_hut_3": [37, 38],
	"bathhouse": [38, 25], "bathhouse_2": [38, 24], "bathhouse_3": [38, 50],
	"tavern": [37, 17], "tavern_2": [38, 18], "tavern_3": [38, 32],
	"shop": [39, 18], "shop_2": [39, 21], "shop_3": [39, 22],
	"tax_office": [37, 20], "tax_office_2": [37, 24], "tax_office_3": [37, 64],
	"storehouse": [38, 26], "storehouse_2": [38, 15], "storehouse_3": [38, 32],
	"dormitory": [52, 21], "dormitory_2": [52, 26], "dormitory_3": [52, 32],
	"hunters_guild": [38, 23], "hunters_guild_2": [38, 32], "hunters_guild_3": [29, 28],
	"training_yard": [57, 4], "training_yard_2": [66, 18], "training_yard_3": [66, 20],
	"school": [34, 56],
}

const K := Color("1b1020")
const PAPER := [Color("fff6e0"), Color("f3dcae")]
const WOOD := [Color("c07a48"), Color("95583b"), Color("5a2c28")]
const STEEL := [Color("eceaf4"), Color("a8a4c0"), Color("5d5670")]
const GOLD := [Color("ffe27a"), Color("f0a83a"), Color("a8642a")]
const RED := [Color("f0606a"), Color("c8324a"), Color("7e1a34")]
const GREEN := [Color("7ad05c"), Color("2f8a4c"), Color("1c5546")]
const BLUE := [Color("8fe0f0"), Color("3f9ad8"), Color("2a5fa8")]
const ORE := [Color("c98a5a"), Color("6e6470"), Color("47404d")]

var P: GDScript
var p


func _init(paint: GDScript) -> void:
	P = paint


## 이 그림(name)의 명패가 놓일 자리 (없으면 빈 사각형)
static func spot(name: String) -> Rect2i:
	var at: Array = PLACES.get(name, [])
	return Rect2i() if at.is_empty() else Rect2i(int(at[0]) - 12, int(at[1]), 24, 24)


## 그림 이름에 맞는 명패 (단계 · 방앗간 몸은 1단계 건물과 같은 그림)
func plaque(name: String) -> Image:
	p = P.new(24, 24, 1)
	call("s_" + name.trim_suffix("_2").trim_suffix("_3").trim_suffix("_body"))
	_edge()
	var art = p
	p = P.new(24, 24, 1)
	_board()
	p.img.blend_rect(art.img, Rect2i(0, 0, 24, 24), Vector2i.ZERO)
	return p.img


## 명패 바탕: 검은 외곽선 → 나무 테두리 → 크림 종이
func _board() -> void:
	p.n_rect(1, 0, 22, 24, K); p.n_rect(0, 1, 24, 22, K)
	p.n_rect(1, 1, 22, 22, WOOD[1]); p.n_rect(1, 1, 22, 1, WOOD[0]); p.n_rect(1, 1, 1, 22, WOOD[0]); p.n_rect(1, 22, 22, 1, WOOD[2])
	p.n_rect(3, 3, 18, 18, PAPER[0]); p.n_rect(3, 19, 18, 2, PAPER[1])


## 가운데 그림에 검은 외곽선 한 점
func _edge() -> void:
	var src: Image = p.img.duplicate()
	for y in range(3, 21):
		for x in range(3, 21):
			if src.get_pixel(x, y).a > 0.0:
				continue
			for d: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
				if src.get_pixel(x + d.x, y + d.y).a > 0.0:
					p.img.set_pixel(x, y, K)
					break


func _r(x: int, y: int, w: int, h: int, c: Color) -> void:
	p.n_rect(x, y, w, h, c)


func _l(x0: int, y0: int, x1: int, y1: int, c: Color, t: int = 2) -> void:
	p.n_line(x0, y0, x1, y1, c, t)


func _o(x: float, y: float, r: float, c: Color, ry: float = -1.0) -> void:
	p.n_circle(x, y, r, c, ry)


func _f(pts: Array, c: Color) -> void:
	p.n_poly(pts.map(func(a: Array) -> Vector2: return Vector2(a[0], a[1])), c)


# ── 재료 ──

func s_lumber_yard() -> void:  # 도끼
	_l(7, 17, 14, 7, WOOD[1]); _l(7, 17, 14, 7, WOOD[0], 1)
	_f([[10, 5], [14, 5], [19, 10], [17, 14], [13, 11], [9, 8]], STEEL[1])
	_l(18, 9, 17, 13, STEEL[0], 1); _l(11, 5, 14, 5, STEEL[0], 1)


func s_sawmill() -> void:  # 둥근 톱날
	for i in 10:
		var a: float = TAU * i / 10.0
		_r(int(12 + cos(a) * 7.0 - 1), int(12 + sin(a) * 7.0 - 1), 2, 2, STEEL[2])
	_o(12, 12, 6.5, STEEL[1]); _o(11.5, 11.5, 5.0, STEEL[0]); _o(12, 12, 2.2, RED[1])


func s_carpenter() -> void:  # 망치
	_l(11, 10, 11, 18, WOOD[1]); _r(11, 9, 1, 10, WOOD[0])
	_r(6, 5, 11, 5, STEEL[1]); _r(6, 5, 11, 2, STEEL[0]); _f([[16, 5], [19, 8], [19, 10], [16, 9]], STEEL[2])


func s_quarry() -> void:  # 곡괭이 + 돌
	_l(7, 16, 14, 8, WOOD[1]); _f([[5, 7], [9, 5], [14, 5], [18, 9], [19, 14], [16, 10], [12, 8]], STEEL[1]); _l(9, 5, 14, 5, STEEL[0], 1)
	_r(13, 15, 6, 4, STEEL[2]); _r(13, 15, 5, 2, STEEL[1])


func s_mine() -> void:  # 광차
	_f([[5, 9], [19, 9], [17, 15], [7, 15]], STEEL[2]); _r(5, 9, 14, 1, STEEL[0])
	_o(9, 8, 2.5, ORE[0]); _o(14, 7, 2.8, BLUE[1]); _r(13, 6, 1, 1, BLUE[0])
	_o(9, 17, 2, WOOD[2]); _o(15, 17, 2, WOOD[2])


func s_brick_kiln() -> void:  # 벽돌 셋
	for at: Array in [[8, 6], [4, 12], [12, 12]]:
		_r(at[0], at[1], 7, 5, RED[1]); _r(at[0], at[1], 7, 1, RED[0]); _r(at[0], at[1] + 4, 7, 1, RED[2])


func s_smelter() -> void:  # 쇳물 도가니
	_f([[6, 9], [18, 9], [16, 18], [8, 18]], STEEL[2]); _r(6, 8, 12, 3, GOLD[1]); _r(8, 8, 8, 1, GOLD[0])
	_f([[11, 3], [14, 7], [9, 7]], RED[0]); _r(8, 12, 2, 5, STEEL[1])


func s_smithy() -> void:  # 모루
	_f([[4, 7], [19, 7], [19, 10], [15, 12], [9, 12], [5, 10]], STEEL[2]); _r(7, 7, 12, 2, STEEL[1]); _r(7, 7, 12, 1, STEEL[0])
	_r(10, 12, 5, 3, STEEL[2]); _r(7, 15, 11, 3, STEEL[2]); _r(7, 15, 11, 1, STEEL[1])
	_r(11, 4, 2, 2, GOLD[0]); _r(8, 5, 1, 1, GOLD[1]); _r(15, 4, 1, 2, GOLD[1])


# ── 먹거리 ──

func s_farm() -> void:  # 밀 이삭
	_r(11, 9, 2, 10, GREEN[1])
	for y: int in [5, 8, 11]:
		_f([[11, y + 3], [7, y + 1], [7, y - 1], [11, y + 1]], GOLD[1]); _f([[13, y + 3], [17, y + 1], [17, y - 1], [13, y + 1]], GOLD[0])
	_r(11, 4, 2, 4, GOLD[0])


func s_canteen() -> void:  # 김 나는 그릇
	_o(12, 12, 7, RED[1], 6); _r(4, 4, 16, 7, Color(0, 0, 0, 0))
	for y in range(4, 11):
		for x in range(4, 20):
			p.img.set_pixel(x, y, Color(0, 0, 0, 0))
	_r(5, 10, 14, 2, GOLD[1]); _r(6, 10, 12, 1, GOLD[0]); _r(9, 17, 6, 2, RED[2])
	_r(9, 5, 1, 3, STEEL[1]); _r(12, 4, 1, 4, STEEL[1]); _r(15, 5, 1, 3, STEEL[1])


func s_bakery() -> void:  # 빵
	_o(12, 12, 8, GOLD[2], 5.5); _o(12, 11, 7.2, GOLD[1], 4.5); _o(11, 10, 5, GOLD[0], 2.2)
	for x: int in [8, 12, 16]:
		_l(x, 9, x - 2, 13, GOLD[2], 1)


func s_mill() -> void:  # 밀가루 자루
	_f([[8, 8], [16, 8], [19, 18], [5, 18]], PAPER[1]); _f([[9, 8], [12, 8], [10, 17], [6, 17]], Color.WHITE)
	_f([[8, 4], [16, 4], [14, 7], [10, 7]], PAPER[1]); _r(9, 7, 6, 1, RED[1]); _r(11, 11, 3, 4, GOLD[1])


func s_hunting_lodge() -> void:  # 활과 화살
	_l(8, 4, 13, 8, WOOD[1]); _l(13, 8, 13, 14, WOOD[1]); _l(13, 14, 8, 18, WOOD[1])
	_r(8, 5, 1, 13, STEEL[1]); _r(5, 11, 12, 1, WOOD[2]); _f([[16, 8], [20, 11.5], [16, 15]], STEEL[1])


func s_fishing_hut() -> void:  # 물고기
	_o(10.5, 12, 6.5, BLUE[1], 4.5); _o(10, 10.5, 4.5, BLUE[0], 2); _f([[15, 12], [20, 7], [20, 17]], BLUE[2]); _r(6, 10, 2, 2, K)


func s_forager_hut() -> void:  # 사과
	_o(9.5, 13, 4.8, RED[1], 5.5); _o(14.5, 13, 4.8, RED[1], 5.5); _o(8.5, 11, 1.8, RED[0]); _r(11, 5, 2, 4, WOOD[1]); _f([[13, 7], [18, 4], [18, 7], [14, 8]], GREEN[1])


func s_smokehouse() -> void:  # 훈제 고기
	_o(10, 11, 6, WOOD[1], 5.5); _o(9, 10, 4, RED[0], 3.2); _l(14, 14, 18, 18, PAPER[1], 2); _r(18, 16, 2, 4, PAPER[0])


# ── 마을 ──

func s_herb_hut() -> void:  # 초록 십자
	_r(9, 4, 6, 16, GREEN[1]); _r(4, 9, 16, 6, GREEN[1]); _r(9, 4, 6, 1, GREEN[0]); _r(4, 9, 5, 1, GREEN[0]); _r(15, 9, 5, 1, GREEN[0])
	_f([[12, 7], [15, 12], [9, 12]], RED[0]); _o(12, 13, 3, RED[0])


func s_bathhouse() -> void:  # 김 나는 욕조
	_r(4, 11, 16, 2, BLUE[0]); _f([[4, 13], [20, 13], [17, 19], [7, 19]], BLUE[1])
	for x: int in [7, 11, 15]:
		_r(x, 4, 2, 2, STEEL[1]); _r(x + 1, 6, 2, 2, STEEL[1]); _r(x, 8, 2, 2, STEEL[1])


func s_tavern() -> void:  # 맥주잔
	_r(14, 9, 5, 7, WOOD[1]); _r(15, 11, 2, 3, PAPER[0]); _r(6, 7, 9, 12, GOLD[1]); _r(7, 9, 2, 9, GOLD[0]); _r(6, 18, 9, 1, GOLD[2])
	_o(8, 7, 2.5, Color.WHITE); _o(11, 6, 2.7, Color.WHITE); _o(14, 7, 2.2, Color.WHITE)


func s_shop() -> void:  # 돈주머니
	_o(12, 14, 6.5, WOOD[1], 5.5); _f([[9, 9], [15, 9], [17, 4], [7, 4]], WOOD[1]); _r(9, 8, 6, 2, RED[1]); _o(12, 14, 3.2, GOLD[1]); _o(11.5, 13.5, 1.8, GOLD[0])


func s_tax_office() -> void:  # 장부와 금화
	_r(4, 5, 12, 14, BLUE[2]); _r(6, 5, 10, 12, PAPER[0]); _r(8, 7, 6, 1, STEEL[2]); _r(8, 9, 6, 1, STEEL[2]); _r(8, 11, 4, 1, STEEL[2])
	_o(15.5, 15.5, 4, GOLD[2]); _o(15.5, 15.5, 3, GOLD[0])


func s_storehouse() -> void:  # 나무 상자
	_r(5, 6, 14, 13, WOOD[1]); _l(6, 7, 17, 17, WOOD[0]); _l(17, 7, 6, 17, WOOD[0]); _r(5, 6, 14, 2, WOOD[2]); _r(5, 17, 14, 2, WOOD[2]); _r(5, 6, 2, 13, WOOD[2]); _r(17, 6, 2, 13, WOOD[2])


func s_dormitory() -> void:  # 침대
	_r(4, 6, 2, 13, WOOD[1]); _r(18, 11, 2, 8, WOOD[1]); _r(6, 14, 12, 3, WOOD[1]); _r(6, 11, 12, 3, RED[1]); _r(6, 11, 12, 1, RED[0]); _r(6, 9, 5, 3, Color.WHITE)


func s_hunters_guild() -> void:  # 엇갈린 칼
	_l(5, 5, 15, 15, STEEL[1]); _l(5, 5, 15, 15, STEEL[0], 1); _l(17, 5, 7, 15, STEEL[1]); _l(18, 5, 8, 15, STEEL[0], 1)
	_l(12, 17, 17, 12, GOLD[1]); _l(6, 12, 11, 17, GOLD[1]); _r(16, 16, 3, 3, WOOD[1]); _r(5, 16, 3, 3, WOOD[1])


func s_training_yard() -> void:  # 과녁
	_o(12, 12, 8, RED[1]); _o(12, 12, 6, Color.WHITE); _o(12, 12, 4, RED[1]); _o(12, 12, 1.8, GOLD[0])


func s_school() -> void:  # 펼친 책
	_f([[4, 7], [12, 9], [12, 18], [4, 16]], RED[1]); _f([[20, 7], [12, 9], [12, 18], [20, 16]], RED[1])
	_f([[5, 6], [12, 8], [12, 16], [5, 14]], Color.WHITE); _f([[19, 6], [12, 8], [12, 16], [19, 14]], PAPER[1]); _r(12, 8, 1, 9, WOOD[2])
