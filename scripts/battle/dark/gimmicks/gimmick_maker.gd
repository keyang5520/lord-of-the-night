class_name GimmickMaker
extends RefCounted
## 전투에 나온 강한 몹에 맞는 장치 (DarkGimmick)를 골라 만듦. 새 장치는 KINDS와 _make에 한 줄씩

const RULES_PATH: String = "res://data/battle/gimmick_rules.tres"
const KINDS: PackedStringArray = ["bell", "coins", "gate_lamp", "prayer", "shell", "moonbeam", "bones", "shield_wall", "candles"]


## 이 전투의 장치 (gimmick이 적힌 적이 있으면). 없으면 null
static func find(p_logic: DarkBattleLogic, encounter: EncounterData) -> DarkGimmick:
	for unit in p_logic.stage_units:
		if not unit.is_ally() and KINDS.has(unit.data.gimmick):
			var one: DarkGimmick = _make(unit.data.gimmick)
			one.logic = p_logic
			one.boss = unit
			one.rules = load(RULES_PATH)
			one.setup(encounter)
			return one
	return null


static func _make(kind: String) -> DarkGimmick:
	match kind:
		"bell":
			return GimmickBell.new()
		"coins":
			return GimmickCoins.new()
		"gate_lamp":
			return GimmickLamp.new()
		"prayer":
			return GimmickPrayer.new()
		"shell":
			return GimmickShell.new()
		"moonbeam":
			return GimmickMoonbeam.new()
		"bones":
			return GimmickBones.new()
		"candles":
			return GimmickCandles.new()
	return GimmickShieldWall.new()
