extends SceneTree
## 감찰관 오토 · 서기 루카 그림 (C-209): 영지민 그림 (farmer · boy)의 색을 바꿔 16×32 캐릭터 + 위 반을 키운 대화창 초상을 만듦.
## 돌리기: Godot --headless --path . --script res://tools/make_audit_faces.gd → 그다음 --import

const OUT: String = "res://assets/pixel/characters/%s.png"
const FACE: String = "res://assets/portraits/%s.png"
## 색상 구간 [색상 최소 · 최대, 채도 최소, 바꿀 색상, 채도 ×, 밝기 ×]
const LOOKS: Dictionary = {
	"otto": {"from": "farmer", "hue": [[0.23, 0.45, 0.2, 0.62, 0.75, 0.55], [0.10, 0.17, 0.35, 0.62, 0.8, 0.34]]},
	"luka": {"from": "boy", "hue": [[0.05, 0.09, 0.7, 0.45, 0.45, 0.62], [0.10, 0.17, 0.45, 0.06, 0.7, 0.55]]},
}


func _initialize() -> void:
	for id: String in LOOKS:
		var look: Dictionary = LOOKS[id]
		var img: Image = (load("res://assets/pixel/characters/residents/%s.png" % look.from) as Texture2D).get_image()
		img.convert(Image.FORMAT_RGBA8)
		for y in img.get_height():
			for x in img.get_width():
				var c: Color = img.get_pixel(x, y)
				if c.a < 0.1:
					continue
				for h: Array in look.hue:
					if c.h >= h[0] and c.h <= h[1] and c.s >= h[2] and not (id == "luka" and y > 13 and h[0] == 0.10) and not (id == "otto" and y > 13 and h[0] == 0.10):
						img.set_pixel(x, y, Color.from_hsv(h[3], clampf(c.s * h[4], 0, 1), clampf(c.v * h[5], 0, 1), c.a))
						break
		if id == "otto":  # 회색 콧수염 · 금색 단추
			for x in range(6, 10):
				img.set_pixel(x, 12, Color("b9b4ac"))
			for y in [17, 19]:
				img.set_pixel(8, y, Color("e6c25a"))
		else:  # 품에 안은 장부
			for y in range(17, 22):
				for x in range(5, 11):
					img.set_pixel(x, y, Color("7a4a2a") if x in [5, 10] or y in [17, 21] else Color("e8dcc0"))
		img.save_png(OUT % id)
		var bust: Image = img.get_region(Rect2i(0, 0, 16, 21))
		bust.resize(16 * 12, 21 * 12, Image.INTERPOLATE_NEAREST)
		bust.save_png(FACE % id)
	quit()
