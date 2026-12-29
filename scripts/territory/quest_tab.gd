class_name QuestTab
extends RefCounted
## 영주 집 창의 [의뢰] 탭 (C-336, screens.md): 오른쪽 선택 창 안에 위에서 아래로
## 받은 의뢰 n / m (연두 줄 · 손님방) → 걸린 쪽지 (영입 쪽지 맨 위 · 노란 종이) → 맨 아래 한 줄.
## 웹으로 치면 영주 집 창의 탭 패널 하나를 그리는 render 함수 모음. 계산은 QuestBoard (화면 없이 테스트), 시계는 안 멈춤.

const PAPER: Color = Color("fffaf0")
## 글이 줄을 바꾸는 폭 (선택 창 안쪽)
const WIDTH: float = 316.0
const BUTTON_W: float = 52.0
const RED: Color = Color(0.6, 0.1, 0.08)

var scene: TerritoryScene
var _t: TerritoryLogic
var _board: QuestBoard


func _init(p_scene: TerritoryScene) -> void:
	scene = p_scene
	_t = scene.terr
	_board = _t.quest_board


func fill(side: VBoxContainer) -> void:
	_board.ensure_first(_t.rng)
	_board.fresh = false
	var count := _text("받은 의뢰 %d / %d" % [_board.active.size(), _board.active_slots()], 15, CozyTheme.INK)
	count.name = "QuestCount"
	side.add_child(count)
	var list := VBoxContainer.new()
	list.name = "QuestActive"
	list.add_theme_constant_override("separation", 4)
	for q: Dictionary in _board.active:
		list.add_child(_active_row(q))
	if not _board.recruit_active.is_empty():
		list.add_child(_recruit_row(_board.recruit_active))
	if _board.active.is_empty() and _board.recruit_active.is_empty():
		list.add_child(_text("아직 없어요. 아래 쪽지에서 [받기]를 누르세요.", 12, CozyTheme.INK2, WIDTH))
	side.add_child(list)
	side.add_child(_text("걸린 쪽지", 15, CozyTheme.INK))
	var notes := VBoxContainer.new()
	notes.name = "QuestNotes"
	notes.add_theme_constant_override("separation", 6)
	if not _board.recruit_offer.is_empty():  # 영입 쪽지 (C-123)는 맨 위
		notes.add_child(_recruit_note(_board.recruit_offer))
	for q: Dictionary in _board.offers:
		notes.add_child(_note(q))
	side.add_child(notes)
	side.add_child(_text("빈 자리에는 아침 6시에 새 쪽지가 붙어요.", 11, CozyTheme.INK2, WIDTH))


# ── 받은 의뢰 ─────────────────────────────────────────

## 연두 줄: 제목 · 진행 | [넘기기] 또는 [보상 받기] · [포기]
func _active_row(q: Dictionary) -> PanelContainer:
	var qd: QuestData = QuestBoard.data(String(q.id))
	var uid: int = int(q.uid)
	var buttons: Array[Button] = []
	if qd.kind == "fetch":
		var give := _button("TurnIn_%d" % uid, "넘기기", func() -> void: _done(_board.turn_in(uid)))
		_block(give, _board.turn_in_block(uid))
		buttons.append(give)
	elif bool(q.ready):
		buttons.append(_button("Claim_%d" % uid, "보상 받기", func() -> void: _done(_board.claim(uid))))
	var penalty: String = QuestBoard.penalty_text(qd, String(q.who))
	var quit := _button("GiveUp_%d" % uid, "포기", func() -> void:
		ConfirmBox.ask("「%s」 의뢰를 포기할까요?" % qd.title, [penalty if penalty != "" else "벌칙은 없습니다", "이 쪽지는 다시 붙지 않습니다"], func() -> void: _done(_board.give_up(uid))))
	quit.tooltip_text = penalty
	buttons.append(quit)
	var row: PanelContainer = _green_row("Active_%d" % uid, ("👁 " if qd.suspicion else "") + qd.title, _board.progress_text(q), buttons)
	if qd.kind == "fetch":  # 모자란 물건은 누르면 공급처
		for key: String in qd.need:
			var have: int = maxi(_board.t.amount_of(key), 0)
			if have < int(qd.need[key]):
				row.get_child(0).add_child(MaterialLink.cell(_board.t, key, "%s %d개 모자람 · 얻는 곳" % [Goods.title(key), int(qd.need[key]) - have], have, int(qd.need[key]), 12, CozyTheme.LEAF, CozyTheme.ROSE))
	return row


## 손님방 한 줄: 「손님방: 울라 (쉬운 길)」 · 할 일 · 진행 | [건네기] · [포기]
func _recruit_row(a: Dictionary) -> PanelContainer:
	var qd: QuestData = QuestBoard.data(String(a.id))
	var task: Dictionary = QuestBoard.parse_task(QuestBoard.recruit_task(qd, String(a.path)))
	var state: String = "끝 — 내일 아침 합류" if bool(a.ready) else ("%d / %d" % [int(a.progress), int(task.n)] if String(task.type) == "kill" else "진행 중")
	var buttons: Array[Button] = []
	if String(task.type) == "fetch" and not bool(a.ready):
		var give := _button("RecruitTurnIn", "건네기", func() -> void: _done(_board.recruit_turn_in()))
		_block(give, _board.recruit_turn_in_block())
		buttons.append(give)
	if not bool(a.ready):
		buttons.append(_button("RecruitGiveUp", "포기", func() -> void:
			ConfirmBox.ask("%s 내보낼까요?" % BattleTypes.josa(String(a.name), "을", "를"), ["벌칙은 없습니다", "그 사람은 떠나고 다시 오지 않습니다"], func() -> void: _done(_board.give_up_recruit()))))
	return _green_row("RecruitActive", "손님방: %s (%s)" % [String(a.name), "쉬운 길" if String(a.path) == "easy" else "어려운 길"],
		"%s · %s" % [QuestBoard.recruit_task_text(qd, String(a.path)), state], buttons, "RecruitProgress")


func _green_row(node_name: String, title: String, progress: String, buttons: Array[Button], progress_name: String = "Progress") -> PanelContainer:
	var panel := PanelContainer.new()
	panel.name = node_name
	panel.add_theme_stylebox_override("panel", CozyTheme.tile(CozyTheme.MINT, CozyTheme.edge(CozyTheme.MINT), 6.0))
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 2)
	panel.add_child(col)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	col.add_child(row)
	var words := VBoxContainer.new()
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.add_theme_constant_override("separation", 1)
	var free: float = WIDTH - 16.0 - buttons.size() * (BUTTON_W + 6.0) - (24.0 if buttons.any(func(b: Button) -> bool: return b.text.length() > 2) else 0.0)
	words.add_child(_text(title, 13, CozyTheme.INK, free))
	var state := _text(progress, 12, CozyTheme.LEAF, free)
	state.name = progress_name
	words.add_child(state)
	row.add_child(words)
	for b: Button in buttons:
		b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(b)
		if b.disabled and b.tooltip_text != "":  # 못 하는 까닭은 툴팁에만 두지 않음
			col.add_child(_why(b.tooltip_text))
	return panel


# ── 걸린 쪽지 ─────────────────────────────────────────

## 보통 쪽지: 얼굴 · 제목 + 💀 · 의뢰한 사람 (실패하면 의심) | [받기] / 「부탁 글」 · 할 일 · 보상 · 지킬 것
func _note(q: Dictionary) -> PanelContainer:
	var qd: QuestData = QuestBoard.data(String(q.id))
	var uid: int = int(q.uid)
	var note := PanelContainer.new()
	note.name = "Note_%d" % uid
	note.add_theme_stylebox_override("panel", CozyTheme.tile(CozyTheme.LEMON, CozyTheme.edge(CozyTheme.LEMON), 8.0) if qd.rare else CozyTheme.tile(PAPER, CozyTheme.HONEY, 8.0))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 3)
	note.add_child(box)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 6)
	head.add_child(_face(_face_art(q)))
	var names := VBoxContainer.new()
	names.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	names.add_theme_constant_override("separation", 1)
	var free: float = WIDTH - 20.0 - 36.0 - BUTTON_W - 12.0
	names.add_child(_text(("★ " if qd.rare else "") + qd.title + "  " + QuestRewards.skulls(qd.grade), 15, CozyTheme.ROSE, free))
	names.add_child(_text(String(q.who_name) + (" · 실패하면 의심 +%d" % QuestBoard.FAIL_SUSPICION if qd.suspicion else ""), 11, CozyTheme.INK2, free))
	head.add_child(names)
	var take := _button("Accept_%d" % uid, "받기", func() -> void:
		if _board.accept(uid):
			_done("의뢰를 받았다: " + qd.title)
		else:
			scene.refresh())
	take.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	_block(take, _board.accept_block(uid))
	head.add_child(take)
	box.add_child(head)
	box.add_child(_text("「%s」" % qd.text, 11, Color(0.3, 0.22, 0.15), WIDTH - 20.0))
	box.add_child(_text("할 일: " + QuestBoard.task_text(qd), 12, CozyTheme.INK, WIDTH - 20.0))
	var unique: String = QuestBoard.reward_text(qd)
	box.add_child(_text("보상: %s%s" % [QuestRewards.text(qd.grade), " + " + unique if unique != "" else ""], 12, Color(0.25, 0.35, 0.1), WIDTH - 20.0))
	if qd.keep != "":
		box.add_child(_text("지킬 것: " + String(QuestBoard.KEEP_TEXT.get(qd.keep, qd.keep)), 12, RED, WIDTH - 20.0))
	if take.disabled:
		box.add_child(_why(take.tooltip_text))
	return note


## 영입 쪽지 (노란 종이): 실루엣 · 「영입 · 이름 ★」 · 관리인 (맞는 건물) · 사연 · 쉬운 길 → 특성 [받기] · 어려운 길 → 특성 [받기]
func _recruit_note(q: Dictionary) -> PanelContainer:
	var qd: QuestData = QuestBoard.data(String(q.id))
	var info: Dictionary = QuestBoard.recruit_info(qd)
	var note := PanelContainer.new()
	note.name = "RecruitNote"
	note.add_theme_stylebox_override("panel", CozyTheme.tile(CozyTheme.LEMON, CozyTheme.edge(CozyTheme.LEMON), 8.0))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 3)
	note.add_child(box)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 6)
	var face: TextureRect = _face(PortraitArt.supervisor("recruit:" + String(q.name), "", ""))
	face.modulate = Color(0.15, 0.12, 0.1)  # 실루엣
	head.add_child(face)
	var role: String = "동료 · %s" % String(QuestBoard.JOB_NAMES.get(String(info.job), info.job)) if String(info.kind) == "hunter" \
		else "관리인 · %s" % (TerritoryLogic.building_data(String(info.fit)).display_name if String(info.fit) != "" else "이름 있는 사람")
	var names := VBoxContainer.new()
	names.add_theme_constant_override("separation", 1)
	names.add_child(_text("영입 · %s %s" % [String(q.name), "★".repeat(int(info.star))], 15, CozyTheme.ROSE, WIDTH - 20.0 - 42.0))
	names.add_child(_text(role, 11, CozyTheme.INK2, WIDTH - 20.0 - 42.0))
	head.add_child(names)
	box.add_child(head)
	box.add_child(_text("「%s」" % qd.text, 11, Color(0.3, 0.22, 0.15), WIDTH - 20.0))
	var why: String = _board.recruit_accept_block()
	for path: String in ["easy", "hard"]:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 6)
		var line := _text("%s %s: %s → %s" % ["쉬운 길" if path == "easy" else "어려운 길", QuestRewards.skulls(QuestLog.recruit_grade(qd, path)),
			QuestBoard.recruit_task_text(qd, path), _board.trait_names(qd, path)], 11, CozyTheme.INK if path == "easy" else Color(0.5, 0.12, 0.08), WIDTH - 20.0 - BUTTON_W - 6.0)
		line.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(line)
		var take := _button("RecruitAccept_" + path, "받기", func() -> void:
			if _board.accept_recruit(path):
				_done("%s 손님방에 머문다 (%s)" % [BattleTypes.josa(String(q.name), "이", "가"), "쉬운 길" if path == "easy" else "어려운 길"])
			else:
				scene.refresh())
		take.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		_block(take, why)
		row.add_child(take)
		box.add_child(row)
	if _board.recruit_wall_text() != "":
		box.add_child(_text(_board.recruit_wall_text(), 11, Color(0.2, 0.3, 0.5), WIDTH - 20.0))
	box.add_child(_text("받으면 성 손님방에 머묾 (식량 1/일) · 기한 없음 · 포기하면 떠남", 10, Color(0.45, 0.3, 0.25), WIDTH - 20.0))
	for line: String in _board.recruit_notes():
		box.add_child(_text(line, 10, Color(0.45, 0.3, 0.25), WIDTH - 20.0))
	if why != "":
		box.add_child(_why(why))
	return note


## 의뢰한 사람 얼굴: 동료 = 카드 얼굴 · 영지민 = 영지민 그림 · 떠돌이 = 상인 그림
func _face_art(q: Dictionary) -> Texture2D:
	match String(q.who):
		"companion":
			var art: Texture2D = CardTile.art(CompanionCards.PORTRAIT_PATH % String(q.who_id))
			return art if art != null else PortraitArt.supervisor(String(q.who_id), "", "")
		"resident":
			return PixelArt.servant(int(q.who_id), String(_t.book.by_id(int(q.who_id)).get("gender", "")))
	return PortraitArt.supervisor("wanderer:" + String(q.who_name), "", "")


func _face(tex: Texture2D) -> TextureRect:
	var face := TextureRect.new()
	face.texture = tex
	face.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	face.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	face.custom_minimum_size = Vector2(36, 36)
	face.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	return face


# ── 작은 것들 ─────────────────────────────────────────

## 한 일을 기록에 남기고 창을 다시 그림
func _done(said: String) -> void:
	if said != "":
		scene.add_event(said)
	scene.refresh()


## 못 하는 까닭이 있으면 회색 + 툴팁 (그 줄 아래 빨간 글은 부르는 쪽이 _why로)
func _block(button: Button, why: String) -> void:
	button.disabled = why != ""
	button.tooltip_text = why


func _why(why: String) -> Label:
	var label := _text(why, 11, RED, WIDTH - 20.0)
	label.name = "Why"
	return label


func _button(node_name: String, text: String, on_press: Callable) -> Button:
	var button := Button.new()
	button.name = node_name
	button.text = text
	button.focus_mode = Control.FOCUS_NONE
	button.add_theme_font_size_override("font_size", 12)
	button.custom_minimum_size = Vector2(BUTTON_W, 0)
	CozyTheme.style_button(button, CozyTheme.PEACH, 4.0)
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
