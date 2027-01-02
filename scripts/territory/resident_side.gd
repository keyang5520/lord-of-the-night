class_name ResidentSide
extends RefCounted
## 오른쪽 창: 영지민 한 사람 (screens.md ⑮ 「상태창」). 건물 창과 같은 폭 · 같은 글 크기 (15 · 13 · 12).
## 위에서 아래로: 사진 · 이름 · 지금 하는 일 → 걱정거리와 고치는 단추 → (일이 없으면) 어울리는 일터 → 기분과 까닭 → 재주 · 특성 → 접어 둔 「자세히」. 맨 아래 큰 단추 [일 정하기]


## 일터 고르기 목록 (관리창 줄 · 상태창, C-052): [uid, 글, 툴팁, 못 고름]. 맨 위 「노는 중」(0), 그다음 칸 있는 건물 (일 이름 · 앉은 수/칸)
## recommend: 그 사람의 솜씨가 맞는 건물 글 끝에 「★ 추천」 (관리창, C-107)
static func workplace_items(scene: TerritoryScene, p: Dictionary, recommend: bool = false) -> Array:
	var book: ResidentBook = scene.terr.book
	var items: Array = [[0, "노는 중", "칸에서 빼기 (건축공이 없으면 공사를 도움)", false]]
	for b in scene.terr.buildings:
		var data: BuildingData = TerritoryLogic.building_data(b.id)
		var kind: String = data.slot_kind()
		if kind == "":
			continue
		var cap: int = data.slots(kind, int(b.get("level", 1)))
		var label: String = "%s %d/%d%s" % [data.display_name, book.sent_to(b.uid).size(), cap, " (짓는 중)" if b.days_left > 0 else ""]
		var skill: String = String(ResidentBook.SKILL_FOR.get(b.id, ""))
		if recommend and skill != "" and int((p.get("skills", {}) as Dictionary).get(skill, 0)) > 0:
			label += " ★ 추천"
		items.append([int(b.uid), label, "%s · %s" % [ResidentBook.JOB_TEXT[kind], data.worker if data.worker != "" else data.display_name],
			book.free_seats(b) <= 0 and int(p.work_pref) != int(b.uid)])
	return items


static func resident_view(scene: TerritoryScene, id: int) -> void:
	var book: ResidentBook = scene.terr.book
	var p: Dictionary = book.by_id(id)
	if p.is_empty():
		scene.side_box.add_child(DayKit.text("이 영지민은 이제 영지에 없어요", PersonLook.SIDE_BODY, CozyTheme.INK2, 200.0))
		PersonLook.foot_button(scene, "목록", CozyTheme.PAPER2, func() -> void: scene.open_view("residents"), "ResidentBack")
		return
	GameStore.now.first("first_resident_window")  # 처음 영지민 상태창 (C-061)
	var table: ResidentTable = book.table
	var mood: int = book.mood(p)
	var place: Dictionary = PersonLook.work_of(scene.terr, p)
	var side: VBoxContainer = scene.side_box
	var worry: Control = PersonLook.trouble_strip(scene, p, PersonLook.SIDE_BODY)
	var photo: PanelContainer = DayKit.slot(PixelArt.servant(p.id, String(p.get("gender", ""))), 66.0, CozyTheme.SKY)  # 사람 18×29의 두 배
	(photo.get_child(0) as Control).custom_minimum_size.x = 44
	var parts: Array = PersonLook.side_head(scene, photo, "%s %s" % [p.name, PersonLook.sex(p)], "겁에 질림" if scene.terr.secret.is_shut(p) else book.activity(p), CozyTheme.BAD if worry != null else (CozyTheme.WARN if place.is_empty() else CozyTheme.GOOD), "ResidentNow")
	side.add_child(parts[0])
	_rank_and_wage(scene, book, p, parts[2], book.rank_label(p), scene.terr.wages.wage_text(p), int(p.get("debt", 0)))
	var about: String = "%s · %s · %s" % [book.years_text(p), table.races.get(p.race, p.race), table.origins.get(p.origin, p.origin)]
	if bool(p.get("wanted", false)):  # 정화령 피난민 (C-137): 수색 명단
		about += " · 🔍 수색 명단%s" % (" (%s)" % String(p.refugee_role) if p.has("refugee_role") else "")
	var sub: Label = DayKit.text(about, PersonLook.SIDE_NOTE, CozyTheme.INK2, 120.0)
	sub.name = "ResidentSub"
	(parts[1] as Control).add_child(sub)
	var bond_line: Button = bond_button(scene, p, "BondLine")  # ♥ 그레타와 서로 좋아함 (C-256)
	if bond_line != null:
		side.add_child(bond_line)
	if String(p.get("quote", "")) != "":  # 정해진 사람의 한마디 (C-063 첫 건축공)
		var quote: Label = DayKit.text("「%s」" % p.quote, PersonLook.SIDE_BODY, CozyTheme.INK2, 200.0)
		quote.name = "QuoteLine"
		side.add_child(quote)
	if worry != null:
		side.add_child(worry)
	if place.is_empty():
		side.add_child(DayKit.text("어울리는 일터", PersonLook.SIDE_BODY))
		side.add_child(PersonLook.place_cards(scene, p, PersonLook.SIDE_NOTE, scene.refresh))
	else:
		side.add_child(_work_line(scene, p, place))
	DaySceneUi.bet_section(scene, p)  # 일 내기 (C-309)
	side.add_child(PersonLook.rule())
	_mood_part(scene, p, mood)
	side.add_child(PersonLook.rule())
	side.add_child(PersonLook.traits_row(book, p, PersonLook.SIDE_NOTE))
	_touch_buttons(scene, book, p)
	_more_part(scene, p, PersonLook.fold(scene, "자세히 (몸 · 근무 · 집 · 사이)", "resident_more"))
	_foot(scene, p, place)


## 지금 일터 한 줄: [나오는 것] 식당 · 효율 120% … [빼기]
static func _work_line(scene: TerritoryScene, p: Dictionary, place: Dictionary) -> HBoxContainer:
	var book: ResidentBook = scene.terr.book
	var line: HBoxContainer = DayKit.row(6)
	line.add_child(DayKit.picture(PersonLook.building_icon(scene.terr, place), 24.0))
	var words: Label = DayKit.text("%s · 효율 %d%%" % [TerritoryLogic.building_data(place.id).display_name, roundi(book.efficiency(p) * 100)], PersonLook.SIDE_BODY)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.add_child(words)
	var unseat: Button = DayKit.button("빼기", "tab", func() -> void:  # 칸을 비우고 노는 영지민으로 (C-116)
		book.unseat(p)
		scene.prompt.text = "%s: %s에서 뺐어요." % [p.name, TerritoryLogic.building_data(place.id).display_name]
		scene.refresh(), "UnseatButton")
	unseat.tooltip_text = "이 사람을 지금 일하는 건물 칸에서 빼 노는 영지민으로"
	unseat.disabled = scene.day_done
	_small(unseat)
	line.add_child(unseat)
	return line


static func _small(b: Button) -> void:
	b.custom_minimum_size.y = 28
	b.add_theme_font_size_override("font_size", PersonLook.SIDE_BODY)


## 기분 ▬▬▬ 52 + 까닭 (나쁜 것 먼저) + 태도 한 줄 (C-158)
static func _mood_part(scene: TerritoryScene, p: Dictionary, mood: int) -> void:
	var book: ResidentBook = scene.terr.book
	var line: HBoxContainer = DayKit.row(8)
	line.add_child(DayKit.text("기분", PersonLook.SIDE_BODY))
	line.add_child(PersonLook.mood_bar(book, mood, 10.0))
	var number: Label = DayKit.text(("%d %s" % [mood, book.bar_stage_text("mood", mood)]).strip_edges(), PersonLook.SIDE_BODY, CozyTheme.BAD if mood < 30 else CozyTheme.INK)
	number.name = "BarStage_mood"
	line.add_child(number)
	scene.side_box.add_child(line)
	scene.side_box.add_child(PersonLook.reason_rows(book.mood_reasons(p), PersonLook.SIDE_NOTE, 4))
	var att: String = book.attitude(p, mood)
	if att != "follow":
		var said: Label = DayKit.text("%s %s (%s)" % [book.attitude_icon(att), book.attitude_name(att), book.attitude_reason(p)], PersonLook.SIDE_NOTE, ResidentManager.attitude_color(att), 200.0)
		said.name = "AttitudeIcon"
		scene.side_box.add_child(said)


## 맨 아래: [목록] [떠나보내기] [일 정하기 ▾]
static func _foot(scene: TerritoryScene, p: Dictionary, place: Dictionary) -> void:
	var book: ResidentBook = scene.terr.book
	PersonLook.foot_button(scene, "목록", CozyTheme.PAPER2, func() -> void: scene.open_view("residents"), "ResidentBack").tooltip_text = "영지민 창으로"
	if not p.has("companion_id"):  # 떠나보내기 (C-186): 영지에서 내보냄
		var who: Array[Dictionary] = [p]
		var block: String = book.dismiss_block(who)
		var away: Button = PersonLook.foot_button(scene, "떠나보내기", CozyTheme.PINK, func() -> void: ask_dismiss(scene, who, func() -> void: scene.open_view("residents")), "SendAway")
		away.tooltip_text = block if block != "" else "이 사람을 영지에서 내보냄"
		away.disabled = scene.day_done or block != ""
	# 일터 = 건물 칸 (residents.md 7-1, C-052): 일은 그 건물이 정함
	var job: OptionButton = _pick("JobPick", workplace_items(scene, p, true), int(p.work_pref), scene.day_done, func(uid: Variant) -> void:
		book.seat_by_hand(p, int(uid))
		scene.refresh())
	job.text = "일 정하기" if place.is_empty() else "일 바꾸기"
	PersonLook.foot_look(job, CozyTheme.MINT, true)
	job.alignment = HORIZONTAL_ALIGNMENT_CENTER
	scene.select_foot.visible = true
	scene.select_foot.add_child(job)


const DISMISS_NAMES: int = 6  # 확인 창에 적는 이름 수, 넘으면 「그 밖에 n명」


## 떠나보내기 확인 창 (상태창 · 영지민 창이 같이 씀): 치르는 값을 줄로 보이고 [예]면 내보낸 뒤 done
static func ask_dismiss(scene: TerritoryScene, list: Array[Dictionary], done: Callable) -> void:
	var book: ResidentBook = scene.terr.book
	var go: Array[Dictionary] = book.dismiss_cost(list).go
	if go.is_empty():
		return
	ConfirmBox.ask("%s 떠나보낼까요?" % (BattleTypes.josa(String(go[0].name), "을", "를") if go.size() == 1 else "%d명을" % go.size()), dismiss_notes(scene.terr, list), func() -> void:
		var said: String = book.dismiss(list)
		scene.add_event(said)
		scene.prompt.text = said
		done.call())


## 확인 창의 줄들: 해당하는 것만
static func dismiss_notes(t: TerritoryLogic, list: Array[Dictionary]) -> Array[String]:
	var cost: Dictionary = t.book.dismiss_cost(list)
	var r: TerritoryRules = t.rules
	var names := func(people: Array) -> String: return " · ".join(people.map(func(p: Dictionary) -> String: return String(p.name)))
	var go: Array[Dictionary] = cost.go
	var notes: Array[String] = []
	if go.size() > 1:
		notes.append(String(names.call(go.slice(0, DISMISS_NAMES))) + (" · 그 밖에 %d명" % (go.size() - DISMISS_NAMES) if go.size() > DISMISS_NAMES else ""))
	if int(cost.suspicion) > 0:
		notes.append("· 의심 +%d" % int(cost.suspicion))
	if int(cost.owed_suspicion) > 0:
		notes.append("· 밀린 품삯이 있는 %d명 때문에 의심 +%d 더" % [int(cost.owed), int(cost.owed_suspicion)])
	if not (cost.spouses as Array).is_empty():
		notes.append("· 남는 사람: %s (♥) 기분 −%d, %d일" % [names.call(cost.spouses), absi(r.couple_split_mood), r.couple_split_days])
	if not (cost.partners as Array).is_empty():
		notes.append("· 남는 사람: %s (♥) 기분 −%d, %d일" % [names.call(cost.partners), absi(r.dismiss_partner_mood), r.dismiss_partner_days])
	if not (cost.mates as Array).is_empty():
		notes.append("· 남는 사람: 같은 집 %d명 기분 −%d, %d일" % [(cost.mates as Array).size(), absi(r.dismiss_house_mood), r.dismiss_house_days])
	if not (cost.stay as Array).is_empty():
		notes.append("· %s 떠나보낼 수 없어 남습니다" % BattleTypes.josa(String(names.call(cost.stay)), "은", "는"))
	return notes


## 이름 옆 「★3 · 품삯 4」 · 밀린 품삯
static func _rank_and_wage(scene: TerritoryScene, book: ResidentBook, p: Dictionary, name_row: HBoxContainer, rank: String, wage: String, owed: int) -> void:
	if rank != "" or wage != "" or owed > 0:  # 이름 옆 「★3 · 품삯 4」 · 「품삯 1」 (C-258 · C-317)
		var bits: PackedStringArray = []
		if rank != "":
			bits.append(rank)
		if wage != "":
			bits.append(wage)
		elif rank == "":
			bits.append("밀린 품삯 %d" % owed)
		var mark := Label.new()
		mark.name = "RankMark"
		mark.text = " · ".join(bits)
		var tips: PackedStringArray = []
		if rank != "":
			tips.append(book.rank_tip(p))
		if scene.terr.wages.wage_of(p) > 0 and rank == "":
			tips.append("품삯 하루 금화 %d (06:00)" % scene.terr.wages.wage_of(p))
		if owed > 0:
			tips.append("밀린 품삯 %d" % owed)
		mark.tooltip_text = "\n".join(tips)
		mark.mouse_filter = Control.MOUSE_FILTER_STOP
		mark.add_theme_font_size_override("font_size", PersonLook.SIDE_NOTE)
		mark.add_theme_color_override("font_color", CozyTheme.WARN)
		name_row.add_child(mark)


## 영주의 손길: 창가의 눈빛 (C-031 ⑥) · 같은 집에
static func _touch_buttons(scene: TerritoryScene, book: ResidentBook, p: Dictionary) -> void:
	# 영주의 손길: 창가의 눈빛 (C-031 ⑥) · 불러서 칭찬 · 경고 · ♥ 같은 집에 (C-031 ①)
	var actions := HFlowContainer.new()
	var life: VillageLife = scene.terr.life
	var gaze_why: String = life.gaze_block(p)
	var gaze := Button.new()
	gaze.name = "GazeButton"
	_small(gaze)
	gaze.focus_mode = Control.FOCUS_NONE
	gaze.text = "창가의 눈빛 %d/%d" % [life.gaze_left(), scene.terr.rules.gaze_per_day]
	gaze.disabled = gaze_why != "" or scene.day_done
	gaze.tooltip_text = "창가의 눈빛: %d시간 동안 일 속도 +%d%% · 안 지침 · 눈이 붉게 빛남. 쓸 때마다 의심 +%d%s%s" % [scene.terr.rules.gaze_minutes / 60, roundi(scene.terr.rules.gaze_speed * 100), life.gaze_suspicion(),
		" (목마른 영주: 굶주린 눈은 감추기 어려움)" if scene.terr.lord_thirsty() else "", "\n못 씀: " + gaze_why if gaze_why != "" else ""]
	gaze.pressed.connect(func() -> void:
		scene.add_event(life.gaze(p))
		scene.refresh())
	actions.add_child(gaze)
	var crush: int = life.crush_of(int(p.id))
	if crush >= 0 and not life.with_partner(int(p.id)):
		var together := Button.new()
		together.name = "TogetherButton"
		together.focus_mode = Control.FOCUS_NONE
		_small(together)
		var pair: Array = life.crushes[crush]
		var other: Dictionary = book.by_id(int(pair[1]) if int(pair[0]) == int(p.id) else int(pair[0]))
		together.text = "♥ %s 같은 집에" % BattleTypes.josa(String(other.get("name", "?")), "과", "와")
		together.pressed.connect(func() -> void:
			scene.add_event(life.place_together(crush))
			scene.refresh())
		actions.add_child(together)
	scene.side_box.add_child(actions)


## 「자세히」: 몸 · 근무 · 사혈 · 집 · 사이 · 지금까지 · 일지
static func _more_part(scene: TerritoryScene, p: Dictionary, body: VBoxContainer) -> void:
	var book: ResidentBook = scene.terr.book
	body.add_child(PersonLook.body_lines(book, p))
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 4)
	body.add_child(grid)
	var shifts: Array = []
	for key: String in ResidentBook.SHIFT_TEXT:
		var locked: bool = key in ["night", "both"] and scene.terr.feature_lock() != ""
		shifts.append([key, ResidentBook.SHIFT_TEXT[key], {"day": "낮에 일하고 밤에 잠", "night": "영주가 사냥하는 밤에 일함: 산출 절반, 효율 −10%",
			"both": "낮·밤 둘 다: 산출 ×2, 수면 −80. 이틀이면 쓰러짐", "rest": "일 안 하고 잠"}[key] + ("\n(밤 근무는 %s)" % scene.terr.feature_lock() if locked else ""), locked])
	_pick_row(scene, grid, "근무", "ShiftPick", shifts, String(p.get("shift", "day")), func(key: Variant) -> void:
		p.shift = String(key)
		book.assign_jobs())
	_pick_row(scene, grid, "사혈", "DonatePick", [["", "보통", "", false], ["priority", "우선", "사혈을 먼저 받음", false], ["exclude", "빼기", "사혈을 받지 않음", false]], String(p.donate),
		func(key: Variant) -> void: p.donate = String(key))
	# 집 옮기기: 고르면 기분 미리보기 (C-005 4장)
	var homes: Array = [[int(p.home), scene.home_name(p.home) + (" (직접 고름)" if int(p.get("home_pref", 0)) != 0 else ""), "지금 사는 곳", false]]
	for uid in [0] + Array(book.home_options(p)):
		if uid == p.home:
			continue
		var preview: Dictionary = book.home_mood_preview(p, uid)
		homes.append([int(uid), "%s · 기분 %+d" % [scene.home_name(uid), preview.mood], "\n".join(preview.reasons) if not (preview.reasons as Array).is_empty() else "자리 효과 차이 없음", false])
	_pick_row(scene, grid, "집", "HomePick", homes, int(p.home), func(uid: Variant) -> void:
		book.set_home(p, int(uid))
		scene.prompt.text = "%s: %s 옮겼어요." % [p.name, BattleTypes.josa(scene.home_name(int(uid)), "으로", "로")])
	_people_part(scene, p, body)
	body.add_child(DayKit.text("사혈 %d번 (가볍게 빼고) · 피 맛 %s" % [p.donations, book.table.tastes.get(p.taste, p.taste)], PersonLook.SIDE_NOTE, CozyTheme.INK2, 200.0))
	body.add_child(DayKit.text("%s%s" % [book.grade_text(p), " · " + String(p.title) if String(p.get("title", "")) != "" else ""], PersonLook.SIDE_NOTE, CozyTheme.INK2, 200.0))  # 등급 (★은 처음 받은 그대로, C-330)
	body.add_child(DayKit.text("일지", PersonLook.SIDE_BODY))
	if (p.log as Array).is_empty():
		body.add_child(DayKit.text("아직 적힌 게 없어요.", PersonLook.SIDE_NOTE, CozyTheme.INK2))
	for l in (p.log as Array).slice(maxi((p.log as Array).size() - 8, 0)):
		body.add_child(DayKit.text("· " + String(l), PersonLook.SIDE_NOTE, CozyTheme.INK2, 200.0))


## 사이: ♥ 상대 (C-256) · 가족 · 친구 · 앙숙. 얼굴을 누르면 그 사람
static func _people_part(scene: TerritoryScene, p: Dictionary, body: VBoxContainer) -> void:
	var book: ResidentBook = scene.terr.book
	var flow := HFlowContainer.new()
	flow.add_theme_constant_override("h_separation", 4)
	flow.add_theme_constant_override("v_separation", 4)
	var bond: Dictionary = scene.terr.life.bond_of(int(p.id))
	if not bond.is_empty():
		_person_button(scene, flow, book.by_id(int(bond.id)), "♥ %s" % VillageLife.BOND_WORD[bond.kind], CozyTheme.PINK).name = "BondPerson"
	for kind: String in ["family", "friends", "rivals"]:
		for other_id in p[kind]:
			var o: Dictionary = book.by_id(int(other_id))
			if o.is_empty() or (kind == "family" and int(o.id) == int(p.get("spouse", 0))):
				continue
			_person_button(scene, flow, o, String({"family": "가족", "friends": "친구", "rivals": "앙숙"}[kind]), CozyTheme.PAPER2)
	if flow.get_child_count() == 0:
		flow.free()
		body.add_child(DayKit.text("아직 가까운 사람이 없어요.", PersonLook.SIDE_NOTE, CozyTheme.INK2))
		return
	body.add_child(flow)


static func _person_button(scene: TerritoryScene, flow: Container, o: Dictionary, kind: String, tint: Color) -> Button:
	var id: int = int(o.id)
	var b: Button = DayKit.button("%s · %s" % [kind, o.name], "tab", func() -> void: scene.select_person("p:%d" % id))
	b.icon = PersonLook.head(o)
	b.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_small(b)
	b.add_theme_font_size_override("font_size", PersonLook.SIDE_NOTE)
	CozyTheme.style_button(b, tint, 4.0)
	flow.add_child(b)
	return b


## ♥ 관계 한 줄 (C-256): 분홍 납작한 버튼, 누르면 상대의 상태창. 관계가 없으면 null
static func bond_button(scene: TerritoryScene, p: Dictionary, node_name: String) -> Button:
	var text: String = scene.terr.life.bond_text(p)
	if text == "":
		return null
	var other: int = int(scene.terr.life.bond_of(int(p.id)).id)
	var b := Button.new()
	b.name = node_name
	b.flat = true
	b.focus_mode = Control.FOCUS_NONE
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.text = text
	b.tooltip_text = "누르면 %s의 상태창" % scene.terr.book.by_id(other).name
	b.add_theme_font_size_override("font_size", 13)
	for key: String in ["font_color", "font_hover_color", "font_pressed_color"]:
		b.add_theme_color_override(key, CozyTheme.ROSE)
	b.pressed.connect(func() -> void: scene.select_person("p:%d" % other))
	return b


## 「이름 [고르기 ▾]」 한 줄 (웹의 <label> + <select>). items: [[키, 글, 툴팁, 막힘]]. 고르면 on_pick(키) 뒤 다시 그림
static func _pick_row(scene: TerritoryScene, grid: GridContainer, label: String, node_name: String, items: Array, current: Variant, on_pick: Callable) -> void:
	_grid_label(scene, grid, label)
	var pick: OptionButton = _pick(node_name, items, current, scene.day_done, func(key: Variant) -> void:
		on_pick.call(key)
		scene.refresh())
	pick.custom_minimum_size.y = 28
	pick.add_theme_font_size_override("font_size", PersonLook.SIDE_BODY)
	grid.add_child(pick)


static func _pick(node_name: String, items: Array, current: Variant, off: bool, on_pick: Callable) -> OptionButton:
	var pick := OptionButton.new()
	pick.name = node_name
	pick.focus_mode = Control.FOCUS_NONE
	pick.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pick.clip_text = true
	pick.fit_to_longest_item = false
	pick.disabled = off
	var keys: Array = []
	for i in items.size():
		var item: Array = items[i]
		keys.append(item[0])
		pick.add_item(String(item[1]))
		if String(item[2]) != "":
			pick.set_item_tooltip(i, String(item[2]))
		pick.set_item_disabled(i, bool(item[3]))
	pick.select(maxi(keys.find(current), 0))
	pick.item_selected.connect(func(index: int) -> void: on_pick.call(keys[index]))
	return pick


static func _grid_label(scene: TerritoryScene, grid: GridContainer, text: String, color: Color = CozyTheme.INK2) -> void:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", 13)
	l.add_theme_color_override("font_color", color)
	grid.add_child(l)


const POLICY_TEXT: Dictionary = {"light": "가볍게", "normal": "보통", "squeeze": "짜내기"}

## 치료소 창 (C-069): 오늘 사혈 n/자리 · 내일 사혈 받을 사람 · 빈혈 치료 중. 2레벨 (병원)부터 사혈 방침 고르기 (residents.md 5장)
static func clinic_section(scene: TerritoryScene, b: Dictionary) -> void:
	var t: TerritoryLogic = scene.terr
	var r: TerritoryRules = t.rules
	var side: VBoxContainer = scene.side_box
	var ward: bool = EveningVisits.is_hospital(t, b)
	var policy: String = EveningVisits.policy_of(t, b)
	var least: int = r.checkup_threshold if policy == "light" else int(r.donation_policies[policy])
	var staffed: bool = not t.book.seated(b.uid).is_empty()
	side.add_child(PersonLook.rule())
	side.add_child(WorkSide.head_row("사혈 치료", "" if staffed else "약초사가 앉으면 시작"))
	if staffed:
		var slots: int = EveningVisits.clinic_slots(t)
		var today: HBoxContainer = DayKit.row(6)
		today.name = "ClinicToday"
		today.add_child(DayKit.picture(PixelArt.icon("blood"), 20.0))
		today.add_child(DayKit.text("오늘", 13))
		today.add_child(DayKit.bar(mini(t.checkups_today, slots), float(slots), CozyTheme.ROSE, 8.0))
		today.add_child(DayKit.text("%d / %d명" % [mini(t.checkups_today, slots), slots], 13))
		side.add_child(today)
	if ward:
		var list: Array[Dictionary] = []
		for key: String in r.donation_policies:
			list.append({"id": key, "text": POLICY_TEXT[key], "tip": {"light": "혈액량 %d↑만 · 혈액량 −%d · 기분 +%d · 의심 없음\n%d명마다 %s" % [r.checkup_threshold, r.checkup_cost, int(r.mood_values.get("checkup", 0)), r.scale_checkup_every, FearText.gauge(r.scale_checkup)],
				"normal": "혈액량 %d↑ · 혈액량 −%d · 기분이 상함\n한 명마다 의심 +%d" % [int(r.donation_policies.normal), r.donation_cost, r.suspicion_donation],
				"squeeze": "혈액량 %d↑ · 혈액량 −%d · 기분이 상함\n한 명마다 의심 +%d · 뽑은 날 %s" % [int(r.donation_policies.squeeze), r.donation_cost, r.suspicion_donation, FearText.gauge(-r.scale_squeeze_day)]}[key]})
		side.add_child(WorkSide.pick_row(list, t.book.policy, "Policy_", scene.day_done, func(key: String) -> void:
			t.book.policy = key
			scene.refresh()))
	if not staffed:
		return
	var ready: int = t.book.people.filter(func(p: Dictionary) -> bool: return p.donate != "exclude" and int(p.blood_vol) >= least).size()
	side.add_child(WorkSide.fact_row(PixelArt.icon("servants"), "내일 받을 사람", "%d명 (혈액량 %d↑)" % [ready, least]))
	side.add_child(WorkSide.fact_row(PixelArt.icon("herb"), "부상 치료", Injuries.clinic_line(t, b).trim_prefix("부상 치료 "), "다친 영지민 한 명을 낫게 하는 데 걸리는 시간"))
	var anemic: int = t.book.people.filter(func(p: Dictionary) -> bool: return int(p.blood_vol) <= r.anemia_threshold).size()
	side.add_child(WorkSide.fact_row(PixelArt.icon("blood_pouch"), "빈혈 치료", "%d명 (혈액량 회복 ×%s)" % [anemic, str(r.anemia_heal_mult).trim_suffix(".0")]))
	if ward:
		var excluded: int = t.book.people.filter(func(p: Dictionary) -> bool: return p.donate == "exclude").size()
		var priority: int = t.book.people.filter(func(p: Dictionary) -> bool: return p.donate == "priority").size()
		side.add_child(WorkSide.fact_row(PixelArt.icon("orders"), "사혈 빼기 · 우선", "%d명 · %d명" % [excluded, priority], "영지민 상태창에서 바꿈"))
