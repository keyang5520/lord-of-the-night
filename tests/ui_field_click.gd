extends SceneTree
## 밤 지도 화면 UI 테스트 (C-049, 기본 창 1152×648): 화면 안에 다 들어오는지, 자리를 누르면 날아가는지,
## 핀 창 버튼으로 전투 · 글 이벤트, 귀환 버튼, 중단 저장.
## 실행: Godot_v4.7.2-stable_win64_console.exe --headless --path . --script res://tests/ui_field_click.gd
## 주의: user://save.json · suspend.json을 새로 만들었다가 지운다.

var _failures: int = 0


func _initialize() -> void:
	RunState.default_story = false  # 옛 이야기의 규칙을 검사함 (새 이야기로 옮기면 이 줄을 지움)
	_run.call_deferred()


func _check(cond: bool, label: String) -> void:
	print("  %s %s" % ["ok  " if cond else "FAIL", label])
	if not cond:
		_failures += 1


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _click(pos: Vector2) -> void:
	for pressed in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = pressed
		e.position = pos
		e.global_position = pos
		root.push_input(e)
		await process_frame


func _mouse(button: MouseButton, pos: Vector2, pressed: bool) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = button
	e.pressed = pressed
	e.position = pos
	e.global_position = pos
	root.push_input(e)
	await process_frame


func _key_action(action: String) -> void:
	for pressed in [true, false]:
		var e := InputEventAction.new()
		e.action = action
		e.pressed = pressed
		root.push_input(e)
		await process_frame


## C-309: 휠 · 끌기 · WASD · 누르는 범위 (밤을 시작한 직후, 성에 서 있을 때)
func _zoom_part(scene: Control, night: NightMapLogic) -> void:
	print("[확대 · 옮겨 보기 (C-309)]")
	_check(scene._zoom_step == 0 and is_equal_approx(scene.ZOOMS[0], NightMapArt.ART_SIZE / 648.0 * 2.0) and scene.ZOOMS.size() == 4, "처음은 「가까이」 = 배경 2배 · 단계 4개")
	var out: Button = _button(scene, "ZoomOut")
	var zin: Button = _button(scene, "ZoomIn")
	var home: Button = _button(scene, "ZoomHome")
	var badge: Control = scene.find_child("LordLevel", true, false)
	_check(out != null and zin != null and zin.disabled and not out.disabled and home != null and not home.visible
		and out.get_global_rect().end.y <= badge.get_global_rect().position.y and not out.get_global_rect().intersects(zin.get_global_rect()), "왼쪽 아래 레벨 패 위에 [-] [+] · 가까이에선 [+] 흐림 · [내 자리]는 숨김")
	# 북쪽 줄기 1 ~ 6칸: 한가운데를 누르면 저마다 그 자리 (성 둘레의 몰린 곳)
	var hit: bool = true
	var gap: float = INF
	for k in range(1, 7):
		scene._vis["n_t%d" % k] = true  # 이 검사만: 안개를 걷은 것으로 (첫 밤엔 성 옆 칸만 보임)
	scene._look = scene._clamped(scene._spread_pos("n_t4"))  # 북쪽을 봄 (2배에선 성 위쪽이 화면 밖)
	scene._look_on = true
	for k in range(1, 7):
		var id: String = "n_t%d" % k
		hit = hit and scene.map_rect.has_point(scene._site_pos(id))
		hit = hit and scene._site_at(scene._site_pos(id)) == id
		if k > 1:
			gap = minf(gap, scene._site_pos(id).distance_to(scene._site_pos("n_t%d" % (k - 1))))
	_check(hit and gap >= 26.0, "북쪽 줄기 1 ~ 6칸: 한가운데를 누르면 그 자리 · 사이 %.0fpx (메달 24×26이 안 겹침)" % gap)
	scene._look_home()
	scene._refresh()
	await _frames(1)
	# 휠: 마우스 아래 점이 그 자리에 (빈 지도 위, 화면 가운데에서 조금 비낀 곳)
	var mouse: Vector2 = scene.map_rect.get_center() + Vector2(-90, 60)
	var under: Vector2 = (mouse - scene._origin()) / scene._span()
	await _mouse(MOUSE_BUTTON_WHEEL_DOWN, mouse, true)
	var off: float = (scene._origin() + under * scene._span()).distance_to(mouse)
	_check(scene._zoom_step == 1 and off <= 2.0, "휠 아래 → 조금 멀리 · 마우스 아래 점이 그 자리에 (%.1fpx)" % off)
	await _mouse(MOUSE_BUTTON_WHEEL_UP, mouse, true)
	off = (scene._origin() + under * scene._span()).distance_to(mouse)
	_check(scene._zoom_step == 0 and off <= 2.0, "휠 위 → 가까이 · 그 자리 그대로 (%.1fpx)" % off)
	scene._look_home()
	await _frames(1)
	# 오른쪽 끌기 = 옮겨 보기 (핀 창은 안 열림)
	var from: Vector2 = scene._site_pos("w_t1")
	await _mouse(MOUSE_BUTTON_RIGHT, from, true)
	var drag := InputEventMouseMotion.new()
	drag.position = from + Vector2(-120, 0)
	drag.global_position = drag.position
	drag.relative = Vector2(-120, 0)
	drag.button_mask = MOUSE_BUTTON_MASK_RIGHT
	root.push_input(drag)
	await _frames(1)
	await _mouse(MOUSE_BUTTON_RIGHT, from + Vector2(-120, 0), false)
	_check(scene._look_on and absf(scene._site_pos("w_t1").x - (from.x - 120.0)) <= 2.0 and scene._selected == "" and home.visible, "오른쪽 끌기 → 지도가 따라 옮겨짐 · 핀 창은 안 열림 · [내 자리]가 보임")
	await _key_action("camera_home")
	_check(not scene._look_on and scene._site_pos("w_t1").distance_to(from) <= 1.0 and not home.visible, "Home → 다시 영주에게")
	# 안 움직인 오른쪽 클릭 = 핀 창 (떼는 순간)
	await _mouse(MOUSE_BUTTON_RIGHT, from, true)
	_check(scene._selected == "", "오른쪽을 누른 순간엔 아직 안 열림")
	await _mouse(MOUSE_BUTTON_RIGHT, from, false)
	_check(scene._selected == "w_t1", "안 움직이고 떼면 핀 창")
	scene._selected = ""
	scene._show_pin()
	# D를 누르고 있으면 화면만 오른쪽으로
	var x0: float = scene._site_pos("w_t1").x
	var clock: int = night.minutes
	Input.action_press("camera_right")
	await _frames(12)
	Input.action_release("camera_right")
	await _frames(1)
	_check(scene._site_pos("w_t1").x < x0 - 20.0 and night.site == "castle" and night.minutes == clock and scene._look_on, "D를 누르고 있으면 화면이 오른쪽으로 · 영주 자리와 시계는 그대로")
	# 이동을 시작하면 영주가 다시 가운데 · 날아가는 중 휠은 안 먹음
	scene._fly("w_t1")
	_check(not scene._look_on and scene._fly_to == "w_t1", "이동을 시작하면 영주에게 돌아옴")
	await _mouse(MOUSE_BUTTON_WHEEL_DOWN, mouse, true)
	_check(scene._zoom_step == 0, "날아가는 중 휠은 안 먹음")
	scene._fly_to = ""  # 이 검사만: 도착 전에 되돌림 (아래 검사들은 성에서 시작)
	scene._fly_points.clear()
	scene._redraw()
	await _frames(1)


func _button(parent: Node, node_name: String) -> Button:
	for child in parent.get_children():
		if child is Button and child.name == node_name:
			return child
		var found: Button = _button(child, node_name)
		if found != null:
			return found
	return null


func _run() -> void:
	root.size = Vector2i(1152, 648)
	NightMapLogic.abilities_override = true  # 능력 버튼 · 사냥 연쇄 검사는 스위치를 켠 채 (C-205). 꺼진 화면은 맨 끝에서 봄
	var gs: Node = root.get_node("GameState")
	gs.start_new_run()
	gs.run.opening.skip()  # 서장 (C-139)은 ui_prologue_click에서 — 여기선 보통 밤 (전리품 포함)
	gs.run.prologue = false
	gs.run.recruit("blacksmith")
	gs.run.recruit("cook")
	change_scene_to_file(gs.NIGHT_MAP_SCENE)
	await _frames(10)
	var scene: Control = current_scene
	print("[밤 지도 화면 · 1일 첫 밤]")
	_check(scene.scene_file_path == gs.NIGHT_MAP_SCENE and gs.night_map != null, "밤 지도가 열림 (걷는 필드는 꺼 둠)")
	var night: NightMapLogic = gs.night_map
	_check(night.clock_text() == "18:00" and night.pins.has("w_t1") and night.pins.w_t2.battles == ["wolf_alpha"], "18:00 · 고정 핀 2개 그대로 (숲길 늑대 · 나머지 열린 칸도 채움, C-110)")
	var inside: bool = true
	for child in scene.get_children():
		if child is Control and child.visible and child.size != Vector2.ZERO:
			var rect := Rect2(child.global_position, child.size)
			if not Rect2(Vector2.ZERO, Vector2(1152, 648)).grow(1).encloses(rect):
				inside = false
				print("    화면 밖: ", child.get_class(), " ", child.name, " ", rect)
	_check(inside, "시계 알약 · 작은 줄 · 능력 묶음 · 귀환 · 기록 ≡이 모두 화면 안")
	_check(scene._home.text.begins_with("성까지 0분"), "성에 있으면 「성까지 0분」 (%s)" % scene._home.text)
	# C-116 사냥 맵 정리: 지도 = 화면 전체 · 늘 떠 있는 건 시계 알약 · 아래 능력 묶음 + [귀환] · 기록 ≡
	_check(scene.map_rect == Rect2(0, 0, 1152, 648), "지도가 화면 전체")
	for wide: Vector2i in [Vector2i(1152, 720), Vector2i(1548, 648)]:  # 16:10 · 옆으로 긴 창에서도 지도와 구석 버튼이 창 끝까지 (C-268)
		root.size = wide
		await _frames(3)
		var gap: Vector2 = Vector2(wide) - _button(scene, "LogButton").get_global_rect().end
		var ground := Rect2(scene._origin(), Vector2.ONE * scene._span())
		_check(scene.map_rect.size == Vector2(wide) and gap == Vector2(10, 10) and ground.encloses(scene.map_rect), "%d×%d 창: 지도가 꽉 차고 기록 버튼이 오른쪽 아래 구석" % [wide.x, wide.y])
	root.size = Vector2i(1152, 648)
	await _frames(3)
	var pill: Control = scene.find_child("ClockPill", true, false)
	var pill_mid: float = pill.global_position.x + pill.size.x / 2.0 if pill != null else -1.0
	_check(pill != null and pill.is_visible_in_tree() and absf(pill_mid - 576.0) <= 2.0 and pill.global_position.y < 40.0, "위 가운데 시계 알약 (가운데 %.0f)" % pill_mid)
	var abilities: Control = scene.find_child("Abilities", true, false)
	_check(abilities != null and abilities.is_visible_in_tree() and abilities.global_position.y > 590.0 and _button(scene, "Scent") != null and _button(scene, "Home").global_position.y > 560.0, "아래 능력 묶음 (C-118대로 4개) + 둥근 [귀환] (C-214: 오른쪽 아래)")
	NightMapLogic.abilities_override = null  # 기본값 (C-205): 지도 능력을 꺼 둠 → 버튼 묶음이 안 보이고 단축키도 안 먹음
	scene._refresh()
	await _frames(2)
	var blood_before: int = scene._night.blood_left()
	var key := InputEventAction.new()
	key.action = "ability_2"
	key.pressed = true
	Input.parse_input_event(key)
	await _frames(2)
	_check(not abilities.is_visible_in_tree() and _button(scene, "Home").is_visible_in_tree() and scene._night.blood_left() == blood_before, "지도 능력을 꺼 둠 (기본값): 능력 버튼 묶음이 안 보임 · [귀환]은 그대로 · 단축키 2가 안 먹음")
	NightMapLogic.abilities_override = true
	scene._refresh()
	await _frames(2)
	_check(abilities.is_visible_in_tree(), "스위치를 켜면 다시 보임")
	var log_button: Button = _button(scene, "LogButton")
	var log_panel: Control = scene.find_child("LogPanel", true, false)
	_check(log_button != null and log_button.global_position.x > 1050.0 and log_button.global_position.y > 590.0 and log_panel != null and not log_panel.visible, "오른쪽 아래 구석 기록 ≡ (기록 창은 접혀 있음)")
	_check(not (scene.find_child("PinPanel", true, false) as Control).visible and (scene.find_child("QuestPanel", true, false) as Control).visible and String(scene.quest_lines()).begins_with("★ "), "핀 창은 필요할 때만 · 할 일 줄은 늘 보임 (맨 위 ★, C-141)")
	var badge: LordLevel = scene.find_child("LordLevel", true, false) as LordLevel
	var badge_r: Rect2 = badge.get_global_rect() if badge != null else Rect2()
	_check(badge != null and badge.is_visible_in_tree() and badge_r.position.x < 40.0 and badge_r.end.y <= 648.0 and badge_r.end.y > 600.0
		and badge.level_label.text == "Lv %d" % int(gs.run.levels.get("lord", 1)) and badge.tooltip_text.begins_with("미라벨 Lv"), "왼쪽 아래 구석에 영주 레벨 패 (C-144, %s · %s)" % [badge_r, badge.tooltip_text if badge != null else "?"])
	var info_label: Label = scene.find_child("NightInfo", true, false) as Label
	_check(info_label != null and info_label.text.begins_with("1일 밤") and scene._blood_label.text == str(night.blood_left()) and info_label.tooltip_text.contains("오늘 얻은 것"), "왼쪽 위 작은 줄 (자세한 건 툴팁)")
	log_button.button_pressed = true
	await _frames(2)
	_check(log_panel.visible, "≡ → 기록 창 펼침")
	log_button.button_pressed = false
	var move := InputEventMouseMotion.new()
	move.position = scene._site_pos("w_t1")
	move.global_position = move.position
	root.push_input(move)
	await _frames(2)
	_check(scene._hover == "w_t1" and night.hover_lines("w_t1").size() == 2 and night.hover_lines("w_t1")[1].contains("도착"), "핀에 마우스 → 작은 상자 「이름 · 종류」 · 「n분 → 도착 시각」 (%s)" % [night.hover_lines("w_t1")])
	_check(scene._picked_path(night.movable_neighbors()) == ["castle", "w_t1"], "마우스를 댄 길만 금색")

	await _zoom_part(scene, night)

	# C-117 · C-309: 확대 4단계 (가까이 → 조금 멀리 → 둘레 → 전체 지도) · 전체 지도에서 거점 · 강한 몹 · 핵심부 아이콘은 안개 속에서도 집힘
	var near_gap: float = scene._site_pos("castle").distance_to(scene._site_pos("w_t1"))
	for step in [1, 2, 3]:
		await _key_action("open_map")
		_check(scene._zoom_step == step and (scene.find_child("ZoomName", true, false) as Label).text == scene.ZOOM_NAMES[step], "M → %s" % scene.ZOOM_NAMES[step])
	var full_gap: float = scene._site_pos("castle").distance_to(scene._site_pos("w_t1"))
	_check(scene._full_map and near_gap > full_gap * 4.0 and near_gap >= scene.SITE_RADIUS * 2.0, "확대 4단계: 가까이에선 자리 사이가 넓고 (%.0fpx) 전체 지도는 한눈에 (%.0fpx)" % [near_gap, full_gap])
	_check(_button(scene, "ZoomOut").disabled and not _button(scene, "ZoomIn").disabled, "전체 지도: [-]는 흐림")
	var all_in: bool = true
	for s in night.map.sites:
		all_in = all_in and scene.map_rect.has_point(scene._site_pos(String(s.id)))
	_check(all_in, "전체 지도: 모든 자리가 지도 칸 안")
	_check(scene._site_at(scene._site_pos("n_t23")) == "n_t23" and scene._site_at(scene._site_pos("w_t7")) == "w_t7" and not night.site_visible("n_t23") and scene._site_at(scene._site_pos("n_t22")) != "n_t22", "처음부터 보이는 아이콘 (핵심부 · 거점)은 안개 속이어도 살펴볼 수 있음 · 보통 자리는 안 집힘")
	scene._set_zoom(0)
	scene._look_home()
	await _frames(2)

	# C-085: 처음엔 성과 성 옆 칸만 보임 · 이웃을 한 번 누르면 바로 1.5초 날아감 → 도착하면 바로 전투 화면
	_check(night.site_visible("w_t1") and not night.site_visible("w_t2") and scene.get_node_or_null("MapView") != null, "성 옆 숲길만 보임 (약초 숲은 안개)")
	await _click(scene._site_pos("w_t2"))
	_check(scene._fly_to == "" and night.site == "castle", "안 보이는 자리를 눌러도 안 감")
	await _click(scene._site_pos("w_t1"))
	_check(scene._fly_to == "w_t1" and night.minutes == 0, "숲길 한 번 클릭 → 바로 날아가기 시작 (시계는 도착할 때)")
	await create_timer(1.0).timeout
	_check(night.site == "castle", "1.0초엔 아직 가는 중 (연출 1.5초)")
	await create_timer(0.6).timeout
	_check(night.site == "w_t1" and night.clock_text() == "18:30" and night.is_waiting_battle(), "도착: 숲길 · 18:30 (이동 30분) · 바로 전투")
	_check(_button(scene._pin_box, "Pin_fight") == null and _button(scene._pin_box, "Pin_leave") == null, "핀 창에 [싸운다] · 지나가기 버튼 없음")
	await create_timer(0.8).timeout
	await _frames(5)
	_check(current_scene.scene_file_path == "res://scenes/battle/dark_battle.tscn" and gs.field_encounter != null and gs.field_encounter.dark_kind == "prologue", "도착 → 확인 창 없이 전투 화면 (1일 밤 = 서장 종류 → 새 전투, C-203 3-다) (%s)" % current_scene.scene_file_path)
	# 이긴 것으로 치고 지도로
	gs.run.record_battle(DarkBattleLogic.from_encounter(gs.field_encounter, gs.run), gs.field_encounter)
	night.resolve_battle(BattleOutcome.Result.VICTORY)
	gs.field_encounter = null
	change_scene_to_file(gs.NIGHT_MAP_SCENE)
	await _frames(10)
	scene = current_scene
	_check(night.pin_at("w_t1").is_empty() and night.clock_text() == "19:00", "지도로 돌아옴: 핀 끝 · 19:00")
	_check(night.site_visible("w_t2") and night.movable_neighbors().has("w_t2") and night.movable_neighbors().has("castle"), "숲길의 이웃 (약초 숲 · 성)이 드러나 밝게")
	var home: Button = _button(scene, "Home")
	_check(home != null and home.text == "귀환 15분" and not (scene.find_child("PinPanel", true, false) as Control).visible, "[귀환 n분] — 지나온 길은 절반 · 끝낸 자리엔 핀 창 없음 (%s)" % (home.text if home else "?"))
	var shadow: Button = _button(scene, "Shadow")
	var scout: Button = _button(scene, "Scout")
	var blood_back: Button = _button(scene, "BloodReturn")
	_check(shadow != null and shadow.text.contains("그림자 걸음") and scout != null and scout.text.contains("박쥐 정찰") and blood_back != null and blood_back.text.contains("피의 귀환") and _button(scene, "Bat") == null and _button(scene, "Dark") == null, "능력 버튼 (C-118): 그림자 걸음 · 박쥐 정찰 · 피 냄새 · 피의 귀환")
	_check(scene._info.text.contains("사냥 연쇄"), "전투를 이긴 뒤 정보 줄에 사냥 연쇄 안내 (%s)" % scene._info.text)

	# 중단 저장에서 이어하기
	gs.save_suspend()
	_check(gs.load_run() and gs.night_map != null and gs.night_map.site == "w_t1" and gs.run_scene() == gs.NIGHT_MAP_SCENE, "이어하기: 중단 저장의 그 자리에서")
	_check(not FileAccess.file_exists(gs.suspend_path), "불러오면 중단 저장은 지워짐 (전투 되돌리기 방지)")
	change_scene_to_file(gs.run_scene())
	await _frames(10)
	scene = current_scene
	night = gs.night_map

	# 성을 누르면 귀환 확인 창 (C-307)
	var castle_at: String = night._castle()
	scene._click_site(castle_at)
	await _frames(3)
	var asked: bool = ConfirmBox.is_open() and (ConfirmBox.current.find_child("ConfirmQuestion", true, false) as Label).text.contains("성으로 돌아가시겠습니까")
	_check(asked and not night.returned, "지도의 성을 누르면 귀환 확인 창 (C-307)")
	var esc := InputEventKey.new()
	esc.keycode = KEY_ESCAPE
	esc.physical_keycode = KEY_ESCAPE
	esc.pressed = true
	root.push_input(esc)
	await _frames(3)
	_check(not ConfirmBox.is_open() and not night.returned, "Esc = 아니오: 밤이 이어짐")

	# R(귀환) → 보상 화면
	var r := InputEventAction.new()
	r.action = "map_return"
	r.pressed = true
	root.push_input(r)
	await _frames(3)
	var ask: bool = ConfirmBox.is_open() and (ConfirmBox.current.find_child("ConfirmQuestion", true, false) as Label).text.contains("성으로 돌아가시겠습니까")
	_check(ask, "R(귀환) → 확인 창 「오늘 밤 사냥을 끝내고 성으로 돌아가시겠습니까?」 (C-071)")
	var enter := InputEventKey.new()
	enter.keycode = KEY_ENTER
	enter.physical_keycode = KEY_ENTER
	enter.pressed = true
	root.push_input(enter)  # Enter = 예
	await create_timer(1.8).timeout
	await create_timer(1.2).timeout
	await _frames(5)
	_check(current_scene.scene_file_path == "res://scenes/ui/reward.tscn" and gs.night_map == null and not FileAccess.file_exists(gs.suspend_path),
		"귀환 → 보상 화면, 중단 저장 지움 (%s · 밤 지도 %s · 중단 저장 %s)" % [current_scene.scene_file_path, gs.night_map != null, FileAccess.file_exists(gs.suspend_path)])
	# 전리품 카드 (C-115 · C-267): 뒷면으로 깔렸다가 저절로 뒤집힘 (누를 것 없음)
	await create_timer(1.2).timeout
	var fronts: Array[Node] = current_scene.find_children("Spoil_*", "Button", true, false)
	_check(fronts.size() == 3 and current_scene.find_children("CardBack_*", "Button", true, false).is_empty(), "전리품 카드 3장이 저절로 앞면 (%d)" % fronts.size())
	_check(fronts.all(func(b: Node) -> bool: return b.find_child("KindBand", true, false) != null and (b.find_child("CardArt", true, false) as TextureRect).texture != null and (b.find_child("CardBody", true, false) as RichTextLabel).get_parsed_text() != ""), "앞면마다 종류 · 그림 · 효과")
	_check(not current_scene._loot_band.visible and not current_scene._party_band.visible, "고르는 동안에는 카드만 보임")
	# 전리품 카드 → 확인 창 (C-071 ④): 아니오면 다시 고름 · 예면 가져감
	var spoil: Button = null
	for b: Node in current_scene.find_children("Spoil_*", "Button", true, false):
		spoil = b
		break
	if spoil != null:
		var picks: int = gs.run.picks_left
		spoil.pressed.emit()
		await _frames(2)
		_check(ConfirmBox.is_open() and (ConfirmBox.current.find_child("ConfirmQuestion", true, false) as Label).text.contains("가져가시겠습니까") and gs.run.picks_left == picks, "전리품 카드 → 확인 창 「~를 가져가시겠습니까?」")
		(ConfirmBox.current.find_child("ConfirmNo", true, false) as Button).pressed.emit()
		await _frames(2)
		_check(not ConfirmBox.is_open() and gs.run.picks_left == picks and is_instance_valid(spoil), "아니오 → 다시 고름 (그대로)")
		spoil.pressed.emit()
		await _frames(2)
		(ConfirmBox.current.find_child("ConfirmYes", true, false) as Button).pressed.emit()
		await _frames(2)
		_check(gs.run.picks_left < picks or current_scene.scene_file_path != "res://scenes/ui/reward.tscn", "예 → 가져감 (남은 고르기 %d → %d)" % [picks, gs.run.picks_left])
	else:
		_check(false, "보상 화면에 전리품 카드")

	await _instant_part(gs)
	await _auto_part(gs)
	gs.delete_save()
	gs.clear_suspend()
	print("\n결과: %s (실패 %d)" % ["통과" if _failures == 0 else "실패", _failures])
	quit(1 if _failures > 0 else 0)


## 즉결 (C-163): 익숙한 땅의 해골 0 무리 → 도착 → [싸운다] / [즉결] → 결과 창만 (전투 화면 없음) · 밤 시계 +30분
func _instant_part(gs: Node) -> void:
	print("[즉결 (C-163)]")
	gs.start_new_run()
	gs.run.opening.skip()
	gs.run.prologue = false
	gs.run.night_index = 5
	gs.night_map = null
	change_scene_to_file(gs.NIGHT_MAP_SCENE)
	await _frames(10)
	var scene: Control = current_scene
	var night: NightMapLogic = gs.night_map
	night.flags["slain:w_t5"] = true  # 서 경계 강적 처치 → 서 1 ~ 7칸 익숙
	night.party_power = 99999.0
	night.pins = {"w_t1": {"kind": "beast", "site": "w_t1", "battles": ["wolf"], "level": 1, "enemy_first": [], "index": 0, "event": "", "done": false}}  # 영주 혼자라 늑대 하나 (혼자인 영주에게도 적이 덤빔, C-204 덧붙임 — 둘이면 짐)
	scene._refresh()
	_check(scene._familiar.has("w_t1") and not scene._familiar.has("e_t1"), "익숙해진 땅만 밝은 길 (서 1칸 O · 동 1칸 X)")
	var clock: int = night.minutes
	await _click(scene._site_pos("w_t1"))
	await create_timer(1.8).timeout
	await _frames(3)
	var instant: Button = _button(scene._pin_box, "Pin_instant")
	_check(night.site == "w_t1" and night.instant_asking() and instant != null and _button(scene._pin_box, "Pin_fight") != null and scene._pin_panel.visible, "도착 → [싸운다] / [즉결] 작은 창")
	if instant == null:
		return
	instant.pressed.emit()
	await _frames(3)
	var title: Label = scene.find_child("InstantTitle", true, false)
	_check(current_scene == scene and title != null and title.text == "싸우지 않고 승리" and scene.find_child("InstantLines", true, false) != null and scene.find_child("Loot_blood", true, false) == null, "[즉결] → 전투 화면 없이 결과 창 (늑대 하나의 피는 1/3이라 아직 0, 피 칸은 없음 · C-321)")
	_check(night.minutes >= clock + 60 and night.pin_at("w_t1").is_empty() and gs.run.hp.has("lord"), "밤 시계 이동 30분 + 전투 30분 · 핀 끝 · 영주 HP가 런에 (%s)" % night.clock_text())
	var ok: Button = _button(scene._pin_box, "InstantOk")
	if ok != null:
		ok.pressed.emit()
	await _frames(3)
	_check(not scene._instant_open and scene.find_child("InstantTitle", true, false) == null, "[확인] → 지도로")
	# 위험한 무리 (C-266): 가기 전에 확인 창 → 그만두면 제자리, 그래도 가면 이동
	night.pins["w_t2"] = {"kind": "beast", "site": "w_t2", "battles": ["wolf|wolf|wolf"], "level": 1, "enemy_first": [], "index": 0, "event": "", "done": false}
	night.party_power = 1.0
	scene._refresh()
	await _click(scene._site_pos("w_t2"))
	await _frames(2)
	_check(ConfirmBox.is_open() and scene._fly_to == "", "위험한 무리: 누르면 가기 전에 확인 창")
	if ConfirmBox.is_open():
		ConfirmBox.current.no_button.pressed.emit()
	await _frames(2)
	_check(not ConfirmBox.is_open() and night.site == "w_t1" and scene._fly_to == "", "[그만둔다] → 제자리")
	await _click(scene._site_pos("w_t2"))
	await _frames(2)
	if ConfirmBox.is_open():
		ConfirmBox.current.yes_button.pressed.emit()
	await _frames(2)
	_check(scene._fly_to == "w_t2", "[그래도 간다] → 이동")


## 자동 이동 (C-174): 먼 칸 첫 클릭 = 미리보기 · 같은 칸 다시 클릭 = 자동 이동 (한 칸 0.4초) · Esc = 취소
func _auto_part(gs: Node) -> void:
	print("[자동 이동 (C-174)]")
	gs.start_new_run()
	gs.run.opening.skip()
	gs.run.prologue = false
	gs.run.night_index = 5
	gs.night_map = null
	change_scene_to_file(gs.NIGHT_MAP_SCENE)
	await _frames(10)
	var scene: Control = current_scene
	var night: NightMapLogic = gs.night_map
	night.pins.clear()
	night.rules = night.rules.duplicate() as FieldRules
	night.rules.small_chance = ""  # 빈 칸 기습이 끼어들지 않게
	for at: String in ["w_t1", "w_t2", "w_t3"]:
		night.flags["seen:" + at] = true
	scene._refresh()
	scene._redraw()
	await _frames(2)
	await _click(scene._site_pos("w_t3"))
	var go: Button = _button(scene._pin_box, "AutoGo")
	_check(scene._fly_to == "" and night.site == "castle" and scene._preview_to == "w_t3" and go != null and go.text.begins_with("출발 (3칸"), "먼 칸 첫 클릭 → 미리보기 + [출발 (3칸 · 도착)] (%s)" % (go.text if go else "?"))
	var info: Label = scene.find_child("AutoInfo", true, false)
	_check(info != null and info.text.contains("3칸") and info.text.contains("1시간 30분"), "오른쪽 창: ○○까지 3칸 · 1시간 30분 → 도착 · 돌아오기 (%s)" % (info.text if info else "?"))
	var esc := InputEventAction.new()
	esc.action = "ui_cancel"
	esc.pressed = true
	scene._unhandled_input(esc)
	_check(scene._preview_to == "", "Esc → 미리보기 취소")
	await _click(scene._site_pos("w_t3"))
	await _click(scene._site_pos("w_t3"))
	_check(not scene._auto_path.is_empty() or scene._fly_to != "", "같은 칸 다시 클릭 → 자동 이동 시작 (확인 창 없음)")
	await create_timer(1.0).timeout
	await _frames(3)
	var more: Button = _button(scene._pin_box, "AutoContinue")
	_check(night.site == "w_t1" and scene._auto_path.is_empty() and more != null, "처음 들어선 영지 (서) → 첫 칸에서 멈춤 + [계속 가기] (%s)" % night.site)
	if more == null:
		return
	more.pressed.emit()
	await create_timer(1.2).timeout
	await _frames(3)
	_check(night.site == "w_t3" and night.clock_text() == "19:30" and scene._auto_path.is_empty(), "[계속 가기] → 남은 2칸 (0.4초씩) 도착 · 19:30 (한 칸씩 간 것과 같은 시간: %s)" % night.clock_text())
