class_name LieScenes
extends AuditScene
## 「거짓말 한 줄기」의 낮 장면 (LieThread): 지도에서 그 사람을 누르면 그 자리에서 벌어지는 짧은 대화. 규칙 · 결과는 LieThread, 여기는 단계표만.

## 피난민 행렬 네 사람의 그림
const MARCH: PackedStringArray = ["residents/farmer", "residents/herbwife", "residents/elder", "residents/guard"]
const PORTRAIT: Dictionary = {"토빈": "tobin", "한나": "hanna", "요나스": "jonas"}

var _run: RunState


func _init(scene: TerritoryScene, territory: TerritoryLogic) -> void:
	super(scene, territory)
	_run = GameStore.now.run


## 오늘의 사람 장면 (today가 {}면 null)
func build(now: Dictionary) -> CutsceneData:
	if now.is_empty():
		return null
	var steps: Array = []
	match String(now.kind):
		"visit":
			steps = _visit()
		"react":
			steps = _at_person(now) + _react(String(now.id), _t.book.by_id(int(now.who)))
		_:
			steps = _at_person(now) + _talk(String(now.id), _t.book.by_id(int(now.who)))
	steps.append({"do": "caption", "text": ""})
	return _data(steps)


func _at_person(now: Dictionary) -> Array:
	var at: Vector2 = _t.life.person_cell(_t.book.by_id(int(now.who))) - _t.castle_center()
	return [{"do": "camera", "at": at}, {"do": "caption", "text": "내가 한 말: 「%s」" % LieThread.said(_run) if _t.day < int(_t.rules.lie_days.mirror) else ""}]  # 6일부터는 일지에서만


## 그 영지민의 대사: 정해진 초상이 없으면 그 사람의 도트 얼굴을 크게
func _by(p: Dictionary, text: String) -> Dictionary:
	return _say("tobin" if String(p.name) == "토빈" else String(p.name), text, face_for(p))


static func face_for(p: Dictionary) -> String:
	var name: String = String(p.get("name", ""))
	if PORTRAIT.has(name):
		return PORTRAIT[name]
	return face_of_art(PixelArt.servant_art(int(p.id), String(p.get("gender", ""))))


## 영지민 그림 이름 → 크게 자른 얼굴의 초상 열쇠
static func face_of_art(art: String) -> String:
	var key: String = "servant:" + art
	if not Portraits.cache.has(key):
		var bust := AtlasTexture.new()
		bust.atlas = PixelArt.texture("characters/residents", art)
		bust.region = Rect2(0, 0, 18, 19)
		Portraits.cache[key] = bust
	return key


# ── 핑계를 건드리는 사람 (2 · 3 · 6일) ────────────────────

func _talk(id: String, p: Dictionary) -> Array:
	var row: Dictionary = LieThread.TALKS[id]
	var ask: String = String((row.hole as Dictionary).get(LieThread.alibi(_run), (row.hole as Dictionary).get("", "")))
	var options: Array = []
	var fx: Dictionary = LieThread.outcomes(_run, id)
	for a: String in LieThread.ALIBIS:
		options.append({"name": "Lie_" + a, "text": LieThread.option_text(_run, String(row.answers[a]), fx[a]), "on": _talk_answer.bind(id, p, a)})
	if id == "mirror" and _t.gold >= _t.rules.lie_mirror_gold:
		options.append({"name": "Lie_buy", "text": LieThread.option_text(_run, "「세바스. 거울을 하나 사 와.」", fx.buy), "on": func() -> Array:
			_log(LieThread.buy_mirror(_run))
			return [_say("sebas", "큰 것으로 사 오겠습니다. 손님이 많이 비치도록."), _by(p, "와, 영주님도 한번 서 보세요!"),
				_say("mirabel", "콜록… 나는 됐어. 먼지가 나서.", "cough"), _say("sebas", "(작게) 아가씨는 비치지 않으시니, 장식입니다.", "smile")]})
	var steps: Array = [_by(p, LieThread.lead(_run))] if LieThread.lead(_run) != "" else []  # 어젯밤이 묻어난 첫마디
	if id == "window" and LieThread.sees_back_door(_run):
		steps.append(_by(p, LieThread.BACK_DOOR))
	steps.append({"do": "choice", "who": "tobin" if String(p.name) == "토빈" else String(p.name), "portrait": face_for(p), "text": ask, "options": options})
	return steps


func _talk_answer(id: String, p: Dictionary, pick: String) -> Array:
	var row: Dictionary = LieThread.TALKS[id]
	var res: Dictionary = LieThread.answer_talk(_run, id, pick)
	if res.is_empty():
		return []
	_log(String(res.line))
	var words: String = String(row.answers[pick]).trim_prefix("「").trim_suffix("」")
	if bool(res.ok) and row.has("trap"):  # 첫날 한 말을 지킨 것이 화가 됨 (손거울)
		return [_say("mirabel", words, "cough"), _by(p, String(row.fine)), _say("", String(row.trap)), _say("", String(res.line))]
	if bool(res.ok):
		return [_say("mirabel", words, "cough"), _by(p, String(row.fine)), _say("", String(res.line))]
	return [_say("mirabel", words, "flustered"), _by(p, String(row.slip) % LieThread.said(_run)), _by(p, String(LieThread.GIFTS[pick])),
		_say("sebas", "(작게) 거짓말이 둘이면 위문품도 둘입니다, 아가씨. 듣는 귀도 둘이고요.", "stern"), _say("", String(res.line))]


# ── 어젯밤 나쁜 짓에 반응하는 사람 ─────────────────────────

func _react(id: String, p: Dictionary) -> Array:
	var row: Dictionary = LieThread.react_row(id)
	var options: Array = []
	var fx: Dictionary = LieThread.outcomes(_run, id)
	for how: String in ["soft", "hard", "take"]:
		var words: String = String(row[how])
		options.append({"name": "React_" + how, "text": LieThread.option_text(_run, words, fx[how]), "on": func() -> Array:
			var line: String = LieThread.answer_react(_run, id, how)
			_log(line)
			return [_say("mirabel", words.trim_prefix("「").trim_suffix("」"), "cough" if how == "soft" else "smug"), _say("", String(row[how + "_end"])), _say("", line)]})
	return [{"do": "choice", "who": "tobin" if String(p.name) == "토빈" else String(p.name), "portrait": face_for(p), "text": String(row.say), "options": options}]


# ── 5일 낮: 요나스의 가족 ──────────────────────────────────

func _visit() -> Array:
	var here: Array = [{"do": "camera", "at": _road[0] + Vector2(0, 1)}, {"do": "caption", "text": "%d일 낮 · 영주 집 문 앞" % _t.day}, {"do": "actor", "id": "mirabel", "at": _road[0], "sprite": "lord"}]
	if _t.audit.refugee_due(_t.day):
		return here + _march()
	return here + _family()


## 가족 셋 (또는 둘). 5일이면 행렬이 들어간 뒤 문 앞에 남은 사람들
func _family() -> Array:
	var drank: bool = String(_run.field_flags.get(Flags.JONAS, "")) == "drank"
	return [{"do": "actor", "id": "hanna", "at": _road[0] + Vector2(-0.5, 1.7), "sprite": "hanna"}, {"do": "actor", "id": "liese", "at": _road[0] + Vector2(0.5, 1.8), "sprite": "liese"}] + (_widow() if drank else _spared())


## 5일 피난민 행렬: 받을지 고르면 행렬이 들어가고, 요나스의 가족이 있으면 그 자리에 남음
func _march() -> Array:
	var steps: Array = []
	for i in MARCH.size():
		steps.append({"do": "actor", "id": "march%d" % i, "at": _road[0] + Vector2(-1.8 + i * 1.2, 2.6 + (i % 2) * 0.5), "sprite": MARCH[i]})
	steps.append_array([_say("", "진흙투성이 사람들이 큰길을 따라 왔습니다. 수인 가족 둘, 신을 잃은 사제, 도망친 농노."),
		_say("사제", "정화령에 쫓기는 사람들입니다. 받아 주시면 감찰관의 명단과 겹칠 겁니다.", face_of_art("elder")), _say("sebas", "(작게) 받으시면 7일까지 숨겨야 합니다, 아가씨.")])
	var options: Array = []
	var fx: Dictionary = LieThread.outcomes(_run, "march")
	for row: Array in [["all", "「모두 들어와.」"], ["no_priest", "「사제만 빼고.」"], ["away", "「다른 마을로 가.」"]]:
		options.append({"name": "Refugee_" + String(row[0]), "text": LieThread.option_text(_run, row[1], fx[row[0]]), "on": _march_answer.bind(String(row[0]))})
	return steps + [{"do": "choice", "who": "사제", "portrait": face_of_art("elder"), "text": "저희는 네 사람입니다. 아이는 없습니다. 오는 길에 없어졌습니다.", "options": options}]


func _march_answer(how: String) -> Array:
	var steps: Array = []
	for line: String in _t.audit.take_refugees(how):
		_log(line)
		steps.append(_say("", line))
	for i in MARCH.size():
		steps.append({"do": "leave", "id": "march%d" % i})
	if String(LieThread.today(_run).get("id", "")) != "jonas":
		LieThread.end_march(_run)
		return steps
	return steps + [_say("", "행렬이 떠난 자리에, 아직 서 있는 사람들이 있습니다.")] + _family()


func _widow() -> Array:
	var fx: Dictionary = LieThread.outcomes(_run, "jonas")
	return [_say("", "여자와 아이입니다. 아이는 숯으로 글씨를 쓴 판자를 안고 있습니다."),
		_say("한나", "남편을 찾으러 왔어요. 하루 먼저 떠났거든요. 요나스라고요. 키가 크고, 왼쪽 장갑이 없어요.", "hanna"),
		_say("리제", "모닥불 자리에 아빠 글씨는 있는데, 아빠는 없었어요. 그래서 글씨만 가져왔어요.", "liese"),
		_say("", "판자에는 「제일 따뜻한 집 맡아 둘게」라고 쓰여 있습니다. 미라벨은 어젯밤 그것을 한 번 읽었습니다."),
		{"do": "panel", "build": _glove_panel},
		_say("한나", "왼쪽은 제가 어젯밤에 다 떴어요. 만나면 끼워 주려고. …여기 와 있지요?", "hanna"),
		{"do": "choice", "who": "한나", "portrait": "hanna", "text": "영주님은 사람을 돌려보내지 않으신다고 들었어요. 혹시, 보셨어요?", "options": [
			{"name": "Visit_lied", "text": LieThread.option_text(_run, "「…못 봤어. 길이 험하니까, 조금 늦는 거겠지.」", fx.lied), "on": _lied},
			{"name": "Visit_truth", "text": LieThread.option_text(_run, "「내가 봤어. 마지막까지.」", fx.truth), "on": _truth},
			{"name": "Visit_sent", "text": LieThread.option_text(_run, "「세바스, 이분들께 노자를 드려.」", fx.sent), "on": _sent}]}]


func _glove_panel(box: VBoxContainer, done: Callable) -> void:
	var art := TextureRect.new()
	art.texture = PixelArt.texture("characters/props", "glove")
	art.custom_minimum_size = Vector2(192, 192)
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	art.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	art.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.add_child(art)
	var l: Label = _label(box, "털장갑 한 짝. 왼손. 손목에 서툰 솜씨로 「요나스」라고 떴습니다.", 15, CozyTheme.INK)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_next(box, done)


func _end(how: String) -> Dictionary:
	var line: String = LieThread.answer_visit(_run, how)
	_log(line)
	return _say("", line)


func _lied() -> Array:
	var last: Dictionary = _end("lied")
	return [_say("mirabel", "…못 봤어. 길이 험하니까. 조금 늦는 거겠지.", "troubled"),
		_say("한나", "그렇지요? 원래 늦는 사람이에요. 결혼식 날도 늦었어요.", "hanna"),
		_say("리제", "그럼 우리가 먼저 맡아요, 제일 따뜻한 집. 아빠가 오면 놀라게.", "liese"),
		_say("", "그날 저녁, 빈집 하나에 불이 켜집니다. 한나는 밥을 세 그릇 뜨고, 한 그릇은 덮어 둡니다.")] + _sera() + [last]


func _truth() -> Array:
	var last: Dictionary = _end("truth")
	return [_say("mirabel", "내가 봤어. 마지막까지.", "troubled"),
		_say("", "한나는 오래 서 있습니다. 왜 거기 있었느냐고 묻지 않습니다."),
		_say("한나", "…아팠을까요?", "hanna"),
		_say("mirabel", "자고 있었어. 깨지 않았어.", "troubled"),
		_say("한나", "그럼 됐어요. …그럼 됐어요.", "hanna"),
		_say("", "한나가 미라벨의 손을 잡았다가, 놀라서 다시 잡습니다."),
		_say("한나", "손이 이렇게 차셔서 어떡해요. 이건 영주님이 끼세요. 왼쪽뿐이지만.", "hanna"),
		_say("", "장갑은 컸습니다. 따뜻했습니다. 미라벨은 해가 질 때까지 그것을 벗지 못합니다.")] + _sera() + [last]


func _sent() -> Array:
	var last: Dictionary = _end("sent")
	return [_say("sebas", "남쪽 길이 덜 춥습니다, 부인. 마차를 불러 드리지요.", "sigh"),
		_say("한나", "…그이가 오면, 저희가 남쪽으로 갔다고 전해 주세요. 꼭이요.", "hanna"),
		_say("mirabel", "전할게.", "troubled"),
		_say("", "마차가 떠납니다. 리제가 뒤를 보고 손을 흔듭니다. 이쪽이 아니라, 숲 쪽으로.")] + _sera() + [last]


## 화살을 세는 세라는 발자국도 셈
func _sera() -> Array:
	if not _run.has_named("h_sera"):
		return []
	return [_say("h_sera", "모닥불 자리에 발자국이 둘 들어갔는데, 나온 건 하나예요. …오늘은 셈을 안 할게요.")]


func _spared() -> Array:
	var sipped: bool = String(_run.field_flags.get(Flags.JONAS, "")) == "sipped"
	var steps: Array = [{"do": "actor", "id": "jonas", "at": _road[0] + Vector2(-1.5, 1.6), "sprite": "jonas"},
		_say("", "키 큰 남자가 여자와 아이를 데리고 있습니다. 양손에 장갑을 끼고 있습니다. 왼쪽은 색이 조금 다릅니다."),
		_say("요나스", "여기가 잿불 마을이지요? 요나스라고 합니다. 이쪽은 아내 한나, 딸 리제.", "jonas"),
		_say("리제", "아빠가 제일 따뜻한 집 맡아 놓는댔는데, 길에서 자고 있었어요. 우리가 깨웠어요.", "liese")]
	if sipped:
		steps.append_array([_say("요나스", "온몸에 힘이 없지 뭡니까. 목에 물린 자국도 둘이고. 이 겨울에 모기라니.", "jonas"), _say("sebas", "이 고장 모기는 덩치가 큽니다. 예의는 있는 편이지요.", "smile")])
	else:
		steps.append_array([_say("요나스", "불이 꺼지면 얼어 죽는 밤이었는데, 자고 일어나니 장작이 하나 더 올라가 있더군요. 눈 위에 발자국은 없고요.", "jonas"), _say("리제", "요정이에요?", "liese"), _say("sebas", "비슷합니다. 요정보다 편식이 심하지요.", "smile")])
	var fx: Dictionary = LieThread.outcomes(_run, "jonas")
	steps.append({"do": "choice", "who": "요나스", "portrait": "jonas", "text": "잠결에, 누가 옆에 앉아 있던 것 같았습니다. 은색 머리였는데… 꿈이겠지요?", "options": [
		{"name": "Visit_dream", "text": LieThread.option_text(_run, "「꿈이야. 여기선 다들 잘 자.」", fx.dream), "on": func() -> Array:
			var last: Dictionary = _end("dream")
			return [_say("mirabel", "꿈이야. 여기선 다들 잘 자.", "smug"), _say("요나스", "좋은 꿈이었습니다. 깨기 싫을 만큼요.", "jonas"),
				_say("", "한나가 고개를 숙이고, 리제는 손을 흔듭니다. 미라벨은 흔들어 줄 뻔합니다."), last]},
		{"name": "Visit_known", "text": LieThread.option_text(_run, "「…불이 꺼져 가길래.」", fx.known), "on": func() -> Array:
			var last: Dictionary = _end("known")
			return [_say("mirabel", "…불이 꺼져 가길래.", "troubled"), _say("", "요나스는 미라벨의 얼굴을 봅니다. 해가 있는데도 처마 밑에서 나오지 않는 발끝을 봅니다."),
				_say("요나스", "…예. 그럼 꿈으로 해 두겠습니다. 평생 꿈이라고 하겠습니다.", "jonas"), last]}]})
	return steps
