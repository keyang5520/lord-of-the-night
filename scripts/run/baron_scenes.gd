class_name BaronScenes
extends RefCounted
## 새 이야기의 남작 글 장면 (C-260): 12일 마지막 저녁 (11일 금니의 장부는 LedgerScene). 그때 곁에 있는 사람에 따라 줄이 달라져서 코드가 StoryScript를 만듦.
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
