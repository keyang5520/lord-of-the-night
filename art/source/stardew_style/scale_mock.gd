extends SceneTree
## 사람 키 대비 건물 크기 비교 (시험): 사람 | 지금 오두막 1배 | 2배 | 3배 | 2배로 새로 그린 샘플(영주 집 · 상점)
func L(p: String) -> Image:
	var im := Image.load_from_file(ProjectSettings.globalize_path(p)); im.convert(Image.FORMAT_RGBA8); return im
func up(im: Image, k: int) -> Image:
	var r: Image = im.duplicate(); r.resize(im.get_width() * k, im.get_height() * k, Image.INTERPOLATE_NEAREST); return r
func _init() -> void:
	var D := "res://art/source/stardew_style/"
	var person := L(D + "people/farmer.png")
	var girl := L(D + "people/girl.png")
	var house := L("res://assets/pixel/td/buildings/house.png")
	var scene := L(D + "v1_scene.png")
	var nw := L(D + "new_scene.png")
	var manor := nw.get_region(Rect2i(40, 16, 96, 88))
	var shop := nw.get_region(Rect2i(222, 34, 64, 70))
	var groups: Array = [[house], [up(house, 2)], [up(house, 3)], [manor], [shop]]
	var gap := 10
	var W := 0
	for g in groups:
		W += g[0].get_width() + 16 + gap * 2
	var H := 150
	var base := H - 8
	var img := Image.create(W, H, false, Image.FORMAT_RGBA8)
	img.fill(Color("78c244"))
	var x := gap
	for i in groups.size():
		var b: Image = groups[i][0]
		img.blend_rect(b, Rect2i(Vector2i.ZERO, b.get_size()), Vector2i(x, base - b.get_height()))
		var p: Image = person if i % 2 == 0 else girl
		var px := x + b.get_width() + 2
		img.blend_rect(p, Rect2i(0, 0, 16, 24), Vector2i(px, base - 24))
		x += b.get_width() + 16 + gap * 2
		if i < groups.size() - 1:
			img.fill_rect(Rect2i(x - gap, 0, 2, H), Color("2a2a30"))
	img.fill_rect(Rect2i(0, base, W, 1), Color(0, 0, 0, 0.15))
	img.resize(W * 3, H * 3, Image.INTERPOLATE_NEAREST)
	img.save_png(ProjectSettings.globalize_path(D + "scale_compare.png"))
	print("ok ", W, "x", H)
	quit()
