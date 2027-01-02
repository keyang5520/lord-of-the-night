class_name BossShow
extends Control
## 보스전의 연출 (규칙은 안 바꿈. 등장하는 동안만 전투가 기다림): 등장 · 위쪽 보스 HP 막대 · 단계가 바뀔 때 · 쓰러뜨릴 때. 분위기는 BossAir, 곡은 BattleMusic.mix가 heat()를 봄.
## is_boss인 적이 나오는 전투면 저절로 붙음. 보스마다 다른 것 (별칭 · 분위기 · 소리 · 글)은 data/text/boss_show.json. 웹으로 치면 전투 위에 얹은 이벤트 리스너 달린 오버레이.

static var BOSSES: Dictionary = GameText.dict("boss_show", "BOSSES")
static var OTHER: Dictionary = GameText.dict("boss_show", "OTHER")
## 테스트에서 화면 없이도 등장 · 마무리를 틀게 함
static var force: bool = false

## HP가 이 밑으로 내려가면 다음 단계 (막대의 눈금). 절반은 장치가 바뀌는 때 (DarkGimmick.half)와 같음
const STAGES: Array[float] = [0.5, 0.25]
## 곡에 겹치는 층의 크기 (단계마다) · 남작은 처음부터 깔림
const HEAT: Array[float] = [0.0, 0.7, 1.0]
const HEAT_FINALE: Array[float] = [0.35, 0.75, 1.0]
## 불빛 밖이 붉게 물드는 정도 (단계마다, 배경 셰이더의 red_night)
const RED_SKY: Array[float] = [0.0, 0.28, 0.5]

## 등장 (초): 처음 · 이 판에서 다시 만남
const INTRO_FIRST: float = 2.8
const INTRO_AGAIN: float = 1.2
const INTRO_ZOOM: float = 1.45
## 단계가 바뀔 때의 띠 · 마무리 (초)와 그동안 그림이 흐르는 빠르기
const TURN_SECONDS: float = 1.3
const END_SECONDS: float = 2.4
const END_SLOW: float = 0.18
const END_SLOW_UNTIL: float = 1.1
const END_ZOOM: float = 1.3

## 막대: 도트 (DarkHud.U) 너비 · 높이 · 화면 위에서부터 (픽셀). 안내 줄들이 이만큼 내려감
const BAR_W: float = 400.0
const BAR_Y: float = 74.0
const ROOM: float = 44.0

var scene: DarkBattleScene
var view: DarkStageView
var boss: DarkUnit = null
var id: String = ""
var look: Dictionary = {}
var air: String = "ash"
var color: Color = Color.WHITE
## 0 = 처음 · 1 = 절반 밑 · 2 = 마지막
var stage: int = 0
var intro_left: float = 0.0
var end_t: float = -1.0
var _intro_all: float = 1.0
var _turn_left: float = 0.0
var _flash: float = 0.0
var _flash_color: Color = Color.WHITE
var _trail: float = 1.0
var _jolt: float = 0.0
var _last_hp: int = 0
var _sky: float = 0.0
var _bar_in: float = 0.0
var _clock: float = 0.0
var _then: Callable
var _face: DarkFoeActor = null
var _airs: Array[BossAir] = []
var _edge: ColorRect


## 이 전투에 보스가 있나 (뒤 물결에 나오는 보스까지). 컷신 같은 시작 · 구출 전투는 빠짐
static func wanted(on: DarkBattleScene) -> bool:
	if on.opening != null or on.rescue != null:
		return false
	return on.encounter.enemies.any(func(e: UnitData) -> bool: return e.is_boss) or _find(on.battle) != null


static func _find(logic: DarkBattleLogic) -> DarkUnit:
	for unit in logic.stage_units:
		if not unit.is_ally() and unit.data.is_boss and unit.entered and unit.hp > 0:
			return unit
	return null


func _init(on: DarkBattleScene) -> void:
	scene = on
	view = on.stage_view
	name = "BossShow"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_edge = ColorRect.new()
	_edge.name = "BossEdge"
	var mat := ShaderMaterial.new()
	mat.shader = load("res://scripts/battle/dark/dark_hurt_edge.gdshader")
	mat.set_shader_parameter("tint", Color(0.05, 0.01, 0.10, 0.9))
	_edge.material = mat
	_edge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_edge.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _ready() -> void:
	scene.add_child(_edge)
	scene.move_child(_edge, view.get_index() + 1)  # 무대 위 · 칸들 아래


## 화면에 틀 수 있나 (테스트 · [AI 자동전투]는 기다리게 하지 않음)
func _live() -> bool:
	return not scene.quick and (force or DisplayServer.get_name() != "headless")


func may_flash() -> bool:
	return GameSettings.now.fx_shake


func sound(what: String, louder: float = 0.0) -> void:
	if not scene.quick:
		view.fx.sfx.play(what, 1.0, louder)


## 위쪽 안내 줄들이 비켜 줄 높이 (픽셀)
func room() -> float:
	return ROOM if boss != null else 0.0


## 단계 띠가 안내 줄 자리를 지나가는 중인가
func is_turning() -> bool:
	return _turn_left > 0.0


## 곡에 겹칠 층의 크기. −1 = 보스가 아직 없음 (보통 곡)
func heat() -> float:
	if boss == null:
		return -1.0
	return (HEAT_FINALE if air == "lamp" else HEAT)[stage]


## 그림이 흐르는 빠르기: 마지막 한 방 뒤에만 느려짐 (전투는 이미 끝난 뒤)
func slow() -> float:
	return END_SLOW if end_t >= 0.0 and end_t < END_SLOW_UNTIL else 1.0


## 성문 등의 남은 칸 · 처음 칸 (남작이 아니면 0)
func lamp_steps() -> int:
	var lamp: GimmickLamp = scene.battle.gimmick as GimmickLamp
	return 0 if lamp == null or lamp.taken or not lamp.boss.on_stage() else lamp.steps


func lamp_most() -> float:
	var lamp: GimmickLamp = scene.battle.gimmick as GimmickLamp
	return float(lamp.rules.lamp_radius.size() - 1) if lamp != null else 1.0


# ── 등장 ──────────────────────────────────────────────

func _meet(unit: DarkUnit) -> void:
	boss = unit
	id = unit.data.id
	look = BOSSES.get(id, OTHER)
	air = String(look.air)
	color = Color(String(look.color))
	_last_hp = unit.hp
	_face = DarkFoeActor.of(unit)
	for front: bool in [false, true]:
		var one := BossAir.new(self, front)
		view.add_child(one)
		_airs.append(one)
	if not _live():
		return
	var flag: String = Flags.BOSS_MET + id
	var again: bool = false
	if scene.in_night():
		again = GameStore.now.run.field_flags.has(flag)
		GameStore.now.run.field_flags[flag] = true
	_intro_all = INTRO_AGAIN if again else INTRO_FIRST
	intro_left = _intro_all
	sound("boss_enter")
	scene.get_tree().create_timer(0.45).timeout.connect(_cry, CONNECT_ONE_SHOT)


func _cry() -> void:
	if intro_left > 0.0:
		sound(String(look.cry))
		if boss.on_stage():
			view.fx.shake(2.2, 0.5)


## 아무 것이나 누르면 등장이 끝남. 누른 것은 그대로 전투로 감 (손을 뺏지 않음)
func _input(event: InputEvent) -> void:
	if not event.is_pressed() or event.is_echo() or not (event is InputEventMouseButton or event is InputEventKey or event is InputEventJoypadButton):
		return
	if intro_left > 0.0:
		skip_intro()
	elif end_t >= 0.3 and _then.is_valid():
		var port: Viewport = get_viewport()
		skip_end()
		port.set_input_as_handled()


func skip_intro() -> void:
	intro_left = 0.0
	_bar_in = 1.0
	_zoom(1.0)


# ── 단계 · 끝 ─────────────────────────────────────────

func _turn(to: int) -> void:
	stage = to
	if not _live():
		return
	skip_intro()
	_turn_left = TURN_SECONDS
	_flash = 1.0
	_flash_color = color.lerp(Color.WHITE, 0.4)
	_jolt = 1.0
	sound("boss_phase")
	view.fx.shake(4.0 + 1.5 * to, 0.7)
	for one in _airs:
		if not one.front and air in ["lamp", "rain"]:
			one.bolt()


## 전투가 끝남: 보스를 쓰러뜨렸으면 느린 마무리를 보여 주고 then (결과 창), 아니면 바로
func play_end(then: Callable) -> void:
	skip_intro()
	_turn_left = 0.0
	if boss == null or boss.hp > 0 or boss.subdued or not _live() or scene.battle.get_result() != BattleOutcome.Result.VICTORY:
		then.call()
		return
	_then = then
	end_t = 0.0
	_flash = 1.0
	_flash_color = Color.WHITE
	sound("boss_fall")
	view.fx.shake(6.0, 0.9)


func skip_end() -> void:
	if not _then.is_valid():
		return
	var then: Callable = _then
	_then = Callable()
	end_t = -1.0
	_zoom(1.0)
	visible = false
	then.call()


func _zoom(to: float) -> void:
	view.scale = Vector2(to, to)


func _aim_at_boss() -> void:
	if boss.entered:
		view.pivot_offset = view.to_view(view.seat(boss)) - Vector2(0, 30.0 * view.dot())


func _process(delta: float) -> void:
	_clock += delta
	if boss == null:
		var found: DarkUnit = _find(scene.battle)
		if found != null:
			_meet(found)
		return
	if not scene.paused:
		for one in _airs:
			one.flow(delta * slow())
	_face_flow(delta)
	_flash = maxf(_flash - delta * 2.6, 0.0)
	_jolt = maxf(_jolt - delta * 2.2, 0.0)
	_turn_left = maxf(_turn_left - delta, 0.0)
	_sky = move_toward(_sky, RED_SKY[stage], delta * 0.5)
	if view.ground_mat != null:
		view.ground_mat.set_shader_parameter("red_night", _sky)
	var beat: float = pow(maxf(sin(_clock * (3.6 if stage == 2 else 2.2)), 0.0), 3.0)
	(_edge.material as ShaderMaterial).set_shader_parameter("view_size", size)
	(_edge.material as ShaderMaterial).set_shader_parameter("strength", [0.35, 0.6, 0.8][stage] + 0.2 * beat * stage)
	_follow_hp(delta)
	if intro_left > 0.0:
		_aim_at_boss()
		intro_left -= delta
		var k: float = 1.0 - intro_left / _intro_all
		_zoom(1.0 + (INTRO_ZOOM - 1.0) * smoothstep(0.0, 0.3, k) * (1.0 - smoothstep(0.78, 1.0, k)))
		if intro_left <= 0.0:
			skip_intro()
	else:
		_bar_in = move_toward(_bar_in, 1.0, delta * 3.0)
	if end_t >= 0.0:
		end_t += delta
		_aim_at_boss()
		_zoom(1.0 + (END_ZOOM - 1.0) * smoothstep(0.0, 0.25, end_t) * (1.0 - smoothstep(END_SLOW_UNTIL, END_SECONDS, end_t)))
		if end_t >= END_SECONDS:
			skip_end()
			return
	queue_redraw()


func _face_flow(delta: float) -> void:
	if _face != null:
		_face.t += delta


func _follow_hp(delta: float) -> void:
	if boss.hp < _last_hp:
		_jolt = maxf(_jolt, clampf((_last_hp - boss.hp) / (boss.data.max_hp * 0.08), 0.25, 1.0))
	_last_hp = boss.hp
	_trail = maxf(move_toward(_trail, boss.hp_ratio(), delta * 0.22), boss.hp_ratio())
	var now: int = 0
	for line in STAGES:
		now += int(boss.hp_ratio() <= line)
	if now > stage and boss.hp > 0 and not scene.over:  # 한 번에 두 단계를 지나면 마지막 것만. 회복해도 되돌아가지 않음
		_turn(now)


# ── 그리기 ────────────────────────────────────────────

func _draw() -> void:
	if boss == null or scene.battle == null:
		return
	if not scene.over:
		_draw_bar()
		if _turn_left > 0.0:
			_draw_turn()
	if intro_left > 0.0:
		_draw_intro()
	if end_t >= 0.0:
		_draw_end()
	if _flash > 0.0 and may_flash():
		draw_rect(Rect2(Vector2.ZERO, size), Color(_flash_color, 0.42 * _flash * _flash))


func _draw_bar() -> void:
	if boss.hp <= 0 and _trail <= 0.0:
		return
	var left: float = roundf((size.x - BAR_W * DarkHud.U) / 2.0)
	var nudge := Vector2.ZERO
	if _jolt > 0.0 and GameSettings.now.fx_shake:
		nudge = (Vector2(sin(_clock * 70.0), cos(_clock * 61.0)) * 4.0 * _jolt).round()
	draw_set_transform(Vector2(left, BAR_Y - 40.0 * (1.0 - _bar_in)) + nudge)
	var line: Color = [DarkHud.SILVER, DarkHud.GOLD, DarkHud.RED][stage]
	DarkHud.rect(self, 0, 3, BAR_W, 22, Color(DarkHud.DARK, 0.72))
	if stage == 2:
		DarkHud.glow(self, 6, 14, BAR_W - 12, 8, Color(DarkHud.RED, 0.55 + 0.45 * sin(_clock * 5.0)))
	DarkHud.text(self, Vector2(8, -1), boss.get_display_name(), DarkHud.INK, "t")
	DarkHud.text(self, Vector2(BAR_W - 8 - DarkHud.text_width(String(look.alias)), 2), String(look.alias), color.lerp(DarkHud.INK, 0.25))
	var x: float = 7.0
	var w: float = BAR_W - 14.0
	DarkHud.rect(self, x - 2, 14, w + 4, 9, line)
	DarkHud.rect(self, x - 1, 15, w + 2, 7, DarkHud.WELL)
	DarkHud.rect(self, x, 16, floorf(w * _trail), 5, Color("ffe9b0"))
	var full: float = floorf(w * boss.hp_ratio())
	var body: Color = [Color("c22b40"), Color("d8481f"), Color("ff3b52")][stage]
	DarkHud.rect(self, x, 16, full, 5, body)
	DarkHud.rect(self, x, 16, full, 1, body.lightened(0.45))
	DarkHud.rect(self, x, 20, full, 1, body.darkened(0.35))
	for i in STAGES.size():  # 단계 눈금: 지나가면 깨진 마름모
		var at: float = floorf(x + w * STAGES[i])
		var past: bool = stage > i
		DarkHud.rect(self, at, 14, 1, 9, DarkHud.DARK)
		for row: Array in [[0, 1], [1, 3], [2, 5], [3, 3], [4, 1]]:
			DarkHud.rect(self, at - float(row[1] - 1) / 2.0, 9.0 + row[0], row[1], 1, DarkHud.SILVER_LOW if past else DarkHud.SILVER_HI)
	draw_set_transform(Vector2.ZERO)


## 보스의 큰 그림 (왼쪽을 봄). at = 발 자리, k = 그림 한 칸의 픽셀
func _draw_face(at: Vector2, k: float, tint: Color, white: bool = false) -> void:
	if _face == null:
		return
	draw_set_transform(at.round(), 0.0, Vector2(-k, k))
	draw_texture_rect_region(_face.tex, Rect2(-_face.foot, _face.cell), _face.source(white), tint)
	draw_set_transform(Vector2.ZERO)


## 비스듬한 띠: 가운데 높이 · 두께 · 왼쪽부터 얼마나 지나갔나 (0 ~ 1)
func _slash(y: float, tall: float, k: float, fill: Color, lean: float = 46.0) -> void:
	var far: float = size.x * k
	draw_colored_polygon(PackedVector2Array([Vector2(size.x - far, y - tall / 2.0 - lean), Vector2(size.x + 2.0, y - tall / 2.0 + lean * 0.2), Vector2(size.x + 2.0, y + tall / 2.0 + lean), Vector2(size.x - far, y + tall / 2.0 - lean * 0.2)]), fill)


func _title(at: Vector2, line: String, tint: Color, pixels: int) -> void:
	var font: Font = DarkHud.font("l")
	for off: Vector2 in [Vector2(4, 4), Vector2(-3, 0), Vector2(3, 0), Vector2(0, -3), Vector2(0, 3)]:
		draw_string(font, (at + off).round(), line, HORIZONTAL_ALIGNMENT_LEFT, -1, pixels, Color(DarkHud.DARK, tint.a))
	draw_string(font, at.round(), line, HORIZONTAL_ALIGNMENT_LEFT, -1, pixels, tint)


func _draw_intro() -> void:
	var k: float = 1.0 - intro_left / _intro_all
	var come: float = smoothstep(0.02, 0.26, k)
	var go: float = smoothstep(0.84, 1.0, k)
	var dark: float = smoothstep(0.0, 0.14, k) * (1.0 - go)
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.02, 0.01, 0.05, 0.56 * dark))
	var strip: float = 78.0 * dark
	draw_rect(Rect2(0, 0, size.x, strip), Color.BLACK)
	draw_rect(Rect2(0, size.y - strip, size.x, strip), Color.BLACK)
	var y: float = size.y * 0.5
	_slash(y, 236.0, come, Color(color.darkened(0.25), 0.9 * (1.0 - go)))
	_slash(y, 220.0, come, Color(0.07, 0.03, 0.11, 0.96 * (1.0 - go)))
	_slash(y + 76.0, 22.0, smoothstep(0.1, 0.34, k), Color(color.darkened(0.45), 0.5 * (1.0 - go)))
	var slide: float = lerpf(360.0, 0.0, 1.0 - pow(1.0 - come, 3.0)) - 26.0 * k + 300.0 * go
	var foot := Vector2(size.x * 0.76 + slide, y + 210.0)
	if _face != null:
		var big: float = floorf(390.0 / maxf(_face.tall, 1.0))
		_draw_face(foot + Vector2(12, 0), big, Color(color, 0.35 * (1.0 - go)), true)
		_draw_face(foot, big, Color(1, 1, 1, 1.0 - go))
		if k < 0.3 and k > 0.16:  # 나타나는 순간 한 번 하얗게
			_draw_face(foot, big, Color(1, 1, 1, 0.8 * (0.3 - k) / 0.14), true)
	var words: float = smoothstep(0.2, 0.36, k) * (1.0 - go)
	var at := Vector2(size.x * 0.11 - 60.0 * (1.0 - words), y + 30.0)
	draw_string(DarkHud.font("m"), at + Vector2(4, -76), String(look.alias), HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color(color, words))
	_title(at, boss.get_display_name(), Color(1, 1, 1, words), 72)
	draw_rect(Rect2(at + Vector2(2, 24), Vector2(430.0 * smoothstep(0.3, 0.55, k), 3)), Color(color, words))


## 단계가 바뀔 때: HP 막대 바로 아래 한 줄로 얼굴과 한마디가 스쳐 지나감 (전장과 동료 머리를 안 가림)
func _draw_turn() -> void:
	var t: float = 1.0 - _turn_left / TURN_SECONDS
	var come: float = smoothstep(0.0, 0.16, t)
	var seen: float = 1.0 - smoothstep(0.82, 1.0, t)
	var words: String = String(look.last if stage == 2 else look.half)
	var tall: float = 32.0
	var wide: float = maxf(DarkHud.text_width(words, "t") * DarkHud.U + 150.0, BAR_W * DarkHud.U)
	var right: float = (size.x + wide) / 2.0
	var y: float = BAR_Y + 39.0
	draw_rect(Rect2(right - wide * come, y, wide * come, tall), Color(color.darkened(0.2), 0.9 * seen))
	draw_rect(Rect2(right - wide * come, y + 2.0, wide * come, tall - 4.0), Color(0.08, 0.03, 0.10, 0.95 * seen))
	if come < 0.9:
		return
	if _face != null:  # 머리만
		var source: Rect2 = _face.source(false)
		var top: float = maxf(_face.foot.y - _face.tall - 2.0, 0.0)
		var from: float = maxf(_face.foot.x - _face.wide * 0.5 - 2.0, 0.0)  # 옆으로 뻗은 무기는 빼고
		var body: float = minf(_face.wide + 4.0, source.size.x - from)
		var part := Rect2(source.position + Vector2(from + maxf(body - 64.0, 0.0), top), Vector2(minf(body, 64.0), tall - 4.0))  # 몸이 긴 짐승은 앞쪽 (머리)만
		draw_set_transform(Vector2(right - 18.0, y + 2.0), 0.0, Vector2(-1, 1))
		draw_texture_rect_region(_face.tex, Rect2(Vector2.ZERO, part.size), part, Color(1, 1, 1, seen))
		draw_set_transform(Vector2.ZERO)
	var high: float = DarkHud.font("t").get_height(DarkHud.font_size("t"))
	DarkHud.text_px(self, Vector2(size.x / 2.0, y + (tall - high) / 2.0), words, Color(DarkHud.GOLD if stage == 1 else DarkHud.RED, seen), "t", 0)


func _draw_end() -> void:
	var dark: float = smoothstep(0.1, 0.5, end_t)
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.02, 0.01, 0.05, 0.42 * dark))
	draw_rect(Rect2(0, 0, size.x, 78.0 * dark), Color.BLACK)
	draw_rect(Rect2(0, size.y - 78.0 * dark, size.x, 78.0 * dark), Color.BLACK)
	var words: float = smoothstep(0.55, 0.8, end_t)
	if words <= 0.0:
		return
	var line: String = "%s 쓰러졌다" % BattleTypes.josa(boss.get_display_name(), "이", "가")
	var wide: float = DarkHud.font("l").get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, 48).x
	var y: float = size.y * 0.3
	draw_rect(Rect2(0, y - 52.0, size.x, 74.0), Color(0.07, 0.02, 0.09, 0.8 * words))
	for edge: float in [-54.0, 22.0]:
		var half: float = size.x / 2.0 * words
		draw_rect(Rect2(size.x / 2.0 - half, y + edge, half * 2.0, 2), Color(color, words))
	_title(Vector2((size.x - wide) / 2.0, y), line, Color(1, 1, 1, words), 48)
