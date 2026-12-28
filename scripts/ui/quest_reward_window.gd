class_name QuestRewardWindow
extends Control
## 낮 퀘스트 보상 창 (C-141 6장 「낮 = 그 자리」): 퀘스트 전리품 3장 중 1장 · 「찾아온 사람들」 ★4 한 명.
## 밤에 끝난 퀘스트는 귀환 화면 (reward_scene)이 같은 차례로 보여 줌. 남은 보상이 없으면 스스로 닫힘.
## 웹으로 치면 영지 페이지 위에 뜨는 짧은 모달 (카드 목록 + 확인 창).

signal closed
signal changed

const GOLD: Color = Color(1.0, 0.82, 0.3)

var _run: RunState
var _panel: PanelContainer
var _box: VBoxContainer


func setup(run: RunState) -> void:
	_run = run


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if size == Vector2.ZERO:
		size = get_viewport_rect().size
	mouse_filter = Control.MOUSE_FILTER_STOP
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.55)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(dim)
	var view: Vector2 = size
	var box_size := Vector2(minf(560.0, view.x * 0.9), minf(420.0, view.y * 0.9))
	_panel = PanelContainer.new()
	_panel.name = "QuestRewardPanel"
	_panel.position = (view - box_size) / 2.0
	_panel.custom_minimum_size = box_size
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.08, 0.07, 0.09, 0.97)
	style.border_color = GOLD
	style.set_border_width_all(1)
	style.set_content_margin_all(14)
	_panel.theme = CozyTheme.day_theme()  # 낮 영지: 밝은 종이 (C-217)
	_panel.add_theme_stylebox_override("panel", CozyTheme.window(14.0) if CozyTheme.day() else style)
	add_child(_panel)
	_box = VBoxContainer.new()
	_box.add_theme_constant_override("separation", 6)
	_panel.add_child(_box)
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


func _clear(head: String) -> void:
	for child in _box.get_children():
		_box.remove_child(child)
		child.queue_free()
	var l := Label.new()
	l.text = head
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size", 14)
	l.add_theme_color_override("font_color", CozyTheme.day_ink(GOLD))
	_box.add_child(l)


func _button(text: String, tip: String, on_press: Callable, button_name: String = "") -> Button:
	var b := Button.new()
	b.text = text
	b.tooltip_text = tip
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if button_name != "":
		b.name = button_name
	b.pressed.connect(on_press)
	_box.add_child(b)
	return b


func _show_spoils(note: String) -> void:
	var q: Dictionary = _run.spoils.quest_spoil_now
	_clear("%s퀘스트 보상 — %s %s\n퀘스트 전리품 1장을 고르세요. (칙령 칸 %s)" % [note + "\n" if note != "" else "", String(q.title), QuestRewards.skulls(int(q.grade)), _run.spoils.edict_count_text()])
	for info: Dictionary in _run.spoils.make_spoils_offer():
		var label: String = "%s%s — %s" % [String(info.name), " +" if bool(info.plus) else "", String(info.text)]
		_button(label, String(info.text), func() -> void:
			ConfirmBox.ask("「%s」%s 가져가시겠습니까?" % [String(info.name), ConfirmBox.obj(String(info.name))], [], _take.bind(info)), "QuestSpoil_" + String(info.entry).replace(":", "_"))
	_button("건너뛰기 (금화 +%d)" % _run.plan.edict_skip_gold, "이번엔 아무것도 받지 않는다", func() -> void:
		_run.spoils.skip_edict()
		next("받지 않았다. (금화 +%d)" % _run.plan.edict_skip_gold), "QuestSpoilSkip")


func _take(info: Dictionary) -> void:
	var entry: String = String(info.entry)
	if not _run.spoils.spoil_needs_target(entry):
		_run.spoils.pick_spoil(entry)
		next("%s 얻었다." % BattleTypes.josa("「%s」" % String(info.name), "을", "를"))
		return
	_clear("「%s」 — %s" % [String(info.name), "「+」로 다듬을 칙령을 고르세요." if String(info.kind) == "refine" else "칙령 칸과 서랍이 가득 찼어요. 하나를 불태우세요 (피 +%d)." % _run.plan.edict_burn_blood])
	var targets: Array[String] = []
	if String(info.kind) == "refine":
		targets.append_array(_run.spoils.refine_targets())
	else:
		targets.append_array(_run.spoils.burn_targets(info))
	for target: String in targets:
		var card: CardData = Spoils.load_edict(target.get_slice(":", 1) if target.contains(":") else target)
		_button("「%s」%s" % [card.display_name if card != null else target, " 다듬기" if String(info.kind) == "refine" else " 불태우기"], "", func() -> void:
			_run.spoils.pick_spoil(entry, target)
			next("%s 얻었다." % BattleTypes.josa("「%s」" % String(info.name), "을", "를")))
	_button("받지 않기", "", func() -> void:
		_run.spoils.discard_edict()
		next("%s 받지 않았다." % BattleTypes.josa("「%s」" % String(info.name), "은", "는")))


func _show_recruits(note: String) -> void:
	var pick: Dictionary = _run.quests.recruits[0]
	var picks: Array = pick.get("picks", [])
	_clear("%s찾아온 사람들 — 「%s」 소문을 듣고 ★4가 갈림길에 섰다. 한 명을 고르세요.\n(고르지 않은 사람은 나중에 영입 쪽지로 나올 수 있어요)" % [note + "\n" if note != "" else "", String(pick.title)])
	if picks.is_empty():
		_run.quests.recruits.pop_front()
		next(note)
		return
	for qid in picks:
		var qd: QuestData = QuestBoard.data(String(qid))
		if qd == null:
			continue
		var info: Dictionary = QuestBoard.recruit_info(qd)
		var role: String = ("동료 · " + String(QuestBoard.JOB_NAMES.get(String(info.job), String(info.job)))) if String(info.kind) == "hunter" else String((load("res://data/territory/rules.tres") as TerritoryRules).sup_titles.get(String(info.named), "관리인"))
		var traits: Array[String] = QuestBoard.recruit_traits(qd, "easy")
		var person: String = String(info.name)
		_button("%s %s — %s" % [person, "★".repeat(int(info.star)), role], ("특성: " + ", ".join(traits) if not traits.is_empty() else "") + ("\n「%s」" % qd.quote if qd.quote != "" else ""), func() -> void:
			ConfirmBox.ask("%s%s 데려올까요?" % [person, ConfirmBox.obj(person)], _run.rescue_log.recruit_note(String(info.kind)), func() -> void:
				next(_run.quests.take_recruit(String(qid)))), "Recruit_" + String(qid))
