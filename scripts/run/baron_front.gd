class_name BaronFront
extends RefCounted
## 남작군 ⚑ (C-134 · C-260): 큰길에 선 깃발이 새벽마다 다가옴 · 선발대 · 거점 포위 예고. RunState가 하나 들고 있음 (run.baron_front).
## 남작군 ⚑ (C-134, 동 영지 분노 대신): {k: 성까지 칸, base: 출발 칸, day: 나타난 날, hold: 이번 새벽 안 움직임, forced: 결전 패배 뒤 (넓히기와 상관없이 1칸),
## grew: 영지민 50 넘김 +1을 씀, warned: 3칸 경고, siege: 이 밤 ⚑ 포위 결과 (held · lost), refugees: 다음 새벽 영지민 +n, gone: 동 문지기 처치로 멈춤} · {} = 아직 안 나타남
const DEFENSE_HINT: String = " (낮에 방어 시설을 지을 수 있음)"
var baron_flag: Dictionary = {}
var siege: Dictionary = {}

var _run: WeakRef


func _init(run: RunState) -> void:
	_run = weakref(run)


func _r() -> RunState:
	return _run.get_ref() as RunState


## 남작군 ⚑ (C-134): 이 밤 「넓히는 일」을 했나 — 새 포탈 거점 · 흔적 (어느 영지든) · 경계 강적 · 문지기 처치 · 동 영지 전투 n번↑. 깃발을 합치기 전에 부름
func night_expanded(night: NightMapLogic) -> bool:
	var run: RunState = _r()
	if night.east_wins >= night.rules.baron_east_battles:
		return true
	for key: String in night.flags:
		if run.field_flags.has(key):
			continue
		if key.begins_with(Flags.BASE_OPEN) or key.begins_with(Flags.SLAIN) or key.begins_with(Flags.GATE):
			return true
		if key.begins_with(Flags.CLUE) and not key.begins_with("clue:west_tutorial"):
			return true
	return false


## 남작군 ⚑를 출발 칸으로 (밀어내기 · 포위 막음 · 반격 방어전). 그 새벽엔 안 움직임
func baron_reset() -> void:
	var run: RunState = _r()
	if baron_flag.is_empty() or bool(baron_flag.get("gone", false)):
		return
	baron_flag["k"] = int(baron_flag.get("base", 8))
	FinalePlan.note_walk(run.field_flags, 0)
	baron_flag["hold"] = true
	baron_flag.erase("forced")
	baron_flag.erase("warned")


## 남작군 ⚑는 살아 있는 강한 몹 (검문소 대장 등) 칸에 서지 않음 — 그 몹이 사라지고 길이 열리므로. 그 칸이면 step 쪽 (−1 = 성, +1 = 출발 칸)으로 한 칸 더
func baron_free_k(k: int, step: int) -> int:
	var run: RunState = _r()
	var map: NightMapData = load(RunState.FRONTIER_MAP)
	for id: String in map.strong:
		var s: Dictionary = map.site(id)
		if String(s.get("realm", "")) == "east" and String(s.get("kind", "")) == "trunk" and int(s.get("trunk_k", 0)) == k and not run.field_flags.has(Flags.SLAIN + id):
			return k + step
	return k


## 새벽마다 (C-134): 나타남 (8일 06:00, 감찰 S · A면 10일 · C면 7칸) → 넓힌 일이 없으면 성 쪽으로 1칸 (감시면 2칸, 영지민 처음 50 넘으면 +1)
## → 열린 포탈 거점 칸이면 그날 밤 포위 · 성 (0칸)이면 그날 밤 반격 방어전. 동 문지기를 잡으면 그 자리에서 멈춤 (결전만 남음)
## 남작군이 큰길을 걸어오는 중인가
func marching() -> bool:
	return not baron_flag.is_empty() and not bool(baron_flag.get("gone", false)) and int(baron_flag.get("k", 0)) > 0


func baron_dawn(dawn_day: int, expanded: bool, notes: Array[String], pushed: bool = false, finale_lost: bool = false) -> void:
	var run: RunState = _r()
	if run.territory == null or run.act_over != "" or run.opening.west_phase():  # 송곳니를 잡을 때까지 ⚑ 멈춤 (C-143)
		return
	var r: FieldRules = load("res://data/field/rules.tres")
	if finale_lost:  # 결전 패배 (C-119 반격 예고는 _dwarf_dawn): ⚑를 성 앞 2칸에 → 새벽마다 넓히기와 상관없이 1칸
		var base: int = int(baron_flag.get("base", r.baron_start_k))
		baron_flag = {"k": 2, "base": base, "day": int(baron_flag.get("day", dawn_day)), "forced": true, "warned": true, "grew": bool(baron_flag.get("grew", false))}
		notes.append("남작군 깃발이 성 앞 2칸에 꽂혔습니다.")
		run.territory.shop.reset_deals()
		run.territory.reasons.advise_defense()  # 방어 권유 (C-138)
		return
	_varg_dawn(dawn_day, notes)
	if run.field_flags.has(Flags.GATE + "east") and not bool(run.defense.counter.get("finale", false)):
		if not baron_flag.is_empty() and not bool(baron_flag.get("gone", false)):
			baron_flag["gone"] = true
			notes.append("남작군 깃발이 물러갔습니다. 사병대장을 잃은 군대는 남작의 성벽 뒤로 숨었습니다. 이제 남은 건 남작 본인뿐입니다.")
		elif baron_flag.is_empty():
			baron_flag = {"gone": true}
		return
	if bool(baron_flag.get("gone", false)):
		return
	if baron_flag.is_empty():
		var grade: String = String(run.territory.audit.result.get("grade", ""))
		var appear: int = run.rescue_log.story_date(r.baron_appear_day)
		if dawn_day < appear:
			return
		var k: int = r.baron_c_start_k if grade == "C" else r.baron_start_k
		baron_flag = {"k": k, "base": k, "day": dawn_day}
		_call_vanguard(dawn_day)
		var flag: String = "세바스: 동쪽 큰길에 금빛 태양 깃발이 섰습니다. 장부로 안 되니 창을 보냈군요."
		if _vanguard_on(dawn_day):  # 새 이야기 (C-260): 깃발은 이틀 서 있고, 오늘 밤엔 선발대가 옴
			notes.append("%s 본대보다 먼저 **오늘 밤** 선발대가 성 앞까지 올 겁니다.%s" % [flag, run.defense.defense_hint(DEFENSE_HINT)])
		else:
			notes.append("%s 오늘 밤은 먼저 오는 손님이 있으니, 선발대는 그다음 밤에 올 겁니다." % flag if _busy_on(dawn_day) else "%s 다른 군대가 먼저 잡혀 있으니, 선발대는 그다음 밤에 올 겁니다." % flag)
		run.territory.reasons.advise_defense()
		return
	_call_vanguard(dawn_day)  # 다른 군대와 겹쳤으면 비는 밤에
	if _vanguard_on(dawn_day):  # 밀렸던 선발대가 정말 오는 날
		notes.append("세바스: 미뤄 두었던 손님입니다. **오늘 밤** 남작의 선발대가 성 앞까지 올 겁니다.%s" % run.defense.defense_hint(DEFENSE_HINT))
	if dawn_day < int(baron_flag.get("day", dawn_day)) + BaronRules.kept().flag_wait and not pushed:
		return
	var refugees: int = int(baron_flag.get("refugees", 0))
	if refugees > 0:  # 밀어낸 다음 새벽: 남작령 사람들이 갈림길 면접 없이 들어옴
		run.territory.book.add_new(refugees, "migrant")
		baron_flag.erase("refugees")
		notes.append("남작령 사람 %d명이 짐을 싸서 우리 쪽으로 왔다. 「거기보단 낫겠지요.」 (영지민 +%d)" % [refugees, refugees])
	if pushed:
		baron_reset()
		baron_flag["refugees"] = r.baron_residents
		baron_flag.erase("hold")
		notes.append("남작군 깃발이 %d칸으로 물러갔습니다." % int(baron_flag.k))
		return
	var siege_res: String = String(baron_flag.get("siege", ""))
	baron_flag.erase("siege")
	if siege_res == "held" or bool(baron_flag.get("hold", false)):
		if siege_res == "held":
			baron_reset()
			notes.append("거점을 지켜 냈습니다. 남작군 깃발이 %d칸으로 물러갔습니다." % int(baron_flag.k))
		baron_flag.erase("hold")
		return
	var why: Array[String] = []
	var steps: int = _steps(expanded, siege_res, why)
	if run.territory.shop.flag_day == dawn_day - 1:  # 상점 「깃발 하루 늦추기」
		notes.append("남작군이 큰길 여관에서 나오지 않았습니다. 깃발은 술통에 꽂혀 있답니다.")
		return
	var push: int = SebasErrand.flag_push(run, dawn_day)  # 세바스의 심부름: 다리를 끊으면 멈추고, 망꾼을 두면 한 칸 더
	if push < 0:
		steps = 0
	elif push > 0:
		steps += push
		why.append("망꾼이 돌아감")
	var before: int = int(baron_flag.k)
	var aim: int = maxi(before - steps, 0)
	baron_flag["k"] = baron_free_k(aim, -1) if steps > 0 else before
	if not bool(baron_flag.get("forced", false)):
		FinalePlan.note_walk(run.field_flags, int(baron_flag.get("base", before)) - int(baron_flag.k))
	var k_now: int = int(baron_flag.k)
	if k_now != aim:
		why.append("강적이 지키는 %d칸을 건너뜀" % aim)
	if steps == 0:
		notes.append("남작군 깃발은 %d칸에 머물러 있습니다. (%s)" % [k_now, "길이 끊김" if push < 0 else "어젯밤 영지를 넓힘"])
		return
	notes.append("남작군 깃발이 다가왔습니다: %d칸 → %d칸 (%s)" % [before, k_now, " · ".join(why)])
	if k_now <= r.baron_near and k_now > 0 and not bool(baron_flag.get("warned", false)):
		baron_flag["warned"] = true
		notes.append("세바스: 아가씨, 깃발이 보입니다. 방어 준비를 권합니다.")
		if run.territory != null:  # 방어 시설 짓기 창 (C-138)
			run.territory.reasons.advise_defense()
	if k_now == 0:
		if run.defense.counter.is_empty():
			run.defense.counter = {"day": dawn_day, "realm": "east", "finale": false}
			notes.append("세바스: 남작군이 대문 앞에 깃발을 꽂았습니다. **오늘 밤** 성으로 옵니다.%s" % run.defense.defense_hint(" 방어 시설을 손봐 두십시오."))
		return
	if siege.is_empty():
		var map: NightMapData = load(RunState.FRONTIER_MAP)
		for s: Dictionary in map.sites:
			var at: String = String(s.id)
			if String(s.get("realm", "")) == "east" and String(s.get("kind", "")) == "trunk" and int(s.get("trunk_k", 0)) == k_now \
					and run.field_flags.has(Flags.BASE_OPEN + at) and int(run.field_flags.get(Flags.BASE_CLOSED + at, 0)) <= dawn_day and NightMapLogic.site_in_act(map, at, run.field_flags):
				siege = {"day": dawn_day, "site": at, "baron": true}
				notes.append("세바스: 남작군 깃발이 %s에 닿았습니다. **오늘 밤** 거점이 포위됩니다. 거기서 출전하면 막을 수 있습니다." % String(s.get("name", "")))


## 이 새벽 깃발이 걸어올 칸 수. 까닭은 why에
func _steps(expanded: bool, siege_res: String, why: Array[String]) -> int:
	var run: RunState = _r()
	var r: FieldRules = load("res://data/field/rules.tres")
	var steps: int = 0
	if bool(baron_flag.get("forced", false)):
		steps = 1
		why.append("결전에서 진 뒤")
	elif siege_res == "lost":
		steps = 1
		why.append("거점을 잃음")
	elif not expanded:
		steps = 2 if run.territory.suspicion >= r.baron_watch_suspicion else 1
		why.append("어젯밤 영지를 넓히지 않음" + (" · 의심 감시 (2칸)" if steps == 2 else ""))
	if not bool(baron_flag.get("grew", false)) and run.territory.book.people.size() > r.baron_pop:
		baron_flag["grew"] = true
		steps += 1
		why.append("영지민이 %d명을 넘어 눈에 띔 (+1칸)" % r.baron_pop)
	if run.territory.secret.take_baron_flag_report():  # 남작의 보고서가 감찰 뒤에 감 (C-161, 의심 70↑ 한 번)
		steps += r.baron_report_steps
		why.append("남작의 보고서 (+%d칸)" % r.baron_report_steps)
	return steps


## 선발대를 오늘 밤에 걺 (C-260). 이미 다른 군대가 잡혀 있으면 그 밤이 지난 새벽에 다시
func _call_vanguard(dawn_day: int) -> void:
	var run: RunState = _r()
	if run.field_flags.has(Flags.VANGUARD) or not run.defense.counter.is_empty():
		return
	run.defense.counter = {"day": dawn_day, "realm": "east", "finale": false, "vanguard": true}
	run.territory.reasons.vanguard = "wait"


## 이 새벽의 밤에 정말 선발대가 오나 (교단의 진격과 겹치면 교단이 먼저 — NightDefense.counter_tonight)
func _vanguard_on(dawn_day: int) -> bool:
	var run: RunState = _r()
	return not run.field_flags.has(Flags.VANGUARD) and bool(run.defense.counter.get("vanguard", false)) and int(run.defense.counter.day) <= dawn_day and run.territory.secret.crusade_day != dawn_day


## 오늘 밤 다른 군대 (교단 · 이웃 영지)가 오나
func _busy_on(dawn_day: int) -> bool:
	var run: RunState = _r()
	return run.territory.secret.crusade_day == dawn_day or (not run.defense.counter.is_empty() and int(run.defense.counter.day) <= dawn_day)


## 10일 밤이 지난 새벽 (C-260): 바르그가 큰길로 내려옴 → 동 14칸 거점이 비어 열리고, 흔적 없이도 바르그에게 갈 수 있음
func _varg_dawn(dawn_day: int, notes: Array[String]) -> void:
	var run: RunState = _r()
	var r: BaronRules = BaronRules.kept()
	if dawn_day < run.rescue_log.story_date(r.prep_day + 1) or run.field_flags.has(Flags.VARG_ROAD) or run.field_flags.has(Flags.GATE + "east") or not run.field_flags.has(Flags.VANGUARD):
		return
	run.field_flags[Flags.VARG_ROAD] = true
	if not run.field_flags.has(Flags.BASE_OPEN + r.varg_base):
		run.field_flags[Flags.BASE_OPEN + r.varg_base] = true
		run.sync_portal()  # C-335
	notes.append("세바스: 「금니 바르그가 제 성을 비우고 본대를 끌고 큰길로 내려왔답니다. 금고를 싣고요. 품삯이 밀렸으니, 못 받으면 그대로 떠날 셈이겠지요.」 (%s)" % run.base_start_text(r.varg_base, "방앗간 마을").trim_suffix("."))
	notes.append("세바스: 「남작은 등을 성안으로 들여놓았답니다. 등 대신 사람을 세웠군요. 큰길이 모처럼 어둡습니다.」")  # 큰길이 열리는 까닭 (가안)


## 해 질 녘 · 영주 집 창 한 줄 (C-134): 「남작군 — 성까지 n칸」 ("" = 없음 · 사라짐)
func baron_text() -> String:
	var run: RunState = _r()
	if baron_flag.is_empty() or bool(baron_flag.get("gone", false)):
		return ""
	var weight: String = FinalePlan.walk_text(run.field_flags)
	return "남작군 — 성까지 %d칸%s%s" % [int(baron_flag.get("k", 0)), " (아직 움직이지 않음)" if baron_waiting() else "", " · " + weight if weight != "" else ""]


## 새 이야기 (C-260): 깃발이 선 뒤 이틀은 본대를 기다리며 서 있음
func baron_waiting(night_day: int = -1) -> bool:
	var run: RunState = _r()
	return not baron_flag.is_empty() and (night_day if night_day > 0 else run.next_night_day()) + 1 < int(baron_flag.get("day", 0)) + BaronRules.kept().flag_wait


## 남작군 ⚑를 n칸 뒤로 (C-141 고유 보상) → 문장 ("" = ⚑ 없음)
func baron_step_back(n: int) -> String:
	if baron_flag.is_empty() or bool(baron_flag.get("gone", false)) or not baron_flag.has("k") or n <= 0:
		return ""
	var before: int = int(baron_flag.k)
	baron_flag["k"] = baron_free_k(before + n, 1)
	return "남작군 ⚑ %d칸 뒤로 (성까지 %d칸)" % [int(baron_flag.k) - before, int(baron_flag.k)]


func to_dict() -> Dictionary:
	return {
		"siege": siege.duplicate(), "baron_flag": baron_flag.duplicate(),
	}


func load_dict(d: Dictionary) -> void:
	var sg: Dictionary = d.get("siege", {})
	siege = {} if sg.is_empty() else {"day": int(sg.day), "site": String(sg.site)}
	if bool(sg.get("baron", false)):
		siege["baron"] = true
	baron_flag = d.get("baron_flag", {})
	for key: String in ["k", "base", "day", "refugees"]:  # JSON 숫자는 float로 옴
		if baron_flag.has(key):
			baron_flag[key] = int(baron_flag[key])
