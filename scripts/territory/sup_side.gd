class_name SupSide
extends RefCounted
## 지도에서 관리인을 누르면 뜨는 오른쪽 상태창 (C-276): 영지민 · 동료 상태창과 같은 자리 · 같은 뼈대 (PersonLook.side_head · fold · foot_button).
## 위에서 아래로: 얼굴 · 이름 ★ · 지금 하는 일 → 맡은 건물과 효과 → 어울리는 건물 카드 셋 (누르면 바로 앉음, 딱 맞는 곳에 있으면 없음) → 특성 → 접어 둔 「자세히」. 맨 아래 큰 단추 [자리 정하기]
## 사람 창 관리인 탭 (CompanionTable)도 맡은 건물 줄 · 건물 카드 · 자리 고르기 상자를 여기서 가져다 씀.


static func build(scene: TerritoryScene, id: String) -> void:
	var t: TerritoryLogic = scene.terr
	var side: VBoxContainer = scene.side_box
	if not t.companions.has(id):
		side.add_child(DayKit.text("이 관리인은 이제 영지에 없어요", PersonLook.SIDE_BODY, CozyTheme.INK2, 200.0))
		_back(scene, "")
		return
	var info: Dictionary = CompanionCards.info_supervisor(t, id)
	var place: Dictionary = Foremen.assigned_building(t, id)
	var photo := PanelContainer.new()
	photo.add_theme_stylebox_override("panel", CozyTheme.tile(CozyTheme.SKY, CozyTheme.edge(CozyTheme.SKY), 2.0))
	photo.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	photo.add_child(LordLook.portrait(LordLook.face(scene.the_run, t, id), Vector2(60, 62)))
	var parts: Array = PersonLook.side_head(scene, photo, String(info.name), doing(t, id), CozyTheme.GOOD if not place.is_empty() else CozyTheme.WARN, "SupNow")
	if String(info.name).length() > 11:  # 긴 이름도 한 줄에 (「밀가루 뒤집어쓴 방앗간 견습」)
		((parts[2] as Control).get_child(0) as Label).add_theme_font_size_override("font_size", PersonLook.SIDE_BODY)
	side.add_child(parts[0])
	var sub: HBoxContainer = DayKit.row(6)
	(parts[1] as Control).add_child(sub)
	var stars: Label = DayKit.text("★".repeat(int(info.star)), PersonLook.SIDE_BODY, ResidentManager.GOLD)
	stars.name = "SupStars"
	sub.add_child(stars)
	var role: Label = DayKit.text(role_text(t, id), PersonLook.SIDE_NOTE, CozyTheme.INK2)
	role.name = "SupRole"
	sub.add_child(role)
	var worry: Control = trouble(t, id, PersonLook.SIDE_BODY)
	if worry != null:
		side.add_child(worry)
	if not place.is_empty():
		side.add_child(post_line(scene, id, place, PersonLook.SIDE_BODY))
	if place.is_empty() or not Foremen.sup_fits(t, id, String(place.id)):  # 딱 맞는 곳에 있으면 접어 둠 (옮길 땐 아래 [자리 바꾸기])
		side.add_child(DayKit.text("어울리는 건물" if place.is_empty() else "옮길 만한 건물", PersonLook.SIDE_BODY))
		side.add_child(place_cards(scene, id, PersonLook.SIDE_NOTE, 3))
	side.add_child(traits(info.traits, PersonLook.SIDE_NOTE))
	var more: VBoxContainer = PersonLook.fold(scene, "자세히 (효과 · 특성 · 온 까닭)", "sup_more")
	more.add_child(about(t, id, info, PersonLook.SIDE_NOTE))
	_back(scene, id)
	var see: Button = PersonLook.foot_button(scene, "건물", CozyTheme.PAPER2, func() -> void: scene.focus_building(int(place.uid)), "SupBuilding")
	see.disabled = place.is_empty()
	see.tooltip_text = "맡은 건물 보기" if not place.is_empty() else "맡은 건물이 없어요"
	if Units.exists(id):
		PersonLook.foot_button(scene, "상태창", CozyTheme.PAPER2, func() -> void: scene.show_people_status(id), "SupStatus").tooltip_text = "능력치 · 장비 · 스킬"
	var pick: OptionButton = seat_pick(scene, id, "SupSeat")
	pick.text = "자리 정하기" if place.is_empty() else "자리 바꾸기"
	PersonLook.foot_look(pick, CozyTheme.MINT, true)
	pick.alignment = HORIZONTAL_ALIGNMENT_CENTER
	scene.select_foot.visible = true
	scene.select_foot.add_child(pick)


## 지금 하는 일 한 줄
static func doing(t: TerritoryLogic, id: String) -> String:
	var place: Dictionary = Foremen.assigned_building(t, id)
	return "맡은 건물 없음" if place.is_empty() else "%s 감독 중" % t.home_name(place)


## 「관리인 · 벌목장 담당」 (맞는 건물이 없으면 「관리인」)
static func role_text(t: TerritoryLogic, id: String) -> String:
	var title: String = String(t.rules.sup_titles.get(id, "관리인"))
	var fits: Array[String] = CompanionCards.fit_buildings(t, id)
	return title if fits.is_empty() else "%s · %s 솜씨" % [title, TerritoryLogic.building_data(fits[0]).display_name]


## 이 건물을 맡으면 오르는 효율 % (★ 표: 맞는 건물 · 다른 건물). 자리 고르기 · 건물 창과 같은 수
static func percent(t: TerritoryLogic, id: String, building_id: String) -> int:
	var star: int = clampi(Foremen.sup_star(t, id), 1, 5)
	return roundi((t.rules.sup_fit_bonus[star - 1] if Foremen.sup_fits(t, id, building_id) else t.rules.sup_other_bonus[star - 1]) * 100.0)


## 지금 건물이 이 사람에게 맞나
static func fit_text(t: TerritoryLogic, id: String, building_id: String) -> String:
	if Foremen.sup_fits(t, id, building_id):
		return "솜씨가 맞아요"
	return "어디서나 같아요" if CompanionCards.fit_buildings(t, id).is_empty() else "다른 건물이 더 맞아요"


# ── 앉힐 자리 ─────────────────────────────────────────

## 이 관리인을 앉힐 수 있는 다 지은 건물: 맞는 건물 → 빈 자리 → 일꾼이 있는 곳 순. [{b, fit, percent, who (지금 관리인 id, 없으면 "")}]
static func seats(t: TerritoryLogic, id: String) -> Array[Dictionary]:
	var list: Array[Dictionary] = []
	for b: Dictionary in t.buildings:
		if int(b.get("days_left", 0)) > 0 or String(b.get("assigned", "")) == id or Foremen.assign_block_reason(t, id, int(b.uid)) != "":
			continue
		list.append({"b": b, "fit": Foremen.sup_fits(t, id, String(b.id)), "percent": percent(t, id, String(b.id)), "who": String(b.get("assigned", "")), "hands": t.book.sent_to(int(b.uid)).size()})
	list.sort_custom(func(x: Dictionary, y: Dictionary) -> bool:
		if bool(x.fit) != bool(y.fit):
			return bool(x.fit)
		if (x.who == "") != (y.who == ""):
			return x.who == ""
		if int(x.hands) != int(y.hands):
			return int(x.hands) > int(y.hands)
		return int(x.b.uid) < int(y.b.uid))
	return list


## 앉힘 (uid 0 = 쉬게 함) + 아래 안내 한 줄
static func seat(scene: TerritoryScene, id: String, uid: int) -> void:
	var t: TerritoryLogic = scene.terr
	var who: String = Foremen.companion_name(t, id)
	var from: Dictionary = Foremen.assigned_building(t, id)
	if uid == 0:
		Foremen.unassign(t, id)
		scene.prompt.text = "%s: 감독을 쉬어요" % who
	elif Foremen.assign(t, id, uid):
		var here: String = TerritoryLogic.building_data(t.by_uid(uid).id).display_name
		scene.prompt.text = "%s: %s → %s 감독으로 옮겼어요" % [who, TerritoryLogic.building_data(from.id).display_name, here] if not from.is_empty() else "%s: %s 감독을 시작해요" % [who, here]
	scene.refresh()


## 건물 카드 (누르면 바로 앉음): 건물 그림 · 이름 · 「+20% 맞음」. 건물 종류마다 하나, 셋씩 한 줄. 남이 맡은 곳은 맞는 건물일 때만 「○○ 대신」
static func place_cards(scene: TerritoryScene, id: String, size: int, most: int) -> Control:
	var t: TerritoryLogic = scene.terr
	var grid := GridContainer.new()
	grid.name = "SupPlaces"
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 6)
	var seen: Dictionary = {String(Foremen.assigned_building(t, id).get("id", "")): true}  # 지금과 같은 종류는 옮겨도 그대로라 뺌
	for entry: Dictionary in seats(t, id):
		var b: Dictionary = entry.b
		if seen.has(b.id) or grid.get_child_count() >= most or (entry.who != "" and not bool(entry.fit)):
			continue
		seen[b.id] = true
		grid.add_child(_place_card(scene, id, entry, size))
	if grid.get_child_count() == 0:
		grid.columns = 1
		grid.add_child(DayKit.text("비어 있는 건물이 없어요", size, CozyTheme.INK2))
	return grid


static func _place_card(scene: TerritoryScene, id: String, entry: Dictionary, size: int) -> Button:
	var b: Dictionary = entry.b
	var fit: bool = entry.fit
	var card: Button = DayKit.pick_card(false, func() -> void: seat(scene, id, int(b.uid)), "SupPlace_%d" % int(b.uid), CozyTheme.PAPER2)
	card.custom_minimum_size = Vector2(0, 94)
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.disabled = scene.day_done
	var instead: String = Foremen.companion_name(scene.terr, String(entry.who)) if entry.who != "" else ""
	card.tooltip_text = "누르면 이 건물을 맡아요 · 효율 +%d%%%s" % [int(entry.percent), "\n지금 관리인 %s 대신" % instead if instead != "" else ""]
	if fit:
		CozyTheme.style_button(card, CozyTheme.MINT.lerp(CozyTheme.PAPER, 0.35), 8.0)
	var col: VBoxContainer = DayKit.column(0)
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 3)
	card.add_child(col)
	var pic: TextureRect = DayKit.picture(PixelArt.td_level(String(b.id), int(b.get("level", 1))), 44.0)
	pic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	col.add_child(pic)
	for words: Array in [[TerritoryLogic.building_data(b.id).display_name, CozyTheme.INK], ["+%d%%%s" % [int(entry.percent), " 바꾸기" if instead != "" else (" 맞음" if fit else "")], CozyTheme.GOOD if fit else CozyTheme.INK2]]:
		var label: Label = DayKit.text(String(words[0]), size, words[1])
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.clip_text = true
		label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		col.add_child(label)
	if card.disabled:
		col.modulate.a = 0.5
	DayKit.let_through(card)
	return card


## 자리 고르기 상자: 맨 위 「쉬게 하기」, 그다음 건물 (맞는 건물 ★ 먼저 · +n% · 지금 누구). 표의 줄 · 상태창 아래 단추
static func seat_pick(scene: TerritoryScene, id: String, node_name: String) -> OptionButton:
	var t: TerritoryLogic = scene.terr
	var pick := OptionButton.new()
	pick.name = node_name
	pick.focus_mode = Control.FOCUS_NONE
	pick.clip_text = true
	pick.fit_to_longest_item = false
	pick.disabled = scene.day_done
	var place: Dictionary = Foremen.assigned_building(t, id)
	var uids: Array[int] = [0]
	pick.add_item("쉬게 하기")
	pick.set_item_disabled(0, place.is_empty())
	if not place.is_empty():
		uids.append(int(place.uid))
		pick.add_item(t.home_name(place))
	for entry: Dictionary in seats(t, id):
		uids.append(int(entry.b.uid))
		pick.add_item("%s%s +%d%%%s" % ["★ " if bool(entry.fit) else "", t.home_name(entry.b), int(entry.percent), " · %s 대신" % Foremen.companion_name(t, String(entry.who)) if entry.who != "" else ""])
	pick.select(1 if not place.is_empty() else -1)
	pick.tooltip_text = "★ = 솜씨가 맞는 건물"
	pick.item_selected.connect(func(index: int) -> void: seat(scene, id, uids[index]))
	return pick


# ── 같이 쓰는 부품 ────────────────────────────────────

## 맡은 건물 한 줄 (이름 SupPost): [건물 그림] 벌목장 · 맞는 건물 … +20% [빼기]
static func post_line(scene: TerritoryScene, id: String, place: Dictionary, size: int) -> Control:
	var t: TerritoryLogic = scene.terr
	var fit: bool = Foremen.sup_fits(t, id, String(place.id))
	var box := PanelContainer.new()
	box.name = "SupPost"
	var tint: Color = CozyTheme.MINT if fit else CozyTheme.PEACH
	box.add_theme_stylebox_override("panel", CozyTheme.tile(tint.lerp(CozyTheme.PAPER, 0.45), CozyTheme.edge(tint), 6.0))
	var line: HBoxContainer = DayKit.row(8)
	box.add_child(line)
	line.add_child(DayKit.picture(PixelArt.td_level(String(place.id), int(place.get("level", 1))), 44.0))
	var words: VBoxContainer = DayKit.column(0)
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.add_child(words)
	var where: Label = DayKit.text(t.home_name(place), size, CozyTheme.INK, 60.0)
	where.name = "DetailPlace"
	words.add_child(where)
	words.add_child(DayKit.text(fit_text(t, id, String(place.id)), mini(size, DayKit.NOTE), CozyTheme.GOOD if fit else CozyTheme.WARN))
	line.add_child(DayKit.text("+%d%%" % percent(t, id, String(place.id)), size + 2, CozyTheme.GOOD))
	var out: Button = DayKit.button("빼기", "tab", func() -> void: seat(scene, id, 0), "SupOut")
	out.tooltip_text = "감독을 쉬게 함"
	out.custom_minimum_size.y = 28
	out.add_theme_font_size_override("font_size", mini(size, DayKit.NOTE))
	out.disabled = scene.day_done
	line.add_child(out)
	return box


## 먼저 봐야 할 일 [글, 바탕, 그림] (없으면 빈 목록): 겁이 나서 감독을 쉼 · 배고픔
static func worry_of(t: TerritoryLogic, id: String) -> Array:
	if not Foremen.assigned_building(t, id).is_empty() and not Foremen.sup_working(t, id):
		return ["의심이 높아 겁이 나서 감독을 쉬고 있어요", CozyTheme.LILAC, PixelArt.texture("ui", "scared_mark")]
	var hunger: int = t.companion_hunger_stage(id)
	if hunger > 0:
		return ["%s · 식당에서 같이 먹어요" % TerritoryLogic.HUNGER_NAMES[hunger], CozyTheme.PINK, LordLook.icon("satiety")]
	return []


static func trouble(t: TerritoryLogic, id: String, size: int) -> Control:
	var worry: Array = worry_of(t, id)
	return null if worry.is_empty() else strip(String(worry[0]), worry[1], worry[2], size)


## 걱정 띠 한 장: [그림] 까닭
static func strip(words: String, tint: Color, icon: Texture2D, size: int) -> PanelContainer:
	var box := PanelContainer.new()
	box.name = "PersonTrouble"
	box.add_theme_stylebox_override("panel", CozyTheme.tile(tint, CozyTheme.edge(tint), 6.0))
	var line: HBoxContainer = DayKit.row(6)
	box.add_child(line)
	line.add_child(DayKit.picture(icon, 16.0))
	var label: Label = DayKit.text(words, size, CozyTheme.INK, 120.0)
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.add_child(label)
	return box


## 특성 딱지 줄 (이름 SupTraits): 좋으면 초록 · 나쁘면 분홍 · 최상 노랑, 뜻은 툴팁. 동료도 같이 씀
static func traits(list: Array, size: int) -> HFlowContainer:
	var row := HFlowContainer.new()
	row.name = "SupTraits"
	row.add_theme_constant_override("h_separation", 4)
	row.add_theme_constant_override("v_separation", 4)
	for item: Dictionary in list:
		row.add_child(PersonLook.badge(String(item.name), _trait_tint(item), size, String(item.text)))
	if list.is_empty():
		row.add_child(DayKit.text("특성 없음", size, CozyTheme.INK2))
	return row


static func _trait_tint(item: Dictionary) -> Color:
	return {"best": CozyTheme.LEMON, "good": CozyTheme.MINT, "bad": CozyTheme.PINK}.get(String(item.tier), CozyTheme.PAPER2)


## 자세한 글: 맡기면 오르는 효율 · 고유 효과 → 특성의 뜻 → 온 까닭
static func about(t: TerritoryLogic, id: String, info: Dictionary, size: int) -> VBoxContainer:
	var col: VBoxContainer = DayKit.column(3)
	for line: String in info.effect:
		if line != "":
			col.add_child(DayKit.text(line, size, CozyTheme.INK, 200.0))
	for item: Dictionary in info.traits:
		if String(item.text) != "":
			col.add_child(DayKit.text("%s: %s" % [item.name, item.text], size, CozyTheme.INK, 200.0))
	var why: String = String((t.companions[id] as Dictionary).get("why", ""))
	if why != "":
		var came: Label = DayKit.text("온 까닭: " + why, size, CozyTheme.INK2, 200.0)
		came.name = "DetailWhy"
		col.add_child(came)
	return col


## 「목록」 → 큰 창 관리인 탭, 그 관리인을 고른 채
static func _back(scene: TerritoryScene, id: String) -> void:
	PersonLook.foot_button(scene, "목록", CozyTheme.PAPER2, func() -> void: scene.open_people("sup", id), "SupBack").tooltip_text = "관리인 창으로"
