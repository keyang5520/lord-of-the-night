class_name FirstDaysUi
extends RefCounted
## 영지 화면의 창 셋 (C-020): ⑲ 갈림길 면접 · 의심 사건 · ⑳ 제국 감찰 + 할 일 칸 맨 위 감찰 장부 (4~7일).
## 규칙은 GateLogic · SecretLogic, 창은 영지 화면의 보고 창(_report_box)을 빌려 씀 (떠 있는 동안 시계가 멈춤).

const SEBAS: Color = CozyTheme.GRAPE
const GOLD: Color = CozyTheme.WARN
const PURPLE: Color = CozyTheme.GRAPE

var scene: TerritoryScene
var _t: TerritoryLogic
## 지금 감찰 연출 (단계표의 함수가 부르는 동안 살아 있게 잡아 둠, C-209)
var _audit_scene: AuditScene


func _init(p_scene: TerritoryScene, territory: TerritoryLogic) -> void:
	scene = p_scene
	_t = territory


func _box() -> VBoxContainer:
	TownWindows.make_room(scene)
	var box: VBoxContainer = scene.report_box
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
		scene.refresh())
	_button(row, "문다 (피 +%d · 의심 +%d · 그 사람 피로 +%d)" % [_t.rules.hunger_bite_blood, _t.rules.hunger_bite_suspicion, _t.rules.hunger_bite_fatigue], func() -> void:
		_said(_t.answer_hunger("bite"))
		box.visible = false
		scene.refresh())


# ── ⑲ 갈림길 면접 ──────────────────────────────────────

const PAPER_W: float = 680.0

## 지원자 한 명씩 이력서 한 장 (남으면 다시 부름). 다 끝나면 "오늘 n명을 받았습니다." → then
func show_gate(then: Callable) -> void:
	var gate: GateLogic = _t.gate
	var list: Array[Dictionary] = gate.open_today()
	if not list.is_empty() and list[0].kind == "wanderer":
		_show_wanderers(list, then)
		return
	var box: VBoxContainer = _box()
	if list.is_empty():
		_gate_head(box, "갈림길 면접 · %d일" % _t.day, "닫기 (Esc)", then)
		box.add_child(DayKit.empty("오늘 %d명을 받았습니다." % gate.accepted_today if gate.total_today > 0 else "오늘은 갈림길에 아무도 오지 않았습니다.", LordLook.icon("servants")))
		var back: Button = DayKit.button("영지로", "main", func() -> void: then.call(), "GateDone")
		back.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		box.add_child(back)
		return
	var a: Dictionary = list[0]
	var wait: String = gate.wait_text(a)
	_gate_head(box, "갈림길 면접 · %d/%d" % [gate.total_today - list.size() + 1, gate.total_today], "닫고 나중에 정하기 (Esc)." + (" %s." % wait if wait != "" else ""), then)
	if list.size() > 1:
		box.add_child(_gate_queue(list))
	box.add_child(_gate_card(a))
	if wait != "":  # 언제까지 기다리나 (C-296), 알림 때가 되면 붉은 글
		var until: Label = _label(box, wait, DayKit.NOTE, CozyTheme.BAD if gate.leaving(a) else CozyTheme.INK2)
		until.name = "GateWait"
		until.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_gate_buttons(box, a, list, then)


## 아래 단추: 왼쪽 작은 것 = 여러 명 한꺼번에 · 오른쪽 = [돌려보내기] [받기]
func _gate_buttons(box: VBoxContainer, a: Dictionary, list: Array[Dictionary], then: Callable) -> void:
	var gate: GateLogic = _t.gate
	var buttons: HBoxContainer = DayKit.row(8)
	box.add_child(buttons)
	var turn_away := func() -> void:
		_said(gate.reject(0))
		show_gate(then)
	var gap := Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if a.kind == "companion":
		buttons.add_child(gap)
		buttons.add_child(DayKit.button("돌려보내기 (이틀 뒤 다시 옴)", "plain", turn_away))
		buttons.add_child(DayKit.button("함께한다", "main", func() -> void: _accept(then, 0)))
		return
	if a.kind == "normal" and int(a.get("fee", 0)) == 0 or a.kind == "suspicious":
		var rest: Button = DayKit.button("나머지 돌려보내기", "tab", func() -> void:
			gate.reject_rest()
			_said("남은 지원자를 돌려보냈습니다.")
			show_gate(then), "GateRejectAll")
		rest.tooltip_text = "\n".join(list.map(gate.reject_text).filter(func(price: String) -> bool: return price != ""))
		buttons.add_child(rest)
		var all: Button = DayKit.button("모두 받기", "tab", func() -> void:
			_said("%d명을 받았습니다." % gate.accept_all())
			for unit_id: String in _t.gate.take_joined():
				scene.the_run.recruit(unit_id)
			scene.refresh()
			show_gate(then), "GateAcceptAll")
		all.tooltip_text = "남은 보통 지원자를 모두 받음 (부부도 둘 다). 일은 받은 뒤에 정하고, 집은 빈 침대가 있으면 저절로 들어가고 없으면 바닥에서 잠. 수상한 지원자와 계약금이 드는 사람은 따로 물어봄"
		buttons.add_child(all)
		for small: Button in [rest, all]:
			small.add_theme_font_size_override("font_size", DayKit.NOTE)
	buttons.add_child(gap)
	var price: String = gate.reject_text(a)  # 짝을 먼저 받았을 때: 「한스 기분 −30 (10일)」
	if price != "":
		var cost: Label = DayKit.text(price, DayKit.NOTE, CozyTheme.BAD)
		cost.name = "GateRejectPrice"
		buttons.add_child(cost)
	var no: Button = DayKit.button("돌려보내기", "plain", turn_away, "GateReject")
	no.custom_minimum_size = Vector2(120, 42)
	buttons.add_child(no)
	var yes: Button
	if a.kind == "hunter":  # 동료 지원자 (C-099): 길드가 있어야 받음
		yes = DayKit.button(("동료로 받기" if scene.the_run.hunter_room() else "동료로 받기 (한 명을 내보내야 함)") if gate.hunter_room_free() else "길드가 없어요", "main", func() -> void: _accept(then, 0), "GateHunterAccept")
		yes.disabled = not gate.hunter_room_free()
	elif int(a.get("fee", 0)) > 0:  # 숙련 지원자 (C-186): 계약금을 내고 받음
		yes = DayKit.button("계약 (금화 %d)" % int(a.fee), "main", func() -> void: _accept(then, GateLogic.AUTO_HOME), "GateHire")
		var short: Label = DayKit.block(yes, "금화가 모자랍니다" if _t.gold < int(a.fee) else "")
		if short != null:
			buttons.add_child(short)
			buttons.move_child(short, no.get_index())
	else:  # 일 · 집은 고르지 않음: 노는 영지민으로 (일은 영주가 정함, C-241) · 집은 잠 회복이 좋은 빈 침대, 없으면 노숙
		yes = DayKit.button("받기" + (" (의심 +%d)" % int(a.suspicion) if int(a.suspicion) > 0 else ""), "main", func() -> void: _accept(then, GateLogic.AUTO_HOME), "GateAccept")
	yes.custom_minimum_size.x = 150
	buttons.add_child(yes)


## 줄 선 사람들 얼굴 (맨 앞 = 지금 보는 사람)
func _gate_queue(list: Array[Dictionary]) -> HBoxContainer:
	const SHOWN: int = 9
	var row: HBoxContainer = DayKit.row(6)
	row.name = "GateQueue"
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	for i in mini(list.size(), SHOWN):
		var a: Dictionary = list[i]
		var tint: Color = CozyTheme.LEMON if i == 0 else (CozyTheme.LILAC if a.kind == "suspicious" else CozyTheme.PAPER2)
		var face: PanelContainer = DayKit.slot(PersonLook.head(a.person), 44.0, tint)
		face.tooltip_text = String((a.person as Dictionary).get("name", ""))
		if i > 0:
			face.modulate.a = 0.75
		row.add_child(face)
	if list.size() > SHOWN:
		row.add_child(DayKit.text("+%d" % (list.size() - SHOWN), DayKit.BODY, CozyTheme.INK2))
	return row


## 면접 창 머리 줄 (C-296): 가운데 제목 + 오른쪽 [✕]. 닫으면 아무도 정하지 않고 그대로 기다림
func _gate_head(box: Container, title: String, tip: String, then: Callable) -> void:
	var head: HBoxContainer = DayKit.row(0)
	box.add_child(head)
	var gap := Control.new()  # 제목이 ✕ 때문에 왼쪽으로 밀리지 않게
	gap.custom_minimum_size = Vector2(34, 0)
	head.add_child(gap)
	var label: Label = DayKit.text(title, DayKit.TITLE)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(label)
	var x: Button = DayKit.button("✕", "plain", func() -> void:
		then.call()
		var left: int = _t.gate.waiting()
		if left > 0:
			scene.prompt.text = "면접 볼 사람이 %d명 기다립니다. 종을 누르면 이어서 봅니다." % left, "GateClose")
	x.custom_minimum_size = Vector2(34, 34)
	head.add_child(x)
	x.tooltip_text = tip


## Esc로 면접 창 닫기 (C-296). 보고 창은 결산 · 사건 · 감찰도 같이 쓰므로 [✕]가 있을 때만. 닫았으면 true
func close_gate() -> bool:
	if not scene.report_box.visible:
		return false
	for x: Node in scene.report_box.find_children("GateClose*", "Button", true, false):
		var parent: Node = x.get_parent()
		if not x.is_queued_for_deletion() and not parent.is_queued_for_deletion():
			(x as Button).pressed.emit()
			return true
	return false


## 이력서 한 장: 왼쪽 큰 사진, 오른쪽 이름 · 한마디 · 재주 · 특성 (좋은 것 초록 · 손이 가는 것 분홍) · 받으면 드는 것
func _gate_card(a: Dictionary) -> PanelContainer:
	var p: Dictionary = a.person
	var odd: bool = a.kind == "suspicious"
	var gold: bool = a.kind in ["companion", "hunter"]
	var card := PanelContainer.new()
	card.name = "GateCard"
	card.custom_minimum_size = Vector2(PAPER_W, 0)
	card.mouse_filter = Control.MOUSE_FILTER_STOP
	card.add_theme_stylebox_override("panel", CozyTheme.tile(CozyTheme.LILAC.lerp(CozyTheme.PAPER, 0.5) if odd else Color("fffbee"), PURPLE if odd else (GOLD if gold else CozyTheme.HONEY), 14.0))
	var line: HBoxContainer = DayKit.row(16)
	card.add_child(line)
	# 사진: 사람 18×29의 다섯 배
	var tex: Texture2D = PixelArt.unit(String(a.unit)) if a.kind == "companion" else PixelArt.servant(int(p.get("id", 0)), String(p.get("gender", "")))
	var photo: PanelContainer = DayKit.slot(tex, 153.0, CozyTheme.SKY if not gold else CozyTheme.LEMON)
	(photo.get_child(0) as Control).custom_minimum_size.x = 116
	photo.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	line.add_child(photo)
	var info: VBoxContainer = DayKit.column(6)
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.add_child(info)
	var top: HBoxContainer = DayKit.row(8)
	info.add_child(top)
	top.add_child(DayKit.text(String(a.title) if a.kind == "companion" else "%s %s" % [p.name, PersonLook.sex(p)], DayKit.TITLE))
	if a.kind != "companion":
		top.add_child(DayKit.text(_t.book.years_text(p), DayKit.BODY, CozyTheme.INK2))
	var bond: String = _t.gate.couple_text(a)
	if bond != "":  # 부부로 온 사람: 이름 바로 옆
		var mate: Label = DayKit.text(bond, DayKit.BODY, CozyTheme.ROSE)
		mate.name = "GateCouple"
		top.add_child(mate)
	if String(a.get("quote", "")) != "":
		info.add_child(DayKit.text("「%s」" % a.quote, DayKit.BODY, CozyTheme.INK2, 300.0))
	if odd:
		info.add_child(_strip("%s — %s" % [a.title, a.tip], CozyTheme.LILAC, LordLook.icon("suspicion")))
	elif a.kind == "companion" and String(a.get("tip", "")) != "":
		info.add_child(_strip(String(a.tip), CozyTheme.LEMON, LordLook.icon("star")))
	if String(a.get("whisper", "")) != "":
		info.add_child(DayKit.text("세바스(작게): %s" % a.whisper, DayKit.NOTE, PURPLE, 300.0))
	if a.kind == "companion":
		return card
	if a.kind == "hunter":
		info.add_child(_fact_row("동료", [DayKit.badge("동료 지원자 %s" % "★".repeat(int(a.star)), CozyTheme.LEMON), DayKit.badge(String(_t.rules.hunter_job_names.get(a.job, a.job)))]))
		info.add_child(DayKit.text("밤 사냥에 데려갈 수 있어요", DayKit.NOTE, CozyTheme.INK2))
		return card
	info.add_child(PersonLook.rule())
	info.add_child(_fact_row("재주", _skill_badges(p)))
	info.add_child(_trait_part(a, bond))
	info.add_child(PersonLook.rule())
	info.add_child(_cost_part(a))
	return card


## 색 띠 한 줄: [그림] 글
static func _strip(words: String, tint: Color, icon: Texture2D) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", CozyTheme.tile(tint, CozyTheme.edge(tint), 6.0))
	var line: HBoxContainer = DayKit.row(6)
	panel.add_child(line)
	line.add_child(DayKit.picture(icon, 16.0))
	var label: Label = DayKit.text(words, DayKit.NOTE, CozyTheme.INK, 200.0)
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.add_child(label)
	return panel


## 「재주  [벌목 ★★] …」 한 줄
static func _fact_row(title: String, badges: Array) -> HBoxContainer:
	var line: HBoxContainer = DayKit.row(6)
	var head: Label = DayKit.text(title, DayKit.NOTE, CozyTheme.INK2)
	head.custom_minimum_size.x = 48
	line.add_child(head)
	for badge: Control in badges:
		line.add_child(badge)
	return line


func _skill_badges(p: Dictionary) -> Array:
	var list: Array = []
	for key: String in p.skills:
		if int(p.skills[key]) > 0:
			list.append(PersonLook.badge("%s %s" % [_t.book.table.skills.get(key, key), "★".repeat(int(p.skills[key]))], CozyTheme.LEMON, DayKit.BODY, "", LordLook.icon(String(PersonLook.SKILL_ICONS.get(key, "star")))))
	if list.is_empty():
		list.append(DayKit.text("아직 없음", DayKit.BODY, CozyTheme.INK2))
	return list


## 혼자가 편한 사람인가 (짝과 온 사람은 알리지 않음)
func _shows_solo(a: Dictionary, bond: String) -> bool:
	return _t.book.solo_nature(a.person) and bond == "" and (a.kind != "wanderer" or String(a.get("couple", "")) == "")


## 특성마다 한 줄: 색 딱지 + 무슨 뜻인지
func _trait_part(a: Dictionary, bond: String) -> VBoxContainer:
	var table: ResidentTable = _t.book.table
	var col: VBoxContainer = DayKit.column(4)
	for id: String in a.person.traits:
		var line: HBoxContainer = _fact_row("특성" if col.get_child_count() == 0 else "", [PersonLook.badge(table.trait_name(id), PersonLook.trait_tint(id), DayKit.BODY)])
		var about: Label = DayKit.text(table.trait_desc(id), DayKit.NOTE, CozyTheme.INK2, 120.0)
		about.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		line.add_child(about)
		col.add_child(line)
	if _shows_solo(a, bond):
		var solo: PanelContainer = PersonLook.badge(ResidentBook.SOLO_TEXT, CozyTheme.PAPER2, DayKit.BODY)
		solo.get_child(0).name = "GateSolo"
		col.add_child(_fact_row("특성" if col.get_child_count() == 0 else "", [solo]))
	return col


## 받으면 드는 것: 하루 음식 · 품삯 · 집 (· 계약금)
func _cost_part(a: Dictionary) -> VBoxContainer:
	var p: Dictionary = a.person
	var col: VBoxContainer = DayKit.column(6)
	var badges: Array = []
	if int(a.get("fee", 0)) > 0:  # 금색 띠 (C-186)
		var strip: PanelContainer = PersonLook.badge("계약금 %d · 품삯 하루 %d" % [int(a.fee), _t.wages.star_wage(p)], CozyTheme.LEMON, DayKit.BODY, "", LordLook.icon("gold"))
		strip.name = "FeeStrip"
		badges.append(strip)
	elif _t.wages.started():  # 품삯이 시작된 뒤에만 (C-317)
		var pay: PanelContainer = PersonLook.badge("일하면 품삯 하루 %d" % _t.wages.star_wage(p), CozyTheme.PAPER2, DayKit.BODY, "", LordLook.icon("gold"))
		pay.find_children("*", "Label", true, false)[0].name = "GateWage"
		badges.append(pay)
	badges.append(PersonLook.badge("음식 하루 %s" % str(snappedf(_t.rules.food_per_resident * (1.5 if _t.book.has_trait(p, "glutton") else 1.0), 0.01)).trim_suffix(".0"), CozyTheme.PAPER2, DayKit.BODY, "", LordLook.icon("satiety")))
	var rough: String = _t.gate.rough_text(a)
	if rough == "":
		badges.append(PersonLook.badge("빈 침대 있음", CozyTheme.MINT, DayKit.BODY, "", LordLook.icon("bed")))
	col.add_child(_fact_row("드는 것", badges))
	if rough != "":  # 받으면 노숙 (C-339)
		var floor_strip: PanelContainer = _strip(rough, CozyTheme.PINK, LordLook.icon("bed"))
		floor_strip.find_children("*", "Label", true, false)[0].name = "GateRough"
		col.add_child(floor_strip)
	return col


# ── 1일 아침 떠돌이 3명 (2026-12-09) ─────────────────

const CARD_SIZE: Vector2 = Vector2(224, 336)
const FLIP_SECONDS: float = 0.16

## 뒤집힌 카드 3장을 한 번에. 누르면 한 장씩 뒤집힘 (가로로 접혔다 펴짐) → 다 뒤집으면 「함께 영지로」 (돌려보내기 · 모두 받기 없음)
func _show_wanderers(list: Array[Dictionary], then: Callable) -> void:
	var box: VBoxContainer = _box()
	_label(box, "갈림길 · 떠돌이 셋", DayKit.TITLE, CozyTheme.INK).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var hint: Label = _label(box, "버려진 마을에 나그네 셋이 들어섰습니다. 카드를 눌러 얼굴을 보시죠.", DayKit.BODY, CozyTheme.INK2)
	hint.name = "WandererHint"
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var row := HBoxContainer.new()
	row.name = "WandererCards"
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 14)
	box.add_child(row)
	var go: Button = DayKit.button("함께 영지로", "main", func() -> void:
		for line in _t.gate.accept_wanderers():
			_said(line)
		box.visible = false
		scene.refresh()
		then.call(), "WandererGo")
	go.disabled = true
	go.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	go.custom_minimum_size.x = 200
	box.add_child(go)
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
		back.text = "☾\n\n?"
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


## 떠돌이 카드 앞면 (세로): 사진 · 이름 나이 · 재주 · 특성 · 한마디
func _wanderer_front(a: Dictionary) -> Control:
	var p: Dictionary = a.person
	var card := PanelContainer.new()
	card.name = "WandererFront"
	card.custom_minimum_size = CARD_SIZE
	card.add_theme_stylebox_override("panel", CozyTheme.tile(Color("fffbee"), CozyTheme.HONEY, 12.0))
	var inner: VBoxContainer = DayKit.column(6)
	card.add_child(inner)
	var photo: PanelContainer = DayKit.slot(PixelArt.servant(int(p.get("id", 0)), String(p.get("gender", ""))), 124.0, CozyTheme.SKY)  # 18×29의 네 배
	photo.size_flags_horizontal = Control.SIZE_FILL
	inner.add_child(photo)
	_card_line(inner, "%s %s · %s" % [p.name, PersonLook.sex(p), _t.book.years_text(p)], DayKit.HEAD, CozyTheme.INK)
	var flow := HFlowContainer.new()
	flow.alignment = FlowContainer.ALIGNMENT_CENTER
	flow.add_theme_constant_override("h_separation", 4)
	flow.add_theme_constant_override("v_separation", 4)
	inner.add_child(flow)
	for badge: Control in _skill_badges(p):
		flow.add_child(badge)
	for id: String in p.traits:
		flow.add_child(PersonLook.badge(_t.book.table.trait_name(id), PersonLook.trait_tint(id), DayKit.BODY, _t.book.table.trait_desc(id)))
	if _shows_solo(a, ""):
		var solo: PanelContainer = PersonLook.badge(ResidentBook.SOLO_TEXT, CozyTheme.PAPER2, DayKit.NOTE)
		solo.get_child(0).name = "GateSolo"
		flow.add_child(solo)
	if String(a.get("quote", "")) != "":
		var quote: Label = _card_line(inner, "「%s」" % a.quote, DayKit.NOTE, CozyTheme.INK2)
		quote.custom_minimum_size.x = CARD_SIZE.x - 30
		quote.size_flags_vertical = Control.SIZE_EXPAND_FILL
		quote.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	return card


## 카드 안 가운데 줄
func _card_line(box: Container, text: String, size: int, color: Color = Color.WHITE) -> Label:
	var label: Label = _label(box, text, size, color)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return label


func _accept(then: Callable, home: int) -> void:
	_said(_t.gate.accept(0, home))
	for h: Dictionary in _t.gate.take_hunters():  # 동료 지원자 (C-099)
		scene.the_run.add_or_wait_hunter(int(h.star), String(h.job), String(h.name), "", "갈림길 면접")  # 침대가 차 있으면 「누구를 내보낼까요?」 (C-121)
	for unit_id: String in _t.gate.take_joined():
		scene.the_run.recruit(unit_id)  # 합류만 (식당 · 건물에는 영주가 앉힘, C-241)
	scene.refresh()
	show_gate(then)


func _said(text: String) -> void:
	if text == "":
		return
	scene.add_event(text)
	scene.prompt.text = text



## 수도원 부탁의 반지 (C-322): 이긴 다음 새벽, 갈림길의 노파
func show_ring() -> void:
	var run: RunState = GameStore.now.run
	var quest: Dictionary = run.ring_quest()
	var box: VBoxContainer = _box()
	_label(box, "낮 사건 · " + String(quest.dawn_title), 20, PURPLE)
	_label(box, String(quest.dawn_scene), 14)
	for c: Dictionary in quest.dawn:
		var b: Button = _button(box, String(c.label), func() -> void:
			_said(run.choose_ring(String(c.id)))
			box.visible = false
			scene.refresh())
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
			scene.refresh())
		b.name = "Cough_" + String(c[0])


# ── ⑳ 제국 감찰 (day-play.md 12장, C-209): 지도 위 연출로 시작해 연출로 끝남 ──

## 7일 18:00: 오토 도착 → 신분 확인 → 장부 · 마을 → 밤 고르기 → (저녁 식사)
func show_audit(then: Callable) -> void:
	scene.report_box.visible = false
	_audit_scene = BaronAuditScene.new(scene, _t)
	scene.play_map_scene(_audit_scene.arrive(), then)


## 8일 아침: 등급 → 이름 짓기 / 아침 식사 → 오토가 떠남
func show_grade() -> void:
	scene.report_box.visible = false
	_audit_scene = BaronAuditScene.new(scene, _t)
	scene.play_map_scene(_audit_scene.farewell(), func() -> void: pass)


# ── 할 일 상자: 4~7일 감찰 장부에서 모자란 것만 한 줄씩 (C-030 3장 A · C-208) + [내기] ──

func add_ledger(parent: Container) -> void:
	var audit: AuditLogic = _t.audit
	if audit.days_left() < 0 or _t.day <= _t.rules.inspection_day:
		return
	for row: Dictionary in audit.ledger():
		var tip: String = "제국 감찰 장부 — %s\n%s%s" % [row.text, row.value, "\n감찰관이 두 배로 봅니다" if int(row.mult) > 1 else ""]
		for part: Array in row.short:
			var go: Callable = scene.select_castle if row.id == "suspicion" else scene.open_residents.bind("")
			TodoSide.todo_row(scene, parent, "Audit_" + String(row.id), "감찰 · " + String(part[0]), String(part[1]), CozyTheme.ROSE, go, tip, CozyTheme.ROSE)
