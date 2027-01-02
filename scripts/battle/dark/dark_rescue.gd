class_name DarkRescue
extends Control
## 동료 구출 전투 (C-259)의 화면: 전투 화면 (DarkBattleScene) 위에 한 겹.
## 규칙은 DarkRescueRunner, 여기서는 멈춘 동안의 대사 · 서약 (등 + 되찾은 스킬) · 부를 적 가리키기 · 기다리는 동료의 모습만.
## 웹으로 치면 게임 캔버스 위의 대화 모달. 클릭 · Space · Enter = 다음, Esc · 「건너뛰기」 = 이어지는 대사를 한꺼번에 넘김.
## 고치는 임시 도형 (그림은 C-261 몫)

const LINE_TOP: float = 6.0  # 안내 글 자리 (도트, 양옆 칸과 같은 높이)
const TYPE_SPEED: float = 34.0  # 초당 글자
const SAY_SECONDS: float = 3.0
## 고치가 찢어져 떨어지는 초
const DROP_SECONDS: float = 0.5
## 이름을 따로 단 적의 그림 크기
const BIG: float = 1.5
const LORD: String = "미라벨"
const SILK := Color("d9d6e6")
const SILK_LOW := Color("8f8aa6")
const WOOD := Color("5a4436")
const WOOD_LOW := Color("32262a")
const STONE := Color("5d6072")
const STONE_LOW := Color("34364a")
const GLOW_GOLD := Color("f2cf7a")
const GLOW_RED := Color("e04a5c")
## 엘린의 빛이 켜졌다 꺼지는 초
const GLOW_SECONDS: float = 1.4

var scene: DarkBattleScene
var runner: DarkRescueRunner
var _line: Label
var _hint: String = ""
var _said: String = ""
var _say_left: float = 0.0
var _shown: float = 0.0
var _t: float = 0.0
var _oath: OathScene = null
var _skip: Button
## 기다리는 동료 이름 → 무대 자리 · 풀려난 뒤 지난 초 (-1 = 아직) · 모습 (cocoon 고치 · rope 밧줄 · hide 오두막 뒤 · grave 무덤 곁 · camp 모닥불 곁) · 그림
var _hung: Dictionary = {}
var _drop: Dictionary = {}
var _looks: Dictionary = {}
var _figures: Dictionary = {}
## 엘린의 빛: 켜진 뒤 지난 초 (-1 = 없음) · 색
var _glow: float = -1.0
var _glow_color: Color = GLOW_GOLD


func _init(p_scene: DarkBattleScene) -> void:
	scene = p_scene
	runner = scene.battle.beats
	name = "Rescue"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for row in runner.rows:
		if String(row["do"]) == "free":
			_hung[String(row.who)] = DarkRescueRunner.point(row.args[0])
			_drop[String(row.who)] = -1.0
			var look: String = String(row.args[0]).get_slice(":", 2)
			_looks[String(row.who)] = look if look != "" and String(row.args[0]).count(":") > 1 else "cocoon"
			_figures[String(row.who)] = DarkActor.new(String(OathScene.ACTORS.get(DarkBattleScene.FACE_BY_NAME.get(row.who, ""), "")))
	runner.beat.connect(_on_beat)


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	for node: Control in [scene.dawn_bar, scene.dawn_label]:  # 구출 전투는 새벽빛이 없음
		node.visible = false
	_line = scene.line_label("RescueLine", Color(1.0, 0.92, 0.7))
	_line.add_theme_stylebox_override("normal", scene.line_box(Color(DarkHud.SILVER, 0.8)))
	scene.center(_line, "tc", LINE_TOP)
	scene.lesson_label = _line
	_skip = GameTheme.skip_button("RescueSkip", skip_talk)
	_skip.visible = false
	add_child(_skip)
	_show_cards()


## 이 동안 시간이 멈춤: 대사 · 서약 · 되찾은 스킬을 쓸 때까지 ([자동]이면 기다리지 않음)
func waiting() -> bool:
	return not scene.over and not runner.held.is_empty() and not (scene.auto and _held() == "learn")


func _held() -> String:
	return String(runner.held.get("do", ""))


func _on_beat(id: String, row: Dictionary) -> void:
	match id:
		"talk":
			_shown = 0.0
			_t = 0.0
			scene.cancel_aim()
		"hint":
			_hint = row.text
		"say":
			_said = ("%s 「%s」" % [row.who, row.text]) if row.who != "" else String(row.text)
			_say_left = SAY_SECONDS
		"free":
			_drop[String(row.who)] = DROP_SECONDS if scene.quick else 0.0
			_show_cards()
		"oath":
			scene.open_new_slots()
			if not scene.quick:
				_open_oath(String(row.who), String(row.text))
		"learn":
			scene.cancel_aim()
		"glow":
			_glow = 0.0
			_glow_color = GLOW_RED if row.args[0] == "red" else GLOW_GOLD
		"spawn":  # 이름을 따로 단 적 (어미 거미)은 크게
			for unit in scene.battle.stage_units:
				var who: DarkActor = scene.stage_view.actor(unit) if String(row.args[0]).contains("name=%s" % unit.data.display_name) else null
				if who != null:
					who.size = BIG


## 아직 매달린 동료의 카드는 숨김
func _show_cards() -> void:
	for unit: DarkUnit in scene.ally_cards:
		(scene.ally_cards[unit] as Control).visible = unit.entered


## 서약: 영주 집 지하에 등이 켜지고 스킬이 돌아옴 (OathScene의 두 쪽만. 약속의 말은 앞의 대사가 함)
func _open_oath(skill_id: String, line: String) -> void:
	scene.cancel_aim()
	_oath = OathScene.new()
	_oath.name = "OathScene"
	_oath.friend = DarkActor.new("bram")
	_oath.lit = clampi(_oaths_before() + 1, 1, OathScene.LAMPS)
	_oath.pages.assign([{"kind": "lamp"}, {"kind": "skill", "id": skill_id, "line": line}])
	_oath.finished.connect(func() -> void:
		_oath.queue_free()
		_oath = null
		runner.go_on())
	add_child(_oath)


## 이 전투 전에 맺은 서약 수. 시험판 (런 없음)은 같이 온 동료 수
func _oaths_before() -> int:
	if scene.in_night():
		return GameStore.now.run.rescue_log.oath_done.size()
	var count: int = 0
	for unit in scene.battle.stage_units:
		if unit.is_ally() and not _hung.has(unit.get_display_name()):
			count += 1
	return count


# ── 대사 ──────────────────────────────────────────────

func advance() -> void:
	if _held() != "talk" or scene.over:
		return
	if _shown < String(runner.held.text).length():
		_shown = 9999.0
		return
	runner.go_on()


## 이어지는 대사만 넘김 (서약 · 배우기는 그대로)
func skip_talk() -> void:
	while _held() == "talk":
		runner.go_on()


func _talking() -> bool:
	return _held() == "talk" and not scene.over


func _input(event: InputEvent) -> void:
	if not _talking() or not event is InputEventKey:
		return
	get_viewport().set_input_as_handled()  # 대사 동안은 전투 키가 안 먹음
	if not event.is_pressed() or event.is_echo():
		return
	if event.is_action_pressed("ui_cancel"):
		skip_talk()
	elif event.is_action_pressed("ui_accept"):
		advance()


func _gui_input(event: InputEvent) -> void:
	var click := event as InputEventMouseButton
	if _talking() and click != null and click.pressed and click.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		advance()


func _process(delta: float) -> void:
	_t += delta
	_shown += delta * TYPE_SPEED
	for named: String in _drop:
		if float(_drop[named]) >= 0.0:
			_drop[named] = float(_drop[named]) + delta
	if _glow >= 0.0:
		_glow = _glow + delta if _glow < GLOW_SECONDS else -1.0
	mouse_filter = Control.MOUSE_FILTER_STOP if _talking() else Control.MOUSE_FILTER_IGNORE
	_skip.visible = _talking()
	_skip.position = _talk_box().position + Vector2(_talk_box().size.x - _skip.size.x, -_skip.size.y - 6.0)
	if scene.over and _oath != null:  # 서약 중에 AI 자동전투로 끝낸 경우
		_oath.queue_free()
		_oath = null
	_say_left = maxf(_say_left - (0.0 if scene.paused else delta), 0.0)
	_line.text = _lesson() if _held() == "learn" else (_said if _say_left > 0.0 else _hint)
	_line.reset_size()
	_line.position.x = _line_middle() - scene.size.x / 2.0 - _line.size.x / 2.0
	_line.visible = _line.text != "" and not _talking() and not scene.over
	_line.add_theme_color_override("font_color", DarkHud.GOLD if _held() == "learn" else Color(1.0, 0.92, 0.7))
	queue_redraw()


## 안내 글의 가운데: 왼쪽 이름 칸과 오른쪽 목격자 칸 사이 (둘 다 안 가리게)
func _line_middle() -> float:
	return (scene.foe_line.get_global_rect().end.x + scene.witness.get_global_rect().position.x) / 2.0


## 배우는 스킬의 안내 글. {칸} = 그 스킬이 있는 칸 번호
func _lesson() -> String:
	return String(runner.held.text).replace("{칸}", str(_slot_of(runner.learning) + 1))


func _slot_of(skill_id: String) -> int:
	for i in scene.battle.lord_skills.size():
		if scene.battle.lord_skills[i].id == skill_id:
			return i
	return -1


## 결과 창의 한 줄
func result_tip() -> String:
	var who: String = " · ".join(PackedStringArray(_hung.keys()))
	if scene.battle.get_result() == BattleOutcome.Result.VICTORY:
		return "%s 새벽까지 함께합니다. 더 싸워도, 힘들면 바로 성으로 돌아가도 됩니다." % BattleTypes.josa(who, "이", "가")
	if scene.in_night():
		return "%s 아직 버티고 있어요. 구할 때까지 그 자리에 있으니 내일 밤 다시 가세요." % BattleTypes.josa(who, "은", "는")
	return "%s 구하지 못했어요. 「다시 사냥」으로 처음부터 해 볼 수 있어요." % BattleTypes.josa(who, "을", "를")


# ── 그리기 ────────────────────────────────────────────

func _draw() -> void:
	if scene.over:
		return
	if _talking():
		_draw_talk()
	elif _held() == "learn" and waiting():
		_draw_lesson()


func _talk_box() -> Rect2:
	return Rect2(size.x * 0.14, size.y - 158.0, size.x * 0.72, 118.0)


func _draw_talk() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.02, 0.0, 0.05, 0.35))
	var who: String = String(runner.held.who)
	var text: String = String(runner.held.text)
	var box: Rect2 = _talk_box()
	draw_style_box(MoonTheme.talk(), box)
	var pad: float = 22.0
	var face: Texture2D = _face(who)
	if face != null:
		var frame := Rect2(box.position + Vector2(12, 12), Vector2(102, 94))
		draw_rect(frame, Color("3a1020") if who == LORD else DarkHud.DARK)
		if who == LORD:
			draw_texture_rect_region(face, frame, Rect2(18, 20, 300, 276))
		else:
			draw_texture_rect(face, frame, false)
		draw_rect(frame, DarkHud.SILVER_LOW, false, 2.0)
		pad = 132.0
	DarkHud.text_px(self, box.position + Vector2(pad, 16), who, DarkHud.GOLD, "s")
	DarkHud.text_px(self, box.position + Vector2(pad, 48), "「%s」" % text.left(int(_shown)), DarkHud.INK, "t")
	if _shown >= text.length() and fmod(_t, 1.0) < 0.6:
		DarkHud.text_px(self, box.end - Vector2(20, 28), "▼", DarkHud.SUB, "s", 1)


func _face(who: String) -> Texture2D:
	if who == LORD:
		return DarkHud.tex("res://assets/portraits/mirabel_smug.png")
	var id: String = String(DarkBattleScene.FACE_BY_NAME.get(who, ""))
	return DarkHud.tex("ally/face_" + id) if id != "" else null


## 배우는 스킬: 칸에 금색 테 + 부를 적에 금색 고리와 걸어 나올 길
func _draw_lesson() -> void:
	var slot: int = _slot_of(runner.learning)
	if slot >= 0 and slot < scene.skill_buttons.size():
		draw_set_transform(scene.skill_buttons[slot].global_position - global_position)
		DarkHud.glow(self, 0, 0, 51, 60, DarkHud.GOLD)
		draw_set_transform(Vector2.ZERO)
	var view: DarkStageView = scene.stage_view
	var origin: Vector2 = view.global_position - global_position
	for target in lesson_targets():
		var from: Vector2 = origin + view.to_view(view.seat(target)) - Vector2(0.0, 18.0)
		draw_arc(from, 38.0 + sin(_t * 5.0) * 3.0, 0.0, TAU, 40, DarkHud.GOLD, 3.0)
		if runner.learning == "dh_tether":
			_draw_throw_way(target, from)
			continue
		if runner.learning != "dh_whisper":
			continue
		var out: Vector2 = target.pos
		while scene.battle.in_web(out):
			out.x -= 10.0
		var to: Vector2 = Vector2((origin + view.to_view(out - Vector2(60.0, 0.0))).x, from.y)
		draw_dashed_line(from - Vector2(44.0, 0.0), to, Color(DarkHud.GOLD, 0.75), 3.0, 14.0)
		for side: float in [-2.6, 2.6]:
			draw_line(to, to + Vector2.LEFT.rotated(side) * 18.0, Color(DarkHud.GOLD, 0.9), 3.0)


## 내던지기를 배울 때: 줄지어 선 적 쪽으로 날아갈 길 (금색) + 반대로 당기는 길 (점선, 흰 점이 끄는 쪽으로 흐름)
func _draw_throw_way(target: DarkUnit, from: Vector2) -> void:
	var view: DarkStageView = scene.stage_view
	var aim: Vector2 = Vector2.ZERO
	var near: float = INF
	for unit in scene.battle.stage_units:  # 가장 가까운 다른 적 쪽으로
		if unit != target and not unit.is_ally() and unit.on_stage() and unit.pos.distance_to(target.pos) < near:
			near = unit.pos.distance_to(target.pos)
			aim = view.to_view(unit.pos) - view.to_view(target.pos)
	if aim == Vector2.ZERO:
		return
	var way: Vector2 = aim.normalized()
	var back: Vector2 = from - way * 150.0
	draw_dashed_line(from - way * 44.0, back, Color(DarkHud.SILVER_HI, 0.85), 3.0, 12.0)
	draw_circle((from - way * 44.0).lerp(back, fmod(_t / 1.1, 1.0)), 6.0, Color.WHITE)
	var to: Vector2 = from + way * maxf(aim.length() + 40.0, 110.0)
	draw_line(from + way * 44.0, to, Color(DarkHud.GOLD, 0.85), 4.0)
	for side: float in [-2.6, 2.6]:
		draw_line(to, to + way.rotated(side) * 20.0, DarkHud.GOLD, 4.0)


## 배우는 스킬이 들을 사람들 (금색 고리): 속삭임 = 거미줄 안의 적 하나 · 돌아보지 마 = 달아나는 적 모두 · 불씨 삼키기 · 피안개 = 횃불 든 적 · 내던지기 = 맨 앞의 적 · 서약의 잔 = 피를 내줄 동료 · 박쥐 장막 = 횃불 든 적 모두 · 피의 가호 = 가장 다친 동료
func lesson_targets() -> Array[DarkUnit]:
	var logic: DarkBattleLogic = scene.battle
	var out: Array[DarkUnit] = []
	match runner.learning:
		"dh_oath":
			out.append(logic.oath_giver(null))
		"dh_stroke":  # 금색 선이 대신 가리킴 (DarkBattleScene.guide_line)
			return out
		"dh_bless":  # 가장 많이 다친 동료
			for unit in logic.stage_units:
				if unit.is_ally() and unit.on_stage() and (out.is_empty() or unit.hp_ratio() < out[0].hp_ratio()):
					out.assign([unit])
			return out
	for unit in logic.stage_units:
		if unit.is_ally() or not unit.on_stage():
			continue
		match runner.learning:
			"dh_whisper":  # 영주 쪽에 가장 가까운 하나
				if unit.can_be_lured() and logic.in_web(unit.pos):
					if out.is_empty():
						out.append(unit)
					elif unit.pos.x < out[0].pos.x:
						out[0] = unit
			"dh_dread":
				if unit.fleeing:
					out.append(unit)
			"dh_tether":  # 영주 쪽에 가장 가까운 하나: 그 뒤로 줄지어 있음
				if logic.can_fly(unit):
					if out.is_empty():
						out.append(unit)
					elif unit.pos.x < out[0].pos.x:
						out[0] = unit
			"dh_snuff", "dh_veil", "dh_mist":
				if unit.torch_radius > 0.0 and unit.torch_off <= 0.0:
					out.append(unit)
	out.erase(null)
	return out


## 몸보다 먼저 그리는 것 (DarkStageView가 부름): 종 · 기다리는 동료와 그 자리의 물건. 모두 임시 도형
func draw_on_stage(view: DarkStageView) -> void:
	if runner.rows.any(func(row: Dictionary) -> bool: return row["do"] == "spawn" and "|".join(row.args).contains(":bell")):
		_draw_bell(view)
	for named: String in _hung:
		match String(_looks[named]):
			"cocoon":
				_draw_cocoon(view, named)
			"rope":
				_draw_gallows(view, named)
			"hide":
				_draw_hut(view, named)
			"grave":
				_draw_graves(view, named)
			"camp":
				_draw_traps(view, named)
		if _glow >= 0.0:
			var fade: float = sin(PI * _glow / GLOW_SECONDS)
			for ring in 5:
				view.draw_circle(view.foot_of(_hung[named]) - Vector2(0, 28.0) * view.dot(), (14.0 + ring * 13.0) * view.dot(), Color(_glow_color, 0.13 * fade))


## 아직 안 풀려난 동료의 서 있는 모습
func _draw_figure(view: DarkStageView, named: String, at: Vector2, tint: Color) -> void:
	if float(_drop[named]) >= 0.0:
		return
	var who: DarkActor = _figures[named]
	who.t = _t
	who.face = -1
	if who.tex != null:
		view.draw_actor(who, at, tint, false)


func _draw_bell(view: DarkStageView) -> void:
	var d: float = view.dot()
	var foot: Vector2 = view.foot_of(DarkRescueRunner.BELL)
	var swing: float = sin(_t * 14.0) * 5.0 if runner.rung else 0.0
	view.draw_rect(Rect2(foot + Vector2(-13, -52) * d, Vector2(4, 52) * d), WOOD)
	view.draw_rect(Rect2(foot + Vector2(9, -52) * d, Vector2(4, 52) * d), WOOD)
	view.draw_rect(Rect2(foot + Vector2(-16, -56) * d, Vector2(32, 5) * d), WOOD)
	var top: Vector2 = foot + Vector2(swing * 0.3, -50.0) * d
	view.draw_colored_polygon(PackedVector2Array([top + Vector2(-3, 0) * d, top + Vector2(3, 0) * d, top + Vector2(8.0 + swing, 17.0) * d, top + Vector2(-8.0 + swing, 17.0) * d]), Color("a8843e"))
	view.draw_circle(top + Vector2(swing * 1.4, 18.0) * d, 2.5 * d, Color("5c4420"))


## 교수대: 기둥 · 가로대 · 목에 걸린 밧줄. 풀려나면 밧줄이 끊어져 흔들림
func _draw_gallows(view: DarkStageView, named: String) -> void:
	var d: float = view.dot()
	var foot: Vector2 = view.foot_of(_hung[named])
	var free: bool = float(_drop[named]) >= 0.0
	view.draw_rect(Rect2(foot + Vector2(22, -92) * d, Vector2(6, 92) * d), WOOD)
	view.draw_rect(Rect2(foot + Vector2(-8, -96) * d, Vector2(40, 6) * d), WOOD)
	view.draw_line(foot + Vector2(24, -74) * d, foot + Vector2(6, -91) * d, WOOD_LOW, 4.0 * d)
	view.draw_rect(Rect2(foot + Vector2(-16, -3) * d, Vector2(50, 6) * d), WOOD_LOW)
	_draw_figure(view, named, _hung[named], Color.WHITE)
	var rope := Color("c9b08a")
	if free:
		view.draw_line(foot + Vector2(0, -90) * d, foot + Vector2(sin(_t * 3.0) * 5.0, -72.0) * d, rope, 2.0 * d)
	else:
		view.draw_line(foot + Vector2(0, -90) * d, foot + Vector2(0, -42) * d, rope, 2.0 * d)
		view.draw_arc(foot + Vector2(0, -38) * d, 5.0 * d, 0.0, TAU, 14, rope, 2.0 * d)


## 사냥꾼 오두막: 세라가 처마 그늘에 서 있음
func _draw_hut(view: DarkStageView, named: String) -> void:
	_draw_prop(view, "hut", _hung[named], Vector2(60, 103))
	_draw_figure(view, named, _hung[named], Color(0.5, 0.52, 0.66))


## 무대에 놓인 물건 그림 (assets/pixel/battle/props, 배경 도트와 같은 크기). foot = 그림 안의 발밑 가운데
func _draw_prop(view: DarkStageView, file: String, at: Vector2, foot: Vector2) -> void:
	var tex: Texture2D = PixelArt.texture("battle/props", file)
	if tex != null:
		view.draw_texture_rect(tex, Rect2(view.foot_of(at) - foot * view.dot(), tex.get_size() * view.dot()), false)


## 무덤 셋 곁의 엘린
func _draw_graves(view: DarkStageView, named: String) -> void:
	_draw_prop(view, "graves", _hung[named], Vector2(64, 40))
	_draw_figure(view, named, _hung[named], Color(0.75, 0.75, 0.88))


## 모닥불 곁의 사냥꾼과 둘레에 깔린 덫 (C-320). 풀려나면 덫만 남음
func _draw_traps(view: DarkStageView, named: String) -> void:
	var d: float = view.dot()
	var foot: Vector2 = view.foot_of(_hung[named])
	for one: Vector2 in [Vector2(-44, 4), Vector2(-26, -30), Vector2(-20, 28), Vector2(30, 22)]:
		var at: Vector2 = foot + one * d
		view.draw_rect(Rect2(at + Vector2(-9, -2) * d, Vector2(18, 4) * d), STONE_LOW)
		for i in 4:
			var x: float = -8.0 + i * 5.0
			view.draw_colored_polygon(PackedVector2Array([at + Vector2(x, -2) * d, at + Vector2(x + 4.0, -2) * d, at + Vector2(x + 2.0, -8) * d]), STONE)
	_draw_figure(view, named, _hung[named], Color.WHITE)


## 매달린 고치: 나뭇가지에서 내려온 실 + 꿈틀대는 고치. 풀려나면 찢어져 떨어짐
func _draw_cocoon(view: DarkStageView, named: String) -> void:
	var d: float = view.dot()
	var gone: float = float(_drop[named])
	if gone < DROP_SECONDS:
		var foot: Vector2 = view.foot_of(_hung[named])
		var fall: float = clampf(gone / DROP_SECONDS, 0.0, 1.0) if gone >= 0.0 else 0.0
		var sway: float = sin(_t * 1.7) * 3.0 + (sin(_t * 23.0) * 1.5 if fmod(_t, 3.2) < 0.5 else 0.0)
		var mid: Vector2 = foot + Vector2(sway * d * (1.0 - fall), lerpf(-44.0, -20.0, fall) * d)
		var fade: float = 1.0 - fall
		if gone < 0.0:
			view.draw_line(Vector2(foot.x, 0), mid - Vector2(0, 26.0 * d), Color(SILK, 0.55), 1.5 * d)
			for side: float in [-1.0, 1.0]:
				view.draw_line(mid + Vector2(side * 8.0, -16.0) * d, foot + Vector2(side * 70.0, -120.0) * d, Color(SILK, 0.25), 1.0 * d)
		var shape := PackedVector2Array()
		for i in 20:
			var angle: float = TAU * i / 20.0
			var r := Vector2(13.0 - 3.0 * sin(angle), 28.0)  # 아래가 조금 좁은 알 모양
			shape.append(mid + Vector2(cos(angle) * r.x, sin(angle) * r.y) * d)
		view.draw_colored_polygon(shape, Color(SILK_LOW, fade))
		var inner := PackedVector2Array()
		for p in shape:
			inner.append(mid + (p - mid) * 0.84 + Vector2(-1.5, -1.5) * d)
		view.draw_colored_polygon(inner, Color(SILK, fade))
		for i in 6:  # 감긴 실
			var y: float = (-20.0 + i * 8.0) * d
			var half: float = 12.0 * d * sqrt(maxf(1.0 - pow(y / (28.0 * d), 2.0), 0.0))
			view.draw_line(mid + Vector2(-half, y + 3.0 * d), mid + Vector2(half, y - 3.0 * d), Color(SILK_LOW, fade * 0.8), 1.0 * d)
		view.draw_rect(Rect2(mid + Vector2(-5, -17) * d, Vector2(10, 6) * d), Color("2a2030", fade))  # 눈 자리만 트임
		view.draw_rect(Rect2(mid + Vector2(-3, -15) * d, Vector2(2, 2) * d), Color(DarkHud.INK, fade))
		view.draw_rect(Rect2(mid + Vector2(2, -15) * d, Vector2(2, 2) * d), Color(DarkHud.INK, fade))
