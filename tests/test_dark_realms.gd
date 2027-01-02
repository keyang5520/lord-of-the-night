extends SceneTree
## 새 전투 단계 4 (C-203 2-2 · 2-5 · 5-1 ~ 5-3): 남 · 북의 빛 다섯 (성광 · 탐조등 · 화약 불길과 연기 · 눈부심 · 용광로) · 적 역할 (은 · 방패 · 석상 · 망령 ·
## 박쥐 · 심판관) · 못 끄는 빛과 달 가리기 · 불씨 삼키기 · 강한 몹의 큰 기술 예고 · 스위치 strong / finale · 결전 연속 3의 이어짐. 화면 없이 로직만.
## 실행: Godot_v4.7.2-stable_win64_console.exe --headless --path . --script res://tests/test_dark_realms.gd

const P := BattleUnit.Team.PLAYER
const E := BattleUnit.Team.ENEMY
const FIRE := Vector2(640, 250)
var _failures: int = 0


func _init() -> void:
	_run("데이터: 남 · 북 적 역할 · 무대 틀 · 스위치", _test_data)
	_run("빛 1 성광 (사제 기도)", _test_holy)
	_run("빛 2 탐조등 (포탑)", _test_search)
	_run("빛 3 · 4 화약 불길과 연기 · 눈부심", _test_powder)
	_run("빛 5 용광로 (못 끄는 고정 빛 · 풀무지기)", _test_forge)
	_run("못 끄는 빛과 달 가리기 · 불씨 삼키기", _test_eclipse)
	_run("적 역할: 은 · 방패 · 석상 · 망령 · 박쥐 · 심판관", _test_roles)
	_run("강한 몹: 큰 기술 예고 (끊김) · 배율 · 밤 지도 요청", _test_strong)
	_run("결전 연속 3: 무대 · 지닌 피 · 동료 HP · 영주 HP가 이어짐 · 지면 결전 패배", _test_finale)
	print("")
	print("실패 %d개" % _failures if _failures > 0 else "모두 통과")
	quit(1 if _failures > 0 else 0)


func _run(test_name: String, test: Callable) -> void:
	print("[%s]" % test_name)
	test.call()


func _check(cond: bool, label: String) -> void:
	if cond:
		print("  ok   ", label)
	else:
		_failures += 1
		print("  FAIL ", label)


func _dark() -> DarkRules:
	var d: DarkRules = DarkRules.kept().duplicate()
	d.damage_variance = 0.0
	d.crit_chance = 0.0
	d.enemy_hp_mult = 1.0
	d.enemy_damage_mult = 1.0
	d.deal_mult = 1.0
	d.spawn_jitter = 0.0
	d.attack_start_jitter = 0.0
	d.unnoticed_seconds = 0.0
	d.talent_start_ratio = 1.0
	return d


func _data(unit_name: String, hp: int, atk: int, props: Dictionary = {}) -> UnitData:
	var d := UnitData.new()
	d.display_name = unit_name
	d.id = unit_name
	d.max_hp = hp
	d.attack = atk
	d.beat = 2.0
	var basic := SkillData.new()
	basic.is_basic_attack = true
	d.basic_attack = basic
	for key: String in props:
		d.set(key, props[key])
	return d


func _foe_data(unit_name: String, role: String, props: Dictionary = {}) -> UnitData:
	var base: Dictionary = {"light_role": role, "speed": 0.001, "faction": "church", "humanoid": false}
	base.merge(props, true)
	return _data(unit_name, 1000, 10, base)


func _logic(enemies: Array, stage: String = "", cards: String = "dh_veil|dh_eclipse|dh_snuff", allies: Array = []) -> DarkBattleLogic:
	var enc := EncounterData.new()
	var party: Array[UnitData] = [_data("영주", 150, 20, {"is_lord": true})]
	if allies.is_empty():
		allies = [_data("허수아비", 9999, 0, {"speed": 0.001})]
	for a: UnitData in allies:
		party.append(a)
	enc.party = party
	enc.party_cards = PackedStringArray([cards])
	var foes: Array[UnitData] = []
	for e: UnitData in enemies:
		foes.append(e)
	enc.enemies = foes
	enc.carried_blood = 10
	enc.stage = stage
	enc.no_enrage = true
	var logic := DarkBattleLogic.from_encounter(enc, null, _dark())
	logic.rng.seed = 1
	logic.start()
	for u in logic.stage_units:
		if u.is_ally():
			u.pos = Vector2(60, 470)
	return logic


func _foe(logic: DarkBattleLogic, i: int) -> DarkUnit:
	return logic.stage_units.filter(func(u: DarkUnit) -> bool: return u.team == E)[i]


func _ally(logic: DarkBattleLogic) -> DarkUnit:
	return logic.stage_units.filter(func(u: DarkUnit) -> bool: return u.team == P)[0]


func _test_data() -> void:
	var want: Dictionary = {"silver_monk": "silver", "priest": "priest", "dwarf_gunner": "powder", "dwarf_shield": "shield", "turret": "turret", "ruin_golem": "golem", "bat_swarm": "bat", "wraith": "wraith", "hunter_knight": "judge"}
	var bad: PackedStringArray = []
	for id: String in want:
		if (load("res://data/enemies/%s.tres" % id) as UnitData).light_role != String(want[id]):
			bad.append(id)
	_check(bad.is_empty(), "enemies.csv light_role: 은 · 사제 · 화약 · 방패 · 포탑 · 석상 · 박쥐 · 망령 · 심판관 %s" % ", ".join(bad))
	_check(DarkStageData.find(DarkStageData.pick("south", "ruin", 1)).region == "south" and DarkStageData.find(DarkStageData.pick("north", "dwarf", 1)).region == "north", "남 · 북 무대 틀")
	var all_boss: bool = true
	for realm: String in ["west", "east", "south", "north"]:
		all_boss = all_boss and DarkStageData.pick(realm, "boss", 0) == realm + "_boss_01"
	_check(all_boss, "강한 몹 무대 틀 넷 (영지마다)")
	var fin: PackedStringArray = DarkRules.kept().finale_stages
	_check(fin.size() == 3 and DarkStageData.find(fin[0]).light_spots.size() < DarkStageData.find(fin[1]).light_spots.size() and DarkStageData.find(fin[1]).light_spots.size() < DarkStageData.find(fin[2]).light_spots.size(), "결전 무대 셋: 판마다 불이 늘어 어둠이 좁아짐 (1 → 2 → 3)")


func _test_holy() -> void:
	var logic := _logic([_foe_data("사제", "priest", {"humanoid": true}), _foe_data("구울", "")])
	var priest: DarkUnit = _foe(logic, 0)
	priest.pos = Vector2(300, 150)
	_foe(logic, 1).pos = Vector2(330, 180)
	_check(priest.role == DarkTypes.Role.PRIEST and logic.praying(priest) and logic.is_lit(Vector2(300, 250)) and not logic.is_lit(Vector2(300, 290)), "사제가 기도하는 동안 성광 반지름 120")
	_check(logic.lights_at(priest.pos).any(func(l: Dictionary) -> bool: return int(l.kind) == DarkTypes.Light.HOLY), "빛 종류 = 성광")
	var at: Vector2 = priest.pos
	logic.run_for(2.0)
	_check(priest.pos == at, "사제는 서서 기도 (안 움직임)")
	logic.use_skill(DarkLordAi.skill_of(logic, "dh_veil"))
	_check(logic.is_lit(Vector2(300, 250)) and not logic.is_lit(FIRE), "박쥐 장막: 모닥불은 꺼지지만 성광은 안 꺼짐")
	logic.damage(priest, 10, null, {})
	_check(not logic.praying(priest) and not logic.is_lit(Vector2(300, 250)), "맞으면 기도가 끊김 → 성광이 꺼짐")
	logic.run_for(4.2)
	_check(logic.praying(priest) and logic.is_lit(Vector2(300, 250)), "4초 뒤 다시 기도")
	logic.add_status(priest, BattleTypes.Status.STUN, 3.0)
	_check(not logic.is_lit(Vector2(300, 250)), "기절해도 꺼짐")
	logic.run_for(3.2)
	logic.damage(priest, 99999, null, {})
	_check(not logic.is_lit(Vector2(300, 250)), "처치하면 꺼짐")


func _test_search() -> void:
	var logic := _logic([_foe_data("포탑", "turret", {"faction": "dwarf"}), _foe_data("방패병", "", {"faction": "dwarf"})])
	var turret: DarkUnit = _foe(logic, 0)
	turret.pos = Vector2(450, 100)
	_foe(logic, 1).pos = Vector2(850, 450)
	turret.beam_angle = 0.0
	_check(turret.role == DarkTypes.Role.TURRET and logic.beam_on(turret) and logic.is_lit(Vector2(700, 100)) and not logic.is_lit(Vector2(450, 300)) and not logic.is_lit(Vector2(200, 100)), "탐조등: 포탑에서 뻗는 부채꼴 (길이 380 · 각 30°) 안만 불빛")
	_check(not logic.is_lit(Vector2(840, 100)) and not logic.is_lit(Vector2(600, 40)), "길이 밖 · 각 밖은 어둠")
	logic.run_for(3.0)
	_check(absf(angle_difference(turret.beam_angle, PI / 2.0)) < 0.1 and logic.is_lit(Vector2(450, 300)) and not logic.is_lit(Vector2(700, 100)), "12초에 한 바퀴: 3초 뒤엔 아래쪽을 비춤 (지나간 뒤는 어둠)")
	logic.use_skill(DarkLordAi.skill_of(logic, "dh_veil"))
	_check(logic.is_lit(Vector2(450, 300)), "박쥐 장막이 안 통함 (못 끄는 빛)")
	var at: Vector2 = turret.pos
	logic.run_for(1.0)
	_check(turret.pos == at, "포탑은 안 움직임")
	logic.damage(turret, 99999, null, {})
	_check(not logic.is_lit(Vector2(450, 300)) and not logic.is_lit(Vector2(450, 200)), "포탑을 처치하면 탐조등이 꺼짐")


func _test_powder() -> void:
	var gun: UnitData = load("res://data/enemies/dwarf_gunner.tres")
	_check(DarkTypes.ROLE_IDS.get(gun.light_role, -1) == DarkTypes.Role.POWDER, "드워프 화승총병 = 화약 역할 (도적 화약병과 같은 규칙)")
	var logic := _logic([_foe_data("화약병", "powder", {"faction": "dwarf", "ranged": true})])
	var spot := Vector2(250, 420)
	logic.temp_lights.append({"kind": DarkTypes.Light.POWDER, "pos": spot, "radius": logic.dark.powder_radius, "life": logic.dark.powder_flash, "smoke": logic.dark.powder_smoke})
	_check(logic.is_lit(spot), "화약 불길: 터진 자리 반지름 %d가 불빛 (섬광 %s초)" % [roundi(logic.dark.powder_radius), str(logic.dark.powder_flash)])
	logic.run_for(logic.dark.powder_flash + 0.2)
	_check(not logic.is_lit(spot) and logic.in_dark_zone(spot), "섬광 뒤엔 그 자리가 연기 = 어둠 (%s초)" % str(logic.dark.powder_smoke))
	var foe: DarkUnit = _foe(logic, 0)
	foe.pos = Vector2(300, 400)
	logic.dazzle = 2.0
	_check(logic.snatch_block_reason(foe).contains("눈이 부셔") and not logic.snatch(foe), "눈부심: 그동안 낚아채기 불가")
	logic.run_for(2.1)
	_check(logic.snatch(foe), "눈부심이 풀리면 다시 낚아챔")


func _test_forge() -> void:
	var logic := _logic([_foe_data("풀무지기", "", {"faction": "dwarf", "ranged": true}), _foe_data("방패병", "", {"faction": "dwarf"})], "north_forge_01")
	var keeper: DarkUnit = _foe(logic, 0)
	var forge: Dictionary = logic.fires[0]
	_check(int(forge.kind) == DarkTypes.Light.FORGE and keeper.role == DarkTypes.Role.KEEPER and logic.is_lit(forge.pos), "북 무대: 용광로 (고정 빛) · 첫 자리의 적이 풀무지기")
	logic.use_skill(DarkLordAi.skill_of(logic, "dh_veil"))
	_check(logic.is_lit(forge.pos), "박쥐 장막으로 못 끔")
	logic.run_for(0.2)
	_check(logic.is_lit(forge.pos), "풀무지기가 서 있는 동안은 켜져 있음")
	logic.damage(keeper, 99999, null, {})
	logic.run_for(0.2)
	_check(not logic.is_lit(forge.pos) and bool(forge.off), "풀무지기를 쓰러뜨리면 용광로가 식음")
	logic.run_for(20.0)
	_check(not logic.is_lit(forge.pos), "다시 안 켜짐")


func _test_eclipse() -> void:
	var logic := _logic([_foe_data("풀무지기", "", {"faction": "dwarf"}), _foe_data("포탑", "turret", {"faction": "dwarf"}), _foe_data("사제", "priest", {"humanoid": true}), _foe_data("횃불 든 적", "torch", {"humanoid": true})], "north_forge_01")
	logic.carried_blood = 10
	logic.blood_max = 99
	logic.carried_blood = 30
	var turret: DarkUnit = _foe(logic, 1)
	turret.pos = Vector2(300, 100)
	turret.beam_angle = PI / 2.0
	var priest: DarkUnit = _foe(logic, 2)
	priest.pos = Vector2(200, 380)
	var torch: DarkUnit = _foe(logic, 3)
	torch.pos = Vector2(820, 430)
	var forge_pos: Vector2 = logic.fires[0].pos
	var eclipse: SkillData = DarkLordAi.skill_of(logic, "dh_eclipse")
	_check(logic.is_lit(forge_pos) and logic.use_skill(eclipse, null, forge_pos) and not logic.is_lit(forge_pos), "달 가리기: 용광로 (못 끄는 빛)도 가림")
	logic.skill_cd["dh_eclipse"] = 0.0
	_check(logic.is_lit(Vector2(300, 200)) and logic.use_skill(eclipse, null, Vector2(300, 200)) and not logic.is_lit(Vector2(300, 200)), "탐조등도 가림")
	logic.skill_cd["dh_eclipse"] = 0.0
	_check(logic.is_lit(priest.pos) and logic.use_skill(eclipse, null, priest.pos) and not logic.is_lit(priest.pos), "성광도 가림")
	logic.run_for(6.2)
	_check(logic.is_lit(forge_pos) and logic.is_lit(priest.pos), "6초 뒤엔 다시 빛")
	var snuff: SkillData = DarkLordAi.skill_of(logic, "dh_snuff")
	_check(logic.is_lit(torch.pos) and logic.use_skill(snuff, torch) and not logic.is_lit(torch.pos), "불씨 삼키기: 든 횃불 하나를 끔")
	logic.skill_cd["dh_snuff"] = 0.0
	_check(logic.skill_block_reason(snuff, priest, priest.pos) != "" and logic.skill_block_reason(snuff, turret, turret.pos) != "", "불씨 삼키기는 성광 · 탐조등에는 안 통함 (횃불만)")


func _test_roles() -> void:
	# 은 수도사
	var silver := _logic([_foe_data("은 수도사", "silver", {"humanoid": true})])
	_foe(silver, 0).pos = Vector2(200, 200)
	silver.carried_blood = 5
	silver.snatch(_foe(silver, 0))
	_check(silver.carried_blood == 5 + 1 - 1, "은: 낚아채면 손이 데어 지닌 피 −1 (얻은 +1과 상쇄)")
	# 방패
	var shield := _logic([_foe_data("방패병", "shield", {"faction": "dwarf"})])
	var sh: DarkUnit = _foe(shield, 0)
	sh.pos = Vector2(200, 200)
	_check(not shield.shield_engaged(sh) and shield.snatch_damage(sh) == roundi(40 * shield.dark.shield_snatch_mult), "방패: 동료와 싸우고 있지 않으면 낚아채기 피해 ×%s (%d)" % [str(shield.dark.shield_snatch_mult), shield.snatch_damage(sh)])
	sh.last_target = _ally(shield)
	sh.acted_at = shield.time
	_check(shield.shield_engaged(sh) and shield.snatch_damage(sh) == 40, "동료와 싸우는 중이면 그대로 (40)")
	# 석상
	var golem := _logic([_foe_data("석상", "golem", {"faction": "undead"})])
	var g: DarkUnit = _foe(golem, 0)
	g.pos = Vector2(200, 200)
	golem.carried_blood = 5
	golem.snatch(g)
	_check(1000 - g.hp == 20 and golem.carried_blood == 5 and not golem.has_blood(g), "석상: 낚아채기 피해 절반 (20) · 피 없음")
	# 망령
	var wraith := _logic([_foe_data("망령", "wraith", {"faction": "undead"})])
	var w: DarkUnit = _foe(wraith, 0)
	w.pos = Vector2(200, 200)
	_check(wraith.snatch_block_reason(w).contains("망령") and not wraith.snatch(w) and DarkLordAi.dark_foes(wraith).is_empty(), "망령: 어둠 속에서는 안 잡힘 (영주 AI도 안 노림)")
	w.pos = FIRE
	wraith.carried_blood = 5
	_check(wraith.snatch(w) and w.hp == 920 and wraith.carried_blood == 5, "불빛 안에서만 낚아챌 수 있음 · 피 없음")
	# 박쥐 떼
	var bat := _logic([_foe_data("박쥐 떼", "bat", {"faction": "beast", "speed": 60.0})], "", "dh_veil", [_data("전사", 500, 0, {"speed": 0.001}), _data("궁수", 500, 0, {"speed": 0.001, "ranged": true})])
	var b: DarkUnit = _foe(bat, 0)
	var allies: Array = bat.stage_units.filter(func(u: DarkUnit) -> bool: return u.is_ally())
	allies[0].pos = Vector2(400, 250)
	allies[1].pos = Vector2(100, 250)
	b.pos = Vector2(500, 250)
	bat.run_for(1.0)
	_check(b.pos.x < 500.0 - 30.0, "박쥐 떼: 가까운 전사를 지나 원거리 동료 쪽으로 감")
	var hp0: int = allies[1].hp
	b.pos = allies[1].pos + Vector2(10, 0)
	bat.attack_with(b, b.data.basic_attack, allies[1])
	var dark_hit: int = hp0 - allies[1].hp
	b.pos = FIRE
	allies[1].pos = FIRE + Vector2(10, 0)
	hp0 = allies[1].hp
	bat.attack_with(b, b.data.basic_attack, allies[1])
	_check(dark_hit == 10 and hp0 - allies[1].hp == 5, "불빛에 들어가면 약해짐 (공격 10 → 5)")
	# 심판관
	var judge := _logic([_foe_data("심판관", "judge", {"humanoid": true})])
	var j: DarkUnit = _foe(judge, 0)
	j.noticed = true
	j.judge_cd = 0.1
	var ally_pos: Vector2 = _ally(judge).pos
	_check(not judge.is_lit(ally_pos), "심판관: 처음엔 동료 자리가 어둠")
	judge.run_for(0.3)
	_check(judge.is_lit(ally_pos) and judge.is_lit(ally_pos + Vector2(100, 0)) and not judge.is_lit(ally_pos + Vector2(140, 0)), "성광탄: 가장 가까운 동료 자리에 반지름 120 성광")
	judge.use_skill(DarkLordAi.skill_of(judge, "dh_veil"))
	_check(judge.is_lit(ally_pos), "박쥐 장막이 안 통함")
	judge.run_for(6.0)
	_check(not judge.is_lit(ally_pos), "6초 뒤 꺼짐")
	_check(j.judge_cd > 5.0 and j.judge_cd <= 12.0, "12초마다")


func _test_strong() -> void:
	var boss_data: UnitData = _data("강한 몹", 5000, 40, {"light_role": "boss", "is_boss": true, "speed": 0.001, "faction": "beast"})
	var logic := _logic([boss_data], "", "dh_veil", [_data("전사", 2000, 0, {"speed": 0.001})])
	var boss: DarkUnit = _foe(logic, 0)
	var ally: DarkUnit = _ally(logic)
	ally.pos = boss.pos + Vector2(-20, 0)
	boss.noticed = true
	boss.wind_cd = 0.2
	var casts: Array = []
	logic.cast_changed.connect(func(_u: DarkUnit, on: bool) -> void: casts.append(on))
	logic.run_for(0.4)
	_check(is_equal_approx(boss.wind_left, 2.5) or (boss.wind_left > 2.2 and boss.wind_left <= 2.5), "강한 몹: 큰 기술 예고 2.5초 (%.1f)" % boss.wind_left)
	_check(casts == [true], "예고 시작 신호")
	var hp0: int = ally.hp
	logic.run_for(2.6)
	_check(hp0 - ally.hp >= 100 and boss.wind_left <= 0.0, "예고가 끝나면 큰 한 대 (공격력 40 × 2.5 = 100, 실제 %d)" % (hp0 - ally.hp))
	boss.wind_cd = 0.1
	logic.run_for(0.3)
	hp0 = ally.hp
	ally.data.attack = 0
	logic.add_status(boss, BattleTypes.Status.STUN, 1.0)
	logic.run_for(0.2)
	_check(boss.wind_left <= 0.0 and boss.wind_cd > 5.0, "기절하면 큰 기술이 끊김 (대기부터 다시)")
	logic.run_for(2.6)
	_check(hp0 - ally.hp < 100, "끊긴 기술은 안 나감")
	# 밤 지도: 강한 몹 핀 → 새 전투 · 배율 · 즉결 잠김
	var run := RunState.new(load("res://data/run/stage1_field.tres"))
	run.rng.seed = 5
	run.start()
	run.opening.skip()
	run.prologue = false
	run.night_index = 6
	var night: NightMapLogic = run.make_night_map()
	var pin: Dictionary = night.pin_at("e_t5")
	_check(not pin.is_empty() and String(pin.kind) == "boss" and night.dark_kind(pin) == "strong" and not night.can_instant(pin), "동 5칸 경계 강적: 종류 strong · 즉결 잠김")
	var asks: Array[Dictionary] = []
	night.battle_requested.connect(func(r: Dictionary) -> void: asks.append(r))
	night.site = "e_t5"
	night.site_work.act("fight")
	_check(not asks.is_empty() and String(asks[0].get("dark_kind", "")) == "strong" and (asks[0].get("dark_mult", []) as Array).size() == 2 and not bool(asks[0].get("auto_ok", true)), "전투 요청: 새 전투 · 강한 몹 배율 · [자동] 잠김")
	if asks.is_empty():
		return
	var enc: EncounterData = run.night_encounter(asks[0])
	var rules: DarkRules = DarkRules.kept()
	var site_mult: Array = BaronRules.kept().varg_mult if BaronRules.kept().varg_site == "e_t5" else BaronRules.kept().captain_mult  # 바르그 · 검문소 대장은 이야기 자리의 배율
	_check(enc.stage == "east_boss_01" and is_equal_approx(enc.enemy_hp_mult, float(site_mult[0])) and is_equal_approx(enc.enemy_atk_mult, float(site_mult[1])), "무대 east_boss_01 · 그 자리의 강적 배율")
	# 이기면 처치 기록 · 지면 물러남 (핀 그대로)
	night.fight.resolve_battle(BattleOutcome.Result.DEFEAT)
	_check(night.returned and not night.routed and not night.pin_at("e_t5").is_empty() and not night.flags.has("slain:e_t5"), "지면 물러나고 그놈은 제자리에 (쫓겨 돌아옴의 전리품 벌은 없음 — 옛 규칙 그대로)")
	var run2 := RunState.new(load("res://data/run/stage1_field.tres"))
	run2.rng.seed = 5
	run2.start()
	run2.opening.skip()
	run2.prologue = false
	run2.night_index = 6
	var night2: NightMapLogic = run2.make_night_map()
	night2.battle_requested.connect(func(_r: Dictionary) -> void: pass)
	night2.site = "e_t5"
	night2.site_work.act("fight")
	night2.fight.resolve_battle(BattleOutcome.Result.VICTORY)
	_check(night2.flags.has("slain:e_t5"), "이기면 처치 깃발 slain:e_t5 (승급 조건 · 분노 · 길 열림이 보는 값)")
	run2.end_night_map(night2)
	_check(run2.field_flags.has("slain:e_t5"), "런의 밤 기록에 남음")


func _test_finale() -> void:
	var map: NightMapData = load("res://data/field/maps/frontier.tres")
	var rules: DarkRules = DarkRules.kept()
	var run := RunState.new(load("res://data/run/stage1_field.tres"))
	run.rng.seed = 2
	run.start()
	run.opening.skip()
	run.prologue = false
	run.night_index = 10
	run.territory.buildings.append({"id": "hunters_guild", "days_left": 0, "level": 3, "uid": 9001, "pos": Vector2i(0, 0), "assigned": ""})
	run.levels["lord"] = 12
	var ids: Array[String] = []
	for named: String in ["h_bram", "h_brann", "h_sera", "h_elin"]:
		var data: RescueData = RescueData.of(named)
		var id: String = run.add_hunter(2, data.job, data.display_name, named)
		run.levels[id] = 12
		ids.append(id)
	run.carried_blood = 10
	run.carried_tonight = true
	var battles: Array = map.finale["east"].battles
	var stages: Array[String] = []
	var blood_in: Array[int] = []
	var lord_in: Array[int] = []
	var hp_in: Array[int] = []
	var results: Array = []
	var prev: DarkBattleLogic = null
	for i in battles.size():
		var request: Dictionary = {"enemies": Array(String(battles[i]).split("|")), "enemy_level": 6, "initiative": EncounterData.Initiative.PLAYER_FIRST, "dark_kind": "finale",
			"dark_stage": rules.finale_stages[i], "finale": true, "dark_mult": [0.3, 0.3]}
		var enc: EncounterData = run.night_encounter(request)
		var logic: DarkBattleLogic = run.dark_battle(enc, 7 + i)
		stages.append(logic.stage.id)
		blood_in.append(logic.carried_blood)
		lord_in.append(logic.get_lord().hp)
		var first: DarkUnit = logic.stage_units.filter(func(u: DarkUnit) -> bool: return u.is_ally())[0]
		hp_in.append(first.hp)
		if i == 0:
			logic.get_lord().hp -= 30
			first.hp -= 40
		if prev != null:
			_check(logic.carried_blood >= prev.carried_blood and logic.get_lord().hp >= prev.get_lord().hp and logic.get_lord().hp <= prev.get_lord().hp + ceili(logic.get_lord().data.max_hp * (BaronRules.kept().finale_rest + 0.01)), "%d판 → %d판: 숨 고르기 — 지닌 피 (%d) · 영주 HP (%d)가 이어지고 조금 돌아옴" % [i, i + 1, logic.carried_blood, logic.get_lord().hp])
		logic.ai_policy = DarkTypes.Policy.CAREFUL
		logic.run_to_end(600.0)
		results.append(logic.get_result())
		run.battle_done_lines(logic, enc)
		_check(enc.finale and logic.no_dawn, "%d판: 결전 표시 · 새벽빛 없음 · 무대 %s" % [i + 1, logic.stage.id])
		prev = logic
		if logic.get_result() != BattleOutcome.Result.VICTORY:
			break
	_check(stages == (["finale_1", "finale_2", "finale_3"] as Array[String]).slice(0, stages.size()) and stages.size() == 3, "연속 3판의 무대 (%s)" % ", ".join(PackedStringArray(stages)))
	_check(results.size() == 3 and results.all(func(r: int) -> bool: return r == BattleOutcome.Result.VICTORY), "결전 연속 3을 AI 「조심스러운 손」으로 끝까지 이김 (약한 배율)")
	_check(hp_in.size() >= 2 and hp_in[1] <= hp_in[0], "동료 HP도 이어지고 조금 돌아옴 (1판에서 깎인 채 2판 시작: %s)" % str(hp_in))
	# 밤 지도: 핵심부 핀 → 종류 finale · 판마다 무대 · 지면 결전 패배 (옛 규칙 그대로)
	var night: NightMapLogic = run.make_night_map()
	var core: String = ""
	for at: String in night.pins:
		if String((night.pins[at] as Dictionary).get("kind", "")) == "core":
			core = at
	if core == "":
		var made: Dictionary = {"kind": "core", "site": "e_t23", "battles": battles.duplicate(), "level": 12, "enemy_first": [], "index": 0, "event": "", "done": false}
		night.pins["e_t23"] = made
		core = "e_t23"
	var pin: Dictionary = night.pins[core]
	_check(night.dark_kind(pin) == "finale" and not night.can_instant(pin), "핵심부 핀: 종류 finale · 즉결 잠김")
	var asks: Array[Dictionary] = []
	night.battle_requested.connect(func(r: Dictionary) -> void: asks.append(r))
	night.site = core
	night.site_work.act("fight")
	_check(not asks.is_empty() and String(asks[-1].get("dark_stage", "")) == "finale_1" and (asks[-1].get("dark_mult", []) as Array).size() == 2, "첫 판 요청: 무대 finale_1 · 결전 배율")
	if not asks.is_empty():
		night.fight.resolve_battle(BattleOutcome.Result.VICTORY)
		if asks.size() < 2:
			night.site_work.act("fight")
		_check(asks.size() >= 2 and int(asks[0].get("rounds", 1)) == 2 and String(asks[-1].get("dark_stage", "")) == BaronRules.kept().finale_stages[2], "성벽과 안뜰을 한 전투로 이기면 다음은 마지막 판 (%s)" % asks[-1].get("dark_stage", ""))
		night.fight.resolve_battle(BattleOutcome.Result.DEFEAT)
		_check(night.finale_result == "lost" and night.returned and not night.routed, "지면 결전 패배 (2일 뒤 반격 규칙으로 이어짐 — 옛 규칙 그대로)")
