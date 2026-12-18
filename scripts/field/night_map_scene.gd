extends Control
## 밤 지도 화면 (C-049, field-play.md 11장 · screens.md ②). 규칙은 NightMapLogic에 맡기고, 여기서는 그리기 · 입력 · 화면 전환만.
## 웹으로 치면 상태 스토어(NightMapLogic)를 읽어 그리는 컴포넌트. 이웃 자리를 누르면 → 1.5초 날아가는 연출 → move_to() → 도착하면 바로 그 자리 일.
## C-117: 성이 가운데, 이웃 영지 4곳 (줄기 · 가지 · 잔가지 · 영지 사이 길). 지도는 지금 자리를 가운데로 확대해 보여 주고, M = 확대 3단계 (가까이 → 둘레 → 전체 지도).
##
## 조작 (controls.md 1장): 이웃 자리 클릭 = 한 칸 이동 (이웃이 아니면 못 가는 이유만). 오른쪽 클릭 = 살펴보기 (정보 + 「여기로 이동」 · 핀치의 뇌물).
## 1 그림자 걸음 · 2 박쥐 정찰 · 3 피 냄새 · R 귀환 · 피의 귀환 (버튼) · M 전체 지도. 마우스만으로도 전부 (오른쪽 창 · 아래 버튼)

const BATTLE_SCENE: String = "res://scenes/battle/battle.tscn"
const REWARD_SCENE: String = "res://scenes/ui/reward.tscn"
const MENU_SCENE: String = "res://scenes/battle/battle_select.tscn"

## 지도 그림 자리 (화면 픽셀): 왼쪽 큰 칸. 오른쪽은 핀 창
const MAP_RECT: Rect2 = Rect2(16, 64, 800, 460)
const SITE_RADIUS: float = 13.0
## 지도 확대 3단계 (M으로 돌림): 가까이 (지금 자리 가운데) · 둘레 · 전체 지도. 지도 한 장 = MAP_RECT 높이 × 배율 (정사각)
const ZOOMS: Array[float] = [4.6, 2.3, 1.0]
## 확대 단계마다 자리 반지름 (px)
const ZOOM_RADIUS: Array[float] = [13.0, 7.0, 3.0]
## 영지 바탕 (C-097 · C-117): 서 짙은 초록 · 동 누런 밀밭 · 남 창백한 보라 회색 · 북 회청 바위. 부채꼴 가운데 각도 (0° = 오른쪽, 90° = 위)
const REALM_TINTS: Dictionary = {"west": Color(0.1, 0.24, 0.12, 0.55), "east": Color(0.36, 0.3, 0.1, 0.4),
	"south": Color(0.26, 0.24, 0.32, 0.5), "north": Color(0.2, 0.26, 0.36, 0.5)}
const REALM_ANGLES: Dictionary = {"west": 180.0, "east": 0.0, "south": 270.0, "north": 90.0}
## 부채꼴 바깥 반지름 (지도 안 0~1)
const FAN_RADIUS: float = 0.47
const CROSS_ROAD_COLOR: Color = Color(0.73, 0.73, 0.73, 0.8)
## 포탈 거점 · 핵심부 · 강한 몹 · 잔가지 끝 등급 색
const BASE_COLOR: Color = Color("8e44ad")
const CORE_COLOR: Color = Color("4a235a")
const GOLD: Color = Color("f1c40f")
const TWIG_COLORS: Dictionary = {"twig_small": Color(0.95, 0.95, 0.95), "twig_good": Color("f1c40f"), "twig_great": Color("e67e22")}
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
## M = 확대 단계 0 가까이 · 1 둘레 · 2 전체 지도
var _zoom_step: int = 0
## 전체 지도인가 (확대 없이 한눈에)
var _full_map: bool:
	get:
		return _zoom_step == ZOOMS.size() - 1
	set(value):
		_zoom_step = ZOOMS.size() - 1 if value else 0
## 보이는 자리 (안개 밖) — _refresh 때 한 번 셈 (그릴 때마다 길을 훑지 않게)
var _vis: Dictionary = {}
var _camp_button: Button
var _map_view: MapView

var _clock: Label
var _home: Label
var _info: Label
var _loot: Label
## 받은 의뢰 한 줄씩 (C-114, 오른쪽 위 · 의뢰 게시판)
var _quests: Label
var _party: Label
var _pin_box: VBoxContainer
var _hover_label: Label
var _log: RichTextLabel
var _scout_button: Button
var _shadow_button: Button
var _blood_return_button: Button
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
	_night.cart_opened.connect(_open_cart)  # 어둠의 상인 (C-099)
	_night.village_opened.connect(_open_village)  # 종족 마을 (C-112 ⑤)
	_night.battle_requested.connect(_on_battle_requested)
	_night.recruited.connect(func(unit_id: String) -> void:
		_run.on_rescued(unit_id)  # 영입 쪽지 전투면 아침 합류 (C-123)
		_night.party_ids = _run.tonight_party_ids()
		_night.party_level = _run.party_level())
	_night.changed.connect(_refresh)
	_build_ui()
	if fresh:
		_add_log("%d일 밤 · %s. 시계는 움직이거나 행동할 때만 흐릅니다." % [_night.day, _night.map.display_name])
		if _run.night_index == 0:
			_add_log("세바스: 빛나는 곳을 누르시면 그리로 갑니다. 해 뜨기(06:00) 전에 성으로 돌아오십시오. 위의 「성까지」를 보시면 됩니다.")
		if not _night.recruit_points.is_empty():
			_add_log("어딘가에서 사람 목소리가 들린다. 누군가 붙잡혀 있다.")
	else:
		_add_log("지도로 돌아왔다.")
	_apply_costs()
	_refresh()
	if _night.returned:  # 결전이 끝나 돌아옴 (C-119)
		_end_night()
		return
	if not fresh and not _night.pin_here().is_empty():
		_show_pin()
	# 처음 안내 (C-061): 첫 밤 지도 → 지도 능력
	GameState.first("first_night_map", _nearest_pin_rect)
	GameState.first("first_map_ability", "Abilities")
	if _night.flags.has("clue:west_tutorial:1"):  # 첫 흔적 뒤 (C-120): 강한 몹 아이콘 설명
		GameState.first("first_strong", func() -> Rect2: return _site_rect("w_t5"))
	if not _night.in_tutorial():  # 튜토리얼이 끝난 첫 밤: 주인 넷 · 포탈 거점 · 문지기 · 핵심부
		GameState.first("first_realms")


## 자리의 화면 칸 (처음 안내 고리)
func _site_rect(id: String) -> Rect2:
	if not is_instance_valid(self) or _night == null:
		return Rect2()
	return Rect2(get_global_transform() * _site_pos(id) - Vector2(SITE_RADIUS, SITE_RADIUS), Vector2(SITE_RADIUS, SITE_RADIUS) * 2.0)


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
	if event.is_action_pressed("ability_1"):
		_night.use_shadow()
		_after_action()
	elif event.is_action_pressed("ability_2"):
		_night.use_scout()
		_after_action()
	elif event.is_action_pressed("ability_3"):
		_night.use_scent()
		_after_action()
	elif event.is_action_pressed("map_return"):
		_go_home()
	elif event.is_action_pressed("open_map"):
		_zoom_step = (_zoom_step + 1) % ZOOMS.size()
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
			_hover_label.text = _night.pin_tooltip(at) if at != "" else "자리에 마우스를 올리면 자세히 보여요."
			if at != "" and _night.can_move(at):
				_first_pin(at)
			_redraw()
	elif event is InputEventMouseButton and (event as InputEventMouseButton).pressed:
		var at: String = _site_at((event as InputEventMouseButton).position)
		if at == "" or not _night.site_visible(at):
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
	var sneak_here: bool = _night.shadow_ready and _night.can_move(at) and _night._fights_on_arrival(_night.pin_at(at))  # 그림자 걸음 (C-118): 기습 / 지나치기
	if _night.can_move(at):
		go.text = "여기로 이동 (%s → %s 도착)%s" % [NightMapLogic.duration_text(m), _night.clock_text(_night.minutes + m), " — 그림자 기습" if sneak_here else (" — 사냥 연쇄" if _night.chain_target(at) else "")]
		go.pressed.connect(_fly.bind(at))
	else:
		go.text = "갈 수 없음 (%s)" % _night.move_block_reason(at)
		go.disabled = true
	_pin_box.add_child(go)
	if sneak_here:
		var sneak := Button.new()
		sneak.name = "MoveSneak"
		sneak.focus_mode = Control.FOCUS_NONE
		sneak.text = "그림자로 지나치기 (전투 없음 · 핀은 남음)"
		sneak.pressed.connect(_fly.bind(at, "sneak"))
		_pin_box.add_child(sneak)
	var pin: Dictionary = _night.pin_at(at)
	if _night.can_move(at) and _night.in_party(NightMapLogic.FINCH) and String(pin.get("kind", "")) in ["convoy", "caravan", "depot"] and int(pin.get("index", 0)) == 0:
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


## 이웃 자리로 1.5초 날아가는 연출 → 도착하면 move_to (plan "bribe" = 핀치의 뇌물로 통과 · "sneak" = 그림자 걸음으로 지나치기)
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


## 귀환: 지나온 길 (절반 시간)을 따라 날아가는 연출 → go_home
func _fly_back() -> void:
	if _fly_to != "":
		return
	var target: String = _night.nearest_home(_night.site)
	var path: Array = _night.home_path(_night.site)
	if path.is_empty():
		return
	_selected = ""
	_clear_pin_box()
	_fly_points = PackedVector2Array()
	for s in path:
		_fly_points.append(_site_pos(String(s)))
	_fly_t = 0.0
	_fly_to = target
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
	if option in ["finale", "surrender"]:  # 핵심부 결전 (C-119): 확인 창 — 돌아갈 수 없음
		if ConfirmBox.is_open():
			return
		var realm: String = _night.site_realm(_night.site)
		var notes: Array[String] = ["연속 전투 3: 성벽 → 안뜰 → 영주 · 사이 회복 없음", "지면 2일 뒤 밤 반격이 오고, 그 밤도 지면 1막이 끝납니다"]
		notes.append_array(_night.finale_notes(realm))
		ConfirmBox.ask("%s와 결전을 시작합니까? (돌아갈 수 없음)" % String(_night.map.finale.get(realm, {}).get("lord", "영주")), notes, func() -> void:
			_clear_pin_box()
			_night.act(option)
			_after_action())
		return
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
	GameState.field_encounter.finale = bool(request.get("finale", false))  # 핵심부 결전 (C-119)
	GameState.field_encounter.retreat = bool(request.get("retreat", false))  # 강한 몹: 져도 물러남
	GameState.field_encounter.witnesses = int(request.get("witnesses", 0))  # 목격자 (C-127)
	GameState.field_encounter.reserve_ids = PackedStringArray(request.get("reserves", []))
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
	if _run.act_over != "":  # 1막 끝 (C-119): 결전 승리 엔딩 · 무방비로 당한 밤
		get_tree().change_scene_to_file(GameState.ENDING_SCENE)
		return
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
		idle.text = "%s\n길로 이어진 밝은 자리를 누르면 한 칸 갑니다.\n\n%s" % [_night.map.site(_night.site).name, _legend()]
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
	lines.append("🌅 오늘 밤엔 너무 멂 · 주황 점선 = 해 뜨기 전 돌아올 수 있는 끝")
	lines.append("굵은 길 = 줄기 · 가는 길 = 가지 · 점선 = 잔가지 (막다른 길, 끝에 보상 ◇ ◆) · 회색 점선 = 영지 사이 길")
	lines.append("⬢ 포탈 거점 (금테 = 열림) · ♛ 강한 몹 · ⬟ 핵심부 · M 지도 확대 3단계")
	return "\n".join(lines)


func _clear_pin_box() -> void:
	for child in _pin_box.get_children():
		_pin_box.remove_child(child)
		child.queue_free()


# ── 그리기 ────────────────────────────────────────────

## 지도 칸 (MapView)만 다시 그림
func _redraw() -> void:
	if _map_view != null:
		_map_view.queue_redraw()


## 지도 안 좌표 (0~1) → 화면 좌표. 지금 자리를 가운데로 (지도 밖이 보이지 않게 끝에서 멈춤), 전체 지도는 한가운데
func _map_to_screen(p: Vector2) -> Vector2:
	var span: float = MAP_RECT.size.y * ZOOMS[_zoom_step]
	var at: Vector2 = _night.map.site(_night.site).get("pos", Vector2(0.5, 0.5))
	var half: Vector2 = MAP_RECT.size / 2.0 / span
	var cam := Vector2(clampf(at.x, half.x, 1.0 - half.x) if half.x < 0.5 else 0.5, clampf(at.y, half.y, 1.0 - half.y) if half.y < 0.5 else 0.5)
	return MAP_RECT.get_center() + (p - cam) * span


func _site_pos(site_id: String) -> Vector2:
	return _map_to_screen(_night.map.site(site_id).get("pos", Vector2(0.5, 0.5)))


## 지금 확대 단계의 자리 반지름
func _radius() -> float:
	return ZOOM_RADIUS[_zoom_step]


func _site_at(pos: Vector2) -> String:
	if not MAP_RECT.has_point(pos):
		return ""
	var best: String = ""
	var best_d: float = _radius() + 6.0
	for s in _night.map.sites:
		var id: String = String(s.id)
		if not (_shown(id) or _night.site_marked(id)):
			continue
		var d: float = _site_pos(id).distance_to(pos)
		if d <= best_d:
			best = id
			best_d = d
	return best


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
	_draw_faces(c)
	if _night.is_warning():  # 04:00부터 지도 가장자리가 붉어짐 (field.md 2장)
		c.draw_rect(MAP_RECT, Color(0.8, 0.15, 0.1, 0.8 if _night.is_dawn() else 0.5), false, 6.0)
	c.draw_string(ThemeDB.fallback_font, MAP_RECT.position + Vector2(8, 20), _night.map.display_name + ["", "  (둘레 · M)", "  (전체 지도 · M)"][_zoom_step], HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(1, 1, 1, 0.5))
	var realm: String = rule_realm()
	if realm != "":  # 방향 규칙 한 줄 (C-097): 마우스를 올린 자리, 아니면 지금 자리의 영지
		var info: Dictionary = NightMapData.REALMS[realm]
		c.draw_string(ThemeDB.fallback_font, MAP_RECT.position + Vector2(8, 40), "%s · %s" % [info.name, info.rule], HORIZONTAL_ALIGNMENT_LEFT, MAP_RECT.size.x - 140, 12, Color((info.color as Color).lightened(0.25), 0.9))
	if _night.alarm > 0 or realm == "north":  # 북 경보 종 (C-097)
		var bell: String = "🔔 경보 %d/%d" % [_night.alarm, _night.rules.alarm_max]
		c.draw_string(ThemeDB.fallback_font, MAP_RECT.position + Vector2(MAP_RECT.size.x - 120, 22), bell, HORIZONTAL_ALIGNMENT_RIGHT, 110, 14, Color(1.0, 0.55, 0.25) if _night.alarm >= _night.rules.alarm_max else Color(1.0, 0.85, 0.5, 0.9))
	_draw_range(c)
	var near: Array[String] = []
	if _fly_to == "" and not _night.returned:
		near = _night.movable_neighbors()
		near.append_array(_night.wagon_targets())  # 마차 두 칸도 밝게 (C-112 ③)
	var thin: float = [1.0, 0.7, 0.45][_zoom_step]  # 확대 단계마다 길 굵기
	for road in _night.map.roads:
		if not (_shown(road.a) and _shown(road.b)):
			continue
		var a: Vector2 = _site_pos(road.a)
		var b: Vector2 = _site_pos(road.b)
		var mine: bool = (road.a == _night.site and near.has(road.b)) or (road.b == _night.site and near.has(road.a))
		var far: String = road.b if String(road.a) == _night._castle() else road.a
		var color: Color = NightMapData.REALMS.get(_night.site_realm(far), {}).get("color", Color(0.55, 0.5, 0.4))
		var alpha: float = 1.0 if mine else 0.6
		match String(road.get("kind", "")):  # 길 굵기 3단 (C-117): 줄기 굵게 · 가지 중간 · 잔가지 점선 + 영지 사이 길 회색 점선
			"trunk":
				if _night.road_open(road):
					c.draw_line(a, b, Color(color, alpha), (6.0 if mine else 5.0) * thin)
				else:  # 문지기가 막은 길
					c.draw_line(a, b, Color(0.3, 0.3, 0.3), 5.0 * thin)
					var mid: Vector2 = (a + b) / 2.0
					c.draw_line(mid + Vector2(-6, -6), mid + Vector2(6, 6), Color(0.8, 0.3, 0.3), 2.0)
					c.draw_line(mid + Vector2(-6, 6), mid + Vector2(6, -6), Color(0.8, 0.3, 0.3), 2.0)
			"branch":
				c.draw_line(a, b, Color(color, alpha * 0.9), (3.5 if mine else 2.5) * thin)
			"twig":
				c.draw_dashed_line(a, b, Color(color.lightened(0.2), alpha), maxf(2.0 * thin, 1.0), 5.0 * thin + 1.0)
			_:
				c.draw_dashed_line(a, b, Color(CROSS_ROAD_COLOR, 0.9 if mine else 0.5), maxf(2.0 * thin, 1.0), 8.0 * thin + 2.0)
		if mine and _zoom_step == 0:
			var m: int = _night.step_minutes(road.b if road.a == _night.site else road.a)
			if m >= 0:
				c.draw_string(ThemeDB.fallback_font, (a + b) / 2.0 + Vector2(4, -4), NightMapLogic.duration_text(m), HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(1, 1, 1, 0.75))
	for s in _night.map.sites:
		var id: String = String(s.id)
		if _shown(id):
			_draw_site(c, s, near)
		elif _night.site_marked(id):  # 안개 속이어도 처음부터 보이는 아이콘 (C-117): 거점 · 강한 몹 · 핵심부
			_draw_mark(c, s, 0.55)
	_draw_footprints(c)
	_draw_lord(c)


## 규칙 한 줄을 보여 줄 영지: 마우스를 올린 자리, 아니면 지금 자리 (성이면 없음)
func rule_realm() -> String:
	if _hover != "" and _night.site_realm(_hover) != "":
		return _night.site_realm(_hover)
	return _night.site_realm(_night.site)


## 영지 부채꼴 바탕 4색 (C-117, 도형 단계) + 영지 이름
func _draw_faces(c: Control) -> void:
	var center := Vector2(0.5, 0.5)
	for realm: String in REALM_TINTS:
		var mid: float = REALM_ANGLES[realm]
		var points := PackedVector2Array([_map_to_screen(center)])
		for i in 25:
			var rad: float = deg_to_rad(mid - 43.0 + 86.0 * i / 24.0)
			points.append(_map_to_screen(center + Vector2(cos(rad), -sin(rad)) * FAN_RADIUS))
		c.draw_colored_polygon(points, REALM_TINTS[realm])
		var edge: float = deg_to_rad(mid)
		var at: Vector2 = _map_to_screen(center + Vector2(cos(edge), -sin(edge)) * (FAN_RADIUS - 0.03))
		var info: Dictionary = NightMapData.REALMS[realm]
		c.draw_string(ThemeDB.fallback_font, at - Vector2(90, -4), String(info.name), HORIZONTAL_ALIGNMENT_CENTER, 180, 11, Color(info.color as Color, 0.55))


## 이 자리를 그리나: 드러난 자리만 (안 보이는 자리 · 길은 아무것도 안 그림. 거점 · 강한 몹 · 핵심부 아이콘은 따로)
func _shown(site_id: String) -> bool:
	return _vis.has(site_id)


## 보이는 자리를 다시 셈 (_refresh 때)
func _update_visible() -> void:
	_vis = _night.visible_sites()


## 범위 원 (C-053): 밤을 끝낼 가장 가까운 곳 (성 · 열린 거점)을 가운데로, 해 뜨기 전 돌아올 수 있는 가장 먼 보이는 자리까지 주황 점선
func _draw_range(c: Control) -> void:
	if _night.returned:
		return
	var home: String = _night.nearest_home(_night.site)
	if home == "":
		return
	var center: Vector2 = _site_pos(home)
	var radius: float = 0.0
	for id: String in _vis:
		if id == _night.site or _night.reachable(id):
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


## 정다각형 (위 꼭짓점부터)
static func _polygon(center: Vector2, radius: float, sides: int) -> PackedVector2Array:
	var points := PackedVector2Array()
	for i in sides:
		var ang: float = TAU * i / sides - PI / 2.0
		points.append(center + Vector2(cos(ang), sin(ang)) * radius)
	return points


## 역할 아이콘 (C-117): 포탈 거점 ⬢ (열림 = 금테 · 닫힘 = 회색) · 강한 몹 ♛ (경계 강적 · 문지기: 핀이 있으면 빨강, 잠김 회색) · 핵심부 ⬟
func _draw_mark(c: Control, s: Dictionary, fade: float) -> void:
	var id: String = String(s.id)
	var pos: Vector2 = _site_pos(id)
	var r: float = maxf(_radius(), 5.0)
	match String(s.get("role", "")):
		"base":
			var open: bool = _night.base_open(id)
			c.draw_colored_polygon(_polygon(pos, r, 6), Color(BASE_COLOR if open else Color(0.4, 0.36, 0.45), fade if not open else 1.0))
			var edge: PackedVector2Array = _polygon(pos, r, 6)
			edge.append(edge[0])
			c.draw_polyline(edge, Color(GOLD if open else Color(0.6, 0.6, 0.6), maxf(fade, 0.7)), 2.0)
		"core":
			c.draw_colored_polygon(_polygon(pos, r + 2.0, 5), Color(Color(0.75, 0.12, 0.15) if _night.strong_state(id) == "open" else CORE_COLOR, maxf(fade, 0.8)))
			var edge: PackedVector2Array = _polygon(pos, r + 2.0, 5)
			edge.append(edge[0])
			c.draw_polyline(edge, Color(GOLD, maxf(fade, 0.7)), 2.0)
		"elite", "gate":  # 강한 몹 (C-119): 잠김 = 회색 ♛ · 열림 = 빨강 ♛ · 쓰러뜨림 = 어두운 초록
			var state: String = _night.strong_state(id)
			var live: bool = state == "open"
			c.draw_circle(pos, r, Color(Color(0.75, 0.12, 0.15) if live else (Color(0.25, 0.3, 0.25) if state == "slain" else Color(0.4, 0.4, 0.42)), maxf(fade, 0.7)))
			c.draw_string(ThemeDB.fallback_font, pos + Vector2(-r * 0.6, r * 0.45), "♛" if state != "slain" else "✓", HORIZONTAL_ALIGNMENT_LEFT, -1, int(r * 1.3), Color(GOLD if live else Color(0.8, 0.8, 0.8), maxf(fade, 0.8)))
	if _zoom_step <= 1 or id == _hover:
		c.draw_string(ThemeDB.fallback_font, pos + Vector2(-50, r + 12), String(s.name), HORIZONTAL_ALIGNMENT_CENTER, 100, 10, Color(1, 1, 1, 0.85 * maxf(fade, 0.7)))


## 발자국 (C-119): 다음 흔적이 있는 쪽 줄기 칸 (보이는 자리만)
func _draw_footprints(c: Control) -> void:
	for id in _night.footprint_sites():
		if _vis.has(id):
			c.draw_string(ThemeDB.fallback_font, _site_pos(id) + Vector2(_radius() * 0.6, -_radius() * 0.9), "👣", HORIZONTAL_ALIGNMENT_LEFT, -1, maxi(int(_radius() * 1.1), 9), Color(1.0, 0.85, 0.5, 0.95))


## 자리 하나: 지금 자리 · 갈 수 있는 이웃은 밝게, 나머지는 흐리게 (C-085). 멀리 볼수록 (둘레 · 전체 지도) 점으로 줄여 그림
func _draw_site(c: Control, s: Dictionary, near: Array[String]) -> void:
	var id: String = String(s.id)
	var pos: Vector2 = _site_pos(id)
	var role: String = String(s.get("role", ""))
	var r: float = _radius()
	var close: bool = _zoom_step == 0
	var lit: bool = id == _night.site or near.has(id) or _night.returned
	var fade: float = 1.0 if lit else 0.5
	var ring: Color = Color(1, 1, 1, 0.9) if id == _hover else (Color(1.0, 0.9, 0.5, 0.9) if near.has(id) else Color(1, 1, 1, 0.2))
	if id == _selected:
		ring = Color(1.0, 0.85, 0.3)
	var pin: Dictionary = _night.pin_at(id)
	if role == "castle":
		c.draw_rect(Rect2(pos - Vector2(r, r), Vector2(r, r) * 2.0), Color(0.5, 0.3, 0.75))
	elif _night.site_marked(id):
		_draw_mark(c, s, fade)
	else:  # 영지마다 바탕 색 (C-097)
		var base: Color = (NightMapData.REALMS.get(String(s.get("realm", "")), {}).get("color", Color(0.5, 0.5, 0.45)) as Color).darkened(0.45)
		c.draw_circle(pos, maxf(r - 5.0, 2.0), Color(base, fade))
		if s.has("depth") and close:  # 지하 층 수
			c.draw_string(ThemeDB.fallback_font, pos + Vector2(-r - 16, 4), "B%d" % int(s.depth), HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(0.75, 0.95, 0.8, 0.9 * maxf(fade, 0.6)))
	if close or near.has(id) or id == _hover or id == _selected:
		c.draw_arc(pos, r, 0, TAU, 24, ring, 2.0 if near.has(id) else 1.5)
	if id == _night.home_site and role != "castle" and close:  # 포탈 출전 자리
		c.draw_string(ThemeDB.fallback_font, pos + Vector2(-14, -r - 2), "출전", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(1.0, 0.85, 0.5))
	if close and not _night.site_marked(id) and (id == _night.site or id == _hover or id == _selected or near.has(id)):  # 이름은 지금 자리 · 갈 수 있는 이웃 · 가리킨 자리만 (381자리라 다 쓰면 겹침)
		c.draw_string(ThemeDB.fallback_font, pos + Vector2(-45, r + 12), String(s.name), HORIZONTAL_ALIGNMENT_CENTER, 90, 10, Color(1, 1, 1, 0.8 * fade))
	if close and id != _night.site and not _night.returned and _night.step_minutes(id) >= 0 and not _night.reachable(id):
		c.draw_string(ThemeDB.fallback_font, pos + Vector2(r - 4, -r + 4), "🌅", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(1.0, 0.7, 0.4))
	if pin.is_empty() or (_night.site_marked(id) and not _night.is_battle_pin(pin)):
		return
	var kind: String = String(pin.kind)
	if NightMapLogic.TWIG_KINDS.has(kind):  # 잔가지 끝 등급 (C-117): ◇ 작은 · ◆ 좋은 · 큰 ◆ 아주 좋은
		var size: float = r * (1.15 if kind == "twig_great" else 0.85)
		var diamond := PackedVector2Array([pos + Vector2(0, -size), pos + Vector2(size, 0), pos + Vector2(0, size), pos + Vector2(-size, 0)])
		if kind == "twig_small":
			diamond.append(diamond[0])
			c.draw_polyline(diamond, Color(TWIG_COLORS[kind], fade), 2.0)
		else:
			c.draw_colored_polygon(diamond, Color(TWIG_COLORS[kind], maxf(fade, 0.75)))
	elif not _night.site_marked(id):
		var group: String = NightMapLogic.PIN_GROUPS.get(kind, "mystery")
		c.draw_circle(pos, maxf(r - 2.0, 2.5), Color(GROUP_COLORS.get(group, Color.GRAY), fade))
		if _zoom_step <= 1:
			c.draw_string(ThemeDB.fallback_font, pos + Vector2(-r * 0.55, r * 0.4), NightMapLogic.GROUP_ICONS.get(group, "?"), HORIZONTAL_ALIGNMENT_LEFT, -1, int(r * 1.1), Color.BLACK)
	if not close:
		return
	if _night.is_battle_pin(pin):
		var skulls: int = _night.danger(pin)
		c.draw_string(ThemeDB.fallback_font, pos + Vector2(-20, -r - 4), "☠".repeat(skulls) if skulls > 0 else "약함", HORIZONTAL_ALIGNMENT_CENTER, 40, 12, Color(Color(1, 0.4, 0.4) if skulls > 0 else Color(0.6, 1, 0.6), maxf(fade, 0.7)))
	if bool(pin.get("scented", false)) and _night.pin_blood(pin) > 0:  # 피 냄새: 핀마다 피 양
		c.draw_string(ThemeDB.fallback_font, pos + Vector2(r, 4), "피%d" % _night.pin_blood(pin), HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(1.0, 0.35, 0.4))
	if _night.recruit_points.has(id):
		c.draw_arc(pos, r + 5, 0, TAU, 24, Color(0.4, 0.9, 1.0), 2.0)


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
	_info = _label(Vector2(16, 8), 14)
	_clock = _label(Vector2(340, 4), 26)
	_home = _label(Vector2(340, 38), 14)
	_loot = _label(Vector2(840, 8), 13)
	var side := VBoxContainer.new()
	side.position = Vector2(832, 64)
	side.custom_minimum_size = Vector2(304, 0)
	side.add_theme_constant_override("separation", 6)
	add_child(side)
	_quests = Label.new()
	_quests.name = "NightQuests"
	_quests.custom_minimum_size = Vector2(304, 0)
	_quests.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_quests.add_theme_font_size_override("font_size", 12)
	_quests.add_theme_color_override("font_color", Color(0.95, 0.85, 0.6))
	_quests.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_quests.visible = false
	side.add_child(_quests)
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
	_shadow_button = _button(bar, "Shadow", func() -> void:
		_night.use_shadow()
		_after_action())
	_shadow_button.tooltip_text = "그림자 걸음: 켜 두면 다음 전투 칸에서 고름 — 싸우지 않고 지나치기 (핀은 남음) 또는 기습 (적 처음 4초 못 움직임). 다시 누르면 취소 (피 돌려받음)"
	_scout_button = _button(bar, "Scout", func() -> void:
		_night.use_scout()
		_after_action())
	_scout_button.tooltip_text = "박쥐 정찰: 두 칸 안의 안개를 걷고 핀 속 (적 구성 · 보상 · 잔가지 끝 등급)을 미리 봄"
	_scent_button = _button(bar, "Scent", func() -> void:
		_night.use_scent()
		_after_action())
	_home_button = _button(bar, "Home", _go_home)
	_blood_return_button = _button(bar, "BloodReturn", _blood_return)
	_blood_return_button.tooltip_text = "피의 귀환: 어디서든 바로 성으로. 남은 밤은 버리고, 이 밤 얻은 것은 가져감"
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


## 피의 귀환 (C-118) → 확인 창
func _blood_return() -> void:
	if _fly_to != "" or _night.returned or _night.is_waiting_battle() or ConfirmBox.is_open():
		return
	ConfirmBox.ask("피안개가 되어 바로 성으로 돌아가시겠습니까?", ["영지 피 −%d · 남은 밤은 버립니다 · 이 밤 얻은 것은 가져갑니다" % _night.rules.blood_return_blood], func() -> void:
		_night.use_blood_return()
		_after_action())


func _go_home_now() -> void:
	if _fly_to != "" or _night.returned or _night.is_waiting_battle():
		return
	if _night.home_targets().has(_night.site):  # 성 · 열린 거점에 서 있으면 바로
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
	_update_visible()
	_clock.text = _night.clock_text()
	_clock.add_theme_color_override("font_color", Color(1.0, 0.35, 0.3) if _night.is_warning() else Color.WHITE)
	var home: int = _night.home_minutes()
	var late: bool = _night.home_late()
	var home_at: String = _night.nearest_home(_night.site)
	_home.text = "%s까지 %s → %s 도착%s" % ["성" if home_at == _night._castle() else String(_night.map.site(home_at).get("name", "거점")), NightMapLogic.duration_text(home), _night.clock_text(_night.minutes + home), "  (해가 뜬다!)" if late else ""]
	_home.add_theme_color_override("font_color", Color(1.0, 0.3, 0.3) if late else Color(0.8, 0.9, 1.0))
	_info.text = "%d일 밤 · %s · 영지 피 %d%s" % [_night.day, _night.map.display_name, _night.blood_left(), "  ⚔ 연쇄 %d" % _night.chain if _night.chain > 0 else ("  ⚔ 옆 칸 전투로 가면 사냥 연쇄" if _night.chain_hot else "")]
	var parts: PackedStringArray = []
	for key: String in _night.loot:
		if key != "exp" and int(_night.loot[key]) != 0:
			parts.append("%s %d" % [_night._item_name(key), _night.loot[key]])
	if _night.suspicion > 0:
		parts.append("내일 의심 +%d" % _night.suspicion)
	_loot.text = "오늘 얻은 것: " + (" · ".join(parts) if not parts.is_empty() else "—")
	_quests.text = quest_lines()
	_quests.visible = _quests.text != ""
	var lines: PackedStringArray = []
	for unit in _run.tonight_party():
		var data: UnitData = unit.at_level(_run.levels.get(unit.id, 1))
		var status: String = "부상" if _run.injured.has(unit.id) else "HP %d/%d" % [_run.carried_hp(data), data.max_hp]
		var tired: String = "" if unit.is_lord else "  피로 %d" % _run.fatigue.get(unit.id, 0)
		lines.append("%s Lv%d  %s%s" % [data.display_name, data.level, status, tired])
	_party.text = "\n".join(lines)
	_shadow_button.text = "1 그림자 걸음 피%d (%d)%s" % [_night.rules.shadow_blood, _night.shadow_left, " ✓" if _night.shadow_ready else ""]
	_shadow_button.disabled = (_night.shadow_left <= 0 or _night.blood_left() < _night.rules.shadow_blood) and not _night.shadow_ready
	_scout_button.text = "2 박쥐 정찰 피%d (%d)" % [_night.rules.bat_scout_blood, _night.scout_left]
	_scout_button.disabled = _night.scout_left <= 0 or _night.blood_left() < _night.rules.bat_scout_blood
	_blood_return_button.text = "피의 귀환 피%d (%d)" % [_night.rules.blood_return_blood, _night.blood_return_left]
	_blood_return_button.disabled = _night.blood_return_left <= 0 or _night.blood_left() < _night.rules.blood_return_blood
	_scent_button.text = "3 피 냄새 피%d (%d)" % [_night.rules.scent_blood, _night.scent_left]
	_scent_button.disabled = _night.scent_left <= 0 or _night.blood_left() < _night.rules.scent_blood
	_camp_button.visible = _night.in_party(NightMapLogic.OSRIC)
	_camp_button.disabled = not _night.can_camp()
	_home_button.text = "귀환 (%s)" % NightMapLogic.duration_text(home)
	_fake_button.visible = _night.fake_hunt_site != "" and not _night.fake_hunt_done
	var now: int = (_night.start_clock + _night.minutes) % (24 * 60)
	if now >= 5 * 60 and now < 12 * 60 and not _night.returned:  # 처음 05:00 (C-061)
		GameState.first("first_dawn", "Home")
	_redraw()


func _add_log(text: String) -> void:
	if _log != null and text != "":
		_log.append_text(text + "\n")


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
	for line in _night.strong_todos():  # 강한 몹 · 흔적 (C-119)
		lines.append("♛ " + line)
	if _run.counter_text() != "":
		lines.append("⚔ " + _run.counter_text())
	return "\n".join(lines)
