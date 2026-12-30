class_name BaronScenes
extends RefCounted
## 새 이야기의 남작 글 장면 (C-260): 11일 금니의 장부 · 12일 마지막 저녁. 그때 곁에 있는 사람에 따라 줄이 달라져서 코드가 StoryScript를 만듦.
## 대사는 임시 (writer가 다듬음)

## 저녁 식탁에서 동료 다음에 한마디 하는 관리인
const OVERSEERS: Dictionary = {
	"finch": ["핀치", "장부는 제가 지키고 있겠습니다. 돌아오실 줄은 비워 뒀어요."],
	"martha": ["마르타", "식기 전에 와. 두 번은 안 데운다."],
}


static func _story(id: String, title: String, pages: Array[Dictionary]) -> StoryScript:
	var s := StoryScript.new()
	s.id = id
	s.title = title
	s.pages = pages
	return s


static func _narr(text: String) -> Dictionary:
	return {"kind": "narr", "text": text}


static func _say(who: String, text: String, face: String = "") -> Dictionary:
	return {"who": who, "kind": "say", "face": who + ("/" + face if face != "" else ""), "text": text}


# ── 11일 밤: 금니의 장부 ──────────────────────────────

static func varg_ledger(run: RunState) -> StoryScript:
	var reader: String = "finch" if run.recruited.has("finch") else "h_kas" if run.has_named("h_kas") else "sebas"
	var opener: String = {"finch": "줄임말이네요. 잠깐만요… 읽을 수 있어요.", "h_kas": "이 숫자, 본 적 있어. 7년 전에 한 번 들어온 그 큰돈이야. 준 사람 칸이 여긴 안 긁혔군."}.get(reader, "군대에서 쓰는 줄임말입니다. 읽어 드리지요.")
	var ledger: Array = [
		_narr("쓰러진 바르그의 품에서 기름에 전 장부 한 권이 떨어진다. 숫자와 줄임말뿐이다."),
		_narr("장부 사이에 접힌 영수증 한 장이 끼워져 있다. 여백에 바르그의 글씨. 「밀린 품삯 대신 맡음.」"),
		_say(reader, opener),
		_narr("「길잡이 보상금. 붉은달 성 숲길 안내, 금화 500. 지급인 은서약 기사단. 수령 베르톨트 케일.」"),
		_narr("그 줄 아래. 「땅은 따로. 국경 너머 큰길에서 잿불 마을까지.」"),
		_say("mirabel", "…우리 집을 태우고 받은 땅이었네.", "angry"),
		_say("sebas", "주인 없는 마을이라 골랐습니다. 그 땅이 누구의 상이었는지까지는 못 봤습니다. 제 잘못입니다.", "worried"),
	]
	ledger.append_array([_narr("영수증 끝에 확인 서명이 있다. 「C. 발레르」. 끝을 올려 쓰는 버릇."),
		_say("sebas", "…제가 가르친 글씨입니다. 끝을 올려 쓰지 말라고, 몇 번이나 말했는데.", "worried"),
		_say("mirabel", "목검에 새긴 C도 저랬지. 카시안은 어릴 때부터 말을 안 들었어.", "troubled")])
	if run.has_named("h_sera"):
		ledger.append(_say("mirabel", "또 오백이네. 우리 집안 값은 늘 같구나.", "angry"))
	ledger.append(_narr("그 아래 작은 글씨 한 줄. 「덤으로 성문 등 하나. 꺼지지 않음. 본인이 원함.」"))
	ledger.append(_narr("여백에 남작의 새 글씨. 「기사단이 오면 땅도 기사단 것이 된다. 조용히 처리할 것.」"))
	if run.field_flags.has(Flags.AUDIT7 + "lamp"):
		ledger.append(_say("mirabel", "긁어 낸 문장. 역시 우리 달이었어.", "angry"))
	if run.field_flags.has(Flags.AUDIT7 + "asked"):
		ledger.append(_say("mirabel", "그날 밤 어디 계셨냐고 물었더니 잔을 내려놓더라. 여기 있었네.", "angry"))
	var coin: String = String(run.field_flags.get(Flags.VARG_COIN, ""))  # 8일 낮 바르그의 금화 (LateDays)
	ledger.append(_narr("맨 첫 장에는 다른 글씨가 있다. 어린아이의 글씨다. 「나. 은화 2.」 그 아래로 사람 이름과 값이 빼곡하고, 마지막 줄만 값이 비어 있다. 「잿불 마을 —」"))
	match coin:
		"asked":
			ledger.append(_say("mirabel", "정말이었네. 은화 두 닢.", "troubled"))
		"back":
			ledger.append(_say("mirabel", "안 파는 물건이라고 했잖아. 그래서 못 적었구나.", "troubled"))
		"kept":
			ledger.append(_narr("그 옆에 작게 적혀 있다. 「선금을 받음. 이상한 아가씨.」"))
	var leave: Array = [
		_say("mirabel", "지금 간다.", "angry"),
		_say("sebas", "바르그가 없으니 성이 비었습니다. 며칠이면 남작은 새 병사를 삽니다.", "stern"),
		_say("sebas", "…그런데, 혼자서요?", "worried"),
		_narr("아무도 대답하지 않는다. 대신 %s 말없이 짐을 챙긴다." % ("동료들이" if run.hunter_list.size() > 1 else "옆에 있던 동료가" if run.hunter_list.size() == 1 else "세바스가")),
		_say("mirabel", "…아니. 이번엔 같이."),
	]
	return _story("varg_ledger_oath", "금니의 장부 (새 이야기)", [
		{"bg": "bandit_camp", "left": reader if reader != "sebas" else "sebas", "right": "mirabel", "lines": ledger},
		{"bg": "bandit_camp", "left": "sebas", "right": "mirabel", "lamp": "crest", "lines": leave},
	] as Array[Dictionary])


# ── 12일 저녁: 마지막 식사 ────────────────────────────

const ELIN_MISSING: String = "한 가지만 여쭙겠습니다. 상처를 볼 사람이 없습니다. 성벽에서 남작 앞까지 세 번을 이어 싸우셔야 하는데, 싸우는 동안에는 아무도 못 고쳐 드립니다. 저는 바느질만 합니다. 남쪽 묘지에 환자를 부르는 수녀가 있다지요. 하루 늦게 가셔도 등은 도망가지 않습니다."


static func supper(run: RunState) -> StoryScript:
	var pages: Array[Dictionary] = [{"bg": "supper", "left": "sebas", "right": "mirabel", "lines": [
		_narr("식당에 불을 다 켰다. 오늘은 자리가 모자란다."),
		_say("sebas", "밤 일은 밤에 하시고, 우선 앉으시지요. 식은 국은 아무도 용서하지 않습니다.", "smile"),
	]}]
	if not run.has_named("h_elin"):  # 결전이 쉬워지고 어려워지는 가장 큰 까닭: 미리 알려 줌
		(pages[0].lines as Array).append(_say("sebas", ELIN_MISSING, "worried"))
	var mates: Array = Array(BaronPlan.bond_list(run))
	mates.sort_custom(func(a: String, b: String) -> bool: return run.stories.wins_of(a) < run.stories.wins_of(b))  # 가장 오래 함께 싸운 사람이 마지막에, 다음 이야기를 꺼내다 맒
	for named: String in mates:
		var said: Array = [_say(named, String(BaronPlan.SUPPER[named]))]
		if named == String(mates[-1]) and BaronPlan.SUPPER_NEXT.has(named):
			said.append_array([_say(named, String(BaronPlan.SUPPER_NEXT[named])), _say("mirabel", "다녀와서 들을게. 꼭.", "troubled")])
		pages.append({"bg": "supper", "left": named, "right": "mirabel", "lines": said})
	for id: String in OVERSEERS:
		if run.recruited.has(id):
			pages.append({"bg": "supper", "left": id, "right": "mirabel", "lines": [_say(id, String(OVERSEERS[id][1]))]})
	var guest: Array = LieThread.SUPPER.get(String(run.field_flags.get(Flags.JONAS_END, "")), [])  # 요나스의 가족 (LieThread)
	if not guest.is_empty() and run.territory.book.people.any(func(p: Dictionary) -> bool: return String(p.name) == String(guest[0])):
		pages.append({"bg": "supper", "left": String(guest[1]), "right": "mirabel", "lines": [_say(String(guest[1]), String(guest[2]))]})
	var last: Array = []
	if run.territory.book.people.any(func(p: Dictionary) -> bool: return String(p.get("name", "")) == "토빈"):
		last.append(_say("tobin", "문은 제가 고쳐 놨어요. 등 걸 자리도 하나 만들어 뒀고요."))
	var scale: int = run.territory.rule_scale
	if scale >= 30:
		last.append(_narr("밖에 사람들이 모여 있다. 누군가 작은 등을 들고 있다. 「다녀오세요, 영주님.」"))
	elif scale <= -30:
		last.append(_narr("밖에서 창문 닫는 소리가 하나씩 이어진다. 아무도 배웅하지 않는다. 아무도 막지도 않는다."))
	else:
		last.append(_narr("밖에서 누군가 묻는다. 「내일도 여기서 밥 먹는 거죠?」"))
	last.append(_say("mirabel", "콜록… 많이 먹어 둬. 다 같이 갈 거니까.", "cough"))
	pages.append({"bg": "supper", "left": "sebas", "right": "mirabel", "lines": (LieThread.ROAD.supper as Array).map(func(l: Array) -> Dictionary: return _narr(String(l[1])) if String(l[0]) == "" else _say(String(l[0]), String(l[1]), String(l[2])))})  # 7년의 가방을 풂
	pages.append({"bg": "supper", "left": "tobin" if last.size() > 2 else "sebas", "right": "mirabel", "lines": last})
	return _story("supper12", "마지막 저녁 (새 이야기)", pages)
