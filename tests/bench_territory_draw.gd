extends SceneTree
## 영지 지도 한 번 그릴 때 드는 계산 시간 (칸 400개 ground + 짓기 미리 보기)
## 실행: Godot_v4.7.2-stable_win64_console.exe --headless --path . --script res://tests/bench_territory_draw.gd

func _init() -> void:
	var m: TerritoryMapData = load("res://data/territory/home_basin.tres")
	var t := TerritoryLogic.new(m, load("res://data/territory/rules.tres"))
	t.gold = 999
	t.material = 999
	t.workers()
	t.place("house", Vector2i(12, 7))
	t.place("tax_office", Vector2i(13, 10))
	var start: int = Time.get_ticks_usec()
	for i in 20:
		for y in 20:
			for x in 20:
				t.ground(Vector2i(x, y))
		t.place_block_reason("canteen", Vector2i(5, 5))
	print("지도 1번 그리기: %.1f ms" % ((Time.get_ticks_usec() - start) / 20.0 / 1000.0))
	start = Time.get_ticks_usec()
	for i in 5:
		TerritoryLogic.buildable_list(3)
	print("건물 바 1번 만들기: %.1f ms" % ((Time.get_ticks_usec() - start) / 5.0 / 1000.0))
	quit()
