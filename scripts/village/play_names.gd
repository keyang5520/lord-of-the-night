## 잃은 이름 찾기 화면 (C-322): 망령의 말 + 묘비 셋. 묘비를 누르면 크게 읽고, [이 무덤이다]로 고름
class_name PlayNames
extends PlayWindow

const STONE := Vector2(196, 230)


func _show_start() -> void:
	_clear()
	_head()
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	_box.add_child(row)
	for i in 3:
		var card := Button.new()
		card.name = "Stone%d" % i
		card.focus_mode = Control.FOCUS_NONE
		card.custom_minimum_size = STONE
		card.draw.connect(func() -> void: _draw_stone(card, card.size))
		card.add_child(_epitaph(_game().stone(i), 14, Rect2(34, 66, STONE.x - 68, 120)))
		card.pressed.connect(_read.bind(i))
		row.add_child(card)
	_text("묘비를 누르면 크게 읽습니다.", 14, INK_DIM)
	_button("NamesQuit", "그만둔다", func() -> void:
		_game().quit()
		_finish())


func _head() -> void:
	_text("잃은 이름 찾기 — %d / %d" % [VillageNames.found(_game().village.night) + 1, (_game().village.data.play_data.ghosts as Array).size()], 20, GOLD)
	_text("「%s」" % String(_game().ghost.say), 17, Color("c9c0ff"))


func _read(i: int) -> void:
	_clear()
	_head()
	var big := Control.new()
	big.name = "StoneBig"
	big.custom_minimum_size = Vector2(440, 236)
	big.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	big.draw.connect(func() -> void: _draw_stone(big, big.size))
	big.add_child(_epitaph(_game().stone(i), 21, Rect2(70, 70, 300, 120)))
	_box.add_child(big)
	_button("StonePick", "이 무덤이다", func() -> void:
		_game().pick(i)
		_finish())
	_button("StoneBack", "다른 묘비를 본다", _show_start)


func _finish() -> void:
	_show_result("잃은 이름 찾기", "회랑으로 돌아간다")


func _epitaph(text: String, font: int, rect: Rect2) -> Label:
	var l := Label.new()
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART  # 크기보다 먼저 (나중에 켜면 한 줄 너비로 늘어남)
	l.custom_minimum_size = rect.size
	l.position = rect.position
	l.text = text
	l.size = rect.size
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", font)
	l.add_theme_color_override("font_color", Color("2a2440"))
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


## 도트 묘비: 둥근 머리 (계단) + 몸 + 이끼 + 촛불
func _draw_stone(c: Control, area: Vector2) -> void:
	var w: float = area.x - 40.0
	var x: float = 20.0
	var bottom: float = area.y - 22.0
	for step: Array in [[40.0, 10.0], [22.0, 18.0], [10.0, 30.0], [0.0, 46.0]]:
		c.draw_rect(Rect2(x + step[0] - 4, step[1] - 4, w - step[0] * 2 + 8, bottom - step[1] + 4), Color("1c1830"))
	for step: Array in [[40.0, 10.0], [22.0, 18.0], [10.0, 30.0], [0.0, 46.0]]:
		c.draw_rect(Rect2(x + step[0], step[1], w - step[0] * 2, bottom - step[1]), Color("a8a2d0"))
	c.draw_rect(Rect2(x, 50, 6, bottom - 50), Color("dcd8f4"))
	c.draw_rect(Rect2(x + w - 8, 50, 8, bottom - 50), Color("6a6498"))
	for i in 5:
		c.draw_rect(Rect2(x + 6 + i * w / 5.0, bottom - 8 - (i % 3) * 4, w / 8.0, 8 + (i % 3) * 4), Color("4f7a58"))
	c.draw_rect(Rect2(8, bottom, area.x - 16, 14), Color("4a3a4a"))
	c.draw_rect(Rect2(area.x / 2 - 4, bottom - 6, 8, 14), Color("fff4dc"))
	c.draw_rect(Rect2(area.x / 2 - 3, bottom - 16, 6, 10), Color("ffc44d"))


func _game() -> VillageNames:
	return play as VillageNames
