class_name GimmickBell
extends DarkGimmick
## 검문소 대장의 경계 종 (C-260): 어둠 쪽에 걸린 종으로 걸어가 치면 횃불 든 순찰병 하나가 더 옴. 걸어가는 대장을 낚아채면 끊김.
## HP 절반: 종이 떨어져 깨지고, 대장이 횃불을 들고 영주를 찾아다님.

## 종이 걸릴 만한 자리 (빛이 안 닿는 첫 곳)
const SPOTS: Array[Vector2] = [Vector2(450, 125), Vector2(450, 420), Vector2(370, 125), Vector2(370, 420)]
const CALLER: String = "road_patrol"

var bell: Vector2 = Vector2.ZERO
var broken: bool = false
var walking: bool = false
var rung: int = 0
var _wait: float = 0.0
var _ringing: float = 0.0


func begin() -> void:
	bell = SPOTS[0]
	for at in SPOTS:
		if logic.lights_at(at).is_empty():
			bell = at
			break
	_wait = rules.bell_first


func hint() -> String:
	if broken:
		return "대장이 횃불을 들고 영주를 찾아다닙니다"
	return "대장이 종으로 갑니다! 가는 동안 낚아채면 끊깁니다" if walking else "경계 종 · 대장이 종을 치면 순찰병이 더 옵니다"


func tick(dt: float) -> void:
	if broken or walking or not boss.noticed or not boss.on_stage() or rung >= rules.bell_most:
		return
	_wait -= dt
	if _wait <= 0.0 and can_act(boss) and boss.wind_left <= 0.0:
		walking = true
		_ringing = 0.0
		said.emit(boss, "종을 울려라!")


func act(unit: DarkUnit, dt: float) -> bool:
	if unit != boss or not walking:
		return false
	if unit.pos.distance_to(bell) > rules.bell_reach:
		logic.move_to_now(unit, bell, dt, rules.bell_walk)
		return true
	_ringing += dt
	if _ringing >= rules.bell_ring:
		_ring()
	return true


func _ring() -> void:
	walking = false
	_wait = rules.bell_every
	rung += 1
	happened.emit("bell", bell)
	var base: UnitData = null
	for unit in logic.stage_units:
		if unit.data.id == CALLER and base == null:
			base = unit.data
	if base != null:
		bring(base, Vector2(logic.dark.stage_width - 40.0, 120.0 if rung % 2 == 1 else 390.0), rules.bell_hp)
	said.emit(null, "종소리를 듣고 순찰병이 달려옵니다")


func snatched(target: DarkUnit, _killed: bool) -> void:
	if target != boss or not walking:
		return
	walking = false
	_wait = rules.bell_broken_off
	said.emit(null, "종을 치러 가던 대장을 붙들었습니다")
	happened.emit("stop", boss.pos)


func half() -> void:
	broken = true
	walking = false
	boss.torch_radius = logic.dark.torch_radius
	boss.hunting = true
	happened.emit("bell_break", bell)
	said.emit(boss, "숨어 있는 놈부터 찾아내라!")


func marks() -> Array[Dictionary]:
	return [{"shape": "broken_bell" if broken else "bell", "pos": bell, "swing": walking}]


func ai() -> bool:
	return walking and ai_grab(boss)
