extends SceneTree
func _init() -> void:
	var a := OS.get_cmdline_user_args()
	var im := Image.load_from_file(a[0]); im.convert(Image.FORMAT_RGBA8)
	var r := im.get_region(Rect2i(int(a[2]), int(a[3]), int(a[4]), int(a[5])))
	r.resize(r.get_width() * 8, r.get_height() * 8, Image.INTERPOLATE_NEAREST)
	r.save_png(a[1]); quit()
