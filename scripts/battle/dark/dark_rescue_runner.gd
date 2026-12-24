class_name DarkRescueRunner
extends DarkBeatRunner
## 동료 구출 전투의 진행 (C-259): 앞 절반 싸움 → 갇힌 동료가 내려옴 → 약속 → 되찾은 스킬을 바로 써 봄 → 뒤 절반 → 끝.
## 줄마다 「앞줄이 끝난 뒤」 when을 봄: after 초 · clear 적이 없는 채로 초 · out 거미줄 밖에 나온 적 수.
## 대사 · 서약 · 배우기에서는 held가 차고, 화면 (DarkRescue)이 시간을 멈춘 뒤 go_on()을 부름. 화면이 없으면 (AI · 즉결 · 테스트) 다음 걸음에 저절로 넘어감.

## 거미줄 밖으로 다 안 나와도 이만큼 지나면 다음으로
const OUT_LIMIT: float = 8.0
## 끌어내는 동안: 적이 그 동료만 쫓는 초
const PULL_SECONDS: float = 9.0
## 거미줄에 버티는 적 (nest)도 이만큼 지나면 스스로 내려옴 (지닌 피가 없어도 안 막히게)
const NEST_LIMIT: float = 15.0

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
		logic.carried_blood = mini(logic.carried_blood + _refund, logic.dark.blood_max)  # 처음 한 번은 거저
		_refund = 0
		go_on())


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
	quiet = quiet + dt if logic._foes_left() == 0 else 0.0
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
			return logic._foes_left() == 0 and quiet + 0.0001 >= value
		"out":
			var out: int = 0
			for unit in logic.stage_units:
				if unit.team == BattleUnit.Team.ENEMY and unit.on_stage() and not logic.in_web(unit.pos):
					out += 1
			return out >= mini(int(value), logic._foes_left()) or since >= OUT_LIMIT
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
				unit.pos = logic._clamp_stage(_point(args[0]))
				unit.talent_cd = logic.talent_cooldown(unit)  # 끌어내기는 진행표가 시킴 (pull_all)
		"oath":  # who = 스킬 id, text = 되찾은 스킬 한 줄: 다섯째 칸에 들어옴 (이미 끼고 있으면 그대로)
			held = row
			var id: String = String(row.who)
			if not logic.lord_skills.any(func(s: SkillData) -> bool: return s.id == id):
				logic.lord_skills.append((load("res://data/skills/%s.tres" % id) as SkillData).upgraded_for(logic.lord_level))
			logic.skill_cd[id] = 0.0
		"pull_all":  # who가 거미줄 안의 적을 모두 끌고 args 자리로 물러남
			_puller = find(String(row.who))
			_pull_spot = _point(args[0])
			if _puller != null and _puller.on_stage():
				var first: DarkUnit = null
				for unit in logic.stage_units:
					if unit.team == BattleUnit.Team.ENEMY and unit.on_stage():
						unit.taunt_by = _puller
						unit.taunt_left = PULL_SECONDS
						unit.noticed = true
						first = unit if first == null else first
				_puller.pulling = PULL_SECONDS
				_puller.pull_cut = DarkRules.by_star_f(logic.dark.pull_cut, _puller.talent_star)
				if first != null:
					logic.role_used.emit(_puller, "pull", {"target": first})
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
	logic._move_to(_puller, _pull_spot, dt)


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
	return unit


static func _point(text: String) -> Vector2:
	return Vector2(float(text.get_slice(":", 0)), float(text.get_slice(":", 1)))


# ── 로직이 묻는 것: 보통 전투와 같음. 배우는 동안만 그 스킬 ──────

func skill_block(id: String) -> String:
	return "" if learning == "" or learning == id else "지금은 금색으로 빛나는 스킬을 쓰세요"


func snatch_block() -> String:
	return "" if learning == "" else "지금은 금색으로 빛나는 스킬을 쓰세요"


func one_blow(_target: DarkUnit) -> bool:
	return false


## 갓 풀려난 동료가 배우기 전에 쓰러져 이야기가 끊기지 않게: ally_floor 규칙이 켜진 동안만
func hold_unit(unit: DarkUnit) -> void:
	if unit.is_ally() and rule.ally_floor > 0.0:
		unit.hp = maxi(unit.hp, ceili(unit.data.max_hp * rule.ally_floor))


func hold_lord(_lord: BattleUnit) -> void:
	pass
