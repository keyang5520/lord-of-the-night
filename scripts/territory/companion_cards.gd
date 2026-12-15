class_name CompanionCards
extends RefCounted
## 영주 메뉴 → 동료 창의 별 등급 카드 (C-112). 카드 내용(글)은 화면 없이 만들 수 있게 info_* 함수로 나눔.
## 감독 카드엔 감독 정보만, 사냥꾼 카드엔 사냥꾼 정보만. 피로는 카드에 없음 (상태창에서).

const CARD_SIZE: Vector2 = Vector2(124, 222)
## ★ 수 → 테두리 색 (★1 초록 · ★2 파랑 · ★3 보라 · ★4 주황 · ★5 빨강)
const STAR_COLORS: Array[Color] = [Color(0.36, 0.72, 0.38), Color(0.32, 0.55, 0.92), Color(0.62, 0.38, 0.88), Color(0.95, 0.56, 0.16), Color(0.9, 0.22, 0.22)]
const STAR_GOLD: Color = Color(1.0, 0.82, 0.3)
## 특성 등급 → 칩 색 (좋은 초록 · 보통 회색 · 나쁜 빨강 · 최상 금갈색)
const TIER_COLORS: Dictionary = {"good": Color(0.25, 0.55, 0.3), "normal": Color(0.4, 0.4, 0.43), "bad": Color(0.65, 0.22, 0.2), "best": Color(0.68, 0.5, 0.18)}
const TIER_NAMES: Dictionary = {"good": "좋은", "normal": "보통", "bad": "나쁜", "best": "최상"}
## 이름 있는 감독 동료의 맞는 건물 고유 효과 (territory.md 4장, 카드용 짧은 글)
const UNIQUE_TEXT: Dictionary = {
	"blacksmith": "걸작 (강화 +1 더)", "hunter": "고기 ×2", "tax_officer": "세금 +50%",
	"cook": "조리 ×2 · 손맛", "alchemist": "헌혈 피 +20%", "wolf_child": "나무 ×2",
}
## 사냥꾼 직업 → 밤 지도 능력 · 반격 (companion-roster.md 2장)
const JOB_MAP_TEXT: Dictionary = {
	"archer": "지도: 적 구성 보기", "warrior": "지도: 막힌 길 열기 · 반격", "assassin": "지도: 금고 열기",
	"buffer": "지도: 뇌물로 지나가기", "beast": "반격", "healer": "",
}


## 감독 id 목록 (★ 높은 순 → 이름순)
static func supervisor_ids(run: RunState, t: TerritoryLogic) -> Array[String]:
	var ids: Array[String] = []
	for id: String in t.companions:
		if run.hunter(id).is_empty():
			ids.append(id)
	ids.sort_custom(func(a: String, b: String) -> bool:
		var sa: int = t.sup_star(a)
		var sb: int = t.sup_star(b)
		return sa > sb if sa != sb else t.companion_name(a) < t.companion_name(b))
	return ids


static func hunter_ids(run: RunState) -> Array[String]:
	var list: Array[Dictionary] = run.hunter_list.duplicate()
	list.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return int(a.star) > int(b.star) if int(a.star) != int(b.star) else String(a.name) < String(b.name))
	var ids: Array[String] = []
	for h: Dictionary in list:
		ids.append(String(h.id))
	return ids


## 감독 카드 내용: {id, star, name, role, traits: [{name, tier, text}], effect: [줄 2], fit, master}
static func info_supervisor(t: TerritoryLogic, id: String) -> Dictionary:
	var star: int = clampi(t.sup_star(id), 1, 5)
	var fits: Array[String] = _fit_buildings(t, id)
	var fit_name: String = TerritoryLogic.building_data(fits[0]).display_name if not fits.is_empty() else ""
	var name: String = t.companion_name(id)
	var effect: Array[String] = []
	var bonus: int = roundi(t.rules.sup_fit_bonus[star - 1] * 100.0)
	if star >= 5:
		effect.append("%s +%d%% · 전용" % [fit_name, bonus] if fit_name != "" else "+%d%%" % bonus)
		var special: String = t.sup_effect_text(id)
		effect.append("고유: " + special if special != "" else "%s 전용" % fit_name)
	else:
		effect.append("%s +%d%%" % [fit_name, bonus] if fit_name != "" else "맞는 건물 없음")
		effect.append("고유: " + String(UNIQUE_TEXT[id]) if UNIQUE_TEXT.has(id) else "다른 건물 +%d%%" % roundi(t.rules.sup_other_bonus[star - 1] * 100.0))
	var traits: Array[Dictionary] = []
	for tid: String in t.sup_traits(id):
		var entry: Dictionary = t.rules.sup_traits.get(tid, {})
		traits.append({"name": String(entry.get("name", tid)), "tier": String(entry.get("tier", "normal")), "text": String(entry.get("text", ""))})
	return {"id": id, "star": star, "name": ("명인 " + name) if star >= 5 else name,
		"role": "감독 · %s ◎" % fit_name if fit_name != "" else "감독", "traits": traits, "effect": effect,
		"fit": fits[0] if not fits.is_empty() else "", "master": String(t.companions.get(id, {}).get("master", ""))}


## 사냥꾼 카드 내용 (같은 모양)
static func info_hunter(run: RunState, rules: TerritoryRules, id: String) -> Dictionary:
	var h: Dictionary = run.hunter(id)
	var star: int = clampi(int(h.get("star", 1)), 1, 5)
	var job: String = String(h.get("job", ""))
	var effect: Array[String] = []
	var unit: UnitData = Units.of(id) if Units.exists(id) else null
	if unit != null and not unit.skills.is_empty():
		effect.append("고유: " + unit.skills[0].display_name)
	else:
		effect.append("고유: 없음")
	effect.append(String(JOB_MAP_TEXT.get(job, "")))
	var traits: Array[Dictionary] = []
	for tid: String in h.get("traits", []):
		var entry: Dictionary = rules.hunter_traits.get(tid, {})
		traits.append({"name": String(entry.get("name", tid)), "tier": String(entry.get("tier", "normal")), "text": String(entry.get("text", ""))})
	var name: String = String(h.get("name", id))
	return {"id": id, "star": star, "name": ("전설 " + name) if star >= 5 else name,
		"role": "사냥꾼 · %s Lv%d" % [String(rules.hunter_job_names.get(job, job)), int(run.levels.get(id, 1))],
		"traits": traits, "effect": effect, "job": job, "named": String(h.get("named", ""))}


## 맞는 건물: 건물 데이터의 맞는 동료 (이름 있는 동료) + 감독마다 정해진 건물 (★1~3 무작위 · 명인)
static func _fit_buildings(t: TerritoryLogic, id: String) -> Array[String]:
	var list: Array[String] = []
	for b in Array(t.companions.get(id, {}).get("fit", [])):
		list.append(String(b))
	for data: BuildingData in TerritoryLogic.buildable_list(9):
		if data.fit_job == id and not list.has(data.id):
			list.append(data.id)
	return list


# ── 화면 ──────────────────────────────────────────────

## 카드 한 장 (Button: 누르면 on_press). 이름 Card_<id>
static func make_card(info: Dictionary, portrait: Texture2D) -> Button:
	var star: int = int(info.star)
	var color: Color = STAR_COLORS[star - 1]
	var card := Button.new()
	card.name = "Card_" + String(info.id)
	card.focus_mode = Control.FOCUS_NONE
	card.custom_minimum_size = CARD_SIZE
	for state: String in ["normal", "hover", "pressed"]:
		var style := StyleBoxFlat.new()
		style.bg_color = color.darkened(0.78 if state == "normal" else 0.68)
		style.border_color = color.lightened(0.15) if state == "hover" else color
		style.set_border_width_all(3)
		style.set_corner_radius_all(8)
		card.add_theme_stylebox_override(state, style)
	var box := VBoxContainer.new()
	box.position = Vector2(6, 12)
	box.size = CARD_SIZE - Vector2(12, 16)
	box.add_theme_constant_override("separation", 3)
	card.add_child(box)
	# ★ (카드 위 가장자리에 걸침)
	var stars := Label.new()
	stars.name = "Stars"
	stars.text = "★".repeat(star)
	stars.add_theme_font_size_override("font_size", 15)
	stars.add_theme_color_override("font_color", STAR_GOLD)
	stars.add_theme_color_override("font_outline_color", Color(0.15, 0.08, 0.02))
	stars.add_theme_constant_override("outline_size", 4)
	stars.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stars.position = Vector2(0, -12)
	stars.size = Vector2(CARD_SIZE.x, 20)
	card.add_child(stars)
	# 얼굴
	var frame := PanelContainer.new()
	var frame_style := StyleBoxFlat.new()
	frame_style.bg_color = color.darkened(0.55)
	frame_style.set_corner_radius_all(6)
	frame.add_theme_stylebox_override("panel", frame_style)
	frame.custom_minimum_size = Vector2(0, 76)
	var face := TextureRect.new()
	face.name = "Face"
	face.texture = portrait
	face.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	face.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	face.custom_minimum_size = Vector2(72, 72)
	frame.add_child(face)
	box.add_child(frame)
	_line(box, String(info.name), 14, STAR_GOLD if star >= 5 else Color.WHITE).name = "Name"
	_line(box, String(info.role), 11, Color(0.82, 0.8, 0.75)).name = "Role"
	var chips := HFlowContainer.new()
	chips.name = "Traits"
	chips.add_theme_constant_override("h_separation", 3)
	chips.add_theme_constant_override("v_separation", 3)
	for item: Dictionary in info.traits:
		chips.add_child(_chip(String(item.name), TIER_COLORS.get(String(item.tier), TIER_COLORS.normal)))
	box.add_child(chips)
	var gap := Control.new()
	gap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(gap)
	var effect: Array = info.effect
	for i in effect.size():
		if String(effect[i]) != "":
			_line(box, String(effect[i]), 11, Color(1.0, 0.85, 0.5) if i == 0 else Color(0.85, 0.85, 0.9)).name = "Effect%d" % i
	_ignore_mouse(box)
	stars.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return card


## 카드 툴팁 글 (특성 효과)
static func tip(info: Dictionary) -> String:
	var lines: PackedStringArray = ["[b]%s[/b] %s" % [String(info.name), "★".repeat(int(info.star))], String(info.role)]
	for item: Dictionary in info.traits:
		lines.append("[color=#%s]%s[/color] %s" % [Color(TIER_COLORS.get(String(item.tier), TIER_COLORS.normal)).lightened(0.35).to_html(false), String(item.name), String(item.text)])
	for e in info.effect:
		if String(e) != "":
			lines.append(String(e))
	return "\n".join(lines)


## 맨 아래 특성 색 범례 한 줄
static func legend() -> HBoxContainer:
	var row := HBoxContainer.new()
	row.name = "TraitLegend"
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 6)
	var head := Label.new()
	head.text = "특성:"
	head.add_theme_font_size_override("font_size", 11)
	head.add_theme_color_override("font_color", Color(1, 1, 1, 0.6))
	row.add_child(head)
	for tier: String in ["best", "good", "normal", "bad"]:
		row.add_child(_chip(String(TIER_NAMES[tier]), TIER_COLORS[tier]))
	return row


static func _chip(text: String, color: Color) -> PanelContainer:
	var chip := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.set_corner_radius_all(4)
	style.content_margin_left = 4
	style.content_margin_right = 4
	chip.add_theme_stylebox_override("panel", style)
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", 10)
	chip.add_child(label)
	return chip


static func _line(box: Container, text: String, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size = Vector2(CARD_SIZE.x - 12, 0)
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	box.add_child(label)
	return label


static func _ignore_mouse(node: Node) -> void:
	if node is Control:
		(node as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
	for child in node.get_children():
		_ignore_mouse(child)
