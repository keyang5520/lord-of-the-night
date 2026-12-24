class_name GimmickPrayer
extends DarkGimmick
## 은도끼 수도사단장의 기도 (C-260): 수도사 하나가 무릎 꿇고 기도하는 동안 단장은 안 다침. 기도하는 수도사를 낚아채면 끊김.
## HP 절반: 기도 대신 빛나는 도끼를 던져 꽂음 (10초 불빛).

var monk: DarkUnit = null
var left: float = 0.0
var _wait: float = 0.0
var _axe: float = 0.0


func begin() -> void:
	_wait = rules.pray_first
	_axe = 1.0


func hint() -> String:
	if is_half:
		return "단장이 빛나는 도끼를 던집니다. 꽂힌 자리는 10초 동안 불빛입니다"
	return "기도하는 동안 단장은 안 다칩니다. 무릎 꿇은 수도사를 먼저 낚아채세요" if monk != null else "기도 · 수도사가 기도하면 단장이 안 다칩니다"


func tick(dt: float) -> void:
	if is_half:
		_axe -= dt
		if _axe <= 0.0 and can_act(boss):
			_axe = rules.axe_every
			var list: Array[DarkUnit] = allies()
			logic.add_flare(list[logic.rng.randi_range(0, list.size() - 1)].pos if not list.is_empty() else logic.lord_place(), boss.pos)
			happened.emit("axe", boss.pos)
		return
	if monk != null:
		left -= dt
		if left <= 0.0 or not monk.on_stage() or monk.fleeing:
			monk = null
			_wait = rules.pray_every
		return
	if not boss.noticed:
		return
	_wait -= dt
	if _wait > 0.0:
		return
	for unit in foes():
		if unit != boss and can_act(unit) and not unit.fleeing:
			monk = unit
			left = rules.pray_seconds
			said.emit(unit, "주여, 저분을 지키소서.")
			return


func act(unit: DarkUnit, _dt: float) -> bool:
	return unit == monk and monk != null


func snatched(target: DarkUnit, _killed: bool) -> void:
	if monk != null and target == monk:
		monk = null
		_wait = rules.pray_every
		said.emit(null, "기도가 끊겼습니다")
		happened.emit("stop", target.pos)


func soften(victim: DarkUnit, amount: int, _info: Dictionary) -> int:
	return 0 if victim == boss and monk != null else amount


func half() -> void:
	monk = null
	said.emit(boss, "기도는 끝났다!")


func marks() -> Array[Dictionary]:
	if monk == null:
		return []
	return [{"shape": "pray", "pos": monk.pos, "unit": monk}, {"shape": "ring", "pos": boss.pos, "unit": boss, "radius": 26.0, "color": Color("ffe9a0")}]


func ai() -> bool:
	return monk != null and ai_grab(monk)
