extends Control
## 밤 지도 화면 (C-049, field-play.md 11장 · screens.md ②). 규칙은 NightMapLogic에 맡기고, 여기서는 그리기 · 입력 · 화면 전환만.
## 웹으로 치면 상태 스토어(NightMapLogic)를 읽어 그리는 컴포넌트. 자리를 누르면 → 1.5초 날아가는 연출 → move_to().
##
## 조작 (controls.md 1장): 자리 클릭 = 고르기 (정보 + 「여기로 이동」), 같은 자리 한 번 더 = 이동. 오른쪽 클릭 = 정보.
## 1 어둠 걸음 · 2 박쥐 변신 · 3 피 냄새 · R 귀환. 마우스만으로도 전부 (오른쪽 창 · 아래 버튼)

const BATTLE_SCENE: String = "res://scenes/battle/battle.tscn"
const REWARD_SCENE: String = "res://scenes/ui/reward.tscn"
const MENU_SCENE: String = "res://scenes/battle/battle_select.tscn"

## 지도 그림 자리 (화면 픽셀): 왼쪽 큰 칸. 오른쪽은 핀 창
const MAP_RECT: Rect2 = Rect2(16, 64, 800, 460)
const SITE_RADIUS: float = 13.0
## 핀 아이콘 5묶음 색 (C-053): ⚔ 사냥 · ☠ 강적 · 👤 사람 · ✦ 쉼터 · ? 수수께끼 · ♛ 보스
const GROUP_COLORS: Dictionary = {"hunt": Color(0.85, 0.55, 0.3), "elite": Color(0.75, 0.3, 0.85), "people": Color(0.95, 0.4, 0.4),
	"rest": Color(0.4, 0.85, 0.5), "mystery": Color(0.45, 0.7, 0.95), "boss": Color(0.95, 0.15, 0.2)}
const TIER_TINT: Array[Color] = [Color(0.06, 0.1, 0.08), Color(0.09, 0.09, 0.06), Color(0.1, 0.07, 0.07)]

var _run: RunState
var _night: NightMapLogic
var _leaving: bool = false
## 날아가는 연출: 지나갈 점들 (화면 좌표) · 0~1 · 도착할 자리
var _fly_points: PackedVector2Array = []
var _fly_t: float = 0.0
var _fly_to: String = ""
var _hover: String = ""
## 한 번 누른 자리 (한 번 더 누르면 이동)
var _selected: String = ""
var _sun_applied: int = 0
## M = 전체 지도 (C-053): 안 가 본 곳은 검은 점으로
var _full_map: bool = false
var _camp_button: Button

var _clock: Label
var _home: Label
var _info: Label
var _loot: Label
var _party: Label
var _pin_box: VBoxContainer
var _hover_label: Label
var _log: RichTextLabel
var _bat_button: Button
var _dark_button: Button
var _scent_button: Button
var _fake_button: Button
var _home_button: Button


func _ready() -> void:
	_run = GameState.run
	if _run == null or not _run.is_field():
		get_tree().change_scene_to_file.call_deferred(MENU_SCENE)
		return
	var fresh: bool = GameState.night_map == null
	if fresh:
		GameState.night_map = _run.make_night_map()
	_night = GameState.night_map
	_run.depart()
	_night.party_ids = _run.tonight_party_ids()
	_night.party_level = _run.party_level()
	_sun_applied = _night.sun_hits
	_night.message.connect(_add_log)
	_night.battle_requested.connect(_on_battle_requested)
	_night.recruited.connect(func(unit_id: String) -> void:
		_run.recruit(unit_id)
		_night.party_ids = _run.tonight_party_ids()
		_night.party_level = _run.party_level())
	_night.changed.connect(_refresh)
	_build_ui()
	if fresh:
		_add_log("%d일 밤 · %s%s. 시계는 움직이거나 행동할 때만 흐릅니다." % [_night.day, _night.map.display_name, {"full": " · 보름", "new": " · 그믐"}.get(_night.moon, "")])
		if _run.night_index == 0:
			_add_log("세바스: 빛나는 곳을 누르시면 그리로 갑니다. 해 뜨기(06:00) 전에 성으로 돌아오십시오. 위의 「성까지」를 보시면 됩니다.")
		if not _night.recruit_points.is_empty():
			_add_log("어딘가에서 사람 목소리가 들린다. 누군가 붙잡혀 있다.")
	else:
		_add_log("지도로 돌아왔다.")
	_apply_costs()
	_refresh()
	if not fresh and not _night.pin_here().is_empty():
		_show_pin()
	# 처음 안내 (C-061): 첫 밤 지도 → 지도 능력
	GameState.first("first_night_map", _nearest_pin_rect)
	GameState.first("first_map_ability", "Abilities")


## 지금 자리에서 가장 가까운 열린 핀 (처음 안내 고리)
func _nearest_pin_rect() -> Rect2:
	if not is_instance_valid(self) or _night == null:
		return Rect2()
	var best: String = ""
	var best_m: int = 1 << 30
	for s: Dictionary in _night.map.sites:
		var id: String = String(s.id)
		if id == _night.site or _night.pin_at(id).is_empty() or not _night.can_move(id):
			continue
		var m: int = _night.travel_minutes(id)
		if m < best_m:
			best_m = m
			best = id
	if best == "":
		return Rect2()
	return Rect2(get_global_transform() * _site_pos(best) - Vector2(SITE_RADIUS, SITE_RADIUS), Vector2(SITE_RADIUS, SITE_RADIUS) * 2.0)


## 핀을 처음 골랐을 때 (C-061): 위험도 해골 · 글 이벤트 · 나그네
func _first_pin(at: String) -> void:
	var pin: Dictionary = _night.pin_at(at)
	if pin.is_empty() or pin.get("fog", false):
		return
	var spot := func() -> Rect2: return Rect2(get_global_transform() * _site_pos(at) - Vector2(SITE_RADIUS, SITE_RADIUS * 2.0), Vector2(SITE_RADIUS * 2.0, SITE_RADIUS)) if is_instance_valid(self) else Rect2()
	if _night.is_battle_pin(pin) and _night.danger(pin) > 0:
		GameState.first("first_danger", spot)
	match String(pin.kind):
		"event":
			GameState.first("first_event_pin")
		"traveler":
			GameState.first("first_traveler")




func _process(delta: float) -> void:
	if _night == null or _fly_to == "":
		return
	_fly_t = minf(_fly_t + delta / _night.rules.move_anim_seconds, 1.0)
	queue_redraw()
	if _fly_t >= 1.0:
		var to: String = _fly_to
		_fly_to = ""
		_fly_points.clear()
		_night.move_to(to)
		_after_action()


func _unhandled_input(event: InputEvent) -> void:
	if _night == null or _leaving or _fly_to != "":
		return
	if event.is_action_pressed("ability_1"):
		_night.use_dark()
		_after_action()
	elif event.is_action_pressed("ability_2"):
		_night.use_bat()
	elif event.is_action_pressed("ability_3"):
		_night.use_scent()
		_after_action()
	elif event.is_action_pressed("map_return"):
		_go_home()
	elif event.is_action_pressed("open_map"):
		_full_map = not _full_map
		queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if _night == null or _leaving:
		return
	if event is InputEventMouseMotion:
		var at: String = _site_at((event as InputEventMouseMotion).position)
		if at != "" and not _night.site_visible(at):
			at = ""
		if at != _hover:
			_hover = at
			_hover_label.text = _night.pin_tooltip(at) if at != "" else "자리에 마우스를 올리면 자세히 보여요."
			queue_redraw()
	elif event is InputEventMouseButton and (event as InputEventMouseButton).pressed:
		var at: String = _site_at((event as InputEventMouseButton).position)
		if at == "" or not _night.site_visible(at):
			return
		if event.is_action_pressed("map_pin_info"):
			_select(at)
		elif event.is_action_pressed("move_click"):
			_click_site(at)


# ── 행동 ──────────────────────────────────────────────

## 자리 클릭: 지금 자리면 핀 창, 처음 누르면 고르기 (정보 + 「여기로 이동」), 고른 자리를 한 번 더 누르면 이동
func _click_site(at: String) -> void:
	if _fly_to != "" or _night.returned or _night.is_waiting_battle():
		return
	if at == _night.site:
		_selected = ""
		_show_pin()
		return
	if _selected != at:
		_select(at)
		return
	_fly(at)


## 자리 고르기: 오른쪽 창에 그 자리 정보와 「여기로 이동 (n분)」
func _select(at: String) -> void:
	if _fly_to != "" or _night.returned or _night.is_waiting_battle():
		return
	_selected = at
	_first_pin(at)
	_clear_pin_box()
	var head := Label.new()
	head.text = _night.pin_tooltip(at)
	head.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_pin_box.add_child(head)
	if at == _night.site:
		return
	var go := Button.new()
	go.name = "MoveHere"
	go.focus_mode = Control.FOCUS_NONE
	var m: int = _night.travel_minutes(at)
	if _night.can_move(at):
		go.text = "여기로 이동 (%s → %s 도착)" % [NightMapLogic.duration_text(m), _night.clock_text(_night.minutes + m)]
		go.pressed.connect(_fly.bind(at))
	else:
		go.text = "갈 수 없음 (%s)" % _night.move_block_reason(at)
		go.disabled = true
	_pin_box.add_child(go)
	queue_redraw()


## 길을 따라 1.5초 날아가는 연출 → 도착하면 move_to
func _fly(at: String) -> void:
	if _fly_to != "" or not _night.can_move(at):
		return
	_selected = ""
	_clear_pin_box()
	var path: Array = _night.route(_night.site, at, _night.bat_next).path
	_fly_points = PackedVector2Array()
	for s in path:
		_fly_points.append(_site_pos(String(s)))
	_fly_t = 0.0
	_fly_to = at


## 행동 뒤: 비용 적용 · 귀환 · 햇빛 · 핀 창 · 중단 저장
func _after_action() -> void:
	_apply_costs()
	if _leaving:
		return
	if _night.returned:
		_end_night()
		return
	if _night.is_waiting_battle():
		return
	_show_pin()
	GameState.save_suspend()
	_refresh()


func _apply_costs() -> void:
	if _night.party_heal_pct > 0:  # 피의 샘 · 야영 · 달빛 제단 (C-053)
		_run.heal_party_pct(_night.party_heal_pct)
		_night.party_heal_pct = 0
	if _night.lord_hp_cost_pct > 0:
		_run.spend_lord_hp_pct(_night.lord_hp_cost_pct)
		_night.lord_hp_cost_pct = 0
	if _night.sun_hits > _sun_applied:
		var alive: bool = _run.apply_sun_damage(_night.sun_hits - _sun_applied, _night.rules.sun_damage_pct)
		_sun_applied = _night.sun_hits
		if not alive:
			_leaving = true
			_add_log("[color=red]영주가 햇빛에 타 버렸다… 게임 오버.[/color]")
			_show_game_over()


func _act(option: String) -> void:
	_clear_pin_box()
	_night.act(option)
	_after_action()


func _on_battle_requested(request: Dictionary) -> void:
	_leaving = true  # 전투 직전엔 저장하지 않음 (전투가 끝나면 전투 화면이 저장)
	GameState.field_encounter = _run.make_field_encounter(request.enemies, request.enemy_level, request.initiative)
	if int(request.get("lesson", 0)) > 0:  # 튜토리얼 전투 1~6 (C-051 9장): 전투 화면이 안내를 띄움
		GameState.field_encounter.lesson = "tutorial_%d" % int(request.lesson)
	await get_tree().create_timer(0.4).timeout
	get_tree().change_scene_to_file(BATTLE_SCENE)


func _end_night() -> void:
	_leaving = true
	GameState.field_region_chosen = false
	var gained: Dictionary = _run.end_night_map(_night)
	GameState.night_map = null
	GameState.clear_suspend()
	var parts: PackedStringArray = []
	for key: String in gained:
		if key != "exp":
			parts.append("%s %d" % [_night._item_name(key), gained[key]])
	_add_log("귀환! 오늘 얻은 것: %s" % (", ".join(parts) if not parts.is_empty() else "없음"))
	_refresh()
	await get_tree().create_timer(1.0).timeout
	get_tree().change_scene_to_file(REWARD_SCENE)


func _show_game_over() -> void:
	_clear_pin_box()
	var head := Label.new()
	head.text = "영주님이 햇빛에 재가 되었습니다."
	_pin_box.add_child(head)
	var again := Button.new()
	again.text = "마지막 새벽으로"
	again.pressed.connect(func() -> void:
		if GameState.load_last_dawn():
			get_tree().change_scene_to_file(GameState.run_scene()))
	_pin_box.add_child(again)
	var menu := Button.new()
	menu.text = "메뉴로"
	menu.pressed.connect(func() -> void: get_tree().change_scene_to_file(MENU_SCENE))
	_pin_box.add_child(menu)


# ── 핀 창 (오른쪽) ─────────────────────────────────────

func _show_pin() -> void:
	_clear_pin_box()
	var options: Array[Dictionary] = _night.pin_options()
	if options.is_empty():
		var idle := Label.new()
		idle.text = "%s\n갈 곳을 지도에서 누르세요.\n\n%s" % [_night.map.site(_night.site).name, _legend()]
		idle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_pin_box.add_child(idle)
		return
	var head := Label.new()
	head.name = "PinTitle"
	head.text = _night.pin_title()
	head.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	head.add_theme_font_size_override("font_size", 15)
	_pin_box.add_child(head)
	for option in options:
		var button := Button.new()
		button.name = "Pin_" + String(option.id).replace(":", "_")
		button.text = option.label if option.enabled else "%s (%s)" % [option.label, option.reason]
		button.disabled = not option.enabled
		button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		button.focus_mode = Control.FOCUS_NONE
		button.pressed.connect(_act.bind(String(option.id)))
		_pin_box.add_child(button)


## 범례 (C-053): 핀 5묶음 아이콘 · 🌅 · 주황 점선
static func _legend() -> String:
	var lines: PackedStringArray = ["범례"]
	for g: String in NightMapLogic.GROUP_ICONS:
		lines.append("%s %s" % [NightMapLogic.GROUP_ICONS[g], NightMapLogic.GROUP_NAMES[g]])
	lines.append("🌅 오늘 밤엔 너무 멂 · 주황 점선 = 해 뜨기 전 돌아올 수 있는 끝 · M 전체 지도")
	return "\n".join(lines)


func _clear_pin_box() -> void:
	for child in _pin_box.get_children():
		_pin_box.remove_child(child)
		child.queue_free()


# ── 그리기 ────────────────────────────────────────────

func _site_pos(site_id: String) -> Vector2:
	var p: Vector2 = _night.map.site(site_id).get("pos", Vector2(0.5, 0.5))
	return MAP_RECT.position + p * MAP_RECT.size


func _site_at(pos: Vector2) -> String:
	for s in _night.map.sites:
		if _site_pos(s.id).distance_to(pos) <= SITE_RADIUS + 6.0:
			return s.id
	return ""


func _draw() -> void:
	if _night == null:
		return
	for tier in 3:  # 지대 띠 (아래 1지대 → 위 3지대)
		var band: Rect2 = Rect2(MAP_RECT.position + Vector2(0, MAP_RECT.size.y * (2 - tier) / 3.0), Vector2(MAP_RECT.size.x, MAP_RECT.size.y / 3.0))
		draw_rect(band, TIER_TINT[tier])
		draw_string(ThemeDB.fallback_font, band.position + Vector2(MAP_RECT.size.x - 54, 14), "%d지대" % (tier + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(1, 1, 1, 0.25))
	if _night.is_warning():  # 04:00부터 지도 가장자리가 붉어짐 (field.md 2장)
		draw_rect(MAP_RECT, Color(0.8, 0.15, 0.1, 0.8 if _night.is_dawn() else 0.5), false, 6.0)
	draw_string(ThemeDB.fallback_font, MAP_RECT.position + Vector2(8, 20), _night.map.display_name, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(1, 1, 1, 0.5))
	_draw_range()
	for road in _night.map.roads:
		if not (_shown(road.a) and _shown(road.b)):
			continue
		var a: Vector2 = _site_pos(road.a)
		var b: Vector2 = _site_pos(road.b)
		var bat: bool = bool(road.get("bat", false))
		var open: bool = _night.road_open(road, bat)
		var color := Color(0.55, 0.5, 0.4) if open else Color(0.3, 0.3, 0.3)
		if bat:
			color = Color(0.7, 0.55, 0.95, 0.9 if _night.bat_next else 0.45)
			draw_dashed_line(a, b, color, 2.0, 8.0)
		else:
			draw_line(a, b, color, 3.0 if open else 2.0)
		if String(road.get("block", "")) == "volk" and not open:
			var mid: Vector2 = (a + b) / 2.0
			draw_line(mid + Vector2(-6, -6), mid + Vector2(6, 6), Color(0.8, 0.3, 0.3), 2.0)
			draw_line(mid + Vector2(-6, 6), mid + Vector2(6, -6), Color(0.8, 0.3, 0.3), 2.0)
		var minutes_text: String = NightMapLogic.duration_text(int(road.minutes))
		draw_string(ThemeDB.fallback_font, (a + b) / 2.0 + Vector2(4, -4), minutes_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(1, 1, 1, 0.45))
	for s in _night.map.sites:
		if _shown(String(s.id)):
			_draw_site(s)
		elif _full_map and _night.site_open(String(s.id)):
			draw_circle(_site_pos(String(s.id)), 5.0, Color(0, 0, 0, 0.9))  # M: 안 가 본 곳은 검정
	_draw_lord()


## 이 자리를 그리나: 보이는 자리 (M이면 가 본 곳 · 보이는 곳 모두)
func _shown(site_id: String) -> bool:
	return _night.site_visible(site_id)


## 범위 원 (C-053): 출전 위치를 가운데로, 해 뜨기 전 돌아올 수 있는 가장 먼 보이는 자리까지 주황 점선
func _draw_range() -> void:
	if _night.returned:
		return
	var center: Vector2 = _site_pos(_night.home_site)
	var radius: float = 0.0
	for s in _night.map.sites:
		var id: String = String(s.id)
		if _night.site_visible(id) and (id == _night.site or _night.reachable(id)):
			radius = maxf(radius, center.distance_to(_site_pos(id)))
	if radius <= 1.0:
		return
	var steps: int = 64
	for i in steps:
		if i % 2 == 1:
			continue
		var a0: float = TAU * i / steps
		var a1: float = TAU * (i + 1) / steps
		draw_line(center + Vector2(cos(a0), sin(a0)) * (radius + 16.0), center + Vector2(cos(a1), sin(a1)) * (radius + 16.0), Color(1.0, 0.6, 0.2, 0.7), 2.0)


func _draw_site(s: Dictionary) -> void:
	var pos: Vector2 = _site_pos(s.id)
	var open: bool = _night.site_open(s.id)
	var role: String = String(s.get("role", ""))
	var ring: Color = Color(1, 1, 1, 0.9) if s.id == _hover else Color(1, 1, 1, 0.25)
	if s.id == _selected:
		ring = Color(1.0, 0.85, 0.3)
	if role == "castle":
		draw_rect(Rect2(pos - Vector2(13, 13), Vector2(26, 26)), Color(0.5, 0.3, 0.75))
	elif role == "outpost":
		var taken: bool = _night.outpost_taken(String(s.id))
		draw_rect(Rect2(pos - Vector2(10, 10), Vector2(20, 20)), Color(0.75, 0.6, 0.95) if taken else Color(0.35, 0.3, 0.45))
		if String(s.id) == _night.home_site and _night.home_site != _night._castle():
			draw_string(ThemeDB.fallback_font, pos + Vector2(-14, -SITE_RADIUS - 2), "출전", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(1.0, 0.85, 0.5))
	else:
		draw_circle(pos, SITE_RADIUS - 8, Color(0.25, 0.25, 0.22) if open else Color(0.12, 0.12, 0.12))
	draw_arc(pos, SITE_RADIUS, 0, TAU, 24, ring, 1.5)
	var label_color := Color(1, 1, 1, 0.75) if open else Color(1, 1, 1, 0.3)
	draw_string(ThemeDB.fallback_font, pos + Vector2(-36, SITE_RADIUS + 12), String(s.name), HORIZONTAL_ALIGNMENT_CENTER, 72, 10, label_color)
	if String(s.id) != _night.site and not _night.returned and _night.site_open(String(s.id)) and not _night.reachable(String(s.id)):
		draw_string(ThemeDB.fallback_font, pos + Vector2(SITE_RADIUS - 4, -SITE_RADIUS + 4), "🌅", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(1.0, 0.7, 0.4))
	var pin: Dictionary = _night.pin_at(s.id)
	if pin.is_empty():
		return
	if pin.fog:
		draw_circle(pos, SITE_RADIUS - 2, Color(0.5, 0.5, 0.55, 0.9))
		draw_string(ThemeDB.fallback_font, pos + Vector2(-5, 6), "?", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color.WHITE)
		return
	var group: String = NightMapLogic.PIN_GROUPS.get(pin.kind, "mystery")
	draw_circle(pos, SITE_RADIUS - 2, GROUP_COLORS.get(group, Color.GRAY))
	draw_string(ThemeDB.fallback_font, pos + Vector2(-7, 5), NightMapLogic.GROUP_ICONS.get(group, "?"), HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color.BLACK)
	if _night.is_battle_pin(pin):
		var skulls: int = _night.danger(pin)
		draw_string(ThemeDB.fallback_font, pos + Vector2(-20, -SITE_RADIUS - 4), "☠".repeat(skulls) if skulls > 0 else "약함", HORIZONTAL_ALIGNMENT_CENTER, 40, 12, Color(1, 0.4, 0.4) if skulls > 0 else Color(0.6, 1, 0.6))
	if _night.recruit_points.has(s.id):
		draw_arc(pos, SITE_RADIUS + 5, 0, TAU, 24, Color(0.4, 0.9, 1.0), 2.0)


func _draw_lord() -> void:
	var pos: Vector2 = _site_pos(_night.site)
	if _fly_to != "" and _fly_points.size() >= 2:
		pos = _along(_fly_points, _fly_t)
	var tex: Texture2D = PixelArt.character("lord")
	if tex != null:
		draw_texture_rect(tex, Rect2(pos + Vector2(-12, -40), Vector2(24, 36)), false)
	else:
		draw_rect(Rect2(pos + Vector2(-8, -30), Vector2(16, 16)), Color(0.8, 0.12, 0.25))


## 꺾은선 위 0~1 지점
static func _along(points: PackedVector2Array, t: float) -> Vector2:
	var total: float = 0.0
	for i in points.size() - 1:
		total += points[i].distance_to(points[i + 1])
	var want: float = total * t
	for i in points.size() - 1:
		var seg: float = points[i].distance_to(points[i + 1])
		if want <= seg or i == points.size() - 2:
			return points[i].lerp(points[i + 1], clampf(want / maxf(seg, 0.001), 0.0, 1.0))
		want -= seg
	return points[-1]


# ── HUD ───────────────────────────────────────────────

func _build_ui() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	var bg := ColorRect.new()
	bg.color = Color(0.03, 0.04, 0.06)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bg.show_behind_parent = true
	add_child(bg)
	_info = _label(Vector2(16, 8), 14)
	_clock = _label(Vector2(340, 4), 26)
	_home = _label(Vector2(340, 38), 14)
	_loot = _label(Vector2(840, 8), 13)
	var side := VBoxContainer.new()
	side.position = Vector2(832, 64)
	side.custom_minimum_size = Vector2(304, 0)
	side.add_theme_constant_override("separation", 6)
	add_child(side)
	_pin_box = VBoxContainer.new()
	_pin_box.name = "PinBox"
	_pin_box.custom_minimum_size = Vector2(304, 150)
	_pin_box.add_theme_constant_override("separation", 6)
	side.add_child(_pin_box)
	var sep := HSeparator.new()
	side.add_child(sep)
	_hover_label = Label.new()
	_hover_label.custom_minimum_size = Vector2(304, 0)
	_hover_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_hover_label.add_theme_font_size_override("font_size", 12)
	_hover_label.modulate = Color(1, 1, 1, 0.8)
	_hover_label.text = "자리에 마우스를 올리면 자세히 보여요."
	side.add_child(_hover_label)
	_party = _label(Vector2(832, 440), 12)
	var bar := HBoxContainer.new()
	bar.name = "Abilities"
	bar.position = Vector2(16, 532)
	bar.add_theme_constant_override("separation", 8)
	add_child(bar)
	_dark_button = _button(bar, "Dark", func() -> void:
		_night.use_dark()
		_after_action())
	_bat_button = _button(bar, "Bat", func() -> void: _night.use_bat())
	_scent_button = _button(bar, "Scent", func() -> void:
		_night.use_scent()
		_after_action())
	_home_button = _button(bar, "Home", _go_home)
	_camp_button = _button(bar, "Camp", func() -> void:  # 오스릭 야영 (C-053)
		_night.camp()
		_after_action())
	_camp_button.text = "오스릭 야영 (+1시간)"
	_fake_button = _button(bar, "FakeHunt", func() -> void:  # 가짜 뱀파이어 사냥 (C-057)
		if _night.fake_hunt():
			_add_log("시체를 꾸몄다. 내일 마을에 「뱀파이어를 잡았다」는 소문이 돌 것이다.")
		_after_action())
	_fake_button.text = "시체를 꾸민다 (+1시간)"
	_fake_button.tooltip_text = "가짜 뱀파이어 사냥: 내일 새벽 의심 −20 (수배면 −10). 밤 1번 · 7일에 2번"
	_log = RichTextLabel.new()
	_log.bbcode_enabled = true
	_log.scroll_following = true
	_log.position = Vector2(16, 574)
	_log.size = Vector2(800, 70)
	_log.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_log.add_theme_font_size_override("normal_font_size", 13)
	add_child(_log)


## [귀환] → 확인 창 (C-071 ⑧): 도착 시각 · 안 간 곳
func _go_home() -> void:
	if _fly_to != "" or _night.returned or _night.is_waiting_battle() or ConfirmBox.is_open():
		return
	var notes: Array[String] = ["도착 %s · 남은 밤은 빨리 감습니다" % _night.clock_text(_night.minutes + _night.home_minutes())]
	var left: int = _night.pins.values().filter(func(p: Variant) -> bool: return p is Dictionary and not bool(p.get("done", false)) and String(p.get("kind", "")) != "castle").size()
	if left > 0:
		notes.append("안 간 곳 %d곳" % left)
	ConfirmBox.ask("오늘 밤 사냥을 끝내고 성으로 돌아가시겠습니까?", notes, _go_home_now)


func _go_home_now() -> void:
	if _fly_to != "" or _night.returned or _night.is_waiting_battle():
		return
	_night.bat_next = false
	if _night.site == _night.home_site:  # 출전 위치에 서 있으면 바로
		_night.go_home()
		_after_action()
		return
	_fly(_night.home_site)


func _label(pos: Vector2, font_size: int) -> Label:
	var label := Label.new()
	label.position = pos
	label.add_theme_font_size_override("font_size", font_size)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(label)
	return label


func _button(parent: Node, node_name: String, on_press: Callable) -> Button:
	var button := Button.new()
	button.name = node_name
	button.custom_minimum_size = Vector2(150, 34)
	button.focus_mode = Control.FOCUS_NONE
	button.pressed.connect(on_press)
	parent.add_child(button)
	return button


func _refresh() -> void:
	if _night == null or _clock == null:
		return
	_clock.text = _night.clock_text()
	_clock.add_theme_color_override("font_color", Color(1.0, 0.35, 0.3) if _night.is_warning() else Color.WHITE)
	var home: int = _night.home_minutes()
	var late: bool = _night.home_late()
	_home.text = "%s까지 %s → %s 도착%s" % ["성" if _night.home_site == _night._castle() else "출전 초소", NightMapLogic.duration_text(home), _night.clock_text(_night.minutes + home), "  (해가 뜬다!)" if late else ""]
	_home.add_theme_color_override("font_color", Color(1.0, 0.3, 0.3) if late else Color(0.8, 0.9, 1.0))
	_info.text = "%d일 밤 · %s%s · 영지 피 %d" % [_night.day, _night.map.display_name, {"full": " · 보름", "new": " · 그믐"}.get(_night.moon, ""), _night.blood_left()]
	var parts: PackedStringArray = []
	for key: String in _night.loot:
		if key != "exp" and int(_night.loot[key]) != 0:
			parts.append("%s %d" % [_night._item_name(key), _night.loot[key]])
	if _night.suspicion > 0:
		parts.append("내일 의심 +%d" % _night.suspicion)
	_loot.text = "오늘 얻은 것: " + (" · ".join(parts) if not parts.is_empty() else "—")
	var lines: PackedStringArray = []
	for unit in _run.tonight_party():
		var data: UnitData = unit.at_level(_run.levels.get(unit.id, 1))
		var status: String = "부상" if _run.injured.has(unit.id) else "HP %d/%d" % [_run.carried_hp(data), data.max_hp]
		var tired: String = "" if unit.is_lord else "  피로 %d" % _run.fatigue.get(unit.id, 0)
		lines.append("%s Lv%d  %s%s" % [data.display_name, data.level, status, tired])
	_party.text = "\n".join(lines)
	_dark_button.text = "1 어둠 걸음 피%d (%d)%s" % [_night.rules.dark_blood, _night.dark_left, " ✓" if _night.dark_ready else ""]
	_dark_button.disabled = (_night.dark_left <= 0 or _night.blood_left() < _night.rules.dark_blood) and not _night.dark_ready
	_bat_button.text = "2 박쥐 변신 피%d (%d)%s" % [_night.rules.bat_blood, _night.bat_left, " ✓" if _night.bat_next else ""]
	_bat_button.disabled = (_night.bat_left <= 0 or _night.blood_left() < _night.rules.bat_blood) and not _night.bat_next
	_scent_button.text = "3 피 냄새 피%d (%d)" % [_night.rules.scent_blood, _night.scent_left]
	_scent_button.disabled = _night.scent_left <= 0 or _night.blood_left() < _night.rules.scent_blood
	_camp_button.visible = _night.in_party(NightMapLogic.OSRIC)
	_camp_button.disabled = not _night.can_camp()
	_home_button.text = "귀환 (%s)" % NightMapLogic.duration_text(home)
	_fake_button.visible = _night.fake_hunt_site != "" and not _night.fake_hunt_done
	var now: int = (_night.start_clock + _night.minutes) % (24 * 60)
	if now >= 5 * 60 and now < 12 * 60 and not _night.returned:  # 처음 05:00 (C-061)
		GameState.first("first_dawn", "Home")
	queue_redraw()


func _add_log(text: String) -> void:
	if _log != null and text != "":
		_log.append_text(text + "\n")
