class_name DarkBeatRunner
extends RefCounted
## 전투 진행표를 돌림 (C-226): DarkBattleLogic.step()이 0.1초마다 부름. 화면 없이도 끝까지 감.
## 화면은 beat 시그널을 듣고, learning이 비어 있지 않은 동안 시간을 멈춤 (스킬을 배우는 멈춤).

## 일어난 일: id = DarkBeats.ACTIONS의 이름, row = 그 줄
signal beat(id: String, row: Dictionary)

## 적을 더 보낼 때 들어오는 자리 (오른쪽 끝, y) · 다음 적까지 초 · 앞당길 때 남기는 초
const EDGE_Y: Array[float] = [330.0, 210.0, 420.0, 270.0]
const KEEP_WAIT: float = 1.6
const PULL_LEAD: float = 0.6
## 병사가 멈춰 길을 여는 초 (끝까지)
const HALT_SECONDS: float = 999.0
## 심판관: 다음에 쓰러질 기사를 쫓음. 그 기사가 쓰러지기 이만큼 전부터 걸음이 빨라져 (배율) 제때 닿음
const RUSH_BEFORE: float = 3.0
const RUSH_SPEED: float = 1.3

var logic: DarkBattleLogic
var rows: Array[Dictionary] = []
## 적 데이터: id → UnitData (전투 데이터의 enemies. 처음부터 나오지는 않고 spawn이 넣음)
var roster: Dictionary = {}
## 진행표의 시각 (앞당기거나 건너뛰면 전투 시간과 달라짐)
var clock: float = 0.0
var ended: bool = false
## 배우는 중인 것: "snatch" · "true_form" (본모습, 6번) · 스킬 id · "" = 없음. 이 동안은 그것만 쓸 수 있음
var learning: String = ""
## 스킬 id → "on" · "off" (꺼짐). 없으면 아직 안 켜짐
var skills: Dictionary = {}
var rule: Dictionary = {"blood_free": 0.0, "ally_floor": 0.0, "lord_floor": 0.0, "pull": 0.0, "keep": 0.0, "keep_wait": KEEP_WAIT, "snatch": 0.0, "snatch_power": 1.0, "one_blow": 0.0, "fall_to": 0.0}
## 등불을 든 사람이 성문 등을 떼어 갔나 · 등이 영주에게 닿는 시각 (0 = 아직 안 걸음)
var lamp_carried: bool = false
var lamp_arrive: float = 0.0

var _next: int = 0
var _lord_fell: bool = false
var _keep_wait: float = 0.0
var _sent: int = 0


func _init(p_logic: DarkBattleLogic, beats: DarkBeats, enemies: Array[UnitData]) -> void:
	logic = p_logic
	rows = beats.rows
	for data in enemies:
		roster[data.id] = data
	_listen()


## 로직의 신호를 들음 (구출 전투는 DarkRescueRunner가 제 것으로 바꿈, C-259)
func _listen() -> void:
	logic.skill_used.connect(func(id: String) -> void:
		if learning == id:
			learning = ""
		_free_blood())
	logic.snatched.connect(func(_target: DarkUnit, _lit: bool, _killed: bool) -> void:
		if learning == "snatch":
			learning = "")
	logic.true_form_changed.connect(func(active: bool) -> void:
		if active:
			if learning == "true_form":
				learning = ""
			logic.true_form_left = maxf(_at_of("form_off") - clock, logic.dark.tick)  # 진행표가 풀 때까지
		else:
			logic.true_form_done = false)  # 풀린 뒤 스킬 값 +1은 이 전투에 없음


## 전투 시작: 0초의 일
func begin() -> void:
	_run_due()


func step(dt: float) -> void:
	if ended:
		return
	clock += dt
	_free_blood()
	logic.thirst_gauge = logic.thirst_max() if learning == "true_form" else 0.0  # 본모습은 진행표가 줄 때 한 번만
	if rule.snatch > 0.0:
		logic.snatch_cd = minf(logic.snatch_cd, rule.snatch)
	if _lord_fell and rule.fall_to > clock:
		_jump(rule.fall_to)
	if rule.pull > 0.0 and _next < rows.size() and logic.foes_left() == 0:  # 빨리 잡으면 다음 일을 앞당김
		clock = maxf(clock, float(rows[_next].at) - PULL_LEAD)
	_run_due()
	_send_more(dt)
	_send_judge()
	for fire in logic.fires:  # 성문 등은 곁의 병사가 쓰러져도 안 꺼짐 (용광로와 다름)
		fire.erase("kept")
	if lamp_arrive > 0.0 and not logic.fires.is_empty():  # 등불이 정해진 시각에 꼭 닿게
		var fire: Dictionary = logic.fires[0]
		var left: float = maxf(lamp_arrive - clock, dt)
		fire.pos = (fire.pos as Vector2).lerp(logic.lord_place(), minf(dt / left, 1.0))


func _free_blood() -> void:
	if rule.blood_free > 0.0:
		logic.carried_blood = logic.dark.blood_max


func _run_due() -> void:
	while _next < rows.size() and float(rows[_next].at) <= clock + 0.0001 and not ended:
		var row: Dictionary = rows[_next]
		_next += 1
		_do(row)


## 아직 안 온 일의 시각 (없으면 지금)
func _at_of(action: String) -> float:
	for i in range(_next, rows.size()):
		if String(rows[i]["do"]) == action:
			return float(rows[i].at)
	return clock


## 영주가 쓰러짐: 그 사이의 일 가운데 잃는 것 · 규칙만 하고 to초로 건너뜀
func _jump(to: float) -> void:
	_lord_fell = false
	while _next < rows.size() and float(rows[_next].at) < to - 0.0001:
		var row: Dictionary = rows[_next]
		_next += 1
		if String(row["do"]) in ["skill_off", "form_off", "knock_out", "carry_lamp", "rule"]:
			_do(row)
	clock = to


## 건너뛰기: 바로 마지막으로
func skip() -> void:
	learning = ""
	ended = true


func _do(row: Dictionary) -> void:
	var args: PackedStringArray = row.args
	match String(row["do"]):
		"spawn":
			for part in args:
				var one: Dictionary = DarkBeats.spawn_of(part)
				_spawn(one.id, one.pos, one.flags)
		"learn":
			learning = String(row.who)
			logic.dazzle = 0.0
			if learning == "snatch":
				logic.snatch_cd = 0.0
			elif learning == "true_form":
				logic.thirst_gauge = logic.thirst_max()
			else:
				skills[learning] = "on"
				logic.skill_cd[learning] = 0.0
		"form_off":
			if learning == "true_form":
				learning = ""
			if logic.true_form_left > 0.0:
				logic.true_form_left = 0.001  # 이번 걸음에 풀림 (true_form_changed)
		"skill_off":
			skills[String(row.who)] = "off"
			if learning == String(row.who):
				learning = ""
		"knock_out":
			var unit: DarkUnit = find(String(row.who))
			if unit != null and unit.hp > 0:
				var amount: int = unit.hp
				unit.hp = 0
				unit.hit_at = logic.time
				unit.flash = 0.15
				var by: DarkUnit = null
				for other in logic.stage_units:
					if not other.is_ally() and other.data.is_boss and other.on_stage() and other.pos.distance_to(unit.pos) < 80.0:
						by = other
				logic.hit.emit(by, unit, amount, {"crit": true})
				logic.knock_out(unit)
		"carry_lamp":
			lamp_carried = true
		"light_move":
			lamp_arrive = float(args[0])
		"rule":
			for part in args:
				rule[part.get_slice("=", 0)] = float(part.get_slice("=", 1))
		"halt":  # 남은 적이 멈춰 길을 엶
			for unit in logic.stage_units:
				if unit.team == BattleUnit.Team.ENEMY and unit.on_stage():
					unit.fleeing = false
					logic.freeze(unit, HALT_SECONDS)
		"end":
			ended = true
	beat.emit(String(row["do"]), row)


func _spawn(id: String, at: Vector2, flags: PackedStringArray = []) -> DarkUnit:
	var data: UnitData = roster.get(id)
	if data == null:
		if not ResourceLoader.exists("res://data/enemies/%s.tres" % id):  # 명단에만 없으면 낮에 빼낸 적 (세바스의 심부름): 안 옴
			push_error("전투 진행표: 모르는 적 '%s'" % id)
		return null
	var unit := DarkUnit.new(data, BattleUnit.Team.ENEMY)
	unit.role = DarkTypes.ROLE_IDS.get(data.light_role, DarkTypes.Role.FIGHTER)
	unit.tag = data.light_role
	unit.pos = logic.clamp_stage(at)
	unit.noticed = true
	logic.fit_unit(unit)
	unit.home_fire = logic.nearest_fire(unit.pos)
	if unit.role == DarkTypes.Role.TORCH:
		unit.torch_radius = data.light_radius if data.light_radius > 0.0 else logic.dark.torch_radius
	if flags.has("stand"):  # 제 불빛 안에서 버팀
		unit.role = DarkTypes.Role.KEEPER
	if flags.has("flee"):  # 겁먹고 달아남 (목격자는 아님)
		unit.fleeing = true
		unit.coward_run = true
	logic.units.append(unit)
	logic.stage_units.append(unit)
	return unit


## 적이 모자라면 오른쪽 끝에서 하나씩 더 (병사 셋마다 석궁병 하나)
func _send_more(dt: float) -> void:
	_keep_wait = maxf(_keep_wait - dt, 0.0)
	if rule.keep <= 0.0 or _keep_wait > 0.0 or logic.foes_left() >= int(rule.keep):
		return
	_keep_wait = rule.keep_wait
	_sent += 1
	var id: String = "op_archer" if _sent % 4 == 0 and roster.has("op_archer") else "op_soldier"
	_spawn(id, Vector2(logic.dark.stage_width, EDGE_Y[_sent % EDGE_Y.size()]))


## 끝까지 서 있는 적 (심판관)은 기사를 차례로 베러 감. 기사가 다 쓰러지면 영주에게 (보통 규칙)
func _send_judge() -> void:
	for judge in logic.stage_units:
		if judge.is_ally() or not judge.data.is_boss or not judge.on_stage():
			continue
		judge.speed = judge.data.speed
		judge.taunt_left = 0.0
		for i in range(_next, rows.size()):
			if String(rows[i]["do"]) == "knock_out":
				judge.taunt_by = find(String(rows[i].who))
				judge.taunt_left = 1.0
				if float(rows[i].at) - clock < RUSH_BEFORE:
					judge.speed *= RUSH_SPEED
				break


## 이 id의 첫 유닛 (동료 · 적)
func find(id: String) -> DarkUnit:
	for unit in logic.stage_units:
		if unit.data.id == id:
			return unit
	return null


# ── 로직이 묻는 것 ────────────────────────────────────

func skill_block(id: String) -> String:
	match String(skills.get(id, "")):
		"":
			return "아직 쓸 때가 아니에요"
		"off":
			return "서약이 끊겼어요"
	return "" if learning == "" or learning == id else "지금은 금색으로 빛나는 것을 쓰세요"


func snatch_block() -> String:
	return "" if learning == "" or learning == "snatch" else "지금은 금색으로 빛나는 스킬을 쓰세요"


## 달아나는 적을 진행표가 따로 움직이나 (구출 전투의 종, C-259). false = 보통대로
func flee(_unit: DarkUnit, _dt: float) -> bool:
	return false


## 낚아채기 한 번에 쓰러지는가
func one_blow(target: DarkUnit) -> bool:
	return rule.one_blow > 0.0 and not target.data.is_boss


## 피해 뒤 HP 바닥: 기사는 진행표가 쓰러뜨릴 때만 · 끝까지 서 있는 적 (is_boss)
func hold_unit(unit: DarkUnit) -> void:
	var low: float = 0.0
	if unit.is_ally():
		low = rule.ally_floor
	elif unit.data.is_boss:
		low = 0.3
	if low > 0.0:
		unit.hp = maxi(unit.hp, ceili(unit.data.max_hp * low))


## 영주는 이 전투에서 쓰러지지 않음: HP 0이 되면 마지막 장면으로 건너뜀
func hold_lord(lord: BattleUnit) -> void:
	if lord.hp <= 0 and rule.fall_to > clock:
		_lord_fell = true
	lord.hp = maxi(lord.hp, maxi(ceili(lord.data.max_hp * rule.lord_floor), 1))


## 곧 꺼질 스킬: 꺼지기까지 남은 초 (없으면 INF) · 그때 쓰러질 기사
func off_in(id: String) -> float:
	for i in range(_next, rows.size()):
		if String(rows[i]["do"]) == "skill_off" and String(rows[i].who) == id:
			return float(rows[i].at) - clock
	return INF


func keeper_of(id: String) -> DarkUnit:
	for i in rows.size():
		if String(rows[i]["do"]) == "skill_off" and String(rows[i].who) == id and not (rows[i].args as PackedStringArray).is_empty():
			return find(rows[i].args[0])
	return null


## 남은 서약등 수 (성문 등까지 다섯)
func lamps_left() -> int:
	return 5 - skills.values().count("off") - (1 if lamp_carried else 0)
