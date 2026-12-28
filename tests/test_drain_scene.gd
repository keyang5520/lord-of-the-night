extends SceneTree
## 피 뽑기 컷신 (C-314): 처음 · 보통 · 마지막에 맞는 그림 묶음이 나오는지, 표시가 저장되는지
## 실행: Godot --headless --path . --script res://tests/test_drain_scene.gd

var _fails: int = 0


func _check(what: String, ok: bool) -> void:
	print(("ok   " if ok else "FAIL ") + what)
	if not ok:
		_fails += 1


func _frames(info: Dictionary) -> Array[int]:
	var scene := DrainScene.new()
	scene.setup(info)
	var seen: Array[int] = []
	while scene._t < scene._length:
		if not seen.has(scene.frame()):   # 머무는 동안 떠는 두 장은 한 번만 셈
			seen.append(scene.frame())
		scene._t += 0.01
	scene.free()
	return seen


func _range(from: int, to: int) -> Array[int]:
	var out: Array[int] = []
	out.assign(range(from, to))
	return out


func _initialize() -> void:
	_check("보통 = 칼 → 겁 → 비명 (4 ~ 16장)", _frames({"first": false, "dead": false}) == _range(4, 17))
	_check("처음 = 칼을 올리는 것부터 (0 ~ 16장)", _frames({"first": true, "dead": false}) == _range(0, 17))
	_check("마지막 = 어두워질 때까지 (4 ~ 19장)", _frames({"first": false, "dead": true}) == _range(4, 20))
	for i in 20:
		_check("그림 %02d" % i, ResourceLoader.exists(DrainScene.PATH % i))
	var t := TerritoryLogic.new(load("res://data/territory/home_basin.tres"), load("res://data/territory/rules.tres"))
	var c: CastleLogic = t.castle
	c.add_prisoner("bandit")
	c.add_prisoner("bandit")
	c.prisoner_action(c.prisoners[0].id, "donate")
	_check("첫 번째는 first", c.last_drain == {"dead": false, "first": true})
	c.prisoners[1].health = 20
	c.prisoner_action(c.prisoners[1].id, "donate")
	_check("건강 20에서 뽑으면 dead, first 아님", c.last_drain == {"dead": true, "first": false})
	print("전체 통과" if _fails == 0 else "%d개 실패" % _fails)
	quit(_fails)
