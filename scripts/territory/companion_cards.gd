class_name CompanionCards
extends RefCounted
## 영주 메뉴 → 동료 창의 별 등급 카드 (C-112). 카드 내용(글)은 화면 없이 만들 수 있게 info_* 함수로 나눔.
## 감독관 카드엔 감독관 정보만, 동료 카드엔 동료 정보만 (C-121: 밤 = 동료 · 낮 = 감독관). 피로는 카드에 없음 (상태창에서).

const CARD_SIZE: Vector2 = Vector2(124, 222)
## 얼굴 그림 자리 (C-113 「그림 자리」, 없으면 PortraitArt 조합 도트). ★ 색은 CardTile.STAR_COLORS
const PORTRAIT_PATH: String = "res://assets/ui/portraits/%s.png"
## 특성 등급 → 칩 색 (좋은 초록 · 보통 회색 · 나쁜 빨강 · 최상 금갈색)
const TIER_COLORS: Dictionary = {"good": Color(0.25, 0.55, 0.3), "normal": Color(0.4, 0.4, 0.43), "bad": Color(0.65, 0.22, 0.2), "best": Color(0.68, 0.5, 0.18)}
const TIER_NAMES: Dictionary = {"good": "좋은", "normal": "보통", "bad": "나쁜", "best": "최상"}
## 이름 있는 감독관의 맞는 건물 고유 효과 (territory.md 4장, 카드용 짧은 글)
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
		"role": "감독관 · %s ◎" % fit_name if fit_name != "" else "감독관", "traits": traits, "effect": effect,
		"fit": fits[0] if not fits.is_empty() else "", "master": String(t.companions.get(id, {}).get("master", "")),
		"art_id": String(t.companions.get(id, {}).get("master", "")) if String(t.companions.get(id, {}).get("master", "")) != "" else id}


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
		"role": "🩸 동료 · %s Lv%d" % [String(rules.hunter_job_names.get(job, job)), int(run.levels.get(id, 1))],  # 🩸 = 밤의 서약 (C-166, 모두 붙음)
		"traits": traits, "effect": effect, "job": job, "named": String(h.get("named", "")), "oath": true,
		"art_id": String(h.get("named", "")) if String(h.get("named", "")) != "" else id}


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

## 카드 한 장 (CardTile, C-113 공통 카드 씬). 이름 Card_<id>. 얼굴은 assets/ui/portraits/<id>.png가 있으면 그것, 없으면 조합 도트
static func make_card(info: Dictionary, portrait: Texture2D) -> Button:
	var chips: Array[Dictionary] = []
	for item: Dictionary in info.traits:
		chips.append({"text": String(item.name), "color": TIER_COLORS.get(String(item.tier), TIER_COLORS.normal)})
	var face: Texture2D = CardTile.art(PORTRAIT_PATH % String(info.get("art_id", info.id)))
	return CardTile.create().setup({"id": info.id, "star": info.star, "size": CARD_SIZE, "art": face if face != null else portrait,
		"name": info.name, "subs": [info.role], "chips": chips, "foots": info.effect})


## 카드 툴팁 글 (특성 효과)
static func tip(info: Dictionary) -> String:
	var lines: PackedStringArray = ["[b]%s[/b] %s" % [String(info.name), "★".repeat(int(info.star))], String(info.role)]
	for item: Dictionary in info.traits:
		lines.append("[color=#%s]%s[/color] %s" % [Color(TIER_COLORS.get(String(item.tier), TIER_COLORS.normal)).lightened(0.35).to_html(false), String(item.name), String(item.text)])
	for e in info.effect:
		if String(e) != "":
			lines.append(String(e))
	if bool(info.get("oath", false)):
		lines.append("[color=#e06060]🩸[/color] " + RunState.OATH_TIP)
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
		row.add_child(CardTile.chip(String(TIER_NAMES[tier]), TIER_COLORS[tier]))
	return row

