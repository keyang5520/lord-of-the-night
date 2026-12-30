extends SceneTree
## 「거짓말 한 줄기」 규칙 (LieThread): 핑계 · 낮의 물음 · 어젯밤 반응 · 4일 밤 요나스와 그 가족 · 7일 식탁 · 저장. 화면 없이.
## 실행: Godot --headless --path . --script res://tests/test_lie_thread.gd

var _failures: int = 0


func _init() -> void:
	_run("핑계 한 번", _test_alibi)
	_run("물음에 대답", _test_talks)
	_run("해 질 녘까지 안 만남", _test_miss)
	_run("어젯밤 나쁜 짓", _test_react)
	_run("4일 밤 모닥불", _test_night)
	_run("5일 낮 가족", _test_visit)
	_run("7일 식탁", _test_table)
	_run("감찰 뒤 8 ~ 11일", _test_late)
	_run("믿는 말 · 움막 · 결말", _test_trust)
	_run("동료 3성 사연은 2막", _test_star)
	_run("저장 · 옛 저장", _test_save)
	print("")
	print("실패 %d개" % _failures if _failures > 0 else "모두 통과")
	quit(1 if _failures > 0 else 0)


func _run(test_name: String, test: Callable) -> void:
	print("[%s]" % test_name)
	test.call()


func _check(cond: bool, label: String) -> void:
	print("  %s %s" % ["ok  " if cond else "FAIL", label])
	if not cond:
		_failures += 1


func _story(day: int, alibi: String = "sick") -> RunState:
	var run := RunState.new(load("res://data/run/stage1_field.tres"))
	run.rng.seed = 7
	run.start()
	run.territory.day = day
	run.territory.minute = 420
	run.territory.suspicion = 20
	for i in 3:
		run.territory.book.add(run.territory.book.make("native", "human"))
	if alibi != "":
		run.field_flags["alibi"] = alibi
	return run


func _test_alibi() -> void:
	var run: RunState = _story(1, "")
	_check(LieThread.alibi_due(run) and LieThread.today(run).is_empty(), "1일 저녁: 고를 차례 · 낮에는 아무도 안 물음")
	var line: String = LieThread.pick_alibi(run, "pray")
	_check(run.field_flags.alibi == "pray" and line.contains("밤새 기도했다") and not LieThread.alibi_due(run), "한 번만 고름")
	_check(LieThread.pick_alibi(run, "sick") == "" and LieThread.journal(run)[0].contains("밤새 기도했다"), "못 바꾸고, 일지에 남음")


func _test_talks() -> void:
	var run: RunState = _story(2)
	run.territory.minute = 60
	_check(LieThread.today(run).is_empty(), "2일 아침에는 아직 안 물음 (오후부터)")
	run.territory.minute = 420
	var now: Dictionary = LieThread.today(run)
	_check(now.get("id", "") == "window" and String(run.territory.book.by_id(int(now.who)).name) == "토빈", "2일: 토빈의 죽 (%s)" % [now])
	var res: Dictionary = LieThread.answer_talk(run, "window", "sick")
	_check(bool(res.ok) and run.territory.suspicion == 18 and LieThread.today(run).is_empty(), "맞으면 의심 −2 · 오늘은 끝")
	run.territory.day = 3
	now = LieThread.today(run)
	_check(now.get("id", "") == "wine", "3일: 와인잔")
	res = LieThread.answer_talk(run, "wine", "pray")
	_check(not bool(res.ok) and run.territory.suspicion == 22 and String(res.line).contains("열이 나서") and LieThread.slipped(run) == "pray", "어긋나면 의심 +4 · 까닭이 적힘 · 남작이 들음")
	run.territory.day = 4
	_check(LieThread.today(run).is_empty(), "4일: 나쁜 짓이 없으면 안 뜸")
	run.territory.day = 6
	_check(LieThread.today(run).get("id", "") == "mirror", "6일: 거울")
	run.territory.gold = 50
	_check(LieThread.buy_mirror(run).contains("장식") and run.territory.gold == 30, "거울을 사서 넘어감")


func _test_miss() -> void:
	var run: RunState = _story(2)
	LieThread.today(run)
	var line: String = LieThread.miss(run)
	_check(run.territory.suspicion == 23 and line.contains("토빈") and line.contains("+3"), "의심 +3 · 누구 때문인지 글로 (%s)" % line)
	_check(LieThread.miss(run) == "" and LieThread.today(run).is_empty(), "한 번만")


func _test_react() -> void:
	var run: RunState = _story(8)
	NightMemo.add(run.field_flags, 7, NightMemo.WITNESS)
	NightMemo.add(run.field_flags, 7, NightMemo.DRANK)
	var now: Dictionary = LieThread.today(run)
	_check(String(now.get("id", "")) == "witness:0" and String(now.kind) == "react", "놓친 목격자가 먼저 · 하루 하나")
	LieThread.answer_react(run, "witness:0", "soft")
	_check(run.territory.suspicion == 17 and LieThread.today(run).is_empty(), "웃어넘기면 의심 −3")
	_check(LieThread.gossip(run, 0) != "", "만난 뒤에도 하루 종일 수군거림")
	_check(LieThread.table_witness(run)[1].contains("킥킥"), "식탁: 웃어넘긴 이야기로 돌아옴")
	run.territory.day = 9
	_check(LieThread.today(run).is_empty() and LieThread.gossip(run, 0) == "", "어젯밤 일이 없으면 안 뜸")
	var early: RunState = _story(3)
	early.field_flags.merge({"lie:said:window": "sick", "last_night": {"day": 2, "escaped": 2}})
	_check(String(LieThread.today(early).id) == "wine" and LieThread.lead(early).contains("손이 있대요") and int(early.field_flags["lie:seen"]) == 2, "정해진 물음의 날에도 첫마디에 어젯밤이 묻어남")


func _night(run: RunState, day: int) -> NightMapLogic:
	var night := NightMapLogic.new(load(RunState.FRONTIER_MAP), load("res://data/field/rules.tres"), day)
	night.flags = run.field_flags.duplicate()
	night.rng.seed = 3
	night.pins_maker.place_pins()
	night.pins_maker.place_jonas()
	return night


func _test_night() -> void:
	var run: RunState = _story(4)
	var night: NightMapLogic = _night(run, 4)
	_check(String(night.pins.w_t3.get("event", "")) == "traveler_jonas" and night.pins.values().filter(func(p: Dictionary) -> bool: return p.kind == "traveler").size() == 1, "4일 밤 서쪽 길목에 늘 있음 · 나그네는 하나")
	night.site = "w_t3"
	_check(night.must_choose_event(night.pin_here()) != null and night.site_work.pin_options().size() == 3, "꼭 하나를 고름")
	night.site_work.act("choice:0")
	_check(night.flags.jonas == "drank" and int(night.flags.jonas_day) == 4 and int(night.loot.blood) == 10 and night.suspicion == 10, "마심: 피 10 · 의심 +10")
	_check(NightPins.jonas_site({}, 5, night.rules) == "e_t1" and NightPins.jonas_site(night.flags, 5, night.rules) == "", "못 만났으면 5일 밤 동쪽 길목")
	var other: NightMapLogic = _night(run, 4)
	other.site = "w_t3"
	other.site_work.act("choice:2")
	_check(other.flags.jonas == "spared" and other.suspicion == 0, "살려 둠")


func _visit(jonas: String, how: String) -> RunState:
	var run: RunState = _story(5)
	run.field_flags.merge({"jonas": jonas, "jonas_day": 4, "lie:said:window": "sick", "lie:said:wine": "sick"})
	_check(String(LieThread.today(run).get("kind", "")) == "visit", "%s: 5일 낮 문 앞" % jonas)
	LieThread.answer_visit(run, how)
	return run


func _names(run: RunState) -> Array:
	return run.territory.book.people.map(func(p: Dictionary) -> String: return p.name)


func _test_visit() -> void:
	var run: RunState = _visit("drank", "lied")
	_check(_names(run).has("한나") and not _names(run).has("요나스") and run.territory.suspicion == 20, "못 봤다고 함: 한나만 남아 기다림")
	_check(BaronScenes.supper(run).pages.any(func(p: Dictionary) -> bool: return p.left == "hanna"), "12일 저녁에 한나의 한마디")
	run = _visit("drank", "truth")
	_check(_names(run).has("한나") and run.territory.suspicion == 27, "말함: 의심 +8 (저울 −10%) · 그래도 남음")
	run = _visit("spared", "known")
	_check(_names(run).has("요나스") and _names(run).has("한나"), "살렸으면 가족이 다 옴")
	run = _story(5)
	run.field_flags.merge({"jonas": "drank", "jonas_day": 4})
	LieThread.today(run)
	_check(LieThread.miss(run).contains("해가 질 때까지") and run.field_flags.jonas_end == "lied", "안 나가면 기다리다 남음")


func _test_table() -> void:
	var run: RunState = _story(7, "sleep")
	var audit: AuditLogic = run.territory.audit
	audit.start()
	audit.result["baron"] = ""
	audit.choose_night("dine")
	_check(LieThread.table_question(run).contains("「일찍 잠들었다」"), "남작이 글자 그대로 되물음")
	var before: int = int(audit.result.night_score)
	var res: Dictionary = LieThread.answer_table(run, "sleep")
	_check(bool(res.vouch) and run.territory.suspicion == 18, "맞으면 마을이 거듦")
	res = LieThread.answer_table(run, "sick")
	_check(not bool(res.ok) and run.territory.suspicion == 25 and int(audit.result.night_score) < before, "바꾸면 의심 +8 · 밤 점수 −")
	run.field_flags.merge({"alibi_slip": "wine", "lie:said:wine": "pray"})
	_check(LieThread.table_question(run).contains("일찍 잠들었다") and LieThread.table_question(run).contains("밤새 기도했다"), "어긋난 두 말을 나란히")
	_check(not bool(LieThread.answer_table(run, "sleep").vouch), "이미 어긋났으면 거들지 않음")


func _test_late() -> void:
	var run: RunState = _story(8)
	TestPreset._skip_opening(run, run.territory)
	run.field_flags.merge({"lie:said:window": "sick", "lie:said:wine": "sick", "lie:said:mirror": "sick", "audit7:alibi": "vouched"})
	run.defense.counter = {"day": 8, "vanguard": true}
	_check(LieThread.today(run).get("id", "") == "late:varg", "8일 낮: 바르그")
	_check(LateDays.answer(run, "varg", "asked") != "" and run.field_flags.varg_coin == "asked", "제 값을 물음")
	run.defense.counter = {}
	run.field_flags["vanguard"] = "held"
	run.territory.day = 9
	_check(LieThread.today(run).get("id", "") == "late:after" and LieThread.trusted(run), "9일 낮: 어린 병사 · 마을이 믿음")
	var n: int = run.territory.book.people.size()
	LateDays.answer(run, "after", "stay")
	_check(run.territory.book.people.size() == n + 1, "니코가 남음")
	run.territory.day = 10
	_check(LieThread.today(run).get("id", "") == "late:eyes", "10일 낮: 남작이 보낸 의사 (누구나)")
	var worry: int = run.territory.suspicion
	LateDays.answer(run, "eyes", "scare")
	_check(run.territory.suspicion > worry + 10 and String(FinalePlan.finale_battles(run.field_flags)[0]).split("|").size() < String(FinalePlan.finale_battles({})[0]).split("|").size(), "진짜로 짚게 하면 의심이 크게 · 결전 첫 판 적 −1")
	run.field_flags["prep10:powder"] = true
	run.territory.day = 11
	_check(LieThread.today(run).is_empty(), "11일 낮: 문 앞에 오는 사람 없음")
	_check(str(BaronPlan.dawn_lines(run, 11)).contains("노새"), "11일 새벽: 노새는 한 줄")
	var text: String = str(LedgerScene.build(run, run.tonight_party_ids(), 11).steps)
	_check(text.contains("정말이었네"), "11일 장부에 바르그의 값")
	_check(["일곱 달 밀린 품삯", "잿불 마을까지", "조용히 처리할 것", "땅을 뺏길까 봐", "성 숲길 안내"].all(func(w: String) -> bool: return text.contains(w)), "장부: 영수증 · 땅 · 안 알린 까닭")


func _test_trust() -> void:
	var run: RunState = _story(12)
	_check(LieThread.trust(run) == 0, "아직 0/3")
	run.field_flags.merge({"lie:said:window": "sick", "lie:said:wine": "sick", "lie:said:mirror": "pray"})
	LieThread.add_trust(run)
	_check(LieThread.trust(run) == 3, "맞힌 말 둘 + 심부름 하나")
	var hut: Dictionary = {"id": "hovel", "uid": 7001, "pos": Vector2i(run.territory.castle_center()) + Vector2i(3, 3), "days_left": 0, "level": 1}
	run.territory.buildings.append(hut)
	_check(LieThread.sees_back_door(run), "가까운 움막: 뒷문이 보임")
	run.field_flags["jonas_end"] = "truth"
	var good: String = "|".join(EndingText.lines_for("won:east", 12, run))
	_check(EndingText.village(run) == "trusted", "믿게 한 판: 창문이 켜짐")
	run.field_flags.erase("lie:trust")
	run.field_flags["lie:said:wine"] = "pray"
	run.field_flags["jonas_end"] = "dream"
	var other: String = "|".join(EndingText.lines_for("won:east", 12, run))
	_check(good.contains("붉은 장갑") and other.contains("요정이다") and EndingText.village(run) == "slip", "모닥불과 창문이 판마다 다름")
	_check(EndingText.done_text("잿불령", 12, 8, 20, "jailed", run).contains("내가 한 말"), "1막 완료 화면에 이 판의 거짓말")


func _test_star() -> void:
	var run: RunState = _story(12)
	for named: String in ["h_brann", "h_bram", "h_sera", "h_kas", "h_elin"]:
		var d: RescueData = RescueData.of(named)
		_check(d.join_star == 2, "%s: ★2로 합류" % d.display_name)
		run.levels[run.add_hunter(d.join_star, d.job, d.display_name, named)] = 8
		run.stories.wins[named] = 30
	run.stories.check_open()
	_check(run.stories.state.is_empty() and run.stories.journal().is_empty() and not run.stories.more_to_tell("h_brann"), "30번을 함께 이겨도 1막에는 사연 · 승급이 없음")
	run.hunter_list[0].star = 1  # ★1로 합류하던 때의 저장
	run.hunter_list[1].name = "브람"  # 하겐의 옛 이름
	run.stories.state = {"st_brann_1": "ready", "st_sera": "open"}
	var steel: int = run.territory.amount_of("steel")
	var back: RunState = RunState.from_dict(run.plan, JSON.parse_string(JSON.stringify(run.to_dict())))
	_check(int(back.hunter_list[0].star) == 2, "옛 ★1 브란은 불러올 때 ★2")
	_check(String(back.hunter_list[1].name) == "하겐", "옛 저장의 이름도 하겐으로")
	var notes: Array[String] = []
	back.stories.dawn(notes)
	_check(back.stories.state.is_empty() and back.stories.night_pins().is_empty() and back.territory.amount_of("steel") > steel and notes.is_empty(), "열려 있던 사연은 말없이 접힘 · 낮 준비 값은 돌려줌")
	_check(str(BaronScenes.supper(run).pages).count("다녀와서 들을게") == 1, "마지막 저녁: 한 사람만 다음 이야기를 꺼내다 맒")


func _test_save() -> void:
	var run: RunState = _story(2)
	LieThread.today(run)
	var back: RunState = RunState.from_dict(load("res://data/run/stage1_field.tres"), JSON.parse_string(JSON.stringify(run.to_dict())))
	_check(back.field_flags.alibi == "sick" and LieThread.today(back).get("id", "") == "window", "저장했다 열어도 그대로")
	var old: RunState = _story(6, "")
	_check(LieThread.today(old).is_empty() and LieThread.said(old).contains("열이"), "핑계가 없던 옛 저장: 물음 없음 · 식탁은 앓아누움")
