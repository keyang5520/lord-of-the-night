class_name StatusScreen
extends PanelContainer
## 상태창 (C-093, screens.md 영주 메뉴): 가로 16:9 큰 창. 왼쪽 = 무대 (고딕 방 · 큰 그림 · 핏빛 받침 · 양옆 장비 칸 · 받침 아래 스킬 칸 · [일기 !]),
## 오른쪽 = 분홍 머리 띠 (이름 · ✕) + 정보 (혈통 · 칭호 · 능력치 네 칸 · 경험치 · 자세히 · [영주 각성]) — 장비 칸 · 스킬 칸을 누르면 오른쪽이 격자로 바뀜 (C-221).
## 웹으로 치면 게임 「영웅 화면」 모달: 왼쪽 미리 보기 캔버스 + 오른쪽 상세 패널이 탭 없이 바뀌는 구조.
## 영주 · 동료 같은 모양 (동료는 각성 버튼 없음, 스킬은 보기만). 시계는 안 멈춤.

const SIZE: Vector2 = Vector2(880, 495)
const STAGE_W: float = 430.0
const SLOT: float = 76.0
## 스킬 칸 (이름이 두 줄로 다 보이는 너비)
const CIRCLE: Vector2 = Vector2(76, 48)
const CELL: Vector2 = Vector2(94, 72)
## 글 크기 (C-221, 일지 창과 같은 규칙): 큰 제목 · 줄 제목 · 본문 · 꼬리표. 13 아래로 줄이지 않음
const BIG: int = 18
const ROW: int = 15
const BODY: int = 14
const TAG: int = 13
## 오른쪽 상자 안 글 너비
const BOX_W: float = 380.0
const GRID_ROWS: int = 3
## 장비 칸에 붙는 낀 사람 모습의 가장 긴 변 (C-345). 이보다 작은 도트는 원래 크기 그대로
const FACE_MAX: float = 32.0
static var _trims: Dictionary = {}
const SLOT_NAMES: Dictionary = {"weapon": "무기", "armor": "방어구", "accessory": "장신구"}
## 무대 장비 칸 자리 (무대 안 왼쪽 위 모서리): 무기는 왼쪽, 방어구 · 장신구는 오른쪽
const SLOT_POS: Dictionary = {"weapon": Vector2(24, 128), "armor": Vector2(330, 66), "accessory": Vector2(330, 178)}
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
var _circle_row: Control
var _skill_count: Label
var _diary: Button
var _right: VBoxContainer
## 머리 띠 안 (이름 또는 「무기 고르기」 + 돌아가기). ✕는 늘 오른쪽 끝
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
	add_theme_stylebox_override("panel", CozyTheme.window(10.0))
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
	right_scroll.add_theme_constant_override("separation", 8)
	row.add_child(right_scroll)
	var band := PanelContainer.new()
	band.add_theme_stylebox_override("panel", CozyTheme.head_band())
	right_scroll.add_child(band)
	var band_row := HBoxContainer.new()
	band.add_child(band_row)
	_head = HBoxContainer.new()
	_head.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_head.add_theme_constant_override("separation", 8)
	band_row.add_child(_head)
	var close := Button.new()
	close.name = "StatusClose"
	close.text = "✕"
	close.focus_mode = Control.FOCUS_NONE
	close.custom_minimum_size = Vector2(30, 0)
	close.pressed.connect(func() -> void: scene.lord_menu.close())
	band_row.add_child(close)
	_right = VBoxContainer.new()
	_right.name = "StatusRight"
	_right.custom_minimum_size = Vector2(BOX_W, 0)
	_right.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_right.add_theme_constant_override("separation", 8)
	right_scroll.add_child(_right)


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
	run = scene.the_run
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


func _refresh_stage() -> void:
	for key: String in slot_buttons:
		var button: Button = slot_buttons[key]
		var caption: Label = stage.get_node("SlotCaption_" + key)
		var own: bool = _own_slot(key)
		button.visible = not own or not is_lord()
		caption.visible = button.visible
		caption.text = "전용" if own else SLOT_NAMES[key]
		button.icon = null
		if own:
			var item: ExclusiveData = run.gear_rack.exclusive_of(unit_id)
			button.text = "+" if item == null else item.display_name
			button.icon = item.icon() if item != null else null
			button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
			button.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
			button.add_theme_font_size_override("font_size", 24 if item == null else TAG)
			_cell_style(button, CozyTheme.LILAC if item != null else EMPTY_BG, RED if mode == key else Color(GOLD, 0.6), 3 if mode == key else 2)
			button.tooltip_text = item.effect if item != null else ""
			continue
		var now: Dictionary = run.gear_rack.equipped_gear(unit_id, key)
		button.text = "+" if now.is_empty() else run.gear_rack.gear_name(now)
		button.add_theme_font_size_override("font_size", 24 if now.is_empty() else TAG)
		_cell_style(button, _gear_color(now) if not now.is_empty() else EMPTY_BG, RED if mode == key else Color(GOLD, 0.6), 3 if mode == key else 2)
		button.tooltip_text = ""
	var view_skills: Array = _circle_skills()
	var slots: int = _circle_slots()
	for i in circles.size():
		var c: Button = circles[i]
		c.visible = i < maxi(slots, _locked_circle_index() + 1)
		var locked: bool = i >= slots
		var skill: SkillData = view_skills[i] if i < view_skills.size() else null
		c.text = "🔒" if locked else (skill.display_name if skill != null else "+")
		c.disabled = locked
		c.add_theme_font_size_override("font_size", TAG if skill != null else 20)
		var fixed: bool = not is_lord() and skill != null and i < _base_skill_count()
		_round_style(c, CozyTheme.PINK if skill != null else EMPTY_BG, RED if mode == "skill" and skill_at == i else (CozyTheme.INK3 if fixed else Color(GOLD, 0.6)), skill == null and not locked)
	_skill_count.text = "장착 스킬 %d / %d" % [view_skills.size(), slots]
	_diary.visible = is_lord()
	_diary.text = "일기%s" % (" !" if scene.terr.life.unread else "")
	_layout_circles()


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
	var title: Label = _label_in(_head, " " + data.display_name, BIG, Color.WHITE)
	title.name = "StatusName"
	title.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	if is_lord():
		_tag(_head, "밤의 영애", CozyTheme.PAPER)  # 칭호 (동료는 직업이 대신)
		_tag(_head, "◆ 피의 권능", CozyTheme.PAPER)
	else:
		_tag(_head, String(JOB_NAMES.get(data.job, data.job)), CozyTheme.PAPER)
	_stats_block(true)
	var details: VBoxContainer = _card("자세히")
	details.get_parent().name = "StatusDetails"
	for entry: Array in _details():
		var line := HBoxContainer.new()
		line.add_theme_constant_override("separation", 10)
		details.add_child(line)
		var key: Label = _label_in(line, String(entry[0]), BODY, Color(1, 1, 1, 0.7))
		key.custom_minimum_size = Vector2(64, 0)
		key.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		var words := VBoxContainer.new()  # 세로 칸 안이라야 줄바꿈이 제 너비로
		words.custom_minimum_size = Vector2(BOX_W - 74.0, 0)
		words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		line.add_child(words)
		_label_in(words, String(entry[1]), BODY, Color.WHITE)
	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_right.add_child(spacer)
	if not is_lord() and run.blood_heal_cost(unit_id) > 0:  # 피로 치료하기 (C-306)
		_right.add_child(heal_button(run, unit_id, func() -> void: scene.refresh()))
	if not is_lord():  # 「◂ 목록으로」: 온 곳으로 — 카드 창 (C-275) 또는 사람 큰 창의 같은 탭 · 같은 사람 (C-238)
		var back := Button.new()
		back.name = "BackToPeople"
		back.text = "◂ 목록으로"
		back.focus_mode = Control.FOCUS_NONE
		back.custom_minimum_size = Vector2(0, 40)
		back.add_theme_font_size_override("font_size", ROW)
		var who: String = unit_id
		back.pressed.connect(func() -> void:
			if from_cards:
				scene.lord_menu.back_to_cards()
				return
			scene.open_people("hunter" if not scene.the_run.hunter(who).is_empty() else "sup", who))
		_right.add_child(back)
	if is_lord():
		var awaken := Button.new()
		awaken.name = "AwakenBig"
		awaken.focus_mode = Control.FOCUS_NONE
		awaken.custom_minimum_size = Vector2(0, 52)
		awaken.add_theme_font_size_override("font_size", 18)
		var cost: int = run.awaken_cost()
		var reason: String = run.awaken_block_reason()
		awaken.text = "각성 완료" if cost == 0 else "영주 각성 %d/%d · 피의 제단으로" % [run.awakening + 1, RunState.awaken_top(run)]  # 각성은 지하실에서 (C-201)
		awaken.disabled = cost == 0 or run.territory == null or run.territory.research.facility_level("altar") == 0
		var next_text: String = RunState.AWAKEN_TEXT[run.awakening] if run.awakening < RunState.AWAKEN_TEXT.size() else ""
		scene.tip_on(awaken, "awaken_big", func() -> String: return next_text + (" · 피 %d" % cost if cost > 0 else "") + ("\n[color=#ff7060]%s[/color]" % reason if reason != "" and cost > 0 else ""))
		var big := StyleBoxFlat.new()
		big.bg_color = CozyTheme.PINK
		big.border_color = CozyTheme.ROSE
		big.set_border_width_all(2)
		big.set_corner_radius_all(10)
		awaken.add_theme_stylebox_override("normal", big)
		var hover: StyleBoxFlat = big.duplicate()
		hover.bg_color = CozyTheme.PINK.lightened(0.4)
		awaken.add_theme_stylebox_override("hover", hover)
		if cost > 0:  # 왜 못 누르는지 · 다음 효과를 단추 위에도 (마우스를 안 올려도 보이게)
			var next: Label = _label("다음 각성: %s · 피 %d" % [next_text, cost], BODY, Color(1, 1, 1, 0.7))
			next.name = "AwakenNext"
			next.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		awaken.pressed.connect(func() -> void:
			scene.lord_menu.close()
			TownWindows.open_altar(scene))
		_right.add_child(awaken)


## 능력치 네 칸 (Lv · HP · 공격 · 방어, 이름 StatusStats) + 경험치 막대 (ExpBar). 정보 모드 = 큰 칸 2×2, 격자 모드 = 낮은 한 줄 (C-144).
## 깜빡임 (_flash): 장착 직후 · 레벨업 뒤 처음 열 때 바뀐 양을 초록 (+n) / 빨강 (−n)
func _stats_block(large: bool) -> void:
	var data: UnitData = run.unit_view(unit_id)
	var level: int = int(run.levels.get(unit_id, 1))
	var stats := GridContainer.new()
	stats.name = "StatusStats"
	stats.columns = 2 if large else 4
	stats.add_theme_constant_override("h_separation", 6)
	stats.add_theme_constant_override("v_separation", 6)
	_right.add_child(stats)
	for entry: Array in [["Lv", level, CozyTheme.LEMON], ["HP", data.max_hp, CozyTheme.PINK], ["공격", data.attack, CozyTheme.PEACH], ["방어", data.defense, CozyTheme.SKY]]:
		var tile := PanelContainer.new()
		tile.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tile.add_theme_stylebox_override("panel", CozyTheme.tile(entry[2], CozyTheme.edge(entry[2]), 10.0 if large else 5.0))
		stats.add_child(tile)
		var line := HBoxContainer.new()
		line.alignment = BoxContainer.ALIGNMENT_BEGIN if large else BoxContainer.ALIGNMENT_CENTER
		line.add_theme_constant_override("separation", 10 if large else 4)
		tile.add_child(line)
		var caption: Label = _label_in(line, String(entry[0]), ROW if large else TAG, Color(1, 1, 1, 0.7))
		caption.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		if large:
			caption.custom_minimum_size = Vector2(36, 0)
		_label_in(line, str(entry[1]), 22 if large else ROW, Color.WHITE)
		var delta: int = int(_flash.get(entry[0], 0))
		if delta != 0:
			var change: Label = _label_in(line, "(%+d)" % delta, ROW if large else TAG, Color(0.5, 1.0, 0.5) if delta > 0 else Color(1.0, 0.45, 0.45))
			change.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var exp_row := HBoxContainer.new()
	exp_row.add_theme_constant_override("separation", 8)
	_right.add_child(exp_row)
	_label_in(exp_row, "경험치", BODY if large else TAG, Color(1, 1, 1, 0.7))
	var bar := ProgressBar.new()
	bar.name = "ExpBar"
	bar.max_value = run.exp_to_next(level)
	bar.value = int(run.exp.get(unit_id, 0))
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(0, 12)
	bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	CozyTheme.style_bar(bar, CozyTheme.ROSE)
	exp_row.add_child(bar)
	_label_in(exp_row, "%d / %d" % [int(bar.value), int(bar.max_value)], BODY if large else TAG, Color.WHITE)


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


## 「자세히」 상자 줄 [이름, 값]: 박자 · 본모습 게이지 · 각성 단계 · 의심 / 동료는 박자 · 피로 / 관리인은 박자
func _details() -> Array[Array]:
	var data: UnitData = run.unit_view(unit_id)
	var lines: Array[Array] = [["박자", "%.1f초마다 행동" % data.beat]]
	if is_lord():
		var dark: DarkRules = load("res://data/battle/dark_rules.tres")
		lines.append(["본모습", "갈증 게이지 %d이 차면 6번 키" % roundi(dark.thirst_full * (1.0 - run.awakening_thirst_ease()))])
		lines.append(["영주 각성", "%d / %d%s" % [run.awakening, RunState.awaken_top(run), (" · " + " · ".join(RunState.AWAKEN_TEXT.slice(0, run.awakening))) if run.awakening > 0 else ""]])
		lines.append(["의심", str(scene.terr.suspicion)])
	elif not scene.terr.companions.has(unit_id):  # 관리인은 피로가 없음
		lines.append(["피로", str(int(run.fatigue.get(unit_id, 0)))])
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
	art.custom_minimum_size = Vector2(64, 64)
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	art.modulate = Color.WHITE if run.gear_rack.exclusive_made(data.owner) else Color(0.35, 0.35, 0.4)
	row.add_child(art)
	var words := VBoxContainer.new()
	words.custom_minimum_size = Vector2(BOX_W - 94.0, 0)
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
	_label_in(words, state, TAG, Color(1, 1, 1, 0.7))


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
	var grid: GridContainer = _grid("GearGrid")
	for g: Dictionary in list:
		grid.add_child(_gear_cell(g, key))
	_pad_grid(grid, list.size())
	_compare_box(key)


func _gear_cell(g: Dictionary, key: String) -> Button:
	var uid: int = int(g.uid)
	var cell := Button.new()
	cell.name = "Gear_%d" % uid
	cell.focus_mode = Control.FOCUS_NONE
	cell.custom_minimum_size = CELL
	cell.clip_text = true
	cell.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	cell.add_theme_font_size_override("font_size", TAG)
	cell.text = GearRack.gear_data(g).display_name
	var wearer: String = run.gear_rack.gear_wearer(uid)
	var worn_here: bool = wearer == unit_id
	var me: String = "gear:%d" % uid
	_cell_style(cell, _gear_color(g), GOLD if picked == me else (RED if worn_here else CozyTheme.FADED), 3 if picked == me or worn_here else 1)
	if GearRack.gear_data(g).slot == EquipmentData.Slot.ACCESSORY:  # 장신구 공통 그림 (C-095)
		LootGrid.put_icon(cell, "", "accessory", 24)
		cell.icon_alignment = HORIZONTAL_ALIGNMENT_RIGHT  # 왼쪽 위 「+n 착용」과 안 겹치게
	_corner(cell, "+%d%s" % [int(g.plus), " 착용" if worn_here else ""], Vector2(5, 1), Color(1.0, 0.5, 0.5) if worn_here else Color.WHITE)
	if String(g.element) != "":
		_corner(cell, BattleTypes.element_name(BattleTypes.ELEMENT_IDS[g.element]), Vector2(CELL.x - 32, 1), Color(1.0, 0.7, 0.4))
	if wearer != "":  # 낀 사람의 작은 모습: 지금 보는 사람 · 다른 사람 모두 (C-345)
		_wearer_face(cell, wearer)
	var reason: String = run.gear_rack.equip_block_reason(unit_id, g)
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
	face.position = (CELL - box - Vector2(3, 3)).floor()
	face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cell.add_child(face)
	# 이름은 왼쪽으로 붙여 모습과 안 겹치게. 장신구는 오른쪽 아이콘이 이미 자리를 비움
	cell.alignment = HORIZONTAL_ALIGNMENT_LEFT
	if cell.icon == null:
		for state: String in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
			(cell.get_theme_stylebox(state) as StyleBoxFlat).content_margin_right = box.x + 5.0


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
	_pick_box("장비를 누르면 바뀌는 능력치가 보여요.")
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
	text.custom_minimum_size = Vector2(BOX_W, 0)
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
	_grid_head("배운 스킬" if is_lord() else "스킬", "" if is_lord() else "보기만")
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
		cell.clip_text = true
		cell.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		cell.add_theme_font_size_override("font_size", BODY)
		cell.text = skill.display_name
		var on: bool = equipped.has(skill)
		var me: String = "skill:" + skill.id
		_cell_style(cell, CozyTheme.PINK if on else CozyTheme.LILAC, GOLD if picked == me else (RED if on else CozyTheme.FADED), 3 if picked == me or on else 1)
		if on:
			_corner(cell, "장착", Vector2(5, 1), Color(1.0, 0.5, 0.5))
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
	var box: VBoxContainer = _pick_box("스킬을 누르면 효과가 보여요.")
	if picked == "offer":
		_label_in(box, "하나를 고르세요. 고른 건 바꿀 수 없어요.", BODY, GOLD)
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
			_label_in(box, "밤 사냥 중에는 스킬을 바꿀 수 없어요.", BODY, Color(1.0, 0.6, 0.6))
		return
	var skill_id: String = picked.get_slice(":", 1)
	var skill: SkillData = _known(skill_id)
	if skill == null:
		return
	_label_in(box, skill.display_name, ROW, Color.WHITE)
	var cost: String = " · " + skill.cost_label() if skill.cost_label() != "" else ""
	var weight: String = "" if skill.cost_type == BattleTypes.Cost.CARRIED_BLOOD else "무게 %d · " % skill.weight  # 새 전투 영주 스킬 (C-203)은 무게가 없음
	_label_in(box, "%s재사용 %.0f초%s" % [weight, skill.cooldown_sec, cost], TAG, Color(1, 1, 1, 0.7))
	_label_in(box, _plain_text(skill.description), BODY, Color.WHITE)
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
	_diary = Button.new()
	_diary.name = "DiaryButton"
	_diary.focus_mode = Control.FOCUS_NONE
	_diary.position = Vector2(10, 10)
	_diary.add_theme_font_size_override("font_size", BODY)
	_diary.pressed.connect(func() -> void:
		scene.lord_menu.close()
		scene.tabs.open("library"))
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
		caption.name = "SlotCaption_" + key
		caption.text = SLOT_NAMES[key]
		caption.add_theme_font_size_override("font_size", TAG)
		caption.add_theme_color_override("font_color", CozyTheme.INK)
		caption.add_theme_stylebox_override("normal", CozyTheme.tile(CozyTheme.PAPER, CozyTheme.HONEY, 3.0))
		caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		caption.position = SLOT_POS[key] + Vector2(6, SLOT - 4)
		caption.size = Vector2(SLOT - 12, 0)
		caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
		stage.add_child(caption)
		slot_buttons[key] = button
	var tray := Panel.new()  # 스킬 칸 받침: 밝은 종이 (글이 바닥 색에 묻히지 않게)
	tray.name = "SkillTray"
	tray.position = Vector2(6, 376)
	tray.size = Vector2(STAGE_W - 12, 93)
	tray.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tray.add_theme_stylebox_override("panel", CozyTheme.tile(CozyTheme.PAPER, CozyTheme.HONEY))
	stage.add_child(tray)
	_circle_row = Control.new()
	_circle_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stage.add_child(_circle_row)
	for i in 5:
		var c := Button.new()
		c.name = "SkillCircle_%d" % i
		c.focus_mode = Control.FOCUS_NONE
		c.size = CIRCLE
		c.custom_minimum_size = CIRCLE
		c.clip_text = true
		c.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		var at: int = i
		c.pressed.connect(func() -> void: _open_mode("skill", at))
		c.set_drag_forwarding(func(_p: Vector2) -> Variant: return circle_drag(at),
			func(_p: Vector2, data: Variant) -> bool: return circle_can_drop(at, data),
			func(_p: Vector2, data: Variant) -> void: circle_drop(at, data))
		_circle_row.add_child(c)
		circles.append(c)
	_skill_count = Label.new()
	_skill_count.name = "SkillCount"
	_skill_count.add_theme_font_size_override("font_size", BODY)
	_skill_count.add_theme_color_override("font_color", CozyTheme.INK)
	_skill_count.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stage.add_child(_skill_count)


func _layout_circles() -> void:
	var shown: Array[Button] = []
	for c in circles:
		if c.visible:
			shown.append(c)
	var gap: float = 5.0
	var width: float = shown.size() * CIRCLE.x + maxf(shown.size() - 1, 0) * gap
	for i in shown.size():
		shown[i].position = Vector2((STAGE_W - width) / 2.0 + i * (CIRCLE.x + gap), 410)
	_skill_count.position = Vector2(18, 383)


# ── 모양 도우미 ───────────────────────────────────────

func _grid_head(title: String, note: String = "") -> void:
	var label: Label = _label_in(_head, " " + title, BIG, Color.WHITE)
	label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	if note != "":
		_tag(_head, note, CozyTheme.PAPER)
	var gap := Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_head.add_child(gap)
	var back_button := Button.new()
	back_button.name = "GridBack"
	back_button.text = "◀ 돌아가기"
	back_button.focus_mode = Control.FOCUS_NONE
	back_button.add_theme_font_size_override("font_size", BODY)
	back_button.pressed.connect(back)
	_head.add_child(back_button)


## 머리 띠 안 작은 꼬리표
func _tag(row: Container, text: String, bg: Color) -> void:
	var chip := PanelContainer.new()
	chip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	chip.add_theme_stylebox_override("panel", CozyTheme.tile(bg, CozyTheme.edge(CozyTheme.PINK), 3.0))
	row.add_child(chip)
	_label_in(chip, " %s " % text, TAG, Color.WHITE)


## 제목이 있는 상자를 오른쪽에 넣고 안쪽 세로 칸을 돌려줌
func _card(title: String = "") -> VBoxContainer:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", CozyTheme.tile(CozyTheme.PAPER.lightened(0.35), CozyTheme.LINE, 10.0))
	_right.add_child(panel)
	var inside := VBoxContainer.new()
	inside.custom_minimum_size = Vector2(BOX_W, 0)
	inside.add_theme_constant_override("separation", 5)
	panel.add_child(inside)
	if title != "":
		_label_in(inside, title, ROW, Color.WHITE)
	return inside


## 격자 아래 고른 것 상자 (이름 CompareBox): 고르면 노란 칸, 아직이면 안내 한 줄
func _pick_box(hint: String) -> VBoxContainer:
	var box: VBoxContainer = _card()
	box.name = "CompareBox"
	(box.get_parent() as Control).custom_minimum_size = Vector2(0, 96)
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
	var act := Button.new()
	act.name = "GridAction"
	act.focus_mode = Control.FOCUS_NONE
	act.text = text
	act.custom_minimum_size = Vector2(0, 32)
	act.add_theme_font_size_override("font_size", ROW)
	return act


## 스킬 설명에서 만드는 사람용 메모 「(C-203 3-1, …)」를 뺀 글
static func _plain_text(text: String) -> String:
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


static func _round_style(button: Button, bg: Color, border: Color, dashed: bool) -> void:
	for state: String in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
		var style := StyleBoxFlat.new()
		style.bg_color = bg.lightened(0.4) if state.begins_with("hover") else (Color(bg, 0.5) if state == "disabled" else bg)
		style.border_color = Color(border, 0.5) if dashed else border
		style.set_border_width_all(2)
		style.set_corner_radius_all(10)
		style.set_content_margin_all(3)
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


## 왼쪽 무대 그림 (도형 단계): 밝은 방 · 분홍 커튼 · 낮 하늘 창 · 촛불 · 원형 문양 받침 (천천히 돎) · 큰 그림 (숨쉬기) · 장착 빛줄기
class Stage extends Control:
	var screen: StatusScreen
	var _time: float = 0.0
	var _beam_left: float = 0.0
	var _beam_from: Vector2 = Vector2.ZERO

	func _ready() -> void:
		texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

	func opened() -> void:
		_time = 0.0

	func beam(key: String) -> void:
		_beam_from = StatusScreen.SLOT_POS[key] + Vector2(StatusScreen.SLOT, StatusScreen.SLOT) / 2.0
		_beam_left = 0.5

	func _process(delta: float) -> void:
		if not is_visible_in_tree():
			return
		texture_filter = PortraitArt.filter_for(screen.portrait(screen.unit_id))  # 큰 모습: 그린 초상 (C-232)은 부드럽게 줄임, 도트는 또렷하게
		_time += delta
		_beam_left = maxf(_beam_left - delta, 0.0)
		queue_redraw()

	func _draw() -> void:
		var w: float = size.x
		var h: float = size.y
		draw_rect(Rect2(Vector2.ZERO, size), Color("ffe9c9"))
		draw_rect(Rect2(0, h * 0.62, w, h * 0.38), Color("e6bb84"))  # 바닥
		for x: float in [0.0, w - 46.0]:  # 커튼
			draw_rect(Rect2(x, 0, 46, h * 0.7), Color("f3a3ab"))
			for k in 3:
				draw_line(Vector2(x + 10 + k * 12, 0), Vector2(x + 10 + k * 12, h * 0.7), Color("d97f8b"), 2.0)
		draw_rect(Rect2(w / 2.0 - 70, 30, 140, 110), Color("bfe3f7"))  # 높은 창 (낮 하늘)
		draw_rect(Rect2(w / 2.0 - 70, 30, 140, 110), CozyTheme.WOOD, false, 4.0)
		draw_line(Vector2(w / 2.0, 30), Vector2(w / 2.0, 140), CozyTheme.WOOD, 3.0)
		draw_circle(Vector2(w / 2.0 + 34, 58), 12, Color("fff0a8"))
		for x: float in [122.0, w - 122.0]:  # 촛불 (창 양옆)
			var flick: float = sin(_time * 9.0 + x) * 1.5
			draw_rect(Rect2(x - 4, 96, 8, 30), Color("fffaf0"))
			draw_circle(Vector2(x, 90 + flick * 0.3), 4.0 + flick * 0.3, Color(1.0, 0.75, 0.3, 0.95))
			draw_circle(Vector2(x, 90), 16.0, Color(1.0, 0.75, 0.3, 0.25))
		var center := Vector2(w / 2.0, 322)
		_ellipse(center, 120, 30, Color("c98a55"))  # 받침
		_ellipse(center, 100, 24, Color("ffd3d6"))
		for i in 12:  # 문양 (천천히 돎)
			var a: float = _time * 0.4 + i * TAU / 12.0
			var p := center + Vector2(cos(a) * 88, sin(a) * 20)
			draw_circle(p, 3.0, Color(CozyTheme.ROSE, 0.8))
		_ellipse_line(center, 108, 26, Color(CozyTheme.ROSE, 0.6))
		var tex: Texture2D = screen.portrait(screen.unit_id)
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
