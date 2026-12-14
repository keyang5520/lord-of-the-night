class_name Logistics
extends RefCounted
## 자원 운반과 보관 (logistics.md, C-009). TerritoryLogic이 들고 있고, 화면 없이 분 단위로 돌아간다.
##
## - 보관: 나무·돌·철·식량은 보관 건물 칸 안에 있는 것만 영지 자원 (성 지하 창고 · 목재 야적장 · 석재 창고 · 식당).
##   재료 아이템(약초·가죽 …)은 칸 없이 성(items)에. 금화·피는 운반 없이 바로.
## - 더미: 캐거나 철거하거나 칸이 모자라면 땅에 쌓임 → 건축 · 채집 영지민이 가장 가까운 알맞은 보관 건물로 나름.
## - 영지민 (residents.md 7-1): 건축은 공사 · 재료 배달 · 더미 운반, 칸 없는 채집은 캐기 · 재료 더미, 칸에 앉은 영지민은 자기 건물에서 만들어 직접 나름, 구울은 건축 + 채집.
##   한 칸 걷기 1분, 짐을 들면 1.5분. 길은 AStarGrid2D (건물·성·포탈·폐허·버섯 동굴은 못 지나감, 숲·바위는 느림).
## 1분 = tick(). 낮이 끝나면 end_day()가 들고 있던 짐을 내려놓고 영지민을 집으로 보냄 (지도에서 사라짐).

## 성 지하 창고 (stores 열쇠)
const CASTLE: int = 0
## 칸이 있는 자원 (나머지 재료 아이템은 성에 칸 없이)
const STORED: Array[String] = ["wood", "stone", "iron", "ore", "plank", "brick", "grain", "fish", "meat", "fruit", "flour", "smoked"]
## 운반 없이 바로 들어오고 바로 빠지는 것
const IMMEDIATE: Array[String] = ["gold", "blood"]
## 못 지나가는 땅: 성 · 포탈 · 버섯 동굴 · 철광맥 · 물 · 절벽 (건물·폐허는 따로, C-010) + 보라 늪 전부 (영지민·구울은 안 들어감, C-018)
const SOLID: Array[String] = ["C", "P", "M", "I", "W", "#", "B", "X", "V", "U", "K", "D", "T", "J", "Y"]
## 영주 진흙 걸음 (C-018): 이만큼 느림
const MUD_SLOW: float = 1.5
## 일거리가 없을 때 다시 찾기까지 (분)
const IDLE_RETRY: int = 5
## 꽉 참 경고를 다시 내기까지 (분)
const WARN_EVERY: int = 60

var _t: WeakRef
## 보관 건물마다 든 양: uid (0 = 성 지하 창고) → {자원: 수}
var stores: Dictionary = {CASTLE: {}}
## 땅의 더미: [{id, pos: Vector2i, res, n}]
var piles: Array[Dictionary] = []
var next_pile: int = 1
## 지도 위에서 일하는 영지민·구울: "p:<id>" · "g:<id>" → {key, kind (build 건축 · gather 칸 없는 채집 · seat 칸에 앉음 · ghoul 구울: 건축 + 채집), who, home, cell, path, step, step_cost, task, carry_res, carry_n, work, wait, eff}
var agents: Dictionary = {}
## 입고 알림 (화면이 자원 바 옆에 "+2 나무"로 띄우고 비움): [{res, n, pos: Vector2}]
var deposits: Array[Dictionary] = []
## 이번 분에 생긴 보고 문장 (완공 · 꽉 참). TerritoryLogic.work_hour가 가져감
var lines: Array[String] = []
## 길 다시 만들기 (건물·개간이 바뀌면)
var dirty: bool = true
var _astar: AStarGrid2D = AStarGrid2D.new()
var _doors: Dictionary = {}
var _warned: Dictionary = {}
## 하루 처음 캔 버섯 (피버섯은 하루 한 번)
var mushroom_today: bool = false


func _init(territory: TerritoryLogic) -> void:
	_t = weakref(territory)


func _terr() -> TerritoryLogic:
	return _t.get_ref()


func _rules() -> TerritoryRules:
	return _terr().rules


# ── 보관 ──────────────────────────────────────────────

## 보관 건물 uid 목록 (성 지하 창고 0 + 다 지은 보관 건물)
func store_ids() -> Array[int]:
	var list: Array[int] = [CASTLE]
	for b in _terr().buildings:
		if b.days_left == 0 and not TerritoryLogic.building_data(b.id).storage.is_empty():
			list.append(int(b.uid))
	return list


func store_cap(uid: int, res: String) -> int:
	if uid == CASTLE:
		return int(_rules().cellar_storage.get(res, 0))
	var b: Dictionary = _terr().by_uid(uid)
	if b.is_empty() or b.days_left > 0:
		return 0
	var cap: int = TerritoryLogic.building_data(b.id).storage_cap(res, int(b.get("level", 1)))
	return roundi(cap * (1.0 + _terr().edict_value("wide_storage") / 100.0))  # 칙령 「넓은 창고」


func store_amount(uid: int, res: String) -> int:
	return int(stores.get(uid, {}).get(res, 0))


func room(uid: int, res: String) -> int:
	return maxi(store_cap(uid, res) - store_amount(uid, res), 0)


## 이 보관 건물이 새 짐을 받나 (창고 패널 "이 창고는 받지 않음")
func accepts(uid: int, res: String) -> bool:
	if not STORED.has(res):
		return uid == CASTLE
	if uid != CASTLE and _terr().by_uid(uid).get("refuse", false):
		return false
	return store_cap(uid, res) > 0


## 보관 합계 (재료 아이템은 성에 있는 수). 음식(인분)은 Kitchen, 식량 재료는 여기 (C-024)
func stock(res: String) -> int:
	if not STORED.has(res):
		return int(_terr().items.get(res, 0))
	var total: int = 0
	for uid: int in stores:
		total += int(stores[uid].get(res, 0))
	return total


## 상한 (보관 칸 합)
func capacity(res: String) -> int:
	var total: int = 0
	for uid in store_ids():
		total += store_cap(uid, res)
	return total


func _put(uid: int, res: String, n: int) -> void:
	if n == 0:
		return
	if not STORED.has(res):
		_terr().items[res] = int(_terr().items.get(res, 0)) + n
		return
	if not stores.has(uid):
		stores[uid] = {}
	stores[uid][res] = int(stores[uid].get(res, 0)) + n
	if int(stores[uid][res]) <= 0:
		stores[uid].erase(res)


## 운반 없이 들어오는 양 (밤 전리품 · 보상 · 사건): 성부터 칸에 넣고, 남는 건 더미 (기본: 포탈 앞)
func add(res: String, n: int, overflow_at: Vector2i = Vector2i(-1, -1)) -> void:
	if n <= 0:
		return
	if not STORED.has(res):
		_put(CASTLE, res, n)
		return
	for uid in store_ids():
		var put: int = mini(n, room(uid, res))
		_put(uid, res, put)
		n -= put
		if n == 0:
			return
	add_pile(overflow_at if overflow_at.x >= 0 else portal_door(), res, n)


## 바로 빠지는 양 (사건 · 테스트): 성부터
func remove(res: String, n: int) -> void:
	if not STORED.has(res):
		_terr().items[res] = maxi(int(_terr().items.get(res, 0)) - n, 0)
		return
	var order: Array[int] = store_ids()
	order.erase(CASTLE)
	order.push_front(CASTLE)
	for uid in order:
		var take: int = mini(n, store_amount(uid, res))
		_put(uid, res, -take)
		n -= take
		if n <= 0:
			return
	# 칸 밖에 남은 것 (철거된 창고 등)
	for uid: int in stores.keys():
		var take: int = mini(n, store_amount(uid, res))
		_put(uid, res, -take)
		n -= take


## 합계를 바로 맞춤 (wood = 10 같은 대입). 늘면 add, 줄면 remove
func set_total(res: String, value: int) -> void:
	var now: int = stock(res)
	if value > now:
		add(res, value - now)
	elif value < now:
		remove(res, now - value)


## 땅에 더미 (같은 칸 같은 자원이면 합침)
func add_pile(pos: Vector2i, res: String, n: int) -> void:
	if n <= 0:
		return
	if res == "food":  # 예전 저장의 식량 더미 → 곡식 (C-024)
		res = "grain"
	for p in piles:
		if p.pos == pos and p.res == res:
			p.n += n
			return
	piles.append({"id": next_pile, "pos": pos, "res": res, "n": n})
	next_pile += 1


## 아직 창고에 안 들어간 양: 영지민이 들고 있는 짐 + 건물 출고 칸 (식량 종류 장부를 맞출 때, C-020)
func in_transit(res: String) -> int:
	var total: int = 0
	for a: Dictionary in agents.values():
		if String(a.get("carry_res", "")) == res:
			total += int(a.get("carry_n", 0))
	for b: Dictionary in _terr().buildings:
		total += int(b.get("output", {}).get(res, 0))
	return total


## 땅의 더미 합 (자원 바 툴팁)
func piled(res: String) -> int:
	var total: int = 0
	for p in piles:
		if p.res == res:
			total += int(p.n)
	return total


## 운반 중 (자원 바 툴팁)
func carried(res: String) -> int:
	var total: int = 0
	for a: Dictionary in agents.values():
		if a.carry_res == res:
			total += int(a.carry_n)
	return total


func carry_size(res: String) -> int:
	return int(_rules().carry.get(res, _rules().carry_default))


func store_name(uid: int) -> String:
	return "영주 집" if uid == CASTLE else TerritoryLogic.building_data(_terr().by_uid(uid).get("id", "house")).display_name


# ── 건설 현장 (재료 배달) ─────────────────────────────

## 재료를 기다리는 현장: 짓는 건물 · 올리는 건물 · 대장간 주문 ({need: {자원: 남은 수}}가 비어 있지 않은 것)
func sites() -> Array[Dictionary]:
	var list: Array[Dictionary] = []
	for b in _terr().buildings:
		if not b.get("need", {}).is_empty():
			list.append(b)
	for o in _terr().orders:
		if not o.get("need", {}).is_empty():
			list.append(o)
	return list


## 목수 (· 돕는 노는 영지민)가 할 일이 있나 (C-052): 잔해 뒤지기 · 공사 · 현장 재료 · 땅의 더미
func has_build_work() -> bool:
	var t: TerritoryLogic = _terr()
	return not t.search_orders.is_empty() or not sites().is_empty() or not piles.is_empty() or t.buildings.any(func(b: Dictionary) -> bool: return t.is_build_site(b))


## 현장이 있는 건물 uid (대장간 주문은 대장간)
func site_uid(site: Dictionary) -> int:
	if site.has("pos"):
		return int(site.uid)
	return int(_terr().smithy().get("uid", 0))


## 아직 창고에 있지만 현장에 갈 것 (새 주문이 못 쓰는 양): 남은 필요 − 지금 들고 가는 양
func committed(res: String) -> int:
	var total: int = 0
	for site in sites():
		total += int(site.need.get(res, 0))
	for a: Dictionary in agents.values():
		if a.task.get("type", "") == "deliver" and a.task.stage == "drop" and a.carry_res == res:
			total -= int(a.carry_n)
	return maxi(total, 0)


## 현장에 재료가 다 왔을 때: 건축 영지민이 붙어 지음 (buildings.md 2-0)
func _site_filled(site: Dictionary) -> void:
	if not site.has("pos"):
		return  # 대장간 주문: 낮이 끝날 때 완성
	lines.append("%s: %s재료가 다 모여 공사를 시작합니다" % [TerritoryLogic.building_data(site.id).display_name, "업그레이드 " if site.get("upgrading", false) else ""])


## 현장에 재료 내려놓기. 남는 건 더미
func _drop_at_site(site: Dictionary, res: String, n: int, at: Vector2i) -> void:
	var need: int = int(site.need.get(res, 0))
	var used: int = mini(need, n)
	if used >= need:
		site.need.erase(res)
	else:
		site.need[res] = need - used
	add_pile(at, res, n - used)
	if site.need.is_empty():
		_site_filled(site)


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
		var rs: Vector2i = TerritoryLogic.building_data(r.building).size
		for y in rs.y:
			for x in rs.x:
				_astar.set_point_solid(Vector2i(int(r.x) + x, int(r.y) + y), true)
	_doors.clear()
	dirty = false
	_lord_dirty = true


## 한 칸의 땅 → 길찾기 (못 지나감 · 숲·바위는 2배 느림)
func _set_ground(c: Vector2i, map_ch: String, t: TerritoryLogic) -> void:
	var g: String = map_ch
	if (g == "F" or g == "R") and t.cleared.has("%d,%d" % [c.x, c.y]):
		g = "."
	_astar.set_point_solid(c, g in SOLID)
	var weight: float = 2.0 if g == "F" or g == "R" else 1.0
	if t.is_road(c):
		weight = 1.0 / t.road_speed()  # 도로 위 걷기 ×1.5 (C-052): 길찾기도 도로를 고름
	_astar.set_point_weight_scale(c, weight)


## 캐서 빈 땅이 됐거나 다시 자란 칸 하나만 길찾기에 반영 (전체를 다시 만들지 않음)
func refresh_cell(c: Vector2i) -> void:
	if dirty or _astar == null or not _astar.is_in_boundsv(c):
		return
	_set_ground(c, _terr().map.tile(c), _terr())
	_lord_dirty = true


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


## 건물 앞 칸 (uid 0 = 성문)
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


## 포탈 앞 (밤 전리품이 넘치면 여기 더미)
func portal_door() -> Vector2i:
	if dirty:
		_rebuild()
	if not _doors.has(-1):
		var rect: Rect2i = _terr().map.portal_rect()
		_doors[-1] = _door_of_rect(rect) if rect.size != Vector2i.ZERO else door(CASTLE)
	return _doors[-1]


## 폐허 앞 (성 지하 창고 폐허는 성문)
func ruin_door(ruin_id: String) -> Vector2i:
	var r: Dictionary = _terr().map.ruin(ruin_id)
	if r.is_empty() or int(r.x) < 0:
		return door(CASTLE)
	var size: Vector2i = TerritoryLogic.building_data(r.building).size if r.building != "" else Vector2i.ONE
	return _door_of_rect(Rect2i(Vector2i(int(r.x), int(r.y)), size))


## 캐는 자리: 걸을 수 있는 칸이면 그 칸 (숲·바위·약초밭), 아니면 옆 칸 (버섯 동굴)
func mine_spot(cell: Vector2i) -> Vector2i:
	return cell if walkable(cell) else _door_of_rect(Rect2i(cell, Vector2i.ONE))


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


func _next_step(a: Dictionary) -> void:
	if a.path.is_empty():
		return
	var d: Vector2i = a.path[0] - a.cell
	var cost: float = 1.4142 if d.x != 0 and d.y != 0 else 1.0
	if _terr().is_road(a.path[0]) and _terr().is_road(a.cell):
		cost /= _terr().road_speed()  # 도로에서 도로로 걸으면 빠름 (C-052)
	a.step_cost = cost
	a.step = cost


## 1분 걷기. 도착했으면 true
func _move(a: Dictionary) -> bool:
	var per_cell: float = _rules().carry_walk_minutes if a.carry_n > 0 else _rules().walk_minutes
	var budget: float = 1.0 / maxf(per_cell, 0.01)
	while budget > 0.0 and not a.path.is_empty():
		if budget >= a.step:
			budget -= a.step
			a.cell = a.path.pop_front()
			_next_step(a)
		else:
			a.step -= budget
			budget = 0.0
	return a.path.is_empty()


## 지도에 그릴 자리 (칸 좌표, 가운데 = +0.5). frac = 지금 분이 얼마나 지났나 (0~1, C-012):
## 로직은 1분에 한 번 움직이므로, 그 사이는 다음 분에 갈 만큼을 미리 따라가 칸 사이를 같은 속도로 미끄러짐
func draw_pos(a: Dictionary, frac: float = 0.0) -> Vector2:
	var half := Vector2(0.5, 0.5)
	var from := Vector2(a.cell)
	if a.path.is_empty() or a.step_cost <= 0.0:
		return from + half
	var per_cell: float = _rules().carry_walk_minutes if a.carry_n > 0 else _rules().walk_minutes
	var budget: float = clampf(frac, 0.0, 1.0) / maxf(per_cell, 0.01)
	var step: float = a.step
	var cost: float = a.step_cost
	for i in a.path.size():
		var to := Vector2(a.path[i])
		if budget < step:
			return from.lerp(to, 1.0 - (step - budget) / cost) + half
		budget -= step
		from = to
		if i + 1 < a.path.size():
			var d: Vector2i = a.path[i + 1] - a.path[i]
			cost = 1.4142 if d.x != 0 and d.y != 0 else 1.0
			step = cost
	return from + half


## 걷는 중인가 (그림: 통통 흔들림)
func is_walking(a: Dictionary) -> bool:
	return not a.path.is_empty() and a.step_cost > 0.0


## 지금 제자리에서 하는 일 (그림: 도구 휘두르기). {} = 걷는 중 · 쉬는 중 · 짐 나르기.
## act: chop(숲, 도끼) · dig(바위, 곡괭이) · reap(약초밭, 낫) · forage(버섯) · pick(과일) · build(망치) · search(잔해) · craft(건물 일, b = 건물 id)
## at: 일하는 대상의 칸 좌표 (얼굴 방향)
func action(a: Dictionary) -> Dictionary:
	if a.is_empty() or is_walking(a):
		return {}
	var t: TerritoryLogic = _terr()
	var task: Dictionary = a.task
	match String(task.get("type", "")):
		"mine":
			var cell: Vector2i = TerritoryLogic.cell_of(task.cell)
			var act: String = {"F": "chop", "R": "dig", "H": "reap", "M": "forage"}.get(t.ground(cell), "dig")
			return {"act": act, "at": Vector2(cell) + Vector2(0.5, 0.5)}
		"pick":
			return {"act": "pick", "at": Vector2(TerritoryLogic.cell_of(task.cell)) + Vector2(0.5, 0.5)}
		"supervise":  # 감독 동료 (C-052): 건물 앞에서 망치질 몸짓
			var sb: Dictionary = t.by_uid(int(a.home))
			return {} if sb.is_empty() else {"act": "craft", "b": String(sb.id), "at": t.center_of(sb)}
		"plant":  # 숲지기 묘목 (C-052)
			return {"act": "dig", "at": Vector2(TerritoryLogic.cell_of(task.cell)) + Vector2(0.5, 0.5)}
		"field":  # 농가 밭 (C-052)
			return {"act": "reap" if bool(task.get("harvest", false)) else "dig", "at": Vector2(TerritoryLogic.cell_of(task.cell)) + Vector2(0.5, 0.5)}
		"build":
			var b: Dictionary = t.by_uid(int(task.uid))
			return {} if b.is_empty() else {"act": "build", "at": t.center_of(b)}
		"search":
			var r: Dictionary = t.map.ruin(String(task.ruin))
			return {} if r.is_empty() else {"act": "search", "at": Vector2(t.ruin_rect(r).get_center())}
		"produce":
			if task.get("stage", "") != "work":
				return {}
			var b: Dictionary = t.by_uid(int(a.home))
			return {} if b.is_empty() else {"act": "craft", "b": String(b.id), "at": t.center_of(b)}
	return {}


# ── 영지민 ──────────────────────────────────────────────

## 지금 일할 영지민·구울을 agents에 맞춤 (일자리가 바뀌면 들고 있던 짐은 그 자리에 더미).
## C-052: 목수 칸 → "build" · 반경 건물 칸 (벌목장 · 채석장 · 채집꾼 · 숲지기) → "range" · 나머지 칸 → "seat".
## 목수가 없고 짓거나 나를 일이 있으면 노는 영지민 (없으면 쉬는 근무 영지민)이 "build"로 도움
func _sync_agents() -> void:
	var t: TerritoryLogic = _terr()
	var want: Dictionary = {}
	var evening: bool = t.life != null and t.life.evening()  # 모닥불 시간 (C-031): 일 끝 → 우물 앞
	var helpers: Array[Dictionary] = []
	var busy: bool = agents.values().any(func(a: Dictionary) -> bool:  # 돕던 일(짐 · 공사)은 끝까지 (도중에 빼면 짐을 내려놓고 다시 주움)
		return a.kind == "build" and int(a.home) == 0 and String(a.key).begins_with("p:") and (not a.task.is_empty() or int(a.carry_n) > 0))
	if not evening and t.book.builders("day").is_empty() and (busy or has_build_work()):
		helpers = t.book.build_crew("day")
	for p in t.book.people:
		if evening:
			continue
		if helpers.has(p) and int(p.work) == 0:
			if t.book.awake(p):
				want["p:%d" % p.id] = ["build", p, 0]
			continue
		if not t.book.works_in(p, "day") or not p.get("on_shift", true) or int(p.work) == 0:
			continue
		if p.job == "build":
			want["p:%d" % p.id] = ["build", p, int(p.work)]
		elif TerritoryLogic.building_data(String(t.by_uid(int(p.work)).get("id", "house"))).work_radius > 0:
			want["p:%d" % p.id] = ["range", p, int(p.work)]
		else:
			want["p:%d" % p.id] = ["seat", p, int(p.work)]
	for g in t.book.ghouls:
		if g.fed:
			want["g:%d" % g.id] = ["ghoul", g, 0]
	for unit_id: String in t.companions:  # 감독하는 동료 (C-052): 성에서 걸어가 그 건물 앞에 붙어 있음
		var sb: Dictionary = t.assigned_building(unit_id)
		if not evening and not sb.is_empty() and sb.days_left == 0:
			want["c:" + unit_id] = ["super", t.companions[unit_id], int(sb.uid)]
	for key: String in agents.keys():
		var a: Dictionary = agents[key]
		if a.task.get("type", "") == "eat" and want.has(key):
			continue  # 밥 먹는 중엔 일자리가 바뀌어도 다 먹고 바꿈
		if not want.has(key) or want[key][0] != a.kind or want[key][2] != a.home:
			_drop_carry(a)
			agents.erase(key)
	for key: String in want:
		if agents.has(key):
			continue
		var who: Dictionary = want[key][1]
		var start: Vector2i = door(CASTLE)
		if key.begins_with("p:") and int(who.get("home", 0)) != 0:
			start = door(int(who.home))
		agents[key] = {"key": key, "kind": want[key][0], "who": who, "home": want[key][2], "cell": start, "path": [] as Array[Vector2i],
			"step": 0.0, "step_cost": 0.0, "task": {}, "carry_res": "", "carry_n": 0, "work": 0.0, "wait": 0, "eff": _eff(key, who)}


func _eff(key: String, who: Dictionary) -> float:
	return maxf(_terr().book.efficiency(who), 0.1) if key.begins_with("p:") else 1.0


## 솜씨 ★ 속도 배수 (영지민만, residents.md 7장)
func _star(a: Dictionary, skill: String) -> float:
	return _terr().book.star_speed(a.who, skill) if String(a.key).begins_with("p:") else 1.0


## 도구 (C-052): 채집 칸에 앉아 도구를 받은 영지민은 채집 +50%
func _tool(a: Dictionary) -> float:
	return 1.0 + _rules().tool_gather_bonus if String(a.key).begins_with("p:") and _terr().has_tool(a.who) else 1.0


## 한 시간마다 개인 효율 다시 (기분·빈혈·수면이 바뀜)
func refresh_eff() -> void:
	for a: Dictionary in agents.values():
		a.eff = _eff(a.key, a.who)


## 1분
func tick() -> void:
	if dirty:
		_rebuild()
	_sync_agents()
	for a: Dictionary in agents.values():
		if int(a.get("eat_wait", 0)) > 0:
			a.eat_wait = int(a.eat_wait) - 1
		if not a.path.is_empty() and not _move(a):
			continue
		if a.task.get("type", "") == "eat":
			_do_eat(a)
			continue
		if a.kind == "seat":
			_seat(a)
		elif a.kind == "super":
			_supervise(a)
		else:
			_worker(a)


## 감독 동료 (C-052): 건물 문 앞까지 걸어가서 감독 (효과는 TerritoryLogic.efficiency · special)
func _supervise(a: Dictionary) -> void:
	if a.task.is_empty():
		if _go(a, door(int(a.home))):
			a.task = {"type": "supervise"}


func _clear_task(a: Dictionary) -> void:
	a.task = {}
	a.path = []
	a.work = 0.0


## 들고 있던 짐을 그 자리에 더미로
func _drop_carry(a: Dictionary) -> void:
	if a.carry_n > 0:
		add_pile(a.cell, a.carry_res, a.carry_n)
	a.carry_res = ""
	a.carry_n = 0


## 짐을 보관 건물에 내려놓음. 칸이 모자라면 남는 건 그 자리에 더미 + 경고
func _deposit(a: Dictionary, uid: int) -> void:
	var res: String = a.carry_res
	var n: int = a.carry_n
	var put: int = n if not STORED.has(res) else mini(n, room(uid, res) if accepts(uid, res) else 0)
	_put(uid, res, put)
	if put > 0:
		deposits.append({"res": res, "n": put, "pos": Vector2(a.cell) + Vector2(0.5, 0.5)})
		if deposits.size() > 40:  # 화면이 안 가져가면 (빨리 감기·테스트) 오래된 것부터 버림
			deposits.pop_front()
	if put < n:
		add_pile(a.cell, res, n - put)
		_warn_full(res, uid)
	a.carry_res = ""
	a.carry_n = 0


func _warn_full(res: String, uid: int) -> void:
	var now: int = _terr().minute
	if _warned.has(res) and now - int(_warned[res]) < WARN_EVERY:
		return
	_warned[res] = now
	lines.append("%s%s 꽉 찼습니다 (%s). 남은 건 땅에 쌓아 둡니다." % [store_name(uid), "이" if uid == CASTLE else "가", TerritoryLogic.resource_name(res)])


## 짐을 맡길 가장 가까운 보관 건물 (오는 중인 짐까지 빼고 칸이 남은 곳). 없으면 -1
func _dest_for(res: String, from: Vector2i, exclude_incoming: bool = true) -> int:
	if Kitchen.is_ingredient(res):  # 식량 재료는 식재창고 먼저 (안 상함), 없거나 꽉 차면 창고 (C-024)
		var pantry: int = _dest_among(res, from, exclude_incoming, true)
		if pantry >= 0:
			return pantry
	return _dest_among(res, from, exclude_incoming, false)


func _dest_among(res: String, from: Vector2i, exclude_incoming: bool, pantry_only: bool) -> int:
	var best: int = -1
	var best_d: float = INF
	for uid in store_ids():
		if pantry_only and String(_terr().by_uid(uid).get("id", "")) != "pantry":
			continue
		if not accepts(uid, res):
			continue
		if STORED.has(res):
			var free: int = room(uid, res) - (_incoming(uid, res) if exclude_incoming else 0)
			if free <= 0:
				continue
		var d: float = Vector2(door(uid)).distance_to(from)
		if d < best_d:
			best_d = d
			best = uid
	return best


## 이 보관 건물로 오는 중인 짐
func _incoming(uid: int, res: String) -> int:
	var total: int = 0
	for a: Dictionary in agents.values():
		if a.task.get("dest", -99) == uid and a.task.get("res", "") == res:
			total += int(a.task.n)
	return total


## 이 보관 건물에서 가져가려고 가는 중인 양
func _pickups(uid: int, res: String) -> int:
	var total: int = 0
	for a: Dictionary in agents.values():
		if a.task.get("type", "") == "deliver" and a.task.stage == "pickup" and a.task.src == uid and a.task.res == res:
			total += int(a.task.n)
	return total


## 이 현장에 이 재료를 가져가는 중 (가지러 가는 중 + 들고 가는 중)
func _assigned(site: Dictionary, res: String) -> int:
	var total: int = 0
	for a: Dictionary in agents.values():
		if a.task.get("type", "") == "deliver" and is_same(a.task.site, site) and a.task.res == res:
			total += int(a.task.n)
	return total


func _claimed(type: String, field: String, value: Variant) -> bool:
	for a: Dictionary in agents.values():
		if a.task.get("type", "") == type and a.task.get(field) == value:
			return true
	return false


func _pile_reserved(pile: Dictionary) -> int:
	var total: int = 0
	for a: Dictionary in agents.values():
		if a.task.get("type", "") == "haul" and a.task.stage == "pickup" and a.task.pile == pile.id:
			total += int(a.task.n)
	return total


func _pile_by_id(id: int) -> Dictionary:
	for p in piles:
		if p.id == id:
			return p
	return {}


# ── 건축 · 채집 · 구울 (칸 없이 지도에서 일함) ──────────────────

func _worker(a: Dictionary) -> void:
	var task: Dictionary = a.task
	match String(task.get("type", "")):
		"deliver":
			_do_deliver(a)
		"haul":
			_do_haul(a)
		"build":
			_do_build(a)
		"search":
			_do_search(a)
		"mine":
			_do_mine(a)
		"pick":
			_do_pick(a)
		"plant":
			_do_plant(a)
		"field":
			_do_field(a)
		_:
			if _hungry(a) and _start_eat(a):
				return
			if a.wait > 0:
				a.wait -= 1
				return
			if not _pick_work(a):
				a.wait = IDLE_RETRY
				var rest_at: int = int(a.home) if a.kind == "range" else CASTLE  # 반경 건물 칸: 할 일이 없으면 그 건물 문 앞
				if a.cell != door(rest_at):
					_go(a, door(rest_at))


## 일거리 고르기 (logistics.md 3-1 · 3-1-1).
## 목수 (· 돕는 노는 영지민): 잔해 뒤지기 · 공사 → 현장 재료 배달 → 더미 (식량 먼저) → 다른 현장 돕기.
## 반경 건물 칸 (C-052): 반경 안 자기 더미 먼저 → 벌목장 표시한 숲 · 채석장 표시한 바위 · 채집꾼 덤불 · 약초 · 버섯 · 숲지기 묘목. 구울: 건축 + 개간
func _pick_work(a: Dictionary) -> bool:
	if a.kind == "range":
		return _pick_range(a)
	if a.kind == "build":
		return _pick_build(a) or _pick_haul(a, true) or _pick_help(a)
	return _pick_build(a) or _pick_haul(a, true) or _pick_mine(a) or _pick_help(a)


## 반경 건물 칸 영지민의 일거리 (C-052). 없으면 false → 건물 문 앞에서 놂 (노는 영지민으로 셈)
func _pick_range(a: Dictionary) -> bool:
	var t: TerritoryLogic = _terr()
	var b: Dictionary = t.by_uid(int(a.home))
	if b.is_empty() or b.days_left > 0:
		return false
	match String(b.id):
		"lumber_yard":
			return _pick_haul(a, false, false, b) or _pick_mine_in(a, b, ["F"], true)
		"quarry":
			return _pick_haul(a, false, false, b) or _pick_mine_in(a, b, ["R"], true)
		"forager_hut":
			return _pick_haul(a, true, true, b) or _pick_bush(a, b) or _pick_mine_in(a, b, ["H", "M"], false)
		"forester":
			return _pick_plant(a, b)
		"farm":  # 농가 (C-052): 거둔 곡식 나르기 → 익은 밭 거두기 → 빈 밭 씨 뿌리기
			return _pick_haul(a, true, true, b) or _pick_field(a, b)
	return false


## 이 칸이 이 건물의 일 반경 안인가 (C-052)
func in_range(b: Dictionary, cell: Vector2i) -> bool:
	var t: TerritoryLogic = _terr()
	return (Vector2(cell) + Vector2(0.5, 0.5)).distance_to(t.center_of(b)) <= float(TerritoryLogic.building_data(b.id).work_radius)


## 반경 건물의 지금 할 일 칸 ("x,y"): 벌목장 = 표시한 숲 · 채석장 = 표시한 바위 · 채집꾼 = 익은 덤불 · 약초밭 · 버섯 · 숲지기 = 심을 자리. 가까운 순
func range_targets(b: Dictionary) -> Array[String]:
	var t: TerritoryLogic = _terr()
	var list: Array[String] = []
	match String(b.id):
		"lumber_yard", "quarry":
			var want: String = "F" if b.id == "lumber_yard" else "R"
			for key in t.clear_orders:
				var c: Vector2i = TerritoryLogic.cell_of(key)
				if t.ground(c) == want and in_range(b, c):
					list.append(key)
		"forager_hut":
			for key in t.ripe_bushes():
				if in_range(b, TerritoryLogic.cell_of(key)):
					list.append(key)
			for c in _cells_in_range(b):
				var key: String = "%d,%d" % [c.x, c.y]
				if t.ground(c) in ["H", "M"] and int(t.foraged.get(key, -1)) != t.day:  # 칸마다 하루 한 번
					list.append(key)
		"forester":
			for c in _cells_in_range(b):
				if t.can_plant(c):
					list.append("%d,%d" % [c.x, c.y])
		"farm":  # 익은 밭 · 빈 밭 (젖은 땅만, 자라는 중은 할 일 없음)
			for key: String in t.fields:
				var stage: String = String(t.fields[key].stage)
				if (stage == "ripe" or (stage == "empty" and t.is_wet(TerritoryLogic.cell_of(key)))) and in_range(b, TerritoryLogic.cell_of(key)):
					list.append(key)
	var center: Vector2 = t.center_of(b)
	list.sort_custom(func(p: String, q: String) -> bool: return Vector2(TerritoryLogic.cell_of(p)).distance_to(center) < Vector2(TerritoryLogic.cell_of(q)).distance_to(center))
	return list


func _cells_in_range(b: Dictionary) -> Array[Vector2i]:
	var r: int = TerritoryLogic.building_data(b.id).work_radius
	var center: Vector2i = Vector2i(_terr().center_of(b))
	var cells: Array[Vector2i] = []
	for y in range(center.y - r - 1, center.y + r + 2):
		for x in range(center.x - r - 1, center.x + r + 2):
			if in_range(b, Vector2i(x, y)):
				cells.append(Vector2i(x, y))
	return cells


## 반경 안 숲 · 바위 (표시한 것만) / 약초 · 버섯 한 칸 캐기
func _pick_mine_in(a: Dictionary, b: Dictionary, grounds: Array, ordered: bool) -> bool:
	var t: TerritoryLogic = _terr()
	for key in range_targets(b):
		var cell: Vector2i = TerritoryLogic.cell_of(key)
		var g: String = t.ground(cell)
		if not g in grounds or _claimed("mine", "cell", key):
			continue
		if _go(a, mine_spot(cell)):
			a.task = {"type": "mine", "cell": key, "stage": "go", "free": not ordered}
			a.work = float(_rules().mine_minutes.get(g, 60))
			return true
	return false


## 농가: 반경 안 밭 한 칸 — 익었으면 거두고, 비었으면 씨 뿌림 (익은 것 먼저, C-052)
func _pick_field(a: Dictionary, b: Dictionary) -> bool:
	var t: TerritoryLogic = _terr()
	var targets: Array[String] = range_targets(b)
	targets.sort_custom(func(p: String, q: String) -> bool: return String(t.fields[p].stage) == "ripe" and String(t.fields[q].stage) != "ripe")
	for key in targets:
		if _claimed("field", "cell", key):
			continue
		var ripe: bool = String(t.fields[key].stage) == "ripe"
		if _go(a, mine_spot(TerritoryLogic.cell_of(key))):
			a.task = {"type": "field", "cell": key, "harvest": ripe}
			a.work = float(_rules().field_harvest_minutes if ripe else _rules().field_sow_minutes)
			return true
	return false


func _do_field(a: Dictionary) -> void:
	var t: TerritoryLogic = _terr()
	var key: String = a.task.cell
	var f: Dictionary = t.fields.get(key, {})
	var harvest: bool = bool(a.task.harvest)
	if f.is_empty() or String(f.stage) != ("ripe" if harvest else "empty"):
		_clear_task(a)
		return
	a.work -= a.eff * _star(a, "farm")
	if a.work > 0.0:
		return
	if harvest:
		add_pile(TerritoryLogic.cell_of(key), "grain", _rules().field_yield)
		var got_key: String = "b:%d:day:grain" % int(a.home)
		t._got[got_key] = int(t._got.get(got_key, 0)) + _rules().field_yield
		f.stage = "empty"
	else:
		f.stage = "growing"
		f.sown_day = t.day
	_clear_task(a)


## 숲지기: 반경 안 베어 낸 숲 자리 하나에 묘목 (C-052)
func _pick_plant(a: Dictionary, b: Dictionary) -> bool:
	for key in range_targets(b):
		if _claimed("plant", "cell", key):
			continue
		if _go(a, mine_spot(TerritoryLogic.cell_of(key))):
			a.task = {"type": "plant", "cell": key}
			a.work = float(_rules().plant_minutes)
			return true
	return false


func _do_plant(a: Dictionary) -> void:
	var t: TerritoryLogic = _terr()
	var cell: Vector2i = TerritoryLogic.cell_of(a.task.cell)
	if not t.can_plant(cell):
		_clear_task(a)
		return
	a.work -= a.eff * _star(a, "wood") * _tool(a)
	if a.work > 0.0:
		return
	t.plant_sapling(cell)
	_clear_task(a)


## 반경 건물 칸 영지민이 지금 일거리가 없나 (C-052: 다 떨어지면 그 일꾼은 노는 영지민). 못 나르는 더미(보관 칸 꽉 참)는 일거리가 아님
func range_idle(uid: int) -> bool:
	var b: Dictionary = _terr().by_uid(uid)
	if b.is_empty() or TerritoryLogic.building_data(b.id).work_radius <= 0:
		return false
	return range_targets(b).is_empty() and not piles.any(func(p: Dictionary) -> bool: return in_range(b, p.pos) and _dest_for(p.res, p.pos) >= 0)


## 잔해 뒤지기 · 재료가 다 모인 현장 공사 · 현장 재료 배달
func _pick_build(a: Dictionary) -> bool:
	var t: TerritoryLogic = _terr()
	for ruin_id in t.search_orders:
		if not _claimed("search", "ruin", ruin_id) and _go(a, ruin_door(ruin_id)):
			a.task = {"type": "search", "ruin": ruin_id}
			a.work = float(_rules().ruin_search_minutes)
			return true
	for b in t.buildings:
		if t.is_build_site(b) and not _claimed("build", "uid", b.uid) and _go(a, door(b.uid)):
			a.task = {"type": "build", "uid": b.uid, "stage": "go"}
			return true
	for site in sites():
		for res: String in site.need:
			var left: int = int(site.need[res]) - _assigned(site, res)
			if left <= 0:
				continue
			var src: int = _source_for(res, a.cell)
			if src < 0:
				continue
			var avail: int = (store_amount(src, res) if STORED.has(res) else int(t.items.get(res, 0))) - _pickups(src, res)
			var n: int = mini(mini(carry_size(res), left), avail)
			if n > 0 and _go(a, door(src)):
				a.task = {"type": "deliver", "site": site, "res": res, "n": n, "src": src, "stage": "pickup"}
				return true
	return false


## 땅의 더미 나르기 (식량 재료 먼저, 그다음 가까운 것). food = 식량 재료 더미도 나르나 (벌목 · 채석은 재료만), only_food = 식량 재료만 (채집꾼),
## near = 이 건물 반경 안 더미만 (반경 건물 칸, C-052)
func _pick_haul(a: Dictionary, food: bool, only_food: bool = false, near: Dictionary = {}) -> bool:
	var order: Array[Dictionary] = piles.filter(func(p: Dictionary) -> bool:
		var edible: bool = Kitchen.is_ingredient(p.res)
		return (food or not edible) and (not only_food or edible) and (near.is_empty() or in_range(near, p.pos)))
	order.sort_custom(func(p: Dictionary, q: Dictionary) -> bool:
		var fp: int = 0 if Kitchen.is_ingredient(p.res) else 1
		var fq: int = 0 if Kitchen.is_ingredient(q.res) else 1
		return fp < fq if fp != fq else Vector2(p.pos).distance_to(a.cell) < Vector2(q.pos).distance_to(a.cell))
	for pile in order:
		var avail: int = int(pile.n) - _pile_reserved(pile)
		if avail <= 0:
			continue
		var dest: int = _dest_for(pile.res, pile.pos)
		if dest < 0:
			continue
		var n: int = mini(carry_size(pile.res), avail)
		if STORED.has(pile.res):
			n = mini(n, room(dest, pile.res) - _incoming(dest, pile.res))
		if n > 0 and _go(a, pile.pos if walkable(pile.pos) else nearest_walkable(pile.pos)):
			a.task = {"type": "haul", "pile": pile.id, "res": pile.res, "n": n, "dest": dest, "stage": "pickup"}
			return true
	return false


## 개간 주문 · 채집 구역 한 칸 캐기
func _pick_mine(a: Dictionary) -> bool:
	var t: TerritoryLogic = _terr()
	for key in mine_targets():
		if _claimed("mine", "cell", key):
			continue
		var cell: Vector2i = TerritoryLogic.cell_of(key)
		if _go(a, mine_spot(cell)):
			var g: String = t.ground(cell)
			a.task = {"type": "mine", "cell": key, "stage": "go"}
			a.work = float(_rules().mine_minutes.get(g, 60))
			return true
	return false


## 반경 안 다 익은 과일 덤불 하나 따러 감 (C-020 · C-052 채집꾼 오두막)
func _pick_bush(a: Dictionary, b: Dictionary) -> bool:
	var t: TerritoryLogic = _terr()
	var best: String = ""
	var best_d: float = INF
	for key: String in t.ripe_bushes():
		if _claimed("pick", "cell", key) or not in_range(b, TerritoryLogic.cell_of(key)):
			continue
		var d: float = Vector2(TerritoryLogic.cell_of(key)).distance_to(a.cell)
		if d < best_d:
			best_d = d
			best = key
	if best != "" and _go(a, mine_spot(TerritoryLogic.cell_of(best))):
		a.task = {"type": "pick", "cell": best}
		a.work = float(_rules().bush_pick_minutes)
		return true
	return false


func _do_pick(a: Dictionary) -> void:
	var t: TerritoryLogic = _terr()
	var key: String = a.task.cell
	if not t.ripe_bushes().has(key):
		_clear_task(a)
		return
	a.work -= a.eff * _tool(a)
	if a.work > 0.0:
		return
	t.bush_ripe_day[key] = t.day + _rules().bush_regrow_days
	add_pile(a.cell, "fruit", _rules().bush_fruit)
	_clear_task(a)


## 잔해 뒤지기 (day-play.md 9-1): 도착해서 ruin_search_minutes 뒤지면 보상은 바로, 폐허는 치워짐
func _do_search(a: Dictionary) -> void:
	var t: TerritoryLogic = _terr()
	var ruin_id: String = String(a.task.ruin)
	if not t.search_orders.has(ruin_id):
		_clear_task(a)
		return
	a.work -= a.eff
	if a.work > 0.0:
		return
	_clear_task(a)
	t.finish_search(ruin_id)


## 할 일이 없으면 공사 중인 현장을 도움 (현장마다 최대 3명: 2명 ×0.7 · 3명 ×0.5, buildings.md 2-0)
func _pick_help(a: Dictionary) -> bool:
	var t: TerritoryLogic = _terr()
	for b in t.buildings:
		if t.is_build_site(b) and crew_on(b.uid) < _rules().crew_time.size() and _go(a, door(b.uid)):
			a.task = {"type": "build", "uid": b.uid, "stage": "go"}
			return true
	return false


## 이 현장에 붙은 사람 수 (가는 중 포함 · going = false면 도착해서 짓는 사람만)
func crew_on(uid: int, going: bool = true) -> int:
	var n: int = 0
	for a: Dictionary in agents.values():
		if a.task.get("type", "") == "build" and a.task.get("uid") == uid and (going or a.path.is_empty()):
			n += 1
	return n


## 현장 재료를 가져올 곳 (가장 가까운, 아직 가져갈 게 남은 보관 건물). 재료 아이템은 성. 없으면 -1
func _source_for(res: String, from: Vector2i) -> int:
	if not STORED.has(res):
		return CASTLE if int(_terr().items.get(res, 0)) - _pickups(CASTLE, res) > 0 else -1
	var best: int = -1
	var best_d: float = INF
	for uid: int in stores:
		if store_amount(uid, res) - _pickups(uid, res) <= 0:
			continue
		var d: float = Vector2(door(uid)).distance_to(from)
		if d < best_d:
			best_d = d
			best = uid
	return best


## 벌목 · 채석 표시한 칸 (지금 캘 게 있는 칸만). 벌목장 · 채석장 반경 밖이면 아무도 안 캠 (C-052)
func mine_targets() -> Array[String]:
	var t: TerritoryLogic = _terr()
	var list: Array[String] = []
	for key in t.clear_orders:
		if t.ground(TerritoryLogic.cell_of(key)) in ["F", "R"]:
			list.append(key)
	return list


func _do_deliver(a: Dictionary) -> void:
	var task: Dictionary = a.task
	var site: Dictionary = task.site
	var alive: bool = sites().any(func(s: Dictionary) -> bool: return is_same(s, site))
	if task.stage == "pickup":
		if not alive:
			_clear_task(a)
			return
		var res: String = task.res
		var have: int = store_amount(task.src, res) if STORED.has(res) else int(_terr().items.get(res, 0))
		var n: int = mini(int(task.n), have)
		if n <= 0:
			_clear_task(a)
			return
		_put(task.src, res, -n)
		a.carry_res = res
		a.carry_n = n
		task.n = n
		task.stage = "drop"
		if not _go(a, door(site_uid(site))):
			_drop_carry(a)
			_clear_task(a)
		return
	# drop: 현장에 도착
	if alive:
		_drop_at_site(site, a.carry_res, a.carry_n, a.cell)
		a.carry_res = ""
		a.carry_n = 0
		_clear_task(a)
	else:
		_store_carry(a)


## 현장이 없어졌을 때 등: 들고 있는 짐을 가장 가까운 보관 건물로
func _store_carry(a: Dictionary) -> void:
	var dest: int = _dest_for(a.carry_res, a.cell, false)
	if dest < 0 or not _go(a, door(dest)):
		_drop_carry(a)
		_clear_task(a)
		return
	a.task = {"type": "haul", "pile": -1, "res": a.carry_res, "n": a.carry_n, "dest": dest, "stage": "drop"}


func _do_haul(a: Dictionary) -> void:
	var task: Dictionary = a.task
	if task.stage == "pickup":
		var pile: Dictionary = _pile_by_id(task.pile)
		var n: int = mini(int(task.n), int(pile.get("n", 0)))
		if n <= 0:
			_clear_task(a)
			return
		pile.n -= n
		if pile.n <= 0:
			piles.erase(pile)
		a.carry_res = task.res
		a.carry_n = n
		task.n = n
		task.stage = "drop"
		if not _go(a, door(task.dest)):
			_drop_carry(a)
			_clear_task(a)
		return
	_deposit(a, task.dest)
	_clear_task(a)


## 1분 공사: 붙은 사람이 n명이면 현장이 1 ÷ (n × 시간 배율)씩 → n명이 같이 하면 1명 시간 × 배율 (1명 1 · 2명 0.7 · 3명 0.5)
func _do_build(a: Dictionary) -> void:
	var t: TerritoryLogic = _terr()
	var b: Dictionary = t.by_uid(a.task.uid)
	if b.is_empty() or not t.is_build_site(b):
		_clear_task(a)
		return
	var mult: PackedFloat32Array = _rules().crew_time
	var n: int = clampi(crew_on(b.uid, false), 1, mult.size())
	var home: Dictionary = t.by_uid(int(a.get("home", 0)))
	var fast: float = 1.0 + (t.masterwork(home) if not home.is_empty() and home.id == "carpenter" else 0.0)  # 떠돌이 건축가 (C-054): 건설 ×2
	if t.add_build_work(b, fast / (n * mult[n - 1])):
		dirty = true
		_clear_task(a)


func _do_mine(a: Dictionary) -> void:
	var t: TerritoryLogic = _terr()
	var key: String = a.task.cell
	var cell: Vector2i = TerritoryLogic.cell_of(key)
	var g: String = t.ground(cell)
	if not g in ["F", "R", "H", "M"] or (not a.task.get("free", false) and not mine_targets().has(key)):
		_clear_task(a)
		return
	a.work -= a.eff * _star(a, "wood" if g == "F" else "stone") * _tool(a)
	if a.work > 0.0:
		return
	mine_cell(key, a.cell)
	_clear_task(a)


## 한 번 캐기를 끝냄: 그 칸에 더미 (숲 나무 3 · 바위 돌 3 + 철 20% · 약초밭 약초 1 · 버섯 동굴 버섯 1).
## 숲·바위는 남은 양이 줄고, 0이 되면 영원히 빈 땅 (C-025: 다시 안 자람, 그 자리에 지을 수 있음). 돌려줌: 나온 것
func mine_cell(key: String, pile_at: Vector2i) -> Dictionary:
	var t: TerritoryLogic = _terr()
	var r: TerritoryRules = _rules()
	var cell: Vector2i = TerritoryLogic.cell_of(key)
	var g: String = t.ground(cell)
	var got: Dictionary = (r.mine_yield.get(g, {}) as Dictionary).duplicate()
	if g == "F" or g == "R":  # 남은 양보다 많이는 안 나옴 (C-025)
		var res: String = "wood" if g == "F" else "stone"
		got[res] = mini(int(got.get(res, 0)), t.node_amount(cell))
	if g == "R" and t.rng.randf() < r.mine_rock_iron_chance:
		got["iron"] = 1
	var spot: Vector2i = cell if g in ["F", "R", "H"] else pile_at
	for res: String in got:
		add_pile(spot, res, int(got[res]))
	if g == "H" or g == "M":
		t.foraged[key] = t.day
	if g == "M" and not mushroom_today and t.fear >= r.blood_mushroom_fear:
		mushroom_today = true
		t.blood = mini(t.blood + 2, t.blood_cap())
		got["blood"] = 2
	if g == "F" or g == "R":
		var left: int = t.node_amount(cell) - int(got.get("wood" if g == "F" else "stone", 0))
		if left > 0:
			t.node_left[key] = left
		else:
			t.node_left.erase(key)
			t.clear_orders.erase(key)
			t.cleared[key] = true
			if t.first_days and t.day == 1 and not t.first_clear_done:  # C-027: 처음 빈 땅이 된 칸 — 반짝임 + 세바스 한 줄
				t.first_clear_done = true
				t.first_clear_cell = cell
				t.first_clear_minute = t.minute
				lines.append("세바스: 땅이 생겼습니다. 이 자리에도 지을 수 있습니다.")
			refresh_cell(cell)
			t.mark_ground(cell)
	for res: String in got:
		t._got["mine:" + res] = int(t._got.get("mine:" + res, 0)) + int(got[res])
	return got


# ── 칸에 앉은 영지민 (채집 · 식량 · 주인) ──────────────────────────────────────────────

## 칸 영지민이 만드는 것 (없으면 ""): 벌목장 나무 · 채석장 돌 · 사냥막·농장 식량
func produce_res(b: Dictionary) -> String:
	return String(_rules().produce_res.get(b.id, ""))


## 작업 1번 (분, 건물 효율·레벨 반영, 개인 효율 전)
func produce_minutes(b: Dictionary) -> float:
	var t: TerritoryLogic = _terr()
	var base: float = float(_rules().produce_minutes.get(b.id, 0))
	var eff: float = t.efficiency(b) * (1.0 + _rules().production_per_level * (int(b.get("level", 1)) - 1))
	return base / maxf(eff, 0.01)


func output_total(b: Dictionary) -> int:
	var total: int = 0
	for res: String in b.get("output", {}):
		total += int(b.output[res])
	return total


## 출고 칸에 넣음. 칸(10)이 넘치면 건물 앞에 더미
func put_output(b: Dictionary, res: String, n: int) -> void:
	if not b.has("output"):
		b.output = {}
	var fit: int = clampi(_rules().output_slots - output_total(b), 0, n)
	if fit > 0:
		b.output[res] = int(b.output.get(res, 0)) + fit
	if n > fit:
		add_pile(door(b.uid), res, n - fit)


## 작업 1번이 끝남: 1개 + 덤 (사냥막 가죽 10%) → 출고 칸
func _produce_one(b: Dictionary, phase: String) -> void:
	var t: TerritoryLogic = _terr()
	var res: String = produce_res(b)
	put_output(b, res, 1)
	if b.has("vein_left"):
		b.vein_left = maxi(int(b.vein_left) - 1, 0)  # 광산: 철광맥이 줄어듦 (C-043)
	var key: String = "b:%d:%s:" % [b.uid, phase]
	t._got[key + res] = int(t._got.get(key + res, 0)) + 1
	var master: float = t.masterwork(b)  # 명품 (C-054): 화덕장이 철 · 제분 장인 밀가루 · 늑대인간 사냥꾼 고기 ×2 (후계자 50%)
	var bonus: float = master if b.id in ["smelter", "mill", "hunting_lodge"] else 0.0
	if b.id == "smelter" and t.count_built("blast_furnace") > 0:
		bonus += _rules().furnace_iron  # 드워프식 용광로 (설계도): 철 ×1.5
	while bonus > 0.0:
		if bonus >= 1.0 or t.rng.randf() < bonus:
			put_output(b, res, 1)
			t._got[key + res] = int(t._got.get(key + res, 0)) + 1
		bonus -= 1.0
	var extra: Array = _rules().produce_extra.get(b.id, [])
	if not extra.is_empty() and t.rng.randf() < float(extra[1]):
		put_output(b, String(extra[0]), 1)
		t._got[key + String(extra[0])] = int(t._got.get(key + String(extra[0]), 0)) + 1


## 광산의 철광맥을 다 캤나 (C-043). 광산이 아니면 false
func vein_empty(b: Dictionary) -> bool:
	return b.has("vein_left") and int(b.vein_left) <= 0


## 출고 칸에서 한 번에 나를 것 (짐 한 번이 찬 것, full이면 아무거나). 없으면 ""
func _ready_load(b: Dictionary, full: bool) -> String:
	var best: String = ""
	for res: String in b.get("output", {}):
		var n: int = int(b.output[res])
		if n <= 0:
			continue
		if (n >= carry_size(res) or full) and (best == "" or n > int(b.output[best])):
			best = res
	return best


func _seat(a: Dictionary) -> void:
	var t: TerritoryLogic = _terr()
	var b: Dictionary = t.by_uid(a.home)
	if b.is_empty() or b.days_left > 0:
		return
	var task: Dictionary = a.task
	match String(task.get("stage", "")):
		"":
			a.task = {"type": "produce", "stage": "go"}
			_go(a, door(b.uid))
		"go":
			task.stage = "work"
			a.work = produce_minutes(b)
		"drop":
			_deposit(a, task.dest)
			a.task = {"type": "produce", "stage": "go"}
			_go(a, door(b.uid))
		"fetch":  # 가공 원료 (C-021): 창고에 닿음 → 가져갈 만큼 꺼내 들고 건물로
			var want: int = mini(int(task.n), mini(store_amount(int(task.src), task.res), t.available(task.res)))
			if want > 0:
				_put(int(task.src), task.res, -want)
				a.carry_res = task.res
				a.carry_n = want
			a.task = {"type": "produce", "stage": "fetched"}
			_go(a, door(b.uid))
		"fetched":  # 원료를 건물 원료 칸에
			if a.carry_n > 0:
				if not b.has("input"):
					b.input = {}
				b.input[a.carry_res] = int(b.input.get(a.carry_res, 0)) + int(a.carry_n)
				a.carry_res = ""
				a.carry_n = 0
			a.task = {"type": "produce", "stage": "work"}
			a.work = produce_minutes(b)
		"work":
			if b.id == "canteen" or b.id == "bakery":  # 빵집 = 빵만 굽는 부엌 (C-052)
				_cook(a, b)
				return
			if produce_res(b) == "":
				return  # 징세소·병원·대장간: 그 자리에서 일함 (산출은 TerritoryLogic이)
			var full: bool = output_total(b) >= _rules().output_slots
			var res: String = _ready_load(b, full)
			if res != "":
				var dest: int = _dest_for(res, a.cell)
				if dest >= 0:
					var n: int = mini(int(b.output[res]), carry_size(res))
					if STORED.has(res):
						n = mini(n, room(dest, res) - _incoming(dest, res))
					if n > 0 and _go(a, door(dest)):
						b.output[res] = int(b.output[res]) - n
						if int(b.output[res]) <= 0:
							b.output.erase(res)
						a.carry_res = res
						a.carry_n = n
						a.task = {"type": "produce", "stage": "drop", "dest": dest, "res": res, "n": n}
						return
				elif full:
					_warn_full(res, _nearest_store_any(res, a.cell))
			if full:
				return  # 출고 칸이 꽉 참: 나를 데가 생길 때까지 기다림
			if a.carry_n == 0 and _hungry(a) and _start_eat(a):
				return
			if b.id == "garden":
				_garden_work(a, b)
				return
			if vein_empty(b):
				return  # 광산 고갈: 철거해서 다른 철광맥으로
			if not has_input(b):
				_fetch_input(a, b)  # 원료가 모자람: 창고로 가지러 (없으면 쉼)
				return
			a.work -= a.eff * _star(a, ResidentBook.SKILL_FOR.get(b.id, "")) * _tool(a)
			if a.work <= 0.0:
				use_input(b)
				_produce_one(b, "day")
				if b.id == "hunting_lodge" and t.special(b, "hunter"):  # 리라 감독: 고기 ×2 (C-052)
					for i in _rules().supervise_meat - 1:
						put_output(b, "meat", 1)
				a.work = produce_minutes(b)


# ── 밥 먹기 · 조리 (C-024) ─────────────────────────────

## 배고픈가 (포만감 eat_below 아래 · 짐이 없음 · 먹을 데가 없어 잠깐 기다리는 중이 아님)
func _hungry(a: Dictionary) -> bool:
	return a.key.begins_with("p:") and int(a.who.satiety) < _rules().eat_below and int(a.carry_n) == 0 and int(a.get("eat_wait", 0)) <= 0


## 먹으러 감 (음식 → 과일 → 날것, 가까운 곳). 먹을 게 없으면 끼니를 거름 (한 시간 뒤 다시)
func _start_eat(a: Dictionary) -> bool:
	var k: Kitchen = _terr().kitchen
	var src: Dictionary = k.best_source(a.cell)
	if src.is_empty():
		k.missed_meal(a.who)
		a.eat_wait = 60
		return false
	if not _go(a, src.pos):
		a.eat_wait = 30
		return false
	a.task = {"type": "eat", "stage": "go", "src": src}
	return true


## 먹는 자리에 닿음 → eat_minutes분 → 먹고 하던 일로 (칸 영지민은 건물로 돌아감)
func _do_eat(a: Dictionary) -> void:
	var task: Dictionary = a.task
	if task.stage == "go":
		task.stage = "eat"
		a.work = float(_rules().eat_minutes)
		return
	a.work -= 1.0
	if a.work > 0.0:
		return
	_terr().kitchen.eat(a.who, task.src)  # 그 사이 없어졌으면 못 먹음 → 다음 분에 다시 찾음
	_clear_task(a)


## 지금 먹으러 간 사람인가 (지도 숟가락 · 일 현황에서 뺌)
func eating(person_id: int) -> bool:
	var a: Dictionary = agents.get("p:%d" % person_id, {})
	return not a.is_empty() and a.task.get("type", "") == "eat"


## 식당 주인 1분: 조리 중이면 계속 → 끝나면 음식. 아니면 (배고프면 먹고) 만들 것을 고르고, 재료가 없으면 창고에서 가져옴
func _cook(a: Dictionary, b: Dictionary) -> void:
	var t: TerritoryLogic = _terr()
	var k: Kitchen = t.kitchen
	var cooking: Dictionary = b.get("cooking", {})
	if not cooking.is_empty():
		cooking.left = float(cooking.left) - a.eff * _star(a, "cook")  # 요리사가 여럿이면 같이 줄임 (칸 3)
		if float(cooking.left) <= 0.0:
			k.finish_cooking(b, a.who)
			b.erase("cooking")
		return
	if _hungry(a) and _start_eat(a):
		return
	var rec: Dictionary = k.choose_recipe(b)
	if rec.is_empty():
		return
	if k.has_inputs(b, rec):
		k.use_inputs(b, rec)
		var marta: float = _rules().supervise_cook if t.special(b, "cook") else 1.0  # 마르타 감독: 조리 ×2 (C-052)
		b.cooking = {"dish": rec.id, "left": float(rec.minutes) / maxf(t.efficiency(b) * marta, 0.01)}
		return
	for res: String in rec.input:
		var lack: int = int(rec.input[res]) - int(b.get("input", {}).get(res, 0))
		if lack <= 0:
			continue
		var src: int = _source_for(res, a.cell)
		if src < 0 or not _go(a, door(src)):
			return
		a.task = {"type": "produce", "stage": "fetch", "src": src, "res": res, "n": maxi(lack, mini(_rules().cook_fetch, t.available(res)))}
		return


## 가공 원료 (C-021): 작업 1번 치가 원료 칸에 있나 (원료가 없는 건물은 늘 true)
func has_input(b: Dictionary) -> bool:
	var need: Dictionary = _rules().produce_input.get(b.id, {})
	for res: String in need:
		if int(b.get("input", {}).get(res, 0)) < int(need[res]):
			return false
	return true


## 작업 1번 치 원료를 씀
func use_input(b: Dictionary) -> void:
	var need: Dictionary = _rules().produce_input.get(b.id, {})
	for res: String in need:
		b.input[res] = int(b.input.get(res, 0)) - int(need[res])
		if int(b.input[res]) <= 0:
			b.input.erase(res)


## 모자란 원료를 가장 가까운 창고로 가지러 감 (fetch_batches번 치). 쓸 수 있는 원료가 없으면 (현장에 갈 것 빼고) 그 자리에서 쉼
func _fetch_input(a: Dictionary, b: Dictionary) -> void:
	var t: TerritoryLogic = _terr()
	var need: Dictionary = _rules().produce_input.get(b.id, {})
	for res: String in need:
		var lack: int = int(need[res]) * _rules().fetch_batches - int(b.get("input", {}).get(res, 0))
		if lack <= 0:
			continue
		if t.available(res) < int(need[res]) - int(b.get("input", {}).get(res, 0)):
			return  # 창고에 원료가 없음: 쉼 (산출 0, 보고에 「원료가 없어 쉼」)
		var src: int = _source_for(res, a.cell)
		if src < 0 or not _go(a, door(src)):
			return
		a.task = {"type": "produce", "stage": "fetch", "src": src, "res": res, "n": lack}
		return


## 텃밭 1분 (buildings.md 2장, C-020): 씨 뿌리기 → 자람 (앉은 사람이 있으면 분마다 한 번, 우물 반경 +20%) → 수확 → 곡식 4를 출고 칸에
func _garden_work(a: Dictionary, b: Dictionary) -> void:
	var t: TerritoryLogic = _terr()
	var r: TerritoryRules = _rules()
	if not b.has("crop"):
		b.crop = {"stage": "sow", "left": float(r.garden_sow), "tick": -1}
	var crop: Dictionary = b.crop
	match String(crop.stage):
		"sow", "harvest":
			crop.left = float(crop.left) - a.eff * _star(a, "farm")
		"grow":
			var now: int = t.day * 10000 + t.minute
			if int(crop.get("tick", -1)) == now:
				return  # 자라는 건 텃밭마다 분에 한 번 (사람 수와 상관없음)
			crop.tick = now
			var well: bool = not t.nearest_built("well", t.center_of(b), r.well_radius).is_empty()
			crop.left = float(crop.left) - (1.0 + (r.garden_well_bonus if well else 0.0))
	if float(crop.left) > 0.0:
		return
	match String(crop.stage):
		"sow":
			var sowers: int = maxi(t.book.seated(b.uid, "day").size(), 1)
			var grow: int = r.garden_grow
			if t.first_days and t.day == 1 and not t.first_garden_done:  # C-027: 1일 첫 텃밭은 싹 튼 씨앗 (4시간)
				t.first_garden_done = true
				grow = r.garden_first_grow
				lines.append("세바스: 마차에 싹 튼 씨앗을 조금 실어 왔습니다. 오늘 안에 이삭을 보실 겁니다.")
			b.crop = {"stage": "grow", "left": float(grow), "tick": -1, "sowers": sowers}
		"grow":
			b.crop = {"stage": "harvest", "left": float(r.garden_harvest), "tick": -1, "sowers": int(crop.get("sowers", 1))}
		"harvest":
			var got: int = int(crop.get("sowers", 1)) * r.garden_yield_per_worker
			put_output(b, "grain", got)
			var key: String = "b:%d:day:grain" % b.uid
			t._got[key] = int(t._got.get(key, 0)) + got
			b.crop = {"stage": "sow", "left": float(r.garden_sow), "tick": -1}


## 텃밭 자람 0~1 (지도: 싹 → 이삭). 씨 뿌리는 중 0
func crop_growth(b: Dictionary) -> float:
	var crop: Dictionary = b.get("crop", {})
	match String(crop.get("stage", "sow")):
		"grow":
			return 1.0 - float(crop.left) / float(_rules().garden_grow)
		"harvest":
			return 1.0
	return 0.0


func _nearest_store_any(res: String, from: Vector2i) -> int:
	var best: int = CASTLE
	var best_d: float = INF
	for uid in store_ids():
		if store_cap(uid, res) > 0 and Vector2(door(uid)).distance_to(from) < best_d:
			best_d = Vector2(door(uid)).distance_to(from)
			best = uid
	return best


# ── 하루 끝 · 저장 ────────────────────────────────────

## 18:00: 들고 있던 짐을 마저 내려놓고 (현장 → 현장, 아니면 가까운 보관 건물, 칸이 없으면 그 자리 더미) 영지민은 집으로
func end_day() -> void:
	for a: Dictionary in agents.values():
		if a.carry_n <= 0:
			continue
		var task: Dictionary = a.task
		if task.get("type", "") == "deliver" and sites().any(func(s: Dictionary) -> bool: return is_same(s, task.site)):
			_drop_at_site(task.site, a.carry_res, a.carry_n, a.cell)
			a.carry_n = 0
			continue
		var dest: int = _dest_for(a.carry_res, a.cell, false)
		if dest >= 0:
			_deposit(a, dest)
		else:
			_drop_carry(a)
	agents.clear()
	mushroom_today = false


func to_dict() -> Dictionary:
	var s: Dictionary = {}
	for uid: int in stores:
		s[str(uid)] = (stores[uid] as Dictionary).duplicate()
	var list: Array = []
	for p in piles:
		list.append({"id": p.id, "x": p.pos.x, "y": p.pos.y, "res": p.res, "n": p.n})
	# 들고 있던 짐은 그 자리 더미로 저장 (영지민 걸음은 저장하지 않음)
	for a: Dictionary in agents.values():
		if a.carry_n > 0:
			list.append({"id": 0, "x": a.cell.x, "y": a.cell.y, "res": a.carry_res, "n": a.carry_n})
	return {"stores": s, "piles": list, "next_pile": next_pile}


func load_dict(d: Dictionary) -> void:
	stores = {CASTLE: {}}
	for key: String in d.get("stores", {}):
		var inner: Dictionary = {}
		for res: String in d.stores[key]:
			var to: String = "grain" if res == "food" else res  # 예전 저장의 식량 → 곡식 (C-024)
			inner[to] = int(inner.get(to, 0)) + int(d.stores[key][res])
		stores[int(key)] = inner
	piles.clear()
	next_pile = int(d.get("next_pile", 1))
	for p: Dictionary in d.get("piles", []):
		add_pile(Vector2i(int(p.x), int(p.y)), String(p.res), int(p.n))
	dirty = true


## 영주 길 (C-018): 영지민 길 + 늪의 진흙 · 오솔길 · 독버섯 (늪이 열린 뒤, 진흙은 1.5배 느림). 늪이 안 열렸으면 영지민 길과 같음
var _lord_astar: AStarGrid2D = null
var _lord_dirty: bool = true
var _lord_swamp: bool = false


func _lord_grid() -> AStarGrid2D:
	if dirty:
		_rebuild()
	var t: TerritoryLogic = _terr()
	var open: bool = t.swamp_open()
	if _lord_astar != null and not _lord_dirty and open == _lord_swamp:
		return _lord_astar
	var size: Vector2i = t.map.size()
	_lord_astar = AStarGrid2D.new()
	_lord_astar.region = Rect2i(Vector2i.ZERO, size)
	_lord_astar.cell_size = Vector2.ONE
	_lord_astar.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	_lord_astar.default_compute_heuristic = AStarGrid2D.HEURISTIC_EUCLIDEAN
	_lord_astar.default_estimate_heuristic = AStarGrid2D.HEURISTIC_EUCLIDEAN
	_lord_astar.update()
	for y in size.y:
		var row: String = t.map.rows[y]
		for x in size.x:
			var c := Vector2i(x, y)
			var ch: String = row[x]
			if open and TerritoryMapData.SWAMP_WALK.contains(ch):
				_lord_astar.set_point_weight_scale(c, MUD_SLOW if ch == "U" else 1.0)
				continue
			if _astar.is_point_solid(c):
				_lord_astar.set_point_solid(c, true)
			else:
				_lord_astar.set_point_weight_scale(c, _astar.get_point_weight_scale(c))
	_lord_dirty = false
	_lord_swamp = open
	return _lord_astar


## 영주가 설 수 있는 칸
func lord_walkable(pos: Vector2i) -> bool:
	var grid: AStarGrid2D = _lord_grid()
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
	var grid: AStarGrid2D = _lord_grid()
	var goal: Vector2i = _lord_nearest(to)
	if not lord_walkable(from) or not lord_walkable(goal) or from == goal:
		return []
	var path: Array[Vector2i] = grid.get_id_path(from, goal)
	if not path.is_empty():
		path.remove_at(0)
	return path
