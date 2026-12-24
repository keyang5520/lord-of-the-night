extends Control
## 출발 준비 (screens.md ①, C-068). 영지 갈림길 확인 창의 「출발 준비 ›」로 열림: 출전 위치 (성 · 장악한 초소, C-053) · 파티 (영주 메뉴 「파티」 창과 같은 부품, C-168) · 동료 지도 능력 · 소지품 · 성채 보너스
## → [출발] (하루를 닫고 자동 저장 → 밤 지도) 또는 [닫기] (영지 그대로 돌아감). 교단의 진격은 18:00에 저절로 뜸 ([성을 지킨다] / [사냥을 나간다]).
## 영주 스킬 장착 (C-047) · 칙령 바꾸기 (장착 ↔ 서랍 · 자리 · 포고 쓰기 · 서랍 넓히기, C-055). 준비물 고르기 · 직접 막기는 뒤 단계 (M2).

const MENU_SCENE: String = "res://scenes/ui/title.tscn"
## 동료 지도 능력 (C-053, 출전 고르는 화면의 동료 카드에만): 파티에 있으면 늘 켜짐
const MAP_ABILITIES: Dictionary = {"hunter": "멀리 보기 — 핀의 적 구성이 보임", "blacksmith": "길 뚫기 — 바위로 막힌 길을 엶",
	"cook": "자물쇠 — 보물 금고까지 (2배)", "tax_officer": "뇌물 — 금화 30으로 경비 통과 (호송대 · 상단 · 창고)",
	"wolf_child": "늑대 길 — 늑대 · 짐승 위험 −1", "alchemist": "야영 — 파티 HP 25%, +1시간 (밤에 1번)"}

var _run: RunState
var _region: String = ""
var _box: VBoxContainer
## 교단의 진격 준비 (C-057): barrier · donation · hide · trap · call_all → 고름
var _prep: Dictionary = {}
## 칙령 제단 상태 {"pick": 고른 카드, "from": "altar" · "drawer"} (EdictPanel, C-113)
var _edict_state: Dictionary = {}
## 영지 갈림길에서 열었나 (아직 영지를 안 떠남: 날은 다음 밤, [닫기] 있음)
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
	_label("세바스: 오늘 밤, 갈림길 너머에 횃불이 보입니다.%s" % (" (%s%s)" % [_run.counter_text(), "" if _run.vanguard_tonight() else " — 반격 방어전"] if _run.counter_tonight() else " (교단의 진격 — 못 막으면 끝입니다)"), 16, Color(1.0, 0.45, 0.4))
	var vanguard: bool = _run.counter_tonight() and _run.vanguard_tonight()
	_label(("남작의 선발대: 사냥 대신 영주 집 앞에서 두 웨이브를 막습니다. 적 둘이 문에 닿으면 집니다. 져도 이야기는 이어지지만 마을이 상하고 10일 장이 안 섭니다. " if vanguard else "교단의 진격: 사냥 대신 영주 집 앞에서 3웨이브를 막습니다. ") + "동료 HP 가득으로 시작 · 웨이브 사이 쉬지 않음 · 도망 없음. 영주가 쓰러져도 게임 오버는 아님 (관으로 피함).", 13, Color(1, 1, 1, 0.8))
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
		if _night_day() == 1 and _run.territory != null:  # C-136: 1일 해 질 녘, 개간 신청 접수
			_label("한스: 「접수됐답니다. 7일에 온대요.」", 14, Color(0.85, 0.8, 0.65))

	var deploys: Array[Dictionary] = _run.deploy_options()
	if deploys.size() > 1:  # 출전 위치 (C-117): 성 또는 열린 포탈 거점 (이동 0분 · 전투 없음)
		_label("출전 위치", 18, Color.WHITE)
		var flow := HFlowContainer.new()
		flow.name = "Deploy"
		for d in deploys:
			var button := Button.new()
			button.name = "Deploy_" + String(d.id)
			button.toggle_mode = true
			button.button_pressed = String(d.id) == _run.deploy_site
			button.text = String(d.name)
			button.tooltip_text = "여기서 밤을 시작" + ("" if d.id == "castle" else " (포탈 거점 — 가는 데 시간 · 전투 없음)")
			button.custom_minimum_size = Vector2(150, 36)
			button.pressed.connect(func() -> void:
				_run.set_deploy(String(d.id))
				_refresh())
			flow.add_child(button)
		_box.add_child(flow)
	if _run.rage_text() != "":
		_label(_run.rage_text(), 13, Color(1.0, 0.6, 0.4))
	_label("드워프 호감 %d (60 · 100이면 드워프 장인이 옴)" % _run.dwarf_favor, 13, Color(0.75, 0.85, 1.0))  # C-099

	var party: Array[UnitData] = _party()
	_label("파티", 18, Color.WHITE)
	if not hunters:  # 밤 파티 고르기 (C-168): 영주 메뉴 「파티」 창과 같은 부품. 교단의 진격 밤은 그대로 (동료 모두 부르기)
		var picker := PartyPicker.new().setup(_run)
		picker.changed.connect(_refresh.call_deferred)
		_box.add_child(picker)
	for unit in party:  # 고른 사람마다: 배고픔 · 지도 능력 · 성향 · 장신구
		var text: String = unit.display_name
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
			if MAP_ABILITIES.has(unit.id) and NightMapLogic.abilities_on():  # 지도 능력을 꺼 둔 동안 (C-205)은 줄이 안 보임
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
			_label("영주 식사: 18:00에 마심%s" % (" — 굶주림: 이 밤 최대 HP −%d%%" % _run.meal_penalty if _run.meal_penalty > 0 else " — 푹 잤습니다: 이 밤 최대 HP +%d%%" % -_run.meal_penalty if _run.meal_penalty < 0 else ""), 13, Color(1.0, 0.55, 0.55) if _run.meal_penalty > 0 else Color(1, 1, 1, 0.8))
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

	if _run.uses_carry():  # 지닌 피 챙기기 (C-203 2-3): 창고 피에서 0 ~ 10. 출발할 때 빠지고, 귀환하면 남은 것은 돌아옴
		_carry_row()
	var buttons := HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 16)
	if hunters:  # 교단의 진격: [성을 지킨다] / [사냥을 나간다] (쉬기 없음)
		var defend := Button.new()
		defend.name = "Defend"
		defend.text = "성을 지킨다 ▶ (영주 집 앞 %d웨이브)" % _run.defense_wave_count()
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
		close.tooltip_text = "영지로 돌아감 (시각 그대로). 갈림길을 다시 누르면 출발"
		close.custom_minimum_size = Vector2(160, 48)
		close.pressed.connect(_close)
		buttons.add_child(close)
	_box.add_child(buttons)


## 영주 스킬 장착 (skill-cards.md 5장): 아는 스킬 중 4개 (각성 ② +1). 누르면 켜고 끔
## 지닌 피 고르기 줄: [−] n / 상한 [+] · 창고 피. 기본값 = 지난 밤에 고른 수 (창고가 모자라면 있는 만큼)
func _carry_row() -> void:
	var cap: int = _run.carry_cap()
	var max_blood: int = DarkBattleLogic.load_rules().blood_max
	var pick: int = mini(_run.carry_pick, cap)
	_label("지닌 피 챙기기 — 전투에서 영주 스킬에 써요. 어둠 속에서 낚아채면 차고, 귀환하면 남은 것은 창고로 (쫓겨 돌아오면 잃음)", 14, Color(1.0, 0.75, 0.75))
	var row := HBoxContainer.new()
	row.name = "CarryRow"
	if not (_run.opening != null and _run.opening.active() and not _run.field_flags.has("slain:" + OpeningQuest.FANG_SITE)):
		(func() -> void: GameState.first("first_carry", "CarryRow")).call_deferred()  # 지닌 피 챙기기를 처음 봄 (서장 밤 뒤, C-203 6-1)
	row.add_theme_constant_override("separation", 8)
	var less := Button.new()
	less.name = "CarryLess"
	less.text = "−"
	less.custom_minimum_size = Vector2(40, 32)
	less.focus_mode = Control.FOCUS_NONE
	less.disabled = pick <= 0
	less.pressed.connect(func() -> void:
		_run.set_carry_pick(pick - 1)
		_refresh())
	row.add_child(less)
	var count := Label.new()
	count.name = "CarryCount"
	count.text = "%d / %d" % [pick, max_blood]
	count.custom_minimum_size = Vector2(70, 0)
	count.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	count.add_theme_font_size_override("font_size", 18)
	row.add_child(count)
	var more := Button.new()
	more.name = "CarryMore"
	more.text = "+"
	more.custom_minimum_size = Vector2(40, 32)
	more.focus_mode = Control.FOCUS_NONE
	more.disabled = pick >= cap
	more.pressed.connect(func() -> void:
		_run.set_carry_pick(pick + 1)
		_refresh())
	row.add_child(more)
	var stored := Label.new()
	stored.text = "창고 피 %d (식사 뒤 남은 것에서 빠짐)" % (_run.territory.blood if _run.territory != null else _run.blood)
	stored.add_theme_color_override("font_color", Color(1, 1, 1, 0.6))
	row.add_child(stored)
	_box.add_child(row)


func _lord_skills_panel() -> void:
	var known: Array[SkillData] = _run.lord_known()
	var equipped: Array[String] = _run.lord_equipped()
	if _run.lord_back_open():  # 영주 자리 (C-125): 레벨 6부터 앞줄 · 뒷줄
		_label("영주 자리", 16, Color(1.0, 0.75, 0.75))
		var rows := HBoxContainer.new()
		rows.name = "LordRow"
		for entry: Array in [["front", "앞줄 (근접 카드 · 기본 공격)"], ["back", "뒷줄 (핏방울 · 근접 카드 잠김)"]]:
			var b := Button.new()
			b.name = "LordRow_" + String(entry[0])
			b.toggle_mode = true
			b.button_pressed = _run.lord_row == entry[0]
			b.focus_mode = Control.FOCUS_NONE
			b.text = String(entry[1])
			b.tooltip_text = "뒷줄이면 기본 공격이 핏방울 (원거리 0.8 어둠)이 되고 근접 카드는 못 씀. 앞줄 아군이 다 쓰러지면 앞으로 나섬" if entry[0] == "back" else "앞줄 가운데: 근접 카드 · 기본 공격"
			b.custom_minimum_size = Vector2(220, 32)
			var row_id: String = entry[0]
			b.pressed.connect(func() -> void:
				_run.lord_row = row_id
				_refresh())
			rows.add_child(b)
		_box.add_child(rows)
	var memories: Array[Dictionary] = _run.memory_options()  # 피의 기억 (C-126): 마신 적의 기억 1장을 들고 나감 (5번 키, 한 전투에 한 번)
	if not memories.is_empty():
		_label("피의 기억 (전투마다 한 번 · 5번 키)", 16, Color(1.0, 0.75, 0.75))
		var mem_row := HFlowContainer.new()
		mem_row.name = "MemoryPick"
		for entry: Dictionary in [{"id": "", "name": "", "card": "들고 나가지 않음"}] + memories:
			var mb := Button.new()
			mb.name = "Memory_" + (String(entry.id) if String(entry.id) != "" else "none")
			mb.toggle_mode = true
			mb.button_pressed = _run.memory_pick == String(entry.id)
			mb.focus_mode = Control.FOCUS_NONE
			mb.text = String(entry.card) if String(entry.id) == "" else "%s (%s)" % [String(entry.card), String(entry.name)]
			var mem_id: String = String(entry.id)
			mb.pressed.connect(func() -> void:
				_run.set_memory_pick(mem_id)
				_refresh())
			mem_row.add_child(mb)
		_box.add_child(mem_row)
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
		button.text = ("● " if on else "○ ") + skill.display_name + (" · " + skill.cost_label() if skill.cost_label() != "" else "") + (" · 근접" if skill.usable_row == BattleTypes.Row.FRONT else "")
		button.tooltip_text = skill.description
		button.disabled = not on and equipped.size() >= _run.lord_equip_slots()
		button.custom_minimum_size = Vector2(150, 32)
		button.pressed.connect(func() -> void:
			_run.set_lord_equip(skill.id, not on)
			_refresh())
		flow.add_child(button)
	_box.add_child(flow)


## 칙령 바꾸기 (cards.md 2장, C-055): 낮 영주 메뉴 「칙령」 창과 같은 모양 (EdictPanel, C-092)
func _edict_panel() -> void:
	EdictPanel.build(_box, _run, _edict_state, _refresh)


func _edict_name(card_id: String) -> String:
	return EdictPanel.edict_name(_run, card_id)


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


## 동료 전투 성향 (battle.md 4-2): 누를 때마다 공격 → 균형 → 보호 → 끊기 (C-156). 전투 중에도 동료 칸 오른쪽 클릭으로 바꿀 수 있다
func _stance_button(unit_id: String) -> void:
	var button := Button.new()
	button.focus_mode = Control.FOCUS_NONE
	button.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	button.tooltip_text = "공격: HP가 가장 적은 적 · 피해 스킬 먼저\n균형: 영주를 노리는 적 → 앞줄\n보호: 영주를 치려는 적 · 수호·회복 먼저 · HP 40% 이하면 방어\n끊기: 예고 바 · 도망 바를 띄운 적 먼저 · 기절 · 늦추기 스킬은 그때만"
	var refresh: Callable = func() -> void:
		button.text = "    성향: %s ▸" % BattleTypes.STANCE_NAMES[_run.stance_of(unit_id)]
	refresh.call()
	button.pressed.connect(func() -> void:
		_run.set_stance(unit_id, ((_run.stance_of(unit_id) + 1) % BattleTypes.Stance.size()) as BattleTypes.Stance)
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
