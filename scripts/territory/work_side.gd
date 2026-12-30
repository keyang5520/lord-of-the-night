class_name WorkSide
extends RefCounted
## 오른쪽 창: 공사 줄 · 제작 주문 · 식당 메뉴 · 창고


## 건물별 덧붙임 (대장간 제작 · 치료소 사혈 · 연금술 등불): 건물 창 단계 줄 아래 (BuildingPanel이 부름)
static func building_extras(scene: TerritoryScene, b: Dictionary) -> void:
	if WorkReport.guest_text(scene.terr, b) != "":  # 손님 자리 (C-213)
		scene.side_label(WorkReport.guest_text(scene.terr, b), 14)
	if b.id == "smithy" and b.days_left == 0:
		_smithy_section(scene)
	if b.id == "tavern" and b.days_left == 0:  # 구인 공고 (C-186)
		scene.side_box.add_child(scene.ledger_ui.notice_section())
	if b.id == "herb_hut" and b.days_left == 0:  # C-069: 사혈 치료 (병원이면 방침도)
		ResidentSide.clinic_section(scene, b)
	if b.id == "alchemy_lab" and b.days_left == 0:  # C-112: 마석 등불
		var lamp := Button.new()
		lamp.name = "LanternButton"
		lamp.text = "마석 등불 만들기 (마석 1 · 연금 기름 1)"
		lamp.tooltip_text = "밤 가방에 넣고 지하 묘소 3층에 가면 쓰는 등불" + ("\n(%s)" % SmithyWork.lantern_block(scene.terr) if SmithyWork.lantern_block(scene.terr) != "" else "")
		lamp.disabled = SmithyWork.lantern_block(scene.terr) != "" or scene.day_done
		lamp.pressed.connect(func() -> void:
			if SmithyWork.craft_lantern(scene.terr):
				scene.add_event("마석 등불을 만들었다.")
			scene.refresh())
		scene.side_box.add_child(lamp)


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


## 건축소 창 「공사 줄」 (C-153): 줄 순서대로 번호 · 이름 · 상태 · ▲ ▼ 한 칸씩 · ✕ 취소. 이어진 같은 종류 치울 곳은 한 줄로 묶음 (▾ 펼침 · ▴ 접음)
static func queue_section(scene: TerritoryScene) -> void:
	var count: int = scene.terr.work_queue().size()
	scene.side_label("공사 줄 %d" % count if count > 0 else "공사 줄: 비어 있음", 14)
	var box := VBoxContainer.new()
	box.name = "WorkQueue"
	box.add_theme_constant_override("separation", 2)
	var rows: Array[Dictionary] = _queue_rows(scene)
	for i in rows.size():
		box.add_child(_queue_row(scene, i, rows))
	scene.side_box.add_child(box)


## 보이는 줄 하나 (접힌 묶음은 통째로)를 위 (−1) · 아래 (+1) 줄과 맞바꿈
static func _queue_move(scene: TerritoryScene, index: int, step: int) -> void:
	var rows: Array[Dictionary] = _queue_rows(scene)
	if index + step < 0 or index + step >= rows.size():
		return
	var row: Dictionary = rows[index]
	var moved: String = ClearWork.work_key((row.items as Array)[0])
	rows[index] = rows[index + step]
	rows[index + step] = row
	var keys: Array[String] = []
	for r in rows:
		for item: Dictionary in r.items:
			keys.append(ClearWork.work_key(item))
	ClearWork.set_work_order(scene.terr, keys)
	scene.terr.logistics.wake_builders()
	scene.refresh()
	_queue_follow(scene, moved, "Up" if step < 0 else "Down")


## 마우스 화살표가 옮겨 간 줄의 같은 버튼을 따라감 (이어서 누르게). 줄이 창 밖이면 굴림
static func _queue_follow(scene: TerritoryScene, key: String, button_name: String) -> void:
	await scene.get_tree().process_frame  # 새 줄의 자리가 잡힌 뒤
	var box: Node = scene.side_box.find_child("WorkQueue", false, false)
	var rows: Array[Dictionary] = _queue_rows(scene)
	for i in rows.size():
		if box == null or i >= box.get_child_count() or not (rows[i].items as Array).any(func(it: Dictionary) -> bool: return ClearWork.work_key(it) == key):
			continue
		var button: Button = box.get_child(i).get_node(button_name)
		scene.select_scroll.ensure_control_visible(button)
		await scene.get_tree().process_frame
		if is_instance_valid(button) and button.is_inside_tree():
			button.warp_mouse(button.size / 2.0)
		return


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
	var row := HBoxContainer.new()
	var label := Button.new()
	label.flat = true
	label.alignment = HORIZONTAL_ALIGNMENT_LEFT
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.text = "%d. %s%s — %s" % [rows[index].rank, queue_name(scene, item), " × %d ▾" % items.size() if many else (" ▴" if not fold.is_empty() else ""), _queue_state(scene, item)]
	label.add_theme_font_size_override("font_size", 13)
	label.clip_text = true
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
	for step: int in [-1, 1]:
		var move := Button.new()
		move.name = "Up" if step < 0 else "Down"
		move.text = "▲" if step < 0 else "▼"
		move.tooltip_text = "한 칸 위로" if step < 0 else "한 칸 아래로"
		move.disabled = scene.day_done or index + step < 0 or index + step >= rows.size()
		move.pressed.connect(func() -> void: _queue_move(scene, index, step))
		row.add_child(move)
	var raising: bool = item.kind == "site" and bool((item.b as Dictionary).get("upgrading", false))
	var x := Button.new()
	x.name = "Cancel"
	x.text = "✕"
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
	row.add_child(title)
	for key: String in short:
		var have: int = maxi(scene.terr.available(key), 0)
		row.add_child(MaterialLink.cell(scene.terr, key, "%s %d / %d" % [Goods.title(key), have, int(need[key])], have, int(need[key]), 13, CozyTheme.LEAF, CozyTheme.ROSE))
	scene.side_box.add_child(row)


## 가공 주문 (C-077): 「나무 2 → 판자 1 · 30분」 · 「만들 수 [−] n [+] [∞ 계속]」 · 진행 막대. 0개면 「만들 수」 줄이 깜빡.
## 제재소 · 벽돌 가마 (C-303)는 「채울 수」: 자원마다 숫자 하나를 같이 쓰고, 막대 = 지금 영지에 있는 양 / 채울 수.
## − / + 는 1씩, Shift + 누르기 = 5씩 (rules.craft_step_big). 숫자 칸을 눌러 직접 입력 (0 ~ 99, Enter로 적용)
static func craft_section(scene: TerritoryScene, b: Dictionary) -> void:
	var lg: Logistics = scene.terr.logistics
	var keep: bool = lg.is_keep(b)
	var made: String = lg.produce_res(b)
	var c: Dictionary = {"mode": "loop" if lg.keep_of(made) < 0 else "count", "goal": maxi(lg.keep_of(made), 0), "done": lg.stock(made)} if keep else lg.craft(b)
	c.told = true  # 건물 창을 열면 「다 만들었습니다」 알림은 봄
	var need: Dictionary = scene.terr.rules.produce_input.get(b.id, {})
	var ins: PackedStringArray = []
	for res: String in need:
		ins.append("%s %d" % [Goods.title(res), int(need[res])])
	var out: String = "%s 1" % Goods.title(lg.produce_res(b))
	scene.side_label("%s → %s · %d분" % [" · ".join(ins), out, int(scene.terr.rules.produce_minutes.get(b.id, 0))], 13)
	short_row(scene, need)
	var loop: bool = c.mode == "loop"
	var row := HBoxContainer.new()
	row.name = "CraftRow"
	row.add_theme_constant_override("separation", 4)
	var title := Label.new()
	title.text = "채울 수" if keep else "만들 수"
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
		var bar := ProgressBar.new()
		bar.name = "CraftBar"
		bar.show_percentage = false
		bar.custom_minimum_size = Vector2(0, 8)
		bar.max_value = int(c.goal)
		bar.value = mini(int(c.done), int(c.goal))
		scene.side_box.add_child(bar)
	scene.side_label(lg.craft_status(b), 12)
	if not loop and int(c.goal) == 0:  # 0개: 「만들 수」 줄이 깜빡
		var blink: Tween = row.create_tween().set_loops()
		blink.tween_property(row, "modulate:a", 0.35, 0.45)
		blink.tween_property(row, "modulate:a", 1.0, 0.45)


## 식당 · 빵집 (C-130): 「목표 [−] n [+] 인분 · 지금 22 / 30 (보관 60)」 · 메뉴 체크 (다음 레벨은 🔒, 재료 없으면 흐린 「(고기 없음)」) · 만드는 중.
## − / + 는 5씩, Shift + 누르기 = 20씩. 숫자 칸을 눌러 직접 입력 → Enter. 목표 0이면 줄이 깜빡 (C-077 「만들 수」와 같은 조작)
static func dish_section(scene: TerritoryScene, b: Dictionary) -> void:
	var k: Kitchen = scene.terr.kitchen
	var here: int = k.store_total(int(b.uid))
	var row := HBoxContainer.new()
	row.name = "TargetRow"
	row.add_theme_constant_override("separation", 4)
	var title := Label.new()
	title.text = "목표"
	title.add_theme_font_size_override("font_size", 13)
	row.add_child(title)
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
	var now := Label.new()
	now.name = "TargetNow"
	now.text = "인분 · 지금 %d / %d (보관 %d)" % [here, k.target(b), k.cap(b)]
	now.tooltip_text = "이 건물에 늘 이만큼 쌓아 둠. 모자라면 재료가 있는 메뉴를 골라 만들고, 닿으면 쉼.\n요리 · 빵은 상하지 않지만 보관 상한 넘게는 안 쌓임"
	now.mouse_filter = Control.MOUSE_FILTER_PASS
	now.add_theme_font_size_override("font_size", 13)
	row.add_child(now)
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
	_target_modes(scene, b, k)
	if k.target(b) == 0:  # 0: 「목표」 줄이 깜빡
		var blink: Tween = row.create_tween().set_loops()
		blink.tween_property(row, "modulate:a", 0.35, 0.45)
		blink.tween_property(row, "modulate:a", 1.0, 0.45)
	_menu_grid(scene, b, k)
	scene.side_label("음식: %s" % k.dishes_text(int(b.uid)), 12)
	scene.side_label(k.status_line(b), 12)


## 목표 단추 (C-307): 1일치 · 2일치 · 최대
static func _target_modes(scene: TerritoryScene, b: Dictionary, k: Kitchen) -> void:
	var quick := HBoxContainer.new()  # 목표 단추 (C-307): 1일치 · 2일치는 사람 수를, 최대는 보관 상한을 따라 저절로 늚
	quick.name = "TargetModes"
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
	scene.side_box.add_child(quick)


## 메뉴 켜기 / 끄기: 지금 레벨 것은 체크, 다음 레벨은 흐림
static func _menu_grid(scene: TerritoryScene, b: Dictionary, k: Kitchen) -> void:
	# 메뉴 켜기 / 끄기: 지금 레벨 것은 체크, 다음 레벨은 🔒 흐림
	var menu := GridContainer.new()
	menu.name = "MenuGrid"
	var wants: Dictionary = {}  # 켜 둔 메뉴에 드는 재료
	menu.columns = 2
	menu.add_theme_constant_override("h_separation", 8)
	menu.add_theme_constant_override("v_separation", 0)
	var level: int = int(b.get("level", 1))
	for rec: Dictionary in k.menu(b):
		var id: String = String(rec.id)
		var check := CheckBox.new()
		check.name = "Menu_" + id
		check.focus_mode = Control.FOCUS_NONE
		check.add_theme_font_size_override("font_size", 13)
		var ins: PackedStringArray = []
		for res: String in rec.input:
			ins.append("%s %d" % [Goods.title(res), int(rec.input[res])])
		check.tooltip_text = "%s → %d인분 · 포만감 +%d%s · %d분" % [" + ".join(ins), int(rec.out), int(rec.satiety),
			" · 기분 +%d 「%s」" % [int(rec.mood), String(rec.get("mood_text", ""))] if int(rec.get("mood", 0)) > 0 else "", int(rec.minutes)]
		if int(rec.level) > level:
			check.text = "%s 🔒%d레벨" % [rec.name, int(rec.level)]
			check.disabled = true
			check.modulate.a = 0.5
		else:
			var lack: String = k.lacking(rec)
			for res: String in (rec.input if Kitchen.menu_on(b, id) else {}):
				wants[res] = maxi(int(wants.get(res, 0)), int(rec.input[res]))
			check.text = String(rec.name) + (" (%s 없음)" % lack if lack != "" else "")
			check.button_pressed = Kitchen.menu_on(b, id)
			if lack != "":
				check.add_theme_color_override("font_color", CozyTheme.INK2)
				check.add_theme_color_override("font_pressed_color", CozyTheme.INK2)
			check.toggled.connect(func(_on: bool) -> void:
				k.toggle_menu(b, id)
				scene.refresh())
		menu.add_child(check)
	scene.side_box.add_child(menu)
	short_row(scene, wants)


static func storage_section(scene: TerritoryScene, b: Dictionary) -> void:
	var lg: Logistics = scene.terr.logistics
	var data: BuildingData = TerritoryLogic.building_data(b.id)
	var kinds: Array = data.storage.keys().filter(func(r: String) -> bool: return Logistics.STORED.has(r))
	if not kinds.is_empty():
		var parts: PackedStringArray = []
		for res: String in ["wood", "plank", "ore", "grain"]:
			if kinds.has(res):
				parts.append("%s +%d" % [Goods.title(res), data.storage_cap(res, int(b.get("level", 1)))])
		scene.side_label("영지 상한 " + " · ".join(parts) + " (같은 묶음도 같이)", 13)
	match lg.stop_reason(b):
		"order" when lg.is_keep(b):  # C-303
			var goal: int = lg.keep_of(lg.produce_res(b))
			scene.side_label("%d개를 다 채워 쉬는 중 (쓰면 바로 다시)" % goal if goal > 0 else "채울 수가 0이라 쉬는 중", 13)
		"held":
			scene.side_label("공사에 쓸 %s 남겨 두고 쉬는 중" % BattleTypes.josa(Goods.title(lg.held_raw(b)), "을", "를"), 13)
		"order":
			scene.side_label("주문 끝 — 일꾼은 자리에 앉아 쉬는 중 (만들 수를 올리면 바로)" if int(lg.craft(b).goal) > 0 else "만들 수가 0개라 쉬는 중", 13)
		"full":
			scene.side_label("창고가 가득 차 쉬는 중 — 창고를 짓거나 올리세요", 13)
		"input":
			scene.side_label("원료가 없어 쉬는 중", 13)


## 대장간 건물 창 (C-278): 만들기 · 강화는 모두 대장간 창에서. 여기는 여는 단추와 만드는 중 한 줄만
static func _smithy_section(scene: TerritoryScene) -> void:
	var open := Button.new()
	open.name = "SmithyOpen"
	open.text = "제작하기"
	open.custom_minimum_size = Vector2(0, 40)
	CozyTheme.style_button(open, CozyTheme.MINT)
	open.pressed.connect((func() -> void: TownWindows.open_smithy(scene)))
	scene.side_box.add_child(open)
	if not scene.terr.orders.is_empty():
		scene.side_label("만드는 중: %s (%s)" % [SmithyScreen.order_names(scene.terr), SmithyScreen.done_text(scene.terr, scene.terr.orders[0], scene.order_end()) + " 완성"], 13)


## 예비 현장 창 (C-116): 「예비 현장 · 3번째」 · 비용 줄마다 창고 / 비용 (모자란 줄은 빨강) · 「맨 위로」
static func blueprint_section(scene: TerritoryScene, b: Dictionary) -> void:
	var rank: int = scene.terr.pending_rank(b)
	scene.side_label("예비 현장 · %d번째 — 창고에 비용이 다 모이면 한꺼번에 내고, 건축공이 와서 지어요. 모자라면 건너뛰고 다음 현장부터" % rank, 13)
	var got: Dictionary = scene.terr.bound(b)  # 옛 저장에서 이미 묶인 몫
	var need: Dictionary = b.get("need", {})
	var box := VBoxContainer.new()
	box.name = "BlueprintCost"
	box.add_theme_constant_override("separation", 0)
	for key: String in b.get("cost", {}):
		var have: int = int(got.get(key, 0)) + (maxi(scene.terr.available(key), 0) if need.has(key) else 0)
		var want: int = int(b.cost[key])
		var label: Control = MaterialLink.cell(scene.terr, key, "%s %d / %d" % [Goods.title(key), have, want], have if need.has(key) else want, want, 13, CozyTheme.LEAF, CozyTheme.ROSE)
		label.name = "Need_" + key
		label.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		box.add_child(label)
	scene.side_box.add_child(box)
	var first := Button.new()
	first.name = "BlueprintFirst"
	first.text = "맨 위로"
	first.tooltip_text = "이 현장이 창고의 재료를 가장 먼저 씀"
	first.disabled = rank <= 1
	first.pressed.connect(func() -> void:
		scene.terr.blueprint_first(int(b.uid))
		scene.refresh())
	scene.side_box.add_child(first)
