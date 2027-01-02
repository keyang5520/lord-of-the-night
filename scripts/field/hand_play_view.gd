class_name HandPlayView
extends VBoxContainer
## 짧은 손놀이의 화면 (규칙은 HandPlay): 장면 그림 위에서 누르고 · 맞추고 · 뗌. 끝나면 finished(점수 0~1).
## 마우스만으로 다 되고, 바늘 · 누르기 놀이는 ui_accept로도. [건너뛰기] = 기본 양 그대로

signal finished(score: float)

const GOLD: Color = Color("ffe08a")
const INK: Color = Color("1a1420")
const SOUNDS: Dictionary = {"pick": "c_paper", "strike": "build_hammer", "lock": "door_bolt", "hold": "blood_drain", "tie": "chain_drag"}
## 끝난 뒤 결과를 보여 주는 시간
const LINGER: float = 0.8

var play: HandPlay
var land: String = "west"
var _stage := Control.new()
var _bar := Control.new()
var _line := Label.new()
var _spots: PackedVector2Array = []
var _flash: float = 0.0
var _flash_good: bool = false
var _flash_at: Vector2 = Vector2.ZERO
var _linger: float = -1.0
var _done: bool = false
var _sound := AudioStreamPlayer.new()


func _init(p_play: HandPlay, p_land: String, title: String) -> void:
	name = "HandPlay"
	play = p_play
	land = p_land if PinPicture.LANDS.has(p_land) else "west"
	add_theme_constant_override("separation", 6)
	var head := Label.new()
	head.name = "HandPlayTitle"
	head.text = title
	NightMapArt.set_font(head, 15)
	head.add_theme_color_override("font_color", GOLD)
	add_child(head)
	_line.name = "HandPlayLine"
	_line.text = play.guide()
	NightMapArt.set_font(_line, 15)
	add_child(_line)
	_bar.custom_minimum_size = Vector2(PinPicture.WIDE.x, 8)
	_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bar.draw.connect(_paint_bar)
	add_child(_bar)
	_stage.name = "HandPlayStage"
	_stage.custom_minimum_size = PinPicture.WIDE + Vector2(0, 40)
	_stage.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_stage.clip_contents = true
	_stage.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_stage.draw.connect(_paint)
	_stage.gui_input.connect(_touch)
	add_child(_stage)
	var skip := Button.new()
	skip.name = "HandPlaySkip"
	skip.text = "건너뛰기 (기본만 챙김)"
	skip.focus_mode = Control.FOCUS_NONE
	skip.size_flags_horizontal = Control.SIZE_SHRINK_END
	skip.pressed.connect(_finish.bind(0.0))
	add_child(skip)
	add_child(_sound)
	var box: Vector2 = _stage.custom_minimum_size
	if play.kind == "tie":
		for i in play.need:
			_spots.append(Vector2(box.x * 0.66 + (52.0 if i % 2 == 0 else -52.0), 58.0 + i * 30.0))
	else:
		for i in HandPlay.SPOTS:
			_spots.append(Vector2(box.x * (0.34 + 0.095 * i), box.y * (0.52 if i % 2 == 0 else 0.84)))


func _process(delta: float) -> void:
	if _done:
		return
	_flash = maxf(_flash - delta, 0.0)
	if _linger >= 0.0:
		_linger -= delta
		if _linger <= 0.0:
			_finish(play.score())
			return
	else:
		var was: int = play.hits
		var held: bool = play.holding
		play.tick(delta)
		if held and not play.holding and play.hits == was:  # 넘침
			_mark(false, _stage.size / 2.0)
		if play.over:
			_line.text = play.praise()
			_linger = LINGER
	_bar.queue_redraw()
	_stage.queue_redraw()


func _touch(event: InputEvent) -> void:
	var mouse := event as InputEventMouseButton
	if mouse == null or mouse.button_index != MOUSE_BUTTON_LEFT:
		return
	accept_event()
	if mouse.pressed:
		_press(mouse.position)
	else:
		_release()


func _unhandled_input(event: InputEvent) -> void:
	if play.kind in ["pick", "tie"] or event.is_echo():
		return
	if event.is_action_pressed("ui_accept"):
		get_viewport().set_input_as_handled()
		_press(_stage.size / 2.0)
	elif event.is_action_released("ui_accept"):
		_release()


func _press(at: Vector2) -> void:
	if play.over:
		return
	var i: int = -1
	if play.kind in ["pick", "tie"]:
		var best: float = 34.0
		for k in _spots.size():
			if _spots[k].distance_to(at) < best:
				best = _spots[k].distance_to(at)
				i = k
		if i < 0:
			return
		at = _spots[i]
	var ready: bool = play.stun <= 0.0
	var good: bool = play.press(i)
	if play.kind != "hold" and ready:
		_mark(good, at)


func _release() -> void:
	if play.holding:
		_mark(play.release(), _stage.size / 2.0)


func _mark(good: bool, at: Vector2) -> void:
	_flash = 0.3
	_flash_good = good
	_flash_at = at
	if DisplayServer.get_name() == "headless" or GameSettings.now.sfx_volume <= 0.001:
		return
	var path: String = "res://assets/audio/sfx/%s.wav" % (String(SOUNDS[play.kind]) if good else "ui_cancel")
	if ResourceLoader.exists(path):
		_sound.stream = load(path)
		_sound.volume_db = linear_to_db(GameSettings.now.sfx_volume) - 6.0
		_sound.pitch_scale = 1.0 + 0.06 * play.hits
		_sound.play()


func _finish(score: float) -> void:
	if _done:
		return
	_done = true
	finished.emit(score)


# ── 그리기 ────────────────────────────────────────────

func _paint_bar() -> void:
	_bar.draw_rect(Rect2(Vector2.ZERO, _bar.size), INK)
	_bar.draw_rect(Rect2(Vector2(1, 1), Vector2((_bar.size.x - 2.0) * play.left / play.seconds, _bar.size.y - 2.0)), GOLD if play.left > 2.0 else Color("e0695a"))


func _paint() -> void:
	var c: Control = _stage
	PinPicture.backdrop(c, land, c.size)
	match play.kind:
		"pick":
			_paint_pick(c)
		"strike":
			_paint_strike(c)
		"lock":
			_paint_lock(c)
		"hold":
			_paint_hold(c)
		"tie":
			_paint_tie(c)
	PinPicture.lord(c, Vector2(c.size.x * 0.13, c.size.y * 0.95), 3.5)
	for i in play.need:  # 맞힌 수: 오른쪽 위 작은 금빛 칸
		var box := Rect2(Vector2(c.size.x - 20.0 - (play.need - 1 - i) * 20.0, 10), Vector2(14, 14))
		c.draw_rect(box.grow(2.0), INK)
		c.draw_rect(box, GOLD if i < play.hits else Color(1, 1, 1, 0.15))
	if _flash > 0.0:
		var t: float = 1.0 - _flash / 0.3
		c.draw_arc(_flash_at, 16.0 + 26.0 * t, 0, TAU, 24, Color(GOLD if _flash_good else Color("e0695a"), 1.0 - t), 4.0)
	if play.over:
		c.draw_rect(Rect2(0, c.size.y / 2.0 - 22.0, c.size.x, 44), Color(INK, 0.75))
		c.draw_string(NightMapArt.font(30), Vector2(0, c.size.y / 2.0 + 11.0), play.praise(), HORIZONTAL_ALIGNMENT_CENTER, c.size.x, 30, GOLD)


func _paint_pick(c: Control) -> void:
	var file: String = {"hare": "night_map/pins/hare", "paper": "battle/props/a2_good_faded_scripture", "coin": "icons/gold", "grain": "battle/props/a2_good_grain"}.get(play.look, "icons/herb")
	var tex: Texture2D = PinPicture.art(file)
	for i in _spots.size():
		var at: Vector2 = _spots[i]
		var on: bool = i == play.lit and not play.over
		if on:
			var beat: float = 0.5 + 0.5 * sin(play.left * 9.0)
			c.draw_circle(at, 30.0, Color(GOLD, 0.18 + 0.12 * beat))
			c.draw_arc(at, 30.0, 0, TAU, 28, GOLD, 2.0)
		if play.look == "hare":  # 숨은 풀숲, 나온 토끼
			if on:
				PinPicture.sprite(c, tex, at + Vector2(0, 18), 3.0, i % 2 == 0)
			else:
				for k in 5:
					c.draw_line(at + Vector2(-14 + k * 7, 18), at + Vector2(-18 + k * 9, 2 - (k % 2) * 6), Color("2f5a3c"), 4.0)
		elif tex != null:
			var s: Vector2 = Vector2(tex.get_size()) * (3.0 if on else 2.0)
			c.draw_texture_rect(tex, Rect2((at - s / 2.0).round(), s), false, Color.WHITE if on else Color(0.5, 0.5, 0.65, 0.8))


func _paint_strike(c: Control) -> void:
	var at := Vector2(c.size.x * 0.56, c.size.y * 0.66)
	PinPicture.sprite(c, PinPicture.art("village/wlog" if play.look == "log" else "village/ore"), at + Vector2(-3.0 if _flash > 0.2 else 0.0, 0), 5.0)
	var track := Rect2(c.size.x * 0.3, c.size.y - 42.0, c.size.x * 0.62, 20)
	c.draw_rect(track.grow(3.0), INK)
	c.draw_rect(track, Color("3a3552"))
	c.draw_rect(Rect2(track.position + Vector2(track.size.x * (play.zone - play.zone_wide / 2.0), 0), Vector2(track.size.x * play.zone_wide, track.size.y)), GOLD)
	var x: float = roundf(track.position.x + track.size.x * play.needle)
	c.draw_rect(Rect2(x - 4.0, track.position.y - 8.0, 8, track.size.y + 16.0), INK)
	c.draw_rect(Rect2(x - 2.0, track.position.y - 6.0, 4, track.size.y + 12.0), Color.WHITE)


func _paint_lock(c: Control) -> void:
	PinPicture.sprite(c, PinPicture.art("night_map/pins/chest_open" if play.over and play.score() >= 1.0 else "night_map/pins/chest"), Vector2(c.size.x * 0.4, c.size.y * 0.9), 5.0)
	var mid := Vector2(c.size.x * 0.74, c.size.y * 0.54)
	c.draw_circle(mid, 72.0, INK)
	c.draw_circle(mid, 68.0, Color("6b5a3a"))
	c.draw_circle(mid, 52.0, Color("3a3552"))
	var turn: float = -PI / 2.0
	c.draw_arc(mid, 60.0, turn + TAU * (play.zone - play.zone_wide / 2.0), turn + TAU * (play.zone + play.zone_wide / 2.0), 16, GOLD, 14.0)
	var way: Vector2 = Vector2.from_angle(turn + TAU * play.needle)
	c.draw_line(mid, mid + way * 64.0, INK, 9.0)
	c.draw_line(mid, mid + way * 62.0, Color.WHITE, 4.0)
	c.draw_circle(mid, 9.0, INK)
	c.draw_circle(mid, 6.0, GOLD)


func _paint_hold(c: Control) -> void:
	PinPicture.sprite(c, PinPicture.art("night_map/pins/spring" if play.look == "spring" else "cellar/jar1"), Vector2(c.size.x * 0.5, c.size.y * 0.92), 5.0 if play.look == "spring" else 2.5)
	var tube := Rect2(c.size.x * 0.82, 40, 40, c.size.y - 62.0)
	c.draw_rect(tube.grow(4.0), INK)
	c.draw_rect(tube, Color("3a3552"))
	var tall: float = tube.size.y * minf(play.fill, 1.0)
	c.draw_rect(Rect2(tube.position + Vector2(0, tube.size.y - tall), Vector2(tube.size.x, tall)), Color("c4323e"))
	var low: float = tube.end.y - tube.size.y * (play.zone - play.zone_wide / 2.0)
	var high: float = tube.end.y - tube.size.y * (play.zone + play.zone_wide / 2.0)
	c.draw_rect(Rect2(tube.position.x, high, tube.size.x, low - high), Color(GOLD, 0.35))
	c.draw_rect(Rect2(tube.position.x - 6.0, high, tube.size.x + 12.0, low - high), GOLD, false, 2.0)


func _paint_tie(c: Control) -> void:
	PinPicture.sprite(c, PinPicture.art("characters/prisoners/rags2" if play.look == "free" else "enemies/bandit"), Vector2(c.size.x * 0.66, c.size.y * 0.94), 5.0)
	var rope: Color = Color("caa46a")
	for i in _spots.size() - 1:  # 묶을 때는 감기고, 풀 때는 걷힘
		var shown: bool = i + 1 < play.hits if play.look != "free" else i >= play.hits
		if shown:
			c.draw_line(_spots[i], _spots[i + 1], INK, 9.0)
			c.draw_line(_spots[i], _spots[i + 1], rope, 5.0)
	var knot: Texture2D = PinPicture.art("night_map/pins/knot")
	for i in _spots.size():
		var at: Vector2 = _spots[i]
		var now: bool = i == play.hits and not play.over
		c.draw_circle(at, 21.0, INK)
		c.draw_circle(at, 18.0, Color("3a3552") if i >= play.hits else Color("4f7d4a"))
		if now:
			c.draw_arc(at, 23.0 + 2.0 * sin(play.left * 9.0), 0, TAU, 24, GOLD, 3.0)
		if i < play.hits and knot != null:
			c.draw_texture_rect(knot, Rect2(at - Vector2(14, 10), Vector2(28, 20)), false)
		else:
			c.draw_string(NightMapArt.font(20), at + Vector2(-18, 8), str(i + 1), HORIZONTAL_ALIGNMENT_CENTER, 36, 20, GOLD if now else Color(1, 1, 1, 0.6))
