class_name DarkSkillFx
extends RefCounted
## 스킬 이펙트 (C-227): 영주 스킬 15 · 낚아채기 · 본모습. 보이기만 하고 규칙은 안 바꿈.
## 웹으로 치면 무대 <canvas> 위의 파티클 층: 로직 시그널을 듣고 한 번짜리 (_shots) · 날아가는 것 (_flies)을 쌓고,
## 이어지는 상태 (홀림 · 표식 · 붙듦 …)는 매 프레임 유닛 상태에서 읽음.
## 그림: assets/pixel/battle/fx/ · 장 시간표 DarkFxSheets. 원본과 만드는 법은 art/source/battle_fx/README.md. 그림 1칸 = 인물 도트 1칸

## 낚아채기가 닿는 순간 (C-227): 화면이 멈추는 초 · 흔들리는 초 · 흔들림 (도트, 센 한 방이면 두 배까지) · 적이 밀리는 거리 (무대 칸) · 휘청이는 초
const HIT_STOP: float = 0.06
## 쓰러뜨린 순간 · 불빛 속 한 방은 더 오래 멈춤
const KILL_STOP: float = 0.1
const LIT_STOP: float = 0.13
const SHAKE_SECONDS: float = 0.18
const SHAKE_DOTS: float = 1.5
const REEL: float = 9.0
const REEL_SECONDS: float = 0.42
## 손톱자국 크기: 쓰러뜨리면 한 단계, 불빛 속이면 가장 크게
const CLAWS: Array[String] = ["claw", "claw_2", "claw_3", "claw_4"]
## 본모습 변신 (vamp_in)에서 고치가 터지는 장
const BURST_FRAME: int = 9
## 풀림 (vamp_off)에서 피 껍질이 깨지고 소녀가 나타나는 장
const RETURN_FRAME: int = 10
## 이어지는 상태: [시작 그림, 반복 그림, 끝 그림, 붙는 자리, 늦게 뜨는 초 (한 번짜리 그림이 먼저 보이게)]
const STATES: Dictionary = {
	"rage": ["", "rage_on", "", "foot", 0.0],
	"bless": ["", "bless_on", "", "foot", 0.5],
	"grip": ["grip", "grip_on", "grip_off", "foot", 0.0],
	"puppet": ["puppet", "puppet_on", "puppet_off", "foot", 0.0],
	"lure": ["", "lure_on", "", "head", 0.65],
	"mark": ["", "mark_on", "", "mark", 0.45],
	# 동료 재주: 물러나는 브란의 방패 · 도발당한 적 · 덫에 묶임 · 카스의 사슬 · 잠드는 향
	"guard": ["", "guard_on", "", "foot", 1.2],
	"taunt": ["", "taunt_on", "", "head", 0.35],
	"root": ["", "trap_hold", "", "foot", 1.0],
	"bound": ["", "bound_on", "", "chest", 1.45],
	"drowse": ["", "drowse_on", "", "head", 0.0],
}
## 인물 뒤 (바닥 층)에 그리는 상태
const UNDER: Array[String] = ["rage"]
## 올가미에 끌려가는 초 · 줄이 보이는 초
const PULL_SECONDS: float = 0.24
const ROPE_SECONDS: float = 0.5
## 하늘에 뜨는 그림의 자리 (화면 비율)
const EYE_AT := Vector2(0.5, 0.25)
const MOON_AT := Vector2(0.23, 0.24)
## 줄의 색 [바탕 · 가운데 · 결]: 영주의 올가미 · 카스의 사슬
const ROPE: Array[Color] = [Color("1c0a24"), Color("8a349c"), Color("ff9ad8")]
const CHAIN: Array[Color] = [Color("0f0e14"), Color("5c5f70"), Color("d4d9e6")]
## 화살이 나는 빠르기 (화면 도트 / 초) · 카스가 쫓을 때 잔상 간격 (초)
const ARROW_SPEED: float = 1500.0
const DASH_GAP: float = 0.07
## 내던져진 적의 잔상 간격 (초)
const FLY_GAP: float = 0.03
## 사냥 순서: 칼자국 크기 (보통 손 · 끝 손) · 손마다 기울기를 엇갈리게 · 베는 동안 무대가 어두워지는 초와 빛깔
const CUT_SIZE: Array[float] = [1.3, 1.7]
const CUT_TILT: float = 0.35
const HUNT_SECONDS: float = 0.55
const HUNT_NIGHT := Color(0.03, 0.0, 0.07, 0.62)
const HUNT_SHADE := Color(0.36, 0.2, 0.62)
## 동료 대표 스킬 (큰 그림): 규칙은 이미 들었으니 앞부분을 이만큼 건너뛰고 시작 (초) · 화면이 울리는 때 (그림 시작부터의 초)
const MAW_SKIP: float = 0.3
const MAW_BITE: float = 0.57
const AEGIS_SKIP: float = 0.1
const AEGIS_LAND: float = 0.32
const LOCK_SHUT: float = 0.84
const GATHER_SKIP: float = 0.56
## 세라의 바람 매가 나는 초 (가장 짧게)
const HAWK_SECONDS: float = 0.2
const RED_NIGHT := Color(0.58, 0.04, 0.1, 0.13)

## 엘린의 치료가 붉은빛인가 (서약한 뒤 = 새 이야기 · 구출 전투). 옛 새 게임은 금빛 그대로
var red_light: bool = false
var view: DarkStageView
var clock: float = 0.0
## 한 번짜리: {id, t (음수면 기다리는 중), at: Callable → 화면 자리, under, rot, scale}
var _shots: Array[Dictionary] = []
## 날아가는 것: {id, t, total, from, to, arc}
var _flies: Array[Dictionary] = []
## 유닛 → {상태 이름: 켜진 뒤 지난 초}
var _on: Dictionary = {}
## 이어지는 자리: {zone, t, kind}. zone은 로직이 가진 바로 그 Dictionary
var _zones: Array[Dictionary] = []
## 한 획의 잔상: {pos, face, t}
var _ghosts: Array[Dictionary] = []
## 올가미: {unit, from, t}
var _pull: Dictionary = {}
## 「두 획」의 되돌아오는 획이 기다리는 초 · {from, to, t}
const BACK_SECONDS: float = 0.26
var _back_stroke: Dictionary = {}
## 브란의 외침 {who, foes, t} · 퍼지는 초
const SHOUT_SECONDS: float = 1.1
var _shouts: Array[Dictionary] = []
var _bless_left: float = 0.0
## 멈춤 · 흔들림 (남은 초, 세기) · 휘청이는 적 {유닛: {way, t, power}}
var stop_left: float = 0.0
var _shake_left: float = 0.0
var _shake_power: float = 0.0
var _shake_time: float = SHAKE_SECONDS
var _reel: Dictionary = {}
## 본모습: "" · in (변신) · on · hit (할큄) · off (풀림) + 그 뒤 지난 초
var form: String = ""
var form_t: float = 0.0
var _form_at: Vector2 = Vector2.ZERO
var sfx := Sfx.new()
var _moon_t: float = -1.0
## 지금 쓰는 스킬의 대상 · 「서약의 잔」에 피를 내주는 동료
var _target: DarkUnit = null
var _giver: DarkUnit = null
var _rng := RandomNumberGenerator.new()
## 카스가 묶은 적 (기절이 풀릴 때까지) · 방금 놓은 덫 [{at, t}] · 다음 잔상까지
var _bound: Array[DarkUnit] = []
var _new_traps: Array[Dictionary] = []
var _dash_wait: float = 0.0
var _fly_wait: float = 0.0
## 사냥 순서: 이번에 벤 적 · 무대가 어두운 남은 초
var _cuts: Array[DarkUnit] = []
var _hunt_left: float = 0.0


func _init(p_view: DarkStageView) -> void:
	view = p_view


func listen(logic: DarkBattleLogic) -> void:
	logic.skill_casting.connect(_on_casting)
	logic.skill_used.connect(_on_used)
	logic.stroked.connect(_on_stroked)
	logic.role_used.connect(_on_role)
	logic.bumped.connect(_on_bumped)
	logic.throw_landed.connect(_on_landed)
	logic.walled.connect(_on_walled)
	logic.leash_snapped.connect(func(unit: DarkUnit) -> void:
		shot_on("hunt_smoke", unit, "foot")
		sfx.play("tether", 1.3, 2.0)
		shake(0.9))
	logic.true_form_changed.connect(func(active: bool) -> void:
		if active:
			UiSounds.hush()
			view.lord_pose("reveal")
			sfx.play("bell")
			_form_at = view.lord_at()
			set_form("in")
		elif form != "":
			_form_at = view.lord_at()
			set_form("off")
			sfx.play("bell", 1.35, -6.0))


func clear() -> void:
	_shots.clear()
	_flies.clear()
	_ghosts.clear()
	_cuts.clear()
	_hunt_left = 0.0
	_reel.clear()
	_bound.clear()
	_new_traps.clear()
	_back_stroke = {}
	_shouts.clear()
	_pull = {}
	stop_left = 0.0
	_shake_left = 0.0
	form = "on" if view.battle_logic().true_form_left > 0.0 else ""
	form_t = 0.0


# ── 그림 시트 ─────────────────────────────────────────

static func seconds(id: String) -> float:
	var total: float = 0.0
	for one: float in DarkFxSheets.SHEETS[id][4]:
		total += one
	return total


static func _frame(id: String, t: float, loop: bool) -> int:
	var times: Array = DarkFxSheets.SHEETS[id][4]
	var left: float = fposmod(t, seconds(id)) if loop else t
	for i in times.size():
		left -= float(times[i])
		if left < 0.0:
			return i
	return times.size() - 1


func _paint(id: String, at: Vector2, t: float, loop: bool = true, alpha: float = 1.0, rot: float = 0.0, stretch: Vector2 = Vector2.ONE) -> void:
	var tex: Texture2D = DarkHud.tex("fx/" + id)
	if tex == null or alpha <= 0.0:
		return
	var sheet: Array = DarkFxSheets.SHEETS[id]
	var cell := Vector2(sheet[0], sheet[1])
	var k: float = view.dot() * DarkStageView.HERO_DOT
	view.draw_set_transform(at.round(), rot, stretch * k)
	view.draw_texture_rect_region(tex, Rect2(-Vector2(sheet[2], sheet[3]), cell), Rect2(Vector2(_frame(id, t, loop) * cell.x, 0), cell), Color(1, 1, 1, alpha))
	view.draw_set_transform(Vector2.ZERO)


# ── 쌓기 ──────────────────────────────────────────────

func shot(id: String, at: Callable, delay: float = 0.0, under: bool = false, rot: float = 0.0, stretch: Vector2 = Vector2.ONE) -> void:
	_shots.append({"id": id, "t": -delay, "at": at, "under": under, "rot": rot, "scale": stretch})


## 방금 쌓은 그림이 at초에 이르면 화면이 울림
func _quake(at: float, power: float) -> void:
	_shots[-1]["quake"] = at
	_shots[-1]["power"] = power


## 방금 쌓은 그림이 at초에 이르면 소리가 남
func _ring(at: float, sound: String) -> void:
	_shots[-1]["ring"] = at
	_shots[-1]["sound"] = sound


## 유닛에 붙는 한 번짜리. spot = foot · chest · head
func shot_on(id: String, unit: DarkUnit, spot: String, delay: float = 0.0) -> void:
	shot(id, _at.bind(unit, spot), delay)


func _fly(id: String, from: Vector2, to: Callable, total: float, delay: float = 0.0, arc: float = 0.0) -> void:
	_flies.append({"id": id, "t": -delay, "total": total, "from": from, "to": to, "arc": arc * _px()})


func _px() -> float:
	return view.dot() * DarkStageView.HERO_DOT


func _at(unit: DarkUnit, spot: String) -> Vector2:
	match spot:
		"foot":
			return view.unit_foot(unit)
		"chest":
			return view.chest(unit)
		"mark":  # HP 바 위 (홀림보다 높이)
			return view.unit_top(unit) - Vector2(0, 26.0 * _px())
	return view.unit_top(unit) - Vector2(0, 10.0 * _px())


## 영주 판의 핏방울 줄 (왼쪽 아래)
func blood_row() -> Vector2:
	return Vector2(75.0 * DarkHud.U, view.size.y - 34.0 * DarkHud.U)


func _give_blood(from: Vector2, count: int, delay: float = 0.0) -> void:
	for i in count:
		_fly("blood_fly", from + Vector2(_rng.randf_range(-12, 12), _rng.randf_range(-10, 8)) * _px(), blood_row, 0.55, delay + i * 0.09, 70.0 + i * 24.0)
	_flies[-1]["drain"] = true  # 첫 방울이 닿을 때 피 얻는 소리
	for i in count - 1:
		_flies[-2 - i].erase("drain")


func _lord_chest() -> Vector2:
	return view.foot_at(view.lord_at()) - Vector2(0, 44.0 * _px())


# ── 로직 시그널 ───────────────────────────────────────

## 스킬이 듣기 직전 (불이 아직 켜져 있고 적이 끌려오기 전)
func _on_casting(id: String, target: DarkUnit, spot: Vector2) -> void:
	var logic: DarkBattleLogic = view.battle_logic()
	var d: float = view.dot()
	_target = target
	let_go()
	if id != "dh_stroke" and id != "dh_fang":
		view.lord_pose("cast")
	UiSounds.hush()  # 스킬 버튼: 스킬 소리만
	match id:  # 스킬마다 제 소리 · 제 울림
		"dh_veil":
			sfx.play("veil")
			shake(1.2, 0.5)
		"dh_snuff":
			sfx.play("snuff")
			shake(0.5)
		"dh_whisper", "dh_puppet":
			sfx.play("whisper", 1.0 if id == "dh_whisper" else 0.8)
		"dh_tether":
			sfx.play("tether")
			shake(1.5, 0.25)
		"dh_bless", "dh_frenzy":
			sfx.play("bless", 1.0 if id == "dh_bless" else 0.8)
			shake(0.6, 0.35)
		"dh_dread":
			sfx.play("dread")
			stop_left = KILL_STOP
			shake(2.0, 0.4)
		"dh_oath":
			sfx.play("oath")
		"a2_leash":
			sfx.play("tether", 0.8)
			shot_on("hunt_smoke", target, "foot")
		"a2_wall":
			sfx.play("veil", 0.6)
			shake(1.0, 0.3)
		"dh_mist", "dh_eclipse", "dh_trail", "dh_mark":
			sfx.play("veil", 0.75, -4.0)
	match id:
		"dh_veil":
			var spots: Array[Vector2] = []
			for fire in logic.fires:
				if int(fire.kind) == DarkTypes.Light.CAMPFIRE and not bool(fire.off) and not logic.stage_flag("no_veil"):
					spots.append(view.to_view(fire.pos) - Vector2(0, 10.0 * d))
			for flare in logic.flares:
				if float(flare.delay) <= 0.0:
					spots.append(view.to_view(flare.pos) - Vector2(0, 10.0 * d))
			for unit in logic.stage_units:
				if unit.on_stage() and unit.torch_radius > 0.0 and unit.torch_off <= 0.0:
					spots.append(_torch(unit))
			for p in spots:
				shot("veil", func() -> Vector2: return p, 0.12)
				for i in 6:
					var to: Vector2 = p + Vector2(_rng.randf_range(-40, 40), _rng.randf_range(-34, 26)) * _px()
					_fly("bat_fly", _lord_chest() + Vector2(_rng.randf_range(-30, 30), _rng.randf_range(-30, 30)) * _px(), func() -> Vector2: return to, 0.4, i * 0.03, _rng.randf_range(-40, 60))
		"dh_snuff":
			var found: Dictionary = logic.snuff_target(target, spot)
			var flame: Vector2 = Vector2.ZERO
			if found.has("unit"):
				flame = _torch(found.unit)
			elif found.has("flare"):
				flame = view.to_view(logic.flares[int(found.flare)].pos) - Vector2(0, 10.0 * d)
			shot("snuff", func() -> Vector2: return flame)
			_give_blood(flame, logic.dark.snuff_blood, 0.35)
		"dh_tether":
			shot_on("tether", target, "chest")
		"dh_whisper":
			for i in 5:
				_fly("wisp", _lord_chest(), _at.bind(target, "head"), 0.42, i * 0.07, 50.0 - i * 25.0)
			shot_on("whisper", target, "head", 0.2)
		"dh_fang":
			shot_on("fang", target, "chest")
		"dh_oath":
			_giver = logic.oath_giver(target)
		"dh_dread":
			shot("dread", func() -> Vector2: return view.size * EYE_AT)
		"dh_trail":
			shot("trail", func() -> Vector2: return view.to_view(logic.eye))


## 스킬이 들은 뒤 (새로 생긴 구역 · 표식 · 실이 있음)
func _on_used(id: String) -> void:
	var logic: DarkBattleLogic = view.battle_logic()
	match id:
		"dh_mist":
			_zones.append({"zone": logic.dark_zones.back(), "t": 0.0, "kind": "mist", "sheet": "mist_red"})
		"dh_eclipse":
			_zones.append({"zone": logic.eclipse_zones.back(), "t": 0.0, "kind": "eclipse"})
		"dh_puppet":
			if _target != null and _target.puppet <= 0.0:  # 정예가 버팀: 실이 끊어짐
				shot_on("puppet_off", _target, "foot")
		"dh_mark":
			if logic.orders:
				_hunt_left = logic.dark.order_delay + HUNT_SECONDS  # 찍은 순간부터 어둠에 잠김
			for i in logic.order_queue.size():
				shot_on("mark", logic.order_queue[i], "chest", 0.12 * i)
			for unit in logic.stage_units:
				if _target != null and unit.marked > 0.0 and is_equal_approx(unit.marked, _target.marked):
					shot_on("mark", unit, "chest", 0.0 if unit == _target else 0.22)
					if unit != _target:
						_fly("blood_fly", _at(_target, "chest"), _at.bind(unit, "chest"), 0.24, 0.0, 26.0)
		"dh_bless":
			_bless_left = logic.dark.bless_seconds
			for unit in logic.stage_units:
				if unit.is_ally() and unit.on_stage():
					shot_on("bless", unit, "foot")
		"dh_oath":
			if _giver != null:
				shot_on("oath", _giver, "foot")
				_give_blood(_at(_giver, "foot") - Vector2(0, 104.0 * _px()), logic.dark.oath_blood, 0.7)
	_target = null


## hits -1 = 「두 획」의 되돌아오는 획: 잠깐 뒤에 반대쪽에서 한 번 더
func _on_stroked(from: Vector2, to: Vector2, hits: int) -> void:
	if hits < 0:
		_back_stroke = {"from": from, "to": to, "t": BACK_SECONDS}
		return
	_slash(from, to, hits, 1.0)


func _slash(from: Vector2, to: Vector2, hits: int, pitch: float) -> void:
	sfx.play("stroke", pitch)
	if hits > 0:
		sfx.play("thud", 0.9)
		shake(0.7)
	var a: Vector2 = view.to_view(from)
	var b: Vector2 = view.to_view(to)
	var turn: float = (b - a).angle()
	var left: bool = b.x < a.x  # 왼쪽으로 그으면 위아래를 뒤집어 핏방울이 아래로 떨어지게
	shot("stroke", func() -> Vector2: return a, 0.0, false, turn, Vector2(maxf(a.distance_to(b) / _px(), 20.0) / 340.0, -1.0 if left else 1.0))
	for i in 5:
		_ghosts.append({"pos": from.lerp(to, i / 5.0), "face": -1 if left else 1, "t": -i * 0.03})
	view.lord_dash(to, -1.0 if left else 1.0)


## 불빛 안에서 낚아채거나 포로로 잡으면 지닌 피가 없음
func on_snatch(target: DarkUnit, lit: bool, killed: bool, lord_pos: Vector2) -> void:
	var fang: bool = _target == target  # 「남김없이」는 손톱 대신 송곳니
	var held: float = 1.0 if lit else (0.45 if killed else 0.0)  # 한 방의 무게
	var way: Vector2 = (target.pos - lord_pos).normalized()
	let_go()
	if not fang:
		var size: int = 3 if lit else (2 if killed else 1)
		if form != "":
			size = CLAWS.size() - 1
			set_form("hit")
		var mirror := Vector2(-1.0 if way.x < 0.0 else 1.0, 1.0)  # 피는 맞은 쪽으로 튐
		shot(CLAWS[size], _at.bind(target, "chest"), -0.05, false, 0.0, mirror)
		if form != "":
			shot(CLAWS[2], _at.bind(target, "chest"), 0.07, false, 0.0, Vector2(-mirror.x, 1.0))  # 본모습: 두 손으로
		if lit:
			shot("lit_burst", _at.bind(target, "chest"))
	stop_left = LIT_STOP if lit else (KILL_STOP if killed else HIT_STOP)
	shake(1.0 + held)
	_reel[target] = {"way": way, "t": 0.0, "power": 1.0 + held * 0.8}
	sfx.play("claw", 1.0 - held * 0.2, held * 3.0)
	sfx.play("thud", 1.0 - held * 0.25, held * 4.0)
	if (not lit or killed) and not target.subdued and view.battle_logic().has_blood(target):
		_give_blood(_at(target, "chest"), 2 if killed else 1, 0.08)


## 사냥 순서의 한 손: 그림자로 찢어져 사라졌다가 적을 지나친 자리에 나타나고, 얇은 칼자국만 남음. 끝 손은 엇갈려 두 번 긋고, 앞에서 벤 적들의 상처까지 한꺼번에 터짐
func on_order_cut(target: DarkUnit, from: Vector2, to: Vector2, lit: bool, killed: bool) -> void:
	var logic: DarkBattleLogic = view.battle_logic()
	var last: bool = logic.order_last
	if logic.order_done == 0:
		_cuts.clear()
	var left: bool = to.x < from.x
	if logic.order_done > 0:
		shot("hunt_smoke", func() -> Vector2: return view.foot_at(from))
	for i in 5:
		_ghosts.append({"pos": from.lerp(to, (i + 1) / 6.0), "face": -1 if left else 1, "t": 0.12 - i * 0.012, "tint": HUNT_SHADE})
	if last and logic.lord_exposed <= 0.0:  # 어둠 속이면 그대로 사라짐
		shot("hunt_smoke", func() -> Vector2: return view.foot_at(to), 0.45)
	var turn: float = (view.to_view(to) - view.to_view(from)).angle() + CUT_TILT * (1.0 if logic.order_done % 2 == 0 else -1.0)
	_cut_line(target, turn, CUT_SIZE[1] if last else CUT_SIZE[0], 0.0)
	if last:
		_cut_line(target, turn + PI * 0.4, CUT_SIZE[1], 0.07)
		for unit in _cuts:
			if unit != target and unit.on_stage():
				shot_on("gash", unit, "chest", 0.16)
				_reel[unit] = {"way": Vector2(0.0, -0.6), "t": 0.0, "power": 0.6}
	shot_on("gash", target, "chest", 0.05)
	if lit:
		shot("lit_burst", _at.bind(target, "chest"))
	_cuts.append(target)
	_reel[target] = {"way": (to - from).normalized(), "t": 0.0, "power": 1.5 if last else 0.8}
	_hunt_left = HUNT_SECONDS
	stop_left = LIT_STOP if last else HIT_STOP * 0.6
	shake(1.8 if last else 0.6)
	sfx.play("stroke", 0.85 if last else 1.1 + 0.15 * logic.order_done, 2.0 if last else 0.0)
	if last:
		sfx.play("thud", 0.75, 3.0)
	if killed and not target.subdued and logic.has_blood(target):
		_give_blood(_at(target, "chest"), 2, 0.08)


## 적의 가슴을 가운데로 지나는 한 줄
func _cut_line(target: DarkUnit, turn: float, big: float, wait: float) -> void:
	shot("hunt_cut", _at.bind(target, "chest"), wait, false, turn, Vector2(big, -big if cos(turn) < 0.0 else big))


## 한 획이 적에게 닿음 (장면의 hit에서)
func on_stroke_hit(unit: DarkUnit, back: bool = false) -> void:
	if back:  # 되돌아오는 획: 그 획이 지나갈 때 반대로 기운 상처
		shot("gash", _at.bind(unit, "chest"), BACK_SECONDS + 0.05, false, 0.0, Vector2(-1.25, 1.25))
		return
	shot_on("gash", unit, "chest", 0.05)
	_reel[unit] = {"way": Vector2(0.0, -0.6), "t": 0.0, "power": 0.7}


## 내던지기: 부딪힐 때마다 터지고, 날아온 쪽으로 밀리고, 잠깐 멈춤. 여럿일수록 세게 · 높은 소리로
func _on_bumped(other: DarkUnit, way: Vector2, count: int) -> void:
	shot_on("bump", other, "chest")
	_reel[other] = {"way": way, "t": 0.0, "power": 1.6}
	stop_left = HIT_STOP
	shake(1.0 + 0.4 * minf(count, 4.0))
	sfx.play("thud", 0.9 + 0.12 * minf(count, 4.0), 2.0)


## 검은 울타리에 막힘: 날아와 부딪히면 크게 터지고, 걸어와 닿으면 툭 밀려남
func _on_walled(unit: DarkUnit, way: Vector2, slam: bool) -> void:
	_reel[unit] = {"way": -way, "t": 0.0, "power": 1.8 if slam else 0.8}
	sfx.play("thud", 0.65 if slam else 1.0, 4.0 if slam else -2.0)
	if slam:
		shot_on("bump", unit, "chest")
		stop_left = KILL_STOP
		shake(2.0)


func _on_landed(unit: DarkUnit, hits: int) -> void:
	shot_on("land", unit, "foot")
	sfx.play("thud", 0.7, 1.0 if hits > 0 else -3.0)
	shake(0.7)


func shake(power: float, seconds_long: float = SHAKE_SECONDS) -> void:
	_shake_left = seconds_long
	_shake_time = seconds_long
	_shake_power = power


func _torch(unit: DarkUnit) -> Vector2:
	var who: DarkActor = view.actor(unit)
	if who != null:  # 적 그림 (C-229): 앞손에 든 횃불의 불꽃
		return view.unit_foot(unit) + Vector2(23.0 * who.face, -80.0) * _px()
	return view.to_view(view.seat(unit)) + Vector2(9.0, -9.0) * view.dot()


# ── 동료 재주 (C-227 ②) ────────────────────────────────

func _on_role(unit: DarkUnit, kind: String, info: Dictionary) -> void:
	var target: DarkUnit = info.get("target")
	match kind:
		"trap":  # 하겐: 덫을 던져 놓음
			var spot: Vector2 = info.at
			_new_traps.append({"at": spot, "t": 0.0})
			_fly("trap_fly", view.chest(unit), func() -> Vector2: return view.foot_at(spot), 0.28, 0.0, 34.0)
			shot("trap_set", func() -> Vector2: return view.foot_at(spot), 0.26, true)
		"snap":
			var at: Vector2 = info.at
			if info.branch == "a":
				shot("trap_snap", func() -> Vector2: return view.foot_at(at))
				_ring(0.0, "trap")
			else:  # 땅이 갈라지며 거대한 쇠 턱이 문다
				shot("maw", func() -> Vector2: return view.foot_at(at), -MAW_SKIP)
				_quake(MAW_BITE, 1.3)
				_ring(MAW_BITE, "trap")
				_reel[target] = {"way": Vector2(0.0, -0.5), "t": 0.0, "power": 0.8}
			if info.branch == "a":  # 길들인 이빨: 늑대 혼이 어둠 쪽에서 물고 끌어감
				var way: Vector2 = target.pos - (info.from as Vector2)
				_reel.erase(target)
				_pull = {"unit": target, "from": info.from, "t": 0.0}  # 줄 없이 미끄러지기만
				shot("trap_wolf", _at.bind(target, "foot"), 0.0, false, 0.0, Vector2(-1.0 if way.x > 0.0 else 1.0, 1.0))
			elif info.branch == "b":  # 터지는 덫
				shot("trap_blast", func() -> Vector2: return view.foot_at(at), MAW_BITE - MAW_SKIP)
		"pull":  # 브란: 외침이 불빛 쪽으로
			var side: float = -1.0 if target.pos.x < unit.pos.x else 1.0
			shot("aegis_back", _at.bind(unit, "foot"), -AEGIS_SKIP, true)
			_quake(AEGIS_LAND, 1.4)
			_ring(AEGIS_LAND, "shield")
			shot("aegis", _at.bind(unit, "foot"), -AEGIS_SKIP, false, 0.0, Vector2(side, 1.0))
			_shouts.append({"who": unit, "foes": info.get("all", [target]), "t": 0.0})
			stop_left = HIT_STOP
			shake(2.2, 0.45)
			sfx.play("thud", 0.55, 5.0)
			sfx.play("horn", 0.6, 1.0)
			view.scene.show_float(view.seat(unit) + Vector2(0, -46), "이리 와라!", Color("ffcf6a"), 1.2)
			for foe: DarkUnit in info.get("all", [target]):  # 도발당한 적은 모두 움찔하고 브란 쪽으로 쏠림
				_reel[foe] = {"way": (unit.pos - foe.pos).normalized(), "t": 0.0, "power": 1.4}
				shot_on("bump", foe, "chest", 0.12)
		"torch":  # 세라: 횃불을 쏴 떨어뜨림
			var flame: Vector2 = _torch(target)
			var hit: float = _hawk(unit, func() -> Vector2: return flame)
			shot("gale", func() -> Vector2: return flame, hit)
			_quake(0.0, 0.9)
			if info.branch == "b":
				shot_on("expose", target, "chest", hit + 0.3)
		"douse":  # 젖은 화살: 모닥불
			var fire: Vector2 = view.to_view(info.at) - Vector2(0, 6.0 * view.dot())
			shot("splash", func() -> Vector2: return fire, _hawk(unit, func() -> Vector2: return fire))
			_ring(0.0, "douse")
		"flare":  # 날아오는 추적자의 횃불을 떨굼
			var air: Vector2 = view.to_view(info.at) - Vector2(0, 30.0 * view.dot())
			shot("torch_hit", func() -> Vector2: return air, _hawk(unit, func() -> Vector2: return air))
		"grab":  # 카스: 덮쳐서 사슬로 묶음
			shot_on("execute", target, "chest")  # 다섯 번 베고 사슬 · 자물쇠
			_quake(LOCK_SHUT, 1.4)
			shake(0.6)
			if not _bound.has(target):
				_bound.append(target)
			if info.branch == "a":  # 남의 목: 어둠으로 끌고 옴
				_pull = {"unit": target, "from": info.from, "t": 0.0, "rope": CHAIN}
			elif info.branch == "b":  # 빚 독촉
				shot_on("coins", target, "foot", 0.12)
		"aid":  # 엘린
			shot(_elin("rose_back"), _at.bind(target, "foot"), 0.0, true)  # 장미창 후광은 인물 뒤
			shot_on(_elin("rose"), target, "foot")
			if target != unit:
				_fly(_elin("ember"), view.chest(unit), _at.bind(target, "chest"), 0.3, 0.0, 40.0)
		"revive":
			if red_light:
				shot("revive_back_red", _at.bind(target, "foot"), 0.0, true)
			shot_on(_elin("revive"), target, "foot")
		"incense":
			var side: float = -1.0 if (info.zone.pos as Vector2).x < unit.pos.x else 1.0
			shot("censer", _at.bind(unit, "foot"), 0.0, false, 0.0, Vector2(side, 1.0))
			var goal: Vector2 = view.to_view(info.zone.pos)
			for i in 6:
				_fly("puff_fly", view.chest(unit), func() -> Vector2: return goal + Vector2((i - 2.5) * 16.0, (i % 3 - 1) * 14.0) * _px(), 0.55, 0.16 + i * 0.05, 40.0 + i * 8.0)
			_zones.append({"zone": info.zone, "t": -0.45, "kind": "mist", "sheet": "incense"})


## 화살 한 대: 활에서 to까지 곧게. 닿기까지의 초를 돌려줌
func _loose(id: String, from: Vector2, to: Callable) -> float:
	var total: float = clampf(from.distance_to(to.call()) / _px() / ARROW_SPEED, 0.06, 0.24)
	_fly(id, from, to, total)
	_flies[-1]["straight"] = true
	return total


## 세라의 바람 매: 활 앞에 바람이 모였다 터지고, 화살이 매가 되어 낢. 닿기까지의 초를 돌려줌
func _hawk(unit: DarkUnit, to: Callable) -> float:
	var side: float = -1.0 if (to.call() as Vector2).x < view.unit_foot(unit).x else 1.0
	var bow: Vector2 = view.unit_foot(unit) + Vector2(42.0 * side, -55.0) * _px()
	shot("gather", func() -> Vector2: return bow, -GATHER_SKIP)
	var total: float = maxf(_loose("hawk", bow, to), HAWK_SECONDS)
	_flies[-1]["total"] = total
	sfx.play("bow")
	return total


## 엘린의 빛: 서약한 뒤로는 붉은 그림 (C-259 5장 · C-262)
func _elin(id: String) -> String:
	return id + "_red" if red_light else id


## 원거리 기본 공격 (장면의 hit에서): 화살 · 엘린은 향로의 불티
func arrow(by: DarkUnit, at: DarkUnit) -> void:
	var who: DarkActor = view.actor(by)
	var id: String = "arrow_foe" if not by.is_ally() else "arrow"
	if who != null and who.id == "sera":
		id = "arrow_teal"
	elif who != null and who.id == "elin":
		id = _elin("ember")
	shot_on("pierce", at, "chest", _loose(id, view.chest(by, 30.0), _at.bind(at, "chest")))
	if id.begins_with("arrow"):  # 엘린의 불티는 활이 아님
		sfx.play("bow")
		_ring(0.0, "arrow")


## 바닥에 놓인 덫 (DarkStageView._draw_ground가 부름). 놓이는 중이면 trap_set이 대신 그림
func draw_trap(trap: Dictionary) -> void:
	for one in _new_traps:
		if (one.at as Vector2).is_equal_approx(trap.pos):
			return
	_paint("trap_on", view.foot_at(trap.pos), clock + (trap.pos as Vector2).x * 0.01)


# ── 시간 ──────────────────────────────────────────────

## 올가미에 끌려오는 동안의 보이는 자리 (규칙에서는 이미 옮겨짐)
func seen_pos(unit: DarkUnit) -> Vector2:
	if _reel.has(unit):  # 휘청임: 확 밀렸다가 좌우로 비틀거리며 돌아옴
		var hit: Dictionary = _reel[unit]
		var u: float = float(hit.t) / REEL_SECONDS
		var back: float = (1.0 - u) * (1.0 - u) * minf(u / 0.08 + 0.45, 1.0)
		return unit.pos + ((hit.way as Vector2) * back + Vector2(0.0, 0.0 if u < 0.1 else sin(u * 20.0) * 0.28 * (1.0 - u))) * REEL * float(hit.power)
	if _pull.is_empty() or _pull.unit != unit:
		return unit.pos
	return (_pull.from as Vector2).lerp(unit.pos, ease(clampf(float(_pull.t) / PULL_SECONDS, 0.0, 1.0), 2.4))


## 멈춤 · 흔들림은 전투 시간이 아니라 실제 시간으로. 이번 프레임에 [전투가 흐를 초, 그림이 흐를 초]를 돌려줌 (장면이 매 프레임 부름, 일시정지면 flow = 0)
func pace(delta: float, flow: float) -> Array[float]:
	_shake_left = maxf(_shake_left - delta, 0.0)  # 전투가 끝나거나 멈춰도 흔들림은 잦아듦
	if flow <= 0.0:
		return [0.0, 0.0]
	if stop_left > 0.0:  # 맞는 순간: 모두 멈춤
		stop_left -= delta
		return [0.0, 0.0]
	if form == "in":  # 변신하는 동안: 전투는 멈추고 그림만 (본모습 8초를 안 깎아 먹게)
		return [0.0, delta]
	return [flow, flow]


## 무대 전체의 흔들림 (화면 픽셀, 도트 단위로 끊음)
func shake_offset() -> Vector2:
	if _shake_left <= 0.0 or not GameSettings.now.fx_shake:
		return Vector2.ZERO
	var fade: float = _shake_left / _shake_time
	var beat: float = (_shake_time - _shake_left) * 70.0
	return (Vector2(cos(beat), sin(beat * 1.3) * 0.7) * SHAKE_DOTS * _shake_power * fade * 2.0).round() * 0.5 * view.dot()


## 풀리는 도중에 영주가 다시 움직임 (낚아챔 · 스킬): 남은 이펙트는 그 자리에서 마저 흩어지고 소녀는 바로 나섬
func let_go() -> void:
	if form != "off":
		return
	var at: Vector2 = _form_at
	shot("vamp_off", func() -> Vector2: return view.foot_at(at), -form_t, false, 0.0, Vector2(view.lord_face(), 1.0))
	set_form("")


func set_form(to: String) -> void:
	form = to
	form_t = 0.0


func _tick_form(dt: float) -> void:
	if form == "":
		return
	var before: float = form_t
	form_t += dt
	match form:
		"in":
			var burst: float = 0.0
			for i in BURST_FRAME:
				burst += float(DarkFxSheets.SHEETS["vamp_in"][4][i])
			if before < burst and form_t >= burst:
				shake(2.6, 0.5)
				stop_left = HIT_STOP
			if form_t >= seconds("vamp_in"):
				set_form("on")
		"hit":
			if form_t >= seconds("vamp_hit") - _hit_from():
				set_form("on")
		"off":
			var back: float = 0.0
			for i in RETURN_FRAME:
				back += float(DarkFxSheets.SHEETS["vamp_off"][4][i])
			if before < back and form_t >= back:  # 껍질이 깨지고 지친 소녀가 남음
				shake(1.0, 0.25)
				view.lord_spent(_form_at)
			if form_t >= seconds("vamp_off"):
				set_form("")


## 할큄은 닿는 장 (2)부터
func _hit_from() -> float:
	return float(DarkFxSheets.SHEETS["vamp_hit"][4][0]) + float(DarkFxSheets.SHEETS["vamp_hit"][4][1])


## 본모습일 때의 영주 (DarkStageView._draw_lord가 부름). 그렸으면 true = 소녀는 안 그림
func draw_form(at: Vector2, face: int) -> bool:
	if form == "":
		return false
	var foot: Vector2 = view.foot_at(at)
	var turn := Vector2(face, 1.0)
	match form:
		"in":
			_paint("vamp_in", foot, form_t, false, 1.0, 0.0, turn)
		"hit":
			_paint("vamp_hit", foot, form_t + _hit_from(), false, 1.0, 0.0, turn)
		"off":
			_paint("vamp_off", foot, form_t, false, 1.0, 0.0, turn)
		_:
			_paint("vamp_on", foot, form_t, true, 1.0, 0.0, turn)
	return true


## 소녀가 아직 (변신 앞부분) · 다시 (풀린 뒤) 보이는가
func girl_shows() -> bool:
	return form == "" or (form == "in" and _frame("vamp_in", form_t, false) < 6) or (form == "off" and _frame("vamp_off", form_t, false) >= RETURN_FRAME)


## 영주가 본모습으로 서 있는 자리 (변신하는 동안은 고정)
func form_spot() -> Vector2:
	return _form_at


func advance(dt: float) -> void:
	var logic: DarkBattleLogic = view.battle_logic()
	clock += dt
	_tick_form(dt)
	for unit: DarkUnit in _reel.keys():
		_reel[unit].t = float(_reel[unit].t) + dt
		if float(_reel[unit].t) >= REEL_SECONDS:
			_reel.erase(unit)
	if not _back_stroke.is_empty():
		_back_stroke.t = float(_back_stroke.t) - dt
		if float(_back_stroke.t) <= 0.0:
			var line: Dictionary = _back_stroke
			_back_stroke = {}
			_slash(line.from, line.to, 1, 1.25)
	for wave in _shouts:
		wave.t = float(wave.t) + dt
	_shouts.assign(_shouts.filter(func(o: Dictionary) -> bool: return float(o.t) < SHOUT_SECONDS))
	_bless_left = maxf(_bless_left - dt, 0.0)
	_hunt_left = maxf(_hunt_left - dt, 0.0)
	if logic.frenzy_left <= 0.0 and _moon_t >= 0.0:  # 붉은 달이 핏방울과 박쥐로 흩어짐
		shot("frenzy_off", func() -> Vector2: return view.size * MOON_AT, 0.0, true)
	_moon_t = (maxf(_moon_t, 0.0) + dt) if logic.frenzy_left > 0.0 else -1.0
	for one in _shots:
		one.t = float(one.t) + dt
		if one.has("quake") and float(one.t) >= float(one.quake):
			one.erase("quake")
			shake(one.power)
		if one.has("ring") and float(one.t) >= float(one.ring):
			one.erase("ring")
			sfx.play(one.sound)
	_shots.assign(_shots.filter(func(o: Dictionary) -> bool: return float(o.t) < seconds(o.id)))
	for one in _flies:
		one.t = float(one.t) + dt
		if one.has("drain") and float(one.t) >= float(one.total) * 0.75:
			one.erase("drain")
			sfx.play("drain")
	_flies.assign(_flies.filter(func(o: Dictionary) -> bool: return float(o.t) < float(o.total)))
	for one in _ghosts:
		one.t = float(one.t) + dt
	_ghosts.assign(_ghosts.filter(func(o: Dictionary) -> bool: return float(o.t) < 0.4))
	for one in _new_traps:
		one.t = float(one.t) + dt
	_new_traps.assign(_new_traps.filter(func(o: Dictionary) -> bool: return float(o.t) < 0.26 + seconds("trap_set")))
	_bound.assign(_bound.filter(func(u: DarkUnit) -> bool: return u.on_stage() and u.has_status(BattleTypes.Status.STUN)))
	_dash_wait -= dt
	var dash: bool = _dash_wait <= 0.0
	if dash:
		_dash_wait = DASH_GAP
	_fly_wait -= dt
	var trail: bool = _fly_wait <= 0.0
	if trail:
		_fly_wait = FLY_GAP
	for one in _zones:
		one.t = float(one.t) + dt
	_zones.assign(_zones.filter(func(o: Dictionary) -> bool: return float(o.zone.life) > 0.0001))
	if not _pull.is_empty():
		_pull.t = float(_pull.t) + dt
		if float(_pull.t) > ROPE_SECONDS:
			_pull = {}
	for unit in logic.stage_units:
		var here: bool = unit.on_stage() and unit.entered
		_state(unit, "lure", here and unit.lured > 0.0, dt)
		_state(unit, "puppet", here and unit.puppet > 0.0, dt)
		_state(unit, "mark", here and unit.marked > 0.0, dt)
		_state(unit, "grip", here and unit.shrouded > 0.0, dt)
		_state(unit, "bless", here and unit.is_ally() and _bless_left > 0.0 and unit.haste > 0.0, dt)
		_state(unit, "guard", here and unit.pulling > 0.0, dt)
		_state(unit, "taunt", here and unit.taunt_left > 0.0, dt)
		_state(unit, "root", here and unit.rooted > 0.0, dt)
		_state(unit, "bound", here and _bound.has(unit), dt)
		_state(unit, "drowse", here and not unit.is_ally() and logic.dark_zones.any(func(z: Dictionary) -> bool: return z.has("slow") and unit.pos.distance_to(z.pos) < float(z.radius)), dt)
		if here and (dash and unit.grab_target != null or trail and unit.fly != Vector2.ZERO):  # 카스가 쫓는 동안 · 내던져져 나는 동안: 보랏빛 잔상
			var who: DarkActor = view.actor(unit)
			if who != null:
				_ghosts.append({"pos": who.shown, "face": who.face, "t": 0.0, "tex": who.tex, "src": who.source(true)})
		_state(unit, "rage", here and unit.is_ally() and logic.frenzy_left > 0.0, dt)


func _state(unit: DarkUnit, key: String, on: bool, dt: float) -> void:
	if not _on.has(unit):
		_on[unit] = {}
	var mine: Dictionary = _on[unit]
	if on:
		mine[key] = float(mine.get(key, -dt)) + dt
	elif mine.has(key):
		mine.erase(key)
		if STATES[key][2] != "":
			shot_on(STATES[key][2], unit, STATES[key][3])


# ── 그리기 (DarkStageView._draw가 부름) ─────────────────

## 바닥 층: 인물 뒤
func draw_under() -> void:
	var logic: DarkBattleLogic = view.battle_logic()
	if _moon_t >= 0.0:  # 붉은 밤
		var fade: float = clampf(logic.frenzy_left / 0.6, 0.0, 1.0)  # 화면의 붉은 기만 옅어짐
		view.draw_rect(Rect2(Vector2.ZERO, view.size), Color(RED_NIGHT, RED_NIGHT.a * minf(_moon_t / 0.5, 1.0) * fade))
		var rise: float = seconds("frenzy")
		_paint("frenzy" if _moon_t < rise else "frenzy_on", view.size * MOON_AT, _moon_t if _moon_t < rise else _moon_t - rise)
	if _hunt_left > 0.0:  # 사냥 순서: 베는 동안 무대가 어둠에 잠김
		view.draw_rect(Rect2(Vector2.ZERO, view.size), Color(HUNT_NIGHT, HUNT_NIGHT.a * minf(_hunt_left / 0.3, 1.0)))
	if form == "off" and form_t < 0.6:  # 풀림: 화면의 붉은 기가 빠져나감
		view.draw_rect(Rect2(Vector2.ZERO, view.size), Color(RED_NIGHT, RED_NIGHT.a * 1.6 * (1.0 - form_t / 0.6)))
	for zone in logic.dark_zones:  # 붉은 자국이 남긴 어둠 (반지름으로 가려냄)
		if is_equal_approx(float(zone.radius), logic.dark.trail_width / 2.0):
			_paint("stain", view.to_view(zone.pos), clock + float(zone.pos.x) * 0.013, true, clampf(float(zone.life) / 0.8, 0.0, 1.0))
	draw_walls(logic.walls)
	for unit in logic.stage_units:
		if unit.on_stage() and unit.leash > 0.0:
			_paint("leash_peg", view.foot_at(unit.leash_spot), clock, true, clampf(unit.leash / 0.4, 0.0, 1.0), 0.0, Vector2(1.5, 1.5))
	_draw_mist(0)
	_draw_states(true)
	_draw_shots(true)
	for ghost in _ghosts:
		if ghost.has("tex"):
			view.draw_set_transform(view.foot_at(ghost.pos), 0.0, Vector2(_px() * float(ghost.face), _px()))
			view.draw_texture_rect_region(ghost.tex, Rect2(-DarkActor.FOOT, DarkActor.CELL), ghost.src, Color(0.42, 0.32, 0.72, 0.5 * (1.0 - float(ghost.t) / 0.4)))
			view.draw_set_transform(Vector2.ZERO)
		elif float(ghost.t) >= 0.0:
			view.draw_ghost(ghost.pos, int(ghost.face), Color(ghost.get("tint", Color(0.85, 0.12, 0.2)) as Color, 0.55 * (1.0 - float(ghost.t) / 0.4)))


## 브란의 외침: 땅을 타고 퍼지는 금빛 고리 셋 + 도발당한 적에게서 브란에게로 빨려 오는 불티 줄
func _draw_shouts() -> void:
	var px: float = _px()
	for wave in _shouts:
		var who: DarkUnit = wave.who
		var foot: Vector2 = view.unit_foot(who)
		var t: float = float(wave.t)
		var far: float = view.battle_logic().dark.pull_reach * DarkStageView.K * view.dot()
		for i in 3:
			var u: float = clampf((t - i * 0.14) / 0.6, 0.0, 1.0)
			if u <= 0.0 or u >= 1.0:
				continue
			var grow: float = 1.0 - pow(1.0 - u, 2.5)
			view.draw_set_transform(foot, 0.0, Vector2(1.0, 0.45))
			view.draw_arc(Vector2.ZERO, far * grow, 0.0, TAU, 64, Color(1.0, 0.62, 0.2, 0.35 * (1.0 - u)), 16.0 * px * (1.0 - u) + 2.0)
			view.draw_arc(Vector2.ZERO, far * grow, 0.0, TAU, 64, Color(1.0, 0.88, 0.5, 0.9 * (1.0 - u)), 3.0 * px)
			view.draw_set_transform(Vector2.ZERO)
		for foe: DarkUnit in wave.foes:
			if not foe.on_stage():
				continue
			var a: Vector2 = view.chest(foe)
			var b: Vector2 = view.chest(who)
			var left: float = clampf((SHOUT_SECONDS - t) / 0.3, 0.0, 1.0)
			view.draw_line(a, b, Color(1.0, 0.55, 0.15, 0.25 * left), 5.0 * px)
			for k in 7:
				var u: float = fposmod(t * 1.8 + k / 7.0, 1.0)
				view.draw_circle(a.lerp(b, u) - Vector2(0, sin(u * PI) * 14.0 * px), (3.5 - 2.0 * u) * px, Color(1.0, 0.8, 0.4, left * (1.0 - u * 0.5)))


## 인물 앞 층 (HP 바 · 이름은 이 위)
func draw_over() -> void:
	var logic: DarkBattleLogic = view.battle_logic()
	_draw_shouts()
	_draw_mist(1)
	_draw_rope()
	for unit in logic.stage_units:
		if unit.on_stage() and unit.leash > 0.0:
			_draw_leash(unit, logic.dark.leash_length)
	_draw_states(false)
	for one in _zones:
		if one.kind == "eclipse":
			_draw_eclipse(one)
	_draw_shots(false)
	for one in _flies:
		if float(one.t) >= 0.0:
			var u: float = float(one.t) / float(one.total)
			var to: Vector2 = (one.to as Callable).call()
			if one.has("straight"):  # 화살: 곧게, 날아가는 쪽을 봄
				_paint(one.id, (one.from as Vector2).lerp(to, u), float(one.t), true, 1.0, (to - (one.from as Vector2)).angle(), Vector2(1.0, -1.0 if to.x < (one.from as Vector2).x else 1.0))  # 왼쪽으로 날 때 매가 뒤집히지 않게
				continue
			var at: Vector2 = (one.from as Vector2).lerp(to, u * u * (3.0 - 2.0 * u)) - Vector2(0, sin(u * PI) * float(one.arc))
			_paint(one.id, at, float(one.t), true, clampf((1.0 - u) * 6.0, 0.0, 1.0))
	if logic.trail_left > 0.0:  # 붉은 자국이 켜진 동안: 커서의 눈 아래로 피가 떨어짐
		for i in 3:
			var u: float = fposmod(clock * 1.3 + i / 3.0, 1.0)
			_paint("blood_fly", view.to_view(logic.eye) + Vector2((i - 1) * 9.0, u * u * 40.0 - 14.0) * _px(), clock, true, minf(1.0, (1.0 - u) * 3.0))
	if logic.true_form_left > 0.0:  # 본모습 동안: 커서 둘레를 도는 박쥐
		var show: float = clampf(logic.true_form_left / 0.6, 0.0, 1.0)
		for i in 7:
			var a: float = clock * 2.4 + i * TAU / 7.0
			_paint("bat_fly", view.to_view(logic.eye) + Vector2(cos(a) * (46.0 + 8.0 * sin(clock * 3.0 + i)), sin(a) * 26.0 - 14.0) * _px(), clock + i * 0.07, true, show)


## 변신: 적도 동료도 어둠에 잠기고, 등 뒤에 붉은 달을 진 영주만 빛남
func draw_change() -> void:
	if form != "in":
		return
	var into: float = clampf(form_t / 0.35, 0.0, 1.0) * clampf((seconds("vamp_in") - form_t) / 0.4, 0.0, 1.0)
	var all := Rect2(Vector2.ZERO, view.size)
	view.draw_rect(all, Color(0.06, 0.0, 0.03, 0.78 * into))
	var up: float = seconds("frenzy")
	_paint("frenzy" if form_t < up else "frenzy_on", view.foot_at(_form_at) - Vector2(0, 66.0 * _px()), form_t if form_t < up else form_t - up, true, into)
	view.draw_lord()
	if _frame("vamp_in", form_t, false) == BURST_FRAME:  # 고치가 터지는 한 장: 옅은 섬광
		view.draw_rect(all, Color(1.0, 0.75, 0.72, 0.28))


func _draw_shots(under: bool) -> void:
	for one in _shots:
		if bool(one.under) == under and float(one.t) >= 0.0:
			_paint(one.id, (one.at as Callable).call(), one.t, false, 1.0, one.rot, one.scale)


func _draw_states(under: bool) -> void:
	for unit: DarkUnit in _on:
		for key: String in _on[unit]:
			if UNDER.has(key) != under:
				continue
			var t: float = float(_on[unit][key]) - float(STATES[key][4])
			if t < 0.0:
				continue
			var first: String = STATES[key][0]
			var at: Vector2 = _at(unit, STATES[key][3])
			if first != "" and t < seconds(first):
				_paint(first, at, t, false)
			else:
				_paint(STATES[key][1], at, t if first == "" else t - seconds(first))


## 밤안개: 가운데에서 퍼져 나와 천천히 도는 안개 덩이. layer 0 = 인물 뒤 · 1 = 앞 (옅게)
func _draw_mist(layer: int) -> void:
	for one in _zones:
		if one.kind != "mist" or float(one.t) < 0.0:
			continue
		var t: float = one.t
		var r: float = float(one.zone.radius) * DarkStageView.K * view.dot()
		var spread: float = 1.0 - pow(1.0 - minf(t / 0.6, 1.0), 3.0)
		var alpha: float = clampf(float(one.zone.life) / 0.9, 0.0, 1.0) * minf(t / 0.2, 1.0) * (0.95 if layer == 0 else 0.6)
		for i in 12:
			if i % 2 != layer:
				continue
			var a: float = i * 2.4 + t * 0.16 * (1.0 if i % 4 < 2 else -1.0)
			var far: float = (0.2 + 0.52 * fposmod(i * 0.37, 1.0)) * r * spread
			_paint(one.get("sheet", "mist"), view.to_view(one.zone.pos) + Vector2(cos(a) * far, sin(a) * far), t + i * 0.21, true, alpha, 0.0, Vector2(-1.0 if i % 3 == 0 else 1.0, 1.0))


## 달 가리기: 구역 위에 뜬 검은 달 + 둘레를 도는 어둠 조각
func _draw_eclipse(one: Dictionary) -> void:
	var t: float = one.t
	var alpha: float = clampf(float(one.zone.life) / 0.7, 0.0, 1.0)
	var at: Vector2 = view.to_view(one.zone.pos)
	var r: float = float(one.zone.radius) * DarkStageView.K * view.dot()
	var rise: float = seconds("eclipse")
	for i in 16:
		var a: float = i * TAU / 16.0 + t * 0.35
		_paint("mote", at + Vector2(cos(a), sin(a)) * r * minf(t / 0.4, 1.0), t + i * 0.17, true, alpha)
	var moon: Vector2 = at - Vector2(0, r * 0.62 + sin(t * 1.6) * 2.0 * _px())
	_paint("eclipse" if t < rise else "eclipse_on", moon, t if t < rise else t - rise, true, alpha)


## 검은 울타리: 가시가 차례로 솟아 일렁이다 가라앉음. 긋는 동안의 미리보기도 (life가 없으면 옅게)
func draw_walls(list: Array[Dictionary]) -> void:
	for wall in list:
		var a: Vector2 = wall.a
		var b: Vector2 = wall.b
		if a.y > b.y:  # 뒤 (위)부터
			a = wall.b
			b = wall.a
		var count: int = maxi(roundi(view.foot_at(a).distance_to(view.foot_at(b)) / (30.0 * _px())), 1)
		for i in count + 1:
			var up: float = 1.0
			if wall.has("life"):
				up = minf(clampf((float(wall.total) - float(wall.life)) / 0.18 - i * 0.25, 0.0, 1.0), clampf(float(wall.life) / 0.35, 0.0, 1.0))
			if up > 0.0:
				_paint("wall_on", view.foot_at(a.lerp(b, float(i) / count)), clock + i * 0.29, true, 1.0 if wall.has("life") else 0.45, 0.0, Vector2(-1.0 if i % 2 == 1 else 1.0, up))


## 그림자 목줄: 말뚝에서 발목까지. 느슨하면 처지고, 팽팽해질수록 곧고 밝아짐
func _draw_leash(unit: DarkUnit, most: float) -> void:
	var px: float = _px()
	var a: Vector2 = view.foot_at(unit.leash_spot) - Vector2(0, 20.0) * px
	var b: Vector2 = view.unit_foot(unit) - Vector2(0, 8.0) * px
	var tight: float = clampf(unit.pos.distance_to(unit.leash_spot) / most, 0.0, 1.0)
	var count: int = maxi(int(a.distance_to(b) / (2.0 * px)), 2)
	for pass_i in 2:
		for i in count + 1:
			var u: float = float(i) / count
			var p: Vector2 = (a.lerp(b, u) + Vector2(0, sin(u * PI) * 14.0 * (1.0 - tight)) * px).round()
			if pass_i == 0:
				view.draw_rect(Rect2(p - Vector2(3, 3) * px, Vector2(6, 6) * px), Color("24123e"))
			else:
				view.draw_rect(Rect2(p - Vector2(1.5, 1.5) * px, Vector2(3, 3) * px), Color("c49af6").lerp(Color.WHITE, tight * tight))


## 그림자 올가미의 줄: 어둠에서 적의 가슴까지, 출렁이다 팽팽해짐
func _draw_rope() -> void:
	if _pull.is_empty() or not _pull.has("rope"):
		return
	var unit: DarkUnit = _pull.unit
	var cols: Array[Color] = _pull.rope
	var t: float = float(_pull.t) / ROPE_SECONDS
	var way: Vector2 = view.to_view(view.seat(unit)) - view.to_view(_pull.from)
	if way.length() < 1.0:
		return
	var px: float = _px()
	var a: Vector2 = view.to_view(view.seat(unit)) + way.normalized() * 34.0 * px
	var b: Vector2 = _at(unit, "chest")
	var side: Vector2 = (b - a).normalized().orthogonal()
	var count: int = maxi(int(a.distance_to(b) / px), 2)
	for pass_i in 3:
		for i in count:
			var u: float = float(i) / count
			if t > 0.55 and u < (t - 0.55) / 0.45:  # 어둠 쪽부터 사라짐
				continue
			var p: Vector2 = (a.lerp(b, u) + side * sin(u * 16.0 + t * 30.0) * 5.0 * (1.0 - t) * sin(u * PI) * px).round()
			match pass_i:
				0:
					view.draw_rect(Rect2(p - Vector2(2, 2) * px, Vector2(5, 5) * px), cols[0])
				1:
					view.draw_rect(Rect2(p - Vector2(1, 1) * px, Vector2(3, 3) * px), cols[1])
				2:
					if i % 7 < 4:  # 꼬인 결
						view.draw_rect(Rect2(p + Vector2(i % 7 - 2, 0) * 0.5 * px, Vector2(px, px)), cols[2])
