extends SceneTree
## 서장 전투 4를 새 전투로 (C-203 6-1): 무대 · 배율이 실리는지 · 영주 혼자인 전투도 적이 덤비는지 · 동료 HP 바닥 · 브람 구출 시작 ·
## 지닌 피 3 · 「낚아채기만」 100판 100% (확정 파일의 확인 기준). 숫자 표도 같이 찍음.
## 실행: Godot_v4.7.2-stable_win64_console.exe --headless --path . --script res://tests/test_dark_prologue.gd  (-- runs=20 으로 줄일 수 있음)

const E := BattleUnit.Team.ENEMY
var RUNS: int = 100
var _failures: int = 0
## [자리, 이름, 가르치는 것]
const BATTLES: Array = [["w_t1", "1 굶주린 늑대 2", "낚아채기 · 재사용 1.5초 · 피가 참"], ["w_t2", "2 늑대 우두머리", "불빛 안은 드러나 맞음 → 나올 때를 기다림"],
	["w_t4", "3 몰린 사냥꾼 (늑대 3 · + 브람)", "동료는 알아서 싸움 · 속삭임 · 박쥐 장막"], ["w_t5", "4 잿빛 송곳니 (+ 브람)", "달빛과 구름 그림자 · 덫"]]


func _init() -> void:
	RunState.default_story = false  # 옛 이야기의 규칙을 검사함 (새 이야기로 옮기면 이 줄을 지움)
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("runs="):
			RUNS = int(arg.get_slice("=", 1))
	print("[스위치 · 데이터]")
	var rules: DarkRules = DarkBattleLogic.load_rules()
	for site: String in rules.prologue_stages:
		_check(DarkStageData.find(String(rules.prologue_stages[site])) != null and (rules.prologue_mult.get(site, []) as Array).size() == 2, "%s: 무대 %s · 배율 %s" % [site, String(rules.prologue_stages[site]), str(rules.prologue_mult.get(site, []))])
	for id: String in ["tutorial_1", "tutorial_2", "tutorial_3", "tutorial_4"]:
		_check(String(rules.prologue_lines.get(id, "")) != "", "안내 문장 %s" % id)
	print("[안내 없이 보이는 스킬이 없음 (C-263)]")
	var skill_run: RunState = _prologue_run()
	_check(skill_run.grant_first_card() and skill_run.lord_equipped() == (["dh_veil", "dh_whisper", "dh_bless"] as Array[String]), "속삭임은 2번 칸 (%s)" % str(skill_run.lord_equipped()))
	for id: String in rules.prologue_skills_shown[3]:
		_check(String(rules.prologue_lines["tutorial_3"]).contains("{%s}" % id), "전투 3에 보이는 %s = 안내 문장에 있음" % id)
	_check(String(rules.prologue_lines["tutorial_4"]).contains("{dh_bless}"), "피의 가호는 전투 4 안내에서 소개")
	print("[서장 밤: 요청 → 전투]")
	var run: RunState = _prologue_run()
	_check(run.carried_blood == rules.prologue_carry and run.carried_tonight, "서장 밤은 지닌 피 %d을 챙긴 채 시작 (출발 준비 없이)" % rules.prologue_carry)
	var night: NightMapLogic = run.make_night_map()
	_check(night.west_only and night.dark_kind(night.pin_at("w_t1")) == "prologue", "서장 밤 핀의 전투 종류 = prologue")
	var asks: Array[Dictionary] = []
	night.battle_requested.connect(func(r: Dictionary) -> void: asks.append(r))
	night.move_to("w_t1")
	if asks.is_empty():
		night.act("fight")
	_check(not asks.is_empty() and String(asks[0].get("dark_kind", "")) == "prologue" and String(asks[0].get("dark_stage", "")) == "pro_wolves", "서 1칸 늑대: 새 전투 요청 · 무대 pro_wolves")
	if not asks.is_empty():
		var enc: EncounterData = run.night_encounter(asks[0])
		var logic: DarkBattleLogic = run.dark_battle(enc, 1)
		_check(enc.stage == "pro_wolves" and enc.no_enrage and is_equal_approx(enc.enemy_hp_mult, float(rules.prologue_mult["w_t1"][0])) and logic.kind == "prologue" and logic.lesson == "tutorial_1",
				"전투 데이터: 무대 · 새벽빛 없음 · 서장 배율 · 안내 번호 tutorial_1")
		_check(logic.stage_units.filter(func(u: DarkUnit) -> bool: return u.is_ally()).is_empty() and logic.carried_blood == rules.prologue_carry, "영주 혼자 · 지닌 피 3")
		logic.start()
		_check(logic.lord_hunted(), "처음부터 영주 혼자인 전투도 적이 영주에게 덤비는 상태")
		var wolf: DarkUnit = logic.stage_units.filter(func(u: DarkUnit) -> bool: return u.team == E)[0]
		var d0: float = wolf.pos.distance_to(logic.lord_place())
		logic.run_for(logic.unnoticed_seconds() + 3.0)
		_check(wolf.pos.distance_to(logic.lord_place()) < d0 - 30.0, "알아챈 늑대가 영주 자리로 다가옴 (%.0f → %.0f)" % [d0, wolf.pos.distance_to(logic.lord_place())])
	print("[영주 혼자인 전투: 적 종류마다 영주를 공격하나 (사용자 2026-12-23)]")
	var idle: PackedStringArray = []
	var kinds: int = 0
	for file_name in DirAccess.get_files_at("res://data/enemies"):
		var foe: UnitData = load("res://data/enemies/" + file_name.trim_suffix(".remap")) as UnitData
		if foe == null or foe.light_role in ["coward", "tracker", "priest", "turret"]:  # 원래 안 싸우는 역할: 도망꾼 · 추적자 · 사제 · 포탑
			continue
		kinds += 1
		var alone: EncounterData = (load("res://tests/fixtures/dark_east_camp.tres") as EncounterData).duplicate()
		alone.party = alone.party.slice(0, 1)
		var pair: Array[UnitData] = [foe, foe]
		alone.enemies = pair
		var fight := DarkBattleLogic.from_encounter(alone, null)
		fight.rng.seed = 1
		fight.run_for(8.0)
		if fight.lord_hits == 0:
			idle.append(foe.id)
	_check(kinds > 30 and idle.is_empty(), "싸우는 적 %d종 모두 8초 안에 영주를 침 %s" % [kinds, idle])
	print("[늑대 우두머리: 영주를 문다 (사용자 2026-12-23)]")
	var bite := DarkBattleLogic.from_encounter(_encounter(_prologue_run(), 1), null)
	bite.rng.seed = 5
	bite.start()
	var alpha: DarkUnit = bite.stage_units[0]
	var lord: BattleUnit = bite.get_lord()
	_check(bite.lord_solo() and bite.unit_lit(alpha) and bite.attackers_for(alpha).has(alpha), "영주 혼자: 불빛 안에서 낚아채인 우두머리도 때릴 적에 들어감 (미리보기 「때릴 적 1명」)")
	bite.snatch(alpha)
	bite.run_for(bite.dark.lit_penalty_delay + 0.3)
	_check(bite.lord_hits >= 1 and lord.hp <= lord.data.max_hp - 5, "불빛 안에서 낚아채면 바로 물림 (영주 HP %d → %d)" % [lord.data.max_hp, lord.hp])
	var wait := DarkBattleLogic.from_encounter(_encounter(_prologue_run(), 1), null)
	wait.rng.seed = 5
	wait.run_for(20.0)
	_check(wait.lord_hits >= 2, "가만히 있어도 영주 자리로 와서 묾 (20초에 %d번)" % wait.lord_hits)
	var spam_wins: int = 0
	for seed_value in range(1, 21):
		var spam := DarkBattleLogic.from_encounter(_encounter(_prologue_run(), 1), null)
		spam.rng.seed = seed_value
		while not spam.is_over() and spam.time < 120.0:
			spam.step()
			if spam.stage_units[0].on_stage():
				spam.snatch(spam.stage_units[0])
		spam_wins += 1 if spam.get_result() == BattleOutcome.Result.VICTORY else 0
	_check(spam_wins == 20, "불빛을 가리지 않고 낚아채기만 눌러도 이김 (서장은 지는 일 없음, %d / 20판)" % spam_wins)
	print("[몰린 사냥꾼: 브람 (손님) · HP 바닥]")
	var enc3: EncounterData = _encounter(_prologue_run(), 2)
	var rescue := DarkBattleLogic.from_encounter(enc3, null)
	var bram: DarkUnit = null
	for u in rescue.stage_units:
		if u.is_ally():
			bram = u
	_check(bram != null and bram.data.id == RunState.GUEST_ID and rescue.cornered == bram and bram.hp == bram.data.max_hp - roundi(bram.data.max_hp * rules.prologue_bram_bite), "브람이 손님 아군으로 · 한 입 물린 HP 70%로 시작")
	rescue.start()
	_check(bram.pos.distance_to(rescue.fires[0].pos) < float(rescue.fires[0].radius), "브람은 불 곁에 몰린 채 시작")
	rescue._damage(bram, 99999, null, {})
	_check(bram.hp == 1 and bram.on_stage() and not rescue.lord_hunted(), "서장: 동료 HP는 1 아래로 안 내려감 (쓰러지지 않음)")
	_check(bram.talent == "trap", "브람의 재주 = 덫 놓기")
	print("[「낚아채기만」 %d판 (목표 100%%)]" % RUNS)
	print("  전투                                  무대          적                         승률   한 판    끝 영주 HP  가르치는 것")
	for i in BATTLES.size():
		var wins: int = 0
		var seconds: float = 0.0
		var lord_hp: float = 0.0
		var stage_id: String = ""
		var foes: String = ""
		for seed_value in range(1, RUNS + 1):
			var enc: EncounterData = _encounter(_prologue_run(), i)
			var logic := DarkBattleLogic.from_encounter(enc, null)
			logic.rng.seed = seed_value
			logic.ai_policy = DarkTypes.Policy.SNATCH_ONLY
			logic.run_to_end(600.0)
			wins += 1 if logic.get_result() == BattleOutcome.Result.VICTORY else 0
			seconds += logic.time
			lord_hp += logic.get_lord().hp_ratio() * 100.0
			stage_id = logic.stage.id
			foes = "|".join(PackedStringArray(enc.enemies.map(func(e: UnitData) -> String: return e.id)))
		print("  %-34s  %-12s  %-24s  %3d%%  %5.1f초   %3.0f%%       %s" % [String(BATTLES[i][1]), stage_id, foes, wins * 100 / RUNS, seconds / RUNS, lord_hp / RUNS, String(BATTLES[i][2])])
		_check(wins == RUNS, "전투 %d: 「낚아채기만」 %d / %d판 승리" % [i + 1, wins, RUNS])
	print("")
	print("실패 %d개" % _failures if _failures > 0 else "모두 통과")
	quit(1 if _failures > 0 else 0)


func _check(cond: bool, label: String) -> void:
	if cond:
		print("  ok   ", label)
	else:
		_failures += 1
		print("  FAIL ", label)


func _prologue_run() -> RunState:
	var run := RunState.new(load("res://data/run/stage1_field.tres"))
	run.rng.seed = 3
	run.start()
	run.leave_territory()
	run.depart()
	return run


## 서장 전투 i (0 ~ 3)의 전투 데이터: 지도의 서장 핀 그대로 (적 · 레벨) + 새 전투 무대 · 배율. 3 = 손님 브람, 4 = 동행 브람
func _encounter(run: RunState, i: int) -> EncounterData:
	var map: NightMapData = load("res://data/field/maps/frontier.tres")
	var rules: DarkRules = DarkBattleLogic.load_rules()
	var site: String = String(BATTLES[i][0])
	var group: String = ""
	var level: int = 1
	var extra: Dictionary = {}
	if site == "w_t5":
		group = String(map.strong.w_t5.group)
		level = int(map.strong.w_t5.level)
		run.add_hunter(OpeningQuest.BRAM_STAR, OpeningQuest.BRAM_JOB, OpeningQuest.BRAM_NAME, OpeningQuest.BRAM)
		run.levels["lord"] = 2
	else:
		for entry: Dictionary in map.tutorial[1]:
			if String(entry.site) == site:
				group = String(entry.battles[0])
				level = int(entry.get("level", 1))
				if entry.has("guest"):
					extra = {"guest": String(entry.guest), "intro": String(entry.get("intro", ""))}
	var request: Dictionary = {"enemies": Array(group.split("|")), "enemy_level": level, "initiative": EncounterData.Initiative.PLAYER_FIRST, "dark_kind": "prologue",
		"dark_stage": String(rules.prologue_stages[site]), "dark_mult": rules.prologue_mult[site], "lesson": i + 1}
	request.merge(extra)
	var enc: EncounterData = run.night_encounter(request)
	if site == "w_t4" or site == "w_t5":  # 전투 2를 이긴 뒤: 속삭임을 가짐
		run.grant_first_card()
		enc = run.night_encounter(request)
	return enc
