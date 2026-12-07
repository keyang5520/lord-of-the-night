extends Node2D
## 필드 화면 (field-play.md, screens.md ②). 규칙은 FieldLogic에 맡기고, 여기서는 그리기·입력·화면 전환만 한다.
## 네모 칸 3/4 시점 (C-008): 칸 = 16×16 도트 타일을 2배로, 나무·벽은 앞면이 위로 솟는 그림 (그림이 없으면 도형). 좌표는 MapGrid (영지와 같은 공식).
## 일반 적은 안 보이고 수풀(풀 무늬 칸)을 걸으면 튀어나온다 (2026-12-04).
##
## 조작 (controls.md 1장, 액션 이름은 autoload/controls.gd): WASD·방향키 이동, E 조사(보스 앞이면 전투),
## 1 어둠 걸음 · 2 박쥐 변신 · 3 피 냄새, M 지도. 마우스만으로도 전부: 클릭 이동·조사, 오른쪽 아래 능력 버튼

const BATTLE_SCENE: String = "res://scenes/battle/battle.tscn"
const REWARD_SCENE: String = "res://scenes/ui/reward.tscn"
const MENU_SCENE: String = "res://scenes/battle/battle_select.tscn"

## 마름모 반 너비·반 높이 (화면 픽셀): 도트 타일 32×16 (반 너비 16)의 2배
const ART_SCALE: float = 2.0
## 칸 한 변 (화면 픽셀): 16×16 타일의 2배
const CELL: float = MapGrid.ART_CELL * ART_SCALE
## 그리는 범위 (영주 주변 칸 수)
const VIEW_RADIUS: int = 17
const BLOCK_HEIGHT: float = 22.0
## 밤 색 (도트 타일은 낮 색이라 어둡고 푸르게)
const NIGHT_TINT: Color = Color(0.55, 0.58, 0.78)
## 칸 기호 → 마름모 땅 타일 · 위로 솟는 그림 (C-007)
const GROUND_TILES: Dictionary = {".": "dirt", "\"": "brush", "T": "forest_floor", "#": "dirt", "~": "water", "=": "bridge"}
const OBJECTS: Dictionary = {"T": "tree", "#": "wall"}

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
## 걷기 (C-012): 로직 칸(_field.player)은 다음 칸에 도착한 순간 바뀌고, 그 사이는 그림만 미끄러짐
## _walk_dir = 지금 걷는 방향 (ZERO면 서 있음) · _walk_t = 0~1 · _walk_from = 출발 칸 (순간 이동하면 걷기 취소)
var _walk_dir: Vector2i = Vector2i.ZERO
var _walk_t: float = 0.0
var _walk_from: Vector2i = Vector2i.ZERO
## 화면에 보이는 영주 자리 (칸 좌표, 실수) · 걸은 시간 (통통 흔들림)
var _lord_pos: Vector2 = Vector2.ZERO
var _bob_time: float = 0.0
## 걷는 도중에 누른 것: 지금 칸에 도착한 뒤 처리 (새 클릭 칸 · 조사)
var _pending_click: Vector2i = Vector2i(-1, -1)
var _pending_interact: bool = false
var _camera_ready: bool = false
## 화면 효과 (C-013): 밤 어둡게 · 채도 낮춤 · 비네트 · 갈증 가장자리
var _screen_fx: ScreenFx
## 마우스로 정한 길 (칸 목록)과 도착하면 할 일 ("interact" / "")
var _auto_path: Array[Vector2i] = []
var _auto_action: String = ""
var _auto_target: Vector2i = Vector2i.ZERO
var _sun_hits_applied: int = 0
var _leaving: bool = false
## 선택지·지역 고르기 같은 창이 떠 있으면 필드를 멈춘다
var _paused: bool = false
var _choice_box: VBoxContainer
var _ability_buttons: Array[Button] = []
var _map_view: MapOverlay


func _ready() -> void:
	_run = GameState.run
	if _run == null or not _run.is_field():
		get_tree().change_scene_to_file.call_deferred(MENU_SCENE)
		return
	_field = GameState.field
	var fresh: bool = _field == null  # 이 밤을 막 시작함 (첫 밤은 minutes가 0이 아님, C-020)
	if _field == null:
		_field = FieldLogic.new(load(_run.plan.field_map), load("res://data/field/rules.tres"), _run.current_day())
		_field.rng.randomize()
		_field.collected_once = _run.collected_once.duplicate()
		_run.reveal_intel(_field)
		_field.recruit_points = _run.recruit_points()
		if _run.night_index == 0:  # 첫 밤은 22:00 출발 (C-020 ⑩)
			_field.minutes = _run.plan.first_night_late_minutes
			if _field.minutes > 0:
				_add_log.call_deferred("22:00 — 손님이 다녀간 첫 밤. 밤이 짧습니다.")
		GameState.field = _field
	_field.party_level = _run.party_level()
	_run.depart()
	_field.party_ids = _run.tonight_party_ids()
	_field.attach_witch(_run.witch, _run.territory.stage if _run.territory != null else 1)
	if fresh and _field.flags.is_empty():
		_field.flags = _run.field_flags.duplicate()
	_sun_hits_applied = _field.sun_hits
	_field.message.connect(_add_log)
	_field.battle_requested.connect(_on_battle_requested)
	_field.recruited.connect(func(unit_id: String) -> void:
		_run.recruit(unit_id)
		_field.party_level = _run.party_level()
		_refresh_hud())
	_build_hud()
	_camera = Camera2D.new()
	add_child(_camera)
	_camera.make_current()
	_add_log("%d일 밤. %s" % [_run.current_day(), "성 입구(보라색 문)에서 E를 누르면 귀환" if fresh else "필드로 돌아왔다."])
	if fresh and not _field.recruit_points.is_empty():
		_add_log("숲길 끝 모닥불(주황 점) 쪽에서 누가 덜덜 떠는 소리가 난다. 가서 조사해 보자.")
	_refresh_hud()
	if fresh and not GameState.field_region_chosen:
		_show_region_choice()


func _process(delta: float) -> void:
	if _field == null or _leaving:
		return
	if _paused:
		queue_redraw()
		return
	_field.tick(delta)
	if _field.lord_hp_cost_pct > 0:
		_run.spend_lord_hp_pct(_field.lord_hp_cost_pct)
		_field.lord_hp_cost_pct = 0
	if _field.lord_hp_heal_pct > 0:  # 시체 흡혈 (C-013)
		_run.heal_lord_hp_pct(_field.lord_hp_heal_pct)
		_field.lord_hp_heal_pct = 0
	if _screen_fx != null:
		_screen_fx.thirst_ratio = _run.lord_hp_ratio()
	_walk(delta)
	_check_sun()
	if _field.returned and not _leaving:
		_end_night()
	# 카메라: 보이는 영주 자리를 0.1초쯤 늦게 따라감 (처음엔 바로)
	var target: Vector2 = _to_screen_f(_lord_pos)
	_camera.position = target if not _camera_ready else _camera.position.lerp(target, 1.0 - exp(-delta / _field.rules.camera_follow_seconds))
	_camera_ready = true
	queue_redraw()
	_refresh_hud()


func _unhandled_input(event: InputEvent) -> void:
	if _field == null or _leaving:
		return
	if event.is_action_pressed("open_map"):
		_map_view.visible = not _map_view.visible
		return
	if _paused:
		return
	if event.is_action_pressed("interact"):
		_auto_path.clear()
		if _walk_dir != Vector2i.ZERO:
			_pending_interact = true  # 지금 칸에 도착한 뒤
		else:
			_do_interact()
	elif event.is_action_pressed("ability_1"):
		_use_ability(1)
	elif event.is_action_pressed("ability_2"):
		_use_ability(2)
	elif event.is_action_pressed("ability_3"):
		_use_ability(3)
	elif event.is_action_pressed("move_click"):
		# 이벤트에 담긴 화면 좌표 → 지도 좌표 (카메라 반영)
		_click(_to_map((make_input_local(event) as InputEventMouse).position))
	elif event.is_action_pressed("open_menu"):
		if _map_view.visible:
			_map_view.visible = false
		else:
			_add_log("메뉴는 연결 단계에서. (지금은 성 입구로 돌아가 귀환)")


# ── 조사 선택지·능력·지역 ───────────────────────────────

## 선택지가 하나면 바로, 여럿이거나 막혀 있으면 고르는 창
func _do_interact() -> void:
	var options: Array[Dictionary] = _field.interact_options()
	if options.is_empty():
		_add_log("여기엔 조사할 게 없다.")
		return
	if options.size() == 1 and options[0].enabled:
		_field.interact(options[0].id)
		return
	_show_choices("무엇을 할까?", options, func(id: String) -> void: _field.interact(id))


func _show_choices(title: String, options: Array[Dictionary], on_pick: Callable) -> void:
	_paused = true
	for child in _choice_box.get_children():
		child.queue_free()
	var head := Label.new()
	head.text = title
	_choice_box.add_child(head)
	for option in options:
		var button := Button.new()
		button.text = option.label if option.enabled else "%s (%s)" % [option.label, option.reason]
		button.disabled = not option.enabled
		button.pressed.connect(func() -> void:
			_close_choices()
			on_pick.call(option.id))
		_choice_box.add_child(button)
	var cancel := Button.new()
	cancel.text = "닫기"
	cancel.pressed.connect(_close_choices)
	_choice_box.add_child(cancel)
	_choice_box.visible = true


func _close_choices() -> void:
	_choice_box.visible = false
	_paused = false


func _use_ability(index: int) -> void:
	_auto_path.clear()
	_field.use_ability(index)  # 결과는 message 신호로 로그에 찍힘


## 해 질 녘: 오늘 밤 갈 지역 (field-play.md 7장). 지도가 있는 지역만 열림.
## 열린 지역이 하나뿐이면 (1단계) 창 없이 그곳으로 (2026-12-03 추천안: 최초 지역 고정)
func _show_region_choice() -> void:
	var open_count: int = _run.regions().filter(func(r: Dictionary) -> bool: return r.open).size()
	if open_count <= 1:
		GameState.field_region_chosen = true
		return
	var options: Array[Dictionary] = []
	for region in _run.regions():
		var reason: String = "%d일부터" % region.unlock_day if _run.current_day() < region.unlock_day else "아직 지도 없음"
		options.append({"id": region.id, "label": region.name, "enabled": region.open, "reason": reason})
	_show_choices("해 질 녘 — 오늘 밤 갈 곳", options, func(_id: String) -> void:
		GameState.field_region_chosen = true
		_add_log("검은 숲으로 나섰다."))


# ── 이동·마우스 ───────────────────────────────────────

## 키보드 4방향(+대각) → 지도 방향. 네모 칸 시점이라 그대로 (화면 위 = 지도 위, C-008)
func _screen_dir_to_map(dir: Vector2i) -> Vector2i:
	return dir


## 땅 클릭 → 걸어가기. 지점이나 보스를 클릭하면 걸어가서 조사 (보스면 전투).
## 걷는 도중이면 지금 가던 칸에 도착한 뒤 새 길로 (C-012)
func _click(tile: Vector2i) -> void:
	if _walk_dir != Vector2i.ZERO:
		_pending_click = tile
		_auto_path.clear()
		return
	_auto_action = ""
	_auto_target = tile
	if _field.enemy_at(tile) != null or not _field.point_at(tile).is_empty():
		_auto_action = "interact"
	_auto_path = _field.find_path(tile)
	# 보스 칸은 못 들어가서 길이 그 옆에서 끝난다
	if not _auto_path.is_empty() and _auto_path[-1] == tile and _field.enemy_at(tile) != null:
		_auto_path.pop_back()
	if _auto_path.is_empty() and _auto_action != "":
		_face_and_act(tile)


# ── 걷기 (C-012) ──────────────────────────────────────

## 한 칸 걸리는 실제 시간: 대각선은 거리 √2만큼 (밤 시간은 칸당 그대로)
func _step_seconds(dir: Vector2i) -> float:
	return _field.rules.player_step_seconds * (1.4142 if dir.x != 0 and dir.y != 0 else 1.0)


## 이번 프레임만큼 걷기. 도착하면 남은 시간으로 바로 다음 칸 → 키를 누르고 있으면 멈춤 없이 이어 걸음
func _walk(delta: float) -> void:
	if _walk_dir != Vector2i.ZERO and _field.player != _walk_from:
		_walk_dir = Vector2i.ZERO  # 걷는 사이 순간 이동 (박쥐 탑 등): 걷기 취소
	var left: float = delta
	for i in 4:
		if left <= 0.0 or _field.is_waiting_battle() or _field.returned:
			break
		if _walk_dir == Vector2i.ZERO and not _start_step():
			break
		var need: float = (1.0 - _walk_t) * _step_seconds(_walk_dir)
		if left < need:
			_walk_t += left / _step_seconds(_walk_dir)
			left = 0.0
		else:
			left -= need
			_arrive()
	if _walk_dir != Vector2i.ZERO:
		_bob_time += delta
		_lord_pos = Vector2(_field.player) + Vector2(_walk_dir) * _walk_t
	else:
		_bob_time = 0.0
		_lord_pos = Vector2(_field.player)


## 다음 칸으로 출발: 방향 키가 먼저, 없으면 클릭한 길. 막혔으면 방향만 돌리고 안 움직임
func _start_step() -> bool:
	var keys := Vector2i(
		int(Input.is_action_pressed("move_right")) - int(Input.is_action_pressed("move_left")),
		int(Input.is_action_pressed("move_down")) - int(Input.is_action_pressed("move_up")))
	var dir: Vector2i = Vector2i.ZERO
	if keys != Vector2i.ZERO:
		_auto_path.clear()
		_pending_click = Vector2i(-1, -1)
		dir = _screen_dir_to_map(keys)
	else:
		if _pending_click.x >= 0:
			var tile: Vector2i = _pending_click
			_pending_click = Vector2i(-1, -1)
			_click(tile)
		if _auto_path.is_empty():
			return false
		dir = _auto_path[0] - _field.player
	if not _field.can_step(dir):
		if _field.facing != dir and dir != Vector2i.ZERO and absi(dir.x) <= 1 and absi(dir.y) <= 1:
			_field.facing = dir
			_field.changed.emit()
		_auto_path.clear()
		return false
	_field.facing = dir
	_walk_dir = dir
	_walk_from = _field.player
	_walk_t = 0.0
	return true


## 다음 칸에 도착: 이때 로직 칸이 바뀜 (밤 시간 · 풀숲 세기 · 조우)
func _arrive() -> void:
	var dir: Vector2i = _walk_dir
	_walk_dir = Vector2i.ZERO
	_walk_t = 0.0
	if not _field.try_move(dir):
		_auto_path.clear()
		return
	if not _auto_path.is_empty() and _auto_path[0] == _field.player:
		_auto_path.pop_front()
		if _auto_path.is_empty() and _auto_action != "" and not _field.is_waiting_battle():
			_face_and_act(_auto_target)
	if _pending_interact and not _field.is_waiting_battle():
		_pending_interact = false
		_do_interact()


func _face_and_act(target: Vector2i) -> void:
	if target != _field.player:
		_field.facing = Vector2i(signi(target.x - _field.player.x), signi(target.y - _field.player.y))
	if _auto_action == "interact":
		_do_interact()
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
	GameState.field_region_chosen = false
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

## 칸 가운데 → 화면 (MapGrid, 필드는 정수 칸 = 칸 가운데)
func _to_screen(tile: Vector2i) -> Vector2:
	return MapGrid.to_screen(Vector2(tile), CELL)


func _to_map(screen: Vector2) -> Vector2i:
	return MapGrid.to_cell_round(screen, CELL)


## 가운데가 center인 칸 하나의 사각형
func _cell_rect(center: Vector2) -> Rect2:
	return Rect2(center - Vector2(CELL, CELL) / 2.0, Vector2(CELL, CELL))


func _draw() -> void:
	if _field == null:
		return
	var p: Vector2i = _field.player
	var size: Vector2i = _field.map.size()
	# 위 줄부터 그려야 솟은 것(나무·벽)이 뒤를 가린다: 땅은 먼저 전부, 솟는 것은 줄 순서로
	for pass_objects in [false, true]:
		for y in range(maxi(p.y - VIEW_RADIUS, 0), mini(p.y + VIEW_RADIUS + 1, size.y)):
			for x in range(maxi(p.x - VIEW_RADIUS, 0), mini(p.x + VIEW_RADIUS + 1, size.x)):
				_draw_tile(Vector2i(x, y), pass_objects)
		if not pass_objects:
			_draw_corpses(p)  # 땅 위 · 나무 아래
	for enemy in _field.enemies:
		if enemy.alive and FieldLogic._chebyshev(enemy.pos, p) <= VIEW_RADIUS:
			_draw_enemy(enemy)
	_draw_player()


## 칸 하나: objects = false면 땅·지점, true면 위로 솟는 나무·벽만
func _draw_tile(tile: Vector2i, objects: bool) -> void:
	var ch: String = _field.map.tile(tile)
	var center: Vector2 = _to_screen(tile)
	var color: Color = COLORS.get(ch, Color.MAGENTA)
	var locked: bool = not _field.can_walk(tile) and FieldLogic.WALKABLE.contains(ch)
	if locked:
		color = color.darkened(0.6)  # 아직 열리지 않은 구역
	var tint: Color = NIGHT_TINT.darkened(0.6) if locked else NIGHT_TINT
	var tile_name: String = GROUND_TILES.get(ch, "dirt")
	var ground: Texture2D = PixelArt.td("tiles", tile_name) if tile_name == "forest_floor" else PixelArt.tile(tile_name)
	if objects:  # 위로 솟는 것 (C-008): 나무는 칸 가운데 아래, 벽은 그림 아래 끝 = 칸 아래 끝
		if not OBJECTS.has(ch):
			return
		var object: Texture2D = PixelArt.td_object(OBJECTS[ch])
		if object != null:
			var size: Vector2 = Vector2(object.get_size()) * ART_SCALE
			var foot: float = CELL * (0.5 if ch == "#" else 0.4)
			draw_texture_rect(object, Rect2(Vector2(center.x - size.x / 2.0, center.y + foot - size.y), size), false, tint)
		else:
			var rect: Rect2 = _cell_rect(center)
			draw_rect(Rect2(rect.position - Vector2(0, BLOCK_HEIGHT), rect.size), color.lightened(0.1))
			draw_rect(Rect2(rect.position + Vector2(0, CELL - BLOCK_HEIGHT), Vector2(CELL, BLOCK_HEIGHT)), color.darkened(0.4))
		return
	if ground != null:  # 도트: 16×16 땅 타일 2배
		draw_texture_rect(ground, _cell_rect(center), false, tint)
	else:
		draw_rect(_cell_rect(center), color)
		draw_rect(_cell_rect(center), Color(0, 0, 0, 0.25), false, 1.0)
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
			if _field.scent_active():
				draw_circle(center + Vector2(0, -6), 11.0, Color(0.9, 0.1, 0.2), false, 2.0)
		"hidden":
			draw_colored_polygon(PackedVector2Array([center + Vector2(0, -14), center + Vector2(6, -7), center + Vector2(0, 0), center + Vector2(-6, -7)]), Color(0.85, 0.3, 0.95))
		"bat":
			# 작은 박쥐 무늬 (V 두 개)
			draw_polyline(PackedVector2Array([center + Vector2(-10, -8), center + Vector2(-4, -3), center + Vector2(0, -7), center + Vector2(4, -3), center + Vector2(10, -8)]), Color(0.75, 0.6, 0.95), 2.0)
		"tower":
			var active: bool = _field.flags.has("tower:" + point.id)
			draw_circle(center + Vector2(0, -8), 7.0, Color(0.75, 0.6, 0.95) if active else Color(0.4, 0.35, 0.5))
		"ability":
			var who: String = _field._companion_name(point.companion)
			var ready: bool = _field.party_ids.has(point.companion)
			draw_circle(center + Vector2(0, -10), 9.0, Color(0.3, 0.55, 0.9) if ready else Color(0.3, 0.3, 0.35))
			_text(center + Vector2(-6, -5), who.left(1), 13, Color.WHITE)


func _to_screen_f(tile: Vector2) -> Vector2:
	return MapGrid.to_screen(tile, CELL)


func _draw_enemy(enemy: FieldEnemy) -> void:
	var center: Vector2 = _to_screen(enemy.pos) - Vector2(0, 10)
	var data: UnitData = load("res://data/enemies/%s.tres" % enemy.leader_id())
	var color: Color = data.color if data != null else Color.GRAY
	var tex: Texture2D = PixelArt.unit(enemy.leader_id())
	if tex != null:  # 도트 그림 2배 (R-11), 발은 칸 가운데
		draw_texture_rect(tex, PixelArt.fit_bottom(tex, Rect2(center + Vector2(-24, -34), Vector2(48, 48))), false)
	else:
		draw_circle(center, 10.0, color)
	if data != null and data.tier == BattleTypes.Tier.BOSS:
		draw_arc(center + Vector2(0, 12), 16.0, 0, TAU, 24, Color(0.9, 0.15, 0.15), 2.5)
	elif data != null and data.tier == BattleTypes.Tier.ELITE:
		draw_arc(center + Vector2(0, 12), 14.0, 0, TAU, 24, Color(1.0, 0.8, 0.25), 2.0)
	if enemy.group.size() > 1:
		_text(center + Vector2(14, -18), "×%d" % enemy.group.size(), 11, Color.WHITE)


## 이긴 자리: 핏자국 (그 밤 동안) + 시체 덩어리 (흡혈하면 말라붙은 회색, 끌고 가면 핏자국만). C-013
func _draw_corpses(p: Vector2i) -> void:
	var g: GoreRules = GoreRules.get_rules()
	for c: Dictionary in _field.corpses:
		if FieldLogic._chebyshev(c.pos, p) > VIEW_RADIUS:
			continue
		var at: Vector2 = _to_screen(c.pos)
		var salt: int = c.pos.x * 31 + c.pos.y * 17
		draw_set_transform(at + Vector2(2, 4), 0.0, Vector2(1.0, 0.45))
		draw_circle(Vector2.ZERO, CELL * 0.34, g.blood(true))
		draw_circle(Vector2(CELL * 0.18, 2), CELL * 0.16, g.blood(c.taken))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		for i in 3:  # 튄 방울
			var off := Vector2(sin(salt + i * 2.1), cos(salt + i * 1.7)) * CELL * 0.42
			draw_rect(Rect2(at + off, Vector2(3, 3)), g.blood(true))
		if c.taken:
			continue
		var data: UnitData = load("res://data/enemies/%s.tres" % c.enemy) if ResourceLoader.exists("res://data/enemies/%s.tres" % c.enemy) else null
		var body: Color = Color(0.45, 0.45, 0.45) if c.drained else (data.color.darkened(0.35) if data != null else Color(0.4, 0.3, 0.3))
		draw_rect(Rect2(at + Vector2(-7, -3), Vector2(14, 6)), body)
		draw_rect(Rect2(at + Vector2(5, -5), Vector2(5, 5)), body.darkened(0.15))  # 머리
		if not c.drained:
			draw_rect(Rect2(at + Vector2(-2, 1), Vector2(4, 2)), g.blood())


func _draw_player() -> void:
	# 보이는 자리 (칸 사이를 미끄러짐) + 걸을 때 위아래 1~2픽셀 통통 (C-012)
	var bob: float = -absf(sin(_bob_time * PI / _field.rules.player_step_seconds)) * 2.0
	var center: Vector2 = _to_screen_f(_lord_pos) - Vector2(0, 10 - bob)
	# 어둠 걸음 중에는 반투명 (수풀 조우 없음)
	var alpha: float = 0.35 if _field.dark_walk_timer > 0.0 else 1.0
	if _field.scent_active():
		draw_circle(center, 16.0, Color(0.9, 0.1, 0.2, 0.5), false, 1.5)
	var tex: Texture2D = PixelArt.character("lord")
	if tex != null:  # 도트 영주 2배 (R-11)
		draw_texture_rect(tex, Rect2(center + Vector2(-16, -34), Vector2(32, 48)), false, Color(1, 1, 1, alpha))
		draw_line(center + Vector2(0, 14), center + Vector2(0, 14) + _to_screen_f(Vector2(_field.facing)).normalized() * 12.0, Color(1.0, 0.9, 0.6, 0.8), 2.0)
		return
	var body := Color(0.75, 0.12, 0.25, alpha)
	draw_rect(Rect2(center - Vector2(9, 9), Vector2(18, 18)), body)
	draw_rect(Rect2(center - Vector2(9, 9), Vector2(18, 18)), Color(0, 0, 0, 0.5), false, 2.0)
	draw_line(center, center + _to_screen_f(Vector2(_field.facing)).normalized() * 14.0, Color(1.0, 0.9, 0.6), 2.0)


func _text(pos: Vector2, text: String, font_size: int, color: Color) -> void:
	draw_string(ThemeDB.fallback_font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)


# ── HUD ───────────────────────────────────────────────

func _build_hud() -> void:
	# 화면 효과 (월드 위 · HUD 아래, C-013)
	_screen_fx = ScreenFx.new("night")
	add_child(_screen_fx)
	var hud := CanvasLayer.new()
	hud.name = "Hud"
	hud.layer = 2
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
	_hint.text = "WASD 이동 · 클릭: 걸어가기/조사\nE 조사 (보스 앞이면 전투) · M 지도\n풀 무늬 칸 = 수풀 (적이 튀어나옴) · 보라색 문 = 성 입구"
	_hint.modulate = Color(1, 1, 1, 0.6)
	_hint.position.y -= 44

	var abilities := HBoxContainer.new()
	abilities.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT, Control.PRESET_MODE_MINSIZE, 12)
	abilities.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	abilities.grow_vertical = Control.GROW_DIRECTION_BEGIN
	hud.add_child(abilities)
	for i in 3:
		var button := Button.new()
		button.focus_mode = Control.FOCUS_NONE
		button.custom_minimum_size = Vector2(110, 36)
		button.pressed.connect(_use_ability.bind(i + 1))
		abilities.add_child(button)
		_ability_buttons.append(button)
	var bag := Button.new()  # 필드에서 쓰는 소지품 (늑대 미끼 · 안개 향 · 흡혈 강화 약, C-016)
	bag.name = "Bag"
	bag.text = "소지품"
	bag.focus_mode = Control.FOCUS_NONE
	bag.custom_minimum_size = Vector2(80, 36)
	bag.pressed.connect(_show_field_items)
	abilities.add_child(bag)

	_choice_box = VBoxContainer.new()
	_choice_box.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_choice_box.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_choice_box.grow_vertical = Control.GROW_DIRECTION_BOTH
	_choice_box.custom_minimum_size = Vector2(320, 0)
	_choice_box.visible = false
	hud.add_child(_choice_box)

	_map_view = MapOverlay.new()
	_map_view.field = _field
	_map_view.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_map_view.custom_minimum_size = Vector2(MapOverlay.CELL * 60, MapOverlay.CELL * 60)
	_map_view.position = -_map_view.custom_minimum_size / 2.0
	_map_view.visible = false
	_map_view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(_map_view)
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
	# 오른쪽·아래에 붙인 글씨는 안쪽(왼쪽·위)으로 커져야 화면 밖으로 안 나감
	match preset:
		Control.PRESET_CENTER_TOP:
			label.grow_horizontal = Control.GROW_DIRECTION_BOTH
		Control.PRESET_TOP_RIGHT:
			label.grow_horizontal = Control.GROW_DIRECTION_BEGIN
		Control.PRESET_BOTTOM_LEFT:
			label.grow_vertical = Control.GROW_DIRECTION_BEGIN
		Control.PRESET_BOTTOM_RIGHT:
			label.grow_horizontal = Control.GROW_DIRECTION_BEGIN
			label.grow_vertical = Control.GROW_DIRECTION_BEGIN
	return label


func _refresh_hud() -> void:
	if _field == null or _clock == null:
		return
	_clock.text = _field.clock_text()
	var warn: bool = _field.minutes >= _field.rules.warn_minutes
	_clock.add_theme_color_override("font_color", Color(1.0, 0.35, 0.3) if warn else Color.WHITE)
	var zone: Dictionary = _field.map.zone_at(_field.player)
	var presence: String = ""
	if _field.in_brush(_field.player) and zone.get("encounters", "") != "":
		presence = "  (어둠 걸음: 조용함)" if _field.dark_walk_timer > 0.0 else "  ⚠ 기척 (수풀 조우)"
	_zone_label.text = "%s · %s%s" % [_run.progress_text(), zone.get("name", "숲"), presence]
	var parts: PackedStringArray = []
	for key: String in _field.loot:
		if key != "exp":
			parts.append("%s %d" % [_loot_name(key), _field.loot[key]])
	if not _field.dragged.is_empty():
		parts.append("끌고 가는 시체 %d/%d" % [_field.dragged.size(), _field.rules.corpse_drag_max])
	_loot_label.text = "오늘 얻은 것\n" + ("\n".join(parts) if not parts.is_empty() else "—")
	var quest_line: String = _run.witch_quest_text()
	if quest_line != "":  # 마녀 의뢰 진행 (C-016)
		_loot_label.text = quest_line + "\n\n" + _loot_label.text
	if _field.fog_minutes > 0:
		_loot_label.text = "안개 향 %d분\n" % _field.fog_minutes + _loot_label.text
	var lines: PackedStringArray = []
	for unit in _run.tonight_party():
		var data: UnitData = unit.at_level(_run.levels.get(unit.id, 1))
		var status: String = "부상" if _run.injured.has(unit.id) else "HP %d/%d" % [_run.carried_hp(data), data.max_hp]
		var tired: String = "" if unit.is_lord else "  피로 %d" % _run.fatigue.get(unit.id, 0)
		lines.append("%s Lv%d  %s%s" % [data.display_name, data.level, status, tired])
	_party_label.text = "\n".join(lines)
	var dark: String = "어둠 걸음"
	if _field.dark_walk_timer > 0.0:
		dark += " (%d초)" % ceili(_field.dark_walk_timer)
	elif _field.dark_walk_cooldown > 0.0:
		dark += " (대기 %d)" % ceili(_field.dark_walk_cooldown)
	var labels: Array[String] = ["1 " + dark, "2 박쥐 변신", "3 피 냄새" + (" (%d초)" % ceili(_field.scent_timer) if _field.scent_active() else "")]
	for i in _ability_buttons.size():
		_ability_buttons[i].text = labels[i]
	_ability_buttons[0].disabled = _field.dark_walk_cooldown > 0.0
	if _map_view.visible:
		_map_view.queue_redraw()


func _add_log(text: String) -> void:
	if _log != null and text != "":
		_log.append_text(text + "\n")


## M 지도: 지역 전체를 위에서 본 작은 그림 (screens.md ②). 리라의 멀리 보기를 했으면 멀리 있는 보스도 보임
class MapOverlay extends Control:
	const CELL: float = 7.0
	var field: FieldLogic

	func _draw() -> void:
		if field == null:
			return
		draw_rect(Rect2(Vector2(-6, -24), size + Vector2(12, 30)), Color(0, 0, 0, 0.85))
		draw_string(ThemeDB.fallback_font, Vector2(0, -8), "%s — M으로 닫기" % field.map.display_name, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color.WHITE)
		var map_size: Vector2i = field.map.size()
		for y in map_size.y:
			for x in map_size.x:
				var pos := Vector2i(x, y)
				var ch: String = field._tile(pos)
				var color: Color = {".": Color(0.35, 0.32, 0.27), "\"": Color(0.15, 0.35, 0.18), "T": Color(0.05, 0.1, 0.06),
					"#": Color(0.4, 0.38, 0.42), "~": Color(0.15, 0.25, 0.45), "=": Color(0.45, 0.32, 0.2)}.get(ch, Color.BLACK)
				if not field.can_walk(pos) and FieldLogic.WALKABLE.contains(ch):
					color = color.darkened(0.6)
				draw_rect(Rect2(Vector2(x, y) * CELL, Vector2(CELL, CELL)), color)
		for point in field.map.points:
			var at: Vector2 = Vector2(point.pos) * CELL + Vector2(CELL, CELL) / 2.0
			match point.kind:
				"exit":
					draw_circle(at, CELL * 0.8, Color(0.6, 0.35, 0.85))
				"tower":
					draw_circle(at, CELL * 0.8, Color(0.75, 0.6, 0.95) if field.flags.has("tower:" + point.id) else Color(0.4, 0.35, 0.5))
				"hidden":
					if field.is_revealed(point.id) and not field.collected_once.has(point.id):
						draw_circle(at, CELL * 0.5, Color(0.85, 0.3, 0.95))
				"ability":
					draw_circle(at, CELL * 0.5, Color(0.3, 0.55, 0.9))
		for enemy in field.enemies:
			if not enemy.alive:
				continue
			var near: bool = FieldLogic._chebyshev(enemy.pos, field.player) <= 17
			if near or field.scouted:
				draw_circle(Vector2(enemy.pos) * CELL + Vector2(CELL, CELL) / 2.0, CELL * 0.6, Color(0.9, 0.25, 0.25))
		draw_rect(Rect2(Vector2(field.player) * CELL - Vector2(1, 1), Vector2(CELL + 2, CELL + 2)), Color(1.0, 0.85, 0.3))


func _loot_name(key: String) -> String:
	match key:
		"blood":
			return "피"
		"gold":
			return "금화"
		"wood", "stone", "iron":
			return TerritoryLogic.RESOURCE_NAMES[key]
		"residents":
			return "영지민"
		"exp":
			return "경험치"
	var path: String = "res://data/items/%s.tres" % key
	return (load(path) as ItemData).display_name if ResourceLoader.exists(path) else key



## 소지품 버튼: 필드에서 쓰는 마녀 물건
func _show_field_items() -> void:
	var options: Array[Dictionary] = []
	for entry in _run.field_items():
		options.append({"id": entry.id, "label": "%s ×%d — %s" % [entry.name, entry.count, entry.description], "enabled": true, "reason": ""})
	if options.is_empty():
		_add_log("필드에서 쓸 소지품이 없다. (마녀의 집: 늑대 미끼 · 안개 향 · 흡혈 강화 약)")
		return
	_show_choices("무엇을 쓸까?", options, func(id: String) -> void: _add_log(_run.use_field_item(_field, id)))
