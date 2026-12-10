extends Control
## 귀환 보상 화면 (rewards.md 3장, C-047): 칙령 카드 3장 중 1장을 고른다. 묶음을 여는 단계는 없다.
## 칸이 차 있으면 뺄 칙령을 고르거나 새 카드를 버린다. 다시 뽑기 피 20 · 건너뛰기 금화 20.
## 규칙과 상태는 RunState가 들고, 여기서는 보여주기와 입력만 한다.

const BATTLE_SCENE: String = "res://scenes/battle/battle.tscn"
const MENU_SCENE: String = "res://scenes/battle/battle_select.tscn"
const BATTLE_SCRIPT: GDScript = preload("res://scripts/battle/battle_scene.gd")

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
## 칙령 태그 이름 (cards.md 5장)
const TAG_NAMES: Dictionary = {"blood": "피", "fear": "공포", "shadow": "그림자"}
const GOLD_BORDER: Color = Color(1.0, 0.8, 0.3)

var _run: RunState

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
	_refresh_title()
	_refresh_party()
	if _run.picks_left <= 0:
		_after_pick("이긴 전투가 없어 칙령을 내릴 거리가 없다.")
		return
	_show_offer()


# ── 흐름 ──────────────────────────────────────────────

func _show_offer(note: String = "") -> void:
	var offer: Array[CardData] = _run.make_edict_offer()
	var head: String = "보스를 잡았다 — 칙령을 한 번 더 내린다. " if _run.is_bonus_pick() else ""
	_clear("%s%s칙령 카드 1장을 고르세요. (칸 %d/%d · 남은 고르기 %d)" % [note, head, _run.edicts.size(), _run.edict_slots(), _run.picks_left])
	if offer.is_empty():
		_prompt.text = "더 내릴 칙령이 없다."
	for card in offer:
		var button: Button = _add_choice(_card_text(card), card.effect_text, _pick.bind(card))
		button.name = "Edict_" + card.id
		button.add_theme_color_override("font_color", GRADE_COLORS.get(card.grade, Color.WHITE))
		if card.grade >= BattleTypes.Grade.RARE:
			_gold_border(button)
	var have: int = _run.territory.blood if _run.territory != null else _run.blood
	var reroll: Button = _add_choice("다시 뽑기 (피 %d)" % _run.plan.edict_reroll_blood, "3장을 새로 뽑는다 (가진 피 %d)" % have, _reroll)
	reroll.name = "Reroll"
	reroll.disabled = have < _run.plan.edict_reroll_blood
	_add_choice("건너뛰기 (금화 +%d)" % _run.plan.edict_skip_gold, "이번엔 칙령을 내리지 않는다", _skip).name = "Skip"


func _pick(card: CardData) -> void:
	if _run.edicts.size() >= _run.edict_slots():
		_ask_replace(card)
		return
	_run.pick_edict(card.id)
	_after_pick("칙령을 내렸다: 「%s」" % card.display_name)


## 칸이 가득 차면 뺄 칙령을 고르거나 새 카드를 버린다
func _ask_replace(card: CardData) -> void:
	_clear("칙령 칸이 가득 찼다. 「%s」를 내리려면 하나를 거둬야 한다." % card.display_name)
	for old_id: String in _run.edicts:
		var old: CardData = RunState.load_edict(old_id)
		_add_choice("「%s」 거두기" % old.display_name, old.effect_text, _replace.bind(card, old))
	_add_choice("새 카드 「%s」 버리기" % card.display_name, "지금 칙령을 그대로 둔다", _discard.bind(card))
	_add_choice("◂ 다시 보기", "", _show_offer)


func _replace(card: CardData, old: CardData) -> void:
	_run.pick_edict(card.id, old.id)
	_after_pick("「%s」 거둠 → 「%s」 내림" % [old.display_name, card.display_name])


func _discard(card: CardData) -> void:
	_run.discard_edict()
	_after_pick("「%s」는 내리지 않았다." % card.display_name)


func _reroll() -> void:
	if _run.reroll_edict():
		_refresh_title()
		_show_offer("피 %d로 다시 뽑았다. " % _run.plan.edict_reroll_blood)


func _skip() -> void:
	_run.skip_edict()
	_refresh_title()
	_after_pick("이번엔 칙령을 내리지 않았다. (금화 +%d)" % _run.plan.edict_skip_gold)


func _after_pick(text: String) -> void:
	_refresh_party()
	if _run.picks_left > 0:
		_show_offer(text + " ")
		return
	if _show_skill_pick(text):
		return
	text = _take_skill_notes(text)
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


# ── 레벨업 스킬 (skill-cards.md 4장): 칙령 다음에 모아서 ─────────

## 고를 레벨업 스킬이 있으면 보여 주고 true
func _show_skill_pick(note: String) -> bool:
	var pick: Dictionary = _run.next_skill_pick()
	if pick.is_empty():
		return false
	note = _take_skill_notes(note)
	var unit_id: String = pick.unit_id
	var who: String = _run.roster()[unit_id].display_name
	var room: String = "장착 %d칸" % _run.lord_equip_slots() if unit_id == "lord" else "칸 %d/%d" % [_run.cards_of(unit_id).size(), _run.card_slots(unit_id)]
	_clear("%s

레벨업! %s Lv%d — 스킬 %d개 중 1개를 배운다. (%s)" % [note, who, int(pick.level), pick.ids.size(), room])
	for skill_id: String in pick.ids:
		var skill: SkillData = RunState.load_card(skill_id)
		var button: Button = _add_choice(_skill_text(skill), skill.description, _choose_skill.bind(skill))
		button.name = "Skill_" + skill_id
		button.add_theme_color_override("font_color", GRADE_COLORS.get(skill.grade, Color.WHITE))
	return true


func _choose_skill(skill: SkillData) -> void:
	var unit_id: String = _run.skill_offer.unit_id
	var who: String = _run.roster()[unit_id].display_name
	if _run.slots_full(unit_id):
		_clear("%s의 스킬 칸이 가득 찼다. 「%s」를 배우려면 하나를 잊어야 한다." % [who, skill.display_name])
		for old_id: String in _run.cards_of(unit_id):
			var old: SkillData = RunState.load_card(old_id)
			_add_choice("「%s」 잊기" % old.display_name, old.description, func() -> void:
				_run.choose_skill(skill.id, old.id)
				_after_pick("%s: 「%s」 잊음 → 「%s」 배움" % [who, old.display_name, skill.display_name]))
		_add_choice("새 스킬 「%s」 버리기" % skill.display_name, "지금 스킬 그대로", func() -> void:
			_run.discard_skill_pick()
			_after_pick("%s: 「%s」는 배우지 않았다." % [who, skill.display_name]))
		_add_choice("◂ 다시 보기", "", func() -> void: _show_skill_pick(""))
		return
	_run.choose_skill(skill.id)
	var equipped: String = " (장착)" if unit_id == "lord" and _run.lord_equipped().has(skill.id) else (" (장착 칸이 차서 해 질 녘에 바꿀 수 있음)" if unit_id == "lord" else "")
	_after_pick("%s 새로 배움: 「%s」%s" % [who, skill.display_name, equipped])


## 저절로 처리된 레벨업 (후보 1개 · 다 배움) 줄을 붙이고 비움
func _take_skill_notes(text: String) -> String:
	if _run.skill_notes.is_empty():
		return text
	text += "
" + "
".join(_run.skill_notes)
	_run.skill_notes.clear()
	return text


func _skill_text(skill: SkillData) -> String:
	var parts: PackedStringArray = []
	if skill.cost_type == BattleTypes.Cost.HP_PCT:
		parts.append("HP %d%%" % skill.cost)
	if skill.cooldown_sec > 0.0:
		parts.append(("재사용 %s초" if skill.owner == "lord" else "대기 %s초") % BattleLogic._sec(skill.cooldown_sec))
	if skill.owner == "lord":
		parts.append("무게 %d" % skill.weight)
	if skill.owner != "lord":
		parts.append(BATTLE_SCRIPT.condition_text(skill))
	return "[%s] %s  (%s)
%s" % [GRADE_NAMES.get(skill.grade, "?"), skill.display_name, " · ".join(parts) if not parts.is_empty() else "—", skill.description]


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

func _refresh_title() -> void:
	var blood: int = _run.territory.blood if _run.territory != null else _run.blood
	var gold: int = _run.territory.gold if _run.territory != null else _run.gold
	_title.text = "%d일 밤 귀환 — 이긴 전투 %d · 피 %d · 금화 %d" % [_run.current_day(), _run.night_wins, blood, gold]


func _refresh_party() -> void:
	for child in _party_box.get_children():
		child.queue_free()
	var head := Label.new()
	head.text = "칙령 %d/%d칸" % [_run.edicts.size(), _run.edict_slots()]
	head.add_theme_font_size_override("font_size", 18)
	_party_box.add_child(head)
	for card_id: String in _run.edicts:
		var card: CardData = RunState.load_edict(card_id)
		if card == null:
			continue
		var line := Label.new()
		line.text = "· %s [%s] %s\n    %s" % [card.display_name, GRADE_NAMES.get(card.grade, "?"), _tag_text(card), card.effect_text]
		line.add_theme_font_size_override("font_size", 13)
		line.add_theme_color_override("font_color", GRADE_COLORS.get(card.grade, Color.WHITE))
		line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_party_box.add_child(line)
	var counts: Dictionary = _run.edict_tag_counts()
	var tags: PackedStringArray = []
	for tag: String in TAG_NAMES:
		var n: int = int(counts.get(tag, 0))
		tags.append("%s %d%s" % [TAG_NAMES[tag], n, " ★★" if n >= 4 else (" ★" if n >= 2 else "")])
	var tag_line := Label.new()
	tag_line.text = "태그: " + " · ".join(tags) + "  (2장 · 4장 보너스)"
	tag_line.add_theme_font_size_override("font_size", 13)
	_party_box.add_child(tag_line)
	var party := Label.new()
	var lines: PackedStringArray = []
	var team: Dictionary = _run.roster()
	for unit_id: String in team:
		var lv: int = _run.levels.get(unit_id, 1)
		var names: PackedStringArray = []
		for skill in _run.battle_skills(team[unit_id]):
			names.append(skill.display_name)
		lines.append("%s Lv%d (경험치 %d/%d)
    %s" % [team[unit_id].display_name, lv, _run.exp.get(unit_id, 0), _run.exp_to_next(lv), ", ".join(names)])
	party.text = "\n파티\n" + "\n".join(lines)
	party.add_theme_font_size_override("font_size", 14)
	_party_box.add_child(party)


func _card_text(card: CardData) -> String:
	return "[%s] %s  %s\n%s" % [GRADE_NAMES.get(card.grade, "?"), card.display_name, _tag_text(card), card.effect_text]


func _tag_text(card: CardData) -> String:
	var names: PackedStringArray = []
	for tag: String in card.tags:
		names.append(TAG_NAMES.get(tag, tag))
	return "(%s)" % " · ".join(names)


func _gold_border(button: Button) -> void:
	for state: String in ["normal", "hover", "pressed"]:
		var box := StyleBoxFlat.new()
		box.bg_color = Color(0.16, 0.13, 0.08) if state == "normal" else Color(0.24, 0.19, 0.1)
		box.border_color = GOLD_BORDER
		box.set_border_width_all(2)
		box.set_corner_radius_all(4)
		box.content_margin_left = 8
		box.content_margin_right = 8
		button.add_theme_stylebox_override(state, box)


func _clear(prompt: String) -> void:
	_prompt.text = prompt
	for child in _choices.get_children():
		child.queue_free()


func _add_choice(text: String, tooltip: String, on_press: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.tooltip_text = tooltip
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.custom_minimum_size = Vector2(560, 44)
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
