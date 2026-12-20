class_name SlotView
extends Control
## 전열·후열의 칸 하나 = 옆에서 보는 무대에 서 있는 캐릭터 한 명 (C-094). 도트 그림을 크게, 발밑 HP 바, 머리 위 상태 마름모 · 예고 바,
## 적은 「도망칠 셈이다!」 바 · 제압 손 아이콘. 카드 대상 고르기 중이면 노란 테두리가 생기고 클릭할 수 있다.

signal pressed(view: SlotView)
## 대상 고르기가 아닐 때 왼쪽 클릭 (제압 손 아이콘이 있으면 제압)
signal inspected(view: SlotView)
## 오른쪽 클릭: 적 칸 → 표적 · 동료 칸 → 성향 바꾸기 (왼쪽 클릭 동료 = 지명, C-156 — inspected로 받음)
signal focus_requested(view: SlotView)
signal stance_requested(view: SlotView)

## 옆에서 보는 무대 (C-094): 칸 하나 = 서 있는 캐릭터 한 명. 크기 · 발 위치
const VIEW_SIZE: Vector2 = Vector2(150, 150)
const FOOT_Y: float = 118.0
const BODY_H: float = 92.0
const BOSS_H: float = 116.0
const BAR_W: float = 96.0
## 발밑 글자 (C-096): 이름 줄 · 한 줄(성향 · 반격 · 노리는 적)의 글자 바닥 = 발 + 이 값. 아군 글자는 가운데 쪽으로 비킴
const NAME_Y: float = 23.0
const SUB_Y: float = 35.0
const TEXT_SHIFT: float = 20.0
## 행동하면 앞으로 튀어 나갔다 돌아오는 시간 (C-051 2장)
const LUNGE_SECONDS: float = 0.3
## 연출 (C-124, 실제 시간): 맞으면 흰 번쩍 · 뒤로 밀림 / 상태가 붙으면 마름모가 톡 / 쓰러지면 가라앉으며 흐려짐
const FLASH_SECONDS: float = 0.08
const KNOCK_SECONDS: float = 0.12
const KNOCK_PX: float = 6.0
const POP_SECONDS: float = 0.25
const DIE_SECONDS: float = 0.4
var flash_left: float = 0.0
var knock_left: float = 0.0
var pop_left: float = 0.0
var die_left: float = 0.0
## 지명받음 (C-156, 실제 시간): 흰 테 번쩍 + 머리 위 「지명!」
const APPOINT_FX_SECONDS: float = 0.5
var appoint_left: float = 0.0
var ghost: BattleUnit = null
## 전투 앞 연출 (C-167, 실제 시간): 튀어 나가기 · 예고 바만 (0~1, -1 = 없음) · 그 위 글
var intro_lunge_left: float = 0.0
var intro_cast: float = -1.0
var intro_cast_text: String = ""

var team: BattleUnit.Team
var slot: int
var unit: BattleUnit = null
## 화면이 매 프레임 채운다: 전투 시간 · 예고 바 글 · 노리는 적 수 · 동료 한 줄 · 제압 가능 · 영주가 노려짐
var now: float = 0.0
var cast_text: String = ""
var threat_count: int = 0
var ally_info: String = ""
var subduable: bool = false
var lord_alarm: bool = false
## 표적으로 고른 적 (머리 위 붉은 과녁, C-156) · 표적 고르는 중 미리보기 (흐린 과녁)
var focused: bool = false
## 영주 차례 (C-164): 영주 발밑 금색 원 · 순서 띠에서 마우스를 올린 캐릭터 강조
var turn_ring: bool = false
var order_hover: bool = false
var reticle_preview: bool = false
## 발밑 한 줄을 금색으로 (전체 명령을 따르는 동료, C-156)
var sub_gold: bool = false
## 맨 위 큰 HP 바가 보여 주는 적 (발밑 흰 화살표, C-094)
var bar_target: bool = false
var targetable: bool = false:
	set(value):
		targetable = value
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if value else Control.CURSOR_ARROW
		queue_redraw()


func _init(p_team: BattleUnit.Team, p_slot: int) -> void:
	team = p_team
	slot = p_slot
	custom_minimum_size = VIEW_SIZE
	size = VIEW_SIZE
	mouse_filter = Control.MOUSE_FILTER_STOP


## 맞음 (C-124): 흰 번쩍 + 뒤로 밀림
func hit_fx() -> void:
	flash_left = FLASH_SECONDS
	knock_left = KNOCK_SECONDS
	queue_redraw()


## 전투 앞 연출 (C-167): 상대 쪽으로 튀어 나갔다 돌아옴 (전투 시계와 상관없이)
func lunge_fx() -> void:
	intro_lunge_left = LUNGE_SECONDS
	queue_redraw()


## 전투 앞 연출 (C-167): 흰 번쩍 없이 뒤로 살짝 밀림 (몸을 돌림)
func shake_fx() -> void:
	knock_left = KNOCK_SECONDS
	queue_redraw()


## 지명받음 (C-156): 흰 테 번쩍 · 「지명!」 0.5초
func appoint_fx() -> void:
	appoint_left = APPOINT_FX_SECONDS
	queue_redraw()


## 상태 이상이 붙음: 머리 위 마름모가 톡 튀어나옴
func status_fx() -> void:
	pop_left = POP_SECONDS
	queue_redraw()


## 쓰러짐: 0.4초 동안 가라앉으며 흐려지는 그림자를 남김
func die_fx() -> void:
	if unit == null:
		return
	ghost = unit
	die_left = DIE_SECONDS
	queue_redraw()


func _process(delta: float) -> void:
	if flash_left <= 0.0 and knock_left <= 0.0 and pop_left <= 0.0 and die_left <= 0.0 and intro_lunge_left <= 0.0 and appoint_left <= 0.0:
		return
	appoint_left = maxf(appoint_left - delta, 0.0)
	intro_lunge_left = maxf(intro_lunge_left - delta, 0.0)
	flash_left = maxf(flash_left - delta, 0.0)
	knock_left = maxf(knock_left - delta, 0.0)
	pop_left = maxf(pop_left - delta, 0.0)
	die_left = maxf(die_left - delta, 0.0)
	if die_left <= 0.0:
		ghost = null
	queue_redraw()


func show_unit(p_unit: BattleUnit) -> void:
	if p_unit != unit:
		flash_left = 0.0
		knock_left = 0.0
	unit = p_unit
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if targetable or subduable else Control.CURSOR_ARROW
	queue_redraw()


## 누를 수 있는 곳 = 몸 둘레만 (C-096). 칸 네모(150×150)끼리는 비스듬히 조금 겹쳐서, 빈 귀퉁이를 누르면 옆 칸이 눌리지 않게
func _has_point(point: Vector2) -> bool:
	var body_h: float = BOSS_H if unit != null and unit.data.tier == BattleTypes.Tier.BOSS else BODY_H
	return Rect2(size.x / 2.0 - body_h * 0.5, FOOT_Y - body_h, body_h, body_h).grow(10.0).has_point(point)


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
	elif click.button_index == MOUSE_BUTTON_RIGHT and unit != null and team == BattleUnit.Team.PLAYER and not unit.data.is_lord:
		stance_requested.emit(self)
		accept_event()


## 옆 모양 (C-094 · C-095): 아군은 왼쪽에서 오른쪽을, 적은 오른쪽에서 왼쪽을 봄. 도트 그림을 크게 · 발밑 HP 바 · 머리 위 상태 마름모 · 예고 바
## 발밑 이름 줄: 아군 · 적 모두 늘 「이름 Lvn」 (Lv1도, C-144). 빈 칸이면 ""
func title_text() -> String:
	return unit.get_display_name() + " Lv%d" % unit.data.level if unit != null else ""


func _draw() -> void:
	var cx: float = size.x / 2.0
	if unit == null:
		_draw_ghost(cx)
		return
	var enemy: bool = team == BattleUnit.Team.ENEMY
	# 행동하면 0.3초 동안 상대 쪽으로 튀어 나감 (아군 → 오른쪽, 적 → 왼쪽, C-095)
	var lunge: float = 0.0
	var since: float = now - unit.acted_at
	if since >= 0.0 and since < LUNGE_SECONDS:
		lunge = sin(since / LUNGE_SECONDS * PI) * 16.0 * (-1.0 if enemy else 1.0)
	if intro_lunge_left > 0.0:  # 전투 앞 연출 (C-167)
		lunge += sin((1.0 - intro_lunge_left / LUNGE_SECONDS) * PI) * 16.0 * (-1.0 if enemy else 1.0)
	if knock_left > 0.0:  # 맞으면 뒤로 밀림 (적 → 오른쪽, 아군 → 왼쪽)
		lunge += sin((1.0 - knock_left / KNOCK_SECONDS) * PI) * KNOCK_PX * (1.0 if enemy else -1.0)
	var boss: bool = unit.data.tier == BattleTypes.Tier.BOSS
	var body_h: float = BOSS_H if boss else BODY_H
	var box := Rect2(cx - body_h * 0.5 + lunge, FOOT_Y - body_h, body_h, body_h)
	_ellipse(Vector2(cx + lunge, FOOT_Y), body_h * 0.32, 6.0, Color(0, 0, 0, 0.45))  # 발밑 그림자
	if focused:
		_ellipse_line(Vector2(cx, FOOT_Y), body_h * 0.4, 9.0, Color(1.0, 0.3, 0.25))
	if turn_ring:  # 영주 차례 (C-164): 발밑 금색 원
		_ellipse_line(Vector2(cx, FOOT_Y), body_h * 0.48, 11.0, Color(1.0, 0.82, 0.35))
		_ellipse_line(Vector2(cx, FOOT_Y), body_h * 0.44, 9.5, Color(1.0, 0.82, 0.35, 0.5))
	if order_hover:  # 순서 띠에서 가리킴 (C-164)
		draw_rect(box.grow(6), Color(1, 1, 1, 0.8), false, 2.0)
	if targetable:
		draw_rect(box.grow(4), Color(1.0, 0.85, 0.2, 0.14))
		draw_rect(box.grow(4), Color(1.0, 0.85, 0.2), false, 2.0)
	if appoint_left > 0.0:  # 지명받음 (C-156): 흰 테 번쩍
		draw_rect(box.grow(5), Color(1, 1, 1, appoint_left / APPOINT_FX_SECONDS), false, 3.0)
	if lord_alarm and fmod(now, 0.5) < 0.25:
		draw_rect(box.grow(2), Color(1.0, 0.2, 0.2), false, 3.0)  # 영주를 노리는 예고 바: 붉게 깜빡임
	var tint := Color.WHITE
	if unit.has_status(BattleTypes.Status.CHARM):
		tint = tint.lerp(Color.HOT_PINK, 0.5)
	if unit.has_status(BattleTypes.Status.STUN):
		tint = tint.darkened(0.5)
	if flash_left > 0.0:  # 흰 번쩍 (C-124)
		tint = Color(4, 4, 4)
	var tex: Texture2D = PixelArt.unit(unit.data.id, unit.data.is_lord)
	if tex != null:
		var at: Rect2 = PixelArt.fit_bottom(tex, box)
		if enemy:  # 그림은 오른쪽을 봄 → 적(오른쪽에 섬)은 왼쪽을 보게 뒤집기 (C-095)
			at = Rect2(at.position.x + at.size.x, at.position.y, -at.size.x, at.size.y)
		draw_texture_rect(tex, at, false, tint)
	elif enemy:
		draw_circle(box.get_center() + Vector2(0, body_h * 0.15), body_h * 0.32, unit.data.color * tint)
	else:
		draw_rect(Rect2(box.position + Vector2(body_h * 0.2, body_h * 0.2), box.size * 0.6), unit.data.color * tint)
	if enemy:
		_tier_box(box)
	if unit.evade_charges > 0:
		draw_arc(box.get_center(), body_h * 0.45, 0, TAU, 32, Color(0.7, 0.7, 1.0, 0.6), 2.0)
	if subduable:
		draw_circle(Vector2(box.end.x - 4, box.position.y + 10), 12.0, Color(1.0, 0.85, 0.3))
		_text(Vector2(box.end.x - 12, box.position.y + 15), "✋", 13, Color.BLACK)
	# 머리 위: 상태 마름모 (빨강 = 나쁜 것 · 파랑 = 좋은 것) · 예고 바 · 도망 바
	var head_y: float = box.position.y - 4.0
	var marks: Array[Array] = _marks()
	var mx: float = cx - marks.size() * 7.0
	for m: Array in marks:
		var p := Vector2(mx + 7.0, head_y)
		var r: float = 6.0 * (1.0 + 0.7 * sin(pop_left / POP_SECONDS * PI))  # 붙을 때 톡 (C-124)
		draw_colored_polygon(PackedVector2Array([p + Vector2(0, -r), p + Vector2(r, 0), p + Vector2(0, r), p + Vector2(-r, 0)]), m[1])
		mx += 14.0
	if intro_cast >= 0.0:  # 전투 앞 연출 (C-167): 진짜 예고 바 그림 그대로
		_bar(Rect2(cx - BAR_W / 2, head_y - 18, BAR_W, 6), intro_cast, Color(1.0, 0.35, 0.2))
		_text_center(Vector2(cx, head_y - 22), intro_cast_text, 11, Color(1.0, 0.6, 0.4))
	elif enemy and unit.is_casting():
		var fill: float = 1.0 - unit.cast_left / maxf(unit.cast_total, 0.01)
		_bar(Rect2(cx - BAR_W / 2, head_y - 18, BAR_W, 6), fill, Color(1.0, 0.35, 0.2))
		_text_center(Vector2(cx, head_y - 22), cast_text, 11, Color(1.0, 0.6, 0.4))
	elif enemy and unit.flee_left > 0.0:
		_bar(Rect2(cx - BAR_W / 2, head_y - 18, BAR_W, 6), 1.0 - unit.flee_left / maxf(unit.flee_total, 0.01), Color(1.0, 0.85, 0.3))
		_text_center(Vector2(cx, head_y - 22), "목격자가 달아난다! — 막아라" if unit.witness_flee else "도망칠 셈이다! — 제압", 11, Color(1.0, 0.85, 0.3))
	if enemy and (focused or reticle_preview):  # 표적 (C-156): 머리 위 붉은 과녁 (고르는 중엔 흐리게)
		_reticle(Vector2(cx, head_y - 42), Color(1.0, 0.25, 0.2) if focused else Color(1.0, 0.45, 0.4, 0.5))
	if appoint_left > 0.0:
		_text_center(Vector2(cx, head_y - 30), "지명!", 13, Color.WHITE)
	if enemy and unit.witness > 0:  # 목격자 (C-127): 👁 → 🔴
		var eye := Vector2(box.position.x + 4, box.position.y + 4)
		draw_circle(eye + Vector2(6, 6), 9.0 * (1.0 + 0.5 * sin(pop_left / POP_SECONDS * PI)), Color(0.85, 0.1, 0.1) if unit.witness == 2 else Color(0.15, 0.15, 0.2, 0.85))
		_text(eye + Vector2(0, 11), "👁", 11, Color.WHITE)
	# 발밑: HP 바 (아군 초록 · 적 빨강) · 동료 스킬 대기 원 · 이름
	var bar := Rect2(cx - BAR_W / 2, FOOT_Y + 6, BAR_W, 6)
	_bar(bar, unit.hp_ratio(), Color(0.85, 0.2, 0.2) if enemy else Color(0.3, 0.8, 0.35))
	if unit.shield > 0:  # 보호막 (「영지의 기도」 C-160): HP 바 위 하늘색 띠
		draw_rect(Rect2(bar.position - Vector2(0, 3), Vector2(bar.size.x * clampf(float(unit.shield) / unit.data.max_hp, 0.0, 1.0), 3)), Color(0.55, 0.85, 1.0))
	if not enemy and not unit.data.is_lord:
		var x: float = bar.end.x + 8.0
		for skill in unit.get_skills():
			var total: float = maxf(skill.cooldown_sec, 0.01)
			var ratio: float = clampf(1.0 - unit.cooldowns.get(skill, 0.0) / total, 0.0, 1.0)
			var center := Vector2(x, bar.get_center().y)
			draw_circle(center, 5.0, Color(0, 0, 0, 0.5))
			if ratio >= 1.0:
				draw_circle(center, 5.0, Color(0.5, 0.8, 1.0))
			elif ratio > 0.0:
				draw_arc(center, 3.0, -PI / 2, -PI / 2 + TAU * ratio, 12, Color(0.5, 0.8, 1.0), 3.0)
			x += 12.0
	if bar_target:
		var t := Vector2(cx, bar.end.y + 3)
		draw_colored_polygon(PackedVector2Array([t, t + Vector2(-5, 7), t + Vector2(5, 7)]), Color.WHITE)
	var title: String = title_text()
	var sub: String = ""
	if unit.crouching:
		sub = "웅크림"
	elif not enemy and ally_info != "":
		sub = ally_info
	if threat_count > 0:
		sub += ("  " if sub != "" else "") + "노리는 적 %d" % threat_count
	# 이름 · 한 줄 (C-096): 두 줄로 나눠 겹치지 않게. 아군 글자는 가운데 쪽(오른쪽)으로 TEXT_SHIFT 비켜
	# 아래 줄 동료(왼쪽 아래에 섬)의 머리에 안 걸림. 칸(150) 밖으로 조금 나가도 그려짐
	var text_x: float = cx if enemy else cx + TEXT_SHIFT
	_text_center(Vector2(text_x, FOOT_Y + NAME_Y), title, 11, Color(1, 1, 1, 0.85))
	if sub != "":
		var sub_color: Color = Color(1.0, 0.55, 0.35) if threat_count > 0 else (Color(1.0, 0.82, 0.35) if sub_gold else Color(0.7, 0.85, 1.0, 0.85))
		_text_center(Vector2(text_x, FOOT_Y + SUB_Y), sub, 10, sub_color)
	if focused:
		_text(Vector2(4, 12), "◎ 표적", 11, Color(1.0, 0.4, 0.3))


## 과녁 (C-156): 동그라미 둘 + 십자
func _reticle(c: Vector2, color: Color) -> void:
	draw_arc(c, 9.0, 0.0, TAU, 24, color, 2.0)
	draw_arc(c, 4.0, 0.0, TAU, 16, color, 2.0)
	for d: Vector2 in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
		draw_line(c + d * 6.0, c + d * 13.0, color, 2.0)


## 쓰러진 자리: 가라앉으며 흐려지는 그림자 (C-124)
func _draw_ghost(cx: float) -> void:
	if ghost == null or die_left <= 0.0:
		return
	var t: float = 1.0 - die_left / DIE_SECONDS
	var enemy: bool = team == BattleUnit.Team.ENEMY
	var body_h: float = BOSS_H if ghost.data.tier == BattleTypes.Tier.BOSS else BODY_H
	var box := Rect2(cx - body_h * 0.5, FOOT_Y - body_h + t * 24.0, body_h, body_h)
	var tint := Color(1, 1, 1, 1.0 - t)
	var tex: Texture2D = PixelArt.unit(ghost.data.id, ghost.data.is_lord)
	if tex != null:
		var at: Rect2 = PixelArt.fit_bottom(tex, box)
		if enemy:
			at = Rect2(at.position.x + at.size.x, at.position.y, -at.size.x, at.size.y)
		draw_texture_rect(tex, at, false, tint)
	else:
		draw_circle(box.get_center(), body_h * 0.32, Color(ghost.data.color, 1.0 - t))


## 머리 위 마름모: [이름, 색]. 빨강 = 나쁜 것 (출혈 · 기절 · 약화 · 매혹 · 취약) · 파랑 = 좋은 것 (공격↑ · 방어↑ · 피의 갑옷 · 회피 · 수호)
func _marks() -> Array[Array]:
	var list: Array[Array] = []
	var bad: Color = Color(0.9, 0.2, 0.2)
	var good: Color = Color(0.3, 0.55, 1.0)
	for status: BattleTypes.Status in unit.statuses:
		if BattleTypes.ICON_STATUSES.has(status):
			list.append([BattleTypes.STATUS_NAMES[status], good if status in [BattleTypes.Status.ATK_UP, BattleTypes.Status.DEF_UP, BattleTypes.Status.TAUNT] else bad])
	if unit.damage_cut > 0:
		list.append(["피의 갑옷", good])
	if unit.evade_charges > 0:
		list.append(["회피", good])
	if unit.covering != null:
		list.append(["수호", good])
	return list


func _ellipse(c: Vector2, rx: float, ry: float, color: Color) -> void:
	var pts := PackedVector2Array()
	for i in 20:
		var a: float = i * TAU / 20.0
		pts.append(c + Vector2(cos(a) * rx, sin(a) * ry))
	draw_colored_polygon(pts, color)


func _ellipse_line(c: Vector2, rx: float, ry: float, color: Color) -> void:
	var pts := PackedVector2Array()
	for i in 21:
		var a: float = i * TAU / 20.0
		pts.append(c + Vector2(cos(a) * rx, sin(a) * ry))
	draw_polyline(pts, color, 2.5)


func _text_center(pos: Vector2, text: String, font_size: int, color: Color) -> void:
	var font: Font = get_theme_default_font()
	var w: float = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	draw_string_outline(font, Vector2(pos.x - w / 2.0, pos.y), text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, 3, Color(0, 0, 0, 0.8))
	draw_string(font, Vector2(pos.x - w / 2.0, pos.y), text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)


func _tier_box(box: Rect2) -> void:
	match unit.data.tier:
		BattleTypes.Tier.ELITE:
			draw_rect(box.grow(2), Color(1.0, 0.8, 0.25), false, 2.0)
		BattleTypes.Tier.BOSS:
			draw_rect(box.grow(2), Color(0.9, 0.15, 0.15), false, 2.0)
			draw_rect(box.grow(5), Color(0.9, 0.15, 0.15, 0.6), false, 1.5)


## 상태 아이콘 8개 + 남은 초 (battle.md 8장)
func _status_line() -> String:
	var tags: PackedStringArray = []
	if unit.damage_cut > 0:
		tags.append("피의갑옷%d" % ceili(unit.damage_cut_left))
	if unit.shield > 0:
		tags.append("보호막%d" % unit.shield)
	if unit.phase_active:
		tags.append("광분")
	if unit.evade_charges > 0:
		tags.append("회피")
	for status: BattleTypes.Status in unit.statuses:
		if not BattleTypes.ICON_STATUSES.has(status):
			continue  # 방어 깨기 · 재생은 스킬 고유 효과 (아이콘 없음, battle.md 8장)
		var left: float = unit.statuses[status]
		tags.append("%s%s" % [BattleTypes.STATUS_NAMES[status], "" if left > 99.0 else str(ceili(left))])
	if unit.covering != null:
		tags.append("수호→%s" % unit.covering.get_display_name())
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


func _bar(rect: Rect2, ratio: float, color: Color) -> void:
	draw_rect(rect, Color(0, 0, 0, 0.5))
	draw_rect(Rect2(rect.position, Vector2(rect.size.x * clampf(ratio, 0.0, 1.0), rect.size.y)), color)


func _text(pos: Vector2, text: String, font_size: int, color: Color) -> void:
	var font: Font = get_theme_default_font()
	draw_string(font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, size.x - pos.x - 4, font_size, color)
