class_name LieUi
extends RefCounted
## 「거짓말 한 줄기」를 영지 화면에 붙이는 곳 (LieThread): 1일 저녁 핑계 창 · 할 일 줄 · 지도 위 사람 누르기 · 말풍선 · 문 앞의 가족 · 해 질 녘.

const VISIT_KEY: String = "visit"
## 9 ~ 10일 문 앞의 사람 (LateDays 이름 → [그림, 문에서 떨어진 칸])
const LATE_CAST: Dictionary = {
	"after": [["niko", Vector2(0, 1.9)]], "door": [["residents/farmer", Vector2(0, 1.9)]],
	"eyes": [["doctor", Vector2(0, 1.9)]],
}
## 지금 장면을 만든 것: 단계표의 함수들이 부르므로 장면이 끝날 때까지 들고 있음
static var _maker: LieScenes = null


static func now() -> Dictionary:
	return LieThread.today(GameStore.now.run)


# ── 1일 저녁: 핑계 ─────────────────────────────────────

## [출발한다] 자리에서 핑계를 고르게 함. 고를 차례가 아니면 false (그대로 출발)
static func ask_alibi(scene: TerritoryScene, then: Callable) -> bool:
	var run: RunState = GameStore.now.run
	if not LieThread.alibi_due(run):
		return false
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	var face := TextureRect.new()
	face.name = "AlibiFace"
	face.texture = Portraits.texture("cough")
	face.custom_minimum_size = Vector2(280, 300)
	face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	face.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	face.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	row.add_child(face)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.alignment = BoxContainer.ALIGNMENT_CENTER
	list.add_theme_constant_override("separation", 4)
	row.add_child(list)
	for id: String in LieThread.ALIBIS:
		var b := Button.new()
		b.name = "Alibi_" + id
		b.text = String(LieThread.ALIBI[id].pick)
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = Vector2(300, 44)
		b.add_theme_font_size_override("font_size", 16)
		CozyTheme.style_button(b, CozyTheme.PEACH, 8.0)
		b.mouse_entered.connect(func() -> void: face.texture = Portraits.texture({"sick": "cough", "pray": "troubled", "sleep": "yawn"}[id]))
		b.pressed.connect(func() -> void:
			ConfirmBox.close_any()
			var line: String = LieThread.pick_alibi(run, id)
			scene.add_event(line)
			then.call())
		list.add_child(b)
		var word := Label.new()
		word.text = "세바스: %s" % LieThread.ALIBI[id].sebas
		word.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		word.add_theme_font_size_override("font_size", 13)
		word.add_theme_color_override("font_color", CozyTheme.INK2)
		list.add_child(word)
	var box: ConfirmBox = ConfirmBox.ask("세바스: 「마을에서 물으면, 오늘 밤 아가씨는 어디 계신 걸로 할까요?」", ["고른 말은 일지에 남습니다. 누가 다시 물으면, 같은 말을 하십시오."], Callable(), Callable(),
		{"no_only": true, "no_name": "AlibiBack", "no_text": "아직 안 나간다", "locked": EveningFlow.must_depart(scene), "width": 660, "extra": [row, PortalSide.portal_info(scene)]})
	box.no_button.visible = not EveningFlow.must_depart(scene)
	return true


# ── 낮: 오늘의 사람 ────────────────────────────────────

static func todos(scene: TerritoryScene, box: Container) -> void:
	if scene.day_done:
		return
	var who: Dictionary = now()
	if who.is_empty():
		return
	TodoSide.todo_row(scene, box, "LieTodo", String(who.todo), "만나기", CozyTheme.ROSE, func() -> void:
		if not open(scene):
			scene.prompt.text = "하던 이야기부터 마치고 만나세요", "이 사람이 할 말이 있답니다. 해 질 녘까지 그냥 두면 말이 저절로 퍼집니다 (의심이 오를 수 있음)")


## 지도에서 그 사람을 눌렀나
static func press(scene: TerritoryScene, key: String) -> bool:
	if key == "" or scene.day_done:
		return false
	var who: Dictionary = now()
	var visit: bool = key.get_slice(":", 0) == VISIT_KEY  # 문 앞의 사람들은 누구를 눌러도 (C-344)
	if who.is_empty() or (VISIT_KEY if visit else key) != key_of(who):
		return false
	if open(scene):
		return true
	if visit:  # 영지민이 아니라서 열 상태창이 없음: 왜 안 열리는지 한 줄
		scene.prompt.text = "하던 이야기부터 마치고 만나세요"
	return visit


static func key_of(who: Dictionary) -> String:
	return VISIT_KEY if String(who.kind) == "visit" else "p:%d" % int(who.who)


static func open(scene: TerritoryScene) -> bool:
	if not scene.calm() or scene.day_done:
		return false
	_maker = LieScenes.new(scene, scene.terr)
	var id: String = String(now().get("id", ""))
	if id.begins_with("late:"):
		_maker = LateScenes.new(scene, scene.terr)
	var data: CutsceneData = (_maker as LateScenes).late(id.trim_prefix("late:")) if id.begins_with("late:") else _maker.build(now())
	if data == null:
		return false
	scene.play_map_scene(data, func() -> void:
		_maker = null
		scene.refresh())
	return true


## 말풍선 {key, text} ({} = 없음)
static func say() -> Dictionary:
	var who: Dictionary = now()
	if not who.is_empty():
		return {"key": key_of(who), "text": String(who.bubble)}
	var run: RunState = GameStore.now.run
	var people: Array[Dictionary] = run.territory.book.people if run != null and run.territory != null else ([] as Array[Dictionary])
	var word: String = LieThread.gossip(run, randi()) if not people.is_empty() and randf() < 0.6 else ""  # 만난 뒤에도 하루 종일 수군거림
	return {"key": "p:%d" % int(people.pick_random().id), "text": word} if word != "" else {}


## 해 질 녘: 안 만난 사람의 말이 퍼짐
static func dusk(scene: TerritoryScene) -> void:
	if now().is_empty():
		return
	var line: String = LieThread.miss(GameStore.now.run)
	if line != "":
		scene.add_event(line)
		scene.prompt.text = line


# ── 지도 그림 (PeopleLayer가 부름) ────────────────────────

## 오늘의 사람 머리 위 느낌표 (들썩임)
static func draw_mark(ci: CanvasItem, foot: Vector2, cs: float, time: float) -> void:
	var c: Vector2 = foot + Vector2(0, -cs * (2.55 + 0.08 * sin(time * 4.0)))
	if String(now().get("kind", "")) == "react":  # 어젯밤을 본 사람: 전투의 「지켜보는 눈」 그대로
		var eye: Texture2D = PixelArt.texture("battle/ui", "eye_watch")
		if eye != null:
			var size: Vector2 = Vector2(eye.get_size()) * cs / 16.0
			ci.draw_texture_rect(eye, Rect2(c - size / 2.0, size), false)
			return
	exclaim(ci, c, cs)


## 붉은 동그라미 느낌표 하나 (사람 머리 위 · 영주 집 위 · 연구대 위)
static func exclaim(ci: CanvasItem, c: Vector2, cs: float) -> void:
	ci.draw_circle(c, cs * 0.32, Color(0.2, 0.1, 0.12))
	ci.draw_circle(c, cs * 0.26, Color(0.95, 0.42, 0.4))
	ci.draw_rect(Rect2(c + Vector2(-cs * 0.045, -cs * 0.16), Vector2(cs * 0.09, cs * 0.19)), Color.WHITE)
	ci.draw_rect(Rect2(c + Vector2(-cs * 0.045, cs * 0.08), Vector2(cs * 0.09, cs * 0.08)), Color.WHITE)


## 영주 집 문 앞에 서 있는 사람들 [{tex, cell, key 누르는 열쇠, mark 느낌표를 다는 한 사람, ride 말을 탔으면 바닥에서 탄 사람까지 (도트)}] (없으면 [])
static func visitors(t: TerritoryLogic) -> Array[Dictionary]:
	var who: Dictionary = now()
	var out: Array[Dictionary] = []
	if who.is_empty() or String(who.kind) != "visit":
		return out
	var door: Vector2 = Vector2(t.logistics.door(Logistics.CASTLE)) + Vector2(0.5, 0.7)
	if String(who.id) == "late:varg":  # 마을 왼쪽에서 말을 탄 채
		return [{"tex": PixelArt.texture("cellar", "varg_ride_cart"), "cell": LateScenes.rider_cell(t), "key": VISIT_KEY, "mark": true, "ride": Vector2(-7, -25)}]
	if String(who.id).begins_with("late:"):
		for row: Array in LATE_CAST.get(String(who.id).trim_prefix("late:"), []):
			var art: Texture2D = PixelArt.character(row[0])
			out.append({"tex": art if art != null else PixelArt.texture("companions", row[0]), "cell": door + (row[1] as Vector2), "key": VISIT_KEY, "mark": true})
		return out
	var rows: Array = [["hanna", Vector2(-0.5, 1.7)], ["liese", Vector2(0.5, 1.8)]] if String(who.id) == "jonas" else []
	if t.audit.refugee_due(t.day):
		for i in LieScenes.MARCH.size():
			rows.append([LieScenes.MARCH[i], Vector2(-1.8 + i * 1.2, 2.6 + (i % 2) * 0.5)])
	if String(who.id) == "jonas" and String(GameStore.now.run.field_flags.get(Flags.JONAS, "")) != "drank":
		rows.push_front(["jonas", Vector2(-1.5, 1.6)])
	var lead: String = "hanna" if String(who.id) == "jonas" else "residents/elder"  # 느낌표 · 말풍선: 한나, 행렬만 온 날은 사제
	for i in rows.size():
		var row: Array = rows[i]
		var first: bool = String(row[0]) == lead
		out.append({"tex": PixelArt.character(row[0]), "cell": door + row[1], "key": VISIT_KEY if first else "%s:%d" % [VISIT_KEY, i], "mark": first})
	return out
