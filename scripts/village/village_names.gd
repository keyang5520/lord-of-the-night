## 잃은 이름 찾기 (C-322 ④, 망령): 망령의 이야기를 듣고 묘비 셋에서 그 무덤을 고름. 다섯을 다 찾으면 끝 (names_found, 1막 동안)
class_name VillageNames
extends VillagePlay

const FOUND: String = "names_found"

## 오늘 밤의 망령 {say, stones (첫째가 답)} · 보이는 순서 (stones의 번째)
var ghost: Dictionary = {}
var order: Array[int] = [0, 1, 2]


static func found(night: NightMapLogic) -> int:
	return int(night.flags.get(FOUND, 0))


func _start(rng: RandomNumberGenerator) -> void:
	ghost = village.data.play_data.ghosts[found(village.night)]
	for i in range(order.size() - 1, 0, -1):
		var j: int = rng.randi_range(0, i)
		var kept: int = order[i]
		order[i] = order[j]
		order[j] = kept


## 보이는 i번째 묘비 글
func stone(i: int) -> String:
	return String(ghost.stones[order[i]])


func pick(i: int) -> bool:
	if over:
		return false
	var data: Dictionary = village.data.play_data
	if order[i] != 0:
		_end({}, 0, false, String(data.wrong))
		return false
	var night: NightMapLogic = village.night
	var r: FieldRules = night.rules
	var n: int = found(night) + 1
	night.flags[FOUND] = n
	var loot: Dictionary = {"soul_ash": r.name_ash}
	var line: String = String(data.found)
	if n >= (data.ghosts as Array).size():
		loot["votive_wax"] = r.name_last_wax
		night.suspicion_cut += r.name_last_suspicion
		line = "마지막 촛불이 켜졌다. 회랑에는 이제 아무도 걷지 않는다. (내일 의심 −%d)\n%s" % [r.name_last_suspicion, String(data.last)]
	_end(loot, r.name_favor, true, line)
	return true
