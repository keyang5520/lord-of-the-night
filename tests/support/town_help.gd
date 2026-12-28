extends RefCounted
## 영지를 다루는 테스트 · 리포트가 같이 쓰는 작은 손

## 쉬는 사람 한 명을 빈 건축소 칸으로. 빈 칸이 없거나 사람이 없으면 false
static func add_builder(t: TerritoryLogic) -> bool:
	for b in t.buildings:
		if b.id == "carpenter" and b.days_left == 0 and t.book.free_seats(b) > 0:
			return t.book.seat_best(b)
	return false


## 칸 가운데의 화면 좌표 (GridView 안)
static func cell_center(grid: GridView, cell: Vector2) -> Vector2:
	return grid.cell_to_screen(cell + Vector2(0.5, 0.5))
