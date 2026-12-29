class_name NightClouds
extends Node
## 밤 지도의 구름이 걷히는 연출의 시계: 새로 보이는 자리를 최대 세 묶음까지 겹쳐서 엶. 그리는 일과 규칙은 모름.
## 웹으로 치면 화면 전환 애니메이션의 상태만 쥔 것. 규칙으로는 자리가 이미 열려 있고 여기는 보이는 모습만.

## 걷히는 정도가 바뀜 · 한 묶음이 다 걷힘
signal stepped
signal settled

const SLOTS: int = 3
## 한 칸 도착 · 첫 밤과 큰길 (초, 임시)
const CELL_SECONDS: float = 1.0
const WIDE_SECONDS: float = 1.5
## 새 길과 핀이 나타나기 시작하는 때 (걷힌 정도)
const FADE_FROM: float = 0.5

## 자리 → 묶음 번호 (열리는 중인 자리만)
var slot_of: Dictionary = {}
## 묶음마다 {from: 지도 자리, reach: 밀려날 거리 (음수 = 저마다 제자리에서), t, seconds}. 빈 칸은 {}
var _slots: Array[Dictionary] = [{}, {}, {}]


func _init() -> void:
	name = "NightClouds"
	process_mode = Node.PROCESS_MODE_ALWAYS  # 안내 창이 게임을 멈춰도 구름은 마저 걷힘


func _process(delta: float) -> void:
	tick(delta)


func busy() -> bool:
	return _slots.any(func(s: Dictionary) -> bool: return not s.is_empty())


## ids를 엶. from에서 reach (지도 0~1)까지 밀려나며, reach가 음수면 저마다 제자리에서. 빈 칸이 없으면 가장 오래된 묶음을 바로 끝냄
func open(ids: Array[String], from: Vector2, reach: float, seconds: float = CELL_SECONDS) -> void:
	if ids.is_empty():
		return
	var at: int = -1
	for i in SLOTS:
		if _slots[i].is_empty():
			at = i
			break
	if at < 0:
		at = 0
		for i in SLOTS:
			if progress(i) > progress(at):
				at = i
		_close(at)
	_slots[at] = {"from": from, "reach": reach, "t": 0.0, "seconds": seconds}
	for id: String in ids:
		slot_of[id] = at


func tick(delta: float) -> void:
	if not busy():
		return
	var done: bool = false
	for i in SLOTS:
		if _slots[i].is_empty():
			continue
		_slots[i].t = float(_slots[i].t) + delta
		if progress(i) >= 1.0:
			_close(i)
			done = true
	stepped.emit()
	if done:
		settled.emit()


## 걷힌 정도 0~1 (빈 칸은 1)
func progress(slot: int) -> float:
	return 1.0 if _slots[slot].is_empty() else clampf(float(_slots[slot].t) / float(_slots[slot].seconds), 0.0, 1.0)


## 길과 핀의 짙기
func fade(slot: int) -> float:
	return clampf((progress(slot) - FADE_FROM) / (1.0 - FADE_FROM), 0.0, 1.0)


## 셰이더에 줄 값: 시작 자리 · 밀려난 거리 (음수 = 제자리에서) · 걷힌 정도
func wave(slot: int) -> Vector4:
	if _slots[slot].is_empty():
		return Vector4(0, 0, -1, 0)
	var from: Vector2 = _slots[slot].from
	var reach: float = _slots[slot].reach
	var p: float = progress(slot)
	return Vector4(from.x, from.y, -1.0 if reach < 0.0 else reach * (1.0 - pow(1.0 - p, 1.3)), p)


## 아직 절반도 안 걷혀 눈에 안 보인 자리 (전투로 넘어갔다 오면 다시 엶)
func unseen() -> Array[String]:
	var out: Array[String] = []
	for id: String in slot_of:
		if progress(int(slot_of[id])) < FADE_FROM:
			out.append(id)
	return out


func _close(slot: int) -> void:
	_slots[slot] = {}
	for id: String in slot_of.keys():
		if int(slot_of[id]) == slot:
			slot_of.erase(id)
