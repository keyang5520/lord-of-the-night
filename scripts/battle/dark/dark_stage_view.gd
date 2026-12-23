class_name DarkStageView
extends Control
## 새 전투의 무대 (C-203 2-13 · C-215): 배경 두 장 (밤 · 불빛) + 유닛 동그라미 + 불 · 횃불 · 표시 · 연출. 화면 전체를 덮고 HUD는 이 위에 뜸.
## 웹으로 치면 화면 전체 <canvas>. 규칙은 DarkBattleLogic, 조준 · 커서 상태는 scene (DarkBattleScene)에서 읽기만 함.
## 좌표 셋: 무대 (로직 900 × 500) → 배경 도트 (576 × 324, 무대 1 = 도트 K) → 화면 (도트 1 = scale 픽셀)

const BG_SIZE := Vector2(576, 324)
## 무대 왼쪽 위가 배경 그림의 어디인가 · 무대 1칸 = 배경 도트 몇 개
const BG_AT := Vector2(54, 16)
const K: float = 0.52
## 모닥불 하나 있는 야영지 그림을 쓰는 무대. 나머지는 빈 숲 (불은 코드가 그림). 서 · 남 · 북 그림은 나중에
const CAMP_STAGES: Array[String] = ["any_camp_01", "east_camp_01", "test_east_camp_01"]

const RED := Color("ff5a6c")
const EYE := Color("ff3b52")
const GOLD := Color("ffd76b")
const HP_ALLY := Color("7bd08a")
const HP_FOE := Color("e0384c")

var scene: DarkBattleScene
var _back: ColorRect
var _mat: ShaderMaterial


func _ready() -> void:
	_back = ColorRect.new()
	_back.name = "Backdrop"
	_back.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_back.show_behind_parent = true
	_mat = ShaderMaterial.new()
	_mat.shader = load("res://scripts/battle/dark/dark_backdrop.gdshader")
	var stage: DarkStageData = _logic().stage
	var art: String = "camp" if stage == null or CAMP_STAGES.has(stage.id) or stage.id == "" else "wood"
	_mat.set_shader_parameter("night_tex", DarkHud.tex("bg/%s_night" % art))
	_mat.set_shader_parameter("lit_tex", DarkHud.tex("bg/%s_lit" % art))
	_back.material = _mat
	add_child(_back)


func _logic() -> DarkBattleLogic:
	return scene._logic


## 배경 도트 하나의 화면 크기
func dot() -> float:
	return minf(size.x / BG_SIZE.x, size.y / BG_SIZE.y)


func _origin() -> Vector2:
	return ((size - BG_SIZE * dot()) / 2.0).round()


## 무대 좌표 → 이 컨트롤 안 좌표
func to_view(p: Vector2) -> Vector2:
	return _origin() + (BG_AT + p * K) * dot()


func to_stage(p: Vector2) -> Vector2:
	return ((p - _origin()) / dot() - BG_AT) / K


static func _bg(p: Vector2) -> Vector2:
	return BG_AT + p * K


## 지금 빛 · 어둠을 배경 셰이더에 넘김 (장면이 매 프레임 부름)
func refresh() -> void:
	var logic: DarkBattleLogic = _logic()
	if _mat == null or logic == null:
		return
	var lights: PackedVector4Array = []
	for light in logic.lights():
		var at: Vector2 = _bg(light.pos)
		var holy: bool = int(light.kind) == DarkTypes.Light.HOLY
		lights.append(Vector4(at.x, at.y, float(light.radius) * K, 1.0 if holy else 0.0))
	_mat.set_shader_parameter("view_size", size)
	_mat.set_shader_parameter("origin", _origin())
	_mat.set_shader_parameter("px", dot())
	_mat.set_shader_parameter("light_count", mini(lights.size(), 32))
	lights.resize(32)
	_mat.set_shader_parameter("lights", lights)
	_send_zones("darks", "dark_count", logic.dark_zones, 24)
	_send_zones("eclipses", "eclipse_count", logic.eclipse_zones, 8)
	var sun: bool = logic.stage_flag("sun")
	var shades: Array[Dictionary] = []
	if sun:
		for i in logic.stage.shade_spots.size():
			shades.append({"pos": logic.stage.shade_spots[i], "radius": logic.stage.shade_radii[i]})
	_send_zones("shades", "shade_count", shades, 12)
	_mat.set_shader_parameter("sun", sun)
	_mat.set_shader_parameter("moon", logic.moon)
	var clouds: PackedVector2Array = []
	for cloud in logic.clouds:
		clouds.append(Vector2(BG_AT.x + float(cloud.x) * K, float(cloud.w) * K))
	_mat.set_shader_parameter("cloud_count", mini(clouds.size(), 8))
	clouds.resize(8)
	_mat.set_shader_parameter("clouds", clouds)
	var beams: PackedVector4Array = []
	for unit in logic.stage_units:
		if logic.beam_on(unit):
			var from: Vector2 = _bg(unit.pos)
			beams.append(Vector4(from.x, from.y, unit.beam_angle, deg_to_rad(logic.dark.search_angle) / 2.0))
	_mat.set_shader_parameter("beam_count", mini(beams.size(), 4))
	beams.resize(4)
	_mat.set_shader_parameter("beams", beams)
	_mat.set_shader_parameter("beam_length", logic.dark.search_length * K)
	_mat.set_shader_parameter("left_dark", BG_AT.x + logic.left_dark * K if logic.left_dark > 0.0 else -1.0)
	var cover: float = logic.dawn_cover()
	var from_left: bool = logic.stage.dawn_side == "left"
	_mat.set_shader_parameter("dawn_left", from_left)
	_mat.set_shader_parameter("dawn_edge", BG_AT.x + (cover if from_left else logic.dark.stage_width - cover) * K if cover > 0.0 else -1.0)
	_mat.set_shader_parameter("aiming", scene.is_aiming())
	queue_redraw()


func _send_zones(key: String, count_key: String, zones: Array, most: int) -> void:
	var list: PackedVector3Array = []
	for zone: Dictionary in zones:
		var at: Vector2 = _bg(zone.pos)
		list.append(Vector3(at.x, at.y, float(zone.radius) * K))
	_mat.set_shader_parameter(count_key, mini(list.size(), most))
	list.resize(most)
	_mat.set_shader_parameter(key, list)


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
func _ring(at: Vector2, r: float, color: Color, width: float = 1.0) -> void:
	draw_arc(at, r * dot(), 0.0, TAU, 40, color, width * dot())


## 끊어진 고리 (조준 · 커서)
func _broken(at: Vector2, r: float, color: Color, width: float = 1.5) -> void:
	for i in 4:
		draw_arc(at, r * dot(), PI / 4.0 + i * PI / 2.0 - 0.42, PI / 4.0 + i * PI / 2.0 + 0.42, 8, color, width * dot())


func _say(at: Vector2, line: String, color: Color, kind: String = "s") -> void:
	DarkHud.text_px(self, at - Vector2(0, DarkHud.font_size(kind) * 0.6), line, color, kind, 0)


func _draw() -> void:
	var logic: DarkBattleLogic = _logic()
	if logic == null:
		return
	var d: float = dot()
	_draw_ground(logic, d)
	if logic.lord_exposed > 0.0 or logic.lord_hunted() or logic.stage_units.any(func(u: DarkUnit) -> bool: return u.hunting and u.on_stage()):  # 드러난 영주 (C-204) · 적이 덤비는 영주 자리
		var lord_at: Vector2 = to_view(scene.lord_mark())
		draw_circle(lord_at, 7.0 * d, Color("3a0c18"))
		_ring(lord_at, 7.0, Color("ffd0d4"))
		_sprite("eyes", lord_at, 13, 5)
		_say(lord_at + Vector2(0, 14.0 * d), "영주", RED)
	var aim: SkillData = scene._aim
	var hover: DarkUnit = scene.enemy_at(scene._mouse_stage) if scene._mouse_on and not scene._over else null
	var first_mark: DarkUnit = scene.first_target()
	var units: Array[DarkUnit] = logic.stage_units.filter(func(u: DarkUnit) -> bool: return not u.escaped and u.entered)
	units.sort_custom(func(a: DarkUnit, b: DarkUnit) -> bool: return a.pos.y < b.pos.y)
	for unit in units:
		_draw_unit(logic, unit, aim, hover, unit == first_mark, d)
	for unit in units:  # 이름은 모두 그린 뒤에 (옆 유닛의 HP 바에 안 가리게)
		if unit.hp > 0:
			var big: bool = not unit.is_ally() and (unit.role == DarkTypes.Role.BOSS or unit.data.is_boss)
			_say(to_view(unit.pos) + Vector2(0, (19.0 if big else 16.0) * d), unit.get_display_name(), Color("cfe2f8") if unit.is_ally() else (Color("ffdcc0") if logic.is_lit(unit.pos) else Color("c0a8b0")))
	# 불빛 안의 적에 올리면: 볼 사람들에 눈 표시
	if hover != null and aim == null and logic.is_lit(hover.pos):
		for seen in logic.witnesses_for(hover):
			_ring(to_view(seen.pos), 14.0, GOLD)
			_sprite("eye_on", to_view(seen.pos) - Vector2(0, 24.0 * d), 7, 5)
	_draw_stroke(logic, aim, d)
	_draw_fx(d)
	if hover != null and not scene.is_aiming() and hover != first_mark:
		_draw_tip(hover, logic, d)
	if not scene._over and not scene.is_ally_aim():  # 붉은 눈 (커서 자리)
		_sprite("eyes", to_view(logic.eye) - Vector2(0, 12.0 * d), 13, 5)


## 바닥: 모닥불 · 꽂힌 횃불 · 덫 · 거미줄
func _draw_ground(logic: DarkBattleLogic, d: float) -> void:
	var frame: int = int(Time.get_ticks_msec() / 140.0) % 3
	for i in logic.stage.web_spots.size():
		var web: Vector2 = to_view(logic.stage.web_spots[i])
		var r: float = logic.stage.web_radii[i] * K
		for ring: float in [0.35, 0.68, 1.0]:
			_ring(web, r * ring, Color(0.86, 0.88, 1.0, 0.32), 0.6)
		for spoke in 8:
			draw_line(web, web + Vector2.from_angle(spoke * PI / 4.0) * r * d, Color(0.86, 0.88, 1.0, 0.26), 0.6 * d)
	for trap in logic.traps:
		var tp: Vector2 = to_view(trap.pos)
		_ring(tp, 4.0, Color("9be0a0"))
		draw_line(tp + Vector2(-3, -3) * d, tp + Vector2(3, 3) * d, Color("9be0a0"), d)
		draw_line(tp + Vector2(3, -3) * d, tp + Vector2(-3, 3) * d, Color("9be0a0"), d)
	for fire in logic.fires:
		var fp: Vector2 = to_view(fire.pos)
		_sprite("pit", fp, 17, 12)
		if bool(fire.off):
			_say(fp + Vector2(0, 16.0 * d), "꺼짐", DarkHud.SUB)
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
		_say(to + Vector2(0, 9.0 * d), "%d초" % ceili(float(flare.life)), Color("ffdcc0"))


func _draw_unit(logic: DarkBattleLogic, unit: DarkUnit, aim: SkillData, hover: DarkUnit, first: bool, d: float) -> void:
	var up: Vector2 = to_view(unit.pos)
	var ally: bool = unit.is_ally()
	if unit.hp <= 0:
		_sprite("unit_down", up, 9, 4)
		if ally and scene.can_pick(unit):
			_ring(up, 14.0, GOLD)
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
		_ring(up, r + 2.0, Color("9be0a0"))
	if unit.has_status(BattleTypes.Status.STUN) or unit.frozen > 0.0:
		_ring(up, r + 1.0, Color(1, 1, 1, 0.75))
	if unit.lured > 0.0 or unit.puppet > 0.0:
		_ring(up, r + 3.0, Color("e08cf0"), 1.5 if unit.puppet > 0.0 else 1.0)
	# 낚아챌 수 있는 적: 어둠 속이면 붉은 테, 불빛 안이면 테 없음. 조준 중이면 대상이 될 적 (· 동료)에 금색 테
	if ally:
		if scene.can_pick(unit):
			_ring(up, r + 4.0, GOLD)
		if scene.hover_ally == unit:
			_broken(up, r + 7.0, GOLD if scene.is_ally_aim() else DarkHud.SILVER_HI, 2.0)
	elif aim != null:
		if not scene.is_ally_aim() and logic.skill_block_reason(aim, unit) == "":
			_ring(up, r + 4.0, GOLD)
			if unit == hover:
				_broken(up, r + 7.0, GOLD)
	elif not lit:
		_ring(up, r + 4.0, Color(RED, 1.0 if logic.snatch_cd <= 0.0 else 0.45), 1.0 + logic.snatch_wait_ratio())
	if unit == hover and aim == null and not scene.is_ally_aim():
		_broken(up, r + 7.0, RED, 2.0)
	if unit == logic.focus_target:  # 표적
		_broken(up, r + 9.0, Color("8fd0ff"))
	if first:  # 서장 전투 1: 여기를 클릭 (금색 고리가 뜀)
		_ring(up, r + 9.0 + 2.5 * sin(Time.get_ticks_msec() / 200.0), GOLD, 2.0)
		_say(up + Vector2(0, -(r + 22.0) * d), "클릭!", GOLD, "m")
	var w: float = 16.0 if big else 12.0
	var top: Vector2 = up + Vector2(-w, -r - 6.0) * d
	draw_rect(Rect2(top - Vector2(d, d), Vector2(2.0 * w + 2.0, 5.0) * d), DarkHud.DARK)
	draw_rect(Rect2(top, Vector2(2.0 * w * unit.hp_ratio(), 3.0) * d), HP_ALLY if ally else HP_FOE)
	draw_rect(Rect2(top, Vector2(2.0 * w * unit.hp_ratio(), 1.0) * d), Color("b4f0b8") if ally else Color("ff8090"))
	if unit.fleeing:
		_say(top + Vector2(w * d, -7.0 * d), "!", GOLD, "m")
	if unit.marked > 0.0:
		_say(top + Vector2(w * d, -6.0 * d), "✦", EYE)
	if unit.on_stage() and unit.wind_left > 0.0:  # 큰 기술을 모으는 강한 몹 (예고 테)
		draw_arc(up, (r + 6.0) * d, -PI / 2.0, -PI / 2.0 + TAU * unit.wind_left / maxf(logic.dark.boss_cast_seconds, 0.1), 32, EYE, 2.5 * d)
		_say(top + Vector2(w * d, -10.0 * d), "큰 기술!", EYE, "m")


## 한 획 미리보기 (벨 적 붉은 테 · 볼 적 금색 테)
func _draw_stroke(logic: DarkBattleLogic, aim: SkillData, d: float) -> void:
	if aim == null or logic.skill_target_kind(aim) != "line" or not scene._line_on:
		return
	var view: Dictionary = logic.stroke_preview(scene._line_from, scene._mouse_stage)
	draw_line(to_view(scene._line_from), to_view(view.end), Color(DarkHud.DARK, 0.7), 4.0 * d)
	draw_line(to_view(scene._line_from), to_view(view.end), EYE, 2.0 * d)
	for cut: DarkUnit in view.hits:
		_ring(to_view(cut.pos), 13.0, EYE, 1.5)
	for saw: DarkUnit in view.seen:
		_ring(to_view(saw.pos), 13.0, GOLD, 1.5)
		_sprite("eye_on", to_view(saw.pos) - Vector2(0, 24.0 * d), 7, 5)
	_say(to_view(view.end) + Vector2(0, -16.0 * d), "벨 적 %d · 볼 적 %d" % [(view.hits as Array).size(), (view.seen as Array).size()], Color.WHITE)


func _draw_fx(d: float) -> void:
	for fx: Dictionary in scene._fx:
		var life: float = fx.life
		var at: Vector2 = to_view(fx.pos)
		match String(fx.kind):
			"text":
				var total: float = fx.total
				_say(at + Vector2(0, -(1.0 - life / total) * 10.0 * d), String(fx.text), Color(fx.color as Color, minf(1.0, life * 2.0)), String(fx.get("size", "s")))
			"claw":
				for i in range(-1, 2):
					draw_line(at + Vector2(-9 + i * 5, -11) * d, at + Vector2(3 + i * 5, 11) * d, DarkHud.DARK, 3.0 * d)
					draw_line(at + Vector2(-9 + i * 5, -11) * d, at + Vector2(3 + i * 5, 11) * d, EYE, 1.5 * d)
			"bite":  # 영주가 물림 · 맞음: 흰 이빨 자국 두 줄
				for side: float in [-1.0, 1.0]:
					draw_arc(at + Vector2(0, side * 3.0) * d, 9.0 * d, PI * 0.15 if side > 0.0 else PI * 1.15, PI * 0.85 if side > 0.0 else PI * 1.85, 10, Color(1, 1, 1, minf(1.0, life * 4.0)), 2.0 * d)
			"shot":
				draw_line(at, to_view(fx.to), fx.color, d)
			"bats":
				for i in 9:
					var a: float = i * 0.7 + life * 6.0
					var bat: Vector2 = at + Vector2(cos(a), sin(a)) * (10.0 + i * 3.0) * d
					var flap: float = 2.0 if (i + int(life * 12.0)) % 2 == 0 else -1.0
					draw_colored_polygon(PackedVector2Array([bat + Vector2(-5, -flap) * d, bat + Vector2(0, 2) * d, bat + Vector2(5, -flap) * d, bat + Vector2(0, -1) * d]), Color("05040a"))


## 커서가 가리킨 적 위의 말풍선: 이름 + 낚아채면 어떻게 되는지
func _draw_tip(unit: DarkUnit, logic: DarkBattleLogic, d: float) -> void:
	var lit: bool = logic.unit_lit(unit)
	var line: String = scene.snatch_preview(unit)
	var color: Color = DarkHud.RED if lit else DarkHud.SILVER
	var u: float = DarkHud.U
	var w: float = maxf(DarkHud.text_width(line), DarkHud.text_width(unit.get_display_name())) + 16.0
	var up: Vector2 = to_view(unit.pos) / u
	var x: float = clampf(up.x - w / 2.0, 4.0, size.x / u - w - 4.0)
	var y: float = up.y - 24.0 * d / u - 34.0
	if y < 50.0:  # 위쪽 표시에 겹치면 아래로
		y = up.y + 20.0 * d / u
	DarkHud.panel(self, x, y, w, 30, color)
	DarkHud.text(self, Vector2(x + w / 2.0, y + 4), unit.get_display_name(), color if lit else DarkHud.INK, "s", 0)
	DarkHud.text(self, Vector2(x + w / 2.0, y + 16), line, DarkHud.INK, "s", 0)
