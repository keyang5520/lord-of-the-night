class_name GimmickShieldWall
extends DarkGimmick
## 국경 사령관의 방패 줄 (C-260): 곁에 부하가 있으면 거의 안 다침. 부하를 하나씩 떼어 내야 함.
## HP 절반: 줄을 버리고 돌진.

var _wait: float = 2.0
var _rush: float = 0.0
var _aim: DarkUnit = null


func covered() -> bool:
	return not is_half and foes().any(func(u: DarkUnit) -> bool: return u != boss and not u.fleeing and u.pos.distance_to(boss.pos) <= rules.wall_reach)


func hint() -> String:
	if is_half:
		return "사령관이 줄을 버리고 돌진합니다"
	return "방패 줄 · 곁에 부하가 있는 동안 사령관은 거의 안 다칩니다. 부하부터 떼어 내세요" if covered() else "방패 줄이 무너졌습니다. 지금입니다"


func soften(victim: DarkUnit, amount: int, _info: Dictionary) -> int:
	return maxi(roundi(amount * rules.wall_mult), 1) if victim == boss and covered() else amount


func tick(dt: float) -> void:
	if not is_half:
		return
	if _rush > 0.0:
		_rush -= dt
		return
	_wait -= dt
	if _wait <= 0.0 and can_act(boss):
		_wait = rules.charge_every
		_rush = rules.charge_seconds
		_aim = logic.nearest_foe(boss)
		happened.emit("charge", boss.pos)


func act(unit: DarkUnit, dt: float) -> bool:
	if unit != boss or _rush <= 0.0 or _aim == null or not _aim.on_stage():
		return false
	if unit.pos.distance_to(_aim.pos) > unit.attack_range:
		logic.move_to_now(unit, _aim.pos, dt, rules.charge_speed)
		return true
	_rush = 0.0
	unit.attack_cd = 0.0
	logic.add_status(_aim, BattleTypes.Status.STUN, 1.0)
	return false


func half() -> void:
	said.emit(boss, "줄을 풀어라! 내가 직접 간다!")


func marks() -> Array[Dictionary]:
	if not covered():
		return []
	return [{"shape": "ring", "pos": boss.pos, "unit": boss, "radius": 26.0, "color": Color("9fc4e8")}]


## 부하부터: 어둠 속의 부하를 먼저 낚아챔
func ai() -> bool:
	if not covered() or logic.snatch_cd > 0.0:
		return false
	for unit in foes():
		if unit != boss and not logic.would_expose(unit) and logic.snatch(unit):
			return true
	return false
