extends SceneTree
## 그림 모음 시트: --script sheet.gd -- <출력.png> <배율> <png 경로...>
func _init() -> void:
	var a := OS.get_cmdline_user_args()
	var out: String = a[0]; var k: int = int(a[1]); var files: Array = Array(a.slice(2))
	var cols: int = 8; var cw: int = 0; var ch: int = 0
	var ims: Array = []
	for f in files:
		var im := Image.load_from_file(f); im.convert(Image.FORMAT_RGBA8); ims.append(im)
		cw = maxi(cw, im.get_width()); ch = maxi(ch, im.get_height())
	cw = (cw + 4) * k; ch = (ch + 4) * k
	var rows: int = (ims.size() + cols - 1) / cols
	var sh := Image.create(cw * mini(cols, ims.size()), ch * rows, false, Image.FORMAT_RGBA8)
	sh.fill(Color("6aa84f"))
	for i in ims.size():
		var im: Image = ims[i]
		im.resize(im.get_width() * k, im.get_height() * k, Image.INTERPOLATE_NEAREST)
		sh.blend_rect(im, Rect2i(Vector2i.ZERO, im.get_size()), Vector2i((i % cols) * cw + (cw - im.get_width()) / 2, (i / cols) * ch + ch - im.get_height() - 2 * k))
	sh.save_png(out)
	quit()
