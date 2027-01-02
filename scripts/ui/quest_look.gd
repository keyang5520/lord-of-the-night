class_name QuestLook
extends RefCounted
## 의뢰 게시판 · 일지 · 할 일 판이 같이 쓰는 그림 부품: 작은 도트 표시 · 난이도 해골 · 보상 그림 칸 · 얼굴 · 낱말 줄바꿈.
## 글로 늘어놓던 「금화 40 · 판자 8 …」을 어디서나 같은 그림과 수로. 웹으로 치면 아이콘과 칩 컴포넌트.

## 서브 퀘스트 갈래의 그림 (assets/pixel/icons). 밤 조우는 밤 지도의 사냥 메달
const BRANCH_ART: Dictionary = {"board": "orders", "recruit": "servants", "realm": "dispatch", "village": "house", "home": "royal_medal"}


static func icon(id: String) -> Texture2D:
	return PixelArt.texture("quest", id)


## 도트 그림 한 칸 (크기 = 그림의 정수배)
static func dot(tex: Texture2D, times: int = 2) -> TextureRect:
	var pic: TextureRect = DayKit.picture(tex, 0.0)
	if tex != null:
		pic.custom_minimum_size = tex.get_size() * times
	return pic


static func skulls(grade: int, times: int = 2) -> HBoxContainer:
	var line: HBoxContainer = DayKit.row(2)
	line.name = "Skulls"
	line.mouse_filter = Control.MOUSE_FILTER_PASS
	line.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	line.tooltip_text = "난이도: " + QuestRewards.NAMES[clampi(grade, 1, 4) - 1]
	for i in clampi(grade, 1, 4):
		line.add_child(dot(icon("skull"), times))
	return line


## 낱말 가운데서 안 끊기게 미리 줄을 바꾼 글 (엔진은 한글을 글자마다 끊음)
static func words(text: String, size: int, color: Color, width: float) -> Label:
	var label: Label = DayKit.text(ShopLook.wrap_words(ThemeDB.fallback_font, text, width, size), size, color)
	label.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	return label


## 서 있는 도트 사람 → 머리와 어깨만 (작은 얼굴 칸에서 알아보게)
static var _busts: Dictionary = {}


static func bust(tex: Texture2D) -> Texture2D:
	if tex == null or tex.get_height() > 64 or tex.get_height() < tex.get_width() * 1.2:
		return tex
	if not _busts.has(tex):
		var image: Image = tex.get_image()
		var top: int = image.get_used_rect().position.y if image != null else 0
		var crop := AtlasTexture.new()
		crop.atlas = tex
		crop.region = Rect2(0, top, tex.get_width(), tex.get_width())
		_busts[tex] = crop
	return _busts[tex]


# ── 보상 ──────────────────────────────────────────────

## 난이도 기본 보상 + 고유 보상 → [{icon, text, tip}]
static func rewards(grade: int, unique: Dictionary = {}) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for key: String in unique:
		out.append(_unique(key, int(unique[key])))
	var r: Dictionary = QuestRewards.row(grade)
	out.append({"icon": DayKit.goods("gold"), "text": "%d" % int(r.gold), "tip": "금화 %d" % int(r.gold)})
	if int(r.spoils) > 0:
		out.append({"icon": icon("cards"), "text": "1장", "tip": "퀘스트 전리품 3장 중 1장" + (" (금색 1장 보장)" if int(r.spoils) > 1 else "")})
	for key: String in r.res:
		out.append({"icon": DayKit.goods(key), "text": "%d" % int(r.res[key]), "tip": "%s %d" % [Goods.title(key), int(r.res[key])]})
	if int(r.exp) > 0:
		out.append({"icon": icon("exp"), "text": "%d" % int(r.exp), "tip": "경험치 %d" % int(r.exp)})
	return out


static func _unique(key: String, n: int) -> Dictionary:
	match key:
		"mood":
			return {"icon": icon("heart"), "text": "+%d" % n, "tip": "부탁한 사람 기분 +%d" % n}
		"happy":
			return {"icon": icon("heart"), "text": "모두 +%d" % n, "tip": "영지민 모두 기분 +%d" % n}
		"loyalty":
			return {"icon": icon("heart"), "text": "충성 +%d" % n, "tip": "충성 +%d" % n}
		"people":
			return {"icon": PixelArt.icon("servants"), "text": "+%d명" % n, "tip": "영지민 +%d" % n}
	if key.begins_with("discount:"):
		var b: BuildingData = TerritoryLogic.building_data(key.trim_prefix("discount:"))
		return {"icon": PixelArt.td_building(b.id) if b != null else null, "text": "−%d%%" % n, "tip": "%s 다음 업그레이드 값 −%d%%" % [b.display_name if b != null else "건물", n]}
	if key.begins_with("card:"):
		return {"icon": PixelArt.icon("edict"), "text": "칙령", "tip": "칙령 카드 1장"}
	return {"icon": DayKit.goods(key), "text": "+%d" % n, "tip": "%s +%d" % [Goods.title(key), n]}


## 보상 그림 한 칸: 그림 · 수. 마우스를 올리면 이름
static func reward_chip(r: Dictionary, side: float, size: int, color: Color) -> HBoxContainer:
	var line: HBoxContainer = DayKit.row(3)
	line.mouse_filter = Control.MOUSE_FILTER_PASS
	line.tooltip_text = String(r.tip)
	line.add_child(DayKit.picture(r.icon as Texture2D, side))
	line.add_child(DayKit.text(String(r.text), size, color))
	return line


## 보상 그림 줄 (넘치면 다음 줄)
static func reward_row(list: Array[Dictionary], side: float = 32.0, size: int = DayKit.HEAD, color: Color = CozyTheme.INK) -> HFlowContainer:
	var flow := HFlowContainer.new()
	flow.name = "Rewards"
	flow.add_theme_constant_override("h_separation", 14)
	flow.add_theme_constant_override("v_separation", 6)
	flow.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	flow.mouse_filter = Control.MOUSE_FILTER_PASS
	for r: Dictionary in list:
		flow.add_child(reward_chip(r, side, size, color))
	return flow


# ── 할 일 그림 ────────────────────────────────────────

## 그 일의 그림: 가져올 물건 · 잡을 적 · 지을 건물 · 데려올 사람
static func task_icon(kind: String, key: String) -> Texture2D:
	match kind:
		"fetch":
			return DayKit.goods(key)
		"kill":
			for foe: String in key.split("|", false):
				var art: Texture2D = PixelArt.unit(foe)
				if art != null:
					return bust(art)
			return icon("sword")
		"fight":
			return icon("sword")
		"build":
			var b: Texture2D = PixelArt.td_building(key)
			return b if b != null else icon("hammer")
		"rescue":
			return PixelArt.icon("servants")
	return PixelArt.icon("orders")


## 영입 쪽지 길의 그림
static func recruit_icon(task: Dictionary) -> Texture2D:
	match String(task.type):
		"fetch":
			return task_icon("fetch", String((task.pay as Dictionary).keys()[0])) if not (task.pay as Dictionary).is_empty() else null
		"kill":
			return task_icon("kill", String(task.enemies))
		"build":
			return task_icon("build", String(task.building))
		"need":
			var cond: String = String(task.cond).get_slice(";", 0)
			match cond.get_slice(":", 0):
				"level", "built":
					return task_icon("build", cond.get_slice(":", 1))
				"gold":
					return DayKit.goods("gold")
				"mood":
					return icon("heart")
				"checkups":
					return DayKit.goods("blood")
	return icon("sword")


# ── 종이 ──────────────────────────────────────────────

## 코르크 판 (상점 [의뢰] 탭과 같은 빛): 나무 틀 안의 점박이 바탕
static func cork(ci: Control) -> void:
	var area := Rect2(Vector2.ZERO, ci.size)
	ci.draw_rect(area, Color("3a1f1c"))
	ci.draw_rect(area.grow(-3.0), Color("7c4a30"))
	ci.draw_rect(Rect2(3, 3, area.size.x - 6.0, 3), Color("b0744a"))
	var inner: Rect2 = area.grow(-10.0)
	ci.draw_rect(inner.grow(2.0), Color("3a1f1c"))
	ci.draw_rect(inner, Color("d2a06c"))
	ci.draw_rect(Rect2(inner.position, Vector2(inner.size.x, 6)), Color("b07c4a"))
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for i in int(inner.get_area() / 1500.0):
		var at := (inner.position + Vector2(rng.randf() * (inner.size.x - 8.0), 8.0 + rng.randf() * (inner.size.y - 14.0))).round()
		ci.draw_rect(Rect2(at, Vector2(4, 2)), Color("b98450") if i % 2 == 0 else Color("e4bb88"))


## 종이 위 가운데에 꽂힌 핀
static func pin(ci: CanvasItem, center_x: float, y: float = -5.0) -> void:
	var tex: Texture2D = icon("pin")
	var at := Vector2(roundf(center_x) - tex.get_width(), y)
	ci.draw_rect(Rect2(at + Vector2(6, 14), Vector2(14, 6)), Color(0.2, 0.08, 0.04, 0.25))
	ci.draw_texture_rect(tex, Rect2(at, tex.get_size() * 2.0), false)


## 「끝남」 도장: 붉은 테두리 + 비스듬한 글
static func stamp(words_text: String, color: Color = CozyTheme.ROSE) -> Control:
	var panel := PanelContainer.new()
	panel.name = "Stamp"
	var style := StyleBoxFlat.new()
	style.bg_color = Color(1, 1, 1, 0.55)
	style.border_color = color
	style.set_border_width_all(3)
	style.set_corner_radius_all(4)
	style.content_margin_left = 8.0
	style.content_margin_right = 8.0
	panel.add_theme_stylebox_override("panel", style)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var label := Label.new()
	label.text = words_text
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	GameTheme.title(label, 20)
	label.add_theme_color_override("font_color", color)
	panel.add_child(label)
	panel.reset_size()
	panel.pivot_offset = panel.size / 2.0
	panel.rotation = deg_to_rad(-7.0)
	return panel
