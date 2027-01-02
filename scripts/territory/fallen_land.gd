class_name FallenLand
extends RefCounted
## 몰락한 마을의 흔적: 영주 집 둘레의 부서진 수레 · 울타리 · 잡초 (꾸미기, 규칙 없음). 날이 갈수록 하나씩 치워지고, 그 자리에 무엇을 지으면 바로 사라짐.
## 헐린 집터는 여기 없음: 치워야 짓는 것이라 지도의 ruins (plot, C-343).
## 그림은 assets/pixel/td/fallen (원본 art/source/ruins/fallen.lua). 땅에 납작하게 그림 (사람 · 건물이 위에 옴).

## [그림, 영주 집 가운데에서 떨어진 칸 (그림의 왼쪽 위), 이 날부터 치워짐]
const THINGS: Array[Array] = [
	["cart", Vector2i(5, 3), 3], ["fence", Vector2i(-8, 7), 4], ["fence", Vector2i(9, 3), 5], ["well", Vector2i(-9, -9), 5], ["well", Vector2i(15, 4), 7],
	["pot", Vector2i(-6, 4), 2], ["pot", Vector2i(7, -8), 4], ["fence", Vector2i(3, -10), 6], ["cart", Vector2i(-20, 2), 6],
	["weed1", Vector2i(-7, 2), 3], ["weed2", Vector2i(5, -3), 3], ["weed1", Vector2i(11, 0), 4], ["weed2", Vector2i(-12, 3), 4], ["weed1", Vector2i(4, 7), 3], ["weed2", Vector2i(-5, 9), 5],
	["weed1", Vector2i(-11, -4), 5], ["weed2", Vector2i(13, -8), 6], ["weed1", Vector2i(17, 9), 7], ["weed2", Vector2i(-17, -2), 6], ["weed1", Vector2i(-3, -9), 4], ["weed2", Vector2i(6, 6), 5],
	["weed2", Vector2i(-6, -5), 3], ["weed1", Vector2i(16, -3), 6], ["weed1", Vector2i(-14, 12), 7], ["weed2", Vector2i(1, 12), 6],
]
const CELL: float = 16.0

static var _key: String = ""
static var _list: Array[Dictionary] = []


## 지금 보일 것 {tex, cell, size (칸)}: 날짜 · 건물 수가 바뀔 때만 다시 셈
static func things(t: TerritoryLogic) -> Array[Dictionary]:
	var key: String = "%s:%d:%d:%d" % [t.map.id, t.day, t.buildings.size(), t.roads.size()]
	if key == _key:
		return _list
	_key = key
	_list = []
	if t.map.land.is_empty():
		return _list
	var mid := Vector2i(t.castle_center().floor())
	for row: Array in THINGS:
		var tex: Texture2D = PixelArt.texture("td/fallen", row[0])
		if tex == null or t.day >= int(row[2]):
			continue
		var size: Vector2 = tex.get_size() / CELL
		var cell: Vector2i = mid + row[1]
		if _free(t, Rect2i(cell, Vector2i(size.ceil()))):
			_list.append({"tex": tex, "cell": cell, "size": size})
	return _list


## 영주 집 앞마당 (돌 광장): 영지 2단계로 승급하면 깔림 (날짜와 상관없음). 그림의 이 점이 영주 집 아래 가운데
const YARD_FROM_STAGE: int = 2
const YARD_FOOT := Vector2(196, 156)


static func yard(t: TerritoryLogic) -> Texture2D:
	return PixelArt.texture("td/fallen", "lord_yard") if t.stage >= YARD_FROM_STAGE and not t.map.land.is_empty() else null


## 앞마당의 진하기 0~1: 승급 연출 (fx) 동안에는 성이 다 지어질 무렵 서서히 나타남. 연출이 없으면 1
static func yard_alpha(fx: Dictionary) -> float:
	if fx.is_empty() or int(fx.from) >= YARD_FROM_STAGE:
		return 1.0
	return clampf((float(fx.get("house", 1.0)) - 0.7) / 0.3, 0.0, 1.0)


## 그 자리가 다 빈 풀밭인가 (건물 · 도로 · 나무 · 흙길이 없음)
static func _free(t: TerritoryLogic, area: Rect2i) -> bool:
	var trail: Dictionary = LandArt.trail(t.map, t.stage, t.map.open_sides)
	for y in range(area.position.y, area.end.y):
		for x in range(area.position.x, area.end.x):
			var c := Vector2i(x, y)
			if t.base_ground(c) != "." or trail.has(c) or t.roads.has("%d,%d" % [x, y]) or not t.building_at(c).is_empty():
				return false
	return true
