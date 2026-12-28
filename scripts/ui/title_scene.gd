class_name TitleScene
extends Control
## 타이틀 화면 (C-212, screens.md 「타이틀 화면」): 이어하기 · 새 게임 시작 · 불러오기 · 환경설정 · 게임 종료. 시험판 · 개발용 줄은 dev_lines (F10) 뒤에.
## 배경은 TitleArt (낮 ↔ 밤 폐허 저택). 불러오기 · 환경설정은 일시정지 메뉴 (PauseMenu)의 같은 창을 씀.
## 마우스를 올리거나 ↑ ↓ 로 고르고 (▶), 클릭 · Enter로 누름.

## 게임을 새로 묶을 때 고침
const VERSION: String = "v0.12 (Act 1)"
const SUBTITLE: String = "- 쫓겨난 자들의 붉은 달이 뜨는 곳 -"
const LEFT: float = 48.0
## 배경음: 낮 · 밤 곡을 배경 밝기에 맞춰 섞음 (소리 크기 0~1)
const BGM_DAY: String = "res://assets/audio/music/day_territory_loop.wav"
const BGM_NIGHT: String = "res://assets/audio/music/night_loop.wav"
const BGM_VOLUME: float = 0.45
## 「초기 전투」 (C-226): 새 게임과 따로 들어가서 보는 시작 전투
const OPENING_BATTLE: String = "res://data/encounters/dark/opening.tres"
const RESCUE_BATTLE: String = "res://data/encounters/dark/rescue_%s.tres"
## 시험판 줄의 나머지 셋: 단추 이름 · 글 · 전투
const RESCUES: Array[Array] = [["TitleRescueBram", "브람", "bram"], ["TitleRescueKas", "카스", "kas"], ["TitleRescueSera", "세라", "sera"], ["TitleRescueElin", "엘린", "elin"]]

## 시험판 · 개발용 줄을 보일지. 보통은 숨기고, 개발 빌드에서 debug_menu (F10)로 켜고 끔. --dev나 --script (테스트)로 뜨면 처음부터 보임
static var dev_lines: bool = OS.is_debug_build() and _asked_for_dev()

var _art: TitleArt
var _menu: VBoxContainer
var _items: Array[Button] = []
var _picked: Button = null
var _dev: DevTestList = null
var _bgm: Button
var _day_player: AudioStreamPlayer
var _night_player: AudioStreamPlayer


func _ready() -> void:
	GameState.dungeon = null  # 일시정지 메뉴로 나온 던전 시험판도 여기서 끝 (C-324)
	_art = TitleArt.new()
	_art.name = "TitleArt"
	add_child(_art)
	_make_logo()
	_make_menu()
	_make_corner()
	_day_player = _make_player(BGM_DAY)
	_night_player = _make_player(BGM_NIGHT)
	_show_bgm()


func _process(_delta: float) -> void:
	if _day_player != null and _night_player != null:
		var day: float = _art.day_amount()
		_day_player.volume_db = linear_to_db(maxf(day * BGM_VOLUME, 0.0001))
		_night_player.volume_db = linear_to_db(maxf((1.0 - day) * BGM_VOLUME, 0.0001))
	# 창이 닫힌 뒤 고르던 줄로 돌아옴
	if _dev == null and not PauseMenu.is_open() and not ConfirmBox.is_open() and get_viewport().gui_get_focus_owner() == null:
		_picked.grab_focus()


# ── 글자 · 메뉴 ───────────────────────────────────────

func _make_logo() -> void:
	var logo := TextureRect.new()
	logo.name = "TitleLogo"
	logo.texture = PixelArt.texture("title", "logo")
	logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	logo.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	logo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	logo.position = Vector2(LEFT, 58)
	logo.size = logo.texture.get_size() * 3.0 if logo.texture != null else Vector2(600, 60)
	add_child(logo)
	var line: Label = _label(SUBTITLE, 17, Color("e6b9c4"))
	line.position = Vector2(LEFT + 72, 128)
	add_child(line)


func _make_menu() -> void:
	_menu = VBoxContainer.new()
	_menu.name = "TitleMenu"
	_menu.add_theme_constant_override("separation", 1 if dev_lines else 8)
	_menu.position = Vector2(LEFT, 192 if dev_lines else 218)
	_menu.custom_minimum_size = Vector2(400, 0)
	add_child(_menu)
	var info: String = GameState.continue_info()
	var resume: Button = _item("이어하기" + (" (%s)" % info if info != "" else ""), "TitleContinue", _continue)
	resume.disabled = info == ""
	_item("새 게임 시작", "TitleNew", _new_game)
	if dev_lines:
		_item("초기 전투", "TitleOpening", _opening_battle)
		_item("새 이야기 · 1일 밤 (시험판)", "TitleOath", _oath_trial)
		_rescue_row()
		_item("던전 (시험판) · 꺼지지 않는 납골당", "TitleDungeon", _dungeon_trial)
	var load_item: Button = _item("불러오기", "TitleLoad", _open_page.bind("load"))
	load_item.disabled = GameState.save_slots().is_empty()
	_item("환경설정", "TitleSettings", _open_page.bind("settings"))
	if dev_lines:
		_item("개발자 테스트 영지 (개발용)", "TitleDev", _open_dev)
	_item("게임 종료", "TitleQuit", func() -> void: get_tree().quit())
	var usable: Array[Button] = _items.filter(func(b: Button) -> bool: return not b.disabled)
	for i in usable.size():  # 맨 위 · 맨 아래에서 돌아옴, 못 누르는 줄은 건너뜀
		usable[i].focus_neighbor_top = usable[i].get_path_to(usable[i - 1])
		usable[i].focus_neighbor_bottom = usable[i].get_path_to(usable[(i + 1) % usable.size()])
	_picked = usable[0]
	_picked.grab_focus()


static func _asked_for_dev() -> bool:
	return OS.get_cmdline_args().has("--script") or OS.get_cmdline_args().has("-s") or OS.get_cmdline_user_args().has("--dev")


func _unhandled_input(event: InputEvent) -> void:
	if OS.is_debug_build() and event.is_action_pressed("debug_menu"):
		dev_lines = not dev_lines
		get_tree().reload_current_scene()


## 동료 구출 시험판 다섯 전투를 한 줄에 (위아래 이동은 브란만, 나머지는 → 또는 마우스)
func _rescue_row() -> void:
	var row := HBoxContainer.new()
	var first: Button = _item("동료 구출 (시험판) · 브란", "TitleRescue", _rescue_trial.bind("brann"))
	_menu.add_child(row)
	first.reparent(row)
	for one: Array in RESCUES:
		var b: Button = _item(one[1], one[0], _rescue_trial.bind(one[2]))
		_items.erase(b)
		b.reparent(row)


func _item(text: String, node_name: String, on_press: Callable) -> Button:
	var b := Button.new()
	b.name = node_name
	b.text = text
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.custom_minimum_size = Vector2(0, 38)
	b.icon = _cursor(Color.TRANSPARENT)
	b.add_theme_constant_override("h_separation", 12)
	b.add_theme_font_override("font", GameTheme.pixel(20 if dev_lines else 24))
	b.add_theme_font_size_override("font_size", 20 if dev_lines else 24)
	b.add_theme_constant_override("outline_size", 5)
	b.add_theme_color_override("font_outline_color", Color(0.06, 0.03, 0.09, 0.85))
	b.add_theme_color_override("font_color", MoonTheme.INK2)
	for state: String in ["font_focus_color", "font_hover_color", "font_pressed_color"]:
		b.add_theme_color_override(state, Color.WHITE)
	b.add_theme_color_override("font_disabled_color", Color(MoonTheme.INK3, 0.6))
	var plain := StyleBoxEmpty.new()
	plain.set_content_margin_all(6)
	plain.content_margin_top = 3
	plain.content_margin_bottom = 3
	for state: String in ["normal", "hover", "pressed", "disabled"]:
		b.add_theme_stylebox_override(state, plain)
	b.add_theme_stylebox_override("focus", _picked_box())
	b.focus_mode = Control.FOCUS_ALL
	b.focus_entered.connect(func() -> void:
		_picked = b
		b.icon = _cursor(MoonTheme.BLOOD_HI))
	b.focus_exited.connect(func() -> void: b.icon = _cursor(Color.TRANSPARENT))
	b.mouse_entered.connect(func() -> void:
		if not b.disabled:
			b.grab_focus())
	b.pressed.connect(on_press)
	_menu.add_child(b)
	_items.append(b)
	return b


## 시작 전투만 봄: 저장은 안 건드리고, 끝나면 시작 화면으로
func _opening_battle() -> void:
	GameState.end_run()
	GameState.selected_encounter = load(OPENING_BATTLE)
	get_tree().change_scene_to_file(GameState.BATTLE_SCENE)


## 동료 구출 (C-259): 전투 하나만 먼저 해 보는 시험판. 저장은 안 건드리고, 끝나면 시작 화면으로
func _rescue_trial(who: String) -> void:
	GameState.end_run()
	GameState.selected_encounter = load(RESCUE_BATTLE % who)
	get_tree().change_scene_to_file(GameState.BATTLE_SCENE)


## 던전 (C-324): 남쪽 던전 하나만 먼저 해 보는 시험판. 저장은 안 건드리고, [타이틀로]를 누르면 사라짐
func _dungeon_trial() -> void:
	GameState.end_run()
	GameState.selected_encounter = null
	GameState.dungeon = DungeonRun.begin()
	get_tree().change_scene_to_file(GameState.DUNGEON_SCENE)


## 새 이야기 (C-228) 1일 밤: 서약 규칙을 먼저 해 보는 시험판. 「새 게임 시작」과 그 저장은 안 건드림
func _oath_trial() -> void:
	GameState.start_oath_trial()
	get_tree().change_scene_to_file(GameState.NIGHT_MAP_SCENE)


## 고른 줄 바탕: 옅은 핏빛 띠 + 왼쪽 줄
func _picked_box() -> StyleBoxFlat:
	var s: StyleBoxFlat = MoonTheme.box(Color(MoonTheme.BLOOD, 0.16), MoonTheme.BLOOD, 0, 6)
	s.border_width_left = 3
	s.content_margin_top = 3
	s.content_margin_bottom = 3
	return s


static var _cursors: Dictionary = {}


## ▶ 도트 그림 (6×9, 2배)
static func _cursor(color: Color) -> Texture2D:
	if not _cursors.has(color):
		var img := Image.create(6, 9, false, Image.FORMAT_RGBA8)
		for y in 9:
			img.fill_rect(Rect2i(0, y, mini(5 - absi(y - 4) + 1, 6), 1), color)
		img.resize(12, 18, Image.INTERPOLATE_NEAREST)
		_cursors[color] = ImageTexture.create_from_image(img)
	return _cursors[color]


func _make_corner() -> void:
	var version: Label = _label(VERSION, 14, MoonTheme.INK2)
	version.name = "TitleVersion"
	version.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	version.position += Vector2(LEFT, -20)
	version.grow_vertical = Control.GROW_DIRECTION_BEGIN
	add_child(version)
	_bgm = Button.new()
	_bgm.name = "TitleBgm"
	_bgm.focus_mode = Control.FOCUS_NONE
	MoonTheme.style_button(_bgm, 7.0)
	_bgm.add_theme_font_size_override("font_size", 14)
	_bgm.add_theme_constant_override("h_separation", 8)
	_bgm.add_theme_constant_override("icon_max_width", 22)
	_bgm.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_bgm.expand_icon = true
	_bgm.custom_minimum_size = Vector2(118, 36)
	_bgm.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_bgm.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_bgm.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_bgm.offset_left = -20.0
	_bgm.offset_right = -20.0
	_bgm.offset_top = -18.0
	_bgm.offset_bottom = -18.0
	_bgm.pressed.connect(func() -> void:
		GameState.bgm_on = not GameState.bgm_on
		GameState.save_settings()
		_show_bgm())
	add_child(_bgm)


func _label(text: String, px: int, color: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_size_override("font_size", px)
	l.add_theme_color_override("font_color", color)
	l.add_theme_constant_override("outline_size", 5)
	l.add_theme_color_override("font_outline_color", Color(0.06, 0.03, 0.09, 0.85))
	return l


# ── 배경음 ────────────────────────────────────────────

func _make_player(path: String) -> AudioStreamPlayer:
	if DisplayServer.get_name() == "headless" or not ResourceLoader.exists(path):  # 테스트에선 소리 없음
		return null
	var wav: AudioStreamWAV = load(path) as AudioStreamWAV
	if wav == null:
		return null
	wav = wav.duplicate() as AudioStreamWAV
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_begin = 0
	wav.loop_end = int(wav.get_length() * wav.mix_rate)
	var player := AudioStreamPlayer.new()
	player.process_mode = Node.PROCESS_MODE_ALWAYS
	player.stream = wav
	player.volume_db = -80.0
	add_child(player)
	return player


func _show_bgm() -> void:
	_bgm.text = "BGM ON" if GameState.bgm_on else "BGM OFF"
	_bgm.icon = PixelArt.texture("title", "bgm_on" if GameState.bgm_on else "bgm_off")
	for player: AudioStreamPlayer in [_day_player, _night_player]:
		if player == null:
			continue
		if GameState.bgm_on and not player.playing:
			player.play()
		player.stream_paused = not GameState.bgm_on


# ── 누르면 ────────────────────────────────────────────

func _continue() -> void:
	if GameState.load_run():
		get_tree().change_scene_to_file(GameState.run_scene())


func _new_game() -> void:
	if GameState.has_save():  # 저장이 있으면 확인 창 (C-071 ⑨)
		ConfirmBox.ask("새 게임을 시작하시겠습니까?", ["지금 저장은 지워집니다"], _start_new_game)
		return
	_start_new_game()


func _start_new_game() -> void:
	GameState.start_new_game()  # 새 이야기 · 시작 전투부터
	get_tree().change_scene_to_file(GameState.run_scene())


func _open_page(page: String) -> void:
	PauseMenu.open("title", "", {"page": page})


## 테스트 영지 · 테스트 전투 목록 (DevTestList)을 타이틀 위에 덮음
func _open_dev() -> void:
	_dev = DevTestList.new()
	_dev.name = "TestList"
	_dev.closed.connect(func() -> void:
		_dev.queue_free()
		_dev = null)
	add_child(_dev)
