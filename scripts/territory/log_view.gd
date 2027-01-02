class_name LogView
extends RefCounted
## 「오늘의 기록」 창의 속 (territory_hud.open_log, screens.md): 거르기 칩 → 시각 · 종류 그림 · 한 줄, 새 것이 맨 위.
## 기록은 글만 남아 있으니 (scene.event_lines 「08:10 …」) 종류는 낱말을 보고 정함. 웹으로 치면 필터가 달린 로그 목록.

## 종류: [id, 이름, 그림, 이 낱말이 있으면]. 위에서부터 처음 맞는 것
const KINDS: Array[Array] = [
	["quest", "의뢰", "orders", ["의뢰", "부탁", "새 이야기", "서브", "퀘스트", "쪽지", "손님방"]],
	["danger", "위험", "suspicion", ["의심", "감찰", "교단", "습격", "전투", "침입", "다쳤", "도망", "죽", "불이", "남작", "굶"]],
	["money", "돈", "gold", ["금화", "세금", "샀", "팔았", "장부", "품삯", "헌금", "계약"]],
	["work", "마을 일", "repair", ["지었", "짓", "완성", "완공", "건설", "만들", "연구", "수확", "올렸", "레벨", "철거", "길을", "고쳤"]],
	["people", "사람", "servants", ["명", "사람", "왔", "떠났", "면접", "영지민", "말했", "「"]],
	["etc", "그 밖에", "menu", [""]],
]
## 마지막에 고른 거르기 ("" = 전체)
static var filter: String = ""


static func kind_of(line: String) -> Array:
	for k: Array in KINDS:
		if (k[3] as Array).any(func(word: String) -> bool: return line.contains(word)):
			return k
	return KINDS[-1]


## 그림 글자 (📌 ✦ …)를 뺀 글: 종류는 옆의 도트 그림이 알려 줌
static func clean(line: String) -> String:
	var out: String = ""
	for c in line:
		var code: int = c.unicode_at(0)
		if code < 0x2600 or (code > 0x27BF and code < 0x1F000 and code != 0xFE0F):
			out += c
	return out.strip_edges()


static func fill(hud: TerritoryHud, box: VBoxContainer) -> void:
	var lines: Array = hud.scene.event_lines.duplicate()
	lines.reverse()
	var count: Dictionary = {}
	for line: String in lines:
		var id: String = kind_of(line)[0]
		count[id] = int(count.get(id, 0)) + 1
	if filter != "" and not count.has(filter):
		filter = ""
	if count.size() > 1:
		var chips: HBoxContainer = DayKit.row(DayKit.TIGHT)
		chips.name = "LogChips"
		box.add_child(chips)
		_chip(hud, chips, "", "전체 %d" % lines.size(), null)
		for k: Array in KINDS:
			if count.has(k[0]):
				_chip(hud, chips, k[0], "%d" % count[k[0]], PixelArt.icon(k[2]), k[1])
	var rows: VBoxContainer = DayKit.column(6)
	var scroll: ScrollContainer = DayKit.scroll(rows)
	scroll.name = "LogScroll"
	scroll.size_flags_vertical = Control.SIZE_FILL
	box.add_child(scroll)
	if lines.is_empty():
		rows.add_child(DayKit.text("아직 아무 일도 없었습니다", DayKit.NOTE, CozyTheme.INK2))
	for line: String in lines:
		var kind: Array = kind_of(line)
		if filter == "" or filter == String(kind[0]):
			rows.add_child(_row(line, kind))
	scroll.custom_minimum_size = Vector2(TerritoryHud.LOG_TEXT_W + 16.0, clampf(rows.get_combined_minimum_size().y, 24.0, 320.0))
	scroll.set_meta("full_height", scroll.custom_minimum_size.y)


static func _row(line: String, kind: Array) -> HBoxContainer:
	var row: HBoxContainer = DayKit.row(6)
	var time: Label = DayKit.text(line.get_slice(" ", 0), DayKit.NOTE, CozyTheme.INK3)
	time.custom_minimum_size.x = 38.0
	row.add_child(time)
	var pic: TextureRect = DayKit.picture(PixelArt.icon(kind[2]), 18.0)
	row.add_child(pic)
	row.add_child(QuestLook.words(clean(line.substr(line.find(" ") + 1)), DayKit.NOTE, CozyTheme.INK, TerritoryHud.LOG_TEXT_W - 80.0))
	for part: Control in [time, pic]:
		part.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	return row


static func _chip(hud: TerritoryHud, chips: HBoxContainer, id: String, words: String, art: Texture2D, tip: String = "모두 보기") -> void:
	var b: Button = DayKit.button(words, "tab", func() -> void:
		filter = id
		hud.refill_popup(), "LogChip_" + (id if id != "" else "all"))
	b.toggle_mode = true
	b.set_pressed_no_signal(filter == id)
	b.icon = art
	b.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	b.add_theme_constant_override("icon_max_width", 18)
	b.add_theme_font_size_override("font_size", DayKit.NOTE)
	b.custom_minimum_size = Vector2(0, 30)
	b.tooltip_text = tip
	chips.add_child(b)
