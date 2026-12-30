extends SceneTree
## 화면 없이 영지 로직만 (territory.md · buildings.md · residents.md). test_town_*.gd가 이어받는 바탕: 검사 함수 · 자주 쓰는 준비

var _failures: int = 0
var _rules_keep: TerritoryRules  # 캐시가 풀리면 load가 새로 읽어 start_builder가 다시 켜짐 → 붙잡아 둠
const CASTLE_ID: int = 0
const HELP := preload("res://tests/support/town_help.gd")


func _init() -> void:
	_rules_keep = load("res://data/territory/rules.tres")
	_rules_keep.start_builder = false  # 첫 건축공 (C-063)은 _test_start_builder에서만 (옛 테스트는 영지민 0명에서 시작)
	_tests()
	print("\n결과: %s (실패 %d)" % ["통과" if _failures == 0 else "실패", _failures])
	quit(1 if _failures > 0 else 0)


## 파일마다 자기 검사 목록
func _tests() -> void:
	pass


func _run(test_name: String, test: Callable) -> void:
	print("[%s]" % test_name)
	test.call()


## 지금 통치 저울 단계에서 의심 n이 오르면 실제로 오르는 양 (C-157: 보통 −10% · 공포의 길 −30% …)
func _up(t: TerritoryLogic, n: int) -> int:
	var gain: float = float(t.secret.scale_effect("sus_gain", 0.0))
	return maxi(roundi(n * (1.0 + gain)), 1) if gain != 0.0 else n


func _check(cond: bool, label: String) -> void:
	if cond:
		print("  ok   ", label)
	else:
		_failures += 1
		print("  FAIL ", label)


## 숲·바위 없는 빈 분지 (가운데 성)
func _flat() -> TerritoryLogic:
	var m := TerritoryMapData.new()
	var rows: PackedStringArray = []
	for y in 40:  # C-178: 칸 2배 (옛 20 × 20, 성 4 × 4)
		var row: String = ""
		for x in 40:
			row += "C" if x >= 16 and x < 24 and y >= 16 and y < 24 else "."
		rows.append(row)
	m.rows = rows
	var rules: TerritoryRules = _rules2()
	# 상한과 상관없는 테스트가 상한(C-059)에 걸리지 않게 영주 집 기본 상한을 크게. 상한 테스트는 _real_cellar()로 되돌림
	rules.start_village = []  # 시작 마을(C-021)은 _test_start에서만
	rules.cellar_storage = {"wood": 99999, "stone": 99999, "ore": 99999, "steel": 99999, "plank": 99999, "brick": 99999, "grain": 99999, "fish": 99999, "meat": 99999, "fruit": 99999, "flour": 99999, "smoked": 99999}
	var t := _open(TerritoryLogic.new(m, rules))
	t.rng.seed = 1
	t.plank = 200  # 4일부터 여는 건물은 판자 · 벽돌 (C-021)
	t.brick = 200
	_shop(t)
	return t


## 건축소 (C-059: 없으면 다른 건물을 못 지음). 오른쪽 아래 구석, 다 지은 채
func _shop(t: TerritoryLogic, pos: Vector2i = Vector2i(36, 36)) -> Dictionary:
	var shop: Dictionary = {"uid": t.next_uid, "id": "carpenter", "pos": pos, "days_left": 0, "assigned": "", "level": 1, "upgrading": false,
		"build_min": 0.0, "work_min": 0.0, "cost": {}, "start": true}
	t.next_uid += 1
	t.buildings.append(shop)
	t.logistics.dirty = true
	t.book.assign_jobs()
	return shop


## 상한 테스트용: 영주 집 기본 상한을 게임 값으로 (C-059 1장)
func _real_cellar(t: TerritoryLogic) -> void:
	t.rules.cellar_storage = TerritoryRules.new().cellar_storage.duplicate()


## 공사를 건너뜀 (C-059: 비용은 주문 때 이미 냄): build = true면 모든 현장 공사를 바로 끝냄
func _deliver(t: TerritoryLogic, build: bool = true) -> void:
	if build:
		for b in t.buildings.duplicate():
			if t.is_build_site(b):
				t.add_build_work(b, t.build_minutes(b))


func _hours(t: TerritoryLogic, h: int) -> void:
	for i in h:
		_work_hour(t)


## 저장 사전 안의 영지민 (id · name · gender가 있는 사전)에서 years · age를 지움 → 지운 수 (옛 저장 흉내)
func _strip_years(v: Variant) -> int:
	var n: int = 0
	if v is Dictionary:
		if v.has("years") and v.has("name") and v.has("gender"):
			v.erase("years")
			v.erase("age")
			n += 1
		for key: Variant in v:
			n += _strip_years(v[key])
	elif v is Array:
		for item: Variant in v:
			n += _strip_years(item)
	return n


## C-302: 하루를 닫은 뒤 (22:00) 낮 건축공이 240분 더 (02:00까지). 근무 시간 · 즉시 취침 · 한 현장 한 명 · 저장 · 새벽 소식
func _late_site(setup: Callable, need: Array[float]) -> TerritoryLogic:
	var t := _flat()
	var x: int = 2
	for n in need:
		t.place("hovel", Vector2i(x, 30))
		t.buildings[-1].build_min = n
		x += 4
	setup.call(t)
	t.advance_day()
	return t


func _built(t: TerritoryLogic, id: String, pos: Vector2i) -> Dictionary:
	_rich(t)
	t.blood += 999
	t.residents = maxi(t.residents, 50)
	t.place(id, pos)
	var b: Dictionary = t.buildings[-1]
	b.days_left = 0
	t.logistics.dirty = true
	return b


func _field_run() -> RunState:
	var run := RunState.new(load("res://data/run/stage1_field.tres"))
	run.start()
	run.opening.skip()  # 서장 (C-139)을 건너뛰고 중간부터
	run.territory.gate.arrive_wanderers()  # 1일 떠돌이는 불러야 옴 (C-076)
	run.territory.gate.accept_wanderers()  # 1일 아침 떠돌이 3명
	run.recruit("blacksmith")
	run.prologue = false
	run.territory.rng.seed = 5
	run.rng.seed = 5
	run.recruit("blacksmith")  # 1일 밤 숲길 끝에서 찾았다고 침
	run.territory.unlocks.open_all()  # 규칙 테스트는 건물 잠금 없이 (C-148)
	return run


## 자원을 넉넉히 (건설 테스트용)
func _rich(t: TerritoryLogic) -> void:
	# 창고 없이도 담기게 시험용 보관 칸을 크게 (규칙은 복사해서 — 다른 테스트에 안 번지게)
	t.rules = t.rules.duplicate()
	t.rules.cellar_storage = {"wood": 99999, "stone": 99999, "ore": 99999, "steel": 99999, "plank": 99999, "brick": 99999, "grain": 99999, "fish": 99999, "meat": 99999, "fruit": 99999, "flour": 99999, "smoked": 99999}
	t.gold += 999
	t.wood += 999
	t.stone += 999
	t.steel += 999
	t.ore += 999
	t.plank += 999  # C-021
	t.brick += 999


## 영지민 특성·기억·공포를 비워 계산을 예측할 수 있게 (테스트용)
func _plain(t: TerritoryLogic) -> void:
	for p in t.book.people:
		p.traits = []
		p.skills = {"wood": 1}
		p.taste = "normal"
		p.memories = []
		p.family = []
		p.friends = []
		p.rivals = []


## 다 지은 건물 하나를 그냥 놓음 (자원을 안 건드림)
func _put_building(t: TerritoryLogic, id: String, pos: Vector2i) -> Dictionary:
	t.buildings.append({"uid": t.next_uid, "id": id, "pos": pos, "days_left": 0, "assigned": "", "level": 1, "upgrading": false})
	t.next_uid += 1
	t.logistics.dirty = true
	t.book.assign_homes()
	t.book.assign_jobs()
	return t.buildings[-1]


## 제재소 n채에 한 명씩 앉힌 영지 (나무 200)
func _keep_yard(n: int) -> TerritoryLogic:
	var t := _flat()
	t.rules.critical_per_efficiency = 0.0
	for i in n:
		var saw := _built(t, "sawmill", Vector2i(8 + i * 18, 0))
		t.book.set_job(t.book.people[i], "gather", saw.uid)
	t.food = 999
	t.wood = 200
	return t


func _first(m: TerritoryMapData, ch: String) -> Vector2i:
	for y in m.rows.size():
		var x: int = m.rows[y].find(ch)
		if x >= 0:
			return Vector2i(x, y)
	return Vector2i(-1, -1)


## 이 건물을 지을 수 있는 첫 빈 자리 (없으면 (-1, -1))
func _spot(t: TerritoryLogic, id: String) -> Vector2i:
	for y in t.map.rows.size():
		for x in t.map.rows[y].length():
			if t.place_block_reason(id, Vector2i(x, y)) == "":
				return Vector2i(x, y)
	return Vector2i(-1, -1)


## 오두막 하나 주문: near면 영주 집 가운데에서 6칸 안, 아니면 8칸 밖 (C-038: 폐허 수리 대신)
func _house_at(t: TerritoryLogic, near: bool) -> void:
	for y in t.map.rows.size():
		for x in t.map.rows[y].length():
			var pos := Vector2i(x, y)
			var d: float = (Vector2(pos) + Vector2.ONE).distance_to(t.castle_center())
			if (d <= 5.0 if near else d > 8.0) and t.place_block_reason("house", pos) == "":
				t.place("house", pos)
				return


func _sum(d: Dictionary) -> int:
	var n: int = 0
	for k: String in d:
		n += int(d[k])
	return n


## C-020 ⑪: 하루 흐름 — 피로 · 식사 · 주인 없음 · 출산
## 예전 테스트용 규칙: 시작 영지민 2명 (한스 · 그레타). C-022부터 게임은 5명 — _test_start에서 따로 확인
func _rules2() -> TerritoryRules:
	var rules: TerritoryRules = (load("res://data/territory/rules.tres") as TerritoryRules).duplicate()
	rules.start_residents = 2
	rules.start_wanderers = 0  # 규칙 테스트는 예전 1일 면접 (떠돌이 3명은 _test_wanderers)
	rules.late_applicant = true
	rules.auto_jobs = true  # 규칙 테스트는 예전처럼 처음 일이 정해져 있음 (게임은 일 없음, _test_residents가 봄)
	# 규칙 테스트는 예전 시작 자원(금화 60 · 나무 40 · 돌 40)을 기준으로 씀. 게임 시작값(C-023)은 _test_start가 봄
	rules.start_gold = 60
	rules.start_wood = 40
	rules.start_stone = 40
	return rules


func book_names_ok(book: ResidentBook) -> bool:
	var rng := RandomNumberGenerator.new()
	for i in 40:
		if not book.table.names.has(book.table.pick_name("m", rng)) or not book.table.names_f.has(book.table.pick_name("f", rng)):
			return false
	return true


func _hut(t: TerritoryLogic, id: String, pos: Vector2i, who: Array = []) -> Dictionary:
	t.buildings.append({"uid": t.next_uid, "id": id, "pos": pos, "days_left": 0, "assigned": "", "level": 1, "upgrading": false,
		"build_min": 0.0, "work_min": 0.0, "need": {}, "cost": {}})
	t.next_uid += 1
	t.logistics.dirty = true
	var b: Dictionary = t.buildings[-1]
	for p: Dictionary in who:
		t.book.seat(p, int(b.uid))
	return b


## near에서 가장 가까운, 이 건물을 놓을 빈 땅 (비용 · 도로는 안 봄)


func _spot_near(t: TerritoryLogic, id: String, near: Vector2i) -> Vector2i:
	var size: Vector2i = TerritoryLogic.building_data(id).size
	var best := Vector2i(-1, -1)
	var best_d: float = INF
	for y in t.map.rows.size() - size.y + 1:
		for x in t.map.rows[0].length() - size.x + 1:
			var ok: bool = true
			for dy in size.y:
				for dx in size.x:
					if t.ground(Vector2i(x + dx, y + dy)) != ".":
						ok = false
			var d: float = Vector2(x, y).distance_to(near)
			if ok and d < best_d:
				best_d = d
				best = Vector2i(x, y)
	return best


## 낮을 h시간 돌림 (영지민이 걷고 캐고 나름)


## 방금 놓은 오두막 현장의 비용을 나무 6 · 돌 2로 맞춤 (판자는 _flat 창고에 많아 테스트를 흐림). 모자란 것 = 비용 − 이미 낸 것 없음
func _house_site(t: TerritoryLogic) -> Dictionary:
	var b: Dictionary = t.buildings[-1]
	if t.is_pending_site(b):
		b.cost = {"wood": 6, "stone": 2}
		b.need = {"wood": 6, "stone": 2}
	return b


## 동료의 낮 일 · 잠자리 (C-195)
func _test_hunter_days(run: RunState, a: String, b: String) -> void:
	var t: TerritoryLogic = run.territory
	var report: Array[String] = []
	run.hunter(a).duty = "rest"
	run.hunter(b).duty = "rest"
	var small := _hut(t, "hovel", Vector2i(0, 12))
	var good := _hut(t, "big_house", Vector2i(8, 12))
	for p in t.book.people:  # 영지민은 모두 집이 있음
		p.home = int(small.uid) if p == t.book.people[0] else 0
		p.home_pref = -1 if p != t.book.people[0] else 0
		p.out_day = t.day
	run.sync_companions_to_territory()
	var housed: int = t.book.people.filter(func(p: Dictionary) -> bool: return int(p.home) != 0).size()
	_check(t.book.living_in(int(good.uid)) == t.book.residents_of(int(good.uid)).size() and t.book.home_options({"home": 0}).has(int(good.uid)) and t.free_adult_beds() == t.housing() - housed, "빈집이 있어도 동료는 안 들어가고 자리도 안 셈")
	var guilds: Array = t.buildings.filter(func(x: Dictionary) -> bool: return x.id == "hunters_guild")
	for g: Dictionary in guilds:
		t.buildings.erase(g)
	_check(run.hunter_rest() == -30 and t.logistics.rest_door(run.hunter(a)) == t.logistics.door(Logistics.CASTLE), "길드가 없으면 영주 집 바닥 −30 · 영주 집 앞")
	var guild := _hut(t, "hunters_guild", Vector2i(40, 12))
	_check(run.hunter_rest() == -60 and t.logistics.rest_door(run.hunter(a)) == t.logistics.door(int(guild.uid)), "길드가 있으면 −60 · 다친 동료는 길드 앞")
	guild.upgrading = true
	_check(run.hunter_rest() == -60, "길드를 올리는 중에도 길드에서")
	guild.upgrading = false
	guild.days_left = 1
	_check(run.hunter_rest() == -30, "짓는 중인 길드에서는 못 잠")
	t.buildings.erase(guild)
	t.buildings.append_array(guilds)
	# 동료가 집에 살던 옛 저장: 자리를 비우고, 노숙하던 영지민이 들어감
	var saved: Dictionary = JSON.parse_string(JSON.stringify(run.to_dict()))
	for h: Dictionary in saved.hunter_list:
		h.home = int(good.uid)
		h.home_pref = int(good.uid)
	for q: Dictionary in saved.territory.book.people:
		q.home_pref = 0
	var old := RunState.from_dict(run.plan, saved)
	old.sync_companions_to_territory()
	_check(not old.hunter(a).has("home") and not old.hunter(a).has("home_pref") and old.territory.book.residents_of(int(good.uid)).size() > t.book.residents_of(int(good.uid)).size(), "옛 저장: 동료의 집이 지워지고 노숙하던 영지민이 들어감")
	_check(run.set_duty(a, "lodge") == "사냥막이 없음" and run.duty_of(a) == "rest", "사냥막이 없으면 사냥막 일을 못 고름")
	var lodge := _hut(t, "hunting_lodge", Vector2i(16, 12))
	_check(TerritoryLogic.building_data("hunting_lodge").slot_kind() == "" and not t.book.seat(t.book.people[0], int(lodge.uid)), "영지민은 사냥막에 못 앉음")
	_check(run.set_duty(a, "lodge") == "" and t.lodge_crew(int(lodge.uid)).size() == 1 and run.set_duty(b, "lodge").contains("자리가 찼음"), "사냥막 1레벨 = 모험가 1명")
	var meat: int = t.logistics.stock("meat")
	for i in 100:
		t.logistics.tick()
	_check(t.logistics.stock("meat") > meat, "사냥막 일: 고기를 잡음 (%d → %d)" % [meat, t.logistics.stock("meat")])
	run.fatigue[a] = 65
	_check(run.evening_fatigue(a) == 85 and run.too_tired(a), "낮에 일하면 저녁 피로 65 → 85, 오늘 밤 못 나감")
	run.set_duty(a, "guard")
	_check(run.evening_fatigue(a) == 75 and not run.too_tired(a) and t.guard_count() == 1 and run.set_duty(b, "guard").contains("자리가 찼음"), "경비 +10 · 자리 = 갈림길 1")
	var tower := _hut(t, "castle_gate", Vector2i(24, 12))
	_check(run.set_duty(b, "guard") == "" and t.guard_count() == 2, "바리케이드가 있으면 경비 자리 +1")
	t.buildings.erase(tower)
	run.sync_duties()
	_check(run.duty_of(b) == "rest", "자리가 없어지면 쉬기")
	run.fatigue[a] = 20
	run.fatigue[b] = 0
	run.apply_duties()
	_check(int(run.fatigue[a]) == 30 and run.duty_block(b, "train") == "오늘 낮은 끝났음", "해 질 녘에 피로를 한 번 셈 · 그 뒤엔 못 바꿈")
	run._hunter_daytime(report)
	_check(int(run.fatigue[a]) == 30 and not run.duty_applied, "새벽에 두 번 셈하지 않음")
	# 다툼 말리기
	var p: Dictionary = t.book.people[0]
	var q: Dictionary = t.book.people[1]
	p.rivals = [q.id]
	for who in [p, q]:
		who.health = 100
		t.book.add_memory_text(who, "x", "x", -100, 3)
	t.rules.fight_chance = 1.0
	var said: Array[String] = []
	t.book.end_of_day(said)
	_check(said.any(func(l: String) -> bool: return l.contains("경비가 말렸습니다")) and int(p.health) == 100, "경비가 있으면 다툼을 말림")
	run.hunter(a).duty = "rest"
	run.hunter(b).duty = "rest"


## C-293: 이름 없는 ★1~3 관리인 = 제복 도트 (얼굴 여덟 × ★ 색 셋), ★5 명인은 영지민 그림
func _check_foremen() -> void:
	var file := func(id: String, info: Dictionary) -> String: return PixelArt.overseer(id, info).resource_path.get_file()
	_check(file.call("s1", {"star": 1, "name": "한스", "master": ""}).match("foreman_m?_1.png") and file.call("s2", {"star": 2, "name": "그레타"}).match("foreman_f?_2.png"), "한스 ★1 · 그레타 ★2 → 제복 (%s · %s)" % [file.call("s1", {"star": 1, "name": "한스"}), file.call("s2", {"star": 2, "name": "그레타"})])
	_check(file.call("s1", {"star": 3, "name": "약초꾼 노파"}) == "foreman_f3_3.png", "영입 쪽지 네 사람은 정한 얼굴")
	_check(not file.call("s3", {"star": 5, "name": "한스", "master": "m_smith"}).begins_with("foreman") and not file.call("hunter", {"star": 3}).begins_with("foreman"), "★5 명인은 영지민 그림 · 이름 있는 관리인은 자기 그림")
	var missing: Array = []
	for sex: String in ["m", "f"]:
		for face in range(1, 5):
			for star in range(1, 4):
				var tex: Texture2D = PixelArt.texture("companions", "foreman_%s%d_%d" % [sex, face, star])
				var sheet: Texture2D = PixelArt.walk_sheet(tex) if tex != null else null
				if tex == null or sheet == null or PixelArt.walk_cell(sheet) != Vector2(40, 40):
					missing.append("%s%d_%d" % [sex, face, star])
	_check(missing.is_empty(), "24벌 모두 앞모습 · 걷기 시트가 있음 %s" % [missing])


## 방향 재료 바꾸기 (C-320): 남는 것 2 → 모자란 것 1, 이 연구에 쓸 몫은 남김
func _swap(t: TerritoryLogic, r: ResearchLogic) -> void:
	var had: Dictionary = {}
	for mat: String in ResearchLogic.SWAP_MATS:
		had[mat] = t.amount_of(mat)
		t.logistics.remove(mat, int(had[mat]))
	t.gain("beast_sinew", 6)
	t.gain("ledger_scrap", 1)
	_check(r.swap_offer(t, "mine_shaft") == {"want": "ledger_scrap", "pay": {"beast_sinew": 2}} and r.swap(t, "mine_shaft") and t.amount_of("ledger_scrap") == 2 and t.amount_of("beast_sinew") == 4, "힘줄 6 · 쪽지 1 → 힘줄 2로 쪽지 1")
	_check(r.swap_offer(t, "mine_shaft").is_empty() and not r.swap(t, "mine_shaft"), "쓸 몫 (힘줄 4)은 안 건드림")
	_check(r.swap_offer(t, "woodwork").is_empty(), "방향 재료가 안 드는 연구는 없음")
	for mat: String in ResearchLogic.SWAP_MATS:
		t.logistics.remove(mat, t.amount_of(mat))
		t.gain(mat, int(had[mat]))


## 규칙 테스트는 건물 잠금 없이 (C-148 열림 사슬은 _test_unlock_chain이 따로 봄)
func _open(t: TerritoryLogic) -> TerritoryLogic:
	t.unlocks.open_all()
	return t


## C-157: 통치 저울 −100 ~ +100 하나 (residents.md 10-2장)
## C-186 금화 장부: 세율 · 급료 · 유지비 · 외상 → 태업 · 피의 압박 · 고용 · 떠나보내기 · 팔기 · 저장
func _wage_town(gold: int, paid: int = 2) -> TerritoryLogic:
	var t := _flat()
	t.residents = 8
	_plain(t)
	t.day = 2
	for i in paid:
		t.book.people[i].paid = true
		t.book.people[i].skills = {"farm": 3}
		t.book.people[i].grade = "skilled"
	if paid > 0:  # 일터가 있어야 품삯 (C-317)
		_hut(t, "farm", Vector2i(18, 0), t.book.people.slice(0, paid))
	t.gold = gold
	t.wages.reset_flow()
	return t


func _sell_price(t: TerritoryLogic, id: String) -> int:
	return int(t.shop.sell_entries().filter(func(e: Dictionary) -> bool: return e.id == id)[0].price)


## 기분을 target으로 맞춤 (시험 기억 하나로 차이를 메움)
func _set_mood(t: TerritoryLogic, p: Dictionary, target: int) -> void:
	t.book.add_memory_text(p, "test_mood", "시험", 0, 99)
	var now: int = t.book.mood(p)
	t.book.add_memory_text(p, "test_mood", "시험", target - now, 99)


## C-159: 저울 사건 6개 (day-events.md 9장)
func _scale_town(scale: int) -> TerritoryLogic:
	var t := _flat()
	t.book.add_new(6, "migrant")
	_plain(t)
	for p in t.book.people:
		_set_mood(t, p, 50)
	t.rule_scale = scale
	t.day = 4
	return t


## 저장 → JSON → 불러오기: 사람마다 자리 · 가던 길 · 하던 일이 같음 (C-242)
func _same_agents(a: Logistics, b: Logistics) -> Array[String]:
	var bad: Array[String] = []
	for key: String in a.agents:
		var x: Dictionary = a.agents[key]
		var y: Dictionary = b.agents.get(key, {})
		if (y.is_empty() or x.cell != y.cell or x.path != y.path or x.kind != y.kind or x.task != y.task or int(x.home) != int(y.home)
				or absf(float(x.step) - float(y.step)) > 0.01 or absf(float(x.work) - float(y.work)) > 0.01):
			bad.append(key)
	if b.agents.size() != a.agents.size():
		bad.append("수 %d ≠ %d" % [a.agents.size(), b.agents.size()])
	return bad


func _reload(t: TerritoryLogic) -> TerritoryLogic:
	return TerritoryLogic.from_dict(t.map, t.rules, JSON.parse_string(JSON.stringify(t.to_dict())))


## 빈 땅 찾기: from에서 dist칸 넘게 떨어진, 옮길 수 있는 자리
func _move_spot(t: TerritoryLogic, uid: int, from: Vector2i, dist: float, near: float = 999.0) -> Vector2i:
	var size: Vector2i = t.map.size()
	for r in range(int(dist) + 1, 40):
		for dy in range(-r, r + 1):
			for dx in range(-r, r + 1):
				var c: Vector2i = from + Vector2i(dx, dy)
				if c.x < 0 or c.y < 0 or c.x >= size.x or c.y >= size.y:
					continue
				var d: float = Vector2(c).distance_to(Vector2(from))
				if d > dist and d <= near and t.move_block_reason(uid, c) == "":
					return c
	return Vector2i(-1, -1)


## 한 시간 일 (06:00부터 hour번째): 새벽 정리까지. 생긴 문장
func _work_hour(t: TerritoryLogic) -> Array[String]:
	if t.minute >= t.work_end():
		return []
	var lines: Array[String] = t.start_day()
	lines.append_array(t.work_until((t.hour + 1) * 60))
	return lines


## 1막에서 끈 일 (TerritoryRules.act1_off)을 이 테스트에서만 켬: 규칙은 2막 몫으로 남아 있음
func _switch_on(names: Array) -> void:
	var rules: TerritoryRules = load("res://data/territory/rules.tres")
	rules.act1_off = PackedStringArray(Array(rules.act1_off).filter(func(id: String) -> bool: return not names.has(id)))
