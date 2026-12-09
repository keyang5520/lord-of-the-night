class_name SlotView
extends Control
## 전열·후열의 칸 하나. 칸에 선 유닛을 도형(아군 네모, 적 동그라미)과 바로 그린다.
## 대상 고르기 중이면 노란 테두리가 생기고 클릭할 수 있다.

signal pressed(view: SlotView)
## 대상 고르기가 아닐 때 왼쪽 클릭 (동료 칸 → 성향 바꾸기) / 오른쪽 클릭 (적 칸 → 집중 공격)
signal inspected(view: SlotView)
signal focus_requested(view: SlotView)

const SHAPE_SIZE: float = 46.0
const PAD: float = 8.0

var team: BattleUnit.Team
var slot: int
var unit: BattleUnit = null
var is_current: bool = false
## 적: 다음 적 턴에 할 행동 예고 / 아군: 노리는 적 행동 수 (화면이 _refresh에서 채운다)
var intent_text: String = ""
var threat_count: int = 0
## 아군 칸 아래 한 줄 (동료 성향 · 스킬 대기). 화면이 채운다
var ally_info: String = ""
## 집중 공격으로 표시한 적
var focused: bool = false
var targetable: bool = false:
	set(value):
		targetable = value
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if value else Control.CURSOR_ARROW
		queue_redraw()


func _init(p_team: BattleUnit.Team, p_slot: int) -> void:
	team = p_team
	slot = p_slot
	custom_minimum_size = Vector2(240, 108)
	mouse_filter = Control.MOUSE_FILTER_STOP


func show_unit(p_unit: BattleUnit, p_is_current: bool) -> void:
	unit = p_unit
	is_current = p_is_current
	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	var click := event as InputEventMouseButton
	if click == null or not click.pressed:
		return
	if click.button_index == MOUSE_BUTTON_LEFT and targetable:
		pressed.emit(self)
		accept_event()
	elif click.button_index == MOUSE_BUTTON_LEFT and unit != null:
		inspected.emit(self)
		accept_event()
	elif click.button_index == MOUSE_BUTTON_RIGHT and unit != null and team == BattleUnit.Team.ENEMY:
		focus_requested.emit(self)
		accept_event()


func _draw() -> void:
	var rect := Rect2(Vector2.ZERO, size)
	draw_rect(rect, Color(1, 1, 1, 0.05))
	if targetable:
		draw_rect(rect, Color(1.0, 0.85, 0.2, 0.18))
		draw_rect(rect.grow(-1), Color(1.0, 0.85, 0.2), false, 2.0)
	elif is_current:
		draw_rect(rect.grow(-1), Color.WHITE, false, 2.0)
	if focused and unit != null:
		draw_rect(rect.grow(-4), Color(1.0, 0.3, 0.25), false, 3.0)
		_text(Vector2(size.x - 64, size.y - 8), "◎ 집중", 12, Color(1.0, 0.4, 0.3))

	if unit == null:
		_text(Vector2(PAD, size.y / 2 + 5), "빈 칸", 13, Color(1, 1, 1, 0.25))
		return

	var shape_center := Vector2(PAD + SHAPE_SIZE / 2, size.y / 2)
	var body_color: Color = unit.data.color
	if unit.has_status(BattleTypes.Status.CHARM):
		body_color = body_color.lerp(Color.HOT_PINK, 0.5)
	if unit.has_status(BattleTypes.Status.STUN):
		body_color = body_color.darkened(0.5)
	# 도트 그림이 있으면 그림 (R-11, 16×24 → 2배 32×48). 매혹 분홍 · 기절 어둡게 · 정예/보스 테두리는 그대로
	var tex: Texture2D = PixelArt.unit(unit.data.id, unit.data.is_lord)
	if tex != null:
		var tint := Color.WHITE
		if unit.has_status(BattleTypes.Status.CHARM):
			tint = tint.lerp(Color.HOT_PINK, 0.5)
		if unit.has_status(BattleTypes.Status.STUN):
			tint = tint.darkened(0.5)
		var box := Rect2(shape_center - Vector2.ONE * 24.0, Vector2.ONE * 48.0)
		draw_rect(Rect2(box.position.x + 4, box.end.y - 5, 40, 6), Color(0, 0, 0, 0.35))  # 발밑 그림자
		var at: Rect2 = PixelArt.fit_bottom(tex, box)
		if team == BattleUnit.Team.ENEMY:  # 적은 왼쪽(아군)을 보게 좌우 뒤집기
			at = Rect2(at.position.x + at.size.x, at.position.y, -at.size.x, at.size.y)
		draw_texture_rect(tex, at, false, tint)
		if team == BattleUnit.Team.ENEMY:
			match unit.data.tier:
				BattleTypes.Tier.ELITE:
					draw_rect(box.grow(2), Color(1.0, 0.8, 0.25), false, 2.0)
				BattleTypes.Tier.BOSS:
					draw_rect(box.grow(2), Color(0.9, 0.15, 0.15), false, 2.0)
					draw_rect(box.grow(5), Color(0.9, 0.15, 0.15, 0.6), false, 1.5)
	elif team == BattleUnit.Team.PLAYER:
		var shape_rect := Rect2(shape_center - Vector2.ONE * SHAPE_SIZE / 2, Vector2.ONE * SHAPE_SIZE)
		draw_rect(shape_rect, body_color)
		if unit.data.is_lord:
			draw_rect(shape_rect.grow(-6), Color(0, 0, 0, 0.35), false, 2.0)
	else:
		draw_circle(shape_center, SHAPE_SIZE / 2, body_color)
		# 정예는 금색 테두리, 보스는 붉은 이중 테두리 (enemies.md 1장)
		match unit.data.tier:
			BattleTypes.Tier.ELITE:
				draw_circle(shape_center, SHAPE_SIZE / 2, Color(1.0, 0.8, 0.25), false, 3.0)
			BattleTypes.Tier.BOSS:
				draw_circle(shape_center, SHAPE_SIZE / 2, Color(0.9, 0.15, 0.15), false, 3.0)
				draw_circle(shape_center, SHAPE_SIZE / 2 + 4, Color(0.9, 0.15, 0.15, 0.6), false, 2.0)
	if unit.evade_charges > 0:
		draw_circle(shape_center, SHAPE_SIZE / 2 + 4, Color(0.7, 0.7, 1.0, 0.6), false, 2.0)

	var x: float = PAD * 2 + SHAPE_SIZE
	var width: float = size.x - x - PAD
	var title: String = unit.get_display_name() + (" Lv%d" % unit.data.level if unit.data.level > 1 else "")
	_text(Vector2(x, 18), title, 15, Color.WHITE)
	if is_current or unit.ap > 0:
		_draw_ap_pips(Vector2(size.x - PAD, 12))
	_bar(Rect2(x, 24, width, 8), unit.hp_ratio(), Color(0.8, 0.2, 0.2))
	var stat_line: String = "HP %d/%d" % [unit.hp, unit.data.max_hp]
	_text(Vector2(x, 54), stat_line, 12, Color(1, 1, 1, 0.8))
	_text(Vector2(x, 70), _status_line(), 12, Color(1.0, 0.85, 0.45))
	if team == BattleUnit.Team.ENEMY:
		_text(Vector2(x, 86), _enemy_info_line(), 11, Color(1, 1, 1, 0.45))
		if intent_text != "":
			_text(Vector2(PAD, 103), "예고: " + intent_text, 12, Color(1.0, 0.55, 0.35))
	else:
		if ally_info != "":
			_text(Vector2(x, 86), ally_info, 11, Color(0.7, 0.85, 1.0, 0.8))
		if threat_count > 0:
			_text(Vector2(PAD, 103), "노리는 공격 %d" % threat_count, 12, Color(1.0, 0.55, 0.35))


## 남은 행동력 (오른쪽 위 점)
func _draw_ap_pips(top_right: Vector2) -> void:
	var total: int = maxi(unit.ap, unit.data.max_ap)
	for i in total:
		var center := top_right - Vector2(i * 12 + 5, -2)
		var filled: bool = (total - 1 - i) < unit.ap
		draw_circle(center, 4.5, Color(1.0, 0.85, 0.3) if filled else Color(1, 1, 1, 0.2))


func _status_line() -> String:
	var tags: PackedStringArray = []
	if unit.defending:
		tags.append("방어")
	if unit.damage_cut > 0:
		tags.append("피의갑옷")
	if unit.phase_active:
		tags.append("광분")
	if _flee_ready():
		tags.append("도망 준비!")
	if unit.evade_charges > 0:
		tags.append("회피")
	for status: BattleTypes.Status in unit.statuses:
		if not BattleTypes.ICON_STATUSES.has(status):
			continue  # 방어 깨기 · 행동력 - · 재생은 스킬 고유 효과 (아이콘 없음, battle.md 8장)
		tags.append("%s%d" % [BattleTypes.STATUS_NAMES[status], unit.statuses[status]])
	if unit.covering != null:
		tags.append("수호→%s" % unit.covering.get_display_name())
	if unit.ap_carry > 0 and unit.ap == 0:
		tags.append("이월+%d" % unit.ap_carry)
	return " ".join(tags)


func _enemy_info_line() -> String:
	var parts: PackedStringArray = []
	if not unit.data.weaknesses.is_empty():
		var names: PackedStringArray = []
		for element in unit.data.weaknesses:
			names.append(BattleTypes.element_name(element))
		parts.append("약점 " + ",".join(names))
	if unit.data.humanoid:
		parts.append("인간형")
	if unit.data.tier == BattleTypes.Tier.ELITE:
		parts.append("정예")
	elif unit.data.tier == BattleTypes.Tier.BOSS:
		parts.append("보스")
	var passive_names: PackedStringArray = []
	for p in unit.get_passives():
		passive_names.append(p.display_name)
	if not passive_names.is_empty():
		parts.append("[%s]" % ",".join(passive_names))
	return "  ".join(parts)


## 줄행랑 같은 "HP N% 이하면 도망" 패시브의 조건이 맞았나 (다음 적 턴에 빠짐)
func _flee_ready() -> bool:
	for p in unit.get_passives():
		if p.trigger == BattleTypes.Trigger.HP_BELOW and p.has_effect(BattleTypes.Effect.FLEE_SELF):
			if unit.hp_ratio() * 100.0 <= float(p.trigger_value):
				return true
	return false


func _bar(rect: Rect2, ratio: float, color: Color) -> void:
	draw_rect(rect, Color(0, 0, 0, 0.5))
	draw_rect(Rect2(rect.position, Vector2(rect.size.x * clampf(ratio, 0.0, 1.0), rect.size.y)), color)


func _text(pos: Vector2, text: String, font_size: int, color: Color) -> void:
	var font: Font = get_theme_default_font()
	draw_string(font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, size.x - pos.x - 4, font_size, color)
