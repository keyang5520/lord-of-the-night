class_name GimmickGate
extends DarkGimmick
## 백야 요새의 성문 (2막 시험판, 요새 첫 판): 경보가 울리기 전에 다 쓰러뜨림. 울리면 기사 둘이 더 들어옴 (한 번). 대장 없이 전투 자체에 붙는 장치라 boss는 null.
## 요새의 빛이 셀수록 경보가 빨라짐.

const TOWER: Vector2 = Vector2(850, 120)

var left: float = 0.0
var rung: bool = false
var _total: float = 0.0
var _more: Array[UnitData] = []


func begin() -> void:
	_total = rules.alarm_seconds - rules.light_alarm * (logic.fort_light - 1)
	left = _total
	for unit in foes().slice(0, 2):
		_more.append(unit.data)


func step(dt: float) -> void:
	if rung or logic.foes_left() == 0:
		return
	left = maxf(left - dt, 0.0)
	if left > 0.0:
		return
	rung = true
	happened.emit("bell", TOWER)
	said.emit(null, "경보가 울립니다! 안쪽에서 기사가 뛰어나옵니다")
	for i in _more.size():
		bring(_more[i], Vector2(logic.dark.stage_width - 40.0, 180.0 + 160.0 * i), rules.alarm_hp)


func hint() -> String:
	return "" if rung else "경보가 울리기 전에 다 쓰러뜨리세요 (%d초 · 울리면 둘이 더 옴)" % ceili(left)


func marks() -> Array[Dictionary]:
	return [{"shape": "tower", "pos": TOWER, "ring": rung, "ratio": 1.0 - left / maxf(_total, 0.1)}]


func win_title() -> String:
	return "" if rung else "경보 없이 성문을 열었다"
