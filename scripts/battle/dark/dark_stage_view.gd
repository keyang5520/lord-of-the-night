class_name DarkStageView
extends Control
## 새 전투의 무대 (C-203 2-13 · C-215): 배경 두 장 (밤 · 불빛) + 인물 그림 (영주 · 이름 있는 동료, DarkActor C-225 · 적, DarkFoeActor C-229) · 유닛 동그라미 (그림 없는 동료) + 불 · 횃불 · 표시 · 연출. 화면 전체를 덮고 HUD는 이 위에 뜸.
## 웹으로 치면 화면 전체 <canvas>. 규칙은 DarkBattleLogic, 조준 · 커서 상태는 scene (DarkBattleScene)에서 읽기만 함.
## 좌표 셋: 무대 (로직 900 × 500) → 배경 도트 (576 × 324, 무대 1 = 도트 K) → 화면 (도트 1 = scale 픽셀)

const BG_SIZE := Vector2(576, 324)
## 무대 왼쪽 위가 배경 그림의 어디인가 · 무대 1칸 = 배경 도트 몇 개
const BG_AT := Vector2(54, 16)
const K: float = 0.52

const RED := Color("ff5a6c")
const EYE := Color("ff3b52")
const GOLD := Color("ffd76b")
const HP_ALLY := Color("7bd08a")
const HP_FOE := Color("e0384c")

## 인물 그림: 도트 1 = 배경 도트의 절반 (기본 창에서 1픽셀) · 발이 유닛 자리에서 아래로 몇 배경 도트인가 (전에 있던 동그라미의 아래 끝쯤)
const HERO_DOT: float = 0.5
const HERO_FOOT: float = 8.0
## 편 표시: 동료 = 파란 둥근 판, 적 = 붉은 마름모 판 (모양도 다름) + 몸 둘레 한 줄. 은색 · 금색 · 붉은 고리는 그 바깥
const SIDE_ALLY := Color("6fb4ff")
const SIDE_FOE := Color("ff4d5e")
const HERO_OF: Dictionary = {"h_bram": "bram", "h_brann": "bran", "h_sera": "sera", "h_kas": "kas", "h_elin": "elin"}
## 어둠 속 · 불빛 안의 인물 색
const TINT_DARK := Color(0.72, 0.75, 0.92)
const TINT_LIT := Color(1.0, 0.97, 0.88)

## 같은 편끼리 겹치면 비켜 그리기 (C-229): 그림 폭의 이만큼은 떨어짐 · 앞뒤로는 이만큼 (무대 좌표) · 한 유닛이 비켜 서는 한도 (옆 · 앞뒤)
const ASIDE_WIDE: float = 1.0
const ASIDE_DEEP: float = 48.0
## 앞뒤로 줄지어 섰을 때 옆으로 비키는 몫 (임시)
const ASIDE_SIDE: float = 0.7
const ASIDE_MOST := Vector2(84.0, 36.0)
## 맞붙은 적과 아군은 가로로만 이만큼 벌림 (같은 편 간격의 비율)
const ASIDE_FOE: float = 1.1

var scene: DarkBattleScene
## 이번 그림에서 이미 놓은 HP 바 (겹치면 위로 비킴)
var _bars: Array[Rect2] = []
## 동료 → 인물 그림 (없으면 null = 동그라미) · 영주 · 영주가 마지막으로 낚아챈 자리 옆 (규칙의 영주 자리와 짝)
var _actors: Dictionary = {}
var _lord := DarkActor.new("mirabel")
var _lord_spot: Vector2 = Vector2.ZERO
var _lord_for: Vector2 = Vector2.INF
var _lord_flash: float = 0.0
## 왼쪽에서 뛰어 들어오는 동안 떨어진 거리 (시작 전투)
var _lord_far: float = 0.0
## 걸어 다니는 영주가 멈춰 선 지 지난 초
var _lord_still: float = 1.0
## 「한 획」의 끝에 잠깐 나타난 자리 (어둠 속일 때만, 할퀴는 동작이 끝나면 없음)
var _lord_dash: Vector2 = Vector2.INF
## 스킬 이펙트 (C-227)
var fx := DarkSkillFx.new(self)
## 적의 고유 기술 연출
var arts: FoeArtView
## 커서가 가리킨 유닛 (이름 · HP 바를 보여 줌)
var _pointed: DarkUnit = null
## 커서가 가리킨 적의 그림: 맨 앞에 밝게, 겹친 둘레는 한 겹 어둡게 (난전에서 표적이 안 묻히게)
var _front: DarkActor = null
const FRONT_NEAR := Vector2(80.0, 60.0)
var _back: ColorRect
var ground_mat: ShaderMaterial


func _ready() -> void:
	_back = ColorRect.new()
	_back.name = "Backdrop"
	_back.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_back.show_behind_parent = true
	ground_mat = ShaderMaterial.new()
	ground_mat.shader = load("res://scripts/battle/dark/dark_backdrop.gdshader")
	var stage: DarkStageData = battle_logic().stage
	var art: String = stage.backdrop if stage != null else "camp"  # docs/data/stages.csv backdrop
	ground_mat.set_shader_parameter("night_tex", DarkHud.tex("bg/%s_night" % art))
	ground_mat.set_shader_parameter("lit_tex", DarkHud.tex("bg/%s_lit" % art))
	_back.material = ground_mat
	add_child(_back)
	add_child(fx.sfx)
	arts = FoeArtView.new(self)
	arts.listen(battle_logic())


func battle_logic() -> DarkBattleLogic:
	return scene.battle


## 배경 도트 하나의 화면 크기
func dot() -> float:
	return minf(size.x / BG_SIZE.x, size.y / BG_SIZE.y)


func _origin() -> Vector2:
	return ((size - BG_SIZE * dot()) / 2.0).round() + fx.shake_offset()


## 무대 좌표 → 이 컨트롤 안 좌표
func to_view(p: Vector2) -> Vector2:
	return _origin() + (BG_AT + p * K) * dot()


func to_stage(p: Vector2) -> Vector2:
	return ((p - _origin()) / dot() - BG_AT) / K


static func _bg(p: Vector2) -> Vector2:
	return BG_AT + p * K


## 배경 그림의 도트 자리 → 화면 · 무대 자리 → 배경 그림의 도트 자리 (보스전의 분위기 BossAir)
func art_at(p: Vector2) -> Vector2:
	return _origin() + p * dot()


func art_of(p: Vector2) -> Vector2:
	return _bg(p)


## 지금 빛 · 어둠을 배경 셰이더에 넘김 (장면이 매 프레임 부름)
func refresh() -> void:
	var logic: DarkBattleLogic = battle_logic()
	if ground_mat == null or logic == null:
		return
	var lights: PackedVector4Array = []
	for light in logic.lights():
		var at: Vector2 = _bg(light.pos)
		var holy: bool = int(light.kind) == DarkTypes.Light.HOLY or int(light.kind) == DarkTypes.Light.GATE or (scene.opening != null and int(light.kind) == DarkTypes.Light.FORGE)
		lights.append(Vector4(at.x, at.y, float(light.radius) * K, 1.0 if holy else 0.0))
	ground_mat.set_shader_parameter("view_size", size)
	ground_mat.set_shader_parameter("origin", _origin())
	ground_mat.set_shader_parameter("px", dot())
	ground_mat.set_shader_parameter("light_count", mini(lights.size(), 32))
	lights.resize(32)
	ground_mat.set_shader_parameter("lights", lights)
	_send_zones("darks", "dark_count", logic.dark_zones, 24)
	_send_zones("eclipses", "eclipse_count", logic.eclipse_zones, 8)
	ground_mat.set_shader_parameter("moon", logic.moon and logic.vow_blind <= 0.0)  # 빛이 모두 멈춘 동안은 달빛도
	var clouds: PackedVector2Array = []
	for cloud in logic.clouds:
		clouds.append(Vector2(BG_AT.x + float(cloud.x) * K, float(cloud.w) * K))
	ground_mat.set_shader_parameter("cloud_count", mini(clouds.size(), 8))
	clouds.resize(8)
	ground_mat.set_shader_parameter("clouds", clouds)
	var beams: PackedVector4Array = []
	for unit in logic.stage_units:
		if logic.beam_on(unit):
			var from: Vector2 = _bg(unit.pos)
			beams.append(Vector4(from.x, from.y, unit.beam_angle, deg_to_rad(logic.dark.search_angle) / 2.0))
	ground_mat.set_shader_parameter("beam_count", mini(beams.size(), 4))
	beams.resize(4)
	ground_mat.set_shader_parameter("beams", beams)
	ground_mat.set_shader_parameter("beam_length", logic.dark.search_length * K)
	ground_mat.set_shader_parameter("left_dark", BG_AT.x + logic.left_dark * K if logic.left_dark > 0.0 else -1.0)
	var cover: float = logic.dawn_cover()
	var from_left: bool = logic.stage.dawn_side == "left"
	ground_mat.set_shader_parameter("dawn_left", from_left)
	ground_mat.set_shader_parameter("dawn_edge", BG_AT.x + (cover if from_left else logic.dark.stage_width - cover) * K if cover > 0.0 else -1.0)
	ground_mat.set_shader_parameter("aiming", scene.is_aiming())
	queue_redraw()


# ── 인물 그림 (C-225) ─────────────────────────────────

## 이 유닛의 그림 (이름 있는 동료 · 적). 그림이 없으면 null (동그라미)
func actor(unit: DarkUnit) -> DarkActor:
	if scene.opening != null:  # 시작 전투 (C-226): 기사 · 적 (그림이 없으면 실루엣)
		if not _actors.has(unit):
			_actors[unit] = scene.opening.make_actor(unit)
		return _actors[unit]
	if not unit.is_ally():  # 적 (C-229)
		if not _actors.has(unit):
			_actors[unit] = DarkFoeActor.of(unit)
		return _actors[unit]
	if not _actors.has(unit):
		var id: String = String(HERO_OF.get(scene.ally_named(unit), ""))
		var made: DarkActor = DarkActor.new(id) if id != "" else null
		if made == null and id == "":
			made = DarkFoeActor.guest(unit)
		_actors[unit] = made if made != null and made.tex != null else null
	return _actors[unit]


## 동작을 dt초만큼 흘림 (장면이 매 프레임 부름. 일시정지면 0)
func advance(dt: float) -> void:
	var logic: DarkBattleLogic = battle_logic()
	_step_aside(logic, dt)
	for unit in logic.stage_units:
		var who: DarkActor = actor(unit)
		if who != null:
			who.follow(unit, logic, dt)
	_lord_flash = maxf(_lord_flash - dt, 0.0)
	_lord.t += dt
	if logic.lord_walks or (logic.gimmick != null and logic.gimmick.shows_lord()):
		_walk_lord(logic, dt)
	var lord: BattleUnit = logic.get_lord()
	if lord != null and lord.hp <= 0:
		_lord.play("down")
	elif not _lord.act in ["idle", "walk"] and _lord.done():
		_lord.play("idle")
		_lord_dash = Vector2.INF
	fx.advance(dt)
	arts.advance(dt)


## 걸어 다니는 영주 (5인 테스트 전투): 보이는 자리가 규칙의 자리를 부드럽게 따라감. 낚아챈 자리에 서 있는 동안은 적 옆 그대로
func _walk_lord(logic: DarkBattleLogic, dt: float) -> void:
	var place: Vector2 = logic.lord_place()
	if _lord_for == Vector2.INF or (not logic.lord_walks and _lord_spot.distance_to(place) > 60.0):  # 멀면 그림자에서 그 자리로 (등을 누름)
		_lord_spot = place
		_lord_still = 1.0
	_lord_still += dt
	if _lord_for != Vector2.INF and _lord_for != place:
		_lord_still = 0.0
	if _lord_still < 0.2 and _lord_for != Vector2.INF:  # 규칙은 0.1초마다 움직이므로 그 사이를 이어 걸음
		var before: float = _lord_spot.x
		_lord_spot = _lord_spot.move_toward(place, logic.dark.lord_walk_speed * 1.5 * dt)
		if _lord.act == "idle":
			_lord.play("walk")
		if _lord.act == "walk":
			_lord.look((_lord_spot.x - before) * 10.0)
	elif _lord.act == "walk":  # 다 돌아옴: 적 쪽 (오른쪽)을 봄
		_lord.play("idle")
		_lord.look(2.0)
	_lord_for = place


## 같은 편 그림이 겹치면 옆 · 앞뒤로 조금씩 비켜 세움 (보이는 자리만. 사거리 · 공격 · 밀어내기는 규칙의 자리 그대로).
## 지난 자리에서 이어서 풀기 때문에 좌우가 휙휙 바뀌지 않음. 포탑은 안 움직임, 강한 몹은 덜 비킴
func _step_aside(logic: DarkBattleLogic, dt: float) -> void:
	if dt <= 0.0:
		return
	var list: Array[DarkUnit] = []
	for unit in logic.stage_units:
		if unit.on_stage() and actor(unit) != null:
			list.append(unit)
	var want: Dictionary = {}
	for unit in list:
		want[unit] = actor(unit).aside * 0.9
	for turn in 6:
		for i in list.size():
			for k in range(i + 1, list.size()):
				var a: DarkUnit = list[i]
				var b: DarkUnit = list[k]
				var foes: bool = a.team != b.team
				var reach := Vector2(maxf((actor(a).wide + actor(b).wide) * 0.5 * ASIDE_WIDE * HERO_DOT / K, 1.0) * (ASIDE_FOE if foes else 1.0), ASIDE_DEEP)
				var gap: Vector2 = ((a.pos + want[a]) - (b.pos + want[b])) / reach
				var near: float = gap.length()
				if near >= 1.0:
					continue
				var way: Vector2 = gap / near if near > 0.05 else Vector2(-1.0, 0.3).normalized()
				if foes:  # 동료는 왼쪽, 적은 오른쪽으로
					way = Vector2((-1.0 if a.is_ally() else 1.0) if absf(gap.x) < 0.35 else signf(gap.x), 0.0)
				elif absf(way.x) < ASIDE_SIDE:  # 위아래로 줄지어 서면 앞사람 머리가 뒷사람 가슴을 덮음: 옆으로도 비킴
					way = Vector2(ASIDE_SIDE if gap.x >= 0.0 else -ASIDE_SIDE, way.y).normalized()
				var push: Vector2 = way * (1.0 - near) * reach * 0.5
				var share: float = _yields(b) / maxf(_yields(a) + _yields(b), 0.01)
				want[a] = ((want[a] as Vector2) + push * (1.0 - share) * 2.0).clamp(-ASIDE_MOST, ASIDE_MOST)
				want[b] = ((want[b] as Vector2) - push * share * 2.0).clamp(-ASIDE_MOST, ASIDE_MOST)
	for unit in list:
		actor(unit).aside = actor(unit).aside.lerp(want[unit], 1.0 - exp(-dt * 6.0))


## 비켜 주는 정도: 포탑 0 · 강한 몹 0.1 (큰 기술의 동그라미와 몸이 어긋나지 않게) · 나머지 1
func _yields(unit: DarkUnit) -> float:
	if unit.role == DarkTypes.Role.TURRET:
		return 0.0
	return 0.1 if unit.data.is_boss else 1.0


## 이 유닛이 화면에 서 있는 자리 (무대 좌표): 그림이 있으면 비켜 그린 자리
func seat(unit: DarkUnit) -> Vector2:
	var who: DarkActor = actor(unit)
	return who.shown if who != null and who.is_placed() else unit.pos


## 누가 누구를 침 (로직 hit 시그널): 때린 동료는 닿는 장으로, 맞은 영주는 움찔
func on_hit(attacker: BattleUnit, victim: BattleUnit, lord_hit: bool) -> void:
	if lord_hit:
		_lord.hurt()
		_lord_flash = 0.15
		if attacker is DarkUnit and actor(attacker as DarkUnit) != null:  # 영주를 친 적도 닿는 장으로 (C-229)
			actor(attacker as DarkUnit).strike(lord_at().x - (attacker as DarkUnit).pos.x)
	elif attacker is DarkUnit and victim is DarkUnit:
		var who: DarkActor = actor(attacker as DarkUnit)
		if who != null:
			who.strike((victim as DarkUnit).pos.x - (attacker as DarkUnit).pos.x)


## 낚아챔: 영주가 그 적 옆에 나타나 할큄 (어둠 속이면 곧 사라짐). 왼쪽이 먼저고, 누가 서 있거나 무대 끝이면 빈 쪽으로
func on_snatch(target: DarkUnit, lit: bool, killed: bool) -> void:
	_lord_dash = Vector2.INF
	var logic: DarkBattleLogic = battle_logic()
	var best: float = -1.0
	for side: Vector2 in [Vector2(-40, 0), Vector2(40, 0), Vector2(-34, 24), Vector2(34, 24)]:
		var at: Vector2 = seat(target) + side
		if at.x < 20.0 or at.x > logic.dark.stage_width - 20.0 or at.y > logic.dark.stage_height:
			continue
		var room: float = 36.0
		for unit in logic.stage_units:
			if unit != target and unit.on_stage():
				room = minf(room, seat(unit).distance_to(at))
		if room > best:
			best = room
			_lord_spot = at
	_lord_for = logic.lord_place()
	_lord.strike(seat(target).x - _lord_spot.x)
	fx.on_snatch(target, lit, killed, _lord_spot)


## 사냥 순서의 한 손: 앞의 자리에서 적을 뚫고 지나가 그 너머에 섬
func on_order_cut(target: DarkUnit, lit: bool, killed: bool) -> void:
	var logic: DarkBattleLogic = battle_logic()
	var from: Vector2 = lord_at()
	var way: Vector2 = seat(target) - from
	way = way.normalized() if way.length() > 30.0 else Vector2(1.0, -0.3).normalized()
	var beyond: Vector2 = logic.clamp_stage(seat(target) + way * 58.0)
	_lord_spot = beyond
	_lord_for = logic.lord_place()
	lord_dash(beyond, -1.0 if way.x < 0.0 else 1.0)
	fx.on_order_cut(target, from, beyond, lit, killed)


## 영주가 보이는 자리 (무대 좌표)
func lord_at() -> Vector2:
	if fx.form == "in" or fx.form == "off":
		return fx.form_spot()
	if _lord_dash != Vector2.INF and not _lord_visible(battle_logic()):
		return _lord_dash
	return (_lord_spot if _lord_for == battle_logic().lord_place() else scene.lord_mark()) - Vector2(_lord_far, 0.0)


## 뛰어 들어올 때 발놀림의 배율
const STRIDE: float = 1.5

## 시작 전투: 영주와 동료가 제자리에서 far만큼 왼쪽에 있고 뛰는 중 (0 = 다 옴). clock = 뛴 초. 규칙의 자리는 안 바뀜
func stride_in(far: float, clock: float) -> void:
	_lord_far = far
	var friends: Array[DarkActor] = [_lord]
	for unit in battle_logic().stage_units:
		var who: DarkActor = actor(unit) if unit.is_ally() else null
		if who != null:
			who.shown = unit.pos + who.aside - Vector2(far, 0.0)
			friends.append(who)
	for who in friends:
		who.face = 1
		who.play("walk" if far > 0.0 else "idle")
		who.t = clock * STRIDE


## 영주가 스킬을 씀 (C-227): 어둠 속이면 그동안만 어둑하게 보임
func lord_pose(pose: String) -> void:
	if _lord.act == "down":
		return
	_lord_dash = Vector2.INF
	_lord.play("idle")
	_lord.play(pose)


## 본모습이 풀린 자리에 지친 소녀가 남음
func lord_spent(at: Vector2) -> void:
	lord_pose("spent")
	if _lord.act == "spent":
		_lord_dash = at


func lord_face() -> int:
	return _lord.face


## 한 획의 끝에 나타나 할큄
func lord_dash(at: Vector2, toward_x: float) -> void:
	_lord_dash = at
	_lord.strike(toward_x * 10.0)
	fx.let_go()
	if fx.form != "":
		fx.set_form("hit")


## 그림자도 HP 바도 없는 영주의 잔상 (한 색)
func draw_ghost(p: Vector2, face: int, color: Color) -> void:
	var k: float = dot() * HERO_DOT
	draw_set_transform(foot_of(p), 0.0, Vector2(k * face, k))
	draw_texture_rect_region(_lord.tex, Rect2(-DarkActor.FOOT, DarkActor.CELL), Rect2(Vector2(5, 1 + DarkActor.WHITE_ROW) * DarkActor.CELL, DarkActor.CELL), color)
	draw_set_transform(Vector2.ZERO)


## 이펙트가 붙는 자리 (화면): 무대 자리의 발 · 유닛의 발 · 유닛의 머리 위 HP 바
func foot_at(p: Vector2) -> Vector2:
	return foot_of(p)


func unit_foot(unit: DarkUnit) -> Vector2:
	var who: DarkActor = actor(unit)
	return foot_of(who.shown if who != null else fx.seen_pos(unit))


func unit_top(unit: DarkUnit) -> Vector2:
	var who: DarkActor = actor(unit)
	if who != null:
		return foot_of(who.shown) - Vector2(0, who.tall * HERO_DOT * who.size + 5.0) * dot()
	var big: bool = not unit.is_ally() and (unit.role == DarkTypes.Role.BOSS or unit.data.is_boss)
	return to_view(fx.seen_pos(unit)) - Vector2(0, (12.0 if big else 9.0) + 6.0) * dot()


## 무대 자리 → 발이 놓일 화면 자리
func foot_of(p: Vector2) -> Vector2:
	return (to_view(p) + Vector2(0, HERO_FOOT * dot())).round()


func draw_actor(who: DarkActor, p: Vector2, tint: Color, white: bool) -> void:
	if _front != null and who != _front:
		var off: Vector2 = (p - _front.shown).abs()
		if off.x < FRONT_NEAR.x and off.y < FRONT_NEAR.y:
			tint = tint.darkened(0.35)
	var k: float = dot() * HERO_DOT
	var foot: Vector2 = foot_of(p)
	var shadow: Texture2D = DarkHud.tex("hero/shadow")
	draw_set_transform(foot, 0.0, Vector2(k, k))
	draw_texture(shadow, Vector2(-30, -9), Color(1, 1, 1, tint.a))
	draw_set_transform(foot, 0.0, Vector2(k * who.face, k) * who.size)
	if who.rim.a > 0.0:  # 편 색 테두리 한 줄
		for off: Vector2 in [Vector2(-1, 0), Vector2(1, 0), Vector2(0, -1), Vector2(0, 1)]:
			draw_texture_rect_region(who.tex, Rect2(off - who.foot, who.cell), who.source(true), Color(who.rim, who.rim.a * tint.a))
	if who.flat.a > 0.0:  # 실루엣 한 색 + 원래 그림을 옅게 (주름 · 무기가 비치게)
		draw_texture_rect_region(who.tex, Rect2(-who.foot, who.cell), who.source(true), who.flat * tint.lerp(Color(1, 1, 1, tint.a), 0.6))
		draw_texture_rect_region(who.tex, Rect2(-who.foot, who.cell), who.source(false), Color(who.flat * tint, tint.a * 0.4))
	else:
		draw_texture_rect_region(who.tex, Rect2(-who.foot, who.cell), who.source(false), tint)
	if white:  # 맞은 순간: 흰 실루엣을 반쯤 겹침
		draw_texture_rect_region(who.tex, Rect2(-who.foot, who.cell), who.source(true), Color(1, 1, 1, 0.6 * tint.a))
	draw_set_transform(Vector2.ZERO)


## 인물 발밑의 납작한 고리: r은 배경 도트
func foot_ring(p: Vector2, r: float, color: Color, width: float = 1.0, broken: bool = false) -> void:
	draw_set_transform(foot_of(p), 0.0, Vector2(1.0, 0.45))
	if broken:
		is_broken(Vector2.ZERO, r, color, width)
	else:
		draw_ring(Vector2.ZERO, r, color, width)
	draw_set_transform(Vector2.ZERO)


## 인물 가슴께 (화살이 나가고 꽂히는 자리). 동그라미 유닛이면 그 가운데
func chest(unit: DarkUnit, reach: float = 0.0) -> Vector2:
	var who: DarkActor = actor(unit)
	if who == null:
		return to_view(fx.seen_pos(unit))
	return foot_of(who.shown) + Vector2(reach * who.face, -who.tall * 0.476) * dot() * HERO_DOT


func _send_zones(key: String, count_key: String, zones: Array, most: int) -> void:
	var list: PackedVector3Array = []
	for zone: Dictionary in zones:
		var at: Vector2 = _bg(zone.pos)
		list.append(Vector3(at.x, at.y, float(zone.radius) * K))
	ground_mat.set_shader_parameter(count_key, mini(list.size(), most))
	list.resize(most)
	ground_mat.set_shader_parameter(key, list)


# ── 그리기 도구 (좌표는 화면 픽셀, 크기는 배경 도트 d) ──────────

## 그림을 도트 칸에 맞춰: at = 그림의 (hx, hy) 도트가 놓일 화면 자리
func _sprite(id: String, at: Vector2, hx: float, hy: float, src := Rect2()) -> void:
	var t: Texture2D = DarkHud.tex("ui/" + id)
	if t == null:
		return
	var d: float = dot()
	var from: Vector2 = _origin() + ((at - _origin()) / d).round() * d - Vector2(hx, hy) * d
	var part: Rect2 = src if src.has_area() else Rect2(Vector2.ZERO, t.get_size())
	draw_texture_rect_region(t, Rect2(from, part.size * d), part)


## 고리: r은 배경 도트
func draw_ring(at: Vector2, r: float, color: Color, width: float = 1.0) -> void:
	draw_arc(at, r * dot(), 0.0, TAU, 40, color, width * dot())


## 끊어진 고리 (조준 · 커서)
func is_broken(at: Vector2, r: float, color: Color, width: float = 1.5) -> void:
	for i in 4:
		draw_arc(at, r * dot(), PI / 4.0 + i * PI / 2.0 - 0.42, PI / 4.0 + i * PI / 2.0 + 0.42, 8, color, width * dot())


func say(at: Vector2, line: String, color: Color, kind: String = "s") -> void:
	DarkHud.text_px(self, at - Vector2(0, DarkHud.font_size(kind) * 0.6), line, color, kind, 0)


func _draw() -> void:
	var logic: DarkBattleLogic = battle_logic()
	if logic == null:
		return
	var d: float = dot()
	_draw_ground(logic, d)
	fx.draw_under()
	if scene.rescue != null:
		scene.rescue.draw_on_stage(self)
	if scene.gimmick_view != null:
		scene.gimmick_view.draw_under(self)
	var aim: SkillData = scene.aim
	var hover: DarkUnit = scene.enemy_at(scene.mouse_stage) if scene.mouse_on and not scene.over else null
	_pointed = _find_pointed(hover)
	_front = actor(hover) if hover != null else null
	var first_mark: DarkUnit = scene.first_target()
	var units: Array[DarkUnit] = logic.stage_units.filter(func(u: DarkUnit) -> bool: return not u.escaped and u.entered)
	units.sort_custom(func(a: DarkUnit, b: DarkUnit) -> bool: return seat(a).y < seat(b).y)
	var lord_y: float = lord_at().y
	var lord_drawn: bool = false
	var lord_front: bool = logic.lord_walks or (logic.gimmick != null and logic.gimmick.shows_lord())
	for unit in units:  # 쓰러진 적 (C-229): 서 있는 유닛 아래에
		if unit.hp <= 0 and not unit.scenery and actor(unit) is DarkFoeActor:
			_draw_foe(unit, actor(unit), d)
	if fx.form != "in":
		for unit in units:
			if scene.opening == null and unit.hp > 0 and not unit.subdued and not unit.scenery:
				side_plate(seat(unit), _plate_r(unit), unit.is_ally())
		if scene.opening == null and _lord_visible(logic) and logic.get_lord() != null and logic.get_lord().hp > 0:
			side_plate(lord_at(), 13.0, true)
		for unit in units:
			if _common_cast(unit):
				_draw_cast(logic, unit, d)
		for unit in units:
			if unit.hp > 0 and not unit.subdued and not unit.is_ally() and actor(unit) != null:
				_draw_foe_ring(logic, unit, aim, hover)
	for unit in units:  # 뒤 (위)에서 앞 (아래)으로: 몸
		if not lord_drawn and not lord_front and seat(unit).y > lord_y:  # 걸어 다니는 영주는 맨 앞에 (난전에서 안 가려지게)
			_draw_lord(logic)
			lord_drawn = true
		if not unit.scenery:  # 거울은 장치 그림이 대신
			_draw_unit(logic, unit, d)
	if not lord_drawn:
		_draw_lord(logic)
	if _front != null and hover.hp > 0 and not hover.scenery:
		_draw_unit(logic, hover, d)
	if scene.opening != null:
		scene.opening.draw_bearer(self)
	fx.draw_over()
	fx.draw_change()
	if fx.form == "in":  # 변신하는 동안은 고리 · HP 바 · 이름 없이
		return
	for unit in units:
		if _common_cast(unit):
			_draw_cast_edge(unit, 0.6)
	_bars.clear()
	var urgent: bool = _urgent(logic)
	for loud: bool in [true, false]:  # 중요한 유닛의 HP 바가 먼저 제자리를 차지함
		for unit in units:  # 고리 · HP 바는 몸을 다 그린 뒤에 (큰 인물 그림에 안 가리게)
			if unit.hp > 0 and not (unit.subdued and actor(unit) is DarkFoeActor) and _bar_loud(logic, unit, hover) == loud:
				_draw_marks(logic, unit, aim, hover, unit == first_mark, d, loud, urgent)
	for unit in units:  # 큰 기술을 모으는 강한 몹: HP 바들보다 위에 (닿을 자리는 바닥에, _draw_cast)
		if _common_cast(unit):
			say(unit_top(unit) - Vector2(0, 10.0 * d), "큰 기술!", EYE, "m")
	if _lord_visible(logic) and fx.form == "" and scene.opening == null:
		_draw_lord_marks(d)
	var tags: Array[Rect2] = []
	if _lord_visible(logic) and fx.form == "" and scene.opening == null and not _lord_tag_hidden():  # 「영주」 글자도 비킴
		tags.append(Rect2(foot_of(lord_at()) + Vector2(-16.0, 7.0 * d - 9.0), Vector2(32.0, 17.0)))
	var numbered: Array[DarkUnit] = scene.order_picks if not scene.order_picks.is_empty() else logic.order_queue
	for marked in numbered:  # 사냥 순서의 번호와 배율도
		tags.append(Rect2(unit_top(marked) - Vector2(9.0, 22.0) * d, Vector2(40.0, 18.0) * d))
	for unit in units:  # 이름은 모두 그린 뒤에 (옆 유닛의 HP 바에 안 가리게)
		if unit.hp > 0 and not (unit.subdued and actor(unit) is DarkFoeActor) and _name_shown(unit):
			var big: bool = not unit.is_ally() and (unit.role == DarkTypes.Role.BOSS or unit.data.is_boss)
			var who: DarkActor = actor(unit)
			var under: Vector2 = foot_of(who.shown) + Vector2(0, 7.0 * d) if who != null else to_view(fx.seen_pos(unit)) + Vector2(0, (19.0 if big else 16.0) * d)
			var tag := Rect2(under - Vector2(DarkHud.text_width(unit.get_display_name()) * DarkHud.U / 2.0, 9.0), Vector2(DarkHud.text_width(unit.get_display_name()) * DarkHud.U, 17.0))
			var act2: bool = _in_act2()
			if act2 and not _strong(unit) and unit != _pointed and scene.hover_ally != unit and tags.any(func(t: Rect2) -> bool: return t.intersects(tag)):  # 겹치면 가리킨 것과 강한 적만
				continue
			for turn in 4:  # 먼저 쓴 이름과 겹치면 한 줄 아래로
				for other in tags:
					if other.intersects(tag):
						under.y += other.end.y - tag.position.y + 1.0
						tag.position.y = other.end.y + 1.0
			tags.append(tag)
			if act2:  # 어두운 바닥에서도 읽히게 옅은 바탕
				draw_rect(tag.grow_individual(4.0, 0.0, 4.0, 1.0), Color(DarkHud.DARK, 0.6))
			say(under, unit.get_display_name(), Color("cfe2f8") if unit.is_ally() else (Color("ffdcc0") if logic.is_lit(unit.pos) else Color("f0d4dc" if act2 else "c0a8b0")))
	_draw_menace(logic, d)
	if scene.gimmick_view != null and not scene.over:
		scene.gimmick_view.draw_over(self)
	_draw_guide_line(d)
	_draw_stroke(logic, aim, d)
	_draw_wall_aim(logic, aim, d)
	_draw_throw(logic, d)
	_draw_order(logic, d)
	_draw_string(logic, d)
	if hover != null and not scene.is_aiming() and hover != first_mark and logic.order_queue.is_empty():
		_draw_lit_warning(hover, d)
	var lure: DarkUnit = scene.lit_hover()
	if lure != null:  # 불빛 속의 적에 올리면: 나를 볼 적 모두의 머리 위에 눈
		for seen in logic.eyes_on(lure):
			_sprite("eye_watch", unit_top(seen) - Vector2(0, (9.0 + sin(Time.get_ticks_msec() / 140.0)) * d), 10, 12)
	if not scene.over and not scene.is_ally_aim():  # 커서 자리: 붉은 눈, 불빛 속의 적이면 불꽃을 쥔 손
		if lure != null:
			_sprite("hand_lit", to_view(logic.eye), 14, 22)
		else:
			_sprite("eyes", to_view(logic.eye) - Vector2(0, 12.0 * d), 13, 5)
	_draw_fx(d)  # 숫자 · 글은 맨 앞


## 발밑의 편 판: 동료는 둥글게, 적은 마름모로
func side_plate(p: Vector2, r: float, ally: bool) -> void:
	var tint: Color = SIDE_ALLY if ally else SIDE_FOE
	draw_set_transform(foot_of(p), 0.0, Vector2(1.0, 0.45))
	if ally:
		draw_circle(Vector2.ZERO, r * dot(), Color(tint, 0.34))
		draw_ring(Vector2.ZERO, r, Color(DarkHud.DARK, 0.7), 3.5)
		draw_ring(Vector2.ZERO, r, tint, 1.6)
	else:
		var w: float = r * 1.3 * dot()
		var points: PackedVector2Array = [Vector2(-w, 0), Vector2(0, -w), Vector2(w, 0), Vector2(0, w)]
		draw_colored_polygon(points, Color(tint, 0.34))
		points.append(points[0])
		draw_polyline(points, Color(DarkHud.DARK, 0.7), 4.0 * dot())
		draw_polyline(points, tint, 1.8 * dot())
	draw_set_transform(Vector2.ZERO)


func _plate_r(unit: DarkUnit) -> float:
	var who: DarkActor = actor(unit)
	return clampf(who.wide * HERO_DOT * 0.5, 12.5, 24.0) if who != null else 13.0


## 큰 기술이 닿는 거리 (무대 좌표): 로직 (_boss_strike)이 재는 값을 그대로 읽음
func cast_reach(unit: DarkUnit) -> float:
	return unit.attack_range + battle_logic().dark.boss_cast_reach


## 공통 큰 기술을 모으는 중인가 (고유 기술이면 FoeArtView의 예고만 보임)
func _common_cast(unit: DarkUnit) -> bool:
	return unit.hp > 0 and unit.wind_left > 0.0 and unit.on_stage() and not arts.casting(unit)


## 큰 기술 예고: 닿을 자리를 바닥에 붉게, 터질 때가 되면 안쪽이 다 참. 안에 선 우리 편은 굵은 붉은 고리
func _draw_cast(logic: DarkBattleLogic, unit: DarkUnit, d: float) -> void:
	var at: Vector2 = to_view(unit.pos)
	var reach: float = cast_reach(unit)
	var total: float = logic.dark.boss_cast_seconds if unit.data.is_boss else logic.dark.boss_cast_seconds_small
	var near: float = 1.0 - clampf(unit.wind_left / maxf(total, 0.1), 0.0, 1.0)
	draw_circle(at, reach * K * d, Color(EYE, 0.13))
	draw_circle(at, reach * K * d * near, Color(EYE, 0.17))
	_draw_cast_edge(unit, 1.0)
	for other in logic.stage_units:
		if other.is_ally() and other.on_stage() and other.pos.distance_to(unit.pos) <= reach:
			foot_ring(seat(other), 19.0, EYE, 2.5, true)
	if _lord_visible(logic) and logic.lord_place().distance_to(unit.pos) <= reach:
		foot_ring(lord_at(), 19.0, EYE, 2.5, true)


## 큰 기술의 테: 바닥에 한 번, 몰려 선 몸에 묻히지 않게 몸 위에 옅게 한 번 더
func _draw_cast_edge(unit: DarkUnit, alpha: float) -> void:
	var at: Vector2 = to_view(unit.pos)
	var r: float = cast_reach(unit) * K
	draw_ring(at, r, Color(DarkHud.DARK, 0.7 * alpha), 4.5)
	draw_ring(at, r, Color(EYE, alpha), 2.5)
	draw_ring(at, r, Color(1.0, 0.86, 0.8, alpha), 0.8)


## 지금 답해야 할 일이 있나 (큰 기술 · 노림): 그동안 덜 중요한 HP 바는 옅게
func _urgent(logic: DarkBattleLogic) -> bool:
	return (logic.menace != null and logic.menace.by != null) or logic.stage_units.any(func(u: DarkUnit) -> bool: return u.wind_left > 0.0 and u.on_stage())


## 떠오르는 글의 자리 (무대 좌표): 머리 위 HP 바보다 위
func over_head(unit: DarkUnit, up: float = 0.0) -> Vector2:
	return to_stage(unit_top(unit) - Vector2(0, 8.0 * dot())) - Vector2(0, up)


func over_lord(up: float = 0.0) -> Vector2:
	return to_stage(foot_of(lord_at()) - Vector2(0, DarkActor.TALL * HERO_DOT + 12.0) * dot()) - Vector2(0, up)


## 떠오르는 글이 지금 차지한 네모 (화면)
func float_box(one: Dictionary) -> Rect2:
	var kind: String = one.size
	var box := Vector2(DarkHud.text_width(String(one.text), kind) * DarkHud.U, DarkHud.font_size(kind) * 1.15)
	return Rect2(_float_at(one) - box / 2.0, box)


func _float_at(one: Dictionary) -> Vector2:
	return to_view(one.pos) - Vector2(0, (1.0 - float(one.life) / float(one.total)) * 10.0 * dot())


## 「큰 기술!」 · 고유 기술 이름의 네모 (화면): 숫자가 비켜 감
func cast_word(unit: DarkUnit) -> Rect2:
	if arts.casting(unit):
		return arts.word_box(unit)
	var box := Vector2(DarkHud.text_width("큰 기술!", "m") * DarkHud.U, DarkHud.font_size("m") * 1.2)
	return Rect2(unit_top(unit) - Vector2(box.x / 2.0, 10.0 * dot() + box.y / 2.0), box)


## 바닥: 모닥불 · 꽂힌 횃불 · 덫 · 거미줄
func _draw_ground(logic: DarkBattleLogic, d: float) -> void:
	var frame: int = int(Time.get_ticks_msec() / 140.0) % 3
	for i in logic.stage.web_spots.size():
		var web: Vector2 = to_view(logic.stage.web_spots[i])
		var r: float = logic.stage.web_radii[i] * K
		for ring: float in [0.35, 0.68, 1.0]:
			draw_ring(web, r * ring, Color(0.86, 0.88, 1.0, 0.32), 0.6)
		for spoke in 8:
			draw_line(web, web + Vector2.from_angle(spoke * PI / 4.0) * r * d, Color(0.86, 0.88, 1.0, 0.26), 0.6 * d)
	for trap in logic.traps:
		fx.draw_trap(trap)
	for fire in logic.fires:
		if scene.opening != null and scene.opening.runner.lamp_carried:  # 성문 등은 손에 들려 있음
			continue
		if bool(fire.off) and DarkGimmickView.owns_light(logic.gimmick):  # 빛이 장치뿐인 무대: 내내 꺼져 있을 모닥불은 안 그림
			continue
		var fp: Vector2 = to_view(fire.pos)
		_sprite("pit", fp, 17, 12)
		if bool(fire.off) or logic.vow_blind > 0.0:
			say(fp + Vector2(0, 16.0 * d), "꺼짐", DarkHud.SUB)
		else:
			_sprite("flame", fp + Vector2(0, 2.0 * d), 12, 26, Rect2(frame * 24, 0, 24, 30))
	for light in logic.temp_lights:  # 화염병 불길
		if int(light.kind) == DarkTypes.Light.FIRE:
			_sprite("flame", to_view(light.pos), 12, 26, Rect2(frame * 24, 0, 24, 30))
	for flare in logic.flares:  # 꽂힌 횃불 (날아오는 중이면 포물선)
		var to: Vector2 = to_view(flare.pos)
		if float(flare.delay) > 0.0:
			var t: float = 1.0 - float(flare.delay) / maxf(logic.dark.flare_delay, 0.01)
			_sprite("torch", to_view(flare.from).lerp(to, t) + Vector2(0, -sin(t * PI) * 32.0 * d), 4, 5)
			continue
		_sprite("torch", to, 4, 14)
		say(to + Vector2(0, 9.0 * d), "%d초" % ceili(float(flare.life)), Color("ffdcc0"))


## 「노림」: 노리는 적의 줄어드는 고리 + 맞을 동료까지의 줄 (횃불이면 커질 빛의 테)
func _draw_menace(logic: DarkBattleLogic, d: float) -> void:
	var menace: DarkMenace = logic.menace
	if menace == null or menace.by == null or scene.over:
		return
	var by: DarkUnit = menace.by
	var from: Vector2 = chest(by)
	var ratio: float = clampf(menace.left / maxf(menace.total, 0.1), 0.0, 1.0)
	var beat: float = 0.6 + 0.4 * sin(Time.get_ticks_msec() / (60.0 + 90.0 * ratio))
	if menace.at != null:
		var to: Vector2 = chest(menace.at)
		draw_line(from, to, Color(DarkHud.DARK, 0.75), 4.0 * d)
		draw_dashed_line(from, to, Color(EYE, beat), 2.0 * d, 7.0 * d)
		draw_line(from, from.lerp(to, 1.0 - ratio), Color(1.0, 0.9, 0.7), 2.0 * d)
		foot_ring(seat(menace.at), 17.0 + 8.0 * ratio, EYE, 3.0, true)
		var tip: Vector2 = unit_top(menace.at) - Vector2(0, (4.0 + 2.0 * beat) * d)  # 노려지는 동료: 머리 위의 붉은 화살촉
		for part: Array in [[9.0, DarkHud.DARK], [6.5, EYE]]:
			var s: float = float(part[0]) * d
			draw_colored_polygon(PackedVector2Array([tip + Vector2(-s, -s * 1.15), tip + Vector2(s, -s * 1.15), tip + Vector2(0, s * 0.25)]), part[1])
	elif menace.kind == DarkMenace.Kind.HYMN:  # 낫게 될 적마다 금빛 실
		for unit in logic.stage_units:
			if not unit.is_ally() and unit.on_stage() and unit != by:
				draw_dashed_line(from, chest(unit), Color(GOLD, beat), 1.5 * d, 6.0 * d)
				foot_ring(seat(unit), 16.0, Color(GOLD, 1.0 - ratio), 2.0)
	elif menace.kind == DarkMenace.Kind.DRAIN:  # 영주 판의 핏방울에서 망령에게로 끌려가는 피
		var row: Vector2 = fx.blood_row()
		draw_dashed_line(row, from, Color(EYE, beat * 0.8), 2.0 * d, 7.0 * d)
		for i in 5:
			var u: float = fposmod(1.0 - ratio + i * 0.2 + Time.get_ticks_msec() / 1400.0, 1.0)
			draw_circle(row.lerp(from, u), (3.0 - 1.5 * u) * d, Color("ff3b52"))
	else:
		is_broken(to_view(seat(by)), by.torch_radius * logic.dark.kindle_mult * K * (1.0 - 0.35 * ratio), Color(GOLD, beat), 2.0)
	var top: Vector2 = unit_top(by) - Vector2(0, 13.0 * d)
	draw_circle(top, 7.5 * d, DarkHud.DARK)
	draw_arc(top, 6.0 * d, -PI / 2.0, -PI / 2.0 + TAU * ratio, 32, EYE if menace.at != null else GOLD, 2.5 * d)
	say(top - Vector2(0, d), "!", Color.WHITE, "s")


## 영주가 드러나 있나: 드러남 (C-204) · 적이 영주에게 덤비는 중 · 쓰러짐
func _lord_visible(logic: DarkBattleLogic) -> bool:
	var lord: BattleUnit = logic.get_lord()
	return _lord_far > 0.0 or (logic.gimmick != null and logic.gimmick.shows_lord()) or logic.lord_stands or logic.lord_exposed > 0.0 or logic.lord_hunted() or (lord != null and lord.hp <= 0) \
			or logic.stage_units.any(func(u: DarkUnit) -> bool: return u.hunting and u.on_stage())


## 영주: 드러나 있으면 늘, 어둠 속에서 낚아챌 때는 할퀴는 동안만 어둑하게 나타났다 사라짐
func _draw_lord(battle_logic: DarkBattleLogic) -> void:
	if fx.form != "in":  # 변신 중이면 맨 위에 따로 (fx.draw_change)
		draw_lord()


func draw_lord() -> void:
	var logic: DarkBattleLogic = battle_logic()
	var at: Vector2 = lord_at()
	if not fx.girl_shows():
		fx.draw_form(at, _lord.face)
		return
	_lord.rim = Color(SIDE_ALLY, 0.8) if scene.opening == null else Color.TRANSPARENT
	if _lord_visible(logic):
		if scene.opening != null:
			scene.opening.draw_lord_glow(self, at)
		else:
			foot_ring(at, 15.0, RED if not logic.lord_stands or logic.lord_exposed > 0.0 else HP_ALLY, 1.5)
		draw_actor(_lord, at, TINT_LIT if logic.is_lit(at) or logic.lord_exposed > 0.0 else TINT_DARK, _lord_flash > 0.0)
	elif _lord.act in ["attack", "cast", "reveal", "spent"]:
		var times: Array = DarkActor.TIMES[_lord.act]
		var left: float = DarkActor.sum(times, times.size()) - _lord.t
		draw_actor(_lord, at, Color(TINT_DARK, clampf(left / 0.3, 0.0, 1.0)), false)
	fx.draw_form(at, _lord.face)


## 가리킨 적의 이름이 바로 곁이면 「영주」는 안 씀 (발밑 붉은 고리로 알아봄)
func _lord_tag_hidden() -> bool:
	return _in_act2() and _pointed != null and not _pointed.is_ally() and unit_foot(_pointed).distance_to(foot_of(lord_at())) < 90.0


func _in_act2() -> bool:
	return GameStore.now != null and GameStore.now.run != null and GameStore.now.run.in_act2()


func _draw_lord_marks(d: float) -> void:
	var foot: Vector2 = foot_of(lord_at())
	var logic: DarkBattleLogic = battle_logic()
	if not _lord_tag_hidden():
		say(foot + Vector2(0, 7.0 * d), "영주", HP_ALLY if logic.lord_stands and logic.lord_exposed <= 0.0 else RED)
	if logic.lord_stands:  # 무대에 서 있는 영주: 붉은 눈 대신 동료처럼 HP 바
		var top: Vector2 = foot + Vector2(-14.0, -DarkActor.TALL * HERO_DOT - 6.0) * d
		draw_rect(Rect2(top - Vector2(d, d), Vector2(30.0, 5.0) * d), DarkHud.DARK)
		draw_rect(Rect2(top, Vector2(28.0 * logic.get_lord().hp_ratio(), 3.0) * d), HP_ALLY)
		return
	_sprite("eyes", foot + Vector2(0, -(DarkActor.TALL * HERO_DOT + 6.0) * d), 13, 5)


## 어느 편인지 모양으로도 (색을 못 가려도 읽히게): 동료 = 파란 방패, 적 = 위로 솟은 붉은 뿔. 「또렷한 글자」면 더 크게
func _side_mark(at: Vector2, ally: bool, d: float) -> void:
	var s: float = d * (1.5 if GameTheme.contrast() else 1.0)
	var shape: Array[Vector2] = [Vector2(-3, -3), Vector2(3, -3), Vector2(3, 1), Vector2(0, 4), Vector2(-3, 1)]
	if not ally:
		shape = [Vector2(-3, -4), Vector2(-1, -1), Vector2(1, -1), Vector2(3, -4), Vector2(3, 2), Vector2(0, 4), Vector2(-3, 2)]
	for part: Array in [[1.45, DarkHud.DARK], [1.0, Color("9fd0ff") if ally else Color("ff5a6c")]]:
		var points: PackedVector2Array = []
		for p: Vector2 in shape:
			points.append(at + p * s * float(part[0]))
		draw_colored_polygon(points, part[1])


## 몸: 인물 그림 또는 동그라미 + 몸에 붙은 것 (활 · 횃불 · 상태 고리)
func _draw_unit(logic: DarkBattleLogic, unit: DarkUnit, d: float) -> void:
	var up: Vector2 = to_view(fx.seen_pos(unit))
	var ally: bool = unit.is_ally()
	var who: DarkActor = actor(unit)
	if who != null:
		who.rim = Color(SIDE_ALLY if ally else SIDE_FOE, 0.8) if scene.opening == null and unit.hp > 0 and not unit.subdued else Color.TRANSPARENT
	if who is DarkFoeActor and not ally:
		if unit.hp > 0:
			_draw_foe(unit, who, d)
		return
	if who != null:
		_draw_ally(unit, who, d)
		return
	if unit.hp <= 0:
		_sprite("unit_down", up, 9, 4)
		if ally and scene.can_pick(unit):
			draw_ring(up, 14.0, GOLD)
		return
	var lit: bool = logic.is_lit(unit.pos)
	var big: bool = not ally and (unit.role == DarkTypes.Role.BOSS or unit.data.is_boss)
	var r: float = 12.0 if big else 9.0
	var face: String = "white" if unit.flash > 0.0 else ("ally" if ally else ("tracker" if unit.role == DarkTypes.Role.TRACKER else ("lit" if lit else "dark")))
	_sprite("unit_%s%s" % [face, "_big" if big else ""], up, r, r)
	if unit.ranged:  # 활
		draw_arc(up + Vector2(-1, 0) * d, 4.0 * d, -1.2, 1.2, 8, Color(DarkHud.DARK, 0.8), d)
	if unit.torch_radius > 0.0 or unit.role == DarkTypes.Role.TRACKER:
		var out: bool = unit.torch_off > 0.0 if unit.torch_radius > 0.0 else logic.flare_cd > 0.0
		if out:
			draw_line(up + Vector2(r, -2) * d, up + Vector2(r, 5) * d, Color("6a4a30"), 2.0 * d)
		else:
			_sprite("torch", up + Vector2(r, 0) * d, 4, 12)
	if unit.haste > 0.0:
		draw_ring(up, r + 2.0, Color("9be0a0"))
	if unit.has_status(BattleTypes.Status.STUN) or unit.frozen > 0.0:
		draw_ring(up, r + 1.0, Color(1, 1, 1, 0.75))
	if unit.lured > 0.0 or unit.puppet > 0.0:
		draw_ring(up, r + 3.0, Color("e08cf0"), 1.5 if unit.puppet > 0.0 else 1.0)


## 그림이 있는 적의 발밑 고리 (낚아챌 수 있음 · 조준 · 올림). 모든 몸보다 먼저 그려 앞에 선 유닛을 안 가림
func _draw_foe_ring(logic: DarkBattleLogic, unit: DarkUnit, aim: SkillData, hover: DarkUnit) -> void:
	var who: DarkActor = actor(unit)
	var r: float = clampf(who.wide * HERO_DOT * 0.42, 14.0, 24.0)  # 몸이 길면 고리도 넓게
	if aim != null:
		if not scene.is_ally_aim() and logic.skill_block_reason(aim, unit) == "":
			foot_ring(who.shown, r + 1.0, GOLD, 1.5)
			if unit == hover:
				foot_ring(who.shown, r + 5.0, GOLD, 2.0, true)
	elif _in_act2() and logic.gimmick != null and unit == logic.gimmick.boss:  # 2막 강적: 지금 손이 통하면 금빛 두 겹, 되받아치거나 안 잡히면 끊어진 회색
		var beat: float = 0.5 + 0.5 * sin(Time.get_ticks_msec() / 180.0)
		if logic.gimmick.boss_ready():
			foot_ring(who.shown, r + 2.0, GOLD, 2.5)
			foot_ring(who.shown, r + 6.0 + 2.0 * beat, Color(GOLD, 0.7 - 0.4 * beat), 1.5)
		else:
			foot_ring(who.shown, r + 2.0, Color(DarkHud.SILVER_LOW, 0.7), 1.5, true)
	elif unit != scene.first_target() and logic.can_grab_unseen(unit):  # 안 드러나고 낚아챌 수 있음: 은색 (재사용이 차는 중이면 옅게, C-223)
		foot_ring(who.shown, r, Color(DarkHud.SILVER_HI, 1.0 if logic.snatch_cd <= 0.0 else 0.35), 1.5)
	if unit == hover and aim == null:
		foot_ring(who.shown, r + 4.0, RED, 2.0, true)


## 적 (C-229): 발밑 상태 고리 + 그림. 쓰러지면 누운 채 어두워지고, 제압되면 무릎 꿇음
func _draw_foe(unit: DarkUnit, who: DarkFoeActor, d: float) -> void:
	var tint: Color = TINT_DARK.lerp(TINT_LIT, who.glow)
	if unit.hp <= 0:
		draw_actor(who, who.shown, Color(tint.darkened(0.4), who.fade()), false)
		return
	var at: Vector2 = who.shown + fx.seen_pos(unit) - unit.pos  # 낚아채여 휘청이면 같이 밀림
	if unit.subdued:
		draw_actor(who, at, tint.darkened(0.2), false)
		say(foot_of(who.shown) + Vector2(0, 7.0 * d), "제압", DarkHud.SUB)
		return
	if unit.haste > 0.0:
		foot_ring(who.shown, 16.5, Color("9be0a0"))
	if unit.is_held() and unit.frozen < 100.0:
		foot_ring(who.shown, 12.0, Color(1, 1, 1, 0.75))
	if unit.lured > 0.0 or unit.puppet > 0.0:
		foot_ring(who.shown, 16.5, Color("e08cf0"), 1.5 if unit.puppet > 0.0 else 1.0)
	if unit.fleeing:  # 겁에 질림: 창백하게 부들부들 떨림
		at.x += sin(Time.get_ticks_msec() / 22.0) * 1.6
		tint = tint.lerp(Color(0.62, 0.78, 1.0, tint.a), 0.55)
	draw_actor(who, at, tint, unit.flash > 0.0)


## 커서에서 이 유닛의 보이는 몸 가운데 줄 (발 ~ 머리)까지의 거리 (무대 좌표). 그림이 없으면 발밑까지
func body_distance(unit: DarkUnit, p: Vector2) -> float:
	var who: DarkActor = actor(unit)
	if who == null or not who.is_placed():
		return seat(unit).distance_to(p)
	var k: float = dot() * HERO_DOT
	var foot: Vector2 = foot_of(who.shown)
	var middle: float = 0.0
	var high: float = who.tall * who.size
	if who is DarkFoeActor:  # 몸 상자의 가운데 (활 · 횃불 때문에 치우친 그림도)
		var box: Rect2 = (who as DarkFoeActor).body
		middle = box.get_center().x * who.face * who.size
		high = minf(high, -box.position.y * who.size)
	var low: Vector2 = foot + Vector2(middle, minf(-high * 0.12, 0.0)) * k
	var top: Vector2 = foot + Vector2(middle, -high * 0.88) * k
	return minf(to_stage(Geometry2D.get_closest_point_to_segment(to_view(p), low, top)).distance_to(p), seat(unit).distance_to(p))


## 이 무대 자리에 그려진 적의 몸 (C-229). 겹치면 앞에 선 적, 없으면 null
func body_at(p: Vector2) -> DarkUnit:
	var best: DarkUnit = null
	for unit in battle_logic().stage_units:
		if unit.is_ally() or not unit.on_stage() or not (actor(unit) is DarkFoeActor):
			continue
		var who: DarkFoeActor = actor(unit)
		var at: Vector2 = (to_view(p) - foot_of(who.shown)) / (dot() * HERO_DOT)
		if who.body.has_point(Vector2(at.x * who.face, at.y)) and (best == null or seat(unit).y > seat(best).y):
			best = unit
	return best


## 이름 있는 동료: 발밑 고리 + 인물. 부상이면 무릎 꿇은 채 어둡게
func _draw_ally(unit: DarkUnit, who: DarkActor, d: float) -> void:
	var down: bool = unit.hp <= 0
	if down and not unit.is_ally():  # 쓰러진 적 (시작 전투의 실루엣): 잠깐 무릎 꿇었다 스러짐
		var gone: float = clampf((battle_logic().time - unit.hit_at - 0.5) / 0.8, 0.0, 1.0)
		if gone < 1.0:
			draw_actor(who, who.shown, Color(TINT_DARK, 1.0 - gone), false)
		return
	if scene.can_pick(unit):
		foot_ring(who.shown, 17.0, GOLD, 1.5)
	if scene.hover_ally == unit:
		foot_ring(who.shown, 20.0, GOLD if scene.is_ally_aim() else DarkHud.SILVER_HI, 2.0, true)
	if not down:
		if unit.haste > 0.0:
			foot_ring(who.shown, 14.0, Color("9be0a0"))
		if unit.is_held() and unit.frozen < 100.0:
			foot_ring(who.shown, 12.0, Color(1, 1, 1, 0.75))
		if unit.lured > 0.0 or unit.puppet > 0.0:
			foot_ring(who.shown, 15.5, Color("e08cf0"))
	var tint: Color = TINT_DARK.lerp(TINT_LIT, who.glow)
	var reel: Vector2 = Vector2.ZERO if unit.is_ally() else fx.seen_pos(unit) - unit.pos  # 낚아채여 휘청이는 적
	draw_actor(who, who.shown + reel, tint.darkened(0.3) if down else tint, unit.flash > 0.0 and not down)
	if unit.torch_radius > 0.0:  # 든 횃불 (실루엣 적)
		var hand: Vector2 = foot_of(who.shown) + Vector2(11.0 * who.face, -16.0) * d
		if unit.torch_off > 0.0:
			draw_line(hand + Vector2(0, -2) * d, hand + Vector2(0, 5) * d, Color("6a4a30"), 2.0 * d)
		else:
			_sprite("torch", hand, 4, 12)
	if down:
		say(foot_of(who.shown) + Vector2(0, 7.0 * d), "부상" if scene.opening == null else "쓰러짐", DarkHud.SUB)


## 몸 위에 얹는 표시: 낚아채기 · 조준 · 표적 고리, HP 바, 도망 · 표식 · 큰 기술
func _draw_marks(logic: DarkBattleLogic, unit: DarkUnit, aim: SkillData, hover: DarkUnit, first: bool, d: float, loud: bool, urgent: bool) -> void:
	var up: Vector2 = to_view(seat(unit) if actor(unit) != null else fx.seen_pos(unit))
	var ally: bool = unit.is_ally()
	var big: bool = not ally and (unit.role == DarkTypes.Role.BOSS or unit.data.is_boss)
	var r: float = 12.0 if big else 9.0
	var who: DarkActor = actor(unit)
	if unit.scenery:  # 거울: 고리는 발치에
		up.y += 20.0 * d
	# 안 드러나고 낚아챌 수 있는 적: 은색 고리 (C-223). 조준 중이면 대상이 될 적 (· 동료)에 금색 테
	if who != null:
		pass  # 고리는 발밑에 (_draw_ally · _draw_foe_ring)
	elif ally:
		if scene.can_pick(unit):
			draw_ring(up, r + 4.0, GOLD)
		if scene.hover_ally == unit:
			is_broken(up, r + 7.0, GOLD if scene.is_ally_aim() else DarkHud.SILVER_HI, 2.0)
	elif aim != null:
		if not scene.is_ally_aim() and logic.skill_block_reason(aim, unit) == "":
			draw_ring(up, r + 4.0, GOLD)
			if unit == hover:
				is_broken(up, r + 7.0, GOLD)
	elif not first and logic.can_grab_unseen(unit):
		draw_ring(up, r + 4.0, Color(DarkHud.SILVER_HI, 1.0 if logic.snatch_cd <= 0.0 else 0.35), 1.5)
	if unit == hover and aim == null and not scene.is_ally_aim() and who == null:
		is_broken(up, r + 7.0, RED, 2.0)
	if unit == logic.focus_target:  # 표적
		is_broken(up, r + 9.0, Color("8fd0ff"))
	if first:  # 서장 전투 1: 여기를 클릭 (금색 고리가 뜀)
		var spot: Vector2 = chest(unit)
		draw_ring(spot, r + (14.0 if who != null else 9.0) + 2.5 * sin(Time.get_ticks_msec() / 200.0), GOLD, 2.0)
		say(spot + Vector2(0, -(r + (34.0 if who != null else 22.0)) * d), "클릭!", GOLD, "m")
	var w: float = 16.0 if big else (12.0 if loud else 8.0)
	var thick: float = 3.0 if loud or big else 1.5
	var top: Vector2 = up + Vector2(-w, -r - 6.0) * d
	if unit.scenery:
		top.y -= 36.0 * d
	if who != null:  # 인물은 머리 위
		top = foot_of(who.shown) + Vector2(-w, -who.tall * HERO_DOT * who.size - 5.0) * d
	if _hp_shown(unit):
		var bar := Rect2(top - Vector2(d, d), Vector2(2.0 * w + 2.0, thick + 2.0) * d)
		for turn in 3:  # 옆 유닛의 바와 겹치면 한 칸 위로
			for other in _bars:
				if other.intersects(bar):
					bar.position.y = other.position.y - bar.size.y - 1.0
		_bars.append(bar)
		top = bar.position + Vector2(d, d)
		var faint: float = 0.45 if urgent and not loud else 1.0
		draw_rect(bar, Color(DarkHud.DARK, 1.0 if loud else 0.7 * faint))
		draw_rect(Rect2(top, Vector2(2.0 * w * unit.hp_ratio(), thick) * d), Color(HP_ALLY if ally else HP_FOE, faint))
		if loud:
			_side_mark(top + Vector2(-5.0, 1.5) * d, ally, d)
		draw_rect(Rect2(top, Vector2(2.0 * w * unit.hp_ratio(), 1.0) * d), Color(Color("b4f0b8") if ally else Color("ff8090"), faint))
		if unit == hover and aim == null and not scene.is_ally_aim() and unit.hp > 0:  # 지금 낚아채면 줄어들 만큼 (깜빡임)
			var cut: int = logic.lit_snatch_damage(unit) if logic.would_expose(unit) else logic.snatch_damage(unit)
			var part: float = minf(float(cut) / unit.data.max_hp, unit.hp_ratio())
			draw_rect(Rect2(top + Vector2(2.0 * w * (unit.hp_ratio() - part), 0) * d, Vector2(2.0 * w * part, 3.0) * d), Color(1, 1, 1, 0.55 + 0.35 * sin(Time.get_ticks_msec() / 120.0)))
	if unit.door_left > 0.0:  # 문을 부수는 중: 남은 초
		say(top + Vector2(w * d, -10.0 * d), "문! %d" % ceili(unit.door_left), EYE, "m")
	if unit.fleeing:
		_draw_fear(top + Vector2(w * d, 0.0), d)


## 겁에 질려 달아나는 적: 머리에서 튀는 식은땀과 떨리는 줄 (「!」 대신)
func _draw_fear(head: Vector2, d: float) -> void:
	var t: float = Time.get_ticks_msec() / 1000.0
	for i in 4:
		var u: float = fposmod(t * 1.9 + i * 0.25, 1.0)
		var side: float = -1.0 if i % 2 == 0 else 1.0
		var p: Vector2 = head + Vector2(side * (5.0 + 8.0 * u), 2.0 - 9.0 * u + 13.0 * u * u) * d
		draw_circle(p, 1.7 * d, Color(0.55, 0.8, 1.0, 1.0 - u))
		draw_circle(p - Vector2(0.4, 0.5) * d, 0.7 * d, Color(1, 1, 1, 1.0 - u))
	for i in 3:
		var x: float = (i - 1) * 3.5 + sin(t * 38.0 + i) * 0.5
		draw_line(head + Vector2(x, -5.0) * d, head + Vector2(x, -9.5) * d, Color("bcd4f0"), 1.2 * d)


## 크게 보일 체력바: 노리는 적 · 맞을 동료 · 표적 · 가리킨 유닛 · 위급한 동료 · 강한 적. 나머지는 가는 줄
func _bar_loud(logic: DarkBattleLogic, unit: DarkUnit, hover: DarkUnit) -> bool:
	if unit == hover or unit == _pointed or unit == logic.focus_target or scene.hover_ally == unit or _strong(unit):
		return true
	if logic.menace != null and logic.menace.by != null and (logic.menace.by == unit or logic.menace.at == unit):
		return true
	return unit.is_ally() and unit.hp_ratio() < 0.35


## 이름 (C-223 단계 2): 올린 유닛 · 강한 적 · 추적자만. 일시정지 · 서장 전투 (배우는 중)는 모두, 시작 전투는 심판관만
func _name_shown(unit: DarkUnit) -> bool:
	if scene.opening != null:
		return unit.data.is_boss
	return (_strong(unit) and not _on_top(unit)) or unit.role == DarkTypes.Role.TRACKER or scene.paused or battle_logic().kind == "prologue" or scene.hover_ally == unit or unit == _pointed


## HP 바: 다쳤거나 가리킨 유닛만
func _hp_shown(unit: DarkUnit) -> bool:
	return (unit.hp < unit.data.max_hp and not _on_top(unit)) or scene.hover_ally == unit or unit == _pointed


## 화면 위쪽 큰 HP 막대에 이름과 HP가 나와 있는 보스 (몸 둘레에는 가리킬 때만)
func _on_top(unit: DarkUnit) -> bool:
	return scene.boss_show != null and scene.boss_show.boss == unit


func _strong(unit: DarkUnit) -> bool:
	return not unit.is_ally() and (unit.role == DarkTypes.Role.BOSS or unit.data.is_boss)


## 커서가 가리킨 유닛 (적은 장면이 고른 그 적, 없으면 발밑이 가까운 동료)
func _find_pointed(hover: DarkUnit) -> DarkUnit:
	if hover != null or not scene.mouse_on:
		return hover
	var best: DarkUnit = null
	for unit in battle_logic().stage_units:
		if unit.is_ally() and unit.on_stage():
			var at: Vector2 = seat(unit) - Vector2(0, 18.0)  # 몸통께
			if absf(at.x - scene.mouse_stage.x) < 24.0 and absf(at.y - scene.mouse_stage.y) < 44.0 and (best == null or seat(unit).y > seat(best).y):
				best = unit
	return best


## 처음 배우는 「한 획」: 그을 자리를 금색 화살표로 (C-267). 긋는 동안에는 숨김
func _draw_guide_line(d: float) -> void:
	var line: PackedVector2Array = scene.guide_line() if not scene.line_on else PackedVector2Array()
	if line.is_empty():
		return
	var from: Vector2 = to_view(line[0])
	var to: Vector2 = to_view(line[1])
	draw_line(from, to, Color(DarkHud.DARK, 0.8), 5.0 * d)
	draw_line(from, to, GOLD, 2.0 * d)
	draw_circle(from, 4.5 * d, DarkHud.DARK)
	draw_circle(from, 3.5 * d, GOLD)
	var way: Vector2 = (to - from).normalized()
	for side: float in [-2.6, 2.6]:
		draw_line(to, to + way.rotated(side) * 11.0 * d, GOLD, 2.5 * d)
	draw_circle(from.lerp(to, fmod(Time.get_ticks_msec() / 1300.0, 1.0)), 2.5 * d, Color.WHITE)  # 끄는 방향


## 한 획 미리보기 (벨 적 붉은 테 · 볼 적 금색 테)
func _draw_stroke(logic: DarkBattleLogic, aim: SkillData, d: float) -> void:
	if aim == null or logic.skill_target_kind(aim) != "line" or not scene.line_on:
		return
	var view: Dictionary = logic.stroke_preview(scene.line_from, scene.mouse_stage)
	for line in logic.stroke_lines(scene.line_from, scene.mouse_stage):
		draw_line(to_view(line[0]), to_view(line[1]), Color(DarkHud.DARK, 0.7), 4.0 * d)
		draw_line(to_view(line[0]), to_view(line[1]), EYE, 2.0 * d)
	for cut: DarkUnit in view.hits:
		draw_ring(to_view(seat(cut)), 13.0, EYE, 1.5)
	for saw: DarkUnit in view.seen:
		draw_ring(to_view(seat(saw)), 13.0, GOLD, 1.5)
		_sprite("eye_on", unit_top(saw) - Vector2(0, 8.0 * d), 7, 5)
	say(to_view(view.end) + Vector2(0, -16.0 * d), "벨 적 %d · 볼 적 %d" % [(view.hits as Array).size(), (view.seen as Array).size()], Color.WHITE)


## 검은 울타리를 긋는 동안: 설 자리에 옅은 가시
func _draw_wall_aim(logic: DarkBattleLogic, aim: SkillData, d: float) -> void:
	if aim == null or logic.skill_target_kind(aim) != "wall" or not scene.line_on:
		return
	var end: Vector2 = logic.wall_end(scene.line_from, scene.mouse_stage)
	draw_line(to_view(scene.line_from), to_view(end), Color("a878ec"), 2.0 * d)
	if scene.line_from.distance_to(end) >= logic.dark.wall_least:
		fx.draw_walls([{"a": scene.line_from, "b": end}] as Array[Dictionary])
	else:
		say(to_view(end) + Vector2(0, -16.0 * d), "더 길게", Color.WHITE)


## 내던지기 미리보기: 당긴 줄 · 날아갈 길 · 떨어질 자리 (어둠 = 붉은 고리 · 불빛 = 금색 고리) · 부딪힐 적
func _draw_throw(logic: DarkBattleLogic, d: float) -> void:
	var unit: DarkUnit = scene.throw_unit
	if unit == null or not scene.line_on:
		return
	var body := Vector2(0, -14.0 * d)
	var at: Vector2 = to_view(seat(unit)) + body
	var hand: Vector2 = to_view(scene.throw_spot()) + body
	draw_line(at, hand, Color(DarkHud.DARK, 0.7), 5.0 * d)
	draw_line(at, hand, Color("ff9ad8"), 1.5 * d)
	draw_circle(hand, 3.5 * d, Color("ff9ad8"))
	if logic.throw_path(unit, scene.throw_spot()) == Vector2.ZERO:
		say(at + Vector2(0, -24.0 * d), "더 당기세요", Color.WHITE)
		return
	var view: Dictionary = logic.throw_preview(unit, scene.throw_spot())
	var tint: Color = GOLD if bool(view.lit) else EYE
	var end: Vector2 = to_view(view.end)
	if at.distance_to(end + body) > 4.0:
		var side_way: Vector2 = ((view.end as Vector2) - unit.pos).normalized().orthogonal() * logic.dark.throw_width  # 부딪히는 폭: 이 띠 안의 적은 모두
		draw_colored_polygon(PackedVector2Array([to_view(unit.pos + side_way), to_view(view.end + side_way), to_view(view.end - side_way), to_view(unit.pos - side_way)]), Color(tint, 0.2))
		draw_line(at, end + body, Color(DarkHud.DARK, 0.8), 6.0 * d)
		draw_line(at, end + body, tint, 3.0 * d)
		var way: Vector2 = (end + body - at).normalized()
		for side: float in [-2.6, 2.6]:
			draw_line(end + body, end + body + way.rotated(side) * 12.0 * d, tint, 3.0 * d)
	draw_ring(end, 16.0, tint, 2.0)
	for hit: DarkUnit in view.hits:
		draw_ring(to_view(seat(hit)), 14.0, Color.WHITE, 2.0)
	var line: String = "강적: 휘청이기만" if not logic.can_fly(unit) else ("피안개에 떨어짐 (닳는 피해 ×%s)" % BattleOutcome.sec(logic.dark.fog_thrown_mult) if bool(view.fog) else ("불빛에 떨어짐" if bool(view.lit) else "어둠에 떨어짐"))
	if not (view.hits as Array).is_empty():
		line += " · 부딪힐 적 %d (피해 %d씩)" % [(view.hits as Array).size(), logic.bump_damage()]
	say(end + Vector2(0, -34.0 * d), line, Color.WHITE)


## 사냥 순서: 찍는 중이거나 걸려 있는 적 머리 위에 번호와 배율, 차례를 잇는 줄
func _draw_order(logic: DarkBattleLogic, d: float) -> void:
	var picking: bool = not scene.order_picks.is_empty()
	var list: Array[DarkUnit] = scene.order_picks if picking else logic.order_queue
	var done: int = 0 if picking else logic.order_done
	var last := Vector2.INF
	for i in list.size():
		var at: Vector2 = unit_top(list[i]) - Vector2(0, 13.0 * d)
		if last != Vector2.INF:
			draw_dashed_line(last, at, Color(EYE, 0.7), 1.5 * d, 5.0 * d)
		last = at
	for i in list.size():
		var at: Vector2 = unit_top(list[i]) - Vector2(0, 13.0 * d)
		var tint: Color = GOLD if logic.would_expose(list[i]) else EYE  # 금색 = 불빛 속이라 드러남
		draw_circle(at, 8.0 * d, DarkHud.DARK)
		draw_ring(at, 8.0, tint, 1.5)
		say(at, str(done + i + 1), tint, "m")
		say(at + Vector2(19.0 * d, 0), "×%s" % BattleOutcome.sec(logic.order_mult(done + i)), tint)


## 실 끌기: 커서에서 적까지의 실 · 남은 시간
func _draw_string(logic: DarkBattleLogic, d: float) -> void:
	if not scene.is_pulling():
		return
	var unit: DarkUnit = logic.string_unit
	var hand: Vector2 = to_view(scene.mouse_stage)
	var top: Vector2 = unit_top(unit)
	for x: float in [-5.0, 0.0, 5.0]:
		draw_line(hand, top + Vector2(x, 8.0) * d, Color("e08cf0", 0.9), 1.0 * d)
	draw_circle(hand, 3.0 * d, Color("e08cf0"))
	draw_arc(hand, 9.0 * d, -PI / 2.0, -PI / 2.0 + TAU * clampf(unit.puppet / logic.dark.string_seconds, 0.0, 1.0), 32, Color.WHITE, 2.0 * d)


func _draw_fx(d: float) -> void:
	for one: Dictionary in scene.skill_fx:
		var life: float = one.life
		var at: Vector2 = to_view(one.pos)
		match String(one.kind):
			"text":
				var big: bool = String(one.get("size", "s")) != "s"
				var age: float = float(one.total) - life
				var pop: float = 1.0 + maxf(0.14 - age, 0.0) * 5.0 if big else 1.0  # 큰 글자는 튀어나왔다 자리 잡음
				var tint: Color = one.color
				draw_set_transform(_float_at(one), 0.0, Vector2(pop, pop))
				say(Vector2.ZERO, String(one.text), Color(tint, tint.a * minf(1.0, life * 2.5)), String(one.get("size", "s")))
				draw_set_transform(Vector2.ZERO)
			"line":  # 이름을 부른 동료의 한마디 (C-223): 머리 위 말풍선, 그 동료를 따라감
				var u: float = DarkHud.U
				var w: float = DarkHud.text_width(String(one.text)) + 14.0
				var head: Vector2 = unit_top(one.unit) / u - Vector2(w / 2.0, 24.0)
				head.x = clampf(head.x, 4.0, size.x / u - w - 4.0)
				if _strong(one.unit as DarkUnit):  # 강적: HP 바와 겹치지 않게 한 줄 더 위
					head.y -= 12.0
				head.y = maxf(head.y, scene.lines_end / u + 3.0 if scene.gimmick_view != null else 32.0)  # 위쪽 안내 줄 아래로
				DarkHud.panel(self, head.x, head.y, w, 18, DarkHud.GOLD)
				DarkHud.text(self, head + Vector2(w / 2.0, 3), String(one.text), DarkHud.INK, "s", 0)
			"bite":  # 영주가 물림 · 맞음: 흰 이빨 자국 두 줄
				for side: float in [-1.0, 1.0]:
					draw_arc(at + Vector2(0, side * 3.0) * d, 9.0 * d, PI * 0.15 if side > 0.0 else PI * 1.15, PI * 0.85 if side > 0.0 else PI * 1.85, 10, Color(1, 1, 1, minf(1.0, life * 4.0)), 2.0 * d)


## 불빛 안의 적에 올렸을 때만 (C-306): 크게 · 붉게 · 뛰는 고리로 위험을 알림. 어둠 속 적은 말풍선이 없음 (C-311)
func _draw_lit_warning(unit: DarkUnit, d: float) -> void:
	var line: String = scene.lit_warning(unit)
	if line == "":
		return
	var u: float = DarkHud.U
	foot_ring(unit.pos if actor(unit) == null else actor(unit).shown, 26.0 + 3.0 * sin(Time.get_ticks_msec() / 110.0), EYE, 3.0)
	var promise: String = scene.lit_promise(unit)
	var wide: float = maxf(DarkHud.text_width(line), DarkHud.text_width(promise, "m")) + 20.0
	var head: Vector2 = to_view(seat(unit)) / u
	var top: float = head.y + 22.0 * d / u  # 발밑: 머리 위의 눈 · HP 바를 안 가리게
	if top > 310.0:  # 아래 칸들에 겹치면 위로
		top = head.y - 24.0 * d / u - 88.0
	var left: float = clampf(head.x - wide / 2.0, 4.0, size.x / u - wide - 4.0)
	DarkHud.box(self, left, top, wide, 40, Color("3a0c18"), DarkHud.GOLD)
	DarkHud.text(self, Vector2(left + wide / 2.0, top + 4), promise, DarkHud.GOLD, "m", 0)
	DarkHud.text(self, Vector2(left + wide / 2.0, top + 24), line, Color("ffb0b0"), "s", 0)
