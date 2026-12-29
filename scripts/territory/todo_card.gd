class_name TodoCard
extends RefCounted
## 할 일 상자의 짜임: 급한 붉은 줄 → 지금 할 하나 (큰 카드) → 「그 밖에 n」 (접힘) → 「내일: …」 한 줄.
## 줄 하나하나는 territory_scene.todo_row가 만들고, 여기는 틀 · 심부름 카드 · 접기 · 넘기기를 멈출 일만. 접힘은 화면 설정 todo_more.

const LAMP: String = "res://assets/pixel/ui/lamp_mark.png"
const BELL: String = "res://assets/pixel/ui/bell_mark.png"
const INNER: float = TerritoryHud.SIDE_INNER - 24.0


## 카드 하나 (안쪽 세로 칸을 돌려줌). hot = 지금 할 일 색
static func card(box: Container, node_name: String, tag: String, icon: String) -> VBoxContainer:
	var frame := PanelContainer.new()
	frame.name = node_name
	frame.add_theme_stylebox_override("panel", CozyTheme.tile(CozyTheme.LEMON, CozyTheme.WOOD, 8.0))
	box.add_child(frame)
	var inner := VBoxContainer.new()
	inner.name = "Inner"
	inner.add_theme_constant_override("separation", 4)
	frame.add_child(inner)
	var head := HBoxContainer.new()
	head.name = "Head"
	head.add_theme_constant_override("separation", 6)
	inner.add_child(head)
	var pic := TextureRect.new()
	pic.texture = load(icon) if ResourceLoader.exists(icon) else CozyTheme.mark("star", CozyTheme.ROSE)
	pic.custom_minimum_size = Vector2(32, 32)
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	head.add_child(pic)
	var l: Label = note(head, "Tag", tag, 13, CozyTheme.INK2)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return inner


static func note(box: Container, node_name: String, text: String, font: int = 13, color: Color = CozyTheme.INK2) -> Label:
	var l := Label.new()
	l.name = node_name
	l.text = text
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(120, 0)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_size_override("font_size", font)
	l.add_theme_color_override("font_color", color)
	box.add_child(l)
	return l


## 카드 안의 메인 줄: 이름은 크게 접히지 않고 줄바꿈, ♥는 뺌
static func enlarge(row: Button) -> void:
	CozyTheme.style_button(row, CozyTheme.PAPER2, 3.0)
	row.custom_minimum_size.y = 36
	var line: HBoxContainer = row.get_node("Row")
	(line.get_child(0) as Label).visible = false
	(line.get_node("Left") as Label).add_theme_font_size_override("font_size", 17)
	(line.get_node("Right") as Label).add_theme_font_size_override("font_size", 13)


## 심부름 카드: 누르면 세바스가 둘 중 하나를 물음 (ErrandScene). 정하면 카드가 사라짐
static func errand(scene: TerritoryScene, box: Container, row: Dictionary) -> void:
	var inner: VBoxContainer = card(box, "ErrandCard", "오늘 하나만", BELL)
	var line: Button = TodoSide.todo_row(scene, inner, "ErrandTodo", "세바스에게 시킬 일", "고르기", CozyTheme.GRAPE, func() -> void: ErrandScene.open(scene),
		"하나를 시키면 다른 하나는 못 합니다. 결과는 오늘 밤이나 내일 새벽에 보입니다.\n18:00까지 말씀이 없으면 세바스가 숨기는 쪽을 합니다")
	enlarge(line)
	note(inner, "ErrandPair", "%s / %s" % [row.a.title, row.b.title], 14, CozyTheme.INK)


## 어젯밤 가져온 것으로 오늘 할 수 있게 된 일 (전용 아이템 → 연구, 하나만). 할 일이 없으면 안 보임
static func night_loot(scene: TerritoryScene, box: Container) -> void:
	var made: Dictionary = loot_use(scene.the_run)
	if made.is_empty():
		return
	TodoSide.todo_row(scene, box, "LootTodo", "어젯밤의 짐 · %s" % made.what, "%s ›" % made.use, CozyTheme.LEAF,
		(func() -> void: TownWindows.open_smithy(scene, "exclusive")) if made.kind == "smithy" else (func() -> void: TownWindows.open_research(scene)), "%s: 어젯밤 가져온 것으로 지금 할 수 있습니다" % made.use)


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


## 「그 밖에 n」 줄. more가 비었으면 안 보임
static func fold(scene: TerritoryScene, box: Container, more: VBoxContainer) -> void:
	var n: int = 0
	for child: Node in more.get_children():
		n += int(child is Button or child is PanelContainer)
	if n == 0:
		more.visible = false
		return
	var open: bool = bool(scene.pref("todo_more", false))
	more.visible = open
	var b := Button.new()
	b.name = "TodoMoreToggle"
	b.text = "할 일 %d개 더  %s" % [n, "▴" if open else "▾"]
	b.flat = true
	b.focus_mode = Control.FOCUS_NONE
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.add_theme_font_size_override("font_size", 13)
	CozyTheme.ink_button(b)
	b.tooltip_text = "급하지 않은 일입니다. 누르면 펼치기 · 접기"
	b.pressed.connect(func() -> void:
		scene.set_pref("todo_more", not open)
		TodoSide.refresh_todos(scene))
	box.add_child(b)
	box.move_child(b, more.get_index())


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
