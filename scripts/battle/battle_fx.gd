class_name BattleFx
extends Control
## 전투 연출 층 (C-124): 피해 숫자 · 흡혈 점 · 카드 튀기 · 입자 · 「끊었다!」 · 가장자리 붉은 테.
## 전투 로직은 모름 — 화면 (battle_scene)이 사건 신호를 받아 좌표와 함께 넘김. 시간은 실제 시간 (히트스톱 중에도 흐름)

const NUMBER_SECONDS: float = 0.7
const NUMBER_RISE: float = 40.0
const NUMBER_MAX: int = 20
const DOT_SECONDS: float = 0.35
const DOT_COUNT: int = 5
const POP_SECONDS: float = 0.6
const WORD_SECONDS: float = 0.9
const EDGE_SECONDS: float = 0.6

## 숫자 종류 → [색, 글자 크기]
const STYLES: Dictionary = {
	"normal": [Color.WHITE, 22], "crit": [Color(1.0, 0.85, 0.2), 32], "weak": [Color(1.0, 0.55, 0.15), 24],
	"blocked": [Color(0.65, 0.65, 0.7), 20], "heal": [Color(0.95, 0.25, 0.3), 22], "bleed": [Color(0.75, 0.05, 0.15), 16],
}

## [{text, pos, kind, age}]
var _numbers: Array[Dictionary] = []
## [{from, to, age}]
var _dots: Array[Dictionary] = []
## [{text, pos, age}] 카드 아이콘 튀기 · [{pos, vel, age}] 입자
var _pops: Array[Dictionary] = []
var _sparks: Array[Dictionary] = []
## [{text, pos, age, color}]
var _words: Array[Dictionary] = []
var _edge_left: float = 0.0
var _rng := RandomNumberGenerator.new()  # 연출 전용 (전투 로직의 rng와 따로)


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


## 화면 좌표 → 이 층의 좌표
func to_local_pos(global: Vector2) -> Vector2:
	return get_global_transform().affine_inverse() * global


## 피해 · 회복 숫자. kind = normal · crit · weak · blocked · heal · bleed. 같은 자리에 겹치면 조금 비켜 띄움
func number(global: Vector2, amount: int, kind: String) -> void:
	var text: String = ("+%d" % amount) if kind == "heal" else str(amount)
	if kind == "crit":
		text += "!"
	elif kind == "blocked":
		text = "🛡" + text
	var pos: Vector2 = to_local_pos(global) + Vector2(_rng.randf_range(-14, 14), _rng.randf_range(-6, 6))
	_numbers.append({"text": text, "pos": pos, "kind": kind, "age": 0.0})
	while _numbers.size() > NUMBER_MAX:
		_numbers.pop_front()
	queue_redraw()


## 흡혈: 붉은 점 5개가 맞은 쪽에서 영주로
func drain_dots(from_global: Vector2, to_global: Vector2) -> void:
	for i in DOT_COUNT:
		_dots.append({"from": to_local_pos(from_global) + Vector2(_rng.randf_range(-16, 16), _rng.randf_range(-16, 16)), "to": to_local_pos(to_global), "age": -0.04 * i})
	queue_redraw()


## 카드를 쓰면 카드 아이콘 (글자 한 개)이 영주 위로 튀어 오름 + 입자
func card_pop(global: Vector2, glyph: String) -> void:
	var pos: Vector2 = to_local_pos(global)
	_pops.append({"text": glyph, "pos": pos, "age": 0.0})
	for i in 8:
		var angle: float = _rng.randf_range(-PI, 0.0)
		_sparks.append({"pos": pos, "vel": Vector2(cos(angle), sin(angle)) * _rng.randf_range(60, 140), "age": 0.0})
	queue_redraw()


## 머리 위 짧은 글 (「끊었다!」)
func word(global: Vector2, text: String, color: Color = Color(1.0, 0.9, 0.4)) -> void:
	_words.append({"text": text, "pos": to_local_pos(global), "age": 0.0, "color": color})
	queue_redraw()


## 화면 가장자리 붉은 테 (피의 폭풍)
func edge_flash() -> void:
	_edge_left = EDGE_SECONDS
	queue_redraw()


## 떠 있는 연출을 모두 지움 (AI 자동전투: 한 번에 계산한 전투의 숫자 · 글자가 몰려 뜨지 않게)
func clear() -> void:
	_numbers.clear()
	_dots.clear()
	_pops.clear()
	_sparks.clear()
	_words.clear()
	_edge_left = 0.0
	queue_redraw()


func busy() -> bool:
	return not (_numbers.is_empty() and _dots.is_empty() and _pops.is_empty() and _sparks.is_empty() and _words.is_empty()) or _edge_left > 0.0


func _process(delta: float) -> void:
	if not busy():
		return
	for list: Array[Dictionary] in [_numbers, _dots, _pops, _sparks, _words]:
		for item: Dictionary in list:
			item.age = float(item.age) + delta
	_numbers = _numbers.filter(func(n: Dictionary) -> bool: return float(n.age) < NUMBER_SECONDS)
	_dots = _dots.filter(func(d: Dictionary) -> bool: return float(d.age) < DOT_SECONDS)
	_pops = _pops.filter(func(p: Dictionary) -> bool: return float(p.age) < POP_SECONDS)
	_sparks = _sparks.filter(func(s: Dictionary) -> bool: return float(s.age) < POP_SECONDS)
	_words = _words.filter(func(w: Dictionary) -> bool: return float(w.age) < WORD_SECONDS)
	_edge_left = maxf(_edge_left - delta, 0.0)
	queue_redraw()


func _draw() -> void:
	var font: Font = ThemeDB.fallback_font
	if _edge_left > 0.0:
		var a: float = _edge_left / EDGE_SECONDS * 0.55
		var w: float = 18.0
		var c := Color(0.75, 0.05, 0.1, a)
		draw_rect(Rect2(0, 0, size.x, w), c)
		draw_rect(Rect2(0, size.y - w, size.x, w), c)
		draw_rect(Rect2(0, 0, w, size.y), c)
		draw_rect(Rect2(size.x - w, 0, w, size.y), c)
	for d: Dictionary in _dots:
		var t: float = clampf(float(d.age) / DOT_SECONDS, 0.0, 1.0)
		if float(d.age) < 0.0:
			continue
		var p: Vector2 = (d.from as Vector2).lerp(d.to, t * t) + Vector2(0, -sin(t * PI) * 24.0)
		draw_circle(p, 4.0, Color(0.9, 0.08, 0.15, 1.0 - t * 0.5))
	for s: Dictionary in _sparks:
		var t: float = float(s.age) / POP_SECONDS
		var p: Vector2 = (s.pos as Vector2) + (s.vel as Vector2) * float(s.age) + Vector2(0, 120.0 * float(s.age) * float(s.age))
		draw_circle(p, 2.5 * (1.0 - t) + 0.5, Color(1.0, 0.35, 0.3, 1.0 - t))
	for pop: Dictionary in _pops:
		var t: float = float(pop.age) / POP_SECONDS
		var center: Vector2 = (pop.pos as Vector2) + Vector2(0, -50.0 * sin(minf(t * 1.6, 1.0) * PI * 0.5))
		var box := Rect2(center - Vector2(18, 24), Vector2(36, 48))
		draw_rect(box, Color(0.25, 0.03, 0.06, 1.0 - t))
		draw_rect(box, Color(0.95, 0.75, 0.3, 1.0 - t), false, 2.0)
		draw_string(font, center + Vector2(-12, 9), String(pop.text), HORIZONTAL_ALIGNMENT_CENTER, 24, 22, Color(1, 1, 1, 1.0 - t))
	for n: Dictionary in _numbers:
		var t: float = float(n.age) / NUMBER_SECONDS
		var style: Array = STYLES.get(String(n.kind), STYLES.normal)
		var font_size: int = int(style[1])
		var color: Color = style[0]
		color.a = 1.0 if t < 0.6 else 1.0 - (t - 0.6) / 0.4
		var pos: Vector2 = (n.pos as Vector2) + Vector2(0, -NUMBER_RISE * t)
		var w: float = font.get_string_size(String(n.text), HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
		draw_string_outline(font, pos - Vector2(w / 2.0, 0), String(n.text), HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, 4, Color(0, 0, 0, color.a * 0.8))
		draw_string(font, pos - Vector2(w / 2.0, 0), String(n.text), HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)
	for wd: Dictionary in _words:
		var t: float = float(wd.age) / WORD_SECONDS
		var color: Color = wd.color
		color.a = 1.0 - t
		var text: String = String(wd.text)
		var w: float = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x
		var pos: Vector2 = (wd.pos as Vector2) + Vector2(-w / 2.0, -20.0 * t)
		draw_string_outline(font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, 4, Color(0, 0, 0, color.a))
		draw_string(font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, color)
