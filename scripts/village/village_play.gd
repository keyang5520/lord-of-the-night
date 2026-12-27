## 마을 놀이 규칙의 바탕 (C-322): 화면 없이. 마을마다 밤에 한 번 (시작하면 씀), [그만둔다]는 진 것. 무작위는 night.rng
## 놀이마다 하나씩 잇고 (VillageTrail · VillageCups · VillageNames · VillageAnvil), 화면은 play_<이름>.gd
class_name VillagePlay
extends RefCounted

var village: VillageLogic
var over: bool = false
## 끝난 뒤: {loot 보여 줄 얻은 것, favor, won, line, …}
var result: Dictionary = {}


func _init(p_village: VillageLogic) -> void:
	village = p_village


## 마을에 맞는 놀이 (없으면 null)
static func make(p_village: VillageLogic) -> VillagePlay:
	match p_village.data.play:
		"trail":
			return VillageTrail.new(p_village)
		"cups":
			return VillageCups.new(p_village)
		"names":
			return VillageNames.new(p_village)
		"anvil":
			return VillageAnvil.new(p_village)
	return null


## 놀이에 드는 시간 (분)
static func minutes_of(play: String, rules: FieldRules) -> int:
	return int({"trail": rules.trail_minutes, "cups": rules.gamble_minutes, "names": rules.name_minutes, "anvil": rules.anvil_minutes}.get(play, 0))


## 시작: 밤에 한 번을 쓰고 시간이 감. 못 하면 false
func begin() -> bool:
	if village.play_why() != "" or village.hostile():
		return false
	var night: NightMapLogic = village.night
	night.flags[village.tonight("played")] = true
	night._spend(minutes_of(village.data.play, night.rules))
	_start(night.rng)
	night.changed.emit()
	return true


func _start(_rng: RandomNumberGenerator) -> void:
	pass


## 그만둠 = 진 것 (얻는 것 없음)
func quit() -> void:
	if not over:
		_end({}, 0, false, "판을 접고 돌아섰다.")


## 끝: 얻는 것을 넣고 (이기면 거점 포탈), 내 마을이면 호감은 안 오름. shown = 보여 줄 얻은 것 (판돈을 뺀 것)
func _end(loot: Dictionary, favor: int, won: bool, line: String, shown: Dictionary = {}) -> void:
	over = true
	result = {"loot": loot if shown.is_empty() else shown, "favor": 0 if village.occupied() else favor, "won": won, "line": line}
	village.play_result(loot, favor, won)
