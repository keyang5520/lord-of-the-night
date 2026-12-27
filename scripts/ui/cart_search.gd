class_name CartSearch
extends Control
## 남작의 마차 뒤지기 (C-308, 7일 밤): 창가에 선 남작의 등불 빛이 마차 위를 오감. 가방 · 바닥 · 등불을 누르고 있으면 뒤지고, 빛이 오면 손을 떼고 어둠에 숨음.
## 끝나면 ended (찾은 것 id들, 들킨 횟수). 값은 baron_rules.tres

signal ended(found: Array[String], caught: int)

const WIDE: Vector2 = Vector2(560, 300)
## [id, 이름, 자리 (가운데)]
const SPOTS: Array[Array] = [["orders", "가방", Vector2(120, 170)], ["powder", "바닥", Vector2(280, 226)], ["lamp", "등불", Vector2(440, 150)]]
const REACH: float = 44.0

var rules: BaronRules
var left: float = 30.0
## 뒤진 만큼 {id: 초}
var work: Dictionary = {}
var found: Array[String] = []
var caught: int = 0
## 누르고 있는 곳 ("" = 숨음)
var hold: String = ""
## 등불 빛의 가운데 x (0~1) · 가는 쪽
var light: float = 0.0
var way: float = 1.0
var _turn_at: float = 1.0
var _in_light: float = 0.0
var _flash: float = 0.0
var _over: bool = false
var _rng := RandomNumberGenerator.new()


func _init(p_rules: BaronRules, seconds: float) -> void:
	name = "CartSearch"
	rules = p_rules
	left = seconds
	custom_minimum_size = WIDE
	mouse_filter = Control.MOUSE_FILTER_STOP
	_rng.randomize()


func _gui_input(event: InputEvent) -> void:
	var click := event as InputEventMouseButton
	if click != null and click.button_index == MOUSE_BUTTON_LEFT:
		hold = spot_at(click.position) if click.pressed else ""
		accept_event()
	elif event is InputEventMouseMotion and hold != "" and spot_at((event as InputEventMouseMotion).position) != hold:
		hold = ""  # 손이 미끄러짐


func spot_at(pos: Vector2) -> String:
	for s: Array in SPOTS:
		if (s[2] as Vector2).distance_to(pos) <= REACH and not found.has(String(s[0])):
			return String(s[0])
	return ""


func lit(id: String) -> bool:
	for s: Array in SPOTS:
		if String(s[0]) == id:
			return absf((s[2] as Vector2).x / WIDE.x - light) <= rules.cart_light_width / 2.0
	return false


func _process(delta: float) -> void:
	tick(delta)
	queue_redraw()


func tick(delta: float) -> void:
	if _over:
		return
	left -= delta
	_flash = maxf(_flash - delta, 0.0)
	light += way * rules.cart_light_speed * delta
	if (way > 0.0 and light >= _turn_at) or (way < 0.0 and light <= _turn_at):  # 끝까지 안 가고 도는 때도 있음
		way = -way
		_turn_at = _rng.randf_range(0.6, 1.05) if way > 0.0 else _rng.randf_range(-0.05, 0.4)
	if hold != "" and not found.has(hold):
		if lit(hold):
			_in_light += delta
			if _in_light >= rules.cart_catch_seconds:
				_catch()
		else:
			_in_light = 0.0
			work[hold] = float(work.get(hold, 0.0)) + delta
			if float(work[hold]) >= rules.cart_hold_seconds:
				found.append(hold)
				hold = ""
	else:
		_in_light = 0.0
	if left <= 0.0 or found.size() == SPOTS.size() or caught >= rules.cart_catches:
		finish()


func _catch() -> void:
	caught += 1
	work[hold] = 0.0
	hold = ""
	_in_light = 0.0
	_flash = 0.6


func finish() -> void:
	if _over:
		return
	_over = true
	hold = ""
	ended.emit(found, caught)


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, WIDE), Color("0f0b18"))
	var wood := Color("3a2620")
	draw_rect(Rect2(24, 60, 512, 200), Color("241722"))  # 마차 안
	for i in 8:
		draw_line(Vector2(24 + i * 64, 60), Vector2(24 + i * 64, 200), Color("1a1019"), 2.0)
	draw_rect(Rect2(24, 200, 512, 60), wood)
	for i in 5:
		draw_line(Vector2(24, 204 + i * 13), Vector2(536, 204 + i * 13), Color("2a1a17"), 2.0)
	draw_rect(Rect2(18, 52, 524, 10), Color("5a3a2a"))
	draw_rect(Rect2(18, 260, 524, 8), Color("5a3a2a"))
	# 가방 · 헐거운 판자 · 등불
	draw_rect(Rect2(84, 150, 72, 46), Color("6d4630"))
	draw_rect(Rect2(84, 150, 72, 14), Color("85573b"))
	draw_arc(Vector2(120, 150), 12.0, PI, TAU, 12, Color("85573b"), 4.0)
	draw_rect(Rect2(114, 160, 12, 9), Color("d0a24c"))
	draw_rect(Rect2(238, 216, 84, 20), Color("54372a"))
	draw_line(Vector2(238, 236), Vector2(322, 236), Color("0c0810"), 3.0)
	var lamp: Vector2 = Vector2(440, 150)
	for i in 4:
		draw_circle(lamp, 44.0 - i * 9.0, Color(1.0, 0.75, 0.3, 0.06))
	draw_rect(Rect2(lamp + Vector2(-13, -22), Vector2(26, 40)), Color("4a4452"))
	draw_rect(Rect2(lamp + Vector2(-9, -18), Vector2(18, 32)), Color(1.0, 0.78, 0.35, 0.85))
	draw_rect(Rect2(lamp + Vector2(-17, 18), Vector2(34, 7)), Color("4a4452"))
	draw_arc(lamp + Vector2(0, -22), 9.0, PI, TAU, 12, Color("4a4452"), 3.0)
	# 창가의 등불 빛
	var x: float = light * WIDE.x
	var half: float = rules.cart_light_width * WIDE.x / 2.0
	for i in 3:
		var w: float = half * (1.0 - i * 0.2)
		draw_colored_polygon(PackedVector2Array([Vector2(x - w * 0.45, 0), Vector2(x + w * 0.45, 0), Vector2(x + w, WIDE.y), Vector2(x - w, WIDE.y)]), Color(1.0, 0.85, 0.5, 0.13))
	# 뒤지는 만큼 (금빛 고리) · 이름
	var font: Font = ThemeDB.fallback_font
	for s: Array in SPOTS:
		var id: String = s[0]
		var at: Vector2 = s[2]
		var got: bool = found.has(id)
		draw_arc(at, REACH, 0, TAU, 48, Color(1, 1, 1, 0.18), 3.0, true)
		var part: float = 1.0 if got else float(work.get(id, 0.0)) / rules.cart_hold_seconds
		if part > 0.0:
			draw_arc(at, REACH, -PI / 2.0, -PI / 2.0 + TAU * part, 48, Color(1.0, 0.82, 0.4) if not got else Color(0.55, 0.85, 0.55), 5.0, true)
		var text: String = String(s[1]) + (" · 봄" if got else "")
		draw_string(font, at + Vector2(-60, REACH + 17), text, HORIZONTAL_ALIGNMENT_CENTER, 120, 14, Color("f3e3b8"))
	if hold != "":  # 어둠 속 미라벨의 두 눈
		for s: Array in SPOTS:
			if String(s[0]) == hold:
				for dx: float in [-6.0, 6.0]:
					draw_circle((s[2] as Vector2) + Vector2(dx, -REACH - 10.0), 2.5, Color(0.95, 0.25, 0.3))
	draw_rect(Rect2(24, 16, 512, 8), Color(1, 1, 1, 0.12))
	draw_rect(Rect2(24, 16, 512.0 * clampf(left / rules.cart_seconds, 0.0, 1.0), 8), Color("d0a24c"))
	draw_string(font, Vector2(24, 44), "%d초" % ceili(maxf(left, 0.0)), HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color("f3e3b8"))
	if caught > 0:
		draw_string(font, Vector2(336, 44), "들킴 %d/%d" % [caught, rules.cart_catches], HORIZONTAL_ALIGNMENT_RIGHT, 200, 14, Color(1.0, 0.45, 0.4))
	if _flash > 0.0:
		draw_rect(Rect2(Vector2.ZERO, WIDE), Color(1.0, 0.3, 0.2, _flash * 0.5))
