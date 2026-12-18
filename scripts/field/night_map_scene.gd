extends Control
## 밤 지도 화면 (C-049, field-play.md 11장 · screens.md ②). 규칙은 NightMapLogic에 맡기고, 여기서는 그리기 · 입력 · 화면 전환만.
## 웹으로 치면 상태 스토어(NightMapLogic)를 읽어 그리는 컴포넌트. 이웃 자리를 누르면 → 1.5초 날아가는 연출 → move_to() → 도착하면 바로 그 자리 일.
## C-085 방사형: 성이 가운데, 가지 4개 · 고리 4개. 지도는 지금 자리를 가운데로 조금 확대해 보여 주고, M = 전체 지도.
##
## 조작 (controls.md 1장): 이웃 자리 클릭 = 한 칸 이동 (이웃이 아니면 못 가는 이유만). 오른쪽 클릭 = 살펴보기 (정보 + 「여기로 이동」 · 핀치의 뇌물).
## R 귀환 · M 전체 지도. 마우스만으로도 전부 (오른쪽 창 · 아래 버튼)
## 늘 떠 있는 것 (C-116): 위 가운데 시계 알약 · 아래 [귀환] · 구석 기록 ≡. 왼쪽 위 작은 줄 · 「📜 n」 · 핀 창 · 한 줄 알림은 있을 때만

const BATTLE_SCENE: String = "res://scenes/battle/battle.tscn"
const REWARD_SCENE: String = "res://scenes/ui/reward.tscn"
const MENU_SCENE: String = "res://scenes/battle/battle_select.tscn"

## 지도 그림 자리 (화면 픽셀): 화면 전체. 알약 · 버튼 · 핀 창은 그 위에 뜸 (C-116)
const MAP_RECT: Rect2 = Rect2(0, 0, 1152, 648)
const SITE_RADIUS: float = 13.0
## 평소 지도 확대 (지금 자리를 가운데로). M = 전체 지도 (1배)
const ZOOM: float = 1.45
## 가지 색 (서 · 동 · 남 · 북) · 고리 띠 색 (1 → 4) · 곁길 (그림 art/preview/night-map-radial.svg)
const BRANCH_COLORS: Dictionary = {"west": Color("4caf50"), "east": Color("e0a030"), "south": Color("a8c8b4"), "north": Color("8fa8c8")}
## 방향마다 바탕 (C-097): 서 짙은 초록 + 보라 안개 · 동 누런 밀밭 · 남 회색 묘비 + 창백한 녹색 빛 · 북 회청 바위 + 주황 횃불
const BRANCH_TINTS: Dictionary = {"west": Color(0.1, 0.24, 0.12, 0.55), "east": Color(0.36, 0.3, 0.1, 0.4),
	"south": Color(0.26, 0.3, 0.28, 0.45), "north": Color(0.2, 0.26, 0.36, 0.5)}
const BRANCH_ANGLES: Dictionary = {"west": 180.0, "east": 0.0, "south": 270.0, "north": 90.0}
const RING_COLORS: Array[Color] = [Color("1f2a22"), Color("232233"), Color("2a2030"), Color("301c22")]
const SIDE_ROAD_COLOR: Color = Color(0.73, 0.73, 0.73)
## 고른 길 (마우스를 댄 이웃 · 가는 중인 길)만 금색 (C-116)
const PICK_ROAD_COLOR: Color = Color(1.0, 0.85, 0.3)
## 핀 아이콘 5묶음 색 (C-053): ⚔ 사냥 · ☠ 강적 · 👤 사람 · ✦ 쉼터 · ? 수수께끼 · ♛ 보스
const GROUP_COLORS: Dictionary = {"hunt": Color(0.85, 0.55, 0.3), "elite": Color(0.75, 0.3, 0.85), "people": Color(0.95, 0.4, 0.4),
	"rest": Color(0.4, 0.85, 0.5), "mystery": Color(0.45, 0.7, 0.95), "boss": Color(0.95, 0.15, 0.2)}

var _run: RunState
var _night: NightMapLogic
var _leaving: bool = false
## 날아가는 연출: 지나갈 점들 (화면 좌표) · 0~1 · 도착할 자리 · 귀환인가 (가장 빠른 길로 한 번에) · 도착해서 할 일 ("bribe" = 핀치의 뇌물)
var _fly_points: PackedVector2Array = []
var _fly_t: float = 0.0
var _fly_to: String = ""
var _fly_home: bool = false
var _fly_plan: String = ""
var _hover: String = ""
## 오른쪽 클릭으로 살펴보는 자리
var _selected: String = ""
var _sun_applied: int = 0
## M = 전체 지도 (드러난 자리만 한눈에, 확대 없이)
var _full_map: bool = false
var _camp_button: Button
var _waystone_button: Button
var _map_view: MapView

## 위 가운데 알약: 시계 + 「성까지 n → 도착 시각」
var _pill: PanelContainer
var _clock: Label
var _home: Label
## 왼쪽 위 작은 줄: 날 · 달 · 피 · 짐 · 👁 (자세한 건 툴팁)
var _info: Label
## 받은 의뢰 (C-114): 오른쪽 위 「📜 n」 버튼 → 누르면 한 줄씩 펼침
var _quest_button: Button
var _quest_panel: PanelContainer
var _quests: Label
## 핀 창: 핀을 누르거나 도착했을 때만
var _pin_panel: PanelContainer
var _pin_box: VBoxContainer
## 기록: 구석 ≡ 버튼 → 누르면 펼침. 새 줄은 아래 가운데 한 줄 알림으로 잠깐
var _log_button: Button
var _log_panel: PanelContainer
var _log: RichTextLabel
var _toast: Label
var _toast_tween: Tween
var _bar: HBoxContainer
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
	_night.cart_opened.connect(_open_cart)  # 어둠의 상인 (C-099)
	_night.village_opened.connect(_open_village)  # 종족 마을 (C-112 ⑤)
	_night.battle_requested.connect(_on_battle_requested)
	_night.recruited.connect(func(unit_id: String) -> void:
		_run.recruit(unit_id)
		_night.party_ids = _run.tonight_party_ids()
		_night.party_level = _run.party_level())
	_night.changed.connect(_refresh)
	_build_ui()
	if fresh:
		_add_log("%d일 밤 · %s%s. 시계는 움직이거나 행동할 때만 흐릅니다." % [_night.day, _night.map.display_name, {"full": " · 보름", "new": " · 그믐"}.get(_night.moon, "")])
		if _night.start_note != "":  # 불안정한 포탈 빗나감 (C-112 ④)
			_add_log(_night.start_note)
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
	# 처음 안내 (C-061): 첫 밤 지도
	GameState.first("first_night_map", _nearest_pin_rect)


## 지금 자리에서 가장 가까운 열린 핀 (처음 안내 고리)
func _nearest_pin_rect() -> Rect2:
	if not is_instance_valid(self) or _night == null:
		return Rect2()
	var best: String = ""
	var best_m: int = 1 << 30
	for id in _night.movable_neighbors():
		if _night.pin_at(id).is_empty():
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
	if pin.is_empty():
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
	_redraw()
	if _fly_t >= 1.0:
		var to: String = _fly_to
		var home: bool = _fly_home
		var plan: String = _fly_plan
		_fly_to = ""
		_fly_home = false
		_fly_plan = ""
		_fly_points.clear()
		if home:
			_night.go_home()
		else:
			_night.move_to(to, plan)
		_after_action()


func _unhandled_input(event: InputEvent) -> void:
	if _night == null or _leaving or _fly_to != "":
		return
	if event.is_action_pressed("map_return"):
		_go_home()
	elif event.is_action_pressed("open_map"):
		_full_map = not _full_map
		_redraw()


func _gui_input(event: InputEvent) -> void:
	if _night == null or _leaving:
		return
	if event is InputEventMouseMotion:
		var at: String = _site_at((event as InputEventMouseMotion).position)
		if at != "" and not _night.site_visible(at):
			at = ""
		if at != _hover:
			_hover = at
			if at != "" and _night.can_move(at):
				_first_pin(at)
			_redraw()
	elif event is InputEventMouseButton and (event as InputEventMouseButton).pressed:
		var at: String = _site_at((event as InputEventMouseButton).position)
		if at == "" or not _night.site_visible(at):
			if _selected != "" and _fly_to == "":  # 빈 곳을 누르면 살펴보던 창을 닫음
				_selected = ""
				_show_pin()
				_redraw()
			return
		if event.is_action_pressed("map_pin_info"):
			_select(at)
		elif event.is_action_pressed("move_click"):
			_click_site(at)


# ── 행동 ──────────────────────────────────────────────

## 자리 클릭 (C-085): 지금 자리면 핀 창, 갈 수 있는 이웃이면 바로 한 칸 이동, 아니면 못 가는 이유
func _click_site(at: String) -> void:
	if _fly_to != "" or _night.returned or _night.is_waiting_battle():
		return
	if at == _night.site:
		_selected = ""
		_show_pin()
		return
	if _night.can_move(at):
		_fly(at)
		return
	_add_log("%s: %s" % [String(_night.map.site(at).name), _night.move_block_reason(at)])
	_select(at)


## 살펴보기 (오른쪽 클릭): 오른쪽 창에 그 자리 정보와 「여기로 이동 (n분)」 · 핀치의 뇌물
func _select(at: String) -> void:
	if _fly_to != "" or _night.returned or _night.is_waiting_battle():
		return
	_selected = at
	_first_pin(at)
	_clear_pin_box()
	_pin_panel.visible = true
	var head := Label.new()
	head.text = _night.pin_tooltip(at)
	head.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_pin_box.add_child(head)
	if at == _night.site:
		return
	var go := Button.new()
	go.name = "MoveHere"
	go.focus_mode = Control.FOCUS_NONE
	var m: int = _night.step_minutes(at) if _night.step_minutes(at) >= 0 else _night.two_step_minutes(at)  # 마차 두 칸 (C-112 ③)
	if _night.can_move(at):
		go.text = "여기로 이동 (%s → %s 도착)" % [NightMapLogic.duration_text(m), _night.clock_text(_night.minutes + m)]
		go.pressed.connect(_fly.bind(at))
	else:
		go.text = "갈 수 없음 (%s)" % _night.move_block_reason(at)
		go.disabled = true
	_pin_box.add_child(go)
	var pin: Dictionary = _night.pin_at(at)
	if _night.can_move(at) and _night.in_party(NightMapLogic.FINCH) and String(pin.get("kind", "")) in ["convoy", "caravan", "outpost", "depot"] and int(pin.get("index", 0)) == 0:
		var bribe := Button.new()  # 핀치 뇌물 (C-053): 도착하면 싸우지 않고 경비 통과
		bribe.name = "MoveBribe"
		bribe.focus_mode = Control.FOCUS_NONE
		bribe.text = "핀치의 뇌물로 지나가기 (금화 %d)" % _night.rules.bribe_gold
		if _night.can_bribe(pin):
			bribe.pressed.connect(_fly.bind(at, "bribe"))
		else:
			bribe.text += " — 오늘 밤 모은 금화가 모자람"
			bribe.disabled = true
		_pin_box.add_child(bribe)
	_redraw()


## 이웃 자리로 1.5초 날아가는 연출 → 도착하면 move_to (plan "bribe" = 핀치의 뇌물로 통과)
func _fly(at: String, plan: String = "") -> void:
	if _fly_to != "" or not _night.can_move(at):
		return
	_selected = ""
	_clear_pin_box()
	var mid: String = _night.two_step_mid(at) if _night.step_minutes(at) < 0 else ""  # 마차: 가운데 칸을 지나 (C-112 ③)
	_fly_points = PackedVector2Array([_site_pos(_night.site), _site_pos(at)]) if mid == "" else PackedVector2Array([_site_pos(_night.site), _site_pos(mid), _site_pos(at)])
	_fly_t = 0.0
	_fly_to = at
	_fly_plan = plan


## 귀환: 가장 빠른 길을 따라 날아가는 연출 → go_home
func _fly_back() -> void:
	if _fly_to != "":
		return
	var path: Array = _night.route(_night.site, _night.home_site).path
	if path.is_empty():
		return
	_selected = ""
	_clear_pin_box()
	_fly_points = PackedVector2Array()
	for s in path:
		_fly_points.append(_site_pos(String(s)))
	_fly_t = 0.0
	_fly_to = _night.home_site
	_fly_home = true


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


## 어둠의 상인 「검은 마차」 (C-099): 상점 화면을 어두운 색 · 사기만으로. 산 장비는 런 가방으로, 사람 · 노예는 새벽에
var _cart_screen: ShopScreen


func _open_cart() -> void:
	if is_instance_valid(_cart_screen) or _run.territory == null:
		return
	var layer := CanvasLayer.new()
	layer.layer = 30
	add_child(layer)
	_cart_screen = ShopScreen.new()
	_cart_screen.setup(_run.territory, "buy", _run.territory.dark_merchant)
	_cart_screen.traded.connect(func() -> void: _run.collect_bought_gear())
	_cart_screen.closed.connect(func() -> void:
		layer.queue_free()
		_refresh())
	layer.add_child(_cart_screen)


## 종족 마을 (C-112 ⑤): 마을 지도를 덮어 띄움. 나가면 밤 지도 그 자리로 (중단 저장)
var _village_screen: VillageScreen


func _open_village(site_id: String) -> void:
	var data: VillageData = _night.village_data(site_id)
	if data == null or is_instance_valid(_village_screen):
		return
	var layer := CanvasLayer.new()
	layer.layer = 30
	add_child(layer)
	_village_screen = VillageScreen.new()
	_village_screen.setup(_night, data)
	_village_screen.closed.connect(func() -> void:
		layer.queue_free()
		_after_action())
	layer.add_child(_village_screen)

func _on_battle_requested(request: Dictionary) -> void:
	_leaving = true  # 전투 직전엔 저장하지 않음 (전투가 끝나면 전투 화면이 저장)
	GameState.field_encounter = _run.make_field_encounter(request.enemies, request.enemy_level, request.initiative)
	GameState.field_encounter.gold_mult = float(request.get("gold_mult", 1.0))  # 방향 규칙 (C-097)
	GameState.field_encounter.blood_mult = float(request.get("blood_mult", 1.0))
	GameState.field_encounter.back_bite_chance = float(request.get("back_bite", 0.0))  # 1~3일 늑대 뒷줄 (C-098)
	GameState.field_encounter.back_bite_enemies = String(request.get("back_bite_enemies", "")).split("|", false)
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
	_pin_panel.visible = true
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
	if options.is_empty():  # 할 일이 없는 자리: 핀 창 없음 (C-116)
		return
	_pin_panel.visible = true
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


## 범례 (기록 창 아래): 핀 아이콘 · 주황 점선
static func _legend() -> String:
	return "⚔ 전투 · ? 이벤트 · ✿ 채집 · ◆ 보물 · ☠ 보스 · 회색 ✓ 끝낸 곳 · 주황 점선 = 해 뜨기 전 돌아올 수 있는 끝 · M 전체 지도"


func _clear_pin_box() -> void:
	_pin_panel.visible = false
	for child in _pin_box.get_children():
		_pin_box.remove_child(child)
		child.queue_free()


# ── 그리기 ────────────────────────────────────────────

## 지도 칸 (MapView)만 다시 그림
func _redraw() -> void:
	if _map_view != null:
		_map_view.queue_redraw()


## 지도 안 좌표 (0~1) → 화면 좌표. 평소엔 지금 자리를 가운데로 ZOOM배, M이면 전체
func _map_to_screen(p: Vector2) -> Vector2:
	var zoom: float = 1.0 if _full_map else ZOOM
	var cam := Vector2(0.5, 0.5)
	if zoom > 1.0:
		var at: Vector2 = _night.map.site(_night.site).get("pos", cam)
		var half: float = 0.5 / zoom
		cam = Vector2(clampf(at.x, half, 1.0 - half), clampf(at.y, half, 1.0 - half))
	return MAP_RECT.get_center() + (p - cam) * MAP_RECT.size * zoom


func _site_pos(site_id: String) -> Vector2:
	return _map_to_screen(_night.map.site(site_id).get("pos", Vector2(0.5, 0.5)))


func _site_at(pos: Vector2) -> String:
	if not MAP_RECT.has_point(pos):
		return ""
	for s in _night.map.sites:
		if _site_pos(s.id).distance_to(pos) <= SITE_RADIUS + 6.0:
			return s.id
	return ""


## 지도 칸: 잘려서 그려지는 자식 컨트롤 (clip_contents). 그리기는 장면이 c.draw_*로 (좌표는 장면 기준)
class MapView extends Control:
	var scene: Node

	func _draw() -> void:
		draw_set_transform(-position)
		scene._draw_map(self)


func _draw() -> void:
	pass


func _draw_map(c: Control) -> void:
	if _night == null:
		return
	c.draw_rect(MAP_RECT, Color(0.08, 0.07, 0.1))
	for i in range(3, -1, -1):  # 고리 띠 (바깥부터)
		c.draw_colored_polygon(_ellipse(NightMapData.BAND_RX[i], NightMapData.BAND_RY[i]), RING_COLORS[i])
	_draw_faces(c)
	for i in 4:
		var line: PackedVector2Array = _ellipse(NightMapData.BAND_RX[i], NightMapData.BAND_RY[i])
		line.append(line[0])
		c.draw_polyline(line, Color(1, 1, 1, 0.08), 1.0)
	for b: String in NightMapData.BRANCHES:  # 방향 이름: 가장자리에 흐리게 (C-116)
		var deg: float = {"west": 180.0, "east": 0.0, "south": 270.0, "north": 90.0}[b]
		var at: Vector2 = _map_to_screen(Vector2(0.5, 0.5) + Vector2(cos(deg_to_rad(deg)) * NightMapData.BAND_RX[3] / NightMapData.SPAN.x, -sin(deg_to_rad(deg)) * NightMapData.BAND_RY[3] / NightMapData.SPAN.y) * 0.97)
		c.draw_string(ThemeDB.fallback_font, at - Vector2(60, -4), String(NightMapData.BRANCHES[b]), HORIZONTAL_ALIGNMENT_CENTER, 120, 11, Color(BRANCH_COLORS[b], 0.3))
	if _night.is_warning():  # 04:00부터 지도 가장자리가 붉어짐 (field.md 2장)
		c.draw_rect(MAP_RECT, Color(0.8, 0.15, 0.1, 0.8 if _night.is_dawn() else 0.5), false, 6.0)
	var rule_branch: String = rule_branch()
	if rule_branch != "":  # 방향 규칙 한 줄 (C-097): 마우스를 올린 자리, 아니면 지금 자리의 방향. 왼쪽 위 작은 줄 아래
		c.draw_string(ThemeDB.fallback_font, MAP_RECT.position + Vector2(16, 48), "%s · %s" % [NightMapData.BRANCHES[rule_branch], NightMapData.BRANCH_RULES[rule_branch]], HORIZONTAL_ALIGNMENT_LEFT, 420, 11, Color(BRANCH_COLORS[rule_branch].lightened(0.3), 0.7))
	if _night.alarm > 0 or rule_branch == "north":  # 북 경보 종 (C-097)
		var bell: String = "🔔 경보 %d/%d" % [_night.alarm, _night.rules.alarm_max]
		c.draw_string(ThemeDB.fallback_font, MAP_RECT.position + Vector2(16, 66), bell, HORIZONTAL_ALIGNMENT_LEFT, 160, 12, Color(1.0, 0.55, 0.25) if _night.alarm >= _night.rules.alarm_max else Color(1.0, 0.85, 0.5, 0.9))
	if _full_map:
		c.draw_string(ThemeDB.fallback_font, MAP_RECT.position + Vector2(16, MAP_RECT.size.y - 16), "전체 지도 · M", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(1, 1, 1, 0.5))
	_draw_range(c)
	var near: Array[String] = []
	if _fly_to == "" and not _night.returned:
		near = _night.movable_neighbors()
		near.append_array(_night.wagon_targets())  # 마차 두 칸도 밝게 (C-112 ③)
	var picked: Array[String] = _picked_path(near)
	for road in _night.map.roads:
		if not (_shown(road.a) and _shown(road.b)):
			continue
		var a: Vector2 = _site_pos(road.a)
		var b: Vector2 = _site_pos(road.b)
		var open: bool = _night.road_open(road)
		var mine: bool = (road.a == _night.site and near.has(road.b)) or (road.b == _night.site and near.has(road.a))
		var gold: bool = open and _on_path(picked, String(road.a), String(road.b))
		if gold:  # 고른 길만 금색 (C-116)
			c.draw_line(a, b, PICK_ROAD_COLOR, 4.0)
		elif bool(road.get("side", false)):  # 곁길: 아주 흐리게
			c.draw_dashed_line(a, b, Color(SIDE_ROAD_COLOR, 0.3 if mine else 0.16), 1.5, 6.0)
		else:
			var far: String = road.b if String(road.a) == _night._castle() else road.a
			var color: Color = BRANCH_COLORS.get(_night.site_branch(far), Color(0.55, 0.5, 0.4))
			var sa: Dictionary = _night.map.site(road.a)
			var sb: Dictionary = _night.map.site(road.b)
			if sa.has("depth") and sb.has("depth") or (sa.has("depth") or sb.has("depth")) and int(road.minutes) <= 30:  # 지하 계단 (C-097): 아주 흐리게
				c.draw_dashed_line(a, b, Color(color, 0.4 if mine else 0.2), 2.0, 4.0)
			else:
				var highway: bool = bool(sb.get("road", false)) and (bool(sa.get("road", false)) or String(sa.get("role", "")) == "castle") \
					or bool(sa.get("road", false)) and String(sb.get("role", "")) == "castle"  # 동 큰길 (C-097): 굵게
				var width: float = (3.0 if mine else 2.0) + (2.0 if highway else 0.0)
				c.draw_line(a, b, Color(color, 0.8 if mine else 0.4) if open else Color(0.3, 0.3, 0.3, 0.6), width)
		if String(road.get("block", "")) == "volk" and not open:
			var mid: Vector2 = (a + b) / 2.0
			c.draw_line(mid + Vector2(-6, -6), mid + Vector2(6, 6), Color(0.8, 0.3, 0.3), 2.0)
			c.draw_line(mid + Vector2(-6, 6), mid + Vector2(6, -6), Color(0.8, 0.3, 0.3), 2.0)
	for s in _night.map.sites:
		if _shown(String(s.id)):
			_draw_site(c, s, near)
	_draw_lord(c)
	_draw_hover_box(c)


## 금색으로 그릴 길 (자리 차례): 가는 중이면 그 길, 아니면 마우스를 댄 (없으면 살펴보는) 갈 수 있는 자리까지
func _picked_path(near: Array[String]) -> Array[String]:
	var path: Array[String] = []
	if _fly_to != "":
		if _fly_home:
			path.assign(_night.route(_night.site, _night.home_site).path)
			return path
		return _path_to(_fly_to)
	for at: String in [_hover, _selected]:
		if at != "" and near.has(at):
			return _path_to(at)
	return path


## 지금 자리 → 그 자리 (마차 두 칸이면 가운데 칸을 지나)
func _path_to(at: String) -> Array[String]:
	var mid: String = _night.two_step_mid(at) if _night.step_minutes(at) < 0 else ""
	var path: Array[String] = [_night.site, at]
	if mid != "":
		path.insert(1, mid)
	return path


static func _on_path(path: Array[String], a: String, b: String) -> bool:
	for i in path.size() - 1:
		if (path[i] == a and path[i + 1] == b) or (path[i] == b and path[i + 1] == a):
			return true
	return false


## 마우스를 댄 자리 옆 작은 상자 (C-116): 「이름 · 종류」 · 「n분 → 도착 시각」
func _draw_hover_box(c: Control) -> void:
	if _hover == "" or _fly_to != "" or _night.returned:
		return
	var lines: PackedStringArray = _night.hover_lines(_hover)
	if lines.is_empty():
		return
	var font: Font = ThemeDB.fallback_font
	var width: float = 0.0
	for line in lines:
		width = maxf(width, font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x)
	var box := Vector2(width + 16.0, lines.size() * 16.0 + 10.0)
	var pos: Vector2 = _site_pos(_hover) + Vector2(SITE_RADIUS + 8.0, -box.y / 2.0)
	if pos.x + box.x > MAP_RECT.end.x - 8.0:  # 오른쪽에 자리가 없으면 왼쪽
		pos.x = _site_pos(_hover).x - SITE_RADIUS - 8.0 - box.x
	pos.y = clampf(pos.y, MAP_RECT.position.y + 8.0, MAP_RECT.end.y - box.y - 8.0)
	c.draw_rect(Rect2(pos, box), Color(0.05, 0.05, 0.08, 0.92))
	c.draw_rect(Rect2(pos, box), Color(1.0, 0.85, 0.5, 0.5), false, 1.0)
	for i in lines.size():
		c.draw_string(font, pos + Vector2(8, 17 + i * 16), lines[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(1, 1, 1, 0.95) if i == 0 else Color(0.8, 0.9, 1.0, 0.9))


## 규칙 한 줄을 보여 줄 방향: 마우스를 올린 자리, 아니면 지금 자리 (성이면 없음)
func rule_branch() -> String:
	if _hover != "" and _night.site_branch(_hover) != "":
		return _night.site_branch(_hover)
	return _night.site_branch(_night.site)


## 방향마다 다른 바탕 (C-097, 도형 단계): 바깥 고리까지 부채꼴 색 + 방향마다 작은 무늬
func _draw_faces(c: Control) -> void:
	for b: String in BRANCH_TINTS:
		var mid: float = BRANCH_ANGLES[b]
		var points := PackedVector2Array([_map_to_screen(Vector2(0.5, 0.5))])
		for i in 25:
			var ang: float = mid - 44.0 + 88.0 * i / 24.0
			points.append(_map_to_screen(_oval_pos(NightMapData.BAND_RX[3], NightMapData.BAND_RY[3], ang)))
		c.draw_colored_polygon(points, BRANCH_TINTS[b])
	for i in 14:  # 무늬: 자리 고리 사이 틈 위 (자리와 안 겹치게), 각도는 고정 무작위
		var gap: Vector2 = DECOR_GAPS[i % DECOR_GAPS.size()]
		var off: float = fmod(i * 37.0, 70.0) - 35.0
		var west: Vector2 = _map_to_screen(_oval_pos(gap.x, gap.y, 180.0 + off))  # 서: 보라 안개
		c.draw_circle(west, 16.0 + fmod(i * 5.0, 10.0), Color(0.45, 0.3, 0.6, 0.12))
		var east: Vector2 = _map_to_screen(_oval_pos(gap.x, gap.y, off))  # 동: 밀밭 줄
		for k in 3:
			c.draw_line(east + Vector2(-9, -5 + k * 5), east + Vector2(9, -7 + k * 5), Color(0.85, 0.7, 0.3, 0.22), 1.5)
		var south: Vector2 = _map_to_screen(_oval_pos(gap.x, gap.y, 270.0 + off))  # 남: 묘비 + 창백한 빛
		c.draw_circle(south, 9.0, Color(0.6, 0.95, 0.7, 0.07))
		c.draw_rect(Rect2(south + Vector2(-3, -6), Vector2(6, 9)), Color(0.55, 0.58, 0.58, 0.35))
		var north: Vector2 = _map_to_screen(_oval_pos(gap.x, gap.y, 90.0 + off))  # 북: 바위 + 횃불
		c.draw_colored_polygon(PackedVector2Array([north + Vector2(-9, 5), north + Vector2(0, -8), north + Vector2(9, 5)]), Color(0.4, 0.48, 0.58, 0.3))
		if i % 3 == 0:
			c.draw_circle(north + Vector2(10, -6), 2.5, Color(1.0, 0.6, 0.2, 0.6))


## 무늬를 놓는 타원 (그림 px): 자리 고리 1 · 2 · 3 · 4 사이와 바깥
const DECOR_GAPS: Array[Vector2] = [Vector2(220, 152), Vector2(355, 245), Vector2(480, 330), Vector2(605, 412)]


## 성 가운데 타원 위 한 점 (지도 안 0~1), 반지름은 그림 px · 각도 0° = 오른쪽, 90° = 위
func _oval_pos(rx: float, ry: float, angle: float) -> Vector2:
	var rad: float = deg_to_rad(angle)
	return Vector2(0.5, 0.5) + Vector2(rx * cos(rad) / NightMapData.SPAN.x, -ry * sin(rad) / NightMapData.SPAN.y)


## 지도 안 0~1 좌표의 타원 (성 가운데, 반지름은 그림 px)
func _ellipse(rx: float, ry: float) -> PackedVector2Array:
	var points := PackedVector2Array()
	for i in 64:
		var ang: float = TAU * i / 64.0
		points.append(_map_to_screen(Vector2(0.5, 0.5) + Vector2(cos(ang) * rx / NightMapData.SPAN.x, sin(ang) * ry / NightMapData.SPAN.y)))
	return points


## 이 자리를 그리나: 드러난 자리만 (안 보이는 자리 · 길은 아무것도 안 그림)
func _shown(site_id: String) -> bool:
	return _night.site_visible(site_id)


## 범위 원 (C-053): 출전 위치를 가운데로, 해 뜨기 전 돌아올 수 있는 가장 먼 보이는 자리까지 주황 점선
func _draw_range(c: Control) -> void:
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
		c.draw_line(center + Vector2(cos(a0), sin(a0)) * (radius + 16.0), center + Vector2(cos(a1), sin(a1)) * (radius + 16.0), Color(1.0, 0.6, 0.2, 0.7), 2.0)


## 자리 하나: 지금 자리 · 갈 수 있는 이웃은 밝게, 나머지는 흐리게 (C-085). 핀은 아이콘만, 끝낸 핀은 회색 ✓ (C-116: 이름 · 해골 · 시간은 마우스 상자로)
func _draw_site(c: Control, s: Dictionary, near: Array[String]) -> void:
	var id: String = String(s.id)
	var pos: Vector2 = _site_pos(id)
	var role: String = String(s.get("role", ""))
	var lit: bool = id == _night.site or near.has(id) or _night.returned
	var fade: float = 1.0 if lit else 0.45
	var ring: Color = Color(1, 1, 1, 0.9) if id == _hover else (Color(1.0, 0.9, 0.5, 0.9) if near.has(id) else Color(1, 1, 1, 0.2))
	if id == _selected:
		ring = Color(1.0, 0.85, 0.3)
	if role == "castle":
		c.draw_rect(Rect2(pos - Vector2(13, 13), Vector2(26, 26)), Color(0.5, 0.3, 0.75))
	elif role == "outpost":
		var taken: bool = _night.outpost_taken(id)
		c.draw_rect(Rect2(pos - Vector2(10, 10), Vector2(20, 20)), Color(Color(0.75, 0.6, 0.95) if taken else Color(0.35, 0.3, 0.45), fade))
	else:  # 방향마다 바탕 색 (C-097)
		var base: Color = BRANCH_COLORS.get(String(s.get("branch", "")), Color(0.5, 0.5, 0.45)).darkened(0.45)
		c.draw_circle(pos, SITE_RADIUS - 5, Color(base, fade))
	c.draw_arc(pos, SITE_RADIUS, 0, TAU, 24, ring, 2.0 if near.has(id) else 1.5)
	if _night.waystones.has(id):  # 표석 (C-112 ④)
		c.draw_string(ThemeDB.fallback_font, pos + Vector2(-SITE_RADIUS - 4, -SITE_RADIUS + 6), "◇", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(0.6, 0.85, 1.0))
	if id == _night.home_site and id != _night._castle():  # 출전한 초소 · 포탈 출전 자리: 금색 테
		c.draw_arc(pos, SITE_RADIUS + 3, 0, TAU, 24, Color(1.0, 0.85, 0.5, 0.8), 1.0)
	var pin: Dictionary = _night.pin_at(id)
	if pin.is_empty():
		if bool(Dictionary(_night.pins.get(id, {})).get("done", false)):  # 끝낸 핀
			c.draw_circle(pos, SITE_RADIUS - 2, Color(0.35, 0.35, 0.38, 0.9 * fade))
			c.draw_string(ThemeDB.fallback_font, pos + Vector2(-6, 5), "✓", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(0.75, 0.75, 0.78, maxf(fade, 0.7)))
		return
	var group: String = NightMapLogic.PIN_GROUPS.get(pin.kind, "mystery")
	c.draw_circle(pos, SITE_RADIUS - 2, Color(GROUP_COLORS.get(group, Color.GRAY), fade))
	c.draw_string(ThemeDB.fallback_font, pos + Vector2(-7, 5), _pin_icon(pin), HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color.BLACK)
	if _night.recruit_points.has(id):
		c.draw_arc(pos, SITE_RADIUS + 5, 0, TAU, 24, Color(0.4, 0.9, 1.0), 2.0)


## 핀 아이콘 (C-116): ⚔ 전투 · ? 이벤트 · ✿ 채집 · ◆ 보물 · ☠ 보스
func _pin_icon(pin: Dictionary) -> String:
	match String(pin.get("kind", "")):
		"boss":
			return "☠"
		"gather":
			return "✿"
		"treasure":
			return "◆"
	return "⚔" if _night.is_battle_pin(pin) else "?"


func _draw_lord(c: Control) -> void:
	var pos: Vector2 = _site_pos(_night.site)
	if _fly_to != "" and _fly_points.size() >= 2:
		pos = _along(_fly_points, _fly_t)
	var tex: Texture2D = PixelArt.character("lord")
	if tex != null:
		c.draw_texture_rect(tex, Rect2(pos + Vector2(-12, -40), Vector2(24, 36)), false)
	else:
		c.draw_rect(Rect2(pos + Vector2(-8, -30), Vector2(16, 16)), Color(0.8, 0.12, 0.25))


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
	_map_view = MapView.new()
	_map_view.name = "MapView"
	_map_view.scene = self
	_map_view.position = MAP_RECT.position
	_map_view.size = MAP_RECT.size
	_map_view.clip_contents = true
	_map_view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_map_view)
	# 왼쪽 위 작은 한 줄: 날 · 달 · 피 · 짐 · 👁 (자세한 숫자는 마우스를 대면)
	_info = _label(Vector2(16, 10), 13)
	_info.name = "NightInfo"
	_info.mouse_filter = Control.MOUSE_FILTER_STOP
	_info.add_theme_color_override("font_color", Color(1, 1, 1, 0.75))
	_info.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	_info.add_theme_constant_override("outline_size", 3)
	# 위 가운데 알약: 시계 + 성까지
	_pill = _panel(Color(0.05, 0.05, 0.09, 0.9), 18)
	_pill.name = "ClockPill"
	_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_pill)
	var pill_row := HBoxContainer.new()
	pill_row.add_theme_constant_override("separation", 12)
	pill_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pill.add_child(pill_row)
	_clock = Label.new()
	_clock.add_theme_font_size_override("font_size", 20)
	pill_row.add_child(_clock)
	_home = Label.new()
	_home.add_theme_font_size_override("font_size", 13)
	pill_row.add_child(_home)
	# 오른쪽 위: 「📜 n」 버튼 → 받은 의뢰 · 그 아래 핀 창 (있을 때만)
	_quest_button = Button.new()
	_quest_button.name = "QuestButton"
	_quest_button.toggle_mode = true
	_quest_button.focus_mode = Control.FOCUS_NONE
	_quest_button.custom_minimum_size = Vector2(56, 30)
	_quest_button.position = Vector2(MAP_RECT.end.x - 16 - 56, 8)
	_quest_button.visible = false
	_quest_button.toggled.connect(func(_on: bool) -> void: _refresh())
	add_child(_quest_button)
	var side := VBoxContainer.new()
	side.position = Vector2(MAP_RECT.end.x - 16 - 320, 46)
	side.custom_minimum_size = Vector2(320, 0)
	side.add_theme_constant_override("separation", 6)
	side.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(side)
	_quest_panel = _panel(Color(0.05, 0.05, 0.09, 0.9), 6)
	_quest_panel.name = "QuestPanel"
	_quest_panel.visible = false
	side.add_child(_quest_panel)
	_quests = Label.new()
	_quests.name = "NightQuests"
	_quests.custom_minimum_size = Vector2(300, 0)
	_quests.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_quests.add_theme_font_size_override("font_size", 12)
	_quests.add_theme_color_override("font_color", Color(0.95, 0.85, 0.6))
	_quests.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_quest_panel.add_child(_quests)
	_pin_panel = _panel(Color(0.05, 0.05, 0.09, 0.94), 6)
	_pin_panel.name = "PinPanel"
	_pin_panel.visible = false
	side.add_child(_pin_panel)
	_pin_box = VBoxContainer.new()
	_pin_box.name = "PinBox"
	_pin_box.custom_minimum_size = Vector2(300, 0)
	_pin_box.add_theme_constant_override("separation", 6)
	_pin_panel.add_child(_pin_box)
	# 아래 가운데: [귀환 n분] (+ 있을 때만 야영 · 표석 · 시체 꾸미기)
	_bar = HBoxContainer.new()
	_bar.name = "NightBar"
	_bar.add_theme_constant_override("separation", 8)
	add_child(_bar)
	_home_button = _button(_bar, "Home", _go_home)
	_camp_button = _button(_bar, "Camp", func() -> void:  # 오스릭 야영 (C-053)
		_night.camp()
		_after_action())
	_camp_button.text = "오스릭 야영 (+1시간)"
	_waystone_button = _button(_bar, "Waystone", _mark_waystone)  # 표석 [표시] (C-112 ④)
	_fake_button = _button(_bar, "FakeHunt", func() -> void:  # 가짜 뱀파이어 사냥 (C-057)
		if _night.fake_hunt():
			_add_log("시체를 꾸몄다. 내일 마을에 「뱀파이어를 잡았다」는 소문이 돌 것이다.")
		_after_action())
	_fake_button.text = "시체를 꾸민다 (+1시간)"
	_fake_button.tooltip_text = "가짜 뱀파이어 사냥: 내일 새벽 의심 −20 (수배면 −10). 밤 1번 · 7일에 2번"
	# 아래 가운데 한 줄 알림 (새 기록 한 줄, 잠깐) · 오른쪽 아래 구석 기록 ≡
	_toast = Label.new()
	_toast.name = "NightToast"
	_toast.position = Vector2(176, MAP_RECT.end.y - 78)
	_toast.size = Vector2(MAP_RECT.size.x - 352, 22)
	_toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast.clip_text = true
	_toast.add_theme_font_size_override("font_size", 13)
	_toast.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	_toast.add_theme_constant_override("outline_size", 4)
	_toast.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toast.modulate.a = 0.0
	add_child(_toast)
	_log_panel = _panel(Color(0.05, 0.05, 0.09, 0.94), 6)
	_log_panel.name = "LogPanel"
	_log_panel.position = Vector2(MAP_RECT.end.x - 16 - 540, MAP_RECT.end.y - 50 - 236)
	_log_panel.visible = false
	add_child(_log_panel)
	var log_box := VBoxContainer.new()
	log_box.add_theme_constant_override("separation", 4)
	_log_panel.add_child(log_box)
	_log = RichTextLabel.new()
	_log.name = "NightLog"
	_log.bbcode_enabled = true
	_log.scroll_following = true
	_log.custom_minimum_size = Vector2(524, 180)
	_log.add_theme_font_size_override("normal_font_size", 13)
	log_box.add_child(_log)
	var legend := Label.new()
	legend.text = _legend()
	legend.custom_minimum_size = Vector2(524, 0)
	legend.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	legend.add_theme_font_size_override("font_size", 11)
	legend.modulate = Color(1, 1, 1, 0.6)
	log_box.add_child(legend)
	_log_button = Button.new()
	_log_button.name = "LogButton"
	_log_button.text = "≡"
	_log_button.toggle_mode = true
	_log_button.focus_mode = Control.FOCUS_NONE
	_log_button.custom_minimum_size = Vector2(40, 34)
	_log_button.position = Vector2(MAP_RECT.end.x - 16 - 40, MAP_RECT.end.y - 8 - 34)
	_log_button.toggled.connect(func(on: bool) -> void:
		_log_panel.visible = on
		_toast.visible = not on)  # 기록 창이 열려 있으면 한 줄 알림은 숨김
	add_child(_log_button)


## 둥근 어두운 판 (알약 · 창)
func _panel(color: Color, radius: int) -> PanelContainer:
	var panel := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.set_corner_radius_all(radius)
	style.set_border_width_all(1)
	style.border_color = Color(1.0, 0.85, 0.5, 0.25)
	style.content_margin_left = 12
	style.content_margin_right = 12
	style.content_margin_top = 6
	style.content_margin_bottom = 6
	panel.add_theme_stylebox_override("panel", style)
	return panel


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
	if _night.site == _night.home_site:  # 출전 위치에 서 있으면 바로
		_night.go_home()
		_after_action()
		return
	_fly_back()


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
	_home.text = "%s까지 %s → %s 도착%s" % ["성" if _night.home_site == _night._castle() else ("출전 초소" if String(_night.map.site(_night.home_site).get("role", "")) == "outpost" else "출전 위치"), NightMapLogic.duration_text(home), _night.clock_text(_night.minutes + home), "  (해가 뜬다!)" if late else ""]
	_home.add_theme_color_override("font_color", Color(1.0, 0.3, 0.3) if late else Color(0.8, 0.9, 1.0))
	_pill.reset_size()
	_pill.position = Vector2(roundf((MAP_RECT.size.x - _pill.size.x) / 2.0), 6)
	# 왼쪽 위 작은 줄: 날 · 달 · 피 · 짐 · 👁. 자세한 건 툴팁 (지도 이름 · 오늘 얻은 것 · 파티)
	var parts: PackedStringArray = []
	var carried: int = 0
	for key: String in _night.loot:
		if key != "exp" and int(_night.loot[key]) != 0:
			parts.append("%s %d" % [_night._item_name(key), _night.loot[key]])
			if key != "blood":
				carried += int(_night.loot[key])
	var moon: String = {"full": " · 보름", "new": " · 그믐"}.get(_night.moon, "")
	_info.text = "%d일 밤%s · 🩸 %d · 🎒 %d%s" % [_night.day, moon, _night.blood_left(), carried, " · 👁 +%d" % _night.suspicion if _night.suspicion > 0 else ""]
	var tip: PackedStringArray = ["%d일 밤 · %s%s" % [_night.day, _night.map.display_name, moon], "영지 피 %d" % _night.blood_left(),
		"오늘 얻은 것: " + (" · ".join(parts) if not parts.is_empty() else "—")]
	if _night.suspicion > 0:
		tip.append("내일 의심 +%d" % _night.suspicion)
	for unit in _run.tonight_party():
		var data: UnitData = unit.at_level(_run.levels.get(unit.id, 1))
		var status: String = "부상" if _run.injured.has(unit.id) else "HP %d/%d" % [_run.carried_hp(data), data.max_hp]
		var tired: String = "" if unit.is_lord else "  피로 %d" % _run.fatigue.get(unit.id, 0)
		tip.append("%s Lv%d  %s%s" % [data.display_name, data.level, status, tired])
	_info.tooltip_text = "\n".join(tip)
	# 받은 의뢰: 「📜 n」 버튼 (있을 때만) → 누르면 펼침
	_quests.text = quest_lines()
	var quest_count: int = _quests.text.split("\n", false).size()
	_quest_button.visible = quest_count > 0
	_quest_button.text = "📜 %d" % quest_count
	_quest_panel.visible = quest_count > 0 and _quest_button.button_pressed
	_camp_button.visible = _night.in_party(NightMapLogic.OSRIC)
	_camp_button.disabled = not _night.can_camp()
	_waystone_button.visible = _night.portal_level > 0
	_waystone_button.text = "표시 마석%d (%d/%d)" % [_night.rules.waystone_mana, _night.waystones.size(), _night.rules.waystone_max]
	_waystone_button.disabled = _night.waystone_block() != ""
	_waystone_button.tooltip_text = "지금 자리에 표석: 다음 밤 포탈로 여기서 출전 (%d분, 넘으면 가장 오래된 표석이 사라짐)%s" % [_night.rules.waystone_minutes, "\n" + _night.waystone_block() if _night.waystone_block() != "" else ""]
	_home_button.text = "귀환 %s" % NightMapLogic.duration_text(home)
	_fake_button.visible = _night.fake_hunt_site != "" and not _night.fake_hunt_done
	_bar.reset_size()
	_bar.position = Vector2(roundf((MAP_RECT.size.x - _bar.size.x) / 2.0), MAP_RECT.end.y - 8 - _bar.size.y)
	var now: int = (_night.start_clock + _night.minutes) % (24 * 60)
	if now >= 5 * 60 and now < 12 * 60 and not _night.returned:  # 처음 05:00 (C-061)
		GameState.first("first_dawn", "Home")
	_redraw()


## 기록 한 줄: 기록 창 (≡)에 쌓고, 아래 가운데 한 줄 알림으로 잠깐 보여 줌 (C-116)
func _add_log(text: String) -> void:
	if _log == null or text == "":
		return
	_log.append_text(text + "\n")
	_toast.text = _plain(text)
	if _toast_tween != null:
		_toast_tween.kill()
	_toast.modulate.a = 1.0
	_toast_tween = create_tween()
	_toast_tween.tween_interval(4.0)
	_toast_tween.tween_property(_toast, "modulate:a", 0.0, 0.6)


## [color=…] 같은 꾸밈 표시를 뺀 글
static func _plain(text: String) -> String:
	var re := RegEx.new()
	re.compile("\\[/?[a-z]+[^\\]]*\\]")
	return re.sub(text, "", true)


## 표석 [표시] (C-112 ④): 넷째면 「가장 오래된 표석을 지울까요?」
func _mark_waystone() -> void:
	if _night.waystone_block() != "":
		_night.mark_waystone()
		return
	var go := func() -> void:
		_night.mark_waystone()
		_after_action()
	if _night.waystones.size() >= _night.rules.waystone_max:
		ConfirmBox.ask("가장 오래된 표석 (%s)을 지울까요?" % String(_night.map.site(_night.waystones[0]).name), ["표석은 %d개까지예요." % _night.rules.waystone_max], go, Callable())
		return
	go.call()


## 받은 의뢰 (C-114): 「📜 늑대를 치워 주세요 · 1 / 3」 한 줄씩. 새벽에 반영되는 처치 · 구출은 오늘 밤 잡은 수를 더해 보여 줌
func quest_lines() -> String:
	if _run == null or _run.territory == null:
		return ""
	var board: QuestBoard = _run.territory.quest_board
	var lines: PackedStringArray = []
	for q: Dictionary in board.active:
		var qd: QuestData = QuestBoard.data(String(q.id))
		if qd == null:
			continue
		var text: String = board.progress_text(q)
		if qd.kind == "kill" and not bool(q.ready):
			var now: int = int(q.progress)
			var total: int = 0
			for key: String in qd.need:
				total += int(qd.need[key])
				for enemy: String in key.split("|", false):
					now += int(_night.quest_kills.get(enemy, 0))
			text = "%d / %d" % [mini(now, total), total]
		elif qd.kind == "rescue" and not bool(q.ready):
			text = "%d / %d" % [mini(int(q.progress) + _night.quest_rescued, int(qd.need.get("lost", 1))), int(qd.need.get("lost", 1))]
		lines.append("📜 %s%s · %s" % ["👁 " if qd.suspicion else "", qd.title, text])
	return "\n".join(lines)
