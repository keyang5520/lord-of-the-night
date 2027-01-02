class_name StatusScreen
extends PanelContainer
## 상태창 (C-093, screens.md 영주 메뉴): 영주 메뉴 다섯 창과 같은 틀 (LordLook). 왼쪽 끝 = 얼굴 줄 (영주 · 동료를 바로 바꿔 봄),
## 가운데 = 영주 방에 선 큰 모습 + 양옆 장비 칸 + 아래 스킬 칸 (영주) · 재주 (동료), 오른쪽 = 이름 · 능력치 네 칸 · 자세히 · [영주 각성].
## 장비 칸 · 스킬 칸을 누르면 오른쪽이 고르는 격자로 바뀜 (C-221). 웹으로 치면 왼쪽 미리 보기 + 오른쪽 상세가 바뀌는 구조.

const STRIP_W: float = 62.0
const STAGE: Vector2 = Vector2(520, 536)
## 장비 칸 · 스킬 칸 · 격자 칸 크기
const SLOT: Vector2 = Vector2(104, 112)
const CIRCLE: Vector2 = Vector2(97, 92)
const CELL: Vector2 = Vector2(108, 92)
## 스킬 받침이 시작하는 높이 (무대 안)
const TRAY_Y: float = 410.0
## 글 크기 (C-221, 일지 창과 같은 규칙): 큰 제목 · 줄 제목 · 본문 · 꼬리표. 13 아래로 줄이지 않음
const BIG: int = 20
const ROW: int = 17
const BODY: int = 15
const TAG: int = 13
## 오른쪽 상자 안 글 너비
const BOX_W: float = 444.0
const GRID_ROWS: int = 3
## 장비 칸에 붙는 낀 사람 모습의 가장 긴 변 (C-345). 이보다 작은 도트는 원래 크기 그대로
const FACE_MAX: float = 32.0
static var _trims: Dictionary = {}
const SLOT_NAMES: Dictionary = {"weapon": "무기", "armor": "전용", "accessory": "장신구"}
## 무대 장비 칸 자리 (무대 안 왼쪽 위 모서리): 무기는 왼쪽, 방어구 · 장신구는 오른쪽
const SLOT_POS: Dictionary = {"weapon": Vector2(14, 120), "armor": Vector2(402, 60), "accessory": Vector2(402, 184)}
## 재질 색 (C-056): 철 · 강철 · 드워프강
const TIER_COLORS: Dictionary = {1: Color("eadfd0"), 2: CozyTheme.SKY, 3: CozyTheme.LILAC}
const JOB_NAMES: Dictionary = {"warrior": "전사", "berserker": "광전사", "assassin": "암살자", "beast": "야수", "archer": "궁수",
	"mage": "마법사", "healer": "치유사", "debuffer": "약화사", "buffer": "버퍼"}
const RED: Color = CozyTheme.ROSE
const GOLD: Color = CozyTheme.WARN
## 빈 칸 · 채워진 칸 바탕
const EMPTY_BG: Color = CozyTheme.PAPER2

var scene: TerritoryScene
var run: RunState
## 지금 보는 캐릭터 · 오른쪽 모드 ("info" · "weapon" · "armor" · "accessory" · "skill")
var unit_id: String = "lord"
var mode: String = "info"
## 격자에서 고른 칸 ("gear:<uid>" · "skill:<id>" · "") · 스킬 격자를 연 동그라미 자리
var picked: String = ""
var skill_at: int = 0
## 무대 (그림은 Stage._draw) · 장비 칸 · 스킬 동그라미 · 오른쪽
var stage: Stage
var slot_buttons: Dictionary = {}
var circles: Array[Button] = []
## 아래 받침 (SkillTray): 영주 = 스킬 칸, 동료 = 재주 한 줄 (TalentTray)
var _tray: Panel
var _skill_count: Label
var _talent_box: HBoxContainer
var _figure: LordLook.Figure
var _strip: VBoxContainer
var _frame: VBoxContainer
var _diary: Button
var _right: VBoxContainer
## 오른쪽 첫 줄 (이름 또는 「무기 고르기」 + 돌아가기)
var _head: HBoxContainer
## 영주 메뉴의 동료 카드 창에서 열었나 (C-275): 「◂ 목록으로」가 그 창으로. 아니면 사람 큰 창
var from_cards: bool = false
## 장착 직후 능력치 깜빡임 {이름: 바뀐 양}, 남은 초
var _flash: Dictionary = {}
var _flash_left: float = 0.0


func _init(p_scene: TerritoryScene) -> void:
	scene = p_scene
	name = "StatusScreen"
	visible = false
	theme = CozyTheme.theme()  # 밝은 종이 (C-217)
	add_theme_stylebox_override("panel", CozyTheme.window(LordLook.FRAME))
	custom_minimum_size = LordLook.WINDOW
	size = LordLook.WINDOW
	mouse_filter = Control.MOUSE_FILTER_STOP
	_frame = DayKit.column(6)
	add_child(_frame)
	var row := DayKit.row(6)
	row.custom_minimum_size = LordLook.BODY
	_frame.add_child(row)
	var faces := ScrollContainer.new()
	faces.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	faces.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	faces.custom_minimum_size = Vector2(STRIP_W, 0)
	row.add_child(faces)
	_strip = DayKit.column(4)
	_strip.name = "PeopleStrip"
	_strip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	faces.add_child(_strip)
	stage = Stage.new()
	stage.screen = self
	stage.custom_minimum_size = STAGE
	stage.clip_contents = true
	row.add_child(stage)
	_build_stage()
	var paper := PanelContainer.new()
	paper.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	paper.add_theme_stylebox_override("panel", CozyTheme.tile(CozyTheme.PAPER, CozyTheme.HONEY, 12.0))
	row.add_child(paper)
	var inside := DayKit.column(8)
	paper.add_child(inside)
	_head = DayKit.row(6)
	_head.custom_minimum_size.y = 34
	inside.add_child(_head)
	_right = DayKit.column(8)
	_right.name = "StatusRight"
	_right.custom_minimum_size = Vector2(BOX_W, 0)
	_right.size_flags_vertical = Control.SIZE_EXPAND_FILL
	inside.add_child(_right)


func _process(delta: float) -> void:
	if _flash_left > 0.0:
		_flash_left -= delta
		if _flash_left <= 0.0:
			_flash.clear()
			refresh()  # 능력치 줄은 정보 · 격자 모드 모두에 (C-144)


# ── 열기 · 돌아가기 ────────────────────────────────────

## draw = false면 그리지 않음 (부르는 쪽이 곧 refresh, C-233: 열 때 두 번 그리던 것)
## slot이 장비 칸 (SLOT_POS)이면 그 격자로 바로 · pick_uid > 0이면 그 장비를 고른 채 (C-235, 할 일 「장비 장착」)
func show_unit(id: String, draw: bool = true, slot: String = "", pick_uid: int = 0) -> void:
	run = scene.the_run
	unit_id = id
	mode = slot if SLOT_POS.has(slot) else "info"
	picked = "gear:%d" % pick_uid if pick_uid > 0 else ""
	_flash.clear()
	_flash_left = 0.0
	_level_flash()
	visible = true
	if draw:
		refresh()


## 격자 → 정보 (◀ 돌아가기 · Esc · 같은 칸 다시). 정보 모드면 false
func back() -> bool:
	if mode == "info":
		return false
	mode = "info"
	picked = ""
	refresh()
	return true


func is_lord() -> bool:
	return unit_id == "lord"


func _open_mode(next: String, at: int = 0) -> void:
	if mode == next and (next != "skill" or skill_at == at):
		back()
		return
	mode = next
	skill_at = at
	picked = ""
	refresh()


# ── 다시 그리기 ───────────────────────────────────────

func refresh() -> void:
	if not visible:
		return
	run = scene.the_run
	if _frame.get_child_count() > 1:
		var old: Node = _frame.get_child(0)
		_frame.remove_child(old)
		old.queue_free()
	var bar: PanelContainer = scene.lord_menu.make_head("status", "StatusClose")
	_frame.add_child(bar)
	_frame.move_child(bar, 0)
	_fill_strip()
	_refresh_stage()
	for box: Container in [_head, _right]:
		for child in box.get_children():
			box.remove_child(child)
			child.queue_free()
	match mode:
		"info":
			_fill_info()
		"skill":
			_fill_skill_grid()
		_:
			_fill_gear_grid(mode)
	stage.queue_redraw()


## 전용 칸 (C-264): 새 이야기에서는 늘 비어 있던 방어구 칸이 동료 전용 아이템 칸 (영주는 없음)
func _own_slot(key: String) -> bool:
	return key == "armor" and run != null


## 얼굴 줄에 보일 사람 (영주 → 동료, 관리인을 보는 중이면 그 사람도)
func _people() -> Array[String]:
	var ids: Array[String] = ["lord"]
	for id: String in CompanionCards.hunter_ids(run):
		if Units.exists(id):
			ids.append(id)
	if not ids.has(unit_id):
		ids.append(unit_id)
	return ids


func _fill_strip() -> void:
	for child in _strip.get_children():
		_strip.remove_child(child)
		child.queue_free()
	for id: String in _people():
		var who: String = Units.of(id).display_name
		_strip.add_child(LordLook.face_button(LordLook.face(run, scene.terr, id), STRIP_W, id == unit_id, "Face_" + id, who, func() -> void: _turn_to(id)))
	if not is_lord():  # 온 곳으로 — 카드 창 (C-275) 또는 사람 큰 창의 같은 탭 · 같은 사람 (C-238)
		var who_id: String = unit_id
		var back_button: Button = DayKit.button("목록", "plain", func() -> void:
			if from_cards:
				scene.lord_menu.back_to_cards()
				return
			scene.open_people("hunter" if not scene.the_run.hunter(who_id).is_empty() else "sup", who_id), "BackToPeople")
		back_button.tooltip_text = "보던 목록으로 돌아갑니다"
		back_button.custom_minimum_size = Vector2(STRIP_W, 36)
		_strip.add_child(back_button)


## 얼굴 줄에서 다른 사람: 보던 칸 (무기 등)은 그대로
func _turn_to(id: String) -> void:
	var slot: String = mode if SLOT_POS.has(mode) and not (id == "lord" and mode == "armor") else ""
	show_unit(id, true, slot)


## ↑ ↓: 정보 = 앞 · 다음 사람, 격자 = 앞 · 다음 칸
func step(delta: int) -> void:
	if mode == "info":
		var ids: Array[String] = _people()
		_turn_to(ids[posmod(ids.find(unit_id) + delta, ids.size())])
		return
	var grid: Node = _right.find_child("SkillGrid" if mode == "skill" else "GearGrid", true, false)
	if grid == null:
		return
	var keys: Array[String] = []
	for cell in grid.get_children():
		if cell is Button and cell.has_meta("pick"):
			keys.append(String(cell.get_meta("pick")))
	if keys.is_empty():
		return
	var at: int = keys.find(picked)
	picked = keys[posmod(at + delta, keys.size()) if at >= 0 else (0 if delta > 0 else keys.size() - 1)]
	refresh()


## Enter: 고른 것 끼우기 · 빼기
func main_act() -> void:
	var act: Button = _right.find_child("GridAction", true, false) as Button
	if act != null and not act.disabled:
		act.pressed.emit()


func _refresh_stage() -> void:
	if stage.shown_id != unit_id:
		stage.shown_id = unit_id
		_figure.queue_free()
		_make_figure()
	for key: String in slot_buttons:
		var button: Button = slot_buttons[key]
		var own: bool = _own_slot(key)
		button.visible = not own or not is_lord()
		var tex: Texture2D = null
		var words: String = ""
		button.tooltip_text = ""
		if own:
			var item: ExclusiveData = run.gear_rack.exclusive_of(unit_id)
			if item != null:
				tex = item.icon()
				words = item.display_name
				button.tooltip_text = item.effect
		else:
			var now: Dictionary = run.gear_rack.equipped_gear(unit_id, key)
			if not now.is_empty():
				tex = LordLook.gear_icon(now)
				words = run.gear_rack.gear_name(now)
				button.tooltip_text = words
				if key == "weapon":  # 낀 무기: 그림 + 더하는 공격
					var gun: Dictionary = run.gear_rack.weapon_info(unit_id)
					words = "공격 +%d" % int(gun.attack)
					button.tooltip_text = "%s · 공격 +%d" % [gun.name, int(gun.attack)]
				else:
					button.tooltip_text += "\n" + String(RunState.TRINKET_TEXT.get(GearRack.gear_data(now).option, ""))
		button.text = "+" if tex == null else ""
		_fill_cell(button, tex, 64.0, String(SLOT_NAMES[key]), words if tex != null else "비었음", mode == key)
	var view_skills: Array = _circle_skills()
	var slots: int = _circle_slots()
	for i in circles.size():
		var c: Button = circles[i]
		c.visible = is_lord() and i < maxi(slots, _locked_circle_index() + 1)
		var locked: bool = i >= slots
		var skill: SkillData = view_skills[i] if i < view_skills.size() else null
		c.text = "+" if skill == null and not locked else ""
		c.disabled = locked
		c.tooltip_text = "영주 각성 2단계에 열립니다" if locked else (plain_text(skill.description) if skill != null else "빈 칸: 눌러서 스킬을 고릅니다")
		_fill_cell(c, LordLook.skill_icon(skill.id) if skill != null else (EdictPanel.pixel("drawer_locked") if locked else null), 56.0, "", "각성하면 열림" if locked else (skill.display_name if skill != null else ""), mode == "skill" and skill_at == i)
		if skill != null and skill.cost > 0:
			c.add_child(_drops(skill.cost, CIRCLE.x))
	_skill_count.text = "장착한 스킬 %d / %d" % [view_skills.size(), slots]
	_skill_count.visible = is_lord()
	_fill_talent()
	_diary.visible = is_lord()
	_diary.text = "일기%s" % (" · 새 글" if scene.terr.life.unread else "")
	_layout_circles()


## 그림 칸 하나: 위 = 작은 이름, 가운데 = 큰 그림, 아래 = 값
func _fill_cell(button: Button, tex: Texture2D, px: float, caption: String, words: String, on: bool) -> void:
	for child in button.get_children():
		button.remove_child(child)
		child.queue_free()
	var bg: Color = CozyTheme.LEMON if on else CozyTheme.PAPER
	for look: String in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
		button.add_theme_stylebox_override(look, CozyTheme.tile(bg.lightened(0.3) if look == "hover" else (CozyTheme.PAPER2 if look == "disabled" else bg), RED if on else CozyTheme.HONEY.darkened(0.15), 4.0))
	button.add_theme_font_size_override("font_size", 30)
	button.add_theme_color_override("font_color", CozyTheme.INK3)
	var w: float = button.size.x
	if caption != "":
		_put(button, caption, Vector2(0, 4), w, CozyTheme.INK2)
	if words != "":
		_put(button, words, Vector2(4, button.size.y - 24), w - 8.0, CozyTheme.INK)
	if tex != null:
		var pic: TextureRect = DayKit.picture(tex, px)
		pic.size = Vector2(px, px)
		pic.position = Vector2(roundf((w - px) / 2.0), roundf((button.size.y - px) / 2.0) + (0.0 if caption != "" else -8.0))
		button.add_child(pic)


func _put(cell: Control, words: String, at: Vector2, w: float, color: Color) -> Label:
	var label: Label = DayKit.text(words, TAG, color)
	label.clip_text = true
	label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.position = at
	label.size = Vector2(w, 20)
	cell.add_child(label)
	return label


## 드는 피: 칸 오른쪽 위에 핏방울 + 수
static func _drops(cost: int, w: float) -> Control:
	var line := DayKit.row(0)
	line.name = "Cost"
	line.add_child(DayKit.picture(PixelArt.icon("blood"), 16.0))
	line.add_child(DayKit.text(str(cost), BODY, CozyTheme.BAD))
	line.position = Vector2(w - 34, 4)
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return line


## 동료의 아래 받침: 재주 (새 전투에서 저절로 쓰는 것) 그림 · 이름 · 하는 일
func _fill_talent() -> void:
	for child in _talent_box.get_children():
		_talent_box.remove_child(child)
		child.queue_free()
	_talent_box.visible = not is_lord()
	if is_lord():
		return
	var data: UnitData = Units.of(unit_id)
	_talent_box.add_child(DayKit.slot(LordLook.talent_icon(data.talent), 76.0, Color("3a2a48")))
	var words := DayKit.column(2)
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	_talent_box.add_child(words)
	words.add_child(DayKit.text("재주 · " + String(DarkTypes.TALENT_NAMES.get(data.talent, data.talent)) if data.talent != "" else "재주가 없습니다", ROW))
	words.add_child(DayKit.text(String(DarkHud.TALENT_HELP.get(data.talent, "낮에 건물을 맡는 사람입니다")), BODY, CozyTheme.INK2, 390.0))
	var offer: Dictionary = run.training.skill_offer
	if not offer.is_empty() and String(offer.unit_id) == unit_id:
		_talent_box.add_child(DayKit.button("고르기", "main", func() -> void: _open_mode("skill")))


## 스킬 동그라미에 보일 스킬: 영주 = 장착 순서, 동료 = 고유 + 배운 것 (고정)
func _circle_skills() -> Array:
	if is_lord():
		var list: Array = []
		for skill_id: String in run.training.lord_equipped():
			list.append(_known(skill_id))
		return list
	var data: UnitData = Units.of(unit_id)
	var list2: Array = run.battle_skills(data)
	return list2


func _circle_slots() -> int:
	if is_lord():
		return run.training.lord_equip_slots()
	return _base_skill_count() + run.training.card_slots(unit_id)


## 영주 각성 ② 전에는 5번째 칸이 자물쇠로 보임
func _locked_circle_index() -> int:
	return run.plan.lord_equip_slots if is_lord() and run.training.lord_equip_slots() <= run.plan.lord_equip_slots else -1


func _base_skill_count() -> int:
	var data: UnitData = Units.of(unit_id)
	return data.skills.size()


func _known(skill_id: String) -> SkillData:
	for skill: SkillData in run.training.lord_known():
		if skill.id == skill_id:
			return skill
	return RunState.load_card(skill_id)


# ── 오른쪽: 정보 ──────────────────────────────────────

func _fill_info() -> void:
	var data: UnitData = run.unit_view(unit_id)
	var title: Label = DayKit.text(data.display_name, 24)
	title.name = "StatusName"
	GameTheme.title(title, 24)
	_head.add_child(title)
	if is_lord():
		_tag(_head, "밤의 영애", CozyTheme.LILAC)  # 칭호 (동료는 직업이 대신)
	else:
		_tag(_head, String(JOB_NAMES.get(data.job, data.job)), CozyTheme.LILAC)
		_head.add_child(LordPeople.stars(int(run.hunter(unit_id).get("star", 0))))
	_stats_block(true)
	var details: VBoxContainer = _card("")
	details.get_parent().name = "StatusDetails"
	details.add_theme_constant_override("separation", 8)
	for entry: Array in _details():
		var line := DayKit.row(10)
		details.add_child(line)
		var pic: TextureRect = DayKit.picture(LordLook.icon(String(entry[2])), 32.0)
		line.add_child(pic)
		var key: Label = DayKit.text(String(entry[0]), BODY, CozyTheme.INK2)
		key.custom_minimum_size.x = 76
		line.add_child(key)
		line.add_child(DayKit.text(String(entry[1]), BODY, CozyTheme.INK, BOX_W - 160.0))
	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_right.add_child(spacer)
	if not is_lord() and run.blood_heal_cost(unit_id) > 0:  # 피로 치료하기 (C-306)
		var heal: Button = heal_button(run, unit_id, func() -> void: scene.refresh())
		heal.custom_minimum_size.y = 42
		_right.add_child(heal)
	if not is_lord():
		if not run.hunter(unit_id).is_empty():
			_right.add_child(CompanionCards.duty_buttons(run, unit_id, scene.refresh))
		return
	var cost: int = run.awaken_cost()
	var reason: String = run.awaken_block_reason()
	var next_text: String = RunState.AWAKEN_TEXT[run.awakening] if run.awakening < RunState.AWAKEN_TEXT.size() else ""
	var box: VBoxContainer = DayKit.card(CozyTheme.PINK, 10.0)
	_right.add_child(box.get_parent())
	var line2 := DayKit.row(8)
	box.add_child(line2)
	line2.add_child(DayKit.picture(PixelArt.icon("blood"), 32.0))
	line2.add_child(DayKit.text("영주 각성", ROW))
	for i in RunState.awaken_top(run):  # 단계만큼 찬 점
		var pip := Panel.new()
		pip.custom_minimum_size = Vector2(18, 18)
		pip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		pip.add_theme_stylebox_override("panel", CozyTheme.tile(CozyTheme.ROSE if i < run.awakening else CozyTheme.PAPER, CozyTheme.ROSE.darkened(0.3), 0.0))
		line2.add_child(pip)
	if cost > 0:
		var next: Label = DayKit.text("다음: %s · 피 %d" % [next_text, cost], BODY, CozyTheme.INK, BOX_W - 30.0)
		next.name = "AwakenNext"
		box.add_child(next)
	var no_altar: bool = run.territory == null or run.territory.research.facility_level("altar") == 0
	var awaken: Button = DayKit.button("각성을 모두 마쳤습니다" if cost == 0 else "피의 제단으로", "main", func() -> void:
		scene.lord_menu.close()
		TownWindows.open_altar(scene), "AwakenBig")  # 각성은 지하실에서 (C-201)
	awaken.disabled = cost == 0 or no_altar
	if cost > 0 and (no_altar or reason != ""):
		box.add_child(DayKit.text("지하실에 피의 제단을 지으면 할 수 있습니다" if no_altar else reason, TAG, CozyTheme.BAD, BOX_W - 30.0))
	box.add_child(awaken)


## 능력치 네 칸 (Lv · HP · 공격 · 방어, 이름 StatusStats) + 경험치 막대 (ExpBar). 정보 모드 = 큰 칸 2×2, 격자 모드 = 낮은 한 줄 (C-144).
## 깜빡임 (_flash): 장착 직후 · 레벨업 뒤 처음 열 때 바뀐 양을 초록 (+n) / 빨강 (−n)
func _stats_block(large: bool) -> void:
	var data: UnitData = run.unit_view(unit_id)
	var level: int = int(run.levels.get(unit_id, 1))
	var stats := DayKit.row(6)
	stats.name = "StatusStats"
	_right.add_child(stats)
	for entry: Array in [["Lv", level], ["HP", data.max_hp], ["공격", data.attack], ["방어", data.defense]]:
		var look: Array = LordLook.STATS[entry[0]]
		var tile := PanelContainer.new()
		tile.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tile.add_theme_stylebox_override("panel", CozyTheme.tile(look[1], CozyTheme.edge(look[1]), 6.0))
		stats.add_child(tile)
		var line := DayKit.row(6)
		line.alignment = BoxContainer.ALIGNMENT_CENTER
		tile.add_child(line)
		line.add_child(DayKit.picture(LordLook.icon(String(look[0])), 32.0 if large else 16.0))
		var words: BoxContainer = DayKit.column(-2) if large else DayKit.row(4)
		line.add_child(words)
		words.add_child(DayKit.text(String(entry[0]), TAG, CozyTheme.INK2))
		var pair := DayKit.row(3)
		words.add_child(pair)
		pair.add_child(DayKit.text(str(entry[1]), 22 if large else BODY))
		var delta: int = int(_flash.get(entry[0], 0))
		if delta != 0:
			pair.add_child(DayKit.text("(%+d)" % delta, TAG, DayKit.change_color(delta)))
	var exp_row := DayKit.row(8)
	_right.add_child(exp_row)
	exp_row.add_child(DayKit.text("경험치", TAG, CozyTheme.INK2))
	var bar: ProgressBar = DayKit.bar(int(run.exp.get(unit_id, 0)), run.exp_to_next(level), CozyTheme.ROSE)
	bar.name = "ExpBar"
	exp_row.add_child(bar)
	exp_row.add_child(DayKit.text("%d / %d" % [int(bar.value), int(bar.max_value)], TAG))


## 레벨업 뒤 처음 여는 상태창 (C-144): 마지막으로 본 레벨과 다르면 그 차이만큼의 능력치 변화를 깜빡임에 넣고 본 레벨을 갱신
func _level_flash() -> void:
	var seen: int = run.see_level(unit_id)
	var level: int = int(run.levels.get(unit_id, 1))
	if seen <= 0 or seen >= level:
		return
	var base: UnitData = Units.of(unit_id)
	var before: UnitData = base.at_level(seen)
	var after: UnitData = base.at_level(level)
	_flash = {"HP": after.max_hp - before.max_hp, "공격": after.attack - before.attack, "방어": after.defense - before.defense}
	_flash_left = 1.2


## 「자세히」 상자 줄 [이름, 값, 그림]: 박자 · 본모습 게이지 · 각성으로 얻은 것 / 동료는 박자 · 피로 · 특성 / 관리인은 박자
func _details() -> Array[Array]:
	var data: UnitData = run.unit_view(unit_id)
	var lines: Array[Array] = [["공격 속도", "%.1f초에 한 번" % data.beat, "companion"]]
	if is_lord():
		var dark: DarkRules = load("res://data/battle/dark_rules.tres")
		lines.append(["본모습", "갈증이 %d까지 차면 전투에서 6번 키" % roundi(dark.thirst_full * (1.0 - run.awakening_thirst_ease())), "bat_whistle"])
		if run.awakening > 0:
			lines.append(["각성", " · ".join(RunState.AWAKEN_TEXT.slice(0, run.awakening)), "star"])
		lines.append(["의심", "%d · 마을은 「%s」" % [scene.terr.suspicion, MaskFace.stage_name(scene.terr.secret)], "suspicion"])
	elif not scene.terr.companions.has(unit_id):  # 관리인은 피로가 없음
		lines.append(["피로", "%d · 저녁에는 %d" % [int(run.fatigue.get(unit_id, 0)), run.evening_fatigue(unit_id)], "fatigue"])
		for tid: String in run.hunter(unit_id).get("traits", []):
			var entry: Dictionary = scene.terr.rules.hunter_traits.get(tid, {})
			lines.append([String(entry.get("name", tid)), String(entry.get("text", "")), "star"])
	return lines


# ── 오른쪽: 장비 격자 ─────────────────────────────────

## 전용 칸을 누름 (C-264): 이 동료의 전용 아이템 하나 (효과 · 만들었는지 · 재료를 얻는 곳). 바꿔 끼울 것은 없음
func _fill_own() -> void:
	_grid_head("전용 아이템")
	_stats_block(false)
	var data: ExclusiveData = ExclusiveData.of_owner(String(run.hunter(unit_id).get("named", "")))
	if data == null:
		_label("이 동료는 전용 아이템이 없어요", BODY, Color.WHITE)
		return
	var box: VBoxContainer = _card(data.display_name)
	box.get_parent().name = "OwnItem"
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	box.add_child(row)
	var art := TextureRect.new()
	art.texture = data.icon()
	art.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	art.custom_minimum_size = Vector2(96, 96)
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	art.modulate = Color.WHITE if run.gear_rack.exclusive_made(data.owner) else Color(0.35, 0.35, 0.4)
	row.add_child(art)
	var words := VBoxContainer.new()
	words.custom_minimum_size = Vector2(BOX_W - 130.0, 0)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(words)
	_label_in(words, data.effect, BODY, Color.WHITE)
	_label_in(words, data.skill_line(), BODY, Color.WHITE).name = "OwnSkill"
	var state: String = "끼고 있음 · 효과는 저절로 나요"
	if not run.gear_rack.exclusive_made(data.owner):
		_label_in(words, "대장간에서 만드는 중" if run.gear_rack.exclusive_ordered(data.owner) else "아직 안 만들었어요 (지금은 효과 없음)", BODY, Color(1.0, 0.6, 0.5)).name = "OwnMissing"
		state = "대장간에서 만들 수 있어요 (%s 1, %s)" % [data.core, TerritoryLogic.cost_text(data.cost)] if String(run.gear_rack.exclusives.get(data.owner, "")) == "core" \
				else "값은 이미 냈어요" if run.gear_rack.exclusive_ordered(data.owner) \
				else "아직 없음 · 핵심 재료 「%s」: %s" % [data.core, data.core_from]
	_label_in(words, state, BODY, Color(1, 1, 1, 0.7))


func _fill_gear_grid(key: String) -> void:
	if _own_slot(key):
		_fill_own()
		return
	var list: Array[Dictionary] = []
	for g: Dictionary in run.gear_rack.gear:
		if GearRack.slot_key(GearRack.gear_data(g)) != key:
			continue
		if run.gear_rack.equip_block_reason(unit_id, g) == "무기군이 다름":
			continue
		list.append(g)
	_grid_head("%s 고르기" % SLOT_NAMES[key], "가진 것 %d" % list.size())
	_stats_block(false)  # 격자 위에도 능력치 줄 (C-144)
	if list.is_empty():
		_no_gear(key)
		return
	var grid: GridContainer = _grid("GearGrid")
	for g: Dictionary in list:
		grid.add_child(_gear_cell(g, key))
	_pad_grid(grid, list.size())
	_compare_box(key)


## 낄 것이 하나도 없을 때: 어디서 얻는지 + 그 창으로
func _no_gear(key: String) -> void:
	var box: VBoxContainer = DayKit.empty("대장간에서 만들거나 상점에서 살 수 있습니다" if key == "weapon" else "장신구는 밤의 보물 상자와 강한 적에게서 얻습니다", LordLook.icon("bag"))
	box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var title: Label = DayKit.text("낄 수 있는 %s가 없습니다" % ("무기" if key == "weapon" else "장신구"), ROW)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)
	box.move_child(title, 1)
	_right.add_child(box)


## 격자 칸 (이름 Gear_<uid>): 왼쪽 위 = 더하는 공격, 가운데 = 그림, 아래 = 이름, 오른쪽 아래 = 낀 사람
func _gear_cell(g: Dictionary, key: String) -> Button:
	var uid: int = int(g.uid)
	var data: EquipmentData = GearRack.gear_data(g)
	var wearer: String = run.gear_rack.gear_wearer(uid)
	var worn_here: bool = wearer == unit_id
	var me: String = "gear:%d" % uid
	var cell := Button.new()
	cell.name = "Gear_%d" % uid
	cell.set_meta("pick", me)
	cell.focus_mode = Control.FOCUS_NONE
	cell.custom_minimum_size = CELL
	_cell_style(cell, _gear_color(g), RED if picked == me else (CozyTheme.GOOD if worn_here else CozyTheme.FADED), 4 if picked == me else (3 if worn_here else 1))
	var pic: TextureRect = DayKit.picture(LordLook.gear_icon(g), 48.0)
	pic.size = Vector2(48, 48)
	pic.position = Vector2((CELL.x - 48) / 2.0, 14)
	cell.add_child(pic)
	_put(cell, data.display_name, Vector2(4, CELL.y - 24), CELL.x - 8, CozyTheme.INK)
	if data.slot == EquipmentData.Slot.WEAPON:
		_corner(cell, "+%d" % (data.attack + int(g.plus)), Vector2(6, 3), Color.WHITE)
	if String(g.element) != "":
		_corner(cell, BattleTypes.element_name(BattleTypes.ELEMENT_IDS[g.element]), Vector2(CELL.x - 32, 3), Color(1.0, 0.7, 0.4))
	if wearer != "":  # 낀 사람의 작은 모습: 지금 보는 사람 · 다른 사람 모두 (C-345)
		_wearer_face(cell, wearer)
	var reason: String = run.gear_rack.equip_block_reason(unit_id, g)
	if reason != "":
		cell.modulate = Color(1, 1, 1, 0.4)
		cell.tooltip_text = "영주는 은 무기를 쥘 수 없습니다" if reason.begins_with("은 무기") else reason
	cell.pressed.connect(func() -> void:
		picked = me
		refresh())
	cell.gui_input.connect(func(event: InputEvent) -> void:
		var click := event as InputEventMouseButton
		if click != null and click.pressed and click.double_click and click.button_index == MOUSE_BUTTON_LEFT:
			gear_act(uid, key))
	cell.mouse_entered.connect(func() -> void:
		if picked == "":
			_update_compare(key, uid))
	return cell


## 장비 칸 오른쪽 아래에 낀 사람의 작은 모습 (C-345): 영주 · 이름 있는 동료는 영지 도트, 없으면 카드 얼굴
func _wearer_face(cell: Button, wearer: String) -> void:
	var tex: Texture2D = PixelArt.hunter(run.hunter(wearer)) if wearer != "lord" else PixelArt.unit(wearer)
	if tex == null:
		tex = portrait(wearer)
	if tex == null:
		return
	tex = _trimmed(tex)
	var box: Vector2 = tex.get_size() * minf(1.0, FACE_MAX / maxf(tex.get_width(), tex.get_height()))
	var face := TextureRect.new()
	face.name = "WearerFace"
	face.texture = tex
	face.texture_filter = PortraitArt.filter_for(tex)  # 그린 초상은 부드럽게 줄임, 도트는 또렷하게
	face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	face.size = box
	face.position = (CELL - box - Vector2(5, 26)).floor()
	face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cell.add_child(face)


## 도트 둘레의 빈 곳을 잘라 냄 (동료 도트는 40×40 안에 사람이 작게 있음)
static func _trimmed(tex: Texture2D) -> Texture2D:
	if not _trims.has(tex):
		var crop := AtlasTexture.new()
		crop.atlas = tex
		crop.region = Rect2(tex.get_image().get_used_rect())
		_trims[tex] = crop
	return _trims[tex]


## [장착] / [해제] · 더블클릭: 안 낀 것 = 장착 (다른 동료가 끼던 것도 가져옴), 낀 것 = 해제
func gear_act(uid: int, key: String) -> void:
	var g: Dictionary = run.gear_rack.gear_by_uid(uid)
	if g.is_empty() or run.gear_rack.equip_block_reason(unit_id, g) != "":
		return
	var before: UnitData = run.unit_view(unit_id)
	if run.gear_rack.gear_wearer(uid) == unit_id:
		run.gear_rack.unequip(unit_id, key)
		UiSounds.cue("click")
	else:
		run.gear_rack.equip(unit_id, uid)
		UiSounds.cue("equip")
		stage.beam(key)
	var after: UnitData = run.unit_view(unit_id)
	_flash = {"HP": after.max_hp - before.max_hp, "공격": after.attack - before.attack, "방어": after.defense - before.defense}
	_flash_left = 1.2
	picked = "gear:%d" % uid
	scene.refresh()


func _compare_box(key: String) -> void:
	_pick_box("눌러서 고르기 · 두 번 눌러 바로 끼우기")
	if picked.begins_with("gear:"):
		_update_compare(key, int(picked.get_slice(":", 1)))


func _update_compare(key: String, uid: int) -> void:
	var box: VBoxContainer = _right.find_child("CompareBox", true, false)
	if box == null:
		return
	for child in box.get_children():
		box.remove_child(child)
		child.queue_free()
	var g: Dictionary = run.gear_rack.gear_by_uid(uid)
	if g.is_empty():
		return
	var data: EquipmentData = GearRack.gear_data(g)
	var worn_here: bool = run.gear_rack.gear_wearer(uid) == unit_id
	_label_in(box, run.gear_rack.gear_name(g), ROW, Color.WHITE)
	var now: UnitData = run.unit_view(unit_id)
	var then: UnitData = run.gear_rack.preview_gear(unit_id, 0, key) if worn_here else run.gear_rack.preview_gear(unit_id, uid)
	var text := RichTextLabel.new()
	text.name = "CompareText"
	text.bbcode_enabled = true
	text.fit_content = true
	text.custom_minimum_size = Vector2(BOX_W - 22.0, 0)
	text.scroll_active = false
	text.add_theme_font_size_override("normal_font_size", BODY)
	var parts: PackedStringArray = []
	for entry: Array in [["공격", now.attack, then.attack], ["방어", now.defense, then.defense], ["HP", now.max_hp, then.max_hp]]:
		if entry[1] != entry[2]:
			var up: bool = entry[2] > entry[1]
			parts.append("%s %d → %d [color=#%s](%+d)[/color]" % [entry[0], entry[1], entry[2], CozyTheme.GOOD.to_html(false) if up else CozyTheme.BAD.to_html(false), entry[2] - entry[1]])
	if data.slot == EquipmentData.Slot.ACCESSORY:
		parts.append(String(RunState.TRINKET_TEXT.get(data.option, "")))
	if String(g.element) != "":
		parts.append("속성: " + BattleTypes.element_name(BattleTypes.ELEMENT_IDS[g.element]))
	var wearer: String = run.gear_rack.gear_wearer(uid)
	if wearer != "" and wearer != unit_id and run.roster().has(wearer):
		parts.append("[color=#b3730c]%s에게서 가져옴[/color]" % run.roster()[wearer].display_name)
	text.text = "\n".join(parts) if not parts.is_empty() else "능력치 변화 없음"
	box.add_child(text)
	if picked != "gear:%d" % uid:
		return
	var reason: String = run.gear_rack.equip_block_reason(unit_id, g)
	var act: Button = _act_button("해제" if worn_here else "장착")
	act.disabled = reason != ""
	act.pressed.connect(func() -> void: gear_act(uid, key))
	box.add_child(act)


# ── 오른쪽: 스킬 격자 ─────────────────────────────────

func _fill_skill_grid() -> void:
	_grid_head("배운 스킬" if is_lord() else "스킬", "초록 테두리 = 장착 중" if is_lord() else "보기만")
	_stats_block(false)  # 격자 위에도 능력치 줄 (C-144)
	var grid: GridContainer = _grid("SkillGrid")
	var count: int = 0
	var offer: Dictionary = run.training.skill_offer
	if not offer.is_empty() and String(offer.unit_id) == unit_id:
		var pick := Button.new()
		pick.name = "SkillOffer"
		pick.text = "강화\n고르기 !" if String(offer.ids[0]).begins_with("refine_") else "변형\n고르기 !"
		pick.focus_mode = Control.FOCUS_NONE
		pick.custom_minimum_size = CELL
		pick.add_theme_font_size_override("font_size", TAG)
		_cell_style(pick, CozyTheme.LEMON, GOLD, 2)
		pick.pressed.connect(func() -> void:
			picked = "offer"
			refresh())
		grid.add_child(pick)
		count += 1
	var equipped: Array = _circle_skills()
	var skills: Array = run.training.lord_known() if is_lord() else equipped
	for skill: SkillData in skills:
		var cell := Button.new()
		cell.name = "Skill_" + skill.id
		cell.focus_mode = Control.FOCUS_NONE
		cell.custom_minimum_size = CELL
		var on: bool = equipped.has(skill)
		var me: String = "skill:" + skill.id
		cell.set_meta("pick", me)
		_cell_style(cell, CozyTheme.PINK if on else CozyTheme.PAPER2, RED if picked == me else (CozyTheme.GOOD if on else CozyTheme.FADED), 4 if picked == me else (3 if on else 1))
		var pic: TextureRect = DayKit.picture(LordLook.skill_icon(skill.id), 56.0)
		pic.size = Vector2(56, 56)
		pic.position = Vector2((CELL.x - 56) / 2.0, 8)
		cell.add_child(pic)
		_put(cell, skill.display_name, Vector2(4, CELL.y - 24), CELL.x - 8, CozyTheme.INK)
		if skill.cost > 0:
			cell.add_child(_drops(skill.cost, CELL.x))
		if on:
			cell.tooltip_text = "장착 중"
		var skill_id: String = skill.id
		cell.pressed.connect(func() -> void:
			picked = me
			refresh())
		if is_lord():
			cell.gui_input.connect(func(event: InputEvent) -> void:
				var click := event as InputEventMouseButton
				if click != null and click.pressed and click.double_click and click.button_index == MOUSE_BUTTON_LEFT:
					skill_act(skill_id))
			cell.set_drag_forwarding(func(_at: Vector2) -> Variant: return skill_drag(skill_id), Callable(), Callable())
		grid.add_child(cell)
		count += 1
	_pad_grid(grid, count)
	_skill_box()


## 「송곳니 · 지닌 피 2. 끌어서 …」에서 위에 이미 그림으로 보인 값을 뺌
static func _without_cost(text: String) -> String:
	return RegEx.create_from_string("^([^.·]+) · 지닌 피 \\d+\\. ").sub(text, "$1. ")


## [장착] / [해제] · 더블클릭: 안 낀 스킬 → 누른 동그라미에 (찬 칸이면 바꿈), 낀 스킬 → 뺌
func skill_act(skill_id: String) -> void:
	if not is_lord():
		return
	if run.training.lord_equipped().has(skill_id):
		run.training.set_lord_equip(skill_id, false)
	else:
		run.training.place_lord_skill(skill_id, mini(skill_at, run.training.lord_equipped().size()))
	picked = "skill:" + skill_id
	scene.refresh()


func _skill_box() -> void:
	var box: VBoxContainer = _pick_box("눌러서 고르기 · 두 번 눌러 바로 장착")
	if picked == "offer":
		_label_in(box, "하나를 고르세요. 고른 것은 바꿀 수 없습니다.", BODY, GOLD)
		for option_id: String in run.training.skill_offer.get("ids", []):
			var info: Dictionary = run.training.pick_text(unit_id, option_id)
			var choose := Button.new()
			choose.name = "OfferPick_" + option_id.replace(":", "_")
			choose.text = "%s (%s)" % [info.name, info.text] if option_id.contains(":") else String(info.name)
			choose.tooltip_text = String(info.text)
			choose.focus_mode = Control.FOCUS_NONE
			choose.pressed.connect(func() -> void:
				run.training.choose_skill(option_id)
				picked = ""
				scene.refresh())
			box.add_child(choose)
		return
	if not picked.begins_with("skill:"):
		if run.training.loadout_locked() and is_lord():
			_label_in(box, "밤 사냥 중에는 스킬을 바꿀 수 없습니다.", BODY, Color(1.0, 0.6, 0.6))
		return
	var skill_id: String = picked.get_slice(":", 1)
	var skill: SkillData = _known(skill_id)
	if skill == null:
		return
	var top := DayKit.row(8)
	box.add_child(top)
	top.add_child(DayKit.picture(LordLook.skill_icon(skill_id), 28.0))
	top.add_child(DayKit.text(skill.display_name, ROW))
	if skill.cost_label() != "":
		top.add_child(DayKit.picture(PixelArt.icon("blood"), 16.0))
		top.add_child(DayKit.text(skill.cost_label(), BODY, CozyTheme.BAD))
	top.add_child(DayKit.text("다시 쓰기 %.0f초" % skill.cooldown_sec, TAG, CozyTheme.INK2))
	_label_in(box, _without_cost(plain_text(skill.description)), BODY, Color.WHITE)
	if not is_lord():
		return
	var on: bool = run.training.lord_equipped().has(skill_id)
	var act: Button = _act_button("해제" if on else "장착")
	act.disabled = run.training.loadout_locked() or (on and run.training.lord_equipped().size() <= 1)
	act.pressed.connect(func() -> void: skill_act(skill_id))
	box.add_child(act)


# ── 끌어 놓기 (영주 스킬, C-093) ──────────────────────

func skill_drag(skill_id: String) -> Variant:
	if not is_lord() or run.training.loadout_locked():
		return null
	var preview := Label.new()
	preview.text = _known(skill_id).display_name
	preview.add_theme_color_override("font_color", GOLD)
	set_drag_preview(preview)
	return {"skill": skill_id}


func circle_drag(at: int) -> Variant:
	var list: Array[String] = run.training.lord_equipped()
	if not is_lord() or run.training.loadout_locked() or at >= list.size():
		return null
	var preview := Label.new()
	preview.text = _known(list[at]).display_name
	preview.add_theme_color_override("font_color", GOLD)
	set_drag_preview(preview)
	return {"skill": list[at]}


func circle_can_drop(at: int, data: Variant) -> bool:
	return is_lord() and data is Dictionary and Dictionary(data).has("skill") and at < run.training.lord_equip_slots() and not run.training.loadout_locked()


## 동그라미에 놓기: 격자 스킬 → 그 칸 (차 있으면 바꿈), 다른 동그라미 스킬 → 두 칸 자리 바꿈
func circle_drop(at: int, data: Variant) -> void:
	if not circle_can_drop(at, data):
		return
	var list: Array[String] = run.training.lord_equipped()
	var skill_id: String = String(data.skill)
	run.training.place_lord_skill(skill_id, mini(at, list.size() - 1) if list.has(skill_id) else mini(at, list.size()))
	scene.refresh()


# ── 무대 만들기 ───────────────────────────────────────

func _build_stage() -> void:
	_make_figure()
	_diary = DayKit.button("일기", "plain", func() -> void:
		scene.lord_menu.close()
		scene.tabs.open("library"), "DiaryButton")
	_diary.position = Vector2(14, 14)
	stage.add_child(_diary)
	for key: String in SLOT_POS:
		var button := Button.new()
		button.name = "StageSlot_" + key
		button.focus_mode = Control.FOCUS_NONE
		button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		button.position = SLOT_POS[key]
		button.size = SLOT
		button.pressed.connect(func() -> void: _open_mode(key))
		stage.add_child(button)
		slot_buttons[key] = button
	_tray = Panel.new()  # 스킬 칸 받침: 밝은 종이 (글이 바닥 색에 묻히지 않게)
	_tray.name = "SkillTray"
	_tray.position = Vector2(4, TRAY_Y)
	_tray.size = Vector2(STAGE.x - 8, STAGE.y - TRAY_Y - 4)
	_tray.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tray.add_theme_stylebox_override("panel", CozyTheme.tile(CozyTheme.PAPER2, CozyTheme.HONEY))
	stage.add_child(_tray)
	_talent_box = DayKit.row(12)
	_talent_box.name = "TalentTray"
	_talent_box.position = Vector2(12, 10)
	_talent_box.size = _tray.size - Vector2(24, 20)
	_tray.add_child(_talent_box)
	for i in 5:
		var c := Button.new()
		c.name = "SkillCircle_%d" % i
		c.focus_mode = Control.FOCUS_NONE
		c.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		c.size = CIRCLE
		var at: int = i
		c.pressed.connect(func() -> void: _open_mode("skill", at))
		c.set_drag_forwarding(func(_p: Vector2) -> Variant: return circle_drag(at),
			func(_p: Vector2, data: Variant) -> bool: return circle_can_drop(at, data),
			func(_p: Vector2, data: Variant) -> void: circle_drop(at, data))
		stage.add_child(c)
		circles.append(c)
	_skill_count = DayKit.text("", BODY)
	_skill_count.name = "SkillCount"
	_skill_count.position = Vector2(14, TRAY_Y + 4)
	stage.add_child(_skill_count)


## 큰 모습: 밤 전투의 그 사람 (숨 쉬는 동작, 그림 한 칸 = 화면 세 칸)
func _make_figure() -> void:
	_figure = LordLook.Figure.new()
	_figure.size = Vector2(STAGE.x, TRAY_Y - 6)
	if run != null:
		_figure.setup(run, scene.terr, unit_id, 3)
	stage.add_child(_figure)
	stage.move_child(_figure, 0)


func _layout_circles() -> void:
	var at: int = 0
	for c in circles:
		if c.visible:
			c.position = Vector2(10 + at * (CIRCLE.x + 4.0), TRAY_Y + 26)
			at += 1


# ── 모양 도우미 ───────────────────────────────────────

func _grid_head(title: String, note: String = "") -> void:
	var label: Label = DayKit.text(title, BIG)
	_head.add_child(label)
	if note != "":
		_tag(_head, note, CozyTheme.PAPER2)
	var gap := Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_head.add_child(gap)
	var back_button: Button = DayKit.button("돌아가기", "plain", back, "GridBack")
	back_button.tooltip_text = "Esc"
	_head.add_child(back_button)


func _tag(row: Container, text: String, bg: Color) -> void:
	row.add_child(DayKit.badge(text, bg))


## 제목이 있는 상자를 오른쪽에 넣고 안쪽 세로 칸을 돌려줌
func _card(title: String = "") -> VBoxContainer:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", CozyTheme.tile(CozyTheme.PAPER.lightened(0.35), CozyTheme.LINE, 10.0))
	_right.add_child(panel)
	var inside := VBoxContainer.new()
	inside.custom_minimum_size = Vector2(BOX_W - 22.0, 0)
	inside.add_theme_constant_override("separation", 5)
	panel.add_child(inside)
	if title != "":
		_label_in(inside, title, ROW, Color.WHITE)
	return inside


## 격자 아래 고른 것 상자 (이름 CompareBox): 고르면 노란 칸, 아직이면 안내 한 줄
func _pick_box(hint: String) -> VBoxContainer:
	var box: VBoxContainer = _card()
	box.name = "CompareBox"
	(box.get_parent() as Control).custom_minimum_size = Vector2(0, 110)
	if picked != "":
		(box.get_parent() as Control).add_theme_stylebox_override("panel", CozyTheme.tile(CozyTheme.LEMON, CozyTheme.HONEY.darkened(0.1), 10.0))
	else:
		_label_in(box, hint, BODY, Color(1, 1, 1, 0.6))
	return box


## 「피로 치료하기 · 피 15」 (C-306, 상태창 · 파티 카드가 같이 씀): 부상 · 상처가 그 자리에서 다 나음. 피가 모자라면 못 누름
static func heal_button(p_run: RunState, id: String, after: Callable) -> Button:
	var cost: int = p_run.blood_heal_cost(id)
	var have: int = p_run.territory.blood if p_run.territory != null else p_run.blood
	var b := Button.new()
	b.name = "BloodHeal"
	b.focus_mode = Control.FOCUS_NONE
	b.text = "피로 치료 · 피 %d" % cost
	b.tooltip_text = "미라벨이 창고의 피로 상처를 아물게 해요. 바로 나아서 오늘 밤 나갈 수 있어요. (가진 피 %d)" % have
	b.disabled = have < cost
	b.custom_minimum_size = Vector2(0, 30)
	b.add_theme_font_size_override("font_size", 13)
	CozyTheme.style_button(b, CozyTheme.PINK, 4.0)
	b.pressed.connect(func() -> void:
		if p_run.blood_heal(id):
			after.call())
	return b


func _act_button(text: String) -> Button:
	var act: Button = DayKit.button(text, "danger" if text == "해제" else "main", Callable(), "GridAction")
	act.custom_minimum_size = Vector2(0, 38)
	return act


## 스킬 설명에서 만드는 사람용 메모 「(C-203 3-1, …)」를 뺀 글
static func plain_text(text: String) -> String:
	var memo := RegEx.create_from_string("\\s*\\([^()]*C-\\d+[^()]*\\)")
	return memo.sub(text, "", true)


## 무대 · 작은 얼굴 그림: 도트 유닛 그림, 없으면 동료 카드와 같은 얼굴 (무작위 동료)
func portrait(id: String) -> Texture2D:
	var tex: Texture2D = PixelArt.unit(id)
	if tex != null or id == "lord":
		return tex
	var h: Dictionary = run.hunter(id)
	return PortraitArt.hunter(id, String(h.get("named", "")), String(h.get("job", ""))) if not h.is_empty() else null


func _grid(grid_name: String) -> GridContainer:
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.custom_minimum_size = Vector2(0, CELL.y * 1.5)
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL  # 남는 높이를 다 씀: 아래 설명이 길어지면 격자가 줄고 굴리면 나옴 (창 크기는 그대로)
	_right.add_child(scroll)
	var grid := GridContainer.new()
	grid.name = grid_name
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 4)
	grid.add_theme_constant_override("v_separation", 4)
	scroll.add_child(grid)
	return grid


## 빈 칸은 연한 네모로 채움 (4×3 = 12칸)
func _pad_grid(grid: GridContainer, used: int) -> void:
	for i in maxi(GRID_ROWS * 4 - used, 0):
		var empty := Panel.new()
		empty.custom_minimum_size = CELL
		var style := StyleBoxFlat.new()
		style.bg_color = Color(CozyTheme.PAPER2, 0.7)
		style.set_corner_radius_all(4)
		empty.add_theme_stylebox_override("panel", style)
		grid.add_child(empty)


func _gear_color(g: Dictionary) -> Color:
	var data: EquipmentData = GearRack.gear_data(g)
	if data.slot == EquipmentData.Slot.ACCESSORY:
		return CozyTheme.PEACH if data.source != "boss" else CozyTheme.LEMON
	return TIER_COLORS.get(data.tier, EMPTY_BG)


func _corner(cell: Control, text: String, at: Vector2, color: Color) -> void:
	var label := Label.new()
	label.text = text
	label.position = at
	label.add_theme_font_size_override("font_size", TAG)
	label.add_theme_color_override("font_color", CozyTheme.ink(color))
	label.add_theme_color_override("font_outline_color", CozyTheme.PAPER)
	label.add_theme_constant_override("outline_size", 3)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cell.add_child(label)


static func _cell_style(button: Button, bg: Color, border: Color, width: int) -> void:
	for state: String in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
		var style := StyleBoxFlat.new()
		style.bg_color = bg.lightened(0.4) if state.begins_with("hover") else bg
		style.border_color = border
		style.set_border_width_all(width)
		style.set_corner_radius_all(4)
		style.set_content_margin_all(4)
		button.add_theme_stylebox_override(state, style)


func _label(text: String, font_size: int, color: Color) -> Label:
	return _label_in(_right, text, font_size, color)


func _label_in(box: Container, text: String, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	if box is VBoxContainer:  # 가로 줄 · 격자 안에서 줄바꿈하면 폭 0으로 재어져 한 글자씩 세로로 늘어남
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.custom_minimum_size = Vector2(maxf(box.custom_minimum_size.x, 100.0), 0)  # 너비를 미리 정함: 폭 0으로 재어지면 창이 세로로 늘어남
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", CozyTheme.ink(color))
	box.add_child(label)
	return label


## 무대 그림: 영주 방 (battle/bg/hall_lit를 두 배로) · 발밑 문양 · 장착 빛줄기
class Stage extends Control:
	var screen: StatusScreen
	var shown_id: String = ""
	var _time: float = 0.0
	var _beam_left: float = 0.0
	var _beam_from: Vector2 = Vector2.ZERO

	func _ready() -> void:
		texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

	func beam(key: String) -> void:
		_beam_from = StatusScreen.SLOT_POS[key] + StatusScreen.SLOT / 2.0
		_beam_left = 0.5

	func _process(delta: float) -> void:
		if not is_visible_in_tree():
			return
		_time += delta
		_beam_left = maxf(_beam_left - delta, 0.0)
		queue_redraw()

	func _draw() -> void:
		var bg: Texture2D = DarkHud.tex("bg/hall_lit")
		if bg != null:
			draw_texture_rect_region(bg, Rect2(Vector2.ZERO, size), Rect2(Vector2(170, 0), size / 2.0))
		var foot := Vector2(size.x / 2.0, StatusScreen.TRAY_Y - 16)
		for i in 12:  # 문양 (천천히 돎)
			var a: float = _time * 0.4 + i * TAU / 12.0
			draw_rect(Rect2((foot + Vector2(cos(a) * 92, sin(a) * 20)).round() - Vector2(3, 3), Vector2(6, 6)), Color(LordLook.GOLD, 0.8))
		if _beam_left > 0.0:  # 장착 빛줄기
			var left: float = _beam_left / 0.5
			draw_line(_beam_from, foot + Vector2(0, -110), Color(1.0, 0.85, 0.4, left), 8.0 * left)
		draw_rect(Rect2(Vector2.ZERO, size), LordLook.DARK, false, 4.0)
