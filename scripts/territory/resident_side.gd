class_name ResidentSide
extends RefCounted
## 오른쪽 창: 영지민 한 사람 (일 · 기분 · 사람들)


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
		scene.side_label("이 영지민은 이제 영지에 없어요.", 14)
		scene.back_to("residents")
		return
	GameStore.now.first("first_resident_window")  # 처음 영지민 상태창 (C-061)
	var table: ResidentTable = book.table
	var mood: int = book.mood(p)
	# ── 위 카드 (2026-12-09): 얼굴 · 이름 · 한 줄 소개 · 지금 하는 일, 막대 5개, 영주의 손길 버튼
	var parts: Array = scene.side_head(PixelArt.servant(p.id, String(p.get("gender", ""))), "%s %s" % [p.name, {"m": "♂", "f": "♀"}.get(p.get("gender", ""), "")])
	var head: HBoxContainer = parts[0]
	var info: VBoxContainer = parts[1]
	var name_row: HBoxContainer = parts[2]
	var rank: String = book.rank_label(p)
	var wage: String = scene.terr.wages.wage_text(p)
	var owed: int = int(p.get("debt", 0))
	_rank_and_wage(scene, book, p, name_row, rank, wage, owed)
	var hunger: int = scene.terr.hunger_stage(p)
	if hunger > 0:  # 배고픔 표정 (C-015)
		var hungry := scene.row_icon(HungerFace.face(hunger), Color.WHITE, "HungerIcon")
		hungry.custom_minimum_size = Vector2(22, 22)
		hungry.tooltip_text = WorkReport.hunger_tip(scene.terr, p)
		name_row.add_child(hungry)
	var att: String = book.attitude(p, mood)  # 태도 아이콘 (C-158)
	var att_label := Label.new()
	att_label.name = "AttitudeIcon"
	att_label.text = "%s %s" % [book.attitude_icon(att), book.attitude_name(att)]
	att_label.add_theme_font_size_override("font_size", 13)
	att_label.add_theme_color_override("font_color", CozyTheme.BAD if att in ["grudge", "leaving"] else (CozyTheme.GOOD if att in ["adore", "worship"] else CozyTheme.INK2))
	att_label.tooltip_text = "태도: " + book.attitude_reason(p)
	att_label.mouse_filter = Control.MOUSE_FILTER_STOP
	name_row.add_child(att_label)
	var sub := Label.new()
	sub.name = "ResidentSub"
	sub.text = "%s · %s · %s" % [scene.terr.book.years_text(p), table.races.get(p.race, p.race), table.origins.get(p.origin, p.origin)]
	if bool(p.get("wanted", false)):  # 정화령 피난민 (C-137): 수색 명단
		sub.text += " · 🔍 수색 명단%s" % (" (%s)" % String(p.refugee_role) if p.has("refugee_role") else "")
	sub.add_theme_font_size_override("font_size", 13)
	sub.add_theme_color_override("font_color", CozyTheme.INK2)
	info.add_child(sub)
	if String(p.get("quote", "")) != "":  # 정해진 사람의 한마디 (C-063 첫 건축공)
		var quote := Label.new()
		quote.name = "QuoteLine"
		quote.text = "「%s」" % p.quote
		quote.add_theme_font_size_override("font_size", 13)
		quote.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		info.add_child(quote)
	var now := Label.new()
	now.text = "지금: %s · 효율 %d%%" % [book.activity(p), roundi(book.efficiency(p) * 100)]
	now.add_theme_font_size_override("font_size", 13)
	now.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info.add_child(now)
	var bond_line: Button = bond_button(scene, p, "BondLine")  # ♥ 그레타와 서로 좋아함 (C-256)
	if bond_line != null:
		info.add_child(bond_line)
	scene.side_box.add_child(head)
	var reasons: PackedStringArray = []
	for r in book.mood_reasons(p):
		reasons.append("%s %+d" % [r.text, r.value])
	# 막대 4개 + 단계 이름 (C-158: 건강은 화면에서 뺌)
	var stats: Array = []
	for stat: Array in [["기분", mood, true, "기분 %d (기본 %d)\n%s" % [mood, scene.terr.rules.mood_base, "\n".join(reasons)], "mood"], ["배", int(p.satiety), true, "포만감 %d / 100" % int(p.satiety), "satiety"],
			["피로", int(p.fatigue), false, "피로도 %d / 100 (높을수록 나쁨)" % int(p.fatigue), "fatigue"], ["혈액량", int(p.blood_vol), true, "혈액량 %d / 100" % int(p.blood_vol), "blood_vol"]]:
		stats.append([stat[0], stat[1], stat[2], stat[3], "BarStage_" + String(stat[4]), ("%d %s" % [int(stat[1]), book.bar_stage_text(String(stat[4]), int(stat[1]))]).strip_edges()])
	scene.side_bars(stats)
	DaySceneUi.bet_section(scene, p)  # 일 내기 (C-309)
	_touch_buttons(scene, book, p)
	# ── 탭 3개: 일 · 집 / 기분 / 사람
	scene.side_tabs("ResidentTab_", {"work": "일 · 집", "mood": "기분", "people": "사람"}, scene.resident_tab, func(key: String) -> void:
		scene.resident_tab = key
		scene.refresh())
	match scene.resident_tab:
		"mood":
			_resident_mood_tab(scene, p, mood)
		"people":
			_resident_people_tab(scene, p)
		_:
			_resident_work_tab(scene, p)
	if not p.has("companion_id"):  # 떠나보내기 (C-186): 영지에서 내보냄
		var away := Button.new()
		away.name = "SendAway"
		away.text = "떠나보내기"
		away.focus_mode = Control.FOCUS_NONE
		var who: Array[Dictionary] = [p]
		var block: String = book.dismiss_block(who)
		away.tooltip_text = block if block != "" else "이 사람을 영지에서 내보냄"
		away.disabled = scene.day_done or block != ""
		away.pressed.connect(func() -> void: ask_dismiss(scene, who, func() -> void: scene.open_view("residents")))
		scene.side_box.add_child(away)
	scene.back_to("residents")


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
	if rank != "" or wage != "" or owed > 0:  # 이름 옆 「★3 · 품삯 4」 · 「품삯 1」 · 「품삯 없음」 (C-258 · C-317)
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
		elif wage != "" and scene.terr.wages.wage_of(p) == 0:
			tips.append("일터가 없으면 품삯이 없습니다")
		if owed > 0:
			tips.append("밀린 품삯 %d" % owed)
		mark.tooltip_text = "\n".join(tips)
		mark.mouse_filter = Control.MOUSE_FILTER_STOP
		mark.add_theme_font_size_override("font_size", 13)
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
	gaze.text = "눈빛 %d/%d" % [life.gaze_left(), scene.terr.rules.gaze_per_day]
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
		var pair: Array = life.crushes[crush]
		var other: Dictionary = book.by_id(int(pair[1]) if int(pair[0]) == int(p.id) else int(pair[0]))
		together.text = "♥ %s 같은 집에" % BattleTypes.josa(String(other.get("name", "?")), "과", "와")
		together.pressed.connect(func() -> void:
			scene.add_event(life.place_together(crush))
			scene.refresh())
		actions.add_child(together)
	scene.side_box.add_child(actions)


## 「일 · 집」 탭: 일 · 칸 · 근무 · 사혈 · 집을 누르면 펼쳐지는 버튼 하나씩 + 솜씨 · 특성
static func _resident_work_tab(scene: TerritoryScene, p: Dictionary) -> void:
	var book: ResidentBook = scene.terr.book
	var table: ResidentTable = book.table
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 10)
	# 일터 = 건물 칸 (residents.md 7-1, C-052): 일은 그 건물이 정함
	_pick_row(scene, grid, "일터", "JobPick", workplace_items(scene, p), int(p.work_pref), func(uid: Variant) -> void: book.seat_by_hand(p, int(uid)))
	if int(p.get("work_pref", 0)) != 0:  # 일터에서 빼기 (C-116): 칸을 비우고 노는 영지민으로
		grid.add_child(Control.new())
		var unseat := Button.new()
		unseat.name = "UnseatButton"
		unseat.text = "일터에서 빼기"
		unseat.tooltip_text = "이 사람을 지금 일하는 건물 칸에서 빼 노는 영지민으로"
		unseat.disabled = scene.day_done
		unseat.pressed.connect(func() -> void:
			var where: Dictionary = scene.terr.by_uid(int(p.work_pref))
			book.unseat(p)
			if not where.is_empty():
				scene.prompt.text = "%s: %s에서 뺐어요." % [p.name, TerritoryLogic.building_data(where.id).display_name]
			scene.refresh())
		grid.add_child(unseat)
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
	scene.side_box.add_child(grid)
	if book.likes_alone(p):
		scene.side_label(ResidentBook.SOLO_TEXT, 13)
	var skills: PackedStringArray = []
	for key: String in p.skills:
		skills.append("%s %s" % [table.skills.get(key, key), "★".repeat(int(p.skills[key]))])
	scene.side_label("솜씨: " + (", ".join(skills) if not skills.is_empty() else "없음"), 13)
	var traits := HFlowContainer.new()
	var title := Label.new()
	title.text = "특성:"
	title.add_theme_font_size_override("font_size", 13)
	traits.add_child(title)
	for trait_id: String in p.traits:
		var chip := Label.new()
		chip.text = table.trait_name(trait_id)
		chip.tooltip_text = table.trait_desc(trait_id)
		chip.mouse_filter = Control.MOUSE_FILTER_STOP
		chip.add_theme_font_size_override("font_size", 13)
		chip.add_theme_color_override("font_color", CozyTheme.WARN)
		traits.add_child(chip)
	if (p.traits as Array).is_empty():
		title.text = "특성: 없음"
	scene.side_box.add_child(traits)


## 「기분」 탭: 기분 이유 (+ 초록 · − 빨강) · 태도 (C-158) · 사혈 · 피 맛
static func _resident_mood_tab(scene: TerritoryScene, p: Dictionary, mood: int) -> void:
	var book: ResidentBook = scene.terr.book
	scene.side_label("기분 %d (기본 %d)" % [mood, scene.terr.rules.mood_base], 15)
	var list: Array = book.mood_reasons(p)
	if list.is_empty():
		scene.side_label("특별한 일 없음", 13)
	for r in list:
		var row := HBoxContainer.new()
		var text := Label.new()
		text.text = String(r.text)
		text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		text.add_theme_font_size_override("font_size", 13)
		row.add_child(text)
		var value := Label.new()
		value.text = "%+d" % int(r.value)
		value.add_theme_font_size_override("font_size", 13)
		value.add_theme_color_override("font_color", CozyTheme.GOOD if int(r.value) > 0 else CozyTheme.BAD)
		row.add_child(value)
		scene.side_box.add_child(row)
	scene.side_box.add_child(HSeparator.new())
	var att: String = book.attitude(p, mood)
	scene.side_label("태도 %s %s — %s" % [book.attitude_icon(att), book.attitude_name(att), book.attitude_reason(p)], 13)
	scene.side_label("사혈 %d번 (가볍게 빼고) · 피 맛 %s" % [p.donations, book.table.tastes.get(p.taste, p.taste)], 13)
	scene.side_label("%s%s" % [book.grade_text(p), " · " + String(p.title) if String(p.get("title", "")) != "" else ""], 13)  # 등급 (★은 처음 받은 그대로, C-330)


## 「사람」 탭: 관계 (가족 · 친구 · 앙숙, 누르면 그 사람) · 일지
static func _resident_people_tab(scene: TerritoryScene, p: Dictionary) -> void:
	var book: ResidentBook = scene.terr.book
	var any: bool = false
	var bond: Dictionary = scene.terr.life.bond_of(int(p.id))
	if not bond.is_empty():  # 맨 위 ♥ 관계 (C-256): 부부 · 연인 · 서로 좋아함
		any = true
		var o: Dictionary = book.by_id(int(bond.id))
		var lover := Button.new()
		lover.name = "BondPerson"
		lover.flat = true
		lover.alignment = HORIZONTAL_ALIGNMENT_LEFT
		lover.icon = PixelArt.servant(int(o.id), String(o.get("gender", "")))
		lover.text = "♥ %s · %s" % [VillageLife.BOND_WORD[bond.kind], o.name]
		lover.add_theme_color_override("font_color", CozyTheme.ROSE)
		var lid: int = int(o.id)
		lover.pressed.connect(func() -> void: scene.select_person("p:%d" % lid))
		scene.side_box.add_child(lover)
	for kind: String in ["family", "friends", "rivals"]:
		for other_id in p[kind]:
			var o: Dictionary = book.by_id(int(other_id))
			if o.is_empty() or (kind == "family" and int(o.id) == int(p.get("spouse", 0))):
				continue
			any = true
			var button := Button.new()
			button.flat = true
			button.alignment = HORIZONTAL_ALIGNMENT_LEFT
			button.icon = PixelArt.servant(int(o.id), String(o.get("gender", "")))
			button.text = "%s · %s" % [{"family": "가족", "friends": "친구", "rivals": "앙숙"}[kind], o.name]
			var oid: int = int(o.id)
			button.pressed.connect(func() -> void: scene.select_person("p:%d" % oid))
			scene.side_box.add_child(button)
	if not any:
		scene.side_label("아직 가까운 사람이 없어요.", 13)
	scene.side_box.add_child(HSeparator.new())
	scene.side_label("일지", 15)
	if (p.log as Array).is_empty():
		scene.side_label("아직 적힌 게 없어요.", 12)
	for l in (p.log as Array).slice(maxi((p.log as Array).size() - 8, 0)):
		scene.side_label("· " + String(l), 12)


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
	var pick := OptionButton.new()
	pick.name = node_name
	pick.focus_mode = Control.FOCUS_NONE
	pick.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pick.clip_text = true
	pick.disabled = scene.day_done
	var keys: Array = []
	for i in items.size():
		var item: Array = items[i]
		keys.append(item[0])
		pick.add_item(String(item[1]))
		if String(item[2]) != "":
			pick.set_item_tooltip(i, String(item[2]))
		pick.set_item_disabled(i, bool(item[3]))
	pick.select(maxi(keys.find(current), 0))
	pick.item_selected.connect(func(index: int) -> void:
		on_pick.call(keys[index])
		scene.refresh())
	grid.add_child(pick)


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
	var ward: bool = EveningVisits.is_hospital(t, b)
	var policy: String = EveningVisits.policy_of(t, b)
	var least: int = r.checkup_threshold if policy == "light" else int(r.donation_policies[policy])
	if ward:
		scene.side_label("사혈 방침", 14)
		var row := HFlowContainer.new()
		for key: String in r.donation_policies:
			var button := Button.new()
			button.name = "Policy_" + key
			button.text = POLICY_TEXT[key]
			button.tooltip_text = {"light": "혈액량 %d↑만 · 혈액량 −%d · 기분 +%d · 의심 없음\n%d명마다 %s" % [r.checkup_threshold, r.checkup_cost, int(r.mood_values.get("checkup", 0)), r.scale_checkup_every, FearText.gauge(r.scale_checkup)],
				"normal": "혈액량 %d↑ · 혈액량 −%d · 기분이 상함\n한 명마다 의심 +%d" % [int(r.donation_policies.normal), r.donation_cost, r.suspicion_donation],
				"squeeze": "혈액량 %d↑ · 혈액량 −%d · 기분이 상함\n한 명마다 의심 +%d · 뽑은 날 %s" % [int(r.donation_policies.squeeze), r.donation_cost, r.suspicion_donation, FearText.gauge(-r.scale_squeeze_day)]}[key]
			button.disabled = t.book.policy == key or scene.day_done
			button.pressed.connect(func() -> void:
				t.book.policy = key
				scene.refresh())
			row.add_child(button)
		scene.side_box.add_child(row)
	scene.side_label(Injuries.clinic_line(t, b), 13)
	if t.book.seated(b.uid).is_empty():
		scene.side_label("약초사가 없어 사혈을 쉽니다.", 13)
		return
	scene.side_label("오늘 사혈 %d/%d" % [mini(t.checkups_today, EveningVisits.clinic_slots(t)), EveningVisits.clinic_slots(t)], 13)
	var ready: int = t.book.people.filter(func(p: Dictionary) -> bool: return p.donate != "exclude" and int(p.blood_vol) >= least).size()
	scene.side_label("내일 사혈 받을 사람 %d명 (혈액량 %d↑)" % [ready, least], 13)
	var anemic: int = t.book.people.filter(func(p: Dictionary) -> bool: return int(p.blood_vol) <= r.anemia_threshold).size()
	scene.side_label("빈혈 치료 중 %d명 (혈액량 회복 ×%s)" % [anemic, str(r.anemia_heal_mult).trim_suffix(".0")], 13)
	if ward:
		var excluded: int = t.book.people.filter(func(p: Dictionary) -> bool: return p.donate == "exclude").size()
		var priority: int = t.book.people.filter(func(p: Dictionary) -> bool: return p.donate == "priority").size()
		scene.side_label("사혈 빼기 %d명 · 우선 %d명 (영지민 상태창에서 바꿈)" % [excluded, priority], 12)
