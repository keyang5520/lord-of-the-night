class_name GimmickMoonbeam
extends DarkGimmick
## 달의 늑대의 옮겨 다니는 달빛 (C-260): 구름 사이로 달빛 한 줄기가 내려오고, 그 안의 늑대는 상처가 아묾.
## 달빛 안에서 낚아채면 어둠으로 끌려 나옴. HP 절반: 달빛이 더 자주 옮겨 다님.

const SPOTS: Array[Vector2] = [Vector2(620, 160), Vector2(520, 370), Vector2(720, 330), Vector2(440, 200), Vector2(640, 260)]

var spot: Vector2 = Vector2.ZERO
var _at: int = 0
var _left: float = 0.0
var _heal: float = 0.0


func begin() -> void:
	_at = logic.rng.randi_range(0, SPOTS.size() - 1)
	spot = SPOTS[_at]
	_left = rules.beam_every


func hint() -> String:
	return "달빛 · 달빛 안의 늑대는 상처가 아뭅니다. 낚아채면 어둠으로 끌려 나옵니다"


func in_beam(unit: DarkUnit) -> bool:
	return unit.pos.distance_to(spot) < rules.beam_radius


func tick(dt: float) -> void:
	_left -= dt
	if _left <= 0.0:
		_left = rules.beam_every_half if is_half else rules.beam_every
		_at = (_at + logic.rng.randi_range(1, SPOTS.size() - 1)) % SPOTS.size()
		spot = SPOTS[_at]
		happened.emit("moon", spot)
	_heal += dt
	if _heal >= 1.0:
		_heal -= 1.0
		for unit in foes():
			if in_beam(unit) and unit.hp < unit.data.max_hp:
				unit.heal(maxi(roundi(unit.data.max_hp * rules.beam_heal), 1))


## 다쳤으면 달빛으로 걸어감
func act(unit: DarkUnit, dt: float) -> bool:
	if unit != boss or unit.hp_ratio() > 0.7 or in_beam(unit) or not can_act(unit):
		return false
	logic.move_to_now(unit, spot, dt)
	return true


func add_lights(out: Array[Dictionary]) -> void:
	out.append({"kind": DarkTypes.Light.HOLY, "pos": spot, "radius": rules.beam_radius, "owner": null, "index": -1})


func snatched(target: DarkUnit, killed: bool) -> void:
	if killed or not in_beam(target):
		return
	var away: Vector2 = (target.pos - spot).normalized() if target.pos.distance_to(spot) > 1.0 else Vector2.LEFT
	target.pos = logic.clamp_stage(spot + away * rules.beam_pull)
	logic.freeze(target, 1.0)
	happened.emit("stop", target.pos)


func half() -> void:
	said.emit(null, "구름이 빨라집니다. 달빛이 자주 옮겨 다닙니다")


func marks() -> Array[Dictionary]:
	return [{"shape": "moon", "pos": spot, "radius": rules.beam_radius, "text": "%d초" % ceili(_left)}]


func ai() -> bool:
	var lord: BattleUnit = logic.get_lord()
	return in_beam(boss) and boss.hp_ratio() < 0.9 and lord != null and lord.hp_ratio() > 0.6 and ai_grab(boss, true)
