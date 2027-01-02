extends Control
## 출발 준비 (screens.md ①, C-068). 영지 갈림길 확인 창의 「출발 준비 ›」로 열림: 출전 위치 (성 · 장악한 초소, C-053) · 파티 (영주 메뉴 「파티」 창과 같은 부품, C-168) · 동료 지도 능력 · 소지품 · 성채 보너스
## → [출발] (하루를 닫고 자동 저장 → 밤 지도) 또는 [닫기] (영지 그대로 돌아감). 교단의 진격은 18:00에 저절로 뜸 ([성을 지킨다] / [사냥을 나간다]).
## 영주 스킬 장착 (C-047) · 칙령 바꾸기 (장착 ↔ 서랍 · 자리 · 포고 쓰기 · 서랍 넓히기, C-055). 준비물 고르기 · 직접 막기는 뒤 단계 (M2).
## 자리: 위 = 머리 띠 (몇 일 밤 · 알릴 것 · 탭 둘) / 가운데 = [파티 · 스킬] 왼쪽 파티 + 오른쪽 스킬 · 오늘 밤, 또는 [칙령 제단] / 아래 = 지닌 피와 [출발] (늘 보임)

const MENU_SCENE: String = "res://scenes/ui/title.tscn"

var _run: RunState
var _region: String = ""
## 지금 채우는 칸 (_label이 여기에 씀)
var _box: VBoxContainer
var _head: HBoxContainer
var _left: VBoxContainer
var _right: VBoxContainer
var _altar: VBoxContainer
var _party_page: HBoxContainer
var _altar_page: ScrollContainer
var _foot: HBoxContainer
## 보이는 탭: "party" · "edict"
var _tab: String = "party"
## 교단의 진격 준비 (C-057): barrier · donation · hide · trap · call_all → 고름
var _prep: Dictionary = {}
## 칙령 제단 상태 {"pick": 고른 카드, "from": "altar" · "drawer"} (EdictPanel, C-113)
var _edict_state: Dictionary = {}
## 영지 갈림길에서 열었나 (아직 영지를 안 떠남: 날은 다음 밤, [닫기] 있음)
var _from_territory: bool = false


func _ready() -> void:
	_run = GameStore.now.run
	if _run == null or _run.is_finished():
		get_tree().change_scene_to_file.call_deferred(MENU_SCENE)
		return
	_from_territory = GameStore.now.prep_from_territory and _run.territory != null
	GameStore.now.prep_from_territory = false
	_region = String(_run.departure_region(_night_day()).get("id", ""))  # 지난번에 고른 곳 (screens.md ⑱)
	_build_ui()
	_refresh()
	if not _run.spoils.edicts.is_empty() or not _run.spoils.edict_set.drawer.is_empty():
		GameStore.now.first("first_edict")


## 이 화면의 밤 (영지에서 열었으면 나가면 갈 밤)
func _night_day() -> int:
	return _run.next_night_day() if _from_territory else _run.current_day()


func _party() -> Array[UnitData]:
	return _run.next_party() if _from_territory else _run.tonight_party()


## 출발: (영지에서 열었으면 하루를 닫고) 자동 저장 → 필드 (지역은 여기서 정했으니 필드에서 다시 묻지 않음)
func _depart() -> void:
	if _from_territory:
		_run.region = _region
		if EveningFlow.first_night_due(_run):  # 처음 나가는 밤: 영지 지도 위 연출부터
			GameStore.now.depart_on_arrival = true
			get_tree().change_scene_to_file(GameStore.TERRITORY_SCENE)
			return
		_run.leave_by_gate()
		if _run.is_finished():
			get_tree().change_scene_to_file(MENU_SCENE)
			return
	GameStore.now.depart_to_field(_region)


## [닫기]: 영지로 그대로 돌아감 (시각 · 축제 그대로)
func _close() -> void:
	_run.region = _region
	get_tree().change_scene_to_file(GameStore.TERRITORY_SCENE)


## 교단의 진격 (C-057): 세바스 한 줄 · 방어선 시설 · 준비 5개 (여러 개 가능)
func _hunters_panel() -> void:
	var r: TerritoryRules = _run.territory_rules()
	_label("세바스: 오늘 밤, 갈림길 너머에 횃불이 보입니다.%s" % (" (%s%s)" % [_run.defense.counter_text(), "" if _run.defense.vanguard_tonight() or bool(_run.defense.counter.get("reveal", false)) else " — 반격 방어전"] if _run.defense.counter_tonight() else " (교단의 진격 — 못 막으면 끝입니다)"), 16, Color(1.0, 0.45, 0.4))
	var vanguard: bool = _run.defense.counter_tonight() and _run.defense.vanguard_tonight()
	_label(("남작의 선발대: 사냥 대신 영주 집 앞에서 두 웨이브를 막습니다. 적 둘이 문에 닿거나 영주가 쓰러지면 집니다. 못 막으면 끝입니다. " if vanguard else "이졸데의 기사단: 사냥 대신 영주 집 앞에서 세 웨이브를 막습니다. 져도 이야기는 이어지지만 마을이 상하고 떠나는 사람이 늘어납니다. 둘째 웨이브부터 불빛 속에서 손을 쓰면 본 적이 횃불을 던집니다. " if bool(_run.defense.counter.get("reveal", false)) else "교단의 진격: 사냥 대신 영주 집 앞에서 3웨이브를 막습니다. ") + "동료 HP 가득으로 시작 · 웨이브 사이 쉬지 않음 · 도망 없음." + ("" if vanguard else " 영주가 쓰러져도 게임 오버는 아님 (관으로 피함)."), 13, Color(1, 1, 1, 0.8))
	var options: Array = [["barrier", "피의 결계 (피 %d): 1웨이브 적 1명 줄임" % r.hunters_barrier_blood],
		["donation", "교회 뒷돈 (금화 %d): 2웨이브 사제가 안 옴" % r.hunters_donation_gold],
		["hide", "영지민을 숨긴다: 다음 날 모두 일 쉼 · 지면 떠나는 영지민 절반"],
		["trap", String(Act2Plan.REVEAL.deny_trap) if _run.defense.free_trap() else "함정 (판자 %d · 강철 %d): 웨이브마다 덫 2개" % [r.hunters_trap_plank, r.hunters_trap_iron]],
		["call_all", "동료 모두 부르기: 감독을 멈추고 예비 칸으로 (앞에서 쓰러지면 2초 뒤 교대)"]]
	if vanguard:  # 지면 끝이라 다음 날 숨길 사람이 없음
		options = options.filter(func(o: Array) -> bool: return o[0] != "hide")
	_label(_run.defense.defense_summary(), 13, Color(1.0, 0.85, 0.55))
	for option: Array in options:
		var key: String = option[0]
		var check := CheckBox.new()
		check.name = "Prep_" + key
		var block: String = _run.defense.hunters_prep_block(key)
		check.text = String(option[1]) + ("  (%s)" % block if block != "" else "")
		check.disabled = block != ""
		check.add_theme_font_size_override("font_size", 14)
		check.button_pressed = bool(_prep.get(key, false)) and block == ""
		check.toggled.connect(func(on: bool) -> void: _prep[key] = on)
		_box.add_child(check)


## [성을 지킨다]: 준비 비용 → 자동 저장 → 1웨이브 전투
func _defend() -> void:
	_run.defense.start_hunters(_prep)
	GameStore.now.field_encounter = _run.defense.hunters_encounter()
	GameStore.now.hunters_battle = true
	GameStore.now.field_region_chosen = false
	GameStore.now.save_run()
	get_tree().change_scene_to_file(GameStore.BATTLE_SCENE)


## 개간 신청 접수 소식 (C-136): 편지를 보낸 날 해 질 녘. 새 이야기는 3일 대장간 뒤에 보냄
func _letter_answered() -> bool:
	if _run.territory == null:
		return false
	return _night_day() == OpeningFlow.LEDGER_DAY and _run.territory.audit.ledger_told


func _refresh() -> void:
	for area: Container in [_head, _left, _right, _altar, _foot]:
		for child in area.get_children():
			area.remove_child(child)
			child.queue_free()
	var hunters: bool = _run.defense.hunters_due() and not _from_territory
	_build_head(hunters)
	_party_page.visible = _tab == "party"
	_altar_page.visible = _tab == "edict"
	if hunters:
		_box = _section(_left, "성을 지킬 준비")
		_hunters_panel()
	if not (hunters and _run.in_act2()):  # 2막의 성 앞 방어전: 나갈 곳이 없음
		_deploy_rows()
	if not hunters:  # 밤 파티 고르기 (C-168): 영주 메뉴 「파티」 창과 같은 부품. 교단의 진격 밤은 그대로 (동료 모두 부르기)
		_box = _section(_left, "")
		var picker := PartyPicker.new().setup(_run)
		picker.changed.connect(_refresh.call_deferred)
		_box.add_child(picker)
	_party_rows(_party())
	_lord_skills_panel()
	_tonight_panel()
	EdictPanel.build(_altar, _run, _edict_state, _refresh, false)  # 칙령 바꾸기 (cards.md 2장, C-055): 낮 영주 메뉴 「칙령」 창과 같은 모양 (C-092)
	_build_foot(hunters)


## 머리 띠: 왼쪽 = 몇 일 밤 + 알릴 것 한 줄, 오른쪽 = 탭 둘
func _build_head(hunters: bool) -> void:
	var words := VBoxContainer.new()
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.add_theme_constant_override("separation", 0)
	_head.add_child(words)
	_box = words
	_label("%d일 밤 · 출발 준비" % _night_day(), 22, MoonTheme.SILVER_HI)
	var news: PackedStringArray = []
	if not hunters and _letter_answered():
		var hans: bool = _run.territory.book.people.any(func(p: Dictionary) -> bool: return String(p.get("name", "")) == "한스")
		news.append(_run.rescue_log.story_text("한스: 「접수됐답니다. 7일에 온대요.」" if hans else "세바스: 「접수하고 왔습니다. 7일에 온답니다.」"))
	if _run.threat_text() != "":
		news.append(_run.threat_text())
	_label(" · ".join(news) if not news.is_empty() else ("준비를 고르고 [성을 지킨다]를 누르세요" if hunters and _run.defense.vanguard_tonight() else "준비를 고르고, 성을 지킬지 사냥을 나갈지 정하세요" if hunters else "데려갈 동료와 쓸 스킬을 고르고 [출발]을 누르세요"), 13, MoonTheme.BLOOD_HI if _run.threat_text() != "" else MoonTheme.INK2)
	for entry: Array in [["party", "파티 · 스킬"], ["edict", "칙령 제단 %d / %d" % [_run.spoils.edict_set.worn.size(), _run.spoils.edict_slots()]]]:
		var tab := Button.new()
		tab.name = "DuskTab_" + String(entry[0])
		tab.text = entry[1]
		tab.toggle_mode = true
		tab.button_pressed = _tab == entry[0]
		tab.focus_mode = Control.FOCUS_NONE
		tab.custom_minimum_size = Vector2(150, 38)
		tab.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var id: String = entry[0]
		tab.pressed.connect(func() -> void:
			_tab = id
			_refresh())
		_head.add_child(tab)


## 「오늘 밤」: 식사 · 체력 · 보너스 · 소지품 (고를 것은 없고 알고만 가는 것)
func _tonight_panel() -> void:
	_box = _section(_right, "오늘 밤")
	if _run.territory != null:
		var hungry: bool = _run.territory.blood < _run.territory.lord_meal()
		if _run.meal_night == _night_day():  # 18:00에 이미 먹음 (C-068)
			_fact("영주 식사", "굶주림: 최대 HP −%d%%" % _run.meal_penalty if _run.meal_penalty > 0 else ("푹 잤음: 최대 HP +%d%%" % -_run.meal_penalty if _run.meal_penalty < 0 else "마셨음"), _run.meal_penalty > 0)
		else:
			_fact("영주 식사", "18:00에 피 %d (지금 %d)" % [_run.meal_cost(), _run.territory.blood] + ("\n굶습니다: 최대 HP −%d%%" % _run.territory.next_hunger_pct() if hungry else "")
				+ ("\n혈족 의식: 최대 HP −%d%%" % _run.pending_hp_penalty if _run.pending_hp_penalty > 0 else ""), hungry)
	var tired: int = _run.territory_rules().fatigue_departure
	_fact("체력", "모두 가득 채워 출발" + (" · 동료 피로 +%d" % tired if tired > 0 else ""))
	var bonuses: Array[String] = _run.night_bonuses()
	if not bonuses.is_empty():
		_fact("성채 보너스", "\n".join(bonuses.map(func(id: String) -> String: return TerritoryLogic.BONUS_TEXT.get(id, id))))
	var items: PackedStringArray = []
	for item_id: String in _run.inventory:
		if _run.inventory[item_id] > 0:
			var path: String = "res://data/items/%s.tres" % item_id
			items.append("%s %d" % [(load(path) as ItemData).display_name if ResourceLoader.exists(path) else item_id, _run.inventory[item_id]])
	_fact("소지품", ", ".join(items) if not items.is_empty() else "없음")
	_fact("드워프 호감", "%d (100이고 「무너진 갱도」를 끝내면 갱도장이 옴)" % _run.dwarf_favor)  # C-099


## 아래 띠: 왼쪽 = 지닌 피, 오른쪽 = 단추. 굴려도 늘 보임
func _build_foot(hunters: bool) -> void:
	_carry_row()  # 지닌 피 챙기기 (C-203 2-3): 창고 피에서 0 ~ 10. 출발할 때 빠지고, 귀환하면 남은 것은 돌아옴
	var gap := Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_foot.add_child(gap)
	if hunters and _run.defense.counter_tonight() and _run.defense.vanguard_tonight():  # 선발대: 지키는 것뿐
		_foot.add_child(_go_button("Defend", "성을 지킨다 ▶ (%d웨이브)" % _run.defense.defense_wave_count(), _defend))
		return
	if hunters:  # 교단의 진격: [성을 지킨다] / [사냥을 나간다] (쉬기 없음)
		var away := Button.new()
		away.name = "HuntAnyway"
		away.text = "사냥을 나간다 (영지 무방비)"
		away.tooltip_text = "사냥은 평소대로. 귀환하면 하나도 못 막은 결과: 건물 3채까지 부서짐 (방어 시설 먼저) · 영지민이 떠남 · %s · 다음 밤 영주 최대 HP −%d%%%s" % [FearText.gauge(-_run.territory_rules().hunters_scale[0]), _run.territory_rules().hunters_zero_lord_hp_pct, "" if _run.defense.counter_tonight() else " · 교단의 진격이라 이 영지의 이야기가 끝납니다"]
		away.custom_minimum_size = Vector2(230, 44)
		away.disabled = _region == ""
		away.visible = not bool(_run.defense.counter.get("reveal", false))  # 2막 공개의 밤은 사냥이 없음
		away.pressed.connect(func() -> void:
			_run.defense.skip_hunters()
			_depart())
		_foot.add_child(away)
		_foot.add_child(_go_button("Defend", "성을 지킨다 ▶ (%d웨이브)" % _run.defense.defense_wave_count(), _defend))
		return
	if _from_territory:
		var close := Button.new()
		close.name = "Close"
		close.text = "영지로 돌아가기"
		close.tooltip_text = "시각은 그대로. 갈림길을 다시 누르면 출발"
		close.custom_minimum_size = Vector2(160, 44)
		close.pressed.connect(_close)
		_foot.add_child(close)
	var go: Button = _go_button("Depart", "출발 ▶", _depart)
	go.tooltip_text = "자동 저장하고 밤 지도로 나감"
	go.disabled = _region == ""
	_foot.add_child(go)


## 이 화면에서 가장 큰 단추 하나 (핏빛)
func _go_button(id: String, text: String, act: Callable) -> Button:
	var b := Button.new()
	b.name = id
	b.text = text
	b.custom_minimum_size = Vector2(230, 44)
	b.add_theme_font_size_override("font_size", 18)
	b.add_theme_stylebox_override("normal", MoonTheme.box(Color("6b1c33"), MoonTheme.BLOOD, 2, 7.0))
	b.add_theme_stylebox_override("hover", MoonTheme.box(Color("8a2040"), MoonTheme.BLOOD_HI, 2, 7.0))
	b.add_theme_stylebox_override("pressed", MoonTheme.box(MoonTheme.HEAD, MoonTheme.BLOOD, 2, 7.0))
	b.pressed.connect(act)
	return b


## 묶음 상자 하나 (제목 「◆ 파티」, ""면 제목 없음). 돌려주는 것 = 안쪽 칸
func _section(parent: Container, title: String) -> VBoxContainer:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", MoonTheme.box(MoonTheme.PARCH, MoonTheme.LINE, 1, 10.0))
	parent.add_child(panel)
	var inner := VBoxContainer.new()
	inner.add_theme_constant_override("separation", 6)
	panel.add_child(inner)
	if title != "":
		inner.add_child(MoonTheme.head_label(title, 14))
	return inner


## 「소지품  포션 3」 한 줄: 왼쪽 이름 (흐림) · 오른쪽 값
func _fact(title: String, value: String, bad: bool = false) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	var name_label := Label.new()
	name_label.text = title
	name_label.custom_minimum_size = Vector2(76, 0)
	name_label.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	name_label.add_theme_font_size_override("font_size", 13)
	name_label.add_theme_color_override("font_color", MoonTheme.INK3)
	row.add_child(name_label)
	var text := Label.new()
	text.text = value
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.add_theme_font_size_override("font_size", 13)
	text.add_theme_color_override("font_color", MoonTheme.BLOOD_HI if bad else MoonTheme.INK)
	row.add_child(text)
	_box.add_child(row)


## 출전 위치 (C-117): 성 또는 열린 포탈 거점
func _deploy_rows() -> void:
	var deploys: Array[Dictionary] = _run.deploy_options()
	if deploys.size() > 1:  # 출전 위치 (C-117): 성 또는 열린 포탈 거점 (이동 0분 · 전투 없음)
		_box = _section(_left, "출전 위치")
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


## 고른 사람마다 한 줄: 배고픔 표정 · 이름 | 성향 | 장신구
func _party_rows(party: Array[UnitData]) -> void:
	_box = _section(_left, "싸우는 법 · 장신구 (누를 때마다 바뀜)")
	for unit in party:
		var row := HBoxContainer.new()
		row.name = "PartyRow_" + unit.id
		row.add_theme_constant_override("separation", 8)
		var hunger: int = -1
		if not unit.is_lord and _run.territory != null:  # 배고픔 표정 (C-015)
			hunger = _run.territory.companion_hunger_stage(unit.id)
		var face := TextureRect.new()
		face.custom_minimum_size = Vector2(20, 20)
		face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		face.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		if hunger >= 0:
			face.texture = HungerFace.face(hunger)
		row.add_child(face)
		var who := Label.new()
		who.text = unit.display_name + (" · " + TerritoryLogic.HUNGER_NAMES[hunger] if hunger > 0 else "")
		who.custom_minimum_size = Vector2(130, 0)
		who.add_theme_font_size_override("font_size", 14)
		if hunger > 0:
			who.add_theme_color_override("font_color", MoonTheme.BLOOD_HI)
		row.add_child(who)
		if unit.is_lord:
			var own := Label.new()
			own.text = "직접 싸움"
			own.custom_minimum_size = Vector2(130, 0)
			own.add_theme_font_size_override("font_size", 13)
			own.add_theme_color_override("font_color", MoonTheme.INK3)
			row.add_child(own)
		else:
			_stance_button(unit.id, row)
		_trinket_button(unit.id, row)
		_box.add_child(row)


## 영주 스킬 장착 (skill-cards.md 5장): 아는 스킬 중 4개 (각성 ② +1). 누르면 켜고 끔
## 지닌 피 고르기 줄: [−] n / 상한 [+] · 창고 피. 기본값 = 지난 밤에 고른 수 (창고가 모자라면 있는 만큼)
func _carry_row() -> void:
	var cap: int = _run.carry_cap()
	var max_blood: int = _run.blood_most()
	var pick: int = mini(_run.carry_pick, cap)
	var row := HBoxContainer.new()
	row.name = "CarryRow"
	if not (_run.opening != null and _run.opening.active() and not _run.field_flags.has(Flags.SLAIN + OpeningQuest.FANG_SITE)):
		(func() -> void: GameStore.now.first("first_carry", "CarryRow")).call_deferred()  # 지닌 피 챙기기를 처음 봄 (서장 밤 뒤, C-203 6-1)
	row.add_theme_constant_override("separation", 8)
	row.mouse_filter = Control.MOUSE_FILTER_STOP
	row.tooltip_text = "전투에서 영주 스킬에 써요. 어둠 속에서 낚아채면 차고, 귀환하면 챙겨 간 만큼은 낸 값 그대로, 더 번 몫은 절반이 창고로 (쫓겨 돌아오면 잃음)" + ("\n「피 항아리」를 연구하면 %d까지 지닐 수 있어요" % DarkRules.kept().blood_max if max_blood < DarkRules.kept().blood_max else "")
	var title := Label.new()
	title.text = "지닌 피"
	title.add_theme_font_size_override("font_size", 16)
	title.add_theme_color_override("font_color", MoonTheme.BLOOD_HI)
	row.add_child(title)
	var less := Button.new()
	less.name = "CarryLess"
	less.text = "−"
	less.custom_minimum_size = Vector2(40, 36)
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
	more.custom_minimum_size = Vector2(40, 36)
	more.focus_mode = Control.FOCUS_NONE
	more.disabled = pick >= cap
	more.pressed.connect(func() -> void:
		_run.set_carry_pick(pick + 1)
		_refresh())
	row.add_child(more)
	var stored := Label.new()
	stored.text = "1에 창고 피 %d씩 · 지금 −%d\n창고 피 %d" % [RunState.carry_cost(), pick * RunState.carry_cost(), _run.territory.blood if _run.territory != null else _run.blood]
	stored.add_theme_font_size_override("font_size", 13)
	stored.add_theme_color_override("font_color", MoonTheme.INK2)
	row.add_child(stored)
	_foot.add_child(row)


func _lord_skills_panel() -> void:
	var known: Array[SkillData] = _run.training.lord_known()
	var equipped: Array[String] = _run.training.lord_equipped()
	if _run.lord_back_open():  # 영주 자리 (C-125): 레벨 6부터 앞줄 · 뒷줄
		_box = _section(_right, "영주 자리")
		var rows := HBoxContainer.new()
		rows.name = "LordRow"
		for entry: Array in [["front", "앞줄 · 근접 스킬"], ["back", "뒷줄 · 핏방울"]]:
			var b := Button.new()
			b.name = "LordRow_" + String(entry[0])
			b.toggle_mode = true
			b.button_pressed = _run.lord_row == entry[0]
			b.focus_mode = Control.FOCUS_NONE
			b.text = String(entry[1])
			b.tooltip_text = "뒷줄이면 기본 공격이 핏방울 (원거리 0.8 어둠)이 되고 근접 카드는 못 씀. 앞줄 아군이 다 쓰러지면 앞으로 나섬" if entry[0] == "back" else "앞줄 가운데: 근접 카드 · 기본 공격"
			b.custom_minimum_size = Vector2(150, 32)
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			b.add_theme_font_size_override("font_size", 13)
			var row_id: String = entry[0]
			b.pressed.connect(func() -> void:
				_run.lord_row = row_id
				_refresh())
			rows.add_child(b)
		_box.add_child(rows)
	_box = _section(_right, "영주 스킬 %d / %d칸 (눌러서 켜고 끔)" % [equipped.size(), _run.training.lord_equip_slots()])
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
		button.tooltip_text = skill.description + ("\n칸이 찼어요. 켜 둔 것을 하나 끄면 고를 수 있어요" if not on and equipped.size() >= _run.training.lord_equip_slots() else "")
		button.add_theme_font_size_override("font_size", 13)
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.disabled = not on and equipped.size() >= _run.training.lord_equip_slots()
		button.custom_minimum_size = Vector2(168, 32)
		button.pressed.connect(func() -> void:
			_run.training.set_lord_equip(skill.id, not on)
			_refresh())
		flow.add_child(button)
	_box.add_child(flow)


## 장신구 끼우기 (C-056): 누를 때마다 가진 장신구를 차례로 (없음 → 하나씩)
func _trinket_button(unit_id: String, row: HBoxContainer) -> void:
	var owned: Array = _run.gear_rack.gear.filter(func(g: Dictionary) -> bool: return GearRack.gear_data(g).slot == EquipmentData.Slot.ACCESSORY)
	if owned.is_empty():
		return
	var button := Button.new()
	button.name = "Trinket_" + unit_id
	button.focus_mode = Control.FOCUS_NONE
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.clip_text = true
	button.custom_minimum_size = Vector2(0, 30)
	button.add_theme_font_size_override("font_size", 14)
	var current: Dictionary = _run.gear_rack.equipped_gear(unit_id, "accessory")
	button.text = "장신구: %s ▸" % (_run.gear_rack.gear_name(current) if not current.is_empty() else "없음")
	if not current.is_empty():
		button.tooltip_text = String(RunState.TRINKET_TEXT.get(GearRack.gear_data(current).option, ""))
	button.pressed.connect(func() -> void:
		var at: int = owned.find(current)
		var next: int = at + 1
		while next < owned.size() and _run.gear_rack.equip_block_reason(unit_id, owned[next]) != "":
			next += 1
		if next >= owned.size():
			_run.gear_rack.unequip(unit_id, "accessory")
		else:
			_run.gear_rack.equip(unit_id, int(owned[next].uid))
			UiSounds.cue("equip")
		_refresh())
	row.add_child(button)


## 동료 전투 성향 (battle.md 4-2): 누를 때마다 공격 → 균형 → 보호 → 끊기 (C-156). 전투 중에도 동료 칸 오른쪽 클릭으로 바꿀 수 있다
func _stance_button(unit_id: String, row: HBoxContainer) -> void:
	var button := Button.new()
	button.focus_mode = Control.FOCUS_NONE
	button.name = "Stance_" + unit_id
	button.custom_minimum_size = Vector2(130, 30)
	button.add_theme_font_size_override("font_size", 14)
	button.tooltip_text = "공격: HP가 가장 적은 적 · 피해 스킬 먼저\n균형: 영주를 노리는 적 → 앞줄\n보호: 영주를 치려는 적 · 수호·회복 먼저 · HP 40% 이하면 방어\n끊기: 예고 바 · 도망 바를 띄운 적 먼저 · 기절 · 늦추기 스킬은 그때만"
	var refresh: Callable = func() -> void:
		button.text = "%s ▸" % BattleTypes.STANCE_NAMES[_run.stance_of(unit_id)]
	refresh.call()
	button.pressed.connect(func() -> void:
		_run.set_stance(unit_id, ((_run.stance_of(unit_id) + 1) % BattleTypes.Stance.size()) as BattleTypes.Stance)
		refresh.call())
	row.add_child(button)


func _label(text: String, font_size: int, color: Color) -> void:
	var label := Label.new()
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	_box.add_child(label)


func _build_ui() -> void:
	theme = MoonTheme.theme()
	var background := ColorRect.new()
	background.color = MoonTheme.PARCH2
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(background)
	var page := VBoxContainer.new()
	page.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	page.add_theme_constant_override("separation", 0)
	add_child(page)
	_head = _band(page, MoonTheme.HEAD)
	var body := MarginContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	for side: String in ["left", "right", "top", "bottom"]:
		body.add_theme_constant_override("margin_" + side, 12)
	page.add_child(body)
	_party_page = HBoxContainer.new()
	_party_page.add_theme_constant_override("separation", 12)
	body.add_child(_party_page)
	_left = _column(_party_page, 1.9)
	_right = _column(_party_page, 1.0)
	var holder := HBoxContainer.new()  # 칙령 화면 (폭 1068)은 가운데
	_altar_page = ScrollContainer.new()
	_altar_page.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	body.add_child(_altar_page)
	holder.alignment = BoxContainer.ALIGNMENT_CENTER
	holder.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_altar_page.add_child(holder)
	_altar = VBoxContainer.new()
	_altar.custom_minimum_size = Vector2(1068, 0)
	holder.add_child(_altar)
	_foot = _band(page, MoonTheme.PARCH)


## 위 · 아래 띠
func _band(parent: Container, color: Color) -> HBoxContainer:
	var band := PanelContainer.new()
	band.add_theme_stylebox_override("panel", MoonTheme.box(color, MoonTheme.LINE, 1, 10.0))
	(band.get_theme_stylebox("panel") as StyleBoxFlat).content_margin_left = 20.0
	(band.get_theme_stylebox("panel") as StyleBoxFlat).content_margin_right = 20.0
	parent.add_child(band)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	band.add_child(row)
	return row


## 세로로 굴리는 칸 하나 (넘칠 때만 막대)
func _column(parent: Container, ratio: float) -> VBoxContainer:
	var scroll := ScrollContainer.new()
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_stretch_ratio = ratio
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	parent.add_child(scroll)
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 10)
	scroll.add_child(col)
	return col
