extends Control
## 해 질 녘 준비 (screens.md ①, day-cycle.md 1단계). 기본형: 오늘 밤 갈 지역 · 파티 상태 · 소지품 · 성채 보너스
## → 「출발」(자동 저장 → 필드) 또는 「쉬기」(밤을 건너뛰고 새벽 설계로, 동료 피로 0).
## 카드 장착·준비물 고르기·직접 막기는 뒤 단계 (M2).

const MENU_SCENE: String = "res://scenes/battle/battle_select.tscn"

var _run: RunState
var _region: String = ""
var _box: VBoxContainer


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
			text += " · MP %d · 피로 %d · 충성 %d" % [data.max_mp, _run.fatigue.get(unit.id, 0), _run.loyalty.get(unit.id, unit.start_loyalty)]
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
	_label("HP·MP는 출발할 때 가득 찹니다. 출정하면 동료 피로 +%d." % _run._territory_rules().fatigue_departure, 12, Color(1, 1, 1, 0.55))
	if _run.territory != null:
		var cost: int = _run.meal_cost()
		var hungry: bool = _run.territory.blood < _run._territory_rules().meal_lord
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
