extends SceneTree
## 폐허 영지 화면 (C-210): 승급 의식 버튼 → 땅이 넓어지는 연출 (끝까지 · 건너뛰기) → 새 갈림길에서 출정 연출 → 밤 지도.
## 실행: Godot --headless --path . --fixed-fps 20 --script res://tests/ui_land_click.gd

var _failures: int = 0


func _init() -> void:
	_run.call_deferred()


func _check(ok: bool, text: String) -> void:
	print("  %s %s" % ["ok  " if ok else "FAIL", text])
	if not ok:
		_failures += 1


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _click(pos: Vector2) -> void:
	for pressed: bool in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = pressed
		e.position = pos
		e.global_position = pos
		root.push_input(e)
		await process_frame


func _cross_point(scene: Control) -> Vector2:
	var at: Vector2 = Vector2(scene._t.map.portal_rect().position) + Vector2(2, 1)
	scene._grid.focus_cell(at)
	return scene._grid.global_position + scene._grid.cell_to_screen(at)


## 떠 있는 글 장면 (단계 이야기 등)을 닫음 — 여기선 안 봄
func _close_story(scene: Control) -> void:
	await _frames(3)
	while is_instance_valid(scene._cutscene):
		scene._cutscene.finished.emit()
		await _frames(3)


## 승급 조건을 낮추고 영주 집 창의 「승급 의식」을 누름
func _rise(scene: Control) -> void:
	var t: TerritoryLogic = scene._t
	var easy: Array = t.rules.stage_up.duplicate(true)  # 조건은 test_territory_logic에서 봄, 여기선 연출만
	easy[t.stage - 1] = {"residents": 1}
	t.rules.stage_up.assign(easy)
	scene._select_castle()
	await _frames(3)
	var up: Button = scene.find_child("StageUpButton", true, false)
	_check(up != null and not up.disabled, "「승급 의식」을 누를 수 있음 (%s)" % t.stage_up_block_reason())
	if up != null:
		up.pressed.emit()
	await _frames(2)


func _run() -> void:
	root.size = Vector2i(1152, 648)
	var gs: Node = root.get_node("GameState")
	OpeningCutscene.skip_next = true
	gs.start_new_run()
	gs.run.territory.rules = gs.run.territory.rules.duplicate()
	change_scene_to_file(gs.run_scene())
	await _frames(10)
	var scene: Control = current_scene
	if is_instance_valid(scene._talk):
		scene._talk.get_parent().queue_free()
		scene._talk = null
	scene._report_box.visible = false
	gs.guide_set_on(false)
	gs.first_guide.clear()
	var t: TerritoryLogic = scene._t
	t.roof_wish = -1
	t.life.next_wish = 1 << 30
	t.gate.arrive_wanderers()
	t.gate.accept_wanderers()

	await _close_story(scene)

	print("[1단계 땅]")
	var cross1: Rect2i = t.map.portal_rect()
	var ring := Vector2i(-1, -1)
	for x in range(t.map.castle_rect().end.x, t.map.size().x):
		if ring.x < 0 and t.map.land_stage(Vector2i(x, 30)) == 2:
			ring = Vector2i(x, 30)
	_check(t.stage == 1 and t.base_ground(ring) == "N", "2단계 땅 %s은 아직 어두운 숲" % ring)
	scene._grid.focus_cell(Vector2(ring))
	await _click(scene._grid.global_position + scene._grid.cell_to_screen(Vector2(ring) + Vector2(0.5, 0.5)))
	_check(scene._prompt.text.contains("승급하면"), "어두운 숲을 누르면 까닭 한 줄 (%s)" % scene._prompt.text)

	print("[승급 의식 → 연출]")
	var zoom: float = scene._grid.zoom_px
	await _rise(scene)
	var before: Array = GridProbe.land_count(scene)  # 땅은 승급 때 이미 열림 → 연출은 아무것도 안 바꿔야 함
	_check(t.stage == 2 and is_instance_valid(scene._map_scene) and float(scene._land_fx.t) == 0.0, "의식 → 2단계 · 연출 시작 (숲은 그대로에서)")
	_check(t.base_ground(ring) != "N" and t.map.portal_rect().position.y > cross1.position.y, "땅은 이미 열림 · 갈림길은 더 남쪽 (%s → %s)" % [cross1.position, t.map.portal_rect().position])
	_check(scene._window_open() or scene._windows_up(), "연출 동안 시계가 멈춤")
	var m: MapCutscene = scene._map_scene
	_check(scene._land_fx.floor != null and not (scene._land_fx.sinks as Array).is_empty() and float(scene._land_fx.d0) < float(scene._land_fx.d1), "꺼질 나무 %d그루 · 물결 %.1f → %.1f칸 (C-308)" % [(scene._land_fx.sinks as Array).size(), float(scene._land_fx.d0), float(scene._land_fx.d1)])
	var real_tree: bool = false
	for sink: Dictionary in scene._land_fx.sinks:
		real_tree = real_tree or t.map.land_stage(sink.cell) != 2 or t.base_ground(sink.cell) == "F"
	_check(not real_tree, "꺼지는 것은 새로 열리는 땅의 숲 나무뿐 (진짜 나무 자리는 뺌)")
	var board: String = "_board" if t.quest_board.is_up() else ""  # 의뢰 게시판이 붙었으면 「_board」 그림 (C-336)
	_check(scene._grid.lord_house_art(t) == "castle" + board and scene._grid.lord_house_art(t, 1) == "manor" + board and scene._grid.lord_house_art(t, 3) == "castle_3" + board and PixelArt.td_building("castle_3") != null, "영주 집 그림: 큰 집 → 성 → 밤의 성")
	t.quest_board.built_before = not t.quest_board.is_up()
	var flip: String = "_board" if t.quest_board.is_up() else ""
	_check(flip != board and scene._grid.lord_house_art(t, 1) == "manor" + flip and scene._grid.lord_house_art(t) == "castle" + flip, "승급 연출의 옛 그림 · 새 그림 모두 게시판이 이어짐 (C-336)")
	t.quest_board.built_before = false
	var middle: bool = false
	var shook: bool = false
	var early: bool = false  # 물결이 옛 경계에서 바로 출발 (첫 0.5초 안에 걷히는 칸이 있음)
	var building: bool = false
	var shake_in_say: bool = false
	for i in 2400:
		if not is_instance_valid(m) or m._done:
			break
		if not m._say.is_empty():
			shake_in_say = shake_in_say or scene._grid.shake != Vector2.ZERO
			m._advance_say()
		var now: float = float(scene._land_fx.get("t", 1.0))
		middle = middle or (now > 0.2 and now < 0.8 and GridProbe.veil(scene, t.map.portal_rect().position) > 0.0)
		shook = shook or scene._grid.shake != Vector2.ZERO
		if now > 0.0 and now * StageUpScene.LAND_SECONDS < 0.5:
			early = early or GridProbe.any_open(scene, 2)
		var house: float = float(scene._land_fx.get("house", 0.0))
		building = building or (house > 0.3 and house < 0.7)
		await _frames(1)
	_check(shook and not shake_in_say, "연출 동안 지도가 흔들림 · 대사 중엔 안 흔들림 (C-308)")
	_check(early, "빛이 옛 경계에서 바로 출발 (0.5초 안에 걷히는 칸이 있음)")
	_check(building, "영주 집이 지어지는 단계가 있음 (house 0 → 1)")
	_check(scene._grid.shake == Vector2.ZERO, "끝나면 흔들림 0")
	await _frames(3)
	_check(middle, "가운데부터 차례로 걷힘 (갈림길 쪽은 아직 숲인 때가 있음)")
	_check(not is_instance_valid(scene._map_scene) and scene._land_fx.is_empty() and scene._grid.zoom_px == zoom and scene._ui_root.visible, "끝나면 보던 확대 · 화면으로")

	_check(GridProbe.land_count(scene) == before, "연출 전후 나무 · 돌 칸 수가 같음 (그림만, %s)" % [before])
	_check(float(scene._land_fx.get("house", 1.0)) == 1.0 and scene._grid.lord_house_art(t) == "castle" + board, "끝난 뒤 영주 집 = 성")

	print("[3단계: 문장 메뉴의 승급 의식 · 흔들림 끔 · 건너뛰기]")
	var easy: Array = t.rules.stage_up.duplicate(true)
	easy[t.stage - 1] = {"residents": 1}
	t.rules.stage_up.assign(easy)
	scene._hud.toggle_popup("castle", scene._ui_root, false, scene._hud._castle_popup)
	await _frames(3)
	var ritual: Button = scene.find_child("StageUp", true, false)
	_check(ritual != null and not ritual.disabled, "문장 메뉴에 「승급 의식」")
	gs.fx_shake = false
	if ritual != null:
		ritual.pressed.emit()
	await _frames(2)
	_check(t.stage == 3 and is_instance_valid(scene._map_scene), "문장 메뉴로 승급해도 3단계 연출 (C-308)")
	var still: bool = true
	for i in 600:
		if float(scene._land_fx.get("t", 0.0)) > 0.3:
			break
		if not (scene._map_scene as MapCutscene)._say.is_empty():
			(scene._map_scene as MapCutscene)._advance_say()
		still = still and scene._grid.shake == Vector2.ZERO
		await _frames(1)
	_check(still and float(scene._land_fx.get("t", 0.0)) > 0.3, "「화면 흔들림」을 끄면 숲이 걷혀도 안 흔들림")
	gs.fx_shake = true
	for i in 40:  # 흔들리기 시작할 때까지
		if scene._grid.shake != Vector2.ZERO:
			break
		await _frames(1)
	_check(scene._grid.shake != Vector2.ZERO, "다시 켜면 흔들림")
	(scene._map_scene as MapCutscene).skip()
	await _frames(5)
	_check(scene._grid.shake == Vector2.ZERO, "건너뛰어도 흔들림 0")
	_check(not is_instance_valid(scene._map_scene) and scene._land_fx.is_empty(), "건너뛰기 → 바로 넓어진 땅")

	print("[18:00 갈림길 → 걸어 나감 → 밤 지도]")
	var goer: String = gs.run.add_hunter(2, "archer", "브람", "h_bram")  # 이름 있는 동료 둘, 한 명만 파티 (C-279)
	var stayer: String = gs.run.add_hunter(1, "warrior", "브란", "h_brann")
	gs.run.sync_companions_to_territory()
	scene._fast_to_dusk()
	await _frames(3)
	gs.first_guide.clear()
	t.gate.applicants.clear()
	await _close_story(scene)
	scene._report_box.visible = false
	_check(scene.gate_lit(), "횃불이 켜짐")
	gs.run.party_pick.assign([goer])
	var who: Array = gs.run.next_party().map(func(u: UnitData) -> String: return u.id)
	_check(who.has(goer) and not who.has(stayer), "(준비) 한 명만 파티 %s" % [who])
	scene._refresh()
	await _frames(5)
	var bodies: Dictionary = scene._people._bodies
	_check(bodies.has("h:" + goer) and bodies.has("h:" + stayer), "출정 전: 영지에 동료 둘 다 보임")
	await _click(_cross_point(scene))
	_check(ConfirmBox.is_open(), "갈림길 → 확인 창")
	var yes: Button = ConfirmBox.current.find_child("PortalYes", true, false) if ConfirmBox.is_open() else null
	if yes != null:
		yes.pressed.emit()
	await _frames(5)
	_check(is_instance_valid(scene._departure) and current_scene == scene, "[예] → 바로 넘어가지 않고 걸어 나감")
	var fx: DepartureFx = scene._departure
	if fx != null:  # C-288: 고른 사람 그대로 · 이름 없는 동료는 직업이 같은 관리인 그림
		_check(Array(fx.party) == who and fx._art(goer).resource_path.get_file() == "h_bram.png" and fx._art(stayer).resource_path.get_file() == "h_brann.png", "걸어 나가는 사람 = 고른 파티, 저마다 자기 그림")
		for job: String in ["warrior", "healer"]:
			var plain: String = gs.run.add_hunter(1, job, "누군가")
			var art: String = fx._art(plain).resource_path
			_check(art != "" and not art.contains("residents/"), "이름 없는 %s → 관리인 그림 (%s)" % [job, art.get_file()])
			gs.run.dismiss_hunter(plain)
	scene._people.queue_redraw()
	await _frames(2)
	bodies = scene._people._bodies
	_check(not bodies.has("h:" + goer) and bodies.has("h:" + stayer), "연출 중: 나가는 동료는 영지 쪽 그림이 없음 · 남는 동료는 그대로 (C-279)")
	_check(scene._t.logistics.agents.has("h:" + goer), "영지 기록 (agents)은 그대로")
	var minute: float = scene._minute
	await _frames(5)
	_check(scene._minute == minute, "걷는 동안 시계가 멈춤")
	for i in 3000:
		if current_scene != scene:
			break
		await _frames(1)
	await _frames(5)
	_check(current_scene != null and current_scene.scene_file_path == gs.NIGHT_MAP_SCENE, "→ 밤 지도")
	gs.delete_save()
	print("\n결과: %s (실패 %d)" % ["통과" if _failures == 0 else "실패", _failures])
	quit(1 if _failures > 0 else 0)


class GridProbe:
	## 그 단계에 새로 열린 칸 가운데 벌써 걷히기 시작한 칸이 있나
	static func land_count(scene: Control) -> Array:
		var trees: int = 0
		var rocks: int = 0
		var size: Vector2i = scene._t.map.size()
		for y in size.y:
			for x in size.x:
				var ch: String = scene._t.base_ground(Vector2i(x, y))
				trees += int(ch == "F")
				rocks += int(ch == "R")
		return [trees, rocks, scene._t.stage]

	static func any_open(scene: Control, stage: int) -> bool:
		var size: Vector2i = scene._t.map.size()
		for y in range(0, size.y, 2):
			for x in range(0, size.x, 2):
				if scene._t.map.land_stage(Vector2i(x, y)) == stage and veil(scene, Vector2i(x, y)) < 1.0:
					return true
		return false

	static func veil(scene: Control, cell: Vector2i) -> float:
		return scene._grid.veil(scene._t, cell, scene._land_fx) if not scene._land_fx.is_empty() else 0.0
