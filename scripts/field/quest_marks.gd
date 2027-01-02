class_name QuestMarks
extends RefCounted
## 받은 의뢰를 밤 지도에 잇는 일: 어느 자리에서 할 수 있나 · 몇 개 했나 · 할 자리가 없으면 하나 놓기.
## 의뢰 목록은 런이 밤마다 넣고 (QuestBoard.night_rows) 저장하지 않음. NightMapLogic이 하나 들고 있음 (night.quests).

## 의뢰 하나에 표시하는 자리 수 (가까운 것부터)
const MAX_MARKS: int = 3

## [{id 일지 id, title, kind "kill"·"fetch"·"rescue"·"fight", foes [적 id], mat, need, base 낮까지 한 수, what 「늑대」, site}]
var rows: Array[Dictionary] = []

var _night: WeakRef


func _init(night: NightMapLogic) -> void:
	_night = weakref(night)


func _n() -> NightMapLogic:
	return _night.get_ref() as NightMapLogic


## 지금까지 한 수 (오늘 밤 것까지)
func have(row: Dictionary) -> int:
	var night: NightMapLogic = _n()
	var n: int = int(row.base)
	match String(row.kind):
		"kill":
			for foe: String in row.foes:
				n += int(night.quest_kills.get(foe, 0))
		"fetch":
			n += int(night.loot.get(String(row.mat), 0))
		"rescue":
			n += night.quest_rescued
		"fight":
			n += 0 if night.recruit_points.has(String(row.site)) else 1  # 이기면 그 자리 표가 지워짐
	return mini(n, int(row.need))


func done(row: Dictionary) -> bool:
	return have(row) >= int(row.need)


var _found: Dictionary = {}
var _found_key: int = 0


## 지도가 그대로인 동안은 같은 답 (화면이 자주 물음)
func state_key() -> int:
	var night: NightMapLogic = _n()
	var open: int = night.pins.values().filter(func(pin: Dictionary) -> bool: return not bool(pin.get("done", false))).size()
	return [night.site, night.minutes, open, night.quest_kills, night.quest_rescued, night.loot, night.visible_sites().size()].hash()


## 이 의뢰를 할 수 있는 자리, 걸어서 가까운 것부터 (보이는 자리가 안개 속보다 먼저)
func sites(row: Dictionary) -> Array[String]:
	var key: int = state_key()
	if key != _found_key:
		_found_key = key
		_found.clear()
	var id: String = "%s:%s:%s" % [row.id, row.mat, row.what]
	if not _found.has(id):
		_found[id] = _search(row)
	var out: Array[String] = []
	out.assign(_found[id])
	return out


func _search(row: Dictionary) -> Array[String]:
	var night: NightMapLogic = _n()
	var near: Array = []
	for at: String in night.pins:
		var pin: Dictionary = night.pins[at]
		if at == "" or bool(pin.get("done", false)) or not night.ring_open(at) or not night.site_open(at) or not fits(row, at, pin):
			continue
		near.append([0 if night.site_visible(at) else 1, roundi((night.map.site(at).pos as Vector2).distance_to(night.map.site(night.site).pos) * 1000.0), at])
	near.sort()
	near = near.slice(0, MAX_MARKS * 2)
	for one: Array in near:  # 지름길처럼 보여도 길이 돌아가면 뒤로
		var way: Dictionary = night.guide_way(String(one[2])) if String(one[2]) != night.site else {"minutes": 0}
		one[1] = int(way.minutes) if not way.is_empty() else 9999 + int(one[1])
	near.sort()
	var out: Array[String] = []
	for one: Array in near.slice(0, MAX_MARKS):
		out.append(String(one[2]))
	return out


func fits(row: Dictionary, at: String, pin: Dictionary) -> bool:
	var night: NightMapLogic = _n()
	match String(row.kind):
		"kill":
			return (pin.battles as Array).any(func(group: String) -> bool:
				return Array(group.split("|", false)).any(func(foe: String) -> bool: return (row.foes as Array).has(foe)))
		"fetch":
			if String(pin.kind) == "gather":
				return Array(night.site_work.gather_list(at)).any(func(entry: String) -> bool: return entry.get_slice(":", 0) == String(row.mat))
			return not (pin.battles as Array).is_empty() and night.fight.drop_count(String(row.mat), at, {"group": String(pin.battles[0]), "kind": String(pin.kind), "grade": "sure"}) > 0
		"rescue":
			return String(pin.kind) == "lost" or String(pin.get("event", "")) == "lost_person"
		"fight":
			return at == String(row.site)
	return false


## 자리 → 의뢰 제목들 (지도의 두루마리 표시). 다 한 의뢰는 빠짐
func marks() -> Dictionary:
	var out: Dictionary = {}
	for row: Dictionary in rows:
		if done(row):
			continue
		for at: String in sites(row):
			if not out.has(at):
				out[at] = []
			(out[at] as Array).append(String(row.title))
	return out


## 한 줄: 「늑대를 치워 주세요: 늑대 1 / 3」
func line(row: Dictionary) -> String:
	if String(row.kind) == "fight":
		return "%s: %s" % [String(row.title), "이겼습니다. 아침에 성으로 옵니다" if done(row) else String(row.what)]
	return "%s: %s %d / %d" % [String(row.title), String(row.what), have(row), int(row.need)]


## 그 아래 작은 줄: 가장 가까운 자리 · 다 했으면 다음에 할 일
func where(row: Dictionary) -> String:
	if done(row):
		match String(row.kind):
			"fetch":
				return "다 모았습니다. 낮에 영주 집에서 넘기십시오"
			"fight":
				return ""
		return "다 했습니다. 새벽에 영주 집에서 보상을 받으십시오"
	var night: NightMapLogic = _n()
	var list: Array[String] = sites(row)
	if list.is_empty():
		return "오늘 밤 지도에는 없습니다. 다른 밤에 나옵니다"
	var at: String = list[0]
	if at == night.site:
		return "바로 여기입니다"
	var side: String = String(((NightMapData.REALMS as Dictionary).get(night.site_realm(at), {}) as Dictionary).get("name", "")).left(1)
	var way: Dictionary = night.guide_way(at)
	var far: String = " %d칸" % ((way.path as Array).size() - 1) if not way.is_empty() else ""
	return "가까운 곳: %s쪽%s%s" % [side, far, " (안개 속)" if not night.site_visible(at) else ""]


## 밤 시작에 한 번: 할 자리가 하나도 없는 의뢰는 이름 없는 자리 하나를 바꿔 놓음 (저장하지 않는 목록이라 핀만 남음)
func place_missing() -> void:
	var night: NightMapLogic = _n()
	if night.west_only:
		return
	for row: Dictionary in rows:
		if done(row) or not sites(row).is_empty() or String(row.kind) == "fight":
			continue
		var at: String = night.pins_maker.errand_site(row)
		if at == "":
			continue
		var pin: Dictionary
		match String(row.kind):
			"kill":
				var foe: String = String(row.foes[0])
				pin = night.pins_maker.make_pin("beast" if foe.begins_with("wolf") else "ruin", at, [] as Array[NightEventData])
				var group: PackedStringArray = []
				for i in clampi(int(row.need) - have(row), 1, 3):
					group.append(foe)
				pin.battles = ["|".join(group)]
			"rescue":
				pin = night.pins_maker.make_pin("lost", at, [] as Array[NightEventData])
			_:
				pin = night.pins_maker.make_pin("gather", at, [] as Array[NightEventData])
		night.pins[at] = pin
		_found_key = 0
