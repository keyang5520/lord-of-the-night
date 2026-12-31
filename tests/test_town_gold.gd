extends "res://tests/support/town_test.gd"
## 품삯 · 고용 · 상점 · 시세 · 상인


func _tests() -> void:
	_switch_on(["contract"])
	_run("C-186: 금화 장부 (세율 · 급료 · 유지비 · 외상 → 태업 · 피의 압박 · 저장)", _test_wages)
	_run("C-186: 고용 (숙련 지원자 · 구인 공고 · 떠나보내기) · 빵 팔기", _test_hiring)
	_run("C-187: 상인 시세 (3일 · 찾는 것 · 장날 · 많이 팖) · 납품 계약 · 단골 · 저장", _test_shop_prices)
	_run("상점 (C-086): 상인 방문 · 사기 · 팔기 · 장날", _test_market)
	_run("어둠의 상인 (C-099 9장): 8일부터 · 칸 새로 · 노예 · 사람 · 의심 +3", _test_dark_merchant)
	_run("C-020 ⑥: 갈림길 면접 (지원자 수 · 일 · 집 · ♥ · 수상한 지원자 · 동료 · 저장)", _test_gate)
	_run("C-241: 면접으로 받은 사람은 노는 영지민 (일 자동 배정 없음)", _test_gate_no_job)
	_run("지하 감옥: 포로·심문·몸값·처형·탈옥", _test_prison)


func _test_wages() -> void:
	# ① 세율
	var t := _wage_town(100, 0)
	var office := _hut(t, "tax_office", Vector2i(0, 0), [t.book.people[7]])
	var normal: float = float(t.daily_yield(office).get("gold", 0.0))
	t.wages.rate = "heavy"
	var heavy: float = float(t.daily_yield(office).get("gold", 0.0))
	t.wages.rate = "light"
	var light: float = float(t.daily_yield(office).get("gold", 0.0))
	_check(normal > 0.0 and is_equal_approx(heavy, normal * 1.5) and is_equal_approx(light, normal * 0.5), "세율: 가볍게 %.1f · 보통 %.1f · 무겁게 %.1f (×0.5 · ×1.5)" % [light, normal, heavy])
	t.wages.rate = "heavy"
	var who: Dictionary = t.book.people[0]
	_check(t.book.mood_reasons(who).any(func(m: Dictionary) -> bool: return m.text == "쓸 것까지 내다 팖" and m.value == -2), "무겁게: 기분 −2")
	t.rule_scale = 0
	t.wages.daily_scale()
	_check(t.rule_scale == -1, "무겁게: 매일 저울 −1")
	t.wages.rate = "light"
	for i in 3:
		t.wages.daily_scale()
	_check(t.rule_scale == 0 and t.wages.light_days == 0, "가볍게 3일째: 저울 +1")
	# ② 급료 · 유지비 계산과 내기
	t = _wage_town(100)
	t.book.people[1].skills = {"farm": 4}
	t.companions = {"sup_a": {"name": "감독", "star": 2, "traits": [], "kin": false, "loyalty": 50, "fatigue": 0, "injured": false, "level": 1, "exp": 0}}
	var smelter := _hut(t, "smelter", Vector2i(0, 0))
	_hut(t, "farm", Vector2i(6, 0))
	var d: Dictionary = t.wages.dues()
	_check(d.wages == 10 and d.sups == 4 and d.upkeep == 4 and d.total == 18, "품삯 ★3 4 + ★4 6 · 관리인 ★2 = 4 · 제련소 4 → 18 (%d)" % d.total)
	t.wages.tag("sale", "판자 10")
	t.gold += 20
	t.wages.start_day()
	_check(t.wages.pending and t.wages.yesterday.sale == 20 and t.wages.today.sale == 0, "06:00: 어제 판 돈 20이 「어제」 칸으로 · 결산 창이 뜰 차례")
	t.wages.pay_rule = "bonus"
	t.rule_scale = 0
	t.wages.settle("pay")
	_check(t.gold == 120 - 18 - 7 and not t.wages.pending, "웃돈: 품삯 14의 절반 7을 더 냄 → 금화 95 (%d)" % t.gold)
	_check(t.wages.today.spent == 0, "급료는 「그 밖에 쓴 돈」에 안 들어감")
	_check(int(t.companions.sup_a.loyalty) == 55, "관리인은 기분 대신 충성 +5")
	_check(t.wages.history.size() == 1 and int(t.wages.history[0].day) == 1 and int(t.wages.history[0].net) == 20 - 18 - 7, "1일 수지 = 판 돈 20 − 품삯 · 유지비 25 (C-205) %s" % str(t.wages.history))
	_check(t.rule_scale == 0 and t.wages.bonus_days == 1, "웃돈 첫날은 저울 그대로")
	for i in 2:
		t.day += 1
		t.gold = 200
		t.wages.start_day()
		t.wages.settle("pay")
	_check(t.rule_scale == 1 and t.wages.bonus_days == 0, "웃돈이 이어진 3일째: 저울 +1")
	t.gold = 20
	t.wages.start_day()
	t.wages.settle("pay")
	_check(t.gold == 2 and not t.wages.pending and t.wages.bonus_days == 0, "웃돈까지는 모자란 날: 정액만 (%d)" % t.gold)
	t.wages.pay_rule = "cut"
	d = t.wages.dues()
	_check(d.wages == 3 + 4 and d.sups == 3 and d.total == 14 and t.wages.pay_total("normal") == 14 and t.wages.pay_total("cut") == 10 and t.wages.pay_total("bonus") == 21, "줄인다 70%%: ★3 3 + ★4 4 · 관리인 3 + 유지비 4 = 14 (%d)" % d.total)
	t.gold = 50
	t.companions.sup_a.loyalty = 50
	t.wages.start_day()
	t.wages.settle("pay")
	_check(t.gold == 36 and t.wages.total_debt() == 0 and int(t.companions.sup_a.loyalty) == 45, "줄인 만큼은 빚이 아님 · 관리인 충성 −5")
	_check(t.book.mood_reasons(t.book.people[0]).any(func(m: Dictionary) -> bool: return m.text.begins_with("품삯이 깎임") and m.value == -5) and not t.book.mood_reasons(t.book.people[0]).any(func(m: Dictionary) -> bool: return m.text.begins_with("웃돈")), "품삯 받는 사람 기분 −5 (웃돈 기분은 바뀜)")
	for i in 9:
		t.day += 1
		t.gold = 100
		t.wages.start_day()
		t.wages.settle("pay")
	_check(t.wages.history.size() == 6 and int(t.wages.history[-1].day) == t.day - 1, "지난 6일만 남김")
	var f: Dictionary = t.wages.forecast()
	var due: int = int(t.wages.dues(t.day + 1).total)
	_check(due >= 14 and f.tomorrow == t.gold - due and f.net == -due and f.tax_left == 0, "내일 아침 예상 = 금고 − 낼 것 %d" % due)
	var saved := WageLedger.new(t)
	saved.load_dict(JSON.parse_string(JSON.stringify(t.wages.to_dict())))
	_check(saved.pay_rule == "cut" and saved.history == t.wages.history, "저장: 지침 · 7일 수지")
	t = _wage_town(100, 0)
	_hut(t, "tax_office", Vector2i(0, 0), [t.book.people[7]])
	var day_tax: float = t.wages.tax_per_day()
	var ahead: int = t.wages.forecast().tax_left
	_check(ahead == roundi(day_tax) and is_equal_approx(t.wages.tax_per_day("heavy"), day_tax * 1.5) and t.wages.rate == "normal", "아침: 하루 세금이 다 남음 (%d) · 세율 미리 셈" % ahead)
	t.minute = t.work_end()
	_check(int(t.wages.forecast().tax_left) == 0, "근무가 끝나면 더 들어올 세금 0")
	# 낼 것도 변화도 없는 날 · 1일
	t = _wage_town(100, 0)
	t.wages.start_day()
	_check(not t.wages.pending, "낼 것 · 어제 변화가 없으면 창 없음")
	var wants: Dictionary = {  # 결산 창 챙길 일 (C-203): 게임이 실제로 내는 문장 → [태그, 제목, 바로가기]. 급한 것부터
		"세바스: 오늘 밤입니다. 교단이 국경을 넘었습니다. (교단의 진격 — 18:00에 [성을 지킨다])": ["오늘 밤", "교단이 쳐들어옵니다", "defense"],
		"세바스: 남작군이 대문 앞에 깃발을 꽂았습니다. 오늘 밤 성으로 옵니다. 방어 시설을 손봐 두십시오.": ["오늘 밤", "남작군이 성으로 옵니다", "defense"],
		"세바스: 남작군 깃발이 옛 역참에 닿았습니다. 오늘 밤 거점이 포위됩니다. 거기서 출전하면 막을 수 있습니다.": ["오늘 밤", "옛 역참 거점이 포위됩니다", "deploy"],
		"세바스: 수도원의 분노가 끓어 넘쳤습니다. 2일 뒤 밤 성전 기사단이 성으로 옵니다. 방어 시설을 손봐 두십시오.": ["2일 뒤 밤", "성전 기사단이 성으로 옵니다", "defense"],
		"세바스: 늑대 무리이 성으로 옵니다. 2일 뒤 밤입니다. 그 밤을 못 넘기면… 끝입니다, 아가씨.": ["2일 뒤 밤", "늑대 무리이 성으로 옵니다", "defense"],
		"세바스: 교단이 움직입니다 (의심 92). 내일 100이 되면 그날 밤 진격입니다. 헌금 · 핑계로 지금 낮추십시오.": ["의심 92", "교단이 움직이려 합니다", "lower"],
		"남작군 깃발이 다가왔습니다: 8칸 → 7칸 (어젯밤 영지를 넓히지 않음)": ["남작군", "깃발이 성 앞 7칸까지 왔습니다", "defense"],
		"⚠ 토빈가 짐을 싸고 있습니다. 이대로면 내일 떠납니다. (기분 10가 2일째)": ["내일", "토빈이 떠나려 합니다", "person"],
		"순이 가족이 밤사이 짐을 싸서 떠났습니다. (의심 70↑ · 기분 30↓)": ["떠남", "순이가 영지를 떠났습니다", ""],
		"정비가 필요한 건물 2 (고칠 때까지 일 멈춤)": ["건물", "건물 2채가 부서졌습니다", "repair"],
		"구출: 동료로 쓸 만했지만 길드가 없어 데려올 수 없었습니다.": ["동료", "구출: 동료로 쓸 만했지만 길드가 없어 데려올 수 없었습니다.", ""],
		"한스: 벌목 ★3 — 숙련공이 됐습니다! 「나무꾼」. 특성 하나를 골라 주세요 (영지민 창).": ["숙련", "한스의 특성을 골라 주세요", "person"],
	}
	var news: Array[String] = ["여행자가 노래를 흥얼거렸습니다."]
	news.append_array(wants.keys())
	news.reverse()
	var picked: Array[Dictionary] = DawnAlerts.pick(news)
	_check(picked.map(func(a: Dictionary) -> String: return a.line) == wants.keys(), "챙길 일: 급한 것부터 · 보통 소식은 빠짐 (빠진 것 %s)" % [wants.keys().filter(func(w: String) -> bool: return not picked.any(func(a: Dictionary) -> bool: return a.line == w))])
	for a in picked:
		_check([a.tag, a.title, a.go] == wants.get(a.line), "챙길 일 카드: [%s] %s → %s" % [a.tag, a.title, a.go])
	for pair: Array in [  # 받침이 있든 없든 · 옛 저장의 「이(가)」도 같은 카드
			["토빈이 밤사이 짐을 싸서 떠났습니다. (의심 70↑ · 기분 30↓)", "토빈이 영지를 떠났습니다"], ["젤마가 밤사이 짐을 싸서 떠났습니다. (의심 70↑ · 기분 30↓)", "젤마가 영지를 떠났습니다"],
			["로이가 영지를 떠났습니다. (기분 9가 3일째)", "로이가 영지를 떠났습니다"], ["토빈이(가) 밤사이 짐을 싸서 떠났습니다.", "토빈이 영지를 떠났습니다"],
			["⚠ 토빈이 짐을 싸고 있습니다. 이대로면 내일 떠납니다. (기분 10가 2일째)", "토빈이 떠나려 합니다"], ["토빈이 교회에 영주님 이야기를 일러바치고 영지를 떠났습니다. (밀고)", "토빈이 교회에 일러바치고 떠났습니다"],
			["포로 토빈이 탈옥했습니다!", "포로 토빈이 탈옥했습니다"], ["포로 젤마가 굶어 죽었습니다.", "포로 젤마가 굶어 죽었습니다"]]:
		var one: Array[String] = [String(pair[0])]
		var card: Array[Dictionary] = DawnAlerts.pick(one)
		_check(card.size() == 1 and card[0].title == pair[1], "챙길 일: %s → %s" % [pair[0], card])
	_check(BattleTypes.josa("「은빛 반지」", "을", "를") == "「은빛 반지」를" and BattleTypes.josa("「검은 돌」", "을", "를") == "「검은 돌」을" and BattleTypes.josa("나무 20", "을", "를") == "나무 20을" and BattleTypes.josa("돌 4", "을", "를") == "돌 4를", "조사: 괄호 · 숫자")
	_check(BattleTypes.fill_name("%s와 다퉜다.", "토빈") == "토빈과 다퉜다." and BattleTypes.fill_name("%s랑 같은 방", "토빈") == "토빈이랑 같은 방" and BattleTypes.fill_name("%s네 식구", "젤마") == "젤마네 식구", "조사: 글 틀에 이름 넣기")
	t = _wage_town(100)
	t.day = 1
	t.wages.start_day()
	_check(not t.wages.pending, "1일 아침엔 장부가 없음")
	# ③ 외상 → 2일째 태업
	t = _wage_town(5)
	smelter = _hut(t, "smelter", Vector2i(0, 0))
	t.suspicion = 20
	t.wages.start_day()
	t.wages.settle("debt")
	var owed: Dictionary = t.book.people[0] if int(t.book.people[0].get("debt", 0)) > 0 else t.book.people[1]
	_check(t.gold == 0 and t.wages.total_debt() == 7 and not t.wages.upkeep_short(smelter), "외상: 유지비 4 먼저 → 품삯은 1만 · 빚 7 (%d)" % t.wages.total_debt())
	_check(t.suspicion > 20 and t.book.mood_reasons(owed).any(func(m: Dictionary) -> bool: return String(m.text).begins_with("품삯이 밀림") and m.value == -10), "외상: 의심이 오르고 못 받은 사람 기분 −10")
	t.day = 3
	_check(t.wages.strike_check() == "", "빚 1일째: 태업 없음")
	t.day = 4
	for p in t.book.people.slice(2):
		t.book.seat(p, int(_hut(t, "farm", Vector2i(6, 0)).uid))
	var said: String = t.wages.strike_check()
	_check(said != "" and t.wages.strike_due() and t.wages.strikers().size() == 4, "빚 2일째 07:00: 태업 4명 (%d · %s)" % [t.wages.strikers().size(), said])
	var one: Dictionary = t.wages.strikers()[1]
	_check(not t.book.works_in(one, "day") and t.book.head_icon(one) in ["strike", "leaving"], "태업한 사람은 일을 안 함 · 머리 위 ✊")
	_check(t.wages.answer_strike("pay") == "" and t.wages.strike_due(), "금고가 모자라면 「다 준다」 안 됨")
	t.gold = 50
	t.wages.answer_strike("pay")
	_check(t.gold == 43 and t.wages.total_debt() == 0 and t.book.works_in(one, "day") and t.wages.strike_check() == "", "빚을 다 주면 바로 일터로 · 같은 날 다시 안 함")
	# 교수대 구경 · 하루 쉬게
	for choice: String in ["rest", "show"]:
		t = _wage_town(0)
		t.wages.start_day()
		t.wages.settle("debt")
		t.day = 4
		t.wages.strike_check()
		t.rule_scale = 0
		var leader: Dictionary = t.book.by_id(int(t.wages.strike.leader))
		t.wages.answer_strike(choice)
		if choice == "rest":
			_check(t.rule_scale == 2 and t.wages.striking(leader) and t.wages.total_debt() == 8, "하루 쉬게: 저울 +2 · 오늘은 안 일함 · 빚 그대로")
		else:
			_check(t.rule_scale == -5 and not t.wages.striking(leader) and t.book.attitude(leader) == "leaving", "본보기 (교수대 없음): 저울 −5 · 바로 일터 · 앞장선 사람 「떠날 마음」")
	# ④ 피의 압박 · 유지비가 모자란 건물
	t = _wage_town(1)
	smelter = _hut(t, "smelter", Vector2i(0, 0))
	t.rule_scale = 0
	t.wages.start_day()
	t.wages.settle("squeeze")
	_check(t.rule_scale == -10 and t.wages.total_debt() == 0 and t.gold == 1 and t.wages.upkeep_short(smelter) and not t.is_on(smelter), "피의 압박: 품삯 없음 · 저울 −10 · 제련소는 유지비가 밀려 멈춤")
	# 저장
	t = _wage_town(0)
	t.wages.rate = "heavy"
	t.wages.start_day()
	t.wages.settle("debt")
	t.day = 4
	t.wages.strike_check()
	t.gate.notice_day = 4
	t.gate.notice_at = 100
	var back := TerritoryLogic.from_dict(t.map, t.rules, JSON.parse_string(JSON.stringify(t.to_dict())))
	_check(back.wages.rate == "heavy" and back.wages.total_debt() == 8 and back.wages.strike_due() and back.wages.strikers().size() == t.wages.strikers().size() and back.gate.notice_at == 100 and back.wages.today == t.wages.today,
		"저장 · 불러오기: 세율 · 빚 · 태업 · 공고 · 장부")


func _test_hiring() -> void:
	# ① 숙련 지원자
	var t := _wage_town(20, 0)
	var gate: GateLogic = t.gate
	gate.applicants.assign([gate._make_skilled("smith")])
	var a: Dictionary = gate.applicants[0]
	_check(int(a.fee) == 30 and int(a.person.skills.smith) == 3 and a.person.traits.size() == 1, "숙련 지원자: 계약금 30 · ★3 솜씨 하나 · 특성 하나")
	_check(gate.accept(0, GateLogic.AUTO_HOME) == "" and gate.applicants.size() == 1, "금화가 모자라면 계약 안 됨")
	t.gold = 100
	t.wages.reset_flow()
	gate.accept(0, GateLogic.AUTO_HOME)
	var hired: Dictionary = t.book.people[-1]
	_check(t.gold == 70 and bool(hired.paid) and t.wages.wage_of(hired) == 4 and int(t.wages.today.detail.spent["계약금"]) == 30, "계약: 금화 −30 · 하루 4 · 장부에 계약금")
	gate.opening = true
	var fees: int = 0
	t.rules.skilled_applicant_chance = 1.0
	for i in 30:
		t.minute = 60 * (i % 10 + 1)
	for x in gate.applicants:
		fees += int(x.get("fee", 0))
	_check(fees == 0, "서장 동안엔 숙련 지원자 없음")
	gate.opening = false
	gate.applicants.clear()
	# ② 구인 공고
	_check(gate.notice_block() != "", "선술집이 없으면 공고 못 냄")
	_hut(t, "tavern", Vector2i(0, 0), [t.book.people[0]])
	t.minute = 60
	t.gold = 100
	gate.post_notice("smith")
	_check(t.gold == 80 and gate.notice_block() != "" and gate.notice_at > 60 and gate.notice_at <= 240, "공고 10 + 솜씨 10 · 하루 한 번 · 3시간 안 (%d분)" % gate.notice_at)
	_check(gate.notice_tick() == "", "아직 안 옴")
	t.minute = gate.notice_at
	var came: String = gate.notice_tick()
	_check(came != "" and gate.applicants.size() in [1, 2] and int(gate.applicants[0].person.skills.get("smith", 0)) >= 2, "공고를 보고 1~2명 · 한 명은 대장일 ★2 이상 (%s)" % came)
	# 무너진 벽 뒤의 연구 (주거 · 피 갈래 빼고)는 금화도 냄 (C-193) · 시간은 그대로
	for rid: String in ResearchLogic.order():
		var rd: ResearchData = ResearchLogic.data(rid)
		if rd.lab_level >= 2 and rd.need_stage == 2 and not rd.lane in ["home", "blood"]:
			_check(int(rd.cost.get("gold", 0)) >= 10 and int(rd.cost.gold) <= 100, "연구 %s (%d시간): 금화 %d" % [rd.display_name, rd.hours, int(rd.cost.get("gold", 0))])
	var lab: TerritoryLogic = _wage_town(100, 0)
	lab.research.open = true
	lab.research.level = 2
	lab.stage = 2
	lab.research.done["mine_shaft"] = true
	var steel_cost: Dictionary = ResearchLogic.data("smelting").cost
	for key: String in steel_cost:
		if key != "gold":
			lab.logistics.add(key, int(steel_cost[key]))
	lab.gold = int(steel_cost.gold) - 1
	_check(not lab.research.can_start(lab, "smelting"), "금화가 모자라면 연구 못 시작")
	lab.gold = 100
	_check(lab.research.start(lab, "smelting") and lab.gold == 100 - int(steel_cost.gold) and lab.research.left_min == 12 * 60, "연구 시작: 금화가 빠지고 시간은 12시간 (%d)" % lab.gold)
	# ②-2 선술집 레벨 (C-192): 2레벨 지원자 +1 · 숙련 45%, 3레벨 하루 두 번 (두 번째 +10 · 덤 없음)
	var bar: Dictionary = t.buildings.filter(func(x: Dictionary) -> bool: return x.id == "tavern")[0]
	bar.level = 2
	_check(gate.notice_block() != "" and gate.notice_people(0) == [2, 3] and is_equal_approx(gate.notice_skilled(), 0.45), "선술집 2레벨: 지원자 2~3명 · 숙련 45% · 여전히 하루 한 번")
	bar.level = 3
	t.gold = 100
	t.minute = 300
	_check(gate.notice_block() == "" and gate.notice_cost() == 20 and gate.notice_people(1) == [1, 2], "선술집 3레벨: 두 번째 공고 금화 20 · 지원자 1~2명")
	gate.post_notice()
	_check(t.gold == 80 and gate.notices_today() == 2 and gate.notice_block().contains("2번"), "두 번 붙이면 끝 (%s)" % gate.notice_block())
	var kept: TerritoryLogic = TerritoryLogic.from_dict(t.map, t.rules, t.to_dict())
	_check(kept.gate.notices_today() == 2, "저장 · 불러오기: 오늘 붙인 공고 수")
	gate.applicants.clear()
	t.minute = gate.notice_at
	gate.notice_tick()
	_check(gate.applicants.size() in [1, 2], "두 번째 공고: 1~2명")
	t.day += 1
	t.minute = 60
	_check(gate.notice_block() == "" and gate.notice_cost() == 10, "다음 날: 다시 금화 10")
	gate.post_notice()
	_check(gate.notice_block().contains("기다리는"), "앞 공고 사람이 오기 전엔 두 번째를 못 붙임")
	for x in t.book.seated(bar.uid):
		t.book.unseat(x)
	_check(gate.notice_block().contains("주인장"), "주인장이 없으면 공고 못 냄 (%s)" % gate.notice_block())
	# ③ 품삯 요청 없음 (C-317): ★3이 돼도 새벽에 품삯을 달라고 안 옴
	t = _wage_town(100, 0)
	t.book.people[0].skills = {"farm": 3}
	t.book.people[0].grade = "skilled"
	var q: Dictionary = t.book.people[1]
	# ④ 떠나보내기
	t.suspicion = 20
	q.debt = 3
	var before: int = t.book.people.size()
	var line: String = t.book.dismiss([q] as Array[Dictionary])
	_check(t.book.people.size() == before - 1 and t.book.by_id(int(q.id)).is_empty() and t.suspicion > 20 and line.contains("+4") and t.wages.total_debt() == 0, "떠나보내기: 그 사람만 · 빚이 있었으면 의심 +2 +2 · 빚은 사라짐 (%s)" % line)
	# ⑤ 빵 · 밀가루 팔기
	var bakery := _hut(t, "bakery", Vector2i(8, 8))
	t.kitchen.add_dish(int(bakery.uid), "bread", 12)
	t.pay({"flour": t.amount_of("flour")})
	t.logistics.add("flour", 10)
	var sells: Array = t.shop.sell_entries()
	var bread: Array = sells.filter(func(e: Dictionary) -> bool: return e.id == "bread")
	_check(bread.size() == 1 and int(bread[0].price) == 15 and sells.any(func(e: Dictionary) -> bool: return e.id == "flour" and int(e.price) == 10), "상점 팔기: 빵 10 = 15 · 밀가루 10 = 10")
	t.gold = 0
	t.wages.reset_flow()
	t.shop.sell("resource", "bread")
	_check(t.gold == 15 and t.kitchen.total_kind("bread") == 2 and t.wages.today.sale == 15, "빵 10을 팔면 빵집에서 빠지고 장부 「판 돈」 +15")


func _test_shop_prices() -> void:
	# ① 상점이 없으면 안 돌아감 · 완공 다음 06:00에 첫 기간
	var t := _wage_town(100, 0)
	var m: MarketLogic = t.shop.market
	t.rng.seed = 5
	_check(m.morning().is_empty() and not m.on(), "상점이 없으면 시세 없음")
	t.day = 5
	_hut(t, "shop", Vector2i(0, 0))
	_check(not m.on() and _sell_price(t, "wood") == 5 and m.todo_text() == "", "완공한 날엔 아직 기본 값")
	t.day = 6
	m.morning()
	_check(m.on() and m.start_day == 6 and MarketLogic.RAWS.has(String(m.wanted[0].id)) and m.contract.is_empty(), "만드는 건물이 없으면: ①은 원료에서 · 계약 없음")
	# ② 만드는 건물이 있는 가공품만 ① · 겹치지 않음 · 3일마다
	var mill := _hut(t, "sawmill", Vector2i(4, 0), [t.book.people[0], t.book.people[1]])
	_hut(t, "brick_kiln", Vector2i(8, 0))
	var good: bool = true
	var days: Array[int] = []
	var last: int = m.start_day
	for d in range(7, 67):
		t.day = d
		m.morning()
		if m.start_day != last:
			days.append(m.start_day - last)
			last = m.start_day
			var ids: Array = [m.wanted[0].id, m.wanted[1].id, m.glut.id]
			good = good and String(ids[0]) in ["plank", "brick"] and ids[0] != ids[1] and not ids.slice(0, 2).has(ids[2]) and MarketLogic.RAWS.has(String(ids[2])) and String(m.contract.item) in ["plank", "brick"] and m.contract.item != ids[0]
	_check(days.size() == 20 and days.all(func(n: int) -> bool: return n == 3), "시세는 3일마다 바뀜 (%s)" % [days])
	_check(good, "①은 만드는 건물이 있는 가공품 · 셋이 서로 다름 · 계약은 ①과 다른 가공품")
	# ③ 값: 찾는 것 · 넘쳐 나는 것 · 3번째 묶음 ×0.7 · 순서
	t.day = 5
	m.start_day = 5
	m.fair_extra = {}
	m.sold_today = {}
	m.sold_day = 5
	m.wanted.assign([{"id": "brick", "mult": 1.8}, {"id": "ore", "mult": 1.5}])
	m.glut = {"id": "wood", "mult": 0.6}
	_check(_sell_price(t, "brick") == 36 and _sell_price(t, "ore") == 15 and _sell_price(t, "wood") == 3 and _sell_price(t, "plank") == 20, "값: 벽돌 20 → 36 · 철광석 10 → 15 · 나무 5 → 3 · 판자 그대로")
	var order: Array = t.shop.sell_entries().filter(func(e: Dictionary) -> bool: return e.kind == "resource").map(func(e: Dictionary) -> String: return e.id)
	_check(order.slice(0, 2).has("brick") and order.slice(0, 2).has("ore") and order[-1] == "wood", "팔기 순서: 찾는 것 먼저 · 넘쳐 나는 것 끝")
	t.logistics.capacity("brick")
	t.brick = 50
	var gold: int = t.gold
	for i in 3:
		t.shop.sell("resource", "brick")
	_check(t.gold == gold + 36 + 36 + 26 and m.reasons("brick") == ["상인이 찾음 ×1.8", "오늘 많이 팖 ×0.7"] and _sell_price(t, "ore") == 15, "같은 날 3번째 묶음 ×0.7 (36 · 36 · 26) · 다른 물건은 그대로 (%d)" % (t.gold - gold))
	t.day = 6
	m.morning()
	_check(_sell_price(t, "brick") == 36, "다음 날 06:00: 많이 팖이 풀림")
	# ④ 장날 ③ 하루만
	t.day = 10
	m.start_day = 9
	m.morning()
	_check(m.wanted_now().size() == 3 and bool(m.wanted_now()[2].fair) and m.news().contains("장날"), "장날: 찾는 것 하나 더 (%s)" % m.news())
	t.day = 11
	m.morning()
	_check(m.wanted_now().size() == 2 and m.news() == "", "장날 다음 날: 둘로 돌아감 · 결산 창 줄 없음")
	# ⑤ 계약: 양 · 보상 · 넘기기
	t.day = 13
	t.wages.reset_flow()
	m.contract = {}
	m.wanted.assign([{"id": "brick", "mult": 1.8}, {"id": "ore", "mult": 1.5}])
	m.start_day = 13
	m._offer()
	var want: int = clampi(ceili(float(t.daily_yield(mill).plank) * 2.0 / 5.0) * 5, 10, 60)
	_check(m.contract.item == "plank" and int(m.contract.qty) == want and want > 10 and int(m.contract.reward) == ceili(want / 10.0 * 20 * 1.3 / 5.0 - 0.0001) * 5 and int(m.contract.deadline_day) == 15, "계약: 하루 생산량 × 2 = 판자 %d · 금화 %d · 15일까지" % [int(m.contract.qty), int(m.contract.reward)])
	_check(m.todo_text() == "상인의 계약 제안 (상점)" and m.contract_text().begins_with("사흘 안에 판자"), "할 일: 제안 줄")
	t.plank = want - 1
	m.accept()
	_check(m.todo_text() == "상인 계약: 판자 %d / %d · 2일 남음" % [want - 1, want] and m.deliver().is_empty(), "받으면 진행 줄 · 모자라면 못 넘김 (%s)" % m.todo_text())
	t.plank = want + 3
	t.minute = 960
	_check(m.deliver().is_empty(), "문 닫힌 시간엔 못 넘김")
	t.minute = 0
	gold = t.gold
	var pay: int = int(m.contract.reward)
	m.deliver()
	_check(t.plank == 3 and t.gold == gold + pay and int(t.wages.today.contract) == pay and int(t.wages.today.sale) == 0 and m.streak == 1 and m.contract.is_empty(), "넘기기: 판자 −%d · 금화 +%d · 장부 「상인 계약」 줄" % [want, pay])
	# ⑥ 빵 계약은 빵집 음식으로
	var bakery := _hut(t, "bakery", Vector2i(12, 0), [t.book.people[2]])
	_check(m.daily_output("bread") > 0.0, "빵 하루 생산량 (%.1f)" % m.daily_output("bread"))
	t.kitchen.add_dish(int(bakery.uid), "bread", 30)
	m.contract = {"item": "bread", "qty": 30, "reward": 90, "deadline_day": 15, "state": "accepted"}
	m.deliver()
	_check(t.kitchen.total_kind("bread") == 0 and m.streak == 2, "빵 30 넘기기 (빵집에서 나감)")
	# ⑦ 세 번 이어서 → 단골: 무기 칸 2 · 보상 ×1.2
	m.contract = {"item": "plank", "qty": 0, "reward": 5, "deadline_day": 15, "state": "accepted"}
	var said: Array[String] = m.deliver()
	t.day = 14
	var guns: int = t.shop.buy_entries().filter(func(e: Dictionary) -> bool: return e.kind == "gear" and not e.festival).size()
	_check(m.regular and said.size() == 2 and guns == 2, "3번 지키면 단골 · 무기 칸 2 (%d)" % guns)
	m._offer()
	_check(int(m.contract.reward) == ceili(want / 10.0 * 20 * 1.3 * 1.2 / 5.0 - 0.0001) * 5 or m.contract.item != "plank", "단골 보상 ×1.2 (%s)" % m.contract)
	# ⑧ 저장 · 불러오기
	m.accept()
	var back := TerritoryLogic.from_dict(t.map, t.rules, JSON.parse_string(JSON.stringify(t.to_dict())))
	_check(back.shop.market.to_dict() == m.to_dict(), "저장 · 불러오기: 시세 · 계약 · 단골")
	var old := TerritoryLogic.from_dict(t.map, t.rules, JSON.parse_string(JSON.stringify(t.to_dict()).replace("\"market\":", "\"none\":")))
	_check(not old.shop.market.on(), "옛 저장: 다음 06:00에 시작")
	# ⑨ 기한 22:00를 넘기면 이어 지킨 수 0 · 단골 풀림 (벌은 그것뿐). 제안만 받은 것은 그냥 사라짐
	t.day = int(m.contract.deadline_day)
	t.minute = 959
	var lines: Array[String] = []
	m.lapse(lines)
	_check(lines.is_empty() and m.accepted(), "마지막 날 22:00 전엔 아직 살아 있음")
	t.minute = 960
	gold = t.gold
	var suspicion: int = t.suspicion
	m.lapse(lines)
	_check(lines.size() == 1 and m.streak == 0 and not m.regular and m.contract.is_empty() and t.gold == gold and t.suspicion == suspicion, "기한을 넘기면 0 / 3 · 단골 풀림 · 벌금 없음")
	m.streak = 2
	m._offer()
	m.lapse(lines)
	_check(m.contract.is_empty() and m.streak == 2, "안 받은 제안은 그냥 사라짐")
	t.minute = 0
	m._offer()
	m.accept()
	m.abandon()
	_check(m.streak == 0 and m.contract.is_empty(), "포기하면 이어 지킨 수 0")
	# ⑩ 하루 흐름: 22:00에 기한이 지남 · 다음 06:00에 새 기간
	t = _wage_town(100, 0)
	m = t.shop.market
	_hut(t, "shop", Vector2i(0, 0))
	t.day = 9
	m.start_day = 7
	m.wanted.assign([{"id": "brick", "mult": 1.8}, {"id": "ore", "mult": 1.5}])
	m.glut = {"id": "wood", "mult": 0.6}
	m.streak = 2
	m.contract = {"item": "plank", "qty": 60, "reward": 5, "deadline_day": 9, "state": "accepted"}
	t.day_started = true
	t.minute = 940
	t.hour = 15
	t.work_until(959)
	_check(m.accepted(), "21:59: 계약이 살아 있음")
	t.work_until(965)
	_check(m.contract.is_empty() and m.streak == 0, "22:00: 어김")


func _test_market() -> void:
	var t := _flat()
	t.rng.seed = 8
	# ① 상점은 연구 「장사」로 열림 (C-189): 설계도 · 날짜 · 건물 수는 안 봄 → 끝나면 바로 지을 수 있고 상인이 찾아옴
	t.unlocks.opened.erase("shop")
	t.research.open_cellar(t)
	_check(t.build_lock("shop") == "지하 연구실: 「장사」 연구 뒤에 열립니다" and not t.shop.visit_due(), "연구 전: 상점 잠김 · 상인 안 옴 (%s)" % t.build_lock("shop"))
	t.day = 12
	_check(not t.unlocks.check(t).has("shop") and t.build_lock("shop") != "" and not t.unlocks.fresh.has("shop"), "연구 없이는 9일이 지나도 잠긴 채 · 새 건물 알림 없음")
	t.day = 8
	_check(ResearchLogic.data("trade").parents == PackedStringArray(["woodwork"]) and not t.research.available("trade") and not t.unlocks.is_next(TerritoryLogic.building_data("shop"), t), "「목공」 전엔 연구도 회색 칸도 없음")
	t.research.done["woodwork"] = true
	_check(t.research.available("trade") and t.unlocks.is_next(TerritoryLogic.building_data("shop"), t), "「목공」 뒤 「장사」 연구 가능 · 상점 회색 칸")
	t.research.done["trade"] = true
	t.unlocks.check(t)
	_check(t.build_lock("shop") == "" and t.unlocks.fresh.has("shop") and t.shop.visit_due(), "「장사」 끝 → 상점 열림 · 상인이 옴")
	t.day = 9
	# ② [나중에] → 3일 뒤 다시 (상점은 계속 지을 수 있음)
	t.shop.postpone_visit()
	t.day = 11
	_check(not t.shop.visit_due() and t.build_lock("shop") == "", "[나중에]: 이틀 뒤엔 안 옴 · 상점은 그대로 열림")
	t.day = 12
	_check(t.shop.visit_due(), "[나중에] 3일 뒤 다시 옴")
	t.buildings.append({"uid": 9999, "id": "shop", "pos": Vector2i(-90, -90), "days_left": 1, "level": 1, "assigned": ""})
	_check(not t.shop.visit_due(), "상점을 이미 놓았으면 안 옴")
	t.buildings.pop_back()
	t.shop.accept_visit()
	_check(not t.blueprints.has("shop") and not t.shop.visit_due(), "[좋다] → 다시 안 옴 · 설계도 없음")
	_check(t.build_cost("shop") == {"gold": 13, "wood": 14, "stone": 15, "plank": 3}, "첫 상점은 절반 (금화 13 · 나무 14 · 판자 3 · 돌 15): %s" % t.build_cost("shop"))
	# ③ 상점이 없으면 장날 칸 · 장날 없음
	t.day = 10
	_check(not t.castle.is_market_day() and t.shop.buy_entries().is_empty(), "상점이 없으면 장날도 물건도 없음")
	_check(not WorkReport.upcoming_events(t).any(func(e: Dictionary) -> bool: return String(e.get("text", "")) == "장날"), "상점이 없으면 카운트다운에 장날 없음")
	var shop := _hut(t, "shop", _spot_near(t, "shop", Vector2i.ZERO))
	_check(t.castle.is_market_day(), "상점이 있으면 10일은 장날")
	var list: Array[Dictionary] = t.shop.buy_entries()
	_check(list[0].festival and list.filter(func(e: Dictionary) -> bool: return e.festival and e.kind == "gear").size() == 2 + int(t.secret.band_effect("market_items", 0))
		and list.any(func(e: Dictionary) -> bool: return e.festival and e.kind == "bundle" and e.id == "ore" and e.amount == 10),
		"장날 칸이 맨 앞: 장비 2 (의심 0~19 +1, C-161) · 밤 재료 · 철광석 10")
	# ⑦ 노예 · 강철 묶음은 안 나옴
	_check(not list.any(func(e: Dictionary) -> bool: return e.kind == "slave" or e.id == "steel"), "노예 · 강철 묶음 없음 (1막)")
	# ④ 기본 칸: 사면 줄고, 다음 날 다시 채워짐
	t.gold = 500
	var potion: Dictionary = list.filter(func(e: Dictionary) -> bool: return e.id == "potion_small")[0]
	t.shop.buy(potion)
	_check(t.gold == 485 and int(t.items.get("potion_small", 0)) == 1, "회복약 사기: 금화 −15")
	_check(t.shop.buy_entries().filter(func(e: Dictionary) -> bool: return e.id == "potion_small")[0].left == 2, "남은 수 2 / 3")
	t.minute = 960
	_check(t.shop.buy_block(potion) == "문이 닫혔습니다", "22:00 뒤엔 문이 닫힘")
	t.minute = 0
	t.day = 12
	var next_day: Array[Dictionary] = t.shop.buy_entries()
	_check(next_day.filter(func(e: Dictionary) -> bool: return e.id == "potion_small")[0].left == 3 and not next_day.any(func(e: Dictionary) -> bool: return e.festival),
		"다음 날: 기본 칸 다시 3개 · 장날 칸 사라짐")
	_check(next_day.any(func(e: Dictionary) -> bool: return e.kind == "gear"), "기본 칸에 그 단계 무기 1개")
	var herbs: Dictionary = next_day.filter(func(e: Dictionary) -> bool: return e.id == "herb")[0]
	var had: int = int(t.items.get("herb", 0))
	var paid: int = t.gold
	_check(t.shop.entry_name(herbs) == "약초 6" and herbs.left == 1 and ResourceLoader.exists("res://assets/pixel/icons/herb.png"), "약초 묶음 하루 1 (%s)" % t.shop.entry_name(herbs))
	t.shop.buy(herbs)
	_check(int(t.items.get("herb", 0)) == had + 6 and t.gold == paid - t.shop.price_of(herbs) and t.shop.buy_block(t.shop.buy_entries().filter(func(e: Dictionary) -> bool: return e.id == "herb")[0]) == "다 팔림", "약초 6이 늘고 다 팔림")
	t.day = 13
	_check(t.shop.buy_entries().filter(func(e: Dictionary) -> bool: return e.id == "herb")[0].left == 1, "다음 날 다시 채움")
	t.day = 12
	next_day = t.shop.buy_entries()
	var wood: int = t.wood
	t.shop.buy(next_day.filter(func(e: Dictionary) -> bool: return e.id == "wood")[0])
	_check(t.wood == wood + 20, "나무 20 묶음 사기 → 바로 자원")
	# ⑤ 자원 10개 팔기
	t.wood = 15
	var gold: int = t.gold
	t.shop.sell("resource", "wood")
	_check(t.wood == 5 and t.gold == gold + 5, "나무 10 팔기: 나무 −10 · 금화 +5")
	_check(t.shop.sell("resource", "wood") == "10개부터 팔 수 있습니다." and t.wood == 5, "10개가 안 되면 못 팖")
	t.items["gold_ring"] = 1
	gold = t.gold
	t.shop.sell("valuable", "gold_ring")
	_check(t.gold == gold + 48 and not t.items.has("gold_ring"), "귀중품 팔기: 정가 40 × 1.2 = 48")
	# ⑥ 핀치 감독: 사기 값 −20%, 파는 값은 그대로
	t.companions = {"tax_officer": {"fatigue": 0, "level": 1}}
	var office := _hut(t, "tax_office", _spot_near(t, "tax_office", Vector2i.ZERO))
	Foremen.assign(t, "tax_officer", office.uid)
	_check(t.shop.price_of(potion) == 12, "핀치가 징세소를 감독하면 사기 값 −20% (15 → 12)")
	var stone_sell: Dictionary = t.shop.sell_entries().filter(func(e: Dictionary) -> bool: return e.id == "stone")[0]
	_check(int(stone_sell.price) == 5, "파는 값은 그대로")
	Foremen.unassign(t, "tax_officer")
	# 저장 · 불러오기
	var saved: Dictionary = t.shop.to_dict()
	var copy := ShopLogic.new(t)
	copy.load_dict(saved)
	_check(copy.state == "unlocked" and copy.discount_used == t.shop.discount_used and copy.stock.size() == t.shop.stock.size(), "상점 저장 · 불러오기")
	_check(shop.id == "shop", "상점 건물")


func _test_dark_merchant() -> void:
	var run := _field_run()
	var t: TerritoryLogic = run.territory
	var dm: DarkMerchantLogic = t.dark_merchant
	_check(not dm.cart_due(t.rules.dark_from_day - 1, true, 0.0) and dm.cart_due(t.rules.dark_from_day, true, 0.0) and not dm.cart_due(t.rules.dark_from_day, false, 0.0) and not dm.cart_due(t.rules.dark_from_day, true, 0.5), "9일 전엔 안 옴 · 초소 출전 밤엔 안 옴 · 30%")
	dm.last_visit_day = 8
	_check(not dm.cart_due(10, true, 0.0) and dm.cart_due(11, true, 0.0), "들른 뒤 2밤은 안 옴")
	t.rng.seed = 7
	dm.fill(9, t.rng)
	var kinds: Array = dm.buy_entries().map(func(e: Dictionary) -> String: return String(e.kind))
	_check(kinds.count("slave") >= 1 and kinds.count("person") == 1 and kinds.count("gear") == 2 and kinds.count("item") + kinds.count("bundle") == 2, "칸: 노예 1~2 · 사람 1 · 장비 2 · 밤 재료 (마법 재료 묶음일 수도, C-112) · 수상한 소모품 (%s)" % [kinds])
	var first: Array = dm.buy_entries().map(func(e: Dictionary) -> String: return dm.entry_name(e))
	dm.fill(12, t.rng)
	_check(dm.buy_entries().map(func(e: Dictionary) -> String: return dm.entry_name(e)) != first, "올 때마다 칸을 새로 채움")
	var stars: Dictionary = {2: 0, 3: 0}
	for i in 200:
		dm.fill(9, t.rng)
		for e: Dictionary in dm.buy_entries():
			if e.kind == "person":
				stars[int(e.star)] += 1
	_check(stars[2] > 70 and stars[3] > 70, "첫날부터 관리인 ★2 · ★3 반반 %s" % [stars])
	for i in 50:  # 아래 값 검사는 ★2로
		if dm.buy_entries().any(func(e: Dictionary) -> bool: return e.kind == "person" and int(e.star) == 2):
			break
		dm.fill(9, t.rng)
	t.gold = 500
	t.blood = 50
	var people: int = t.book.people.size()
	var sus: int = t.suspicion
	var slave: Dictionary = dm.buy_entries().filter(func(e: Dictionary) -> bool: return e.kind == "slave")[0]
	dm.buy(slave)
	var bought: Dictionary = t.book.people[-1]
	_check(t.book.people.size() == people + 1 and bought.origin == "slave" and not bought.has("fear") and (bought.skills as Dictionary).values() == [2] and t.suspicion == sus + 3,
		"노예: 영지민 (솜씨 ★★ 하나) · 의심 +3")
	var person: Dictionary = dm.buy_entries().filter(func(e: Dictionary) -> bool: return e.kind == "person")[0]
	t.hunter_room_free = 0
	if String(person.id) == "hunter":  # 옛 전투 스위치일 때만
		_check(dm.buy_block(person).contains("길드"), "모험가 칸은 길드가 있어야")
		t.hunter_room_free = 1
	dm.buy(person)
	_check(t.arrivals.size() == 1 and int(t.arrivals[0].star) == 2 and t.blood == 40 and t.gold == 500 - int(slave.price) - 80, "사람 ★2: 금화 80 · 피 10 → 새벽에 성으로")
	_check(dm.buy_block(person) == "다 팔림", "한 칸 = 한 명")
	var copy := TerritoryLogic.from_dict(t.map, t.rules, JSON.parse_string(JSON.stringify(t.to_dict())))
	_check(copy.dark_merchant.buy_entries().size() == dm.buy_entries().size() and copy.dark_merchant.last_visit_day == 8, "어둠의 상인 저장 (칸 · 들른 날)")
	# 밤 지도: 성 칸에 마차 → 들르면 +30분 · 화면 신호
	var night := NightMapLogic.new(load(run.night_map_path()), load("res://data/field/rules.tres"), 9)
	night.cart = true
	night.pins_maker.place_pins()
	var opened: Array[bool] = []
	night.cart_opened.connect(func() -> void: opened.append(true))
	var before: int = night.minutes
	_check(night.pin_here().kind == "black_cart" and night.site_work.pin_options()[0].id == "cart", "성 칸에 검은 마차 핀 (출발 직후 들를 수 있음)")
	night.site_work.act("cart")
	night.site_work.act("cart")
	_check(opened.size() == 2 and night.minutes == before + 30 and night.cart_visited, "들르면 +30분은 한 번만 · 상점 화면 신호")


## C-020 ⑥: 갈림길 면접 (residents.md 9장)
func _test_gate() -> void:
	var t := _flat()
	t.first_days = true
	t.day = 1
	var list: Array[Dictionary] = t.gate.open_today()
	for gender: String in ["m", "f", "m", "f"]:
		list.append(t.gate._make_normal(gender))
	_check(t.gate.pending() and t.residents == 2, "받기 전엔 영지민 그대로 (지원자는 명단 밖)")
	_check(t.gate.open_today() == list, "같은 날 다시 열면 남은 지원자 그대로")
	var lumber := _put_building(t, "lumber_yard", Vector2i(0, 0))
	var a: Dictionary = list[0]
	a.person.skills = {"wood": 2}
	_check(t.gate.home_choices(a).is_empty() and t.gate.default_home(a) == 0, "빈 집이 없으면 노숙")
	var hut := _put_building(t, "hovel", Vector2i(0, 8))
	_put_building(t, "hovel", Vector2i(4, 8))
	_check(t.book.residents_of(hut.uid).size() == 1 and t.book.homeless().is_empty(), "움막 (1명) 두 채에 한스 · 그레타가 먼저 들어감")
	var cottage := _put_building(t, "house", Vector2i(8, 0))
	var p: Dictionary = a.person
	var lumber_free: int = t.book.free_seats(lumber)
	_check(t.gate.accept(0, cottage.uid).contains("받았습니다") and t.residents == 3 and p.home == cottage.uid
		and int(p.work_pref) == 0 and t.book.free_seats(lumber) == lumber_free and p.job == "idle",
		"받기: 영지민 +1 · 고른 집 · 벌목 ★2여도 일 없음 = 노는 영지민, 벌목장 빈 칸 그대로 (C-241)")
	_check(t.book.seat(p, lumber.uid) and p.job == "gather" and int(p.work_pref) == lumber.uid, "받은 사람을 벌목장 칸에 앉히면 바로 일함")
	t.book.seat(p, 0)
	var b: Dictionary = list[0]
	if b.person.gender == p.gender:
		b.person.gender = "f" if p.gender == "m" else "m"
	var choices: Array[Dictionary] = t.gate.home_choices(b)
	_check(not choices.is_empty() and choices[0].uid == cottage.uid and choices[0].heart and t.gate.default_home(b) == cottage.uid,
		"반대 성별이 혼자 사는 오두막이 맨 앞 · 기본")
	_check(not String(choices[0].text).contains("♥") and String(choices[0].text).contains(" · " + String(p.name)), "면접 집 글에는 ♥ 없이 이름만 (C-256: %s)" % choices[0].text)
	var left: int = list.size()
	_check(t.gate.reject(0).contains("돌려보냈습니다") and list.size() == left - 1 and t.residents == 3, "돌려보내기: 사라짐")
	t.gate.accept(0, 0)
	_check(t.book.people[-1].home == 0 and int(t.book.people[-1].home_pref) == -1, "빈자리가 있어도 「집 없이」 → 노숙 (그대로)")
	t.gate.reject_rest()
	_check(not t.gate.pending() and t.gate.accepted_today == 2, "다 끝남: 오늘 2명")
	# 2일: 볼크 — 새 게임이 아닌 영지(first_days 끔)에선 바로 동료 카드. 새 게임은 보통 지원자 모양 (C-026 · C-064, _test_run_link)
	t.first_days = false
	t.gate.offers = {"blacksmith": 2, "cook": 3}
	t.rules.suspicious_chance = 0.0
	t.day = 2
	list = t.gate.open_today()
	var volk: int = list.find_custom(func(x: Dictionary) -> bool: return x.kind == "companion")
	_check(list.size() == 1 and volk >= 0 and list[volk].unit == "blacksmith" and not list.any(func(x: Dictionary) -> bool: return x.kind == "hunter"), "2일 아침: 볼크 (첫 동료 두 장은 없음 — 첫 동료는 서장 하겐, C-139)")
	_check(t.gate.companion_due("cook") == false, "마르타는 3일 · 식당이 있어야 옴")
	# 저장: 남은 지원자 (영지민 사전은 int로)
	var copy := TerritoryLogic.from_dict(t.map, t.rules, JSON.parse_string(JSON.stringify(t.to_dict())))
	_check(copy.gate.applicants.size() == 1 and copy.gate.gate_day == 2 and copy.gate.offered == ["blacksmith"]
		and copy.gate.applicants.all(func(x: Dictionary) -> bool: return x.person.is_empty() or typeof(x.person.id) == TYPE_INT), "저장 → 불러오기: 남은 지원자 그대로")
	_check(t.gate.accept(volk, 0).contains("동료로 합류") and t.gate.take_joined() == ["blacksmith"] and t.gate.take_joined().is_empty(), "볼크를 받음 → 런에 넘길 동료")
	t.first_days = true
	# 볼크를 돌려보내면 4일 면접에 다시 옴
	var g := _flat()
	g.gate.offers = {"blacksmith": 2}
	g.day = 2
	var gl: Array[Dictionary] = g.gate.open_today()
	var vi: int = gl.find_custom(func(x: Dictionary) -> bool: return x.kind == "companion")
	_check(g.gate.reject(vi).contains("4일"), "볼크를 돌려보냄 → 4일 면접에 다시 옴")
	g.day = 3
	var back3: bool = g.gate.open_today().any(func(x: Dictionary) -> bool: return x.kind == "companion")
	g.day = 4
	var back4: bool = g.gate.open_today().any(func(x: Dictionary) -> bool: return x.kind == "companion")
	_check(not back3 and back4, "3일엔 없고 4일에 다시")
	# 3일: 8명 + 마르타 + 수상한 지원자 (마늘 목걸이)
	_put_building(t, "canteen", Vector2i(26, 0))
	t.rules.suspicious_chance = 1.0
	t.gate.table = t.gate.table.duplicate()
	t.gate.table.suspicious = [t.gate.table.suspicious[0]]
	t.day = 3
	list = t.gate.open_today()
	_check(list.size() == 1 and list[0].unit == "cook", "3일 아침: 마르타만 (식당이 있음)")
	t.gate.applicants.clear()
	list = t.gate.applicants
	list.append(t.gate._make_suspicious(t.gate.table.suspicious[0]))
	var sus: int = 0
	_check(t.book.has_trait(list[sus].person, "pious") and list[sus].person.skills.values().max() >= 2, "수상한 지원자: 신앙심 깊음 · 솜씨 ★2")
	t.suspicion = 0
	t.gate.accept(sus, 0)
	_check(t.suspicion == _up(t, 5), "수상한 지원자를 받음 → 의심 +5")
	t.gate.applicants.clear()
	t.audit.result = {"done": true, "day": 3, "grade": "A", "dine": ""}  # 감찰 결과는 audit (C-030)
	_check(t.secret.applicant_change(10) == t.rules.gate_pass_bonus and t.secret.applicant_change(11) == 0, "감찰 통과 뒤 7일 +2, 그 뒤엔 없음")


func _test_gate_no_job() -> void:
	var t := _wage_town(200, 0)
	var keep_auto: bool = t.rules.auto_jobs
	t.rules.auto_jobs = false  # 게임 규칙 (지원자는 일 없이 만들어짐)
	var gate: GateLogic = t.gate
	var yard := _put_building(t, "lumber_yard", Vector2i(0, 0))
	for p: Dictionary in t.book.people:
		if int(p.work_pref) == int(yard.uid):
			t.book.seat(p, 0)
	var free: int = t.book.free_seats(yard)
	# 숙련 지원자 [계약]
	gate.applicants.assign([gate._make_skilled("wood")])
	gate.accept(0, GateLogic.AUTO_HOME)
	var hired: Dictionary = t.book.people[-1]
	_check(bool(hired.paid) and hired.job_pref == "" and int(hired.work_pref) == 0 and hired.job == "idle" and t.book.free_seats(yard) == free,
		"[계약] 숙련 지원자: 계약했지만 일 없음 = 노는 영지민 · 벌목장 칸 그대로")
	# 부부 카드: 둘 다 노는 영지민, 같은 집
	var husband: Dictionary = gate._make_normal("m")
	var wife: Dictionary = gate._make_normal("f")
	husband.person.skills = {"wood": 2}
	wife.person.skills = {"cook": 2}
	GateLogic.couple_up(husband, wife)
	_put_building(t, "house", Vector2i(8, 0))
	gate.applicants.assign([husband, wife])
	gate.accept(0, GateLogic.AUTO_HOME)
	gate.accept(0, GateLogic.AUTO_HOME)
	var h: Dictionary = t.book.people[-2]
	var w: Dictionary = t.book.people[-1]
	_check(h.job_pref == "" and w.job_pref == "" and h.job == "idle" and w.job == "idle" and int(h.home) == int(w.home),
		"부부 카드: 둘 다 노는 영지민 · 같은 집")
	# 「모두 받기」
	var x: Dictionary = gate._make_normal("m")
	var y: Dictionary = gate._make_normal("f")
	x.person.skills = {"wood": 3}
	gate.applicants.assign([x, y])
	var before: int = t.book.people.size()
	_check(gate.accept_all() == 2 and t.book.people.size() == before + 2
		and t.book.people.slice(before).all(func(p: Dictionary) -> bool: return p.job_pref == "" and int(p.work_pref) == 0 and p.job == "idle") and t.book.free_seats(yard) == free,
		"「모두 받기」: 두 명 다 노는 영지민")
	# 저울 +50이면 받은 사람도 스스로 빈 칸에 앉을 수 있음
	var mine: Dictionary = t.book.people[before]
	_check(int(mine.get("self_off_day", -1)) != t.day, "면접으로 받은 사람은 「영주가 뺀 사람」이 아님")
	t.rule_scale = t.rules.volunteer_scale
	for p: Dictionary in t.book.people:
		if p != mine and t.idle_people().has(p):
			p.self_off_day = t.day  # 다른 노는 사람은 빼 두고 봄
	var went: Dictionary = t.book.volunteer_hour()
	_check(not went.is_empty() and int(mine.work_pref) != 0, "저울 +50: 받은 사람이 스스로 빈 칸에 앉음 (%s)" % went.get("name", ""))
	t.rules.auto_jobs = keep_auto


func _test_prison() -> void:
	var t := _flat()
	t.rng.seed = 2
	var castle: CastleLogic = t.castle
	_check(castle.prison_cells() == 3, "감옥 3칸 (1단계)")
	for i in 3:
		castle.add_prisoner("bandit")
	var blood: int = t.blood
	var text: String = castle.add_prisoner("priest")
	_check(castle.prisoners.size() == 3 and t.blood == blood + 5 and text.contains("꽉 차서"), "꽉 차면 그 자리에서 피를 마심 (+5)")
	var a: int = castle.prisoners[0].id
	castle.prisoner_action(a, "interrogate")
	_check(castle.intel == 1 and castle.prisoner_block_reason(a, "donate") == "오늘은 이미 함", "심문: 다음 밤 정보 +1, 포로 1명당 하루 1개")
	var gold: int = t.gold
	_check(castle.prisoner_block_reason(castle.prisoners[1].id, "ransom") != "" and castle.prisoner_action(castle.prisoners[1].id, "ransom") != "" and t.gold == gold and castle.prisoners.size() == 3, "몸값은 없음 (C-312)")
	castle.prisoners.remove_at(1)
	var c: int = castle.prisoners[1].id
	_check(castle.prisoner_block_reason(c, "sell") == "장날만", "팔기는 장날만")
	t.residents = 10
	_plain(t)
	blood = t.blood
	castle.prisoner_action(c, "execute")
	_check(t.blood == blood + 10 and int(t.scale_ledger.get("처형", 0)) == -10 and castle.faith_loyalty_change == -3, "처형: 피 +10, 저울 −10, 신앙형 동료 충성 −3")
	t.day += 1
	castle.prisoner_action(a, "donate")
	_check(castle.prisoner_by_id(a).health == 80, "피 뽑기: 피 2, 건강 −20")
	_check(String(CastleLogic.PRISONER_ACTIONS.donate) == "피 뽑기", "포로 버튼 donate의 글은 「피 뽑기」 (C-313)")
	_check(WorkMotion.KIND.herb_hut == "leech" and not WorkMotion.PERIOD.has("hold") and WorkMotion.PERIOD.has("pestle"), "일하는 모습: 치료소 거머리 단지 (C-313)")
	_check(t.food_need() == 23, "포로도 하루 1인분 (영지민 10 × 2.2 + 포로 1 → 23, C-024)")
	t.rules.escape_chance = 1.0
	var report: Array[String] = []
	castle.daily(true, report)
	_check(castle.prisoners.is_empty() and castle.rival_tension == 5, "탈옥: 라이벌 긴장도 +5")
	var copy := TerritoryLogic.from_dict(t.map, t.rules, JSON.parse_string(JSON.stringify(t.to_dict())))
	_check(copy.castle.intel == 1 and copy.castle.rival_tension == 5, "저장: 감옥 정보")
