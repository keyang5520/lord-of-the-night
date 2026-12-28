extends "res://tests/support/town_test.gd"
## 의심 · 통치 저울 · 사건 · 감찰


func _tests() -> void:
	_run("C-020 ⑧: 의심 (하루 · 우물 · 사건 · 공공연한 비밀)", _test_suspicion)
	_run("C-057: 의심 단계 · 내리기 · 통치", _test_suspicion_rule)
	_run("C-161: 의심 10구간 (기분 · 효율 · 떠남 · 지원자 · 저울 맞물림 · 새벽 한 줄 · 보고서 · 최후통첩 · 늑대 · 수배서)", _test_suspicion_bands)
	_run("C-157: 통치 저울 (7단계 경계 · 하루 이동 · 움직이는 것 · 엄격 · 성녀 영주 · 옛 저장)", _test_rule_scale)


## C-020 ⑧: 의심 (residents.md 10장, day-events.md 8장)
func _test_suspicion() -> void:
	var t := _flat()
	t.first_days = true
	t.day = 1
	_put_building(t, "dormitory", Vector2i(26, 14))  # 성(8~11) 바로 옆: 의심과 상관없음 (C-283)
	t.book.assign_homes()
	_check(t.book.people.any(func(p: Dictionary) -> bool: return int(p.home) != 0), "성 옆집에 삶")
	t.suspicion = 20
	var report: Array[String] = []
	t.secret.daily(report)
	_check(t.suspicion == 18 and report.any(func(l: String) -> bool: return l.begins_with("의심 20 → 18") and not l.contains("성 이웃") and l.contains("하루 -2")) and report.any(func(l: String) -> bool: return l.begins_with("영지민들 사이 소문")),
		"하루 끝: 성 옆집이어도 하루 −2만 = 18 (C-283), 새벽 내역 한 줄 「의심 20 → 18」 · 소문 한 줄 (C-057)")
	var rumor0: Array = Array(t.secret.table.rumors[0])
	_check(t.book.people.any(func(p: Dictionary) -> bool: return p.log.any(func(l: String) -> bool: return rumor0.any(func(r: String) -> bool: return l.contains(r)))), "의심 0~29 소문이 일지에")
	for p in t.book.people:
		t.book.set_home(p, 0)
	report.clear()
	t.secret.daily(report)
	_check(t.suspicion == 16, "노숙도 하루 −2만")
	var well := _put_building(t, "well", Vector2i(0, 0))
	t.secret.on_built(well, report)
	t.secret.on_built(_put_building(t, "well", Vector2i(4, 0)), report)
	_check(t.suspicion == 11 and t.secret.well_done, "우물 처음 −5 (두 번째는 없음)")
	t.secret.on_built(_put_building(t, "gallows", Vector2i(8, 0)), report)
	_check(t.suspicion == 11 + _up(t, 5), "교수대 +5 (보통 −10%%)")
	# 100 → (8일 전 처음) 공공연한 비밀 → 60 · 이름 「소문」 (C-050)
	t.suspicion = 98
	t.secret.add(5)
	_check(t.secret.open_secret and t.suspicion == t.rules.open_secret_reset and t.book.people[0].log[-1].contains("밤형 인간") and t.secret.gauge_name() == "소문", "100 → 공공연한 비밀 → 60 · 「소문」 (일지가 바뀜)")
	t.secret.add(50)
	_check(t.suspicion == 99 and not t.secret.hunters_tonight, "8일 전 두 번째 100: 99에서 멈춤 (사냥꾼 안 옴)")
	t.secret.add(-50)
	_check(t.suspicion == 49, "게이지는 계속 움직임")
	var copy := TerritoryLogic.from_dict(t.map, t.rules, JSON.parse_string(JSON.stringify(t.to_dict())))
	_check(copy.secret.open_secret and copy.secret.well_done and copy.secret.counted.size() == 1, "저장 → 불러오기")


func _test_suspicion_rule() -> void:
	var t := _flat()
	t.day = 9
	t.first_days = false
	t.residents = 40
	t.food = 999
	var sec: SecretLogic = t.secret
	for pair: Array in [[0, "평온"], [30, "소문"], [60, "감시"], [80, "수배"], [100, "발각"]]:
		t.suspicion = int(pair[0])
		_check(sec.stage_name() == pair[1], "의심 %d → %s" % pair)
	# 성장: 영지민 ÷ 20
	t.suspicion = 20
	sec.ledger.clear()
	var report: Array[String] = []
	for p in t.book.people:
		t.book.set_home(p, 0)
	sec.daily(report)
	_check(report.any(func(l: String) -> bool: return l.contains("성장 +2") and l.contains("남작의 눈 +3") and not l.contains("하루")) and t.suspicion == 25, "성장: 영지민 40 ÷ 20 = +2 · 감찰 뒤에는 안 식고 남작의 눈 +3, 새벽 내역 한 줄 (%s)" % [report])
	# 단숨에 100: 경고를 한 번도 못 들었으면 95에서 하루를 줌. 그다음부터는 교단이 옴
	t.suspicion = 70
	sec.add(60)
	_check(t.suspicion == 95 and not sec.crusade_pending() and t.day_report[-1].contains("헌금"), "예고 없이 100: 95에서 멈추고 낮추는 길을 말함")
	sec.add(20)
	_check(t.suspicion == 100 and sec.crusade_pending(), "그 뒤 100: 다음 날 밤 교단의 진격")
	sec.crusade_day = -1
	sec.high_seen_day = -1
	# 장날 · 면접
	t.suspicion = 40
	_check(t.castle.price_of({"price": 100}) == 110, "소문: 장날 +10%%")
	# 교회 헌금: 단계별 금화, 하루 1번
	t.gold = 500
	_check(sec.tithe_cost() == 80 and sec.pay_tithe() != "" and t.suspicion == 30 and t.gold == 420 and sec.tithe_block_reason() == "오늘은 이미 냄", "교회 헌금: 소문 금화 80 → −10, 하루 1번")
	# 마녀 재판: 60↑ 처음 된 다음 날 제안 → 18:00 재판
	t.suspicion = 55
	sec.add(10)
	_check(not sec.trial_open(), "60↑가 된 날엔 아직 재판 제안 없음")
	t.day = 10
	var dawn: Array[String] = []
	sec.morning(dawn)
	_check(sec.trial_open() and dawn.any(func(l: String) -> bool: return l.contains("마녀 재판")), "다음 날 새벽: 세바스가 마녀 재판 제안")
	var accused: Dictionary = t.book.people[3]
	var n0: int = t.book.people.size()
	_check(sec.schedule_trial(int(accused.id)) != "" and not sec.trial_open(), "영지민을 고름 → 오늘 18:00")
	t.minute = t.rules.trial_minute
	var before: int = t.suspicion
	var judged: Array[String] = sec.run_trial()
	var expect: int = t.rules.trial_value_gossip if t.book.has_trait(accused, "chatty") or t.book.has_trait(accused, "pious") else t.rules.trial_value
	_check(not judged.is_empty() and t.suspicion == maxi(before - expect, 0) and t.book.people.size() < n0 and t.book.by_id(int(accused.id)).is_empty(), "18:00 재판: 의심 −%d · 그 사람 떠남" % expect)
	_check(t.book.mood_reasons(t.book.people[0]).any(func(r: Dictionary) -> bool: return r.text.begins_with("마녀 재판")), "모두 기분 −5 (3일)")
	t.day = 12
	_check(not sec.trial_open(), "7일에 1번")
	# 가짜 뱀파이어 사냥: 50↑, 다음 날 −20
	t.suspicion = 70
	_check(sec.fake_hunt() and not sec.fake_hunt_open(), "밤 1번")
	t.day = 13
	dawn.clear()
	sec.morning(dawn)
	_check(t.suspicion == 50 and dawn.any(func(l: String) -> bool: return l.contains("뱀파이어의 시체")), "다음 날 새벽 −20")
	_check(sec.fake_hunt(), "7일에 2번까지")
	t.day = 14
	_check(not sec.fake_hunt_open(), "세 번째는 안 됨")
	# 공포의 길 · 자애의 길 (통치 저울 −50↓ · +50↑, C-157)
	t.rule_scale = -60
	t.suspicion = 0
	sec.add(10)
	_check(sec.scale_stage() == -2 and sec.scale_name() == "공포" and t.suspicion == 10, "공포의 길: 의심이 덜 오르지 않음 (이득은 피와 일손)")
	for p in t.book.people:
		t.book.add_memory_text(p, "test_joy", "기쁨", 40, 3)
	t.rule_scale = 60
	_check(sec.scale_stage() == 2 and sec.scale_name() == "자애", "자애의 길: 저울 +50↑")
	t.suspicion = 30
	sec.ledger.clear()
	report.clear()
	sec.daily(report)
	_check(t.suspicion == 30 + t.book.people.size() / 20 + t.rules.suspicion_watch - int(sec.scale_effect("sus_decay")) and int(sec.scale_effect("sus_decay")) > t.rules.suspicion_decay and sec.scale_text().contains("의심 하루 −%d" % int(sec.scale_effect("sus_decay"))), "자애의 길: 하루 감소가 더 큼 · 설명 글도 같은 수 (%d)" % t.suspicion)
	var copy := TerritoryLogic.from_dict(t.map, t.rules, JSON.parse_string(JSON.stringify(t.to_dict())))
	_check(copy.secret.fake_hunt_days.size() == 2 and copy.secret.trials_done == 1 and copy.secret.tithe_day == sec.tithe_day, "저장: 헌금 · 재판 · 가짜 사냥")


## C-161: 의심 10구간 (residents.md 10장)
func _test_suspicion_bands() -> void:
	var t := _scale_town(0)
	var sec: SecretLogic = t.secret
	var cases: Dictionary = {0: 0, 9: 0, 10: 1, 69: 6, 70: 7, 89: 8, 90: 9, 99: 9, 100: 10}
	var ok: bool = true
	for v: int in cases:
		ok = ok and sec.band(v) == int(cases[v])
	_check(ok, "구간 = 의심 ÷ 10 (9/10 · 69/70 · 89/90 경계, 100은 10)")
	# 기분 (상시)
	var p: Dictionary = t.book.people[0]
	t.suspicion = 15
	var m0: int = t.book.mood(p)
	var moods: Array[int] = []
	for v: int in [5, 9, 10, 55, 69, 70, 85, 90, 95]:
		t.suspicion = v
		moods.append(t.book.mood(p) - m0)
	_check(str(moods) == str([3, 3, 0, -3, -3, -5, -5, -8, -8]), "기분: 0~9 +3 · 50~69 −3 · 70~89 −5 · 90~99 −8 (%s)" % [moods])
	t.suspicion = 85
	t.rule_scale = 25
	_check(t.book.mood(p) - m0 == -2, "저울 +20↑ (고마움): − 값 절반 (−5 → −2)")
	t.rule_scale = 5
	t.suspicion = 5
	_check(t.book.mood(p) - m0 == 3, "+3은 저울과 상관없음")
	# 의심 85 + 저울 +60: 경애는 그대로, 다른 사람은 −5 → 절반 −2
	var love := _scale_town(60)
	var fan: Dictionary = love.book.people[0]
	var plain: Dictionary = love.book.people[1]
	love.suspicion = 15
	_set_mood(love, fan, 80)
	var fan0: int = love.book.mood(fan)
	var plain0: int = love.book.mood(plain)
	love.suspicion = 85
	_check(love.book.attitude(fan) == "adore" and love.book.mood(fan) == fan0 and love.book.mood(plain) == plain0 - 2, "의심 85 + 저울 +60: 경애 기분 그대로 (%d) · 다른 사람 −2 (%d → %d)" % [love.book.mood(fan), plain0, love.book.mood(plain)])
	_check(love.book.band_efficiency(fan, love.book.mood(fan)) == 0.0 and is_equal_approx(love.book.band_efficiency(plain, love.book.mood(plain)), -0.1), "경애는 효율 − 안 받음 · 다른 사람 −10%")
	# 효율
	var w := _scale_town(0)
	var pi: Dictionary = w.book.people[0]
	var other: Dictionary = w.book.people[1]
	pi.traits = ["pious"]
	w.suspicion = 25
	var e_pi: float = w.book.efficiency(pi)
	var e_other: float = w.book.efficiency(other)
	w.suspicion = 35
	_check(is_equal_approx(w.book.efficiency(pi), e_pi - 0.05) and is_equal_approx(w.book.efficiency(other), e_other), "30~79: 신앙심만 효율 −5%")
	w.suspicion = 85
	_check(is_equal_approx(w.book.band_efficiency(other, w.book.mood(other)), -0.1) and is_equal_approx(w.book.band_efficiency(pi, w.book.mood(pi)), -0.1), "80↑: 모두 −10% (신앙심 −5%는 79까지)")
	w.rule_scale = -60
	_check(w.book.band_efficiency(other, w.book.mood(other)) == 0.0, "공포의 길 (저울 −60): 80↑ 효율 − 안 받음 (겁에 질려 일함)")
	# 떠남: 70↑ 기분 30↓ 하루 10% (시험에선 100%) · 가족째 · 경애 제외 · 저울 −50↓이면 떠남 대신 밀고
	var l := _scale_town(0)
	l.rules.suspicion_bands = l.rules.suspicion_bands.duplicate(true)
	l.rules.suspicion_bands[7].leave = 1.0
	l.rules.suspicion_bands[9].leave = 1.0
	var sad: Dictionary = l.book.people[0]
	var kin: Dictionary = l.book.people[1]
	sad.family = [kin.id]
	kin.family = [sad.id]
	_set_mood(l, sad, 20)
	l.suspicion = 75
	var report: Array[String] = []
	l.secret._band_leave(report)
	_check(l.book.by_id(sad.id).is_empty() and l.book.by_id(kin.id).is_empty() and report.size() == 1 and report[0].contains("가족이") and report[0].contains("의심 70↑"), "70↑: 기분 30↓ 영지민 가족째 떠남 · 새벽 한 줄 (%s)" % [report])
	var stay := _scale_town(0)
	stay.rules.suspicion_bands = stay.rules.suspicion_bands.duplicate(true)
	stay.rules.suspicion_bands[9].leave = 1.0
	for q in stay.book.people:
		_set_mood(stay, q, 20)
	stay.suspicion = 95
	report.clear()
	stay.secret._band_leave(report)
	_check(report.size() == 2, "90↑: 하루 최대 2 (%d)" % report.size())
	stay.rule_scale = -60
	var pop: int = stay.book.people.size()
	report.clear()
	stay.secret._band_leave(report)
	_check(stay.book.people.size() == pop and report.is_empty(), "의심 95 + 저울 −60: 구간 떠남 없음 (밀고 규칙이 대신)")
	var keep := _scale_town(60)
	keep.rules.suspicion_bands = keep.rules.suspicion_bands.duplicate(true)
	keep.rules.suspicion_bands[8].leave = 1.0
	var adored: Dictionary = keep.book.people[0]
	adored.traits = ["worshipper"]
	_set_mood(keep, adored, 20)
	keep.suspicion = 85
	report.clear()
	keep.secret._band_leave(report)
	_check(not keep.book.by_id(adored.id).is_empty(), "저울 +60: 숭배 영지민은 기분이 낮아도 안 떠남")
	# 새벽 한 줄 (구간이 바뀐 날만) · 남작의 보고서 · 최후통첩
	var d := _scale_town(0)
	d.suspicion = 52
	report.clear()
	d.secret.daily(report)
	var first_band: String = "\n".join(report)
	d.suspicion = 61 + d.rules.suspicion_decay
	report.clear()
	d.secret.daily(report)
	var joined: String = "\n".join(report)
	_check(not first_band.contains("마을이 불안해합니다") and joined.contains("→ %d · 감시 — 수도원 교회 핀" % d.suspicion), "새벽: 구간이 바뀐 날만 「의심 a → b · 감시 — …」 (%s)" % joined)
	d.suspicion = 72 + d.rules.suspicion_decay  # 새벽 값 (하루 감소 뒤) 72
	report.clear()
	d.secret.daily(report)
	_check(d.secret.baron_report == "audit" and d.secret.audit_suspicion_limit() == d.rules.audit_suspicion - 10 and "\n".join(report).contains("보고서"), "70↑ · 감찰 전: 남작의 보고서 → 감찰 의심 기준 −10")
	var row: Dictionary = d.audit.ledger().filter(func(x: Dictionary) -> bool: return x.id == "suspicion")[0] if d.audit.has_method("ledger") else {}
	_check(row.is_empty() or String(row.value).contains("%d↓" % (d.rules.audit_suspicion - 10)), "감찰 장부 「의심」 줄도 기준 −10")
	var late := _scale_town(0)
	late.day = late.rules.audit_day + 1
	late.suspicion = 75
	report.clear()
	late.secret.daily(report)
	_check(late.secret.baron_report == "flag" and late.secret.take_baron_flag_report() and late.secret.baron_report == "done" and not late.secret.take_baron_flag_report(), "감찰 뒤: ⚑ +1칸을 한 번 (런이 가져감)")
	var u := _scale_town(0)
	var who: Dictionary = u.book.people[2]
	var mu: int = u.book.mood(who)
	u.suspicion = 93 + u.rules.suspicion_decay  # 새벽 값 93
	var mu_band: int = u.book.mood(who)
	report.clear()
	u.secret.daily(report)
	_check(u.secret.ultimatum_done and u.book.mood(who) == mu_band - u.rules.ultimatum_mood and "\n".join(report).contains("최후통첩"), "90↑ 처음: 최후통첩 모두 기분 −3 (%d → %d → %d)" % [mu, mu_band, u.book.mood(who)])
	report.clear()
	u.secret.daily(report)
	_check(not "\n".join(report).contains("최후통첩"), "최후통첩은 한 번")
	# 늑대 거래 · 늑대 굴 · 수배서 조각
	var wt := _scale_town(0)
	wt.blood = 100
	wt.suspicion = 55
	_check(wt.secret.wolf_trade_block() != "", "늑대 거래: 60 아래는 막힘")
	wt.suspicion = 65
	_check(wt.secret.wolf_trade_block().contains("제안"), "60↑라도 늑대 거래 첫 제안 (C-162) 전엔 막힘")
	wt.secret.wolf_offered = true
	wt.suspicion = 65
	var said: String = wt.secret.wolf_trade("ally")
	_check(said != "" and wt.blood == 100 - wt.rules.wolf_trade_first_blood and wt.secret.wolf_tonight() == "ally", "제안 받은 뒤 첫 거래: 피 10 → 오늘 밤 늑대 지원")
	wt.day += 1
	_check(wt.secret.wolf_tonight() == "" and wt.secret.wolf_trade_block() != "", "다음 날: 지원 없음 · 3일에 한 번")
	wt.day += 2
	_check(wt.secret.wolf_trade_block() == "" and wt.secret.wolf_trade_cost() == wt.rules.wolf_trade_blood, "3일 뒤 다시 (이제 피 20)")
	wt.suspicion = 85
	_check(wt.secret.wolf_den_block() != "", "늑대 굴: 예고된 진격이 없으면 막힘")
	wt.secret.crusade_day = wt.day + 1
	var den_day: int = wt.secret.crusade_day
	_check(wt.secret.wolf_den() != "" and wt.secret.crusade_day == den_day + 1 and wt.secret.wolf_den_block() != "", "80↑ · 진격 예고: 피 50 → 하루 미룸 (한 번)")
	var sc := _scale_town(0)
	sc.suspicion = 50
	var notes: Array[String] = []
	var gold0: int = sc.gold
	sc.secret.night_catches(1, 2, notes)
	_check(sc.suspicion == 45 and sc.gold == gold0 + 2 * sc.rules.bounty_gold and sc.secret.bounty_scraps == 2 and notes.size() == 2, "끄나풀 → 의심 −5 · 사냥꾼 2 → 금화 +30 · 조각 2")
	_check(sc.secret.burn_scraps_block() != "", "조각 2개는 못 태움")
	sc.secret.night_catches(0, 1, notes)
	sc.suspicion = 50
	_check(sc.secret.burn_scraps() != "" and sc.suspicion == 35 and sc.secret.bounty_scraps == 0, "조각 3개 태우기: 의심 −15")
	# 말풍선 · 툴팁 · 저장
	var ch := _scale_town(0)
	ch.suspicion = 5
	var chat := ChatterLogic.new(ch)
	_check(chat.topics(ch.book.people[0]).any(func(x: Dictionary) -> bool: return x.key == "sus0") and chat.table.lines.has("sus0"), "0~9: 말풍선 sus0 「좋은 분」")
	ch.suspicion = 15
	_check(not chat.topics(ch.book.people[0]).any(func(x: Dictionary) -> bool: return String(x.key).begins_with("sus")), "10~29: 의심 말 없음")
	ch.suspicion = 72
	_check(ch.secret.band_tooltip().contains("구간 70~79") and ch.secret.band_tooltip().contains("다음 구간 (80)까지 +8") and ch.secret.band_tooltip().contains("기분 -5"), "툴팁: 구간 · 영지민 줄 · 다음 구간까지 (%s)" % ch.secret.band_tooltip())
	sc.secret.wolf_day = 9
	sc.secret.wolf_pick = "sight"
	sc.secret.baron_report = "audit"
	sc.secret.ultimatum_done = true
	sc.secret.bounty_scraps = 2
	sc.secret.band_seen = 5
	var copy := TerritoryLogic.from_dict(sc.map, sc.rules, JSON.parse_string(JSON.stringify(sc.to_dict())))
	var cs: SecretLogic = copy.secret
	_check(cs.wolf_day == 9 and cs.wolf_pick == "sight" and cs.baron_report == "audit" and cs.ultimatum_done and cs.bounty_scraps == 2 and cs.band_seen == 5, "저장: 구간 · 보고서 · 최후통첩 · 늑대 · 조각")


func _test_rule_scale() -> void:
	var t := _flat()
	var sec: SecretLogic = t.secret
	_check(t.rule_scale == 0 and sec.scale_stage() == 0 and sec.scale_name() == "보통", "새 게임: 저울 0 「보통」")
	# 7단계 경계
	var bounds: Dictionary = {-100: -3, -70: -3, -69: -2, -20: -2, -19: -1, -10: -1, -9: 0, 0: 0, 14: 0, 15: 1, 29: 1, 30: 2, 69: 2, 70: 3, 100: 3}
	var wrong: Array = []
	for v: int in bounds:
		t.rule_scale = v
		if sec.scale_stage() != int(bounds[v]):
			wrong.append(v)
	_check(wrong.is_empty(), "7단계 경계 (−70 · −20 · −10 · +15 · +30 · +70), 틀린 값 %s" % [wrong])
	t.rule_scale = 0
	_check(t.add_scale(150, "시험") == 100 and t.rule_scale == 100 and t.add_scale(-300, "시험") == -200 and t.rule_scale == -100, "저울은 −100 ~ +100 안")
	# 보통: 의심 오름 −10% · 새벽 내역에 보임
	t.rule_scale = 0
	t.scale_ledger.clear()
	t.suspicion = 0
	sec.ledger.clear()
	sec.add(10, "시험")
	_check(t.suspicion == 9 and sec.ledger_line().contains("오름 -10%"), "보통 「눈에 안 띄는 영주」: 의심 오름 −10%% (10 → 9) · 내역 %s" % sec.ledger_line())
	# 하루 이동: 0 쪽으로 2, 한 줄
	t.rule_scale = 25
	var report: Array[String] = []
	t._scale_daily(report)
	_check(t.rule_scale == 25 - t.rules.scale_drift and report[-1].begins_with("저울 +25 → +%d (보통)" % t.rule_scale) and report[-1].contains("하루 -%d" % t.rules.scale_drift), "새벽: 0 쪽으로 2 (%s)" % report[-1])
	t.rule_scale = -1
	t._scale_daily(report)
	_check(t.rule_scale == -1, "공포 쪽은 저절로 안 식음 (−1 그대로)")
	t.rule_scale = 60
	t._scale_daily(report)
	_check(t.rule_scale == 60 and sec.drift_text() == "고르는 일로만 움직임", "자애에 들어서면 저절로 안 식음 · 툴팁도 그렇게 말함")
	t.rule_scale = -1
	# 교수대 + 처형 → 엄격 (퇴근 1시간 일찍 · 눈빛 5시간 · 설득 +10%p)
	var h := _flat()
	h.food = 999
	_built(h, "house", Vector2i(0, 0))
	h.residents = 2
	_plain(h)
	h.castle.add_prisoner("bandit")
	var gallows: Dictionary = _put_building(h, "gallows", Vector2i(6, 0))
	h._on_completed(gallows, "완공", [] as Array[String])
	h.castle.prisoner_action(int(h.castle.prisoners[0].id), "execute")
	_check(h.rule_scale == -20 and RulePath.of(h) == "fear", "교수대 −10 + 처형 −10 → −20 공포의 길 (%d)" % h.rule_scale)
	h.rule_scale = -15
	_check(h.work_end() == h.work_hours * 60 - 60 and h.life.gaze_minutes() == h.rules.gaze_minutes + 60, "엄격: 근무 끝 1시간 일찍 (22 → 21시) · 창가의 눈빛 4 → 5시간")
	h.castle.add_prisoner("bandit")
	_check(is_equal_approx(h.castle.persuade_chance(h.castle.prisoners[0]), h.rules.persuade_base + 0.1), "엄격: 포로 설득 +10%p")
	# 얼어붙은 마을: 기분 최대 70 · 혼잣말 없음
	h.rule_scale = -90
	h.book.add_memory_text(h.book.people[0], "test_joy", "기쁨", 90, 3)
	_check(h.book.mood(h.book.people[0]) == 70 and ChatterLogic.new(h).pick(h.rng).is_empty(), "얼어붙은 마을: 기분 최대 70 · 혼잣말 없음")
	# 성녀 영주: 마녀 재판 막힘 · 「마을이 감싸 줌」 한 번만
	var s := _flat()
	s.book.add_new(3, "migrant")
	s.rule_scale = 90
	s.day = 10
	s.secret.high_seen_day = 5
	_check(s.secret.trial_due() and not s.secret.trial_open() and s.secret.trial_block() == "영지민들이 따르지 않아요", "성녀 영주: 마녀 재판 못 함 (서재 회색 버튼)")
	s.suspicion = 95
	s.secret.add(10, "시험")
	_check(s.suspicion == 90 and s.secret.embraced and s.secret.crusade_day < 0, "의심 100이 되는 날: 마을이 감싸 줌 → 90")
	s.secret.add(20, "시험")
	_check(s.suspicion == 100 and s.secret.crusade_day == s.day + 1, "감싸 줌은 한 번뿐: 두 번째 100은 교단의 진격 예고")
	s.rule_scale = 0
	_check(s.secret.trial_open(), "보통으로 돌아오면 마녀 재판 다시 열림")
	# 저장 · 옛 저장 (영지민마다 공포) → 저울
	s.rule_scale = -37
	var copy := TerritoryLogic.from_dict(s.map, s.rules, JSON.parse_string(JSON.stringify(s.to_dict())))
	_check(copy.rule_scale == -37 and copy.secret.embraced, "저장 → 불러오기: 저울 · 감싸 줌 그대로")
