extends SceneTree
## 낮 영지의 풀밭 · 돌 광장 그림 만들기: godot --headless --path . --script tools/building_art/day_ground.gd
## → assets/pixel/td/tiles/day_grass.png (48칸마다 되풀이, 이음매 없음) · assets/pixel/td/fallen/lord_yard.png
## 색과 모양의 원본은 day_town/ground.py. 흙길은 이웃 칸을 봐야 해서 게임이 그림 (scripts/territory/town_ground.gd)

const GRASS: Array[Color] = [Color("2d6a42"), Color("41864a"), Color("5aa150"), Color("76ba58"), Color("98cf66"), Color("c2e27e")]
const PAVE: Array[Color] = [Color("6d6472"), Color("8c8288"), Color("b0a6a4"), Color("cbc1b6"), Color("ded5c6"), Color("efe8d8")]
const SIDE: int = 768
const YARD := Vector2i(392, 236)


func _init() -> void:
	_grass().save_png(ProjectSettings.globalize_path("res://assets/pixel/td/tiles/day_grass.png"))
	_yard().save_png(ProjectSettings.globalize_path("res://assets/pixel/td/fallen/lord_yard.png"))
	quit()


## 되풀이되는 부드러운 얼룩 (w×w 점, cells = 한 변의 격자 수)
func _noise(w: int, h: int, cells: int, salt: int) -> PackedFloat32Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = salt
	var g := PackedFloat32Array()
	for i in cells * cells:
		g.append(rng.randf())
	var step: float = float(maxi(w, h)) / cells
	var out := PackedFloat32Array()
	out.resize(w * h)
	for y in h:
		var gy: float = y / step
		var y0: int = int(gy)
		var fy: float = smoothstep(0.0, 1.0, gy - y0)
		var a: int = (y0 % cells) * cells
		var b: int = ((y0 + 1) % cells) * cells
		for x in w:
			var gx: float = x / step
			var x0: int = int(gx)
			var fx: float = smoothstep(0.0, 1.0, gx - x0)
			var x1: int = (x0 + 1) % cells
			x0 %= cells
			out[y * w + x] = lerpf(lerpf(g[a + x0], g[a + x1], fx), lerpf(g[b + x0], g[b + x1], fx), fy)
	return out


func _grass() -> Image:
	var img := Image.create_empty(SIDE, SIDE, false, Image.FORMAT_RGBA8)
	var big: PackedFloat32Array = _noise(SIDE, SIDE, 7, 1)
	var mid: PackedFloat32Array = _noise(SIDE, SIDE, 17, 2)
	var small: PackedFloat32Array = _noise(SIDE, SIDE, 51, 3)
	var low: Color = GRASS[1].lerp(GRASS[2], 0.55)
	var half: Color = GRASS[2].lerp(GRASS[3], 0.5)
	var lie := PackedFloat32Array()
	lie.resize(SIDE * SIDE)
	for i in SIDE * SIDE:
		var v: float = big[i] * 0.5 + mid[i] * 0.32 + small[i] * 0.18
		lie[i] = v
		img.set_pixel(i % SIDE, i / SIDE, GRASS[3] if v > 0.6 else half if v > 0.5 else GRASS[2] if v >= 0.38 else low)
	var rng := RandomNumberGenerator.new()
	rng.seed = 4
	var px := func(x: int, y: int, c: Color) -> void: img.set_pixel(posmod(x, SIDE), posmod(y, SIDE), c)
	for i in 2900:  # 풀포기
		var x: int = rng.randi_range(0, SIDE - 1)
		var y: int = rng.randi_range(0, SIDE - 1)
		if rng.randf() < 0.66:
			var c: Color = GRASS[4] if lie[y * SIDE + x] > 0.5 else GRASS[3]
			for at: Vector2i in [Vector2i(0, 0), Vector2i(0, -1), Vector2i(-1, -1), Vector2i(2, 0), Vector2i(2, -1)]:
				px.call(x + at.x, y + at.y, c)
			for at: Vector2i in [Vector2i(1, 0), Vector2i(0, 1), Vector2i(2, 1)]:
				px.call(x + at.x, y + at.y, GRASS[1])
		else:
			px.call(x, y, GRASS[1])
			px.call(x + 1, y, GRASS[1])
			px.call(x + 2, y - 1, GRASS[1])
	var petals: Array[Color] = [Color8(250, 244, 230), Color8(255, 218, 104), Color8(240, 128, 150), Color8(196, 150, 240)]
	for i in 42:  # 꽃무리
		var cx: int = rng.randi_range(0, SIDE - 1)
		var cy: int = rng.randi_range(0, SIDE - 1)
		var c: Color = petals[rng.randi_range(0, 3)]
		for k in rng.randi_range(3, 8):
			var x: int = cx + int(rng.randfn() * 9.0)
			var y: int = cy + int(rng.randfn() * 6.0)
			px.call(x, y + 2, GRASS[1])
			px.call(x - 1, y, c)
			px.call(x + 1, y, c)
			px.call(x, y - 1, c)
			px.call(x, y + 1, c.darkened(0.15))
			px.call(x, y, Color8(255, 226, 120) if c.b8 > 120 else Color8(214, 130, 50))
	return img


## 영주 집 앞 둥근 포석: 한가운데에서 고리로 퍼지는 돌, 틈에 풀
func _yard() -> Image:
	var img := Image.create_empty(YARD.x, YARD.y, false, Image.FORMAT_RGBA8)
	var mid := Vector2(YARD) / 2.0
	var wob: PackedFloat32Array = _noise(YARD.x, YARD.y, 39, 15)
	var moss: PackedFloat32Array = _noise(YARD.x, YARD.y, 56, 19)
	for y in YARD.y:
		for x in YARD.x:
			var d := Vector2((x - mid.x) / 190.0, (y - mid.y) / 112.0)
			var i: int = y * YARD.x + x
			var far: float = d.length() + (wob[i] - 0.5) * 0.1
			if far >= 1.0:
				continue
			var r: float = d.length() * 112.0
			var ring: int = int(r / 9.0)
			var count: int = maxi(6, int((ring * 9 + 4) * TAU / 15.0))
			var u: float = (d.angle() + PI) / TAU * count + (ring % 2) * 0.5
			var stone: int = hash(Vector2i(int(u) % count, ring)) & 0xffff
			var fr: float = fmod(r, 9.0)
			var joint: bool = fr < 1.1 or fmod(u, 1.0) < 0.085
			if far > 0.88 and stone % 4 == 0:  # 가장자리는 군데군데 빠짐 (풀이 보임)
				continue
			var tone: float = 2.9 + (1.0 if stone % 5 == 0 else -0.9 if stone % 5 == 1 else 0.0)
			if (fr > 7.2 and y < mid.y) or (fr < 2.2 and y >= mid.y):
				tone += 0.9
			var c: Color = PAVE[clampi(roundi(tone), 0, 5)]
			if joint:
				c = PAVE[1].lerp(GRASS[1], 0.6) if moss[i] + d.length() * 0.45 > 0.86 else PAVE[1]
			img.set_pixel(x, y, c)
	return img
