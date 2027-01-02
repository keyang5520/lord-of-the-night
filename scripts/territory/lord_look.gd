class_name LordLook
extends RefCounted
## 영주 메뉴의 다섯 창 (인벤토리 · 칙령 · 상태창 · 동료 · 파티)이 같이 쓰는 모양 (screens.md 「영주 메뉴」):
## 같은 크기 · 같은 자리 · 같은 머리 (이름 + 다섯 탭 + ✕), 그리고 사람 그림 · 얼굴 칸 · 능력치 칸.
## 웹으로 치면 다섯 페이지를 감싸는 레이아웃 컴포넌트 (위 내비게이션 + 본문).

const WINDOW: Vector2 = Vector2(1096, 616)
const FRAME: float = 6.0
const HEAD: float = 46.0
## 본문 크기 (창 − 테두리 − 머리 − 머리 아래 틈)
const BODY: Vector2 = Vector2(1068, 536)
## [id, 그림 (pixel/lord 또는 icons), 이름]
const TABS: Array[Array] = [["inventory", "bag", "인벤토리"], ["edicts", "edict", "칙령"], ["status", "star", "상태창"], ["companions", "companion", "동료"], ["party", "flag", "파티"]]
const GOLD: Color = Color("ffd14d")
const DARK: Color = Color("2a1620")
## 능력치 [이름, 그림, 바탕]
const STATS: Dictionary = {"Lv": ["star", CozyTheme.LEMON], "HP": ["heart", CozyTheme.PINK], "공격": ["companion", CozyTheme.PEACH], "방어": ["shield", CozyTheme.SKY]}
## 낮 할 일 → 그림
const DUTY_ICONS: Dictionary = {"rest": "fatigue", "heal": "bed", "train": "companion", "guard": "shield", "lodge": "meat"}


## 이 창들의 작은 그림 (16×16): pixel/lord에 없으면 icons
static func icon(id: String) -> Texture2D:
	var own: Texture2D = PixelArt.texture("lord", id)
	return own if own != null else PixelArt.icon(id)


static func tab_icon(id: String) -> Texture2D:
	for tab: Array in TABS:
		if tab[0] == id:
			return icon(String(tab[1]))
	return null


## 머리: 탭 다섯 (고른 탭 = 크고 밝은 창 이름, 이름 Title) · 새것이 있으면 붉은 점 · ✕. on_tab(id)
static func head(current: String, news: Array[String], on_tab: Callable, close_name: String, on_close: Callable) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.name = "Header"
	panel.custom_minimum_size.y = HEAD
	panel.add_theme_stylebox_override("panel", CozyTheme.tile(CozyTheme.PEACH, CozyTheme.edge(CozyTheme.PEACH), 4.0))
	var line := DayKit.row(DayKit.TIGHT)
	line.name = "HeaderRow"
	panel.add_child(line)
	for tab: Array in TABS:
		var id: String = tab[0]
		var on: bool = id == current
		var b: Button = DayKit.pick_card(on, on_tab.bind(id), "LordTab_" + id, CozyTheme.PAPER2)
		b.custom_minimum_size = Vector2(0, 38)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.size_flags_stretch_ratio = 1.25 if on else 1.0
		b.tooltip_text = "Tab · ← → 로 옆 창"
		var inside := DayKit.row(8)
		inside.alignment = BoxContainer.ALIGNMENT_CENTER
		inside.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		b.add_child(inside)
		inside.add_child(DayKit.picture(tab_icon(id), 32.0))
		var words: Label = DayKit.text(String(tab[2]), 20 if on else DayKit.HEAD, CozyTheme.INK if on else CozyTheme.INK2)
		words.name = "Title" if on else "Name"
		if on:
			GameTheme.title(words, 20)
		inside.add_child(words)
		if news.has(id) and not on:
			var dot := Panel.new()
			dot.name = "Dot"
			var red := StyleBoxFlat.new()
			red.bg_color = Color("f0334a")
			red.border_color = CozyTheme.PAPER
			red.set_border_width_all(2)
			red.set_corner_radius_all(7)
			dot.add_theme_stylebox_override("panel", red)
			dot.custom_minimum_size = Vector2(14, 14)
			dot.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
			inside.add_child(dot)
		DayKit.let_through(b)
		line.add_child(b)
	var shut: Button = DayKit.button("✕", "plain", on_close, close_name)
	shut.custom_minimum_size = Vector2(40, 38)
	shut.tooltip_text = "닫기 (Esc)"
	line.add_child(shut)
	return panel


# ── 사람 ──────────────────────────────────────────────

## 밤 전투에 서는 그림 이름 (없으면 "")
static func hero_id(run: RunState, id: String) -> String:
	if id == "lord":
		return "mirabel"
	var named: String = String(run.hunter(id).get("named", "")).trim_prefix("h_")
	named = "bran" if named == "brann" else named
	return named if named != "" and DarkHud.tex("hero/" + named) != null else ""


## 큰 얼굴 (그린 초상 · 조합 얼굴 · 관리인)
static func face(run: RunState, t: TerritoryLogic, id: String) -> Texture2D:
	if id == "lord":
		return load("res://assets/portraits/mirabel_smug.png")
	var h: Dictionary = run.hunter(id)
	if not h.is_empty():
		return PortraitArt.hunter(id, String(h.get("named", "")), String(h.get("job", "")))
	var c: Dictionary = (t.companions as Dictionary).get(id, {})
	if PixelArt.is_foreman(id, c):
		return PixelArt.foreman_bust(id, c)
	var fits: Array[String] = CompanionCards.fit_buildings(t, id)
	return PortraitArt.supervisor(id, String(c.get("master", "")), fits[0] if not fits.is_empty() else "")


## 얼굴 그림 하나: 그린 초상은 부드럽게, 도트는 또렷하게. 넘치는 것은 잘림
static func portrait(tex: Texture2D, box: Vector2) -> TextureRect:
	var pic := TextureRect.new()
	pic.name = "Art"
	pic.texture = tex
	pic.texture_filter = PortraitArt.filter_for(tex)
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pic.custom_minimum_size = box
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return pic


## 누를 수 있는 얼굴 칸 (고른 사람 = 노란 바탕)
static func face_button(tex: Texture2D, side: float, selected: bool, node_name: String, tip: String, on_press: Callable) -> Button:
	var b: Button = DayKit.pick_card(selected, on_press, node_name, CozyTheme.PAPER2)
	b.custom_minimum_size = Vector2(side, side)
	b.tooltip_text = tip
	b.clip_contents = true
	var pic: TextureRect = portrait(tex, Vector2.ZERO)
	pic.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 4)
	b.add_child(pic)
	return b


## 작은 그림 + 수 (카드 안의 HP · 공격 · 방어). best = 동료 가운데 가장 높음 (노란 바탕)
static func chip(stat_id: String, value: int, best: bool = false) -> PanelContainer:
	var look: Array = STATS[stat_id]
	var tint: Color = CozyTheme.LEMON if best else CozyTheme.PAPER
	var panel := PanelContainer.new()
	panel.name = "Chip_" + stat_id
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var style: StyleBoxTexture = CozyTheme.tile(tint, CozyTheme.HONEY if best else CozyTheme.LINE, 2.0)
	panel.add_theme_stylebox_override("panel", style)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var line := DayKit.row(3)
	line.alignment = BoxContainer.ALIGNMENT_CENTER
	panel.add_child(line)
	line.add_child(DayKit.picture(icon(String(look[0])), 16.0))
	line.add_child(DayKit.text(str(value), DayKit.BODY))
	return panel


## 능력치 [HP, 공격, 방어] (장비까지)
static func stats_of(run: RunState, id: String) -> Dictionary:
	var u: UnitData = run.unit_view(id)
	return {"HP": u.max_hp, "공격": u.attack, "방어": u.defense}


## 동료 가운데 가장 높은 값 {"HP": n, …} (둘 이상일 때만 뜻이 있음)
static func best_stats(run: RunState) -> Dictionary:
	var best: Dictionary = {"HP": 0, "공격": 0, "방어": 0}
	if run.hunter_list.size() < 2:
		return {"HP": 1 << 30, "공격": 1 << 30, "방어": 1 << 30}
	for h: Dictionary in run.hunter_list:
		var now: Dictionary = stats_of(run, String(h.id))
		for key: String in best:
			best[key] = maxi(int(best[key]), int(now[key]))
	return best


static func talent_icon(talent: String) -> Texture2D:
	var tex: Texture2D = DarkHud.tex("talents/" + talent) if talent != "" else null
	return tex if tex != null else PixelArt.icon("special")


static func skill_icon(skill_id: String) -> Texture2D:
	var tex: Texture2D = DarkHud.tex("skills/" + skill_id)
	return tex if tex != null else PixelArt.icon("special")


static func gear_icon(g: Dictionary) -> Texture2D:
	return ShopScreen.goods_icon({"kind": "gear", "id": String(g.id)})


## 무기 재질 → 테두리 색 (철 · 강철 · 드워프강)
static func tier_color(data: EquipmentData) -> Color:
	if data.slot == EquipmentData.Slot.ACCESSORY:
		return Color("e0a52e") if data.source == "boss" else Color("b07cd8")
	return [Color("9c9184"), Color("9c9184"), Color("4f8fd0"), Color("9a5fe0")][clampi(data.tier, 0, 3)]


# ── 그리기 ────────────────────────────────────────────

## 도트 상자: 어두운 테두리 · 바탕 · 위쪽 밝은 줄
static func box(ci: CanvasItem, r: Rect2, bg: Color, edge: Color, width: float = 2.0) -> void:
	ci.draw_rect(r, edge)
	ci.draw_rect(r.grow(-width), bg)
	ci.draw_rect(Rect2(r.position + Vector2(width, width), Vector2(r.size.x - width * 2.0, 2)), bg.lightened(0.2))


## 바느질 한 바퀴
static func stitch(ci: CanvasItem, r: Rect2, color: Color) -> void:
	var x: float = r.position.x
	while x < r.end.x - 4:
		for y: float in [r.position.y, r.end.y - 2]:
			ci.draw_rect(Rect2(x, y, 6, 2), color)
		x += 12.0
	var y2: float = r.position.y + 6
	while y2 < r.end.y - 6:
		for x2: float in [r.position.x, r.end.x - 2]:
			ci.draw_rect(Rect2(x2, y2, 2, 6), color)
		y2 += 12.0


## 같은 그림을 바둑판으로 깖
static func tile(ci: CanvasItem, tex: Texture2D, r: Rect2, dot: float, tint: Color = Color.WHITE) -> void:
	if tex == null:
		ci.draw_rect(r, CozyTheme.PAPER2)
		return
	var step: Vector2 = tex.get_size() * dot
	var y: float = r.position.y
	while y < r.end.y:
		var x: float = r.position.x
		while x < r.end.x:
			var part := Vector2(minf(step.x, r.end.x - x), minf(step.y, r.end.y - y))
			ci.draw_texture_rect_region(tex, Rect2(Vector2(x, y), part), Rect2(Vector2.ZERO, part / dot), tint)
			x += step.x
		y += step.y


## 서 있는 사람: 밤 전투의 도트 인물 (숨 쉬는 동작) → 영지 도트 → 얼굴 순서로 있는 것. 발이 아래 가운데에 닿음
class Figure extends Control:
	var dots: int = 2
	## 못 나감 (어둡게)
	var dim: bool = false
	var _hero: DarkActor
	var _tex: Texture2D
	var _frame: int = -1

	func setup(run: RunState, t: TerritoryLogic, id: String, p_dots: int) -> Figure:
		dots = p_dots
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		var hero: String = LordLook.hero_id(run, id)
		if hero != "":
			_hero = DarkActor.new(hero)
			_hero.t = float(absi(hash(id)) % 100) * 0.011  # 모두 같은 박자로 숨 쉬지 않게
		else:
			_tex = PixelArt.hunter(run.hunter(id))
			if _tex == null and run.hunter(id).is_empty():
				_tex = PixelArt.overseer(id, (t.companions as Dictionary).get(id, {})) if t != null else null
			if _tex == null:
				_tex = PixelArt.unit(id)
			if _tex == null:
				_tex = PortraitArt.hunter(id, String(run.hunter(id).get("named", "")), String(run.hunter(id).get("job", "")))
		texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST if _hero != null else PortraitArt.filter_for(_tex)
		return self

	func _process(delta: float) -> void:
		if _hero == null or not is_visible_in_tree():
			return
		_hero.t += delta
		if _hero.frame() != _frame:
			_frame = _hero.frame()
			queue_redraw()

	func _draw() -> void:
		var tint: Color = Color(0.45, 0.45, 0.55) if dim else Color.WHITE
		var at := Vector2(roundf(size.x / 2.0), size.y - 8.0)
		draw_set_transform(at, 0.0, Vector2(1.0, 0.28))
		draw_circle(Vector2.ZERO, 22.0 * dots, Color(0, 0, 0, 0.35))
		draw_set_transform(Vector2.ZERO)
		if _hero != null:
			draw_texture_rect_region(_hero.tex, Rect2(at - DarkActor.FOOT * dots, DarkActor.CELL * dots), _hero.source(false), tint)
		elif _tex != null:
			var s: float = float(dots + 1) if not PortraitArt.is_drawn(_tex) else 75.0 * dots / _tex.get_height()
			if _tex.get_height() <= PortraitArt.SIZE:
				s = float(dots + 2)
			var box_size: Vector2 = _tex.get_size() * s
			draw_texture_rect(_tex, Rect2((at - Vector2(box_size.x / 2.0, box_size.y)).round(), box_size), false, tint)
