## 성벽 영지 64×40 한 장 (2026-12-11). 성벽(L)이 둘레를 두르고, 위 가운데 영주 집(C 4×4), 아래 가운데 성문(P 2칸, 밤 사냥 출발).
## 땅에 자원 없음 (숲 · 바위 · 강 · 늪 · 폐허 없음): 나무 · 돌은 벌목장 · 채석장 건물이 만듦.
## 실행: Godot --headless --path . --script res://tools/make_home_walled.gd   → data/territory/home_walled.tres
extends SceneTree

const W: int = 64
const H: int = 40
const CASTLE := Rect2i(30, 2, 4, 4)
const GATE := Rect2i(31, 39, 2, 1)


func _init() -> void:
	var rows := PackedStringArray()
	for y in H:
		var row: String = ""
		for x in W:
			var c := Vector2i(x, y)
			if GATE.has_point(c):
				row += "P"
			elif x == 0 or y == 0 or x == W - 1 or y == H - 1:
				row += "L"
			elif CASTLE.has_point(c):
				row += "C"
			else:
				row += "."
		rows.append(row)
	var m := TerritoryMapData.new()
	m.id = "home_walled"
	m.display_name = "영지"
	m.rows = rows
	m.ruins = []
	m.zones = []
	m.walled = true
	var err: int = ResourceSaver.save(m, "res://data/territory/home_walled.tres")
	print("home_walled.tres: %s (%d×%d)" % ["ok" if err == OK else "오류 %d" % err, W, H])
	quit()
