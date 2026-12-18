class_name StatusScreen
extends PanelContainer
## 상태창 (C-093, screens.md 영주 메뉴): 가로 16:9 큰 창. 왼쪽 = 무대 (고딕 방 · 큰 그림 · 핏빛 받침 · 양옆 장비 칸 · 받침 아래 스킬 동그라미 · [일기 !]),
## 오른쪽 = 정보 (혈통 · 칭호 · 이름 · 능력치 · 경험치 · ⓘ · [영주 각성]) — 장비 칸 · 스킬 동그라미를 누르면 오른쪽이 격자로 바뀜.
## 웹으로 치면 게임 「영웅 화면」 모달: 왼쪽 미리 보기 캔버스 + 오른쪽 상세 패널이 탭 없이 바뀌는 구조.
## 영주 · 동료 같은 모양 (동료는 각성 버튼 없음, 스킬은 보기만). 시계는 안 멈춤.

const SIZE: Vector2 = Vector2(880, 495)
const STAGE_W: float = 430.0
const SLOT: float = 64.0
const CIRCLE: float = 46.0
const CELL: float = 76.0
const GRID_ROWS: int = 3
## 격자 모드 맨 위 능력치 줄 글자 (정보 모드는 17)
const GRID_STATS_FONT: int = 14
const SLOT_NAMES: Dictionary = {"weapon": "무기", "armor": "방어구", "accessory": "장신구"}
## 무대 장비 칸 자리 (무대 안 왼쪽 위 모서리): 무기는 왼쪽, 방어구 · 장신구는 오른쪽
const SLOT_POS: Dictionary = {"weapon": Vector2(36, 150), "armor": Vector2(330, 110), "accessory": Vector2(330, 196)}
## 재질 색 (C-056): 철 · 강철 · 드워프강
const TIER_COLORS: Dictionary = {1: Color(0.32, 0.32, 0.35), 2: Color(0.2, 0.3, 0.5), 3: Color(0.36, 0.22, 0.48)}
const JOB_NAMES: Dictionary = {"warrior": "전사", "berserker": "광전사", "assassin": "암살자", "beast": "야수", "archer": "궁수",
	"mage": "마법사", "healer": "치유사", "debuffer": "약화사", "buffer": "버퍼"}
const RED: Color = Color(0.85, 0.12, 0.15)
const GOLD: Color = Color(1.0, 0.82, 0.4)

var scene: Node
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
var _circle_row: Control
var _skill_count: Label
var _diary: Button
var _right: VBoxContainer
## 장착 직후 능력치 깜빡임 {이름: 바뀐 양}, 남은 초
var _flash: Dictionary = {}
var _flash_left: float = 0.0


func _init(p_scene: Node) -> void:
	scene = p_scene
	name = "StatusScreen"
	visible = false
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.06, 0.04, 0.07, 0.97)
	style.border_color = Color(GOLD, 0.7)
	style.set_border_width_all(2)
	style.set_corner_radius_all(8)
	style.set_content_margin_all(10)
	add_theme_stylebox_override("panel", style)
	custom_minimum_size = SIZE
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	add_child(row)
	stage = Stage.new()
	stage.screen = self
	stage.custom_minimum_size = Vector2(STAGE_W, SIZE.y - 20)
	stage.clip_contents = true
	row.add_child(stage)
	_build_stage()
	var right_scroll := VBoxContainer.new()
	right_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_scroll.custom_minimum_size = Vector2(SIZE.x - STAGE_W - 44, 0)  # 줄바꿈 글자가 폭 0으로 재어져 창이 세로로 늘지 않게
	row.add_child(right_scroll)
	var close := Button.new()
	close.name = "StatusClose"
	close.text = "✕"
	close.flat = true
	close.focus_mode = Control.FOCUS_NONE
	close.size_flags_horizontal = Control.SIZE_SHRINK_END
	close.pressed.connect(func() -> void: scene._lord_menu.close())
	right_scroll.add_child(close)
	_right = VBoxContainer.new()
	_right.name = "StatusRight"
	_right.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_right.add_theme_constant_override("separation", 6)
	right_scroll.add_child(_right)


func _process(delta: float) -> void:
	if _flash_left > 0.0:
		_flash_left -= delta
		if _flash_left <= 0.0:
			_flash.clear()
			refresh()  # 능력치 줄은 정보 · 격자 모드 모두에 (C-144)


# ── 열기 · 돌아가기 ────────────────────────────────────

func show_unit(id: String) -> void:
	run = scene._run
	unit_id = id
	mode = "info"
	picked = ""
	_flash.clear()
	_flash_left = 0.0
	_level_flash()
	visible = true
	refresh()
	stage.opened()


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
	run = scene._run
	_refresh_stage()
	for child in _right.get_children():
		_right.remove_child(child)
		child.queue_free()
	match mode:
		"info":
			_fill_info()
		"skill":
			_fill_skill_grid()
		_:
			_fill_gear_grid(mode)
	stage.queue_redraw()


func _refresh_stage() -> void:
	for key: String in slot_buttons:
		var button: Button = slot_buttons[key]
		var now: Dictionary = run.equipped_gear(unit_id, key)
		button.text = "+" if now.is_empty() else _short(run.gear_name(now))
		button.add_theme_font_size_override("font_size", 22 if now.is_empty() else 10)
		_cell_style(button, _gear_color(now) if not now.is_empty() else Color(0.08, 0.06, 0.1), RED if mode == key else Color(GOLD, 0.6), 3 if mode == key else 2)
		button.tooltip_text = ""
	var view_skills: Array = _circle_skills()
	var slots: int = _circle_slots()
	for i in circles.size():
		var c: Button = circles[i]
		c.visible = i < maxi(slots, _locked_circle_index() + 1)
		var locked: bool = i >= slots
		var skill: SkillData = view_skills[i] if i < view_skills.size() else null
		c.text = "🔒" if locked else (_short(skill.display_name, 3) if skill != null else "+")
		c.disabled = locked
		c.add_theme_font_size_override("font_size", 11 if skill != null else 18)
		var fixed: bool = not is_lord() and skill != null and i < _base_skill_count()
		_round_style(c, Color(0.22, 0.08, 0.12) if skill != null else Color(0.08, 0.06, 0.1), RED if mode == "skill" and skill_at == i else (Color(0.6, 0.6, 0.6) if fixed else Color(GOLD, 0.6)), skill == null and not locked)
	_skill_count.text = "장착 스킬 %d / %d" % [view_skills.size(), slots]
	_diary.visible = is_lord()
	_diary.text = "일기%s" % (" !" if scene._t.life.unread else "")
	_layout_circles()


## 스킬 동그라미에 보일 스킬: 영주 = 장착 순서, 동료 = 고유 + 배운 것 (고정)
func _circle_skills() -> Array:
	if is_lord():
		var list: Array = []
		for skill_id: String in run.lord_equipped():
			list.append(_known(skill_id))
		return list
	var data: UnitData = Units.of(unit_id)
	var list2: Array = run.battle_skills(data)
	return list2


func _circle_slots() -> int:
	if is_lord():
		return run.lord_equip_slots()
	return _base_skill_count() + run.card_slots(unit_id)


## 영주 각성 ② 전에는 5번째 칸이 자물쇠로 보임
func _locked_circle_index() -> int:
	return run.plan.lord_equip_slots if is_lord() and run.lord_equip_slots() <= run.plan.lord_equip_slots else -1


func _base_skill_count() -> int:
	var data: UnitData = Units.of(unit_id)
	return data.skills.size()


func _known(skill_id: String) -> SkillData:
	for skill: SkillData in run.lord_known():
		if skill.id == skill_id:
			return skill
	return RunState.load_card(skill_id)


# ── 오른쪽: 정보 ──────────────────────────────────────

func _fill_info() -> void:
	var data: UnitData = run.unit_view(unit_id)
	if not is_lord() and run.opening.bram == "guest" and unit_id == run.opening.bram_id():  # 영주 집 앞의 브람 (C-143)
		var home: Label = _label("사냥꾼 숙소를 지으면 들어갑니다", 13, Color(1.0, 0.85, 0.3))
		home.name = "StatusBramHome"
	var gem := HBoxContainer.new()
	var stone := ColorRect.new()
	stone.color = Color(0.8, 0.08, 0.15) if is_lord() else Color(0.55, 0.55, 0.6)
	stone.custom_minimum_size = Vector2(14, 14)
	stone.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	gem.add_child(stone)
	_label_in(gem, "피의 권능" if is_lord() else JOB_NAMES.get(data.job, data.job), 13, Color(1.0, 0.55, 0.55) if is_lord() else Color(0.8, 0.8, 0.85))
	_right.add_child(gem)
	if is_lord():
		_label("밤의 영애", 13, Color(0.85, 0.75, 0.6))  # 칭호 (동료는 보석 줄의 직업이 대신)
	var title: Label = _label(data.display_name, 26, GOLD)
	title.name = "StatusName"
	var exp_row: HBoxContainer = _stats_block(17)
	var info := Button.new()
	info.name = "StatusInfo"
	info.text = "ⓘ"
	info.flat = true
	info.focus_mode = Control.FOCUS_NONE
	scene.tip_on(info, "status_info:" + unit_id, _info_tip)
	exp_row.add_child(info)
	if not is_lord():  # 「동료 · 장비 창」은 동료 상태창에 (C-112, 동료 창은 카드만)
		var gear_view := Button.new()
		gear_view.name = "CompanionsGear"
		gear_view.text = "동료 · 장비 창"
		gear_view.focus_mode = Control.FOCUS_NONE
		gear_view.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		gear_view.pressed.connect(func() -> void:
			scene._lord_menu.close()
			scene._open_view("companions"))
		_right.add_child(gear_view)
	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_right.add_child(spacer)
	if is_lord():
		var awaken := Button.new()
		awaken.name = "AwakenBig"
		awaken.focus_mode = Control.FOCUS_NONE
		awaken.custom_minimum_size = Vector2(0, 52)
		awaken.add_theme_font_size_override("font_size", 18)
		var cost: int = run.awaken_cost()
		var reason: String = run.awaken_block_reason()
		awaken.text = "각성 완료" if cost == 0 else "영주 각성 %d/3 · 피 %d" % [run.awakening + 1, cost]
		awaken.disabled = reason != ""
		var next_text: String = RunState.AWAKEN_TEXT[run.awakening] if run.awakening < RunState.AWAKEN_TEXT.size() else ""
		scene.tip_on(awaken, "awaken_big", func() -> String: return next_text + ("\n[color=#ff7060]%s[/color]" % reason if reason != "" and cost > 0 else ""))
		var big := StyleBoxFlat.new()
		big.bg_color = Color(0.45, 0.06, 0.1)
		big.border_color = GOLD
		big.set_border_width_all(2)
		big.set_corner_radius_all(10)
		awaken.add_theme_stylebox_override("normal", big)
		var hover: StyleBoxFlat = big.duplicate()
		hover.bg_color = Color(0.6, 0.1, 0.14)
		awaken.add_theme_stylebox_override("hover", hover)
		awaken.pressed.connect(func() -> void:
			var said: String = run.awaken()
			if said != "":
				scene._log(said)
			stage.pillar()
			scene._refresh())
		_right.add_child(awaken)


## 능력치 줄 (Lv · HP · 공격 · 방어 2×2, 이름 StatusStats) + 경험치 막대 (ExpBar). 정보 · 격자 모드 같은 줄 (C-144).
## 깜빡임 (_flash): 장착 직후 · 레벨업 뒤 처음 열 때 바뀐 양을 초록 (+n) / 빨강 (−n). 경험치 줄 (HBox)을 돌려줌
func _stats_block(font_size: int) -> HBoxContainer:
	var data: UnitData = run.unit_view(unit_id)
	var level: int = int(run.levels.get(unit_id, 1))
	var stats := GridContainer.new()
	stats.name = "StatusStats"
	stats.columns = 2
	stats.add_theme_constant_override("h_separation", 28)
	stats.add_theme_constant_override("v_separation", 0)
	for entry: Array in [["Lv", level], ["HP", data.max_hp], ["공격", data.attack], ["방어", data.defense]]:
		var delta: int = int(_flash.get(entry[0], 0))
		var text: String = "%s %d" % [entry[0], entry[1]] + (" (%+d)" % delta if delta != 0 else "")
		_label_in(stats, text, font_size, (Color(0.5, 1.0, 0.5) if delta > 0 else Color(1.0, 0.45, 0.45)) if delta != 0 else Color.WHITE)
	_right.add_child(stats)
	var exp_row := HBoxContainer.new()
	var bar := ProgressBar.new()
	bar.name = "ExpBar"
	bar.max_value = run.exp_to_next(level)
	bar.value = int(run.exp.get(unit_id, 0))
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(240, 12)
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var fill := StyleBoxFlat.new()
	fill.bg_color = Color(0.75, 0.15, 0.2)
	bar.add_theme_stylebox_override("fill", fill)
	exp_row.add_child(bar)
	_label_in(exp_row, " 경험치 %d / %d" % [int(bar.value), int(bar.max_value)], 12, Color(1, 1, 1, 0.8))
	_right.add_child(exp_row)
	return exp_row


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


## ⓘ 자세히: 갈증 구간 · 박자 · 각성 단계 · 의심
func _info_tip() -> String:
	var data: UnitData = run.unit_view(unit_id)
	var lines: PackedStringArray = ["[b]%s[/b]" % data.display_name, "박자 %.1f초 (이 간격마다 행동)" % data.beat]
	if is_lord():
		var rules: BattleRules = load("res://data/battle/rules.tres")
		var shift: float = run.awakening_thirst_shift()
		lines.append("갈증: HP %d%% 이하 공격 +%d%% · %d%% 이하 +%d%%" % [roundi((rules.thirst_ratio_1 + shift) * 100), roundi(rules.thirst_bonus_1 * 100),
			roundi((rules.thirst_ratio_2 + shift) * 100), roundi(rules.thirst_bonus_2 * 100)])
		lines.append("영주 각성 %d/3%s" % [run.awakening, (" — " + " · ".join(RunState.AWAKEN_TEXT.slice(0, run.awakening))) if run.awakening > 0 else ""])
		lines.append("의심 %d" % scene._t.suspicion)
	else:
		var info: Dictionary = scene._t.companions.get(unit_id, {})
		lines.append("피로 %d" % int(info.get("fatigue", 0)))
	return "\n".join(lines)


# ── 오른쪽: 장비 격자 ─────────────────────────────────

func _fill_gear_grid(key: String) -> void:
	var list: Array[Dictionary] = []
	for g: Dictionary in run.gear:
		if RunState.slot_key(RunState.gear_data(g)) != key:
			continue
		if run.equip_block_reason(unit_id, g) == "무기군이 다름":
			continue
		list.append(g)
	_stats_block(GRID_STATS_FONT)  # 격자 위에도 능력치 줄 (C-144)
	_grid_head("%s 고르기" % SLOT_NAMES[key])
	var grid: GridContainer = _grid("GearGrid")
	for g: Dictionary in list:
		grid.add_child(_gear_cell(g, key))
	_pad_grid(grid, list.size())
	_label("가진 %s %d" % [SLOT_NAMES[key], list.size()], 12, Color(1, 1, 1, 0.6))
	_compare_box(key)


func _gear_cell(g: Dictionary, key: String) -> Button:
	var uid: int = int(g.uid)
	var cell := Button.new()
	cell.name = "Gear_%d" % uid
	cell.focus_mode = Control.FOCUS_NONE
	cell.custom_minimum_size = Vector2(CELL, CELL)
	cell.clip_text = true
	cell.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	cell.add_theme_font_size_override("font_size", 10)
	cell.text = RunState.gear_data(g).display_name
	var wearer: String = run.gear_wearer(uid)
	var worn_here: bool = wearer == unit_id
	var me: String = "gear:%d" % uid
	_cell_style(cell, _gear_color(g), GOLD if picked == me else (RED if worn_here else Color(1, 1, 1, 0.15)), 3 if picked == me or worn_here else 1)
	if RunState.gear_data(g).slot == EquipmentData.Slot.ACCESSORY:  # 장신구 공통 그림 (C-095)
		LootGrid.put_icon(cell, "", "accessory")
	_corner(cell, "+%d" % int(g.plus), Vector2(4, 2), Color.WHITE)
	if String(g.element) != "":
		_corner(cell, BattleTypes.element_name(BattleTypes.ELEMENT_IDS[g.element]), Vector2(CELL - 30, 2), Color(1.0, 0.7, 0.4))
	if worn_here:
		_corner(cell, "착용", Vector2(CELL - 30, CELL - 18), Color(1.0, 0.5, 0.5))
	elif wearer != "":
		var face := TextureRect.new()
		face.texture = PixelArt.unit(wearer)
		face.custom_minimum_size = Vector2(18, 18)
		face.size = Vector2(18, 18)
		face.position = Vector2(CELL - 22, CELL - 22)
		face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		face.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		face.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cell.add_child(face)
	var reason: String = run.equip_block_reason(unit_id, g)
	if reason != "":
		cell.modulate = Color(1, 1, 1, 0.4)
		cell.tooltip_text = "영주는 은 무기를 쥘 수 없다" if reason.begins_with("은 무기") else reason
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


## [장착] / [해제] · 더블클릭: 안 낀 것 = 장착 (다른 동료가 끼던 것도 가져옴), 낀 것 = 해제
func gear_act(uid: int, key: String) -> void:
	var g: Dictionary = run.gear_by_uid(uid)
	if g.is_empty() or run.equip_block_reason(unit_id, g) != "":
		return
	var before: UnitData = run.unit_view(unit_id)
	if run.gear_wearer(uid) == unit_id:
		run.unequip(unit_id, key)
	else:
		run.equip(unit_id, uid)
		stage.beam(key)
	var after: UnitData = run.unit_view(unit_id)
	_flash = {"HP": after.max_hp - before.max_hp, "공격": after.attack - before.attack, "방어": after.defense - before.defense}
	_flash_left = 1.2
	picked = "gear:%d" % uid
	scene._refresh()


func _compare_box(key: String) -> void:
	var box := VBoxContainer.new()
	box.name = "CompareBox"
	_right.add_child(box)
	if picked.begins_with("gear:"):
		_update_compare(key, int(picked.get_slice(":", 1)))


func _update_compare(key: String, uid: int) -> void:
	var box: VBoxContainer = _right.find_child("CompareBox", false, false)
	if box == null:
		return
	for child in box.get_children():
		box.remove_child(child)
		child.queue_free()
	var g: Dictionary = run.gear_by_uid(uid)
	if g.is_empty():
		return
	var data: EquipmentData = RunState.gear_data(g)
	var worn_here: bool = run.gear_wearer(uid) == unit_id
	_label_in(box, run.gear_name(g), 14, GOLD)
	var now: UnitData = run.unit_view(unit_id)
	var then: UnitData = run.preview_gear(unit_id, 0, key) if worn_here else run.preview_gear(unit_id, uid)
	var text := RichTextLabel.new()
	text.name = "CompareText"
	text.bbcode_enabled = true
	text.fit_content = true
	text.scroll_active = false
	var parts: PackedStringArray = []
	for entry: Array in [["공격", now.attack, then.attack], ["방어", now.defense, then.defense], ["HP", now.max_hp, then.max_hp]]:
		if entry[1] != entry[2]:
			var up: bool = entry[2] > entry[1]
			parts.append("%s %d → %d [color=%s](%+d)[/color]" % [entry[0], entry[1], entry[2], "#7fe07f" if up else "#ff7060", entry[2] - entry[1]])
	if data.slot == EquipmentData.Slot.ACCESSORY:
		parts.append(String(RunState.TRINKET_TEXT.get(data.option, "")))
	if String(g.element) != "":
		parts.append("속성: " + BattleTypes.element_name(BattleTypes.ELEMENT_IDS[g.element]))
	var wearer: String = run.gear_wearer(uid)
	if wearer != "" and wearer != unit_id and run.roster().has(wearer):
		parts.append("[color=#c8b88a]%s에게서 가져옴[/color]" % run.roster()[wearer].display_name)
	text.text = "\n".join(parts) if not parts.is_empty() else "능력치 변화 없음"
	box.add_child(text)
	if picked != "gear:%d" % uid:
		return
	var reason: String = run.equip_block_reason(unit_id, g)
	var act := Button.new()
	act.name = "GridAction"
	act.focus_mode = Control.FOCUS_NONE
	act.text = "해제" if worn_here else "장착"
	act.disabled = reason != ""
	act.pressed.connect(func() -> void: gear_act(uid, key))
	box.add_child(act)


# ── 오른쪽: 스킬 격자 ─────────────────────────────────

func _fill_skill_grid() -> void:
	_stats_block(GRID_STATS_FONT)  # 격자 위에도 능력치 줄 (C-144)
	_grid_head("배운 스킬" if is_lord() else "스킬 (보기만)")
	var grid: GridContainer = _grid("SkillGrid")
	var count: int = 0
	var offer: Dictionary = run.skill_offer
	if not offer.is_empty() and String(offer.unit_id) == unit_id and not run.slots_full(unit_id):
		var pick := Button.new()
		pick.name = "SkillOffer"
		pick.text = "새 스킬\n고르기 !"
		pick.focus_mode = Control.FOCUS_NONE
		pick.custom_minimum_size = Vector2(CELL, CELL)
		pick.add_theme_font_size_override("font_size", 11)
		_cell_style(pick, Color(0.4, 0.08, 0.1), GOLD, 2)
		pick.pressed.connect(func() -> void:
			picked = "offer"
			refresh())
		grid.add_child(pick)
		count += 1
	var equipped: Array = _circle_skills()
	var skills: Array = run.lord_known() if is_lord() else equipped
	for skill: SkillData in skills:
		var cell := Button.new()
		cell.name = "Skill_" + skill.id
		cell.focus_mode = Control.FOCUS_NONE
		cell.custom_minimum_size = Vector2(CELL, CELL)
		cell.clip_text = true
		cell.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		cell.add_theme_font_size_override("font_size", 11)
		cell.text = skill.display_name
		var on: bool = equipped.has(skill)
		var me: String = "skill:" + skill.id
		_cell_style(cell, Color(0.22, 0.08, 0.12) if on else Color(0.2, 0.12, 0.3), GOLD if picked == me else (RED if on else Color(1, 1, 1, 0.15)), 3 if picked == me or on else 1)
		if on:
			_corner(cell, "장착", Vector2(CELL - 30, CELL - 18), Color(1.0, 0.5, 0.5))
		var skill_id: String = skill.id
		cell.pressed.connect(func() -> void:
			picked = me
			if run.opening != null and unit_id == run.opening.bram_id():  # 서장 「브람의 기술」 (C-139)
				run.opening.note("skill")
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


## [장착] / [해제] · 더블클릭: 안 낀 스킬 → 누른 동그라미에 (찬 칸이면 바꿈), 낀 스킬 → 뺌
func skill_act(skill_id: String) -> void:
	if not is_lord():
		return
	if run.lord_equipped().has(skill_id):
		run.set_lord_equip(skill_id, false)
	else:
		run.place_lord_skill(skill_id, mini(skill_at, run.lord_equipped().size()))
	picked = "skill:" + skill_id
	scene._refresh()


func _skill_box() -> void:
	var box := VBoxContainer.new()
	box.name = "CompareBox"
	_right.add_child(box)
	if picked == "offer":
		_label_in(box, "둘 중 하나를 고르세요. 고른 건 바꿀 수 없어요.", 12, GOLD)
		for option_id: String in run.skill_offer.get("ids", []):
			var card: SkillData = RunState.load_card(option_id)
			var choose := Button.new()
			choose.name = "OfferPick_" + option_id
			choose.text = card.display_name if card != null else option_id
			choose.tooltip_text = card.description if card != null else ""
			choose.focus_mode = Control.FOCUS_NONE
			choose.pressed.connect(func() -> void:
				run.choose_skill(option_id)
				picked = ""
				scene._refresh())
			box.add_child(choose)
		return
	if not picked.begins_with("skill:"):
		if run.loadout_locked() and is_lord():
			_label_in(box, "밤 사냥 중에는 스킬을 바꿀 수 없어요.", 12, Color(1.0, 0.6, 0.6))
		return
	var skill_id: String = picked.get_slice(":", 1)
	var skill: SkillData = _known(skill_id)
	if skill == null:
		return
	_label_in(box, skill.display_name, 14, GOLD)
	var cost: String = " · HP %d%%" % skill.cost if skill.cost > 0 else ""
	_label_in(box, "무게 %d · 재사용 %.0f초%s" % [skill.weight, skill.cooldown_sec, cost], 12, Color(1, 1, 1, 0.75))
	_label_in(box, skill.description, 12, Color.WHITE)
	if not is_lord():
		return
	var on: bool = run.lord_equipped().has(skill_id)
	var act := Button.new()
	act.name = "GridAction"
	act.focus_mode = Control.FOCUS_NONE
	act.text = "해제" if on else "장착"
	act.disabled = run.loadout_locked() or (on and run.lord_equipped().size() <= 1)
	act.pressed.connect(func() -> void: skill_act(skill_id))
	box.add_child(act)


# ── 끌어 놓기 (영주 스킬, C-093) ──────────────────────

func skill_drag(skill_id: String) -> Variant:
	if not is_lord() or run.loadout_locked():
		return null
	var preview := Label.new()
	preview.text = _known(skill_id).display_name
	preview.add_theme_color_override("font_color", GOLD)
	set_drag_preview(preview)
	return {"skill": skill_id}


func circle_drag(at: int) -> Variant:
	var list: Array[String] = run.lord_equipped()
	if not is_lord() or run.loadout_locked() or at >= list.size():
		return null
	var preview := Label.new()
	preview.text = _known(list[at]).display_name
	preview.add_theme_color_override("font_color", GOLD)
	set_drag_preview(preview)
	return {"skill": list[at]}


func circle_can_drop(at: int, data: Variant) -> bool:
	return is_lord() and data is Dictionary and Dictionary(data).has("skill") and at < run.lord_equip_slots() and not run.loadout_locked()


## 동그라미에 놓기: 격자 스킬 → 그 칸 (차 있으면 바꿈), 다른 동그라미 스킬 → 두 칸 자리 바꿈
func circle_drop(at: int, data: Variant) -> void:
	if not circle_can_drop(at, data):
		return
	var list: Array[String] = run.lord_equipped()
	var skill_id: String = String(data.skill)
	run.place_lord_skill(skill_id, mini(at, list.size() - 1) if list.has(skill_id) else mini(at, list.size()))
	scene._refresh()


# ── 무대 만들기 ───────────────────────────────────────

func _build_stage() -> void:
	_diary = Button.new()
	_diary.name = "DiaryButton"
	_diary.focus_mode = Control.FOCUS_NONE
	_diary.position = Vector2(12, 12)
	_diary.pressed.connect(func() -> void:
		scene._lord_menu.close()
		scene._tabs.open("library"))
	stage.add_child(_diary)
	for key: String in SLOT_POS:
		var button := Button.new()
		button.name = "StageSlot_" + key
		button.focus_mode = Control.FOCUS_NONE
		button.position = SLOT_POS[key]
		button.size = Vector2(SLOT, SLOT)
		button.custom_minimum_size = Vector2(SLOT, SLOT)
		button.clip_text = true
		button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		button.pressed.connect(func() -> void: _open_mode(key))
		stage.add_child(button)
		var caption := Label.new()
		caption.text = SLOT_NAMES[key]
		caption.add_theme_font_size_override("font_size", 11)
		caption.add_theme_color_override("font_color", Color(1, 1, 1, 0.6))
		caption.position = SLOT_POS[key] + Vector2(0, SLOT + 2)
		caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
		stage.add_child(caption)
		slot_buttons[key] = button
	_circle_row = Control.new()
	_circle_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stage.add_child(_circle_row)
	for i in 5:
		var c := Button.new()
		c.name = "SkillCircle_%d" % i
		c.focus_mode = Control.FOCUS_NONE
		c.size = Vector2(CIRCLE, CIRCLE)
		c.custom_minimum_size = Vector2(CIRCLE, CIRCLE)
		c.clip_text = true
		var at: int = i
		c.pressed.connect(func() -> void: _open_mode("skill", at))
		c.set_drag_forwarding(func(_p: Vector2) -> Variant: return circle_drag(at),
			func(_p: Vector2, data: Variant) -> bool: return circle_can_drop(at, data),
			func(_p: Vector2, data: Variant) -> void: circle_drop(at, data))
		_circle_row.add_child(c)
		circles.append(c)
	_skill_count = Label.new()
	_skill_count.name = "SkillCount"
	_skill_count.add_theme_font_size_override("font_size", 12)
	_skill_count.add_theme_color_override("font_color", Color(1, 1, 1, 0.7))
	_skill_count.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stage.add_child(_skill_count)


func _layout_circles() -> void:
	var shown: Array[Button] = []
	for c in circles:
		if c.visible:
			shown.append(c)
	var gap: float = 10.0
	var width: float = shown.size() * CIRCLE + maxf(shown.size() - 1, 0) * gap
	for i in shown.size():
		shown[i].position = Vector2((STAGE_W - width) / 2.0 + i * (CIRCLE + gap), 372)
	_skill_count.position = Vector2(STAGE_W / 2.0 - 46, 424)


# ── 모양 도우미 ───────────────────────────────────────

func _grid_head(title: String) -> void:
	var head := HBoxContainer.new()
	_right.add_child(head)
	var label: Label = _label_in(head, title, 17, GOLD)
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var back_button := Button.new()
	back_button.name = "GridBack"
	back_button.text = "◀ 돌아가기"
	back_button.focus_mode = Control.FOCUS_NONE
	back_button.pressed.connect(back)
	head.add_child(back_button)


func _grid(grid_name: String) -> GridContainer:
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.custom_minimum_size = Vector2(0, GRID_ROWS * (CELL + 4) - 28)  # 위 능력치 줄 (C-144) 몫만큼 줄임: 셋째 줄은 반쯤 보이고 굴리면 나옴
	_right.add_child(scroll)
	var grid := GridContainer.new()
	grid.name = grid_name
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 4)
	grid.add_theme_constant_override("v_separation", 4)
	scroll.add_child(grid)
	return grid


## 빈 칸은 어두운 네모로 채움 (4×3 = 12칸)
func _pad_grid(grid: GridContainer, used: int) -> void:
	for i in maxi(GRID_ROWS * 4 - used, 0):
		var empty := Panel.new()
		empty.custom_minimum_size = Vector2(CELL, CELL)
		var style := StyleBoxFlat.new()
		style.bg_color = Color(0.04, 0.03, 0.05)
		style.set_corner_radius_all(4)
		empty.add_theme_stylebox_override("panel", style)
		grid.add_child(empty)


func _gear_color(g: Dictionary) -> Color:
	var data: EquipmentData = RunState.gear_data(g)
	if data.slot == EquipmentData.Slot.ACCESSORY:
		return Color(0.16, 0.13, 0.1) if data.source != "boss" else Color(0.32, 0.24, 0.08)
	return TIER_COLORS.get(data.tier, Color(0.25, 0.25, 0.28))


func _corner(cell: Control, text: String, at: Vector2, color: Color) -> void:
	var label := Label.new()
	label.text = text
	label.position = at
	label.add_theme_font_size_override("font_size", 10)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_outline_color", Color.BLACK)
	label.add_theme_constant_override("outline_size", 3)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cell.add_child(label)


static func _cell_style(button: Button, bg: Color, border: Color, width: int) -> void:
	for state: String in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
		var style := StyleBoxFlat.new()
		style.bg_color = bg.lightened(0.12) if state.begins_with("hover") else bg
		style.border_color = border
		style.set_border_width_all(width)
		style.set_corner_radius_all(4)
		style.set_content_margin_all(4)
		button.add_theme_stylebox_override(state, style)


static func _round_style(button: Button, bg: Color, border: Color, dashed: bool) -> void:
	for state: String in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
		var style := StyleBoxFlat.new()
		style.bg_color = bg.lightened(0.12) if state.begins_with("hover") else (Color(bg, 0.5) if state == "disabled" else bg)
		style.border_color = Color(border, 0.5) if dashed else border
		style.set_border_width_all(2)
		style.set_corner_radius_all(int(CIRCLE / 2.0))
		button.add_theme_stylebox_override(state, style)


func _short(text: String, keep: int = 6) -> String:
	return text if text.length() <= keep else text.substr(0, keep) + "…"


func _label(text: String, font_size: int, color: Color) -> Label:
	return _label_in(_right, text, font_size, color)


func _label_in(box: Container, text: String, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	if box is VBoxContainer:  # 가로 줄 · 격자 안에서 줄바꿈하면 폭 0으로 재어져 한 글자씩 세로로 늘어남
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	box.add_child(label)
	return label


## 왼쪽 무대 그림 (도형 단계): 어두운 고딕 방 · 커튼 · 촛불 · 핏빛 원형 문양 받침 (천천히 돎) · 큰 그림 (숨쉬기) · 장착 빛줄기 · 각성 기둥
class Stage extends Control:
	var screen: StatusScreen
	var _time: float = 0.0
	var _beam_left: float = 0.0
	var _beam_from: Vector2 = Vector2.ZERO
	var _pillar_left: float = 0.0

	func _ready() -> void:
		texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

	func opened() -> void:
		_time = 0.0

	func beam(key: String) -> void:
		_beam_from = StatusScreen.SLOT_POS[key] + Vector2(StatusScreen.SLOT, StatusScreen.SLOT) / 2.0
		_beam_left = 0.5

	func pillar() -> void:
		_pillar_left = 1.0

	func _gui_input(event: InputEvent) -> void:
		var click := event as InputEventMouseButton
		if click != null and click.pressed and _pillar_left > 0.0:
			_pillar_left = 0.0  # 클릭하면 넘김
			queue_redraw()

	func _process(delta: float) -> void:
		if not is_visible_in_tree():
			return
		_time += delta
		_beam_left = maxf(_beam_left - delta, 0.0)
		_pillar_left = maxf(_pillar_left - delta, 0.0)
		queue_redraw()

	func _draw() -> void:
		var w: float = size.x
		var h: float = size.y
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.09, 0.05, 0.08))
		draw_rect(Rect2(0, h * 0.62, w, h * 0.38), Color(0.12, 0.07, 0.09))  # 바닥
		for x: float in [0.0, w - 46.0]:  # 커튼
			draw_rect(Rect2(x, 0, 46, h * 0.7), Color(0.32, 0.04, 0.08))
			for k in 3:
				draw_line(Vector2(x + 10 + k * 12, 0), Vector2(x + 10 + k * 12, h * 0.7), Color(0.2, 0.02, 0.05), 2.0)
		draw_rect(Rect2(w / 2.0 - 70, 30, 140, 110), Color(0.06, 0.06, 0.14))  # 높은 창 (밤하늘)
		draw_circle(Vector2(w / 2.0 + 34, 58), 12, Color(0.85, 0.85, 0.75, 0.8))
		for x: float in [70.0, w - 70.0]:  # 촛불
			var flick: float = sin(_time * 9.0 + x) * 1.5
			draw_rect(Rect2(x - 4, 250, 8, 30), Color(0.85, 0.8, 0.7))
			draw_circle(Vector2(x, 244 + flick * 0.3), 4.0 + flick * 0.3, Color(1.0, 0.75, 0.3, 0.95))
			draw_circle(Vector2(x, 244), 16.0, Color(1.0, 0.6, 0.2, 0.08))
		var center := Vector2(w / 2.0, 318)
		_ellipse(center, 120, 30, Color(0.35, 0.02, 0.06, 0.9))  # 받침
		_ellipse(center, 100, 24, Color(0.55, 0.05, 0.1, 0.9))
		for i in 12:  # 문양 (천천히 돎)
			var a: float = _time * 0.4 + i * TAU / 12.0
			var p := center + Vector2(cos(a) * 88, sin(a) * 20)
			draw_circle(p, 3.0, Color(1.0, 0.3, 0.3, 0.8))
		_ellipse_line(center, 108, 26, Color(1.0, 0.35, 0.35, 0.7))
		var tex: Texture2D = PixelArt.unit(screen.unit_id)
		var bob: float = round(sin(_time * 2.0))  # 숨쉬기 1픽셀
		if tex != null:
			var s: float = 160.0 / maxf(tex.get_height(), 1.0)
			var tsize: Vector2 = tex.get_size() * s
			draw_texture_rect(tex, Rect2(center.x - tsize.x / 2.0, center.y - tsize.y + 6 + bob, tsize.x, tsize.y), false)
		else:
			draw_circle(center + Vector2(0, -80 + bob), 60, Color(0.45, 0.2, 0.6))
		if _beam_left > 0.0:  # 장착 빛줄기
			var a2: float = _beam_left / 0.5
			draw_line(_beam_from, center, Color(1.0, 0.15, 0.2, a2), 6.0 * a2)
		if _pillar_left > 0.0:  # 각성 기둥
			var a3: float = minf(_pillar_left, 0.5) * 2.0
			draw_rect(Rect2(center.x - 50, 0, 100, center.y), Color(0.9, 0.05, 0.1, 0.45 * a3))
			draw_rect(Rect2(center.x - 18, 0, 36, center.y), Color(1.0, 0.5, 0.5, 0.6 * a3))

	func _ellipse(c: Vector2, rx: float, ry: float, color: Color) -> void:
		var pts := PackedVector2Array()
		for i in 32:
			var a: float = i * TAU / 32.0
			pts.append(c + Vector2(cos(a) * rx, sin(a) * ry))
		draw_colored_polygon(pts, color)

	func _ellipse_line(c: Vector2, rx: float, ry: float, color: Color) -> void:
		var pts := PackedVector2Array()
		for i in 33:
			var a: float = i * TAU / 32.0
			pts.append(c + Vector2(cos(a) * rx, sin(a) * ry))
		draw_polyline(pts, color, 2.0)
