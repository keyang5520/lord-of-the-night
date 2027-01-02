class_name DarkGimmickView
extends Control
## 강한 몹의 장치 (DarkGimmick, C-260)를 화면에 보임: 어떻게 푸는지 한 줄 (위) · 해설 한 줄 · 머리 위 말 · 무대 표시 (종 · 금화 · 등 · 달빛 …).
## 규칙은 DarkGimmick에. 여기서는 marks() · hint()를 읽어 그리기만 한다. 1막 장치의 표시는 임시 도형, 2막의 종 · 백야등 · 냄새 · 기둥 · 거울은 그림 (props/a2_*, 원본 art/source/battle_fx).

const TOLD_SECONDS: float = 2.6
const SAID_SECONDS: float = 2.4
const LINE_GAP: float = 2.7
const MOON := Color("cfe0ff")
const BONE := Color("d9d2bc")
const IRON := Color("8f8aa0")

var scene: DarkBattleScene
var gimmick: DarkGimmick
var _hint: Label
var _told: Label
var _told_left: float = 0.0
var _queue: Array[Dictionary] = []
var _busy: float = 0.0
## 장치가 막 바뀐 자리에서 퍼지는 고리: {pos, color, left}
var _waves: Array[Dictionary] = []
## 위쪽에 보스 HP 막대가 있으면 안내 줄이 이만큼 아래로 (BossShow.room). 줄들의 높이는 DarkBattleScene._stack_lines
var drop: float = 0.0


func _init(p_scene: DarkBattleScene) -> void:
	scene = p_scene
	gimmick = scene.battle.gimmick
	name = "GimmickView"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_hint = _line("GimmickHint", Color("fff6dc"))
	_told = _line("GimmickTold", DarkBattleScene.GOLD)
	_told.visible = false
	gimmick.said.connect(_say)
	gimmick.happened.connect(_happen)


func _line(node_name: String, color: Color) -> Label:
	var label: Label = scene.line_label(node_name, color)
	label.add_theme_stylebox_override("normal", scene.slim_box(Color(DarkHud.SILVER, 0.7)))
	label.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	label.grow_horizontal = Control.GROW_DIRECTION_BOTH
	add_child(label)
	return label


## 시작부터 무대의 모닥불을 다 끄고 제 빛만 쓰는 장치인가 (2막)
static func owns_light(one: DarkGimmick) -> bool:
	return one is GimmickToll or one is GimmickBellLantern or one is GimmickFurnace or one is GimmickMirrors or one is GimmickWhiteLamp


## 2막의 장치: 안내와 해설이 위쪽 한 자리를 번갈아 씀 (1막은 두 줄 그대로)
func _one_place() -> bool:
	return owns_light(gimmick) or gimmick is GimmickLantern or gimmick is GimmickScent or gimmick is GimmickKeepLamp


## 큰 글이 뜨는 동안 다음 말을 미룸
func hold(seconds: float) -> void:
	_busy = maxf(_busy, seconds)


## 동료의 대답도 같은 줄에 세움
func answer(unit: DarkUnit, text: String) -> void:
	_say(unit, text)


func _say(unit: DarkUnit, text: String) -> void:
	if scene.quick:
		return
	_queue.append({"unit": unit, "text": text})


## 말은 한 번에 하나 (해설 줄 · 머리 위 말 · 「들켰다!」 띠가 겹치지 않게)
func _next_line() -> void:
	if _queue.is_empty() or _busy > 0.0 or scene.banner_left > 0.0:
		return
	var one: Dictionary = _queue.pop_front()
	var unit: DarkUnit = one.unit
	_busy = LINE_GAP
	if unit != null:
		if unit.on_stage():
			scene.skill_fx.append({"kind": "line", "unit": unit, "pos": unit.pos, "text": one.text, "life": SAID_SECONDS, "total": SAID_SECONDS})
		return
	_told.text = one.text
	_told_left = TOLD_SECONDS


## 장치가 바뀔 때의 소리: [이름 (Sfx.SOUNDS), 음높이, 크기 (dB)]
const SOUNDS: Dictionary = {
	"bell": ["gate_bell", 1.0, 0.0], "bell_break": ["door_break", 1.3, -6.0], "broke": ["thud", 1.5, 2.0], "charge": ["menace", 1.0, 2.0], "warn": ["menace", 1.3, 2.0],
	"stop": ["tether", 1.2, -2.0], "open": ["parry", 1.0, 0.0], "moon": ["boss_howl", 1.2, -8.0],
	"lamp": ["torch_lit", 1.0, 0.0], "lamp_dim": ["snuff", 1.0, 0.0], "lamp_out": ["snuff", 0.7, 2.0],
	"lantern_up": ["tether", 0.9, -2.0], "lantern_down": ["thud", 1.2, -2.0], "lantern_home": ["torch_lit", 1.2, -2.0],
}


func _happen(what: String, at: Vector2) -> void:
	if scene.quick:
		return
	if SOUNDS.has(what):
		scene.stage_view.fx.sfx.play(String(SOUNDS[what][0]), float(SOUNDS[what][1]), float(SOUNDS[what][2]))
	var color: Color = DarkBattleScene.GOLD
	match what:
		"stop", "lamp_out":
			color = DarkHud.SILVER_HI
		"moon":
			color = MOON
		"bones":
			color = BONE
		"bell_break", "broke", "charge", "warn":
			color = DarkBattleScene.RED
	_waves.append({"pos": at, "color": color, "left": 0.7})
	if what.begins_with("lamp"):
		scene.stage_view.fx.shake(3.0 if what != "lamp_out" else 6.0)


func _process(delta: float) -> void:
	if scene.over:
		visible = false
		return
	_busy = maxf(_busy - delta, 0.0)
	_next_line()
	var line: String = gimmick.hint()
	_hint.visible = not scene.is_teaching() and not scene.is_guiding() and not (_one_place() and _told_left > 0.0) and line != ""
	if _hint.text != line:
		_hint.text = line
		_hint.reset_size()
		_hint.position.x = (size.x - _hint.size.x) / 2.0
	if scene.banner_left <= 0.0:  # 큰 알림이 떠 있는 동안은 기다렸다가 이어서
		_told_left = maxf(_told_left - delta, 0.0)
	_told.visible = _told_left > 0.0 and scene.banner_left <= 0.0
	_told.reset_size()
	_told.position.x = (size.x - _told.size.x) / 2.0
	for wave in _waves:
		wave.left = float(wave.left) - delta
	_waves = _waves.filter(func(w: Dictionary) -> bool: return float(w.left) > 0.0)


## 적에 가리면 바탕이 비칠 글 (DarkBattleScene._clear_view)
func lines() -> Array[Control]:
	return [_hint, _told]


func hint_line() -> Label:
	return _hint


func told_line() -> Label:
	return _told


## 몸 아래 (바닥): 종 · 달빛 · 뼈 · 금화 · 고리
func draw_under(view: DarkStageView) -> void:
	var d: float = view.dot()
	for mark in gimmick.marks():
		var at: Vector2 = view.foot_at(view.seat(mark.unit as DarkUnit)) if mark.get("unit") != null else view.to_view(mark.pos)
		match String(mark.shape):
			"bell":
				_draw_bell(view, at, d, bool(mark.get("swing", false)))
			"broken_bell":
				view.draw_rect(Rect2(at + Vector2(-7, -3) * d, Vector2(6, 4) * d), IRON)
				view.draw_rect(Rect2(at + Vector2(1, -4) * d, Vector2(7, 5) * d), IRON.darkened(0.25))
			"moon":
				view.is_broken(at, float(mark.radius) * DarkStageView.K, Color(MOON, 0.7))
			"bones":
				for bone: Vector2 in [Vector2(-6, 0), Vector2(0, -3), Vector2(5, 1)]:
					view.draw_line(at + (bone + Vector2(-3, 1)) * d, at + (bone + Vector2(3, -1)) * d, BONE, 1.6 * d)
			"coins":
				for coin: Vector2 in [Vector2(-9, 2), Vector2(-3, 5), Vector2(4, 4), Vector2(10, 1), Vector2(0, -2)]:
					view.draw_circle(at + coin * d, 2.0 * d, DarkHud.DARK)
					view.draw_circle(at + coin * d, 1.4 * d, DarkBattleScene.GOLD)
				view.foot_ring(at_stage(view, mark), 19.0, DarkBattleScene.GOLD, 1.5, true)
			"oil":  # 날아오는 등 기름: 불이 될 자리
				var beat: float = 0.5 + 0.5 * sin(Time.get_ticks_msec() / 60.0)
				view.draw_circle(at, float(mark.radius) * DarkStageView.K * d, Color(1.0, 0.45, 0.1, 0.12 + 0.12 * beat))
				view.is_broken(at, float(mark.radius) * DarkStageView.K, Color("ff7a2c"), 2.5)
			"scent":  # 영주의 냄새가 남은 자리: 피어오르는 보랏빛 김 (그림 여섯 컷)
				_prop(view, "a2_scent", at, Vector2(20, 36), Color.WHITE, 6, int(Time.get_ticks_msec() / 130.0) % 6)
			"trail":  # 맡는 중: 손을 쓴 자리에서 아스트라의 코까지 이어진 냄새 띠. 밝은 마디가 코 쪽으로 흐름
				_draw_trail(view, at - Vector2(0, 8.0 * d), view.chest(mark.from as DarkUnit) - Vector2(0, 6.0 * d), d)
			"tower":  # 종틀에 걸린 종. 둘레의 금빛 줄이 다 차면 울림 · 울리는 동안은 흔들리고 소리가 퍼짐
				_draw_tower(view, at, d, mark, false)
			"door":  # 용광로 문: 화로의 입을 덮는 쇠문
				if bool(mark.on):
					view.draw_rect(Rect2(at + Vector2(-20, -32) * d, Vector2(40, 33) * d), Color("ffb347"))
					view.draw_rect(Rect2(at + Vector2(-15, -27) * d, Vector2(30, 27) * d), Color("fff0b0"))
				else:
					view.draw_rect(Rect2(at + Vector2(-20, -32) * d, Vector2(40, 33) * d), DarkHud.DARK)
					view.draw_rect(Rect2(at + Vector2(-18, -30) * d, Vector2(36, 29) * d), Color("4a4650"))
					view.draw_rect(Rect2(at + Vector2(-18, -30) * d, Vector2(36, 3) * d), Color("6c6874"))
					view.draw_rect(Rect2(at + Vector2(-18, -16) * d, Vector2(36, 2) * d), Color("2c2832"))
					view.draw_rect(Rect2(at + Vector2(9, -14) * d, Vector2(4, 6) * d), Color("c08a3e"))
			"mirror":  # 거울 (온전 · 금 하나 · 금 둘)에서 제 빛 웅덩이까지 같은 색의 빛줄기
				_draw_beam(view, at, d, mark)
				_ground(view, at + Vector2(0, 27.0 if bool(mark.big) else 19.0) * d, 20.0 if bool(mark.big) else 15.0)
				_prop(view, "a2_mirror_chase" if bool(mark.big) else "a2_mirror", at, Vector2(18, 36) if bool(mark.big) else Vector2(14, 26), _shade(view, mark.pos), 3, clampi(int(mark.cracks), 0, 2))
			"pillar":  # 기둥과 그 그늘
				view.draw_circle(at, float(mark.radius) * DarkStageView.K * d, Color(0.1, 0.07, 0.18, 0.45))
				_ground(view, at, 17.0)
				_prop(view, "a2_pillar", at, Vector2(15, 60), _shade(view, mark.pos))
			"exit":  # 등을 들고 나갈 곳: 왼쪽을 가리키는 화살표 셋
				var on: float = fposmod(Time.get_ticks_msec() / 300.0, 3.0)
				for i in 3:
					var tip: Vector2 = at + Vector2(6.0 - 9.0 * i, 0.0) * d
					view.draw_polyline(PackedVector2Array([tip + Vector2(6, -7) * d, tip, tip + Vector2(6, 7) * d]), Color(DarkBattleScene.GOLD, 1.0 if int(on) == i else 0.4), 2.5 * d)
				view.say(at - Vector2(0, 20.0 * d), "출구", DarkBattleScene.GOLD)
			"ring", "pray":
				view.foot_ring(at_stage(view, mark), float(mark.get("radius", 19.0)), mark.get("color", Color("ffe9a0")), 1.5)


## 2막 소품 그림 (assets/pixel/battle/props): hold = 그림의 이 도트가 at에 놓임. cells = 가로로 늘어선 컷 수
func _prop(view: DarkStageView, id: String, at: Vector2, hold: Vector2, tint: Color = Color.WHITE, cells: int = 1, cell: int = 0) -> void:
	var tex: Texture2D = DarkHud.tex("props/" + id)
	if tex == null:
		return
	var d: float = view.dot()
	var box := Vector2(tex.get_width() / float(cells), tex.get_height())
	view.draw_texture_rect_region(tex, Rect2((at - hold * d).round(), box * d), Rect2(Vector2(box.x * cell, 0), box), tint)


## 소품의 바닥 그림자: 발 둘레에 넓고 옅게 한 겹, 좁고 짙게 한 겹
func _ground(view: DarkStageView, foot: Vector2, wide: float) -> void:
	var d: float = view.dot()
	for i in 2:
		view.draw_set_transform(foot + Vector2(wide * 0.18, 0) * d, 0.0, Vector2(1.0, 0.3))
		view.draw_circle(Vector2.ZERO, wide * (0.95 - 0.3 * i) * d, Color(DarkHud.DARK, 0.3))
	view.draw_set_transform(Vector2.ZERO)


## 어둠 속에 선 소품은 인물처럼 푸르게 가라앉힘
func _shade(view: DarkStageView, p: Vector2) -> Color:
	return DarkStageView.TINT_LIT if view.battle_logic().is_lit(p) else DarkStageView.TINT_DARK


## 굵은 냄새 띠: 검은 테 · 보라 · 안쪽 밝은 줄
func _draw_trail(view: DarkStageView, from: Vector2, nose: Vector2, d: float) -> void:
	var line := PackedVector2Array()
	var clock: float = Time.get_ticks_msec() / 1000.0
	var side: Vector2 = (nose - from).normalized().orthogonal()
	for i in 25:
		var u: float = i / 24.0
		line.append(from.lerp(nose, u) + side * sin(u * 10.0 - clock * 4.0) * 7.0 * d * sin(u * PI))
	view.draw_polyline(line, Color(DarkHud.DARK, 0.7), 9.0 * d)
	view.draw_polyline(line, Color("8a4cd0", 0.9), 6.0 * d)
	view.draw_polyline(line, Color("c48cf4"), 2.5 * d)
	for i in 5:
		var at: Vector2 = line[int(fposmod(i / 5.0 + clock * 0.9, 1.0) * 24.0)]
		view.draw_rect(Rect2((at - Vector2(3, 3) * d).round(), Vector2(6, 6) * d), Color("f0d8ff"))


## 종틀과 종 (그림 a2_bell_frame · a2_bell): 안내 줄에 안 가리게 자리에서 아래로 섬
func _draw_tower(view: DarkStageView, at: Vector2, d: float, mark: Dictionary, over: bool) -> void:
	var ring: bool = bool(mark.ring)
	var hang: Vector2 = at + Vector2(0, 1) * d
	var see: float = 1.0  # 강적이 종 뒤에 서면 종을 비치게
	if over and gimmick.boss != null and gimmick.boss.on_stage() and absf(view.seat(gimmick.boss).x - float((mark.pos as Vector2).x)) < 70.0 and view.seat(gimmick.boss).y < 200.0:
		see = 0.35
	if not over:
		for x: float in [-16.0, 17.0]:
			_ground(view, at + Vector2(x, 36.0) * d, 9.0)
		_prop(view, "a2_bell_frame", at, Vector2(24, 8), DarkStageView.TINT_DARK if ring else DarkStageView.TINT_LIT)
		return
	var mid: Vector2 = hang + Vector2(0, 12.0 * d)
	if ring:  # 소리가 퍼짐
		for i in 3:
			var t: float = fposmod(Time.get_ticks_msec() / 1100.0 + i / 3.0, 1.0)
			view.draw_ring(mid, 16.0 + 40.0 * t, Color(DarkBattleScene.GOLD, 0.75 * see * (1.0 - t)), 2.0)
	else:
		var full: float = clampf(float(mark.ratio), 0.0, 1.0)
		view.draw_arc(mid, 19.0 * d, -PI / 2.0, -PI / 2.0 + TAU, 48, Color(DarkHud.DARK, 0.55), 3.5 * d)
		if full > 0.01:
			view.draw_arc(mid, 19.0 * d, -PI / 2.0, -PI / 2.0 + TAU * full, 48, Color(DarkBattleScene.GOLD, see), 2.0 * d)
	var tex: Texture2D = DarkHud.tex("props/a2_bell")
	if tex != null:
		view.draw_set_transform(hang, sin(Time.get_ticks_msec() / 110.0) * 0.4 if ring else 0.0, Vector2(d, d))
		view.draw_texture(tex, Vector2(-13, -1), Color(1, 1, 1, see))
		view.draw_set_transform(Vector2.ZERO)


## 거울 i의 색: 거울의 빛줄기와 웅덩이 테가 같은 색
const MIRROR_TINTS: Array[Color] = [Color("ffd76b"), Color("7ff0c0"), Color("8fd0ff"), Color("ff3b52")]


## 거울에서 그 거울이 비추는 웅덩이까지의 빛줄기. 커서가 거울 위면 그 짝만 또렷하게
func _draw_beam(view: DarkStageView, at: Vector2, d: float, mark: Dictionary) -> void:
	var tint: Color = MIRROR_TINTS[int(mark.index) % MIRROR_TINTS.size()]
	var pool: Vector2 = view.to_view(mark.pool)
	var wide: float = float(mark.radius) * DarkStageView.K * d
	var picked: bool = scene.mouse_on and scene.enemy_at(scene.mouse_stage) == mark.mirror
	if pool.distance_to(at) > wide:
		var side: Vector2 = (pool - at).normalized().orthogonal()
		var a: Vector2 = pool + side * wide * 0.96
		var b: Vector2 = pool - side * wide * 0.96
		view.draw_colored_polygon(PackedVector2Array([at + side * 6.0 * d, a, b, at - side * 6.0 * d]), Color(tint, 0.3 if picked else 0.10 if bool(mark.big) else 0.04))
		view.draw_line(at + side * 6.0 * d, a, Color(tint, 0.9 if picked else 0.4 if bool(mark.big) else 0.12), d)
		view.draw_line(at - side * 6.0 * d, b, Color(tint, 0.9 if picked else 0.4 if bool(mark.big) else 0.12), d)
	if not bool(mark.big):
		view.draw_arc(pool, wide, 0.0, TAU, 64, Color(tint, 1.0 if picked else 0.25), (3.0 if picked else 1.0) * d)
		return
	# 큰 거울: 영주를 쫓는 빛. 굵은 붉은 테와 눈, 안으로 향한 네 이빨
	var beat: float = 0.5 + 0.5 * sin(Time.get_ticks_msec() / 160.0)
	view.draw_arc(pool, wide, 0.0, TAU, 64, Color(DarkHud.DARK, 0.8), 6.0 * d)
	view.draw_arc(pool, wide, 0.0, TAU, 64, tint, (3.0 + beat) * d)
	for i in 4:
		var way := Vector2.from_angle(TAU * i / 4.0 + Time.get_ticks_msec() / 2400.0)
		var off: Vector2 = way.orthogonal() * 5.0 * d
		view.draw_colored_polygon(PackedVector2Array([pool + way * wide + off, pool + way * (wide - 11.0 * d), pool + way * wide - off]), tint)
	var eye := PackedVector2Array()
	for i in 24:
		var a: float = TAU * i / 24.0
		eye.append(pool + Vector2(cos(a) * 17.0, sin(a) * absf(sin(a)) * 8.0) * d)
	view.draw_colored_polygon(eye, Color(DarkHud.DARK, 0.55))
	eye.append(eye[0])
	view.draw_polyline(eye, tint, 2.0 * d)
	view.draw_circle(pool, (4.0 + beat) * d, tint)


func at_stage(view: DarkStageView, mark: Dictionary) -> Vector2:
	return view.seat(mark.unit as DarkUnit)


## 몸 위: 남은 초 · 성문 등 · 기도 표시 · 퍼지는 고리
func draw_over(view: DarkStageView) -> void:
	var d: float = view.dot()
	for mark in gimmick.marks():
		var unit: DarkUnit = mark.get("unit") as DarkUnit
		var top: Vector2 = view.unit_top(unit) if unit != null else view.to_view(mark.pos) - Vector2(0, 14.0 * d)
		if String(mark.shape) == "tower":  # 종과 고리는 사람들 위에 (앞에 선 동료가 안 가리게)
			_draw_tower(view, view.to_view(mark.pos), d, mark, true)
			if String(mark.get("text", "")) != "":
				view.say(view.to_view(mark.pos) + Vector2(0, 50.0 * d), String(mark.text), DarkBattleScene.GOLD)
		elif String(mark.shape) == "lantern":
			_draw_lantern(view, d, mark)
		elif String(mark.shape) in ["exit", "scent", "pillar", "oil", "door", "trail"]:
			continue
		elif String(mark.shape) == "mirror" and bool(mark.big):  # 큰 거울이 버틸 손의 수: 붉은 칸 셋
			var head: Vector2 = view.to_view(mark.pos) - Vector2(0, 42.0 * d)
			for i in 3:
				var pip := Rect2((head + Vector2((i - 1) * 10.0 - 4.0, -4.0) * d).round(), Vector2(8, 6) * d)
				view.draw_rect(pip.grow(d), DarkHud.DARK)
				view.draw_rect(pip, MIRROR_TINTS[3] if i < 3 - int(mark.cracks) else Color("4a2430"))
		elif String(mark.shape) == "white_lamp":
			_draw_white_lamp(view, d, mark)
		elif String(mark.shape) == "door_held":
			_draw_held_door(view, d, mark)
		elif String(mark.shape) == "lamp":
			_draw_lamp(view, top + Vector2(16, 14) * d, d, mark)
		elif String(mark.shape) == "candle":
			_draw_candle(view, top + Vector2(-15, 16) * d, d)
		elif String(mark.shape) == "pray":
			view.say(top - Vector2(0, 12.0 * d), "기도 중", Color("ffe9a0"))
		elif String(mark.get("text", "")) != "":
			view.say(top - Vector2(0, 12.0 * d), String(mark.text), DarkBattleScene.GOLD if String(mark.shape) != "moon" else MOON)
	for wave in _waves:
		var t: float = 1.0 - float(wave.left) / 0.7
		view.draw_ring(view.to_view(wave.pos), 10.0 + 50.0 * t, Color(wave.color as Color, 1.0 - t), 2.0)


func _draw_bell(view: DarkStageView, at: Vector2, d: float, swing: bool) -> void:
	var tilt: float = sin(Time.get_ticks_msec() / 90.0) * 2.0 if swing else 0.0
	view.draw_rect(Rect2(at + Vector2(-9, -26) * d, Vector2(2, 26) * d), Color("5a4334"))
	view.draw_rect(Rect2(at + Vector2(7, -26) * d, Vector2(2, 26) * d), Color("5a4334"))
	view.draw_rect(Rect2(at + Vector2(-10, -28) * d, Vector2(20, 3) * d), Color("6b5140"))
	var hang: Vector2 = at + Vector2(tilt, -24) * d
	view.draw_colored_polygon(PackedVector2Array([hang + Vector2(-2, 0) * d, hang + Vector2(2, 0) * d, hang + Vector2(5, 10) * d, hang + Vector2(-5, 10) * d]), Color("c79a3e"))
	view.draw_rect(Rect2(hang + Vector2(-1, 10) * d, Vector2(2, 3) * d), DarkHud.DARK)
	if swing:
		view.say(at - Vector2(0, 38.0 * d), "종으로 가는 중", DarkBattleScene.RED)


## 성문 등: 등불 + 남은 빛 칸 (아래 점)
func _draw_lamp(view: DarkStageView, at: Vector2, d: float, mark: Dictionary) -> void:
	var swing: bool = bool(mark.get("swing", false))
	at.x += (sin(Time.get_ticks_msec() / 60.0) * 2.0 if swing else 0.0) * d
	view.draw_circle(at, 9.0 * d, Color(1.0, 0.85, 0.45, 0.25))
	view.draw_rect(Rect2(at + Vector2(-4, -5) * d, Vector2(8, 10) * d), DarkHud.DARK)
	view.draw_rect(Rect2(at + Vector2(-2, -3) * d, Vector2(4, 6) * d), Color("ffe08a"))
	view.draw_rect(Rect2(at + Vector2(-5, -7) * d, Vector2(10, 2) * d), Color("a8843a"))
	for i in int(mark.most):
		var dot: Vector2 = at + Vector2(-8.0 + 4.0 * i, 9.0) * d
		view.draw_rect(Rect2(dot, Vector2(3, 3) * d), DarkBattleScene.GOLD if i < int(mark.steps) else Color("3a3346"))


## 이졸데의 백야등 (그림 a2_white_lamp 다섯 칸): 이졸데 곁에 크게. 칸이 줄수록 안의 불이 작아지고, 아래 네 구슬이 남은 칸
func _draw_white_lamp(view: DarkStageView, d: float, mark: Dictionary) -> void:
	var steps: int = int(mark.steps)
	var at: Vector2 = view.foot_at(view.seat(mark.unit as DarkUnit)) + Vector2(38.0, 4.0) * d
	at.x += (sin(Time.get_ticks_msec() / 60.0) * 1.5 if bool(mark.swing) else 0.0) * d
	for i in steps + 1:
		view.draw_circle(at - Vector2(0, 16.0 * d), (14.0 + 6.0 * i) * d, Color(1.0, 0.97, 0.85, 0.10))
	_ground(view, at, 15.0)
	_prop(view, "a2_white_lamp", at, Vector2(15, 38), Color.WHITE, 5, clampi(steps, 0, 4))
	if steps == int(mark.most):  # 아직 한 칸도 못 줄였을 때만
		_draw_call_line(view, at - Vector2(0, 20.0 * d), d)
	for i in int(mark.most):
		var bead: Vector2 = at + Vector2((i - (int(mark.most) - 1) / 2.0) * 8.0, 6.0) * d
		view.draw_circle(bead, 3.2 * d, DarkHud.DARK)
		view.draw_circle(bead, 2.2 * d, Color("fff6cc") if i < steps else Color("4a4460"))


## 지금 부르면 등이 어두워질 동료: 카드에서 백야등까지 금빛 줄 + 카드 위의 튀는 화살표
func _draw_call_line(view: DarkStageView, lamp_at: Vector2, d: float) -> void:
	var who: DarkUnit = gimmick.call_hint()
	if who == null or not scene.ally_cards.has(who) or scene.paused or scene.auto:
		return
	var card: Control = scene.ally_cards[who]
	var box: Rect2 = view.get_global_transform().affine_inverse() * card.get_global_rect()
	var hop: float = absf(sin(Time.get_ticks_msec() / 220.0)) * 5.0 * d
	var top: Vector2 = Vector2(box.get_center().x, box.position.y - 6.0 * d - hop)
	view.draw_line(top, lamp_at, Color(DarkHud.DARK, 0.6), 4.0 * d)
	view.draw_dashed_line(top, lamp_at, Color(DarkBattleScene.GOLD, 0.9), 2.0 * d, 7.0 * d)
	view.draw_colored_polygon(PackedVector2Array([top + Vector2(-9, -8) * d, top + Vector2(9, -8) * d, top + Vector2(0, 4) * d]), DarkBattleScene.GOLD)


## 브론이 든 용광로 문짝: 싸우는 쪽은 달아올라 환하고, 놓치면 발치에 누움
func _draw_held_door(view: DarkStageView, d: float, mark: Dictionary) -> void:
	var boss: DarkUnit = mark.unit as DarkUnit
	var foot: Vector2 = view.foot_at(view.seat(boss))
	if bool(mark.down):
		view.draw_rect(Rect2(foot + Vector2(-40, -4) * d, Vector2(34, 9) * d), DarkHud.DARK)
		view.draw_rect(Rect2(foot + Vector2(-39, -3) * d, Vector2(32, 6) * d), Color("4a4650"))
		view.draw_rect(Rect2(foot + Vector2(-39, -3) * d, Vector2(32, 1) * d), Color("6c6874"))
		return
	var foe: DarkUnit = gimmick.logic.nearest_foe(boss)
	var way: float = -1.0 if foe == null or foe.pos.x <= boss.pos.x else 1.0
	var box := Rect2(foot + Vector2(27.0 * way - 5.0, -33.0) * d, Vector2(10, 35) * d)  # 몸에서 한 걸음 앞: HP 바와 수염을 안 덮게
	_ground(view, foot + Vector2(27.0 * way, 1.0) * d, 9.0)
	view.draw_rect(box.grow(d), DarkHud.DARK)
	view.draw_rect(box, Color("4a4650"))
	for y: float in [3.0, 17.0, 30.0]:
		view.draw_rect(Rect2(box.position + Vector2(0, y) * d, Vector2(10, 2) * d), Color("6c6874"))
	var hot := Rect2(box.position + Vector2(7.0 if way > 0.0 else 0.0, 0) * d, Vector2(3, 35) * d)
	view.draw_rect(hot, Color("ff9a3c"))
	view.draw_rect(Rect2(hot.position + Vector2(2.0 if way > 0.0 else 0.0, 0) * d, Vector2(1, 35) * d), Color("fff0b0"))


## 훔칠 등 (그림 props/lantern): 걸린 등은 기둥에, 든 등은 영주나 적의 손 옆에. 누르는 동안 둘레에 차오르는 고리
func _draw_lantern(view: DarkStageView, d: float, mark: Dictionary) -> void:
	var foot: Vector2 = view.foot_at(mark.pos)
	var at: Vector2 = foot - Vector2(0, 9.0 * d)
	if bool(mark.held):
		at = view.foot_at(view.lord_at()) + Vector2(-11.0, -20.0) * d
	elif mark.get("unit") != null:
		at = view.foot_at(view.seat(mark.unit as DarkUnit)) + Vector2(11.0, -20.0) * d
	elif bool(mark.home):
		at = foot - Vector2(0, 24.0 * d)
		view.draw_rect(Rect2(foot + Vector2(8, -40) * d, Vector2(3, 41) * d), DarkHud.DARK)
		view.draw_rect(Rect2(foot + Vector2(9, -39) * d, Vector2(1, 39) * d), Color("6b5140"))
		view.draw_rect(Rect2(foot + Vector2(-2, -40) * d, Vector2(12, 3) * d), DarkHud.DARK)
		view.draw_rect(Rect2(foot + Vector2(-1, -39) * d, Vector2(11, 1) * d), Color("6b5140"))
	var beat: float = 0.5 + 0.5 * sin(Time.get_ticks_msec() / 220.0)
	view.draw_circle(at, (13.0 + beat) * d, Color(1.0, 0.85, 0.45, 0.22))
	var tex: Texture2D = DarkHud.tex("props/lantern")
	if tex != null:
		view.draw_texture_rect(tex, Rect2(at - Vector2(8, 10) * d, Vector2(16, 20) * d), false)
	if bool(mark.still):
		view.draw_arc(at, 17.0 * d, 0.0, TAU, 40, Color(DarkBattleScene.GOLD, 0.35 + 0.35 * beat), 1.5 * d)
	if float(mark.ratio) > 0.0:
		view.draw_arc(at, 17.0 * d, -PI / 2.0, -PI / 2.0 + TAU * minf(float(mark.ratio), 1.0), 40, DarkHud.DARK, 6.0 * d)
		view.draw_arc(at, 17.0 * d, -PI / 2.0, -PI / 2.0 + TAU * minf(float(mark.ratio), 1.0), 40, Color.WHITE, 3.0 * d)


## 촛불지기가 든 초 (임시 도형)
func _draw_candle(view: DarkStageView, at: Vector2, d: float) -> void:
	var flick: float = sin(Time.get_ticks_msec() / 80.0)
	view.draw_circle(at, 10.0 * d, Color(1.0, 0.85, 0.45, 0.22))
	view.draw_rect(Rect2(at + Vector2(-2, 0) * d, Vector2(4, 9) * d), Color("efe6cf"))
	view.draw_circle(at + Vector2(flick * 0.5, -3.0) * d, 2.6 * d, Color("ffb84a"))
	view.draw_circle(at + Vector2(flick * 0.5, -2.4) * d, 1.4 * d, Color("fff2b0"))
