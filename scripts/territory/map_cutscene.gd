class_name MapCutscene
extends Control
## 지도 위 연출 재생기 (C-154, 「관과 책상」): 영지 · 지하실 지도를 뒤에 그대로 두고 단계표 (CutsceneData)를 차례로.
## 연출 중엔 지도 클릭 · 짓기 막힘 (이 창이 마우스를 다 받음) · 시계 멈춤 (territory_scene이 _map_scene을 봄) · 위아래 검은 띠.
## 대화창: 아래 가운데 이름표 + 대사 + [다음], 말하는 사람 큰 초상 (세바스 왼쪽 · 미라벨 오른쪽, 프로토타입은 도형 실루엣), 글자 한 자씩.
## 클릭 · Space · [다음] = 다음, Esc · [건너뛰기] = 끝 상태로 바로 (finished). 웹으로 치면 지도 위에 얹는 스크립트 재생 오버레이.

signal finished

const FADE_SECONDS: float = 0.35
const BAR_H: float = DialogBox.BAR_H  # 대화창 · 띠 그리기는 DialogBox (C-167 전투 앞 연출과 같이 씀)

## 영지 화면. 밤 지도에서 여는 야영지 연출 (CampCutscene)은 없음 (null)
var scene: TerritoryScene
var data: CutsceneData
var step: int = -1
## 지금 단계가 끝났나 (걷기 · 기다리기 · 대사)
var _busy: bool = false
var _wait_left: float = 0.0
var _walk: Dictionary = {}
var _say: Dictionary = {}
var _shown: float = 0.0
var _caption: String = ""
var _tone: Color = Color(0, 0, 0, 0)
## 영지 지도에서 그리는 배우 · 소품 (지하실에선 CellarView가 그림)
var _actors: Dictionary = {}
var _props: Dictionary = {}
var _view: String = "territory"
## 장면이 바뀐 뒤 검은 화면에서 밝아지기 (1 → 0, C-271)
var _fade: float = 0.0
var _done: bool = false
## 걷는 속도 (칸/초): 처음은 단계표의 값, speed 단계가 바꿈
var _speed: float = 2.5
## 마차 굴러오기 {from, to, t, sec} · 폴짝 {id, from, to, t, sec, high, lean} (「지하의 토빈」)
var _roll: Dictionary = {}
var _hop: Dictionary = {}
## 배우가 앞의 건물 · 나무에 가려지나 · 끝에 까매지기 {t, sec} · 까만 정도 (「지켜보는 불빛」)
var _fronts: bool = false
var _dim: Dictionary = {}
var _dark: float = 0.0
## 영주 집의 커튼 · 문 · 문 안의 사람 (HouseLife, 「남작의 사자」)
var _house: Dictionary = {}
## 마차 {art: 그림 이름 앞에 붙는 말, lit: 창 안의 성문 등} · 바람 {t, sec} · 본모습의 그림자 {id, k, to, sec} (BaronFx, 「남작의 방문」)
var _cart: Dictionary = {}
var _wind: Dictionary = {}
var _shade: Dictionary = {}
## 금화 {from, to, t, sec, high, loop} (CoinFx) · 회상: 덮는 막과 돌아올 때 되돌릴 것들 (MemoryVeil, 「금니 바르그」)
var _coin: Dictionary = {}
var _veil: MemoryVeil
var _present: Dictionary = {}
## 조금 뒤에 날 소리 {id, left} · 이 연출이 정한 음악 {track, level} ({} = 화면의 원래 음악, SceneCue)
var _later: Array[Dictionary] = []
var _tune: Dictionary = {}
## 마차 대신 말 한 마리인 그림 (수레 바퀴 · 등불이 없음)
const HORSES: PackedStringArray = ["varg_ride_", "varg_horse_"]
## 이 칸 안에 선 사람만 확 밝아진 등빛을 받음
const FLARE_CELLS: float = 3.2
const LAMP_SPEED: float = 2.4  # 등불이 켜지고 꺼지는 빠르기 (밝기/초)
const LAMP_GLOW: float = 46.0  # 바닥에 번지는 빛 (도트)
const ACTOR_BOX: Vector2 = Vector2(40, 48)  # 가려질 때 다시 그릴 네모 (도트)
## 말 다리가 바뀌는 간격 (초) · 멈추기 직전 다리를 모으는 시간
const HOOF_BEAT: float = 0.13
const HOOF_STOP: float = 0.15
## 이 연출의 효과음 (바퀴 · 쇠사슬 · 철컥). 건너뛰는 동안엔 새로 안 냄
var sounds := SceneSounds.new()
var _skipping: bool = false
var next_button: Button
var skip_button: Button
## 카메라 미끄러지기 {from, to, t, sec} · 지도 위 꼬리표 {at, text, color} · 고르기 · 창이 떠 있나 (C-209)
var _pan: Dictionary = {}
var _camera: Vector2 = Vector2.ZERO
var _mark: Dictionary = {}
var _box: Control
## 땅이 열리는 중 · 이정표가 서는 중 · 영주 집이 지어지는 중 (C-210 · C-308): {key: "t" | "cross" | "house", t, sec, shake} → scene._land_fx
var _land: Dictionary = {}
## 땅울림 (C-308): {t, sec, from, to}
var _rumble: Dictionary = {}
## 흔들림: 0.05초마다 새 값 (연출 전용 난수 — 게임 로직의 rng를 안 씀)
const SHAKE_STEP: float = 0.05
## 숲이 다 걷히기 전 이만큼 (초) 동안 흔들림이 잦아듦 · 이정표가 땅에 닿은 뒤 흔들리는 시간
const LAND_SHAKE_FADE: float = 0.6
const CROSS_SHAKE_SECONDS: float = 0.25
## 이정표가 처음 땅에 닿는 때 (Tween TRANS_BOUNCE · EASE_OUT의 첫 구간 끝)
const CROSS_HIT: float = 1.0 / 2.75
## 도트 배경 (StoryArt, "" = 영지 지도): 7일 식탁. opts = 등불 자리 · 그림자, _pair = 마주 앉은 [왼쪽 손님, 오른쪽 미라벨] {who, face}
var _backdrop: String = ""
var _backdrop_opts: Dictionary = {}
var _pair: Array[Dictionary] = [{}, {}]
var _clock: float = 0.0
## 식탁의 몇 번째 물음인가 (1~3, 0 = 아직): 왼쪽 위에 걸린 등이 하나씩 켜짐
var _asked: int = 0
var _asked_at: float = 0.0
const ASKS: int = 3
var _shake_rng := RandomNumberGenerator.new()
var _shake_left: float = 0.0


func setup(p_scene: TerritoryScene, p_data: CutsceneData) -> void:
	scene = p_scene
	data = p_data
	_speed = data.walk_speed


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if size == Vector2.ZERO:
		size = get_viewport_rect().size
	mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(sounds)
	skip_button = GameTheme.skip_button("CutsceneSkip", skip)
	add_child(skip_button)
	next_button = Button.new()
	next_button.name = "CutsceneNext"
	next_button.text = "다음"
	next_button.focus_mode = Control.FOCUS_NONE
	next_button.visible = false
	next_button.pressed.connect(_advance_say)
	add_child(next_button)
	if CozyTheme.day():
		CozyTheme.style_button(next_button)
	if data.end_view != "territory" and is_instance_valid(scene.ui_root):  # 「관과 책상」: 검은 띠 사이에 자원 바 · 할 일이 끼지 않게
		scene.ui_root.visible = false
	_next()


func _exit_tree() -> void:
	_stop_shake()
	if is_instance_valid(scene):
		scene.sky_at = -1.0
	if data.end_view != "territory" and is_instance_valid(scene) and is_instance_valid(scene.ui_root):
		scene.ui_root.visible = true


func _gui_input(event: InputEvent) -> void:
	var click := event as InputEventMouseButton
	if click != null and click.pressed and click.button_index == MOUSE_BUTTON_LEFT:
		if data.click_ends:
			skip()
		else:
			_advance_say()
		accept_event()


func _input(event: InputEvent) -> void:
	var view: Viewport = get_viewport()  # 닫으면서 트리에서 빠지면 나중에는 null
	if is_instance_valid(_box):  # 고르기 · 창: 글자 입력 · 버튼에 맡기고 Esc만 막음
		if event.is_action_pressed("ui_cancel"):
			view.set_input_as_handled()
		elif not _box.visible and event.is_action_pressed("ui_accept"):  # 찍히는 중: 마저 보이고 고르기
			_advance_say()
			view.set_input_as_handled()
		return
	if event.is_echo() or not event.is_pressed():
		return
	if event.is_action_pressed("ui_cancel"):
		skip()
		view.set_input_as_handled()
	elif event.is_action_pressed("ui_accept") or (event is InputEventKey and (event as InputEventKey).keycode == KEY_SPACE):
		if data.click_ends:
			skip()
		else:
			_advance_say()
		view.set_input_as_handled()


## 끝 상태로 바로 (연구대 놓임 · 지하실 지도). 화면 쪽 정리는 finished를 받은 territory_scene이
func skip() -> void:
	if _done or is_instance_valid(_box):
		return
	sounds.stop_all()
	_later.clear()
	if data.click_ends:  # 끝 = 까만 화면
		_done = true
		_dark = 1.0
		queue_redraw()
		finished.emit()
		return
	if data.end_view == "territory":
		_skip_ahead()
		return
	_done = true
	if _view != "cellar":
		scene.cutscene_view("cellar")
	finished.emit()


## 다음 고르기 · 창까지 (없으면 끝까지) 단계를 한꺼번에 적용
func _skip_ahead() -> void:
	_skipping = true
	_say = {}
	_shown = 0.0
	next_button.visible = false
	_wait_left = 0.0
	if not _walk.is_empty():
		_finish_walk()
	_finish_moves()
	_pan = {}
	_end_land()
	_busy = false
	while not _done and not is_instance_valid(_box):
		var next: String = String(data.steps[step + 1].do) if step + 1 < data.steps.size() else ""
		if next in ["say", "wait"]:
			step += 1
			continue
		_next()
		if not _walk.is_empty():
			_finish_walk()
		_finish_moves()
		if not _pan.is_empty():
			_camera = _pan.to
			scene.grid_view.focus_cell(_camera)
			_pan = {}
		_end_land()
		_wait_left = 0.0
		if not is_instance_valid(_box):
			_busy = false
	_skipping = false


func _end_land() -> void:
	_rumble = {}
	if not _land.is_empty():
		scene.land_fx[_land.key] = 1.0
		if _land.key == "t":
			_tone.a = 0.0
		_land = {}


## 굴러오던 마차 · 뛰던 사람을 끝 자리로
func _finish_moves() -> void:
	if not _roll.is_empty():
		_props.cart = _roll.to
		_end_roll()
	if not _hop.is_empty():
		_hop_at(1.0)
		_hop = {}
	if not _coin.is_empty():
		_coin.t = _coin.sec


## 마차가 멈춤: 바퀴 소리도 같이 멎음
func _end_roll() -> void:
	if String(_roll.sound) != "":
		sounds.stop(String(_roll.sound))
	_roll = {}


## 폴짝 (k = 0 ~ 1): 자리 · 뜬 높이 (도트) · 몸 기울기
func _hop_at(k: float) -> void:
	var a: Dictionary = _actor_dict(String(_hop.id))
	a.cell = (_hop.from as Vector2).lerp(_hop.to, ease(k, 0.4))
	a.hop = roundf(sin(k * PI) * float(_hop.high))
	a.lean = float(_hop.lean) * sin(k * PI) if k < 1.0 else 0.0


func _finish_walk() -> void:
	var path: Array = _walk.path
	_actor_dict(String(_walk.id)).cell = path[-1]
	if _walk.trail != "":
		var side: Vector2 = (path[-2] if path.size() > 1 else path[-1] + Vector2(0, 1)) as Vector2
		_actor_dict(String(_walk.trail)).cell = side
	_stand()
	_walk = {}


## 배우를 한 발 옮김: 걷는 쪽을 기억 (그림이 그쪽을 봄)
func _step(a: Dictionary, to: Vector2) -> void:
	var move: Vector2 = to - (a.cell as Vector2)
	a.moving = move != Vector2.ZERO
	if a.moving:
		a.dir = move
	a.cell = to


## 걷기 끝: 앞을 보고 섬
func _stand() -> void:
	for id: String in [_walk.id, _walk.trail]:
		if id != "":
			_actor_dict(id).moving = false


func _process(delta: float) -> void:
	if _done:
		return
	if not _walk.is_empty():
		var a: Dictionary = _actor_dict(String(_walk.id))
		var path: Array = _walk.path
		var to: Vector2 = path[0]
		var pace: float = float(a.get("speed", _speed))
		_step(a, (a.cell as Vector2).move_toward(to, pace * delta))
		if _walk.trail != "":  # 따라오는 배우: 한 칸 남짓 뒤에서
			var b: Dictionary = _actor_dict(String(_walk.trail))
			var gap: float = (b.cell as Vector2).distance_to(a.cell)
			_step(b, (b.cell as Vector2).move_toward(a.cell, minf(gap - 1.1, pace * 1.5 * delta)) if gap > 1.1 else b.cell as Vector2)
		if _view == "territory" and bool(_walk.follow):
			_camera = a.cell
			scene.grid_view.focus_cell(a.cell)
		if (a.cell as Vector2).distance_to(to) < 0.01:
			path.remove_at(0)
			if path.is_empty():
				_stand()
				_walk = {}
				_busy = false
	if not _roll.is_empty():
		_roll.t += delta
		_props.cart = (_roll.from as Vector2).lerp(_roll.to, ease(clampf(_roll.t / _roll.sec, 0.0, 1.0), 1.5 if _roll.even else 0.6))  # 떠날 때는 천천히 출발, 올 때는 천천히 멈춤
		if _roll.t >= _roll.sec:
			_end_roll()
			_busy = false
	if not _hop.is_empty():
		_hop.t += delta
		var hop_k: float = clampf(_hop.t / _hop.sec, 0.0, 1.0)
		_hop_at(hop_k)
		if hop_k >= 1.0:
			_hop = {}
			_busy = false
	if not _pan.is_empty():
		_pan.t += delta
		var k: float = clampf(_pan.t / maxf(_pan.sec, 0.01), 0.0, 1.0)
		_camera = (_pan.from as Vector2).lerp(_pan.to, smoothstep(0.0, 1.0, k))
		scene.grid_view.focus_cell(_camera)
		if k >= 1.0:
			_pan = {}
			_busy = false
	if not _land.is_empty():
		_land.t += delta
		if _land.key == "t":  # 숲이 물러나는 만큼 화면 톤도 밝아짐
			_tone.a = float(_land.tone) * (1.0 - clampf(_land.t / maxf(_land.sec, 0.01), 0.0, 1.0))
		scene.land_fx[_land.key] = clampf(_land.t / maxf(_land.sec, 0.01), 0.0, 1.0)
		if _land.t >= _land.sec:
			_end_land()
			_busy = false
		scene.grid_view.queue_redraw()
	if not _rumble.is_empty():
		_rumble.t += delta
		if _rumble.t >= _rumble.sec:
			_rumble = {}
			_busy = false
	_apply_shake(delta)
	if _wait_left > 0.0:
		_wait_left -= delta
		if _wait_left <= 0.0:
			_busy = false
	_clock += delta
	for cue: Dictionary in _later:
		cue.left -= delta
		if cue.left <= 0.0:
			sounds.play(String(cue.id))
	_later = _later.filter(func(cue: Dictionary) -> bool: return cue.left > 0.0)
	if not _coin.is_empty():
		_coin.t += delta
	if not _dim.is_empty():
		_dim.t += delta
		_dark = clampf(_dim.t / _dim.sec, 0.0, 1.0)
		if _dark >= 1.0:
			_dim = {}
			_busy = false
	if not _wind.is_empty():
		_wind.t += delta
		if _wind.t >= _wind.sec:
			_wind = {}
	if not _shade.is_empty():
		_shade.k = move_toward(float(_shade.k), float(_shade.to), delta / float(_shade.sec))
		if float(_shade.k) <= 0.0 and float(_shade.to) <= 0.0:
			_shade = {}
	for lit: Dictionary in _actors.values():
		if lit.has("lamp"):
			lit.lamp = move_toward(float(lit.lamp), float(lit.get("lamp_to", lit.lamp)), delta * LAMP_SPEED)
	_fade = move_toward(_fade, 0.0, delta / FADE_SECONDS)
	if not _say.is_empty():
		_shown += delta * data.chars_per_second
		_show_choice()
	queue_redraw()
	while not _busy and not _done:
		_next()


## 지금 흔들림 세기 (1배에서 픽셀). 「화면 흔들림」이 꺼져 있으면 늘 0 (C-308)
func shake_level() -> float:
	if _done or not GameSettings.now.fx_shake:
		return 0.0
	if not _rumble.is_empty():
		return lerpf(float(_rumble.from), float(_rumble.to), clampf(_rumble.t / maxf(_rumble.sec, 0.01), 0.0, 1.0))
	if _land.is_empty():
		return 0.0
	var k: float = clampf(_land.t / maxf(_land.sec, 0.01), 0.0, 1.0)
	match String(_land.key):
		"t":  # 숲이 걷히는 동안, 마지막에 잦아듦
			return float(_land.shake) * clampf((float(_land.sec) - float(_land.t)) / LAND_SHAKE_FADE, 0.0, 1.0)
		"cross":  # 이정표가 처음 땅에 닿을 때 한 번 「쿵」
			var since: float = float(_land.t) - CROSS_HIT * float(_land.sec)
			return float(_land.shake) * clampf(1.0 - since / CROSS_SHAKE_SECONDS, 0.0, 1.0) if since >= 0.0 else 0.0
		"house":
			return HouseBuildFx.shake_level(k)
	return 0.0


## 지도 · 사람 층을 같이 흔듦 (GridView.shake — origin은 안 건드림). 대화창 · 검은 띠 · 자막은 안 흔들림
func _apply_shake(delta: float) -> void:
	if scene == null:
		return
	var grid: GridView = scene.grid_view
	var level: float = shake_level()
	if level <= 0.0:
		_shake_left = 0.0
		if grid.shake != Vector2.ZERO:
			_stop_shake()
		return
	_shake_left -= delta
	if _shake_left > 0.0:
		return
	_shake_left = SHAKE_STEP
	var px: float = float(grid.zoom_px) / 16.0
	grid.shake = Vector2(_shake_rng.randf_range(-level, level), _shake_rng.randf_range(-level, level) * 0.7).round() * px
	grid.queue_redraw()
	scene.people.queue_redraw()


func _stop_shake() -> void:
	if is_instance_valid(scene) and is_instance_valid(scene.grid_view):
		scene.grid_view.shake = Vector2.ZERO
		scene.grid_view.queue_redraw()
		scene.people.queue_redraw()


## 다음 단계를 시작 (바로 끝나는 단계면 _busy = false 그대로)
func _next() -> void:
	step += 1
	if step >= data.steps.size():
		_done = true
		_stop_shake()
		finished.emit()
		return
	var s: Dictionary = data.steps[step]
	var cellar: CellarView = scene.cellar if scene != null else null
	match String(s.do):
		"tone":
			_tone = s.color as Color
		"caption":
			_caption = String(s.text)
		"backdrop":  # {bg, lamp, guest}: 식당 같은 도트 배경으로 (bg "" = 지도로 돌아감)
			if _backdrop != String(s.bg):
				_fade = 1.0
				_pair = [{"who": String(s.get("guest", "")), "face": ""}, {"who": "mirabel", "face": Portraits.MIRABEL_DEFAULT}]
			_backdrop = String(s.bg)
			if _backdrop == "":
				_asked = 0
			_play_music()
			_backdrop_opts = {"lamp": String(s.get("lamp", "")), "shadow": 1.0}
		"hide_people":
			scene.people.visible = false
		"show_people":
			scene.people.visible = true
		"prop":
			var pool: Dictionary = cellar.props if _view == "cellar" else _props
			if s.has("at"):
				pool[String(s.id)] = _cell(s.at as Vector2)
				if s.has("art"):
					_cart = {"art": String(s.art), "lit": bool(s.get("lit", false))}
			else:
				pool.erase(String(s.id))
				if String(s.id) == "cart":
					_cart = {}
		"actor":
			_actor_dict(String(s.id))
			var a: Dictionary = _actor_dict(String(s.id))
			a.cell = _cell(s.at as Vector2)
			a.carry = bool(s.get("carry", false))
			a.sprite = String(s.get("sprite", ""))
		"leave":
			(scene.cellar.actors if _view == "cellar" else _actors).erase(String(s.id))
		"carry":
			_actor_dict(String(s.id)).carry = bool(s.on)
		"camera":
			if _view == "territory":
				_camera = _cell(s.at as Vector2)
				scene.grid_view.focus_cell(_camera)
		"pan":
			_pan = {"from": _camera, "to": _cell(s.to as Vector2), "t": 0.0, "sec": float(s.sec)}
			_busy = true
		"mark":
			_mark = {"at": _cell(s.at as Vector2), "text": String(s.text), "color": s.color} if s.has("at") else {}
		"call":
			_insert((s.on as Callable).call())
		_:
			_play_step(s)
	if _view == "cellar":
		cellar.tone = _tone


## 이야기 단계: 고르기 · 걷기 · 말 · 화면 바꾸기 · 땅 연출 · 기다림
func _play_step(s: Dictionary) -> void:
	var cellar: CellarView = scene.cellar if scene != null else null
	match String(s.do):
		"choice":
			_say = {"who": String(s.who), "text": String(s.text), "face": Portraits.face_of(String(s.who), String(s.get("portrait", "")))}
			if int(s.get("ask", 0)) > _asked:
				_asked = int(s.ask)
				_asked_at = _clock
			_seat()
			_shown = 0.0
			_busy = true
			_open_choice(s.options)
		"panel":
			_busy = true
			_open_panel(s.build as Callable)
		"walk":
			var points: Array = s.get("path", [s.get("to", Vector2.ZERO)])
			_walk = {"id": String(s.id), "path": points.map(func(p: Vector2) -> Vector2: return _cell(p)), "trail": String(s.get("trail", "")), "follow": bool(s.get("follow", true))}
			_busy = true
		"say":
			_say = {"who": String(s.who), "text": String(s.text), "face": Portraits.face_of(String(s.who), String(s.get("portrait", "")))}
			_seat()
			_shown = 0.0
			next_button.visible = true
			_busy = true
		"view":
			_view = String(s.to)
			_fade = 1.0
			_actors.clear()
			_props.clear()
			scene.cutscene_view(_view)
			if _view == "cellar":
				cellar.actors.clear()
		"coffin":
			cellar.props["coffin"] = s.at as Vector2
		"lid":
			cellar.props["lid_t"] = 0.0
			var tw := create_tween()
			tw.tween_method(func(v: float) -> void: cellar.props["lid_t"] = v, 0.0, 1.0, float(s.sec))
			tw.tween_callback(func() -> void:
				cellar.props.clear()
				cellar.show_desk = true)
			_wait_left = float(s.sec)
			_busy = true
		"zoom":
			scene.grid_view.zoom_px = float(s.px)
			scene.grid_view.focus_cell(_camera if _camera != Vector2.ZERO else scene.terr.castle_center())
		"land", "cross", "house":
			_land = {"key": "t" if String(s.do) == "land" else String(s.do), "t": 0.0, "sec": float(s.sec), "tone": _tone.a, "shake": float(s.get("shake", 0.0))}
			_busy = true
		"rumble":
			_rumble = {"t": 0.0, "sec": float(s.sec), "from": float(s.get("from", 0.0)), "to": float(s.get("to", 0.0))}
			_busy = true
		"black":
			_fade = 1.0
		"sky":
			scene.sky_at = float(s.minute)
		"fronts":
			_fronts = true
		"dark":
			_dim = {"t": 0.0, "sec": float(s.sec)}
			_busy = true
		"sound":
			if _skipping:
				return
			if float(s.get("after", 0.0)) > 0.0:
				_later.append({"id": String(s.id), "left": float(s.after)})
			else:
				sounds.play(String(s.id), 0.0, bool(s.get("loop", false)))
		"music":
			_tune = {"track": String(s.track), "level": float(s.get("level", 1.0))}
			_play_music()
		"speed":
			_speed = float(s.value)
		"roll":
			_roll = {"from": _cell(s.from as Vector2), "to": _cell(s.to as Vector2), "t": 0.0, "sec": float(s.sec), "sound": String(s.get("sound", ""))}
			_roll.even = bool(s.get("even", false))
			_cart = {"art": String(s.get("art", "")), "lit": bool(s.get("lit", false)), "flip": bool(s.get("flip", false))}
			_props.cart = _roll.from
			if String(_roll.sound) != "" and not _skipping:
				sounds.play(String(_roll.sound))
			_busy = true
		"hop":
			_hop = {"id": String(s.id), "from": _actor_dict(String(s.id)).cell, "to": _cell(s.to as Vector2), "t": 0.0, "sec": float(s.sec), "high": float(s.get("high", 5.0)), "lean": float(s.get("lean", 0.0))}
			_busy = true
		"face":
			_actor_dict(String(s.id)).dir = s.dir
			_actor_dict(String(s.id)).look = true
		"act":
			var who: Dictionary = _actor_dict(String(s.id))
			for k: String in s:
				if k in ["do", "id"]:
					continue
				if s[k] == null:
					who.erase(k)
				else:
					who[k] = s[k]
		"coin":
			_coin = {"from": String(s.from), "to": String(s.get("to", s.from)), "t": 0.0, "sec": float(s.sec), "high": float(s.high), "loop": bool(s.get("loop", false))} if s.has("from") else {}
		"memory":
			_remember(bool(s.on))
		"cart_lit":
			_cart.lit = bool(s.on)
		"wind":
			_wind = {"t": 0.0, "sec": float(s.sec)}
		"true_shadow":
			_shade = {"id": String(s.id), "k": float(_shade.get("k", 0.0)), "to": 1.0 if bool(s.on) else 0.0, "sec": float(s.sec)}
		"house_set":
			for k: String in s:
				if k != "do":
					_house[k] = s[k]
		"cellar_zoom":
			cellar.zoom_px = float(s.px)
			cellar.origin = (cellar.size * (s.screen as Vector2) - (s.at as Vector2) * cellar.zoom_px).round()
		"wait":
			_wait_left = float(s.sec)
			_busy = true


## 식당이면 식탁 곡, 아니면 이 연출이 정한 곡. 연출이 사라지면 화면의 원래 음악으로 돌아감 (Music.hold)
func _play_music() -> void:
	if GameStore.now == null:
		return
	if _backdrop != "":
		GameStore.now.music.hold(self, "supper")
	elif _tune.is_empty():
		GameStore.now.music.hold(self, "")
	else:
		GameStore.now.music.hold(self, String(_tune.track) if String(_tune.track) != "" else Music.QUIET, float(_tune.level))


## 회상으로 갔다가 (지금 화면을 통째로 적어 둠) 그대로 돌아옴
func _remember(on: bool) -> void:
	var grid: GridView = scene.grid_view
	if _veil == null:
		_veil = MemoryVeil.new()
		add_child(_veil)
		move_child(_veil, 0)  # 버튼 밑
	_veil.turn(on, not _skipping)
	if on:
		_present = {"actors": _actors, "props": _props, "house": _house, "coin": _coin, "tone": _tone, "camera": _camera, "speed": _speed, "fronts": _fronts, "zoom": grid.zoom_px, "sky": scene.sky_at}
		_actors = {}
		_props = {}
		_house = {}
		_coin = {}
		return
	if _present.is_empty():
		return
	_actors = _present.actors
	_props = _present.props
	_house = _present.house
	_coin = _present.coin
	_tone = _present.tone
	_camera = _present.camera
	_speed = _present.speed
	_fronts = _present.fronts
	scene.sky_at = _present.sky
	grid.zoom_px = _present.zoom
	grid.focus_cell(_camera)
	_present = {}


## 식탁: 말하는 사람을 제 자리에 앉힘 (미라벨은 늘 오른쪽, 나머지는 왼쪽에 바꿔 앉음)
func _seat() -> void:
	if _backdrop != "" and String(_say.who) != "":
		_pair[1 if String(_say.who) == "mirabel" else 0] = {"who": _say.who, "face": _say.face}


## 대화창: 글자가 다 안 나왔으면 다 보이고, 다 나왔으면 다음
func _advance_say() -> void:
	if _say.is_empty():
		return
	if is_instance_valid(_box):  # 고르기 중: 글만 다 보임
		_shown = String(_say.text).length()
		return
	if _shown < String(_say.text).length():
		_shown = String(_say.text).length()
		return
	_say = {}
	next_button.visible = false
	_busy = false


## 부른 함수가 돌려준 단계 (배열)를 지금 단계 바로 뒤에 끼움
func _insert(more: Variant) -> void:
	if more is Array:
		var steps: Array = data.steps.duplicate()
		for i in (more as Array).size():
			steps.insert(step + 1 + i, more[i])
		data.steps = steps


## 고르기: 대사 상자 위 오른쪽에 버튼 (Esc로 못 건너뜀)
func _open_choice(options: Array) -> void:
	var list := VBoxContainer.new()
	list.name = "CutsceneChoice"
	list.add_theme_constant_override("separation", 6)
	add_child(list)
	_box = list
	list.visible = false  # 말이 다 찍힌 뒤에 나옴 (_show_choice): 물음보다 답이 먼저 보이지 않게
	for o: Dictionary in options:
		var b := Button.new()
		b.name = String(o.get("name", "Option%d" % list.get_child_count()))
		b.text = String(o.text)
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = Vector2(480, 38)
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		if CozyTheme.above_ground() and _backdrop == "":  # 지하실 장면 · 식탁은 어두운 쪽 (C-217)
			CozyTheme.style_button(b, CozyTheme.PAPER2, 8.0)
		else:
			MoonTheme.style_button(b, 8.0)
		b.pressed.connect(func() -> void: _close_box((o.on as Callable).call() if o.has("on") else null))
		list.add_child(b)
	_place_box.call_deferred(true)


## 물음이 끝까지 찍히면 고르기 버튼이 살며시 나옴
func _show_choice() -> void:
	if not is_instance_valid(_box) or _box.visible or _shown < String(_say.text).length():
		return
	_box.visible = true
	_place_box(true)
	_box.modulate.a = 0.0
	create_tween().tween_property(_box, "modulate:a", 1.0, 0.2)


## 가운데 창: build(box: VBoxContainer, done: Callable) — done.call(단계 배열 또는 null)이면 닫고 다음
func _open_panel(build: Callable) -> void:
	var panel := PanelContainer.new()
	panel.name = "CutscenePanel"
	var bright: bool = CozyTheme.above_ground()
	if bright:
		panel.theme = CozyTheme.theme()
	panel.add_theme_stylebox_override("panel", CozyTheme.window(18.0) if bright else MoonTheme.window(0.97, 18.0))
	panel.custom_minimum_size = Vector2(440, 0)
	add_child(panel)
	_box = panel
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 5)
	panel.add_child(box)
	build.call(box, _close_box)
	_place_box.call_deferred(false)


func _place_box(choice: bool) -> void:
	if not is_instance_valid(_box):
		return
	_box.reset_size()
	if choice and _backdrop != "":  # 식탁: 두 얼굴 사이
		_box.position = Vector2((size.x - _box.size.x) / 2.0, size.y - DialogBox.BOX_BOTTOM - DialogBox.BOX_H - 10.0 - _box.size.y).round()
	elif choice:
		var under: float = 0.0 if String(_say.get("text", "")) == "" else DialogBox.BOX_H + 12.0  # 글 없는 고르기는 대화창 자리까지 내려와 사람을 안 가림
		_box.position = Vector2(size.x - DialogBox.BOX_MARGIN - _box.size.x, size.y - DialogBox.BOX_BOTTOM - under - _box.size.y)
	else:
		_box.position = ((size - _box.size) / 2.0).round()


func _close_box(more: Variant = null) -> void:
	if not is_instance_valid(_box):
		return
	_box.queue_free()
	_box = null
	_say = {}
	_insert(more)
	_busy = false


## 배우 칸 (영지 = 영주 집 가운데에서 떨어진 칸)
func _cell(at: Vector2) -> Vector2:
	if _view == "territory":
		return scene.terr.castle_center() + at
	return at


## 배우 사전: 지하실이면 CellarView의 것 (같은 그림 순서), 영지면 여기 것
func _actor_dict(id: String) -> Dictionary:
	var pool: Dictionary = scene.cellar.actors if _view == "cellar" else _actors
	if not pool.has(id):
		pool[id] = {"cell": Vector2.ZERO, "carry": false}
	return pool[id]


func _draw() -> void:
	var view: Vector2 = size
	if _view == "territory":
		var grid: GridView = scene.grid_view
		var cs: float = grid.cell_size()
		var px: float = cs / 16.0  # 그림 도트 하나 (영지 건물 · 영지민과 같은 배율)
		var front: float = float(scene.terr.map.castle_rect().end.y)
		var housed: bool = _props.has("cart") and (_props.cart as Vector2).y >= front
		if housed:  # 커튼 · 문은 집 앞을 지나는 마차 밑에
			HouseLife.draw(self, grid, scene.terr, _house)
		if _props.has("cart"):  # 마차: 뒷문 (그림 왼쪽 끝)이 그 칸
			var tex: Texture2D = PixelArt.texture("cellar", String(_cart.get("art", "")) + ("cart" if _roll.is_empty() or _roll.t > _roll.sec - HOOF_STOP else "cart_w%d" % (int(_clock / HOOF_BEAT) % 4)))
			var rect: Rect2 = _cart_rect(grid, tex)
			var horse: bool = HORSES.has(String(_cart.get("art", "")))
			for wheel: Vector3 in [Vector3(22, 66, 16)] if horse else [Vector3(14, 68, 12), Vector3(50, 68, 10), Vector3(92, 66, 16)]:
				_shadow(rect.position + Vector2(wheel.x, wheel.y) * px, wheel.z * px)
			if bool(_cart.get("flip", false)):
				draw_set_transform(Vector2(rect.get_center().x * 2.0, 0), 0.0, Vector2(-1, 1))
			draw_texture_rect(tex, rect, false)
			draw_set_transform(Vector2.ZERO)
		var ids: Array = _actors.keys()
		ids.sort_custom(func(p: String, q: String) -> bool: return (_actors[p].cell as Vector2).y < (_actors[q].cell as Vector2).y)
		for id: String in ids:
			var a: Dictionary = _actors[id]
			if not housed and (a.cell as Vector2).y >= front:  # 집 뒤에 선 사람 다음, 집 앞에 선 사람 전에
				HouseLife.draw(self, grid, scene.terr, _house)
				housed = true
			var at: Vector2 = grid.cell_to_screen(a.cell as Vector2)
			if not _draw_person(id, a, at, px):
				continue
			if _fronts:
				var wide: Vector2 = Vector2(LAMP_GLOW, LAMP_GLOW) * 2.4 if a.has("lamp") else ACTOR_BOX
				_draw_fronts(grid, a.cell as Vector2, Rect2(at - Vector2(wide.x / 2.0, wide.y * 0.7) * px, wide * px))
			if bool(a.carry):  # 천에 싼 관을 머리 위로
				var b: Texture2D = PixelArt.texture("cellar", "bundle")
				var bs: Vector2 = Vector2(b.get_size()) * px
				draw_texture_rect(b, Rect2(at + Vector2(-bs.x / 2.0, -21.0 * px - bs.y), bs), false)
		if not housed:
			HouseLife.draw(self, grid, scene.terr, _house)
		if _tone.a > 0.0:
			draw_rect(Rect2(Vector2.ZERO, view), _tone)
			if _props.has("cart") and not HORSES.has(String(_cart.get("art", ""))):  # 마차 등불은 새벽빛 위에
				var lit: Texture2D = PixelArt.texture("cellar/lights", "cart")
				draw_texture_rect(lit, _cart_rect(grid, lit), false)
			if bool(_cart.get("lit", false)):
				BaronFx.cart_lamp(self, _cart_rect(grid, PixelArt.texture("cellar", "cart")), px)
		if not _shade.is_empty() and _actors.has(_shade.id):
			_draw_flare(grid, px, ids)
		for id: String in ids:  # 성문 등은 밤빛 위에: 언제나 같은 밝기
			var holder: Dictionary = _actors[id]
			if bool(holder.get("gate_lamp", false)):
				BaronFx.lamp(self, grid.cell_to_screen(holder.cell as Vector2), px, holder.get("dir", Vector2.DOWN) as Vector2)
		CoinFx.draw(self, grid.cell_to_screen, _actors, _coin, px)
		if not _wind.is_empty():
			BaronFx.wind(self, view, float(_wind.t) / float(_wind.sec), float(_wind.t))
		if not _mark.is_empty():  # 감찰관 눈에 띈 것 (C-209)
			var font: Font = ThemeDB.fallback_font
			var w: float = font.get_string_size(String(_mark.text), HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x
			var p0: Vector2 = grid.cell_to_screen(_mark.at as Vector2) + Vector2(-w / 2.0 - 12.0, -cs * 2.2)
			draw_rect(Rect2(p0, Vector2(w + 24.0, 32.0)), Color(CozyTheme.PAPER, 0.97))
			draw_rect(Rect2(p0, Vector2(w + 24.0, 32.0)), _mark.color as Color, false, 2.0)
			draw_string(font, p0 + Vector2(12, 22), String(_mark.text), HORIZONTAL_ALIGNMENT_LEFT, -1, 18, _mark.color as Color)
	if _backdrop != "":
		_draw_table(view)
		return
	if _fade > 0.0:
		draw_rect(Rect2(Vector2.ZERO, view), Color(0, 0, 0, _fade))
	if _dark > 0.0:
		draw_rect(Rect2(Vector2.ZERO, view), Color(0.01, 0.01, 0.03, _dark))
	DialogBox.draw_bars(self, view)
	DialogBox.draw_caption(self, view, _caption)
	if _say.is_empty() or String(_say.text) == "":  # 글 없는 고르기: 단추만
		return
	var box: Rect2 = DialogBox.draw_say(self, view, String(_say.who), String(_say.get("face", "")), String(_say.text), _shown)
	next_button.visible = not is_instance_valid(_box)
	next_button.position = box.end - Vector2(70, 40)


## 식탁: 도트 식당 + 두 사람의 얼굴이 늘 같이 보임 (말하지 않는 쪽은 어둡게). 미라벨이 속내를 드러낼 때 벽의 그림자가 눈을 뜸
func _draw_table(view: Vector2) -> void:
	var opts: Dictionary = _backdrop_opts.duplicate()
	opts["eyes"] = 1.0 if String(_pair[1].get("face", "")) in ["angry", "smug", "fang", "flustered"] else 0.0
	StoryArt.draw(self, view, _backdrop, _clock, opts)
	var box: Rect2 = DialogBox.box_rect(view)
	var who: String = String(_say.get("who", ""))
	for i in 2:
		if String(_pair[i].get("who", "")) != "":
			StoryArt.person(self, view, String(_pair[i].who), String(_pair[i].face), i == 0, box.position.y + DialogBox.PORTRAIT_SINK, minf(300.0, view.y * 0.48), who == "" or who == String(_pair[i].who), 0.02)
	if _fade > 0.0:
		draw_rect(Rect2(Vector2.ZERO, view), Color(0, 0, 0, _fade))
	_draw_asks()
	if not is_instance_valid(_box):
		DialogBox.draw_caption(self, view, _caption, 40.0)
	if _say.is_empty():
		return
	var area: Rect2 = DialogBox.draw_wide_say(self, view, who, String(_say.text), _shown)
	next_button.visible = not is_instance_valid(_box)
	next_button.position = area.end - Vector2(70, 40)


## 물음의 수: 천장에 걸린 작은 등 셋. 물을 때마다 하나씩 켜짐 (말 속에 「질문 3/3」을 넣지 않게)
func _draw_asks() -> void:
	if _asked <= 0:
		return
	var cell: Vector2 = StoryArt.OATH_CELL
	for i in ASKS:
		var at := Vector2(18.0 + i * 52.0, -64.0)
		var lit: bool = i < _asked
		var since: float = _clock - _asked_at if i == _asked - 1 else 9.0
		var frame: int = 0
		if lit:
			frame = 1 + int(since / 0.12) if since < 0.8 else 8 + (int(_clock / 0.14) + i * 3) % 8
			StoryArt.glow(self, at + Vector2(cell.x / 2.0, 102.0), 44.0, StoryArt.EMBER, 0.55 * clampf(since / 0.8, 0.0, 1.0))
		draw_texture_rect_region(PixelArt.texture("story", "oath_lamp"), Rect2(at, cell), Rect2(Vector2(frame * cell.x, 0), cell))


## 배우 한 명 (발 = at): 등불 빛 → 발밑 그림자 → 몸 → 든 등불. 그림이 없으면 거짓
func _draw_person(id: String, a: Dictionary, at: Vector2, px: float) -> bool:
	var tex: Texture2D = _actor_art(id, String(a.get("sprite", "")))
	if tex == null:
		return false
	if a.has("lamp"):
		_lamp_glow(at, px, a)
	_shadow(at + Vector2(0, px), px * 7.0)
	PixelArt.draw_actor(self, tex, at + Vector2(0, px * 2.0), px, a)
	if a.has("lamp"):
		_lamp_draw(at, px, a)
	return true


func _actor_art(id: String, file: String) -> Texture2D:
	var tex: Texture2D = PixelArt.character(file if file != "" else "lord" if id == "mirabel" else id)
	return tex if tex != null else PixelArt.texture("companions", file)  # 이름 있는 동료는 companions/ 그림


## 성문 등을 들이민 순간: 등빛 → 바닥의 본모습 그림자 → 그 위에 빛을 받은 가까운 사람들
func _draw_flare(grid: GridView, px: float, ids: Array) -> void:
	var k: float = float(_shade.k)
	var cell: Vector2 = _actors[_shade.id].cell
	BaronFx.flare(self, grid.cell_to_screen(cell), px, k)
	BaronFx.true_shadow(self, grid.cell_to_screen(cell) + Vector2(px, px), px, k, _clock)
	var night: Color = Color.WHITE.lerp(Color(_tone, 1.0), _tone.a)
	for id: String in ids:
		var a: Dictionary = _actors[id]
		var far: float = (a.cell as Vector2).distance_to(cell)
		var tex: Texture2D = _actor_art(id, String(a.get("sprite", "")))
		if far > FLARE_CELLS or tex == null:
			continue
		var lit: Dictionary = a.duplicate()
		lit["tint"] = night.lerp(Color(1.0, 0.92, 0.8), k * (1.0 - clampf((far - 1.4) / 1.8, 0.0, 1.0)))
		PixelArt.draw_actor(self, tex, grid.cell_to_screen(a.cell as Vector2) + Vector2(0, px * 2.0), px, lit)


## 이 칸보다 앞에 선 건물 · 나무를 area 안쪽만 한 번 더 그림 → 뒤에 선 배우와 빛이 가려짐. 짓는 중인 반투명 건물은 빼고
func _draw_fronts(grid: GridView, cell: Vector2, area: Rect2) -> void:
	for thing: Dictionary in grid.sprites:
		var rect: Rect2 = thing.rect
		if thing.tex == null or not bool(thing.get("solid", true)) or (thing.foot as Rect2).end.y <= cell.y or not rect.intersects(area):
			continue
		var part: Rect2 = rect.intersection(area)
		var tex: Texture2D = thing.tex
		var dots: Vector2 = Vector2(tex.get_size()) / rect.size
		var from := Rect2((part.position - rect.position) * dots, part.size * dots)
		draw_texture_rect_region(tex, part, from, grid.modulate)
		var light: Texture2D = NightLights.light_of(tex)
		if light != null:
			draw_texture_rect_region(light, part, from, Color(1, 1, 1, NightLights.amount(grid.modulate)))


## 든 등불의 자리: 손 옆, 걸으면 흔들림
func _lamp_at(at: Vector2, px: float, a: Dictionary) -> Vector2:
	var side: float = float(a.lamp_side) if a.has("lamp_side") else -1.0 if (a.get("dir", Vector2.LEFT) as Vector2).x < 0.0 else 1.0
	return at + Vector2(side * 8.0, -5.0 + (roundf(sin(_clock * 7.0)) if bool(a.get("moving", false)) else 0.0)) * px


## 등불 빛: 땅에 납작한 빛 웅덩이 + 등 둘레의 둥근 빛
func _lamp_glow(at: Vector2, px: float, a: Dictionary) -> void:
	var k: float = float(a.lamp) * (0.94 + 0.06 * sin(_clock * 9.0))
	draw_set_transform(at + Vector2(0, px), 0.0, Vector2(1.0, 0.45))
	StoryArt.glow(self, Vector2.ZERO, LAMP_GLOW * px, Color("ffb13b"), 0.5 * k)
	draw_set_transform(Vector2.ZERO)
	StoryArt.glow(self, _lamp_at(at, px, a), 24.0 * px, Color("ffc766"), 0.6 * k)


func _lamp_draw(at: Vector2, px: float, a: Dictionary) -> void:
	var c: Vector2 = _lamp_at(at, px, a)
	var k: float = float(a.lamp)
	draw_rect(Rect2(c + Vector2(-2, -4) * px, Vector2(4, 7) * px), Color("1b1020"))
	draw_rect(Rect2(c + Vector2(-1, -5) * px, Vector2(2, 1) * px), Color("1b1020"))
	draw_rect(Rect2(c + Vector2(-1, -2) * px, Vector2(2, 4) * px), Color("4a2c1e").lerp(Color("ffd873"), k))
	draw_rect(Rect2(c + Vector2(-1, -1) * px, Vector2(1, 2) * px), Color("5a3a20").lerp(Color("fff6c8"), k))


## 마차 그림이 놓일 자리: 바퀴가 그 칸 바닥, 뒷문이 그 칸 왼쪽
func _cart_rect(grid: GridView, tex: Texture2D) -> Rect2:
	var cs: float = grid.cell_size()
	var ts: Vector2 = Vector2(tex.get_size()) * cs / 16.0
	return Rect2(grid.cell_to_screen(_props.cart as Vector2) + Vector2(-0.4 * cs, 0.4 * cs - ts.y), ts)


## 발밑 · 바퀴 밑 그림자 (납작한 동그라미)
func _shadow(at: Vector2, r: float) -> void:
	draw_set_transform(at, 0.0, Vector2(1.0, 0.34))
	draw_circle(Vector2.ZERO, r, Color(0, 0, 0, 0.28))
	draw_set_transform(Vector2.ZERO)
