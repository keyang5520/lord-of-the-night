class_name EndingPlay
## 「1막 엔딩」의 단계표: 남작의 성 (hall) → 글 한 장 (모닥불, EndingText) → 돌아온 마을과 수도 기록청 (home). 재생은 EndingCutscene.
## 판마다 다른 것: 결전에 같이 간 동료 (Flags.FINALE_PARTY) · 남작을 어떻게 했나 · 마을 창문 (EndingText.village) · 날짜.
## 성문이 안에서 열렸다는 것은 여기 남작의 고백에서 처음, 카시안의 이름은 일기에서 나옴. 미라벨은 웃지 않음.

const TEXT: String = "ending_text"
const BRAM: String = "h_bram"
const L := Vector2.LEFT
const R := Vector2.RIGHT
const U := Vector2.UP
const D := Vector2.DOWN
## 동료가 서는 칸 (화면 가운데 = CampCutscene.CENTER). 첫째 = 말하는 사람, 나머지는 차례로
const HALL_SPOTS: Array[Vector2] = [Vector2(-5.2, 5.1), Vector2(-5.0, 6.3), Vector2(-6.7, 5.5), Vector2(-6.6, 6.7), Vector2(-8.1, 6.0)]
const HOME_SPOTS: Array[Vector2] = [Vector2(-3.4, 6.0), Vector2(-3.6, 7.1), Vector2(-6.0, 6.3), Vector2(-6.4, 7.2), Vector2(-7.6, 6.6)]
const LAMP_AT := Vector2(3.6, 5.3)
const RING_AT := Vector2(0.5, 6.4)


## 장면 1. chosen = 이미 고른 남작의 끝 (없으면 ""), choose(id) = 고른 것을 남기는 함수
static func hall(run: RunState, chosen: String, choose: Callable) -> CutsceneData:
	var mates: Array[Dictionary] = _mates(run)
	var steps: Array = _beg(mates, run.current_day())
	steps.append_array(_confess(mates))
	if chosen != "":
		steps.append_array(_fate(chosen, mates))
	else:
		steps.append({"do": "panel", "build": func(box: VBoxContainer, done: Callable) -> void: _ask(box, func(id: String) -> void:
			choose.call(id)
			done.call(_fate(id, mates)))})
	return _data("ending_hall", steps)


## 장면 2 · 3
static func home(run: RunState) -> CutsceneData:
	var mates: Array[Dictionary] = _mates(run)
	var steps: Array = _arrive(mates)
	steps.append_array(_diary())
	steps.append_array(_hang(mates, EndingText.village(run)))
	steps.append_array(_archive())
	return _data("ending_home", steps)


static func _data(id: String, steps: Array) -> CutsceneData:
	var data := CutsceneData.new()
	data.id = id
	data.title = "1막 엔딩"
	data.end_view = "territory"  # 건너뛰면 다음 고르기까지만
	data.steps = steps
	return data


static func _mates(run: RunState) -> Array[Dictionary]:
	var ids: Array[String] = []
	if run.field_flags.has(Flags.FINALE_PARTY):
		ids.assign(String(run.field_flags[Flags.FINALE_PARTY]).split(",", false))
	else:  # 적어 두기 전의 저장
		ids = run.tonight_party_ids()
	return LedgerScene.mates_of(run, ids)


## 말하는 동료의 말투
static func _voice(mates: Array[Dictionary]) -> Dictionary:
	var all: Dictionary = GameText.dict(TEXT, "VOICES")
	return all[mates[0].id if all.has(mates[0].id) else "other"]


## 남작을 데려가는 사람: 하겐, 없으면 말하지 않는 동료, 한 명뿐이면 그 사람
static func _jailer(mates: Array[Dictionary]) -> String:
	for m: Dictionary in mates:
		if m.id == BRAM:
			return BRAM
	return String(mates[mini(1, mates.size() - 1)].id)


static func _say(who: String, face: String, text: String) -> Dictionary:
	return {"do": "say", "who": who, "portrait": face, "text": text}


static func _wait(sec: float) -> Dictionary:
	return {"do": "wait", "sec": sec}


static func _face(id: String, dir: Vector2) -> Dictionary:
	return {"do": "face", "id": id, "dir": dir}


static func _walk(id: String, path: Array, look: Vector2) -> Array:
	return [{"do": "walk", "id": id, "path": path}, _face(id, look)]


static func _lamp(look: String) -> Dictionary:
	return {"do": "floor", "id": "lamp", "at": LAMP_AT, "look": look}


static func _beg(mates: Array[Dictionary], day: int) -> Array:
	var out: Array = [SceneCue.music("night", SceneCue.SOFT), {"do": "black"}, {"do": "stage", "bg": "hall"}, {"do": "caption", "text": "%d일 밤, 케일 남작의 성" % day}, _lamp("gold"),
		{"do": "actor", "id": "baron", "at": Vector2(1.6, 5.6), "sprite": "baron_day"}, _face("baron", L), {"do": "act", "id": "baron", "lean": 0.18},
		{"do": "actor", "id": "mirabel", "at": Vector2(-3.4, 5.7)}, _face("mirabel", R)]
	for i in mates.size():
		out.append_array([{"do": "actor", "id": mates[i].id, "at": HALL_SPOTS[i], "sprite": mates[i].id}, _face(mates[i].id, R)])
	out.append_array([_wait(1.5), SceneCue.sound("fall"), {"do": "act", "id": "baron", "lean": 0.0, "kneel": true}, {"do": "rumble", "sec": 0.25, "from": 2.0, "to": 0.0}, _wait(0.8), {"do": "caption", "text": ""},
		_say("baron", "", "아이고, 살려 주시오! 나는 길만 알려 줬소! 불은 카시안이 질렀소!"),
		{"do": "act", "id": "mirabel", "speed": 1.8}])
	out.append_array(_walk("mirabel", [Vector2(-0.6, 5.7)], R))
	out.append_array([_wait(0.3), _say("mirabel", "resolve", "알아. 장부에서 봤어."),
		_say("mirabel", "resolve", "하나만 대답해. 그날 밤 숲에서 등불을 들고 있던 사람, 당신이지?"), _wait(1.1)])
	return out


static func _confess(mates: Array[Dictionary]) -> Array:
	var alone: bool = mates.is_empty()
	var who: String = "mirabel" if alone else String(mates[0].id)
	var out: Array = [_say("baron", "baron_sly", "…하, 그걸 기억해? 창문에서 네가 손을 흔들었지. 손님인 줄 알고."),
		SceneCue.sound("recall"), {"do": "still", "sec": 3.2}, _wait(0.3), _say("baron", "baron_sly", "그래서 나도 흔들어 줬지. 아주 반갑게."),
		SceneCue.sound("smile"), {"do": "smile", "sec": 6.6}, _wait(0.6),
		_say("mirabel", "down", "…우리가 뱀파이어인 것도 알고 있었어?"),
		_say("baron", "baron_sly", "당연하지. 그러니까 금화를 오백이나 받았지. 사람 사는 성이면 그 값을 안 쳐 줘."), _wait(0.4),
		_say("mirabel", "resolve", "그럼 우리 집에 왔을 때, 나인 것도 알았어?"),
		_say("baron", "baron_sly", "설마 했지. 그 성에서는 아무도 못 살아 나왔다고 들었으니까. 알았으면 너도 팔았을 텐데, 아까워."), _wait(0.4),
		_say("mirabel", "resolve", "우리 성문은 아주 튼튼했어. 어떻게 부쉈어?"), _wait(0.9),
		SceneCue.hush(), _say("baron", "baron_sly", "부숴? 두드리지도 않았어."), _wait(0.8),
		_say("baron", "baron_sly", "안에서 열렸으니까.")] + SceneCue.twist("gate", {"do": "rumble", "sec": 0.3, "from": 2.0, "to": 0.0}) + [
		SceneCue.sound("gate"), {"do": "still", "sec": 3.4, "art": "res://assets/cutscene/opening/06.png"}, {"do": "hop", "id": "mirabel", "to": Vector2(-1.0, 5.7), "sec": 0.5, "high": 0.0}, _wait(0.5),
		_say("mirabel", "troubled", "…안에서?"),
		_say("baron", "baron_sly", "몰랐어? 너희 식구가 활짝 열어 줬잖아. 누군지는 나도 못 봤지만.")]
	if not alone:
		out.append_array(_walk(who, [Vector2(-2.6, 5.2)], R))
	out.append_array([_say(who, "down" if alone else "", "…거짓말." if alone else String(_voice(mates).doubt)),
		_say("baron", "baron_sly", "이제 와서 거짓말을 해서 뭐가 남는다고."), _face("mirabel", D), _wait(0.8),
		SceneCue.music("night", SceneCue.SOFT), _say("mirabel", "down", "…누가 그랬을까. 다 우리 식구였는데."), _wait(0.5), _face("mirabel", R),
		{"do": "actor", "id": "ring", "at": RING_AT}, {"do": "act", "id": "ring", "hide": true},
		SceneCue.sound("toss6"), {"do": "coin", "from": "baron", "to": "ring", "sec": 0.6, "high": 8.0}, _wait(0.8),
		_say("baron", "baron_sly", "자, 내 인장 반지야. 땅도 덤으로 줄게. 이 정도면 목숨값은 되잖아?"),
		SceneCue.hush(), SceneCue.sound("lampdie"), _lamp("out"), _wait(0.09), _lamp("gold"), _wait(0.22), _lamp("out"), _wait(0.07), _lamp("gold"), _wait(0.4),
		_lamp("out"), {"do": "stage_light", "on": false}, _wait(0.9),
		_say(who, "down" if alone else "", "…안 꺼지는 등이라더니." if alone else String(_voice(mates).out)),
		_say("baron", "baron_sly", "기사단에 한 맹세로 타는 불이야. 내가 졌으니 끝난 거지."), _wait(0.3)])
	return out


## 고르기 창: 두 갈래를 나란히
static func _ask(box: VBoxContainer, pick: Callable) -> void:
	var title := Label.new()
	title.text = EndingText.CHOICE_PROMPT
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", GameTheme.read_size(22))
	box.add_child(title)
	box.add_theme_constant_override("separation", 16)
	var row := HBoxContainer.new()
	row.name = "EndingChoices"
	row.add_theme_constant_override("separation", 20)
	box.add_child(row)
	for c: Dictionary in EndingText.BARON_CHOICES:
		var b := Button.new()
		b.name = "EndingChoice_" + String(c.id)
		b.text = "%s\n%s" % [c.label, c.path]
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = Vector2(300, 84)
		b.add_theme_font_size_override("font_size", GameTheme.read_size(19))
		b.pressed.connect(pick.bind(String(c.id)))
		MoonTheme.style_button(b, 8.0)
		row.add_child(b)


## 고른 뒤: 남작이 사라지고, 미라벨이 꺼진 등을 들어 올림
static func _fate(id: String, mates: Array[Dictionary]) -> Array:
	var out: Array = [SceneCue.music("night", SceneCue.SOFT)]
	var gone: Array = [{"do": "dim", "to": 1.0, "sec": 0.6}, {"do": "coin"}, {"do": "leave", "id": "baron"}, _wait(0.7), {"do": "dim", "to": 0.0, "sec": 0.6}, _wait(0.4)]
	if id == "drank":
		out.append_array(gone)
		out.append_array([_face("mirabel", D), _wait(0.4), _say("mirabel", "down", "겁 맛이었어. …그게 다였어."), _wait(0.4)])
	else:
		out.append(_say("mirabel", "resolve", "필요 없어. 우리 집 지하에서 그날 일을 전부 적어. 한 줄도 빼지 말고."))
		if mates.is_empty():
			out.append_array(gone)
		else:
			var guard: String = _jailer(mates)
			out.append_array(_walk(guard, [Vector2(-1.0, 6.9), Vector2(2.2, 6.6)], L))
			out.append_array([_wait(0.3), {"do": "act", "id": "baron", "kneel": false, "speed": 2.2}, {"do": "coin"}, _wait(0.4), {"do": "act", "id": guard, "speed": 2.2},
				{"do": "walk", "id": "baron", "path": [Vector2(0.4, 6.7), Vector2(-6.0, 6.7), Vector2(-13.5, 6.7)], "trail": guard}])
	out.append_array(_walk("mirabel", [Vector2(2.7, 5.6)], R))
	out.append_array([_wait(0.6), {"do": "lamp_close", "look": "out", "sec": 3.8, "from": 1.1}, {"do": "floor", "id": "lamp"}, {"do": "act", "id": "mirabel", "dead_lamp": true}, _wait(0.5),
		_say("mirabel", "down", "…붉은 달. 우리 집 등이야."), _face("mirabel", L), _wait(0.4),
		_say("mirabel", "resolve", "돌아가자. 이 등을 걸 곳이 있어.")])
	out.append_array(_walk("mirabel", [Vector2(0.0, 5.9)], L))
	out.append({"do": "dim", "to": 1.0, "sec": 0.8})
	return out


static func _arrive(mates: Array[Dictionary]) -> Array:
	var out: Array = [SceneCue.music("supper"), {"do": "dim", "to": 1.0, "sec": 0.01}, {"do": "stage", "bg": "home"}, {"do": "caption", "text": "해 뜨기 전, 잿불 마을"},
		{"do": "actor", "id": "sebas", "at": Vector2(2.6, 6.5)}, _face("sebas", L),
		{"do": "actor", "id": "mirabel", "at": Vector2(-11.8, 6.6)}, {"do": "act", "id": "mirabel", "dead_lamp": true}]
	for i in mates.size():
		out.append({"do": "actor", "id": mates[i].id, "at": Vector2(-13.0 - i * 1.2, HOME_SPOTS[i].y), "sprite": mates[i].id})
	out.append_array([{"do": "dim", "to": 0.0, "sec": 0.7}, {"do": "walk", "id": "mirabel", "path": [Vector2(-0.4, 6.6)], "trail": "" if mates.is_empty() else mates[0].id}, _face("mirabel", R)])
	for i in range(1, mates.size()):
		out.append({"do": "go", "id": mates[i].id, "path": [HOME_SPOTS[i]], "look": R})
	if not mates.is_empty():
		out.append(_face(mates[0].id, R))
	out.append_array([{"do": "arrive"}, {"do": "caption", "text": ""}, _wait(0.3), _say("sebas", "smile", "잘 다녀오셨습니까, 아가씨.")])
	out.append_array(_walk("sebas", [Vector2(1.6, 6.6)], L))
	out.append_array([_wait(0.3), _say("mirabel", "resolve", "찾아왔어. 우리 집 등."), _wait(0.6), _face("sebas", D), _wait(0.5), _face("sebas", L),
		_say("sebas", "worried", "…제가 밤마다 기름을 채우던 등이군요."), _wait(0.5)])
	if not mates.is_empty():
		out.append_array(_walk(mates[0].id, [HOME_SPOTS[0]], R))
	return out


static func _diary() -> Array:
	var page: Callable = func(show: int, red: int) -> Dictionary: return _page("어머니의 일기, 마지막 장", "DIARY", show, red)
	var out: Array = [{"do": "act", "id": "sebas", "book": true}]
	out.append_array(_walk("sebas", [Vector2(1.3, 6.6)], L))
	out.append_array([_wait(0.2), _say("sebas", "worried", "기다리는 동안 어머님의 일기가 다 말랐습니다. 붙어 있던 마지막 장이 떨어졌습니다."),
		SceneCue.hush(), SceneCue.paper("diary", page.call(1, -1))] + SceneCue.twist_after("diary", 1.6, page.call(2, 1)) + [_wait(2.0), page.call(3, 1), _wait(1.6),
		_say("mirabel", "troubled", "카시안에게 문을… 그럼 성문을 연 사람이 카시안이야?"), {"do": "paper"}, _wait(0.4), _face("sebas", D), _wait(0.6),
		_say("sebas", "worried", "…저도 지금 알았습니다. 어머님은 저에게 아무 말씀도 없으셨습니다."),
		_say("mirabel", "down", "엄마는 왜 카시안한테 그런 걸 맡겼을까."), _wait(0.9), _face("sebas", L), {"do": "act", "id": "sebas", "book": false, "sword": true}, _wait(0.4),
		SceneCue.music("supper", SceneCue.SOFT), _say("sebas", "sigh", "그 아이의 목검도 가져왔습니다.")])
	return out


static func _page(title: String, key: String, show: int, red: int) -> Dictionary:
	return {"do": "paper", "title": title, "lines": GameText.list(TEXT, key), "show": show, "red": red, "torn": true}


## 목검을 세우고, 등을 걸고, 창문이 켜짐. windows = EndingText.village
static func _hang(mates: Array[Dictionary], windows: String) -> Array:
	var alone: bool = mates.is_empty()
	var who: String = "sebas" if alone else String(mates[0].id)
	var out: Array = [{"do": "act", "id": "sebas", "sword": false}, {"do": "act", "id": "mirabel", "sword": true, "dead_lamp": false, "speed": 2.6}, {"do": "act", "id": who, "dead_lamp": true}, _wait(0.5)]
	out.append_array(_walk("mirabel", [Vector2(-3.4, 6.9)], L))
	out.append_array([_wait(0.3), {"do": "act", "id": "mirabel", "sword": false}, {"do": "floor", "id": "sword", "at": Vector2(-4.7, 6.9)}, _wait(0.6),
		_say("mirabel", "resolve", "여기 세워 둬. 카시안을 만나면 이걸 돌려주고 물을 거야. 왜 그랬는지."), _face("mirabel", R)])
	out.append_array(_walk("mirabel", [Vector2(-1.6, 7.0)], R))
	out.append_array(_walk(who, [Vector2(0.0, 6.0)], L))
	out.append_array([_say(who, "", "등은 여기 걸겠습니다. 이제는 바람이 불면 꺼질 겁니다." if alone else String(_voice(mates).hang)),
		_say("mirabel", "resolve", "꺼지면 다시 켤 거야. 몇 번이든."), _face("mirabel", U),
		{"do": "hop", "id": who, "to": Vector2(0.4, 6.0), "sec": 0.6, "high": 62.0}, {"do": "act", "id": who, "dead_lamp": false},
		SceneCue.hush(), SceneCue.sound("redlamp", 0.9), {"do": "lamp_close", "look": "red", "sec": 4.0}, {"do": "hung"}, _face("sebas", U)])
	for m: Dictionary in mates:
		out.append(_face(m.id, U))
	out.append(_wait(1.2))
	if windows == "trusted":
		out.append(SceneCue.sound("windows"))
	elif windows == "slip":
		out.append(SceneCue.sound("window_one", EndingCutscene.SLIP_ON))
	out.append_array([{"do": "windows", "how": windows}, _wait(4.4 if windows == "trusted" else 3.2), _face("sebas", L)])
	out.append_array(_walk("sebas", [Vector2(0.9, 7.1)], L))
	out.append_array([SceneCue.music("supper"), _say("sebas", "", "숨을 시간은 끝났습니다, 아가씨."), _face("mirabel", R), _wait(0.5),
		_say("sebas", "smile", "이제… 나라를 지으시죠."), _wait(0.5),
		_say("mirabel", "resolve", "그래. 다시는 도망치지 않아."), _wait(0.8), {"do": "dim", "to": 1.0, "sec": 0.9}])
	return out


static func _archive() -> Array:
	return [SceneCue.music("night", SceneCue.SOFT), {"do": "stage", "bg": "archive"}, {"do": "caption", "text": "같은 새벽, 수도 기록청"}, {"do": "dim", "to": 0.0, "sec": 0.8}, _wait(1.8), {"do": "caption", "text": ""},
		SceneCue.paper("roll", _page("변경 장부", "ROLL", 2, 1)), _wait(1.8), _say("cassian", "", "미라벨…"),
		_page("변경 장부", "ROLL", 4, 3), _wait(1.6), {"do": "paper"}, _wait(0.8), _say("cassian", "", "…너무 평범하군."), _wait(0.5),
		SceneCue.hush(), SceneCue.paper("order", _page("명령서", "ORDER", 1, -1)), _wait(1.2), _page("명령서", "ORDER", 2, 1), _wait(2.0), {"do": "paper"},
		{"do": "dim", "to": 1.0, "sec": 1.0}, {"do": "caption", "text": "1막 끝"}, _wait(2.4)]
