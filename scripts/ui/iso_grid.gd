class_name IsoGrid
extends RefCounted
## 마름모 쿼터뷰 좌표 (C-007, 영지·필드 공용). 2:1 — 칸 (x, y) → 화면 x' = (x − y) × hw, y' = (x + y) × hh.
## hw·hh = 마름모 반 너비·반 높이 (화면 픽셀). 도트 타일은 32×16 (hw 16)이고 화면에서 2·3배로 늘려 그림.
## 영지는 칸 모서리 기준 (칸 (x, y)의 가운데 = (x + 0.5, y + 0.5)), 필드는 칸 가운데 기준 (정수 칸 = 마름모 가운데).

## 그림의 반 너비 (마름모 타일 32×16)
const ART_HW: float = 16.0


static func to_screen(cell: Vector2, hw: float, hh: float) -> Vector2:
	return Vector2((cell.x - cell.y) * hw, (cell.x + cell.y) * hh)


## 화면 → 칸 (소수)
static func to_cell_f(pos: Vector2, hw: float, hh: float) -> Vector2:
	var a: float = pos.x / hw
	var b: float = pos.y / hh
	return Vector2((a + b) / 2.0, (b - a) / 2.0)


## 화면 → 칸 (모서리 기준: 내림)
static func to_cell(pos: Vector2, hw: float, hh: float) -> Vector2i:
	var c: Vector2 = to_cell_f(pos, hw, hh)
	return Vector2i(floori(c.x), floori(c.y))


## 화면 → 칸 (가운데 기준: 반올림, 필드)
static func to_cell_round(pos: Vector2, hw: float, hh: float) -> Vector2i:
	var c: Vector2 = to_cell_f(pos, hw, hh)
	return Vector2i(roundi(c.x), roundi(c.y))


## 가운데가 center인 마름모 한 칸 (위 · 오른쪽 · 아래 · 왼쪽)
static func diamond(center: Vector2, hw: float, hh: float) -> PackedVector2Array:
	return PackedVector2Array([center + Vector2(0, -hh), center + Vector2(hw, 0), center + Vector2(0, hh), center + Vector2(-hw, 0)])


## 그리는 순서 키: 아래쪽(x + y가 큰 것)일수록 나중에 (가리는 쪽)
static func sort_key(cell: Vector2) -> float:
	return cell.x + cell.y + cell.x * 0.001
