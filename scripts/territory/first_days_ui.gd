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


# ── C-034 ① 18:00 오늘 밤 모닥불 (그날 고름) ─────────────

func show_bonfire() -> void:
	var r: TerritoryRules = _t.rules
	var box: VBoxContainer = _box()
	_label(box, "18:00 · 저녁", 18)
	_label(box, "세바스: 해가 집니다. 오늘 밤 우물 앞에 모닥불을 피울까요?", 14, SEBAS)
	_label(box, "피우면: 일이 지금 끝나고 모두 모임 → ♥? (짝 없는 어른 %d명당 한 쌍) · 그 밤 아이 확률 %d%% → %d%% · 기분 +%d 「모닥불 밤」
안 피우면: 근무가 끝나는 %02d:00까지 일함 (생산 그대로, 피로는 더 쌓임)" % [
		r.crush_per_singles, roundi(r.birth_chance * 100), roundi(r.birth_chance_bonfire * 100), r.bonfire_mood, (6 + _t.work_hours) % 24], 12)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 16)
	box.add_child(row)
	var answer := func(light: bool) -> void:
		var lit: String = _t.life.decide_bonfire(light)
		scene._report_box.visible = false
		scene._log("세바스: %s" % ("불을 피우겠습니다. 인간들은 불 앞에서 쉽게 친해지죠." if light else "그럼 일을 계속 시키겠습니다."))
		if lit != "":
			scene._log(lit)
		scene._refresh()
	var light_button: Button = _button(row, "피운다", answer.bind(true))
	light_button.name = "BonfireYes"
	var dark_button: Button = _button(row, "안 피운다", answer.bind(false))
	dark_button.name = "BonfireNo"
	(light_button if _t.life.bonfire_plan else dark_button).text += " (지난번)"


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
	if not list.is_empty() and list[0].kind == "wanderer":
		_show_wanderers(list, then)
		return
	var box: VBoxContainer = _box()
	if list.is_empty():
		_label(box, "성문 면접 · %d일" % _t.day, 20)
		_label(box, "오늘 %d명을 받았습니다." % gate.accepted_today if gate.total_today > 0 else "오늘은 성문에 아무도 오지 않았습니다.")
		_button(box, "영지로 ▶", func() -> void: then.call())
		return
	var a: Dictionary = list[0]
	_label(box, "성문 면접 · %d/%d" % [gate.total_today - list.size() + 1, gate.total_today], 20).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	# 세로 카드: 이름 (♂/♀ · 나이) → 얼굴 → 솜씨 (한 줄에 하나 ★) → 특성 (2026-12-08)
	var holder := CenterContainer.new()
	box.add_child(holder)
	holder.add_child(_gate_card(a))
	if String(a.get("quote", "")) != "":  # 카드 아래 한마디 한 줄
		_label(box, "「%s」" % a.quote, 14).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var buttons := HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	buttons.add_theme_constant_override("separation", 16)
	box.add_child(buttons)
	if a.kind == "companion":
		_button(buttons, "함께한다 ▶", func() -> void: _accept(then, "", 0))
		_button(buttons, "돌려보내기 (이틀 뒤 다시 옴)", func() -> void:
			_said(gate.reject(0))
			show_gate(then))
		return
	# 일 · 집은 고르지 않음: 추천 일 · 추천 집 (♥ 먼저, 빈 침대, 없으면 노숙). 바꾸려면 영지민 상태창에서
	var yes: Button = _button(buttons, "받기" + (" (의심 +%d)" % int(a.suspicion) if int(a.suspicion) > 0 else ""), func() -> void:
		_accept(then, gate.recommended_job(a), gate.default_home(a)))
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


## 면접 카드 한 장 (세로: 이름 · 얼굴 · 솜씨 · 특성). 떠돌이 3장도 같은 카드
func _gate_card(a: Dictionary) -> PanelContainer:
	var card := PanelContainer.new()
	card.name = "GateCard"
	card.custom_minimum_size = Vector2(230, 0)
	card.mouse_filter = Control.MOUSE_FILTER_STOP
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.12, 0.1, 0.15)
	style.border_color = {"suspicious": PURPLE, "companion": GOLD}.get(a.kind, Color(0.45, 0.42, 0.5))
	style.set_border_width_all(2 if a.kind != "normal" else 1)
	style.set_corner_radius_all(6)
	style.set_content_margin_all(12)
	card.add_theme_stylebox_override("panel", style)
	var inner := VBoxContainer.new()
	inner.add_theme_constant_override("separation", 4)
	card.add_child(inner)
	var tips: PackedStringArray = []
	if a.kind == "suspicious":
		tips.append("⚠ %s — %s" % [a.title, a.tip])
	elif a.kind == "companion" and String(a.get("tip", "")) != "":
		tips.append(String(a.tip))
	if String(a.get("whisper", "")) != "":
		tips.append("세바스(작게): %s" % a.whisper)
	card.tooltip_text = "\n".join(tips)
	var p: Dictionary = a.person
	var table: ResidentTable = _t.book.table
	var title: String = String(a.title) if a.kind == "companion" else "%s %s · %s" % [p.name, {"m": "♂", "f": "♀"}.get(p.gender, "?"), table.ages.get(p.age, p.age)]
	_card_line(inner, ("⚠ " if a.kind == "suspicious" else "") + title, 18, GOLD if a.kind == "companion" else (PURPLE if a.kind == "suspicious" else Color.WHITE))
	var face := TextureRect.new()
	face.texture = PixelArt.unit(String(a.unit)) if a.kind == "companion" else PixelArt.servant(int(p.get("id", 0)))
	face.custom_minimum_size = Vector2(96, 96)
	face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	face.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	face.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	inner.add_child(face)
	if a.kind != "companion":
		_card_line(inner, "솜씨", 14, Color(1, 1, 1, 0.6))
		for key: String in p.skills:
			_card_line(inner, "%s %s" % [table.skills.get(key, key), "★".repeat(int(p.skills[key]))], 15, GOLD)
		var trait_name: String = String(Array(table.traits.get(p.traits[0], [p.traits[0]]))[0]) if not p.traits.is_empty() else "없음"
		_card_line(inner, "특성: %s" % trait_name, 14)
		for member: Dictionary in a.get("family", []):  # 부부 카드 (C-031 ④)
			_card_line(inner, "♥ 함께: %s %s" % [member.name, {"m": "♂", "f": "♀"}.get(member.gender, "?")], 13, GOLD)
	return card


# ── 1일 아침 떠돌이 3명 (2026-12-09) ─────────────────

const CARD_SIZE: Vector2 = Vector2(210, 300)
const FLIP_SECONDS: float = 0.16

## 뒤집힌 카드 3장을 한 번에. 누르면 한 장씩 뒤집힘 (가로로 접혔다 펴짐) → 다 뒤집으면 「함께 영지로」 (돌려보내기 · 모두 받기 없음)
func _show_wanderers(list: Array[Dictionary], then: Callable) -> void:
	var box: VBoxContainer = _box()
	_label(box, "성문 · 떠돌이 셋", 20).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label(box, "버려진 마을에 나그네 셋이 들어섰습니다. 카드를 눌러 얼굴을 보시죠.", 14, Color(1, 1, 1, 0.7)).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var row := HBoxContainer.new()
	row.name = "WandererCards"
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 14)
	box.add_child(row)
	var go: Button = _button(box, "함께 영지로 ▶", func() -> void:
		for line in _t.gate.accept_wanderers():
			_said(line)
		box.visible = false
		scene._refresh()
		then.call(), true)
	go.name = "WandererGo"
	go.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	go.custom_minimum_size = Vector2(180, 36)
	var left: Array[int] = [list.size()]
	for i in list.size():
		var slot := Control.new()  # 자리 크기는 고정, 안의 카드만 접혔다 펴짐
		slot.custom_minimum_size = CARD_SIZE
		row.add_child(slot)
		var back := Button.new()
		back.name = "WandererBack_%d" % i
		back.focus_mode = Control.FOCUS_NONE
		back.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		back.size = CARD_SIZE
		back.pivot_offset = CARD_SIZE / 2.0
		back.text = "☾

?"
		back.add_theme_font_size_override("font_size", 34)
		back.add_theme_color_override("font_color", GOLD)
		var style := StyleBoxFlat.new()
		style.bg_color = Color(0.16, 0.1, 0.22)
		style.border_color = GOLD
		style.set_border_width_all(2)
		style.set_corner_radius_all(8)
		for state in ["normal", "hover", "pressed", "disabled"]:
			var s: StyleBoxFlat = style.duplicate()
			if state == "hover":
				s.bg_color = Color(0.22, 0.14, 0.3)
			back.add_theme_stylebox_override(state, s)
		slot.add_child(back)
		var a: Dictionary = list[i]
		back.pressed.connect(func() -> void:
			back.mouse_filter = Control.MOUSE_FILTER_IGNORE  # 두 번 안 눌림 (뒤집는 중)
			back.name = "WandererFlipping_%d" % i
			var tween: Tween = back.create_tween()
			tween.tween_property(back, "scale:x", 0.0, FLIP_SECONDS).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
			tween.tween_callback(func() -> void:
				var front: Control = _wanderer_front(a)
				front.size = CARD_SIZE
				front.pivot_offset = CARD_SIZE / 2.0
				front.scale.x = 0.0
				slot.add_child(front)
				back.queue_free()
				var open: Tween = front.create_tween()
				open.tween_property(front, "scale:x", 1.0, FLIP_SECONDS).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
				left[0] -= 1
				if left[0] == 0:
					go.disabled = false))


## 떠돌이 카드 앞면: 면접 카드 + 한마디
func _wanderer_front(a: Dictionary) -> Control:
	var card: PanelContainer = _gate_card(a)
	card.name = "WandererFront"
	card.custom_minimum_size = CARD_SIZE
	var inner: VBoxContainer = card.get_child(0)
	(inner.get_child(1) as Control).custom_minimum_size = Vector2(80, 80)  # 얼굴을 조금 작게 (한마디 자리)
	if String(a.get("quote", "")) != "":
		var quote: Label = _card_line(inner, "「%s」" % a.quote, 12, Color(1, 1, 1, 0.75))
		quote.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		quote.custom_minimum_size.x = CARD_SIZE.x - 30
	return card


## 카드 안 가운데 줄
func _card_line(box: Container, text: String, size: int, color: Color = Color.WHITE) -> Label:
	var label: Label = _label(box, text, size, color)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return label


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
	var sec: SecretLogic = _t.secret
	var base: int = sec.event_base(String(e.id))
	var labels: Dictionary = {"excuse": "둘러댄다: %s  (성공 %d%% → 의심 −%d / 실패 +%d)" % [e.get("a", "세바스에게 맡긴다"), roundi(sec.excuse_chance() * 100), _t.rules.excuse_success_value, roundi(base * _t.rules.excuse_fail_mult)],
		"ignore": "못 본 척한다  (의심 +%d)" % base,
		"hush": "입을 막는다%s  (의심 그대로, 그 사람 공포 +%d · 기분 −%d)" % [" (%s)" % e.person_name if String(e.get("person_name", "")) != "" else "", _t.rules.hush_fear, _t.rules.hush_mood]}
	for choice: String in ["excuse", "ignore", "hush"]:
		var reason: String = sec.choice_block_reason(choice)
		var b: Button = _button(box, String(labels[choice]), func() -> void:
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
		pay.text = ("제국 세금 더 내기 (금화 %d)" if audit.tax_paid_gold > 0 else "제국 세금 납부 (금화 %d)") % audit.tax_due()
		pay.tooltip_text = "영지민 %d명 × %d (7일 18:00 그때 수로 매김 — 사람이 늘면 모자란 만큼 더 냄)" % [_t.book.population(), audit.tax_rate()]
		pay.focus_mode = Control.FOCUS_NONE
		pay.disabled = _t.gold < audit.tax_due()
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
