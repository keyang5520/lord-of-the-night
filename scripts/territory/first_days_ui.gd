class_name FirstDaysUi
extends RefCounted
## 영지 화면의 창 셋 (C-020): ⑲ 성문 면접 · 의심 사건 · ⑳ 제국 감찰 + 할 일 칸 맨 위 감찰 장부 (4~7일).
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
	_label(box, "세바스(작게): 아가씨, 감찰관이 곧 옵니다.", 13, SEBAS)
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
			if life.free_home_for_two() == 0:  # 빈 집이 없으면 건설 → 집 (C-068)
				scene._log("세바스: 둘이 쓸 빈 방이 없습니다. 움막을 하나 지어 주시지요.")
				scene._start_build("hovel")
			else:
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
	if a.kind == "hunter":  # 사냥꾼 지원자 (C-099): 사냥꾼 숙소에 빈 침대가 있어야 받음
		var take: Button = _button(buttons, ("동료로 받기" if scene._run.hunter_room() else "동료로 받기 (한 명을 내보내야 함)") if gate.hunter_bed_free() else "사냥꾼 숙소가 없어요", func() -> void: _accept(then, "", 0))
		take.name = "GateHunterAccept"
		take.disabled = not gate.hunter_bed_free()
		var away: Button = _button(buttons, "돌려보내기", func() -> void:
			_said(gate.reject(0))
			show_gate(then))
		away.name = "GateReject"
		return
	# 일 · 집은 고르지 않음: 추천 일 · 추천 집 (잠 회복이 좋은 빈 침대, 없으면 노숙). 바꾸려면 영지민 상태창에서
	var yes: Button = _button(buttons, "받기" + (" (의심 +%d)" % int(a.suspicion) if int(a.suspicion) > 0 else ""), func() -> void:
		_accept(then, gate.recommended_job(a), GateLogic.AUTO_HOME))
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
	all.tooltip_text = "남은 보통 · 부부 카드를 추천 일 · 추천 집(잠 회복이 좋은 빈 침대, 없으면 노숙)으로. 수상한 지원자는 따로 물어봄 (C-031)"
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
	style.border_color = {"suspicious": PURPLE, "companion": GOLD, "hunter": GOLD}.get(a.kind, Color(0.45, 0.42, 0.5))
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
	if a.kind == "hunter":
		_card_line(inner, "사냥꾼 지원자 %s" % "★".repeat(int(a.star)), 16, GOLD)
		_card_line(inner, "직업: %s" % _t.rules.hunter_job_names.get(a.job, a.job), 15)
		_card_line(inner, "밤 사냥에 데려갈 수 있어요", 13, Color(1, 1, 1, 0.6))
	elif a.kind != "companion":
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
	for h: Dictionary in _t.gate.take_hunters():  # 사냥꾼 지원자 (C-099)
		scene._run.add_or_wait_hunter(int(h.star), String(h.job), String(h.name), "", "성문 면접")  # 침대가 차 있으면 「누구를 내보낼까요?」 (C-121)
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
		"hush": "입을 막는다%s  (의심 그대로 · 저울 −%d · 그 사람 기분 −%d)" % [" (%s)" % e.person_name if String(e.get("person_name", "")) != "" else "", _t.rules.scale_hush, _t.rules.hush_mood]}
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


## 저울 사건 (C-159, day-events.md 9장): 통치 저울이 기운 쪽의 낮 사건, 선택 2개
func show_scale_event(e: Dictionary) -> void:
	var box: VBoxContainer = _box()
	_label(box, "낮 사건 · %s · 저울 %+d (%s)" % [e.name, _t.rule_scale, _t.secret.scale_name()], 20, PURPLE)
	_label(box, String(e.text))
	for c: Dictionary in e.get("choices", []):
		var reason: String = _t.scale_events.choice_block_reason(c)
		var b: Button = _button(box, "%s  (%s)" % [c.label, ScaleEvents.effect_text(c)], func() -> void:
			_said(_t.scale_events.answer(String(c.id)))
			box.visible = false
			scene._refresh())
		b.name = "Scale_" + String(c.id)
		b.disabled = reason != ""
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		if reason != "":
			b.tooltip_text = reason


## 의심 구간 사건 (C-162, day-events.md 8-1): 의심 10구간마다 이웃 영지 · 영지민 사건, 선택 1~3개
func show_band_event(e: Dictionary) -> void:
	var box: VBoxContainer = _box()
	_label(box, "낮 사건 · %s · 의심 %d (%s)" % [e.name, _t.suspicion, _t.secret.stage_name()], 20, PURPLE)
	_label(box, String(e.text))
	for c: Dictionary in e.get("choices", []):
		var reason: String = _t.band_events.choice_block_reason(c)
		var b: Button = _button(box, "%s  (%s)" % [c.label, _t.band_events.effect_text(c)], func() -> void:
			_said(_t.band_events.answer(String(c.id)))
			box.visible = false
			scene._refresh())
		b.name = "Band_" + String(c.id)
		b.disabled = reason != ""
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		if reason != "":
			b.tooltip_text = reason


## 6일 낮 「우물 옆 기침」 (C-138): 치료소를 서두른다 · 세바스에게 맡긴다 · 무시한다
func show_cough() -> void:
	var box: VBoxContainer = _box()
	var r: TerritoryRules = _t.rules
	_label(box, "낮 사건 · 우물 옆 기침", 20, PURPLE)
	_label(box, "우물가에서 마른기침 소리가 이어집니다. 「여기, 역병 마을이었다며…?」 소문에 영지민들이 불안해합니다.", 14)
	var choices: Array = [["clinic", "치료소를 서두른다 (건설 창 · 지으면 기분 +%d)" % r.reason_cough_mood],
		["sebas", "세바스에게 맡긴다"], ["ignore", "무시한다 (기분 −%d · %d일)" % [r.reason_cough_mood, r.reason_cough_days]]]
	for c: Array in choices:
		var b: Button = _button(box, String(c[1]), func() -> void:
			_said(_t.reasons.choose_cough(String(c[0])))
			box.visible = false
			if String(c[0]) == "clinic":
				scene.open_build_chip("welfare")
			scene._refresh())
		b.name = "Cough_" + String(c[0])


## 5일 낮 「피난민 행렬」 (C-137, 중대 사건 틀 · 성문): 모두 받음 · 사제만 빼고 · 돌려보냄
func show_refugees() -> void:
	var box: VBoxContainer = _box()
	var r: TerritoryRules = _t.rules
	_label(box, "중대 사건 · 피난민 행렬", 20, PURPLE)
	_label(box, "성문 앞에 진흙투성이 사람 넷이 섰습니다. 정화령에 쫓겨 온 사람들 — 수인 가족 둘, 이단 사제 하나, 도망 농노 하나.\n사제: 「우리를 받으면 감찰관 명단과 겹칠 겁니다. 그래도…」", 14)
	_label(box, "세바스 (작게): 「받으시면 7일에 감찰관 길에서 숨겨야 합니다, 아가씨.」", 13, SEBAS)
	var choices: Array = [["all", "모두 받는다 (영지민 +4 · 의심 +%d · 마을 기분 +%d)" % [r.refugee_suspicion_all, r.refugee_mood]],
		["no_priest", "사제만 빼고 받는다 (영지민 +3 · 의심 +%d)" % r.refugee_suspicion_some],
		["away", "돌려보낸다 (마을 기분 −%d)" % r.refugee_mood]]
	for c: Array in choices:
		var b: Button = _button(box, String(c[1]), func() -> void:
			for line in _t.audit.take_refugees(String(c[0])):
				_said(line)
			box.visible = false
			scene._refresh())
		b.name = "Refugee_" + String(c[0])


# ── ⑳ 제국 감찰 (day-play.md 12장) ───────────────────

# ── 7일 감찰 (C-030): 장부 · 길 → 밤 선택 → (저녁 식사면 질문) → 하루 보고 ──

func show_audit(then: Callable) -> void:
	var audit: AuditLogic = _t.audit
	var res: Dictionary = audit.start()
	var card: String = audit.identity_card()  # C-136 신분 확인 (장부 단계 끝, 점수 없음)
	var s: Dictionary = AuditLogic.STUDY[card]
	if audit.studied.has(card):  # 외웠으면 저절로 바르게 답함
		_show_audit_main(then, res, ["오토: 「서류상 미라벨 에버른 아가씨… 확인 삼아 하나만 묻지요.」 " + String(s.ask)] + audit.answer_identity(""))
		return
	var box: VBoxContainer = _box()
	_label(box, "제국 감찰 · 신분 확인", 20, GOLD)
	_label(box, "오토: 「서류상 미라벨 에버른 아가씨… 확인 삼아 하나만 묻지요.」", 14, SEBAS)
	_label(box, String(s.ask), 16)
	for option: String in s.options:
		var b: Button = _button(box, option, func() -> void: _show_audit_main(then, res, audit.answer_identity(option)))
		b.name = "Identity_" + option


func _show_audit_main(then: Callable, res: Dictionary, identity: Array) -> void:
	var audit: AuditLogic = _t.audit
	var box: VBoxContainer = _box()
	_label(box, "제국 감찰 · 감찰관 오토 (7일 18:00)", 20, GOLD)
	_label(box, "오토 뒤로 견습 서기 루카가 장부 뭉치를 안고 따라옵니다.\n루카: 「저… 저는 적기만 해요. 신경 쓰지 마세요.」", 13, SEBAS)
	_label(box, "오토가 장부를 넘기고, 점선 길을 따라 마을을 한 바퀴 돕니다.", 13, SEBAS)
	_label(box, "A 장부 %d / 40" % int(res.ledger_score), 15, GOLD)
	for row: Dictionary in audit.ledger():
		_label(box, "%s %s — %s%s" % ["✔" if row.ok else "✖", row.text, row.value, "  (×%d)" % int(row.mult) if int(row.mult) > 1 else ""], 12, TerritoryHud.GOOD if row.ok else TerritoryHud.BAD)
	if GameState.run != null and GameState.run.recruited.has(NightMapLogic.VOLK):  # 볼크 (C-132): 점수 영향 없음, 한 줄만
		_label(box, "오토: 「대장장이는 어디 갔소? 징집 명부엔 있던데.」 세바스가 장부 한 장을 조용히 넘깁니다.", 13, SEBAS)
	for line in identity:  # 신분 확인 (C-136)
		_label(box, String(line), 13, SEBAS)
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
	if bool(res.get("trap", false)):  # 6일 밤 못 치운 남작의 덫 (C-137)
		_label(box, "오토: 「…이건 뭐요?」 길가에 피 묻은 은잔이 든 상자. 세바스: 「도적들이 버린 것이겠지요.」 (길 −8 · 의심 +%d)" % _t.rules.audit_trap_suspicion, 13, TerritoryHud.BAD)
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
		_said("식사 뒤 루카가 몰래 다가옵니다. 루카: 「감찰관님 가방엔 기사단 명령서가 있어요. 변경 마을마다 다 보는 거예요. …그냥 알고 계시라고요.」")  # C-136
		then.call()
		return
	var q: Dictionary = list[i]
	var box: VBoxContainer = _box()
	_label(box, "저녁 식사 · 질문 %d/%d" % [i + 1, list.size()], 16, GOLD)
	if i == 1:  # 세바스의 말실수 (C-060 2장, 글만 · 점수 변화 없음)
		_label(box, "세바스: 「아가씨… 아니, 주인님, 와인을 더 드릴까요?」\n오토: 「…아가씨?」\n세바스: 「집안 호칭입니다. 오래된 집안이라서요.」", 13, SEBAS)
	_label(box, "오토: 「%s」" % q.q, 16)
	var b: Button = _button(box, String(q.answer) + ("" if q.ok else "  ✖"), func() -> void: _audit_question(i + 1, then))
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if i == 2 and q.ok and not _t.audit.result.has("castle_slip"):  # C-136: 붉은달 성 — 나쁜 답을 일부러 (0점 · 의심 +10)
		var slip: Button = _button(box, "「…그 이야기는 하지 마시죠.」 (일부러 · 의심 +%d)" % _t.rules.audit_castle_suspicion, func() -> void:
			_said(_t.audit.castle_slip())
			_audit_question(i + 1, then))
		slip.name = "CastleSlip"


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


# ── 할 일 칸 맨 위: 4~7일 7일 감찰 장부 (C-030 3장 A) + [납부] (1~3일엔 없음, C-087) ──

func add_ledger(parent: Container) -> void:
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
