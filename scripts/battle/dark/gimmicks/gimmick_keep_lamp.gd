class_name GimmickKeepLamp
extends DarkGimmick
## 등 지키기 (2막 시험판, 20일 북쪽 · 은빛 행렬): 이번에는 저들이 등을 떼어 감. 대장 없이 전투 자체에 붙는 장치라 boss는 null.
## 적 하나가 6초 동안 은 덮개를 씌우며 떼고 (그동안 빛이 줄어 마지막 2초는 거의 어두움), 떼면 등을 들고 오른쪽으로 걸어 나감.
## 떼거나 든 적을 낚아채거나 굳히거나 던지면 끊기고 떨어뜨림. 두 웨이브를 다 쓰러뜨리면 끝. 등을 빼앗겨도 전투는 이어짐 (lost).

enum State { HOME, CARRIED, DOWN, GONE }

var state: State = State.HOME
var pos: Vector2 = Vector2.ZERO
var home: Vector2 = Vector2.ZERO
var taker: DarkUnit = null
## 떼는 중인 초 (0 ~ keep_pull) · 바닥에 놓인 뒤 곁에 적이 없는 초 · 줍는 초
var progress: float = 0.0
var lost: bool = false
var wave: int = 1
var _calm: float = 0.0
var _lift: float = 0.0
var _later: Array[UnitData] = []
var _shaded: bool = false
## 은빛 행렬: 떼는 손은 느린데 사제가 노래하는 동안 빨라짐 → 떼는 적과 사제 가운데 누구부터
var _raid: bool = false


func setup(encounter: EncounterData) -> void:
	_shaded = encounter.hands.has("shade")
	_raid = encounter.hands.has("raid")
	home = rules.keep_home
	pos = home


func begin() -> void:
	var first: Array[DarkUnit] = foes()
	var mates: int = allies().size()
	for unit in first.slice(0, maxi(rules.keep_second - (1 if mates <= 2 else 0), 1)):  # 둘째 웨이브 = 첫 웨이브의 앞 셋 (나갈 사람이 둘 이하면 하나 적음)
		_later.append(unit.data)
	for unit in first:
		unit.noticed = true
	if not _shaded:  # 북쪽: 이미 떼는 중에 시작
		taker = first[0]
		taker.pos = home + Vector2(20.0, 0.0)
		progress = 1.0


func step(dt: float) -> void:
	tick(dt)


func tick(dt: float) -> void:
	if wave == 1 and logic.foes_left() == 0:
		wave = 2
		logic.refill_calls()
		for i in _later.size():
			var unit: DarkUnit = logic.add_foe(_later[i], Vector2(logic.dark.stage_width - 50.0, 130.0 + 120.0 * i))
			unit.noticed = true
		said.emit(null, "둘째 줄이 들어옵니다")
	if state == State.GONE:
		return
	if taker != null and not _can_take(taker):
		_break_off()
	if taker == null:
		taker = _nearest()
	match state:
		State.CARRIED:
			if taker != null:
				pos = taker.pos
		State.DOWN:
			var near: bool = foes().any(func(u: DarkUnit) -> bool: return u.pos.distance_to(pos) < 120.0)
			_calm = 0.0 if near else _calm + dt
			if _calm >= rules.keep_calm:
				state = State.HOME
				pos = home
				progress = 0.0
				happened.emit("lantern_home", pos)
				said.emit(null, "등이 제자리로 돌아왔습니다")


func _can_take(unit: DarkUnit) -> bool:
	return can_act(unit) and unit.fly == Vector2.ZERO and unit.leash <= 0.0 and unit.role != DarkTypes.Role.PRIEST


func _singing() -> bool:
	return _raid and foes().any(func(u: DarkUnit) -> bool: return logic.praying(u))


## 1초에 떼는 몫
func _pull_speed() -> float:
	if not _raid:
		return 1.0
	return (rules.raid_song if _singing() else 1.0) / rules.raid_slow


func _nearest() -> DarkUnit:
	var best: DarkUnit = null
	for unit in foes():
		if _can_take(unit) and (best == null or unit.pos.distance_to(pos) < best.pos.distance_to(pos)):
			best = unit
	return best


## 떼거나 들고 가던 적이 붙들림
func _break_off() -> void:
	if state == State.CARRIED:
		state = State.DOWN
		_calm = 0.0
		_lift = 0.0
		happened.emit("lantern_down", pos)
		said.emit(null, "등을 떨어뜨렸습니다")
	elif progress > 0.0:
		progress = 0.0
		happened.emit("stop", pos)
	taker = null


func act(unit: DarkUnit, dt: float) -> bool:
	if unit != taker or state == State.GONE:
		return false
	match state:
		State.HOME:
			if unit.pos.distance_to(pos) > 26.0:
				logic.move_to_now(unit, pos, dt)
				return true
			progress += dt * _pull_speed()
			if progress >= rules.keep_pull:
				state = State.CARRIED
				happened.emit("lantern_up", pos)
				said.emit(null, "%s 등을 떼어 들고 갑니다!" % BattleTypes.josa(unit.get_display_name(), "이", "가"))
		State.CARRIED:
			logic.move_to_now(unit, Vector2(logic.dark.stage_width, home.y), dt, rules.keep_walk)
			if unit.pos.x >= logic.dark.stage_width - 45.0:
				state = State.GONE
				lost = true
				taker = null
				happened.emit("lamp_out", pos)
				said.emit(null, "등을 빼앗겼습니다. 남은 적이라도 쓰러뜨리세요")
		State.DOWN:
			if unit.pos.distance_to(pos) > 14.0:
				logic.move_to_now(unit, pos, dt)
				return true
			_lift += dt
			if _lift >= rules.keep_lift:
				state = State.CARRIED
				happened.emit("lantern_up", pos)
	return true


func radius() -> float:
	var full: float = rules.keep_shade if _shaded else rules.keep_light
	if state == State.HOME:
		return lerpf(full, rules.keep_dim, clampf(progress / maxf(rules.keep_pull - 2.0, 0.1), 0.0, 1.0))
	return rules.lantern_light


func snatched(target: DarkUnit, _killed: bool) -> void:
	if target == taker:
		_break_off()


func add_lights(out: Array[Dictionary]) -> void:
	if state != State.GONE:
		out.append({"kind": DarkTypes.Light.GATE, "pos": pos, "radius": radius(), "owner": taker if state == State.CARRIED else null, "index": -1})


func douse_block() -> String:
	return "이 등은 꺼지지 않아요"


func blocks_win() -> bool:
	return wave < 2


func win_title() -> String:
	return "등을 빼앗겼다" if lost else "등을 지켰다"


func hint() -> String:
	match state:
		State.CARRIED:
			return "등을 들고 달아납니다! 든 적을 낚아채거나 굳히거나 던지세요"
		State.DOWN:
			return "바닥의 등 · 곁에서 적을 %s초 동안 떼어 놓으면 제자리로 돌아갑니다" % BattleOutcome.sec(rules.keep_calm)
		State.GONE:
			return "등은 빼앗겼습니다 · 남은 적을 쓰러뜨리세요"
	if _raid and progress > 0.0:
		return "적이 등을 떼고 있습니다 (%d초) · " % ceili((rules.keep_pull - progress) / _pull_speed()) + ("사제의 노래에 손이 빨라집니다. 누구부터 끊을까요" if _singing() else "노래가 멎어 손이 느려졌습니다")
	return "적이 등을 떼고 있습니다 (%d초) · 끊으면 처음부터. 기다리면 빛이 줄어듭니다" % ceili(rules.keep_pull - progress) if progress > 0.0 else "등을 지키세요 · %d웨이브 / 2" % wave


func marks() -> Array[Dictionary]:
	if state == State.GONE:
		return []
	return [{"shape": "lantern", "pos": pos, "unit": taker if state == State.CARRIED else null, "held": false, "home": state == State.HOME, "ratio": progress / rules.keep_pull if state == State.HOME else 0.0, "still": false}]


func ai() -> bool:
	if taker == null or state == State.GONE:
		return false
	if state == State.CARRIED or progress >= rules.keep_pull - 2.2:
		return ai_grab(taker, state == State.CARRIED or progress >= rules.keep_pull - 0.8)
	return false
