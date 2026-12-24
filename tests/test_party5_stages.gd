extends SceneTree
## 5인 테스트 전투 (개발용): 영주가 무대에 서서 맞는지 · 걸어 돌아오는지 · 단계마다 적이 바뀌는지 · 셋팅과 스위치.
## 실행: Godot_v4.7.2-stable_win64_console.exe --headless --path . --script res://tests/test_party5_stages.gd

var _failures: int = 0


func _check(cond: bool, label: String) -> void:
	print("  %s %s" % ["ok  " if cond else "FAIL", label])
	_failures += int(not cond)


func _init() -> void:
	var paths: PackedStringArray = DarkTestPlan.stage_paths()
	_check(paths.size() == 8, "단계 8개")
	var rosters: Dictionary = {}
	for i in paths.size():
		DarkTestPlan.stage = i
		var made: EncounterData = DarkTestPlan.build()
		rosters[str(made.enemies.map(func(u: UnitData) -> String: return u.id))] = true
		var hits: int = 0
		for s in 3:
			var logic := DarkBattleLogic.from_encounter(made)
			logic.rng.seed = s + 1
			logic.ai_policy = DarkTypes.Policy.CAREFUL
			logic.run_to_end()
			hits += logic.lord_hits
		_check(hits > 0, "%s: 적이 영주를 때림 (3판에 %d대)" % [made.title, hits])
	_check(rosters.size() == paths.size(), "단계마다 적 구성이 다름")

	DarkTestPlan.stage = 0
	var logic := DarkBattleLogic.from_encounter(DarkTestPlan.build())
	logic.rng.seed = 1
	logic.start()
	var foe: DarkUnit = logic.stage_units.filter(func(u: DarkUnit) -> bool: return not u.is_ally())[0]
	foe.pos = Vector2(420, 430)
	_check(logic.snatch(foe) and logic.lord_place() == Vector2(420, 430), "낚아채면 그 자리에 섬")
	logic.run_for(0.5)
	_check(logic.lord_place() == Vector2(420, 430), "잠깐 그 자리에 서 있음")
	logic.run_for(3.0)
	_check(logic.lord_place().distance_to(logic._lord_home()) < 15.0, "동료 곁으로 돌아옴")
	for unit in logic.stage_units:  # 적 하나만 영주 바로 옆에, 동료는 멀리
		unit.pos = Vector2(850, 450)
		unit.speed = 0.001
	logic.lord_stay = 99.0
	foe.pos = logic.lord_place() + Vector2(20, 0)
	foe.noticed = true
	var hp: int = logic.get_lord().hp
	logic.run_for(4.0)
	_check(logic.get_lord().hp < hp, "드러나지 않아도 옆의 적이 영주를 침 (%d → %d)" % [hp, logic.get_lord().hp])

	DarkTestPlan.skills = ["dh_fang", "dh_mist", "dh_mark", "dh_frenzy"]
	DarkTestPlan.mates = ["sera", "elin"]
	DarkTestPlan.branches = {"sera": "b"}
	DarkTestPlan.cheats = {"blood": true, "cooldown": true, "thirst": true, "immortal": true, "no_dawn": true}
	logic = DarkBattleLogic.from_encounter(DarkTestPlan.build())
	logic.start()
	_check(logic.lord_skills.map(func(s: SkillData) -> String: return s.id) == ["dh_fang", "dh_mist", "dh_mark", "dh_frenzy"], "고른 스킬 넷이 순서대로")
	var allies: Array = logic.stage_units.filter(func(u: DarkUnit) -> bool: return u.is_ally())
	_check(allies.size() == 2 and allies[0].talent_branch == "b", "고른 동료 둘 · 갈래")
	logic.carried_blood = 0
	logic.snatch_cd = 1.0
	logic.skill_cd["dh_fang"] = 5.0
	logic.get_lord().hp = 1
	DarkTestPlan.apply_cheats(logic)
	_check(logic.carried_blood == 10 and logic.snatch_cd == 0.0 and logic.skill_cd["dh_fang"] == 0.0 and logic.true_form_block_reason() == "" and logic.get_lord().hp_ratio() == 1.0 and logic.no_dawn, "스위치: 피 · 재사용 · 갈증 · 무적 · 시간")
	print("실패 %d개" % _failures if _failures > 0 else "모두 통과")
	quit(int(_failures > 0))
