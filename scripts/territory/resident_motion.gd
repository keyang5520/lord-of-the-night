class_name ResidentMotion
extends RefCounted
## 영지민의 움직이는 장면 (screens.md 「보는 방향」 · 「일하는 몸짓」): 걷기 · 달리기 8장, 숨쉬기, 기뻐하기, 도끼 · 곡괭이 · 망치 · 삽 · 물 주기 · 나르기 · 낚시.
## 지금 걷기 시트 (18×29, 4×3칸. 넷째 칸 = 팔 없는 몸)에서 머리 · 몸통 · 팔 · 신발을 떼어 새 장면을 그림. 시트 파일은 그대로.
## 웹으로 치면 스프라이트를 캔버스에 한 번 그려 두고 캐시에서 꺼내 쓰는 것. 장면마다 처음 쓸 때 한 번만 만듦.
## 좌표는 모두 영지민 그림 18×29의 칸 (왼쪽 위 = 0, 0). 기울기는 도 (0 = 위, 시계 방향).

## 한 장면 (초) · 숨쉬기 한 장면 (초). 모두 임시
const FRAME: float = 0.08
const BREATH_FRAME: float = 0.24
const BREATH: Array[int] = [0, 0, 0, 1, 1, 1, 0, 0]
## 몸짓마다 장면 수
const FRAMES: Dictionary = {"walk": 8, "run": 8, "joy": 8, "chop": 10, "pick": 10, "hammer": 20, "dig": 16, "water": 20, "carry": 8}

## 만들 때 쓰는 종이 크기 · 그림 (0, 0)이 놓이는 칸
const PAPER := Vector2i(80, 62)
const AT := Vector2i(32, 20)
const CELL := Rect2i(0, 0, 18, 29)

## 걷기 (W) · 달리기 (R): 몸 높이 · 발 앞뒤 · 발 들기. 반대쪽 발은 네 장 뒤
const WALK_BOB: Array[int] = [0, 1, 0, -1, 0, 1, 0, -1]
const WALK_X: Array[int] = [4, 3, 1, -1, -3, -3, 0, 3]
const WALK_LIFT: Array[int] = [0, 0, 0, 0, 0, 1, 2, 1]
const RUN_BOB: Array[int] = [0, 2, 0, -2, 0, 2, 0, -2]
const RUN_X: Array[int] = [5, 3, 0, -3, -5, -4, 0, 4]
const RUN_LIFT: Array[int] = [1, 0, 0, 0, 2, 3, 3, 2]
## 앞 · 뒤로 걸을 때 팔 높이 (같은 쪽 발과 반대)
const SWAY: Array[int] = [-1, -1, 0, 1, 1, 1, 0, -1]
## 기뻐하기: 웅크림 · 뛴 높이
const JOY_BOB: Array[int] = [0, 2, 0, 0, 0, 0, 2, 1]
const JOY_JUMP: Array[int] = [0, 0, 2, 5, 6, 4, 0, 0]
## 나르기: 몸 높이 · 짐이 한 박자 늦게 출렁임
const CARRY_BOB: Array[int] = [1, 2, 0, -1, 1, 2, 0, -1]
const CARRY_LAG: Array[int] = [0, 1, 2, 0, -1, 1, 2, 0]

## 도끼 · 곡괭이 [머리 밀림, 손, 기울기]. 빈 칸 = 내리침 · 맞음 (WorkMotion의 자세 그림). CROSS = 일감이 화면 오른쪽, FRONT = 왼쪽 (통째로 뒤집히므로 일감 쪽 손). 둘 다 캐릭터의 오른손
const CHOP_CROSS: Array = [[Vector2(0, 0), Vector2(-3, 20), 4.0], [Vector2(-1, -1), Vector2(-5, 16), 2.0], [Vector2(-3, 0), Vector2(-7, 18), -42.0], [Vector2(-4, 1), Vector2(-8, 21), -86.0], [Vector2(-4, 2), Vector2(-8, 22), -98.0], [Vector2(-1, -1), Vector2(16, 16), 42.0], [], [], [], [Vector2(1, 0), Vector2(10, 9), 58.0]]
const CHOP_FRONT: Array = [[Vector2(0, 0), Vector2(18, 20), 20.0], [Vector2(-1, -1), Vector2(18, 16), 24.0], [Vector2(-2, 0), Vector2(19, 11), 4.0], [Vector2(-3, 1), Vector2(18, 7), -34.0], [Vector2(-3, 2), Vector2(18, 7), -48.0], [Vector2(0, -1), Vector2(18, 14), 40.0], [], [], [], [Vector2(1, 0), Vector2(18, 15), 52.0]]
## 망치를 휘두르기 전 (0 ~ 14): 몸 앞을 낮게 쓸며 뒤로 → 버팀 → 머리 위
const HAMMER_LOW_CROSS: Array = [[], [Vector2(14, 21), 104.0], [Vector2(9, 21), 142.0], [Vector2(3, 21), 214.0], [Vector2(-3, 21), 256.0]]
const HAMMER_LOW_FRONT: Array = [[], [Vector2(18, 21), 104.0], [Vector2(17, 22), 128.0], [Vector2(18, 20), 84.0], [Vector2(19, 15), 40.0]]
const HAMMER_LEAN: Array[Vector2] = [Vector2(-2, 0), Vector2(-3, 1), Vector2(-4, 2), Vector2(-5, 2), Vector2(-5, 2), Vector2(-5, 2), Vector2(-4, 2)]
## 삽: 푹 꽂고 · 누르고 · 퍼 올려 · 흙을 어깨 너머로 (13장 + 쉼 3장)
const DIG_LEAN: Array[Vector2] = [Vector2(0, 0), Vector2(-1, -1), Vector2(0, -1), Vector2(2, 1), Vector2(2, 2), Vector2(1, 1), Vector2(0, 1), Vector2(-1, 0), Vector2(-3, -1), Vector2(-4, 0), Vector2(-4, 0), Vector2(-1, 0), Vector2(0, 0)]
const DIG_HAND: Array[Vector2] = [Vector2(14, 21), Vector2(13, 19), Vector2(15, 20), Vector2(16, 21), Vector2(16, 22), Vector2(15, 22), Vector2(15, 22), Vector2(16, 17), Vector2(16, 11), Vector2(14, 9), Vector2(14, 10), Vector2(15, 16), Vector2(14, 21)]
const DIG_TURN: Array[float] = [96.0, 88.0, 118.0, 128.0, 132.0, 128.0, 124.0, 38.0, 8.0, -10.0, -4.0, 48.0, 98.0]
const DIG_HEAP: Array[int] = [2, 3, 5, 5, 5]

const TOOLS: Dictionary = {
	"shovel": ["..lm..", ".lmmk.", "lmmmmk", "lmmmmk", "lmmmmk", ".mmkk.", "..wW..", "..wW..", "..wW..", "..wW..", "..wW..", "..wW..", "..wW.."],
	"hammer": [".llmmmk.", "lmmmmmkk", "mmmmmmkk", "mmmmmkkk", "...wW...", "...wW...", "...wW...", "...wW...", "...wW...", "...wW...", "...wW..."],
}
const SIDES: Array[Vector2i] = [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]
const BRUSH: Array[Vector2i] = [Vector2i.ZERO, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.ONE]

static var _shots: Dictionary = {}
static var _people: Dictionary = {}
static var _turned: Dictionary = {}
static var _arcs: Dictionary = {}
static var _flash: ImageTexture


# ── 꺼내 쓰기 ────────────────────────────────────────────

## 네 방향 시트 (18×29)가 있는 사람인가
static func has(tex: Texture2D) -> bool:
	var sheet: Texture2D = PixelArt.walk_sheet(tex)
	return sheet != null and Vector2i(PixelArt.walk_cell(sheet)) == CELL.size


## 그 몸짓의 몇 번째 장면 {"tex" 그림, "at" 영지민 그림 (0, 0)에서 어긋난 칸}. look = PixelArt.Look (걷기 · 달리기 · 숨쉬기만), cross = 일감이 화면 오른쪽 (도끼 · 망치만)
static func shot(tex: Texture2D, move: String, index: int, look: int = 0, cross: bool = true) -> Dictionary:
	var key: String = "%d:%s:%d:%d:%s" % [tex.get_instance_id(), move, index, look, cross]
	if not _shots.has(key):
		_shots[key] = _trim(_make(_person(tex), move, index, look, cross))
	return _shots[key]


## 낚시 자세: 몸 쏠림 · 손 자리 (옆모습)
static func rod_shot(tex: Texture2D, lean: Vector2, hand: Vector2) -> Dictionary:
	var key: String = "%d:rod:%s:%s" % [tex.get_instance_id(), lean, hand]
	if not _shots.has(key):
		var who: Dictionary = _person(tex)
		var img: Image = _paper()
		_body(img, who.side, lean)
		_arm(img, who, Vector2(7 + lean.x, 19 + lean.y), hand)
		_shots[key] = _trim(img)
	return _shots[key]


## 맞는 순간의 노란 번쩍 (가운데 = 그림 가운데)
static func flash() -> ImageTexture:
	if _flash == null:
		var img: Image = Image.create_empty(23, 23, false, Image.FORMAT_RGBA8)
		for i in 8:
			var d: Vector2 = Vector2.RIGHT.rotated(TAU * i / 8.0 + 0.2)
			var far: int = 10 if i % 2 == 0 else 6
			for k in far:
				for w in (2 if k * 2 < far else 1):
					img.set_pixel(roundi(11 + d.x * k) + w, roundi(11 + d.y * k), Color("fff6c8") if k < 4 else Color("ffd23b"))
		_flash = ImageTexture.create_from_image(img)
	return _flash


# ── 사람 떼어 내기 ───────────────────────────────────────

## 한 사람의 조각: cells 시트 칸 [Look][칸], front 팔 없는 앞모습, side 팔 없는 옆모습, 색, dress 치마인가
static func _person(tex: Texture2D) -> Dictionary:
	if _people.has(tex):
		return _people[tex]
	var sheet: Image = (PixelArt.walk_sheet(tex) as Texture2D).get_image().duplicate()
	if sheet.is_compressed():
		sheet.decompress()
	sheet.convert(Image.FORMAT_RGBA8)
	var cells: Array = []
	for look in PixelArt.WALK_ROWS:
		var row: Array[Image] = []
		for i in PixelArt.WALK_COLS:
			row.append(sheet.get_region(Rect2i(Vector2i(i, look) * CELL.size, CELL.size)))
		cells.append(row)
	var front: Image = cells[PixelArt.Look.DOWN][0]
	var side: Image = cells[PixelArt.Look.SIDE][3]
	var hem: int = 0
	for x in CELL.size.x:
		hem += 1 if side.get_pixel(x, 26).a > 0.0 else 0
	var who: Dictionary = {"tex": tex, "cells": cells, "front": cells[PixelArt.Look.DOWN][3], "side": side, "dress": hem > 9, "skin": front.get_pixel(2, 21), "sleeve": front.get_pixel(14, 19),
		"leg": side.get_pixel(6, 25), "shoe": side.get_pixel(6, 27)}
	_people[tex] = who
	return who


# ── 그리기 도구 ──────────────────────────────────────────

static func _paper() -> Image:
	return Image.create_empty(PAPER.x, PAPER.y, false, Image.FORMAT_RGBA8)


static func _dot(img: Image, x: float, y: float, c: Color) -> void:
	var p: Vector2i = Vector2i(floori(x), floori(y)) + AT
	if Rect2i(Vector2i.ZERO, PAPER).has_point(p):
		img.set_pixelv(p, c)


static func _box(img: Image, x: float, y: float, w: int, h: int, c: Color) -> void:
	for j in h:
		for i in w:
			_dot(img, x + i, y + j, c)


## 빈 데를 잘라 냄
static func _trim(img: Image) -> Dictionary:
	var used: Rect2i = img.get_used_rect()
	return {"tex": ImageTexture.create_from_image(img.get_region(used)), "at": used.position - AT}


## 점들 {칸: 색} + 검은 테두리
static func _part(img: Image, px: Dictionary) -> void:
	for p: Vector2i in px:
		for d: Vector2i in SIDES:
			if not px.has(p + d):
				_dot(img, p.x + d.x, p.y + d.y, WorkMotion.OUTL)
	for p: Vector2i in px:
		_dot(img, p.x, p.y, px[p])


static func _rows(img: Image, from: Image, top: int, bottom: int, shift: Vector2i) -> void:
	img.blend_rect(from, Rect2i(0, top, CELL.size.x, bottom - top), AT + Vector2i(0, top) + shift)


## 발을 붙인 채 머리와 몸이 lean만큼 옮겨 감
static func _body(img: Image, from: Image, lean: Vector2) -> void:
	for y in range(18, 29):
		var k: float = (28.0 - y) / 10.0
		var d := Vector2(roundf(lean.x * k), roundf(lean.y * k))
		for x in CELL.size.x:
			var c: Color = from.get_pixel(x, y)
			if c.a > 0.0:
				_dot(img, x + d.x, y + d.y, c)
				if lean.y < 0.0 and y < 27:
					_dot(img, x + d.x, y + 1 + d.y, c)
	_rows(img, from, 0, 18, Vector2i(lean))


static func _arm(img: Image, who: Dictionary, from: Vector2, hand: Vector2) -> void:
	var px: Dictionary = {}
	var sleeve: Color = who.sleeve
	var n: int = int(maxf(absf(hand.x - from.x), absf(hand.y - from.y))) + 1
	for i in n + 1:
		var p := Vector2i(from.lerp(hand, float(i) / n).round())
		for d: Vector2i in BRUSH:
			px[p + d] = sleeve if d != Vector2i.ONE else sleeve.darkened(0.3)
	for d: Vector2i in BRUSH:
		px[Vector2i(hand.round()) + d] = who.skin
	_part(img, px)


static func _fist(img: Image, who: Dictionary, hand: Vector2) -> void:
	for d: Vector2i in BRUSH:
		_dot(img, hand.x + d.x, hand.y + d.y, who.skin)


## 도구를 기울여 쥠 (hand = 손 2×2의 왼쪽 위)
static func _tool(img: Image, tool: String, hand: Vector2, deg: float) -> void:
	var key: String = "%s:%.1f" % [tool, deg]
	if not _turned.has(key):
		_turned[key] = _turn(tool, deg)
	var px: Dictionary = {}
	for p: Vector2i in _turned[key]:
		px[p + Vector2i(hand.floor())] = _turned[key][p]
	_part(img, px)


static func _turn(tool: String, deg: float) -> Dictionary:
	var own: bool = TOOLS.has(tool)
	var art: Array = TOOLS[tool] if own else WorkMotion.TOOL_ART[tool]
	var hold: float = (4.0 if tool == "hammer" else 3.0) if own else float(WorkMotion.TOOL_GRIP[tool]) + 1.0
	var grip := Vector2(hold, art.size() - 2.0)
	var colors: Dictionary = {"w": WorkMotion.WOOD[0], "W": WorkMotion.WOOD[2], "m": WorkMotion.METAL[1], "l": WorkMotion.METAL[0], "k": WorkMotion.METAL[2]}
	var out: Dictionary = {}
	for y in range(-18, 19):
		for x in range(-18, 19):
			var c := Vector2i((Vector2(x - 0.5, y - 0.5).rotated(-deg_to_rad(deg)) + grip).floor())
			if c.y < 0 or c.y >= art.size() or c.x < 0 or c.x >= String(art[c.y]).length():
				continue
			if String(art[c.y])[c.x] != ".":
				out[Vector2i(x, y)] = colors[String(art[c.y])[c.x]]
	return out


## 휘두른 반달 자국: 가운데 · 반지름 · 시작과 끝 기울기 · 굵기
static func _arc(img: Image, center: Vector2, far: float, from: float, to: float, thick: float) -> void:
	var key: String = "%s:%s:%s:%s" % [far, from, to, thick]
	if not _arcs.has(key):
		var px: Dictionary = {}
		var reach: int = ceili(far)
		for y in range(-reach, reach + 1):
			for x in range(-reach, reach + 1):
				var v := Vector2(x, y)
				var k: float = (rad_to_deg(atan2(v.x, -v.y)) - from) / (to - from)
				if k < 0.0 or k > 1.0:
					continue
				var w: float = thick * sin(minf(k * 1.15, 1.0) * PI * 0.5)
				var d: float = far - v.length()
				if d >= 0.0 and d < w:
					px[Vector2i(x, y)] = Color("fffdf0") if d < w * 0.55 else Color("dfe3f2") if d < w * 0.8 else Color("f8d068")
		_arcs[key] = px
	for p: Vector2i in _arcs[key]:
		_dot(img, center.x + p.x, center.y + p.y, _arcs[key][p])


# ── 장면 ─────────────────────────────────────────────────

static func _make(who: Dictionary, move: String, i: int, look: int, cross: bool) -> Image:
	var img: Image = _paper()
	match move:
		"walk", "run":
			if look == PixelArt.Look.SIDE:
				_stride(img, who, i, move == "run")
			else:
				_step(img, who, i, look, move == "run")
		"breath":
			_stand(img, (who.cells[look] as Array)[0], i, 0)
		"joy":
			_joy(img, who, i)
		"chop", "pick":
			_chop(img, who, move, i, cross)
		"hammer":
			_hammer(img, who, i, cross)
		"dig":
			_dig(img, who, i)
		"water":
			_water(img, who, i)
		"carry", "return":
			_carry(img, who, i, move == "carry")
	return img


## 옆모습 다리 하나 (fx = 발 앞뒤, lift = 든 높이)
static func _leg(img: Image, who: Dictionary, bob: int, fx: int, lift: int, far: bool) -> void:
	var leg: Color = who.leg
	var shoe: Color = who.shoe
	if far:
		leg = leg.darkened(0.3)
		shoe = shoe.darkened(0.3)
	var px: Dictionary = {}
	var foot: int = 27 - lift
	var hip: int = mini(23 + bob, foot - 2)
	var n: int = maxi(absi(fx), maxi(foot - 1 - hip, 1))
	for k in n + 1:
		var at := Vector2i(roundi(8 + fx * float(k) / n), roundi(hip + (foot - 1 - hip) * float(k) / n))
		for w in [-1, 0, 1]:
			if not who.dress or at.y >= 25:
				px[at + Vector2i(w, 0)] = shoe if who.dress else leg
	for w in [-1, 0, 1, 2]:
		px[Vector2i(8 + fx + w, foot)] = shoe
	_part(img, px)


## 옆으로 걷기 · 달리기에서 흔드는 팔
static func _side_arm(img: Image, who: Dictionary, bob: int, swing: int, lean: int, far: bool) -> void:
	var px: Dictionary = {}
	for k in 5:
		var at := Vector2i(roundi(8 + swing * k / 4.0) + lean, 19 + bob + k - (1 if absi(swing) >= 4 and k > 2 else 0))
		var c: Color = who.sleeve if k < 3 else who.skin
		for w in [0, 1]:
			px[at + Vector2i(w, 0)] = c.darkened(0.3) if far else c
	_part(img, px)


static func _stride(img: Image, who: Dictionary, i: int, run: bool) -> void:
	var j: int = (i + 4) % 8
	var bob: int = RUN_BOB[i] if run else WALK_BOB[i]
	var xs: Array[int] = RUN_X if run else WALK_X
	var lifts: Array[int] = RUN_LIFT if run else WALK_LIFT
	var air: int = 1 if run and bob == -2 else 0
	var lean: int = 1 if run else 0
	var swing: float = 1.0 if run else 0.8
	_side_arm(img, who, bob, -roundi(xs[j] * swing), lean, true)
	_leg(img, who, bob, xs[j], lifts[j] + air, true)
	_leg(img, who, bob, xs[i], lifts[i] + air, false)
	_rows(img, who.side, 18, 27 if who.dress else 24, Vector2i(lean, bob))
	_side_arm(img, who, bob, -roundi(xs[i] * swing), lean, false)
	_rows(img, who.side, 0, 18, Vector2i(lean, bob))


## 앞 · 뒤로 걷기 · 달리기: 발을 번갈아 들고 팔은 반대로
static func _step(img: Image, who: Dictionary, i: int, look: int, run: bool) -> void:
	var j: int = (i + 4) % 8
	var bob: int = RUN_BOB[i] if run else WALK_BOB[i]
	var lifts: Array[int] = RUN_LIFT if run else WALK_LIFT
	var air: int = 1 if run and bob == -2 else 0
	var bare: Image = (who.cells[look] as Array)[3]
	var still: Image = (who.cells[look] as Array)[0]
	for left: bool in [true, false]:
		var n: int = i if left else j
		_hang(img, still, bare, left, bob + SWAY[n] * (2 if run else 1))
	var cut: int = 26 if who.dress else 24
	for left: bool in [true, false]:
		var lift: int = lifts[i if left else j] + air
		img.blend_rect(bare, Rect2i(0 if left else 9, cut, 9, 29 - cut), AT + Vector2i(0 if left else 9, cut - lift))
	if bob < 0:  # 몸이 뜰 때 다리와 벌어진 틈을 메움
		_rows(img, bare, cut - 2, cut, Vector2i.ZERO)
	_rows(img, bare, 0, 27 if who.dress else cut, Vector2i(0, bob))


## 늘어뜨린 팔 하나 (서 있는 그림과 팔 없는 그림의 차이)를 dy만큼 옮겨 그림
static func _hang(img: Image, still: Image, bare: Image, left: bool, dy: int) -> void:
	var px: Dictionary = {}
	for y in range(18, 23):
		for x in (range(0, 4) if left else range(14, 18)):
			var c: Color = still.get_pixel(x, y)
			if c.a > 0.0 and c != bare.get_pixel(x, y) and not c.is_equal_approx(WorkMotion.OUTL):
				px[Vector2i(x, y + dy)] = c
	_part(img, px)


## 서 있는 그림을 눌러 내림 (down 도트) · 띄움 (jump)
static func _stand(img: Image, from: Image, down: int, jump: int) -> void:
	_rows(img, from, 23 + down, 29, Vector2i(0, -jump))
	_rows(img, from, 0, 23, Vector2i(0, down - jump))


static func _joy(img: Image, who: Dictionary, i: int) -> void:
	var down: int = JOY_BOB[i]
	var jump: int = JOY_JUMP[i]
	if jump == 0:
		_stand(img, (who.cells[PixelArt.Look.DOWN] as Array)[0], down, 0)
		return
	for left: bool in [true, false]:  # 번쩍 든 두 팔
		var px: Dictionary = {}
		for k in 7:
			var x: int = -k / 3 if left else 17 + k / 3
			for w in [0, 1 if left else -1]:
				px[Vector2i(x + w, 20 + down - jump - k)] = who.sleeve if k < 4 else who.skin
		_part(img, px)
	_stand(img, who.front, down, jump)


## 내리침 · 맞음: WorkMotion의 자세 그림을 그대로
static func _pose(img: Image, who: Dictionary, tool: String, stage: String, cross: bool, dx: int = 0) -> void:
	var pose: Image = WorkMotion.pose_picture(WorkMotion.body_of(who.tex), tool, stage, cross).get_image()
	img.blend_rect(pose, Rect2i(Vector2i.ZERO, pose.get_size()), AT - WorkMotion.POSE_AT + Vector2i(dx, 0))


## 빈손 (일하지 않는 팔)
static func _free_arm(img: Image, who: Dictionary, lean: Vector2, cross: bool) -> void:
	if cross:
		_arm(img, who, Vector2(13 + lean.x, 19 + lean.y), Vector2(17 + lean.x, 21 + lean.y))
	else:
		_arm(img, who, Vector2(3 + lean.x, 19 + lean.y), Vector2(-1 + lean.x, 21 + lean.y))


static func _tool_arm(img: Image, who: Dictionary, lean: Vector2, hand: Vector2, cross: bool) -> void:
	_arm(img, who, Vector2((2.0 if cross else 13.0) + lean.x, 19 + lean.y), hand)


## 도끼 · 곡괭이: 들기 → 뒤로 젖힘 → 버팀 → 반달 → 맞음 → 돌아옴
static func _chop(img: Image, who: Dictionary, kind: String, i: int, cross: bool) -> void:
	var tool: String = WorkMotion.SWING[kind][0]
	var row: Array = (CHOP_CROSS if cross else CHOP_FRONT)[i]
	if row.is_empty():
		if i == 6:
			_arc(img, Vector2(10, 17), 26, 16, 78, 9)
		_pose(img, who, tool, "strike" if i == 6 else "hit", cross, 1 if i < 8 else 0)
		return
	var lean: Vector2 = row[0]
	var hand: Vector2 = row[1]
	if i == 5:  # 반달은 옆 사람을 안 가리게 머리 위부터
		_arc(img, Vector2(8, 18), 28, -32, 52, 13)
	if i < 5:
		_tool(img, tool, hand, row[2])
	if i < 5 and not cross:
		_tool_arm(img, who, lean, hand, cross)  # 머리 옆으로 든 팔은 머리 뒤
	_body(img, who.front, lean)
	if i == 9 and cross:
		_arc(img, Vector2(12, 14), 20, 66, 112, 5)
		_arm(img, who, Vector2(2 + lean.x, 20), Vector2(1, 16))
		_tool(img, tool, Vector2(-1, 14), -14)
		_fist(img, who, Vector2(-1, 14))
	elif i >= 5:
		_tool_arm(img, who, lean, hand, cross)
		_tool(img, tool, hand, row[2])
		_fist(img, who, hand)
	elif cross:
		_tool_arm(img, who, lean, hand, cross)
	else:
		_fist(img, who, hand)
	if i != 5:
		_free_arm(img, who, lean, cross)


## 망치: 몸 앞을 낮게 쓸며 뒤로 → 버팀 → 머리 위 → 내리침 → 잠깐 멈춤
static func _hammer(img: Image, who: Dictionary, i: int, cross: bool) -> void:
	if i >= 15 or i == 0:
		if i == 15:
			_arc(img, Vector2(10, 17), 27, 10, 76, 10)
		_pose(img, who, "hammer", "strike" if i == 15 else "hit", cross)
		return
	if i < 5:
		var low: Array = (HAMMER_LOW_CROSS if cross else HAMMER_LOW_FRONT)[i]
		var hand: Vector2 = low[0]
		_body(img, who.front, Vector2(0, 1))
		if cross:
			for k in 16:
				for w in 1 + k / 4:
					_dot(img, hand.x + 4 + k, 24 + w, Color("fffdf0") if w < 2 else Color("dfe3f2"))
		_arm(img, who, Vector2(4 if cross else 13, 20), hand)
		_tool(img, "hammer", hand, low[1])
		_fist(img, who, hand)
		return
	if i < 12:
		var lean: Vector2 = HAMMER_LEAN[i - 5]
		if cross:
			var hand := Vector2(-7, 20 + (1 if i % 2 == 0 else 0))
			_tool(img, "hammer", hand, -92.0 - (i - 5) * 3)
			_body(img, who.front, lean)
			_tool_arm(img, who, lean, hand, true)
		else:
			var hand := Vector2(18, 8 + (1 if i % 2 == 0 else 0))
			_tool(img, "hammer", hand, -20.0 - (i - 5) * 3)
			_tool_arm(img, who, lean, hand, false)
			_body(img, who.front, lean)
			_fist(img, who, hand)
		_free_arm(img, who, lean, cross)
		return
	# 12 · 13 · 14: 머리 위로 넘겨 내려옴
	var over: Array = ([[Vector2(-3, 0), Vector2(-6, 14), -42.0], [Vector2(0, -2), Vector2(-2, 9), 6.0], [Vector2(2, -1), Vector2(16, 16), 46.0]] if cross
		else [[Vector2(-2, 0), Vector2(18, 7), -24.0], [Vector2(0, -2), Vector2(18, 6), 4.0], [Vector2(2, -1), Vector2(19, 14), 46.0]])[i - 12]
	var to: Vector2 = over[0]
	if i == 14:
		_arc(img, Vector2(8, 17), 28, -32, 54, 12)
	elif i == 13 and cross:
		_arc(img, Vector2(4, 14), 25, -38, -8, 6)
	if i == 12 or not cross and i == 13:
		_tool(img, "hammer", over[1], over[2])
		if not cross:
			_tool_arm(img, who, to, over[1], false)
	_body(img, who.front, to)
	if i == 14 or cross:
		_arm(img, who, Vector2((6.0 if i == 14 else 2.0 + to.x) if cross else 13.0 + to.x, 19 + to.y), over[1])
	if i == 14 or i == 13 and cross:
		_tool(img, "hammer", over[1], over[2])
	if i >= 13 or not cross:
		_fist(img, who, over[1])
	if i < 14:
		_free_arm(img, who, to, cross)


static func _dig(img: Image, who: Dictionary, i: int) -> void:
	var f: int = mini(i, 12)
	if f >= 3 and f < 8:  # 흙더미 (쌓였다 사라짐)
		var m: int = DIG_HEAP[f - 3]
		for q in m + 1:
			_box(img, 26 - m + q, 29 - q, (m - q) * 2 + 4, 1, WorkMotion.OUTL)
		for q in m:
			_box(img, 27 - m + q, 29 - q, (m - q) * 2 + 2, 1, WorkMotion.DIRT[1] if q < m - 1 else WorkMotion.DIRT[0])
	else:
		_box(img, 24, 30, 7, 2, WorkMotion.OUTL)
	var lean: Vector2 = DIG_LEAN[f]
	var hand: Vector2 = DIG_HAND[f]
	_body(img, who.front, lean)
	if f == 7:
		_arc(img, Vector2(14, 18), 18, 24, 100, 7)
	elif f == 11:
		_arc(img, Vector2(14, 16), 18, 0, 52, 6)
	_arm(img, who, Vector2(4 + lean.x, 20 + lean.y), Vector2(clampf(hand.x - 5, 6, 10), maxf(hand.y + 2, 21)) if f < 7 or f > 10 else Vector2(8 + lean.x, 22))
	_tool(img, "shovel", hand, DIG_TURN[f])
	_arm(img, who, Vector2(13 + lean.x, 19 + lean.y), hand)
	if f < 7 or i >= 13:
		return
	var k: float = (f - 7) / 5.0  # 어깨 너머로 날아가는 흙덩이
	var c: Vector2 = (Vector2(26, 2).lerp(Vector2(-9, 11), k) - Vector2(0, sin(k * PI) * 16)).round()
	if f == 7:
		c = Vector2(27, 4)
	elif f == 8:
		c = Vector2(19, -7)
	for d: Array in [[-3, -1, 7, 4, WorkMotion.OUTL], [-2, -2, 5, 6, WorkMotion.OUTL], [-2, -1, 5, 4, WorkMotion.DIRT[1]], [-1, -1, 2, 1, WorkMotion.DIRT[0]]]:
		_box(img, c.x + d[0], c.y + d[1], d[2], d[3], d[4])
	for n in 3:
		_box(img, c.x + 6 + n * 4, c.y + [3, -2, 5][n], 2, 2, WorkMotion.DIRT[n % 2])


## 물 주기: 굵은 물줄기가 이랑을 왔다 갔다
static func _water(img: Image, who: Dictionary, i: int) -> void:
	var ph: float = i / 20.0
	var sweep: float = sin(ph * TAU)
	var lean := Vector2(roundf(1 + sweep), 1 if int(ph * 4) % 2 == 0 else 0)
	_body(img, who.front, lean)
	var hand := Vector2(14 + lean.x, 19 + lean.y)
	var blues: Array[Color] = [Color("2f7fd0"), Color("2f9be8"), Color("56c0f0"), Color("8fe4ff"), Color("e4fbff")]
	for k in 26:
		var q: float = k / 25.0
		for j in 4:
			_dot(img, roundf(hand.x + 9 + q * (2 + sweep * 3)) + j - 1, hand.y + q * q * 9, blues[clampi(j + (1 if (k + i * 2) % 6 < 2 else 0) + (1 if k > 18 else 0), 0, 4)])
	for n in 6:
		var k: float = fmod(ph * 3 + n / 6.0, 1.0)
		_dot(img, hand.x + 11 + sweep * 3 + (n - 2.5) * 2.4 * k, 29 - sin(k * PI) * 5, Color("bdf0ff"))
	_arm(img, who, Vector2(3 + lean.x, 20 + lean.y), Vector2(11 + lean.x, 21 + lean.y))
	_box(img, hand.x - 1, hand.y, 8, 7, WorkMotion.OUTL)  # 물뿌리개
	_box(img, hand.x, hand.y + 1, 6, 5, Color("5884b2"))
	_box(img, hand.x, hand.y + 1, 6, 1, Color("8fb6dc"))
	for n in 4:
		_dot(img, hand.x + 6 + n, hand.y + 4 - n, Color("3d5f88"))
		_dot(img, hand.x + 6 + n, hand.y + 3 - n, WorkMotion.OUTL)
	_arm(img, who, Vector2(13 + lean.x, 19 + lean.y), hand - Vector2(0, 1))


## 나르기: 짐을 머리 위로 들고 종종걸음 (짐은 WorkMotion이 그 위에). up = false면 빈손으로 돌아옴
static func _carry(img: Image, who: Dictionary, i: int, up: bool) -> void:
	if not up:
		_stride(img, who, i, false)
		return
	var j: int = (i + 4) % 8
	var bob: int = CARRY_BOB[i]
	_leg(img, who, bob, WALK_X[j], WALK_LIFT[j], true)
	_leg(img, who, bob, WALK_X[i], WALK_LIFT[i], false)
	_arm(img, who, Vector2(0, 15 + bob), Vector2(-2, 7 + bob))
	_arm(img, who, Vector2(15, 15 + bob), Vector2(17, 7 + bob))
	_rows(img, who.side, 0, 27 if who.dress else 24, Vector2i(0, bob))
