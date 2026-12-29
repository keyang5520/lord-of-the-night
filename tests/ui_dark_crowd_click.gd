extends SceneTree
## 적이 가장 많은 무대 (5인 전투 4단계 · 적 7)에서: 보이는 간격 · 몸 겹침 · 가슴을 누르면 그 적이 잡힘 · 규칙의 자리는 그림과 상관없음
## 실행: python tests/run_tests.py ui_dark_crowd_click

const STEPS: int = 300
var _failures: int = 0


func _initialize() -> void:
	_go.call_deferred()


func _check(cond: bool, label: String) -> void:
	print("  %s %s" % ["ok  " if cond else "FAIL", label])
	if not cond:
		_failures += 1


func _open() -> DarkBattleScene:
	DarkTestPlan.stage = 3
	var gs: Node = root.get_node("GameState")
	gs.run = null
	gs.field_encounter = null
	gs.selected_encounter = DarkTestPlan.build()
	change_scene_to_file("res://scenes/battle/dark_battle.tscn")
	for i in 3:
		await process_frame
	var scene := current_scene as DarkBattleScene
	scene.set_process(false)
	scene.battle.rng.seed = 7
	return scene


func _box(view: DarkStageView, unit: DarkUnit) -> Rect2:
	var who := view.actor(unit) as DarkFoeActor
	var k: float = view.dot() * DarkStageView.HERO_DOT
	return Rect2(view.foot_of(who.shown) + who.body.position * k, who.body.size * k)


func _go() -> void:
	root.size = Vector2i(1152, 648)
	print("[적이 몰린 무대]")
	var scene: DarkBattleScene = await _open()
	var logic: DarkBattleLogic = scene.battle
	var view: DarkStageView = scene.stage_view
	var most: int = 0
	var gap: float = INF
	var pairs: int = 0
	var buried: int = 0
	var clicks: int = 0
	var missed: int = 0
	var moved: float = 0.0
	for i in STEPS:
		logic.step()
		var before: Array = logic.stage_units.map(func(u: DarkUnit) -> Vector2: return u.pos)
		for f in 6:
			view.advance(1.0 / 60.0)
		for n in before.size():
			moved = maxf(moved, (before[n] as Vector2).distance_to(logic.stage_units[n].pos))
		if logic.is_over():
			break
		var foes: Array = logic.stage_units.filter(func(u: DarkUnit) -> bool: return not u.is_ally() and u.on_stage() and not u.fleeing)
		most = maxi(most, foes.size())
		if i % 5 != 0 or i < 20:
			continue
		for a: DarkUnit in foes:
			clicks += 1
			missed += 0 if scene.enemy_at(view.to_stage(view.chest(a))) == a else 1
			for b: DarkUnit in foes:
				if a.get_instance_id() >= b.get_instance_id():
					continue
				pairs += 1
				gap = minf(gap, view.seat(a).distance_to(view.seat(b)))
				var x: Rect2 = _box(view, a)
				var y: Rect2 = _box(view, b)
				buried += 1 if x.intersection(y).get_area() > 0.5 * minf(x.get_area(), y.get_area()) else 0
	_check(most >= 7, "적 %d" % most)
	_check(gap >= 32.0, "보이는 자리의 가장 좁은 간격 %.0f (고치기 전 26)" % gap)
	_check(buried <= pairs * 0.03, "몸이 절반 넘게 묻힌 짝 %d / %d (고치기 전 6%%)" % [buried, pairs])
	_check(missed <= clicks * 0.01, "적의 가슴을 누르면 그 적: 빗나감 %d / %d (고치기 전 19%%)" % [missed, clicks])
	_check(moved == 0.0, "비켜 그려도 규칙의 자리 (빛 · 사거리 · 한 획)는 그대로")

	print("[겹쳤을 때 고르기]")
	var pair: Array = logic.stage_units.filter(func(u: DarkUnit) -> bool: return not u.is_ally() and u.on_stage())
	var front: DarkUnit = pair[0]
	var back: DarkUnit = pair[1]
	for n in pair.size():  # 나머지는 멀리
		(pair[n] as DarkUnit).pos = Vector2(820.0, 120.0 + n * 50.0)
	front.pos = Vector2(400, 330)
	back.pos = Vector2(412, 296)  # 발이 앞 적의 가슴께
	for unit: DarkUnit in pair:  # 그려진 자리도 같이 (멀리 보낸 적의 그림이 남아 클릭을 가로채지 않게)
		view.actor(unit).aside = Vector2.ZERO
		view.actor(unit).shown = unit.pos
	_check(scene.enemy_at(view.to_stage(view.chest(front))) == front, "앞 적의 가슴 = 앞 적 (뒤 적의 발밑이 더 가까워도)")
	_check(scene.enemy_at(view.to_stage(view.unit_top(back) + Vector2(0, 14))) == back, "뒤 적의 머리 = 뒤 적")
	_check(scene.enemy_at(Vector2(150, 460)) == null, "빈 땅 = 아무도 안 잡힘")
	front.pos = Vector2(400, 330)
	back.pos = front.pos
	for i in 5:
		logic._push_apart()
	_check(front.pos.distance_to(back.pos) >= logic.dark.body_gap - 1.0, "똑같은 자리에 선 둘도 떨어짐 (%.0f)" % front.pos.distance_to(back.pos))
	print("\n결과: %s (실패 %d)" % ["통과" if _failures == 0 else "실패", _failures])
	quit(1 if _failures > 0 else 0)
