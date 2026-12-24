class_name CastleLogic
extends RefCounted
## 성의 일 (buildings.md 3장): 지하 감옥(dungeon.md) · 알현(audience.md) · 흥정 배율 (상점은 ShopLogic, merchant.md) · 피의 서약 구울(thralls.md) · 뱀파이어 식사(resources.md 2-3).
## TerritoryLogic이 들고 있고, 화면을 모른다. 동료(혈족)·장비처럼 런이 가진 것은 RunState가 이어서 처리한다.

const PETITION_PATH: String = "res://data/territory/petitions.tres"
const PRISONER_ACTIONS: Dictionary = {"interrogate": "심문", "donate": "헌혈", "ransom": "몸값", "persuade": "설득", "keep": "보관",
	"sell": "팔기", "memory": "기억 마시기", "execute": "처형"}
## 기억을 마신 포로의 적 종류 (C-126, 런이 피의 도감으로 가져가고 비움)
var memory_drunk: Array[String] = []

## 포로: [{id, name, enemy, health, interrogations, acted_day, escape_mult}]
var prisoners: Array[Dictionary] = []
## 다음 밤 지도에 알려 줄 정보 수 (심문, 런이 필드 시작 때 씀)
var intel: int = 0
## 라이벌 긴장도 (rivals.md, 탈옥 +5) — 라이벌 구현 전까지 기록만
var rival_tension: int = 0
## 교회 포로를 돌려보낸 수 (다음 침략 수비대 +1, field-map-02.md) — 기록만
var church_ransomed: int = 0
## 돌려보낸 드워프 포로 (C-053 ⑥: 드워프의 분노 −20씩, RunState가 가져가고 0으로)
var dwarf_returned: int = 0
## 드워프 식탁 (알현 3번)
var dwarf_table: bool = false
## 오늘 새벽 청원: [{petition, resident id}]
var petitions: Array[Dictionary] = []
var petitions_day: int = -1
## 상태창 "알현에 부르기"를 쓴 날 (하루 1명)
var summon_day: int = -1



## 상점에서 산 장비 (런이 가져감): [{id, grade}]
var bought_gear: Array[Dictionary] = []
## 피의 서약: 이번 서약의 밤에 한 것 ("" · "ghoul" · "kin")과 만든 구울 수, 그날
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

## 하루 피: 영주 (단계별 3 · 5 · 10) + 혈족 5 × n + 구울 1 × n
func meal_cost(kin_count: int) -> int:
	var r: TerritoryRules = _rules()
	return _terr().lord_meal() + r.meal_kin * kin_count + ghoul_meal(_book().ghouls.size())


## 구울 n명 식사 피 (구울 우리가 있으면 0.5씩, 올림, C-011)
func ghoul_meal(n: int) -> int:
	var r: TerritoryRules = _rules()
	return ceili(n * r.meal_ghoul * (r.ghoul_pen_meal if _terr().count_on("ghoul_pen") > 0 else 1.0) - 0.0001)


## 해 질 녘 식사: 영주 → 혈족 → 구울 순으로 먹고, 모자라면 굶주림. {lord_fed, kin_fed, ghouls_fed, eaten}
func vampire_meal(kin_count: int) -> Dictionary:
	var t: TerritoryLogic = _terr()
	var r: TerritoryRules = _rules()
	var result: Dictionary = {"lord_fed": false, "kin_fed": 0, "ghouls_fed": 0, "eaten": 0}
	var lord_cost: int = t.lord_meal()
	if t.blood >= lord_cost:
		t.blood -= lord_cost
		result.eaten += lord_cost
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
	return "%s 지하 감옥에 가뒀습니다." % BattleTypes.josa(String(p.name), "을", "를")


## 장인 포로 (C-054): 밤에서 데려옴. 정체는 「?」 → 설득하거나 하루 지나면 공개. 감옥이 꽉 차도 들어옴 (장인은 귀함)
func add_artisan_prisoner(kind: String) -> String:
	var t: TerritoryLogic = _terr()
	var p: Dictionary = {"id": next_id, "name": "낯선 손님 「?」", "enemy": "artisan", "artisan": kind, "reveal_day": t.day + 1,
		"health": 100, "interrogations": 0, "acted_day": -1, "escape_mult": 1.0}
	next_id += 1
	prisoners.append(p)
	return "솜씨 좋아 보이는 낯선 손님을 지하 감옥에 모셨습니다. 무엇을 하던 사람인지는 내일이면 알 수 있겠지요. (장인 「?」)"


## 새벽 (start_day): 하루 지난 장인 포로의 정체 공개
func reveal_artisans() -> Array[String]:
	var lines_out: Array[String] = []
	for p in prisoners:
		if String(p.get("artisan", "")) != "" and String(p.name).ends_with("「?」") and _terr().day >= int(p.get("reveal_day", 0)):
			p.name = String(_rules().artisans.get(p.artisan, ["장인"])[0])
			lines_out.append("지하 감옥의 낯선 손님은 %s. 설득하면 %s에서 「명품」을 만듭니다." % [BattleTypes.josa(String(p.name), "이었습니다", "였습니다"), TerritoryLogic.building_data(String(_rules().artisans[p.artisan][1])).display_name])
	return lines_out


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
		"memory":  # 피의 기억 (C-126): 피가 없는 적 (해골 · 골렘 · 망령 · 포탑)은 기억이 없음
			var path: String = "res://data/enemies/%s.tres" % String(p.enemy)
			if String(p.get("artisan", "")) != "" or not ResourceLoader.exists(path) or (load(path) as UnitData).memory_skill == "none":
				return "기억을 남길 피가 없음"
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
			t.add_scale(-r.scale_interrogate, "심문")  # 감옥 심문 저울 −2 (C-157)
			text = "%s 숲의 비밀 하나를 불었습니다. 다음 밤 지도에 표시됩니다. 피를 조금 덜 뽑아 주겠다고 했지요. 약속은 지켰습니다. 조금." % BattleTypes.josa(String(p.name), "이", "가")
		"donate":
			var donated: int = r.prisoner_donate_blood_by_stage[clampi(t.stage - 1, 0, r.prisoner_donate_blood_by_stage.size() - 1)]
			t.gain("blood", donated)
			p.health -= r.prisoner_donate_health
			text = "%s에게서 피 %d를 짜냈습니다. (건강 %d)" % [p.name, donated, maxi(p.health, 0)]
			if p.health <= 0:
				prisoners.erase(p)
				t.add_scale(-r.scale_prisoner_died, "포로 죽음")
				text += " …더는 짤 것이 없었습니다."
		"ransom":
			var gold: int = int(r.ransom[p.enemy])
			t.wages.tag("other", "몸값")
			t.gold += gold
			if ["priest", "silver_monk"].has(p.enemy):
				church_ransomed += 1
			prisoners.erase(p)
			text = "%s 몸값 금화 %d에 돌려보냈습니다." % [BattleTypes.josa(String(p.name), "을", "를"), gold]
			if String(p.enemy).begins_with("dwarf"):
				dwarf_returned += 1
				text += " 드워프들이 조금 누그러졌습니다. (북 영지 분노 −20)"
		"persuade":
			var chance: float = persuade_chance(p)
			if t.rng.randf() < chance and String(p.get("artisan", "")) != "":  # 장인 (C-054): 정체 공개 · 그 솜씨 ★5 (C-258)
				prisoners.erase(p)
				var info: Array = r.artisans.get(p.artisan, ["장인", "", "smith"])
				var made: Dictionary = _book().make("prisoner", "dwarf" if p.artisan == "forge_master" else ("werewolf" if p.artisan == "were_hunter" else "human"))
				made.skills = {String(info[2]): r.artisan_skill}
				made.artisan = String(p.artisan)
				made.grade = "artisan"
				made.loyalty = 40
				var artisan_person: Dictionary = _book().add(made)
				text = "%s 설득했습니다. 이제 영지민 %s · %s입니다. %s에 앉히면 「명품」. (확률 %d%%)" % [BattleTypes.josa(String(info[0]), "을", "를"), artisan_person.name, String(info[0]), TerritoryLogic.building_data(String(info[1])).display_name, roundi(chance * 100)]
			elif t.rng.randf() < chance:
				prisoners.erase(p)
				var person: Dictionary = _book().add(_book().make("prisoner"))
				person.name = p.name.get_slice(" ", 1)
				text = "%s 설득당했습니다. 이제 영지민 %s입니다. (확률 %d%%)" % [BattleTypes.josa(String(p.name), "이", "가"), person.name, roundi(chance * 100)]
				var roll: float = t.rng.randf()  # 설득한 포로 중 감독 ★1 · 모험가 ★2감 (C-099 3장): 다음 아침 성에
				if roll < r.persuade_sup_chance:
					t.arrivals.append({"type": "sup", "star": 1, "why": "설득한 포로"})
					text += " 쓸 만한 눈썰미가 있어 감독으로 쓸 수 있겠습니다 (내일 아침)."
				elif roll < r.persuade_sup_chance + r.persuade_hunter_chance:
					if RunState.named_only():  # 밤 동료는 이름 있는 다섯뿐 (C-203 4-6): 동료 몫은 감독관으로
						t.arrivals.append({"type": "sup", "star": 1, "why": "설득한 포로"})
						text += " 쓸 만한 눈썰미가 있어 감독으로 쓸 수 있겠습니다 (내일 아침)."
					else:
						t.arrivals.append({"type": "hunter", "star": 2, "why": "설득한 포로"})
						text += " 칼을 다룰 줄 알아 동료로 쓸 수 있겠습니다 (내일 아침)."
			else:
				p.escape_mult = 2.0
				text = "%s 침을 뱉었습니다. 오늘 밤 탈옥을 조심해야겠습니다. (확률 %d%%)" % [BattleTypes.josa(String(p.name), "은", "는"), roundi(chance * 100)]
		"keep":
			text = "%s 그냥 둡니다. 다음 서약의 밤 구울 후보입니다." % BattleTypes.josa(String(p.name), "은", "는")
		"sell":
			var price: int = int(r.prisoner_sale.get(p.enemy, 20))
			t.wages.tag("sale", "포로")
			t.gold += price
			prisoners.erase(p)
			text = "떠돌이 상인이 %s 금화 %d에 사 갔습니다. 무엇에 쓰는지는 묻지 않았습니다." % [BattleTypes.josa(String(p.name), "을", "를"), price]
		"memory":  # 피의 기억 (C-126): 포로가 사라지고 그 종류 기억을 얻음
			memory_drunk.append(String(p.enemy))
			prisoners.erase(p)
			text = "%s의 피를 마지막 한 방울까지 마셨습니다. 그의 기억이 영주님 안에 남습니다. (피의 도감)" % p.name
		"execute":
			t.gain("blood", r.execute_blood + (r.interrogation_execute_blood if has_part("interrogation_room") else 0) + (r.artisan_blood if String(p.get("artisan", "")) != "" else 0))
			t.add_scale(-r.scale_execute, "처형")  # 처형 저울 −10 (C-157)
			t.secret.add(r.suspicion_execution, "처형")  # 처형 의심 +10 (C-020 ⑧)
			for person in _book().people:
				_book().add_memory(person, "execution_seen", -2, 2)
			prisoners.erase(p)
			faith_loyalty_change = r.faith_execute_loyalty
			text = "영주님이 %s의 피를 직접 드셨습니다. (피 +%d, 저울 −%d)" % [p.name, r.execute_blood, r.scale_execute]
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
				t.add_scale(-r.scale_prisoner_died, "포로 죽음")
				report.append("포로 %s 굶어 죽었습니다. 영지민들이 수군댑니다. (저울 −%d)" % [BattleTypes.josa(String(p.name), "이", "가"), r.scale_prisoner_died])
				continue
		var chance: float = (r.escape_chance_guarded if guarded else r.escape_chance) * p.escape_mult
		p.escape_mult = 1.0
		if t.rng.randf() < chance:
			prisoners.erase(p)
			rival_tension += 5
			report.append("포로 %s 탈옥했습니다! 어딘가에 우리 이야기를 하겠지요. (라이벌 긴장도 +5)" % BattleTypes.josa(String(p.name), "이", "가"))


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
		"terrified":  # 통치 저울 공포의 길 이하 (C-157: 개인 공포 70↑ 대신, 임시)
			return t.secret.scale_stage() <= -2
		"family_donated":
			return p.family.any(func(fid: int) -> bool: return book.by_id(fid).get("donations", 0) >= 3)
		"anemic":
			return p.blood_vol <= t.rules.severe_anemia_threshold
		"fight":
			return p.memories.any(func(m: Dictionary) -> bool: return m.key == "fight")
		"prisoner_friend":
			return p.origin == "prisoner" and not prisoners.is_empty()
		"rare_blood":
			return p.taste == "rare" and p.donations > 0
		"pious":
			return p.traits.has("pious")
		"migrant":
			return p.origin == "migrant"
		"woodcutter":
			return p.skills.get("wood", 0) > 0 and t.buildings.any(func(b: Dictionary) -> bool: return b.id == "lumber_yard" and b.days_left == 0)
	return false


## 새벽 청원 1~2명 (1일부터). 기분 40↓·수다쟁이가 먼저, 같은 영지민은 5일에 한 번, 태도 「겁먹음」은 안 냄 (C-158)
func make_petitions() -> Array[Dictionary]:
	var t: TerritoryLogic = _terr()
	if petitions_day == t.day:
		return petitions
	petitions.clear()
	petitions_day = t.day
	if t.day < 1 or t.feature_lock() != "":  # 알현은 감찰 뒤부터 (C-020)
		return petitions
	if bool(t.secret.scale_effect("no_petitions", false)):  # 얼어붙은 마을: 청원 없음 (C-157)
		return petitions
	for p in t.wages.raise_people().slice(0, _rules().petitions_max):  # 품삯 요청 (C-186): 다른 청원을 꺼 두어도 옴 · 5일 규칙 무시 · 자리 1
		petitions.append({"petition": "raise", "resident": p.id})
	if not _rules().audience_on:  # 다른 청원은 지금 꺼 둠 (2026-12-09)
		return petitions
	var book: ResidentBook = _book()
	var pool: Array[Dictionary] = book.people.filter(func(p: Dictionary) -> bool: return t.day - p.petition_day >= _rules().petition_cooldown and book.attitude(p) != "scared" and not petitions.any(func(e: Dictionary) -> bool: return int(e.resident) == int(p.id)))  # 겁먹음은 청원 안 냄 (C-158)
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
	if String(entry.petition) == "raise":  # 품삯 요청 (C-186): 들어줌 / 거절 둘뿐
		return _note(t.wages.answer_raise(p, choice == "a"))
	if choice == "skip":
		book.add_memory(p, "dismissed")
		return _note("세바스가 %s 돌려보냈습니다. (기분 −2)" % BattleTypes.josa(String(p.name), "을", "를"))
	var a: bool = choice == "a"
	var text: String = ""
	match String(entry.petition):
		"terrified":
			if a:
				book.add_memory(p, "petition_yes", 3)
				text = "떨던 %s 돌려보냈습니다. 문을 나서자마자 주저앉았다고 합니다." % BattleTypes.josa(String(p.name), "을", "를")
			else:
				_scare(5)
				text = "%s 한참 바라보셨습니다. 그는 그날 밤 잠을 못 잤습니다." % BattleTypes.josa(String(p.name), "을", "를")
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
				_scare(5)
				t.gain("blood", 2)
				_reject(p)
				text = "\"둘 다 뽑지.\" %s 고개를 숙였습니다. (피 +2)" % BattleTypes.josa(String(p.name), "은", "는")
		"anemic":
			if a:
				p.rest_until = t.day + 3
				_accept(p)
				text = "%s 사흘 동안 헌혈을 쉽니다." % BattleTypes.josa(String(p.name), "은", "는")
			else:
				t.food = maxi(t.food - 1, 0)
				_scare(3)
				_reject(p)
				text = "\"피가 모자라면 더 먹어라.\" 세바스가 빵 한 조각을 쥐여 보냈습니다."
		"fight":
			if a:
				book.move_home(p)
				_accept(p)
				text = "%s 다른 집으로 옮겼습니다. 코피가 줄겠지요." % BattleTypes.josa(String(p.name), "을", "를")
			else:
				_scare(4)
				_reject(p)
				text = "앙숙 둘을 교수대 앞에 세워 두셨습니다. 둘 다 갑자기 사이가 좋아졌습니다."
		"prisoner_friend":
			if a and not prisoners.is_empty():
				var freed: Dictionary = prisoners.pop_front()
				t.add_scale(_rules().scale_release, "포로 풀어 줌")
				var person: Dictionary = book.add(book.make("prisoner"))
				person.name = String(freed.name).get_slice(" ", 1)
				_accept(p)
				text = "감옥의 %s 풀어 영지민으로 삼았습니다." % BattleTypes.josa(String(freed.name), "을", "를")
			else:
				_scare(5)
				_reject(p)
				text = "%s에게 감옥 구경을 시켜 주었습니다. 친구 얘기는 다시 안 꺼낼 겁니다." % p.name
		"rare_blood":
			if a:
				_scare(10)
				text = "\"네 피가 맛있어서다.\" %s 그 말을 듣고 한동안 말이 없었습니다." % BattleTypes.josa(String(p.name), "은", "는")
			else:
				t.gold -= mini(10, t.gold)
				book.add_memory(p, "petition_yes", 5)
				text = "%s에게 금화 10을 주었습니다. 다음 헌혈 날까지는 행복할 겁니다." % p.name
		"pious":
			if a:
				book.add_memory(p, "petition_yes", 10)
				text = "%s에게 마늘을 허락했습니다. 그 집 근처는 피해 다니셔야겠습니다." % p.name
			else:
				_scare(3)
				_reject(p)
				text = "마늘은 금지입니다. %s 몰래 한 쪽을 베개 밑에 넣었다는 소문입니다." % BattleTypes.josa(String(p.name), "은", "는")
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
				book.add_memory(p, "petition_yes", 5)
				text = "벌목장 도끼를 하루 쉬게 했습니다. %s 나무에게 무언가 속삭였다고 합니다." % BattleTypes.josa(String(p.name), "이", "가")
			else:
				_reject(p)
				text = "\"내년은 네 걱정이 아니다.\" 맞는 말이었습니다."
	return _note(text)


func _accept(p: Dictionary) -> void:
	_terr().add_scale(_rules().scale_petition_yes, "청원 들어줌")  # 통치 저울 + (C-157)
	_book().add_memory(p, "petition_yes")
	_book().write_log(p, "petition_yes")


## 청원 겁주기 (C-157): 옛 공포 값 그대로 저울 −
func _scare(amount: int) -> void:
	_terr().add_scale(-amount, "청원 겁주기")


func _reject(p: Dictionary) -> void:
	_book().add_memory(p, "stubborn_no" if p.traits.has("stubborn") else "petition_no")
	_book().write_log(p, "petition_no")


func _note(text: String) -> String:
	lines.append("알현: " + text)
	return text


## 상태창 "알현에 부르기" (하루 1명): praise 기분 +5 · 저울 +2 / warn 저울 −3 (C-157)
func summon(resident_id: int, praise: bool) -> String:
	var t: TerritoryLogic = _terr()
	var p: Dictionary = _book().by_id(resident_id)
	if p.is_empty() or summon_day == t.day:
		return "오늘은 이미 불렀습니다." if not p.is_empty() else ""
	summon_day = t.day
	if praise:
		_book().add_memory(p, "praised")
		_book().write_log(p, "praised")
		t.add_scale(_rules().scale_praise, "칭찬")
		return _note("%s 불러 칭찬하셨습니다. (기분 +5 · 저울 +%d)" % [BattleTypes.josa(String(p.name), "을", "를"), _rules().scale_praise])
	t.add_scale(-_rules().scale_warn, "경고")
	_book().write_log(p, "warned")
	return _note("%s 불러 경고하셨습니다. (저울 −%d)" % [BattleTypes.josa(String(p.name), "을", "를"), _rules().scale_warn])


# ── 장날 (merchant.md) ────────────────────────────────

## 장날 (C-086): 상점이 있을 때만 (상점에 금색 장날 칸 · 포로 팔기)
func is_market_day() -> bool:
	return _terr().shop.festival_today()


## 흥정 배율: 핀치가 징세소를 감독하면 −20% (C-052), 통치 저울 공포의 길 이하 −20% (C-157)
func price_mult() -> float:
	var t: TerritoryLogic = _terr()
	var r: TerritoryRules = _rules()
	var mult: float = 1.0
	if t.special_on("tax_office", "tax_officer"):
		mult *= 1.0 - r.haggle_finch
	mult *= 1.0 - float(t.secret.scale_effect("haggle", 0.0))
	if t.secret.stage() >= 1:  # 소문 이상: 장날 +10% (C-057)
		mult *= 1.0 + r.market_rumor_markup
	return mult


func price_of(entry: Dictionary) -> int:
	return ceili(entry.price * price_mult() - 0.0001)



# ── 피의 서약: 구울 (thralls.md 2~4장) ─────────────────

## C-022: 피의 서약 꺼 둠 (영지의 뱀파이어는 영주 하나 · 구울 · 혈족 없음). 다시 켤 때 서약의 밤을 언제로 할지부터 정할 것 (달 주기는 C-118에서 없앰)
func is_oath_day() -> bool:
	return false


func ghoul_cap() -> int:
	return _rules().ghouls_per_stage * _terr().stage + _rules().ghoul_pen_cap * _terr().count_on("ghoul_pen")


# ── 성 안 시설 (심문실, C-011) ─────────────────────────

## 지은 성 안 시설: id → 다 지어지는 날
var parts: Dictionary = {}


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


## 설득 확률: 기본 + 통치 저울 엄격 +10%p (C-157) + 심문실 +20% + (교회 포로) 핏빛 예배당 +30%
func persuade_chance(p: Dictionary) -> float:
	var r: TerritoryRules = _rules()
	var chance: float = r.persuade_base + float(_terr().secret.scale_effect("persuade", 0.0))
	if has_part("interrogation_room"):
		chance += r.interrogation_persuade
	if ["priest", "silver_monk"].has(p.enemy) and _terr().count_on("blood_chapel") > 0:
		chance += r.chapel_persuade
	if String(p.get("artisan", "")) != "":
		chance += r.artisan_persuade_bonus  # 장인은 설득이 쉬움 (C-054)
	return minf(chance, 1.0)


## 구울 후보: 포로 전원 + 노예 출신·충성 60↑·후보에 오른 영지민 중 3명 (그날 고정). [{kind: prisoner·resident, id, name, note}]
func ghoul_candidates(all: bool = false) -> Array[Dictionary]:
	var t: TerritoryLogic = _terr()
	var r: TerritoryRules = _rules()
	var book: ResidentBook = _book()
	var list: Array[Dictionary] = []
	for p in prisoners:
		list.append({"kind": "prisoner", "id": p.id, "name": p.name, "note": "지하 감옥 포로"})
	var residents: Array[Dictionary] = []
	for p in book.people:
		var note: String = ""
		if p.origin == "slave":
			note = "노예 출신"
		elif p.ghoul_candidate:
			note = "스스로 원함" if p.traits.has("worshipper") else "후보에 오름"
		elif p.loyalty >= r.ghoul_loyalty:
			note = "충성 %d" % p.loyalty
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
		return "서약의 밤 새벽에만"
	if oath_day == t.day and oath_kind == "kin":
		return "이번 서약의 밤엔 혈족을 만들었음"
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
	if kind == "prisoner":
		var p: Dictionary = prisoner_by_id(id)
		if p.is_empty():
			return "포로가 없음"
		prisoners.erase(p)
		name = String(p.name).get_slice(" ", 1)
		former = "예전엔 %s" % BattleTypes.josa(String(p.name).get_slice(" ", 0), "이었다", "였다")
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
		t.add_scale(-_rules().scale_ghoul_resident, "구울")
	t.blood -= _rules().ghoul_cost
	book.add_ghoul(name, former)
	if oath_day != t.day:
		oath_count = 0
	oath_day = t.day
	oath_kind = "ghoul"
	oath_count += 1
	return _note_oath("%s 영주님의 피를 마시고 구울이 되었습니다. (피 −%d%s) 구울들은 불평하지 않습니다. 말을 못 하니까요." % [
		BattleTypes.josa(name, "이", "가"), _rules().ghoul_cost, ", 저울 −%d" % _rules().scale_ghoul_resident if kind == "resident" else ""])


## 혈족 의식을 기록 (동료 쪽은 RunState.make_kin)
func record_kin() -> void:
	oath_day = _terr().day
	oath_kind = "kin"
	oath_count = 1
	_terr().add_scale(-_rules().scale_kin, "혈족 의식")


func _note_oath(text: String) -> String:
	lines.append("피의 서약: " + text)
	return text


# ── 저장 ──────────────────────────────────────────────

func to_dict() -> Dictionary:
	return {"prisoners": prisoners.duplicate(true), "intel": intel, "rival_tension": rival_tension, "church_ransomed": church_ransomed, "dwarf_returned": dwarf_returned,
		"dwarf_table": dwarf_table, "petitions": petitions.duplicate(true), "petitions_day": petitions_day, "summon_day": summon_day,
		"bought_gear": bought_gear.duplicate(true),
		"oath_kind": oath_kind, "oath_count": oath_count, "oath_day": oath_day, "lines": lines.duplicate(), "next_id": next_id,
		"parts": parts.duplicate(), "memory_drunk": memory_drunk.duplicate()}


func load_dict(d: Dictionary) -> void:
	prisoners.clear()
	for p: Dictionary in d.get("prisoners", []):
		prisoners.append({"id": int(p.id), "name": String(p.name), "enemy": String(p.enemy), "health": int(p.health),
			"interrogations": int(p.interrogations), "acted_day": int(p.acted_day), "escape_mult": float(p.get("escape_mult", 1.0))})
		if String(p.get("artisan", "")) != "":  # 장인 포로 (C-054)
			prisoners[-1].artisan = String(p.artisan)
			prisoners[-1].reveal_day = int(p.get("reveal_day", 0))
	intel = int(d.get("intel", 0))
	parts.clear()
	var saved_parts: Dictionary = d.get("parts", {})
	for id: String in saved_parts:
		parts[id] = int(saved_parts[id])
	memory_drunk.clear()
	for id in d.get("memory_drunk", []):
		memory_drunk.append(String(id))
	rival_tension = int(d.get("rival_tension", 0))
	church_ransomed = int(d.get("church_ransomed", 0))
	dwarf_returned = int(d.get("dwarf_returned", 0))
	dwarf_table = bool(d.get("dwarf_table", false))
	petitions.clear()
	for e: Dictionary in d.get("petitions", []):
		petitions.append({"petition": String(e.petition), "resident": int(e.resident)})
	petitions_day = int(d.get("petitions_day", -1))
	summon_day = int(d.get("summon_day", -1))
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

