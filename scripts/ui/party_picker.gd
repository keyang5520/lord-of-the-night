class_name PartyPicker
extends VBoxContainer
## 밤 파티 고르기 부품 (C-168): 영주 메뉴 「파티」 창 · 출발 준비 ① 파티 칸이 같이 씀. 웹으로 치면 두 페이지가 같이 쓰는 컴포넌트.
## 위: 칸 줄 (미라벨 · 동료 칸 = 길드 칸 · 다음 레벨 칸 🔒, 칸마다 앞줄 / 뒷줄) · 아래: 동료 카드 (동료 창과 같은 카드, 파티에 든 카드는 금색 + ⚔).
## 누르기: 밖의 카드 → 빈 칸에 · 파티 칸 / 금색 카드 → 빠짐 · 오른쪽 클릭 → 상태창. 바뀐 것은 바로 RunState.party_pick에 (따로 [확인] 없음).

signal changed
## 오른쪽 클릭 · 미라벨 칸: 그 유닛 상태창 (unit_id)
signal status_requested(unit_id: String)

const SLOT_SIZE: Vector2 = Vector2(112, 150)
const MSG_SECONDS: float = 2.0
## 파티 창의 미라벨 얼굴 (C-232): 대화창 초상
const LORD_FACE: String = "res://assets/portraits/mirabel_smug.png"

var run: RunState
var rules: TerritoryRules
## 카드 툴팁 (영지 화면의 tip_on(control, key, make)) — 없으면 그냥 tooltip_text
var tip_on: Callable = Callable()
var _msg: Label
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
	var head := Label.new()
	head.name = "PartyHead"
	head.text = "오늘 밤 파티 · 영주 + 동료 %d / %d칸%s" % [going.size(), maxi(cap, fixed.size()), " (길드 %d레벨)" % level if level > 0 else ""]
	head.add_theme_font_size_override("font_size", 14)
	head.add_theme_color_override("font_color", CozyTheme.day_ink(Color(1.0, 0.85, 0.5)))
	add_child(head)
	# 칸 줄
	var units: Array[UnitData] = [Units.of("lord")]
	for id: String in going:
		units.append(Units.of(id))
	var rows: Dictionary = run.party_rows(units)
	var slot_row := HBoxContainer.new()
	slot_row.name = "PartySlots"
	slot_row.add_theme_constant_override("separation", 6)
	add_child(slot_row)
	var lord_face: Texture2D = load(LORD_FACE) if ResourceLoader.exists(LORD_FACE) else PixelArt.unit("lord")  # 대화창 초상 (C-232): 동료 초상과 크기 · 느낌을 맞춤
	var lord_slot: Button = _slot("PartySlot_lord", lord_face, ["미라벨", "영주", String(rows.get("lord", ""))], Color(0.35, 0.08, 0.14))
	lord_slot.tooltip_text = "영주 (늘 함께, 뺄 수 없음). 누르면 상태창"
	lord_slot.pressed.connect(func() -> void: status_requested.emit("lord"))
	slot_row.add_child(lord_slot)
	var total: int = maxi(cap, shown.size())
	for i in total:
		if i < shown.size():
			var id: String = shown[i]
			var h: Dictionary = run.hunter(id)
			var block: String = run.party_block_reason(id) if not fixed.has(id) else ""
			var lines: Array = [String(h.get("name", id)), "%s %s Lv%d" % ["★".repeat(int(h.get("star", 1))), String(rules.hunter_job_names.get(String(h.get("job", "")), "")), int(run.levels.get(id, 1))],
				"🔒 늘 동행" if fixed.has(id) else (_short_state(id) if _short_state(id) != "" else String(rows.get(id, "")))]
			var slot: Button = _slot("PartySlot_" + id, PortraitArt.hunter(id, String(h.get("named", "")), String(h.get("job", ""))), lines,
				Color(0.45, 0.1, 0.1) if block != "" else Color(0.14, 0.16, 0.22))
			slot.tooltip_text = "서장 동안 늘 동행 (뺄 수 없음)" if fixed.has(id) else ("%s\n누르면 파티에서 뺌 · 오른쪽 클릭 = 상태창" % block if block != "" else "%s\n누르면 파티에서 뺌 · 오른쪽 클릭 = 상태창" % _state_text(id))
			slot.pressed.connect(_toggle.bind(id))
			_right_click(slot, id)
			slot_row.add_child(slot)
		else:
			var empty: Button = _slot("PartySlot_empty_%d" % i, null, ["빈 칸"], Color(0.1, 0.1, 0.12))
			empty.disabled = true
			slot_row.add_child(empty)
	if level < (rules.guild_slots_story.size() - 1):  # 다음 레벨에 열리는 칸 하나
		var locked: Button = _slot("PartySlot_locked", null, ["🔒", "길드", "%d레벨이면 열림" % (level + 1)], Color(0.08, 0.08, 0.1))
		locked.disabled = true
		slot_row.add_child(locked)
	_msg = Label.new()
	_msg.name = "PartyMsg"
	_msg.add_theme_font_size_override("font_size", 13)
	_msg.add_theme_color_override("font_color", CozyTheme.day_ink(Color(1.0, 0.6, 0.45)))
	if _msg_left > 0.0:
		_msg.text = _pending_msg
	_msg.visible = _msg.text != ""
	add_child(_msg)
	if cap == 0 and fixed.is_empty():
		_note("길드를 지으면 동료를 데려갈 수 있어요", Color(1, 1, 1, 0.5))
	# 동료 카드 줄
	if run.hunter_list.is_empty():
		var none: Label = _note("아직 동료가 없습니다", Color(1, 1, 1, 0.8))
		none.name = "PartyEmpty"
		_note("동료: 밤 사냥에서 위험에 빠진 사람을 구하면 합류", Color(1, 1, 1, 0.6))
	else:
		_heal_rows()
		var rest: Array[Dictionary] = run.hunter_list.filter(func(h: Dictionary) -> bool: return not shown.has(String(h.id)))  # 칸에 든 사람은 위에만: 같은 얼굴이 두 번 안 나옴
		_note("남은 동료 (눌러서 넣기)" if not rest.is_empty() else "모두 함께 갑니다. 위 칸을 누르면 뺍니다.", Color(1, 1, 1, 0.75))
		var grid := GridContainer.new()
		grid.name = "PartyCards"
		grid.columns = 5
		grid.add_theme_constant_override("h_separation", 8)
		grid.add_theme_constant_override("v_separation", 10)
		var pad := MarginContainer.new()  # ★이 카드 위에 걸쳐서 위 여백
		pad.add_theme_constant_override("margin_top", 10)
		pad.add_child(grid)
		add_child(pad)
		for h: Dictionary in rest:
			grid.add_child(_card(String(h.id), shown.has(String(h.id)), cap > 0 or not fixed.is_empty()))
	if CozyTheme.day():  # 출발 준비에서는 바로 아래가 [출발]이라 안 보임
		_note("밤 파티는 갈림길로 나갈 때 그대로 데려갑니다.", Color(1, 1, 1, 0.45))


## 다친 동료마다 「하겐 · 부상 2일 [피로 치료 · 피 30]」 (C-306): 카드보다 위라 굴리지 않아도 보임
func _heal_rows() -> void:
	for h: Dictionary in run.hunter_list:
		var id: String = String(h.id)
		if run.blood_heal_cost(id) <= 0:
			continue
		var row := HBoxContainer.new()
		row.name = "HealRow_" + id
		row.add_theme_constant_override("separation", 10)
		var who := Label.new()
		who.text = "%s · %s" % [String(h.name), "부상 %d일" % int(run.injury_days[id]) if run.injury_days.has(id) else "다침 (HP %d%%로 시작)" % run.wound_start_pct(id)]
		who.add_theme_font_size_override("font_size", 14)
		who.add_theme_color_override("font_color", CozyTheme.day_ink(Color(1.0, 0.55, 0.45)))
		row.add_child(who)
		var heal: Button = StatusScreen.heal_button(run, id, func() -> void:
			changed.emit()
			if is_inside_tree() and not is_queued_for_deletion():
				build.call_deferred())
		heal.custom_minimum_size.x = 150
		row.add_child(heal)
		add_child(row)


## 동료 카드 + 아래 한 줄 상태
func _card(id: String, in_party: bool, guild: bool) -> Control:
	var box := VBoxContainer.new()
	box.name = "PartyCard_" + id
	box.add_theme_constant_override("separation", 2)
	var info: Dictionary = CompanionCards.info_hunter(run, rules, id)
	if in_party:
		info.name = "⚔ " + String(info.name)
	var card: Button = CompanionCards.make_card(info, PortraitArt.hunter(id, String(info.named), String(info.job)), 196.0)  # 칸 줄 아래 굴리지 않고 보이게 낮은 카드
	card.toggle_mode = true
	card.set_pressed_no_signal(in_party)  # 파티에 든 카드 = 금색 테두리
	var block: String = run.party_block_reason(id)
	var dim: bool = (block != "" and not in_party) or not guild
	if dim:
		card.modulate = Color(1, 1, 1, 0.45)
	var tip: String = CompanionCards.tip(info)
	var why: String = block if block != "" else ("길드를 지으면 데려갈 수 있음" if not guild else "")
	if why != "":
		tip += "\n[color=#ff9977]%s[/color]" % why
	var map_line: String = String(CompanionCards.JOB_MAP_TEXT.get(String(info.job), ""))
	if map_line != "" and not tip.contains(map_line):
		tip += "\n" + map_line
	if tip_on.is_valid():
		tip_on.call(card, "party:" + id, func() -> String: return tip)
	else:
		card.tooltip_text = tip.replace("[b]", "").replace("[/b]", "").replace("[/color]", "").replace("[color=#ff9977]", "")
	card.pressed.connect(_toggle.bind(id))
	_right_click(card, id)
	box.add_child(card)
	var state := Label.new()
	state.name = "State"
	state.text = _state_text(id)
	state.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	state.custom_minimum_size.x = CompanionCards.CARD_SIZE.x
	state.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	state.add_theme_font_size_override("font_size", 13)
	state.add_theme_color_override("font_color", CozyTheme.day_ink(Color(1.0, 0.55, 0.45) if block != "" else Color(1, 1, 1, 0.7)))
	box.add_child(state)
	return box


## 카드 아래 한 줄: 피로 (지침 · 녹초면 공격 −n%) · 배고픔 · 부상 · 쓰러지기 직전
func _state_text(id: String) -> String:
	if run.injured.has(id):
		return "부상 %d일" % int(run.injury_days.get(id, 1))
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
	if run.wound_start_pct(id) < 100:  # 다친 채 돌아옴 (C-263)
		text += " · 다침 (HP %d%%로 시작)" % run.wound_start_pct(id)
	return text


## 칸 안의 짧은 경고 (없으면 "" → 앞줄 · 뒷줄을 보임)
func _short_state(id: String) -> String:
	if run.injured.has(id):
		return "부상 %d일" % int(run.injury_days.get(id, 1))
	if run.too_tired(id):
		return "쓰러지기 직전"
	if run.wound_start_pct(id) < 100:
		return "다침 · HP %d%%" % run.wound_start_pct(id)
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


func _slot(slot_name: String, face: Texture2D, lines: Array, color: Color) -> Button:
	var button := Button.new()
	button.name = slot_name
	button.focus_mode = Control.FOCUS_NONE
	button.custom_minimum_size = SLOT_SIZE
	button.clip_text = true
	button.add_theme_font_size_override("font_size", 15)
	button.text = "\n".join(lines.filter(func(l: Variant) -> bool: return String(l) != ""))
	button.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
	button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	button.expand_icon = true
	if face != null:
		button.icon = face
		button.add_theme_constant_override("icon_max_width", 72)
		button.texture_filter = PortraitArt.filter_for(face)  # 그린 초상은 부드럽게 줄임, 도트는 또렷하게 (C-232)
	var style := StyleBoxFlat.new()
	style.bg_color = color
	if CozyTheme.day():  # 낮 영지 창: 영주 · 못 감 = 분홍, 동료 = 하늘, 빈 칸 = 크림 (C-217)
		style.bg_color = CozyTheme.PAPER2 if color.v < 0.15 else (CozyTheme.PINK if color.r > color.b else CozyTheme.SKY)
	style.set_corner_radius_all(6 if CozyTheme.day() else 0)  # 밤 창은 각짐 (MoonTheme)
	style.set_border_width_all(1)
	style.border_color = CozyTheme.edge(style.bg_color) if CozyTheme.day() else Color(MoonTheme.SILVER, 0.55)
	for state: String in ["normal", "hover", "pressed", "disabled"]:
		button.add_theme_stylebox_override(state, style)
	return button


func _note(text: String, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size", 13)
	label.add_theme_color_override("font_color", CozyTheme.day_ink(color))
	add_child(label)
	return label
