class_name NightDefense
extends RefCounted
## 영주 집 앞 방어전 (C-050 · C-119): 교단의 진격 · 반격 · 남작 선발대. 준비 → 웨이브 → 결과. RunState가 하나 들고 있음 (run.defense).
## 교단의 진격 (C-050): {done_days: 강제 판을 치른 날, active, wave, held, prep, forced, waves, skipped}
var hunters: Dictionary = {}
## 예고된 반격 방어전 (C-119): {day, realm, finale (결전 패배 뒤 = 지면 게임 오버)} · 사신이 다녀간 영지 ("paid:<영지>" = 통행료 냄)
var counter: Dictionary = {}

var _run: WeakRef


func _init(run: RunState) -> void:
	_run = weakref(run)


func _r() -> RunState:
	return _run.get_ref() as RunState


## 오늘 해 질 녘에 성으로 군대가 오나 (의심 100 = 교단의 진격 · 반격 방어전 · 18:00에 정해 둔 밤)
func hunters_due() -> bool:
	var run: RunState = _r()
	return run.territory != null and not bool(hunters.get("active", false)) and not bool(hunters.get("skipped", false)) and (run.territory.secret.hunters_tonight or counter_due() or hunters.has("held_day"))


## 오늘 밤이 반격 방어전인가 (C-119: 영지 분노 100 또는 결전 패배 → 2일 뒤 밤)
func counter_due() -> bool:
	var run: RunState = _r()
	return run.territory != null and not counter.is_empty() and int(counter.day) <= run.next_night_day()


## 오늘 밤 오는 것이 반격군인가 (교단의 진격과 겹치면 교단이 먼저, 반격은 다음 밤)
func counter_tonight() -> bool:
	var run: RunState = _r()
	return counter_due() and not run.territory.secret.hunters_tonight


## 화면 위 한 줄: 「○○ 진격까지 n일」 ("" = 없음)
func counter_text() -> String:
	var run: RunState = _r()
	if counter.is_empty():
		return ""
	if bool(counter.get("reveal", false)):
		return String(Act2Plan.REVEAL.tonight)
	var army: String = String((((load(RunState.FRONTIER_MAP) as NightMapData).finale as Dictionary).get(String(counter.realm), {}) as Dictionary).get("army", "이웃 군대"))
	if vanguard_tonight() and not run.territory.secret.hunters_tonight:
		return "오늘 밤 남작의 선발대가 옵니다"
	var days: int = int(counter.day) - run.next_night_day()
	if days > 0 and String(counter.realm) == "east" and run.baron_front.baron_text() != "":  # 결전 패배 뒤 남작군 (C-134): 날 대신 칸
		return run.baron_front.baron_text()
	return "오늘 밤 %s이 옵니다" % army if days <= 0 else "%s 진격까지 %d일" % [army, days]


## 오늘 밤 걸린 것이 남작의 선발대인가 (C-260, 새 이야기 8일): 두 웨이브 · 문에 둘이 닿으면 짐 · 지면 1막 끝
func vanguard_tonight() -> bool:
	return counter_due() and bool(counter.get("vanguard", false))


## 방어전의 웨이브 수 (출발 준비 화면이 씀)
func defense_wave_count() -> int:
	return BaronRules.kept().vanguard_waves.size() if counter_tonight() and vanguard_tonight() else 3


## C-068: 18:00 영지에서 사냥꾼의 밤으로 정함 → 하루를 닫아 날이 넘어가도 출발 준비 화면에서 이 밤으로
func hold_hunters() -> void:
	var run: RunState = _r()
	hunters["held_day"] = run.territory.day


## 사냥꾼의 밤이 걸린 영지 날 (18:00에 정해 뒀으면 그날)
func _hunters_day() -> int:
	var run: RunState = _r()
	return int(hunters.get("held_day", run.territory.day if run.territory != null else -1))


## 준비 비용을 못 내면 이유 ("" = 가능): barrier 피 20 · donation 금화 100 · hide (다음 날 일 쉼)
func hunters_prep_block(key: String) -> String:
	var run: RunState = _r()
	var r: TerritoryRules = run.territory_rules()
	if key == "trap" and free_trap():
		return ""
	match key:
		"barrier":
			return "" if run.territory.blood >= r.hunters_barrier_blood else "피 %d 필요" % r.hunters_barrier_blood
		"donation":
			if bool(counter.get("reveal", false)):
				return "기사단에는 안 통함"
			return "" if run.territory.gold >= r.hunters_donation_gold else "금화 %d 필요" % r.hunters_donation_gold
		"trap":
			return "" if run.territory.plank >= r.hunters_trap_plank and run.territory.steel >= r.hunters_trap_iron else "판자 %d · 강철 %d 필요" % [r.hunters_trap_plank, r.hunters_trap_iron]
		"call_all":
			return "" if not _reserve_companions().is_empty() else "부를 동료가 없음"
	return ""


## 방어 시설을 말하는 글 (C-305): 손볼 시설이 있을 때만
func defense_hint(text: String) -> String:
	var run: RunState = _r()
	return text if run.territory != null and run.territory.defense_ready() else ""


## 해 질 녘 한 줄 (C-057): 방어선 안 시설 · 예비 · 민병 · 밀고자
func defense_summary() -> String:
	var run: RunState = _r()
	var counts: Dictionary = run.territory.defense_counts()
	var names: Dictionary = {"gate": "바리케이드"}
	var parts: PackedStringArray = []
	for key: String in names:
		if int(counts.get(key, 0)) > 0:
			parts.append("%s %d" % [names[key], int(counts[key])])
	var text: String = "방어선 (영주 집 반경 %d칸): %s" % [roundi(run.territory.rules.defense_radius), " · ".join(parts) if not parts.is_empty() else "시설 없음"]
	text += " · 예비 칸 %d" % _reserve_companions().size()
	var militia: int = run.territory.secret.militia_count()
	if militia > 0:
		text += " · %s 민병 %d" % [run.territory.secret.scale_name(), militia]
	if run.territory.secret.informant_at_gate():
		text += " · ⚠ %s: 밀고자가 문을 열 것 (1웨이브 적 +1)" % run.territory.secret.scale_name()
	return text


## 파티 밖에서 예비 칸으로 부를 수 있는 동료 (합류 · 부상 없음 · 피로 80 아래)
func _reserve_companions() -> Array[String]:
	var run: RunState = _r()
	var party: Array[String] = run.tonight_party_ids()
	var list: Array[String] = []
	for unit_id: String in run.recruited:
		if not party.has(unit_id) and not run.injured.has(unit_id) and not run.too_tired(unit_id) and Units.exists(unit_id):
			list.append(unit_id)
	return list


## 2막에서 부인한 밤: 에버른이 번 시간에 함정을 값 없이 깖 (첫 웨이브도 약해짐)
func free_trap() -> bool:
	return bool(counter.get("reveal", false)) and String(_r().field_flags.get(Flags.ACT2_REVEAL, "")) == "denied"


## [성을 지킨다]: 준비 비용을 내고 3웨이브 방어 시작. 식사 · HP 가득 · 사냥 없음
func start_hunters(prep: Dictionary) -> void:
	var run: RunState = _r()
	var r: TerritoryRules = run.territory_rules()
	var paid: Dictionary = {}
	for key: String in ["barrier", "donation", "hide", "trap", "call_all"]:
		if bool(prep.get(key, false)) and hunters_prep_block(key) == "":
			paid[key] = true
	if paid.has("barrier"):
		run.territory.blood -= r.hunters_barrier_blood
	if paid.has("hide"):  # 다음 날 모든 영지민 일 쉼 (숨어 있음)
		run.territory.holiday_day = run.territory.day + 1
	if paid.has("donation"):
		run.territory.gold -= r.hunters_donation_gold
	if paid.has("trap") and not free_trap():
		run.territory.plank -= r.hunters_trap_plank
		run.territory.steel -= r.hunters_trap_iron
	var reserves: Array[String] = []
	if paid.has("call_all"):  # 동료 모두 부르기: 감독을 멈추고 예비 칸으로 (C-057)
		reserves = _reserve_companions()
		for unit_id in reserves:
			Foremen.unassign(run.territory, unit_id)
	for i in run.territory.secret.militia_count():  # 통치 저울 자애의 길 2칸 · 성녀 영주 3칸, 「경애」 영지민 수까지 (예비 뒤, C-157 · C-158)
		reserves.append("militia")
	run.apply_duties()
	var defense: Dictionary = run.territory.defense_counts()
	if int(defense.get("gate", 0)) > 0:
		paid["gate"] = int(defense.get("gate_lv", 1))  # 바리케이드 레벨만큼의 웨이브에서 적 −1 (C-191)
	if run.territory.secret.informant_at_gate():  # 공포의 길 이하: 밀고자가 문을 엶 → 1웨이브 적 +1
		paid["informant"] = true
	if run.territory.masterwork_of("fishing_hut") >= 1.0:  # 늑대인간 어부 (C-054): 1웨이브 적 −1
		paid["lodge_master"] = true
	run.dinner()
	run.departed = true
	run.hp.clear()  # 영주는 HP 가득 (그 밤의 굶주림 벌은 그대로). 다친 동료는 그때까지 찬 HP로
	run.beds.leave()
	run.injured.clear()
	run.carry_injuries()
	run.take_carry()  # 새 전투: 출발 준비에서 고른 만큼 지닌 피를 챙김 (끝나면 남은 것은 창고로)
	hunters = {"active": true, "wave": 0, "held": 0, "prep": paid, "defense": defense, "reserves": reserves, "day": _hunters_day(),
		"waves": HuntersLogic.waves(r, run.territory.stage, run.territory.secret.hunters_count, paid)}
	if counter_tonight():  # 반격 방어전 (C-119): 그 영지 군대 3웨이브 (교단의 진격 화면을 씀)
		hunters["counter"] = String(counter.realm)
		hunters["waves"] = _counter_waves()
		if bool(counter.get("reveal", false)):
			hunters["reveal"] = true
		if vanguard_tonight():
			hunters["vanguard"] = true
			if run.field_flags.has(Flags.AUDIT7 + "powder"):  # 7일 밤 마차 바닥의 화약 자국 (C-260): 길목을 알고 덫을 미리 깖
				paid["trap"] = true


func defense_title() -> String:
	if bool(hunters.get("vanguard", false)):
		return "남작의 선발대"
	if bool(hunters.get("reveal", false)):
		return String(Act2Plan.REVEAL.title)
	return "반격 방어전" if hunters.has("counter") else "교단의 진격"


## 웨이브의 전투 (기본: 지금 웨이브). 전투 화면은 지금 웨이브로 시작하고 남은 웨이브를 이어 붙인다 (C-051 10장)
func hunters_encounter(wave: int = -1) -> EncounterData:
	var run: RunState = _r()
	var index: int = int(hunters.wave) if wave < 0 else wave
	var w: Dictionary = hunters.waves[index]
	var enemies: Array = w.enemies
	var encounter: EncounterData = run.make_field_encounter(enemies, int(w.level), EncounterData.Initiative.PLAYER_FIRST)
	encounter.title = "%d일 밤 · %s (%d / %d웨이브)" % [run.current_day(), defense_title(), index + 1, (hunters.waves as Array).size()]
	var kind: String = "counter" if hunters.has("counter") else "crusade"
	var dark_rules: DarkRules = DarkRules.kept()  # 성 앞 방어를 새 전투로 (C-203 6-3): 영주 집 앞마당 · 새벽빛 없음 · 방어전 적 배율
	encounter.dark_kind = kind
	encounter.stage = "crusade_yard"
	encounter.no_enrage = true
	encounter.enemy_hp_mult = dark_rules.counter_hp_mult if kind == "counter" else dark_rules.crusade_hp_mult
	encounter.enemy_atk_mult = dark_rules.counter_atk_mult if kind == "counter" else dark_rules.crusade_atk_mult
	if bool(hunters.get("vanguard", false)):
		encounter.enemy_hp_mult = BaronRules.kept().vanguard_mult[0] * ErrandEffects.soften(run.field_flags, "vanguard")
		encounter.enemy_atk_mult = BaronRules.kept().vanguard_mult[1]
	if bool(hunters.get("reveal", false)):
		encounter.enemy_hp_mult = float(Act2Plan.REVEAL.mult[0])
		encounter.enemy_atk_mult = float(Act2Plan.REVEAL.mult[1])
	if run.in_act2():
		encounter.hands = PackedStringArray(Act2Plan.hands(run.field_flags)) + run.still_hand()
	encounter.gimmicks = true
	encounter.carried_blood = run.carried_blood
	var full: Array[UnitData] = []  # 웨이브의 적은 옛 다섯 칸에 안 묶임
	for enemy_id in enemies:
		full.append(load("res://data/enemies/%s.tres" % String(enemy_id)))
	encounter.enemies = full
	run.dark_items(encounter)
	return encounter


## 성 앞 방어 (교단의 진격 · 반격 방어전)의 새 전투 (C-203 6-3): 지금 웨이브로 시작 + 남은 웨이브 · 방어 시설 · 함정 · 예비 칸
func dark_defense(encounter: EncounterData, seed: int = -1) -> DarkBattleLogic:
	var run: RunState = _r()
	var logic: DarkBattleLogic = run.dark_battle(encounter, seed)
	var more: Array = []
	for i in range(int(hunters.wave) + 1, (hunters.waves as Array).size()):
		var next: EncounterData = hunters_encounter(i)
		var list: Array[UnitData] = []
		for base in next.enemies:
			list.append(BattleOutcome.prologue_scale(DarkBattleLogic.scale_enemy_dark(base, next.enemy_level, logic.dark), next.enemy_hp_mult, next.enemy_atk_mult))
		more.append(list)
	var defense: Dictionary = (hunters.get("defense", {}) as Dictionary).duplicate()
	if bool((hunters.get("prep", {}) as Dictionary).get("trap", false)):
		defense["trap"] = true
	var extra: Array[UnitData] = []
	for unit_id: String in hunters.get("reserves", []):  # 예비 칸 → 민병 (C-057)
		if Units.exists(unit_id):
			var base_unit: UnitData = Units.of(unit_id)
			extra.append(base_unit.at_level(run.levels.get(unit_id, 1)) if unit_id != "militia" else base_unit)
	logic.setup_defense(defense, more, extra)
	logic.wave_offset = int(hunters.wave)
	logic.door_most = BaronRules.kept().vanguard_door if bool(hunters.get("vanguard", false)) else 0
	return logic


## 웨이브 전투가 끝남: 이기면 다음 웨이브. 남은 웨이브가 있으면 true
func hunters_battle_done(result: BattleOutcome.Result) -> bool:
	if result == BattleOutcome.Result.VICTORY:
		hunters.held = int(hunters.held) + 1
		hunters.wave = int(hunters.wave) + 1
		return int(hunters.wave) < (hunters.waves as Array).size()
	return false


## 교단의 진격 · 반격 방어전 끝: 결과 적용 → 남은 밤 빨리 감기 → 새벽 (귀환 보상 없음). 새벽 소식 문장.
## 교단의 진격을 다 못 막으면 「들킨 영주」로 1막 끝 (C-119)
func finish_hunters() -> Array[String]:
	var run: RunState = _r()
	var lines: Array[String] = []
	var gained: Dictionary = {}
	var held: int = int(hunters.get("held", 0))
	if hunters.has("counter"):
		lines = finish_counter(held, hunters.get("prep", {}))
	else:
		var res: Dictionary = HuntersLogic.apply_result(run.territory, held, hunters.get("prep", {}))
		run.pending_hp_penalty += int(res.lord_hp_penalty)
		lines.assign(res.lines)
		gained = {"blood": int(res.blood)}
		if held < 3:
			run.act_over = "exposed"
			lines.append("심판관들이 영주 집 문을 부쉈습니다. 다정한 영주의 정체가 드러났습니다.")
	run.beds.come_home()  # 싸운 동료는 남은 HP 그대로
	lines.append_array(run.beds.dawn())
	run.return_carry(false)  # 방어전에 챙겼던 지닌 피의 남은 것은 창고로
	run.baron_front.baron_dawn(run.current_day() + 1, false, lines)  # 방어전 밤 = 넓힌 일 없음 (C-134, 반격을 막았으면 출발 칸에서 멈춤)
	if run.territory != null and not run.baron_front.baron_flag.is_empty():  # C-138
		run.territory.reasons.baron_seen = true
	if run.territory != null and run.territory.audit.trap == "" and run.current_day() == run.territory.rules.audit_trap_day:  # C-137
		run.trap_dawn(false, lines)
	run.rescue_log.open_rescues(run.current_day())  # 방어전 밤도 하룻밤으로 셈 (C-259)
	run.rescue_log.rescue_dawn(run.current_day() + 1, lines)
	run.rescue_log.rescue_rumors(run.current_day() + 1, lines)
	Act2Plan.dawn(run, lines)
	hunters = {}
	run.night_done = true
	run.departed = true
	run.spoils.picks_left = 0
	run.last_night = {"rested": false, "hunters": true, "gained": gained, "dawn_loss": false, "prisoners": run.jail_captives(), "notes": lines, "joined": [], "night_work": run.night_work()}
	run.dawn_pending = true
	return lines


## [사냥을 나간다]: 영지는 무방비 → 귀환할 때 0웨이브 결과 (end_night_map)
func skip_hunters() -> void:
	hunters = {"skipped": true, "day": _hunters_day()}
	if counter_tonight():
		hunters["counter"] = String(counter.realm)


## 반격 방어전의 웨이브 (C-119): 그 영지 군대 — 결전 패배 뒤면 성벽 · 안뜰 · 영주가 직접, 분노 100이면 성벽 · 안뜰 · 성벽 (레벨 −2)
func _counter_waves() -> Array[Dictionary]:
	var run: RunState = _r()
	if bool(counter.get("vanguard", false)):
		return BaronPlan.vanguard_waves(run)
	if bool(counter.get("reveal", false)):
		return Act2Plan.reveal_waves(hunters.get("prep", {}), free_trap(), String(run.field_flags.get(Flags.ACT2_REVEAL, "")) == "mirror")
	var fin: Dictionary = (load(RunState.FRONTIER_MAP) as NightMapData).finale.get(String(counter.realm), {})
	var battles: Array = fin.get("battles", [])
	var boss: bool = bool(counter.get("finale", false))
	var level: int = int(fin.get("level", 12)) - (0 if boss else 2)
	var waves: Array[Dictionary] = []
	for i: int in [0, 1, 2 if boss else 0]:
		var enemies: Array[String] = []
		enemies.assign(String(battles[i]).split("|", false) if i < battles.size() else PackedStringArray(["vigilante", "vigilante"]))
		waves.append({"enemies": enemies, "level": level})
	return waves


## 반격 방어전 결과 (C-119): 다 막으면 분노 0 · 전리품. 못 막으면 건물 · 영지민 피해 + 그 영지 포탈 닫힘 — 결전 패배 뒤의 반격이면 1막 끝 (게임 오버)
func finish_counter(held: int, prep: Dictionary) -> Array[String]:
	var run: RunState = _r()
	if bool(counter.get("vanguard", false)):
		return _finish_vanguard(held)
	if bool(counter.get("reveal", false)):
		counter = {}
		return Act2Plan.finish_reveal(run, held, prep)
	var r: FieldRules = load("res://data/field/rules.tres")
	var map: NightMapData = load(RunState.FRONTIER_MAP)
	var realm: String = String(counter.get("realm", hunters.get("counter", "")))
	var army: String = String(((map.finale as Dictionary).get(realm, {}) as Dictionary).get("army", "이웃 군대"))
	var lines: Array[String] = []
	if held >= 3:
		if realm == "east":  # 남작군 ⚑ (C-134): 출발 칸으로
			run.baron_front.baron_reset()
		run.territory.gold += r.counter_win_gold
		lines.append("%s을 갈림길에서 물리쳤습니다. 그 영지는 당분간 조용할 겁니다. (%s전리품 금화 +%d)" % [army, "깃발은 출발 칸으로 · " if realm == "east" else "", r.counter_win_gold])
		if bool(counter.get("finale", false)):
			lines.append("세바스: 이제 다시 핵심부로 가실 수 있습니다.")
	elif bool(counter.get("finale", false)):
		run.act_over = "conquered:" + realm
		lines.append("%s이 영주 집을 차지했습니다. 영지는 지도에서 지워졌습니다." % army)
	else:
		lines.append("%s을 %d웨이브까지 막았습니다." % [army, held])
		lines.append_array(HuntersLogic.apply_damage(run.territory, held, prep))
		var until: int = run.current_day() + r.portal_closed_days
		for at in map.sites_by_role("base", realm):
			if run.field_flags.has(Flags.BASE_OPEN + at):
				run.field_flags[Flags.BASE_CLOSED + at] = until
		if String(map.site(run.deploy_site).get("realm", "")) == realm:
			run.deploy_site = "castle"
		if realm == "east":  # 남작군 ⚑ (C-134): 군대는 돌아가 다시 출발 칸에서 (임시)
			run.baron_front.baron_reset()
		lines.append("그 영지의 포탈이 %d일 동안 닫힙니다." % r.portal_closed_days)
	counter = {}
	return lines


## 8일 선발대 결과 (C-260): 다 막으면 금화 · 버리고 간 야영지 (동 7칸 거점) · 10일 장날. 못 막으면 본대의 반격과 같이 1막 끝 (게임 오버)
func _finish_vanguard(held: int) -> Array[String]:
	var run: RunState = _r()
	var lines: Array[String] = []
	var won: bool = held >= BaronRules.kept().vanguard_waves.size()
	run.field_flags[Flags.VANGUARD] = "held" if won else "lost"
	run.territory.reasons.vanguard = "held" if won else "lost"
	counter = {}
	if won:
		var gold: int = (load("res://data/field/rules.tres") as FieldRules).counter_win_gold
		var spilt: int = (load("res://data/field/rules.tres") as FieldRules).counter_win_blood
		run.territory.gold += gold
		run.territory.gain("blood", spilt)
		lines.append("남작의 선발대를 성 앞에서 돌려보냈습니다. (전리품 금화 +%d · 피 +%d)" % [gold, spilt])
		var at: String = BaronRules.kept().vanguard_base
		if not run.field_flags.has(Flags.BASE_OPEN + at):
			run.field_flags[Flags.BASE_OPEN + at] = true
			run.sync_portal()  # C-335
			lines.append("버리고 간 야영지를 차지했습니다. %s" % run.base_start_text(at, "고블린 땅굴 시장"))
		lines.append("달아나던 병사가 소리쳤습니다. 「이틀이면 본대가 온다!」")
	else:
		run.act_over = "conquered:east"
		lines.append("남작의 선발대가 영주 집을 차지했습니다. 영지는 지도에서 지워졌습니다.")
	return lines


func to_dict() -> Dictionary:
	return {
		"counter": counter.duplicate(), "hunters": hunters.duplicate(true),
	}


func load_dict(d: Dictionary) -> void:
	var ct: Dictionary = d.get("counter", {})
	counter = {} if ct.is_empty() else {"day": int(ct.day), "realm": String(ct.realm), "finale": bool(ct.get("finale", false)), "vanguard": bool(ct.get("vanguard", false)), "reveal": bool(ct.get("reveal", false))}
	hunters = d.get("hunters", {})
	if hunters.has("done_days"):  # JSON은 숫자를 실수로
		hunters["done_days"] = Array(hunters.done_days).map(func(x: Variant) -> int: return int(x))
	for key: String in ["wave", "held"]:
		if hunters.has(key):
			hunters[key] = int(hunters[key])
