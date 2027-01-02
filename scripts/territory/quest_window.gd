class_name QuestWindow
extends Control
## 마을 의뢰 게시판 (C-336, screens.md 「의뢰 게시판」): 영지 위에 뜨는 큰 창. 왼쪽 위 = 받은 의뢰, 왼쪽 아래 = 코르크 판에 꽂힌 새 부탁 (영입 쪽지는 수배서), 오른쪽 = 고른 것의 자세히와 큰 단추.
## 계산은 QuestBoard (화면 없이 테스트), 종이 모양은 QuestNote. 열려 있는 동안 영지 시계는 멈춤 (territory_scene이 봄).
## 웹으로 치면 왼쪽 카드 목록 + 오른쪽 상세 패널로 된 모달.

signal closed
## 받기 · 넘기기 · 포기로 영지 숫자가 바뀜
signal changed
## 사건 기록에 남길 한 줄
signal said(text: String)

const WINDOW: Vector2 = Vector2(1080, 600)
const SIDE_W: float = 376.0
const INNER: float = SIDE_W - 36.0
const PAD: float = 10.0
const TICKET_H: float = 72.0
const POSTER_W: float = 184.0
## 코르크 판에서 쪽지가 아닌 높이 (머리 줄 · 받은 의뢰 · 틀 · 틈)
const NOT_NOTES: float = 286.0

## 고른 것: "offer:<uid>" · "recruit" · "active:<uid>" · "guest" ("" = 없음)
var picked: String = ""
## 영입 쪽지에서 고른 길
var path: String = "easy"
var _t: TerritoryLogic
var _board: QuestBoard
var _start: String = ""
var _root: VBoxContainer
var _box: Vector2
var _news: Label
var _main: Button
var _cards: Dictionary = {}
var _sounds: SceneSounds


## start: 일지 · 할 일 줄에서 오면 그 의뢰 (sq_b_… · sq_rc_…)
func setup(territory: TerritoryLogic, start: String = "") -> void:
	_t = territory
	_board = territory.quest_board
	_start = start


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if size == Vector2.ZERO:
		size = get_viewport_rect().size
	mouse_filter = Control.MOUSE_FILTER_STOP
	theme = CozyTheme.theme()
	_sounds = SceneSounds.new()
	add_child(_sounds)
	_board.ensure_first(_t.rng)
	_board.fresh = false
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.5)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.gui_input.connect(func(event: InputEvent) -> void:  # 창 밖 클릭 = 닫기
		var click := event as InputEventMouseButton
		if click != null and click.pressed and click.button_index == MOUSE_BUTTON_LEFT:
			close())
	add_child(dim)
	_box = Vector2(minf(WINDOW.x, size.x - 40.0), minf(WINDOW.y, size.y - 28.0))
	var frame := PanelContainer.new()
	frame.name = "QuestPanel"
	frame.position = ((size - _box) / 2.0).round()
	frame.size = _box
	frame.add_theme_stylebox_override("panel", CozyTheme.window(PAD))
	add_child(frame)
	_root = DayKit.column(8)
	frame.add_child(_root)
	var head: PanelContainer = DayKit.header("의뢰 게시판", PixelArt.icon("orders"), CozyTheme.HONEY, "QuestClose", close)
	_news = head.find_child("Note", true, false)
	_root.add_child(head)
	picked = _first_pick()
	rebuild()


## 처음 고를 것: 부르는 쪽이 정한 것 → 보상 받을 것 → 첫 부탁 → 영입 쪽지 → 받은 것
func _first_pick() -> String:
	if _start.begins_with("sq_rc_") and not _board.recruit_active.is_empty():
		return "guest"
	for q: Dictionary in _board.active:
		if _start == "sq_b_" + String(q.id):
			return "active:%d" % int(q.uid)
	for q: Dictionary in _board.active:
		if bool(q.ready):
			return "active:%d" % int(q.uid)
	if not _board.offers.is_empty():
		return "offer:%d" % int(_board.offers[0].uid)
	if not _board.recruit_offer.is_empty():
		return "recruit"
	if not _board.active.is_empty():
		return "active:%d" % int(_board.active[0].uid)
	return "" if _board.recruit_active.is_empty() else "guest"


func close() -> void:
	closed.emit()
	queue_free()


func _input(event: InputEvent) -> void:
	if ConfirmBox.is_open() or not event.is_pressed() or event is InputEventMouse:
		return
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		UiSounds.cue("cancel")
		close()
	elif event.is_action_pressed("ui_accept"):
		get_viewport().set_input_as_handled()
		_press_main()
	else:
		for way: Array in [["ui_left", Vector2.LEFT], ["ui_right", Vector2.RIGHT], ["ui_up", Vector2.UP], ["ui_down", Vector2.DOWN]]:
			if event.is_action_pressed(way[0], true):
				get_viewport().set_input_as_handled()
				_step(way[1])
				return


func _press_main() -> void:
	if is_instance_valid(_main) and not _main.disabled:
		_main.pressed.emit()


## 방향키: 그쪽으로 가장 가까운 종이로
func _step(way: Vector2) -> void:
	if not _cards.has(picked):
		return
	var from: Vector2 = (_cards[picked] as Control).get_global_rect().get_center()
	var best: String = ""
	var least: float = INF
	for id: String in _cards:
		var gap: Vector2 = (_cards[id] as Control).get_global_rect().get_center() - from
		var ahead: float = gap.dot(way)
		if id == picked or ahead < 8.0:
			continue
		var far: float = ahead + absf(gap.dot(way.orthogonal())) * 2.0
		if far < least:
			least = far
			best = id
	if best != "":
		pick(best)


func pick(id: String) -> void:
	if picked != id:
		picked = id
		UiSounds.cue("click")
		_news.text = ""
	rebuild()


func rebuild() -> void:
	while _root.get_child_count() > 1:
		var old: Node = _root.get_child(1)
		_root.remove_child(old)
		old.queue_free()
	_cards.clear()
	_main = null
	var line: HBoxContainer = DayKit.row(10)
	line.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_root.add_child(line)
	var left: VBoxContainer = DayKit.column(8)
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.add_child(left)
	left.add_child(_taken())
	left.add_child(_cork())
	line.add_child(_side())


## 왼쪽 칸의 너비
func _left_w() -> float:
	return _box.x - CozyTheme.window_margin(PAD) * 2.0 - SIDE_W - 10.0


# ── 받은 의뢰 ─────────────────────────────────────────

func _taken() -> Control:
	var panel := PanelContainer.new()
	panel.name = "QuestActive"
	panel.add_theme_stylebox_override("panel", CozyTheme.tile(CozyTheme.PAPER2, CozyTheme.HONEY, 8.0))
	var box: VBoxContainer = DayKit.column(6)
	panel.add_child(box)
	var head: HBoxContainer = DayKit.row(6)
	box.add_child(head)
	var count: Label = DayKit.text("받은 의뢰 %d / %d" % [_board.active.size(), _board.active_slots()], DayKit.BODY)
	count.name = "QuestCount"
	head.add_child(count)
	var tip: Label = DayKit.text("밤 지도에 두루마리로 표시됩니다", DayKit.NOTE, CozyTheme.INK2)
	tip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tip.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	head.add_child(tip)
	var row: HBoxContainer = DayKit.row(8)
	box.add_child(row)
	var guest: bool = not _board.recruit_active.is_empty()
	var places: int = maxi(maxi(_board.active_slots(), _board.active.size()) + int(guest), 1)
	var one := Vector2(floorf((_left_w() - 16.0 - 8.0 * (places - 1)) / places), TICKET_H)
	for q: Dictionary in _board.active:
		var qd: QuestData = QuestBoard.data(String(q.id))
		var n: Array[int] = _count(qd, q)
		var state: String = "%d / %d" % n
		if bool(q.ready):
			state = "보상 받기"
		elif qd.kind == "build":
			state = "짓는 중" if _building(qd) else "아직 짓지 않음"
		elif qd.kind == "fetch" and _board.turn_in_block(int(q.uid)) == "":
			state += " · 넘길 수 있음"
		row.add_child(_listen("active:%d" % int(q.uid), QuestNote.ticket("Active_%d" % int(q.uid), qd.title, QuestLook.task_icon(qd.kind, String(qd.need.keys()[0])),
			n[0], n[1], state, bool(q.ready), one, picked == "active:%d" % int(q.uid), pick.bind("active:%d" % int(q.uid)))))
	for i in maxi(_board.active_slots() - _board.active.size(), 0):
		row.add_child(QuestNote.empty("빈 자리", one))
	if guest:
		var a: Dictionary = _board.recruit_active
		var task: Dictionary = QuestBoard.parse_task(QuestBoard.recruit_task(QuestBoard.data(String(a.id)), String(a.path)))
		var n: Array[int] = _guest_count(a, task)
		var state: String = "내일 아침 합류" if bool(a.ready) else ("%d / %d" % n if n[1] > 0 else "손님방에 머묾")
		row.add_child(_listen("guest", QuestNote.ticket("RecruitActive", String(a.name), QuestLook.bust(_recruit_face(String(a.name))),
			n[0], n[1], state, bool(a.ready), one, picked == "guest", pick.bind("guest"))))
	return panel


## 방향키와 두 번 누르기에 쓰이게 적어 둠
func _listen(id: String, card: Button) -> Button:
	_cards[id] = card
	card.gui_input.connect(func(event: InputEvent) -> void:
		var click := event as InputEventMouseButton
		if click != null and click.double_click and click.button_index == MOUSE_BUTTON_LEFT and picked == id and id != "recruit":
			_press_main.call_deferred())
	return card


## 지금 한 수 · 해야 할 수
func _count(qd: QuestData, q: Dictionary) -> Array[int]:
	if qd.kind == "build":
		return [int(bool(q.ready)), 1]
	if qd.kind == "fetch":
		return _have(qd.need)
	var want: int = 0
	for key: String in qd.need:
		want += int(qd.need[key])
	return [int(q.progress), want]


func _have(need: Dictionary) -> Array[int]:
	var out: Array[int] = [0, 0]
	for key: String in need:
		out[0] += clampi(_t.amount_of(key), 0, int(need[key]))
		out[1] += int(need[key])
	return out


## 그 건물을 짓거나 올리는 중인가
func _building(qd: QuestData) -> bool:
	return _t.buildings.any(func(b: Dictionary) -> bool: return qd.need.has(String(b.id)) and int(b.days_left) > 0)


func _guest_count(a: Dictionary, task: Dictionary) -> Array[int]:
	match String(task.type):
		"kill":
			return [int(a.progress), int(task.n)]
		"fetch":
			return _have(task.pay)
	return [0, 0]


# ── 코르크 판 ─────────────────────────────────────────

func _cork() -> Control:
	var panel := MarginContainer.new()
	panel.name = "QuestCork"
	panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	panel.draw.connect(func() -> void: QuestLook.cork(panel))
	for side: String in ["left", "right", "bottom", "top"]:
		panel.add_theme_constant_override("margin_" + side, 18 if side != "top" else 14)
	var box: VBoxContainer = DayKit.column(4)
	panel.add_child(box)
	var head: HBoxContainer = DayKit.row(6)
	box.add_child(head)
	head.add_child(DayKit.text("새 부탁", DayKit.BODY, Color("3f2018")))
	var when: Label = DayKit.text("아침 6시마다 새로 붙습니다", DayKit.NOTE, Color("5a3424"))
	when.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	when.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	head.add_child(when)
	var notes: HBoxContainer = DayKit.row(12)
	notes.name = "QuestNotes"
	var pad := MarginContainer.new()  # 핀 머리와 그림자가 잘리지 않게
	pad.add_theme_constant_override("margin_top", 8)
	pad.add_theme_constant_override("margin_bottom", 4)
	pad.add_child(notes)
	box.add_child(DayKit.scroll(pad))
	var tall: float = _box.y - NOT_NOTES
	var inner: float = _left_w() - 48.0
	var recruit: bool = not _board.recruit_offer.is_empty()
	if _board.offers.is_empty() and not recruit:
		var none: VBoxContainer = DayKit.empty("지금은 걸린 부탁이 없습니다.\n내일 아침 6시에 다시 보세요.", PixelArt.icon("orders"))
		none.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		none.custom_minimum_size.y = tall
		(none.get_child(1) as Label).add_theme_color_override("font_color", Color("5a3424"))
		notes.add_child(none)
		return panel
	if recruit:
		var who: Dictionary = _board.recruit_offer
		var info: Dictionary = QuestBoard.recruit_info(QuestBoard.data(String(who.id)))
		notes.add_child(_listen("recruit", QuestNote.poster(String(who.name), QuestLook.bust(_recruit_face(String(who.name))), int(info.star), _role(info),
			Vector2(POSTER_W, tall), picked == "recruit", pick.bind("recruit"))))
		inner -= POSTER_W + 12.0
	var grid := GridContainer.new()
	grid.columns = 2 if recruit or _board.offers.size() == 4 else 3
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 12)
	notes.add_child(grid)
	var one := Vector2(floorf((inner - 12.0 * (grid.columns - 1)) / grid.columns), maxf(floorf((tall - 12.0) / 2.0), 146.0))
	if _board.offers.size() <= grid.columns:  # 한 줄뿐이면 쪽지를 크게
		one.y = minf(tall, 210.0)
	for q: Dictionary in _board.offers:
		var id: String = "offer:%d" % int(q.uid)
		grid.add_child(_listen(id, QuestNote.offer(q, _face(q), one, picked == id, pick.bind(id))))
	return panel


static func _role(info: Dictionary) -> String:
	if String(info.kind) == "hunter":
		return "동료 · %s" % String(QuestBoard.JOB_NAMES.get(String(info.job), info.job))
	var b: BuildingData = TerritoryLogic.building_data(String(info.fit)) if String(info.fit) != "" else null
	return "관리인 · %s" % b.display_name if b != null else "관리인"


# ── 오른쪽: 자세히 ────────────────────────────────────

func _side() -> Control:
	var panel := PanelContainer.new()
	panel.name = "QuestSide"
	panel.custom_minimum_size.x = SIDE_W
	panel.add_theme_stylebox_override("panel", CozyTheme.tile(Color("fffaf0"), CozyTheme.HONEY, 12.0))
	var box: VBoxContainer = DayKit.column(8)
	panel.add_child(box)
	var body: VBoxContainer = DayKit.column(10)
	box.add_child(DayKit.scroll(body))
	var foot: VBoxContainer = DayKit.column(6)
	foot.name = "QuestFoot"
	box.add_child(foot)
	var q: Dictionary = {}
	match picked.get_slice(":", 0):
		"offer":
			q = QuestBoard.find(_board.offers, int(picked.get_slice(":", 1)))
			if not q.is_empty():
				_show_offer(body, foot, q)
		"active":
			q = QuestBoard.find(_board.active, int(picked.get_slice(":", 1)))
			if not q.is_empty():
				_show_active(body, foot, q)
		"recruit":
			q = _board.recruit_offer
			if not q.is_empty():
				_show_recruit(body, foot, q)
		"guest":
			q = _board.recruit_active
			if not q.is_empty():
				_show_guest(body, foot, q)
	if q.is_empty():
		var none: VBoxContainer = DayKit.empty("왼쪽에서 쪽지를 고르세요", PixelArt.icon("orders"))
		none.size_flags_vertical = Control.SIZE_EXPAND_FILL
		body.size_flags_vertical = Control.SIZE_EXPAND_FILL
		body.add_child(none)
	return panel


## 얼굴 · 제목 (이 창에서 가장 큰 글) · 누구 · 오른쪽 것
func _top(body: VBoxContainer, face: Texture2D, title: String, who: String, under: Control) -> void:
	var head: HBoxContainer = DayKit.row(12)
	body.add_child(head)
	head.add_child(DayKit.slot(face, 76.0))
	var words: VBoxContainer = DayKit.column(3)
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	head.add_child(words)
	var name_label: Label = QuestLook.words(title, 19, CozyTheme.INK, INNER - 90.0)
	name_label.name = "QuestTitle"
	words.add_child(name_label)
	words.add_child(QuestLook.words(who, DayKit.NOTE, CozyTheme.INK2, INNER - 90.0))
	under.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	words.add_child(under)


func _quote(body: VBoxContainer, text: String) -> void:
	body.add_child(QuestLook.words("「%s」" % text, DayKit.BODY, CozyTheme.INK2, INNER))


## 그림 · 이름 · 글 한 줄 (할 일 · 어디서 · 지킬 것 · 포기하면)
func _fact(body: VBoxContainer, art: Texture2D, caption: String, text: String, color: Color = CozyTheme.INK) -> void:
	var line: HBoxContainer = DayKit.row(8)
	body.add_child(line)
	var pic: TextureRect = DayKit.picture(art, 24.0)
	pic.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	line.add_child(pic)
	var name_label: Label = DayKit.text(caption, DayKit.NOTE, CozyTheme.INK2)
	name_label.custom_minimum_size = Vector2(58, 22)
	name_label.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	line.add_child(name_label)
	line.add_child(QuestLook.words(text, DayKit.BODY, color, INNER - 98.0))


func _facts(body: VBoxContainer, qd: QuestData, who: String) -> void:
	_fact(body, QuestLook.icon("quill"), "할 일", QuestBoard.task_text(qd))
	_fact(body, QuestLook.icon("place"), "어디서", qd.where)
	if qd.keep != "":
		_fact(body, QuestLook.icon("lock"), "지킬 것", String(QuestBoard.KEEP_TEXT.get(qd.keep, qd.keep)), CozyTheme.BAD)
	var bad: String = QuestBoard.penalty_text(qd, who).replace("포기하면 ", "")
	if bad != "":
		_fact(body, PixelArt.icon("suspicion" if qd.suspicion else "fear"), "포기하면", bad, CozyTheme.INK2)
	body.add_child(DayKit.section("보상"))
	body.add_child(QuestLook.reward_row(QuestLook.rewards(qd.grade, qd.reward), 32.0, DayKit.BODY))


func _level(grade: int) -> HBoxContainer:
	var line: HBoxContainer = DayKit.row(6)
	line.add_child(QuestLook.skulls(grade))
	line.add_child(DayKit.text(QuestRewards.NAMES[clampi(grade, 1, 4) - 1], DayKit.NOTE, CozyTheme.INK2))
	return line


## 맨 아래: 까닭 (붉은 글) → 곁 단추 · 큰 단추
func _foot(foot: VBoxContainer, main: Button, why: String, beside: Button = null) -> void:
	foot.add_child(HSeparator.new())
	_main = main
	var line: HBoxContainer = DayKit.row(8)
	if beside != null:
		beside.custom_minimum_size = Vector2(72, 42)
		line.add_child(beside)
	if main != null:
		var said_why: Label = DayKit.block(main, why)
		if said_why != null:
			foot.add_child(said_why)
		main.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		line.add_child(main)
	foot.add_child(line)


func _show_offer(body: VBoxContainer, foot: VBoxContainer, q: Dictionary) -> void:
	var qd: QuestData = QuestBoard.data(String(q.id))
	var uid: int = int(q.uid)
	_top(body, QuestLook.bust(_face(q)), qd.title, String(q.who_name), _level(qd.grade))
	_quote(body, qd.text)
	_facts(body, qd, String(q.who))
	_foot(foot, DayKit.button("받기 (Enter)", "main", func() -> void:
		if _board.accept(uid):
			picked = "active:%d" % uid
			UiSounds.hush()  # 이 소리만
			_sounds.play("c_paper")
			_done("의뢰를 받았다: " + qd.title), "Accept_%d" % uid), _board.accept_block(uid))


func _show_active(body: VBoxContainer, foot: VBoxContainer, q: Dictionary) -> void:
	var qd: QuestData = QuestBoard.data(String(q.id))
	var uid: int = int(q.uid)
	_top(body, QuestLook.bust(_face(q)), qd.title, String(q.who_name), _level(qd.grade))
	if bool(q.ready):
		_finished(body, "부탁을 들어줬습니다. 보상을 받으세요.")
	elif qd.kind != "build":
		_progress(body, _count(qd, q))
	if qd.kind == "fetch":  # 모자란 물건은 누르면 얻는 곳
		_lacks(body, qd.need)
	_facts(body, qd, String(q.who))
	var penalty: String = QuestBoard.penalty_text(qd, String(q.who))
	var quit: Button = DayKit.button("포기", "danger", func() -> void:
		ConfirmBox.ask("「%s」 의뢰를 포기할까요?" % qd.title, [penalty if penalty != "" else "벌칙은 없습니다", "이 부탁은 다시 오지 않습니다"], func() -> void: _finish(_board.give_up(uid))), "GiveUp_%d" % uid)
	if qd.kind == "fetch":
		_foot(foot, DayKit.button("넘기기 (Enter)", "main", func() -> void:
			UiSounds.hush()  # 이 소리만
			_sounds.play("c_coin")
			_finish(_board.turn_in(uid)), "TurnIn_%d" % uid), _board.turn_in_block(uid), quit)
	elif bool(q.ready):
		_foot(foot, DayKit.button("보상 받기 (Enter)", "main", func() -> void:
			UiSounds.hush()  # 이 소리만
			_sounds.play("c_coin")
			_finish(_board.claim(uid)), "Claim_%d" % uid), "")
	else:
		_foot(foot, null, "", quit)


func _progress(body: VBoxContainer, n: Array[int]) -> void:
	if n[1] <= 0:
		return
	var line: HBoxContainer = DayKit.row(10)
	body.add_child(line)
	line.add_child(DayKit.bar(n[0], n[1], CozyTheme.LEAF if n[0] >= n[1] else CozyTheme.HONEY, 14.0))
	line.add_child(DayKit.text("%d / %d" % n, DayKit.BODY))


func _finished(body: VBoxContainer, text: String) -> void:
	var line: HBoxContainer = DayKit.row(8)
	line.add_child(QuestLook.dot(QuestLook.icon("tick")))
	line.add_child(QuestLook.words(text, DayKit.BODY, CozyTheme.GOOD, INNER - 40.0))
	body.add_child(line)


func _lacks(body: VBoxContainer, need: Dictionary) -> void:
	for key: String in need:
		var have: int = maxi(_t.amount_of(key), 0)
		if have < int(need[key]):
			body.add_child(MaterialLink.cell(_t, key, "%s %d개 모자람 · 얻는 곳 보기" % [Goods.title(key), int(need[key]) - have], have, int(need[key]), DayKit.BODY, CozyTheme.LEAF, CozyTheme.BAD))


# ── 영입 쪽지 ─────────────────────────────────────────

func _show_recruit(body: VBoxContainer, foot: VBoxContainer, q: Dictionary) -> void:
	var qd: QuestData = QuestBoard.data(String(q.id))
	var info: Dictionary = QuestBoard.recruit_info(qd)
	_top(body, QuestLook.bust(_recruit_face(String(q.name))), String(q.name), _role(info), DayKit.text("★".repeat(int(info.star)), DayKit.BODY, CozyTheme.WARN))
	((body.get_child(0).get_child(0) as PanelContainer).get_child(0) as TextureRect).self_modulate = QuestNote.SHADE
	_quote(body, qd.text)
	var paths: Array = QuestBoard.recruit_paths(qd)
	if not paths.has(path):
		path = paths[0]
	if _board.path_block(qd, path) != "":  # 지금 못 하는 길이면 할 수 있는 쪽을 골라 둠
		for other: String in paths:
			if _board.path_block(qd, other) == "":
				path = other
	if paths.size() > 1:
		body.add_child(DayKit.text("어느 부탁을 들어줄까요?", DayKit.BODY))
	var line: HBoxContainer = DayKit.row(8)
	line.name = "RecruitPaths"
	body.add_child(line)
	for way: String in paths:
		line.add_child(_way_card(qd, way, floorf((INNER - 8.0 * (paths.size() - 1)) / paths.size())))
	if _board.recruit_wall_text() != "":
		body.add_child(QuestLook.words(_board.recruit_wall_text(), DayKit.NOTE, CozyTheme.GRAPE, INNER))
	body.add_child(QuestLook.words("손님방에 머묾 (하루 식량 1) · 들어주면 다음 날 아침 합류", DayKit.NOTE, CozyTheme.INK2, INNER))
	var why: String = _board.recruit_accept_block()
	_foot(foot, DayKit.button("이 부탁 받기 (Enter)", "main", func() -> void:
		if _board.accept_recruit(path):
			picked = "guest"
			UiSounds.hush()  # 이 소리만
			_sounds.play("c_paper")
			_done("%s 손님방에 머문다. 부탁: %s" % [BattleTypes.josa(String(q.name), "이", "가"), QuestBoard.recruit_task_text(qd, path)]), "RecruitAccept_" + path),
		why if why != "" else _board.path_block(qd, path))


func _way_card(qd: QuestData, way: String, wide: float) -> Button:
	var b: Button = DayKit.pick_card(path == way, func() -> void:
		path = way
		UiSounds.cue("click")
		rebuild(), "RecruitPath_" + way, CozyTheme.PAPER2)
	var box: VBoxContainer = DayKit.column(5)
	box.add_child(DayKit.text(QuestBoard.path_name(qd, way), DayKit.NOTE, CozyTheme.INK2))
	var line: HBoxContainer = DayKit.row(6)
	box.add_child(line)
	line.add_child(DayKit.picture(QuestLook.recruit_icon(QuestBoard.parse_task(QuestBoard.recruit_task(qd, way))), 48.0))
	line.add_child(QuestLook.skulls(QuestLog.recruit_grade(qd, way)))
	box.add_child(QuestLook.words(QuestBoard.recruit_task_text(qd, way), DayKit.BODY, CozyTheme.INK, wide - 20.0))
	box.add_child(DayKit.text("얻는 특성", DayKit.NOTE, CozyTheme.INK2))
	box.add_child(QuestLook.words(_board.trait_names(qd, way), DayKit.BODY, CozyTheme.LEAF, wide - 20.0))
	b.add_child(box)
	box.position = Vector2(9, 9)
	DayKit.let_through(b)
	b.custom_minimum_size = Vector2(wide, box.get_combined_minimum_size().y + 18.0)
	return b


func _show_guest(body: VBoxContainer, foot: VBoxContainer, a: Dictionary) -> void:
	var qd: QuestData = QuestBoard.data(String(a.id))
	var task: Dictionary = QuestBoard.parse_task(QuestBoard.recruit_task(qd, String(a.path)))
	var info: Dictionary = QuestBoard.recruit_info(qd)
	_top(body, QuestLook.bust(_recruit_face(String(a.name))), "%s의 부탁" % String(a.name), _role(info), DayKit.badge("손님방에 머묾", CozyTheme.LEMON))
	if bool(a.ready):
		_finished(body, "다 들어줬습니다. 내일 아침 성에 들어옵니다.")
	else:
		_progress(body, _guest_count(a, task))
		if String(task.type) == "fetch":
			_lacks(body, task.pay)
	_quote(body, qd.text)
	_fact(body, QuestLook.icon("quill"), "할 일", QuestBoard.recruit_task_text(qd, String(a.path)))
	if String(task.type) == "need" and _board.need_now(String(task.cond)) != "":
		_fact(body, QuestLook.icon("sun"), "지금", _board.need_now(String(task.cond)))
	_fact(body, QuestLook.icon("exp"), "특성", _board.trait_names(qd, String(a.path)), CozyTheme.LEAF)
	if bool(a.ready):
		return
	var quit: Button = DayKit.button("포기", "danger", func() -> void:
		ConfirmBox.ask("%s 내보낼까요?" % BattleTypes.josa(String(a.name), "을", "를"), ["벌칙은 없습니다", "그 사람은 떠나고 다시 오지 않습니다"], func() -> void: _finish(_board.give_up_recruit())), "RecruitGiveUp")
	if String(task.type) == "fetch":
		_foot(foot, DayKit.button("주기 (Enter)", "main", func() -> void:
			UiSounds.hush()  # 이 소리만
			_sounds.play("c_coin")
			_done(_board.recruit_turn_in()), "RecruitTurnIn"), _board.recruit_turn_in_block(), quit)
	else:
		_foot(foot, null, "", quit)


# ── 작은 것들 ─────────────────────────────────────────

## 의뢰한 사람 얼굴: 동료 · 영지민은 영지에서 보는 그 그림 · 떠돌이 = 상인 그림
func _face(q: Dictionary) -> Texture2D:
	match String(q.who):
		"companion":
			return PixelArt.overseer_face(String(q.who_id), _t.companions.get(String(q.who_id), {}))
		"resident":
			return PixelArt.servant(int(q.who_id), String(_t.book.by_id(int(q.who_id)).get("gender", "")))
	return PortraitArt.supervisor("wanderer:" + String(q.who_name), "", "")


func _recruit_face(person: String) -> Texture2D:
	return PortraitArt.supervisor("recruit:" + person, "", "")


## 끝내거나 포기해 목록에서 빠짐 → 다음에 볼 것으로
func _finish(text: String) -> void:
	_start = ""
	picked = _first_pick()
	_done(text)


## 한 일을 머리 줄과 기록에 남기고 창을 다시 그림
func _done(text: String) -> void:
	if text != "":
		said.emit(text)
		_news.text = text
		_news.tooltip_text = text
	changed.emit()
	rebuild()
