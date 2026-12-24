extends "buildings.gd"
## 연구 나무 칸 그림 (C-286). 건물 그림 도구(tools/building_art)의 붓과 색을 그대로 씀.
## godot --headless --path . --script res://tools/building_art/research_icons.gd -- <출력 폴더 = assets/pixel/research> (새로 그린 12장만. 나머지 12장은 건물 · 지하실 그림에서 빈 둘레를 자른 것)

const IDS: Array[String] = ["store_mid", "store_big", "home_improve_2", "fine_home", "inn_1", "inn_2", "noble",
	"checkup", "moon_hunt", "temper", "steel_forge", "rune_etch"]
const BLADE := [Color("eef3fb"), Color("a9b8d0"), Color("5f6d8c")]


func _init() -> void:
	P = load(get_script().resource_path.get_base_dir() + "/paint.gd")
	var out_dir: String = OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(out_dir)
	for id: String in IDS:
		var p = call("r_" + id)
		p.outline()
		p.img.get_region(p.img.get_used_rect()).save_png(out_dir + "/" + id + ".png")
	quit()


## 물건 아이콘: 32×36 실제 픽셀
func icon():
	return P.new(32, 36, 1)


# ════════ 창고 ════════

# 중형 창고: 돌 밑단 + 푸른 기와 곳간 + 옆에 붙인 곁채
func r_store_mid():
	var p = P.new(40, 50)
	p.yard(1, 44, 38, 5, P.DIRT)
	p.roof_side(26, 21, 12, 9, P.SLATE, false)   # 곁채
	p.wall_planks(26, 30, 12, 15, P.LOG)
	p.roof_gable(3, 5, 24, 19, P.SLATE, P.WOOD)
	p.rect(13, 14, 4, 4, P.DARK)
	p.wall_planks(3, 24, 24, 14, P.WOOD)
	p.wall_stone(3, 38, 24, 7, P.STONE)
	_barn_door(p, 8, 28, 14, 17)
	p.crate(28, 38, 6); p.crate(33, 34, 4); p.crate(33, 40, 5)
	return p


# 대형 창고: 돌벽 + 붉은 기와 박공 둘 + 큰 문 둘 + 앞에 쌓은 짐
func r_store_big():
	var p = P.new(52, 56)
	p.yard(1, 50, 50, 5, P.STONE)
	p.roof_gable(2, 5, 24, 18, P.RED, P.STONE)
	p.roof_gable(26, 5, 24, 18, P.RED, P.STONE)
	p.rect(12, 14, 4, 4, P.LIT); p.rect(36, 14, 4, 4, P.LIT)
	p.wall_stone(2, 23, 48, 28, P.STONE)
	p.rect(2, 26, 48, 2, P.WOOD[2])
	_barn_door(p, 7, 32, 14, 19); _barn_door(p, 31, 32, 14, 19)
	p.lantern(26, 32)
	p.barrel(22, 46); p.crate(26, 45, 6)
	return p


func _barn_door(p, x: int, y: int, w: int, h: int) -> void:
	p.rect(x, y, w, h, P.WOOD[2]); p.box(x, y, w, h, P.WOOD[0])
	p.line(x, y, x + w / 2 - 1, y + h - 1, P.WOOD[0]); p.line(x + w - 1, y, x + w / 2, y + h - 1, P.WOOD[0])
	p.vline(x + w / 2, y, h, P.OUT)


# ════════ 집 ════════

# 연립 주택: 박공집 둘이 벽을 맞댐 (문 둘)
func r_home_improve_2():
	var p = P.new(42, 48)
	p.yard(1, 43, 40, 4, P.GREEN)
	p.chimney(19, 4, 10, P.STONE, true)
	p.roof_gable(2, 9, 19, 17, P.RED, P.PLASTER)
	p.roof_gable(21, 9, 19, 17, P.TEAL, P.PLASTER)
	p.window(10, 19, 3, 3); p.window(29, 19, 3, 3)
	p.wall_timber(2, 26, 19, 18); p.wall_timber(21, 26, 19, 18)
	p.door(5, 37, 4, 7, P.WOOD); p.door(24, 37, 4, 7, P.WOOD)
	p.window(13, 32, 4, 4); p.window(32, 32, 4, 4)
	return p


# 이층 저택: 돌 아래층 + 흰 위층 + 발코니 + 붉은 지붕의 앞박공
func r_fine_home():
	var p = P.new(40, 62)
	p.yard(1, 57, 38, 4, P.GREEN)
	p.chimney(31, 5, 9, P.STONE, true)
	p.roof_side(4, 10, 32, 15, P.RED)
	p.wall_timber(4, 25, 32, 15, P.PLASTER, P.WOOD, false)
	p.wall_stone(4, 40, 32, 18, P.STONE)
	p.roof_gable(12, 7, 16, 14, P.RED, P.PLASTER)
	p.window(18, 15, 4, 3)
	p.window(7, 30, 4, 4); p.window(29, 30, 4, 4); p.window(18, 29, 4, 5)
	p.rect(12, 37, 16, 4, P.WHITE); p.hline(12, 40, 16, P.PLASTER[2])   # 발코니
	for i in range(13, 28, 3):
		p.vline(i, 38, 2, P.PLASTER[2])
	p.door(18, 50, 4, 8, P.RED)
	p.window(7, 46, 4, 5); p.window(29, 46, 4, 5)
	p.bush(5, 58, 2.6); p.bush(35, 58, 2.6)
	return p


# ════════ 여관 ════════

# 중형 여관: 세 층 + 앞박공 하나 + 침대 간판
func r_inn_1():
	var p = P.new(48, 62)
	p.yard(2, 56, 44, 5, P.DIRT)
	p.chimney(38, 5, 8, P.STONE, true)
	p.roof_side(3, 11, 42, 13, P.SLATE)
	p.wall_timber(3, 24, 42, 34)
	p.hline(3, 40, 42, P.WOOD[2])
	p.roof_gable(15, 7, 18, 16, P.SLATE, P.PLASTER)
	p.window(22, 16, 4, 4)
	for i: int in [7, 15, 29, 37]:
		p.window(i, 29, 4, 4); p.window(i, 45, 4, 4)
	p.door(22, 49, 5, 9)
	p.sign_board(20, 32, 9, 6, P.PLASTER[0])
	p.rect(21, 35, 7, 2, P.RED[0]); p.rect(21, 34, 2, 1, P.WHITE)
	return p


# 대형 여관: 네 층처럼 높은 본채 + 양쪽 뾰족탑 + 깃발
func r_inn_2():
	var p = P.new(56, 72)
	p.yard(1, 65, 54, 6, P.STONE)
	p.roof_side(12, 14, 32, 13, P.SLATE)
	p.banner(28, 4, 10, P.RED)
	p.wall_timber(12, 27, 32, 39)
	for y: int in [31, 42]:
		for i: int in [17, 26, 35]:
			p.window(i, y, 4, 5)
	p.window(17, 54, 4, 5); p.window(35, 54, 4, 5)
	for x: int in [3, 41]:
		p.wall_stone(x, 25, 12, 41, P.STONE)
		p.roof_cone(x + 6, 7, 16, 18, P.SLATE)
		p.window(x + 4, 31, 4, 5); p.window(x + 4, 43, 4, 5); p.window(x + 4, 55, 4, 5)
	p.door(25, 57, 6, 9)
	return p


# ════════ 귀족의 관저: 자주 지붕 본채 + 흰 기둥 현관 + 금 장식 ════════
func r_noble():
	var p = P.new(56, 62)
	p.yard(1, 56, 54, 5, P.GREEN)
	p.chimney(9, 6, 8, P.STONE, false); p.chimney(45, 6, 8, P.STONE, false)
	p.roof_side(4, 11, 48, 15, P.PURPLE)
	p.wall_stone(4, 26, 48, 31, P.PLASTER)
	p.hline(4, 41, 48, P.PLASTER[2])
	for i: int in [8, 14, 38, 44]:
		p.window(i, 31, 4, 5); p.window(i, 46, 4, 5)
	p.roof_gable(18, 11, 20, 14, P.PURPLE, P.PLASTER)   # 현관 박공
	p.circle(28, 21, 2.6, P.GOLD)
	p.rect(18, 25, 20, 3, P.WHITE); p.hline(18, 27, 20, P.GOLD)
	p.rect(20, 28, 16, 29, P.PLASTER[1])
	for i: int in [18, 23, 31, 36]:
		p.rect(i, 28, 2, 29, P.WHITE); p.vline(i + 1, 28, 29, P.PLASTER[2])
	p.window(26, 32, 4, 5)
	p.door(26, 48, 4, 9, P.RED)
	p.rect(16, 57, 24, 2, P.STONE[0]); p.rect(14, 59, 28, 2, P.STONE[1])
	p.bush(8, 57, 3); p.bush(48, 57, 3)
	return p


# ════════ 물건 아이콘 (32×36) ════════

# 검진 요령: 집게 달린 검진 종이 + 핏방울 + 돋보기
func r_checkup():
	var p = icon()
	p.rect(3, 4, 20, 28, P.WOOD[1]); p.rect(3, 4, 2, 28, P.WOOD[0]); p.rect(21, 4, 2, 28, P.WOOD[2])
	p.rect(5, 7, 16, 23, P.WHITE); p.rect(5, 28, 16, 2, P.PLASTER[1])
	p.rect(9, 2, 8, 5, P.DSTONE[0]); p.rect(9, 2, 8, 2, P.STONE[0])
	var drop: Array[int] = [2, 2, 4, 4, 6, 8, 8, 8, 6, 4]   # 핏방울 (줄마다 폭)
	for j in drop.size():
		p.rect(10 - drop[j] / 2, 9 + j, drop[j], 1, P.RED[0])
	p.rect(8, 14, 2, 2, Color("ff9aa0"))
	p.rect(15, 11, 5, 2, P.PLASTER[2]); p.rect(15, 15, 5, 2, P.PLASTER[2])
	p.rect(7, 22, 8, 2, P.PLASTER[2]); p.rect(7, 25, 6, 2, P.PLASTER[2])
	p.line(25, 28, 29, 32, P.OUT); p.line(26, 28, 29, 31, P.WOOD[0]); p.line(26, 29, 28, 31, P.WOOD[0])
	p.circle(21, 24, 6.4, P.OUT); p.circle(21, 24, 5.5, P.GOLD); p.circle(21, 24, 3.8, P.WATER[1])
	p.rect(19, 21, 2, 2, P.WATER[0]); p.px(18, 23, P.WATER[0])
	return p


# 달밤 사냥: 초승달 앞에 활과 화살
func r_moon_hunt():
	var p = icon()
	for y in 36:
		for x in 32:
			var a: float = Vector2(x + 0.5 - 11.0, y + 0.5 - 11.0).length()
			var b: float = Vector2(x + 0.5 - 16.0, y + 0.5 - 8.0).length()
			if a <= 11.0 and b > 9.0:
				p.px(x, y, Color("fff0a8") if a < 9.0 else P.GOLD)
	# 활 (오른쪽으로 불룩) + 시위
	var bow: Array[Vector2i] = []
	for k in 41:
		var t: float = deg_to_rad(-80.0 + k * 4.0)
		bow.append(Vector2i(int(14.0 + cos(t) * 11.0), int(20.0 + sin(t) * 14.5)))
	p.vline(15, 6, 28, P.OUT); p.vline(17, 6, 28, P.OUT)
	for q: Vector2i in bow:
		p.rect(q.x - 1, q.y - 1, 4, 4, P.OUT)
	p.vline(16, 6, 28, P.WHITE)
	for q: Vector2i in bow:
		p.rect(q.x, q.y, 2, 2, P.WOOD[0])
	p.rect(24, 17, 2, 7, P.RED[0])                       # 손잡이 감은 천
	# 화살 (오른쪽을 겨눔)
	p.rect(4, 18, 24, 4, P.OUT); p.rect(4, 19, 23, 2, P.THATCH[0])
	p.poly([Vector2(25, 15), Vector2(32, 20), Vector2(25, 25)], P.OUT); p.poly([Vector2(26, 17), Vector2(31, 20), Vector2(26, 23)], BLADE[0])
	p.rect(2, 16, 6, 8, P.OUT); p.rect(3, 17, 5, 2, P.RED[0]); p.rect(3, 21, 5, 2, P.RED[0]); p.rect(3, 19, 5, 2, P.THATCH[0])
	return p


# 칼 한 자루 (세로): 끝이 위(up) 또는 아래
func _blade_down(p, cx: int, top: int, tip: int, hot: Array) -> void:
	p.rect(cx - 3, top, 7, tip - top - 3, P.OUT)
	p.rect(cx - 2, top, 5, tip - top - 4, hot[1]); p.rect(cx - 2, top, 2, tip - top - 4, hot[0]); p.rect(cx + 2, top, 1, tip - top - 4, hot[2])


# 담금질: 벌겋게 단 칼을 물통에 넣음 + 김
func r_temper():
	var p = icon()
	p.circle(6, 13, 3.2, P.SMOKE[0]); p.circle(8, 8, 2.4, P.SMOKE[0]); p.circle(26, 12, 3.4, P.SMOKE[0]); p.circle(24, 6, 2.6, P.SMOKE[0])
	# 칼 (손잡이가 위)
	p.rect(14, 1, 5, 3, P.GOLD); p.rect(15, 4, 3, 5, P.RED[2]); p.rect(15, 5, 3, 1, P.RED[0]); p.rect(10, 9, 13, 3, P.GOLD); p.rect(10, 11, 13, 1, P.THATCH[2])
	_blade_down(p, 16, 12, 30, [Color("fff0a0"), Color("ff8a2e"), Color("d23a2a")])
	# 통
	p.rect(4, 21, 24, 14, P.WOOD[1]); p.rect(4, 21, 4, 14, P.WOOD[0]); p.rect(24, 21, 4, 14, P.WOOD[2])
	for i in [11, 16, 21]:
		p.vline(i, 21, 14, P.WOOD[2])
	p.rect(4, 26, 24, 2, P.DSTONE[1]); p.rect(4, 32, 24, 2, P.DSTONE[1])
	p.circle(16, 21, 12, P.WOOD[2], 4); p.circle(16, 21, 10.5, P.WATER[1], 3); p.circle(16, 20, 7, P.WATER[0], 1.4)
	_blade_down(p, 16, 12, 25, [Color("fff0a0"), Color("ff8a2e"), Color("d23a2a")])
	return p


# 강철 단조: 모루 + 엇갈린 강철 칼 둘
func r_steel_forge():
	var p = icon()
	for m: int in [1, -1]:
		var x0: int = 16 - 12 * m
		p.n_line(x0 - 2, 2, 16 + 8 * m - 2, 22, P.OUT, 6)
		p.n_line(x0 - 1, 3, 16 + 8 * m - 1, 23, BLADE[1], 4)
		p.n_line(x0 - 1, 3, 16 + 8 * m - 1, 23, BLADE[0], 2)
	# 모루
	p.rect(2, 20, 28, 1, P.OUT)
	p.rect(5, 21, 25, 6, P.DSTONE[1]); p.rect(5, 21, 25, 2, P.STONE[0]); p.poly([Vector2(1, 21), Vector2(6, 21), Vector2(6, 27), Vector2(4, 26)], P.STONE[1])
	p.rect(11, 27, 13, 4, P.DSTONE[2]); p.rect(12, 27, 3, 4, P.DSTONE[1])
	p.rect(7, 31, 21, 4, P.DSTONE[1]); p.rect(7, 31, 21, 1, P.STONE[0])
	for q: Vector2i in [Vector2i(15, 16), Vector2i(8, 17), Vector2i(23, 16)]:   # 불똥
		p.rect(q.x, q.y, 2, 2, P.LIT); p.px(q.x + 2, q.y - 1, P.LIT2)
	return p


# 속성 새김: 새긴 글자가 불 · 은 · 어둠으로 빛나는 칼
func r_rune_etch():
	var p = icon()
	p.poly([Vector2(16, 0), Vector2(22, 6), Vector2(22, 24), Vector2(10, 24), Vector2(10, 6)], P.OUT)
	p.poly([Vector2(16, 1), Vector2(21, 7), Vector2(21, 24), Vector2(11, 24), Vector2(11, 7)], BLADE[1])
	p.poly([Vector2(16, 1), Vector2(16, 24), Vector2(11, 24), Vector2(11, 7)], BLADE[0].lerp(BLADE[1], 0.35))
	var gems: Array = [[Color("ff5a2e"), Color("ffd75e")], [Color("7f9ac8"), Color("ffffff")], [Color("6a2fc0"), Color("d59cff")]]
	for k in 3:
		var y: int = 5 + k * 6
		p.poly([Vector2(16, y), Vector2(19.5, y + 2.5), Vector2(16, y + 5.5), Vector2(12.5, y + 2.5)], gems[k][0])
		p.rect(15, y + 1, 2, 3, gems[k][1])
		for s: int in [-1, 1]:   # 옆으로 번지는 빛
			p.rect(16 + s * 9 - 1, y + 1, 2, 2, gems[k][0]); p.px(16 + s * 13, y + 2, gems[k][1])
	p.rect(7, 24, 18, 3, P.GOLD); p.rect(7, 26, 18, 1, P.THATCH[2])
	p.rect(14, 27, 4, 6, P.PURPLE[2]); p.rect(14, 29, 4, 1, P.PURPLE[0]); p.rect(14, 31, 4, 1, P.PURPLE[0])
	p.rect(13, 33, 6, 3, P.GOLD)
	return p
