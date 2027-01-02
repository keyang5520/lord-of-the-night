class_name HunterSide
extends RefCounted
## 지도에서 동료를 누르면 뜨는 오른쪽 상태창 (C-249): 영지민 상태창과 같은 자리 · 같은 뼈대 (PersonLook.side_head · fold · foot_button).
## 위에서 아래로: 얼굴 · 이름 ★ · 지금 하는 일 · 직업 Lv → (다쳤으면) 걱정 띠 → 낮 할 일 다섯 → 피로 · 경험치 → 특성 → 접어 둔 「자세히」 (무기 · 스킬 · 사연). 맨 아래 큰 단추 [파티에 넣기]


static func build(scene: TerritoryScene, id: String) -> void:
	var run: RunState = scene.the_run
	var t: TerritoryLogic = scene.terr
	var side: Control = scene.side_box
	var h: Dictionary = run.hunter(id)
	if h.is_empty():
		side.add_child(DayKit.text("이 동료는 이제 영지에 없어요", PersonLook.SIDE_BODY, CozyTheme.INK2, 200.0))
		_back(scene, "")
		return
	run.see_menu("companions")  # 새 동료 ● (C-238)
	var info: Dictionary = CompanionCards.info_hunter(run, t.rules, id)
	var in_party: bool = run.hunter_party_ids().has(id)
	var hurt: bool = run.beds.is_hurt(id)
	var job: String = String(h.get("job", ""))
	var photo := PanelContainer.new()
	photo.add_theme_stylebox_override("panel", CozyTheme.tile(CozyTheme.SKY, CozyTheme.edge(CozyTheme.SKY), 2.0))
	photo.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	photo.add_child(LordLook.portrait(LordLook.face(run, t, id), Vector2(60, 62)))
	var parts: Array = PersonLook.side_head(scene, photo, String(info.name), String(scene.hunter_doing_text(id)), CozyTheme.BAD if hurt else CozyTheme.GOOD, "HunterNow")
	side.add_child(parts[0])
	_name_marks(info, in_party, parts[2])
	var sub: Label = DayKit.text("%s · Lv %d · 🩸" % [String(t.rules.hunter_job_names.get(job, job)), int(run.levels.get(id, 1))], PersonLook.SIDE_NOTE, CozyTheme.INK2)
	sub.name = "HunterRole"
	sub.tooltip_text = RunState.OATH_TIP
	sub.mouse_filter = Control.MOUSE_FILTER_STOP
	(parts[1] as Control).add_child(sub)
	if hurt:
		var strip := PanelContainer.new()
		strip.add_theme_stylebox_override("panel", CozyTheme.tile(CozyTheme.PINK, CozyTheme.edge(CozyTheme.PINK), 6.0))
		strip.add_child(DayKit.text(run.beds.full_text(id), PersonLook.SIDE_BODY, CozyTheme.INK, 200.0))
		side.add_child(strip)
	_duty_part(scene, side, run, id)
	DaySceneUi.mate_section(scene, id)  # 동료의 낮 (C-309)
	side.add_child(PersonLook.rule())
	_bars(side, run, id)
	side.add_child(_traits(t, h))
	var more: VBoxContainer = PersonLook.fold(scene, "자세히 (무기 · 스킬 · 사연)", "mate_more")
	more.add_child(CompanionCards.weapon_row(info))
	_skill_part(more, id, info)
	_story_part(more, run, id, h)
	_foot(scene, id, run, side)


## 이름 옆 ★ · 파티
static func _name_marks(info: Dictionary, in_party: bool, name_row: HBoxContainer) -> void:
	var stars := Label.new()
	stars.name = "HunterStars"
	stars.text = "★".repeat(int(info.star))
	stars.add_theme_font_size_override("font_size", PersonLook.SIDE_BODY)
	stars.add_theme_color_override("font_color", ResidentManager.GOLD)
	name_row.add_child(stars)
	if in_party:
		var sword := Label.new()
		sword.name = "HunterPartyMark"
		sword.text = "⚔"
		sword.tooltip_text = "오늘 밤 파티"
		sword.mouse_filter = Control.MOUSE_FILTER_STOP
		sword.add_theme_font_size_override("font_size", PersonLook.SIDE_BODY)
		name_row.add_child(sword)


## 낮 할 일: 동료 창과 같은 그림 단추 다섯, 글만 오른쪽 판 크기로
static func _duty_part(scene: TerritoryScene, side: Control, run: RunState, id: String) -> void:
	var box: VBoxContainer = CompanionCards.duty_buttons(run, id, scene.refresh)
	for label: Label in box.find_children("*", "Label", true, false):
		var big: bool = label.get_theme_font_size("font_size") > DayKit.BODY
		label.add_theme_font_size_override("font_size", PersonLook.SIDE_BODY if big else PersonLook.SIDE_NOTE)
	(box.find_child("DutyText", true, false) as Control).custom_minimum_size.y = 0
	side.add_child(box)
	var bed: Label = CompanionCards.bed_line(run, id)
	bed.add_theme_font_size_override("font_size", PersonLook.SIDE_NOTE)
	side.add_child(bed)


## 막대 둘: 피로 · 경험치 (최고 레벨이면 글만)
static func _bars(side: Control, run: RunState, id: String) -> void:
	var tired: int = int(run.fatigue.get(id, 0))
	side.add_child(PersonLook.stat_line("fatigue", "피로", tired, Color("6fb45f") if tired < 40 else (Color("ec8a3a") if tired < 80 else CozyTheme.BAD), "지금 %d" % tired,
		"피로도 %d / 100 (높을수록 나쁨)" % tired, "HunterFatigue"))
	var level: int = int(run.levels.get(id, 1))
	if level >= run.level_cap_of(id):
		side.add_child(PersonLook.stat_line("star", "경험치", 100, CozyTheme.HONEY, "최고 레벨", "최고 레벨", "HunterExp"))
		return
	var need: int = maxi(run.exp_to_next(level), 1)
	var have: int = int(run.exp.get(id, 0))
	side.add_child(PersonLook.stat_line("star", "경험치", clampi(roundi(100.0 * have / need), 0, 100), CozyTheme.HONEY, "%d / %d" % [have, need], "다음 레벨까지 %d / %d" % [have, need], "HunterExp"))


static func _traits(t: TerritoryLogic, h: Dictionary) -> HFlowContainer:
	var flow := HFlowContainer.new()
	flow.name = "HunterTraits"
	flow.add_theme_constant_override("h_separation", 4)
	for id: String in h.get("traits", []):
		var entry: Dictionary = t.rules.hunter_traits.get(id, {})
		var tint: Color = {"bad": CozyTheme.PINK, "rare": CozyTheme.LEMON, "good": CozyTheme.MINT}.get(String(entry.get("tier", "normal")), CozyTheme.MINT)
		flow.add_child(PersonLook.badge(String(entry.get("name", id)), tint, PersonLook.SIDE_NOTE, String(entry.get("text", ""))))
	if flow.get_child_count() == 0:
		flow.add_child(DayKit.text("특성 없음", PersonLook.SIDE_NOTE, CozyTheme.INK2))
	return flow


## 맨 아래: [목록] [상태창] [파티에 넣기]. 못 넣으면 까닭이 단추 위에 붉은 글로
static func _foot(scene: TerritoryScene, id: String, run: RunState, side: Control) -> void:
	_back(scene, id)
	if Units.exists(id):
		PersonLook.foot_button(scene, "상태창", CozyTheme.PAPER2, func() -> void: scene.show_people_status(id), "HunterStatus").tooltip_text = "능력치 · 장비 · 스킬"
	var why: String = (scene.manager.tables.hunter as CompanionTable).party_block(id)
	var inside: bool = run.party_pick.has(id) or run.prologue_mates().has(id)
	var party: Button = PersonLook.foot_button(scene, "파티에서 빼기" if inside else "파티에 넣기", CozyTheme.PEACH if inside else CozyTheme.MINT, func() -> void:
		run.party_toggle(id)
		scene.refresh(), "HunterParty", true)
	party.disabled = why != ""
	party.tooltip_text = why if why != "" else "오늘 밤 파티 (파티 창과 같음)"
	if why != "":
		add_line(side, why, PersonLook.SIDE_NOTE, CozyTheme.BAD, "HunterPartyWhy")


## 「스킬」: 고유 스킬 · 지도 능력 · 재주 · 갈래 (이름 + 설명)
static func _skill_part(side: Control, id: String, info: Dictionary) -> void:
	var unit: UnitData = Units.of(id) if Units.exists(id) else null
	for line: String in info.effect:
		if line == "" or line.begins_with("함께 이긴 전투"):
			continue
		add_line(side, line, PersonLook.SIDE_NOTE, CozyTheme.INK, "")
		var help: String = ""
		if line.begins_with("재주: ") and unit != null:
			help = String(DarkHud.TALENT_HELP.get(unit.talent, ""))
		if help != "":
			add_line(side, help, PersonLook.SIDE_NOTE, CozyTheme.INK2, "")


## 「사연」: 함께 이긴 전투 · 지금 사연 한 줄
static func _story_part(side: Control, run: RunState, id: String, h: Dictionary) -> void:
	var named: String = String(h.get("named", ""))
	var told: bool = false
	if named != "" and run.stories.more_to_tell(named):
		add_line(side, "함께 이긴 전투 %d" % run.stories.wins_of(named), PersonLook.SIDE_NOTE, CozyTheme.INK, "HunterWins")
	if named != "":
		var mine: Array[String] = []
		for story in run.stories.active():
			if String(run.stories.hunter_of(story).get("id", "")) == id:
				mine.append(story.id)
		for entry: Dictionary in run.stories.journal():
			if mine.has(String(entry.id)):
				add_line(side, String(entry.title), PersonLook.SIDE_NOTE, CozyTheme.WARN, "")
				add_line(side, String(entry.line), PersonLook.SIDE_NOTE, CozyTheme.INK2, "")
				told = true
	if not told:
		add_line(side, "아직 들려준 이야기가 없어요." if named == "" or run.stories.more_to_tell(named) else "이야기는 아직 남았다.", PersonLook.SIDE_NOTE, CozyTheme.INK2, "HunterNoStory")


static func add_line(side: Control, text: String, font_size: int, color: Color, node_name: String) -> Label:
	var label := Label.new()
	if node_name != "":
		label.name = node_name
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	side.add_child(label)
	return label


## 「목록」 → 큰 창 동료 탭, 그 동료를 고른 채
static func _back(scene: TerritoryScene, id: String) -> void:
	PersonLook.foot_button(scene, "목록", CozyTheme.PAPER2, func() -> void: scene.open_people("hunter", id), "HunterBack").tooltip_text = "동료 창으로"
