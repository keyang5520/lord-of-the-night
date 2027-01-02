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
		"weapon": run.gear_rack.weapon_info(id), "attack": unit_attack(run, id),
		"art_id": String(h.get("named", "")) if String(h.get("named", "")) != "" else id}


static func unit_attack(run: RunState, id: String) -> int:
	return run.unit_view(id).attack if Units.exists(id) else 0


## 「철 활 · 공격 +3 (모두 13)」. 안 꼈으면 「무기 없음 · 공격 10」
static func weapon_text(info: Dictionary) -> String:
	var w: Dictionary = info.get("weapon", {})
	return "무기 없음 · 공격 %d" % int(info.get("attack", 0)) if w.is_empty() else "%s · 공격 +%d (모두 %d)" % [w.name, int(w.attack), int(w.total)]


## 무기 그림 (16×16 도트). 안 꼈으면 null
static func weapon_icon(info: Dictionary) -> Texture2D:
	var w: Dictionary = info.get("weapon", {})
	return null if w.is_empty() else ShopScreen.goods_icon({"kind": "gear", "id": String((w.g as Dictionary).id)})


## 낀 무기 한 줄 (이름 HunterWeapon): 그림 + 이름 · 공격. 동료 상세 · 지도에서 누른 동료 창이 같이 씀
static func weapon_row(info: Dictionary) -> Control:
	var row := HBoxContainer.new()
	row.name = "HunterWeapon"
	row.add_theme_constant_override("separation", 6)
	var tex: Texture2D = weapon_icon(info)
	if tex != null:
		row.add_child(_weapon_pic(tex, 32.0))
	var label := Label.new()
	label.name = "Text"
	label.text = weapon_text(info)
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size.x = 120
	label.add_theme_font_size_override("font_size", 13)
	label.add_theme_color_override("font_color", CozyTheme.INK if tex != null else CozyTheme.INK2)
	row.add_child(label)
	return row


static func _weapon_pic(tex: Texture2D, px: float) -> TextureRect:
	var pic := TextureRect.new()
	pic.name = "WeaponIcon"
	pic.texture = tex
	pic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pic.custom_minimum_size = Vector2(px, px)
	pic.size = pic.custom_minimum_size
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return pic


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

## 낮 일마다 무엇이 되나
static func duty_effects(run: RunState) -> Dictionary:
	var r: TerritoryRules = run.territory.rules
	return {"rest": "피로 %d (%s에서 잠)" % [run.hunter_rest(), bed_text(run)],
		"train": "지난밤 파티가 받은 경험의 %d%% (영주 레벨 −%d까지) · 피로 +%d" % [roundi(r.spar_ratio[clampi(run.territory.best_level("training_yard"), 1, r.spar_ratio.size()) - 1] * 100), r.spar_level_gap, r.training_fatigue],
		"heal": "치료소 침대에 누워 HP를 채움 (1시간에 +%d%% · 병원 +%d%%, 안 누우면 +%d%%) · 피로는 쉬기처럼 풀림" % [roundi(run.beds.heal_of(1)), roundi(run.beds.heal_of(2)), roundi(r.heal_rest)],
		"guard": "영지민 다툼을 말림 · 피로 +%d" % r.guard_fatigue,
		"lodge": "사냥막에서 고기를 잡음 · 피로 +%d" % r.lodge_fatigue}


## 낮 할 일을 그림 단추 다섯으로 (이름 HunterDuty_<id>, 단추 Duty_<일>): 고른 일은 노란 바탕, 아래 한 줄 = 그 일을 하면. 동료 창 · 지도에서 누른 동료 창
static func duty_buttons(run: RunState, id: String, on_change: Callable) -> VBoxContainer:
	var effects: Dictionary = duty_effects(run)
	var now: String = String(run.hunter(id).get("duty", "rest"))
	var shut: bool = run.duty_applied and not run.beds.is_hurt(id)
	var box := DayKit.column(4)
	box.name = "HunterDuty_" + id
	var head := DayKit.row(6)
	box.add_child(head)
	head.add_child(DayKit.text("낮 할 일", DayKit.HEAD))
	var note: Label = DayKit.text("오늘 일은 끝났습니다" if shut else "피로 %d → 저녁 %d" % [int(run.fatigue.get(id, 0)), run.evening_fatigue(id)], DayKit.NOTE, CozyTheme.INK2)
	note.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	head.add_child(note)
	var row := DayKit.row(4)
	box.add_child(row)
	var words: Label = DayKit.text(String(effects[now]), DayKit.NOTE, CozyTheme.INK2, 200.0)
	words.name = "DutyText"
	words.custom_minimum_size.y = 34
	for entry: Array in RunState.DUTIES:
		var duty: String = entry[0]
		var why: String = run.duty_block(id, duty)
		var b: Button = DayKit.pick_card(duty == now, func() -> void:
			run.set_duty(id, duty)
			on_change.call(), "Duty_" + duty, CozyTheme.PAPER2)
		b.custom_minimum_size = Vector2(0, 62)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.disabled = why != "" or shut
		b.tooltip_text = why if why != "" else String(effects[duty])
		var col := DayKit.column(0)
		col.alignment = BoxContainer.ALIGNMENT_CENTER
		col.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 2)
		b.add_child(col)
		var pic: TextureRect = DayKit.picture(LordLook.icon(String(LordLook.DUTY_ICONS[duty])), 32.0)
		pic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		col.add_child(pic)
		var title: Label = DayKit.text(String(entry[1]).trim_suffix(" 일"), DayKit.NOTE)
		title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		col.add_child(title)
		if b.disabled and duty != now:
			col.modulate.a = 0.4
		DayKit.let_through(b)
		b.mouse_entered.connect(func() -> void:
			words.text = why if why != "" else String(effects[duty])
			words.add_theme_color_override("font_color", CozyTheme.BAD if why != "" else CozyTheme.INK2))
		b.mouse_exited.connect(func() -> void:
			words.text = String(effects[now])
			words.add_theme_color_override("font_color", CozyTheme.INK2))
		row.add_child(b)
	box.add_child(words)
	return box


## 낮 일 고르기 상자 하나 (이름 HunterDuty_<id>): 동료 표 줄 (C-238) · 상세 낮 일 줄이 같이 씀
static func duty_pick(run: RunState, id: String, on_change: Callable, width: float, prefix: String = "낮: ") -> OptionButton:
	var effects: Dictionary = duty_effects(run)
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


## 동료가 자는 곳 (고르기 없음)
static func bed_text(run: RunState) -> String:
	return "길드" if run.territory.guild_uid() != 0 else "영주 집 바닥"


## 「잠자리: 길드」 한 줄 (이름 HunterBed_<id>)
static func bed_line(run: RunState, id: String) -> Label:
	var line := Label.new()
	line.name = "HunterBed_" + id
	line.text = "잠자리: " + bed_text(run)
	line.add_theme_font_size_override("font_size", 13)
	line.add_theme_color_override("font_color", CozyTheme.INK2)
	line.mouse_filter = Control.MOUSE_FILTER_STOP
	line.tooltip_text = "쉬는 날 피로 %d%s" % [run.hunter_rest(), "" if run.territory.guild_uid() != 0 else " (길드를 지으면 %d)" % -run.territory.rules.hunter_rest_guild]
	return line


## 카드 한 장 (CardTile, C-113 공통 카드 씬). 이름 Card_<id>. 얼굴은 assets/ui/portraits/<id>.png가 있으면 그것, 없으면 조합 도트
static func make_card(info: Dictionary, portrait: Texture2D, height: float = CARD_SIZE.y) -> Button:
	var chips: Array[Dictionary] = []
	for item: Dictionary in info.traits:
		chips.append({"text": String(item.name), "color": TIER_COLORS.get(String(item.tier), TIER_COLORS.normal)})
	var face: Texture2D = CardTile.art(PORTRAIT_PATH % String(info.get("art_id", info.id)))
	var card: CardTile = CardTile.create().setup({"id": info.id, "star": info.star, "size": Vector2(CARD_SIZE.x, height), "art_height": 104.0 - (CARD_SIZE.y - height), "art": face if face != null else portrait,
		"name": info.name, "subs": [info.role], "chips": chips, "foots": info.effect})
	var weapon: Texture2D = weapon_icon(info)
	if weapon != null:  # 낀 무기: 얼굴 그림 오른쪽 위에 그림 + 「+3」
		var plate := PanelContainer.new()
		plate.name = "WeaponPlate"
		plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
		plate.add_theme_stylebox_override("panel", CozyTheme.tile(CozyTheme.PAPER, CozyTheme.HONEY, 2.0))
		var col := VBoxContainer.new()
		col.add_theme_constant_override("separation", -4)
		col.mouse_filter = Control.MOUSE_FILTER_IGNORE
		plate.add_child(col)
		col.add_child(_weapon_pic(weapon, 32.0))
		var more := Label.new()
		more.name = "WeaponAttack"
		more.text = "+%d" % int(info.weapon.attack)
		more.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		more.add_theme_font_size_override("font_size", 13)
		more.add_theme_color_override("font_color", CozyTheme.INK)
		more.mouse_filter = Control.MOUSE_FILTER_IGNORE
		col.add_child(more)
		card.add_child(plate)
		plate.position = Vector2(CARD_SIZE.x - 46.0, 14.0)
	return card


## 카드 툴팁 글 (특성 효과)
static func tip(info: Dictionary, with_weapon: bool = true) -> String:
	var lines: PackedStringArray = ["[b]%s[/b] %s" % [String(info.name), "★".repeat(int(info.star))], String(info.role)]
	for item: Dictionary in info.traits:
		lines.append("[color=#%s]%s[/color] %s" % [Color(TIER_COLORS.get(String(item.tier), TIER_COLORS.normal)).lightened(0.35).to_html(false), String(item.name), String(item.text)])
	if with_weapon and info.has("weapon"):
		lines.append(weapon_text(info))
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

