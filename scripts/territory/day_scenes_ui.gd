class_name DaySceneUi
extends RefCounted
## 낮 사건 (C-309)의 글과 단추: 할 일 줄 · 영지민 / 동료 상태창의 한 칸 · 숨어 살던 사람 창. 규칙은 DayScenes.


static func _press(scene: TerritoryScene, text: String) -> void:
	if text != "":
		scene.add_event(text)
		scene.prompt.text = text
	scene.refresh()


static func _button(box: Container, node_name: String, text: String, tip: String, why: String, on_press: Callable) -> void:
	var b := Button.new()
	b.name = node_name
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.disabled = why != ""
	b.tooltip_text = tip + ("\n" + why if why != "" else "")
	b.add_theme_font_size_override("font_size", PersonLook.SIDE_BODY)
	CozyTheme.style_button(b, CozyTheme.PEACH)
	b.pressed.connect(on_press)
	box.add_child(b)


static func _go(scene: TerritoryScene, key: String, cell: Vector2) -> void:
	scene.grid_view.focus_cell(cell)
	scene.select_person(key)


# ── 할 일 줄 ─────────────────────────────────────────

static func todos(scene: TerritoryScene, box: Container) -> void:
	var t: TerritoryLogic = scene.terr
	var d: DayScenes = t.day_scenes
	if scene.day_done or not d.on():
		return
	if d.bet_running():
		var a: Dictionary = t.book.by_id(int(d.bet.a))
		var b: Dictionary = t.book.by_id(int(d.bet.b))
		if not a.is_empty() and not b.is_empty():
			var mine: Dictionary = b if int(d.bet.pick) == int(b.id) else a
			TodoSide.todo_row(scene, box, "BetTodo", "일 내기: %s 대 %s" % [a.name, b.name], "" if int(d.bet.pick) == 0 else "%s 편" % mine.name, CozyTheme.LEAF,
				func() -> void: _go(scene, "p:%d" % int(mine.id), t.life.person_cell(mine)), "둘이 누가 많이 하나 겨룹니다. 누르면 그 사람을 봅니다")
	if not d.bread.is_empty():
		if bool(d.bread.found):
			TodoSide.todo_row(scene, box, "BreadTodo", String(d.hider().title), "만나기", CozyTheme.ROSE, func() -> void:
				scene.grid_view.focus_cell(Vector2(d.hider_cell()))
				scene.open_view("hider"))
		else:
			var row: Button = TodoSide.todo_row(scene, box, "BreadTodo", "줄어드는 음식", "지키는 중" if int(d.bread.guard) != 0 else "", CozyTheme.ROSE,
				func() -> void: scene.grid_view.focus_cell(Vector2(d.trail_end())), "밤마다 음식이 없어집니다. 발자국의 끝을 눌러 따라가거나, 밤에 한 사람을 세워 지킵니다")
			if int(d.bread.guard) == 0:
				TodoSide.todo_button(scene, row, "BreadGuard", "지키기", func() -> void: _press(scene, d.set_guard())).tooltip_text = "가장 덜 지친 한 사람이 밤새 음식을 지킵니다. 새벽에 꼭 잡고, 그 사람은 내일 피로 +%d" % t.rules.bread_guard_fatigue
	if not d.mate.is_empty() and int(d.mate.pick) == 0 and not d.helpers().is_empty() and t.logistics.agents.has("h:" + String(d.mate.id)):
		TodoSide.todo_row(scene, box, "MateTodo", "%s의 낮" % d.mate_name(), "보기", CozyTheme.GRAPE, func() -> void:
			var a: Dictionary = t.logistics.agents.get("h:" + String(d.mate.id), {})
			if not a.is_empty():
				_go(scene, "h:" + String(d.mate.id), Vector2(a.cell)), "%s %s" % [BattleTypes.josa(d.mate_name(), "이", "가"), String(d.mate_info().act)])


# ── 상태창 ───────────────────────────────────────────

## 영지민 상태창: 겨루는 사람이면 점수와 [걸기] · [새참]
static func bet_section(scene: TerritoryScene, p: Dictionary) -> void:
	var d: DayScenes = scene.terr.day_scenes
	var id: int = int(p.id)
	if not d.in_bet(id):
		return
	var r: TerritoryRules = scene.terr.rules
	var rival: Dictionary = d.rival_of(id)
	var side: VBoxContainer = scene.side_box
	side.add_child(PersonLook.rule())
	side.add_child(WorkSide.head_row("일 내기", "%s까지" % TerritoryLogic.clock_text(r.bet_end)))
	var most: float = maxf(maxf(d.bet_score(id), d.bet_score(int(rival.get("id", 0)))), 1.0)
	for who: Dictionary in [p, rival]:  # 얼굴 · 이름 · 막대 · 해낸 수 (앞선 쪽이 초록, 건 사람은 노란 딱지)
		if who.is_empty():
			continue
		var score: float = d.bet_score(int(who.id))
		var line: HBoxContainer = DayKit.row(6)
		line.name = "Bet_%d" % int(who.id)
		line.add_child(DayKit.picture(PersonLook.head(who), 24.0))
		var title: Label = DayKit.text(String(who.name), PersonLook.SIDE_BODY)
		title.custom_minimum_size.x = 48
		line.add_child(title)
		if int(d.bet.pick) == int(who.id):
			line.add_child(PersonLook.badge("걸었음", CozyTheme.LEMON, PersonLook.SIDE_NOTE))
		line.add_child(DayKit.bar(score, most, CozyTheme.LEAF if score >= most else CozyTheme.HONEY, 8.0))
		line.add_child(DayKit.text("%.1f" % score, PersonLook.SIDE_BODY))
		side.add_child(line)
	var row := VBoxContainer.new()
	row.name = "BetRow"
	if int(d.bet.pick) == 0:
		_button(row, "BetPick", "%s에게 걸기" % p.name, "이기면 이 사람의 기분이 크게 오릅니다. 져도 잃는 것은 없습니다", d.pick_block(id), func() -> void: _press(scene, d.pick(id)))
	elif int(d.bet.pick) == id:
		_button(row, "BetSnack", "새참 주기 (음식 1)", "음식 1인분. 밥 먹으러 자리를 비우지 않고 %d분 동안 더 빨리 일합니다. 창가의 눈빛도 도움이 됩니다" % r.bet_snack_minutes, d.snack_block(id), func() -> void: _press(scene, d.snack(id)))
	if row.get_child_count() == 0:
		row.free()
		return
	var why: String = d.pick_block(id) if int(d.bet.pick) == 0 else d.snack_block(id)
	if why != "":
		row.add_child(DayKit.text(why, PersonLook.SIDE_NOTE, CozyTheme.INK2))
	side.add_child(row)


## 동료 상태창: 오늘 하는 일과 옆에 붙일 사람
static func mate_section(scene: TerritoryScene, id: String) -> void:
	var t: TerritoryLogic = scene.terr
	var d: DayScenes = t.day_scenes
	if d.mate_uid(id) == 0:
		return
	var side: VBoxContainer = scene.side_box
	var name_text: String = d.mate_name()
	var b: Dictionary = t.by_uid(int(d.mate.uid))
	var place: String = TerritoryLogic.building_data(b.id).display_name
	side.add_child(PersonLook.rule())
	var top: HBoxContainer = DayKit.row(8)  # [건물] 오늘 낮 · 대장간 / 하는 일
	top.add_child(DayKit.picture(PixelArt.td_level(String(b.id), int(b.get("level", 1))), 32.0))
	var words: VBoxContainer = DayKit.column(0)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.add_child(DayKit.text("오늘 낮 · " + place, PersonLook.SIDE_BODY))
	words.add_child(DayKit.text(String(d.mate_info().act), PersonLook.SIDE_NOTE, CozyTheme.INK2, 180.0))
	top.add_child(words)
	side.add_child(top)
	if int(d.mate.pick) != 0:
		var p: Dictionary = t.book.by_id(int(d.mate.pick))
		var line: HBoxContainer = DayKit.row(8)
		line.name = "MateDone"
		line.add_child(DayKit.slot(PersonLook.head(p), 32.0, CozyTheme.MINT))
		var about: VBoxContainer = DayKit.column(0)
		about.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		about.add_child(DayKit.text("%s 함께 일하는 중" % BattleTypes.josa(String(p.get("name", "영지민")), "과", "와"), PersonLook.SIDE_BODY))
		about.add_child(DayKit.text("오늘 밤 전투마다 %s의 재주 한 번 더" % name_text, PersonLook.SIDE_NOTE, CozyTheme.GOOD, 180.0))
		line.add_child(about)
		side.add_child(line)
		return
	side.add_child(WorkSide.head_row("누구를 옆에 붙일까요?"))
	var row: HBoxContainer = DayKit.row(6)
	row.name = "MateRow"
	var skill: String = d.mate_skill()
	for p: Dictionary in d.helpers():
		row.add_child(_mate_card(scene, p, skill, "이 사람이 옆에서 거듭니다. %s 오늘 %d%% 빨라지고, 오늘 밤 전투마다 %s의 재주가 한 번 더 나갑니다" % [BattleTypes.josa(place, "이", "가"), roundi(t.rules.mate_speed * 100), name_text]))
	side.add_child(row)
	side.add_child(DayKit.text("%s +%d%% · 오늘 밤 전투마다 재주 한 번 더" % [place, roundi(t.rules.mate_speed * 100)], PersonLook.SIDE_NOTE, CozyTheme.GOOD, 200.0))


## 옆에 붙일 사람 카드: 얼굴 · 이름 · 솜씨 ★ (누르면 바로 붙음)
static func _mate_card(scene: TerritoryScene, p: Dictionary, skill: String, tip: String) -> Button:
	var t: TerritoryLogic = scene.terr
	var card: Button = DayKit.pick_card(false, func() -> void: _press(scene, t.day_scenes.join(int(p.id))), "MatePick_%d" % int(p.id), CozyTheme.PAPER2)
	card.custom_minimum_size = Vector2(93, 88)
	card.tooltip_text = tip
	var col: VBoxContainer = DayKit.column(1)
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 3)
	card.add_child(col)
	var pic: TextureRect = DayKit.picture(PersonLook.head(p), 44.0)
	pic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	col.add_child(pic)
	var about: String = "%s ★%d" % [(t.book.table.skills as Dictionary).get(skill, skill), maxi(int((p.skills as Dictionary).get(skill, 0)), 1)] if skill != "" else ""
	for entry: Array in [[String(p.name), CozyTheme.INK], [about, CozyTheme.WARN]]:
		var label: Label = DayKit.text(String(entry[0]), PersonLook.SIDE_NOTE, entry[1])
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.clip_text = true
		col.add_child(label)
	DayKit.let_through(card)
	return card


## 숨어 살던 사람 창 (오른쪽 선택 창)
static func hider_view(scene: TerritoryScene) -> void:
	var t: TerritoryLogic = scene.terr
	var d: DayScenes = t.day_scenes
	if d.bread.is_empty() or not bool(d.bread.found):
		scene.close_selection()
		return
	var h: Dictionary = d.hider()
	var parts: Array = PersonLook.side_head(scene, DayKit.slot(hider_texture(d), 66.0, CozyTheme.SKY), String(h.title), "숨어 살던 사람", CozyTheme.WARN, "HiderNow")
	scene.side_box.add_child(parts[0])
	scene.side_box.add_child(DayKit.text("「%s」" % h.hello, PersonLook.SIDE_BODY, CozyTheme.INK, 200.0))
	var row := VBoxContainer.new()
	row.name = "HiderRow"
	_button(row, "HiderIn", "받아 준다\n" + ChoiceFx.text({"people": 1, "scale": t.rules.bread_scale}, t), String(h.join), "", func() -> void: _answer(scene, true))
	_button(row, "HiderOut", "빵을 쥐여 보낸다\n" + ChoiceFx.text({"suspicion": -t.rules.bread_send_suspicion, "food": -1}, t), "밖에서 좋은 소문이 돕니다", "", func() -> void: _answer(scene, false))
	scene.side_box.add_child(row)


static func _answer(scene: TerritoryScene, take_in: bool) -> void:
	var text: String = scene.terr.day_scenes.answer(take_in)
	scene.close_selection()
	_press(scene, text)


static func hider_texture(d: DayScenes) -> Texture2D:
	return PixelArt.servant(901 + int(d.bread.get("who", 0)), String(d.hider().special.gender))


# ── 지도 그림 (PeopleLayer가 부름) ────────────────────

## 발자국: 길 방향으로 왼발 오른발. 끝자리는 작게 반짝임
static func draw_trail(ci: CanvasItem, grid: GridView, d: DayScenes, cs: float, time: float) -> void:
	var cells: Array[Vector2i] = d.trail_cells()
	for i in cells.size():
		var to: Vector2 = Vector2(cells[mini(i + 1, cells.size() - 1)] - cells[maxi(i - 1, 0)])
		var dir: Vector2 = to.normalized() if to.length() > 0.0 else Vector2.DOWN
		for k in 2:
			var side: Vector2 = dir.orthogonal() * (0.16 if k == 0 else -0.16)
			var at: Vector2 = grid.cell_to_screen(Vector2(cells[i]) + Vector2(0.5, 0.5) + side + dir * (0.25 if k == 0 else -0.25))
			ci.draw_set_transform(at, dir.angle(), Vector2(1.0, 0.55))
			ci.draw_circle(Vector2.ZERO, cs * 0.15, Color(0.2, 0.13, 0.08, 0.75))
			ci.draw_circle(Vector2(cs * 0.17, 0), cs * 0.08, Color(0.2, 0.13, 0.08, 0.75))
			ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if not cells.is_empty():
		var c: Vector2 = grid.cell_to_screen(Vector2(cells[-1]) + Vector2(0.5, 0.5))
		var k: float = 0.5 + 0.5 * sin(time * 3.0)
		ci.draw_arc(c, cs * (0.5 + 0.12 * k), 0, TAU, 24, Color(1.0, 0.9, 0.55, 0.45 + 0.4 * k), 2.0)


## 겨루는 사람 머리 위: 지금까지 해낸 수 (건 사람은 금색)
static func draw_bet_tag(ci: CanvasItem, d: DayScenes, person_id: int, foot: Vector2, cs: float) -> void:
	var text: String = str(floori(d.bet_score(person_id)))
	var font: Font = ThemeDB.fallback_font
	var w: float = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x + 10.0
	var box := Rect2(foot + Vector2(-w / 2.0, -cs * 2.35 - 15.0), Vector2(w, 16))
	var lead: bool = d.bet_score(person_id) >= d.bet_score(int(d.rival_of(person_id).get("id", 0)))
	ci.draw_rect(box, Color(1.0, 0.85, 0.35) if int(d.bet.pick) == person_id else Color(1.0, 0.97, 0.9))
	ci.draw_rect(box, Color(0.75, 0.25, 0.2) if lead else Color(0.35, 0.28, 0.25), false, 2.0 if lead else 1.0)
	ci.draw_string(font, box.position + Vector2(5, 13), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(0.2, 0.13, 0.1))


## 동료가 들고 있는 것 (도형): 돌 · 통나무 · 주사위 · 화살 · 국그릇
static func draw_prop(ci: CanvasItem, prop: String, foot: Vector2, cs: float, time: float, flip: float) -> void:
	var u: float = cs / 16.0
	var hand: Vector2 = foot + Vector2(6.0 * flip * u, -10.0 * u)
	match prop:
		"stone":
			var at: Vector2 = foot + Vector2(-5.0 * u, -30.0 * u)
			ci.draw_rect(Rect2(at, Vector2(10, 6) * u), Color(0.35, 0.35, 0.4))
			ci.draw_rect(Rect2(at + Vector2(1, 1) * u, Vector2(8, 3) * u), Color(0.66, 0.66, 0.7))
		"log":
			ci.draw_rect(Rect2(foot + Vector2(-10.0 * u, -16.0 * u), Vector2(20, 4) * u), Color(0.42, 0.27, 0.15))
			ci.draw_rect(Rect2(foot + Vector2(-10.0 * u, -16.0 * u), Vector2(2, 4) * u), Color(0.85, 0.7, 0.45))
		"dice":
			for i in 2:
				var at: Vector2 = hand + Vector2((i * 5.0 - 2.0) * u, -absf(sin(time * 4.0 + i * 1.3)) * 7.0 * u)
				ci.draw_rect(Rect2(at, Vector2(4, 4) * u), Color(0.97, 0.95, 0.88))
				ci.draw_rect(Rect2(at + Vector2(1.5, 1.5) * u, Vector2(1, 1) * u), Color(0.7, 0.1, 0.1))
		"arrow":
			for i in 3:
				ci.draw_line(hand + Vector2(i * 2.0 * u, 0), hand + Vector2((i * 2.0 + 1.0) * u, -9.0 * u), Color(0.55, 0.38, 0.2), maxf(u, 1.0))
				ci.draw_rect(Rect2(hand + Vector2((i * 2.0 + 0.3) * u, -10.0 * u), Vector2(1.5, 2) * u), Color(0.9, 0.9, 0.95))
		"bowl":
			ci.draw_rect(Rect2(hand + Vector2(-2, 0) * u, Vector2(7, 3) * u), Color(0.6, 0.38, 0.22))
			var k: float = fmod(time * 0.6, 1.0)
			ci.draw_circle(hand + Vector2(1.5 * u, -(2.0 + 5.0 * k) * u), 1.4 * u, Color(1, 1, 1, 0.6 * (1.0 - k)))
