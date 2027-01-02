class_name LordPeople
extends Control
## 영주 메뉴 「동료」 (screens.md 「영주 메뉴」, C-275): 왼쪽 = 사냥 길드 게시판에 꽂힌 사람 카드, 오른쪽 = 고른 사람 (서 있는 모습 · 능력치 · 장비 세 칸 · 재주 · 낮 할 일 · 파티).
## 탭 「동료 n · 관리인 n」. 웹으로 치면 카드 목록 + 상세가 한 화면인 마스터-디테일.

const BOARD_W: float = 628.0
const CARD: Vector2 = Vector2(194, 224)
const COLUMNS: int = 3
const SLOT_NAMES: Dictionary = {"weapon": "무기", "armor": "전용", "accessory": "장신구"}

var scene: TerritoryScene
## {tab, pick_hunter, pick_sup, scroll}
var state: Dictionary
var _ids: Array[String] = []
var _scroll: ScrollContainer


func setup(p_scene: TerritoryScene, p_state: Dictionary) -> LordPeople:
	scene = p_scene
	state = p_state
	name = "LordPeople"
	custom_minimum_size = LordLook.BODY
	size = LordLook.BODY
	_build()
	return self


func _tab() -> String:
	return String(state.get("tab", "hunter"))


func picked() -> String:
	return String(state.get("pick_" + _tab(), ""))


func _build() -> void:
	var run: RunState = scene.the_run
	var t: TerritoryLogic = scene.terr
	var sups: Array[String] = CompanionCards.supervisor_ids(run, t)
	var hunters: Array[String] = CompanionCards.hunter_ids(run)
	var is_sup: bool = _tab() == "sup"
	_ids = sups if is_sup else hunters
	if not _ids.is_empty() and not _ids.has(picked()):
		state["pick_" + _tab()] = _ids[0]
	var tabs: HBoxContainer = DayKit.tabs([{"id": "hunter", "name": "동료", "badge": str(hunters.size()), "icon": null, "node": "CompTab_hunter"},
		{"id": "sup", "name": "관리인", "badge": str(sups.size()), "icon": null, "node": "CompTab_sup"}], _tab(), func(id: String) -> void:
			state["tab"] = id
			state["scroll"] = 0
			scene.lord_menu.refresh())
	tabs.position = Vector2(16, 12)
	add_child(tabs)
	if _ids.is_empty():
		_build_empty(is_sup)
		return
	_scroll = ScrollContainer.new()
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.position = Vector2(14, 58)
	_scroll.size = Vector2(BOARD_W - 24, LordLook.BODY.y - 72)
	add_child(_scroll)
	var grid := GridContainer.new()
	grid.name = "CompanionCards"
	grid.columns = COLUMNS
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 8)
	_scroll.add_child(grid)
	var best: Dictionary = LordLook.best_stats(run)
	for id: String in _ids:
		grid.add_child(_sup_card(id) if is_sup else _hunter_card(id, best))
	_scroll.set_deferred("scroll_vertical", int(state.get("scroll", 0)))
	var col: VBoxContainer = _detail_panel()
	if is_sup:
		_sup_detail(col, picked())
	else:
		_hunter_detail(col, picked(), best)


func _build_empty(is_sup: bool) -> void:
	var box: VBoxContainer = DayKit.empty("아직 관리인이 없습니다" if is_sup else "아직 동료가 없습니다", LordLook.icon("companion"))
	box.get_child(-1).name = "CompanionsEmpty"
	(box.get_child(-1) as Label).add_theme_font_size_override("font_size", DayKit.HEAD)
	(box.get_child(-1) as Label).add_theme_color_override("font_color", CozyTheme.INK)
	var how: Label = DayKit.text("밤에 길 잃은 사람을 데려오면 만날 수 있습니다" if is_sup else "밤 사냥에서 위험에 빠진 사람을 구하면 함께합니다", DayKit.BODY, CozyTheme.INK2)
	how.name = "CompanionsHow"
	how.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(how)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", CozyTheme.tile(CozyTheme.PAPER, CozyTheme.HONEY, 24.0))
	panel.add_child(box)
	panel.custom_minimum_size = Vector2(460, 180)
	panel.position = Vector2((LordLook.BODY.x - 460) / 2.0, 170)
	add_child(panel)


func _draw() -> void:
	var wide: float = size.x if _ids.is_empty() else BOARD_W  # 아무도 없으면 게시판만
	LordLook.box(self, Rect2(0, 0, wide, size.y), Color("7a4a2c"), LordLook.DARK, 4.0)
	for y in range(52, int(size.y) - 10, 46):  # 널빤지 결
		draw_rect(Rect2(6, y, wide - 12, 2), Color("5d3520"))
	draw_rect(Rect2(8, 52, wide - 16, size.y - 60), Color(0.16, 0.06, 0.03, 0.35))


func _pick(id: String) -> void:
	state["pick_" + _tab()] = id
	state["scroll"] = _scroll.scroll_vertical
	scene.lord_menu.refresh()


func step(delta: int) -> void:
	if not _ids.is_empty():
		_pick(_ids[posmod(_ids.find(picked()) + delta, _ids.size())])


## Enter: 파티에 넣기 · 빼기
func main_act() -> void:
	if _tab() == "hunter" and not _ids.is_empty() and party_why(scene.the_run, picked()) == "":
		_toggle(picked())


func _toggle(id: String) -> void:
	scene.the_run.party_toggle(id)
	scene.refresh()


## 파티 단추를 못 누르는 까닭 ("" = 됨)
static func party_why(run: RunState, id: String) -> String:
	if run.prologue_mates().has(id):
		return "서장 동안은 늘 함께 갑니다"
	if run.party_pick.has(id):
		return ""
	if run.party_block_reason(id) != "":
		return run.party_block_reason(id)
	return "파티 자리가 찼습니다" if run.party_free() <= 0 else ""


# ── 카드 ──────────────────────────────────────────────

## 게시판의 사람 카드 (이름 Card_<id>): 큰 얼굴 · 이름 · 직업과 레벨 · ★ · 낀 무기 · 능력치 셋 · 지금 상태
func _base_card(id: String, title: String, sub: String, star: int) -> VBoxContainer:
	var b: Button = DayKit.pick_card(picked() == id, _pick.bind(id), "Card_" + id)
	b.custom_minimum_size = CARD
	var col := DayKit.column(3)
	col.name = "Body"
	col.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 8)
	b.add_child(col)
	var tint: Color = CardTile.STAR_COLORS[clampi(star, 0, 5)].lerp(CozyTheme.PAPER, 0.55)
	var stage := PanelContainer.new()
	stage.add_theme_stylebox_override("panel", CozyTheme.tile(tint, CardTile.STAR_COLORS[clampi(star, 0, 5)], 3.0))
	stage.clip_contents = true
	stage.add_child(LordLook.portrait(LordLook.face(scene.the_run, scene.terr, id), Vector2(0, 100)))
	col.add_child(stage)
	var who: Label = DayKit.text(title, DayKit.HEAD)
	who.name = "Name"
	who.clip_text = true
	col.add_child(who)
	var line := DayKit.row(4)
	col.add_child(line)
	var role: Label = DayKit.text(sub, DayKit.NOTE, CozyTheme.INK2)
	role.name = "Sub0"
	role.clip_text = true
	role.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.add_child(role)
	line.add_child(stars(star))
	return col


## 별 줄 (★ 그림)
static func stars(n: int) -> HBoxContainer:
	var line := DayKit.row(0)
	line.name = "Stars"
	for i in n:
		line.add_child(DayKit.picture(LordLook.icon("star"), 16.0))
	return line


func _hunter_card(id: String, best: Dictionary) -> Button:
	var run: RunState = scene.the_run
	var info: Dictionary = CompanionCards.info_hunter(run, scene.terr.rules, id)
	var job: String = String(scene.terr.rules.hunter_job_names.get(info.job, info.job))
	var col: VBoxContainer = _base_card(id, String(info.name), "%s · Lv %d" % [job, int(run.levels.get(id, 1))], int(info.star))
	var b: Button = col.get_parent()
	var chips := DayKit.row(3)
	col.add_child(chips)
	var now: Dictionary = LordLook.stats_of(run, id)
	for key: String in now:
		chips.add_child(LordLook.chip(key, int(now[key]), int(now[key]) >= int(best[key])))
	var said: Array = state_of(run, id)
	var line := DayKit.row(4)
	col.add_child(line)
	line.add_child(DayKit.badge(String(said[0]), said[1]))
	if run.hunter_party_ids().has(id):
		line.add_child(DayKit.badge("오늘 밤 파티", CozyTheme.LILAC))
	var gun: Texture2D = CompanionCards.weapon_icon(info)
	if gun != null:
		var plate := PanelContainer.new()
		plate.name = "WeaponPlate"
		plate.add_theme_stylebox_override("panel", CozyTheme.tile(CozyTheme.PAPER, CozyTheme.HONEY, 2.0))
		var pair := DayKit.column(-4)
		plate.add_child(pair)
		pair.add_child(DayKit.picture(gun, 32.0))
		var more: Label = DayKit.text("+%d" % int(info.weapon.attack), DayKit.NOTE)
		more.name = "WeaponAttack"
		more.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		pair.add_child(more)
		plate.position = Vector2(CARD.x - 52, 13)
		b.add_child(plate)
	DayKit.let_through(b)
	return b


## 지금 상태 [글, 바탕색]: 부상 · 지침 · 오늘 하는 일
static func state_of(run: RunState, id: String) -> Array:
	if run.beds.is_hurt(id) or run.injured.has(id):
		return [run.beds.state_text(id) if run.beds.is_hurt(id) else "부상", CozyTheme.PINK]
	if run.too_tired(id):
		return ["쓰러지기 직전", CozyTheme.PINK]
	var stage: int = mini(run.territory_rules().fatigue_stage(run.evening_fatigue(id)), 2)
	if stage >= 1:
		return [["", "지침", "녹초"][stage], CozyTheme.PEACH]
	var duty: String = String(run.hunter(id).get("duty", "rest"))
	for entry: Array in RunState.DUTIES:
		if entry[0] == duty:
			return [String(entry[1]), CozyTheme.MINT]
	return ["쉬기", CozyTheme.MINT]


func _sup_card(id: String) -> Button:
	var t: TerritoryLogic = scene.terr
	var info: Dictionary = CompanionCards.info_supervisor(t, id)
	var col: VBoxContainer = _base_card(id, String(info.name), String(info.role).trim_suffix(" ◎"), int(info.star))
	var effect: Label = DayKit.text(String(info.effect[0]), DayKit.NOTE, CozyTheme.GOOD)
	effect.name = "Foot0"
	effect.clip_text = true
	col.add_child(effect)
	var at: String = post_text(t, id)
	col.add_child(_shrink(DayKit.badge(at if at != "" else "쉬는 중", CozyTheme.MINT if at != "" else CozyTheme.PEACH)))
	var b: Button = col.get_parent()
	DayKit.let_through(b)
	return b


static func _shrink(c: Control) -> Control:
	c.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	return c


## 관리인이 맡은 건물 ("" = 없음)
static func post_text(t: TerritoryLogic, id: String) -> String:
	for b: Dictionary in t.buildings:
		if String(b.get("assigned", "")) == id:
			return TerritoryLogic.building_data(String(b.id)).display_name
	return ""


# ── 오른쪽: 고른 사람 ─────────────────────────────────

func _detail_panel() -> VBoxContainer:
	var panel := PanelContainer.new()
	panel.name = "PersonDetail"
	panel.position = Vector2(BOARD_W + 8, 0)
	panel.size = Vector2(LordLook.BODY.x - BOARD_W - 8, LordLook.BODY.y)
	panel.add_theme_stylebox_override("panel", CozyTheme.tile(CozyTheme.PAPER, CozyTheme.HONEY, 12.0))
	add_child(panel)
	var col := DayKit.column(7)
	panel.add_child(col)
	return col


## 머리: 서 있는 모습 (작은 무대) + 이름 · ★ · 직업 · 특성
func _portrait_row(col: VBoxContainer, id: String, info: Dictionary, sub: String) -> VBoxContainer:
	var head := DayKit.row(10)
	col.add_child(head)
	var nook := Nook.new()
	nook.custom_minimum_size = Vector2(150, 178)
	nook.clip_contents = true
	head.add_child(nook)
	var hero: String = LordLook.hero_id(scene.the_run, id)
	if hero != "":
		var figure := LordLook.Figure.new().setup(scene.the_run, scene.terr, id, 2)
		figure.position = Vector2(-14, 0)
		figure.size = Vector2(170, 176)
		nook.add_child(figure)
	else:
		var pic: TextureRect = LordLook.portrait(LordLook.face(scene.the_run, scene.terr, id), Vector2(138, 150))
		pic.position = Vector2(6, 20)
		pic.size = Vector2(138, 150)
		nook.add_child(pic)
	var words := DayKit.column(5)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(words)
	var line := DayKit.row(8)
	words.add_child(line)
	var who: Label = DayKit.text(String(info.name), 20)
	who.name = "DetailName"
	line.add_child(who)
	line.add_child(stars(int(info.star)))
	words.add_child(DayKit.text(sub, DayKit.BODY, CozyTheme.INK2))
	var traits := HFlowContainer.new()
	traits.add_theme_constant_override("h_separation", 4)
	traits.add_theme_constant_override("v_separation", 4)
	for item: Dictionary in info.traits:
		var chip: PanelContainer = DayKit.badge(String(item.name), {"best": CozyTheme.LEMON, "good": CozyTheme.MINT, "bad": CozyTheme.PINK}.get(String(item.tier), CozyTheme.PAPER2))
		chip.tooltip_text = String(item.text)
		traits.add_child(chip)
	words.add_child(traits)
	return words


func _hunter_detail(col: VBoxContainer, id: String, best: Dictionary) -> void:
	var run: RunState = scene.the_run
	var info: Dictionary = CompanionCards.info_hunter(run, scene.terr.rules, id)
	var level: int = int(run.levels.get(id, 1))
	var words: VBoxContainer = _portrait_row(col, id, info, "%s · Lv %d" % [scene.terr.rules.hunter_job_names.get(info.job, info.job), level])
	var exp_row := DayKit.row(6)
	exp_row.add_child(DayKit.text("경험치", DayKit.NOTE, CozyTheme.INK2))
	exp_row.add_child(DayKit.bar(int(run.exp.get(id, 0)), run.exp_to_next(level), CozyTheme.ROSE, 10.0))
	words.add_child(exp_row)
	var stats := DayKit.row(4)
	words.add_child(stats)
	var now: Dictionary = LordLook.stats_of(run, id)
	for key: String in now:
		var chip: PanelContainer = LordLook.chip(key, int(now[key]), int(now[key]) >= int(best[key]))
		chip.mouse_filter = Control.MOUSE_FILTER_PASS
		chip.tooltip_text = key + (" · 동료 가운데 가장 높음" if int(now[key]) >= int(best[key]) else "")
		stats.add_child(chip)
	var said: Array = state_of(run, id)
	var state_line := DayKit.row(4)
	words.add_child(state_line)
	state_line.add_child(DayKit.badge(String(said[0]), said[1]))
	state_line.add_child(DayKit.text("저녁 피로 %d" % run.evening_fatigue(id), DayKit.NOTE, CozyTheme.INK2))
	col.add_child(gear_row(scene, id))
	var gift: Control = talent_row(scene, id, 344.0)
	if gift != null:
		col.add_child(gift)
	col.add_child(HSeparator.new())
	col.add_child(CompanionCards.duty_buttons(run, id, scene.refresh))
	var gap := Control.new()
	gap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(gap)
	_actions(col, id)


## 장비 세 칸: 누르면 상태창의 그 칸. narrow = 사람 창의 좁은 상세 (그림 아래에 글)
static func gear_row(scene: TerritoryScene, id: String, narrow: bool = false) -> HBoxContainer:
	var run: RunState = scene.the_run
	var row := DayKit.row(6)
	row.name = "DetailGear"
	for key: String in SLOT_NAMES:
		var tex: Texture2D = null
		var words: String = "비었음"
		var b: Button = DayKit.pick_card(false, func() -> void: scene.lord_menu.show_status(id, key, 0, not narrow), "DetailGear_" + key, CozyTheme.PAPER2)
		if key == "armor":
			var own: ExclusiveData = run.gear_rack.exclusive_of(id)
			if own != null:
				tex = own.icon()
				words = own.display_name
				b.tooltip_text = own.effect
		else:
			var g: Dictionary = run.gear_rack.equipped_gear(id, key)
			if not g.is_empty():
				tex = LordLook.gear_icon(g)
				words = "공격 +%d" % int(run.gear_rack.weapon_info(id).attack) if key == "weapon" else run.gear_rack.gear_name(g)
				b.tooltip_text = run.gear_rack.gear_name(g)
		b.custom_minimum_size = Vector2(0, 74 if narrow else 56)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(b)
		var line: BoxContainer = DayKit.column(0) if narrow else DayKit.row(6)
		line.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 6)
		b.add_child(line)
		line.add_child(DayKit.picture(tex if tex != null else LordLook.icon("bag"), 32.0))
		(line.get_child(0) as Control).modulate.a = 1.0 if tex != null else 0.3
		var pair := DayKit.column(0)
		pair.alignment = BoxContainer.ALIGNMENT_CENTER
		pair.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		line.add_child(pair)
		if not narrow:
			pair.add_child(DayKit.text(String(SLOT_NAMES[key]), DayKit.NOTE, CozyTheme.INK2))
		var label: Label = DayKit.text(words if tex != null or not narrow else "%s 없음" % SLOT_NAMES[key], DayKit.NOTE, CozyTheme.INK if tex != null else CozyTheme.INK3)
		if narrow:
			label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			b.tooltip_text = "%s · %s\n누르면 바꿔 끼우기" % [SLOT_NAMES[key], b.tooltip_text if b.tooltip_text != "" else "비었음"]
		label.clip_text = true
		label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		pair.add_child(label)
		DayKit.let_through(b)
	return row


## 재주: 밤 전투의 그 그림 + 하는 일 (재주가 없으면 null)
static func talent_row(scene: TerritoryScene, id: String, width: float) -> Control:
	var unit: UnitData = Units.of(id) if Units.exists(id) else null
	if unit == null or unit.talent == "":
		return null
	var row := DayKit.row(10)
	row.name = "DetailTalent"
	var frame: PanelContainer = DayKit.slot(LordLook.talent_icon(unit.talent), 48.0, Color("3a2a48"))
	row.add_child(frame)
	var words := DayKit.column(0)
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_child(words)
	var branch: String = DarkTypes.branch_name(unit.talent, String(scene.the_run.hunter(id).get("branch", "")))
	words.add_child(DayKit.text("재주 · %s%s" % [DarkTypes.TALENT_NAMES.get(unit.talent, unit.talent), " (%s)" % branch if branch != "" else ""], DayKit.BODY))
	words.add_child(DayKit.text(String(DarkHud.TALENT_HELP.get(unit.talent, "")), DayKit.NOTE, CozyTheme.INK2, width))
	return row


func _actions(col: VBoxContainer, id: String) -> void:
	var run: RunState = scene.the_run
	var inside: bool = run.hunter_party_ids().has(id)
	var go: Button = DayKit.button("파티에서 빼기" if inside else "파티에 넣기", "plain" if inside else "main", _toggle.bind(id), "DetailParty")
	go.custom_minimum_size = Vector2(150, 42)
	go.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	go.add_theme_font_size_override("font_size", DayKit.HEAD)
	var why: Label = DayKit.block(go, party_why(run, id))
	if why != null:
		why.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		col.add_child(why)
	var row := DayKit.row(6)
	col.add_child(row)
	if run.blood_heal_cost(id) > 0:
		var heal: Button = StatusScreen.heal_button(run, id, func() -> void: scene.refresh())
		heal.custom_minimum_size = Vector2(140, 42)
		row.add_child(heal)
	else:
		var more: Button = DayKit.button("상태창", "plain", func() -> void: scene.lord_menu.show_status(id, "", 0, true), "DetailStatus")
		more.custom_minimum_size = Vector2(110, 42)
		row.add_child(more)
	row.add_child(go)


func _sup_detail(col: VBoxContainer, id: String) -> void:
	var t: TerritoryLogic = scene.terr
	var info: Dictionary = CompanionCards.info_supervisor(t, id)
	_portrait_row(col, id, info, String(info.role).trim_suffix(" ◎"))
	var at: String = post_text(t, id)
	col.add_child(DayKit.stat(PixelArt.icon("house"), "지금 맡은 곳", at if at != "" else "없음", CozyTheme.INK, CozyTheme.MINT if at != "" else CozyTheme.PEACH))
	var box: VBoxContainer = DayKit.card(CozyTheme.PAPER2)
	col.add_child(box.get_parent())
	box.add_child(DayKit.text("맡기면", DayKit.HEAD))
	for e in info.effect:
		if String(e) != "":
			box.add_child(DayKit.text(String(e), DayKit.BODY, CozyTheme.GOOD, 380.0))
	for item: Dictionary in info.traits:
		var line := DayKit.row(6)
		line.add_child(DayKit.badge(String(item.name), CozyTheme.PAPER2))
		line.add_child(DayKit.text(String(item.text), DayKit.BODY, CozyTheme.INK, 290.0))
		col.add_child(line)
	var gap := Control.new()
	gap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(gap)
	if at == "":
		col.add_child(DayKit.text("건물을 누르면 그 건물을 맡길 수 있습니다", DayKit.NOTE, CozyTheme.INK2))
	if Units.exists(id):
		var more: Button = DayKit.button("상태창", "main", func() -> void: scene.lord_menu.show_status(id, "", 0, true), "DetailStatus")
		col.add_child(more)


## 얼굴 뒤 작은 방: 돌벽과 마루
class Nook extends Control:
	func _ready() -> void:
		texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

	func _draw() -> void:
		var bg: Texture2D = DarkHud.tex("bg/hall_lit")
		if bg != null:
			draw_texture_rect_region(bg, Rect2(Vector2.ZERO, size), Rect2(Vector2(252, 60), size / 2.0))
		draw_rect(Rect2(Vector2.ZERO, size), LordLook.DARK, false, 4.0)
