extends SceneTree
## 던전 시험판 규칙 (C-324): 방 옮기기 · 잠긴 문 · 촛대 · 쉬기 · 지름길 · HP 이어짐 · 지면 다음 밤 · 보스의 초.
## 실행: Godot --headless --path . --script res://tests/test_dungeon_logic.gd

var _failures: int = 0


func _check(cond: bool, label: String) -> void:
	print("  %s %s" % ["ok  " if cond else "FAIL", label])
	_failures += int(not cond)


## 이 방의 전투를 이긴 (진) 것으로
func _end_fight(d: DungeonRun, win: bool, lord_hp: int = 50) -> DarkBattleLogic:
	var logic := DarkBattleLogic.from_encounter(d.encounter())
	d.carry_in(logic)
	logic.start()
	logic.get_lord().hp = lord_hp
	logic._result = BattleOutcome.Result.VICTORY if win else BattleOutcome.Result.DEFEAT
	d.settle(logic)
	return logic


func _init() -> void:
	var d: DungeonRun = DungeonRun.begin()
	_check(d.data.rooms.size() == 9 and d.candles.size() == 3, "방 9 · 촛대 3")
	for room in d.data.rooms:
		for to: String in room.links:
			_check((d.data.room(to).links as Array).has(room.id), "길 %s - %s 양쪽" % [room.id, to])
		if room.has("enemies"):
			_check(DarkStageData.find(room.stage) != null, "%s 무대" % room.name)
	_check(d.move("stairs") and not d.can_touch_candle() and d.move_block("fork") != "", "적이 있으면 앞으로 못 가고 촛대도 못 만짐")
	_check(d.move("door") and d.move("stairs"), "온 길로는 돌아감")
	_end_fight(d, true)
	_check(int(d.hp.lord) == 50 and d.move_block("fork") == "", "이기면 지나감 · 영주 HP 50이 이어짐")
	_check(d.toggle_candle() and not d.candles[1], "촛대 ① 끔")
	d.move("fork")
	d.move("ward")
	_end_fight(d, false)
	_check(d.at == "door" and d.night == 2 and int(d.hp.lord) == d.max_hp(d.party[0]) and d.won.has("stairs") and not d.candles[1], "지면 다음 밤 입구 · HP 가득 · 이긴 방과 촛대는 그대로")
	for id: String in ["stairs", "fork", "ward"]:
		d.move(id)
	_end_fight(d, true, 40)
	d.move("beds")
	_check(d.take() and not d.take(), "인장 왼쪽 한 번")
	d.move("well")
	_check(d.move_block("keeper").begins_with("문이 잠겨"), d.move_block("keeper"))
	var before: int = int(d.hp.lord)
	_check(d.rest() and int(d.hp.lord) > before and not d.rest(), "쉬기는 밤에 한 번")
	_check(d.open_shortcut() and d.links("stairs").has("well") and d.links("well").has("stairs"), "지름길 양쪽")
	d.move("offering")
	_check(d.take(), "인장 오른쪽")
	d.move("well")
	_check(d.move("keeper"), "인장 둘이면 문이 열림")
	d.hp["test_bram"] = 0
	var made: EncounterData = d.encounter()
	_check(Array(made.candles) == [0, 1, 1] and made.party.size() == d.party.size() - 1, "보스 방의 초 = 촛대 · 쓰러진 동료는 빠짐")
	var logic := DarkBattleLogic.from_encounter(made)
	d.carry_in(logic)
	var plain: int = logic.gimmick.boss.data.attack
	logic.start()
	_check(bool(logic.fires[0].off) and not bool(logic.fires[1].off), "끈 초는 꺼진 채 시작")
	_check(logic.gimmick.boss.data.attack > plain, "끈 초만큼 성남 (%d → %d)" % [plain, logic.gimmick.boss.data.attack])
	var boss: DarkUnit = logic.gimmick.boss
	for fire in logic.fires:
		fire.off = true
	_check(logic.snatch_block_reason(boss) != "", "어둠 속 촛불지기는 안 잡힘")
	(logic.gimmick as GimmickCandles).next_light = 0.05
	logic.gimmick.step(0.1)
	_check(logic.fires.any(func(f: Dictionary) -> bool: return not bool(f.off)), "꺼진 초를 다시 켬")
	boss.hp = boss.data.max_hp / 2
	for fire in logic.fires:  # 젖은 화살로 다 끈 채 절반이 됨
		fire.off = true
		fire["wet"] = 0.05
	logic.gimmick.step(0.1)
	logic._tick_lights(0.1)
	_check(logic.fires.filter(func(f: Dictionary) -> bool: return bool(f.get("gone", false)) and bool(f.off)).size() == 1, "뽑은 자리는 다시 안 붙음")
	_check((logic.gimmick as GimmickCandles).holding and logic.unit_lit(boss) and logic.snatch_block_reason(boss) == "", "HP 절반: 초를 들고 다님 → 어디서나 잡힘")
	logic._result = BattleOutcome.Result.VICTORY
	d.settle(logic)
	_check(d.finished, "보스를 이기면 끝")
	print("실패 %d개" % _failures if _failures > 0 else "모두 통과")
	quit(int(_failures > 0))
