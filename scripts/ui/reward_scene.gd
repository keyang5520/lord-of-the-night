extends Control
## 귀환 보상 화면 (rewards.md 3장): 묶음 3개 중 하나를 열어 카드 1장을 고른다.
## 고른 카드는 그 캐릭터가 영구로 배운다 (skill-cards.md: 습득 칸 3, 차면 하나를 잊어야 함).
## 규칙과 상태는 RunState가 들고, 여기서는 보여주기와 입력만 한다.

const BATTLE_SCENE: String = "res://scenes/battle/battle.tscn"
const MENU_SCENE: String = "res://scenes/battle/battle_select.tscn"

const GRADE_NAMES: Dictionary = {
	BattleTypes.Grade.COMMON: "일반",
	BattleTypes.Grade.UNCOMMON: "고급",
	BattleTypes.Grade.RARE: "희귀",
	BattleTypes.Grade.UNIQUE: "유니크",
}
const GRADE_COLORS: Dictionary = {
	BattleTypes.Grade.COMMON: Color(0.85, 0.85, 0.85),
	BattleTypes.Grade.UNCOMMON: Color(0.45, 0.8, 1.0),
	BattleTypes.Grade.RARE: Color(1.0, 0.8, 0.3),
	BattleTypes.Grade.UNIQUE: Color(1.0, 0.45, 0.8),
}

var _run: RunState
var _offer: Array[Dictionary] = []

var _title: Label
var _party_box: VBoxContainer
var _prompt: Label
var _choices: VBoxContainer


func _ready() -> void:
	_run = GameState.run
	_build_ui()
	if _run == null:
		_prompt.text = "진행 중인 게임이 없다."
		_add_choice("메뉴로", "", _go_menu)
		return
	var blood: int = _run.territory.blood if _run.territory != null else _run.blood
	var gold: int = _run.territory.gold if _run.territory != null else _run.gold
	_title.text = "%d일 밤 귀환%s — 피 %d · 금화 %d" % [_run.current_day(), " (보스 처치: 한 번 더 고르기)" if _run.boss_killed or (not _run.is_field() and _run.is_boss_night()) else "", blood, gold]
	_refresh_party()
	_new_offer()


# ── 흐름 ──────────────────────────────────────────────

func _new_offer() -> void:
	_offer = _run.make_offer()
	_show_bundles()


func _show_bundles() -> void:
	_clear("카드 묶음을 하나 열어 보세요. 고를 수 있는 건 1장뿐이에요. (남은 고르기 %d)" % _run.picks_left)
	for bundle in _offer:
		var label: String = "%s %s (%d장)" % ["★" if bundle.gold else "▣", bundle.label, bundle.cards.size()]
		_add_choice(label, "금색: 희귀 이상 카드가 들어 있음" if bundle.gold else "", _open_bundle.bind(bundle))
	if _offer.is_empty():
		_prompt.text = "더 배울 카드가 없다."
	_add_choice("건너뛰기", "이번엔 고르지 않는다", _skip)


func _open_bundle(bundle: Dictionary) -> void:
	var who: String = _run.roster()[bundle.unit_id].display_name
	var slots: String = "%d/%d칸" % [_run.cards_of(bundle.unit_id).size(), _run.card_slots(bundle.unit_id)]
	_clear("%s — %s 배운다 (%s)" % [bundle.label, BattleTypes.josa(who, "이", "가"), slots])
	for card: SkillData in bundle.cards:
		var button: Button = _add_choice(_card_text(card), card.description, _pick.bind(bundle.unit_id, card))
		button.add_theme_color_override("font_color", GRADE_COLORS.get(card.grade, Color.WHITE))
	_add_choice("◂ 다른 묶음 보기", "", _show_bundles)


func _pick(unit_id: String, card: SkillData) -> void:
	if _run.slots_full(unit_id):
		_ask_forget(unit_id, card)
		return
	_run.learn(unit_id, card.id)
	_after_pick("%s 새로 배움: 「%s」" % [_run.roster()[unit_id].display_name, card.display_name])


## 칸이 가득 차면 하나를 잊어야 새로 배운다
func _ask_forget(unit_id: String, card: SkillData) -> void:
	_clear("칸이 가득 찼다. 「%s」 — 배우려면 하나를 잊어야 한다." % card.display_name)
	for old_id: String in _run.cards_of(unit_id):
		var old: SkillData = RunState.load_card(old_id)
		_add_choice("「%s」 잊기" % old.display_name, old.description, _replace.bind(unit_id, card, old))
	_add_choice("취소", "", _show_bundles)


func _replace(unit_id: String, card: SkillData, old: SkillData) -> void:
	_run.learn(unit_id, card.id, old.id)
	_after_pick("%s: 「%s」 잊음 → 「%s」 배움" % [_run.roster()[unit_id].display_name, old.display_name, card.display_name])


func _skip() -> void:
	_run.skip_pick()
	_after_pick("이번엔 고르지 않았다.")


func _after_pick(text: String) -> void:
	_refresh_party()
	if _run.picks_left > 0:
		_new_offer()
		_prompt.text = text + " 한 번 더 고를 수 있다!"
		return
	if _run.territory != null and _run.night_index + 1 < _run.plan.night_count():
		# 필드 모드: 새벽 영지 설계 → 낮 → 해 질 녘 출발은 영지 화면에서
		_clear(text + "

성으로 돌아왔다. 새벽이 밝아 온다.")
		_add_choice("새벽: 영지로 ▶", "건설·동료 배치 → 낮 시작", _go_territory)
		return
	_run.finish_return()
	if _run.is_finished():
		_clear(text + "\n\n%s 끝! 여기까지가 1단계예요. 모은 피 %d" % [_run.plan.title, _run.blood])
		GameState.delete_save()
		_add_choice("메뉴로", "", _finish_run)
		return
	GameState.save_run()
	_clear(text + "\n\n낮이 지나고 다시 해가 진다. (자동 저장됨)")
	var where: String = "검은 숲" if _run.is_field() else _run.current_encounter().title
	_add_choice("%d일 밤 출발 ▶" % _run.current_day(), where, _go_battle)
	_add_choice("메뉴로", "", _go_menu)


func _go_territory() -> void:
	GameState.save_dawn()  # 귀환한 새벽 자동 저장 (field.md 6장): 밤에 쓰러지면 여기로
	get_tree().change_scene_to_file(GameState.TERRITORY_SCENE)


func _go_battle() -> void:
	get_tree().change_scene_to_file(GameState.run_scene())


func _go_menu() -> void:
	get_tree().change_scene_to_file(MENU_SCENE)


func _finish_run() -> void:
	GameState.end_run()
	_go_menu()


# ── 표시 ──────────────────────────────────────────────

func _refresh_party() -> void:
	for child in _party_box.get_children():
		child.queue_free()
	var head := Label.new()
	head.text = "파티 — 습득한 스킬 카드 (칸 %d)" % _run.plan.card_slots
	head.add_theme_font_size_override("font_size", 18)
	_party_box.add_child(head)
	var team: Dictionary = _run.roster()
	for unit_id: String in team:
		var data: UnitData = team[unit_id]
		var uniques: PackedStringArray = []
		for skill in data.skills:
			uniques.append(skill.display_name)
		var learned: PackedStringArray = []
		for card_id: String in _run.cards_of(unit_id):
			learned.append(RunState.load_card(card_id).display_name)
		var line := Label.new()
		var lv: int = _run.levels.get(unit_id, 1)
		line.text = "%s Lv%d (경험치 %d/%d)  고유: %s\n    카드 %d/%d: %s" % [data.display_name, lv, _run.exp.get(unit_id, 0), _run.exp_to_next(lv), ", ".join(uniques), learned.size(), _run.card_slots(unit_id),
			", ".join(learned) if not learned.is_empty() else "—"]
		line.add_theme_font_size_override("font_size", 14)
		_party_box.add_child(line)


func _card_text(card: SkillData) -> String:
	var cost: String = "행동 %d" % card.ap_cost
	if card.cost_type == BattleTypes.Cost.HP_PCT:
		cost += " · HP %d%%" % card.cost
	if card.cooldown > 0:
		cost += " · 대기 %d" % card.cooldown
	return "[%s] %s  (%s)\n%s" % [GRADE_NAMES.get(card.grade, "?"), card.display_name, cost, card.description]


func _clear(prompt: String) -> void:
	_prompt.text = prompt
	for child in _choices.get_children():
		child.queue_free()


func _add_choice(text: String, tooltip: String, on_press: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.tooltip_text = tooltip
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.custom_minimum_size = Vector2(520, 44)
	button.pressed.connect(on_press)
	_choices.add_child(button)
	return button


func _build_ui() -> void:
	var background := ColorRect.new()
	background.color = Color(0.07, 0.06, 0.1)
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(background)

	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side: String in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 28)
	add_child(margin)

	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 12)
	margin.add_child(root)

	_title = Label.new()
	_title.add_theme_font_size_override("font_size", 26)
	root.add_child(_title)

	var body := HBoxContainer.new()
	body.add_theme_constant_override("separation", 32)
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(body)

	var left := VBoxContainer.new()
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.add_theme_constant_override("separation", 8)
	body.add_child(left)
	_prompt = Label.new()
	_prompt.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_prompt.custom_minimum_size = Vector2(520, 0)
	left.add_child(_prompt)
	_choices = VBoxContainer.new()
	_choices.add_theme_constant_override("separation", 6)
	left.add_child(_choices)

	_party_box = VBoxContainer.new()
	_party_box.custom_minimum_size = Vector2(380, 0)
	_party_box.add_theme_constant_override("separation", 6)
	body.add_child(_party_box)
