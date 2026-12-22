class_name WorkMotion
extends RefCounted
## 건물에서 일하는 모습 (C-179): 영지민 그림은 그대로 두고 팔만 일하는 자세로 + 도트 도구 · 소품 · 효과.
## 쌓이는 그림 = 창고 양 · 생산 때 머리 위 +n · 누가 일할 때만 건물 움직임 (연기 · 불빛 · 날개 · 물레).
## 그림 좌표는 「그림 픽셀」(영지민 16×32 그림의 왼쪽 위 = 0,0 · 발 = 8,31). 화면 배율 u = 칸 크기 / 16.
## 영지 화면의 사람 층 (TerritoryScene.PeopleLayer)이 매 프레임 부름. 상태는 시간으로만 정함 (입자도 박자에서 계산).

## 건물 → 몸짓
const KIND: Dictionary = {
	"lumber_yard": "chop", "quarry": "pick", "mine": "pick", "smithy": "hammer", "carpenter": "hammer",
	"farm": "hoe", "garden": "hoe", "military": "spar", "fishing_hut": "rod", "canteen": "stir", "smokehouse": "fan",
	"alchemy_lab": "flask", "bakery": "knead", "sawmill": "saw", "mana_grinder": "grind", "herb_hut": "pestle",
	"smelter": "pump", "brick_kiln": "carry", "mill": "carry", "forager_hut": "reach", "hunting_lodge": "rack",
	"tax_office": "desk", "school": "book", "hospital": "hold", "tavern": "wipe", "mana_plant": "raise",
}
## 여러 명이 일하는 건물: 자리(왼쪽부터)마다 다른 일 (C-179, 사용자 「다른 일」). 자리가 표보다 많으면 처음부터 다시
const SLOT_KIND: Dictionary = {
	"canteen": ["stir", "serve", "wash"], "farm": ["hoe", "reap", "water"], "garden": ["hoe", "water"],
	"lumber_yard": ["chop", "carry"], "quarry": ["pick", "carry"], "mine": ["pick", "cart"], "forager_hut": ["reach", "carry"],
	"smelter": ["pump", "carry"], "mana_grinder": ["grind", "carry"], "alchemy_lab": ["flask", "pestle"], "bakery": ["knead", "peel"],
}
## 나르는 것의 색 (건물마다)
const CARRY_ITEM: Dictionary = {
	"brick_kiln": Color("c84a3a"), "mill": Color("ead6b0"), "lumber_yard": Color("935a30"), "quarry": Color("aaa08f"),
	"forager_hut": Color("d8403a"), "smelter": Color("aab0bc"), "mana_grinder": Color("5fa8e8"),
}
## 칸 밖 일 (Logistics.action의 act) → 몸짓 (소품 없음)
const ACT_KIND: Dictionary = {"chop": "chop", "dig": "pick", "build": "hammer", "reap": "hoe"}
## 몸짓 한 번 길이 (초)
const PERIOD: Dictionary = {
	"chop": 1.5, "pick": 1.6, "hammer": 0.8, "hoe": 1.3, "spar": 1.0, "rod": 7.0, "stir": 1.6, "fan": 0.7, "flask": 1.2,
	"knead": 1.4, "saw": 0.9, "grind": 1.2, "pestle": 0.7, "pump": 1.4, "carry": 4.0, "reach": 2.4, "rack": 3.0,
	"desk": 3.0, "book": 4.0, "hold": 2.6, "wipe": 1.4, "raise": 2.4,
	"reap": 1.1, "serve": 3.0, "wash": 1.2, "water": 2.0, "peel": 2.6, "cart": 3.6,
}
## 내리치는 몸짓: 도구 · 맞는 높이 (그림 픽셀 y)
const SWING: Dictionary = {"chop": ["axe", 25], "pick": ["pick", 27], "hammer": ["hammer", 28], "hoe": ["hoe", 33], "spar": ["sword", 24], "reap": ["sickle", 29]}
## 쌓이는 그림: 건물 → 자원 (Logistics.produce_res와 같은 이름)
const PILE_RES: Dictionary = {
	"lumber_yard": "wood", "quarry": "stone", "mine": "ore", "sawmill": "plank", "brick_kiln": "brick", "smelter": "steel",
	"farm": "grain", "mill": "flour", "fishing_hut": "fish", "hunting_lodge": "meat", "smokehouse": "smoked",
	"forager_hut": "fruit", "mana_grinder": "mana_stone", "alchemy_lab": "arcane_ink",
}
## 더미 한 덩이 색 [밝음, 가운데, 어두움] · 모양 (log 통나무 · lump 덩이 · board 판자 · sack 자루 · bottle 병)
const PILE_LOOK: Dictionary = {
	"wood": ["log", Color("e6c08a"), Color("935a30"), Color("643b20")], "stone": ["lump", Color("d6cdbb"), Color("aaa08f"), Color("776f63")],
	"ore": ["lump", Color("c98a5a"), Color("6e6470"), Color("47404d")], "plank": ["board", Color("f0c07e"), Color("c98c4e"), Color("87502b")],
	"brick": ["board", Color("ee8a66"), Color("c84a3a"), Color("8c2e2c")], "steel": ["board", Color("eef2f6"), Color("aab0bc"), Color("686c7a")],
	"grain": ["sack", Color("f6d777"), Color("dcae4a"), Color("a98334")], "flour": ["sack", Color("fdf6e2"), Color("ead6b0"), Color("c6aa82")],
	"fish": ["lump", Color("c8e6f5"), Color("6ea0c8"), Color("456e96")], "meat": ["lump", Color("f19a8a"), Color("c8504a"), Color("8c2e2c")],
	"smoked": ["lump", Color("c4854b"), Color("8a4e2a"), Color("5a3018")], "fruit": ["lump", Color("ff8a7a"), Color("d8403a"), Color("8c2420")],
	"mana_stone": ["lump", Color("bfe8ff"), Color("5fa8e8"), Color("3d6ec4")], "arcane_ink": ["bottle", Color("e0b8ff"), Color("9259b4"), Color("613a86")],
}
## +n 아이콘 그림 (icons/)
const RES_ICON: Dictionary = {
	"wood": "wood", "stone": "stone", "plank": "plank", "brick": "brick", "ore": "iron", "steel": "iron", "grain": "food", "flour": "food",
	"fish": "food", "meat": "meat", "smoked": "meat", "fruit": "food", "mana_stone": "mana_lantern", "arcane_ink": "powder", "hide": "hide",
	"herb": "herb", "food": "food",
}
## 누가 일할 때 건물이 움직이는 것: [종류, 그림 안 x 비율, y 비율 (건물 그림 기준), 크기(그림 픽셀)]
const BUILDING_FX: Dictionary = {
	"canteen": [["smoke", 0.57, 0.07, 1.0]], "bakery": [["smoke", 0.28, 0.06, 0.8], ["glow", 0.75, 0.84, 5.0]],
	"smelter": [["smoke", 0.69, 0.18, 1.2], ["glow", 0.69, 0.7, 5.0]], "brick_kiln": [["smoke", 0.44, 0.2, 1.0], ["glow", 0.44, 0.77, 6.0]],
	"smokehouse": [["smoke", 0.47, 0.38, 1.0]], "smithy": [["smoke", 0.2, 0.15, 1.0], ["glow", 0.77, 0.67, 8.0]],
	"alchemy_lab": [["bubble", 0.8, 0.76, 1.0], ["smoke_green", 0.56, 0.12, 0.8]], "mana_plant": [["pulse", 0.51, 0.18, 10.0]],
	"mana_grinder": [["spin", 0.73, 0.64, 9.0]], "sawmill": [["spin", 0.2, 0.66, 10.0]],
}
## 방앗간 날개 (지도 그림 mill_body.png엔 날개가 없음): 그림 안 중심 비율 · 날개 길이 (그림 픽셀)
const MILL_HUB: Vector2 = Vector2(0.5, 0.387)
const MILL_SAIL: float = 26.0

const OUTL := Color("3a2317")
const WOOD := [Color("e0a062"), Color("bb7a42"), Color("87502b")]
const LOG := [Color("e6c08a"), Color("935a30"), Color("643b20")]
const METAL := [Color("e8ecf2"), Color("aab0bc"), Color("686c7a")]
const STONE := [Color("d6cdbb"), Color("aaa08f"), Color("776f63")]
const SPARK := [Color("fff2a0"), Color("ffae3a"), Color("e8562c")]
const DIRT := [Color("e8b97f"), Color("cf975c"), Color("a06e40")]
const LEAF := [Color("94d454"), Color("62b03c"), Color("3d8a2d")]
const WHITE := Color("fdf6e2")
const RED := Color("d8403a")

static var _armless: Dictionary = {}
static var _pops: Array[Dictionary] = []
## 낚시찌 자리가 물인가 (아니면 찌 둘레에 작은 물웅덩이를 그림). draw_worker가 정함
static var _water: bool = true


# ── 무엇을 하나 ──────────────────────────────────────────

## 이 일(Logistics.action)의 몸짓 ("" = 이 파일이 안 그림 → 예전 몸짓)
static func kind_of(act: Dictionary, slot: int = 0) -> String:
	if act.is_empty():
		return ""
	if String(act.act) == "craft":
		var b_id: String = String(act.get("b", ""))
		var kinds: Array = SLOT_KIND.get(b_id, [])
		if not kinds.is_empty():
			return String(kinds[slot % kinds.size()])
		return String(KIND.get(b_id, ""))
	return String(ACT_KIND.get(String(act.act), ""))


## 이 사람이 건물 앞 자리에서 일하나 (소품 · 자리 · 쌓인 그림)
static func at_building(act: Dictionary) -> bool:
	return not act.is_empty() and String(act.act) == "craft" and act.has("uid") and KIND.has(String(act.get("b", "")))


## 몸짓 박자 0~1 (사람마다 어긋나게)
static func phase(kind: String, salt: int, time: float) -> float:
	return fmod(time / float(PERIOD.get(kind, 1.5)) + float(salt) * 0.137, 1.0)


## 낚시터 그림에서 잔교 끝 (건물 왼쪽 위 칸부터)
const PIER := Vector2(3.9, 3.35)


## 일하는 자리 (칸 좌표, 발): 문 앞 줄에 칸 수만큼 나란히. index = 그 건물 사람 중 몇 번째, count = 그 건물 사람 수
static func spot(t: TerritoryLogic, uid: int, index: int, count: int) -> Vector2:
	var b: Dictionary = t.by_uid(uid)
	if index < count and String(b.get("id", "")) == "fishing_hut":  # 낚시터 (C-191): 못 위 잔교 끝
		return Vector2(b.pos) + PIER - Vector2(1.1 * index, 0.0)
	var door: Vector2 = Vector2(t.logistics.door(uid)) + Vector2(0.5, 0.35)
	return door + Vector2((float(index) - float(count - 1) / 2.0) * 1.25, 0.0)


## 쌓인 더미 자리 (칸 좌표): 첫 자리 왼쪽
static func pile_spot(t: TerritoryLogic, uid: int, count: int) -> Vector2:
	return spot(t, uid, 0, maxi(count, 1)) + Vector2(-1.15, 0.0)


# ── 그리기 도구 (그림 픽셀 단위, draw_set_transform 안에서) ─────────

static func _px(ci: CanvasItem, x: float, y: float, c: Color) -> void:
	ci.draw_rect(Rect2(floorf(x), floorf(y), 1, 1), c)


static func _rect(ci: CanvasItem, x: float, y: float, w: float, h: float, c: Color) -> void:
	ci.draw_rect(Rect2(floorf(x), floorf(y), w, h), c)


static func _line(ci: CanvasItem, a: Vector2, b: Vector2, c: Color) -> void:
	var x0: int = roundi(a.x)
	var y0: int = roundi(a.y)
	var x1: int = roundi(b.x)
	var y1: int = roundi(b.y)
	var dx: int = absi(x1 - x0)
	var dy: int = -absi(y1 - y0)
	var sx: int = 1 if x0 < x1 else -1
	var sy: int = 1 if y0 < y1 else -1
	var err: int = dx + dy
	for i in 200:
		ci.draw_rect(Rect2(x0, y0, 1, 1), c)
		if x0 == x1 and y0 == y1:
			return
		var e2: int = 2 * err
		if e2 >= dy:
			err += dy
			x0 += sx
		if e2 <= dx:
			err += dx
			y0 += sy


## 발 자리 → 그림 픽셀 좌표계로 (끝나면 _end)
static func _begin(ci: CanvasItem, foot: Vector2, u: float) -> void:
	ci.draw_set_transform(foot - Vector2(8.0, 32.0) * u, 0.0, Vector2(u, u))


static func _end(ci: CanvasItem) -> void:
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


# ── 팔 없는 몸 (영지민 그림에서 옆으로 늘어뜨린 팔만 지움, 사람 그림마다 한 번) ─────

static func _body(tex: Texture2D) -> Dictionary:
	if _armless.has(tex):
		return _armless[tex]
	var img: Image = tex.get_image()
	if img == null:
		_armless[tex] = {}
		return {}
	img = img.duplicate()
	if img.is_compressed():
		img.decompress()
	img.convert(Image.FORMAT_RGBA8)
	var info: Dictionary = {"skin": img.get_pixel(2, 22), "sleeve": img.get_pixel(13, 17), "outline": img.get_pixel(1, 17)}
	for y in range(15, 24):
		for x: int in [0, 1, 2, 13, 14, 15]:
			img.set_pixel(x, y, Color(0, 0, 0, 0))
		img.set_pixel(3, y, info.outline)
		img.set_pixel(12, y, info.outline)
	info["tex"] = ImageTexture.create_from_image(img)
	_armless[tex] = info
	return info


## 어깨 → 팔꿈치 (머리 위면 바깥으로 굽힘) → 손
static func _arm(ci: CanvasItem, body: Dictionary, left: bool, hand: Vector2, dy: float) -> void:
	var out: float = -1.0 if left else 1.0
	var s := Vector2(3.0 if left else 12.0, 15.0 + dy)
	var e: Vector2
	if hand.y < 10.0:  # 머리 옆 바깥으로 크게 돌아 올라감 (얼굴을 안 가리게)
		e = Vector2(s.x + out * 3.0, 9.0 + dy)
	elif hand.y < 17.0:
		e = Vector2(s.x + out, hand.y + 2.0)
	else:
		e = Vector2(s.x, hand.y - 2.0)
	for seg: Array in [[s, e], [e, hand]]:
		_line(ci, seg[0] + Vector2(out, 0), seg[1] + Vector2(out, 0), body.outline)
		_line(ci, seg[0], seg[1], body.sleeve)
	_px(ci, hand.x, hand.y, body.skin)
	_px(ci, hand.x, hand.y + 1, body.skin)
	_px(ci, hand.x - out, hand.y, body.skin)


# ── 영지민 한 명 ──────────────────────────────────────────

## 일하는 사람 + 도구 + (건물 일이면) 소품 · 효과. foot = 화면 발 자리, u = 칸 크기 / 16
static func draw_worker(ci: CanvasItem, tex: Texture2D, foot: Vector2, u: float, act: Dictionary, salt: int, time: float, tint: Color, water: bool = true, slot: int = 0) -> void:
	_water = water
	var kind: String = kind_of(act, slot)
	var body: Dictionary = _body(tex) if tex != null else {}
	if body.is_empty():
		return
	var ph: float = phase(kind, salt, time)
	var prop: bool = at_building(act)
	var b_id: String = String(act.get("b", ""))
	_begin(ci, foot, u)
	if SWING.has(kind):
		_swing(ci, body, kind, b_id, ph, prop, tint)
	else:
		match kind:
			"rod": _k_rod(ci, body, ph, b_id, tint)
			"stir": _k_stir(ci, body, ph, b_id, tint)
			"fan": _k_fan(ci, body, ph, b_id, tint)
			"flask": _k_flask(ci, body, ph, b_id, tint)
			"knead": _k_knead(ci, body, ph, b_id, tint)
			"saw": _k_saw(ci, body, ph, b_id, tint)
			"grind": _k_grind(ci, body, ph, b_id, tint)
			"pestle": _k_pestle(ci, body, ph, b_id, tint)
			"pump": _k_pump(ci, body, ph, b_id, tint)
			"carry": _k_carry(ci, body, ph, b_id, tint)
			"reach": _k_reach(ci, body, ph, b_id, tint)
			"rack": _k_rack(ci, body, ph, b_id, tint)
			"desk": _k_desk(ci, body, ph, b_id, tint)
			"book": _k_book(ci, body, ph, b_id, tint)
			"hold": _k_hold(ci, body, ph, b_id, tint)
			"wipe": _k_wipe(ci, body, ph, b_id, tint)
			"raise": _k_raise(ci, body, ph, b_id, tint)
			"serve": _k_serve(ci, body, ph, b_id, tint)
			"wash": _k_wash(ci, body, ph, b_id, tint)
			"water": _k_water(ci, body, ph, b_id, tint)
			"peel": _k_peel(ci, body, ph, b_id, tint)
			"cart": _k_cart(ci, body, ph, b_id, tint)
	_end(ci)


## 몸 + 두 팔 (dy = 몸이 내려앉는 픽셀)
static func _person(ci: CanvasItem, body: Dictionary, l: Vector2, r: Vector2, tint: Color, dy: float = 0.0, dx: float = 0.0) -> void:
	ci.draw_texture_rect(body.tex, Rect2(dx, dy, 16, 32), false, tint)
	_arm(ci, body, true, l + Vector2(dx, 0), dy)
	_arm(ci, body, false, r + Vector2(dx, 0), dy)


## 내리치기 (도끼 · 곡괭이 · 망치 · 괭이 · 나무칼): 0~0.5 머리 위로 듦 → 0.6 내리침 (맞음) → 0.8 박힘 → 다시 듦
static func _swing(ci: CanvasItem, body: Dictionary, kind: String, b_id: String, ph: float, prop: bool, tint: Color) -> void:
	var tool: String = SWING[kind][0]
	var hit_y: float = float(SWING[kind][1])
	var stage: String = "up" if ph < 0.5 else "mid" if ph < 0.6 else "down" if ph < 0.82 else "mid"
	var hands: Dictionary = {"up": 1.0, "mid": 10.0, "down": 20.0}
	var hy: float = hands[stage]
	var dy: float = 1.0 if stage == "down" else 0.0
	var head_y: float = {"up": -9.0 if tool != "hammer" else -5.0, "mid": 2.0, "down": hit_y}[stage]
	if stage == "up":  # 도구 머리가 머리 뒤: 몸보다 먼저
		_tool(ci, tool, Vector2(7.5, 1.0), Vector2(7.5, head_y), true)
	_person(ci, body, Vector2(6, hy), Vector2(9, hy), tint, dy)
	var hit_k: float = (ph - 0.6) / 0.22 if ph >= 0.6 and ph < 0.82 else -1.0
	if prop:
		_swing_prop(ci, "farm_reap" if kind == "reap" else b_id, hit_k)
	if stage != "up":
		_tool(ci, tool, Vector2(7.5, hy + dy), Vector2(7.5, head_y + dy), false)
	if hit_k >= 0.0:
		var col: Color = {"chop": LOG[0], "pick": STONE[1], "hammer": SPARK[0], "hoe": DIRT[1], "spar": Color("f6d777"), "reap": Color("f6d777")}[kind]
		if b_id == "mine":
			col = Color("c98a5a")
		var n: int = 8 if kind == "hammer" else 5
		for i in n:
			var a: float = (float(i) / float(n - 1) - 0.5) * 2.6
			var p := Vector2(8.0 + sin(a) * 9.0 * hit_k, hit_y - 1.0 - cos(a) * 7.0 * hit_k + 9.0 * hit_k * hit_k)
			_px(ci, p.x, p.y, col if kind != "hammer" or hit_k < 0.4 else SPARK[1])
		if kind == "hammer" and hit_k < 0.2:  # 번쩍
			for i in range(-2, 3):
				_px(ci, 8 + i, hit_y - 2, SPARK[0])
				_px(ci, 8, hit_y - 2 + i, SPARK[0])


static func _tool(ci: CanvasItem, tool: String, hand: Vector2, head: Vector2, up: bool) -> void:
	_line(ci, hand, head, WOOD[1] if tool != "sword" else Color("c4854b"))
	var hx: float = floorf(head.x)
	var hy: float = floorf(head.y)
	match tool:
		"axe":
			if up:
				_rect(ci, hx - 1, hy - 2, 1, 6, OUTL)
				_rect(ci, hx, hy - 1, 4, 4, METAL[1])
				_rect(ci, hx + 3, hy - 1, 1, 4, METAL[0])
			else:
				_rect(ci, hx - 2, hy - 4, 6, 6, OUTL)
				_rect(ci, hx - 1, hy - 3, 4, 3, METAL[1])
				_rect(ci, hx - 1, hy, 4, 1, METAL[0])
		"pick":
			_rect(ci, hx - 4, hy - 1, 9, 3, OUTL)
			_rect(ci, hx - 3, hy, 7, 1, METAL[1])
			_px(ci, hx - 4, hy + (1 if not up else -1), METAL[2])
			_px(ci, hx + 4, hy + (1 if not up else -1), METAL[2])
		"hammer":
			_rect(ci, hx - 3, hy - 3, 7, 5, OUTL)
			_rect(ci, hx - 2, hy - 2, 5, 3, METAL[2])
			_rect(ci, hx - 2, hy - 2, 5, 1, METAL[1])
		"hoe":
			_rect(ci, hx - 1, hy - 1, 5, 3, OUTL)
			_rect(ci, hx, hy, 3, 1, METAL[1])
		"sword":
			_rect(ci, hx - 2, hy, 5, 1, Color("643b20"))
		"sickle":  # 앞으로 굽은 날
			_rect(ci, hx - 1, hy - 1, 4, 1, METAL[1])
			_px(ci, hx + 3, hy, METAL[1])
			_px(ci, hx + 3, hy + 1, METAL[0])


## 내리치는 몸짓의 소품 (사람 앞에): hit_k = 맞은 뒤 0~1 (아니면 -1)
static func _swing_prop(ci: CanvasItem, b_id: String, hit_k: float) -> void:
	match b_id:
		"lumber_yard":  # 그루터기 + 통나무 (맞으면 둘로 갈라져 벌어짐)
			_rect(ci, 2, 31, 12, 8, OUTL)
			_rect(ci, 3, 33, 10, 5, LOG[1])
			_rect(ci, 3, 32, 10, 2, LOG[0])
			_rect(ci, 5, 34, 1, 3, LOG[2])
			_rect(ci, 10, 34, 1, 3, LOG[2])
			if hit_k < 0.0:
				_rect(ci, 5, 24, 6, 9, OUTL)
				_rect(ci, 6, 25, 4, 8, LOG[1])
				_rect(ci, 6, 25, 4, 2, LOG[0])
				_rect(ci, 9, 27, 1, 5, LOG[2])
			else:
				var off: float = minf(hit_k * 5.0, 3.0)
				for x: float in [5.0 - off, 9.0 + off]:
					_rect(ci, x - 1, 25 + off, 4, 8 - off, OUTL)
					_rect(ci, x, 26 + off, 2, 6 - off, LOG[1])
					_px(ci, x, 26 + off, LOG[0])
		"quarry", "mine":  # 바위 (광산은 붉은 광석 줄)
			_rect(ci, 1, 27, 14, 10, OUTL)
			_rect(ci, 2, 28, 12, 8, STONE[1])
			_rect(ci, 3, 28, 9, 2, STONE[0])
			_rect(ci, 2, 34, 12, 2, STONE[2])
			if b_id == "mine":
				for p: Vector2 in [Vector2(5, 31), Vector2(9, 30), Vector2(11, 33)]:
					_rect(ci, p.x, p.y, 2, 1, Color("c98a5a"))
		"smithy":  # 모루 + 달군 쇠 (깜빡)
			_rect(ci, 1, 28, 14, 5, OUTL)
			_rect(ci, 2, 29, 12, 3, METAL[2])
			_rect(ci, 2, 29, 12, 1, METAL[1])
			_rect(ci, 4, 32, 8, 5, OUTL)
			_rect(ci, 5, 32, 6, 4, METAL[2])
			_rect(ci, 5, 28, 6, 1, SPARK[1] if hit_k >= 0.0 and hit_k < 0.5 else SPARK[2])
		"farm_reap":  # 다 자란 곡식 (맞으면 쓰러짐)
			_rect(ci, -2, 33, 20, 4, DIRT[2])
			for x in [0, 3, 6, 9, 12, 15]:
				var lean: float = 2.0 if hit_k >= 0.0 and absf(float(x) - 7.5) < 5.0 else 0.0
				_line(ci, Vector2(x, 33), Vector2(x + lean, 27 + lean * 0.5), Color("dcae4a"))
				_px(ci, x + lean, 26 + lean * 0.5, Color("f6d777"))
		"farm", "garden":  # 밭 이랑 + 싹
			_rect(ci, -2, 33, 20, 4, DIRT[2])
			_rect(ci, -2, 33, 20, 1, DIRT[1])
			for x in [0, 5, 10, 15]:
				_px(ci, x, 32, LEAF[1])
				_px(ci, x + 1, 31, LEAF[0])
		"military":  # 허수아비
			_rect(ci, 7, 22, 2, 15, WOOD[2])
			_rect(ci, 3, 25, 10, 2, WOOD[2])
			_rect(ci, 5, 20, 6, 6, OUTL)
			_rect(ci, 6, 21, 4, 4, Color("f6d777"))


# ── 그 밖의 몸짓 (_k_<종류>) ─────────────────────────────

## 낚시: 찌가 까딱 · 물결 → 0.72 입질 (찌가 잠김) → 0.82부터 낚아 올림 (물고기가 바구니로)
static func _k_rod(ci: CanvasItem, body: Dictionary, ph: float, _b: String, tint: Color) -> void:
	var bob := Vector2(30, 42)
	var reel: bool = ph >= 0.82
	var bite: bool = ph >= 0.72 and not reel
	var r_hand := Vector2(11, 14 if reel else 20)
	var tip := Vector2(18, -6) if reel else Vector2(26, 7 + (1 if bite and int(ph * 100) % 2 == 0 else 0))
	if not _water:  # 찌 자리가 물이 아니면 작은 물웅덩이
		ci.draw_colored_polygon(_ellipse(bob + Vector2(0, 2), 11.0, 4.5), Color("3d86c4"))
		ci.draw_colored_polygon(_ellipse(bob + Vector2(0, 2), 10.0, 3.5), Color("5fb9e3"))
		_rect(ci, bob.x - 6, bob.y + 1, 3, 1, Color("a8e8f6"))
	_rect(ci, -3, 26, 7, 6, OUTL)  # 바구니
	_rect(ci, -2, 27, 5, 4, WOOD[1])
	_rect(ci, -2, 27, 5, 1, WOOD[0])
	_person(ci, body, Vector2(9, r_hand.y + 2), r_hand, tint)
	_line(ci, r_hand, tip, LOG[2])
	var end: Vector2 = bob + Vector2(0, 2 if bite else (1 if int(ph * 40) % 2 == 0 else 0))
	if reel:
		var k: float = minf((ph - 0.82) / 0.12, 1.0)
		end = bob.lerp(Vector2(0, 26), k) - Vector2(0, sin(k * PI) * 22.0)
	_line(ci, tip, end - Vector2(0, 2), Color(0.94, 0.94, 0.94, 0.9))
	if not reel:
		_px(ci, end.x, end.y - 2, RED)
		_px(ci, end.x, end.y - 1, RED)
		_px(ci, end.x, end.y, WHITE)
		var rk: float = fmod(ph * 4.0, 1.0) if not bite else fmod(ph * 20.0, 1.0)
		var rr: float = 1.0 + rk * 6.0
		for i in 12:
			var a: float = TAU * float(i) / 12.0
			_px(ci, bob.x + cos(a) * rr * 1.6, bob.y + 2 + sin(a) * rr * 0.6, Color(0.86, 0.96, 1.0, 1.0 - rk))
	elif ph < 0.95:
		_rect(ci, end.x - 3, end.y, 6, 3, Color("6ea0c8"))
		_rect(ci, end.x - 2, end.y, 4, 1, Color("c8e6f5"))
		_px(ci, end.x + (3 if int(ph * 60) % 2 == 0 else -4), end.y + 1, Color("456e96"))


static func _ellipse(c: Vector2, rx: float, ry: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in 16:
		var a: float = TAU * float(i) / 16.0
		pts.append(c + Vector2(cos(a) * rx, sin(a) * ry))
	return pts


## 큰 솥을 국자로 저음 + 김
static func _k_stir(ci: CanvasItem, body: Dictionary, ph: float, _b: String, tint: Color) -> void:
	var a: float = ph * TAU
	var tip := Vector2(8 + cos(a) * 3.0, 27 + sin(a) * 1.0)
	var hand := Vector2(8 + cos(a) * 2.0, 19 + sin(a))
	_person(ci, body, hand + Vector2(-2, 0), hand + Vector2(1, 0), tint)
	_line(ci, hand, tip, WOOD[2])
	_rect(ci, 0, 26, 16, 10, OUTL)  # 솥
	_rect(ci, 1, 27, 14, 3, Color("e8b05a"))
	_rect(ci, 1, 30, 14, 5, Color("51475a"))
	_rect(ci, 2, 30, 12, 1, Color("78737f"))
	_px(ci, tip.x, 27, Color("fff2a0"))
	_steam(ci, Vector2(8, 24), ph, Color(1, 1, 1, 0.75))


## 훈제 화덕에 부채질 + 연기
static func _k_fan(ci: CanvasItem, body: Dictionary, ph: float, _b: String, tint: Color) -> void:
	var up: bool = ph < 0.5
	var hand := Vector2(11, 16 if up else 21)
	_person(ci, body, Vector2(5, 21), hand, tint)
	_rect(ci, hand.x, hand.y - (4 if up else 1), 4, 3, Color("dcae4a"))
	_rect(ci, 1, 30, 14, 6, OUTL)  # 화덕
	_rect(ci, 2, 31, 12, 4, STONE[1])
	_rect(ci, 5, 31, 6, 2, SPARK[1] if up else SPARK[2])
	_steam(ci, Vector2(8, 28), ph, Color(0.85, 0.85, 0.88, 0.7))


## 플라스크를 흔듦 + 색 거품
static func _k_flask(ci: CanvasItem, body: Dictionary, ph: float, _b: String, tint: Color) -> void:
	var sway: float = round(sin(ph * TAU * 2.0) * 1.5)
	var c := Vector2(8 + sway, 13)
	_person(ci, body, c + Vector2(-2, 1), c + Vector2(1, 1), tint)
	_rect(ci, c.x - 2, c.y - 4, 4, 6, OUTL)
	_rect(ci, c.x - 1, c.y - 3, 2, 4, Color("c287d8"))
	_px(ci, c.x - 1, c.y - 3, Color("e0b8ff"))
	for i in 3:
		var k: float = fmod(ph * 2.0 + float(i) / 3.0, 1.0)
		_px(ci, c.x - 1 + sin(k * 9.0 + i) * 2.0, c.y - 6 - k * 9.0, Color(0.85, 0.6, 1.0, 1.0 - k))


## 반죽대에서 밀대를 앞뒤로 + 밀가루 날림
static func _k_knead(ci: CanvasItem, body: Dictionary, ph: float, _b: String, tint: Color) -> void:
	var off: float = round(sin(ph * TAU) * 2.5)
	_person(ci, body, Vector2(5 + off, 23), Vector2(10 + off, 23), tint)
	_rect(ci, -1, 25, 18, 11, OUTL)  # 반죽대
	_rect(ci, 0, 26, 16, 3, WOOD[0])
	_rect(ci, 0, 29, 16, 6, WOOD[2])
	_rect(ci, 4, 25, 8, 2, Color("fbf1da"))
	_rect(ci, 3 + off, 23, 10, 2, WOOD[1])
	if ph > 0.45 and ph < 0.7:
		var k: float = (ph - 0.45) / 0.25
		for i in 3:
			_px(ci, 4 + i * 4 + k * 2.0, 23 - k * 6.0, Color(1, 1, 1, 1.0 - k))


## 톱질: 톱이 좌우로 + 톱밥이 떨어짐
static func _k_saw(ci: CanvasItem, body: Dictionary, ph: float, _b: String, tint: Color) -> void:
	var off: float = round(sin(ph * TAU) * 3.0)
	_person(ci, body, Vector2(6 + off, 21), Vector2(10 + off, 21), tint)
	_rect(ci, -3, 28, 22, 6, OUTL)  # 받침 위 통나무
	_rect(ci, -2, 29, 20, 4, LOG[1])
	_rect(ci, -2, 29, 20, 1, LOG[0])
	_rect(ci, 0, 33, 2, 4, WOOD[2])
	_rect(ci, 14, 33, 2, 4, WOOD[2])
	_rect(ci, 4 + off, 24, 10, 4, METAL[1])  # 톱날
	_rect(ci, 4 + off, 27, 10, 1, METAL[2])
	for i in 2:
		var k: float = fmod(ph * 2.0 + i * 0.5, 1.0)
		_px(ci, 8 + i * 2, 33 + k * 4.0, Color(0.9, 0.75, 0.5, 1.0 - k))


## 숫돌 바퀴에 원석을 감 + 푸른 불똥
static func _k_grind(ci: CanvasItem, body: Dictionary, ph: float, _b: String, tint: Color) -> void:
	_person(ci, body, Vector2(6, 22), Vector2(10, 22), tint)
	var c := Vector2(8, 31)
	ci.draw_circle(c, 6.0, OUTL)
	ci.draw_circle(c, 5.0, STONE[1])
	for i in 3:
		var a: float = ph * TAU + TAU * float(i) / 3.0
		_line(ci, c, c + Vector2(cos(a), sin(a)) * 4.0, STONE[2])
	_rect(ci, 6, 23, 4, 3, Color("5fa8e8"))
	for i in 3:
		var k: float = fmod(ph * 3.0 + float(i) / 3.0, 1.0)
		_px(ci, 10 + k * 6.0, 25 - k * 4.0 + k * k * 6.0, Color(0.6, 0.85, 1.0, 1.0 - k))


## 절구에 약초를 빻음
static func _k_pestle(ci: CanvasItem, body: Dictionary, ph: float, _b: String, tint: Color) -> void:
	var y: float = 20.0 if ph < 0.5 else 24.0
	_person(ci, body, Vector2(5, 26), Vector2(8, y), tint)
	_line(ci, Vector2(8, y), Vector2(8, y + 6), WOOD[2])
	_rect(ci, 2, 28, 12, 8, OUTL)
	_rect(ci, 3, 29, 10, 6, STONE[1])
	_rect(ci, 4, 29, 8, 1, LEAF[1])
	if ph >= 0.5 and ph < 0.75:
		var k: float = (ph - 0.5) / 0.25
		_px(ci, 5 - k * 3.0, 28 - k * 4.0, LEAF[0])
		_px(ci, 11 + k * 3.0, 28 - k * 4.0, LEAF[0])


## 풀무를 눌러 불을 키움 + 불티
static func _k_pump(ci: CanvasItem, body: Dictionary, ph: float, _b: String, tint: Color) -> void:
	var down: bool = ph > 0.5
	var hy: float = 25.0 if down else 21.0
	_person(ci, body, Vector2(6, hy), Vector2(10, hy), tint, 1.0 if down else 0.0)
	var top: float = 27.0 if down else 24.0
	ci.draw_colored_polygon(PackedVector2Array([Vector2(1, top), Vector2(15, top), Vector2(15, 33), Vector2(1, 33)]), OUTL)
	ci.draw_colored_polygon(PackedVector2Array([Vector2(2, top + 1), Vector2(14, top + 1), Vector2(14, 32), Vector2(2, 32)]), Color("935a30"))
	_rect(ci, 2, top + 1, 12, 1, WOOD[0])
	if down:
		var k: float = (ph - 0.5) / 0.5
		for i in 3:
			_px(ci, 4 + i * 4, 33 - k * 12.0, Color(SPARK[i % 3], 1.0 - k))


## 나르기 (벽돌 가마 · 방앗간): 더미 쪽으로 걸어가 내려놓고 돌아옴 (왼쪽 = 더미)
static func _k_carry(ci: CanvasItem, body: Dictionary, ph: float, b_id: String, tint: Color) -> void:
	var tri: float = 1.0 - absf(ph * 2.0 - 1.0)  # 0 → 1 (더미) → 0
	var dx: float = -round(tri * 9.0)
	var holding: bool = ph < 0.5
	var bob: float = 1.0 if int(ph * 16.0) % 2 == 0 and tri > 0.05 and tri < 0.95 else 0.0
	_person(ci, body, Vector2(5, 19), Vector2(10, 19), tint, bob, dx)
	if holding:
		var item: Color = CARRY_ITEM.get(b_id, Color("ead6b0"))
		_rect(ci, 4 + dx, 18 + bob, 8, 6, OUTL)
		_rect(ci, 5 + dx, 19 + bob, 6, 4, item)
		_rect(ci, 5 + dx, 19 + bob, 6, 1, Color(item.lightened(0.3)))


## 식당 배식: 쟁반에 그릇을 들고 내갔다가 빈 쟁반으로 돌아옴 (김 나는 그릇)
static func _k_serve(ci: CanvasItem, body: Dictionary, ph: float, _b: String, tint: Color) -> void:
	var tri: float = 1.0 - absf(ph * 2.0 - 1.0)
	var dx: float = round(tri * 8.0)
	var full: bool = ph < 0.5
	var bob: float = 1.0 if int(ph * 16.0) % 2 == 0 and tri > 0.05 and tri < 0.95 else 0.0
	_person(ci, body, Vector2(5, 18), Vector2(10, 18), tint, bob, dx)
	_rect(ci, 2 + dx, 16 + bob, 12, 3, OUTL)  # 쟁반
	_rect(ci, 3 + dx, 17 + bob, 10, 1, WOOD[0])
	if full:
		_rect(ci, 5 + dx, 14 + bob, 6, 3, Color("fbf1da"))
		_rect(ci, 6 + dx, 14 + bob, 4, 1, Color("e8b05a"))
		_steam(ci, Vector2(8 + dx, 12 + bob), fmod(ph * 3.0, 1.0), Color(1, 1, 1, 0.7))


## 식당 설거지: 물통에서 그릇을 문지름 (물방울)
static func _k_wash(ci: CanvasItem, body: Dictionary, ph: float, _b: String, tint: Color) -> void:
	var off: float = round(sin(ph * TAU) * 2.0)
	_person(ci, body, Vector2(5 + off, 24), Vector2(10 + off, 24), tint)
	_rect(ci, 0, 25, 16, 10, OUTL)  # 물통
	_rect(ci, 1, 26, 14, 8, WOOD[1])
	_rect(ci, 2, 26, 12, 2, Color("5fb9e3"))
	_rect(ci, 2, 26, 12, 1, Color("a8e8f6"))
	_rect(ci, 5 + off, 24, 5, 2, Color("fbf1da"))  # 그릇
	for i in 2:
		var k: float = fmod(ph * 2.0 + i * 0.5, 1.0)
		_px(ci, 4 + i * 8 + k * (i * 2 - 1) * 3.0, 25 - k * 5.0 + k * k * 4.0, Color(0.7, 0.9, 1.0, 1.0 - k))


## 농장 물 주기: 물뿌리개를 기울이면 물줄기 (싹 줄 위)
static func _k_water(ci: CanvasItem, body: Dictionary, ph: float, _b: String, tint: Color) -> void:
	var pour: bool = ph > 0.3
	var hand := Vector2(12, 20 if pour else 22)
	_rect(ci, -2, 33, 20, 4, DIRT[2])
	_rect(ci, -2, 33, 20, 1, DIRT[1])
	for x in [1, 6, 11, 16]:
		_px(ci, x, 32, LEAF[1])
		_px(ci, x + 1, 31, LEAF[0])
	_person(ci, body, Vector2(4, 22), hand, tint)
	_rect(ci, hand.x - 1, hand.y, 6, 5, OUTL)  # 물뿌리개
	_rect(ci, hand.x, hand.y + 1, 4, 3, Color("5884b2"))
	_line(ci, hand + Vector2(4, 2), hand + Vector2(7, 0 if pour else 2), Color("3d5f88"))
	if pour:
		for i in 4:
			var k: float = fmod(ph * 4.0 + i * 0.25, 1.0)
			_px(ci, hand.x + 7 + i % 2, hand.y + 1 + k * 10.0, Color(0.65, 0.88, 1.0, 1.0 - k * 0.5))


## 빵집 화덕: 빵 삽으로 빵을 넣었다 꺼냄 (화덕 불빛)
static func _k_peel(ci: CanvasItem, body: Dictionary, ph: float, _b: String, tint: Color) -> void:
	var push: float = round(sin(ph * TAU) * 3.0)
	var hy: float = 21.0
	_rect(ci, 13, 18, 10, 16, OUTL)  # 화덕 (오른쪽)
	_rect(ci, 14, 19, 8, 14, Color("c84a3a"))
	_rect(ci, 15, 26, 6, 5, Color("3a2317"))
	_rect(ci, 16, 28, 4, 2, SPARK[1] if int(ph * 10.0) % 2 == 0 else SPARK[2])
	_person(ci, body, Vector2(6 + push, hy), Vector2(10 + push, hy), tint)
	_line(ci, Vector2(8 + push, hy), Vector2(16 + push, hy + 6), WOOD[2])
	_rect(ci, 15 + push, hy + 6, 4, 1, WOOD[0])
	if ph < 0.5:
		_rect(ci, 15 + push, hy + 5, 3, 1, Color("dcae4a"))


## 광산 수레: 광석 수레를 밀고 갔다가 빈 수레로 돌아옴
static func _k_cart(ci: CanvasItem, body: Dictionary, ph: float, _b: String, tint: Color) -> void:
	var tri: float = 1.0 - absf(ph * 2.0 - 1.0)
	var dx: float = -round(tri * 9.0)
	var full: bool = ph < 0.5
	_person(ci, body, Vector2(3, 22), Vector2(6, 22), tint, 0.0, dx)
	var cx: float = -10.0 + dx
	_rect(ci, cx, 22, 12, 8, OUTL)
	_rect(ci, cx + 1, 23, 10, 6, Color("78737f"))
	if full:
		_rect(ci, cx + 2, 21, 8, 3, Color("c98a5a"))
		_px(ci, cx + 4, 21, Color("47404d"))
	for wx: float in [cx + 2, cx + 8]:
		_rect(ci, wx, 30, 2, 2, OUTL)


## 덤불에서 열매를 따 바구니에 (채집꾼)
static func _k_reach(ci: CanvasItem, body: Dictionary, ph: float, _b: String, tint: Color) -> void:
	var up: bool = ph < 0.5
	var hand := Vector2(14, 9) if up else Vector2(4, 22)
	_rect(ci, 12, 16, 10, 18, OUTL)  # 덤불 (오른쪽)
	_rect(ci, 13, 17, 8, 16, LEAF[1])
	_rect(ci, 13, 17, 8, 4, LEAF[0])
	for p: Vector2 in [Vector2(15, 20), Vector2(18, 24), Vector2(14, 28), Vector2(19, 30)]:
		_px(ci, p.x, p.y, RED)
	_person(ci, body, Vector2(4, 22), hand, tint)
	if not up:
		_px(ci, hand.x, hand.y - 1, RED)
	_rect(ci, -5, 26, 7, 6, OUTL)  # 바구니
	_rect(ci, -4, 27, 5, 4, WOOD[1])
	_px(ci, -3, 27, RED)


## 사냥막: 고기를 건조대에 걺
static func _k_rack(ci: CanvasItem, body: Dictionary, ph: float, _b: String, tint: Color) -> void:
	_rect(ci, -2, 12, 1, 24, WOOD[2])  # 건조대
	_rect(ci, 17, 12, 1, 24, WOOD[2])
	_rect(ci, -2, 12, 20, 1, WOOD[1])
	for x in [1, 12]:
		_rect(ci, x, 13, 3, 6, Color("c8504a"))
	var k: float = minf(ph * 2.0, 1.0)
	var hand := Vector2(11, lerpf(22.0, 13.0, k)) if ph < 0.6 else Vector2(11, 22)
	_person(ci, body, Vector2(5, 22), hand, tint)
	if ph < 0.6:
		_rect(ci, hand.x - 1, hand.y + 1, 3, 5, Color("f19a8a"))
	else:
		_rect(ci, 7, 13, 3, 6, Color("f19a8a"))


## 징세소: 탁자에서 동전을 셈 (동전 반짝)
static func _k_desk(ci: CanvasItem, body: Dictionary, ph: float, _b: String, tint: Color) -> void:
	var tap: float = 1.0 if int(ph * 8.0) % 2 == 0 else 0.0
	_person(ci, body, Vector2(5, 23), Vector2(10, 23 - tap), tint)
	_rect(ci, -2, 24, 20, 12, OUTL)
	_rect(ci, -1, 25, 18, 3, WOOD[0])
	_rect(ci, -1, 28, 18, 7, WOOD[2])
	_rect(ci, 2, 24, 4, 1, Color("ffd25a"))
	_rect(ci, 2, 23, 4, 1, Color("ffd25a"))
	_rect(ci, 11, 24, 4, 2, WHITE)
	if fmod(ph * 3.0, 1.0) < 0.2:
		_px(ci, 5, 21, WHITE)


## 교리당: 책을 펴 읽어 줌 (책장이 넘어감)
static func _k_book(ci: CanvasItem, body: Dictionary, ph: float, _b: String, tint: Color) -> void:
	_person(ci, body, Vector2(5, 19), Vector2(10, 19), tint)
	_rect(ci, 3, 17, 10, 6, OUTL)
	_rect(ci, 4, 18, 4, 4, WHITE)
	_rect(ci, 8, 18, 4, 4, WHITE)
	_rect(ci, 8, 17, 1, 6, Color("8c2e2c"))
	if ph > 0.85:
		var k: float = (ph - 0.85) / 0.15
		_rect(ci, 8 + (1.0 - k * 2.0) * 3.0, 17, 1, 5, Color("ead6b0"))


## 병원: 피 주머니를 들어 살펴봄 (방울)
static func _k_hold(ci: CanvasItem, body: Dictionary, ph: float, _b: String, tint: Color) -> void:
	var sway: float = round(sin(ph * TAU))
	var hand := Vector2(11 + sway, 10)
	_person(ci, body, Vector2(5, 21), hand, tint)
	_rect(ci, hand.x - 2, hand.y + 1, 5, 6, OUTL)
	_rect(ci, hand.x - 1, hand.y + 2, 3, 4, Color("c8504a"))
	_px(ci, hand.x - 1, hand.y + 2, Color("f19a8a"))
	var k: float = fmod(ph * 2.0, 1.0)
	_px(ci, hand.x, hand.y + 7 + k * 8.0, Color(0.8, 0.2, 0.2, 1.0 - k))


## 선술집: 잔을 닦음 (거품 잔)
static func _k_wipe(ci: CanvasItem, body: Dictionary, ph: float, _b: String, tint: Color) -> void:
	var a: float = ph * TAU
	var hand := Vector2(10 + cos(a) * 1.5, 22 + sin(a))
	_person(ci, body, Vector2(6, 22), hand, tint)
	_rect(ci, -2, 25, 20, 11, OUTL)
	_rect(ci, -1, 26, 18, 2, WOOD[0])
	_rect(ci, -1, 28, 18, 7, WOOD[2])
	_rect(ci, 4, 20, 4, 6, OUTL)  # 맥주잔
	_rect(ci, 5, 22, 2, 3, Color("ffd25a"))
	_rect(ci, 5, 21, 2, 1, WHITE)
	_rect(ci, hand.x - 1, hand.y - 1, 3, 2, WHITE)


## 마력 발전소: 수정에 두 손을 뻗음 (빛이 고동침)
static func _k_raise(ci: CanvasItem, body: Dictionary, ph: float, _b: String, tint: Color) -> void:
	_person(ci, body, Vector2(5, 13), Vector2(10, 13), tint)
	var glow: float = 0.5 + 0.5 * sin(ph * TAU)
	ci.draw_circle(Vector2(8, 10), 5.0 + glow * 2.0, Color(0.75, 0.55, 1.0, 0.25 + 0.2 * glow))
	_rect(ci, 6, 26, 4, 8, OUTL)
	_rect(ci, 7, 27, 2, 6, Color("c287d8"))
	_px(ci, 7, 27, Color("f0dcff"))


## 김 · 연기 세 덩이 (아래에서 위로 흩어짐)
static func _steam(ci: CanvasItem, at: Vector2, ph: float, col: Color) -> void:
	for i in 3:
		var k: float = fmod(ph + float(i) / 3.0, 1.0)
		var p: Vector2 = at + Vector2(sin(k * 6.0 + i) * 2.0, -k * 10.0)
		ci.draw_circle(p, 1.0 + k * 1.5, Color(col, col.a * (1.0 - k)))


# ── 건물 쪽: 쌓인 더미 (창고 양) · 움직임 · 방앗간 날개 ─────────────

## 쌓인 더미: 그 자원 양 / 상한 → 0~9덩이 (상한이 없으면 10개마다 한 덩이). foot = 더미 자리 화면 좌표
static func draw_pile(ci: CanvasItem, t: TerritoryLogic, b_id: String, foot: Vector2, u: float) -> void:
	var res: String = String(PILE_RES.get(b_id, ""))
	if res == "":
		return
	var have: int = t.logistics.stock(res)
	var cap: int = t.logistics.capacity(res)
	var n: int = mini(ceili(float(have) / float(cap) * 9.0), 9) if cap > 0 else mini(ceili(float(have) / 10.0), 9)
	if n <= 0:
		return
	var look: Array = PILE_LOOK.get(res, ["lump", Color.WHITE, Color.GRAY, Color.DIM_GRAY])
	_begin(ci, foot, u)
	var i: int = 0
	for row in 3:  # 아래 줄 4 · 3 · 2
		for col in 4 - row:
			if i >= n:
				break
			var x: float = 1.0 + float(col) * 3.5 + float(row) * 1.75
			var y: float = 27.0 - float(row) * 3.0
			_piece(ci, String(look[0]), x, y, look[1], look[2], look[3])
			i += 1
	_end(ci)


static func _piece(ci: CanvasItem, shape: String, x: float, y: float, hi: Color, mid: Color, dark: Color) -> void:
	match shape:
		"log":  # 통나무 단면
			_rect(ci, x - 0.5, y - 0.5, 4, 4, OUTL)
			_rect(ci, x, y, 3, 3, mid)
			_px(ci, x + 1, y + 1, hi)
		"board":
			_rect(ci, x - 0.5, y, 5, 3, OUTL)
			_rect(ci, x, y + 0.5, 4, 2, mid)
			_rect(ci, x, y + 0.5, 4, 1, hi)
		"sack":
			_rect(ci, x - 0.5, y - 1, 4, 5, OUTL)
			_rect(ci, x, y - 0.5, 3, 4, mid)
			_px(ci, x + 1, y - 0.5, dark)
			_px(ci, x, y + 0.5, hi)
		"bottle":
			_rect(ci, x, y - 1, 3, 5, OUTL)
			_rect(ci, x + 0.5, y, 2, 3, mid)
			_px(ci, x + 0.5, y, hi)
		_:
			_rect(ci, x - 0.5, y - 0.5, 4, 4, OUTL)
			_rect(ci, x, y, 3, 3, mid)
			_px(ci, x, y, hi)
			_px(ci, x + 2, y + 2, dark)


## 건물 그림 위 움직임 (일하는 사람이 있을 때만) · 방앗간 날개 (늘 그림, 일하면 돎). rect = 건물 그림 화면 자리, u = 그림 배율
static func draw_building(ci: CanvasItem, b_id: String, rect: Rect2, u: float, time: float, working: bool) -> void:
	if b_id == "mill" and PixelArt.td_building("mill_body") != null:
		_mill_sails(ci, rect, u, time if working else 0.0)
	if not working:
		return
	for fx: Array in BUILDING_FX.get(b_id, []):
		var at: Vector2 = rect.position + rect.size * Vector2(float(fx[1]), float(fx[2]))
		var s: float = float(fx[3]) * u
		match String(fx[0]):
			"smoke", "smoke_green":
				var col: Color = Color(0.92, 0.92, 0.95, 0.7) if fx[0] == "smoke" else Color(0.6, 0.95, 0.55, 0.6)
				for i in 4:
					var k: float = fmod(time * 0.35 + float(i) / 4.0, 1.0)
					var p: Vector2 = at + Vector2(sin(k * 5.0 + i) * 2.0 + k * 6.0, -k * 22.0) * u
					ci.draw_circle(p, (1.5 + k * 3.0) * s, Color(col, col.a * (1.0 - k)))
			"glow":
				var g: float = 0.5 + 0.5 * sin(time * 7.0) * sin(time * 3.1)
				ci.draw_circle(at, s, Color(1.0, 0.6, 0.2, 0.18 + 0.18 * g))
				ci.draw_circle(at, s * 0.5, Color(1.0, 0.85, 0.4, 0.2 + 0.2 * g))
			"bubble":
				for i in 3:
					var k: float = fmod(time * 0.9 + float(i) / 3.0, 1.0)
					ci.draw_circle(at + Vector2(float(i - 1) * 2.0, -k * 8.0) * u, (1.0 + k) * u, Color(0.6, 1.0, 0.5, 0.8 * (1.0 - k)))
			"pulse":
				var k: float = fmod(time * 0.6, 1.0)
				ci.draw_arc(at, s * (0.6 + k), 0.0, TAU, 24, Color(0.85, 0.65, 1.0, 0.6 * (1.0 - k)), maxf(u, 1.0))
			"spin":
				for i in 4:
					var a: float = time * 2.5 + TAU * float(i) / 4.0
					ci.draw_line(at, at + Vector2(cos(a), sin(a)) * s, Color(0.95, 0.95, 0.9, 0.8), maxf(u, 1.0))


## 방앗간 날개 넷 (X자에서 돎): 나무 살 + 흰 돛 칸 (도트 그림 그대로의 모양)
static func _mill_sails(ci: CanvasItem, rect: Rect2, u: float, time: float) -> void:
	var hub: Vector2 = rect.size / u * MILL_HUB
	ci.draw_set_transform(rect.position, 0.0, Vector2(u, u))
	var spin: float = time * 1.2
	for i in 4:
		var a: float = PI / 4.0 + TAU * float(i) / 4.0 + spin
		var d := Vector2(cos(a), sin(a))
		var side := Vector2(-d.y, d.x)
		_line(ci, hub, hub + d * MILL_SAIL, WOOD[2])
		for k in range(8, int(MILL_SAIL), 3):
			var q: Vector2 = hub + d * float(k)
			_px(ci, q.x + side.x * 2.0, q.y + side.y * 2.0, WHITE)
			_px(ci, q.x + side.x * 4.0, q.y + side.y * 4.0, Color("ead6b0"))
			_px(ci, q.x + side.x * 3.0, q.y + side.y * 3.0, Color("fbf1da"))
	ci.draw_circle(hub, 3.0, WOOD[2])
	_end(ci)


# ── +n (생산될 때 일하는 사람 머리 위) ─────────────────────────

## Logistics.deposits에서 건물 uid가 있는 것만 받아 둠
static func add_pops(deposits: Array[Dictionary]) -> void:
	var now: float = Time.get_ticks_msec() / 1000.0
	for d: Dictionary in deposits:
		if not d.has("uid"):
			continue
		var same: Array = _pops.filter(func(p: Dictionary) -> bool: return int(p.uid) == int(d.uid) and String(p.res) == String(d.res) and now - float(p.at) < 0.5)
		if not same.is_empty():  # 빨리 감기로 한꺼번에 오면 한 줄로 합침
			same[0].n = int(same[0].n) + int(d.n)
		else:
			_pops.append({"uid": int(d.uid), "res": String(d.res), "n": int(d.n), "at": now})
	while _pops.size() > 30:
		_pops.pop_front()


## 떠오르는 +n 아이콘. head_of(uid) → 그 건물 첫 일꾼 머리 위 화면 좌표 (없으면 Vector2.INF)
static func draw_pops(ci: CanvasItem, u: float, head_of: Callable) -> void:
	var now: float = Time.get_ticks_msec() / 1000.0
	_pops = _pops.filter(func(p: Dictionary) -> bool: return now - float(p.at) < 1.4)
	var font: Font = ThemeDB.fallback_font
	var stack: Dictionary = {}
	for p: Dictionary in _pops:
		var at: Vector2 = head_of.call(int(p.uid))
		if at == Vector2.INF:
			continue
		var lift: int = int(stack.get(p.uid, 0))
		stack[p.uid] = lift + 1
		var k: float = (now - float(p.at)) / 1.4
		var pos: Vector2 = at - Vector2(0, (k * 10.0 + lift * 9.0) * u)
		var alpha: float = 1.0 - k * k
		var icon: Texture2D = PixelArt.icon(String(RES_ICON.get(String(p.res), "")))
		var size: float = 10.0 * u
		var text: String = "+%d" % int(p.n)
		var fs: int = maxi(int(6.0 * u), 10)
		var tw: float = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		var left: float = pos.x - (tw + size) / 2.0
		ci.draw_string_outline(font, Vector2(left, pos.y), text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 3, Color(0.15, 0.08, 0.05, alpha))
		ci.draw_string(font, Vector2(left, pos.y), text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(1.0, 0.95, 0.7, alpha))
		if icon != null:
			ci.draw_texture_rect(icon, Rect2(Vector2(left + tw + 1.0, pos.y - size * 0.85), Vector2(size, size)), false, Color(1, 1, 1, alpha))
