extends Node2D
## 필드 화면 (field-play.md, screens.md ②). 규칙은 FieldLogic에 맡기고, 여기서는 그리기·입력·화면 전환만 한다.
## 2.5D 쿼터뷰를 도형으로: 칸 = 마름모, 나무·벽은 위로 솟은 모양. 영주 = 빨간 네모, 적 = 동그라미 + 시야 부채꼴.
##
## 조작 (controls.md 1장, 액션 이름은 autoload/controls.gd): WASD·방향키 이동, E 조사, F 필드 공격,
## 마우스 클릭 = 그곳까지 걸어감 (적을 누르면 다가가서 공격, 지점을 누르면 다가가서 조사)

const BATTLE_SCENE: String = "res://scenes/battle/battle.tscn"
const REWARD_SCENE: String = "res://scenes/ui/reward.tscn"
const MENU_SCENE: String = "res://scenes/battle/battle_select.tscn"

## 마름모 반 너비·반 높이 (화면 픽셀)
const HW: float = 26.0
const HH: float = 13.0
## 그리는 범위 (영주 주변 칸 수)
const VIEW_RADIUS: int = 17
const BLOCK_HEIGHT: float = 18.0

const COLORS: Dictionary = {
	".": Color(0.22, 0.2, 0.17),
	"\"": Color(0.12, 0.24, 0.14),
	"T": Color(0.06, 0.13, 0.08),
	"#": Color(0.28, 0.26, 0.3),
	"~": Color(0.1, 0.16, 0.3),
	"=": Color(0.35, 0.25, 0.15),
}

var _run: RunState
var _field: FieldLogic
var _camera: Camera2D
var _clock: Label
var _zone_label: Label
var _loot_label: Label
var _party_label: Label
var _log: RichTextLabel
var _hint: Label
var _step_timer: float = 0.0
## 마우스로 정한 길 (칸 목록)과 도착하면 할 일 ("attack" / "interact" / "")
var _auto_path: Array[Vector2i] = []
var _auto_action: String = ""
var _sun_hits_applied: int = 0
var _leaving: bool = false


func _ready() -> void:
	_run = GameState.run
	if _run == null or not _run.is_field():
		get_tree().change_scene_to_file.call_deferred(MENU_SCENE)
		return
	_field = GameState.field
	if _field == null:
		_field = FieldLogic.new(load(_run.plan.field_map), load("res://data/field/rules.tres"), _run.current_day())
		_field.rng.randomize()
		_field.collected_once = _run.collected_once.duplicate()
		GameState.field = _field
	_field.party_level = _run.party_level()
	_sun_hits_applied = _field.sun_hits
	_field.message.connect(_add_log)
	_field.battle_requested.connect(_on_battle_requested)
	_build_hud()
	_camera = Camera2D.new()
	add_child(_camera)
	_camera.make_current()
	_add_log("%d일 밤. %s" % [_run.current_day(), "성 입구(보라색 문)에서 E를 누르면 귀환" if _field.minutes == 0 else "필드로 돌아왔다."])
	_refresh_hud()


func _process(delta: float) -> void:
	if _field == null or _leaving:
		return
	_field.tick(delta)
	_step_timer -= delta
	if _step_timer <= 0.0 and not _field.is_waiting_battle():
		var dir := Vector2i(
			int(Input.is_action_pressed("move_right")) - int(Input.is_action_pressed("move_left")),
			int(Input.is_action_pressed("move_down")) - int(Input.is_action_pressed("move_up")))
		if dir != Vector2i.ZERO:
			_auto_path.clear()
			# 화면이 쿼터뷰라서 키보드 방향을 지도 방향으로 돌린다 (위 = 화면 위쪽 = 지도 왼쪽 위)
			_field.try_move(_screen_dir_to_map(dir))
			_step_timer = _field.rules.player_step_seconds
		elif not _auto_path.is_empty():
			_follow_auto_path()
			_step_timer = _field.rules.player_step_seconds
	_check_sun()
	if _field.returned and not _leaving:
		_end_night()
	_camera.position = _to_screen(_field.player)
	queue_redraw()
	_refresh_hud()


func _unhandled_input(event: InputEvent) -> void:
	if _field == null or _leaving:
		return
	if event.is_action_pressed("interact"):
		_auto_path.clear()
		var text: String = _field.interact()
		if text == "":
			_add_log("여기엔 조사할 게 없다.")
	elif event.is_action_pressed("field_attack"):
		_auto_path.clear()
		if not _field.field_attack():
			_add_log("앞에 적이 없다.")
	elif event.is_action_pressed("move_click"):
		_click(_to_map(get_global_mouse_position()))
	elif event.is_action_pressed("open_menu"):
		_add_log("메뉴는 연결 단계에서. (지금은 성 입구로 돌아가 귀환)")


# ── 이동·마우스 ───────────────────────────────────────

## 키보드 4방향(+대각) → 지도 방향. 쿼터뷰에서 화면 위 = 지도 (-1, -1) 쪽
func _screen_dir_to_map(dir: Vector2i) -> Vector2i:
	var map_dir := Vector2i(dir.x + dir.y, dir.y - dir.x)
	return Vector2i(signi(map_dir.x), signi(map_dir.y))


func _click(tile: Vector2i) -> void:
	var enemy: FieldEnemy = _field.enemy_at(tile)
	var target: Vector2i = tile
	_auto_action = ""
	if enemy != null:
		# 등 뒤 칸을 노리면 기습: 적이 보는 반대쪽 칸으로 돌아감
		var behind: Vector2i = enemy.pos - enemy.facing
		target = behind if _field.can_walk(behind) and _field.enemy_at(behind) == null else tile
		_auto_action = "attack"
	elif not _field.point_at(tile).is_empty():
		_auto_action = "interact"
	_auto_path = _field.find_path(target)
	if enemy != null and target == tile:
		_auto_path = _field.find_path(tile)
	if _auto_path.is_empty() and _auto_action != "":
		_face_and_act(tile)


func _follow_auto_path() -> void:
	var next: Vector2i = _auto_path[0]
	if _auto_path.size() == 1 and (_auto_action == "attack" and _field.enemy_at(next) != null):
		_auto_path.clear()
		_face_and_act(next)
		return
	if not _field.try_move(next - _field.player):
		_auto_path.clear()
		return
	_auto_path.pop_front()
	if _auto_path.is_empty() and _auto_action != "":
		var target: Vector2i = _field.player
		if _auto_action == "attack":
			for enemy in _field.enemies:
				if enemy.alive and FieldLogic._chebyshev(enemy.pos, _field.player) == 1:
					target = enemy.pos
		_face_and_act(target)


func _face_and_act(target: Vector2i) -> void:
	if target != _field.player:
		_field.facing = Vector2i(signi(target.x - _field.player.x), signi(target.y - _field.player.y))
	if _auto_action == "attack":
		_field.field_attack()
	elif _auto_action == "interact":
		_field.interact()
	_auto_action = ""


# ── 전투·귀환 ─────────────────────────────────────────

func _on_battle_requested(request: Dictionary) -> void:
	_auto_path.clear()
	_leaving = true
	GameState.field_encounter = _run.make_field_encounter(request.enemies, request.enemy_level, request.initiative)
	await get_tree().create_timer(0.6).timeout
	get_tree().change_scene_to_file(BATTLE_SCENE)


func _check_sun() -> void:
	if _field.sun_hits <= _sun_hits_applied:
		return
	var alive: bool = _run.apply_sun_damage(_field.sun_hits - _sun_hits_applied, _field.rules.sun_damage_pct)
	_sun_hits_applied = _field.sun_hits
	if not alive:
		_leaving = true
		_add_log("[color=red]영주가 햇빛에 타 버렸다… 게임 오버.[/color]")
		_show_game_over()


func _end_night() -> void:
	_leaving = true
	var gained: Dictionary = _run.end_field_night(_field)
	GameState.field = null
	var parts: PackedStringArray = []
	for key: String in gained:
		parts.append("%s %d" % [_loot_name(key), gained[key]])
	_add_log("귀환! 오늘 얻은 것: %s" % (", ".join(parts) if not parts.is_empty() else "없음"))
	await get_tree().create_timer(1.0).timeout
	get_tree().change_scene_to_file(REWARD_SCENE)


func _show_game_over() -> void:
	var box := VBoxContainer.new()
	box.position = Vector2(40, 120)
	var button := Button.new()
	button.text = "%d일 밤 처음부터 (자동 저장)" % _run.current_day()
	button.pressed.connect(func() -> void:
		if GameState.load_run():
			get_tree().reload_current_scene())
	box.add_child(button)
	var menu := Button.new()
	menu.text = "메뉴로"
	menu.pressed.connect(func() -> void: get_tree().change_scene_to_file(MENU_SCENE))
	box.add_child(menu)
	$Hud.add_child(box)


# ── 그리기 ────────────────────────────────────────────

func _to_screen(tile: Vector2i) -> Vector2:
	return Vector2((tile.x - tile.y) * HW, (tile.x + tile.y) * HH)


func _to_map(screen: Vector2) -> Vector2i:
	var fx: float = (screen.x / HW + screen.y / HH) / 2.0
	var fy: float = (screen.y / HH - screen.x / HW) / 2.0
	return Vector2i(roundi(fx), roundi(fy))


func _diamond(center: Vector2) -> PackedVector2Array:
	return PackedVector2Array([center + Vector2(0, -HH), center + Vector2(HW, 0), center + Vector2(0, HH), center + Vector2(-HW, 0)])


func _draw() -> void:
	if _field == null:
		return
	var p: Vector2i = _field.player
	var size: Vector2i = _field.map.size()
	# 뒤(위)쪽 칸부터 그려야 솟은 것이 앞을 가린다: x+y가 작은 순서
	for sum in range(p.x + p.y - VIEW_RADIUS * 2, p.x + p.y + VIEW_RADIUS * 2 + 1):
		for x in range(p.x - VIEW_RADIUS, p.x + VIEW_RADIUS + 1):
			var y: int = sum - x
			if absi(y - p.y) > VIEW_RADIUS or x < 0 or y < 0 or x >= size.x or y >= size.y:
				continue
			_draw_tile(Vector2i(x, y))
	_draw_sight_cones()
	for enemy in _field.enemies:
		if enemy.alive and FieldLogic._chebyshev(enemy.pos, p) <= VIEW_RADIUS:
			_draw_enemy(enemy)
	_draw_player()


func _draw_tile(tile: Vector2i) -> void:
	var ch: String = _field.map.tile(tile)
	var center: Vector2 = _to_screen(tile)
	var color: Color = COLORS.get(ch, Color.MAGENTA)
	if not _field.can_walk(tile) and FieldLogic.WALKABLE.contains(ch):
		color = color.darkened(0.6)  # 아직 열리지 않은 구역
	if ch == "T" or ch == "#":
		var top: Vector2 = center - Vector2(0, BLOCK_HEIGHT)
		draw_colored_polygon(PackedVector2Array([center + Vector2(-HW, 0), top + Vector2(-HW, 0), top + Vector2(0, HH), center + Vector2(0, HH)]), color.darkened(0.3))
		draw_colored_polygon(PackedVector2Array([center + Vector2(HW, 0), top + Vector2(HW, 0), top + Vector2(0, HH), center + Vector2(0, HH)]), color.darkened(0.5))
		draw_colored_polygon(_diamond(top), color.lightened(0.1))
	else:
		draw_colored_polygon(_diamond(center), color)
		draw_polyline(_diamond(center) + PackedVector2Array([center + Vector2(0, -HH)]), Color(0, 0, 0, 0.25), 1.0)
		if ch == "\"":
			for offset: Vector2 in [Vector2(-8, -2), Vector2(6, 3), Vector2(-1, 5)]:
				draw_line(center + offset, center + offset + Vector2(0, -6), Color(0.3, 0.55, 0.3), 1.5)
	var point: Dictionary = _field.point_at(tile)
	if not point.is_empty():
		_draw_point(point, center)


func _draw_point(point: Dictionary, center: Vector2) -> void:
	match point.kind:
		"exit":
			draw_rect(Rect2(center + Vector2(-8, -24), Vector2(16, 22)), Color(0.55, 0.3, 0.8))
		"gather":
			draw_colored_polygon(PackedVector2Array([center + Vector2(0, -12), center + Vector2(5, -6), center + Vector2(0, 0), center + Vector2(-5, -6)]), Color(1.0, 0.85, 0.3))
		"drop":
			draw_circle(center + Vector2(0, -3), 3.5, Color(0.95, 0.95, 1.0))
		"lost":
			draw_circle(center + Vector2(0, -6), 6.0, Color(1.0, 0.5, 0.15))


func _draw_sight_cones() -> void:
	for enemy in _field.enemies:
		if not enemy.alive or FieldLogic._chebyshev(enemy.pos, _field.player) > VIEW_RADIUS or _field.in_brush(enemy.pos):
			continue
		var origin: Vector2 = _to_screen(enemy.pos)
		var forward: float = Vector2(enemy.facing).angle()
		var half: float = deg_to_rad(_field.rules.sight_angle_deg / 2.0)
		var points: PackedVector2Array = [origin]
		for i in 9:
			var angle: float = forward - half + half * 2.0 * i / 8.0
			points.append(_to_screen_f(Vector2(enemy.pos) + Vector2.from_angle(angle) * (enemy.sight + 0.5)))
		var color := Color(1.0, 0.2, 0.2, 0.22 if enemy.state == FieldEnemy.State.CHASE else 0.1)
		draw_colored_polygon(points, color)


func _to_screen_f(tile: Vector2) -> Vector2:
	return Vector2((tile.x - tile.y) * HW, (tile.x + tile.y) * HH)


func _draw_enemy(enemy: FieldEnemy) -> void:
	var center: Vector2 = _to_screen(enemy.pos) - Vector2(0, 10)
	var data: UnitData = load("res://data/enemies/%s.tres" % enemy.leader_id())
	var color: Color = data.color if data != null else Color.GRAY
	draw_circle(center, 10.0, color)
	if data != null and data.tier == BattleTypes.Tier.BOSS:
		draw_circle(center, 13.0, Color(0.9, 0.15, 0.15), false, 2.5)
	elif data != null and data.tier == BattleTypes.Tier.ELITE:
		draw_circle(center, 12.0, Color(1.0, 0.8, 0.25), false, 2.0)
	# 바라보는 방향
	draw_line(center, center + (_to_screen_f(Vector2(enemy.facing)).normalized() * 12.0), Color.WHITE, 2.0)
	if enemy.group.size() > 1:
		_text(center + Vector2(9, -6), "×%d" % enemy.group.size(), 11, Color.WHITE)
	if enemy.state == FieldEnemy.State.CHASE:
		_text(center + Vector2(-4, -16), "!", 20, Color(1.0, 0.3, 0.3))


func _draw_player() -> void:
	var center: Vector2 = _to_screen(_field.player) - Vector2(0, 10)
	draw_rect(Rect2(center - Vector2(9, 9), Vector2(18, 18)), Color(0.75, 0.12, 0.25))
	draw_rect(Rect2(center - Vector2(9, 9), Vector2(18, 18)), Color(0, 0, 0, 0.5), false, 2.0)
	draw_line(center, center + _to_screen_f(Vector2(_field.facing)).normalized() * 14.0, Color(1.0, 0.9, 0.6), 2.0)


func _text(pos: Vector2, text: String, font_size: int, color: Color) -> void:
	draw_string(ThemeDB.fallback_font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)


# ── HUD ───────────────────────────────────────────────

func _build_hud() -> void:
	var hud := CanvasLayer.new()
	hud.name = "Hud"
	add_child(hud)
	_clock = _hud_label(hud, Control.PRESET_CENTER_TOP, 26)
	_zone_label = _hud_label(hud, Control.PRESET_TOP_LEFT, 16)
	_loot_label = _hud_label(hud, Control.PRESET_TOP_RIGHT, 15)
	_loot_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_party_label = _hud_label(hud, Control.PRESET_BOTTOM_LEFT, 14)
	_party_label.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	_hint = _hud_label(hud, Control.PRESET_BOTTOM_RIGHT, 13)
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_hint.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	_hint.text = "WASD 이동 · 클릭: 걸어가기/공격/조사\nE 조사 · F 필드 공격 (등 뒤면 기습)\n보라색 문 = 성 입구 (귀환)"
	_hint.modulate = Color(1, 1, 1, 0.6)
	_log = RichTextLabel.new()
	_log.bbcode_enabled = true
	_log.scroll_following = true
	_log.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_log.custom_minimum_size = Vector2(560, 110)
	_log.position = Vector2(-280, -130)
	_log.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_log.add_theme_font_size_override("normal_font_size", 14)
	var log_anchor := Control.new()
	log_anchor.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	log_anchor.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(log_anchor)
	log_anchor.add_child(_log)


func _hud_label(parent: Node, preset: Control.LayoutPreset, font_size: int) -> Label:
	var label := Label.new()
	label.set_anchors_and_offsets_preset(preset, Control.PRESET_MODE_MINSIZE, 12)
	label.add_theme_font_size_override("font_size", font_size)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(label)
	label.grow_horizontal = Control.GROW_DIRECTION_BOTH if preset == Control.PRESET_CENTER_TOP else label.grow_horizontal
	return label


func _refresh_hud() -> void:
	if _field == null or _clock == null:
		return
	_clock.text = _field.clock_text()
	var warn: bool = _field.minutes >= _field.rules.warn_minutes
	_clock.add_theme_color_override("font_color", Color(1.0, 0.35, 0.3) if warn else Color.WHITE)
	var zone: Dictionary = _field.map.zone_at(_field.player)
	var presence: String = "  ⚠ 기척 (수풀 조우)" if _field.in_brush(_field.player) and zone.get("encounters", "") != "" else ""
	_zone_label.text = "%s · %s%s" % [_run.progress_text(), zone.get("name", "숲"), presence]
	var parts: PackedStringArray = []
	for key: String in _field.loot:
		if key != "exp":
			parts.append("%s %d" % [_loot_name(key), _field.loot[key]])
	_loot_label.text = "오늘 얻은 것\n" + ("\n".join(parts) if not parts.is_empty() else "—")
	var lines: PackedStringArray = []
	for unit in _run.tonight_party():
		var data: UnitData = unit.at_level(_run.levels.get(unit.id, 1))
		var status: String = "부상" if _run.injured.has(unit.id) else "HP %d/%d" % [_run.carried_hp(data), data.max_hp]
		lines.append("%s Lv%d  %s" % [data.display_name, data.level, status])
	_party_label.text = "\n".join(lines)


func _add_log(text: String) -> void:
	if _log != null and text != "":
		_log.append_text(text + "\n")


func _loot_name(key: String) -> String:
	match key:
		"blood":
			return "피"
		"gold":
			return "금화"
		"material":
			return "자재"
		"residents":
			return "주민"
		"exp":
			return "경험치"
	var path: String = "res://data/items/%s.tres" % key
	return (load(path) as ItemData).display_name if ResourceLoader.exists(path) else key
