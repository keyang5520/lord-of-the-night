extends "res://tests/support/town_test.gd"
## 저울 사건 · 의심 사건 · 7일 감찰


func _tests() -> void:
	_run("C-030 · C-087: 7일 감찰 (장부 · 마을 · 밤 · 등급 · 취향, 예비 점검 없음)", _test_inspection)
	_run("C-136 감찰 이야기: 호칭 · 남작의 사자 · 에버른 가 공부 · 신분 확인 · 붉은달 성 질문", _test_inspection_story)
	_run("C-137 감찰 선택: 피난민 행렬 · 수색 명단 숨기기 · 진단서 · 남작의 덫", _test_inspection_choices)


## C-020 ⑩: 감찰 (day-play.md 12장)
func _test_inspection() -> void:
	# C-087: 3일 예비 점검 없음 — 3일 16:00이 지나도 아무 일 없음 · 지원자 수 그대로
	var t := _flat()
	t.first_days = true
	t.day = 3
	t.minute = 600
	t.book.add_new(18, "migrant")
	t.audit.taste = "plenty"
	_check(not t.secret.has_method("inspect") and not t.secret.has_method("checklist") and t.secret.applicant_change(4) == 0, "예비 점검 없음 (점검표 · 보상 · 다음 날 면접 +1 없음)")
	# 7일 감찰: 장부 (취향 ×2만) · 마을 · 밤 · 등급
	t.day = 4
	_check(t.audit.days_left() == 3, "4일: 감찰 D-3")
	var ledger: Array[Dictionary] = t.audit.ledger()
	var mults: Dictionary = {}
	for r: Dictionary in ledger:
		mults[r.id] = int(r.mult)
	_check(ledger.size() == 4 and mults.fed_rest == 2 and mults.housed == 1 and mults.suspicion == 1, "장부 4칸, 취향 「풍요」 항목 「먹고 쉬는 영지」만 ×2 (%s)" % [mults])
	var people: int = t.book.population()
	t.day = t.rules.audit_day
	t.minute = t.rules.audit_minute
	_check(t.audit.due(), "7일 18:00: 감찰관 오토 도착")
	t.audit.taste = "clean"  # 마을 가점 ×2 검사
	_put_building(t, "flowerbed", Vector2i(t.map.castle_rect().position) + Vector2i(4, 10))
	_check(int(t.audit.village_seen().plus.get("화단", 0)) == 1 and not t.audit.village_tally().plus.has("화단"), "화단 1개: 눈에는 띄지만 가점은 2개부터")
	_put_building(t, "flowerbed", Vector2i(t.map.castle_rect().position) + Vector2i(30, 30))  # 성에서 멀어도 셈 (C-209)
	var res: Dictionary = t.audit.start()
	_check(not t.audit.due() and int(res.walk.plus.get("화단", 0)) == 1, "화단 2개 (하나는 멀리) → 가점 1단계 (%s)" % [res.walk])
	var many: Dictionary = t.audit.village_tally({"minus": {"노숙자": 3, "무너진 폐허": 6}, "plus": {"빈자리 없는 집": 40, "2레벨 이상 건물": 2, "우물": 1}})
	_check(many.minus == {"노숙자": 2, "무너진 폐허": 2} and many.plus == {"빈자리 없는 집": 3, "우물": 1}, "영지가 커도 종류마다 최대 3단계, 감점은 올림 · 가점은 내림 (%s)" % [many])
	_check(int(res.walk_score) == clampi(20 - 4 * _sum(res.walk.minus) + 8 * _sum(res.walk.plus), 0, 40), "취향 깔끔함: 가점 ×2 (마을 %d)" % res.walk_score)
	t.audit.choose_night("rest")
	t.day = t.rules.audit_day + 1
	var lines: Array[String] = t.audit.finish()
	var total: int = int(res.ledger_score) + int(res.walk_score) + int(t.audit.result.get("night_score", 0))
	var grade: String = "S" if total >= 90 else ("A" if total >= 70 else ("B" if total >= 50 else "C"))
	_check(String(t.audit.result.grade) == grade and lines[0].contains("%s등급" % grade), "8일 06:00 등급 %s (%d점)" % [grade, total])
	_check(t.audit.finish().is_empty(), "등급은 한 번만")
	if grade == "C":
		_check(t.audit.breakfast(true) != "" and t.audit.applicant_change(t.day + 1) == -2, "C → 아침 식사 예: 면접 −2")
	var copy := TerritoryLogic.from_dict(t.map, t.rules, JSON.parse_string(JSON.stringify(t.to_dict())))
	_check(copy.audit.taste == "clean" and String(copy.audit.result.grade) == grade, "저장: 취향 · 등급")
	# 등급 경계 · 저녁 식사 점수
	var g := _flat()
	g.first_days = true
	g.audit.result = {"day": 7, "ledger": {"population": true, "housed": true, "fed_rest": false, "suspicion": true, "tax": true}, "ledger_score": 40, "walk_score": 40, "night": "", "night_score": 0, "done": false, "grade": "", "dine": ""}
	g.audit.choose_night("dine")
	_check(int(g.audit.result.night_score) == mini(g.audit.questions().filter(func(q: Dictionary) -> bool: return q.ok).size() * 7, 20), "저녁 식사: 좋은 답 하나 +7 (최대 20)")
	g.day = 8
	g.audit.finish()
	_check(String(g.audit.result.grade) == ("S" if int(g.audit.result.total) >= 90 else "A") and g.audit.applicant_change(9) == 2, "S · A → 7일 동안 면접 +2 (%d점 %s)" % [g.audit.result.total, g.audit.result.grade])
	# 3일 아침 30명 → 금화 +50
	var c := _flat()
	c.first_days = true
	c.day = 3
	c.book.add_new(28, "migrant")
	var gold: int = c.gold
	var morning: Array[String] = []
	c.secret.morning(morning)
	c.secret.morning(morning)
	_check(c.gold == gold + 50 and morning.size() == 1, "3일 아침 영지민 30명↑: 금화 +50 (한 번)")


func _test_inspection_story() -> void:
	var t := _flat()
	t.first_days = true
	t.day = 1
	_check(t.audit.place_name() == "이름 없는 마을" and t.audit.shown_days_left() == -1 and t.audit.days_left() == 6, "장부 대화 전 (C-150): 이름 칸 「…」 · 감찰 D-n 안 보임")
	t.audit.ledger_told = true
	var saved: Dictionary = t.audit.to_dict()
	saved.erase("ledger_told")
	var told := _flat()
	told.audit.load_dict(saved)
	_check(told.audit.ledger_told, "옛 저장 (C-150 전): 장부 대화는 들은 것으로")
	# 남작의 사자 (4일)
	var sus: int = t.suspicion
	var said: Array[String] = t.audit.meet_envoy("bold")
	_check(t.suspicion == sus + t.rules.audit_envoy_bold_suspicion and said.any(func(l: String) -> bool: return l.contains("맹랑하다")) and said[-1].contains("법은 우리 편") and t.audit.meet_envoy("polite").is_empty(), "남작의 사자: 직접 나서면 의심 +3 · 한 번만")
	# 에버른 가 공부
	_check(t.audit.study_block(2) != "" and t.audit.study_block(3) == "" and t.audit.study_card() == "crest", "공부는 3~6일, 첫 장은 문장")
	var wrong: Array[String] = t.audit.study("crest", "붉은 달과 박쥐", 3)
	_check(wrong[0].contains("아가씨 댁 문장") and t.audit.studied.is_empty() and t.audit.study_block(3).contains("내일"), "틀리면 세바스 한마디 · 내일 다시")
	var right: Array[String] = t.audit.study("crest", "은 백합과 물레방아", 4)
	_check(t.audit.studied == ["crest"] and right[0].contains("1/3") and t.audit.study_card() == "mother", "맞히면 외움 ✓ → 다음 장")
	t.audit.study("mother", "엘레오노라 에버른", 5)
	var last: Array[String] = t.audit.study("river", "은여울 강", 6)
	_check(t.audit.studied.size() == 3 and last[-1].contains("죽은 사람들뿐") and t.audit.study_block(6) == "다 외움", "셋 다 외우면 세바스")
	var copy := AuditLogic.new(t)
	copy.load_dict(JSON.parse_string(JSON.stringify(t.audit.to_dict())))
	_check(copy.studied.size() == 3 and copy.envoy_choice == "bold" and copy.study_day == 6, "저장: 공부 · 사자")
	# 신분 확인: 외웠으면 저절로 맞음 / 안 외웠으면 틀리면 의심 +15
	t.day = t.rules.audit_day
	t.audit.start()
	var ok_lines: Array[String] = t.audit.answer_identity("")
	_check(bool(t.audit.result.identity_ok) and ok_lines[0].contains(String(AuditLogic.STUDY[t.audit.identity_card()].answer)), "외웠으면 신분 확인 저절로 통과")
	t.audit.studied.clear()
	t.audit.start()
	sus = t.suspicion
	var bad: Array[String] = t.audit.answer_identity("모름")
	_check(not bool(t.audit.result.identity_ok) and t.suspicion == sus + _up(t, t.rules.audit_identity_suspicion) and bad.any(func(l: String) -> bool: return l.contains("열병")), "안 외우고 틀리면 의심 +15 · 세바스 둘러댐 (감찰은 계속)")
	# 저녁 질문: 새 3개 · 셋째에 일부러 나쁜 답
	var qs: Array[Dictionary] = t.audit.questions()
	_check(qs.size() == 3 and String(qs[0].q).contains("낮에 한 번도") and String(qs[1].q).contains("마늘 수프") and String(qs[2].q).contains("붉은달 성"), "저녁 질문 3개 (수색 명령서)")
	for key in ["population", "housed", "fed_rest", "suspicion", "tax"]:
		t.audit.result.ledger[key] = true
	t.audit.choose_night("dine")
	sus = t.suspicion
	# 등급 → 호칭
	t.audit.result.night = "dine"
	t.audit.result.ledger_score = 40
	t.audit.result.walk_score = 40
	var lines: Array[String] = t.audit.finish()
	t.secret.set_estate_name("안개골")
	_check(t.audit.place_name() == "안개골", "정한 이름이 있으면 그 이름")
	var c := _flat()
	c.audit.ledger_told = true
	c.audit.start()
	c.audit.result.night = "rest"
	c.audit.result.ledger_score = 0
	c.audit.result.walk_score = 0
	var c_lines: Array[String] = c.audit.finish()
	_check(String(c.audit.result.grade) == "C" and not c.audit.registered() and c.audit.place_name() == "잿불 마을" and c_lines.any(func(l: String) -> bool: return l.contains("등록 보류")), "C: 등록 보류 · 「잿불 마을」 그대로")


func _test_inspection_choices() -> void:
	var t := _flat()
	t.first_days = true
	t.day = 5
	var people: int = t.book.people.size()
	var sus: int = t.suspicion
	_check(t.audit.refugee_due(5) and not t.audit.refugee_due(4), "피난민 행렬은 5일")
	var took: Array[String] = t.audit.take_refugees("all")
	var wanted: Array = t.book.people.filter(func(p: Dictionary) -> bool: return bool(p.get("wanted", false)))
	_check(t.book.people.size() == people + 4 and wanted.size() == 4 and t.suspicion == sus + _up(t, t.rules.refugee_suspicion_all) and took[0].contains("수색 명단") and not t.audit.refugee_due(5), "모두 받음: 영지민 +4 (수색 명단) · 의심 +8 · 한 번만")
	_check(wanted.filter(func(p: Dictionary) -> bool: return String(p.race) == "werewolf").size() == 2 and t.book.people[0].memories.any(func(m: Dictionary) -> bool: return String(m.text) == "같은 처지"), "수인 가족 2 · 마을 기분 「같은 처지」")
	var t2 := _flat()
	t2.audit.take_refugees("no_priest")
	_check(t2.book.people.filter(func(p: Dictionary) -> bool: return bool(p.get("wanted", false))).size() == 3, "사제만 빼고: 3명")
	var t3 := _flat()
	var size3: int = t3.book.people.size()
	t3.audit.take_refugees("away")
	_check(t3.book.people.size() == size3 and t3.day_report.any(func(l: String) -> bool: return l.contains("끌고 갔다")), "돌려보냄: 일지")
	# 7일 마을: 수색 명단 감점 · 숨기기
	t.day = t.rules.audit_day
	for p in wanted:
		p.home = 0
		p.job = "build"
		p.shift = "day"
	var seen: Array = t.audit.wanted_seen()
	var tally: Dictionary = t.audit.village_tally()
	_check(seen.size() == 4 and int(tally.minus.get("수색 명단", 0)) == 3, "눈에 띄는 수색 명단: 한 명당 −4 (최대 3번)")
	wanted[0].shift = "night"
	wanted[1].job = "gather"
	_check(t.audit.wanted_seen().size() == 2, "밤 근무 · 채집 칸이면 안 보임")
	var hid: String = t.audit.hide_wanted()
	_check(hid.contains("2명") and t.audit.wanted_seen().is_empty() and not t.audit.village_tally().minus.has("수색 명단"), "지하 창고에 숨기면 감점 없음")
	# 진단서
	var n := _flat()
	n.gold = 100
	_check(n.audit.note_block().contains("치료소"), "진단서: 사람이 앉은 치료소 · 병원이 있어야")
	# 남작의 덫
	var d := _flat()
	d.audit.trap = "missed"
	sus = d.suspicion
	d.day = d.rules.audit_day
	var res: Dictionary = d.audit.start()
	_check(int(res.walk.minus.get("수상한 상자", 0)) == 2 and bool(res.trap) and d.suspicion == sus + _up(d, d.rules.audit_trap_suspicion), "못 치운 상자: 길 −8 (4 × 2) · 의심 +10")
	var e := _flat()
	e.audit.sun_note = true
	e.audit.start()
	_check(e.audit.questions()[0].ok, "진단서가 있으면 첫 질문은 저절로 좋은 답")
	var copy := AuditLogic.new(t)
	t.audit.sun_note = true
	t.audit.trap = "cleared"
	copy.load_dict(JSON.parse_string(JSON.stringify(t.audit.to_dict())))
	_check(copy.refugee_choice == "all" and copy.sun_note and copy.trap == "cleared", "저장")
