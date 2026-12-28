class_name CastleLogic
extends RefCounted
## 성의 일 (buildings.md 3장): 지하 감옥(dungeon.md) · 알현(audience.md) · 흥정 배율 (상점은 ShopLogic, merchant.md) · 피의 서약 구울(thralls.md) · 뱀파이어 식사(resources.md 2-3).
## TerritoryLogic이 들고 있고, 화면을 모른다. 동료(혈족)·장비처럼 런이 가진 것은 RunState가 이어서 처리한다.

const PRISONER_ACTIONS: Dictionary = {"interrogate": "심문", "donate": "피 뽑기", "ransom": "몸값", "persuade": "설득", "keep": "보관",
	"sell": "팔기", "execute": "처형"}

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


## 상점에서 산 장비 (런이 가져감): [{id, grade}]
var bought_gear: Array[Dictionary] = []
## 집사 보고에 넣을 새벽 일 (advance_day가 가져감)
var lines: Array[String] = []
var next_id: int = 1
var _t: WeakRef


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

## 하루 피: 영주 (단계별)
func meal_cost() -> int:
	return _terr().lord_meal()


## 해 질 녘 식사. 모자라면 굶주림. {lord_fed, eaten}
func vampire_meal() -> Dictionary:
	var t: TerritoryLogic = _terr()
	var cost: int = t.lord_meal()
	if t.blood < cost:
		return {"lord_fed": false, "eaten": 0}
	t.blood -= cost
	return {"lord_fed": true, "eaten": cost}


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
				text += " 드워프들이 조금 누그러졌습니다. (드워프 호감 +)"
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
				person.name = (p.name as String).get_slice(" ", 1)
				text = "%s 설득당했습니다. 이제 영지민 %s입니다. (확률 %d%%)" % [BattleTypes.josa(String(p.name), "이", "가"), person.name, roundi(chance * 100)]
				t.rng.randf()  # 동료 · 관리인을 가르던 주사위: 뒤의 굴림 순서가 안 바뀌게
				pass  # 새 이야기 (C-308): 관리인은 정해진 사람만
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
	var guarded: bool = t.count_built("military") > 0 or not Foremen.assigned_building(t, "guard_captain").is_empty()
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

# ── 장날 (merchant.md) ────────────────────────────────

## 장날 (C-086): 상점이 있을 때만 (상점에 금색 장날 칸 · 포로 팔기)
func is_market_day() -> bool:
	return _terr().shop.festival_today()


## 흥정 배율: 핀치가 징세소를 감독하면 −20% (C-052), 통치 저울 공포의 길 이하 −20% (C-157)
func price_mult() -> float:
	var t: TerritoryLogic = _terr()
	var r: TerritoryRules = _rules()
	var mult: float = 1.0
	if Foremen.special_on(t, "tax_office", "tax_officer"):
		mult *= 1.0 - r.haggle_finch
	mult *= 1.0 - float(t.secret.scale_effect("haggle", 0.0))
	if t.secret.stage() >= 1:  # 소문 이상: 장날 +10% (C-057)
		mult *= 1.0 + r.market_rumor_markup
	return mult


func price_of(entry: Dictionary) -> int:
	return ceili(entry.price * price_mult() - 0.0001)


# ── 성 안 시설 (심문실, C-011) ─────────────────────────

## 지은 성 안 시설: id → 다 지어지는 날
var parts: Dictionary = {}


func has_part(id: String) -> bool:
	return parts.has(id) and _terr().day >= int(parts[id])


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


# ── 저장 ──────────────────────────────────────────────

func to_dict() -> Dictionary:
	return {"prisoners": prisoners.duplicate(true), "intel": intel, "rival_tension": rival_tension, "church_ransomed": church_ransomed, "dwarf_returned": dwarf_returned,
		"dwarf_table": dwarf_table, 
		"bought_gear": bought_gear.duplicate(true),
		"lines": lines.duplicate(), "next_id": next_id,
		"parts": parts.duplicate()}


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
	rival_tension = int(d.get("rival_tension", 0))
	church_ransomed = int(d.get("church_ransomed", 0))
	dwarf_returned = int(d.get("dwarf_returned", 0))
	dwarf_table = bool(d.get("dwarf_table", false))
	bought_gear.clear()
	for g: Dictionary in d.get("bought_gear", []):
		bought_gear.append({"id": String(g.id), "grade": int(g.grade)})
	lines.clear()
	for line in d.get("lines", []):
		lines.append(String(line))
	next_id = int(d.get("next_id", 1))

