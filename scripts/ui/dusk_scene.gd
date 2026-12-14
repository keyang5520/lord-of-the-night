extends Control
## 출발 준비 (screens.md ①, C-068). 영지 성문 확인 창의 「파티 · 출전 위치 바꾸기 ›」로 열림: 출전 위치 (성 · 장악한 초소, C-053) · 파티 상태 · 동료 지도 능력 · 소지품 · 성채 보너스
## → [출발] (하루를 닫고 자동 저장 → 밤 지도) 또는 [닫기] (영지 그대로 돌아감). 교단의 진격은 18:00에 저절로 뜸 ([성을 지킨다] / [사냥을 나간다]).
## 영주 스킬 장착 (C-047) · 칙령 바꾸기 (장착 ↔ 서랍 · 자리 · 포고 쓰기 · 서랍 넓히기, C-055). 준비물 고르기 · 직접 막기는 뒤 단계 (M2).

const MENU_SCENE: String = "res://scenes/battle/battle_select.tscn"
## 동료 지도 능력 (C-053, 출전 고르는 화면의 동료 카드에만): 파티에 있으면 늘 켜짐
const MAP_ABILITIES: Dictionary = {"hunter": "멀리 보기 — 핀의 적 구성이 보임", "blacksmith": "길 뚫기 — 바위로 막힌 길을 엶",
	"cook": "자물쇠 — 보물 금고까지 (2배)", "tax_officer": "뇌물 — 금화 30으로 경비 통과 (초소 · 호송대 · 상단 · 창고)",
	"wolf_child": "늑대 길 — 늑대 · 짐승 위험 −1", "alchemist": "야영 — 파티 HP 25%, +1시간 (밤에 1번)"}

var _run: RunState
var _region: String = ""
var _box: VBoxContainer
## 교단의 진격 준비 (C-057): barrier · donation · hide · trap · call_all → 고름
var _prep: Dictionary = {}
## 칸이 찼을 때 장착하려고 고른 서랍 칙령 (다음에 누른 장착 칙령과 자리를 바꿈)
var _swap_pick: String = ""
## 영지 성문에서 열었나 (아직 영지를 안 떠남: 날은 다음 밤, [닫기] 있음)
var _from_territory: bool = false


func _ready() -> void:
	_run = GameState.run
	if _run == null or not _run.is_field() or _run.is_finished():
		get_tree().change_scene_to_file.call_deferred(MENU_SCENE)
		return
	_from_territory = GameState.prep_from_territory and _run.territory != null
	GameState.prep_from_territory = false
	_region = String(_run.departure_region(_night_day()).get("id", ""))  # 지난번에 고른 곳 (screens.md ⑱)
	_build_ui()
	_refresh()
	GameState.first("first_party")  # 처음 출발 준비 화면 (C-061)
	if not _run.edicts.is_empty() or not _run.edict_set.drawer.is_empty():
		GameState.first("first_edict")


## 이 화면의 밤 (영지에서 열었으면 나가면 갈 밤)
func _night_day() -> int:
	return _run.next_night_day() if _from_territory else _run.current_day()


func _party() -> Array[UnitData]:
	return _run.next_party() if _from_territory else _run.tonight_party()


## 출발: (영지에서 열었으면 하루를 닫고) 자동 저장 → 필드 (지역은 여기서 정했으니 필드에서 다시 묻지 않음)
func _depart() -> void:
	if _from_territory:
		_run.region = _region
		_run.leave_by_gate()
		if _run.is_finished():
			get_tree().change_scene_to_file(MENU_SCENE)
			return
	GameState.depart_to_field(_region)


## [닫기]: 영지로 그대로 돌아감 (시각 · 축제 그대로)
func _close() -> void:
	_run.region = _region
	get_tree().change_scene_to_file(GameState.TERRITORY_SCENE)


## 교단의 진격 (C-057): 세바스 한 줄 · 방어선 시설 · 준비 5개 (여러 개 가능)
func _hunters_panel() -> void:
	var r: TerritoryRules = _run._territory_rules()
	_label("세바스: 오늘 밤, 성문 밖에 횃불이 보입니다.%s" % (" (제국 토벌대 — 가장 센 판)" if _run.hunters_forced() else ""), 16, Color(1.0, 0.45, 0.4))
	_label("교단의 진격: 사냥 대신 영주 집 앞에서 3웨이브를 막습니다. 동료 HP 가득으로 시작 · 웨이브 사이 쉬지 않음 · 도망 없음. 영주가 쓰러져도 게임 오버는 아님 (관으로 피함).", 13, Color(1, 1, 1, 0.8))
	var options: Array = [["barrier", "피의 결계 (피 %d): 1웨이브 적 1명 줄임" % r.hunters_barrier_blood],
		["donation", "교회 뒷돈 (금화 %d): 2웨이브 사제가 안 옴" % r.hunters_donation_gold],
		["hide", "영지민을 숨긴다: 다음 날 모두 일 쉼 · 지면 떠나는 영지민 절반"],
		["trap", "함정 (판자 %d · 강철 %d): 웨이브마다 앞줄 적 출혈" % [r.hunters_trap_plank, r.hunters_trap_iron]],
		["call_all", "동료 모두 부르기: 감독을 멈추고 예비 칸으로 (앞에서 쓰러지면 2초 뒤 교대)"]]
	_label(_run.defense_summary(), 13, Color(1.0, 0.85, 0.55))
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



func _refresh() -> void:
	for child in _box.get_children():
		child.queue_free()
	_label("%d일 밤 · 출발 준비" % _night_day(), 24, Color(1.0, 0.75, 0.45))
	var hunters: bool = _run.hunters_due() and not _from_territory
	if hunters:
		_hunters_panel()
	else:
		_label("오늘 밤 어디로, 누구와 갈지 정하자.", 14, Color(1, 1, 1, 0.7))

	var deploys: Array[Dictionary] = _run.deploy_options()
	if deploys.size() > 1:  # 출전 위치 (C-053 ⑤): 성 또는 장악한 초소. 돌아올 때도 거기 (성은 순간 이동 +30분)
		_label("출전 위치", 18, Color.WHITE)
		var flow := HFlowContainer.new()
		flow.name = "Deploy"
		for d in deploys:
			var button := Button.new()
			button.name = "Deploy_" + String(d.id)
			button.toggle_mode = true
			button.button_pressed = String(d.id) == _run.deploy_site
			button.text = String(d.name)
			button.tooltip_text = "여기서 밤을 시작하고 여기로 돌아옴" + ("" if d.id == "castle" else " (돌아오면 성으로 순간 이동 +30분)")
			button.custom_minimum_size = Vector2(150, 36)
			button.pressed.connect(func() -> void:
				_run.set_deploy(String(d.id))
				_refresh())
			flow.add_child(button)
		_box.add_child(flow)
	if _run.dwarf_rage > 0 or not _run.siege.is_empty():
		_label("드워프의 분노 %d%s" % [_run.dwarf_rage, " · %d일 밤 초소 포위 예고" % int(_run.siege.day) if not _run.siege.is_empty() else ""], 13, Color(1.0, 0.6, 0.4))

	var party: Array[UnitData] = _party()
	_label("파티 %d / 5칸" % party.size(), 18, Color.WHITE)
	var tired: PackedStringArray = []
	for unit_id: String in _run.recruited:
		if _run.too_tired(unit_id):
			tired.append(load("res://data/units/%s.tres" % unit_id).display_name)
	if not tired.is_empty():  # 피로 80↑ (C-052)
		_label("쓰러지기 직전이라 오늘 밤 못 나감: %s (숙소에서 쉬면 하루 −60)" % ", ".join(tired), 13, Color(1.0, 0.55, 0.45))
	for unit in party:
		var level: int = _run.levels.get(unit.id, 1)
		var data: UnitData = unit.at_level(level)
		var text: String = "%s Lv%d · HP %d · 공격 %d · 방어 %d" % [unit.display_name, level, data.max_hp, data.attack, data.defense]
		if not unit.is_lord:
			text += " · 피로 %d" % _run.fatigue.get(unit.id, 0)
			var fatigue: int = _run.fatigue.get(unit.id, 0)
			var stage: int = _run._territory_rules().fatigue_stage(fatigue)
			if stage >= 1:
				text += "  (%s — 공격 −%d%%)" % [["", "지침", "녹초"][mini(stage, 2)], roundi(_run._territory_rules().fatigue_attack_cut[mini(stage, 2)] * 100)]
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
			if MAP_ABILITIES.has(unit.id):
				_label("    지도 능력: " + String(MAP_ABILITIES[unit.id]), 12, Color(0.7, 0.85, 1.0))
			_stance_button(unit.id)
		_trinket_button(unit.id)
	_lord_skills_panel()
	_edict_panel()
	_label("HP는 출발할 때 가득 찹니다. 출정하면 동료 피로 +%d." % _run._territory_rules().fatigue_departure, 12, Color(1, 1, 1, 0.55))
	if _run.territory != null:
		var cost: int = _run.meal_cost()
		var hungry: bool = _run.territory.blood < _run.territory.lord_meal()
		if _run.meal_night == _night_day():  # 18:00에 이미 먹음 (C-068)
			_label("영주 식사: 18:00에 마심%s" % (" — 굶주림: 이 밤 최대 HP −%d%%" % _run.meal_penalty if _run.meal_penalty > 0 else ""), 13, Color(1.0, 0.55, 0.55) if _run.meal_penalty > 0 else Color(1, 1, 1, 0.8))
		else:
			_label("영주 식사 (18:00): 피 %d (가진 피 %d)%s%s" % [cost, _run.territory.blood,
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
	if hunters:  # 교단의 진격: [성을 지킨다] / [사냥을 나간다] (쉬기 없음)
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
	go.name = "Depart"
	go.text = "%d일 밤 출발 ▶ (자동 저장)" % _night_day()
	go.custom_minimum_size = Vector2(240, 48)
	go.disabled = _region == ""
	go.pressed.connect(_depart)
	buttons.add_child(go)
	if _from_territory:
		var close := Button.new()
		close.name = "Close"
		close.text = "닫기"
		close.tooltip_text = "영지로 돌아감 (시각 그대로). 성문을 다시 누르면 출발"
		close.custom_minimum_size = Vector2(160, 48)
		close.pressed.connect(_close)
		buttons.add_child(close)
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


## 칙령 바꾸기 (cards.md 2장, C-055): 해 질 녘 · 새벽에만. 장착 칸 ↔ 서랍, 자리 (거울 칙령은 왼쪽 칸을 복사), 포고 쓰기, 서랍 넓히기
func _edict_panel() -> void:
	_label("칙령 %d / %d칸 · 서랍 %d / %d" % [_run.edicts.size(), _run.edict_slots(), _run.edict_set.drawer.size(), _run.drawer_slots()], 16, Color(1.0, 0.85, 0.5))
	if _swap_pick != "":
		_label("「%s」와 바꿀 장착 칙령을 누르세요." % _edict_name(_swap_pick), 13, Color(1.0, 0.85, 0.5))
	var slots := HFlowContainer.new()
	slots.name = "EdictSlots"
	for i in _run.edicts.size():
		var card_id: String = _run.edicts[i]
		var row := HBoxContainer.new()
		var main := Button.new()
		main.name = "Edict_" + card_id
		main.focus_mode = Control.FOCUS_NONE
		main.text = "%d. %s" % [i + 1, _edict_name(card_id)]
		var card: CardData = RunState.load_edict(card_id)
		main.tooltip_text = "%s %s
%s" % [card.when_icon(), card.tag_text(), card.effect_text] if card != null else ""
		main.custom_minimum_size = Vector2(150, 32)
		if _swap_pick != "":
			main.pressed.connect(func() -> void:
				_run.equip_edict(_swap_pick, card_id)
				_swap_pick = ""
				_refresh())
		else:
			main.disabled = _run.edict_set.drawer.size() >= _run.drawer_slots()
			main.tooltip_text += "
(누르면 서랍으로)"
			main.pressed.connect(func() -> void:
				_run.unequip_edict(card_id)
				_refresh())
		row.add_child(main)
		for step: int in [-1, 1]:
			var move := Button.new()
			move.text = "◀" if step < 0 else "▶"
			move.focus_mode = Control.FOCUS_NONE
			move.disabled = i + step < 0 or i + step >= _run.edicts.size()
			move.pressed.connect(func() -> void:
				_run.move_edict(card_id, step)
				_refresh())
			row.add_child(move)
		slots.add_child(row)
	_box.add_child(slots)
	var drawer := HFlowContainer.new()
	drawer.name = "EdictDrawer"
	for entry: String in _run.edict_set.drawer:
		var button := Button.new()
		button.focus_mode = Control.FOCUS_NONE
		button.custom_minimum_size = Vector2(150, 32)
		if EdictSet.is_decree(entry):
			var decree_id: String = entry.trim_prefix(EdictSet.DECREE_PREFIX)
			var decree: Dictionary = _run.plan.decrees.get(decree_id, {})
			button.name = "Decree_" + decree_id
			button.text = "📢 %s 쓰기" % decree.get("name", decree_id)
			button.tooltip_text = String(decree.get("text", ""))
			button.pressed.connect(func() -> void:
				var said: String = _run.use_decree(decree_id)
				if said != "" and _run.territory != null:
					_run.territory.castle.lines.append(said)
				_refresh())
		else:
			button.name = "Drawer_" + entry
			button.text = "📜 %s 장착" % _edict_name(entry)
			var card: CardData = RunState.load_edict(entry)
			button.tooltip_text = card.effect_text if card != null else ""
			button.toggle_mode = true
			button.button_pressed = _swap_pick == entry
			button.pressed.connect(func() -> void:
				if _run.edicts.size() < _run.edict_slots():
					_run.equip_edict(entry)
					_swap_pick = ""
				else:
					_swap_pick = "" if _swap_pick == entry else entry
				_refresh())
		drawer.add_child(button)
	var cost: int = _run.drawer_slot_cost()
	if cost > 0:
		var buy := Button.new()
		buy.name = "DrawerBuy"
		buy.focus_mode = Control.FOCUS_NONE
		var have: int = _run.territory.blood if _run.territory != null else _run.blood
		buy.text = "서재: 서랍 넓히기 (피 %d)" % cost
		buy.tooltip_text = "서랍 %d → %d칸 (가진 피 %d)" % [_run.drawer_slots(), _run.drawer_slots() + 1, have]
		buy.disabled = have < cost
		buy.pressed.connect(func() -> void:
			_run.buy_drawer_slot()
			_refresh())
		drawer.add_child(buy)
	_box.add_child(drawer)
	if _run.decree_night_minutes > 0:
		_label("야간 행군령: 오늘 밤 +%d분" % _run.decree_night_minutes, 13, Color(0.7, 0.85, 1.0))


func _edict_name(card_id: String) -> String:
	var card: CardData = RunState.load_edict(card_id)
	return (card.display_name if card != null else card_id) + (" +" if _run.edict_set.is_plus(card_id) else "")


## 장신구 끼우기 (C-056): 누를 때마다 가진 장신구를 차례로 (없음 → 하나씩)
func _trinket_button(unit_id: String) -> void:
	var owned: Array = _run.gear.filter(func(g: Dictionary) -> bool: return RunState.gear_data(g).slot == EquipmentData.Slot.ACCESSORY)
	if owned.is_empty():
		return
	var button := Button.new()
	button.name = "Trinket_" + unit_id
	button.focus_mode = Control.FOCUS_NONE
	button.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	var current: Dictionary = _run.equipped_gear(unit_id, "accessory")
	button.text = "    장신구: %s ▸" % (_run.gear_name(current) if not current.is_empty() else "없음")
	if not current.is_empty():
		button.tooltip_text = String(RunState.TRINKET_TEXT.get(RunState.gear_data(current).option, ""))
	button.pressed.connect(func() -> void:
		var at: int = owned.find(current)
		var next: int = at + 1
		while next < owned.size() and _run.equip_block_reason(unit_id, owned[next]) != "":
			next += 1
		if next >= owned.size():
			_run.unequip(unit_id, "accessory")
		else:
			_run.equip(unit_id, int(owned[next].uid))
		_refresh())
	_box.add_child(button)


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
