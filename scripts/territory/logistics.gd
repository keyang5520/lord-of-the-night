class_name Logistics
extends RefCounted
## 자원 · 상한 · 생산 · 건설 (logistics.md, C-059 운반 없는 생산). TerritoryLogic이 들고 있고, 화면 없이 분 단위로 돌아간다.
##
## - 자원: 영지 전체에 하나의 수 (위치 · 더미 · 짐 없음). 상한 = 영주 집 기본(cellar_storage) + 창고들의 합 (창고 레벨 · 채 수).
##   금화 · 피는 따로 (피 상한은 영주 집 레벨). 재료 아이템(약초 · 가죽 …)은 상한 없이 items.
## - 생산: 칸에 앉은 영지민이 건물 안에서 일하고, 작업 1번이 끝나면 결과가 바로 자원에 (원료도 자원에서 바로 빠짐).
##   결과 자원이 상한이면 그 건물은 멈춤 (「창고 가득」).
## - 넘침: 생산 밖에서 한꺼번에 들어온 것(밤 전리품 · 보상 · 철거 · 창고 철거)이 상한을 넘으면 자원이 상한 위로 올라가고
##   overflowing()이 true → 화면이 게임 시계를 멈추고 「넘친 물건」 창 (discard로 버려 맞춤).
## - 건설: 건축소 칸에 앉은 영지민(건축공)이 현장까지 걸어가 혼자 지음 (현장 하나에 한 명, 주문 순서대로).
## - 영지민 걷기 (residents.md 7-1): 칸 영지민은 근무 시작에 집 → 건물로, 배고프면 먹을 곳으로. 길은 AStarGrid2D.
## 1분 = tick(). 근무가 끝나면 end_day()가 영지민을 집 문까지 걸려 보냄 (C-078 퇴근 걷기, 저녁엔 walk_tick). 새 집에 들어간 노는 사람도 walk_home으로 걸어감.

## 영주 집 (문 열쇠)
const CASTLE: int = 0
## 상한이 있는 자원 (나머지 재료 아이템은 상한 없이 items)
const STORED: Array[String] = ["wood", "stone", "plank", "brick", "ore", "steel", "grain", "flour", "fish", "meat", "fruit", "smoked",
	"beast_sinew", "ledger_scrap", "faded_scripture", "ore_husk", "moon_herb", "shadow_silk", "moon_fang", "soul_ash", "votive_wax", "mana_ore", "rune_stone", "alch_oil", "mana_stone", "arcane_ink", "realm_mark"]  # 연구 재료 4 (C-154) + 마법 재료 (C-112)
## 바로 들어오고 바로 빠지는 것 (상한 표 밖)
const IMMEDIATE: Array[String] = ["gold", "blood"]
## 못 지나가는 땅: 성 · 포탈 · 버섯 동굴 · 철광맥 · 물 · 절벽 · 성벽 · 나무(F) · 돌(R) (C-059) + 보라 늪 (C-018). 건물 · 폐허는 따로
const SOLID: Array[String] = ["C", "P", "M", "I", "W", "#", "B", "X", "V", "U", "K", "D", "T", "J", "Y", "L", "N", "F", "R"]

var _t: WeakRef
## 자원 → 가진 수 (상한을 넘을 수 있음 = 넘침)
var stock_of: Dictionary = {}
## 넘침 창에 보여 줄 「들어오려는 양」: 자원 → 수 (넘침이 풀리면 비움)
var incoming: Dictionary = {}
## 지도 위에서 일하는 영지민: "p:<id>" → {key, kind ("seat"), who, home (앉은 건물 uid), cell, path, step, step_cost, task, work, wait, eff}
## 이름 있는 동료 (C-230): "h:<모험가 id>" → kind "stroll" (쉬기) · "post" (낮 일 자리와 그 둘레를 오감, C-290) · "home" (집으로). who = 모험가 한 명
var agents: Dictionary = {}
## 줄 선 순서표 (C-213): 자리가 없을 때 받은 번호가 작은 사람부터 앉음
var _ticket: int = 0
## 저장에서 읽었지만 아직 되살리지 못한 사람 자리 (C-242): 동료 · 관리인은 런이 목록을 채운 뒤 restore_agents. 그 사이 저장해도 같이 씀
var _saved_agents: Array = []
## 채울 수 (C-303): 자원 → 수 (−1 = ∞). 안 정했으면 rules.keep_default. 같은 것을 만드는 건물이 같이 씀. 저장함
var keep_goal: Dictionary = {}
## 산책 (C-197) 주사위: 게임 결과에 안 섞이게 따로
var _stroll_rng := RandomNumberGenerator.new()
## 방금 옮긴 건물에서 일하던 영지민 id (화면이 「!?」를 띄우고 비움, C-188)
var startled: Array[int] = []
## 이 시간에 실제로 일한 영지민 id → 건물 uid (부상 판정, 저장 안 함)
var _worked: Dictionary = {}
## 분수대 · 동상 앞의 일 (ComfortVisits, 화면이 꺼내 감): [{pid, key}] 말풍선 · [{cell, text}] 떠오르는 「기분 +3」
var look_lines: Array[Dictionary] = []
var look_pops: Array[Dictionary] = []
## 한 번이라도 생긴 재고 자원 (자원 바 펼침 목록은 이것만 보임, C-079): 자원 → true
var seen: Dictionary = {}
## 오늘 06:00부터 들어온 양 · 나간 양 (펼침 목록 줄 툴팁 「오늘 +14 · −6」, C-079): 자원 → 수
var today_in: Dictionary = {}
var today_out: Dictionary = {}
## 지난 7일 하루 순증 (창고 창 7일 막대, C-181): {자원: [가장 오래된 … 어제]}
var history: Dictionary = {}
const HISTORY_DAYS: int = 7
## 입고 알림 (화면이 건물 위에 "+1 나무"로 띄우고 비움): [{res, n, pos: Vector2}]
var deposits: Array[Dictionary] = []
## 이번 분에 생긴 보고 문장. TerritoryLogic.work_hour가 가져감
var lines: Array[String] = []
## 길 다시 만들기 (건물 · 철거가 바뀌면)
var dirty: bool = true
var _astar: AStarGrid2D = AStarGrid2D.new()
var _doors: Dictionary = {}


func _init(territory: TerritoryLogic) -> void:
	_t = weakref(territory)


func _terr() -> TerritoryLogic:
	return _t.get_ref()


func _rules() -> TerritoryRules:
	return _terr().rules


# ── 자원 · 상한 (C-059 1장) ─────────────────────────────

## 가진 양 (재료 아이템은 items)
func stock(res: String) -> int:
	if not STORED.has(res):
		return int(_terr().items.get(res, 0))
	return int(stock_of.get(res, 0))


## 상한 = 영주 집 기본 + 다 지은 창고마다 레벨 칸. 상한이 없는 자원은 -1
func capacity(res: String) -> int:
	if not STORED.has(res):
		return -1
	var t: TerritoryLogic = _terr()
	var from_stores: int = 0
	for b in t.buildings:
		if b.days_left == 0 and b.id == "storehouse":
			from_stores += TerritoryLogic.building_data(b.id).storage_cap(res, int(b.get("level", 1)))
	return int(_rules().cellar_storage.get(res, 0)) + from_stores


## 상한까지 남은 칸 (상한 없는 자원은 아주 큼)
func room(res: String) -> int:
	var cap: int = capacity(res)
	return 1 << 30 if cap < 0 else maxi(cap - stock(res), 0)


func put_item(res: String, n: int) -> void:
	if n == 0:
		return
	if not STORED.has(res):
		_terr().items[res] = maxi(int(_terr().items.get(res, 0)) + n, 0)
		if n > 0:
			_terr().unlocks.note_res(res, int(_terr().items[res]))  # 처음 얻은 재료 (C-148)
		if int(_terr().items[res]) == 0:
			_terr().items.erase(res)
		return
	var before: int = int(stock_of.get(res, 0))
	stock_of[res] = maxi(before + n, 0)
	var moved: int = int(stock_of[res]) - before
	if moved > 0:
		_terr().unlocks.note_res(res, int(stock_of[res]))  # 처음 얻은 자원 · 최대치 (C-148)
		today_in[res] = int(today_in.get(res, 0)) + moved
		seen[res] = true
	elif moved < 0:
		today_out[res] = int(today_out.get(res, 0)) - moved
	if int(stock_of[res]) == 0:
		stock_of.erase(res)


## 한꺼번에 들어옴 (밤 전리품 · 보상 · 사건 · 철거): 상한을 넘어도 다 들어오고 넘침 창이 뜸 (자동으로 버리지 않음)
func add(res: String, n: int) -> void:
	if n <= 0:
		return
	put_item(res, n)
	_terr().settle_pending_sites()  # 예비 현장 비용이 다 모였으면 한꺼번에 차감 (C-116)
	if STORED.has(res) and stock(res) > capacity(res):
		incoming[res] = int(incoming.get(res, 0)) + n


## 생산 (건물 작업): 상한까지만 들어감. 들어간 수. 예비 현장 비용이 다 모였으면 한꺼번에 차감 (C-116)
func produce(res: String, n: int) -> int:
	var put: int = mini(n, room(res))
	put_item(res, put)
	if put > 0:
		_terr().settle_pending_sites()
	return put


## 바로 빠짐 (비용 · 사건 · 테스트)
func remove(res: String, n: int) -> void:
	put_item(res, -mini(n, stock(res)))
	_settle(res)


## 합계를 바로 맞춤 (wood = 10 같은 대입)
func set_total(res: String, value: int) -> void:
	var now: int = stock(res)
	if value > now:
		add(res, value - now)
	elif value < now:
		remove(res, now - value)


# ── 자원 바 묶음 (C-079) ───────────────────────────────

## 자원 바 묶음 칸 순서: 피 · 금화 · 나무류 · 돌류 · 금속류 · 식량 · 마법 (C-112) (+ 묶음에 없는 재고가 있으면 「그 밖」)
const BAR_GROUPS: Array[String] = ["blood", "gold", "wood", "stone", "metal", "food", "magic"]
const GROUP_NAMES: Dictionary = {"blood": "피", "gold": "금화", "wood": "나무류", "stone": "돌류", "metal": "금속류", "food": "식량", "magic": "재료", "other": "그 밖"}


## 이 자원의 묶음 칸 (피 · 금화는 자기 칸, 음식 · 빵은 식량, 묶음에 없으면 "other")
func group_of(res: String) -> String:
	if res in ["blood", "gold"]:
		return res
	if res in ["food", "bread", "dishes"]:
		return "food"
	for g: String in _rules().resource_groups:
		if (_rules().resource_groups[g] as Array).has(res):
			return g
	return "other"


## 묶음 안의 재고 자원 (줄 순서). "other" = 어느 묶음에도 없는 재고 자원
func group_items(group: String) -> Array[String]:
	var list: Array[String] = []
	if group == "other":
		for res: String in STORED:
			if group_of(res) == "other":
				list.append(res)
		return list
	for res in _rules().resource_groups.get(group, []):
		list.append(String(res))
	return list


## 묶음 칸 숫자: 묶음 합계 (식량 = 음식 인분 + 과일, 피 · 금화는 그대로)
func group_total(group: String) -> int:
	var t: TerritoryLogic = _terr()
	match group:
		"blood":
			return t.blood
		"gold":
			return t.gold
		"food":
			return t.edible()
	var n: int = 0
	for res: String in group_items(group):
		n += stock(res)
	return n


## 펼침 목록에 보일 줄 (한 번도 생긴 적 없는 자원은 숨김)
func group_rows(group: String) -> Array[String]:
	return group_items(group).filter(func(res: String) -> bool: return seen.has(res) or stock(res) > 0)


## 묶음 안이 전부 숨김인가 (칸이 흐림). 식량은 음식이 있으면 늘 보임
func group_empty(group: String) -> bool:
	if group in ["blood", "gold"]:
		return false
	if group == "food" and _terr().edible() > 0:
		return false
	return group_rows(group).is_empty()


## 줄 툴팁: 「나무 22 / 100 · 오늘 +14 · −6」
func row_tip(res: String) -> String:
	var cap: int = capacity(res)
	return "%s %d%s · 오늘 +%d · −%d" % [_terr().material_label(res), stock(res), " / %d" % cap if cap >= 0 else "",
		int(today_in.get(res, 0)), int(today_out.get(res, 0))] + bound_line(res)


## 기다리는 예비 현장에 필요한 양 한 줄 (C-116): 「\n기다리는 현장에 필요 20」, 없으면 ""
func bound_line(res: String) -> String:
	var n: int = _terr().pending_need_total(res)
	return "\n기다리는 현장에 필요 %d" % n if n > 0 else ""


## 이 자원을 만드는 다 지은 건물 uid (줄을 누르면 카메라가 차례로, C-079). 식당 요리 "dishes" = 식당 · 빵 "bread" = 빵집
func producers(res: String) -> Array[int]:
	var list: Array[int] = []
	for b in _terr().buildings:
		if int(b.days_left) != 0:
			continue
		if produce_res(b) == res or (res == "dishes" and b.id == "canteen") or (res == "bread" and b.id == "bakery"):
			list.append(int(b.uid))
	return list


## 06:00: 오늘 들어온 · 나간 양을 0으로
func start_day() -> void:
	var keys: Dictionary = {}
	for res: String in today_in:
		keys[res] = true
	for res: String in today_out:
		keys[res] = true
	for res: String in history:
		keys[res] = true
	for res: String in keys:  # 어제 순증을 7일 줄 끝에 (C-181)
		var line: Array = history.get(res, [])
		line.append(int(today_in.get(res, 0)) - int(today_out.get(res, 0)))
		while line.size() > HISTORY_DAYS:
			line.pop_front()
		history[res] = line
	today_in.clear()
	today_out.clear()


# ── 넘침 (C-059 1장) ───────────────────────────────────

## 상한을 넘은 자원이 있나 (게임 시계가 멈추고 「넘친 물건」 창)
func overflowing() -> bool:
	for res: String in stock_of:
		if stock(res) > capacity(res):
			return true
	return false


## 넘침 창 줄: [{res, now, cap, incoming, over}] (넘친 자원만)
func overflow_rows() -> Array[Dictionary]:
	var rows: Array[Dictionary] = []
	for res: String in STORED:
		var now: int = stock(res)
		var cap: int = capacity(res)
		if now > cap:
			rows.append({"res": res, "now": now - mini(int(incoming.get(res, 0)), now), "cap": cap, "incoming": mini(int(incoming.get(res, 0)), now), "over": now - cap})
	return rows


## 버리기 (넘침 창 − 버튼 · 숫자): 창고에 있던 것이든 들어오려는 것이든 같은 수에서 뺌
func discard(res: String, n: int) -> void:
	remove(res, n)


## 상한 안으로 들어오면 「들어오려는 양」 표시를 지움
func _settle(res: String) -> void:
	if incoming.has(res) and stock(res) <= capacity(res):
		incoming.erase(res)


# ── 길 ────────────────────────────────────────────────

func _rebuild() -> void:
	var t: TerritoryLogic = _terr()
	var size: Vector2i = t.map.size()
	_astar = AStarGrid2D.new()
	_astar.region = Rect2i(Vector2i.ZERO, size)
	_astar.cell_size = Vector2.ONE
	_astar.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	_astar.default_compute_heuristic = AStarGrid2D.HEURISTIC_EUCLIDEAN
	_astar.default_estimate_heuristic = AStarGrid2D.HEURISTIC_EUCLIDEAN
	_astar.update()
	# 땅 (256×256도 한 번에: 건물 찾기 없이 지도 글자만 보고, 건물·폐허는 아래에서 덮음, C-010)
	for y in size.y:
		var row: String = t.map.rows[y]
		for x in size.x:
			_set_ground(Vector2i(x, y), row[x], t)
	for b in t.buildings:
		var r := Rect2i(b.pos, TerritoryLogic.building_data(b.id).size)
		for y in range(r.position.y, r.end.y):
			for x in range(r.position.x, r.end.x):
				if _astar.is_in_boundsv(Vector2i(x, y)):
					_astar.set_point_solid(Vector2i(x, y), true)
	for r: Dictionary in t.map.ruins:
		if r.building == "" or t.cleared_ruins.has(r.id):
			continue
		var rs: Vector2i = ClearWork.ruin_size(r)
		for y in rs.y:
			for x in rs.x:
				_astar.set_point_solid(Vector2i(int(r.x) + x, int(r.y) + y), true)
	_doors.clear()
	dirty = false


## 한 칸의 땅 → 길찾기 (못 지나감 · 도로는 빠름). 철거한 나무 · 돌 칸은 빈 땅
func _set_ground(c: Vector2i, map_ch: String, t: TerritoryLogic) -> void:
	var g: String = map_ch
	if (g == "F" or g == "R") and t.cleared.has("%d,%d" % [c.x, c.y]):
		g = "."
	_astar.set_point_solid(c, g in SOLID)
	var weight: float = 1.0
	if ClearWork.is_road(t, c):
		weight = 1.0 / ClearWork.road_speed(t)  # 도로 위 걷기 ×1.5 (C-052): 길찾기도 도로를 고름
	_astar.set_point_weight_scale(c, weight)


## 철거해 빈 땅이 된 칸 하나만 길찾기에 반영 (전체를 다시 만들지 않음)
func refresh_cell(c: Vector2i) -> void:
	if dirty or _astar == null or not _astar.is_in_boundsv(c):
		return
	_set_ground(c, _terr().map.tile(c), _terr())
	_doors.clear()


func walkable(pos: Vector2i) -> bool:
	if dirty:
		_rebuild()
	return _astar.is_in_boundsv(pos) and not _astar.is_point_solid(pos)


## 가장 가까운 걸을 수 있는 칸 (pos 자신 포함, 반경 6)
func nearest_walkable(pos: Vector2i) -> Vector2i:
	if walkable(pos):
		return pos
	for r in range(1, 7):
		var best := Vector2i(-1, -1)
		for y in range(pos.y - r, pos.y + r + 1):
			for x in range(pos.x - r, pos.x + r + 1):
				var c := Vector2i(x, y)
				if walkable(c) and (best.x < 0 or Vector2(c).distance_to(pos) < Vector2(best).distance_to(pos)):
					best = c
		if best.x >= 0:
			return best
	return pos


## 네모 rect 둘레의 걸을 수 있는 칸 (아래 가운데가 먼저 = 앞문)
func _door_of_rect(rect: Rect2i) -> Vector2i:
	var cx: float = rect.position.x + rect.size.x / 2.0 - 0.5
	var ring: Array[Vector2i] = []
	for x in range(rect.position.x - 1, rect.end.x + 1):
		ring.append(Vector2i(x, rect.end.y))
		ring.append(Vector2i(x, rect.position.y - 1))
	for y in range(rect.position.y, rect.end.y):
		ring.append(Vector2i(rect.position.x - 1, y))
		ring.append(Vector2i(rect.end.x, y))
	var best := Vector2i(-1, -1)
	var best_score: float = INF
	for c in ring:
		if not walkable(c):
			continue
		var score: float = absf(c.x - cx) + (0.0 if c.y == rect.end.y else 3.0)
		if score < best_score:
			best_score = score
			best = c
	return best if best.x >= 0 else nearest_walkable(Vector2i(rect.get_center()))


## 건물 앞 칸 (uid 0 = 영주 집)
func door(uid: int) -> Vector2i:
	if dirty:
		_rebuild()
	if _doors.has(uid):
		return _doors[uid]
	var t: TerritoryLogic = _terr()
	var rect := Rect2i()
	if uid == CASTLE:
		var c: Vector2 = t.castle_center()
		rect = Rect2i(Vector2i(roundi(c.x) - 2, roundi(c.y) - 2), Vector2i(4, 4))
	else:
		var b: Dictionary = t.by_uid(uid)
		if b.is_empty():
			return door(CASTLE)
		rect = Rect2i(b.pos, TerritoryLogic.building_data(b.id).size)
	_doors[uid] = _door_of_rect(rect)
	return _doors[uid]


## 포탈(갈림길) 앞
func portal_door() -> Vector2i:
	if dirty:
		_rebuild()
	if not _doors.has(-1):
		var rect: Rect2i = _terr().map.portal_rect()
		_doors[-1] = _door_of_rect(rect) if rect.size != Vector2i.ZERO else door(CASTLE)
	return _doors[-1]


## 건물을 옮긴 뒤 (C-072): 길찾기를 다시 만들고, 옛 문 앞에 있던 그 건물 사람은 새 문 앞으로 바로,
## 옛 문으로 걸어가던 사람 · 건축공은 새 문으로 길을 다시 찾음
## 이 건물 앞에 그려지는 사람 (C-244): 지도 위를 걷지 않고 (agents 밖) 안에서 자지도 않는데, 쉬는 자리 (rest_door와 같은 순서: 집 → 서 있는 곳)가 이 건물
func standing_at(uid: int) -> Array[Dictionary]:
	var t: TerritoryLogic = _terr()
	var out: Array[Dictionary] = []
	for p: Dictionary in t.book.people:
		if agents.has("p:%d" % int(p.id)) or t.book.asleep_inside(p):
			continue
		var at: int = 0
		if int(p.get("home", 0)) != 0 and not t.by_uid(int(p.home)).is_empty():
			at = int(p.home)
		elif int(p.get("stand", 0)) != 0 and not t.by_uid(int(p.stand)).is_empty():
			at = int(p.stand)
		if at == uid:
			out.append(p)
	return out


## 건물을 옮김 (C-188 · C-244): 사람은 건물을 따라가지 않음. stood = 옮기기 전 그 건물 앞에 그려지던 사람 (standing_at)
func building_moved(uid: int, old_door: Vector2i, stood: Array[Dictionary] = []) -> void:
	dirty = true
	_doors.clear()
	var new_door: Vector2i = door(uid)
	startled.clear()
	var site: Dictionary = _terr().by_uid(uid)
	for a: Dictionary in agents.values():  # 짓던 건축공: 새 현장 둘레로 걸어가 이어 지음 (걷는 동안은 진행 없음)
		if String((a.task as Dictionary).get("type", "")) != "build" or int((a.task as Dictionary).get("uid", -1)) != uid or site.is_empty():
			continue
		var standing: bool = (a.path as Array).is_empty() or bool((a.task as Dictionary).get("around", false))
		a.task.around = false
		var went: bool = false
		for spot in _site_spots(site).slice(0, 3):
			if _go(a, spot) and (a.cell == spot or not (a.path as Array).is_empty()):
				went = true
				break
		if not went and not _go(a, new_door):
			_snap(a, new_door)
		if standing and not (a.path as Array).is_empty():
			a.daze = _rules().move_daze_min
			if String(a.key).begins_with("p:"):
				startled.append(int(a.who.id))
	for p: Dictionary in stood:  # 건물 앞에 서 있던 사람: 옛 문에 남았다가 새 문까지 걸어감 (일시정지면 그대로)
		var key: String = "p:%d" % int(p.id)
		if agents.has(key):
			continue
		var a: Dictionary = {"key": key, "kind": "home", "who": p, "home": int(p.get("home", 0)), "cell": old_door, "path": [] as Array[Vector2i],
			"step": 0.0, "step_cost": 0.0, "task": {"type": "home"}, "work": 0.0, "wait": 0, "eff": 1.0}
		agents[key] = a
		_to_home(a)  # 길이 없으면 빠짐 → 새 문 앞에 그려짐
	if new_door == old_door:
		return
	for a: Dictionary in agents.values():
		if String((a.task as Dictionary).get("type", "")) == "build" and int((a.task as Dictionary).get("uid", -1)) == uid:
			continue
		if a.kind == "hurt" and int(a.task.uid) == uid and String(a.task.stage) == "eat":  # 치료소 안에 있음: 건물과 같이
			_snap(a, new_door)
			continue
		if ComfortVisits.is_look(a) and int(a.task.uid) == uid:  # 보던 것이 옮겨짐: 그만 보고 하던 일로
			_clear_task(a)
			continue
		var mine: bool = int(a.home) == uid or int((a.task as Dictionary).get("uid", -1)) == uid or _guest_uid(a) == uid
		var here: bool = (a.path as Array).is_empty() and mine and a.cell == old_door
		if not here and ((a.path as Array).is_empty() or (a.path as Array)[-1] != old_door):
			continue
		if not here and _turn_to(a, new_door):
			continue  # 옛 문으로 걷던 사람: 딛던 걸음은 마저, 그다음부터 새 문으로
		if not _go(a, new_door):
			_snap(a, new_door)  # 길이 막힘: 바로 옮김
		elif here:  # 일하다 건물이 사라짐 (C-188): 「!?」 잠깐 멈췄다가 새 문으로 걸어감 (하던 일은 그대로 이어짐)
			a.daze = _rules().move_daze_min
			if String(a.key).begins_with("p:"):
				startled.append(int(a.who.id))


## 길이 아예 없음: 바로 그 칸에
func _snap(a: Dictionary, at: Vector2i) -> void:
	a.cell = at
	a.path = [] as Array[Vector2i]
	a.step = 0.0
	a.step_cost = 0.0


## 걷던 사람의 길만 바꿈 (C-244): 지금 딛는 칸 (path[0])은 그대로, 거기서 target까지. step · step_cost 그대로. 못 바꾸면 false
func _turn_to(a: Dictionary, target: Vector2i) -> bool:
	if (a.path as Array).is_empty():
		return false
	var next: Vector2i = a.path[0]
	if not walkable(next) or not walkable(target):
		return false
	var rest: Array[Vector2i] = _astar.get_id_path(next, target)
	if rest.is_empty() or rest[-1] != target:
		return false
	a.path = rest
	return true


## a를 target으로 보냄. 못 가면 false
func _go(a: Dictionary, target: Vector2i) -> bool:
	if a.cell == target:
		a.path = []
		return true
	if not walkable(a.cell):
		a.cell = nearest_walkable(a.cell)
	if not walkable(target):
		return false
	var path: Array[Vector2i] = _astar.get_id_path(a.cell, target)
	if path.size() < 2:
		return a.cell == target
	path.remove_at(0)
	a.path = path
	_next_step(a)
	return true


## 두 칸 사이를 걷는 길 (없으면 빈 배열)
func path_between(from: Vector2i, to: Vector2i) -> Array[Vector2i]:
	if dirty:
		_rebuild()
	if not walkable(from) or not walkable(to):
		return []
	return _astar.get_id_path(from, to)


func _next_step(a: Dictionary) -> void:
	if (a.path as Array).is_empty():
		return
	var d: Vector2i = a.path[0] - a.cell
	var cost: float = 1.4142 if d.x != 0 and d.y != 0 else 1.0
	if ClearWork.is_road(_terr(), a.path[0]) and ClearWork.is_road(_terr(), a.cell):
		cost /= ClearWork.road_speed(_terr())  # 도로에서 도로로 걸으면 빠름 (C-052)
	if _scared_near_castle(a):  # 태도 「겁먹음」: 영주 집 가까이선 서둘러 지나감 (C-158)
		cost /= 1.0 + _rules().attitude_scared_walk
	cost *= float(a.get("slow", 1.0))  # 산책은 느긋하게 (C-197)
	a.step_cost = cost
	a.step = cost


## 겁먹은 영지민이 영주 집 gaze_radius칸 안에 있나
func _scared_near_castle(a: Dictionary) -> bool:
	var t: TerritoryLogic = _terr()
	if not String(a.get("key", "")).begins_with("p:") or Vector2(a.cell).distance_to(t.castle_center()) > _rules().gaze_radius:
		return false
	return t.book.attitude_now(a.who) == "scared"


## 1분 걷기. 도착했으면 true
func _move(a: Dictionary) -> bool:
	var budget: float = 1.0 / maxf(_rules().walk_minutes, 0.01)
	while budget > 0.0 and not (a.path as Array).is_empty():
		if budget >= a.step:
			budget -= a.step
			a.cell = (a.path as Array).pop_front()
			_next_step(a)
		else:
			a.step -= budget
			budget = 0.0
	return (a.path as Array).is_empty()


## 지도에 그릴 자리 (칸 좌표, 가운데 = +0.5). frac = 지금 분이 얼마나 지났나 (0~1, C-012):
## 로직은 1분에 한 번 움직이므로, 그 사이는 다음 분에 갈 만큼을 미리 따라가 칸 사이를 같은 속도로 미끄러짐
func draw_pos(a: Dictionary, frac: float = 0.0) -> Vector2:
	var half := Vector2(0.5, 0.5)
	var from := Vector2(a.cell)
	if (a.path as Array).is_empty() or a.step_cost <= 0.0 or int(a.get("daze", 0)) > 0:
		return from + half
	var budget: float = clampf(frac, 0.0, 1.0) / maxf(_rules().walk_minutes, 0.01)
	var step: float = a.step
	var cost: float = a.step_cost
	for i in (a.path as Array).size():
		var to := Vector2(a.path[i])
		if budget < step:
			return from.lerp(to, 1.0 - (step - budget) / cost) + half
		budget -= step
		from = to
		if i + 1 < (a.path as Array).size():
			var d: Vector2i = a.path[i + 1] - a.path[i]
			cost = (1.4142 if d.x != 0 and d.y != 0 else 1.0) * float(a.get("slow", 1.0))
			step = cost
	return from + half


## 걷는 중인가 (그림: 통통 흔들림)
func is_walking(a: Dictionary) -> bool:
	return not (a.path as Array).is_empty() and a.step_cost > 0.0 and int(a.get("daze", 0)) <= 0


## 지금 제자리에서 하는 일 (그림: 도구 휘두르기). {} = 걷는 중 · 쉬는 중.
## act: build(망치, 건축공) · craft(건물 일, b = 건물 id). at: 일하는 대상 가운데의 칸 좌표 · half: 대상 크기의 절반 (보는 방향)
func action(a: Dictionary) -> Dictionary:
	if a.is_empty() or not (a.path as Array).is_empty():
		return {}
	var t: TerritoryLogic = _terr()
	var task: Dictionary = a.task
	match String(task.get("type", "")):
		"supervise":  # 관리인 (C-052): 건물 앞에서 망치질 몸짓
			var sb: Dictionary = t.by_uid(int(a.home))
			return {} if sb.is_empty() or bool(task.get("round", false)) else {"act": "craft", "b": String(sb.id), "uid": int(sb.uid), "at": t.center_of(sb)}
		"build":
			var b: Dictionary = t.by_uid(int(task.uid))
			return {} if b.is_empty() else {"act": "build", "at": t.center_of(b), "half": Vector2(TerritoryLogic.building_data(b.id).size) / 2.0}
		"clear":  # 치우기 (C-153): 나무 = 도끼 · 돌 = 곡괭이 · 잔해 = 망치
			var job: Dictionary = ClearWork.clear_job(t, String(task.key))
			if job.is_empty():
				return {}
			var box := Rect2(Vector2(job.cell), Vector2.ONE)
			for c in ClearWork.clear_cells(t, job):
				box = box.expand(Vector2(c)).expand(Vector2(c) + Vector2.ONE)
			return {"act": {"F": "chop", "R": "dig"}.get(String(job.kind), "build"), "at": box.get_center(), "half": box.size / 2.0}
		"produce":
			if task.get("stage", "") != "work":
				return {}
			var b: Dictionary = t.by_uid(int(a.home))
			if b.is_empty() or stop_reason(b) != "" or not (task.get("claim", false) or craft_free(b, a)):
				return {}
			return {"act": "craft", "b": String(b.id), "uid": int(b.uid), "at": t.center_of(b)}  # uid: 일하는 자리 (C-179)
	return {}


# ── 영지민 ──────────────────────────────────────────────

## 지금 일할 영지민을 agents에 맞춤 (칸에 앉은 낮 근무 영지민만, C-059: 칸 없는 일은 없음)
func _sync_agents() -> void:
	var t: TerritoryLogic = _terr()
	var want: Dictionary = {}
	var evening: bool = t.life != null and t.life.evening()  # 광장 축제 중 (C-068): 모인 사람은 광장에 (일 안 함)
	var here: Dictionary = {}  # 아직 영지에 있는 사람
	for p in t.book.people:
		here[int(p.id)] = true
		if evening or not t.book.works_in(p, "day") or not p.get("on_shift", true):
			continue
		if int(p.work) != 0:
			want["p:%d" % p.id] = [p, int(p.work)]
	for unit_id: String in t.companions:  # 감독하는 동료 (C-052 ⑥): 성에서 걸어가 그 건물 앞에 붙어 있음
		var sb: Dictionary = Foremen.assigned_building(t, unit_id)
		if not evening and not sb.is_empty() and sb.days_left == 0:
			want["c:" + unit_id] = [t.companions[unit_id], int(sb.uid)]
	_sync_hurt(evening)
	var walk_from: Dictionary = {}
	for key: String in agents.keys():
		if key.begins_with("h:"):  # 동료는 _sync_hunters (C-230)
			continue
		var a: Dictionary = agents[key]
		if key.begins_with("p:") and here.has(int(a.who.id)) and t.book.is_hurt(a.who):  # 다친 사람은 _sync_hurt가 맡음
			continue
		if key.begins_with("c:") and a.kind == "stroll" and not want.has(key):  # 맡은 건물이 없는 관리인 (C-290)
			if evening or not t.companions.has(key.substr(2)):
				agents.erase(key)
			else:
				a.who = t.companions[key.substr(2)]
			continue
		if a.kind == "stroll":  # 산책 (C-197): 일이 생기면 그 자리에서 바로 일하러, 쉬어야 하면 집으로
			if want.has(key):
				walk_from[key] = a.cell
				agents.erase(key)
			elif evening or not here.has(int(a.who.id)):
				agents.erase(key)
			elif not _strolls(a.who):
				_to_home(a)
			continue
		if a.kind == "visit" and not want.has(key):  # 퇴근길 손님 (C-213)이 아침까지 남아 있으면 집으로
			_to_home(a)
			continue
		if a.kind in ["home", "visit"]:  # 집으로 걷는 중 (C-078): 일하러 가야 하면 그 자리에서 바로 일꾼으로, 아니면 계속 걸음
			if want.has(key):
				walk_from[key] = a.cell
				agents.erase(key)
			continue
		if (a.task as Dictionary).get("type", "") == "eat" and want.has(key):
			continue  # 밥 먹는 중엔 일자리가 바뀌어도 다 먹고 바꿈
		if want.has(key):
			if want[key][1] != a.home:  # 일자리가 바뀜 (C-191): 영주 집 · 집이 아니라 지금 서 있는 자리에서 새 일터로
				walk_from[key] = a.cell
				agents.erase(key)
		elif key.begins_with("p:") and not evening and here.has(int(a.who.id)):  # 일을 뺌 (C-191): 서 있던 자리에서 집까지 걸어감
			_to_home(a)
		else:
			walk_from[key] = a.cell  # 감독을 풀면 서 있던 자리에서 산책 시작 (C-290)
			agents.erase(key)
	for key: String in want:
		if agents.has(key):
			continue
		var who: Dictionary = want[key][0]
		var start: Vector2i = walk_from[key] if walk_from.has(key) else (rest_door(who) if key.begins_with("p:") else door(CASTLE))  # 지금 있는 자리에서 (C-078 · C-191)
		agents[key] = {"key": key, "kind": "seat" if key.begins_with("p:") else "super", "who": who, "home": want[key][1], "cell": start, "path": [] as Array[Vector2i],
			"step": 0.0, "step_cost": 0.0, "task": {}, "work": 0.0, "wait": 0, "eff": _eff(key, who)}
	_sync_hunters(evening)
	if evening:
		return
	for unit_id: String in t.companions:  # 맡은 건물이 없는 관리인도 돌아다님 (C-290)
		if not agents.has("c:" + unit_id) and Foremen.assigned_building(t, unit_id).is_empty():
			agents["c:" + unit_id] = {"key": "c:" + unit_id, "kind": "stroll", "who": t.companions[unit_id], "home": -1, "cell": walk_from.get("c:" + unit_id, door(CASTLE)), "path": [] as Array[Vector2i],
				"step": 0.0, "step_cost": 0.0, "task": {"type": "stroll"}, "work": 0.0, "wait": _stroll_rng.randi_range(0, _rules().stroll_wait[0]), "eff": 1.0, "slow": _rules().stroll_slow}
	for p in t.book.people:  # 일 없는 영지민은 마을을 돌아다님 (C-197). home −1 = 맡은 건물 없음
		var key: String = "p:%d" % int(p.id)
		if not agents.has(key) and _strolls(p):
			agents[key] = {"key": key, "kind": "stroll", "who": p, "home": -1, "cell": rest_door(p), "path": [] as Array[Vector2i],
				"step": 0.0, "step_cost": 0.0, "task": {"type": "stroll"}, "work": 0.0, "wait": _stroll_rng.randi_range(0, _rules().stroll_wait[0]), "eff": 1.0, "slow": _rules().stroll_slow}


# ── 다친 영지민 (Injuries) ─────────────────────────────

## 지난 한 시간에 일한 사람을 꺼냄 (id → 건물 uid)
func take_worked() -> Dictionary:
	var out: Dictionary = _worked
	_worked = {}
	return out


## 다쳐서 치료소에 가 있나 (가는 중 · 줄 · 안)
func to_clinic(person_id: int) -> bool:
	var a: Dictionary = agents.get("p:%d" % person_id, {})
	return String(a.get("kind", "")) == "hurt"


## 다친 사람을 맞춤: 열린 치료소 가운데 가장 가까운 곳으로, 없으면 집으로. 다 나은 사람은 그 자리에서 풀어 줌 (일터 · 집은 _sync_agents가)
func _sync_hurt(evening: bool) -> void:
	var t: TerritoryLogic = _terr()
	for p: Dictionary in t.book.people:
		if int(p.get("hurt_at", -1)) < 0:
			continue
		var key: String = "p:%d" % int(p.id)
		var a: Dictionary = agents.get(key, {})
		if not t.book.is_hurt(p):
			_recover(a, p)
			continue
		if Injuries.in_treatment(t, p):
			if not t.by_uid(int(p.treat_uid)).is_empty():
				if not to_clinic(int(p.id)):  # 안에 있던 자리를 잃었으면 (저장을 못 되살림) 다시
					agents[key] = _hurt_agent(p, door(int(p.treat_uid)), int(p.treat_uid), "eat")
				continue
			Injuries.stop_treatment(p)  # 치료소가 헐림: 다른 곳을 다시 찾음
			if not a.is_empty():
				_to_home(a)
				a = agents.get(key, {})
		if String((a.get("task", {}) as Dictionary).get("type", "")) == "eat":  # 밥은 마저 먹음
			continue
		if not evening and to_clinic(int(p.id)) and Injuries.clinic_open(t, t.by_uid(int(a.task.uid))):
			continue
		var from: Vector2i = a.cell if not a.is_empty() else rest_door(p)
		var uid: int = 0 if evening else _nearest_clinic(from)
		if uid == 0:
			if not a.is_empty() and a.kind != "home":
				_to_home(a)
			continue
		var walker: Dictionary = _hurt_agent(p, from, uid, "go")
		agents[key] = walker
		if not _go(walker, door(uid)):
			_to_home(walker)


func _hurt_agent(p: Dictionary, at: Vector2i, uid: int, stage: String) -> Dictionary:
	return {"key": "p:%d" % int(p.id), "kind": "hurt", "who": p, "home": 0, "cell": at, "path": [] as Array[Vector2i],
		"step": 0.0, "step_cost": 0.0, "task": {"type": "visit", "stage": stage, "uid": uid, "ticket": 0}, "work": 0.0, "wait": 0, "eff": 1.0}


## 다 나음: 기록을 지우고, 치료소에서 나온 사람은 문 앞에서 집 쪽으로 (근무가 남았으면 _sync_agents가 일터로 돌림)
func _recover(a: Dictionary, p: Dictionary) -> void:
	Injuries.clear(p)
	if String(a.get("kind", "")) == "hurt":
		_to_home(a)


## 약초사가 일하고 있는 치료소 가운데 걸어서 가장 가까운 곳 (0 = 없음)
func _nearest_clinic(from: Vector2i) -> int:
	var t: TerritoryLogic = _terr()
	var start: Vector2i = from if walkable(from) else nearest_walkable(from)
	var best: int = 0
	var least: int = 0
	for b: Dictionary in t.buildings:
		if not Injuries.clinic_open(t, b):
			continue
		var steps: int = path_between(start, door(int(b.uid))).size()
		if steps > 0 and (best == 0 or steps < least):
			best = int(b.uid)
			least = steps
	return best


## 치료소 문 앞의 다친 사람 1분: 자리가 나면 들어감. 끝나는 때는 _sync_hurt · walk_tick이 봄
func _do_hurt(a: Dictionary) -> void:
	var b: Dictionary = _terr().by_uid(int(a.task.uid))
	if String(a.task.stage) == "eat" or not Injuries.clinic_open(_terr(), b):
		return
	if _take_seat(a):
		a.task.stage = "eat"
		Injuries.admit(_terr(), a.who, b)


# ── 이름 있는 동료 (C-230) ─────────────────────────────

## 치료소 침대에 누운 동료가 들어간 문 앞 칸: 다 나으면 거기서 나옴 (agents 열쇠 → 칸)
var bed_left: Dictionary = {}


## 낮의 영지를 걷는 동료: 이름 있는 동료만 (이름 없는 모험가는 자기 그림이 없어 영지민과 헷갈림)
func _town_hunters() -> Array[Dictionary]:
	return _terr().hunters.filter(func(h: Dictionary) -> bool: return String(h.get("named", "")) != "")


## 동료가 서 있을 칸. (−1, −1) = 산책 (쉬기). 부상 = 길드 앞 (없으면 영주 집) · 대련 = 대련장 앞 · 경비 = 갈림길 옆 · 사냥막 일 = 그 사냥막 앞
func hunter_spot(h: Dictionary) -> Vector2i:
	var t: TerritoryLogic = _terr()
	if String(h.get("doing", "")) == CompanionBeds.DUTY and not t.by_uid(int(h.get("bed", 0))).is_empty():  # 치료소 침대: 문 앞까지 걸어가 안으로 들어감
		return door(int(h.bed))
	if t.hunter_injury.has(String(h.id)):
		return rest_door(h)
	match String(h.get("doing", "rest")):
		"train":
			var yard: Dictionary = spar_yard()
			if not yard.is_empty():
				return door(int(yard.uid))
		"guard":  # 경비 서는 사람마다 이정표 옆 한 칸씩
			var gate: Vector2i = portal_door()
			var guards: Array[Dictionary] = _town_hunters().filter(func(o: Dictionary) -> bool: return String(o.get("doing", "")) == "guard")
			var n: int = maxi(guards.find(h), 0)
			for dx: int in [1, -1, 2, -2, 3, -3]:
				var c: Vector2i = gate + Vector2i(dx, 0)
				if walkable(c):
					if n == 0:
						return c
					n -= 1
			return gate
		"lodge":
			if int(h.get("post", 0)) != 0 and not t.by_uid(int(h.post)).is_empty():
				return door(int(h.post))
	if t.day_scenes.mate_uid(String(h.id)) != 0:  # 동료의 낮 (C-309): 쉬는 동료가 그 건물 둘레에서 자기 일을 함
		return door(t.day_scenes.mate_uid(String(h.id)))
	return Vector2i(-1, -1)


## 동료를 agents에 맞춤: 처음엔 길드 앞에서. 낮 일이 바뀌면 서 있던 자리에서 새 자리로 (쉬기면 그 자리에서 산책). 축제 · 저녁엔 길드로
func _sync_hunters(evening: bool) -> void:
	var live: Dictionary = {}
	if not evening:
		for h: Dictionary in _town_hunters():
			live["h:" + String(h.id)] = h
	for key: String in agents.keys():
		if not key.begins_with("h:"):
			continue
		var a: Dictionary = agents[key]
		if not live.has(key):
			if a.kind != "home":
				_to_home(a)
			continue
		a.who = live[key]  # 불러오기 등으로 목록이 바뀌었어도 그 사람
		_hunter_goal(a)
	for key: String in live:
		if agents.has(key):
			continue
		var h: Dictionary = live[key]
		if String(h.get("doing", "")) == CompanionBeds.DUTY:  # 침대에 누워 있음: 안 보임
			continue
		var a: Dictionary = {"key": key, "kind": "stroll", "who": h, "home": -1, "cell": bed_left.get(key, rest_door(h)), "path": [] as Array[Vector2i],
			"step": 0.0, "step_cost": 0.0, "task": {"type": "stroll"}, "work": 0.0, "wait": _stroll_rng.randi_range(0, _rules().stroll_wait[0]), "eff": 1.0, "slow": _rules().stroll_slow}
		bed_left.erase(key)
		agents[key] = a
		_hunter_goal(a)


## 동료 한 명: 쉬기면 산책, 아니면 그 자리까지 걸어간 뒤 둘레를 오감 (_beat)
func _hunter_goal(a: Dictionary) -> void:
	var spot: Vector2i = hunter_spot(a.who)
	if spot.x < 0:
		if a.kind != "stroll":
			a.kind = "stroll"
			a.task = {"type": "stroll"}
			a.slow = _rules().stroll_slow
			a.wait = 0
			a.path = [] as Array[Vector2i]
		return
	var beat: String = CompanionBeds.DUTY if String((a.who as Dictionary).get("doing", "")) == CompanionBeds.DUTY else "hurt" if _terr().hunter_injury.has(String(a.who.id)) else String((a.who as Dictionary).get("doing", "rest"))
	if a.kind == "post" and (a.task as Dictionary).get("at", Vector2i(-1, -1)) == spot and String((a.task as Dictionary).get("beat", "")) == beat:
		return
	a.kind = "post"
	a.erase("slow")
	if beat == "hurt":
		a.slow = _rules().beat_hurt_slow
	a.task = {"type": "post", "at": spot, "beat": beat}
	a.wait = 0
	a.path = [] as Array[Vector2i]
	_go(a, spot)


## 낮 일이 있는 동료 1분 (C-290): 제자리에서 잠깐 서 있다가 그 일의 둘레를 한 번 돌고, 다시 제자리로 — 번갈아.
## 경비 = 다 지은 건물 문 앞까지 순찰 · 대련 = 대련장 안 (C-294) · 사냥막 일 = 사냥막 근처 · 부상 = 집 앞에서 천천히. 효과 · 피로와는 상관없음 (그림만)
func _beat(a: Dictionary) -> void:
	if String((a.task as Dictionary).get("beat", "")) == "train":  # 대련 (C-294): 대련장에 머물며 대련 (자리 · 몸짓은 화면이 SparMotion으로)
		return
	if String((a.task as Dictionary).get("beat", "")) == CompanionBeds.DUTY:  # 치료소 문 앞에 닿음 → 안으로
		bed_left[String(a.key)] = a.cell
		agents.erase(String(a.key))
		return
	a.wait = int(a.wait) - 1
	if int(a.wait) > 0:
		return
	var r: TerritoryRules = _rules()
	var beat: String = String((a.task as Dictionary).get("beat", ""))
	var spot: Vector2i = a.task.at
	var wait: Array = r.beat_wait.get(beat, [4, 18])
	a.wait = _stroll_rng.randi_range(int(wait[0]), int(wait[1]))
	var out: bool = bool((a.task as Dictionary).get("out", false))
	a.task.out = not out
	if out:
		_go(a, spot)
		return
	var near: Vector2i = spot
	if beat == "guard":
		var spots: Array[Dictionary] = _terr().buildings.filter(func(b: Dictionary) -> bool: return int(b.days_left) == 0)
		if not spots.is_empty():
			near = door(int(spots[_stroll_rng.randi_range(0, spots.size() - 1)].uid))
	_wander(a, near, int(r.beat_reach.get(beat, 3)))


## 다 지은 대련장 ({} = 없음)
func spar_yard() -> Dictionary:
	for b: Dictionary in _terr().buildings:
		if b.id == "training_yard" and int(b.days_left) == 0:
			return b
	return {}


## 지금 대련장에 와 있는 동료 (C-294): agents 열쇠, 동료 목록 순서. 걸어오는 중이면 빠짐
func sparring() -> Array[String]:
	var out: Array[String] = []
	for h: Dictionary in _town_hunters():
		var a: Dictionary = agents.get("h:" + String(h.id), {})
		if not a.is_empty() and a.kind == "post" and String((a.task as Dictionary).get("beat", "")) == "train" and (a.path as Array).is_empty() and a.cell == a.task.at:
			out.append(String(a.key))
	return out


## near 둘레 reach칸 안의 걸을 수 있는 다른 칸으로 (여섯 번 골라 보고 없으면 그대로 서 있음)
func _wander(a: Dictionary, near: Vector2i, reach: int) -> bool:
	for i in 6:
		var to: Vector2i = near + Vector2i(_stroll_rng.randi_range(-reach, reach), _stroll_rng.randi_range(-reach, reach))
		if to != a.cell and walkable(to) and _go(a, to):
			return true
	return false


## 산책하는 사람인가 (C-197): 일할 수 있는데 칸이 없는 영지민. 태업 중 · 건축소 앞에서 기다리는 첫 건축공 토빈은 빼고
func _strolls(p: Dictionary) -> bool:
	var t: TerritoryLogic = _terr()
	if not t.book.idle_reason(p) in ["none", "no_seat"] or t.wages.striking(p):
		return false
	return int(p.home) != 0 or int(p.get("stand", 0)) == 0 or t.by_uid(int(p.stand)).is_empty()


## 산책 1분: 잠깐 서 있다가 다음 곳으로 — 다 지은 건물 앞이나 가까운 빈 땅
func _stroll(a: Dictionary) -> void:
	a.wait = int(a.wait) - 1
	if int(a.wait) > 0:
		return
	var r: TerritoryRules = _rules()
	a.wait = _stroll_rng.randi_range(r.stroll_wait[0], r.stroll_wait[1])
	var spots: Array[Dictionary] = _terr().buildings.filter(func(b: Dictionary) -> bool: return int(b.days_left) == 0)
	var near: Vector2i = a.cell
	var reach: int = r.stroll_reach
	if not spots.is_empty() and _stroll_rng.randf() < 0.6:
		near = door(int(spots[_stroll_rng.randi_range(0, spots.size() - 1)].uid))
		reach = 2
	for i in 6:
		var to: Vector2i = near + Vector2i(_stroll_rng.randi_range(-reach, reach), _stroll_rng.randi_range(0 if reach == 2 else -reach, reach))
		if to != a.cell and walkable(to) and _go(a, to):
			return


func _eff(key: String, who: Dictionary) -> float:
	return maxf(_terr().book.efficiency(who), 0.1) if key.begins_with("p:") else 1.0


## 솜씨 ★ 속도 배수 (영지민만, residents.md 7장)
func _star(a: Dictionary, skill: String) -> float:
	return _terr().book.star_speed(a.who, skill) if String(a.key).begins_with("p:") else 1.0


## 한 시간마다 개인 효율 다시 (기분 · 빈혈 · 피로가 바뀜)
## 도구 (C-052): 채집 칸에 앉아 도구를 받은 영지민은 채집 +50%
func _tool(a: Dictionary) -> float:
	return 1.0 + _rules().tool_gather_bonus if String(a.key).begins_with("p:") and SmithyWork.has_tool(_terr(), a.who) else 1.0


func refresh_eff() -> void:
	for a: Dictionary in agents.values():
		a.eff = _eff(a.key, a.who)


## 1분
func tick() -> void:
	if dirty:
		_rebuild()
	_sync_agents()
	_lord_builds()
	_hunt_tick()
	var arrived: Array[String] = []
	for a: Dictionary in agents.values():
		if int(a.get("eat_wait", 0)) > 0:
			a.eat_wait = int(a.eat_wait) - 1
		if int(a.get("daze", 0)) > 0:  # 건물이 옮겨져 어리둥절 (C-188)
			a.daze = int(a.daze) - 1
			continue
		if ComfortVisits.is_look(a) and not ComfortVisits.open_place(_terr(), _terr().by_uid(int(a.task.uid))):  # 헐림
			_clear_task(a)
		if not (a.path as Array).is_empty() and _idle_builder(a):
			_find_site(a)  # 건축소로 돌아가던 건축공: 현장이 있으면 걷던 자리에서 방향을 바꿈 (C-100)
		if not (a.path as Array).is_empty() and not _move(a) and not (a.task as Dictionary).get("around", false):
			continue
		if a.kind == "home":
			arrived.append(String(a.key))  # 집 문에 닿음 → 들어감 (그림은 집 앞, C-078)
			continue
		if a.kind == "hurt":
			_do_hurt(a)
			continue
		if (a.task as Dictionary).get("type", "") == "eat":
			_do_eat(a)
			continue
		if ComfortVisits.is_look(a):
			_do_look(a)
			continue
		if a.kind == "post":  # 낮 일이 있는 동료 (C-230 · C-290): 제자리와 그 둘레를 오감
			_beat(a)
			continue
		if a.kind == "stroll":
			if String(a.key).begins_with("p:") and _hungry(a):  # 일 없는 사람도 걸어가서 먹음 (C-213). 동료는 안 먹음 (C-230)
				a.slow = 1.0
				if _start_eat(a):
					continue
				a.slow = _rules().stroll_slow
			_stroll(a)
		elif a.kind == "super":
			_supervise(a)
		else:
			_seat(a)
	for key: String in arrived:
		agents.erase(key)


## 관리인 (C-052 ⑥): 건물 문 앞까지 걸어가서 감독 (효과는 TerritoryLogic.efficiency · special)
func _supervise(a: Dictionary) -> void:
	if (a.task as Dictionary).is_empty():
		if _go(a, door(int(a.home))):
			a.task = {"type": "supervise"}
			a.wait = _stroll_rng.randi_range(_rules().inspect_wait[0], _rules().inspect_wait[1])
		return
	a.wait = int(a.wait) - 1  # 순시 (C-290): 가끔 건물 둘레 한 곳에 갔다가 잠깐 보고 돌아옴
	if int(a.wait) > 0:
		return
	var r: TerritoryRules = _rules()
	if bool((a.task as Dictionary).get("round", false)):
		(a.task as Dictionary).erase("round")
		_go(a, door(int(a.home)))
		a.wait = _stroll_rng.randi_range(r.inspect_wait[0], r.inspect_wait[1])
		return
	a.wait = r.inspect_look
	var b: Dictionary = _terr().by_uid(int(a.home))
	var spots: Array[Vector2i] = _site_spots(b) if not b.is_empty() else [] as Array[Vector2i]
	if not spots.is_empty() and _go(a, spots[_stroll_rng.randi_range(0, spots.size() - 1)]):
		a.task["round"] = true


func _clear_task(a: Dictionary) -> void:
	a.task = {}
	a.path = []
	a.work = 0.0
	if a.kind == "stroll":  # 먹고 다시 산책
		a.task = {"type": "stroll"}
		a.slow = _rules().stroll_slow


# ── 건설 (C-059 4장) ───────────────────────────────────

## 건축소가 하나도 다 지어지지 않았으면, 짓고 있는 건축소는 영주가 지음 (걸어가는 사람 없이 1분에 1분, 잠김 방지)
func _lord_builds() -> void:
	var t: TerritoryLogic = _terr()
	if t.count_built("carpenter") > 0:
		return
	for b in t.buildings:
		if b.id == "carpenter" and t.is_build_site(b):
			if t.add_build_work(b, 1.0):
				dirty = true
			return


## 이 현장을 맡은 건축공 수 (가는 중 포함 · going = false면 도착해서 짓는 사람만). 현장 하나에 한 명
func crew_on(uid: int, going: bool = true) -> int:
	var n: int = 0
	for a: Dictionary in agents.values():
		if (a.task as Dictionary).get("type", "") == "build" and (a.task as Dictionary).get("uid") == uid and (going or (a.path as Array).is_empty() or (a.task as Dictionary).get("around", false)):
			n += 1
	return n


## 이 치울 곳을 맡은 건축공 수 (C-153)
func crew_on_clear(key: String, going: bool = true) -> int:
	var n: int = 0
	for a: Dictionary in agents.values():
		if (a.task as Dictionary).get("type", "") == "clear" and String((a.task as Dictionary).get("key", "")) == key and (going or (a.path as Array).is_empty() or (a.task as Dictionary).get("around", false)):
			n += 1
	return n


## 치울 곳 옆에 서는 칸 (4방향 · 걸어서 닿는 곳, 잔해는 둘레 아무 데나). 어느 쪽부터인지는 치울 곳마다 다름
func _clear_spots(job: Dictionary) -> Array[Vector2i]:
	var cells: Array[Vector2i] = ClearWork.clear_cells(_terr(), job)
	var spots: Array[Vector2i] = []
	for c in cells:
		for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var n: Vector2i = c + d
			if not cells.has(n) and not spots.has(n) and walkable(n):
				spots.append(n)
	return _mixed(spots, cells, String(job.key))


## 공사 현장 옆에 서는 칸: 둘레 아무 데나 (현장마다 다른 쪽부터)
func _site_spots(b: Dictionary) -> Array[Vector2i]:
	var rect := Rect2i(b.pos, TerritoryLogic.building_data(b.id).size)
	var cells: Array[Vector2i] = []
	var spots: Array[Vector2i] = []
	for y in range(rect.position.y - 1, rect.end.y + 1):
		for x in range(rect.position.x - 1, rect.end.x + 1):
			var c := Vector2i(x, y)
			var side: bool = (x >= rect.position.x and x < rect.end.x) != (y >= rect.position.y and y < rect.end.y)
			if rect.has_point(c):
				cells.append(c)
			elif side and walkable(c):
				spots.append(c)
	return _mixed(spots, cells, str(b.uid))


## 서는 칸을 섞음 (같은 곳은 늘 같은 순서). 위쪽 칸은 그림에 가려져 맨 뒤로
func _mixed(spots: Array[Vector2i], cells: Array[Vector2i], salt: String) -> Array[Vector2i]:
	var top: int = 1 << 30
	for c in cells:
		top = mini(top, c.y)
	var order: Dictionary = {}
	for s in spots:
		order[s] = (hash("%s:%d:%d" % [salt, s.x, s.y]) & 0xffff) + (0x10000 if s.y < top else 0)
	spots.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return int(order[a]) < int(order[b]))
	return spots


## 오래 걸리는 일은 가끔 자리를 옮겨 다른 쪽에서 함 (걷는 동안에도 일은 계속 셈: 시간이 늘지 않음)
func _turn(a: Dictionary, spots: Array[Vector2i]) -> void:
	a.task.mins = int((a.task as Dictionary).get("mins", 0)) + 1
	if not (a.path as Array).is_empty() or int(a.task.mins) % _rules().work_turn_minutes != 0 or spots.size() < 3:
		return
	var far: Array[Vector2i] = spots.filter(func(s: Vector2i) -> bool: return Vector2(s).distance_to(Vector2(a.cell)) >= 2.0)
	if not far.is_empty():
		a.task.around = _go(a, far[int(a.task.mins) / _rules().work_turn_minutes % far.size()])


## 건축공 1분: 맡은 현장에 닿았으면 짓고 (건축 솜씨 ★ × 효율), 아니면 다음 현장으로 걸어감. 할 일이 없으면 작업장 앞에서 쉼
func _carpenter(a: Dictionary, shop: Dictionary) -> void:
	var t: TerritoryLogic = _terr()
	if _starving(a) and _start_eat(a):  # 많이 배고프면 짓던 것을 두고 (C-307)
		return
	if (a.task as Dictionary).get("type", "") == "clear":  # 치우기 (C-153): 옆 칸에 닿았으면 치움
		var job: Dictionary = ClearWork.clear_job(t, String(a.task.key))
		if job.is_empty():
			_clear_task(a)
			return
		job.blocked = false
		_turn(a, _clear_spots(job))
		if ClearWork.add_clear_work(t, job, a.eff * _star(a, "build") * (1.0 + t.masterwork(shop))):
			dirty = true
			_clear_task(a)
		return
	if (a.task as Dictionary).get("type", "") == "build":
		var site: Dictionary = t.by_uid(int(a.task.uid))
		if site.is_empty() or not t.is_build_site(site):
			_clear_task(a)
			return
		_turn(a, _site_spots(site))
		var fast: float = 1.0 + t.masterwork(shop)  # 떠돌이 건축가 (C-054): 건설 ×2
		if t.book.site_helped(int(site.uid)):  # 공사 거들기 (C-160): 노는 영지민이 거들면 +20%
			fast *= 1.0 + _rules().helper_build_bonus
		fast *= 1.0 + t.day_scenes.speed_bonus(int(site.uid))  # 동료의 낮 (C-309)
		if t.add_build_work(site, a.eff * _star(a, "build") * fast):
			dirty = true
			_clear_task(a)
		return
	if _hungry(a) and _start_eat(a):
		return
	if a.wait > 0:
		a.wait -= 1
		return
	if _find_site(a):
		return
	a.wait = maxi(_rules().builder_recheck_min - 1, 0)  # 안전장치 (C-100): 현장이 생기면 wake_builders가 바로 깨움
	if a.cell != door(int(shop.uid)):
		_go(a, door(int(shop.uid)))


## 건축소 칸에 앉아 노는 건축공인가 (맡은 현장 없음 · 밥 먹으러 가는 중 · 배고픔 아님 — 배고프면 건축소에서 먹으러 감)
func _idle_builder(a: Dictionary) -> bool:
	if a.kind != "seat" or (a.task as Dictionary).get("type", "") in ["build", "clear", "eat", "look"] or _hungry(a):
		return false
	var shop: Dictionary = _terr().by_uid(int(a.home))
	return not shop.is_empty() and shop.id == "carpenter" and int(shop.days_left) == 0


## 다음 일 (현장 · 치울 곳, 공사 줄 순서, C-153)을 맡아 그 자리에서 걸어감. 맡았으면 true.
## 예비 현장 · 다른 건축공이 맡은 일은 건너뜀. 닿을 옆 칸이 없는 치울 곳은 「길이 막힘」으로 건너뜀
func _find_site(a: Dictionary) -> bool:
	var t: TerritoryLogic = _terr()
	for item: Dictionary in t.work_queue():
		if item.kind == "site":
			var b: Dictionary = item.b
			if t.is_pending_site(b) or (crew_on(int(b.uid)) > 0 and int((a.task as Dictionary).get("uid", -1)) != int(b.uid)):
				continue
			if not _go(a, door(int(b.uid))):
				continue
			for spot in _site_spots(b).slice(0, 3):  # 문 앞 말고 둘레 아무 쪽 (닿는 곳이 없으면 문 앞)
				if _go(a, spot) and (a.cell == spot or not (a.path as Array).is_empty()):
					break
			a.task = {"type": "build", "uid": int(b.uid)}
			a.wait = 0
			return true
		var job: Dictionary = item.job
		if crew_on_clear(String(job.key)) > 0 and String((a.task as Dictionary).get("key", "")) != String(job.key):
			continue
		var went: bool = false
		for spot in _clear_spots(job):
			if _go(a, spot) and (a.cell == spot or not (a.path as Array).is_empty()):
				went = true
				break
		job.blocked = not went
		if not went:
			continue
		a.task = {"type": "clear", "key": String(job.key)}
		a.wait = 0
		return true
	return false


## 현장이 생김 (놓기 · 업그레이드 시작 · 예비 현장이 다 참, C-100): 노는 건축공이 그 순간 바로 출발 (쉬던 곳 · 돌아가던 길 그대로에서)
func wake_builders() -> void:
	var idle: Array = agents.values().filter(_idle_builder)
	if idle.is_empty():
		return
	if dirty:
		_rebuild()  # 새 현장 칸이 막힌 길 · 문 자리
	for a: Dictionary in idle:
		_find_site(a)


# ── 칸에 앉은 영지민: 생산 (C-059 2장) ─────────────────────────

## 칸 영지민이 만드는 것 (없으면 ""): 벌목장 나무 · 채석장 돌 · 광산 철광석 · 빵집 빵 …
func produce_res(b: Dictionary) -> String:
	return String(_rules().produce_res.get(b.id, ""))


## 작업 1번 (분, 건물 효율 · 레벨 반영, 개인 효율 전)
func produce_minutes(b: Dictionary) -> float:
	var t: TerritoryLogic = _terr()
	var base: float = float(_rules().produce_minutes.get(b.id, 0))
	var eff: float = t.efficiency(b) * (1.0 + t.level_step(String(b.id)) * (int(b.get("level", 1)) - 1))
	return base / maxf(eff, 0.01)


## 이 건물에 결과를 더 넣을 자리 (자원 상한)
func room_for(b: Dictionary) -> int:
	return room(produce_res(b))


## 작업 1번 치에 모자란 원료들
func raw_short(b: Dictionary) -> Array[String]:
	var out: Array[String] = []
	var need: Dictionary = _rules().produce_input.get(b.id, {})
	for res: String in need:
		if stock(res) < int(need[res]):
			out.append(res)
	return out


## 창고에는 있지만 기다리는 현장 몫이라 못 쓰는 원료 (C-303, 채우는 건물만. "" = 없음)
func held_raw(b: Dictionary) -> String:
	if not is_keep(b):
		return ""
	var need: Dictionary = _rules().produce_input.get(b.id, {})
	for res: String in need:
		if stock(res) >= int(need[res]) and stock(res) - raw_held(res) < int(need[res]):
			return res
	return ""


## 남겨 둘 원료 (C-303): 이 자원을 기다리는 맨 앞 예비 현장의 양. 창고 상한보다 많이 드는 현장이면 0 (어차피 못 모으는데 제재소까지 막히지 않게)
func raw_held(res: String) -> int:
	for b: Dictionary in _terr().pending_sites():
		var n: int = int((b.need as Dictionary).get(res, 0))
		if n > 0:
			var cap: int = capacity(res)
			return 0 if cap >= 0 and n > cap else n
	return 0


## 작업 1번 치 원료를 자원에서 바로 뺌
func use_input(b: Dictionary) -> void:
	var need: Dictionary = _rules().produce_input.get(b.id, {})
	for res: String in need:
		remove(res, int(need[res]))


## 생산 건물이 멈춘 이유: "order" 주문 끝 · 0개 (C-077) · 다 채움 (C-303) · "full" 창고 가득 · "input" 원료 없음 · "held" 원료가 현장 몫 (C-303) · "" 일함 (생산 건물이 아니면 "")
func stop_reason(b: Dictionary) -> String:
	if produce_res(b) == "" or b.days_left > 0:
		return ""
	if craft_left(b) == 0:
		return "order"
	if room_for(b) <= 0:
		return "full"
	if not raw_short(b).is_empty():
		return "input"
	if held_raw(b) != "":
		return "held"
	return ""


## 작업 1번이 끝남: 결과 1개를 바로 자원에 + 덤 (사냥막 가죽 10%). 「+1 나무」 알림. 가공 주문은 1개 채움 (C-077)
func produce_one(b: Dictionary, phase: String) -> void:
	var t: TerritoryLogic = _terr()
	var res: String = produce_res(b)
	_craft_made(b)
	var times: int = 1
	if b.id == "hunting_lodge" and Foremen.special(t, b, "hunter"):  # 리라 감독: 고기 ×2 (C-052)
		times = _rules().supervise_meat
	elif b.id == "lumber_yard" and Foremen.special(t, b, "wolf_child"):  # 루 감독: 나무 ×2 (C-059 7장)
		times = _rules().supervise_wood
	var amount: int = times * int(_rules().produce_amount.get(b.id, 1))
	# 명품 (C-054): 화덕장이 강철 · 제분 장인 밀가루 · 늑대인간 어부 생선 · 숲의 노파 나무 ×2 · 드워프식 용광로 강철 ×1.5
	var bonus: float = t.masterwork(b) if b.id in ["smelter", "mill", "fishing_hut", "lumber_yard"] else 0.0
	if b.id == "smelter" and t.count_built("blast_furnace") > 0:
		bonus += _rules().furnace_iron + t.level_bonus("blast_furnace")
	bonus += t.study_bonus(String(b.id))
	while bonus > 0.0:
		if bonus >= 1.0 or t.rng.randf() < bonus:
			amount += int(_rules().produce_amount.get(b.id, 1))
		bonus -= 1.0
	var n: int = produce(res, amount)
	if n <= 0:
		return
	var key: String = "b:%d:%s:" % [b.uid, phase]
	t.day_got[key + res] = int(t.day_got.get(key + res, 0)) + n
	_notify(b, res, n)
	var extra: Array = _rules().produce_extra.get(b.id, [])
	if not extra.is_empty() and t.rng.randf() < float(extra[1]):
		var got: int = produce(String(extra[0]), 1)
		t.day_got[key + String(extra[0])] = int(t.day_got.get(key + String(extra[0]), 0)) + got


# ── 가공 주문 (C-077): 「n개 만들기」 · 「∞ 계속」, 건물 하나에 주문 하나 ─────────────

## 주문을 받는 가공 건물인가 (제재소 · 벽돌 가마 · 제련소 · 방앗간 · 훈제막 …, rules.craft_order. 빵집은 목표량, C-130)
func is_craft(b: Dictionary) -> bool:
	return not b.is_empty() and _rules().craft_order.has(String(b.id))


## 늘 채워 두는 건물인가 (C-303: 제재소 · 벽돌 가마 · 방앗간). 주문 (craft) 대신 자원마다 숫자 하나 (keep_goal)
func is_keep(b: Dictionary) -> bool:
	return is_craft(b) and _rules().keep_default.has(produce_res(b))


## 이 자원의 채울 수 (−1 = ∞ 창고가 찰 때까지)
func keep_of(res: String) -> int:
	return int(keep_goal.get(res, _rules().keep_default.get(res, 0)))


## 이 건물의 주문 {mode: "count" · "loop", goal: 만들 수, done: 만든 수, told: 「다 만들었습니다」 알림을 봤나}.
## 주문 칸이 없는 옛 건물 (C-077 전 저장 · 시작 마을)은 「∞ 계속」 (지금 동작 그대로). 가공 건물이 아니거나 채우는 건물 (C-303)이면 {}
func craft(b: Dictionary) -> Dictionary:
	if not is_craft(b) or is_keep(b):
		return {}
	if not b.has("craft"):
		b["craft"] = {"mode": "loop", "goal": 0, "done": 0, "told": true}
	return b.craft


## 새로 지은 가공 건물: 0개 (플레이어가 수를 정해야 시작). 채우는 건물은 정할 것 없음 (C-303)
func new_craft(b: Dictionary) -> void:
	if is_craft(b) and not is_keep(b):
		b["craft"] = {"mode": "count", "goal": 0, "done": 0, "told": true}


## 남은 수. -1 = 「∞ 계속」 (또는 가공 건물이 아님)
func craft_left(b: Dictionary) -> int:
	if is_keep(b):  # 채울 수까지 모자란 만큼 (C-303)
		var res: String = produce_res(b)
		return -1 if keep_of(res) < 0 else maxi(keep_of(res) - stock(res), 0)
	var c: Dictionary = craft(b)
	if c.is_empty() or c.mode == "loop":
		return -1
	return maxi(int(c.goal) - int(c.done), 0)


## 만들 수를 정함 (0 ~ craft_max, 「n개 만들기」로). 이미 만든 수보다 낮추면 만든 수도 거기까지 (진행 막대 n / n)
func set_craft_goal(b: Dictionary, n: int) -> void:
	if is_keep(b):
		keep_goal[produce_res(b)] = clampi(n, 0, _rules().craft_max)
		return
	var c: Dictionary = craft(b)
	if c.is_empty():
		return
	if c.mode == "loop":
		c.done = 0
	c.mode = "count"
	c.goal = clampi(n, 0, _rules().craft_max)
	c.done = mini(int(c.done), int(c.goal))
	c.told = true


## 「∞ 계속」 켜기 · 끄기. 끄면 「n개 만들기」(마지막 수)로 새 주문, 채우는 건물은 처음 값 (30)으로
func set_craft_loop(b: Dictionary, on: bool) -> void:
	if is_keep(b):
		var res: String = produce_res(b)
		keep_goal[res] = -1 if on else int(_rules().keep_default[res])
		return
	var c: Dictionary = craft(b)
	if c.is_empty():
		return
	c.mode = "loop" if on else "count"
	c.done = 0
	c.told = true


## 이 건물에서 하나를 맡아 만드는 중인 사람 수 (칸이 여럿이어도 주문보다 많이 만들지 않게). 채우는 건물은 같은 것을 만드는 모든 건물에서 셈 (C-303)
func craft_claims(b: Dictionary, but: Dictionary = {}) -> int:
	var n: int = 0
	var keep: bool = is_keep(b)
	for a: Dictionary in agents.values():
		if String(a.key) == String(but.get("key", "")) or not (a.task as Dictionary).get("claim", false):
			continue
		if int(a.home) == int(b.uid) or (keep and produce_res(_terr().by_uid(int(a.home))) == produce_res(b)):
			n += 1
	return n


## 이 사람이 하나를 더 맡을 수 있나 (주문이 남았고, 다른 칸 사람이 다 맡지 않았음)
func craft_free(b: Dictionary, a: Dictionary = {}) -> bool:
	var left: int = craft_left(b)
	return left < 0 or left - craft_claims(b, a) > 0


## 하나 다 만듦: 만든 수 +1, 주문을 다 채우면 알림 한 줄 (지도 머리 ✓ · 경고 묶음 「다 만들었습니다」)
func _craft_made(b: Dictionary) -> void:
	var c: Dictionary = craft(b)
	if c.is_empty():
		return
	c.done = int(c.done) + 1
	if c.mode == "loop":
		return
	c.goal = maxi(int(c.goal), int(c.done))  # 줄인 뒤 이미 시작한 하나가 끝나도 n / n
	if int(c.done) >= int(c.goal):
		c.told = false
		lines.append(craft_done_text(b))


## 「제련소: 강철 10개를 다 만들었습니다」
func craft_done_text(b: Dictionary) -> String:
	var c: Dictionary = craft(b)
	var name: String = TerritoryLogic.building_data(b.id).display_name
	return "%s: %s %d개를 다 만들었습니다" % [name, Goods.title(produce_res(b)), int(c.goal)]


## 지도 위 건물 머리 (C-077): 남은 수 "7" · 계속 "∞" · 다 만듦 "✓" · 0개 "0" (가공 건물이 아니거나 짓는 중이면 "")
## 채우는 건물 (C-303): 「22/30」 · 다 차면 ✓ · ∞ · 0
func craft_badge(b: Dictionary) -> String:
	if is_keep(b):
		if int(b.days_left) > 0:
			return ""
		var goal: int = keep_of(produce_res(b))
		if goal <= 0:
			return "∞" if goal < 0 else "0"
		var have: int = stock(produce_res(b))
		return "✓" if have >= goal else "%d/%d" % [have, goal]
	var c: Dictionary = craft(b)
	if c.is_empty() or int(b.days_left) > 0:
		return ""
	if c.mode == "loop":
		return "∞"
	if int(c.goal) == 0:
		return "0"
	var left: int = craft_left(b)
	return "✓" if left == 0 else str(left)


## 진행 한 줄 (건물 창 막대 · 툴팁): 「판자 3 / 10」 · 「∞ 계속 · 오늘 판자 4개」 · 「만들 수 0개」 + 「 · 나무 모자람」
func craft_status(b: Dictionary) -> String:
	if is_keep(b):
		return _keep_status(b)
	var c: Dictionary = craft(b)
	if c.is_empty():
		return ""
	var res: String = produce_res(b)
	var name: String = Goods.title(res)
	var text: String = ""
	if c.mode == "loop":
		var today: int = int(_terr().day_got.get("b:%d:day:%s" % [b.uid, res], 0))
		text = "∞ 계속 · 오늘 %s %d개" % [name, today]
	elif int(c.goal) == 0:
		text = "만들 수 0개 — 정해야 일합니다"
	else:
		text = "%s %d / %d" % [name, int(c.done), int(c.goal)]
	if stop_reason(b) == "input":
		text += " · %s" % _short_text(b)
	return text


func _short_text(b: Dictionary) -> String:
	return "%s 모자람" % ", ".join(raw_short(b).map(func(r: String) -> String: return Goods.title(r)))


## 채우는 건물의 한 줄 (C-303): 「판자 22 / 30 · 모자라면 저절로 채움」 · 쉬는 까닭
func _keep_status(b: Dictionary) -> String:
	var res: String = produce_res(b)
	var name: String = Goods.title(res)
	var goal: int = keep_of(res)
	if goal == 0:
		return "채울 수 0 — 정해야 일합니다"
	var why: String = "모자라면 저절로 채움"
	match stop_reason(b):
		"order":
			why = "쓰면 다시 채움"
		"full":
			why = "창고가 가득 참 (상한 %d)" % capacity(res)
		"input":
			why = _short_text(b)
		"held":
			var raw: String = held_raw(b)
			why = "공사에 쓸 %s %s 남겨 둠" % [Goods.title(raw), BattleTypes.josa(str(raw_held(raw)), "을", "를")]
		_:
			if goal < 0:
				why = ""
	if goal > 0:
		return "%s %d / %d · %s" % [name, stock(res), goal, why]
	var today: int = int(_terr().day_got.get("b:%d:day:%s" % [b.uid, res], 0))
	return "∞ 계속 · 오늘 %s %d개%s" % [name, today, " · " + why if why != "" else ""]


## 주문 때문에 쉬는 건물인가 (주문 끝 · 0개): 칸 사람은 앉은 채 쉬고 피로가 안 쌓임
func order_rest(uid: int) -> bool:
	var b: Dictionary = _terr().by_uid(uid)
	return not b.is_empty() and stop_reason(b) == "order"


## 사냥막 1분 (C-195): 「사냥막 일」 모험가들이 같이 고기 하나를 잡음 (걷는 시간 · 끼니 없음)
func _hunt_tick() -> void:
	var t: TerritoryLogic = _terr()
	if t.hunters.is_empty():
		return
	for b in t.buildings:
		if b.id != "hunting_lodge" or not t.is_on(b) or t.wages.upkeep_short(b) or stop_reason(b) != "":
			continue
		var crew: Array[Dictionary] = t.lodge_crew(int(b.uid))
		if crew.is_empty():
			continue
		var left: float = float(b.get("hunt_left", 0.0))
		if left <= 0.0:
			left = produce_minutes(b)
		for h in crew:
			left -= t.hunter_speed(h)
		b.hunt_left = left
		if left <= 0.0:
			produce_one(b, "day")


func _notify(b: Dictionary, res: String, n: int) -> void:
	deposits.append({"res": res, "n": n, "pos": _terr().center_of(b), "uid": int(b.uid)})  # uid: 일꾼 머리 위 +n (C-179)
	if deposits.size() > 40:  # 화면이 안 가져가면 (빨리 감기 · 테스트) 오래된 것부터 버림
		deposits.pop_front()


func _seat(a: Dictionary) -> void:
	var t: TerritoryLogic = _terr()
	var b: Dictionary = t.by_uid(a.home)
	if b.is_empty() or b.days_left > 0:
		return
	if t.wages.upkeep_short(b):  # 유지비가 밀려 오늘 멈춤 (C-186). 배고프면 먹으러는 감 (C-307)
		if _hungry(a):
			_start_eat(a)
		return
	if b.id == "carpenter":
		_carpenter(a, b)
		return
	var task: Dictionary = a.task
	match String(task.get("stage", "")):
		"":
			a.task = {"type": "produce", "stage": "go"}
			_go(a, door(b.uid))
		"go":
			task.stage = "work"
			a.work = produce_minutes(b)
			var kept: Array = a.get("kept", [])  # 하다 만 일을 이어서 (C-307)
			if kept.size() == 3 and int(kept[0]) == int(b.uid) and String(kept[1]) == produce_res(b):
				a.work = minf(float(kept[2]), a.work)
			a.erase("kept")
		"work":
			if Kitchen.is_kitchen(b):  # 식당 · 빵집 (C-130: 같은 조리 고리, 목표량까지)
				_cook(a, b)
				return
			var made: String = produce_res(b)
			if _hungry(a):  # 배고픔을 먼저 봄 (C-307): 징세소 · 병원 · 대장간 사람도 먹으러 감
				var left: float = float(a.work)
				if _start_eat(a):
					if made != "":
						a.kept = [int(b.uid), made, left]
					return
			if made == "":
				return  # 징세소 · 병원 · 대장간: 그 자리에서 일함 (산출은 TerritoryLogic이)
			if stop_reason(b) != "":
				return  # 주문 끝 · 0개 · 창고 가득 · 원료 없음: 그 자리에서 쉼 (자리가 나면 바로 다시)
			if not task.get("claim", false):
				if not craft_free(b, a):
					return  # 남은 주문을 다른 칸 사람이 다 맡음 (C-077: 건물 하나에 주문 하나)
				task.claim = is_craft(b)
			var done: float = a.eff * _star(a, ResidentBook.SKILL_FOR.get(b.id, "")) * _tool(a) * t.day_scenes.pace(int(a.who.id), int(b.uid))
			_worked[int(a.who.id)] = int(b.uid)
			t.day_scenes.worked(int(a.who.id), int(b.uid), done / maxf(produce_minutes(b), 0.01))  # 일 내기 (C-309)
			a.work -= done
			if a.work <= 0.0:
				task.claim = false
				use_input(b)
				produce_one(b, "day")
				a.work = produce_minutes(b)


# ── 밥 먹기 · 조리 (C-024 · C-059 6장) ─────────────────────────────

## 배고픈가 (포만감 식사 기준 meal_line 아래 · 먹을 데가 없어 잠깐 기다리는 중이 아님)
func _hungry(a: Dictionary) -> bool:
	return int(a.who.satiety) < _terr().meal_line and int(a.get("eat_wait", 0)) <= 0


## 하던 일을 멈추고라도 먹으러 갈 만큼 배고픈가 (C-307): 포만감 eat_now_below 아래. 요리사 · 건축공은 진행이 건물에 남음
func _starving(a: Dictionary) -> bool:
	return int(a.who.satiety) < _rules().eat_now_below and _hungry(a)


## 먹으러 감 (좋아하는 음식이 있는 곳 → 다른 음식 → 날것, 가까운 곳). 먹을 게 없으면 끼니를 거름 (한 시간 뒤 다시)
func _start_eat(a: Dictionary) -> bool:
	var k: Kitchen = _terr().kitchen
	var src: Dictionary = k.best_source(a.cell, a.who)
	if src.is_empty():
		k.missed_meal(a.who)
		a.eat_wait = 60
		return false
	if not _go(a, src.pos):
		a.eat_wait = 30
		return false
	a.task = {"type": "eat", "stage": "go", "src": src}
	return true


# ── 손님 자리 (C-213): 식당 · 선술집 · 치료소 · 병원 ──────────────

## 이 사람이 손님으로 가 있는 (가는 중인) 건물 uid. 손님이 아니면 −1
func _guest_uid(a: Dictionary) -> int:
	match String((a.task as Dictionary).get("type", "")):
		"eat":
			return int(a.task.src.uid) if a.task.src.kind == "dish" else -1
		"visit":
			return int(a.task.uid)
	return -1


func _guests(uid: int, stage: String) -> int:
	var n: int = 0
	for a: Dictionary in agents.values():
		if _guest_uid(a) == uid and String(a.task.stage) == stage:
			n += 1
	return n


## 자리에 앉아 있는 사람 수
func guests_seated(uid: int) -> int:
	return _guests(uid, "eat") + _terr().kitchen.sitting(uid)


## 문 앞에서 자리를 기다리는 사람 수
func guests_waiting(uid: int) -> int:
	return _guests(uid, "wait")


func has_free_seat(uid: int) -> bool:
	var seats: int = _terr().guest_seats_of(_terr().by_uid(uid))
	return seats <= 0 or guests_seated(uid) < seats


## 붐비는 만큼 먼 셈 (칸): 앉은 · 기다리는 · 가는 중인 사람이 자리를 한 번 다 채울 때마다 한 끼 시간만큼 걷는 거리
func crowd_distance(uid: int) -> float:
	var seats: int = _terr().guest_seats_of(_terr().by_uid(uid))
	if seats <= 0:
		return 0.0
	var crowd: int = guests_seated(uid) + guests_waiting(uid) + _guests(uid, "go")
	return crowd / seats * _rules().eat_minutes / maxf(_rules().walk_minutes, 0.01)


## 앞에 선 사람 수 (0 = 다음 차례). 줄에 선 사람이 아니면 −1
func queue_rank(a: Dictionary) -> int:
	if a.is_empty() or String((a.task as Dictionary).get("stage", "")) != "wait":
		return -1
	var uid: int = _guest_uid(a)
	var n: int = 0
	for o: Dictionary in agents.values():
		if _guest_uid(o) != uid or String(o.task.stage) != "wait":
			continue
		if o.kind != a.kind and "hurt" in [o.kind, a.kind]:  # 다친 사람은 사혈 받을 사람보다 먼저
			n += 1 if o.kind == "hurt" else 0
		elif int(o.task.ticket) < int(a.task.ticket):
			n += 1
	return n


## 문 앞에 닿은 손님: 앞에 선 사람까지 다 앉고도 자리가 남으면 앉음 (true). 아니면 줄을 섬
func _take_seat(a: Dictionary) -> bool:
	var uid: int = _guest_uid(a)
	var seats: int = _terr().guest_seats_of(_terr().by_uid(uid))
	if seats <= 0:
		return true
	if String(a.task.stage) != "wait":
		_ticket += 1
		a.task.ticket = _ticket
		a.task.stage = "wait"
	return guests_seated(uid) + queue_rank(a) < seats


## 손님인 영지민이 지금 하는 일: "go" 가는 중 · "wait" 줄 섬 · "eat" 자리에 앉음 · "" 손님 아님
func guest_stage(person_id: int) -> String:
	var a: Dictionary = agents.get("p:%d" % person_id, {})
	return String((a.task as Dictionary).get("stage", "")) if not a.is_empty() and String((a.task as Dictionary).get("type", "")) in ["eat", "visit"] else ""


## 퇴근길 손님을 보냄 (C-213). plan = EveningVisits.visit_plan(): 영지민 id → [건물 uid …]
func start_visits(plan: Dictionary) -> void:
	if dirty:
		_rebuild()
	var t: TerritoryLogic = _terr()
	for id: int in plan:
		var p: Dictionary = t.book.by_id(id)
		if p.is_empty() or t.book.works_in(p, "night") or (t.life != null and t.life.attending(p)):
			continue
		var key: String = "p:%d" % id
		if not agents.has(key):
			agents[key] = {"key": key, "kind": "home", "who": p, "home": 0, "cell": rest_door(p), "path": [] as Array[Vector2i],
				"step": 0.0, "step_cost": 0.0, "task": {}, "work": 0.0, "wait": 0, "eff": 1.0}
		var a: Dictionary = agents[key]
		a.kind = "visit"
		a.home = 0
		a.visits = (plan[id] as Array).duplicate()
		_next_visit(a)


## 다음 들를 곳으로. 다 들렀으면 집으로
func _next_visit(a: Dictionary) -> void:
	while not (a.visits as Array).is_empty():
		var uid: int = int((a.visits as Array).pop_front())
		if not _terr().by_uid(uid).is_empty() and _go(a, door(uid)):
			a.task = {"type": "visit", "stage": "go", "uid": uid}
			return
	_to_home(a)


## 문 앞에 있는 퇴근길 손님 1분: 자리가 나면 앉고, 시간이 다 되면 일어남
func _do_visit(a: Dictionary) -> void:
	var b: Dictionary = _terr().by_uid(int(a.task.uid))
	if b.is_empty():
		_next_visit(a)
		return
	if a.task.stage != "eat":
		if _take_seat(a):
			a.task.stage = "eat"
			a.work = float(_rules().guest_minutes.get(b.id, 30))
		return
	a.work -= 1.0
	if a.work <= 0.0:
		_next_visit(a)


## 먹는 자리에 닿음 → (자리가 없으면 줄 서서 기다림, C-213) → eat_minutes분 → 먹고 하던 일로 (칸 영지민은 건물로 돌아감)
func _do_eat(a: Dictionary) -> void:
	var task: Dictionary = a.task
	if task.stage != "eat":
		if _terr().guest_seats_of(_terr().by_uid(_guest_uid(a))) > 0 and _terr().kitchen.store_total(int(task.src.uid)) <= 0:
			_clear_task(a)  # 가는 사이 · 기다리는 사이 음식이 떨어짐 → 다른 먹을 곳을 다시 찾음
			return
		if not _take_seat(a):
			return
		task.stage = "eat"
		a.work = float(_rules().eat_minutes)
		return
	a.work -= 1.0
	if a.work > 0.0:
		return
	var ate: bool = _terr().kitchen.eat(a.who, task.src)  # 그 사이 없어졌으면 못 먹음 → 다음 분에 다시 찾음
	_clear_task(a)
	if ate:
		_start_look(a)


## 기분이 나쁘면 밥을 먹고 분수대 · 동상에 들름 (ComfortVisits). 갈 곳이 없으면 그대로
func _start_look(a: Dictionary) -> void:
	var t: TerritoryLogic = _terr()
	if not a.kind in ["seat", "stroll"] or not String(a.key).begins_with("p:") or not ComfortVisits.wants(t, a.who):
		return
	var place: Dictionary = ComfortVisits.choose(t, a.who, a.cell)
	if place.is_empty() or not _go(a, place.spot):
		return
	a.who.look_day = t.day
	a.task = {"type": "look", "stage": "go", "uid": int(place.uid)}
	if a.kind == "stroll":
		a.slow = 1.0


## 앞에 닿음 → 한마디 → 다 보면 기분이 오르고 하던 일로
func _do_look(a: Dictionary) -> void:
	var t: TerritoryLogic = _terr()
	var b: Dictionary = t.by_uid(int(a.task.uid))
	if String(a.task.stage) == "go":
		a.task.stage = "look"
		a.work = float(ComfortVisits.minutes(t, a.who, b))
		var key: String = ComfortVisits.line_key(t, a.who, b)
		if key != "":
			look_lines.append({"pid": int(a.who.id), "key": key})
		return
	a.work -= 1.0
	if a.work > 0.0:
		return
	if ComfortVisits.finish(t, a.who, b):
		look_pops.append({"cell": Vector2(a.cell) - Vector2(0.5, 1.5), "text": "기분 +%d" % t.rules.look_mood})
	_clear_task(a)


## 지금 먹으러 간 사람인가 (지도 숟가락 · 일 현황에서 뺌)
func eating(person_id: int) -> bool:
	var a: Dictionary = agents.get("p:%d" % person_id, {})
	return not a.is_empty() and (a.task as Dictionary).get("type", "") == "eat"


## 식당 요리사 1분: 조리 중이면 계속 → 끝나면 음식. 아니면 (배고프면 먹고) 만들 것을 골라 재료를 자원에서 바로 빼고 시작
func _cook(a: Dictionary, b: Dictionary) -> void:
	var t: TerritoryLogic = _terr()
	var k: Kitchen = t.kitchen
	var cooking: Dictionary = b.get("cooking", {})
	if _starving(a) and t.edible() > 0 and _start_eat(a):  # 많이 배고프면 만들던 것을 두고 (C-307). 먹을 것이 없으면 마저 만듦
		return
	if not cooking.is_empty():
		cooking.left = float(cooking.left) - a.eff * _star(a, String(ResidentBook.SKILL_FOR.get(b.id, "cook")))  # 칸 사람이 여럿이면 같이 줄임 (식당 3 · 빵집 2)
		if float(cooking.left) <= 0.0:
			k.finish_cooking(b, a.who)
			b.erase("cooking")
		return
	if _hungry(a) and _start_eat(a):
		return
	var rec: Dictionary = k.choose_recipe(b)
	if rec.is_empty():
		return
	k.use_inputs(rec)
	var marta: float = _rules().supervise_cook if Foremen.special(t, b, "cook") else 1.0  # 마르타 감독: 조리 ×2 (C-052)
	b.cooking = {"dish": rec.id, "left": float(rec.minutes) / maxf(t.efficiency(b) * marta, 0.01)}


# ── 하루 끝 · 저장 ────────────────────────────────────

## 근무 끝: 영지민은 집으로 (짓던 현장은 진행 막대를 남기고 멈춤)
func end_day() -> void:
	for key: String in agents.keys():
		var a: Dictionary = agents[key]
		if a.kind == "home":
			continue
		if not key.begins_with("p:") and not key.begins_with("h:"):
			agents.erase(key)  # 관리인는 성으로 (그리지 않음). 동료는 길드로 (C-230)
			continue
		if a.kind == "hurt" and Injuries.in_treatment(_terr(), a.who):  # 이미 안에 있는 사람은 치료를 마저 받음
			continue
		_to_home(a)  # 퇴근 (C-078): 일하던 자리에서 집 문까지 걸어감 (집이 없으면 갈림길)


## 이 영지민이 쉬는 자리 (집 문 · 집이 없으면 갈림길 · 첫 건축공 토빈은 건축소 앞, C-076). 동료 (id가 글자)는 길드 앞, 없으면 영주 집 앞
func rest_door(p: Dictionary) -> Vector2i:
	var t: TerritoryLogic = _terr()
	if p.get("id") is String:
		return door(t.guild_uid())  # 0 = CASTLE
	if int(p.get("home", 0)) != 0 and not t.by_uid(int(p.home)).is_empty():
		return door(int(p.home))
	if int(p.get("stand", 0)) != 0 and not t.by_uid(int(p.stand)).is_empty():
		return door(int(p.stand))
	return door(CASTLE)


## 집으로 걷기 (C-078): 새 집에 들어간 노는 사람은 갈림길(또는 서 있던 자리)에서 새 집 문까지. 일하는 중이면 아무것도 안 함 (퇴근 때 걸어감)
func walk_home(p: Dictionary) -> void:
	var key: String = "p:%d" % int(p.id)
	if agents.has(key):
		return
	if dirty:
		_rebuild()
	var from: Vector2i = door(CASTLE)
	if int(p.get("stand", 0)) != 0 and not _terr().by_uid(int(p.stand)).is_empty():
		from = door(int(p.stand))
	var a: Dictionary = {"key": key, "kind": "home", "who": p, "home": int(p.home), "cell": from, "path": [] as Array[Vector2i],
		"step": 0.0, "step_cost": 0.0, "task": {"type": "home"}, "work": 0.0, "wait": 0, "eff": 1.0}
	agents[key] = a
	_to_home(a)


func _to_home(a: Dictionary) -> void:
	a.kind = "home"
	var who: Dictionary = a.who
	a.home = (_terr().guild_uid() if who.get("id") is String else int(who.get("home", 0))) if int(a.home) < 0 else int(a.home)
	a.erase("slow")
	a.task = {"type": "home"}
	a.work = 0.0
	if not _go(a, rest_door(a.who)) or (a.path as Array).is_empty():
		agents.erase(String(a.key))


## 근무가 끝난 뒤 1분 (저녁 · 밤, C-078): 집으로 걷는 사람 · 퇴근길 손님 (C-213)만 움직임. 광장 축제에 모인 사람은 광장에 (걷기 끝)
func walk_tick() -> void:
	var t: TerritoryLogic = _terr()
	for key: String in agents.keys():
		var a: Dictionary = agents[key]
		if int(a.get("daze", 0)) > 0:  # 건물이 옮겨져 어리둥절 (C-188 · C-244): 저녁에도 낮처럼 잠깐 멈춤
			a.daze = int(a.daze) - 1
			continue
		if a.kind == "hurt":
			if not t.book.is_hurt(a.who):
				_recover(a, a.who)
			continue
		if a.kind == "visit" and not (t.life != null and t.life.attending(a.who)):
			if (a.path as Array).is_empty() or _move(a):
				_do_visit(a)
			continue
		if a.kind != "home" or (t.life != null and t.life.attending(a.who)) or _move(a):
			agents.erase(key)


func to_dict() -> Dictionary:
	var saved_agents: Array = []  # 지도 위 사람 자리 · 가던 길 · 하던 일 (C-242). who는 빼고 key로 다시 찾음
	for key: String in agents:
		saved_agents.append(_agent_save(agents[key]))
	saved_agents.append_array(_saved_agents.map(func(e: Dictionary) -> Dictionary: return e.duplicate(true)))
	saved_agents.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return String(x.key) < String(y.key))  # 아직 못 되살린 동료가 있어도 같은 순서
	return {"stock": stock_of.duplicate(), "incoming": incoming.duplicate(), "seen": seen.keys(), "today_in": today_in.duplicate(), "today_out": today_out.duplicate(), "history": history.duplicate(true), "keep_goal": keep_goal.duplicate(),
		"agents": saved_agents, "ticket": _ticket}


# ── 사람 자리 저장 (C-242) ──────────────────────────────

const _AGENT_INTS: Array[String] = ["home", "wait", "eat_wait", "daze"]
const _AGENT_FLOATS: Array[String] = ["step", "step_cost", "work", "eff", "slow"]
## 할 일 (task) 안에서 정수로 되돌릴 값 (JSON은 실수로 돌려줌)
const _TASK_INTS: Array[String] = ["uid", "ticket", "mins"]


## 사람 한 명 → JSON에 쓸 수 있는 사전 (칸 = [x, y])
func _agent_save(a: Dictionary) -> Dictionary:
	var e: Dictionary = {"key": String(a.key), "kind": String(a.kind), "cell": _xy(a.cell), "path": (a.path as Array).map(_xy), "task": _plain(a.task)}
	for k: String in _AGENT_INTS + _AGENT_FLOATS:
		if a.has(k):
			e[k] = a[k]
	if a.has("visits"):
		e["visits"] = (a.visits as Array).duplicate()
	return e


static func _xy(c: Vector2i) -> Array:
	return [c.x, c.y]


static func _cell_of(v: Variant) -> Vector2i:
	if v is Vector2i:
		return v
	var arr: Array = v
	return Vector2i(int(arr[0]), int(arr[1]))


## 사전 · 배열 안의 칸을 [x, y]로 (task.at · task.src.pos)
static func _plain(v: Variant) -> Variant:
	if v is Vector2i:
		return _xy(v)
	if v is Dictionary:
		var out: Dictionary = {}
		for k: Variant in v:
			out[k] = _plain(v[k])
		return out
	if v is Array:
		return (v as Array).map(_plain)
	return v


## 저장된 할 일 → 게임 값 (at · pos = 칸, uid · ticket · mins = 정수)
static func _task_back(v: Dictionary) -> Dictionary:
	var out: Dictionary = {}
	for k: String in v:
		var x: Variant = v[k]
		if k in ["at", "pos"]:
			out[k] = _cell_of(x)
		elif x is Dictionary:
			out[k] = _task_back(x)
		elif k in _TASK_INTS and (x is float or x is int):
			out[k] = int(x)
		else:
			out[k] = x
	return out


## 저장에서 읽은 사람 자리를 되살림. prefixes = 이번에 되살릴 key 머리 ("p:" = 불러오기 끝, "c:" · "h:" = 런이 동료 목록을 채운 뒤).
## 사람이 없음 · 맡은 건물이 없음 · 칸이 지도 밖이면 그 사람만 버림 (집 문에서 새로 나옴)
func restore_agents(prefixes: Array[String]) -> void:
	var t: TerritoryLogic = _terr()
	var left: Array = []
	for e: Dictionary in _saved_agents:
		var key: String = String(e.get("key", ""))
		if not prefixes.any(func(pre: String) -> bool: return key.begins_with(pre)):
			left.append(e)
			continue
		var a: Dictionary = _agent_back(t, e)
		if not a.is_empty():
			agents[key] = a
	_saved_agents = left


## 저장된 한 명 → agents 사전. 되살릴 수 없으면 {}
func _agent_back(t: TerritoryLogic, e: Dictionary) -> Dictionary:
	var key: String = String(e.get("key", ""))
	var who: Dictionary = {}
	var id: String = key.substr(2)
	if key.begins_with("p:"):
		who = t.book.by_id(int(id))
	elif key.begins_with("c:"):
		who = t.companions.get(id, {})
	elif key.begins_with("h:"):
		for h: Dictionary in t.hunters:
			if String(h.id) == id:
				who = h
	if who.is_empty() or not e.has("cell"):
		return {}
	var size: Vector2i = t.map.size()
	var inside: Callable = func(c: Vector2i) -> bool: return c.x >= 0 and c.y >= 0 and c.x < size.x and c.y < size.y
	var cell: Vector2i = _cell_of(e.cell)
	var path: Array[Vector2i] = []
	for c: Variant in e.get("path", []):
		path.append(_cell_of(c))
	if not inside.call(cell) or not path.all(inside):
		return {}
	var kind: String = String(e.get("kind", ""))
	var home: int = int(e.get("home", 0))
	if kind in ["seat", "super"] and home != CASTLE and t.by_uid(home).is_empty():
		return {}  # 일하던 건물이 없어짐
	var task: Dictionary = _task_back(e.get("task", {}))
	if task.has("uid") and String(task.get("type", "")) in ["build", "visit", "look"] and t.by_uid(int(task.uid)).is_empty():
		return {}
	var a: Dictionary = {"key": key, "kind": kind, "who": who, "home": home, "cell": cell, "path": path, "task": task}
	for k: String in _AGENT_INTS:
		if e.has(k):
			a[k] = int(e[k])
	for k: String in _AGENT_FLOATS:
		if e.has(k):
			a[k] = float(e[k])
	for k: String in ["step", "step_cost", "work"]:
		if not a.has(k):
			a[k] = 0.0
	if not a.has("wait"):
		a.wait = 0
	if not a.has("eff"):
		a.eff = 1.0
	if e.has("visits"):
		a.visits = (e.visits as Array).map(func(v: Variant) -> int: return int(v))
	return a


## 저장 읽기
func load_dict(d: Dictionary) -> void:
	keep_goal.clear()
	for res: String in d.get("keep_goal", {}):
		keep_goal[res] = int(d.keep_goal[res])
	stock_of.clear()
	incoming.clear()
	for res: String in d.get("stock", {}):
		put_item(res, int(d.stock[res]))
	for res: String in d.get("incoming", {}):
		incoming[res] = int(d.incoming[res])
	if overflowing():
		for res: String in STORED:
			if stock(res) > capacity(res) and not incoming.has(res):
				incoming[res] = stock(res) - capacity(res)
	seen.clear()  # 생긴 적 있는 자원 (C-079): 옛 저장은 지금 가진 것만
	for res in d.get("seen", []):
		seen[String(res)] = true
	for res: String in stock_of:
		seen[res] = true
	today_in.clear()
	today_out.clear()
	for res: String in d.get("today_in", {}):
		today_in[res] = int(d.today_in[res])
	for res: String in d.get("today_out", {}):
		today_out[res] = int(d.today_out[res])
	agents.clear()  # 사람 자리 (C-242): 영지민은 불러오기 끝에, 동료 · 관리인은 런이 목록을 채운 뒤 restore_agents. 옛 저장은 없음 → 집 문에서 나옴
	_saved_agents = (d.get("agents", []) as Array).duplicate(true)
	_ticket = int(d.get("ticket", 0))
	history.clear()
	for res: String in d.get("history", {}):  # C-181 전 저장은 빈 7일
		history[res] = (d.history[res] as Array).map(func(v: Variant) -> int: return int(v))
	dirty = true


## 영지민 · 영주가 함께 쓰는 길 (바뀌었으면 다시 만듦)
func _walk_grid() -> AStarGrid2D:
	if dirty:
		_rebuild()
	return _astar


## 영주가 설 수 있는 칸
func lord_walkable(pos: Vector2i) -> bool:
	var grid: AStarGrid2D = _walk_grid()
	return grid.is_in_boundsv(pos) and not grid.is_point_solid(pos)


func _lord_nearest(pos: Vector2i) -> Vector2i:
	if lord_walkable(pos):
		return pos
	for r in range(1, 7):
		var best := Vector2i(-1, -1)
		for y in range(pos.y - r, pos.y + r + 1):
			for x in range(pos.x - r, pos.x + r + 1):
				var c := Vector2i(x, y)
				if lord_walkable(c) and (best.x < 0 or Vector2(c).distance_to(pos) < Vector2(best).distance_to(pos)):
					best = c
		if best.x >= 0:
			return best
	return pos


## 영주 걷기 (C-017): from → to 길 (시작 칸 빼고 도착 칸 포함, 8방향). 못 가면 빈 배열. 도착 칸이 막혔으면 그 옆까지
func path_for_lord(from: Vector2i, to: Vector2i) -> Array[Vector2i]:
	var grid: AStarGrid2D = _walk_grid()
	var goal: Vector2i = _lord_nearest(to)
	if not lord_walkable(from) or not lord_walkable(goal) or from == goal:
		return []
	var path: Array[Vector2i] = grid.get_id_path(from, goal)
	if not path.is_empty():
		path.remove_at(0)
	return path
