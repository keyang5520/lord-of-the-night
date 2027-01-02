class_name DarkDefenseView
extends Control
## 성 앞 방어전에 덧입히는 화면 (규칙은 안 바꿈): 물결마다 큰 글자와 뿔피리 · 오른쪽 어둠에서 기다리는 병사들의 횃불 · 문을 두드리는 쿵과 붉은 빛 · 북소리 · 끝난 뒤의 장면.
## 무대 위 HUD 아래에 _back (기다리는 병사), HUD 위에 이 화면 (큰 글자 · 붉은 빛 · 끝 장면). 웹으로 치면 전투 위에 얹은 이벤트 리스너 달린 오버레이.

const ORDER: PackedStringArray = ["첫 번째", "두 번째", "세 번째", "네 번째", "다섯 번째"]
const TITLE_SECONDS: float = 2.0
## 기다리는 병사: 남은 물결마다 이만큼 + 마지막까지 남는 뒷줄
const PER_WAVE: int = 5
const REAR: int = 4
## 북 간격 (마지막 물결은 빠르게) · 문을 두드리는 간격
const DRUM_EVERY: Vector2 = Vector2(1.7, 1.15)
const KNOCK_EVERY: float = 1.1
const KNOCK_RED: float = 0.55
## 끝 장면 (초): 이김 = 달아남 → 마을 창문이 켜짐 / 짐 = 문이 부서짐 → 까만 화면 → 어두운 마을의 불과 연기
const WON_RUN: float = 1.5
const WON_LAST: float = 4.6
const LOST_BLACK: float = 1.1
const LOST_LAST: float = 4.8
## 마을 배경 (StoryArt gate_home)의 창문 · 등 자리 (그림 도트). 켜지는 순서대로
const WINDOWS: Array[Rect2] = [Rect2(309, 194, 10, 15), Rect2(325, 194, 10, 15), Rect2(273, 195, 4, 5), Rect2(301, 201, 4, 5), Rect2(281, 160, 12, 15), Rect2(319, 160, 12, 15), Rect2(17, 198, 10, 11), Rect2(300, 124, 12, 12),
	Rect2(45, 198, 10, 11), Rect2(245, 170, 10, 17), Rect2(489, 190, 12, 13), Rect2(533, 190, 18, 16), Rect2(505, 201, 4, 5), Rect2(245, 136, 10, 17), Rect2(516, 152, 8, 8)]
const SHUT := Color("191426")
## 진 마을에서 타는 곳 [자리, 크기]
const FIRES: Array[Array] = [[Vector2(38, 170), 1.0], [Vector2(288, 128), 1.5], [Vector2(330, 168), 0.9], [Vector2(516, 142), 1.2], [Vector2(104, 212), 0.6]]

var scene: DarkBattleScene
var battle: DarkBattleLogic
var title: String = ""
var since: float = 99.0
## 끝 장면이 흐른 초 (-1 = 아직 싸우는 중)
var end_t: float = -1.0
var won: bool = false
var knock_red: float = 0.0
var _then: Callable
var _back := Control.new()
var _clock: float = 0.0
var _drum: float = 1.2
var _knock: float = 0.0
var _soldier: Texture2D = PixelArt.texture("raid", "soldier")


func _init(on: DarkBattleScene) -> void:
	scene = on
	battle = on.battle
	name = "DefenseView"


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_back.name = "DefenseBack"
	_back.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_back.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_back.draw.connect(_draw_waiting)
	scene.stage_view.add_child(_back)
	battle.wave_started.connect(func(_index: int) -> void: _wave())
	battle.door_knocked.connect(func(_unit: DarkUnit) -> void: _knock_door())
	battle.door_reached.connect(func(_unit: DarkUnit) -> void:
		_knock_door()
		_sound("door_break", -6.0))
	_wave.call_deferred()


func _sound(sound: String, louder: float = 0.0) -> void:
	scene.stage_view.fx.sfx.play(sound, 1.0, louder)


func wave_title() -> String:
	var n: int = battle.wave_offset + battle.wave_index
	return "마지막 물결" if battle.later_waves.is_empty() else "%s 물결" % ORDER[mini(n, ORDER.size() - 1)]


func _wave() -> void:
	if battle.wave_index > 0:  # 왼쪽 위 「(1 / 2웨이브)」도 지금 물결로
		var now: int = battle.wave_offset + battle.wave_index
		scene.encounter.title = scene.encounter.title.replace("(%d / " % now, "(%d / " % (now + 1))
	title = wave_title()
	since = 0.0
	_drum = 1.2
	_sound("horn")
	scene.stage_view.fx.shake(1.2, 0.4)


func _knock_door() -> void:
	knock_red = KNOCK_RED
	_knock = KNOCK_EVERY
	_sound("boom")
	scene.stage_view.fx.shake(1.8, 0.3)


## 아직 안 들어온 병사 수 (그림일 뿐). 물결이 들어올 때마다 줄어듦
func waiting() -> int:
	return REAR + battle.later_waves.size() * PER_WAVE


## 싸움이 끝남: 장면을 보여 주고 then (결과 창)
func play_end(then: Callable) -> void:
	_then = then
	won = battle.get_result() == BattleOutcome.Result.VICTORY
	end_t = 0.0
	since = 99.0
	knock_red = 0.0
	mouse_filter = Control.MOUSE_FILTER_STOP
	if won:
		_sound("torch_lit")
	else:
		_sound("door_break")
		scene.stage_view.fx.shake(2.4, 0.5)


func skip_end() -> void:
	if end_t >= 0.0 and _then.is_valid():
		end_t = WON_LAST if won else LOST_LAST
		var then: Callable = _then
		_then = Callable()
		then.call()


func _gui_input(event: InputEvent) -> void:
	if end_t >= 0.0 and event is InputEventMouseButton and event.is_pressed():
		skip_end()
		accept_event()


func _input(event: InputEvent) -> void:
	var view: Viewport = get_viewport()  # 닫으면서 트리에서 빠지면 나중에는 null
	if end_t >= 0.0 and _then.is_valid() and (event.is_action_pressed("ui_accept") or event.is_action_pressed("ui_cancel")):
		skip_end()
		view.set_input_as_handled()


func _process(delta: float) -> void:
	_clock += delta
	if end_t >= 0.0:
		if _then.is_valid():
			end_t += delta
			if end_t >= (WON_LAST if won else LOST_LAST):
				skip_end()
	elif scene.time_scale() > 0.0:
		since += delta
		knock_red = maxf(knock_red - delta, 0.0)
		_drum -= delta
		if _drum <= 0.0:
			_drum = DRUM_EVERY.y if battle.later_waves.is_empty() else DRUM_EVERY.x
			_sound("drum")
		_knock -= delta
		if _knock <= 0.0 and battle.stage_units.any(func(u: DarkUnit) -> bool: return not u.is_ally() and u.on_stage() and u.door_left > 0.0):
			_knock_door()
	_back.queue_redraw()
	queue_redraw()


# ── 그리기 ────────────────────────────────────────────

## 무대 오른쪽 끝의 병사들: 거의 검은 몸 + 횃불. 이기면 횃불을 떨어뜨리고 오른쪽으로 달아남
func _draw_waiting() -> void:
	if end_t >= 0.0 and not won:
		return
	var view: DarkStageView = scene.stage_view
	var px: float = view.dot()
	var one: Vector2 = Vector2(_soldier.get_size()) / Vector2(PixelArt.WALK_COLS, PixelArt.WALK_ROWS)
	for i in waiting():
		var rank: int = floori(i / 5.0)
		var foot: Vector2 = view.to_view(Vector2(battle.dark.stage_width - 6.0 + rank * 34.0 + (i % 2) * 14.0, battle.dark.stage_height * (0.12 + 0.19 * (i % 5)) + rank * 9.0))
		var hand: Vector2 = foot + Vector2(-8, -19) * px
		var frame: int = 0
		var flip: float = -1.0
		if end_t >= 0.0:
			var run: float = maxf(end_t - 0.12 * (i % 4), 0.0)
			hand = Vector2(hand.x, minf(hand.y + run * run * 160.0 * px, foot.y))  # 횃불은 그 자리에 떨어짐
			foot.x += run * run * 90.0 * px
			frame = [1, 0, 2, 0][int(_clock / 0.09 + i) % 4]
			flip = 1.0
		_back.draw_set_transform(foot, 0.0, Vector2(flip, 1.0))
		_back.draw_texture_rect_region(_soldier, Rect2(Vector2(-one.x / 2, -one.y + 2) * px, one * px), PixelArt.walk_region(PixelArt.Look.SIDE, frame, one), Color(0.3, 0.24, 0.34))
		_back.draw_set_transform(Vector2.ZERO)
		RaidMarch.torch(_back, hand, clampf(1.6 - end_t, 0.0, 1.0) if end_t >= 0.0 else 0.85, px, _clock + i * 0.37)


func _draw() -> void:
	if end_t >= 0.0:
		if won:
			_draw_won()
		else:
			_draw_lost()
		return
	if knock_red > 0.0:  # 문 쪽 (왼쪽)이 붉어짐
		var k: float = knock_red / KNOCK_RED
		for i in 8:
			draw_rect(Rect2(size.x * 0.035 * i, 0, size.x * 0.035, size.y), Color(0.85, 0.08, 0.06, 0.5 * k * (1.0 - i / 8.0)))
	if since < TITLE_SECONDS:
		RaidMarch.big_title(self, size, title, since, clampf((since - TITLE_SECONDS + 0.4) / 0.4, 0.0, 1.0), 48)


## 꺼진 창문을 덮음. lit = 켜진 창 수
func _village(lit: int) -> void:
	StoryArt.draw(self, size, "gate_home", _clock)
	draw_set_transform_matrix(StoryArt.fit(size))
	for i in range(lit, WINDOWS.size()):
		draw_rect(WINDOWS[i], SHUT)
	draw_set_transform_matrix(Transform2D.IDENTITY)


func _draw_won() -> void:
	if end_t < WON_RUN:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0, 0, 0, smoothstep(WON_RUN - 0.4, WON_RUN, end_t)))
		return
	_village(int((end_t - WON_RUN - 0.5) / 0.15) if end_t > WON_RUN + 0.5 else 0)
	draw_rect(Rect2(Vector2.ZERO, size), Color(0, 0, 0, 1.0 - smoothstep(WON_RUN, WON_RUN + 0.5, end_t)))


func _draw_lost() -> void:
	if end_t < LOST_BLACK:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0, 0, 0, clampf(end_t / 0.12, 0.0, 1.0)))
		return
	_village(0)
	var t: float = end_t - LOST_BLACK
	draw_set_transform_matrix(StoryArt.fit(size))
	for i in FIRES.size():
		var at: Vector2 = FIRES[i][0]
		var big: float = float(FIRES[i][1]) * clampf(t / 1.4 - i * 0.12, 0.0, 1.0)
		if big <= 0.0:
			continue
		for n in 9:  # 연기: 네모 도트가 오르며 옅어짐
			var k: float = fposmod(_clock * 0.28 + n / 9.0, 1.0)
			var w: float = roundf(lerpf(4.0, 15.0, k) * big)
			draw_rect(Rect2((at + Vector2(sin(n * 2.1 + k * 3.0) * 6.0 + k * 14.0 - w / 2.0, -k * 92.0)).round(), Vector2(w, w)), Color(0.2, 0.17, 0.23, 0.55 * (1.0 - k)))
		StoryArt.glow(self, at, 46.0 * big, Color("ff7a2a"), 0.55 + 0.06 * sin(_clock * 9.0 + i))
		RaidMarch.torch(self, at, 1.0, 1.0 + big, _clock + i * 0.4)
	draw_set_transform_matrix(Transform2D.IDENTITY)
	draw_rect(Rect2(Vector2.ZERO, size), Color(0, 0, 0, 1.0 - smoothstep(0.0, 0.7, t)))
