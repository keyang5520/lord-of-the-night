extends SceneTree
## 강적의 피 (J-5): 쓰러뜨린 자리에서 정해진 힘을 바로 배움 · 두 번 안 줌 · 새벽 고르기에서 빠짐 · 저장 왕복 · 네 칸.
## 실행: Godot --headless --path . --script res://tests/test_blood_return.gd

var _failures: int = 0


func _init() -> void:
	var run := RunState.new(load("res://data/run/stage1_field.tres"))
	run.rng.seed = 1
	run.start()
	_check(BloodReturn.lost(run).size() == 4 and not BloodReturn.lost(run).any(func(o: Dictionary) -> bool: return o.lit), "처음엔 네 칸이 다 꺼져 있음")
	run.territory.strong_kills = 1
	run.training.boss_skills = 0
	_check(BloodReturn.grant(run, "e_t5") == "dh_dread" and run.training.lord_equipped().has("dh_dread"), "검문소 대장 → 돌아보지 마, 빈 칸에 바로 낌")
	_check(BloodReturn.grant(run, "e_t5") == "", "두 번은 안 줌")
	_check(BloodReturn.grant(run, "n_t5") == "" and BloodReturn.grant(run, "w_t5") == "", "골렘 · 송곳니는 스킬이 없음")
	var pick: Dictionary = run.training.next_skill_pick()
	_check(bool(pick.get("boss", false)) and (pick.ids as Array).size() == 3 and not pick.ids.has("dh_dread") and not pick.ids.has("dh_whisper"), "새벽 고르기는 덤 셋 (정해진 힘은 없음) %s" % [pick.ids])
	_check(BloodReturn.lost(run).filter(func(o: Dictionary) -> bool: return o.lit).size() == 1, "네 칸 중 하나가 켜짐")
	run.field_flags["slain:e_t5"] = true
	run.field_flags["slain:s_t5"] = true  # 규칙이 생기기 전에 잡은 저장
	var again: RunState = RunState.from_dict(run.plan, JSON.parse_string(JSON.stringify(run.to_dict())))
	var known: Array = again.training.lord_known().map(func(s: SkillData) -> String: return s.id)
	_check(known.count("dh_dread") == 1 and known.count("dh_whisper") == 1, "저장 왕복: 겹치지 않고, 옛 저장에 빠진 힘은 채워짐 %s" % [known])
	for id: String in ["dh_veil", "dh_bless", "dh_stroke"]:
		if run.training.learn("lord", id):
			run.training.auto_equip("lord", id)
	run.rescue_log.oath_swap = ""
	BloodReturn.grant(run, "s_t5")
	_check(run.training.lord_equipped().has("dh_whisper") or run.rescue_log.oath_swap == "dh_whisper", "칸이 찼으면 바꾸기 창으로 (%s)" % run.rescue_log.oath_swap)
	print("\n%s" % ("모두 통과" if _failures == 0 else "실패 %d" % _failures))
	quit(0 if _failures == 0 else 1)


func _check(cond: bool, label: String) -> void:
	print("  %s %s" % ["ok  " if cond else "FAIL", label])
	if not cond:
		_failures += 1
