class_name SpoilCard
extends RefCounted
## 밤의 전리품 · 레벨업 스킬 카드 한 장의 모양 (C-267): 종류 → 큰 그림 → 이름 → 효과 한 줄 → 덧붙는 말. 규칙은 없고 모양만 만든다.
## 웹으로 치면 props (face)를 받아 카드 하나를 그리는 컴포넌트. 누른 뒤의 일은 reward_scene.gd가 붙인다.
## face: {kind, band (없으면 종류 이름), grade, title, body, foot, icon, tooltip, name}

const SIZE: Vector2 = Vector2(236, 316)
const BODY_SIZE: int = 16
## 큰 그림 아래에 들어가는 글 줄 수 (효과 + 덧붙는 말)
const ROOM_LINES: int = 5
## 종류 이름 · 색 (그림 뒤의 옅은 빛과 맨 위 글)
const KINDS: Dictionary = {
	"edict": ["칙령", Color("a98be8")],
	"decree": ["포고", Color("e07a72")],
	"refine": ["칙령 다듬기", Color("8fb3cf")],
	"blueprint": ["설계도", Color("d0a26c")],
	"trinket": ["장신구", Color("63c0b8")],
	"visitor": ["찾아온 사람", Color("8cc67c")],
	"skill": ["레벨업 스킬", Color("8ab8ea")],
}
## 칙령마다 하는 일이 보이는 그림 (assets/pixel/icons). 없으면 두루마리
const EDICT_ICONS: Dictionary = {
	"accomplice_village": "house", "benevolent_lord": "black_rose", "blood_cycle": "blood", "blood_feast": "bloodlust_draught",
	"blood_oath": "companion", "blood_pact": "thick_blood", "bonfire_festival": "ember_core", "busy_hands": "craft",
	"dread_aura": "fear", "forge_ember": "whetstone", "golden_ledger": "gold", "guild_charter": "servants", "hungry_night": "food",
	"iron_curfew": "demolish", "kneel": "royal_medal", "legion_of_dread": "dispatch", "lord_of_thirst": "blood", "mirror_edict": "silver_shard",
	"night_atlas": "old_map_piece", "night_workshop": "mana_lantern", "oath_of_loyalty": "dispatch", "outside_dawn": "fatigue",
	"practiced_cough": "herb", "quiet_hand": "select", "rumor_master": "suspicion", "shadow_lord": "fatigue", "sharp_fangs": "wolf_fang",
	"supply_line": "wood", "tithe_box": "blood_pouch", "undying_coffin": "revive_incense", "willing_tribute": "gold_ring", "wind_excuse": "smoke_bomb",
}
const KIND_ICONS: Dictionary = {"decree": "orders", "refine": "whetstone", "blueprint": "old_map_piece", "trinket": "accessory", "visitor": "companion", "skill": "special"}
const TRINKET_ICONS: Dictionary = {"ashen_fang_tooth": "wolf_fang", "wolf_tooth": "wolf_fang", "fang_necklace": "wolf_fang", "dwarf_earplug": "support",
	"blood_ring": "gold_ring", "skull_ring": "fear", "bat_brooch": "bat_whistle", "silvermane_fur": "ash_fur",
	"broken_vial": "holy_water"}


## 전리품 한 장의 그림. 없으면 null
static func icon_of(info: Dictionary) -> Texture2D:
	var kind: String = String(info.kind)
	var id: String = String(info.get("id", ""))
	match kind:
		"edict":
			return PixelArt.icon(String(EDICT_ICONS.get(id, "edict")))
		"blueprint":
			var art: Texture2D = PixelArt.td_building(id)
			return art if art != null else PixelArt.icon("old_map_piece")
		"trinket":
			return PixelArt.icon(String(TRINKET_ICONS.get(id, "accessory")))
		"visitor":
			return PixelArt.icon("servants" if id != "hunter" else "companion")
	return PixelArt.icon(String(KIND_ICONS.get(kind, "special")))


## 뒷면: 모두 같음. 가운데 초승달 하나
static func back(i: int) -> Button:
	var card: Button = _base("CardBack_%d" % i, MoonTheme.LINE)
	var moon := TextureRect.new()
	moon.texture = PixelArt.icon("fatigue")
	_picture(moon, 96.0)
	moon.position = (SIZE - Vector2(96, 96)) / 2.0
	card.add_child(moon)
	return card


## 앞면. grade_name · grade_color는 reward_scene의 등급 표에서. 올리면 테두리가 밝아지고 「고르기」가 켜짐
static func front(face: Dictionary, grade_name: String, grade_color: Color) -> Button:
	var kind: Array = KINDS.get(String(face.kind), [String(face.kind), MoonTheme.INK2])
	var tint: Color = kind[1]
	var card: Button = _base(String(face.name), grade_color.darkened(0.45) if grade_name != "" else MoonTheme.LINE, grade_color if grade_name != "" else MoonTheme.SILVER)
	card.tooltip_text = String(face.get("tooltip", ""))
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for side: String in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 14)
	card.add_child(margin)
	var box := VBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_theme_constant_override("separation", 6)
	margin.add_child(box)

	var top := HBoxContainer.new()  # 왼쪽 종류 · 오른쪽 등급
	top.name = "KindBand"
	top.custom_minimum_size.y = 24.0  # 칼 · 집 표시가 없는 카드도 그림 · 이름 높이가 같게
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(top)
	var kind_label: Label = _label(top, String(face.get("band", kind[0])), 13, tint)
	kind_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for mark: String in face.get("marks", []):  # 칙령을 끼우는 쪽: 칼 = 전투 · 집 = 영지 (C-297)
		top.add_child(EdictPanel.side_mark(mark))
	if grade_name != "":
		_label(top, grade_name, 13, grade_color).name = "GradeBadge"

	var art := Control.new()  # 큰 그림 + 뒤의 옅은 빛
	var body_size: int = int(face.get("body_size", BODY_SIZE))
	var words: String = wrap_words(String(face.body), ThemeDB.fallback_font, body_size)
	var tight: bool = words.count("\n") + 1 + String(face.get("foot", "")).split("\n", false).size() > ROOM_LINES  # 글이 길면 그림을 줄여 끝줄까지 보이게
	var side: float = 48.0 if tight else 80.0
	art.custom_minimum_size = Vector2(0, 60 if tight else 104)
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(art)
	var glow := TextureRect.new()
	glow.texture = _glow(tint)
	_picture(glow, 150.0)
	glow.position = Vector2((SIZE.x - 28.0 - 150.0) / 2.0, -45.0 if tight else -23.0)
	art.add_child(glow)
	var picture := TextureRect.new()
	picture.name = "CardArt"
	picture.texture = face.get("icon")
	_picture(picture, side)
	picture.position = Vector2((SIZE.x - 28.0 - side) / 2.0, 6.0 if tight else 12.0)
	art.add_child(picture)

	var title: Label = _wrap(box, String(face.title), 20, MoonTheme.SILVER_HI)
	title.name = "CardTitle"
	var body := RichTextLabel.new()  # 효과 한 줄: 숫자만 금색
	body.name = "CardBody"
	body.bbcode_enabled = true
	body.scroll_active = false
	body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_font_size_override("normal_font_size", body_size)
	body.autowrap_mode = TextServer.AUTOWRAP_OFF
	body.add_theme_color_override("default_color", MoonTheme.INK)
	body.text = "[center]%s[/center]" % mark_numbers(words)
	box.add_child(body)
	if String(face.get("foot", "")) != "":
		var foot: Label = _wrap(box, String(face.foot), 13, face.get("foot_color", MoonTheme.INK3))
		foot.name = "CardFoot"
	return card


## 낱말 가운데서 안 잘리게 띄어쓰기에서만 줄을 바꿈 (엔진은 한글을 글자마다 끊음)
static func wrap_words(text: String, font: Font, font_size: int = BODY_SIZE) -> String:
	var lines: PackedStringArray = []
	for part: String in text.split("\n", false):
		var line: String = ""
		for word: String in part.split(" ", false):
			var next: String = word if line == "" else line + " " + word
			if line != "" and font.get_string_size(next, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x > SIZE.x - 32.0:
				lines.append(line)
				next = word
			line = next
		lines.append(line)
	return "\n".join(lines)


## 효과 글의 숫자 (+15% · −10 · ×2 · ★3)를 금색으로
static func mark_numbers(text: String) -> String:
	var number := RegEx.create_from_string("[+−×★]?\\d+(\\.\\d+)?%?p?")
	return number.sub(text.replace("[", "[lb]"), "[color=#ffcf66]$0[/color]", true)


static func _base(node_name: String, border: Color, border_on: Color = MoonTheme.SILVER) -> Button:
	var card := Button.new()
	card.name = node_name
	card.focus_mode = Control.FOCUS_NONE
	card.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	card.size = SIZE
	card.pivot_offset = SIZE / 2.0
	var normal: StyleBoxFlat = MoonTheme.box(MoonTheme.PARCH, border, 2, 0.0, 6)
	var hover: StyleBoxFlat = MoonTheme.box(MoonTheme.PARCH.lightened(0.07), border_on, 3, 0.0, 6)
	for state: String in ["normal", "pressed", "disabled"]:
		card.add_theme_stylebox_override(state, normal)
	card.add_theme_stylebox_override("hover", hover)
	return card


static func _picture(rect: TextureRect, side: float) -> void:
	rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	rect.size = Vector2(side, side)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE


static func _glow(color: Color) -> GradientTexture2D:
	var fade := Gradient.new()
	fade.colors = PackedColorArray([Color(color, 0.30), Color(color, 0.0)])
	var tex := GradientTexture2D.new()
	tex.gradient = fade
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(0.5, 0.0)
	return tex


static func _label(parent: Control, text: String, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	parent.add_child(label)
	return label


static func _wrap(parent: Control, text: String, font_size: int, color: Color) -> Label:
	var label: Label = _label(parent, text, font_size, color)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.custom_minimum_size.x = SIZE.x - 28.0
	return label
