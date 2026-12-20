extends SceneTree
## 실시간 전투 화면 (C-051): 시간이 흐름 → 적 칸 오른쪽 클릭 = 표적 → 동료 지휘 (C-156: T · F1 ~ F3 · 동료 왼쪽 클릭 = 지명) → Space 일시정지 + 카드 예약 →
## 풀리면 바로 나감 → Tab 1 → 2 → 3배 → A [자동]으로 끝까지 → 「이긴 이유」는 전투 기록에만 (C-103). 보스 전투는 [자동]이 꺼진 채 시작.
## 실행: Godot_v4.7.2-stable_win64_console.exe --path . --script res://tests/ui_battle_click.gd

const BATTLE_SCENE: String = "res://scenes/battle/battle.tscn"

var _failures: int = 0


func _initialize() -> void:
	ProjectSettings.set_setting("gui/timers/tooltip_delay_sec", 3600.0)
	create_timer(150.0).timeout.connect(func() -> void:
		print("FAIL 시간 초과 (150초)")
		quit(2))
	_run.call_deferred()


func _check(cond: bool, label: String) -> void:
	print("  %s %s" % ["ok  " if cond else "FAIL", label])
	if not cond:
		_failures += 1


func _key(code: Key) -> void:
	for pressed in [true, false]:
		var e := InputEventKey.new()
		e.physical_keycode = code
		e.keycode = code
		e.pressed = pressed
		root.push_input(e)
		await process_frame


func _click(view: Control, button: MouseButton) -> void:
	var pos: Vector2 = view.get_global_rect().get_center()
	var move := InputEventMouseMotion.new()
	move.position = pos
	move.global_position = pos
	root.push_input(move)
	await process_frame
	for pressed in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = button
		e.pressed = pressed
		e.position = pos
		e.global_position = pos
		root.push_input(e)
		await process_frame


func _wait_until(cond: Callable, seconds: float) -> bool:
	var waited: float = 0.0
	while not cond.call() and waited < seconds:
		await create_timer(0.1).timeout
		waited += 0.1
	return cond.call()


func _open(encounter_path: String) -> Node:
	var game_state: Node = root.get_node("GameState")
	game_state.run = null
	game_state.field_encounter = null
	game_state.selected_encounter = load(encounter_path)
	change_scene_to_file(BATTLE_SCENE)
	await process_frame
	await process_frame
	return current_scene


func _texts(node: Node) -> PackedStringArray:
	var list: PackedStringArray = []
	if node is Label:
		list.append((node as Label).text)
	elif node is Button:
		list.append((node as Button).text)
	for child in node.get_children():
		list.append_array(_texts(child))
	return list


func _run() -> void:
	root.size = Vector2i(1152, 648)  # headless 기본 창은 64×64라 그 밖 클릭이 버려짐
	var game_state: Node = root.get_node("GameState")
	game_state.battle_auto = false
	game_state.battle_speed = 2
	var turn_setting: bool = game_state.battle_turn_stop
	game_state.battle_turn_stop = false  # 아래 실시간 부분은 「영주 차례에 멈춤」 끔으로 (C-164 부분은 맨 끝)

	print("[시간이 흐름 · 표적]")
	var scene: Node = await _open("res://data/encounters/stage1_06.tres")
	var logic: BattleLogic = scene._logic
	_check(scene._cards.size() >= 2, "아래: 영주 카드 %d장 (크게 · 기울게)" % scene._cards.size())
	_check(scene.find_child("CompanionChip*", true, false) == null, "아래 동료 초상화 줄 없음 (대기 원은 발밑, C-094)")
	var enemy_x: float = 0.0
	var ally_x: float = 0.0
	for view: SlotView in scene._slot_views:
		if view.slot == 0:
			if view.team == BattleUnit.Team.ENEMY:
				enemy_x = view.global_position.x
			else:
				ally_x = view.global_position.x
	_check(ally_x < 576.0 and enemy_x > 576.0, "옆 모양: 아군 왼쪽 (%d) · 적 오른쪽 (%d)" % [ally_x, enemy_x])
	# C-096: 같은 편 칸의 몸 네모 (누르는 곳 = 몸 둘레 + 10)끼리 겹침 0, 5칸 모두 (빈 칸 자리도)
	var overlaps: int = 0
	var bodies: Array = []
	for view: SlotView in scene._slot_views:
		var r := Rect2(view.global_position + Vector2(view.size.x / 2.0 - SlotView.BODY_H * 0.5, SlotView.FOOT_Y - SlotView.BODY_H), Vector2(SlotView.BODY_H, SlotView.BODY_H)).grow(10.0)
		for other: Array in bodies:
			if other[0] == view.team and (other[1] as Rect2).intersects(r):
				overlaps += 1
		bodies.append([view.team, r])
	var titles: PackedStringArray = []
	var all_lv: bool = true
	for view: SlotView in scene._slot_views:
		if view.unit != null:
			titles.append(view.title_text())
			all_lv = all_lv and view.title_text().ends_with(" Lv%d" % view.unit.data.level)
	_check(all_lv and Array(titles).any(func(t: String) -> bool: return t.ends_with(" Lv1")), "이름표에 늘 「Lv n」, Lv1 적도 「Lv1」 (C-144: %s)" % ", ".join(titles))
	_check(bodies.size() == 10 and overlaps == 0, "칸끼리 안 겹침 (C-096): 몸 네모 %d개 · 같은 편 겹침 %d" % [bodies.size(), overlaps])
	var on_cards: int = 0
	for card: Control in scene._cards:
		for b: Array in bodies:
			if card.get_global_rect().intersects((b[1] as Rect2).grow(-10.0)):
				on_cards += 1
	_check(on_cards == 0, "칸 몸이 영주 카드와 안 겹침 (카드 %d장)" % scene._cards.size())
	var first_bar: BattleUnit = scene._boss_bar.unit
	_check(first_bar != null and first_bar.team == BattleUnit.Team.ENEMY, "맨 위 큰 HP 바: 시작은 맨 앞 적 (%s)" % (first_bar.get_display_name() if first_bar != null else "없음"))
	var flowed: bool = await _wait_until(func() -> bool: return logic.time >= 1.0, 5.0)
	_check(flowed, "시간이 흐름 (%.1f초)" % logic.time)
	var hit: bool = await _wait_until(func() -> bool: return logic.units.any(func(u: BattleUnit) -> bool: return u.team == BattleUnit.Team.ENEMY and u.hit_at > -1.0), 8.0)
	if hit:
		var last: BattleUnit = null
		for u: BattleUnit in logic.units:
			if u.team == BattleUnit.Team.ENEMY and (last == null or u.hit_at > last.hit_at):
				last = u
		await _wait_until(func() -> bool: return false, 0.1)
		_check(scene._boss_bar.unit == last or logic.focus_target != null, "큰 HP 바 = 가장 최근에 맞은 적 (%s)" % last.get_display_name())
	var enemy_view: SlotView = null
	for view: SlotView in scene._slot_views:
		if view.team == BattleUnit.Team.ENEMY and view.unit != null and view.unit.is_active():
			enemy_view = view
			break
	await _click(enemy_view, MOUSE_BUTTON_RIGHT)
	_check(logic.focus_target != null and logic.focus_target == enemy_view.unit, "적 칸 오른쪽 클릭 → 표적")
	await _click(enemy_view, MOUSE_BUTTON_RIGHT)
	_check(logic.focus_target == null, "다시 오른쪽 클릭 → 끔")

	print("[동료 지휘 (C-156)]")
	var bar: CommandBar = scene.find_child("CommandBar", true, false)
	var shown: bool = bar != null and bar.visible and bar.target_button.visible and bar.appoint_button.visible
	for b: Button in (bar.command_buttons.values() if bar != null else []):
		shown = shown and b.visible
	_check(shown, "지휘 줄: [표적] · 명령 3 · [지명] (동료 %d명 · 런 없음 = 다 열림)" % logic.units.filter(func(u: BattleUnit) -> bool: return u.team == BattleUnit.Team.PLAYER and not u.data.is_lord).size())
	var bar_hits: int = 0
	for b: Array in bodies:
		if bar != null and bar.get_global_rect().intersects(b[1] as Rect2):
			bar_hits += 1
	for card: Control in scene._cards:
		if bar != null and bar.get_global_rect().intersects(card.get_global_rect()):
			bar_hits += 1
	_check(bar_hits == 0, "지휘 줄이 칸 몸 · 카드와 안 겹침 (%s)" % (bar.get_global_rect() if bar != null else Rect2()))
	await _key(KEY_T)
	_check(scene._picking_target and enemy_view.targetable, "T = 표적 고르는 중 (적에 흐린 과녁)")
	await _click(enemy_view, MOUSE_BUTTON_LEFT)
	_check(logic.focus_target == enemy_view.unit and not scene._picking_target, "적 왼쪽 클릭 → 표적")
	await process_frame
	_check(enemy_view.focused, "표적 적 머리 위 과녁")
	var ally_view: SlotView = null
	for view: SlotView in scene._slot_views:
		if view.team == BattleUnit.Team.PLAYER and view.unit != null and not view.unit.data.is_lord and view.unit.is_active():
			ally_view = view
			break
	_check(ally_view != null and ally_view.ally_info.contains("→ 표적"), "동료 발밑 한 줄 「→ 표적」 (%s)" % (ally_view.ally_info if ally_view != null else ""))
	var before: BattleUnit = logic.focus_target
	await _key(KEY_T)
	await _key(KEY_T)
	_check(logic.focus_target != null and logic.focus_target != before, "고르는 중에 T 다시 = 다음 적 (%s)" % (logic.focus_target.get_display_name() if logic.focus_target != null else "없음"))
	await _key(KEY_ESCAPE)
	_check(not scene._picking_target, "Esc = 고르기 끝")
	logic.set_focus(null)
	await _key(KEY_F3)
	await process_frame
	_check(logic.command == BattleTypes.Stance.INTERRUPT and game_state.battle_command == BattleTypes.Stance.INTERRUPT, "F3 = 끊어라 (다음 전투에도 이어짐)")
	_check(ally_view.ally_info.begins_with("끊어라") and ally_view.sub_gold, "동료 발밑 = 명령 이름 (금색)")
	await _key(KEY_F3)
	_check(logic.command == -1 and game_state.battle_command == -1, "F3 다시 = 풀기")
	await _key(KEY_F1)
	_check(logic.command == BattleTypes.Stance.AGGRESSIVE, "F1 = 몰아쳐라")
	await _click(bar.command_buttons[BattleTypes.Stance.AGGRESSIVE], MOUSE_BUTTON_LEFT)
	_check(logic.command == -1, "[몰아쳐라] 버튼 다시 = 풀기")
	for u: BattleUnit in logic.units:
		u.cooldowns.clear()
	await _click(ally_view, MOUSE_BUTTON_LEFT)
	_check(scene._appoint_unit == ally_view.unit and scene._center_panel.visible, "동료 왼쪽 클릭 → 지명 목록 (%s)" % ally_view.unit.get_display_name())
	var stopped_at: float = logic.time
	await _wait_until(func() -> bool: return false, 0.4)
	_check(is_equal_approx(logic.time, stopped_at), "목록이 떠 있는 동안 전투 시간 멈춤")
	await _key(KEY_ESCAPE)
	_check(scene._appoint_unit == null, "Esc = 지명 취소")
	var picked: SkillData = null
	for skill: SkillData in ally_view.unit.get_skills():
		if skill.target != BattleTypes.Target.ENEMY_ONE and skill.target != BattleTypes.Target.ALLY_ONE and logic.appoint_skill_block(ally_view.unit, skill) == "":
			picked = skill
	if picked == null and not ally_view.unit.get_skills().is_empty():
		picked = ally_view.unit.get_skills()[0]
	if picked != null:
		scene._open_appoint_menu(ally_view.unit)
		scene._pick_appoint_skill(picked)
		if scene._appoint_skill != null:  # 대상이 필요한 스킬: 대상 클릭
			var target_view: SlotView = null
			for view: SlotView in scene._slot_views:
				if view.targetable:
					target_view = view
					break
			await _click(target_view, MOUSE_BUTTON_LEFT)
		_check(scene._appoint_unit == null and logic.appoint_left > 0.0 and ally_view.appoint_left > 0.0, "지명: %s「%s」 → 재사용 원 · 흰 테 번쩍" % [ally_view.unit.get_display_name(), picked.display_name])
		_check(bar.appoint_button.disabled, "[지명] 재사용 중 (6초)")
	game_state.battle_command = -1

	print("[일시정지 · 카드 예약 · 속도]")
	await _key(KEY_SPACE)
	var paused_at: float = logic.time
	await _wait_until(func() -> bool: return false, 0.5)
	_check(scene._paused and is_equal_approx(logic.time, paused_at), "Space = 일시정지 (시간 멈춤)")
	var drain: SkillData = logic.get_cards()[0]
	logic.get_lord().cooldowns.erase(drain)
	await _key(KEY_1)
	_check(scene._reserved.has(drain) and not logic.get_lord().cooldowns.has(drain), "멈춘 채 1 = 카드 예약 (아직 안 나감)")
	await _key(KEY_SPACE)
	_check(not scene._paused and logic.get_lord().cooldowns.has(drain), "풀리면 예약한 카드가 바로 나감")
	await _key(KEY_TAB)
	_check(game_state.battle_speed == 3 and scene._speed_button.text == "▶▶▶ 3배", "Tab = 속도 2 → 3배 (C-142)")
	await _key(KEY_TAB)
	_check(game_state.battle_speed == 1 and scene._speed_button.text == "▶ 1배", "Tab = 3 → 1배")
	await _key(KEY_TAB)
	_check(game_state.battle_speed == 2, "Tab = 1 → 2배")
	var all_text: String = " ".join(_texts(scene))
	_check(not all_text.contains("행동력") and not all_text.contains("도망 (") and not all_text.contains("턴 종료"), "화면에 행동력 · 도망 · 턴 종료가 없음")

	print("[자동 버튼]")
	await _key(KEY_A)
	_check(logic.auto_lord and game_state.battle_auto, "A = [자동] 켬")
	var over: bool = await _wait_until(func() -> bool: return scene._over, 90.0)
	_check(over and logic.get_result() == BattleLogic.Result.VICTORY, "[자동]으로 끝까지 → 승리 (%s)" % logic.time_text())
	_check(not scene._prompt_label.text.contains("이긴 이유") and not scene._prompt_label.text.contains("참가자 전원") and scene._log.get_parsed_text().contains("이긴 이유"),
		"결과 창엔 「이긴 이유」 · 「(참가자 전원)」 없음, [메뉴] 전투 기록에만 (C-103) (%s)" % scene._prompt_label.text.get_slice("\n", 0))

	var title: Label = scene.find_child("ResultTitle", true, false)
	_check(title != null and title.text == "전투 승리", "결과 머리 = 「전투 승리」")
	_check(scene.find_child("Loot_blood", true, false) != null, "전리품 = 그림 칸 (피 칸)")
	var cells: Array[Node] = scene.find_children("Loot_*", "", true, false)
	var blank: PackedStringArray = []
	for c: Node in cells:
		if c.get("icon") == null:
			blank.append(c.name)
	_check(cells.size() >= 3 and blank.is_empty(), "전리품 칸 %d개 모두 그림 (C-095)%s" % [cells.size(), "" if blank.is_empty() else " — 없음: " + ", ".join(blank)])

	print("[보스 전투는 자동이 꺼진 채]")
	scene = await _open("res://data/encounters/stage1_10.tres")
	_check(not scene._logic.auto_lord, "보스전: [자동] 꺼진 채 시작")
	var boss_unit: BattleUnit = scene._boss_bar.unit
	_check(boss_unit != null and boss_unit.data.tier == BattleTypes.Tier.BOSS, "보스전: 큰 HP 바 = 보스 고정")
	await _click(scene._pause_button, MOUSE_BUTTON_LEFT)
	_check(scene._paused and scene._menu_panel.visible, "[메뉴] = 일시정지 + 메뉴 창")
	await _click(scene._pause_button, MOUSE_BUTTON_LEFT)

	print("[잠긴 [자동] (C-163 익숙해진 땅)]")
	var locked: EncounterData = (load("res://data/encounters/stage1_06.tres") as EncounterData).duplicate()
	locked.auto_ok = false
	locked.auto_lock_text = "처음 걷는 땅 — 검문소 대장을 넘으면 이 땅의 사냥은 맡길 수 있습니다"
	game_state.battle_auto = true
	game_state.run = null
	game_state.field_encounter = null
	game_state.selected_encounter = locked
	change_scene_to_file(BATTLE_SCENE)
	await process_frame
	await process_frame
	scene = current_scene
	_check(not scene._logic.auto_lord and scene._auto_button.disabled and scene._auto_button.tooltip_text == locked.auto_lock_text and game_state.battle_auto,
		"익숙하지 않은 땅: [자동] 회색 · 툴팁 = 이유 · 켜 둔 값 (GameState)은 그대로")
	await _key(KEY_A)
	_check(not scene._logic.auto_lord and game_state.battle_auto and scene._notice_label.text.contains("검문소 대장"), "A 키 = 안 켜지고 알림 한 줄 (%s)" % scene._notice_label.text)
	scene = await _open("res://data/encounters/stage1_06.tres")
	_check(scene._logic.auto_lord and not scene._auto_button.disabled, "익숙한 땅 (잠기지 않은 전투)에 돌아오면 다시 켜짐")
	game_state.battle_auto = false

	print("[전투 앞 연출 (C-167 브람 구출)]")
	var enc: EncounterData = (load("res://data/encounters/stage1_06.tres") as EncounterData).duplicate()
	enc.intro = "bram_rescue"
	game_state.run = null
	game_state.field_encounter = null
	game_state.selected_encounter = enc
	change_scene_to_file(BATTLE_SCENE)
	await process_frame
	await process_frame
	scene = current_scene
	var intro: Control = scene.find_child("BattleIntro", true, false)
	var guest: BattleUnit = intro._unit("guest") if intro != null else null
	var lord_view: SlotView = scene._view_of(scene._logic.get_lord())
	_check(intro != null and not scene._card_box.visible and not scene._auto_button.is_visible_in_tree() and not scene._pause_button.is_visible_in_tree(), "연출 중: 카드 · [자동] · [메뉴] 숨김")
	_check(lord_view != null and not lord_view.visible and guest != null and guest.hp == guest.data.max_hp, "처음 화면: 영주 칸 비어 있음 · 브람 HP 가득")
	await _key(KEY_SPACE)
	await _wait_until(func() -> bool: return false, 0.6)
	_check(is_equal_approx(scene._logic.time, 0.0) and not scene._paused, "연출 동안 전투 시계 멈춤 · Space는 일시정지가 아님")
	await _key(KEY_ENTER)  # 해설: 글이 다 보이게 → 다음
	await _key(KEY_ENTER)
	await _wait_until(func() -> bool: return not intro._say.is_empty() and String(intro._say.who) == "bram", 5.0)
	_check(guest.hp == guest.data.max_hp - roundi(guest.data.max_hp * 0.3), "늑대가 물면 브람 HP 70%% (%d/%d)" % [guest.hp, guest.data.max_hp])
	await _click(scene.find_child("IntroSkip", true, false), MOUSE_BUTTON_LEFT)
	_check(guest.hp == guest.data.max_hp - roundi(guest.data.max_hp * 0.3) and lord_view.visible, "[건너뛰기]: 브람 HP 70% 그대로 (두 번 안 깎임) · 미라벨 나타남")
	var started: bool = await _wait_until(func() -> bool: return scene._intro == null, 4.0)
	_check(started and scene._card_box.visible and scene._auto_button.is_visible_in_tree() and lord_view.visible and is_equal_approx(lord_view.modulate.a, 1.0), "[건너뛰기] → 「전투 시작」 → 카드 · 버튼 보임 · 미라벨이 영주 칸에")
	var flows: bool = await _wait_until(func() -> bool: return scene._logic.time > 0.5, 4.0)
	_check(flows, "연출이 끝나면 싸움 시작 (%.1f초)" % scene._logic.time)
	game_state.selected_encounter = null
	game_state.battle_auto = false
	game_state.battle_speed = 1

	await _turn_stop_part(game_state)
	await _stalk_part(game_state)
	game_state.battle_turn_stop = turn_setting
	game_state.battle_auto = false
	game_state.battle_speed = 1

	print("\n결과: %s (실패 %d)" % ["통과" if _failures == 0 else "실패", _failures])
	quit(1 if _failures > 0 else 0)


## 영주 차례 멈춤 (C-164): 차례 패널 · 순서 띠 · 공격 Space · 적 클릭 · 기다리기 W · 카드는 차례에만 · 대상 고르기 시간 제한 없음 ·
## 멈춘 채 예약 = 다음 차례 · [자동] 켬 = 안 멈춤
func _turn_stop_part(game_state: Node) -> void:
	print("[영주 차례 멈춤 (C-164)]")
	game_state.battle_turn_stop = true
	game_state.battle_auto = false
	game_state.battle_speed = 3
	var scene: Node = await _open("res://data/encounters/stage1_06.tres")
	var logic: BattleLogic = scene._logic
	var lord: BattleUnit = logic.get_lord()
	var panel: TurnPanel = scene.find_child("TurnPanel", true, false)
	var strip: OrderStrip = scene.find_child("OrderStrip", true, false)
	_check(logic.turn_stop and panel != null and strip != null and panel.find_child("CommandBar", true, false) != null, "설정 켬 (기본): 차례 패널에 지휘 줄이 붙음 · 순서 띠")
	var turned: bool = await _wait_until(func() -> bool: return logic.lord_turn_open(), 6.0)
	_check(turned and panel.title_label.text == "영주 차례" and not panel.action("attack").disabled, "영주 박자 → 「영주 차례」 패널 · [공격] 켬 (%.1f초)" % logic.time)
	var lord_view: SlotView = scene._view_of(lord)
	_check(lord_view.turn_ring and scene._turn_shade.visible, "영주 발밑 금색 원 · 화면 가장자리 어둡게")
	_check(strip.visible and strip.entries.size() == 8 and strip.entries[0].unit == lord, "순서 띠 8칸 · 첫 칸 = 영주")
	var t: float = logic.time
	await _wait_until(func() -> bool: return false, 0.5)
	_check(is_equal_approx(logic.time, t), "차례 동안 전투 시간 멈춤")
	var hits: int = 0
	for card: Control in scene._cards:
		if panel.get_global_rect().intersects(card.get_global_rect()):
			hits += 1
	_check(hits == 0, "차례 패널이 카드와 안 겹침 (%s)" % panel.get_global_rect())
	# 미리보기: 무게 큰 카드에 마우스 → 영주 다음 자리가 공격보다 늦음
	var heavy: SkillData = null
	lord.cooldowns.clear()
	for card: SkillData in logic.get_cards():
		if card.weight >= 2:
			heavy = card
	scene._hover_action = "attack"
	var after_attack: Array[Dictionary] = scene._strip_preview()
	scene._hover_action = ""
	scene._hover_card = heavy
	var after_heavy: Array[Dictionary] = scene._strip_preview()
	scene._hover_card = null
	_check(heavy != null and _lord_at(after_heavy) > _lord_at(after_attack), "미리보기: 「%s」(무게 %d) 뒤 다음 차례 %.1f초 > 공격 뒤 %.1f초" % [heavy.display_name if heavy else "-", heavy.weight if heavy else 0, _lord_at(after_heavy), _lord_at(after_attack)])
	var foe_hp: int = 0
	for u in logic.units:
		if u.team == BattleUnit.Team.ENEMY:
			foe_hp += u.hp
	await _key(KEY_SPACE)
	_check(not logic.lord_turn_open() and not scene._paused, "Space = 공격 → 차례 끝 (일시정지 아님)")
	await _wait_until(func() -> bool: return false, 0.2)
	var after_hp: int = 0
	for u in logic.units:
		if u.team == BattleUnit.Team.ENEMY:
			after_hp += u.hp
	_check(after_hp < foe_hp and logic.time > t, "적이 맞고 시간이 다시 흐름")
	var cards: Array[SkillData] = logic.get_cards()
	lord.cooldowns.clear()
	_check(logic.card_block_reason(cards[0]) == BattleLogic.NOT_YOUR_TURN, "차례 사이: 카드 못 누름 (어둡게)")
	await _key(KEY_1)
	_check(not lord.cooldowns.has(cards[0]), "차례 사이 1 = 안 나감")
	# 다음 차례: 적 왼쪽 클릭 = 그 적에게 기본 공격
	await _wait_until(func() -> bool: return logic.lord_turn_open(), 6.0)
	var enemy_view: SlotView = null
	for view: SlotView in scene._slot_views:
		if view.team == BattleUnit.Team.ENEMY and view.unit != null and view.unit.is_active():
			enemy_view = view
	var hp_before: int = enemy_view.unit.hp
	await _click(enemy_view, MOUSE_BUTTON_LEFT)
	_check(not logic.lord_turn_open() and enemy_view.unit.hp < hp_before, "차례에 적 왼쪽 클릭 = 그 적 공격 (%s)" % enemy_view.unit.get_display_name())
	# 기다리기
	await _wait_until(func() -> bool: return logic.lord_turn_open(), 6.0)
	await _key(KEY_W)
	_check(not logic.lord_turn_open() and lord.wait_guard and is_equal_approx(lord.beat_timer, lord.data.beat * 0.5), "W = 기다리기 (다음 차례 박자 절반 · 피해 −20%%)")
	# 카드 대상 고르기: 시간 제한 없음 · Esc 취소 · 적 클릭
	await _wait_until(func() -> bool: return logic.lord_turn_open(), 6.0)
	lord.cooldowns.clear()
	var aimed: SkillData = null
	var key_index: int = 0
	for i in cards.size():
		if cards[i].target == BattleTypes.Target.ENEMY_ONE and cards[i].weight >= 1 and logic.card_block_reason(cards[i]) == "":
			aimed = cards[i]
			key_index = i
			break
	if aimed != null:
		await _key([KEY_1, KEY_2, KEY_3, KEY_4][key_index])
		await _wait_until(func() -> bool: return false, 0.8)
		_check(scene._pending_card == aimed and logic.lord_turn_open(), "카드 「%s」 = 대상 고르는 중 (0.8초 지나도 그대로)" % aimed.display_name)
		await _key(KEY_ESCAPE)
		_check(scene._pending_card == null and logic.lord_turn_open(), "Esc = 카드 취소 · 차례 그대로")
		await _key([KEY_1, KEY_2, KEY_3, KEY_4][key_index])
		var target_view: SlotView = null
		for view: SlotView in scene._slot_views:
			if view.targetable:
				target_view = view
		await _click(target_view, MOUSE_BUTTON_LEFT)
		_check(lord.cooldowns.has(aimed) and not logic.lord_turn_open(), "적 클릭 → 카드가 나감 · 차례 끝")
		var card_view: Control = scene._cards[key_index]
		await process_frame
		_check(card_view.turns_left > 0, "재사용 「%d차례」 표시 (%.1f초)" % [card_view.turns_left, card_view.wait_left])
	# 멈춘 채 예약 → 다음 차례에
	await _wait_until(func() -> bool: return not logic.lord_turn_open(), 2.0)
	scene._toggle_pause()
	lord.cooldowns.clear()
	var quick: SkillData = null
	var quick_i: int = 0
	for i in cards.size():
		if cards[i].target != BattleTypes.Target.ENEMY_ONE and cards[i].weight >= 1:
			quick = cards[i]
			quick_i = i
	if quick != null:
		await _key([KEY_1, KEY_2, KEY_3, KEY_4][quick_i])
		_check(scene._reserved.has(quick), "멈춘 채 카드 = 예약 (「%s」)" % quick.display_name)
		scene._toggle_pause()
		if logic.lord_turn_open():
			await process_frame
		await _wait_until(func() -> bool: return lord.cooldowns.has(quick), 6.0)
		_check(lord.cooldowns.has(quick) and scene._reserved.is_empty(), "예약 = 다음 영주 차례에 나감")
	else:
		scene._toggle_pause()
	# 설정 체크 · [자동] 켬 = 안 멈춤
	_check(scene.find_child("TurnStopSetting", true, false) != null, "[메뉴]에 「영주 차례에 멈춤」 설정")
	await _key(KEY_A)
	var t2: float = logic.time
	await _wait_until(func() -> bool: return false, 1.0)
	_check(logic.auto_lord and not logic.lord_turn_open() and logic.time > t2 + 1.0 and not panel.title_label.visible and not strip.visible, "[자동] 켬 = 안 멈춤 · 차례 부분 · 순서 띠 숨김 (지휘 줄은 남음)")
	game_state.battle_auto = false


func _lord_at(plan: Array[Dictionary]) -> float:
	for e in plan:
		if e.unit.data.is_lord:
			return float(e.at_sec)
	return -1.0


## 사냥 접근 (C-165): 그림자 차례 화면 · 키 1 ~ 5 · 적 클릭 물기 → 선제 · 들킴 → 기습당함 · [자동] · 설정이면 건너뜀
func _stalk_part(game_state: Node) -> void:
	print("[사냥 접근 (C-165)]")
	game_state.battle_turn_stop = true
	game_state.battle_auto = false
	game_state.battle_speed = 1
	var skip_setting: bool = game_state.stalk_skip
	game_state.stalk_skip = false
	var enc: EncounterData = (load("res://data/encounters/stage1_02.tres") as EncounterData).duplicate()
	enc.stalk = true
	enc.shadow = true
	enc.stalk_seed = 7
	game_state.run = null
	game_state.field_encounter = null
	game_state.selected_encounter = enc
	change_scene_to_file(BATTLE_SCENE)
	await process_frame
	await process_frame
	var scene: Node = current_scene
	var logic: BattleLogic = scene._logic
	var view: Node = scene.find_child("StalkView", true, false)
	var panel: TurnPanel = scene.find_child("StalkPanel", true, false)
	_check(view != null and panel != null and not scene._card_box.visible and panel.action("approach") != null, "보통 무리: 전투 화면이 어둡게 열리고 그림자 차례 패널 (카드 줄 숨김)")
	await _wait_until(func() -> bool: return false, 0.4)
	_check(is_equal_approx(logic.time, 0.0), "접근 동안 전투 시간이 안 흐름")
	_check(panel.action("bite").disabled and not panel.action("approach").disabled, "거리 3: [몰래 문다] 어둡게 · [다가가기] 켬")
	for i in 3:
		await _key(KEY_1)
	var stalk: StalkLogic = scene._stalk
	_check(stalk != null and stalk.distance == 0 and stalk.alert == 0.0 and panel.action("approach").disabled, "1 × 3 = 거리 0 · 그림자 걸음이라 들킴 0")
	await _key(KEY_5)
	var foes: Array[BattleUnit] = scene._active_enemies()
	var target: SlotView = scene._view_of(foes[0])
	_check(scene._stalk_picking and target.targetable, "5 = 물 적 고르기 (보통 적에 표시)")
	await _click(target, MOUSE_BUTTON_LEFT)
	_check(scene._stalk == null and logic.ambush and not logic.enemy_first and scene._active_enemies().size() == foes.size() - 1, "늑대를 물면 하나 빠지고 선제로 시작 (%d → %d)" % [foes.size(), scene._active_enemies().size()])
	_check(scene._card_box.visible and scene.find_child("StalkView", true, false) == null or (scene.find_child("StalkView", true, false) as Node).is_queued_for_deletion(), "접근 화면이 닫히고 카드 줄이 돌아옴")
	var flows: bool = await _wait_until(func() -> bool: return logic.time > 0.0 or logic.lord_turn_open(), 4.0)
	_check(flows, "싸움 시작")
	# 들킴
	var hot: EncounterData = enc.duplicate()
	hot.shadow = false
	hot.stalk_alert = 95.0
	game_state.selected_encounter = hot
	change_scene_to_file(BATTLE_SCENE)
	await process_frame
	await process_frame
	scene = current_scene
	await _key(KEY_1)
	_check(scene._stalk == null and scene._logic.enemy_first and not scene._logic.ambush, "들킴 바 100%: 「들켰다!」 → 적이 먼저 (기습당함)")
	# [자동] · 설정 = 건너뜀
	game_state.battle_auto = true
	game_state.selected_encounter = enc
	change_scene_to_file(BATTLE_SCENE)
	await process_frame
	await process_frame
	scene = current_scene
	_check(scene._stalk == null and scene._logic.ambush, "[자동]이 켜진 채 = 접근 건너뜀 (그림자 걸음이면 선제)")
	game_state.battle_auto = false
	game_state.stalk_skip = true
	var plain: EncounterData = enc.duplicate()
	plain.shadow = false
	game_state.selected_encounter = plain
	change_scene_to_file(BATTLE_SCENE)
	await process_frame
	await process_frame
	scene = current_scene
	_check(scene._stalk == null and not scene._logic.ambush and not scene._logic.enemy_first and scene.find_child("StalkSkipSetting", true, false) != null, "설정 「사냥 접근 건너뛰기」 = 건너뜀 (보통 무리 = 먼저 공격)")
	game_state.stalk_skip = skip_setting
	game_state.selected_encounter = null
