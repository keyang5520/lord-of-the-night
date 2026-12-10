extends Control
## 해 질 녘 준비 (screens.md ①, day-cycle.md 1단계). 기본형: 오늘 밤 갈 지역 · 파티 상태 · 소지품 · 성채 보너스
## → 「출발」(자동 저장 → 필드) 또는 「쉬기」(밤을 건너뛰고 새벽 설계로, 동료 피로 0).
## 영주 스킬 장착 (C-047). 칙령 바꾸기 · 준비물 고르기 · 직접 막기는 뒤 단계 (M2).

const MENU_SCENE: String = "res://scenes/battle/battle_select.tscn"

var _run: RunState
var _region: String = ""
var _box: VBoxContainer
## 사냥꾼의 밤 준비 (C-050): barrier · donation · hide → 고름
var _prep: Dictionary = {}


func _ready() -> void:
	_run = GameState.run
	if _run == null or not _run.is_field() or _run.is_finished():
		get_tree().change_scene_to_file.call_deferred(MENU_SCENE)
		return
	_region = String(_run.departure_region(_run.current_day()).get("id", ""))  # 지난번에 고른 곳 (screens.md ⑱)
	_build_ui()
	_refresh()


## 출발: 자동 저장 → 필드 (지역은 여기서 정했으니 필드에서 다시 묻지 않음)
func _depart() -> void:
	GameState.depart_to_field(_region)


## 사냥꾼의 밤 (C-050): 세바스 한 줄 · 준비 3개 (여러 개 가능)
func _hunters_panel() -> void:
	var r: TerritoryRules = _run._territory_rules()
	_label("세바스: 오늘 밤, 성문 밖에 횃불이 보입니다.%s" % (" (제국 사냥꾼 선발대 — 가장 센 판)" if _run.hunters_forced() else ""), 16, Color(1.0, 0.45, 0.4))
	_label("사냥꾼의 밤: 사냥 대신 영주 집 앞에서 3웨이브를 막습니다. 동료 HP 가득으로 시작 · 웨이브 사이 쉬지 않음 · 도망 없음. 영주가 쓰러져도 게임 오버는 아님 (관으로 피함).", 13, Color(1, 1, 1, 0.8))
	var options: Array = [["barrier", "피의 결계 (피 %d): 1웨이브 적 1명 줄임" % r.hunters_barrier_blood],
		["donation", "교회에 헌금 (금화 %d): 2웨이브 사제가 안 옴" % r.hunters_donation_gold],
		["hide", "영지민을 숨긴다: 다음 날 모두 일 쉼 · 지면 떠나는 영지민 절반"]]
	for option: Array in options:
		var key: String = option[0]
		var check := CheckBox.new()
		check.name = "Prep_" + key
		var block: String = _run.hunters_prep_block(key)
		check.text = String(option[1]) + ("  (%s)" % block if block != "" else "")
		check.disabled = block != ""
		check.button_pressed = bool(_prep.get(key, false)) and block == ""
		check.toggled.connect(func(on: bool) -> void: _prep[key] = on)
		_box.add_child(check)


## [성을 지킨다]: 준비 비용 → 자동 저장 → 1웨이브 전투
func _defend() -> void:
	_run.start_hunters(_prep)
	GameState.field_encounter = _run.hunters_encounter()
	GameState.hunters_battle = true
	GameState.field_region_chosen = false
	GameState.save_run()
	get_tree().change_scene_to_file(GameState.BATTLE_SCENE)


## 쉬기: 밤을 건너뛰고 새벽 영지로 (하루는 지나감)
func _rest() -> void:
	_run.rest_night()
	GameState.field_region_chosen = false
	GameState.save_run()
	get_tree().change_scene_to_file(GameState.TERRITORY_SCENE)


func _refresh() -> void:
	for child in _box.get_children():
		child.queue_free()
	_label("%d일 해 질 녘" % _run.current_day(), 24, Color(1.0, 0.75, 0.45))
	var hunters: bool = _run.hunters_due()
	if hunters:
		_hunters_panel()
	else:
		_label("해가 지고 있다. 오늘 밤 어디로 갈지, 아니면 관 속에서 쉴지 정하자.", 14, Color(1, 1, 1, 0.7))

	_label("오늘 밤 갈 곳", 18, Color.WHITE)
	var regions := HFlowContainer.new()
	for r in _run.regions():
		var button := Button.new()
		button.toggle_mode = true
		button.button_pressed = r.id == _region
		button.disabled = not r.open
		button.text = r.name if r.open else "%s (%s)" % [r.name, "%d일부터" % r.unlock_day if _run.current_day() < r.unlock_day else "아직 지도 없음"]
		button.custom_minimum_size = Vector2(150, 36)
		button.pressed.connect(func() -> void:
			_region = r.id
			_refresh())
		regions.add_child(button)
	_box.add_child(regions)

	var party: Array[UnitData] = _run.tonight_party()
	_label("파티 %d / 5칸" % party.size(), 18, Color.WHITE)
	for unit in party:
		var level: int = _run.levels.get(unit.id, 1)
		var data: UnitData = unit.at_level(level)
		var text: String = "%s Lv%d · HP %d · 공격 %d · 방어 %d" % [unit.display_name, level, data.max_hp, data.attack, data.defense]
		if not unit.is_lord:
			text += " · 피로 %d · 충성 %d" % [_run.fatigue.get(unit.id, 0), _run.loyalty.get(unit.id, unit.start_loyalty)]
			var fatigue: int = _run.fatigue.get(unit.id, 0)
			if fatigue >= 60:
				text += "  (많이 지침 — 쉬기를 고려)"
		var hunger: int = -1
		if not unit.is_lord and _run.territory != null:  # 배고픔 표정 (C-015)
			hunger = _run.territory.companion_hunger_stage(unit.id)
			if hunger > 0:
				text += " · " + (TerritoryLogic.THIRST_NAMES if _run.kin.has(unit.id) else TerritoryLogic.HUNGER_NAMES)[hunger]
		_label("· " + text, 14, Color(1, 1, 1, 0.9))
		if hunger >= 0:
			var label: Label = _box.get_child(_box.get_child_count() - 1)
			var row := HBoxContainer.new()
			var face := TextureRect.new()
			face.texture = HungerFace.face(hunger, _run.kin.has(unit.id))
			face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			face.custom_minimum_size = Vector2(20, 20)
			face.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			_box.remove_child(label)
			label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			row.add_child(face)
			row.add_child(label)
			_box.add_child(row)
		if not unit.is_lord:
			_stance_button(unit.id)
	_lord_skills_panel()
	_label("HP는 출발할 때 가득 찹니다. 출정하면 동료 피로 +%d." % _run._territory_rules().fatigue_departure, 12, Color(1, 1, 1, 0.55))
	if _run.territory != null:
		var cost: int = _run.meal_cost()
		var hungry: bool = _run.territory.blood < _run.territory.lord_meal()
		_label("해 질 녘 식사: 피 %d (가진 피 %d)%s%s" % [cost, _run.territory.blood,
			" — 영주님이 굶습니다: 이 밤 최대 HP −%d%%" % _run._territory_rules().lord_hunger_hp_pct if hungry else "",
			" · 혈족 의식: 이 밤 최대 HP −%d%%" % _run.pending_hp_penalty if _run.pending_hp_penalty > 0 else ""], 13, Color(1.0, 0.55, 0.55) if hungry else Color(1, 1, 1, 0.8))

	var items: PackedStringArray = []
	for item_id: String in _run.inventory:
		if _run.inventory[item_id] > 0:
			var path: String = "res://data/items/%s.tres" % item_id
			items.append("%s %d" % [(load(path) as ItemData).display_name if ResourceLoader.exists(path) else item_id, _run.inventory[item_id]])
	_label("소지품: " + (", ".join(items) if not items.is_empty() else "없음"), 14, Color(1, 1, 1, 0.9))
	var bonuses: Array[String] = _run.night_bonuses()
	if not bonuses.is_empty():
		_label("성채 보너스: " + ", ".join(bonuses.map(func(id: String) -> String: return TerritoryLogic.BONUS_TEXT.get(id, id))), 14, Color(1.0, 0.85, 0.5))

	var buttons := HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 16)
	if hunters:  # 사냥꾼의 밤: [성을 지킨다] / [사냥을 나간다] (쉬기 없음)
		var defend := Button.new()
		defend.name = "Defend"
		defend.text = "성을 지킨다 ▶ (영주 집 앞 3웨이브)"
		defend.custom_minimum_size = Vector2(280, 48)
		defend.pressed.connect(_defend)
		buttons.add_child(defend)
		var away := Button.new()
		away.name = "HuntAnyway"
		away.text = "사냥을 나간다 (영지 무방비)"
		away.tooltip_text = "사냥은 평소대로. 귀환하면 0웨이브 결과: 건물 2채 전소 · 영지민 10%% 떠남 · 공포 +10 · 다음 밤 영주 최대 HP −%d%%" % _run._territory_rules().hunters_zero_lord_hp_pct
		away.custom_minimum_size = Vector2(240, 48)
		away.disabled = _region == ""
		away.pressed.connect(func() -> void:
			_run.skip_hunters()
			_depart())
		buttons.add_child(away)
		_box.add_child(buttons)
		return
	var go := Button.new()
	go.text = "%d일 밤 출발 ▶ (자동 저장)" % _run.current_day()
	go.custom_minimum_size = Vector2(240, 48)
	go.disabled = _region == ""
	go.pressed.connect(_depart)
	buttons.add_child(go)
	var rest := Button.new()
	rest.text = "쉬기 — 밤을 건너뜀"
	rest.tooltip_text = "동료 피로 0, 부상 회복. 하루는 지나가고 귀환 보상은 없어요 (day-cycle.md)"
	rest.custom_minimum_size = Vector2(200, 48)
	rest.pressed.connect(_rest)
	buttons.add_child(rest)
	_box.add_child(buttons)


## 영주 스킬 장착 (skill-cards.md 5장): 아는 스킬 중 4개 (각성 ② +1). 누르면 켜고 끔
func _lord_skills_panel() -> void:
	var known: Array[SkillData] = _run.lord_known()
	var equipped: Array[String] = _run.lord_equipped()
	_label("영주 스킬 장착 %d / %d칸" % [equipped.size(), _run.lord_equip_slots()], 16, Color(1.0, 0.75, 0.75))
	var flow := HFlowContainer.new()
	flow.name = "LordSkills"
	for skill in known:
		var on: bool = equipped.has(skill.id)
		var button := Button.new()
		button.name = "LordSkill_" + skill.id
		button.toggle_mode = true
		button.button_pressed = on
		button.focus_mode = Control.FOCUS_NONE
		button.text = ("● " if on else "○ ") + skill.display_name + (" · HP %d%%" % skill.cost if skill.cost_type == BattleTypes.Cost.HP_PCT else "")
		button.tooltip_text = skill.description
		button.disabled = not on and equipped.size() >= _run.lord_equip_slots()
		button.custom_minimum_size = Vector2(150, 32)
		button.pressed.connect(func() -> void:
			_run.set_lord_equip(skill.id, not on)
			_refresh())
		flow.add_child(button)
	_box.add_child(flow)


## 동료 전투 성향 (battle.md 0장): 누를 때마다 공격 → 균형 → 보호. 전투 중에도 동료 칸을 눌러 바꿀 수 있다
func _stance_button(unit_id: String) -> void:
	var button := Button.new()
	button.focus_mode = Control.FOCUS_NONE
	button.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	button.tooltip_text = "공격: HP가 가장 적은 적 · 피해 스킬 먼저\n균형: 영주를 노리는 적 → 앞줄\n보호: 영주를 치려는 적 · 수호·회복 먼저 · HP 40% 이하면 방어"
	var refresh: Callable = func() -> void:
		button.text = "    성향: %s ▸" % BattleTypes.STANCE_NAMES[_run.stance_of(unit_id)]
	refresh.call()
	button.pressed.connect(func() -> void:
		_run.set_stance(unit_id, ((_run.stance_of(unit_id) + 1) % 3) as BattleTypes.Stance)
		refresh.call())
	_box.add_child(button)


func _label(text: String, font_size: int, color: Color) -> void:
	var label := Label.new()
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	_box.add_child(label)


func _build_ui() -> void:
	var background := ColorRect.new()
	background.color = Color(0.12, 0.07, 0.1)
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(background)
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side: String in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 32)
	add_child(margin)
	var scroll := ScrollContainer.new()
	margin.add_child(scroll)
	_box = VBoxContainer.new()
	_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_box.add_theme_constant_override("separation", 10)
	scroll.add_child(_box)
