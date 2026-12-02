extends SceneTree
## 화면 없이 전투 로직만 확인하는 테스트.
## 실행: Godot_v4.7.2-stable_win64_console.exe --headless --path . --script res://tests/test_battle_logic.gd

var _failures: int = 0


func _init() -> void:
	_test_faster_unit_acts_first()
	_test_turns_alternate_and_battle_ends()
	_test_damage_minimum_is_one()
	print("결과: %s (실패 %d)" % ["통과" if _failures == 0 else "실패", _failures])
	quit(1 if _failures > 0 else 0)


func _make(unit_name: String, hp: int, atk: int, def: int, spd: int) -> UnitData:
	var d := UnitData.new()
	d.display_name = unit_name
	d.max_hp = hp
	d.attack = atk
	d.defense = def
	d.speed = spd
	return d


func _check(cond: bool, label: String) -> void:
	if cond:
		print("  ok   ", label)
	else:
		_failures += 1
		print("  FAIL ", label)


func _test_faster_unit_acts_first() -> void:
	var slow := BattleUnit.new(_make("느림", 10, 3, 0, 1), BattleUnit.Team.PLAYER)
	var fast := BattleUnit.new(_make("빠름", 10, 3, 0, 9), BattleUnit.Team.ENEMY)
	var units: Array[BattleUnit] = [slow, fast]
	var logic := BattleLogic.new(units)
	_check(logic.next_turn() == fast, "속도 빠른 유닛이 먼저 행동")
	_check(logic.next_turn() == slow, "그다음 느린 유닛")
	_check(logic.next_turn() == fast and logic.round_number == 2, "2라운드로 넘어감")


func _test_turns_alternate_and_battle_ends() -> void:
	var lord := BattleUnit.new(_make("영주", 30, 8, 2, 6), BattleUnit.Team.PLAYER)
	var ghoul := BattleUnit.new(_make("구울", 24, 6, 1, 4), BattleUnit.Team.ENEMY)
	var units: Array[BattleUnit] = [lord, ghoul]
	var logic := BattleLogic.new(units)
	var turns: int = 0
	while turns < 100:
		var actor: BattleUnit = logic.next_turn()
		if actor == null:
			break
		var target: BattleUnit = ghoul if actor == lord else logic.choose_enemy_target(actor)
		logic.attack(actor, target)
		turns += 1
	# 영주 7씩 → 24HP 구울은 4타. 그 사이 구울 3번 공격 → 영주 30 - 12 = 18
	_check(turns == 7, "턴 7번 만에 끝남 (실제 %d)" % turns)
	_check(logic.get_winner() == BattleUnit.Team.PLAYER, "영주 승리")
	_check(lord.hp == 18, "영주 HP 18 남음 (실제 %d)" % lord.hp)
	_check(logic.next_turn() == null, "끝난 뒤엔 차례 없음")


func _test_damage_minimum_is_one() -> void:
	var weak := BattleUnit.new(_make("약함", 10, 1, 0, 1), BattleUnit.Team.PLAYER)
	var tank := BattleUnit.new(_make("단단함", 10, 1, 99, 1), BattleUnit.Team.ENEMY)
	var units: Array[BattleUnit] = [weak, tank]
	var logic := BattleLogic.new(units)
	_check(logic.attack(weak, tank) == 1, "방어가 높아도 최소 1 피해")
