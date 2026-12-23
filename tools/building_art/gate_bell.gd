extends SceneTree
## 갈림길 면접 종 (C-220) 36×48 석 장: 돌받침 위 나무 기둥 둘 + 널지붕 + 놋쇠 종. 0 = 가만히 · 1 = 왼쪽 · 2 = 오른쪽으로 기움.
## godot --headless --path . --script res://tools/building_art/gate_bell.gd -- <td/objects 폴더>

const BRASS := [Color("fff0a8"), Color("ffcf4a"), Color("d8922e"), Color("8e5222")]
const ROPE := Color("e8cf9a")
const SHADOW := Color(0.08, 0.12, 0.2, 0.35)

var P: GDScript


func _init() -> void:
	P = load(get_script().resource_path.get_base_dir() + "/paint.gd")
	var dir: String = OS.get_cmdline_user_args()[0]
	for i in 3:
		(_draw([0, -1, 1][i]) as Image).save_png("%s/gate_bell_%d.png" % [dir, i])
	quit()


func _draw(lean: int) -> Image:
	var p = P.new(36, 48, 1)
	var wood: Array = P.WOOD
	var stone: Array = P.STONE
	# 기둥 둘 · 돌받침
	for x: int in [5, 27]:
		p.n_rect(x, 14, 4, 29, wood[1])
		p.n_rect(x, 14, 1, 29, wood[0])
		p.n_rect(x + 3, 14, 1, 29, wood[2])
		p.n_rect(x - 1, 40, 6, 4, stone[1])
		p.n_rect(x - 1, 40, 6, 1, stone[0])
		p.n_rect(x - 1, 43, 6, 1, stone[2])
	# 가로 들보
	p.n_rect(4, 14, 28, 3, wood[1])
	p.n_rect(4, 14, 28, 1, wood[0])
	p.n_rect(4, 16, 28, 1, wood[2])
	_bell(p, lean)
	# 널지붕 (앞쪽 면 + 어두운 처마)
	for y in range(4, 14):
		var half: int = 7 + (y - 4)
		p.n_rect(18 - half, y, half * 2, 1, P.RED[0] if y < 6 else (P.RED[2] if y == 13 or y == 9 else P.RED[1]))
	p.n_rect(16, 2, 4, 3, P.GOLD)
	p.outline()
	for y in 48:
		for x in 36:
			var dx: float = (x + 0.5 - 18.0) / 16.0
			var dy: float = (y + 0.5 - 44.0) / 3.0
			if dx * dx + dy * dy <= 1.0 and p.img.get_pixel(x, y).a == 0.0:
				p.img.set_pixel(x, y, SHADOW)
	return p.img


## 놋쇠 종: 위는 좁고 아래로 퍼짐. 기울면 아래로 갈수록 옆으로 밀림, 추는 반대쪽으로 늦게 따라옴
func _bell(p, lean: int) -> void:
	var halves: Array[int] = [2, 4, 5, 5, 6, 6, 6, 7, 7, 8, 9]
	p.n_rect(17, 17, 2, 2, wood_dark())
	for i in halves.size():
		var h: int = halves[i]
		var cx: int = 18 + roundi(lean * i * 0.5)
		var y: int = 19 + i
		for x in range(cx - h, cx + h):
			var u: float = float(x - cx + h) / float(h * 2)
			var c: Color = BRASS[0] if u > 0.18 and u < 0.34 else (BRASS[1] if u < 0.6 else (BRASS[2] if u < 0.85 else BRASS[3]))
			if i == halves.size() - 1 or i == 7:
				c = BRASS[3] if i == 7 else (BRASS[2] if u > 0.4 else BRASS[1])
			p.n_px(x, y, c)
	var end: int = 18 + lean * 3
	p.n_rect(end - 1, 30, 3, 2, BRASS[3])   # 추
	for y in range(32, 39):   # 당기는 줄
		p.n_px(end + (1 if y % 3 == 0 else 0), y, ROPE)
	p.n_rect(end - 1, 39, 3, 2, ROPE)


func wood_dark() -> Color:
	return P.WOOD[2]
