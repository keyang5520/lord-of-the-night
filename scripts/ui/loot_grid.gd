class_name LootGrid
extends RefCounted
## 전리품 그림 칸 (C-094, screens.md ④ 전투 결과 · ⑤ 귀환 정산 1): 어두운 네모 칸 + 아이템 그림 + 오른쪽 아래 개수.
## 희귀 이상 금테, 장신구 · 칙령은 등급 색 테두리 + 왼쪽 위 등급 글자. 마우스 = 이름 · 설명 툴팁.
## 그림이 없는 건 색 도형 (재료 갈색 네모 · 귀중품 금 마름모 · 소모품 빨간 병 · 그 밖 회색 동그라미).
## 웹으로 치면 <ul class="loot"> 하나를 만들어 주는 함수.

const CELL: float = 56.0


## entries: [{id, count, name?, grade?, before?}]. before가 있으면 그 수에서 count까지 빨갛게 줄어드는 연출 (새벽 손실)
static func build(entries: Array[Dictionary]) -> HFlowContainer:
	var flow := HFlowContainer.new()
	flow.name = "LootGrid"
	flow.add_theme_constant_override("h_separation", 6)
	flow.add_theme_constant_override("v_separation", 6)
	for entry: Dictionary in entries:
		if int(entry.get("count", 0)) <= 0:
			continue
		flow.add_child(cell(entry))
	return flow


static func cell(entry: Dictionary) -> Control:
	var id: String = String(entry.id)
	var item: ItemData = _item(id)
	var grade: int = int(entry.get("grade", BattleTypes.Grade.COMMON))
	var box := LootCell.new()
	box.name = "Loot_" + id
	box.custom_minimum_size = Vector2(CELL, CELL)
	box.icon = PixelArt.icon(icon_id(id, String(entry.get("kind", ""))))
	box.kind = item.kind if item != null else -1
	box.color = _color(id)
	box.grade = grade
	box.count = int(entry.count)
	box.shown = float(entry.get("before", entry.count))
	var display: String = String(entry.get("name", item.display_name if item != null else TerritoryLogic.resource_name(id)))
	box.tooltip_text = display + ("\n" + item.description if item != null and item.description != "" else "") + \
		("\n새벽 손실: %d → %d" % [int(entry.before), int(entry.count)] if entry.has("before") else "")
	box.lost = entry.has("before")
	return box


## 그림 파일 이름: 장신구 · 칙령은 공통 그림 (C-095), 그 밖엔 id 그대로 (assets/pixel/icons/<id>.png)
static func icon_id(id: String, kind: String = "") -> String:
	if kind == "accessory" or kind == "edict":
		return kind
	return id


## 버튼 칸에 그림 올리기 (인벤토리 · 장비 격자): 위에 그림 (px, Nearest), 아래 글자. 그림이 없으면 아무것도 안 함 → false
static func put_icon(button: Button, id: String, kind: String = "", px: int = 32) -> bool:
	var tex: Texture2D = PixelArt.icon(icon_id(id, kind))
	if tex == null:
		return false
	button.icon = tex
	button.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	button.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
	button.expand_icon = true
	button.add_theme_constant_override("icon_max_width", px)
	return true


static func _item(id: String) -> ItemData:
	var path: String = "res://data/items/%s.tres" % id
	return load(path) if ResourceLoader.exists(path) else null


static func _color(id: String) -> Color:
	match id:
		"blood":
			return Color(0.8, 0.1, 0.15)
		"gold":
			return Color(0.95, 0.78, 0.25)
		"wood":
			return Color(0.55, 0.38, 0.2)
		"stone":
			return Color(0.6, 0.6, 0.62)
	return Color(0.6, 0.55, 0.5)


## 칸 하나 (그림은 코드로)
class LootCell extends Control:
	var icon: Texture2D
	var kind: int = -1
	var color: Color = Color.GRAY
	var grade: int = 0
	var count: int = 0
	## 지금 보이는 수 (새벽 손실이면 before → count로 줄어듦)
	var shown: float = 0.0:
		set(value):
			shown = value
			queue_redraw()
	var lost: bool = false

	func _ready() -> void:
		texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		mouse_filter = Control.MOUSE_FILTER_STOP
		if lost:  # 새벽 손실: 0.5초 뒤 1.2초 동안 빨갛게 줄어듦
			create_tween().tween_property(self, "shown", float(count), 1.2).set_delay(0.5)

	func _draw() -> void:
		var r := Rect2(Vector2.ZERO, size)
		draw_rect(r, Color(0.07, 0.05, 0.08))
		var border: Color = Color(1, 1, 1, 0.18)
		if grade >= BattleTypes.Grade.RARE:
			border = Color(1.0, 0.8, 0.3)
		draw_rect(r.grow(-1), border, false, 2.0 if grade >= BattleTypes.Grade.RARE else 1.0)
		var inner := Rect2(size * 0.18, size * 0.64)
		if icon != null:
			draw_texture_rect(icon, inner, false)
		else:
			var c: Vector2 = size / 2.0
			match kind:
				ItemData.Kind.MATERIAL:
					draw_rect(Rect2(c - Vector2(12, 10), Vector2(24, 20)), color.darkened(0.2))
				ItemData.Kind.VALUABLE:
					draw_colored_polygon(PackedVector2Array([c + Vector2(0, -13), c + Vector2(12, 0), c + Vector2(0, 13), c + Vector2(-12, 0)]), Color(0.95, 0.78, 0.25))
				ItemData.Kind.CONSUMABLE:
					draw_rect(Rect2(c + Vector2(-4, -14), Vector2(8, 6)), Color(0.8, 0.75, 0.7))
					draw_circle(c + Vector2(0, 3), 10, Color(0.8, 0.15, 0.2))
				_:
					draw_circle(c, 12, color)
		var font: Font = get_theme_default_font()
		var label: String = GRADE_NAMES_TEXT.get(grade, "")
		if label != "":
			draw_string(font, Vector2(3, 12), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(1.0, 0.8, 0.3))
		var n: int = roundi(shown)
		var text: String = str(n)
		var text_color: Color = Color(1.0, 0.4, 0.4) if lost and n > count else (Color(1.0, 0.6, 0.6) if lost else Color.WHITE)
		var w: float = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x
		draw_string_outline(font, Vector2(size.x - w - 4, size.y - 4), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, 3, Color.BLACK)
		draw_string(font, Vector2(size.x - w - 4, size.y - 4), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, text_color)

	const GRADE_NAMES_TEXT: Dictionary = {BattleTypes.Grade.RARE: "희귀", BattleTypes.Grade.UNIQUE: "고유"}
