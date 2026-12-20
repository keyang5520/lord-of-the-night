class_name NightSuspicion
extends RefCounted
## 의심 10구간이 그 밤 이웃 영지에 거는 것 (C-161, field.md · residents.md 10장). NightMapLogic이 들고 있고, 런(RunState)이 밤 시작 때 채움.
## 남작의 끄나풀 (40↑, 동 첫 전투) · 현상금 사냥꾼 (80↑, 영지마다 첫 전투) · 수도원 적 +레벨 (70↑) · 수도원의 종 (90↑, 순찰대 핀 +1) ·
## 늑대 거래 (서재에서 고른 그 밤: 서 영지 시야 +1칸 또는 서 전투 한 번 늑대 지원)

## 그 밤 시작 때 의심 (보기 · 툴팁용)
var value: int = 0
## 켜진 효과
var spy: bool = false
var bounty: bool = false
var south_level: int = 0
var bell: bool = false
## 늑대 거래 ("" 없음 · "sight" · "ally") · 늑대 지원을 썼나
var wolf: String = ""
var wolf_used: bool = false
## 적 id (FieldRules)
var spy_enemy: String = "baron_spy"
var bounty_enemy: String = "bounty_hunter"
## 이 밤 첫 전투를 치른 영지 {영지: true}
var fought: Dictionary = {}
## 이 밤 잡은 수 (밤 끝에 런이 영지로: 의심 − · 금화 · 수배서 조각)
var spies_caught: int = 0
var hunters_caught: int = 0
## 의심 구간 사건 (C-162): 은 십자가를 그대로 둠 → 출발 칸 옆 길 하나 막힘 (막힌 길 열쇠 "a|b") · 현상금 사냥꾼 유인 핀 (자리 · 이겼나)
var cross: bool = false
var blocked_road: String = ""
var lure: bool = false
var lure_site: String = ""
var lure_won: bool = false
## 유인 핀 적 무리 · 자리 (출발 칸에서 길로 n칸 안, 런이 TerritoryRules에서 넣음)
var lure_group: String = "bounty_hunter|vigilante"
var lure_steps: int = 2


## 이 영지 전투의 적 무리에 섞을 것: 그 영지 이 밤 첫 전투일 때만 (결전 제외). 섞은 것 {spy, bounty} ({} = 없음).
## 5칸이 다 찼으면 마지막 적을 바꿈
func add_extras(realm: String, enemies: Array[String]) -> Dictionary:
	if realm == "" or fought.has(realm):
		return {}
	fought[realm] = true
	var added: Dictionary = {}
	if spy and realm == "east":
		_put(enemies, spy_enemy)
		added.spy = true
	if bounty:
		_put(enemies, bounty_enemy)
		added.bounty = true
	return added


func _put(enemies: Array[String], id: String) -> void:
	if enemies.size() >= 5:
		enemies[-1] = id
	else:
		enemies.append(id)


## 전투를 이김: 섞인 것을 잡은 셈
func won(added: Dictionary) -> void:
	if bool(added.get("spy", false)):
		spies_caught += 1
	if bool(added.get("bounty", false)):
		hunters_caught += 1


## 그 영지 적 레벨 + (남 수도원 70↑)
func level_bonus(realm: String) -> int:
	return south_level if realm == "south" else 0


## 그 영지 시야 + (늑대 거래 「시야」)
func sight_bonus(realm: String) -> int:
	return 1 if wolf == "sight" and realm == "west" else 0


## 서 영지 전투에 늑대 지원 (한 번): 쓰면 "wolf", 아니면 ""
func take_ally(realm: String) -> String:
	if wolf != "ally" or wolf_used or realm != "west":
		return ""
	wolf_used = true
	return "wolf"


func to_dict() -> Dictionary:
	return {"value": value, "spy": spy, "bounty": bounty, "south_level": south_level, "bell": bell, "wolf": wolf, "wolf_used": wolf_used,
		"spy_enemy": spy_enemy, "bounty_enemy": bounty_enemy, "fought": fought.duplicate(), "spies_caught": spies_caught, "hunters_caught": hunters_caught,
		"cross": cross, "blocked_road": blocked_road, "lure": lure, "lure_site": lure_site, "lure_won": lure_won}


static func from_dict(d: Dictionary) -> NightSuspicion:
	var s := NightSuspicion.new()
	s.value = int(d.get("value", 0))
	s.spy = bool(d.get("spy", false))
	s.bounty = bool(d.get("bounty", false))
	s.south_level = int(d.get("south_level", 0))
	s.bell = bool(d.get("bell", false))
	s.wolf = String(d.get("wolf", ""))
	s.wolf_used = bool(d.get("wolf_used", false))
	s.spy_enemy = String(d.get("spy_enemy", s.spy_enemy))
	s.bounty_enemy = String(d.get("bounty_enemy", s.bounty_enemy))
	s.fought = d.get("fought", {}).duplicate()
	s.spies_caught = int(d.get("spies_caught", 0))
	s.hunters_caught = int(d.get("hunters_caught", 0))
	s.cross = bool(d.get("cross", false))
	s.blocked_road = String(d.get("blocked_road", ""))
	s.lure = bool(d.get("lure", false))
	s.lure_site = String(d.get("lure_site", ""))
	s.lure_won = bool(d.get("lure_won", false))
	return s
