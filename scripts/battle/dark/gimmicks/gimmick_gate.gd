class_name GimmickGate
extends DarkGimmick
## 백야 요새의 성문 (2막 시험판, 요새 첫 판): 경보가 울리기 전에 다 쓰러뜨림. 울리면 기사 둘이 더 들어옴 (한 번). 대장 없이 전투 자체에 붙는 장치라 boss는 null.
## 종 줄을 붙잡으면 (누름) 늦춰지지만 그동안 드러나고 손이 늦게 돌아옴 (두 번까지). 불빛 속에서 낚아챈 적이 버티면 본 사람이 생겨 경보가 당겨짐
## → 밝은 곳의 센 손으로 서두를지, 어둠에서 천천히 잡고 줄에 손을 쓸지.
## 요새의 빛이 셀수록 경보가 빨라짐.

const TOWER: Vector2 = Vector2(850, 120)

var left: float = 0.0
var rung: bool = false
## 종 줄을 붙잡은 횟수
var holds: int = 0
var _total: float = 0.0
var _more: Array[UnitData] = []


func begin() -> void:
	_total = rules.alarm_seconds - rules.light_alarm * (logic.fort_light - 1)
	left = _total
	for unit in foes().slice(0, 2):
		_more.append(unit.data)
	logic.snatched.connect(func(_target: DarkUnit, lit: bool, killed: bool) -> void:
		if lit and not killed and not rung:
			left = maxf(left - rules.alarm_seen, minf(left, 1.0))
			happened.emit("warn", TOWER)
			said.emit(null, "들켰습니다! 성문지기가 종 줄로 뛰어갑니다 (경보 −%s초)" % BattleOutcome.sec(rules.alarm_seen)))


func can_hold() -> bool:
	return not rung and holds < rules.alarm_hold_most


## 종 줄을 붙잡음: 경보가 늦춰짐. 처음 길이를 못 넘으니 너무 일찍은 못 잡음
func touch(p: Vector2) -> bool:
	if absf(p.x - TOWER.x) > 40.0 or p.y > TOWER.y + 25.0 or not can_hold() or not hand_free():
		return false
	if left + rules.alarm_hold > _total:  # 손은 안 씀
		said.emit(null, "아직 줄이 느슨합니다. 조금 뒤에 붙잡으세요")
		return true
	holds += 1
	left += rules.alarm_hold
	logic.reach_out(TOWER)
	happened.emit("stop", TOWER)
	said.emit(null, "미라벨이 종 줄을 붙잡았습니다 (경보 +%s초)" % BattleOutcome.sec(rules.alarm_hold))
	return true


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
	if rung:
		return ""
	return "경보까지 %d초 (울리면 둘이 더 옴) · 불빛 속에서 들키면 빨라집니다" % ceili(left) + (" · 종 줄을 누르면 늦춰집니다 (%d번 · 드러남)" % (rules.alarm_hold_most - holds) if can_hold() else "")


func ai() -> bool:
	return can_hold() and left < 5.0 and logic.foes_left() > 1 and logic.get_lord().hp_ratio() > 0.6 and touch(TOWER)


func marks() -> Array[Dictionary]:
	return [{"shape": "tower", "pos": TOWER, "ring": rung, "ratio": 1.0 - left / maxf(_total, 0.1), "text": "누르면 붙잡음" if can_hold() and left + rules.alarm_hold <= _total else ""}]


func win_title() -> String:
	return "" if rung else "경보 없이 성문을 열었다"
