extends SceneTree
func _init() -> void:
	var a := OS.get_cmdline_user_args()
	var out := Image.create(400, 140, false, Image.FORMAT_RGBA8)
	out.fill(Color("78c244"))
	var x := 4
	for f in ["tree","tree2","rock"]:
		var im := Image.load_from_file("res://assets/pixel/td/objects/%s.png" % f)
		var o := Image.load_from_file("res://art/source/backup_pre_hires/objects/%s.png" % f)
		out.blend_rect(o, Rect2i(Vector2i.ZERO, o.get_size()), Vector2i(x, 130 - o.get_height()))
		x += o.get_width() + 4
		out.blend_rect(im, Rect2i(Vector2i.ZERO, im.get_size()), Vector2i(x, 130 - im.get_height()))
		x += im.get_width() + 12
	out.resize(1200, 420, Image.INTERPOLATE_NEAREST)
	out.save_png(a[0])
	quit()
