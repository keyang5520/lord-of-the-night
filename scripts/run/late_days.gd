class_name LateDays
extends RefCounted
## 감찰 뒤 (8 ~ 11일) 낮에 문 앞으로 오는 사람들. LieThread의 하루 한 사람 자리에 들어감 (LieThread.today → id "late:<이름>").
## 8일 바르그가 남작의 답장을 들고 옴 → 9일 어젯밤 방어전의 뒤 (첫날 한 거짓말이 마을의 입으로 돌아옴) → 10일 남작이 보낸 의사가 모두 앞에서 맥을 짚으려 함 (누구나 겪는 의심) → 11일 화약 수레를 끌던 노새.
## 화면을 모름 (장면은 LateScenes). 남기는 것 (field_flags): late:<이름> 어떻게 끝났나 · varg_coin "back" · "kept" · "asked"

const ORDER: PackedStringArray = ["varg", "after", "eyes", "mule"]
static var ROWS: Dictionary = GameText.dict("late_days", "ROWS")


## 오늘 올 사람 이름 ("" = 없음)
static func due(run: RunState) -> String:
	var f: Dictionary = run.field_flags
	var day: int = run.territory.day
	if f.has("act_won") or run.opening.west_phase():
		return ""
	if not f.has("late:varg") and not f.has("vanguard") and not f.has("gate:east") and not run.defense.counter.is_empty() and bool(run.defense.counter.get("vanguard", false)):
		return "varg"
	if f.has("vanguard") and not f.has("late:after") and day <= run.rescue_log.story_date(run.territory.rules.audit_day + 2) + 1:
		return "after" if String(f.vanguard) == "held" else "door"
	if not f.has("late:eyes") and day >= run.rescue_log.story_date(BaronPlan.rules().prep_day):
		return "eyes"
	if not TerritoryRules.act_off("mule") and f.has("prep10:powder") and not f.has("late:mule"):
		return "mule"
	return ""


static func _done(run: RunState, name: String, how: String) -> void:
	run.field_flags["late:" + ("after" if name == "door" else name)] = how
	run.field_flags.erase("lie:open")


static func _mood(run: RunState, key: String, text: String, value: int) -> void:
	for p: Dictionary in run.territory.book.people:
		run.territory.book.add_memory_text(p, key, text, value, 3)


static func miss(run: RunState, name: String) -> String:
	_done(run, name, "missed")
	if name == "eyes":
		return "%s (의심 %+d)" % [ROWS[name].miss, LieThread.move(run, run.territory.rules.late_eyes_miss, "남작이 보낸 의사")]
	return String(ROWS[name].miss)


## 고른 대로 하고 결과 한 줄
static func answer(run: RunState, name: String, how: String) -> String:
	var t: TerritoryLogic = run.territory
	var r: TerritoryRules = t.rules
	_done(run, name, how)
	var line: String = ""
	match "%s:%s" % [name, how]:
		"varg:back":
			run.field_flags["varg_coin"] = "back"
			t.add_scale(r.late_scale, "금화를 돌려줌")
			line = "바르그의 금화를 돌려주었습니다. 마을이 그것을 보았습니다. (저울 +%d)" % r.late_scale
		"varg:kept":
			run.field_flags["varg_coin"] = "kept"
			t.gold += r.late_coin
			line = "바르그의 선금을 받아 두었습니다. (금화 +%d)" % r.late_coin
		"varg:asked":
			run.field_flags["varg_coin"] = "asked"
			line = "바르그에게 제 값을 물었습니다. (의심 %+d)" % LieThread.move(run, r.late_risk, "바르그에게 물음")
		"after:home":
			var held: bool = LieThread.trusted(run)
			line = "어린 병사를 집으로 보냈습니다. %s (의심 %+d)" % ["본 것을 다 말했지만 아무도 믿지 않았답니다." if held else "본 것을 다 말했고, 몇 사람은 믿었답니다.", LieThread.move(run, -r.lie_react_cut if held else r.late_risk, "돌아간 병사")]
		"after:stay":
			t.book.add(t.book.make("rescued", "human", {"name": "니코", "gender": "m", "years": 15, "traits": ["diligent"], "skills": {"wood": 1}}))
			t.add_scale(r.late_scale, "어린 병사를 받아 줌")
			line = "니코가 마을에 남았습니다. 투구는 화분이 됐습니다. (영지민 +1 · 저울 +%d)" % r.late_scale
		"after:drink":
			t.add_scale(-r.lie_hard_scale, "어린 병사를 마심")
			t.blood = mini(t.blood + r.late_blood, t.blood_cap())
			line = "어린 병사는 잠든 채 숲 어귀에서 발견됐습니다. 목도리가 새로 매여 있었습니다. (피 +%d · 저울 −%d)" % [r.late_blood, r.lie_hard_scale]
		"door:mine":
			_mood(run, "lord_door", "영주님 방문이 마을 문이 됨", r.late_mood)
			line = "미라벨의 방문을 떼어 마을 문을 막았습니다. (모두 기분 +%d)" % r.late_mood
		"door:rest":
			for p: Dictionary in t.book.people:
				p.fatigue = maxi(int(p.fatigue) - r.late_rest, 0)
			line = "문은 내일 고치기로 하고 모두 쉬었습니다. (모두 피로 −%d)" % r.late_rest
		"eyes:cover" when RulePath.of(t) == "love":  # 자애: 마을 사람들이 차례로 제 손목을 내밂
			line = "의사의 수첩에는 맥이 마을 사람 수만큼 적혀 있습니다. 한 사람 것만 없습니다. (자애 · 의심 %+d)" % LieThread.move(run, r.late_eyes_bribe, "마을이 줄을 섬")
		"eyes:scare" when RulePath.of(t) == "fear":  # 공포: 아무도 의사에게 말을 걸지 않음
			line = "의사는 달아나며 물었습니다. 저 집에 무엇이 사느냐고. 아무도 대답하지 않았습니다. 창문만 하나씩 닫혔습니다. (공포 · 의심 %+d · 결전 첫 전투 적 −1)" % LieThread.move(run, r.late_eyes_cover, "맥이 없음")
		"eyes:cover":
			line = "의사는 「맥이 아주 느림」이라고 적어 갔습니다. (의심 %+d)" % LieThread.move(run, r.late_eyes_cover, "남작이 보낸 의사")
		"eyes:scare":
			line = "의사는 가방을 두고 달아났습니다. 남작 성의 병사 하나도 그 이야기를 듣고 짐을 쌌답니다. (의심 %+d · 결전 첫 전투 적 −1)" % LieThread.move(run, r.late_eyes_scare, "맥이 없음")
		"eyes:bribe":
			t.gold = maxi(t.gold - r.late_eyes_gold, 0)
			line = "의사는 진찰비를 받고 「건강함」이라고 적었습니다. (금화 −%d · 의심 %+d)" % [r.late_eyes_gold, LieThread.move(run, r.late_eyes_bribe, "너무 후한 진찰비")]
		"mule:powder", "mule:quiet":
			_mood(run, "mule", "노새가 생김", r.late_mood)
			line = "노새의 이름은 「%s」입니다. 아이들이 줄을 서서 탑니다. (모두 기분 +%d)" % ["화약" if how == "powder" else "조용이", r.late_mood]
	if line != "":
		t.day_report.append(line)
	return line
