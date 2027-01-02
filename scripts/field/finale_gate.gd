class_name FinaleGate
extends Control
## 영주 성 앞 (1막 결전 · C-119): 성문 · 성벽 위 병사 · 늘어선 우리 편을 보여 주고 그림 카드 둘 (결전 · 항복 권고)로 고르게 함.
## 고르면 짧은 장면이 지나고 picked. 누르거나 ui_accept · ui_cancel로 넘김. 규칙은 NightSites.act, 여기서는 읽어 보여 주기만

signal picked(option: String)
signal left

## 배경 그림 한 도트 = 화면 2
const DOT: float = 2.0
const PANEL_TOP: float = 428.0
const MARGIN: float = 22.0
## 성벽 위에 서는 발 높이 · 성가퀴 틈 (첫 틈 · 간격 · 수)
const WALL_Y: float = 204.0
const GAP_X: float = 54.0
const GAP_WIDE: float = 60.0
const GAPS: int = 11
const GATE := Vector2(864, 380)
const GATE_HOLE := Rect2(808, 240, 112, 142)
const LORD_Y: float = 158.0
const PARTY := Vector2(560, 414)
const BANNERS: Array[Vector2] = [Vector2(150, 232), Vector2(420, 232), Vector2(1056, 232), Vector2(826, 168)]
const TORCHES: Array[Vector2] = [Vector2(300, 262), Vector2(620, 262), Vector2(742, 306), Vector2(986, 306)]
const WARM := Color("ffb35a")
## 장면 길이 (초): 결전 · 항복 권고
const FIGHT_SECONDS: float = 2.7
const YIELD_SECONDS: float = 6.0
const FADE: float = 0.55
## 항복 권고: 걸어감 → 망설임 → 횃불을 내림 → 문이 열림
const WALK_END: float = 1.5
const LOWER_AT: float = 2.9
const OPEN_AT: float = 4.0
const FIGHT_LINE: String = "미라벨: 「문은 열어 주지 않으셔도 돼요. 제가 열게요.」"
const YIELD_LINE: String = "미라벨: 「문을 열어 주세요. 볼일은 남작님께만 있어요.」"
const YIELD_REPLY: String = "성벽 위: 「…남작님만이라는데?」 「그럼 우린 아니네.」"

var facts: Dictionary
## "" = 고르는 중 · 고른 것 · "done"
var phase: String = ""
var _t: float = 0.0
var _clock: float = 0.0
var _party: Array[StageDot] = []
var _guards: Array[StageDot] = []
var _baron: StageDot
var _rows: Array[FoeRow] = []
var _cards: Array[CardArt] = []
var _stage := Control.new()
var _top := VBoxContainer.new()
var _panel := PanelContainer.new()
var _leave := Button.new()
var _line := Label.new()
var _sounds := SceneSounds.new()
var _cues: Dictionary = {}
var _black: float = 1.0


# ── 보여 줄 것 모으기 ──────────────────────────────────

## {lord, battles, missing, party, preps, block, warn, back_days}
static func facts_of(night: NightMapLogic, run: RunState) -> Dictionary:
	var pin: Dictionary = night.pin_here()
	var realm: String = night.site_realm(night.site)
	var favored: bool = night.realm_favor(realm) >= night.rules.finale_favor
	var battles: Array[PackedStringArray] = []
	for line: Variant in pin.battles:
		battles.append(String(line).split("|", false))
	if favored and battles[0].size() > 1:
		battles[0].remove_at(battles[0].size() - 1)
	var missing: Array[PackedStringArray] = []
	for i in battles.size():
		var gone: PackedStringArray = []
		if realm == NightMapLogic.ACT1_FINALE_REALM and i < BaronRules.kept().finale_battles.size():
			var here: PackedStringArray = battles[i].duplicate()
			for id: String in String(BaronRules.kept().finale_battles[i]).split("|", false):
				var k: int = here.find(id)
				if k >= 0:
					here.remove_at(k)
				else:
					gone.append(id)
		missing.append(gone)
	var party: PackedStringArray = []
	for id: String in run.tonight_party_ids():
		party.append(LordLook.hero_id(run, id))
	var more: int = 0  # 줄면 더 몰려오는 호위
	if realm == NightMapLogic.ACT1_FINALE_REALM:
		for wave: String in BaronRules.kept().finale_guards:
			more += wave.split("|", false).size()
	return {"more": more, "lord": String((night.map.finale.get(realm, {}) as Dictionary).get("lord", "영주")), "battles": battles, "missing": missing, "party": party,
		"preps": _preps(night, realm, favored), "block": night.surrender_block(realm), "warn": night.warns(pin), "back_days": night.rules.counter_delay_days}


## 해 둔 준비: [{icon, text, on}]. 못 한 것은 on = false (흐리게)
static func _preps(night: NightMapLogic, realm: String, favored: bool) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var f: Dictionary = night.flags
	if realm == NightMapLogic.ACT1_FINALE_REALM:
		var powder: bool = f.has(Flags.PREP10 + "powder")
		out.append({"icon": "icons/powder", "text": "화약병이 빠짐" if powder else "화약을 못 끊음", "on": powder})
		var road: String = FinalePlan.road_of(f)
		if road == "wolf":
			out.append({"icon": "night_map/icons/glyph_wolf", "text": "늑대인간이 도우러 옴" if f.has(Flags.PREP10 + "wolf") else "늑대와 거래 안 함", "on": f.has(Flags.PREP10 + "wolf")})
		elif FinalePlan.road_soft(f, 2) < 1.0:
			out.append({"icon": "icons/food" if road == "love" else "icons/orders", "text": "남작 쪽 체력 −%d%%" % roundi((1.0 - FinalePlan.road_soft(f, 2)) * 100.0), "on": true})
		var mate: String = String(Vows.NAMES.get(String(f.get(Flags.PREP10 + "bond", "")), ""))
		out.append({"icon": "quest/heart", "text": "%s 함께한 약속" % BattleTypes.josa(mate, "과", "와") if mate != "" else "동료의 부탁 못 들음", "on": mate != ""})
		if String(f.get(FinalePlan.GOLD_KEY, "")) == "bribe":
			out.append({"icon": "icons/gold", "text": "횃불지기 매수", "on": true})
		if String(f.get(Flags.LATE + "eyes", "")) == "scare":
			out.append({"icon": "icons/fear", "text": "겁먹은 병사가 달아남", "on": true})
		if FinalePlan.walk_text(f) != "":
			out.append({"icon": "night_map/icons/glyph_patrol", "text": FinalePlan.walk_text(f).replace("결전 적", "남작 깃발: 적"), "on": FinalePlan.walk_text(f).contains("−")})
	out.append({"icon": "night_map/icons/glyph_base", "text": "마을이 문지기를 빼돌림" if favored else "마을 호감 %d/%d" % [night.realm_favor(realm), night.rules.finale_favor], "on": favored})
	return out


# ── 만들기 ────────────────────────────────────────────

func _init(p_facts: Dictionary) -> void:
	name = "FinaleGate"
	facts = p_facts
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_stage.set_anchors_preset(Control.PRESET_FULL_RECT)
	_stage.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stage.draw.connect(_paint)
	add_child(_stage)
	_line_up()
	_make_top()
	_make_panel()
	_line.name = "GateLine"
	_line.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_line.offset_top = -74.0
	_line.offset_bottom = -18.0
	_line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_line.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	NightMapArt.set_font(_line, 20)
	_line.add_theme_color_override("font_color", MoonTheme.SILVER_HI)
	add_child(_line)
	add_child(_sounds)


func _line_up() -> void:
	var ids: PackedStringArray = facts.party
	for i in ids.size():
		_party.append(StageDot.friend(ids[i], PARTY + Vector2(-88.0 * i, [0.0, -12.0, 2.0][i % 3])))
	var wall: PackedStringArray = (facts.battles as Array)[0]
	for i in wall.size():
		var gap: int = roundi((i + 0.5) * GAPS / wall.size() - 0.5)
		_guards.append(StageDot.foe(wall[i], Vector2(GAP_X + GAP_WIDE * gap, WALL_Y)))
		_guards[-1].tint = Color(0.8, 0.82, 0.98)
	var last: PackedStringArray = (facts.battles as Array)[-1]
	_baron = StageDot.foe(last[0] if not last.is_empty() else "", Vector2(GATE.x, LORD_Y))


func _make_top() -> void:
	_top.position = Vector2(MARGIN, 12)
	_top.custom_minimum_size.x = 660
	_top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_top.add_theme_constant_override("separation", 4)
	add_child(_top)
	_words(_top, "GateTitle", "%s의 성문 앞" % String(facts.lord), 26, MoonTheme.SILVER_HI)
	_words(_top, "GateNote", "들어서면 돌아갈 수 없습니다. 지면 %d일 뒤 밤에 남작이 우리 성으로 옵니다." % int(facts.back_days), 15, MoonTheme.INK)
	if bool(facts.warn):
		_words(_top, "GateWarn", "위험: 지금 우리 힘으로는 질 가능성이 더 큽니다.", 15, Color("ff8a7a"))
	_leave.name = "GateLeave"
	_leave.text = "물러난다 (Esc)"
	_leave.focus_mode = Control.FOCUS_NONE
	NightMapArt.set_font(_leave, 15)
	MoonTheme.style_button(_leave, 8.0)
	_leave.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_leave.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_leave.offset_right = -MARGIN
	_leave.offset_left = -MARGIN
	_leave.offset_top = 14.0
	_leave.pressed.connect(func() -> void: left.emit())
	add_child(_leave)


func _make_panel() -> void:
	_panel.name = "GatePanel"
	_panel.add_theme_stylebox_override("panel", MoonTheme.window(0.94, 8.0))
	_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	_panel.offset_top = PANEL_TOP
	_panel.offset_left = 12.0
	_panel.offset_right = -12.0
	_panel.offset_bottom = -10.0
	add_child(_panel)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 5)
	_panel.add_child(column)
	var chips := HFlowContainer.new()
	chips.name = "GatePreps"
	chips.add_theme_constant_override("h_separation", 6)
	chips.add_theme_constant_override("v_separation", 4)
	column.add_child(chips)
	for prep: Dictionary in facts.preps:
		chips.add_child(_chip(prep))
	var line := HBoxContainer.new()
	line.size_flags_vertical = Control.SIZE_EXPAND_FILL
	line.add_theme_constant_override("separation", 10)
	column.add_child(line)
	var battles: Array[PackedStringArray] = []
	battles.assign(facts.battles)
	var missing: Array[PackedStringArray] = []
	missing.assign(facts.missing)
	var first: int = battles[0].size() + (battles[1].size() if battles.size() > 2 else 0)
	var wall: Control = _battle_box("첫째 판 · 적 %d" % first, 350.0)
	_row(wall, "성벽", battles[0], missing[0])
	if battles.size() > 2:
		_row(wall, "안뜰", battles[1], missing[1])
	line.add_child(wall)
	var hall: Control = _battle_box("둘째 판 · 적 %d%s" % [battles[-1].size(), " + 호위 %d" % int(facts.more) if int(facts.more) > 0 else ""], 196.0)
	_row(hall, "영주", battles[-1], missing[-1])
	line.add_child(hall)
	line.add_child(_card("finale", "결전을 벌인다", "성벽부터 영주까지 모두 상대합니다", ""))
	line.add_child(_card("surrender", "항복을 권한다", "성벽을 건너뛰고 안뜰부터 싸웁니다", String(facts.block)))


func _words(to: Control, node_name: String, text: String, size_px: int, color: Color) -> Label:
	var l := Label.new()
	l.name = node_name
	l.text = text
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	NightMapArt.set_font(l, size_px)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color("0d0a1a"))
	l.add_theme_constant_override("outline_size", 4)
	to.add_child(l)
	return l


func _chip(prep: Dictionary) -> Control:
	var on: bool = bool(prep.on)
	var box := PanelContainer.new()
	box.add_theme_stylebox_override("panel", MoonTheme.box(MoonTheme.DONE_BG if on else MoonTheme.PARCH2, MoonTheme.DONE if on else MoonTheme.LINE, 1, 4, 3))
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", 5)
	box.add_child(line)
	var tex: Texture2D = PinPicture.art(String(prep.icon))
	if tex != null:
		var pic := TextureRect.new()
		pic.texture = tex
		pic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		pic.custom_minimum_size = Vector2(20, 20)
		pic.modulate = Color.WHITE if on else Color(0.5, 0.5, 0.6)
		line.add_child(pic)
	_words(line, "Text", String(prep.text), 15, MoonTheme.INK if on else MoonTheme.INK3)
	return box


func _battle_box(title: String, wide: float) -> Control:
	var box := VBoxContainer.new()
	box.custom_minimum_size.x = wide
	box.add_theme_constant_override("separation", 2)
	_words(box, "Title", title, 15, NightMapArt.RING)
	var line := HBoxContainer.new()
	line.name = "Rows"
	line.size_flags_vertical = Control.SIZE_EXPAND_FILL
	line.add_theme_constant_override("separation", 6)
	box.add_child(line)
	return box


func _row(box: Control, place: String, ids: PackedStringArray, gone: PackedStringArray) -> void:
	var row := FoeRow.new(place, ids, gone)
	box.get_node("Rows").add_child(row)
	_rows.append(row)


func _card(option: String, title: String, note: String, block: String) -> Button:
	var card := Button.new()
	card.name = "Gate_" + option
	card.disabled = block != ""
	card.focus_mode = Control.FOCUS_NONE
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.mouse_default_cursor_shape = Control.CURSOR_FORBIDDEN if card.disabled else Control.CURSOR_POINTING_HAND
	for look: Array in [["normal", MoonTheme.PARCH2, MoonTheme.SILVER], ["hover", MoonTheme.BUTTON_ON, NightMapArt.GUIDE], ["pressed", MoonTheme.BUTTON_ON, NightMapArt.GUIDE], ["disabled", MoonTheme.PARCH2, MoonTheme.LINE]]:
		card.add_theme_stylebox_override(look[0], MoonTheme.box(look[1], look[2], 2, 4, 4))
	var column := VBoxContainer.new()
	column.set_anchors_preset(Control.PRESET_FULL_RECT)
	for side: String in ["left", "top", "right", "bottom"]:
		column.set("offset_" + side, 5.0 if side in ["left", "top"] else -5.0)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_theme_constant_override("separation", 1)
	card.add_child(column)
	var art := CardArt.new(option, String(((facts.battles as Array)[0] as PackedStringArray)[0]), card.disabled)
	column.add_child(art)
	_cards.append(art)
	_words(column, "Title", title, 20, MoonTheme.INK3 if card.disabled else MoonTheme.SILVER_HI).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var small: Label = _words(column, "Note", note if block == "" else "못 함: " + block, 15, Color("ff9d8a") if block != "" else MoonTheme.INK2)
	small.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	small.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	card.pressed.connect(choose.bind(option))
	if option == "surrender" and block == "":
		card.mouse_entered.connect(func() -> void: _rows[0].skipped = true)
		card.mouse_exited.connect(func() -> void: _rows[0].skipped = false)
	return card


# ── 고르기 · 장면 ─────────────────────────────────────

func choose(option: String) -> void:
	if phase != "":
		return
	phase = option
	_t = 0.0
	_line.text = FIGHT_LINE if option == "finale" else YIELD_LINE
	_leave.visible = false
	for node: Control in [_top, _panel]:
		node.mouse_filter = Control.MOUSE_FILTER_IGNORE
		create_tween().tween_property(node, "modulate:a", 0.0, 0.25)
	for card in _panel.find_children("Gate_*", "Button", true, false):
		(card as Button).disabled = true
		(card as Button).mouse_filter = Control.MOUSE_FILTER_IGNORE


## 장면을 끝내고 (까만 화면인 채로) 알림
func skip() -> void:
	if phase == "" or phase == "done":
		return
	var option: String = phase
	go_dark()
	picked.emit(option)


func go_dark() -> void:
	phase = "done"
	_black = 1.0
	_top.visible = false
	_panel.visible = false
	_leave.visible = false
	_line.text = ""
	_stage.queue_redraw()


func _gui_input(event: InputEvent) -> void:
	var mouse := event as InputEventMouseButton
	if mouse != null and mouse.pressed and mouse.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		skip()


## 뒤 지도가 글쇠를 받지 않게 여기서 끝냄 (일시정지 · 자동 사냥 글쇠는 그대로)
func _unhandled_input(event: InputEvent) -> void:
	if not event is InputEventKey:
		return
	var view: Viewport = get_viewport()
	if event.is_action_pressed("ui_cancel") or event.is_action_pressed("ui_accept"):
		view.set_input_as_handled()
		if phase != "":
			skip()
		elif event.is_action_pressed("ui_cancel"):
			left.emit()
	elif ["map_return", "open_map", "camera_home", "open_journal"].any(func(key: String) -> bool: return event.is_action(key)):
		view.set_input_as_handled()


func _process(delta: float) -> void:
	delta = minf(delta, 0.05)
	_clock += delta
	if phase == "done":
		return
	for dot: StageDot in _party + _guards:
		dot.tick(delta)
	if _baron != null:
		_baron.tick(delta)
	for row in _rows:
		row.tick(delta)
	for art in _cards:
		art.tick(delta)
	if phase == "":
		_black = move_toward(_black, 0.0, delta * 2.5)
	else:
		_t += delta
		var long: float = FIGHT_SECONDS if phase == "finale" else YIELD_SECONDS
		_black = clampf((_t - long + FADE) / FADE, 0.0, 1.0)
		if phase == "finale":
			_act_fight(delta)
		else:
			_act_yield(delta)
		if _t >= long:
			skip()
			return
	_stage.queue_redraw()


## 장면의 한 순간: 그 시각을 지나면 한 번만 true
func _cue(at: float) -> bool:
	if _t < at or _cues.has(at):
		return false
	_cues[at] = true
	return true


func _act_fight(delta: float) -> void:
	if _cue(0.0):
		_sounds.play("war_horn", -4.0)
		_party[0].play("cast")
	if _cue(0.45):
		for dot: StageDot in _party.slice(1):
			dot.play("walk")
		for dot: StageDot in _guards:
			dot.swing()
	if _cue(0.75):
		_party[0].play("walk")
	if _cue(1.25):
		_sounds.play("war_drum", -3.0)
		for dot: StageDot in _guards:
			dot.swing()
	if _cue(1.75):
		_sounds.play("war_boom", -1.0)
		_sounds.play("door_break", -2.0)
	for i in _party.size():
		if _t > (0.75 if i == 0 else 0.45):
			_party[i].at.x = minf(_party[i].at.x + 230.0 * delta, GATE.x - 50.0 - 50.0 * i)


func _act_yield(delta: float) -> void:
	if _cue(0.0):
		_party[0].play("walk")
	_party[0].at.x = move_toward(_party[0].at.x, GATE.x - 92.0, 150.0 * delta) if _t < OPEN_AT + 0.7 else move_toward(_party[0].at.x, GATE.x + 10.0, 110.0 * delta)
	if _t > OPEN_AT + 0.7:  # 문 안으로
		_party[0].at.y = move_toward(_party[0].at.y, GATE.y + 8.0, 40.0 * delta)
	if _cue(WALK_END):
		_party[0].play("idle")
	for i in _guards.size():  # 서로 쳐다봄
		if _guards[i].who != null and _t > WALK_END and _t < LOWER_AT:
			_guards[i].who.face = -1 if int(_t / 0.45 + i) % 2 == 0 else 1
	if _cue(WALK_END + 0.35):
		_line.text = YIELD_REPLY
	for i in _guards.size():
		if _cue(LOWER_AT + 0.22 * i):
			_guards[i].play("kneel")
			_sounds.ring("c_lampdie", -5.0)
	if _cue(OPEN_AT):
		_line.text = ""
		_sounds.play("chain_drag", -3.0)
		_sounds.play("c_gate", -2.0)
	if _cue(OPEN_AT + 0.7):
		for dot: StageDot in _party:
			dot.play("walk")
	if _t > OPEN_AT + 0.7:
		for i in range(1, _party.size()):
			_party[i].at.x += 120.0 * delta


## 쇠살문이 올라간 정도 0 ~ 1
func _open() -> float:
	if phase == "surrender":
		return smoothstep(OPEN_AT, OPEN_AT + 1.1, _t)
	return 1.0 if phase == "finale" and _t > 1.75 else 0.0


## 횃불을 든 정도 1 ~ 0 (i번째 병사)
func _held(i: int) -> float:
	return 1.0 - smoothstep(LOWER_AT + 0.22 * i, LOWER_AT + 0.22 * i + 0.5, _t) if phase == "surrender" else 1.0


# ── 그리기 ────────────────────────────────────────────

func _art(file: String) -> Texture2D:
	return PixelArt.texture("finale", file)


func _paint() -> void:
	if phase == "done":
		_stage.draw_rect(Rect2(Vector2.ZERO, _stage.size), Color.BLACK)
		return
	var shake := Vector2.ZERO
	if phase == "finale" and _t > 1.75 and _t < 2.2:
		shake = Vector2(roundf(sin(_t * 90.0) * 5.0), roundf(cos(_t * 77.0) * 4.0))
	_stage.draw_rect(Rect2(Vector2.ZERO, _stage.size), Color.BLACK)
	var whole := Rect2(shake, Vector2(576, 324) * DOT)
	_stage.draw_texture_rect(_art("back"), whole, false)
	if _open() > 0.0:
		StoryArt.glow(_stage, GATE + shake, 190.0, WARM, 0.5 * _open())
	_paint_grate(shake)
	for i in _guards.size():
		_guards[i].paint(_stage, 1.0, Color.WHITE, false)
		if i % 2 == 0:
			_paint_held(_guards[i].at, _held(i))
	if _baron != null:
		_baron.paint(_stage, 1.0, Color.WHITE, false)
	_stage.draw_texture_rect(_art("wall"), whole, false)
	_paint_banners(shake)
	for i in TORCHES.size():
		_paint_torch(TORCHES[i] + shake, i)
	if _open() > 0.0:  # 안뜰 불빛이 길로 쏟아짐
		StoryArt.glow(_stage, GATE + Vector2(-20, 46), 150.0, WARM, 0.55 * _open())
	for i in range(_party.size() - 1, -1, -1):
		_party[i].paint(_stage)
	if phase == "finale":
		_paint_rush()
	_stage.draw_set_transform(Vector2.ZERO)
	if phase != "":  # 위아래 검은 띠
		var band: float = 84.0 * clampf(_t / 0.3, 0.0, 1.0)
		_stage.draw_rect(Rect2(0, 0, _stage.size.x, band * 0.55), Color.BLACK)
		_stage.draw_rect(Rect2(0, _stage.size.y - band, _stage.size.x, band), Color.BLACK)
	if _black > 0.0:
		_stage.draw_rect(Rect2(Vector2.ZERO, _stage.size), Color(0, 0, 0, _black))


func _paint_grate(shake: Vector2) -> void:
	var tex: Texture2D = _art("grate")
	var up: float = roundf(_open() * 62.0)
	if phase == "finale" and _open() > 0.0:  # 부서져 사라짐
		return
	_stage.draw_texture_rect_region(tex, Rect2(GATE_HOLE.position + shake, Vector2(56, 70 - up) * DOT), Rect2(0, up, 56, 70 - up))


func _paint_held(at: Vector2, held: float) -> void:
	var hand: Vector2 = at + Vector2(-24, -62 + (1.0 - held) * 44.0)
	var torch: Texture2D = DarkHud.tex("ui/torch")
	if torch != null:
		_stage.draw_texture_rect(torch, Rect2(hand - Vector2(9, 18), Vector2(18, 36)), false, Color(0.8, 0.8, 0.95))
	if held > 0.05:
		_flame(hand - Vector2(0, 14), held, int(at.x))


func _paint_torch(at: Vector2, i: int) -> void:
	_stage.draw_rect(Rect2(at + Vector2(-3, 0), Vector2(6, 18)), Color("2a1a14"))
	_stage.draw_rect(Rect2(at + Vector2(-7, 0), Vector2(14, 4)), Color("6b6f86"))
	_flame(at + Vector2(0, 2), 1.0, i * 3)


func _flame(at: Vector2, power: float, seed_at: int) -> void:
	var tex: Texture2D = DarkHud.tex("ui/flame")
	StoryArt.glow(_stage, at - Vector2(0, 14), 74.0 + 5.0 * sin(_clock * 9.0 + seed_at), WARM, 0.42 * power)
	if tex == null:
		return
	var frame: int = (int(_clock / 0.13) + seed_at) % 3
	var box: Vector2 = Vector2(24, 30) * power
	_stage.draw_texture_rect_region(tex, Rect2((at - Vector2(box.x / 2.0, box.y)).round(), box), Rect2(frame * 24, 0, 24, 30))


func _paint_banners(shake: Vector2) -> void:
	var tex: Texture2D = _art("banner")
	for i in BANNERS.size():
		var frame: int = (int(_clock / 0.22) + i) % 4
		_stage.draw_texture_rect_region(tex, Rect2(BANNERS[i] + shake, Vector2(30, 50) * DOT * (1.25 if i == 3 else 1.0)) if i != 3 else Rect2(GATE + Vector2(-30, -222) + shake, Vector2(60, 76)), Rect2(frame * 30, 0, 30, 50 if i != 3 else 38))


## 결전: 성벽에서 날아오는 화살 · 문이 부서지는 먼지
func _paint_rush() -> void:
	var arrow: Texture2D = DarkHud.tex("fx/arrow_foe")
	for i in 7:
		var u: float = (_t - 0.7 - i * 0.13) / 0.45
		if arrow == null or u <= 0.0 or u >= 1.0:
			continue
		var from := Vector2(GAP_X + GAP_WIDE * ((i * 3) % GAPS), WALL_Y - 46.0)
		var to := Vector2(250.0 + i * 74.0, 424.0)
		_stage.draw_set_transform(from.lerp(to, u), (to - from).angle())
		_stage.draw_rect(Rect2(-16, -1, 32, 2), Color("d9cfae"))
		_stage.draw_rect(Rect2(14, -3, 5, 6), Color("aeb6cf"))
	_stage.draw_set_transform(Vector2.ZERO)
	var smoke: Texture2D = DarkHud.tex("fx/puff_fly")
	var k: float = (_t - 1.75) / 0.7
	if smoke != null and k > 0.0 and k < 1.0:
		for i in 9:
			var off := Vector2((i % 3 - 1) * 46.0, -20.0 - floorf(i / 3.0) * 44.0) * (1.0 + k * 0.7)
			_stage.draw_texture_rect_region(smoke, Rect2(GATE + off - Vector2(42, 42), Vector2(84, 84)), Rect2(mini(int(k * 6.0), 5) * 28, 0, 28, 28), Color(1, 1, 1, 0.85))


## 판 하나의 적 줄: 나올 적은 도트로, 준비 덕에 빠진 적은 흐린 그림자에 X
class FoeRow extends Control:
	var place: String
	var skipped: bool = false
	var _foes: Array[StageDot] = []
	var _gone: Array[StageDot] = []

	func _init(p_place: String, ids: PackedStringArray, gone: PackedStringArray) -> void:
		name = "Foes_" + p_place
		place = "%s %d" % [p_place, ids.size()]
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		size_flags_vertical = Control.SIZE_EXPAND_FILL
		clip_contents = true
		texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		for id in ids:
			_foes.append(StageDot.foe(id, Vector2.ZERO))
		for id in gone:
			_gone.append(StageDot.foe(id, Vector2.ZERO))

	func tick(dt: float) -> void:
		for dot in _foes:
			dot.tick(dt)
		queue_redraw()

	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), MoonTheme.PARCH2)
		draw_rect(Rect2(0, size.y - 34, size.x, 34), Color("20233c"))
		var all: Array[StageDot] = _foes + _gone
		var gap: float = minf(46.0, (size.x - 62.0) / maxi(all.size() - 1, 1))
		var start: float = size.x / 2.0 - gap * (all.size() - 1) / 2.0
		for i in range(all.size() - 1, -1, -1):
			var dot: StageDot = all[i]
			dot.at = Vector2(start + gap * i, size.y - 12.0 - (8.0 if i % 2 == 1 else 0.0))
			var lost: bool = skipped or _gone.has(dot)
			dot.paint(self, 1.0, Color(0.34, 0.34, 0.46, 0.55) if lost else Color.WHITE)
			if lost:
				var c: Vector2 = dot.at - Vector2(0, 36)
				for s: float in [-1.0, 1.0]:
					draw_line(c + Vector2(-11, -11 * s), c + Vector2(11, 11 * s), Color("160f20"), 8.0)
					draw_line(c + Vector2(-10, -10 * s), c + Vector2(10, 10 * s), MoonTheme.DONE, 4.0)
		var font: Font = NightMapArt.font(15)
		var text: String = place + (" · 건너뜀" if skipped else "")
		draw_string_outline(font, Vector2(7, 19), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, 4, Color("0d0a1a"))
		draw_string(font, Vector2(7, 19), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, MoonTheme.DONE if skipped else MoonTheme.INK)


## 카드의 움직이는 그림: 결전 = 미라벨이 병사를 할큄 · 항복 권고 = 열린 문 앞에서 병사가 무릎 꿇음
class CardArt extends Control:
	var option: String
	var _dim: bool
	var _me: StageDot
	var _foe: StageDot
	var _wait: float = 0.6

	func _init(p_option: String, foe_id: String, dim: bool) -> void:
		option = p_option
		_dim = dim
		size_flags_vertical = Control.SIZE_EXPAND_FILL
		clip_contents = true
		texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		_me = StageDot.friend("mirabel", Vector2.ZERO)
		_foe = StageDot.foe(foe_id, Vector2.ZERO)
		if option == "surrender":
			_foe.play("kneel")

	func tick(dt: float) -> void:
		if _dim:
			return
		_wait -= dt
		if option == "finale" and _wait <= 0.0:
			_wait = 1.7
			_me.swing()
		if _me.tick(dt):
			_foe.hurt()
		_foe.tick(dt)
		queue_redraw()

	func _draw() -> void:
		var fight: bool = option == "finale"
		var crop: Vector2 = size / 2.0
		var from := Vector2(432.0 - crop.x * 0.62, 197.0 - crop.y)
		draw_texture_rect_region(PixelArt.texture("finale", "back"), Rect2(Vector2.ZERO, size), Rect2(from, crop))
		if fight:
			draw_texture_rect_region(PixelArt.texture("finale", "grate"), Rect2((Vector2(404, 120) - from) * 2.0, Vector2(112, 140)), Rect2(0, 0, 56, 70))
		draw_texture_rect_region(PixelArt.texture("finale", "wall"), Rect2(Vector2.ZERO, size), Rect2(from, crop))
		if fight:
			draw_rect(Rect2(Vector2.ZERO, size), Color(0.55, 0.04, 0.12, 0.34))
		else:
			StoryArt.glow(self, Vector2(size.x * 0.62, size.y - 20.0), 96.0, WARM, 0.55)
		_me.at = Vector2(size.x * (0.36 if fight else 0.26), size.y - 6.0)
		_foe.at = Vector2(size.x * (0.66 if fight else 0.72), size.y - 6.0)
		_foe.paint(self)
		_me.paint(self)
		if _dim:
			draw_rect(Rect2(Vector2.ZERO, size), Color(0.07, 0.06, 0.12, 0.66))
			var lock: Texture2D = PixelArt.texture("quest", "lock")
			if lock != null:
				var s: Vector2 = Vector2(lock.get_size()) * 2.0
				draw_texture_rect(lock, Rect2((size - s) / 2.0, s), false)
