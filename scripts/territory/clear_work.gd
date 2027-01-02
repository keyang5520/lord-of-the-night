class_name ClearWork
extends RefCounted
## 땅: 나무 · 돌 · 폐허 치우기와 길


## 이 칸의 아직 안 치운 폐허 (없으면 {}). 지도를 그릴 때 칸마다 불리므로 칸 → 폐허를 한 번만 계산해 둔다
static func ruin_at(t: TerritoryLogic, pos: Vector2i) -> Dictionary:
	if t.ruin_cells.is_empty() and not t.map.ruins.is_empty():
		for r: Dictionary in t.map.ruins:
			if r.building == "":
				continue
			var size: Vector2i = ruin_size(r)
			for y in size.y:
				for x in size.x:
					t.ruin_cells[Vector2i(r.x + x, r.y + y)] = r
	var r: Dictionary = t.ruin_cells.get(pos, {})
	return {} if r.is_empty() or t.cleared_ruins.has(r.id) else r


## 남은 보상 묶음 수 (옛 저장에서 뒤진 만큼 뺌)
static func searches_left(t: TerritoryLogic, ruin_id: String) -> int:
	var r: Dictionary = t.map.ruin(ruin_id)
	if r.is_empty() or t.cleared_ruins.has(ruin_id):
		return 0
	return (r.loot as Array).size() - t.ruin_searches.get(ruin_id, 0)


## 폐허의 크기: w · h가 있으면 그 값 (헐린 집터 5×4, C-343), 없으면 building의 크기 (C-038)
static func ruin_size(r: Dictionary) -> Vector2i:
	if r.has("w") and r.has("h"):
		return Vector2i(int(r.w), int(r.h))
	return TerritoryLogic.building_data(r.building).size


## 폐허 칸
static func ruin_rect(t: TerritoryLogic, r: Dictionary) -> Rect2i:
	return Rect2i(Vector2i(int(r.x), int(r.y)), ruin_size(r))


## 치우면 나오는 재료, 나무부터 (지도 파일은 이름순이라 돌이 앞에 옴)
static func debris_of(r: Dictionary) -> Dictionary:
	var debris: Dictionary = r.get("debris", {})
	var out: Dictionary = {}
	if debris.has("wood"):
		out["wood"] = debris.wood
	out.merge(debris)
	return out


## 잔해 철거 (C-059 3장): 남은 잔해 뒤지기 보상(loot) + 재료(debris)가 바로 자원에, 폐허는 치워져 빈 땅. 보고 문장
static func _clear_ruin(t: TerritoryLogic, r: Dictionary) -> String:
	var got: Dictionary = {}
	for i in range(int(t.ruin_searches.get(r.id, 0)), (r.loot as Array).size()):
		for key: String in r.loot[i]:
			got[key] = int(got.get(key, 0)) + int(r.loot[i][key])
	var debris: Dictionary = debris_of(r)
	for key: String in debris:
		got[key] = int(got.get(key, 0)) + int(debris[key])
	for key: String in got:
		t.gain(key, int(got[key]))
	t.cleared_ruins[r.id] = true
	t.ruin_searches[r.id] = (r.loot as Array).size()
	t.logistics.dirty = true
	return "%s 치웠습니다: %s" % ["헐린 집터를" if r.get("plot", false) else "잔해를", t.loot_text(got) if not got.is_empty() else "나온 것 없음"]


## 이 폐허를 다 치우면 나오는 것 (쓸 만한 것 + 재료)
static func ruin_loot(r: Dictionary) -> Dictionary:
	var got: Dictionary = {}
	for part: Dictionary in (r.get("loot", []) as Array) + [r.get("debris", {})]:
		for key: String in part:
			got[key] = int(got.get(key, 0)) + int(part[key])
	return got


## 치울 곳 열쇠: 잔해는 "ruin:id", 나무 · 돌은 그 하나 (2×2칸)의 첫 칸 "x,y" (C-234), 그 밖의 칸은 "x,y"
static func clear_key(t: TerritoryLogic, pos: Vector2i) -> String:
	var r: Dictionary = ruin_at(t, pos)
	if not r.is_empty():
		return "ruin:" + String(r.id)
	var cells: Array[Vector2i] = thing_cells(t, pos)
	return TerritoryLogic.do_key(cells[0] if not cells.is_empty() else pos)


## 나무 · 돌 하나가 차지하는 칸 (C-234): 같은 짝수 2×2칸 안에서 같은 글자 (F · R)인 칸, 왼쪽 위부터. 나무 · 돌이 아니면 []
static func thing_cells(t: TerritoryLogic, pos: Vector2i) -> Array[Vector2i]:
	return _block_cells(t, pos, t.ground(pos), func(c: Vector2i) -> String: return t.ground(c))


## 짝수 2×2칸 안에서 look(c)가 ch인 칸들 (ch가 F · R이 아니면 [])
static func _block_cells(t: TerritoryLogic, pos: Vector2i, ch: String, look: Callable) -> Array[Vector2i]:
	var list: Array[Vector2i] = []
	if ch != "F" and ch != "R":
		return list
	var base := Vector2i(pos.x - posmod(pos.x, 2), pos.y - posmod(pos.y, 2))
	for dy in 2:
		for dx in 2:
			var c := base + Vector2i(dx, dy)
			if String(look.call(c)) == ch:
				list.append(c)
	return list


## 이 칸의 치울 곳 (없으면 {})
static func clear_job_at(t: TerritoryLogic, pos: Vector2i) -> Dictionary:
	return clear_job(t, clear_key(t, pos))


static func clear_job(t: TerritoryLogic, key: String) -> Dictionary:
	for job in t.clear_jobs:
		if String(job.key) == key:
			return job
	return {}


## 치울 곳으로 표시 (C-153): 공사 줄 맨 뒤. "" 대신 보고 문장 (못 하면 "못 함: 이유")
static func mark_clear(t: TerritoryLogic, pos: Vector2i) -> String:
	var r: Dictionary = ruin_at(t, pos)
	var kind: String = "ruin" if not r.is_empty() else t.ground(pos)
	if kind == "N":
		return "못 함: " + t.forest_line(pos)
	if kind != "ruin" and kind != "F" and kind != "R":
		return "못 함: 나무 · 돌 · 잔해가 아님"
	var key: String = clear_key(t, pos)
	if not clear_job(t, key).is_empty():
		return "못 함: 이미 치울 곳"
	var cell: Vector2i = Vector2i(int(r.x), int(r.y)) if kind == "ruin" else thing_cells(t, pos)[0]
	t.clear_jobs.append({"key": key, "cell": cell, "ruin": String(r.get("id", "")), "kind": kind, "order": t.site_seq,
		"min": float(t.rules.clear_minutes.get(kind, 30)) * t.edict_build_mult(), "work_min": 0.0, "blocked": false})
	t.site_seq += 1
	t.logistics.wake_builders()
	return "치울 곳으로 표시"


## 끌어서 표시 (C-153): 사각형에 한 칸이라도 걸친 나무 · 돌 (하나 = 2×2칸, C-234) · 잔해를 왼쪽 위부터 차례로 표시 (건물 · 빈 땅 · 도로는 건너뜀).
## cancel이면 사각형 안 표시를 모두 취소. 바뀐 곳 수 (칸 수가 아니라 개수)
static func mark_clear_box(t: TerritoryLogic, a: Vector2i, c: Vector2i, cancel: bool = false) -> int:
	var lo := Vector2i(mini(a.x, c.x), mini(a.y, c.y))
	var hi := Vector2i(maxi(a.x, c.x), maxi(a.y, c.y))
	var n: int = 0
	for y in range(lo.y, hi.y + 1):
		for x in range(lo.x, hi.x + 1):
			var pos := Vector2i(x, y)
			if cancel:
				if unmark_clear(t, pos):
					n += 1
			elif t.building_at(pos).is_empty() and clear_job_at(t, pos).is_empty() and mark_clear(t, pos) == "치울 곳으로 표시":
				n += 1
	return n


## 끌고 있는 네모 안의 개수 {F, R, ruin} (C-308, 표시는 안 바꿈). cancel이면 이미 표시한 것
static func count_clear_box(t: TerritoryLogic, a: Vector2i, c: Vector2i, cancel: bool = false) -> Dictionary:
	var out: Dictionary = {}
	var seen: Dictionary = {}
	for y in range(mini(a.y, c.y), maxi(a.y, c.y) + 1):
		for x in range(mini(a.x, c.x), maxi(a.x, c.x) + 1):
			var pos := Vector2i(x, y)
			var kind: String = "ruin" if not ruin_at(t, pos).is_empty() else t.ground(pos)
			if not kind in ["F", "R", "ruin"] or not t.building_at(pos).is_empty() or seen.has(clear_key(t, pos)) or clear_job_at(t, pos).is_empty() == cancel:
				continue
			seen[clear_key(t, pos)] = true
			out[kind] = int(out.get(kind, 0)) + 1
	return out


## 치울 곳 표시 취소 (무료, 치우던 진행은 사라짐 · 건축공은 다음 일로)
static func unmark_clear(t: TerritoryLogic, pos: Vector2i) -> bool:
	var job: Dictionary = clear_job_at(t, pos)
	if job.is_empty():
		return false
	t.clear_jobs.erase(job)
	return true


## 치울 곳이 차지하는 칸들 (잔해는 그 크기 전부, 나무 · 돌은 그 하나의 남은 칸, C-234)
static func clear_cells(t: TerritoryLogic, job: Dictionary) -> Array[Vector2i]:
	if String(job.kind) != "ruin":
		var cells: Array[Vector2i] = thing_cells(t, job.cell)
		if cells.is_empty():  # 한 줄 if-else로 쓰면 형이 풀려 (Array) 그릴 때 에러가 남
			cells.append(job.cell)
		return cells
	var list: Array[Vector2i] = []
	var r: Dictionary = t.map.ruin(String(job.ruin))
	if r.is_empty():
		return list
	var rect: Rect2i = ruin_rect(t, r)
	for y in rect.size.y:
		for x in rect.size.x:
			list.append(rect.position + Vector2i(x, y))
	return list


## 남은 치우기 시간 (★1 기준 분, 올림) · 진행 0~1
static func clear_minutes_left(t: TerritoryLogic, job: Dictionary) -> int:
	return maxi(ceili(float(job.min) - float(job.work_min) - 0.0001), 0)


static func clear_progress(t: TerritoryLogic, job: Dictionary) -> float:
	return 1.0 if float(job.min) <= 0.0 else clampf(float(job.work_min) / float(job.min), 0.0, 1.0)


## 치우기를 amount분 (★1 기준) 진행. 다 치우면 보상 · 빈 땅 → true
static func add_clear_work(t: TerritoryLogic, job: Dictionary, amount: float) -> bool:
	if not t.clear_jobs.has(job):
		return false
	job.work_min = float(job.work_min) + amount
	if float(job.work_min) + 0.0001 < float(job.min):
		return false
	t.clear_jobs.erase(job)
	if String(job.kind) == "ruin":
		var r: Dictionary = t.map.ruin(String(job.ruin))
		if not r.is_empty() and not t.cleared_ruins.has(r.id):
			var line: String = _clear_ruin(t, r)
			t.events.append(line)
			t.day_report.append(line)
	else:
		var got: Dictionary = t.rules.clear_yield.get(String(job.kind), {})
		if t.ground(job.cell) == String(job.kind):
			clear_cell_now(t, job.cell)
			for res: String in got:
				t.clear_tally[res] = int(t.clear_tally.get(res, 0)) + int(got[res])
			var c: Vector2i = job.cell
			t.clear_pops.append({"cell": Vector2i(c.x - posmod(c.x, 2), c.y - posmod(c.y, 2)), "text": t.loot_text(got)})  # 화면은 2×2칸 가운데 위에 띄움 (C-234)
	if not t.clear_jobs.any(func(j: Dictionary) -> bool: return String(j.kind) != "ruin") and not t.clear_tally.is_empty():
		t.events.append("치울 곳을 다 치웠습니다 (%s)" % t.loot_text(t.clear_tally))
		t.clear_tally.clear()
	t.logistics.dirty = true
	return true


## 화면이 머리 위에 띄울 「+나무 2」를 가져감
static func take_clear_pops(t: TerritoryLogic) -> Array[Dictionary]:
	var out: Array[Dictionary] = t.clear_pops.duplicate()
	t.clear_pops.clear()
	return out


## 공사 줄 한 칸의 이름표: 현장 "site:uid" · 치울 곳은 그 key
static func work_key(item: Dictionary) -> String:
	return "site:%d" % int(item.b.uid) if item.kind == "site" else String(item.job.key)


## 공사 줄을 이 순서로 다시 세움 (공사 줄 「맨 위로」). keys에 없는 일은 순서대로 맨 뒤.
## 예비 현장끼리 앞뒤가 바뀌면 재료를 먼저 쓰는 차례도 바뀌므로 바로 다시 정산
static func set_work_order(t: TerritoryLogic, keys: Array[String]) -> void:
	var by_key: Dictionary = {}
	for item in t.work_queue():
		by_key[work_key(item)] = item
	var order: int = lowest_order(t)
	var names: Array = keys.filter(func(k: String) -> bool: return by_key.has(k))
	names.append_array(by_key.keys().filter(func(k: String) -> bool: return not keys.has(k)))
	for k: String in names:
		var item: Dictionary = by_key[k]
		var work: Dictionary = item.b if item.kind == "site" else item.job
		work.order = order
		order += 1
	t.site_seq = maxi(t.site_seq, order)  # 새로 놓는 것은 늘 맨 뒤
	t.settle_pending_sites()


static func lowest_order(t: TerritoryLogic) -> int:
	var lowest: int = t.site_seq
	for other in t.buildings:
		if t.is_build_site(other):
			lowest = mini(lowest, int(other.get("order", 0)))
	for job in t.clear_jobs:
		lowest = mini(lowest, int(job.order))
	return lowest


## 바로 치움 (C-059 3장 규칙, C-153부터는 건축공이 다 치운 순간에 씀): 나무 하나 · 돌 하나 (2×2칸, C-234) · 잔해 → 빈 땅 + 보상이 바로 자원에.
## 보고 문장 (못 하면 "못 함: 이유")
static func clear_cell_now(t: TerritoryLogic, pos: Vector2i) -> String:
	var r: Dictionary = ruin_at(t, pos)
	if not r.is_empty():
		var line: String = _clear_ruin(t, r)
		t.events.append(line)
		t.day_report.append(line)
		return line
	var ch: String = t.ground(pos)
	if ch != "F" and ch != "R":
		return "못 함: 나무 · 돌 · 잔해가 아님"
	var cells: Array[Vector2i] = thing_cells(t, pos)  # 나무 · 돌 하나 = 2×2칸을 한꺼번에 (C-234). 치우기 전에 받아 둠
	for c in cells:
		t.cleared[TerritoryLogic.do_key(c)] = true
		t.logistics.refresh_cell(c)
		t.mark_ground(c)
	t.clears_today += 1
	var got: Dictionary = t.rules.clear_yield.get(ch, {})
	for res: String in got:
		t.gain(res, int(got[res]))
	if t.first_days and t.day == 1 and not t.first_clear_done:  # C-027: 처음 빈 땅이 된 칸 — 세바스 한 줄
		t.first_clear_done = true
		t.events.append("세바스: 땅이 생겼습니다. 이 자리에도 지을 수 있습니다.")
	return "%s 치웠습니다: %s" % ["나무를" if ch == "F" else "돌을", t.loot_text(got)]


## 영지 단계만큼 땅을 엶 (C-210): 길찾기 · 폐허 칸 · 지도 그림을 다시 만들게
static func open_land(t: TerritoryLogic) -> void:
	if t.map == null or not t.map.open_land(t.stage):
		return
	t.ruin_cells.clear()
	t.ground_rebuild = true
	if t.logistics != null:
		t.logistics.dirty = true


## 2막에 얻은 땅 쪽 숲을 엶 (한 번 열린 쪽은 안 닫힘). 새로 열린 쪽들
static func open_sides(t: TerritoryLogic, sides: Array) -> Array[String]:
	var fresh: Array[String] = []
	for side: String in TerritoryMapData.SIDES:
		if sides.has(side) and not t.map.open_sides.has(side):
			t.map.open_sides.append(side)
			fresh.append(side)
	open_land(t)
	return fresh


## 두 칸 사이 직선 (가로 · 세로 중 긴 쪽, 누른 칸에서 시작)
static func road_line(a: Vector2i, b: Vector2i) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	var d: Vector2i = b - a
	var step: Vector2i = Vector2i(signi(d.x), 0) if absi(d.x) >= absi(d.y) else Vector2i(0, signi(d.y))
	var n: int = maxi(absi(d.x), absi(d.y))
	for i in n + 1:
		cells.append(a + step * i)
	return cells


static func is_road(t: TerritoryLogic, cell: Vector2i) -> bool:
	return t.roads.has("%d,%d" % [cell.x, cell.y])


## 도로 위 걷기 배율 (C-052): ×1.5
static func road_speed(t: TerritoryLogic) -> float:
	return t.rules.road_speed


## 도로를 깔 수 있는 칸: 빈 땅만 (숲 · 바위 · 물 · 건물 · 폐허 · 영주 집 · 포탈 · 늪 X)
static func can_road(t: TerritoryLogic, cell: Vector2i) -> bool:
	return t.ground(cell) == "." and not t.map.portal_rect().has_point(cell) and not t.map.keeps_for_bell(cell)


## 이 칸의 도로 종류 ("dirt" · "wood" · "stone", 도로가 아니면 ""). 옛 값 true = 흙길
static func road_kind(t: TerritoryLogic, cell: Vector2i) -> String:
	var v: Variant = t.roads.get("%d,%d" % [cell.x, cell.y], null)
	if v == null:
		return ""
	return String(v) if v is String else "dirt"


## 도로 한 칸 비용 (C-083): 흙길 무료 · 나무길 나무 1 · 돌길 돌 1
static func road_cost(t: TerritoryLogic, kind: String) -> Dictionary:
	return (t.rules.road_cost.get(kind, {}) as Dictionary).duplicate()


## 줄 하나 깔기 (C-040 · C-083): 깔 수 있는 칸이 다 이 종류 도로면 지움 (비용 돌려받음).
## 아니면 앞에서부터 — 빈 칸은 깔고, 다른 종류는 바꿔 깔고 (전 종류 비용 돌려받음), 비용이 모자라면 거기서 멈춤.
## 돌려줌 {added, changed, removed, short: 모자란 자원 id 또는 ""}
static func lay_roads(t: TerritoryLogic, cells: Array[Vector2i], kind: String = "dirt") -> Dictionary:
	var ok: Array[Vector2i] = cells.filter(func(c: Vector2i) -> bool: return can_road(t, c))
	var out: Dictionary = {"added": 0, "changed": 0, "removed": 0, "short": ""}
	if not ok.is_empty() and ok.all(func(c: Vector2i) -> bool: return road_kind(t, c) == kind):
		for c in ok:
			remove_road(t, c)
			out.removed += 1
		return out
	var cost: Dictionary = road_cost(t, kind)
	for c in ok:
		var old: String = road_kind(t, c)
		if old == kind:
			continue
		if not t.can_pay(cost):
			for key: String in cost:
				if t.available(key) < int(cost[key]):
					out.short = key
			break
		if old != "":
			t.refund(road_cost(t, old), 1.0)
			out.changed += 1
		else:
			out.added += 1
		t.pay(cost)
		t.roads["%d,%d" % [c.x, c.y]] = kind
		t.logistics.refresh_cell(c)
	return out


## 끄는 동안 그림자 (C-089): lay_roads와 같은 셈을 하되 바꾸지 않음. {칸: "lay" · "remove" · "blocked" · "short"}
static func road_preview(t: TerritoryLogic, cells: Array[Vector2i], kind: String) -> Dictionary:
	var out: Dictionary = {}
	var ok: Array[Vector2i] = cells.filter(func(c: Vector2i) -> bool: return can_road(t, c))
	for c in cells:
		out[c] = "blocked"
	if ok.is_empty():
		return out
	if ok.all(func(c: Vector2i) -> bool: return road_kind(t, c) == kind):
		for c in ok:
			out[c] = "remove"
		return out
	var cost: Dictionary = road_cost(t, kind)
	var left: Dictionary = {}
	for key: String in cost:
		left[key] = t.available(key)
	var stop: bool = false
	for c in ok:
		var old: String = road_kind(t, c)
		if old == kind:
			out[c] = "lay"
			continue
		if not stop:
			for key: String in cost:
				if int(left[key]) < int(cost[key]):
					stop = true
		if stop:
			out[c] = "short"
			continue
		var back: Dictionary = road_cost(t, old) if old != "" else {}
		for key: String in cost:
			left[key] = int(left[key]) - int(cost[key]) + int(back.get(key, 0))
		out[c] = "lay"
	return out


## 한 칸 지우기 (비용 전부 돌려받음). 지웠으면 true
static func remove_road(t: TerritoryLogic, cell: Vector2i) -> bool:
	var kind: String = road_kind(t, cell)
	if kind == "":
		return false
	t.roads.erase("%d,%d" % [cell.x, cell.y])
	t.refund(road_cost(t, kind), 1.0)
	t.logistics.refresh_cell(cell)
	return true


## 저장할 도로 종류: 흙길이 아닌 칸만 {"x,y": kind}
static func road_kinds_saved(t: TerritoryLogic) -> Dictionary:
	var out: Dictionary = {}
	for key: String in t.roads:
		var kind: String = road_kind(t, TerritoryLogic.cell_of(key))
		if kind != "dirt":
			out[key] = kind
	return out
