class_name HunterSide
extends RefCounted
## 지도에서 동료를 누르면 뜨는 오른쪽 상태창 (C-249): 영지민 상태창과 같은 자리 · 같은 모양.
## 머리 · 막대 · 탭 줄은 TerritoryScene의 side_head · side_bars · side_tabs를 같이 씀.
## 위에서 아래로: 얼굴 · 이름 ★ ⚔ · 직업 Lv 🩸 · 지금 하는 일 → 피로 · 경험치 → [파티] [상태창 ▸] → 탭 「일 · 집 / 스킬 / 사연」 → 「◂ 목록으로」

const TAB_NAMES: Dictionary = {"work": "일 · 집", "skill": "스킬", "story": "사연"}


static func build(scene: TerritoryScene, id: String) -> void:
	var run: RunState = scene.the_run
	var t: TerritoryLogic = scene.terr
	var side: Control = scene.side_box
	var h: Dictionary = run.hunter(id)
	if h.is_empty():
		scene.side_label("이 동료는 이제 영지에 없어요.", 14)
		_back(scene, "")
		return
	run.see_menu("companions")  # 새 동료 ● (C-238)
	var info: Dictionary = CompanionCards.info_hunter(run, t.rules, id)
	var in_party: bool = run.hunter_party_ids().has(id)
	var face: Texture2D = PixelArt.hunter(h)
	if face == null:
		face = PortraitArt.hunter(id, String(h.get("named", "")), String(h.get("job", "")))
	var parts: Array = scene.side_head(face, String(info.name))
	var head: HBoxContainer = parts[0]
	var box: VBoxContainer = parts[1]
	var name_row: HBoxContainer = parts[2]
	_name_marks(info, in_party, name_row)
	var job: String = String(h.get("job", ""))
	var sub := Label.new()
	sub.name = "HunterRole"
	sub.text = "%s · Lv %d · 🩸" % [String(t.rules.hunter_job_names.get(job, job)), int(run.levels.get(id, 1))]
	sub.tooltip_text = RunState.OATH_TIP
	sub.mouse_filter = Control.MOUSE_FILTER_STOP
	sub.add_theme_font_size_override("font_size", 13)
	sub.add_theme_color_override("font_color", CozyTheme.INK2)
	box.add_child(sub)
	var now := Label.new()
	now.name = "HunterNow"
	if run.beds.is_hurt(id):
		now.text = "지금: %s · %s" % [run.beds.full_text(id), String(scene.hunter_doing_text(id))]
		now.add_theme_color_override("font_color", CozyTheme.BAD)
	else:
		now.text = "지금: " + String(scene.hunter_doing_text(id))
	now.add_theme_font_size_override("font_size", 13)
	now.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(now)
	side.add_child(head)
	# 막대 2: 피로 · 경험치 (최고 레벨이면 글만)
	var tired: int = int(run.fatigue.get(id, 0))
	var level: int = int(run.levels.get(id, 1))
	var stats: Array = [["피로", tired, false, "피로도 %d / 100 (높을수록 나쁨)" % tired, "HunterBar_fatigue", str(tired)]]
	if level >= run.level_cap_of(id):
		stats.append(["경험치", 100, true, "최고 레벨", "HunterBar_exp", "최고 레벨"])
	else:
		var need: int = maxi(run.exp_to_next(level), 1)
		var have: int = int(run.exp.get(id, 0))
		stats.append(["경험치", clampi(roundi(100.0 * have / need), 0, 100), true, "다음 레벨까지 %d / %d" % [have, need], "HunterBar_exp", "%d / %d" % [have, need]])
	scene.side_bars(stats)
	DaySceneUi.mate_section(scene, id)  # 동료의 낮 (C-309)
	_buttons(scene, id, run, side)
	# 탭 3 (마지막에 본 탭을 기억, 영지민 탭과 따로)
	scene.side_tabs("HunterTab_", TAB_NAMES, scene.hunter_tab, func(key: String) -> void:
		scene.hunter_tab = key
		scene.refresh())
	match String(scene.hunter_tab):
		"skill":
			_skill_tab(side, id, info)
		"story":
			_story_tab(side, run, id, h)
		_:
			_work_tab(scene, side, run, id, h)
	_back(scene, id)


## 이름 옆 ★ · 파티
static func _name_marks(info: Dictionary, in_party: bool, name_row: HBoxContainer) -> void:
	var stars := Label.new()
	stars.name = "HunterStars"
	stars.text = "★".repeat(int(info.star))
	stars.add_theme_font_size_override("font_size", 14)
	stars.add_theme_color_override("font_color", ResidentManager.GOLD)
	name_row.add_child(stars)
	if in_party:
		var sword := Label.new()
		sword.name = "HunterPartyMark"
		sword.text = "⚔"
		sword.tooltip_text = "오늘 밤 파티"
		sword.mouse_filter = Control.MOUSE_FILTER_STOP
		sword.add_theme_font_size_override("font_size", 14)
		name_row.add_child(sword)


## 버튼: 파티 · 상태창
static func _buttons(scene: TerritoryScene, id: String, run: RunState, side: Control) -> void:
	# 버튼: 파티 · 상태창
	var table: CompanionTable = scene.manager.tables.hunter
	var why: String = table.party_block(id)
	var actions := HFlowContainer.new()
	actions.add_theme_constant_override("h_separation", 6)
	var party := Button.new()
	party.name = "HunterParty"
	party.text = "파티에서 빼기" if (run.party_pick.has(id) or run.prologue_mates().has(id)) else "파티에 넣기"
	party.focus_mode = Control.FOCUS_NONE
	party.disabled = why != ""
	party.tooltip_text = why if why != "" else "오늘 밤 파티 (파티 창과 같음)"
	party.pressed.connect(func() -> void:
		run.party_toggle(id)
		scene.refresh())
	actions.add_child(party)
	if Units.exists(id):
		var status := Button.new()
		status.name = "HunterStatus"
		status.text = "상태창 ▸"
		status.focus_mode = Control.FOCUS_NONE
		status.tooltip_text = "능력치 · 장비 · 스킬"
		status.pressed.connect(func() -> void: scene.show_people_status(id))
		actions.add_child(status)
	side.add_child(actions)
	if why != "":
		add_line(side, why, 13, CozyTheme.INK2, "HunterPartyWhy")


## 「일 · 집」: 낮 일 · 집 · 피로 저녁 · 특성
static func _work_tab(scene: TerritoryScene, side: Control, run: RunState, id: String, h: Dictionary) -> void:
	var t: TerritoryLogic = scene.terr
	for pick: Array in [["낮 일", CompanionCards.duty_pick(run, id, scene.refresh, 200.0, "")], ["집", CompanionCards.home_pick(run, id, scene.refresh, 200.0)]]:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		var key := Label.new()
		key.text = String(pick[0])
		key.custom_minimum_size.x = 44
		key.add_theme_font_size_override("font_size", 13)
		key.add_theme_color_override("font_color", CozyTheme.INK2)
		row.add_child(key)
		row.add_child(pick[1])
		side.add_child(row)
	var state: Array = (scene.manager.tables.hunter as CompanionTable).hunter_state(id)
	add_line(side, "피로 지금 %d → 오늘 저녁 %d · %s" % [int(run.fatigue.get(id, 0)), run.evening_fatigue(id), run.beds.full_text(id) if run.beds.is_hurt(id) else String(state[0])], 12, state[1], "HunterFatigue")
	var traits := HFlowContainer.new()
	traits.name = "HunterTraits"
	traits.add_theme_constant_override("h_separation", 4)
	var head := Label.new()
	head.text = "특성:"
	head.add_theme_font_size_override("font_size", 13)
	head.add_theme_color_override("font_color", CozyTheme.INK2)
	traits.add_child(head)
	for tid: String in h.get("traits", []):
		var entry: Dictionary = t.rules.hunter_traits.get(tid, {})
		var chip: PanelContainer = CardTile.chip(String(entry.get("name", tid)), CompanionCards.TIER_COLORS.get(String(entry.get("tier", "normal")), CompanionCards.TIER_COLORS.normal), 12)
		chip.tooltip_text = String(entry.get("text", ""))
		chip.mouse_filter = Control.MOUSE_FILTER_STOP
		traits.add_child(chip)
	if Array(h.get("traits", [])).is_empty():
		var none := Label.new()
		none.text = "없음"
		none.add_theme_font_size_override("font_size", 13)
		traits.add_child(none)
	side.add_child(traits)


## 「스킬」: 고유 스킬 · 지도 능력 · 재주 · 갈래 (이름 + 설명)
static func _skill_tab(side: Control, id: String, info: Dictionary) -> void:
	var unit: UnitData = Units.of(id) if Units.exists(id) else null
	for line: String in info.effect:
		if line == "" or line.begins_with("함께 이긴 전투"):
			continue
		add_line(side, line, 13, CozyTheme.INK, "")
		var help: String = ""
		if line.begins_with("재주: ") and unit != null:
			help = String(DarkHud.TALENT_HELP.get(unit.talent, ""))
		if help != "":
			add_line(side, help, 13, CozyTheme.INK2, "")


## 「사연」: 함께 이긴 전투 · 지금 사연 한 줄
static func _story_tab(side: Control, run: RunState, id: String, h: Dictionary) -> void:
	var named: String = String(h.get("named", ""))
	var told: bool = false
	if named != "" and run.stories.more_to_tell(named):
		add_line(side, "함께 이긴 전투 %d" % run.stories.wins_of(named), 13, CozyTheme.INK, "HunterWins")
	if named != "":
		var mine: Array[String] = []
		for story in run.stories.active():
			if String(run.stories.hunter_of(story).get("id", "")) == id:
				mine.append(story.id)
		for entry: Dictionary in run.stories.journal():
			if mine.has(String(entry.id)):
				add_line(side, String(entry.title), 13, CozyTheme.WARN, "")
				add_line(side, String(entry.line), 13, CozyTheme.INK2, "")
				told = true
	if not told:
		add_line(side, "아직 들려준 이야기가 없어요." if named == "" or run.stories.more_to_tell(named) else "이야기는 아직 남았다.", 13, CozyTheme.INK2, "HunterNoStory")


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


## 「◂ 목록으로」 → 큰 창 동료 탭, 그 동료를 고른 채
static func _back(scene: TerritoryScene, id: String) -> void:
	var back := Button.new()
	back.name = "HunterBack"
	back.text = "◂ 목록으로"
	back.pressed.connect(func() -> void: scene.open_people("hunter", id))
	scene.side_box.add_child(back)
