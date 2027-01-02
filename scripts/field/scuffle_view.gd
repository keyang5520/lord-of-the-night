class_name ScuffleView
extends VBoxContainer
## 싸우지 않고 이기기의 화면: 우리 파티와 그 적들이 밤 배경에서 잠깐 투닥거리고, 적이 쓰러지면 얻은 것이 튀어나옴.
## 계산은 이미 끝나 있고 여기서는 보여 주기만. 누르면 (ui_accept도) 바로 결과, 결과에서 한 번 더 누르면 닫힘

## 결과가 나와 크기가 달라짐 (창 자리를 다시 잡게) · [확인]
signal grew
signal closed

const BOX := Vector2(576, 210)
const FLOOR: float = 182.0
## 달려듦 · 투닥투닥 · 하나씩 쓰러지는 사이 · 다 쓰러지고 결과까지 (초)
const RUN_IN: float = 0.5
const BRAWL: float = 1.5
const FALL_GAP: float = 0.16
const REST: float = 0.45
## 전리품이 쓰러진 적에게서 튀어 오르는 시간 · 높이
const HOP: float = 0.55
const HOP_HIGH: float = 92.0

var friends: Array[StageDot] = []
var foes: Array[StageDot] = []
var victory: bool = true
var done: bool = false
var _land: String
var _stage := Control.new()
var _result := VBoxContainer.new()
var _hint: Label
var _t: float = 0.0
var _after: float = 0.0
var _next: Dictionary = {}
var _puffs: Array[Dictionary] = []
var _loot: Array[Texture2D] = []
var _sounds := SceneSounds.new()
var _rng := RandomNumberGenerator.new()  # 연출 전용


## look: {land 배경, friends 전투 도트 이름들, foes 적 id들, group 무리 이름, title 결과 제목, loot LootGrid 칸들, lines 글}
func _init(look: Dictionary, p_victory: bool) -> void:
	name = "Scuffle"
	victory = p_victory
	_land = String(look.land) if PinPicture.LANDS.has(String(look.land)) else "west"
	add_theme_constant_override("separation", 6)
	_add_words(self, "", String(look.group), 15, Color(1.0, 0.82, 0.45))
	_stage.name = "ScuffleStage"
	_stage.custom_minimum_size = BOX
	_stage.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_stage.clip_contents = true
	_stage.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_stage.draw.connect(_paint)
	_stage.gui_input.connect(_touch)
	add_child(_stage)
	_hint = _add_words(self, "ScuffleHint", "누르면 바로 결과를 봅니다", 15, MoonTheme.INK3)
	_result.name = "ScuffleResult"
	_result.visible = false
	_result.add_theme_constant_override("separation", 8)
	add_child(_result)
	_add_words(_result, "InstantTitle", String(look.title), 24, Color(1.0, 0.88, 0.6) if victory else Color(1.0, 0.4, 0.4))
	var loot: Array[Dictionary] = []
	loot.assign(look.loot)
	for entry: Dictionary in loot:
		if int(entry.get("count", 0)) > 0:
			_loot.append(PixelArt.icon(LootGrid.icon_id(String(entry.id))))
	if not _loot.is_empty():
		var grid: HFlowContainer = LootGrid.build(loot)
		grid.alignment = FlowContainer.ALIGNMENT_CENTER
		_result.add_child(grid)
	var lines: PackedStringArray = look.lines
	_add_words(_result, "InstantLines", "\n".join(lines), 15, MoonTheme.INK)
	var ok := Button.new()
	ok.name = "InstantOk"
	ok.text = "확인"
	ok.focus_mode = Control.FOCUS_NONE
	ok.custom_minimum_size = Vector2(180, 36)
	ok.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	NightMapArt.set_font(ok, 15)
	ok.pressed.connect(func() -> void: closed.emit())
	_result.add_child(ok)
	add_child(_sounds)
	_line_up(look.friends, look.foes)


func _add_words(to: Control, node_name: String, text: String, size_px: int, color: Color) -> Label:
	var l := Label.new()
	if node_name != "":
		l.name = node_name
	l.text = text
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = BOX.x
	NightMapArt.set_font(l, size_px)
	l.add_theme_color_override("font_color", color)
	to.add_child(l)
	return l


func _line_up(heroes: Array, enemies: Array) -> void:
	for i in heroes.size():
		friends.append(StageDot.friend(String(heroes[i]), _spot(i, heroes.size(), -1.0)))
	for i in enemies.size():
		foes.append(StageDot.foe(String(enemies[i]), _spot(i, enemies.size(), 1.0)))
	for dot: StageDot in friends + foes:
		dot.play("walk")
		_next[dot] = RUN_IN + _rng.randf_range(0.0, 0.35)


## 맞붙는 자리: 가운데에서 바깥으로, 앞뒤로 엇갈려
func _spot(i: int, count: int, side: float) -> Vector2:
	var gap: float = minf(54.0, 190.0 / maxi(count, 1))
	return Vector2(BOX.x / 2.0 + side * (34.0 + i * gap), FLOOR + [0.0, 16.0, -10.0][i % 3])


func _end() -> float:
	return RUN_IN + BRAWL + FALL_GAP * foes.size() + REST


func _process(delta: float) -> void:
	delta = minf(delta, 0.05)
	_t += delta
	for dot: StageDot in friends + foes:
		if dot.tick(delta):
			_land_hit(dot)
		elif not done and _t >= RUN_IN:
			_brawl(dot)
	for puff: Dictionary in _puffs:
		puff.t += delta
	_puffs = _puffs.filter(func(p: Dictionary) -> bool: return float(p.t) < 0.42)
	if done:
		_after += delta
	elif _t >= _end():
		finish()
	_stage.queue_redraw()


func _brawl(dot: StageDot) -> void:
	var loser: bool = foes.has(dot) == victory
	var side: Array[StageDot] = foes if foes.has(dot) else friends
	if loser and _t >= RUN_IN + BRAWL + FALL_GAP * side.find(dot):
		if dot.who != null and dot.who.act != "down":
			dot.play("down")
			_puff(dot.at, 3)
			_sounds.ring("hit_blunt", -6.0)
		return
	if dot.who != null and dot.who.act == "walk":
		dot.play("idle")
	if _t < RUN_IN + BRAWL and _t >= float(_next[dot]):
		_next[dot] = _t + _rng.randf_range(0.62, 0.9)
		dot.swing()


func _land_hit(dot: StageDot) -> void:
	var others: Array[StageDot] = friends if foes.has(dot) else foes
	if others.is_empty() or done:
		return
	var hit: StageDot = others[_rng.randi_range(0, mini(others.size(), 2) - 1)]
	hit.hurt()
	_puff(hit.at - Vector2(0, 34), 1, true)
	_puff(hit.at, 1)
	_sounds.ring("hit_slash" if friends.has(dot) else "hit_blunt", -8.0)


func _puff(at: Vector2, count: int, star: bool = false) -> void:
	for i in count:
		_puffs.append({"at": at + Vector2(_rng.randf_range(-22, 22), _rng.randf_range(-8, 4)), "t": -0.04 * i, "star": star})


## 적이 다 쓰러진 모습으로 넘기고 결과를 보임
func finish() -> void:
	if done:
		return
	done = true
	for dot: StageDot in friends + foes:
		dot.push = 0.0
		if foes.has(dot) == victory:
			dot.play("down")
			if dot.who != null:
				dot.who.t = maxf(dot.who.t, 0.9)
		else:
			dot.play("idle")
	_hint.visible = false
	_result.visible = true
	if not _loot.is_empty():
		_sounds.ring("coin", -4.0)
	grew.emit()
	var i: int = 0
	for cell in _result.find_children("Loot_*", "", true, false):
		var box := cell as Control
		box.pivot_offset = box.custom_minimum_size / 2.0
		box.scale = Vector2.ZERO
		var pop: Tween = box.create_tween()
		pop.tween_property(box, "scale", Vector2.ONE, 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).set_delay(HOP * 0.5 + 0.07 * i)
		i += 1


func _step() -> void:
	if done:
		closed.emit()
	else:
		finish()


func _touch(event: InputEvent) -> void:
	var mouse := event as InputEventMouseButton
	if mouse != null and mouse.pressed and mouse.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		_step()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_accept") and not event.is_echo() and is_visible_in_tree():
		get_viewport().set_input_as_handled()
		_step()


# ── 그리기 ────────────────────────────────────────────

func _paint() -> void:
	PinPicture.backdrop(_stage, _land, BOX)
	var all: Array[StageDot] = friends + foes
	all.sort_custom(func(a: StageDot, b: StageDot) -> bool: return a.at.y < b.at.y)
	var run: float = clampf(_t / RUN_IN, 0.0, 1.0)
	for dot: StageDot in all:
		var home: Vector2 = dot.at
		var side: float = 1.0 if foes.has(dot) else -1.0
		dot.at.x += side * (1.0 - run * run) * BOX.x * 0.55
		if dot.who != null and dot.who.act == "attack":  # 한 발 내디딤
			dot.at.x -= side * 14.0 * sin(clampf(dot.who.t / 0.6, 0.0, 1.0) * PI)
		dot.paint(_stage, 1.0, Color(0.9, 0.9, 1.0))
		dot.at = home
	_paint_puffs()
	if done:
		_paint_loot()
	_stage.draw_rect(Rect2(Vector2.ZERO, BOX), Color("4a4468"), false, 2.0)


func _paint_puffs() -> void:
	var smoke: Texture2D = DarkHud.tex("fx/puff_fly")
	for puff: Dictionary in _puffs:
		var t: float = float(puff.t)
		if t < 0.0:
			continue
		var at: Vector2 = puff.at
		if bool(puff.star):  # 맞은 자리의 번쩍임: 네 갈래
			var long: float = roundf(lerpf(20.0, 4.0, t / 0.42))
			var gold := Color(1.0, 0.93, 0.6, 1.0 - t / 0.42)
			_stage.draw_rect(Rect2(at.round() - Vector2(long, 2), Vector2(long * 2.0, 4)), gold)
			_stage.draw_rect(Rect2(at.round() - Vector2(2, long), Vector2(4, long * 2.0)), gold)
		elif smoke != null:
			var frame: int = mini(int(t / 0.07), 5)
			_stage.draw_texture_rect_region(smoke, Rect2((at - Vector2(28, 40 + t * 40.0)).round(), Vector2(56, 56)), Rect2(frame * 28, 0, 28, 28), Color(1, 1, 1, 0.75))


## 얻은 것이 쓰러진 적에게서 튀어 올랐다가 바닥에 떨어짐
func _paint_loot() -> void:
	for i in _loot.size():
		var u: float = clampf((_after - 0.05 * i) / HOP, 0.0, 1.0)
		if u <= 0.0 or _loot[i] == null:
			continue
		var from: Vector2 = foes[i % foes.size()].at if not foes.is_empty() else BOX / 2.0
		var to := Vector2(BOX.x / 2.0 + (i - (_loot.size() - 1) / 2.0) * 44.0, FLOOR + 14.0)
		var at: Vector2 = from.lerp(to, u) - Vector2(0, sin(u * PI) * HOP_HIGH)
		var tall: Vector2 = Vector2(32, 32)
		StoryArt.glow(_stage, at - Vector2(0, 16), 30.0, Color("ffd24a"), 0.5)
		_stage.draw_texture_rect(_loot[i], Rect2((at - Vector2(16, 32)).round(), tall), false)
