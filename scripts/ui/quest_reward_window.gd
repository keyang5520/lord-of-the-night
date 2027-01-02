class_name QuestRewardWindow
extends Control
## 낮 퀘스트 보상 창 (C-141 6장 「낮 = 그 자리」): 퀘스트 전리품 3장 중 1장 · 「찾아온 사람들」 ★4 한 명.
## 밤에 끝난 퀘스트는 귀환 화면 (reward_scene)이 같은 차례로 보여 줌. 남은 보상이 없으면 스스로 닫힘.
## 웹으로 치면 영지 페이지 위에 뜨는 짧은 모달 (카드 목록 + 확인 창).

signal closed
signal changed

const WINDOW: Vector2 = Vector2(860, 430)

var _run: RunState
var _root: VBoxContainer
var _sounds: SceneSounds


func setup(run: RunState) -> void:
	_run = run


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if size == Vector2.ZERO:
		size = get_viewport_rect().size
	mouse_filter = Control.MOUSE_FILTER_STOP
	theme = CozyTheme.theme()
	_sounds = SceneSounds.new()
	add_child(_sounds)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.55)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(dim)
	var panel := PanelContainer.new()
	panel.name = "QuestRewardPanel"
	panel.position = ((size - WINDOW) / 2.0).round()
	panel.size = WINDOW
	panel.add_theme_stylebox_override("panel", CozyTheme.window(10.0))
	add_child(panel)
	_root = DayKit.column(10)
	panel.add_child(_root)
	next("")


## 닫힐 때의 마지막 결과 글 (C-328: 영지 화면이 안내 줄 · 기록에 남김)
var last_note: String = ""

## 다음 보상 (없으면 닫음)
func next(note: String) -> void:
	changed.emit()
	if not _run.spoils.start_quest_spoil().is_empty():
		_show_spoils(note)
	elif not _run.quests.recruits.is_empty():
		_show_recruits(note)
	else:
		last_note = note
		closed.emit()
		queue_free()


## 머리 · 한 줄 말 · 카드 자리를 새로 깔고 카드가 들어갈 줄을 돌려줌. note = 방금 받은 것
func _page(title: String, icon: Texture2D, words: String, note: String) -> HBoxContainer:
	for child in _root.get_children():
		_root.remove_child(child)
		child.queue_free()
	_root.add_child(DayKit.header(title, icon, CozyTheme.HONEY, "", Callable(), note))
	var said: Label = QuestLook.words(words, DayKit.BODY, CozyTheme.INK, WINDOW.x - 60.0)
	said.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_root.add_child(said)
	var cards: HBoxContainer = DayKit.row(14)
	cards.alignment = BoxContainer.ALIGNMENT_CENTER
	cards.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_root.add_child(cards)
	return cards


## 고를 카드 한 장: 딱지 · 그림 · 이름 · 무엇이 좋아지나
func _card(cards: HBoxContainer, count: int, node_name: String, kind: String, tint: Color, art: Texture2D, title: String, text: String, on_press: Callable) -> void:
	var wide: float = minf(264.0, floorf((WINDOW.x - 20.0 - 14.0 * (count - 1)) / maxi(count, 1)))
	var b: Button = DayKit.pick_card(false, func() -> void:
		UiSounds.cue("click")
		on_press.call(), node_name)
	b.toggle_mode = false
	b.custom_minimum_size = Vector2(wide, 0)
	var box: VBoxContainer = DayKit.column(8)
	var mark: PanelContainer = DayKit.badge(kind, tint)
	mark.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.add_child(mark)
	var slot: PanelContainer = DayKit.slot(art, 88.0)
	slot.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.add_child(slot)
	for part: Array in [[title, DayKit.HEAD, CozyTheme.INK], [text, DayKit.BODY, CozyTheme.INK2]]:
		var l: Label = QuestLook.words(part[0], part[1], part[2], wide - 28.0)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		box.add_child(l)
	b.add_child(box)
	box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 12)
	DayKit.let_through(b)
	cards.add_child(b)


## 오른쪽 아래 「받지 않기」
func _skip(words: String, node_name: String, on_press: Callable) -> void:
	var line: HBoxContainer = DayKit.row(8)
	line.alignment = BoxContainer.ALIGNMENT_END
	line.add_child(DayKit.button(words, "plain", on_press, node_name))
	_root.add_child(line)


func _show_spoils(note: String) -> void:
	var q: Dictionary = _run.spoils.quest_spoil_now
	var offer: Array = _run.spoils.make_spoils_offer()
	var cards: HBoxContainer = _page("의뢰 보상", QuestLook.icon("cards"), "「%s」 보상입니다. 한 장을 고르세요.  (칙령 칸 %s)" % [String(q.title), _run.spoils.edict_count_text()], note)
	for info: Dictionary in offer:
		var kind: Array = SpoilCard.KINDS.get(String(info.kind), [String(info.kind), CozyTheme.LILAC])
		_card(cards, offer.size(), "QuestSpoil_" + String(info.entry).replace(":", "_"), String(kind[0]), (kind[1] as Color).lightened(0.5), SpoilCard.icon_of(info), String(info.name) + (" +" if bool(info.plus) else ""), String(info.text), func() -> void:
			ConfirmBox.ask("「%s」%s 가져가시겠습니까?" % [String(info.name), ConfirmBox.obj(String(info.name))], [], _take.bind(info)))
	_skip("받지 않고 금화 %d" % _run.plan.edict_skip_gold, "QuestSpoilSkip", func() -> void:
		_run.spoils.skip_edict()
		UiSounds.hush()  # 이 소리만
		_sounds.play("c_coin")
		next("받지 않았다. (금화 +%d)" % _run.plan.edict_skip_gold))


func _take(info: Dictionary) -> void:
	var entry: String = String(info.entry)
	var got: String = "%s 얻었다." % BattleTypes.josa("「%s」" % String(info.name), "을", "를")
	if not _run.spoils.spoil_needs_target(entry):
		_run.spoils.pick_spoil(entry)
		next(got)
		return
	var refine: bool = String(info.kind) == "refine"
	var targets: Array[String] = []
	targets.append_array(_run.spoils.refine_targets() if refine else _run.spoils.burn_targets(info))
	var cards: HBoxContainer = _page("칙령 다듬기" if refine else "자리 만들기", SpoilCard.icon_of(info), "「+」로 다듬을 칙령을 고르세요." if refine else "칙령 칸과 서랍이 가득 찼습니다. 하나를 불태우면 %s 들어갑니다 (피 +%d)." % [BattleTypes.josa("「%s」" % String(info.name), "이", "가"), _run.plan.edict_burn_blood], "")
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	cards.add_child(DayKit.scroll(grid))
	for target: String in targets:
		var card: CardData = Spoils.load_edict(target.get_slice(":", 1) if target.contains(":") else target)
		var b: Button = DayKit.button("「%s」 %s" % [card.display_name if card != null else target, "다듬기" if refine else "불태우기"], "plain" if refine else "danger", func() -> void:
			_run.spoils.pick_spoil(entry, target)
			next(got))
		b.icon = PixelArt.icon("edict")
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.add_theme_constant_override("icon_max_width", 28)
		b.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		b.custom_minimum_size = Vector2(0, 42)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grid.add_child(b)
	_skip("받지 않기", "", func() -> void:
		_run.spoils.discard_edict()
		next("%s 받지 않았다." % BattleTypes.josa("「%s」" % String(info.name), "은", "는")))


func _show_recruits(note: String) -> void:
	var pick: Dictionary = _run.quests.recruits[0]
	var picks: Array = pick.get("picks", [])
	if picks.is_empty():
		_run.quests.recruits.pop_front()
		next(note)
		return
	var cards: HBoxContainer = _page("찾아온 사람들", PixelArt.icon("servants"), "「%s」 소문을 듣고 왔습니다. 한 명을 고르세요. 나머지는 나중에 게시판으로 올 수 있습니다." % String(pick.title), note)
	for qid in picks:
		var qd: QuestData = QuestBoard.data(String(qid))
		if qd == null:
			continue
		var info: Dictionary = QuestBoard.recruit_info(qd)
		var role: String = ("동료 · " + String(QuestBoard.JOB_NAMES.get(String(info.job), String(info.job)))) if String(info.kind) == "hunter" else String((load("res://data/territory/rules.tres") as TerritoryRules).sup_titles.get(String(info.named), "관리인"))
		var traits: String = _run.territory.quest_board.trait_names(qd, "easy")
		var person: String = String(info.name)
		_card(cards, picks.size(), "Recruit_" + String(qid), role, CozyTheme.LILAC, QuestLook.bust(PortraitArt.supervisor("recruit:" + person, "", "")), "%s\n%s" % [person, "★".repeat(int(info.star))],
			("특성: " + traits if traits != "" else "") + ("\n「%s」" % qd.quote if qd.quote != "" else ""), func() -> void:
				ConfirmBox.ask("%s%s 데려올까요?" % [person, ConfirmBox.obj(person)], _run.rescue_log.recruit_note(String(info.kind)), func() -> void:
					next(_run.quests.take_recruit(String(qid)))))
