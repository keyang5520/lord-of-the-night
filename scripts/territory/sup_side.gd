class_name SupSide
extends RefCounted
## 지도에서 관리인을 누르면 뜨는 오른쪽 상태창 (C-276): 영지민 · 동료 (HunterSide) 상태창과 같은 자리 · 같은 모양. 탭은 없음.
## 위에서 아래로: 얼굴 · 이름 ★ · 역할 · 지금 하는 일 → 피로 → 효과 · 특성 → 배고픔 → [건물 보기] [상태창 ▸] → 「◂ 목록으로」


static func build(scene: Node, id: String) -> void:
	var t: TerritoryLogic = scene._t
	var side: Control = scene._side
	if not t.companions.has(id):
		scene._side_label("이 관리인은 이제 영지에 없어요.", 14)
		_back(scene, "")
		return
	var info: Dictionary = CompanionCards.info_supervisor(t, id)
	var place: Dictionary = t.assigned_building(id)
	var parts: Array = scene.side_head(PixelArt.overseer_face(id, t.companions[id]), String(info.name))
	var box: VBoxContainer = parts[1]
	var stars := Label.new()
	stars.name = "SupStars"
	stars.text = "★".repeat(int(info.star))
	stars.add_theme_font_size_override("font_size", 14)
	stars.add_theme_color_override("font_color", ResidentManager.GOLD)
	(parts[2] as HBoxContainer).add_child(stars)
	HunterSide._line(box, String(info.role), 12, CozyTheme.INK2, "SupRole")
	HunterSide._line(box, "지금: " + doing(t, id), 12, CozyTheme.INK, "SupNow")
	var bed: bool = t.sup_sleep_bed(id)  # 잠자리 (C-328)
	var sleep: Label = HunterSide._line(box, "잠자리: %s%s" % [t.sup_sleep_name(id), "" if bed else " · 쉴 때 피로가 절반만 풀림"], 12, CozyTheme.INK2 if bed else CozyTheme.WARN, "SupSleep")
	sleep.mouse_filter = Control.MOUSE_FILTER_STOP
	sleep.tooltip_text = "" if bed else "동료 숙소를 지으면 피로가 다 풀려요 (연구 「객실」)"
	side.add_child(parts[0])
	var tired: int = int(t.companions[id].get("fatigue", 0))
	scene.side_bars([["피로", tired, false, "피로도 %d / 100 (높을수록 나쁨)" % tired, "SupBar_fatigue", str(tired)]])
	for line: String in info.effect:
		if line != "":
			HunterSide._line(side, line, 13, CozyTheme.INK, "")
	side.add_child(_traits(info.traits))
	# 배고픔 (큰 창 관리인 상세와 같은 조건 · 같은 글)
	var hunger: int = t.companion_hunger_stage(id)
	if bool(t.companions[id].get("kin", false)):
		HunterSide._line(side, t.kin_thirst_tip(id), 12, CozyTheme.BAD if hunger > 0 else CozyTheme.INK2, "SupHunger")
	elif hunger > 0:
		HunterSide._line(side, "%s · 식당에서 같이 먹음" % TerritoryLogic.HUNGER_NAMES[hunger], 12, CozyTheme.WARN, "SupHunger")
	var actions := HFlowContainer.new()
	actions.add_theme_constant_override("h_separation", 6)
	var see := Button.new()
	see.name = "SupBuilding"
	see.text = "건물 보기"
	see.focus_mode = Control.FOCUS_NONE
	see.disabled = place.is_empty()
	see.tooltip_text = "맡은 건물 창 (관리인은 건물 창의 감독 칸에서 앉혀요)" if not place.is_empty() else "맡은 건물이 없어요 — 건물 창의 감독 칸에서 앉혀요"
	see.pressed.connect(func() -> void: scene._focus_building(int(place.uid)))
	actions.add_child(see)
	if Units.exists(id):
		var status := Button.new()
		status.name = "SupStatus"
		status.text = "상태창 ▸"
		status.focus_mode = Control.FOCUS_NONE
		status.tooltip_text = "능력치 · 장비 · 스킬"
		status.pressed.connect(func() -> void: scene.show_people_status(id))
		actions.add_child(status)
	side.add_child(actions)
	_back(scene, id)


## 지금 하는 일 한 줄
static func doing(t: TerritoryLogic, id: String) -> String:
	var place: Dictionary = t.assigned_building(id)
	return "쉬는 중" if place.is_empty() else "%s 감독 중" % t.home_name(place)


static func _traits(list: Array) -> HFlowContainer:
	var row := HFlowContainer.new()
	row.name = "SupTraits"
	row.add_theme_constant_override("h_separation", 4)
	var head := Label.new()
	head.text = "특성:" if not list.is_empty() else "특성: 없음"
	head.add_theme_font_size_override("font_size", 12)
	head.add_theme_color_override("font_color", CozyTheme.INK2)
	row.add_child(head)
	for item: Dictionary in list:
		var chip: PanelContainer = CardTile.chip(String(item.name), CompanionCards.TIER_COLORS.get(String(item.tier), CompanionCards.TIER_COLORS.normal), 12)
		chip.tooltip_text = String(item.text)
		chip.mouse_filter = Control.MOUSE_FILTER_STOP
		row.add_child(chip)
	return row


## 「◂ 목록으로」 → 큰 창 관리인 탭, 그 관리인을 고른 채
static func _back(scene: Node, id: String) -> void:
	var back := Button.new()
	back.name = "SupBack"
	back.text = "◂ 목록으로"
	back.pressed.connect(func() -> void: scene._open_people("sup", id))
	scene._side.add_child(back)
