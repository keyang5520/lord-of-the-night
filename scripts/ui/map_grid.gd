class_name MapGrid
extends RefCounted
## 네모 칸 3/4 시점 좌표 (C-008, 영지·필드 공용): 칸 (x, y) → 화면 (x × 칸, y × 칸). 바닥은 정사각형,
## 건물·나무는 앞면이 위로 솟음 → 아래 줄일수록 나중에 그려서 위 줄을 가림.
## 영지는 칸 모서리 기준 (칸 (x, y)의 가운데 = (x + 0.5, y + 0.5)), 필드는 칸 가운데 기준 (정수 칸 = 칸 가운데).

## 도트 그림 한 칸 (16×16). 화면에서 1·2·3배 정수 확대
const ART_CELL: float = 16.0


static func to_screen(cell: Vector2, cs: float) -> Vector2:
	return cell * cs


## 화면 → 칸 (소수)
static func to_cell_f(pos: Vector2, cs: float) -> Vector2:
	return pos / cs


## 화면 → 칸 (모서리 기준: 내림)
static func to_cell(pos: Vector2, cs: float) -> Vector2i:
	return Vector2i(floori(pos.x / cs), floori(pos.y / cs))


## 화면 → 칸 (가운데 기준: 반올림, 필드)
static func to_cell_round(pos: Vector2, cs: float) -> Vector2i:
	return Vector2i(roundi(pos.x / cs), roundi(pos.y / cs))


## 그리는 순서 키: 바닥 아래 끝 줄(bottom)이 큰 것이 나중, 같은 줄은 왼쪽부터
static func sort_key(bottom: float, x: float) -> float:
	return bottom * 1000.0 + x
