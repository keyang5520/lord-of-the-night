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


# ── C-032 참지 못한 밤 ───────────────────────────────

func show_hunger() -> void:
	var p: Dictionary = _t.book.by_id(int(_t.hunger_event.get("person", 0)))
	var box: VBoxContainer = _box()
	_label(box, "참지 못한 밤", 20, Color(0.9, 0.3, 0.3))
	_label(box, "사흘째 피를 못 마셨습니다. 창밖으로 %s가 지나갑니다. 목덜미가… 아주 가깝습니다." % p.get("name", "누군가"))
	_label(box, "세바스(작게): 주인님, 감찰관이 곧 옵니다.", 13, SEBAS)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 16)
	box.add_child(row)
	_button(row, "참는다 (그 밤 최대 HP −%d%% · 의심 +%d)" % [_t.rules.lord_hunger_steps[-1], _t.rules.hunger_resist_suspicion], func() -> void:
		_said(_t.answer_hunger("resist"))
		box.visible = false
		scene._refresh())
	_button(row, "문다 (피 +%d · 의심 +%d · 그 사람 피로 +%d)" % [_t.rules.hunger_bite_blood, _t.rules.hunger_bite_suspicion, _t.rules.hunger_bite_fatigue], func() -> void:
		_said(_t.answer_hunger("bite"))
		box.visible = false
		scene._refresh())


# ── C-031 ② 영지민 바람 (무시해도 불이익 없음) ─────────────

func show_wish() -> void:
	var life: VillageLife = _t.life
	var p: Dictionary = _t.book.by_id(int(life.wish.get("person", 0)))
	if p.is_empty():
		return
	var box: VBoxContainer = _box()
	_label(box, "%s의 바람" % p.name, 18)
	_label(box, "「%s」" % life.wish_text())
	_label(box, "들어주면 기분 +%d 「바람이 이뤄짐」 (%d일). 안 들어줘도 불이익은 없어요." % [_t.rules.wish_mood, _t.rules.wish_mood_days], 12, SEBAS)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 16)
	box.add_child(row)
	var action: String = life.wish_action()
	var key: String = "p:%d" % int(p.id)
	_button(row, "들어주기 ▶", func() -> void:
		scene._report_box.visible = false
		if action.begins_with("build:"):
			scene._start_build(action.get_slice(":", 1))
		elif action == "together":
			scene._log(life.place_together(life.crush_of(int(p.id))))
			scene._refresh()
		else:
			scene._select_person(key))
	_button(row, "나중에", func() -> void: scene._report_box.visible = false)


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
	for member: Dictionary in a.get("family", []):  # 부부 카드 (C-031 ④)
		_label(inner, "♥ 함께: %s · %s · %s" % [member.name, ResidentBook.GENDER_TEXT.get(member.gender, "?"), table.ages.get(member.age, member.age)], 14, GOLD)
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
	var all: Button = _button(buttons, "추천대로 모두 받기", func() -> void:
		_said("%d명을 추천대로 받았습니다." % gate.accept_all())
		for unit_id: String in _t.gate.take_joined():
			scene._run.recruit(unit_id)
		scene._refresh()
		show_gate(then))
	all.name = "GateAcceptAll"
	all.tooltip_text = "남은 보통 · 부부 카드를 추천 일 · 추천 집(♥ 먼저, 빈 침대, 없으면 노숙)으로. 수상한 지원자는 따로 물어봄 (C-031)"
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
	var insp: Dictionary = _t.secret.inspect()
	var box: VBoxContainer = _box()
	_label(box, "예비 점검 · 견습 서기 루카", 20, GOLD)
	_label(box, "「저… 오늘은 연습입니다. 점수는 안 매겨요. 사실 저도 처음이라서요.」")
	for row: Dictionary in _t.secret.checklist():
		var ok: bool = bool(insp.results.get(row.id, false))
		var tail: String = ("→ " + String(insp.rewards.get(row.id, ""))) if ok else "→ 주의 항목 (7일 감찰에서 ×2)"
		_label(box, "%s %s — %s  %s" % ["✔" if ok else "✖", row.text, row.value, tail], 13, TerritoryHud.GOOD if ok else TerritoryHud.BAD)
	if bool(insp.perfect):
		_label(box, "루카: 「모범 영지네요! …%s」" % _t.audit.taste_hint(), 14, SEBAS)
	else:
		_label(box, "루카: 「적어 둘게요. 오토 선생님은 제 보고서부터 보세요.」", 14, SEBAS)
	_label(box, "17:30 루카가 떠납니다: 「밤길은 위험하다던데… 이 동네엔 늑대가 많나요?」", 12, SEBAS)
	_button(box, "닫기", func() -> void:
		box.visible = false
		scene._refresh())


# ── 7일 감찰 (C-030): 장부 · 길 → 밤 선택 → (저녁 식사면 질문) → 하루 보고 ──

func show_audit(then: Callable) -> void:
	var audit: AuditLogic = _t.audit
	var res: Dictionary = audit.start()
	var box: VBoxContainer = _box()
	_label(box, "제국 감찰 · 감찰관 오토 (7일 18:00)", 20, GOLD)
	_label(box, "오토가 장부를 넘기고, 점선 길을 따라 마을을 한 바퀴 돕니다.", 13, SEBAS)
	_label(box, "A 장부 %d / 40" % int(res.ledger_score), 15, GOLD)
	for row: Dictionary in audit.ledger():
		_label(box, "%s %s — %s%s" % ["✔" if row.ok else "✖", row.text, row.value, "  (×%d)" % int(row.mult) if int(row.mult) > 1 else ""], 12, TerritoryHud.GOOD if row.ok else TerritoryHud.BAD)
	_label(box, "B 길 %d / 40 (기본 20)" % int(res.walk_score), 15, GOLD)
	var walk: Dictionary = res.walk
	var minus: Array[String] = []
	for key: String in walk.minus:
		minus.append("%s ×%d" % [key, int(walk.minus[key])])
	var plus: Array[String] = []
	for key: String in walk.plus:
		plus.append("%s ×%d" % [key, int(walk.plus[key])])
	_label(box, "감점: %s" % (", ".join(minus) if not minus.is_empty() else "없음"), 12, TerritoryHud.BAD)
	_label(box, "가점: %s" % (", ".join(plus) if not plus.is_empty() else "없음"), 12, TerritoryHud.GOOD)
	_label(box, "C 오늘 밤 — 오토는 영주 집 손님방에서 묵습니다.", 15, GOLD)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	box.add_child(row)
	_button(row, "저녁 식사에 모신다 (사냥 안 감)", func() -> void:
		audit.choose_night("dine")
		_audit_question(0, then))
	_button(row, "사냥을 쉰다 (10점)", func() -> void:
		_said(audit.choose_night("rest"))
		then.call())
	if RunState.hunt_on:  # C-037: 사냥을 꺼 두면 몰래 사냥 없음
		_button(row, "몰래 사냥 나간다 (30% 들킴)", func() -> void:
			_said(audit.choose_night("sneak"))
			then.call())


func _audit_question(i: int, then: Callable) -> void:
	var list: Array[Dictionary] = _t.audit.questions()
	if i >= list.size():
		_said("오토와 저녁을 함께했습니다. (밤 %d점)" % int(_t.audit.result.night_score))
		then.call()
		return
	var q: Dictionary = list[i]
	var box: VBoxContainer = _box()
	_label(box, "저녁 식사 · 질문 %d/%d" % [i + 1, list.size()], 16, GOLD)
	_label(box, "오토: 「%s」" % q.q, 16)
	var b: Button = _button(box, String(q.answer) + ("" if q.ok else "  ✖"), func() -> void: _audit_question(i + 1, then))
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART


## 8일 아침: 등급 → S · A · B는 영지 이름, C는 「아침 식사에 모실까요?」
func show_grade() -> void:
	var audit: AuditLogic = _t.audit
	var secret: SecretLogic = _t.secret
	var table: SecretTable = secret.table
	var res: Dictionary = audit.result
	var box: VBoxContainer = _box()
	_label(box, "감찰 결과 · %s등급 (%d점)" % [res.grade, int(res.total)], 20, GOLD)
	_label(box, "장부 %d · 길 %d · 밤 %d" % [int(res.ledger_score), int(res.walk_score), int(res.night_score)], 13)
	if String(res.grade) != "C":
		_label(box, "금화 +%d%s" % [int(_t.rules.audit_grade_gold.get(res.grade, 0)), " · 제국 인장 (장터 −10%)" if res.grade == "S" else ""], 13, GOLD)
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
		_said(audit.breakfast(true))
		_after_inspection())
	_button(row, "아니오 (의심 +%d · 등록 보류)" % _t.rules.refuse_suspicion, func() -> void:
		_said(audit.breakfast(false))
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
		_add_ledger(parent)
		return
	var list: Array[Dictionary] = secret.checklist()
	var ok: int = list.filter(func(r: Dictionary) -> bool: return r.ok).size()
	var days: int = _t.rules.inspection_day - _t.day
	var head := Label.new()
	head.text = "예비 점검 (견습 서기 루카) %s · %d/%d칸 — ✖는 7일 감찰의 주의 항목" % ["오늘 16:00" if days <= 0 else "D-%d" % days, ok, list.size()]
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


## 4~7일: 7일 감찰 장부 (C-030 3장 A) + [납부]
func _add_ledger(parent: Container) -> void:
	var audit: AuditLogic = _t.audit
	var left: int = audit.days_left()
	if left < 0 or _t.day <= _t.rules.inspection_day:
		return
	var head := Label.new()
	head.text = "제국 감찰 %s · 감찰관 오토 — 장부" % ("오늘 18:00" if left == 0 else "D-%d" % left)
	head.add_theme_font_size_override("font_size", 14)
	head.add_theme_color_override("font_color", GOLD)
	parent.add_child(head)
	for row: Dictionary in audit.ledger():
		var label := Label.new()
		label.text = "%s %s — %s%s" % ["✔" if row.ok else "✖", row.text, row.value, "  ×%d" % int(row.mult) if int(row.mult) > 1 else ""]
		label.add_theme_font_size_override("font_size", 12)
		label.add_theme_color_override("font_color", TerritoryHud.GOOD if row.ok else TerritoryHud.BAD)
		parent.add_child(label)
	if not audit.tax_paid:
		var pay := Button.new()
		pay.name = "TaxButton"
		pay.text = "제국 세금 납부 (금화 %d)" % audit.tax_amount()
		pay.focus_mode = Control.FOCUS_NONE
		pay.disabled = _t.gold < audit.tax_amount()
		pay.pressed.connect(func() -> void:
			scene._log(audit.pay_tax())
			scene._refresh())
		parent.add_child(pay)
	var tip := Label.new()
	tip.text = "길: 지도의 점선을 따라 걷습니다 (양옆 %d칸). 노숙 · 폐허 · 교수대 · 베다 만 숲 −, 화단 · 우물 · 2레벨 건물 +" % _t.rules.audit_sight
	tip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tip.add_theme_font_size_override("font_size", 11)
	tip.add_theme_color_override("font_color", Color(1, 1, 1, 0.6))
	parent.add_child(tip)
