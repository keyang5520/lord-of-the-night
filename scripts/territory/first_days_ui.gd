class_name FirstDaysUi
extends RefCounted
## 영지 화면의 창 셋 (C-020): ⑲ 갈림길 면접 · 의심 사건 · ⑳ 제국 감찰 + 할 일 칸 맨 위 감찰 장부 (4~7일).
## 규칙은 GateLogic · SecretLogic, 창은 영지 화면의 보고 창(_report_box)을 빌려 씀 (떠 있는 동안 시계가 멈춤).

const SEBAS: Color = CozyTheme.GRAPE
const GOLD: Color = CozyTheme.WARN
const PURPLE: Color = CozyTheme.GRAPE

var scene: Node
var _t: TerritoryLogic
## 지금 감찰 연출 (단계표의 함수가 부르는 동안 살아 있게 잡아 둠, C-209)
var _audit_scene: AuditScene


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
		label.add_theme_color_override("font_color", CozyTheme.ink(color))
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


# ── C-032 참지 못한 밤 ───────────────────────────────

func show_hunger() -> void:
	var p: Dictionary = _t.book.by_id(int(_t.hunger_event.get("person", 0)))
	var box: VBoxContainer = _box()
	_label(box, "참지 못한 밤", 20, Color(0.9, 0.3, 0.3))
	_label(box, "사흘째 피를 못 마셨습니다. 창밖으로 %s 지나갑니다. 목덜미가… 아주 가깝습니다." % BattleTypes.josa(String(p.get("name", "누군가")), "이", "가"))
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


# ── ⑲ 갈림길 면접 ──────────────────────────────────────

## 지원자 한 명씩 (남으면 다시 부름). 다 끝나면 "오늘 n명을 받았습니다." → then
func show_gate(then: Callable) -> void:
	var gate: GateLogic = _t.gate
	var list: Array[Dictionary] = gate.open_today()
	if not list.is_empty() and list[0].kind == "wanderer":
		_show_wanderers(list, then)
		return
	var box: VBoxContainer = _box()
	if list.is_empty():
		_gate_head(box, "갈림길 면접 · %d일" % _t.day, "닫기 (Esc)", then)
		_label(box, "오늘 %d명을 받았습니다." % gate.accepted_today if gate.total_today > 0 else "오늘은 갈림길에 아무도 오지 않았습니다.")
		_button(box, "영지로 ▶", func() -> void: then.call())
		return
	var a: Dictionary = list[0]
	var wait: String = gate.wait_text(a)
	_gate_head(box, "갈림길 면접 · %d/%d" % [gate.total_today - list.size() + 1, gate.total_today], "닫고 나중에 정하기 (Esc)." + (" %s." % wait if wait != "" else ""), then)
	# 세로 카드: 이름 (♂/♀ · 나이) → 얼굴 → 솜씨 (한 줄에 하나 ★) → 특성 (2026-12-08)
	var holder := CenterContainer.new()
	box.add_child(holder)
	holder.add_child(_gate_card(a))
	if wait != "":  # 언제까지 기다리나 (C-296), 알림 때가 되면 붉은 글
		var until: Label = _label(box, wait, 13, CozyTheme.BAD if gate.leaving(a) else CozyTheme.INK2)
		until.name = "GateWait"
		until.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if String(a.get("quote", "")) != "":  # 카드 아래 한마디 한 줄
		_label(box, "「%s」" % a.quote, 14).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var buttons := HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	buttons.add_theme_constant_override("separation", 16)
	box.add_child(buttons)
	if a.kind == "companion":
		_button(buttons, "함께한다 ▶", func() -> void: _accept(then, 0))
		_button(buttons, "돌려보내기 (이틀 뒤 다시 옴)", func() -> void:
			_said(gate.reject(0))
			show_gate(then))
		return
	if a.kind == "hunter":  # 모험가 지원자 (C-099): 길드가 있어야 받음
		var take: Button = _button(buttons, ("동료로 받기" if scene._run.hunter_room() else "동료로 받기 (한 명을 내보내야 함)") if gate.hunter_room_free() else "길드가 없어요", func() -> void: _accept(then, 0))
		take.name = "GateHunterAccept"
		take.disabled = not gate.hunter_room_free()
		var away: Button = _button(buttons, "돌려보내기", func() -> void:
			_said(gate.reject(0))
			show_gate(then))
		away.name = "GateReject"
		return
	if int(a.get("fee", 0)) > 0:  # 숙련 지원자 (C-186): 계약금을 내고 받음
		var hire: Button = _button(buttons, "계약 (금화 %d)" % int(a.fee), func() -> void: _accept(then, GateLogic.AUTO_HOME))
		hire.name = "GateHire"
		hire.custom_minimum_size = Vector2(120, 34)
		hire.disabled = _t.gold < int(a.fee)
		if hire.disabled:
			hire.tooltip_text = "금화가 모자랍니다"
		var pass_by: Button = _button(buttons, "돌려보내기", func() -> void:
			_said(gate.reject(0))
			show_gate(then))
		pass_by.name = "GateReject"
		return
	# 일 · 집은 고르지 않음: 노는 영지민으로 (일은 영주가 정함, C-241) · 집은 잠 회복이 좋은 빈 침대, 없으면 노숙
	var yes: Button = _button(buttons, "받기" + (" (의심 +%d)" % int(a.suspicion) if int(a.suspicion) > 0 else ""), func() -> void:
		_accept(then, GateLogic.AUTO_HOME))
	yes.custom_minimum_size = Vector2(120, 34)
	yes.name = "GateAccept"
	var no: Button = _button(buttons, "돌려보내기", func() -> void:
		_said(gate.reject(0))
		show_gate(then))
	no.custom_minimum_size = Vector2(120, 34)
	no.name = "GateReject"
	var all: Button = _button(buttons, "모두 받기", func() -> void:
		_said("%d명을 받았습니다." % gate.accept_all())
		for unit_id: String in _t.gate.take_joined():
			scene._run.recruit(unit_id)
		scene._refresh()
		show_gate(then))
	all.name = "GateAcceptAll"
	all.tooltip_text = "남은 보통 · 부부 카드를 모두 받음. 일은 받은 뒤에 정하고, 집은 빈 침대가 있으면 저절로 들어감. 수상한 지원자와 계약금이 드는 사람은 따로 물어봄"
	_button(buttons, "나머지 돌려보내기", func() -> void:
		gate.reject_rest()
		_said("남은 지원자를 돌려보냈습니다.")
		show_gate(then))


## 면접 창 머리 줄 (C-296): 가운데 제목 + 오른쪽 [✕]. 닫으면 아무도 정하지 않고 그대로 기다림
func _gate_head(box: Container, title: String, tip: String, then: Callable) -> void:
	var head := HBoxContainer.new()
	box.add_child(head)
	var gap := Control.new()  # 제목이 ✕ 때문에 왼쪽으로 밀리지 않게
	gap.custom_minimum_size = Vector2(32, 0)
	head.add_child(gap)
	var label: Label = _label(head, title, 20)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var x: Button = _button(head, "✕", func() -> void:
		then.call()
		var left: int = _t.gate.waiting()
		if left > 0:
			scene._prompt.text = "면접 볼 사람이 %d명 기다립니다. 종을 누르면 이어서 봅니다." % left)
	x.name = "GateClose"
	x.flat = true
	x.custom_minimum_size = Vector2(32, 0)
	x.tooltip_text = tip


## Esc로 면접 창 닫기 (C-296). 보고 창은 결산 · 사건 · 감찰도 같이 쓰므로 [✕]가 있을 때만. 닫았으면 true
func close_gate() -> bool:
	if not scene._report_box.visible:
		return false
	for x: Node in scene._report_box.find_children("GateClose*", "Button", true, false):
		var parent: Node = x.get_parent()
		if not x.is_queued_for_deletion() and not parent.is_queued_for_deletion():
			(x as Button).pressed.emit()
			return true
	return false


## 면접 카드 한 장 (세로: 이름 · 얼굴 · 솜씨 · 특성). 떠돌이 3장도 같은 카드
func _gate_card(a: Dictionary) -> PanelContainer:
	var card := PanelContainer.new()
	card.name = "GateCard"
	card.custom_minimum_size = Vector2(230, 0)
	card.mouse_filter = Control.MOUSE_FILTER_STOP
	card.add_theme_stylebox_override("panel", CozyTheme.tile({"suspicious": CozyTheme.LILAC, "companion": CozyTheme.LEMON, "hunter": CozyTheme.LEMON}.get(a.kind, CozyTheme.PAPER2),
		{"suspicious": PURPLE, "companion": GOLD, "hunter": GOLD}.get(a.kind, CozyTheme.edge(CozyTheme.PAPER2)), 12.0))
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
	var title: String = String(a.title) if a.kind == "companion" else "%s %s · %s" % [p.name, {"m": "♂", "f": "♀"}.get(p.gender, "?"), _t.book.years_text(p)]
	_card_line(inner, ("⚠ " if a.kind == "suspicious" else "") + title, 18, GOLD if a.kind == "companion" else (PURPLE if a.kind == "suspicious" else Color.WHITE))
	var face := TextureRect.new()
	face.texture = PixelArt.unit(String(a.unit)) if a.kind == "companion" else PixelArt.servant(int(p.get("id", 0)), String(p.get("gender", "")))
	face.custom_minimum_size = Vector2(96, 96)
	face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	face.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	face.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	inner.add_child(face)
	if a.kind == "hunter":
		_card_line(inner, "모험가 지원자 %s" % "★".repeat(int(a.star)), 16, GOLD)
		_card_line(inner, "직업: %s" % _t.rules.hunter_job_names.get(a.job, a.job), 15)
		_card_line(inner, "밤 사냥에 데려갈 수 있어요", 13, Color(1, 1, 1, 0.6))
	elif a.kind != "companion":
		_card_line(inner, "솜씨", 14, Color(1, 1, 1, 0.6))
		for key: String in p.skills:
			_card_line(inner, "%s %s" % [table.skills.get(key, key), "★".repeat(int(p.skills[key]))], 15, GOLD)
		var trait_name: String = String(Array(table.traits.get(p.traits[0], [p.traits[0]]))[0]) if not p.traits.is_empty() else "없음"
		if int(a.get("fee", 0)) == 0 and _t.wages.started():  # 숙련 지원자는 아래 금색 띠에 (C-317)
			var pay: Label = _card_line(inner, "일하면 품삯 하루 %d" % _t.wages.star_wage(p), 13, Color(1, 1, 1, 0.6))
			pay.name = "GateWage"
		_card_line(inner, "특성: %s" % trait_name, 14)
		for member: Dictionary in a.get("family", []):  # 부부 카드 (C-031 ④)
			_card_line(inner, "♥ 함께: %s %s · %s" % [member.name, {"m": "♂", "f": "♀"}.get(member.gender, "?"), _t.book.years_text(member)], 13, GOLD)
	if int(a.get("fee", 0)) > 0:  # 금색 띠 (C-186)
		var strip := PanelContainer.new()
		strip.name = "FeeStrip"
		strip.add_theme_stylebox_override("panel", CozyTheme.tile(CozyTheme.LEMON, GOLD, 4.0))
		inner.add_child(strip)
		_card_line(strip, "계약금 %d · 품삯 하루 %d" % [int(a.fee), _t.wages.star_wage(p)], 14, GOLD)
	return card


# ── 1일 아침 떠돌이 3명 (2026-12-09) ─────────────────

const CARD_SIZE: Vector2 = Vector2(210, 300)
const FLIP_SECONDS: float = 0.16

## 뒤집힌 카드 3장을 한 번에. 누르면 한 장씩 뒤집힘 (가로로 접혔다 펴짐) → 다 뒤집으면 「함께 영지로」 (돌려보내기 · 모두 받기 없음)
func _show_wanderers(list: Array[Dictionary], then: Callable) -> void:
	var box: VBoxContainer = _box()
	_label(box, "갈림길 · 떠돌이 셋", 20).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var hint: Label = _label(box, "버려진 마을에 나그네 셋이 들어섰습니다. 카드를 눌러 얼굴을 보시죠.", 14, Color(1, 1, 1, 0.7))
	hint.name = "WandererHint"
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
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
		CozyTheme.ink_button(back)
		for state in ["normal", "hover", "pressed", "disabled"]:
			back.add_theme_stylebox_override(state, CozyTheme.tile(CozyTheme.LILAC.lightened(0.4) if state == "hover" else CozyTheme.LILAC, CozyTheme.GRAPE, 8.0))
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
					hint.text = "셋 다 우리 마을에서 살고 싶어 합니다. 「함께 영지로」를 누르면 이웃이 됩니다."
					go.disabled = false))


## 떠돌이 카드 앞면: 면접 카드 + 한마디
func _wanderer_front(a: Dictionary) -> Control:
	var card: PanelContainer = _gate_card(a)
	card.name = "WandererFront"
	card.custom_minimum_size = CARD_SIZE
	var inner: VBoxContainer = card.get_child(0)
	(inner.get_child(1) as Control).custom_minimum_size = Vector2(80, 80)  # 얼굴을 조금 작게 (한마디 자리)
	if String(a.get("quote", "")) != "":
		var quote: Label = _card_line(inner, "「%s」" % a.quote, 13, Color(1, 1, 1, 0.75))
		quote.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		quote.custom_minimum_size.x = CARD_SIZE.x - 30
	return card


## 카드 안 가운데 줄
func _card_line(box: Container, text: String, size: int, color: Color = Color.WHITE) -> Label:
	var label: Label = _label(box, text, size, color)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return label


func _accept(then: Callable, home: int) -> void:
	_said(_t.gate.accept(0, home))
	for h: Dictionary in _t.gate.take_hunters():  # 모험가 지원자 (C-099)
		scene._run.add_or_wait_hunter(int(h.star), String(h.job), String(h.name), "", "갈림길 면접")  # 침대가 차 있으면 「누구를 내보낼까요?」 (C-121)
	for unit_id: String in _t.gate.take_joined():
		scene._run.recruit(unit_id)  # 합류만 (식당 · 건물에는 영주가 앉힘, C-241)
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
		"hush": "입을 막는다%s  (저울 −%d · 그 사람 기분 −%d)" % [" (%s)" % e.person_name if String(e.get("person_name", "")) != "" else "", _t.rules.scale_hush, _t.rules.hush_mood]}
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


## 수도원 부탁의 반지 (C-322): 이긴 다음 새벽, 갈림길의 노파
func show_ring() -> void:
	var run: RunState = GameState.run
	var quest: Dictionary = run.ring_quest()
	var box: VBoxContainer = _box()
	_label(box, "낮 사건 · " + String(quest.dawn_title), 20, PURPLE)
	_label(box, String(quest.dawn_scene), 14)
	for c: Dictionary in quest.dawn:
		var b: Button = _button(box, String(c.label), func() -> void:
			_said(run.choose_ring(String(c.id)))
			box.visible = false
			scene._refresh())
		b.name = "Ring_" + String(c.id)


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


## 5일 낮 「피난민 행렬」 (C-137, 중대 사건 틀 · 갈림길): 모두 받음 · 사제만 빼고 · 돌려보냄
func show_refugees() -> void:
	var box: VBoxContainer = _box()
	var r: TerritoryRules = _t.rules
	_label(box, "중대 사건 · 피난민 행렬", 20, PURPLE)
	_label(box, "갈림길에 진흙투성이 사람 넷이 섰습니다. 정화령에 쫓겨 온 사람들 — 수인 가족 둘, 이단 사제 하나, 도망 농노 하나.\n사제: 「우리를 받으면 감찰관 명단과 겹칠 겁니다. 그래도…」", 14)
	_label(box, scene._run.story_text("세바스 (작게): 「받으시면 7일에 감찰관 눈에서 숨겨야 합니다, 아가씨.」"), 13, SEBAS)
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


# ── ⑳ 제국 감찰 (day-play.md 12장, C-209): 지도 위 연출로 시작해 연출로 끝남 ──

## 새 이야기에서는 남작이 함께 옴 (C-260)
func _new_audit() -> AuditScene:
	return BaronAuditScene.new(scene, _t) if GameState.run != null and GameState.run.oath_story else AuditScene.new(scene, _t)


## 7일 18:00: 오토 도착 → 신분 확인 → 장부 · 마을 → 밤 고르기 → (저녁 식사)
func show_audit(then: Callable) -> void:
	scene._report_box.visible = false
	_audit_scene = _new_audit()
	scene.play_map_scene(_audit_scene.arrive(), then)


## 8일 아침: 등급 → 이름 짓기 / 아침 식사 → 오토가 떠남
func show_grade() -> void:
	scene._report_box.visible = false
	_audit_scene = _new_audit()
	scene.play_map_scene(_audit_scene.farewell(), func() -> void: pass)


# ── 할 일 상자: 4~7일 감찰 장부에서 모자란 것만 한 줄씩 (C-030 3장 A · C-208) + [내기] ──

func add_ledger(parent: Container) -> void:
	var audit: AuditLogic = _t.audit
	if audit.days_left() < 0 or _t.day <= _t.rules.inspection_day:
		return
	for row: Dictionary in audit.ledger():
		var tip: String = "제국 감찰 장부 — %s\n%s%s" % [row.text, row.value, "\n감찰관이 두 배로 봅니다" if int(row.mult) > 1 else ""]
		for part: Array in row.short:
			var go: Callable = scene._select_castle if row.id == "suspicion" else scene._open_residents.bind("")
			if row.id != "tax":
				scene.todo_row(parent, "Audit_" + String(row.id), "감찰 · " + String(part[0]), String(part[1]), CozyTheme.ROSE, go, tip, CozyTheme.ROSE)
				continue
			var line: Button = scene.todo_row(parent, "Audit_tax", "감찰 · " + String(part[0]), "", CozyTheme.ROSE, Callable(), tip)
			var pay: Button = scene.todo_button(line, "TaxButton", "%d %s" % [audit.tax_due(), "더 내기" if audit.tax_paid_gold > 0 else "내기"], func() -> void:
				scene._log(audit.pay_tax())
				scene._refresh())
			pay.tooltip_text = "제국 세금 금화 %d\n영지민 %d명 × %d (%d일 18:00 그때 수로 매김 — 사람이 늘면 모자란 만큼 더 냄)" % [audit.tax_due(), _t.book.population(), audit.tax_rate(), _t.rules.audit_day]
			pay.disabled = _t.gold < audit.tax_due()
