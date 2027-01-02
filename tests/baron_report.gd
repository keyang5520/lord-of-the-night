extends SceneTree
## 새 이야기의 큰 전투 승률 (C-260, 테스트가 아니라 숫자 보기용): 선발대 · 검문소 대장 · 바르그 · 준비 · 결전 세 판.
## 영주의 손 = 「조심스러운 손」이 3초에 한 번. 결전은 세 판을 이어서 (HP · 지닌 피 이어짐). hand=99면 거의 가만히 있음.
## 실행: Godot --headless --path . --script res://tests/baron_report.gd -- what=fang|vanguard|captain|varg|prep|finale runs=40 levels=5,6,7 mates=3 [hand=3] [with=powder,wolf] [who=brann+bram+elin] [hired=1]

const MATES: Array[String] = ["h_bram", "h_brann", "h_kas", "h_sera", "h_elin"]
var _a: Dictionary = {"what": "finale", "runs": "40", "levels": "6,8,10", "mates": "3", "hand": "3", "with": "", "mult": "", "grade": "B"}


## 판마다 [수, 시간 합, 쓰러진 동료 합, 적 수 합] (첫 전투 · 영주전)
## 전투마다 끝난 모습: 판 수 · 영주 HP 비율 합 · 동료 HP 비율 합 · 데려간 카스 수 · 쓰러진 카스 수 · 큰 기술 예고 수 · 끊긴 수
const NO_LEFT: Dictionary = {"n": 0, "lord": 0.0, "mates": 0.0, "kas": 0, "kas_down": 0, "casts": 0, "cut": 0}
var _ends: Dictionary = {0: NO_LEFT.duplicate(), 2: NO_LEFT.duplicate()}
var _stats: Dictionary = {0: [0, 0.0, 0, 0], 2: [0, 0.0, 0, 0]}


func _init() -> void:
	for arg in OS.get_cmdline_user_args():
		_a[arg.get_slice("=", 0)] = arg.get_slice("=", 1)
	DarkRules.kept().ai_interval = float(_a.hand)
	if _a.has("dmg"):  # dmg=받는 피해 배율 (enemy_damage_mult)
		DarkRules.kept().enemy_damage_mult = float(_a.dmg)
	var r: BaronRules = BaronRules.kept()
	if _a.mult != "":
		var m: Array[float] = [float(_a.mult.get_slice(",", 0)), float(_a.mult.get_slice(",", 1))]
		r.vanguard_mult = m
		r.varg_mult = m
		r.captain_mult = m
		r.finale_mult = [m, m, m]
		for key: String in r.preps:
			r.preps[key].mult = m
	for i in 2:  # m0 · m1 = 첫 · 둘째 판 배율
		if _a.has("m%d" % i):
			r.finale_mult[i] = [float(String(_a["m%d" % i]).get_slice(",", 0)), float(String(_a["m%d" % i]).get_slice(",", 1))]
	if _a.has("aid"):  # aid=응급 처치 HP,대기 · crowd=넷째 동료부터 더해지는 적 HP,공격력
		DarkRules.kept().aid_heal = int(_a.aid.get_slice(",", 0))
		DarkRules.kept().aid_cooldown = float(_a.aid.get_slice(",", 1))
	if _a.has("rest"):  # rest=엘린 없는 파티의 판 사이 회복 · hx=용병 세기 배율
		r.finale_rest_alone = float(_a.rest)
	if _a.has("guard"):  # guard=남작의 호위에게 더 곱하는 HP,공격력
		r.finale_guard_mult = [float(_a.guard.get_slice(",", 0)), float(_a.guard.get_slice(",", 1))]
	if _a.has("hx"):
		for i in 2:
			r.hired_hp[i] *= float(_a.hx)
			r.hired_atk[i] *= float(_a.hx)
	if _a.has("crowd"):
		var crowd: Array[float] = [float(_a.crowd.get_slice(",", 0)), float(_a.crowd.get_slice(",", 1))]
		r.finale_crowd = crowd
	if _a.has("last"):  # 결전 마지막 판만
		r.finale_mult[2] = [float(_a.last.get_slice(",", 0)), float(_a.last.get_slice(",", 1))]
	for lv: String in _a.levels.split(","):
		var wins: int = 0
		var reach: Array = [0, 0, 0]
		for i in int(_a.runs):
			var stage: int = call("_" + String(_a.what), i + 1, int(lv))
			wins += 1 if stage == 3 else 0
			for k in mini(stage, 3):
				reach[k] += 1
		print("%-9s Lv%-2s 동료 %s · 손 %s초 %s → 승률 %d%%%s" % [_a.what, lv, _a.mates, _a.hand, _a.with, roundi(100.0 * wins / int(_a.runs)), "  (판마다 %s)" % str(reach) if _a.what in ["finale", "vanguard"] else ""])
	for n: int in _stats:
		if int(_stats[n][0]) > 0:
			print("   %s: 평균 %d초 · 쓰러진 동료 %.2f · 나온 적 %.1f" % ["남작" if n == 2 else "그 밖", roundi(float(_stats[n][1]) / int(_stats[n][0])), float(_stats[n][2]) / int(_stats[n][0]), float(_stats[n][3]) / int(_stats[n][0])])
	for k: int in _ends:
		var e: Dictionary = _ends[k]
		if int(e.n) > 0:
			var n: float = float(e.n)
			print("   %s 끝 HP: 영주 %d%% · 동료 평균 %d%% · 카스 쓰러짐 %d/%d · 한 전투에 큰 기술 예고 %.1f (끊김 %.1f)" % ["남작" if k == 2 else "그 밖", roundi(100.0 * e.lord / n), roundi(100.0 * e.mates / n), e.kas_down, e.kas, e.casts / n, e.cut / n])
	quit(0)


func _party(seed_value: int, day: int, level: int) -> RunState:
	var run := RunState.new(load("res://data/run/stage1_field.tres"))
	run.rng.seed = seed_value
	run.start()
	TestPreset._skip_opening(run, run.territory)
	run.night_index = day - 1
	run.territory.day = day
	run.levels["lord"] = level
	run.territory.buildings.append({"id": "hunters_guild", "days_left": 0, "level": 3, "uid": 9001, "pos": Vector2i(0, 0), "assigned": ""})
	for named in (MATES.slice(0, int(_a.mates)) if not _a.has("who") else Array(String(_a.who).split("+")).map(func(x: String) -> String: return "h_" + x)):  # who=bram+elin
		var data: RescueData = RescueData.of(named)
		run.levels[run.add_hunter(2, data.job, data.display_name, named)] = maxi(level - 1, 1)
	if _a.has("show"):
		print("   · 스킬 %s · 맺은 서약 %s" % [run.training.lord_known().map(func(s: SkillData) -> String: return s.id), run.rescue_log.oath_done])
	if _a.has("edicts"):  # edicts=sharp_fangs,forge_ember (칸 순서대로) · sus=의심
		run.spoils.edict_set.wear(Array(String(_a.edicts).split(",", false)))
	run.territory.suspicion = int(_a.get("sus", run.territory.suspicion))
	run.territory.blood = maxi(run.territory.blood, 30)
	run.carried_blood = 5
	run.carried_tonight = true
	if _a.has("hired"):  # 하룻밤 용병
		run.hire_tonight()
	return run


func _play(logic: DarkBattleLogic) -> bool:
	logic.ai_policy = DarkTypes.Policy.CAREFUL
	var n: int = 2 if logic.units.any(func(u: BattleUnit) -> bool: return u.data.id == "baron") else 0
	var left: Dictionary = _ends[n]
	logic.message.connect(func(text: String) -> void: left.cut += 1 if text.contains("큰 기술이 끊겼다") else 0)
	logic.cast_changed.connect(func(u: DarkUnit, on: bool) -> void: left.casts += 1 if on and u.role == DarkTypes.Role.BOSS else 0)
	logic.run_to_end()
	_count_left(logic, left)
	_stats[n] = [_stats[n][0] + 1, _stats[n][1] + logic.time, _stats[n][2] + logic.units.filter(func(u: BattleUnit) -> bool: return u.team == BattleUnit.Team.PLAYER and not u.data.is_lord and u.hp <= 0).size(), _stats[n][3] + logic.units.filter(func(u: BattleUnit) -> bool: return u.team == BattleUnit.Team.ENEMY).size()]
	if _a.has("show"):
		print("   · 남은 피 %d · %s %d초 · %s" % [logic.carried_blood, "승" if logic.get_result() == BattleOutcome.Result.VICTORY else "패", roundi(logic.time), "  ".join(PackedStringArray(logic.units.map(func(u: BattleUnit) -> String: return "%s%s %d/%d(공%d)" % ["" if u.team == BattleUnit.Team.PLAYER else "적 ", u.data.display_name, u.hp, u.data.max_hp, u.data.attack]))) ])
	return logic.get_result() == BattleOutcome.Result.VICTORY


func _count_left(logic: DarkBattleLogic, left: Dictionary) -> void:
	left.n += 1
	left.lord += logic.get_lord().hp_ratio()
	var sum: float = 0.0
	var count: int = 0
	for u in logic.units:
		if u.team != BattleUnit.Team.PLAYER or u.data.is_lord:
			continue
		sum += maxf(u.hp_ratio(), 0.0)
		count += 1
		if u.data.display_name == String(Vows.NAMES.h_kas):
			left.kas += 1
			left.kas_down += 1 if u.hp <= 0 else 0
	left.mates += sum / maxi(count, 1)


## 서장 2일 밤의 잿빛 송곳니 (하겐과 둘)
func _fang(seed_value: int, level: int) -> int:
	var run: RunState = _party(seed_value, 2, level)
	run.carried_blood = DarkRules.kept().prologue_carry
	var r: DarkRules = DarkRules.kept()
	return 3 if _play(run.dark_battle(run.night_encounter({"enemies": ["ash_fang"], "enemy_level": 1, "initiative": EncounterData.Initiative.PLAYER_FIRST,
			"dark_kind": "prologue", "dark_stage": r.prologue_stages.w_t5, "dark_mult": r.prologue_mult.w_t5}), seed_value * 13)) else 0


func _vanguard(seed_value: int, level: int) -> int:
	var run: RunState = _party(seed_value, 8, level)
	run.night_index = 6
	run.territory.audit.result = {"grade": _a.grade, "done": true, "day": 7}
	run.defense.counter = {"day": 8, "realm": "east", "finale": false, "vanguard": true}
	run.defense.start_hunters({})
	var logic: DarkBattleLogic = run.defense.dark_defense(run.defense.hunters_encounter(), seed_value * 13)
	if _play(logic):
		return 3
	return 1 if logic.wave_index > 0 else 0


func _site_fight(run: RunState, night: NightMapLogic, at: String, seed_value: int) -> bool:
	var asked: Array = []
	night.battle_requested.connect(func(r: Dictionary) -> void: asked.append(r))
	night.site = at
	night.fight.request_pin_battle(night.pin_at(at))
	return _play(run.dark_battle(run.night_encounter(asked[0]), seed_value * 13))


func _captain(seed_value: int, level: int) -> int:
	var run: RunState = _party(seed_value, 5, level)
	return 3 if _site_fight(run, run.make_night_map(), "e_t5", seed_value) else 0


func _varg(seed_value: int, level: int) -> int:
	var run: RunState = _party(seed_value, 11, level)
	run.night_index = 10
	run.field_flags["varg_road"] = true
	return 3 if _site_fight(run, run.make_night_map(), "e_t17", seed_value) else 0


func _prep(seed_value: int, level: int) -> int:
	var run: RunState = _party(seed_value, 10, level)
	run.night_index = 9
	BaronPlan.pick_prep(run, _a.with.replace("/", ":"))
	return 3 if _site_fight(run, run.make_night_map(), String(FinalePlan.prep_pin(run.field_flags).site), seed_value) else 0


func _finale(seed_value: int, level: int) -> int:
	var run: RunState = _party(seed_value, 12, level)
	run.night_index = 11
	run.field_flags["gate:east"] = true
	for pair: String in String(_a.get("flags", "")).split(",", false):  # flags=baron_walk:3,rule_path:love,late:eyes/scare,prep10:gold/bribe
		var cut: int = pair.rfind("/") if pair.contains("/") else pair.rfind(":")
		var value: String = pair.substr(cut + 1)
		run.field_flags[pair.left(cut)] = int(value) if value.is_valid_int() else value
	for id: String in _a.with.split(",", false):
		run.field_flags["prep10:" + id.get_slice("/", 0)] = id.get_slice("/", 1) if id.contains("/") else true
	var night: NightMapLogic = run.make_night_map()
	var core: String = night.map.sites_by_role("core", "east")[0]
	night.site = core
	var asked: Array = []
	night.battle_requested.connect(func(r: Dictionary) -> void: asked.append(r))
	night.site_work.act("finale")
	for i in 2:  # 성벽과 안뜰 (웨이브로 한 전투) → 영주
		if asked.size() <= i:
			night.fight.request_pin_battle(night.pin_at(core))
		var enc: EncounterData = run.night_encounter(asked[-1])
		var logic: DarkBattleLogic = run.dark_battle(enc, seed_value * 13 + i)
		if not _play(logic):
			return i
		run.record_battle(logic, enc)
		if _a.has("show"):
			print("   · 다음 판 HP %s (%s)" % [run.hp, enc.stage])
		night.fight.add_battle_loot(logic)
		night.fight.resolve_battle(BattleOutcome.Result.VICTORY)
	return 3
