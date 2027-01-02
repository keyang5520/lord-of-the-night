class_name GimmickFurnace
extends DarkGimmick
## 강철수염 브론의 용광로 문 (2막 시험판): 14초마다 문이 열려 5초 동안 온통 환함. 닫힌 동안 부하를 낚아채면 다음 문이 늦게 열리고 (문마다 두 번까지),
## 열린 동안은 브론이 등을 돌림 (되받아치지 못하고 피해 ×1.4, 대신 부하가 봄) → 노릴지 기다릴지. 적을 문에 던지거나 끌고 가면 문이 닫힘. HP 절반: 브론이 문을 뜯어 들고 나와 저와 앞이 환하고 등 뒤는 어두움.
## 든 문은 적을 던지거나 끌어 부딪히게 하거나, 되받아치는 것을 참고 세 번 낚아채면 놓침 → 6초 동안 온통 어둡고 피해 ×1.4.

const DOOR: Vector2 = Vector2(800, 200)

var open_left: float = 0.0
var next_open: float = 0.0
## 이번 문을 늦춘 횟수 · HP 절반 뒤 문을 놓친 남은 초 · 문을 든 브론을 낚아챈 수
var delays: int = 0
var down_left: float = 0.0
var _knocks: int = 0
## 앞 절반에 한 번 더 부를 부하 (null = 이미 부름) · 혼자 남은 초
var _hand: UnitData = null
var _alone: float = 0.0


func begin() -> void:
	logic.kill_fires()  # 이 무대의 빛은 용광로 문뿐
	for unit in foes():
		if unit != boss and _hand == null:
			_hand = unit.data
	next_open = rules.door_first
	logic.throw_landed.connect(func(unit: DarkUnit, _hits: int) -> void:
		_slam(unit)
		_knock(unit))
	logic.bumped.connect(func(other: DarkUnit, _way: Vector2, _count: int) -> void:
		if other == boss:
			_drop_door("날아온 적에 맞아"))


## 던지거나 끌고 온 적이 문을 든 브론에게 닿음
func _knock(unit: DarkUnit) -> void:
	if unit != boss and unit.on_stage() and unit.pos.distance_to(boss.pos) <= rules.door_hit:
		_drop_door("부딪혀 온 적에")


## HP 절반 뒤: 든 문을 놓침. 잠깐 온통 어둡고 브론이 등을 보임
func _drop_door(why: String) -> void:
	if not is_half or down_left > 0.0 or not boss.on_stage():
		return
	down_left = rules.door_down
	_knocks = 0
	happened.emit("lamp_out", boss.pos)
	said.emit(null, "%s 브론이 문짝을 놓쳤습니다! 온통 어둡습니다" % why)


func _slam(unit: DarkUnit) -> void:
	if not is_half and open_left > 0.0 and unit != boss and unit.pos.distance_to(DOOR) <= rules.door_reach:
		open_left = 0.0
		next_open = rules.door_every
		happened.emit("lamp_out", DOOR)
		said.emit(null, "%s 부딪혀 용광로 문이 닫혔습니다" % BattleTypes.josa(unit.get_display_name(), "이", "가"))


func tick(dt: float) -> void:
	if is_half:
		if down_left > 0.0:
			down_left = maxf(down_left - dt, 0.0)
			if down_left <= 0.0 and boss.on_stage():
				said.emit(boss, "문짝은 두 번 버리지 않소.")
				happened.emit("lamp", boss.pos)
			return
		for unit in foes():
			if unit.puppet > 0.0:
				_knock(unit)
		return
	_tick_hands(dt)
	if open_left > 0.0:
		open_left = maxf(open_left - dt, 0.0)
		for unit in foes():
			if unit.puppet > 0.0:
				_slam(unit)
		return
	next_open -= dt
	if next_open <= 0.0:
		open_left = rules.door_open
		next_open = rules.door_every - rules.door_open
		delays = 0
		happened.emit("charge", DOOR)
		said.emit(boss, "문 열어라! 쇠가 식는다!")


## 부하를 먼저 다 잡으면 한 번 더 둘이 나옴: 문이 열린 동안 볼 눈과 늦출 거리가 남게
func _tick_hands(dt: float) -> void:
	if _hand == null or not boss.on_stage() or foes().size() > 1:
		return
	_alone += dt
	if _alone < rules.door_call:
		return
	for i in 2:
		bring(_hand, Vector2(logic.dark.stage_width - 40.0, 170.0 + 180.0 * i), rules.door_call_hp)
	_hand = null
	said.emit(boss, "망치 든 놈들, 나와라. 오늘은 야근이다!")


func snatched(target: DarkUnit, _killed: bool) -> void:
	if target == boss:
		if is_half and down_left <= 0.0:
			_knocks += 1
			if _knocks >= rules.door_knocks:
				_drop_door("거듭 낚아채여")
		return
	if open_left <= 0.0 and not is_half and delays < rules.door_delay_most:
		delays += 1
		next_open += rules.door_delay
		happened.emit("stop", DOOR)


## 불빛 속에서 낚아챈 손을 망치로 되받아침. 문이 열린 동안은 쇠를 보느라 등을 돌려 못 침 (부하는 봄)
func hits_back(unit: DarkUnit) -> bool:
	return unit == boss and open_left <= 0.0


## 든 문짝의 빛은 안개로 못 가림
func outshines(unit: DarkUnit) -> bool:
	return unit == boss and is_half and down_left <= 0.0


func soften(victim: DarkUnit, amount: int, _info: Dictionary) -> int:
	return roundi(amount * rules.door_down_mult) if victim == boss and (down_left > 0.0 or open_left > 0.0) else amount


func casts(unit: DarkUnit) -> bool:
	return unit != boss


func counts_lit(unit: DarkUnit) -> bool:
	return unit != boss


func half() -> void:
	open_left = 0.0
	said.emit(boss, "문짝째 들고 가지. 이건 외상이 아니오.")
	happened.emit("lamp", boss.pos)


func add_lights(out: Array[Dictionary]) -> void:
	if is_half:
		if boss.on_stage() and down_left <= 0.0:  # 든 문의 앞쪽과 브론만 환함
			var foe: DarkUnit = logic.nearest_foe(boss)
			var way: Vector2 = (foe.pos - boss.pos).normalized() if foe != null and foe.pos != boss.pos else Vector2.LEFT
			out.append({"kind": DarkTypes.Light.GATE, "pos": boss.pos + way * rules.door_front, "radius": rules.door_held, "owner": null, "index": -1})
	elif open_left > 0.0:
		out.append({"kind": DarkTypes.Light.GATE, "pos": Vector2(logic.dark.stage_width / 2.0, 250.0), "radius": logic.dark.stage_width, "owner": null, "index": -1})


func douse_block() -> String:
	return "용광로는 문이 닫혀야 어두워져요"


func hint() -> String:
	if is_half:
		if down_left > 0.0:
			return "브론이 문짝을 놓쳤습니다! 지금 낚아채세요 (%d초 · 피해 ×%s)" % [ceili(down_left), BattleOutcome.sec(rules.door_down_mult)]
		return "브론이 문짝을 들었습니다 · " + ("적을 부딪히게 하거나 " if (logic.can_throw() or logic.can_string()) and foes().size() > 1 else "") + "%d번 낚아채면 놓칩니다 (되받아침)" % (rules.door_knocks - _knocks)
	var mob: bool = foes().size() > 1
	if open_left > 0.0 and not mob:
		return "문이 열려 브론이 등을 돌렸습니다! 지금 낚아채세요 (%d초 · 피해 ×%s)" % [ceili(open_left), BattleOutcome.sec(rules.door_down_mult)]
	if open_left > 0.0:
		return "문이 열려 브론이 등을 돌렸습니다! (%d초 · 피해 ×%s · 부하는 봅니다)" % [ceili(open_left), BattleOutcome.sec(rules.door_down_mult)] + (" · 적을 문에 던지면 닫힘" if logic.can_throw() else " · 적을 문까지 끌면 닫힘" if logic.can_string() else "")
	if not mob:  # 늦출 부하가 없음: 문이 열리기를 기다리는 것이 답
		return "용광로 · %d초 뒤 문이 열리면 브론이 등을 돌립니다" % ceili(next_open)
	return "용광로 · %d초 뒤 문이 열려 온통 환해집니다 · " % ceili(next_open) + ("부하를 낚아채면 늦춰집니다 (%d번 더)" % (rules.door_delay_most - delays) if delays < rules.door_delay_most else "더는 못 늦춥니다")


func marks() -> Array[Dictionary]:
	if is_half:  # 문짝은 브론이 들고 있음 (놓치면 발치에 누움)
		return [{"shape": "door_held", "unit": boss, "pos": boss.pos, "down": down_left > 0.0}] if boss.on_stage() else []
	return [{"shape": "door", "pos": DOOR, "on": open_left > 0.0}]


func ai() -> bool:
	if not is_half:
		return open_left > 0.0 and ((logic.get_lord().hp_ratio() > 0.5 and logic.attackers_for(boss).size() <= 2 and ai_grab(boss, true)) or (open_left > 2.0 and ai_toss(DOOR)))
	if not boss.on_stage():
		return false
	if down_left > 0.0:
		return ai_grab(boss)
	if ai_toss(boss.pos):
		return true
	return logic.get_lord().hp_ratio() > 0.5 and logic.lord_exposed <= 0.0 and ai_grab(boss, true)
