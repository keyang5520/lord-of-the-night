class_name BaronAuditScene
extends AuditScene
## 새 이야기의 7일 저녁 (C-260 2장): 감찰관의 마차 뒤로 케일 남작이 꺼지지 않는 등불을 들고 옴.
## 신분 확인 · 장부 · 마을은 AuditScene 그대로. 밤에는 식탁에서 속인다 / 남작의 마차를 뒤진다 / 일찍 잔다. 셋 다 8일로 이어짐.
## 식탁의 첫 물음은 1일 저녁에 고른 핑계 (LieThread). 미라벨은 자기 집 등불을 보자마자 알아보지만 말하지 못함.
## 남긴 깃발 (field_flags): audit7:alibi vouched · kept · broken · audit7:orders 명령서 · audit7:powder 화약 자국 · audit7:lamp 긁힌 문장 · audit7:asked 남작에게 되물음

const DIARY: String = "미라벨의 일기: 「우리 집 등이 우리 집에 왔다. 남의 손에 들려서. 나는 따뜻해 보인다고 말해 주었다.」"
## 마차에서 뒤질 곳: 깃발 · 본 것
const CART: Array[Dictionary] = [
	{"id": "orders", "find": "접힌 명령서 한 장. 「8일 밤, 잿불 마을 성문. 선발대는 가볍게.」", "gain": "내일 밤 어디로 올지 알았습니다. (8일 밤 웨이브마다 적 −1)"},
	{"id": "powder", "find": "판자 틈에 검은 가루. 화약입니다. 큰길 쪽 진흙도 묻어 있습니다.", "gain": "세바스가 그 길목에 덫을 놓아 두겠답니다. (8일 밤 덫 2개)"},
	{"id": "lamp", "find": "받침의 문장을 누가 칼로 긁어 냈습니다. 그 아래 붉은 초승달이 비칩니다.", "gain": "지운다고 남의 것이 되지는 않습니다. 이제 증거가 있습니다."},
]


func _flags() -> Dictionary:
	return GameStore.now.run.field_flags


func _kas() -> bool:
	return GameStore.now.run.hunter_list.any(func(h: Dictionary) -> bool: return String(h.get("named", "")) == "h_kas")


## 문 앞에 섬 + 남작
func _stand(with_guests: bool) -> Array:
	var steps: Array = super(with_guests)
	if with_guests and not bool(_t.audit.result.get("done", false)):  # 8일 아침에는 남작의 마차가 먼저 떠나고 없음
		steps.append({"do": "actor", "id": "baron", "at": _baron_spot(), "sprite": "baron_day"})
	return steps


func _baron_spot() -> Vector2:
	return _spot([Vector2(-1.4, 2.6), Vector2(-1.4, 3.4), Vector2(0, 4.2), Vector2(2.4, 3.0)])


func arrive() -> CutsceneData:
	var d: CutsceneData = super()
	_t.audit.result["baron"] = ""
	var at: int = 0
	while at < d.steps.size() and not (String(d.steps[at].do) == "say" and String(d.steps[at].who) == "luka"):
		at += 1
	var steps: Array = d.steps.slice(0, at + 1)
	steps.append_array(_baron_comes())
	steps.append_array(d.steps.slice(at + 1))
	d.steps = steps
	return d


func _baron_comes() -> Array:
	var inward: Array = _road.duplicate()
	inward.reverse()
	inward = inward.filter(func(p: Vector2) -> bool: return p.distance_to(_road[0]) > 3.4)
	inward.append(_baron_spot())
	return [{"do": "caption", "text": "마차가 한 대 더 섭니다"},
		{"do": "actor", "id": "baron", "at": inward[0], "sprite": "baron_day"},
		{"do": "walk", "id": "baron", "path": inward, "follow": false},
		{"do": "caption", "text": ""},
		_say("baron", "베르톨트 케일이오. 이웃이 될지도 모르는 분인데, 얼굴은 봐야지."),
		_say("", "바람이 붑니다. 남작이 든 등불은 흔들리지 않습니다."),
		_say("baron", "기사단에서 받은 귀한 등입니다. 어떤 바람에도 안 꺼지지요."),
		{"do": "panel", "build": _lamp_panel.bind("gold", "받침에 문장이 있던 자리가 긁혀 나가 있습니다.")},
		_say("mirabel", "(…우리 집 성문에 걸려 있던 등이다.)", "angry"),
		_say("", "세바스가 찻잔을 내려놓습니다. 받침과 부딪히는 소리가 납니다. 백 년 동안 한 번도 난 적 없는 소리입니다."),
		_say("mirabel", "콜록… 참, 따뜻해 보이네요.", "cough"),
		_say("baron", "이런 깊은 숲에서 길을 찾는 건 제 특기였지요."),
		_say("", "미라벨은 아무 대답도 하지 않습니다.")]


func _lamp_panel(box: VBoxContainer, done: Callable, look: String, text: String) -> void:
	box.add_child(GateLampArt.new(look))
	var l: Label = _label(box, text, 15, CozyTheme.INK)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_next(box, done)


func _tour(res: Dictionary) -> Array:
	return [{"do": "leave", "id": "baron"}] + super(res)


# ── 밤 고르기 ─────────────────────────────────────────

func _night_options() -> Array:
	var audit: AuditLogic = _t.audit
	var r: BaronRules = BaronRules.kept()
	return [
		{"name": "NightDine", "text": "식탁에서 속인다: 남작 곁에 앉아 질문 셋에 답합니다 (밤 점수 최대 20 · 말이 어긋나면 위험)", "on": func() -> Array:
			audit.choose_night("dine")
			return [{"do": "tone", "color": NIGHT}, {"do": "caption", "text": "저녁 식사 · 영주 집 식당"}] + _go_in() + [{"do": "backdrop", "bg": "supper", "lamp": "sill", "guest": "otto"}] + _question(0)},
		{"name": "NightCart", "text": "남작의 마차를 뒤진다: 창가의 등불 빛을 피해 세 곳을 뒤집니다 (들키면 위험)", "on": func() -> Array:
			_log(audit.choose_night("cart"))
			var steps: Array = [{"do": "tone", "color": NIGHT}] + _go_in() + [{"do": "caption", "text": "한밤 · 남작의 마차"}, _say("", "모두 잠든 뒤, 미라벨이 뒷문으로 나갑니다. 마차 안에서 등불이 혼자 타고 있습니다.")]
			if _kas():
				steps.append(_say("h_kas", "마부는 내가 재워 뒀어. 천천히 봐."))
			return steps + _search()},
		{"name": "NightRest", "text": "일찍 잔다: 아무 일도 없습니다 (다음 밤 영주 최대 HP +%d%%)" % r.sleep_hp_pct, "on": func() -> Array:
			var line: String = audit.choose_night("rest")
			GameStore.now.run.pending_hp_penalty -= r.sleep_hp_pct
			_log(line)
			return [{"do": "tone", "color": NIGHT}] + _go_in() + [_say("mirabel", "콜록… 저는 먼저 누울게요.", "cough"), _say("", "세바스가 손님방 문을 하나씩 닫습니다.")] + _part()},
	]


## 손님들이 집 안으로
func _go_in() -> Array:
	var steps: Array = [{"do": "walk", "id": "otto", "path": [_road[0] + Vector2(0, 0.3)], "trail": "luka", "follow": false}]
	for id: String in ["otto", "luka", "baron", "sebas", "mirabel"]:
		steps.append({"do": "leave", "id": id})
	return steps


## 마차에 오르기 전 남작의 한마디 (왜 창을 보내나: 땅 · 의심). 바르그를 이미 이긴 판엔 선발대가 안 오니 없음
func _last_word() -> Array:
	if _flags().has(Flags.GATE + "east"):
		return []
	return [_say("", "남작이 마부에게 낮게 말합니다. 창은 닫혀 있지만, 미라벨은 귀가 밝습니다."),
		_say("baron", "장부에 오르면 저 땅은 영영 남의 것이야. 잉크가 마르기 전에 되찾는다."),
		_say("baron", "…그리고 저 아가씨, 내 등을 보고 따뜻해 보인다더군. 눈은 안 그랬는데. 큰길에 전해라. 걸음 빠른 놈들부터.")]


## 세 갈래가 모이는 끝: 남작의 마차가 먼저 떠나고, 미라벨은 창가에서 등불을 봄
func _part() -> Array:
	var out: Array = _road.filter(func(p: Vector2) -> bool: return p.distance_to(_road[0]) > 2.4)
	_t.day_report.append(DIARY)
	_log(DIARY)
	return [{"do": "caption", "text": "새벽녘 · 창밖"}, {"do": "actor", "id": "baron", "at": out[0], "sprite": "baron_day"}] + _last_word() + [
		{"do": "walk", "id": "baron", "path": out, "follow": false}, {"do": "leave", "id": "baron"},
		_say("", "남작의 마차가 먼저 떠납니다. 숲길 끝까지, 등불 하나가 흔들리지 않고 멀어집니다."),
		_say("mirabel", "저 등 밑에서 책을 읽었어. 이백 년쯤. 바람이 불어도 안 꺼지니까.", "troubled"),
		_say("sebas", "압니다. 제가 밤마다 기름을 채웠습니다. …오늘 드시면, 감찰관이 시신을 하나 더 적습니다.", "stern"),
		_say("mirabel", "알아. …그래서 따뜻해 보인다고 했잖아.", "angry")] + road("window") + [{"do": "caption", "text": ""}]


# ── 식탁 ──────────────────────────────────────────────

## 오토의 질문 둘은 AuditScene 그대로, 셋째는 남작이 물음
func _question(i: int) -> Array:
	if i == 0:
		return _alibi_question()
	if i == 1:
		return [_say("", "마늘 수프가 나옵니다. 세바스가 아가씨 몫까지 조용히 비웁니다. 두 그릇째에도 표정이 없습니다.")] + _seen_hands() + super(i)
	if i > 2:
		_log("오토와 남작과 저녁을 함께했습니다. (밤 %d점)" % int(_t.audit.result.night_score))
		var luka: String = "감찰관님 가방엔 기사단 명령서가 있어요. 변경 마을마다 다 보는 거예요. …그냥 알고 계시라고요."
		_log("식사 뒤 루카가 몰래 다가옵니다. 루카: 「%s」" % luka)
		return [_say("otto", "잘 먹었소. 결과는 내일 아침에."), _say("", "식사 뒤, 루카가 몰래 다가옵니다."), _say("luka", luka), {"do": "backdrop", "bg": ""}] + _part()
	var r: BaronRules = BaronRules.kept()
	var run: RunState = GameStore.now.run
	var steps: Array = [{"do": "backdrop", "bg": "supper", "lamp": "table"}, _say("", "남작이 등불을 식탁 가운데에 내려놓습니다.")]
	if _kas():
		steps.append(_say("h_kas", "(뒤에서 접시를 치우며, 작게) 아팠다고 해. 거짓말은 짧을수록 싸."))
	var options: Array = [
		{"name": "BaronSafe", "text": "「앓아누워 있었지요. 지금처럼.」\n%s" % ChoiceFx.text({}), "on": func() -> Array:
			_t.audit.answer_baron("safe", 0)
			return [_say("mirabel", "앓아누워 있었지요. 지금처럼. 콜록.", "cough")] + road("table") + [_say("baron", "…그러셨군요. 몸조심하십시오.")] + _question(3)},
		{"name": "BaronOdd", "text": "「그 성 이야기는 처음 듣네요.」\n%s" % ChoiceFx.text({"night": "8일 선발대가 물결마다 하나씩 줄어듦", "suspicion": r.odd_suspicion}, _t), "on": func() -> Array:
			_t.audit.answer_baron("odd", r.odd_suspicion)
			_flags()[Flags.AUDIT7 + "odd"] = true
			return [_say("mirabel", "그 성 이야기는 처음 듣네요."), _say("baron", "처음이라. 온 나라가 아는 불인데 말입니다."), _say("", "남작이 등을 기댑니다. 이런 아가씨에게 병사를 다 보낼 것까지는 없겠다는 얼굴입니다.")] + _question(3)},
		{"name": "BaronAsk", "text": "「남작님은 어디 계셨나요?」\n%s" % ChoiceFx.text({"night": "8일 선발대가 서둘러 와 HP −%d%%" % roundi((1.0 - r.asked_vanguard_hp) * 100.0), "suspicion": r.ask_suspicion}, _t), "on": func() -> Array:
			_t.audit.answer_baron("bold", r.ask_suspicion)
			_flags()[Flags.AUDIT7 + "asked"] = true
			return [_say("mirabel", "남작님은 어디 계셨나요?", "smug"), _say("", "남작이 들던 잔을 내려놓습니다. 대답은 없습니다.")] + _question(3)}]
	if LieThread.trust(run) >= LieThread.TRUST_MAX:  # 세 번 다 같은 말을 한 보람: 되물으면서도 다치지 않음
		options.push_front({"name": "BaronVillage", "text": "「마을 사람들에게 물어보세요.」 (%s)\n%s" % [LieThread.trust_text(run), ChoiceFx.text({"night": "8일 선발대가 서둘러 와 HP −%d%%" % roundi((1.0 - r.asked_vanguard_hp) * 100.0), "suspicion": -_t.rules.lie_hard_cut})], "on": func() -> Array:
			_t.audit.answer_baron("safe", 0)
			_flags()[Flags.AUDIT7 + "asked"] = true
			var down: int = LieThread.move(run, -_t.rules.lie_hard_cut, "마을이 대신 답함")
			_log("식탁: 마을이 대신 답했습니다. (의심 %+d)" % down)
			return [_say("mirabel", "저는 자주 헷갈려서요. 마을 사람들에게 물어보세요.", "smug"), _say("", "부엌 문이 열립니다. 문 뒤에 온 마을이 서 있습니다. 귀를 대고 있던 모양 그대로."),
				_say("tobin", "그 밤이요? 「%s」!" % LieThread.said(run)), _say("", "「그 전날도요!」 「태어나실 때부터요!」 아무도 시키지 않은 말까지 나옵니다."),
				_say("tobin", "그런데 남작님은 그 밤에 어디 계셨어요?"), _say("", "남작이 들던 잔을 내려놓습니다. 대답은 없습니다. 오토의 펜이 그것을 적습니다. (의심 %+d)" % down)] + _question(3)})
	steps.append({"do": "choice", "who": "baron", "ask": 3, "text": "하나 더. 붉은달 성이 불타던 밤에는, 어디 계셨습니까?", "options": options})
	return steps


## 첫 물음: 남작이 첫날 밤 핑계를 글자 그대로 되물음. 지키면 토빈이 거들고, 바꾸면 두 말을 나란히 읊음
func _alibi_question() -> Array:
	var run: RunState = GameStore.now.run
	var steps: Array = [_say("", "오토가 수저를 들기도 전에, 남작이 먼저 입을 엽니다.")]
	var words: Dictionary = {"sick": "「열이 나서 누워 있었어요. 뒷문은 모르겠어요.」", "pray": "「기도하러 뒤뜰에 나갔어요.」", "sleep": "「일찍 잠들어서, 저는 모르는 일이에요.」"}
	var options: Array = []
	for id: String in LieThread.ALIBIS:
		options.append({"name": "Alibi_" + id, "text": words[id], "on": _alibi_answer.bind(id)})
	steps.append({"do": "choice", "who": "baron", "ask": 1, "text": LieThread.table_question(run), "options": options})
	return steps


## 놓친 목격자가 있으면 (전투 → 낮의 반응 → 식탁): 남작이 세어 온 수와 부엌의 반응
func _seen_hands() -> Array:
	var said: Array[String] = LieThread.table_witness(GameStore.now.run)
	return [_say("baron", said[0]), _say("", said[1])] if not said.is_empty() else []


func _alibi_answer(id: String) -> Array:
	var run: RunState = GameStore.now.run
	var res: Dictionary = LieThread.answer_table(run, id)
	var steps: Array = []
	if bool(res.vouch):
		_log("식탁: 첫날 한 말을 지켰고, 토빈이 거들었습니다. (의심 %+d)" % int(res.suspicion))
		steps = [_say("mirabel", {"sick": "콜록… 정말이에요. 천장이 빙빙 돌았어요.", "pray": "정말이에요. 무릎이 아직 아파요.", "sleep": "정말이에요. 꿈도 안 꿨어요."}[id], "cough"),
			_say("", "부엌 문이 벌컥 열립니다."),
			_say("tobin", "맞습니다! 제가 문 앞에 죽도 갖다 놨는걸요! 한 숟갈도 안 드셨어요! 그만큼… 그만큼 그러셨다고요!"),
			_say("baron", "…영주님은 좋은 마을을 두셨군."),
			_say("", "등불은 흔들리지 않습니다. 남작의 숟가락은 조금 흔들립니다.")]
	elif bool(res.ok):
		_log("식탁: 첫날 한 말을 지켰지만, 거드는 사람은 없었습니다.")
		steps = [_say("mirabel", "콜록… 첫날 한 말이 맞아요. 저는 자주 헷갈려요.", "cough"),
			_say("", "부엌 문틈에서 토빈이 입을 벌렸다가, 다시 닫습니다. 두 말을 다 들은 얼굴입니다."),
			_say("baron", "그러시겠지요. 앓는 분들은 원래 말이 여럿이니.")]
	else:
		_log("식탁: 남작 앞에서 말을 바꿨습니다. (의심 %+d)" % int(res.suspicion))
		steps = [_say("mirabel", "%s." % {"sick": "콜록, 열이 나서 누워 있었어요", "pray": "그게… 기도하고 있었어요", "sleep": "그게… 일찍 잠들었어요"}[id], "flustered"),
			_say("baron", "적어 두시오, 서기관. 첫날에는 「%s」." % LieThread.said(run)),
			_say("baron", "오늘은 「%s」." % LieThread.ALIBI[id].said),
			_say("luka", "저, 저는… 네. 두 줄로 적을게요."),
			_say("", "펜 긁는 소리만 납니다. 부엌 쪽은 조용합니다.")]
	return steps + _question(1)


# ── 마차 ──────────────────────────────────────────────

## 등불 빛을 피해 가방 · 바닥 · 등불을 뒤짐 (C-308). 끝나면 본 것을 하나씩 말함
func _search() -> Array:
	return [{"do": "panel", "build": _cart_panel}]


func _cart_panel(box: VBoxContainer, done: Callable) -> void:
	var r: BaronRules = BaronRules.kept()
	var help: Label = _label(box, "곳곳을 누르고 있으면 뒤집니다. 창가의 등불 빛이 오면 손을 떼고 숨으세요.", 15, CozyTheme.INK)
	help.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var game := CartSearch.new(r, r.cart_seconds + (r.cart_kas_seconds if _kas() else 0.0))
	game.ended.connect(func(found: Array[String], caught: int) -> void: done.call(_searched(found, caught)))
	box.add_child(game)
	var leave := Button.new()
	leave.name = "CartLeave"
	leave.text = "그만 돌아간다"
	leave.focus_mode = Control.FOCUS_NONE
	leave.custom_minimum_size = Vector2(0, 38)
	CozyTheme.style_button(leave, CozyTheme.PAPER2, 8.0)
	leave.pressed.connect(game.finish)
	box.add_child(leave)


func _searched(found: Array[String], caught: int) -> Array:
	var steps: Array = []
	for spot: Dictionary in CART:
		if not found.has(String(spot.id)):
			continue
		_flags()[Flags.AUDIT7 + String(spot.id)] = true
		_log("남작의 마차: %s %s" % [spot.find, spot.gain])
		if spot.id == "lamp":
			steps.append({"do": "panel", "build": _lamp_panel.bind("crest", String(spot.find))})
		else:
			steps.append(_say("", String(spot.find)))
		steps.append(_say("", String(spot.gain)))
	if found.is_empty():
		steps.append(_say("", "아무것도 찾지 못했습니다."))
	if caught == 0:
		return steps + [_say("", "안채에서 문 여는 소리가 납니다. 돌아갈 때입니다.")] + _part()
	var worry: int = BaronRules.kept().cart_suspicion * caught
	_t.audit.result.caught = true
	_t.secret.add(worry, "남작의 마차")
	_log("마차 옆에서 등불 빛에 들켰습니다. (의심 +%d)" % worry)
	return steps + [_say("", "창가의 등불이 멈춥니다. 남작이 이쪽을 봅니다."), _say("mirabel", "콜록… 바람을 쐬러 나왔어요.", "cough"), _say("", "남작은 아무 말 없이 창을 닫습니다. (의심 +%d)" % worry)] + _part()
