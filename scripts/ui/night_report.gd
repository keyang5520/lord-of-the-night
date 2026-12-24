class_name NightReport
extends RefCounted
## 전투 결과 창 · 귀환 화면이 같이 쓰는 모양 (C-267): 큰 제목 한 줄, 전리품 그림 칸, 색으로 나눈 알림 줄, 파티 얼굴과 경험치.
## 웹으로 치면 두 화면이 같이 쓰는 작은 컴포넌트 모음. 규칙은 없고 모양만 만든다.

const LORD_FACE: String = "res://assets/portraits/mirabel_smug.png"
## 알림 줄에 이 말이 있으면 나쁜 소식 (붉은 글) · 반가운 소식 (은빛 글)
const BAD_WORDS: PackedStringArray = ["부상", "의심 +", "달아났다", "쫓겨", "물러났다", "부쉈다", "쓰러졌다", "잃"]
const GOOD_WORDS: PackedStringArray = ["새 스킬", "뒤탈 없는", "레벨 업", "얻었", "모두 막았다"]
const FACE: float = 44.0


## 가운데 제목 + 양옆으로 옅어지는 가는 줄
static func title_row(text: String, color: Color, size: int = 26) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	row.add_child(_rule(color, true))
	var label := Label.new()
	label.name = "ResultTitle"
	label.text = text
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	row.add_child(label)
	row.add_child(_rule(color, false))
	return row


static func _rule(color: Color, to_right: bool) -> TextureRect:
	var fade := Gradient.new()
	fade.colors = PackedColorArray([Color(color, 0.0), Color(color, 0.7)] if to_right else [Color(color, 0.7), Color(color, 0.0)])
	var tex := GradientTexture2D.new()
	tex.gradient = fade
	tex.width = 128
	tex.height = 2
	var line := TextureRect.new()
	line.texture = tex
	line.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	line.custom_minimum_size = Vector2(40, 2)
	line.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return line


## 알림 줄 묶음: 나쁜 소식은 붉게, 반가운 소식은 은빛, 나머지는 옅게
static func notes(lines: PackedStringArray, width: float) -> VBoxContainer:
	var box := VBoxContainer.new()
	box.name = "ResultLines"
	box.add_theme_constant_override("separation", 3)
	for text: String in "\n".join(lines).split("\n", false):
		var label := Label.new()
		label.text = text.strip_edges()
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.custom_minimum_size = Vector2(width, 0)
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.add_theme_font_size_override("font_size", 13)
		label.add_theme_color_override("font_color", _note_color(text))
		box.add_child(label)
	return box


static func _note_color(text: String) -> Color:
	for word: String in BAD_WORDS:
		if text.contains(word):
			return MoonTheme.BLOOD_HI
	for word: String in GOOD_WORDS:
		if text.contains(word):
			return MoonTheme.SILVER_HI
	return MoonTheme.INK2


## 전투 하나의 전리품 칸 (피 · 금화 · 물건). 얻은 게 없으면 null
static func battle_loot(logic: BattleOutcome) -> Control:
	var entries: Array[Dictionary] = [
		{"id": "blood", "count": logic.get_blood_to_storage()}, {"id": "gold", "count": logic.get_reward_gold()}]
	if logic.get_result() != BattleOutcome.Result.DEFEAT:
		for line: String in logic.get_reward_items():
			var named: String = line.rsplit(" ", true, 1)[0]
			var id: String = FieldLogic._item_id_by_name(named)
			entries.append({"id": id if id != "" else named, "name": named, "count": int(line.rsplit(" ", true, 1)[1])})
	entries = entries.filter(func(e: Dictionary) -> bool: return int(e.count) > 0)
	if entries.is_empty():
		return null
	var row := HBoxContainer.new()
	row.name = "ResultLoot"
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 6)
	for entry: Dictionary in entries:
		row.add_child(LootGrid.cell(entry))
	return row


## 큰 버튼 (다음으로 가는 것 하나만)
static func main_button(text: String) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(220, 42)
	button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	MoonTheme.style_button(button, 8.0)
	button.add_theme_stylebox_override("normal", MoonTheme.box(MoonTheme.BUTTON_ON, MoonTheme.SILVER, 2, 8.0))
	button.add_theme_stylebox_override("hover", MoonTheme.box(MoonTheme.BUTTON_ON.lightened(0.1), MoonTheme.SILVER_HI, 2, 8.0))
	return button


## 그림 + 숫자 (창고의 피 · 금화)
static func amount(id: String, count: int, tip: String) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.name = "Have_" + id
	row.tooltip_text = tip
	row.mouse_filter = Control.MOUSE_FILTER_STOP
	row.add_theme_constant_override("separation", 5)
	var icon := TextureRect.new()
	icon.texture = PixelArt.icon(id)
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.custom_minimum_size = Vector2(24, 24)
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(icon)
	var label := Label.new()
	label.text = str(count)
	label.add_theme_font_size_override("font_size", 18)
	label.add_theme_color_override("font_color", MoonTheme.INK)
	row.add_child(label)
	return row


## 파티 한 명: 얼굴 · 이름 · 레벨 · 경험치 막대. 스킬은 마우스를 올리면
static func member(run: RunState, unit_id: String, unit: UnitData) -> HBoxContainer:
	var lv: int = int(run.levels.get(unit_id, 1))
	var have: int = int(run.exp.get(unit_id, 0))
	var need: int = run.exp_to_next(lv)
	var names: PackedStringArray = []
	for skill: SkillData in run.battle_skills(unit):
		names.append(skill.display_name)
	var row := HBoxContainer.new()
	row.name = "Member_" + unit_id
	row.mouse_filter = Control.MOUSE_FILTER_STOP
	row.tooltip_text = "%s Lv%d · 경험치 %d/%d\n스킬: %s" % [unit.display_name, lv, have, need, ", ".join(names) if not names.is_empty() else "없음"]
	row.add_theme_constant_override("separation", 8)
	var frame := PanelContainer.new()
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_theme_stylebox_override("panel", MoonTheme.box(MoonTheme.PARCH2, MoonTheme.BLOOD if unit_id == "lord" else MoonTheme.LINE, 2, 2.0))
	row.add_child(frame)
	var face := TextureRect.new()
	face.texture = _face(run, unit_id)
	face.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	face.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	face.custom_minimum_size = Vector2(FACE, FACE)
	face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_child(face)
	var words := VBoxContainer.new()
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	words.add_theme_constant_override("separation", 4)
	words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(words)
	var label := Label.new()
	label.text = "%s  Lv%d" % [unit.display_name, lv]
	label.add_theme_font_size_override("font_size", 13)
	label.add_theme_color_override("font_color", MoonTheme.INK)
	words.add_child(label)
	var bar := ProgressBar.new()
	bar.max_value = maxi(1, need)
	bar.value = have
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(110, 6)
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.add_theme_stylebox_override("background", MoonTheme.box(MoonTheme.PARCH2, MoonTheme.LINE, 1, 0.0))
	bar.add_theme_stylebox_override("fill", MoonTheme.box(MoonTheme.DOING, MoonTheme.DOING, 0, 0.0))
	words.add_child(bar)
	return row


static func _face(run: RunState, unit_id: String) -> Texture2D:
	if unit_id == "lord":
		return load(LORD_FACE) if ResourceLoader.exists(LORD_FACE) else PixelArt.unit("lord")
	var h: Dictionary = run.hunter(unit_id)
	return PortraitArt.hunter(unit_id, String(h.get("named", "")), String(h.get("job", "")))
