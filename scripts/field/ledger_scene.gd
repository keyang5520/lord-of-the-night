class_name LedgerScene
## 「금니의 장부」: 바르그를 이긴 밤, 동쪽 큰길의 야영지에서 장부를 받아 같이 읽음. 단계표를 만들고 재생은 CampCutscene.
## 판마다 다른 것: 8일에 받은 금화 (Flags.VARG_COIN) · 그 밤에 같이 나온 동료 · 7일 저녁에 본 것 (Flags.AUDIT7) · 날짜.
## 남작이 길잡이였다는 것은 여기서 처음 밝혀짐. 성문을 누가 열었는지는 말하지 않음 (엔딩의 남작 고백에서).

const TEXT: String = "ledger_scene"
const READER: String = "h_kas"
const L := Vector2.LEFT
const R := Vector2.RIGHT
## 동료가 서는 칸: 첫째 = 장부를 같이 읽는 사람. 처음 · 미라벨을 따라온 뒤 (영주 집 연출과 같은 칸 셈, 화면 가운데 = CampCutscene.CENTER)
const SPOTS: Array[Vector2] = [Vector2(-4.9, 5.0), Vector2(4.4, 5.6), Vector2(-6.4, 5.7), Vector2(5.7, 4.8), Vector2(-5.4, 7.0)]
const JOIN_SPOTS: Array[Vector2] = [Vector2(3.0, 6.9), Vector2(5.8, 6.3), Vector2(0.8, 6.5), Vector2(6.8, 5.5), Vector2(1.7, 7.2)]
const FOLLOW: float = 2.6
const RUN: float = 5.0


static func build(run: RunState, party: Array[String], day: int) -> CutsceneData:
	var data := CutsceneData.new()
	data.id = "varg_ledger"
	data.title = "금니의 장부"
	data.end_view = "territory"
	var mates: Array[Dictionary] = mates_of(run, party)
	var voice: Dictionary = _voice(mates)
	var steps: Array = _camp(mates, day)
	steps.append_array(_coin(String(run.field_flags.get(Flags.VARG_COIN, ""))))
	steps.append_array(_book(String(run.field_flags.get(Flags.VARG_COIN, "")), voice))
	steps.append_array(_bill(run, voice))
	steps.append_array(_together(mates, voice))
	data.steps = steps
	return data


## 그 밤에 같이 나온 동료 [{id, name}], 카스가 있으면 맨 앞 (장부를 같이 읽음)
static func mates_of(run: RunState, party: Array[String]) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for id: String in party:
		var h: Dictionary = run.hunter(id)
		if h.is_empty() or out.size() >= SPOTS.size():
			continue
		var named: String = String(h.get("named", ""))
		var row: Dictionary = {"id": named if named != "" else String(h.name)}
		if named == READER:
			out.push_front(row)
		else:
			out.append(row)
	return out


## 장부를 같이 읽는 사람의 말 {who, price, receipt, note, sign, join}
static func _voice(mates: Array[Dictionary]) -> Dictionary:
	var all: Dictionary = GameText.dict(TEXT, "VOICES")
	var who: String = "sebas" if mates.is_empty() else String(mates[0].id)
	var out: Dictionary = (all[who if all.has(who) else "other"] as Dictionary).duplicate()
	out["who"] = who
	return out


static func _say(who: String, face: String, text: String) -> Dictionary:
	return {"do": "say", "who": who, "portrait": face, "text": text}


static func _wait(sec: float) -> Dictionary:
	return {"do": "wait", "sec": sec}


static func _camp(mates: Array[Dictionary], day: int) -> Array:
	var out: Array = [SceneCue.music("night", SceneCue.SOFT), SceneCue.ambience("campfire"), {"do": "black"}, {"do": "tone", "color": Color(0.05, 0.05, 0.2, 0.12)}, {"do": "caption", "text": "%d일 밤, 동쪽 큰길" % day},
		{"do": "horse", "at": Vector2(-10.5, 4.4)},
		{"do": "actor", "id": "varg", "at": Vector2(-0.1, 6.0), "sprite": "varg"}, {"do": "act", "id": "varg", "lean": 0.4}, {"do": "face", "id": "varg", "dir": L},
		{"do": "actor", "id": "mirabel", "at": Vector2(-3.6, 5.8)}, {"do": "face", "id": "mirabel", "dir": R}]
	for i in mates.size():
		out.append_array([{"do": "actor", "id": mates[i].id, "at": SPOTS[i], "sprite": mates[i].id}, {"do": "face", "id": mates[i].id, "dir": R if SPOTS[i].x < 0.0 else L}])
	out.append_array([_wait(1.6), {"do": "caption", "text": ""}])
	return out


## 금화를 돌려주고 장부를 받음. coin = 8일의 대답 (LateScenes)
static func _coin(coin: String) -> Array:
	var toss: bool = coin in ["asked", "kept"]
	var out: Array = [_say("varg", "", "…졌군. 값을 잘못 매겼소."), _wait(0.3),
		{"do": "act", "id": "mirabel", "speed": 1.8}, {"do": "go", "id": "mirabel", "path": [Vector2(-1.9, 6.0)], "look": R}, {"do": "arrive"}, _wait(0.4)]
	if toss:
		out.append_array([SceneCue.sound("toss8"), {"do": "coin", "from": "mirabel", "to": "varg", "sec": 0.8, "high": 26.0}, _wait(1.1)])
	out.append_array([_say("mirabel", "", "이거 돌려주러 왔어. 우리 마을은 안 팔아." if toss else "안 판다고 했잖아." if coin == "back" else "우리 마을은 못 줘."), _wait(0.6),
		_say("varg", "", ("…그럼 이것도 가져가시오." if toss else "…그럼 이걸 가져가시오.") + " 남작이 일곱 달 밀린 품삯 대신 맡긴 거요."),
		{"do": "coin"}, {"do": "act", "id": "mirabel", "book": true}, _wait(0.7),
		{"do": "act", "id": "varg", "lean_to": 0.8}, _wait(0.35), SceneCue.sound("fall"), {"do": "act", "id": "varg", "lean_to": 1.45}, _wait(0.9)])
	return out


static func _page(show: int, red: int = -1) -> Dictionary:
	return {"do": "paper", "title": "첫 장. 어린아이의 글씨", "lines": GameText.list(TEXT, "BOOK"), "show": show, "red": red, "kid": true}


## 붉은 줄이 note면 여백의 남작 글씨
const NOTE_ROW: int = 99

static func _receipt(show: int, red: int = -1, note: bool = false) -> Dictionary:
	return {"do": "paper", "title": "길잡이 보상금", "lines": GameText.list(TEXT, "BILL"), "show": show, "red": red, "bill": true, "note": GameText.list(TEXT, "NOTE") if note else []}


static func _book(coin: String, voice: Dictionary) -> Array:
	var who: String = String(voice.who)
	var out: Array = [{"do": "actor", "id": "sebas", "at": Vector2(-12.6, 6.6)}, {"do": "act", "id": "sebas", "lamp": 1.0, "speed": RUN},
		{"do": "go", "id": "sebas", "path": [Vector2(-4.2, 6.9), Vector2(-3.4, 6.7)], "look": R}, {"do": "arrive"},
		_say("sebas", "worried", "아가씨, 다치신 데는 없으십니까."),
		_say("mirabel", "", "괜찮아. 이거 바르그의 장부야. 같이 보자.")]
	if who != "sebas":
		out.append_array([{"do": "act", "id": who, "speed": FOLLOW}, {"do": "go", "id": who, "path": [Vector2(-3.2, 5.1)], "look": R}, {"do": "arrive"}])
	out.append_array([_wait(0.3), SceneCue.paper("book", _page(1, 0)), _wait(1.6),
		_say("mirabel", "troubled", "「나. 은화 2.」 …정말이었네." if coin == "asked" else "「나. 은화 2.」 …자기 값부터 적었어."),
		_page(5), _wait(2.0), _page(6, 5), _wait(0.8),
		_say(who, "", String(voice.price)), {"do": "paper"}, _wait(0.4)])
	return out


static func _bill(run: RunState, voice: Dictionary) -> Array:
	var who: String = String(voice.who)
	var out: Array = [_say(who, "", String(voice.receipt)), SceneCue.hush(), _receipt(0), _wait(0.6), _receipt(1, 0), _wait(1.4),
		_say("mirabel", "flustered", "붉은달 성? …우리 집이잖아."),
		_say("sebas", "stern", "그 숲길은 아는 사람이 거의 없었습니다. 어떻게 들어왔는지 늘 궁금했는데, 길잡이가 있었군요."),
		SceneCue.twist_in("baron", CampCutscene.ROW_GAP * 2.0), _receipt(4, 3), _wait(1.8), _say("mirabel", "flustered", "베르톨트 케일. …남작이야."), {"do": "paper"}, _wait(0.3),
		SceneCue.sound("recall"), {"do": "still", "sec": 3.8}, _wait(0.3), SceneCue.music("night", SceneCue.SOFT),
		_say("mirabel", "troubled", "그날 밤 숲에 등불이 하나 있었어. 그게 남작이었어.")]
	if run.field_flags.has(Flags.AUDIT7 + "lamp"):
		out.append(_say("mirabel", "troubled", "등에서 긁어 낸 문장도 우리 달이었어."))
	if run.field_flags.has(Flags.AUDIT7 + "asked"):
		out.append(_say("mirabel", "troubled", "그날 밤 어디 계셨냐고 물었더니 잔을 내려놓더라."))
	out.append_array([SceneCue.paper("again", _receipt(4, 1)), _wait(1.0), _say("mirabel", "", "그럼 우리가 사는 마을은…"),
		_say("sebas", "worried", "성을 태운 값으로 받은 땅입니다. 그것도 모르고 제가 골랐습니다. 제 잘못입니다."),
		_say("mirabel", "troubled", "세바스도 몰랐잖아."), _wait(0.2),
		_receipt(5, NOTE_ROW, true), _wait(1.4), _say(who, "", String(voice.note)),
		_say("mirabel", "", "그래서 기사단에는 말하지 않은 거구나. 땅을 뺏길까 봐."), _wait(0.2),
		_say(who, "worried" if who == "sebas" else "", String(voice.sign)), SceneCue.hush()] + SceneCue.twist("sign", _receipt(6, 5, true)) + [_wait(1.8),
		_say("sebas", "worried", "제가 가르친 글씨입니다." if who == "sebas" else "…제가 가르친 글씨입니다."),
		{"do": "paper"}, _wait(0.7), {"do": "face", "id": "mirabel", "dir": L}, _wait(0.4),
		_say("mirabel", "flustered", "카시안이야? 카시안이 왜 이런 데 서명을 해?"),
		{"do": "face", "id": "sebas", "dir": Vector2.DOWN}, _wait(0.8),
		_say("sebas", "sigh", "…모르겠습니다. 저도 그 까닭이 알고 싶습니다."), _wait(0.8)])
	return out


## 혼자 가려는 미라벨 곁으로 모두가 와서 섬. 동료가 없으면 세바스가
static func _together(mates: Array[Dictionary], voice: Dictionary) -> Array:
	var out: Array = [{"do": "act", "id": "mirabel", "book": false}, {"do": "face", "id": "mirabel", "dir": R}, _wait(0.5),
		{"do": "act", "id": "mirabel", "speed": RUN}, {"do": "go", "id": "mirabel", "path": [Vector2(0.4, 7.0), Vector2(4.6, 7.0)], "look": R}, {"do": "arrive"},
		SceneCue.music("night"), _say("mirabel", "angry", "지금 갈래. 남작한테 가서 다 물어볼 거야."), {"do": "face", "id": "sebas", "dir": R},
		_say("sebas", "worried", "…혼자서요?"), _wait(0.9), {"do": "face", "id": "mirabel", "dir": L}, _wait(0.3)]
	if mates.is_empty():
		out.append_array([{"do": "act", "id": "sebas", "speed": FOLLOW}, {"do": "go", "id": "sebas", "path": [Vector2(-1.4, 7.0), Vector2(3.0, 6.9)], "look": R}])
	for i in mates.size():
		var to: Vector2 = JOIN_SPOTS[i]
		var from_left: bool = SPOTS[i].x < 0.0
		out.append_array([{"do": "act", "id": mates[i].id, "speed": FOLLOW},
			{"do": "go", "id": mates[i].id, "path": [Vector2(-1.4, to.y + 0.1), to] if from_left else [to], "look": R if to.x < 4.6 else L}])
	out.append_array([{"do": "arrive"}, _wait(0.3), _say(String(voice.who), "", String(voice.join)), _wait(0.7),
		_say("mirabel", "", "…응. 이번엔 같이 가자." if mates.is_empty() else "…응. 이번엔 다 같이 가자."),
		_say("sebas", "smile", "바르그가 없으니 성은 비어 있을 겁니다. 돌아가서 준비하시지요."), _wait(0.4),
		{"do": "act", "id": "sebas", "speed": 3.0}, {"do": "go", "id": "sebas", "path": [Vector2(-5.0, 6.8)], "look": L},
		{"do": "act", "id": "mirabel", "speed": 3.0}, {"do": "go", "id": "mirabel", "path": [Vector2(-2.6, 6.8)], "look": L}, {"do": "arrive"}, _wait(0.4)])
	return out
