class_name GimmickBones
extends DarkGimmick
## 뼈 수도원장의 다시 일어나는 뼈 (C-260): 쓰러진 부하가 6초 뒤 일어남. 낚아채기로 끝내면 안 일어남.
## HP 절반부터: 수도원장도 한 번 일어남.

## 일어날 차례: {data, pos, left}
var waiting: Array[Dictionary] = []
var risen: bool = false
var _grabbed: bool = false


func hint() -> String:
	return "다시 일어나는 뼈 · 낚아채서 끝낸 적은 다시 안 일어납니다"


func tick(dt: float) -> void:
	for one in waiting:
		one.left = float(one.left) - dt
	for one in waiting.filter(func(w: Dictionary) -> bool: return float(w.left) <= 0.0):
		waiting.erase(one)
		if boss.on_stage():
			var unit: DarkUnit = bring(one.data as UnitData, one.pos as Vector2, rules.bone_hp)
			happened.emit("bones", unit.pos)
			said.emit(null, "%s 다시 일어납니다" % BattleTypes.josa(unit.get_display_name(), "이", "가"))


func soften(_victim: DarkUnit, amount: int, info: Dictionary) -> int:
	_grabbed = bool(info.get("snatch", false))
	return amount


func fallen(unit: DarkUnit) -> void:
	if unit.is_ally() or unit == boss or _grabbed or unit.data.has_meta("risen"):
		return
	var data: UnitData = unit.data.duplicate()
	data.set_meta("risen", true)
	waiting.append({"data": data, "pos": unit.pos, "left": rules.bone_seconds})


func save(victim: DarkUnit) -> bool:
	if victim != boss or risen or not is_half:
		return false
	risen = true
	victim.hp = maxi(roundi(victim.data.max_hp * rules.bone_boss_hp), 1)
	logic.freeze(victim, 1.5)
	happened.emit("bones", victim.pos)
	said.emit(victim, "아직… 종이 울리지 않았다.")
	return true


func marks() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for one in waiting:
		out.append({"shape": "bones", "pos": one.pos, "text": "%d초" % ceili(float(one.left))})
	return out
