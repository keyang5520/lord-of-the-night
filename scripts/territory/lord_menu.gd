class_name LordMenu
extends Control
## 왼쪽 위 「영주」 탭 (C-092 · C-218, screens.md ⑧-1): 밝은 종이 판 = 영주 동그라미 + 큰 레벨 패.
## 동그라미를 누르면 아래로 작은 동그라미 (인벤토리 · 칙령 · 상태창 · 동료 · 파티),
## 작은 동그라미를 누르면 가운데 창. 다섯 창은 한 벌 (LordLook): 같은 크기 · 같은 자리 · 같은 머리, 머리의 탭 (Tab · ← →)으로 바로 오감. 웹으로 치면 화면 구석 플로팅 버튼 (FAB) + 펼쳐지는 메뉴 + 가운데 모달.
## 시계는 안 멈춤 (서재 창처럼). 밤에는 없음 (영지 화면에서만).
## 자신은 화면 전체를 덮지만 마우스는 그대로 통과 (IGNORE) — 바깥을 누르면 접히는 것만 여기서 봄.

const BIG: float = 76.0
const SMALL: float = 48.0
const MARGIN: float = 8.0
## 작은 동그라미: [id, 아이콘, 이름] — 위(영주 탭 바로 아래)부터 아래로
const ITEMS: Array[Array] = [
	["inventory", "backpack", "인벤토리"],
	["edicts", "scroll", "칙령"],
	["status", "bat", "상태창"],
	["companions", "sword", "동료"],
	["party", "users", "파티"],  # C-168: 밤 파티 고르기 (동료 바로 아래, 깃발 아이콘이 없어 users)
]

var scene: TerritoryScene
## 영주 동그라미 (이름 LordButton, 안내 고리 대상) · 작은 동그라미 id → Button (이름 LordItem_<id>)
var lord_button: Button
## 영주 레벨 패 (이름 LordLevel, C-144): 누르면 상태창
var level_badge: LordLevel
## 영주 탭 판 (이름 LordCard, C-218)
var card: PanelContainer
var item_buttons: Dictionary = {}
var _items_box: VBoxContainer
var _rows: Dictionary = {}
var _dots: Dictionary = {}
var _bar: VBoxContainer
## 가운데 창 (이름 LordWindow) · 지금 연 창 id ("" = 닫힘)
var window: PanelContainer
var current: String = ""
## 창 뒤를 어둡게 (누름은 그대로 지나감)
var _dim: ColorRect
var _title: Label
var _frame: VBoxContainer
var _body: Control
var _expanded: bool = false
## 창마다 보던 자리 (다시 그리거나 탭을 오가도 남음): 칙령 (EdictPanel) · 가방 (LordBag) · 동료 (LordPeople)
var edict_state: Dictionary = {}
var bag_state: Dictionary = {}
var people_state: Dictionary = {}
## 상태창 (C-093): 영주 · 동료 같은 모양의 큰 가로 창
var status: StatusScreen


func _init(p_scene: TerritoryScene) -> void:
	scene = p_scene
	name = "LordMenu"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_bar = VBoxContainer.new()
	_bar.name = "LordBar"
	_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bar.add_theme_constant_override("separation", 6)
	add_child(_bar)
	_items_box = VBoxContainer.new()
	_items_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_items_box.add_theme_constant_override("separation", 6)
	_items_box.visible = false
	for entry: Array in ITEMS:
		var id: String = entry[0]
		var row := HBoxContainer.new()
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_theme_constant_override("separation", 6)
		var button := _round("", SMALL)
		button.icon = LordLook.tab_icon(id)  # 창 머리 탭과 같은 그림
		button.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		for state: String in ["icon_normal_color", "icon_hover_color", "icon_pressed_color", "icon_hover_pressed_color", "icon_focus_color"]:
			button.add_theme_color_override(state, Color.WHITE)  # 도트 그림은 제 색 그대로
		button.name = "LordItem_" + id
		button.pressed.connect(func() -> void: open(id))
		row.add_child(button)
		row.add_child(_caption(entry[2], id))
		_items_box.add_child(row)
		item_buttons[id] = button
		_rows[id] = row
		_dots[id] = _dot(button, SMALL)
	card = PanelContainer.new()  # 밝은 종이 판 (시계 · 할 일 상자와 같은 모양, C-218)
	card.name = "LordCard"
	var card_style: StyleBoxTexture = CozyTheme.window()
	card_style.set_content_margin_all(CozyTheme.FRAME)
	card.add_theme_stylebox_override("panel", card_style)
	card.mouse_filter = Control.MOUSE_FILTER_STOP  # 판을 눌러도 아래 지도가 안 눌리게
	card.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_bar.add_child(card)
	var lord_row := HBoxContainer.new()  # 영주 동그라미 + 오른쪽 레벨 패 (C-144)
	lord_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lord_row.add_theme_constant_override("separation", 5)
	card.add_child(lord_row)
	level_badge = LordLevel.new(true)
	level_badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	level_badge.pressed.connect(func() -> void:
		if not (status.visible and status.unit_id == "lord"):
			open("status"))
	lord_button = _round("", BIG)
	lord_button.name = "LordButton"
	lord_button.tooltip_text = "영주 메뉴 (C)"
	lord_button.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST  # 도트는 또렷하게
	for state: String in ["normal", "hover", "pressed", "hover_pressed"]:  # 얼굴이 동그라미를 꽉 채우게 (38칸 × 2배)
		lord_button.get_theme_stylebox(state).set_content_margin_all(0.0)
	_show_mask()
	lord_button.pressed.connect(toggle)
	lord_row.add_child(lord_button)
	lord_row.add_child(level_badge)
	_dots["lord"] = _dot(lord_button, BIG)
	_bar.add_child(_items_box)
	_dim = ColorRect.new()
	_dim.name = "LordDim"
	_dim.color = Color(0.08, 0.03, 0.08, 0.5)
	_dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dim.visible = false
	add_child(_dim)
	_build_window()
	status = StatusScreen.new(scene)
	add_child(status)


func _ready() -> void:
	_place_bar()
	get_viewport().size_changed.connect(_place_bar)
	(func() -> void: level_badge.show_run(scene.the_run)).call_deferred()  # 붙은 뒤 한 번 (오른 경험치는 차오름)


func _place_bar() -> void:
	_bar.reset_size()
	_bar.position = Vector2(MARGIN, MARGIN)


## 가운데 창 자리: 늘 화면 한가운데 (다섯 창이 같은 자리)
func _center_spot() -> Vector2:
	return ((size - LordLook.WINDOW) / 2.0).round().max(Vector2.ZERO)


## 가운데 창 (다섯 가운데 하나)이 떠 있나
func window_up() -> bool:
	return window.visible or status.visible


# ── 펼치기 · 접기 ─────────────────────────────────────

func expanded() -> bool:
	return _expanded


func is_open() -> bool:
	return expanded() or window_up()


## 영주 동그라미: 펼침 ↔ 접힘 (창도 닫음)
func toggle() -> void:
	if is_open():
		close()
	else:
		expand()


func expand() -> void:
	if scene.tabs != null and scene.tabs.active == "library":  # 왼쪽 서재 창과 자리가 겹침 → 서재를 접음
		scene.tabs.toggle("")
	if scene.hud.log_visible():  # 왼쪽 아래 사건 기록과도 (C-219)
		scene.hud.close_popup()
	_expanded = true
	refresh()
	if window_up():
		return
	lord_button.set_pressed_no_signal(true)
	var shown: Array[Control] = []
	for entry: Array in ITEMS:  # 위(인벤토리)부터 차례로 튀어나옴
		var row: Control = _rows[entry[0]]
		if row.visible:
			shown.append(row)
	for i in shown.size():
		var button: Button = shown[i].get_child(0) as Button
		button.pivot_offset = Vector2(SMALL, SMALL) / 2.0
		button.scale = Vector2(0.3, 0.3)
		shown[i].modulate.a = 0.0
		var tween := create_tween().set_parallel(true)
		tween.tween_property(button, "scale", Vector2.ONE, 0.15).set_delay(i * 0.03).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tween.tween_property(shown[i], "modulate:a", 1.0, 0.1).set_delay(i * 0.03)
	_place_bar.call_deferred()


func close() -> void:
	_expanded = false
	_items_box.visible = false
	_dim.visible = false
	window.visible = false
	status.visible = false
	current = ""
	edict_state.clear()
	lord_button.set_pressed_no_signal(false)
	_place_bar.call_deferred()


## 작은 동그라미 · 창 머리의 탭 · 단축키 → 그 창 (같은 창이면 닫음). 연 창의 ●는 지움.
## 「동료」는 늘 동료 탭부터 (C-275). 사람 큰 창 (6 · 2 키)은 먼저 닫힘
func open(id: String) -> void:
	_close_people()
	if window_up() and current == id and (id != "status" or status.unit_id == "lord"):
		close()
		refresh()
		return
	if not expanded():
		expand()
	current = id
	people_state.erase("tab")
	edict_state.clear()
	scene.the_run.see_menu(id)
	if id == "status":
		window.visible = false
		show_status("lord")
		return
	status.visible = false
	window.visible = true
	refresh()


## 머리의 탭: 지금 탭을 다시 눌러도 닫히지 않음
func _go(id: String) -> void:
	if id == current and (id != "status" or status.unit_id == "lord"):
		refresh()
		return
	open(id)


## 탭 옆으로 (Tab · ← →)
func _turn(delta: int) -> void:
	var at: int = ITEMS.find_custom(func(e: Array) -> bool: return e[0] == current)
	_go(String(ITEMS[posmod(at + delta, ITEMS.size())][0]))


## 상태창의 「◂ 목록으로」: 카드 창에서 왔으면 보던 탭 그대로 카드 창 (C-275)
func back_to_cards() -> void:
	current = "companions"
	status.visible = false
	window.visible = true
	refresh()


## 상태창 (C-093): 영주 · 동료. from_cards = 카드 창에서 옴 (「◂ 목록으로」가 돌아갈 곳, C-275)
func show_status(unit_id: String, slot: String = "", pick_uid: int = 0, from_cards: bool = false) -> void:
	_close_people()
	_expanded = true
	current = "status"
	window.visible = false
	status.from_cards = from_cards
	status.show_unit(unit_id, false, slot, pick_uid)  # 바로 아래 refresh()가 상태창도 그림 (C-233)
	refresh()


## 사람 큰 창 (C-238)이 열려 있으면 닫음: 영주 메뉴 창과 겹치지 않게
func _close_people() -> void:
	if scene.side_view == "residents":
		scene.close_selection()


## 할 일 줄에서 바로 장비 칸으로 (C-235): 상태창 + 그 칸 격자, uid가 있으면 그 장비를 고른 채
func open_gear(unit_id: String, slot: String, uid: int = 0) -> void:
	if not expanded():
		expand()
	edict_state.clear()
	scene.the_run.see_menu("status")
	show_status(unit_id, slot, uid)


## 「가면」 (MaskFace): 영주 초상이 의심 단계를 따라감. 단계가 바뀌면 한 번 튐 (숫자를 안 봐도 알아채게)
var _mask: int = -1


func _show_mask() -> void:
	var secret: SecretLogic = scene.terr.secret
	var now: int = MaskFace.index(secret)
	level_badge.show_mask("미라벨 · %s" % MaskFace.label(secret), MaskFace.color(secret))
	lord_button.tooltip_text = "영주 메뉴 (C)\n가면: %s · 마을은 지금 「%s」" % [MaskFace.label(secret), MaskFace.stage_name(secret)]
	if now == _mask:
		return
	lord_button.icon = MaskFace.icon(secret)
	if _mask >= 0 and is_inside_tree():
		lord_button.pivot_offset = lord_button.size / 2.0
		var pop := create_tween()
		pop.tween_property(lord_button, "scale", Vector2(1.25, 1.25), 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		pop.tween_property(lord_button, "scale", Vector2.ONE, 0.25)
	_mask = now


## 바깥을 누르면 접힘 (지도 빈 곳 · 다른 버튼). 누름은 그대로 아래로 (먹지 않음). Esc = 접힘
func _input(event: InputEvent) -> void:
	var view: Viewport = get_viewport()  # 닫으면서 트리에서 빠지면 나중에는 null
	if not is_open() or ConfirmBox.is_open():
		return
	if event.is_action_pressed("ui_cancel") and not event.is_echo():
		UiSounds.cue("cancel")
		if not (status.visible and status.back()):  # 격자면 정보로, 아니면 다 접힘
			close()
		view.set_input_as_handled()
		return
	if window_up() and event is InputEventKey and _key(event):
		view.set_input_as_handled()
		return
	var click := event as InputEventMouseButton
	if click != null and click.pressed and click.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT]:
		var inside: bool
		if window_up():
			inside = Rect2(_center_spot(), LordLook.WINDOW).has_point(click.position)
		else:
			inside = _bar.get_global_rect().has_point(click.position)
		if not inside:
			close()


## 창이 떠 있을 때의 키: Tab · ← → = 옆 창, ↑ ↓ = 앞 · 다음 것, Enter = 그 창의 할 일. 쓴 키면 true
func _key(event: InputEvent) -> bool:
	if GameStore.now.guide_busy():
		return false
	if event.is_action_pressed("ui_focus_prev", false, true) or event.is_action_pressed("ui_left", false, true):
		_turn(-1)
	elif event.is_action_pressed("ui_focus_next", false, true) or event.is_action_pressed("ui_right", false, true):
		_turn(1)
	elif event.is_action_pressed("ui_up", true, true):
		_step(-1)
	elif event.is_action_pressed("ui_down", true, true):
		_step(1)
	elif event.is_action_pressed("ui_text_submit", false, true):
		_do()
	else:
		return false
	return true


func _step(delta: int) -> void:
	if status.visible:
		status.step(delta)
		return
	match current:
		"inventory":
			(_body.get_child(0) as LordBag).step(delta)
		"edicts":
			EdictPanel.step(scene.the_run, edict_state, delta)
			refresh()
		"companions":
			(_body.get_child(0) as LordPeople).step(delta)


func _do() -> void:
	if status.visible:
		status.main_act()
	elif current == "edicts" and EdictPanel.act(scene.the_run, edict_state):
		scene.refresh()
	elif current == "companions":
		(_body.get_child(0) as LordPeople).main_act()


# ── 다시 그리기 ───────────────────────────────────────

func refresh() -> void:
	var run: RunState = scene.the_run
	level_badge.show_run(run)
	_show_mask()
	var news: Array[String] = run.menu_news()
	var up: bool = window_up()
	for id: String in item_buttons:
		(_dots[id] as Control).visible = news.has(id) and current != id
		(item_buttons[id] as Button).set_pressed_no_signal(up and current == id)
	(_dots["lord"] as Control).visible = not news.is_empty() and not up
	_dim.visible = up
	_items_box.visible = _expanded and not up  # 창이 뜨면 머리의 탭이 대신함
	if status.visible:
		status.position = _center_spot()
		status.refresh()
	if not window.visible:
		return
	window.position = _center_spot()
	for box: Control in [_frame, _body]:
		for child in box.get_children():
			if child != _body:
				box.remove_child(child)
				child.queue_free()
	var head: PanelContainer = make_head(current, "LordWindowClose")
	_title = head.find_child("Title", true, false)
	_frame.add_child(head)
	_frame.move_child(head, 0)
	match current:
		"inventory":
			_body.add_child(LordBag.new().setup(scene, bag_state))
		"edicts":
			var page := VBoxContainer.new()
			_body.add_child(page)
			EdictPanel.build(page, run, edict_state, func() -> void:
				run.see_menu("edicts")
				scene.refresh(), false)
		"companions":
			_body.add_child(LordPeople.new().setup(scene, people_state))
		"party":
			_fill_party()


## 창 머리 (상태창도 같이 씀)
func make_head(id: String, close_name: String) -> PanelContainer:
	return LordLook.head(id, scene.the_run.menu_news(), _go, close_name, func() -> void:
		close()
		refresh())


# ── 창 내용 ───────────────────────────────────────────

## 파티 창 (C-168): 밤 파티 고르기 부품 (출발 준비 ①과 같음). 오른쪽 클릭 · 미라벨 = 상태창
func _fill_party() -> void:
	var picker := PartyPicker.new().setup(scene.the_run, scene.tip_on)
	picker.size = LordLook.BODY
	picker.custom_minimum_size = LordLook.BODY
	picker.status_requested.connect(func(unit_id: String) -> void: show_status(unit_id))
	picker.changed.connect(func() -> void: scene.refresh())
	_body.add_child(picker)
	GameStore.now.first("first_party")  # 처음 파티 창 (class_name 스크립트라 오토로드 이름 대신 경로)


# ── 만들기 도우미 ─────────────────────────────────────

func _build_window() -> void:
	window = PanelContainer.new()  # 밝은 종이 (C-217)
	window.theme = CozyTheme.theme()
	window.add_theme_stylebox_override("panel", CozyTheme.window(LordLook.FRAME))
	window.mouse_filter = Control.MOUSE_FILTER_STOP
	window.name = "LordWindow"
	window.visible = false
	window.custom_minimum_size = LordLook.WINDOW
	window.size = LordLook.WINDOW
	add_child(window)
	_frame = DayKit.column(6)
	window.add_child(_frame)
	_body = Control.new()
	_body.name = "LordBody"
	_body.custom_minimum_size = LordLook.BODY
	_body.clip_contents = true
	_frame.add_child(_body)


func _round(icon_id: String, s: float) -> Button:
	var button := Button.new()
	if icon_id != "":
		button.icon = TerritoryHud.icon(icon_id)
	button.toggle_mode = true
	button.focus_mode = Control.FOCUS_NONE
	button.expand_icon = true
	button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	button.custom_minimum_size = Vector2(s, s)
	button.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	TerritoryTabs.round_style(button, s, s >= BIG)
	return button


## 동그라미 옆 이름: 밝은 종이 딱지. 눌러도 그 창이 열림
func _caption(text: String, id: String) -> Button:
	var b: Button = DayKit.button(text, "tab", func() -> void: open(id), "LordName_" + id)
	b.custom_minimum_size = Vector2(92, 34)
	b.add_theme_font_size_override("font_size", DayKit.HEAD)
	return b


## 동그라미 오른쪽 위 빨간 ●
func _dot(button: Button, s: float) -> Label:
	var dot := Label.new()
	dot.name = "Dot"
	dot.text = "●"
	dot.add_theme_font_size_override("font_size", 14)
	dot.add_theme_color_override("font_color", Color(0.95, 0.2, 0.2))
	dot.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	dot.add_theme_constant_override("outline_size", 3)
	dot.position = Vector2(s - 12, -6)
	dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dot.visible = false
	button.add_child(dot)
	return dot
