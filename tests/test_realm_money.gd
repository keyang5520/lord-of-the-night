extends SceneTree
## 새 이야기의 영지 살림 (C-308): 1~7일 제국 세금 없음 · 8일 이름을 올리는 값 · 9일 새벽부터 급료와 제국 세금 · 모자랄 때 · 저장.
##   Godot --headless --path . --script res://tests/test_realm_money.gd

var _fails: int = 0


func _initialize() -> void:
	_run.call_deferred()  # 오토로드 (GameState)가 뜬 뒤에


func _run() -> void:
	_new_game()
	_before()
	_founding()
	_daily()
	_short()
	_old_rules()
	_day_report_at_dawn()
	print("FAIL %d" % _fails if _fails > 0 else "ALL OK")
	quit(1 if _fails > 0 else 0)


func _check(ok: bool, text: String) -> void:
	print(("  ok   " if ok else "  FAIL ") + text)
	if not ok:
		_fails += 1


func _land(day: int, people: int = 10, story: bool = true) -> TerritoryLogic:
	var run := RunState.new(load("res://data/run/stage1_field.tres"))
	run.rng.seed = 3
	run.oath_story = story
	run.start()
	var t: TerritoryLogic = run.territory
	t.rng.seed = 3
	t.day = day
	t.residents = people
	for p in t.book.people:
		p.paid = false
	return t


func _before() -> void:
	print("[1~7일]")
	var t: TerritoryLogic = _land(5)
	_check(t.realm_money and not t.audit.ledger().any(func(r: Dictionary) -> bool: return r.id == "tax"), "감찰 장부에 제국 세금 칸이 없음")
	_check(int(t.wages.dues().total) == 0 and int(t.wages.dues(8).empire) == 0, "7일까지는 급료 · 세금 없음")
	_check(not t.unlocks.is_open("tax_office") and t.unlocks.is_next(TerritoryLogic.building_data("tax_office"), t) and t.build_lock("tax_office").contains("8일"), "장부소: 처음부터 잠긴 채 보임 (%s)" % t.build_lock("tax_office"))
	_check(not t.quest_board.is_up() and TerritoryLogic.build_hidden("quest_board"), "의뢰 게시판: 짓지 않음 · 7일까지는 영주 집에 안 붙음 (C-336)")
	t.research.done["ledger"] = true
	t.unlocks.check(t)
	_check(not t.quest_board.is_up() and not t.unlocks.is_open("tax_office"), "연구 「셈」으로는 안 열림 · 안 붙음")
	t.day = 8
	t.unlocks.check(t)
	_check(t.quest_board.is_up() and t.quest_board.level() == 1 and t.unlocks.is_open("tax_office"), "8일 아침에 장부소가 저절로 열리고 게시판이 영주 집에 붙음")


func _founding() -> void:
	print("[8일: 이름을 올리는 값]")
	var t: TerritoryLogic = _land(8, 10)
	t.gold = 200
	_check(t.wages.found_fee() == 30 and t.wages.pay_found_fee() == 30 and t.gold == 170, "영지민 10명 × 3")
	t.gold = 20
	_check(t.wages.found_fee() == 10, "가진 금화의 절반까지만")
	t.gold = 0
	_check(t.wages.pay_found_fee() == 0 and t.gold == 0, "금화가 없으면 0")
	_check(int(t.wages.dues().total) == 0 and int(t.wages.forecast().dues.empire) == 10, "8일 새벽에는 안 나가고 금고 창의 내일에는 보임")


func _daily() -> void:
	print("[9일 새벽부터]")
	var t: TerritoryLogic = _land(9, 10)
	t.gold = 100
	t.book.people[0].paid = true
	var d: Dictionary = t.wages.dues()
	var common: int = 0  # 보통 영지민은 ★마다 1 · 2 · 4 · 6 · 8 (C-334)
	for i in range(1, t.book.people.size()):
		common += t.wages.star_wage(t.book.people[i])
	_check(int(d.empire) == 10 and int(d.wages) == common + 4 and common >= 9 and int(d.wage_count) == 10, "제국 세금 10 · 급료 보통 9명 ★마다 %d + 숙련 4 (%s)" % [common, d.wage_list])
	t.wages.pay_rule = "cut"
	_check(int(t.wages.dues().wages) < common + 4 and int(t.wages.dues().wages) >= 7, "줄인다: 열에 일곱만 (%d)" % int(t.wages.dues().wages))
	t.wages.pay_rule = "normal"
	t.wages.pending = true
	t.wages.settle("pay")
	_check(t.gold == 100 - int(d.total) and t.wages.empire_debt == 0 and t.wages.total_debt() == 0, "다 냄 (금화 %d)" % t.gold)


func _short() -> void:
	print("[모자랄 때]")
	var t: TerritoryLogic = _land(9, 10)
	var pay: int = int(t.wages.dues().wages)  # 열 명의 품삯 (★마다, C-334)
	t.gold = pay + 2
	t.wages.pending = true
	var sus: int = t.suspicion
	t.wages.settle("debt")
	_check(t.wages.total_debt() == 0 and t.wages.empire_debt == 8 and t.suspicion == sus + 3, "품삯 먼저: 세금 8이 밀림 · 의심 +3")
	var back := TerritoryLogic.from_dict(t.map, t.rules, JSON.parse_string(JSON.stringify(t.to_dict())))
	_check(back.realm_money and back.wages.empire_debt == 8 and back.wages.empire_since == 9, "저장")
	t.day = 10
	t.gold = 0
	t.logistics.set_total("wood", 200)
	t.wages.pending = true
	var wood: int = t.wood
	var food: int = t.food
	var lines: Array[String] = t.wages.settle("empire")
	_check(t.wages.empire_debt == 0 and t.wood == wood - 54 and t.food == food, "이튿날도 못 내면 물건으로 (나무 %d → %d) %s" % [wood, t.wood, lines])
	_check(t.wages.total_debt() == pay, "품삯은 빚으로 (%d)" % pay)
	var u: TerritoryLogic = _land(9, 10)
	u.gold = 12
	u.wages.pending = true
	u.wages.settle("empire")
	_check(u.wages.empire_debt == 0 and u.wages.total_debt() == int(u.wages.dues().wages) - 2, "세금 먼저: 품삯은 남은 금화 2만큼만 나가고 나머지가 밀림 (%d)" % u.wages.total_debt())
	var s: TerritoryLogic = _land(9, 10)
	s.gold = 12
	s.wages.pending = true
	s.wages.settle("squeeze")
	_check(s.wages.empire_debt == 0 and s.wages.total_debt() == 0 and s.gold == 2, "피의 압박: 품삯만 없어지고 세금은 냄")


## 실제 「새 게임 시작」 길 (GameState.start_new_run)에서도 영지 살림이 켜지는가 · 꺼진 채 저장된 런은 불러올 때 바로잡는가
func _new_game() -> void:
	print("[새 게임 시작]")
	var gs: Node = root.get_node("GameState")
	gs.start_new_run(gs.FIELD_PLAN, true)
	var run: RunState = gs.run
	_check(run.oath_story and run.territory.realm_money, "새 이야기: 영지 살림이 켜짐")
	_check(run.territory.audit.taste != AuditLogic.TASTES[AuditLogic.TASTES.size() - 1], "새 이야기: 감찰 취향에 「세금」이 없음 (%s)" % run.territory.audit.taste)
	_check(run.territory.wood == run.territory.rules.oath_start_wood, "새 이야기: 시작 나무 %d" % run.territory.wood)
	var first: Dictionary = run.territory.book.people[0]  # 1일 새벽에는 지난밤이 없음: 밤 근무 · 수면 정산을 안 함
	var fed: int = int(first.satiety)
	var mood: int = run.territory.book.mood(first)
	var dawn: Array[String] = run.territory.start_day()
	_check(not dawn.any(func(l: String) -> bool: return l.contains("바닥에서")) and int(first.satiety) == fed and run.territory.book.mood(first) == mood, "새 이야기 1일 06:00: 지난밤 수면 정산 없음 (포만 %d · 기분 %d 그대로)" % [fed, mood])
	run.territory.realm_money = false  # 고치기 전의 저장
	var back: RunState = RunState.from_dict(run.plan, run.to_dict())
	_check(back.oath_story and back.territory.realm_money, "꺼진 채 저장된 새 이야기: 불러오면 켜짐")
	gs.start_new_run(gs.FIELD_PLAN, false)
	_check(not gs.run.oath_story and not gs.run.territory.realm_money, "옛 새 게임: 꺼진 그대로")
	var old: RunState = RunState.from_dict(gs.run.plan, gs.run.to_dict())
	_check(not old.territory.realm_money, "옛 새 게임 저장: 꺼진 그대로")
	gs.start_oath_trial()
	_check(gs.run.oath_story and gs.run.territory.realm_money, "서약 시험판: 영지 살림이 켜짐")


func _old_rules() -> void:
	print("[옛 새 게임]")
	var t: TerritoryLogic = _land(9, 10, false)
	_check(not t.realm_money and int(t.wages.dues().total) == 0 and t.audit.ledger().any(func(r: Dictionary) -> bool: return r.id == "tax"), "옛 규칙 그대로")


## 갈림길로 나가며 닫은 하루의 보고는 다음 새벽까지 남음 (새벽 소식 · 결산 창 「챙길 일」). 아침 문장은 다시 안 나옴
func _day_report_at_dawn() -> void:
	print("[하루 보고 → 새벽]")
	var run := RunState.new(load("res://data/run/stage1_field.tres"))
	run.rng.seed = 3
	run.oath_story = true
	run.start()
	var t: TerritoryLogic = run.territory
	t.start_day()
	run.leave_by_gate()
	run.end_night_map(run.make_night_map())
	_check(run.day_report.any(func(l: String) -> bool: return l.contains("음식 −")), "1일 밤 뒤 새벽: 하루 보고에 음식 줄 (%d줄)" % run.day_report.size())
	_check(run.day_report.any(func(l: String) -> bool: return l.begins_with(t.secret.gauge_name() + " ") and l.contains("→")), "의심 내역 한 줄도")
	var loaded: RunState = RunState.from_dict(load("res://data/run/stage1_field.tres"), run.to_dict())
	_check(loaded.day_report == run.day_report, "저장 · 불러오기에도 남음")
	var morning: Array[String] = t.start_day()
	_check(not morning.is_empty(), "2일 아침 문장이 있음 (%d줄)" % morning.size())
	run.leave_by_gate()
	_check(not run.day_report.is_empty() and not morning.any(func(l: String) -> bool: return run.day_report.has(l)), "2일 아침 문장은 3일 새벽 보고에 다시 안 나옴")
