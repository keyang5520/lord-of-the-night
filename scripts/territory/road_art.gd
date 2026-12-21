class_name RoadArt
extends RefCounted
## 도로 한 칸 그림 (C-040 · C-083 · C-089): 흙길 = 다진 흙 + 자갈 · 나무길 = 가로 판자 + 틈 + 못 · 돌길 = 회색 판석 + 이끼.
## 같은 종류 이웃이 없는 쪽만 어두운 테두리. 지도(CanvasItem) · 카드 그림(Image)이 같은 그림을 쓰게 「네모 채우기」 함수를 받음.

## 한 칸: fill(rect: Rect2, color: Color) 로 그림. same(dir: Vector2i) -> bool = 그 쪽 이웃이 같은 종류인가
static func paint(fill: Callable, rect: Rect2, kind: String, c: Vector2i, same: Callable) -> void:
	var px: float = rect.size.x / 16.0
	var edge: Color
	match kind:
		"wood":
			edge = Color(0.28, 0.18, 0.1)
			fill.call(rect, Color(0.6, 0.42, 0.24))
			for k in 4:  # 가로 판자 4장, 사이 어두운 틈
				var y: float = rect.position.y + k * 4.0 * px
				fill.call(Rect2(Vector2(rect.position.x, y + 3.0 * px), Vector2(rect.size.x, maxf(px, 1.0))), Color(0.36, 0.24, 0.13))
				if absi(c.x * 31 + c.y * 17 + k * 7) % 3 == 0:  # 가끔 못 자국
					fill.call(Rect2(rect.position + Vector2((2 + (c.x + k) % 3 * 5) * px, (k * 4 + 1) * px), Vector2(px, px)), Color(0.25, 0.2, 0.17))
		"stone":
			edge = Color(0.3, 0.3, 0.32)
			fill.call(rect, Color(0.42, 0.42, 0.44))
			var off: float = 4.0 if c.y % 2 == 0 else 0.0  # 판석 두 줄, 줄마다 엇갈림
			for row in 2:
				for col in 3:
					var sx: float = (col * 8.0 - (off if row == 0 else 4.0 - off)) * px
					var stone := Rect2(rect.position + Vector2(sx + px, row * 8.0 * px + px), Vector2(6.0 * px, 6.0 * px)).intersection(rect)
					if stone.size.x > 0.0:
						fill.call(stone, Color(0.58, 0.58, 0.6) if (col + row + c.x) % 2 == 0 else Color(0.53, 0.54, 0.56))
			if absi(c.x * 13 + c.y * 29) % 4 == 0:  # 틈에 이끼 조금
				fill.call(Rect2(rect.position + Vector2(7.0 * px, 7.0 * px), Vector2(2.0 * px, px)), Color(0.35, 0.5, 0.3))
		_:  # 흙길 (2026-12-21 스타듀 느낌): 밝은 흙 + 자갈 + 가장자리는 풀이 살짝 덮고 위쪽은 그늘
			fill.call(rect, Color("d9a467"))
			for k in 5:
				var h: int = absi(c.x * 73 + c.y * 37 + k * 19) % 169
				var at: Vector2 = rect.position + Vector2((h % 13 + 2) * px, (floori(h / 13.0) + 2) * px)
				if k < 2:
					fill.call(Rect2(at, Vector2(px * 2, px)), Color("d6cdbb"))
					fill.call(Rect2(at + Vector2(0, px), Vector2(px * 2, px)), Color("8f8576"))
				else:
					fill.call(Rect2(at, Vector2(px, px)), Color("ecc088") if k % 2 == 0 else Color("bb854d"))
			var lip: float = maxf(px, 1.0)
			if not same.call(Vector2i.UP):
				fill.call(Rect2(rect.position + Vector2(0, lip), Vector2(rect.size.x, lip)), Color("926036"))
				fill.call(Rect2(rect.position, Vector2(rect.size.x, lip)), Color("5aa636"))
			if not same.call(Vector2i.DOWN):
				fill.call(Rect2(rect.position + Vector2(0, rect.size.y - lip), Vector2(rect.size.x, lip)), Color("78c244"))
			if not same.call(Vector2i.LEFT):
				fill.call(Rect2(rect.position, Vector2(lip, rect.size.y)), Color("78c244"))
				fill.call(Rect2(rect.position + Vector2(lip, 0), Vector2(lip, rect.size.y)), Color("bb854d"))
			if not same.call(Vector2i.RIGHT):
				fill.call(Rect2(rect.position + Vector2(rect.size.x - lip, 0), Vector2(lip, rect.size.y)), Color("78c244"))
				fill.call(Rect2(rect.position + Vector2(rect.size.x - 2 * lip, 0), Vector2(lip, rect.size.y)), Color("bb854d"))
			return
	var w: float = maxf(px * 1.5, 1.0)
	if not same.call(Vector2i.UP):
		fill.call(Rect2(rect.position, Vector2(rect.size.x, w)), edge)
	if not same.call(Vector2i.DOWN):
		fill.call(Rect2(rect.position + Vector2(0, rect.size.y - w), Vector2(rect.size.x, w)), edge)
	if not same.call(Vector2i.LEFT):
		fill.call(Rect2(rect.position, Vector2(w, rect.size.y)), edge)
	if not same.call(Vector2i.RIGHT):
		fill.call(Rect2(rect.position + Vector2(rect.size.x - w, 0), Vector2(w, rect.size.y)), edge)


static var _cards: Dictionary = {}


## 카드 그림 (C-089): 그 도로 타일을 2×2로 이어 붙인 32×32 도트 (바깥 테두리만, 안쪽은 이어짐)
static func card_texture(kind: String) -> Texture2D:
	if _cards.has(kind):
		return _cards[kind]
	var img := Image.create(32, 32, false, Image.FORMAT_RGBA8)
	var fill := func(r: Rect2, col: Color) -> void:
		var ri := Rect2i(Vector2i(roundi(r.position.x), roundi(r.position.y)), Vector2i(maxi(roundi(r.size.x), 1), maxi(roundi(r.size.y), 1))).intersection(Rect2i(0, 0, 32, 32))
		if ri.size.x > 0 and ri.size.y > 0:
			img.fill_rect(ri, col)
	for y in 2:
		for x in 2:
			var cell := Vector2i(x, y)
			var same := func(dir: Vector2i) -> bool:
				var n: Vector2i = cell + dir
				return n.x >= 0 and n.x < 2 and n.y >= 0 and n.y < 2
			paint(fill, Rect2(Vector2(x * 16, y * 16), Vector2(16, 16)), kind, cell, same)
	var tex := ImageTexture.create_from_image(img)
	_cards[kind] = tex
	return tex
