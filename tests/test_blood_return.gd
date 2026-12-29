extends SceneTree
## 강적의 심장: 아는 스킬 하나의 모양을 바꿈 (새 스킬은 안 줌) · 두 번 안 줌 · 새벽으로 미룸 · 저장 왕복 · 옛 저장 · 레벨업은 강화 · 네 칸.
## 실행: python tests/run_tests.py test_blood_return

var _failures: int = 0


func _init() -> void:
	_offer()
	_dawn()
	_saves()
	_scene()
	print("\n%s" % ("모두 통과" if _failures == 0 else "실패 %d" % _failures))
	quit(0 if _failures == 0 else 1)


func _run(skills: Array) -> RunState:
	var run := RunState.new(load("res://data/run/stage1_field.tres"))
	run.rng.seed = 1
	run.start()
	run.training.boss_skills = 0
	run.training.cards["lord"] = skills
	return run


func _reload(run: RunState) -> RunState:
	return RunState.from_dict(run.plan, JSON.parse_string(JSON.stringify(run.to_dict())))


func _known(run: RunState) -> Array:
	return run.training.lord_known().map(func(s: SkillData) -> String: return s.id)


func _lit(run: RunState) -> int:
	return LostPowers.lost(run).filter(func(o: Dictionary) -> bool: return o.lit).size()


func _offer() -> void:
	print("[쓰러뜨린 자리에서 고르기]")
	var run: RunState = _run(["dh_stroke", "dh_bless"])
	_check(_lit(run) == 1, "처음엔 서약으로 돌아온 한 획만 켜짐")
	run.training.offer_heart("w_t5")
	_check(run.training.skill_offer.is_empty(), "잿빛 송곳니는 심장이 아님 (본모습)")
	run.training.offer_heart("e_t5")
	var ids: Array = run.training.skill_offer.ids
	_check(ids.size() == 2 and ids.all(func(id: String) -> bool: return id.begins_with(LordTraining.EVOLVE)), "아는 스킬만 후보 %s" % [ids])
	_check(run.training.choose_skill("evolve:dh_stroke") and _known(run) == ["dh_stroke", "dh_bless"], "골라도 새 스킬은 안 늘어남")
	_check(run.training.form("dh_stroke").display_name == "두 획" and run.training.form("dh_stroke").evolved, "한 획 → 두 획")
	_check(run.training.lord_known()[0].display_name == "두 획" and run.battle_skills(Units.of("lord"))[0].evolved, "상태창 · 전투가 쓰는 목록에도 바뀐 이름")
	_check(not RunState.load_card("dh_stroke").evolved and RunState.load_card("dh_stroke").display_name == "한 획", "원본 데이터는 그대로")
	_check(_lit(run) == 2, "네 칸 중 하나가 더 켜짐")
	run.training.offer_heart("e_t5")
	_check(run.training.skill_offer.is_empty(), "같은 강적은 두 번 안 줌")
	run.training.offer_heart("s_t5")
	_check(run.training.skill_offer.ids == ["evolve:dh_bless"], "이미 바꾼 스킬은 후보에서 빠짐")
	run.training.choose_skill("evolve:dh_bless")
	run.training.offer_heart("n_t5")
	_check(run.training.skill_offer.ids.size() == 3 and run.training.skill_offer.ids.all(func(id: String) -> bool: return id.begins_with("refine_")), "바꿀 것이 없으면 강화 셋 %s" % [run.training.skill_offer.ids])
	run.training.choose_skill(run.training.skill_offer.ids[0])
	_check(_lit(run) == 3, "네 칸: 한 획 + 강적 둘 (골렘은 칸이 없음)")
	run.levels["lord"] = 2
	var pick: Dictionary = run.training.next_skill_pick()
	_check(not bool(pick.get("boss", false)) and pick.ids.all(func(id: String) -> bool: return id.begins_with("refine_")), "레벨업은 그대로 강화")
	run.training.skill_offer = {"unit_id": "lord", "level": 2, "ids": ["refine_pow:dh_stroke"]}
	run.training.choose_skill("refine_pow:dh_stroke")
	var both: SkillData = run.training.refined(Units.of("lord"), run.training.form("dh_stroke"))
	_check(both.evolved and both.display_name == "두 획" and is_equal_approx(both.power, 1.2), "변형한 스킬도 강화가 이어짐")


func _dawn() -> void:
	print("[못 고르고 닫음 → 새벽]")
	var run: RunState = _run(["dh_stroke", "dh_bless", "dh_veil", "dh_snuff", "dh_oath"])
	run.training.lord_loadout = ["dh_oath", "dh_veil"] as Array[String]
	run.training.offer_heart("s_t5")
	_check(run.training.skill_offer.ids.size() == 3 and run.training.skill_offer.ids.has("evolve:dh_oath") and run.training.skill_offer.ids.has("evolve:dh_veil"), "셋까지, 낀 스킬부터 %s" % [run.training.skill_offer.ids])
	run.field_flags[Flags.SLAIN + "s_t5"] = true
	run.field_flags[Flags.SLAIN + "e_t5"] = true
	run.count_strong_kills()
	var again: RunState = _reload(run)
	var first: Dictionary = again.training.next_skill_pick()
	_check(String(first.at) == "s_t5" and first.ids == run.training.skill_offer.ids, "저장해도 같은 후보")
	again.training.choose_skill(first.ids[0])
	var second: Dictionary = again.training.next_skill_pick()
	_check(bool(second.get("boss", false)) and String(second.at) == "e_t5", "한 밤에 둘을 잡았으면 하나 더")
	again.training.choose_skill(second.ids[0])
	_check(again.training.next_skill_pick().is_empty(), "둘을 다 쓰면 끝")


func _saves() -> void:
	print("[저장]")
	var run: RunState = _run(["dh_stroke"])
	run.training.offer_heart("e_t5")
	run.training.choose_skill("evolve:dh_stroke")
	run.field_flags[Flags.SLAIN + "e_t5"] = true
	var again: RunState = _reload(run)
	_check(again.training.form("dh_stroke").evolved and again.training.boss_skills == 1 and again.training.next_skill_pick().is_empty(), "저장 왕복")
	var old: Dictionary = JSON.parse_string(JSON.stringify(_run(["dh_stroke", "dh_dread", "dh_mark"]).to_dict()))  # 강적의 피로 스킬을 배우던 저장
	old.training.erase("hearts")
	old.training.boss_skills = 1
	old.field_flags[Flags.SLAIN + "e_t5"] = true
	var kept: RunState = RunState.from_dict(run.plan, old)
	_check(_known(kept) == ["dh_stroke", "dh_dread", "dh_mark"] and kept.training.next_skill_pick().is_empty() and _lit(kept) == 2, "옛 저장: 배운 스킬이 남고, 받은 몫은 다시 안 줌 %s" % [_known(kept)])
	old.training.boss_skills = 0
	old.training.skill_offer = {"unit_id": "lord", "level": 1, "ids": ["dh_mist", "dh_trail", "dh_fang"], "boss": true}
	var asked: Dictionary = RunState.from_dict(run.plan, old).training.next_skill_pick()
	_check(bool(asked.boss) and asked.ids.all(func(id: String) -> bool: return id.begins_with(LordTraining.EVOLVE)), "새 스킬을 고르던 옛 저장 → 변형 고르기로 %s" % [asked.ids])
	var bad: Array = Array(DarkRules.kept().lord_skill_ids).filter(func(id: String) -> bool: return not LordTraining.FORMS.has(id))
	_check(bad.is_empty(), "영주 스킬 모두 변형이 있음 %s" % [bad])


func _scene() -> void:
	print("[장면]")
	var run: RunState = _run(["dh_stroke", "dh_bless"])
	for at: String in BloodReturn.HEARTS:
		run.training.offer_heart(at)
		var scene: BloodScene = BloodScene.of(at, run)
		_check(scene.pages.size() >= 5 and String(scene.pages.back().kind) == "choose", "%s: 심장 → 기억 → 고르기" % at)
		scene.free()
		run.training.choose_skill(run.training.skill_offer.ids[0])
	var fang: BloodScene = BloodScene.of("w_t5", run)
	_check(fang.pages.is_empty(), "잿빛 송곳니: 장면 없음")
	fang.free()


func _check(cond: bool, label: String) -> void:
	print("  %s %s" % ["ok  " if cond else "FAIL", label])
	if not cond:
		_failures += 1
