extends "res://tests/support/town_test.gd"
## 치우기 · 짓기 · 공사 줄 · 설계도


func _tests() -> void:
	_run("C-307: 설계도 목록 · 받은 알림 · 피의 분수 · 승급 피", _test_c307_blueprint)
	_run("개간", _test_clear)
	_run("C-153: 치우기는 건축공이 시간을 들여 · 공사 줄 하나 · 미리 앉히기 · 밤 근무", _test_clear_jobs)
	_run("C-234: 나무 · 돌은 하나씩 치우기", _test_clear_one_thing)
	_run("C-302: 낮 건축공은 새벽 02:00까지 이어서 지음", _test_late_build)
	_run("건설·일꾼·완공", _test_build)
	_run("건설 시간: 10초 · 붙는 사람 수 (C-020 ③-2)", _test_build_time)
	_run("C-100: 건축공이 현장으로 바로 출발 (쉬다가 · 돌아가던 길 · 예비 현장)", _test_builder_react)
	_run("업그레이드만 취소: 건물은 남고 낸 것은 돌아옴", _test_cancel_upgrade)
	_run("C-081: 예비 현장 (모자라도 놓고 들어오는 대로 묶임)", _test_blueprint)
	_run("공사 줄: 맨 위 재료가 모자라면 건너뛰고 다음 현장", _test_queue_skip)


func _test_c307_blueprint() -> void:
	var t := _flat()
	t.stage = 1
	var all: Array[String] = BuildingLevels.blueprint_options(t)
	_check(all.size() > 0 and not all.has("portal") and not all.has("lord_hall") and not all.has("blast_furnace") and not all.any(func(id: String) -> bool: return TerritoryLogic.build_hidden(id)), "1단계 설계도: 지금 지을 수 있는 것만 (%s)" % [all])
	_put_building(t, "smelter", Vector2i(28, 4))
	_check(not BuildingLevels.blueprint_options(t).has("blast_furnace"), "용광로는 2막: 제련소가 있어도 설계도가 안 나옴")
	var got: String = all[0]
	_check(BuildingLevels.grant_blueprint(t, t.rng, got) != "" and t.blueprints.has(got) and not BuildingLevels.blueprint_options(t).has(got), "받은 설계도는 다시 안 나옴 (%s)" % got)
	_check(t.unlocks.announce.any(func(a: Dictionary) -> bool: return String(a.key) == BuildUnlocks.BLUEPRINT_KEY + got), "받으면 영지에서 알림 카드가 뜸")
	# 피의 분수
	var kept: Dictionary = t.to_dict()
	var after: Array[int] = []
	for fountain: bool in [false, true]:
		var d := TerritoryLogic.from_dict(t.map, t.rules, JSON.parse_string(JSON.stringify(kept)))
		d.blood = 20
		if fountain:
			_put_building(d, "donor_fountain", Vector2i(4, 4))
		d.advance_day()
		after.append(d.blood)
	_check(after[1] - after[0] == t.rules.fountain_blood, "피의 분수: 새벽마다 피 +%d (없으면 %d · 있으면 %d)" % [t.rules.fountain_blood, after[0], after[1]])
	# 승급 피는 그 단계의 피 상한보다 적게
	var u := _flat()
	_real_cellar(u)
	_check(int(u.rules.stage_up[0].blood) < u.blood_cap(), "2단계 승급 피 (%d)가 피 상한 (%d)보다 적음" % [int(u.rules.stage_up[0].blood), u.blood_cap()])


## 철거 클릭 (C-059 3장): 나무 칸 → 나무 2 · 돌 칸 → 돌 2 · 잔해 → 보상, 바로 빈 땅
func _test_clear() -> void:
	var t := _flat()
	t.map.rows[0] = "FFRR" + t.map.rows[0].substr(4)  # C-234: 나무 하나 · 돌 하나 (짝수 2×2칸)
	t.map.rows[1] = "FFRR" + t.map.rows[1].substr(4)
	var wood: int = t.wood
	var stone: int = t.stone
	_check(not t.logistics.walkable(Vector2i(0, 0)) and t.place_block_reason("hovel", Vector2i(0, 0)).begins_with("빈 땅이 아님"), "나무 칸은 못 지나가고 못 지음")
	_check(ClearWork.clear_cell_now(t, Vector2i(1, 1)).contains("나무 +4") and t.wood == wood + 4 and t.cleared.has("0,0") and t.cleared.has("1,1")
		and [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1)].all(func(c: Vector2i) -> bool: return t.ground(c) == "."), "나무 하나 철거 → 네 칸 모두 빈 땅 · 나무 4 한 번")
	_check(ClearWork.clear_cell_now(t, Vector2i(2, 0)) != "" and t.stone == stone + 4 and t.ground(Vector2i(3, 1)) == ".", "돌 하나 철거 → 돌 4")
	_check(ClearWork.clear_cell_now(t, Vector2i(4, 0)).begins_with("못 함") and t.wood == wood + 4, "빈 땅은 철거할 것이 없음")
	_check(t.logistics.walkable(Vector2i(0, 0)) and t.place_block_reason("hovel", Vector2i(0, 0)) == "" and t.clears_today == 2, "치운 자리는 걷고 지을 수 있음 (오늘 2개)")
	var copy := TerritoryLogic.from_dict(t.map, t.rules, JSON.parse_string(JSON.stringify(t.to_dict())))
	_check(copy.ground(Vector2i(0, 0)) == "." and copy.ground(Vector2i(3, 1)) == ".", "저장: 치운 칸")
	# 상한을 넘어도 철거한 몫은 다 들어오고 넘침 (C-059 1장)
	var o := _flat()
	_real_cellar(o)
	o.map.rows[0] = "F" + o.map.rows[0].substr(1)
	o.wood = o.logistics.capacity("wood")
	ClearWork.clear_cell_now(o, Vector2i(0, 0))
	_check(o.wood == o.logistics.capacity("wood") + 4 and o.logistics.overflowing(), "상한이면 넘침 (창에서 버릴 것을 고름)")


## C-153 · C-234: 철거 도구 = 치울 곳 표시 → 건축공이 옆 칸까지 걸어가 나무 60 · 돌 90 · 잔해 90분 → 보상. 공사 줄 하나 (site_seq) · 길 막힘 · 저장 · 미리 앉히기 · 밤 근무
func _test_clear_jobs() -> void:
	var t := _flat()
	t.book.set_job(t.book.people[0], "build")
	var row0: String = t.map.rows[0]
	t.map.rows[0] = "FFR" + row0.substr(3)  # 나무 하나 (0,0 · 1,0) + 돌 하나 (2,0)
	for y in range(4, 10):  # (6,6) 나무 하나를 나무가 둘러쌈 (옆 칸이 막힘)
		var r: String = t.map.rows[y]
		t.map.rows[y] = r.substr(0, 4) + "FFFFFF" + r.substr(10)
	t.logistics.dirty = true
	_check(t.demolish_cell(Vector2i(1, 0)) == "치울 곳으로 표시" and t.ground(Vector2i(0, 0)) == "F" and t.clear_jobs.size() == 1 and String(t.clear_jobs[0].key) == "0,0", "철거 클릭 = 치울 곳 표시 (나무 하나, 아직 나무)")
	_check(t.place_block_reason("hovel", Vector2i(0, 0)) == "빈 땅이 아님 (치우는 중)", "치울 곳 위엔 못 지음 (%s)" % t.place_block_reason("hovel", Vector2i(0, 0)))
	_check(t.demolish_cell(Vector2i(0, 0)) == "치우기 취소" and t.clear_jobs.is_empty(), "다른 칸을 눌러도 같은 나무 → 취소 (무료)")
	_check(t.demolish_cell(Vector2i(3, 0)).begins_with("못 함"), "빈 땅은 표시 안 됨")
	_check(ClearWork.mark_clear_box(t, Vector2i(2, 0), Vector2i(0, 0)) == 2 and t.clear_jobs.map(func(j: Dictionary) -> String: return String(j.key)) == ["0,0", "2,0"], "끌기 = 나무 하나 · 돌 하나를 왼쪽 위부터 (%s)" % [t.clear_jobs.map(func(j: Dictionary) -> String: return String(j.key))])
	_check(t.clear_jobs[0].min == 60.0 and t.clear_jobs[1].min == 90.0, "나무 60분 · 돌 90분 (★1 기준)")
	t.place("hovel", Vector2i(14, 2))
	var q: Array[Dictionary] = t.work_queue()
	_check(q.size() == 3 and q[2].kind == "site", "공사 줄 하나: 치울 곳 2 → 움막 현장 (주문 순서)")
	var wood: int = t.wood
	var stone: int = t.stone
	var started: int = -1
	for i in 300:
		if t.clears_today >= 1:
			break
		t.work_until(t.minute + 1)
		if started < 0 and t.logistics.crew_on_clear("0,0", false) > 0:
			started = t.minute
	_check(t.clear_jobs.size() == 1 and t.ground(Vector2i(0, 0)) == "." and t.ground(Vector2i(1, 0)) == "." and t.wood == wood + 4 and t.clears_today == 1 and t.minute - started >= 59 and t.minute - started <= 61,
		"건축공이 옆 칸까지 걸어가 60분 → 나무 하나가 통째로 빈 땅 · 나무 +4 (치운 시간 %d분)" % (t.minute - started))
	_check(ClearWork.take_clear_pops(t).size() == 1, "다 치운 나무 머리 위 「+나무 4」 한 번")
	var mid: Dictionary = t.to_dict()
	var copy := TerritoryLogic.from_dict(t.map, t.rules, JSON.parse_string(JSON.stringify(mid)))
	_check(copy.clear_jobs.size() == 1 and copy.clear_jobs[0].cell == Vector2i(2, 0) and float(copy.clear_jobs[0].work_min) == float(t.clear_jobs[0].work_min), "저장: 치울 곳 · 진행")
	t.take_events()
	t.work_until(t.minute + 200)
	_check(t.clear_jobs.is_empty() and t.wood == wood + 4 and t.stone == stone + 4, "줄 순서대로 다 치움 (나무 +4 · 돌 +4)")
	var ev: Array[String] = t.take_events()
	_check(ev.filter(func(l: String) -> bool: return l.begins_with("치울 곳을 다 치웠습니다")).size() == 1, "줄이 비면 사건 기록 한 줄 (%s)" % [ev])
	# 길 막힘: 나무에 둘러싸인 나무는 건너뜀 → 옆 나무를 치우면 다시 차례
	_deliver(t)  # 움막 현장은 끝냄
	ClearWork.mark_clear(t, Vector2i(6, 6))
	t.work_until(t.minute + 5)
	_check(t.clear_jobs.size() == 1 and bool(t.clear_jobs[0].blocked), "닿을 옆 칸이 없으면 「길이 막힘」으로 건너뜀")
	ClearWork.mark_clear(t, Vector2i(6, 4))
	t.work_until(t.minute + 240)
	_check(t.clear_jobs.is_empty() and t.ground(Vector2i(6, 6)) == "." and t.ground(Vector2i(7, 7)) == ".", "옆 나무를 치우면 막힌 나무도 치움")
	# 공사 중 칸 미리 앉히기 (C-153 2장)
	t.place("lumber_yard", Vector2i(14, 6))
	var yard: Dictionary = t.buildings[-1]
	var p: Dictionary = t.book.people[1]
	_check(yard.days_left > 0 and t.book.seat(p, int(yard.uid)) and p.job == "idle" and t.book.idle_reason(p) == "site" and not t.idle_people().has(p),
		"공사 중 벌목장 칸에 미리 앉힘 → 「공사 중」 (노는 사람으로 안 셈)")
	_deliver(t)
	_check(int(p.work) == int(yard.uid) and p.job == "gather", "완공되면 바로 그 칸에서 일함")
	# 밤 근무 건축공: 밤새 480분 × ★ 어치를 줄 순서대로
	_check(t.rules.night_build_minutes == 480 and t.night_build_budget() == 0.0, "밤 근무 건축공이 없으면 밤 공사 0")


## C-234: 나무 · 돌 하나 (짝수 2×2칸) 단위 — 어느 칸이든 일 1개 · 사각형이 한 칸만 걸쳐도 · 옛 저장의 일 4개 → 1개 · 반만 남은 나무
func _test_clear_one_thing() -> void:
	var t := _flat()
	for y in [2, 3]:
		t.map.rows[y] = "..FF" + t.map.rows[y].substr(4)
	var cells: Array[Vector2i] = [Vector2i(2, 2), Vector2i(3, 2), Vector2i(2, 3), Vector2i(3, 3)]
	_check(ClearWork.thing_cells(t, Vector2i(3, 3)) == cells and ClearWork.thing_cells(t, Vector2i(1, 1)).is_empty(), "thing_cells = 같은 짝수 2×2칸의 나무 칸 (왼쪽 위부터)")
	var one: bool = true
	for c in cells:
		one = one and ClearWork.clear_key(t, c) == "2,2"
		t.demolish_cell(c)
		one = one and t.clear_jobs.size() == (1 if cells.find(c) % 2 == 0 else 0)
	_check(one, "네 칸 중 어느 칸을 눌러도 일 1개 · 다른 칸을 다시 누르면 취소")
	_check(ClearWork.mark_clear_box(t, Vector2i(0, 0), Vector2i(2, 2)) == 1 and t.clear_jobs.size() == 1 and t.clear_jobs[0].cell == Vector2i(2, 2), "사각형이 한 칸만 걸쳐도 나무 하나 (1개)")
	_check(ClearWork.clear_cells(t, t.clear_jobs[0]) == cells, "건축공이 볼 칸 = 나무 하나의 네 칸")
	_check(ClearWork.mark_clear_box(t, Vector2i(3, 3), Vector2i(5, 5), true) == 1 and t.clear_jobs.is_empty(), "끌어서 취소도 개수로")
	# 반만 남은 나무 (옛 저장에서 두 칸만 치운 것): 한 번에 남은 칸을 다 치우고 보상은 하나치
	t.cleared["2,2"] = true
	t.cleared["3,2"] = true
	var wood: int = t.wood
	_check(ClearWork.thing_cells(t, Vector2i(3, 3)) == [Vector2i(2, 3), Vector2i(3, 3)] and ClearWork.clear_key(t, Vector2i(3, 3)) == "2,3", "반만 남은 나무 = 남은 두 칸이 하나")
	ClearWork.clear_cell_now(t, Vector2i(3, 3))
	_check(t.ground(Vector2i(2, 3)) == "." and t.ground(Vector2i(3, 3)) == "." and t.wood == wood + 4, "반만 남은 나무도 한 번에 · 나무 4")


func _test_late_build() -> void:
	var base := func(t: TerritoryLogic) -> void:
		t.minute = t.sleep_minute()  # 낮 공사는 없이 밤 몫만 봄
		t.day_started = true
	var t := _late_site(base, [10000.0, 10000.0, 10000.0])
	var crew: Array[Dictionary] = t.book.builders("day")
	var want: float = 0.0
	for p in crew:
		want += 240.0 * t.book.star_speed(p, "build") * t.book.efficiency(p)
	_check(crew.size() > 0 and t.late_crew.size() == crew.size(), "22:00에 하루를 닫으면 낮 건축공 %d명이 밤 공사" % crew.size())
	var saved: TerritoryLogic = TerritoryLogic.from_dict(t.map, t.rules, JSON.parse_string(JSON.stringify(t.to_dict())))
	_check(saved.late_crew.size() == t.late_crew.size() and saved.night_sites == t.night_sites, "밤 중단 저장에도 남음")
	var tired: Array = t.book.people.map(func(p: Dictionary) -> int: return int(p.fatigue))
	var lines: Array[String] = t.night_work()
	var got: float = 0.0
	var worked: int = 0
	for b in t.buildings:
		if t.is_build_site(b):
			got += float(b.work_min)
			worked += 1 if float(b.work_min) > 0.0 else 0
	_check(got > 0.0 and worked == mini(crew.size(), 3) and absf(got - want) < want * 0.35, "02:00까지 240분 × ★ 어치 (%.0f분) · 현장 하나에 한 명 (%d곳)" % [got, worked])
	_check(t.book.people.all(func(p: Dictionary) -> bool: return int(p.fatigue) <= tired[t.book.people.find(p)]), "밤 공사로 피로가 늘지 않음")
	_check(lines.any(func(l: String) -> bool: return l.begins_with("아직 짓는 중: 움막")), "새벽 소식 「아직 짓는 중」")
	t = _late_site(base, [60.0])
	lines = t.night_work()
	_check(not t.is_build_site(t.buildings[-1]) and lines.has("밤사이 완공: 움막") and not t.events.has("완공: 움막"), "다 지으면 「밤사이 완공: 움막」 한 줄")
	_check(DawnAlerts.pick(lines).any(func(a: Dictionary) -> bool: return a.title == "움막 완공"), "결산 창 카드 「움막 완공」")
	t = _late_site(func(u: TerritoryLogic) -> void:
		u.work_hours = 20
		base.call(u), [10000.0])
	_check(t.late_crew.is_empty(), "근무 20시간 (02:00까지)이면 더 안 함")
	t = _late_site(func(u: TerritoryLogic) -> void:
		u.minute = 700
		u.day_started = true
		u.sleep_now(), [10000.0])
	_check(t.late_crew.is_empty(), "즉시 취침한 날은 건축공도 잠")


func _test_build() -> void:
	var t := _flat()
	t.book.set_job(t.book.people[1], "build")  # 그레타도 건축 → 건축공 2명
	_check(t.place_block_reason("house", Vector2i(18, 18)).begins_with("빈 땅이 아님"), "성 위에는 못 지음")
	_check(t.place("house", Vector2i(0, 0)) and t.wood == 34 and t.stone == 37 and t.plank == 200 and t.available("wood") == 34,
		"오두막 주문: 나무 6 · 돌 3을 바로 냄 (C-059)")
	var house: Dictionary = t.buildings[-1]
	_check(house.days_left == 1 and t.housing() == 0 and t.under_construction() == 1 and t.is_build_site(house) and t.build_queue() == [house],
		"현장 1곳: 건축공을 기다림")
	_hours(t, 4)
	_check(house.days_left == 0 and t.housing() == 2 and t.book.homeless().is_empty() and t.take_events().has("완공: 오두막"),
		"건축공이 걸어가 혼자 뚝딱 완공 (사건 기록에 완공)")
	_check(t.just_completed == house.uid, "방금 완공된 건물 (화면이 그 창을 엶)")
	_rich(t)
	_check(t.builders() == 2, "영지민 2명 모두 건축공 (건축소 1레벨 칸 2)")
	_check(t.place("tax_office", Vector2i(6, 0)) and t.buildings[-1].days_left == 1 and t.under_construction() == 1 and t.build_minutes(t.buildings[-1]) == 120.0, "징세소 현장: 2×2 120분 (C-153)")
	var vault_uid: int = t.buildings[-1].uid
	t.place("smithy", Vector2i(0, 8))
	var smithy_uid: int = t.buildings[-1].uid
	_check(t.place_block_reason("tax_office", Vector2i(12, 0)) == "", "주문 수 제한 없음 (동시에 짓는 수 = 건축공 수)")
	_check(t.place("hunting_lodge", Vector2i(12, 0)), "현장 셋째: 사냥막")
	_check(t.build_queue().map(func(b: Dictionary) -> int: return int(b.uid)) == [vault_uid, smithy_uid, t.buildings[-1].uid], "건축공은 주문 순서대로")
	_check(t.place_block_reason("house", Vector2i(1, 1)).begins_with("빈 땅이 아님"), "다른 건물과 겹치면 안 됨")
	var report: Array[String] = t.advance_day()
	_check(report.has("완공: 사냥막") and t.by_uid(vault_uid).days_left == 0 and t.by_uid(smithy_uid).days_left == 0,
		"건축공 2명이 하루 안에 현장 셋을 다 지음 (보고에 완공)")
	t.demolish(smithy_uid)
	_check(t.by_uid(smithy_uid).is_empty(), "철거")
	t.residents = 30
	_check(t.builders() == 2, "건축공은 건축소 칸만큼 (새 영지민은 칸 없음)")
	var hand: Dictionary = t.book.people[-1]
	var lodge: Dictionary = t.buildings.filter(func(b: Dictionary) -> bool: return b.id == "hunting_lodge")[0]
	_check(not t.book.set_job(hand, "food", lodge.uid) and t.book.free_seats(lodge) == 0, "사냥막엔 영지민 칸이 없음 (모험가만, C-195)")
	var night: Dictionary = t.book.people.filter(func(p: Dictionary) -> bool: return p.job == "build")[0]
	night.shift = "night"
	t.book.assign_jobs()
	var told: Dictionary = t.book.people[-3]
	t.book.set_job(told, "")
	_check(told.job == "idle" and t.book.idle_reason(told) == "none", "일 없음 → 쉬는 중 (일 없음)")
	_check(not t.book.set_job(told, "owner") and told.job == "idle" and t.book.job_text(told) == "노는 중", "칸 없는 일은 못 고름 → 노는 영지민 (C-052)")
	# 건축소 (C-059 4장): 없으면 못 지음 · 짓는 중이면 영주가 지음 · 철거 환불
	var n := _flat()
	n.buildings.clear()
	n.book.assign_jobs()
	_check(n.place_block_reason("house", Vector2i(0, 0)) == "건축소가 필요해요" and n.place_block_reason("carpenter", Vector2i(0, 0)) == "", "건축소가 없으면 그것만 지을 수 있음")
	n.place("carpenter", Vector2i(0, 0))
	var shop: Dictionary = n.buildings[-1]
	n.work_until(n.minute + int(n.build_minutes(shop)) + 2)
	_check(shop.days_left == 0, "다 지은 건축소가 없으면 건축소 현장은 영주가 지음 (잠김 방지)")
	_check(TerritoryLogic.building_data("carpenter").slots("build", 1) == 2 and TerritoryLogic.building_data("carpenter").slots("build", 3) == 4, "건축 칸: 1레벨 2 → 3레벨 4")
	var r := _flat()
	_rich(r)
	var wood: int = r.wood
	r.place("house", Vector2i(0, 0))
	r.demolish(r.buildings[-1].uid)
	_check(r.wood == wood, "덜 지은 현장 철거 = 낸 비용 전부")
	r.place("house", Vector2i(0, 0))
	_deliver(r)
	r.demolish(r.buildings[-1].uid)
	_check(r.wood == wood - 3, "다 지은 건물 철거 = 50%% 바로 (나무 6 → 3)")


## 건설 시간 (buildings.md 2-0, C-059 4장): 건축공 한 명, 건축 ★1 10분 · ★2 ×1.5 빠름, 업그레이드 ×1.5
func _test_build_time() -> void:
	var took: Array[int] = []
	for star in [1, 2]:
		var t := _flat()
		t.residents = 3
		for i in 3:
			t.book.set_job(t.book.people[i], "build" if i == 0 else "")
		t.book.people[0].skills = {"build": star}
		_rich(t)
		t.place("house", Vector2i(0, 0))
		var b: Dictionary = t.buildings[-1]
		var start: int = -1
		var guard: int = 0
		while b.days_left > 0 and guard < 600:
			t.work_until(t.minute + 1)
			guard += 1
			if start < 0 and t.logistics.crew_on(b.uid, false) > 0:
				start = t.minute - 1
		took.append(t.minute - start)
	_check(took[0] >= 90 and took[0] <= 92 and took[1] >= 60 and took[1] <= 62, "오두막 90분 (C-188): 건축 ★1 %d분 · ★2 %d분 (×1.5 빠름)" % took)
	var u := _flat()
	_rich(u)
	var lodge := _built(u, "hunting_lodge", Vector2i(0, 0))
	u.buildings.append({"uid": 9901, "id": "hunters_guild", "pos": Vector2i(-100, -100), "days_left": 0, "level": 3, "assigned": "", "ruin": ""})  # 사냥막 2 · 3레벨 조건 (C-184)
	u.items["hide"] = 3
	BuildingLevels.upgrade(u, lodge.uid)
	_check(u.build_minutes(lodge) == 180.0 and BuildingLevels.upgrade_block_reason(u, lodge.uid) == "올리는 중", "업그레이드 2레벨: 120분 × 1.5 = 180분")
	_deliver(u)
	_check(lodge.level == 2 and not lodge.get("upgrading", false), "공사가 끝나면 바로 레벨이 오름 (낮이 끝날 때까지 안 기다림)")


## 업그레이드만 취소: 건물은 원래 레벨로 남고 낸 것은 전부 돌아옴
func _test_cancel_upgrade() -> void:
	var t := _flat()
	_rich(t)
	t.book.set_job(t.book.people[0], "build")
	var yard := _built(t, "lumber_yard", Vector2i(0, 0))
	yard.level = 1
	_check(t.cancel_upgrade(yard.uid).is_empty() and t.by_uid(yard.uid) == yard, "올리는 중이 아니면 아무 일도 없음")
	var cost: Dictionary = BuildingLevels.upgrade_cost(t, yard)
	var had: Dictionary = {}
	for key: String in cost:
		had[key] = t.available(key)
	_check(BuildingLevels.upgrade(t, yard.uid) and yard.upgrading, "업그레이드 시작 (%s)" % [BuildingLevels.upgrade_block_reason(t, yard.uid)])
	t.work_until(t.minute + 20)
	var back: Dictionary = t.cancel_upgrade(yard.uid)
	_check(t.by_uid(yard.uid) == yard and int(yard.level) == 1 and not yard.upgrading and not t.is_build_site(yard), "취소 → 건물은 1레벨 그대로, 공사 줄에서 빠짐")
	_check(back == cost and cost.keys().all(func(key: String) -> bool: return t.available(key) >= int(had[key])), "낸 비용 전부 돌아옴 %s" % [back])
	t.work_until(t.minute + 240)
	_check(int(yard.level) == 1 and BuildingLevels.upgrade_block_reason(t, yard.uid) == "", "더 지나도 레벨은 그대로 · 다시 올릴 수 있음")
	yard.upgrading = true  # 재료를 기다리는 업그레이드: 낸 것이 없음
	yard.cost = {"wood": 99999}
	yard.need = {"wood": 99999}
	_check(not t.demolish_refund(yard).has("wood") or int(t.demolish_refund(yard).wood) < 99999, "안 낸 업그레이드 비용은 철거해도 안 돌려줌")
	_check(t.cancel_upgrade(yard.uid).is_empty() and not t.is_pending_site(yard), "안 낸 업그레이드 취소 = 돌려받는 것 없음")


## C-100: 건축공이 현장으로 바로 출발 — 쉬다가 · 돌아가던 길에서 · 예비 현장이 다 찬 순간
func _test_builder_react() -> void:
	var t := _flat()
	_rich(t)
	t.food = 999
	var p: Dictionary = t.book.people[0]
	t.book.set_job(p, "build")
	var lg: Logistics = t.logistics
	var shop_door: Vector2i = Vector2i.ZERO
	for b in t.buildings:
		if b.id == "carpenter":
			shop_door = lg.door(int(b.uid))
	var key: String = "p:%d" % p.id
	for i in 30:  # 건축소 앞에 와서 쉼
		p.satiety = 100
		t.work_until(t.minute + 1)
	var a: Dictionary = lg.agents.get(key, {})
	_check(not a.is_empty() and a.cell == shop_door and a.path.is_empty() and a.task.is_empty(), "건축공이 건축소 앞에서 쉼")
	# ① 쉬던 건축공: 놓는 순간 출발 (시계를 안 돌려도)
	t.place("house", Vector2i(0, 0))
	var first: Dictionary = t.buildings[-1]
	_check(a.task.get("type", "") == "build" and int(a.task.uid) == int(first.uid) and not a.path.is_empty(), "놓자마자 바로 현장으로 걸음 (5분 멍 없음)")
	for i in 200:  # 다 지음 → 건축소로 돌아가기 시작
		p.satiety = 100
		t.work_until(t.minute + 1)
		if t.under_construction() == 0 and not a.path.is_empty():
			break
	_check(t.under_construction() == 0 and a.task.is_empty() and not a.path.is_empty() and (a.path as Array)[-1] == shop_door, "다 지었고 다른 현장이 없으면 건축소로 돌아감")
	for i in 2:
		p.satiety = 100
		t.work_until(t.minute + 1)
	var mid: Vector2i = a.cell
	_check(mid != shop_door and not a.path.is_empty(), "돌아가는 중 (%s)" % [mid])
	# ② 돌아가던 길: 놓는 순간 그 자리에서 방향을 바꿈
	t.place("house", Vector2i(0, 8))
	var second: Dictionary = t.buildings[-1]
	_check(a.task.get("type", "") == "build" and int(a.task.uid) == int(second.uid) and (a.path as Array)[-1] in lg._site_spots(second) and a.cell == mid,
		"돌아가던 건축공이 걷던 자리에서 바로 현장으로 방향을 바꿈")
	# 둘레 여러 쪽에서 짓기 · 치우기: 서는 칸은 모두 현장 밖 옆 칸, 현장마다 첫 자리가 다름
	var site_box := Rect2i(second.pos, TerritoryLogic.building_data(second.id).size)
	_check(lg._site_spots(second).all(func(c: Vector2i) -> bool: return not site_box.has_point(c) and site_box.grow(1).has_point(c)), "공사 자리는 현장 둘레 옆 칸")
	var sides: Dictionary = {}
	for uid in 12:
		var ring: Array[Vector2i] = lg._mixed([Vector2i(-1, 0), Vector2i(2, 0), Vector2i(0, 2), Vector2i(0, -1)], [Vector2i(0, 0), Vector2i(1, 1)], str(uid))
		sides[ring[0]] = true
		_check(ring[-1] == Vector2i(0, -1), "위쪽 자리는 맨 나중")
	_check(sides.size() == 3, "일하러 서는 쪽이 왼쪽 · 오른쪽 · 아래로 갈림 (%d쪽)" % sides.size())
	# 건물 앞 일꾼 자리: 몇 명이든 소품까지 안 겹침
	var clash: Array[String] = []
	for b_id: String in WorkMotion.KIND:
		for n in range(1, 9):
			var spots: Array = WorkMotion.layout(b_id, 3, n).spots
			for i in n:
				for j in i:
					if (spots[i].box as Rect2).grow(-0.02).intersects((spots[j].box as Rect2).grow(-0.02)):
						clash.append("%s %d명" % [b_id, n])
	_check(clash.is_empty(), "일꾼 자리가 서로 안 겹침 %s" % [clash])
	# ②' 알림 없이 생긴 현장도 걷는 중에 1분 안에 봄 (안전장치)
	a.task = {}
	lg._go(a, shop_door)
	second.order = -99
	t.work_until(t.minute + 1)
	_check(a.task.get("type", "") == "build" and (a.path.is_empty() or (a.path as Array)[-1] in lg._site_spots(second)), "걷는 중에도 다음 1분에 현장을 다시 봄")
	for i in 200:
		p.satiety = 100
		t.work_until(t.minute + 1)
		if t.under_construction() == 0:
			break
	# ③ 예비 현장: 마지막 재료가 들어온 순간 출발
	t.wood = 0
	t.place("house", Vector2i(8, 0))
	var third: Dictionary = t.buildings[-1]
	_check(t.is_pending_site(third) and a.task.get("type", "") != "build", "나무가 없으면 예비 현장 · 건축공은 안 감")
	lg.add("wood", 99)
	_check(not t.is_pending_site(third) and a.task.get("type", "") == "build" and int(a.task.uid) == int(third.uid), "예비 현장에 재료가 다 찬 순간 출발")


## C-081 · C-116: 재료가 모자라도 놓음 → 예비 현장. 놓을 때는 아무것도 안 묶고, 창고에 비용이 다 모인 순간 한꺼번에 차감.
## 놓은 순서 유지 (앞 현장이 기다리는 자원은 뒤가 못 씀, 다른 자원만 쓰는 뒤 현장은 먼저 됨) · 맨 위로 · 철거 · 금화 · 저장 · 옛 저장
func _test_queue_skip() -> void:
	var t := _flat()
	t.food = 999
	t.gold = 100
	t.stone = 0
	t.wood = 0
	var site := func(cell: Vector2i, need: Dictionary) -> Dictionary:  # 비용을 꾸민 현장
		t.place("house", cell)
		var b: Dictionary = t.buildings[-1]
		b.cost = need.duplicate()
		b.need = need.duplicate()
		return b
	var top: Dictionary = site.call(Vector2i(0, 0), {"wood": 20})
	t.logistics.add("wood", 10)
	var low: Dictionary = site.call(Vector2i(6, 0), {"wood": 5})
	t.settle_pending_sites()
	_check(not t.is_pending_site(low) and t.wood == 5 and t.build_queue().size() == 1, "맨 위가 나무 20을 기다려도 나무 5짜리는 바로 (남은 나무 %d)" % t.wood)
	_check(t.is_pending_site(top) and t.pending_rank(top) == 1, "맨 위는 줄 맨 위에 재료 기다림으로 남음")
	t.logistics.add("wood", 14)
	_check(t.is_pending_site(top), "나무 19: 아직")
	t.logistics.add("wood", 1)
	_check(not t.is_pending_site(top) and t.wood == 0, "나무 20이 모이면 지어짐")
	var first: Dictionary = site.call(Vector2i(12, 0), {"wood": 6})
	var second: Dictionary = site.call(Vector2i(18, 0), {"wood": 6})
	t.logistics.add("wood", 8)
	_check(not t.is_pending_site(first) and t.is_pending_site(second) and t.wood == 2, "하나만 지을 수 있으면 위의 것")
	t.demolish(int(second.uid))
	t.wood = 0
	var huge: Dictionary = site.call(Vector2i(24, 0), {"wood": t.logistics.capacity("wood") + 1})
	var small: Dictionary = site.call(Vector2i(0, 8), {"wood": 5})
	t.logistics.add("wood", 9999)
	_check(t.is_pending_site(huge) and not t.is_pending_site(small), "맨 위 비용이 창고 상한보다 커도 뒤 건물이 지어짐")
	# 업그레이드: 앞에 같은 재료를 기다리는 현장이 있어도 바로
	low.days_left = 0
	low.level = 1
	low.upgrading = true
	low.erase("need")
	t.open_site(low, {"wood": 4})
	_check(not t.is_pending_site(low) and t.is_pending_site(huge), "비용이 다 있는 업그레이드는 줄을 안 섬")


func _test_blueprint() -> void:
	var t := _flat()
	t.food = 999
	t.book.set_job(t.book.people[0], "build")
	var cost: Dictionary = t.build_cost("house")
	_check(int(cost.get("wood", 0)) == 6 and int(cost.get("stone", 0)) == 3, "오두막 = 나무 6 · 돌 3 (%s)" % [cost])
	t.wood = 0
	t.stone = 0
	t.gold = 0
	_check(t.place_block_reason("house", Vector2i(0, 0)) == "", "나무 0이어도 놓을 수 있음")
	_check(t.place("house", Vector2i(0, 0)), "놓음")
	var a: Dictionary = _house_site(t)
	_check(t.is_pending_site(a) and a.need == {"wood": 6, "stone": 2}, "예비 현장: 나무 6 · 돌 2 모자람 (%s)" % [a.get("need")])
	_check(t.build_queue().is_empty() and not t.waiting_carpenter(a), "건축공은 예비 현장을 건너뜀")
	t.work_until(t.minute + 30)
	_check(float(a.get("work_min", 0.0)) == 0.0, "30분 지나도 안 지어짐")
	# 둘째: 돌 · 금화만 필요하게 꾸밈 / 셋째: 오두막 그대로
	t.place("house", Vector2i(6, 0))
	var b: Dictionary = t.buildings[-1]
	b.cost = {"stone": 4, "gold": 3}
	b.need = {"stone": 4, "gold": 3}
	t.place("house", Vector2i(12, 0))
	var c: Dictionary = t.buildings[-1]
	c.cost = {"wood": 6, "stone": 2, "steel": 1}  # 셋째는 강철이 없어 계속 기다림
	c.need = c.cost.duplicate()
	_check(t.pending_sites().size() == 3 and t.pending_rank(c) == 3, "예비 현장 3개, 셋째 = 3번째")
	t.logistics.add("wood", 5)
	_check(t.blueprint_text(a) == "나무 5 / 6 · 돌 0 / 2", "머리 글자 = 창고 / 비용 (%s)" % t.blueprint_text(a))
	_check(t.pending_need_total("wood") == 12 and t.logistics.bound_line("wood") == "\n기다리는 현장에 필요 12", "툴팁 「기다리는 현장에 필요 12」 (%s)" % t.logistics.bound_line("wood"))
	t.logistics.add("stone", 10)
	_check(t.stone == 10 and t.is_pending_site(a), "돌 10: 첫째는 나무가 모자라 그대로 · 돌도 창고에 (%d)" % t.stone)
	_check(t.is_pending_site(b), "둘째 (돌 · 금화)는 금화가 모자라 아직")
	t.gold += 3
	_check(not t.is_pending_site(b) and t.gold == 0 and t.stone == 6 and t.is_pending_site(a) and t.pending_rank(a) == 1, "금화가 모이면 첫째를 건너뛰고 둘째 차감 (돌 4 · 금화 3), 첫째는 줄 맨 위 그대로")
	t.logistics.add("wood", 1)
	_check(not t.is_pending_site(a) and t.wood == 0 and t.stone == 4 and t.bound(a) == {"wood": 6, "stone": 2}, "나무 6이 된 순간 첫째 비용 한꺼번에 차감 (나무 %d · 돌 %d)" % [t.wood, t.stone])
	# 다른 자원만 쓰는 뒤 현장은 먼저 됨
	t.place("house", Vector2i(18, 0))
	var d: Dictionary = t.buildings[-1]
	d.cost = {"gold": 2}
	d.need = {"gold": 2}
	t.gold += 2
	_check(not t.is_pending_site(d) and t.is_pending_site(c) and t.gold == 0, "금화만 쓰는 뒤 현장은 앞(나무 · 돌 기다림)보다 먼저")
	t.stone = 0
	t.logistics.add("wood", 6)
	t.place("house", Vector2i(24, 0))
	var e: Dictionary = _house_site(t)
	_check(t.is_pending_site(e) and t.wood == 6, "나무가 있어도 돌이 없으면 기다림")
	t.blueprint_first(int(e.uid))
	_check(t.pending_rank(e) == 1 and t.is_pending_site(e), "맨 위로 → 1번째 (돌이 없어 아직)")
	t.logistics.add("stone", 2)
	_check(not t.is_pending_site(e) and t.is_pending_site(c) and t.wood == 0, "맨 위로 한 현장부터 차감")
	# 철거: 예비 현장은 낸 것이 없음 → 돌려받는 것 없음
	_check(t.wood == 0 and t.stone == 0, "창고 나무 0 · 돌 0 (%d · %d)" % [t.wood, t.stone])
	t.place("house", Vector2i(0, 8))
	var f: Dictionary = _house_site(t)
	_check(t.demolish_refund(c).is_empty(), "예비 현장 철거 = 돌려받는 것 없음")
	t.demolish(int(c.uid))
	_check(t.is_pending_site(f) and t.wood == 0 and t.stone == 0 and t.pending_rank(f) == 1, "앞 현장을 철거해도 비용이 덜 모인 현장은 그대로")
	var saved: Dictionary = JSON.parse_string(JSON.stringify(t.to_dict()))
	var u: TerritoryLogic = TerritoryLogic.from_dict(t.map, t.rules, saved)
	var uf: Dictionary = u.by_uid(int(f.uid))
	_check(u.is_pending_site(uf) and uf.need == f.need and int(uf.order) == int(f.order) and u.wood == 0, "저장 · 불러오기: 모자란 것 · 순서 · 창고 (%s)" % [uf.get("need")])
	# 옛 저장 (C-081): 이미 묶인 몫은 그대로, 남은 것만 새 규칙
	saved.buildings[-1]["need"] = {"wood": 2, "stone": 2}
	var old: TerritoryLogic = TerritoryLogic.from_dict(t.map, t.rules, saved)
	var of: Dictionary = old.by_uid(int(f.uid))
	_check(int(old.bound(of).get("wood", 0)) == 4 and old.is_pending_site(of) and old.wood == 0, "옛 저장: 나무 4는 묶인 채 · 나머지는 창고에서 기다림")
	old.logistics.add("stone", 2)
	_check(old.is_pending_site(of), "옛 저장: 돌만 와서는 아직")
	old.logistics.add("wood", 3)
	_check(not old.is_pending_site(of) and old.wood == 1 and old.stone == 0, "옛 저장: 남은 나무 2 · 돌 2가 모이면 그만큼만 차감 (나무 %d · 돌 %d)" % [old.wood, old.stone])
	t.logistics.add("wood", 999)
	t.logistics.add("stone", 999)
	_check(t.pending_sites().is_empty(), "다 모이면 예비 현장 없음")
	for i in 900:
		t.work_until(t.minute + 1)
		if t.under_construction() == 0:
			break
	_check(t.under_construction() == 0, "건축공이 현장을 다 지음")
	t.place("house", Vector2i(8, 8))
	_check(not t.is_pending_site(t.buildings[-1]), "비용이 다 있으면 바로 보통 현장")
	_check(t.over_capacity({"wood": t.logistics.capacity("wood") + 1}).size() == 1 and t.over_capacity(cost).is_empty(), "비용 > 창고 상한이면 경고 목록")
