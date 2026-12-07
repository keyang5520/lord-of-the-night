class_name FirstDaysUi
extends RefCounted
## 영지 화면의 창 셋 (C-020): ⑲ 성문 면접 · 의심 사건 · ⑳ 제국 감찰 + 할 일 칸 맨 위 감찰 체크리스트.
## 규칙은 GateLogic · SecretLogic, 창은 영지 화면의 보고 창(_report_box)을 빌려 씀 (떠 있는 동안 시계가 멈춤).

const SEBAS: Color = Color(0.85, 0.8, 1.0)
const GOLD: Color = Color(1.0, 0.85, 0.5)
const PURPLE: Color = Color(0.75, 0.55, 1.0)

var scene: Node
var _t: TerritoryLogic


func _init(p_scene: Node, territory: TerritoryLogic) -> void:
	scene = p_scene
	_t = territory


func _box() -> VBoxContainer:
	var box: VBoxContainer = scene._report_box
	for child in box.get_children():
		child.queue_free()
	box.visible = true
	return box


func _label(box: Container, text: String, size: int = 14, color: Color = Color.WHITE) -> Label:
	var label := Label.new()
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size", size)
	if color != Color.WHITE:
		label.add_theme_color_override("font_color", color)
	box.add_child(label)
	return label


func _button(box: Container, text: String, on_press: Callable, disabled: bool = false) -> Button:
	var button := Button.new()
	button.text = text
	button.focus_mode = Control.FOCUS_NONE
	button.disabled = disabled
	button.pressed.connect(on_press)
	box.add_child(button)
	return button


# ── C-027 1일 10:00 「지붕 밑에서 자고 싶어요」 ────────────

func show_roof(p: Dictionary) -> void:
	if p.is_empty():
		return
	var box: VBoxContainer = _box()
	_label(box, "%s" % p.name, 18)
	_label(box, "「영주님, 오늘 밤엔 지붕 밑에서 자고 싶어요.」")
	_label(box, "집을 지어 주면 그 사람이 들어가고 기분 +%d 「지붕이 생김」 (%d일). 안 지어 줘도 불이익은 없어요." % [_t.rules.roof_mood, _t.rules.roof_mood_days], 12, SEBAS)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 16)
	box.add_child(row)
	_button(row, "움막 지어 주기 ▶", func() -> void:
		scene._report_box.visible = false
		scene._start_build("hovel"))
	_button(row, "나중에", func() -> void:
		scene._report_box.visible = false)


# ── ⑲ 성문 면접 ──────────────────────────────────────

## 지원자 한 명씩 (남으면 다시 부름). 다 끝나면 "오늘 n명을 받았습니다." → then
func show_gate(then: Callable) -> void:
	var gate: GateLogic = _t.gate
	var list: Array[Dictionary] = gate.open_today()
	var box: VBoxContainer = _box()
	if list.is_empty():
		_label(box, "성문 면접 · %d일" % _t.day, 20)
		_label(box, "오늘 %d명을 받았습니다." % gate.accepted_today if gate.total_today > 0 else "오늘은 성문에 아무도 오지 않았습니다.")
		_button(box, "영지로 ▶", func() -> void: then.call())
		return
	var a: Dictionary = list[0]
	_label(box, "성문 면접 · %d/%d" % [gate.total_today - list.size() + 1, gate.total_today], 20)
	var card := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.12, 0.1, 0.15)
	style.border_color = {"suspicious": PURPLE, "companion": GOLD}.get(a.kind, Color(0.45, 0.42, 0.5))
	style.set_border_width_all(2 if a.kind != "normal" else 1)
	style.set_corner_radius_all(4)
	style.set_content_margin_all(10)
	card.add_theme_stylebox_override("panel", style)
	box.add_child(card)
	var inner := VBoxContainer.new()
	inner.add_theme_constant_override("separation", 4)
	card.add_child(inner)
	if a.kind == "companion":
		_label(inner, "%s — 동료" % a.title, 16, GOLD)
		_label(inner, "「%s」" % a.quote)
		_label(inner, "세바스(작게): %s" % a.whisper, 13, SEBAS)
		_label(inner, a.tip, 12, GOLD)
		var row := HBoxContainer.new()
		row.alignment = BoxContainer.ALIGNMENT_CENTER
		row.add_theme_constant_override("separation", 16)
		box.add_child(row)
		_button(row, "함께한다 ▶", func() -> void: _accept(then, "", 0))
		_button(row, "돌려보내기 (이틀 뒤 다시 옴)", func() -> void:
			_said(gate.reject(0))
			show_gate(then))
		return
	var p: Dictionary = a.person
	var table: ResidentTable = _t.book.table
	if a.kind == "suspicious":
		_label(inner, "⚠ %s — %s" % [a.title, a.tip], 12, PURPLE)
	_label(inner, "%s · %s · %s" % [p.name, ResidentBook.GENDER_TEXT.get(p.gender, "?"), table.ages.get(p.age, p.age)], 16)
	var skills: PackedStringArray = []
	for key: String in p.skills:
		skills.append("%s %s" % [table.skills.get(key, key), "★".repeat(int(p.skills[key]))])
	var trait_name: String = String(Array(table.traits.get(p.traits[0], [p.traits[0]]))[0]) if not p.traits.is_empty() else "없음"
	_label(inner, "솜씨: %s   특성: %s (하나 더는 받은 뒤에)" % [" · ".join(skills), trait_name], 13)
	if a.quote != "":
		_label(inner, "「%s」" % a.quote)
	if a.whisper != "":
		_label(inner, "세바스(작게): %s" % a.whisper, 13, SEBAS)
	# 일 · 집 고르기 (받기 전에)
	var pick: Dictionary = {"job": gate.recommended_job(a), "home": gate.default_home(a)}
	var job_row := HBoxContainer.new()
	job_row.name = "GateJobs"
	job_row.add_theme_constant_override("separation", 4)
	box.add_child(job_row)
	var job_title := Label.new()
	job_title.text = "일:"
	job_row.add_child(job_title)
	var seat := Label.new()
	seat.add_theme_font_size_override("font_size", 12)
	seat.add_theme_color_override("font_color", Color(1, 1, 1, 0.6))
	var group := ButtonGroup.new()
	for kind: String in ResidentBook.JOBS:
		var b := Button.new()
		b.text = ResidentBook.JOB_TEXT[kind] + (" ✓" if kind == gate.recommended_job(a) else "")
		b.toggle_mode = true
		b.button_group = group
		b.focus_mode = Control.FOCUS_NONE
		b.button_pressed = kind == pick.job
		b.tooltip_text = "추천 (솜씨에 맞음)" if kind == gate.recommended_job(a) else ""
		b.pressed.connect(func() -> void:
			pick.job = kind
			seat.text = gate.seat_text(kind)
			scene.guide_note("job"))
		job_row.add_child(b)
	seat.text = gate.seat_text(pick.job)
	job_row.add_child(seat)
	var home_row := HBoxContainer.new()
	home_row.add_theme_constant_override("separation", 4)
	box.add_child(home_row)
	var home_title := Label.new()
	home_title.text = "집:"
	home_row.add_child(home_title)
	var homes := OptionButton.new()
	homes.name = "GateHome"
	homes.focus_mode = Control.FOCUS_NONE
	homes.custom_minimum_size = Vector2(320, 0)
	var choices: Array[Dictionary] = gate.home_choices(a)
	for c: Dictionary in choices:
		homes.add_item(String(c.text), int(c.uid))
	homes.add_item("집 없이 (노숙 — 피로가 덜 풀림)" if not choices.is_empty() else "빈 집이 없음 → 노숙 (집을 지으면 들어감)", 0)
	homes.select(homes.get_item_index(int(pick.home)))
	homes.item_selected.connect(func(index: int) -> void:
		pick.home = homes.get_item_id(index)
		scene.guide_note("home"))
	homes.pressed.connect(func() -> void: scene.guide_note("home"))
	home_row.add_child(homes)
	var buttons := HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	buttons.add_theme_constant_override("separation", 16)
	box.add_child(buttons)
	var yes: Button = _button(buttons, "받기" + (" (의심 +%d)" % int(a.suspicion) if int(a.suspicion) > 0 else ""), func() -> void: _accept(then, String(pick.job), int(pick.home)))
	yes.custom_minimum_size = Vector2(120, 34)
	yes.name = "GateAccept"
	var no: Button = _button(buttons, "돌려보내기", func() -> void:
		_said(gate.reject(0))
		show_gate(then))
	no.custom_minimum_size = Vector2(120, 34)
	no.name = "GateReject"
	_button(buttons, "나머지 돌려보내기", func() -> void:
		gate.reject_rest()
		_said("남은 지원자를 돌려보냈습니다.")
		show_gate(then))


func _accept(then: Callable, job: String, home: int) -> void:
	_said(_t.gate.accept(0, job, home))
	for unit_id: String in _t.gate.take_joined():
		scene._run.recruit(unit_id)
		if unit_id == "cook":  # 마르타: 주인 없는 식당이 있으면 바로 주인 (★)
			for b in _t.buildings:
				if b.id == "canteen" and b.days_left == 0 and not _t.has_owner(b) and _t.assign(unit_id, b.uid):
					_said("마르타가 식당을 맡았습니다.")
					break
	scene._refresh()
	show_gate(then)


func _said(text: String) -> void:
	if text == "":
		return
	scene._log(text)
	scene._prompt.text = text


# ── 의심 사건 (day-events.md 8장) ─────────────────────

func show_secret_event(e: Dictionary) -> void:
	var box: VBoxContainer = _box()
	_label(box, "낮 사건 · 의심 %d" % _t.suspicion, 20, PURPLE)
	var text: String = String(e.text)
	if String(e.get("person_name", "")) != "" and String(e.id) in ["wine", "garlic_soup"]:
		text += " (%s)" % e.person_name
	_label(box, text)
	for choice: String in ["a", "b"]:
		var reason: String = _t.secret.choice_block_reason(choice)
		var b: Button = _button(box, "%s  (%s)" % [e.get(choice, ""), e.get(choice + "_tip", "")], func() -> void:
			_said(_t.secret.answer_event(choice))
			box.visible = false
			scene._refresh())
		b.disabled = reason != ""
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		if reason != "":
			b.tooltip_text = reason


# ── ⑳ 제국 감찰 (day-play.md 12장) ───────────────────

## 3일 18:00: 도착 → 질문 3개 → 결과 (통과: 영지 이름 / 실패: 저녁 식사?)
func show_inspection() -> void:
	var table: SecretTable = _t.secret.table
	_t.secret.inspect()
	var box: VBoxContainer = _box()
	_label(box, "제국 감찰 · %s" % table.inspector, 20, GOLD)
	for line in table.arrival_lines:
		_label(box, line)
	_button(box, "맞이한다 ▶", func() -> void: _show_question(0))


func _show_question(i: int) -> void:
	var list: Array[Dictionary] = _t.secret.questions()
	if i >= list.size():
		_show_result()
		return
	var q: Dictionary = list[i]
	var box: VBoxContainer = _box()
	_label(box, "질문 %d/%d" % [i + 1, list.size()], 16, GOLD)
	_label(box, "%s: 「%s」" % [_t.secret.table.inspector, q.q], 16)
	if _t.secret.clerk_hint == q.q:
		_label(box, "(서기 출신이 귀띔한 그 질문입니다)", 12, PURPLE)
	var b: Button = _button(box, String(q.answer) + ("" if q.ok else "  ✖"), func() -> void: _show_question(i + 1))
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if not q.ok:
		b.tooltip_text = "체크리스트가 ✖라서 이 답밖에 없습니다"


func _show_result() -> void:
	var secret: SecretLogic = _t.secret
	var table: SecretTable = secret.table
	var insp: Dictionary = secret.inspection
	var box: VBoxContainer = _box()
	_label(box, "감찰 결과 · %d / %d칸" % [int(insp.score), insp.results.size()], 20, GOLD)
	for row: Dictionary in secret.checklist():
		var ok: bool = bool(insp.results.get(row.id, false))
		_label(box, "%s %s — %s" % ["✔" if ok else "✖", row.text, row.value], 13, TerritoryHud.GOOD if ok else TerritoryHud.BAD)
	if bool(insp.passed):
		_label(box, table.perfect_line if bool(insp.perfect) else table.pass_line, 14, SEBAS)
		_label(box, "정식 영지로 등록 · 금화 +%d · 다음 %d일 면접 지원자 +%d" % [_t.rules.inspection_gold + (_t.rules.inspection_perfect_gold if bool(insp.perfect) else 0),
			_t.rules.gate_pass_days, _t.rules.gate_pass_bonus], 13, GOLD)
		_label(box, "영지 이름을 정하세요:", 14)
		var edit := LineEdit.new()
		edit.max_length = 16
		edit.text = table.name_ideas[0] if not table.name_ideas.is_empty() else ""
		edit.custom_minimum_size = Vector2(260, 0)
		box.add_child(edit)
		var ideas := HBoxContainer.new()
		ideas.add_theme_constant_override("separation", 6)
		box.add_child(ideas)
		for idea in table.name_ideas:
			_button(ideas, idea, func() -> void: edit.text = idea)
		_button(box, "이 이름으로 ▶", func() -> void:
			var name_text: String = edit.text.strip_edges()
			secret.set_estate_name(name_text if name_text != "" else (table.name_ideas[0] if not table.name_ideas.is_empty() else "이름 없는 영지"))
			_said("제국 장부에 「%s」 영지가 올랐습니다." % secret.estate_name)
			_after_inspection())
		return
	_label(box, table.fail_line, 14, SEBAS)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	box.add_child(row)
	_button(row, "예 (피 +%d · 의심 +%d · 5일 동안 면접 −%d)" % [_t.rules.dine_blood, _t.rules.dine_suspicion, _t.rules.gate_dine_penalty], func() -> void:
		_said(secret.dine(true))
		_after_inspection())
	_button(row, "아니오 (의심 +%d · 등록 보류)" % _t.rules.refuse_suspicion, func() -> void:
		_said(secret.dine(false))
		_after_inspection())


func _after_inspection() -> void:
	var box: VBoxContainer = _box()
	_label(box, _t.secret.table.after_line, 14, SEBAS)
	_button(box, "닫기", func() -> void:
		box.visible = false
		scene._refresh())


# ── 할 일 칸 맨 위: 감찰 체크리스트 (screens.md ⑧-1, 12-1) ──

func add_checklist(parent: Container) -> void:
	var secret: SecretLogic = _t.secret
	if not secret.checklist_shown():
		return
	var list: Array[Dictionary] = secret.checklist()
	var ok: int = list.filter(func(r: Dictionary) -> bool: return r.ok).size()
	var days: int = _t.rules.inspection_day - _t.day
	var head := Label.new()
	head.text = "제국 감찰 %s · %d/%d칸 (%d칸↑ 통과)" % ["오늘 18:00" if days <= 0 else "D-%d" % days, ok, list.size(), _t.rules.inspection_pass]
	head.add_theme_font_size_override("font_size", 14)
	head.add_theme_color_override("font_color", GOLD)
	parent.add_child(head)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 0)
	parent.add_child(grid)
	for r: Dictionary in list:
		var label := Label.new()
		label.text = "%s %s" % ["✔" if r.ok else "✖", r.text]
		label.add_theme_font_size_override("font_size", 12)
		label.add_theme_color_override("font_color", TerritoryHud.GOOD if r.ok else TerritoryHud.BAD)
		label.mouse_filter = Control.MOUSE_FILTER_STOP
		label.tooltip_text = "지금 " + String(r.value)
		grid.add_child(label)
