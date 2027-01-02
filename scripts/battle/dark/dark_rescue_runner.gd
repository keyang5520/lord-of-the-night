class_name DarkRescueRunner
extends DarkBeatRunner
## 동료 구출 전투의 진행 (C-259): 앞 절반 싸움 → 갇힌 동료가 내려옴 → 약속 → 되찾은 스킬을 바로 써 봄 → 뒤 절반 → 끝.
## 줄마다 「앞줄이 끝난 뒤」 when을 봄: after 초 · clear 적이 없는 채로 초 · out 거미줄 밖에 나온 적 수 ·
## flares 추적자가 던진 횃불 수 · blood 지닌 피가 이 아래 · hurt 그 줄의 who의 HP 비율이 이 아래.
## 대사 · 서약 · 배우기에서는 held가 차고, 화면 (DarkRescue)이 시간을 멈춘 뒤 go_on()을 부름. 화면이 없으면 (AI · 즉결 · 테스트) 다음 걸음에 저절로 넘어감.

## 거미줄 밖으로 다 안 나와도 이만큼 지나면 다음으로
const OUT_LIMIT: float = 8.0
## 끌어내는 동안: 적이 그 동료만 쫓는 초
const PULL_SECONDS: float = 9.0
## 거미줄에 버티는 적 (nest)도 이만큼 지나면 스스로 내려옴 (지닌 피가 없어도 안 막히게)
const NEST_LIMIT: float = 15.0
## 횃불이 안 날아오거나 · 피가 안 줄어도 이만큼 지나면 다음으로
const FLARE_LIMIT: float = 22.0
const BLOOD_LIMIT: float = 40.0
const HURT_LIMIT: float = 14.0
## 약속 전에는 안 쓰러지는 적 (keep)의 HP 바닥
const KEEP_RATIO: float = 0.4
## 종이 걸린 자리 · 닿는 거리. 종으로 달아나는 적 (bell)이 닿으면 의심이 한 번 오름
const BELL := Vector2(850, 250)
const BELL_REACH: float = 14.0

## 멈춰 있는 줄 ({} = 안 멈춤): talk · oath · learn
var held: Dictionary = {}
## 앞줄이 끝난 뒤 지난 초 · 적이 없는 채로 지난 초
var since: float = 0.0
var quiet: float = 0.0
## 내려온 동료 이름 (free가 지나감)
var freed: PackedStringArray = []

var _puller: DarkUnit = null
var _pull_spot: Vector2 = Vector2.ZERO
var _refund: int = 0
## 거미줄 안에서 버티는 적 → 버틴 초. 속삭임에 홀리면 풀림
var _nest: Dictionary = {}
## 약속 전에는 안 쓰러지는 적 · 종으로 달아나는 적 · 추적자가 던진 횃불 수 · 종이 울렸나
var _kept: Array[DarkUnit] = []
var _runners: Array[DarkUnit] = []
var _flares: int = 0
var rung: bool = false


func _init(p_logic: DarkBattleLogic, beats: DarkBeats, enemies: Array[UnitData]) -> void:
	super(p_logic, beats, enemies)
	_tie_up()


## 진행표의 who는 이름 (브란) — 런의 동료 id는 판마다 달라서
func find(id: String) -> DarkUnit:
	for unit in logic.stage_units:
		if unit.data.id == id or unit.data.display_name == id:
			return unit
	return null


## 갇힌 동료는 풀려날 때까지 무대에 없음
func _tie_up() -> void:
	for row in rows:
		if String(row["do"]) == "free" and not freed.has(String(row.who)):
			var unit: DarkUnit = find(String(row.who))
			if unit != null:
				unit.entered = false


func _listen() -> void:
	logic.skill_used.connect(func(id: String) -> void:
		if learning != id:
			return
		learning = ""
		logic.carried_blood = mini(logic.carried_blood + _refund, logic.blood_max)  # 처음 한 번은 거저
		_refund = 0
		go_on())
	logic.flare_thrown.connect(func(_from: Vector2, _to: Vector2) -> void: _flares += 1)


func begin() -> void:
	_tie_up()
	_run_due()


func step(dt: float) -> void:
	if ended:
		return
	if not held.is_empty():  # 멈춘 동안 화면은 step을 안 부름 → 불렸으면 화면 없이 도는 중
		learning = ""
		go_on()
	since += dt
	quiet = quiet + dt if logic.foes_left() == 0 else 0.0
	_lead_out(dt)
	_hold_nest(dt)
	_run_due()


## 멈춘 줄이 끝남: 이어지는 줄로
func go_on() -> void:
	if held.is_empty():
		return
	held = {}
	since = 0.0
	_run_due()


func _ready_for(row: Dictionary) -> bool:
	var value: float = float(row.at)
	match String(row.get("when", "after")):
		"clear":
			return logic.foes_left() == 0 and quiet + 0.0001 >= value
		"out":
			var out: int = 0
			for unit in logic.stage_units:
				if unit.team == BattleUnit.Team.ENEMY and unit.on_stage() and not logic.in_web(unit.pos):
					out += 1
			return out >= mini(int(value), logic.foes_left()) or since >= OUT_LIMIT
		"flares":
			return _flares >= int(value) or since >= FLARE_LIMIT
		"blood":
			return logic.carried_blood <= int(value) or logic.foes_left() == 0 or since >= BLOOD_LIMIT
		"hurt":  # 앞에 선 동료가 많이 맞음 (피의 가호를 배울 때, C-320)
			var one: DarkUnit = find(String(row.who))
			return one == null or one.hp <= roundi(one.data.max_hp * value) or logic.foes_left() == 0 or since >= HURT_LIMIT
	return since + 0.0001 >= value


func _run_due() -> void:
	while _next < rows.size() and held.is_empty() and not ended and _ready_for(rows[_next]):
		var row: Dictionary = rows[_next]
		_next += 1
		since = 0.0
		_do(row)


func _do(row: Dictionary) -> void:
	var args: PackedStringArray = row.args
	match String(row["do"]):
		"talk":
			held = row
		"free":
			var unit: DarkUnit = find(String(row.who))
			if unit != null:
				unit.entered = true
				freed.append(String(row.who))
				unit.pos = logic.clamp_stage(point(args[0]))
				unit.talent_cd = logic.talent_cooldown(unit)  # 끌어내기는 진행표가 시킴 (pull_all)
		"oath":  # who = 스킬 id, text = 되찾은 스킬 한 줄: 다섯째 칸에 들어옴 (이미 끼고 있으면 그대로)
			held = row
			_kept.clear()
			var id: String = String(row.who)
			if not logic.lord_skills.any(func(s: SkillData) -> bool: return s.id == id):
				logic.lord_skills.append((load("res://data/skills/%s.tres" % id) as SkillData).upgraded_for(logic.lord_level))
			logic.skill_cd[id] = 0.0
		"pull_all":  # who가 거미줄 안의 적을 모두 끌고 args 자리로 물러남
			_puller = find(String(row.who))
			_pull_spot = point(args[0])
			if _puller != null and _puller.on_stage():
				var first: DarkUnit = null
				var all: Array[DarkUnit] = []
				for unit in logic.stage_units:
					if unit.team == BattleUnit.Team.ENEMY and unit.on_stage():
						unit.taunt_by = _puller
						unit.taunt_left = PULL_SECONDS
						unit.noticed = true
						first = unit if first == null else first
						all.append(unit)
				_puller.pulling = PULL_SECONDS
				_puller.pull_cut = DarkRules.by_star_f(logic.dark.pull_cut, _puller.talent_star)
				if first != null:
					logic.role_used.emit(_puller, "pull", {"target": first, "all": all})
		"shoot":  # who가 날아오는 횃불을 쏴 떨굼 (세라)
			var archer: DarkUnit = find(String(row.who))
			for flare in logic.flares.filter(func(f: Dictionary) -> bool: return float(f.delay) > 0.0):
				logic.flares.erase(flare)
				if archer != null:
					logic.role_used.emit(archer, "flare", {"at": (flare.from as Vector2).lerp(flare.pos, 0.5)})
		"role":  # who가 제 재주를 바로 씀. 붙잡기는 종에 가장 가까운 적부터
			var ally: DarkUnit = find(String(row.who))
			if ally != null and ally.on_stage():
				logic.use_role(ally, true)
				if ally.talent == "grab":
					for foe in _runners:
						if foe.on_stage() and foe.fleeing and (ally.grab_target == null or foe.pos.x > ally.grab_target.pos.x):
							ally.grab_target = foe
		"blood":  # who가 피를 내줌: 지닌 피 + args (엘린 구출)
			logic.gain_blood(int(args[0]))
		"glow":  # 보이는 것만 (엘린의 빛): 화면이 그림
			pass
		"learn":
			held = row
			learning = String(row.who)
			logic.dazzle = 0.0
			logic.skill_cd[learning] = 0.0
			for skill in logic.lord_skills:
				if skill.id == learning:
					_refund = mini(logic.skill_cost(skill), logic.carried_blood)
					logic.carried_blood = maxi(logic.carried_blood, logic.skill_cost(skill))
		_:
			super(row)
			return
	beat.emit(String(row["do"]), row)


## 끌어내기: 적을 달고 거미줄 밖 자리까지 걸음
func _lead_out(dt: float) -> void:
	if _puller == null:
		return
	if not _puller.on_stage() or _puller.pulling <= 0.0 or _puller.pos.distance_to(_pull_spot) < 2.0:
		_puller = null
		return
	logic.move_to_now(_puller, _pull_spot, dt)


## 거미줄에 버티는 적: 홀리거나 끌려 나오거나 오래 지날 때까지 안 움직임
func _hold_nest(dt: float) -> void:
	for unit: DarkUnit in _nest.keys():
		_nest[unit] = float(_nest[unit]) + dt
		if unit.lured > 0.0 or unit.taunt_left > 0.0 or not logic.in_web(unit.pos) or float(_nest[unit]) >= NEST_LIMIT:
			unit.speed = unit.data.speed
			_nest.erase(unit)


func _spawn(id: String, at: Vector2, flags: PackedStringArray = []) -> DarkUnit:
	var unit: DarkUnit = super(id, at, flags)
	if unit == null:
		return null
	for flag in flags:
		if flag.begins_with("hp"):  # hp0.5 = 이 적만 HP 절반
			var small: UnitData = unit.data.duplicate()
			small.max_hp = maxi(roundi(small.max_hp * float(flag.trim_prefix("hp"))), 1)
			unit.data = small
			unit.hp = small.max_hp
		elif flag.begins_with("name="):
			var named: UnitData = unit.data.duplicate()
			named.display_name = flag.trim_prefix("name=")
			unit.data = named
		elif flag == "nest":
			unit.speed = 0.0
			_nest[unit] = 0.0
		elif flag == "dark":  # 횃불 없이 나온 빛잡이
			unit.role = DarkTypes.Role.FIGHTER
			unit.torch_radius = 0.0
		elif flag == "keep":
			_kept.append(unit)
		elif flag == "bell":  # 종 쪽으로 달아남. 하나하나는 목격자가 아님
			unit.fleeing = true
			unit.coward_run = true
			_runners.append(unit)
	if unit.role == DarkTypes.Role.TRACKER:
		unit.speed = logic.dark.tracker_speed
		unit.post = logic.stage.tracker_spot
	return unit


## 종으로 달아나는 적: 무대 끝이 아니라 종까지. 하나라도 닿으면 종이 울려 의심이 한 번 오름 (전투는 그대로)
func flee(unit: DarkUnit, dt: float) -> bool:
	if not _runners.has(unit):
		return false
	logic.move_to_now(unit, BELL, dt, logic.dark.flee_speed_mult)
	if unit.pos.distance_to(BELL) <= BELL_REACH:
		unit.escaped = true
		unit.fleeing = false
		if logic.focus_target == unit:
			logic.focus_target = null
		if not rung:
			rung = true
			logic.witness_escaped += 1
			logic.message.emit("종이 울렸다 — 의심 +%d" % logic.dark.witness_suspicion)
		logic.escaped.emit(unit)
	return true


static func point(text: String) -> Vector2:
	return Vector2(float(text.get_slice(":", 0)), float(text.get_slice(":", 1)))


# ── 로직이 묻는 것: 보통 전투와 같음. 배우는 동안만 그 스킬 ──────

func skill_block(id: String) -> String:
	return "" if learning == "" or learning == id else "지금은 금색으로 빛나는 스킬을 쓰세요"


func snatch_block() -> String:
	return "" if learning == "" else "지금은 금색으로 빛나는 스킬을 쓰세요"


func one_blow(_target: DarkUnit) -> bool:
	return false


## 약속 전에 추적자가 쓰러져 장면이 빠지지 않게 (keep) ·
## 갓 풀려난 동료가 배우기 전에 쓰러져 이야기가 끊기지 않게: ally_floor 규칙이 켜진 동안만
func hold_unit(unit: DarkUnit) -> void:
	if unit.is_ally() and rule.ally_floor > 0.0:
		unit.hp = maxi(unit.hp, ceili(unit.data.max_hp * rule.ally_floor))
	elif _kept.has(unit):
		unit.hp = maxi(unit.hp, ceili(unit.data.max_hp * KEEP_RATIO))


func hold_lord(_lord: BattleUnit) -> void:
	pass
