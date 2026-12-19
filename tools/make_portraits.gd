extends SceneTree
## 대화창 초상 만들기 (C-155): art/source/chat/*.jpg (864 × 1152, 흰 바탕) → assets/portraits/*.png
## 가장자리에서 이어진 흰 바탕만 투명으로 (안쪽 흰 장갑 · 셔츠는 그대로) · 가슴 위로 자름 · 절반 크기.
## 표정 id → 파일 표는 data/ui/portraits.json. 그림을 바꾸면 이 도구를 다시 돌릴 것.
## 실행: Godot_v4.7.2-stable_win64_console.exe --headless --path . --script res://tools/make_portraits.gd

const SRC: String = "res://art/source/chat/"
const OUT: String = "res://assets/portraits/"
## 원본 파일 → 저장 이름 (표정 id는 data/ui/portraits.json)
const FILES: Dictionary = {
	"image_d4ff978b.jpg": "sebas",
	"image_5040a343.jpg": "mirabel_flustered",
	"image_e597ea3.jpg": "mirabel_pout",
	"image_15da70e4.jpg": "mirabel_troubled",
	"image_585143b3.jpg": "mirabel_smug",
	"image_b83e27bb.jpg": "mirabel_cough",
	"image_b7bcb4c7.jpg": "mirabel_yawn",
}
## 가슴 위로 자를 줄 (원본 px): 위 · 높이
const CROP_TOP: int = 30
const CROP_H: int = 720
## 이 밝기 이상이고 색이 거의 없으면 바탕으로 봄
const WHITE: float = 0.9
const SCALE: float = 0.5


func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	for file: String in FILES:
		var img := Image.load_from_file(ProjectSettings.globalize_path(SRC + file))
		if img == null or img.is_empty():
			print("FAIL 못 읽음 ", file)
			continue
		img.convert(Image.FORMAT_RGBA8)
		var w: int = img.get_width()
		var h: int = mini(CROP_H, img.get_height() - CROP_TOP)
		img = img.get_region(Rect2i(0, CROP_TOP, w, h))
		_clear_background(img)
		img.resize(int(w * SCALE), int(h * SCALE), Image.INTERPOLATE_LANCZOS)
		var path: String = OUT + String(FILES[file]) + ".png"
		img.save_png(ProjectSettings.globalize_path(path))
		print("저장 ", path, " ", img.get_size())
	quit(0)


func _is_bg(c: Color) -> bool:
	return c.r >= WHITE and c.g >= WHITE and c.b >= WHITE and maxf(c.r, maxf(c.g, c.b)) - minf(c.r, minf(c.g, c.b)) < 0.08


## 가장자리에서 이어진 바탕만 투명 (위 · 왼쪽 · 오른쪽 변에서 채우기, 아래는 자른 몸이라 뺌) + 경계 한 겹은 반투명
func _clear_background(img: Image) -> void:
	var w: int = img.get_width()
	var h: int = img.get_height()
	var seen := PackedByteArray()
	seen.resize(w * h)
	var stack := PackedInt32Array()
	for x in w:
		stack.append(x)
	for y in h:
		stack.append(y * w)
		stack.append(y * w + w - 1)
	while not stack.is_empty():
		var i: int = stack[stack.size() - 1]
		stack.resize(stack.size() - 1)
		if seen[i] != 0:
			continue
		var x: int = i % w
		var y: int = i / w
		if not _is_bg(img.get_pixel(x, y)):
			continue
		seen[i] = 1
		img.set_pixel(x, y, Color(1, 1, 1, 0))
		if x > 0:
			stack.append(i - 1)
		if x < w - 1:
			stack.append(i + 1)
		if y > 0:
			stack.append(i - w)
		if y < h - 1:
			stack.append(i + w)
	# 경계: 투명 칸 옆의 밝은 칸은 밝은 만큼 반투명 (흰 테두리 줄이기)
	for y in h:
		for x in w:
			var i: int = y * w + x
			if seen[i] != 0:
				continue
			var near: bool = (x > 0 and seen[i - 1] != 0) or (x < w - 1 and seen[i + 1] != 0) or (y > 0 and seen[i - w] != 0) or (y < h - 1 and seen[i + w] != 0)
			if not near:
				continue
			var c: Color = img.get_pixel(x, y)
			var lum: float = (c.r + c.g + c.b) / 3.0
			c.a = clampf((1.0 - lum) / 0.25, 0.25, 1.0)
			img.set_pixel(x, y, c)
