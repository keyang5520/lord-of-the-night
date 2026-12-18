class_name BattleBackdrop
extends Control
## 사냥 전투 배경 (C-094, 도형 단계): 지역마다 밤 하늘 + 실루엣 + 앞쪽 어두운 땅. C-013 B안 팔레트 (검붉은 밤 · 보라 그림자).
## 그림이 생기면 docs/art/source/ 배경 1장으로 바꿈. 웹으로 치면 <canvas> 배경 한 장.

enum Kind { FOREST, FIELD, MINE, GRAVE }

var kind: Kind = Kind.FOREST


## 밤 지도 영지 (C-097 · C-117: 서 숲 · 동 들판 · 남 무덤 · 북 광산) → 배경 종류. 영지가 없으면 구역 id 앞말 · 옛 걷는 필드 지대 id로 (모르면 숲)
static func kind_for(zone: String, realm: String = "") -> Kind:
	match realm if realm != "" else zone.get_slice("_", 0):
		"west":
			return Kind.FOREST
		"east":
			return Kind.FIELD
		"south":
			return Kind.GRAVE
		"north":
			return Kind.MINE
	if zone in ["mine", "dwarf_border", "dwarf_keep", "mountain", "tunnel"]:
		return Kind.MINE
	if zone in ["chapel", "graveyard", "ruins", "ossuary", "crypt", "monastery"]:
		return Kind.GRAVE
	if zone in ["plains", "bandit_camp", "bandit_fort", "highway", "checkpoint"]:
		return Kind.FIELD
	return Kind.FOREST


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(queue_redraw)


func _draw() -> void:
	var w: float = size.x
	var h: float = size.y
	var horizon: float = h * 0.56
	var bands: int = 12
	var top: Color = Color(0.04, 0.03, 0.08) if kind != Kind.MINE else Color(0.05, 0.04, 0.05)
	var low: Color = Color(0.2, 0.07, 0.12) if kind != Kind.MINE else Color(0.16, 0.1, 0.08)
	for i in bands:  # 하늘 (위 어둡게 → 지평선 검붉게)
		draw_rect(Rect2(0, horizon * i / bands, w, horizon / bands + 1), top.lerp(low, float(i) / bands))
	match kind:
		Kind.FOREST:
			draw_circle(Vector2(w * 0.78, h * 0.14), 26, Color(0.9, 0.85, 0.75, 0.85))
			for layer in 2:
				var c: Color = Color(0.08, 0.05, 0.1) if layer == 0 else Color(0.04, 0.03, 0.06)
				var base: float = horizon + layer * 10.0
				var x: float = -20.0 + layer * 37.0
				while x < w + 40:
					var tree_h: float = 120.0 + fmod(x * 7.3, 90.0) + layer * 30.0
					draw_colored_polygon(PackedVector2Array([Vector2(x, base), Vector2(x + 26, base - tree_h), Vector2(x + 52, base)]), c)
					x += 46.0 + fmod(x * 3.1, 24.0)
		Kind.FIELD:
			draw_circle(Vector2(w * 0.2, h * 0.15), 22, Color(0.9, 0.85, 0.75, 0.8))
			var hills := PackedVector2Array([Vector2(0, horizon)])
			for i in 9:
				hills.append(Vector2(w * i / 8.0, horizon - 30.0 - 25.0 * sin(i * 1.3)))
			hills.append(Vector2(w, horizon))
			draw_colored_polygon(hills, Color(0.1, 0.06, 0.1))
			draw_rect(Rect2(w * 0.62, horizon - 90, 34, 90), Color(0.06, 0.04, 0.07))  # 무너진 탑
			draw_colored_polygon(PackedVector2Array([Vector2(w * 0.62, horizon - 90), Vector2(w * 0.62 + 17, horizon - 120), Vector2(w * 0.62 + 34, horizon - 90)]), Color(0.06, 0.04, 0.07))
		Kind.GRAVE:  # 남 · 교회와 무덤 (C-097): 회색 묘비 · 창백한 녹색 빛 · 무너진 예배당
			draw_circle(Vector2(w * 0.7, h * 0.13), 22, Color(0.8, 0.9, 0.85, 0.7))
			draw_rect(Rect2(w * 0.12, horizon - 150, 46, 150), Color(0.07, 0.07, 0.08))  # 예배당 탑
			draw_colored_polygon(PackedVector2Array([Vector2(w * 0.12, horizon - 150), Vector2(w * 0.12 + 23, horizon - 190), Vector2(w * 0.12 + 46, horizon - 150)]), Color(0.07, 0.07, 0.08))
			var x: float = 20.0
			while x < w:
				var tall: float = 28.0 + fmod(x * 5.7, 22.0)
				draw_circle(Vector2(x + 9, horizon - tall * 0.5), 22.0, Color(0.5, 0.9, 0.6, 0.05))
				draw_rect(Rect2(x, horizon - tall, 18, tall), Color(0.16, 0.17, 0.18))
				draw_circle(Vector2(x + 9, horizon - tall), 9.0, Color(0.16, 0.17, 0.18))
				x += 58.0 + fmod(x * 2.3, 40.0)
		Kind.MINE:
			draw_colored_polygon(PackedVector2Array([Vector2(0, horizon), Vector2(w * 0.2, h * 0.12), Vector2(w * 0.45, horizon * 0.7),
				Vector2(w * 0.7, h * 0.08), Vector2(w, horizon * 0.6), Vector2(w, horizon)]), Color(0.1, 0.08, 0.08))
			for x in [w * 0.15, w * 0.85]:  # 기둥 · 등불
				draw_rect(Rect2(x - 8, h * 0.2, 16, horizon - h * 0.2), Color(0.18, 0.12, 0.08))
				draw_circle(Vector2(x, h * 0.3), 7, Color(1.0, 0.65, 0.25, 0.9))
				draw_circle(Vector2(x, h * 0.3), 22, Color(1.0, 0.55, 0.2, 0.1))
	draw_rect(Rect2(0, horizon, w, h - horizon), Color(0.07, 0.05, 0.06))  # 앞쪽 어두운 땅
	draw_rect(Rect2(0, horizon, w, 3), Color(0.25, 0.1, 0.12, 0.6))
	draw_rect(Rect2(0, h - 130, w, 130), Color(0, 0, 0, 0.35))  # 카드 줄 뒤
