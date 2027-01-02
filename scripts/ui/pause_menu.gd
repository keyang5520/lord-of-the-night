class_name PauseMenu
extends CanvasLayer
## 일시정지 메뉴 (C-207, screens.md 「일시정지 메뉴」): 영지 · 밤 지도 · 전투 어디서나 같은 창 하나. Esc 또는 ≡ 로 열고 닫음.
## 돌아가기 · 저장하기 · 불러오기 · 환경설정 · 도움말 · 타이틀 · 종료. 떠 있는 동안 게임 전체가 멈춤 (get_tree().paused).
## 웹으로 치면 전역 모달 + 그 안의 탭 (page). 저장 · 불러오기 규칙은 GameState.

const WIDTH: float = 420.0
const MENU_SCENE: String = "res://scenes/ui/title.tscn"
## 도움말 표: [하는 일, 키]
const HELP: Dictionary = {
	"어디서나": [["메뉴 열기 · 창 닫기", "Esc"], ["일지 창", "J"]],
	"영지 (낮)": [["일시정지 · 배속", "Space · F"], ["건설 창", "1"], ["영지민 창", "2"], ["할 일 접기 · 펼치기", "4"], ["영주 메뉴 · 파티 창", "C · P"], ["창고 창 · 창고 현황", "I · Tab"], ["건물 이동", "G"], ["지도 움직이기", "WASD · 오른쪽 드래그"], ["확대 · 축소 · 처음 자리", "휠 · Home"]],
	"밤 지도": [["귀환", "R"], ["지도 크기", "M"]],
	"전투": [["낚아채기", "적 왼쪽 클릭 · Enter"], ["영주 스킬 · 본모습", "1~4 · 6"], ["표적", "적 오른쪽 클릭 · T"], ["태도: 들어가라 · 기다려라", "F1 · F2"], ["아이템 · 자동", "Q · A"], ["일시정지", "Space"]],
}

static var current: PauseMenu = null

## 지금 화면: territory · night · battle · title (타이틀: 불러오기 · 환경설정 한 장만 열고, 뒤로 = 닫힘. C-212)
var where_now: String = "territory"
## 낮 영지에서 열었나 (밝은 종이)
var _bright: bool = false
## 제목 아래 줄 「제 5일차 · 14:30」
var when_text: String = ""
## 메뉴 맨 아래 작은 버튼 줄 [[글, Callable, 이름], …] (영지: 사건 기록 · 집사 지침 · 서재)
var links: Array = []
## 저장할 수 없는 까닭 ("" = 저장 가능)
var save_block: String = ""
var on_change: Callable
var _box: VBoxContainer
var _page: String = "main"
var _said: String = ""
var closed: bool = false


## 전역 상태
static func _gs() -> GameStore:
	return GameStore.now


static func is_open() -> bool:
	return current != null and is_instance_valid(current) and not current.closed


## opts: page (처음 열 장) · links · save_block · on_change (환경설정을 바꾸거나 메뉴를 닫을 때 화면이 다시 읽게)
static func open(where: String, when: String, opts: Dictionary = {}) -> PauseMenu:
	if is_open() or ConfirmBox.is_open():
		return current
	var tree: SceneTree = Engine.get_main_loop() as SceneTree
	var m := PauseMenu.new()
	m.name = "PauseMenu"
	m.where_now = where
	m.when_text = when
	m.links = opts.get("links", [])
	m._page = String(opts.get("page", "main"))
	m.save_block = String(opts.get("save_block", ""))
	m.on_change = opts.get("on_change", Callable())
	current = m
	tree.root.add_child(m)
	tree.paused = true
	return m


func _ready() -> void:
	layer = 80  # 확인 창 (90) 아래, 다른 창 위
	process_mode = Node.PROCESS_MODE_ALWAYS
	var shade := ColorRect.new()
	shade.name = "PauseShade"
	shade.color = Color(0, 0, 0, 0.6)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(shade)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)
	var panel := PanelContainer.new()
	panel.name = "PausePanel"
	panel.custom_minimum_size = Vector2(WIDTH, 0)
	_bright = where_now == "territory"  # 낮 영지에서 열면 밝은 종이 (C-217)
	if _bright:
		panel.theme = CozyTheme.theme()
	panel.add_theme_stylebox_override("panel", CozyTheme.window(6.0) if _bright else MoonTheme.window(0.98, 2.0))
	center.add_child(panel)
	_box = VBoxContainer.new()
	_box.add_theme_constant_override("separation", 0)
	panel.add_child(_box)
	_show(_page)


func _exit_tree() -> void:
	if current == self:
		current = null
		get_tree().paused = false


func _input(event: InputEvent) -> void:
	var view: Viewport = get_viewport()  # 닫으면서 트리에서 빠지면 나중에는 null
	if closed or ConfirmBox.is_open() or not (event is InputEventKey or event is InputEventJoypadButton):
		return
	if event.is_pressed() and not event.is_echo() and event.is_action_pressed("ui_cancel"):
		UiSounds.cue("cancel")
		_back()
	view.set_input_as_handled()  # 메뉴 뒤 화면의 단축키는 안 받음


func close() -> void:
	if closed:
		return
	closed = true
	get_tree().paused = false
	if current == self:
		current = null
	queue_free()
	if on_change.is_valid():
		on_change.call()


# ── 화면 (page) ───────────────────────────────────────

func _back() -> void:
	if _page == "main" or where_now == "title":
		close()
	else:
		_show("main")


func _show(page: String) -> void:
	_page = page
	for child in _box.get_children():
		_box.remove_child(child)
		child.queue_free()
	var head := PanelContainer.new()
	head.add_theme_stylebox_override("panel", CozyTheme.head_band(12.0) if _bright else MoonTheme.box(MoonTheme.HEAD, MoonTheme.HEAD, 0, 12))
	_box.add_child(head)
	var titles := VBoxContainer.new()
	head.add_child(titles)
	titles.add_child(_text({"main": "밤의 영애 : 일시정지", "load": "불러오기", "settings": "환경설정", "help": "도움말 및 단축키", "license": "저작권 · 라이선스"}[page], 20, MoonTheme.SILVER_HI, true))
	if page == "main":
		var when: Label = _text(when_text, 14, MoonTheme.INK2, true)
		when.name = "PauseWhen"
		titles.add_child(when)
	var pad := MarginContainer.new()
	for side: String in ["left", "right"]:
		pad.add_theme_constant_override("margin_" + side, 36 if page == "main" else 22)
	for side: String in ["top", "bottom"]:
		pad.add_theme_constant_override("margin_" + side, 16)
	_box.add_child(pad)
	var body := VBoxContainer.new()
	body.add_theme_constant_override("separation", 8)
	pad.add_child(body)
	match page:
		"main": _main(body)
		"load": _load(body)
		"settings": _settings(body)
		"help": _help(body)
		"license": _license(body)
	if page != "main":
		_button(body, "‹ 뒤로", "PauseBack", _back)


func _main(body: VBoxContainer) -> void:
	_button(body, "게임으로 돌아가기", "PauseResume", close)
	var save: Button = _button(body, "저장하기", "PauseSave", _save)
	save.disabled = save_block != ""
	var note: String = _said if _said != "" else save_block
	if note != "":
		var line: Label = _text(note, 13, MoonTheme.DONE if _said != "" else MoonTheme.INK3, true)
		line.name = "PauseNote"
		body.add_child(line)
	var load_button: Button = _button(body, "불러오기", "PauseLoad", _show.bind("load"))
	load_button.disabled = _gs().save_slots().is_empty()
	_button(body, "환경설정", "PauseSettings", _show.bind("settings"))
	_button(body, "도움말 및 단축키", "PauseHelp", _show.bind("help"))
	_button(body, "타이틀 화면으로", "PauseTitle", _ask_leave.bind("타이틀 화면으로 나가시겠습니까?", func() -> void: _go(MENU_SCENE)))
	_button(body, "게임 종료", "PauseQuit", _ask_leave.bind("게임을 종료하시겠습니까?", func() -> void: get_tree().quit()))
	if links.is_empty():
		return
	body.add_child(HSeparator.new())
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	body.add_child(row)
	for link: Array in links:
		var b: Button = _button(row, String(link[0]), String(link[2]), func() -> void:
			close()
			(link[1] as Callable).call(), 13, 30)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL


func _save() -> void:
	if where_now == "night":
		_said = "저장했어요 · 「이어하기」를 누르면 지금 자리부터" if _gs().save_suspend() else "저장하지 못했어요"
	else:
		_said = "저장했어요 · %s" % when_text if _gs().save_manual() else "저장하지 못했어요"
	_show("main")


func _load(body: VBoxContainer) -> void:
	for slot: Dictionary in _gs().save_slots():
		var b: Button = _button(body, "%s\n%s" % [slot.title, slot.info], "Load_" + String(slot.id), _ask_load.bind(slot), 14, 54)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	if where_now != "title":
		body.add_child(_text("불러오면 지금 진행은 사라져요. 남기려면 먼저 저장하세요.", 13, MoonTheme.INK3))
	elif _said != "":
		body.add_child(_text(_said, 13, MoonTheme.BLOOD_HI))


func _ask_load(slot: Dictionary) -> void:
	var notes: Array = ["%s · %s" % [slot.title, slot.info]]
	if where_now != "title":
		notes.append("지금 진행은 사라집니다")
	_ask("이 저장을 불러오시겠습니까?", notes, func() -> void:
		if _gs().load_slot(String(slot.path)):
			_go(_gs().run_scene())
		elif where_now == "title":
			_said = "이 저장은 지금 버전에서 열 수 없어요"
			_show("load")
		else:
			_said = ""
			save_block = "이 저장은 지금 버전에서 열 수 없어요" if save_block == "" else save_block
			_show("main"))


## 나가기 전 확인: 어디로 돌아오게 되는지 한 줄. 영지 · 밤 지도는 지금 모습을 저장하고 나감 (C-242)
func _ask_leave(question: String, go: Callable) -> void:
	var note: String = "마지막 저장부터 이어집니다"
	var day_save: bool = where_now == "territory" and _gs().can_save_leaving()
	if _gs().run == null:
		note = "테스트 전투는 저장되지 않습니다"
	elif where_now == "night":
		note = "지금 자리를 저장하고 나갑니다"
	elif where_now == "battle":
		note = "이 전투는 저장되지 않습니다. 마지막 저장부터 이어집니다"
	elif where_now == "territory":
		note = "지금 모습 그대로 저장하고 나갑니다" if day_save else "지금은 저장할 수 없어 마지막 저장부터 이어집니다"
	_ask(question, [note], func() -> void:
		if where_now == "night":
			_gs().save_suspend()
		elif day_save and not _gs().save_leaving():
			_said = "저장하지 못했어요"
			_show("main")
			return
		go.call())


func _ask(question: String, notes: Array, yes: Callable) -> void:
	ConfirmBox.ask(question, notes, yes).process_mode = Node.PROCESS_MODE_ALWAYS


func _go(scene: String) -> void:
	on_change = Callable()
	var tree: SceneTree = get_tree()
	close()
	tree.change_scene_to_file(scene)


# ── 환경설정 · 도움말 ─────────────────────────────────

func _settings(body: VBoxContainer) -> void:
	body.add_child(_text("소리 · 화면", 13, MoonTheme.INK2))
	_volume(body, "배경음", "SetMusic", "music_volume")
	_volume(body, "효과음", "SetVolume", "sfx_volume")
	_check(body, "배경음 켜기", "SetBgm", "bgm_on")
	_check(body, "대사 · 도움말 글자 크게", "SetBigText", "big_text")
	_check(body, "또렷한 글자 (고대비)", "SetContrast", "high_contrast", "대사 상자는 검정 바탕에 흰 글, 전투의 편 표시는 더 크게")
	_check(body, "화면 흔들림", "SetShake", "fx_shake")
	_check(body, "피해 숫자", "SetNumbers", "fx_numbers")
	_button(body, "저작권 · 라이선스", "PauseLicense", _show.bind("license"), 13, 30)
	body.add_child(HSeparator.new())
	body.add_child(_text("전투", 13, MoonTheme.INK2))
	_check(body, "해골 없는 전투는 묻지 않고 넘기기", "SetInstant", "instant_no_ask", "해골이 없는 무리는 도착하면 바로 결과가 나옵니다")
	_check(body, "채집 · 상자 손놀이 하기", "SetHandPlays", "hand_plays", "끄면 고르는 즉시 기본만큼 얻습니다")
	_check(body, "노림에 답할 스킬 늘 알려 주기", "SetMenaceHelp", "menace_help", "끄면 처음 몇 번만 알려 줍니다")
	var run: RunState = _gs().run
	if run == null or run.territory == null or where_now == "title":
		return
	body.add_child(HSeparator.new())
	body.add_child(_text("안내 · 영지", 13, MoonTheme.INK2))
	var guide: CheckBox = _box_row(body, "세바스의 안내", "GuideToggle", run.territory.guide_on, "처음 하는 일마다 세바스가 짧게 알려 줍니다. 켜면 아직 안 본 것부터")
	guide.toggled.connect(func(on: bool) -> void:
		var scene := get_tree().current_scene as TerritoryScene
		if where_now == "territory":
			if on:
				close()  # 안내 대화창이 메뉴 뒤에 뜨지 않게 먼저 닫음. 순서 중요: 닫으면 멈춤이 풀리고 대화창이 다시 멈춤 (C-272)
			scene.guide_flow.set_on(on)  # 고리 · 대화까지 같이 정리
		else:
			_gs().guide_set_on(on))
	if where_now == "territory":
		var scene := get_tree().current_scene as TerritoryScene
		var storage: CheckBox = _box_row(body, "Tab 창고 현황: 한 번 눌러 켜고 끄기", "StorageToggle", bool(scene.pref("storage_toggle", false)), "끄면 Tab을 누르는 동안만 보입니다")
		storage.toggled.connect(func(on: bool) -> void:
			scene.set_pref("storage_toggle", on)
			scene.storage_on = false)


func _license(body: VBoxContainer) -> void:
	var scroll := ScrollContainer.new()
	scroll.name = "LicenseScroll"
	scroll.custom_minimum_size = Vector2(0, 380)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	body.add_child(scroll)
	var words: Label = _text(LicenseText.full(), 13, MoonTheme.INK)
	words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(words)


## 소리 크기 하나 (0 ~ 100%, 바꾸면 바로 settings.cfg에)
func _volume(body: VBoxContainer, text: String, node_name: String, key: String) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	body.add_child(row)
	var label: Label = _text(text, 15, MoonTheme.INK)
	label.custom_minimum_size = Vector2(56, 0)
	row.add_child(label)
	var volume := HSlider.new()
	volume.name = node_name
	volume.max_value = 1.0
	volume.step = 0.05
	volume.value = float(GameSettings.now.get(key))
	volume.focus_mode = Control.FOCUS_NONE
	volume.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	volume.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(volume)
	var pct: Label = _text("%d%%" % roundi(volume.value * 100), 14, MoonTheme.INK2)
	pct.custom_minimum_size = Vector2(44, 0)
	row.add_child(pct)
	volume.value_changed.connect(func(v: float) -> void:
		GameSettings.now.set(key, v)
		pct.text = "%d%%" % roundi(v * 100)
		_gs().save_settings())


## GameSettings의 켬 / 끔 설정 하나 (바꾸면 바로 settings.cfg에)
func _check(body: VBoxContainer, text: String, node_name: String, key: String, tip: String = "") -> void:
	_box_row(body, text, node_name, bool(GameSettings.now.get(key)), tip).toggled.connect(func(on: bool) -> void:
		GameSettings.now.set(key, on)
		_gs().save_settings()
		if key == "instant_no_ask" and _gs().night_map != null:
			_gs().night_map.instant_no_ask = on)


func _box_row(body: VBoxContainer, text: String, node_name: String, on: bool, tip: String) -> CheckBox:
	var c := CheckBox.new()
	c.name = node_name
	c.text = text
	c.tooltip_text = tip
	c.focus_mode = Control.FOCUS_NONE
	c.button_pressed = on
	if not _bright:
		for state: String in ["normal", "hover", "pressed", "hover_pressed"]:  # 줄 간격을 밝은 쪽과 같게 (창이 화면 높이를 안 넘게)
			c.add_theme_stylebox_override(state, StyleBoxEmpty.new())
		c.add_theme_color_override("checkbox_unchecked_color", MoonTheme.SILVER_HI)
		c.add_theme_icon_override("unchecked", _empty_box())  # 기본 그림은 어두운 바탕에서 안 보임
	body.add_child(c)
	return c


func _help(body: VBoxContainer) -> void:
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(0, 400)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	body.add_child(scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 5)
	scroll.add_child(list)
	var first: String = {"territory": "영지 (낮)", "night": "밤 지도", "battle": "전투"}.get(where_now, "")
	var order: Array = HELP.keys()
	order.erase(first)
	order.push_front(first)  # 지금 화면의 키부터
	for group: String in order:
		list.add_child(_text(group, 14, MoonTheme.DOING))
		for entry: Array in HELP[group]:
			var row := HBoxContainer.new()
			list.add_child(row)
			var what: Label = _text(entry[0], 14, MoonTheme.INK)
			what.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			row.add_child(what)
			row.add_child(_text(entry[1] + "  ", 14, MoonTheme.SILVER_HI))


# ── 부품 ──────────────────────────────────────────────

func _button(parent: Container, text: String, node_name: String, on_press: Callable, px: int = 16, height: float = 40) -> Button:
	var b := Button.new()
	b.name = node_name
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	if _bright:
		CozyTheme.style_button(b, CozyTheme.PAPER2, 8.0)
	else:
		MoonTheme.style_button(b, 8.0)
	b.custom_minimum_size = Vector2(0, height)
	b.add_theme_font_size_override("font_size", px)
	b.pressed.connect(on_press)
	parent.add_child(b)
	return b


func _text(text: String, px: int, color: Color, middle: bool = false) -> Label:
	var l := Label.new()
	l.text = text
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_size_override("font_size", px)
	l.add_theme_color_override("font_color", CozyTheme.ink(color) if _bright else color)
	if middle:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l


## 빈 체크 칸 (은색 테두리 네모 16×16)
static func _empty_box() -> Texture2D:
	var img := Image.create(16, 16, false, Image.FORMAT_RGBA8)
	img.fill_rect(Rect2i(1, 1, 14, 14), MoonTheme.INK3)
	img.fill_rect(Rect2i(2, 2, 12, 12), MoonTheme.PARCH2)
	return ImageTexture.create_from_image(img)
