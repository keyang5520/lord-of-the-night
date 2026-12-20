class_name OrderStrip
extends Control
## 순서 띠 (C-164): 화면 위 큰 HP 바 아래, 다음 행동 8개 (왼쪽이 먼저). 얼굴 아이콘 · 아군 파랑 테 / 적 빨강 테 / 영주 금색.
## 예고 중인 적은 예고가 끝나는 자리에 「기술 이름 → 대상」. 마우스를 올리면 hovered(unit) → 화면이 그 캐릭터를 강조.
## preview가 있으면 (카드 · 공격 · 기다리기에 마우스를 올림) 그 뒤의 띠를 그림: 영주 자리는 흐리게, 밀린 적엔 「↷」.
## 데이터는 BattleLogic.order_preview() · preview_after()가 줌 (읽기 전용) — 웹으로 치면 props만 받아 그리는 컴포넌트.

signal hovered(unit: BattleUnit)

const CELL: float = 28.0
const GAP: float = 4.0
const CAST_EXTRA: float = 96.0
const GOLD: Color = Color(1.0, 0.82, 0.35)
const BLUE: Color = Color(0.45, 0.7, 1.0)
const RED: Color = Color(1.0, 0.35, 0.3)

## 지금 띠 [{unit, at_sec, cast_skill, cast_target}]
var entries: Array[Dictionary] = []
## 미리보기 띠 (비어 있으면 없음)
var preview: Array[Dictionary] = []
## 강조할 캐릭터 (마우스를 올린 칸)
var hover_unit: BattleUnit = null
## 이름 붙이기 (예고 대상 글): BattleLogic.cast_target_text 대신 쓸 함수. 없으면 대상 이름
var target_text: Callable

var _rects: Array[Rect2] = []
var _units: Array[BattleUnit] = []


func _init() -> void:
	name = "OrderStrip"
	mouse_filter = Control.MOUSE_FILTER_STOP


## 칸 위만 마우스를 받음 (띠 밖은 무대가 받게)
func _has_point(point: Vector2) -> bool:
	for r in _rects:
		if r.grow(2.0).has_point(point):
			return true
	return false


func _gui_input(event: InputEvent) -> void:
	var motion := event as InputEventMouseMotion
	if motion == null:
		return
	var found: BattleUnit = null
	for i in _rects.size():
		if _rects[i].grow(2.0).has_point(motion.position):
			found = _units[i]
	if found != hover_unit:
		hover_unit = found
		hovered.emit(found)
		queue_redraw()


func _notification(what: int) -> void:
	if what == NOTIFICATION_MOUSE_EXIT and hover_unit != null:
		hover_unit = null
		hovered.emit(null)
		queue_redraw()


func _label(e: Dictionary) -> String:
	var skill: SkillData = e.get("cast_skill")
	if skill == null:
		return ""
	var target: BattleUnit = e.get("cast_target")
	var who: String = ""
	if target_text.is_valid():
		who = String(target_text.call(e.unit))
	elif target != null:
		who = target.get_display_name()
	return skill.display_name + (" → " + who if who != "" else "")


func _draw() -> void:
	_rects.clear()
	_units.clear()
	var list: Array[Dictionary] = preview if not preview.is_empty() else entries
	if list.is_empty():
		return
	var font: Font = get_theme_default_font()
	var shifted: Dictionary = {}  # 미리보기에서 늦어진 적 (지금 띠보다 늦게 나옴)
	if not preview.is_empty():
		var now_at: Dictionary = {}
		for e in entries:
			if not now_at.has(e.unit):
				now_at[e.unit] = float(e.at_sec)
		var seen: Dictionary = {}
		for e in preview:
			if not seen.has(e.unit):
				seen[e.unit] = true
				if not e.unit.data.is_lord and now_at.has(e.unit) and float(e.at_sec) > float(now_at[e.unit]) + 0.05:
					shifted[e.unit] = true
	var widths: Array[float] = []
	var total: float = 0.0
	for e in list:
		var w: float = CELL + (CAST_EXTRA if e.get("cast_skill") != null else 0.0)
		widths.append(w)
		total += w + GAP
	total -= GAP
	var x: float = (size.x - total) / 2.0
	var lord_ghost_done: bool = false
	for i in list.size():
		var e: Dictionary = list[i]
		var unit: BattleUnit = e.unit
		var r := Rect2(x, 2.0, widths[i], CELL)
		_rects.append(r)
		_units.append(unit)
		x += widths[i] + GAP
		var color: Color = GOLD if unit.data.is_lord else (BLUE if unit.team == BattleUnit.Team.PLAYER else RED)
		var alpha: float = 1.0
		if not preview.is_empty() and unit.data.is_lord and not lord_ghost_done:
			alpha = 0.45  # 영주 다음 차례 자리 (흐리게)
			lord_ghost_done = true
		var face := Rect2(r.position, Vector2(CELL, CELL))
		draw_rect(r, Color(0.05, 0.03, 0.06, 0.85 * alpha))
		var tex: Texture2D = PixelArt.unit(unit.data.id, unit.data.is_lord)
		if tex != null:
			var at: Rect2 = PixelArt.fit_bottom(tex, face.grow(-3.0))
			if unit.team == BattleUnit.Team.ENEMY:
				at = Rect2(at.position.x + at.size.x, at.position.y, -at.size.x, at.size.y)
			draw_texture_rect(tex, at, false, Color(1, 1, 1, alpha))
		else:
			draw_circle(face.get_center(), CELL * 0.3, Color(unit.data.color, alpha))
		var label: String = _label(e)
		if label != "":
			draw_string(font, Vector2(r.position.x + CELL + 3.0, r.position.y + CELL / 2.0 + 4.0), label, HORIZONTAL_ALIGNMENT_LEFT, CAST_EXTRA - 5.0, 10, Color(1.0, 0.6, 0.4, alpha))
		var border: float = 2.0 if unit != hover_unit else 3.0
		draw_rect(r, Color(color, alpha) if unit != hover_unit else Color.WHITE, false, border)
		if shifted.has(unit):
			draw_string(font, Vector2(r.position.x + 1.0, r.position.y + 11.0), "↷", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(1.0, 0.85, 0.3))
	if not preview.is_empty():
		draw_string(font, Vector2((size.x - total) / 2.0 - 52.0, CELL / 2.0 + 6.0), "미리보기", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(1, 1, 1, 0.6))
