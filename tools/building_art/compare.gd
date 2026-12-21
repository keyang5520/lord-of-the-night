extends SceneTree
## 비교: 위 줄 = 지금 그림, 아래 줄 = 새 그림 (x5, 풀밭 위)
func _init() -> void:
	var a := OS.get_cmdline_user_args()
	var old_dir: String = a[0]; var new_dir: String = a[1]; var out: String = a[2]
	var ids: Array = Array(a.slice(3))
	var K := 5; var cell := 52*K; var rowh := 70*K
	var sh := Image.create(cell*ids.size(), rowh*2, false, Image.FORMAT_RGBA8)
	sh.fill(Color("4b7a3c"))
	for k in ids.size():
		for r in 2:
			var path: String = (old_dir if r == 0 else new_dir) + "/" + ids[k] + ".png"
			if not FileAccess.file_exists(path): continue
			var im := Image.load_from_file(path); im.convert(Image.FORMAT_RGBA8)
			var w := im.get_width(); var h := im.get_height()
			im.resize(w*K, h*K, Image.INTERPOLATE_NEAREST)
			sh.blend_rect(im, Rect2i(0,0,w*K,h*K), Vector2i(k*cell + (cell-w*K)/2, (r+1)*rowh - h*K - 4*K))
	sh.save_png(out)
	quit()
