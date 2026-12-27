extends SceneTree
## 적 그림 (C-229): 적 전부에 그림이 있나 · 동작 표가 맞나 · 실제 전투를 돌리며 동작이 규칙을 따라가나.
## 실행: Godot_v4.7.2-stable_win64_console.exe --headless --path . --script res://tests/test_dark_foe_art.gd

var _failures: int = 0


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, text: String) -> void:
	print("  %s %s" % ["ok  " if ok else "FAIL", text])
	if not ok:
		_failures += 1


func _ids() -> Array[String]:
	var ids: Array[String] = []
	for file_name in DirAccess.get_files_at("res://data/enemies"):
		if file_name.ends_with(".tres"):
			ids.append(file_name.trim_suffix(".tres"))
	return ids


func _foe(id: String) -> DarkUnit:
	return DarkUnit.new(load("res://data/enemies/%s.tres" % id), BattleUnit.Team.ENEMY)


func _logic(ids: Array, stage: String = "any_camp_01", seed_value: int = 7) -> DarkBattleLogic:
	var encounter: EncounterData = load("res://tests/fixtures/dark_east_camp.tres").duplicate()
	var list: Array[UnitData] = []
	for id: String in ids:
		list.append(load("res://data/enemies/%s.tres" % id))
	encounter.enemies = list
	encounter.stage = stage
	var logic: DarkBattleLogic = DarkBattleLogic.from_encounter(encounter)
	logic.rng.seed = seed_value
	return logic


func _run() -> void:
	print("[그림과 동작 표]")
	var missing: PackedStringArray = []
	var wrong: PackedStringArray = []
	for id in _ids():
		var who: DarkFoeActor = DarkFoeActor.of(_foe(id))
		if who == null:
			missing.append(id)
			continue
		var data: UnitData = load("res://data/enemies/%s.tres" % id)
		for act: String in ["idle", "attack", "walk", "hit", "down"]:
			if not who._tags.has(act):
				wrong.append("%s:%s" % [id, act])
		if who.tex.get_size() != Vector2(who.cell.x * DarkActor.COLS, who.cell.y * who._rows * 2):
			wrong.append(id + ":크기")
		if data.is_boss and not DarkFoeActor.SAME_AS.has(id) and not (who._tags.has("cast") and who._tags.has("strike")):
			wrong.append(id + ":큰 기술")
		for act: String in who._tags:  # 모든 동작의 모든 장이 시트 안
			who.act = act
			who._struck = true
			for i in 40:
				who.t = i * 0.05
				if not Rect2(Vector2.ZERO, who.tex.get_size()).encloses(who.source(true)):
					wrong.append("%s:%s 장" % [id, act])
					break
	_check(missing.is_empty(), "적 %d종 모두 그림 있음 %s" % [_ids().size(), " ".join(missing)])
	_check(wrong.is_empty(), "동작 · 시트 크기 %s" % " ".join(wrong))

	print("[전투를 돌리며]")
	var seen: Dictionary = {}
	for ids: Array in [["wolf", "sigil_wolf", "spider", "bat_swarm"], ["bandit", "bandit_archer", "powder_bandit", "road_patrol"], ["priest", "silver_monk", "wraith", "ruin_golem"],
			["dwarf_shield", "dwarf_gunner", "turret", "ore_beast"], ["hunter_knight", "crossbowman", "vigilante", "empire_scout"], ["ash_fang"], ["bron", "dwarf_shield"], ["bandit_accountant", "baron_spy", "bandit"]]:
		var logic: DarkBattleLogic = _logic(ids)
		logic.start()
		var actors: Dictionary = {}
		for unit in logic.stage_units:
			if not unit.is_ally():
				actors[unit] = DarkFoeActor.of(unit)
				unit.hp = 5000
				unit.data = unit.data.duplicate()
				unit.data.max_hp = 5000
			else:
				unit.hp = 9000
		logic.hit.connect(func(by: BattleUnit, to: BattleUnit, _n: int, _info: Dictionary) -> void:
			if actors.has(by) and to is DarkUnit:
				actors[by].strike((to as DarkUnit).pos.x - (by as DarkUnit).pos.x))
		for i in 1500:  # 30초
			if i % 5 == 0:
				logic.step()
			for unit: DarkUnit in actors:
				actors[unit].follow(unit, logic, 0.02)
				actors[unit].frame()
				if not seen.has(unit.data.id):
					seen[unit.data.id] = {}
				seen[unit.data.id][actors[unit].act] = true
	for want: Array in [["wolf", "walk"], ["wolf", "attack"], ["bandit", "attack"], ["bandit_archer", "attack"], ["priest", "pray"], ["turret", "turn"], ["hunter_knight", "flare"],
			["ash_fang", "cast"], ["ash_fang", "strike"], ["bron", "cast"], ["bandit_accountant", "walk"], ["empire_scout", "walk"]]:
		_check((seen.get(want[0], {}) as Dictionary).has(want[1]), "%s: %s (%s)" % [want[0], want[1], " ".join(PackedStringArray((seen.get(want[0], {}) as Dictionary).keys()))])

	print("[쓰러짐 · 제압 · 포탑 방향]")
	var one: DarkBattleLogic = _logic(["bandit", "turret"])
	one.start()
	var foes: Array = one.stage_units.filter(func(u: DarkUnit) -> bool: return not u.is_ally())
	var man: DarkFoeActor = DarkFoeActor.of(foes[0])
	man.follow(foes[0], one, 0.02)
	foes[0].subdued = true
	man.follow(foes[0], one, 2.0)
	_check(man.act == "kneel", "제압 = 무릎 꿇음")
	foes[0].subdued = false
	foes[0].hp = 0
	man.follow(foes[0], one, 0.02)
	man.follow(foes[0], one, 2.0)
	_check(man.act == "down" and man.frame() == 34 and man.fade() == 1.0, "쓰러지면 누운 마지막 장")
	man.follow(foes[0], one, 9.0)
	_check(is_equal_approx(man.fade(), DarkFoeActor.FADE_TO), "한참 뒤엔 옅어짐")
	var gun: DarkFoeActor = DarkFoeActor.of(foes[1])
	foes[1].beam_angle = PI / 2.0
	gun.follow(foes[1], one, 0.02)
	_check(gun.frame() == gun._first("turn") + 4 and gun.face == 1, "포탑: 빛이 아래면 아래를 봄")
	print("실패 %d" % _failures)
	quit(1 if _failures > 0 else 0)
