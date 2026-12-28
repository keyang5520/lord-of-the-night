class_name DungeonScene
extends Control
## 던전 지도 화면 (C-324 시험판): 위 = 방 지도, 아래 = 지금 방의 글과 할 일 · 파티 HP. 규칙은 DungeonRun. 그림은 임시 (도형).

const TITLE_SCENE: String = "res://scenes/ui/title.tscn"
const FIRST: Vector2 = Vector2(28, 92)
const STEP: Vector2 = Vector2(160, 104)
const BOX: Vector2 = Vector2(136, 70)
const ROAD := Color("6b6488")
const FIGHT := Color("c8584a")
const REST := Color("6aa886")
const GOLD := Color("ffd76b")

var run: DungeonRun
var _map: Control
var _panel: VBoxContainer
var _status: Label
var _party: VBoxContainer


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if GameStore.now.dungeon == null:  # 씬만 따로 열었을 때 (F6)
		GameStore.now.dungeon = DungeonRun.begin()
	run = GameStore.now.dungeon
	GameStore.now.selected_encounter = null
	var back := ColorRect.new()
	back.color = Color("0f0c17")
	back.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(back)
	var title := _label(self, run.data.title, 24, MoonTheme.SILVER_HI)
	title.position = Vector2(28, 18)
	_status = _label(self, "", 14, MoonTheme.INK2)
	_status.name = "DungeonStatus"
	_status.position = Vector2(28, 54)
	var leave := Button.new()
	leave.name = "DungeonLeave"
	leave.text = "타이틀로"
	leave.custom_minimum_size = Vector2(110, 36)
	leave.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	leave.offset_left = -138
	leave.offset_right = -28
	leave.offset_top = 18
	leave.offset_bottom = 54
	MoonTheme.style_button(leave)
	leave.pressed.connect(func() -> void:
		GameStore.now.end_run()
		get_tree().change_scene_to_file(TITLE_SCENE))
	add_child(leave)
	_map = Control.new()
	_map.name = "DungeonMap"
	_map.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_map.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_map.draw.connect(_draw_roads)
	add_child(_map)
	var low := PanelContainer.new()
	low.add_theme_stylebox_override("panel", MoonTheme.window(0.96, 16.0))
	low.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	low.offset_left = 28
	low.offset_right = -28
	low.offset_top = -236
	low.offset_bottom = -18
	add_child(low)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 28)
	low.add_child(row)
	_panel = VBoxContainer.new()
	_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_panel.add_theme_constant_override("separation", 8)
	row.add_child(_panel)
	_party = VBoxContainer.new()
	_party.custom_minimum_size = Vector2(250, 0)
	_party.add_theme_constant_override("separation", 5)
	row.add_child(_party)
	_refresh()


func _label(parent: Node, text: String, px: int, color: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", px)
	l.add_theme_color_override("font_color", color)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(l)
	return l


func _clear(parent: Node) -> void:
	for child in parent.get_children():
		parent.remove_child(child)
		child.queue_free()


func _corner(room: Dictionary) -> Vector2:
	return FIRST + (room.at as Vector2) * STEP


func _refresh() -> void:
	_status.text = "%d번째 밤 · 이 밤에 쓴 시간 %d시간 %02d분 · 지닌 피 %d · 인장 %d / %d" % [run.night, run.minutes / 60, run.minutes % 60, run.blood, run.taken.size(), run.data.seals_needed]
	_clear(_map)
	for room in run.data.rooms:
		_add_room(room)
	_map.queue_redraw()
	_show_room()
	_show_party()


# ── 방 지도 ───────────────────────────────────────────

func _add_room(room: Dictionary) -> void:
	var id: String = String(room.id)
	var known: bool = run.known(id)
	var b := Button.new()
	b.name = "Room_" + id
	b.position = _corner(room)
	b.custom_minimum_size = BOX
	b.size = BOX
	b.text = "%s\n%s" % [String(room.name), _mark(room)] if known else "?"
	b.add_theme_font_size_override("font_size", 14)
	var line: Color = _line(room) if known else Color(ROAD, 0.4)
	var here: bool = id == run.at
	for state: String in ["normal", "hover", "pressed", "disabled", "focus"]:
		b.add_theme_stylebox_override(state, MoonTheme.box(Color("2c2440") if here or state == "hover" else Color("1a1526"), GOLD if here else line, 3 if here else 2, 6.0, 6))
	var why: String = run.move_block(id)
	b.disabled = why != ""
	b.add_theme_color_override("font_disabled_color", MoonTheme.INK if here or run.seen.has(id) else MoonTheme.INK3)
	b.tooltip_text = "" if here else why
	b.pressed.connect(func() -> void:
		if run.move(id):
			_refresh())
	_map.add_child(b)


func _line(room: Dictionary) -> Color:
	if run.needs_fight(String(room.id)):
		return FIGHT
	return REST if bool(room.get("rest", false)) else ROAD


## 방 이름 아래 한 줄
func _mark(room: Dictionary) -> String:
	var id: String = String(room.id)
	if run.needs_fight(id):
		return "보스" if bool(room.get("boss", false)) else "적"
	if int(room.get("candle", 0)) > 0:
		return "촛대 켜짐" if bool(run.candles[int(room.candle)]) else "촛대 꺼짐"
	if String(room.get("take", "")) != "":
		return "비었음" if run.taken.has(id) else "인장"
	if bool(room.get("rest", false)):
		return "쉬었음" if run.rested else "쉬는 곳"
	return "이김" if run.won.has(id) else " "


func _draw_roads() -> void:
	for room in run.data.rooms:
		for to: String in room.links:
			if String(room.id) < to:
				_map.draw_line(_corner(room) + BOX / 2.0, _corner(run.data.room(to)) + BOX / 2.0, ROAD, 4.0)
		var way: String = String(room.get("shortcut", ""))
		if way != "" and run.shortcut_open:
			var a: Vector2 = _corner(room) + Vector2(BOX.x * 0.5, BOX.y)
			var b: Vector2 = _corner(run.data.room(way)) + Vector2(BOX.x * 0.5, BOX.y)
			var dots: PackedVector2Array = []
			for i in 41:
				var t: float = i / 40.0
				dots.append(a.lerp(b, t) + Vector2(0, sin(t * PI) * 146.0))
			for i in range(0, 40, 2):
				_map.draw_line(dots[i], dots[i + 1], REST, 3.0)


# ── 지금 방 ───────────────────────────────────────────

func _show_room() -> void:
	_clear(_panel)
	var room: Dictionary = run.room()
	if run.finished:
		_label(_panel, "납골당을 끝까지 내려왔습니다", 20, GOLD)
		_text(run.data.clear_line)
		_text("본편이라면 받을 것: " + " / ".join(run.data.rewards))
		_action("DungeonAgain", "처음부터 다시", func() -> void:
			GameStore.now.dungeon = DungeonRun.begin()
			get_tree().reload_current_scene())
		return
	_label(_panel, String(room.name), 20, MoonTheme.SILVER_HI)
	_text(run.data.enter_line if run.at == String(run.data.rooms[0].id) else String(room.text))
	var row := HFlowContainer.new()
	row.add_theme_constant_override("h_separation", 10)
	row.add_theme_constant_override("v_separation", 8)
	if run.needs_fight(run.at):
		_text("적 Lv%d: %s" % [int(room.level), _foes(room)])
		if bool(room.get("boss", false)):
			_text("이 방의 초: " + _candle_text())
		_panel.add_child(row)
		_action("DungeonFight", "싸운다 (%d분)" % run.data.fight_minutes, _fight, row)
	else:
		_panel.add_child(row)
		if run.can_take():
			_action("DungeonTake", "%s 집는다" % BattleTypes.josa(String(room.take), "을", "를"), _do.bind(run.take), row)
		if run.can_touch_candle():
			var on: bool = bool(run.candles[int(room.candle)])
			_text("이 초는 촛불지기의 방과 이어져 있습니다. 지금 %s." % ("켜져 있습니다" if on else "꺼져 있습니다"))
			_action("DungeonCandle", ("촛대를 끈다" if on else "촛대를 다시 켠다") + " (%d분)" % run.data.act_minutes, _do.bind(run.toggle_candle), row)
		if run.can_rest():
			_action("DungeonRest", "쉬어 간다 (HP +%d%% · %d분)" % [run.data.rest_pct, run.data.rest_minutes], _do.bind(run.rest), row)
		if run.can_open_shortcut():
			_action("DungeonShortcut", "계단으로 가는 지름길을 연다 (%d분)" % run.data.act_minutes, _do.bind(run.open_shortcut), row)
	_action("DungeonNextNight", "나갔다가 다음 밤에 다시 (HP 가득)", _do.bind(run.next_night), row)


func _text(text: String) -> void:
	var l: Label = _label(_panel, text, 15, MoonTheme.INK2)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART


func _action(node_name: String, text: String, go: Callable, parent: Node = null) -> void:
	var b: Button = NightReport.main_button(text)
	b.name = node_name
	b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	b.pressed.connect(go)
	(parent if parent != null else _panel).add_child(b)


func _do(what: Callable) -> void:
	what.call()
	_refresh()


func _foes(room: Dictionary) -> String:
	var counts: Dictionary = {}
	for id: String in room.enemies:
		var shown: String = (load("res://data/enemies/%s.tres" % id) as UnitData).display_name
		counts[shown] = int(counts.get(shown, 0)) + 1
	var out: PackedStringArray = []
	for shown: String in counts:
		out.append(shown + (" %d" % counts[shown] if counts[shown] > 1 else ""))
	return ", ".join(out)


func _candle_text() -> String:
	var out: PackedStringArray = []
	for room in run.data.rooms:
		if int(room.get("candle", 0)) > 0:
			out.append("%s %s" % [String(room.name), "켜짐" if bool(run.candles[int(room.candle)]) else "꺼짐"])
	return " · ".join(out)


func _show_party() -> void:
	_clear(_party)
	for unit in run.party:
		var now: int = int(run.hp[unit.id])
		var most: int = run.max_hp(unit)
		_label(_party, "%s  %s" % [unit.display_name, "%d / %d" % [now, most] if now > 0 else "부상"], 14, MoonTheme.INK if now > 0 else MoonTheme.BLOOD_HI)
		var bar := ProgressBar.new()
		bar.max_value = most
		bar.value = now
		bar.show_percentage = false
		bar.custom_minimum_size = Vector2(250, 6)
		bar.add_theme_stylebox_override("background", MoonTheme.box(Color("120d1c"), MoonTheme.LINE, 0, 0.0))
		bar.add_theme_stylebox_override("fill", MoonTheme.box(MoonTheme.DONE if now * 3 > most else MoonTheme.BLOOD, MoonTheme.LINE, 0, 0.0))
		_party.add_child(bar)


func _fight() -> void:
	GameStore.now.selected_encounter = run.encounter()
	get_tree().change_scene_to_file(GameStore.BATTLE_SCENE)


func _unhandled_key_input(event: InputEvent) -> void:
	if event.is_action_pressed("open_menu") and not PauseMenu.is_open() and not ConfirmBox.is_open():
		get_viewport().set_input_as_handled()
		PauseMenu.open("battle", "던전 시험판 · %d번째 밤" % run.night, {"save_block": "던전 시험판은 저장되지 않아요"})
