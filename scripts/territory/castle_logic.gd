class_name CastleLogic
extends RefCounted
## 성의 일 (buildings.md 3장): 지하 감옥(dungeon.md) · 알현(audience.md) · 장날(merchant.md) · 피의 서약 구울(thralls.md) · 뱀파이어 식사(resources.md 2-3).
## TerritoryLogic이 들고 있고, 화면을 모른다. 동료(혈족)·장비처럼 런이 가진 것은 RunState가 이어서 처리한다.

const PETITION_PATH: String = "res://data/territory/petitions.tres"
const PRISONER_ACTIONS: Dictionary = {"interrogate": "심문", "donate": "헌혈", "ransom": "몸값", "persuade": "설득", "keep": "보관",
	"sell": "팔기", "execute": "처형"}

## 포로: [{id, name, enemy, health, interrogations, acted_day, escape_mult}]
var prisoners: Array[Dictionary] = []
## 다음 밤 지도에 알려 줄 정보 수 (심문, 런이 필드 시작 때 씀)
var intel: int = 0
## 라이벌 긴장도 (rivals.md, 탈옥 +5) — 라이벌 구현 전까지 기록만
var rival_tension: int = 0
## 교회 포로를 돌려보낸 수 (다음 침략 수비대 +1, field-map-02.md) — 기록만
var church_ransomed: int = 0
## 드워프 식탁 (알현 3번)
var dwarf_table: bool = false
## 오늘 새벽 청원: [{petition, resident id}]
var petitions: Array[Dictionary] = []
var petitions_day: int = -1
## 상태창 "알현에 부르기"를 쓴 날 (하루 1명)
var summon_day: int = -1
## 장날 물건: [{kind: gear·bundle·item·slave, id, amount, price, grade, race, sold}]
var market: Array[Dictionary] = []
var market_day: int = -1
## 장터에서 산 장비 (런이 가져감): [{id, grade}]
var bought_gear: Array[Dictionary] = []
## 피의 서약: 이번 보름에 한 것 ("" · "ghoul" · "kin")과 만든 구울 수, 그날
var oath_kind: String = ""
var oath_count: int = 0
var oath_day: int = -1
## 집사 보고에 넣을 새벽 일 (advance_day가 가져감)
var lines: Array[String] = []
var next_id: int = 1
var _t: WeakRef
var _petitions: PetitionList


func _init(territory: TerritoryLogic) -> void:
	_t = weakref(territory)


func _terr() -> TerritoryLogic:
	return _t.get_ref()


func _rules() -> TerritoryRules:
	return _terr().rules


func _book() -> ResidentBook:
	return _terr().book


func take_lines() -> Array[String]:
	var list: Array[String] = lines.duplicate()
	lines.clear()
	return list


# ── 뱀파이어 식사 (resources.md 2-3) ──────────────────

## 하루 피: 영주 3 + 혈족 5 × n + 구울 1 × n
func meal_cost(kin_count: int) -> int:
	var r: TerritoryRules = _rules()
	return r.meal_lord + r.meal_kin * kin_count + ghoul_meal(_book().ghouls.size())


## 구울 n명 식사 피 (구울 우리가 있으면 0.5씩, 올림, C-011)
func ghoul_meal(n: int) -> int:
	var r: TerritoryRules = _rules()
	return ceili(n * r.meal_ghoul * (r.ghoul_pen_meal if _terr().count_on("ghoul_pen") > 0 else 1.0) - 0.0001)


## 해 질 녘 식사: 영주 → 혈족 → 구울 순으로 먹고, 모자라면 굶주림. {lord_fed, kin_fed, ghouls_fed, eaten}
func vampire_meal(kin_count: int) -> Dictionary:
	var t: TerritoryLogic = _terr()
	var r: TerritoryRules = _rules()
	var result: Dictionary = {"lord_fed": false, "kin_fed": 0, "ghouls_fed": 0, "eaten": 0}
	if t.blood >= r.meal_lord:
		t.blood -= r.meal_lord
		result.eaten += r.meal_lord
		result.lord_fed = true
	for i in kin_count:
		if t.blood >= r.meal_kin:
			t.blood -= r.meal_kin
			result.eaten += r.meal_kin
			result.kin_fed += 1
		elif int(t.items.get("thick_blood", 0)) > 0:  # 피가 모자라면 진한 피 1 = 피 5 (C-011)
			t.items.thick_blood -= 1
			result.kin_fed += 1
			result.thick_used = int(result.get("thick_used", 0)) + 1
	var report: Array[String] = []
	var ghoul_count: int = _book().ghouls.size()
	var all_cost: int = ghoul_meal(ghoul_count)
	if t.blood >= all_cost:
		t.blood -= all_cost
		result.eaten += all_cost
		result.ghouls_fed = ghoul_count
	else:  # 먹을 수 있는 만큼만 (한 명 몫씩)
		while result.ghouls_fed < ghoul_count and ghoul_meal(result.ghouls_fed + 1) <= t.blood:
			result.ghouls_fed += 1
		var cost: int = ghoul_meal(result.ghouls_fed)
		t.blood -= cost
		result.eaten += cost
	_book().feed_ghouls(result.ghouls_fed, report)
	lines.append_array(report)
	return result


# ── 지하 감옥 (dungeon.md) ────────────────────────────

func prison_cells() -> int:
	return _rules().prison_cells + _rules().prison_cells_per_stage * (_terr().stage - 1)


## 포로로 잡을 수 있는 적인가 (인간형 일반 적, 영입 대상 제외)
static func capturable(data: UnitData, rules: TerritoryRules) -> bool:
	return data.humanoid and data.tier == BattleTypes.Tier.NORMAL and not rules.prisoner_excluded.has(data.id)


## 귀환: 잡은 포로를 감옥에. 꽉 차면 그 자리에서 피를 마심 (피 +5). 보고 문장
func add_prisoner(enemy_id: String) -> String:
	var data: UnitData = load("res://data/enemies/%s.tres" % enemy_id)
	var t: TerritoryLogic = _terr()
	if prisoners.size() >= prison_cells():
		t.gain("blood", _rules().full_prison_blood)
		return "감옥이 꽉 차서 %s의 피를 그 자리에서 마셨습니다. (피 +%d)" % [data.display_name, _rules().full_prison_blood]
	var table: ResidentTable = _book().table
	var p: Dictionary = {"id": next_id, "name": "%s %s" % [data.display_name, table.names[t.rng.randi_range(0, table.names.size() - 1)]],
		"enemy": enemy_id, "health": 100, "interrogations": 0, "acted_day": -1, "escape_mult": 1.0}
	next_id += 1
	prisoners.append(p)
	return "%s를 지하 감옥에 가뒀습니다." % p.name


func prisoner_by_id(id: int) -> Dictionary:
	for p in prisoners:
		if p.id == id:
			return p
	return {}


## 이 행동을 못 하는 이유 ("" = 가능). 포로 1명당 하루 1개
func prisoner_block_reason(id: int, action: String) -> String:
	var p: Dictionary = prisoner_by_id(id)
	if p.is_empty():
		return "포로가 없음"
	if p.acted_day == _terr().day:
		return "오늘은 이미 함"
	match action:
		"interrogate":
			if p.interrogations >= _rules().interrogations:
				return "더 말할 게 없음"
		"ransom":
			if not _rules().ransom.has(p.enemy):
				return "몸값을 낼 곳이 없음"
		"sell":
			if not is_market_day():
				return "장날만"
	return ""


## 포로에게 하루 행동 하나. 결과 문장 (못 하면 이유)
func prisoner_action(id: int, action: String) -> String:
	var reason: String = prisoner_block_reason(id, action)
	if reason != "":
		return reason
	var t: TerritoryLogic = _terr()
	var r: TerritoryRules = _rules()
	var p: Dictionary = prisoner_by_id(id)
	p.acted_day = t.day
	var text: String = ""
	match action:
		"interrogate":
			p.interrogations += 1
			intel += r.interrogation_intel if has_part("interrogation_room") else 1
			text = "%s가 숲의 비밀 하나를 불었습니다. 다음 밤 지도에 표시됩니다. 피를 조금 덜 뽑아 주겠다고 했지요. 약속은 지켰습니다. 조금." % p.name
		"donate":
			t.gain("blood", r.prisoner_donate_blood)
			p.health -= r.prisoner_donate_health
			text = "%s에게서 피 %d를 짜냈습니다. (건강 %d)" % [p.name, r.prisoner_donate_blood, maxi(p.health, 0)]
			if p.health <= 0:
				prisoners.erase(p)
				_book().add_fear_all(1)
				text += " …더는 짤 것이 없었습니다."
		"ransom":
			var gold: int = int(r.ransom[p.enemy])
			t.gold += gold
			if ["priest", "silver_monk"].has(p.enemy):
				church_ransomed += 1
			prisoners.erase(p)
			text = "%s를 몸값 금화 %d에 돌려보냈습니다." % [p.name, gold]
		"persuade":
			var chance: float = persuade_chance(p)
			if t.rng.randf() < chance:
				prisoners.erase(p)
				var person: Dictionary = _book().add(_book().make("prisoner"))
				person.name = p.name.get_slice(" ", 1)
				text = "%s가 설득당했습니다. 이제 영지민 %s입니다. (확률 %d%%)" % [p.name, person.name, roundi(chance * 100)]
			else:
				p.escape_mult = 2.0
				text = "%s는 침을 뱉었습니다. 오늘 밤 탈옥을 조심해야겠습니다. (확률 %d%%)" % [p.name, roundi(chance * 100)]
		"keep":
			text = "%s는 그냥 둡니다. 다음 보름 구울 후보입니다." % p.name
		"sell":
			var price: int = int(r.prisoner_sale.get(p.enemy, 20))
			t.gold += price
			prisoners.erase(p)
			text = "떠돌이 상인이 %s를 금화 %d에 사 갔습니다. 무엇에 쓰는지는 묻지 않았습니다." % [p.name, price]
		"execute":
			t.gain("blood", r.execute_blood + (r.interrogation_execute_blood if has_part("interrogation_room") else 0))
			_book().add_fear_all(r.execute_fear)
			t.secret.add(r.suspicion_execution)  # 처형 의심 +10 (C-020 ⑧)
			for person in _book().people:
				_book().add_memory(person, "execution_seen", -2, 2)
			prisoners.erase(p)
			hanged_until = t.day + 1  # 교수대에 한동안 매달림 (그림, C-013)
			faith_loyalty_change = r.faith_execute_loyalty
			text = "영주님이 %s의 피를 직접 드셨습니다. (피 +%d, 영지민 공포 +%d)" % [p.name, r.execute_blood, r.execute_fear]
	lines.append(text)
	return text


## 처형하면 신앙형 동료 충성 − (런이 가져가서 반영하고 0으로)
var faith_loyalty_change: int = 0


## 하루: 포로 식사·탈옥 (dungeon.md 2장)
func daily(fed: bool, report: Array[String]) -> void:
	var t: TerritoryLogic = _terr()
	var r: TerritoryRules = _rules()
	var guarded: bool = t.count_built("military") > 0 or not t.assigned_building("guard_captain").is_empty()
	for p in prisoners.duplicate():
		if not fed:
			p.health -= 20
			if p.health <= 0:
				prisoners.erase(p)
				_book().add_fear_all(1)
				report.append("포로 %s가 굶어 죽었습니다. 영지민들이 수군댑니다. (공포 +1)" % p.name)
				continue
		var chance: float = (r.escape_chance_guarded if guarded else r.escape_chance) * p.escape_mult
		p.escape_mult = 1.0
		if t.rng.randf() < chance:
			prisoners.erase(p)
			rival_tension += 5
			report.append("포로 %s가 탈옥했습니다! 어딘가에 우리 이야기를 하겠지요. (라이벌 긴장도 +5)" % p.name)


# ── 알현 (audience.md) ────────────────────────────────

func _petition_list() -> Array[Dictionary]:
	if _petitions == null:
		_petitions = load(PETITION_PATH)
	return _petitions.petitions


func petition_data(id: String) -> Dictionary:
	for p in _petition_list():
		if p.id == id:
			return p
	return {}


## 이 영지민이 이 청원을 낼 조건이 되나
func petition_matches(id: String, p: Dictionary) -> bool:
	var book: ResidentBook = _book()
	var t: TerritoryLogic = _terr()
	match id:
		"terrified":
			return book.fear_of(p) >= 70
		"family_donated":
			return p.family.any(func(fid: int) -> bool: return book.by_id(fid).get("donations", 0) >= 3)
		"anemic":
			return p.blood_vol <= t.rules.severe_anemia_threshold
		"dwarf_table":
			return p.race == "dwarf" and not dwarf_table and t.count_built("canteen") > 0
		"fight":
			return p.memories.any(func(m: Dictionary) -> bool: return m.key == "fight")
		"worshipper":
			return p.traits.has("worshipper") and not p.ghoul_candidate
		"prisoner_friend":
			return p.origin == "prisoner" and not prisoners.is_empty()
		"rare_blood":
			return p.taste == "rare" and p.donations > 0
		"pious":
			return p.traits.has("pious")
		"migrant":
			return p.origin == "migrant"
		"woodcutter":
			return p.skills.get("wood", 0) > 0 and t.gather_zones.any(func(k: String) -> bool: return t.map.tile(Vector2i(int(k.get_slice(",", 0)), int(k.get_slice(",", 1)))) == "F")
	return false


## 새벽 청원 1~2명 (1일부터). 기분 40↓·수다쟁이가 먼저, 같은 영지민은 5일에 한 번
func make_petitions() -> Array[Dictionary]:
	var t: TerritoryLogic = _terr()
	if petitions_day == t.day:
		return petitions
	petitions.clear()
	petitions_day = t.day
	if t.day < 1 or t.feature_lock() != "":  # 알현은 감찰 뒤부터 (C-020)
		return petitions
	var book: ResidentBook = _book()
	var pool: Array[Dictionary] = book.people.filter(func(p: Dictionary) -> bool: return t.day - p.petition_day >= _rules().petition_cooldown)
	var scores: Dictionary = {}
	for p in pool:
		scores[p.id] = (100 if book.mood(p) <= 40 else 0) + (50 if p.traits.has("chatty") else 0) + t.rng.randi_range(0, 30)
	pool.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return scores[a.id] > scores[b.id])
	var want: int = t.rng.randi_range(1, _rules().petitions_max)
	for p in pool:
		if petitions.size() >= want:
			break
		for data in _petition_list():
			if petition_matches(data.id, p):
				petitions.append({"petition": data.id, "resident": p.id})
				break
	return petitions


## 청원에 답하기: choice "a" · "b" · "skip" (세바스가 돌려보냄, 기분 −2). 결과 문장
func answer_petition(index: int, choice: String) -> String:
	if index < 0 or index >= petitions.size():
		return ""
	var entry: Dictionary = petitions[index]
	petitions.remove_at(index)
	var t: TerritoryLogic = _terr()
	var book: ResidentBook = _book()
	var p: Dictionary = book.by_id(entry.resident)
	if p.is_empty():
		return ""
	p.petition_day = t.day
	if choice == "skip":
		book.add_memory(p, "dismissed")
		return _note("세바스가 %s를 돌려보냈습니다. (기분 −2)" % p.name)
	var a: bool = choice == "a"
	var text: String = ""
	match String(entry.petition):
		"terrified":
			if a:
				book.add_memory(p, "petition_yes", 3)
				text = "떨던 %s를 돌려보냈습니다. 문을 나서자마자 주저앉았다고 합니다." % p.name
			else:
				book.add_fear(p, 5)
				text = "%s를 한참 바라보셨습니다. 그는 그날 밤 잠을 못 잤습니다." % p.name
		"family_donated":
			if a:
				for fid: int in p.family:
					var other: Dictionary = book.by_id(fid)
					if not other.is_empty() and other.donations >= 3:
						other.donate = "exclude"
				p.donate = "priority"
				_accept(p)
				text = "%s의 청을 들어주셨습니다. 가족 대신 그가 병원에 갑니다." % p.name
			else:
				book.add_fear(p, 5)
				t.gain("blood", 2)
				_reject(p)
				text = "\"둘 다 뽑지.\" %s는 고개를 숙였습니다. (피 +2)" % p.name
		"anemic":
			if a:
				p.rest_until = t.day + 3
				_accept(p)
				text = "%s는 사흘 동안 헌혈을 쉽니다." % p.name
			else:
				t.food = maxi(t.food - 1, 0)
				book.add_fear(p, 3)
				_reject(p)
				text = "\"피가 모자라면 더 먹어라.\" 세바스가 빵 한 조각을 쥐여 보냈습니다."
		"dwarf_table":
			if a and t.wood >= 5:
				t.wood -= 5
				dwarf_table = true
				_accept(p)
				text = "식당 구석에 드워프 식탁을 놓았습니다. (나무 5) 수프가 다시 넘어간다고 합니다."
			else:
				for other in book.people:
					if other.race == "dwarf":
						book.add_memory(other, "dwarf_soup", -3, 3)
				_reject(p)
				text = "\"수프는 수프다.\" 드워프들이 수염을 쓰다듬으며 불만을 삼켰습니다."
		"fight":
			if a:
				book.move_home(p)
				_accept(p)
				text = "%s를 다른 집으로 옮겼습니다. 코피가 줄겠지요." % p.name
			else:
				book.add_fear(p, 4)
				for rid: int in p.rivals:
					var other: Dictionary = book.by_id(rid)
					if not other.is_empty():
						book.add_fear(other, 4)
				_reject(p)
				text = "앙숙 둘을 교수대 앞에 세워 두셨습니다. 둘 다 갑자기 사이가 좋아졌습니다."
		"worshipper":
			if a:
				p.ghoul_candidate = true
				_accept(p)
				text = "%s를 다음 보름 구울 후보에 올렸습니다. 기뻐서 울었다고 합니다." % p.name
			else:
				p.donate = "priority"
				book.add_memory(p, "petition_yes", 3)
				text = "\"넌 피 주머니로 충분해.\" %s는 이것도 칭찬으로 들었습니다." % p.name
		"prisoner_friend":
			if a and not prisoners.is_empty():
				var freed: Dictionary = prisoners.pop_front()
				var person: Dictionary = book.add(book.make("prisoner"))
				person.name = String(freed.name).get_slice(" ", 1)
				_accept(p)
				text = "감옥의 %s를 풀어 영지민으로 삼았습니다." % freed.name
			else:
				book.add_fear(p, 5)
				_reject(p)
				text = "%s에게 감옥 구경을 시켜 주었습니다. 친구 얘기는 다시 안 꺼낼 겁니다." % p.name
		"rare_blood":
			if a:
				book.add_fear(p, 10)
				text = "\"네 피가 맛있어서다.\" %s는 그 말을 듣고 한동안 말이 없었습니다." % p.name
			else:
				t.gold -= mini(10, t.gold)
				book.add_memory(p, "petition_yes", 5)
				text = "%s에게 금화 10을 주었습니다. 다음 헌혈 날까지는 행복할 겁니다." % p.name
		"pious":
			if a:
				book.add_memory(p, "petition_yes", 10)
				text = "%s에게 마늘을 허락했습니다. 그 집 근처는 피해 다니셔야겠습니다." % p.name
			else:
				book.add_fear(p, 3)
				_reject(p)
				text = "마늘은 금지입니다. %s는 몰래 한 쪽을 베개 밑에 넣었다는 소문입니다." % p.name
		"migrant":
			if a:
				var room: int = 2  # 집이 없어도 옴 → 노숙 (C-020)
				for person in book.add_new(maxi(room, 0), "migrant"):
					person.family.append(p.id)
					p.family.append(person.id)
				_accept(p)
				text = "%s의 가족 %d명이 왔습니다.%s" % [p.name, maxi(room, 0), "" if room >= 2 else " (살 곳이 모자라 나머지는 돌아갔습니다)"]
			else:
				_reject(p)
				text = "%s의 가족은 오지 못합니다." % p.name
		"woodcutter":
			if a:
				for key in t.gather_zones.duplicate():
					if t.map.tile(Vector2i(int(key.get_slice(",", 0)), int(key.get_slice(",", 1)))) == "F":
						t.gather_zones.erase(key)
						break
				book.add_memory(p, "petition_yes", 5)
				text = "숲 채집 구역 한 곳을 쉬게 했습니다. %s가 나무에게 무언가 속삭였다고 합니다." % p.name
			else:
				_reject(p)
				text = "\"내년은 네 걱정이 아니다.\" 맞는 말이었습니다."
	return _note(text)


func _accept(p: Dictionary) -> void:
	_book().add_memory(p, "petition_yes")
	_book().write_log(p, "petition_yes")


func _reject(p: Dictionary) -> void:
	_book().add_memory(p, "stubborn_no" if p.traits.has("stubborn") else "petition_no")
	_book().write_log(p, "petition_no")


func _note(text: String) -> String:
	lines.append("알현: " + text)
	return text


## 상태창 "알현에 부르기" (하루 1명): praise 기분 +5 / warn 공포 +5
func summon(resident_id: int, praise: bool) -> String:
	var t: TerritoryLogic = _terr()
	var p: Dictionary = _book().by_id(resident_id)
	if p.is_empty() or summon_day == t.day:
		return "오늘은 이미 불렀습니다." if not p.is_empty() else ""
	summon_day = t.day
	if praise:
		_book().add_memory(p, "praised")
		_book().write_log(p, "praised")
		return _note("%s를 불러 칭찬하셨습니다. (기분 +5)" % p.name)
	_book().add_fear(p, 5)
	_book().write_log(p, "warned")
	return _note("%s를 불러 경고하셨습니다. (공포 +5)" % p.name)


# ── 장날 (merchant.md) ────────────────────────────────

func is_market_day() -> bool:
	return _rules().market_days.has(_terr().day)


## 흥정 배율: 핀치가 영지에 있으면 −15%, 영지 공포 60↑ −20%
func price_mult() -> float:
	var t: TerritoryLogic = _terr()
	var r: TerritoryRules = _rules()
	var mult: float = 1.0
	if t.companions.has("tax_officer"):
		mult *= 1.0 - r.haggle_finch
	if t.fear >= r.haggle_fear_threshold:
		mult *= 1.0 - r.haggle_fear
	return mult


func price_of(entry: Dictionary) -> int:
	return ceili(entry.price * price_mult())


## 장날 새벽: 물건 늘어놓기 (그날만)
func open_market() -> Array[Dictionary]:
	var t: TerritoryLogic = _terr()
	var r: TerritoryRules = _rules()
	if not is_market_day() or market_day == t.day:
		return market
	market_day = t.day
	market.clear()
	var rng: RandomNumberGenerator = t.rng
	# 장비 2개: 그 단계 무기 (+1등급) 또는 고급·희귀 장신구
	var gear: Array[EquipmentData] = []
	for file_name in DirAccess.get_files_at("res://data/equipment/"):
		var path: String = "res://data/equipment/" + file_name.trim_suffix(".remap")
		if path.ends_with(".tres"):
			var data: EquipmentData = load(path)
			var accessory: bool = data.slot == EquipmentData.Slot.ACCESSORY and data.source == "chest" and data.grade <= BattleTypes.Grade.RARE
			if accessory or (data.source == "smithy" and data.tier == t.stage and data.slot == EquipmentData.Slot.WEAPON):
				gear.append(data)
	gear.sort_custom(func(a: EquipmentData, b: EquipmentData) -> bool: return a.id < b.id)
	for k in mini(2, gear.size()):
		var data: EquipmentData = gear.pop_at(rng.randi_range(0, gear.size() - 1))
		var grade: int = data.grade if data.slot == EquipmentData.Slot.ACCESSORY else mini(data.grade + 1, BattleTypes.Grade.RARE)
		market.append({"kind": "gear", "id": data.id, "amount": 1, "grade": grade, "price": rng.randi_range(r.market_gear_price.x, r.market_gear_price.y), "sold": false})
	for bundle: Dictionary in r.market_bundles:
		market.append({"kind": "bundle", "id": bundle.key, "amount": int(bundle.amount), "price": int(bundle.price), "sold": false})
	var night_item: String = r.market_night_items[rng.randi_range(0, r.market_night_items.size() - 1)]
	market.append({"kind": "item", "id": night_item, "amount": 2, "price": rng.randi_range(40, 60), "sold": false})
	var races: Array[String] = []
	for race: String in r.slave_stage:
		if int(r.slave_stage[race]) <= t.stage:
			races.append(race)
	for k in rng.randi_range(1, 2):
		var race: String = races[rng.randi_range(0, races.size() - 1)]
		market.append({"kind": "slave", "id": race, "amount": 1, "price": int(r.slave_prices[race]), "sold": false})
	lines.append("상인 행렬이 영주 집 앞에 진을 쳤습니다. 해 질 녘에 떠난답니다.")
	return market


## 사기. 결과 문장
func buy(index: int) -> String:
	var t: TerritoryLogic = _terr()
	if index < 0 or index >= market.size() or market[index].sold:
		return "이미 팔렸습니다."
	var entry: Dictionary = market[index]
	var price: int = price_of(entry)
	if t.gold < price:
		return "금화가 모자랍니다 (%d)." % price
	t.gold -= price
	entry.sold = true
	match String(entry.kind):
		"gear":
			bought_gear.append({"id": entry.id, "grade": entry.grade})
			return _note_market("%s를 금화 %d에 샀습니다." % [(load("res://data/equipment/%s.tres" % entry.id) as EquipmentData).display_name, price])
		"bundle", "item":
			t.gain(entry.id, entry.amount)
			return _note_market("%s %d를 금화 %d에 샀습니다." % [TerritoryLogic.resource_name(entry.id), entry.amount, price])
		"slave":
			var p: Dictionary = _book().make("slave", entry.id)
			var sure: Array = ResidentBook.RACE_SKILLS.get(entry.id, ["wood"])
			p.skills[sure[0]] = maxi(int(p.skills.get(sure[0], 0)), 2)
			p.ghoul_candidate = true
			_book().add(p)
			return _note_market("노예 %s (%s)를 금화 %d에 샀습니다. 이제 영지민입니다." % [p.name, _book().table.races.get(entry.id, entry.id), price])
	return ""


## 팔 수 있는 것: 귀중품 (정가 +20%), 남는 밤 재료 (정가 50%). [{id, count, price}]
func sellables() -> Array[Dictionary]:
	var t: TerritoryLogic = _terr()
	var list: Array[Dictionary] = []
	for key: String in t.items:
		var path: String = "res://data/items/%s.tres" % key
		if t.items[key] <= 0 or not ResourceLoader.exists(path):
			continue
		var item: ItemData = load(path)
		if item.price <= 0:
			continue
		if item.kind == ItemData.Kind.VALUABLE:
			list.append({"id": key, "count": t.items[key], "price": ceili(item.price * _rules().valuable_sell_mult)})
		elif item.kind == ItemData.Kind.MATERIAL:
			list.append({"id": key, "count": t.items[key], "price": maxi(floori(item.price * _rules().material_sell_mult), 1)})
	return list


func sell_item(id: String) -> String:
	var t: TerritoryLogic = _terr()
	for entry in sellables():
		if entry.id == id:
			t.items[id] -= 1
			if t.items[id] <= 0:
				t.items.erase(id)
			t.gold += entry.price
			return _note_market("%s를 금화 %d에 팔았습니다." % [TerritoryLogic.resource_name(id), entry.price])
	return "팔 수 없습니다."


func _note_market(text: String) -> String:
	lines.append("장터: " + text)
	return text


# ── 피의 서약: 구울 (thralls.md 2~4장) ─────────────────

## C-022: 피의 서약 꺼 둠 (영지의 뱀파이어는 영주 하나 · 구울 · 혈족 없음). 다시 켤 때: return _terr().is_full_moon()
func is_oath_day() -> bool:
	return false


func ghoul_cap() -> int:
	return _rules().ghouls_per_stage * _terr().stage + _rules().ghoul_pen_cap * _terr().count_on("ghoul_pen")


# ── 성 안 시설 (심문실, C-011) ─────────────────────────

## 지은 성 안 시설: id → 다 지어지는 날
var parts: Dictionary = {}
## 끌고 온 시체 (C-013): {id, enemy, name}. 썩지 않음. 피 짜내기 또는 보름 의식 구울 후보
var corpses: Array[Dictionary] = []
## 급식소의 비밀: 물어본 날 (그날 아침 답을 기다림) · 답한 날
var soup_day: int = -1
var soup_answered: int = -1
## 처형한 사람이 교수대에 매달려 있는 마지막 날 (그림만)
var hanged_until: int = -1


func has_part(id: String) -> bool:
	return parts.has(id) and _terr().day >= int(parts[id])


func part_block_reason(id: String) -> String:
	var t: TerritoryLogic = _terr()
	var data: BuildingData = TerritoryLogic.building_data(id)
	if parts.has(id):
		return "이미 있음" if has_part(id) else "짓는 중 (%d일 완성)" % int(parts[id])
	if data.unlock_stage > t.stage:
		return "영지 %d단계부터" % data.unlock_stage
	if not t.can_pay(data.cost()):
		return "비용 부족 (%s)" % TerritoryLogic.cost_text(data.cost())
	return ""


## 성 안 시설 짓기: 비용은 바로 (성 지하 창고에서 꺼냄), 다음 날 아침부터
func build_part(id: String) -> String:
	var reason: String = part_block_reason(id)
	if reason != "":
		return reason
	var data: BuildingData = TerritoryLogic.building_data(id)
	_terr().pay(data.cost())
	parts[id] = _terr().day + 1
	var text: String = "%s 공사를 시작했습니다. %d일 아침에 문을 엽니다." % [data.display_name, int(parts[id])]
	lines.append(text)
	return text


## 설득 확률: 기본 + 공포 + 심문실 +20% + (교회 포로) 핏빛 예배당 +30%
func persuade_chance(p: Dictionary) -> float:
	var r: TerritoryRules = _rules()
	var chance: float = r.persuade_base + _terr().fear * r.persuade_per_fear
	if has_part("interrogation_room"):
		chance += r.interrogation_persuade
	if ["priest", "silver_monk"].has(p.enemy) and _terr().count_on("blood_chapel") > 0:
		chance += r.chapel_persuade
	return minf(chance, 1.0)


## 구울 후보: 포로 전원 + 노예 출신·충성 60↑·공포 70↑·후보에 오른 영지민 중 3명 (그날 고정). [{kind: prisoner·resident, id, name, note}]
func ghoul_candidates(all: bool = false) -> Array[Dictionary]:
	var t: TerritoryLogic = _terr()
	var r: TerritoryRules = _rules()
	var book: ResidentBook = _book()
	var list: Array[Dictionary] = []
	for p in prisoners:
		list.append({"kind": "prisoner", "id": p.id, "name": p.name, "note": "지하 감옥 포로"})
	for c in corpses:
		list.append({"kind": "corpse", "id": c.id, "name": c.name, "note": "끌고 온 시체"})
	var residents: Array[Dictionary] = []
	for p in book.people:
		var note: String = ""
		if p.origin == "slave":
			note = "노예 출신"
		elif p.ghoul_candidate:
			note = "스스로 원함" if p.traits.has("worshipper") else "후보에 오름"
		elif p.loyalty >= r.ghoul_loyalty:
			note = "충성 %d" % p.loyalty
		elif book.fear_of(p) >= r.ghoul_fear:
			note = "공포 %d" % book.fear_of(p)
		if note != "" or all:
			residents.append({"kind": "resident", "id": p.id, "name": p.name, "note": note if note != "" else "직접 고름"})
	if not all and residents.size() > r.oath_candidates:
		var rng := RandomNumberGenerator.new()
		rng.seed = t.day * 7919 + 13  # 같은 날엔 같은 후보
		while residents.size() > r.oath_candidates:
			residents.remove_at(rng.randi_range(0, residents.size() - 1))
	list.append_array(residents)
	return list


func ghoul_block_reason() -> String:
	var t: TerritoryLogic = _terr()
	if not is_oath_day():
		return "보름 새벽에만"
	if oath_day == t.day and oath_kind == "kin":
		return "이번 보름엔 혈족을 만들었음"
	if oath_day == t.day and oath_count >= _rules().oath_ghoul_max:
		return "한 번에 구울 %d명까지" % _rules().oath_ghoul_max
	if _book().ghouls.size() >= ghoul_cap():
		return "구울은 영지 단계 × %d명까지" % _rules().ghouls_per_stage
	if t.blood < _rules().ghoul_cost:
		return "피 %d 필요" % _rules().ghoul_cost
	return ""


## 구울 만들기 (kind: prisoner · resident). 결과 문장
func make_ghoul(kind: String, id: int) -> String:
	var reason: String = ghoul_block_reason()
	if reason != "":
		return reason
	var t: TerritoryLogic = _terr()
	var book: ResidentBook = _book()
	var name: String = ""
	var former: String = ""
	if kind == "corpse":
		var c: Dictionary = corpse_by_id(id)
		if c.is_empty():
			return "시체가 없음"
		corpses.erase(c)
		name = "이름 없는 " + String(c.name)
		former = "예전엔 %s였다. 끌려왔을 땐 이미 죽어 있었다" % c.name
	elif kind == "prisoner":
		var p: Dictionary = prisoner_by_id(id)
		if p.is_empty():
			return "포로가 없음"
		prisoners.erase(p)
		name = String(p.name).get_slice(" ", 1)
		former = "예전엔 %s였다" % String(p.name).get_slice(" ", 0)
	else:
		var p: Dictionary = book.by_id(id)
		if p.is_empty():
			return "영지민이 없음"
		name = p.name
		former = "예전엔 %s 영지민이었다" % book.table.origins.get(p.origin, "")
		for fid: int in p.family + p.friends:
			var other: Dictionary = book.by_id(fid)
			if not other.is_empty():
				book.add_memory(other, "family_ghoul")
		book.remove(p)
		book.add_fear_all(2)
	t.blood -= _rules().ghoul_cost
	book.add_ghoul(name, former)
	if oath_day != t.day:
		oath_count = 0
	oath_day = t.day
	oath_kind = "ghoul"
	oath_count += 1
	return _note_oath("%s 영주님의 피를 마시고 구울이 되었습니다. (피 −%d%s) 구울들은 불평하지 않습니다. 말을 못 하니까요." % [
		BattleTypes.josa(name, "이", "가"), _rules().ghoul_cost, ", 영지민 공포 +2" if kind == "resident" else ""])


## 혈족 의식을 기록 (동료 쪽은 RunState.make_kin)
func record_kin() -> void:
	oath_day = _terr().day
	oath_kind = "kin"
	oath_count = 1
	_book().add_fear_all(3)


func _note_oath(text: String) -> String:
	lines.append("피의 서약: " + text)
	return text


# ── 저장 ──────────────────────────────────────────────

func to_dict() -> Dictionary:
	return {"prisoners": prisoners.duplicate(true), "intel": intel, "rival_tension": rival_tension, "church_ransomed": church_ransomed,
		"dwarf_table": dwarf_table, "petitions": petitions.duplicate(true), "petitions_day": petitions_day, "summon_day": summon_day,
		"market": market.duplicate(true), "market_day": market_day, "bought_gear": bought_gear.duplicate(true),
		"oath_kind": oath_kind, "oath_count": oath_count, "oath_day": oath_day, "lines": lines.duplicate(), "next_id": next_id,
		"parts": parts.duplicate(), "corpses": corpses.duplicate(true), "soup_day": soup_day, "soup_answered": soup_answered, "hanged_until": hanged_until}


func load_dict(d: Dictionary) -> void:
	prisoners.clear()
	for p: Dictionary in d.get("prisoners", []):
		prisoners.append({"id": int(p.id), "name": String(p.name), "enemy": String(p.enemy), "health": int(p.health),
			"interrogations": int(p.interrogations), "acted_day": int(p.acted_day), "escape_mult": float(p.get("escape_mult", 1.0))})
	intel = int(d.get("intel", 0))
	corpses.clear()
	for c: Dictionary in d.get("corpses", []):
		corpses.append({"id": int(c.id), "enemy": String(c.enemy), "name": String(c.name)})
	soup_day = int(d.get("soup_day", -1))
	soup_answered = int(d.get("soup_answered", -1))
	hanged_until = int(d.get("hanged_until", -1))
	parts.clear()
	var saved_parts: Dictionary = d.get("parts", {})
	for id: String in saved_parts:
		parts[id] = int(saved_parts[id])
	rival_tension = int(d.get("rival_tension", 0))
	church_ransomed = int(d.get("church_ransomed", 0))
	dwarf_table = bool(d.get("dwarf_table", false))
	petitions.clear()
	for e: Dictionary in d.get("petitions", []):
		petitions.append({"petition": String(e.petition), "resident": int(e.resident)})
	petitions_day = int(d.get("petitions_day", -1))
	summon_day = int(d.get("summon_day", -1))
	market.clear()
	for e: Dictionary in d.get("market", []):
		market.append({"kind": String(e.kind), "id": String(e.id), "amount": int(e.amount), "grade": int(e.get("grade", 0)),
			"price": int(e.price), "sold": bool(e.sold)})
	market_day = int(d.get("market_day", -1))
	bought_gear.clear()
	for g: Dictionary in d.get("bought_gear", []):
		bought_gear.append({"id": String(g.id), "grade": int(g.grade)})
	oath_kind = String(d.get("oath_kind", ""))
	oath_count = int(d.get("oath_count", 0))
	oath_day = int(d.get("oath_day", -1))
	lines.clear()
	for line in d.get("lines", []):
		lines.append(String(line))
	next_id = int(d.get("next_id", 1))


# ── 시체 · 급식소의 비밀 (C-013) ──────────────────────────

func corpse_by_id(id: int) -> Dictionary:
	for c: Dictionary in corpses:
		if c.id == id:
			return c
	return {}


## 필드에서 끌고 온 시체 (적 id 목록) → 지하 감옥. 성 근처 영지민 공포 +N / 구
func receive_corpses(enemy_ids: Array[String]) -> void:
	if enemy_ids.is_empty():
		return
	var r: TerritoryRules = _rules()
	for enemy_id: String in enemy_ids:
		var path: String = "res://data/enemies/%s.tres" % enemy_id
		var enemy_name: String = (load(path) as UnitData).display_name if ResourceLoader.exists(path) else enemy_id
		corpses.append({"id": next_id, "enemy": enemy_id, "name": enemy_name})
		next_id += 1
	var near: Array[Dictionary] = near_castle_people()
	for p in near:
		_book().add_fear(p, r.corpse_fear * enemy_ids.size())
	lines.append("영주님이 시체 %d구를 끌고 오셨습니다. 지하 감옥에 눕혀 두었습니다. 성 근처 영지민 %d명이 밤새 문을 걸어 잠갔습니다. (공포 +%d)" %
		[enemy_ids.size(), near.size(), r.corpse_fear * enemy_ids.size()])


## 성 근처에 사는 영지민 (성 움막 · 성문에서 corpse_fear_radius 칸 안 집)
func near_castle_people() -> Array[Dictionary]:
	var t: TerritoryLogic = _terr()
	var gate := Vector2(t.logistics.door(Logistics.CASTLE))
	return _book().people.filter(func(p: Dictionary) -> bool:
		return int(p.home) == 0 or Vector2(t.logistics.door(int(p.home))).distance_to(gate) <= _rules().corpse_fear_radius)


## 시체 1구 → 피 (피 짜내기). 결과 문장
func render_corpse(id: int) -> String:
	var c: Dictionary = corpse_by_id(id)
	if c.is_empty():
		return "시체가 없음"
	corpses.erase(c)
	var before: int = _terr().blood
	_terr().gain("blood", _rules().corpse_blood)
	var got: int = _terr().blood - before
	var text: String = "%s 시체에서 피를 짜냈습니다. (피 +%d) 마지막 한 방울까지. 낭비는 죄입니다." % [c.name, got]
	lines.append(text)
	return text


## 아침 06:00: 음식이 오늘 먹을 만큼 없으면 세바스가 묻는다 (하루 한 번)
func check_soup() -> void:
	var t: TerritoryLogic = _terr()
	if soup_answered != t.day and t.food < t.food_need() and not _book().people.is_empty():
		soup_day = t.day


## 지금 답을 기다리는가
func soup_pending() -> bool:
	return soup_day == _terr().day and soup_answered != _terr().day


## 급식소의 비밀에 답함: yes → 식량 +N, 아는 영지민(급식소 주인 + 무작위) 공포 +N · 기분 −15. 결과 문장
func answer_soup(yes: bool) -> String:
	var t: TerritoryLogic = _terr()
	var r: TerritoryRules = _rules()
	soup_answered = t.day
	if not yes:
		var no_text: String = "세바스: \"그럼 오늘은 다들 허리띠를 졸라매겠군요.\" (음식이 모자랍니다)"
		lines.append(no_text)
		return no_text
	t.kitchen.add_dish(t.kitchen.dish_home(), "soup", r.soup_food)  # 수상한 국 N인분 (C-024)
	var rng := RandomNumberGenerator.new()
	rng.seed = t.day * 4241 + 7
	var knowers: Array[Dictionary] = []
	for p in _book().people:
		var cook: bool = p.job == "owner" and int(p.work) != 0 and String(t.by_uid(int(p.work)).get("id", "")) == "canteen"
		if cook or rng.randf() < r.soup_know_chance:
			knowers.append(p)
			_book().add_fear(p, r.soup_fear)
			_book().add_memory(p, "soup_secret")
			_book().write_log(p, "soup_secret")
	var text: String = "오늘 아침 국에서 손가락이 나왔다. 아무도 묻지 않았다. (수상한 국 +%d인분, 알아챈 영지민 %d명 공포 +%d · 기분 %d)" % [
		r.soup_food, knowers.size(), r.soup_fear, int(r.mood_values.get("soup_secret", -15))]
	lines.append(text)
	return text
