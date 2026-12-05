class_name BattleFx
extends Control
## 전투 연출 층 (C-013): 피 튀김 · 치명타 멈춤·번쩍·흔들림 · 쓰러진 자리 피 웅덩이 · 피의 권능(손목에서 피 + 빨간 숫자).
## BattleLogic의 연출 신호(struck · fell · hp_paid)만 듣는다. 규칙은 건드리지 않음.
## 웹으로 치면 화면 맨 위에 pointer-events: none으로 덮은 <canvas>.

const GRAVITY: float = 420.0

var scene: Control
## 흔들 노드 (전투 화면 본문)
var shake_target: Control
var screen_fx: ScreenFx
## 날아가는 방울: {pos, vel, life, color, size}
var _drops: Array[Dictionary] = []
## 남는 웅덩이 (전투 끝까지): {pos, radius, grow, color}
var _pools: Array[Dictionary] = []
## 떠오르는 글: {pos, text, life, color}
var _texts: Array[Dictionary] = []
var _shake: float = 0.0
var _shake_base: Vector2 = Vector2.ZERO
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_rng.randomize()
	if shake_target != null:
		_shake_base = shake_target.position


func _exit_tree() -> void:
	Engine.time_scale = 1.0  # 멈춤 중에 화면이 바뀌어도 시간은 되돌림


## 몸 가운데 (이 층 좌표). 그 칸 그림이 없으면 칸 가운데
func body_point(view: Control) -> Vector2:
	if view == null:
		return size / 2.0
	var local: Vector2 = Vector2(SlotView.PAD + SlotView.SHAPE_SIZE / 2.0, view.size.y / 2.0)
	return view.global_position + local - global_position


## 맞음: 핏방울 3~6개 (치명타면 ×2 + 멈춤·번쩍·흔들림). 피 없는 적은 뼛가루
func on_struck(view: Control, unit: BattleUnit, crit: bool) -> void:
	var g: GoreRules = GoreRules.get_rules()
	var at: Vector2 = body_point(view)
	var count: int = _rng.randi_range(g.splat_min, g.splat_max) * (g.crit_splat_mult if crit else 1)
	var away: float = -1.0 if unit.team == BattleUnit.Team.PLAYER else 1.0  # 맞은 쪽 뒤로 튐
	for i in count:
		var vel := Vector2(away * _rng.randf_range(40, 170), _rng.randf_range(-190, -50))
		_drops.append({"pos": at + Vector2(_rng.randf_range(-6, 6), _rng.randf_range(-10, 4)), "vel": vel,
			"life": _rng.randf_range(0.45, 0.8), "color": splat_color(unit), "size": _rng.randf_range(2.0, 3.5)})
	if crit:
		_hitstop(g.hitstop_seconds)
		_shake = g.crit_shake
		if screen_fx != null:
			screen_fx.flash()


## 쓰러짐: 그 자리에 웅덩이가 번져서 전투 끝까지 남음
func on_fell(view: Control, unit: BattleUnit) -> void:
	_pools.append({"pos": body_point(view) + Vector2(0, 22), "radius": 0.0, "grow": _rng.randf_range(22, 30), "color": splat_color(unit)})


## 피의 권능: 손목에서 피가 똑똑 + 소모한 HP 빨간 숫자
func on_hp_paid(view: Control, amount: int) -> void:
	var at: Vector2 = body_point(view) + Vector2(10, 4)
	for i in 5:
		_drops.append({"pos": at + Vector2(_rng.randf_range(-2, 2), 0), "vel": Vector2(_rng.randf_range(-8, 8), _rng.randf_range(-20, 30) + i * 12),
			"life": 0.5 + i * 0.08, "color": GoreRules.get_rules().blood(), "size": 2.5})
	_texts.append({"pos": body_point(view) + Vector2(-10, -30), "text": "-%d HP" % amount, "life": 1.0, "color": Color(1.0, 0.25, 0.25)})


## 피 색 (피 없는 적은 뼛가루, 「피 연출」을 끄면 회색 먼지)
func splat_color(unit: BattleUnit) -> Color:
	var g: GoreRules = GoreRules.get_rules()
	if unit != null and unit.data != null and g.bloodless_factions.has(unit.data.faction):
		return g.bone_dust_color
	return g.blood()


func pool_count() -> int:
	return _pools.size()


func drop_count() -> int:
	return _drops.size()


## 치명타 멈춤: 게임 시간을 잠깐 거의 멈춤 (실제 시간으로 되돌림)
func _hitstop(seconds: float) -> void:
	if seconds <= 0.0 or not is_inside_tree():
		return
	Engine.time_scale = 0.02
	await get_tree().create_timer(seconds, true, false, true).timeout
	Engine.time_scale = 1.0


func _process(delta: float) -> void:
	var real: float = delta / maxf(Engine.time_scale, 0.0001) if Engine.time_scale < 1.0 else delta
	var moving: bool = Engine.time_scale >= 1.0  # 멈춤 동안 방울도 멈춤
	if moving:
		for d: Dictionary in _drops:
			d.vel.y += GRAVITY * delta
			d.pos += d.vel * delta
			d.life -= delta
		_drops = _drops.filter(func(d: Dictionary) -> bool: return d.life > 0.0)
		for p: Dictionary in _pools:
			p.radius = minf(p.radius + delta * 45.0, p.grow)
		for t: Dictionary in _texts:
			t.pos.y -= delta * 25.0
			t.life -= delta
		_texts = _texts.filter(func(t: Dictionary) -> bool: return t.life > 0.0)
	if shake_target != null:
		_shake = maxf(_shake - real * 30.0, 0.0)
		shake_target.position = _shake_base + (Vector2(_rng.randf_range(-1, 1), _rng.randf_range(-1, 1)) * _shake if _shake > 0.0 else Vector2.ZERO)
	queue_redraw()


func _draw() -> void:
	for p: Dictionary in _pools:  # 납작한 웅덩이 (3/4 시점)
		draw_set_transform(p.pos, 0.0, Vector2(1.0, 0.35))
		draw_circle(Vector2.ZERO, p.radius, p.color)
		draw_circle(Vector2(p.radius * 0.3, -p.radius * 0.2), p.radius * 0.45, (p.color as Color).darkened(0.25))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	for d: Dictionary in _drops:
		draw_rect(Rect2(d.pos, Vector2(d.size, d.size)), d.color)
	for t: Dictionary in _texts:
		var c: Color = t.color
		c.a = clampf(t.life * 1.5, 0.0, 1.0)
		draw_string(ThemeDB.fallback_font, t.pos, t.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, c)
