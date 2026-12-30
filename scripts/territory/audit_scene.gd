class_name AuditScene
extends RefCounted
## 7일 제국 감찰 연출 (C-209, day-play.md 12장): 「관과 책상」처럼 영지 지도 위에서 캐릭터가 걷고 아래 대화창으로 말함 (MapCutscene 재생).
## arrive() = 7일 18:00 오토 · 루카 도착 → 신분 확인 → 장부 → 영지 전체 둘러봄 → 밤 고르기 → 저녁 식사 질문.
## farewell() = 8일 아침 등급 → 영지 이름 / 아침 식사 → 떠남. 점수 · 결과 계산은 AuditLogic, 여기는 단계표만 만듦.

const GOLD: Color = CozyTheme.WARN
const EVENING: Color = Color(0.9, 0.45, 0.2, 0.12)
const NIGHT: Color = Color(0.1, 0.12, 0.35, 0.38)
## 걸어 들어오는 길이 (칸)
const ENVOY_ART: String = "residents/guard"
const WALK_CELLS: int = 9
const NAMES: Dictionary = {"오토": "otto", "루카": "luka", "세바스": "sebas", "미라벨": "mirabel"}

var _scene: TerritoryScene
var _t: TerritoryLogic
## 영주 집 문 앞에서 밖으로 가는 길 (영주 집 가운데에서 떨어진 칸, 문 앞이 처음)
var _road: Array = []


func _init(scene: TerritoryScene, territory: TerritoryLogic) -> void:
	_scene = scene
	_t = territory
	_road = _find_road()


## 문 앞 → 바깥 길: 아래 · 옆 여러 곳 중 걸어갈 수 있는 첫 곳, 없으면 곧장 아래
func _find_road() -> Array:
	var door: Vector2i = _t.logistics.door(Logistics.CASTLE)
	for off: Vector2i in [Vector2i(0, 11), Vector2i(3, 11), Vector2i(-3, 11), Vector2i(9, 8), Vector2i(-9, 8), Vector2i(12, 3), Vector2i(-12, 3)]:
		var path: Array[Vector2i] = _t.logistics.path_for_lord(door, door + off)
		if path.size() < 5:
			continue
		var out: Array = [_rel(door)]
		for c in path.slice(0, WALK_CELLS):
			out.append(_rel(c))
		return out
	return range(WALK_CELLS).map(func(i: int) -> Vector2: return _rel(door + Vector2i(0, i)))


func _rel(cell: Vector2i) -> Vector2:
	return Vector2(cell) + Vector2(0.5, 0.7) - _t.castle_center()


func _data(steps: Array) -> CutsceneData:
	var d := CutsceneData.new()
	d.id = "audit"
	d.walk_speed = 3.2
	d.end_view = "territory"
	d.steps = steps
	d.maker = self
	return d


func _say(who: String, text: String, face: String = "") -> Dictionary:
	return {"do": "say", "who": who, "portrait": face, "text": text}


## 「7년 뒤」의 조각 (LieThread.ROAD) → 대사 단계
func road(key: String) -> Array:
	return (LieThread.ROAD[key] as Array).map(func(l: Array) -> Dictionary: return _say(String(l[0]), String(l[1]), String(l[2])))


## 「이름: 「말」」 줄 → 그 사람 대사 (이름이 없으면 해설)
func _line(line: String) -> Dictionary:
	for n: String in NAMES:
		if line.begins_with(n + ":"):
			return _say(NAMES[n], line.substr(n.length() + 1).strip_edges(), "cough" if n == "미라벨" else "")
	return _say("", line)


## 문 앞 자리 중 건물에 안 겹치는 첫 곳 (다 막혔으면 첫 곳)
func _spot(offs: Array) -> Vector2:
	for off: Vector2 in offs:
		var cell := Vector2i(((_road[0] as Vector2) + off + _t.castle_center()).floor())
		if _t.logistics.lord_walkable(cell):
			return _road[0] + off
	return _road[0] + offs[0]


## 문 앞에 섬 (미라벨은 문 앞 · 세바스는 곁 · 손님은 그 아래)
func _stand(with_guests: bool) -> Array:
	var steps: Array = [{"do": "hide_people"},
		{"do": "actor", "id": "sebas", "at": _spot([Vector2(1.3, 0), Vector2(0, -1.3), Vector2(-1.3, 0)]), "sprite": "sebas"},
		{"do": "actor", "id": "mirabel", "at": _road[0], "sprite": "lord"}]
	if with_guests:
		steps.append({"do": "actor", "id": "otto", "at": _road[0] + Vector2(0, 2.2), "sprite": "otto"})
		steps.append({"do": "actor", "id": "luka", "at": _spot([Vector2(1.2, 2.4), Vector2(-1.2, 2.4), Vector2(0, 3.5), Vector2(1.2, 3.2)]), "sprite": "luka"})
	return steps


## 바깥 → 문 앞으로 걸어 들어오는 길 (손님은 문 앞 두 칸 아래에 섬)
func _inward() -> Array:
	var inward: Array = _road.duplicate()
	inward.reverse()
	inward[-1] = _road[0] + Vector2(0, 2.2)
	if inward.size() > 2:  # 문 앞 두 칸은 이미 지났으면 뺌
		inward = inward.filter(func(p: Vector2) -> bool: return p == inward[-1] or p.distance_to(_road[0]) > 2.4)
	return inward


# ── 4일 아침: 남작의 사자 ────────────────────────────────

## 걸어 들어와 땅을 내놓으라고 하고 돌아감. 고르기는 없음 (이어지는 4일 심부름에서 고름)
func envoy() -> CutsceneData:
	var inward: Array = _inward()
	var outward: Array = inward.duplicate()
	outward.reverse()
	outward.remove_at(0)
	var lady: Vector2 = _spot([Vector2(1.3, 0), Vector2(-1.3, 0), Vector2(0, 2.0)])
	var story: Callable = _scene.the_run.rescue_log.story_text  # 이야기가 밀린 판은 날짜도 밀림
	var steps: Array = [{"do": "hide_people"}, {"do": "actor", "id": "sebas", "at": _road[0], "sprite": "sebas"},
		{"do": "actor", "id": "envoy", "at": inward[0], "sprite": ENVOY_ART}, {"do": "camera", "at": (inward[0] as Vector2).lerp(_road[0] as Vector2, 0.5)},
		{"do": "walk", "id": "envoy", "path": inward, "follow": false}, {"do": "face", "id": "envoy", "dir": Vector2(0, -1)},
		_say("sebas", "동쪽에서 사람이 왔습니다. 케일 남작의 문장이군요."),
		_say("envoy", "이 땅은 본디 남작령이오. 성읍에 들어온 개간 신청서는 남작님 눈도 지나가지요."),
		_say("sebas", "신청서를 내며 옛 장부를 봤습니다. 세금 낼 때는 없는 마을이라 하셨더군요. 남작님 서명으로요.", "smile"),
		_say("envoy", story.call("…무단 정착으로 고발했소. 7일에 감찰관과 함께 남작님도 오실 거요. 그 집 지하에 있던 사람도 돌려보내시오.")),
		{"do": "walk", "id": "envoy", "path": outward, "follow": false}, {"do": "leave", "id": "envoy"},
		{"do": "actor", "id": "mirabel", "at": lady, "sprite": "lord"},
		{"do": "face", "id": "mirabel", "dir": (_road[0] as Vector2) - lady}, {"do": "wait", "sec": 0.4},
		_say("mirabel", "지하는 어떻게 알지? 감찰관한테 이를까?", "angry"),
		_say("sebas", "누가 먼저 다녀갔군요. 지하 이야기는 꺼내지 마시지요. 보자고 하면 관부터 보입니다.", "stern")]
	return _data(steps)


# ── 6일 저녁: 식탁 연습 ─────────────────────────────────

## 세바스가 감찰관 흉내로 에버른 가 셋을 물음. 외운 것은 7일 신분 확인에서 저절로 맞음
func practice() -> CutsceneData:
	var steps: Array = [{"do": "tone", "color": EVENING}, {"do": "caption", "text": "%d일 저녁 · 식탁 연습" % _t.day}, {"do": "camera", "at": _road[0]},
		_say("sebas", "내일은 식탁에서 물을 겁니다. 제가 감찰관을 해 보겠습니다."), _say("", "세바스가 콧수염 자리에 손가락을 하나 얹습니다. 놀랄 만큼 닮았습니다.")]
	return _data(steps + _practice_ask(0))


func _practice_ask(i: int) -> Array:
	if i >= AuditLogic.STUDY_ORDER.size():
		var line: String = _t.audit.finish_study(_t.day)
		_log(line)
		return [_say("sebas", "됐습니다. 이제 에버른 가를 아가씨보다 잘 아는 사람은 죽은 사람들뿐입니다." if _t.audit.studied.size() == i else "모르는 것은 기침으로 넘기십시오. 세 번까지입니다."), _say("", line), {"do": "caption", "text": ""}]
	var card: String = AuditLogic.STUDY_ORDER[i]
	var s: Dictionary = AuditLogic.STUDY[card]
	return [{"do": "choice", "who": "sebas", "text": String(s.q), "options": (s.options as Array).map(func(o: String) -> Dictionary:
		return {"name": "Study_%d" % (s.options as Array).find(o), "text": o, "on": func() -> Array: return [_line(_t.audit.study(card, o))] + _practice_ask(i + 1)})}]


# ── 7일 18:00 ─────────────────────────────────────────

func arrive() -> CutsceneData:
	var audit: AuditLogic = _t.audit
	var res: Dictionary = audit.start()
	var inward: Array = _inward()
	var steps: Array = [{"do": "tone", "color": EVENING}, {"do": "caption", "text": "%d일 저녁 · 제국 감찰" % _t.rules.audit_day}]
	steps.append_array(_stand(false))
	steps.append_array([{"do": "actor", "id": "luka", "at": inward[0] + Vector2(0.8, 0.8), "sprite": "luka"},
		{"do": "actor", "id": "otto", "at": inward[0], "sprite": "otto"},
		{"do": "camera", "at": inward[0]},
		{"do": "walk", "id": "otto", "path": inward, "trail": "luka"},
		{"do": "caption", "text": ""},
		_say("sebas", "먼 길 오셨습니다, 감찰관님. 아가씨께서 몸이 약하셔서… 안에서 모시겠습니다."),
		_say("otto", "제국 서기관 오토요. 길게 걸리진 않소. 장부와 마을, 그리고 하룻밤이면 되지."),
		_say("luka", "저… 저는 적기만 해요. 신경 쓰지 마세요.")])
	var card: String = audit.identity_card()  # C-136 신분 확인 (점수 없음)
	var study: Dictionary = AuditLogic.STUDY[card]
	var ask: String = "서류상 미라벨 에버른 아가씨… 확인 삼아 하나만 묻지요. " + String(study.ask)
	if audit.studied.has(card):  # 외웠으면 저절로 바르게 답함
		steps.append(_say("otto", ask))
		steps.append_array(audit.answer_identity("").map(_line))
	else:
		steps.append({"do": "choice", "who": "otto", "text": ask, "options": (study.options as Array).map(func(o: String) -> Dictionary:
			return {"name": "Identity_" + o, "text": o, "on": func() -> Array: return audit.answer_identity(o).map(_line)})})
	steps.append(_say("", "오토가 장부를 넘깁니다."))
	steps.append({"do": "panel", "build": _ledger_panel.bind(res)})
	if GameStore.now.run != null and GameStore.now.run.recruited.has(NightMapLogic.VOLK):  # 볼크 (C-132): 점수 영향 없음, 한 줄만
		steps.append(_say("otto", "대장장이는 어디 갔소? 징집 명부엔 있던데."))
		steps.append(_say("", "세바스가 장부 한 장을 조용히 넘깁니다."))
	steps.append(_say("otto", "좋소. 이제 마을을 봅시다. 구석까지 전부."))
	steps.append_array(_tour(res))
	steps.append({"do": "panel", "build": _village_panel.bind(res)})
	steps.append({"do": "choice", "who": "sebas", "text": "감찰관님은 오늘 밤 손님방에서 묵으십니다. 아가씨, 어떻게 할까요?", "options": _night_options()})
	return _data(steps)


## 영지 전체를 카메라로 둘러봄: 눈에 띈 곳마다 꼬리표 → 문 앞으로
func _tour(res: Dictionary) -> Array:
	var center: Vector2 = _t.castle_center()
	var steps: Array = [{"do": "leave", "id": "otto"}, {"do": "leave", "id": "luka"}, {"do": "leave", "id": "sebas"}, {"do": "leave", "id": "mirabel"},
		{"do": "show_people"}, {"do": "caption", "text": "감찰관이 영지 전체를 둘러봅니다"}]
	for s: Dictionary in _t.audit.village_spots(res.walk):
		var at: Vector2 = (s.cell as Vector2) - center
		steps.append_array([{"do": "pan", "to": at, "sec": 0.7}, {"do": "mark", "at": at, "text": s.text, "color": CozyTheme.GOOD if s.good else CozyTheme.BAD},
			{"do": "wait", "sec": 0.9}, {"do": "mark"}])
	steps.append({"do": "pan", "to": _road[0] + Vector2(0, 1), "sec": 0.7})
	steps.append({"do": "caption", "text": ""})
	steps.append_array(_stand(true))
	if bool(res.get("trap", false)):  # 6일 밤 못 치운 남작의 덫 (C-137)
		steps.append_array([_say("otto", "…이건 뭐요? 피 묻은 은잔이 든 상자로군."),
			_say("sebas", "도적들이 버린 것이겠지요. (마을 −8 · 의심 +%d)" % _t.rules.audit_trap_suspicion, "stern")])
	return steps


## 7일 밤에 고를 것들 (BaronAuditScene이 채움)
func _night_options() -> Array:
	return []


## 저녁 식사에서 오토가 묻는 것 (답을 누르면 다음 질문. 첫째 · 셋째는 BaronAuditScene)
func _question(i: int) -> Array:
	var list: Array[Dictionary] = _t.audit.questions()
	var q: Dictionary = list[i]
	return [_say("sebas", "아가씨… 아니, 주인님, 와인을 더 드릴까요?"), _say("otto", "…아가씨?"), _say("sebas", "집안 호칭입니다. 오래된 집안이라서요.", "sigh"),  # 세바스의 말실수 (C-060 2장)
		{"do": "choice", "who": "otto", "text": String(q.q), "ask": i + 1,
			"options": [{"name": "Answer", "text": String(q.answer) + ("" if q.ok else "  ✖"), "on": _question.bind(i + 1)}]}]


# ── 8일 아침 ──────────────────────────────────────────

func farewell() -> CutsceneData:
	var res: Dictionary = _t.audit.result
	var steps: Array = [{"do": "tone", "color": Color(0, 0, 0, 0)}, {"do": "caption", "text": "%d일 아침 · 감찰 결과" % (_t.rules.audit_day + 1)}]
	steps.append_array(_stand(true))
	steps.append({"do": "camera", "at": _road[0] + Vector2(0, 1)})
	steps.append(_say("otto", "하룻밤 잘 묵었소. 장부는 다 적었습니다."))
	steps.append({"do": "panel", "build": _grade_panel.bind(res)})
	steps.append({"do": "caption", "text": ""})
	if String(res.grade) != "C":
		steps.append(_say("otto", "평범하군요. 아주 평범해요. …그게 더 수상하지만." if String(res.grade) == "S" else "평범하군요. 정식 영지로 올리겠습니다."))
		steps.append(_say("otto", "이름이 뭡니까?"))
		steps.append({"do": "panel", "build": _name_panel})
		return _data(steps)
	steps.append(_say("", "오토가 장부에 뭔가를 길게 적습니다. 영지 등록은 보류입니다."))
	steps.append(_say("otto", "이름은 다음에 정하시오. 세금은 이름이 없어도 걷습니다. 내일 새벽부터요."))
	steps.append({"do": "choice", "who": "sebas", "portrait": "stern", "text": "(작게) 감찰관님을 아침 식사에 모실까요?", "options": [
		{"name": "BreakfastYes", "text": "예 (피 +%d · 의심 +%d · %d일 동안 면접 −%d)" % [_t.rules.dine_blood, _t.rules.dine_suspicion, _t.rules.gate_dine_days, _t.rules.gate_dine_penalty], "on": func() -> Array:
			var line: String = _t.audit.breakfast(true)
			_log(line)
			return [{"do": "walk", "id": "otto", "path": [_road[0] + Vector2(0, 0.3)], "follow": false}, {"do": "leave", "id": "otto"}, {"do": "wait", "sec": 0.8},
				_say("", "감찰관은 그 뒤로 보이지 않습니다."), _say("sebas", "국경 길은 험하지요. 아주 험합니다.", "smile")] + _go_away("luka")},
		{"name": "BreakfastNo", "text": "아니오 (의심 +%d · 등록 보류)" % _t.rules.refuse_suspicion, "on": func() -> Array:
			var line: String = _t.audit.breakfast(false)
			_log(line)
			return [_line(line)] + _go_away("otto", "luka")}]})
	return _data(steps)


## 온 길로 걸어 나감 → 세바스 끝 한마디
func _go_away(who: String, trail: String = "") -> Array:
	var out: Array = _road.filter(func(p: Vector2) -> bool: return p.distance_to(_road[0]) > 2.4)
	var steps: Array = []
	if not out.is_empty():
		steps.append({"do": "walk", "id": who, "path": out, "trail": trail, "follow": false})
	steps.append({"do": "leave", "id": who})
	if trail != "":
		steps.append({"do": "leave", "id": trail})
	steps.append(_line(String(_t.secret.table.after_line)))
	return steps


# ── 가운데 창 ─────────────────────────────────────────

func _label(box: Container, text: String, size: int, color: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	box.add_child(l)
	return l


## 왼쪽 글 · 오른쪽 숫자 한 줄
func _row(box: Container, left: String, right: String, color: Color, size: int = 15) -> void:
	var row := HBoxContainer.new()
	box.add_child(row)
	_label(row, left, size, color).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_label(row, right, size, color)


func _next(box: Container, done: Callable, text: String = "다음") -> void:
	var b := Button.new()
	b.name = "PanelNext"
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(0, 38)
	CozyTheme.style_button(b, CozyTheme.PAPER2, 8.0)
	b.pressed.connect(func() -> void: done.call(null))
	box.add_child(HSeparator.new())
	box.add_child(b)


func _ledger_panel(box: VBoxContainer, done: Callable, res: Dictionary) -> void:
	_row(box, "장부", "%d / 40" % int(res.ledger_score), GOLD, 20)
	box.add_child(HSeparator.new())
	for row: Dictionary in _t.audit.ledger():
		_row(box, "%s %s%s" % ["✔" if row.ok else "✖", row.text, "  (취향 ×%d)" % int(row.mult) if int(row.mult) > 1 else ""], String(row.value), CozyTheme.GOOD if row.ok else CozyTheme.BAD)
	_next(box, done)


func _village_panel(box: VBoxContainer, done: Callable, res: Dictionary) -> void:
	var step: int = _t.rules.audit_walk_step
	var clean: int = 2 if _t.audit.taste == "clean" else 1
	_row(box, "마을", "%d / 40" % int(res.walk_score), GOLD, 20)
	box.add_child(HSeparator.new())
	_row(box, "기본", str(_t.rules.audit_walk_base), CozyTheme.INK2)
	for side: String in ["plus", "minus"]:
		for key: String in res.walk[side]:
			var seen: int = int(((res.get("seen", {}) as Dictionary).get(side, {}) as Dictionary).get(key, 0))
			_row(box, key + (" %d" % seen if seen > 0 else ""), ("+%d" if side == "plus" else "−%d") % (step * int(res.walk[side][key]) * (clean if side == "plus" else 1)),
				CozyTheme.GOOD if side == "plus" else CozyTheme.BAD)
	_next(box, done)


func _grade_panel(box: VBoxContainer, done: Callable, res: Dictionary) -> void:
	_row(box, "감찰 결과 · %s등급" % String(res.grade), "%d점" % int(res.total), GOLD, 22)
	box.add_child(HSeparator.new())
	for r: Array in [["장부", res.ledger_score, 40], ["마을", res.walk_score, 40], ["밤", res.night_score, 20]]:
		_row(box, r[0], "%d / %d" % [int(r[1]), int(r[2])], CozyTheme.INK)
	var gold: int = int(_t.rules.audit_grade_gold.get(res.grade, 0))
	if gold > 0:
		_row(box, "받은 금화", "+%d" % gold, GOLD)
	if String(res.grade) == "S":
		_row(box, "제국 인장", "장터 −10%", GOLD)
	_next(box, done)


## 영지 이름 짓기 (S · A · B)
func _name_panel(box: VBoxContainer, done: Callable) -> void:
	var ideas: PackedStringArray = _t.secret.table.name_ideas
	_label(box, "영지 이름을 정하세요", 18, GOLD)
	var edit := LineEdit.new()
	edit.name = "EstateName"
	edit.max_length = 16
	edit.text = ideas[0] if not ideas.is_empty() else ""
	box.add_child(edit)
	(func() -> void:  # 뜨자마자 칠 수 있게: 커서 + 추천 이름을 통째로 고름 (C-291)
		if is_instance_valid(edit) and edit.is_inside_tree():
			edit.grab_focus()
			edit.select_all()).call_deferred()
	_label(box, "이름을 올리는 값: 금화 %d  (영지민 %d명 × %d, 가진 금화의 절반까지)\n내일 새벽부터 급료와 제국 세금이 영지민 한 명당 하루 금화 %d씩 나갑니다." % [  # 이름을 올리는 값 (C-308)
		_t.wages.found_fee(), _t.book.population(), _t.rules.found_fee_per_resident, _t.rules.empire_tax_per_resident], 14, CozyTheme.INK2).name = "FoundFee"
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	box.add_child(row)
	for idea in ideas:
		var b := Button.new()
		b.text = idea
		b.focus_mode = Control.FOCUS_NONE
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		CozyTheme.style_button(b, CozyTheme.PAPER2, 6.0)
		b.pressed.connect(func() -> void:
			edit.cancel_ime()  # 조합하던 글자가 추천 이름 뒤에 안 붙게
			edit.text = idea)
		row.add_child(b)
	var ok := Button.new()
	ok.name = "EstateNameOk"
	ok.text = "이 이름으로"
	ok.focus_mode = Control.FOCUS_NONE
	ok.custom_minimum_size = Vector2(0, 38)
	CozyTheme.style_button(ok, CozyTheme.PAPER2, 8.0)
	ok.pressed.connect(func() -> void:
		edit.apply_ime()  # 조합하던 마지막 글자까지 (C-291)
		var text: String = edit.text.strip_edges()
		_t.secret.set_estate_name(text if text != "" else (ideas[0] if not ideas.is_empty() else "이름 없는 영지"))
		var line: String = "제국 장부에 「%s」 영지가 올랐습니다." % _t.secret.estate_name
		var fee: int = _t.wages.pay_found_fee()
		if fee > 0:
			line += " (이름을 올리는 값 금화 −%d)" % fee
		_log(line)
		done.call([_say("", line)] + _go_away("otto", "luka")))
	box.add_child(ok)


func _log(line: String) -> void:
	if line != "":
		_scene.add_event(line)
