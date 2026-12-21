class_name QuestScreen
extends Control
## 의뢰 게시판 창 (C-114, screens.md): 영지 위에 뜨는 창. 맨 위 「의뢰 게시판」 · 「받은 의뢰 n / 2」 · ✕,
## 종이 쪽지 카드 (의뢰한 사람 얼굴 · 이름 / 제목 / 할 일 / 보상 / 지킬 조건 / 👁 / 벌칙 / [받기]),
## 아래 받은 의뢰 줄 (진행 · [넘기기] · [보상 받기] · [포기]). 계산은 QuestBoard (화면 없이 테스트).
## 열려 있는 동안 영지 시계는 멈춤 (territory_scene이 봄). 웹으로 치면 영지 페이지 위 모달.

signal closed
## 무엇을 했을 때 (영지 화면이 기록 · 숫자를 다시 그림)
signal acted(text: String)

const PAPER: Color = Color(0.86, 0.78, 0.6)
const INK: Color = Color(0.2, 0.13, 0.08)
const NOTE_SIZE: Vector2 = Vector2(200, 300)
## 게시판 그림 자리 (C-113 「그림 자리」 규칙): 있으면 뒤판, 없으면 나무색 도형
const BOARD_PATH: String = "res://assets/ui/quest/board.png"
const NOTE_PATH: String = "res://assets/ui/quest/note.png"

var _t: TerritoryLogic
var _board: QuestBoard
var _body: VBoxContainer


func setup(territory: TerritoryLogic) -> void:
	_t = territory
	_board = territory.quest_board


func _ready() -> void:
	name = "QuestScreen"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if size == Vector2.ZERO:
		size = get_viewport_rect().size
	mouse_filter = Control.MOUSE_FILTER_STOP
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.7)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dim)
	var panel := PanelContainer.new()
	panel.name = "QuestPanel"
	var bg: Texture2D = CardTile.art(BOARD_PATH)
	if bg != null:
		var tex_style := StyleBoxTexture.new()
		tex_style.texture = bg
		tex_style.set_content_margin_all(18)
		panel.add_theme_stylebox_override("panel", tex_style)
	else:
		var style := StyleBoxFlat.new()
		style.bg_color = Color(0.32, 0.2, 0.11)
		style.border_color = Color(0.18, 0.1, 0.05)
		style.set_border_width_all(6)
		style.set_corner_radius_all(6)
		style.set_content_margin_all(18)
		panel.add_theme_stylebox_override("panel", style)
	add_child(panel)
	_body = VBoxContainer.new()
	_body.add_theme_constant_override("separation", 10)
	panel.add_child(_body)
	refresh()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		close()
		get_viewport().set_input_as_handled()


func close() -> void:
	closed.emit()
	queue_free()


func refresh() -> void:
	for child in _body.get_children():
		_body.remove_child(child)
		child.queue_free()
	var head := HBoxContainer.new()
	var title := _text("의뢰 게시판", 22, Color(1.0, 0.85, 0.5))
	title.name = "QuestTitle"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	var count := _text("받은 의뢰 %d / %d" % [_board.active.size(), _board.active_slots()], 15, Color(0.95, 0.9, 0.8))
	count.name = "QuestCount"
	head.add_child(count)
	var x := Button.new()
	x.name = "QuestClose"
	x.text = "✕"
	x.flat = true
	x.focus_mode = Control.FOCUS_NONE
	x.pressed.connect(close)
	head.add_child(x)
	_body.add_child(head)
	# 쪽지
	var notes := HBoxContainer.new()
	notes.name = "QuestNotes"
	notes.alignment = BoxContainer.ALIGNMENT_CENTER
	notes.add_theme_constant_override("separation", 12)
	for q: Dictionary in _board.offers:
		notes.add_child(_note(q))
	if not _board.recruit_offer.is_empty():  # 영입 쪽지 (C-123)
		notes.add_child(_recruit_note(_board.recruit_offer))
	if _board.offers.is_empty() and _board.recruit_offer.is_empty():
		notes.add_child(_text("걸린 쪽지가 없어요. 내일 06:00에 새 의뢰가 붙어요.", 13, Color(1, 1, 1, 0.7)))
	_body.add_child(notes)
	# 받은 의뢰
	_body.add_child(_text("받은 의뢰", 15, Color(1.0, 0.85, 0.5)))
	var list := VBoxContainer.new()
	list.name = "QuestActive"
	list.add_theme_constant_override("separation", 4)
	for q: Dictionary in _board.active:
		list.add_child(_active_row(q))
	if not _board.recruit_active.is_empty():
		list.add_child(_recruit_row(_board.recruit_active))
	if _board.active.is_empty() and _board.recruit_active.is_empty():
		list.add_child(_text("없음 — 쪽지의 [받기]를 누르세요. 기한은 없어요.", 12, Color(1, 1, 1, 0.6)))
	_body.add_child(list)
	_body.add_child(_text("매일 06:00 빈 자리에만 새 쪽지가 붙어요. 받은 의뢰는 끝내거나 포기할 때까지 그대로예요.", 11, Color(1, 1, 1, 0.55)))
	await get_tree().process_frame
	if not is_instance_valid(self):
		return
	var panel: Control = get_node("QuestPanel")
	panel.reset_size()
	panel.position = ((size - panel.size) / 2.0).round()


## 종이 쪽지 한 장
func _note(q: Dictionary) -> PanelContainer:
	var qd: QuestData = QuestBoard.data(String(q.id))
	var note := PanelContainer.new()
	note.name = "Note_%d" % int(q.uid)
	note.custom_minimum_size = NOTE_SIZE
	var paper: Texture2D = CardTile.art(NOTE_PATH)
	if paper != null:
		var tex_style := StyleBoxTexture.new()
		tex_style.texture = paper
		tex_style.set_content_margin_all(10)
		note.add_theme_stylebox_override("panel", tex_style)
	else:
		var style := StyleBoxFlat.new()
		style.bg_color = PAPER if not qd.rare else Color(0.9, 0.8, 0.5)
		style.border_color = Color(0.55, 0.45, 0.3) if not qd.rare else Color(0.85, 0.6, 0.15)
		style.set_border_width_all(2)
		style.set_content_margin_all(10)
		style.shadow_color = Color(0, 0, 0, 0.4)
		style.shadow_size = 4
		note.add_theme_stylebox_override("panel", style)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 3)
	note.add_child(box)
	var who := HBoxContainer.new()
	who.add_theme_constant_override("separation", 6)
	var face := TextureRect.new()
	face.texture = _face(q)
	face.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	face.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	face.custom_minimum_size = Vector2(36, 36)
	who.add_child(face)
	var who_name := _text(String(q.who_name) + ("  👁" if qd.suspicion else ""), 12, INK)
	who_name.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	who_name.custom_minimum_size = Vector2(NOTE_SIZE.x - 60, 0)
	who.add_child(who_name)
	box.add_child(who)
	box.add_child(_text(("★ " if qd.rare else "") + qd.title + "  " + QuestRewards.skulls(qd.grade), 15, Color(0.45, 0.1, 0.08), NOTE_SIZE.x - 20))
	box.add_child(_text("「%s」" % qd.text, 11, Color(0.3, 0.22, 0.15), NOTE_SIZE.x - 20))
	box.add_child(_text("할 일: " + QuestBoard.task_text(qd), 12, INK, NOTE_SIZE.x - 20))
	box.add_child(_text("보상: %s%s" % [QuestRewards.text(qd.grade), " + " + QuestBoard.reward_text(qd) if QuestBoard.reward_text(qd) != "" else ""], 12, Color(0.25, 0.35, 0.1), NOTE_SIZE.x - 20))
	if qd.keep != "":
		box.add_child(_text("지킬 것: " + String(QuestBoard.KEEP_TEXT.get(qd.keep, qd.keep)), 12, Color(0.6, 0.1, 0.08), NOTE_SIZE.x - 20))
	var gap := Control.new()
	gap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(gap)
	var penalty: String = QuestBoard.penalty_text(qd, String(q.who))
	if penalty != "":
		box.add_child(_text(penalty, 10, Color(0.45, 0.3, 0.25), NOTE_SIZE.x - 20))
	var take := Button.new()
	take.name = "Accept_%d" % int(q.uid)
	take.text = "받기"
	take.focus_mode = Control.FOCUS_NONE
	var why: String = _board.accept_block(int(q.uid))
	take.disabled = why != ""
	take.tooltip_text = why
	var uid: int = int(q.uid)
	take.pressed.connect(func() -> void:
		if _board.accept(uid):
			acted.emit("의뢰를 받았다: " + qd.title)
		refresh())
	box.add_child(take)
	return note


## 영입 쪽지 (C-123): 실루엣 · 이름 · 동료 (직업) / 감독관 (맞는 건물) · ★ · 사연 · 쉬운 길 / 어려운 길 → 특성 · [쉬운 길로 받기] · [어려운 길로 받기]
func _recruit_note(q: Dictionary) -> PanelContainer:
	var qd: QuestData = QuestBoard.data(String(q.id))
	var info: Dictionary = QuestBoard.recruit_info(qd)
	var note := PanelContainer.new()
	note.name = "RecruitNote"
	note.custom_minimum_size = Vector2(NOTE_SIZE.x + 40, NOTE_SIZE.y)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.82, 0.86, 0.72)
	style.border_color = Color(0.85, 0.65, 0.2)
	style.set_border_width_all(3)
	style.set_content_margin_all(10)
	style.shadow_color = Color(0, 0, 0, 0.4)
	style.shadow_size = 4
	note.add_theme_stylebox_override("panel", style)
	var w: float = NOTE_SIZE.x + 20
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 3)
	note.add_child(box)
	var who := HBoxContainer.new()
	var face := TextureRect.new()
	face.texture = PortraitArt.supervisor("recruit:" + String(q.name), "", "")
	face.modulate = Color(0.15, 0.12, 0.1)  # 실루엣
	face.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	face.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	face.custom_minimum_size = Vector2(36, 36)
	who.add_child(face)
	var role: String = "동료 · %s" % String(QuestBoard.JOB_NAMES.get(String(info.job), info.job)) if String(info.kind) == "hunter" else "감독관 · %s" % (TerritoryLogic.building_data(String(info.fit)).display_name if String(info.fit) != "" else "이름 있는 사람")
	who.add_child(_text("영입 · %s %s
%s" % [String(q.name), "★".repeat(int(info.star)), role], 12, INK, w - 44))
	box.add_child(who)
	box.add_child(_text(qd.title, 15, Color(0.45, 0.1, 0.08), w))
	box.add_child(_text("「%s」" % qd.text, 11, Color(0.3, 0.22, 0.15), w))
	box.add_child(_text("쉬운 길 %s: %s → %s" % [QuestRewards.skulls(QuestLog._recruit_grade(qd, "easy")), QuestBoard.recruit_task_text(qd, "easy"), _board.trait_names(qd, "easy")], 11, INK, w))
	box.add_child(_text("어려운 길 %s: %s → %s" % [QuestRewards.skulls(QuestLog._recruit_grade(qd, "hard")), QuestBoard.recruit_task_text(qd, "hard"), _board.trait_names(qd, "hard")], 11, Color(0.5, 0.12, 0.08), w))
	if _board.recruit_wall_text() != "":
		box.add_child(_text(_board.recruit_wall_text(), 11, Color(0.2, 0.3, 0.5), w))
	var gap := Control.new()
	gap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(gap)
	box.add_child(_text("받으면 성 손님방에 머묾 (식량 1/일) · 기한 없음 · 포기하면 떠남", 10, Color(0.45, 0.3, 0.25), w))
	var why: String = _board.recruit_accept_block()
	for path: String in ["easy", "hard"]:
		var take := _button("RecruitAccept_" + path, "쉬운 길로 받기" if path == "easy" else "어려운 길로 받기", func() -> void:
			if _board.accept_recruit(path):
				acted.emit("%s이(가) 손님방에 머문다 (%s)" % [String(q.name), "쉬운 길" if path == "easy" else "어려운 길"])
			refresh())
		take.disabled = why != ""
		take.tooltip_text = why
		box.add_child(take)
	return note


## 손님방 한 줄: 이름 · 고른 길 · 할 일 · 진행 · [건네기] · [포기]
func _recruit_row(a: Dictionary) -> HBoxContainer:
	var qd: QuestData = QuestBoard.data(String(a.id))
	var row := HBoxContainer.new()
	row.name = "RecruitActive"
	row.add_theme_constant_override("separation", 8)
	var task: Dictionary = QuestBoard.parse_task(QuestBoard.recruit_task(qd, String(a.path)))
	var state: String = "끝 — 내일 아침 합류" if bool(a.ready) else ("%d / %d" % [int(a.progress), int(task.n)] if String(task.type) == "kill" else "진행 중")
	var label := _text("손님방: %s (%s) — %s · %s" % [String(a.name), "쉬운 길" if String(a.path) == "easy" else "어려운 길", QuestBoard.recruit_task_text(qd, String(a.path)), state], 13, Color(0.8, 0.95, 0.8))
	label.name = "RecruitProgress"
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.custom_minimum_size = Vector2(520, 0)
	row.add_child(label)
	if String(task.type) == "fetch" and not bool(a.ready):
		var give := _button("RecruitTurnIn", "건네기", func() -> void:
			var said: String = _board.recruit_turn_in()
			if said != "":
				acted.emit(said)
			refresh())
		var why: String = _board.recruit_turn_in_block()
		give.disabled = why != ""
		give.tooltip_text = why
		row.add_child(give)
	if not bool(a.ready):
		row.add_child(_button("RecruitGiveUp", "포기", func() -> void:
			var said: String = _board.give_up_recruit()
			if said != "":
				acted.emit(said)
			refresh()))
	return row


## 받은 의뢰 한 줄: 제목 · 진행 · [넘기기] / [보상 받기] · [포기]
func _active_row(q: Dictionary) -> HBoxContainer:
	var qd: QuestData = QuestBoard.data(String(q.id))
	var uid: int = int(q.uid)
	var row := HBoxContainer.new()
	row.name = "Active_%d" % uid
	row.add_theme_constant_override("separation", 8)
	var label := _text("%s%s — %s · %s" % ["👁 " if qd.suspicion else "", qd.title, String(q.who_name), _board.progress_text(q)], 13, Color(0.95, 0.9, 0.8))
	label.name = "Progress"
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.custom_minimum_size = Vector2(520, 0)
	row.add_child(label)
	if qd.kind == "fetch":
		var give := _button("TurnIn_%d" % uid, "넘기기", func() -> void:
			var said: String = _board.turn_in(uid)
			if said != "":
				acted.emit(said)
			refresh())
		var why: String = _board.turn_in_block(uid)
		give.disabled = why != ""
		give.tooltip_text = why
		row.add_child(give)
	elif bool(q.ready):
		row.add_child(_button("Claim_%d" % uid, "보상 받기", func() -> void:
			var said: String = _board.claim(uid)
			if said != "":
				acted.emit(said)
			refresh()))
	var quit := _button("GiveUp_%d" % uid, "포기", func() -> void:
		var said: String = _board.give_up(uid)
		if said != "":
			acted.emit(said)
		refresh())
	quit.tooltip_text = QuestBoard.penalty_text(qd, String(q.who))
	row.add_child(quit)
	return row


## 의뢰한 사람 얼굴: 동료 = 카드 얼굴 · 영지민 = 영지민 그림 · 떠돌이 = 상인 그림 (없으면 null)
func _face(q: Dictionary) -> Texture2D:
	match String(q.who):
		"companion":
			var art: Texture2D = CardTile.art(CompanionCards.PORTRAIT_PATH % String(q.who_id))
			return art if art != null else PortraitArt.supervisor(String(q.who_id), "", "")
		"resident":
			return PixelArt.servant(int(q.who_id), String(_t.book.by_id(int(q.who_id)).get("gender", "")) if _t != null else "")
	return PortraitArt.supervisor("wanderer:" + String(q.who_name), "", "")


func _button(node_name: String, text: String, on_press: Callable) -> Button:
	var button := Button.new()
	button.name = node_name
	button.text = text
	button.focus_mode = Control.FOCUS_NONE
	button.pressed.connect(on_press)
	return button


func _text(text: String, font_size: int, color: Color, width: float = 0.0) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	if width > 0.0:
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.custom_minimum_size = Vector2(width, 0)
	return label
