class_name CardTile
extends Button
## 카드 한 장 (C-113, 웹의 카드 컴포넌트): 칙령 제단 · 서랍 · 동료 카드 (C-112)가 같이 씀.
## ★ 수 · 색 · 그림 · 이름 · 가운데 줄 · 칩 · 아래 줄 · 맨 아래 두 칸을 받아 그림.
## 그림은 정해진 경로에서 불러오고 (screens.md 「그림 자리」), 없으면 도형 · 아이콘 · 글자로.

const SCENE: String = "res://scenes/ui/card_tile.tscn"
## ★ 수 → 테두리 · 바탕 색 (★1 초록 · ★2 파랑 · ★3 보라 · ★4 주황 · ★5 빨강). 0 = 등급 없음 (금갈색)
const STAR_COLORS: Array[Color] = [Color(0.62, 0.5, 0.3), Color(0.36, 0.72, 0.38), Color(0.32, 0.55, 0.92), Color(0.62, 0.38, 0.88), Color(0.95, 0.56, 0.16), Color(0.9, 0.22, 0.22)]
const STAR_GOLD: Color = Color(1.0, 0.82, 0.3)
## 등급별 카드 틀 (9-slice). 없으면 단색 테두리
const FRAME_PATH: String = "res://assets/ui/card/frame_%d.png"
const FRAME_MARGIN: int = 8

var star: int = 1
## 어두운 도트 바탕 (skin, C-295): 낮 영지에서도 밝은 글자 그대로
var _dark: bool = false


static var _scene: PackedScene = null


## 카드 한 장 (C-233: 씬은 처음 한 번만 읽음)
static func create() -> CardTile:
	if _scene == null:
		_scene = load(SCENE)
	return _scene.instantiate()


## 그림 파일 (없으면 null). import 전이라도 png가 있으면 바로 읽음 → 파일만 넣으면 화면이 바뀜
static var _art_cache: Dictionary = {}


static func art(path: String) -> Texture2D:
	if _art_cache.has(path):
		return _art_cache[path]
	var tex: Texture2D = null
	if ResourceLoader.exists(path):
		tex = load(path)
	elif FileAccess.file_exists(path):
		var img: Image = Image.load_from_file(ProjectSettings.globalize_path(path))
		if img != null and not img.is_empty():
			tex = ImageTexture.create_from_image(img)
	_art_cache[path] = tex
	return tex


## d: {id, star, size, art (Texture2D), art_text (그림이 없을 때 큰 글자), art_height, name, plus (금색 +),
##     name_size (이름 · 아래 줄 글자 크기, 없으면 카드 너비로 정함), subs [줄], chips [{text, color}], foots [줄], bottom_left, bottom_right, glow (장착 = 붉은 빛),
##     skin · skin_on (카드 전체 바탕 그림, 보통 · 고름. 있으면 테두리 · 바탕 색 대신, C-295)}
func setup(d: Dictionary) -> CardTile:
	star = clampi(int(d.get("star", 1)), 0, STAR_COLORS.size() - 1)
	var size_v: Vector2 = d.get("size", Vector2(124, 222))
	var color: Color = STAR_COLORS[star]
	name = String(d.get("name_prefix", "Card_")) + String(d.get("id", ""))
	focus_mode = Control.FOCUS_NONE
	custom_minimum_size = size_v
	toggle_mode = d.has("pressed")  # 고른 카드 = 금색 테두리
	button_pressed = bool(d.get("pressed", false))
	var glow: bool = bool(d.get("glow", false))
	var skin: Texture2D = d.get("skin", null)
	_dark = skin != null
	var bright: bool = CozyTheme.day() and not _dark  # 낮 영지 창에서는 크림 바탕 (C-217), 밤 · 보상 화면은 그대로
	var frame_tex: Texture2D = art(FRAME_PATH % star) if star > 0 and not _dark else null
	_card_frame(d, size_v, color, glow, skin, bright, frame_tex)
	var compact: bool = size_v.x < 110
	var box := VBoxContainer.new()
	box.name = "Body"
	box.position = Vector2(5, 10 if star > 0 or _dark else 6)
	box.size = size_v - Vector2(10, 19 if _dark else 14)
	box.add_theme_constant_override("separation", 2 if compact else 3)
	add_child(box)
	if star > 0:  # ★ (카드 위 가장자리에 걸침)
		var stars := Label.new()
		stars.name = "Stars"
		stars.text = "★".repeat(star)
		stars.add_theme_font_size_override("font_size", 12 if compact else 15)
		stars.add_theme_color_override("font_color", STAR_GOLD)
		stars.add_theme_color_override("font_outline_color", Color(0.15, 0.08, 0.02))
		stars.add_theme_constant_override("outline_size", 4)
		stars.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		stars.position = Vector2(0, -11)
		stars.size = Vector2(size_v.x, 18)
		stars.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(stars)
	# 그림 칸 (그림이 없으면 큰 글자 · 아이콘)
	var holder := PanelContainer.new()
	var holder_style := StyleBoxFlat.new()
	holder_style.bg_color = color.lerp(CozyTheme.PAPER, 0.55) if bright else color.darkened(0.55)
	holder_style.set_corner_radius_all(6)
	holder.add_theme_stylebox_override("panel", StyleBoxEmpty.new() if _dark else holder_style)
	holder.custom_minimum_size = Vector2(0, float(d.get("art_height", 76)))
	var tex: Texture2D = d.get("art", null)
	if tex != null and tex.get_height() > holder.custom_minimum_size.y:  # 칸보다 큰 그림 (그린 초상, C-232): 부드럽게 줄이고 바닥에 붙임 (어깨에서 잘린 그림이라)
		var fit := AspectRatioContainer.new()
		fit.name = "ArtFit"
		fit.ratio = float(tex.get_width()) / float(tex.get_height())
		fit.stretch_mode = AspectRatioContainer.STRETCH_FIT
		fit.alignment_vertical = AspectRatioContainer.ALIGNMENT_END
		fit.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var big := TextureRect.new()
		big.name = "Art"
		big.texture = tex
		big.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		big.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		big.stretch_mode = TextureRect.STRETCH_SCALE
		big.mouse_filter = Control.MOUSE_FILTER_IGNORE
		fit.add_child(big)
		holder.add_child(fit)
	elif tex != null:
		var pic := TextureRect.new()
		pic.name = "Art"
		pic.texture = tex
		pic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		holder.add_child(pic)
	else:
		var glyph := Label.new()
		glyph.name = "ArtText"
		glyph.text = String(d.get("art_text", "?"))
		glyph.add_theme_font_size_override("font_size", 26 if compact else 32)
		glyph.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		glyph.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		holder.add_child(glyph)
	box.add_child(holder)
	_name_row(d, size_v, compact, box)
	_words(d, size_v, box)
	_ignore_mouse(box)
	var fit: Callable = _fit_body.bind(box, holder, size_v.y - box.position.y - (9.0 if _dark else 2.0), holder.custom_minimum_size.y)  # 카드 아래 테두리 안까지
	box.minimum_size_changed.connect(fit)  # 글 높이는 배치가 끝나야 정해짐 → 바뀔 때마다 다시 맞춤
	fit.call_deferred()
	return self


## 카드 테두리: ★ 색 · 그림 틀
func _card_frame(d: Dictionary, size_v: Vector2, color: Color, glow: bool, skin: Texture2D, bright: bool, frame_tex: Texture2D) -> void:
	for state: String in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
		var over: bool = state in ["hover", "pressed", "hover_pressed"]
		if _dark:
			var pic_style := StyleBoxTexture.new()
			pic_style.texture = d.get("skin_on", skin) if state in ["pressed", "hover_pressed"] else skin
			pic_style.modulate_color = Color(1.25, 1.25, 1.25) if state == "hover" else Color.WHITE
			add_theme_stylebox_override(state, pic_style)
			continue
		var style := StyleBoxFlat.new()
		style.bg_color = color.lerp(CozyTheme.PAPER, 0.68 if over else 0.82) if bright else color.darkened(0.68 if over else 0.78)
		style.border_color = color.lightened(0.15) if state == "hover" else (STAR_GOLD if state in ["pressed", "hover_pressed"] else color)
		style.set_border_width_all(0 if frame_tex != null else 3)
		style.set_corner_radius_all(8)
		if glow:
			style.shadow_color = Color(0.95, 0.12, 0.12, 0.7)
			style.shadow_size = 6
		add_theme_stylebox_override(state, style)
	if frame_tex != null:
		var frame := NinePatchRect.new()
		frame.name = "Frame"
		frame.texture = frame_tex
		frame.patch_margin_left = FRAME_MARGIN
		frame.patch_margin_right = FRAME_MARGIN
		frame.patch_margin_top = FRAME_MARGIN
		frame.patch_margin_bottom = FRAME_MARGIN
		frame.size = size_v
		frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(frame)


## 이름 (+ 금색 「+」)
func _name_row(d: Dictionary, size_v: Vector2, compact: bool, box: VBoxContainer) -> void:
	# 이름 (+ 금색 「+」)
	var name_row := HBoxContainer.new()
	name_row.alignment = BoxContainer.ALIGNMENT_CENTER
	name_row.add_theme_constant_override("separation", 2)
	var title := _text(String(d.get("name", "")), int(d.get("name_size", 11 if compact else 14)), STAR_GOLD if star >= 5 else Color.WHITE, size_v.x - 12 - (12 if bool(d.get("plus", false)) else 0))
	title.name = "Name"
	name_row.add_child(title)
	if bool(d.get("plus", false)):
		var plus := Label.new()
		plus.name = "Plus"
		plus.text = "+"
		plus.add_theme_font_size_override("font_size", 14)
		plus.add_theme_color_override("font_color", STAR_GOLD if _dark else CozyTheme.day_ink(STAR_GOLD))
		name_row.add_child(plus)
	box.add_child(name_row)


## 아래 글: 덧붙임 · 표 · 맨 아래 줄
func _words(d: Dictionary, size_v: Vector2, box: VBoxContainer) -> void:
	var subs: Array = d.get("subs", [])
	for i in subs.size():
		var sub := _text(String(subs[i]), 13, Color(0.82, 0.8, 0.75), size_v.x - 12)
		sub.name = "Sub%d" % i
		box.add_child(sub)
	var chip_list: Array = d.get("chips", [])
	if not chip_list.is_empty():
		var chips := HFlowContainer.new()
		chips.name = "Chips"
		chips.add_theme_constant_override("h_separation", 3)
		chips.add_theme_constant_override("v_separation", 3)
		if chip_list.size() == 1:  # 칩이 하나면 가운데 (C-232), 둘부터는 왼쪽부터
			chips.alignment = FlowContainer.ALIGNMENT_CENTER
		for c: Dictionary in chip_list:
			chips.add_child(chip(String(c.text), c.color))
		box.add_child(chips)
	var gap := Control.new()
	gap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(gap)
	var foots: Array = d.get("foots", [])
	for i in foots.size():
		if String(foots[i]) == "":
			continue
		var foot := _text(String(foots[i]), 13, Color(1.0, 0.85, 0.5) if i == 0 else Color(0.85, 0.85, 0.9), size_v.x - 12)
		foot.name = "Foot%d" % i
		box.add_child(foot)
	if d.has("bottom_left") or d.has("bottom_right"):
		var bottom := HBoxContainer.new()
		bottom.name = "Bottom"
		var left := _text(String(d.get("bottom_left", "")), int(d.get("name_size", 12)), Color(0.9, 0.85, 0.8), 0)
		left.name = "BottomLeft"
		left.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		bottom.add_child(left)
		var right := _text(String(d.get("bottom_right", "")), int(d.get("name_size", 12)), Color(1.0, 0.9, 0.6), 0)
		right.name = "BottomRight"
		right.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		bottom.add_child(right)
		box.add_child(bottom)


## 글이 길어 카드 밖으로 넘치면 그림 칸을 넘친 만큼 줄임 (C-245: 재주 · 갈래 · 함께 이긴 전투가 한 줄씩이라 긴 카드), 글이 줄면 다시 원래 높이까지.
## 카드 크기는 그대로 (같은 줄 카드끼리 높이 같음)
func _fit_body(box: Control, holder: Control, avail: float, art_h: float) -> void:
	if not is_instance_valid(box) or not is_instance_valid(holder):
		return
	var over: float = box.get_combined_minimum_size().y - avail
	var want: float = clampf(holder.custom_minimum_size.y - over, 40.0, art_h)
	if not is_equal_approx(want, holder.custom_minimum_size.y):
		holder.custom_minimum_size.y = want
	box.size = Vector2(box.size.x, maxf(avail, box.get_combined_minimum_size().y))


## 작은 색 칩 (특성 · 태그)
static func chip(text: String, color: Color, font_size: int = 13) -> PanelContainer:
	var panel := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = color.lightened(0.35).lerp(CozyTheme.PAPER, 0.55) if CozyTheme.day() else color
	style.set_corner_radius_all(4)
	style.content_margin_left = 4
	style.content_margin_right = 4
	panel.add_theme_stylebox_override("panel", style)
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", CozyTheme.day_ink(Color.WHITE))
	panel.add_child(label)
	return panel


func _text(text: String, font_size: int, color: Color, width: float) -> Label:
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", font_size)
	if width > 0:
		label.text = wrap_words(text, label.get_theme_font("font"), font_size, width)  # 띄어쓰기에서만 줄을 바꿈 (C-245)
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART  # 낱말 하나가 폭보다 길 때만 그 안에서 끊김
		label.custom_minimum_size = Vector2(width, 0)
	label.add_theme_color_override("font_color", color if _dark else CozyTheme.day_ink(color))
	return label


## 폭을 넘기 전 띄어쓰기 자리에 줄바꿈 (C-245): 한글이 낱말 가운데서 끊기지 않게. 있던 줄바꿈은 그대로
static func wrap_words(text: String, font: Font, font_size: int, width: float) -> String:
	if font == null or width <= 0.0:
		return text
	var out: PackedStringArray = []
	for para: String in text.split("\n"):
		var line: String = ""
		for word: String in para.split(" ", false):
			var tried: String = word if line == "" else line + " " + word
			if line != "" and font.get_string_size(tried, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x > width:
				out.append(line)
				line = word
			else:
				line = tried
		out.append(line)
	return "\n".join(out)


static func _ignore_mouse(node: Node) -> void:
	if node is Control:
		(node as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
	for child in node.get_children():
		_ignore_mouse(child)
