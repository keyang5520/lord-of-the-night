extends SceneTree
## 낮에 고르는 것마다 고민이 있나: 심부름 · 낮 사람의 물음 · 어젯밤 반응 · 문 앞의 손님. 공포 (저울)를 빼고 봐도 무조건 나은 쪽이 없어야 함.
## 그리고 단추에 보이는 효과가 고른 뒤 실제로 바뀌는 것과 같은지.

var _fails: int = 0


func _init() -> void:
	_run.call_deferred()


func _run() -> void:
	_errands()
	_people()
	_true_numbers()
	_text()
	print("모두 통과" if _fails == 0 else "실패 %d" % _fails)
	quit(1 if _fails > 0 else 0)


func _check(ok: bool, what: String) -> void:
	print(("  ✔ " if ok else "  ✘ ") + what)
	_fails += int(not ok)


func _story(day: int, scale: int = 0) -> RunState:
	var run := RunState.new(load("res://data/run/stage1_field.tres"))
	run.rng.seed = 7
	run.start()
	run.territory.day = day
	run.territory.minute = 420
	run.territory.suspicion = 40
	run.territory.gold = 300
	run.territory.rule_scale = scale
	run.field_flags["alibi"] = "sick"
	for i in 3:
		run.territory.book.add(run.territory.book.make("native", "human"))
	return run


func _judge(what: String, options: Dictionary) -> void:
	for name: String in options:
		print("      %s · %s: %s" % [what, name, ChoiceFx.text(options[name])])
	var bad: Array[String] = ChoiceFx.pointless(options)
	_check(options.size() >= 2 and bad.is_empty(), "%s: 무조건 나은 쪽 없음%s" % [what, "" if bad.is_empty() else " (고를 까닭이 없음: %s)" % ", ".join(bad)])


func _errands() -> void:
	print("[세바스의 심부름]")
	_check(ChoiceFx.pointless({"safe": {}, "risk": {"suspicion": 8}}) == (["risk"] as Array[String]) and ChoiceFx.pointless({"safe": {}, "risk": {"suspicion": 8, "scale": 8}}).size() == 1, "의심만 오르는 쪽은 걸러 냄 (공포만 다른 것도)")
	for row: Dictionary in ErrandEffects.table().rows:
		_judge("%s일 %s" % [row.day, row.id], {String(row.a.title): SebasErrand.outcome(row, "a"), String(row.b.title): SebasErrand.outcome(row, "b")})
		for side: String in ["a", "b"]:
			var fx: Dictionary = row[side].get("fx", {})
			_check((fx.has("drop") or fx.has("soft") or fx.has("finale")) == (String(row[side].get("gain", "")) != ""), "%s %s: 밤에 얻는 것이 글로 적힘" % [row.id, side])


func _people() -> void:
	print("[낮 사람 · 문 앞의 손님]")
	for scale: int in [0, 60, -60]:
		var run: RunState = _story(6, scale)
		var path: String = RulePath.word(RulePath.of(run.territory))
		for id: String in LieThread.TALK_ORDER:
			for said: String in LieThread.ALIBIS:
				run.field_flags["alibi"] = said
				_judge("%s %s (%s)" % [path, id, said], LieThread.outcomes(run, id))
		for kind: String in LieThread.REACTS:
			for i in (LieThread.REACTS[kind] as Array).size():
				var row: Dictionary = LieThread.react_row("%s:%d" % [kind, i])
				_check(["soft", "hard", "take"].all(func(how: String) -> bool: return String(row.get(how, "")) != "" and String(row.get(how + "_end", "")) != ""), "%s %d: 세 대답과 끝" % [kind, i])
			_judge("%s %s" % [path, kind], LieThread.outcomes(run, kind + ":0"))
		_judge("%s 피난민" % path, LieThread.outcomes(run, "march"))
		for jonas: String in ["drank", "spared"]:
			run.field_flags["jonas"] = jonas
			_judge("%s 요나스 (%s)" % [path, jonas], LieThread.outcomes(run, "jonas"))
		for trusted: bool in [false, true]:
			run.field_flags["alibi"] = "sick"
			for id: String in LieThread.TALK_ORDER:
				run.field_flags["lie:said:" + id] = "sick" if trusted else "none"
			for name: String in ["varg", "after", "door", "eyes"]:
				_judge("%s %s%s" % [path, name, " (믿음)" if trusted else ""], LateDays.outcomes(run, name))


## 단추의 숫자 = 고른 뒤 바뀐 것
func _true_numbers() -> void:
	print("[보인 대로 바뀜]")
	for how: String in ["soft", "hard", "take"]:
		var run: RunState = _story(8)
		run.field_flags["lie:open"] = true
		var fx: Dictionary = LieThread.outcomes(run, "witness:0")[how]
		var t: TerritoryLogic = run.territory
		var before: Array[int] = [t.suspicion, t.gold, t.rule_scale]
		var line: String = LieThread.answer_react(run, "witness:0", how)
		_check(t.suspicion - before[0] == ChoiceFx.worry(t, int(fx.suspicion)) and t.gold - before[1] == int(fx.get("gold", 0)) and t.rule_scale - before[2] == int(fx.get("scale", 0)), "%s: %s" % [how, line])
	for id: String in ["witness:0", "witness:1", "witness:2", "drank:0", "drank:1"]:  # 챙긴 물건은 이야기에 나온 것, 금화는 상인이 산 것만
		var take: Dictionary = LieThread.outcomes(_story(8), id).take
		var end: String = String(LieThread.react_row(id).take_end)
		_check(take.size() == 2 and take.has("suspicion") and (not take.has("gold") or end.contains("상인이 금화를 치르고")) and end.contains({"witness:0": "빵", "witness:1": "강철", "witness:2": "판자"}.get(id, "금화")), "%s 챙김: %s" % [id, ChoiceFx.text(take)])
	_check(Array(LieThread.ALIBIS).all(func(a: String) -> bool: return not (_story(3).territory.rules.lie_gifts[a] as Dictionary).has("gold")), "핑계를 들은 마을은 금화를 걷어 주지 않음")
	var away: RunState = _story(6)
	away.field_flags["jonas"] = "drank"
	_check(not LieThread.outcomes(away, "jonas").sent.has("scale"), "노자를 드려: 공포가 안 오름")
	for pick: String in ["pray", "sleep"]:
		var run: RunState = _story(3)
		run.field_flags["lie:open"] = true
		run.territory.book.people[0].fatigue = 50
		var mood: int = run.territory.book.mood(run.territory.book.people[0])
		var res: Dictionary = LieThread.answer_talk(run, "wine", pick)
		_check(not bool(res.ok) and LieThread.slipped(run) == pick and (run.territory.book.mood(run.territory.book.people[0]) > mood if pick == "pray" else int(run.territory.book.people[0].fatigue) == 38), "다른 핑계: 마을이 챙겨 줌 (%s)" % res.line)
	var d4: RunState = _story(4)
	d4.opening.skip()
	var gold4: int = d4.territory.gold
	SebasErrand.pick(d4, "b")
	var said: Array[String] = SebasErrand.dawn(d4, 5)
	_check(d4.territory.gold == gold4 + 25 and str(said).contains("금화 +25") and str(said).contains("의심 +7"), "심부름의 새벽 글도 실제 값 (%s)" % [said])
	var late: RunState = _story(8)
	late.territory.audit.result = {"grade": "B", "done": true, "day": 7}
	var size: int = BaronPlan.vanguard_count(late)
	LateDays.answer(late, "varg", "asked")
	_check(BaronPlan.vanguard_count(late) == size - 1, "바르그에게 제 값을 물으면 선발대 −1")
	late.field_flags["audit7:asked"] = true
	_check(is_equal_approx(ErrandEffects.soften(late.field_flags, "vanguard"), 0.85), "식탁에서 되물으면 선발대 HP −15%")
	var poor: RunState = _story(8)
	poor.territory.gold = 5
	ChoiceFx.apply(poor.territory, {"gold": -20}, "값")
	_check(poor.territory.gold == 0, "모자라면 있는 만큼만")


func _text() -> void:
	print("[글]")
	var t: TerritoryLogic = _story(4).territory
	_check(ChoiceFx.text({"gold": 30, "suspicion": 5, "scale": 8}) == "얻음 금화 +30 / 잃음 의심 +5 / 공포 −8", ChoiceFx.text({"gold": 30, "suspicion": 5, "scale": 8}))
	_check(ChoiceFx.text({"suspicion": 8}, t).contains("의심 +7") and ChoiceFx.text({}) == "얻는 것도 잃는 것도 없음", "저울이 줄인 뒤의 의심")
