class_name WorkMotion
extends RefCounted
## 건물에서 일하는 모습 (C-179): 영지민 그림은 그대로 두고 팔만 일하는 자세로 + 도트 도구 · 소품 · 효과.
## 쌓이는 그림 = 창고 양 · 생산 때 머리 위 +n · 누가 일할 때만 건물 움직임 (연기 · 불빛 · 날개 · 물레).
## 그림 좌표는 「그림 픽셀」(영지민 자리 16×32의 왼쪽 위 = 0,0 · 발 = 8,31 · 그림 18×29는 그 가운데 아래). 화면 배율 u = 칸 크기 / 16.
## 영지 화면의 사람 층 (TerritoryScene.PeopleLayer)이 매 프레임 부름. 상태는 시간으로만 정함 (입자도 박자에서 계산).

## 건물 → 몸짓
const KIND: Dictionary = {
	"lumber_yard": "chop", "quarry": "pick", "mine": "pick", "smithy": "hammer", "carpenter": "hammer",
	"farm": "hoe", "garden": "hoe", "military": "spar", "fishing_hut": "rod", "canteen": "stir", "smokehouse": "fan",
	"alchemy_lab": "flask", "bakery": "knead", "sawmill": "saw", "mana_grinder": "grind", "herb_hut": "leech",
	"smelter": "pump", "brick_kiln": "carry", "mill": "carry", "forager_hut": "reach", "hunting_lodge": "rack",
	"tax_office": "desk", "school": "book", "tavern": "wipe", "mana_plant": "raise",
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
## 몸짓 한 번 길이 (초). 도끼 · 곡괭이 · 망치 · 삽 (hoe) · 물 · 나르기는 ResidentMotion의 장면 수 × 0.08초
const PERIOD: Dictionary = {
	"chop": 0.8, "pick": 0.8, "hammer": 1.6, "hoe": 1.28, "spar": 1.0, "rod": 6.4, "stir": 1.6, "fan": 0.7, "flask": 1.2,
	"knead": 1.4, "saw": 0.9, "grind": 1.2, "pestle": 0.7, "pump": 1.4, "carry": 3.2, "reach": 2.4, "rack": 3.0,
	"desk": 3.0, "book": 4.0, "leech": 2.4, "wipe": 1.4, "raise": 2.4,
	"reap": 1.1, "serve": 3.0, "wash": 1.2, "water": 1.6, "peel": 2.6, "cart": 3.6,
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
	# 단계 그림 (C-329): <건물>_<레벨>. 없으면 1단계 줄
	"bakery": [["smoke", 0.250, 0.100, 1.0], ["glow", 0.838, 0.890, 5.0], ["smoke", 0.838, 0.690, 0.8]],
	"bakery_2": [["smoke", 0.250, 0.068, 1.0], ["glow", 0.838, 0.907, 5.0], ["smoke", 0.838, 0.737, 0.8]],
	"bakery_3": [["smoke", 0.182, 0.057, 1.0], ["glow", 0.838, 0.921, 5.0], ["smoke", 0.838, 0.779, 0.8]],
	"brick_kiln": [["smoke", 0.480, 0.000, 1.0], ["glow", 0.486, 0.859, 6.0]],
	"brick_kiln_2": [["smoke", 0.649, 0.088, 1.0], ["glow", 0.649, 0.904, 5.0]],
	"brick_kiln_3": [["smoke", 0.176, 0.075, 1.0], ["smoke", 0.811, 0.075, 1.0], ["glow", 0.284, 0.925, 5.0], ["glow", 0.716, 0.925, 5.0]],
	"canteen": [["smoke", 0.634, 0.018, 1.0]],
	"canteen_2": [["smoke", 0.634, 0.029, 1.0]],
	"canteen_3": [["smoke", 0.653, 0.047, 1.0], ["smoke", 0.153, 0.047, 1.0]],
	"sawmill": [["spin", 0.189, 0.750, 10.0]],
	"sawmill_2": [["spin", 0.189, 0.789, 10.0]],
	"sawmill_3": [["smoke", 0.818, 0.014, 1.0], ["spin", 0.189, 0.838, 10.0]],
	"smelter": [["smoke", 0.716, 0.125, 1.3], ["glow", 0.716, 0.875, 5.0]],
	"smelter_2": [["smoke", 0.716, 0.077, 1.3], ["smoke", 0.216, 0.154, 1.0], ["glow", 0.716, 0.892, 5.0]],
	"smelter_3": [["smoke", 0.716, 0.063, 1.3], ["smoke", 0.216, 0.278, 1.0], ["glow", 0.716, 0.911, 5.0], ["glow", 0.716, 0.646, 5.0]],
	"smithy": [["smoke", 0.208, 0.017, 1.0], ["glow", 0.783, 0.788, 8.0]],
	"smithy_2": [["smoke", 0.208, 0.028, 1.0], ["smoke", 0.797, 0.296, 1.0], ["glow", 0.783, 0.824, 8.0]],
	"smithy_3": [["smoke", 0.651, 0.025, 1.4], ["glow", 0.783, 0.846, 8.0]],
	"smokehouse": [["smoke", 0.743, 0.167, 1.0], ["glow", 0.446, 0.885, 5.0]],
	"smokehouse_2": [["smoke", 0.514, 0.000, 1.0], ["glow", 0.446, 0.908, 5.0]],
	"smokehouse_3": [["smoke", 0.216, 0.000, 1.0], ["smoke", 0.500, 0.000, 1.0], ["smoke", 0.784, 0.000, 1.0], ["glow", 0.446, 0.924, 5.0]],
	"alchemy_lab": [["bubble", 0.8, 0.76, 1.0], ["smoke_green", 0.56, 0.12, 0.8]], "mana_plant": [["pulse", 0.51, 0.18, 10.0]],
	"mana_grinder": [["spin", 0.73, 0.64, 9.0]],
	"alchemy_lab_2": [["bubble", 0.800, 0.805, 1.0], ["smoke_green", 0.575, 0.195, 0.8]],
	"alchemy_lab_3": [["bubble", 0.800, 0.851, 1.0], ["bubble", 0.797, 0.655, 1.0]],
	"mana_grinder_2": [["spin", 0.731, 0.723, 9.0]],
	"mana_grinder_3": [["spin", 0.731, 0.782, 9.0], ["pulse", 0.781, 0.447, 7.0]],
}
## 방앗간 날개 (지도 그림 mill_body.png엔 날개가 없음): 그림 안 중심 비율 · 날개 길이 (그림 픽셀)
const MILL_HUB: Array[Vector2] = [Vector2(0.5, 0.387), Vector2(0.5, 0.324), Vector2(0.5, 0.291)]  # 1 · 2 · 3레벨
const MILL_SAIL: Array[float] = [26.0, 26.0, 30.0]

const OUTL := Color("1b1020")
const WOOD := [Color("c07a48"), Color("95583b"), Color("5a2c28")]
const LOG := [Color("e8b880"), Color("7d4632"), Color("44222a")]
const METAL := [Color("eceaf4"), Color("a8a4c0"), Color("5d5670")]
const STONE := [Color("b9b2c8"), Color("8d86a0"), Color("5d5670")]
const SPARK := [Color("fff6c8"), Color("ffb13b"), Color("f0802e")]
const DIRT := [Color("cf9a70"), Color("b57f5c"), Color("7c4e44")]
const LEAF := [Color("5fbe56"), Color("2f8a4c"), Color("1c5546")]
const WHITE := Color("fff4dc")
const RED := Color("d0404a")

## 옆을 보고 일할 때 소품 · 손이 앞으로 가는 거리 (그림 픽셀). 표에 없으면 SIDE_SHIFT
const SIDE_SHIFT := Vector2(9, -2)
const SIDE_SHIFTS: Dictionary = {"rod": Vector2.ZERO, "rack": Vector2.ZERO, "reach": Vector2.ZERO, "peel": Vector2.ZERO, "eat": Vector2(5, 0)}
## 늘 옆을 보는 일 (소품이 옆에 있음) · 오가는 일 (걸어 다니며 스스로 방향을 바꿈) · 늘 앞을 보는 일
const SIDE_ONLY: Array[String] = ["chop", "pick", "hammer", "hoe", "spar", "reap", "rod", "rack", "reach", "peel"]
const WALK_KINDS: Array[String] = ["carry", "cart", "serve"]
const FRONT_ONLY: Array[String] = ["raise"]
## 한 사람이 차지하는 폭 [왼쪽, 오른쪽] (칸, 오른쪽을 볼 때). down = 앞을 볼 때, side = 그 밖
const REACH: Dictionary = {
	"down": [0.72, 0.72], "side": [0.62, 1.2], "carry": [1.35, 0.62], "cart": [1.95, 0.62], "serve": [0.62, 1.4],
	"swing": [1.2, 1.45],
	"rack": [0.62, 1.4], "reach": [0.88, 0.95], "peel": [0.62, 1.0],
}

static var _armless: Dictionary = {}
static var _layouts: Dictionary = {}
## 지금 그리는 사람: 발 자리 · 배율 · 좌우 (-1 = 뒤집음) · 소품을 민 거리 · 보는 쪽 (PixelArt.Look) · 뒷모습이면 소품만 먼저 그리는 차례인가 · 그때 적어 둔 팔
static var _foot: Vector2
static var _u: float = 1.0
static var _flip: float = 1.0
static var _shift: Vector2
static var _look: int = PixelArt.Look.DOWN
static var _prop_pass: bool = false
static var _kept: Array = []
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
		return Vector2(b.pos) + PIER - Vector2(1.25 * index, 0.0)
	var door: Vector2 = Vector2(t.logistics.door(uid)) + Vector2(0.5, 0.35)
	var plan: Dictionary = layout(String(b.get("id", "")), uid, count)
	if index >= count:  # 감독: 줄 오른쪽 끝
		return door + Vector2(float(plan.right) + 0.65, 0.0)
	return door + (plan.spots[index] as Dictionary).at


## 그 건물 일꾼들이 서는 자리와 보는 쪽: {"left", "right" = 첫 줄 끝 (문 기준 칸), "spots": [{"at", "look", "flip", "box" = 차지하는 자리}]}.
## 소품까지 안 겹치게 폭을 재서 나란히, 왼쪽 사람은 왼쪽 · 오른쪽 사람은 오른쪽을 보고 가운데는 앞을 봄. 5명부터 두 줄
static func layout(b_id: String, uid: int, count: int) -> Dictionary:
	var key: String = "%s:%d:%d" % [b_id, uid, count]
	if _layouts.has(key):
		return _layouts[key]
	var spots: Array = []
	spots.resize(count)
	var plan: Dictionary = {"left": -0.6, "right": 0.6, "spots": spots}
	var per_row: int = count if count <= 4 else ceili(count / 2.0)
	for row in ceili(float(count) / float(maxi(per_row, 1))):
		var line: Array = range(row * per_row, mini((row + 1) * per_row, count))
		line.sort_custom(func(a: int, b: int) -> bool: return _rank(b_id, a) * 100 + a < _rank(b_id, b) * 100 + b)  # 나르는 사람은 더미 쪽 (왼쪽)
		var still: Array = line.filter(func(i: int) -> bool: return not _kind_at(b_id, i) in WALK_KINDS)
		var x: float = 0.0
		for i: int in line:
			var kind: String = _kind_at(b_id, i)
			var look: int = PixelArt.Look.SIDE
			var flip: float = 1.0
			var n: int = still.find(i)
			if n >= 0:
				var turn: int = (uid + row) % 3 if still.size() == 1 else 0 if n == 0 else 2 if n == still.size() - 1 else 1 if n % 2 == 1 else 2 * (n / 2 % 2)
				flip = -1.0 if turn == 0 else 1.0
				if turn == 1 and not kind in SIDE_ONLY or kind in FRONT_ONLY:
					look = PixelArt.Look.DOWN
					flip = 1.0
			var swings: bool = SWING.has(kind)  # 도구를 뒤로 젖히는 만큼 더 넓게
			var wide: Array = REACH["down"] if look == PixelArt.Look.DOWN else REACH["swing"] if swings else REACH.get(kind, REACH["side"])
			var l: float = float(wide[0] if flip > 0.0 else wide[1])
			var r: float = float(wide[1] if flip > 0.0 else wide[0])
			spots[i] = {"at": Vector2(x + l, 2.0 * row), "look": look, "flip": flip, "l": l, "r": r}
			x += l + r + 0.1
		x -= 0.1
		for i: int in line:
			spots[i].at.x -= x / 2.0
			spots[i]["box"] = Rect2(spots[i].at.x - spots[i].l, spots[i].at.y - 1.75, spots[i].l + spots[i].r, 1.95)
		if row == 0:
			plan.left = -x / 2.0
			plan.right = x / 2.0
	_layouts[key] = plan
	return plan


static func _kind_at(b_id: String, slot: int) -> String:
	return kind_of({"act": "craft", "b": b_id}, slot)


static func _rank(b_id: String, slot: int) -> int:
	return {"carry": 0, "cart": 0, "serve": 2}.get(_kind_at(b_id, slot), 1)


## 쌓인 더미 자리 (칸 좌표): 줄 왼쪽 끝
static func pile_spot(t: TerritoryLogic, uid: int, count: int) -> Vector2:
	var b: Dictionary = t.by_uid(uid)
	if String(b.get("id", "")) == "fishing_hut":
		return spot(t, uid, 0, maxi(count, 1)) + Vector2(-1.15 - 1.25 * maxi(count - 1, 0), 0.0)
	return Vector2(t.logistics.door(uid)) + Vector2(0.5 + float(layout(String(b.get("id", "")), uid, maxi(count, 1)).left) - 0.55, 0.35)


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
static func _begin(ci: CanvasItem, foot: Vector2, u: float, flip: float = 1.0, shift: Vector2 = Vector2.ZERO) -> void:
	_foot = foot
	_u = u
	_flip = flip
	_shift = shift
	ci.draw_set_transform(foot + Vector2(flip * (shift.x - 8.0), shift.y - 32.0) * u, 0.0, Vector2(flip * u, u))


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
	var info: Dictionary = {"skin": img.get_pixel(2, 21), "sleeve": img.get_pixel(14, 19), "outline": img.get_pixel(1, 19)}
	for y in range(19, 23):
		for x: int in [0, 1, 2, 3, 14, 15, 16, 17]:
			img.set_pixel(x, y, Color(0, 0, 0, 0))
		img.set_pixel(4, y, info.outline)
		img.set_pixel(13, y, info.outline)
	info["who"] = tex
	info["tex"] = ImageTexture.create_from_image(img)
	info["img"] = img
	info["sheet"] = PixelArt.walk_sheet(tex)
	_armless[tex] = info
	return info


## 다른 파일 (ResidentMotion)이 팔 없는 몸을 받는 곳
static func body_of(tex: Texture2D) -> Dictionary:
	return _body(tex)


## 만들어 둔 장면 한 장을 그 사람 자리에 (그림 (0, 0) = 그림 픽셀 (-1, 3))
static func _shot(ci: CanvasItem, shot: Dictionary, tint: Color, dx: float = 0.0, dy: float = 0.0) -> void:
	var tex: Texture2D = shot.tex
	ci.draw_texture_rect(tex, Rect2(Vector2(-1 + dx, 3 + dy) + Vector2(shot.at as Vector2i), tex.get_size()), false, tint)


## 어깨 높이 (큰 머리 · 짧은 몸 그림: 턱 바로 아래)
const SHOULDER: float = 21.0


## 어깨 → 팔꿈치 (머리 위면 바깥으로 굽힘) → 손
static func _arm(ci: CanvasItem, body: Dictionary, left: bool, hand: Vector2, dy: float, dx: float = 0.0) -> void:
	var out: float = -1.0 if left else 1.0
	var s := Vector2((3.0 if left else 12.0) + dx, SHOULDER + dy)
	var e: Vector2
	if hand.y < 10.0:  # 머리 옆 바깥으로 크게 돌아 올라감 (얼굴을 안 가리게)
		e = Vector2(s.x + out * 5.0, 9.0 + dy)
	elif hand.y < 20.0:  # 머리 옆 (큰 머리 바깥)
		e = Vector2(s.x + out * 5.0, 18.0 + dy)
	else:
		e = Vector2(s.x, maxf(hand.y - 2.0, SHOULDER + dy))
	for seg: Array in [[s, e], [e, hand]]:
		_line(ci, seg[0] + Vector2(out, 0), seg[1] + Vector2(out, 0), body.outline)
		_line(ci, seg[0], seg[1], body.sleeve)
	_px(ci, hand.x, hand.y, body.skin)
	_px(ci, hand.x, hand.y + 1, body.skin)
	_px(ci, hand.x - out, hand.y, body.skin)


# ── 영지민 한 명 ──────────────────────────────────────────

## 일하는 사람 + 도구 + (건물 일이면) 소품 · 효과. foot = 화면 발 자리, u = 칸 크기 / 16. look = 보는 쪽 (PixelArt.Look), flip = -1이면 왼쪽
static func draw_worker(ci: CanvasItem, tex: Texture2D, foot: Vector2, u: float, act: Dictionary, salt: int, time: float, tint: Color, water: bool = true, slot: int = 0, look: int = PixelArt.Look.DOWN, flip: float = 1.0) -> void:
	_water = water
	var kind: String = kind_of(act, slot)
	var body: Dictionary = _body(tex) if tex != null else {}
	if body.is_empty():
		return
	var ph: float = phase(kind, salt, time)
	var prop: bool = at_building(act)
	var b_id: String = String(act.get("b", ""))
	_look = look if body.sheet != null else PixelArt.Look.DOWN
	if kind in WALK_KINDS or SWING.has(kind) or kind == "water":
		_look = PixelArt.Look.DOWN  # 오가는 일은 _person이 걷는 쪽을 봄. 물 주기는 앞모습으로 옆 이랑에
	var shift := Vector2.ZERO
	if _look == PixelArt.Look.SIDE:
		shift = SIDE_SHIFTS.get(kind, SIDE_SHIFT)
	elif _look == PixelArt.Look.UP:
		shift = Vector2(0, -8)
	_begin(ci, foot, u, flip, shift)
	if _look == PixelArt.Look.UP:  # 뒷모습: 소품 · 도구 먼저 (몸이 가림), 그다음 몸
		_prop_pass = true
		_pose(ci, body, kind, b_id, ph, prop, tint)
		_prop_pass = false
		if not _kept.is_empty():
			_back_body(ci, body, _kept[0], _kept[1], tint, _kept[2])
			_kept = []
	else:
		_pose(ci, body, kind, b_id, ph, prop, tint)
	_end(ci)
	_look = PixelArt.Look.DOWN


## 밥 먹는 사람: 그릇을 들고 숟가락질
static func draw_eater(ci: CanvasItem, tex: Texture2D, foot: Vector2, u: float, salt: int, time: float, tint: Color, look: int, flip: float) -> void:
	var body: Dictionary = _body(tex) if tex != null else {}
	if body.is_empty():
		return
	_look = look if body.sheet != null else PixelArt.Look.DOWN
	_begin(ci, foot, u, flip, SIDE_SHIFTS["eat"] if _look == PixelArt.Look.SIDE else Vector2.ZERO)
	var ph: float = phase("wipe", salt, time)
	var up: bool = ph < 0.4
	_person(ci, body, Vector2(6, 24), Vector2(10, 20 if up else 23), tint)
	_rect(ci, 4, 23, 7, 4, OUTL)  # 그릇
	_rect(ci, 5, 24, 5, 2, Color("fbf1da"))
	_rect(ci, 5, 23, 5, 1, Color("e8b05a"))
	_line(ci, Vector2(10, 20 if up else 23), Vector2(9, 18 if up else 22), METAL[1])
	_steam(ci, Vector2(7, 21), fmod(time * 0.6 + salt * 0.2, 1.0), Color(1, 1, 1, 0.55))
	_end(ci)
	_look = PixelArt.Look.DOWN


static func _pose(ci: CanvasItem, body: Dictionary, kind: String, b_id: String, ph: float, prop: bool, tint: Color) -> void:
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
			"leech": _k_leech(ci, body, ph, b_id, tint)
			"wipe": _k_wipe(ci, body, ph, b_id, tint)
			"raise": _k_raise(ci, body, ph, b_id, tint)
			"serve": _k_serve(ci, body, ph, b_id, tint)
			"wash": _k_wash(ci, body, ph, b_id, tint)
			"water": _k_water(ci, body, ph, b_id, tint)
			"peel": _k_peel(ci, body, ph, b_id, tint)
			"cart": _k_cart(ci, body, ph, b_id, tint)


## 몸 + 두 팔 (dy = 몸이 내려앉는 픽셀). walk = 걷는 쪽 (-1 왼쪽 · 1 오른쪽, 0 = 서 있음), step = 걸음 칸
static func _person(ci: CanvasItem, body: Dictionary, l: Vector2, r: Vector2, tint: Color, dy: float = 0.0, dx: float = 0.0, walk: float = 0.0, step: int = 0) -> void:
	if _prop_pass:
		_kept = [l, r, dy]
		return
	if body.sheet != null and (walk != 0.0 or _look == PixelArt.Look.SIDE):
		_side_body(ci, body, l + Vector2(dx, 0), r + Vector2(dx, 0), tint, dy, dx, 1.0 if walk == 0.0 else walk, step)
		return
	var size: Vector2 = Vector2((body.tex as Texture2D).get_size())  # 18×29: 가운데 · 발을 맞춤
	ci.draw_texture_rect(body.tex, Rect2(Vector2(8.0 - size.x / 2.0 + dx, 32.0 - size.y + dy), size), false, tint)
	_arm(ci, body, true, l + Vector2(dx, 0), dy, dx)
	_arm(ci, body, false, r + Vector2(dx, 0), dy, dx)


## 옆모습: 먼 팔 → 몸 → 가까운 팔. 손 자리는 소품과 같은 좌표 (소품은 _shift만큼 앞에 있음)
static func _side_body(ci: CanvasItem, body: Dictionary, l: Vector2, r: Vector2, tint: Color, dy: float, dx: float, face: float, step: int) -> void:
	var cx: float = 8.0 - _shift.x + dx  # 몸 가운데
	var top: float = 3.0 - _shift.y + dy
	ci.draw_set_transform(_foot + Vector2(_flip * (cx + _shift.x - 8.0), _shift.y - 32.0) * _u, 0.0, Vector2(_flip * face * _u, _u))
	var s := Vector2(0.0, top + 18.0)
	_side_arm(ci, body, s + Vector2(1, 0), Vector2(face * (l.x - cx), l.y))
	ci.draw_texture_rect_region(body.sheet, Rect2(Vector2(-9, top), PixelArt.WALK_CELL), Rect2(Vector2(step if step > 0 else 3, PixelArt.Look.SIDE) * PixelArt.WALK_CELL, PixelArt.WALK_CELL), tint)
	_side_arm(ci, body, s, Vector2(face * (r.x - cx), r.y))
	_begin(ci, _foot, _u, _flip, _shift)


static func _side_arm(ci: CanvasItem, body: Dictionary, s: Vector2, hand: Vector2) -> void:
	var e: Vector2 = (s + hand) / 2.0 + Vector2(0, 1 if hand.y > 12.0 else 0)
	for seg: Array in [[s, e], [e, hand]]:
		_line(ci, seg[0] + Vector2(0, 1), seg[1] + Vector2(0, 1), body.outline)
	for seg: Array in [[s, e], [e, hand]]:
		_line(ci, seg[0], seg[1], body.sleeve)
	_rect(ci, roundf(hand.x), roundf(hand.y), 2, 2, body.skin)


## 뒷모습: 팔은 몸 앞쪽 (화면에선 뒤)이라 먼저
static func _back_body(ci: CanvasItem, body: Dictionary, l: Vector2, r: Vector2, tint: Color, dy: float) -> void:
	_begin(ci, _foot, _u, _flip)
	var lift: float = -8.0 if l.y < 14.0 else 0.0  # 든 팔은 도구와 같이 (소품 · 도구는 8픽셀 위에 있음)
	_arm(ci, body, true, Vector2(3.0 if lift == 0.0 else l.x, l.y + lift), dy)
	_arm(ci, body, false, Vector2(12.0 if lift == 0.0 else r.x, r.y + lift), dy)
	ci.draw_texture_rect_region(body.sheet, Rect2(Vector2(-1, 3.0 + dy), PixelArt.WALK_CELL), PixelArt.walk_region(PixelArt.Look.UP, 3), tint)


## 도구 그림 (세워 든 모양, 날은 오른쪽): 외곽선은 돌린 뒤 두름. w W 자루 · m 쇠 · l 쇠 밝은 쪽 · k 쇠 어두운 쪽 · y Y 나무칼. 손은 아래에서 두세 번째 줄
const TOOL_ART: Dictionary = {
	"axe": [".mmm....", "wWmmmm..", "wWmmmml.", "wWmmmmml", "wWmmmmml", "wWmmmml.", "wWmmm...", "wW......", "wW......", "wW......", "wW......", "wW......", "wW......", "wW......"],
	"pick": ["....mmmm....", "..mmmmmmmm..", ".mmm.wW.mmm.", "ll...wW...ll", "l....wW....l", ".....wW.....", ".....wW.....", ".....wW.....", ".....wW.....", ".....wW.....", ".....wW.....", ".....wW.....", ".....wW....."],
	"hoe": ["wWmmm.", "wWmmml", "wW...l", "wW....", "wW....", "wW....", "wW....", "wW....", "wW....", "wW....", "wW....", "wW...."],
	"sword": ["yY", "yY", "yY", "yY", "yY", "yY", "yY", "yY", "WW", "wW", "wW"],
	"sickle": [".mmmm.", "mm..mm", "m....l", "wW...l", "wW....", "wW....", "wW...."],
}
## 도구 자루의 왼쪽 칸 (망치는 POSE_HAMMER)
const TOOL_GRIP: Dictionary = {"axe": 0, "pick": 5, "hoe": 0, "sword": 0, "sickle": 0}
## 내리치는 여섯 자세 (사용자 참고 그림): 도구는 언제나 캐릭터의 오른손. 아래 POSE_ 표는 일감이 화면 왼쪽일 때 (그림을 통째로 뒤집으므로 표에서는 일감 쪽 손), CROSS_ 표는 오른쪽일 때. (자리 = 영지민 그림 18×29의 칸).
## o 외곽선 · b B 소매 · s 손 · t 웃옷 · c 허리띠 · v V 허리 · n 바지 · e E 신발 · h 자루 · l m M 쇠 (밝음 · 가운데 · 어두움)
## 자세 → [[왼쪽 위 칸, 줄들], …]. 몸 (머리 · 몸통)은 그 영지민 그림, 내리칠 때만 몸통도 이 표
const POSE_ARMS: Dictionary = {
	"ready": [
		[Vector2i(-1, 18), ["...obBo", ".oobbbo", "ossbBo.", "ossBo..", ".oo...."]],
		[Vector2i(13, 18), ["oooo....", "obBbBso.", "ooobBsoo", "...oooo."]],
	],
	"back": [
		[Vector2i(11, 14), ["....ossoo", "...obsso.", "..obbBo..", ".obbbo...", "obbbo....", "bbbo.....", "bbo......"]],
		[Vector2i(0, 18), ["..obo", "ossbo", "ossoo", ".oo.."]],
	],
	"over": [
		[Vector2i(10, 6), [".ooo.", "ossoo", "ossoo", ".obbo", ".obbo", ".obbo", ".obbo", ".obbo", ".obbo", ".obbo", ".obBo", ".obBo", ".obBo", ".oBo.", ".oBo."]],
		[Vector2i(1, 18), ["..oo", ".obo", "osso", "osso", ".ooo"]],
	],
	"strike": [[Vector2i(3, 18), ["...ooooooooooooooo..", "..obottttobbbbBsshhh", ".obBottttobbbBBssooo", ".ossotttttooooooooo.", ".ooVnccccno.........", ".oVvvttttVo.........", ".onnnccccnno........", "onnnnoooonno........", "oooooo.ooooo........", "oeeEo..oeeEo........", "ooooo..ooooo........"]]],
	"hit": [[Vector2i(4, 19), ["..ooooooooooooooo..", ".obottttobbbbBsshhh", "obBottttobbbBBssooo", "ossotttttooooooooo.", "oooVcccccoo........", "onVnntttnno........", ".onnnooonnno.......", ".oonno.ooooo.......", "oeeEo..oeeEo.......", "ooooo..ooooo......."]]],
}
## 망치 (참고 그림의 망치, 손 자리에 맞춤)
const POSE_HAMMER: Dictionary = {
	"ready": [Vector2i(18, 10), ["......o....", ".....olo...", "...oomllo..", "..oMMmmlo..", "..oMMmmmlo.", "..ooMMmmlo.", "..ohhMmmmlo", ".ohhhMMmmlo", ".ohooMMMMo.", "..o..oMoo..", "......o...."]],
	"back": [Vector2i(17, 5), ["...oo.....", "..omlo....", ".oMMmlo...", "oMMmmmlo..", "oMMMmmmlo.", ".oMMMmmmlo", ".ohMMMmmmo", ".ohhMMMMo.", "ohhooMMo..", ".oo..oo..."]],
	"over": [Vector2i(0, -6), ["......o......", ".....olo.....", "....olmMo....", "...olmmmMo...", "..olmmmMMo...", "oolmmmMMo....", "ommmmMMho....", ".ommMMhho....", "..oMMMohho...", "...ooo.ohho..", "........ohho.", ".........ohho"]],
	"strike": [Vector2i(22, 14), ["....o..", ".ooolo.", "oMMmlo.", "oMMmmlo", "oMMmmlo", "oMMmmlo", "oMMmmlo", "oMMmmlo", "oMMmmlo"]],
	"hit": [Vector2i(22, 14), ["....o..", ".ooolo.", "oMMmlo.", "oMMmmlo", "oMMmmlo", "oMMmmlo", "oMMmmlo", "oMMmmlo", "oMMmmlo"]],
}
## 다른 도구 (도끼 · 곡괭이 · 괭이 · 칼 · 낫)는 같은 자세의 손 자리에 같은 기울기로: [손 칸, 기울기 (도)]
const POSE_GRIP: Dictionary = {"ready": [Vector2i(18, 19), 25.0], "back": [Vector2i(16, 14), 45.0], "over": [Vector2i(11, 7), -35.0], "strike": [Vector2i(18, 19), 90.0], "hit": [Vector2i(19, 20), 90.0]}
## 일감이 화면 오른쪽일 때: 오른손 (화면 왼쪽 손)이 참고 그림처럼 뒤로 젖혀 머리 위로 넘겨 몸 앞을 가로질러 내리침. 왼손은 늘 비어 있음
const CROSS_ARMS: Dictionary = {
	"ready": [
		[Vector2i(-3, 18), ["....oooo", ".osBbBbo", "oosBbooo", ".oooo..."]],
		[Vector2i(12, 18), ["oBbo...", "obbboo.", ".oBbsso", "..oBsso", "....oo."]],
	],
	"back": [
		[Vector2i(-2, 14), ["oosso....", ".ossbo...", "..oBbbo..", "...obbbo.", "....obbbo", ".....obbb", "......obb"]],
		[Vector2i(13, 18), ["obo..", "obsso", "oosso", "..oo."]],
	],
	"over": [
		[Vector2i(3, 6), [".oooo..", ".ossoo.", ".ossoho", "obbooho", "obboooo", "obbo...", "obbo...", "obbo...", "obbo...", "obbo...", "oBbo...", "oBbo...", "oBbo...", ".oBb...", ".oBb..."]],
		[Vector2i(13, 18), ["oo..", "obo.", "osso", "osso", "ooo."]],
	],
	"strike": [[Vector2i(3, 18), ["...oobbbbooooooooo..", "...oBbbbbbbBsshhhhhh", "..obBbbbbbBBssoooooo", "..oBBoooooooooo.....", "..onttttttosso......", ".oVvvccccVosso......", ".onnnccccnnooo......", "onnnnoooonno........", "oooooo.ooooo........", "oeeEo..oeeEo........", "ooooo..ooooo........"]]],
	"hit": [[Vector2i(4, 19), ["..oobbbbooooooooo..", "..oBbbbbbBsshhhhhhh", ".obBbbbbBBssooooooo", ".oBBooooooooo......", "onttttttosso.......", "oVvccccVosso.......", ".onnnooonnno.......", ".oonno.ooooo.......", "oeeEo..oeeEo.......", "ooooo..ooooo......."]]],
}
const CROSS_HAMMER: Dictionary = {
	"ready": [Vector2i(-11, 10), ["....o......", "...olo.....", "..ollmoo...", "..olmmMMo..", ".olmmmMMo..", ".olmmMMoo..", "olmmmMhho..", "olmmMMhhho.", ".oMMMMooho.", "..ooMo..o..", "....o......"]],
	"back": [Vector2i(-9, 5), [".....oo...", "....olmo..", "...olmMMo.", "..olmmmMMo", ".olmmmMMMo", "olmmmMMMo.", "ommmMMMho.", ".oMMMMhho.", "..oMMoohho", "...oo..oo."]],
	"over": [Vector2i(-6, -6), ["......o......", ".....olo.....", "....olmMo....", "...olmmmMo...", "..olmmmMMo...", "oolmmmMMo....", "ommmmMMho....", ".ommMMhho....", "..oMMMohho...", "...ooo.ohho..", "........ohho.", ".........ohho"]],
	"strike": [Vector2i(22, 14), ["....o..", ".ooolo.", "oMMmlo.", "oMMmmlo", "oMMmmlo", "oMMmmlo", "oMMmmlo", "oMMmmlo", "oMMmmlo"]],
	"hit": [Vector2i(22, 14), ["....o..", ".ooolo.", "oMMmlo.", "oMMmmlo", "oMMmmlo", "oMMmmlo", "oMMmmlo", "oMMmmlo", "oMMmmlo"]],
}
const CROSS_GRIP: Dictionary = {"ready": [Vector2i(-2, 19), -25.0], "back": [Vector2i(0, 14), -45.0], "over": [Vector2i(5, 7), -35.0], "strike": [Vector2i(18, 19), 90.0], "hit": [Vector2i(18, 20), 90.0]}
## 머리가 옮겨 가는 칸 (앞으로 쏠림)
const POSE_HEAD: Dictionary = {"strike": Vector2i(3, 0), "hit": Vector2i(2, 1)}
## 휘두른 자국 (참고 그림 그대로, 왼쪽 위 = 칸 (13, -2)): y 노랑 · w 하양
const POSE_TRAIL: Array[String] = ["yy..............", "...yy...........", ".....yy.........", "......yy........", "......ywy.......", "........wy......", "........ywy.....", "........ywwy....", ".........ywwy...", ".........ywwy...", "..........ywwy..", "..........ywwy..", "..........ywwwy.", "..........ywwwy.", "..........ywwwy.", "..........ywwwwy", "..........wwwwwy", "............wwwy", "..............wy", "..............wy", "..............wy", "..............wy", "..............wy"]
## 튀는 불꽃 (참고 그림 그대로, 칸)
const POSE_SPARKS: Array[Vector2i] = [Vector2i(22, 11), Vector2i(23, 12), Vector2i(32, 15), Vector2i(31, 16), Vector2i(19, 16), Vector2i(19, 17), Vector2i(31, 19), Vector2i(32, 19), Vector2i(31, 20), Vector2i(30, 21), Vector2i(29, 22), Vector2i(20, 21), Vector2i(21, 22)]
const TRAIL := {"y": Color("f8d068"), "w": Color("fffdf0")}
## 자세 그림 한 장의 크기 · 영지민 그림 (0, 0)이 놓이는 칸 · 소품까지 거리 (그림 픽셀)
const POSE_SIZE := Vector2i(50, 40)
const POSE_AT := Vector2i(14, 9)
const POSE_PROP := Vector2(16, -2)

static var _poses: Dictionary = {}


## 새 장면으로 내리치는 일: 종류 → [ResidentMotion 몸짓, 맞는 장면, 조각이 튀는 장면 수]. 나머지 (나무칼 · 낫)는 여섯 자세
const NEW_SWING: Dictionary = {"chop": ["chop", 6, 3.4], "pick": ["pick", 6, 3.4], "hammer": ["hammer", 15, 4.5], "hoe": ["dig", 99, 1.0]}


## 도끼 · 곡괭이 · 망치 · 삽: 소품 → 그 장면 → 번쩍 · 조각 (일터에서만)
static func _swing_new(ci: CanvasItem, body: Dictionary, kind: String, b_id: String, ph: float, prop: bool, tint: Color) -> void:
	var plan: Array = NEW_SWING[kind]
	var at: float = ph * int(ResidentMotion.FRAMES[plan[0]])
	var hit: float = (at - int(plan[1])) / float(plan[2])
	var hit_k: float = hit if hit >= 0.0 and hit < 1.0 else -1.0
	if prop and kind == "hoe":
		_rect(ci, 2, 33, 30, 4, DIRT[2])
		_rect(ci, 2, 33, 30, 1, DIRT[1])
	elif prop:
		_begin(ci, _foot, _u, _flip, POSE_PROP)
		_swing_prop(ci, b_id, hit_k)
		_begin(ci, _foot, _u, _flip)
	_shot(ci, ResidentMotion.shot(body.who, plan[0], int(at), 0, _flip > 0.0), tint)
	if prop and hit_k >= 0.0:
		if int(at) == int(plan[1]):
			ci.draw_texture_rect(ResidentMotion.flash(), Rect2(Vector2(26, 23) - Vector2(11, 11), Vector2(23, 23)), false)
		_begin(ci, _foot, _u, _flip, POSE_PROP)
		_impact(ci, kind, b_id, Vector2(8, float(SWING[kind][1])), hit_k)


## 내리치기 (도끼 · 곡괭이 · 망치 · 괭이 · 나무칼 · 낫): 참고 그림의 여섯 장면을 차례로. 늘 오른손
static func _swing(ci: CanvasItem, body: Dictionary, kind: String, b_id: String, ph: float, prop: bool, tint: Color) -> void:
	if NEW_SWING.has(kind) and ResidentMotion.has(body.who):
		_swing_new(ci, body, kind, b_id, ph, prop, tint)
		return
	var stage: String = _swing_stage(ph)
	var hit_k: float = (ph - 0.6) / 0.22 if ph >= 0.6 and ph < 0.82 else -1.0
	if prop:
		_begin(ci, _foot, _u, _flip, POSE_PROP)
		_swing_prop(ci, "farm_reap" if kind == "reap" else b_id, hit_k)
	_begin(ci, _foot, _u, _flip)
	ci.draw_texture_rect(_pose_tex(body, SWING[kind][0], stage, _flip > 0.0), Rect2(Vector2(-1, 3) - Vector2(POSE_AT), Vector2(POSE_SIZE)), false, tint)
	if stage == "strike":
		for y in POSE_TRAIL.size():
			for x in POSE_TRAIL[y].length():
				if POSE_TRAIL[y][x] != ".":
					_rect(ci, 12 + x, 1 + y, 1, 1, TRAIL[POSE_TRAIL[y][x]])
	if hit_k >= 0.0 and prop:  # 튀는 조각은 일터에서만 (C-204: 나무 · 바위 치우기, 공사 땐 없음)
		if kind == "hammer":
			for i in POSE_SPARKS.size():
				if hit_k > 0.6 and i % 2 == 0:
					continue
				var p := Vector2(POSE_SPARKS[i])
				var out: Vector2 = ((p - Vector2(25, 21)).normalized() * floorf(hit_k * 5.0)).round()
				_rect(ci, p.x - 1 + out.x, p.y + 3 + out.y, 1, 1, TRAIL["y"] if hit_k < 0.7 else SPARK[2])
		else:
			_begin(ci, _foot, _u, _flip, POSE_PROP)
			_impact(ci, kind, b_id, Vector2(8, float(SWING[kind][1])), hit_k)


static func _swing_stage(ph: float) -> String:
	if ph < 0.18 or ph >= 0.84:
		return "ready"
	if ph < 0.36:
		return "back"
	if ph < 0.5:
		return "over"
	return "strike" if ph < 0.6 else "hit"


## 다른 파일 (SparMotion, C-294)이 자세 그림 한 장을 받는 곳
static func pose_picture(body: Dictionary, tool: String, stage: String, cross: bool) -> Texture2D:
	return _pose_tex(body, tool, stage, cross)


## 그 영지민이 그 도구로 그 자세를 한 그림 한 장 (처음 한 번 만들어 둠)
static func _pose_tex(body: Dictionary, tool: String, stage: String, cross: bool) -> Texture2D:
	var key: String = "%d:%s:%s:%s" % [(body.tex as Texture2D).get_instance_id(), tool, stage, cross]
	if _poses.has(key):
		return _poses[key]
	var base: Image = body.img
	var sleeve: Color = body.sleeve
	var colors: Dictionary = {
		"o": OUTL, "b": sleeve, "B": sleeve.darkened(0.3), "s": body.skin, "h": WOOD[1], "l": METAL[0], "m": METAL[1], "M": METAL[2],
		"t": base.get_pixel(8, 20), "c": base.get_pixel(8, 22), "v": base.get_pixel(6, 23), "V": base.get_pixel(6, 23).darkened(0.25),
		"n": base.get_pixel(6, 25), "e": base.get_pixel(4, 27), "E": base.get_pixel(6, 27),
	}
	for part: String in ["t", "c", "v", "n", "e", "E"]:  # 색을 따로 준 몸 (이름 있는 동료, C-294)
		if body.has(part):
			colors[part] = body[part]
	if body.has("v"):
		colors["V"] = (body.v as Color).darkened(0.25)
	var img: Image = Image.create_empty(POSE_SIZE.x, POSE_SIZE.y, false, Image.FORMAT_RGBA8)
	var lunge: bool = POSE_HEAD.has(stage)
	if not lunge:
		img.blit_rect(base, Rect2i(0, 0, 18, 29), POSE_AT)
	if tool == "hammer":
		_stamp(img, (CROSS_HAMMER if cross else POSE_HAMMER)[stage], colors)
	else:
		var hold: Array = (CROSS_GRIP if cross else POSE_GRIP)[stage]
		var grip: Vector2i = hold[0]
		var deg: float = 125.0 if tool == "hoe" and lunge else float(hold[1])
		for px: Array in _turn_tool(tool, deg, false):
			_dot(img, grip + Vector2i(px[0], px[1]), px[2])
		colors["h"] = Color(0, 0, 0, 0)  # 자루는 도구 그림에 있음
	for part: Array in (CROSS_ARMS if cross else POSE_ARMS)[stage]:
		_stamp(img, part, colors)
	if lunge:
		var head: Image = base.get_region(Rect2i(0, 0, 18, 19))
		if stage == "hit":  # 맞는 순간 눈을 질끈
			for x: int in [5, 12]:
				if head.get_pixel(x, 13).is_equal_approx(head.get_pixel(x, 14)):
					var dark: Color = head.get_pixel(x, 14)
					head.set_pixel(x, 13, head.get_pixel(8, 13))
					head.set_pixel(x + (1 if x == 5 else -1), 14, dark)
		img.blend_rect(head, Rect2i(0, 0, 18, 19), POSE_AT + (POSE_HEAD[stage] as Vector2i))
	_poses[key] = ImageTexture.create_from_image(img)
	return _poses[key]


static func _stamp(img: Image, part: Array, colors: Dictionary) -> void:
	var rows: Array = part[1]
	for y in rows.size():
		for x in String(rows[y]).length():
			if rows[y][x] != "." and (colors[rows[y][x]] as Color).a > 0.0:
				_dot(img, (part[0] as Vector2i) + Vector2i(x, y), colors[rows[y][x]])


static func _dot(img: Image, at: Vector2i, c: Color) -> void:
	var p: Vector2i = at + POSE_AT
	if Rect2i(Vector2i.ZERO, img.get_size()).has_point(p):
		img.set_pixelv(p, c)


## 맞는 순간: 번쩍 + 튀는 조각 + 양옆으로 퍼지는 먼지
static func _impact(ci: CanvasItem, kind: String, b_id: String, hit: Vector2, hit_k: float) -> void:
	var col: Color = {"chop": LOG[0], "pick": STONE[0], "hammer": SPARK[0], "hoe": DIRT[0], "spar": Color("f6d777"), "reap": Color("f6d777")}[kind]
	if b_id == "mine":
		col = Color("c98a5a")
	if hit_k < 0.3 and kind != "reap":  # 번쩍: 여덟 갈래
		var far: float = 5.0 + hit_k * 14.0
		for i in 8:
			var d: Vector2 = Vector2.RIGHT.rotated(TAU * float(i) / 8.0 + 0.2)
			_line(ci, hit + d * (far - 3.0), hit + d * far, SPARK[0] if kind == "hammer" else WHITE)
	var n: int = 10 if kind == "hammer" else 7
	for i in n:
		var a: float = (float(i) / float(n - 1) - 0.5) * 2.8
		var far: float = 1.0 + 0.35 * float(i * 7 % 3)
		var p := Vector2(hit.x + sin(a) * 11.0 * far * hit_k, hit.y - 1.0 - cos(a) * 12.0 * far * hit_k + 14.0 * hit_k * hit_k)
		var size: float = 2.0 if hit_k < 0.5 and i % 2 == 0 else 1.0
		_rect(ci, p.x, p.y, size, size, col if kind != "hammer" or hit_k < 0.4 else SPARK[1])
	if kind != "hammer":
		for x: float in [-1.0, 1.0]:
			ci.draw_circle(Vector2(hit.x + x * (6.0 + hit_k * 6.0), 33.0 - hit_k * 3.0), 1.5 + hit_k * 1.5, Color(0.95, 0.92, 0.86, 0.6 * (1.0 - hit_k)))


## 도구를 deg만큼 기울인 점들 [x, y, 색] (손 2×2 칸의 왼쪽 위에서). 0 = 위, 시계 방향. mirror = 날이 왼쪽
static func _turn_tool(tool: String, deg: float, mirror: bool) -> Array:
	var colors: Dictionary = {"w": WOOD[0], "W": WOOD[2], "m": METAL[1], "l": METAL[0], "k": METAL[2], "y": Color("e0a868"), "Y": Color("a8683c")}
	var art: Array = TOOL_ART[tool]
	var solid: Dictionary = {}
	var grip := Vector2(float(TOOL_GRIP[tool]) + 1.0, art.size() - 2.0)  # 손 가운데
	for y in range(-18, 19):
		for x in range(-18, 19):
			var q: Vector2 = Vector2(x - 0.5, y - 0.5).rotated(-deg_to_rad(deg))  # 손 2×2의 가운데에서
			if mirror:
				q.x = -q.x
			var c := Vector2i((q + grip).floor())
			if c.y < 0 or c.y >= art.size() or c.x < 0 or c.x >= String(art[c.y]).length():
				continue
			var ch: String = String(art[c.y])[c.x]
			if ch != ".":
				solid[Vector2i(x, y)] = colors[ch]
	var out: Array = []
	for at: Vector2i in solid:
		for d: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			if not solid.has(at + d):
				out.append([at.x + d.x, at.y + d.y, OUTL])
	for at: Vector2i in solid:
		out.append([at.x, at.y, solid[at]])
	return out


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
		"smithy":  # 모루 + 달군 쇠 (참고 그림 그대로)
			_rect(ci, 2, 28, 13, 5, OUTL)
			_rect(ci, 3, 29, 11, 1, METAL[1])
			_rect(ci, 3, 30, 11, 2, METAL[2])
			_rect(ci, 5, 32, 7, 5, OUTL)
			_rect(ci, 6, 32, 5, 4, METAL[2])
			_rect(ci, 6, 28, 6, 1, SPARK[1] if hit_k >= 0.0 and hit_k < 0.5 else SPARK[2])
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

## 낚시: 뒤로 젖혀 던짐 → 기다림 (숨쉬기) → 입질에 버팀 → 물고기를 들고 폴짝
static func _k_rod(ci: CanvasItem, body: Dictionary, ph: float, _b: String, tint: Color) -> void:
	var bob := Vector2(30, 42)
	var lean := Vector2.ZERO
	var hand := Vector2(12, 21)
	var tip := Vector2(27, 8)
	var end: Vector2 = bob
	var slack: float = 2.0
	var lift: float = 0.0
	var fish: bool = false
	if ph < 0.05:  # 낚싯대를 들어
		hand = Vector2(12, 20)
		tip = Vector2(24, 2)
		end = Vector2(23, 14)
	elif ph < 0.1:
		lean = Vector2(-1, 1)
		hand = Vector2(9, 16)
		tip = Vector2(-4, -2)
		end = Vector2(-12, 8)
	elif ph < 0.15:  # 뒤로 젖힘
		lean = Vector2(-2, 1)
		hand = Vector2(8, 15)
		tip = Vector2(-9, 4)
		end = Vector2(-14, 16)
	elif ph < 0.175:
		lean = Vector2(1, 0)
		hand = Vector2(13, 17)
		tip = Vector2(22, -4)
		end = Vector2(4, -9)
	elif ph < 0.25:  # 찌가 날아감
		var k: float = (ph - 0.175) / 0.075
		lean = Vector2(2, 1)
		hand = Vector2(14, 21)
		tip = Vector2(30, 12)
		end = Vector2(14, -8).lerp(bob, k) - Vector2(-8 * sin(k * PI), 14 * sin(k * PI))
		slack = -6 * (1 - k)
	elif ph < 0.68:  # 기다림
		lean = Vector2(0, 1 if int(ph * 7) % 2 == 0 else 0)
		end.y += int(ph * 20) % 2
	elif ph < 0.76:  # 입질
		lean = Vector2(1, 1)
		tip = Vector2(28, 13 + int(ph * 100) % 2)
		end.y += 2
		slack = 0.0
	elif ph < 0.86:  # 버팀
		var j: int = int(ph * 60) % 2
		lean = Vector2(-2, 1 + j)
		hand = Vector2(9, 19)
		tip = Vector2(22, j * 2)
		end = bob + Vector2(-3 + j * 3, 1)
		slack = 0.0
	else:  # 낚았다
		var k: float = minf((ph - 0.86) / 0.05, 1.0)
		fish = true
		lift = roundf(3 * absf(sin(maxf(0.0, ph - 0.91) / 0.09 * TAU)))
		hand = Vector2(11, 15)
		tip = Vector2(13, -8)
		end = bob.lerp(Vector2(20, 11), k) - Vector2(0, 14 * sin(k * PI) + lift)
		slack = 0.0
	if not _water:  # 찌 자리가 물이 아니면 작은 물웅덩이
		ci.draw_colored_polygon(_ellipse(bob + Vector2(0, 2), 11.0, 4.5), Color("3d86c4"))
		ci.draw_colored_polygon(_ellipse(bob + Vector2(0, 2), 10.0, 3.5), Color("5fb9e3"))
		_rect(ci, bob.x - 6, bob.y + 1, 3, 1, Color("a8e8f6"))
	if ph >= 0.25 and ph < 0.76:  # 찌 둘레 물결
		var rk: float = fmod(ph * (4.0 if ph < 0.68 else 20.0), 1.0)
		for i in 12:
			var a: float = TAU * float(i) / 12.0
			_px(ci, bob.x + cos(a) * (1.0 + rk * 6.0) * 1.6, bob.y + 2 + sin(a) * (1.0 + rk * 6.0) * 0.6, Color(0.86, 0.96, 1.0, 1.0 - rk))
	elif ph >= 0.24 and ph < 0.25 or ph >= 0.76 and ph < 0.92:  # 물이 튐
		for i in 6:
			var k: float = fmod(ph * 16 + i * 0.17, 1.0)
			_px(ci, bob.x + (i - 2.5) * 3 * k, bob.y - sin(k * PI) * 7, Color("bdf0ff"))
	_rect(ci, -5, 26, 7, 6, OUTL)  # 바구니
	_rect(ci, -4, 27, 5, 4, WOOD[1])
	_rect(ci, -4, 27, 5, 1, WOOD[0])
	var grip: Vector2 = hand + Vector2(-1, 3 - lift)
	tip.y -= lift
	_shot(ci, ResidentMotion.rod_shot(body.who, lean, hand), tint, 0.0, -lift)
	var mid: Vector2 = (grip + tip) / 2.0 + Vector2(0, -2)
	for d: Vector2 in [Vector2(0, 1), Vector2.ZERO]:
		var c: Color = OUTL if d.y > 0.0 else WOOD[0]
		_line(ci, grip + d, mid + d, c)
		_line(ci, mid + d, tip + d, c)
	_rect(ci, grip.x, grip.y, 2, 2, body.skin)
	var sag: Vector2 = (tip + end) / 2.0 + Vector2(0, slack)
	_line(ci, tip, sag, Color(0.95, 0.95, 0.95))
	_line(ci, sag, end - Vector2(0, 1), Color(0.95, 0.95, 0.95))
	if fish:
		_rect(ci, end.x - 2, end.y, 5, 8, OUTL)
		_rect(ci, end.x - 1, end.y + 1, 3, 5, Color("8fc3e8"))
		_rect(ci, end.x - 1, end.y + 1, 1, 5, Color("d8f0ff"))
		_rect(ci, end.x - 2, end.y + 7, 5, 2, Color("5a94c8"))
	else:
		_rect(ci, end.x - 1, end.y - 1, 3, 2, RED)
		_rect(ci, end.x - 1, end.y + 1, 3, 1, WHITE)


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
	var hand := Vector2(8 + cos(a) * 2.0, 22 + sin(a))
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
	var hand := Vector2(13, 21 if up else 24)
	_person(ci, body, Vector2(5, 23), hand, tint)
	_rect(ci, hand.x, hand.y - (4 if up else 1), 4, 3, Color("dcae4a"))
	_rect(ci, 1, 30, 14, 6, OUTL)  # 화덕
	_rect(ci, 2, 31, 12, 4, STONE[1])
	_rect(ci, 5, 31, 6, 2, SPARK[1] if up else SPARK[2])
	_steam(ci, Vector2(8, 28), ph, Color(0.85, 0.85, 0.88, 0.7))


## 플라스크를 흔듦 + 색 거품
static func _k_flask(ci: CanvasItem, body: Dictionary, ph: float, _b: String, tint: Color) -> void:
	var sway: float = round(sin(ph * TAU * 2.0) * 1.5)
	var c := Vector2(8 + sway, 23)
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
	_person(ci, body, Vector2(6 + off, 23), Vector2(10 + off, 23), tint)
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
	var y: float = 22.0 if ph < 0.5 else 24.0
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
	var hy: float = 25.0 if down else 23.0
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
	var dx: float = -roundf((1.0 - absf(ph * 2.0 - 1.0)) * 11.0)  # 0 → 더미 쪽 → 0
	var holding: bool = ph < 0.5
	var i: int = int(ph * float(PERIOD["carry"]) / ResidentMotion.FRAME) % 8
	_begin(ci, _foot + Vector2(_flip * dx * _u, 0), _u, -_flip if holding else _flip)
	_shot(ci, ResidentMotion.shot(body.who, "carry" if holding else "return", i), tint)
	if holding:  # 머리 위의 짐: 한 박자 늦게 출렁임
		var y: float = 2.0 + ResidentMotion.CARRY_BOB[i] + (1.0 if ResidentMotion.CARRY_LAG[i] > 1 else -1.0 if ResidentMotion.CARRY_LAG[i] < 0 else 0.0)
		if b_id == "lumber_yard":
			for ly: float in [y + 1, y - 4]:
				_rect(ci, -3, ly, 23, 6, OUTL)
				_rect(ci, -2, ly + 1, 21, 4, LOG[1])
				_rect(ci, -2, ly + 1, 21, 1, WOOD[0])
				_rect(ci, -2, ly + 4, 21, 1, LOG[2])
				_rect(ci, 15, ly + 1, 4, 4, LOG[0])
				_rect(ci, 16, ly + 2, 2, 2, LOG[1])
		else:
			var item: Color = CARRY_ITEM.get(b_id, Color("ead6b0"))
			_rect(ci, -2, y - 4, 20, 11, OUTL)
			_rect(ci, -1, y - 3, 18, 9, item)
			_rect(ci, -1, y - 3, 18, 2, item.lightened(0.3))
			_rect(ci, -1, y + 4, 18, 2, item.darkened(0.25))
		for x: float in [-3.0, 16.0]:
			_rect(ci, x - 1, 9 + ResidentMotion.CARRY_BOB[i], 4, 4, OUTL)
			_rect(ci, x, 10 + ResidentMotion.CARRY_BOB[i], 2, 2, body.skin)
	if i % 4 == 1:
		for n in 3:
			ci.draw_circle(Vector2(-1 - n * 3, 31 - n), 2.0 - n * 0.5, Color(0.95, 0.92, 0.86, 0.6))
	_begin(ci, _foot, _u, _flip)


## 오가는 일의 걸음 칸 (시트 1 · 2)
static func _step(ph: float) -> int:
	return 1 + int(ph * 12.0) % 2


## 식당 배식: 쟁반에 그릇을 들고 내갔다가 빈 쟁반으로 돌아옴 (김 나는 그릇)
static func _k_serve(ci: CanvasItem, body: Dictionary, ph: float, _b: String, tint: Color) -> void:
	var tri: float = 1.0 - absf(ph * 2.0 - 1.0)
	var dx: float = round(tri * 8.0)
	var full: bool = ph < 0.5
	var bob: float = 1.0 if int(ph * 16.0) % 2 == 0 and tri > 0.05 and tri < 0.95 else 0.0
	_person(ci, body, Vector2(8 + (4 if full else -4), 24), Vector2(8 + (4 if full else -4), 25), tint, 0.0, dx, 1.0 if full else -1.0, _step(ph))
	dx += 5.0 if full else -5.0  # 쟁반은 가는 쪽 앞에
	_rect(ci, 2 + dx, 24 + bob, 12, 3, OUTL)  # 쟁반
	_rect(ci, 3 + dx, 25 + bob, 10, 1, WOOD[0])
	if full:
		_rect(ci, 5 + dx, 22 + bob, 6, 3, Color("fbf1da"))
		_rect(ci, 6 + dx, 22 + bob, 4, 1, Color("e8b05a"))
		_steam(ci, Vector2(8 + dx, 20 + bob), fmod(ph * 3.0, 1.0), Color(1, 1, 1, 0.7))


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
	var wet: float = 25.0 + sin(ph * TAU) * 4.0  # 물이 닿는 자리
	_rect(ci, 4, 33, 28, 4, DIRT[2])
	_rect(ci, 4, 33, 28, 1, DIRT[1])
	for n in 4:
		var x: float = 14 + n * 5
		var up: float = 1.0 if absf(x - wet) < 4.0 else 0.0  # 닿은 싹이 살짝 섬
		_rect(ci, x, 32 - up, 1, 1 + up, LEAF[1])
		_px(ci, x + 1, 31 - up, LEAF[0])
		_px(ci, x - 1, 31 - up, LEAF[0])
	_shot(ci, ResidentMotion.shot(body.who, "water", int(ph * 20)), tint)


## 빵집 화덕: 빵 삽으로 빵을 넣었다 꺼냄 (화덕 불빛)
static func _k_peel(ci: CanvasItem, body: Dictionary, ph: float, _b: String, tint: Color) -> void:
	var push: float = round(sin(ph * TAU) * 3.0)
	var hy: float = 22.0
	_rect(ci, 13, 18, 10, 16, OUTL)  # 화덕 (오른쪽)
	_rect(ci, 14, 19, 8, 14, Color("c84a3a"))
	_rect(ci, 15, 26, 6, 5, Color("1b1020"))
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
	_person(ci, body, Vector2(2, 24), Vector2(2, 25), tint, 0.0, dx, -1.0, _step(ph))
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
	var hand := Vector2(17, 14) if up else Vector2(4, 24)
	_rect(ci, 12, 16, 10, 18, OUTL)  # 덤불 (오른쪽)
	_rect(ci, 13, 17, 8, 16, LEAF[1])
	_rect(ci, 13, 17, 8, 4, LEAF[0])
	for p: Vector2 in [Vector2(15, 20), Vector2(18, 24), Vector2(14, 28), Vector2(19, 30)]:
		_px(ci, p.x, p.y, RED)
	_person(ci, body, Vector2(4, 24), hand, tint)
	if not up:
		_px(ci, hand.x, hand.y - 1, RED)
	_rect(ci, -5, 26, 7, 6, OUTL)  # 바구니
	_rect(ci, -4, 27, 5, 4, WOOD[1])
	_px(ci, -3, 27, RED)


## 사냥막: 고기를 건조대에 걺
static func _k_rack(ci: CanvasItem, body: Dictionary, ph: float, _b: String, tint: Color) -> void:
	_rect(ci, 15, 12, 1, 24, WOOD[2])  # 건조대 (오른쪽: 큰 머리를 안 가리게)
	_rect(ci, 28, 12, 1, 24, WOOD[2])
	_rect(ci, 15, 12, 14, 1, WOOD[1])
	for x in [21, 25]:
		_rect(ci, x, 13, 3, 6, Color("c8504a"))
	var k: float = minf(ph * 2.0, 1.0)
	var hand := Vector2(18, lerpf(23.0, 13.0, k)) if ph < 0.6 else Vector2(12, 24)
	_person(ci, body, Vector2(5, 24), hand, tint)
	if ph < 0.6:
		_rect(ci, hand.x - 1, hand.y + 1, 3, 5, Color("f19a8a"))
	else:
		_rect(ci, 17, 13, 3, 6, Color("f19a8a"))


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
	_person(ci, body, Vector2(5, 24), Vector2(10, 24), tint)
	_rect(ci, 3, 22, 10, 6, OUTL)
	_rect(ci, 4, 23, 4, 4, WHITE)
	_rect(ci, 8, 23, 4, 4, WHITE)
	_rect(ci, 8, 22, 1, 6, Color("8c2e2c"))
	if ph > 0.85:
		var k: float = (ph - 0.85) / 0.15
		_rect(ci, 8 + (1.0 - k * 2.0) * 3.0, 22, 1, 5, Color("ead6b0"))


## 치료소: 거머리 단지 (C-313)
static func _k_leech(ci: CanvasItem, body: Dictionary, ph: float, _b: String, tint: Color) -> void:
	var up: bool = ph < 0.5
	var y: float = 21.0 if up else 24.0
	var worm := Color("3a1a24")
	_person(ci, body, Vector2(4, 27), Vector2(9, y), tint)
	_rect(ci, 3, 27, 11, 9, OUTL)  # 단지
	_rect(ci, 4, 28, 9, 7, Color("9cc4cc"))
	_rect(ci, 4, 28, 9, 1, Color("d8eef0"))
	_rect(ci, 4, 29, 1, 5, Color("d8eef0"))
	_rect(ci, 3, 27, 11, 1, WOOD[0])
	for i in 3:
		var wave: int = 1 if sin((ph + i / 3.0) * TAU) > 0.0 else 0
		_rect(ci, 5 + [0, 3, 1][i] + wave, 29 + i * 2, 3, 1, worm)
	_line(ci, Vector2(9, y + 2), Vector2(9, y + 3), METAL[1])  # 집게
	if up:
		_rect(ci, 9 + (1 if ph < 0.25 else 0), y + 4, 1, 2, worm)
		_px(ci, 9, y + 3, RED)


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
	_person(ci, body, Vector2(-3, 11), Vector2(18, 11), tint)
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
static func draw_building(ci: CanvasItem, b_id: String, level: int, rect: Rect2, u: float, time: float, working: bool) -> void:
	if b_id == "mill" and PixelArt.td_building("mill_body") != null:
		_mill_sails(ci, rect, u, time if working else 0.0, clampi(level, 1, 3) - 1)
	if not working:
		return
	for fx: Array in BUILDING_FX.get("%s_%d" % [b_id, level], BUILDING_FX.get(b_id, [])):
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
static func _mill_sails(ci: CanvasItem, rect: Rect2, u: float, time: float, step: int) -> void:
	var hub: Vector2 = rect.size / u * MILL_HUB[step]
	ci.draw_set_transform(rect.position, 0.0, Vector2(u, u))
	var spin: float = time * 1.2
	for i in 4:
		var a: float = PI / 4.0 + TAU * float(i) / 4.0 + spin
		var d := Vector2(cos(a), sin(a))
		var side := Vector2(-d.y, d.x)
		_line(ci, hub, hub + d * MILL_SAIL[step], WOOD[2])
		for k in range(8, int(MILL_SAIL[step]), 3):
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
		var fs: int = maxi(int(6.0 * u), 13)
		var tw: float = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		var left: float = pos.x - (tw + size) / 2.0
		ci.draw_string_outline(font, Vector2(left, pos.y), text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 3, Color(0.15, 0.08, 0.05, alpha))
		ci.draw_string(font, Vector2(left, pos.y), text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(1.0, 0.95, 0.7, alpha))
		if icon != null:
			ci.draw_texture_rect(icon, Rect2(Vector2(left + tw + 1.0, pos.y - size * 0.85), Vector2(size, size)), false, Color(1, 1, 1, alpha))
