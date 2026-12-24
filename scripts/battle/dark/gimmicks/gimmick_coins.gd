class_name GimmickCoins
extends DarkGimmick
## 금니 바르그의 금화 던지기 (C-260): 동료 하나의 발밑에 금화를 뿌리면 부하가 모두 그 동료를 침.
## 그 동료의 이름을 부르거나 바르그를 낚아채면 풀림. HP 절반: 돈이 떨어져 부하는 달아나고 바르그 혼자 빨라짐.

const BRANN: String = "h_brann"

var marked: DarkUnit = null
var left: float = 0.0
var broke: bool = false
var _wait: float = 0.0


func begin() -> void:
	_wait = rules.coin_first


func hint() -> String:
	if broke:
		return "금화가 떨어졌습니다. 바르그 혼자 덤빕니다"
	if marked != null:
		return "%s에게 금화가 떨어졌습니다! 이름을 부르거나 바르그를 낚아채세요" % marked.get_display_name()
	return "금화 던지기 · 금화를 맞은 동료를 부하가 모두 노립니다"


func tick(dt: float) -> void:
	if marked != null:
		left -= dt
		if left <= 0.0 or not marked.on_stage():
			_clear("")
		return
	if broke or not boss.noticed or not can_act(boss) or _helpers().is_empty():
		return
	_wait -= dt
	if _wait > 0.0:
		return
	var list: Array[DarkUnit] = allies()
	if list.is_empty():
		return
	marked = list[logic.rng.randi_range(0, list.size() - 1)]
	left = rules.coin_seconds
	happened.emit("coins", marked.pos)
	said.emit(boss, "저놈한테 금화 열 닢!" if marked.data.id != BRANN else "저 칼잡이한테 금화 열 닢!")


## 바르그 곁의 부하들
func _helpers() -> Array[DarkUnit]:
	return foes().filter(func(u: DarkUnit) -> bool: return u != boss and not u.fleeing)


func _clear(text: String) -> void:
	if text != "" and marked != null:
		happened.emit("stop", marked.pos)
		said.emit(null, text)
	marked = null
	left = 0.0
	_wait = rules.coin_every


func target_for(unit: DarkUnit, target: DarkUnit) -> DarkUnit:
	return marked if marked != null and unit != boss and marked.on_stage() else target


func snatched(target: DarkUnit, _killed: bool) -> void:
	if target == boss and marked != null:
		_clear("바르그가 금화 주머니를 떨어뜨렸습니다")


func called(unit: DarkUnit) -> bool:
	if unit != marked:
		return false
	_clear("%s 금화를 걷어찼습니다" % BattleTypes.josa(unit.get_display_name(), "이", "가"))
	return true


func call_hint() -> DarkUnit:
	return marked


func half() -> void:
	broke = true
	var helpers: Array[DarkUnit] = _helpers()
	_clear("")
	if not helpers.is_empty():
		said.emit(helpers[0], "열 닢 받고 죽으라고요?")
	for unit in helpers:
		unit.fleeing = true
		unit.coward_run = true  # 목격자가 아니라 도망꾼 (의심이 안 오름)
	boss.speed *= rules.coin_rage_speed
	boss.data = boss.data.duplicate()
	boss.data.beat *= rules.coin_rage_beat
	happened.emit("broke", boss.pos)


func marks() -> Array[Dictionary]:
	if marked == null:
		return []
	return [{"shape": "coins", "pos": marked.pos, "unit": marked, "text": "%d초" % ceili(left)}]


func ai() -> bool:
	if marked == null:
		return false
	return logic.call_ally(marked) == "" or ai_grab(boss)
