extends SceneTree
## 테스트 영지 (C-145): data/run/test_mid_day6.json을 새 런에 채운 뒤 상태 · 저장 · 하루 진행 확인 (화면 없이).
## 실행: Godot_v4.7.2-stable_win64_console.exe --headless --path . --script res://tests/test_test_preset.gd

const PRESET: String = "res://data/run/test_mid_day6.json"
const DAY9: String = "res://data/run/test_mid_day9.json"
const SOLO: String = "res://data/run/test_solo_day1.json"
const PLAN: String = "res://data/run/stage1_field.tres"

var _failures: int = 0


func _initialize() -> void:
	print("[테스트 영지 · 6일 아침 (C-145)]")
	var list: Array[Dictionary] = TestPreset.list()
	_check(list.size() >= 1 and list[0].path == PRESET and String(list[0].title).contains("6일 아침") and (list[0].info as Array).size() == 2,
		"data/run/test_*.json → 메뉴 줄 (%d개, 맨 앞 %s)" % [list.size(), list[0].get("title", "?") if not list.is_empty() else "없음"])
	var run := RunState.new(load(PLAN))
	run.rng.seed = 7
	run.start()
	run.territory.rng.seed = 7
	var warn: Array[String] = TestPreset.apply(run, TestPreset.read(PRESET))
	_check(warn.is_empty(), "프리셋 값이 다 들어감 (경고 %s)" % [warn])
	_check_state(run, "적용 뒤")
	# ⑤ 저장 → 읽기
	var saved: Variant = JSON.parse_string(JSON.stringify(run.to_dict()))
	var loaded: RunState = RunState.from_dict(load(PLAN), saved)
	_check(loaded != null, "to_dict → from_dict")
	if loaded != null:
		_check_state(loaded, "저장 · 읽기 뒤")
	# ⑥ 하루를 돌려도 에러 없음 (06:00 정리 → 하루 닫기)
	var t: TerritoryLogic = run.territory
	t.start_day()
	_check(t.wages.pending and WageLedger.income(t.wages.yesterday) == 58, "6일 06:00: 결산 창이 뜰 차례 · 어제 들어온 돈 58 (C-186)")
	_check(t.shop.market.on() and t.shop.market.wanted.size() == 2 and t.shop.market.offered(), "상점이 있어 시세 · 계약 제안이 바로 보임 (C-187)")
	var report: Array[String] = run.run_day()
	_check(report is Array and t.book.people.size() >= 20, "start_day · run_day() 한 번 (보고 %d줄, 영지민 %d)" % [report.size(), t.book.people.size()])
	_check_solo()
	_check_day9()
	print("\n결과: %s (실패 %d)" % ["통과" if _failures == 0 else "실패", _failures])
	quit(1 if _failures > 0 else 0)


## 1일차 · 혼자 하기: 새 게임 그대로 + 안내 · 연출 없음, 저장해도 남음
func _check_solo() -> void:
	print("[테스트 영지 · 1일차 · 혼자 하기]")
	var run := RunState.new(load(PLAN))
	run.start()
	var fresh: int = run.territory.buildings.size()
	var warn: Array[String] = TestPreset.apply(run, TestPreset.read(SOLO))
	_check(warn.is_empty() and TestPreset.list().any(func(p: Dictionary) -> bool: return p.path == SOLO), "메뉴에 한 줄 · 경고 없음")
	var loaded: RunState = RunState.from_dict(load(PLAN), JSON.parse_string(JSON.stringify(run.to_dict())))
	for r: RunState in [run, loaded]:
		var t: TerritoryLogic = r.territory
		_check(r.territory_day() == 1 and t.minute == 0 and r.prologue and r.opening.active() and t.buildings.size() == fresh and t.book.people.size() == run.territory.book.people.size(),
			"1일 06:00 · 새 게임 영지 그대로 · 서장 퀘스트 진행 중")
		_check(not t.guide_on and t.audit.ledger_told and r.field_flags.has(TestPreset.NO_CUTSCENES), "안내 꺼짐 · 장부 대화 없음 · 연출 없음 표시")
		t.day = 2
		_check(r.cellar_due() and not r.cellar_scene_due(), "2일: 지하실은 연출 없이 열림")
		t.day = 1


## 9일 아침 (C-289): 새 이야기 · 감찰 · 선발대 끝 · 이름 있는 동료 넷이 다 파티에 · 그날 밤 엘린
func _check_day9() -> void:
	print("[테스트 영지 · 9일 아침 (C-289)]")
	var run := RunState.new(load(PLAN))
	run.rng.seed = 7
	run.start()
	run.territory.rng.seed = 7
	var warn: Array[String] = TestPreset.apply(run, TestPreset.read(DAY9))
	_check(warn.is_empty(), "프리셋 값이 다 들어감 (경고 %s)" % [warn])
	var loaded: RunState = RunState.from_dict(load(PLAN), JSON.parse_string(JSON.stringify(run.to_dict())))
	for r: RunState in [run, loaded]:
		var t: TerritoryLogic = r.territory
		print("  — ", "적용 뒤" if r == run else "저장 · 읽기 뒤")
		_check(r.territory_day() == 9 and t.minute == 0 and not r.opening.active() and t.stage == 2, "9일 06:00 · 새 이야기 · 서장 끝 · 영지 2단계")
		_check(r.hunter_list.map(func(h: Dictionary) -> String: return String(h.named)) == ["h_bram", "h_brann", "h_kas", "h_sera"], "동료 = 브람 · 브란 · 카스 · 세라 (이름 없는 동료 없음)")
		_check(r.guild_level() == 3 and r.hunter_slots() == 5 and r.tonight_party().size() == 5, "길드 Lv3 → 넷이 다 파티에 (영주까지 5명)")
		_check(bool(t.audit.result.get("done", false)) and int(t.audit.result.day) == 7 and r.field_flags.get("vanguard") == "held" and r.defense.counter.is_empty(), "7일 감찰 (%s등급) · 8일 선발대 막음" % t.audit.result.get("grade", ""))
		_check(r.rescue_log.oath_rescues(9).map(func(d: RescueData) -> String: return d.id) == ["h_elin"], "9일 밤 구할 사람 = 엘린뿐")
		_check(r.rescue_log.oath_scenes.is_empty() and r.party_notes.is_empty() and t.reasons.relic_queue.is_empty() and r.training.next_skill_pick().is_empty(), "밀린 서약 장면 · 알림 · 유품 · 고르기 없음")
		_check(r.quests.main_stage == 3 and String(r.quests.stage_row(3).title) == "2장 · 꺼지지 않는 등불", "메인 퀘스트 = 3단계 「2장 · 꺼지지 않는 등불」")
		_check(t.gold == 220 and t.blood == 60 and t.suspicion == 25 and t.book.people.size() == 32 and t.book.homeless().is_empty(), "금화 220 · 피 60 · 의심 25 · 영지민 32 · 노숙 0")


func _check_state(run: RunState, when: String) -> void:
	var t: TerritoryLogic = run.territory
	print("  — ", when)
	# ① 날 · 서장 · 안내
	_check(run.territory_day() == 6 and t.day == 6 and t.minute == 0 and not run.prologue and not run.opening.active() and not t.guide_on and not t.first_days
		and run.night_done and not run.dawn_pending, "6일 06:00 · 서장 끝 · 안내 꺼짐 · 처음 3일 잠금 풀림 (영지 날 %d)" % run.territory_day())
	# ② 건물 · 영지민 · 동료 · 관리인
	var built: int = t.buildings.filter(func(b: Dictionary) -> bool: return int(b.days_left) == 0).size()
	var sites: Array[Dictionary] = t.buildings.filter(func(b: Dictionary) -> bool: return int(b.days_left) > 0)
	_check(built == 34 and sites.size() == 1 and String(sites[0].id) == "house" and absf(t.build_progress(sites[0]) - 0.5) < 0.01,
		"완공 34채 + 짓는 중 오두막 1 (50%%) (완공 %d · 현장 %d)" % [built, sites.size()])
	_check(_level_of(t, "carpenter") == 2 and _level_of(t, "storehouse") == 2 and _level_of(t, "hunters_guild") == 2 and _level_of(t, "hunters_quarters") == 0,
		"건축소 · 창고 · 길드 Lv2 · 사냥꾼 숙소 없음")
	_check(t.book.people.size() == 28 and t.book.homeless().size() == 2, "영지민 28 · 노숙 2 (%d · %d)" % [t.book.people.size(), t.book.homeless().size()])
	_check(run.hunter_list.size() == 3 and run.sup_list.size() == 2 and run.hunter_slots() == 3 and run.hunter_cap() == 5,
		"모험가 3 · 관리인 2 · 파티 칸 3 (길드 Lv2, C-168) · 둘 수 있는 수 5 (%d · %d · %d · %d)" % [run.hunter_list.size(), run.sup_list.size(), run.hunter_slots(), run.hunter_cap()])
	var bram: String = run.opening.bram_id()
	_check(bram != "" and int(run.levels.get(bram, 0)) == 5 and run.opening.bram == "joined", "브람 Lv5 · 숙소에 입주 (%s)" % bram)
	var supervised: int = t.buildings.filter(func(b: Dictionary) -> bool: return String(b.assigned) != "").size()
	_check(supervised == 2, "관리인 2명이 벌목장 · 농장을 감독 (%d)" % supervised)
	run.sync_companions_to_territory()  # 저장을 읽은 뒤엔 영지 화면이 부름
	var wage: int = 0  # 칸이 있는 사람마다 ★ 값 (C-317)
	var seated: Array[Dictionary] = t.book.people.filter(func(p: Dictionary) -> bool: return int(p.work_pref) != 0)
	for p in seated:
		wage += [1, 2, 4, 6, 8][clampi(ResidentBook.top_star(p), 1, 5) - 1]
	_check(t.wages.started() and wage > 0 and t.wages.paid_people().size() == seated.size() and int(t.wages.dues().wages) == wage and int(t.wages.dues().sups) == 6 and int(t.wages.dues().upkeep) == 6,
		"일하는 영지민 모두 ★마다 품삯 (C-317) · 관리인 ★2 · ★1 (−6) · 제련소 · 여관 2채 유지비 (−6) (C-186: %s)" % [t.wages.dues()])
	# 지하 연구실 (C-154)
	_check(t.research.open and t.research.level == 1 and t.research.done.has("care") and t.research.done.size() == 9 and t.amount_of("beast_sinew") == 5 and t.amount_of("ore_husk") == 5,
		"지하실 열림 · 농사 · 목공 · 가마 · 셈 · 돌봄 끝 · 흔한 재료 각 5 (C-154, %s · 힘줄 %d · 껍질 %d)" % [t.research.done.keys(), t.amount_of("beast_sinew"), t.amount_of("ore_husk")])
	# ③ 영주
	_check(int(run.levels.get("lord", 0)) == 6 and run.training.next_skill_pick().is_empty() and run.training.lord_known().size() >= 6, "영주 Lv6 · 고를 레벨업 스킬 0 (아는 스킬 %d)" % run.training.lord_known().size())
	var weapon: Dictionary = run.gear_rack.equipped_gear("lord", "weapon")
	var trinket: Dictionary = run.gear_rack.equipped_gear("lord", "accessory")
	_check(not weapon.is_empty() and int(weapon.plus) == 1 and String(trinket.get("id", "")) == "ashen_fang_tooth", "무기 +1 · 장신구 송곳니 이빨")
	_check(run.spoils.edict_set.battle == ["sharp_fangs"] and run.spoils.edict_set.home == ["stone_roads"] and run.spoils.edict_set.drawer.size() == 1, "칙령 2장 장착 · 서랍 1장")
	# ④ 자원
	var over: Array[String] = []
	for key: String in Logistics.STORED:
		var cap: int = t.logistics.capacity(key)
		if cap >= 0 and t.logistics.stock(key) > cap:
			over.append(key)
	_check(over.is_empty() and t.blood <= t.blood_cap() and t.gold == 150 and t.blood == 45 and t.wood == 60 and t.suspicion == 20,
		"자원이 상한 안 · 금화 150 · 피 45 · 나무 60 · 의심 20 (넘침 %s)" % [over])
	# 밤의 땅 · 감찰
	_check(run.field_flags.has("seen:w_t5") and run.field_flags.has("seen:e_t3") and not run.field_flags.has("seen:e_t4") and run.field_flags.has("slain:w_t5"), "서 1~5칸 · 동 1~3칸 밝힘 · 서 경계 강적 처치")
	_check(t.audit.studied.size() == 2 and t.audit.envoy_choice == "polite" and not t.audit.tax_paid, "에버른 가 공부 2/3 · 남작의 사자 정중히 · 세금 안 냄")


func _level_of(t: TerritoryLogic, id: String) -> int:
	for b: Dictionary in t.buildings:
		if String(b.id) == id and int(b.days_left) == 0:
			return int(b.get("level", 1))
	return 0


func _check(cond: bool, label: String) -> void:
	if cond:
		print("  ok   ", label)
	else:
		_failures += 1
		print("  FAIL ", label)
