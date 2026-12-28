class_name LateDays
extends RefCounted
## 감찰 뒤 (8 ~ 11일) 낮에 문 앞으로 오는 사람들. LieThread의 하루 한 사람 자리에 들어감 (LieThread.today → id "late:<이름>").
## 8일 바르그가 남작의 답장을 들고 옴 → 9일 어젯밤 방어전의 뒤 (첫날 한 거짓말이 마을의 입으로 돌아옴) → 10일 엘린이 맥을 짚음 → 11일 화약 수레를 끌던 노새.
## 화면을 모름 (장면은 LateScenes). 남기는 것 (field_flags): late:<이름> 어떻게 끝났나 · varg_coin "back" · "kept" · "asked"

const ORDER: PackedStringArray = ["varg", "after", "elin", "mule"]
const ROWS: Dictionary = {
	"varg": {"todo": "금니를 한 손님", "bubble": "문은 비싼 걸 쓰시는군.", "miss": "문이 열리지 않자 바르그는 금화 한 닢을 문틈에 끼워 놓고 갔습니다. 「선금이오.」"},
	"after": {"todo": "문 앞의 어린 병사", "bubble": "저, 저는 북만 쳤어요…", "miss": "해가 질 때까지 아무도 말을 걸지 않자, 어린 병사는 투구를 벗어 두고 숲으로 걸어갔습니다."},
	"door": {"todo": "부서진 문짝", "bubble": "경첩은 살았는데 말이죠.", "miss": "토빈은 혼자 문짝을 세워 놓고 갔습니다. 조금 기울었습니다."},
	"elin": {"todo": "맥을 짚는 수녀", "bubble": "다음 분, 손목 주세요.", "miss": "엘린은 마을 사람 모두의 맥을 짚었습니다. 한 사람 몫만 빈칸으로 남겨 두었습니다."},
	"mule": {"todo": "따라온 노새", "bubble": "…히힝.", "miss": "노새는 이름 없이 마구간에 들어갔습니다. 별로 신경 쓰지 않는 것 같습니다."},
}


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
	if BaronScenes.has_named(run, "h_elin") and not f.has("late:elin") and day >= run.rescue_log.story_date(9):
		return "elin"
	if f.has("prep10:powder") and not f.has("late:mule"):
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
			line = "니코가 마을에 남았습니다. 투구는 화분이 됐습니다. (영지민 +1)"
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
		"elin:fine":
			line = "엘린이 처음으로 거짓말을 했습니다. 마을 사람들은 아가씨가 「아주 느린 분」인 줄 압니다. (의심 %+d)" % LieThread.move(run, -r.lie_react_cut, "엘린의 거짓말")
		"elin:truth":
			t.add_scale(r.late_scale, "엘린의 진단")
			line = "엘린은 진단서에 「살아 계심」이라고만 적었습니다. (저울 +%d · 의심 %+d)" % [r.late_scale, LieThread.move(run, r.lie_match_cut, "느린 맥")]
		"mule:powder", "mule:quiet":
			_mood(run, "mule", "노새가 생김", r.late_mood)
			line = "노새의 이름은 「%s」입니다. 아이들이 줄을 서서 탑니다. (모두 기분 +%d)" % ["화약" if how == "powder" else "조용이", r.late_mood]
	if line != "":
		t._day_report.append(line)
	return line
