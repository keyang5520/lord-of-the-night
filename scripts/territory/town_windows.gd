class_name TownWindows
extends RefCounted
## 영지 화면 가운데에 뜨는 창 열기: 서재 · 상점 · 창고 · 금고 · 연구 · 대장간 · 제단 · 일지 · 낮 지도 · 퀘스트


## 플레이어가 답하거나 끝까지 봐야 하는 것이 떠 있나 (사건 · 결산 · 확인 · 넘친 물건 · 대화 · 연출 · 보상 고르기 · 벼리는 장면).
## 저절로 뜨는 것은 이것이 끝나기를 기다림 (부르는 쪽이 0.5초마다 또는 매 프레임 다시 봄)
static func answer_up(scene: TerritoryScene) -> bool:
	if scene.modal_up() or scene.report_box.visible or GameStore.now.guide_busy() or is_instance_valid(scene.quest_reward):
		return true
	if scene.scene_up():
		return true
	return is_instance_valid(scene.smithy_screen) and scene.smithy_screen.forging()


## 새로 뜨는 사건 · 대화 앞에 자리를 비움: 둘러보려고 열어 둔 창을 모두 닫음. 답을 기다리는 창 (answer_up)은 건드리지 않음.
## 층이 서로 달라 (영지 2 · 대화 20 · 큰 창 30) 그냥 띄우면 새것이 옛 창 밑에 깔림
static func make_room(scene: TerritoryScene) -> void:
	scene.hud.close_popup()
	var smithy: SmithyScreen = scene.smithy_screen if is_instance_valid(scene.smithy_screen) and not scene.smithy_screen.forging() else null
	for window: Variant in [scene.day_map, scene.research_screen, scene.storage_screen, scene.vault_screen, scene.journal, scene.quest_window, scene.shop_screen, smithy]:
		if is_instance_valid(window) and not (window as Node).is_queued_for_deletion():
			(window as Node).call("close")
	if scene.lord_menu != null and scene.lord_menu.is_open():
		scene.lord_menu.close()
	if scene.picker != null and scene.picker.visible:
		scene.picker.hide_list()
	if is_instance_valid(scene.wall_box):
		scene.cellar.selected = ""
		scene.wall_box.queue_free()
	if scene.tabs != null and scene.tabs.active != "":
		scene.tabs.toggle("")
	if scene.selection_open():
		scene.close_selection()


## 6일의 「식탁 연습」 줄: 낮에 눌러 미리 할 수도 있음. 지금 못 하면 까닭을 한 줄로
static func press_study(scene: TerritoryScene) -> void:
	var why: String = scene.terr.audit.study_block(scene.terr.day)
	if why != "":
		scene.prompt.text = "식탁 연습: %s" % why
	elif not open_study(scene):
		scene.prompt.text = "하던 이야기부터 마치고 하세요"


## 연습 장면을 엶 (감찰 전날 해 질 녘엔 저절로, EveningFlow). 못 열면 false
static func open_study(scene: TerritoryScene) -> bool:
	if scene.terr.audit.study_block(scene.terr.day) != "" or not scene.calm():
		return false
	scene.study_maker = AuditScene.new(scene, scene.terr)
	scene.play_map_scene(scene.study_maker.practice(), func() -> void:
		scene.study_maker = null
		scene.refresh())
	return true


## 상점 화면 (C-086 5장). 문 닫은 시간엔 한 줄만. tab "sell"이면 팔기 탭으로 (넘친 물건 창에서), "deal"이면 의뢰 탭으로 (할 일 상자에서, C-298)
static func open_shop(scene: TerritoryScene, tab: String = "buy") -> void:
	if is_instance_valid(scene.shop_screen):
		return
	if not scene.terr.shop.is_open():
		scene.prompt.text = "문이 닫혔습니다. 내일 아침에 오시지요."
		return
	scene.hud.close_popup()
	var layer := CanvasLayer.new()
	layer.layer = 30  # 넘친 물건 창 · 안내 고리보다 위, 확인 창(90)보다 아래
	scene.add_child(layer)
	scene.shop_screen = ShopScreen.new()
	scene.shop_screen.bright = true  # 낮 영지 상점 (C-216)
	scene.shop_screen.setup(scene.terr, tab)
	scene.shop_screen.traded.connect(func() -> void:
		scene.the_run.gear_rack.collect_bought_gear()
		scene.refresh())
	scene.shop_screen.said.connect(scene.add_event)  # 납품 계약 (C-187)
	scene.shop_screen.closed.connect(func() -> void:
		layer.queue_free()
		scene.shop_screen = null
		if scene.modal_kind == "overflow":
			scene.show_overflow()
		scene.refresh())
	layer.add_child(scene.shop_screen)


## 의뢰 게시판 (C-336): 상점처럼 영지 위에 (CanvasLayer 30), 열려 있는 동안 시계 멈춤. start = 고른 채로 열 의뢰 (sq_b_… · sq_rc_…)
static func open_quests(scene: TerritoryScene, start: String = "") -> void:
	if scene.windows_up() or not scene.terr.quest_board.is_up():
		return
	scene.hud.close_popup()
	var layer := CanvasLayer.new()
	layer.layer = 30
	scene.add_child(layer)
	scene.quest_window = QuestWindow.new()
	scene.quest_window.setup(scene.terr, start)
	scene.quest_window.changed.connect(scene.refresh)
	scene.quest_window.said.connect(scene.add_event)
	scene.quest_window.closed.connect(func() -> void:
		layer.queue_free()
		scene.quest_window = null
		scene.refresh())
	layer.add_child(scene.quest_window)


## 게시판에서 온 서브 (받은 의뢰 · 손님방 사람의 부탁)인가
static func on_board(id: String) -> bool:
	return id.begins_with("sq_b_") or id.begins_with("sq_rc_")


## 할 일 줄의 서브 하나: 게시판 일이면 게시판 창, 나머지는 일지
static func open_side(scene: TerritoryScene, id: String) -> void:
	if on_board(id) and scene.terr.quest_board.is_up():
		open_quests(scene, id)
	else:
		open_journal(scene, id)


## 창고 창 (C-140): 상점처럼 영지 위에 (CanvasLayer 30), 열려 있는 동안 시계 멈춤. 여는 곳 = 창고 건물 창 [창고] 탭 (C-188) · 영주 집 보관함 · 자원 바 · I 키
static func open_storage(scene: TerritoryScene, res: String = "") -> void:
	if is_instance_valid(scene.storage_screen):
		return
	scene.hud.close_popup()
	var layer := CanvasLayer.new()
	layer.layer = 30
	scene.add_child(layer)
	scene.storage_screen = StorageWindow.new()
	scene.storage_screen.setup(scene.terr, res)
	scene.storage_screen.changed.connect(scene.refresh)
	scene.storage_screen.closed.connect(func() -> void:
		layer.queue_free()
		scene.storage_screen = null
		scene.refresh())
	scene.storage_screen.shop_requested.connect(func() -> void:
		scene.storage_screen.close()
		open_shop(scene, "sell"))

	layer.add_child(scene.storage_screen)
	GameStore.now.first("first_storage", "DropButton")  # 처음 엶 (고리 = [버리기])


## 금고 창 (C-205): 자원 바의 금화 칸
static func open_vault(scene: TerritoryScene) -> void:
	if scene.windows_up() or scene.report_box.visible or scene.guide_flow.hard_active():
		return
	scene.hud.close_popup()
	var layer := CanvasLayer.new()
	layer.layer = 30
	scene.add_child(layer)
	scene.vault_screen = VaultWindow.new()
	scene.vault_screen.setup(scene.terr, scene.day_done)
	scene.vault_screen.changed.connect(scene.refresh)
	scene.vault_screen.closed.connect(func() -> void:
		layer.queue_free()
		scene.vault_screen = null
		scene.refresh())
	layer.add_child(scene.vault_screen)


## 영지 위 가운데 창이 열려 있나 (금고 · 의뢰 게시판 · 창고 · 대장간 · 일지 · 퀘스트 보상 · 낮 지도): 시계 멈춤 · 키는 그 창이
## 제 어둠막이 없는 가운데 창 (영주 메뉴 · 상태창 · 보고 · 포탈 · 영지민 관리)이 떠 있나
static func center_window_up(scene: TerritoryScene) -> bool:
	return scene.lord_menu.window.visible or scene.lord_menu.status.visible or scene.report_box.visible or scene.portal_box.visible or scene.manager.visible


## 연구 창: 가운데 큰 창 (시계 멈춤)
static func open_research(scene: TerritoryScene) -> void:
	if scene.windows_up() or not scene.terr.research.open:
		return
	scene.terr.research.unseen = false
	scene.hud.close_popup()
	var layer := CanvasLayer.new()
	layer.layer = 30
	scene.add_child(layer)
	scene.research_screen = ResearchWindow.new()
	scene.research_screen.setup(scene.terr)
	scene.research_screen.changed.connect(scene.refresh)
	scene.research_screen.closed.connect(func() -> void:
		layer.queue_free()
		scene.research_screen = null
		if scene.in_cellar and scene.terr.research.current != "" and scene.the_run != null and scene.the_run.opening.active():  # 서장: 연구를 시켰으면 바로 올라옴 (다음 할 일이 영지에 있음)
			scene.leave_cellar()
			return
		scene.refresh())
	layer.add_child(scene.research_screen)


## 연구 완료 알림 · 영주 집 위 느낌표를 누름: 열려 있던 창을 닫고 지하실로 내려가 바로 연구 창
static func go_research(scene: TerritoryScene) -> void:
	if answer_up(scene) or scene.leaving or scene.day_done or scene.guide_flow.hard_active():
		return
	make_room(scene)
	if scene.in_cellar:
		open_research(scene)
	else:
		scene.enter_cellar(true)


## 대장간 창 (C-278): 가운데 큰 창 (시계 멈춤). 여는 곳 = 대장간 건물 창 [제작하기] · 할 일 「송곳니 목걸이」 (전용 탭)
static func open_smithy(scene: TerritoryScene, tab: String = "gear") -> void:
	if scene.windows_up() or SmithyWork.smithy(scene.terr).is_empty():
		return
	scene.hud.close_popup()
	var layer := CanvasLayer.new()
	layer.layer = 30
	scene.add_child(layer)
	scene.smithy_screen = SmithyScreen.new()
	scene.smithy_screen.setup(scene.terr, scene.the_run, tab, scene.order_end(), scene.day_done)
	scene.smithy_screen.changed.connect(scene.refresh)
	scene.smithy_screen.closed.connect(func() -> void:
		layer.queue_free()
		scene.smithy_screen = null
		scene.refresh())
	scene.smithy_screen.made_exclusive.connect(func(data: ExclusiveData) -> void:  # 벼리는 장면은 대장간 화면이 보여 줌 (C-306). 여기서는 기록만
		scene.add_event("대장간: %s의 「%s」 — %s에 완성됩니다" % [data.owner_name, data.display_name, SmithyScreen.done_text(scene.terr, scene.terr.orders[-1], scene.order_end())])
		scene.refresh())
	scene.smithy_screen.show_exclusive.connect(func(data: ExclusiveData) -> void:  # [착용 모습 보기]: 창을 닫고 그 동료의 상태창으로 (C-264)
		scene.smithy_screen.close()
		scene.refresh()
		scene.show_exclusive(data))
	scene.smithy_screen.seat_wanted.connect(func() -> void:
		scene.smithy_screen.close()
		seat_smith(scene))
	layer.add_child(scene.smithy_screen)


## 대장간 건물 창을 열고 빈 주인 칸 「+」를 깜빡임 (C-281)
static func seat_smith(scene: TerritoryScene) -> void:
	var b: Dictionary = SmithyWork.smithy(scene.terr)
	if b.is_empty():
		return
	scene.flash_if_seats(b)
	scene.focus_building(int(b.uid))
	scene.select_scroll.scroll_vertical = 0  # [제작하기]까지 굴려 둔 창이어도 맨 위의 「+」가 보이게


## 지하실 작은 창의 겉틀: 왼쪽 그림 · 이름 · 좋아지는 것. 안쪽 상자를 돌려줌 (지하실은 낮에도 어두운 모양)
static func _cellar_box(scene: TerritoryScene, box_name: String, spot: String, title: String, words: String, tex: Texture2D) -> VBoxContainer:
	if is_instance_valid(scene.wall_box):
		scene.wall_box.queue_free()
	scene.cellar.selected = spot
	scene.wall_box = TerritoryScene.overlay_panel(0.97)
	scene.wall_box.name = box_name
	var col := DayKit.column(10)
	col.custom_minimum_size.x = 300.0
	scene.wall_box.add_child(LedgerUi.pad(col, 6, 4))
	var head := DayKit.row(12)
	col.add_child(head)
	if tex != null:
		head.add_child(DayKit.picture(tex, 64.0))
	var names := DayKit.column(2)
	names.alignment = BoxContainer.ALIGNMENT_CENTER
	head.add_child(names)
	names.add_child(DayKit.text(title, DayKit.HEAD, MoonTheme.SILVER_HI))
	names.add_child(DayKit.text(words, DayKit.BODY, MoonTheme.INK, 224.0))
	return col


## 아래 단추 줄: 할 일 (넓게, 청록) · [닫기]
static func _cellar_buttons(scene: TerritoryScene, col: VBoxContainer, act: Button, close_name: String) -> void:
	var row := DayKit.row()
	col.add_child(row)
	var close := Button.new()
	close.name = close_name
	close.text = "닫기"
	close.pressed.connect(func() -> void:
		scene.cellar.selected = ""
		scene.wall_box.queue_free())
	for b: Button in ([act, close] if act != null else [close]):
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = Vector2(80, 40)
		MoonTheme.style_button(b, 6.0)
		b.add_theme_font_size_override("font_size", DayKit.BODY)
		row.add_child(b)
	if act == null:
		close.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		return
	act.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	act.add_theme_font_size_override("font_size", DayKit.HEAD)
	for state: String in ["normal", "hover", "pressed"]:
		act.add_theme_stylebox_override(state, MoonTheme.box(MoonTheme.DONE_BG.lightened(0.16 if state == "hover" else 0.08), MoonTheme.DONE, 2, 6.0))


## 시설 · 벽 옆에 놓되 화면 안으로
static func _place_cellar_box(scene: TerritoryScene, at: Vector2) -> void:
	scene.ui_root.add_child(scene.wall_box)
	var room: Vector2 = scene.get_viewport_rect().size - scene.wall_box.get_combined_minimum_size() - Vector2(8, 8)
	scene.wall_box.position = Vector2(clampf(at.x, 8.0, maxf(room.x, 8.0)), clampf(at.y, 8.0, maxf(room.y, 8.0)))


## 무너진 벽 작은 창: 치우면 생기는 것 · 드는 재료 칸 (모자라면 붉고, 누르면 얻는 곳) · [치우기]
static func show_wall_box(scene: TerritoryScene) -> void:
	var t: TerritoryLogic = scene.terr
	var col: VBoxContainer = _cellar_box(scene, "CellarWallBox", "wall", "무너진 벽", "1승급 연구를 할 자리가 생깁니다", DayKit.goods("stone"))
	var line := DayKit.row(6)
	col.add_child(line)
	for key: String in t.rules.cellar_wall_cost:
		line.add_child(MaterialLink.tile(t, key, t.amount_of(key), int(t.rules.cellar_wall_cost[key]), false))
	var clear := Button.new()
	clear.name = "WallClear"
	clear.text = "치우기"
	clear.disabled = not t.can_pay(t.rules.cellar_wall_cost)
	clear.pressed.connect(func() -> void:
		if not BuildingLevels.clear_cellar_wall(t):
			return
		scene.cellar.selected = ""
		scene.wall_box.queue_free()
		scene.refresh())
	_cellar_buttons(scene, col, clear, "WallClose")
	_place_cellar_box(scene, scene.cellar.cell_to_screen(Vector2(CellarView.SPOTS.wall.position) + Vector2(1.2, 0)))


## 지하실로 내려가 피의 제단 창을 엶 (영주 상태창 · 문장 메뉴 [영주 각성], C-201)
static func open_altar(scene: TerritoryScene) -> void:
	if scene.terr.research.facility_level("altar") == 0:
		return
	if not scene.in_cellar:
		scene.enter_cellar()
	show_facility_box(scene, "altar")


## 지하실 시설 작은 창 (C-201): 이름 · 지금 효과 · 다음 레벨 연구. 제단이면 [각성한다]
static func show_facility_box(scene: TerritoryScene, id: String) -> void:
	var r: ResearchLogic = scene.terr.research
	var level: int = r.facility_level(id)
	if level == 0:
		return
	var now: ResearchData = ResearchLogic.facility_data(id, level)
	var col: VBoxContainer = _cellar_box(scene, "CellarFacilityBox", id, "%s · %d레벨" % [now.display_name, level], now.note, PixelArt.research_art(now))
	var awaken: Button = null
	if id == "altar" and scene.the_run != null:
		var cost: int = scene.the_run.awaken_cost()
		var block: String = scene.the_run.awaken_block_reason()
		if cost > 0:
			col.add_child(DayKit.text("각성 %d / %d → %s" % [scene.the_run.awakening + 1, RunState.awaken_top(scene.the_run), RunState.AWAKEN_TEXT[scene.the_run.awakening]], DayKit.BODY, MoonTheme.INK, 300.0))
			col.add_child(MaterialLink.tile(scene.terr, "blood", scene.terr.blood, cost, false, "", PixelArt.icon("blood")))
			if block != "":
				col.add_child(DayKit.text(block, DayKit.NOTE, MoonTheme.BLOOD_HI, 300.0))
		else:
			col.add_child(DayKit.text("각성을 모두 마쳤습니다", DayKit.BODY, MoonTheme.DONE))
		awaken = Button.new()
		awaken.name = "AltarAwaken"
		awaken.text = "각성한다"
		awaken.disabled = block != ""
		awaken.pressed.connect(func() -> void:
			var before: int = scene.the_run.awakening
			scene.add_event(scene.the_run.awaken())
			if scene.the_run.awakening > before:
				scene.cellar.pillar()
			scene.refresh()
			show_facility_box(scene, "altar"))
	var next: ResearchData = ResearchLogic.facility_data(id, level + 1)
	if next != null:
		col.add_child(DayKit.text("다음: 연구 「%s」 — %s%s" % [next.display_name, next.note, " · " + ResearchLogic.rank_text(next.need_stage) if next.need_stage > scene.terr.stage else ""], DayKit.NOTE, MoonTheme.INK2, 300.0))
	_cellar_buttons(scene, col, awaken, "FacilityClose")
	var spot: Rect2i = CellarView.SPOTS[id]
	_place_cellar_box(scene, scene.cellar.cell_to_screen(Vector2(spot.end.x + 0.2, spot.position.y)))


## 일지 창 (C-141): J · 할 일 상자 「일지」 · ✦ 줄. start = 서브 id 또는 탭
static func open_journal(scene: TerritoryScene, start: String = "") -> void:
	if scene.windows_up() or scene.the_run == null or scene.the_run.quests == null:
		return
	scene.hud.close_popup()
	GameStore.now.guide_mark("first_side_quest")  # 일지를 열었으면 「일지」 안내는 끝 (버튼 · J · ✦ 줄 어느 길이든)
	GameStore.now.first_guide.stop_ring_at("JournalButton")
	var layer := CanvasLayer.new()
	layer.layer = 30
	scene.add_child(layer)
	scene.journal = JournalWindow.new()
	scene.journal.setup(scene.the_run, {}, start)
	scene.journal.changed.connect(scene.refresh)
	scene.journal.board_wanted.connect(func(id: String) -> void:
		scene.journal.close()
		open_quests(scene, id))
	scene.journal.closed.connect(func() -> void:
		layer.queue_free()
		scene.journal = null
		scene.refresh())
	layer.add_child(scene.journal)


## 밤의 땅 지도 (C-222): 시계 상자의 「지도 (M)」. 보기만 — 이동은 18:00 뒤 갈림길로 나가서
static func open_day_map(scene: TerritoryScene) -> void:
	if scene.windows_up() or is_instance_valid(scene.day_map) or scene.leaving or scene.report_box.visible or scene.the_run == null or not scene.the_run.day_map_open():
		return
	scene.hud.close_popup()
	_add_day_map(scene, 30)


## 공급처 창 (MaterialLink)의 [밤 지도에서 보기] → 그 재료를 얻는 칸을 보이는 낮 지도 (C-318): 열려 있던 창 위에 열리고, 닫으면 그 창이 그대로
static func open_material_map(scene: TerritoryScene, material: String, want: int) -> void:
	if is_instance_valid(scene.day_map) or scene.the_run == null or not scene.the_run.day_map_open():
		return
	var below: Array[Node] = []  # Esc가 아래 창을 먼저 닫지 않게 키를 잠깐 끔
	for win: Variant in [scene.research_screen, scene.smithy_screen, scene.shop_screen, scene.lord_menu]:
		if is_instance_valid(win):
			below.append(win as Node)
	var keys: Array = below.map(func(n: Node) -> Array: return [n.is_processing_input(), n.is_processing_unhandled_key_input()])
	for n in below:
		n.set_process_input(false)
		n.set_process_unhandled_key_input(false)
	_add_day_map(scene, 31, material, want)
	scene.day_map.closed.connect(func() -> void:
		for i in below.size():
			if is_instance_valid(below[i]):
				below[i].set_process_input(keys[i][0])
				below[i].set_process_unhandled_key_input(keys[i][1]))


static func _add_day_map(scene: TerritoryScene, layer_index: int, material: String = "", want: int = 0) -> void:
	var layer := CanvasLayer.new()
	layer.layer = layer_index
	scene.add_child(layer)
	var dim := ColorRect.new()  # 지도 (1152×648 비율) 밖에 남는 곳
	dim.color = Color(0.03, 0.03, 0.05)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(dim)
	scene.day_map = DayMapWindow.new()
	scene.day_map.setup(scene.the_run, scene.terr.dusk_day == scene.terr.day, material, scene.terr.amount_of(material) if material != "" else 0, want)
	scene.day_map.closed.connect(func() -> void:
		layer.queue_free()
		scene.day_map = null
		scene.refresh())
	scene.day_map.land_said.connect(scene.add_event)
	layer.add_child(scene.day_map)
	if scene.the_run.in_act2():  # 누른 단추의 도움말이 땅 카드를 덮지 않게 (닫으면 refresh가 되돌림)
		scene.hud.map_button.tooltip_text = ""
		for row: Button in scene.todo_box.find_children("*", "Button", true, false):
			row.tooltip_text = ""


## 낮 퀘스트 보상 창 (C-141 6장): 퀘스트 전리품 · 「찾아온 사람들」이 남아 있으면 그 자리에서
static func open_quest_reward(scene: TerritoryScene) -> void:
	if answer_up(scene) or scene.windows_up() or is_instance_valid(scene.shop_screen) or scene.leaving or scene.grade_due() or scene.the_run == null or not scene.the_run.spoils.quest_rewards_pending() or scene.day_done:
		return
	make_room(scene)
	var layer := CanvasLayer.new()
	layer.layer = 30
	scene.add_child(layer)
	scene.quest_reward = QuestRewardWindow.new()
	scene.quest_reward.setup(scene.the_run)
	scene.quest_reward.closed.connect(func() -> void:
		var said: String = scene.quest_reward.last_note  # C-328: 창과 함께 사라지던 결과 글을 남김
		layer.queue_free()
		scene.quest_reward = null
		scene.refresh()
		if said != "":
			scene.add_event(said)
			scene.prompt.text = said)
	scene.quest_reward.changed.connect(func() -> void: scene.hud.refresh())
	layer.add_child(scene.quest_reward)


## 쫓기는 피난민들을 하나씩 보여 줌 (C-308): 누를 때마다 다음 사람. 그 사람 창이 열림
static func show_wanted(scene: TerritoryScene) -> void:
	var list: Array[Dictionary] = scene.terr.audit.wanted_people()
	if list.is_empty():
		return
	scene.wanted_at = (scene.wanted_at + 1) % list.size()
	scene.add_event("쫓기는 피난민: " + ", ".join(list.map(func(p: Dictionary) -> String: return "%s (%s)" % [p.name, "숨음" if scene.terr.audit.hidden_from_audit(p) else "눈에 띔"])))
	var home: int = int(list[scene.wanted_at].home)
	scene.grid_view.focus_cell(scene.terr.logistics.door(home if home != 0 else Logistics.CASTLE))
	scene.select_person("p:%d" % int(list[scene.wanted_at].id))
