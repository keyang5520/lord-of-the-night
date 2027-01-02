class_name LordBag
extends Control
## 인벤토리 = 펼친 가죽 가방 (screens.md 「영주 메뉴」): 왼쪽 = 덮개의 분류 탭 + 주머니 칸, 오른쪽 = 고른 물건의 꼬리표 (큰 그림 · 쓰임 · 값 · 끼울 사람).
## 물건 모으기 (entries)는 화면 없이도 됨. 끼우기 · 빼기는 GearRack의 것 그대로.
## 웹으로 치면 왼쪽 격자 + 오른쪽 상세의 마스터-디테일 화면.

const BAG_W: float = 690.0
const FLAP: float = 62.0
const COLUMNS: int = 6
const POCKETS: int = 24
const LEATHER: Color = Color("9a5c34")
const LEATHER_DARK: Color = Color("6b3a22")
const LEATHER_HI: Color = Color("c08048")
const INSIDE: Color = Color("53291c")
const THREAD: Color = Color("f0c98a")
## [id, 그림, 이름]
const KINDS: Array[Array] = [["all", "bag", "모두"], ["gear", "companion", "무기 · 장신구"], ["potion", "potion_small", "물약"], ["material", "hide", "재료"], ["treasure", "gold_ring", "귀한 것"]]
const SLOT_NAMES: Dictionary = {"weapon": "무기", "armor": "전용 아이템", "accessory": "장신구"}
const GROUP_NAMES: Dictionary = {"melee": "칼을 쓰는 사람", "ranged": "활을 쓰는 사람", "magic": "마법 도구를 쓰는 사람"}
## 비었을 때: 어디서 얻나
const WHERE: Dictionary = {"all": "밤 사냥에서 이기면 물건이 가방에 들어옵니다.\n낮에는 상점과 대장간에서 구할 수 있습니다.", "gear": "대장간에서 무기를 만들거나\n상점에서 오늘의 무기를 사 보세요.\n장신구는 밤의 보물 상자에서 나옵니다.",
	"potion": "상점에서 사거나\n밤 사냥의 보물 상자에서 얻습니다.", "material": "밤에 쓰러뜨린 적과 채집 자리에서 얻습니다.", "treasure": "밤의 보물 상자와 강한 적에게서 얻습니다.\n상점에 팔면 금화가 됩니다."}

var scene: TerritoryScene
## {tab, pick, scroll}: 창을 다시 그려도 남음 (LordMenu가 쥐고 있음)
var state: Dictionary
var _list: Array[Dictionary] = []
var _scroll: ScrollContainer


func setup(p_scene: TerritoryScene, p_state: Dictionary) -> LordBag:
	scene = p_scene
	state = p_state
	name = "LordBag"
	custom_minimum_size = LordLook.BODY
	size = LordLook.BODY
	_build()
	return self


# ── 가방 속 ───────────────────────────────────────────

## 가진 것 모두: {key, cat, icon, name, count, color, item · g · plan · own, wearer}
static func entries(run: RunState, t: TerritoryLogic) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for g: Dictionary in run.gear_rack.gear:
		var data: EquipmentData = GearRack.gear_data(g)
		out.append({"key": "gear:%d" % int(g.uid), "cat": "gear", "icon": LordLook.gear_icon(g), "name": run.gear_rack.gear_name(g), "count": 1,
			"color": LordLook.tier_color(data), "g": g, "wearer": run.gear_rack.gear_wearer(int(g.uid))})
	for h: Dictionary in run.hunter_list:
		var own: ExclusiveData = run.gear_rack.exclusive_of(String(h.id))
		if own != null:
			out.append({"key": "own:" + own.id, "cat": "gear", "icon": own.icon(), "name": own.display_name, "count": 1, "color": Color("d0a020"), "own": own, "wearer": String(h.id)})
	var counts: Dictionary = {}
	for source: Dictionary in [run.inventory, t.items]:
		for item_id: String in source:
			if int(source[item_id]) > 0:
				counts[item_id] = int(counts.get(item_id, 0)) + int(source[item_id])
	for want: String in ["potion", "material", "treasure"]:
		for item_id: String in counts:
			var path: String = "res://data/items/%s.tres" % item_id
			var item: ItemData = load(path) if ResourceLoader.exists(path) else null
			var cat: String = "material"
			if item != null:
				cat = {ItemData.Kind.CONSUMABLE: "potion", ItemData.Kind.VALUABLE: "treasure"}.get(item.kind, "material")
			if cat == want:
				out.append({"key": "item:" + item_id, "cat": cat, "icon": DayKit.goods(item_id), "name": Goods.title(item_id) if item == null else item.display_name, "count": int(counts[item_id]),
					"color": {"potion": Color("c8506a"), "material": Color("8d6a4a"), "treasure": Color("e0a52e")}[cat], "item": item, "id": item_id, "wearer": ""})
	for building_id: String in t.blueprints:
		var b: BuildingData = TerritoryLogic.building_data(building_id)
		out.append({"key": "plan:" + building_id, "cat": "treasure", "icon": PixelArt.icon("orders"), "name": (b.display_name if b != null else building_id) + " 설계도", "count": 1, "color": Color("4f8fd0"), "plan": building_id, "wearer": ""})
	return out


func _now(all: Array[Dictionary], tab: String) -> Array[Dictionary]:
	return all.filter(func(e: Dictionary) -> bool: return tab == "all" or e.cat == tab)


# ── 그리기 ────────────────────────────────────────────

func _build() -> void:
	var all: Array[Dictionary] = entries(scene.the_run, scene.terr)
	var tab: String = String(state.get("tab", "all"))
	_list = _now(all, tab)
	var at: int = _index()
	if not _list.is_empty():
		at = maxi(at, 0)
		state["pick"] = String(_list[at].key)
	var tabs := DayKit.row(DayKit.TIGHT)
	tabs.name = "BagTabs"
	tabs.position = Vector2(22, 14)
	add_child(tabs)
	for kind: Array in KINDS:
		var id: String = kind[0]
		var b: Button = DayKit.button("%s %d" % [kind[2], _now(all, id).size()], "tab", _pick_tab.bind(id), "BagTab_" + id)
		b.toggle_mode = true
		b.set_pressed_no_signal(id == tab)
		b.icon = LordLook.icon(String(kind[1]))
		b.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		b.add_theme_constant_override("icon_max_width", 16)
		b.custom_minimum_size = Vector2(112, 36)
		tabs.add_child(b)
	_scroll = ScrollContainer.new()
	_scroll.name = "BagScroll"
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.position = Vector2(18, FLAP + 12)
	_scroll.size = Vector2(BAG_W - 30, LordLook.BODY.y - FLAP - 30)
	add_child(_scroll)
	var grid := GridContainer.new()
	grid.name = "BagGrid"
	grid.columns = COLUMNS
	grid.add_theme_constant_override("h_separation", 4)
	grid.add_theme_constant_override("v_separation", 4)
	_scroll.add_child(grid)
	var cells: int = maxi(ceili(_list.size() / float(COLUMNS)) * COLUMNS, POCKETS)
	for i in cells:
		var pocket := Pocket.new()
		if i < _list.size():
			var e: Dictionary = _list[i]
			pocket.fill(e, i == at, _wearer_face(String(e.wearer)))
			pocket.pressed.connect(_pick.bind(String(e.key)))
			var tip: String = "[b]%s[/b]\n%s" % [e.name, use_text(e)]
			scene.tip_on(pocket, String(e.key), func() -> String: return tip)
		grid.add_child(pocket)
	_scroll.set_deferred("scroll_vertical", int(state.get("scroll", 0)))
	_detail(_list[at] if not _list.is_empty() else {}, tab)


func _index() -> int:
	for i in _list.size():
		if String(_list[i].key) == String(state.get("pick", "")):
			return i
	return -1


func _pick_tab(id: String) -> void:
	state["tab"] = id
	state["scroll"] = 0
	state.erase("pick")
	scene.lord_menu.refresh()


func _pick(key: String) -> void:
	state["pick"] = key
	state["scroll"] = _scroll.scroll_vertical
	scene.lord_menu.refresh()


## 위 · 아래 키: 앞 · 다음 물건
func step(delta: int) -> void:
	if not _list.is_empty():
		_pick(String(_list[posmod(_index() + delta, _list.size())].key))


func _wearer_face(id: String) -> Texture2D:
	return LordLook.face(scene.the_run, scene.terr, id) if id != "" and (id == "lord" or not scene.the_run.hunter(id).is_empty()) else null


func _draw() -> void:
	LordLook.box(self, Rect2(0, 0, BAG_W, size.y), LEATHER, LordLook.DARK, 4.0)
	draw_rect(Rect2(4, size.y - 16, BAG_W - 8, 12), LEATHER_DARK)
	draw_rect(Rect2(10, FLAP + 4, BAG_W - 20, size.y - FLAP - 14), INSIDE)
	draw_rect(Rect2(10, FLAP + 4, BAG_W - 20, 6), INSIDE.darkened(0.45))  # 덮개 그늘
	LordLook.box(self, Rect2(4, 4, BAG_W - 8, FLAP), LEATHER_HI, LEATHER_DARK, 3.0)
	LordLook.stitch(self, Rect2(12, 9, BAG_W - 24, FLAP - 10), THREAD)
	LordLook.stitch(self, Rect2(4, FLAP + 10, 5, size.y - FLAP - 26), THREAD)
	for x: float in [BAG_W - 32]:  # 놋쇠 버클
		LordLook.box(self, Rect2(x, 18, 18, 30), Color("e8b53c"), LordLook.DARK, 3.0)
		draw_rect(Rect2(x + 6, 24, 6, 18), LEATHER_DARK)


# ── 오른쪽 꼬리표 ─────────────────────────────────────

func _detail(e: Dictionary, tab: String) -> void:
	var panel := PanelContainer.new()
	panel.name = "BagDetail"
	panel.position = Vector2(BAG_W + 10, 0)
	panel.size = Vector2(LordLook.BODY.x - BAG_W - 10, LordLook.BODY.y)
	panel.add_theme_stylebox_override("panel", CozyTheme.tile(CozyTheme.PAPER, CozyTheme.HONEY, 14.0))
	add_child(panel)
	var col := DayKit.column(10)
	panel.add_child(col)
	if e.is_empty():
		var none: VBoxContainer = DayKit.empty(String(WHERE[tab]), LordLook.icon("bag"))
		none.size_flags_vertical = Control.SIZE_EXPAND_FILL
		var title := DayKit.text("아직 비어 있습니다", DayKit.HEAD)
		title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		none.add_child(title)
		none.move_child(title, 1)
		col.add_child(none)
		if tab != "material":
			col.add_child(_shop_button("buy", "상점 가기"))
		return
	var head := DayKit.row(12)
	col.add_child(head)
	var frame: PanelContainer = DayKit.slot(e.icon as Texture2D, 104.0, CozyTheme.PAPER2)
	frame.add_theme_stylebox_override("panel", CozyTheme.tile(CozyTheme.PAPER2, e.color as Color, 4.0))
	head.add_child(frame)
	var words := DayKit.column(6)
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(words)
	var title2 := DayKit.text(String(e.name), 20, CozyTheme.INK, 200.0)
	title2.name = "BagName"
	words.add_child(title2)
	var tags := HFlowContainer.new()
	tags.add_child(DayKit.badge(kind_text(e), CozyTheme.LEMON))
	if int(e.count) > 1:
		tags.add_child(DayKit.badge("%d개" % int(e.count)))
	words.add_child(tags)
	if e.has("g"):
		_gear_detail(col, e)
		return
	col.add_child(DayKit.text(use_text(e), DayKit.BODY, CozyTheme.INK, 320.0))
	if e.has("own"):
		_worn_row(col, String(e.wearer), "전용이라 다른 사람은 못 낍니다")
		return
	if e.has("id"):
		_item_detail(col, e)
		return
	_gap(col)
	var go: Button = DayKit.button("지으러 가기", "main", func() -> void:
		scene.lord_menu.close()
		scene.tabs.open("build"), "BagBuild")
	col.add_child(go)


## 쓰임새 한 문장 (만든 사람용 메모는 뺌)
static func use_text(e: Dictionary) -> String:
	if e.has("own"):
		var own: ExclusiveData = e.own
		return own.effect + "\n" + own.skill_line()
	if e.has("plan"):
		return "이 건물을 영지에 하나 지을 수 있습니다."
	if e.has("g"):
		var data: EquipmentData = GearRack.gear_data(e.g)
		if data.slot == EquipmentData.Slot.ACCESSORY:
			return String(RunState.TRINKET_TEXT.get(data.option, ""))
		return "%s에게 맞는 무기입니다." % GROUP_NAMES.get(data.group, "동료")
	var item: ItemData = e.get("item")
	var said: String = String(ShopScreen.USES.get(String(e.id), ""))
	return StatusScreen.plain_text(item.description) if item != null and item.description != "" else said


static func kind_text(e: Dictionary) -> String:
	if e.has("own"):
		return "전용 아이템"
	if e.has("plan"):
		return "설계도"
	if e.has("g"):
		return String(SLOT_NAMES[GearRack.slot_key(GearRack.gear_data(e.g))])
	return String({"potion": "밤에 쓰는 물건", "material": "재료", "treasure": "귀한 것"}[e.cat])


## 장비: 공격 막대 · 지금 누가 · 누가 낄까 (얼굴을 누르면 바로 끼움, 낀 사람을 누르면 뺌)
func _gear_detail(col: VBoxContainer, e: Dictionary) -> void:
	var run: RunState = scene.the_run
	var g: Dictionary = e.g
	var data: EquipmentData = GearRack.gear_data(g)
	if data.slot == EquipmentData.Slot.WEAPON:
		var line := DayKit.row()
		line.add_child(DayKit.picture(LordLook.icon("companion"), 32.0))
		line.add_child(DayKit.text("공격 +%d" % (data.attack + int(g.plus)), DayKit.TITLE))
		line.add_child(DayKit.bar(data.attack + int(g.plus), 15.0, CozyTheme.ROSE, 12.0))
		col.add_child(line)
	col.add_child(DayKit.text(use_text(e), DayKit.BODY, CozyTheme.INK, 320.0))
	if String(g.element) != "":
		col.add_child(DayKit.badge("속성: " + BattleTypes.element_name(BattleTypes.ELEMENT_IDS[g.element]), CozyTheme.SKY))
	_gap(col)
	col.add_child(HSeparator.new())
	col.add_child(DayKit.section("누가 낄까요", "", "누르면 바로 바뀜"))
	var flow := HFlowContainer.new()
	flow.name = "BagWearers"
	flow.add_theme_constant_override("h_separation", 6)
	flow.add_theme_constant_override("v_separation", 6)
	col.add_child(flow)
	var uid: int = int(g.uid)
	var ids: Array[String] = ["lord"]
	ids.append_array(CompanionCards.hunter_ids(run))
	for id: String in ids:
		if not Units.exists(id):
			continue
		var why: String = run.gear_rack.equip_block_reason(id, g)
		if why != "" and id != "lord":
			continue
		var on: bool = String(e.wearer) == id
		flow.add_child(_wearer_cell(id, g, on, why, func() -> void:
			if on:
				run.gear_rack.unequip(id, GearRack.slot_key(data))
			else:
				run.gear_rack.equip(id, uid)
			scene.refresh()))
	if flow.get_child_count() == 0:
		col.add_child(DayKit.text("아직 이 무기를 쓸 동료가 없습니다.", DayKit.BODY, CozyTheme.INK2, 320.0))


func _wearer_cell(id: String, g: Dictionary, on: bool, why: String, act: Callable) -> Button:
	var run: RunState = scene.the_run
	var b: Button = DayKit.pick_card(on, act, "Wear_" + id, CozyTheme.PAPER2)
	b.custom_minimum_size = Vector2(76, 104)
	b.disabled = why != ""
	var box := DayKit.column(0)
	box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 5)
	b.add_child(box)
	var pic: TextureRect = LordLook.portrait(LordLook.face(run, scene.terr, id), Vector2(50, 52))
	box.add_child(pic)
	var who: String = "미라벨" if id == "lord" else String(run.hunter(id).name)
	var words: Array = [[who, CozyTheme.INK]]
	if why != "":
		words.append(["못 낌", CozyTheme.BAD])
		b.tooltip_text = "은 무기는 미라벨이 쥘 수 없습니다" if why.begins_with("은 무기") else why
	elif on:
		words.append(["끼는 중", CozyTheme.GOOD])
		b.tooltip_text = "누르면 뺍니다"
	else:
		var diff: int = run.gear_rack.preview_gear(id, int(g.uid)).attack - run.unit_view(id).attack
		words.append(["공격 %+d" % diff if diff != 0 else "끼우기", DayKit.change_color(diff) if diff != 0 else CozyTheme.INK2])
		b.tooltip_text = "%s에게 끼웁니다" % who
	for w: Array in words:
		var label := DayKit.text(String(w[0]), DayKit.NOTE, w[1])
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		box.add_child(label)
	DayKit.let_through(b)
	return b


func _worn_row(col: VBoxContainer, id: String, note: String) -> void:
	_gap(col)
	var row := DayKit.row()
	col.add_child(row)
	row.add_child(LordLook.portrait(_wearer_face(id), Vector2(56, 60)))
	var words := DayKit.column(2)
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	words.add_child(DayKit.text("%s · 끼는 중" % String(scene.the_run.hunter(id).name), DayKit.HEAD, CozyTheme.GOOD))
	words.add_child(DayKit.text(note, DayKit.NOTE, CozyTheme.INK2))
	row.add_child(words)


## 물건: 쓰는 때 · 얻는 곳 · 파는 값
func _item_detail(col: VBoxContainer, e: Dictionary) -> void:
	var item: ItemData = e.get("item")
	if item != null and e.cat == "potion":
		var row := DayKit.row()
		row.add_child(DayKit.picture(PixelArt.icon("fatigue"), 32.0))
		row.add_child(DayKit.text("밤 사냥에 저절로 가져갑니다", DayKit.BODY, CozyTheme.INK2))
		col.add_child(row)
	var lines: Array[Array] = MaterialSources.lines(scene.terr, String(e.id))
	if not lines.is_empty():
		col.add_child(DayKit.section("얻는 곳"))
		for line: Array in lines.slice(0, 4):
			var row2 := DayKit.row()
			if String(line[0]) != "":
				row2.add_child(DayKit.badge(String(line[0]), CozyTheme.LILAC if line[0] == "밤" else CozyTheme.MINT))
			row2.add_child(DayKit.text(String(line[1]), DayKit.BODY, CozyTheme.INK if line[2] else CozyTheme.INK2, 270.0))
			col.add_child(row2)
	_gap(col)
	var sells: bool = scene.terr.shop.sell_entries().any(func(s: Dictionary) -> bool: return String(s.id) == String(e.id) and int(s.have) > 0)
	if sells and e.cat == "treasure":
		col.add_child(_shop_button("sell", "상점에 팔러 가기"))


func _shop_button(tab: String, words: String) -> Button:
	var b: Button = DayKit.button(words, "main", func() -> void:
		scene.lord_menu.close()
		TownWindows.open_shop(scene, tab), "BagShop")
	b.disabled = not scene.terr.shop.is_open()
	if b.disabled:
		b.text = "상점은 지금 닫혀 있습니다"
	return b


func _gap(col: VBoxContainer) -> void:
	var gap := Control.new()
	gap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(gap)


## 주머니 한 칸 (이름 Cell_<종류>_<id>): 큰 그림 · 이름 · 수 · 등급 색 테두리 · 낀 사람 얼굴. 빈 칸도 바느질한 주머니
class Pocket extends Button:
	const SIZE: Vector2 = Vector2(106, 108)
	var _e: Dictionary = {}
	var _on: bool = false
	var _face: Texture2D

	func _init() -> void:
		custom_minimum_size = SIZE
		focus_mode = Control.FOCUS_NONE
		disabled = true
		mouse_filter = Control.MOUSE_FILTER_PASS
		texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		for state_name: String in ["normal", "hover", "pressed", "disabled", "focus"]:
			add_theme_stylebox_override(state_name, StyleBoxEmpty.new())

	func fill(e: Dictionary, on: bool, face: Texture2D) -> void:
		_e = e
		_on = on
		_face = face
		name = "Cell_" + String(e.key).replace(":", "_")
		disabled = false
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		if face != null:
			var pic: TextureRect = LordLook.portrait(face, Vector2.ZERO)
			pic.name = "WearerFace"
			pic.size = Vector2(36, 38)
			pic.position = Vector2(SIZE.x - 42, SIZE.y - 66)
			add_child(pic)

	func _draw() -> void:
		var r := Rect2(Vector2.ZERO, SIZE)
		if _e.is_empty():
			LordLook.box(self, r.grow(-2), Color("643526"), Color("41200f"), 3.0)
			LordLook.stitch(self, r.grow(-10), Color("8a5236"))
			return
		var hot: bool = is_hovered()
		var wall: Color = Color("fff0b0") if _on else (Color("f6ddb0") if hot else Color("ecca94"))
		LordLook.box(self, r.grow(-1), wall, LordLook.GOLD if _on else (_e.color as Color), 4.0)
		if _on:
			draw_rect(r.grow(-1), LordLook.DARK, false, 1.0)
		var icon_box := Rect2(Vector2((SIZE.x - 64.0) / 2.0 - (10.0 if _face != null else 0.0), 10), Vector2(64, 64))
		ShopLook.rimmed(self, _e.icon as Texture2D, icon_box, Color("fff8e6"))
		draw_rect(Rect2(5, SIZE.y - 28, SIZE.x - 10, 23), Color("6b3a22"))
		var font: Font = get_theme_default_font()
		draw_string(font, Vector2(8, SIZE.y - 11), ShopLook.fit(font, String(_e.name), SIZE.x - 16, 13), HORIZONTAL_ALIGNMENT_CENTER, SIZE.x - 16, 13, Color("fff4dc"))
		if int(_e.count) > 1:
			var words: String = str(int(_e.count))
			var w: float = font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x + 12.0
			draw_rect(Rect2(SIZE.x - 7 - w, 7, w, 21), Color(LordLook.DARK, 0.85))
			draw_string(font, Vector2(SIZE.x - 1 - w, 23), words, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color.WHITE)
