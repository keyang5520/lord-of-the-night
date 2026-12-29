class_name CompanionCards
extends RefCounted
## 동료 · 관리인 별 등급 카드 (C-112, 큰 창 상세 · 파티 창, C-238). 카드 내용(글)은 화면 없이 만들 수 있게 info_* 함수로 나눔.
## 관리인 카드엔 관리인 정보만, 동료 카드엔 동료 정보만 (C-121: 밤 = 동료 · 낮 = 관리인). 피로는 카드에 없음 (상태창에서).

const CARD_SIZE: Vector2 = Vector2(136, 252)
## 얼굴 그림 자리 (C-113 「그림 자리」, 없으면 PortraitArt 조합 도트). ★ 색은 CardTile.STAR_COLORS
const PORTRAIT_PATH: String = "res://assets/ui/portraits/%s.png"
## 특성 등급 → 칩 색 (좋은 초록 · 보통 회색 · 나쁜 빨강 · 최상 금갈색)
const TIER_COLORS: Dictionary = {"good": Color(0.25, 0.55, 0.3), "normal": Color(0.4, 0.4, 0.43), "bad": Color(0.65, 0.22, 0.2), "best": Color(0.68, 0.5, 0.18)}
const TIER_NAMES: Dictionary = {"good": "좋은", "normal": "보통", "bad": "나쁜", "best": "최상"}
## 이름 있는 관리인의 맞는 건물 고유 효과 (territory.md 4장, 카드용 짧은 글)
const UNIQUE_TEXT: Dictionary = {
	"blacksmith": "걸작 (강화 +1 더)", "hunter": "고기 ×2", "tax_officer": "장부소 금화 +50%",
	"cook": "조리 ×2 · 손맛", "alchemist": "사혈 피 +20%", "wolf_child": "나무 ×2",
}
## 모험가 직업 → 밤 지도 능력 · 반격 (companion-roster.md 2장)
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
		var sa: int = Foremen.sup_star(t, a)
		var sb: int = Foremen.sup_star(t, b)
		return sa > sb if sa != sb else Foremen.companion_name(t, a) < Foremen.companion_name(t, b))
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
	var star: int = clampi(Foremen.sup_star(t, id), 1, 5)
	var fits: Array[String] = fit_buildings(t, id)
	var fit_name: String = TerritoryLogic.building_data(fits[0]).display_name if not fits.is_empty() else ""
	var name: String = Foremen.companion_name(t, id)
	var effect: Array[String] = []
	var bonus: int = roundi(t.rules.sup_fit_bonus[star - 1] * 100.0)
	if star >= 5:
		effect.append("%s +%d%% · 전용" % [fit_name, bonus] if fit_name != "" else "+%d%%" % bonus)
		var special: String = Foremen.sup_effect_text(t, id)
		effect.append("고유: " + special if special != "" else "%s 전용" % fit_name)
	else:
		effect.append("%s +%d%%" % [fit_name, bonus] if fit_name != "" else "맞는 건물 없음")
		effect.append("고유: " + String(UNIQUE_TEXT[id]) if UNIQUE_TEXT.has(id) else "다른 건물 +%d%%" % roundi(t.rules.sup_other_bonus[star - 1] * 100.0))
	var traits: Array[Dictionary] = []
	for tid: String in Foremen.sup_traits(t, id):
		var entry: Dictionary = t.rules.sup_traits.get(tid, {})
		traits.append({"name": String(entry.get("name", tid)), "tier": String(entry.get("tier", "normal")), "text": String(entry.get("text", ""))})
	return {"id": id, "star": star, "name": ("명인 " + name) if star >= 5 else name,
		"role": "%s · %s ◎" % [t.rules.sup_titles.get(id, "관리인"), fit_name] if fit_name != "" else String(t.rules.sup_titles.get(id, "관리인")), "traits": traits, "effect": effect,
		"fit": fits[0] if not fits.is_empty() else "", "master": String(((t.companions as Dictionary).get(id, {}) as Dictionary).get("master", "")),
		"art_id": String(((t.companions as Dictionary).get(id, {}) as Dictionary).get("master", "")) if String(((t.companions as Dictionary).get(id, {}) as Dictionary).get("master", "")) != "" else id}


## 모험가 카드 내용 (같은 모양)
static func info_hunter(run: RunState, rules: TerritoryRules, id: String) -> Dictionary:
	var h: Dictionary = run.hunter(id)
	var star: int = clampi(int(h.get("star", 1)), 1, 5)
	var job: String = String(h.get("job", ""))
	var effect: Array[String] = []
	var unit: UnitData = Units.of(id) if Units.exists(id) else null
	var map_text: String = String(JOB_MAP_TEXT.get(job, ""))
	map_text = "반격" if map_text.contains("반격") else ""  # 지도 능력을 꺼 둔 동안 (C-205)은 지도 쪽 글이 안 보임 (반격만)
	effect.append(map_text)
	if unit != null and unit.talent != "":  # 승급 단계 (C-203 4-2): 재주 · ★3 갈래 · 함께 이긴 전투, 한 줄씩 (C-245)
		effect.append("재주: %s (★%d)" % [String(DarkTypes.TALENT_NAMES.get(unit.talent, unit.talent)), int(h.get("star", 1))])
		if DarkTypes.branch_name(unit.talent, String(h.get("branch", ""))) != "":
			effect.append("갈래: " + DarkTypes.branch_name(unit.talent, String(h.get("branch", ""))))
		if String(h.get("named", "")) != "" and run.stories.more_to_tell(String(h.named)):
			effect.append("함께 이긴 전투 %d" % run.stories.wins_of(String(h.named)))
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
static func fit_buildings(t: TerritoryLogic, id: String) -> Array[String]:
	var list: Array[String] = []
	for b in Array(((t.companions as Dictionary).get(id, {}) as Dictionary).get("fit", [])):
		list.append(String(b))
	for data: BuildingData in TerritoryLogic.buildable_list(9):
		if data.fit_job == id and not list.has(data.id):
			list.append(data.id)
	return list


# ── 화면 ──────────────────────────────────────────────

## 모험가의 낮 일 · 집 고르기 두 칸 (C-195). 바꾸면 on_change
static func duty_row(run: RunState, id: String, on_change: Callable) -> Control:
	var box := VBoxContainer.new()
	box.name = "HunterDay_" + id
	box.add_theme_constant_override("separation", 2)
	box.add_child(duty_pick(run, id, on_change, CARD_SIZE.x))
	box.add_child(home_pick(run, id, on_change, CARD_SIZE.x))
	return box


## 낮 일 고르기 상자 하나 (이름 HunterDuty_<id>): 동료 표 줄 (C-238) · 상세 낮 일 줄이 같이 씀
static func duty_pick(run: RunState, id: String, on_change: Callable, width: float, prefix: String = "낮: ") -> OptionButton:
	var r: TerritoryRules = run.territory.rules
	var effects: Dictionary = {"rest": "피로 %d (사는 집이 좋을수록 많이 풀림)" % run.hunter_rest(id),
		"train": "지난밤 파티가 받은 경험의 %d%% (영주 레벨 −%d까지) · 피로 +%d" % [roundi(r.spar_ratio[clampi(run.territory.best_level("training_yard"), 1, r.spar_ratio.size()) - 1] * 100), r.spar_level_gap, r.training_fatigue],
		"heal": "치료소 침대에 누워 HP를 채움 (1시간에 +%d%% · 병원 +%d%%, 안 누우면 +%d%%) · 피로는 쉬기처럼 풀림" % [roundi(run.beds.heal_of(1)), roundi(run.beds.heal_of(2)), roundi(r.heal_rest)],
		"guard": "영지민 다툼을 말림 · 피로 +%d" % r.guard_fatigue,
		"lodge": "사냥막에서 고기를 잡음 · 피로 +%d" % r.lodge_fatigue}
	var pick := OptionButton.new()
	pick.name = "HunterDuty_" + id
	pick.focus_mode = Control.FOCUS_NONE
	pick.fit_to_longest_item = false  # 막힌 이유 글이 길어도 칸 폭 그대로
	pick.clip_text = true
	pick.custom_minimum_size.x = width
	pick.add_theme_font_size_override("font_size", 13)
	var now: String = String(run.hunter(id).get("duty", "rest"))
	for i in RunState.DUTIES.size():
		var duty: String = String(RunState.DUTIES[i][0])
		var why: String = run.duty_block(id, duty)
		pick.add_item("%s%s%s" % [prefix, RunState.DUTIES[i][1], " — " + why if why != "" else ""])
		pick.set_item_disabled(i, why != "")
		pick.set_item_tooltip(i, String(effects[duty]))
		if duty == now:
			pick.select(i)
	pick.tooltip_text = String(effects[now]) + "\n지금 피로 %d → 오늘 저녁 %d" % [int(run.fatigue.get(id, 0)), run.evening_fatigue(id)]
	pick.disabled = run.duty_applied and not run.beds.is_hurt(id)
	pick.item_selected.connect(func(i: int) -> void:
		run.set_duty(id, String(RunState.DUTIES[i][0]))
		on_change.call())
	return pick


## 집 고르기 상자 하나 (이름 HunterHome_<id>)
static func home_pick(run: RunState, id: String, on_change: Callable, width: float) -> OptionButton:
	var r: TerritoryRules = run.territory.rules
	var h: Dictionary = run.hunter(id)
	var homes := OptionButton.new()
	homes.name = "HunterHome_" + id
	homes.focus_mode = Control.FOCUS_NONE
	homes.fit_to_longest_item = false
	homes.clip_text = true
	homes.custom_minimum_size.x = width
	homes.add_theme_font_size_override("font_size", 13)
	var uids: Array[int] = run.territory.book.home_options(h)
	if int(h.get("home", 0)) == 0:
		uids.push_front(0)
	for uid: int in uids:
		homes.add_item("집: 영주 집 바닥" if uid == 0 else "집: %s" % run.territory.home_name(run.territory.by_uid(uid)))
		if uid == int(h.get("home", 0)):
			homes.select(homes.item_count - 1)
	homes.disabled = uids.size() <= 1
	homes.tooltip_text = "쉬는 날 풀리는 피로 = 집의 잠 회복 × %d" % r.hunter_rest_per_sleep
	homes.item_selected.connect(func(i: int) -> void:
		h.home = uids[i]
		on_change.call())
	return homes


## 카드 한 장 (CardTile, C-113 공통 카드 씬). 이름 Card_<id>. 얼굴은 assets/ui/portraits/<id>.png가 있으면 그것, 없으면 조합 도트
static func make_card(info: Dictionary, portrait: Texture2D, height: float = CARD_SIZE.y) -> Button:
	var chips: Array[Dictionary] = []
	for item: Dictionary in info.traits:
		chips.append({"text": String(item.name), "color": TIER_COLORS.get(String(item.tier), TIER_COLORS.normal)})
	var face: Texture2D = CardTile.art(PORTRAIT_PATH % String(info.get("art_id", info.id)))
	return CardTile.create().setup({"id": info.id, "star": info.star, "size": Vector2(CARD_SIZE.x, height), "art_height": 104.0 - (CARD_SIZE.y - height), "art": face if face != null else portrait,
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
	head.add_theme_font_size_override("font_size", 13)
	head.add_theme_color_override("font_color", CozyTheme.day_ink(Color(1, 1, 1, 0.6)))
	row.add_child(head)
	for tier: String in ["best", "good", "normal", "bad"]:
		row.add_child(CardTile.chip(String(TIER_NAMES[tier]), TIER_COLORS[tier]))
	return row

