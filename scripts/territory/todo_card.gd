class_name TodoCard
extends RefCounted
## 할 일 판의 짜임: 지금 할 일 하나 (등불 · 이름 · 어디 · [가기]) → 짧은 줄들 (그림 + 글) → 「할 일 n개 더」. 다 합쳐 다섯 줄 안.
## 판 안에 네모 칸을 더 넣지 않고 여백과 그림으로 가름. 줄 하나하나는 TodoSide.todo_row. 펼침은 화면 설정 todo_more.

const LAMP: String = "res://assets/pixel/ui/lamp_mark.png"
const BELL: String = "res://assets/pixel/ui/bell_mark.png"
## 판 안쪽 너비와 글 크기 셋 (이름 · 본문 · 덧붙임)
const WIDE: float = TerritoryHud.SIDE_INNER
const HEAD: int = 15
const TEXT: int = 13
const SMALL: int = 13
## 접었을 때 지금 할 일 밑에 보이는 줄 수
const ROWS: int = 4
## 줄 이름 → 그림 (앞 글자가 맞는 첫 것). 없으면 orders
const ICONS: Array[Array] = [
	["Threat", "fear"], ["Lie", "servants"], ["Wanted", "servants"], ["SideTodo_sq_n", "sword"], ["SideTodo_sq_rc", "servants"], ["SideTodo", "orders"], ["Contract", "gold"],
	["Tithe", "suspicion"], ["Audit", "suspicion"], ["Bread", "food"], ["Bet", "gold"], ["GuildRoom", "companion"], ["Mate", "heart"], ["Road", "dispatch"],
	["Land", "place"], ["Study", "quill"], ["Loot", "material"], ["Errand", "house"], ["MainLeft", "star"],
]


static func icon_for(node_name: String) -> Texture2D:
	for pair: Array in ICONS:
		if node_name.begins_with(pair[0]):
			if pair[1] == "star":
				return CozyTheme.mark("star", CozyTheme.HONEY)
			return QuestLook.icon(pair[1]) if pair[1] in ["sword", "heart", "place", "quill"] else PixelArt.icon(pair[1])
	return PixelArt.icon("orders")


## 지금 할 일의 세로 칸 (안쪽 칸을 돌려줌). 이름 줄은 todo_row → enlarge, 그 밑에 어디 · 언제, 맨 아래 go
static func now(box: Container) -> VBoxContainer:
	var inner: VBoxContainer = DayKit.column(3)
	inner.name = "NowCard"
	box.add_child(inner)
	return inner


static func note(box: Container, node_name: String, text: String, font: int = TEXT, color: Color = CozyTheme.INK2) -> Label:
	var l: Label = QuestLook.words(text, font, color, WIDE)
	l.name = node_name
	box.add_child(l)
	return l


## 눌러 갈 곳이 없는 한 줄 (내일 올 일 · 남작의 눈): 그림 + 작은 글, 넘치면 마우스를 올려 봄
static func info(box: Container, node_name: String, art: Texture2D, text: String) -> void:
	var line: HBoxContainer = DayKit.row(6)
	line.name = node_name
	line.custom_minimum_size.y = 22.0
	line.tooltip_text = text
	line.mouse_filter = Control.MOUSE_FILTER_PASS
	line.add_child(DayKit.picture(art, 18.0))
	var l: Label = DayKit.text(text, SMALL, CozyTheme.INK2)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.clip_text = true
	l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	line.add_child(l)
	box.add_child(line)


## 줄 → 지금 할 일의 이름 줄: 등불 32 + 이름 (이 판에서 하나뿐인 큰 글, 길면 두 줄). 오른쪽 값은 [가기] 줄로 옮김
static func enlarge(row: Button, icon: String = LAMP) -> void:
	var line: HBoxContainer = row.get_node("Row")
	line.offset_left = 0
	line.offset_right = 0
	line.add_theme_constant_override("separation", 8)
	var pic: TextureRect = line.get_child(0)
	pic.texture = load(icon)
	pic.custom_minimum_size = Vector2(32, 32)
	var l: Label = line.get_node("Left")
	l.clip_text = false
	l.text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING
	l.text = ShopLook.wrap_words(ThemeDB.fallback_font, l.text, WIDE - 42.0, HEAD)
	l.add_theme_font_size_override("font_size", HEAD)
	(line.get_node("Right") as Label).visible = false
	row.custom_minimum_size.y = maxf(36.0, l.get_combined_minimum_size().y)


## 지금 할 일 맨 아래: 진행 … [가기] (이름 줄을 누른 것과 같음)
static func go(inner: VBoxContainer, row: Button) -> void:
	var line: HBoxContainer = DayKit.row(6)
	inner.add_child(line)
	var right: String = (row.get_node("Row/Right") as Label).text
	var said: Label = DayKit.text("" if right.ends_with("›") else right, SMALL, CozyTheme.LEAF)
	said.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.add_child(said)
	if row.mouse_filter == Control.MOUSE_FILTER_IGNORE:
		return  # 꼭 따라가기 동안에는 고리 쪽만 누름
	var b: Button = DayKit.button(String(row.get_meta("go", "가기")), "main", func() -> void: row.pressed.emit(), "MainGo")
	b.add_theme_font_size_override("font_size", TEXT)
	b.custom_minimum_size = Vector2(72, 28)
	CozyTheme.style_button(b, CozyTheme.MINT, 4.0)
	line.add_child(b)


## 심부름: 정하면 사라짐. first = 지금 할 일 자리에 크게, 아니면 짧은 줄
static func errand(scene: TerritoryScene, box: Container, row: Dictionary, first: bool) -> void:
	var inner: Container = now(box) if first else box
	var line: Button = TodoSide.todo_row(scene, inner, "ErrandTodo", "세바스에게 시킬 일", "고르기", CozyTheme.GRAPE, func() -> void: ErrandScene.open(scene),
		"%s / %s\n하나를 시키면 다른 하나는 못 합니다. 결과는 오늘 밤이나 내일 새벽에 보입니다.\n18:00까지 말씀이 없으면 세바스가 숨기는 쪽을 합니다" % [row.a.title, row.b.title])
	if not first:
		return
	enlarge(line, BELL)
	line.set_meta("go", "고르기")
	(line.get_node("Row/Right") as Label).text = "오늘 하나만"
	note(inner, "ErrandPair", "%s / %s" % [row.a.title, row.b.title])
	go(inner, line)


## 어젯밤 가져온 것으로 오늘 할 수 있게 된 일 (전용 아이템 → 연구, 하나만). 할 일이 없으면 안 보임
static func night_loot(scene: TerritoryScene, box: Container) -> void:
	var made: Dictionary = loot_use(scene.the_run)
	if made.is_empty():
		return
	TodoSide.todo_row(scene, box, "LootTodo", String(made.use) + (" 만들기" if made.kind == "smithy" else ""), "새 재료", CozyTheme.LEAF,
		(func() -> void: TownWindows.open_smithy(scene, "exclusive")) if made.kind == "smithy" else (func() -> void: TownWindows.open_research(scene)), "어젯밤 가져온 것 (%s)으로 지금 할 수 있습니다" % made.what)


## {kind: smithy · research, what 가져온 것, use 할 수 있는 일}. 없으면 {}
static func loot_use(run: RunState) -> Dictionary:
	var t: TerritoryLogic = run.territory
	var gained: Dictionary = run.last_night.get("gained", {})
	for item: ExclusiveData in run.gear_rack.exclusive_list():
		if (item.owner != OpeningQuest.BRAM or run.opening.is_done("p_necklace")) and run.gear_rack.exclusive_block_reason(item) == "":
			return {"kind": "smithy", "what": item.core, "use": item.display_name}
	if t.research.current != "":
		return {}
	for id: String in ResearchLogic.order():
		if not t.research.can_start(t, id):
			continue
		for key: String in ResearchLogic.data(id).cost:
			if int(gained.get(key, 0)) > 0 and not key in ["wood", "stone", "gold"]:
				return {"kind": "research", "what": Goods.title(key), "use": "연구 「%s」" % ResearchLogic.data(id).display_name}
	return {}


## 「할 일 n개 더」: 급한 줄 (hot)은 늘 보이고, 나머지 (more)는 다섯 줄을 채울 만큼만. 넘치는 것은 눌러서 펼침
static func fold(scene: TerritoryScene, box: Container, hot: Container, more: VBoxContainer) -> void:
	var room: int = maxi(ROWS - hot.get_child_count(), 0)
	var extra: int = more.get_child_count() - room
	var open: bool = bool(scene.pref("todo_more", false))
	if extra > 0 and not open:
		for i in range(room, more.get_child_count()):
			(more.get_child(i) as Control).visible = false
	more.visible = more.get_child_count() > 0 and (open or room > 0 or extra <= 0)
	if extra <= 0:
		return
	var b := Button.new()
	b.name = "TodoMoreToggle"
	b.text = "접기" if open else "할 일 %d개 더" % extra
	b.flat = true
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.add_theme_font_size_override("font_size", SMALL)
	CozyTheme.ink_button(b)
	b.tooltip_text = "급하지 않은 일입니다. 누르면 펼치기 · 접기"
	b.pressed.connect(func() -> void:
		scene.set_pref("todo_more", not open)
		TodoSide.refresh_todos(scene))
	box.add_child(b)


# ── 낮 넘기기가 멈출 새 일 ──────────────────────────────

## 지금 낮에 열려 있는 일들 (감는 동안 새 것이 생기면 멈춤)
static func open_things(run: RunState) -> Dictionary:
	var t: TerritoryLogic = run.territory
	var out: Dictionary = {"wait": t.gate.waiting()}
	var row: Dictionary = SebasErrand.open_row(run)
	if not row.is_empty():
		out["errand:" + String(row.id)] = 1
	var who: Dictionary = LieThread.today(run)
	if not who.is_empty():
		out["lie:%s" % who.get("id", "")] = 1
	var d: DayScenes = t.day_scenes
	if d.bet_running():
		out["bet"] = 1
	if not d.bread.is_empty():
		out["bread"] = 2 if bool(d.bread.found) else 1
	if not d.mate.is_empty():
		out["mate"] = 1
	return out


static func new_thing(before: Dictionary, now: Dictionary) -> bool:
	for key: String in now:
		if int(now[key]) > int(before.get(key, 0)):
			return true
	return false


## 넘기기 확인 창에 보일, 지나치게 되는 것
static func skip_lines(run: RunState) -> Array[String]:
	var out: Array[String] = ["18:00에 멈춥니다. 새 사람이나 일이 생기면 거기서 멈춥니다."]
	if not SebasErrand.open_row(run).is_empty():
		out.append("세바스가 분부를 기다립니다. 말씀이 없으시면 숨기는 쪽을 제 판단대로 하겠습니다.")
	var who: Dictionary = LieThread.today(run)
	if not who.is_empty():
		out.append("기다리는 사람: %s" % String(who.todo))
	if run.territory.gate.waiting() > 0:
		out.append("갈림길에서 %d명이 면접을 기다립니다." % run.territory.gate.waiting())
	return out
