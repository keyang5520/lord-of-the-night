class_name BattleIntro
extends Control
## 전투 앞 연출 재생기 (C-167, 「브람 구출」): 전투 무대를 그대로 두고 단계표 (BattleIntroData)를 차례로. 전투 시계는 멈춰 있음 (battle_scene이 _intro를 봄).
## 웹으로 치면 같은 컴포넌트가 「인트로 상태」로 먼저 마운트됐다가 상태만 바꿔 「전투 상태」가 되는 것 — 끝나면 이 층만 사라지고 화면은 그대로 싸움.
## 대화창 · 띠 · 자막은 지도 연출과 같은 DialogBox. 클릭 · Space · Enter · [다음] = 다음 (글이 찍히는 중이면 한 번에 다 보임),
## Esc · [건너뛰기] = skip_to 단계로 바로 (그 앞의 남는 결과만: 나타남 · 숨김 · 피해 · 끊김). 시간은 실제 시간 (전투 속도와 상관없음).

signal finished

const APPEAR_SECONDS: float = 0.3
## 때림 · 화살이 닿는 때
const HIT_AT: float = 0.15
const ARROW_SECONDS: float = 0.35
## 끝날 때 검은 띠가 걷히는 시간
const CLOSE_SECONDS: float = 0.25

var scene: Node
var data: BattleIntroData
var step: int = -1
var _busy: bool = false
var _wait_left: float = 0.0
var _say: Dictionary = {}
var _shown: float = 0.0
var _caption: String = ""
## 예고 바만 차오름: {view, age, sec, stop}
var _tele: Dictionary = {}
## 날아가는 화살: {from, to, age}
var _arrow: Dictionary = {}
var _banner: String = ""
var _banner_left: float = 0.0
var _closing: float = -1.0
var _done: bool = false
var _tweens: Array[Tween] = []
var next_button: Button
var skip_button: Button


func setup(p_scene: Node, p_data: BattleIntroData) -> void:
	scene = p_scene
	data = p_data


func _ready() -> void:
	name = "BattleIntro"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if size == Vector2.ZERO:
		size = get_viewport_rect().size
	mouse_filter = Control.MOUSE_FILTER_STOP
	skip_button = Button.new()
	skip_button.name = "IntroSkip"
	skip_button.text = "건너뛰기 (Esc)"
	skip_button.focus_mode = Control.FOCUS_NONE
	skip_button.position = Vector2(size.x - 150.0, 12.0)
	skip_button.pressed.connect(skip)
	add_child(skip_button)
	next_button = Button.new()
	next_button.name = "IntroNext"
	next_button.text = "다음"
	next_button.focus_mode = Control.FOCUS_NONE
	next_button.visible = false
	next_button.pressed.connect(_advance_say)
	add_child(next_button)
	_next()


func _gui_input(event: InputEvent) -> void:
	var click := event as InputEventMouseButton
	if click != null and click.pressed and click.button_index == MOUSE_BUTTON_LEFT:
		_advance_say()
		accept_event()


func _input(event: InputEvent) -> void:
	if _done or event.is_echo() or not event.is_pressed() or not (event is InputEventKey or event is InputEventJoypadButton):
		return
	if event.is_action_pressed("ui_cancel"):
		skip()
	elif event.is_action_pressed("ui_accept") or (event is InputEventKey and (event as InputEventKey).keycode == KEY_SPACE):
		_advance_say()  # 연출 중 Space는 전투 일시정지가 아님
	get_viewport().set_input_as_handled()  # 연출 동안 전투 단축키 (카드 · 자동 · 속도)는 안 받음


## 건너뛰기: skip_to 단계로 (그 앞의 남는 결과만 바로). 이미 지났으면 그대로
func skip() -> void:
	var mark: int = -1
	for i in range(maxi(step, 0), data.steps.size()):
		if String((data.steps[i] as Dictionary).get("do", "")) == "skip_to":
			mark = i
			break
	if _done or mark == -1 or step >= mark:
		return
	for tw in _tweens:
		if tw.is_valid():
			tw.kill()
	_tweens.clear()
	for i in range(step + 1, mark):  # 지금 단계는 이미 시작됨 (피해는 시작할 때 들어감)
		_settle(data.steps[i])
	_settle_running()
	_say = {}
	next_button.visible = false
	_caption = ""
	_arrow = {}
	_wait_left = 0.0
	step = mark
	_busy = false
	_next()


## 건너뛴 단계의 남는 결과
func _settle(s: Dictionary) -> void:
	match String(s.get("do", "")):
		"hide":
			_set_shown(String(s.unit), false)
		"appear":
			_set_shown(String(s.unit), true)
		"lunge":
			_damage(_unit(String(s.to)), float(s.get("dmg_pct", 0.0)), false)
		"cut":
			var view: SlotView = _view(String(s.unit))
			if view != null:
				view.intro_cast = -1.0


## 진행 중이던 것 정리 (나타나던 유닛은 또렷하게 · 예고 바는 깨진 단계가 뒤에 있으면 그쪽이 지움)
func _settle_running() -> void:
	for view: SlotView in scene._slot_views:
		if view.visible:
			view.modulate.a = 1.0
	_tele = {}


func _process(delta: float) -> void:
	if _done:
		return
	if _closing >= 0.0:
		_closing += delta
		queue_redraw()
		if _closing >= CLOSE_SECONDS:
			_done = true
			finished.emit()
		return
	if _wait_left > 0.0:
		_wait_left -= delta
		if _wait_left <= 0.0:
			_busy = false
	if not _tele.is_empty():
		_tele.age = float(_tele.age) + delta
		var view: SlotView = _tele.view
		view.intro_cast = minf(float(_tele.age) / maxf(float(_tele.sec), 0.01), 1.0) * float(_tele.stop)
		view.queue_redraw()
		if float(_tele.age) >= float(_tele.sec):
			_tele = {}
	if not _arrow.is_empty():
		_arrow.age = float(_arrow.age) + delta
		if float(_arrow.age) >= ARROW_SECONDS:
			_arrow = {}
	if _banner_left > 0.0:
		_banner_left -= delta
		if _banner_left <= 0.0:
			_banner = ""
	if not _say.is_empty():
		_shown += delta * data.chars_per_second
	queue_redraw()
	while not _busy and not _done and _closing < 0.0:
		_next()


## 다음 단계를 시작 (바로 끝나는 단계면 _busy = false 그대로)
func _next() -> void:
	step += 1
	if step >= data.steps.size():
		_closing = 0.0  # 검은 띠가 걷히고 끝
		_busy = true
		return
	var s: Dictionary = data.steps[step]
	match String(s.get("do", "")):
		"caption":
			_caption = String(s.text)
		"narrate", "say":
			var who: String = String(s.get("who", "")) if String(s.do) == "say" else ""
			_say = {"who": who, "text": String(s.text), "face": Portraits.face_of(who, String(s.get("face", "")))}
			_shown = 0.0
			next_button.visible = true
			_busy = true
		"hide":
			_set_shown(String(s.unit), false)
		"appear":
			var view: SlotView = _view(String(s.unit))
			if view != null:
				view.visible = true
				view.modulate.a = 0.0
				var tw := create_tween()
				tw.tween_property(view, "modulate:a", 1.0, APPEAR_SECONDS)
				_tweens.append(tw)
			_wait(APPEAR_SECONDS)
		"lunge":
			var from: SlotView = _view(String(s.from))
			if from != null:
				from.lunge_fx()
			var target: BattleUnit = _unit(String(s.to))
			_damage(target, float(s.get("dmg_pct", 0.0)), true)
			_wait(SlotView.LUNGE_SECONDS)
		"shoot":
			var shooter: BattleUnit = _unit(String(s.from))
			var target: BattleUnit = _unit(String(s.to))
			if shooter != null and target != null:
				var from_view: SlotView = _view(String(s.from))
				if from_view != null:
					from_view.lunge_fx()
				_arrow = {"from": scene._head_of(shooter) + Vector2(0, 40), "to": scene._head_of(target) + Vector2(0, 40), "age": 0.0}
				var miss: bool = bool(s.get("miss", false))
				var tw := create_tween()
				tw.tween_interval(ARROW_SECONDS)
				tw.tween_callback(func() -> void:
					if miss:
						scene._fx.word(scene._head_of(target) + Vector2(0, -30), "빗나감", Color(0.8, 0.85, 0.9))
					else:
						_damage(target, 0.0, true))
				_tweens.append(tw)
				scene._sfx.play("slash")
			_wait(ARROW_SECONDS)
		"telegraph":
			var view: SlotView = _view(String(s.unit))
			if view != null:
				view.intro_cast = 0.0
				view.intro_cast_text = ""
				_tele = {"view": view, "age": 0.0, "sec": float(s.get("sec", 1.0)), "stop": float(s.get("stop_at", 0.9))}
				scene._sfx.play("cast_warn")
			_wait(float(s.get("sec", 1.0)))
		"cut":
			var view: SlotView = _view(String(s.unit))
			var unit: BattleUnit = _unit(String(s.unit))
			if view != null and unit != null:
				view.intro_cast = -1.0
				view.hit_fx()
				scene._fx.word(scene._head_of(unit) + Vector2(0, -30), "끊김!")
				scene._sfx.play("break")
		"flash":
			scene._fx.edge_flash()
		"turn":
			var enemy: bool = String(s.get("team", "enemy")) == "enemy"
			for view: SlotView in scene._slot_views:
				if view.unit != null and (view.team == BattleUnit.Team.ENEMY) == enemy:
					view.shake_fx()
		"banner":
			_banner = String(s.text)
			_banner_left = float(s.get("sec", 0.6))
			_wait(_banner_left)
		"wait":
			_wait(float(s.sec))


func _wait(sec: float) -> void:
	_wait_left = maxf(sec, 0.001)
	_busy = true


## 대화창: 글자가 다 안 나왔으면 다 보이고, 다 나왔으면 다음
func _advance_say() -> void:
	if _say.is_empty():
		return
	if _shown < String(_say.text).length():
		_shown = String(_say.text).length()
		return
	_say = {}
	next_button.visible = false
	_busy = false


## 연출 피해: 최대 HP의 pct% (진짜 HP, 1 아래로는 안 내려감). show면 번쩍 · 숫자
func _damage(unit: BattleUnit, pct: float, show: bool) -> void:
	if unit == null:
		return
	var amount: int = roundi(unit.data.max_hp * pct / 100.0)
	if amount > 0:
		unit.hp = maxi(unit.hp - amount, 1)
	if not show:
		return
	var tw := create_tween()
	tw.tween_interval(HIT_AT)
	tw.tween_callback(func() -> void:
		var view: SlotView = scene._view_of(unit)
		if view != null:
			view.hit_fx()
		if amount > 0 and GameState.fx_numbers:
			scene._fx.number(scene._head_of(unit) + Vector2(0, 10), amount, "normal")
		scene._sfx.play("hit"))
	_tweens.append(tw)


func _set_shown(ref: String, on: bool) -> void:
	var view: SlotView = _view(ref)
	if view != null:
		view.visible = on
		view.modulate.a = 1.0


## 유닛 이름 → 전투 유닛: lord · guest (손님 아군, 없으면 영주 아닌 첫 아군) · enemy:<n> (칸 순서로 n번째 적)
func _unit(ref: String) -> BattleUnit:
	var logic: BattleLogic = scene._logic
	if ref == "lord":
		return logic.get_lord()
	if ref == "guest":
		var first: BattleUnit = null
		for u in logic.units:
			if u.team == BattleUnit.Team.PLAYER and not u.data.is_lord:
				if u.data.id == RunState.GUEST_ID:
					return u
				if first == null:
					first = u
		return first
	if ref.begins_with("enemy:"):
		var foes: Array[BattleUnit] = []
		for u in logic.units:
			if u.team == BattleUnit.Team.ENEMY and u.is_active():
				foes.append(u)
		foes.sort_custom(func(a: BattleUnit, b: BattleUnit) -> bool: return a.slot < b.slot)
		var i: int = int(ref.get_slice(":", 1))
		return foes[i] if i >= 0 and i < foes.size() else null
	return null


func _view(ref: String) -> SlotView:
	return scene._view_of(_unit(ref))


func _draw() -> void:
	var view: Vector2 = size
	var cover: float = 1.0 - (_closing / CLOSE_SECONDS if _closing >= 0.0 else 0.0)
	DialogBox.draw_bars(self, view, cover)
	if _closing >= 0.0:
		return
	if not _arrow.is_empty():
		var t: float = clampf(float(_arrow.age) / ARROW_SECONDS, 0.0, 1.0)
		var from: Vector2 = scene._fx.to_local_pos(_arrow.from)
		var to: Vector2 = scene._fx.to_local_pos(_arrow.to)
		var head: Vector2 = from.lerp(to, t) + Vector2(0, -sin(t * PI) * 30.0)
		var dir: Vector2 = (to - from).normalized()
		draw_line(head - dir * 26.0, head, Color(0.9, 0.85, 0.7), 2.0)
	if _banner != "":
		var font: Font = ThemeDB.fallback_font
		var w: float = font.get_string_size(_banner, HORIZONTAL_ALIGNMENT_LEFT, -1, 44).x
		var at := Vector2((view.x - w) / 2.0, view.y * 0.42)
		draw_string_outline(font, at, _banner, HORIZONTAL_ALIGNMENT_LEFT, -1, 44, 6, Color(0, 0, 0, 0.85))
		draw_string(font, at, _banner, HORIZONTAL_ALIGNMENT_LEFT, -1, 44, Color(1.0, 0.85, 0.4))
	DialogBox.draw_caption(self, view, _caption)
	if _say.is_empty():
		return
	var box: Rect2 = DialogBox.draw_say(self, view, String(_say.who), String(_say.get("face", "")), String(_say.text), _shown)
	next_button.position = box.end - Vector2(70, 40)
