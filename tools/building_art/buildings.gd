extends SceneTree
## 건물 도트 그림 만들기: godot --headless --script buildings.gd -- <출력 폴더> [id ...]
## 밤 불빛 그림(창 · 등불 색만)은 <출력 폴더>/lights 에 같이 나옴 → assets/pixel/td/lights 로 옮김

var P: GDScript


func _init() -> void:
	P = load(get_script().resource_path.get_base_dir() + "/paint.gd")
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var out_dir: String = args[0]
	DirAccess.make_dir_recursive_absolute(out_dir + "/lights")
	var ids: Array = Array(args.slice(1))
	if ids.is_empty():
		for m in get_method_list():
			if String(m.name).begins_with("b_"):
				ids.append(String(m.name).substr(2))
	for id in ids:
		cur_id = id
		var p = call("b_" + id)
		p.outline()
		p.img.save_png(out_dir + "/" + id + ".png")
		var lit: Image = p.lights()
		if lit != null:   # 밤 창 불빛 (td/lights, 밤에 이 색만 밝게 덧그림)
			lit.save_png(out_dir + "/lights/" + id + ".png")
		print(id, " ", p.W, "x", p.H)
	if "mill" in ids:  # 지도용 방앗간 몸 (날개 없음): 날개는 영지 화면이 돌려 그림 (C-179)
		cur_id = "mill"
		mill_sails = false
		var body = b_mill()
		body.outline()
		body.img.save_png(out_dir + "/mill_body.png")
		body.lights().save_png(out_dir + "/lights/mill_body.png")
		mill_sails = true
		print("mill_body ", body.W, "x", body.H)
	quit()


## 칸 2배 (C-178): 줄로 잇는 작은 것만 1×1 그대로 (그림도 예전 해상도)
const KEEP_SMALL: Array[String] = ["fence", "streetlamp", "torch_pillar", "flowerbed"]
var cur_id: String = ""
## 방앗간 날개를 그리나 (false = 지도용 몸 mill_body, C-179)
var mill_sails: bool = true
## 영주 집 앞에 의뢰 게시판을 그리나 (*_board 그림)
var quest_board_on: bool = false


func mk(w: int, h: int):
	return P.new(w, h, 1 if KEEP_SMALL.has(cur_id) else 2)


# ── 농장 3x3: 밭 이랑 + 빨간 헛간 + 사일로 + 허수아비 ──
func b_farm():
	var p = mk(48, 58)
	# 밭 (발자리 앞쪽)
	p.rect(2, 28, 44, 28, P.DIRT[2])
	for j in range(29, 55, 3):
		p.hline(2, j, 44, P.DIRT[1])
		p.hline(2, j + 1, 44, P.DIRT[0])
	for j in range(29, 55, 3):
		for i in range(3, 22, 3):   # 밀 (금색)
			p.vline(i, j - 2, 3, P.THATCH[1]); p.px(i, j - 3, P.THATCH[0])
		for i in range(26, 45, 4):  # 양배추 (초록)
			p.rect(i, j - 1, 3, 2, P.GREEN[1]); p.px(i + 1, j - 2, P.GREEN[0])
	# 울타리 (앞)
	for i in range(2, 46, 4):
		p.vline(i, 52, 5, P.WOOD[1])
	p.hline(2, 53, 44, P.WOOD[0]); p.hline(2, 55, 44, P.WOOD[2])
	# 허수아비
	p.vline(23, 34, 12, P.WOOD[2]); p.hline(19, 38, 9, P.WOOD[2])
	p.rect(21, 37, 5, 5, P.RED[1]); p.circle(23.5, 33.5, 2.2, P.THATCH[0])
	p.hline(20, 31, 8, P.WOOD[2]); p.rect(21, 29, 5, 2, P.WOOD[2])
	# 헛간 (뒤 왼쪽)
	p.roof_gable(3, 2, 22, 12, P.RED, P.RED)
	p.rect(11, 7, 6, 5, P.WHITE); p.box(11, 7, 6, 5, P.OUT)
	p.wall_planks(3, 14, 22, 14, P.RED)
	p.rect(9, 18, 10, 10, P.WOOD[2]); p.box(9, 18, 10, 10, P.WHITE)
	p.line(9, 18, 18, 27, P.WHITE); p.line(18, 18, 9, 27, P.WHITE)
	# 사일로
	p.rect(29, 8, 10, 20, P.STONE[0]); p.rect(35, 8, 4, 20, P.STONE[1])
	for j in range(11, 28, 4):
		p.hline(29, j, 10, P.STONE[2])
	p.circle(34, 8, 5, P.SLATE[0], 3); p.circle(35.5, 8.5, 3.0, P.SLATE[1], 2)
	# 짚더미
	p.rect(40, 22, 6, 5, P.THATCH[0]); p.hline(40, 24, 6, P.THATCH[1]); p.box(39, 21, 8, 7, P.OUT)
	return p


# ── 방앗간 2x2: 돌 탑 + 원뿔 지붕 + 날개 넷 ──
func b_mill():
	var p = mk(32, 62)
	p.yard(4, 50, 24, 10)
	# 탑 (아래로 넓어짐)
	p.poly([Vector2(9, 24), Vector2(23, 24), Vector2(26, 59), Vector2(6, 59)], P.STONE[0])
	p.poly([Vector2(18, 24), Vector2(23, 24), Vector2(26, 59), Vector2(20, 59)], P.STONE[1])
	for j in range(27, 59, 4):
		p.hline(8, j, 17, P.STONE[2])
	p.door(13, 52, 5, 7)
	p.window(15, 38, 2, 3)
	# 원뿔 지붕
	p.roof_cone(16, 10, 20, 15, P.THATCH)
	# 날개 (X자)
	var c := Vector2i(16, 24)
	for d in ([Vector2i(-1, -1), Vector2i(1, -1), Vector2i(1, 1), Vector2i(-1, 1)] if mill_sails else []):
		var e: Vector2i = c + d * 13
		p.line(c.x, c.y, e.x, e.y, P.WOOD[2])
		# 돛: 날개 옆 격자
		for k in range(4, 13, 2):
			var q: Vector2i = c + d * k
			var side: Vector2i = Vector2i(d.y, -d.x) if d.x * d.y > 0 else Vector2i(-d.y, d.x)
			p.px(q.x + side.x, q.y + side.y, P.WHITE)
			p.px(q.x + side.x * 2, q.y + side.y * 2, P.PLASTER[1])
			p.px(q.x + side.x, q.y, P.PLASTER[0])
	p.circle(16, 24, 1.6, P.WOOD[2])
	# 곡식 자루
	p.rect(23, 53, 4, 5, P.PLASTER[1]); p.rect(26, 55, 4, 4, P.PLASTER[0]); p.box(22, 52, 9, 8, P.OUT)
	return p


# ── 대장간 3x3: 돌집 + 열린 화덕 헛간 + 모루 + 큰 굴뚝 ──
func b_smithy():
	var p = mk(48, 66)
	p.yard(2, 44, 44, 20, P.DSTONE)
	# 본채
	p.roof_side(3, 18, 26, 18, P.SLATE)
	p.chimney(8, 10, 9, P.STONE, true)
	p.circle(10, 4, 2.6, P.SMOKE[1]); p.circle(13, 2, 2.0, P.SMOKE[1])
	p.wall_stone(3, 36, 26, 20)
	p.door(6, 48, 5, 8)
	p.window(16, 42, 3, 3); p.window(22, 42, 3, 3)
	# 대장간 간판 (모루 모양)
	p.rect(14, 49, 9, 5, P.WOOD[1]); p.rect(16, 50, 5, 2, P.DSTONE[2]); p.rect(17, 52, 3, 1, P.DSTONE[2])
	# 화덕 헛간 (오른쪽, 기울어진 지붕)
	p.poly([Vector2(29, 30), Vector2(46, 34), Vector2(46, 38), Vector2(29, 35)], P.WOOD[1])
	p.line(29, 34, 46, 37, P.WOOD[2])
	p.vline(44, 37, 19, P.WOOD[2]); p.vline(30, 35, 21, P.WOOD[2])
	p.rect(31, 38, 13, 18, Color("2a1626"))
	# 화덕 (벽돌 + 불)
	p.rect(32, 46, 10, 9, P.RED[2]); p.hline(32, 49, 10, P.OUT); p.hline(32, 52, 10, P.OUT)
	p.rect(34, 44, 6, 4, P.FIRE[2]); p.rect(35, 43, 4, 3, P.FIRE[1]); p.rect(36, 42, 2, 2, P.FIRE[0])
	for k in 6:
		p.px(33 + k * 2, 40 - (k % 3), Color(1.0, 0.7, 0.3, 0.8))
	# 모루 (앞마당)
	p.rect(33, 59, 9, 2, P.DSTONE[0]); p.rect(35, 61, 5, 2, P.DSTONE[1]); p.rect(34, 63, 7, 1, P.DSTONE[2])
	p.px(41, 59, P.DSTONE[0]); p.box(32, 58, 11, 7, P.OUT)
	# 무기 걸이
	p.vline(5, 58, 6, P.WOOD[2]); p.vline(12, 58, 6, P.WOOD[2]); p.hline(5, 59, 8, P.WOOD[2])
	p.vline(7, 56, 7, P.STONE[0]); p.vline(10, 56, 7, P.STONE[0]); p.px(7, 55, P.WHITE); p.px(10, 55, P.WHITE)
	return p


# ── 상점 2x2: 앞박공 + 줄무늬 차양 + 진열대 + 금화 간판 ──
func b_shop():
	var p = mk(32, 50)
	p.yard(2, 40, 28, 9, P.STONE)
	p.wall_timber(4, 24, 24, 20)
	p.roof_gable(4, 4, 24, 20, P.TEAL)
	p.window(14, 14, 4, 3)
	# 차양 (빨강·하양 줄)
	p.poly([Vector2(2, 28), Vector2(30, 28), Vector2(31, 33), Vector2(1, 33)], P.WHITE)
	for i in range(2, 30, 4):
		p.rect(i, 28, 2, 5, P.RED[1])
	for i in range(1, 31, 2):
		p.px(i, 33, P.RED[2])
	# 가게 안 (어둠) + 진열대
	p.rect(6, 34, 20, 6, Color("2a1626"))
	p.rect(5, 39, 22, 4, P.WOOD[1]); p.hline(5, 39, 22, P.WOOD[0])
	for i in range(7, 15, 2):  # 사과
		p.px(i, 38, P.RED[0]); p.px(i + 1, 38, P.RED[1])
	p.rect(16, 37, 3, 2, P.THATCH[0])    # 빵
	p.rect(21, 36, 2, 3, P.TEAL[0]); p.rect(24, 36, 2, 3, P.PURPLE[0])  # 물약 병
	# 매단 간판 (금화)
	p.hline(27, 23, 5, P.WOOD[2]); p.vline(30, 23, 2, P.OUT)
	p.circle(30, 27.5, 2.6, P.GOLD); p.px(30, 27, P.THATCH[2])
	# 상자 · 통
	p.crate(2, 43, 5); p.barrel(25, 42)
	return p


# ── 우물 1x1: 둥근 돌 + 작은 지붕 + 두레박 ──
func b_well():
	var p = mk(16, 26)
	p.circle(8, 20, 6.5, P.STONE[1], 4.5)
	p.circle(8, 19, 6.5, P.STONE[0], 4.0)
	p.circle(8, 18.5, 4.2, P.WATER[2], 2.3)
	p.circle(7.5, 18.2, 2.0, P.WATER[1], 1.0)
	p.hline(3, 21, 11, P.STONE[2]); p.px(5, 22, P.STONE[2]); p.px(10, 22, P.STONE[2])
	# 기둥 · 지붕
	p.vline(2, 8, 12, P.WOOD[2]); p.vline(13, 8, 12, P.WOOD[2])
	p.roof_gable(1, 2, 14, 7, P.RED, P.RED)
	p.hline(3, 10, 10, P.WOOD[1])
	p.vline(8, 11, 4, P.DSTONE[2])
	p.rect(7, 15, 3, 3, P.WOOD[0]); p.hline(7, 16, 3, P.DSTONE[2])
	return p


# ── 벌목장 2x2: 기둥 헛간 + 통나무 더미 + 그루터기와 도끼 ──
func b_lumber_yard():
	var p = mk(32, 48)
	p.yard(1, 32, 30, 15)
	for k in 10:  # 톱밥
		p.px(4 + k * 3, 44 - k % 3, P.THATCH[0])
	# 헛간 지붕 (한쪽 경사)
	p.poly([Vector2(2, 12), Vector2(29, 8), Vector2(30, 14), Vector2(1, 19)], P.WOOD[1])
	for j in 4:
		p.line(2, 14 + j, 29, 10 + j, P.WOOD[2] if j % 2 == 0 else P.WOOD[0])
	p.vline(3, 19, 17, P.WOOD[2]); p.vline(28, 14, 22, P.WOOD[2])
	p.rect(4, 19, 24, 15, Color("2a1626"))
	# 헛간 안: 판자 쌓음
	for j in range(26, 34, 2):
		p.hline(6, j, 20, P.WOOD[0]); p.hline(6, j + 1, 20, P.WOOD[2])
	# 통나무 더미 (앞 왼쪽, 둥근 끝)
	for r in [[5, 38], [10, 38], [15, 38], [7.5, 34], [12.5, 34]]:
		p.circle(r[0], r[1], 2.8, P.LOG[1])
		p.circle(r[0], r[1], 1.8, P.WOOD[0])
		p.px(int(r[0]), int(r[1]), P.LOG[2])
	# 그루터기 + 도끼
	p.rect(22, 38, 7, 4, P.LOG[1]); p.circle(25.5, 38, 3.5, P.WOOD[0], 1.5); p.box(21, 37, 9, 6, P.OUT)
	p.line(25, 37, 28, 31, P.WOOD[2]); p.rect(27, 30, 3, 2, P.STONE[0])
	return p


# ════════ 집 ════════

# 오두막 2x2: 반목조 벽 + 빨간 지붕 + 굴뚝 + 꽃상자
func b_house():
	var p = mk(32, 46)
	p.yard(3, 42, 26, 3, P.GREEN)
	p.chimney(22, 5, 8, P.STONE, true)
	p.moon(14, 3)
	p.roof_side(4, 9, 24, 21, P.RED)
	p.wall_timber(4, 30, 24, 14)
	p.door(14, 36, 4, 7)
	p.window(7, 33, 4, 4); p.window(21, 33, 4, 4)
	p.flowers(6, 37, 6, [P.RED[0], P.GOLD]); p.flowers(20, 37, 6, [P.RED[0], P.WHITE])
	return p


# 움막 1x1: 처진 짚 지붕 + 기운 통나무 벽 + 물 받는 양동이
func b_hovel():
	var p = mk(16, 24)
	p.wall_planks(2, 13, 12, 9, P.LOG)
	p.px(5, 16, P.OUT); p.px(10, 18, P.OUT)  # 구멍
	p.poly([Vector2(1, 14), Vector2(5, 4), Vector2(12, 6), Vector2(15, 14)], P.THATCH[1])
	p.poly([Vector2(5, 4), Vector2(12, 6), Vector2(11, 8), Vector2(6, 7)], P.THATCH[0])
	p.line(1, 14, 15, 14, P.THATCH[2]); p.px(8, 9, P.THATCH[2]); p.px(4, 11, P.THATCH[2])
	p.door(6, 17, 3, 5, P.LOG)
	p.rect(11, 19, 3, 3, P.DSTONE[1]); p.px(12, 19, P.WATER[0])  # 양동이
	return p


# 공동 숙소 3x3: 긴 2층 건물 + 창 두 줄 + 빨래줄
# 판자집 (움막 2단계): 곧게 선 판자벽 + 앞박공 널지붕 + 난로 연통 + 창 하나 + 장작더미
func b_hovel_2():
	var p = mk(16, 32)
	# 난로 연통 (지붕 오른쪽 뒤)
	p.n_rect(23, 9, 4, 16, P.DSTONE[1]); p.n_rect(23, 9, 1, 16, P.STONE[1]); p.n_rect(26, 9, 1, 16, P.DSTONE[2])
	p.n_rect(21, 7, 8, 3, P.DSTONE[2]); p.n_rect(21, 7, 8, 1, P.STONE[1])
	p.circle(13, 2, 1.3, P.SMOKE[0])
	p.wall_planks(2, 18, 12, 12, P.WOOD)
	p.roof_gable(2, 6, 12, 12, P.LOG, P.WOOD)
	p.n_rect(14, 26, 5, 5, P.DARK); p.n_rect(15, 27, 3, 3, P.LIT)  # 다락 창
	p.door(4, 23, 3, 7, P.LOG)
	p.window(10, 22, 2, 3)
	# 장작더미 (창 아래)
	p.n_rect(18, 57, 11, 5, P.WOOD[2]); p.n_rect(20, 54, 6, 4, P.WOOD[2])
	for q in [Vector2i(19, 58), Vector2i(23, 58), Vector2i(21, 55)]:
		p.n_rect(q.x, q.y, 4, 3, P.WOOD[0]); p.n_rect(q.x + 1, q.y + 1, 2, 1, P.THATCH[0]); p.n_rect(q.x + 3, q.y, 1, 3, P.WOOD[2])
	return p


# 석조 주택 (움막 3단계): 돌벽 + 높은 푸른 기와 + 지붕창 + 돌 굴뚝 + 꽃상자 + 붉은 문
func b_hovel_3():
	var p = mk(16, 38)
	p.chimney(11, 5, 9, P.STONE, true)
	p.roof_side(2, 7, 12, 14, P.SLATE)
	p.wall_stone(2, 21, 12, 15, P.STONE)
	# 지붕창 (가운데 앞박공)
	p.n_rect(9, 29, 13, 12, P.SLATE[2]); p.n_rect(10, 29, 11, 12, P.STONE[1]); p.n_rect(10, 29, 2, 12, P.STONE[0])
	p.n_poly([Vector2(15, 20), Vector2(16, 20), Vector2(25, 30), Vector2(6, 30)], P.SLATE[2])
	p.n_line(15, 21, 7, 29, P.WHITE, 2); p.n_line(15, 21, 22, 29, P.STONE[0], 2)  # 흰 박공 널
	p.n_rect(12, 30, 7, 9, P.DARK); p.n_rect(13, 31, 5, 7, P.LIT2); p.n_rect(13, 31, 5, 3, P.LIT); p.n_rect(15, 31, 1, 7, P.WOOD[2])
	p.door(4, 29, 3, 7, P.RED)
	p.window(10, 27, 2, 4)
	p.flowers(9, 32, 4, [P.RED[0], P.GOLD])
	return p


func b_dormitory():
	var p = mk(48, 60)
	p.yard(2, 52, 44, 7, P.DIRT)
	p.roof_side(3, 12, 42, 16, P.SLATE)
	p.chimney(9, 6, 7, P.STONE, false); p.chimney(36, 6, 7, P.STONE, true)
	p.wall_timber(3, 28, 42, 25)
	for i in [7, 14, 29, 36]:
		p.window(i, 32, 3, 3); p.window(i, 42, 3, 3)
	p.door(22, 45, 5, 8)
	p.rect(21, 42, 7, 2, P.WOOD[2])
	# 빨래줄
	p.vline(2, 49, 9, P.WOOD[2]); p.vline(16, 49, 9, P.WOOD[2]); p.line(2, 50, 16, 50, P.OUT)
	p.rect(4, 51, 3, 4, P.WHITE); p.rect(8, 51, 3, 3, P.TEAL[0]); p.rect(12, 51, 3, 4, P.RED[0])
	p.barrel(40, 52)
	return p


# 큰 집 3x3: 돌 아래층 + 앞박공 날개 (ㄱ자) + 정원
func b_big_house():
	var p = mk(48, 62)
	p.yard(2, 54, 44, 7, P.GREEN)
	# 뒤 본채
	p.roof_side(3, 10, 28, 16, P.SLATE)
	p.chimney(8, 4, 7, P.STONE, true)
	p.wall_stone(3, 26, 28, 12)
	p.wall_timber(3, 38, 28, 17)
	p.window(7, 29, 3, 3); p.window(14, 29, 3, 3)
	p.window(7, 43, 3, 3); p.window(14, 43, 3, 3)
	p.door(22, 47, 5, 8)
	# 앞 날개 (앞박공)
	p.wall_stone(31, 38, 15, 17)
	p.roof_gable(31, 20, 15, 18, P.SLATE)
	p.window(36, 29, 4, 3)
	p.window(34, 43, 3, 4); p.window(40, 43, 3, 4)
	# 정원
	p.flowers(4, 56, 14, [P.RED[0], P.GOLD, P.PURPLE[0]])
	p.bush(43, 57, 2.6)
	return p


# ════════ 먹을 것 ════════

# 식당 3x3: 큰 굴뚝 집 + 바깥 긴 식탁 + 그릇 간판
func b_canteen():
	var p = mk(48, 62)
	p.yard(2, 44, 44, 17, P.DIRT)
	p.roof_side(3, 12, 30, 14, P.RED)
	p.chimney(26, 3, 10, P.STONE, true)
	p.circle(30, 1, 2.0, P.SMOKE[1])
	p.wall_planks(3, 26, 30, 17)
	p.door(8, 35, 5, 8)
	p.window(17, 31, 4, 3); p.window(25, 31, 4, 3)
	# 그릇 간판
	p.sign_board(35, 28, 9, 7, P.PLASTER[0])
	p.circle(39.5, 32, 3, P.WOOD[1], 1.6); p.hline(37, 30, 5, P.WHITE); p.px(39, 29, Color(1, 1, 1, 0.6))
	p.vline(39, 35, 9, P.WOOD[2])
	# 긴 식탁 + 의자
	for row in [47, 55]:
		p.rect(6, row, 26, 3, P.WOOD[0]); p.hline(6, row + 3, 26, P.WOOD[2])
		p.hline(6, row + 5, 26, P.WOOD[1])
		for i in range(8, 30, 5):
			p.rect(i, row - 1, 2, 1, P.WHITE); p.px(i, row - 1, P.THATCH[0])
	# 솥
	p.circle(40, 53, 4, P.DSTONE[2], 3); p.circle(40, 51, 3.2, P.FIRE[1], 1.2); p.steam(40, 46)
	p.rect(37, 56, 7, 2, P.FIRE[2])
	return p


# 사냥막 2x2: 통나무집 + 문 위 뿔 + 가죽 말리는 틀
func b_hunting_lodge():
	var p = mk(32, 46)
	p.yard(1, 38, 30, 7)
	p.roof_side(3, 12, 22, 12, P.THATCH)
	p.wall_planks(3, 24, 22, 17, P.LOG)
	for j in range(26, 40, 3):
		p.hline(3, j, 22, P.LOG[2])
	p.door(11, 33, 5, 8)
	# 사슴뿔
	p.rect(12, 28, 3, 2, P.PLASTER[0])
	p.line(12, 28, 9, 25, P.PLASTER[0]); p.line(14, 28, 17, 25, P.PLASTER[0]); p.px(9, 27, P.PLASTER[0]); p.px(17, 27, P.PLASTER[0])
	p.window(20, 29, 3, 3)
	# 가죽 틀
	p.vline(26, 28, 15, P.WOOD[2]); p.vline(31, 28, 15, P.WOOD[2]); p.hline(26, 29, 6, P.WOOD[2])
	p.rect(27, 31, 4, 8, P.DIRT[0]); p.px(28, 33, P.DIRT[2]); p.px(29, 36, P.DIRT[2])
	# 고기 매단 줄
	p.line(3, 35, 1, 44, P.OUT)
	p.rect(4, 39, 2, 4, P.RED[1]); p.rect(7, 39, 2, 4, P.RED[1]); p.hline(3, 38, 7, P.WOOD[2])
	return p


# 낚시터 7x7칸 (C-191): 흙 둔치 + 큰 못 + 청록 지붕 오두막 + 못 위로 나온 잔교 · 조각배 · 생선 말리는 줄
func b_fishing_hut():
	var p = mk(56, 72)
	p.yard(1, 24, 54, 47, P.GREEN)
	# 못
	p.circle(33, 48, 21.5, P.DIRT[1], 16.5)
	p.circle(33, 48, 20.0, P.WATER[2], 15.0)
	p.circle(33, 47.4, 18.6, P.WATER[1], 13.6)
	for w in [[20, 40, 5], [38, 38, 6], [44, 46, 5], [30, 57, 7], [40, 55, 4], [18, 50, 4]]:
		p.hline(w[0], w[1], w[2], P.WATER[0])
	for l in [[43, 41], [46, 51], [24, 56]]:  # 연잎
		p.circle(l[0], l[1], 2.2, P.GREEN[2], 1.3); p.circle(l[0] - 0.3, l[1] - 0.3, 1.6, P.GREEN[1], 0.8)
	p.px(43, 40, P.PLUM[0])
	# 갈대
	for r in [[52, 37], [54, 41], [51, 58], [15, 59], [48, 61]]:
		p.vline(r[0], r[1] - 7, 8, P.GREEN[2]); p.vline(r[0] + 1, r[1] - 5, 6, P.GREEN[1]); p.vline(r[0], r[1] - 9, 3, P.LOG[2])
	# 오두막
	p.shadow(4, 38, 25, 2)
	p.wall_planks(5, 20, 23, 19, P.WOOD)
	p.roof_side(2, 6, 29, 15, P.TEAL)
	p.chimney(23, 1, 7)
	p.door(9, 29, 6, 10)
	p.window(19, 27, 4, 4)
	p.sign_board(17, 21, 8, 4)
	p.rect(19, 22, 3, 2, P.WATER[2]); p.px(22, 22, P.WATER[2]); p.px(22, 23, P.WATER[2])
	# 잔교 (집 앞 → 못 가운데)
	for i in [9, 18, 27, 34]:
		p.vline(i, 47, 6, P.WOOD[2])
	p.rect(6, 41, 30, 6, P.WOOD[1]); p.hline(6, 41, 30, P.WOOD[0]); p.hline(6, 46, 30, P.WOOD[2])
	for i in range(10, 36, 4):
		p.vline(i, 42, 4, P.WOOD[2])
	p.barrel(6, 36)
	p.crate(29, 36, 5)
	# 조각배
	p.poly([Vector2(31, 50), Vector2(46, 50), Vector2(43, 55), Vector2(34, 55)], P.LOG[1])
	p.hline(31, 50, 15, P.LOG[0]); p.hline(34, 52, 9, P.LOG[2]); p.line(36, 49, 45, 46, P.WOOD[0])
	# 생선 말리는 줄
	p.vline(38, 21, 13, P.WOOD[2]); p.vline(53, 21, 13, P.WOOD[2]); p.hline(38, 22, 16, P.WOOD[1])
	for i in [41, 45, 49]:
		p.rect(i, 23, 2, 5, P.STONE[0]); p.rect(i, 25, 2, 1, P.SLATE[0]); p.px(i, 28, P.STONE[2]); p.px(i + 1, 28, P.STONE[2])
	# 앞 둔치
	p.bush(5, 63, 3.2); p.bush(50, 67, 2.8)
	p.flowers(8, 67, 9, [P.GOLD, P.WHITE])
	return p


# 채집꾼 오두막 2x2: 잎 지붕 + 과일 바구니 + 딸기 덤불
func b_forager_hut():
	var p = mk(32, 46)
	p.yard(1, 38, 30, 7, P.GREEN)
	p.wall_planks(6, 26, 20, 14, P.LOG)
	p.poly([Vector2(3, 27), Vector2(16, 9), Vector2(29, 27)], P.GREEN[1])
	p.poly([Vector2(16, 9), Vector2(29, 27), Vector2(22, 27)], P.GREEN[2])
	for k in 6:
		p.bush(7 + k * 3.5, 25 - (k % 2) * 2, 1.6)
	p.hline(3, 27, 27, P.GREEN[2])
	p.door(14, 33, 4, 7)
	p.window(21, 30, 2, 2)
	# 바구니
	for b in [[4, 40, P.RED[0]], [10, 41, P.PURPLE[0]], [22, 40, P.GOLD]]:
		p.rect(b[0], b[1], 5, 3, P.THATCH[1]); p.hline(b[0], b[1] + 1, 5, P.THATCH[2])
		p.rect(b[0] + 1, b[1] - 1, 3, 1, b[2]); p.px(b[0] + 2, b[1] - 2, b[2])
	# 딸기 덤불
	p.bush(28, 36, 3.2); p.px(27, 35, P.RED[0]); p.px(29, 37, P.RED[0]); p.px(26, 37, P.RED[0])
	return p


# 훈제막 2x2: 낮은 돌집 + 연기 잔뜩 + 열린 문 안 고기
func b_smokehouse():
	var p = mk(32, 48)
	p.yard(2, 40, 28, 7)
	p.roof_side(5, 18, 22, 10, P.DSTONE)
	p.wall_stone(5, 28, 22, 14, P.STONE)
	for k in 5:
		p.circle(9 + k * 4, 15 - (k % 2) * 3, 3.0, Color(0.6, 0.6, 0.62, 0.75))
	p.circle(13, 7, 3.5, Color(0.7, 0.7, 0.72, 0.55)); p.circle(20, 5, 3.0, Color(0.75, 0.75, 0.78, 0.45))
	# 열린 문 + 매단 고기
	p.rect(11, 32, 10, 10, Color("2a1626")); p.box(10, 31, 12, 11, P.OUT)
	for i in [12, 15, 18]:
		p.vline(i + 1, 32, 2, P.OUT); p.rect(i, 34, 3, 5, P.RED[2]); p.px(i, 34, P.RED[1])
	p.glow(16, 41, 2.5, P.FIRE[1])
	# 장작
	for k in 3:
		p.rect(23, 41 + k * 2, 6, 2, P.LOG[k % 2]); 
	p.box(22, 40, 8, 7, P.OUT)
	return p


# 빵집 2x2: 둥근 벽돌 화덕 + 빵 간판 + 따뜻한 창
func b_bakery():
	var p = mk(32, 46)
	p.yard(2, 40, 28, 5, P.STONE)
	p.roof_side(3, 10, 20, 14, P.THATCH)
	p.chimney(8, 4, 7, P.STONE, true)
	p.wall_timber(3, 24, 20, 18)
	p.door(5, 34, 4, 8)
	p.window(12, 29, 4, 4)
	p.rect(11, 34, 7, 3, P.WOOD[1]); p.rect(12, 33, 2, 1, P.THATCH[0]); p.rect(15, 33, 2, 1, P.THATCH[0])
	# 둥근 화덕 (오른쪽)
	p.circle(26, 34, 5.5, P.RED[1], 6)
	p.circle(25, 32, 3.5, P.RED[0], 3)
	p.rect(21, 34, 11, 8, P.RED[1])
	for j in [36, 39]:
		p.hline(21, j, 11, P.RED[2])
	p.circle(26, 38, 2.5, P.FIRE[1], 2); p.rect(24, 38, 5, 3, P.FIRE[2]); p.px(26, 37, P.FIRE[0])
	# 빵 간판 (프레첼)
	p.hline(15, 22, 8, P.WOOD[2]); p.vline(20, 22, 2, P.OUT)
	p.circle(20, 26, 2.6, P.THATCH[1]); p.px(20, 26, Color(0, 0, 0, 0)); p.px(19, 25, P.THATCH[2]); p.px(21, 25, P.THATCH[2])
	return p


# ════════ 자원 ════════

# 채석장 2x2: 잘린 바위 층계 + 돌덩이 + 곡괭이 + 수레
func b_quarry():
	var p = mk(32, 44)
	p.poly([Vector2(2, 16), Vector2(12, 8), Vector2(24, 9), Vector2(30, 18), Vector2(30, 34), Vector2(2, 34)], P.STONE[1])
	# 층계 (밝은 윗면 + 어두운 벽)
	for s in [[3, 14, 26], [5, 21, 22], [7, 28, 18]]:
		p.rect(s[0], s[1], s[2], 2, P.STONE[0]); p.rect(s[0], s[1] + 2, s[2], 5, P.STONE[2])
		for i in range(s[0] + 2, s[0] + s[2], 5):
			p.vline(i, s[1] + 2, 5, P.DSTONE[2])
	p.yard(1, 35, 30, 8, P.DIRT)
	# 돌덩이
	for b in [[3, 37], [8, 38], [5, 34]]:
		p.rect(b[0], b[1], 4, 3, P.STONE[0]); p.hline(b[0], b[1] + 2, 4, P.STONE[2]); p.box(b[0] - 1, b[1] - 1, 6, 5, P.OUT)
	# 수레
	p.rect(19, 36, 9, 4, P.WOOD[1]); p.hline(19, 36, 9, P.WOOD[0]); p.rect(20, 34, 3, 2, P.STONE[0]); p.rect(24, 35, 3, 1, P.STONE[0])
	p.circle(21, 41, 1.6, P.OUT); p.circle(26, 41, 1.6, P.OUT)
	# 곡괭이
	p.line(14, 41, 16, 35, P.WOOD[2]); p.line(13, 35, 19, 36, P.DSTONE[0])
	return p


# 광산 2x2: 언덕 + 나무 버팀 입구 + 레일 + 광석 수레
func b_mine():
	var p = mk(32, 46)
	p.circle(16, 26, 15, P.DSTONE[1], 16)
	p.circle(12, 22, 9, P.DSTONE[0], 8)
	p.rect(1, 26, 30, 16, P.DSTONE[1])
	p.circle(9, 14, 2, P.GREEN[1]); p.circle(24, 17, 2.4, P.GREEN[1])
	# 입구
	p.rect(10, 24, 12, 14, Color("140f10"))
	p.vline(9, 24, 14, P.WOOD[1]); p.vline(22, 24, 14, P.WOOD[1]); p.hline(8, 23, 16, P.WOOD[0]); p.hline(8, 24, 16, P.WOOD[2])
	p.lantern(7, 25, P.LIT2)
	# 레일
	p.yard(1, 38, 30, 7, P.DIRT)
	p.vline(13, 34, 11, P.DSTONE[2]); p.vline(18, 34, 11, P.DSTONE[2])
	for j in range(35, 45, 2):
		p.hline(12, j, 8, P.WOOD[2])
	# 광석 수레
	p.rect(22, 37, 8, 4, P.DSTONE[2]); p.rect(23, 35, 6, 2, Color("c27a4a")); p.px(25, 34, Color("e3a070")); p.px(27, 35, P.WATER[0])
	p.circle(24, 42, 1.4, P.OUT); p.circle(28, 42, 1.4, P.OUT)
	return p


# 창고 2x2: 큰 헛간 문 + 도르래 들보 + 자루 · 상자
func b_storehouse():
	var p = mk(32, 48)
	p.yard(1, 42, 30, 5, P.DIRT)
	p.roof_gable(3, 6, 26, 18, P.WOOD)
	p.rect(14, 12, 4, 4, Color("2a1626"))
	p.hline(13, 11, 6, P.WOOD[2]); p.hline(16, 6, 8, P.WOOD[2]); p.vline(22, 7, 6, P.OUT); p.rect(21, 13, 3, 3, P.PLASTER[1])
	p.wall_planks(3, 24, 26, 19, P.WOOD)
	p.rect(9, 28, 14, 15, P.WOOD[2]); p.box(9, 28, 14, 15, P.WOOD[0])
	p.line(9, 28, 15, 42, P.WOOD[0]); p.line(22, 28, 16, 42, P.WOOD[0]); p.vline(16, 28, 15, P.OUT)
	# 자루 · 상자
	p.rect(1, 39, 4, 5, P.PLASTER[1]); p.rect(4, 40, 4, 4, P.PLASTER[0]); p.box(0, 38, 9, 7, P.OUT)
	p.crate(24, 40, 5); p.crate(26, 35, 4)
	return p


# 제재소 2x2: 물레방아 + 둥근 톱날 + 판자 더미
func b_sawmill():
	var p = mk(32, 48)
	p.rect(1, 36, 9, 11, P.WATER[1]); p.hline(2, 39, 3, P.WATER[0]); p.hline(4, 43, 4, P.WATER[0])
	p.roof_side(9, 12, 21, 12, P.WOOD)
	p.wall_planks(9, 24, 21, 16, P.LOG)
	# 물레방아
	p.circle(7, 32, 7, P.WOOD[2]); p.circle(7, 32, 5.5, P.WOOD[1]); p.circle(7, 32, 4, Color(0, 0, 0, 0))
	p.circle(7, 32, 4, P.WATER[2])
	for d in [Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1), Vector2i(1, -1)]:
		p.line(7 - d.x * 6, 32 - d.y * 6, 7 + d.x * 6, 32 + d.y * 6, P.WOOD[2])
	p.circle(7, 32, 1.4, P.DSTONE[2])
	# 톱날
	p.rect(14, 29, 12, 11, Color("2f241d"))
	p.circle(20, 34, 4, P.STONE[0]); p.circle(20, 34, 1.3, P.DSTONE[2])
	for d in [[0, -5], [4, -3], [5, 1], [3, 4], [-1, 5], [-4, 3], [-5, -1], [-3, -4]]:
		p.px(20 + d[0], 34 + d[1], P.STONE[1])
	p.rect(13, 38, 14, 2, P.WOOD[0])
	# 판자 더미
	p.yard(10, 41, 21, 6)
	for j in range(41, 47, 2):
		p.hline(18, j, 12, P.WOOD[0]); p.hline(18, j + 1, 12, P.WOOD[2])
	return p


# ════════ 마을 · 관청 ════════

# 징세소 2x2: 돌 관청 + 기둥 둘 + 금화 간판 + 돈 상자
func b_tax_office():
	var p = mk(32, 48)
	p.yard(2, 41, 28, 6, P.STONE)
	p.roof_side(3, 10, 26, 12, P.RED)
	p.rect(10, 13, 12, 5, P.PLASTER[0]); p.box(10, 13, 12, 5, P.OUT)
	p.circle(16, 15.5, 1.8, P.GOLD)
	p.wall_stone(3, 22, 26, 19, P.PLASTER)
	p.rect(4, 22, 3, 19, P.WHITE); p.rect(25, 22, 3, 19, P.WHITE)  # 기둥
	p.vline(6, 22, 19, P.PLASTER[2]); p.vline(27, 22, 19, P.PLASTER[2])
	p.door(13, 33, 6, 8, P.RED)
	p.window(9, 27, 3, 4); p.window(20, 27, 3, 4)
	# 돈 상자
	p.rect(22, 41, 7, 4, P.WOOD[1]); p.hline(22, 41, 7, P.GOLD); p.px(25, 42, P.GOLD); p.box(21, 40, 9, 6, P.OUT)
	p.px(23, 39, P.GOLD); p.px(26, 39, P.GOLD); p.px(24, 38, P.GOLD)
	return p


# 교수대 1x1: 나무 단 + 들보 + 올가미
func b_gallows():
	var p = mk(16, 30)
	p.rect(1, 21, 14, 4, P.WOOD[0]); p.hline(1, 24, 14, P.WOOD[2])
	p.rect(1, 25, 14, 4, P.WOOD[1]); p.vline(2, 25, 4, P.WOOD[2]); p.vline(13, 25, 4, P.WOOD[2])
	p.vline(3, 2, 19, P.WOOD[2]); p.vline(4, 2, 19, P.WOOD[1])
	p.hline(3, 2, 11, P.WOOD[2]); p.hline(3, 3, 11, P.WOOD[1]); p.line(5, 7, 9, 3, P.WOOD[2])
	p.vline(12, 4, 7, P.THATCH[1]); p.circle(12, 13, 1.8, P.THATCH[1]); p.px(12, 13, Color(0, 0, 0, 0))
	p.rect(6, 19, 4, 2, P.WOOD[2])  # 발판
	p.px(11, 20, P.RED[2]); p.px(13, 22, P.RED[2])
	return p


# 병원 3x3: 하얀 2층 + 핏방울 표시 + 붉은 등 + 바깥 침상
func b_hospital():
	var p = mk(48, 64)
	p.yard(2, 52, 44, 11, P.STONE)
	p.roof_side(3, 10, 42, 16, P.SLATE)
	p.chimney(10, 4, 7, P.STONE, false)
	p.wall_stone(3, 26, 42, 27, P.PLASTER)
	p.wall_timber(3, 26, 42, 12, P.PLASTER, P.WOOD, false)
	for i in [6, 13, 31, 38]:
		p.window(i, 30, 3, 3); p.window(i, 42, 3, 4)
	# 핏방울 표시 (하양 바탕)
	p.rect(20, 15, 8, 8, P.WHITE); p.box(19, 14, 10, 10, P.OUT)
	p.circle(24, 19.5, 2.2, P.RED[1]); p.px(24, 16, P.RED[1]); p.px(24, 17, P.RED[1])
	p.door(21, 44, 6, 9, P.WOOD)
	p.lantern(19, 40, Color("e85a4a")); p.lantern(29, 40, Color("e85a4a"))
	# 바깥 침상
	for b in [[5, 55], [35, 55]]:
		p.rect(b[0], b[1], 9, 4, P.WHITE); p.rect(b[0], b[1], 3, 2, P.PLASTER[1]); p.hline(b[0], b[1] + 4, 9, P.WOOD[2])
		p.box(b[0] - 1, b[1] - 1, 11, 7, P.OUT); p.px(b[0] + 6, b[1] + 1, P.RED[0])
	return p


# 교리당 3x3: 종탑 + 장미창 + 긴 본당
func b_school():
	var p = mk(48, 70)
	p.yard(2, 60, 44, 9, P.STONE)
	# 본당
	p.roof_side(3, 28, 30, 14, P.SLATE)
	p.wall_stone(3, 42, 30, 19, P.STONE)
	for i in [6, 13, 20, 27]:
		p.rect(i, 46, 3, 7, P.OUT); p.rect(i, 47, 3, 6, P.LIT2); p.px(i + 1, 46, P.LIT); p.px(i, 49, P.GOLD)
	# 종탑
	p.wall_stone(33, 22, 12, 39, P.STONE)
	p.roof_cone(39, 4, 14, 18, P.SLATE)
	p.vline(39, 0, 4, P.GOLD); p.hline(38, 1, 3, P.GOLD)
	p.rect(36, 24, 6, 6, Color("1d1a22")); p.circle(39, 27, 2, P.GOLD); p.px(39, 29, P.THATCH[2])
	p.circle(39, 37, 3.3, P.OUT); p.circle(39, 37, 2.6, P.RED[0]); p.px(39, 37, P.GOLD); p.px(38, 36, Color("8fb8e6")); p.px(40, 38, Color("8fb8e6"))
	p.door(36, 51, 6, 10, P.WOOD)
	p.circle(39, 51, 3, P.WOOD[2], 1.5)
	# 책 더미
	p.rect(5, 63, 5, 2, P.RED[1]); p.rect(6, 61, 4, 2, P.TEAL[1]); p.rect(5, 59, 5, 2, P.GOLD); p.box(4, 58, 7, 8, P.OUT)
	return p


# 광장 3x3: 돌 바닥 + 오월 기둥 + 리본 + 깃줄
func b_plaza():
	var p = mk(48, 64)
	p.rect(2, 18, 44, 44, P.STONE[0])
	for j in range(18, 62, 4):
		p.hline(2, j, 44, P.STONE[1])
		for i in range(2 + ((j / 4) % 2) * 3, 46, 6):
			p.vline(i, j, 4, P.STONE[1])
	p.circle(24, 42, 10, P.STONE[2], 7); p.circle(24, 42, 9, P.PLASTER[1], 6)
	# 기둥 + 리본
	p.vline(23, 4, 38, P.WOOD[1]); p.vline(24, 4, 38, P.WOOD[0])
	p.circle(23.5, 4, 2, P.GOLD)
	var cols: Array = [P.RED[0], P.GOLD, P.TEAL[0], P.PURPLE[0], P.WHITE]
	for k in 5:
		p.line(24, 6, 14 + k * 5, 44, cols[k])
	# 깃줄 (가장자리 깃발)
	p.line(3, 20, 23, 12, P.OUT); p.line(25, 12, 45, 20, P.OUT)
	for k in 5:
		p.px(5 + k * 4, 20 - k * 2 + 1, cols[k]); p.px(5 + k * 4, 20 - k * 2 + 2, cols[k])
		p.px(43 - k * 4, 20 - k * 2 + 1, cols[(k + 2) % 5]); p.px(43 - k * 4, 20 - k * 2 + 2, cols[(k + 2) % 5])
	p.vline(2, 18, 6, P.WOOD[2]); p.vline(45, 18, 6, P.WOOD[2])
	# 벤치 · 화분
	p.rect(4, 56, 9, 2, P.WOOD[0]); p.hline(4, 58, 9, P.WOOD[2])
	p.rect(35, 56, 9, 2, P.WOOD[0]); p.hline(35, 58, 9, P.WOOD[2])
	p.bush(5, 24, 2.5); p.bush(43, 24, 2.5)
	return p


# 군사시설 3x3: 통나무 울짱 + 막사 + 깃발 + 창걸이
func b_military():
	var p = mk(48, 64)
	p.yard(2, 22, 44, 40, P.DIRT)
	# 막사
	p.roof_side(10, 10, 28, 12, P.RED)
	p.wall_planks(10, 22, 28, 14, P.LOG)
	p.door(22, 28, 5, 8); p.window(14, 26, 3, 3); p.window(32, 26, 3, 3)
	p.banner(5, 6, 18, P.RED); p.banner(41, 6, 18, P.RED)
	# 울짱 (앞, 뾰족 통나무)
	for i in range(2, 46, 3):
		if i >= 19 and i <= 28:
			continue
		p.rect(i, 50, 3, 12, P.LOG[0] if (i / 3) % 2 == 0 else P.LOG[1])
		p.px(i + 1, 49, P.LOG[0])
	p.hline(2, 54, 44, P.LOG[2])
	# 창걸이 + 과녁
	p.hline(4, 40, 12, P.WOOD[2]); p.hline(4, 46, 12, P.WOOD[2])
	for i in range(5, 16, 3):
		p.vline(i, 37, 10, P.WOOD[1]); p.px(i, 36, P.STONE[0]); p.px(i, 35, P.WHITE)
	p.circle(38, 42, 4, P.WHITE); p.circle(38, 42, 2.8, P.RED[1]); p.circle(38, 42, 1.4, P.WHITE); p.vline(38, 46, 3, P.WOOD[2])
	return p


# 마구간 3x2: 긴 마구간 + 반문 위 말 머리 + 건초 + 수레
func b_stable():
	var p = mk(48, 46)
	p.yard(1, 36, 46, 9)
	p.roof_side(3, 6, 36, 12, P.RED)
	p.wall_planks(3, 18, 36, 18, P.WOOD)
	for s in [6, 17, 28]:
		p.rect(s, 22, 8, 7, Color("2a1626"))
		p.rect(s, 29, 8, 7, P.WOOD[2]); p.line(s, 29, s + 7, 35, P.WOOD[0]); p.box(s - 1, 21, 10, 15, P.OUT)
	# 말 머리 (가운데 · 오른쪽)
	for h in [[19, Color("7a4a2a")], [30, Color("e8e0d0")]]:
		p.rect(h[0], 24, 4, 5, h[1]); p.rect(h[0] + 1, 28, 4, 3, h[1]); p.px(h[0], 23, h[1]); p.px(h[0] + 2, 25, P.OUT)
		p.vline(h[0] - 1, 24, 4, P.OUT)
	# 건초
	p.rect(40, 28, 7, 8, P.THATCH[0]); p.hline(40, 31, 7, P.THATCH[1]); p.hline(40, 34, 7, P.THATCH[1]); p.box(39, 27, 9, 10, P.OUT)
	# 수레
	p.rect(5, 38, 12, 3, P.WOOD[1]); p.circle(8, 42.5, 2.2, P.OUT); p.circle(8, 42.5, 1.0, P.WOOD[0]); p.line(17, 39, 22, 41, P.WOOD[2])
	return p


# 의뢰 게시판 1x1: 작은 지붕 + 종이 쪽지
func b_quest_board():
	var p = mk(16, 28)
	p.vline(2, 8, 18, P.WOOD[2]); p.vline(13, 8, 18, P.WOOD[2])
	p.rect(2, 9, 12, 11, P.WOOD[1]); p.box(2, 9, 12, 11, P.WOOD[2])
	p.roof_side(2, 4, 12, 5, P.RED, false)
	for n in [[4, 11, P.WHITE], [8, 10, P.PLASTER[0]], [5, 15, P.PLASTER[0]], [9, 15, P.GOLD]]:
		p.rect(n[0], n[1], 3, 4, n[2]); p.px(n[0] + 1, n[1], P.RED[1]); p.px(n[0] + 1, n[1] + 2, P.DSTONE[1])
	p.yard(1, 25, 14, 2)
	return p


# 화단 1x1: 둘레 돌 + 꽃
func b_flowerbed():
	var p = mk(16, 20)
	p.rect(1, 9, 14, 9, P.DIRT[1])
	p.box(1, 9, 14, 9, P.STONE[0]); p.hline(1, 17, 14, P.STONE[2])
	for f in [[3, 11, P.RED[0]], [7, 10, P.GOLD], [11, 11, P.PURPLE[0]], [5, 14, P.WHITE], [9, 13, P.RED[0]], [12, 14, P.GOLD]]:
		p.vline(f[0], f[1] + 1, 3, P.GREEN[1])
		p.px(f[0], f[1], f[2]); p.px(f[0] - 1, f[1], f[2]); p.px(f[0] + 1, f[1], f[2]); p.px(f[0], f[1] - 1, f[2])
		p.px(f[0], f[1], P.GOLD if f[2] != P.GOLD else P.RED[0])
	return p


# 치료소 2x2: 약초 말리는 오두막 + 약초밭 + 절구 간판 (뒤에 붉은 병)
func b_herb_hut():
	var p = mk(32, 46)
	p.yard(1, 38, 30, 7, P.GREEN)
	p.roof_side(4, 12, 20, 12, P.GREEN)
	p.wall_timber(4, 24, 20, 15)
	p.door(12, 32, 4, 7); p.window(7, 28, 3, 3); p.window(19, 28, 3, 3)
	# 처마 밑 약초 묶음
	for i in [6, 10, 18, 22]:
		p.vline(i, 24, 3, P.GREEN[1]); p.px(i, 27, P.GREEN[0])
	# 절구 간판
	p.sign_board(25, 20, 6, 6, P.PLASTER[0]); p.rect(26, 23, 4, 2, P.STONE[1]); p.line(27, 21, 29, 23, P.WOOD[2])
	# 약초밭
	for i in range(3, 30, 3):
		p.px(i, 41, P.GREEN[0]); p.px(i, 42, P.GREEN[1]); p.px(i + 1, 43, P.GREEN[2])
	p.px(9, 40, P.PURPLE[0]); p.px(21, 40, P.PURPLE[0])
	# 붉은 병 (몰래)
	p.rect(26, 36, 3, 4, P.RED[1]); p.px(27, 35, P.PLASTER[1]); p.px(26, 37, P.RED[0])
	return p


# 목욕탕 2x2: 파란 기와 + 김 + 나무 욕조
func b_bathhouse():
	var p = mk(32, 48)
	p.yard(1, 40, 30, 7, P.STONE)
	p.roof_side(3, 16, 26, 12, P.TEAL)
	p.steam(10, 12); p.steam(21, 10)
	p.wall_timber(3, 28, 26, 13)
	p.door(5, 34, 4, 7, P.TEAL)
	p.window(13, 32, 3, 3); p.window(20, 32, 3, 3)
	# 물결 표시
	p.rect(10, 18, 12, 5, P.WHITE); p.box(9, 17, 14, 7, P.OUT)
	p.line(11, 21, 13, 19, P.WATER[1]); p.line(13, 19, 15, 21, P.WATER[1]); p.line(15, 21, 17, 19, P.WATER[1]); p.line(17, 19, 19, 21, P.WATER[1])
	# 바깥 욕조
	p.circle(24, 43, 5.5, P.WOOD[1], 3.5); p.circle(24, 42.5, 4.3, P.WATER[0], 2.2); p.hline(20, 45, 9, P.WOOD[2])
	p.steam(24, 37)
	return p


# 선술집 2x2: 2층 반목조 + 맥주잔 간판 + 술통 + 벤치
func b_tavern():
	var p = mk(32, 54)
	p.yard(1, 46, 30, 7)
	p.roof_side(3, 6, 26, 12, P.RED)
	p.chimney(22, 1, 6, P.STONE, true)
	p.wall_timber(3, 18, 26, 13, P.PLASTER, P.WOOD, false)
	p.window(6, 22, 3, 3); p.window(14, 22, 3, 3); p.window(22, 22, 3, 3)
	p.wall_planks(3, 31, 26, 16, P.WOOD)
	p.door(13, 39, 5, 8)
	p.window(6, 36, 4, 4); p.window(22, 36, 4, 4)
	# 맥주잔 간판
	p.hline(27, 29, 5, P.WOOD[2]); p.vline(30, 29, 2, P.OUT)
	p.sign_board(28, 31, 4, 5, P.PLASTER[0]); p.rect(28, 32, 3, 3, P.GOLD); p.hline(28, 31, 3, P.WHITE); p.px(31, 33, P.GOLD)
	# 술통 · 벤치
	p.barrel(2, 47); p.barrel(7, 48)
	p.rect(19, 49, 10, 2, P.WOOD[0]); p.hline(19, 51, 10, P.WOOD[2])
	return p


# 가로등 1x1
func b_streetlamp():
	var p = mk(16, 30)
	p.rect(6, 26, 4, 2, P.DSTONE[1])
	p.vline(7, 8, 18, P.DSTONE[2]); p.vline(8, 8, 18, P.DSTONE[1])
	p.hline(7, 8, 5, P.DSTONE[2]); p.vline(11, 8, 2, P.DSTONE[2])
	p.glow(11, 13, 5, P.LIT)
	p.rect(9, 10, 5, 6, P.DSTONE[2]); p.rect(10, 11, 3, 4, P.LIT); p.px(10, 11, P.WHITE); p.hline(9, 9, 5, P.DSTONE[2])
	return p


# 조각상 1x1: 받침 + 칼 든 기사
func b_statue():
	var p = mk(16, 32)
	p.rect(3, 23, 10, 7, P.STONE[1]); p.rect(2, 22, 12, 2, P.STONE[0]); p.hline(3, 29, 10, P.STONE[2])
	p.rect(6, 12, 4, 10, P.STONE[0]); p.vline(9, 12, 10, P.STONE[1])
	p.circle(8, 10, 2, P.STONE[0]); p.rect(5, 13, 1, 6, P.STONE[0])
	p.vline(11, 4, 12, P.STONE[0]); p.hline(10, 13, 3, P.STONE[1])
	p.px(7, 19, P.GREEN[1]); p.px(4, 27, P.GREEN[1])
	return p


# 분수대 2x2: 둥근 물받이 2단 + 솟는 물
func b_fountain():
	var p = mk(32, 40)
	p.circle(16, 31, 14, P.STONE[1], 8)
	p.circle(16, 30, 14, P.STONE[0], 7.5)
	p.circle(16, 30, 11.5, P.WATER[1], 5.5)
	p.circle(12, 29, 4, P.WATER[0], 1.5)
	p.rect(14, 18, 4, 12, P.STONE[0]); p.vline(17, 18, 12, P.STONE[1])
	p.circle(16, 18, 6, P.STONE[0], 2.5); p.circle(16, 17.5, 4.5, P.WATER[1], 1.5)
	p.vline(16, 6, 11, P.WATER[0]); p.px(15, 6, P.WHITE)
	for k in 5:
		p.px(10 + k * 3, 10 + abs(k - 2) * 2, P.WATER[0])
	p.line(16, 7, 11, 14, Color(0.8, 0.95, 1, 0.8)); p.line(16, 7, 21, 14, Color(0.8, 0.95, 1, 0.8))
	return p


# 영주의 동상 3x3: 계단 받침 + 양산 든 소녀 + 꽃
func b_lord_statue():
	var p = mk(48, 66)
	p.yard(2, 50, 44, 15, P.GREEN)
	p.rect(8, 50, 32, 8, P.STONE[1]); p.hline(8, 50, 32, P.STONE[0]); p.hline(8, 54, 32, P.STONE[0])
	p.rect(13, 34, 22, 16, P.STONE[0]); p.vline(33, 34, 16, P.STONE[1]); p.hline(13, 34, 22, P.WHITE)
	p.rect(19, 39, 10, 5, P.GOLD); p.box(18, 38, 12, 7, P.OUT); p.hline(20, 41, 8, P.THATCH[2])
	# 소녀 (드레스 + 양산), 검은 대리석
	var m: Array = P.DSTONE
	p.poly([Vector2(18, 33), Vector2(22, 16), Vector2(26, 16), Vector2(30, 33)], m[1])
	p.poly([Vector2(24, 16), Vector2(26, 16), Vector2(30, 33), Vector2(25, 33)], m[2])
	p.circle(24, 12, 3.3, m[0]); p.rect(21, 10, 2, 7, m[1]); p.rect(26, 10, 2, 7, m[1])
	p.line(28, 19, 33, 6, m[2])
	p.poly([Vector2(26, 7), Vector2(33, 2), Vector2(41, 7)], m[0]); p.hline(26, 7, 16, m[2])
	p.px(23, 12, P.RED[0]); p.px(25, 12, P.RED[0])  # 붉은 눈
	p.flowers(4, 58, 10, [P.RED[0], P.WHITE]); p.flowers(34, 58, 10, [P.RED[0], P.PURPLE[0]])
	p.bush(5, 52, 2.6); p.bush(43, 52, 2.6)
	return p


# ════════ 가공 · 공방 ════════

# 벽돌 가마 2x2: 둥근 돔 가마 + 빛나는 아궁이 + 벽돌 더미
func b_brick_kiln():
	var p = mk(32, 44)
	p.yard(1, 36, 30, 7)
	p.circle(15, 28, 12, P.RED[1], 13)
	p.circle(12, 24, 7, P.RED[0], 7)
	p.rect(3, 28, 24, 10, P.RED[1])
	for j in range(20, 38, 4):
		p.hline(4, j, 22, P.RED[2])
	p.chimney(13, 10, 6, P.RED, true)
	p.circle(15, 33, 4, P.OUT, 4); p.circle(15, 34, 3, P.FIRE[2], 3); p.circle(15, 35, 2, P.FIRE[1], 2); p.px(15, 35, P.FIRE[0])
	p.rect(11, 35, 9, 3, P.OUT)
	# 벽돌 더미
	for j in 3:
		for i in 2:
			p.rect(23 + i * 4 - j, 38 - j * 2, 4, 2, P.RED[0] if (i + j) % 2 == 0 else P.RED[1])
	p.box(19, 33, 13, 8, P.OUT)
	return p


# 건축소 2x2: 짓다 만 뼈대 + 비계 + 망치 간판 + 자재
func b_carpenter():
	var p = mk(32, 48)
	p.yard(1, 38, 30, 9)
	# 작업장 (왼쪽)
	p.roof_side(2, 18, 15, 10, P.WOOD)
	p.wall_planks(2, 28, 15, 12, P.WOOD)
	p.rect(5, 31, 8, 9, Color("2a1626")); p.hline(5, 36, 8, P.WOOD[0])
	p.sign_board(4, 21, 6, 5, P.PLASTER[0]); p.line(5, 24, 8, 21, P.WOOD[2]); p.rect(7, 21, 3, 2, P.DSTONE[1])
	# 짓다 만 뼈대 (오른쪽)
	for i in [18, 23, 29]:
		p.vline(i, 12, 28, P.WOOD[1])
	p.hline(18, 12, 12, P.WOOD[2]); p.hline(18, 22, 12, P.WOOD[2]); p.hline(18, 31, 12, P.WOOD[2])
	p.line(18, 12, 23, 6, P.WOOD[2]); p.line(23, 6, 29, 12, P.WOOD[2])
	p.line(18, 22, 23, 31, P.WOOD[0]); p.line(29, 22, 23, 31, P.WOOD[0])
	p.rect(19, 25, 3, 1, P.WOOD[0])
	# 자재
	for j in range(41, 46, 2):
		p.hline(3, j, 12, P.WOOD[0]); p.hline(3, j + 1, 12, P.WOOD[2])
	p.rect(19, 41, 5, 3, P.RED[1]); p.rect(24, 41, 5, 3, P.RED[0]); p.rect(21, 39, 5, 2, P.RED[1]); p.box(18, 38, 12, 7, P.OUT)
	return p


# 제련소 2x2: 높은 돌 굴뚝 화로 + 쇳물 홈 + 주괴
func b_smelter():
	var p = mk(32, 54)
	p.yard(1, 44, 30, 9, P.DSTONE)
	p.roof_side(2, 28, 16, 8, P.DSTONE)
	p.wall_stone(2, 36, 16, 10, P.STONE)
	p.door(7, 39, 5, 7)
	# 높은 화로 탑
	p.poly([Vector2(18, 10), Vector2(27, 10), Vector2(30, 46), Vector2(16, 46)], P.STONE[1])
	p.poly([Vector2(24, 10), Vector2(27, 10), Vector2(30, 46), Vector2(25, 46)], P.STONE[2])
	for j in range(14, 46, 5):
		p.hline(17, j, 13, P.DSTONE[2])
	p.circle(22, 6, 2.6, Color(0.4, 0.38, 0.42, 0.8)); p.circle(25, 2, 2.4, Color(0.5, 0.48, 0.5, 0.6))
	p.rect(20, 34, 6, 6, P.FIRE[2]); p.rect(21, 35, 4, 4, P.FIRE[1]); p.rect(22, 36, 2, 2, P.FIRE[0])
	# 쇳물 홈 + 주괴
	p.line(22, 41, 16, 48, P.FIRE[1]); p.line(23, 41, 17, 48, P.FIRE[2])
	for k in 3:
		p.rect(4 + k * 4, 48, 3, 2, P.STONE[0]); p.px(4 + k * 4, 48, P.WHITE)
	p.rect(23, 48, 3, 2, P.STONE[0]); p.rect(26, 49, 3, 2, P.STONE[0])
	return p


# 마석 연마소 2x2: 돌집 + 큰 숫돌 바퀴 + 파란 수정
func b_mana_grinder():
	var p = mk(32, 46)
	p.yard(1, 38, 30, 7, P.DSTONE)
	p.roof_side(3, 14, 16, 10, P.PURPLE)
	p.wall_stone(3, 24, 16, 16, P.DSTONE)
	p.door(8, 32, 4, 8)
	p.window(14, 28, 2, 3)
	# 숫돌 바퀴
	p.circle(24, 30, 7, P.STONE[1], 7); p.circle(24, 30, 5.5, P.STONE[0]); p.circle(24, 30, 1.5, P.WOOD[2])
	p.line(24, 30, 30, 22, P.WOOD[2])
	p.rect(18, 37, 13, 3, P.WOOD[1])
	for k in 4:
		p.px(19 + k * 3, 24 + k, Color(0.6, 0.85, 1.0, 0.9))
	# 수정 더미
	for c in [[4, 42, 4], [8, 41, 5], [12, 43, 3]]:
		p.poly([Vector2(c[0], c[1]), Vector2(c[0] + 1.5, c[1] - c[2]), Vector2(c[0] + 3, c[1])], Color("6ec6ff"))
		p.px(c[0] + 1, c[1] - 1, P.WHITE)
	p.glow(9, 40, 3, Color("6ec6ff"))
	return p


# 연금 공방 2x2: 탑 모양 + 초록 연기 + 바깥 솥 + 플라스크
func b_alchemy_lab():
	var p = mk(32, 52)
	p.yard(1, 44, 30, 7, P.DSTONE)
	p.wall_stone(4, 20, 16, 25, P.STONE)
	p.roof_cone(12, 6, 20, 14, P.PURPLE)
	p.px(12, 5, P.GOLD)
	p.window(7, 24, 3, 4); p.rect(7, 24, 3, 4, Color("7cf0a0"))
	p.door(10, 37, 5, 8, P.PURPLE)
	p.chimney(17, 10, 6, P.STONE, false)
	p.circle(19, 7, 2.4, Color(0.5, 0.95, 0.6, 0.7)); p.circle(21, 3, 2.6, Color(0.5, 0.95, 0.6, 0.5))
	# 솥
	p.circle(25, 42, 4.5, P.DSTONE[2], 3.5); p.circle(25, 40, 3.6, Color("7cf0a0"), 1.3); p.px(24, 39, P.WHITE)
	p.circle(23, 36, 1.4, Color(0.5, 0.95, 0.6, 0.7)); p.circle(27, 34, 1.6, Color(0.5, 0.95, 0.6, 0.5))
	p.rect(22, 45, 7, 1, P.FIRE[1]); p.px(24, 44, P.FIRE[0])
	# 플라스크 선반
	p.hline(1, 33, 4, P.WOOD[2]); p.rect(1, 31, 2, 2, P.RED[0]); p.rect(3, 30, 1, 3, P.TEAL[0])
	p.rect(2, 46, 2, 3, P.PURPLE[0]); p.rect(5, 47, 2, 2, Color("7cf0a0"))
	return p


# 드워프식 용광로 2x2: 쇠띠 두른 큰 화로 + 톱니 + 쇳물
func b_blast_furnace():
	var p = mk(32, 56)
	p.yard(1, 46, 30, 9, P.DSTONE)
	p.poly([Vector2(8, 12), Vector2(24, 12), Vector2(28, 48), Vector2(4, 48)], P.DSTONE[0])
	p.poly([Vector2(18, 12), Vector2(24, 12), Vector2(28, 48), Vector2(20, 48)], P.DSTONE[1])
	for j in [16, 26, 36]:
		p.hline(5, j, 23, Color("b8742e")); p.hline(5, j + 1, 23, Color("7a4a1e"))
		for i in range(7, 27, 5):
			p.px(i, j, P.GOLD)
	p.rect(6, 8, 20, 4, P.DSTONE[2]); p.hline(6, 8, 20, Color("b8742e"))
	p.circle(13, 4, 3, Color(0.35, 0.32, 0.36, 0.8)); p.circle(18, 1, 2.8, Color(0.45, 0.42, 0.45, 0.6))
	p.glow(16, 9, 4, P.FIRE[1])
	# 아궁이
	p.rect(11, 38, 10, 9, P.OUT); p.rect(12, 40, 8, 7, P.FIRE[2]); p.rect(13, 41, 6, 4, P.FIRE[1]); p.rect(15, 42, 2, 2, P.FIRE[0])
	# 톱니
	p.circle(27, 30, 4, Color("b8742e")); p.circle(27, 30, 1.5, P.DSTONE[2])
	for d in [[0, -5], [5, 0], [0, 5], [-5, 0]]:
		p.rect(26 + d[0], 29 + d[1], 2, 2, Color("b8742e"))
	# 쇳물 통
	p.rect(4, 49, 7, 4, P.DSTONE[2]); p.hline(5, 49, 5, P.FIRE[1])
	return p


# 장인의 공방 2x2: 열린 작업대 + 도구 벽 + 톱니 간판
func b_artisan_workshop():
	var p = mk(32, 46)
	p.yard(1, 38, 30, 7)
	p.roof_side(3, 12, 26, 12, P.TEAL)
	p.wall_timber(3, 24, 26, 15)
	# 열린 앞 (작업대 · 도구)
	p.rect(6, 27, 20, 11, Color("2a1626"))
	p.line(8, 28, 8, 32, P.STONE[0]); p.rect(7, 28, 3, 1, P.DSTONE[1])
	p.line(12, 28, 12, 33, P.WOOD[0]); p.rect(11, 28, 3, 2, P.STONE[0])
	p.line(16, 28, 19, 32, P.STONE[0])
	p.vline(22, 28, 5, P.WOOD[0]); p.px(23, 28, P.STONE[0])
	p.rect(5, 34, 22, 3, P.WOOD[0]); p.hline(5, 37, 22, P.WOOD[2])
	p.rect(9, 32, 3, 2, P.TEAL[0]); p.rect(18, 32, 4, 2, P.RED[0])
	# 톱니 간판
	p.circle(16, 18, 3.5, P.GOLD); p.circle(16, 18, 1.4, P.THATCH[2])
	for d in [[0, -4], [4, 0], [0, 4], [-4, 0]]:
		p.px(16 + d[0], 18 + d[1], P.GOLD)
	p.crate(25, 40, 4); p.barrel(2, 39)
	return p


# 마력 발전소 3x3: 보라 수정 탑 + 빛나는 구슬 + 룬 받침 + 관
func b_mana_plant():
	var p = mk(48, 70)
	p.yard(2, 56, 44, 13, P.DSTONE)
	p.rect(8, 48, 32, 10, P.DSTONE[1]); p.hline(8, 48, 32, P.DSTONE[0]); p.box(8, 48, 32, 10, P.OUT)
	for i in range(11, 38, 6):
		p.px(i, 52, Color("c69bff")); p.px(i + 1, 53, Color("c69bff"))
	# 탑
	p.poly([Vector2(17, 48), Vector2(20, 18), Vector2(28, 18), Vector2(31, 48)], P.DSTONE[0])
	p.poly([Vector2(25, 18), Vector2(28, 18), Vector2(31, 48), Vector2(26, 48)], P.DSTONE[1])
	for j in [26, 36]:
		p.hline(18, j, 13, P.PURPLE[1])
	p.vline(24, 22, 24, Color("c69bff"))
	# 구슬
	p.glow(24, 12, 9, Color("b07cff"))
	p.circle(24, 12, 5, P.PURPLE[0]); p.circle(23, 11, 3, Color("d9b8ff")); p.px(22, 10, P.WHITE)
	p.line(19, 18, 21, 15, P.DSTONE[2]); p.line(29, 18, 27, 15, P.DSTONE[2])
	# 옆 수정 · 관
	for c in [[6, 47, 10], [38, 47, 9]]:
		p.poly([Vector2(c[0], c[1]), Vector2(c[0] + 2, c[1] - c[2]), Vector2(c[0] + 4, c[1])], P.PURPLE[0])
		p.px(c[0] + 2, c[1] - c[2] + 2, P.WHITE)
	p.hline(3, 61, 42, P.DSTONE[2]); p.hline(3, 62, 42, Color("b8742e"))
	return p


# ════════ 방어 ════════

# 나무 울타리 1x1: 뾰족 말뚝
func b_fence():
	var p = mk(16, 24)
	for i in [1, 6, 11]:
		p.rect(i, 8, 4, 14, P.LOG[0]); p.vline(i + 3, 8, 14, P.LOG[1])
		p.px(i + 1, 7, P.LOG[0]); p.px(i + 2, 7, P.LOG[0]); p.px(i + 1, 6, P.LOG[0])
	p.hline(1, 12, 14, P.WOOD[2]); p.hline(1, 18, 14, P.WOOD[2])
	p.yard(1, 21, 14, 2)
	return p


# 망루 2x2: 높은 나무 기둥 + 발판 + 지붕
func b_watchtower():
	var p = mk(32, 64)
	p.yard(3, 56, 26, 7)
	for i in [7, 24]:
		p.vline(i, 22, 38, P.WOOD[2]); p.vline(i + 1, 22, 38, P.WOOD[1])
	p.line(8, 30, 24, 46, P.WOOD[2]); p.line(24, 30, 8, 46, P.WOOD[2]); p.line(8, 46, 24, 58, P.WOOD[2]); p.line(24, 46, 8, 58, P.WOOD[2])
	p.wall_planks(4, 18, 24, 7, P.WOOD)
	p.rect(4, 14, 24, 4, Color("2a1626"))
	p.vline(5, 10, 8, P.WOOD[2]); p.vline(26, 10, 8, P.WOOD[2])
	p.roof_gable(3, 1, 26, 10, P.RED, P.RED)
	p.lantern(16, 11, P.LIT)
	p.line(20, 56, 26, 22, P.WOOD[0])  # 사다리
	for k in 6:
		p.hline(20 + k, 52 - k * 6, 2, P.WOOD[0])
	return p


# 성문 2x2: 두 돌탑 + 아치 + 내림창살
func b_castle_gate():
	var p = mk(32, 56)
	p.yard(2, 50, 28, 5, P.STONE)
	p.wall_stone(7, 22, 18, 30, P.STONE)
	p.rect(8, 18, 16, 4, P.STONE[0])
	for i in range(8, 24, 4):
		p.rect(i, 16, 2, 2, P.STONE[0])
	p.circle(16, 36, 6, Color("1a1416"), 6); p.rect(10, 36, 12, 16, Color("1a1416"))
	for i in range(11, 22, 2):
		p.vline(i, 31, 21, P.DSTONE[1])
	for j in range(34, 52, 4):
		p.hline(10, j, 12, P.DSTONE[1])
	for t in [1, 23]:
		p.wall_stone(t, 14, 8, 38, P.STONE)
		p.rect(t, 10, 8, 4, P.STONE[0])
		for i in range(t, t + 8, 3):
			p.rect(i, 8, 2, 2, P.STONE[0])
		p.rect(t + 3, 20, 2, 4, P.OUT)
	p.banner(4, 0, 9, P.RED); p.banner(26, 0, 9, P.RED)
	return p


# 석궁 망대 2x2: 돌탑 + 위에 큰 석궁
func b_crossbow_tower():
	var p = mk(32, 60)
	p.yard(3, 54, 26, 5, P.STONE)
	p.poly([Vector2(8, 22), Vector2(24, 22), Vector2(26, 56), Vector2(6, 56)], P.STONE[0])
	p.poly([Vector2(19, 22), Vector2(24, 22), Vector2(26, 56), Vector2(20, 56)], P.STONE[1])
	for j in range(25, 56, 4):
		p.hline(7, j, 19, P.STONE[2])
	p.rect(15, 32, 2, 5, P.OUT); p.rect(15, 44, 2, 5, P.OUT)
	p.door(13, 49, 5, 7)
	p.rect(5, 18, 22, 5, P.STONE[0]); p.hline(5, 22, 22, P.STONE[2])
	for i in range(5, 27, 4):
		p.rect(i, 15, 2, 3, P.STONE[0])
	# 큰 석궁
	p.rect(14, 6, 4, 12, P.WOOD[1]); p.vline(14, 6, 12, P.WOOD[2])
	p.line(4, 11, 15, 7, P.WOOD[2]); p.line(28, 11, 17, 7, P.WOOD[2])
	p.line(4, 11, 16, 15, P.WHITE); p.line(28, 11, 16, 15, P.WHITE)
	p.vline(16, 1, 6, P.STONE[0]); p.px(16, 0, P.WHITE)
	return p


# 횃불 기둥 1x1: 돌기둥 + 불 그릇
func b_torch_pillar():
	var p = mk(16, 32)
	p.rect(4, 27, 8, 3, P.STONE[1])
	p.rect(5, 13, 6, 14, P.STONE[0]); p.vline(10, 13, 14, P.STONE[1])
	for j in [17, 22]:
		p.hline(5, j, 6, P.STONE[2])
	p.rect(3, 11, 10, 3, P.DSTONE[1]); p.hline(3, 13, 10, P.DSTONE[2])
	p.glow(8, 6, 6, P.FIRE[1])
	p.circle(8, 8, 3.5, P.FIRE[2], 3); p.circle(8, 6, 2.4, P.FIRE[1], 3.5); p.rect(7, 4, 2, 5, P.FIRE[0]); p.px(8, 2, P.FIRE[1])
	return p


# ════════ 피 · 밤 ════════

# 피의 분수 1x1: 작은 돌 분수 + 붉은 물
func b_donor_fountain():
	var p = mk(16, 26)
	p.circle(8, 20, 7, P.DSTONE[1], 4.5); p.circle(8, 19, 7, P.DSTONE[0], 4)
	p.circle(8, 19, 5, P.RED[2], 2.6); p.circle(7, 18.5, 2.4, P.RED[1], 1)
	p.rect(7, 9, 3, 10, P.DSTONE[0]); p.vline(9, 9, 10, P.DSTONE[1])
	p.circle(8, 9, 3, P.DSTONE[0], 1.5); p.circle(8, 8.5, 2, P.RED[1], 1)
	p.vline(8, 3, 5, P.RED[0]); p.px(6, 6, P.RED[0]); p.px(10, 6, P.RED[0]); p.px(5, 9, P.RED[1]); p.px(11, 9, P.RED[1])
	return p


# 박쥐 둥지 1x1: 죽은 나무 + 매단 박쥐
func b_bat_nest():
	var p = mk(16, 32)
	p.rect(6, 14, 4, 16, P.LOG[2]); p.vline(6, 14, 16, P.LOG[1])
	p.line(7, 15, 1, 7, P.LOG[2]); p.line(8, 14, 14, 5, P.LOG[2]); p.line(8, 10, 8, 3, P.LOG[2])
	p.line(3, 9, 2, 4, P.LOG[2]); p.line(12, 8, 15, 8, P.LOG[2])
	p.circle(8, 21, 1.5, Color("120d12"), 2.2)  # 구멍
	for b in [[3, 10], [12, 9], [9, 5]]:
		p.rect(b[0], b[1], 2, 3, Color("2a1e2e")); p.px(b[0] - 1, b[1] + 1, Color("2a1e2e")); p.px(b[0] + 2, b[1] + 1, Color("2a1e2e"))
		p.px(b[0], b[1] + 2, P.RED[0])
	p.rect(5, 29, 6, 1, P.LOG[2])
	return p


# 영주의 연회장 3x3: 웅장한 홀 + 보라 지붕 + 샹들리에 창 + 붉은 융단 계단
func b_lord_hall():
	var p = mk(48, 70)
	p.yard(2, 58, 44, 11, P.STONE)
	p.roof_side(3, 14, 42, 16, P.PURPLE)
	p.rect(18, 4, 12, 12, P.PURPLE[0]); p.poly([Vector2(17, 6), Vector2(24, 0), Vector2(31, 6)], P.PURPLE[1])
	p.circle(24, 10, 3, P.LIT); p.px(24, 10, P.GOLD)
	p.wall_stone(3, 30, 42, 26, P.PLASTER)
	for i in [3, 14, 31, 42]:
		p.rect(i, 30, 3, 26, P.WHITE); p.vline(i + 2, 30, 26, P.PLASTER[2])
	for i in [7, 35]:
		p.rect(i, 34, 5, 12, P.OUT); p.rect(i + 1, 35, 3, 10, P.LIT); p.circle(i + 2.5, 35, 2.5, P.LIT, 1.5); p.px(i + 2, 38, P.GOLD); p.hline(i + 1, 40, 3, P.LIT2)
	p.rect(19, 40, 10, 16, P.OUT); p.rect(20, 41, 8, 15, P.RED[2]); p.circle(24, 41, 4, P.RED[2], 2.5); p.vline(24, 41, 15, P.OUT)
	p.px(26, 48, P.GOLD); p.px(22, 48, P.GOLD)
	# 붉은 융단 계단
	p.rect(16, 56, 16, 2, P.STONE[0]); p.rect(14, 58, 20, 2, P.STONE[0]); p.rect(12, 60, 24, 2, P.STONE[0])
	p.rect(20, 56, 8, 10, P.RED[1]); p.vline(20, 56, 10, P.GOLD); p.vline(27, 56, 10, P.GOLD)
	p.banner(16, 30, 9, P.RED); p.banner(28, 30, 9, P.RED)
	p.lantern(9, 52, P.LIT); p.lantern(38, 52, P.LIT)
	return p


# ════════ 사냥꾼 ════════

# 동료 숙소 2x2: 천막 둘 + 모닥불 + 통나무 의자
func b_barracks_rest():
	var p = mk(32, 40)
	p.yard(1, 24, 30, 15)
	for t in [[2, 8, P.PLASTER], [16, 6, Color("8a9a6a")]]:
		var m: Array = t[2] if t[2] is Array else [t[2], t[2].darkened(0.2), t[2].darkened(0.45)]
		p.poly([Vector2(t[0], 26), Vector2(t[0] + 7, t[1]), Vector2(t[0] + 14, 26)], m[0])
		p.poly([Vector2(t[0] + 7, t[1]), Vector2(t[0] + 14, 26), Vector2(t[0] + 10, 26)], m[1])
		p.poly([Vector2(t[0] + 5, 26), Vector2(t[0] + 7, t[1] + 8), Vector2(t[0] + 9, 26)], Color("2a1626"))
		p.vline(t[0] + 7, t[1] - 2, 3, P.WOOD[2])
	p.banner(29, 4, 20, P.TEAL)
	# 모닥불
	p.glow(16, 33, 5, P.FIRE[1])
	p.line(12, 36, 20, 33, P.LOG[2]); p.line(12, 33, 20, 36, P.LOG[1])
	p.circle(16, 32, 2.2, P.FIRE[1], 3); p.rect(15, 30, 2, 3, P.FIRE[0])
	# 통나무 의자
	p.rect(3, 33, 6, 3, P.LOG[1]); p.circle(3, 34.5, 1.5, P.WOOD[0])
	p.rect(23, 33, 6, 3, P.LOG[1]); p.circle(29, 34.5, 1.5, P.WOOD[0])
	return p


# 사냥 길드 2x2: 초록 깃발 건물 + 교차한 활 간판 + 짐승 머리
func b_hunters_guild():
	var p = mk(32, 50)
	p.yard(1, 42, 30, 7, P.STONE)
	p.roof_gable(3, 4, 26, 18, P.GREEN, P.PLASTER)
	# 교차한 활
	p.line(12, 18, 20, 10, P.WOOD[2]); p.line(12, 10, 20, 18, P.WOOD[2]); p.px(16, 14, P.GOLD)
	p.wall_stone(3, 22, 26, 21, P.STONE)
	p.wall_timber(3, 22, 26, 9, P.PLASTER, P.WOOD, false)
	p.door(13, 35, 6, 8, P.GREEN)
	p.window(6, 34, 3, 4); p.window(23, 34, 3, 4)
	# 늑대 머리
	p.rect(14, 27, 4, 3, P.DSTONE[0]); p.px(13, 26, P.DSTONE[0]); p.px(18, 26, P.DSTONE[0]); p.px(15, 28, P.RED[0]); p.px(16, 28, P.RED[0])
	p.banner(0, 22, 18, P.GREEN); p.banner(27, 22, 18, P.GREEN)
	return p


# 사냥꾼 숙소 2x2: 2층 침대 보이는 통나무 숙소 + 등불 + 늑대 가죽
func b_hunters_quarters():
	var p = mk(32, 46)
	p.yard(1, 38, 30, 7)
	p.roof_side(3, 10, 26, 13, P.GREEN)
	p.chimney(6, 4, 6, P.STONE, true)
	p.wall_planks(3, 23, 26, 17, P.LOG)
	for j in range(25, 39, 3):
		p.hline(3, j, 26, P.LOG[2])
	# 열린 창 안 2층 침대
	p.rect(16, 26, 10, 10, Color("2a1626")); p.box(15, 25, 12, 12, P.OUT)
	p.rect(17, 28, 8, 2, P.RED[1]); p.rect(17, 33, 8, 2, P.TEAL[1]); p.px(17, 27, P.WHITE); p.px(17, 32, P.WHITE)
	p.door(6, 32, 5, 8)
	p.lantern(13, 26, P.LIT)
	# 늑대 가죽
	p.rect(20, 40, 9, 4, P.DSTONE[0]); p.px(19, 41, P.DSTONE[0]); p.px(29, 41, P.DSTONE[0]); p.rect(28, 39, 2, 2, P.DSTONE[0])
	p.hline(21, 42, 6, P.DSTONE[1])
	return p


# 대련장 3x2: 모래 마당 + 허수아비 셋 + 무기 걸이 + 울타리
## 대련장 8x6 (C-294): 가운데 아래는 비운 모래 마당 (동료들이 대련), 위쪽에 허수아비 둘 · 무기 걸이, 앞 울타리 가운데는 드나드는 틈
func b_training_yard():
	var p = mk(64, 56)
	p.yard(1, 9, 62, 46, P.DIRT)
	# 많이 밟아 밝아진 자리 + 흰 가루로 그은 둥근 선
	for y in range(52, 100):
		for x in range(8, 120):
			var k: float = pow((x - 63.5) / 55.0, 2) + pow((y - 78.0) / 19.0, 2)
			if k < 1.0 and k > 0.9 and P.hsh(x / 3, y / 3, 5) % 9 > 0:
				p.n_px(x, y, P.WHITE)
			elif k <= 0.9:
				p.n_px(x, y, P.DIRT[0].lerp(P.DIRT[1], 0.35) if P.hsh(x / 4, y / 2, 9) % 11 == 0 else P.DIRT[0])
	# 뒤 울타리
	for i in range(1, 63, 5):
		p.vline(i, 6, 7, P.WOOD[1]); p.n_px(i * 2, 12, P.WOOD[0])
	p.hline(1, 8, 62, P.WOOD[0]); p.hline(1, 11, 62, P.WOOD[1])
	# 허수아비 둘 (자리는 SparMotion.DUMMY_AT과 맞춤: 가운데 것을 침)
	for d in [10, 34]:
		var X: int = d * 2
		p.n_rect(X - 7, 56, 15, 2, P.DIRT[2])                                   # 그림자
		p.n_rect(X - 1, 46, 3, 11, P.WOOD[2]); p.n_rect(X - 1, 46, 1, 10, P.WOOD[1])      # 기둥
		p.n_rect(X - 11, 34, 23, 5, P.OUT); p.n_rect(X - 10, 35, 21, 3, P.WOOD[1])         # 팔 막대
		p.n_rect(X - 11, 33, 3, 7, P.THATCH[0]); p.n_rect(X + 9, 33, 3, 7, P.THATCH[0])     # 지푸라기 손
		p.n_rect(X - 7, 31, 15, 17, P.OUT); p.n_rect(X - 6, 32, 13, 15, P.THATCH[0])       # 몸 (짚단)
		p.n_rect(X + 3, 32, 4, 15, P.THATCH[1])
		for r in [35, 43]:
			p.n_rect(X - 6, r, 13, 1, P.THATCH[2])
		p.n_rect(X - 3, 37, 7, 5, P.WHITE); p.n_rect(X - 2, 38, 5, 3, P.RED[0]); p.n_rect(X, 39, 1, 1, P.WHITE)  # 과녁
		p.n_rect(X - 5, 19, 11, 13, P.OUT); p.n_rect(X - 6, 21, 13, 9, P.OUT)              # 머리 (자루)
		p.n_rect(X - 4, 20, 9, 11, P.PLASTER[0]); p.n_rect(X - 5, 22, 11, 7, P.PLASTER[0]); p.n_rect(X + 3, 22, 3, 7, P.PLASTER[1])
		p.n_rect(X - 3, 24, 2, 2, P.OUT); p.n_rect(X + 2, 24, 2, 2, P.OUT); p.n_rect(X - 2, 28, 5, 1, P.OUT)
	# 무기 걸이
	p.n_rect(94, 56, 28, 2, P.DIRT[2])
	p.n_rect(94, 28, 3, 29, P.WOOD[2]); p.n_rect(119, 28, 3, 29, P.WOOD[2]); p.n_rect(94, 28, 1, 28, P.WOOD[0]); p.n_rect(119, 28, 1, 28, P.WOOD[0])
	p.n_rect(94, 34, 28, 3, P.WOOD[1]); p.n_rect(94, 48, 28, 3, P.WOOD[1])
	for i in 3:                                                                      # 나무칼 셋
		var sx: int = 99 + i * 5
		p.n_rect(sx - 1, 25, 4, 27, P.OUT); p.n_rect(sx, 26, 2, 19, P.WOOD[0]); p.n_rect(sx, 26, 1, 19, P.PLASTER[1]); p.n_rect(sx - 1, 45, 4, 2, P.WOOD[2]); p.n_rect(sx, 47, 2, 4, P.WOOD[1])
	p.n_circle(115, 42, 5.0, P.OUT); p.n_circle(115, 42, 4.0, P.SLATE[1]); p.n_circle(115, 42, 1.5, P.GOLD)  # 둥근 방패
	# 앞 울타리 (가운데 틈)
	for i in [1, 6, 11, 16, 21, 25, 38, 42, 47, 52, 57, 62]:
		p.vline(i - (1 if i == 62 else 0), 49, 6, P.WOOD[1]); p.n_px(i * 2, 98, P.WOOD[0])
	for x in [1, 38]:
		p.hline(x, 51, 25, P.WOOD[0]); p.hline(x, 53, 25, P.WOOD[2])
	return p


# ════════ 영주 집 · 성 · 포탈 · 폐허 (2026-12-21 스타듀 느낌) ════════

func _bat(p, cx: int, y: int, c: Color) -> void:
	var rows: Array = ["x.....x", "xx.x.xx", ".xxxxx.", "..x.x.."]
	for j in rows.size():
		for i in 7:
			if rows[j][i] == "x":
				p.px(cx - 3 + i, y + j, c)


func _arch_door(p, x: int, y: int, w: int, h: int, double: bool) -> void:
	var r: float = w / 2.0
	for j in range(-2, h):
		for i in range(-2, w + 2):
			var dx: float = i + 0.5 - r
			var dy: float = j + 0.5 - r
			var inside_outer: bool = j >= r or dx * dx + dy * dy <= (r + 2) * (r + 2)
			if inside_outer:
				p.px(x + i, y + j, P.STONE[0] if j < 0 or i < 0 else P.STONE[1])
	for j in h:
		for i in w:
			var dx: float = i + 0.5 - r
			var dy: float = j + 0.5 - r
			if j >= r or dx * dx + dy * dy <= r * r:
				p.px(x + i, y + j, P.WOOD[1] if i % 2 == 0 else P.WOOD[2])
	p.vline(x, y + int(r), h - int(r), P.WOOD[0])
	p.hline(x, y + h / 2 + 1, w, P.DSTONE[2])
	if double:
		p.vline(x + w / 2, y + 1, h - 1, P.OUT)
		p.px(x + w / 2 - 1, y + h / 2 + 2, P.GOLD); p.px(x + w / 2 + 1, y + h / 2 + 2, P.GOLD)
	else:
		p.px(x + w - 2, y + h / 2 + 2, P.GOLD)


func _curtain_window(p, x: int, y: int, w: int, h: int) -> void:
	p.window(x, y, w, h, false)
	p.vline(x, y, h, P.RED[1]); p.vline(x + w - 1, y, h, P.RED[2])
	p.hline(x, y, w, P.RED[2])
	# 꽃 상자
	p.rect(x - 1, y + h + 2, w + 2, 2, P.WOOD[2])
	for i in range(x - 1, x + w + 1):
		p.px(i, y + h + 1, [P.RED[0], Color("ffd2e6"), P.GOLD][(i - x + 1) % 3] if i % 2 == 0 else P.GREEN[1])


func _ivy(p, x: int, yb: int, h: int, w: int) -> void:
	for j in range(0, h, 2):
		var ww: int = int(w * (1.0 - float(j) / float(h) * 0.7))
		for i in range(0, ww, 2):
			var s: int = P.hsh(x + i, yb - j, 9)
			if s % 10 < 2 + j * 7 / h:
				continue
			var col: Color = [P.GREEN[1], P.GREEN[2], P.GREEN[2]][s % 3]
			p.rect(x + i, yb - j - 1, 2, 2, col)
			if s % 4 == 0:
				p.px(x + i, yb - j - 1, P.GREEN[0])


func _pot(p, x: int, yb: int) -> void:
	p.rect(x, yb - 3, 4, 3, Color("c0653f")); p.hline(x - 1, yb - 4, 6, Color("e08a5a"))
	p.circle(x + 2, yb - 6, 2.6, P.GREEN[2], 2.2); p.circle(x + 1.5, yb - 6.5, 1.6, P.GREEN[1], 1.3)
	p.px(x + 2, yb - 7, P.RED[0]); p.px(x + 3, yb - 5, P.RED[0])


# ── 영주 집 (1단계, 48×70): 자주 기와 + 앞박공 둥근 창 + 박쥐 바람개비 + 붉은 커튼 ──
# ── 영주 집에 붙은 의뢰 게시판: 옛 게시판과 같은 지붕 · 쪽지 + 등불 ──
func _notice(p, x: int, y: int, w: int, h: int, foot: int, roof: Array, notes: Array, post: Array = P.WOOD) -> void:
	p.rect(x - 1, y - 1, w + 2, h + 2, P.OUT)
	for q in [x, x + w - 2]:
		p.rect(q - 1, y + h, 4, foot - y - h + 1, P.OUT)
		p.rect(q, y + h, 2, foot - y - h, post[1]); p.vline(q + 1, y + h, foot - y - h, post[2])
	p.rect(x, y, w, h, P.WOOD[0]); p.rect(x + 1, y + 1, w - 2, h - 1, P.WOOD[1])
	p.hline(x + 1, y + h - 1, w - 2, P.WOOD[2])
	p.hline(x + 1, y + h / 2, w - 2, P.WOOD[2])
	p.rect(x - 1, y - 5, w + 2, 5, P.OUT)
	p.roof_side(x, y - 5, w, 5, roof, false)
	for n in notes:
		p.rect(x + n[0], y + n[1], 3, 4, n[2]); p.hline(x + n[0], y + n[1] + 3, 3, P.PLASTER[2])
		p.px(x + n[0] + 1, y + n[1], P.RED[1]); p.px(x + n[0] + 1, y + n[1] + 2, P.DSTONE[1])


func b_manor_board():
	return _with_board(b_manor)


func b_castle_board():
	return _with_board(b_castle)


func b_castle_3_board():
	return _with_board(b_castle_3)


func _with_board(draw: Callable):
	quest_board_on = true
	var p = draw.call()
	quest_board_on = false
	return p


func b_manor():
	var p = mk(48, 70)
	p.chimney(36, 9, 9, P.STONE, true)
	p.roof_side(4, 14, 40, 27, P.PLUM)
	p.roof_gable(14, 10, 20, 31, P.PLUM, P.PLASTER)
	p.circle(24, 29, 3.2, P.WOOD[2]); p.circle(24, 29, 2.2, P.GLASS[1]); p.px(23, 28, P.GLASS[0])
	p.vline(24, 26, 6, P.WOOD[2]); p.hline(21, 29, 6, P.WOOD[2])
	p.vline(24, 4, 7, P.OUT)
	_bat(p, 24, 2, Color("3d3640"))
	p.px(23, 3, P.RED[1]); p.px(25, 3, P.RED[1])
	p.wall_timber(5, 41, 38, 22)
	_curtain_window(p, 9, 47, 5, 5)
	_curtain_window(p, 34, 47, 5, 5)
	_arch_door(p, 20, 50, 8, 13, true)
	p.lantern(17, 50); p.lantern(31, 50)
	p.wall_stone(4, 63, 40, 4)
	_ivy(p, 5, 63, 16, 5)
	p.rect(18, 65, 12, 2, P.STONE[0]); p.rect(18, 67, 12, 1, P.STONE[2])
	p.rect(16, 68, 16, 1, P.STONE[0]); p.rect(16, 69, 16, 1, P.STONE[2])
	p.rect(21, 65, 6, 2, Color("b04f4f"))
	_pot(p, 10, 69)
	if not quest_board_on:
		_pot(p, 35, 69)
		return p
	_notice(p, 33, 57, 12, 9, 69, P.RED, [[1, 1, P.WHITE], [5, 0, P.PLASTER[0]], [8, 2, P.GOLD], [2, 5, P.PLASTER[0]], [6, 5, P.WHITE]])
	return p


# ── 영주의 성 (2단계, 64×86): 톱니 난간 돌탑 하나 + 박공 지붕 돌집 + 나무 발코니. 「집에서 막 성이 된」 작은 돌성 (C-308) ──
func b_castle():
	var p = mk(64, 86)
	# 돌집 (오른쪽): 앞을 보는 큰 박공 + 나무 이층 + 돌 아래층
	p.chimney(53, 20, 14, P.STONE, true)
	p.roof_gable(22, 14, 38, 30, P.PLUM, P.PLASTER)
	p.circle(41, 32, 4.0, P.WOOD[2]); p.circle(41, 32, 3.0, P.GLASS[1])
	p.vline(41, 29, 7, P.WOOD[2]); p.hline(38, 32, 7, P.WOOD[2]); p.px(40, 30, P.GLASS[0])
	p.vline(41, 8, 7, P.OUT)
	_bat(p, 41, 6, Color("3d3640"))
	p.wall_timber(24, 44, 34, 15, P.PLASTER, P.WOOD, false)
	for wx in [29, 48]:
		p.window(wx, 48, 5, 6, true)
	p.wall_stone(24, 59, 34, 20)
	# 발코니
	p.rect(23, 58, 36, 2, P.WOOD[1]); p.hline(23, 58, 36, P.WOOD[0]); p.hline(23, 60, 36, P.WOOD[2])
	for wx in [43, 51]:
		_curtain_window(p, wx, 65, 4, 6)
	_arch_door(p, 27, 66, 10, 13, true)
	p.lantern(25, 63); p.lantern(39, 66)
	# 돌탑 (왼쪽): 톱니 난간 + 깃발
	p.wall_stone(4, 28, 19, 51)
	p.rect(2, 24, 23, 5, P.STONE[1]); p.hline(2, 24, 23, P.STONE[0]); p.hline(2, 28, 23, P.STONE[2])
	for i in range(2, 25, 6):
		p.rect(i, 20, 4, 4, P.STONE[1]); p.hline(i, 20, 4, P.STONE[0]); p.vline(i + 3, 21, 3, P.STONE[2])
	p.banner(13, 6, 15, P.RED)
	p.window(11, 36, 4, 7, true)
	p.window(11, 53, 4, 7, true)
	p.rect(4, 47, 19, 2, P.STONE[0]); p.hline(4, 48, 19, P.STONE[2])
	# 돌 밑단 · 담쟁이 · 계단
	p.wall_stone(3, 77, 56, 5)
	_ivy(p, 4, 78, 22, 6); _ivy(p, 54, 78, 14, 5)
	p.rect(24, 79, 16, 3, P.STONE[0]); p.hline(24, 81, 16, P.STONE[2])
	p.rect(22, 82, 20, 3, P.STONE[0]); p.hline(22, 84, 20, P.STONE[2])
	p.rect(28, 79, 8, 6, Color("b04f4f")); p.hline(28, 79, 8, Color("cf6a62"))
	_pot(p, 17, 84)
	if not quest_board_on:
		_pot(p, 44, 84)
		return p
	_notice(p, 43, 68, 15, 10, 84, P.RED, [[1, 1, P.WHITE], [5, 0, P.PLASTER[0]], [8, 1, P.WHITE], [11, 2, P.GOLD], [2, 6, P.PLASTER[0]], [6, 5, P.WHITE], [10, 6, P.PLASTER[0]]])
	return p


const NIGHT_ROOF := [Color("5f5cb4"), Color("3c3a86"), Color("221f52")]
const NIGHT_STONE := [Color("a097bd"), Color("746b92"), Color("453c60")]


# ── 밤의 성 (3단계, 72×122): 짙은 돌 + 남색 뾰족지붕 다섯 + 초승달 장미창 + 긴 깃발 + 넓은 계단 (C-308) ──
func b_castle_3():
	var p = mk(72, 122)
	var st: Array = NIGHT_STONE
	var rf: Array = NIGHT_ROOF
	# 뒤: 한가운데 높은 탑
	p.wall_stone(26, 34, 20, 40, st)
	p.roof_cone(36, 6, 26, 28, rf)
	_spire(p, 36, 1, 6)
	_slit(p, 30, 39, 9); _slit(p, 39, 39, 9)
	# 뒤: 양쪽 안쪽 탑
	for tx in [14, 46]:
		p.wall_stone(tx, 46, 12, 40, st)
		p.roof_cone(tx + 6, 20, 16, 26, rf)
		_spire(p, tx + 6, 16, 5)
	# 본채: 톱니 난간 + 앞 박공
	p.wall_stone(12, 70, 48, 42, st)
	p.rect(12, 67, 48, 4, st[1]); p.hline(12, 67, 48, st[0]); p.hline(12, 70, 48, st[2])
	for i in range(13, 58, 5):
		p.rect(i, 64, 3, 3, st[1]); p.hline(i, 64, 3, st[0])
	p.roof_gable(22, 50, 28, 28, rf, [st[0], st[1], st[2]])
	_spire(p, 36, 46, 5)
	p.wall_stone(24, 78, 24, 34, st)
	# 장미창: 초승달
	p.circle(36, 75, 7.2, st[2]); p.circle(36, 75, 6.2, P.GOLD); p.circle(36, 75, 5.4, Color("2a2250"))
	p.circle(36, 75, 4.4, P.GLASS[1]); p.circle(38.2, 73.6, 3.7, Color("2a2250"))
	p.px(40, 78, P.GLASS[0]); p.px(39, 72, P.GLASS[0])
	# 앞: 양쪽 큰 탑
	for tx in [2, 54]:
		p.wall_stone(tx, 62, 16, 50, st)
		p.rect(tx - 1, 59, 18, 4, st[1]); p.hline(tx - 1, 59, 18, st[0]); p.hline(tx - 1, 62, 18, st[2])
		p.roof_cone(tx + 8, 33, 20, 26, rf)
		_spire(p, tx + 8, 28, 6)
		_slit(p, tx + 4, 69, 11); _slit(p, tx + 10, 69, 11)
		# 긴 붉은 깃발
		p.hline(tx + 4, 85, 8, P.WOOD[2])
		p.rect(tx + 5, 86, 6, 16, P.RED[1]); p.vline(tx + 5, 86, 16, P.RED[0]); p.vline(tx + 10, 86, 16, P.RED[2])
		p.rect(tx + 6, 102, 4, 1, P.RED[1]); p.rect(tx + 7, 103, 2, 1, P.RED[2])
		p.circle(tx + 7.8, 93, 2.2, P.GOLD); p.circle(tx + 8.7, 92.4, 1.8, P.RED[1])
		p.rect(tx - 1, 108, 18, 4, st[1]); p.hline(tx - 1, 108, 18, st[0]); p.hline(tx - 1, 111, 18, st[2])
	# 성문
	_slit(p, 20, 84, 11); _slit(p, 49, 84, 11)
	_arch_door(p, 30, 93, 12, 19, true)
	p.lantern(27, 100); p.lantern(44, 100)
	# 넓은 계단 셋 + 붉은 양탄자
	for k in 3:
		p.rect(26 - k * 3, 112 + k * 3, 20 + k * 6, 3, st[0]); p.hline(26 - k * 3, 114 + k * 3, 20 + k * 6, st[2])
	p.rect(32, 112, 8, 9, P.RED[1]); p.vline(32, 112, 9, P.RED[0]); p.hline(32, 114, 8, P.RED[2]); p.hline(32, 117, 8, P.RED[2]); p.hline(32, 120, 8, P.RED[2])
	_pot(p, 12, 119)
	if not quest_board_on:
		_pot(p, 55, 119)
		return p
	_notice(p, 54, 105, 16, 10, 120, rf, [[1, 1, P.WHITE], [5, 0, P.PLASTER[0]], [9, 1, P.WHITE], [12, 1, P.GOLD], [1, 6, P.PLASTER[0]], [5, 5, P.GOLD], [9, 6, P.WHITE], [12, 6, P.PLASTER[0]]], st)
	p.lantern(50, 105)
	return p


## 첨탑 꼭대기 금색 바늘
func _spire(p, x: int, y: int, h: int) -> void:
	p.vline(x, y + 2, h, P.OUT)
	p.circle(x + 0.5, y + 1.5, 1.4, P.GOLD)


## 좁고 긴 뾰족창 (불빛)
func _slit(p, x: int, y: int, h: int) -> void:
	p.rect(x - 1, y + 1, 5, h, P.DARK); p.rect(x, y, 3, 1, P.DARK)
	p.rect(x, y + 2, 3, h - 2, P.LIT2); p.rect(x, y + 2, 3, h / 2 - 1, P.LIT); p.px(x + 1, y + 1, P.LIT)
	p.rect(x, y + h - 1, 3, 1, P.FIRE[2]); p.px(x, y + 3, P.GLASS[0])
	p.hline(x, y + h / 2 + 1, 3, P.WOOD[2])


func _portal(lit: bool):
	var p = mk(32, 50)
	# 받침 계단
	p.rect(2, 42, 28, 4, P.STONE[0]); p.hline(2, 45, 28, P.STONE[2])
	p.rect(0, 46, 32, 4, P.STONE[1]); p.hline(0, 46, 32, P.STONE[0]); p.hline(0, 49, 32, P.STONE[2])
	# 아치 (돌)
	for j in range(4, 42):
		for i in range(3, 29):
			var dx: float = i + 0.5 - 16.0
			var dy: float = j + 0.5 - 17.0
			var outer: bool = j >= 17 or dx * dx + dy * dy <= 13.0 * 13.0
			var inner: bool = (j >= 17 and i >= 8 and i < 24) or (j < 17 and dx * dx + dy * dy <= 8.0 * 8.0)
			if outer and not inner:
				var s: int = P.hsh(i / 3, j / 3, 30)
				var col: Color = P.STONE[1] if s % 3 != 0 else P.STONE[0]
				if (j % 3 == 0 and j >= 17) or (i % 4 == 0 and j < 17 and s % 2 == 0):
					col = P.STONE[2]
				p.px(i, j, col)
			elif inner:
				if lit:
					var t: float = clampf((j - 9.0) / 33.0, 0.0, 1.0)
					p.px(i, j, Color("d9a8ff").lerp(Color("6b2fa8"), t))
				else:
					p.px(i, j, Color("3a2f45") if (i + j) % 7 != 0 else Color("473a55"))
	# 기둥 머리 · 쐐기돌
	p.rect(2, 17, 6, 2, P.STONE[0]); p.rect(24, 17, 6, 2, P.STONE[0])
	p.rect(14, 3, 4, 3, P.STONE[0]); p.hline(14, 5, 4, P.STONE[2])
	# 룬
	for ry in [22, 28, 34]:
		var rc: Color = Color("e6c6ff") if lit else P.STONE[2]
		p.px(5, ry, rc); p.px(5, ry + 1, rc); p.px(4, ry + 1, rc)
		p.px(26, ry, rc); p.px(26, ry + 1, rc); p.px(27, ry + 1, rc)
	if lit:
		for k in 24:
			var a: float = k * 0.55
			var r: float = 1.0 + k * 0.28
			p.px(int(16 + cos(a) * r), int(25 + sin(a) * r), Color("fbeaff"))
		for k in 6:
			var s: int = P.hsh(k, 0, 31)
			p.px(9 + s % 14, 12 + (s >> 5) % 28, Color.WHITE)
	# 이끼 · 덩굴
	_ivy(p, 3, 41, 12, 4)
	_ivy(p, 25, 41, 8, 4)
	return p


func b_portal():
	return _portal(false)


func b_portal_lit():
	return _portal(true)


# ── 폐허 (32×40): 무너진 돌벽 + 이끼 + 깨진 아치 창 + 잔해 + 덤불 ──
func b_ruin():
	var p = mk(32, 40)
	p.yard(1, 30, 30, 9, P.DIRT)
	# 뒷벽 (높은 쪽, 위가 무너짐)
	p.wall_stone(3, 8, 11, 26)
	for i in range(3, 14):
		var top: int = 8 + P.hsh(i, 0, 40) % 4
		p.rect(i, 8, 1, top - 8, Color(0, 0, 0, 0))
	p.wall_stone(14, 18, 15, 16)
	for i in range(14, 29):
		var top2: int = 18 + P.hsh(i, 1, 41) % 5
		for j in range(18, top2):
			p.clear(i, j)
	# 깨진 아치 창
	p.circle(8.5, 19, 2.6, Color("3a2f35")); p.rect(6, 19, 6, 5, Color("3a2f35"))
	p.hline(6, 24, 6, P.STONE[0])
	# 이끼
	for k in 14:
		var s: int = P.hsh(k, 2, 42)
		var x: int = 3 + s % 26
		var y: int = 10 + (s >> 5) % 22
		if p.get_c(x, y).a > 0:
			p.px(x, y, P.GREEN[1]); p.px(x + 1, y, P.GREEN[2])
	_ivy(p, 3, 34, 14, 5)
	# 잔해 돌
	for r in [[7, 35, 2.4], [13, 36, 1.8], [21, 35, 2.8], [27, 36, 2.0], [17, 33, 1.5]]:
		p.circle(r[0], r[1], r[2], P.STONE[1], r[2] * 0.7)
		p.circle(r[0] - 0.5, r[1] - 0.5, r[2] * 0.5, P.STONE[0], r[2] * 0.35)
	p.bush(26, 31, 3.0)
	p.bush(4, 34, 2.4)
	return p
