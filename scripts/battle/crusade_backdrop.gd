class_name CrusadeBackdrop
extends Control
## 교단의 진격 배경 (C-057 ⑥): 내 영지 지도의 영주 집 앞마당을 밤 색으로 그림. 전투 칸들 뒤에 깔림.
## 영주 집 · 도로 · 건물 · 방어선(반경 12칸) · 방어 시설 (멀쩡 = 밝게, 부서짐 = 붉게 + 연기). 화면 표시만, 규칙은 모름.

const VIEW_RADIUS: float = 18.0
const GROUND: Color = Color(0.05, 0.06, 0.11)
const ROAD: Color = Color(0.16, 0.17, 0.24)
const BUILDING: Color = Color(0.17, 0.15, 0.22)
const CASTLE: Color = Color(0.32, 0.12, 0.22)
const LINE: Color = Color(0.9, 0.75, 0.4, 0.35)
const FACILITY: Color = Color(0.95, 0.75, 0.35)
const BROKEN: Color = Color(0.85, 0.2, 0.15)
const SMOKE: Color = Color(0.5, 0.5, 0.55, 0.35)

var territory: TerritoryLogic
## 끝난 뒤 연출: 부서진 시설 · 반파 건물 위에 연기
var aftermath: bool = false


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(queue_redraw)


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), GROUND)
	if territory == null:
		return
	var center: Vector2 = territory.castle_center()
	var cell: float = minf(size.x, size.y) / (VIEW_RADIUS * 2.0)
	var origin: Vector2 = size / 2.0 - center * cell
	var lo: Vector2i = Vector2i(floori(center.x - VIEW_RADIUS * 1.8), floori(center.y - VIEW_RADIUS))
	var hi: Vector2i = Vector2i(ceili(center.x + VIEW_RADIUS * 1.8), ceili(center.y + VIEW_RADIUS))
	for key: String in territory.roads:
		var parts: PackedStringArray = key.split(",")
		if parts.size() != 2:
			continue
		var c := Vector2i(int(parts[0]), int(parts[1]))
		if c.x >= lo.x and c.x <= hi.x and c.y >= lo.y and c.y <= hi.y:
			draw_rect(Rect2(origin + Vector2(c) * cell, Vector2(cell, cell)), ROAD)
	var castle: Rect2i = territory.map.castle_rect()
	if castle.size != Vector2i.ZERO:
		draw_rect(Rect2(origin + Vector2(castle.position) * cell, Vector2(castle.size) * cell), CASTLE)
	draw_arc(origin + center * cell, territory.rules.defense_radius * cell, 0.0, TAU, 64, LINE, 2.0)
	for b: Dictionary in territory.buildings:
		var data: BuildingData = TerritoryLogic.building_data(String(b.id))
		if data == null:
			continue
		var rect := Rect2(origin + Vector2(b.pos) * cell, Vector2(data.size) * cell)
		if not Rect2(Vector2.ZERO, size).intersects(rect):
			continue
		var damaged: bool = String(b.get("damaged", "")) != ""
		var defense: bool = TerritoryLogic.DEFENSE_IDS.has(b.id)
		var color: Color = BUILDING
		if defense:
			color = FACILITY if territory.in_defense_line(b) else FACILITY.darkened(0.6)
		if damaged:
			color = BROKEN
		draw_rect(rect.grow(-1.0), color)
		if b.id == "torch_pillar" and not damaged:
			draw_circle(rect.get_center(), cell * 1.6, Color(1.0, 0.55, 0.2, 0.18))
		if damaged and aftermath:
			for i in 3:
				draw_circle(rect.get_center() + Vector2(i * cell * 0.4, -cell * (0.8 + i * 0.7)), cell * (0.6 + i * 0.3), SMOKE)
