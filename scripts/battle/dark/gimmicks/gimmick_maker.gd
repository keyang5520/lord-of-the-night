class_name GimmickMaker
extends RefCounted
## 전투에 나온 강한 몹에 맞는 장치 (DarkGimmick)를 골라 만듦. 새 장치는 KINDS와 _make에 한 줄씩

const RULES_PATH: String = "res://data/battle/gimmick_rules.tres"
const KINDS: PackedStringArray = ["bell", "coins", "gate_lamp", "prayer", "shell", "moonbeam", "bones", "shield_wall", "candles", "scent", "toll", "furnace", "white_lamp"]


## 이 전투의 장치 (gimmick이 적힌 적이 있으면). 없으면 null
static func find(p_logic: DarkBattleLogic, encounter: EncounterData) -> DarkGimmick:
	if encounter.hands.has("lantern") or encounter.hands.has("bell"):  # 등 훔치기 (2막 시험판): 강한 몹 없이 전투에 붙음
		var lantern: GimmickLantern = GimmickBellLantern.new() if encounter.hands.has("bell") else GimmickLantern.new()
		lantern.logic = p_logic
		lantern.rules = load(RULES_PATH)
		lantern.setup(encounter)
		return lantern
	if encounter.hands.has("keep") or encounter.hands.has("mirrors") or encounter.hands.has("gate"):  # 등 지키기 · 거울의 방 · 요새 성문 (2막 시험판): 대장 없이 붙음
		var room: DarkGimmick = GimmickKeepLamp.new() if encounter.hands.has("keep") else (GimmickMirrors.new() if encounter.hands.has("mirrors") else GimmickGate.new())
		room.logic = p_logic
		room.rules = load(RULES_PATH)
		room.setup(encounter)
		return room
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
		"scent":
			return GimmickScent.new()
		"toll":
			return GimmickToll.new()
		"furnace":
			return GimmickFurnace.new()
		"white_lamp":
			return GimmickWhiteLamp.new()
	return GimmickShieldWall.new()
