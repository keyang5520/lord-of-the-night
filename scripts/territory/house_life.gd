class_name HouseLife
## 영주 집에 덧그리는 것 (지도 위 연출의 house_set): 커튼 친 창 · 열린 문 · 문 안에 선 사람.
## 자리는 1단계 큰 집 (manor.png · manor_board.png)의 도트. 다른 단계의 집에는 안 그림 (fits).

const SHUT: int = 0
const HALF: int = 1
const WIDE: int = 2
const ART: Array[String] = ["manor", "manor_board"]
## 창 둘의 왼쪽 위 · 크기. 게시판이 붙으면 오른쪽 창의 맨 아랫줄은 게시판이 가림
const WINDOWS: Array[Vector2] = [Vector2(17, 92), Vector2(67, 92)]
const WINDOW: Vector2 = Vector2(12, 13)
const BOARD_TOP: float = 104.0
const CLOTH := Color("6e1830")
const CLOTH_HI := Color("a62a3e")
const CLOTH_LO := Color("3f0d20")
## 문: 왼쪽 · 가운데 · 오른쪽 끝, 아치 맨 위 · 네모난 곳의 위 · 바닥
const DOOR_L: float = 40.0
const DOOR_MID: float = 48.0
const DOOR_R: float = 56.0
const DOOR_TOP: float = 100.0
const DOOR_Y: float = 104.0
const DOOR_H: float = 22.0
const INSIDE := Color("140c1a")
const LEAF := Color("95583b")
const LEAF_DARK := Color("5a2c28")
## 문 안에 선 사람: 걷기 그림에서 머리 위 줄 · 보이는 높이 · 그늘진 색
const WHO_TOP: float = 13.0
const WHO_H: float = 27.0
const SHADE := Color(0.78, 0.74, 0.9)


static func fits(grid: GridView, t: TerritoryLogic) -> bool:
	return grid != null and ART.has(GridView.lord_house_art(t))


## state = {curtain: 커튼, open: SHUT · HALF · WIDE, who: 문 안에 선 사람 (characters/ 그림 이름)}
static func draw(ci: CanvasItem, grid: GridView, t: TerritoryLogic, state: Dictionary) -> void:
	if state.is_empty() or not fits(grid, t):
		return
	var art: String = GridView.lord_house_art(t)
	var castle: Rect2i = t.map.castle_rect()
	var tex: Texture2D = PixelArt.td_building(art)
	var rect: Rect2 = grid.sprite_rect(tex, Vector2(castle.position), Vector2(castle.size))
	var u: float = rect.size.x / tex.get_width()
	var fill := func(x: float, y: float, w: float, h: float, c: Color) -> void:
		ci.draw_rect(Rect2(rect.position + Vector2(x, y) * u, Vector2(w, h) * u), c * grid.modulate)
	if bool(state.get("curtain", false)):
		for at: Vector2 in WINDOWS:
			var h: float = BOARD_TOP - at.y if art == "manor_board" and at.x > DOOR_MID else WINDOW.y
			fill.call(at.x, at.y, WINDOW.x, h, CLOTH)
			for i in 4:
				fill.call(at.x + i * 3.0, at.y, 1.0, h, CLOTH_HI)
			fill.call(at.x + 5.5, at.y, 1.0, h, CLOTH_LO)
			fill.call(at.x, at.y, WINDOW.x, 1.0, CLOTH_LO)
	var open: int = int(state.get("open", SHUT))
	if open == SHUT:
		return
	var x0: float = DOOR_MID if open == HALF else DOOR_L
	var w0: float = DOOR_R - x0
	fill.call(x0, DOOR_Y, w0, DOOR_H, INSIDE)
	for step: Vector2 in [Vector2(4, 0), Vector2(2, 2)]:  # 아치의 계단진 모서리
		var left: float = maxf(x0, DOOR_L + step.x)
		fill.call(left, DOOR_TOP + step.y, DOOR_R - step.x - left, DOOR_Y - DOOR_TOP - step.y, INSIDE)
	if String(state.get("who", "")) != "":
		var sheet: Texture2D = PixelArt.walk_sheet(PixelArt.character(String(state.who)))
		var middle: float = PixelArt.walk_cell(sheet).x / 2.0
		var from_x: float = middle - 8.0  # 활짝 = 가운데, 한 짝 = 문틈에 얼굴 반쪽
		ci.draw_texture_rect_region(sheet, Rect2(rect.position + Vector2(x0, DOOR_TOP) * u, Vector2(w0, WHO_H) * u), Rect2(Vector2(from_x, WHO_TOP), Vector2(w0, WHO_H)), SHADE)
	fill.call(DOOR_R - 2.0, DOOR_Y, 2.0, DOOR_H, LEAF_DARK)
	if open == WIDE:
		fill.call(DOOR_L, DOOR_Y, 2.0, DOOR_H, LEAF)
