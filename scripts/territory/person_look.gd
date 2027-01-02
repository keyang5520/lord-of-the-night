class_name PersonLook
extends RefCounted
## 영지민을 보여 주는 네 곳 (영지민 창 · 오른쪽 상태창 · 자리 고르기 · 면접)이 같이 쓰는 모양 (screens.md ⑮):
## 얼굴 · 하는 일 그림 · 먼저 봐야 할 일 (노숙 · 겁 …) · 기분의 까닭 · 특성 딱지 · 어울리는 일터 카드.
## 웹으로 치면 네 페이지가 같이 쓰는 사람 컴포넌트 모음. 계산은 ResidentBook에서 읽기만 함.

## 늘 떠 있는 오른쪽 판의 글 크기 (건물 창과 같음)
const SIDE_HEAD: int = BuildingPanel.HEAD
const SIDE_BODY: int = BuildingPanel.BODY
const SIDE_NOTE: int = BuildingPanel.NOTE
## 사람 도트 (18×29)에서 머리 (정수배로 키움)
const HEAD_REGION := Rect2(0, 0, 18, 17)
## 특성: 도움이 됨 (초록) · 손이 감 (분홍). 나머지는 바탕색
const GOOD_TRAITS: Array[String] = ["diligent", "sturdy", "handy", "worshipper"]
const BAD_TRAITS: Array[String] = ["glutton", "coward", "drunkard", "lazy", "frail", "stubborn"]
const SKILL_ICONS: Dictionary = {"wood": "wood", "stone": "stone", "smith": "iron", "cook": "satiety", "farm": "food", "int": "doc", "build": "craft"}
const KIND_ICONS: Dictionary = {"build": "craft", "gather": "gather", "food": "food", "cook": "satiety", "tax": "gold", "owner": "house"}
## 기분의 까닭에 든 낱말 → 그림 (앞이 먼저)
const REASON_ICONS: Array[Array] = [["품삯", "gold"], ["내다 팖", "gold"], ["잠", "bed"], ["잤", "bed"], ["지침", "fatigue"], ["배부름", "satiety"], ["배고픔", "satiety"], ["굶주림", "satiety"],
	["먹", "satiety"], ["음식", "satiety"], ["빈혈", "blood"], ["사혈", "blood"], ["의심", "suspicion"], ["다쳐", "repair"], ["일", "craft"],
	["여관", "house"], ["집", "house"], ["막", "house"], ["저택", "house"], ["우물", "house"], ["헤어", "heart"], ["연인", "heart"], ["부부", "heart"], ["고백", "heart"]]


# ── 얼굴 · 그림 ───────────────────────────────────────

static var _heads: Dictionary = {}


## 머리만 (작은 칸에서도 누구인지 보이게)
static func head(p: Dictionary) -> Texture2D:
	var tex: Texture2D = PixelArt.servant(int(p.get("id", 0)), String(p.get("gender", "")))
	if tex == null:
		return null
	if not _heads.has(tex):
		var crop := AtlasTexture.new()
		crop.atlas = tex
		crop.region = HEAD_REGION
		_heads[tex] = crop
	return _heads[tex]


## 이름 뒤 「♂」 · 「♀」 (성별 값이 없으면 "")
static func sex(p: Dictionary) -> String:
	return String({"m": "♂", "f": "♀"}.get(p.get("gender", ""), ""))


## 이 건물에서 나오는 것의 그림 (나무 · 생선 …), 없으면 그 일의 그림
static func building_icon(t: TerritoryLogic, b: Dictionary) -> Texture2D:
	var res: String = String(t.rules.produce_res.get(b.get("id", ""), ""))
	if res != "":
		return DayKit.goods(res)
	var skill: String = String(ResidentBook.SKILL_FOR.get(b.get("id", ""), ""))
	if skill != "":
		return LordLook.icon(String(SKILL_ICONS[skill]))
	return LordLook.icon(String(KIND_ICONS.get(TerritoryLogic.building_data(b.id).slot_kind(), "house"))) if not b.is_empty() else LordLook.icon("fatigue")


## 앉은 일터 ({} = 일이 없음)
static func work_of(t: TerritoryLogic, p: Dictionary) -> Dictionary:
	return t.by_uid(int(p.get("work_pref", 0))) if int(p.get("work_pref", 0)) != 0 else {}


## 지금 하는 일 한 줄: 「식당에서 일함」 · 「일이 없음」
static func job_line(t: TerritoryLogic, p: Dictionary) -> String:
	var at: Dictionary = work_of(t, p)
	return "일이 없음" if at.is_empty() else "%s에서 일함" % TerritoryLogic.building_data(at.id).display_name


# ── 먼저 봐야 할 일 ───────────────────────────────────

## 이 사람의 걱정거리, 급한 것부터: [{id, text, why, icon, tint}]. 없으면 빈 목록
static func troubles(t: TerritoryLogic, p: Dictionary) -> Array[Dictionary]:
	var book: ResidentBook = t.book
	var r: TerritoryRules = t.rules
	var list: Array[Dictionary] = []
	var add := func(id: String, text: String, why: String, icon: Texture2D, tint: Color) -> void:
		list.append({"id": id, "text": text, "why": why, "icon": icon, "tint": tint})
	var att: String = book.attitude_now(p)
	if att == "leaving":
		add.call("leaving", "떠날 마음", "기분이 바닥이라 곧 떠나려 해요", LordLook.icon("heart"), CozyTheme.PINK)
	if t.secret != null and t.secret.is_shut(p):
		add.call("shut", "겁에 질림", "겁에 질려 오늘은 일을 못 해요. 내일은 다시 나와요", PixelArt.texture("ui", "scared_mark"), CozyTheme.LILAC)
	if t.wages != null and t.wages.striking(p):
		add.call("strike", "태업", "품삯이 밀려 일을 안 해요", LordLook.icon("gold"), CozyTheme.PINK)
	if int(p.get("home", 0)) == 0:
		add.call("homeless", "노숙", "잘 집이 없어 바닥에서 자요", LordLook.icon("house"), CozyTheme.PINK)
	if book.is_hurt(p):
		add.call("hurt", "다침", "다쳐서 나을 때까지 일을 못 해요", LordLook.icon("repair"), CozyTheme.PINK)
	var hunger: int = t.hunger_stage(p)
	if hunger > 0:
		add.call("hungry", "굶주림" if hunger >= 2 else "배고픔", WorkReport.hunger_tip(t, p), LordLook.icon("satiety"), CozyTheme.PINK if hunger >= 2 else CozyTheme.PEACH)
	if not book.can_rest_work(p):
		add.call("tired", "쓰러짐" if bool(p.get("down", false)) else "너무 지침", "지쳐서 쉬어야 해요 (피로 %d)" % int(p.fatigue), LordLook.icon("fatigue"), CozyTheme.PEACH)
	if int(p.blood_vol) <= r.anemia_threshold:
		add.call("anemia", "심한 빈혈" if int(p.blood_vol) <= r.severe_anemia_threshold else "빈혈", "피가 모자라요 (혈액량 %d)" % int(p.blood_vol), LordLook.icon("blood"), CozyTheme.PINK)
	if att == "grudge":
		add.call("grudge", "원망", "영주를 원망해요", LordLook.icon("heart"), CozyTheme.PINK)
	elif att == "scared":
		add.call("scared", "겁먹음", "영주를 무서워해요", LordLook.icon("heart"), CozyTheme.LILAC)
	return list


## 걱정거리 띠: 그림 · 까닭 한 줄 · 바로 고치는 단추 (고칠 것이 있을 때만). 걱정이 없으면 null
static func trouble_strip(scene: TerritoryScene, p: Dictionary, size: int) -> Control:
	var list: Array[Dictionary] = troubles(scene.terr, p)
	if list.is_empty():
		return null
	var col := DayKit.column(4)
	col.name = "PersonTrouble"
	for worry: Dictionary in list.slice(0, 2):
		var box := PanelContainer.new()
		box.add_theme_stylebox_override("panel", CozyTheme.tile(worry.tint, CozyTheme.edge(worry.tint), 6.0))
		var line := DayKit.row(6)
		box.add_child(line)
		line.add_child(DayKit.picture(worry.icon, 16.0))
		var words: Label = DayKit.text(String(worry.why), size, CozyTheme.INK, 120.0)
		words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		line.add_child(words)
		var fix: Button = fix_button(scene, p, String(worry.id), size)
		if fix != null:
			line.add_child(fix)
		col.add_child(box)
	return col


## 걱정을 바로 더는 단추 (없으면 null): 노숙 → 빈 침대로 · 집 짓기, 빈혈 → 사혈 빼기
static func fix_button(scene: TerritoryScene, p: Dictionary, id: String, size: int) -> Button:
	var t: TerritoryLogic = scene.terr
	var words: String = ""
	var act: Callable
	if id == "homeless":
		if t.free_adult_beds() > 0:
			words = "빈 침대로"
			act = func() -> void:
				if give_bed(t, p):
					scene.prompt.text = "%s: %s에 들어갔어요." % [p.name, t.home_name(t.by_uid(int(p.home)))]
				scene.refresh()
		else:
			words = "집 짓기"
			act = open_homes.bind(scene)
	elif id == "anemia" and String(p.get("donate", "")) != "exclude":
		words = "사혈 빼기"
		act = func() -> void:
			p.donate = "exclude"
			scene.prompt.text = "%s: 이제 사혈을 받지 않아요." % p.name
			scene.refresh()
	if words == "":
		return null
	var b: Button = DayKit.button(words, "plain", act, "Fix_" + id)
	b.add_theme_font_size_override("font_size", size)
	b.custom_minimum_size.y = 28
	b.disabled = scene.day_done
	CozyTheme.style_button(b, CozyTheme.PAPER, 5.0)
	return b


## 기분이 가장 나아지는 빈 침대로. 빈 침대가 없으면 false
static func give_bed(t: TerritoryLogic, p: Dictionary) -> bool:
	var best: int = 0
	var most: int = -999
	for uid: int in t.book.home_options(p):
		var gain: int = int(t.book.home_mood_preview(p, uid).mood)
		if gain > most:
			most = gain
			best = uid
	return best != 0 and t.book.set_home(p, best)


static func open_homes(scene: TerritoryScene) -> void:
	scene.close_selection()
	scene.open_build_chip("house")


# ── 기분 ──────────────────────────────────────────────

## 막대 색: 그 막대의 단계 (좋음 초록 → 나쁨 빨강)
static func stage_color(book: ResidentBook, key: String, value: int) -> Color:
	return [Color("6fb45f"), Color("e9b13a"), Color("ec8a3a"), CozyTheme.BAD][clampi(book.bar_stage(key, value), 0, 3)]


## 기분 막대 (이름 Bar)
static func mood_bar(book: ResidentBook, mood: int, height: float = 8.0) -> ProgressBar:
	var bar: ProgressBar = DayKit.bar(mood, 100.0, stage_color(book, "mood", mood), height)
	bar.name = "Bar"
	return bar


static func reason_icon(words: String) -> Texture2D:
	for entry: Array in REASON_ICONS:
		if words.contains(String(entry[0])):
			return LordLook.icon(String(entry[1]))
	return LordLook.icon("star")


## 기분의 까닭 줄들 [그림] 까닭 … +3: 나쁜 것 먼저, 그다음 좋은 것 (큰 것부터). most = 줄 수 (넘치면 「그 밖에 n가지」)
static func reason_rows(reasons: Array[Dictionary], size: int, most: int) -> VBoxContainer:
	var col := DayKit.column(2)
	col.name = "MoodReasons"
	var list: Array = reasons.filter(func(r: Dictionary) -> bool: return int(r.value) != 0)
	list.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if (int(a.value) < 0) != (int(b.value) < 0):
			return int(a.value) < 0
		return absi(int(a.value)) > absi(int(b.value)))
	if list.is_empty():
		col.add_child(DayKit.text("특별한 일 없음", size, CozyTheme.INK2))
	for r: Dictionary in list.slice(0, most):
		var line := DayKit.row(6)
		line.add_child(DayKit.picture(reason_icon(String(r.text)), 16.0))
		var words: Label = DayKit.text(String(r.text), size, CozyTheme.INK, 120.0)
		words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		line.add_child(words)
		line.add_child(DayKit.text(("%+d" % int(r.value)).replace("-", "−"), size, CozyTheme.GOOD if int(r.value) > 0 else CozyTheme.BAD))
		col.add_child(line)
	if list.size() > most:
		col.add_child(DayKit.text("그 밖에 %d가지" % (list.size() - most), size, CozyTheme.INK2))
	return col


# ── 딱지 ──────────────────────────────────────────────

static func badge(words: String, tint: Color, size: int, tip: String = "", icon: Texture2D = null) -> PanelContainer:
	var panel: PanelContainer = DayKit.badge(words, tint)
	var label: Label = panel.get_child(0)
	label.add_theme_font_size_override("font_size", size)
	if icon != null:
		panel.remove_child(label)
		var line := DayKit.row(4)
		line.mouse_filter = Control.MOUSE_FILTER_IGNORE
		line.add_child(DayKit.picture(icon, 16.0))
		line.add_child(label)
		panel.add_child(line)
	panel.tooltip_text = tip
	return panel


static func trait_tint(id: String) -> Color:
	return CozyTheme.MINT if GOOD_TRAITS.has(id) else (CozyTheme.PINK if BAD_TRAITS.has(id) else CozyTheme.PAPER2)


## 재주 + 특성 딱지 한 줄 (재주는 노랑, 특성은 좋으면 초록 · 나쁘면 분홍). 설명은 툴팁
static func traits_row(book: ResidentBook, p: Dictionary, size: int) -> HFlowContainer:
	var flow := HFlowContainer.new()
	flow.name = "PersonTraits"
	flow.add_theme_constant_override("h_separation", 4)
	flow.add_theme_constant_override("v_separation", 4)
	for key: String in p.get("skills", {}):
		if int(p.skills[key]) > 0:
			flow.add_child(badge("%s %s" % [book.table.skills.get(key, key), "★".repeat(int(p.skills[key]))], CozyTheme.LEMON, size, "솜씨: 이 일을 맡기면 별이 많을수록 빨라요", LordLook.icon(String(SKILL_ICONS.get(key, "star")))))
	for id: String in p.get("traits", []):
		flow.add_child(badge(book.table.trait_name(id), trait_tint(id), size, book.table.trait_desc(id)))
	if book.likes_alone(p):
		flow.add_child(badge(ResidentBook.SOLO_TEXT, CozyTheme.PAPER2, size, "다른 사람과 같이 사는 집에서는 기분이 덜 좋아요"))
	return flow


# ── 어울리는 일터 ─────────────────────────────────────

## 지금 앉힐 수 있는 일터, 잘하는 것부터 (건물 종류마다 하나, 지금 일터는 뺌): [{b, power, stars}]
static func best_places(t: TerritoryLogic, p: Dictionary) -> Array[Dictionary]:
	var best: Dictionary = {}
	for b: Dictionary in t.buildings:
		if TerritoryLogic.building_data(b.id).slot_kind() == "" or int(b.get("days_left", 0)) > 0 or int(b.uid) == int(p.get("work_pref", 0)) or t.book.free_seats(b) <= 0:
			continue
		var skill: String = String(ResidentBook.SKILL_FOR.get(b.id, ""))
		var entry: Dictionary = {"b": b, "power": t.book.star_speed(p, skill, b), "stars": int((p.get("skills", {}) as Dictionary).get(skill, 0)) if skill != "" else 0, "empty": t.book.sent_to(int(b.uid)).is_empty()}
		if not best.has(b.id) or (entry.empty and not best[b.id].empty):
			best[b.id] = entry
	var list: Array[Dictionary] = []
	list.assign(best.values())
	list.sort_custom(func(x: Dictionary, y: Dictionary) -> bool:
		if int(x.stars) != int(y.stars):
			return int(x.stars) > int(y.stars)
		if not is_equal_approx(float(x.power), float(y.power)):
			return float(x.power) > float(y.power)
		if bool(x.empty) != bool(y.empty):
			return bool(x.empty)  # 아무도 없어 멈춘 곳 먼저
		return int(x.b.uid) < int(y.b.uid))
	return list


## 일터 카드 셋 (누르면 바로 앉음): 건물 그림 · 이름 · 까닭 (「벌목 ★★ +50%」 · 「멈춰 있음」 · 「빈 칸 2」)
static func place_cards(scene: TerritoryScene, p: Dictionary, size: int, done: Callable) -> Control:
	var t: TerritoryLogic = scene.terr
	var row := DayKit.row(6)
	row.name = "PlaceCards"
	var why: String = t.book.pick_block_reason(p)
	for entry: Dictionary in best_places(t, p).slice(0, 3):
		var b: Dictionary = entry.b
		var data: BuildingData = TerritoryLogic.building_data(b.id)
		var card: Button = DayKit.pick_card(false, func() -> void:
			if t.book.seat_by_hand(p, int(b.uid)):
				scene.prompt.text = "%s: %s에 앉았어요." % [p.name, data.display_name]
			done.call(), "Place_%d" % int(b.uid), CozyTheme.PAPER2)
		card.custom_minimum_size = Vector2(0, 88)
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.disabled = scene.day_done or why != ""
		var fits: bool = int(entry.stars) > 0
		card.tooltip_text = why if why != "" else "누르면 여기서 일해요 · 빈 칸 %d" % t.book.free_seats(b)
		if fits:
			CozyTheme.style_button(card, CozyTheme.MINT.lerp(CozyTheme.PAPER, 0.35), 8.0)
		var col := DayKit.column(1)
		col.alignment = BoxContainer.ALIGNMENT_CENTER
		col.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 3)
		card.add_child(col)
		var pic: TextureRect = DayKit.picture(PixelArt.td_of(b), 44.0)
		pic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		col.add_child(pic)
		var gain: int = roundi((float(entry.power) - 1.0) * 100.0)
		var about: String = "빈 칸 %d" % t.book.free_seats(b)
		if fits:
			about = "★".repeat(int(entry.stars)) + (" +%d%%" % gain if gain > 0 else " 맞음")
		elif bool(entry.empty):
			about = "멈춰 있음"
		for words: Array in [[data.display_name, CozyTheme.INK], [about, CozyTheme.GOOD if fits else (CozyTheme.ROSE if bool(entry.empty) else CozyTheme.INK2)]]:
			var label: Label = DayKit.text(String(words[0]), size, words[1])
			label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			label.clip_text = true
			col.add_child(label)
		if card.disabled:
			col.modulate.a = 0.5
		DayKit.let_through(card)
		row.add_child(card)
	if row.get_child_count() == 0:
		row.add_child(DayKit.text("다른 일터는 빈 칸이 없어요", size, CozyTheme.INK2))
	return row


# ── 오른쪽 상태창 (영지민 · 동료가 같은 뼈대, 건물 창과 같은 폭) ──

## 머리: 사진 · 이름 줄 · 「● 지금 하는 일」 · 덧붙임 … ✕. [머리, 글 상자, 이름 줄]을 돌려줌
static func side_head(scene: TerritoryScene, photo: Control, title: String, doing: String, color: Color, doing_name: String) -> Array:
	scene.side_box.custom_minimum_size.x = BuildingPanel.WIDE
	scene.select_close.visible = false
	var line: HBoxContainer = DayKit.row(10)
	line.name = "PersonHead"
	line.add_child(photo)
	var col: VBoxContainer = DayKit.column(1)
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	line.add_child(col)
	var first: HBoxContainer = DayKit.row(6)
	col.add_child(first)
	first.add_child(DayKit.text(title, SIDE_HEAD))
	var now: Label = DayKit.text("● " + doing, SIDE_BODY, color, 120.0)
	now.name = doing_name
	col.add_child(now)
	var shut: Button = DayKit.button("✕", "plain", scene.close_selection, "PersonClose")
	shut.tooltip_text = "닫기 (Esc · 빈 땅 클릭)"
	shut.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	shut.custom_minimum_size = Vector2(28, 28)
	shut.add_theme_font_size_override("font_size", SIDE_BODY)
	CozyTheme.style_button(shut, CozyTheme.PAPER2, 3.0)
	line.add_child(shut)
	return [line, col, first]


static func rule() -> ColorRect:
	var line := ColorRect.new()
	line.color = CozyTheme.LINE
	line.custom_minimum_size = Vector2(0, 1)
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return line


## 「▸ 자세히」: 접어 둔 것 (펼침은 key로 기억). 안에 넣을 상자를 돌려줌
static func fold(scene: TerritoryScene, title: String, key: String) -> VBoxContainer:
	var open: bool = scene.pref(key, false)
	scene.side_box.add_child(rule())
	var head: Button = DayKit.button(("▾ " if open else "▸ ") + title, "plain", func() -> void:
		scene.set_pref(key, not scene.pref(key, false))
		scene.refresh(), "Fold_" + key)
	head.alignment = HORIZONTAL_ALIGNMENT_LEFT
	head.custom_minimum_size.y = 24
	head.add_theme_font_size_override("font_size", SIDE_BODY)
	for state: String in ["normal", "hover", "pressed"]:
		head.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	scene.side_box.add_child(head)
	var body: VBoxContainer = DayKit.column(6)
	body.visible = open
	scene.side_box.add_child(body)
	return body


## 맨 아래 고정 단추 (스크롤 밖): 보통 단추는 작게, main은 남은 폭 전부 초록
static func foot_button(scene: TerritoryScene, words: String, tint: Color, act: Callable, node_name: String, main: bool = false) -> Button:
	scene.select_foot.visible = true
	var b: Button = DayKit.button(words, "plain", act, node_name)
	foot_look(b, tint, main)
	scene.select_foot.add_child(b)
	return b


static func foot_look(b: Button, tint: Color, main: bool) -> void:
	b.custom_minimum_size = Vector2(0, 34)
	b.add_theme_font_size_override("font_size", SIDE_HEAD if main else SIDE_BODY)
	CozyTheme.style_button(b, CozyTheme.GO if main and tint == CozyTheme.MINT else tint, 6.0)
	if main:
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL


## [그림] 이름 ▬▬▬ 글
static func stat_line(icon: String, title: String, value: int, color: Color, words: String, tip: String = "", node_name: String = "") -> HBoxContainer:
	var line: HBoxContainer = DayKit.row(6)
	line.tooltip_text = tip
	line.mouse_filter = Control.MOUSE_FILTER_PASS
	line.add_child(DayKit.picture(LordLook.icon(icon), 16.0))
	var key: Label = DayKit.text(title, DayKit.NOTE, CozyTheme.INK2)
	key.custom_minimum_size.x = 42
	line.add_child(key)
	line.add_child(DayKit.bar(value, 100.0, color, 8.0))
	var number: Label = DayKit.text(words, DayKit.NOTE)
	number.custom_minimum_size.x = 74
	if node_name != "":
		number.name = node_name
	line.add_child(number)
	return line


## 몸 상태 세 줄: 포만감 · 피로 · 혈액량 (값 + 단계 이름)
static func body_lines(book: ResidentBook, p: Dictionary) -> VBoxContainer:
	var col: VBoxContainer = DayKit.column(3)
	for entry: Array in [["satiety", "포만감", "satiety", int(p.satiety)], ["fatigue", "피로", "fatigue", int(p.fatigue)], ["blood_vol", "혈액량", "blood", int(p.blood_vol)]]:
		var value: int = entry[3]
		col.add_child(stat_line(String(entry[2]), String(entry[1]), value, stage_color(book, String(entry[0]), value),
			("%d %s" % [value, book.bar_stage_text(String(entry[0]), value)]).strip_edges(), "%s %d / 100" % [entry[1], value], "BarStage_" + String(entry[0])))
	return col
