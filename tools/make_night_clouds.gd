extends SceneTree
## 밤 지도의 구름 무늬 (assets/pixel/night_map/clouds.png)를 만듦: 256×256 겹 셋을 세로로 쌓은 것. 사방으로 이어짐.
## 눈으로 보는 그림이 아니라 night_ground.gdshader가 읽는 표: 빨강 · 초록 = 이 점에서 덩이 한가운데까지 (+128), 파랑 = 밝기 다섯 단계, 알파 = 덩이 반지름 × 8
## 실행: Godot --headless --path . --script res://tools/make_night_clouds.gd (그다음 --import)

const SIDE: int = 256
const LAYERS: int = 3
const OUT: String = "res://assets/pixel/night_map/clouds.png"
## 덩이를 옆으로 퍼진 타원으로 (셰이더의 FLAT과 같은 값)
const FLAT: float = 1.25
const BAYER: Array[int] = [0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5]
## [한 줄 개수, 가장 작은 반지름, 가장 큰 반지름, 솟은 높이]
const PUFFS: Array[Array] = [[8, 18.0, 25.0, 0.0], [11, 9.0, 14.0, 9.0]]


func _initialize() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var out := Image.create(SIDE, SIDE * LAYERS, false, Image.FORMAT_RGBA8)
	for layer in LAYERS:
		_paint(out, layer, rng)
	print("clouds.png: %s" % error_string(out.save_png(ProjectSettings.globalize_path(OUT))))
	quit()


func _paint(out: Image, layer: int, rng: RandomNumberGenerator) -> void:
	var top := PackedFloat32Array()
	top.resize(SIDE * SIDE)
	for kind: Array in PUFFS:
		var row: int = kind[0]
		var cell: float = float(SIDE) / row
		for i in row * row:
			var at := Vector2((i % row + rng.randf()) * cell, (i / row + rng.randf()) * cell).floor()
			var r: float = rng.randf_range(kind[1], kind[2])
			var lift: float = float(kind[3]) + rng.randf() * 7.0
			for y in range(-int(r), int(r) + 1):
				for x in range(-int(r), int(r) + 1):
					var d: float = Vector2(x, y * FLAT).length() / r
					if d >= 1.0:
						continue
					var up: float = sqrt(1.0 - d * d)
					var p := Vector2i(posmod(int(at.x) + x, SIDE), posmod(int(at.y) + y, SIDE))
					var height: float = lift + up * r
					if height <= top[p.y * SIDE + p.x]:
						continue
					top[p.y * SIDE + p.x] = height
					# 왼쪽 위 달빛 · 아래 가장자리는 그늘
					var light: float = Vector3(x / r, y * FLAT / r, up).dot(Vector3(-0.42, -0.72, 0.55)) * 0.4 + 0.33 - pow(d, 6.0) * 0.16
					var tone: int = clampi(floori(light * 5.0 + ((BAYER[(p.y & 3) * 4 + (p.x & 3)] + 0.5) / 16.0 - 0.5) * 0.6), 0, 4)
					out.set_pixel(p.x, p.y + layer * SIDE, Color8(128 - x, 128 - y, tone * 63, int(r * 8.0)))
