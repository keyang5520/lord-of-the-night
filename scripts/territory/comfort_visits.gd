class_name ComfortVisits
extends RefCounted
## 기분이 나쁜 영지민이 밥을 먹고 분수대 · 조각상 · 영주의 동상에 들름 (residents.md 7-3-1).
## 누가 · 어디로 · 무엇을 얻나만 정함. 걷기는 Logistics (할 일 {"type": "look", "stage": go/look, "uid"}), 말은 chatter.tres look_*
## 다 보기 전에 끊기면 (일자리 바뀜 · 건물이 옮겨지거나 헐림 · 퇴근) 기분은 안 오르고, 그날은 다시 안 감 (p.look_day)


static func is_look(a: Dictionary) -> bool:
	return String((a.get("task", {}) as Dictionary).get("type", "")) == "look"


## 앞에 서서 보는 중인가 (걷는 중은 아님)
static func looking(a: Dictionary) -> bool:
	return is_look(a) and String(a.task.stage) == "look"


## 볼 수 있는 곳인가: 다 지은 셋 가운데 하나
static func open_place(t: TerritoryLogic, b: Dictionary) -> bool:
	return t.rules.look_seats.has(String(b.get("id", ""))) and int(b.days_left) == 0 and not t.is_pending_site(b)


## 밥을 막 먹은 이 사람이 들를 사람인가 (배가 아직 고프면 밥이 먼저)
static func wants(t: TerritoryLogic, p: Dictionary) -> bool:
	if int(p.get("look_day", -1)) == t.day or int(p.satiety) < t.meal_line or t.wages.striking(p) or t.book.works_in(p, "night"):
		return false
	return t.book.can_work_today(p) and not t.book.is_sick(p) and not t.book.is_hurt(p) and t.book.mood(p) < t.rules.look_mood_below


## 영주의 동상이 달갑지 않은 사람: 거기서는 기분이 안 오름
static func sour(t: TerritoryLogic, p: Dictionary) -> bool:
	return t.book.attitude(p) in ["scared", "grudge"]


## 갈 곳 {uid, spot}: 자리가 남은 곳 가운데 걸어서 가장 가까운 곳. 겁먹음 · 원망은 영주의 동상을 맨 뒤로. 없으면 {}
static func choose(t: TerritoryLogic, p: Dictionary, from: Vector2i) -> Dictionary:
	var start: Vector2i = from if t.logistics.walkable(from) else t.logistics.nearest_walkable(from)
	var avoid: bool = sour(t, p)
	var best: Dictionary = {}
	var least: int = 0
	for b: Dictionary in t.buildings:
		if not open_place(t, b):
			continue
		var spot: Vector2i = _free_spot(t, b, start)
		if spot.x < 0:
			continue
		var far: int = t.logistics.path_between(start, spot).size() + (100000 if avoid and b.id == "lord_statue" else 0)
		if best.is_empty() or far < least:
			best = {"uid": int(b.uid), "spot": spot}
			least = far
	return best


## 비어 있고 걸어갈 수 있는 서는 칸: 앞줄 가운데부터, 옆, 뒤 순서. 자리가 다 찼으면 (−1, −1)
static func _free_spot(t: TerritoryLogic, b: Dictionary, start: Vector2i) -> Vector2i:
	var used: Array[Vector2i] = []
	for a: Dictionary in t.logistics.agents.values():
		if is_look(a) and int(a.task.uid) == int(b.uid):
			used.append(a.cell if (a.path as Array).is_empty() else (a.path as Array)[-1])
	if used.size() >= int(t.rules.look_seats[b.id]):
		return Vector2i(-1, -1)
	var rect := Rect2i(b.pos, TerritoryLogic.building_data(b.id).size)
	var front: Array[Vector2i] = []
	var sides: Array[Vector2i] = []
	var back: Array[Vector2i] = []
	for i in rect.size.x:
		var x: int = rect.position.x + rect.size.x / 2 + (i / 2 if i % 2 == 0 else -(i + 1) / 2)
		front.append(Vector2i(x, rect.end.y))
		back.append(Vector2i(x, rect.position.y - 1))
	for y in range(rect.end.y - 1, rect.position.y - 1, -1):
		sides.append(Vector2i(rect.position.x - 1, y))
		sides.append(Vector2i(rect.end.x, y))
	for c: Vector2i in front + sides + back:
		if not used.has(c) and t.logistics.walkable(c) and not t.logistics.path_between(start, c).is_empty():
			return c
	return Vector2i(-1, -1)


## 보는 시간 (분): 겁먹은 사람은 영주의 동상 앞에서 일찍 가 버림
static func minutes(t: TerritoryLogic, p: Dictionary, b: Dictionary) -> int:
	return t.rules.look_minutes_scared if b.id == "lord_statue" and t.book.attitude(p) == "scared" else t.rules.look_minutes


## 말풍선 열쇠 (chatter.tres). "" = 말 없음
static func line_key(t: TerritoryLogic, p: Dictionary, b: Dictionary) -> String:
	if b.id != "lord_statue":
		return "look_" + String(b.id)
	match t.book.attitude(p):
		"worship":
			return "look_lord_worship"
		"grudge":
			return "look_lord_grudge"
		"scared":
			return ""
	return "look_lord"


## 다 봄: 기분 +3을 줬으면 true
static func finish(t: TerritoryLogic, p: Dictionary, b: Dictionary) -> bool:
	if b.id == "lord_statue" and sour(t, p):
		return false
	t.book.add_memory_text(p, "look:" + String(b.id), "%s 보고 옴" % BattleTypes.josa(place_name(b), "을", "를"), t.rules.look_mood, t.rules.look_mood_days)
	return true


## 이유 글은 레벨 이름 (은빛 동상 …)이 아니라 늘 같은 이름
static func place_name(b: Dictionary) -> String:
	return TerritoryLogic.building_data(String(b.id)).display_name


## 상태창의 하는 일 글 (들르는 중이 아니면 "")
static func text(t: TerritoryLogic, p: Dictionary) -> String:
	var a: Dictionary = t.logistics.agents.get("p:%d" % int(p.id), {})
	if not is_look(a):
		return ""
	var b: Dictionary = t.by_uid(int(a.task.uid))
	if b.is_empty():
		return ""
	return BattleTypes.josa(place_name(b), "을", "를") + (" 바라보는 중" if looking(a) else " 보러 가는 중")
