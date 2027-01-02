class_name WorkSide
extends RefCounted
## 오른쪽 창: 공사 줄 · 제작 주문 · 식당 메뉴 · 창고


## 건물별 덧붙임 (대장간 제작 · 치료소 사혈 · 연금술 등불): 건물 창 단계 줄 아래 (BuildingPanel이 부름)
static func building_extras(scene: TerritoryScene, b: Dictionary) -> void:
	if WorkReport.guest_text(scene.terr, b) != "":  # 손님 자리 (C-213)
		scene.side_box.add_child(_guest_row(scene.terr, b))
	if b.id == "smithy" and b.days_left == 0:
		_smithy_section(scene)
	if b.id == "tavern" and b.days_left == 0:  # 구인 공고 (C-186)
		var notice: Control = scene.ledger_ui.notice_section()
		scene.side_box.add_child(notice)
	if b.id == "herb_hut" and b.days_left == 0:  # C-069: 사혈 치료 (병원이면 방침도)
		ResidentSide.clinic_section(scene, b)
	if b.id == "alchemy_lab" and b.days_left == 0:  # C-112: 마석 등불
		_lantern_row(scene)


## [그림] 술자리 ▬▬▬ 0 / 4 (기다리는 사람이 있으면 노란 딱지)
static func _guest_row(t: TerritoryLogic, b: Dictionary) -> Control:
	var lg: Logistics = t.logistics
	var seats: int = t.guest_seats_of(b)
	var row: HBoxContainer = DayKit.row(6)
	row.name = "GuestRow"
	row.tooltip_text = "지금 와 있는 손님 / 자리"
	row.add_child(DayKit.picture(PixelArt.icon("servants"), 20.0))
	row.add_child(DayKit.text(String(t.rules.guest_seat_names.get(b.id, "자리")), 13))
	row.add_child(DayKit.bar(lg.guests_seated(int(b.uid)), float(seats), CozyTheme.LEAF, 8.0))
	row.add_child(DayKit.text("%d / %d" % [lg.guests_seated(int(b.uid)), seats], 13))
	var waiting: int = lg.guests_waiting(int(b.uid))
	if waiting > 0:
		row.add_child(PersonLook.badge("%d명 기다림" % waiting, CozyTheme.LEMON, 12))
	return row


## 마석 등불: [그림] 이름 / 드는 것 가진 수 … [만들기]
static func _lantern_row(scene: TerritoryScene) -> void:
	var why: String = SmithyWork.lantern_block(scene.terr)
	var row: HBoxContainer = DayKit.row(8)
	row.add_child(DayKit.picture(PixelArt.icon("mana_lantern"), 32.0))
	var col: VBoxContainer = DayKit.column(0)
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_child(DayKit.text("마석 등불", 13))
	var need := HFlowContainer.new()
	need.add_theme_constant_override("h_separation", 8)
	for key: String in TerritoryLogic.LANTERN_COST:
		var have: int = maxi(scene.terr.available(key), 0)
		var want: int = int(TerritoryLogic.LANTERN_COST[key])
		need.add_child(MaterialLink.cell(scene.terr, key, "%s %d / %d" % [Goods.title(key), have, want], have, want, 13, CozyTheme.LEAF, CozyTheme.ROSE))
	col.add_child(need)
	row.add_child(col)
	var make: Button = DayKit.button("만들기", "plain", func() -> void:
		if SmithyWork.craft_lantern(scene.terr):
			scene.add_event("마석 등불을 만들었다.")
		scene.refresh(), "LanternButton")
	make.add_theme_font_size_override("font_size", 13)
	make.tooltip_text = "밤 가방에 넣고 지하 묘소 3층에 가면 쓰는 등불" + ("\n(%s)" % why if why != "" else "")
	make.disabled = why != "" or scene.day_done
	row.add_child(make)
	scene.side_box.add_child(PersonLook.rule())
	scene.side_box.add_child(row)


# ── 건물 창 안쪽이 같이 쓰는 줄 ─────────────────────────

## 묶음 제목 (13) … 오른쪽 덧붙임 (12 흐리게)
static func head_row(title: String, note: String = "") -> HBoxContainer:
	var row: HBoxContainer = DayKit.row(6)
	var words: Label = DayKit.text(title, 13)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(words)
	if note != "":
		row.add_child(DayKit.text(note, 13, CozyTheme.INK2))
	return row


## [그림] 이름 … 값 (값 하나짜리 줄)
static func fact_row(icon: Texture2D, title: String, value: String, tip: String = "", color: Color = CozyTheme.INK) -> HBoxContainer:
	var row: HBoxContainer = DayKit.row(6)
	row.tooltip_text = tip
	row.mouse_filter = Control.MOUSE_FILTER_PASS
	row.add_child(DayKit.picture(icon, 16.0))
	var words: Label = DayKit.text(title, 13, CozyTheme.INK2)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(words)
	row.add_child(DayKit.text(value, 13, color))
	return row


## 하나만 고르는 단추 줄 (폭이 같음, 고른 것은 노랑): list = [{id, text, tip}], 단추 이름 = prefix + id
static func pick_row(list: Array[Dictionary], current: String, prefix: String, off: bool, on_pick: Callable) -> HBoxContainer:
	var row: HBoxContainer = DayKit.row(4)
	for entry: Dictionary in list:
		var b: Button = DayKit.button(String(entry.text), "plain", on_pick.bind(String(entry.id)), prefix + String(entry.id))
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size.y = 30
		b.add_theme_font_size_override("font_size", 13)
		b.tooltip_text = String(entry.tip)
		b.disabled = off or String(entry.id) == current
		CozyTheme.style_button(b, CozyTheme.PAPER2, 5.0)
		if String(entry.id) == current:
			b.add_theme_stylebox_override("disabled", CozyTheme.tile(CozyTheme.LEMON, CozyTheme.WOOD, 5.0))
			b.add_theme_color_override("font_disabled_color", CozyTheme.INK)
		row.add_child(b)
	return row


## 건축소 창이 열려 있나 (지도 위 치울 곳 순번을 보임)
static func queue_open(scene: TerritoryScene) -> bool:
	return scene.selected_uid != 0 and String(scene.terr.by_uid(scene.selected_uid).get("id", "")) == "carpenter"


## 공사 줄에서 화면에 보이는 줄들 (C-326): 줄 하나 = 일 하나, 접힌 치울 곳 묶음은 여럿이 한 줄.
## {rank: 첫 일의 순번, items, fold: 펼친 묶음의 첫 줄이면 그 묶음의 key들}
static func _queue_rows(scene: TerritoryScene) -> Array[Dictionary]:
	var list: Array[Dictionary] = scene.terr.work_queue()
	var rows: Array[Dictionary] = []
	var i: int = 0
	while i < list.size():
		var run: Array[Dictionary] = [list[i]]
		if list[i].kind == "clear" and String(list[i].job.kind) != "ruin":
			while i + run.size() < list.size() and list[i + run.size()].kind == "clear" and String(list[i + run.size()].job.kind) == String(list[i].job.kind):
				run.append(list[i + run.size()])
		var keys: Array = run.map(ClearWork.work_key)
		if run.size() > 1 and keys.any(func(k: String) -> bool: return scene.queue_open_groups.has(k)):
			for k in run.size():
				rows.append({"rank": i + k + 1, "items": [run[k]], "fold": keys if k == 0 else []})
		else:
			rows.append({"rank": i + 1, "items": run, "fold": []})
		i += run.size()
	return rows


## 묶음 제목 (건물 창의 「일하는 사람」과 같은 크기) + 위 가는 줄
static func _title(scene: TerritoryScene, words: String) -> void:
	var line := ColorRect.new()
	line.color = CozyTheme.LINE
	line.custom_minimum_size = Vector2(0, 1)
	scene.side_box.add_child(line)
	scene.side_box.add_child(DayKit.text(words, 13))


## 건축소 창 「공사 줄」 (C-153): 줄 순서대로 그림 · 이름 · 상태 · [맨 위로] · ✕ 취소. 이어진 같은 종류 치울 곳은 한 줄로 묶음 (▾ 펼침 · ▴ 접음)
static func queue_section(scene: TerritoryScene) -> void:
	var count: int = scene.terr.work_queue().size()
	_title(scene, "공사 줄 %d" % count if count > 0 else "공사 줄: 비어 있음")
	var box := VBoxContainer.new()
	box.name = "WorkQueue"
	box.add_theme_constant_override("separation", 4)
	var rows: Array[Dictionary] = _queue_rows(scene)
	for i in rows.size():
		box.add_child(_queue_row(scene, i, rows))
	scene.side_box.add_child(box)


## 보이는 줄 하나 (접힌 묶음은 통째로)를 공사 줄 맨 위로 (나머지는 순서 그대로)
static func queue_top(scene: TerritoryScene, index: int) -> void:
	var rows: Array[Dictionary] = _queue_rows(scene)
	if index <= 0 or index >= rows.size():
		return
	rows.push_front(rows.pop_at(index))
	var keys: Array[String] = []
	for r in rows:
		for item: Dictionary in r.items:
			keys.append(ClearWork.work_key(item))
	ClearWork.set_work_order(scene.terr, keys)
	scene.terr.logistics.wake_builders()
	scene.refresh()
	(func() -> void:  # 맨 앞으로 간 줄이 보이게 창을 따라 굴림 (새로 그린 줄의 자리가 잡힌 다음)
		var box: Node = scene.side_box.find_child("WorkQueue", true, false)
		if box != null and box.get_child_count() > 0:
			scene.select_scroll.ensure_control_visible(box.get_child(0) as Control)).call_deferred()


static func queue_name(scene: TerritoryScene, item: Dictionary) -> String:
	if item.kind == "site":
		var b: Dictionary = item.b
		return TerritoryLogic.building_data(b.id).display_name + (" (Lv%d로)" % (int(b.get("level", 1)) + 1) if b.get("upgrading", false) else "")
	return {"F": "나무", "R": "돌"}.get(String(item.job.kind), "잔해")


static func _queue_state(scene: TerritoryScene, item: Dictionary) -> String:
	if item.kind == "site":
		var b: Dictionary = item.b
		if scene.terr.is_pending_site(b):
			return "재료 기다림 (%s)" % scene.terr.blueprint_text(b)
		if scene.terr.logistics.crew_on(int(b.uid), false) > 0:
			return "짓는 중 · 남은 %s" % _hm(scene.terr.build_minutes_left(b))
		return "건축공 기다림"
	var job: Dictionary = item.job
	if scene.terr.logistics.crew_on_clear(String(job.key), false) > 0:
		return "치우는 중 · 남은 %s" % _hm(ClearWork.clear_minutes_left(scene.terr, job))
	if bool(job.get("blocked", false)):
		return "길이 막힘"
	return "건축공 기다림"


## 「1시간 20분」 · 「40분」
static func _hm(minutes: int) -> String:
	return "%d시간 %d분" % [minutes / 60, minutes % 60] if minutes >= 60 and minutes % 60 != 0 else ("%d시간" % (minutes / 60) if minutes >= 60 else "%d분" % minutes)


static func _queue_row(scene: TerritoryScene, index: int, rows: Array[Dictionary]) -> Control:
	var items: Array = rows[index].items
	var fold: Array = rows[index].fold
	var item: Dictionary = items[0]
	var many: bool = items.size() > 1
	var row: HBoxContainer = DayKit.row(4)
	var label := Button.new()
	label.flat = true
	label.alignment = HORIZONTAL_ALIGNMENT_LEFT
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.focus_mode = Control.FOCUS_NONE
	label.icon = PixelArt.td_level(String(item.b.id), int((item.b as Dictionary).get("level", 1))) if item.kind == "site" else DayKit.goods("wood" if String(item.job.kind) == "F" else "stone")
	label.expand_icon = true
	label.add_theme_constant_override("icon_max_width", 26)
	label.custom_minimum_size.y = 38
	var title: String = "%s%s" % [queue_name(scene, item), " × %d ▾" % items.size() if many else (" ▴" if not fold.is_empty() else "")]
	label.text = "%d. %s\n%s" % [rows[index].rank, title, _queue_state(scene, item)]
	label.add_theme_font_size_override("font_size", 13)
	label.clip_text = true
	for state: String in ["normal", "hover", "pressed"]:
		label.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	label.tooltip_text = label.text + ("\n누르면 펼침" if many else ("\n누르면 접음" if not fold.is_empty() else "\n누르면 그 자리로"))
	var cell: Vector2 = scene.terr.center_of(item.b) if item.kind == "site" else _clear_center(scene, item.job)
	label.pressed.connect(func() -> void:
		scene.grid_view.focus_cell(cell)
		if many:
			for it: Dictionary in items:
				scene.queue_open_groups[ClearWork.work_key(it)] = true
			scene.refresh()
		elif not fold.is_empty():
			for k: String in fold:
				scene.queue_open_groups.erase(k)
			scene.refresh())
	row.add_child(label)
	var top := Button.new()
	top.name = "Top"
	top.text = "맨 위로"
	top.add_theme_font_size_override("font_size", 13)
	top.focus_mode = Control.FOCUS_NONE
	top.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	top.tooltip_text = "이 일을 가장 먼저 함"
	top.disabled = scene.day_done or index == 0
	top.pressed.connect(func() -> void: queue_top(scene, index))
	row.add_child(top)
	var raising: bool = item.kind == "site" and bool((item.b as Dictionary).get("upgrading", false))
	var x := Button.new()
	x.name = "Cancel"
	x.text = "✕"
	x.add_theme_font_size_override("font_size", 13)
	x.focus_mode = Control.FOCUS_NONE
	x.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	x.tooltip_text = "치우기 취소" if item.kind == "clear" else ("공사 취소 (낸 비용은 전부 돌려받음)" if scene.terr.is_new_site(item.b) else "업그레이드 취소 (건물은 그대로, 낸 비용은 전부 돌려받음)" if raising else "건물 철거 (확인 창)")
	x.disabled = scene.day_done
	x.pressed.connect(func() -> void:
		if item.kind == "site":
			if raising:
				scene.ask_cancel_upgrade(item.b)
			else:
				scene.ask_demolish(item.b)
			return
		for it: Dictionary in items:
			ClearWork.unmark_clear(scene.terr, it.job.cell)
		scene.refresh())
	row.add_child(x)
	return row


## 치울 곳의 가운데 (카메라가 가는 곳): 나무 · 돌은 짝수 2×2칸 가운데 (C-234), 잔해는 첫 칸 가운데
static func _clear_center(scene: TerritoryScene, job: Dictionary) -> Vector2:
	var c: Vector2i = job.cell
	if String(job.kind) == "ruin":
		return Vector2(c) + Vector2(0.5, 0.5)
	return Vector2(c.x - posmod(c.x, 2), c.y - posmod(c.y, 2)) + Vector2.ONE


## 공사 줄에서 몇 번째인가 (1부터, 없으면 0): 현장 key = "site:uid", 치울 곳 = 그 key
static func queue_rank(scene: TerritoryScene, key: String) -> int:
	var list: Array[Dictionary] = scene.terr.work_queue()
	for i in list.size():
		var item: Dictionary = list[i]
		var k: String = "site:%d" % int(item.b.uid) if item.kind == "site" else String(item.job.key)
		if k == key:
			return i + 1
	return 0


## 대장간 패널: 제작 주문 (equipment.md 6장)
## 창고: 늘려 주는 상한 · 생산 건물: 멈춘 이유 (C-059)
## 지금 하나도 못 만들게 하는 재료 줄 「모자란 재료: 고기 0 / 1」 (누르면 공급처). 다 있으면 줄 없음
static func short_row(scene: TerritoryScene, need: Dictionary) -> void:
	var short: Array = need.keys().filter(func(key: String) -> bool: return scene.terr.available(key) < int(need[key]))
	if short.is_empty():
		return
	var row := HFlowContainer.new()
	row.name = "ShortRow"
	row.add_theme_constant_override("h_separation", 8)
	var title := Label.new()
	title.text = "모자란 재료"
	title.add_theme_font_size_override("font_size", 13)
	title.add_theme_color_override("font_color", CozyTheme.INK2)
	row.add_child(title)
	for key: String in short:
		var have: int = maxi(scene.terr.available(key), 0)
		row.add_child(MaterialLink.cell(scene.terr, key, "%s %d / %d" % [Goods.title(key), have, int(need[key])], have, int(need[key]), 13, CozyTheme.LEAF, CozyTheme.ROSE))
	scene.side_box.add_child(row)


## 가공 주문 (C-077): 「나무 2 → 판자 1 · 30분」 · 「만들 수 [−] n [+] [∞ 계속]」 · 진행 막대. 0개면 「만들 수」 줄이 깜빡.
## 제재소 · 벽돌 가마 · 방앗간 (C-303)은 「채울 수」: 자원마다 숫자 하나를 같이 쓰고, 막대 = 지금 영지에 있는 양 / 채울 수.
## − / + 는 1씩, Shift + 누르기 = 5씩 (rules.craft_step_big). 숫자 칸을 눌러 직접 입력 (0 ~ 99, Enter로 적용)
static func craft_section(scene: TerritoryScene, b: Dictionary) -> void:
	var lg: Logistics = scene.terr.logistics
	var keep: bool = lg.is_keep(b)
	var made: String = lg.produce_res(b)
	var c: Dictionary = {"mode": "loop" if lg.keep_of(made) < 0 else "count", "goal": maxi(lg.keep_of(made), 0), "done": lg.stock(made)} if keep else lg.craft(b)
	c.told = true  # 건물 창을 열면 「다 만들었습니다」 알림은 봄
	if scene.side_box.find_child("ShortRow", true, false) == null:  # 위 문제 띠가 다른 까닭 (사람 없음)을 말할 때도 모자란 재료는 여기
		short_row(scene, scene.terr.rules.produce_input.get(b.id, {}))
	var loop: bool = c.mode == "loop"
	var row := HBoxContainer.new()
	row.name = "CraftRow"
	row.add_theme_constant_override("separation", 4)
	var title := Label.new()
	title.text = "채울 수" if keep else "만들 수"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.add_theme_font_size_override("font_size", 13)
	row.add_child(title)
	var big: int = scene.terr.rules.craft_step_big
	var minus := Button.new()
	minus.name = "CraftMinus"
	minus.text = "−"
	minus.tooltip_text = "1개 줄이기 (Shift + 누르기 = %d개)" % big
	minus.focus_mode = Control.FOCUS_NONE
	minus.disabled = loop
	row.add_child(minus)
	var amount := LineEdit.new()
	amount.name = "CraftAmount"
	amount.text = "∞" if loop else str(int(c.goal))
	amount.editable = not loop
	amount.alignment = HORIZONTAL_ALIGNMENT_CENTER
	amount.custom_minimum_size = Vector2(44, 0)
	amount.max_length = 2
	amount.tooltip_text = "눌러서 직접 입력 (0 ~ %d) → Enter" % scene.terr.rules.craft_max
	row.add_child(amount)
	var plus := Button.new()
	plus.name = "CraftPlus"
	plus.text = "+"
	plus.tooltip_text = "1개 늘리기 (Shift + 누르기 = %d개)" % big
	plus.focus_mode = Control.FOCUS_NONE
	plus.disabled = loop
	row.add_child(plus)
	var inf := Button.new()
	inf.name = "CraftLoop"
	inf.text = "∞ 계속"
	inf.toggle_mode = true
	inf.button_pressed = loop
	inf.tooltip_text = ("창고가 찰 때까지 계속 만듦. 다시 누르면 %d개까지" % int(scene.terr.rules.keep_default[made])) if keep else "원료가 있는 한 계속 만듦. 다시 누르면 「n개 만들기」(마지막 수)로"
	inf.focus_mode = Control.FOCUS_NONE
	row.add_child(inf)
	small(row)
	scene.side_box.add_child(row)
	for pair: Array in [[minus, -1], [plus, 1]]:
		var button: Button = pair[0]
		var dir: int = pair[1]
		button.gui_input.connect(func(event: InputEvent) -> void:  # Shift는 누른 마우스 이벤트에서 읽음 (키를 코드에 안 씀)
			if event is InputEventMouseButton and event.is_pressed():
				button.set_meta("shift", (event as InputEventMouseButton).shift_pressed))
		button.pressed.connect(func() -> void:
			var step: int = big if button.get_meta("shift", false) else 1
			lg.set_craft_goal(b, (lg.keep_of(made) if keep else int(lg.craft(b).goal)) + dir * step)
			scene.refresh())
	amount.text_submitted.connect(func(text: String) -> void:  # 칸을 떠날 때는 적용 안 함 (창을 다시 그릴 때 빠지는 칸이 _refresh를 또 부르지 않게)
		if text.strip_edges().is_valid_int():
			lg.set_craft_goal(b, int(text.strip_edges()))
		scene.refresh())
	inf.toggled.connect(func(on: bool) -> void:
		lg.set_craft_loop(b, on)
		scene.refresh())
	if not loop and int(c.goal) > 0:
		var bar: ProgressBar = DayKit.bar(mini(int(c.done), int(c.goal)), float(c.goal), CozyTheme.HONEY, 8.0)
		bar.name = "CraftBar"
		scene.side_box.add_child(bar)
	_note(scene, lg.craft_status(b))
	if not loop and int(c.goal) == 0:  # 0개: 「만들 수」 줄이 깜빡
		var blink: Tween = row.create_tween().set_loops()
		blink.tween_property(row, "modulate:a", 0.35, 0.45)
		blink.tween_property(row, "modulate:a", 1.0, 0.45)


## 식당 · 빵집 (C-130): 「지금 22 / 30인분」 막대 · 「[−] n [+] 1일치 2일치 최대」 · 메뉴 그림 칸 · 만드는 중.
## − / + 는 5씩, Shift + 누르기 = 20씩. 숫자 칸을 눌러 직접 입력 → Enter. 목표 0이면 줄이 깜빡 (C-077 「만들 수」와 같은 조작)
static func dish_section(scene: TerritoryScene, b: Dictionary) -> void:
	var k: Kitchen = scene.terr.kitchen
	var here: int = k.store_total(int(b.uid))
	var row := HBoxContainer.new()
	row.name = "TargetRow"
	row.add_theme_constant_override("separation", 4)
	var step: int = scene.terr.rules.dish_target_step
	var big: int = scene.terr.rules.dish_target_step_shift
	var minus := Button.new()
	minus.name = "TargetMinus"
	minus.text = "−"
	minus.tooltip_text = "%d인분 줄이기 (Shift + 누르기 = %d)" % [step, big]
	minus.focus_mode = Control.FOCUS_NONE
	row.add_child(minus)
	var amount := LineEdit.new()
	amount.name = "TargetAmount"
	amount.text = str(k.target(b))
	amount.alignment = HORIZONTAL_ALIGNMENT_CENTER
	amount.custom_minimum_size = Vector2(48, 0)
	amount.max_length = 3
	amount.tooltip_text = "눌러서 직접 입력 (0 ~ %d) → Enter" % k.cap(b)
	row.add_child(amount)
	var plus := Button.new()
	plus.name = "TargetPlus"
	plus.text = "+"
	plus.tooltip_text = "%d인분 늘리기 (Shift + 누르기 = %d)" % [step, big]
	plus.focus_mode = Control.FOCUS_NONE
	row.add_child(plus)
	var have: HBoxContainer = DayKit.row(6)  # 쌓인 음식: 그림 · 막대 (목표까지) · 지금 / 목표
	have.add_child(DayKit.picture(PixelArt.icon("food"), 20.0))
	have.add_child(DayKit.text("음식", 13))
	have.add_child(DayKit.bar(here, maxf(k.target(b), 1.0), CozyTheme.LEAF, 8.0))
	var stock: Label = DayKit.text("%d / %d인분" % [here, k.target(b)], 13)
	stock.name = "TargetStock"
	stock.tooltip_text = "이 건물에 늘 이만큼 쌓아 둠. 모자라면 재료가 있는 메뉴를 골라 만들고, 닿으면 쉼.\n보관 상한 %d인분" % k.cap(b)
	stock.mouse_filter = Control.MOUSE_FILTER_STOP
	have.add_child(stock)
	small(row)
	scene.side_box.add_child(have)
	scene.side_box.add_child(row)
	for pair: Array in [[minus, -1], [plus, 1]]:
		var button: Button = pair[0]
		var dir: int = pair[1]
		button.gui_input.connect(func(event: InputEvent) -> void:  # Shift는 누른 마우스 이벤트에서 읽음 (키를 코드에 안 씀)
			if event is InputEventMouseButton and event.is_pressed():
				button.set_meta("shift", (event as InputEventMouseButton).shift_pressed))
		button.pressed.connect(func() -> void:
			k.set_target(b, k.target(b) + dir * (big if button.get_meta("shift", false) else step))
			scene.refresh())
	amount.text_submitted.connect(func(text: String) -> void:
		if text.strip_edges().is_valid_int():
			k.set_target(b, int(text.strip_edges()))
		scene.refresh())
	_target_modes(scene, b, k, row)
	if k.target(b) == 0:  # 0: 「목표」 줄이 깜빡
		var blink: Tween = row.create_tween().set_loops()
		blink.tween_property(row, "modulate:a", 0.35, 0.45)
		blink.tween_property(row, "modulate:a", 1.0, 0.45)
	_menu_grid(scene, b, k)
	_note(scene, "쌓인 음식: %s" % k.dishes_text(int(b.uid)))
	_note(scene, k.status_line(b))


## 목표 단추 (C-307): 1일치 · 2일치 · 최대
static func _target_modes(scene: TerritoryScene, b: Dictionary, k: Kitchen, row: HBoxContainer) -> void:
	var quick := HBoxContainer.new()  # 목표 단추 (C-307): 1일치 · 2일치는 사람 수를, 최대는 보관 상한을 따라 저절로 늚
	quick.name = "TargetModes"
	quick.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	quick.add_theme_constant_override("separation", 4)
	for mode: String in Kitchen.TARGET_MODES:
		var pick := Button.new()
		pick.name = "Target_" + mode
		pick.text = String(Kitchen.TARGET_MODES[mode])
		pick.toggle_mode = true
		pick.focus_mode = Control.FOCUS_NONE
		pick.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		pick.add_theme_font_size_override("font_size", 13)
		pick.set_pressed_no_signal(k.target_mode(b) == mode)
		pick.tooltip_text = "보관 상한까지 채움 (지금 %d인분). 건물을 올리면 같이 늘어남" % k.cap(b) if mode == "max" else "영지민 %d명의 %s. 사람이 늘면 목표도 같이 늘어남" % [scene.terr.book.people.size(), pick.text]
		pick.pressed.connect(func() -> void:
			k.set_target_mode(b, mode)
			scene.refresh())
		quick.add_child(pick)
	row.add_child(quick)  # 숫자 칸과 한 줄에


## 메뉴 (그림 칸): 드는 재료 그림 + 이름. 켜면 초록, 끄면 흐림, 재료가 없으면 이름이 붉음. 다음 레벨의 것은 아래 한 줄로
static func _menu_grid(scene: TerritoryScene, b: Dictionary, k: Kitchen) -> void:
	var menu := GridContainer.new()
	menu.name = "MenuGrid"
	menu.columns = 3
	menu.add_theme_constant_override("h_separation", 4)
	menu.add_theme_constant_override("v_separation", 4)
	var wants: Dictionary = {}  # 켜 둔 메뉴에 드는 재료
	var later: Dictionary = {}  # 레벨 → 그때 열리는 메뉴 이름
	var on_count: int = 0
	var open_count: int = 0
	for rec: Dictionary in k.menu(b):
		if int(rec.level) > int(b.get("level", 1)):
			later[int(rec.level)] = (later.get(int(rec.level), []) as Array) + [String(rec.name)]
			continue
		open_count += 1
		if Kitchen.menu_on(b, String(rec.id)):
			on_count += 1
			for res: String in rec.input:
				wants[res] = maxi(int(wants.get(res, 0)), int(rec.input[res]))
		menu.add_child(_dish_tile(scene, b, k, rec))
	_title(scene, "메뉴 %d / %d · 눌러서 켜고 끄기" % [on_count, open_count])
	scene.side_box.add_child(menu)
	for level: int in later:
		var line: Label = DayKit.text("%d레벨에 열림: %s" % [level, " · ".join(PackedStringArray(later[level]))], 13, CozyTheme.INK2, 280.0)
		line.name = "MenuLater%d" % level
		scene.side_box.add_child(line)
	short_row(scene, wants)


static func _dish_tile(scene: TerritoryScene, b: Dictionary, k: Kitchen, rec: Dictionary) -> Button:
	var id: String = String(rec.id)
	var on: bool = Kitchen.menu_on(b, id)
	var lack: String = k.lacking(rec)
	var tile: Button = DayKit.pick_card(false, func() -> void:
		k.toggle_menu(b, id)
		scene.refresh(), "Menu_" + id, CozyTheme.MINT if on else CozyTheme.PAPER2)
	tile.toggle_mode = false
	tile.custom_minimum_size = Vector2(0, 50)
	tile.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var col: VBoxContainer = DayKit.column(0)
	col.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 4)
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	tile.add_child(col)
	var pics: HBoxContainer = DayKit.row(2)
	pics.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_child(pics)
	var ins: PackedStringArray = []
	for res: String in rec.input:
		ins.append("%s %d" % [Goods.title(res), int(rec.input[res])])
		var pic: TextureRect = DayKit.picture(DayKit.goods(res), 20.0)
		pic.modulate.a = 1.0 if scene.terr.available(res) >= int(rec.input[res]) else 0.35
		pics.add_child(pic)
	var words: Label = DayKit.text(String(rec.name), 13, CozyTheme.ROSE if lack != "" else CozyTheme.INK)
	words.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	words.clip_text = true
	words.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	col.add_child(words)
	col.modulate.a = 1.0 if on else 0.55
	DayKit.let_through(tile)
	tile.tooltip_text = "%s (%s)\n%s%s → %d인분 · 포만감 +%d%s · %d분" % [rec.name, "만드는 메뉴" if on else "안 만듦", "%s 없음\n" % lack if lack != "" else "", " + ".join(ins), int(rec.out), int(rec.satiety),
		" · 기분 +%d 「%s」" % [int(rec.mood), String(rec.get("mood_text", ""))] if int(rec.get("mood", 0)) > 0 else "", int(rec.minutes)]
	return tile


## 창고의 보관 상한 한 줄 (건물 창 「자세히」). 창고가 아니면 ""
static func storage_text(_scene: TerritoryScene, b: Dictionary) -> String:
	var data: BuildingData = TerritoryLogic.building_data(b.id)
	var kinds: Array = data.storage.keys().filter(func(r: String) -> bool: return Logistics.STORED.has(r))
	var parts: PackedStringArray = []
	for res: String in ["wood", "plank", "ore", "grain"]:
		if kinds.has(res):
			parts.append("%s +%d" % [Goods.title(res), data.storage_cap(res, int(b.get("level", 1)))])
	return "" if kinds.is_empty() else "영지 상한 " + " · ".join(parts) + " (같은 묶음도 같이)"


## 일을 멈춘 까닭 한 줄 (건물 창 맨 위 문제 띠). 안 멈췄으면 ""
static func stop_text(scene: TerritoryScene, b: Dictionary) -> String:
	var lg: Logistics = scene.terr.logistics
	match lg.stop_reason(b):
		"order" when lg.is_keep(b):  # C-303
			var goal: int = lg.keep_of(lg.produce_res(b))
			return "%d개를 다 채워 쉬는 중 (쓰면 바로 다시)" % goal if goal > 0 else "채울 수가 0이라 쉬는 중"
		"held":
			return "공사에 쓸 %s 남겨 두고 쉬는 중" % BattleTypes.josa(Goods.title(lg.held_raw(b)), "을", "를")
		"order":
			return "주문 끝. 만들 수를 올리면 바로 다시 시작" if int(lg.craft(b).goal) > 0 else "만들 수가 0개라 쉬는 중"
		"full":
			return "창고가 가득 차 쉬는 중"
		"input":
			return "원료가 없어 쉬는 중"
	return ""


## 대장간 건물 창 (C-278): 만들기 · 강화는 모두 대장간 창에서. 여기는 여는 단추와 만드는 중 한 줄만
static func _smithy_section(scene: TerritoryScene) -> void:
	var row: HBoxContainer = DayKit.row(8)
	row.add_child(DayKit.picture(PixelArt.icon("craft"), 32.0))
	var col: VBoxContainer = DayKit.column(0)
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_child(DayKit.text("만들기 · 강화", 13))
	var busy: bool = not scene.terr.orders.is_empty()
	var now: Label = DayKit.text("%s (%s 완성)" % [SmithyScreen.order_names(scene.terr), SmithyScreen.done_text(scene.terr, scene.terr.orders[0], scene.order_end())] if busy else "만드는 것 없음", 13, CozyTheme.GOOD if busy else CozyTheme.INK2, 100.0)
	now.name = "SmithyNow"
	col.add_child(now)
	row.add_child(col)
	var open: Button = DayKit.button("제작하기", "plain", func() -> void: TownWindows.open_smithy(scene), "SmithyOpen")
	open.add_theme_font_size_override("font_size", 13)
	row.add_child(open)
	scene.side_box.add_child(PersonLook.rule())
	scene.side_box.add_child(row)


## 예비 현장 창 (C-116): 「예비 현장 · 3번째」 · 비용 줄마다 창고 / 비용 (모자란 줄은 빨강) · 「맨 위로」
static func blueprint_section(scene: TerritoryScene, b: Dictionary) -> void:
	var rank: int = scene.terr.pending_rank(b)
	_note(scene, "%d번째 현장. 재료가 다 모이면 건축공이 와서 지어요." % rank)
	var got: Dictionary = scene.terr.bound(b)  # 옛 저장에서 이미 묶인 몫
	var need: Dictionary = b.get("need", {})
	var box := VBoxContainer.new()
	box.name = "BlueprintCost"
	box.add_theme_constant_override("separation", 3)
	for key: String in b.get("cost", {}):
		var have: int = int(got.get(key, 0)) + (maxi(scene.terr.available(key), 0) if need.has(key) else 0)
		var want: int = int(b.cost[key])
		var label: Control = MaterialLink.cell(scene.terr, key, "%s %d / %d" % [Goods.title(key), have, want], have if need.has(key) else want, want, 13, CozyTheme.LEAF, CozyTheme.ROSE)
		label.name = "Need_" + key
		label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var line: HBoxContainer = DayKit.row(6)  # [그림] ▬▬▬ 나무 4 / 12
		line.add_child(DayKit.picture(DayKit.goods(key), 20.0))
		line.add_child(DayKit.bar(mini(have, want) if need.has(key) else want, want, CozyTheme.HONEY if have < want and need.has(key) else CozyTheme.LEAF, 8.0))
		label.custom_minimum_size.x = 92
		line.add_child(label)
		box.add_child(line)
	scene.side_box.add_child(box)
	var first: Button = DayKit.button("맨 위로", "plain", Callable(), "BlueprintFirst")
	first.add_theme_font_size_override("font_size", 13)
	first.tooltip_text = "이 현장이 창고의 재료를 가장 먼저 씀"
	first.disabled = rank <= 1
	first.pressed.connect(func() -> void:
		scene.terr.blueprint_first(int(b.uid))
		scene.refresh())
	scene.side_box.add_child(first)


## 덧붙임 한 줄 (12, 흐리게)
static func _note(scene: TerritoryScene, words: String) -> void:
	if words != "":
		scene.side_box.add_child(DayKit.text(words, 13, CozyTheme.INK2, 260.0))


## 안의 단추 · 입력 칸 글을 창 본문 크기 (13)로
static func small(row: Control) -> void:
	for c: Node in row.find_children("*", "Control", true, false):
		if c is Button or c is LineEdit:
			(c as Control).add_theme_font_size_override("font_size", 13)
