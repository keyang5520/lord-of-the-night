class_name PartyPicker
extends VBoxContainer
## 밤 파티 고르기 부품 (C-168): 영주 메뉴 「파티」 창 · 출발 준비 ① 파티 칸이 같이 씀. 웹으로 치면 두 페이지가 같이 쓰는 컴포넌트.
## 위: 밤 야영지에 서 있는 오늘 밤 대열 (왼쪽 = 뒷줄, 오른쪽 = 앞줄, 빈 자리, 길드를 올리면 열리는 자리) · 아래: 남은 동료 카드 (얼굴 · 능력치 · 저녁 상태 · 피로 치료).
## 누르기: 남은 카드 → 대열로 · 서 있는 동료 → 빠짐 · 오른쪽 클릭 → 상태창. 바뀐 것은 바로 RunState.party_pick에 (따로 [확인] 없음).

signal changed
## 오른쪽 클릭 · 미라벨 칸: 그 유닛 상태창 (unit_id)
signal status_requested(unit_id: String)

const CAMP_DAY: float = 322.0
const CAMP_DUSK: float = 304.0
const SPOT_MAX: float = 124.0
## 출발 준비의 왼쪽 칸에 들어가는 폭
const DUSK_W: float = 684.0
const CARD: Vector2 = Vector2(206, 112)
const MSG_SECONDS: float = 2.0
var run: RunState
var _spot_w: float = SPOT_MAX
var rules: TerritoryRules
## 카드 툴팁 (영지 화면의 tip_on(control, key, make)) — 없으면 그냥 tooltip_text
var tip_on: Callable = Callable()
var _msg: Label
## 대열 아래 (남은 동료)
var _low: VBoxContainer
var _msg_left: float = 0.0
## 다시 그린 뒤에도 남길 알림 (2초)
var _pending_msg: String = ""


func setup(p_run: RunState, p_tip_on: Callable = Callable()) -> PartyPicker:
	run = p_run
	rules = run.territory_rules()
	tip_on = p_tip_on
	name = "PartyPicker"
	add_theme_constant_override("separation", 8)
	return self


func _ready() -> void:
	build()


func _process(delta: float) -> void:
	if _msg_left > 0.0:
		_msg_left -= delta
		if _msg_left <= 0.0 and is_instance_valid(_msg):
			_msg.text = ""
			_msg.visible = false


## 다시 그림 (누를 때마다)
func build() -> void:
	for child in get_children():
		remove_child(child)
		child.queue_free()
	run.sync_party()
	var level: int = run.guild_level()
	var cap: int = run.hunter_slots()
	var going: Array[String] = run.hunter_party_ids()
	var fixed: Array[String] = run.prologue_mates()
	var shown: Array[String] = fixed.duplicate()  # 칸에 보이는 동료 (서장의 동행 → 고른 순서)
	for id: String in run.party_pick:
		if shown.size() < maxi(cap, fixed.size()) and not shown.has(id):
			shown.append(id)
	# 대열
	var units: Array[UnitData] = [Units.of("lord")]
	for id: String in going:
		units.append(Units.of(id))
	var rows: Dictionary = run.party_rows(units)
	var tall: float = CAMP_DAY if CozyTheme.day() else CAMP_DUSK
	var camp := Camp.new()
	camp.name = "PartyCamp"
	camp.custom_minimum_size.y = tall
	camp.clip_contents = true
	add_child(camp)
	var plate: PanelContainer = DayKit.badge("오늘 밤 · 영주와 동료 %d / %d칸" % [going.size(), maxi(cap, fixed.size())], CozyTheme.LEMON)
	(plate.get_child(0) as Label).name = "PartyHead"
	(plate.get_child(0) as Label).add_theme_font_size_override("font_size", DayKit.BODY)
	plate.position = Vector2(12, 10)
	camp.add_child(plate)
	var line := DayKit.row(8)
	line.name = "PartySlots"
	line.alignment = BoxContainer.ALIGNMENT_CENTER
	line.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	line.offset_top = 44
	line.offset_bottom = -8
	camp.add_child(line)
	var total: int = maxi(cap, shown.size())
	var more: bool = level < (rules.guild_slots_story.size() - 1)  # 다음 레벨에 열리는 칸 하나
	_spot_w = SPOT_MAX if CozyTheme.day() else minf(SPOT_MAX, floorf(DUSK_W / (total + 1 + (1 if more else 0))) - 4.0)
	var order: Array[String] = ["lord"]
	order.append_array(shown)
	for row_name: String in ["뒷줄", "앞줄"]:
		var members: Array[String] = order.filter(func(id: String) -> bool: return String(rows.get(id, "앞줄")) == row_name)
		if not members.is_empty():
			var group: HBoxContainer = _group(line, "%s · %s" % [row_name, "멀리서" if row_name == "뒷줄" else "가까이서"])
			for id: String in members:
				group.add_child(_spot(id, fixed.has(id), tall - 82.0))
	if total > shown.size() or more:
		var rest_group: HBoxContainer = _group(line, "")
		for i in range(shown.size(), total):
			rest_group.add_child(_bare("PartySlot_empty_%d" % i, null, "빈 자리", "아래에서 선택", tall - 82.0))
		if more:
			rest_group.add_child(_bare("PartySlot_locked", EdictPanel.pixel("slot_locked"), "잠긴 자리", "길드 %d레벨이면 열림" % (level + 1), tall - 82.0))
	_msg = DayKit.text("", DayKit.BODY, Color("ffe2c0"))
	_msg.name = "PartyMsg"
	_msg.position = Vector2(300, 8)
	_msg.add_theme_stylebox_override("normal", MoonTheme.box(Color("8a2040"), Color("f0a0a8"), 2, 5.0))
	if _msg_left > 0.0:
		_msg.text = _pending_msg
	_msg.visible = _msg.text != ""
	camp.add_child(_msg)
	# 남은 동료
	var pad := MarginContainer.new()
	pad.size_flags_vertical = Control.SIZE_EXPAND_FILL
	for side: String in ["left", "right"]:
		pad.add_theme_constant_override("margin_" + side, 12 if CozyTheme.day() else 0)
	add_child(pad)
	_low = DayKit.column(6)
	pad.add_child(_low)
	if run.hunter_list.is_empty():
		var none: Label = _note("아직 동료가 없습니다", DayKit.HEAD, Color(1, 1, 1, 0.9))
		none.name = "PartyEmpty"
		_note("밤 사냥에서 위험에 빠진 사람을 구하면 함께합니다", DayKit.BODY, Color(1, 1, 1, 0.7))
		return
	for id: String in shown:
		if run.blood_heal_cost(id) > 0:  # 대열에 든 사람이 다쳤으면 바로 아래에서 치료
			_low.add_child(_heal_row(id))
	var rest: Array[Dictionary] = run.hunter_list.filter(func(h: Dictionary) -> bool: return not shown.has(String(h.id)))  # 대열에 든 사람은 위에만: 같은 얼굴이 두 번 안 나옴
	_note("남은 동료 · 누르면 대열에 섭니다" if not rest.is_empty() else "모두 함께 갑니다. 대열에서 누르면 빠집니다.", DayKit.BODY, Color(1, 1, 1, 0.85))
	var flow := HFlowContainer.new()
	flow.name = "PartyCards"
	flow.add_theme_constant_override("h_separation", 8)
	flow.add_theme_constant_override("v_separation", 8)
	for h: Dictionary in rest:
		flow.add_child(_card(String(h.id), cap > 0 or not fixed.is_empty()))
	if rest.is_empty() and CozyTheme.day():  # 남은 사람이 없으면 함께 가는 사람의 오늘 저녁 상태를 보임
		for id: String in shown:
			flow.add_child(_card(id, true))
	if CozyTheme.day():
		_low.add_child(DayKit.scroll(flow))
	else:
		_low.add_child(flow)


## 줄 하나: 위에 작은 팻말 (앞줄 · 뒷줄), 아래에 사람들
func _group(line: Container, title: String) -> HBoxContainer:
	var col := DayKit.column(4)
	line.add_child(col)
	var sign_label: Label = DayKit.text(title, DayKit.NOTE, Color("ffe9c0"))
	sign_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sign_label.custom_minimum_size.y = 20
	if title != "":
		sign_label.add_theme_stylebox_override("normal", MoonTheme.box(Color(0.16, 0.08, 0.14, 0.85), Color("a4622f"), 1, 1.0))
	col.add_child(sign_label)
	var group := DayKit.row(2)
	col.add_child(group)
	return group


## 대열에 선 한 사람 (이름 PartySlot_<id>): 서 있는 모습 + 이름표 (직업 · 레벨, 나쁜 상태면 그것)
func _spot(id: String, fixed: bool, tall: float) -> Button:
	var b: Button = _floor("PartySlot_" + id, tall)
	var figure := LordLook.Figure.new().setup(run, run.territory, id, 2)
	figure.position = Vector2(-20, 0)
	figure.size = Vector2(_spot_w + 40, tall - 46)
	b.add_child(figure)
	var lord: bool = id == "lord"
	var h: Dictionary = run.hunter(id)
	var warn: String = "" if lord else _short_state(id)
	var block: String = "" if lord or fixed else run.party_block_reason(id)
	figure.dim = block != ""
	_plate(b, "미라벨" if lord else String(h.get("name", id)),
		"%s · Lv %d" % ["영주" if lord else String(rules.hunter_job_names.get(String(h.get("job", "")), "")), int(run.levels.get(id, 1))] if warn == "" else warn, warn != "")
	if lord:
		b.tooltip_text = "영주는 늘 함께 나갑니다. 누르면 상태창"
		b.pressed.connect(func() -> void: status_requested.emit("lord"))
		return b
	b.tooltip_text = "서장 동안은 늘 함께 갑니다" if fixed else "%s\n누르면 빠집니다 · 오른쪽 클릭 = 상태창" % (block if block != "" else _state_text(id))
	b.pressed.connect(_toggle.bind(id))
	_right_click(b, id)
	return b


## 빈 자리 · 잠긴 자리
func _bare(node_name: String, tex: Texture2D, title: String, sub: String, tall: float) -> Button:
	var b: Button = _floor(node_name, tall)
	b.disabled = true
	if tex != null:
		var pic: TextureRect = DayKit.picture(tex, 90.0)
		pic.position = Vector2((_spot_w - 90.0) / 2.0, tall - 156)
		pic.size = Vector2(90, 90)
		b.add_child(pic)
	_plate(b, title, sub, false)
	return b


## 발밑 자리: 평소엔 바닥의 타원만, 마우스를 올리면 밝아짐
func _floor(node_name: String, tall: float) -> Button:
	var b := Spot.new()
	b.name = node_name
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(_spot_w, tall)
	for look: String in ["normal", "hover", "pressed", "disabled", "focus"]:
		b.add_theme_stylebox_override(look, StyleBoxEmpty.new())
	return b


func _plate(b: Button, title: String, sub: String, bad: bool) -> void:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", CozyTheme.tile(CozyTheme.PINK if bad else CozyTheme.PAPER, CozyTheme.BAD if bad else CozyTheme.HONEY, 2.0))
	panel.position = Vector2(2, b.custom_minimum_size.y - 46)
	panel.size = Vector2(_spot_w - 4, 46)
	b.add_child(panel)
	var col := DayKit.column(-2)
	panel.add_child(col)
	for entry: Array in [[title, DayKit.BODY, CozyTheme.INK], [sub, DayKit.NOTE, CozyTheme.BAD if bad else CozyTheme.INK2]]:
		var label: Label = DayKit.text(String(entry[0]), int(entry[1]), entry[2])
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.clip_text = true
		col.add_child(label)
	DayKit.let_through(b)


## 다친 동료 「하겐 · 부상 40% · 저녁 6시에 85% [피로 치료 · 피 18]」 (C-306)
func _heal_row(id: String) -> HBoxContainer:
	var row := DayKit.row(10)
	row.name = "HealRow_" + id
	row.add_child(DayKit.text("%s · %s" % [String(run.hunter(id).name), run.beds.full_text(id)], DayKit.BODY, CozyTheme.day_ink(Color(1.0, 0.55, 0.45))))
	var heal: Button = _heal(id)
	heal.custom_minimum_size.x = 150
	row.add_child(heal)
	return row


func _heal(id: String) -> Button:
	return StatusScreen.heal_button(run, id, func() -> void:
		changed.emit()
		if is_inside_tree() and not is_queued_for_deletion():
			build.call_deferred())


## 남은 동료 카드 + 아래 한 줄 상태 (다쳤으면 피로 치료)
func _card(id: String, guild: bool) -> Control:
	var box := DayKit.column(3)
	box.name = "PartyCard_" + id
	var info: Dictionary = CompanionCards.info_hunter(run, rules, id)
	var card: Button = DayKit.pick_card(false, _toggle.bind(id), "Card_" + id)
	card.toggle_mode = false
	card.custom_minimum_size = CARD
	var col := DayKit.column(4)
	col.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 7)
	card.add_child(col)
	var top := DayKit.row(8)
	col.add_child(top)
	top.add_child(LordLook.portrait(LordLook.face(run, run.territory, id), Vector2(62, 66)))
	var words := DayKit.column(2)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	top.add_child(words)
	var who: Label = DayKit.text(String(info.name), DayKit.HEAD)
	who.clip_text = true
	words.add_child(who)
	words.add_child(DayKit.text("%s · Lv %d" % [rules.hunter_job_names.get(info.job, info.job), int(run.levels.get(id, 1))], DayKit.NOTE, CozyTheme.INK2))
	words.add_child(LordPeople.stars(int(info.star)))
	var chips := DayKit.row(3)
	col.add_child(chips)
	var now: Dictionary = LordLook.stats_of(run, id)
	for key: String in now:
		chips.add_child(LordLook.chip(key, int(now[key])))
	DayKit.let_through(card)
	var block: String = run.party_block_reason(id)
	if block != "" or not guild:
		card.modulate = Color(1, 1, 1, 0.6)
	var tip: String = CompanionCards.tip(info)
	var why: String = block if block != "" else ("길드를 지으면 데려갈 수 있습니다" if not guild else "")
	if why != "":
		tip += "\n[color=#ff9977]%s[/color]" % why
	if tip_on.is_valid():
		tip_on.call(card, "party:" + id, func() -> String: return tip)
	else:
		card.tooltip_text = tip.replace("[b]", "").replace("[/b]", "").replace("[/color]", "").replace("[color=#ff9977]", "")
	_right_click(card, id)
	box.add_child(card)
	var state: Label = DayKit.text(_state_text(id), DayKit.NOTE, CozyTheme.day_ink(Color(1.0, 0.55, 0.45) if block != "" else Color(1, 1, 1, 0.8)), CARD.x)
	state.name = "State"
	state.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if run.blood_heal_cost(id) > 0:
		var row := HBoxContainer.new()
		row.name = "HealRow_" + id
		var heal: Button = _heal(id)
		heal.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(heal)
		box.add_child(row)
	box.add_child(state)
	return box


## 카드 아래 한 줄: 피로 (지침 · 녹초면 공격 −n%) · 배고픔 · 부상 · 쓰러지기 직전
func _state_text(id: String) -> String:
	if run.injured.has(id):
		return run.beds.full_text(id) if run.beds.is_hurt(id) else "부상"
	if run.too_tired(id):
		return "쓰러지기 직전"
	var fatigue: int = run.evening_fatigue(id)  # 낮 일까지 셈한 저녁 피로 (C-195)
	var text: String = "저녁 피로 %d" % fatigue
	var stage: int = rules.fatigue_stage(fatigue)
	if stage >= 1:
		text += " (%s · 공격 −%d%%)" % [["", "지침", "녹초"][mini(stage, 2)], roundi(rules.fatigue_attack_cut[mini(stage, 2)] * 100)]
	if run.territory != null:
		var hunger: int = run.territory.companion_hunger_stage(id)  # 배고픔 (C-015)
		if hunger > 0:
			text += " · " + TerritoryLogic.HUNGER_NAMES[hunger]
	if run.beds.is_hurt(id):  # 다친 채 돌아옴 (C-263)
		text += " · " + run.beds.full_text(id)
	return text


## 칸 안의 짧은 경고 (없으면 "" → 앞줄 · 뒷줄을 보임)
func _short_state(id: String) -> String:
	if run.injured.has(id):
		return run.beds.state_text(id) if run.beds.is_hurt(id) else "부상"
	if run.too_tired(id):
		return "쓰러지기 직전"
	if run.beds.is_hurt(id):
		return run.beds.state_text(id)
	var stage: int = mini(rules.fatigue_stage(run.evening_fatigue(id)), 2)
	return "%s · 공격 −%d%%" % [["", "지침", "녹초"][stage], roundi(rules.fatigue_attack_cut[stage] * 100)] if stage >= 1 else ""


## 누르기: 넣기 · 빼기 (못 하면 아래 한 줄 2초)
func _toggle(id: String) -> void:
	var result: String = run.party_toggle(id)
	if result != "in" and result != "out":
		_say(result)  # 못 넣음: 아래 한 줄 (다시 그려 눌린 카드 테두리를 되돌림, 한 줄은 남음)
		build.call_deferred()
		return
	changed.emit()  # 영주 메뉴는 창을 통째로 다시 그림 (이 부품도 새로)
	if is_inside_tree() and not is_queued_for_deletion():
		build.call_deferred()


func _say(text: String) -> void:
	if is_instance_valid(_msg):
		_msg.text = text
		_msg.visible = true
	_msg_left = MSG_SECONDS
	_pending_msg = text


func _right_click(control: Control, id: String) -> void:
	control.gui_input.connect(func(event: InputEvent) -> void:
		var click := event as InputEventMouseButton
		if click != null and click.pressed and click.button_index == MOUSE_BUTTON_RIGHT:
			status_requested.emit(id)
			control.accept_event())


func _note(text: String, size_px: int, color: Color) -> Label:
	var label: Label = DayKit.text(text, size_px, CozyTheme.day_ink(color), 200.0)
	_low.add_child(label)
	return label


## 밤 야영지 그림 (battle/bg/camp_night를 두 배로)
class Camp extends Control:
	func _ready() -> void:
		texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		resized.connect(queue_redraw)

	func _draw() -> void:
		var bg: Texture2D = DarkHud.tex("bg/camp_night")
		if bg != null:
			var part: Vector2 = (size / 2.0).min(bg.get_size())
			draw_texture_rect_region(bg, Rect2(Vector2.ZERO, size), Rect2(Vector2((bg.get_width() - part.x) / 2.0, 62), part), Color(1.25, 1.2, 1.3))
		draw_rect(Rect2(Vector2.ZERO, size), LordLook.DARK, false, 4.0)


## 설 자리 하나: 발밑 타원. 마우스를 올리면 금빛
class Spot extends Button:
	func _draw() -> void:
		var hot: bool = is_hovered() and not disabled
		draw_set_transform(Vector2(size.x / 2.0, size.y - 56), 0.0, Vector2(1.0, 0.3))
		draw_circle(Vector2.ZERO, 54.0, Color(LordLook.GOLD, 0.45) if hot else Color(0, 0, 0, 0.3))
		draw_arc(Vector2.ZERO, 54.0, 0.0, TAU, 32, LordLook.GOLD if hot else Color(1, 1, 1, 0.25), 3.0)
