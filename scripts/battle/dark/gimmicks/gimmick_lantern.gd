class_name GimmickLantern
extends DarkGimmick
## 등 훔치기 ① 들고 걷기 (2막 시험판, docs/changes/act2-battle-trials.md). 강한 몹 없이 전투 자체에 붙는 장치라 boss는 null.
## 안 꺼지는 등을 꾹 눌러 떼고 (그동안 드러남), 들고 왼쪽 출구로 스스로 걸음. 든 등의 빛 안에 있는 적은 제 박자대로 영주를 침.
## 낚아채면 등을 그 자리에 내려놓음. 다시 누르면 듦. 오래 두면 적 하나가 주워 제자리로 들고 감 (그 적을 잡거나 굳히거나 던지면 떨어뜨림).
## 등을 들고 출구에 닿아야만 이김. 다 쓰러뜨렸으면 빨리 걸음.

enum State { HOME, CARRIED, DOWN, STOLEN }

var state: State = State.HOME
## 지금 등이 있는 자리
var pos: Vector2 = Vector2.ZERO
## 등을 누르고 있나 · 누른 초
var holding: bool = false
var progress: float = 0.0
var escaped: bool = false
## 등을 주우러 오는 적 → 들고 가는 적 · 바닥에 놓인 초 · 줍는 초
var carrier: DarkUnit = null
var _idle: float = 0.0
var _lift: float = 0.0
var _all_down: bool = false
## 내려놓은 횟수 · 적이 제자리로 돌려놓은 횟수 (리포트)
var drops: int = 0
var returned: int = 0
## 자동 손: true = 바로 들고 나감 · false = 다 쓰러뜨리고 나감
var ai_rush: bool = true


## 다음 순찰까지의 초 · 온 수 · 부를 적
var patrol_in: float = 0.0
var patrols: int = 0
var _patrol: UnitData = null


func setup(_encounter: EncounterData) -> void:
	pos = rules.lantern_home
	patrol_in = rules.lantern_patrol


func step(dt: float) -> void:
	tick(dt)


func begin() -> void:
	for unit in foes():
		if _patrol == null:
			_patrol = unit.data


## 등을 처음 들기 전까지: 미적대면 순찰이 하나씩 더 옴 (빨리 드는 쪽이 이득)
func _tick_patrol(dt: float) -> void:
	if _patrol == null or state != State.HOME or returned > 0 or patrols >= rules.lantern_patrol_most or logic.foes_left() == 0:
		return
	patrol_in -= dt
	if patrol_in > 0.0:
		return
	patrol_in = rules.lantern_patrol
	patrols += 1
	bring(_patrol, Vector2(logic.dark.stage_width - 40.0, 150.0 + 200.0 * (patrols % 2)), rules.lantern_patrol_hp)
	said.emit(null, "순찰이 하나 더 왔습니다. 등을 들 때까지 계속 옵니다")


func tick(dt: float) -> void:
	_tick_patrol(dt)
	if not _all_down and logic.foes_left() == 0:
		_all_down = true
		said.emit(null, "지키는 적이 없습니다. 등을 들고 나가세요")
	match state:
		State.HOME, State.DOWN:
			_tick_still(dt)
		State.CARRIED:
			_tick_carried(dt)
		State.STOLEN:
			if not can_carry(carrier):
				_drop()
			else:
				pos = carrier.pos


## 제자리 · 바닥: 누르고 있으면 떼어 냄, 오래 두면 적이 주우러 옴
func _tick_still(dt: float) -> void:
	if holding:
		logic.put_lord(pos + Vector2(18.0, 0.0))  # 등에 얼굴이 안 가리게 한 걸음 옆
		_wake()
		progress += dt
		if progress + 0.0001 >= hold_seconds():
			state = State.CARRIED
			holding = false
			progress = 0.0
			carrier = null
			happened.emit("lantern_up", pos)
			for unit in foes():  # 안 꺼지는 등이 움직이면 모두가 봄
				unit.noticed = true
		return
	progress = 0.0
	if state != State.DOWN:
		return
	_idle += dt
	if _idle < rules.lantern_wait:
		return
	if not can_carry(carrier):
		carrier = _nearest_carrier()
		_lift = 0.0


func _tick_carried(dt: float) -> void:
	_wake()
	var to := Vector2(rules.lantern_exit, rules.lantern_home.y)
	var pace: float = rules.lantern_fast if logic.foes_left() == 0 else rules.lantern_walk
	logic.put_lord(pos.move_toward(to, pace * dt))
	pos = logic.lord_place()
	if pos.x <= rules.lantern_exit + 0.5:
		escaped = true


## 등빛에 드러난 영주를 근처의 적이 알아챔
func _wake() -> void:
	for unit in foes():
		if _sees_lord(unit):
			unit.noticed = true


## 등을 만지고 있어 영주가 등빛 속에 서 있나
func shows_lord() -> bool:
	return state == State.CARRIED or holding


## 이 적이 등빛 속의 영주를 칠 수 있나. 안개 · 연기로 빛이 가려졌거나 본모습이면 못 침
func _sees_lord(unit: DarkUnit) -> bool:
	return shows_lord() and logic.true_form_left <= 0.0 and logic.is_lit(pos) and unit.pos.distance_to(pos) < radius()


func radius() -> float:
	return rules.lantern_home_light if state == State.HOME else rules.lantern_light


## 떼는 데 걸리는 초: 제자리에서는 길게, 바닥에서는 짧게
func hold_seconds() -> float:
	return rules.lantern_pull if state == State.HOME else rules.lantern_grip


## 누름 · 뗌 (장면의 마우스 · 자동 손). 누를 수 있는 등이 아니면 false
func grip(on: bool) -> bool:
	if on and not can_grip():
		return false
	holding = on
	return true


func can_grip() -> bool:
	return state in [State.HOME, State.DOWN] and not logic.is_over()


func _drop() -> void:
	state = State.DOWN
	carrier = null
	holding = false
	progress = 0.0
	_idle = 0.0
	_lift = 0.0
	drops += 1
	happened.emit("lantern_down", pos)


func snatched(target: DarkUnit, _killed: bool) -> void:
	holding = false
	if state == State.CARRIED or (state == State.STOLEN and target == carrier):
		_drop()


## 손이 있는 적 (사람 · 늑대인간)만 등을 듦
func can_carry(unit: DarkUnit) -> bool:
	return unit != null and can_act(unit) and unit.fly == Vector2.ZERO and not unit.fleeing and (unit.data.humanoid or unit.data.faction == "werewolf")


func _nearest_carrier() -> DarkUnit:
	var best: DarkUnit = null
	for unit in foes():
		if can_carry(unit) and (best == null or unit.pos.distance_to(pos) < best.pos.distance_to(pos)):
			best = unit
	return best


func act(unit: DarkUnit, dt: float) -> bool:
	if unit == carrier and state == State.STOLEN:
		logic.move_to_now(unit, rules.lantern_home, dt, rules.lantern_foe_walk)
		if unit.pos.distance_to(rules.lantern_home) < 6.0:
			state = State.HOME
			pos = rules.lantern_home
			carrier = null
			returned += 1
			said.emit(null, "등이 제자리로 돌아갔습니다")
			happened.emit("lantern_home", pos)
		return true
	if _sees_lord(unit):
		var lord: BattleUnit = logic.get_lord()
		if lord == null or lord.hp <= 0 or unit.data.basic_attack == null:
			return false
		if unit.pos.distance_to(pos) > unit.attack_range:
			logic.move_to_now(unit, pos, dt)
		elif unit.attack_cd <= 0.0001:
			unit.attack_cd = maxf(unit.data.beat, 0.2)
			unit.acted_at = logic.time
			logic.hit_lord(unit, rules.lantern_hit, "등빛")
		return true
	if unit == carrier and state == State.DOWN:
		if unit.pos.distance_to(pos) > 10.0:
			logic.move_to_now(unit, pos, dt)
			return true
		_lift += dt
		if _lift + 0.0001 >= rules.lantern_lift:
			state = State.STOLEN
			said.emit(null, "%s 등을 주워 갑니다!" % BattleTypes.josa(unit.get_display_name(), "이", "가"))
			happened.emit("lantern_up", pos)
		return true
	return false


func add_lights(out: Array[Dictionary]) -> void:
	out.append({"kind": DarkTypes.Light.GATE, "pos": pos, "radius": radius(), "owner": carrier if state == State.STOLEN else null, "index": -1})


func douse_block() -> String:
	return "이 등은 꺼지지 않아요"


## 등을 들고 출구에 닿아야만 이김
func blocks_win() -> bool:
	return not escaped


func won() -> bool:
	return escaped


func win_title() -> String:
	return "등을 훔쳐 나왔다"


func hint() -> String:
	match state:
		State.CARRIED:
			return "등을 들고 나갑니다 · 낚아채면 등을 내려놓습니다" + (" · 안개 속에서는 안 보입니다" if logic.lord_skills.any(func(s: SkillData) -> bool: return s.id == "dh_mist") else "")
		State.DOWN:
			return "%s 등을 주우러 옵니다! 먼저 누르세요" % BattleTypes.josa(carrier.get_display_name(), "이", "가") if carrier != null else "등을 꾹 누르면 다시 듭니다"
		State.STOLEN:
			return "등을 빼앗겼습니다! 들고 가는 적을 낚아채%s" % ("거나 던지세요" if logic.can_throw() else "세요")
	return "안 꺼지는 등을 %s초 동안 꾹 눌러 떼세요 (그동안 드러납니다)" % BattleOutcome.sec(rules.lantern_pull) + (" · %d초 뒤 순찰이 더 옵니다" % ceili(patrol_in) if patrols < rules.lantern_patrol_most and returned == 0 and logic.foes_left() > 0 else "")


func marks() -> Array[Dictionary]:
	return [{"shape": "exit", "pos": Vector2(rules.lantern_exit, rules.lantern_home.y)},
			{"shape": "lantern", "pos": pos, "unit": carrier if state == State.STOLEN else null, "held": shows_lord() and state == State.CARRIED, "home": state == State.HOME, "ratio": progress / hold_seconds(), "still": can_grip()}]


## 자동 손: 등이 놓여 있으면 누르고, 빼앗기면 그 적을 낚아채고, 들고 가다 위험하면 내려놓고 싸움
func ai() -> bool:
	if holding:
		return true
	var weak: bool = logic.get_lord().hp_ratio() < rules.lantern_ai_hp
	match state:
		State.CARRIED:
			var near: int = foes().filter(func(u: DarkUnit) -> bool: return _sees_lord(u)).size()
			var mist: SkillData = DarkLordAi.skill_of(logic, "dh_mist")
			if near >= 1 and mist != null and logic.use_skill(mist, null, pos + Vector2(-50.0, 0.0)):
				return true
			return not (weak and near > 0)
		State.STOLEN:
			return logic.snatch(carrier)
	if weak and logic.foes_left() > 0:
		return false
	if not ai_rush and logic.foes_left() > 0 and logic.dawn_seconds_left() > rules.lantern_ai_late:
		return false
	return grip(true)
