extends SceneTree
## 전투 진행표 · 시작 전투 「붉은달 성의 밤」 (C-226)의 규칙. 화면 없이.
## 실행: Godot_v4.7.2-stable_win64_console.exe --headless --path . --script res://tests/test_dark_beats.gd

const OPENING: String = "res://data/encounters/dark/opening.tres"
const E := BattleUnit.Team.ENEMY
const ORDER: Array[String] = ["dh_dread", "dh_whisper", "dh_snuff", "dh_stroke"]

var _failures: int = 0


func _initialize() -> void:
	_run()
	print("\n%s" % ("모두 통과" if _failures == 0 else "실패 %d" % _failures))
	quit(0 if _failures == 0 else 1)


func _check(cond: bool, label: String) -> void:
	print("  %s %s" % ["ok  " if cond else "FAIL", label])
	if not cond:
		_failures += 1


func _make(seed_value: int = 7) -> DarkBattleLogic:
	var logic: DarkBattleLogic = DarkBattleLogic.from_encounter(load(OPENING))
	logic.rng.seed = seed_value
	logic.start()
	return logic


func _foes(logic: DarkBattleLogic) -> Array[DarkUnit]:
	return logic.stage_units.filter(func(u: DarkUnit) -> bool: return u.team == E and u.on_stage())


## 사람 흉내: 배우는 스킬을 시키는 대로 쓰고, 어둠 속의 적을 낚아챔. every = 손이 나가는 간격 (초)
func _hand(logic: DarkBattleLogic) -> void:
	var foes: Array[DarkUnit] = _foes(logic)
	match logic.beats.learning:
		"dh_stroke":
			logic.use_skill(logic.lord_skills[0], null, Vector2(540, 200), Vector2(540, 430))
		"dh_snuff":
			for u in foes:
				if u.torch_radius > 0.0 and logic.use_skill(logic.lord_skills[1], u):
					break
		"dh_whisper":
			for u in foes:
				if logic.unit_lit(u) and logic.use_skill(logic.lord_skills[2], u):
					break
		"dh_dread":
			logic.use_skill(logic.lord_skills[3])
		"true_form":
			logic.use_true_form()
	if logic.beats.learning.begins_with("dh_") or logic.beats.learning == "true_form":
		return
	for u in foes:
		if not logic.unit_lit(u) and not u.data.is_boss and logic.snatch(u):
			return


## 끝까지 돌림. 배우는 동안은 화면처럼 시간이 멈춤 (손이 있을 때만). 돌아온 값 = [걸린 초, 배운 순서, 꺼진 순서, 이른 기사 쓰러짐, 영주 최저 HP 비율]
func _play(logic: DarkBattleLogic, hand: bool, greedy: bool = false) -> Dictionary:
	var out: Dictionary = {"learned": [], "off": [], "early": 0, "low": 1.0, "blood_70": 10, "stuck": 0}
	logic.beats.beat.connect(func(id: String, row: Dictionary) -> void:
		if id == "learn":
			out.learned.append(row.who)
		elif id == "skill_off":
			out.off.append(row.who))
	for i in 4000:
		if logic.is_over():
			break
		if hand:
			_hand(logic)
			if logic.beats.learning != "":
				out.stuck += 1
				if out.stuck > 50:
					break
				continue
			out.stuck = 0
		if greedy:
			for u in _foes(logic):
				if logic.snatch(u):
					break
		logic.step()
		if logic.beats.clock < 69.9:
			out.blood_70 = mini(out.blood_70, logic.carried_blood)
		for k in 4:
			var knight: DarkUnit = logic.beats.find("op_knight%d" % (k + 1))
			if knight.hp <= 0 and String(logic.beats.skills.get(ORDER[k], "")) != "off":
				out.early += 1
		out.low = minf(out.low, logic.get_lord().hp_ratio())
	out.time = logic.time
	return out


func _run() -> void:
	print("[시작]")
	var logic: DarkBattleLogic = _make()
	_check(logic.beats != null and logic.beats.learning == "snatch" and _foes(logic).size() == 1, "멈춘 채 시작: 어둠 속 병사 하나 · 낚아채기를 배우는 중")
	_check(logic.lord_skills.map(func(s: SkillData) -> String: return s.id) == ["dh_stroke", "dh_snuff", "dh_whisper", "dh_dread"], "스킬 칸 1 ~ 4 순서")
	_check(logic.skill_block_reason(logic.lord_skills[0]) != "", "아직 안 켜진 스킬은 못 씀")
	_check(logic.get_blood_to_storage() >= 0 and logic.stage_units.filter(func(u: DarkUnit) -> bool: return u.is_ally()).size() == 4, "서약기사 넷")

	print("[스킬 배우기]")
	while logic.beats.learning != "dh_stroke" and logic.time < 60.0:
		_hand(logic)
		logic.step()
	_check(logic.beats.learning == "dh_stroke", "빨리 잡으면 앞당겨져 한 획을 배움 (전투 %.1f초)" % logic.time)
	_check(logic.snatch_block_reason(_foes(logic)[0]) != "", "배우는 동안 낚아채기는 막힘")
	var view: Dictionary = logic.stroke_preview(Vector2(540, 200), Vector2(540, 430))
	_check((view.hits as Array).size() >= 4, "한 줄로 선 넷이 다 베임 (%d)" % (view.hits as Array).size())
	_hand(logic)
	_check(logic.beats.learning == "" and logic.carried_blood == logic.dark.blood_max, "쓰면 풀리고 지닌 피는 그대로 10")

	print("[끝까지]")
	for s: int in [1, 2, 3]:
		var idle: Dictionary = _play(_make(s), false)
		_check(idle.time > 120.0 and idle.time <= 150.1 and idle.off == ORDER and idle.early == 0, "아무것도 안 함 %d: 저절로 끝 (%.1f초) · 꺼진 순서 · 기사는 정해진 때만 · 영주 최저 %d%%" % [s, idle.time, roundi(idle.low * 100)])
		var good: Dictionary = _play(_make(s), true)
		_check(good.learned == ["dh_stroke", "dh_snuff", "dh_whisper", "dh_dread", "true_form"] and good.off == ORDER and good.early == 0 and good.blood_70 == 10 and good.time > 90.0,
				"사람처럼 %d: 여섯을 배우고 같은 결말 (%.1f초 · 영주 최저 %d%%)" % [s, good.time, roundi(good.low * 100)])
		var greedy: Dictionary = _play(_make(s), true, true)
		_check(greedy.off == ORDER and greedy.early == 0 and greedy.time <= 150.1, "불빛 안도 마구 낚아챔 %d: 같은 결말 (%.1f초 · 영주 최저 %d%%)" % [s, greedy.time, roundi(greedy.low * 100)])

	print("[본모습]")
	logic = _make()
	_check(logic.true_form_block_reason() != "", "처음에는 못 씀")
	var forms: Array = []
	logic.true_form_changed.connect(func(on: bool) -> void: forms.append([on, logic.beats.clock]))
	for i in 3000:
		if logic.beats.learning == "true_form":
			break
		_hand(logic)
		if logic.beats.learning == "":
			logic.step()
	_check(logic.beats.learning == "true_form" and logic.beats.lamp_carried and logic.true_form_block_reason() == "", "성문이 열린 뒤 (%.1f) 본모습을 배움" % logic.beats.clock)
	var near: DarkUnit = _foes(logic)[0]
	var knight: DarkUnit = logic.beats.find("op_knight2")
	near.pos = logic.lord_place() + Vector2(35, 0)
	knight.pos = logic.lord_place() + Vector2(-30, 0)
	var stood: Vector2 = knight.pos
	_check(logic.use_true_form() and near.pos.distance_to(logic.lord_place()) > 110.0 and knight.pos == stood, "변신하면 곁의 적이 밀려남 (%d) · 기사는 그대로" % roundi(near.pos.distance_to(logic.lord_place())))
	_check( logic.beats.learning == "" and logic.true_form_left > 9.0, "쓰면 풀릴 때까지 %.1f초" % logic.true_form_left)
	var gaps: Array[float] = []
	logic.true_form_changed.connect(func(on: bool) -> void:
		for u in _foes(logic):
			if not on:
				gaps.append(u.pos.distance_to(logic.lord_place())))
	while logic.beats.clock < 84.0:
		if logic.beats.clock > 81.7 and logic.beats.clock < 81.9:
			for u in _foes(logic).slice(0, 3):
				u.pos = logic.lord_place() + Vector2(30, 0)
		logic.step()
	_check(gaps.size() >= 3 and gaps.min() > 100.0, "풀릴 때도 밀려남 (가장 가까운 적 %d, 무대 끝에 막히면 조금 덜)" % roundi(gaps.min()))
	_check(forms.size() == 2 and not bool(forms[1][0]) and absf(float(forms[1][1]) - 82.0) < 0.3 and logic.beats.find("op_knight1").hp <= 0, "첫 기사가 쓰러질 때 찢어짐 %s" % [forms])
	_check(logic.true_form_block_reason() != "" and not logic.true_form_done, "다시는 못 씀 · 스킬 값은 그대로")

	print("[한 방]")
	logic = _make(5)
	logic.step()
	logic.snatch(_foes(logic)[0])
	logic.step()
	_check(logic.snatch_cd <= 0.75, "강할 때 재사용 0.75초")
	for charged: bool in [false, true]:  # 변신 전 (C-226): 병사는 2 ~ 3번, 오래 참아도 한 번에는 안 쓰러짐
		var early: DarkBattleLogic = _make(5)
		early.step()
		early.beats.learning = ""
		var man: DarkUnit = _foes(early)[0]
		var hits: int = 0
		while man.hp > 0 and hits < 9:
			early.snatch_cd = 0.0
			early.snatch_wait = early.dark.snatch_wait_seconds if charged else 0.0
			early.snatch(man)
			hits += 1
		_check(hits >= 2 and hits <= 3, "변신 전: %d번에 쓰러짐%s" % [hits, " (끝까지 참았다 낚아챔)" if charged else ""])
	while logic.beats.clock < 90.0:
		logic.step()
	var one: Array[DarkUnit] = _foes(logic).filter(func(u: DarkUnit) -> bool: return not u.data.is_boss)
	logic.snatch_cd = 0.0
	one[0].hp = one[0].data.max_hp
	one[0].pos = Vector2(400, 440)
	var blows: int = 0
	while one[0].hp > 0 and blows < 9:
		logic.snatch_cd = 0.0
		logic.snatch_wait = 0.0
		logic.snatch(one[0])
		blows += 1
	_check(blows >= 2 and blows <= 3 and is_equal_approx(logic.snatch_cd, 1.5), "본모습이 풀린 뒤: %d번에 쓰러짐 · 재사용 1.5초" % blows)
	logic = _make(5)
	while logic.beats.clock < 76.0:
		logic.step()
	_check(logic.beats.one_blow(_foes(logic).filter(func(u: DarkUnit) -> bool: return not u.data.is_boss)[0]) and not logic.beats.one_blow(logic.beats.find("op_judge")), "본모습 때만 한 방 · 심판관은 아님")

	print("[적의 행동]")
	logic = _make(3)
	var ran: Array = []
	logic.witnessed.connect(func(list: Array) -> void: ran.append_array(list))
	var judged: Array[bool] = []
	logic.beats.beat.connect(func(id: String, row: Dictionary) -> void:
		if id == "knock_out":
			var judge: DarkUnit = logic.beats.find("op_judge")
			judged.append(judge != null and judge.pos.distance_to(logic.beats.find(row.who).pos) < 80.0))
	_play(logic, true, true)
	_check(ran.is_empty() and logic.witness_escaped == 0, "불빛 안에서 낚아채도 병사가 안 달아남 (불빛 안 %d번)" % logic.lit_snatches)
	_check(judged == ([true, true, true, true] as Array[bool]), "심판관이 기사 곁에서 벰 %s" % [judged])
	logic = _make()
	while logic.beats.find("op_judge") == null:
		logic.step()
	var judge: DarkUnit = logic.beats.find("op_judge")
	var from: Vector2 = judge.pos
	logic.run_for(1.0)
	_check(judge.pos.distance_to(from) > 250.0, "심판관은 성큼성큼 걸음 (1초에 %d)" % roundi(judge.pos.distance_to(from)))
	logic = _make()
	logic.step()
	var soldier: DarkUnit = _foes(logic)[0]
	logic.lord_spot = soldier.pos + Vector2(-60, 0)
	logic._lord_placed = true
	logic.run_for(4.0)
	_check(logic.lord_hits > 0, "영주가 가까우면 기사보다 영주를 침 (%d번)" % logic.lord_hits)

	print("[영주가 먼저 쓰러짐]")
	logic = _make()
	while logic.beats.clock < 124.0:
		logic.step()
	logic.get_lord().hp = 1
	var foe: DarkUnit = _foes(logic)[0]
	logic._hit_lord(foe, logic.get_lord())
	logic.step()
	_check(not logic.is_over() and logic.beats.clock >= 130.0 and logic.beats.skills.values().count("off") == 4 and logic.beats.lamp_arrive > 0.0 and logic.get_lord().hp >= 1,
			"HP 0이어도 안 끝나고 등불 장면으로 (%.1f)" % logic.beats.clock)
	var lamp: Vector2 = logic.fires[0].pos
	logic.run_for(12.0)
	_check(not bool(logic.fires[0].off) and (logic.fires[0].pos as Vector2).x < lamp.x - 50.0, "성문 등은 안 꺼지고 다가옴 (%s → %s)" % [lamp, logic.fires[0].pos])
	logic.run_to_end()
	_check(logic.get_result() == BattleOutcome.Result.DEFEAT and (logic.fires[0].pos as Vector2).distance_to(logic.lord_place()) < 8.0, "등불이 영주에게 닿으며 끝남")

	print("[건너뛰기 · 다른 전투]")
	logic = _make()
	logic.beats.skip()
	logic.step()
	_check(logic.is_over(), "건너뛰면 바로 끝")
	var plain: DarkBattleLogic = DarkBattleLogic.from_encounter(load("res://tests/fixtures/dark_east_camp.tres"))
	_check(plain.beats == null and plain.stage_units.size() > 3, "진행표 없는 전투는 그대로")
