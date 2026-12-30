class_name LateDays
extends RefCounted
## 감찰 뒤 (8 ~ 10일) 낮에 문 앞으로 오는 사람들. LieThread의 하루 한 사람 자리에 들어감 (LieThread.today → id "late:<이름>").
## 8일 바르그가 남작의 답장을 들고 옴 → 9일 어젯밤 방어전의 뒤 (첫날 한 거짓말이 마을의 입으로 돌아옴) → 10일 남작이 보낸 의사가 모두 앞에서 맥을 짚으려 함 (누구나 겪는 의심).
## 화면을 모름 (장면은 LateScenes). 남기는 것 (field_flags): late:<이름> 어떻게 끝났나 · varg_coin "back" · "kept" · "asked"

const ORDER: PackedStringArray = ["varg", "after", "eyes"]
static var ROWS: Dictionary = GameText.dict("late_days", "ROWS")


## 오늘 올 사람 이름 ("" = 없음)
static func due(run: RunState) -> String:
	var f: Dictionary = run.field_flags
	var day: int = run.territory.day
	if f.has(Flags.ACT_WON) or run.opening.west_phase():
		return ""
	if not f.has(Flags.LATE + "varg") and not f.has(Flags.VANGUARD) and not f.has(Flags.GATE + "east") and not run.territory.secret.hunters_tonight and not run.defense.counter.is_empty() and bool(run.defense.counter.get("vanguard", false)):
		return "varg"
	if f.has(Flags.VANGUARD) and not f.has(Flags.LATE + "after") and day <= run.rescue_log.story_date(run.territory.rules.audit_day + 2) + 1:
		return "after" if String(f.vanguard) == "held" else "door"
	if not f.has(Flags.LATE + "eyes") and day >= run.rescue_log.story_date(BaronRules.kept().prep_day):
		return "eyes"
	return ""


static func _done(run: RunState, name: String, how: String) -> void:
	run.field_flags[Flags.LATE + ("after" if name == "door" else name)] = how
	run.field_flags.erase(Flags.LIE + "open")


static func miss(run: RunState, name: String) -> String:
	_done(run, name, "missed")
	if name == "eyes":
		return "%s (의심 %+d)" % [ROWS[name].miss, LieThread.move(run, run.territory.rules.late_eyes_miss, "남작이 보낸 의사")]
	return String(ROWS[name].miss)


## 고를 수 있는 것마다 얻고 잃는 것 (ChoiceFx) {고른 것: fx}. 단추 글 · 결과 · 테스트가 모두 이것을 봄
static func outcomes(run: RunState, name: String) -> Dictionary:
	var r: TerritoryRules = run.territory.rules
	match name:
		"varg":
			return {"back": {"mood": r.late_mood, "scale": r.late_scale}, "kept": {"gold": r.late_coin, "suspicion": r.late_risk},
				"asked": {"night": "오늘 밤 선발대가 물결마다 하나씩 줄어듦", "drop": "vanguard", "suspicion": r.late_risk}}
		"after":
			return {"home": {"mood": r.late_mood, "suspicion": -r.lie_react_cut if LieThread.trusted(run) else r.late_risk},
				"stay": {"people": 1, "fatigue": r.late_drum, "scale": r.late_scale},
				"drink": {"blood": r.late_blood, "suspicion": r.late_drink_suspicion, "scale": -r.lie_hard_scale}}
		"door":
			return {"mine": {"mood": r.late_mood, "suspicion": r.late_risk}, "rest": {"fatigue": -r.late_rest}}
	var path: String = RulePath.of(run.territory)
	return {"cover": {"suspicion": r.late_eyes_bribe, "fatigue": r.late_eyes_queue} if path == "love" else {"suspicion": r.late_eyes_cover},
		"scare": {"night": "결전 첫 전투에서 적 하나가 빠짐", "finale": 0, "suspicion": r.late_eyes_fear if path == "fear" else r.late_eyes_scare},
		"bribe": {"suspicion": r.late_eyes_bribe, "gold": -r.late_eyes_gold}}


## 고른 대로 하고 결과 한 줄
static func answer(run: RunState, name: String, how: String) -> String:
	var t: TerritoryLogic = run.territory
	var fx: Dictionary = outcomes(run, name).get(how, {})
	var path: String = RulePath.of(t)
	var held: bool = LieThread.trusted(run)
	_done(run, name, how)
	var line: String = ""
	var why: String = ""
	match "%s:%s" % [name, how]:
		"varg:back":
			why = "금화를 돌려줌"
			line = "바르그의 금화를 돌려주었습니다. 마을이 그것을 보았습니다."
		"varg:kept":
			why = "바르그의 선금"
			line = "바르그의 선금을 받아 두었습니다. 토빈이 제 값은 얼마냐고 물었습니다."
		"varg:asked":
			why = "바르그에게 물음"
			line = "바르그에게 제 값을 물었습니다. 그는 데려온 사람 몇을 집으로 돌려보냈답니다. 까닭은 장부에 적지 않았습니다."
		"after:home":
			why = "돌아간 병사"
			line = "어린 병사를 집으로 보냈습니다. %s" % ("본 것을 다 말했지만 아무도 믿지 않았답니다." if held else "본 것을 다 말했고, 몇 사람은 믿었답니다.")
		"after:stay":
			why = "니코의 북"
			t.book.add(t.book.make("rescued", "human", {"name": "니코", "gender": "m", "years": 15, "traits": ["diligent"], "skills": {"wood": 1}}))
			line = "니코가 마을에 남았습니다. 투구는 화분이 됐고, 북은 아침마다 진군합니다."
		"after:drink":
			why = "어린 병사를 마심"
			line = "어린 병사는 잠든 채 숲 어귀에서 발견됐습니다. 새로 맨 목도리가 고급이라고들 합니다. 이 마을에 하나뿐인 목도리입니다."
		"door:mine":
			why = "영주님 방문이 마을 문이 됨"
			line = "미라벨의 방문을 떼어 마을 문을 막았습니다. 지나가는 사람마다 텅 빈 방을 들여다봅니다."
		"door:rest":
			why = "하루 쉼"
			line = "문은 내일 고치기로 하고 모두 쉬었습니다."
		"eyes:cover":
			why = "마을이 줄을 섬" if path == "love" else "남작이 보낸 의사"
			line = "의사의 수첩에는 맥이 마을 사람 수만큼 적혀 있습니다. 한 사람 것만 없습니다." if path == "love" else "의사는 「맥이 아주 느림」이라고 적어 갔습니다."
		"eyes:scare":
			why = "맥이 없음"
			line = "의사는 달아나며 물었습니다. 저 집에 무엇이 사느냐고. 아무도 대답하지 않았습니다. 창문만 하나씩 닫혔습니다." if path == "fear" else "의사는 가방을 두고 달아났습니다. 남작 성의 병사 하나도 그 이야기를 듣고 짐을 쌌답니다."
		"eyes:bribe":
			why = "너무 후한 진찰비"
			line = "의사는 진찰비를 받고 「건강함」이라고 적었습니다."
	if line == "":
		return ""
	if name == "varg":
		run.field_flags[Flags.VARG_COIN] = how
	line += LieThread.settle(run, fx, why)
	t.day_report.append(line)
	return line
