extends SceneTree
## 불빛 속 낚아채기의 몫과 벌 · 보통 밤 전투의 「노림」 (DarkMenace). 화면 없이.
## 실행: Godot --headless --path . --script res://tests/test_dark_menace.gd

const E := BattleUnit.Team.ENEMY

var _failures: int = 0


func _initialize() -> void:
	_lit()
	_menace()
	print("\n%s" % ("모두 통과" if _failures == 0 else "실패 %d" % _failures))
	quit(0 if _failures == 0 else 1)


func _check(cond: bool, label: String) -> void:
	print("  %s %s" % ["ok  " if cond else "FAIL", label])
	if not cond:
		_failures += 1


func _make(cards: String = "dh_veil|dh_whisper|dh_bless|dh_tether") -> DarkBattleLogic:
	var enc: EncounterData = (load("res://tests/fixtures/dark_east_camp.tres") as EncounterData).duplicate()
	enc.dark_kind = "night"
	enc.party_cards = PackedStringArray([cards])
	enc.carried_blood = 5
	var logic := DarkBattleLogic.from_encounter(enc)
	logic.rng.seed = 3
	logic.start()
	return logic


func _foes(logic: DarkBattleLogic) -> Array[DarkUnit]:
	return logic.stage_units.filter(func(u: DarkUnit) -> bool: return u.team == E and u.on_stage())


func _in_fire(logic: DarkBattleLogic) -> DarkUnit:
	var foe: DarkUnit = _foes(logic)[0]
	foe.pos = logic.fires[0].pos + Vector2(-40, 0)
	foe.shield = 0
	return foe


func _lit() -> void:
	print("[불빛 속 한 방]")
	var logic: DarkBattleLogic = _make()
	var foe: DarkUnit = _in_fire(logic)
	foe.hp = 9999
	var plain: int = logic.snatch_damage(foe)
	_check(logic.would_expose(foe) and logic.lit_snatch_damage(foe) == plain * 2, "누르기 전 예고 = 두 배 (%d → %d)" % [plain, logic.lit_snatch_damage(foe)])
	var eyes: int = logic.eyes_on(foe).size()
	var hp: int = logic.get_lord().hp
	_check(logic.snatch(foe) and foe.hp == 9999 - plain * 2 and logic.carried_blood == 5, "피해 두 배 · 못 쓰러뜨리면 피 없음")
	_check(is_equal_approx(logic.snatch_cd, logic.dark.lit_snatch_cooldown) and logic.lord_exposed > 0.0 and eyes >= 0, "손은 늦게 돌아오고 드러남 (볼 적 %d)" % eyes)
	logic._tick_exposed(0.1)
	_check(logic.get_lord().hp == hp, "바로는 안 맞음 (벌은 조금 뒤)")
	_check(foe.wary and logic.lit_snatch_damage(foe) == maxi(roundi(logic.snatch_damage(foe) * logic.dark.lit_wary_power), 1), "버틴 적은 손을 외움: 다음 빛 속 손은 %d" % logic.lit_snatch_damage(foe))
	foe.pos = Vector2(60, 480)
	logic.step()
	_check(not logic.unit_lit(foe) and not foe.wary, "어둠에 한 번 들면 잊음")
	logic = _make()
	foe = _in_fire(logic)
	foe.tag = "wraith"
	foe.hp = 9999
	logic.snatch(foe)
	_check(not foe.wary, "망령은 안 외움 (빛 속에서만 잡히니)")
	logic = _make()
	foe = _in_fire(logic)
	foe.hp = 1
	logic.snatch(foe)
	_check(logic.carried_blood == 7 and foe.hp <= 0, "쓰러뜨리면 지닌 피 +2")


func _until_aim(logic: DarkBattleLogic) -> bool:
	for i in 400:
		for foe in _foes(logic):  # 불 곁에 둠
			foe.noticed = true
			if foe.role != DarkTypes.Role.TRACKER:
				foe.pos = logic.fires[0].pos + Vector2(-30 - 8 * _foes(logic).find(foe), 10 * _foes(logic).find(foe))
		for ally in logic.stage_units:
			if ally.is_ally():
				ally.pos = Vector2(120, 250)
		logic.menace.step(0.1)
		if logic.menace.by != null and logic.menace.kind == DarkMenace.Kind.STRIKE:
			return true
	return false


func _menace() -> void:
	print("[노림]")
	var logic: DarkBattleLogic = _make()
	_check(logic.menace != null and _until_aim(logic), "불빛 안의 적이 동료를 노림")
	var victim: DarkUnit = logic.menace.at
	var hp: int = victim.hp
	var want: int = logic.menace.hurt()
	for i in 40:
		logic.menace.step(0.1)
		if logic.menace.landed_count > 0:
			break
	_check(victim.hp == hp - want and want >= victim.data.max_hp / 10, "가만두면 크게 맞음 (−%d / %d)" % [want, victim.data.max_hp])
	for id: String in ["dh_veil", "dh_whisper", "dh_tether"]:
		logic = _make()
		_until_aim(logic)
		var by: DarkUnit = logic.menace.by
		logic.carried_blood = 9
		if logic.menace.answered_by(id):
			logic.use_skill(DarkLordAi.skill_of(logic, id), by if id != "dh_veil" else null)
			logic.menace.step(0.1)
			_check(logic.menace.by == null and logic.menace.stopped == 1, "%s로 끊김" % id)
		else:
			_check(id == "dh_veil", "%s는 지금 답이 아님" % id)
	logic = _make()
	_until_aim(logic)
	var bare: int = logic.menace.hurt()
	logic.use_skill(DarkLordAi.skill_of(logic, "dh_bless"))
	_check(logic.menace.hurt() < bare / 2, "피의 가호로 버팀 (%d → %d)" % [bare, logic.menace.hurt()])
	logic = _make("dh_dread")
	_until_aim(logic)
	_check(logic.use_skill(DarkLordAi.skill_of(logic, "dh_dread")), "돌아보지 마: 노리는 적에게도 씀")
	logic = _make()
	_until_aim(logic)
	var hand: DarkUnit = logic.menace.by
	hand.hp = 9999
	logic.snatch(hand)
	_check(logic.menace.by == hand and logic.menace._delayed, "불빛 속 손은 노림을 한 번 늦출 뿐")
	hand.hp = 1
	logic.snatch_cd = 0.0
	logic.snatch(hand)
	logic.menace.step(0.1)
	_check(logic.menace.by != hand, "쓰러뜨리면 끊김")
	logic = _make()
	var old: float = 0.0
	for foe in _foes(logic):
		if foe.torch_radius > 0.0:
			old = foe.torch_radius
			logic.menace._kindle(foe)
			_check(is_equal_approx(foe.torch_radius, old * logic.dark.kindle_mult), "치켜든 횃불: 빛이 커짐")
			logic.menace._tick_bright(99.0)
			_check(is_equal_approx(foe.torch_radius, old), "다시 줄어듦")
			break
